module CoD.Calls
  ( Signatures, signatures, selectedMethod, Parameters, parametersOf, arity
  , invocation, textInput, unshadowed, bounded
  ) where

import CoD.Body
import qualified CoD.Cpp as C
import CoD.Declaration
import CoD.Header
import CoD.World
import Control.Monad (unless)
import Data.ByteString (ByteString)
import qualified Data.ByteString as B
import Data.List (tails)
import Data.Map.Lazy (Map)
import qualified Data.Map.Lazy as Map
import qualified Data.Set as Set
import Text.Megaparsec (between, parseMaybe, sepEndBy, setOffset)

data Refinement = Plain | NulFree deriving Eq
data Owner = Launch | Image | Role ByteString deriving Eq
data Loan = Loan Refinement Owner C.Text
data Formal = Formal ByteString Refinement ByteString
data Signature = Signature [Formal] (Maybe C.Output)

type Parameters = Map ByteString Loan
type Signatures = Map C.Method (Either String Signature)

-- Demand the header once using its declaring interpretation. A failure
-- stays in the family and blocks selection instead of removing a rival.
signatures :: [Unit] -> Signatures
signatures units = Map.fromList
  [(C.Method n, signature scope def) | Unit _ _ scope items <- units
  , (n, Define (Declaration _ _ def@Routine{})) <- items]

signature :: Scope -> Definition -> Either String Signature
signature scope (Routine Nothing (Written _ "proc") Nothing Nothing name params
                          output Nothing roles Nothing _) = do
  inputs <- inside params (between (punct "(") (punct ")") (input `sepEndBy` punct ","))
  owners <- maybe (Right []) (\group -> inside group
    (between (punct "[") (punct "]") (owner `sepEndBy` punct ","))) roles
  formals <- traverse formal inputs
  let declared = [key | Written _ key <- owners]
      used = [key | Formal _ _ key <- formals]
  unless (Set.fromList declared == Set.fromList used &&
          Set.size (Set.fromList declared) == length declared)
    (at name "unsupported owner roles")
  pure (Signature formals (resultType =<< output))
  where
    inside (Written (Site (ByteOffset start) _) bytes) p =
      maybe (at name "unsupported procedure header") Right (parseMaybe (setOffset start *> p) bytes)
    owner = word "const" *> word "owner" *> ordinary
    input = (,,) <$> ordinary <*> (punct ":" *> word "const" *> ordinary) <*> (word "in" *> ordinary)
    formal (Written _ label, ty@(Written _ key), Written _ role)
      | builtinType scope ty, key == "String" = Right (Formal label Plain role)
      | builtinType scope ty, key == "CString" = Right (Formal label NulFree role)
      | otherwise = at ty "unsupported text input"
    resultType ty@(Written _ key)
      | builtinType scope ty, key == "Int32" = Just C.Int32Result
      | builtinType scope ty, key == "void" = Just C.Void
      | otherwise = Nothing
signature _ _ = Left "unsupported callable header"

parametersOf :: Signature -> Parameters
parametersOf (Signature formals _) = Map.fromList
  [(key, Loan ty (Role owner) (C.Parameter i)) | (i, Formal key ty owner) <- zip [0..] formals]

arity :: Signature -> Int
arity (Signature formals _) = length formals

selectedMethod :: Signatures -> C.Method -> Either String (Signature, C.Output)
selectedMethod table method = do
  sig@(Signature _ output) <- headerFor table method
  maybe (Left "unsupported selected result") (Right . (sig,)) output

headerFor :: Signatures -> C.Method -> Either String Signature
headerFor table method = Map.findWithDefault (Left "missing method header") method table

unshadowed :: Scope -> Parameters -> Name -> Either String Head
unshadowed scope locals name@(Written _ key)
  | Map.member key locals = at name "unsupported parameter use"
  | otherwise = lookupName scope name

-- The caller supplies the same launch owner at any position. Two
-- independent role names in the declaration do not require inequality.
applicable :: [Loan] -> Signature -> Bool
applicable args (Signature formals _) =
  length args == length formals && all accepts pairs &&
  all (\((Formal _ _ a, Loan _ x _),(Formal _ _ b, Loan _ y _)) -> a /= b || x == y)
      [(p,q) | p:rest <- tails pairs, q <- rest]
  where
    pairs = zip formals args
    accepts (Formal _ demand _, Loan supplied _ _) = demand == Plain || supplied == NulFree

-- Only compare equalities of otherwise aligned signatures.
stronger :: Signature -> Signature -> Bool
stronger (Signature a _) (Signature b _) =
  map kindOf a == map kindOf b && required b `Set.isProperSubsetOf` required a
  where
    kindOf (Formal _ ty _) = ty
    required fields = Set.fromList
      [(i,j) | (i, Formal _ _ x):rest <- tails (zip [0::Int ..] fields)
             , (j, Formal _ _ y) <- rest, x == y]

invocation :: Signatures -> Scope -> Parameters -> Name -> Written [Expr]
           -> Either String (C.Invocation, C.Output)
invocation table scope locals name inputs@(Written _ args) = do
  target <- unshadowed scope locals name
  methods <- case target of
    Family _ -> traverse free (Set.toList (contributions scope target))
    _ -> at name "unsupported callable"
  candidates <- traverse prepare methods
  actual <- traverse (loan scope locals) args
  let fits = filter (applicable actual . snd) candidates
      best (_, sig) = not (any (\(_, other) -> stronger other sig) fits)
  case filter best fits of
    [(m, Signature _ (Just output))] ->
      pure (C.Invoke m [value | Loan _ _ value <- actual], output)
    [(_, Signature _ Nothing)] -> at name "unsupported selected result"
    [] -> at inputs "unsupported invocation"
    _ -> at name "unresolved overload"
  where
    free (Free (Method n)) = Right (C.Method n)
    free _ = at name "unsupported family contribution"
    prepare method = case headerFor table method of
      Left err -> at inputs ("unsupported invocation: " ++ err)
      Right sig -> pure (method, sig)

textInput :: Scope -> Parameters -> Expr -> Either String C.Text
textInput scope locals arg = do
  Loan _ _ value <- loan scope locals arg
  pure value

loan :: Scope -> Parameters -> Expr -> Either String Loan
loan scope locals (Index name indices@(Written _ args)) = do
  target <- unshadowed scope locals name
  case (target, args) of
    (Builtin Arguments, [Numeral n Nothing]) -> Loan NulFree Launch . C.Argument <$> bounded n
    _ -> at indices "unsupported indexed input"
loan _ _ (Literal literal@(Written _ raw))
  | "\"\"\"" `B.isPrefixOf` raw || B.elem 92 raw = at literal "unsupported text literal"
  | otherwise = let bytes = B.init (B.tail raw)
                    ty = if B.elem 0 bytes then Plain else NulFree
                in Right (Loan ty Image (C.Image bytes))
loan _ locals (Local name@(Written _ key)) =
  maybe (at name "expected a text parameter") Right (Map.lookup key locals)
loan _ _ (Numeral n _) = at n "unsupported invocation input"
loan _ _ (Field _ name) = at name "unsupported field input"
loan _ _ (Compare _ op _) = at op "unsupported comparison input"
loan _ _ (Call name _) = at name "unsupported text producer"

bounded :: forall a. (Bounded a, Integral a) => Written Integer -> Either String a
bounded literal@(Written _ n)
  | n >= toInteger (minBound :: a), n <= toInteger (maxBound :: a) = Right (fromInteger n)
  | otherwise = at literal "literal out of range"
