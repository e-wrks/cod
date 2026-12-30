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
data Text = Argument Word64 | Image ByteString | Parameter Int
data Count = Argc | ByteCount Text
data Condition = CompareCount Count Relation Word64
data Invocation = Invoke Method [Text]
data Status = Constant Int32 | Result Invocation
data Statement = Set Field Condition | If Condition [Statement]
               | Call Invocation | Exit Status | Return Status
data Output = Void | Int32Result deriving Eq
data Procedure = Procedure Output Int [Statement]
data Program = Program [Field] [(Method, Procedure)] [Statement]

render :: Program -> String
render (Program fields methods start) = unlines $
  [ "#include <cstdint>"
  , "#include <cstdlib>"
  , "#include <string_view>"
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
    ++ procedure "run" (Procedure Void 0 start) ++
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
    procedure name (Procedure output arity body) =
      let args = ["[[maybe_unused]] std::string_view x" ++ show i | i <- [0..arity-1]]
      in ["  " ++ result output ++ " " ++ name ++ "(" ++ intercalate ", " args ++ ") {"]
         ++ statements "    " body ++ ["  }"]
    statements indent = concatMap (emit indent)
    emit indent stmt = case stmt of
      Set f value -> [indent ++ field f ++ " = " ++ condition value ++ ";"]
      If test body -> [indent ++ "if (" ++ condition test ++ ") {"]
                    ++ statements ("  " ++ indent) body ++ [indent ++ "}"]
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
      let inputs = zipWith (\i arg -> ("a" ++ show i, text arg)) [0::Int ..] args
          bindings = ["const auto " ++ name ++ " = " ++ value ++ ";" | (name,value) <- inputs]
          rhs = method m ++ "(" ++ intercalate ", " (map fst inputs) ++ ")"
      in [indent ++ "{"] ++ map ((indent ++ "  ") ++) (bindings ++ finish rhs) ++ [indent ++ "}"]
    -- Only immutable launch and image bytes (or loans of them) reach
    -- these views. Movable managed storage needs its owner and offset.
    text (Argument i) = "argument(" ++ show i ++ "ULL)"
    text (Parameter i) = "x" ++ show i
    text (Image bytes) = "std::string_view{\"" ++ concatMap escape (B.unpack bytes)
                       ++ "\", " ++ show (B.length bytes) ++ "}"
    escape b = "\\x" ++ showHex b ""
    count Argc = "argc"
    count (ByteCount value) = text value ++ ".size()"
    condition (CompareCount lhs relation n) = count lhs ++ " " ++ operator relation ++ " " ++ show n ++ "ULL"
    operator Equal = "=="
    operator Greater = ">"
    operator AtMost = "<="
