module CoD.Calls
  ( Signatures, signatures, selectedMethod, Parameters, parametersOf, passing
  , Result(..), outputMode, place, allocate, beginLoop, store, returnLoan, measure
  , acquire, buildRegion
  , checkIOException, install, hereFormal, suppliedCall, external
  , invocation, memberCall, construct, appendPiece, textInput, unshadowed, bounded
  ) where

import CoD.Body
import qualified CoD.Cpp as C
import CoD.Declaration
import CoD.Header
import CoD.World
import Control.Applicative (optional, (<|>))
import Control.Monad (unless)
import Data.Maybe (isJust)
import Data.Word (Word8)
import Data.ByteString (ByteString)
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as Char8
import Data.Char (isAscii, isAlphaNum)
import Data.List (tails)
import Data.Map.Lazy (Map)
import qualified Data.Map.Lazy as Map
import qualified Data.Set as Set
import Text.Megaparsec (between, parseMaybe, sepEndBy, setOffset)

-- The nominal array and its nominal index are independent of backing.
data ArrayType = Bytes Head Head deriving Eq
data Kind = Plain | NulFree | Writable Head | Readonly Head
          | WordValue | Region Head | ProductLoan Head
          | HandleLoan Head | HereBody
          | ByteLoan ArrayType | Fresh ArrayType | IndexValue Head deriving Eq
data Result = Scalar C.Output | Owned Head | Reference ArrayType ByteString deriving Eq

outputMode :: Result -> C.Output
outputMode (Scalar output) = output
outputMode Owned{} = C.RegionResult
outputMode Reference{} = C.ByteResult

byteArray :: Scope -> Name -> Maybe ArrayType
byteArray scope name = do
  key <- either (const Nothing) Just (lookupName scope name)
  case [axis | ByteArray axis <- Set.toList (contributions scope key)] of
    [axis] -> Just (Bytes key axis)
    _ -> Nothing
data Owner = Acquired Int | Installation Int | Launch | Image | Lexical | Role ByteString deriving Eq
data Loan = Loan Kind Owner C.Value
data Formal = Formal ByteString Kind ByteString | Supplier ByteString | WordFormal ByteString
data Signature = Signature [Formal] (Maybe Result)

type Parameters = Map ByteString Loan
type Signatures = Map C.Method (Either String Signature)

-- Demand the header once using its declaring interpretation. A failure
-- stays in the family and blocks selection instead of removing a rival.
signatures :: [Unit] -> Signatures
signatures units = Map.fromList
  [(C.Method n, signature scope def) | Unit _ _ scope items <- units
  , (n, Define (Declaration _ _ def@Routine{})) <- items]

signature :: Scope -> Definition -> Either String Signature
signature scope (Routine Nothing (Written _ flavorName) abi subject name params
                          output throws roles Nothing _)
  | flavorName == "proc" || flavorName == "func" = do
    mapM_ (checkIOException scope) throws
    inputs <- inside params (between (punct "(") (punct ")") (input `sepEndBy` punct ","))
    owners <- maybe (Right []) (\group -> inside group
      (between (punct "[") (punct "]") (owner `sepEndBy` punct ","))) roles
    members <- traverse (\group -> inside group receiverInput) subject
    formals <- sequence (maybe inputs (:inputs) members)
    let declared = Map.fromList owners
        borrowed = Map.fromListWith (||) [(key, mutable ty) | Formal _ ty key <- formals]
        result' = case (abi,output) of
          (Just _, Nothing) -> Just (Scalar C.HandleResult)
          _ -> resultType =<< output
        demands = case result' of
          Just (Reference _ role) -> Map.insert role True borrowed
          _ -> borrowed
    unless (declared == demands && Map.size declared == length owners)
      (at name "unsupported owner roles")
    pure (Signature formals result')
  where
    inside (Written (Site (ByteOffset start) _) bytes) p =
      maybe (at name "unsupported procedure header") Right (parseMaybe (setOffset start *> p) bytes)
    owner = do
      ro <- optional (word "const")
      Written _ key <- word "owner" *> ordinary
      pure (key, not (isJust ro))
    receiverInput = between (punct "(") (punct ")") $
      formal "self" <$> (isJust <$> optional (word "const")) <*> ordinary <*> (word "in" *> ordinary)
    input = supplier <|> handle <|> do
      Written _ label <- ordinary
      ro <- punct ":" *> optional (word "const")
      ty@(Written _ spelling) <- ordinary
      binder <- optional (word "in" *> ordinary)
      pure $ case binder of
        Just bound -> formal label (isJust ro) ty bound
        Nothing | spelling == "UInt64" && builtinType scope ty -> Right (WordFormal label)
        _ -> at ty "unsupported value parameter"
    supplier = do
      Written _ label <- word "here" *> ordinary
      ty <- punct "(" *> punct ")" *> punct "->" *> ordinary
      pure $ do
        unless (resultType ty == Just (Scalar C.Void)) (at ty "unsupported here result")
        pure (Supplier label)
    handle = do
      Written _ label <- word "handle" *> ordinary
      ty <- punct ":" *> ordinary
      Written _ role <- word "in" *> ordinary
      pure $ do
        key <- lookupName scope ty
        unless (Set.member NativeHandle (contributions scope key)) (at ty "expected a handle")
        pure (Formal label (HandleLoan key) role)
    formal label ro ty@(Written _ key) (Written _ role)
      | ro && builtinType scope ty, key == "String" = Right (Formal label Plain role)
      | ro && builtinType scope ty, key == "CString" = Right (Formal label NulFree role)
      | ro, Just bytes <- byteArray scope ty = Right (Formal label (ByteLoan bytes) role)
      | otherwise = do
          h <- lookupName scope ty
          if isBuilder scope h then pure (Formal label (if ro then Readonly h else Writable h) role)
          else case nullableFields scope h of
            Just _ | not ro -> pure (Formal label (ProductLoan h) role)
            _ -> at ty "unsupported product input"
    mutable ProductLoan{} = True
    mutable Writable{} = True
    mutable _ = False
    resultType ty@(Written (Site (ByteOffset start) _) key)
      | builtinType scope ty, key == "Int32" = Just (Scalar C.Int32Result)
      | builtinType scope ty, key == "void" = Just (Scalar C.Void)
      | Just schema <- parseMaybe (word "own" *> word "region" *> punct ":" *> ordinary) key = do
          target <- either (const Nothing) Just (lookupName scope schema)
          _ <- rootField scope target
          pure (Owned target)
      | otherwise = do
          (name', Written _ role) <- parseMaybe (setOffset start *> reference) key
          bytes <- byteArray scope name'
          pure (Reference bytes role)
    reference = (,) <$> (word "ref" *> word "const" *> ordinary) <*> (word "in" *> ordinary)
signature _ _ = Left "unsupported callable header"

checkIOException :: Scope -> Name -> Either String ()
checkIOException scope ty = do
  target <- lookupName scope ty
  unless (target == Builtin IOException) (at ty "unsupported exception")

parametersOf :: Signature -> Parameters
parametersOf (Signature formals _) = Map.fromList (zipWith parameter [0..] formals)
  where
    parameter i (Formal key ty owner) = (key, Loan ty (Role owner) (C.Parameter i))
    parameter i (WordFormal key) = (key, Loan WordValue Lexical (C.Parameter i))
    parameter i (Supplier key) = (key, Loan HereBody Lexical (C.Parameter i))

hereFormal :: Parameters -> Name -> Maybe C.Value
hereFormal locals (Written _ key) = case Map.lookup key locals of
  Just (Loan HereBody _ value) -> Just value
  _ -> Nothing

kindOf :: Formal -> Kind
kindOf (Formal _ ty _) = ty
kindOf WordFormal{} = WordValue
kindOf Supplier{} = HereBody

passing :: Signature -> [C.Passing]
passing (Signature formals _) = map (mode . kindOf) formals

mode :: Kind -> C.Passing
mode WordValue = C.Unsigned
mode ProductLoan{} = C.ProductRef
mode HereBody = C.Here
mode HandleLoan{} = C.Handle
mode Writable{} = C.BuilderRef
mode Readonly{} = C.ConstBuilderRef
mode ByteLoan{} = C.BytesLoan
mode _ = C.TextLoan

isBuilder :: Scope -> Head -> Bool
isBuilder scope key = Set.member BuilderStorage (contributions scope key)

selectedMethod :: Signatures -> C.Method -> Either String (Signature, Result)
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
  and [a /= b || x == y | (Formal _ _ a, Loan _ x _):rest <- tails pairs
                            , (Formal _ _ b, Loan _ y _) <- rest]
  where
    pairs = zip formals args
    accepts (formal, Loan supplied _ _) =
      let demand = kindOf formal in
      demand == supplied || case (demand, supplied) of
        (Plain, NulFree) -> True
        (Readonly a, Writable b) -> a == b
        (ByteLoan a, Fresh b) -> a == b
        _ -> False

-- Only compare equalities of otherwise aligned signatures.
stronger :: Signature -> Signature -> Bool
stronger (Signature a _) (Signature b _) =
  map kindOf a == map kindOf b && required b `Set.isProperSubsetOf` required a
  where
    required fields = Set.fromList
      [(i,j) | (i, Formal _ _ x):rest <- tails (zip [0::Int ..] fields)
             , (j, Formal _ _ y) <- rest, x == y]

invocation :: Signatures -> Scope -> Parameters -> Name -> Written [Expr]
           -> Either String (C.Invocation, Result)
invocation table scope locals name inputs = freeCall table scope locals name inputs Nothing

freeCall :: Signatures -> Scope -> Parameters -> Name -> Written [Expr] -> Maybe Name
         -> Either String (C.Invocation, Result)
freeCall table scope locals name inputs placement = do
  methods <- family scope locals name
  apply table scope locals name inputs [] methods placement

suppliedCall :: Signatures -> Scope -> Parameters -> Name -> Written [Expr] -> [C.Statement]
             -> Either String (C.Invocation, Result)
suppliedCall table scope locals name inputs body = do
  methods <- family scope locals name
  -- A trailing supplier occupies slot one. Its body runs only on invocation.
  apply table scope locals name inputs [Loan HereBody Lexical (C.Callback body)] methods Nothing

family :: Scope -> Parameters -> Name -> Either String [C.Method]
family scope locals name = do
  target <- unshadowed scope locals name
  case target of
    Family _ -> traverse free (Set.toList (contributions scope target))
    _ -> at name "unsupported callable"
  where
    free (Free (Method n)) = Right (C.Method n)
    free _ = at name "unsupported family contribution"

memberCall :: Signatures -> Scope -> Parameters -> Name -> Name -> Written [Expr]
           -> Either String (C.Invocation, Result)
memberCall table scope locals subject name@(Written _ key) inputs = do
  receiverLoan@(Loan ty _ _) <- loan scope locals (Local subject)
  target <- case ty of
    Writable h -> Right h
    Readonly h -> Right h
    _ -> at subject "unsupported receiver"
  let methods = [C.Method n | Member label (Method n) <- Set.toList (contributions scope target), label == key]
  apply table scope locals name inputs [receiverLoan] methods Nothing

apply :: Signatures -> Scope -> Parameters -> Name -> Written [Expr] -> [Loan] -> [C.Method] -> Maybe Name
      -> Either String (C.Invocation, Result)
apply table scope locals name inputs@(Written _ args) initial methods placement = do
  candidates <- traverse prepare methods
  actual <- (initial ++) <$> traverse (loan scope locals) args
  let fits = filter (applicable actual . snd) candidates
      best (_, sig) = not (any (\(_, other) -> stronger other sig) fits)
  case filter best fits of
    [(m, Signature formals (Just output))] -> do
      case (output, placement) of
        (Reference _ role, Just label@(Written _ written)) -> do
          unless (role == written) (at label "unsupported owner label")
          -- A role shared with an input must denote this activation.
          let matches (Formal _ _ r, Loan _ owner _) = r /= role || owner == Lexical
              matches _ = True
          unless (all matches (zip formals actual)) (at label "conflicting input owner")
        (Scalar _, Nothing) -> pure ()
        (Owned _, Nothing) -> pure ()
        _ -> at inputs "unsupported result placement"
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
    compatible _ Plain = True
    compatible _ NulFree = True
    compatible _ _ = False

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
loan scope _ (Supply name) = do
  (slot, target) <- handleSlot scope name
  pure (Loan (HandleLoan target) (Installation slot) (C.Current slot))
loan _ locals (Local name@(Written _ key)) =
  maybe (at name "expected a text parameter") Right (Map.lookup key locals)
loan _ _ (Numeral n Nothing) = Loan WordValue Image . C.Number <$> bounded n
loan _ _ (Numeral n _) = at n "unsupported invocation input"
loan scope locals (Field source name@(Written _ label)) = do
  Loan kind owner value <- loan scope locals (Local source)
  case kind of
    Region schema | Just (field, target) <- rootField scope schema, field == label ->
      pure (Loan (ProductLoan target) owner (C.Root value))
    _ -> at name "unsupported root access"
loan _ _ (Annotate _ ty) = at ty "unsupported annotation"
loan _ _ (Compare _ op _) = at op "unsupported comparison input"
loan _ _ (Call name _) = at name "unsupported text producer"

bounded :: forall a. (Bounded a, Integral a) => Written Integer -> Either String a
bounded literal@(Written _ n)
  | n >= toInteger (minBound :: a), n <= toInteger (maxBound :: a) = Right (fromInteger n)
  | otherwise = at literal "literal out of range"

place :: Signatures -> Scope -> Parameters -> Name -> Name -> Written [Expr] -> Name -> Name
      -> Either String (Parameters, C.Statement)
place table scope locals dest@(Written _ key) callee inputs owner@(Written _ target) label = do
  unless (target == "here" && Map.notMember target locals) (at owner "expected lexical owner")
  unless (Map.notMember key locals) (at dest "unsupported shadowing")
  (call, output) <- freeCall table scope locals callee inputs (Just label)
  case output of
    Reference array _ ->
      let slot = Map.size locals
          value = Loan (ByteLoan array) Lexical (C.Local slot)
      in Right (Map.insert key value locals, C.Place slot call)
    _ -> at callee "expected an array result"

allocate :: Scope -> Parameters -> Result -> Name -> Name -> Written [Expr] -> Name
         -> Either String (Parameters, C.Statement)
allocate scope locals output dest@(Written _ key) ty inputs@(Written _ args) owner@(Written _ role) =
  case (output, args) of
    (Reference array@(Bytes _ axis) binder,
     [Annotate (Call size (Written _ [text])) indexType, Numeral fill Nothing]) -> do
      unless (byteArray scope ty == Just array) (at ty "wrong array type")
      unless (role == binder) (at owner "wrong allocation owner")
      unless (Map.notMember key locals && not (any fresh locals)) (at dest "unsupported second storage")
      checkType scope indexType axis
      source <- byteCount scope locals size text
      byte <- bounded fill :: Either String Word8
      let slot = Map.size locals
          value = Loan (Fresh array) (Role role) (C.Local slot)
      pure (Map.insert key value locals, C.Allocate slot source (fromIntegral byte))
    _ -> at inputs "unsupported array allocation"
  where
    fresh (Loan Fresh{} _ _) = True
    fresh _ = False

checkType :: Scope -> Name -> Head -> Either String ()
checkType scope ty axis = do
  actual <- lookupName scope ty
  unless (actual == axis) (at ty "wrong index type")

byteCount :: Scope -> Parameters -> Name -> Expr -> Either String C.Value
byteCount scope locals name text = do
  target <- unshadowed scope locals name
  unless (target == Builtin Utf8Size && Set.null (contributions scope target))
    (at name "unsupported count operation")
  textInput scope locals text

arrayLoan :: Scope -> Parameters -> Name -> Either String (Head, C.Value)
arrayLoan scope locals name = do
  Loan ty _ value <- loan scope locals (Local name)
  case ty of
    Fresh (Bytes _ axis) -> Right (axis, value)
    ByteLoan (Bytes _ axis) -> Right (axis, value)
    _ -> at name "expected bytes"

measure :: Scope -> Parameters -> Expr -> Either String C.Count
measure scope locals (Field name@(Written _ key) field@(Written _ member)) = do
  unless (member == "size") (at field "unsupported member")
  case Map.lookup key locals of
    Just _ -> C.ByteCount . snd <$> arrayLoan scope locals name
    Nothing -> do
      target <- lookupName scope name
      unless (target == Builtin Arguments) (at name "expected launch arguments")
      pure C.Argc
measure scope locals (Index name (Written _ [Numeral index (Just ty)])) = do
  (axis, value) <- arrayLoan scope locals name
  checkType scope ty axis
  C.ByteAt value <$> bounded index
measure scope locals (Call name (Written _ [arg])) = C.ByteCount <$> byteCount scope locals name arg
measure _ _ _ = Left "unsupported measure"

beginLoop :: Scope -> Parameters -> Name -> Expr -> Expr
          -> Either String (Parameters, [C.Statement] -> C.Statement)
beginLoop scope locals name@(Written _ key) (Numeral start (Just ty)) (Field src (Written _ "size")) = do
  (axis, value) <- arrayLoan scope locals src
  checkType scope ty axis
  unless (Map.notMember key locals) (at name "unsupported shadowing")
  first <- bounded start
  let slot = Map.size locals
      index = Loan (IndexValue axis) Lexical (C.Local slot)
  pure (Map.insert key index locals, C.Loop slot first value)
beginLoop _ _ name _ _ = at name "unsupported loop"

store :: Scope -> Parameters -> Name -> Expr -> Expr -> Either String C.Statement
store scope locals dest index (Call name (Written _ [text, Annotate sourceIndex ty@(Written _ key)])) = do
  Loan access _ target <- loan scope locals (Local dest)
  Loan domain _ subscript <- loan scope locals index
  case access of
    Fresh (Bytes _ axis) | domain == IndexValue axis -> pure ()
    _ -> at dest "expected a writable array and its index"
  headValue <- unshadowed scope locals name
  unless (headValue == Builtin Utf8Byte && Set.null (contributions scope headValue))
    (at name "expected UTF-8 byte read")
  value <- textInput scope locals text
  Loan position _ pos <- loan scope locals sourceIndex
  case position of
    IndexValue _ | builtinType scope ty && key == "UInt64" -> pure (C.StoreByte target subscript value pos)
    _ -> at ty "expected UInt64 byte position"
store _ _ dest _ _ = at dest "unsupported byte transfer"

returnLoan :: Scope -> Parameters -> Result -> Expr -> Either String C.Statement
returnLoan scope locals (Reference array role) expr = do
  Loan ty owner value <- loan scope locals expr
  unless (ty == Fresh array && owner == Role role) (Left "wrong array result")
  pure (C.ReturnLoan value)
returnLoan _ _ _ _ = Left "expected an array result"

handleSlot :: Scope -> Name -> Either String (Int, Head)
handleSlot scope name = do
  key <- lookupName scope name
  case (key, Set.toList (contributions scope key)) of
    (SymbolHead n, [OwnsHandle target]) -> pure (n, target)
    _ -> at name "expected an owning handle symbol"

install :: Signatures -> Scope -> Name -> Name -> Written [Expr] -> Either String C.Statement
install table scope symbolName ty inputs@(Written _ args) = do
  (slot, target) <- handleSlot scope symbolName
  key <- lookupName scope ty
  let facts = contributions scope key
  unless (key == target && Set.member NativeHandle facts) (at ty "wrong handle target")
  let methods = [C.Method n | Constructor (Method n) <- Set.toList facts]
  unless (null args) (at inputs "expected an empty handle argument list")
  case methods of
    [m] -> do
      (sig, output) <- selectedMethod table m
      unless (applicable [] sig && output == Scalar C.HandleResult) (at ty "unsupported acquisition")
      pure (C.Install slot m)
    _ -> at ty "unresolved acquisition"

-- Form a C link name from the declaring spelling only after selection.
external :: Definition -> Signature -> Result -> Either String C.Procedure
external Routine{routineName = name@(Written _ key), flavor = Written _ kind,
                 foreignAbi = Just (Written _ "\"C\""), departure = Just _} sig output
  | Char8.all (\c -> isAscii c && (isAlphaNum c || c == '_')) key = do
    let link = Char8.unpack key
    case (kind, output, passing sig) of
      ("func", Scalar C.HandleResult, []) -> pure (C.External link C.Open)
      ("proc", Scalar C.Void, [C.Handle]) -> pure (C.External link C.Unary)
      ("proc", Scalar C.Void, [C.Handle, C.BytesLoan]) -> pure (C.External link C.WithBytes)
      _ -> at name "unsupported native signature"
external def _ _ = at (routineName def) "unsupported native declaration"

rootField :: Scope -> Head -> Maybe (ByteString, Head)
rootField scope schema = case [(field, target) | RequiredRoot field target <- Set.toList (contributions scope schema)] of
  [root] -> Just root
  _ -> Nothing

nullableFields :: Scope -> Head -> Maybe [(ByteString, Head)]
nullableFields scope key = case [fs | NullableFields fs <- Set.toList (contributions scope key)] of
  [fields] -> Just fields
  _ -> Nothing

acquire :: Signatures -> Scope -> Parameters -> Name -> Name -> Name -> Written [Expr]
        -> Either String (Parameters, C.Statement)
acquire table scope locals dest@(Written _ key) ty callee inputs = do
  (call, output) <- invocation table scope locals callee inputs
  schema <- lookupName scope ty
  unless (output == Owned schema) (at ty "wrong region result")
  unless (Map.notMember key locals) (at dest "unsupported shadowing")
  let slot = Map.size locals
      owner = Loan (Region schema) (Acquired slot) (C.Local slot)
  pure (Map.insert key owner locals, C.Acquire slot call)

buildRegion :: Scope -> Parameters -> Result -> Name -> Name -> Name -> Name -> [Name]
            -> Either String C.Statement
buildRegion scope locals (Owned schema) width option@(Written _ label) root@(Written _ field) ty writes = do
  unless (label == "ptr_bits") (at option "unsupported construction option")
  Loan kind _ bits <- loan scope locals (Local width)
  unless (kind == WordValue) (at width "expected an unsigned width")
  target <- lookupName scope ty
  unless (rootField scope schema == Just (field, target)) (at root "wrong root initializer")
  fields <- maybe (at ty "unsupported region layout") Right (nullableFields scope target)
  let indices = Map.fromList (zip (map fst fields) [0..])
      index name@(Written _ member) = maybe (at name "unknown field") Right (Map.lookup member indices)
  order <- traverse index writes
  unless (length order == length fields && Set.size (Set.fromList order) == length fields)
    (at ty "expected one null initializer per member")
  pure (C.BuildRegion bits order)
buildRegion _ _ _ _ _ root _ _ = at root "expected an owning result"
