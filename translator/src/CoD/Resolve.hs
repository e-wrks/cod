module CoD.Resolve (translate) where

import CoD.Body
import qualified CoD.Cpp as C
import CoD.Declaration
import CoD.Header
import CoD.Sources
import CoD.World
import qualified Data.Set as Set
import Control.Monad (unless)
import Data.Bifunctor (first)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (catMaybes)
import Text.Megaparsec (eof, parseMaybe)

data Pending = Pending Source Revision Scope Name Definition

translate :: Closure -> Either String C.Program
translate files = do
  units <- formClosure files
  let fields = [C.Field n | Unit _ _ _ items <- units, (n, Binding _ _) <- items]
      pending = Map.fromList
        [(C.Method n, Pending source rev scope name def)
        | Unit source rev scope items <- units
        , (n, Define (Declaration _ _ def@Routine{routineName = name})) <- items]
  prefix <- concat <$> traverse begin units
  methods <- demand pending Map.empty (calls prefix)
  pure (C.Program fields (Map.toList methods) prefix)
  where
    begin (Unit source _ scope items) =
      first ((physical "" source ++ ": ") ++) (catMaybes <$> traverse (execute scope) items)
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
  case (target, Set.toList (contributions scope target), args) of
    (Family _, [Free (Method n)], []) -> Right (C.Call (C.Method n))
    (Builtin ProcessExit, [], [Numeral n Nothing]) -> C.Exit <$> bounded n
    _ -> at inputs "unsupported invocation"

condition :: Scope -> Expr -> Either String C.Condition
condition scope (Compare subject field@(Written _ member) op@(Written site spelling) rhs) = do
  receiver <- lookupName scope subject
  unless (receiver == Builtin Arguments && member == "size") (at field "unsupported member")
  operation <- lookupName scope (Written site ("(" <> spelling <> ")"))
  unless (Set.null (contributions scope operation)) (at op "unsupported comparison overload")
  case (operation, rhs) of
    (Builtin Equal, Numeral n Nothing) -> C.CompareCount C.Equal <$> bounded n
    (Builtin Greater, Numeral n Nothing) -> C.CompareCount C.Greater <$> bounded n
    (Builtin AtMost, Numeral n Nothing) -> C.CompareCount C.AtMost <$> bounded n
    _ -> at op "unsupported comparison"
condition _ (Numeral n _) = at n "expected a condition"
condition _ (Call name _) = at name "unsupported predicate"
condition _ (Literal value) = at value "expected a condition"
condition _ (Index name _) = at name "unsupported index condition"

bounded :: forall a. (Bounded a, Integral a) => Written Integer -> Either String a
bounded literal@(Written _ n)
  | n >= toInteger (minBound :: a), n <= toInteger (maxBound :: a) = Right (fromInteger n)
  | otherwise = at literal "literal out of range"
