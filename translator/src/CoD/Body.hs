module CoD.Body (readBody, readBlock, Item(..), Statement(..), Expr(..)) where

import CoD.Declaration
import CoD.Header
import CoD.Sources
import qualified Data.ByteString as B
import Control.Applicative (many, optional, (<|>))
import Text.Megaparsec (between, choice, eof, errorBundlePretty, parse, sepEndBy, takeP)
import Text.Megaparsec.Byte (string)
import qualified Text.Megaparsec.Byte.Lexer as L

data Item = Define Declaration | Binding Name Expr | Execute Statement deriving Show
data Statement = Invoke Name (Written [Expr]) (Maybe [Statement])
               | Protect [Statement] Name Name [Statement]
               | Install Name Name (Written [Expr])
               | If Expr [Statement] | Return Expr
               | Acquire Name Name Name (Written [Expr])
               | BuildRegion Name Name Name Name [Name]
               | Construct Name Name (Written [Expr]) (Maybe Name)
               | PlacedCall Name Name (Written [Expr]) Name Name
               | For Name Expr Expr [Statement]
               | Store Name Expr Expr
               | Send Name Name (Written [Expr]) deriving Show
data Expr = Numeral (Written Integer) (Maybe Name)
          | Literal Slice
          | Call Name (Written [Expr])
          | Index Name (Written [Expr])
          | Supply Name
          | Local Name
          | Field Name Name
          | Annotate Expr Name
          | Compare Expr Name Expr deriving Show

-- Continue in the same byte coordinates as the header.
readBody :: Source -> Revision -> Either String [Item]
readBody source rev = case parse body (physical "" source) (original rev) of
  Left errors -> Left (errorBundlePretty errors)
  Right items -> Right items
  where
    ByteOffset start = bodyStart (syntax rev)
    body = takeP Nothing start *> many (item <* semi) <* eof

-- Run the statement reader only on the selected routine's own block.
readBlock :: Source -> Revision -> Slice -> Either String [Statement]
readBlock source rev (Written (Site (ByteOffset start) (ByteOffset past)) _) =
  case parse (takeP Nothing start *> block <* eof) (physical "" source) (B.take past (original rev)) of
    Left errors -> Left (errorBundlePretty errors)
    Right statements -> Right statements

semi :: Parser ()
semi = () <$ optional (punct ";")

item :: Parser Item
item = choice
  [ Define <$> declaration
  , Binding <$> (word "val" *> ordinary <* punct "<-") <*> expr
  , Execute <$> statement
  ]

block :: Parser [Statement]
block = between (punct "{") (punct "}") (many (statement <* semi))

statement :: Parser Statement
statement =
  If <$> (word "if" *> between (punct "(") (punct ")") expr) <*> (block <|> (pure <$> statement))
  <|> Protect <$> (word "try" *> block)
              <*> (word "catch" *> punct "(" *> ordinary)
              <*> (punct ":" *> word "const" *> ordinary <* punct ")") <*> block
  <|> Install <$> (word "effect" *> symbol <* punct "<-")
              <*> (word "make" *> word "own" *> word "handle" *> ordinary) <*> arguments
  <|> Acquire <$> (word "own" *> word "region" *> ordinary)
              <*> (punct ":" *> ordinary) <*> (punct "<-" *> ordinary) <*> arguments
  <|> word "return" *> (regionResult <|> Return <$> expr)
  <|> For <$> (word "for" *> punct "(" *> ordinary <* word "in")
          <*> (expr <* punct "..") <*> (expr <* punct ")") <*> block
  <|> do
    dest <- word "const" *> word "ref" *> ordinary <* punct "="
    Construct dest <$> (word "make" *> ordinary) <*> arguments <*> optional (word "in" *> ordinary)
      <|> PlacedCall dest <$> ordinary <*> arguments
            <*> (word "where" *> punct "[" *> ordinary <* punct "->") <*> (ordinary <* punct "]")
  <|> do
    name <- ordinary
    Send name <$> (punct "." *> ordinary) <*> arguments
      <|> Store name <$> (punct "[" *> expr <* punct "]" <* punct "<-") <*> expr
      <|> Invoke name <$> arguments <*> optional block

regionResult :: Parser Statement
regionResult = do
  width <- word "make" *> word "region" *> punct "(" *> ordinary
  option <- punct "->" *> ordinary <* punct ")"
  root <- punct "{" *> ordinary
  ty <- punct "=" *> word "make" *> ordinary
  fields <- between (punct "{") (punct "}") (many (ordinary <* punct "=" <* word "null" <* semi))
  semi *> punct "}"
  pure (BuildRegion width option root ty fields)

arguments :: Parser (Written [Expr])
arguments = token (located (between (punct "(") (string ")") (expr `sepEndBy` punct ",")))

expr :: Parser Expr
expr = do
  left <- typed
  (Compare left <$> op <*> typed) <|> pure left
  where
    op = token (located (choice (map string ["==", "<=", ">"])))
    typed = do
      value <- atom
      Annotate value <$> (punct ":" *> ordinary) <|> pure value
    atom = numeral <|> Supply <$> symbol <|> Literal <$> slice quoted <|> do
      name <- ordinary
      choice
        [ Call name <$> arguments
        , Index name <$> token (located (between (punct "[") (string "]") (expr `sepEndBy` punct ",")))
        , Field name <$> (punct "." *> ordinary)
        , pure (Local name)
        ]
    numeral = Numeral <$> token (located L.decimal) <*> optional (punct ":" *> ordinary)
