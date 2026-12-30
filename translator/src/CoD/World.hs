{-# LANGUAGE DeriveAnyClass, RoleAnnotations, RankNTypes, NoPolyKinds #-}
-- Formation is the only crossing between interpretations. Each admission
-- reconnects keys in a fresh scope, including heads inside method headers.
module CoD.World
  ( Scope, Head, Entity(Builtin), Intrinsic(..), Part(..), Method, SlotType(..)
  , at, lookupName, builtinType, contributions, formClosure, Unit, withUnit
  , isFamily, symbolBinding, methodHeader, selectedLink, Interpretation(..), interpretation
  ) where

import CoD.Body (Item(..), readBody)
import CoD.Contract
import qualified CoD.Cpp as C
import CoD.Declaration
import CoD.Header
import CoD.Sources
import Control.Applicative (optional, (<|>))
import Control.DeepSeq (NFData, force)
import Control.Monad (foldM, unless)
import Data.Bifunctor (first)
import Data.ByteString (ByteString)
import qualified Data.ByteString as B
import Data.Graph (SCC(..), stronglyConnComp)
import Data.List (isPrefixOf, union)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe, isJust)
import Data.Set (Set)
import qualified Data.Set as Set
import GHC.Generics (Generic)
import System.FilePath (takeFileName, takeDirectory, addTrailingPathSeparator)
import Text.Megaparsec (parseMaybe, sepBy1, setOffset)

-- A loose-source build has no package UUIDs. These keys last one read.
-- Aliasing never changes the original filename, category or spelling.
data Origin = Origin Source ByteString deriving (Eq, Ord, Generic, NFData)
data Intrinsic = ProcessExit | Arguments | Equal | Greater | AtMost
               | Less | AtLeast | Plus | Minus | Times | Divide | Remainder
               | IOException | Utf8Storage | AppendUtf8 | AppendSpan
               | DecodeUtf8 | Utf8Size | Utf8Byte | Utf8Slice
               | UInt64 | StringType deriving (Eq, Ord, Generic, NFData)
data Entity r = Builtin Intrinsic | Family r | NominalType r | Slot r
              | SymbolHead r | Variant (Entity r) ByteString
              deriving (Eq, Ord, Functor, Generic, NFData)
type Key = Entity Origin

-- The stamp is nominal even though there is no runtime world identifier.
-- Neither local constructor is available to checking or emission.
type role Local nominal
data Local w = Local !Origin deriving (Eq, Ord)
type Head w = Entity (Local w)
type role Method nominal
data Method w = Method !C.Link deriving (Eq, Ord)

isFamily :: Head w -> Bool
isFamily Family{} = True
isFamily _ = False

symbolBinding :: Head w -> Maybe C.Binding
symbolBinding (SymbolHead (Local (Origin source name))) = Just (C.Binding source name)
symbolBinding _ = Nothing

selectedLink :: Method w -> C.Link
selectedLink (Method link) = link

data SlotType h = PointerSlot Access h | FixedRef Access h | Inline h
  deriving (Eq, Functor, Generic, NFData)
data Part h m = Free m | Member ByteString m | Constructor m
              | Parent h | ModeName ByteString | BuilderStorage
              | RequiredRoot ByteString h | ProductFields [(ByteString, SlotType h)]
              | ByteEnum [ByteString] | NativeHandle | OwnsHandle h | WordBrand | ByteArray h
              deriving (Eq, Functor, Foldable, Traversable, Generic, NFData)

-- Explicitly reconnect every head-bearing edge. The second argument maps
-- method connections, including the declaring signature for each overload.
connect :: (h -> k) -> (m -> n) -> Part h m -> Part k n
connect f g part = case part of
  Free m -> Free (g m)
  Member name m -> Member name (g m)
  Constructor m -> Constructor (g m)
  Parent h -> Parent (f h)
  ModeName n -> ModeName n
  BuilderStorage -> BuilderStorage
  RequiredRoot n h -> RequiredRoot n (f h)
  ProductFields fields -> ProductFields [(name, fmap f slot) | (name,slot) <- fields]
  ByteEnum names' -> ByteEnum names'
  NativeHandle -> NativeHandle
  OwnsHandle h -> OwnsHandle (f h)
  WordBrand -> WordBrand
  ByteArray h -> ByteArray (f h)

type Contribution w = Part (Head w) (Method w)
type Names w = Map ByteString (Head w)
type Facts w = Map (Head w) [Contribution w]
type Headers w = Map (Method w) (Either String (Signature (Head w)))

-- The payload of Verbatim is a resolved local read view. Only formation
-- knows the direct path. A symbol's contract has no family interpretation.
data Interpretation a = Elaborated a | Verbatim Source a
data Contents w = Defined (Interpretation [Contribution w]) | SymbolContract [Contribution w]
data Scope w = Scope (Names w) (Map (Head w) (Contents w)) (Headers w)

interpretation :: Scope w -> Head w -> Maybe (Interpretation [Contribution w])
interpretation (Scope _ views _) key = case Map.lookup key views of
  Just (Defined view) -> Just view
  _ -> Nothing

contributions :: Scope w -> Head w -> [Contribution w]
contributions (Scope _ views _) key = case Map.lookup key views of
  Just (SymbolContract fields) -> fields
  Just (Defined (Elaborated fields)) -> fields
  Just (Defined (Verbatim _ fields)) -> fields
  Nothing -> []

methodHeader :: Scope w -> Method w -> Either String (Signature (Head w))
methodHeader (Scope _ _ table) method =
  Map.findWithDefault (Left "missing method header") method table

-- A method's defining key and its body in the declaring interpretation
-- have different jobs. Unsupported headers still travel with the family.
data FamilyKey = Named Key | OnType Key ByteString | Acquisition Key
  deriving (Eq, Generic, NFData)
data DefinitionKey = DefinitionKey Source FamilyKey [Pattern Key]
  deriving (Eq, Generic, NFData)
data PublishedMethod = PublishedMethod (Maybe DefinitionKey) C.Link (Either String (Signature Key))
  deriving (Eq, Generic, NFData)
data Offer = Offer Key (Maybe Source) [Part Key PublishedMethod] deriving (Eq, Generic, NFData)
type Offers = Map ByteString Offer
data Exports = Exports Offers Offers deriving (Generic, NFData)
type PublicationMap = Map Source Exports

-- Open one existential for an entire check. A second opening introduces
-- a distinct rigid parameter even for a second visit to the same source.
data Unit = forall w. Unit Source Revision (Scope w) [Item] [(Method w, Definition)]
withUnit :: Unit -> (forall w. Source -> Revision -> Scope w -> [Item] -> [(Method w, Definition)] -> a) -> a
withUnit (Unit src rev scope items defs) check = check src rev scope items defs

type ReadHeader = forall w. Scope w -> Definition -> Either String (Signature (Head w))

formClosure :: ReadHeader -> Closure -> Either String [Unit]
formClosure headerOf files = do
  units <- Map.traverseWithKey (\key rev -> (rev,) <$> readBody key rev) files
  let order = stronglyConnComp
        [((key, rev, items), key, [dep | (_, File dep) <- requests (syntax rev)])
        | (key, (rev, items)) <- Map.toList units]
  (_, completed) <- foldM assemble (Map.empty, []) order
  pure (reverse completed)
  where
    assemble _ (CyclicSCC _) = Left "unsupported dependency cycle"
    assemble (published, done) (AcyclicSCC (source, rev, items)) = do
      (unit, visible) <- first ((physical "" source ++ ": ") ++)
        (form headerOf published source rev items)
      -- No suspended access to this interpretation in the publication.
      let detached = force visible
      detached `seq` pure (Map.insert source detached published, unit : done)

at :: Written a -> String -> Either String b
at (Written site _) message = Left (show site ++ ": " ++ message)

lookupName :: Scope w -> Name -> Either String (Head w)
lookupName (Scope names _ _) name@(Written _ key) =
  maybe (at name ("unknown or unsupported name " ++ show key)) Right (Map.lookup key names)

-- A user-defined nominal with a builtin spelling must not acquire
-- the builtin representation. String can already carry extensions.
builtinType :: Scope w -> Name -> Bool
builtinType (Scope table _ _) (Written _ name) = case Map.lookup name table of
  Nothing -> True
  Just (Builtin StringType) -> name == "String"
  Just (Builtin UInt64) -> name == "UInt64"
  _ -> False

bind :: Names w -> Name -> Head w -> Either String (Names w)
bind names name@(Written _ key) value = case Map.lookup key names of
  Just previous | previous /= value -> at name ("conflicting bindings for " ++ show key)
  _ -> Right (Map.insert key value names)

builtins :: [(ByteString, Intrinsic)] -> Exports
builtins rows = Exports (Map.fromList [(name, Offer (Builtin key) Nothing []) | (name, key) <- rows]) Map.empty

provider :: PublicationMap -> Name -> Provider -> Either String Exports
provider _ _ (Catalog "std:text-storage") = Right $ builtins
  [("Utf8BuilderStorage", Utf8Storage), ("append_utf8", AppendUtf8)
  ,("try_append_utf8_span", AppendSpan), ("try_decode_utf8", DecodeUtf8)
  ,("utf8_size", Utf8Size), ("utf8_byte", Utf8Byte), ("utf8_slice", Utf8Slice)]
provider _ _ (Catalog "std:exceptions") = Right (builtins [("IOException", IOException)])
provider published _ (File source) | Just scope <- Map.lookup source published = Right scope
provider _ path _ = at path "unsupported provider"

-- The parent exception needs both the written relative request and
-- the resolved directory. A sibling with a common prefix is outside.
parentRequest :: Source -> Name -> Provider -> Bool
parentRequest (Source root file) (Written _ path) (File (Source other child)) =
  root == other && takeFileName file == "__modu__.cod" && "./" `B.isPrefixOf` path &&
  (directory == "." || addTrailingPathSeparator directory `isPrefixOf` child)
  where directory = takeDirectory file
parentRequest _ _ _ = False

catalog :: Source -> Header a -> [Item] -> Either String (Names w)
catalog source h items = case source of
  Source Bundled "os/__modu__.cod" -> case (h, items) of
    (Header Nothing Nothing [] [] _, []) ->
      Right (Map.fromList [("exit", Builtin ProcessExit), ("argv", Builtin Arguments)])
    _ -> Left "unsupported host declarations"
  Source Bundled "cod/operators/__modu__.cod" -> case (h, items) of
    (Header Nothing Nothing rows [] _, []) -> Map.fromList <$> traverse row rows
    _ -> Left "unsupported operator declarations"
  _ -> case h of
    Header _ Nothing [] _ _ -> Right Map.empty
    Header _ (Just (Written _ [])) [] _ _ -> Right Map.empty
    _ -> Left "unsupported defaults or fixities"
  where
    row (Fixity (Written _ side) (Written _ rank) name@(Written _ op)) =
      case lookup op operators of
        Just (n, identity) | side == "left" && rank == n -> Right (op, Builtin identity)
        _ -> at name "unsupported operator declaration"
    operators =
      [("(==)", (1200, Equal)), ("(>)", (1300, Greater)), ("(<=)", (1300, AtMost))
      ,("(<)", (1300, Less)), ("(>=)", (1300, AtLeast)), ("(+)", (1500, Plus))
      ,("(-)", (1500, Minus)), ("(*)", (1600, Times)), ("(/)", (1600, Divide))
      ,("(%)", (1600, Remainder))]

data Formation w = Formation
  { origin :: Source
  , names :: Names w, visible :: Names w, extensible :: Set ByteString
  , facts :: Facts w, shared :: Facts w, forwarded :: Offers
  , direct :: Map (Head w) (Maybe Source)
  , received :: Headers w
  }

-- Preserve the first occurrence of each admitted fact, in particular
-- each parent. A second, different target requires local elaboration.
admit :: Head w -> Maybe Source -> [Part Key PublishedMethod] -> Formation w -> Formation w
admit key destination contents state = state
  { facts = join (facts state), shared = join (shared state)
  , direct = Map.insertWith unique key destination (direct state)
  , received = Map.union (received state) (Map.fromList signatures) }
  where
    unique a b = if a == b then a else Nothing
    join = Map.insertWith (flip union) key (map (connect (fmap Local) restore) contents)
    restore (PublishedMethod _ link _) = Method link
    signatures = [(Method link, fmap (fmap (fmap Local)) sig)
                 | part <- contents, PublishedMethod _ link sig <- foldr (:) [] part]

-- Selective member lists in the compiler inputs introduce sum modes.
-- An ordinary alias of the type also sees its full admitted view.
receive :: Source -> PublicationMap -> Formation w -> (Request, Provider) -> Either String (Formation w)
receive caller published initial (Request (Written _ mode) path selection, source) = do
  Exports public private <- provider published path source
  let choose state (Selector Nothing key@(Written _ text) rename modes) = do
        let offered
              | Map.notMember text public && not ("(" `B.isPrefixOf` text)
              , parentRequest caller path source, ordinaryMode mode = private
              | otherwise = public
        entry@(Offer raw pathTo added) <- maybe (at key ("unavailable selection " ++ show text)) Right
          (Map.lookup text offered)
        let name@(Written _ spelling) = fromMaybe key rename
            headValue = fmap Local raw
            grant = case mode of
              Extend -> Set.insert spelling
              _ -> id
        let introduce table = do
              bound <- bind table name headValue
              let variant acc element@(Written _ label)
                    | ModeName label `elem` added = bind acc element (Variant headValue label)
                    | otherwise = at element "unsupported type selection"
              case modes of
                Nothing -> Right bound
                Just (Written _ elements) -> foldM variant bound elements
        case mode of
          Publish -> do
            entries <- introduce Map.empty
            let forward identity
                  | identity == headValue = entry
                  | otherwise = Offer (portable identity) Nothing []
            output <- mergeOffers (forwarded state) (Map.map forward entries)
            pure state {forwarded = output}
          PublishExtend -> at name "unsupported export import"
          _ -> do
            local <- introduce (names state)
            pure (admit headValue pathTo added state)
              {names = local, extensible = grant (extensible state)}
      choose _ other = at (selected other) "unsupported selector"
      ordinaryMode Use = True
      ordinaryMode Extend = True
      ordinaryMode _ = False
  foldM choose initial $ case selection of
    Single one -> [one]
    Group (Written _ selectors) -> selectors

mergeOffers :: Offers -> Offers -> Either String Offers
mergeOffers left right = case Map.lookupMin (Map.filter not (Map.intersectionWith (==) left right)) of
  Just (label, _) -> Left ("conflicting published views for " ++ show label)
  Nothing -> Right (Map.union left right)

introduceLocal :: Formation w -> Name -> Head w -> Bool -> Either String (Formation w)
introduceLocal state name@(Written _ spelling) key public = do
  local <- bind (names state) name key
  output <- if public then bind (visible state) name key else pure (visible state)
  pure state { names = local, visible = output, extensible = Set.insert spelling (extensible state) }

add :: Formation w -> Head w -> Bool -> Contribution w -> (Formation w)
add state key public value = state
  { direct = Map.insert key Nothing (direct state)
  , facts = include (facts state)
  , shared = if public then include (shared state) else shared state }
  where include = Map.insertWith (flip union) key [value]

-- Collect type heads first. A forward reference in a method signature
-- needs no layout or body at this point.
declare :: Formation w -> (Int, Item) -> Either String (Formation w)
declare state (_, item) = case item of
  Binding name _ -> introduceLocal state name (Slot (declarationName state name)) False
  Define (Declaration _ public def) -> case def of
    Nominal _ _ Synonym{} -> Right state
    Nominal _ _ (Extension _ Nothing) -> Right state
    Nominal _ name shape -> do
      let key = NominalType (declarationName state name)
      start <- introduceLocal state name key (isJust public)
      let mode acc (Written _ label, _) = add acc key (isJust public) (ModeName label)
      pure $ case shape of
        Sum alternatives' -> foldl mode start alternatives'
        _ -> start
    Symbol _ name _ -> introduceLocal state name (SymbolHead (declarationName state name)) (isJust public)
    _ -> Right state
  _ -> Right state

localHead :: Formation w -> Name -> Either String (Head w)
localHead state name@(Written _ key) = maybe (at name ("unknown or unsupported name " ++ show key)) Right
  (Map.lookup key (names state))

synonym :: Formation w -> (Int, Item) -> Either String (Formation w)
synonym state (_, Define (Declaration _ public (Nominal _ name (Synonym target)))) = do
  key <- localHead state target
  local <- bind (names state) name key
  output <- if isJust public then bind (visible state) name key else pure (visible state)
  pure state {names = local, visible = output}
synonym state _ = Right state

receiverName :: Slice -> Either String Name
receiverName subject@(Written (Site (ByteOffset start) _) bytes) =
  case parseMaybe (setOffset start *> (loan <|> plain)) bytes of
    Just name -> Right name
    _ -> at subject "unsupported receiver"
  where
    loan = punct "(" *> optional (word "const") *> ordinary <* word "in" <* ordinary <* punct ")"
    plain = ordinary <* optional (punct "[" *> ordinary `sepBy1` punct "," <* punct "]")

authorized :: Formation w -> Name -> Either String (Head w)
authorized state name@(Written _ key) = do
  target <- localHead state name
  unless (Set.member key (extensible state)) (at name "missing extension permission")
  pure target

-- This representation only covers a single field of the selected
-- bootstrap storage. It does not equate products with the same layout.
builderStorage :: Formation w -> Slice -> Bool
builderStorage state (Written _ bytes) =
  case parseMaybe field bytes of
    Just ty -> localHead state ty == Right (Builtin Utf8Storage)
    _ -> False
  where
    field = punct "{" *> ordinary *> punct ":" *> ordinary
      <* optional (punct ",") <* punct "}"

contribute :: Formation w -> (Int, Item) -> Either String (Formation w)
contribute state (n, Define (Declaration _ written def)) = case def of
  Routine {receiver = Just subject, routineName = Written _ label} -> do
    name <- receiverName subject
    key <- authorized state name
    pure (add state key public (Member label method))
  Routine {routineName = name@(Written _ label), alternatives = arms} -> do
    start <- if Map.member label (names state) then pure state
             else introduceLocal state name (Family (declarationName state name)) False
    key <- authorized start name
    output <- if public then bind (visible start) name key else pure (visible start)
    let acquisition = isJust (foreignAbi def) && not (isJust (result def))
        fact = if isJust arms || acquisition then Constructor method else Free method
    pure (add (start {visible = output}) key public fact)
  Nominal _ name (Enumeration ty@(Written _ "UInt8") (Written _ body))
    | builtinType local ty, Just (Written _ members@(_:_)) <- parseMaybe (braces ordinary) body
    , length members <= 256 -> do
        key <- localHead state name
        pure (add state key True (ByteEnum [label | Written _ label <- members]))
  -- Link targets by head. No target payload is stored inline here.
  Nominal (Written _ "data") name (Product Nothing (Written _ body))
    | Just (Written _ members@(_:_)) <- parseMaybe (braces fieldType) body
    , Right targets <- traverse resolveField members -> do
        key <- localHead state name
        pure (add state key True (ProductFields targets))
  Nominal (Written _ "region") name (Product Nothing (Written _ body))
    | Just (Written _ [(Written _ label, ty)]) <- parseMaybe (braces root) body -> do
        key <- localHead state name
        target <- localHead state ty
        pure (add state key True (RequiredRoot label target))
  Nominal _ name Handle -> do
    key <- localHead state name
    pure (add state key True NativeHandle)
  Symbol Nothing name (Written _ bytes)
    | Just ty <- parseMaybe (word "own" *> word "handle" *> ordinary) bytes -> do
        key <- localHead state name
        target <- localHead state ty
        pure (add state key True (OwnsHandle target))
  Nominal _ name (Brand ty@(Written _ "UInt64")) | builtinType local ty -> do
    key <- localHead state name
    pure (add state key True WordBrand)
  Nominal _ name (Array (Written _ bytes) ty@(Written _ "UInt8"))
    | builtinType local ty, Just axis <- parseMaybe (punct "[" *> ordinary <* punct "]") bytes
    , Just index <- byteAxis axis -> do
        key <- localHead state name
        pure (add state key True (ByteArray index))
  Nominal _ name (Extension parent fields) -> do
    start <- case name of
      Written _ "UInt64" -> intrinsic name UInt64
      Written _ "String" -> intrinsic name StringType
      _ -> pure state
    key <- authorized start name
    base <- localHead start parent
    let enriched = add start key True (Parent base)
    pure $ case fields of
      Just body | builderStorage start body ->
        add enriched key True BuilderStorage
      _ -> enriched
  _ -> pure state
  where
    local = seal state (received state)
    byteAxis ty@(Written _ "UInt64") | builtinType local ty = Just (Builtin UInt64)
    byteAxis ty
      | Right key <- localHead state ty, WordBrand `elem` contributions local key = Just key
      | otherwise = Nothing
    fieldType = do
      kind <- optional (PointerSlot <$ word "ptr" <|> FixedRef <$ (word "const" *> word "ref"))
      Written _ label <- ordinary <* punct ":"
      slot <- case kind of
        Nothing -> pure Inline
        Just link -> link <$> (ReadonlyTarget <$ word "const" <|> pure WritableTarget)
      (label, slot,) <$> ordinary
    resolveField (label, slot, ty) = (label,) . slot <$> localHead state ty
    root = (,) <$> (word "ref" *> ordinary) <*> (punct ":" *> ordinary)
    method = Method (C.ObjectCode (origin state) n)
    public = isJust written
    intrinsic name@(Written _ spelling) key
      | Map.member spelling (names state) = pure state
      | otherwise = introduceLocal state name (Builtin key) False
contribute state _ = Right state

publish :: Formation w -> (Int, Item) -> Either String (Formation w)
publish state (_, Define (Declaration _ _ (Publication name))) = do
  key <- localHead state name
  output <- bind (visible state) name key
  pure state {visible = output}
publish state _ = Right state

-- An export marks a family, not the individual overload beside it.
-- Compute this view after the last contribution, including when a
-- separate publication precedes the declaration. A public type alone
-- does not publish all its private member families.
publishedFacts :: Formation w -> Head w -> [Contribution w]
publishedFacts state key = filter included completed
  where
    marked = Map.findWithDefault [] key (shared state)
    completed = Map.findWithDefault [] key (facts state)
    labels = Set.fromList [label | Member label _ <- marked]
    constructors = any isConstructor marked
    isConstructor Constructor{} = True
    isConstructor _ = False
    included (Member label _) = Set.member label labels
    included Constructor{} = constructors
    included _ = True

declarationName :: Formation w -> Name -> Local w
declarationName state (Written _ name) = Local (Origin (origin state) name)

portable :: Head w -> Key
portable = fmap (\(Local key) -> key)

seal :: Formation w -> Headers w -> Scope w
seal state = Scope (names state) (Map.mapWithKey finish (facts state))
  where
    finish SymbolHead{} = SymbolContract
    finish key = Defined . case Map.lookup key (direct state) of
      Just (Just path) -> Verbatim path
      _ -> Elaborated

offer :: Formation w -> Scope w -> Head w -> Offer
offer state scope key = Offer original path (map describe published)
  where
    original = portable key
    published = publishedFacts state key
    path = case interpretation scope key of
      Just (Verbatim target full) | full == published -> Just target
      Just (Elaborated full) | full == published -> Just (origin state)
      _ -> Nothing
    describe part = connect portable (detach family) part
      where
        family = case part of
          Member label _ -> OnType original label
          Constructor _ -> Acquisition original
          _ -> Named original
    detach family m@(Method link@(C.ObjectCode file _)) =
      let detached = fmap (fmap portable) (methodHeader scope m)
          defKey = either (const Nothing) (Just . DefinitionKey file family . patterns) detached
      in PublishedMethod defKey link detached

-- Introduce the rigid stamp before processing even the first selector.
fresh :: Source -> Header a -> [Item] -> (forall w. Formation w -> Either String b) -> Either String b
fresh source h items run = do
  heads <- catalog source h items
  run (Formation source heads heads Set.empty Map.empty Map.empty Map.empty Map.empty Map.empty)

form :: ReadHeader -> PublicationMap -> Source -> Revision -> [Item] -> Either String (Unit, Exports)
form headerOf published source rev items = fresh source (syntax rev) items $ \initial -> do
  let numbered = zip [0..] items
  selectedNames <- foldM (receive source published) initial (requests (syntax rev))
  local <- foldM declare selectedNames numbered
  aliases <- foldM synonym local numbered
  complete <- foldM contribute aliases numbered
  final <- foldM publish complete numbered
  let routines = [(Method (C.ObjectCode source n), def)
                 | (n, Define (Declaration _ _ def@Routine{})) <- numbered]
      heads = seal final (received final)
      checked = Map.fromList [(m, headerOf heads def) | (m, def) <- routines]
      scope = seal final (Map.union checked (received final))
      view = Map.map (offer final scope)
      private = Map.filterWithKey eligible (names final)
      eligible name key = Map.notMember name (visible final) && isLocal key
      isLocal (Family (Local (Origin file _))) = file == source
      isLocal (NominalType (Local (Origin file _))) = file == source
      isLocal _ = False
  offered <- mergeOffers (forwarded final) (view (visible final))
  pure (Unit source rev scope items routines, Exports offered (view private))
