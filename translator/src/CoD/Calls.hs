module CoD.Calls
  ( Signatures, signatures, selectedMethod, Parameters, parametersOf, passing
  , invocation, memberCall, construct, appendPiece, textInput, unshadowed, bounded
  ) where

import CoD.Body
import qualified CoD.Cpp as C
import CoD.Declaration
import CoD.Header
import CoD.World
import Control.Applicative (optional)
import Control.Monad (unless)
import Data.Maybe (isJust)
import Data.ByteString (ByteString)
import qualified Data.ByteString as B
import Data.List (tails)
import Data.Map.Lazy (Map)
import qualified Data.Map.Lazy as Map
import qualified Data.Set as Set
import Text.Megaparsec (between, parseMaybe, sepEndBy, setOffset)

data Kind = Plain | NulFree | Writable Head | Readonly Head deriving Eq
data Owner = Launch | Image | Lexical | Role ByteString deriving Eq
data Loan = Loan Kind Owner C.Value
data Formal = Formal ByteString Kind ByteString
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
signature scope (Routine Nothing (Written _ flavorName) Nothing subject name params
                          output Nothing roles Nothing _)
  | flavorName == "proc" || flavorName == "func" = do
    inputs <- inside params (between (punct "(") (punct ")") (input `sepEndBy` punct ","))
    owners <- maybe (Right []) (\group -> inside group
      (between (punct "[") (punct "]") (owner `sepEndBy` punct ","))) roles
    members <- traverse (\group -> inside group receiverInput) subject
    formals <- traverse formal (maybe inputs (:inputs) members)
    let declared = Map.fromList owners
        demands = Map.fromListWith (||) [(key, mutable ty) | Formal _ ty key <- formals]
    unless (declared == demands && Map.size declared == length owners)
      (at name "unsupported owner roles")
    pure (Signature formals (resultType =<< output))
  where
    inside (Written (Site (ByteOffset start) _) bytes) p =
      maybe (at name "unsupported procedure header") Right (parseMaybe (setOffset start *> p) bytes)
    owner = do
      ro <- optional (word "const")
      Written _ key <- word "owner" *> ordinary
      pure (key, not (isJust ro))
    receiverInput = between (punct "(") (punct ")") $
      (,,,) "self" <$> (isJust <$> optional (word "const")) <*> ordinary <*> (word "in" *> ordinary)
    input = do
      Written _ label <- ordinary
      (,,,) label True <$> (punct ":" *> word "const" *> ordinary) <*> (word "in" *> ordinary)
    formal (label, ro, ty@(Written _ key), Written _ role)
      | ro && builtinType scope ty, key == "String" = Right (Formal label Plain role)
      | ro && builtinType scope ty, key == "CString" = Right (Formal label NulFree role)
      | otherwise = do
          h <- lookupName scope ty
          unless (isBuilder scope h) (at ty "unsupported text input")
          pure (Formal label (if ro then Readonly h else Writable h) role)
    mutable Writable{} = True
    mutable _ = False
    resultType ty@(Written _ key)
      | builtinType scope ty, key == "Int32" = Just C.Int32Result
      | builtinType scope ty, key == "void" = Just C.Void
      | otherwise = Nothing
signature _ _ = Left "unsupported callable header"

parametersOf :: Signature -> Parameters
parametersOf (Signature formals _) = Map.fromList
  [(key, Loan ty (Role owner) (C.Parameter i)) | (i, Formal key ty owner) <- zip [0..] formals]

passing :: Signature -> [C.Passing]
passing (Signature formals _) = [mode ty | Formal _ ty _ <- formals]

mode :: Kind -> C.Passing
mode Writable{} = C.BuilderRef
mode Readonly{} = C.ConstBuilderRef
mode _ = C.TextLoan

isBuilder :: Scope -> Head -> Bool
isBuilder scope key = Set.member BuilderStorage (contributions scope key)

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
    accepts (Formal _ demand _, Loan supplied _ _) =
      demand == supplied || case (demand, supplied) of
        (Plain, NulFree) -> True
        (Readonly a, Writable b) -> a == b
        _ -> False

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
invocation table scope locals name inputs = do
  target <- unshadowed scope locals name
  methods <- case target of
    Family _ -> traverse free (Set.toList (contributions scope target))
    _ -> at name "unsupported callable"
  apply table scope locals name inputs [] methods
  where
    free (Free (Method n)) = Right (C.Method n)
    free _ = at name "unsupported family contribution"

memberCall :: Signatures -> Scope -> Parameters -> Name -> Name -> Written [Expr]
           -> Either String (C.Invocation, C.Output)
memberCall table scope locals subject name@(Written _ key) inputs = do
  receiverLoan@(Loan ty _ _) <- loan scope locals (Local subject)
  target <- case ty of
    Writable h -> Right h
    Readonly h -> Right h
    _ -> at subject "unsupported receiver"
  let methods = [C.Method n | Member label (Method n) <- Set.toList (contributions scope target), label == key]
  apply table scope locals name inputs [receiverLoan] methods

apply :: Signatures -> Scope -> Parameters -> Name -> Written [Expr] -> [Loan] -> [C.Method]
      -> Either String (C.Invocation, C.Output)
apply table scope locals name inputs@(Written _ args) initial methods = do
  candidates <- traverse prepare methods
  actual <- (initial ++) <$> traverse (loan scope locals) args
  let fits = filter (applicable actual . snd) candidates
      best (_, sig) = not (any (\(_, other) -> stronger other sig) fits)
  case filter best fits of
    [(m, Signature _ (Just output))] ->
      pure (C.Invoke m [value | Loan _ _ value <- actual], output)
    [(_, Signature _ Nothing)] -> at name "unsupported selected result"
    [] -> at inputs "unsupported invocation"
    _ -> at name "unresolved overload"
  where
    prepare method = case headerFor table method of
      Left err -> at inputs ("unsupported invocation: " ++ err)
      Right sig -> pure (method, sig)

construct :: Scope -> Parameters -> Name -> Name -> Written [Expr] -> Either String (Parameters, C.Statement)
construct scope locals label@(Written _ key) ty@(Written _ spelling) inputs@(Written _ args) = do
  unless (Map.notMember key locals) (at label "unsupported shadowing")
  let slot = Map.size locals
      bind kind' action = Right (Map.insert key (Loan kind' Lexical (C.Local slot)) locals, action)
  case args of
    [] -> do
      target <- lookupName scope ty
      unless (isBuilder scope target) (at ty "unsupported default construction")
      bind (Writable target) (C.Builder slot)
    [arg] | spelling == "String" && builtinType scope ty -> do
      Loan source _ value <- loan scope locals arg
      case source of
        Writable _ -> bind Plain (C.Snapshot slot value)
        Readonly _ -> bind Plain (C.Snapshot slot value)
        _ -> at inputs "expected a builder"
    _ -> at inputs "unsupported construction"

appendPiece :: Scope -> Parameters -> Written [Expr] -> Either String C.Statement
appendPiece scope locals inputs@(Written _ args) = do
  values <- traverse (loan scope locals) args
  case values of
    [Loan (Writable h) _ dest, Loan ty _ piece] | compatible h ty ->
      pure (C.Append dest piece (mode ty))
    _ -> at inputs "unsupported append"
  where
    compatible h (Writable source) = h == source
    compatible h (Readonly source) = h == source
    compatible _ _ = True

textInput :: Scope -> Parameters -> Expr -> Either String C.Value
textInput scope locals arg = do
  Loan ty _ value <- loan scope locals arg
  unless (ty == Plain || ty == NulFree) (Left "expected immutable text")
  pure value

loan :: Scope -> Parameters -> Expr -> Either String Loan
loan scope locals (Index name indices@(Written _ args)) = do
  target <- unshadowed scope locals name
  case (target, args) of
    (Builtin Arguments, [Numeral n Nothing]) -> Loan NulFree Launch . C.Argument <$> bounded n
    _ -> at indices "unsupported indexed input"
loan _ _ (Literal literal@(Written _ raw))
  | "\"\"\"" `B.isPrefixOf` raw = at literal "unsupported triple-quoted text"
  | otherwise = do
      bytes <- B.pack <$> decode (B.unpack (B.init (B.tail raw)))
      let ty = if B.elem 0 bytes then Plain else NulFree
      pure (Loan ty Image (C.Image bytes))
  where
    decode [] = pure []
    decode (92:b:rest) = case lookup b [(110,10),(114,13),(116,9),(34,34),(92,92)] of
      Just byte -> (byte:) <$> decode rest
      Nothing -> at literal "unsupported text escape"
    decode (b:rest) = (b:) <$> decode rest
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
