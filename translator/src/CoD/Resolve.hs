module CoD.Resolve (translate) where

import CoD.Body
import CoD.Contract
import CoD.Calls
import qualified CoD.Cpp as C
import CoD.Declaration
import CoD.Header
import CoD.Sources (Source, Closure, physical)
import CoD.World
import Control.DeepSeq (force)
import Control.Monad (foldM, unless, when)
import Data.Bifunctor (first)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (catMaybes)
import qualified Data.Set as Set

-- The only inter-unit work is a request for an already selected body.
-- Visit dependents first so that every caller has contributed its requests
-- before the defining unit closes. Prefixes run in the opposite order.
translate :: Closure -> Either String [C.Unit]
translate files = do
  units <- formClosure signature files
  (remaining, output) <- foldM lower (Set.empty, []) (reverse units)
  unless (Set.null remaining) (Left "unresolved object link")
  pure output
  where
    lower (requests', done) unit = withBodies unit $ \source scope items pending -> do
      let fields = [C.Binding source name | Binding (Written _ name) _ <- items]
          slots = [C.HandleSlot (C.Binding source name)
                  | Define (Declaration _ _ (Symbol _ (Written _ name) _)) <- items] ++
                  [slot | Define (Declaration _ _ (Nominal _ name Capability{})) <- items
                                   , slot <- capBindings scope name]
          here (C.ObjectCode file _) = file == source
          (local, rest) = Set.partition here requests'
      prefix <- first ((physical "" source ++ ": ") ++)
        (catMaybes <$> traverse (execute source scope) items)
      (methods, more) <- demand source pending Map.empty (calls prefix ++ Set.toList local)
      -- Fully detach the emitted tree before leaving the local borrow.
      let result = force (C.Unit source fields slots (Map.toList methods) prefix)
      result `seq` pure (Set.union rest more, result : done)
    execute source scope (Binding (Written _ label) value) =
      Just . C.Set (C.Binding source label) <$> condition scope Map.empty value
    execute _ scope (Execute stmt) = do
      action <- statement scope Map.empty (Scalar C.Void) stmt
      when (installs [action]) (Left "unsupported module installation")
      pure (Just action)
    execute _ _ (Define _) = Right Nothing

-- Only selected calls create work. Include both guards and status producers.
calls :: [C.Statement] -> [C.Link]
calls = concatMap $ \stmt -> case stmt of
  C.Set _ value -> uses value
  C.ReturnValue value -> uses value
  C.ScalarLocal _ _ value -> uses value
  C.Held _ _ value -> uses value
  C.Deferred _ block -> calls block
  C.HoldView _ inv -> targets inv
  C.BorrowView _ _ -> []
  C.InstallExit{} -> []
  C.Behave{} -> []
  C.Let _ value -> uses value
  C.Assert value -> uses value
  C.Change dest value -> uses dest ++ uses value
  C.Builder{} -> []
  C.BuildRegion bits roots -> uses bits ++ concatMap (uses . snd) roots
  C.Acquire _ inv -> targets inv
  C.OwnHandle _ m -> [m]
  C.Install _ m -> [m]
  C.Initialize _ inv -> targets inv
  C.Deliver call -> uses call
  C.Protect body handler -> calls body ++ calls handler
  C.Inspect _ value arms other -> uses value ++ concatMap (calls . snd) arms ++ maybe [] calls other
  C.Match subject _ absent present -> uses subject ++ calls absent ++ calls present
  C.ReturnNull -> []
  C.Allocate _ storeAt size fill -> uses storeAt ++ uses size ++ case fill of
    C.FillOctets value -> uses value
    C.FillWords value -> uses value
    C.FillRows _ fields -> concatMap (\(_,_,v) -> uses v) fields
  C.Loop _ lower upper body -> uses lower ++ uses upper ++ calls body
  C.StoreElement target i value -> uses target ++ uses i ++ uses value
  C.ReturnFields _ fields -> concatMap (uses . snd) fields
  C.ReturnLoan value -> uses value
  C.Append{} -> []
  C.Snapshot{} -> []
  C.Exit value -> uses value
  C.Call inv -> targets inv
  C.If test yes no -> uses test ++ calls yes ++ calls no
  C.Leave -> []
  C.Select dest rhs -> uses dest ++ maybe [] uses rhs
  C.Rebind dest rhs -> uses dest ++ maybe [] uses rhs
  C.Update dest write -> uses dest ++ written write
  C.While test body -> uses test ++ calls body
  where
    targets (C.Invoke m _ args) = m : concatMap (uses . snd) args
    written (C.Write _ _ rhs) = uses rhs
    written (C.EmbedWords _ _ source) = uses source
    written (C.Embed _ writes) = concatMap written writes
    uses value = case value of
      C.New _ _ _ writes -> concatMap written writes
      C.SlotAt target _ -> uses target
      C.AsArray _ target -> uses target
      C.Read _ _ target -> uses target
      C.CopyWords _ target -> uses target
      C.FullScope _ _ body -> calls body
      C.ReadHere reader args -> uses reader ++ concatMap (uses . snd) args
      C.Callback _ body -> calls body
      C.WordFields writes -> concatMap (uses . snd) writes
      C.Called inv -> targets inv
      C.Choose test yes no -> uses test ++ uses yes ++ uses no
      C.Widen _ value' -> uses value'
      C.ToInt32 value' -> uses value'
      C.FromInt32 value' -> uses value'
      C.CaseResult _ match -> calls [match]
      C.Not test -> uses test
      C.Binary _ x y -> uses x ++ uses y
      C.RowAt base i _ -> uses base ++ uses i
      C.ElementAt base i -> uses base ++ uses i
      C.TextSlice source start past -> uses source ++ uses start ++ uses past
      C.ByteAt base i -> uses base ++ uses i
      C.PredicateOf link -> [link]
      C.TestRune predicate input -> uses predicate ++ uses input
      C.AppendSpan dest src start end -> uses dest ++ uses src ++ uses start ++ uses end
      C.Decode _ start limit source -> uses start ++ uses limit ++ uses source
      C.Count base -> uses base
      C.Part base _ -> uses base
      C.Root base _ -> uses base
      _ -> []

type Methods = Map C.Link C.Procedure

demand :: Source -> Map C.Link (Body w)
       -> Methods -> [C.Link] -> Either String (Methods, Set.Set C.Link)
demand source pending = visit Set.empty
  where
    visit other done [] = Right (done, other)
    visit other done (link@(C.ObjectCode file _):rest)
      | file /= source = visit (Set.insert link other) done rest
      | Map.member link done = visit other done rest
      | Just (Body defining rev scope m def) <- Map.lookup link pending = do
          let locatedHere action = first ((physical "" defining ++ ": ") ++) action
              name = routineName def
          (sig, output) <- locatedHere (selectedMethod scope m)
          (method, more) <- case implementation def of
            Nothing -> (,[]) <$> locatedHere (external def sig output)
            Just block | Initialized{} <- output -> do
              (params, fields) <- readArm defining rev block
              code <- locatedHere (initializerBody scope name sig params fields)
              pure (C.Procedure C.PlacedLink (passing sig) [code], calls [code])
            Just block -> do
              body <- readBlock defining rev block
              case (output, reverse body) of
                -- The last statement must resolve to a transfer through a
                -- niladic bottom symbol. sequenceBody checks that contract.
                (Scalar C.Bottom, Behave{}:_) -> pure ()
                (Scalar C.Bottom, _) -> locatedHere (at name "expected a terminal bottom symbol invocation")
                (Scalar C.Void, _) -> pure ()
                _ -> unless (returns body) (locatedHere (at name "expected a final return"))
              code <- locatedHere (sequenceBody scope (parametersOf sig) output body)
              pure (C.Procedure (outputMode output) (passing sig) code, calls code)
          visit other (Map.insert link method done) (more ++ rest)
      | otherwise = Left "missing selected declaration"

returns :: [Statement] -> Bool
returns body = case reverse body of
  If _ yes no:_ -> returns yes && returns no
  ReturnView{}:_ -> True
  ReturnPlaced{}:_ -> True
  ForwardScopes{}:_ -> True
  Behave{}:_ -> True
  ReturnScope{}:_ -> True
  Return{}:_ -> True
  BuildRegion{}:_ -> True
  ReturnNull{}:_ -> True
  Case _ arms:_ -> all (returns . snd) arms
  _ -> False

sequenceBody :: Scope w -> Parameters w -> Result (Head w) -> [Statement] -> Either String [C.Statement]
sequenceBody _ _ _ [] = Right []
sequenceBody scope locals output (stmt:rest) = do
  (later, code) <- case stmt of
    ReceiveWords fields name inputs -> receiveWords scope locals fields name inputs
    ReceiveView dest name inputs -> receiveView scope locals dest name inputs
    ReceiveScopes dest name clause args ->
      receiveScopes scope locals output dest name clause args (fullLoanAt scope locals name) (fullWith scope name)
    Receive dest rhs -> receiveLoan scope locals output dest rhs
    Record dest ty owner fields -> bindRecord scope locals output dest ty owner fields
    Alias dest target -> bindAlias scope locals dest target
    ScalarRef key ty value -> bindScalarRef scope locals key ty value
    Let label expr -> bindValue scope locals label expr (fullWith scope)
    OwnHandle dest ty ctor inputs -> ownHandle scope locals dest ty ctor inputs
    Acquire dest ty callee inputs -> acquire scope locals dest ty callee inputs
    Construct label ty inputs Nothing -> construct scope locals label ty inputs
    Construct label ty inputs (Just owner) -> allocate scope locals output label ty inputs owner
    ReadPointer binding rhs placement ->
      bindPointer scope locals output binding rhs placement
    SuppliedBinding dest receiver name groups inputs ->
      bindSupplied scope locals dest receiver name groups inputs (checkGroup scope output name) (fullWith scope name)
    PlacedCall label name inputs owner role -> place scope locals output label name inputs owner role
    _ -> (locals,) <$> statement scope locals output stmt
  following <- sequenceBody scope later output rest
  pure (C.prepend code following)

fullLoanAt :: Scope w -> Parameters w -> Name -> Result (Head w) -> [Statement] -> Either String C.Value
fullLoanAt scope locals name result body = do
  unless (returns body) (at name "expected a full-scope result")
  C.FullScope C.LinkResult [] <$> sequenceBody scope (captures locals) result body

fullWith :: Scope w -> Name -> Parameters w -> [(C.Passing,Int)] -> Result (Head w) -> [Statement] -> Either String C.Value
fullWith scope name locals slots expected body = do
  unless (expected == Scalar C.Void || returns body) (at name "expected a callback return")
  C.FullScope (outputMode expected) slots <$> sequenceBody scope (captures locals) expected body

checkDiscard :: Scope w -> Name -> Either String ()
checkDiscard scope name@(Written _ ty) =
  unless (ty == "void" && builtinType scope name) (at name "expected void")

statement :: Scope w -> Parameters w -> Result (Head w) -> Statement -> Either String C.Statement
statement scope locals output (Case subject arms) =
  inspect scope locals subject arms (\inner -> sequenceBody scope inner output)
statement _ _ _ (ReadPointer (RefBinding name _ _ _) _ _) = at name "unsupported top-level pointer"
statement _ locals output (ReturnNull owner) = returnNull locals output owner
statement scope locals output (ReturnView fields) = returnView scope locals output fields
statement _ _ _ (ReceiveView dest _ _) = at dest "unsupported top-level view"
statement _ _ _ (ReceiveWords _ name _) = at name "unsupported top-level receipt"
statement _ _ _ (ReceiveScopes _ name _ _) = at name "unsupported top-level receipt"
statement _ _ _ (Alias dest _) = at dest "unsupported top-level alias"
statement _ _ _ (ScalarRef dest _ _) = at dest "unsupported top-level scalar reference"
statement _ _ _ (Receive dest _) = at dest "unsupported top-level receipt"
statement scope locals output (ReturnPlaced name inputs owner label) =
  forwardPlaced scope locals output name inputs owner label
statement scope locals output (ForwardScopes name inputs clause) =
  forwardScopes scope locals output name inputs clause
statement scope locals output (ReturnScope name clause body) = do
  (link, resultType) <- scopeReader scope locals output 1 name clause
  unless (resultType == output) (at name "wrong scoped result type or owner")
  supplied <- fullLoanAt scope locals name resultType body
  pure (C.ReturnLoan (C.Called (C.Invoke link C.MayFail [(C.HereReader, supplied)])))
-- Only a fresh result may initialize the caller's slots. Compare the
-- selected result after substituting its input owners in this scope.
statement scope locals output@Delivered{} (Return (Call name inputs)) = do
  (call, actual) <- invocation scope locals name inputs
  unless (actual == output) (at name "incompatible forwarded view")
  pure (C.ReturnLoan (C.Called call))
statement _ _ Delivered{} (Return (Local name)) = at name "expected a fresh view result"
statement _ _ Delivered{} (Return _) = Left "expected a fresh view result"
statement scope locals output@AbstractNullable{} (Return value) = returnLoan scope locals output value
statement scope locals output@AbstractResult{} (Return value) = returnLoan scope locals output value
statement scope locals output@PlacedPointer{} (Return value) = returnLoan scope locals output value
statement scope locals output@PlacedRecord{} (Return value) = returnLoan scope locals output value
statement scope locals output@WritableView{} (Return value) = returnLoan scope locals output value
statement scope locals output@ReadView{} (Return value) = returnLoan scope locals output value
statement scope locals output@Existing{} (Return value) = returnLoan scope locals output value
statement scope locals output (Rebind dest rhs discard) = do
  mapM_ (checkDiscard scope) discard
  rebind scope locals output dest rhs
statement scope locals _ (SetField dest field discard) = do
  mapM_ (checkDiscard scope) discard
  setField scope locals dest field
-- A double-brace arm or iteration invokes a fresh full scope immediately.
statement scope locals _ (LocalBlock (Written _ block)) = do
  body <- sequenceBody scope (captures locals) (Scalar C.Void) block
  pure (C.Deliver (C.ReadHere (C.FullScope C.Void [] body) []))
statement scope locals _ (Delay site@(Written _ block)) = do
  code <- traverse delayed block
  slots <- maybe (at site "unsupported deferred operand") pure (concat <$> traverse capture code)
  pure (C.Deferred slots code)
  where
    delayed (If test yes no) =
      C.If <$> condition scope locals test <*> traverse delayed yes <*> traverse delayed no
    delayed (Invoke name inputs (OrdinaryCall Nothing)) = deferredCall scope locals name inputs
    delayed stmt@SetField{} = statement scope locals (Scalar C.Void) stmt
    delayed _ = at site "unsupported deferred operation"

    -- Check the resolved operands. A supplier parameter or temporary
    -- in a shorter block is not necessarily live at full-scope exit.
    capture (C.If test yes no) = (++) <$> readSlot test <*> (concat <$> traverse capture (yes ++ no))
    -- A here input could still transfer out of an otherwise void call.
    capture (C.Call call) = ordinaryCall call
    capture (C.Update dest (C.Write _ _ rhs)) = (++) <$> readSlot dest <*> readSlot rhs
    capture _ = Nothing
    ordinaryCall (C.Invoke _ C.NoCheckedFailure args) = concat <$> traverse ordinaryInput args
    ordinaryCall _ = Nothing
    ordinaryInput (C.ProductRef, C.Called call) = ordinaryCall call
    ordinaryInput (C.ProductRef, v) = readSlot v
    ordinaryInput (C.ArrayLoan _, C.Parameter _) = Just []
    ordinaryInput (C.ArrayLoan _, C.AsArray _ slot) = readSlot slot
    ordinaryInput (C.Unsigned, v) = readSlot v
    ordinaryInput (C.Boolean, v) = readSlot v
    ordinaryInput _ = Nothing
    readSlot (C.Slot i) = Just [i]
    readSlot C.Parameter{} = Just []
    readSlot (C.SlotAt C.Parameter{} _) = Just []
    readSlot (C.Not x) = readSlot x
    readSlot C.EnumCode{} = Just []
    readSlot C.Truth{} = Just []
    readSlot (C.Part base _) = readSlot base
    readSlot (C.Read _ _ base) = readSlot base
    readSlot (C.Binary _ a b) = (++) <$> readSlot a <*> readSlot b
    readSlot _ = Nothing
statement scope locals output (While test body) =
  C.While <$> condition scope locals test <*> sequenceBody scope locals output body
statement _ _ output Leave = do
  unless (output == Scalar C.Void) (Left "expected a return value")
  pure C.Leave
statement scope locals output@Nullable{} (Return value) = returnLoan scope locals output value
statement _ _ _ (Record dest _ _ _) = at dest "unsupported top-level record"
statement scope locals output (If test yes no) =
  C.If <$> suppliedCondition scope locals (fullWith scope) test <*> run yes <*> run no
  where run = sequenceBody scope locals output
statement scope locals output (For name start end body) = do
  (inside, loop) <- beginLoop scope locals name start end
  loop <$> sequenceBody scope inside output body
statement scope locals output@Copied{} (Return (Call name inputs)) | hasInline inputs =
  forwardInline scope locals output Nothing name inputs
statement scope locals output@Copied{} (Return (Dotted receiver name inputs)) | hasInline inputs =
  forwardInline scope locals output (Just (Local receiver)) name inputs
statement scope locals output@Copied{} (Return value) = scalarReturn scope locals output value
statement scope locals _ (Assign dest value discard) = do
  mapM_ (checkDiscard scope) discard
  assignValue scope locals dest value
-- A local or a place alias has already selected its destination.
statement scope locals _ (Augment dest (Written site "<-:+") rhs) =
  assignValue scope locals dest (Binary (Local dest) (Written site "+") rhs)
statement _ _ _ (Augment _ op _) = at op "unsupported augmented transfer"
statement scope locals _ (Assert test) = C.Assert <$> condition scope locals test
statement _ _ _ (Let name _) = at name "unsupported top-level value"
statement scope locals _ (Store dest index rhs) = store scope locals dest index rhs
statement scope locals output@BorrowedArray{} (Return value) = returnLoan scope locals output value
statement scope locals output@Reference{} (Return value) = returnLoan scope locals output value
statement _ _ _ Return{} = Left "unsupported return"
statement scope locals output (BuildRegion width option roots) =
  buildRegion scope locals output width option roots
statement _ _ _ (OwnHandle dest _ _ _) = at dest "unsupported top-level handle"
statement _ _ _ (Acquire dest _ _ _) = at dest "unsupported top-level acquisition"
statement _ _ _ (SuppliedBinding _ _ label _ _) = at label "unsupported top-level supply"
statement _ _ _ (PlacedCall label _ _ _ _) = at label "unsupported top-level placement"
statement _ _ _ (Construct label _ _ _) = at label "unsupported top-level construction"
statement scope locals _ (Send subject name inputs suffix) = do
  trailing <- case suffix of
    OrdinaryCall discard -> Nothing <$ mapM_ (checkDiscard scope) discard
    FullBody body -> pure (Just body)
    SuppliedGroup{} -> at name "unsupported member group"
  (call, resultType) <- inlineCall scope locals (Just subject) name inputs trailing (fullWith scope name)
  case resultType of
    Scalar C.Void -> pure ()
    Copied{} -> pure ()
    _ -> at inputs "unsupported discarded result"
  pure (C.Call call)
statement scope locals output (Protect body failure@(Written _ key) ty handler) = do
  checkIOException scope ty
  -- The current catch consumes a status without inspecting the exception.
  case handler of
    [] -> C.Protect <$> run body <*> pure []
    [Return Numeral{}] -> C.Protect <$> run body <*> run handler
    [Return (Call (Written _ label) (Written _ [Literal _]))]
      | key /= label -> C.Protect <$> run body <*> run handler
    _ -> at failure "unsupported catch body"
  where
    run = sequenceBody scope locals output
statement scope locals _ (SetInstalled cap member field rhs) =
  updateInstalled scope locals cap member field rhs
statement scope locals _ (Initialize cap member inputs) = initialize scope locals cap member inputs
-- This direct body has no captured slots and no preparation effects.
-- Its return belongs to the particular installing Boolean invocation.
statement scope _ (Copied Boolean) (InstallHere cap member [Return (Flag answer)]) =
  C.InstallExit <$> exitSymbol scope cap member <*> pure answer
statement _ _ _ (InstallHere _ member _) = at member "unsupported here installation"
statement scope _ _ (Behave cap member (Written _ [])) = C.Behave <$> exitSymbol scope cap member
statement _ _ _ (Behave _ member _) = at member "expected a niladic invocation"
statement scope locals _ (BorrowView cap member src) = installView scope locals cap member src
statement scope _ _ (Install sym ty inputs) = install scope sym ty inputs
statement scope locals output (Invoke name inputs body@FullBody{}) =
  invokeInline scope locals output name inputs [([],body)]
statement scope locals output (Invoke name inputs (SuppliedGroup group)) = do
  body <- C.Callback [] <$> checkGroup scope output name group locals
  (call, resultType) <- suppliedCall scope locals name inputs body
  unless (resultType == Scalar C.Void) (at inputs "expected a void call")
  pure (C.Call call)
statement scope locals _ (Invoke name inputs (OrdinaryCall Nothing))
  | Just invocationHere <- hereInvocation scope locals ReturnsVoid name inputs = C.Deliver <$> invocationHere
statement scope locals output (Invoke name inputs (OrdinaryCall Nothing)) | hasInline inputs =
  invokeInline scope locals output name inputs []
statement scope locals _ (Invoke name inputs@(Written _ args) (OrdinaryCall discard)) = do
  mapM_ (checkDiscard scope) discard
  target <- unshadowed scope locals name
  case (target, contributions scope target, args) of
    (Builtin AppendUtf8, [], _) -> appendPiece scope locals inputs
    (Builtin ProcessExit, [], [arg]) -> C.Exit <$> scalarInput scope locals Int32Value arg
    _ -> do
      (call, resultType) <- if hasInline inputs
        then inlineCall scope locals Nothing name inputs Nothing (fullWith scope name)
        else invocation scope locals name inputs
      case (discard,resultType) of
        (_,Scalar C.Void) -> pure ()
        (_,Scalar C.Bottom) -> pure ()
        (Just _,Copied{}) -> pure ()
        (Just _,WritableView{}) -> pure ()
        (Just _,ReadView{}) -> pure ()
        (Just _,Existing{}) -> pure ()
        _ -> at inputs "unsupported discarded result"
      pure (C.Call call)

invokeInline :: Scope w -> Parameters w -> Result (Head w) -> Name -> Written [Expr]
             -> [([Name], CallTail)] -> Either String C.Statement
invokeInline scope locals output name inputs groups =
  snd <$> bindSupplied scope locals NoResult Nothing name groups inputs
    (checkGroup scope output name) (fullWith scope name)

checkGroup :: Scope w -> Result (Head w) -> Name -> [Statement] -> Parameters w -> Either String [C.Statement]
checkGroup scope output name supplied locals = do
  body <- sequenceBody scope locals (Scalar C.Void) supplied
  when (installs body) (at name "installation in a single-brace callback")
  unless (output == Scalar C.Void || not (C.leaves body)) (at name "unsupported supplier return")
  pure body

forwardInline :: Scope w -> Parameters w -> Result (Head w) -> Maybe Expr -> Name -> Written [Expr]
              -> Either String C.Statement
forwardInline scope locals output receiver name inputs = do
  (call,result) <- inlineCall scope locals receiver name inputs Nothing (fullWith scope name)
  unless (result == output) (at name "wrong inline call result")
  pure (C.ReturnValue (C.Called call))

installs :: [C.Statement] -> Bool
installs = C.within isInstall
  where
    isInstall C.InstallExit{} = True
    isInstall C.BorrowView{} = True
    isInstall C.Install{} = True
    isInstall C.Initialize{} = True
    isInstall _ = False

exitSymbol :: Scope w -> Name -> Name -> Either String C.Binding
exitSymbol scope cap member@(Written _ label) = do
  key <- lookupName scope cap
  case [slot | BottomHere field sym <- contributions scope key, field == label
             , Just slot <- [symbolBinding sym]] of
    [slot] -> pure slot
    _ -> at member "unsupported bottom-returning symbol"
