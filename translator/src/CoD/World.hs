{-# LANGUAGE DeriveAnyClass, RoleAnnotations, RankNTypes, NoPolyKinds #-}
-- Formation is the only crossing between interpretations. Each admission
-- reconnects keys in a fresh scope, including heads inside method headers.
module CoD.World
  ( Scope, Head, Entity(Builtin), Intrinsic(..), Part(..), Method, SlotType(..), Rebinding(..)
  , at, lookupName, alternativeOf, infixRank, builtinType, contributions, formClosure
  , Unit, withUnit, Body(..), withBodies, inspectUnit, Definitions
  , Storage(..), storageOf
  , isFamily, symbolBinding, procedureBinding, familyLinks, methodHeader, methodThrows, functionLink, selectedLink, memberFamily, familyMethods, Interpretation(..), interpretation
  ) where

import CoD.Body (Item(..), readBody, RefBinding(..), refBinding)
import CoD.Contract
import qualified CoD.Cpp as C
import CoD.Declaration
import CoD.Header
import qualified CoD.Parents as Parents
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
import Data.Text.Encoding (encodeUtf8)
import Text.Megaparsec (between, sepEndBy, parseMaybe, sepBy1, setOffset)

-- A loose-source build has no package UUIDs. These keys last one read.
-- Aliasing never changes the original filename, category or spelling.
data Origin = Origin Source ByteString deriving (Eq, Ord, Generic, NFData)
data Intrinsic = ProcessExit | Arguments | Equal | Greater | AtMost
               | Less | AtLeast | Plus | Minus | Times | Divide | Remainder
               | IOException | Utf8Storage | AppendUtf8 | AppendSpan
               | DecodeUtf8 | Utf8Size | Utf8Byte | Utf8Slice
               | RuneType | BooleanType | UInt8 | Int32Type | UInt64 | StringType deriving (Eq, Ord, Generic, NFData)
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
data Method w = Method !(Contributor (Head w)) deriving (Eq, Ord)

isFamily :: Head w -> Bool
isFamily Family{} = True
isFamily _ = False

symbolBinding :: Head w -> Maybe C.Binding
symbolBinding (SymbolHead (Local (Origin source name))) = Just (C.Binding source name)
symbolBinding _ = Nothing

-- A procedure selector brings both the symbol and its named family.
-- Renames change lookup spelling only.
procedureBinding :: Head w -> Maybe C.Binding
procedureBinding (Family (Local (Origin source name))) | "@" `B.isPrefixOf` name = Just (C.Binding source name)
procedureBinding _ = Nothing

-- Keep the complete admitted family at the use. An ordinary call can
-- still translate when another overload has no executable body.
familyLinks :: Scope w -> Method w -> Either String [C.Link]
familyLinks scope (Method (DefinitionKey _ key _)) = traverse (selectedLink scope) $ case key of
  Named h -> [m | Free m <- contributions scope h]
  OnType h label -> familyMethods scope h (Just label)
  Acquisition h -> familyMethods scope h Nothing
familyLinks _ _ = Left "unsupported required family"

data Rebinding = Fixed | Rebindable deriving (Eq, Generic, NFData)
data SlotType h = PointerSlot Access h | RefSlot Rebinding Access h | Inline h
  deriving (Eq, Functor, Generic, NFData)
data Part h m = Free m | Member ByteString m | Constructor m
              | Choices [(ByteString, [(ByteString, SlotType h)])]
              | Parent h | ModeName ByteString | UnsupportedShape | BuilderStorage
              | PrivateValue ByteString h h
              | BottomHere ByteString h
              | PrivateView ByteString h h [(ByteString,Authority)]
              | ViewFields [ByteString] [(ByteString, Access, ByteString, h)]
              | RequiredRoots [(ByteString, h)] | ProductFields [(ByteString, SlotType h)]
              | ByteEnum [ByteString] | NativeHandle | OwnsHandle h | SymbolBits h | SymbolRef h | WordBrand | ArrayStorage h (Elements h)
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
  Choices modes -> Choices [(name,map (fmap (fmap f)) slots) | (name, slots) <- modes]
  UnsupportedShape -> UnsupportedShape
  BuilderStorage -> BuilderStorage
  PrivateValue name symbolKey target -> PrivateValue name (f symbolKey) (f target)
  ViewFields roles fields -> ViewFields roles (map (fmap f) fields)
  BottomHere name sym -> BottomHere name (f sym)
  PrivateView name sym ty roles -> PrivateView name (f sym) (f ty) roles
  RequiredRoots roots -> RequiredRoots (map (fmap f) roots)
  ProductFields fields -> ProductFields [(name, fmap f slot) | (name,slot) <- fields]
  ByteEnum names' -> ByteEnum names'
  NativeHandle -> NativeHandle
  SymbolBits h -> SymbolBits (f h)
  SymbolRef h -> SymbolRef (f h)
  OwnsHandle h -> OwnsHandle (f h)
  WordBrand -> WordBrand
  ArrayStorage h e -> ArrayStorage (f h) (fmap f e)

type Contribution w = Part (Head w) (Method w)
type Names w = Map ByteString (Head w)
type Facts w = Map (Head w) [Contribution w]
type Headers w = Map (Method w) (Established (Head w))

-- The payload of Verbatim is a resolved local read view. Only formation
-- knows the direct path. A symbol's contract has no family interpretation.
data Interpretation a = Elaborated a | Verbatim Source a deriving Functor
data Contents w = Defined (Interpretation [Contribution w]) | SymbolContract [Contribution w]
newtype Definitions w = Definitions (Map (Head w) (Contents w))

-- The layout projection intentionally has no methods, parent grants or
-- enum labels. In particular a hidden enum can size an inline field
-- without making the enum or any of its values selectable.
data Storage h = WordStorage | EnumStorage | ArrayLayout h (Elements h)
               | RecordStorage [(ByteString, SlotType h)]
  deriving (Eq, Functor, Generic, NFData)
type Layouts h = Map h (Storage h)
data Scope w = Scope (Names w) (Facts w) (Headers w) (Layouts (Head w))

storageOf :: Scope w -> Head w -> Maybe (Storage (Head w))
storageOf (Scope _ _ _ layouts) h = Map.lookup h layouts

interpretation :: Definitions w -> Head w -> Maybe (Interpretation [Contribution w])
interpretation (Definitions views) key = case Map.lookup key views of
  Just (Defined view) -> Just view
  _ -> Nothing

contributions :: Scope w -> Head w -> [Contribution w]
contributions (Scope _ table _ _) key = Map.findWithDefault [] key table

-- The member and constructor families are projections of the complete
-- type view. A changed receiver conservatively elaborates them as well.
membersOf :: Maybe ByteString -> [Contribution w] -> [Method w]
membersOf (Just name) parts = [m | Member n m <- parts, n == name]
membersOf Nothing parts = [m | Constructor m <- parts]

memberFamily :: Definitions w -> Head w -> Maybe ByteString -> Maybe (Interpretation [Method w])
memberFamily defs key label = fmap (membersOf label) <$> interpretation defs key

familyMethods :: Scope w -> Head w -> Maybe ByteString -> [Method w]
familyMethods scope key label = membersOf label (contributions scope key)

-- Only a supported header can establish a method key. An unhandled
-- declaration remains a blocking candidate with its actual site.
data FamilyKey h = Named h | OnType h ByteString | Acquisition h
  deriving (Eq, Ord, Functor, Generic, NFData)
data Contributor h = DefinitionKey Source (FamilyKey h) [Pattern h] | Unsupported Source Site
  deriving (Eq, Ord, Functor, Generic, NFData)
data Established h = Established
  { definitionSite :: Site
  , codeLink :: Maybe C.Link
  , checkedContract :: Either String (Signature h)
  , plainFunction :: Bool
  , declaresFailure :: Bool
  }
  deriving (Eq, Functor, Generic, NFData)
data PublishedMethod = PublishedMethod (Contributor Key) (Established Key)
  deriving (Eq, Generic, NFData)

established :: Scope w -> Method w -> Either String (Established (Head w))
established (Scope _ _ table _) method =
  maybe (Left "missing method header") Right (Map.lookup method table)

methodHeader :: Scope w -> Method w -> Either String (Signature (Head w))
methodHeader scope method = established scope method >>= checkedContract

methodThrows :: Scope w -> Method w -> Either String Bool
methodThrows scope method = declaresFailure <$> established scope method

-- The selected method's callable kind is independent of its C++ ABI.
functionLink :: Scope w -> Method w -> Either String C.Link
functionLink scope method = do
  row <- established scope method
  unless (plainFunction row) (Left "expected a nonthrowing CoD function")
  selectedLink scope method

selectedLink :: Scope w -> Method w -> Either String C.Link
selectedLink scope method = do
  row <- established scope method
  Signature _ _ resultType <- checkedContract row
  unless (isJust resultType) (Left "unsupported selected result")
  maybe (Left "unsupported combination of method interpretations") pure (codeLink row)

data Offer = Offer Key (Maybe Source) (Map Key [Key]) (Layouts Key) [Part Key PublishedMethod] deriving (Eq, Generic, NFData)
type Offers = Map ByteString Offer
data Exports = Exports Offers Offers deriving (Generic, NFData)
type PublicationMap = Map Source Exports

-- Open one existential for an entire check. A second opening introduces
-- a distinct rigid parameter even for a second visit to the same source.
-- The same syntax can have different prepared interpretations. The
-- body always retains its own source positions and lexical spellings.
data Body w = Body Source Revision (Scope w) (Method w) Definition
-- Only formation sees which dependencies preserve an earlier choice
-- and which links carry another receiving interpretation.
data Plan w = Plan (Set (Head w)) (Set C.Link) (Body w)
type Plans w = Map C.Link (Plan w)
data Unit = forall w. Unit Source Revision (Scope w) (Definitions w) [Item] (Plans w)
withUnit :: Unit -> (forall w. Source -> Revision -> Scope w -> [Item] -> [(Method w, Definition)] -> a) -> a
withUnit (Unit src rev scope _ items code) check =
  check src rev scope items [(m, def) | Plan _ _ (Body _ _ _ m def) <- Map.elems code]

withBodies :: Unit -> (forall w. Source -> Scope w -> [Item] -> Map C.Link (Body w) -> a) -> a
withBodies (Unit src _ scope _ items code) check =
  check src scope items (Map.map (\(Plan _ _ body) -> body) code)

-- Publication provenance is observable at formation. The checker gets
-- only the resolved contents through withUnit.
inspectUnit :: Unit -> (forall w. Source -> Scope w -> Definitions w -> a) -> a
inspectUnit (Unit src _ scope defs _ _) inspect = inspect src scope defs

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
        (form headerOf published done source rev items)
      -- No suspended access to this interpretation in the publication.
      let detached = force visible
      detached `seq` pure (Map.insert source detached published, unit : done)

at :: Written a -> String -> Either String b
at (Written site _) message = Left (show site ++ ": " ++ message)

alternativeOf :: Scope w -> Name -> Either String (Head w, ByteString)
alternativeOf scope name = do
  key <- lookupName scope name
  case key of
    Variant parent label -> pure (parent, label)
    _ -> at name "expected a selected alternative"

lookupName :: Scope w -> Name -> Either String (Head w)
lookupName (Scope names _ _ _) name@(Written _ key) =
  maybe (at name ("unknown or unsupported name " ++ show key)) Right (Map.lookup key names)

-- A user-defined nominal with a builtin spelling must not acquire
-- the builtin representation. String can already carry extensions.
builtinType :: Scope w -> Name -> Bool
builtinType (Scope table _ _ _) (Written _ name) = case Map.lookup name table of
  Nothing -> True
  Just (Builtin StringType) -> name == "String"
  Just (Builtin UInt64) -> name == "UInt64"
  _ -> False

bind :: Names w -> Name -> Head w -> Either String (Names w)
bind names name@(Written _ key) value = case Map.lookup key names of
  Just previous | previous /= value -> at name ("conflicting bindings for " ++ show key)
  _ -> Right (Map.insert key value names)

builtins :: [(ByteString, Intrinsic)] -> Exports
builtins rows = Exports (Map.fromList [(name, Offer (Builtin key) Nothing Map.empty Map.empty []) | (name, key) <- rows]) Map.empty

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

-- Only these verified left-associative declarations are admitted. Reuse
-- their rank by formed head, including after renaming and forwarding.
infixRank :: Head w -> Maybe Int
infixRank (Builtin key) = lookup key [(op, rank) | (_, (rank, op)) <- operators]
infixRank _ = Nothing

operators :: [(ByteString, (Int, Intrinsic))]
operators =
  [("(==)", (1200, Equal)), ("(>)", (1300, Greater)), ("(<=)", (1300, AtMost))
  ,("(<)", (1300, Less)), ("(>=)", (1300, AtLeast)), ("(+)", (1500, Plus))
  ,("(-)", (1500, Minus)), ("(*)", (1600, Times)), ("(/)", (1600, Divide))
  ,("(%)", (1600, Remainder))]

data Formation w = Formation
  { origin :: Source
  , names :: Names w, visible :: Names w, extensible :: Set ByteString
  , facts :: Facts w, shared :: Facts w, forwarded :: Offers
  , direct :: Map (Head w) (Maybe (Source, Map (Head w) [Head w]))
  , layouts :: Layouts (Head w)
  , inputs :: Parents.Inputs (Head w)
  , ordered :: Map (Head w) [Head w]
  , headers :: Headers w, bodies :: [(Method w, Definition)]
  , imported :: Set (Method w), preserved :: Set (Head w)
  }

-- Preserve the first occurrence of each admitted fact, in particular
-- each parent. A second, different target requires local elaboration.
admit :: Site -> Head w -> Offer -> Formation w -> Either String (Formation w)
admit site key (Offer _ destination ancestry storage contents) state = do
  let reconnect = fmap Local
      parents = Map.fromList [(reconnect k, map reconnect ps) | (k,ps) <- Map.toList ancestry]
      required = Map.fromList [(reconnect k, fmap reconnect shape) | (k,shape) <- Map.toList storage]
  unless (and (Map.intersectionWith (==) required (layouts state)))
    (Left "conflicting field representations")
  table <- foldM register (headers state)
    [method | part <- contents, method <- foldr (:) [] part]
  pure state
    { facts = join (facts state), shared = join (shared state)
    , direct = Map.insertWith unique key ((,parents) <$> destination) (direct state)
    , layouts = Map.union required (layouts state)
    , inputs = Map.foldlWithKey' addList (inputs state) parents
    , headers = table }
  where
    addList acc child parents = Parents.add site child parents acc
    unique a b = if a == b then a else Nothing
    join = Map.insertWith (flip union) key (map (connect (fmap Local) restore) contents)
    restore (PublishedMethod contributor _) = Method (fmap (fmap Local) contributor)
    register table entry@(PublishedMethod _ checked) =
      let m = restore entry
          local = fmap (fmap Local) checked
          withoutLink row = row {codeLink = Nothing}
      in case Map.lookup m table of
        Just previous
          | withoutLink previous /= withoutLink local -> Left "conflicting method contracts"
          -- Do not discard an overload or prefer a path. If the method
          -- wins, two incompatible body interpretations block emission.
          | codeLink previous /= codeLink local -> Right (Map.insert m (withoutLink local) table)
        _ -> Right (Map.insert m local table)

-- Selective member lists in the compiler inputs introduce sum modes.
-- An ordinary alias of the type also sees its full admitted view.
receive :: Source -> PublicationMap -> Formation w -> (Request, Provider) -> Either String (Formation w)
receive caller published initial (Request (Written _ mode) path selection, source) = do
  Exports public private <- provider published path source
  let choose state (Selector marker key@(Written site text) rename modes) = do
        let offered
              | Map.notMember text public && not ("(" `B.isPrefixOf` text)
              , parentRequest caller path source, ordinaryMode mode = private
              | otherwise = public
        entry@(Offer raw _ _ _ added) <- maybe (at key ("unavailable selection " ++ show text)) Right
          (Map.lookup text offered)
        case (marker, raw) of
          (Nothing, _) -> pure ()
          (Just (Written _ "var"), SymbolHead{}) -> pure ()
          (Just (Written _ "proc"), Family{}) -> pure ()
          _ -> at key "unsupported symbolic selection"
        let name@(Written _ spelling) = fromMaybe key rename
            headValue = fmap Local raw
            adapt = case mode of
              Extend -> True
              PublishExtend -> True
              _ -> False
            grant = if adapt then Set.insert spelling else id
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
                  | otherwise = Offer (portable identity) Nothing Map.empty Map.empty []
            output <- mergeOffers (forwarded state) (Map.map forward entries)
            pure state {forwarded = output}
          _ -> do
            local <- introduce (names state)
            output <- case mode of
              PublishExtend -> introduce (visible state)
              _ -> pure (visible state)
            received <- admit site headValue entry state
              {names = local, visible = output, extensible = grant (extensible state)}
            let selectedMethods = Set.fromList
                  [Method (fmap (fmap Local) contributor)
                  | part <- added, PublishedMethod contributor _ <- foldr (:) [] part]
            pure $ if adapt
              then received {imported = Set.union selectedMethods (imported state)}
              else received {preserved = Set.insert headValue (preserved state)}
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
  pure state { names = local, visible = output, extensible = Set.insert spelling (extensible state)
             , facts = Map.insertWith (++) key [] (facts state) }

add :: Formation w -> Head w -> Bool -> Contribution w -> (Formation w)
add state key public value = state
  { direct = Map.insert key Nothing (direct state)
  , facts = include (facts state)
  , shared = if public then include (shared state) else shared state }
  where include = Map.insertWith (flip union) key [value]

-- Collect type heads before forming the method headers.
declare :: Formation w -> (Int, Item) -> Either String (Formation w)
declare state (_, item) = case item of
  Binding name _ -> introduceLocal state name (Slot (declarationName state name)) False
  Define (Declaration _ public def) -> case def of
    Nominal _ _ Synonym{} -> Right state
    Nominal _ _ (Extension _ Nothing) -> Right state
    Nominal _ name shape -> do
      let key = NominalType (declarationName state name)
      start <- introduceLocal state name key (isJust public)
      let mode acc (tag@(Written _ label), _) = do
            local <- bind (names acc) tag (Variant key label)
            pure (add acc {names = local} key (isJust public) (ModeName label))
      case shape of
        Sum alternatives' -> foldM mode start alternatives'
        _ -> pure start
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

-- Form the structural heads first. Headers need their actual nominal
-- receivers, builder storage and array axes even on forward references.
routine :: ReadHeader -> Formation w -> (Int, Item) -> Either String (Formation w)
routine headerOf state (n, Define (Declaration _ written def@Routine{})) = do
  let name@(Written site label) = routineName def
      public = isJust written
  (start, key, family, part) <- case receiver def of
    Just subject -> do
      ty <- receiverName subject >>= authorized state
      pure (state, ty, OnType ty label, Member label)
    Nothing -> do
      start <- if Map.member label (names state) then pure state
               else introduceLocal state name (Family (declarationName state name)) False
      key <- authorized start name
      output <- if public then bind (visible start) name key else pure (visible start)
      let acquisition = not (isFamily key) && not (isJust (result def))
          (family, part) = if isJust (alternatives def) || acquisition
                           then (Acquisition key, Constructor) else (Named key, Free)
      pure (start {visible = output}, key, family, part)
  let checked = headerOf (checking start) def
      file = origin state
      contributor = case checked of
        Left _ -> Unsupported file site
        Right sig -> DefinitionKey file family (patterns sig)
      m = Method contributor
      directFunction = case def of
        Routine {flavor = Written _ "func", departure = Nothing, foreignAbi = Nothing, receiver = Nothing} -> True
        _ -> False
      row = Established site (Just (C.ObjectCode file n)) checked directFunction (isJust (departure def))
  unless (Map.notMember m (headers start)) (at name "duplicate method definition")
  pure (add start key public (part m))
    { headers = Map.insert m row (headers start), bodies = (m,def) : bodies start }
routine _ state _ = Right state

data CapMember = PublicExit Name | LocalView Name Name [(ByteString, Authority)]

contribute :: Formation w -> (Int, Item) -> Either String (Formation w)
contribute state (_, Define (Declaration _ _ def)) = case def of
  -- Qualify a direct member by its declaring cap. Only the public
  -- bottom-returning symbol crosses publication in this subset.
  Nominal _ name@(Written _ cap) (Capability parent (Written _ body))
    | Just (Written _ [(Written _ member, ty)]) <- parseMaybe (braces privateValue) body
    , Right key <- localHead state name, Right target <- localHead state ty
    , Right _ <- traverse (localHead state) parent -> do
        let symbolKey = SymbolHead (Local (Origin (origin state) (cap <> "::" <> member)))
        pure (add state key False (PrivateValue member symbolKey target))
    | Just (Written _ entries) <- parseMaybe (braces capMember) body
    , Right key <- localHead state name, Right _ <- traverse (localHead state) parent -> do
        let sym member = SymbolHead (Local (Origin (origin state) (cap <> "::" <> member)))
            addMember acc (PublicExit (Written _ member)) =
              pure (add acc key True (BottomHere member (sym member)))
            addMember acc (LocalView (Written _ member) ty args) = do
              target <- localHead state ty
              pure (add acc key False (PrivateView member (sym member) target args))
        foldM addMember state entries
  Nominal _ name (Enumeration ty@(Written _ "UInt8") (Written _ body))
    | builtinType local ty, Just (Written _ members@(_:_)) <- parseMaybe (braces ordinary) body
    , length members <= 256 -> do
        key <- localHead state name
        pure (add state key True (ByteEnum [label | Written _ label <- members]))
  Nominal (Written _ "view") name (Product (Just (Written _ params)) (Written _ body))
    | Just roles <- parseMaybe viewRoles params
    , Just (Written _ fields@(_:_)) <- parseMaybe (braces (word "const" *> word "ref" *> refBinding)) body
    , Right slots <- traverse (viewSlot roles) fields
    , distinct roles, distinct [label | (label,_,_,_) <- slots] -> do
        key <- localHead state name
        pure (add state key True (ViewFields roles slots))
  -- All alternatives determine the storage shape. Only an explicit
  -- binding in this scope lets a consumer use a particular name.
  Nominal (Written _ "data") name (Sum modes)
    | Just tags <- traverse choice modes -> do
        key <- localHead state name
        pure (add state key True (Choices tags))
  -- Link targets by head. No target payload is stored inline here.
  Nominal (Written _ "data") name (Product Nothing (Written _ body))
    | Just (Written _ members) <- parseMaybe (braces fieldType) body
    , Right targets <- traverse resolveField members -> do
        key <- localHead state name
        pure (add state key True (ProductFields targets))
  Nominal (Written _ "region") name (Product Nothing (Written _ body))
    | Just (Written _ roots@(_:_)) <- parseMaybe (braces root) body -> do
        key <- localHead state name
        targets <- traverse (\(Written _ field, ty) -> (field,) <$> localHead state ty) roots
        pure (add state key True (RequiredRoots targets))
  Nominal _ name Handle -> do
    key <- localHead state name
    pure (add state key True NativeHandle)
  Symbol Nothing name (Written _ bytes)
    | Just ty <- parseMaybe (word "own" *> word "handle" *> ordinary) bytes -> do
        key <- localHead state name
        target <- localHead state ty
        pure (add state key True (OwnsHandle target))
  Symbol _ name (Written _ bytes)
    | Just ty <- parseMaybe ordinary bytes -> do
        key <- localHead state name
        (_,slot) <- resolveField (B.empty, Inline, ty)
        target <- case slot of
          Inline h -> pure h
          _ -> at ty "expected an inline value"
        pure (add state key True (SymbolBits target))
    | Just ty <- parseMaybe (ordinary <* word "in" <* ordinary <* quantifier <* punct "[" <* optional (word "const") <* word "owner" <* ordinary <* punct "]") bytes
    , Right target <- localHead state ty -> do
        key <- localHead state name
        pure (add state key True (SymbolRef target))
  Nominal _ name (Brand ty@(Written _ "UInt64")) | builtinType local ty -> do
    key <- localHead state name
    pure (add state key True WordBrand)
  Nominal _ name (Array (Written _ bytes) ty)
    | Just axis <- parseMaybe (punct "[" *> ordinary <* punct "]") bytes
    , Just index <- arrayAxis axis, Just elements <- arrayElements ty -> do
        key <- localHead state name
        pure (add state key True (ArrayStorage index elements))
  Nominal _ name (Extension parent@(Written site _) fields) -> do
    start <- case name of
      Written _ "UInt64" -> intrinsic name UInt64
      Written _ "String" -> intrinsic name StringType
      _ -> pure state
    key <- authorized start name
    base <- localHead start parent
    let enriched = (add start key True (Parent base))
          { inputs = Parents.add site key [base] (inputs start) }
    pure $ case fields of
      Just body | builderStorage start body ->
        add enriched key True BuilderStorage
      Just _ -> add enriched key True UnsupportedShape
      Nothing -> enriched
  Nominal _ _ Contract -> pure state
  Nominal _ _ Synonym{} -> pure state
  Nominal _ name _ -> do
    key <- localHead state name
    pure (add state key True UnsupportedShape)
  _ -> pure state
  where
    local = checking state
    distinct xs = Set.size (Set.fromList xs) == length xs
    viewRoles = do
      names <- punct "[" *> ((word "owner" *> ordinary) `sepBy1` punct ",") <* punct "]"
      pure [role | Written _ role <- names]
    viewSlot roles (RefBinding (Written _ label) ro ty owner@(Written _ role)) = do
      unless (role `elem` roles) (at owner "undeclared view owner")
      target <- localHead state ty
      pure (label, if isJust ro then ReadonlyTarget else WritableTarget, role, target)
    choice (Written _ tag, Written _ fields) = do
      Written _ members <- parseMaybe (braces fieldType) fields
      (tag,) <$> either (const Nothing) Just (traverse resolveField members)
    arrayElements ty@(Written _ "UInt8") | builtinType local ty = Just Octets
    arrayElements ty
      | Just h <- brand ty = Just (BrandedWords h)
      | Right h <- localHead state ty, any enumeration (contributions local h) = Just (Codes h)
      | Right h <- localHead state ty, any record (contributions local h) = Just (Records h)
      | otherwise = Nothing
    enumeration ByteEnum{} = True
    enumeration _ = False
    record ProductFields{} = True
    record _ = False
    arrayAxis ty@(Written _ "UInt64") | builtinType local ty = Just (Builtin UInt64)
    arrayAxis ty = brand ty
    brand ty
      | Right key <- localHead state ty, WordBrand `elem` contributions local key = Just key
      | otherwise = Nothing
    capMember = privateView <|> do
      member <- word "export" *> word "here" *> symbol
      punct "(" *> punct ")" *> punct "->" *> punct (encodeUtf8 "⊥")
      pure (PublicExit member)
    privateView = do
      member <- word "view" *> symbol
      ty <- punct ":" *> ordinary
      args <- between (punct "[") (punct "]") (ordinary `sepEndBy` punct ",")
      let binder = do
            ro <- optional (word "const")
            Written _ role <- word "owner" *> ordinary
            pure (role, if isJust ro then BorrowOnly else CanAllocate)
      roles <- quantifier *> between (punct "[") (punct "]") (binder `sepEndBy` punct ",")
      let names' = [r | Written _ r <- args]
      unless (distinct (map fst roles) && Set.fromList names' == Set.fromList (map fst roles))
        (fail "unsupported view symbol roles")
      pure (LocalView member ty [(r,grant) | r <- names', Just grant <- [lookup r roles]])
    privateValue = (,) <$> (word "val" *> symbol) <*> (punct ":" *> ordinary)
    fieldType = do
      kind <- optional (PointerSlot <$ word "ptr"
                        <|> RefSlot Fixed <$ (word "const" *> word "ref")
                        <|> RefSlot Rebindable <$ word "ref")
      Written _ label <- ordinary <* punct ":"
      slot <- case kind of
        Nothing -> pure Inline
        Just link -> link <$> (ReadonlyTarget <$ word "const" <|> pure WritableTarget)
      (label, slot,) <$> ordinary
    resolveField (label, slot, ty@(Written _ "Rune"))
      | builtinType local ty = pure (label, slot (Builtin RuneType))
    resolveField (label, slot, ty@(Written _ "bool"))
      | builtinType local ty = pure (label, slot (Builtin BooleanType))
    resolveField (label, slot, ty@(Written _ "UInt8"))
      | builtinType local ty = pure (label, slot (Builtin UInt8))
    resolveField (label, slot, ty@(Written _ "Int32"))
      | builtinType local ty = pure (label, slot (Builtin Int32Type))
    resolveField (label, slot, ty@(Written _ "UInt64"))
      | builtinType local ty = pure (label, slot (Builtin UInt64))
    resolveField (label, slot, ty) = (label,) . slot <$> localHead state ty
    root = (,) <$> (word "ref" *> ordinary) <*> (punct ":" *> ordinary)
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
    included PrivateValue{} = False
    included PrivateView{} = False
    included Constructor{} = constructors
    included _ = True

declarationName :: Formation w -> Name -> Local w
declarationName state (Written _ name) = Local (Origin (origin state) name)

portable :: Head w -> Key
portable = fmap (\(Local key) -> key)

compose :: Formation w -> Either String (Formation w)
compose state = do
  graph <- Parents.combine (inputs state)
  let arrange key parts = map Parent (Map.findWithDefault [] key graph) ++ filter other parts
      other Parent{} = False
      other _ = True
      shape parts = case [layout | part <- parts, layout <- stored part] of
        [one] -> Just one
        _ -> Nothing
      stored (ProductFields fields) = [RecordStorage fields]
      stored WordBrand = [WordStorage]
      stored ByteEnum{} = [EnumStorage]
      stored (ArrayStorage axis elements) = [ArrayLayout axis elements]
      stored _ = []
      local = Map.mapMaybe shape (facts state)
  pure state { ordered = graph, facts = Map.mapWithKey arrange (facts state)
             , layouts = Map.union local (layouts state) }

checking :: Formation w -> Scope w
checking state = Scope (names state) (facts state) (headers state) (layouts state)

seal :: Formation w -> Definitions w
seal state = Definitions (Map.mapWithKey finish (facts state))
  where
    finish SymbolHead{} parts = SymbolContract parts
    finish key parts = Defined $ case Map.lookup key (direct state) of
      Just (Just (path, admitted))
        | admitted == lineage state key
        , UnsupportedShape `notElem` parts
        , Set.disjoint (Map.keysSet (facts state)) (Parents.ancestry (ordered state) key) -> Verbatim path parts
      _ -> Elaborated parts

-- Preserve the order of inherited lists for the next composition without
-- exporting any new spellings or extension grants. If the receiver also
-- admits an ancestor independently, conservatively elaborate the child.
lineage :: Formation w -> Head w -> Map (Head w) [Head w]
lineage state key = Map.fromList
  [(head', parents)
  | head' <- Set.toList (Set.insert key (Parents.ancestry graph key))
  , Just parents <- [Map.lookup head' graph]]
  where graph = ordered state

-- A caller can use a supplied parameter, a placed record or a view
-- component without selecting the target by name. Preserve the
-- storage needed for those operations. An array link needs its axis and
-- element representation at access. Other links require no traversal.
requiredStorage :: Scope w -> [Contribution w] -> Layouts Key
requiredStorage scope parts = visit Map.empty (concatMap needed parts)
  where
    needed (Choices tags) = concatMap (concatMap fieldStorage . snd) tags
    needed (ViewFields _ fields) = [h | (_,_,_,h) <- fields]
    needed (ArrayStorage _ (Records h)) = [h]
    needed (RequiredRoots roots) = map snd roots
    needed (SymbolBits h) = [h]
    needed (SymbolRef h) = [h]
    needed (ProductFields fields) = concatMap fieldStorage fields
    needed part = foldMap signatureStorage part
    signatureStorage method = case methodHeader scope method of
      Right (Signature _ inputs output) ->
        [h | ByValue _ (HereInputs _ args) <- inputs, Formal _ (ProductLoan h _ _) _ <- args] ++ case output of
          Just (PlacedRecord h _ _) -> [h]
          _ -> []
      Left _ -> []
    fieldStorage (_, Inline h) = [h]
    fieldStorage (_, RefSlot _ _ h) | Just ArrayLayout{} <- storageOf scope h = [h]
    fieldStorage _ = []
    visit seen [] = seen
    visit seen (h:rest)
      | Map.notMember (portable h) seen, Just shape <- storageOf scope h =
          let more = case shape of
                RecordStorage fields -> concatMap fieldStorage fields
                ArrayLayout _ (Records item) -> [item]
                _ -> []
          in visit (Map.insert (portable h) (fmap portable shape) seen) (more ++ rest)
      | otherwise = visit seen rest

offer :: Formation w -> Scope w -> Definitions w -> Head w -> Either String Offer
offer state scope defs key = Offer (portable key) path graph (requiredStorage scope published)
  <$> traverse describe published
  where
    published = publishedFacts state key
    graph = Map.fromList [(portable child, map portable parents)
                         | (child,parents) <- Map.toList (lineage state key)]
    path = case interpretation defs key of
      Just (Verbatim target full) | full == published, UnsupportedShape `notElem` full -> Just target
      Just (Elaborated full) | full == published, UnsupportedShape `notElem` full -> Just (origin state)
      _ -> Nothing
    describe = traverse detach . connect portable id
    detach m@(Method contributor) = do
      row <- established scope m
      pure (PublishedMethod (fmap portable contributor) (fmap portable row))

-- Introduce the rigid stamp before processing even the first selector.
fresh :: Source -> Header a -> [Item] -> (forall w. Formation w -> Either String b) -> Either String b
fresh source h items run = do
  heads <- catalog source h items
  let bindings = Map.fromList [(key, []) | key <- Map.elems heads]
  run Formation
    { origin = source, names = heads, visible = heads, extensible = Set.empty
    , facts = bindings, shared = Map.empty, forwarded = Map.empty, direct = Map.empty
    , inputs = Map.empty, ordered = Map.empty, layouts = Map.empty, headers = Map.empty
    , bodies = [], imported = Set.empty, preserved = Set.empty }

-- A selected body authorizes this cross-world read. Reconnect its
-- lexical environment in isolation. Private names never enter the
-- receiver's table, even when a later import adapts an intermediate call.
importPlan :: [Unit] -> C.Link -> Either String (Plan w)
importPlan [] _ = Left "missing imported implementation"
importPlan (Unit file _ _ _ _ code : rest) link@(C.ObjectCode home _)
  | home /= file = importPlan rest link
  | otherwise = case Map.lookup link code of
    Nothing -> Left "missing imported body"
    Just (Plan fixed dependencies (Body source rev earlier m def)) ->
      Right (Plan (Set.map local fixed) dependencies (Body source rev scope (method m) def))
      where
        local = fmap Local . portable
        method (Method key) = Method (fmap local key)
        Scope lexical prior previous shapes = earlier
        scope = Scope (fmap local lexical)
          (Map.fromList [(local h, map (connect local method) parts) | (h,parts) <- Map.toList prior])
          (Map.fromList [(method k, fmap local row) | (k,row) <- Map.toList previous])
          (Map.fromList [(local h, fmap local shape) | (h,shape) <- Map.toList shapes])

-- The earlier name table fixes identity. Only callable contributions to
-- related heads can change. A local homonym has no such connection. A
-- source-preserving dependency keeps its entire previous interpretation.
adaptPlan :: Scope w -> Map C.Link C.Link -> Plan w -> Plan w
adaptPlan (Scope _ current incoming _) links
          (Plan fixed dependencies (Body source rev earlier m def)) =
  Plan fixed active (Body source rev scope m def)
  where
    Scope lexical prior previous shapes = earlier
    additional = Map.map (filter callable)
      (Map.intersection (Map.withoutKeys current fixed) prior)
    callable Free{} = True
    callable Member{} = True
    callable Constructor{} = True
    callable _ = False
    admitted = Set.fromList [k | parts <- Map.elems additional, p <- parts, k <- foldr (:) [] p]
    redirect row@Established{codeLink = Just old}
      | Set.member old dependencies = row {codeLink = Map.lookup old links}
    redirect row = row
    -- A later admission cannot recover an unresolved earlier target.
    retain _ unresolved@Established{codeLink = Nothing} = unresolved
    retain next _ = next
    signatures = Map.unionWith retain (Map.restrictKeys incoming admitted) (Map.map redirect previous)
    scope = Scope lexical (Map.unionWith union prior additional) signatures shapes
    active = Set.intersection (Set.fromList (Map.elems links))
      (Set.fromList [link | Established{codeLink = Just link} <- Map.elems signatures])

-- Follow earlier adaptable links once, including those used by an
-- imported helper but unnamed here. Allocate every link before resolving
-- calls, so sibling order and recursion cannot select an interpretation.
prepareBodies :: [Unit] -> Revision -> Int -> Formation w -> Either String (Formation w, Plans w)
prepareBodies completed rev start state = do
  -- This subset can keep one body interpretation per free method in
  -- a scope. Retain every candidate on a mixed selection, but withhold
  -- executable links rather than substituting one verb for the other.
  let changed = Map.keysSet (Map.filter (any (any (`Set.member` imported state))) (facts state))
      mixed = Set.filter isFamily (Set.intersection (preserved state) changed)
      blocked = Set.fromList [m | key <- Set.toList mixed
                              , Free m <- contributions (checking state) key]
      requested = [link | m <- Set.toList (Set.difference (imported state) blocked)
                    , Just (Established{codeLink = Just link}) <- [Map.lookup m (headers state)]]
  prior <- collect Map.empty requested
  let source = origin state
      links = Map.fromList (zip (Map.keys prior) (map (C.ObjectCode source) [start..]))
      replace m row@Established{codeLink = Just old}
        | Set.member m blocked = row {codeLink = Nothing}
        | Set.member m (imported state) = row {codeLink = Map.lookup old links}
      replace _ row = row
      final = state { headers = Map.mapWithKey replace (headers state)
                    , direct = Map.withoutKeys (direct state) changed }
      scope = checking final
      fixed = Set.difference (preserved state) changed
      active = Set.fromList [new | old <- requested, Just new <- [Map.lookup old links]]
      here (m, def) = do
        Established{codeLink = target} <- established (checking state) m
        case target of
          Just link -> pure (link, Plan fixed active (Body source rev scope m def))
          Nothing -> Left "missing local implementation"
      imports = Map.fromList [(new, adaptPlan scope links plan)
                             | (old,new) <- Map.toList links, Just plan <- [Map.lookup old prior]]
  locals <- traverse here (bodies state)
  pure (final, Map.union (Map.fromList locals) imports)
  where
    collect seen [] = Right seen
    collect seen (link:rest)
      | Map.member link seen = collect seen rest
      | otherwise = do
          plan@(Plan _ dependencies _) <- importPlan completed link
          collect (Map.insert link plan seen) (Set.toList dependencies ++ rest)

form :: ReadHeader -> PublicationMap -> [Unit] -> Source -> Revision -> [Item] -> Either String (Unit, Exports)
form headerOf published completed source rev items = fresh source (syntax rev) items $ \initial -> do
  let numbered = zip [0..] items
  selectedNames <- foldM (receive source published) initial (requests (syntax rev))
  local <- foldM declare selectedNames numbered
  aliases <- foldM synonym local numbered
  shapes <- foldM contribute aliases numbered
  composed <- compose shapes
  complete <- foldM (routine headerOf) composed numbered
  marked <- foldM publish complete numbered
  (final, code) <- prepareBodies completed rev (length items) marked
  let defs = seal final
      scope = checking final
      view = traverse (offer final scope defs)
      private = Map.filterWithKey eligible (names final)
      eligible name key = Map.notMember name (visible final) && isLocal key
      isLocal (Family (Local (Origin file _))) = file == source
      isLocal (NominalType (Local (Origin file _))) = file == source
      isLocal _ = False
  offered <- view (visible final) >>= mergeOffers (forwarded final)
  restricted <- view private
  pure (Unit source rev scope defs items code, Exports offered restricted)
