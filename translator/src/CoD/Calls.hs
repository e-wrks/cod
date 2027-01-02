module CoD.Calls
  ( signature, selectedMethod, Parameters, parametersOf, passing
  , captures, receiveWords, receiveView, returnView, receiveLoan, receiveScopes, forwardScopes, scopeReader, outputMode, forwardPlaced, place, allocate, beginLoop, store, returnLoan
  , inspect, condition, suppliedCondition, scalarReturn, bindValue, bindAlias, bindScalarRef, assignValue
  , bindPointer, returnNull
  , acquire, buildRegion, bindRecord, rebind, setField
  , supplies, procedureAt, bindBits, bindReference
  , initialize, installView, updateInstalled, initializerBody, checkIOException, ownHandle, install, hereInvocation, suppliedCall, bindSupplied, external
  , invocation, deferredCall, inlineCall, hasInline, construct, appendPiece, textInput, unshadowed, scalarInput
  ) where

import CoD.Body
import CoD.Contract
import qualified CoD.Cpp as C
import CoD.Declaration
import CoD.Header
import CoD.World
import qualified CoD.Layout as L
import Control.Applicative (optional, (<|>))
import Control.Monad (foldM, guard, unless)
import Data.Maybe (isJust, mapMaybe)
import Data.Int (Int32, Int64)
import Data.Word (Word8)
import Data.ByteString (ByteString)
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as Char8
import qualified Data.Text as T
import Data.Text.Encoding (decodeUtf8', encodeUtf8)
import Numeric (readHex)
import Data.Char (isAscii, isAlphaNum)
import Data.List (elemIndex, tails)
import Data.Map.Lazy (Map)
import qualified Data.Map.Lazy as Map
import qualified Data.Set as Set
import Text.Megaparsec (between, parseMaybe, sepEndBy, setOffset, try)

outputMode :: Result (Head w) -> C.Output
outputMode (Delivered (View _ slots)) = C.ViewResult (length slots)
outputMode (Scalar output) = output
outputMode (Copied EnumValue{}) = C.CodeResult
outputMode (Copied Int32Value) = C.Int32Result
outputMode (NamedWords labels) = C.WordsResult (length labels)
outputMode (Copied SignedValue) = C.SignedResult
outputMode (Copied RuneValue) = C.RuneResult
outputMode (Copied Boolean) = C.BoolResult
outputMode (Copied (ChoiceValue _ modes)) = C.ChoiceResult (maximum (map (length . snd) modes))
outputMode (Copied (WordProduct _ fields)) = C.WordsResult (length fields)
outputMode Copied{} = C.WordResult
outputMode PlacedPointer{} = C.PlacedLink
outputMode PlacedRecord{} = C.PlacedLink
outputMode WritableView{} = C.LinkResult
outputMode Initialized{} = C.PlacedLink
outputMode AbstractResult{} = C.LinkResult
outputMode AbstractNullable{} = C.PlacedLink
outputMode ReadView{} = C.LinkResult
outputMode Existing{} = C.LinkResult
outputMode Owned{} = C.RegionResult
outputMode (BorrowedArray array _) = C.BorrowedArray (elements array)
outputMode (Nullable array _) = C.ArrayResult (elements array)
outputMode (Reference array _) = C.ArrayResult (elements array)

elements :: ArrayType h -> C.Elements
elements (ArrayType _ _ Octets) = C.Octets
elements (ArrayType _ _ Codes{}) = C.Codes
elements (ArrayType _ _ BrandedWords{}) = C.Words
elements (ArrayType _ _ Records{}) = C.Records

scalarElement :: Written a -> ArrayType h -> Either String (Kind h)
scalarElement _ (ArrayType _ _ Octets) = pure ByteValue
scalarElement _ (ArrayType _ _ (Codes h)) = pure (EnumValue h)
scalarElement _ (ArrayType _ _ (BrandedWords key)) = pure (IndexValue key)
scalarElement site _ = at site "expected a scalar array"

arrayType :: Scope w -> Name -> Maybe (ArrayType (Head w))
arrayType scope name = do
  key <- either (const Nothing) Just (lookupName scope name)
  arrayKey scope key

arrayKey :: Scope w -> Head w -> Maybe (ArrayType (Head w))
arrayKey scope key = case storageOf scope key of
    Just (ArrayLayout axis item) -> Just (ArrayType key axis item)
    _ -> Nothing

data Loan w = Loan (Kind (Head w)) (Owner (Head w)) C.Value
type Parameters w = Map ByteString (Loan w)

signature :: Scope w -> Definition -> Either String (Signature (Head w))
signature scope (Routine Nothing (Written _ "func") Nothing Nothing name (Written _ params)
                 Nothing Nothing Nothing (Just _) (Just _)) = do
  target <- lookupName scope name
  L.Layout _ _ members <- layoutOf scope target name
  let bit (L.Field _ (Inline (Builtin BooleanType)) _ _) = True
      bit _ = False
      input = (,) <$> ordinary <*> (punct ":" *> ordinary)
  unless (all bit members) (at name "unsupported constructor fields")
  args <- maybe (at name "unsupported constructor parameters") pure
    (parseMaybe (between (punct "(") (punct ")") (input `sepEndBy` punct ",")) params)
  types <- traverse (scalarType scope . snd) args
  unless (all (== Boolean) types) (at name "unsupported constructor inputs")
  let formals = zipWith ByValue [label | (Written _ label, _) <- args] types
  pure (Signature [] formals (Just (Initialized target)))
-- A short readonly accessor borrows its receiver. Its implicit owner
-- cannot be used as an explicit allocation argument in the body.
signature scope (Routine (Just _) (Written _ "func") Nothing (Just receiverType)
                 (Written _ label) (Written _ params) output Nothing Nothing Nothing _)
  | "@" `B.isPrefixOf` label
  , Just _ <- parseMaybe (punct "(" *> punct ")") params = do
      receiver <- case arrayType scope receiverType of
        Just array -> pure (ArrayLoan array ReadonlyTarget BorrowOnly)
        Nothing -> do
          target <- lookupName scope receiverType
          _ <- layoutOf scope target receiverType
          pure (ProductLoan target ReadonlyTarget BorrowOnly)
      let result' = output >>= either (const Nothing) (Just . Copied) . scalarType scope
      pure (Signature [] [ImplicitSelf receiver] result')
signature scope (Routine qualifier (Written _ flavorName) abi subject name params
                          output throws roles Nothing _)
  | flavorName == "proc" || flavorName == "func"
  , not (isJust qualifier) || isJust subject = do
    mapM_ (checkIOException scope) throws
    binders <- maybe (Right []) (\group -> inside group
      (between (punct "[") (punct "]") (roleBinder `sepEndBy` punct ","))) roles
    let owners = [o | Left o <- binders]
    generic <- case [t | Right t <- binders] of
      [] -> pure Nothing
      [t] | Just written <- output -> Just <$> inside written (abstract t)
      _ -> at name "unsupported type binders"
    -- A generic producer can sit next to ordinary inputs and other
    -- here parameters. They use the same contracts as a concrete call.
    let param = case generic of
          Nothing -> input
          Just (ty,role,access,_) -> try (producer ty role access) <|> input
    inputs <- inside params (between (punct "(") (punct ")") (param `sepEndBy` punct ","))
    members <- traverse (\group -> inside group receiverInput) subject
    raw <- sequence (maybe inputs (:inputs) members)
    let declared = Map.fromList owners
        -- A writable product can be received under const owner. Such a
        -- formal supplies write access but cannot place new records.
        authorize (Formal label (ProductLoan headType access _) role)
          | Map.lookup role declared == Just True =
              Formal label (ProductLoan headType access CanAllocate) role
        authorize (Formal label (ProductPointer headType access _) role)
          | Map.lookup role declared == Just True =
              Formal label (ProductPointer headType access CanAllocate) role
        authorize (Formal label (ArrayLoan array access _) role)
          | Map.lookup role declared == Just True =
              Formal label (ArrayLoan array access CanAllocate) role
        authorize (ViewInput label access view args) =
          let grant r = if Map.lookup r declared == Just True then CanAllocate else BorrowOnly
          in ViewInput label access view [(r,grant r) | (r,_) <- args]
        authorize other = other
        formals = map authorize raw
        borrowed = Map.fromListWith (||) $
          -- A callback returning in W ties its answer to W but supplies
          -- no backing or allocation authority to the receiver.
          [(key, allocating ty) | Formal _ ty key <- formals, carriesRole ty] ++
          [(r,grant == CanAllocate) | ViewInput _ _ _ args <- formals, (r,grant) <- args]
        result' = case (generic,abi,output) of
          (Just (_,_,_,result),_,_) -> Just result
          (_,Just _, Nothing) -> Just (Scalar C.HandleResult)
          _ -> do
            resultKind <- resultType =<< output
            -- A result-only role needs a supplied destination. A record
            -- or array input can instead carry the same role and its authority.
            case resultKind of
              Reference a role | Map.member role borrowed -> Just (BorrowedArray a (Role role))
              WritableView h (Role role) | Map.notMember role borrowed ->
                Just (PlacedRecord h WritableTarget role)
              ReadView h (Role role) | Map.notMember role borrowed ->
                Just (PlacedRecord h ReadonlyTarget role)
              Existing h access (Role role) | Map.notMember role borrowed -> Just (PlacedPointer h access role)
              _ -> Just resultKind
        demands = case result' >>= destinationRole of
          Just role -> Map.insert role True borrowed
          Nothing -> borrowed
    unless (declared == demands && Map.size declared == length owners)
      (at name "unsupported owner roles")
    let slot = either (OwnerSlot . fst) TypeSlot
    pure (Signature (map slot binders) formals result')
  where
    inside (Written (Site (ByteOffset start) _) bytes) p =
      maybe (at name "unsupported procedure header") Right (parseMaybe (setOffset start *> p) bytes)
    keyName = (\(Written _ key) -> key) <$> ordinary
    roleBinder = Left <$> owner <|> Right <$> keyName
    abstract key = do
      required <- True <$ word "ref" <|> False <$ word "ptr"
      access <- targetAccess <$> optional (word "const")
      ty <- keyName
      role <- word "in" *> keyName
      guard (key == ty)
      pure (ty,role,access,(if required then AbstractResult else AbstractNullable) ty role access)
    producer ty role access = do
      label <- word "here" *> keyName
      punct "(" *> punct ")" *> punct "->" *> word "ref" *> pure ()
      ro <- targetAccess <$> optional (word "const")
      target <- keyName
      ownerKey <- word "in" *> keyName
      guard (target == ty && ownerKey == role && ro == access)
      pure (Right (Formal label (HereReader access) role))
    owner = do
      ro <- optional (word "const")
      Written _ key <- word "owner" *> ordinary
      pure (key, not (isJust ro))
    receiverInput = productReceiver <|> viewParameter "self" qualifier
    productReceiver = do
      guard (not (isJust qualifier))
      between (punct "(") (punct ")") $
        formal "self" <$> (isJust <$> optional (word "const")) <*> ordinary <*> (word "in" *> ordinary)
    viewInput = do
      Written _ label <- word "view" *> ordinary <* punct ":"
      viewParameter label =<< optional (word "const")
    viewParameter label ro = do
      (ty, args) <- viewType
      pure $ do
        h <- lookupName scope ty
        view@(View _ fields) <- maybe (at ty "unsupported view parameter") pure (viewOf scope h (map Role args))
        -- Each role needs a component to establish its actual owner.
        let represented = [o | Component _ _ _ o <- fields]
        unless (all ((`elem` represented) . Role) args) (at ty "unrepresented view owner")
        pure (ViewInput label (targetAccess ro) view [(r,BorrowOnly) | r <- args])
    input = viewInput <|> supplier <|> handle <|> pointerInput <|> referenceInput <|> valueInput
    valueInput = do
      Written _ label <- ordinary
      punct ":"
      let predicate = do
            arg <- word "func" *> between (punct "(") (punct ")") ordinary
            ret <- punct "->" *> ordinary
            pure $ do
              domain <- scalarType scope arg
              range <- scalarType scope ret
              unless (domain == RuneValue && range == Boolean) (at arg "unsupported function input")
              pure (ByValue label RunePredicate)
          plain = do
            ro <- optional (word "const")
            ty <- ordinary
            binder <- optional (word "in" *> ordinary)
            pure $ case binder of
              Just bound -> formal label (isJust ro) ty bound
              Nothing | Written _ "UInt8" <- ty, builtinType scope ty -> pure (ByValue label ByteValue)
              Nothing -> case scalarType scope ty of
                Right k -> pure (ByValue label k)
                Left err -> do
                  h <- lookupName scope ty
                  fields <- maybe (Left err) pure (wordFields scope ty h)
                  pure (ByValue label (WordProduct h fields))
      predicate <|> plain
    pointerInput = do
      Written _ label <- word "ptr" *> ordinary <* punct ":"
      ro <- optional (word "const")
      ty <- ordinary
      Written _ role <- word "in" *> ordinary
      pure $ do
        h <- lookupName scope ty
        _ <- layoutOf scope h ty
        pure (Formal label (ProductPointer h (targetAccess ro) BorrowOnly) role)
    referenceInput = do
      Written _ label <- word "ref" *> ordinary <* punct ":"
      ro <- isJust <$> optional (word "const")
      ty <- ordinary
      bound <- word "in" *> ordinary
      pure $ do
        arg <- formal label ro ty bound
        case arg of
          Formal _ ProductLoan{} _ -> pure arg
          Formal _ ArrayLoan{} _ -> pure arg
          Formal _ BooleanRef _ -> pure arg
          Formal _ WordRef _ -> pure arg
          Formal _ IndexRef{} _ -> pure arg
          Formal _ EnumRef{} _ -> pure arg
          Formal _ Plain _ -> pure arg
          _ -> at ty "unsupported explicit reference"
    supplier = do
      Written _ label <- word "here" *> ordinary
      args <- between (punct "(") (punct ")") ((referenceInput <|> valueInput) `sepEndBy` punct ",")
      punct "->"
      placed <- optional (word "ref" *> word "const")
      ty <- ordinary
      role <- traverse (const (word "in" *> ordinary)) placed
      pure $ do
        params' <- sequence args
        let supported (Formal _ ProductLoan{} _) = True
            supported (ByValue _ Boolean) = True
            supported (ByValue _ IndexValue{}) = True
            supported (ByValue _ WordProduct{}) = True
            supported _ = False
        case role of
          Just (Written _ outputRole) -> do
            h <- lookupName scope ty
            unless (storedTarget scope h && all copied params') (at ty "unsupported here loan")
            pure (Formal label (HereInputs (ReturnsLoan h) params') outputRole)
          Nothing -> case (params', resultType ty) of
            ([], Just (Scalar C.Void)) -> pure (Supplier label ReturnsVoid)
            ([], Just (Copied Boolean)) -> pure (Supplier label ReturnsBool)
            (_, Just (Scalar C.Void)) | all supported params' ->
              pure (ByValue label (HereInputs ReturnsVoid params'))
            (_, Just (Copied Boolean)) | all supported params' ->
              pure (ByValue label (HereInputs ReturnsBool params'))
            _ -> at ty "unsupported here signature"
      where
        copied (ByValue _ WordProduct{}) = True
        copied _ = False
    handle = do
      Written _ label <- try (word "handle" *> ordinary)
      ty <- punct ":" *> ordinary
      Written _ role <- word "in" *> ordinary
      pure $ do
        key <- lookupName scope ty
        unless (NativeHandle `elem` (contributions scope key)) (at ty "expected a handle")
        pure (Formal label (HandleLoan key) role)
    formal label ro ty@(Written _ key) (Written _ role)
      | ro && builtinType scope ty, key == "String" = Right (Formal label Plain role)
      | not ro, Right (EnumValue h) <- scalarType scope ty = Right (Formal label (EnumRef h) role)
      | not ro, Right (IndexValue h) <- scalarType scope ty = Right (Formal label (IndexRef h) role)
      | not ro && builtinType scope ty, key == "UInt64" = Right (Formal label WordRef role)
      | not ro && builtinType scope ty, key == "bool" = Right (Formal label BooleanRef role)
      | ro && builtinType scope ty, key == "CString" = Right (Formal label NulFree role)
      | Just array <- arrayType scope ty = Right (Formal label (ArrayLoan array (if ro then ReadonlyTarget else WritableTarget) BorrowOnly) role)
      | otherwise = do
          h <- lookupName scope ty
          if isBuilder scope h then pure (Formal label (if ro then Readonly h else Writable h) role)
          else do
            unless (storedTarget scope h) (at ty "unsupported product input")
            pure (Formal label (ProductLoan h (if ro then ReadonlyTarget else WritableTarget) BorrowOnly) role)
    -- input_read_exact writes the target under const owner D. The native
    -- loan supplies no allocation authority through that owner.
    carriesRole HereInputs{} = False
    carriesRole _ = True
    allocating (ProductLoan _ _ authority) = authority == CanAllocate
    allocating (ProductPointer _ _ grant) = grant == CanAllocate
    allocating (ArrayLoan _ _ grant) = grant == CanAllocate
    allocating Writable{} = True
    allocating WordRef = True
    allocating _ = False
    resultType ty@(Written (Site (ByteOffset start) _) key)
      | key == encodeUtf8 "⊥" = Just (Scalar C.Bottom)
      | builtinType scope ty, key == "void" = Just (Scalar C.Void)
      | Right tyKind <- scalarType scope ty = Just (Copied tyKind)
      | Just (Written _ fields) <- parseMaybe (setOffset start *> braces ((,) <$> ordinary <*> (punct ":" *> ordinary))) key = do
          let label (Written _ field, ty'@(Written _ "UInt64")) | builtinType scope ty' = Just field
              label _ = Nothing
          NamedWords <$> traverse label fields
      | Just name' <- parseMaybe (setOffset start *> word "val" *> ordinary) key = do
          h <- either (const Nothing) Just (lookupName scope name')
          let supported (Builtin RuneType) = True
              supported (Builtin UInt64) = True
              supported target = storageOf scope target == Just WordStorage
              copied (field, Inline t) | supported t = Just (field,t)
              copied _ = Nothing
              arm (label, slots) = (label,) <$> traverse copied slots
          case [tags | Choices tags <- contributions scope h] of
            [tags@(_:_)] -> Copied . ChoiceValue h <$> traverse arm tags
            [] | Just _ <- enumLabels scope h -> Just (Copied (EnumValue h))
            [] -> Copied . WordProduct h <$> wordFields scope name' h
            _ -> Nothing
      | Just (tyName, ownerArgs) <- parseMaybe (setOffset start *> viewType) key = do
          h <- either (const Nothing) Just (lookupName scope tyName)
          Delivered <$> viewOf scope h (map Role ownerArgs)
      | Just schema <- parseMaybe (word "own" *> word "region" *> punct ":" *> ordinary) key = do
          target <- either (const Nothing) Just (lookupName scope schema)
          _ <- rootFields scope target
          pure (Owned target)
      | Just (productName, Written _ role) <- parseMaybe writable key = do
          h <- either (const Nothing) Just (lookupName scope productName)
          guard (storedTarget scope h)
          pure (WritableView h (Role role))
      | Just (productName, Written _ role) <- parseMaybe existing key = do
          h <- either (const Nothing) Just (lookupName scope productName)
          _ <- L.layout scope h
          pure (Existing h WritableTarget (Role role))
      | otherwise = do
          (required, name', Written _ role) <- parseMaybe (setOffset start *> reference) key
          case arrayType scope name' of
            Just array -> pure ((if required then Reference else Nullable) array role)
            Nothing -> do
              h <- either (const Nothing) Just (lookupName scope name')
              guard (storedTarget scope h)
              pure (if required then ReadView h (Role role) else Existing h ReadonlyTarget (Role role))
    viewType = do
      name' <- ordinary
      args <- between (punct "[") (punct "]") (ordinary `sepEndBy` punct ",")
      pure (name', [role | Written _ role <- args])
    writable = (,) <$> (word "ref" *> ordinary) <*> (word "in" *> ordinary)
    existing = (,) <$> (word "ptr" *> ordinary) <*> (word "in" *> ordinary)
    reference = (,,) <$> (True <$ word "ref" <|> False <$ word "ptr")
                     <*> (word "const" *> ordinary) <*> (word "in" *> ordinary)
signature _ _ = Left "unsupported callable header"

checkIOException :: Scope w -> Name -> Either String ()
checkIOException scope ty = do
  target <- lookupName scope ty
  unless (target == Builtin IOException) (at ty "unsupported exception")

parametersOf :: Signature (Head w) -> Parameters w
parametersOf (Signature _ formals result) =
  -- The explicit destination is an unnamed backing parameter. Its role
  -- also authorizes calls through loans obtained inside this body.
  let inputs = Map.fromList (zipWith parameter [0..] formals)
  in case result >>= destinationRole of
    Just role -> Map.insert "" (Loan ResultBacking (Role role) C.Destination) inputs
    Nothing -> inputs
  where
    -- A word slot reads and writes like a local in the body. The
    -- formal retains the passing mode used to deliver that slot.
    parameter i (Formal key (EnumRef h) owner) = (key, Loan (EnumValue h) (Role owner) (C.Parameter i))
    parameter i (Formal key (IndexRef h) owner) = (key, Loan (IndexValue h) (Role owner) (C.Parameter i))
    parameter i (Formal key WordRef owner) = (key, Loan WordValue (Role owner) (C.Parameter i))
    parameter i (Formal key ty owner) = (key, Loan ty (Role owner) (C.Parameter i))
    parameter i arg@(ViewInput key _ _ _) = (key, Loan (kindOf arg) Lexical (C.Parameter i))
    parameter i (ImplicitSelf ty) = ("self", Loan ty SelfOwner (C.Parameter i))
    parameter i (ByValue key ty) = (key, Loan ty Lexical (C.Parameter i))
    parameter i (Supplier key r) = (key, Loan (HereBody r) Lexical (C.Parameter i))

hereInvocation :: Scope w -> Parameters w -> HereResult (Head w) -> Name -> Written [Expr] -> Maybe (Either String C.Value)
hereInvocation scope locals result name@(Written _ key) inputs@(Written _ args) = case Map.lookup key locals of
  Just (Loan (HereBody r) _ value) | null args, r == result -> Just (pure (C.ReadHere value []))
  Just (Loan (HereInputs r formals) _ value) | r == result -> Just $ do
    actual <- traverse (argument scope locals) args
    values <- maybe (at inputs "unsupported group inputs") pure (matchInputs formals actual)
    -- Invocation uses the roles already fixed by the enclosing call.
    unless (all (\(role,owner) -> Role role == owner) (correspondences formals values))
      (at inputs "wrong invocation owner")
    C.ReadHere value <$> operands scope name (Signature [] formals Nothing) values
  _ -> Nothing

kindOf :: Formal (Head w) -> Kind (Head w)
kindOf (Formal _ ty _) = ty
kindOf (ViewInput _ access view roles) = LexicalView access view [Role r | (r,CanAllocate) <- roles]
kindOf (ImplicitSelf ty) = ty
kindOf (ByValue _ ty) = ty
kindOf (Supplier _ r) = HereBody r

passing :: Signature (Head w) -> [C.Passing]
passing (Signature _ formals _) = map (mode . kindOf) formals

-- A location can supply either a loan or a copied bits product. Read the
-- selected fields at this argument's turn, before a later argument can write.
operands :: Scope w -> Name -> Signature (Head w) -> [Loan w] -> Either String [(C.Passing, C.Value)]
operands scope site (Signature _ formals _) actual =
  sequence (zipWith (prepare . kindOf) formals actual)
  where
    prepare kind@(WordProduct h fields) source =
      (mode kind,) <$> wordSnapshot scope site h fields source
    prepare kind (Loan _ _ v) = pure (mode kind, v)

wordSnapshot :: Scope w -> Name -> Head w -> [(ByteString, Head w)] -> Loan w -> Either String C.Value
wordSnapshot scope site h fields (Loan kind _ value) = case kind of
  ProductLoan k _ _ | k == h -> do
    (shape,saved) <- copyWords scope site h value
    unless (fields == shape) (at site "unsupported copied input layout")
    pure saved
  _ | kind == WordProduct h fields -> pure value
  _ -> at site "unsupported copied value"

mode :: Kind (Head w) -> C.Passing
mode ByteValue = C.Code
mode EnumValue{} = C.Code
mode EnumRef{} = C.CodeRef
mode RunePredicate = C.Predicate
mode RuneValue = C.Rune
mode Boolean = C.Boolean
mode BooleanRef = C.BooleanRef
mode IndexValue{} = C.Unsigned
mode Int32Value = C.Signed32
mode SignedValue = C.Signed
mode (WordProduct _ fields) = C.FixedWords (length fields)
mode WordValue = C.Unsigned
mode IndexRef{} = C.WordRef
mode WordRef = C.WordRef
mode LexicalView{} = C.ViewRef
mode ProductLoan{} = C.ProductRef
mode ProductPointer{} = C.ProductRef
mode (HereInputs result args) = C.HereInputs output (map (mode . kindOf) args)
  where
    output = case result of
      ReturnsVoid -> C.Void
      ReturnsBool -> C.BoolResult
      ReturnsLoan{} -> C.LinkResult
mode HereReader{} = C.HereReader
mode (HereBody ReturnsVoid) = C.Here
mode (HereBody ReturnsBool) = C.HereTest
mode (HereBody ReturnsLoan{}) = C.HereInputs C.LinkResult []
mode HandleLoan{} = C.Handle
mode Writable{} = C.BuilderRef
mode Readonly{} = C.ConstBuilderRef
mode (ArrayLoan a WritableTarget _) = C.ArrayTarget (elements a)
mode (ArrayLoan a ReadonlyTarget _) = C.ArrayLoan (elements a)
mode _ = C.TextLoan

isBuilder :: Scope w -> Head w -> Bool
isBuilder scope key = BuilderStorage `elem` (contributions scope key)

selectedMethod :: Scope w -> Method w -> Either String (Signature (Head w), Result (Head w))
selectedMethod scope method = do
  sig@(Signature _ _ output) <- methodHeader scope method
  maybe (Left "unsupported selected result") (Right . (sig,)) output

-- A declaration site can belong to an entirely different revision.
-- Report a missing executable interpretation at this occurrence.
linkAt :: Name -> Scope w -> Method w -> Either String C.Link
linkAt use scope m = either (at use) Right (selectedLink scope m)

unshadowed :: Scope w -> Parameters w -> Name -> Either String (Head w)
unshadowed scope locals name@(Written _ key)
  | Map.member key locals = at name "unsupported parameter use"
  | otherwise = lookupName scope name

-- The caller supplies the same launch owner at any position. Two
-- independent role names in the declaration do not require inequality.
matchInputs :: [Formal (Head w)] -> [Argument w] -> Maybe [Loan w]
matchInputs formals actual
  | length formals == length actual
  , Right values <- sequence (zipWith (contextual . kindOf) formals actual)
  , applicable values formals = Just values
  | otherwise = Nothing

-- A borrowed record supplies its declared components together. Compare
-- repeated owner roles across the whole call, including ordinary loans.
correspondences :: [Formal (Head w)] -> [Loan w] -> [(ByteString,Owner (Head w))]
correspondences formals actuals = concat (zipWith pair formals actuals)
  where
    pair (Formal _ _ role) (Loan _ source _) = [(role,source)]
    pair (ByValue _ (HereInputs _ needed)) (Loan (HereInputs _ given) _ _) =
      [(r,Role k) | (Formal _ _ r, Formal _ _ k) <- zip needed given]
    pair (ViewInput _ _ (View _ slots) _) (Loan (LexicalView _ (View _ actual) _) _ _) =
      [(r,o) | (Component _ _ _ (Role r),Component _ _ _ o) <- zip slots actual]
    pair _ _ = []

applicable :: [Loan w] -> [Formal (Head w)] -> Bool
applicable args formals =
  all accepts pairs &&
  and [a /= b || x == y | (a,x):rest <- tails (correspondences formals args), (b,y) <- rest]
  where
    pairs = zip formals args
    accepts (formal, Loan supplied _ value) =
      let demand = kindOf formal in
      case (demand, supplied) of
        (HereInputs r expected, HereInputs s offered) -> r == s && map kindOf expected == map kindOf offered
        (LexicalView access (View h slots) grants, LexicalView given (View k fields) have) ->
          h == k && (access == ReadonlyTarget || given == WritableTarget)
          && length slots == length fields
          && and [a == b && t == u && x == y && (r `notElem` grants || o `elem` have)
                 | (Component a x t r, Component b y u o) <- zip slots fields]
        _ | demand == supplied -> True
        (EnumRef h, EnumValue k) | h == k -> case value of
          C.Local{} -> True
          C.Parameter{} -> True
          _ -> False
        (IndexRef h, IndexValue k) | h == k -> case value of
          C.Slot{} -> True
          C.Parameter{} -> True
          _ -> False
        (WordRef, WordValue) | C.Slot{} <- value -> True
        (Plain, NulFree) -> True
        (Readonly a, Writable b) -> a == b
        (ProductPointer h access _, _) -> suppliesPointer h access supplied
        (WordProduct a _, ProductLoan b _ _) -> a == b
        (ProductLoan a access need, ProductLoan b offered have) ->
          a == b && permits access need offered have
        (ArrayLoan a _ _, Fresh b) -> a == b
        (ArrayLoan a access need, ArrayLoan b offered have) ->
          a == b && permits access need offered have
        _ -> False

    permits access need offered have =
      (access == ReadonlyTarget || offered == WritableTarget)
      && (need == BorrowOnly || have == CanAllocate)

-- Only compare equalities of otherwise aligned signatures.
stronger :: Signature (Head w) -> Signature (Head w) -> Bool
stronger left right =
  map shape a == map shape b && required b `Set.isProperSubsetOf` required a
  where
    a = patterns left
    b = patterns right
    shape (LoanPattern k _) = LoanPattern k 0
    shape (ViewPattern access h args) = ViewPattern access h [(0,g) | (_,g) <- args]
    shape (GroupPattern r xs) = GroupPattern r (map shape xs)
    shape other = other
    roles (LoanPattern _ r) = [r]
    roles (ViewPattern _ _ args) = map fst args
    roles (GroupPattern _ xs) = concatMap roles xs
    roles _ = []
    required fields = Set.fromList
      [(i,j) | (i,x):rest <- tails (zip [0::Int ..] (concatMap roles fields))
             , (j,y) <- rest, x == y]

invocation :: Scope w -> Parameters w -> Name -> Written [Expr]
           -> Either String (C.Invocation, Result (Head w))
invocation scope locals name inputs = freeCall scope locals name inputs Nothing

-- A labelled owner can already be carried by an input. Only a
-- result-only role needs a separate backing argument in generated code.
data Placement w = Placement (Owner (Head w)) Name C.Value

freeCall :: Scope w -> Parameters w -> Name -> Written [Expr] -> Maybe (Placement w)
         -> Either String (C.Invocation, Result (Head w))
freeCall scope locals name inputs placement = do
  methods <- family scope locals name
  apply scope locals name inputs [] methods placement

suppliedCall :: Scope w -> Parameters w -> Name -> Written [Expr] -> C.Value
             -> Either String (C.Invocation, Result (Head w))
suppliedCall scope locals name inputs body = do
  methods <- family scope locals name
  -- A trailing supplier occupies slot one. Its body runs only on invocation.
  apply scope locals name inputs [Loan (HereBody ReturnsVoid) Lexical body] methods Nothing

family :: Scope w -> Parameters w -> Name -> Either String [Method w]
family scope locals name = do
  target <- unshadowed scope locals name
  unless (isFamily target) (at name "unsupported callable")
  traverse free (contributions scope target)
  where
    free (Free m) = Right m
    free _ = at name "unsupported family contribution"

memberCall :: Scope w -> Parameters w -> Name -> Name -> Written [Expr] -> Maybe (Placement w)
           -> Either String (C.Invocation, Result (Head w))
memberCall scope locals subject name inputs placement = do
  (receiver, methods) <- receiverFamily scope locals (Local subject) name
  apply scope locals name inputs [receiver] methods placement

receiverFamily :: Scope w -> Parameters w -> Expr -> Name -> Either String (Loan w, [Method w])
receiverFamily scope locals subject name@(Written _ key) = do
  receiverLoan@(Loan ty _ _) <- loan scope locals subject
  target <- case ty of
    Writable h -> Right h
    Readonly h -> Right h
    ProductLoan h _ _ -> Right h
    LexicalView _ (View h _) _ -> Right h
    ArrayLoan (ArrayType h _ _) _ _ -> Right h
    Fresh (ArrayType h _ _) -> Right h
    _ -> at name "unsupported receiver"
  pure (receiverLoan, familyMethods scope target (Just key))

hasInline :: Written [Expr] -> Bool
hasInline (Written _ args) = any supplied args
  where
    supplied InlineBody{} = True
    supplied _ = False

bindInput :: Parameters w -> (ByteString -> Either String (Owner (Head w))) -> Parameters w
          -> (Formal (Head w),Name) -> Either String (Parameters w)
bindInput locals sourceOf env (formal, binder@(Written _ param)) = do
  unless (Map.notMember param env) (at binder "unsupported shadowing")
  let slot = C.Local (Map.size env)
  arg <- case formal of
    Formal _ (ProductLoan record access _) role -> do
      source <- sourceOf role
      -- The supplier's grant is independent of target access.
      let grant = authorityIn locals source
      pure (Loan (ProductLoan record access grant) source slot)
    ByValue _ kind -> pure (Loan kind Lexical slot)
    _ -> at binder "unsupported here parameter"
  pure (Map.insert param arg env)

type Full w = Parameters w -> [(C.Passing,Int)] -> Result (Head w) -> [Statement] -> Either String C.Value

callbackOutput :: HereResult h -> Owner h -> Result h
callbackOutput ReturnsVoid _ = Scalar C.Void
callbackOutput ReturnsBool _ = Copied Boolean
callbackOutput (ReturnsLoan h) owner = ReadView h owner

type Group w = [Statement] -> Parameters w -> Either String [C.Statement]

-- The receiver precedes all explicit inputs. A trailing body occupies
-- the first explicit position. A written argument keeps its own slot.
inlineCall :: Scope w -> Parameters w -> Maybe Expr -> Name -> Written [Expr] -> Maybe [Statement]
           -> Full w -> Either String (C.Invocation, Result (Head w))
inlineCall scope locals subject name inputs trailing =
  callWithBodies scope locals subject name groups inputs Nothing
  where groups = [([],FullBody body) | Just body <- [trailing]]

callWithBodies :: Scope w -> Parameters w -> Maybe Expr -> Name -> [([Name], CallTail)]
             -> Written [Expr] -> Maybe (Group w) -> Full w
             -> Either String (C.Invocation, Result (Head w))
callWithBodies scope locals subject name groups inputs@(Written _ args) check full = do
  (prefix,methods) <- case subject of
    Nothing -> ([],) <$> family scope locals name
    Just expr -> do
      (receiver,members) <- receiverFamily scope locals expr name
      pure ([Right (Typed receiver)],members)
  let prepare (InlineBody names (Written _ body)) = pure (Left (names,body))
      prepare arg = Right <$> argument scope locals arg
  written <- traverse prepare args
  let slots = prefix ++ map Left groups ++ written
      fit formals = do
        guard (length formals == length slots)
        matched <- sequence (zipWith pair formals slots)
        let concrete = [(formal,value) | (formal,Right value) <- zip formals matched]
        guard (applicable (map snd concrete) (map fst concrete))
        pure (matched, unzip concrete)
      pair formal (Left (names,body)) = do
        let kind = kindOf formal
        (result,params) <- case kind of
          HereBody r -> Just (r,[])
          HereInputs r ps -> Just (r,ps)
          _ -> Nothing
        guard (length names == length params)
        pure (Left (formal,kind,result,zip params names,body))
      pair formal (Right arg) = either (const Nothing) (Just . Right) (contextual (kindOf formal) arg)
  selected <- selectWith (methodHeader scope) inputs methods fit
  (m,sig,(pairs,(others,values))) <- maybe (at inputs "unsupported supplied call") pure selected
  let supply (Right value) = pure value
      supply (Left (formal,kind,result,params,body)) = do
        owner <- case formal of
          Formal _ _ role -> productOwner inputs others values role
          _ -> pure Lexical
        inner <- foldM (bindInput locals (productOwner inputs others values)) locals params
        let bindings = zip (map (mode . kindOf . fst) params) [Map.size locals ..]
        callback <- case body of
          FullBody stmts -> full inner bindings (callbackOutput result owner) stmts
          SuppliedGroup stmts | result == ReturnsVoid, Just group <- check ->
            C.Callback bindings <$> group stmts inner
          _ -> at name "unsupported supplied body"
        pure (Loan kind owner callback)
  actual <- traverse supply pairs
  resolveCall scope name inputs Nothing actual (m,sig)

apply :: Scope w -> Parameters w -> Name -> Written [Expr] -> [Loan w] -> [Method w] -> Maybe (Placement w)
      -> Either String (C.Invocation, Result (Head w))
apply scope locals name inputs@(Written _ args) initial methods placement = do
  actual <- (map Typed initial ++) <$> traverse (argument scope locals) args
  best <- select placement (methodHeader scope) inputs methods actual
  (m,sig,values) <- maybe (at inputs "unsupported invocation") pure best
  resolveCall scope name inputs placement values (m, sig)

deferredCall :: Scope w -> Parameters w -> Name -> Written [Expr] -> Either String C.Statement
deferredCall scope locals name inputs = do
  (call, result) <- invocation scope locals name inputs
  unless (result == Scalar C.Void) (at name "unsupported delayed call")
  pure (C.Call call)

-- Match each supplied body in its written slot together with ordinary inputs.
-- An untyped group cannot break a tie by what its body happens to do.
bindSupplied :: Scope w -> Parameters w -> Receipt -> Maybe Expr -> Name -> [([Name], CallTail)] -> Written [Expr]
             -> Group w -> Full w
             -> Either String (Parameters w, C.Statement)
bindSupplied scope locals receipt receiver name groups inputs check full = do
  let receive dest@(Written _ key) kind owner inv = do
        unless (Map.notMember key locals) (at dest "unsupported shadowing")
        let n = Map.size locals
        pure (Map.insert key (Loan kind owner (C.Local n)) locals, C.Let n (C.Called inv))
  (inv,out) <- callWithBodies scope locals receiver name groups inputs (Just check) full
  case (receipt, out) of
    (NoResult, Scalar C.Void) -> pure (locals,C.Call inv)
    (FixedLoan dest, ReadView target owner) -> receive dest (ProductLoan target ReadonlyTarget BorrowOnly) owner inv
    (Cursor (RefBinding dest Nothing ty (Written _ role)), Existing h WritableTarget owner)
      | owner == Role role, lookupName scope ty == Right h -> receive dest (ProductPointer h WritableTarget (authorityIn locals owner)) owner inv
    _ -> at name "wrong supplied call result"

-- Each nested full scope has its own here. Keep captured loans together
-- by lexical depth, retaining their actual slots and all other owners.
captures :: Parameters w -> Parameters w
captures = Map.map capture
  where
    capture (Loan kind owner slot) = Loan (carried kind) (outer owner) slot
    carried (LexicalView access (View h fields) grants) =
      LexicalView access (View h (map shift fields)) (map outer grants)
    carried kind = kind
    shift (Component label access h owner) = Component label access h (outer owner)
    outer Lexical = Enclosing 1
    outer (Enclosing depth) = Enclosing (depth + 1)
    outer owner = owner

-- Only the selected header supplies the two labels. Resolve the actual
-- type and role in the enclosing caller. The result is consumed after
-- binding them and cannot make a candidate applicable.
abstractProduct :: Result h -> Maybe (ByteString,ByteString,Access)
abstractProduct (AbstractResult ty role access) = Just (ty,role,access)
abstractProduct (AbstractNullable ty role access) = Just (ty,role,access)
abstractProduct _ = Nothing

scopedContract :: Scope w -> Parameters w -> Int -> Name -> Clause
               -> Either String (C.Link, Signature (Head w), Result (Head w), Name, Name)
scopedContract scope locals arity name clause = do
  methods <- family scope locals name
  m <- case methods of
    [single] -> pure single
    _ -> at name "unsupported scoped family"
  sig@(Signature slots formals result) <- either (const (at name "unsupported scoped header")) Right (methodHeader scope m)
  let actual kind label = [a | (slot,(a,key)) <- zip slots clause, selects slot key]
        where
          selects slot Nothing = slot == kind label
          selects _ (Just (Written _ key)) = key == label
  case result of
    Just out | Just (t,o,_) <- abstractProduct out, length formals == arity
             , [ty] <- actual TypeSlot t, [owner] <- actual OwnerSlot o, length clause == 2 -> do
      link <- linkAt name scope m
      pure (link,sig,out,ty,owner)
    _ -> at name "expected type and owner arguments"

scopeReader :: Scope w -> Parameters w -> Result (Head w) -> Int -> Name -> Clause
            -> Either String (C.Link, Result (Head w))
scopeReader scope locals enclosing arity name clause = do
  (link,sig,out,ty,owner@(Written _ role)) <- scopedContract scope locals arity name clause
  h <- lookupName scope ty
  unless (isJust (L.layout scope h)) (at ty "expected a product argument")
  unless (all (== C.HereReader) (passing sig)) (at name "unsupported scoped supplier")
  case out of
    AbstractResult _ _ WritableTarget | destinationRole enclosing == Just role ->
      pure (link, PlacedRecord h WritableTarget role)
    AbstractResult _ _ ReadonlyTarget | any (inRole role) (Map.elems locals) ->
      pure (link, ReadView h (Role role))
    _ -> at owner "unsupported owner argument"
  where
    inRole key (Loan ProductLoan{} (Role role) _) = key == role
    inRole _ _ = False

-- The abstract callee can relay a target or return absence in O. It
-- borrows O's backing only to represent absence. Construction in the
-- producer still uses the supplier's own inputs or result destination.
receiveScopes :: Scope w -> Parameters w -> Result (Head w) -> Receipt -> Name -> Clause -> [Expr]
              -> (Result (Head w) -> [Statement] -> Either String C.Value) -> Full w
              -> Either String (Parameters w, C.Statement)
receiveScopes scope locals output receipt name clause args check full = do
  let i = Map.size locals
      receive dest@(Written _ key) local link values = do
        unless (Map.notMember key locals) (at dest "unsupported shadowing")
        pure (Map.insert key local locals, C.Let i (C.Called (C.Invoke (C.Direct link (Right [link])) C.MayFail values)))
      prepare result HereReader{} (InlineBody [] (Written _ (FullBody body))) = check result body
      prepare _ (HereInputs answer ps) (InlineBody names (Written _ (FullBody body)))
        | length ps == length names = do
          inner <- foldM (bindInput locals (const (at name "unsupported nested loan"))) locals (zip ps names)
          case answer of
            ReturnsLoan{} -> at name "unsupported nested result role"
            _ -> full inner (zip (map (mode . kindOf) ps) [i..]) (callbackOutput answer Lexical) body
      prepare _ _ _ = at name "expected a full supplier"
  case receipt of
    FixedLoan dest -> do
      (link,result) <- scopeReader scope locals output (length args) name clause
      case result of
        PlacedRecord h access role -> do
          values <- traverse (prepare result (HereReader access)) args
          receive dest (Loan (ProductLoan h access CanAllocate) (Role role) (C.Local i)) link
            [(C.HereReader,v) | v <- values]
        _ -> at name "unsupported scoped receipt"
    Cursor (RefBinding dest Nothing ty (Written _ role)) -> do
      (link,sig@(Signature _ ps _),out,actual,owner@(Written _ given)) <- scopedContract scope locals (length args) name clause
      h <- lookupName scope actual
      case out of
        AbstractNullable _ _ WritableTarget | lookupName scope ty == Right h, role == given -> do
          let placed = destinationRole output == Just role
              result = if placed then PlacedRecord h WritableTarget role else WritableView h (Role role)
              grant = if placed then CanAllocate else authorityIn locals (Role role)
          storage <- if placed then pure C.Destination else borrowedBacking locals owner
          values <- sequence (zipWith (prepare result . kindOf) ps args)
          receive dest (Loan (ProductPointer h WritableTarget grant) (Role role) (C.Slot i)) link
            ((C.BackingRef,storage):zip (passing sig) values)
        _ -> at name "unsupported scoped pointer"
    _ -> at name "unsupported scoped receipt"

forwardScopes :: Scope w -> Parameters w -> Result (Head w) -> Name -> Written [Expr] -> Clause
              -> Either String C.Statement
forwardScopes scope locals output name inputs@(Written _ args) clause = do
  (link,sig@(Signature _ ps _),out,Written _ ty,Written _ role) <- scopedContract scope locals (length args) name clause
  case out of
    AbstractNullable _ _ access | output == AbstractNullable ty role access -> do
      actual <- traverse (argument scope locals) args
      values <- maybe (at inputs "unsupported forwarded inputs") pure (matchInputs ps actual)
      prepared <- operands scope name sig values
      pure (C.ReturnLoan (C.Called (C.Invoke (C.Direct link (Right [link])) C.MayFail ((C.BackingRef,C.Destination):prepared))))
    _ -> at name "unsupported forwarded result"

viewOf :: Scope w -> Head w -> [Owner (Head w)] -> Maybe (View (Head w))
viewOf scope h owners = do
  [ViewFields binders fields] <- pure [part | part@ViewFields{} <- contributions scope h]
  unless (length binders == length owners) Nothing
  let component (label, access, role, target) =
        Component label access target <$> lookup role (zip binders owners)
  View h <$> traverse component fields

componentAt :: ByteString -> [Component h] -> Maybe (Int, Component h)
componentAt label fields =
  lookup label [(key,(i,f)) | (i,f@(Component key _ _ _)) <- zip [0..] fields]

-- A view describes target access. Permission to allocate comes from
-- the caller, independently of the slots in the view.
componentKind :: Scope w -> Authority -> Name -> Component (Head w)
              -> Either String (Kind (Head w))
componentKind scope grant name (Component _ access target _)
  | Just array <- arrayKey scope target, access == ReadonlyTarget =
      pure (ArrayLoan array ReadonlyTarget grant)
  | Just _ <- L.layout scope target = pure (ProductLoan target access grant)
  | otherwise = at name "unsupported view target"

project :: Scope w -> Parameters w -> Name -> Component (Head w) -> C.Value -> Either String (Loan w)
project scope locals name slot@(Component _ _ _ owner) value = do
  let grant = authorityIn locals owner
  kind <- componentKind scope grant name slot
  pure (projected kind owner value)

-- Record fields and alternative fields select the same kind of link.
requiredLoan :: Scope w -> Parameters w -> Owner (Head w) -> Access -> Head w -> C.Value -> Loan w
requiredLoan scope locals owner access h =
  let kind = case arrayKey scope h of
        Just array | access == ReadonlyTarget -> ArrayLoan array ReadonlyTarget (authorityIn locals owner)
        _ -> ProductLoan h access (authorityIn locals owner)
  in projected kind owner

projected :: Kind (Head w) -> Owner (Head w) -> C.Value -> Loan w
projected kind owner value =
  let target = case kind of
        ArrayLoan array _ _ -> C.AsArray (elements array) value
        _ -> value
  in Loan kind owner target

returnView :: Scope w -> Parameters w -> Result (Head w) -> Written [(Expr,Name)]
           -> Either String C.Statement
returnView scope locals (NamedWords labels) result@(Written _ entries) = do
  let prepare (expr, name@(Written _ label)) = do
        i <- maybe (at name "unknown result field") pure (lookup label (zip labels [0..]))
        (i,) <$> scalarInput scope locals WordValue expr
  writes <- traverse prepare entries
  unless (Map.keys (Map.fromList writes) == [0..length labels-1] && length entries == length labels)
    (at result "expected each named word once")
  pure (C.ReturnFields C.Numbers writes)
returnView scope locals (Delivered (View _ slots)) result@(Written _ entries) = do
  let prepare (expr, name@(Written _ label)) = case componentAt label slots of
        Nothing -> at name "unknown view field"
        Just (i,slot@(Component _ _ _ owner)) -> do
          actual@(Loan _ source value) <- loan scope locals expr
          expected <- componentKind scope BorrowOnly name slot
          unless (owner == source && applicable [actual] [Formal label expected label])
            (at name "incompatible view loan")
          pure (i,value)
  writes <- traverse prepare entries
  unless (length entries == length slots && Set.size (Set.fromList (map fst writes)) == length slots)
    (at result "expected each view field once")
  pure (C.ReturnFields C.Loans writes)
returnView _ _ _ result = at result "expected a lexical record result"

-- One completed pack supplies independent word slots. Even a reordered
-- receipt reads the same call result, with no second invocation.
receiveWords :: Scope w -> Parameters w -> Written [Name] -> Name -> Written [Expr]
             -> Either String (Parameters w, C.Statement)
receiveWords scope locals receipt@(Written _ names) callee inputs = do
  (inv,result) <- invocation scope locals callee inputs
  labels <- case result of
    NamedWords fields -> pure fields
    _ -> at receipt "expected a named word result"
  let n = Map.size locals
      receive env name@(Written _ key) = do
        i <- maybe (at name "unknown result field") pure (lookup key (zip labels [0..]))
        unless (Map.notMember key env) (at name "unsupported shadowing")
        pure (Map.insert key (scalar WordValue (C.SlotAt (C.Local n) i)) env)
  unless (length names == length labels && not (null names)) (at receipt "expected all result fields")
  env <- foldM receive locals names
  pure (env,C.ScalarLocal n (C.FixedWords (length labels)) (C.Called inv))

receiveView :: Scope w -> Parameters w -> Name -> Name -> Written [Expr]
            -> Either String (Parameters w, C.Statement)
receiveView scope locals dest@(Written _ key) name inputs = do
  unless (Map.notMember key locals) (at dest "unsupported shadowing")
  (inv, result) <- invocation scope locals name inputs
  case result of
    Delivered view@(View _ fields) ->
      let n = Map.size locals
          grants = [o | Component _ _ _ o <- fields, authorityIn locals o == CanAllocate]
          local = Loan (LexicalView WritableTarget view grants) Lexical (C.Local n)
      in pure (Map.insert key local locals, C.HoldView n inv)
    _ -> at name "expected a lexical record"

-- Keep the chosen target and its permissions. A field receipt uses
-- the same projection as an argument, with no method lookup of its own.
receiveLoan :: Scope w -> Parameters w -> Result (Head w) -> Name -> Expr
            -> Either String (Parameters w, C.Statement)
receiveLoan scope locals output dest@(Written _ key) rhs = do
  unless (Map.notMember key locals) (at dest "unsupported shadowing")
  let slot = Map.size locals
      bind kind owner value =
        pure (Map.insert key (Loan kind owner (C.Slot slot)) locals, C.Let slot value)
  case rhs of
    Call name@(Written _ spelling) (Written _ [])
      | Just (Loan HereReader{} _ _) <- Map.lookup spelling locals -> do
          (owner,value) <- readHere locals output name
          bind AbstractLoan owner value
    _ -> do
      Loan kind owner value <- operand scope locals rhs
      case kind of
        ArrayLoan{} -> do
          source <- retainedOwner dest owner
          bind kind source value
        ProductLoan{} -> do
          source <- retainedOwner dest owner
          bind kind source value
        _ -> at dest "unsupported reference receipt"

readHere :: Parameters w -> Result (Head w) -> Name -> Either String (Owner (Head w), C.Value)
readHere locals output name@(Written _ key) = case (output, Map.lookup key locals) of
  (AbstractResult _ role access, Just (Loan (HereReader mode') owner value)) | owner == Role role && access == mode' ->
    pure (owner, C.ReadHere value [])
  _ -> at name "unsupported here result"

-- A symbol role witnesses equality within the current input list.
-- Its declaration cannot identify the installation that supplied a
-- retained target. A nested invocation may see a different owner.
retainedOwner :: Written a -> Owner h -> Either String (Owner h)
retainedOwner site SymbolRole{} = at site "unsupported retained symbol owner"
retainedOwner _ owner = pure owner

productOwner :: Written a -> [Formal (Head w)] -> [Loan w] -> ByteString -> Either String (Owner (Head w))
productOwner inputs formals actual role =
  case [source | (Formal _ ty key, Loan _ source _) <- zip formals actual, ownerDescriptor ty, key == role] of
    source:_ -> retainedOwner inputs source
    [] -> at inputs "missing product owner"

resolveCall :: Scope w -> Name -> Written [Expr] -> Maybe (Placement w)
            -> [Loan w] -> (Method w, Signature (Head w)) -> Either String (C.Invocation, Result (Head w))
resolveCall scope name inputs placement actual (m, sig@(Signature _ formals (Just output))) = do
  let placedIn role owner label@(Written _ written) = do
        unless (role == written) (at label "unsupported owner label")
        let matches (r, source) = r /= role || source == owner
        unless (all matches (correspondences formals actual)) (at label "conflicting input owner")
      borrowed role = do
        origin <- productOwner inputs formals actual role
        case placement of
          Just (Placement owner label _) -> placedIn role owner label
          Nothing -> pure ()
        pure origin
  resolved <- case (output, placement) of
    (PlacedPointer _ _ role, Just (Placement owner label _)) -> output <$ placedIn role owner label
    (PlacedRecord _ _ role, Just (Placement owner label _)) -> output <$ placedIn role owner label
    -- A writable result may simply return an input under const owner.
    -- Allocation is checked at construction in the producer's scope.
    (WritableView key (Role role), _) -> WritableView key <$> borrowed role
    (Existing key access (Role role), Nothing) -> Existing key access <$> productOwner inputs formals actual role
    (BorrowedArray a (Role role), _) -> BorrowedArray a <$> borrowed role
    (ReadView key (Role role), _) -> ReadView key <$> borrowed role
    (Reference _ role, Just (Placement owner label _)) -> output <$ placedIn role owner label
    (Nullable _ role, Just (Placement owner label _)) -> output <$ placedIn role owner label
    (Delivered (View h slots), Nothing) -> do
      let actualSlot (Component label access target (Role role))
            | Just owner <- lookup role (correspondences formals actual) =
                Component label access target <$> retainedOwner inputs owner
          actualSlot _ = at inputs "missing view owner"
      Delivered . View h <$> traverse actualSlot slots
    (NamedWords{}, Nothing) -> pure output
    (Copied _, Nothing) -> pure output
    (Scalar _, Nothing) -> pure output
    (Owned _, Nothing) -> pure output
    _ -> at inputs "unsupported result placement"
  link <- linkAt name scope m
  prepared <- operands scope name sig actual
  throws <- methodThrows scope m
  let supplied = case (destinationRole output,placement) of
        (Just _,Just (Placement _ _ backing')) -> (C.BackingRef,backing') : prepared
        _ -> prepared
  pure (C.Invoke (C.Direct link (familyLinks scope m)) (if throws then C.MayFail else C.NoCheckedFailure) supplied, resolved)
resolveCall _ name _ _ _ (_, Signature _ _ Nothing) = at name "unsupported selected result"

-- Selection can request only candidate contracts. Body links and result
-- consumption are downstream of the input comparison.
select :: Maybe (Placement w) -> (Method w -> Either String (Signature (Head w))) -> Written a
       -> [Method w] -> [Argument w]
       -> Either String (Maybe (Method w, Signature (Head w), [Loan w]))
select placement headerOf inputs methods actual
  | any bare actual, length methods /= 1 = at inputs "unsupported overloaded null input"
  | otherwise = selectWith headerOf inputs methods match
  where
    bare BareNull{} = True
    bare _ = False
    match formals
      | not (any bare actual) = matchInputs formals actual
      | length formals == length actual = matchInputs formals (zipWith (supply formals) formals actual)
      | otherwise = Nothing
    -- A bare null takes its target and access from the formal. Reuse
    -- only a stable descriptor for the same role, so no later argument
    -- expression runs early or twice. Absence grants no authority.
    supply formals (Formal _ (ProductPointer h access _) role) arg@BareNull{}
      | Just (Placement owner (Written _ label) storage) <- placement, label == role =
          Typed (Loan (ProductPointer h access BorrowOnly) owner (C.Empty (Just storage)))
      | otherwise = case [(owner,v) | (Formal _ _ other, Typed (Loan kind owner v@C.Parameter{})) <- zip formals actual
                      , role == other, ownerDescriptor kind] of
        (owner,v):_ -> Typed (Loan (ProductPointer h access BorrowOnly) owner
                                   (C.Empty (Just (C.BackingOf v))))
        [] -> arg
    supply _ _ arg = arg

selectWith :: (Method w -> Either String (Signature (Head w))) -> Written a
           -> [Method w] -> ([Formal (Head w)] -> Maybe b)
           -> Either String (Maybe (Method w, Signature (Head w), b))
selectWith headerOf inputs methods match = do
  candidates <- traverse prepare methods
  let fit (method, sig@(Signature _ formals _)) = (method, sig,) <$> match formals
      fits = mapMaybe fit candidates
      best (_, sig, _) = not (any (\(_, other, _) -> stronger other sig) fits)
  case filter best fits of
    [method] -> pure (Just method)
    [] -> pure Nothing
    _ -> at inputs "unresolved overload"
  where
    prepare method = case headerOf method of
      Left err -> at inputs ("unsupported invocation: " ++ err)
      Right sig -> pure (method, sig)

construct :: Scope w -> Parameters w -> Name -> Name -> Written [Expr] -> Either String (Parameters w, C.Statement)
construct scope locals label@(Written _ key) ty@(Written _ spelling) inputs@(Written _ args) = do
  unless (Map.notMember key locals) (at label "unsupported shadowing")
  let slot = Map.size locals
      bind kind' action = Right (Map.insert key (Loan kind' Lexical (C.Local slot)) locals, action)
  case args of
    [] -> do
      target <- lookupName scope ty
      -- Builtin storage supplies only the default initializer. An admitted
      -- constructor is a separate demand, even for a zero-input call.
      let parts = contributions scope target
          supported BuilderStorage = True
          supported Parent{} = True
          supported Member{} = True
          supported _ = False
      unless (isBuilder scope target && all supported parts) (at ty "unsupported default construction")
      bind (Writable target) (C.Builder slot)
    [arg] | spelling == "String" && builtinType scope ty -> do
      Loan source _ value <- loan scope locals arg
      case source of
        Writable _ -> bind Plain (C.Snapshot slot value)
        Readonly _ -> bind Plain (C.Snapshot slot value)
        _ -> at inputs "expected a builder"
    _ -> at inputs "unsupported construction"

appendPiece :: Scope w -> Parameters w -> Written [Expr] -> Either String C.Statement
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

textInput :: Scope w -> Parameters w -> Expr -> Either String C.Value
textInput scope locals arg = do
  Loan ty _ value <- loan scope locals arg
  unless (ty == Plain || ty == NulFree) (Left "expected immutable text")
  pure value

literalBytes :: Slice -> Either String ByteString
literalBytes literal@(Written _ raw)
  | "\"\"\"" `B.isPrefixOf` raw = at literal "unsupported triple-quoted text"
  | otherwise = B.pack <$> decode (B.unpack (B.init (B.tail raw)))
  where
    decode [] = pure []
    decode (92:117:123:more) =
      case break (== 125) more of
        (digits, _:rest)
          | [(n,"")] <- readHex (Char8.unpack (B.pack digits)) :: [(Integer, String)]
          , n <= 0x10ffff, n < 0xd800 || n > 0xdfff ->
              let encoded = encodeUtf8 (T.singleton (toEnum (fromInteger n)))
              in (B.unpack encoded ++) <$> decode rest
        _ -> at literal "invalid Unicode scalar escape"
    decode (92:b:rest) = case lookup b [(48,0),(110,10),(114,13),(116,9),(34,34),(92,92)] of
      Just byte -> (byte:) <$> decode rest
      Nothing -> at literal "unsupported text escape"
    decode (b:rest) = (b:) <$> decode rest

loan :: Scope w -> Parameters w -> Expr -> Either String (Loan w)
loan scope locals (Index (Local name@(Written _ key)) site@(Written _ args)) | Map.notMember key locals = do
  target <- unshadowed scope locals name
  case (target, args) of
    (Builtin Arguments, [Numeral n Nothing]) -> Loan NulFree Launch . C.Argument <$> bounded n
    _ -> at site "unsupported indexed input"
loan scope locals (Index receiver site@(Written _ [idx])) = do
  Loan container owner base <- loan scope locals receiver
  array@(ArrayType _ axis item) <- maybe (at site "expected an array") pure (arrayShape container)
  Loan domain _ index <- contextual (axisKind axis) =<< argument scope locals idx
  unless (domain == axisKind axis) (at site "wrong index type")
  case (item,container) of
    (Records h,ArrayLoan _ access grant) -> do
      L.Layout size _ _ <- maybe (at site "unsupported array element") pure (L.layout scope h)
      pure (Loan (ProductLoan h access grant) owner (C.RowAt base index size))
    _ -> do
      kind <- scalarElement site array
      pure (scalar kind (C.ElementAt base index))
loan _ _ (Index _ site) = at site "expected a single index"
loan _ _ (Literal literal) = do
  bytes <- literalBytes literal
  let ty = if B.elem 0 bytes then Plain else NulFree
  pure (Loan ty Image (C.Image bytes))
loan scope _ (Installed cap member field@(Written _ label)) =
  case viewSymbol scope cap member of
    Just (slot, View _ fields, roles)
      | Just (i,component@(Component _ _ _ owner)) <- componentAt label fields
      , Just grant <- lookup owner roles -> do
          kind <- componentKind scope grant field component
          pure (projected kind owner (C.SlotAt (C.ActiveView slot) i))
    Just _ -> at field "unsupported installed view field"
    Nothing -> do
      (base, pos) <- installedField scope cap member field
      pure (scalar Boolean (C.Read C.Logical pos base))
loan scope _ (Supply name) = do
  (h,slot) <- symbolAt scope name
  case contributions scope h of
    [SymbolBits target]
      | Just (cell,_) <- bitsCell target ->
          pure (scalar (storedScalar target cell) (C.Read cell (C.Measure 0 0) (C.Installed slot)))
      | otherwise -> do
          (fields,value) <- copyWords scope name target (C.Installed slot)
          pure (scalar (WordProduct target fields) value)
    [SymbolRef target] -> pure (Loan (ProductLoan target WritableTarget BorrowOnly) (Installation h) (C.Borrowed slot))
    _ -> do
      (sym, _, target) <- handleSlot scope name
      pure (Loan (HandleLoan target) (Installation sym) (C.Current slot))
loan _ locals (Local name@(Written _ key)) =
  maybe (at name "expected a text parameter") Right (Map.lookup key locals)
loan _ _ (Numeral n Nothing) = literalValue SignedValue n
loan _ _ (Numeral n _) = at n "unsupported invocation input"
loan scope locals (Field source name@(Written site label)) = do
  receiver@(Loan kind owner value) <- fieldReceiver scope locals source
  let property = "@" <> label
      accessor methods = do
        (inv,result') <- apply scope locals (Written site property) (Written site []) [receiver] methods Nothing
        case result' of
          Copied ty -> pure (scalar ty (C.Called inv))
          _ -> at name "expected a scalar accessor result"
  case kind of
    _ | label == "size", Just (ArrayType _ axis _) <- arrayShape kind ->
          pure (scalar (axisKind axis) (C.Count value))
    WordProduct _ fields
      | Just (i,target) <- Map.lookup label (numbered fields) ->
          pure (scalar (storedScalar target C.WordCell) (C.SlotAt value i))
    LexicalView path (View _ fields) _
      | Just (i,Component key access h fieldOwner) <- componentAt label fields ->
          let derived = if path == ReadonlyTarget then ReadonlyTarget else access
          in project scope locals name (Component key derived h fieldOwner) (C.SlotAt value i)
    Region schema | Just roots <- rootFields scope schema
                  , Just (i,target) <- Map.lookup label (numbered roots) ->
      pure (Loan (ProductLoan target WritableTarget CanAllocate) owner (C.Root value i))
    _ | Just (ArrayType target _ _) <- arrayShape kind ->
          accessor (familyMethods scope target (Just property))
    ProductLoan target _ _
      | methods@(_:_) <- familyMethods scope target (Just property) -> do
          _ <- layoutOf scope target name
          accessor methods
    ProductLoan target access authority -> do
      L.Layout _ _ members <- layoutOf scope target name
      L.Field _ slot storage pos <- fieldAt members name
      case storage of
        L.Embedded{} | Inline h <- slot ->
          case value of
            C.Installed{} -> do
              (fields,saved) <- copyWords scope name h (C.Part value pos)
              pure (scalar (WordProduct h fields) saved)
            _ -> pure (Loan (ProductLoan h access authority) owner (C.Part value pos))
        L.Embedded{} -> at name "expected an inline product"
        L.Direct cell -> do
          let readValue = C.Read cell pos value
          case slot of
            Inline h -> pure (scalar (storedScalar h cell) readValue)
            PointerSlot targetMode h -> pure (Loan (ProductPointer h targetMode authority) owner readValue)
            RefSlot _ targetMode h -> pure (requiredLoan scope locals owner targetMode h readValue)
    _ -> at name "unsupported field access"
-- A nested producer uses the caller's grant at this argument or field.
loan scope locals (PlacedInput receiver name args owner@(Written _ key) label) = do
  let here = key == "here" && Map.notMember key locals
  storage <- if here then pure C.LexicalBacking else allocationBacking locals owner
  nestedCall scope locals (if here then Lexical else Role key) storage receiver name args label
loan _ _ (InlineBody _ body) = at body "unsupported inline body"
loan _ _ (Absent name _) = at name "expected a nullable field"
loan _ _ (Fieldless ty) = at ty "expected a sum result"
loan scope locals (Make ty (Just name@(Written _ key)) fields) = do
  let owner = Role key
  storage <- allocationBacking locals name
  (h,value) <- makeProduct scope locals owner (Just storage) ty fields
  pure (Loan (ProductLoan h WritableTarget CanAllocate) owner value)
loan _ _ (Make ty _ _) = at ty "expected a nested record"
loan _ _ (Annotate _ ty) = at ty "unsupported annotation"
loan _ _ (Chain _ op _ _) = at op "unsupported binary input"
loan _ _ (Binary _ op _) = at op "unsupported binary input"
loan _ _ Choose{} = Left "unsupported conditional loan"
loan _ _ (Branch site _) = at site "unsupported presence loan"
loan _ _ Flag{} = Left "unsupported Boolean loan"
loan _ _ Negate{} = Left "unsupported prefix loan"
loan scope locals method@Dotted{} = operand scope locals method
loan scope locals call@Call{} = operand scope locals call
loan scope locals call@Dispatch{} = operand scope locals call

-- A field of an installed bits value is accessible in place. Do not
-- offer that transient place as a regional argument or retained loan.
fieldReceiver :: Scope w -> Parameters w -> Expr -> Either String (Loan w)
fieldReceiver scope locals source@(Supply name) = do
  (h,slot) <- symbolAt scope name
  case contributions scope h of
    [SymbolBits target] -> pure (Loan (ProductLoan target WritableTarget BorrowOnly)
                                    (Installation h) (C.Installed slot))
    _ -> loan scope locals source
fieldReceiver scope locals source = loan scope locals source

bounded :: forall a. (Bounded a, Integral a) => Written Integer -> Either String a
bounded literal@(Written _ n)
  | n >= toInteger (minBound :: a), n <= toInteger (maxBound :: a) = Right (fromInteger n)
  | otherwise = at literal "literal out of range"

-- Only a result in the declared destination can leave this invocation.
-- A required loan can supply a nullable result, never the reverse.
forwardPlaced :: Scope w -> Parameters w -> Result (Head w) -> Name -> Written [Expr]
              -> Name -> Maybe Name -> Either String C.Statement
forwardPlaced scope locals output name args owner@(Written site role) written = do
  label <- case written of
    Just key -> pure key
    Nothing -> do
      methods <- family scope locals name
      case methods of
        [m] | Right (Signature (OwnerSlot key:_) _ _) <- methodHeader scope m -> pure (Written site key)
        _ -> at owner "unsupported positional owner argument"
  storage <- backing locals output owner
  Loan kind _ call <- nestedCall scope locals (Role role) storage Nothing name args label
  let accepts h access r = role == r && suppliesPointer h access kind
      required h access r = case kind of
        ProductLoan{} -> accepts h access r
        _ -> False
      ok = case output of
        Reference array r -> role == r && arrayShape kind == Just array
        PlacedRecord h access r -> required h access r
        ReadView h (Role r) -> required h ReadonlyTarget r
        WritableView h (Role r) -> required h WritableTarget r
        PlacedPointer h access r -> accepts h access r
        Existing h access (Role r) -> accepts h access r
        _ -> False
  unless ok (at owner "wrong forwarded product, access or destination")
  pure (C.ReturnLoan call)

nestedCall :: Scope w -> Parameters w -> Owner (Head w) -> C.Value -> Maybe Name
           -> Name -> Written [Expr] -> Name -> Either String (Loan w)
nestedCall scope locals role storage receiver name args label = do
  let placement = Just (Placement role label storage)
  (inv,result) <- case receiver of
    Nothing -> freeCall scope locals name args placement
    Just subject -> memberCall scope locals subject name args placement
  kind <- case result of
    PlacedPointer h access _ -> pure (ProductPointer h access CanAllocate)
    _ -> placedKind name result
  pure (Loan kind role (C.Called inv))

placedKind :: Name -> Result h -> Either String (Kind h)
placedKind _ (Reference array _) = pure (ArrayLoan array ReadonlyTarget CanAllocate)
placedKind _ (PlacedRecord h access _) = pure (ProductLoan h access CanAllocate)
placedKind _ (WritableView h _) = pure (ProductLoan h WritableTarget CanAllocate)
placedKind _ (ReadView h _) = pure (ProductLoan h ReadonlyTarget CanAllocate)
placedKind name _ = at name "unsupported placed result"

place :: Scope w -> Parameters w -> Result (Head w) -> Name -> Name -> Written [Expr] -> Name -> Name
      -> Either String (Parameters w, C.Statement)
place scope locals result' dest@(Written _ key) callee inputs owner label = do
  unless (Map.notMember key locals) (at dest "unsupported shadowing")
  (target, storage) <- destination locals result' owner
  (call, output) <- freeCall scope locals callee inputs
    (Just (Placement target label (maybe C.LexicalBacking id storage)))
  kind <- placedKind callee output
  let slot = Map.size locals
      value = Loan kind target (C.Local slot)
  pure (Map.insert key value locals, C.Let slot (C.Called call))

allocate :: Scope w -> Parameters w -> Result (Head w) -> Name -> Name -> Written [Expr] -> Name
         -> Either String (Parameters w, C.Statement)
allocate scope locals output dest@(Written _ key) ty inputs@(Written _ args) owner@(Written _ role) =
  case args of
    [size, fill] -> do
      array@(ArrayType _ axis _) <- maybe (at ty "wrong array type") pure (arrayType scope ty)
      -- An array producer must still use its declared shape and result
      -- placement. A local array uses the enclosing owner grant.
      let result expected binder access = do
            unless (expected == array) (at ty "wrong array type")
            unless (role == binder) (at owner "wrong allocation owner")
            pure access
      let writable a = ArrayLoan a WritableTarget CanAllocate
      access <- case output of
        Reference expected binder -> result expected binder Fresh
        Nullable expected binder -> result expected binder writable
        _ -> pure writable
      storage <- backing locals output owner
      unless (Map.notMember key locals && not (any fresh locals)) (at dest "unsupported second storage")
      Loan kind _ source <- operand scope locals size
      unless (kind == axisKind axis) (at inputs "wrong array count")
      let slot = Map.size locals
          value = Loan (access array) (Role role) (C.Local slot)
      initial <- case (array,fill) of
        (ArrayType _ _ (Records h), Make label Nothing fields) | lookupName scope label == Right h -> do
          L.Layout extent _ members <- layoutOf scope h label
          onceEach label (length members) fields
          let prepare field = do
                write <- writeField scope locals (Role role) (Just storage) members True field
                case write of
                  C.Write C.WordCell pos v -> pure (C.U64,pos,v)
                  C.Write C.Octet pos v -> pure (C.U8,pos,v)
                  _ -> at label "unsupported array fill field"
          C.FillRows extent <$> traverse prepare fields
        _ -> do
          expected <- scalarElement inputs array
          Loan actual _ v <- contextual expected =<< argument scope locals fill
          unless (actual == expected) (at inputs "wrong array element")
          pure $ case expected of
            EnumValue{} -> C.FillOctets v
            ByteValue -> C.FillOctets v
            _ -> C.FillWords v
      pure (Map.insert key value locals, C.Allocate slot storage source initial)
    _ -> at inputs "unsupported array allocation"
  where
    fresh (Loan Fresh{} _ _) = True
    fresh _ = False

axisKind :: Head w -> Kind (Head w)
axisKind (Builtin UInt64) = WordValue
axisKind key = IndexValue key

arrayShape :: Kind h -> Maybe (ArrayType h)
arrayShape (Fresh a) = Just a
arrayShape (ArrayLoan a _ _) = Just a
arrayShape _ = Nothing

-- The same nominal description governs value parameters, returns and
-- construction. Each position still carries its own numeric brand.
-- A value receipt snapshots the same fields as a by-value operand.
copyWords :: Scope w -> Name -> Head w -> C.Value -> Either String ([(ByteString,Head w)], C.Value)
copyWords scope site h source = do
  L.Layout _ _ slots <- layoutOf scope h site
  fields <- maybe (at site "unsupported bits copy") pure (wordMembers slots)
  pure (fields,C.CopyWords [pos | L.Field _ _ _ pos <- slots] source)

wordFields :: Scope w -> Name -> Head w -> Maybe [(ByteString, Head w)]
wordFields scope ty h = do
  L.Layout _ _ fields@(_:_) <- either (const Nothing) Just (layoutOf scope h ty)
  wordMembers fields

wordMembers :: [L.Field w] -> Maybe [(ByteString, Head w)]
wordMembers = traverse member
  where
    member (L.Field label (Inline target) (L.Direct C.WordCell) _) = Just (label,target)
    member _ = Nothing

scalarType :: Scope w -> Name -> Either String (Kind (Head w))
scalarType scope name@(Written _ key)
  | key == "Rune" && builtinType scope name = Right RuneValue
  | key == "bool" && builtinType scope name = Right Boolean
  | key == "UInt64" && builtinType scope name = Right WordValue
  | key == "Int32" && builtinType scope name = Right Int32Value
  | key == "Int64" && builtinType scope name = Right SignedValue
  | otherwise = do
      h <- lookupName scope name
      if WordBrand `elem` (contributions scope h) then pure (IndexValue h)
      else case enumLabels scope h of
        Just _ -> pure (EnumValue h)
        Nothing -> at name "unsupported scalar type"

enumLabels :: Scope w -> Head w -> Maybe [ByteString]
enumLabels scope key = case [labels | ByteEnum labels <- contributions scope key] of
  [labels] -> Just labels
  _ -> Nothing

-- A span can flow through a branch or replace a copied local. That
-- does not select an equality operation for the product.
localValue :: Kind (Head w) -> Bool
localValue WordProduct{} = True
localValue kind = copyable kind

copyable :: Kind (Head w) -> Bool
copyable Int32Value = True
copyable RuneValue = True
copyable Boolean = True
copyable EnumValue{} = True
copyable kind = numeric kind

numeric :: Kind (Head w) -> Bool
numeric SignedValue = True
numeric WordValue = True
numeric IndexValue{} = True
numeric ByteValue = True
numeric _ = False

operatorHead :: Scope w -> Parameters w -> Name -> Either String (Head w)
operatorHead scope locals (Written site spelling) =
  let label = if spelling == "!=" then "==" else spelling
  in unshadowed scope locals (Written site ("(" <> label <> ")"))

-- Climb the admitted left-associative ranks before inspecting operands.
-- Enter the right side only for a strictly tighter following family.
groupOperators :: Scope w -> Parameters w -> Expr -> [(Name, Expr)] -> Either String Expr
groupOperators scope locals first rest = do
  ranked <- traverse resolve rest
  pure (fst (climb 0 first ranked))
  where
    resolve (op@(Written _ spelling), rhs)
      | spelling == "is" || spelling == "is not" = pure (1200, op, rhs)
    resolve (op, rhs) = do
      head' <- operatorHead scope locals op
      rank <- maybe (at op "unsupported infix family") Right (infixRank head')
      pure (rank, op, rhs)
    climb minimumRank lhs ((rank, op, rhs):more)
      | rank >= minimumRank =
          let (right, pending) = climb (rank + 1) rhs more
          in climb minimumRank (Binary lhs op right) pending
    climb _ lhs pending = (lhs, pending)

-- Keep the mathematical value until the selected formal or another
-- established context supplies a representation. A bare integer cannot
-- independently name a brand.
data Argument w = Typed (Loan w) | Bare (Written Integer) | AbsentIn Name (Owner (Head w)) C.Value | BareNull Name

argument :: Scope w -> Parameters w -> Expr -> Either String (Argument w)
argument _ _ (Numeral n Nothing) = Right (Bare n)
-- The written role supplies only a backing. Each candidate supplies
-- its own target and access before checking role correspondence.
argument _ _ (Absent name (Just (Written _ "here"))) = at name "unsupported lexical null input"
argument _ _ (Absent site Nothing) = pure (BareNull site)
argument _ locals (Absent _ (Just role@(Written _ key))) =
  case Map.lookup key locals of
    Just (Loan Region{} owner v) -> pure (AbsentIn role owner (C.Empty (Just (C.RegionBacking v))))
    _ -> AbsentIn role (Role key) <$> absentProduct locals role
-- The only supported function input is func(Rune) -> bool. Match
-- the family on the input first. The result cannot break a tie.
argument scope locals (Local name@(Written _ label))
  | Map.notMember label locals, Right h <- lookupName scope name, isFamily h = do
      methods <- family scope locals name
      let checked m = either (at name) (pure . (m,)) (methodHeader scope m)
      rows <- traverse checked methods
      case [(m,out) | (m,Signature _ [ByValue _ RuneValue] out) <- rows] of
        [(m,Just (Copied Boolean))] -> do
          link <- either (at name) pure (functionLink scope m)
          pure (Typed (scalar RunePredicate (C.PredicateOf link)))
        _ -> at name "expected a unique Rune predicate"
argument scope locals expr = Typed <$> operand scope locals expr

contextual :: Kind (Head w) -> Argument w -> Either String (Loan w)
contextual _ (Typed value) = Right value
contextual _ (BareNull site) = at site "unsupported null without a known owner"
contextual kind@ProductPointer{} (AbsentIn _ owner value) = pure (Loan kind owner value)
contextual _ (AbsentIn role _ _) = at role "expected a nullable record input"
contextual IndexValue{} (Bare n) = at n "expected a written numeric brand"
contextual kind (Bare n) = literalValue kind n

literalValue :: Kind (Head w) -> Written Integer -> Either String (Loan w)
literalValue kind n = scalar kind <$> case kind of
  Int32Value -> C.Number C.I32 . fromIntegral <$> (bounded n :: Either String Int32)
  SignedValue -> C.Number C.I64 . fromIntegral <$> (bounded n :: Either String Int64)
  ByteValue -> C.Number C.U8 . fromIntegral <$> (bounded n :: Either String Word8)
  WordValue -> C.Number C.U64 <$> bounded n
  IndexValue{} -> C.Number C.U64 <$> bounded n
  _ -> at n "expected an integer type"

type Operand w = Scope w -> Parameters w -> Expr -> Either String (Loan w)

operand :: Operand w
operand scope locals expr = case expr of
  Dispatch replay name inputs -> do
    (inv,result') <- invocation scope locals name inputs
    selected <- dispatch scope name replay inv
    called inputs selected result'
  Make ty Nothing entries -> do
    h <- lookupName scope ty
    fields <- maybe (at ty "unsupported copied product") pure (wordFields scope ty h)
    writes <- copiedFields scope locals ty fields entries
    pure (scalar (WordProduct h fields) (C.WordFields writes))
  Branch site arms -> do
    let answer env branch = do
          Loan kind _ value <- operand scope env branch
          result <- case kind of
            EnumValue{} -> pure kind
            IndexValue{} -> pure kind
            Boolean -> pure Boolean
            BooleanRef -> pure Boolean
            _ -> at site "unsupported case result"
          pure (result,[C.ReturnValue value])
    (kinds,choice) <- inspectArms scope locals site arms answer
    case kinds of
      k:rest | all (== k) rest -> pure (scalar k (C.CaseResult (outputMode (Copied k)) choice))
      _ -> at site "unsupported mixed case results"
  Flag yes -> pure (scalar Boolean (C.Truth yes))
  Negate value -> scalar Boolean . C.Not <$> condition scope locals value
  Chain x op y rest -> readValue =<< groupOperators scope locals x ((op, y):rest)
  Binary x op y -> binary scope locals op =<< traverse (argument scope locals) [x, y]
  Numeral n (Just ty@(Written _ "UInt8")) | builtinType scope ty -> literalValue ByteValue n
  Numeral n (Just ty) -> scalarType scope ty >>= (\kind -> literalValue kind n)
  Annotate (Local name@(Written _ label)) ty
    | Map.notMember label locals, Left _ <- lookupName scope name
    , Right key <- lookupName scope ty, Just labels <- enumLabels scope key -> do
        code <- maybe (at name "unknown enum member") Right (elemIndex label labels)
        pure (scalar (EnumValue key) (C.EnumCode (fromIntegral code)))
  Annotate (Literal text) ty@(Written _ "Rune") | builtinType scope ty -> do
    bytes <- literalBytes text
    case T.unpack <$> decodeUtf8' bytes of
      Right [r] -> pure (scalar RuneValue (C.Number C.U32 (fromIntegral (fromEnum r))))
      _ -> at text "expected one scalar"
  Annotate (Annotate x code@(Written _ "UInt32")) wordType@(Written _ "UInt64")
    | builtinType scope code, builtinType scope wordType -> do
        Loan kind _ value <- readValue x
        unless (kind == RuneValue) (at code "expected a Rune")
        pure (scalar WordValue (C.Widen C.U64 value))
  Annotate x ty -> convert ty =<< readValue x
  Choose test yes no -> choose scope locals readValue test yes no
  Field (Local name@(Written _ key)) (Written _ "size") -> case Map.lookup key locals of
    Nothing -> do
      target <- lookupName scope name
      unless (target == Builtin Arguments) (at name "expected launch arguments")
      pure (scalar WordValue C.Argc)
    _ -> loan scope locals expr
  Call name@(Written _ key) inputs
    | Just (Loan (HereInputs result@(ReturnsLoan h) _) owner _) <- Map.lookup key locals
    , Just invoke <- hereInvocation scope locals result name inputs ->
        Loan (ProductLoan h ReadonlyTarget (authorityIn locals owner)) owner <$> invoke
    | Just invocationHere <- hereInvocation scope locals ReturnsBool name inputs ->
        scalar Boolean <$> invocationHere
  Call (Written _ key) inputs@(Written _ [arg])
    | Just (Loan RunePredicate _ predicate) <- Map.lookup key locals -> do
        Loan kind _ x <- readValue arg
        unless (kind == RuneValue) (at inputs "expected a Rune")
        pure (scalar Boolean (C.TestRune predicate x))
  Dotted receiver name inputs -> do
    (inv, result') <- memberCall scope locals receiver name inputs Nothing
    called inputs inv result'
  Call name inputs@(Written _ args) -> do
    target <- unshadowed scope locals name
    case (target, contributions scope target, args) of
      (Builtin AppendSpan, [], [builder, source, first, past]) -> do
        Loan kind _ dest <- loan scope locals builder
        case kind of
          Writable{} -> do
            (bytes,start,end) <- byteSpan inputs source first past
            pure (scalar Boolean (C.AppendSpan dest bytes start end))
          _ -> at inputs "expected a writable builder"
      (Builtin DecodeUtf8, [], [Local dest@(Written _ slot), first, limit, source]) -> do
        n <- case Map.lookup slot locals of
          Just (Loan RuneValue _ (C.Local i)) -> pure i
          _ -> at dest "expected a writable Rune local"
        (bytes,start,end) <- byteSpan inputs source first limit
        pure (scalar WordValue (C.Decode n start end bytes))
      (Builtin Utf8Slice, [], [arg, first, past]) -> do
        text <- textInput scope locals arg
        start <- scalarInput scope locals WordValue first
        end <- scalarInput scope locals WordValue past
        pure (Loan Plain Lexical (C.TextSlice text start end))
      (Builtin Utf8Size, [], [arg]) -> scalar WordValue . C.Count <$> textInput scope locals arg
      (Builtin Utf8Byte, [], [arg, index]) -> do
        text <- textInput scope locals arg
        Loan ty _ i <- contextual WordValue =<< argument scope locals index
        unless (ty == WordValue) (at inputs "expected a byte position")
        pure (scalar ByteValue (C.ByteAt text i))
      _ -> do
        (inv, result') <- invocation scope locals name inputs
        called inputs inv result'
  _ -> loan scope locals expr
  where
    byteSpan inputs source first past = do
      Loan kind _ bytes <- loan scope locals source
      case arrayShape kind of
        Just (ArrayType _ axis Octets) -> do
          let bound x = do
                Loan domain _ value <- contextual (axisKind axis) =<< argument scope locals x
                unless (domain == axisKind axis) (at inputs "wrong byte index type")
                pure value
          (bytes,,) <$> bound first <*> bound past
        _ -> at inputs "expected a byte array"
    called inputs inv result' = case result' of
      Copied ty -> pure (scalar ty (C.Called inv))
      Existing h access owner -> pure (Loan (ProductPointer h access (authorityIn locals owner)) owner (C.Called inv))
      BorrowedArray a owner -> pure (Loan (ArrayLoan a ReadonlyTarget (authorityIn locals owner)) owner (C.Called inv))
      ReadView h owner -> reference h ReadonlyTarget owner
      WritableView h owner -> reference h WritableTarget owner
      _ -> at inputs "unsupported call result"
      where
        reference h access owner =
          pure (Loan (ProductLoan h access (authorityIn locals owner)) owner (C.Called inv))
    readValue = operand scope locals
    convert ty (Loan source _ value) = do
      dest <- scalarType scope ty
      let wordSized WordValue = True
          wordSized IndexValue{} = True
          wordSized _ = False
      case () of
        _ | dest == source && copyable dest -> pure (scalar dest value)
          | wordSized dest && wordSized source -> pure (scalar dest value)
          | source == ByteValue && wordSized dest -> pure (scalar dest (C.Widen C.U64 value))
          | source == WordValue && dest == Int32Value -> pure (scalar dest (C.ToInt32 value))
          | source == Int32Value && dest == WordValue -> pure (scalar dest (C.FromInt32 value))
          | source == ByteValue && dest == SignedValue -> pure (scalar dest (C.Widen C.I64 value))
          | otherwise -> at ty "unsupported conversion"

scalar :: Kind (Head w) -> C.Value -> Loan w
scalar kind = Loan kind Lexical

-- Keep both brands to the point of selection. A declared sum of an
-- offset and a length is a normal call with a demanded body.
binary :: Scope w -> Parameters w -> Name -> [Argument w] -> Either String (Loan w)
binary scope locals op@(Written _ spelling) args@[left, right]
  | spelling == "is" || spelling == "is not" = do
      -- Distinct nonempty records of the same nominal type in one owner
      -- have distinct offsets. No payload or backing address is needed.
      let target (Typed (Loan ty owner value)) = do
            h <- case ty of
              ProductLoan key _ _ -> pure key
              ProductPointer key _ _ -> pure key
              _ -> at op "unsupported identity operand"
            _ <- layoutOf scope h op
            source <- retainedOwner op owner
            pure (h,source,value)
          target _ = at op "expected a record target"
      (a,source,x) <- target left
      (b,other,y) <- target right
      unless (a == b && source == other) (at op "unsupported target or owner correspondence")
      let equal = C.Binary C.SameTarget x y
      pure (scalar Boolean (if spelling == "is" then equal else C.Not equal))
  | spelling == "&&" || spelling == "||" = do
      Loan a _ x <- contextual Boolean left
      Loan b _ y <- contextual Boolean right
      unless (a == Boolean && b == Boolean) (at op "expected Boolean operands")
      pure (scalar Boolean (C.Binary (if spelling == "&&" then C.And else C.Or) x y))
  | otherwise = do
      key <- operatorHead scope locals op
      methods <- traverse free (contributions scope key)
      selected <- select Nothing (methodHeader scope) op methods args
      Loan kind owner value <- case selected of
        Just (m, sig@(Signature _ _ (Just (Copied ty))), values) -> do
          link <- linkAt op scope m
          prepared <- operands scope op sig values
          pure (scalar ty (C.Called (C.Invoke (C.Direct link (familyLinks scope m)) C.MayFail prepared)))
        Just _ -> at op "unsupported operator result"
        Nothing -> intrinsic key
      if spelling == "!="
        then if kind == Boolean then pure (scalar Boolean (C.Not value)) else at op "expected Boolean equality"
        else pure (Loan kind owner value)
  where
    free (Free m) = Right m
    free _ = at op "unsupported operator contribution"
    -- Without a declaration or typed peer, use the baseline integer.
    -- One branded operand can be compared with its backing. The peer
    -- numeral supplies that representation and gains no brand.
    context (Typed (Loan IndexValue{} _ _)) = WordValue
    context (Typed (Loan kind _ _)) = kind
    context _ = SignedValue
    intrinsic key = do
      Loan a _ x <- contextual (context right) left
      Loan b _ y <- contextual (context left) right
      let compareWith operation = pure (scalar Boolean (C.Binary operation x y))
          arithmetic operation
            | a == b, numeric a =
                let width = case a of
                      SignedValue -> C.I64
                      ByteValue -> C.U8
                      _ -> C.U64
                in pure (scalar a (C.Binary (operation width) x y))
            | otherwise = at op "unsupported arithmetic inputs"
          wordsOnly operation
            | a == WordValue && b == WordValue = pure (scalar WordValue (C.Binary operation x y))
            | otherwise = at op "expected UInt64 inputs"
          compatible = numeric a && numeric b && (a == b || unsignedPair a b || unsignedPair b a)
          unsignedPair WordValue ByteValue = True
          unsignedPair WordValue IndexValue{} = True
          unsignedPair _ _ = False
      case key of
        Builtin Equal | compatible || (a == b && copyable a) -> compareWith C.Equal
        Builtin Greater | compatible -> compareWith C.Greater
        Builtin Less | compatible -> compareWith C.Less
        Builtin AtMost | compatible -> compareWith C.AtMost
        Builtin AtLeast | compatible -> compareWith C.AtLeast
        Builtin Times -> wordsOnly C.Multiply
        Builtin Divide -> wordsOnly C.Quotient
        Builtin Remainder -> wordsOnly C.Modulo
        Builtin Plus -> arithmetic C.Plus
        Builtin Minus -> arithmetic C.Minus
        _ -> at op "unsupported operation"
binary _ _ op _ = at op "expected two operands"

-- Read the subject once. Its resolved type determines how the selected
-- arm receives the result, independently of the spelling of the operand.
inspect :: Scope w -> Parameters w -> Written Expr -> [(CasePattern,[Statement])]
        -> (Parameters w -> [Statement] -> Either String [C.Statement])
        -> Either String C.Statement
inspect scope locals site arms check =
  snd <$> inspectArms scope locals site arms (\env body -> ((),) <$> check env body)

-- A value arm reports the type of its answer along with the code that
-- delivers it. Only the selected arm runs, with its own payload bindings.
inspectArms :: Scope w -> Parameters w -> Written Expr -> [(CasePattern,a)]
            -> (Parameters w -> a -> Either String (b,[C.Statement]))
            -> Either String ([b], C.Statement)
inspectArms scope locals site@(Written _ subject) arms check = do
  result@(Loan kind owner value) <- operand scope locals subject
  case kind of
    ChoiceValue parent modes -> tagged C.SumTag (resolve parent) modes copied value
    ProductLoan parent _ _ -> do
      (_,_,modes) <- storedVariants scope site parent
      tagged C.StoredTag (resolve parent) modes (stored owner) value
    EnumValue h -> do
      -- ByteEnum admits only plain, consecutive UInt8 declarations.
      labels <- maybe (at site "unsupported enum domain") pure (enumLabels scope h)
      tagged C.EnumCodeValue (\(Written _ label) -> pure label) [(label,[]) | label <- labels] copied value
    _ -> case arms of
      [(Null,absent),(other,found)] -> do
        (inner,target,slot) <- presence scope locals site result other
        (a,no) <- check locals absent
        (b,yes) <- check inner found
        pure ([a,b], C.Match target slot no yes)
      _ -> at site "unsupported nullable match"
  where
    resolve parent tag = do
      (h,label) <- alternativeOf scope tag
      unless (h == parent) (at tag "unrelated alternative")
      pure label
    tagged test selectLabel modes receive value = do
      let branch (Tag tag binders,body) = do
            label <- selectLabel tag
            (i,fields) <- maybe (at tag "unknown alternative") pure (Map.lookup label (numbered modes))
            (inner,values) <- receive fields binders
            (answer,code) <- check inner body
            pure (answer,(i,foldr C.prepend code values))
          branch _ = at site "expected a final fallback"
          (cases, fallback) = case reverse arms of
            (Fallback,body):rest -> (reverse rest,Just body)
            _ -> (arms,Nothing)
      (answers,branches) <- unzip <$> traverse branch cases
      let count = length branches
      unless (count /= 0 && Set.size (Set.fromList (map fst branches)) == count
              && (count == length modes || isJust fallback)) (at site "unsupported alternative coverage")
      other <- traverse (check locals) fallback
      pure (answers ++ maybe [] (pure . fst) other, C.Inspect test value branches (snd <$> other))
    stored owner fields = foldM (bindStored owner fields) (locals,[])
    bindStored owner fields (env,code) (LinkField binder@(Written _ label) member) = do
      L.Field _ mode' _ pos <- fieldAt fields member
      unless (Map.notMember label env) (at binder "unsupported shadowed link")
      case mode' of
        RefSlot _ access h -> do
          let slot = Map.size env
              loan' = requiredLoan scope locals owner access h (C.Slot slot)
              readLink = C.Let slot (C.Read C.Link pos C.CaseTarget)
          pure (Map.insert label loan' env, code ++ [readLink])
        _ -> at member "expected a required link"
    bindStored _ fields (env,code) (ValueField binder) = do
      L.Field _ slot shape pos <- fieldAt fields binder
      case (slot,shape) of
        (Inline h,L.Direct cell) | cell == C.WordCell || cell == C.Logical ->
          receiveScalar env code binder (storedScalar h cell) (C.Read cell pos C.CaseTarget)
        _ -> at binder "unsupported stored value"
    copied fields = foldM (bindField (numbered fields)) (locals,[])
    bindField fields (env,code) (ValueField binder@(Written _ label)) = do
      (i,target) <- maybe (at binder "unknown payload field") pure (Map.lookup label fields)
      let kind = storedScalar target C.WordCell
          width = if kind == RuneValue then C.U32 else C.U64
      receiveScalar env code binder kind (C.CaseField width i)
    bindField _ _ _ = at site "expected a copied field"
    receiveScalar env code binder kind value' = do
      (inner,stmt) <- bindScalar env binder (scalar kind value')
      pure (inner,code ++ [stmt])

condition :: Scope w -> Parameters w -> Expr -> Either String C.Value
condition scope locals expr = booleanTest =<< operand scope locals expr

booleanTest :: Loan w -> Either String C.Value
booleanTest (Loan kind _ value) = do
  unless (kind == Boolean || kind == BooleanRef) (Left "expected a Boolean test")
  pure value

scalarReturn :: Scope w -> Parameters w -> Result (Head w) -> Expr -> Either String C.Statement
-- Prepare by written order. Map each word to its declared field only
-- after checking the nominal product and the individual numeric brands.
scalarReturn scope locals (Copied (WordProduct h fields)) (Make ty Nothing entries) = do
  unless (lookupName scope ty == Right h) (at ty "wrong product result")
  C.ReturnFields C.Numbers <$> copiedFields scope locals ty fields entries
scalarReturn scope locals (Copied (ChoiceValue h modes)) expr = do
  (ty,entries) <- case expr of
    Fieldless tag -> do
      alternative <- lookupName scope tag
      let constructors key = [m | Constructor m <- contributions scope key]
      unless (null (constructors h) && null (constructors alternative))
        (at tag "bare alternative with a constructor")
      pure (tag,[])
    Make tag Nothing writes -> pure (tag,writes)
    _ -> Left "expected a sum alternative"
  (target,key) <- alternativeOf scope ty
  unless (target == h) (at ty "wrong sum type")
  case Map.lookup key (numbered modes) of
    Just (i,fields) -> C.ReturnFields (C.Tagged i) <$> copiedFields scope locals ty fields entries
    _ -> at ty "unknown alternative"
scalarReturn scope locals (Copied (WordProduct h fields)) expr@(Field _ name) =
  C.ReturnValue <$> (wordSnapshot scope name h fields =<< operand scope locals expr)
scalarReturn scope locals (Copied target) expr =
  C.ReturnValue <$> scalarInput scope locals target expr
scalarReturn _ _ _ _ = Left "expected a scalar return"

scalarInput :: Scope w -> Parameters w -> Kind (Head w) -> Expr -> Either String C.Value
scalarInput scope locals target expr = do
  Loan kind _ value <- contextual target =<< argument scope locals expr
  unless (target == kind) (Left "wrong scalar result")
  pure value

copiedFields :: Scope w -> Parameters w -> Name -> [(ByteString,Head w)]
             -> [Initial] -> Either String [(Int,C.Value)]
copiedFields scope locals ty fields entries = do
  onceEach ty (length fields) entries
  let slots = numbered fields
      save (Initial name@(Written _ label) AssignValue rhs)
        | Just (i,target) <- Map.lookup label slots = do
            let expected = storedScalar target C.WordCell
            Loan kind _ value <- contextual expected =<< argument scope locals rhs
            unless (kind == expected) (at name "wrong product field type")
            pure (i,value)
      save (Initial name _ _) = at name "expected a word field"
  traverse save entries

-- Only activation-backed representations may supply a delayed local.
retainedScalar :: Kind (Head w) -> Int -> C.Value
retainedScalar kind = case mode kind of
  C.Boolean -> C.Slot
  C.Unsigned -> C.Slot
  _ -> C.Local

choose :: Scope w -> Parameters w -> (Expr -> Either String (Loan w))
       -> Expr -> Expr -> Expr -> Either String (Loan w)
choose scope locals branch test yes no = do
  guardValue <- condition scope locals test
  Loan a origin lhs <- branch yes
  Loan b other rhs <- branch no
  let choice = C.Choose guardValue lhs rhs
  if a == b && localValue a then pure (scalar a choice)
  else if a == b && origin == other && (a == Plain || a == NulFree)
    then pure (Loan a origin choice)
    else Left "unsupported conditional result"

bindValue :: Scope w -> Parameters w -> Name -> Expr
          -> (Name -> Full w)
          -> Either String (Parameters w, C.Statement)
bindValue scope locals name expr check =
  bindScalar locals name =<< snapshot scope name =<< suppliedValue scope locals check expr

suppliedCondition :: Scope w -> Parameters w -> (Name -> Full w) -> Expr -> Either String C.Value
suppliedCondition scope locals check expr =
  booleanTest =<< suppliedValue scope locals check expr

suppliedValue :: Scope w -> Parameters w -> (Name -> Full w) -> Expr -> Either String (Loan w)
suppliedValue scope locals check = value
  where
    value (Choose test yes no) = choose scope locals value test yes no
    value (Dispatch replay f args) | hasInline args = do
      (inv,result) <- inlineCall scope locals Nothing f args Nothing (check f)
      selected <- dispatch scope f replay inv
      case result of
        Copied ty -> pure (scalar ty (C.Called selected))
        _ -> at f "expected a copied symbolic result"
    value (Call f args) | hasInline args = call Nothing f args
    value (Dotted receiver f args) | hasInline args = call (Just (Local receiver)) f args
    value other = operand scope locals other
    call receiver f args = do
      (inv,result) <- inlineCall scope locals receiver f args Nothing (check f)
      case result of
        Copied ty -> pure (scalar ty (C.Called inv))
        _ -> at f "expected a copied result"

-- Both initialization and replacement of a bits value must copy the
-- projected words while the source still denotes the selected record.
snapshot :: Scope w -> Name -> Loan w -> Either String (Loan w)
snapshot scope name (Loan (ProductLoan h _ _) _ source) = do
  (fields,value) <- copyWords scope name h source
  pure (scalar (WordProduct h fields) value)
snapshot _ _ result = pure result

bindScalar :: Parameters w -> Name -> Loan w -> Either String (Parameters w, C.Statement)
bindScalar locals name@(Written _ key) (Loan kind _ value) = do
  unless (Map.notMember key locals && localValue kind) (at name "unsupported local value")
  let n = Map.size locals
      slot = retainedScalar kind n
  pure (Map.insert key (scalar kind slot) locals, C.ScalarLocal n (mode kind) value)

bindScalarRef :: Scope w -> Parameters w -> Name -> Name -> Expr -> Either String (Parameters w, C.Statement)
bindScalarRef scope locals dest@(Written _ key) ty value = do
  kind <- scalarType scope ty
  unless (kind == Boolean && Map.notMember key locals) (at dest "unsupported scalar slot")
  initial <- condition scope locals value
  let n = Map.size locals
  pure (Map.insert key (scalar BooleanRef (C.Slot n)) locals, C.ScalarLocal n C.Boolean initial)

-- Save the selected record, never the field value or a pointer into it.
-- Each read and update uses the same offset against the current backing.
bindAlias :: Scope w -> Parameters w -> Name -> Expr -> Either String (Parameters w, C.Statement)
bindAlias scope locals dest@(Written _ key) (Field receiver field) = do
  unless (Map.notMember key locals) (at dest "unsupported shadowing")
  Loan kind _ base <- loan scope locals receiver
  case kind of
    ProductLoan h WritableTarget _ -> do
      L.Layout _ _ members <- layoutOf scope h field
      L.Field _ slot storage pos <- fieldAt members field
      case (slot,storage) of
        (Inline (Builtin UInt64),L.Direct C.WordCell) -> do
          let i = Map.size locals
              alias = scalar WordValue (C.Read C.WordCell pos (C.Local i))
          pure (Map.insert key alias locals, C.Let i base)
        _ -> at field "unsupported alias field"
    _ -> at dest "expected a writable receiver"
bindAlias _ _ dest _ = at dest "unsupported place alias"

assignValue :: Scope w -> Parameters w -> Name -> Expr -> Either String C.Statement
assignValue scope locals name rhs = do
  Loan kind _ dest <- loan scope locals (Local name)
  Loan source _ value <- snapshot scope name =<< contextual kind =<< argument scope locals rhs
  unless ((kind == source && localValue kind) || (kind == BooleanRef && source == Boolean))
    (at name "unsupported local assignment")
  pure $ case dest of
    C.Read C.WordCell pos base -> C.Update base (C.Write C.WordCell pos value)
    _ -> C.Change dest value

beginLoop :: Scope w -> Parameters w -> Name -> Expr -> Expr
          -> Either String (Parameters w, [C.Statement] -> C.Statement)
beginLoop scope locals name@(Written _ key) start end = do
  Loan axis _ lower <- operand scope locals start
  Loan bound _ upper <- operand scope locals end
  unless (axis == bound && numeric axis && axis /= SignedValue && axis /= ByteValue && Map.notMember key locals) (at name "unsupported loop bounds")
  let slot = Map.size locals
      index = scalar axis (C.Local slot)
  pure (Map.insert key index locals, C.Loop slot lower upper)

store :: Scope w -> Parameters w -> Name -> Expr -> Expr -> Either String C.Statement
store scope locals dest index rhs = do
  Loan access _ target <- loan scope locals (Local dest)
  array@(ArrayType _ axis _) <- case access of
    Fresh a -> pure a
    ArrayLoan a WritableTarget _ -> pure a
    _ -> at dest "expected a writable array and its index"
  Loan domain _ subscript <- contextual (axisKind axis) =<< argument scope locals index
  unless (domain == axisKind axis) (at dest "expected a writable array and its index")
  expected <- scalarElement dest array
  Loan kind _ value <- contextual expected =<< argument scope locals rhs
  unless (kind == expected) (at dest "wrong stored element type")
  pure (C.StoreElement target subscript value)

productInput :: Scope w -> Parameters w -> Head w -> Access -> Owner (Head w) -> Expr -> Either String C.Value
productInput scope locals target access owner expr = do
  Loan ty source value <- operand scope locals expr
  case ty of
    ProductLoan h offered _ | target == h && owner == source
                             , access == ReadonlyTarget || offered == WritableTarget -> pure value
    _ -> case expr of
      Local name -> at name "wrong product, access or owner"
      _ -> Left "wrong product, access or owner"

returnLoan :: Scope w -> Parameters w -> Result (Head w) -> Expr -> Either String C.Statement
returnLoan scope locals (BorrowedArray expected role) expr = do
  Loan kind owner value <- loan scope locals expr
  unless (owner == role && arrayShape kind == Just expected) (Left "wrong array loan")
  pure (C.ReturnLoan value)
returnLoan scope locals (Reference array role) expr = do
  Loan ty owner value <- loan scope locals expr
  unless (ty == Fresh array && owner == Role role) (Left "wrong array result")
  pure (C.ReturnLoan value)
returnLoan scope locals (Nullable array role) expr = do
  Loan ty owner value <- loan scope locals expr
  unless (owner == Role role && (ty == ArrayLoan array WritableTarget CanAllocate || ty == Pointer array)) (Left "wrong pointer result")
  pure (C.ReturnLoan value)
returnLoan _ locals output@AbstractResult{} (Call name (Written _ [])) =
  C.ReturnLoan . snd <$> readHere locals output name
returnLoan _ locals (AbstractNullable label role _) (Local name@(Written _ key)) =
  case Map.lookup key locals of
    Just (Loan (AbstractPointer ty) (Role owner) slot) | ty == label && owner == role ->
      pure (C.ReturnLoan (C.OrAbsent slot))
    _ -> at name "expected the selected pointer"
returnLoan _ locals (AbstractResult _ role _) (Local name@(Written _ key)) =
  case Map.lookup key locals of
    Just (Loan AbstractLoan (Role owner) value) | owner == role -> pure (C.ReturnLoan value)
    _ -> at name "expected the supplied loan"
returnLoan scope locals output (Make ty (Just role) fields) = do
  (target,expected) <- case output of
    PlacedRecord h _ r -> pure (h,Role r)
    PlacedPointer h _ r -> pure (h,Role r)
    WritableView h o -> pure (h,o)
    ReadView h o -> pure (h,o)
    Existing h _ o -> pure (h,o)
    _ -> at ty "unsupported constructed result"
  (owner,storage) <- destination locals output role
  (actual,value) <- makeProduct scope locals owner storage ty fields
  unless (target == actual && owner == expected) (at ty "wrong constructed result or owner")
  pure (C.ReturnLoan value)
returnLoan scope locals (ReadView target owner) expr =
  C.ReturnLoan <$> productInput scope locals target ReadonlyTarget owner expr
returnLoan scope locals (PlacedRecord h access role) expr =
  C.ReturnLoan <$> productInput scope locals h access (Role role) expr
returnLoan scope locals (PlacedPointer h access role) expr =
  returnLoan scope locals (Existing h access (Role role)) expr
returnLoan scope locals (WritableView h owner) expr =
  C.ReturnLoan <$> productInput scope locals h WritableTarget owner expr
returnLoan scope locals (Existing target access owner) expr = do
  Loan ty source value <- operand scope locals expr
  unless (owner == source && suppliesPointer target access ty) (Left "wrong nullable product result")
  pure (C.ReturnLoan value)
returnLoan _ _ AbstractResult{} (Field _ field) = at field "unsupported access to an abstract loan"
returnLoan _ _ AbstractNullable{} _ = Left "unsupported nullable producer result"
returnLoan _ _ AbstractResult{} _ = Left "expected the supplied loan"
returnLoan _ _ _ _ = Left "unsupported loan result"

handleSlot :: Scope w -> Name -> Either String (Head w, C.Binding, Head w)
handleSlot scope name = do
  key <- lookupName scope name
  case (key, contributions scope key) of
    (_, [OwnsHandle target]) | Just slot <- symbolBinding key -> pure (key, slot, target)
    _ -> at name "expected an owning handle symbol"

ownHandle :: Scope w -> Parameters w -> Name -> Name -> Name -> Written [Expr]
          -> Either String (Parameters w, C.Statement)
ownHandle scope locals dest@(Written _ label) ty ctor inputs = do
  target <- lookupName scope ty
  m <- handleConstructor scope target ctor inputs
  unless (Map.notMember label locals) (at dest "unsupported shadowing")
  let n = Map.size locals
      file = Loan (HandleLoan target) Lexical (C.Payload n)
  link <- linkAt ctor scope m
  pure (Map.insert label file locals, C.OwnHandle n link)

-- Roles belong to the symbol, independent of same-spelled parameters
-- in a procedure that reads the current record.
viewSymbol :: Scope w -> Name -> Name
           -> Maybe (C.Binding, View (Head w), [(Owner (Head w),Authority)])
viewSymbol scope cap (Written _ label) = do
  key <- either (const Nothing) Just (lookupName scope cap)
  [(sym,h,args)] <- pure [(s,t,a) | PrivateView member s t a <- contributions scope key, member == label]
  slot <- symbolBinding sym
  let roles = [(SymbolRole sym role, grant) | (role,grant) <- args]
  view <- viewOf scope h (map fst roles)
  pure (slot,view,roles)

installView :: Scope w -> Parameters w -> Name -> Name -> Name -> Either String C.Statement
installView scope locals cap member src = do
  Loan kind _ value <- loan scope locals (Local src)
  case (viewSymbol scope cap member,kind) of
    (Just (slot,View expected fields,roles), LexicalView WritableTarget (View supplied actual) _)
      | expected == supplied, length fields == length actual -> do
          let owners = zipWith pair fields actual
              pair (Component _ _ _ role) (Component _ _ _ owner) = (role, owner)
              valid (role, grant) = case [o | (r,o) <- owners, r == role] of
                o:rest -> all (== o) rest &&
                          (grant == BorrowOnly || authorityIn locals o == CanAllocate)
                [] -> False
          unless (all valid roles) (at src "incompatible installed view owners")
          pure (C.BorrowView slot value)
    _ -> at member "unsupported lexical record installation"

-- Only fixed, pointer-free fields can go into a copied value slot.
-- Products use the same target offsets and padded stride as their
-- ordinary constructors. A loan has a separate descriptor slot.
bitsCell :: Head w -> Maybe (C.Cell, Integer)
bitsCell (Builtin UInt64) = Just (C.WordCell, 8)
bitsCell (Builtin BooleanType) = Just (C.Logical, 1)
bitsCell (Builtin UInt8) = Just (C.Octet, 1)
bitsCell (Builtin Int32Type) = Just (C.SignedCell, 4)
bitsCell _ = Nothing

bitsSlot :: Scope w -> Name -> C.Binding -> Head w -> Either String C.Supply
bitsSlot scope name key h
  | Just (_,n) <- bitsCell h = pure (C.BitsSlot key n n)
  | Just (L.Layout (C.Measure size wide) (C.Measure align other) fields) <- L.layout scope h
  , size == wide, align == other, all fixed fields = pure (C.BitsSlot key size align)
  | otherwise = at name "unsupported installed bits layout"
  where
    fixed (L.Field _ Inline{} (L.Direct cell) _) = cell /= C.Link
    fixed (L.Field _ Inline{} (L.Embedded (L.Layout _ _ fields')) _) = all fixed fields'
    fixed _ = False

supplies :: Scope w -> Definition -> Either String [C.Supply]
supplies scope (Symbol _ name _) = do
  (h,slot) <- symbolAt scope name
  case contributions scope h of
    [SymbolBits target] -> (:[]) <$> bitsSlot scope name slot target
    [SymbolRef _] -> pure [C.ReferenceSlot slot]
    [OwnsHandle _] -> pure [C.HandleSlot slot]
    _ -> pure []
supplies scope (Nominal _ name Capability{}) = do
  h <- lookupName scope name
  let one (PrivateValue _ sym target) | Just slot <- symbolBinding sym =
        (:[]) <$> bitsSlot scope name slot target
      one (BottomHere _ sym) | Just slot <- symbolBinding sym = pure [C.ExitSlot slot]
      one (PrivateView _ sym _ _) | Just slot <- symbolBinding sym = pure [C.ViewSlot slot]
      one _ = pure []
  concat <$> traverse one (contributions scope h)
supplies _ _ = pure []

symbolAt :: Scope w -> Name -> Either String (Head w, C.Binding)
symbolAt scope name = do
  h <- lookupName scope name
  maybe (at name "expected a symbolic variable") (pure . (h,)) (symbolBinding h)

procedureAt :: Scope w -> Name -> Either String (C.Binding, C.Link)
procedureAt scope name = do
  h <- lookupName scope name
  case (procedureBinding h, contributions scope h) of
    (Just slot, [Free m]) -> do
      (_,result) <- selectedMethod scope m
      case result of
        Copied{} -> (slot,) <$> linkAt name scope m
        _ -> at name "expected a copied symbolic result"
    _ -> at name "expected a single symbolic procedure"

dispatch :: Scope w -> Name -> Bool -> C.Invocation -> Either String C.Invocation
dispatch scope name replay (C.Invoke (C.Direct chosen _) failure args) = do
  (slot,declared) <- procedureAt scope name
  unless (declared == chosen) (at name "unsupported symbolic target")
  pure (C.Invoke (C.Handler slot replay) failure args)
dispatch _ name _ _ = at name "expected a named procedure"

bindBits :: Scope w -> Parameters w -> Name -> Expr -> Either String C.Statement
bindBits scope locals name expr = do
  (h,slot) <- symbolAt scope name
  case contributions scope h of
    [SymbolBits target]
      | Just (cell,_) <- bitsCell target -> do
          value <- scalarInput scope locals (storedScalar target cell) expr
          pure (C.BindBits slot [C.Write cell (C.Measure 0 0) value])
      | Make ty Nothing fields <- expr, lookupName scope ty == Right target -> do
          L.Layout _ _ members <- layoutOf scope target ty
          onceEach ty (length members) fields
          C.BindBits slot <$> traverse (writeField scope locals Lexical Nothing members True) fields
    _ -> at name "unsupported installed value"

bindReference :: Scope w -> Parameters w -> Name -> Expr -> Either String C.Statement
bindReference scope locals name expr = do
  (h,slot) <- symbolAt scope name
  Loan kind _ target <- loan scope locals expr
  case (contributions scope h, kind) of
    ([SymbolRef expected], ProductLoan actual WritableTarget _) | actual == expected ->
      pure (C.BindReference slot target)
    _ -> at name "expected a product reference"

privateValue :: Scope w -> Name -> Name -> Either String (C.Binding, Head w)
privateValue scope cap member@(Written _ label) = do
  key <- lookupName scope cap
  case [(s,t) | PrivateValue field sym t <- contributions scope key, field == label
              , Just s <- [symbolBinding sym]] of
    [pair] -> pure pair
    _ -> at member "unsupported cap member"

installedField :: Scope w -> Name -> Name -> Name -> Either String (C.Value, C.Measure)
installedField scope cap member field = do
  (slot, target) <- privateValue scope cap member
  L.Layout _ _ members <- layoutOf scope target member
  selected <- fieldAt members field
  case selected of
    L.Field _ (Inline (Builtin BooleanType)) (L.Direct C.Logical) pos ->
      pure (C.Installed slot, pos)
    _ -> at field "unsupported installed field"

updateInstalled :: Scope w -> Parameters w -> Name -> Name -> Name -> Expr -> Either String C.Statement
updateInstalled scope locals cap member field rhs = do
  (base, pos) <- installedField scope cap member field
  value <- condition scope locals rhs
  pure (C.Update base (C.Write C.Logical pos value))

-- The installation takes its contract from the declared member. Resolve
-- the initializer from the target product's entire constructor family.
initialize :: Scope w -> Parameters w -> Name -> Name -> Written [Expr] -> Either String C.Statement
initialize scope locals cap member inputs@(Written _ args) = do
  (slot, target) <- privateValue scope cap member
  actual <- traverse (argument scope locals) args
  selected <- select Nothing (methodHeader scope) inputs (familyMethods scope target Nothing) actual
  case selected of
    Just (m, sig@(Signature _ _ (Just (Initialized h))), values) | h == target -> do
      link <- linkAt member scope m
      prepared <- operands scope member sig values
      pure (C.Initialize slot (C.Invoke (C.Direct link (familyLinks scope m)) C.MayFail ((C.BackingRef, C.LexicalBacking) : prepared)))
    _ -> at inputs "unsupported bits initializer"

-- The arm receives by position. Only a body consisting entirely of
-- explicit field initializers can use the ordinary product writer.
initializerBody :: Scope w -> Name -> Signature (Head w) -> [(Name,Name)] -> [Initial]
                -> Either String C.Statement
initializerBody scope name (Signature _ inputs (Just (Initialized target))) params fields = do
  let labels = [label | (Written _ label, _) <- params]
  types <- traverse (scalarType scope . snd) params
  unless (Set.size (Set.fromList labels) == length inputs && types == map kindOf inputs)
    (at name "unsupported constructor arm")
  let arm = Signature [] (zipWith ByValue labels types) Nothing
  C.ReturnLoan <$> newRecord scope (parametersOf arm) Constructing (Just C.Destination) target name fields
initializerBody _ name _ _ _ = at name "unsupported constructor header"

install :: Scope w -> Name -> Name -> Written [Expr] -> Either String C.Statement
install scope symbolName ty inputs = do
  (_, slot, target) <- handleSlot scope symbolName
  m <- handleConstructor scope target ty inputs
  C.Install slot <$> linkAt ty scope m

handleConstructor :: Scope w -> Head w -> Name -> Written [Expr] -> Either String (Method w)
handleConstructor scope target ty inputs@(Written _ args) = do
  key <- lookupName scope ty
  let facts = contributions scope key
  unless (key == target && NativeHandle `elem` facts) (at ty "wrong handle target")
  let methods = familyMethods scope key Nothing
  unless (null args) (at inputs "expected an empty handle argument list")
  case methods of
    [m] -> do
      (Signature _ fields _, output) <- selectedMethod scope m
      unless (null fields && output == Scalar C.HandleResult) (at ty "unsupported acquisition")
      pure m
    _ -> at ty "unresolved acquisition"

-- Form a C link name from the declaring spelling only after selection.
external :: Definition -> Signature (Head w) -> Result (Head w) -> Either String C.Procedure
external Routine{routineName = name@(Written _ key), flavor = Written _ kind,
                 foreignAbi = Just (Written _ "\"C\""), departure = throws} sig output
  | Char8.all (\c -> isAscii c && (isAlphaNum c || c == '_')) key = do
    let link = Char8.unpack key
    case (kind, output, passing sig) of
      ("func", Scalar C.HandleResult, []) -> pure (C.External link (C.Open (isJust throws)))
      _ | not (isJust throws) -> at name "unsupported native departure"
      ("proc", Copied Boolean, [C.Handle, C.ArrayLoan C.Octets]) -> pure (C.External link C.TestBytes)
      ("proc", Copied WordValue, [C.Handle]) -> pure (C.External link C.MeasureBytes)
      ("proc", Scalar C.Void, [C.Handle, C.ArrayTarget C.Octets]) -> pure (C.External link C.FillBytes)
      ("proc", Scalar C.Void, [C.Handle]) -> pure (C.External link C.Unary)
      ("proc", Scalar C.Void, [C.Handle, C.ArrayLoan C.Octets]) -> pure (C.External link C.WithBytes)
      _ -> at name "unsupported native signature"
external def _ _ = at (routineName def) "unsupported native declaration"

storedScalar :: Head w -> C.Cell -> Kind (Head w)
storedScalar (Builtin RuneType) _ = RuneValue
storedScalar (Builtin BooleanType) _ = Boolean
storedScalar (Builtin UInt64) _ = WordValue
storedScalar (Builtin UInt8) _ = ByteValue
storedScalar (Builtin Int32Type) _ = Int32Value
storedScalar h C.Octet = EnumValue h
storedScalar h _ = IndexValue h

rootFields :: Scope w -> Head w -> Maybe [(ByteString, Head w)]
rootFields scope schema = case [roots | RequiredRoots roots <- contributions scope schema] of
  [roots] -> Just roots
  _ -> Nothing

numbered :: [(ByteString, a)] -> Map ByteString (Int, a)
numbered entries = Map.fromList [(key, (i,h)) | (i,(key,h)) <- zip [0..] entries]

acquire :: Scope w -> Parameters w -> Name -> Name -> Name -> Written [Expr]
        -> Either String (Parameters w, C.Statement)
acquire scope locals dest@(Written _ key) ty callee inputs = do
  (call, output) <- invocation scope locals callee inputs
  schema <- lookupName scope ty
  unless (output == Owned schema) (at ty "wrong region result")
  unless (Map.notMember key locals) (at dest "unsupported shadowing")
  let slot = Map.size locals
      owner = Loan (Region schema) (Acquired slot) (C.Local slot)
  pure (Map.insert key owner locals, C.Acquire slot call)

-- Root slot order follows the declaration. Acquisition and writes follow
-- the source initializer list, even when the two orders differ.
buildRegion :: Scope w -> Parameters w -> Result (Head w) -> Name -> Name -> [Initial]
            -> Either String C.Statement
buildRegion scope locals (Owned schema) width option@(Written _ label) initial = do
  unless (label == "ptr_bits") (at option "unsupported construction option")
  Loan kind _ bits <- loan scope locals (Local width)
  unless (kind == WordValue) (at width "expected an unsigned width")
  roots <- maybe (at option "missing region layout") Right (rootFields scope schema)
  let slots = numbered roots
      prepare (Initial root@(Written _ key) transfer expr) = case (Map.lookup key slots, transfer, expr) of
        (Just (i,target), AssignLink, Make ty Nothing fields)
          | lookupName scope ty == Right target ->
              (i,) <$> newRecord scope locals Constructing (Just C.RegionStorage) target ty fields
        _ -> at root "wrong root initializer"
  onceEach option (length roots) initial
  C.BuildRegion bits <$> traverse prepare initial
buildRegion _ _ _ _ option _ = at option "expected an owning result"

-- A slot can name a root's owner even when the only local holding that
-- authority is the acquisition. Lexical owners are supplied by the scope.
authorityIn :: Parameters w -> Owner (Head w) -> Authority
authorityIn _ Lexical = CanAllocate
authorityIn _ Enclosing{} = CanAllocate
authorityIn locals owner@(Acquired _)
  | owner `elem` [o | Loan Region{} o _ <- Map.elems locals] = CanAllocate
authorityIn locals owner
  | null (allocationSources locals owner) = BorrowOnly
  | otherwise = CanAllocate

allocationSources :: Parameters w -> Owner (Head w) -> [C.Value]
allocationSources locals owner =
  [v | Loan ResultBacking source v <- Map.elems locals, owner == source] ++
  map C.BackingOf descriptors
  where
    descriptors =
      [v | Loan (ProductLoan _ _ CanAllocate) source v <- Map.elems locals, owner == source] ++
      [v | Loan (ProductPointer _ _ CanAllocate) source v <- Map.elems locals, owner == source] ++
      [v | Loan (ArrayLoan _ _ CanAllocate) source v <- Map.elems locals, owner == source] ++
      [C.SlotAt v i | Loan (LexicalView _ (View _ fields) grants) _ v <- Map.elems locals
                    , owner `elem` grants, (i,Component _ _ _ o) <- zip [0..] fields, o == owner]

-- A result-only owner arrives as the caller's explicit destination.
-- Otherwise a record, array or view in that role supplies the controller.
destinationRole :: Result h -> Maybe ByteString
destinationRole (PlacedPointer _ _ output) = Just output
destinationRole (PlacedRecord _ _ output) = Just output
destinationRole (Nullable _ output) = Just output
destinationRole (Reference _ output) = Just output
destinationRole _ = Nothing

backing :: Parameters w -> Result (Head w) -> Name -> Either String C.Value
backing locals result' name@(Written _ role)
  | destinationRole result' == Just role = Right C.Destination
  | otherwise = allocationBacking locals name

allocationBacking :: Parameters w -> Name -> Either String C.Value
allocationBacking locals name@(Written _ role) =
  case allocationSources locals (Role role) of
      value:_ -> Right value
      [] -> at name "expected an allocation owner"

-- The same named role must drive both applicability and actual placement.
destination :: Parameters w -> Result (Head w) -> Name -> Either String (Owner (Head w), Maybe C.Value)
destination locals result' name@(Written _ role)
  | role == "here", Map.notMember role locals = pure (Lexical, Nothing)
  | otherwise = (Role role,) . Just <$> backing locals result' name

bindPointer :: Scope w -> Parameters w -> Result (Head w) -> RefBinding -> Expr -> Maybe (Name, Name)
            -> Either String (Parameters w, C.Statement)
bindPointer scope locals output (RefBinding name@(Written _ key) ro ty roleName@(Written _ expected)) rhs placement = do
  unless (Map.notMember key locals) (at name "unsupported shadowing")
  unless (expected /= "here" || Map.notMember expected locals)
    (at roleName "shadowed lexical owner")
  let slot = Map.size locals
      owner = pointerOwner expected
      -- A pointer local in the result destination keeps its controller
      -- and the enclosing placement grant even in a nested full scope.
      placed = destinationRole output == Just expected
      grant = if placed then CanAllocate else authorityIn locals owner
      bind kind code =
        let ref = case code of
              C.Let{} -> C.Slot slot
              _ -> C.Local slot
        in pure (Map.insert key (Loan kind owner ref) locals, code)
  case rhs of
    Absent _ role -> checkAbsentOwner owner role
    _ -> pure ()
  case (rhs, placement) of
    (Absent{}, Nothing)
      | Just (label,r,WritableTarget) <- abstractProduct output, Written _ t <- ty
      , t == label, r == expected, Nothing <- ro ->
          bind (AbstractPointer label) (C.Let slot C.Unselected)
    (Absent{}, Nothing) -> do
      h <- lookupName scope ty
      unless (storedTarget scope h || (isJust ro && isJust (arrayKey scope h))) (at ty "unsupported pointer target")
      empty <- if placed
        then pure (C.Empty (Just C.Destination))
        else absentProduct locals roleName
      bind (ProductPointer h (targetAccess ro) grant) (C.Let slot empty)
    (Call callee inputs, Just (target@(Written _ role), label)) -> do
      unless (expected == role) (at target "wrong result owner")
      dest <- backing locals output target
      (inv, result') <- freeCall scope locals callee inputs (Just (Placement (Role role) label dest))
      case result' of
        PlacedPointer h access _ | isJust ro || access == WritableTarget, lookupName scope ty == Right h ->
          bind (ProductPointer h (targetAccess ro) grant) (C.Let slot (C.Called inv))
        Nullable array _ | isJust ro, arrayType scope ty == Just array ->
          bind (Pointer array) (C.Let slot (C.Called inv))
        _ -> at callee "wrong nullable result"
    (_, Nothing) -> do
      h <- lookupName scope ty
      Loan kind source value <- operand scope locals rhs
      unless (source == owner && suppliesPointer h (targetAccess ro) kind)
        (at name "wrong product pointer")
      bind (ProductPointer h (targetAccess ro) grant) (C.Let slot value)
    _ -> at name "expected a placed call"

-- A nullable slot can weaken access and accept a required target. Its
-- controller survives an absent value, independently of any placement grant.
suppliesPointer :: Eq h => h -> Access -> Kind h -> Bool
suppliesPointer h access kind = case kind of
  ProductLoan k offered _ -> accepts k offered
  ProductPointer k offered _ -> accepts k offered
  _ -> False
  where accepts k offered = h == k && (access == ReadonlyTarget || offered == WritableTarget)

ownerDescriptor :: Kind h -> Bool
ownerDescriptor ProductLoan{} = True
ownerDescriptor ProductPointer{} = True
ownerDescriptor ArrayLoan{} = True
ownerDescriptor _ = False

pointerOwner :: ByteString -> Owner h
pointerOwner "here" = Lexical
pointerOwner role = Role role

targetAccess :: Maybe Name -> Access
targetAccess ro = if isJust ro then ReadonlyTarget else WritableTarget

rebind :: Scope w -> Parameters w -> Result (Head w) -> Name -> Expr -> Either String C.Statement
rebind scope locals output name expr = do
  Loan kind owner dest <- loan scope locals (Local name)
  let wrong = at name "wrong pointer assignment"
  case (kind,expr) of
    (AbstractPointer _, Absent _ _) -> pure (C.Select dest Nothing)
    (AbstractPointer _, Call (Written _ key) (Written _ []))
      | Just (Loan (HereReader WritableTarget) role producer) <- Map.lookup key locals
      , role == owner -> pure (C.Select dest (Just (C.ReadHere producer [])))
    (ProductLoan h access _, _) | C.Slot{} <- dest ->
      C.Rebind dest . Just <$> productInput scope locals h access owner expr
    (ProductPointer{}, Absent _ role) -> do
      checkAbsentOwner owner role
      pure (C.Rebind dest Nothing)
    (ProductPointer h _ _, Make ty (Just role) fields)
      | lookupName scope ty == Right h -> do
          (target, storage) <- destination locals output role
          unless (target == owner) wrong
          -- Retain the old binding until the initializer has finished.
          C.Rebind dest . Just <$> newRecord scope locals target storage h ty fields
    (ProductPointer h access _, _) -> do
      Loan source origin value <- case expr of
        PlacedInput receiver callee args role@(Written _ key) label -> do
          storage <- backing locals output role
          nestedCall scope locals (Role key) storage receiver callee args label
        _ -> operand scope locals expr
      let compatible = case source of
            ArrayLoan array _ _ -> access == ReadonlyTarget && arrayKey scope h == Just array
            _ -> suppliesPointer h access source
      unless (owner == origin && compatible) wrong
      pure (C.Rebind dest (Just value))
    _ -> wrong

presence :: Scope w -> Parameters w -> Written Expr -> Loan w -> CasePattern
             -> Either String (Parameters w, C.Value, Maybe Int)
presence scope locals subject (Loan kind owner value) binding =
  case binding of
    Fallback -> case kind of
      ProductPointer{} -> pure (locals,value,Nothing)
      Pointer{} -> pure (locals,value,Nothing)
      _ -> at subject "expected a nullable subject"
    Bind (RefBinding name@(Written _ key) ro ty (Written _ role)) -> do
      unless (Map.notMember key locals && owner == pointerOwner role) (at name "invalid presence binding")
      let slot = Map.size locals
          bind target = pure (Map.insert key (Loan target owner (C.Local slot)) locals, value, Just slot)
      case kind of
        AbstractPointer label | Written _ t <- ty, t == label, Nothing <- ro ->
          pure (Map.insert key (Loan AbstractLoan owner (C.Local slot)) locals, C.OptionalTarget value, Just slot)
        Pointer array | isJust ro, arrayType scope ty == Just array -> bind (ArrayLoan array ReadonlyTarget (authorityIn locals owner))
        ProductPointer h _ _ | lookupName scope ty == Right h, suppliesPointer h (targetAccess ro) kind ->
          let loan' = requiredLoan scope locals owner (targetAccess ro) h (C.Local slot)
          in pure (Map.insert key loan' locals, value, Just slot)
        _ -> at name "wrong presence arm"
    _ -> at subject "unsupported presence arm"

returnNull :: Parameters w -> Result (Head w) -> Name -> Either String C.Statement
returnNull _ (PlacedPointer _ _ key) (Written _ role) | key == role = pure C.ReturnNull
returnNull _ (Nullable _ key) (Written _ role) | key == role = pure C.ReturnNull
returnNull locals (Existing _ _ owner) name@(Written _ role)
  | owner == Role role = C.ReturnLoan <$> absentProduct locals name
returnNull _ _ name = at name "wrong absent result owner"

-- A null link retains its controller but needs no allocation permission.
checkAbsentOwner :: Owner (Head w) -> Maybe Name -> Either String ()
checkAbsentOwner _ Nothing = pure ()
checkAbsentOwner owner (Just name@(Written _ role)) =
  unless (owner == pointerOwner role) (at name "unsupported null owner")

absentProduct :: Parameters w -> Name -> Either String C.Value
absentProduct _ (Written _ "here") = pure (C.Empty Nothing)
absentProduct locals name = C.Empty . Just <$> borrowedBacking locals name

borrowedBacking :: Parameters w -> Name -> Either String C.Value
borrowedBacking locals name@(Written _ role) =
  case [v | Loan kind source v <- Map.elems locals, ownerDescriptor kind, Role role == source] of
    value:_ -> pure (C.BackingOf value)
    [] -> at name "expected a borrowed owner"

onceEach :: Name -> Int -> [Initial] -> Either String ()
onceEach ty count fields = do
  let labels = [label | Initial (Written _ label) _ _ <- fields]
  unless (length labels == count && Set.size (Set.fromList labels) == count)
    (at ty "expected one initializer per member")

layoutOf :: Scope w -> Head w -> Name -> Either String (L.Layout w)
layoutOf scope target name = do
  layout@(L.Layout _ _ fields) <- maybe (at name "unsupported record layout") Right (L.layout scope target)
  let stored (L.Field key _ _ _) = null (familyMethods scope target (Just ("@" <> key)))
  unless (all stored fields) (at name "conflicting field and accessor")
  pure layout

fieldAt :: [L.Field w] -> Name -> Either String (L.Field w)
fieldAt members name@(Written _ label) = case [f | f@(L.Field key _ _ _) <- members, key == label] of
  [field] -> pure field
  _ -> at name "unknown or unsupported field"

storedTarget :: Scope w -> Head w -> Bool
storedTarget scope h = isJust (L.layout scope h) || isJust (L.variants scope h)

storedVariants :: Scope w -> Written a -> Head w
               -> Either String (C.Measure,C.Measure,[(ByteString,[L.Field w])])
storedVariants scope site parent =
  maybe (at site "unsupported stored alternatives") pure (L.variants scope parent)

bindRecord :: Scope w -> Parameters w -> Result (Head w) -> Name -> Name -> Maybe Name -> [Initial]
           -> Either String (Parameters w, C.Statement)
bindRecord scope locals output dest@(Written _ key) ty location fields = do
  unless (Map.notMember key locals) (at dest "unsupported shadowing")
  (owner, storage) <- maybe (pure (Lexical, Nothing)) (destination locals output) location
  (target,value) <- makeProduct scope locals owner storage ty fields
  let n = Map.size locals
      record = Loan (ProductLoan target WritableTarget CanAllocate) owner (C.Slot n)
  pure (Map.insert key record locals, C.Let n value)

makeProduct :: Scope w -> Parameters w -> Owner (Head w) -> Maybe C.Value -> Name -> [Initial]
            -> Either String (Head w, C.Value)
makeProduct scope locals owner storage ty fields =
  case alternativeOf scope ty of
    Right (parent,label) -> do
      (size,alignment,modes) <- storedVariants scope ty parent
      (i,members) <- maybe (at ty "unknown alternative") pure (Map.lookup label (numbered modes))
      onceEach ty (length members) fields
      writes <- traverse (writeField scope locals owner storage members True) fields
      let tag = C.Write C.Octet (C.Measure 0 0) (C.EnumCode (fromIntegral i))
      pure (parent,C.New storage size alignment (tag:writes))
    Left _ -> do
      h <- lookupName scope ty
      (h,) <$> newRecord scope locals owner storage h ty fields

newRecord :: Scope w -> Parameters w -> Owner (Head w) -> Maybe C.Value -> Head w -> Name -> [Initial]
          -> Either String C.Value
newRecord scope locals owner storage target ty fields = do
  L.Layout size alignment members <- layoutOf scope target ty
  onceEach ty (length members) fields
  writes <- traverse (writeField scope locals owner storage members True) fields
  pure (C.New storage size alignment writes)

setField :: Scope w -> Parameters w -> Expr -> Initial -> Either String C.Statement
setField scope locals expr field@(Initial dest transfer rhs) = do
  Loan kind owner base <- fieldReceiver scope locals expr
  case kind of
    WordProduct _ fields
      | AssignValue <- transfer, Local{} <- expr, Written _ label <- dest
      , Just (i,target) <- Map.lookup label (numbered fields) ->
          C.Change (C.SlotAt base i) <$> scalarInput scope locals (storedScalar target C.WordCell) rhs
    ProductLoan target WritableTarget _ -> do
      L.Layout _ _ members <- layoutOf scope target dest
      -- The selected location is saved before the RHS. Even a null
      -- assignment takes its controller from that same selection.
      C.Update base <$> writeField scope locals owner (Just C.UpdateOwner) members False field
    _ -> at dest "expected a writable record"

writeField :: Scope w -> Parameters w -> Owner (Head w) -> Maybe C.Value -> [L.Field w] -> Bool -> Initial
           -> Either String C.Write
writeField scope locals owner storage members initializing (Initial name transfer expr) = do
  L.Field _ slot shape pos <- fieldAt members name
  case shape of
    L.Embedded (L.Layout _ _ child)
      | initializing, Inline h <- slot, AssignValue <- transfer, Make ty Nothing fields <- expr
      , lookupName scope ty == Right h -> do
          onceEach ty (length child) fields
          C.Embed pos <$> traverse (writeField scope locals owner storage child True) fields
      -- An update, like an initializer, copies the whole value before
      -- writing its first word. The receiver can alias the source.
      | Inline h <- slot, AssignValue <- transfer -> do
          fields <- maybe (at name "unsupported inline value") pure (wordMembers child)
          source <- operand scope locals expr
          saved <- wordSnapshot scope name h fields source
          pure (C.EmbedWords pos [location | L.Field _ _ _ location <- child] saved)
      | otherwise -> at name "unsupported embedded write"
    L.Direct cell -> C.Write cell pos <$> direct slot cell
  where
    direct slot cell = do
      let wrong = at name "unsupported field assignment"
          check accepted = do
            -- A result-only role need not appear among the inputs.
            -- The enclosing construction already selected its backing.
            Loan ty source value <- case expr of
              PlacedInput receiver callee args (Written _ key) label
                | initializing, Role key == owner, Just arena <- storage ->
                    nestedCall scope locals owner arena receiver callee args label
              _ -> operand scope locals expr
            unless (accepted ty source) wrong
            pure value
          links h access kind = case kind of
            ProductPointer{} | PointerSlot{} <- slot -> suppliesPointer h access kind
            ProductLoan{} -> suppliesPointer h access kind
            ArrayLoan (ArrayType k _ _) _ _ -> h == k && access == ReadonlyTarget
            _ -> False
      case (slot, transfer, expr) of
        (Inline h, AssignValue, _) -> do
          let expected = storedScalar h cell
          Loan kind _ value <- contextual expected =<< argument scope locals expr
          unless (kind == expected) wrong
          pure value
        (PointerSlot{}, AssignLink, Absent _ role) -> do
          checkAbsentOwner owner role
          pure (C.Empty storage)
        (link, AssignLink, Make ty (Just (Written _ role)) fields)
          | Role role == owner, initializing || authorityIn locals owner == CanAllocate -> do
              (h,value) <- makeProduct scope locals owner storage ty fields
              case link of
                RefSlot binding _ k | h == k && (initializing || binding == Rebindable) -> pure value
                PointerSlot _ k | h == k -> pure value
                _ -> wrong
        (PointerSlot access h, AssignLink, _) -> check $ \ty source ->
          source == owner && links h access ty
        (RefSlot binding access h, AssignLink, _) | initializing || binding == Rebindable ->
          check $ \ty source -> source == owner && links h access ty
        _ -> wrong
