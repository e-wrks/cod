#!/bin/sh
# Run from the repository root with a fresh temporary directory.
set -eu
work=$1
# Keep both claim_fixed bodies and the relative extent-manager request.
mkdir -p "$work/claims"
cp bundled/containers/Backing.cod bundled/containers/Reuse.cod "$work/claims/"
sed '/^func claim_fixed(/,/^}/ { /^}/q; }' bundled/containers/TreeIndex.cod > "$work/claims/TreeIndex.cod"
sed -n '/^export data TreeNode\[/,/^}/p; /^export data TreeIndex\[/,/^}/p; /^func attach_child(/,/^}/p; /^func replace_node(/,/^}/p; /^func leftmost(/,/^}/p; /^func readonly_leftmost(/,/^}/p' bundled/containers/TreeIndex.cod > "$work/claims/Links.cod"
sed -n '/^using "\.\/Backing.cod"/p; /^using "\.\/Reuse.cod"/,/^};/p; /^export data Entry\[/,/^}/p; /^export data HashIndex\[/,/^}/p; /^func claim_fixed(/,/^}/p' bundled/containers/HashIndex.cod > "$work/claims/HashIndex.cod"
{
    echo 'using "cod/operators" { (%), (+) }'
    sed -n '/^using "cod\/operators"/p; /^using "cod\/operators\/Vocabulary.cod"/p; /^using "\.\/Backing.cod"/p; /^export data Entry\[/,/^}/p; /^func find_slot(/,/^}/p; /^func empty_slot(/,/^}/p; /^func index_entry(/,/^}/p' bundled/containers/HashIndex.cod
} > "$work/claims/Slots.cod"
{
    echo 'using "cod/operators" { (%), (>=), (/), (+) }'
    sed -n '/^using "cod\/lang"/p; /^using "\.\/Backing.cod"/p; /^export data Entry\[/,/^}/p; /^export data HashIndex\[/,/^}/p; /^func install_first_entry(/,/^}/p; /^func insert_entry(/,/^}/p' bundled/containers/HashIndex.cod
    sed -n '/^export data TreeNode\[/,/^}/p; /^export data TreeIndex\[/,/^}/p; /^func insert_node(/,/^}/p' bundled/containers/TreeIndex.cod
} > "$work/claims/Allocations.cod"
mkdir -p "$work/literals"
printf '%s\r\n%s\n%s\n%s\n' 'proc phrase() -> String { return """界' \
    '\u{D800}""" }' 'proc word() -> String { return "界\z" }' \
    'proc later() -> T { val n <- ; return 42 }' > "$work/literals/Text.cod"
sed 's/D800/D7FF/; s/\\z/\\t/; s/n <- ;/n <- 2;/' "$work/literals/Text.cod" > "$work/literals/Fixed.cod"

mkdir -p "$work/installed/cod/operators"
cp bundled/cod/operators/__modu__.cod "$work/installed/cod/operators/"

# Ordinary fallback and a relative request for the same bytes. A hidden
# damaged file only contributes a finding when its sibling selects it.
mkdir -p "$work/libraries/string" "$work/libraries/writers" "$work/local/string" "$work/fallback" "$work/failed/string"
cp bundled/string/Builder.cod "$work/libraries/string/"
mkdir -p "$work/fallback/bundled/string"
cp bundled/string/Builder.cod "$work/fallback/bundled/string/"
echo 'using "bundled/string/Builder.cod" StringBuilder' > "$work/fallback/Conflict.cod"
echo 'using "string/Builder.cod" StringBuilder' >> "$work/fallback/Conflict.cod"
echo 'export import "./../string/Builder.cod" StringBuilder as Output' > "$work/libraries/writers/Facade.cod"
echo 'export data Local { n:UInt64 }' > "$work/local/string/Builder.cod"
echo 'export data Local { n: }' > "$work/failed/string/Builder.cod"
echo 'using "string/Builder.cod" StringBuilder' > "$work/fallback/Direct.cod"
cp "$work/fallback/Direct.cod" "$work/failed/"
echo 'using "string/Builder.cod" Local' > "$work/local/First.cod"
echo 'using "writers/Facade.cod" Output' >> "$work/local/First.cod"
echo 'using "writers/Facade.cod" Output' > "$work/local/Reverse.cod"
echo 'using "string/Builder.cod" Local' >> "$work/local/Reverse.cod"
echo 'export data Hidden { n: }' > "$work/libraries/string/Hidden.cod"
echo 'export import "./Hidden.cod" Hidden' > "$work/libraries/string/Inspect.cod"
echo 'export type Visible;' > "$work/local/string/Hidden.cod"
echo 'using "string/Hidden.cod" Visible' > "$work/local/Hidden.cod"
cp "$work/local/Hidden.cod" "$work/local/Inspect.cod"
echo 'using "string/Inspect.cod" Hidden' >> "$work/local/Inspect.cod"

graph=examples/projects/graph
for project in changed broken; do
    mkdir -p "$work/$project/low"
    cp "$graph/Main.cod" "$work/$project/"
    cp "$graph/low/__modu__.cod" "$work/$project/low/"
done
sed 's/1450/1550/' "$graph/low/Math.cod" > "$work/changed/low/Math.cod"
sed 's/return x/val a <- ; val b <- ; return x/' "$graph/low/Math.cod" > "$work/broken/low/Math.cod"

# A directory in the project slot must block fallback to the installed catalog.
mkdir -p "$work/unreadable/cod/operators/__modu__.cod"
cp "$graph/Standard.cod" "$work/unreadable/"

mkdir -p "$work/shadow-tree/cod/operators"
printf '%s\n' 'using "cod/operators" { (⊗), (⊙) }' > "$work/shadow-tree/Standard.cod"
cat > "$work/shadow-tree/cod/operators/__modu__.cod" <<'COD'
infix left 70 (⊗)
export func (⊗)(x:UInt64, y:UInt64) -> UInt64 { return x }
infix left 80 (⊙)
export func (⊙)(x:UInt64, y:UInt64) -> UInt64 { return y }
COD

# Preserve the logical paths and exact source bytes of the real storage children.
mkdir -p "$work/types"
cp examples/projects/types/*.cod "$work/types/"
# Keep the entry bytes at their own path without shadowing the installed catalog.
mkdir -p "$work/requirements/cod/operators"
cp bundled/cod/operators/Vocabulary.cod "$work/requirements/cod/operators/"
mkdir -p "$work/relations/ordering"
cp bundled/ordering/Vocabulary.cod bundled/ordering/Scalar.cod bundled/ordering/RuneOrder.cod "$work/relations/ordering/"
sed 's/cross_cmp = cmp/= cmp/; s/cross_eq = (==)/cross_eq = ,/' bundled/ordering/Vocabulary.cod > "$work/relations/ordering/Gaps.cod"
echo 'proc later() -> T { val x <- ; return 42 }' >> "$work/relations/ordering/Gaps.cod"
mkdir -p "$work/types/compiler" "$work/types/pcl" "$work/types/examples/revisions"
cp examples/revisions/Compare.cod "$work/types/examples/revisions/"
cp compiler/SourcePosition.cod compiler/Syntax.cod compiler/Lexer.cod compiler/Formation.cod compiler/Vocabulary.cod compiler/Grouping.cod "$work/types/compiler/"
sed 's/SourceBytes, Associativity }/SourceBytes, Associativit }/' compiler/Syntax.cod > "$work/types/compiler/BadSyntax.cod"
sed 's/0:UInt64 \.\. source.size/0:UInt64 .. 1 .. source.size/' compiler/SourcePosition.cod > "$work/types/compiler/TwoRanges.cod"
cp examples/projects/pcl/__modu__.cod "$work/types/pcl/"
for file in string/Builder.cod bytes/Storage.cod os/file/Storage.cod os/path/PathStorage.cod pcl/State.cod pcl/SourceStorage.cod pcl/IndexedSource.cod pcl/Fixities.cod pcl/CharacterData.cod pcl/Characters.cod pcl/RuneDecode.cod pcl/RuneInput.cod pcl/DiagnosticStorage.cod pcl/Session.cod pcl/DiagnosticByteOrder.cod pcl/WorkingDiagnostics.cod pcl/Checkpoint.cod pcl/Choice.cod pcl/ByteInput.cod pcl/Diagnostics.cod; do
    mkdir -p "$work/types/${file%/*}"
    cp "bundled/$file" "$work/types/$file"
done

# Retain a pcl child such as Rules as the entry with its package-relative children.
# Logical string selections still reach the installed library.
mkdir -p "$work/streams/pcl" "$work/streams/os/file"
cp bundled/os/file/Input.cod bundled/os/file/Storage.cod "$work/streams/os/file/"
cp bundled/pcl/*.cod "$work/streams/pcl/"

mkdir -p "$work/writers/output"
cp examples/projects/writers/*.cod "$work/writers/"
# Isolate the policy read and the two paths to its symbol.
path_source=bundled/os/path/__modu__.cod
{
    sed -n '/^using "std:os-storage"/p; /^export enum RootParentMode:/,/^effect @fs_root_parent/p' "$path_source"
    echo 'func traversal_mode() -> RootParentMode {'
    sed -n '/^    val mode <- @fs_root_parent;/p' "$path_source"
    echo '    return mode'
    echo '}'
} > "$work/writers/RootPolicy.cod"
sed 's/L <: DisplayRenderable, R <: DiagnosticRenderable, const owner A, const owner B, owner D/L <: , const owner A, const owner B, owner D, R <: /
    /return str(a)/i\
    val missing <- ;' examples/projects/writers/Format.cod > "$work/writers/MissingBounds.cod"
cat > "$work/writers/WholeEffects.cod" <<'END'
using "os/path" { RootParentMode, var @fs_root_parent }
using "string/Builder.cod" StringBuilder
symbol from "string/Output.cod" @sout
effect @fs_root_parent <- (FollowHost:RootParentMode);
proc during(log:StringBuilder in L) -> void ∀[owner L] { effect @sout = log }
proc later() -> UInt64 { val x <- 1; return 42 }
END
sed 's/(FollowHost:RootParentMode)//; s/= log }/= }/; s/<- 1;/<- ;/' "$work/writers/WholeEffects.cod" > "$work/writers/Effects.cod"
cp examples/output/Field.cod examples/output/Relay.cod "$work/writers/output/"

sed 's/| following(value) ->/| ->/' bundled/pcl/ByteInput.cod > "$work/types/pcl/MissingGuard.cod"

sed '/^export proc match_keyword(/,/^}/ {
    s/val past <- first + count;/val past <- first + ;/
    s/session.error.offset <- past;/session.error.offset <- past + ;/
}' bundled/pcl/ByteInput.cod > "$work/types/pcl/MissingOperands.cod"

# The consumer and edit use separate files. Keep the original intact.
cat bundled/pcl/SourceStorage.cod examples/projects/Receive.cod > "$work/types/pcl/Position.cod"
sed 's/result.line <- line/result.line <- ;/' bundled/pcl/SourceStorage.cod > "$work/types/pcl/Damaged.cod"

# Same declaration text under a different original filename.
cp bundled/pcl/SourceStorage.cod "$work/types/pcl/OtherStorage.cod"
sed 's/self.history = entry;/self.history = ;/' bundled/pcl/Session.cod > "$work/types/pcl/MissingHistory.cod"

# The logical catalog request ignores both project files. A leading ./
# still reaches the first file under its ordinary project identity.
for name in std:text-storage std:text-storag; do
    mkdir -p "$work/types/$name"
    echo 'export func utf8_byte(n:UInt64) -> UInt64 { return n }' > "$work/types/$name/__modu__.cod"
done

# All three compiler revisions select the unmodified installed pcl entry.
for project in original-reader damaged-reader repaired-reader; do
    mkdir -p "$work/$project/compiler"
    cp compiler/Files.cod compiler/Project.cod "$work/$project/compiler/"
    cp compiler/Revision.cod compiler/SourcePosition.cod compiler/Lexer.cod compiler/Syntax.cod compiler/Formation.cod compiler/Vocabulary.cod compiler/Grouping.cod "$work/$project/compiler/"
done
cp compiler/Parser.cod "$work/original-reader/compiler/"
sed 's/^    Parsing, during/    Parsing as not, during/; s/Parsing::@reject/not::@reject/g' compiler/Parser.cod > "$work/repaired-reader/compiler/Parser.cod"
sed '/^proc fail_at(/,/^}/s/@reject/@active/; /^proc reject(/,/^}/s/@reject/@active/' "$work/repaired-reader/compiler/Parser.cod" > "$work/damaged-reader/compiler/Parser.cod"
sed 's/run:ParseRun <- fresh_run(64)/run:ParseRun <- ;/; s/val rendered <- false/val rendered <- ;/' compiler/Project.cod > "$work/original-reader/compiler/DamagedProject.cod"
cp examples/projects/reader/TakeNode.cod "$work/original-reader/"

mkdir -p "$work/terms-both" "$work/terms" "$work/terms-partial" "$work/terms-fixed"
cat > "$work/terms/Main.cod" <<'END'
proc first() -> A from X | {return x}
proc later() -> UInt64 { val a <- ; val b <- ; return 42 }
END
sed 's/X | {/| {/' "$work/terms/Main.cod" > "$work/terms-both/Main.cod"
sed 's/X | {/X | Y {/' "$work/terms/Main.cod" > "$work/terms-partial/Main.cod"
sed 's/<- ;/<- 1;/g' "$work/terms-partial/Main.cod" > "$work/terms-fixed/Main.cod"
mkdir -p "$work/receivers" "$work/receivers-fixed"
cat > "$work/receivers/Main.cod" <<'END'
view V[owner O, owner A, owner P] { val i:UInt64 }
proc V[O,,P].step() -> void;
proc later() -> UInt64 { val a <- ; val b <- ; return 42 }
END
sed 's/O,,P/O,A,P,/; s/<- ;/<- 1;/g' "$work/receivers/Main.cod" > "$work/receivers-fixed/Main.cod"
mkdir -p "$work/parameters" "$work/parameters-fixed"
cat > "$work/parameters/Main.cod" <<'END'
proc first(a:, here visit(ref x:, y:T, z:) -> void) -> T { return a }
proc later() -> UInt64 { val a <- ; val b <- ; return 42 }
END
sed 's/:,/:T,/g; s/:)/:T)/; s/<- ;/<- 1;/g' "$work/parameters/Main.cod" > "$work/parameters-fixed/Main.cod"

cat > "$work/types/Outer.cod" <<'END'
proc test() -> T { val v <- f(a,,g(x,y),,z) return 42 }
END
cat > "$work/types/Inner.cod" <<'END'
proc test() -> T { val v <- f(a,g(x,,y,),z,) return 42 }
END
# Keep the original is_custom and the repaired caller beside the edit.
sed -n '/^func is_custom(/,/^}/p' bundled/pcl/WorkingDiagnostics.cod > "$work/types/WholeArms.cod"
cat >> "$work/types/WholeArms.cod" <<'END'
proc check() -> T { return case x of { null | ready && ok -> a; _ | test -> !b } }
proc later() -> T { val x <- 1; return 42 }
END
sed 's/_ -> true }/_ -> }/; s/&& ok -> a;/\&\& -> ;/; s/| test -> !b/| -> !/; s/<- 1;/<- ;/' "$work/types/WholeArms.cod" > "$work/types/Arms.cod"
cat > "$work/types/Operators.cod" <<'END'
using "cod/operators" (+)
infix right 1500 (⊕)
func (⊕)(a:T,b:T) -> T { return a }
proc first() -> T { return f(a ⊗ b + c ⊕ d ⊗ e,g(x + y),a + b ⊕ c >= d) }
proc later() -> T { val x <- ; return 42 }
END
cat > "$work/types/Operands.cod" <<'END'
using "cod/operators" (+)
proc first() -> T { return f(-,g(a + ),z) }
proc later() -> T { val a <- ; val b <- ; return 42 }
END
sed 's/f(-,g(a + ),z)/f(-1,g(a + 2),z)/; s/<- ;/<- 1;/g' "$work/types/Operands.cod" > "$work/types/WholeOperands.cod"
sed '/^    view a:A/c\
    view a: := x()\
    view b: := ;\
    view c := x()' examples/projects/types/Apply.cod > "$work/types/DamagedApply.cod"
cat > "$work/types/Brackets.cod" <<'END'
using "cod/operators" (+)
proc first() -> T { return source[at + ,g(i),token.first + ] }
proc later() -> T { val x <- ; return 42 }
END
cat > "$work/types/Braces.cod" <<'END'
proc init() -> T { val v <- }
proc transfer() -> T { x <- }
proc assign() -> T { x = }
proc later() -> T { return 42 }
END
echo 'proc test() -> T { return if(g(a,,x),,b){x}else{y} }' > "$work/types/Condition.cod"

# Independent revisions at the same logical command and dependency paths.
for root in rates revised; do
    mkdir -p "$work/$root/billing"
    cat > "$work/$root/__main__.cod" <<'COD'
using "billing" { rate }
symbol from "std:io" @print
behave @print(rate())
COD
done
echo 'export func rate() -> UInt64 { return 42 }' > "$work/rates/billing/__modu__.cod"
echo 'export func rate() -> UInt64 { return 43 }' > "$work/revised/billing/__modu__.cod"
cat > "$work/rates/Edit.cod" <<'COD'
symbol from "std:io" @print
val charge <- ;
behave @print(charge)
COD
cat > "$work/rates/Open.cod" <<'COD'
symbol from "std:io" @print
using "Absent.cod" { rate,
val charge <- ;
behave @print(charge)
COD
cat > "$work/rates/Names.cod" <<'COD'
data(1)
proc data(x:UInt64) -> void {}
cap Log { export here @stop() -> ⊥, export here @abort() -> ⊥ }
behave Log::@stop()
data(2) # 終
;
proc proc(x:UInt64) -> void {}
proc func(x:UInt64) -> void {}
proc export() -> void {}
proc(3)
val n <- 4
func(n);
export()
behave Log::@abort()
COD
echo 'symbol from "std:io" @prnt' > "$work/rates/Typo.cod"
echo 'using "std:io" var @print' > "$work/rates/Variable.cod"
cat > "$work/rates/Incomplete.cod" <<'COD'
cap Log { export here @stop() -> ⊥ }
behave Log::@stop()
behave Log::@discard(;
COD
