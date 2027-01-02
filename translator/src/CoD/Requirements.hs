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
          | Capture C.Binding C.Link | Current C.Link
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
  wanted <- close Set.empty (Set.fromList (map snd installed))
  let missing = Set.difference wanted (Map.keysSet graph)
  if not (Set.null missing) then pure (Left missing) else do
    let requirements = fixed (Map.fromSet (const Set.empty) wanted)
    pure (Right (Map.fromList installed, Map.map Set.toList requirements, units))
  where
    graph = Map.fromList [(m,edges p) | C.Unit _ _ _ methods _ <- units, (m,p) <- methods]
    edges (C.Procedure _ _ body) = sites body
    edges C.External{} = []
    installed = [(key,m) | body <- Map.elems graph, Site _ (Capture key m) <- body]
    close seen pending
      | Set.null pending = pure seen
      | otherwise = do
          next <- sequence [links | m <- Set.toList pending, Site _ edge <- Map.findWithDefault [] m graph
                                  , links <- case edge of
                                      Select _ family -> [family]
                                      Current target -> [Right [target]]
                                      _ -> []]
          let done = seen <> pending
          close done (Set.fromList (concat next) Set.\\ done)
    fixed prior =
      let need (Use key) = Set.singleton key
          need (Select _ (Right links)) = Set.unions [prior Map.! m | m <- links]
          need (Capture _ m) = prior Map.! m
          need (Current m) = prior Map.! m
          need (Select _ (Left _)) = error "unresolved family after closure"
          step m _ = Set.unions [need e Set.\\ supplied | Site supplied e <- graph Map.! m]
          next = Map.mapWithKey step prior
      in if next == prior then prior else fixed next

sites :: [C.Statement] -> [Site]
sites = fst . traceBlock Set.empty

-- Nothing marks a branch without a normal continuation. Installations
-- take effect only after their operands, in the enclosing full scope.
traceBlock :: Supplies -> [C.Statement] -> ([Site], Maybe Supplies)
traceBlock supplied [] = ([], Just supplied)
traceBlock supplied (stmt:rest) =
  let (here,next) = case stmt of
        C.If test yes no -> branches (uses test) [yes,no]
        C.Match subject _ absent present -> branches (uses subject) [absent,present]
        C.Inspect _ subject arms other -> branches (uses subject) (map snd arms ++ maybe [] (:[]) other)
        C.Protect body handler -> branches [] [body,handler]
        _ -> (simple stmt, after stmt)
      (later,out) = case next of
        Just live -> traceBlock live rest
        Nothing -> (fst (traceBlock supplied rest), Nothing)
  in (here ++ later,out)
  where
    branches test paths =
      let arms = map (traceBlock supplied) paths
          join [] = Nothing
          join (x:xs) = Just (foldr Set.intersection x xs)
      in (test ++ concatMap fst arms, join [live | (_,Just live) <- arms])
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
    block = fst . traceBlock supplied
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
      C.Deferred _ delayed -> block delayed
      C.HoldView _ inv -> targets inv
      C.BorrowView _ source -> uses source
      C.InstallExit{} -> []
      C.Behave key -> edge (Use key)
      C.Let _ value -> uses value
      C.Assert value -> uses value
      C.Change dest value -> uses dest ++ uses value
      C.Builder{} -> []
      C.BuildRegion bits roots -> uses bits ++ concatMap (uses . snd) roots
      C.Acquire _ inv -> targets inv
      C.OwnHandle _ m -> direct m
      C.Install _ m -> direct m
      C.Initialize _ inv -> targets inv
      C.Deliver call -> uses call
      C.ReturnNull -> []
      C.Allocate _ storeAt size fill -> uses storeAt ++ uses size ++ case fill of
        C.FillOctets value -> uses value
        C.FillWords value -> uses value
        C.FillRows _ fields -> concatMap (\(_,_,v) -> uses v) fields
      C.Loop _ lower upper body -> uses lower ++ uses upper ++ block body
      C.StoreElement target i value -> uses target ++ uses i ++ uses value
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
      C.While test body -> uses test ++ block body
    targets (C.Invoke target _ args) = concatMap (uses . snd) args ++ case target of
      C.Direct m family -> edge (Select m family)
      C.Handler key replay m -> edge (Use key) ++ [Site supplied (Current m) | not replay]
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
      C.New arena _ _ writes -> maybe [] uses arena ++ concatMap written writes
      C.SlotAt target _ -> uses target
      C.AsArray _ target -> uses target
      C.Read _ _ target -> uses target
      C.CopyWords _ target -> uses target
      C.FullScope _ _ body -> block body
      C.ReadHere reader args -> uses reader ++ concatMap (uses . snd) args
      C.Callback _ body -> block body
      C.WordFields writes -> concatMap (uses . snd) writes
      C.Called inv -> targets inv
      C.Choose test yes no -> uses test ++ uses yes ++ uses no
      C.Widen _ value' -> uses value'
      C.ToInt32 value' -> uses value'
      C.FromInt32 value' -> uses value'
      C.CaseResult _ match -> block [match]
      C.Not test -> uses test
      C.Binary _ x y -> uses x ++ uses y
      C.RowAt base i _ -> uses base ++ uses i
      C.ElementAt base i -> uses base ++ uses i
      C.TextSlice source start past -> uses source ++ uses start ++ uses past
      C.ByteAt base i -> uses base ++ uses i
      C.PredicateOf link -> direct link
      C.TestRune predicate input -> uses predicate ++ uses input
      C.AppendSpan dest src start end -> uses dest ++ uses src ++ uses start ++ uses end
      C.Decode _ start limit source -> uses start ++ uses limit ++ uses source
      C.Count base -> uses base
      C.Part base _ -> uses base
      C.Root base _ -> uses base
      _ -> []
