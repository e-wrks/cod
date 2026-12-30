module CoD.Calls
  ( Signatures, signatures, selectedMethod, Parameters, parametersOf, passing
  , Result(..), outputMode, place, allocate, beginLoop, store, returnLoan
  , condition, scalarReturn, bindValue, assignValue
  , bindPointer, matchPointer, returnNull
  , acquire, buildRegion, bindRecord
  , checkIOException, ownHandle, install, hereFormal, suppliedCall, external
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
import Data.List (elemIndex, tails)
import Data.Map.Lazy (Map)
import qualified Data.Map.Lazy as Map
import qualified Data.Set as Set
import Text.Megaparsec (between, parseMaybe, sepEndBy, setOffset)

-- The nominal array and its nominal index are independent of backing.
data ArrayType = Bytes Head Head deriving Eq
data Kind = Plain | NulFree | Writable Head | Readonly Head
          | EnumValue Head | WordValue | Boolean | ByteValue | Region Head | ProductLoan Head
          | HandleLoan Head | HereBody
          | Pointer ArrayType | ArrayTarget ArrayType | ByteLoan ArrayType | Fresh ArrayType | IndexValue Head deriving Eq
data Result = Scalar C.Output | Copied Kind | Owned Head | Reference ArrayType ByteString
            | Nullable ArrayType ByteString deriving Eq

outputMode :: Result -> C.Output
outputMode (Scalar output) = output
outputMode (Copied EnumValue{}) = C.CodeResult
outputMode (Copied Boolean) = C.BoolResult
outputMode Copied{} = C.WordResult
outputMode Owned{} = C.RegionResult
outputMode Nullable{} = C.ArrayResult
outputMode Reference{} = C.ArrayResult

byteArray :: Scope -> Name -> Maybe ArrayType
byteArray scope name = do
  key <- either (const Nothing) Just (lookupName scope name)
  case [axis | ByteArray axis <- Set.toList (contributions scope key)] of
    [axis] -> Just (Bytes key axis)
    _ -> Nothing
data Owner = Acquired Int | Installation Int | Launch | Image | Lexical | SelfOwner | Role ByteString deriving Eq
data Loan = Loan Kind Owner C.Value
data Formal = Formal ByteString Kind ByteString | ArraySelf ArrayType | Supplier ByteString | ByValue ByteString Kind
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
-- A short readonly accessor borrows its receiver. Its implicit owner
-- cannot be used as an explicit allocation argument in the body.
signature scope (Routine (Just _) (Written _ "func") Nothing (Just receiverType)
                 (Written _ label) (Written _ params) output Nothing Nothing Nothing _)
  | "@" `B.isPrefixOf` label
  , Just _ <- parseMaybe (punct "(" *> punct ")") params
  , Just array <- byteArray scope receiverType =
      let result' = output >>= either (const Nothing) (Just . Copied) . scalarType scope
      in Right (Signature [ArraySelf array] result')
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
        borrowed = Map.fromListWith (||) [(key, allocating ty) | Formal _ ty key <- formals]
        result' = case (abi,output) of
          (Just _, Nothing) -> Just (Scalar C.HandleResult)
          _ -> resultType =<< output
        demands = case result' of
          Just (Nullable _ role) -> Map.insert role True borrowed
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
      ty <- ordinary
      binder <- optional (word "in" *> ordinary)
      pure $ case binder of
        Just bound -> formal label (isJust ro) ty bound
        Nothing -> ByValue label <$> scalarType scope ty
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
      | Just bytes <- byteArray scope ty = Right (Formal label (if ro then ByteLoan bytes else ArrayTarget bytes) role)
      | otherwise = do
          h <- lookupName scope ty
          if isBuilder scope h then pure (Formal label (if ro then Readonly h else Writable h) role)
          else case nullableFields scope h of
            Just _ | not ro -> pure (Formal label (ProductLoan h) role)
            _ -> at ty "unsupported product input"
    -- input_read_exact writes the target under const owner D. The native
    -- loan supplies no allocation authority through that owner.
    allocating ProductLoan{} = True
    allocating Writable{} = True
    allocating _ = False
    resultType ty@(Written (Site (ByteOffset start) _) key)
      | builtinType scope ty, key == "Int32" = Just (Scalar C.Int32Result)
      | builtinType scope ty, key == "void" = Just (Scalar C.Void)
      | Right tyKind <- scalarType scope ty = Just (Copied tyKind)
      | Just schema <- parseMaybe (word "own" *> word "region" *> punct ":" *> ordinary) key = do
          target <- either (const Nothing) Just (lookupName scope schema)
          _ <- rootField scope target
          pure (Owned target)
      | otherwise = do
          (wrap, name', Written _ role) <- parseMaybe (setOffset start *> reference) key
          bytes <- byteArray scope name'
          pure (wrap bytes role)
    reference = (,,) <$> (Reference <$ word "ref" <|> Nullable <$ word "ptr")
                     <*> (word "const" *> ordinary) <*> (word "in" *> ordinary)
signature _ _ = Left "unsupported callable header"

checkIOException :: Scope -> Name -> Either String ()
checkIOException scope ty = do
  target <- lookupName scope ty
  unless (target == Builtin IOException) (at ty "unsupported exception")

parametersOf :: Signature -> Parameters
parametersOf (Signature formals _) = Map.fromList (zipWith parameter [0..] formals)
  where
    parameter i (Formal key ty owner) = (key, Loan ty (Role owner) (C.Parameter i))
    parameter i (ArraySelf array) = ("self", Loan (ByteLoan array) SelfOwner (C.Parameter i))
    parameter i (ByValue key ty) = (key, Loan ty Lexical (C.Parameter i))
    parameter i (Supplier key) = (key, Loan HereBody Lexical (C.Parameter i))

hereFormal :: Parameters -> Name -> Maybe C.Value
hereFormal locals (Written _ key) = case Map.lookup key locals of
  Just (Loan HereBody _ value) -> Just value
  _ -> Nothing

kindOf :: Formal -> Kind
kindOf (Formal _ ty _) = ty
kindOf (ArraySelf array) = ByteLoan array
kindOf (ByValue _ ty) = ty
kindOf Supplier{} = HereBody

passing :: Signature -> [C.Passing]
passing (Signature formals _) = map (mode . kindOf) formals

mode :: Kind -> C.Passing
mode EnumValue{} = C.Code
mode Boolean = C.Boolean
mode IndexValue{} = C.Unsigned
mode WordValue = C.Unsigned
mode ProductLoan{} = C.ProductRef
mode HereBody = C.Here
mode HandleLoan{} = C.Handle
mode Writable{} = C.BuilderRef
mode Readonly{} = C.ConstBuilderRef
mode ArrayTarget{} = C.ByteTarget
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
        (ByteLoan a, ArrayTarget b) -> a == b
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

freeCall :: Signatures -> Scope -> Parameters -> Name -> Written [Expr] -> Maybe (Owner, Name)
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
    ByteLoan (Bytes h _) -> Right h
    Fresh (Bytes h _) -> Right h
    _ -> at subject "unsupported receiver"
  let methods = [C.Method n | Member label (Method n) <- Set.toList (contributions scope target), label == key]
  apply table scope locals name inputs [receiverLoan] methods Nothing

apply :: Signatures -> Scope -> Parameters -> Name -> Written [Expr] -> [Loan] -> [C.Method] -> Maybe (Owner, Name)
      -> Either String (C.Invocation, Result)
apply table scope locals name inputs@(Written _ args) initial methods placement = do
  actual <- (initial ++) <$> traverse (operand table scope locals) args
  best <- select table inputs methods actual
  case best of
    Just result -> placed actual result
    Nothing -> at inputs "unsupported invocation"
  where
    placed actual (m, Signature formals (Just output)) = do
      let placedIn role owner label@(Written _ written) = do
            unless (role == written) (at label "unsupported owner label")
            let matches (Formal _ _ r, Loan _ source _) = r /= role || source == owner
                matches _ = True
            unless (all matches (zip formals actual)) (at label "conflicting input owner")
      case (output, placement) of
        (Reference _ role, Just (owner, label)) -> placedIn role owner label
        (Nullable _ role, Just (owner, label)) -> placedIn role owner label
        (Copied _, Nothing) -> pure ()
        (Scalar _, Nothing) -> pure ()
        (Owned _, Nothing) -> pure ()
        _ -> at inputs "unsupported result placement"
      pure (C.Invoke m [value | Loan _ _ value <- actual], output)
    placed _ (_, Signature _ Nothing) = at name "unsupported selected result"

select :: Signatures -> Written a -> [C.Method] -> [Loan] -> Either String (Maybe (C.Method, Signature))
select table inputs methods actual = do
  candidates <- traverse prepare methods
  let fits = filter (applicable actual . snd) candidates
      best (_, sig) = not (any (\(_, other) -> stronger other sig) fits)
  case filter best fits of
    [method] -> pure (Just method)
    [] -> pure Nothing
    _ -> at inputs "unresolved overload"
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
loan _ _ (Binary _ op _) = at op "unsupported binary input"
loan _ _ Choose{} = Left "unsupported conditional loan"
loan _ _ Flag{} = Left "unsupported Boolean loan"
loan _ _ Negate{} = Left "unsupported prefix loan"
loan _ _ (Call name _) = at name "unsupported text producer"

bounded :: forall a. (Bounded a, Integral a) => Written Integer -> Either String a
bounded literal@(Written _ n)
  | n >= toInteger (minBound :: a), n <= toInteger (maxBound :: a) = Right (fromInteger n)
  | otherwise = at literal "literal out of range"

place :: Signatures -> Scope -> Parameters -> Result -> Name -> Name -> Written [Expr] -> Name -> Name
      -> Either String (Parameters, C.Statement)
place table scope locals result' dest@(Written _ key) callee inputs owner label = do
  unless (Map.notMember key locals) (at dest "unsupported shadowing")
  (target, storage) <- destination locals result' owner
  (call, output) <- freeCall table scope locals callee inputs (Just (target, label))
  case output of
    Reference array _ ->
      let slot = Map.size locals
          value = Loan (ByteLoan array) target (C.Local slot)
      in Right (Map.insert key value locals, C.PassOwner slot storage call)
    _ -> at callee "expected an array result"

allocate :: Signatures -> Scope -> Parameters -> Result -> Name -> Name -> Written [Expr] -> Name
         -> Either String (Parameters, C.Statement)
allocate table scope locals output dest@(Written _ key) ty inputs@(Written _ args) owner@(Written _ role) =
  case (output, args) of
    (Reference array binder, [size, Numeral fill Nothing]) ->
      build array binder size fill Fresh
    (Nullable array binder, [size, Numeral fill Nothing]) ->
      build array binder size fill ArrayTarget
    _ -> at inputs "unsupported array allocation"
  where
    build array@(Bytes _ axis) binder size fill access = do
      unless (byteArray scope ty == Just array) (at ty "wrong array type")
      unless (role == binder) (at owner "wrong allocation owner")
      unless (Map.notMember key locals && not (any fresh locals)) (at dest "unsupported second storage")
      Loan kind _ source <- operand table scope locals size
      unless (kind == axisKind axis) (at inputs "wrong array count")
      byte <- bounded fill :: Either String Word8
      let slot = Map.size locals
          value = Loan (access array) (Role role) (C.Local slot)
      pure (Map.insert key value locals, C.Allocate slot source (fromIntegral byte))
    fresh (Loan Fresh{} _ _) = True
    fresh _ = False

axisKind :: Head -> Kind
axisKind (Builtin UInt64) = WordValue
axisKind key = IndexValue key

arrayLoan :: Scope -> Parameters -> Name -> Either String (Head, C.Value)
arrayLoan scope locals name = do
  Loan ty _ value <- loan scope locals (Local name)
  case ty of
    Fresh (Bytes _ axis) -> Right (axis, value)
    ByteLoan (Bytes _ axis) -> Right (axis, value)
    _ -> at name "expected bytes"

scalarType :: Scope -> Name -> Either String Kind
scalarType scope name@(Written _ key)
  | key == "bool" && builtinType scope name = Right Boolean
  | key == "UInt64" && builtinType scope name = Right WordValue
  | otherwise = do
      h <- lookupName scope name
      if Set.member WordBrand (contributions scope h) then pure (IndexValue h)
      else case enumLabels scope h of
        Just _ -> pure (EnumValue h)
        Nothing -> at name "unsupported scalar type"

enumLabels :: Scope -> Head -> Maybe [ByteString]
enumLabels scope key = case [labels | ByteEnum labels <- Set.toList (contributions scope key)] of
  [labels] -> Just labels
  _ -> Nothing

copyable :: Kind -> Bool
copyable Boolean = True
copyable EnumValue{} = True
copyable kind = numeric kind

numeric :: Kind -> Bool
numeric WordValue = True
numeric IndexValue{} = True
numeric ByteValue = True
numeric _ = False

type Operand = Signatures -> Scope -> Parameters -> Expr -> Either String Loan

operand :: Operand
operand table scope locals expr = case expr of
  Flag yes -> pure (scalar Boolean (C.Truth yes))
  Negate value -> scalar Boolean . C.Not <$> condition table scope locals value
  Binary x op y -> binary table scope locals op =<< traverse readValue [x, y]
  Numeral n (Just ty) -> convert ty =<< loan scope locals (Numeral n Nothing)
  Annotate (Local name@(Written _ label)) ty
    | Map.notMember label locals, Left _ <- lookupName scope name
    , Right key <- lookupName scope ty, Just labels <- enumLabels scope key -> do
        code <- maybe (at name "unknown enum member") Right (elemIndex label labels)
        pure (scalar (EnumValue key) (C.EnumCode (fromIntegral code)))
  Annotate x ty -> convert ty =<< readValue x
  Choose test yes no -> do
    guardValue <- condition table scope locals test
    Loan a _ lhs <- readValue yes
    Loan b _ rhs <- readValue no
    unless (a == b && copyable a) (Left "unsupported conditional result")
    pure (scalar a (C.Choose guardValue lhs rhs))
  Field name@(Written _ key) (Written _ "size") -> case Map.lookup key locals of
    Just (Loan ty _ _) | isBytes ty -> do
      (axis, value) <- arrayLoan scope locals name
      pure (scalar (axisKind axis) (C.ByteCount value))
    Nothing -> do
      target <- lookupName scope name
      unless (target == Builtin Arguments) (at name "expected launch arguments")
      pure (scalar WordValue C.Argc)
    _ -> loan scope locals expr
  Field name@(Written _ key) (Written site member)
    | Just (Loan ty _ _) <- Map.lookup key locals, isBytes ty -> do
        (inv, result') <- memberCall table scope locals name (Written site ("@" <> member)) (Written site [])
        case result' of
          Copied kind -> pure (scalar kind (C.Called inv))
          _ -> at name "expected a scalar accessor result"
  Index name@(Written _ key) indices@(Written _ [idx]) | Map.member key locals -> do
    (axis, value) <- arrayLoan scope locals name
    Loan domain _ i <- readValue idx
    unless (domain == axisKind axis) (at indices "wrong index type")
    pure (scalar ByteValue (C.ByteAt value i))
  Call name inputs@(Written _ args) -> do
    target <- unshadowed scope locals name
    case (target, Set.toList (contributions scope target), args) of
      (Builtin Utf8Size, [], [arg]) -> scalar WordValue . C.ByteCount <$> textInput scope locals arg
      (Builtin Utf8Byte, [], [arg, index]) -> do
        text <- textInput scope locals arg
        Loan ty _ i <- readValue index
        unless (ty == WordValue) (at inputs "expected a byte position")
        pure (scalar ByteValue (C.ByteAt text i))
      _ -> do
        (inv, result') <- invocation table scope locals name inputs
        case result' of
          Copied ty -> pure (scalar ty (C.Called inv))
          _ -> at inputs "expected a scalar result"
  _ -> loan scope locals expr
  where
    readValue = operand table scope locals
    isBytes ByteLoan{} = True
    isBytes Fresh{} = True
    isBytes _ = False
    convert ty (Loan source _ value) = do
      dest <- scalarType scope ty
      unless ((numeric dest && numeric source) || (dest == source && copyable dest))
        (at ty "unsupported conversion")
      pure (scalar dest value)

scalar :: Kind -> C.Value -> Loan
scalar kind = Loan kind Lexical

-- Keep both brands to the point of selection. A declared sum of an
-- offset and a length is a normal call with a demanded body.
binary :: Signatures -> Scope -> Parameters -> Name -> [Loan] -> Either String Loan
binary table scope locals op@(Written site spelling) args@[Loan a _ x, Loan b _ y]
  | spelling == "&&" || spelling == "||" = do
      unless (a == Boolean && b == Boolean) (at op "expected Boolean operands")
      pure (scalar Boolean (C.Binary (if spelling == "&&" then C.And else C.Or) x y))
  | otherwise = do
      let label = if spelling == "!=" then "==" else spelling
      key <- unshadowed scope locals (Written site ("(" <> label <> ")"))
      methods <- traverse free (Set.toList (contributions scope key))
      selected <- select table op methods args
      Loan kind owner value <- case selected of
        Just (m, Signature _ (Just (Copied ty))) -> pure (scalar ty (C.Called (C.Invoke m [x,y])))
        Just _ -> at op "unsupported operator result"
        Nothing -> intrinsic key
      if spelling == "!="
        then if kind == Boolean then pure (scalar Boolean (C.Not value)) else at op "expected Boolean equality"
        else pure (Loan kind owner value)
  where
    free (Free (Method n)) = Right (C.Method n)
    free _ = at op "unsupported operator contribution"
    compatible = numeric a && numeric b && (a == b || a == WordValue || b == WordValue)
    intrinsic key = case key of
      Builtin Equal | compatible || (a == b && copyable a) -> comparison C.Equal
      Builtin Greater | compatible -> comparison C.Greater
      Builtin AtMost | compatible -> comparison C.AtMost
      Builtin Plus | a == b && unsigned -> pure (scalar a (C.Binary C.Plus x y))
      Builtin Minus | a == b && unsigned -> pure (scalar a (C.Binary C.Minus x y))
      _ -> at op "unsupported operation"
    unsigned = numeric a && a /= ByteValue
    comparison operation = pure (scalar Boolean (C.Binary operation x y))
binary _ _ _ op _ = at op "expected two operands"

condition :: Signatures -> Scope -> Parameters -> Expr -> Either String C.Value
condition table scope locals expr = do
  Loan kind _ value <- operand table scope locals expr
  unless (kind == Boolean) (Left "expected a Boolean test")
  pure value

scalarReturn :: Signatures -> Scope -> Parameters -> Result -> Expr -> Either String C.Statement
scalarReturn table scope locals expected expr = do
  Loan kind _ value <- operand table scope locals expr
  unless (expected == Copied kind) (Left "wrong scalar result")
  pure (C.ReturnValue value)

bindValue :: Signatures -> Scope -> Parameters -> Name -> Expr -> Either String (Parameters, C.Statement)
bindValue table scope locals name@(Written _ key) expr = do
  Loan kind _ value <- operand table scope locals expr
  unless (Map.notMember key locals && copyable kind) (at name "unsupported local value")
  let n = Map.size locals
  pure (Map.insert key (scalar kind (C.Local n)) locals, C.Let n value)

assignValue :: Signatures -> Scope -> Parameters -> Name -> Expr -> Either String C.Statement
assignValue table scope locals name rhs = do
  Loan kind _ dest <- loan scope locals (Local name)
  Loan source _ value <- operand table scope locals rhs
  unless (kind == source && copyable kind) (at name "unsupported local assignment")
  pure (C.Change dest value)

beginLoop :: Signatures -> Scope -> Parameters -> Name -> Expr -> Expr
          -> Either String (Parameters, [C.Statement] -> C.Statement)
beginLoop table scope locals name@(Written _ key) start end = do
  Loan axis _ lower <- operand table scope locals start
  Loan bound _ upper <- operand table scope locals end
  unless (axis == bound && numeric axis && Map.notMember key locals) (at name "unsupported loop bounds")
  let slot = Map.size locals
      index = scalar axis (C.Local slot)
  pure (Map.insert key index locals, C.Loop slot lower upper)

store :: Signatures -> Scope -> Parameters -> Name -> Expr -> Expr -> Either String C.Statement
store table scope locals dest index rhs = do
  Loan access _ target <- loan scope locals (Local dest)
  Loan domain _ subscript <- operand table scope locals index
  case access of
    Fresh (Bytes _ axis) | domain == axisKind axis -> pure ()
    _ -> at dest "expected a writable array and its index"
  Loan kind _ value <- operand table scope locals rhs
  unless (kind == ByteValue) (at dest "expected a byte")
  pure (C.StoreByte target subscript value)

returnLoan :: Scope -> Parameters -> Result -> Expr -> Either String C.Statement
returnLoan scope locals (Reference array role) expr = do
  Loan ty owner value <- loan scope locals expr
  unless (ty == Fresh array && owner == Role role) (Left "wrong array result")
  pure (C.ReturnLoan value)
returnLoan scope locals (Nullable array role) expr = do
  Loan ty owner value <- loan scope locals expr
  unless (owner == Role role && (ty == ArrayTarget array || ty == Pointer array)) (Left "wrong pointer result")
  pure (C.ReturnLoan value)
returnLoan _ _ _ _ = Left "expected an array result"

handleSlot :: Scope -> Name -> Either String (Int, Head)
handleSlot scope name = do
  key <- lookupName scope name
  case (key, Set.toList (contributions scope key)) of
    (SymbolHead n, [OwnsHandle target]) -> pure (n, target)
    _ -> at name "expected an owning handle symbol"

ownHandle :: Signatures -> Scope -> Parameters -> Name -> Name -> Name -> Written [Expr]
          -> Either String (Parameters, C.Statement)
ownHandle table scope locals dest@(Written _ label) ty ctor inputs = do
  target <- lookupName scope ty
  m <- handleConstructor table scope target ctor inputs
  unless (Map.notMember label locals) (at dest "unsupported shadowing")
  let n = Map.size locals
      file = Loan (HandleLoan target) Lexical (C.Payload n)
  pure (Map.insert label file locals, C.OwnHandle n m)

install :: Signatures -> Scope -> Name -> Name -> Written [Expr] -> Either String C.Statement
install table scope symbolName ty inputs = do
  (slot, target) <- handleSlot scope symbolName
  C.Install slot <$> handleConstructor table scope target ty inputs

handleConstructor :: Signatures -> Scope -> Head -> Name -> Written [Expr] -> Either String C.Method
handleConstructor table scope target ty inputs@(Written _ args) = do
  key <- lookupName scope ty
  let facts = contributions scope key
  unless (key == target && Set.member NativeHandle facts) (at ty "wrong handle target")
  let methods = [C.Method n | Constructor (Method n) <- Set.toList facts]
  unless (null args) (at inputs "expected an empty handle argument list")
  case methods of
    [m] -> do
      (sig, output) <- selectedMethod table m
      unless (applicable [] sig && output == Scalar C.HandleResult) (at ty "unsupported acquisition")
      pure m
    _ -> at ty "unresolved acquisition"

-- Form a C link name from the declaring spelling only after selection.
external :: Definition -> Signature -> Result -> Either String C.Procedure
external Routine{routineName = name@(Written _ key), flavor = Written _ kind,
                 foreignAbi = Just (Written _ "\"C\""), departure = throws} sig output
  | Char8.all (\c -> isAscii c && (isAlphaNum c || c == '_')) key = do
    let link = Char8.unpack key
    case (kind, output, passing sig) of
      ("func", Scalar C.HandleResult, []) -> pure (C.External link (C.Open (isJust throws)))
      _ | not (isJust throws) -> at name "unsupported native departure"
      ("proc", Copied Boolean, [C.Handle, C.BytesLoan]) -> pure (C.External link C.TestBytes)
      ("proc", Copied WordValue, [C.Handle]) -> pure (C.External link C.Measure)
      ("proc", Scalar C.Void, [C.Handle, C.ByteTarget]) -> pure (C.External link C.FillBytes)
      ("proc", Scalar C.Void, [C.Handle]) -> pure (C.External link C.Unary)
      ("proc", Scalar C.Void, [C.Handle, C.BytesLoan]) -> pure (C.External link C.WithBytes)
      _ -> at name "unsupported native signature"
external def _ _ = at (routineName def) "unsupported native declaration"

rootField :: Scope -> Head -> Maybe (ByteString, Head)
rootField scope schema = case [(field, target) | RequiredRoot field target <- Set.toList (contributions scope schema)] of
  [root] -> Just root
  _ -> Nothing

nullableFields :: Scope -> Head -> Maybe [Link]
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
  order <- nullWrites scope ty target writes
  pure (C.BuildRegion bits order)
buildRegion _ _ _ _ _ root _ _ = at root "expected an owning result"

-- A result-only owner arrives as the caller's explicit destination.
-- Otherwise obtain that same backing from a writable formal in the role.
backing :: Parameters -> Result -> Name -> Either String C.Value
backing locals result' name@(Written _ role) = case result' of
  Nullable _ output | output == role -> Right C.Destination
  Reference _ output | output == role -> Right C.Destination
  _ -> case [value | Loan ProductLoan{} (Role key) value <- Map.elems locals, key == role] of
    value:_ -> Right (C.BackingOf value)
    [] -> at name "expected an allocation owner"

-- The same named role must drive both applicability and actual placement.
destination :: Parameters -> Result -> Name -> Either String (Owner, Maybe C.Value)
destination locals result' name@(Written _ role)
  | role == "here", Map.notMember role locals = pure (Lexical, Nothing)
  | otherwise = (Role role,) . Just <$> backing locals result' name

bindPointer :: Signatures -> Scope -> Parameters -> Result -> RefBinding -> Name -> Written [Expr]
            -> Name -> Name -> Either String (Parameters, C.Statement)
bindPointer table scope locals result' (RefBinding name@(Written _ key) ty (Written _ expected))
            callee inputs target@(Written _ role) label = do
  unless (Map.notMember key locals) (at name "unsupported shadowing")
  unless (expected == role) (at target "wrong result owner")
  dest <- backing locals result' target
  (inv, output) <- freeCall table scope locals callee inputs (Just (Role role, label))
  case output of
    Nullable array _ | byteArray scope ty == Just array ->
      let slot = Map.size locals
          value = Loan (Pointer array) (Role role) (C.Local slot)
      in pure (Map.insert key value locals, C.PassOwner slot (Just dest) inv)
    _ -> at callee "wrong nullable result"

matchPointer :: Scope -> Parameters -> Name -> RefBinding -> Either String (Parameters, C.Value)
matchPointer scope locals subject (RefBinding name@(Written _ key) ty (Written _ role)) = do
  Loan kind owner value <- loan scope locals (Local subject)
  unless (Map.notMember key locals) (at name "unsupported shadowing")
  case kind of
    Pointer array | byteArray scope ty == Just array && owner == Role role ->
      pure (Map.insert key (Loan (ByteLoan array) owner value) locals, value)
    _ -> at subject "wrong presence arm"

returnNull :: Result -> Name -> Either String C.Statement
returnNull (Nullable _ key) (Written _ role) | key == role = pure C.ReturnNull
returnNull _ name = at name "wrong absent result owner"

nullWrites :: Scope -> Name -> Head -> [Name] -> Either String [Int]
nullWrites scope ty target writes = do
  fields <- maybe (at ty "unsupported link record") Right (nullableFields scope target)
  let indices = Map.fromList (zip [label | Link label _ _ <- fields] [0..])
      index name@(Written _ member) = maybe (at name "unknown field") Right (Map.lookup member indices)
  order <- traverse index writes
  unless (length order == length fields && Set.size (Set.fromList order) == length fields)
    (at ty "expected one null initializer per member")
  pure order

bindRecord :: Scope -> Parameters -> Result -> Name -> Name -> Maybe Name -> [Name]
           -> Either String (Parameters, C.Statement)
bindRecord scope locals output dest@(Written _ key) ty location fields = do
  unless (Map.notMember key locals) (at dest "unsupported shadowing")
  target <- lookupName scope ty
  writes <- nullWrites scope ty target fields
  (owner, storage) <- case location of
    Nothing -> pure (Lexical, Nothing)
    Just name -> destination locals output name
  let n = Map.size locals
      record = Loan (ProductLoan target) owner (C.Local n)
  pure (Map.insert key record locals, C.Record n storage writes)
