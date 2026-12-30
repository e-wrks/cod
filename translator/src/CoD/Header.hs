{-# LANGUAGE DeriveAnyClass, DerivingStrategies #-}
-- Source syntax, before a receiving world gives a selection its meaning.
module CoD.Header where

import Control.DeepSeq (NFData)
import GHC.Generics (Generic)
import Control.Applicative (empty, optional, many, (<|>))
import Control.Monad (void)
import Data.ByteString (ByteString)
import qualified Data.ByteString as B
import Data.Void (Void)
import Data.Word (Word8)
import Text.Megaparsec (Parsec, between, choice, getOffset, manyTill, notFollowedBy,
                        sepEndBy, lookAhead, match, takeWhile1P, try, anySingle, takeWhileP, satisfy)
import Text.Megaparsec.Byte (space1, string)
import qualified Text.Megaparsec.Byte.Lexer as L

newtype ByteOffset = ByteOffset Int deriving stock (Eq, Ord, Show, Generic) deriving anyclass NFData
data Site = Site ByteOffset ByteOffset deriving (Eq, Ord, Show, Generic, NFData)
data Written a = Written Site a deriving (Eq, Show)
type Name = Written ByteString

data Selector = Selector
  { kind :: Maybe Name
  , selected :: Name
  , alias :: Maybe Name
  , members :: Maybe (Written [Name])
  } deriving Show

data Mode = Use | Extend | Publish | PublishExtend | SymbolFrom deriving Show
data Selection = Single Selector | Group (Written [Selector]) deriving Show
data Request = Request (Written Mode) Name Selection deriving Show
data Fixity = Fixity Name (Written Int) Name deriving Show
data Header a = Header
  { doclet :: Maybe Name
  , defaults :: Maybe (Written [Selector])
  , fixities :: [Fixity]
  , requests :: [a]
  , bodyStart :: ByteOffset
  } deriving Show

-- Parse the original UTF-8 bytes. Site offsets survive multibyte doclets
-- and CRLF, and the body parser can continue from the same revision.
type Parser = Parsec Void ByteString

offset :: Parser ByteOffset
offset = ByteOffset <$> getOffset

located :: Parser a -> Parser (Written a)
located p = do
  start <- offset
  value <- p
  past <- offset
  pure (Written (Site start past) value)

trivia :: Parser ()
trivia = L.space space1 (L.skipLineComment "#") empty

token :: Parser a -> Parser a
token = L.lexeme trivia

punct :: ByteString -> Parser ()
punct = void . token . string

-- The selected headers currently use ASCII names. Reject a non-ASCII
-- continuation here instead of accepting a keyword prefix.
letter, continuation :: Word8 -> Bool
letter b = b == 95 || b >= 65 && b <= 90 || b >= 97 && b <= 122
continuation b = letter b || b >= 48 && b <= 57

keyword :: ByteString -> Parser ByteString
keyword word = try (string word <* notFollowedBy (satisfy (\b -> continuation b || b >= 128)))

identifier :: Parser ByteString
identifier = do
  start <- takeWhile1P (Just "name") letter
  rest <- takeWhileP Nothing continuation
  notFollowedBy (satisfy (>= 128))
  pure (start <> rest)

symbol :: Parser Name
symbol = token . located $ (<>) <$> string "@" <*> identifier

ordinary :: Parser Name
ordinary = token . located $ identifier <|> operator
  where
    operator = fst <$> match (between (string "(") (string ")") $
      takeWhile1P (Just "operator") (\b -> b > 32 && b /= 41))

braces :: Parser a -> Parser (Written [a])
braces item = token . located $ between (punct "{") (string "}") (item `sepEndBy` punct ",")

selector :: Parser Selector
selector = try marked <|> plain
  where
    rename p = optional (token (keyword "as") *> p)
    marked = do
      marker <- token . located $ choice (map keyword ["var", "proc", "func"])
      Selector (Just marker) <$> symbol <*> rename symbol <*> pure Nothing
    plain = Selector Nothing <$> ordinary <*> rename ordinary <*> optional (braces member)
    member = token (located (string "..")) <|> ordinary

request :: Parser Request
request = do
  verb@(Written _ mode) <- token . located $ choice
    [ Use <$ keyword "using"
    , Extend <$ keyword "import"
    , try (token (keyword "export") *> (Publish <$ keyword "from" <|> PublishExtend <$ keyword "import"))
    , try (SymbolFrom <$ token (keyword "symbol") <* keyword "from")
    ]
  path <- token . located $ between (string "\"") (string "\"") $
    takeWhile1P (Just "source path") (\b -> b >= 32 && b /= 34 && b /= 92)
  items <- case mode of
    SymbolFrom -> do
      name <- symbol
      other <- optional (token (keyword "as") *> symbol)
      pure (Single (Selector Nothing name other Nothing))
    _ -> Group <$> braces selector <|> Single <$> selector
  pure (Request verb path items)

fixity :: Parser Fixity
fixity = do
  _ <- token (keyword "infix")
  Fixity <$> token (located (keyword "left" <|> keyword "right"))
         <*> token (located L.decimal) <*> ordinary

header :: Parser (Header Request)
header = do
  trivia
  -- A leading doclet belongs to the first declaration unless the
  -- default list follows. Leave that declaration intact for its reader.
  prefix <- optional . try $ do
    doc <- optional (token (located triple))
    _ <- token (keyword "default")
    _ <- lookAhead (string "{")
    pure doc
  (doc, exports) <- case prefix of
    Nothing -> pure (Nothing, Nothing)
    Just leading -> do
      names <- braces selector <* semi
      pure (leading, Just names)
  Header doc exports <$> many (fixity <* semi) <*> many (request <* semi) <*> offset
  where
    semi = optional (punct ";")
    triple = string "\"\"\"" *> (B.pack <$> manyTill anySingle (string "\"\"\""))
