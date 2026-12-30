module CoD.Body (readBody, readBlock, Item(..), Statement(..), Expr(..), RefBinding(..)) where

import CoD.Declaration
import CoD.Header
import CoD.Sources
import qualified Data.ByteString as B
import Control.Applicative (many, optional, (<|>))
import Text.Megaparsec (between, choice, eof, errorBundlePretty, notFollowedBy, try, parse, sepEndBy, takeP)
import Text.Megaparsec.Byte (string)
import qualified Text.Megaparsec.Byte.Lexer as L

data Item = Define Declaration | Binding Name Expr | Execute Statement deriving Show
data RefBinding = RefBinding Name Name Name deriving Show
data Statement = Invoke Name (Written [Expr]) (Maybe [Statement])
               | ReadPointer RefBinding Name (Written [Expr]) Name Name
               | Match Name [Statement] RefBinding [Statement]
               | ReturnNull Name
               | Protect [Statement] Name Name [Statement]
               | Let Name Expr | Assign Name Expr | Assert Expr
               | Install Name Name (Written [Expr])
               | If Expr [Statement] [Statement] | Return Expr
               | OwnHandle Name Name Name (Written [Expr])
               | Acquire Name Name Name (Written [Expr])
               | BuildRegion Name Name Name Name [Name]
               | Record Name Name (Maybe Name) [Name]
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
          | Choose Expr Expr Expr
          | Flag Bool | Negate Expr | Binary Expr Name Expr deriving Show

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
     <*> (word "else" *> (block <|> (pure <$> statement)) <|> pure [])
  <|> Protect <$> (word "try" *> block)
              <*> (word "catch" *> punct "(" *> ordinary)
              <*> (punct ":" *> word "const" *> ordinary <* punct ")") <*> block
  <|> Let <$> (word "val" *> ordinary <* punct "<-") <*> expr
  <|> Assert <$> (word "assert" *> expr)
  <|> Install <$> (word "effect" *> symbol <* punct "<-")
              <*> (word "make" *> word "own" *> word "handle" *> ordinary) <*> arguments
  <|> word "own" *> choice
    [ Acquire <$> (word "region" *> ordinary) <*> (punct ":" *> ordinary)
              <*> (punct "<-" *> ordinary) <*> arguments
    , OwnHandle <$> (word "handle" *> ordinary) <*> (punct ":" *> ordinary)
                <*> (punct "<-" *> word "make" *> word "own" *> word "handle" *> ordinary)
                <*> arguments
    ]
  <|> word "return" *> (regionResult <|> ReturnNull <$> (word "null" *> word "in" *> ordinary) <|> Return <$> expr)
  <|> ReadPointer <$> (word "ptr" *> refBinding <* punct "=") <*> ordinary <*> arguments
          <*> (word "where" *> punct "[" *> ordinary <* punct "->") <*> (ordinary <* punct "]")
  <|> Match <$> (word "case" *> ordinary <* word "of" <* punct "{")
            <*> (word "null" *> punct "->" *> block <* semi)
            <*> (word "ref" *> refBinding <* punct "->")
            <*> (block <* semi <* punct "}")
  <|> For <$> (word "for" *> punct "(" *> ordinary <* word "in")
          <*> (expr <* punct "..") <*> (expr <* punct ")") <*> block
  <|> do
    dest <- word "const" *> word "ref" *> ordinary <* punct "="
    let construct = do
          ty <- word "make" *> ordinary
          let placement = optional (word "in" *> ordinary)
          Construct dest ty <$> arguments <*> placement
            <|> Record dest ty <$> placement <*> nullFields
    construct <|> PlacedCall dest <$> ordinary <*> arguments
      <*> (word "where" *> punct "[" *> ordinary <* punct "->") <*> (ordinary <* punct "]")
  <|> do
    name <- ordinary
    Send name <$> (punct "." *> ordinary) <*> arguments
      <|> Assign name <$> (punct "<-" *> expr)
      <|> Store name <$> (punct "[" *> expr <* punct "]" <* punct "<-") <*> expr
      <|> Invoke name <$> arguments <*> optional block

refBinding :: Parser RefBinding
refBinding = RefBinding <$> ordinary <*> (punct ":" *> word "const" *> ordinary)
                        <*> (word "in" *> ordinary)

regionResult :: Parser Statement
regionResult = do
  width <- word "make" *> word "region" *> punct "(" *> ordinary
  option <- punct "->" *> ordinary <* punct ")"
  root <- punct "{" *> ordinary
  ty <- punct "=" *> word "make" *> ordinary
  fields <- nullFields
  semi *> punct "}"
  pure (BuildRegion width option root ty fields)

nullFields :: Parser [Name]
nullFields = between (punct "{") (punct "}") (many (ordinary <* punct "=" <* word "null" <* semi))

arguments :: Parser (Written [Expr])
arguments = token (located (between (punct "(") (string ")") (expr `sepEndBy` punct ",")))

expr :: Parser Expr
expr = chain ["||"] (chain ["&&"] comparison)
  where
    op tokens = token (located (choice (map string tokens)))
    chain tokens operand = operand >>= more
      where
        more lhs = (Binary lhs <$> op tokens <*> operand >>= more) <|> pure lhs
    comparison = do
      lhs <- sumExpr
      Binary lhs <$> op ["==", "!=", "<=", ">"] <*> sumExpr <|> pure lhs
    sumExpr = chain ["+", "-"] prefix
    prefix = Negate <$> (punct "!" *> prefix) <|> typed
    typed = do
      value <- atom
      Annotate value <$> (punct ":" *> ordinary) <|> pure value
    conditional = Choose <$> (word "if" *> between (punct "(") (punct ")") expr)
                         <*> between (punct "{") (punct "}") expr
                         <*> (word "else" *> between (punct "{") (punct "}") expr)
    atom = conditional <|> numeral <|> Flag True <$ word "true" <|> Flag False <$ word "false"
       <|> Supply <$> symbol <|> Literal <$> slice quoted
       <|> between (punct "(") (punct ")") expr <|> named
    named = do
      name <- ordinary
      choice
        [ Call name <$> arguments
        , Index name <$> token (located (between (punct "[") (string "]") (expr `sepEndBy` punct ",")))
        , Field name <$> (token (try (string "." <* notFollowedBy (string "."))) *> ordinary)
        , pure (Local name)
        ]
    numeral = Numeral <$> token (located L.decimal) <*> optional (punct ":" *> ordinary)
