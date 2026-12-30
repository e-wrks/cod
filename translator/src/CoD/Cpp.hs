-- Standalone C++ for one launch. No lookup of CoD names in this tree.
module CoD.Cpp where

import Data.ByteString (ByteString)
import qualified Data.ByteString as B
import Data.Int (Int32)
import Data.List (intercalate)
import Data.Word (Word64)
import Numeric (showHex)

newtype Method = Method Int deriving (Eq, Ord, Show)
newtype Field = Field Int deriving (Eq, Show)
data Relation = Equal | Greater | AtMost deriving (Eq, Show)
data Passing = TextLoan | BuilderRef | ConstBuilderRef | BytesLoan | Here | Handle | Unsigned | ProductRef deriving Eq
data Value = Argument Word64 | Image ByteString | Parameter Int | Local Int
           | Number Word64 | Root Value
           | Current Int | Callback [Statement]
data Count = Argc | ByteCount Value | ByteAt Value Word64
data Condition = CompareCount Count Relation Word64
data Invocation = Invoke Method [Value]
data Status = Constant Int32 | Result Invocation
data Statement = Set Field Condition | If Condition [Statement]
               | Call Invocation | Exit Status | Return Status
               | Builder Int | Snapshot Int Value | Append Value Value Passing
               | Place Int Invocation | Allocate Int Value Word64
               | Loop Int Word64 Value [Statement] | StoreByte Value Value Value Value
               | ReturnLoan Value | Install Int Method | Deliver Value
               | Acquire Int Invocation | BuildRegion Value [Int]
               | Protect [Statement] [Statement]
data Output = Void | Int32Result | ByteResult | HandleResult | RegionResult deriving Eq
data Native = Open | Unary | WithBytes
data Procedure = Procedure Output [Passing] [Statement] | External String Native
data Program = Program [Field] [Int] [(Method, Procedure)] [Statement]

render :: Program -> String
render (Program fields slots methods start) = unlines $
  [ "#include <cstdint>"
  , "#include <cstdlib>"
  , "#include <functional>"
  , "#include <string>"
  , "#include <string_view>"
  , "#include <vector>"
  , "struct Builder { std::string bytes; };"
  ] ++ ["#include \"region.hpp\"" | any regional methods] ++ support ++
  [ ""
  , "struct Program {"
  , "  std::uint64_t argc;"
  , "  char** argv;"
  , "  std::string_view argument(std::uint64_t i) const {"
  , "    if (i >= argc) std::abort();"
  , "    return argv[i];"
  , "  }"
  ] ++ ["  bool " ++ field f ++ "{};" | f <- fields]
    ++ ["  void* " ++ slot i ++ "{};" | i <- slots]
    ++ concatMap (uncurry (procedure . method)) methods
    ++ procedure "run" (Procedure Void [] start) ++
  [ "};"
  , ""
  , "int main(int argc, char** argv) {"
  , "  try { Program{static_cast<std::uint64_t>(argc), argv}.run(); }"
  , "  catch (...) { std::abort(); }"
  , "}"
  ]
  where
    regional (_, Procedure out inputs _) = out == RegionResult || ProductRef `elem` inputs
    regional _ = False
    support = case [decl link shape | (_, External link shape) <- methods] of
      [] -> ["using Bytes = std::vector<std::uint8_t>;", "struct IOException { int error; };"]
      native -> "#include \"delivery.hpp\"" : concat native
    decl link Open =
      ["extern \"C\" NativeStatus cod_new_" ++ link ++ "(void**);"
      ,"extern \"C\" void cod_dispose_" ++ link ++ "(void*);"]
    decl link Unary = ["extern \"C\" NativeStatus cod_native_" ++ link ++ "(void*);"]
    decl link WithBytes = ["extern \"C\" NativeStatus cod_native_" ++ link ++ "(void*, NativeInput);"]
    slot i = "slot" ++ show i
    field (Field n) = "v" ++ show n
    method (Method n) = "p" ++ show n
    result Void = "void"
    result Int32Result = "std::int32_t"
    result ByteResult = "const Bytes&"
    result RegionResult = "std::unique_ptr<Region>"
    result HandleResult = "Resource"
    passing Unsigned = "std::uint64_t"
    passing ProductRef = "Location"
    passing Here = "const std::function<void()>&"
    passing Handle = "void*"
    passing TextLoan = "std::string_view"
    passing BuilderRef = "Builder&"
    passing ConstBuilderRef = "const Builder&"
    passing BytesLoan = "const Bytes&"
    procedure name (External link shape) = case shape of
      Open -> ["  Resource " ++ name ++ "() {"
              ,"    return acquire(cod_new_" ++ link ++ ", cod_dispose_" ++ link ++ ");", "  }"]
      Unary -> ["  void " ++ name ++ "(void* handle) {"
               ,"    check_status(cod_native_" ++ link ++ "(handle));", "  }"]
      WithBytes -> ["  void " ++ name ++ "(void* handle, const Bytes& bytes) {"
                   ,"    check_status(cod_native_" ++ link ++ "(handle, borrow(bytes)));", "  }"]
    procedure name (Procedure output formals body) =
      let args = ["[[maybe_unused]] " ++ passing ty ++ " x" ++ show i | (i,ty) <- zip [0::Int ..] formals]
          dest = ["Bytes& destination" | output == ByteResult]
      in ["  " ++ result output ++ " " ++ name ++ "(" ++ intercalate ", " (dest ++ args) ++ ") {"]
         ++ statements "    " body ++ ["  }"]
    statements indent body = concat (zipWith (emit indent) [0::Int ..] body)
    emit indent position stmt = case stmt of
      Acquire n inv ->
        [indent ++ "std::unique_ptr<Region> " ++ local n ++ ";"] ++
        application indent inv (\rhs -> [local n ++ " = " ++ rhs ++ ";"])
      BuildRegion width order ->
        [indent ++ "return make_region(" ++ value width ++ ", {"
         ++ intercalate ", " (map show order) ++ "});"]
      Install n m -> [indent ++ "Installation installed" ++ show position ++ "{" ++ slot n
                      ++ ", " ++ method m ++ "()};"]
      Deliver f -> [indent ++ value f ++ "();"]
      Protect body handler -> [indent ++ "try {"] ++ statements ("  " ++ indent) body
        ++ [indent ++ "} catch (const IOException&) {"] ++ statements ("  " ++ indent) handler
        ++ [indent ++ "}"]
      Set f val -> [indent ++ field f ++ " = " ++ condition val ++ ";"]
      If test body -> [indent ++ "if (" ++ condition test ++ ") {"]
                    ++ statements ("  " ++ indent) body ++ [indent ++ "}"]
      Builder n -> [indent ++ "[[maybe_unused]] Builder " ++ local n ++ "{};"]
      Snapshot n src -> [indent ++ "const std::string " ++ local n ++ " = " ++ value src ++ ".bytes;"]
      Append dest src mode ->
        let suffix = case mode of
              TextLoan -> ""
              _ -> ".bytes"
        in [indent ++ value dest ++ ".bytes.append(" ++ value src ++ suffix ++ ");"]
      Place n (Invoke m args) ->
        let dest = "b" ++ show n
            inputs = zipWith (\i arg -> ("a" ++ show n ++ "_" ++ show i, value arg)) [0::Int ..] args
            bindings = ["auto&& " ++ key ++ " = " ++ rhs ++ ";" | (key,rhs) <- inputs]
            code = "[[maybe_unused]] const Bytes& " ++ local n ++ " = " ++ method m ++ "("
                    ++ intercalate ", " (dest : map fst inputs) ++ ");"
        in map (indent ++) (bindings ++ ["Bytes " ++ dest ++ ";", code])
      Allocate n src fill -> map (indent ++)
        ["auto& " ++ local n ++ " = destination;"
        ,local n ++ ".assign(" ++ value src ++ ".size(), " ++ show fill ++ ");"]
      Loop n lower end body ->
        let i = local n; limit = "limit" ++ show n
        in [indent ++ "const auto " ++ limit ++ " = " ++ value end ++ ".size();"
           ,indent ++ "for (std::uint64_t " ++ i ++ " = " ++ show lower ++ "ULL; " ++ i ++ " < " ++ limit ++ "; ++" ++ i ++ ") {"]
           ++ statements ("  " ++ indent) body ++ [indent ++ "}"]
      StoreByte dest index src pos -> map (indent ++)
        ["{", "  const auto index = " ++ value index ++ ";"
        ,"  if (index >= " ++ value dest ++ ".size()) std::abort();"
        ,"  const auto byte = static_cast<std::uint8_t>(" ++ value src ++ ".at(" ++ value pos ++ "));"
        ,"  " ++ value dest ++ "[index] = byte;", "}"]
      ReturnLoan src -> [indent ++ "return " ++ value src ++ ";"]
      Call invocation -> application indent invocation (\rhs -> [rhs ++ ";"])
      Return status -> prepare indent status (\rhs -> ["return " ++ rhs ++ ";"])
      -- C exit skips automatic objects, including full-scope cleanup.
      Exit status -> prepare indent status (\rhs ->
        ["const std::int32_t status = " ++ rhs ++ ";", "std::exit(status);"])
    prepare indent (Constant n) finish = [indent ++ "{"] ++
      map ((indent ++ "  ") ++) (finish (show n)) ++ [indent ++ "}"]
    prepare indent (Result invocation) finish = application indent invocation finish
    -- C++ argument evaluation order cannot supply CoD source order.
    arguments = zipWith (\i arg -> ("a" ++ show i, value arg)) [0::Int ..]
    application indent (Invoke m args) finish =
      let inputs = arguments args
          bindings = ["auto&& " ++ name ++ " = " ++ operand ++ ";" | (name,operand) <- inputs]
          rhs = method m ++ "(" ++ intercalate ", " (map fst inputs) ++ ")"
      in [indent ++ "{"] ++ map ((indent ++ "  ") ++) (bindings ++ finish rhs) ++ [indent ++ "}"]
    -- Views borrow immutable launch, image or lexical snapshot bytes.
    -- Builder references denote the stable object, never its buffer.
    local n = "l" ++ show n
    value (Number n) = show n ++ "ULL"
    value (Root owner) = value owner ++ "->root()"
    value (Current i) = "current(" ++ slot i ++ ")"
    value (Callback body) = "[&]() {\n" ++ unlines (statements "          " body) ++ "        }"
    value (Local n) = local n
    value (Argument i) = "argument(" ++ show i ++ "ULL)"
    value (Parameter i) = "x" ++ show i
    value (Image bytes) = "std::string_view{\"" ++ concatMap escape (B.unpack bytes)
                       ++ "\", " ++ show (B.length bytes) ++ "}"
    escape b = "\\x" ++ showHex b ""
    count (ByteAt src i) = value src ++ ".at(" ++ show i ++ "ULL)"
    count Argc = "argc"
    count (ByteCount arg) = value arg ++ ".size()"
    condition (CompareCount lhs relation n) = count lhs ++ " " ++ operator relation ++ " " ++ show n ++ "ULL"
    operator Equal = "=="
    operator Greater = ">"
    operator AtMost = "<="
