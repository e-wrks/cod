module CoD.Resolve (translate) where

import CoD.Body
import CoD.Calls
import qualified CoD.Cpp as C
import CoD.Declaration
import CoD.Header
import CoD.Sources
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
    execute _ scope (n, Binding _ value) = Just . C.Set (C.Field n) <$> condition scope Map.empty value
    execute table scope (_, Execute stmt) = Just <$> statement table scope Map.empty (Scalar C.Void) stmt
    execute _ _ (_, Define _) = Right Nothing

-- Only selected calls create work. Include both guards and status producers.
calls :: [C.Statement] -> [C.Method]
calls = concatMap $ \stmt -> case stmt of
  C.Set{} -> []
  C.Builder{} -> []
  C.BuildRegion{} -> []
  C.Acquire _ inv -> targets inv
  C.Place _ inv -> targets inv
  C.Install _ m -> [m]
  C.Deliver{} -> []
  C.Protect body handler -> calls body ++ calls handler
  C.Allocate{} -> []
  C.Loop _ _ _ body -> calls body
  C.StoreByte{} -> []
  C.ReturnLoan{} -> []
  C.Append{} -> []
  C.Snapshot{} -> []
  C.Exit value -> producer value
  C.Return value -> producer value
  C.Call inv -> targets inv
  C.If _ body -> calls body
  where
    producer (C.Constant _) = []
    producer (C.Result inv) = targets inv
    targets (C.Invoke m args) = m : concat [calls body | C.Callback body <- args]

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
      Return{}:_ -> True
      BuildRegion{}:_ -> True
      _ -> False

sequenceBody :: Signatures -> Scope -> Parameters -> Result -> [Statement] -> Either String [C.Statement]
sequenceBody _ _ _ _ [] = Right []
sequenceBody table scope locals output (stmt:rest) = do
  (later, code) <- case stmt of
    Acquire dest ty callee inputs -> acquire table scope locals dest ty callee inputs
    Construct label ty inputs Nothing -> construct scope locals label ty inputs
    Construct label ty inputs (Just owner) -> allocate scope locals output label ty inputs owner
    PlacedCall label name inputs owner role -> place table scope locals label name inputs owner role
    _ -> (locals,) <$> statement table scope locals output stmt
  (code:) <$> sequenceBody table scope later output rest

statement :: Signatures -> Scope -> Parameters -> Result -> Statement -> Either String C.Statement
statement table scope locals output (If test body) =
  C.If <$> condition scope locals test <*> sequenceBody table scope locals output body
statement table scope locals output (For name start end body) = do
  (inside, loop) <- beginLoop scope locals name start end
  loop <$> sequenceBody table scope inside output body
statement _ scope locals _ (Store dest index rhs) = store scope locals dest index rhs
statement _ scope locals output@Reference{} (Return value) = returnLoan scope locals output value
statement table scope locals output (Return value) = do
  unless (output == Scalar C.Int32Result) (Left "unexpected status return")
  C.Return <$> status table scope locals value
statement _ scope locals output (BuildRegion width option root ty fields) =
  buildRegion scope locals output width option root ty fields
statement _ _ _ _ (Acquire dest _ _ _) = at dest "unsupported top-level acquisition"
statement _ _ _ _ (PlacedCall label _ _ _ _) = at label "unsupported top-level placement"
statement _ _ _ _ (Construct label _ _ _) = at label "unsupported top-level construction"
statement table scope locals _ (Send subject name inputs) = do
  (call, resultType) <- memberCall table scope locals subject name inputs
  unless (resultType == Scalar C.Void) (at inputs "expected a void method")
  pure (C.Call call)
statement table scope locals output (Protect body failure ty handler) = do
  checkIOException scope ty
  -- The current catch consumes a status without inspecting the exception.
  case handler of
    [] -> C.Protect <$> run body <*> pure []
    [Return Numeral{}] -> C.Protect <$> run body <*> run handler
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

condition :: Scope -> Parameters -> Expr -> Either String C.Condition
condition scope locals (Compare lhs op@(Written site spelling) rhs) = do
  count <- measure scope locals lhs
  operation <- unshadowed scope locals (Written site ("(" <> spelling <> ")"))
  unless (Set.null (contributions scope operation)) (at op "unsupported comparison overload")
  case (operation, rhs) of
    (Builtin Equal, Numeral n Nothing) -> C.CompareCount count C.Equal <$> bounded n
    (Builtin Greater, Numeral n Nothing) -> C.CompareCount count C.Greater <$> bounded n
    (Builtin AtMost, Numeral n Nothing) -> C.CompareCount count C.AtMost <$> bounded n
    _ -> at op "unsupported comparison"
condition _ _ _ = Left "expected a count comparison"
