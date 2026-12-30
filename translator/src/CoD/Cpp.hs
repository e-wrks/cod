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
data Passing = TextLoan | BuilderRef | ConstBuilderRef
data Value = Argument Word64 | Image ByteString | Parameter Int | Local Int
data Count = Argc | ByteCount Value
data Condition = CompareCount Count Relation Word64
data Invocation = Invoke Method [Value]
data Status = Constant Int32 | Result Invocation
data Statement = Set Field Condition | If Condition [Statement]
               | Call Invocation | Exit Status | Return Status
               | Builder Int | Snapshot Int Value | Append Value Value Passing
data Output = Void | Int32Result deriving Eq
data Procedure = Procedure Output [Passing] [Statement]
data Program = Program [Field] [(Method, Procedure)] [Statement]

render :: Program -> String
render (Program fields methods start) = unlines $
  [ "#include <cstdint>"
  , "#include <cstdlib>"
  , "#include <string>"
  , "#include <string_view>"
  , "struct Builder { std::string bytes; };"
  , ""
  , "struct Program {"
  , "  std::uint64_t argc;"
  , "  char** argv;"
  , "  std::string_view argument(std::uint64_t i) const {"
  , "    if (i >= argc) std::abort();"
  , "    return argv[i];"
  , "  }"
  ] ++ ["  bool " ++ field f ++ "{};" | f <- fields]
    ++ concatMap (uncurry (procedure . method)) methods
    ++ procedure "run" (Procedure Void [] start) ++
  [ "};"
  , ""
  , "int main(int argc, char** argv) {"
  , "  Program{static_cast<std::uint64_t>(argc), argv}.run();"
  , "}"
  ]
  where
    field (Field n) = "v" ++ show n
    method (Method n) = "p" ++ show n
    result Void = "void"
    result Int32Result = "std::int32_t"
    passing TextLoan = "std::string_view"
    passing BuilderRef = "Builder&"
    passing ConstBuilderRef = "const Builder&"
    procedure name (Procedure output formals body) =
      let args = ["[[maybe_unused]] " ++ passing ty ++ " x" ++ show i | (i,ty) <- zip [0::Int ..] formals]
      in ["  " ++ result output ++ " " ++ name ++ "(" ++ intercalate ", " args ++ ") {"]
         ++ statements "    " body ++ ["  }"]
    statements indent = concatMap (emit indent)
    emit indent stmt = case stmt of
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
      Call invocation -> application indent invocation (\rhs -> [rhs ++ ";"])
      Return status -> prepare indent status (\rhs -> ["return " ++ rhs ++ ";"])
      -- C exit skips automatic objects, including full-scope cleanup.
      Exit status -> prepare indent status (\rhs ->
        ["const std::int32_t status = " ++ rhs ++ ";", "std::exit(status);"])
    prepare indent (Constant n) finish = [indent ++ "{"] ++
      map ((indent ++ "  ") ++) (finish (show n)) ++ [indent ++ "}"]
    prepare indent (Result invocation) finish = application indent invocation finish
    -- C++ argument evaluation order cannot supply CoD source order.
    application indent (Invoke m args) finish =
      let inputs = zipWith (\i arg -> ("a" ++ show i, value arg)) [0::Int ..] args
          bindings = ["auto&& " ++ name ++ " = " ++ operand ++ ";" | (name,operand) <- inputs]
          rhs = method m ++ "(" ++ intercalate ", " (map fst inputs) ++ ")"
      in [indent ++ "{"] ++ map ((indent ++ "  ") ++) (bindings ++ finish rhs) ++ [indent ++ "}"]
    -- Views borrow immutable launch, image or lexical snapshot bytes.
    -- Builder references denote the stable object, never its buffer.
    local n = "l" ++ show n
    value (Local n) = local n
    value (Argument i) = "argument(" ++ show i ++ "ULL)"
    value (Parameter i) = "x" ++ show i
    value (Image bytes) = "std::string_view{\"" ++ concatMap escape (B.unpack bytes)
                       ++ "\", " ++ show (B.length bytes) ++ "}"
    escape b = "\\x" ++ showHex b ""
    count Argc = "argc"
    count (ByteCount arg) = value arg ++ ".size()"
    condition (CompareCount lhs relation n) = count lhs ++ " " ++ operator relation ++ " " ++ show n ++ "ULL"
    operator Equal = "=="
    operator Greater = ">"
    operator AtMost = "<="
