-- Immutable effective definitions for one receiver. Only formation sees
-- selection routes, aliases with extension permission and publication.
module CoD.World
  ( Scope, Head(..), Intrinsic(..), Contribution(..), Method(..), SlotType(..), Access(..)
  , at, lookupName, builtinType, contributions, formClosure, Unit(..)
  ) where

import CoD.Body
import CoD.Declaration
import CoD.Header
import CoD.Sources
import Control.Applicative (optional, (<|>))
import Data.Bifunctor (first)
import Data.Graph (SCC(..), stronglyConnComp)
import Control.Monad (foldM, unless)
import Data.ByteString (ByteString)
import qualified Data.ByteString as B
import Data.List (isPrefixOf)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe, isJust)
import Data.Set (Set)
import qualified Data.Set as Set
import System.FilePath (takeFileName, takeDirectory, addTrailingPathSeparator)
import Text.Megaparsec (parseMaybe, sepBy1, setOffset)

-- Read-local identities. A free family keeps the identity assigned at
-- its introduction, even as later declarations contribute methods.
newtype Method = Method Int deriving (Eq, Ord, Show)
data Intrinsic = ProcessExit | Arguments | Equal | Greater | AtMost
               | Less | AtLeast | Plus | Minus | Times | Divide | Remainder
               | IOException | Utf8Storage | AppendUtf8 | AppendSpan
               | DecodeUtf8 | Utf8Size | Utf8Byte | Utf8Slice
               | UInt64 | StringType deriving (Eq, Ord, Show)
data Head = Builtin Intrinsic | Family Int | NominalType Int | Slot Int
          | SymbolHead Int | Variant Head ByteString deriving (Eq, Ord, Show)
data Access = ReadonlyTarget | WritableTarget deriving (Eq, Ord, Show)
-- Only a plain ptr slot can be rebound in this subset. Target access
-- remains independent, including on a fixed, required ref.
data SlotType = PointerSlot Access Head | FixedRef Access Head | Inline Head
  deriving (Eq, Ord, Show)
data Contribution = Free Method | Member ByteString Method | Constructor Method
                  | Parent Head | ModeName ByteString | BuilderStorage
                  | RequiredRoot ByteString Head | ProductFields [(ByteString, SlotType)] | ByteEnum [ByteString]
                  | NativeHandle | OwnsHandle Head | WordBrand | ByteArray Head deriving (Eq, Ord, Show)

type Names = Map ByteString Head
type Facts = Map Head (Set Contribution)
data Scope = Scope Names Facts
-- An interface can forward an original view as A and publish a locally
-- enriched view as B. Only a receiver selecting both should merge them.
data Offer = Offer Head (Set Contribution) deriving Eq
type Offers = Map ByteString Offer
data Exports = Exports Offers Offers
type PublicationMap = Map Source Exports

-- A unit owns the syntax used for diagnostics and for its own routine
-- bodies. A checker looking up a use receives just Scope.
data Unit = Unit Source Revision Scope [(Int, Item)]

formClosure :: Closure -> Either String [Unit]
formClosure files = do
  units <- Map.traverseWithKey (\key rev -> (rev,) <$> readBody key rev) files
  let order = stronglyConnComp
        [((key, rev, items), key, [dep | (_, File dep) <- requests (syntax rev)])
        | (key, (rev, items)) <- Map.toList units]
  (_, _, completed) <- foldM assemble (Map.empty, 0, []) order
  pure (reverse completed)
  where
    assemble _ (CyclicSCC _) = Left "unsupported dependency cycle"
    assemble (published, base, done) (AcyclicSCC (source, rev, items)) = do
      let numbered = zip [base..] items
      (scope, visible) <- first ((physical "" source ++ ": ") ++)
        (form published source (syntax rev) numbered)
      pure (Map.insert source visible published, base + length items,
            Unit source rev scope numbered : done)

at :: Written a -> String -> Either String b
at (Written site _) message = Left (show site ++ ": " ++ message)

lookupName :: Scope -> Name -> Either String Head
lookupName (Scope names _) name@(Written _ key) =
  maybe (at name ("unknown or unsupported name " ++ show key)) Right (Map.lookup key names)

-- A user-defined nominal with a builtin spelling must not acquire
-- the builtin representation. String can already carry extensions.
builtinType :: Scope -> Name -> Bool
builtinType (Scope table _) (Written _ name) = case Map.lookup name table of
  Nothing -> True
  Just (Builtin StringType) -> name == "String"
  Just (Builtin UInt64) -> name == "UInt64"
  _ -> False

contributions :: Scope -> Head -> Set Contribution
contributions (Scope _ facts) key = Map.findWithDefault Set.empty key facts

bind :: Names -> Name -> Head -> Either String Names
bind names name@(Written _ key) value = case Map.lookup key names of
  Just previous | previous /= value -> at name ("conflicting bindings for " ++ show key)
  _ -> Right (Map.insert key value names)

builtins :: [(ByteString, Intrinsic)] -> Exports
builtins rows = Exports (Map.fromList [(name, Offer (Builtin key) Set.empty) | (name, key) <- rows]) Map.empty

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

catalog :: Source -> Header a -> [Item] -> Either String Names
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

data Formation = Formation
  { names :: Names, visible :: Names, extensible :: Set ByteString
  , facts :: Facts, shared :: Facts, forwarded :: Offers
  }

-- Selective member lists in the compiler inputs introduce sum modes.
-- An ordinary alias of the type also sees its full admitted view.
receive :: Source -> PublicationMap -> Formation -> (Request, Provider) -> Either String Formation
receive caller published initial (Request (Written _ mode) path selection, source) = do
  Exports public private <- provider published path source
  let choose state (Selector Nothing key@(Written _ text) rename modes) = do
        let offered
              | Map.notMember text public && not ("(" `B.isPrefixOf` text)
              , parentRequest caller path source, ordinaryMode mode = private
              | otherwise = public
        Offer headValue added <- maybe (at key ("unavailable selection " ++ show text)) Right
          (Map.lookup text offered)
        let name@(Written _ spelling) = fromMaybe key rename
            admit = Map.insertWith Set.union headValue added
            grant = case mode of
              Extend -> Set.insert spelling
              _ -> id
        let introduce table = do
              bound <- bind table name headValue
              let variant acc element@(Written _ label)
                    | Set.member (ModeName label) added = bind acc element (Variant headValue label)
                    | otherwise = at element "unsupported type selection"
              case modes of
                Nothing -> Right bound
                Just (Written _ elements) -> foldM variant bound elements
        case mode of
          Publish -> do
            entries <- introduce Map.empty
            let offer identity = Offer identity (if identity == headValue then added else Set.empty)
            output <- mergeOffers (forwarded state) (Map.map offer entries)
            pure state {forwarded = output}
          PublishExtend -> at name "unsupported export import"
          _ -> do
            local <- introduce (names state)
            pure state {names = local, extensible = grant (extensible state),
                        facts = admit (facts state), shared = admit (shared state)}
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

introduceLocal :: Formation -> Name -> Head -> Bool -> Either String Formation
introduceLocal state name@(Written _ spelling) key public = do
  local <- bind (names state) name key
  output <- if public then bind (visible state) name key else pure (visible state)
  pure state { names = local, visible = output, extensible = Set.insert spelling (extensible state) }

add :: Formation -> Head -> Bool -> Contribution -> Formation
add state key public value = state
  { facts = include (facts state)
  , shared = if public then include (shared state) else shared state }
  where include = Map.insertWith Set.union key (Set.singleton value)

-- Collect type heads first. A forward reference in a method signature
-- needs no layout or body at this point.
declare :: Formation -> (Int, Item) -> Either String Formation
declare state (n, item) = case item of
  Binding name _ -> introduceLocal state name (Slot n) False
  Define (Declaration _ public def) -> case def of
    Nominal _ _ Synonym{} -> Right state
    Nominal _ _ (Extension _ Nothing) -> Right state
    Nominal _ name shape -> do
      let key = NominalType n
      start <- introduceLocal state name key (isJust public)
      let mode acc (Written _ label, _) = add acc key (isJust public) (ModeName label)
      pure $ case shape of
        Sum alternatives' -> foldl mode start alternatives'
        _ -> start
    Symbol _ name _ -> introduceLocal state name (SymbolHead n) (isJust public)
    _ -> Right state
  _ -> Right state

localHead :: Formation -> Name -> Either String Head
localHead state = lookupName (Scope (names state) (facts state))

synonym :: Formation -> (Int, Item) -> Either String Formation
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

authorized :: Formation -> Name -> Either String Head
authorized state name@(Written _ key) = do
  target <- localHead state name
  unless (Set.member key (extensible state)) (at name "missing extension permission")
  pure target

-- This representation only covers a single field of the selected
-- bootstrap storage. It does not equate products with the same layout.
builderStorage :: Formation -> Slice -> Bool
builderStorage state (Written _ bytes) =
  case parseMaybe field bytes of
    Just ty -> localHead state ty == Right (Builtin Utf8Storage)
    _ -> False
  where
    field = punct "{" *> ordinary *> punct ":" *> ordinary
      <* optional (punct ",") <* punct "}"

contribute :: Formation -> (Int, Item) -> Either String Formation
contribute state (n, Define (Declaration _ written def)) = case def of
  Routine {receiver = Just subject, routineName = Written _ label} -> do
    name <- receiverName subject
    key <- authorized state name
    pure (add state key public (Member label method))
  Routine {routineName = name@(Written _ label), alternatives = arms} -> do
    start <- if Map.member label (names state) then pure state
             else introduceLocal state name (Family n) False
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
    local = Scope (names state) (facts state)
    byteAxis ty@(Written _ "UInt64") | builtinType local ty = Just (Builtin UInt64)
    byteAxis ty
      | Right key <- localHead state ty, Set.member WordBrand (contributions local key) = Just key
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
    method = Method n
    public = isJust written
    intrinsic name@(Written _ spelling) key
      | Map.member spelling (names state) = pure state
      | otherwise = introduceLocal state name (Builtin key) False
contribute state _ = Right state

publish :: Formation -> (Int, Item) -> Either String Formation
publish state (_, Define (Declaration _ _ (Publication name))) = do
  key <- localHead state name
  output <- bind (visible state) name key
  pure state {visible = output}
publish state _ = Right state

-- An export marks a family, not the individual overload beside it.
-- Compute this view after the last contribution, including when a
-- separate publication precedes the declaration. A public type alone
-- does not publish all its private member families.
publishedFacts :: Formation -> Head -> Set Contribution
publishedFacts state key = Set.union marked (Set.filter included completed)
  where
    marked = Map.findWithDefault Set.empty key (shared state)
    completed = Map.findWithDefault Set.empty key (facts state)
    labels = Set.fromList [label | Member label _ <- Set.toList marked]
    constructors = any isConstructor marked
    isConstructor Constructor{} = True
    isConstructor _ = False
    included (Member label _) = Set.member label labels
    included Constructor{} = constructors
    included _ = True

form :: PublicationMap -> Source -> Header (Request, Provider) -> [(Int, Item)]
     -> Either String (Scope, Exports)
form published source h items = do
  heads <- catalog source h (map snd items)
  let initial = Formation heads heads Set.empty Map.empty Map.empty Map.empty
  selectedNames <- foldM (receive source published) initial (requests h)
  local <- foldM declare selectedNames items
  aliases <- foldM synonym local items
  complete <- foldM contribute aliases items
  final <- foldM publish complete items
  let view = Map.map (\key -> Offer key (publishedFacts final key))
      private = Map.filterWithKey eligible (names final)
      eligible name key = Map.notMember name (visible final) && isLocal key
      isLocal (Family n) = Set.member n here
      isLocal (NominalType n) = Set.member n here
      isLocal _ = False
      here = Set.fromList (map fst items)
  offered <- mergeOffers (forwarded final) (view (visible final))
  pure (Scope (names final) (facts final), Exports offered (view private))
