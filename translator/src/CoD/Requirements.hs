-- Object reachability and incoming bindings are different questions
-- about the same selected operands. Only an installation needs the
-- complete visible family, including otherwise unused overloads.
module CoD.Requirements (calls, prepare) where

import qualified CoD.Cpp as C
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set

type Supplies = Set C.Binding
data Edge = Use C.Binding | Select C.Link (Either String [C.Link])
          | Capture C.Binding C.Link | Current C.Binding | Departure
data Site = Site Supplies Edge

calls :: [C.Statement] -> [C.Link]
calls body = [m | Site _ use <- sites body, m <- selected use]
  where
    selected (Select m _) = [m]
    selected (Capture _ m) = [m]
    selected _ = []

-- Visit only the closure of reached installations. Ask the existing
-- demand pass for any additional bodies before taking the fixed point.
prepare :: [C.Unit] -> Either String (Either (Set C.Link) C.Program)
prepare units = do
  let roots = Set.unions (Map.elems installed)
  wanted <- close Set.empty roots
  let missing = Set.difference wanted (Map.keysSet graph)
  if not (Set.null missing) then pure (Left missing) else do
    rows <- traverse (traverse resolve) (Map.restrictKeys graph wanted)
    let requirements = fixed rows (Map.fromSet (const Set.empty) wanted)
    -- One ABI per symbol. The actual pointer comes from the reached
    -- installation, even when a lexical call sees a different body.
    slots <- traverse commonType installed
    pure (Right (slots, Map.map Set.toList requirements, units))
  where
    code = Map.fromList [pair | C.Unit _ _ _ methods _ <- units, pair <- methods]
    commonType choices = do
      types <- traverse methodType (Set.toList choices)
      case types of
        one:others | all (== one) others -> pure one
        _ -> Left "conflicting handler contracts"
    methodType m = case Map.lookup m code of
      Just (C.Procedure out args _) -> pure (out,args)
      _ -> Left "expected an executable symbolic procedure"
    -- A procedure with no checked departure can still fail, for
    -- example through an assertion in a helper called before an effect.
    -- Collect that fact independently of any defer's eventual supplies.
    departures = propagate Set.empty
    propagate prior =
      let exits (Site _ Departure) = True
          exits (Site _ (Select m _)) = Set.member m prior
          exits _ = False
          next = Map.keysSet (Map.filter (any exits) direct)
      in if prior == next then prior else propagate next
    direct = Map.map (edges Set.empty) code
    graph = Map.map (edges departures) code
    edges failures (C.Procedure _ _ body) = events (traceBlock failures Set.empty Set.empty body)
    edges _ C.External{} = [Site Set.empty Departure]
    installed = Map.fromListWith Set.union
      [(key, Set.singleton m) | body <- Map.elems graph, Site _ (Capture key m) <- body]
    -- A behave dependency must follow the installation. In particular
    -- the invoking world's named family cannot stand in for it.
    targets (Select _ family) = family
    targets (Capture _ m) = Right [m]
    targets (Current key) = case Map.lookup key installed of
      Just choices | [m] <- Set.toList choices -> Right [m]
      _ -> Left "ambiguous handler interpretation in captured behave"
    targets _ = Right []
    close seen pending
      | Set.null pending = pure seen
      | otherwise = do
          next <- sequence [family | m <- Set.toList pending,
                            Site _ (Select _ family) <- Map.findWithDefault [] m graph]
          let done = seen <> pending
          close done (Set.fromList (concat next) Set.\\ done)
    resolve (Site supplied edge) = do
      methods <- targets edge
      let own = case edge of
            Use key -> Set.singleton key
            _ -> Set.empty
      pure (supplied, own, methods)
    fixed rows prior =
      let need (supplied, own, methods) =
            Set.unions (own : [prior Map.! m | m <- methods]) Set.\\ supplied
          next = Map.map (Set.unions . map need) rows
      in if next == prior then prior else fixed rows next

-- Traverse forward for supplies at each use and backward for supplies
-- guaranteed from a defer registration until its full scope drains.
-- A checked departure before publication cannot promise the new slot.
data Flow = Flow [Site] (Maybe Supplies) Supplies

sites :: [C.Statement] -> [Site]
sites body = events (traceBlock Set.empty Set.empty Set.empty body)

events :: Flow -> [Site]
events (Flow uses _ _) = uses

traceBlock :: Set C.Link -> Supplies -> Supplies -> [C.Statement] -> Flow
traceBlock _ supplied continued [] = Flow [] (Just supplied) continued
traceBlock failures supplied continued (stmt:rest) = Flow (here ++ later) out guaranteed
  where
    Flow here next guaranteed = case stmt of
      C.If test yes no -> branches (uses test) [yes,no]
      C.Match subject _ absent present -> branches (uses subject) [absent,present]
      C.Inspect _ subject arms other -> branches (uses subject) (map snd arms ++ maybe [] (:[]) other)
      C.Protect body handler -> branches [] [body,handler]
      C.Loop _ lo hi body -> branches (uses lo ++ uses hi) [body,[]]
      C.While test body -> branches (uses test) [body,[]]
      C.Deferred _ delayed ->
        Flow (events (traceBlock failures (supplied <> future) Set.empty delayed)) (Just supplied) future
      _ -> let usesHere = simple stmt
               normal = after stmt
               guaranteedHere = case normal of
                 Just live | safe usesHere -> (live Set.\\ supplied) <> future
                 _ -> Set.empty
           in Flow usesHere normal guaranteedHere
    Flow later following future = traceBlock failures (maybe supplied id next) continued rest
    out = next >> following
    safe = not . any departure
    departure (Site _ Departure) = True
    departure (Site _ (Select m _)) = Set.member m failures
    departure _ = False
    branches test paths =
      let arms = map (traceBlock failures supplied future) paths
          join [] = Nothing
          join (x:xs) = Just (foldr Set.intersection x xs)
          normal = join [live | Flow _ (Just live) _ <- arms]
          saved = join [live | Flow _ _ live <- arms, safe test]
      in Flow (test ++ concatMap events arms) normal (maybe Set.empty id saved)
    bind key = Just (Set.insert key supplied)
    after stmt' = case stmt' of
      C.InstallHandler key _ -> bind key
      C.BindBits key _ -> bind key
      C.BindReference key _ -> bind key
      C.InstallExit key _ -> bind key
      C.Install key _ -> bind key
      C.Initialize key _ -> bind key
      C.BorrowView key _ -> bind key
      C.Leave -> Nothing
      C.Exit{} -> Nothing
      C.ReturnValue{} -> Nothing
      C.ReturnLoan{} -> Nothing
      C.ReturnNull -> Nothing
      C.ReturnFields{} -> Nothing
      C.Behave{} -> Nothing
      _ -> Just supplied
    edge e = [Site supplied e]
    direct m = edge (Select m (Right [m]))
    block = events . traceBlock failures supplied Set.empty
    simple item = case item of
      C.If{} -> []
      C.Match{} -> []
      C.Inspect{} -> []
      C.Protect{} -> []
      C.Touch key -> edge (Use key)
      C.InstallHandler key m -> edge (Capture key m)
      C.BindBits _ writes -> concatMap written writes
      C.BindReference _ value -> uses value
      C.Set _ value -> uses value
      C.ReturnValue value -> uses value
      C.ScalarLocal _ _ value -> uses value
      C.Held _ _ value -> uses value
      C.Deferred{} -> []
      C.HoldView _ inv -> targets inv
      C.BorrowView _ source -> uses source
      C.InstallExit{} -> []
      C.Behave key -> edge (Use key)
      C.Let _ value -> uses value
      C.Assert value -> edge Departure ++ uses value
      C.Change dest value -> uses dest ++ uses value
      C.Builder{} -> []
      C.BuildRegion bits roots -> uses bits ++ concatMap (uses . snd) roots
      C.Acquire _ inv -> targets inv
      C.OwnHandle _ m -> edge Departure ++ direct m
      C.Install _ m -> edge Departure ++ direct m
      C.Initialize _ inv -> targets inv
      C.Deliver call -> uses call
      C.ReturnNull -> []
      C.Allocate _ storeAt size fill -> edge Departure ++ uses storeAt ++ uses size ++ case fill of
        C.FillOctets value -> uses value
        C.FillWords value -> uses value
        C.FillRows _ fields -> concatMap (\(_,_,v) -> uses v) fields
      C.Loop{} -> []
      C.StoreElement target i value -> edge Departure ++ uses target ++ uses i ++ uses value
      C.ReturnFields _ fields -> concatMap (uses . snd) fields
      C.ReturnLoan value -> uses value
      C.Append dest piece _ -> uses dest ++ uses piece
      C.Snapshot _ source -> uses source
      C.Exit value -> uses value
      C.Call inv -> targets inv
      C.Leave -> []
      C.Select dest rhs -> uses dest ++ maybe [] uses rhs
      C.Rebind dest rhs -> uses dest ++ maybe [] uses rhs
      C.Update dest write -> uses dest ++ written write
      C.While{} -> []
    targets (C.Invoke target failure args) = risks failure ++ concatMap (uses . snd) args ++ case target of
      C.Direct m family -> edge (Select m family)
      C.Handler key replay -> edge Departure ++ edge (Use key) ++ [Site supplied (Current key) | not replay]
    arithmetic op = case op of
      C.Plus{} -> edge Departure
      C.Minus{} -> edge Departure
      C.Multiply -> edge Departure
      C.Quotient -> edge Departure
      C.Modulo -> edge Departure
      _ -> []
    risks C.MayFail = edge Departure
    risks C.NoCheckedFailure = []
    written (C.Write _ _ rhs) = uses rhs
    written (C.EmbedWords _ _ source) = uses source
    written (C.Embed _ writes) = concatMap written writes
    uses value = case value of
      C.Current key -> edge (Use key)
      C.ActiveView key -> edge (Use key)
      C.Installed key -> edge (Use key)
      C.Borrowed key -> edge (Use key)
      C.RegionBacking owner -> uses owner
      C.BackingOf target -> uses target
      C.OptionalTarget target -> uses target
      C.OrAbsent target -> uses target
      C.Empty arena -> maybe [] uses arena
      C.New arena _ _ writes -> edge Departure ++ maybe [] uses arena ++ concatMap written writes
      C.SlotAt target _ -> uses target
      C.AsArray _ target -> uses target
      C.Read _ _ target -> uses target
      C.CopyWords _ target -> uses target
      C.FullScope _ _ body -> block body
      C.ReadHere reader args -> edge Departure ++ uses reader ++ concatMap (uses . snd) args
      C.Callback _ body -> block body
      C.WordFields writes -> concatMap (uses . snd) writes
      C.Called inv -> targets inv
      C.Choose test yes no -> uses test ++ uses yes ++ uses no
      C.Widen _ value' -> uses value'
      C.ToInt32 value' -> edge Departure ++ uses value'
      C.FromInt32 value' -> edge Departure ++ uses value'
      C.CaseResult _ match -> block [match]
      C.Not test -> uses test
      C.Binary op x y -> arithmetic op ++ uses x ++ uses y
      C.RowAt base i _ -> edge Departure ++ uses base ++ uses i
      C.ElementAt base i -> edge Departure ++ uses base ++ uses i
      C.TextSlice source start past -> edge Departure ++ uses source ++ uses start ++ uses past
      C.ByteAt base i -> edge Departure ++ uses base ++ uses i
      C.PredicateOf link -> direct link
      C.TestRune predicate input -> uses predicate ++ uses input
      C.AppendSpan dest src start end -> uses dest ++ uses src ++ uses start ++ uses end
      C.Decode _ start limit source -> uses start ++ uses limit ++ uses source
      C.Count base -> uses base
      C.Part base _ -> uses base
      C.Root base _ -> uses base
      _ -> []
