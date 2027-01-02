module CoD.Declaration
  ( Declaration(..), Definition(..), Shape(..), Slice
  , declaration, quantifier, word, slice, quoted
  ) where

import CoD.Header
import Control.Applicative (many, optional, (<|>))
import Control.Monad (void)
import Data.ByteString (ByteString)
import Data.Text.Encoding (encodeUtf8)
import Text.Megaparsec (anySingle, choice, lookAhead, match, satisfy,
                        sepBy1, skipMany, skipManyTill, takeWhileP, takeWhile1P, try)
import Text.Megaparsec.Byte (string)

-- Group slices include both delimiters and share the revision's storage.
-- Parameters, result packs and bodies have separate grammar positions.
type Slice = Written ByteString

data Declaration = Declaration
  { documentation :: Maybe Slice
  , exported :: Maybe Name
  , definition :: Definition
  } deriving Show

data Definition
  = Routine
    { receiverConst :: Maybe Name
    , flavor :: Name
    , foreignAbi :: Maybe Slice
    , receiver :: Maybe Slice
    , routineName :: Name
    , parameters :: Slice
    , result :: Maybe Slice
    , departure :: Maybe Name
    , binders :: Maybe Slice
    , alternatives :: Maybe Name
    , implementation :: Maybe Slice
    }
  | Nominal Name Name Shape
  | Publication Name
  | Symbol (Maybe Name) Name Slice
  deriving Show

data Shape = Product (Maybe Slice) Slice | Sum [(Name, Slice)] | Extension Name (Maybe Slice)
           | Enumeration Name Slice | Array Slice Name | Brand Name | Synonym Name
           | Contract | Handle | Capability (Maybe Name) Slice
           deriving Show

word :: ByteString -> Parser Name
word = token . located . keyword

slice :: Parser a -> Parser Slice
slice = token . located . fmap fst . match

quoted :: Parser ()
quoted = void (string "\"\"\"") *> skipManyTill anySingle (void (string "\"\"\""))
     <|> void (string "\"") *> skipMany unit <* string "\""
  where
    unit = void (string "\\" *> anySingle) <|> void (satisfy (\b -> b /= 34 && b /= 92))

-- Skip balanced contents only at a known group. Consume runs of ordinary
-- bytes so a long routine does not allocate a list of individual bytes.
pair :: ByteString -> ByteString -> Parser ()
pair open close = do
  void (string open)
  skipMany $ choice
    [ pair "(" ")", pair "[" "]", pair "{" "}", quoted
    , void (string "#" *> takeWhileP Nothing (\b -> b /= 10 && b /= 13))
    , void (takeWhile1P Nothing (`notElem` [34,35,40,41,91,93,123,125]))
    ]
  void (string close)

bracket, curly :: Parser Slice
bracket = slice (pair "[" "]")
curly = slice (pair "{" "}")

declaration :: Parser Declaration
declaration = do
  doc <- optional (slice quoted)
  public <- optional (word "export")
  let publish = case public of
        Just _ -> Publication <$> ordinary
        Nothing -> fail "expected a declaration"
  Declaration doc public <$> choice [routine, nominal, handle, symbolDef, publish]
  where
    handle = Nominal <$> (word "handle" <* word "type") <*> ordinary <*> pure Handle
    -- In pcl, export symbol publishes the ordinary name.
    symbolDef = Symbol
      <$> try ((Just <$> (word "ref" <|> word "val") <|> Nothing <$ word "symbol") <* lookAhead (string "@"))
      <*> (symbol <* punct ":")
      <*> slice (word "own" *> word "handle" *> void identifier
             <|> ordinary *> optional (word "in" *> ordinary *> quantifier *> bracket) *> pure ())

quantifier :: Parser ()
quantifier = punct (encodeUtf8 "∀") <|> void (word "forall")

routine :: Parser Definition
routine = Routine <$> optional (word "const") <*> (word "proc" <|> word "func")
  <*> optional (slice quoted) <*> optional (try subject) <*> (ordinary <|> symbol)
  <*> slice (pair "(" ")")
  <*> optional (punct "->" *> (curly <|> slice (string (encodeUtf8 "⊥")) <|> resultType))
  <*> optional (word "throws" *> ordinary)
  <*> optional (quantifier *> bracket) <*> optional (word "of")
  <*> (Just <$> curly <|> Nothing <$ lookAhead (string ";"))
  where
    subject = slice (pair "(" ")" <|> namedType) <* punct "."
    namedType = identifier *> void (optional (try (trivia *> pair "[" "]")))
    resultType = slice $ do
      _ <- many (choice (map word ["val", "ref", "ptr", "const", "own", "handle", "view"]))
      _ <- optional (word "region" <* punct ":")
      namedType
      optional (try (trivia *> word "in" *> identifier))

nominal :: Parser Definition
nominal = choice
  [ decl "type" $ Brand <$> (punct "=:" *> ordinary) <|> Synonym <$> (punct "=" *> ordinary)
                <|> Contract <$ lookAhead (string ";")
  , decl "array" $ Array <$> bracket <*> (punct ":" *> ordinary)
  , decl "enum" $ Enumeration <$> (punct ":" *> ordinary) <*> curly
  , decl "cap" $ Capability <$> optional (word "extends" *> ordinary) <*> curly
  , decl "region" productShape
  , decl "view" productShape
  , decl "data" $ Sum <$> (punct "=" *> alternative `sepBy1` punct "|")
                <|> Extension <$> (punct "<:" *> ordinary) <*> optional curly
                <|> productShape
  ]
  where
    decl spelling shape = Nominal <$> word spelling <*> ordinary <*> shape
    productShape = Product <$> optional bracket <*> curly
    alternative = (,) <$> ordinary <*> curly
