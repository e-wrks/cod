module CoD.Body (readBody, Item(..), Statement(..), Expr(..)) where

import CoD.Header
import CoD.Sources
import Control.Applicative (many, optional, (<|>))
import Text.Megaparsec (between, choice, eof, errorBundlePretty, parse, sepEndBy, takeP)
import Text.Megaparsec.Byte (string)
import qualified Text.Megaparsec.Byte.Lexer as L

data Item = Procedure Name [Statement] | Binding Name Expr | Execute Statement
data Statement = Invoke Name (Written [Expr]) | If Expr [Statement]
data Expr = Numeral (Written Integer) (Maybe Name)
          | Compare Name Name Name Expr

-- Continue in the same byte coordinates as the header, including for
-- diagnostics. Do not let a successful prefix stand for a whole body.
readBody :: Source -> Revision -> Either String [Item]
readBody source rev = case parse body (physical "" source) (original rev) of
  Left errors -> Left (errorBundlePretty errors)
  Right items -> Right items
  where
    ByteOffset start = bodyStart (syntax rev)
    body = takeP Nothing start *> many (item <* semi) <* eof

semi :: Parser ()
semi = () <$ optional (punct ";")

item :: Parser Item
item = choice
  [ Procedure <$> (word "proc" *> ordinary <* punct "(" <* punct ")" <* punct "->" <* word "void") <*> block
  , Binding <$> (word "val" *> ordinary <* punct "<-") <*> expr
  , Execute <$> statement
  ]
  where word = token . keyword

block :: Parser [Statement]
block = between (punct "{") (punct "}") (many (statement <* semi))

statement :: Parser Statement
statement =
  If <$> (token (keyword "if") *> between (punct "(") (punct ")") expr) <*> block
  <|> Invoke <$> ordinary <*> token (located (between (punct "(") (string ")") (expr `sepEndBy` punct ",")))

expr :: Parser Expr
expr = numeral <|> Compare <$> ordinary <* punct "." <*> ordinary <*> op <*> numeral
  where
    op = token (located (choice (map string ["==", "<=", ">"])))
    numeral = Numeral <$> token (located L.decimal) <*> optional (punct ":" *> ordinary)
