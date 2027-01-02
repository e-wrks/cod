module CoD.Body (readBody, readBlock, readArm, refBinding, Item(..), Statement(..), CasePattern(..), PayloadBinding(..), CallTail(..), Expr(..), Receipt(..), Clause, RefBinding(..), Initial(..), Transfer(..)) where

import CoD.Declaration
import CoD.Header
import CoD.Sources
import qualified Data.ByteString as B
import Control.Applicative (some, many, optional, (<|>))
import Text.Megaparsec (between, choice, eof, errorBundlePretty, lookAhead, notFollowedBy, try, parse, sepBy, sepBy1, sepEndBy, takeP)
import Text.Megaparsec.Byte (string)
import qualified Text.Megaparsec.Byte.Lexer as L

data Item = Define Declaration | Binding Name Expr | Execute Statement deriving Show
data RefBinding = RefBinding Name (Maybe Name) Name Name deriving Show
type Clause = [(Name, Maybe Name)]
data Receipt = NoResult | FixedLoan Name | Cursor RefBinding deriving Show
data Transfer = AssignValue | AssignLink deriving (Eq, Show)
data Initial = Initial Name Transfer Expr deriving Show
data CallTail = OrdinaryCall (Maybe Name) | SuppliedGroup [Statement] | FullBody [Statement] deriving Show
data PayloadBinding = ValueField Name | LinkField Name Name deriving Show
data CasePattern = Fallback | Tag Name [PayloadBinding] | Null | Bind RefBinding deriving Show
data Statement = ReceiveWords (Written [Name]) Name (Written [Expr]) | Invoke Name (Written [Expr]) CallTail
               | ReadPointer RefBinding Expr (Maybe (Name, Name))
               | Case (Written Expr) [(CasePattern, [Statement])]
               | ReceiveScopes Receipt Name Clause [Expr]
               | ForwardScopes Name (Written [Expr]) Clause
               | ReturnScope Name Clause [Statement]
               | ReceiveView Name Name (Written [Expr]) | ReturnView (Written [(Expr,Name)])
               | Receive Name Expr
               | ReturnNull Name | ReturnPlaced Name (Written [Expr]) Name (Maybe Name) | Leave | While Expr [Statement]
               | Alias Name Expr | ScalarRef Name Name Expr
               | Delay (Written [Statement]) | LocalBlock (Written [Statement])
               | Protect [Statement] Name Name [Statement]
               | Let Name Expr | Assign Name Expr (Maybe Name) | Augment Name Name Expr | Assert Expr
               | Touch Name | BindProcedure Name | BindBits Name Expr | BindReference Name Expr
               | SetInstalled Name Name Name Expr
               | Initialize Name Name (Written [Expr])
               | Behave Name Name (Written [Expr]) | InstallHere Name Name [Statement]
               | BorrowView Name Name Name | Install Name Name (Written [Expr])
               | If Expr [Statement] [Statement] | Return Expr
               | OwnHandle Name Name Name (Written [Expr])
               | Acquire Name Name Name (Written [Expr])
               | BuildRegion Name Name [Initial]
               | Record Name Name (Maybe Name) [Initial]
               | SetField Expr Initial (Maybe Name) | Rebind Name Expr (Maybe Name)
               | Construct Name Name (Written [Expr]) (Maybe Name)
               | SuppliedBinding Receipt (Maybe Expr) Name [([Name], CallTail)] (Written [Expr])
               | PlacedCall Name Name (Written [Expr]) Name Name
               | For Name Expr Expr [Statement]
               | Store Name Expr Expr
               | Send Expr Name (Written [Expr]) CallTail deriving Show
data Expr = Numeral (Written Integer) (Maybe Name)
          | Literal Slice | PlacedInput (Maybe Name) Name (Written [Expr]) Name Name | InlineBody [Name] (Written CallTail)
          | Call Name (Written [Expr]) | Dotted Name Name (Written [Expr])
          | Index Expr (Written [Expr])
          | Installed Name Name Name
          | Dispatch Bool Name (Written [Expr]) | Supply Name
          | Local Name
          | Branch (Written Expr) [(CasePattern, Expr)] | Field Expr Name | Absent Name (Maybe Name) | Fieldless Name | Make Name (Maybe Name) [Initial]
          | Annotate Expr Name
          | Choose Expr Expr Expr
          | Flag Bool | Negate Expr | Binary Expr Name Expr
          | Chain Expr Name Expr [(Name, Expr)] deriving Show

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
readBlock = readSlice block

-- One grouped constructor arm. Keep its local input names separate
-- from the public labels and preserve the order of destination writes.
readArm :: Source -> Revision -> Slice -> Either String ([(Name, Name)], [Initial])
readArm = readSlice $ between (punct "{") (punct "}") $ do
  let field = (,) <$> ordinary <*> (punct ":" *> ordinary)
  params <- between (punct "(") (punct ")") (field `sepEndBy` punct ",")
  (params,) <$> (punct "=>" *> initializers)

readSlice :: Parser a -> Source -> Revision -> Slice -> Either String a
readSlice reader source rev (Written (Site (ByteOffset start) (ByteOffset past)) _) =
  case parse (takeP Nothing start *> reader <* eof) (physical "" source) (B.take past (original rev)) of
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

scopedBody :: Parser [Statement]
scopedBody = (pure . LocalBlock <$> located fullBody) <|> block

statement :: Parser Statement
statement =
  If <$> (word "if" *> between (punct "(") (punct ")") expr) <*> (scopedBody <|> (pure <$> statement))
     <*> (word "else" *> (scopedBody <|> (pure <$> statement)) <|> pure [])
  <|> ReceiveWords <$> braces (word "val" *> ordinary <* punct "<-") <*> (punct ":=" *> ordinary) <*> arguments
  <|> Protect <$> (word "try" *> block)
              <*> (word "catch" *> punct "(" *> ordinary)
              <*> (punct ":" *> word "const" *> ordinary <* punct ")") <*> block
  <|> Delay <$> (word "defer" *> located block)
  <|> do
    name <- punct "(" *> ordinary
    let discard = Just <$> (punct ")" *> punct ":" *> ordinary)
        fieldWrite = do
          dest <- Installed name <$> (punct "::" *> symbol) <*> (punct "." *> ordinary)
              <|> pure (Local name)
          (target, field) <- punct "." *> ordinary >>= assignment dest
          SetField target field <$> discard
    Assign name <$> (punct "<-" *> expr) <*> discard
      <|> Rebind name <$> (punct "=" *> preparedInput) <*> discard
      <|> fieldWrite
  <|> do
    key <- try (optional (word "const") *> word "val") *> ordinary <* punct "<-"
    rhs <- expr
    Let key <$> withTrailingBody rhs
  <|> Assert <$> (word "assert" *> expr)
  <|> Touch <$> (word "touch" *> symbol)
  <|> SetField <$> (Supply <$> symbol <* punct ".") <*> (Initial <$> ordinary <*> pure AssignValue <* punct "<-" <*> expr) <*> pure Nothing
  <|> Behave <$> (word "behave" *> ordinary <* punct "::") <*> symbol <*> arguments
  <|> word "effect" *> choice
    [ BindProcedure <$> (word "proc" *> symbol)
    , Initialize <$> (word "init" *> ordinary <* punct "::") <*> symbol <*> arguments
    , do
        cap <- ordinary <* punct "::"
        member <- symbol <* punct "="
        BorrowView cap member <$> try ordinary
          <|> InstallHere cap member <$> (punct "(" *> punct ")" *> punct "=>" *> block)
    , do
        name <- symbol
        BindReference name <$> (punct "=" *> expr)
          <|> punct "<-" *> (Install name <$> (try (word "make" *> word "own") *> word "handle" *> ordinary) <*> arguments
                             <|> BindBits name <$> expr)
    ]
  <|> word "own" *> choice
    [ Acquire <$> (word "region" *> ordinary) <*> (punct ":" *> ordinary)
              <*> (punct "<-" *> ordinary) <*> arguments
    , OwnHandle <$> (word "handle" *> ordinary) <*> (punct ":" *> ordinary)
                <*> (punct "<-" *> word "make" *> word "own" *> word "handle" *> ordinary)
                <*> arguments
    ]
  <|> Alias <$> (word "var" *> ordinary) <*> (punct "->" *> expr)
  <|> ReceiveView <$> (word "view" *> ordinary) <*> (punct ":=" *> ordinary) <*> arguments
  <|> word "return" *> (ReturnView <$> braces ((,) <$> expr <*> (punct "->" *> ordinary))
                        <|> scopeCall <|> construction <|> ReturnNull <$> (word "null" *> word "in" *> ordinary)
                        <|> Leave <$ lookAhead (string "}" <|> string ";") <|> returning)
  <|> While <$> (word "while" *> between (punct "(") (punct ")") expr) <*> scopedBody
  <|> do
    dest <- word "ptr" *> refBinding <* punct "="
    rhs <- expr
    case rhs of
      Call callee args@(Written _ (InlineBody{}:_)) -> suppliedReceipt (Cursor dest) callee args
      _ -> ReadPointer dest rhs <$> optional ownerClause
  <|> cases Case scopedBody
  <|> For <$> (word "for" *> punct "(" *> ordinary <* word "in")
          <*> (expr <* punct "..") <*> (expr <* punct ")") <*> scopedBody
  <|> do
    dest <- word "ref" *> ordinary <* punct "="
    constructionAt dest (Just <$> (word "in" *> ordinary)) <|> Receive dest . Local <$> ordinary
  <|> do
    dest <- word "const" *> word "ref" *> ordinary <* punct "="
    constructionAt dest (optional (word "in" *> ordinary)) <|> do
      rhs <- expr
      case rhs of
        Call callee args@(Written _ (InlineBody{}:_)) -> suppliedReceipt (FixedLoan dest) callee args
        Call callee args -> uncurry (PlacedCall dest callee args) <$> ownerClause <|> pure (Receive dest rhs)
        _ -> pure (Receive dest rhs)
  <|> do
    name <- ordinary
    let group receiver callee inputs = do
          binder <- try parameter
          body <- suppliedBody
          pure (SuppliedBinding NoResult receiver callee [(binder,body)] inputs)
        member subject field =
          (do inputs <- arguments
              group (Just subject) field inputs
                <|> Send subject field inputs <$> (FullBody <$> fullBody <|> ordinaryTail))
          <|> (punct "." *> ordinary >>= member (Field subject field))
          <|> SetField subject <$> initial field <*> pure Nothing
        installed = do
          sym <- punct "::" *> symbol
          field <- punct "." *> ordinary
          SetInstalled name sym field <$> (punct "<-" *> expr)
            <|> (punct "." *> ordinary >>= member (Installed name sym field))
    (punct "." *> ordinary >>= member (Local name))
      <|> installed
      <|> Rebind name <$> (punct "=" *> preparedInput) <*> pure Nothing
      <|> Augment name <$> token (located (string "<-:+")) <*> expr
      <|> Assign name <$> (punct "<-" *> expr) <*> pure Nothing
      <|> do
        subscript@(Written _ args) <- indices
        (punct "." *> ordinary >>= member (Index (Local name) subscript))
          <|> case args of
            [idx] -> Store name idx <$> (punct "<-" *> expr)
            _ -> fail "expected one index"
      <|> do
        inputs <- arguments
        group Nothing name inputs <|> Invoke name inputs <$> (suppliedBody <|> ordinaryTail)

ordinaryTail :: Parser CallTail
ordinaryTail = OrdinaryCall <$> optional (punct ":" *> ordinary)

ownerClause :: Parser (Name, Name)
ownerClause = (,) <$> (word "where" *> punct "[" *> ordinary <* punct "->")
                  <*> (ordinary <* punct "]")

-- Parse the subject independently of the form of the arms. Only the
-- resolved operand says whether to test presence, an enum code or a sum tag.
cases :: (Written Expr -> [(CasePattern,a)] -> b) -> Parser a -> Parser b
cases build body = do
  subject <- word "case" *> located preparedInput <* word "of"
  let field = ValueField <$> (word "val" *> ordinary <* punct "<-")
          <|> LinkField <$> (word "const" *> word "ref" *> ordinary) <*> (punct "=" *> ordinary)
      pattern' = Null <$ word "null" <|> Fallback <$ word "_"
             <|> Bind <$> (word "ref" *> refBinding)
             <|> Tag <$> ordinary <*> (maybe [] (\(Written _ names) -> names) <$> optional (braces field))
      arm = (,) <$> pattern' <*> (punct "->" *> body <* semi)
  build subject <$> between (punct "{") (punct "}") (some arm)

returning :: Parser Statement
returning = do
  rhs <- expr
  case rhs of
    Branch subject arms -> pure (Case subject [(pat,[Return answer]) | (pat,answer) <- arms])
    Call name args -> do
      clause <- optional scopeClause
      case clause of
        Just [(owner,label)] -> pure (ReturnPlaced name args owner label)
        Just bindings -> pure (ForwardScopes name args bindings)
        Nothing -> Return <$> withTrailingBody rhs
    _ -> Return <$> withTrailingBody rhs

-- In a value context place the trailing full body in the first
-- explicit slot, leaving the receiver and all ordinary inputs intact.
withTrailingBody :: Expr -> Parser Expr
withTrailingBody expr' = case expr' of
  Dispatch saved name args -> Dispatch saved name <$> attach args
  Call name args -> Call name <$> attach args
  Dotted receiver name args -> Dotted receiver name <$> attach args
  _ -> pure expr'
  where
    attach args@(Written site written) = do
      trailing <- optional (InlineBody [] <$> located (FullBody <$> fullBody))
      pure (maybe args (\body -> Written site (body : written)) trailing)

constructionAt :: Name -> Parser (Maybe Name) -> Parser Statement
constructionAt dest placement = do
  ty <- word "make" *> ordinary
  Construct dest ty <$> arguments <*> placement
    <|> try (ScalarRef dest ty <$> between (punct "{") (punct "}") expr)
    <|> Record dest ty <$> placement <*> initializers

assignment :: Expr -> Name -> Parser (Expr,Initial)
assignment dest field =
  (punct "." *> ordinary >>= assignment (Field dest field)) <|> (dest,) <$> initial field

refBinding :: Parser RefBinding
refBinding = RefBinding <$> ordinary <*> (punct ":" *> optional (word "const")) <*> ordinary
                        <*> (word "in" *> ordinary)

-- An explicit binder clause specializes the scoped supplier contract.
-- Otherwise select from all the arguments in their written positions.
suppliedReceipt :: Receipt -> Name -> Written [Expr] -> Parser Statement
suppliedReceipt dest callee inputs@(Written _ args) =
  ReceiveScopes dest callee <$> scopeClause <*> pure args
    <|> pure (SuppliedBinding dest Nothing callee [] inputs)

suppliedBody :: Parser CallTail
suppliedBody = FullBody <$> fullBody <|> SuppliedGroup <$> block

parameter :: Parser [Name]
parameter = lambdaParameters (ordinary `sepBy1` punct ",")

lambdaParameters :: Parser [Name] -> Parser [Name]
lambdaParameters names = between (punct "(") (punct ")") names <* punct "=>"

initializers :: Parser [Initial]
initializers = between (punct "{") (punct "}") (many ((ordinary >>= initial) <* semi))

initial :: Name -> Parser Initial
initial field = Initial field <$> (AssignLink <$ punct "=" <|> AssignValue <$ punct "<-")
  <*> preparedInput

recordMake :: Parser Expr
recordMake = Make <$> (word "make" *> ordinary) <*> optional (word "in" *> ordinary) <*> initializers

-- The actual closing braces can have trivia between them.
scopeCall :: Parser Statement
scopeCall = do
  name <- try (ordinary <* punct "(" <* punct ")" <* lookAhead (word "where"))
  ReturnScope name <$> scopeClause <*> fullBody

scopeClause :: Parser Clause
scopeClause = do
  let actual = (,) <$> ordinary <*> optional (punct "->" *> ordinary)
  word "where" *> between (punct "[") (punct "]") (actual `sepEndBy` punct ",")

fullBody :: Parser [Statement]
fullBody = between (punct "{{") (punct "}" *> punct "}") (many (statement <* semi))

construction :: Parser Statement
construction = word "make" *> (region <|> productResult)
  where
    region = do
      width <- try (word "region" *> punct "(") *> ordinary
      option <- punct "->" *> ordinary <* punct ")"
      BuildRegion width option <$> initializers
    productResult = do
      name <- ordinary
      Return <$> (Make name <$> optional (word "in" *> ordinary) <*> initializers
               <|> Fieldless name <$ lookAhead (string ";" <|> string "}"))

arguments :: Parser (Written [Expr])
arguments = token (located (between (punct "(") (string ")") (argument `sepEndBy` punct ",")))
  where
    argument = InlineBody <$> try (lambdaParameters (ordinary `sepBy` punct ",")) <*> located suppliedBody
           <|> preparedInput

-- A nested call can name its destination in either a call argument or
-- a field initializer. Keep the placement with the call in both forms.
preparedInput :: Parser Expr
preparedInput = do
  arg <- expr
  case arg of
    Call name args -> uncurry (PlacedInput Nothing name args) <$> ownerClause <|> pure arg
    Dotted subject name args -> uncurry (PlacedInput (Just subject) name args) <$> ownerClause <|> pure arg
    _ -> pure arg

indices :: Parser (Written [Expr])
indices = token (located (between (punct "[") (string "]") (expr `sepEndBy` punct ",")))

expr :: Parser Expr
expr = chain ["||"] (chain ["&&"] infixes)
  where
    op tokens = token (located (choice (map string tokens)))
    chain tokens operand = operand >>= more
      where
        more lhs = (Binary lhs <$> op tokens <*> operand >>= more) <|> pure lhs
    -- Each explicit group has its own sequence. Family rank becomes
    -- available only after forming this body's interpretation.
    infixes = do
      lhs <- prefix
      let identity = do
            name@(Written (Site start _) _) <- word "is"
            negative <- optional (word "not")
            pure $ case negative of
              Just (Written (Site _ end) _) -> Written (Site start end) "is not"
              Nothing -> name
          operator = identity <|> notFollowedBy (string "->" <|> string "<-") *> op ["==", "!=", "<=", ">=", "<", ">", "+", "-", "*", "/", "%"]
      Chain lhs <$> operator <*> prefix <*> many ((,) <$> operator <*> prefix) <|> pure lhs
    prefix = Negate <$> (punct "!" *> prefix) <|> typed
    typed = do
      value <- atom
      Annotate value <$> (punct ":" *> ordinary) <|> pure value
    conditional = Choose <$> (word "if" *> between (punct "(") (punct ")") expr)
                         <*> valueBranch <*> (word "else" *> valueBranch)
    valueBranch = between (punct "{") (punct "}") (expr >>= withTrailingBody)
    atom = recordMake <|> cases Branch expr <|> conditional <|> numeral <|> Flag True <$ word "true" <|> Flag False <$ word "false"
       <|> Absent <$> word "null" <*> optional (word "in" *> ordinary)
       <|> Dispatch <$> (True <$ word "perform" <|> False <$ word "behave") <*> symbol <*> arguments
       <|> do
          name <- symbol
          Call name <$> arguments <|> Field (Supply name) <$> (punct "." *> ordinary)
            <|> pure (Supply name)
       <|> Literal <$> slice quoted
       <|> between (punct "(") (punct ")") expr <|> named
    named = do
      name <- ordinary
      base <- choice
        [ Installed name <$> (punct "::" *> symbol) <*> (punct "." *> ordinary)
        , Dotted name <$> try (punct "." *> ordinary <* lookAhead (punct "(")) <*> arguments
        , Call name <$> arguments
        , pure (Local name)
        ]
      let field = flip Field <$> (token (try (string "." <* notFollowedBy (string "."))) *> ordinary)
      foldl (flip ($)) base <$> many (field <|> flip Index <$> indices)
    numeral = Numeral <$> token (located L.decimal) <*> optional (punct ":" *> ordinary)
