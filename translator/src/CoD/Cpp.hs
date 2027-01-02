{-# LANGUAGE DeriveAnyClass, LambdaCase #-}
-- One translation unit per source. Only object links survive selection.
module CoD.Cpp where

import CoD.Sources (Source(..), Root(..))
import Control.DeepSeq (NFData)
import GHC.Generics (Generic)
import Data.ByteString (ByteString)
import qualified Data.ByteString as B
import Data.List (intercalate)
import qualified Data.Map.Strict as Map
import Data.Word (Word8, Word64)
import System.FilePath ((</>))
import Numeric (showHex)

-- Object linkage for this build only. No type or overload lookup here.
data Link = ObjectCode Source Int deriving (Eq, Ord, Generic, NFData)
data Binding = Binding Source ByteString deriving (Eq, Ord, Generic, NFData)
-- Byte counts at the two possible graph link widths.
data Measure = Measure Integer Integer deriving (Eq, Generic, NFData)
data Cell = Link | Logical | Octet | SignedCell | WordCell deriving (Eq, Generic, NFData)
data Width = I32 | I64 | U64 | U32 | U8 deriving (Eq, Generic, NFData)
data Operation = Equal | SameTarget | Greater | Less | AtMost | AtLeast | Multiply | Quotient | Modulo | Plus Width | Minus Width | And | Or deriving (Eq, Generic, NFData)
data Elements = Octets | Codes | Words | Records deriving (Eq, Generic, NFData)
data Passing = BackingRef | ViewRef | Predicate | Rune | FixedWords Int | TextLoan | BuilderRef | ConstBuilderRef | ArrayLoan Elements | ArrayTarget Elements | Here | HereTest | HereInputs Output [Passing] | HereReader | Handle | Signed | Signed32 | Unsigned | WordRef | ProductRef | Code | CodeRef | Boolean | BooleanRef deriving (Eq, Generic, NFData)
data Write = Write Cell Measure Value | Embed Measure [Write] | EmbedWords Measure [Measure] Value
  deriving (Generic, NFData)
data Value = New (Maybe Value) Measure Measure [Write]
           | Read Cell Measure Value | CopyWords [Measure] Value
           | AsArray Elements Value | SlotAt Value Int | CaseTarget | CaseField Width Int | Empty (Maybe Value)
           | Argument Word64 | Image ByteString | Parameter Int | Local Int | Slot Int
           | EnumCode Word8 | Choose Value Value Value
           | Number Width Word64 | Widen Width Value | ToInt32 Value | FromInt32 Value | Root Value Int | Part Value Measure | RegionStorage
           | Destination | UpdateOwner | LexicalBacking | RegionBacking Value | BackingOf Value | Payload Int | Current Binding | Installed Binding | Borrowed Binding | ActiveView Binding | Callback [(Passing,Int)] [Statement]
           | FullScope Output [(Passing,Int)] [Statement] | ReadHere Value [(Passing,Value)] | CaseResult Output Statement | Unselected | OptionalTarget Value | OrAbsent Value
           | PredicateOf Link | TestRune Value Value
           | AppendSpan Value Value Value Value
           | Decode Int Value Value Value
           | Argc | Count Value | RowAt Value Value Measure | ElementAt Value Value | ByteAt Value Value | TextSlice Value Value Value
           | Truth Bool | Not Value | Binary Operation Value Value | Called Invocation | WordFields [(Int,Value)]
  deriving (Generic, NFData)
-- Cleanup can admit an ordinary invocation only with positive evidence
-- from its selected declaration. Supplied inputs need separate control checks.
data Failure = NoCheckedFailure | MayFail deriving (Generic, NFData)
data Target = Direct Link (Either String [Link]) | Handler Binding Bool Link
  deriving (Generic, NFData)
data Invocation = Invoke Target Failure [(Passing, Value)]
  deriving (Generic, NFData)
data Discriminator = EnumCodeValue | SumTag | StoredTag deriving (Generic, NFData)
data Fields = Loans | Numbers | Tagged Int deriving (Generic, NFData)
data Fill = FillOctets Value | FillWords Value | FillRows Measure [(Width,Measure,Value)]
  deriving (Generic, NFData)
data Statement = Set Binding Value | If Value [Statement] [Statement]
               | Update Value Write | Rebind Value (Maybe Value) | Select Value (Maybe Value)
               | Leave | While Value [Statement]
               | Call Invocation | Exit Value
               | Builder Int | Snapshot Int Value | Append Value Value Passing
               | Inspect Discriminator Value [(Int,[Statement])] (Maybe [Statement])
               | ReturnNull | Match Value (Maybe Int) [Statement] [Statement]
               | Allocate Int Value Value Fill
               | Held Int Passing Value | Deferred [Int] [Statement]
               | ScalarLocal Int Passing Value | Let Int Value | Change Value Value | Assert Value | ReturnValue Value
               | Loop Int Value Value [Statement] | StoreElement Value Value Value
               | Touch Binding | InstallHandler Binding Link | BindBits Binding [Write] | BindReference Binding Value
               | InstallExit Binding Bool | Behave Binding
               | BorrowView Binding Value | HoldView Int Invocation
               | ReturnFields Fields [(Int,Value)] | ReturnLoan Value | OwnHandle Int Link | Install Binding Link | Initialize Binding Invocation | Deliver Value
               | Acquire Int Invocation | BuildRegion Value [(Int, Value)]
               | Protect [Statement] [Statement]
  deriving (Generic, NFData)
data Output = ChoiceResult Int | RuneResult | Void | Bottom | CodeResult | BoolResult | SignedResult | WordResult | Int32Result | BorrowedArray Elements | ArrayResult Elements | ViewResult Int | WordsResult Int | LinkResult | PlacedLink | HandleResult | RegionResult deriving (Eq, Generic, NFData)
data Native = Open Bool | Unary | WithBytes | FillBytes | TestBytes | MeasureBytes
  deriving (Generic, NFData)
data Procedure = Procedure Output [Passing] [Statement] | External String Native
  deriving (Generic, NFData)
data Supply = HandleSlot Binding | BitsSlot Binding Integer Integer | ReferenceSlot Binding | ViewSlot Binding | ExitSlot Binding deriving (Generic, NFData)
data Unit = Unit Source [Binding] [Supply] [(Link, Procedure)] [Statement]
  deriving (Generic, NFData)

-- Path routing belongs to generated files and linkage, never to dispatch.
directory :: Source -> FilePath
directory (Source root file) = (case root of Project -> "project"; Bundled -> "bundled") </> file

-- Single braces retain the supplier's control and storage destinations.
within :: (Statement -> Bool) -> [Statement] -> Bool
within test = any visit
  where
    descend = within test
    supplied (Invoke _ _ inputs) = or [descend body | (_, Callback _ body) <- inputs]
    visit stmt = test stmt || case stmt of
      While _ body -> descend body
      Call inv -> supplied inv
      Let _ (Called inv) -> supplied inv
      If _ yes no -> descend yes || descend no
      Protect body handler -> descend body || descend handler
      Inspect _ _ arms other -> any (descend . snd) arms || maybe False descend other
      Match _ _ absent present -> descend absent || descend present
      Loop _ _ _ body -> descend body
      _ -> False

-- A delayed block reads a live slot, even when its arm or loop
-- iteration has ended. Each execution needs its own retained slot.
-- A full callback drains its own registrations before returning.
prepend :: Statement -> [Statement] -> [Statement]
prepend stmt rest = case stmt of
  ScalarLocal n kind rhs | retained n -> Held n kind rhs : rest
  Let n rhs | retained n -> Held n ProductRef rhs : rest
  _ -> stmt : rest
  where
    retained n = within (readsSlot n) rest
    readsSlot n (Deferred slots _) = n `elem` slots
    readsSlot _ _ = False

leaves :: [Statement] -> Bool
leaves = within (\case Leave -> True; _ -> False)

type Program = (Map.Map Binding Link, Map.Map Link [Binding], [Unit])

render :: Program -> [(FilePath, String)]
render (handlers, requirements, units) = ("launch.hpp", unlines header) : ("launch.cpp", unlines start) : map emitUnit units
  where
    header =
      [ "#pragma once"
      , "#include <array>"
      , "#include <functional>"
      , "#include <optional>"
      , "#include <string>"
      , "#include <string_view>"
      , "#include \"delivery.hpp\""
      , "template<std::size_t N> struct Choice { std::size_t tag; std::array<std::uint64_t, N> payload; };"
      , "struct ArithmeticOverflow {};"
      , "struct InexactError {};"
      , "inline std::uint64_t from_int32(std::int32_t n) {"
      , "  if (n < 0) throw InexactError{};"
      , "  return static_cast<std::uint64_t>(n);"
      , "}"
      , "inline std::int32_t to_int32(std::uint64_t n) {"
      , "  if (n > INT32_MAX) throw InexactError{};"
      , "  return static_cast<std::int32_t>(n);"
      , "}"
      , "struct Builder { std::string bytes; };"
      , "using RunePredicate = bool (*)(std::uint32_t);"
      ] ++ [prototype (method link) body ++ ";" | Unit _ _ _ bodies _ <- units, (link,body) <- bodies]
        ++ [ "struct Context {"
      , "  std::uint64_t argc;"
      , "  char** argv;"
      , "  std::string_view argument(std::uint64_t i) const {"
      , "    if (i >= argc) std::abort();"
      , "    return argv[i];"
      , "  }"
      ] ++ ["  bool " ++ field f ++ "{};" | Unit _ fields _ _ _ <- units, f <- fields]
        ++ [member "void*" i | Unit _ _ slots _ _ <- units, HandleSlot i <- slots]
        ++ [member "BoolReturn" i | Unit _ _ slots _ _ <- units, ExitSlot i <- slots]
        ++ [member "const Location*" i | Unit _ _ slots _ _ <- units, ViewSlot i <- slots]
        ++ [member "const Location*" i | Unit _ _ slots _ _ <- units, ReferenceSlot i <- slots]
        ++ [member ("Bits<" ++ show n ++ ", " ++ show a ++ ">") i
           | Unit _ _ slots _ _ <- units, BitsSlot i n a <- slots]
        ++ [member ("const Handler<decltype(&" ++ method m ++ ")>*") i
           | (i,m) <- Map.toList handlers]
        ++ ["};", "extern thread_local constinit Context ctx;"]
        ++ ["void " ++ initName src ++ "();" | src <- initialized]
    initialized = [src | Unit src _ _ _ (_:_) <- units]
    include = "#include \"launch.hpp\""
    start =
      [ include
      , "#include \"native_views.inc\""
      , "thread_local constinit Context ctx{};"
      , "int main(int argc, char** argv) {"
      , "  try {"
      , "    ctx.argc = static_cast<std::uint64_t>(argc);"
      , "    ctx.argv = argv;"
      ] ++ ["    " ++ initName src ++ "();" | src <- initialized]
        ++ ["  } catch (...) { std::abort(); }", "}"]
    emitUnit (Unit source _ _ bodies statements') =
      (directory source </> "unit.cpp", unlines contents)
      where
        contents
          | null bodies && null statements' = ["// No executable declarations demanded."]
          | otherwise = [include] ++ concat [decl link shape | (_, External link shape) <- bodies]
            ++ concatMap (uncurry (procedure . method)) bodies
            ++ if null statements' then [] else procedure (initName source) (Procedure Void [] statements')
    -- Encode spelling bytes without depending on basename uniqueness.
    escaped xs = concatMap (\x -> showHex (fromEnum x) "_") xs
    unitName = escaped . directory
    initName source = "init_" ++ unitName source
    field (Binding src name) = "v_" ++ unitName src ++ "n_" ++ escaped (B.unpack name)
    slot (Binding src name) = "s_" ++ unitName src ++ "n_" ++ escaped (B.unpack name)
    method (ObjectCode src n) = "p_" ++ unitName src ++ show n
    member ty i = "  Slot<" ++ ty ++ "> " ++ slot i ++ "{};"
    owns = within $ \stmt -> case stmt of
      InstallHandler{} -> True
      BindReference{} -> True
      BindBits{} -> True
      InstallExit{} -> True
      BorrowView{} -> True
      HoldView{} -> True
      Deferred{} -> True
      Acquire{} -> True
      OwnHandle{} -> True
      Install{} -> True
      Initialize{} -> True
      _ -> False
    decl link (Open _) =
      ["extern \"C\" NativeStatus cod_new_" ++ link ++ "(void**);"
      ,"extern \"C\" void cod_dispose_" ++ link ++ "(void*);"]
    decl link Unary = ["extern \"C\" NativeStatus cod_native_" ++ link ++ "(void*);"]
    decl link FillBytes = ["extern \"C\" NativeStatus cod_native_" ++ link ++ "(void*, NativeOutput);"]
    decl link TestBytes = ["extern \"C\" NativeStatus cod_native_" ++ link ++ "(void*, NativeInput, std::uint8_t*);"]
    decl link MeasureBytes = ["extern \"C\" NativeStatus cod_native_" ++ link ++ "(void*, std::uint64_t*);"]
    decl link WithBytes = ["extern \"C\" NativeStatus cod_native_" ++ link ++ "(void*, NativeInput);"]
    array Records = "RegionalRecords"
    array Octets = "RegionalBytes"
    array Codes = "RegionalBytes"
    array Words = "RegionalWords"
    result Void = "void"
    result Bottom = "[[noreturn]] void"
    result CodeResult = "std::uint8_t"
    result BoolResult = "bool"
    result SignedResult = width I64
    result (ChoiceResult n) = "Choice<" ++ show n ++ ">"
    result RuneResult = width U32
    result WordResult = "std::uint64_t"
    result Int32Result = width I32
    result PlacedLink = "Location"
    result (WordsResult n) = passing (FixedWords n)
    result (ViewResult n) = "std::array<Location, " ++ show n ++ ">"
    result LinkResult = "Location"
    result (BorrowedArray shape) = array shape
    result (ArrayResult shape) = array shape
    result RegionResult = "std::unique_ptr<Region>"
    result HandleResult = "Resource"
    width I32 = "std::int32_t"
    width I64 = "std::int64_t"
    width U64 = "std::uint64_t"
    width U32 = "std::uint32_t"
    width U8 = "std::uint8_t"
    passing (FixedWords n) = "std::array<std::uint64_t, " ++ show n ++ ">"
    passing Predicate = "RunePredicate"
    passing Rune = width U32
    passing Code = width U8
    passing CodeRef = width U8 ++ "&"
    passing Boolean = "bool"
    passing BooleanRef = "bool&"
    passing Signed32 = width I32
    passing Signed = width I64
    passing WordRef = "std::uint64_t&"
    passing Unsigned = "std::uint64_t"
    passing BackingRef = "Backing&"
    passing ViewRef = "const Location*"
    passing ProductRef = "Location"
    passing HereReader = "const std::function<Location()>&"
    passing (HereInputs out inputs) = "const std::function<" ++ result out ++ "(" ++ intercalate ", " (map passing inputs) ++ ")>&"
    passing HereTest = "const std::function<bool()>&"
    passing Here = "const std::function<void()>&"
    passing Handle = "void*"
    passing TextLoan = "std::string_view"
    passing BuilderRef = "Builder&"
    passing ConstBuilderRef = "const Builder&"
    passing (ArrayLoan shape) = "const " ++ array shape
    passing (ArrayTarget shape) = array shape
    prototype name proc = returnType ++ " " ++ name ++ "("
      ++ intercalate ", " args ++ ")"
      where
        (returnType, args) = case proc of
          External _ (Open _) -> ("Resource", [])
          External _ FillBytes -> ("void", ["void* handle", "RegionalBytes bytes"])
          External _ TestBytes -> ("bool", ["void* handle", "const RegionalBytes bytes"])
          External _ MeasureBytes -> ("std::uint64_t", ["void* handle"])
          External _ Unary -> ("void", ["void* handle"])
          External _ WithBytes -> ("void", ["void* handle", "const RegionalBytes bytes"])
          Procedure output formals _ -> (result output,
            ["Backing& destination" | ArrayResult{} <- [output]] ++
            ["Backing& destination" | output == PlacedLink] ++
            ["[[maybe_unused]] " ++ passing ty ++ " x" ++ show i | (i,ty) <- zip [0::Int ..] formals])
    procedure name proc = [prototype name proc ++ " {"] ++ bodyOf proc ++ ["}"]
    bodyOf (External link shape) = case shape of
      Open checked -> ["    return acquire(cod_new_" ++ link ++ ", cod_dispose_" ++ link
                 ++ (if checked then ", true);" else ", false);")]
      FillBytes -> ["    check_status(cod_native_" ++ link ++ "(handle, writable(bytes)));"]
      TestBytes -> ["    std::uint8_t result = 2;"
                   ,"    check_status(cod_native_" ++ link ++ "(handle, borrow(bytes), &result));"
                   ,"    if (result > 1) throw BoundaryFailure{};"
                   ,"    return result != 0;"]
      MeasureBytes -> ["    std::uint64_t result;"
                 ,"    check_status(cod_native_" ++ link ++ "(handle, &result));"
                 ,"    return result;"]
      Unary -> ["    check_status(cod_native_" ++ link ++ "(handle));"]
      WithBytes -> ["    check_status(cod_native_" ++ link ++ "(handle, borrow(bytes)));"]
    bodyOf (Procedure _ _ body) =
      -- Every full invocation owns its lexical destination, including
      -- placements nested in a case subject or supplied by a group.
      ["  Backing lexical{Edges::Narrow};"] ++
      ["  Activation activation;" | owns body || leaves body] ++
      if within (\case InstallExit{} -> True; _ -> False) body then
        ["  try {"] ++ statements "    " body ++
        ["  } catch (const BoolReturn& transfer) {"
        ,"    if (transfer.target != &activation) throw;"
        ,"    return transfer.answer;"
        ,"  }"]
      else if leaves body then ["  try {"] ++ statements "    " body ++
        ["  } catch (const VoidReturn& transfer) {"
        ,"    if (transfer.target != &activation) throw;"
        ,"  }"]
      else statements "  " body
    statements indent = concatMap (emit indent)
    emit indent stmt = case stmt of
      Acquire n inv ->
        [indent ++ "[[maybe_unused]] Region* " ++ local n ++ ";"] ++
        application indent inv (\rhs -> [local n ++ " = activation.keep(" ++ rhs ++ ").get();"])
      -- Save the selected descriptor before evaluating the RHS. The
      -- current binding and backing can change during a nested call.
      Update dest@Installed{} write -> [indent ++ "{ auto& selected = " ++ value dest ++ "; "
                                      ++ writeAt "selected" write ++ " }"]
      Update dest write -> [indent ++ "{ Location selected = " ++ value dest ++ "; "
                            ++ writeAt "selected" write ++ " }"]
      Select dest Nothing -> [indent ++ value dest ++ ".reset();"]
      Select dest (Just rhs) -> [indent ++ value dest ++ ".emplace(" ++ value rhs ++ ");"]
      Rebind dest Nothing -> [indent ++ value dest ++ ".offset = 0;"]
      Rebind dest (Just rhs) -> [indent ++ value dest ++ ".rebind(" ++ value rhs ++ ");"]
      Leave -> [indent ++ "throw VoidReturn{&activation};"]
      While test body -> [indent ++ "while (" ++ value test ++ ") {"]
                         ++ statements ("  " ++ indent) body ++ [indent ++ "}"]
      BuildRegion bits roots ->
        [indent ++ "auto acquired = make_region(" ++ value bits ++ ", " ++ show (length roots) ++ ");"]
        ++ [indent ++ "acquired->install(" ++ show slotNo ++ ", " ++ value target ++ ");"
           | (slotNo, target) <- roots]
        ++ [indent ++ "return acquired;"]
      OwnHandle n m -> [indent ++ "[[maybe_unused]] Resource& " ++ local n ++ " = activation.keep(" ++ method m ++ "());"]
      HoldView n call -> [indent ++ "[[maybe_unused]] const Location* const " ++ local n ++
                          " = activation.hold(" ++ value (Called call) ++ ");"]
      Touch _ -> []
      InstallHandler n m ->
        let captured = ["ctx." ++ slot k | k <- requirements Map.! m]
        in [indent ++ "activation.install(ctx." ++ slot n ++ ", &" ++ method m ++ ", {"
            ++ intercalate ", " captured ++ "});"]
      BindBits n writes ->
        let dest = "ctx." ++ slot n
        in [indent ++ "{ decltype(" ++ dest ++ ".payload) ready{}; "
            ++ unwords (map (writeAt "ready") writes)
            ++ " activation.bind(" ++ dest ++ ", ready); }"]
      BindReference n source -> [indent ++ "activation.borrow(ctx." ++ slot n ++ ", &activation.keep("
                                 ++ value source ++ "));"]
      Behave n -> [indent ++ "behave(ctx." ++ slot n ++ ".read());"]
      InstallExit n answer -> [indent ++ "activation.supply(ctx." ++ slot n ++ ", " ++ value (Truth answer) ++ ");"]
      BorrowView n src -> [indent ++ "activation.borrow(ctx." ++ slot n ++ ", " ++ value src ++ ");"]
      Install n m -> [indent ++ "activation.install(ctx." ++ slot n ++ ", " ++ method m ++ "());"]
      Initialize n inv -> application indent inv (\rhs ->
        ["activation.publish(ctx." ++ slot n ++ ", " ++ rhs ++ ");"])
      Deliver invocation -> [indent ++ value invocation ++ ";"]
      Protect body handler -> [indent ++ "try {"] ++ statements ("  " ++ indent) body
        ++ [indent ++ "} catch (const IOException&) {"] ++ statements ("  " ++ indent) handler
        ++ [indent ++ "}"]
      Set f val -> [indent ++ "ctx." ++ field f ++ " = " ++ value val ++ ";"]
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
      ReturnNull -> [indent ++ "return {destination, 0};"]
      Inspect test subject arms other ->
        let tag = case test of
              EnumCodeValue -> "choice"
              SumTag -> "choice.tag"
              StoredTag -> "code"
            loadTag = [indent ++ "  const auto code = " ++ value (Read Octet (Measure 0 0) CaseTarget) ++ ";"
                      | StoredTag <- [test]]
            arm (i,body) rest =
              [indent ++ "  if (" ++ tag ++ " == " ++ show i ++ ") {"]
              ++ statements (indent ++ "    ") body ++ [indent ++ "  } else"] ++ rest
            fallback = [indent ++ "  {"]
              ++ maybe [indent ++ "    std::abort();"] (statements (indent ++ "    ")) other
              ++ [indent ++ "  }"]
        in [indent ++ "{", indent ++ "  const auto choice = " ++ value subject ++ ";"]
          ++ loadTag ++ foldr arm fallback arms ++ [indent ++ "}"]
      Match scrutinee n absent present ->
        let (test, target) = case scrutinee of
              OptionalTarget{} -> ("!selected.has_value()", "*selected")
              _ -> ("!selected.offset", "selected")
        in [indent ++ "if (const auto selected = " ++ value scrutinee ++ "; " ++ test ++ ") {"]
        ++ statements (indent ++ "  ") absent ++ [indent ++ "} else {"]
        ++ [indent ++ "  [[maybe_unused]] const auto " ++ local i ++ " = " ++ target ++ ";"
           | Just i <- [n]]
        ++ statements (indent ++ "  ") present ++ [indent ++ "}"]
      Allocate n store size fill ->
        let arena = "storage" ++ show n
            count = "count" ++ show n
            name = local n
            repeated shape ty v =
              [indent ++ array shape ++ " " ++ name ++ "{" ++ arena ++ ", " ++ arena
               ++ ".allocate<" ++ width ty ++ ">(" ++ count ++ ", " ++ value v ++ ")};"]
            -- Materialize each field in written order, even for a
            -- zero count. Only the stores repeat for each row.
            rows sizeOf fields =
              let temp i = "fill" ++ show n ++ "_" ++ show i
                  indexed = zip [0::Int ..] fields
              in [indent ++ width cell ++ " " ++ temp i ++ " = " ++ value v ++ ";"
                 | (i,(cell,_,v)) <- indexed] ++
                 [indent ++ "RegionalRecords " ++ name ++ "{" ++ arena ++ ", " ++ arena
                  ++ ".allocate_array(" ++ count ++ ", " ++ arena ++ ".select(" ++ measure sizeOf ++ "))};"
                 ,indent ++ "for (std::uint64_t row = 0; row < " ++ count ++ "; ++row) {"
                 ,indent ++ "  Location target = " ++ name ++ ".at(row, " ++ measure sizeOf ++ ");"] ++
                 [indent ++ "  target.put<" ++ width cell ++ ">(" ++ measure pos ++ ", " ++ temp i ++ ");"
                 | (i,(cell,pos,_)) <- indexed] ++ [indent ++ "}"]
        in [indent ++ "Backing& " ++ arena ++ " = " ++ value store ++ ";"
           ,indent ++ "const std::uint64_t " ++ count ++ " = " ++ value size ++ ";"] ++ case fill of
             FillRows sizeOf fields -> rows sizeOf fields
             FillOctets v -> repeated Octets U8 v
             FillWords v -> repeated Words U64 v
      Held n kind rhs ->
        [indent ++ "auto& " ++ local n ++ " = activation.keep<" ++ passing kind ++ ">(" ++ value rhs ++ ");"]
      Deferred _ body ->
        [indent ++ "activation.defer([&]() {"] ++ statements (indent ++ "  ") body ++ [indent ++ "});"]
      ScalarLocal n kind rhs ->
        [indent ++ "[[maybe_unused]] " ++ passing kind ++ " " ++ local n ++ " = " ++ value rhs ++ ";"]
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
      StoreElement dest index src -> map (indent ++)
        ["{", "  const auto index = " ++ value index ++ ";"
        ,"  if (index >= " ++ value dest ++ ".size()) std::abort();"
        ,"  const auto element = " ++ value src ++ ";"
        ,"  " ++ value dest ++ ".store(index, element);", "}"]
      ReturnFields form fields ->
        let fieldName i = "field" ++ show i
            saveField (i,rhs) = indent ++ "  const auto " ++ fieldName i ++ " = " ++ value rhs ++ ";"
            deliver i = case form of
              Tagged _ -> fieldName i
              Numbers -> fieldName i
              Loans -> "Location{" ++ fieldName i ++ ".owner, " ++ fieldName i ++ ".offset}"
            values = "{" ++ intercalate ", " (map deliver [0..length fields - 1]) ++ "}"
            aggregate = case form of
              Tagged tag -> "{" ++ show tag ++ ", " ++ values ++ "}"
              _ -> values
        in [indent ++ "{"] ++ map saveField fields ++
           [indent ++ "  return " ++ aggregate ++ ";", indent ++ "}"]
      ReturnLoan src -> [indent ++ "return " ++ value src ++ ";"]
      Call invocation -> application indent invocation (\rhs -> [rhs ++ ";"])
      -- C exit skips automatic objects, including full-scope cleanup.
      Exit status -> [indent ++ "std::exit(" ++ value status ++ ");"]
    lambda slots = "[&](" ++
      intercalate ", " ["[[maybe_unused]] " ++ passing kind ++ " " ++ local i | (kind,i) <- slots] ++ ")"
    -- Copy each value at its turn. Retain a reference to its selected target.
    arguments prefix args = unzip (zipWith bind [0::Int ..] args)
      where
        bind i (mode, arg) =
          let name = prefix ++ show i
          in (passing mode ++ " " ++ name ++ " = " ++ value arg ++ ";", name)
    application indent (Invoke target _ args) finish =
      let (bindings, names) = arguments "a" args
          (prepare, enter, callee) = case target of
            Direct m _ -> ([], [], method m)
            Handler n replay _ -> (["const auto* active = ctx." ++ slot n ++ ".read();"],
                                 ["Replay restore(*active);" | replay], "active->method")
          rhs = callee ++ "(" ++ intercalate ", " names ++ ")"
          call = prepare ++ bindings ++ enter ++ finish rhs
          -- The receiver's own IO failures remain ordinary. A supplied
          -- group can cross other originating calls on its way out.
          -- A method has a receiver before the explicit inputs.
          suppliedGroup (_, Callback{}) = True
          suppliedGroup _ = False
          scoped
            | any suppliedGroup args =
              ["const GroupCall origin;", "try {"] ++ map ("  " ++) call ++
              ["} catch (const EscapedIO& transfer) {"
              ,"  if (transfer.target != &origin) throw;"
              ,"  throw transfer.failure;"
              ,"}"]
            | otherwise = call
      in [indent ++ "{"] ++ map ((indent ++ "  ") ++) scoped ++ [indent ++ "}"]
    -- Views borrow immutable launch, image or lexical snapshot bytes.
    -- Builder references denote the stable object, never its buffer.
    local n = "l" ++ show n
    measure (Measure a b) = "{" ++ show a ++ ", " ++ show b ++ "}"
    access Link = ".link"
    access Logical = ".get<std::uint8_t>"
    access Octet = ".get<std::uint8_t>"
    access SignedCell = ".get<std::int32_t>"
    access WordCell = ".get<std::uint64_t>"
    writeAt base (EmbedWords pos fields source) =
      "{ const auto words = " ++ value source ++ "; const Location dest = " ++ base
      ++ ".part(" ++ measure pos ++ "); "
      ++ unwords ["dest.put<std::uint64_t>(" ++ measure offset ++ ", words[" ++ show i ++ "]);"
                 | (i,offset) <- zip [0::Int ..] fields] ++ " }"
    writeAt base (Embed pos writes) =
      unwords (map (writeAt (base ++ ".part(" ++ measure pos ++ ")")) writes)
    writeAt base (Write cell pos rhs) =
      let operation = case cell of
            Link -> ".set_link"
            Logical -> ".put<std::uint8_t>"
            Octet -> ".put<std::uint8_t>"
            SignedCell -> ".put<std::int32_t>"
            WordCell -> ".put<std::uint64_t>"
          encoded = if cell == Logical then "(" ++ value rhs ++ " ? 1 : 0)" else value rhs
      in base ++ operation ++ "(" ++ measure pos ++ ", " ++ encoded ++ ");"
    value (New storage extent alignment writes) =
      "([&]() { auto& arena = " ++ maybe "lexical" value storage
      ++ "; Location target{arena, arena.product(" ++ measure extent ++ ", " ++ measure alignment
      ++ ")}; " ++ unwords (map (writeAt "target") writes) ++ " return target; }())"
    value (Read Logical pos base) = "(" ++ value base ++ access Logical ++ "(" ++ measure pos ++ ") != 0)"
    value (Read cell pos base) = value base ++ access cell ++ "(" ++ measure pos ++ ")"
    value (CopyWords positions src) =
      "([&]() -> " ++ passing (FixedWords (length positions)) ++ " { const Location source = "
      ++ value src ++ "; return {" ++ intercalate ", "
           ["source" ++ access WordCell ++ "(" ++ measure pos ++ ")" | pos <- positions]
      ++ "}; }())"
    value (AsArray e target) = "array_target<" ++ array e ++ ">(" ++ value target ++ ")"
    value CaseTarget = "choice"
    value (CaseField ty i) = "static_cast<" ++ width ty ++ ">(choice.payload[" ++ show i ++ "])"
    value (SlotAt src i) = value src ++ "[" ++ show i ++ "]"
    value (CaseResult output match) =
      "([&]() -> " ++ result output ++ " {\n" ++ unlines (emit "  " match) ++ "}())"
    value Unselected = "std::optional<Location>{}"
    value (OptionalTarget source) = value source
    value (OrAbsent source) = value source ++ ".value_or(Location{destination, 0})"
    value (Empty owner) = "Location{" ++ maybe "lexical" value owner ++ ", 0}"
    value (EnumCode n) = "std::uint8_t{" ++ show n ++ "}"
    value (Choose test yes no) = "(" ++ value test ++ " ? " ++ value yes ++ " : " ++ value no ++ ")"
    value (Number ty n) = width ty ++ "{" ++ show n ++ "ULL}"
    value (ToInt32 x) = "to_int32(" ++ value x ++ ")"
    value (FromInt32 x) = "from_int32(" ++ value x ++ ")"
    value (Widen ty x) = "static_cast<" ++ width ty ++ ">(" ++ value x ++ ")"
    value RegionStorage = "acquired->backing()"
    value (Part base pos) = value base ++ ".part(" ++ measure pos ++ ")"
    value (Root owner i) = value owner ++ "->root(" ++ show i ++ ")"
    value LexicalBacking = "lexical"
    value Destination = "destination"
    value UpdateOwner = "selected.owner"
    value (RegionBacking region) = value region ++ "->backing()"
    value (BackingOf operand) = value operand ++ ".owner"
    value (Payload i) = local i ++ ".get()"
    value (ActiveView i) = "ctx." ++ slot i ++ ".read()"
    value (Borrowed i) = "(*ctx." ++ slot i ++ ".read())"
    value (Installed i) = "ctx." ++ slot i ++ ".read()"
    value (Current i) = "ctx." ++ slot i ++ ".read()"
    value (ReadHere reader []) = value reader ++ "()"
    value (ReadHere reader inputs) =
      let (bindings,names) = arguments "arg" inputs
      in "([&] { " ++ unwords bindings ++ " return " ++ value reader ++ "(" ++ intercalate ", " names ++ "); }())"
    value (FullScope output slots body) = lambda slots ++ " -> " ++ result output ++ " {\n" ++
      unlines (bodyOf (Procedure output [] body)) ++ "}"
    value (Callback slots body) = lambda slots ++ " {\n          try {\n" ++
      unlines (statements "            " body) ++
      "          } catch (const IOException& failure) { throw EscapedIO{&origin, failure}; }\n        }"
    value (Local n) = local n
    value (Slot n) = local n
    value (Argument i) = "ctx.argument(" ++ show i ++ "ULL)"
    value (Parameter i) = "x" ++ show i
    value (Image bytes) = "std::string_view{\"" ++ concatMap escape (B.unpack bytes)
                       ++ "\", " ++ show (B.length bytes) ++ "}"
    value (TextSlice text first past) =
      "([&] { const std::string_view text = " ++ value text ++
      "; const std::uint64_t first = " ++ value first ++
      "; const std::uint64_t past = " ++ value past ++
      "; return text_slice(text, first, past); }())"
    value (ByteAt src i) = "static_cast<std::uint8_t>(" ++ value src ++ ".at(" ++ value i ++ "))"
    value (PredicateOf link) = "&" ++ method link
    value (TestRune predicate input) = value predicate ++ "(" ++ value input ++ ")"
    value (AppendSpan dest src first past) =
      let (bindings, names) = arguments "span" [(ArrayLoan Octets,src), (Unsigned,first), (Unsigned,past)]
      in "([&]() { Builder& out = " ++ value dest ++ "; " ++ unwords bindings
           ++ " return append_bytes(out.bytes, " ++ intercalate ", " names ++ "); }())"
    value (Decode n first limit src) =
      "([&]() { const auto first = " ++ value first ++ "; const auto limit = " ++ value limit
      ++ "; return try_decode(" ++ local n ++ ", first, limit, " ++ value src ++ "); }())"
    value Argc = "ctx.argc"
    value (RowAt src i size) = value src ++ ".at(" ++ value i ++ ", " ++ measure size ++ ")"
    value (ElementAt src i) = value src ++ ".at(" ++ value i ++ ")"
    value (Count arg) = value arg ++ ".size()"
    value (Truth yes) = if yes then "true" else "false"
    value (Not operand) = "(!" ++ value operand ++ ")"
    value (WordFields fields) =
      "([&]() -> " ++ passing (FixedWords (length fields)) ++ " " ++
      unwords (emit "" (ReturnFields Numbers fields)) ++ "())"
    value (Called inv) = "([&]() " ++ unwords (application "" inv (\rhs -> ["return " ++ rhs ++ ";"])) ++ "())"
    -- Only the short-circuit forms can rely on C++ operand order.
    value (Binary op lhs rhs) = case op of
      And -> short "&&"
      Or -> short "||"
      Equal -> compareWith "=="
      SameTarget -> ordered "return left.offset == right.offset;"
      Greater -> compareWith ">"
      Less -> compareWith "<"
      AtMost -> compareWith "<="
      AtLeast -> compareWith ">="
      Multiply -> arithmetic U64 "mul"
      Quotient -> divide "/"
      Modulo -> divide "%"
      Plus ty -> arithmetic ty "add"
      Minus ty -> arithmetic ty "sub"
      where
        short symbol = "(" ++ value lhs ++ " " ++ symbol ++ " " ++ value rhs ++ ")"
        ordered action = "([&]() { const auto left = " ++ value lhs ++ "; const auto right = "
                       ++ value rhs ++ "; " ++ action ++ " }())"
        compareWith symbol = ordered ("return left " ++ symbol ++ " right;")
        divide op' = ordered ("if (right == 0) throw ArithmeticOverflow{}; return left " ++ op' ++ " right;")
        arithmetic ty action = ordered (width ty ++ " result; if (__builtin_" ++ action
          ++ "_overflow(left, right, &result)) throw ArithmeticOverflow{}; return result;")
    escape b = "\\x" ++ showHex b ""
