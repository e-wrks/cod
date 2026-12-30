-- Standalone C++ for one launch. No lookup of CoD names in this tree.
module CoD.Cpp where

import Data.Int (Int32)
import Data.Word (Word64)

newtype Method = Method Int deriving (Eq, Ord, Show)
newtype Field = Field Int deriving (Eq, Show)
data Relation = Equal | Greater | AtMost deriving (Eq, Show)
data Condition = CompareCount Relation Word64
data Statement = Set Field Condition | If Condition [Statement]
               | Call Method | Exit Int32
data Program = Program [Field] [(Method, [Statement])] [Statement]

render :: Program -> String
render (Program fields methods start) = unlines $
  [ "#include <cstdint>"
  , "#include <cstdlib>"
  , ""
  , "struct Program {"
  , "  std::uint64_t argc;"
  ] ++ ["  bool " ++ field f ++ "{};" | f <- fields]
    ++ concatMap (uncurry (procedure . method)) methods
    ++ procedure "run" start ++
  [ "};"
  , ""
  , "int main(int argc, char**) {"
  , "  Program{static_cast<std::uint64_t>(argc)}.run();"
  , "}"
  ]
  where
    field (Field n) = "v" ++ show n
    method (Method n) = "p" ++ show n
    procedure name body = ["  void " ++ name ++ "() {"] ++ statements "    " body ++ ["  }"]
    statements indent = concatMap (emit indent)
    emit indent stmt = case stmt of
      Call m -> [indent ++ method m ++ "();"]
      Set f value -> [indent ++ field f ++ " = " ++ condition value ++ ";"]
      If test body -> [indent ++ "if (" ++ condition test ++ ") {"]
                    ++ statements ("  " ++ indent) body ++ [indent ++ "}"]
      -- C exit skips automatic objects, including full-scope cleanup.
      Exit code -> map (indent ++)
        ["{", "  const std::int32_t status = " ++ show code ++ ";", "  std::exit(status);", "}"]
    condition (CompareCount relation n) = "argc " ++ operator relation ++ " " ++ show n ++ "ULL"
    operator Equal = "=="
    operator Greater = ">"
    operator AtMost = "<="
