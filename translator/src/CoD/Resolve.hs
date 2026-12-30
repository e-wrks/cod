module CoD.Resolve (translate) where

import CoD.Body
import qualified CoD.Cpp as C
import CoD.Declaration
import CoD.Header
import CoD.Sources
import Control.Monad (foldM, unless)
import Data.ByteString (ByteString)
import Data.Bifunctor (first)
import Data.Graph (SCC(..), stronglyConnComp)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (catMaybes, fromMaybe, isJust)
import Text.Megaparsec (eof, parseMaybe)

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
    Header _ (Just (Written _ [])) [] _ _ -> Right Map.empty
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
declare :: (Scope, Scope) -> (Int, Item) -> Either String (Scope, Scope)
declare pair@(scope, visible) (n, item) = case item of
  Define (Declaration _ public def) -> case def of
    Routine {receiver = Nothing, routineName = name} -> do
      let headValue = Proc (C.Method n)
      inside <- bind scope name headValue
      outside <- if isJust public then bind visible name headValue else pure visible
      pure (inside, outside)
    Routine {routineName = name} -> at name "unsupported receiver declaration"
    Nominal _ name _ -> at name "unsupported nominal declaration"
    Symbol _ name _ -> at name "unsupported symbol declaration"
    Publication _ -> Right pair
  Binding name _ -> (, visible) <$> bind scope name (Variable (C.Field n))
  Execute _ -> Right pair

-- The spelling of an exported name may precede the local definition.
publish :: Scope -> Scope -> Item -> Either String Scope
publish scope visible (Define (Declaration _ _ (Publication name))) =
  lookupName scope name >>= bind visible name
publish _ visible _ = Right visible

data Pending = Pending Source Revision Scope Name Definition
data Part = Part [C.Field] [(C.Method, Pending)] [C.Statement]

translate :: Closure -> Either String C.Program
translate files = do
  units <- Map.traverseWithKey (\key rev -> (rev,) <$> readBody key rev) files
  let order = stronglyConnComp
        [((key, rev, items), key, [dep | (_, File dep) <- requests (syntax rev)])
        | (key, (rev, items)) <- Map.toList units]
  (_, _, parts) <- foldM form (Map.empty, 0, []) order
  let ready = reverse parts
      prefix = concat [ss | Part _ _ ss <- ready]
      pending = Map.fromList (concat [ms | Part _ ms _ <- ready])
  methods <- demand pending Map.empty (calls prefix)
  pure (C.Program (concat [fs | Part fs _ _ <- ready]) (Map.toList methods) prefix)
  where
    form _ (CyclicSCC _) = Left "unsupported dependency cycle"
    form (published, base, parts) (AcyclicSCC (source, rev, items)) =
      first ((physical "" source ++ ": ") ++) $ do
        let h = syntax rev
            numbered = zip [base..] items
        builtinNames <- catalog source h items
        received <- foldM (receive published) (builtinNames, builtinNames) (requests h)
        (scope, direct) <- foldM declare received numbered
        visible <- foldM (publish scope) direct items
        prefix <- catMaybes <$> traverse (execute scope) numbered
        let fields = [C.Field n | (n, Binding _ _) <- numbered]
            bodies = [(C.Method n, Pending source rev scope name def)
                     | (n, Define (Declaration _ _ def@Routine{routineName = name})) <- numbered]
        pure (Map.insert source visible published, base + length items, Part fields bodies prefix : parts)
    execute scope (n, Binding _ value) = Just . C.Set (C.Field n) <$> condition scope value
    execute scope (_, Execute stmt) = Just <$> statement scope stmt
    execute _ (_, Define _) = Right Nothing

-- Only selected calls create work. Include calls under every guard.
calls :: [C.Statement] -> [C.Method]
calls = concatMap $ \stmt -> case stmt of
  C.Set{} -> []
  C.Exit{} -> []
  C.Call m -> [m]
  C.If _ body -> calls body

type Methods = Map C.Method [C.Statement]

demand :: Map C.Method Pending -> Methods -> [C.Method] -> Either String Methods
demand _ done [] = Right done
demand pending done (m:rest)
  | Map.member m done = demand pending done rest
  | Just (Pending source rev scope name def) <- Map.lookup m pending = do
      body <- case def of
        Routine Nothing (Written _ "proc") Nothing Nothing _ (Written _ inputs)
                (Just (Written _ "void")) Nothing Nothing Nothing (Just block)
          | Just () <- parseMaybe (punct "(" *> punct ")" <* eof) inputs -> readBlock source rev block
        _ -> at name (physical "" source ++ ": unsupported procedure header")
      output <- first ((physical "" source ++ ": ") ++) (traverse (statement scope) body)
      demand pending (Map.insert m output done) (calls output ++ rest)
  | otherwise = Left "missing selected declaration"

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
condition _ (Call name _) = at name "unsupported predicate"
condition _ (Literal value) = at value "expected a condition"
condition _ (Index name _) = at name "unsupported index condition"

bounded :: forall a. (Bounded a, Integral a) => Written Integer -> Either String a
bounded literal@(Written _ n)
  | n >= toInteger (minBound :: a), n <= toInteger (maxBound :: a) = Right (fromInteger n)
  | otherwise = at literal "literal out of range"
