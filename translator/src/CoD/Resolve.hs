module CoD.Resolve (translate) where

import CoD.Body
import qualified CoD.Cpp as C
import CoD.Header
import CoD.Sources
import Control.Monad (foldM, unless)
import Data.ByteString (ByteString)
import Data.Graph (SCC(..), stronglyConnComp)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (catMaybes, fromMaybe)

-- After formation a use can see the selected operation, never its route.
data Head = ProcessExit | Arguments | Comparison C.Relation
          | Proc C.Method | Variable C.Field deriving Eq
type Scope = Map ByteString Head

at :: Written a -> String -> Either String b
at (Written site _) message = Left (show site ++ ": " ++ message)

lookupName :: Scope -> Name -> Either String Head
lookupName scope name@(Written _ key) =
  maybe (at name ("unknown or unsupported name " ++ show key)) Right (Map.lookup key scope)

bind :: Scope -> Name -> Head -> Either String Scope
bind scope name@(Written _ key) value = case Map.lookup key scope of
  Just previous | previous /= value -> at name ("conflicting bindings for " ++ show key)
  _ -> Right (Map.insert key value scope)

-- Catalog privileges belong only to the installed declarations. Do not
-- ignore a changed declaration or a new contribution to a comparison.
catalog :: Source -> Header a -> [Item] -> Either String Scope
catalog source h items = case source of
  Source Bundled "os/__modu__.cod" -> case (h, items) of
    (Header Nothing Nothing [] [] _, []) ->
      Right (Map.fromList [("exit", ProcessExit), ("argv", Arguments)])
    _ -> Left "unsupported host declarations"
  Source Bundled "cod/operators/__modu__.cod" -> case (h, items) of
    (Header Nothing Nothing rows [] _, []) -> Map.fromList <$> traverse (row rows)
      [("(==)", 1200, C.Equal), ("(>)", 1300, C.Greater), ("(<=)", 1300, C.AtMost)]
    _ -> Left "unsupported operator declarations"
  _ -> case h of
    Header _ Nothing [] _ _ -> Right Map.empty
    _ -> Left "unsupported defaults or fixities"
  where
    row rows (op, rank, relation) = case
      [(side,n) | Fixity (Written _ side) (Written _ n) (Written _ key) <- rows, key == op] of
        [("left", n)] | n == rank -> Right (op, Comparison relation)
        _ -> Left ("unsupported comparison declaration " ++ show op)

receive :: Map Source Scope -> (Scope, Scope) -> (Request, Provider)
        -> Either String (Scope, Scope)
receive published scopes (Request verb@(Written _ mode) path selection, provider) = do
  available <- case provider of
    File source | Just names <- Map.lookup source published -> Right names
    _ -> at path "unsupported provider"
  let select (local, visible) (Selector Nothing key rename Nothing) = do
        value <- lookupName available key
        let name = fromMaybe key rename
        case mode of
          Use -> (, visible) <$> bind local name value
          Publish -> (local,) <$> bind visible name value
          _ -> at verb "unsupported selection mode"
      select _ other = at (selected other) "unsupported selector"
  foldM select scopes $ case selection of
    Single one -> [one]
    Group (Written _ names) -> names

-- Collect heads before interpreting method bodies. Distinct numbers
-- designate generated members within this launch only.
declare :: Scope -> (Int, Item) -> Either String Scope
declare scope (n, item) = case item of
  Procedure name _ -> bind scope name (Proc (C.Method n))
  Binding name _ -> bind scope name (Variable (C.Field n))
  Execute _ -> Right scope

data Part = Part [C.Field] [(C.Method, [C.Statement])] [C.Statement]

translate :: Closure -> Either String C.Program
translate files = do
  (_, _, parts) <- foldM form (Map.empty, 0, []) order
  let ready = reverse parts
  pure (C.Program (concat [fs | Part fs _ _ <- ready])
                  (concat [ms | Part _ ms _ <- ready])
                  (concat [ss | Part _ _ ss <- ready]))
  where
    order = stronglyConnComp
      [((key, rev), key, [dep | (_, File dep) <- requests (syntax rev)])
      | (key, rev) <- Map.toList files]
    form _ (CyclicSCC _) = Left "unsupported dependency cycle"
    form (published, base, parts) (AcyclicSCC (source, rev)) = do
      items <- readBody source rev
      let h = syntax rev
          numbered = zip [base..] items
      builtinNames <- catalog source h items
      (local, visible) <- foldM (receive published) (builtinNames, builtinNames) (requests h)
      scope <- foldM declare local numbered
      part <- lower scope numbered
      pure (Map.insert source visible published, base + length items, part : parts)

lower :: Scope -> [(Int, Item)] -> Either String Part
lower scope items = do
  methods <- sequence [(C.Method n,) <$> traverse (statement scope) body
                      | (n, Procedure _ body) <- items]
  prefix <- catMaybes <$> traverse execute items
  pure (Part [C.Field n | (n, Binding _ _) <- items] methods prefix)
  where
    execute (n, Binding _ value) = Just . C.Set (C.Field n) <$> condition scope value
    execute (_, Execute stmt) = Just <$> statement scope stmt
    execute (_, Procedure _ _) = Right Nothing

statement :: Scope -> Statement -> Either String C.Statement
statement scope (If test body) = C.If <$> condition scope test <*> traverse (statement scope) body
statement scope (Invoke name inputs@(Written _ args)) = do
  target <- lookupName scope name
  case (target, args) of
    (Proc method, []) -> Right (C.Call method)
    (ProcessExit, [Numeral n Nothing]) -> C.Exit <$> bounded n
    _ -> at inputs "unsupported invocation"

condition :: Scope -> Expr -> Either String C.Condition
condition scope (Compare subject field@(Written _ member) op@(Written site spelling) rhs) = do
  receiver <- lookupName scope subject
  unless (receiver == Arguments && member == "size") (at field "unsupported member")
  operation <- lookupName scope (Written site ("(" <> spelling <> ")"))
  case (operation, rhs) of
    (Comparison relation, Numeral n Nothing) -> C.CompareCount relation <$> bounded n
    _ -> at op "unsupported comparison"
condition _ (Numeral n _) = at n "expected a condition"

bounded :: forall a. (Bounded a, Integral a) => Written Integer -> Either String a
bounded literal@(Written _ n)
  | n >= toInteger (minBound :: a), n <= toInteger (maxBound :: a) = Right (fromInteger n)
  | otherwise = at literal "literal out of range"
