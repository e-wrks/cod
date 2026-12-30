module CoD.Resolve (translate) where

import CoD.Body
import CoD.Calls
import qualified CoD.Cpp as C
import CoD.Declaration
import CoD.Header
import CoD.Sources (Source, Revision, Closure, physical)
import CoD.World
import Control.Monad (unless)
import Data.Bifunctor (first)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (catMaybes)
import qualified Data.Set as Set

data Pending = Pending Source Revision Scope Definition

translate :: Closure -> Either String C.Program
translate files = do
  units <- formClosure files
  let fields = [C.Field n | Unit _ _ _ items <- units, (n, Binding _ _) <- items]
      slots = [n | Unit _ _ _ items <- units, (n, Define (Declaration _ _ Symbol{})) <- items]
      table = signatures units
      pending = Map.fromList
        [(C.Method n, Pending source rev scope def)
        | Unit source rev scope items <- units
        , (n, Define (Declaration _ _ def@Routine{})) <- items]
  prefix <- concat <$> traverse (begin table) units
  methods <- demand table pending Map.empty (calls prefix)
  pure (C.Program fields slots (Map.toList methods) prefix)
  where
    begin table (Unit source _ scope items) =
      first ((physical "" source ++ ": ") ++) (catMaybes <$> traverse (execute table scope) items)
    execute table scope (n, Binding _ value) = Just . C.Set (C.Field n) <$> condition table scope Map.empty value
    execute table scope (_, Execute stmt) = Just <$> statement table scope Map.empty (Scalar C.Void) stmt
    execute _ _ (_, Define _) = Right Nothing

-- Only selected calls create work. Include both guards and status producers.
calls :: [C.Statement] -> [C.Method]
calls = concatMap $ \stmt -> case stmt of
  C.Set _ value -> uses value
  C.ReturnValue value -> uses value
  C.Let _ value -> uses value
  C.Assert value -> uses value
  C.Change dest value -> uses dest ++ uses value
  C.Builder{} -> []
  C.BuildRegion{} -> []
  C.Acquire _ inv -> targets inv
  C.OwnHandle _ m -> [m]
  C.Install _ m -> [m]
  C.Deliver{} -> []
  C.Protect body handler -> calls body ++ calls handler
  C.Match _ _ absent present -> calls absent ++ calls present
  C.ReturnNull -> []
  C.PassOwner _ _ inv -> targets inv
  C.Allocate _ size _ -> uses size
  C.Loop _ lower upper body -> uses lower ++ uses upper ++ calls body
  C.StoreByte target i value -> uses target ++ uses i ++ uses value
  C.ReturnLoan{} -> []
  C.Append{} -> []
  C.Snapshot{} -> []
  C.Exit value -> producer value
  C.Return value -> producer value
  C.Call inv -> targets inv
  C.If test yes no -> uses test ++ calls yes ++ calls no
  C.Leave -> []
  C.Rebind dest rhs -> uses dest ++ uses rhs
  C.Update dest (C.Write _ _ rhs) -> uses dest ++ uses rhs
  C.While test body -> uses test ++ calls body
  where
    producer (C.Constant _) = []
    producer (C.Result inv) = targets inv
    targets (C.Invoke m args) = m : concatMap uses args
    uses value = case value of
      C.New _ _ _ writes -> concat [uses rhs | C.Write _ _ rhs <- writes]
      C.AsBytes target -> uses target
      C.Read _ _ target -> uses target
      C.Callback body -> calls body
      C.Called inv -> targets inv
      C.Choose test yes no -> uses test ++ uses yes ++ uses no
      C.Not test -> uses test
      C.Binary _ x y -> uses x ++ uses y
      C.ByteAt base i -> uses base ++ uses i
      C.ByteCount base -> uses base
      C.Root base -> uses base
      _ -> []

type Methods = Map C.Method C.Procedure

demand :: Signatures -> Map C.Method Pending -> Methods -> [C.Method] -> Either String Methods
demand _ _ done [] = Right done
demand table pending done (m:rest)
  | Map.member m done = demand table pending done rest
  | Just (Pending source rev scope def) <- Map.lookup m pending = do
      let locatedHere action = first ((physical "" source ++ ": ") ++) action
          name = routineName def
      (sig, output) <- locatedHere (selectedMethod table m)
      (method, more) <- case implementation def of
        Nothing -> (,[]) <$> locatedHere (external def sig output)
        Just block -> do
          body <- readBlock source rev block
          unless (output == Scalar C.Void || returns body) (locatedHere (at name "expected a final return"))
          code <- locatedHere (sequenceBody table scope (parametersOf sig) output body)
          pure (C.Procedure (outputMode output) (passing sig) code, calls code)
      demand table pending (Map.insert m method done) (more ++ rest)
  | otherwise = Left "missing selected declaration"
  where
    returns body = case reverse body of
      If _ yes no:_ -> returns yes && returns no
      Return{}:_ -> True
      BuildRegion{}:_ -> True
      ReturnNull{}:_ -> True
      Match _ absent _ present:_ -> returns absent && returns present
      _ -> False

sequenceBody :: Signatures -> Scope -> Parameters -> Result -> [Statement] -> Either String [C.Statement]
sequenceBody _ _ _ _ [] = Right []
sequenceBody table scope locals output (stmt:rest) = do
  (later, code) <- case stmt of
    Record dest ty owner fields -> bindRecord table scope locals output dest ty owner fields
    Let label expr -> bindValue table scope locals label expr
    OwnHandle dest ty ctor inputs -> ownHandle table scope locals dest ty ctor inputs
    Acquire dest ty callee inputs -> acquire table scope locals dest ty callee inputs
    Construct label ty inputs Nothing -> construct scope locals label ty inputs
    Construct label ty inputs (Just owner) -> allocate table scope locals output label ty inputs owner
    ReadPointer binding rhs placement ->
      bindPointer table scope locals output binding rhs placement
    PlacedCall label name inputs owner role -> place table scope locals output label name inputs owner role
    _ -> (locals,) <$> statement table scope locals output stmt
  (code:) <$> sequenceBody table scope later output rest

statement :: Signatures -> Scope -> Parameters -> Result -> Statement -> Either String C.Statement
statement table scope locals output (Match subject absent binding present) = do
  (inside, value, slot) <- matchPointer scope locals subject binding
  C.Match value slot <$> sequenceBody table scope locals output absent
                <*> sequenceBody table scope inside output present
statement _ _ _ _ (ReadPointer (RefBinding name _ _ _) _ _) = at name "unsupported top-level pointer"
statement _ _ locals output (ReturnNull owner) = returnNull locals output owner
statement _ scope locals output@Existing{} (Return value) = returnLoan scope locals output value
statement _ scope locals _ (Rebind dest rhs) = rebind scope locals dest rhs
statement table scope locals _ (SetField dest field) = setField table scope locals dest field
statement table scope locals output (While test body) =
  C.While <$> condition table scope locals test <*> sequenceBody table scope locals output body
statement _ _ _ output Leave = do
  unless (output == Scalar C.Void) (Left "expected a return value")
  pure C.Leave
statement _ scope locals output@Nullable{} (Return value) = returnLoan scope locals output value
statement _ _ _ _ (Record dest _ _ _) = at dest "unsupported top-level record"
statement table scope locals output (If test yes no) =
  C.If <$> condition table scope locals test <*> run yes <*> run no
  where run = sequenceBody table scope locals output
statement table scope locals output (For name start end body) = do
  (inside, loop) <- beginLoop table scope locals name start end
  loop <$> sequenceBody table scope inside output body
statement table scope locals output@Copied{} (Return value) = scalarReturn table scope locals output value
statement table scope locals _ (Assign dest value) = assignValue table scope locals dest value
statement table scope locals _ (Assert test) = C.Assert <$> condition table scope locals test
statement _ _ _ _ (Let name _) = at name "unsupported top-level value"
statement table scope locals _ (Store dest index rhs) = store table scope locals dest index rhs
statement _ scope locals output@Reference{} (Return value) = returnLoan scope locals output value
statement table scope locals output (Return value) = do
  unless (output == Scalar C.Int32Result) (Left "unexpected status return")
  C.Return <$> status table scope locals value
statement _ scope locals output (BuildRegion width option root ty fields) =
  buildRegion scope locals output width option root ty fields
statement _ _ _ _ (OwnHandle dest _ _ _) = at dest "unsupported top-level handle"
statement _ _ _ _ (Acquire dest _ _ _) = at dest "unsupported top-level acquisition"
statement _ _ _ _ (PlacedCall label _ _ _ _) = at label "unsupported top-level placement"
statement _ _ _ _ (Construct label _ _ _) = at label "unsupported top-level construction"
statement table scope locals _ (Send subject name inputs) = do
  (call, resultType) <- memberCall table scope locals subject name inputs
  unless (resultType == Scalar C.Void) (at inputs "expected a void method")
  pure (C.Call call)
statement table scope locals output (Protect body failure@(Written _ key) ty handler) = do
  checkIOException scope ty
  -- The current catch consumes a status without inspecting the exception.
  case handler of
    [] -> C.Protect <$> run body <*> pure []
    [Return Numeral{}] -> C.Protect <$> run body <*> run handler
    [Return (Call (Written _ label) (Written _ [Literal _]))]
      | key /= label -> C.Protect <$> run body <*> run handler
    _ -> at failure "unsupported catch body"
  where
    run = sequenceBody table scope locals output
statement table scope _ _ (Install sym ty inputs) = install table scope sym ty inputs
statement table scope locals _ (Invoke name inputs (Just supplied)) = do
  body <- sequenceBody table scope locals (Scalar C.Void) supplied
  (call, resultType) <- suppliedCall table scope locals name inputs body
  unless (resultType == Scalar C.Void) (at inputs "expected a void call")
  pure (C.Call call)
statement _ _ locals _ (Invoke name (Written _ []) Nothing)
  | Just target <- hereFormal locals name = pure (C.Deliver target)
statement table scope locals _ (Invoke name inputs@(Written _ args) Nothing) = do
  target <- unshadowed scope locals name
  case (target, Set.toList (contributions scope target), args) of
    (Builtin AppendUtf8, [], _) -> appendPiece scope locals inputs
    (Builtin ProcessExit, [], [arg]) -> C.Exit <$> status table scope locals arg
    _ -> do
      (call, resultType) <- invocation table scope locals name inputs
      unless (resultType == Scalar C.Void) (at inputs "expected a void call")
      pure (C.Call call)

status :: Signatures -> Scope -> Parameters -> Expr -> Either String C.Status
status table scope locals (Call name inputs) = do
  (call, output) <- invocation table scope locals name inputs
  unless (output == Scalar C.Int32Result) (at name "expected an Int32 status")
  pure (C.Result call)
status _ _ _ (Numeral n Nothing) = C.Constant <$> bounded n
status _ _ _ _ = Left "expected an Int32 status"
