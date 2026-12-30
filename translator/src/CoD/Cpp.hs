-- Standalone C++ for one launch. No lookup of CoD names in this tree.
module CoD.Cpp where

import Data.ByteString (ByteString)
import qualified Data.ByteString as B
import Data.Int (Int32)
import Data.List (intercalate)
import Data.Word (Word8, Word64)
import Numeric (showHex)

newtype Method = Method Int deriving (Eq, Ord, Show)
newtype Field = Field Int deriving (Eq, Show)
-- Byte counts at the two possible graph link widths.
data Measure = Measure Integer Integer deriving Eq
data Cell = Link | Octet | WordCell deriving Eq
data Operation = Equal | Greater | AtMost | Plus | Minus | And | Or deriving (Eq, Show)
data Passing = TextLoan | BuilderRef | ConstBuilderRef | BytesLoan | ByteTarget | Here | Handle | Unsigned | ProductRef | Code | Boolean deriving Eq
data Write = Write Cell Measure Value
data Value = New (Maybe Value) Measure Measure [Write]
           | Read Cell Measure Value | AsBytes Value | Empty (Maybe Value)
           | Argument Word64 | Image ByteString | Parameter Int | Local Int
           | EnumCode Word8 | Choose Value Value Value
           | Number Word64 | Root Value
           | Destination | BackingOf Value | Payload Int | Current Int | Callback [Statement]
           | Argc | ByteCount Value | ByteAt Value Value
           | Truth Bool | Not Value | Binary Operation Value Value | Called Invocation
data Invocation = Invoke Method [Value]
data Status = Constant Int32 | Result Invocation
data Statement = Set Field Value | If Value [Statement] [Statement]
               | Update Value Write | Rebind Value Value
               | Leave | While Value [Statement]
               | Call Invocation | Exit Status | Return Status
               | Builder Int | Snapshot Int Value | Append Value Value Passing
               | PassOwner Int (Maybe Value) Invocation
               | ReturnNull | Match Value Int [Statement] [Statement]
               | Allocate Int Value Word64
               | Let Int Value | Change Value Value | Assert Value | ReturnValue Value
               | Loop Int Value Value [Statement] | StoreByte Value Value Value
               | ReturnLoan Value | OwnHandle Int Method | Install Int Method | Deliver Value
               | Acquire Int Invocation | BuildRegion Value [Int]
               | Protect [Statement] [Statement]
data Output = Void | CodeResult | BoolResult | WordResult | Int32Result | ArrayResult | LinkResult | HandleResult | RegionResult deriving Eq
data Native = Open Bool | Unary | WithBytes | FillBytes | TestBytes | MeasureBytes
data Procedure = Procedure Output [Passing] [Statement] | External String Native
data Program = Program [Field] [Int] [(Method, Procedure)] [Statement]

render :: Program -> String
render (Program fields slots methods start) = unlines $
  [ "#include <cstdint>"
  , "#include <cstdlib>"
  , "#include <functional>"
  , "#include <string>"
  , "#include <string_view>"
  , "struct Builder { std::string bytes; };"
  ] ++ ["#include \"region.hpp\"" | lexical start || any regional methods] ++ support ++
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
    lexical = any $ \stmt -> case stmt of
      Let _ (New Nothing _ _ _) -> True
      While _ body -> lexical body
      PassOwner _ Nothing _ -> True
      -- A supplied group shares the lexical scope of its supplier.
      Call (Invoke _ inputs) -> or [lexical body | Callback body <- inputs]
      If _ yes no -> lexical yes || lexical no
      Protect body handler -> lexical body || lexical handler
      Match _ _ absent present -> lexical absent || lexical present
      Loop _ _ _ body -> lexical body
      _ -> False
    regional (_, Procedure out inputs body) = lexical body || out `elem` [RegionResult, ArrayResult, LinkResult]
      || any (`elem` [ProductRef, BytesLoan, ByteTarget]) inputs
    regional _ = False
    support = case [decl link shape | (_, External link shape) <- methods] of
      [] -> ["struct IOException { int error; };"]
      native -> "#include \"delivery.hpp\"" : concat native
    decl link (Open _) =
      ["extern \"C\" NativeStatus cod_new_" ++ link ++ "(void**);"
      ,"extern \"C\" void cod_dispose_" ++ link ++ "(void*);"]
    decl link Unary = ["extern \"C\" NativeStatus cod_native_" ++ link ++ "(void*);"]
    decl link FillBytes = ["extern \"C\" NativeStatus cod_native_" ++ link ++ "(void*, NativeOutput);"]
    decl link TestBytes = ["extern \"C\" NativeStatus cod_native_" ++ link ++ "(void*, NativeInput, std::uint8_t*);"]
    decl link MeasureBytes = ["extern \"C\" NativeStatus cod_native_" ++ link ++ "(void*, std::uint64_t*);"]
    decl link WithBytes = ["extern \"C\" NativeStatus cod_native_" ++ link ++ "(void*, NativeInput);"]
    slot i = "slot" ++ show i
    field (Field n) = "v" ++ show n
    method (Method n) = "p" ++ show n
    result Void = "void"
    result CodeResult = "std::uint8_t"
    result BoolResult = "bool"
    result WordResult = "std::uint64_t"
    result Int32Result = "std::int32_t"
    result LinkResult = "Location"
    result ArrayResult = "RegionalBytes"
    result RegionResult = "std::unique_ptr<Region>"
    result HandleResult = "Resource"
    passing Code = "std::uint8_t"
    passing Boolean = "bool"
    passing Unsigned = "std::uint64_t"
    passing ProductRef = "Location"
    passing Here = "const std::function<void()>&"
    passing Handle = "void*"
    passing TextLoan = "std::string_view"
    passing BuilderRef = "Builder&"
    passing ConstBuilderRef = "const Builder&"
    passing BytesLoan = "const RegionalBytes"
    passing ByteTarget = "RegionalBytes"
    procedure name (External link shape) = case shape of
      Open checked -> ["  Resource " ++ name ++ "() {"
              ,"    return acquire(cod_new_" ++ link ++ ", cod_dispose_" ++ link
                 ++ (if checked then ", true);" else ", false);"), "  }"]
      FillBytes -> ["  void " ++ name ++ "(void* handle, RegionalBytes bytes) {"
                   ,"    check_status(cod_native_" ++ link ++ "(handle, writable(bytes)));", "  }"]
      TestBytes -> ["  bool " ++ name ++ "(void* handle, const RegionalBytes bytes) {"
                   ,"    std::uint8_t result = 2;"
                   ,"    check_status(cod_native_" ++ link ++ "(handle, borrow(bytes), &result));"
                   ,"    if (result > 1) throw BoundaryFailure{};"
                   ,"    return result != 0;", "  }"]
      MeasureBytes -> ["  std::uint64_t " ++ name ++ "(void* handle) {"
                 ,"    std::uint64_t result;"
                 ,"    check_status(cod_native_" ++ link ++ "(handle, &result));"
                 ,"    return result;", "  }"]
      Unary -> ["  void " ++ name ++ "(void* handle) {"
               ,"    check_status(cod_native_" ++ link ++ "(handle));", "  }"]
      WithBytes -> ["  void " ++ name ++ "(void* handle, const RegionalBytes bytes) {"
                   ,"    check_status(cod_native_" ++ link ++ "(handle, borrow(bytes)));", "  }"]
    procedure name (Procedure output formals body) =
      let args = ["[[maybe_unused]] " ++ passing ty ++ " x" ++ show i | (i,ty) <- zip [0::Int ..] formals]
          dest = ["Backing& destination" | output == ArrayResult]
      in ["  " ++ result output ++ " " ++ name ++ "(" ++ intercalate ", " (dest ++ args) ++ ") {"]
         ++ ["    Backing lexical{Edges::Narrow};" | lexical body]
         ++ statements "    " body ++ ["  }"]
    statements indent body = concat (zipWith (emit indent) [0::Int ..] body)
    emit indent position stmt = case stmt of
      Acquire n inv ->
        [indent ++ "std::unique_ptr<Region> " ++ local n ++ ";"] ++
        application indent inv (\rhs -> [local n ++ " = " ++ rhs ++ ";"])
      Update dest write -> [indent ++ writeAt (value dest) write]
      Rebind dest rhs -> [indent ++ value dest ++ ".rebind(" ++ value rhs ++ ");"]
      Leave -> [indent ++ "return;"]
      While test body -> [indent ++ "while (" ++ value test ++ ") {"]
                         ++ statements ("  " ++ indent) body ++ [indent ++ "}"]
      BuildRegion width order ->
        [indent ++ "return make_region(" ++ value width ++ ", {"
         ++ intercalate ", " (map show order) ++ "});"]
      OwnHandle n m -> [indent ++ "Resource " ++ local n ++ " = " ++ method m ++ "();"]
      Install n m -> [indent ++ "Installation installed" ++ show position ++ "{" ++ slot n
                      ++ ", " ++ method m ++ "()};"]
      Deliver f -> [indent ++ value f ++ "();"]
      Protect body handler -> [indent ++ "try {"] ++ statements ("  " ++ indent) body
        ++ [indent ++ "} catch (const IOException&) {"] ++ statements ("  " ++ indent) handler
        ++ [indent ++ "}"]
      Set f val -> [indent ++ field f ++ " = " ++ value val ++ ";"]
      If test body other -> [indent ++ "if (" ++ value test ++ ") {"]
                    ++ statements ("  " ++ indent) body ++ [indent ++ "}"]
                    ++ if null other then [] else [indent ++ "else {"]
                         ++ statements ("  " ++ indent) other ++ [indent ++ "}"]
      Builder n -> [indent ++ "[[maybe_unused]] Builder " ++ local n ++ "{};"]
      Snapshot n src -> [indent ++ "const std::string " ++ local n ++ " = " ++ value src ++ ".bytes;"]
      Append dest src mode ->
        let suffix = case mode of
              TextLoan -> ""
              _ -> ".bytes"
        in [indent ++ value dest ++ ".bytes.append(" ++ value src ++ suffix ++ ");"]
      PassOwner n owner inv -> place indent n inv (maybe "lexical" value owner)
      ReturnNull -> [indent ++ "return {destination, 0};"]
      Match scrutinee n absent present ->
        [indent ++ "if (!" ++ value scrutinee ++ ".offset) {"]
        ++ statements (indent ++ "  ") absent ++ [indent ++ "} else {"]
        ++ [indent ++ "  [[maybe_unused]] auto " ++ local n ++ " = " ++ value scrutinee ++ ";"]
        ++ statements (indent ++ "  ") present ++ [indent ++ "}"]
      Allocate n size fill ->
        [indent ++ "RegionalBytes " ++ local n ++ "{destination, destination.allocate_bytes("
                ++ value size ++ ", " ++ show fill ++ ")};"]
      Let n rhs -> [indent ++ "[[maybe_unused]] auto " ++ local n ++ " = " ++ value rhs ++ ";"]
      Change dest rhs -> [indent ++ value dest ++ " = " ++ value rhs ++ ";"]
      Assert test -> [indent ++ "if (!(" ++ value test ++ ")) std::abort();"]
      ReturnValue rhs -> [indent ++ "return " ++ value rhs ++ ";"]
      Loop n lower end body ->
        let i = local n; limit = "limit" ++ show n
        in [indent ++ "{"
           ,indent ++ "  std::uint64_t " ++ i ++ " = " ++ value lower ++ ";"
           ,indent ++ "  const auto " ++ limit ++ " = " ++ value end ++ ";"
           ,indent ++ "  for (; " ++ i ++ " < " ++ limit ++ "; ++" ++ i ++ ") {"]
           ++ statements ("    " ++ indent) body ++ [indent ++ "  }", indent ++ "}"]
      StoreByte dest index src -> map (indent ++)
        ["{", "  const auto index = " ++ value index ++ ";"
        ,"  if (index >= " ++ value dest ++ ".size()) std::abort();"
        ,"  const auto byte = " ++ value src ++ ";"
        ,"  " ++ value dest ++ ".store(index, byte);", "}"]
      ReturnLoan src -> [indent ++ "return " ++ value src ++ ";"]
      Call invocation -> application indent invocation (\rhs -> [rhs ++ ";"])
      Return status -> prepare indent status (\rhs -> ["return " ++ rhs ++ ";"])
      -- C exit skips automatic objects, including full-scope cleanup.
      Exit status -> prepare indent status (\rhs ->
        ["const std::int32_t status = " ++ rhs ++ ";", "std::exit(status);"])
    place indent n (Invoke m args) dest =
      let inputs = zipWith (\i arg -> ("a" ++ show n ++ "_" ++ show i, value arg)) [0::Int ..] args
          bindings = ["auto&& " ++ key ++ " = " ++ rhs ++ ";" | (key,rhs) <- inputs]
          code = "[[maybe_unused]] auto " ++ local n ++ " = " ++ method m ++ "("
                  ++ intercalate ", " (dest : map fst inputs) ++ ");"
      in map (indent ++) (bindings ++ [code])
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
    measure (Measure a b) = "{" ++ show a ++ ", " ++ show b ++ "}"
    access Link = ".link"
    access Octet = ".get<std::uint8_t>"
    access WordCell = ".get<std::uint64_t>"
    writeAt base (Write cell pos rhs) =
      let operation = case cell of
            Link -> ".set_link"
            Octet -> ".put<std::uint8_t>"
            WordCell -> ".put<std::uint64_t>"
      in base ++ operation ++ "(" ++ measure pos ++ ", " ++ value rhs ++ ");"
    value (New storage extent alignment writes) =
      "([&]() { auto& arena = " ++ maybe "lexical" value storage
      ++ "; Location target{arena, arena.product(" ++ measure extent ++ ", " ++ measure alignment
      ++ ")}; " ++ unwords (map (writeAt "target") writes) ++ " return target; }())"
    value (Read cell pos base) = value base ++ access cell ++ "(" ++ measure pos ++ ")"
    value (AsBytes target) = "byte_target(" ++ value target ++ ")"
    value (Empty owner) = "Location{" ++ maybe "lexical" value owner ++ ", 0}"
    value (EnumCode n) = "std::uint8_t{" ++ show n ++ "}"
    value (Choose test yes no) = "(" ++ value test ++ " ? " ++ value yes ++ " : " ++ value no ++ ")"
    value (Number n) = show n ++ "ULL"
    value (Root owner) = value owner ++ "->root()"
    value Destination = "destination"
    value (BackingOf operand) = value operand ++ ".owner"
    value (Payload i) = local i ++ ".get()"
    value (Current i) = "current(" ++ slot i ++ ")"
    value (Callback body) = "[&]() {\n" ++ unlines (statements "          " body) ++ "        }"
    value (Local n) = local n
    value (Argument i) = "argument(" ++ show i ++ "ULL)"
    value (Parameter i) = "x" ++ show i
    value (Image bytes) = "std::string_view{\"" ++ concatMap escape (B.unpack bytes)
                       ++ "\", " ++ show (B.length bytes) ++ "}"
    value (ByteAt src i) = "static_cast<std::uint8_t>(" ++ value src ++ ".at(" ++ value i ++ "))"
    value Argc = "argc"
    value (ByteCount arg) = value arg ++ ".size()"
    value (Truth yes) = if yes then "true" else "false"
    value (Not operand) = "(!" ++ value operand ++ ")"
    value (Called inv) = "([&]() " ++ unwords (application "" inv (\rhs -> ["return " ++ rhs ++ ";"])) ++ "())"
    -- Only the short-circuit forms can rely on C++ operand order.
    value (Binary op lhs rhs)
      | op == And || op == Or = "(" ++ value lhs ++ operator op ++ value rhs ++ ")"
      | otherwise = "([&]() { const auto left = " ++ value lhs ++ "; const auto right = "
                 ++ value rhs ++ "; return left " ++ operator op ++ " right; }())"
    operator Equal = "=="
    operator Greater = ">"
    operator AtMost = "<="
    operator Plus = "+"
    operator Minus = "-"
    operator And = " && "
    operator Or = " || "
    escape b = "\\x" ++ showHex b ""
