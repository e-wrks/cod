#!/bin/sh
# Run from the repository root with a fresh temporary directory.
set -eu
work=$1
mkdir -p "$work/literals"
printf '%s\r\n%s\n%s\n%s\n' 'proc phrase() -> String { return """界' \
    '\u{D800}""" }' 'proc word() -> String { return "界\z" }' \
    'proc later() -> T { val n <- ; return 42 }' > "$work/literals/Text.cod"
sed 's/D800/D7FF/; s/\\z/\\t/; s/n <- ;/n <- 2;/' "$work/literals/Text.cod" > "$work/literals/Fixed.cod"

mkdir -p "$work/installed/cod/operators"
cp bundled/cod/operators/__modu__.cod "$work/installed/cod/operators/"

# A logical conflict does not read either body. The installed facade
# still selects its sibling by a relative request in either order.
mkdir -p "$work/libraries/string" "$work/local/string" "$work/fallback" "$work/failed/string"
cp bundled/string/Builder.cod "$work/libraries/string/"
mkdir -p "$work/fallback/bundled/string"
cp bundled/string/Builder.cod "$work/fallback/bundled/string/"
echo 'using "bundled/string/Builder.cod" StringBuilder' > "$work/fallback/Conflict.cod"
echo 'using "string/Builder.cod" StringBuilder' >> "$work/fallback/Conflict.cod"
echo 'export import "./Builder.cod" StringBuilder as Output' > "$work/libraries/string/Facade.cod"
echo 'export data Local { n:UInt64 }' > "$work/local/string/Builder.cod"
echo 'export data Local { n: }' > "$work/failed/string/Builder.cod"
echo 'using "string/Builder.cod" StringBuilder' > "$work/fallback/Direct.cod"
cp "$work/fallback/Direct.cod" "$work/failed/"
cat > "$work/failed/Marked.cod" <<'EOF'
using "string/Builder.cod" StringBuilder as Builder
export Builder
export StringBuilder
EOF
cat > "$work/failed/Short.cod" <<'EOF'
using "string/Builder.cod" { C { @s as @slot }, H { op as mapped }, E { A } }
export var @slot
export mapped
export A
EOF
echo 'using "string/Builder.cod" Local' > "$work/local/First.cod"
echo 'using "string/Facade.cod" Output' >> "$work/local/First.cod"
echo 'using "string/Facade.cod" Output' > "$work/local/Reverse.cod"
echo 'using "string/Builder.cod" Local' >> "$work/local/Reverse.cod"
echo 'export data Hidden { n: }' > "$work/libraries/string/Hidden.cod"
echo 'export import "./Hidden.cod" Hidden' > "$work/libraries/string/Inspect.cod"
echo 'export type Visible;' > "$work/local/string/Hidden.cod"
echo 'using "string/Hidden.cod" Visible' > "$work/local/Hidden.cod"
cp "$work/local/Hidden.cod" "$work/local/Inspect.cod"
echo 'using "string/Inspect.cod" Hidden' >> "$work/local/Inspect.cod"

# A logical request competes with the installed definition. The pcl
# entry still needs its own relative Parsing from that installation.
mkdir -p "$work/split/pcl"
echo 'export cap Parsing {}' > "$work/split/pcl/Parsing.cod"
cat > "$work/split/Use.cod" <<'END'
using "pcl/Parsing.cod" Parsing as Local
using "pcl" Parsing as Stock
val later <- ;
export Local
export Parsing
END

graph=workloads/projects/graph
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

# The same damaged entry and provider with and without the directory.
mkdir -p "$work/available"
echo 'export func early() -> UInt64 { val n <- ; return 42 }' > "$work/available/First.cod"
cat > "$work/available/Pending.cod" <<'COD'
using "./First.cod" early
val pending <- ;
using "cod/operators" (+)
COD
cp "$work/available/"*.cod "$work/unreadable/"

mkdir -p "$work/reserved/cod/operators"
printf '%s\n' 'using "cod/operators" { (⊗), (⊙) }' > "$work/reserved/Standard.cod"
cat > "$work/reserved/cod/operators/__modu__.cod" <<'COD'
infix left 70 (⊗)
export func (⊗)(x:UInt64, y:UInt64) -> UInt64 { return x }
infix left 80 (⊙)
export func (⊙)(x:UInt64, y:UInt64) -> UInt64 { return y }
COD

# Only the marked function publishes composition. Select the mapper
# separately so it cannot supply the composition rank.
mkdir -p "$work/composition"
cp bundled/monad/Operations.cod "$work/composition/"
sed '
    s/^export proc (·)/proc (·)/
    s/^export func (·)/default export func (·)/
' bundled/monad/__modu__.cod > "$work/composition/Monad.cod"
{
    echo 'using "./Monad.cod";'
    echo 'using "./Monad.cod" (<$>)'
    sed -n '/^func chain()/p' workloads/projects/types/Mapping.cod
} > "$work/composition/Chain.cod"

mkdir -p "$work/types"
cp workloads/projects/types/*.cod "$work/types/"
{
    echo 'export from "os" { argv as arguments, exit as stop };'
    cat "$work/types/RequireOperand.cod"
} > "$work/types/Operand.cod"
{
    echo 'using "./Operand.cod" { arguments, stop };'
    echo 'using "os/__modu__.cod" { argv as arguments, exit as stop };'
} > "$work/types/Launch.cod"
# The same builtin heads reach both the forwarding file and the caller.
echo 'export from "cod/lang" { SourceLocation as Origin, source_location as origin }' > "$work/types/Origins.cod"
{
    echo 'using "./Origins.cod" { Origin, origin }'
    echo 'using "cod/lang/__modu__.cod" { SourceLocation as Origin, source_location as origin }'
    echo 'using "./ReportSite.cod" report'
    echo 'report(origin())'
} > "$work/types/ForwardSite.cod"
# Join both reservations to their successors on the same line.
sed '/^    a = make Link in graph;$/ {
    N
    N
    s/;\n    / /g
}' "$work/types/Peer.cod" > "$work/types/AdjacentPeer.cod"
# Keep the same two-node graph with a contextual name for its first slot.
rename_peer() {
    sed "s/ref a:Node/ref $1:Node/; s/^    a =/    $1 =/; s/init a(/init $1(/; s/2:UInt64, a)/2:UInt64, $1)/" \
        "$work/types/Peer.cod"
}
rename_peer one > "$work/types/WordPeer.cod"
rename_peer two > "$work/types/NotPeer.cod"
sed '2s/(cb -> state)/((key -> state))/; s/(callback -> O)/((callback -> O))/' \
    "$work/types/Projection.cod" > "$work/types/GroupedOwner.cod"
{
    sed '2s/-> state/-> /' "$work/types/Projection.cod"
    echo 'val later <- ;'
} > "$work/types/MissingOwner.cod"
{
    sed 's/init a(1:UInt64, b)/init a(1:UInt64,, b)/' "$work/types/Peer.cod"
    echo 'val later <- ;'
} > "$work/types/MissingPeerInput.cod"
{
    sed 's/init a(1:UInt64, b)/init a(f(/' "$work/types/Peer.cod"
    echo 'val later <- ;'
} > "$work/types/UnclosedPeer.cod"
{
    sed 's/init a(1:UInt64, b)/init a(f(b ->/; s/init b(2:UInt64, a)/init b(->/' "$work/types/Peer.cod"
    echo 'val later <- ;'
} > "$work/types/PeerLabels.cod"
sed 's/ref node:Node in arena;/ref node:Node in arena = ;/' "$work/types/CreateNode.cod" > "$work/types/UnfinishedNode.cod"
sed '/^ref node:Node in arena;$/ {
    N
    s/;\n/ /
}' "$work/types/CreateNode.cod" > "$work/types/AdjacentNode.cod"
{
    sed 's/register(child, fresh)/register(child,, fresh)/' "$work/types/LinkGraph.cod"
    echo 'val later <- ;'
} > "$work/types/MissingLink.cod"
sed -n '/^proc connect(/,/^}$/ {
    s/fresh = make Link in D/fresh = reserve() where [D]/
    p
}' "$work/types/LinkTarget.cod" > "$work/types/ReservedLink.cod"
sed -n '/^proc reserve()/,/^}$/ {
    s/ref a:Node in graph, b:Node in graph,/ref a:, b:Node in ,/
    /^}$/i\
    val later <- ;
    p
}' "$work/types/LinkTarget.cod" > "$work/types/MissingSlots.cod"
sed 's/return out <- input/return out <- ;/
     s/out <- input -> target/out <- -> target/
     /    out <- input/a\
    val later <- ;
' "$work/types/Point.cod" > "$work/types/MissingPoint.cod"
sed -n '1s/^data/export data/p' "$work/types/Point.cod" > "$work/types/WritePoint.cod"
cat >> "$work/types/WritePoint.cod" <<'COD'
export func (<-)(out:Point in D, input:const Point in S) -> ref const Point in D
    ∀[owner D, const owner S] {
    out.n <- input.n
    return out
}
COD
cat > "$work/types/RelayPoint.cod" <<'COD'
using "./WritePoint.cod" { Point, (<-), (<-) as (<+>) }
proc relay(out:Point in D, middle:Point in D, input:const Point in S) -> void
    ∀[owner D, const owner S] {
    out <+> middle <- input # Keep the intermediate destination.
    ;
    return
}
COD
cat > "$work/types/ReadPoint.cod" <<'COD'
using "./WritePoint.cod" { Point, (<-) }
func first(value:const Point in D) -> UInt64 ∀[const owner D] { return value.n }
func transfer_then_read(out:Point in D, input:const Point in S) -> UInt64
    ∀[owner D, const owner S] {
    return first(out <- input -> value)
}
COD
sed 's/out <- input -> value/out <- -> value/' "$work/types/ReadPoint.cod" > "$work/types/NoInput.cod"
cat > "$work/types/ChoosePoint.cod" <<'COD'
using "./WritePoint.cod" { Point, (<-) }
func choose(flag:bool, out:Point in D, a:const Point in S, b:const Point in S)
    -> ref const Point in D ∀[owner D, const owner S] {
    return if (flag) { out <- a } else { out <- b }
}
proc assign(flag:bool, out:Point in D, a:const Point in S, b:const Point in S)
    -> void ∀[owner D, const owner S] {
    case flag of { true -> out <- a; _ -> out <- b }
}
COD
sed 's/out <- a /out <- /
     s/out <- a;/out <- ;/
     /case flag/ {
         s/out <- b }/out <- }/
         p
         s/out <- //g
         a\
    val later <- ;
     }' "$work/types/ChoosePoint.cod" > "$work/types/MissingChoices.cod"
sed 's/transfer Entry { tree, next }/transfer Entry { tree, next,/
     s/region y = pkg <- source/region y = ;/' \
    "$work/types/NestedRegions.cod" > "$work/types/UnclosedPolicy.cod"
sed '/^}$/q
     s/transfer Entry { tree, next }/transfer Entry { next.tree, tree, Entry::tree }/
     s/region y = pkg <- source/region y = ;/' \
    "$work/types/NestedRegions.cod" > "$work/types/QualifiedFields.cod"
mkdir -p "$work/open-default"
cp "$work/types/Cursors.cod" "$work/types/SelectCursor.cod" "$work/open-default/"
sed '$s/}$//' "$work/types/CursorAlias.cod" > "$work/open-default/CursorAlias.cod"
sed 's/infix left 1400/infix left 1600/' "$work/types/Adjust.cod" > "$work/types/Higher.cod"
# Keep the initialized output and body while the routine name can also
# start a new declaration after a standalone publication.
sed -n '/^func (<-)(init val var /,/^}/ {
    s/^func (<-)/export func copy/
    p
}' bundled/os/path/PathComponents.cod > "$work/types/Initialize.cod"
# Keep the relative path to the exception product. Repair only the member
# selection so that the independent edit inside emitRepr stays visible.
mkdir -p "$work/adapter/diagnostics"
cp bundled/os/path/PathComponents.cod "$work/adapter/"
sed 's/^func (<-)/default export func (<-)/' bundled/os/path/PathComponents.cod > "$work/adapter/Published.cod"
cat > "$work/adapter/Transfer.cod" <<'COD'
using "./Published.cod";
export (<-);
func copy_spelling(init val var out:String in D, input:const String in S) -> void
    ∀[owner D, const owner S] {
    ( # Transfer using the selected family.
        <- )(out, input)
}
COD
echo 'export from "./Transfer.cod" (<-) as (<+>);' > "$work/adapter/Forward.cod"
cat > "$work/adapter/Reported.cod" <<'COD'
using "./Forward.cod" (<+>);
using "./Published.cod" (<-) as (<+>);
using "string/Output.cod" emit
proc copy_and_emit(init val var out:String in D, input:const String in S) -> void
    ∀[owner D, const owner S] {
    out <+> input;
    emit(out)
}
COD
sed 's/out <+> input;/out <+> ;/
     /emit(out)/a\
    val later <- ;
' "$work/adapter/Reported.cod" > "$work/adapter/Unfinished.cod"
cat > "$work/adapter/PathText.cod" <<'COD'
import "./Published.cod";
data PathText { const ref spelling:String }
export func (<-)(init val var out:PathText in D, input:const PathText in S) -> void
    ∀[owner D, const owner S] {
    out = make PathText in D { spelling = make String(input.spelling) in D }
    return
}
COD
sed '1s/^import/using/' "$work/adapter/PathText.cod" > "$work/adapter/Denied.cod"
printf 'using "./PathText.cod" (<-);\nusing "./Published.cod";\n' > "$work/adapter/Both.cod"
sed '1s/ InvalidPathComponentException;/ { InvalidPathComponentException, InvalidPathComponentReason { EmptyComponen } };/
     s/val reason <- self.reason;/val reason <- ;/' \
    bundled/os/path/diagnostics/__modu__.cod > "$work/adapter/diagnostics/Damaged.cod"
sed 's/<: DiagnosticRenderable;/<: DiagnosticRenderabl;/' "$work/adapter/diagnostics/Damaged.cod" > "$work/adapter/diagnostics/Parent.cod"
sed 's/EmptyComponen /EmptyComponent /' "$work/adapter/diagnostics/Damaged.cod" > "$work/adapter/diagnostics/Repaired.cod"

mkdir -p "$work/vector"
cp workloads/projects/vector/*.cod "$work/vector/"
# Read the equality vocabulary as project text, without catalog privileges.
mkdir -p "$work/requirements/cod/operators"
cp bundled/cod/operators/Vocabulary.cod "$work/requirements/cod/operators/"
# An application supplies a file at a reserved logical path.
mkdir -p "$work/ordering-edit/ordering"
echo 'export data Ordering { value:UInt64 }' > "$work/ordering-edit/ordering/Scalar.cod"
printf '%s\n' 'using "ordering" Ordering' 'val later <- ;' > "$work/ordering-edit/Use.cod"
mkdir -p "$work/relations/ordering"
cp bundled/ordering/Vocabulary.cod bundled/ordering/RuneOrder.cod "$work/relations/ordering/"
# A rejected import cannot explain the missing local left head.
cat > "$work/relations/Imported.cod" <<'COD'
using "cod/operators" (==)
using "ordering/Scalar.cod" { Ordering {..}, Comparable, cmp }
import "cod/operators/Vocabulary.cod" { Eq, Absent }
COD
sed -n '/^knowhow Eq.*defaults via/,/^}/p' bundled/cod/operators/Vocabulary.cod >> "$work/relations/Imported.cod"
printf '\nval later <- ;\n' >> "$work/relations/Imported.cod"
# Keep the local Eq head and lose just its prerequisite with the group.
sed -e '/^export knowhow Eq\[UInt32\]/,$d' -e 's/Comparable, cmp/Comparable, Absent, cmp/' \
    bundled/cod/operators/Vocabulary.cod > "$work/relations/Prerequisite.cod"
echo 'val later <- ;' >> "$work/relations/Prerequisite.cod"
sed 's/cross_cmp = cmp/= cmp/; s/cross_eq = (==)/cross_eq = ,/' bundled/ordering/Vocabulary.cod > "$work/relations/ordering/Gaps.cod"
echo 'proc later() -> T { val x <- ; return 42 }' >> "$work/relations/ordering/Gaps.cod"
mkdir -p "$work/types/compiler" "$work/types/pcl" "$work/types/workloads/revisions"
cp workloads/revisions/Compare.cod "$work/types/workloads/revisions/"
cp compiler/SourcePosition.cod compiler/Syntax.cod compiler/Lexer.cod compiler/Spelling.cod compiler/Formation.cod compiler/Discovery.cod compiler/Vocabulary.cod compiler/Grouping.cod "$work/types/compiler/"
cp -R compiler/formation "$work/types/compiler/"
sed 's/ByteSpan, Associativity }/ByteSpan, Associativit }/' compiler/Syntax.cod > "$work/types/compiler/BadSyntax.cod"
sed 's/0:ByteOffset \.\. source.size/0:ByteOffset .. 1 .. source.size/' compiler/SourcePosition.cod > "$work/types/compiler/TwoRanges.cod"
cp workloads/projects/pcl/__modu__.cod "$work/types/pcl/"
# Preserve the logical paths and exact source bytes of the real storage children.
for file in string/Builder.cod bytes/__modu__.cod bytes/Storage.cod os/file/Storage.cod os/path/PathStorage.cod pcl/State.cod pcl/SourceStorage.cod pcl/IndexedSource.cod pcl/Fixities.cod pcl/CharacterData.cod pcl/Characters.cod pcl/RuneDecode.cod pcl/RuneInput.cod pcl/DiagnosticStorage.cod pcl/Session.cod pcl/DiagnosticByteOrder.cod pcl/WorkingDiagnostics.cod pcl/Checkpoint.cod pcl/Choice.cod pcl/ByteInput.cod pcl/Diagnostics.cod; do
    mkdir -p "$work/types/${file%/*}"
    cp "bundled/$file" "$work/types/$file"
done

# Retain a pcl child such as Rules as the entry with its package-relative children.
# Logical string selections still reach the installed library.
mkdir -p "$work/streams/pcl" "$work/streams/os/file"
cp bundled/os/file/Input.cod bundled/os/file/Storage.cod "$work/streams/os/file/"
cp bundled/pcl/*.cod "$work/streams/pcl/"

# Receive the variable through Rating without a direct selection in ScoreOnly.
mkdir -p "$work/score-results"
for name in Rating ScoreOnly Pricing Reject Clock; do
    cp "workloads/projects/writers/$name.cod" "$work/score-results/"
done
for name in Score OtherScore; do
    sed 's/UInt64/exception :SaveError[Batch[UInt64]]/' "workloads/projects/writers/$name.cod" > "$work/score-results/$name.cod"
done
sed 's/-> UInt64 in/-> exception :const SaveError in/' workloads/projects/writers/Adjust.cod > "$work/score-results/Adjust.cod"
for name in ScoreResult AdjustResult; do
    sed '1s/-> /-> exception : /' "workloads/projects/writers/$name.cod" > "$work/score-results/$name.cod"
done

# Keep the requesting cap intact, then misspell just its inclusion.
cp -R "$work/score-results" "$work/score-gap"
sed 's/UInt64/exception :/' workloads/projects/writers/Score.cod > "$work/score-gap/Score.cod"
sed 's/using @score,/using @scorx,/' workloads/projects/writers/Rating.cod > "$work/score-gap/Typo.cod"
printf 'val later <- ;\n' >> "$work/score-gap/Typo.cod"

mkdir -p "$work/writers/output"
cp workloads/projects/writers/*.cod "$work/writers/"
{
    sed 's/bool throws IOException/bool throws/' "$work/writers/CheckedDelivery.cod"
    echo 'func later() -> UInt64 { val broken <- ; return 42 }'
} > "$work/writers/UncheckedName.cod"
cat > "$work/writers/Steps.cod" <<'END'
using "cod/operators" { (+), (-), (*), (/) }
func axis()->T { return m[lo + 1 .. hi - 1 /+ k * 2, j] }
func stop()->T { return m[lo .. (dy - 1), j] }
func reverse()->T { return m[lo .. /- 1, j] }
func gap()->T { return m[lo .. hi /+, j] }
func later()->UInt64 { val x <- ; return 42 }
func stopped()->T { return m[lo .. dy -1 /+ 2, j] }
func signed()->T { return m[lo .. /- -1 * 2, j] }
func grouped()->T { return m[lo .. dy(k), lo .. /+ dy(k), j] }
func slash()->T { return m[lo .. hi / -x, lo .. hi /- x] }
func words()->T { return m[lo .. /+ add -1, lo .. /+ up +2, lo .. /+ at -3, lo .. dy and x, lo .. /+ (-)(k,j)] }
END
cat > "$work/writers/SavedSteps.cod" <<'END'
func stop()->T { return f(lo .. dy(k,), j) }
func step()->T { return f(lo .. hi /+ (k), j) }
func bad()->T { return f(lo .. hi /-, j) }
func later()->T { val x <- ; return 9 }
proc loop()->void { for (i in 1 ..= 5 /+ 2) { show(i) } }
END
cat > "$work/writers/ReturnNumber.cod" <<'END'
func direct()->UInt64 { return 10u64; }
func local()->Float32 { return {{ return 1.5f32; }} }
func guarded(flag:bool, u64:UInt64)->UInt64 { if (flag) return 10u64; }
func split(flag:bool, u64:UInt64)->UInt64 { if (flag) return 10; u64 }
func braced(flag:bool, u64:UInt64)->UInt64 { if (flag) { return 10u64; } u64 }
func call()->UInt64 { return 10u64(); }
func later()->T { val bad <- ; return x }
END
cat > "$work/writers/Measures.cod" <<'END'
"""Distance."""
default export unit m;
unit cm;
export cm
export type Plain =: UInt32
END
cat > "$work/writers/Another.cod" <<'END'
default { m }
export unit m;
END
cat > "$work/writers/Lengths.cod" <<'END'
export from "./Measures.cod" m as distance
export from "./Another.cod" m as other
END
cat > "$work/writers/Step.cod" <<'END'
using "./Measures.cod" cm as step
export step
END
cat > "$work/writers/MeasureUse.cod" <<'END'
using "./Lengths.cod" distance
using "./Step.cod" step as delta
using "./Another.cod" m as scale
unit unit;
unit(x)
unit <- value
END
cat > "$work/writers/PublishUnit.cod" <<'END'
unit unit; export unit unit length;
END
cat > "$work/writers/SelectUnit.cod" <<'END'
using "./PublishUnit.cod" unit unit elapsed;
export unit ;
END
cat > "$work/writers/MeasureGaps.cod" <<'END'
unit ;
unit ;
unit x
unit x;
export x
func later()->T { val bad <- ; return 1 }
END
cat > "$work/writers/MeasureErrors.cod" <<'END'
using "./Measures.cod" { m, missing }
using "./Measures.cod" m as length
using "Measures.cod" cm
using "./Lengths.cod" distance
using "./Lengths.cod" other
using "./Measures.cod" Plain
type Copy = Plain
type NotAType = length
func later()->T { val bad <- ; return x }
END
cat > "$work/writers/MeasureBatch.cod" <<'END'
using "./Lengths.cod" distance
using "./Lengths.cod" other
using "./Another.cod"
END
cat > "$work/writers/RequestTie.cod" <<'END'
using "./Measures.cod" unit(k)()
using "./Measures.cod" cm
using "./Another.cod" m as other
func later()->T { val bad <- ; return 1 }
END
sed '1s/(k)/(k,)/' "$work/writers/RequestTie.cod" > "$work/writers/RequestCall.cod"
cat > "$work/writers/Quantities.cod" <<'END'
export array Rates[UInt32(Neuron)]:Float32(Value)
export type Mass =: Float32(kg)
export data Cell { row:UInt32(Row), column:UInt32(Col) }
data Grid { rows:Rows[Cell[UInt32(Row)],Float64(m)] }
func read(rows:Rows[Cell[UInt32 # 界
    (Row)]])->Cell[UInt32(Col)] { return rows[UInt32(Row)] }
func measure(a:Float64(m), b:Float64(s*), c:Float64(m* <- cm <- mm))->UInt32(Row) {
    val i:UInt32(Row) <- row()
    return i
}
func axis()->T { return case s of {
    (val t:UInt32(Row)) -> one;
    (val lo:UInt32(Row) .. /+ _) -> start;
    (.. val hi:UInt32(Col)) -> stop;
    (.. /+ val d:UInt32(Step)) -> step;
    _ -> other
} }
END
cat > "$work/writers/ResultTypes.cod" <<'END'
func position() -> { line:Rows[Cell[UInt32(Row)]], byte_column:Size(m), apply:func(A)->R } ∀[view R] {
    return { rows -> line, column -> byte_column, f -> apply }
}
END
cat > "$work/writers/ResultUnitGap.cod" <<'END'
func position() -> { line:Rows[Cell[UInt32()]], byte_column:UInt64 } {
    return { rows -> line, column -> byte_column }
}
func later()->T { val bad <- ; return 1 }
END
cat > "$work/writers/FuncType.cod" <<'END'
type Size =: UInt32
unit m;
data Pair[owner O] { amount:Size(m), apply:func(A)->B in O }
func scale(a:Size(m* <- cm), b:func(m)->U in O)->Size(m) { return a }
func choose()->T { return case s of {
    val x:Size(m) -> apply(x);
    val y:func(m)->T in O | ok(y) -> use(y);
    (val z:Size(m)) -> z;
    (.. /+ val d:Size # 界
        (dy)) -> d;
    _ -> fallback
} }
END
cat > "$work/writers/Applications.cod" <<'END'
func typed()->T {
    val x:Rows[UInt32] <- rows
    const val y:Rows[Cell[UInt32(Row)]] <- pass(make Rows[Cell[UInt32(Row)]]())
    return y
}
func pick(following:func(UInt8)->bool)->T {
    val accepts:func(UInt8)->bool <- following
    const val amount:Size(m) <- n
    return accepts(b)
}
func direct()->T { return make Rows[UInt32(Row)]() }
func split()->T { return item; Rows[UInt32(Row)]() }
func indexed()->T { val x <- item table[UInt32(Row)] <- x return x }
func arm()->T { return case s of { val x:Rows[UInt32(Row)] -> x; _ -> y } }
END
cat > "$work/writers/BetweenArms.cod" <<'END'
func f()->T { return case s of { val x:Rows[UInt32(Row)] <- m; _ -> z } }
func later()->T { val bad <- ; return 1 }
END
cat > "$work/writers/ProductAlias.cod" <<'END'
data Rep { bits:UInt32 }
data Box[T] { val x:T }
type One = Box[Rep]
type Copy = One
END
sed 's/Box\[Rep\]/Box[Rep(m)]/' "$work/writers/ProductAlias.cod" > "$work/writers/QuantityArgument.cod"
cat > "$work/writers/NestedAlias.cod" <<'END'
data Rep { bits:UInt32 }
data Box[T] { val x:T }
type One = Box[Rep[UInt32(Row),],]
type Copy = One
type Child <: Parent[Cell[UInt32(Row),],],;
func later()->T { val bad <- ; return 1 }
END
cat > "$work/writers/OwnerArgument.cod" <<'END'
view V[owner O] { val i:UInt64 }
view Pair[T, owner O] { val j:UInt64 }
proc V[Cell[Rep]].step() -> void;
proc Pair[Rep,Cell[UInt32(Row)]].step() -> void;
proc Pair[Cell[UInt32(Row)],O].read() -> void;
func later()->T { val bad <- ; return 1 }
END
cat > "$work/writers/QuantityBases.cod" <<'END'
array A[UInt32]:Float32; (Value)(read)()
array B[UInt32]:Float32(Value); (read)()
array C[UInt32]:Float32(Value)(read)()
array D[UInt32]:Float32(Value)[1].next()
func later()->T { val bad <- ; return x }
END
cat > "$work/writers/UnitAlias.cod" <<'END'
export type Rep =: Float32
export type Length = Rep(m)
export type Next = Length
END
cat > "$work/writers/Mirror.cod" <<'END'
using "cod/operators" { (==) }
func axis()->T { return case s of {
    (..) -> all;
    (.. /- val d:Int64) | d == -1 -> rev;
    (val lo .. /+ _) -> some;
    (..= val dy) -> last;
    (.. /+ val dy) -> step;
    (.. /-) -> gap;
    (_ ..= val hi) -> both;
    (val ..) -> name;
    (val lo: ..= /- _) -> ty;
    (.. /+ val :T) -> item;
    (val dy .. /+ val dy) -> ok;
    (.. _) -> end;
    (_) -> any;
    _ -> other
} }
func later()->T { val x <- ; return 9 }
END
cat > "$work/writers/InputClose.cod" <<'END'
func f(x:UInt64 -> UInt64 { return x }
proc check(here body() -> void throws Inner-> void throws Outer { body() }
proc relay(here send() -> bool throws -> void throws Outer {}
func step(x:UInt64, # 界
    -> UInt64 { return x }
proc empty( -> void {}
val n <- ;
func later() -> UInt64 { return 42 }
END
cp -R workloads/projects/writers/scoring workloads/projects/writers/cartons "$work/writers/"
# Pricing includes a free symbol. Quotes declares its own member.
for cap in Pricing Quotes; do
    cat > "$work/writers/${cap}Miss.cod" <<END
using "./$cap.cod" { $cap { @quote }, Unknown }
export cap Local { using @quote }
proc ask() -> UInt64 { return perform Local::@quote(1) }
val later <- ;
END
done
# An independent edit moves the declaration while an earlier reader still owns its text.
cp -R bundled "$work/shifted"
{ printf '# π\r\n'; cat bundled/pcl/Parsing.cod; } > "$work/shifted/pcl/Parsing.cod"
cat > "$work/writers/Allowed.cod" <<'END'
using "./Grammar.cod" Grammar as P { @reject }

export proc quit() -> void { behave P::@reject() }
END
# A second client has equal site offsets and a different qualifier.
sed 's/as P/as Q/; s/P ::/Q ::/' "$work/writers/Private.cod" > "$work/writers/OtherReader.cod"
{
    sed 's/@rate <- 10;/@rate <- 10u64;/' workloads/projects/writers/CurrentRate.cod
    printf '\nval later <- ;\n'
} > "$work/writers/OldRate.cod"
cat > "$work/writers/Clients.cod" <<'END'
using "./Private.cod" bad
using "./Allowed.cod" quit
using "./OtherReader.cod" bad as other
using "./Private.cod" bad as again
END
# Ask which level the caller installed, beside the original read.
{
    sed -n '/^val @level:/p; /^symbol @read:/p; /^proc current()/p; /^proc @read()/p' workloads/projects/writers/Replay.cod
    cat <<'END'
proc at_start() -> bool {
    return case @level of { 10 -> true; _ -> false }
}
proc next_level() -> void {
    case @read() of { (10:UInt64) | at_start() -> { @level <- 20 }; _ -> {} }
}
END
} > "$work/writers/ReplayLevel.cod"
# Isolate the policy read and the two paths to its symbol.
path_source=bundled/os/path/__modu__.cod
{
    sed -n '/^using "std:os-storage"/p; /^export enum RootParentMode:/,/^effect @fs_root_parent/p' "$path_source"
    echo 'func traversal_mode() -> RootParentMode {'
    sed -n '/^    val mode <- @fs_root_parent;/p' "$path_source"
    echo '    return mode'
    echo '}'
    echo 'func follows_host() -> bool {'
    echo '    return case @fs_root_parent of { FollowHost -> true; _ -> false }'
    echo '}'
} > "$work/writers/RootPolicy.cod"
sed 's/L <: DisplayRenderable, R <: DiagnosticRenderable, const owner A, const owner B, owner D/L <: , const owner A, const owner B, owner D, R <: /
    /return str(a)/i\
    val missing <- ;' workloads/projects/writers/Format.cod > "$work/writers/MissingBounds.cod"
cat > "$work/writers/WholeEffects.cod" <<'END'
using "os/path" { RootParentMode, var @fs_root_parent }
using "string/Builder.cod" StringBuilder
symbol from "string/Output.cod" @sout
effect @fs_root_parent <- (FollowHost:RootParentMode);
proc during(log:StringBuilder in L) -> void ∀[owner L] { effect @sout = log }
proc later() -> UInt64 { val x <- 1; return 42 }
END
sed 's/(FollowHost:RootParentMode)//; s/= log }/= }/; s/<- 1;/<- ;/' "$work/writers/WholeEffects.cod" > "$work/writers/Effects.cod"
cp workloads/output/Field.cod workloads/output/Relay.cod "$work/writers/output/"

sed 's/| following(value) ->/| ->/' bundled/pcl/ByteInput.cod > "$work/types/pcl/BareBar.cod"
sed 's/| following(value) ->/| following(value) \&\& ->/
    /^export proc match_keyword(/,/^}/s/val past <- first + count;/val past <- first + ;/' \
    bundled/pcl/ByteInput.cod > "$work/types/pcl/UnfinishedGuard.cod"

sed '/^export proc match_keyword(/,/^}/ {
    s/val past <- first + count;/val past <- first + ;/
    s/session.error.offset <- past;/session.error.offset <- past + ;/
}' bundled/pcl/ByteInput.cod > "$work/types/pcl/MissingOperands.cod"

# The consumer and edit use separate files. Keep the original intact.
cat bundled/pcl/SourceStorage.cod workloads/projects/Receive.cod > "$work/types/pcl/Position.cod"
sed '/^        middle <- /d
     s|lines\[middle\]|lines[middle <- low + (high - low) / 2]|' \
    bundled/pcl/SourceStorage.cod > "$work/types/pcl/Midpoint.cod"
sed 's/result.line <- line/result.line <- ;/' bundled/pcl/SourceStorage.cod > "$work/types/pcl/Damaged.cod"
sed 's/lines\[low\], offset)/lines[low;/' bundled/pcl/SourceStorage.cod > "$work/types/pcl/Interrupted.cod"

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
    cp compiler/Files.cod compiler/Project.cod compiler/Parser.cod compiler/Entry.cod compiler/ByteCopy.cod "$work/$project/compiler/"
    cp compiler/Revision.cod compiler/SourcePosition.cod compiler/Lexer.cod compiler/Families.cod compiler/Spelling.cod compiler/Syntax.cod compiler/Formation.cod compiler/Discovery.cod compiler/Vocabulary.cod compiler/Grouping.cod "$work/$project/compiler/"
    cp -R compiler/formation compiler/grammar "$work/$project/compiler/"
done
cat > "$work/original-reader/PrivateInputs.cod" <<'END'
using "./compiler/formation" { complete_inputs, plain_signature }
using "./compiler/formation/contracts" plain_target
using "./compiler/formation" plain_target
using "./compiler/formation/contracts/Inputs.cod" complete_inputs
END
cp compiler/TokenReader.cod "$work/original-reader/compiler/"
# Each edited module has its own Grammar. The edited Selections file selects
# the parent and calls its local child rule before a member list.
sed '
    s/Expectation, cut,/Expectation, Parsing as Cap, cut,/
    s|^using "pcl/Parsing\.cod" { recover_committed,|using "pcl/Parsing.cod" { offset, recover_committed,|
    /^proc member_list(/i\
cap Grammar extends Cap {}\
Grammar::functor cursor() -> ByteOffset { return offset() }
    /^proc member_list(/,/^}/s/r\.run\.state\.offset/cursor()/
' compiler/grammar/Selections.cod > "$work/repaired-reader/compiler/grammar/Selections.cod"
cp "$work/repaired-reader/compiler/grammar/Selections.cod" "$work/damaged-reader/compiler/grammar/"
# Only the dependency changes between damage and repair. Its first
# rejection uses the parent alias and the next two use the local child.
sed '
    s/Expectation, Parsing, reject_token/Expectation, Parsing as Cap, reject_token/
    /^export proc fail_at(/,/^}/s/Parsing::/Cap::/
    /^export proc reject(/i\
cap Grammar extends Cap {}
    /^export proc reject(/,/^}/s/Parsing::/Grammar::/
' compiler/TokenReader.cod > "$work/repaired-reader/compiler/TokenReader.cod"
sed 's/@reject/@active/g' "$work/repaired-reader/compiler/TokenReader.cod" > "$work/damaged-reader/compiler/TokenReader.cod"
sed '/^proc analyze(/,/^}/ {
    s/run:ParseRun <- fresh_run(64)/run:ParseRun <- ;/
}
/^proc report_findings(/,/^}/ {
    s/val rendered <- render_finding(messages, finding)/val rendered <- ;/
}' compiler/Project.cod > "$work/original-reader/compiler/DamagedProject.cod"
cp workloads/projects/reader/TakeNode.cod "$work/original-reader/"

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

# A list gap alone blocks the dependency. The second edit also damages
# the following routine, so losing its diagnostic cannot go unnoticed.
cat > "$work/parameters/Inputs.cod" <<'END'
export func first # 名
    -> T { return 1 }
proc later() -> T { val x <- 2; return 42 }
END
sed 's/first #/first() #/' "$work/parameters/Inputs.cod" > "$work/parameters-fixed/Inputs.cod"
sed 's/x <- 2;/x <- ;/' "$work/parameters/Inputs.cod" > "$work/parameters/Both.cod"
for project in parameters parameters-fixed; do
    echo 'using "./Inputs.cod" first' > "$work/$project/Use.cod"
done

printf 'adjust(5, -> # 界\r\n, 3)\nproc later() -> T { val x <- ; return 42 }\n' > "$work/types/RequestGap.cod"
sed 's/-> T where/where/' workloads/projects/types/Misplaced.cod > "$work/types/Implicit.cod"
cat > "$work/types/Upload.cod" <<'END'
proc send_job(id:u64) throws UploadInterrupted {
    try { upload_parts(); }
    catch (e:UploadInterrupted) {
        ref plan:RetryPlan in e = make RetryPlan in e {
            job_id <- id;
            upload_id <- e.upload_id;
            receipts = e.receipts;
        };
        e.plan = plan;
        throw;
    }
}
func pick(u64:UInt64) { val n <- 10u64; }
END
cat > "$work/types/Audit.cod" <<'END'
proc send_failure(id:u64, exception failure:UploadInterrupted) throws UploadInterrupted {
    audit_id(id);
    throw failure;
}

proc fail_job() throws UploadInterrupted {
    try { upload_parts(); }
    catch (e:UploadInterrupted) {
        send_failure(e.upload_id, e);
    }
}
END
cat > "$work/types/Take.cod" <<'END'
func take_tip(exception x:Exception) -> exception :Exception {
    return x
}
END
cat > "$work/types/Diagnostic.cod" <<'END'
data SaveException <: Exception { job_id:u64 }

func diagnostic(id:u64, budget:u64) -> exception :SaveException {
    return make exception SaveException in region (budget -> capacity) {
        job_id <- id;
    };
}
END
cat > "$work/types/Translate.cod" <<'END'
data WriteException <: Exception { job_id:u64 }
data SaveException <: Exception { job_id:u64 }

func translate(exception original:WriteException) -> exception :SaveException {
    return make exception SaveException from original {
        job_id <- original.job_id;
    };
}

func report(audit:Audit) -> Status {
    return record(make exception SaveException(f()) from g(), audit)
}

func translate_for_job(exception original:WriteException) -> exception :SaveException {
    ref detail:const WriteException in original = original;
    exception wrapped:SaveException <- make exception SaveException from original {
        job_id <- original.job_id;
    };
    report(detail.job_id);
    return wrapped;
}
END
cat > "$work/types/Failure.cod" <<'END'
data SaveError <: Error { job_id:u64 }

func diagnostic(id:u64) -> exception :SaveError {
    return make exception SaveError { job_id <- id; };
}

proc inspect(ref x:const SaveError in O) ∀[const owner O] { report(x.job_id); }

proc submit(id:u64) {
    exception d:SaveError <- diagnostic(id);
    inspect(d);
    throw d;
}

proc retry(seed:UInt64) {
    val id <- seed
    exception d:SaveError <- diagnostic(id);
    inspect(d);
    throw d;
}

func failed_batch(id:UInt64) -> exception :BatchError[Batch[UInt64]] {
    own exception saved:BatchError[Batch[UInt64]] <- make exception BatchError[Batch[UInt64]] { job_id <- id; };
    return saved;
}
END
# ExceptionControl, visiting and removing members of a deferred failure batch.
cat > "$work/types/Drain.cod" <<'END'
proc consume() -> void {
batch.exceptions.visit() (index, v) => {{
    report(index, v);
}};

exception selected:Error <- batch.exceptions.take_at(i);
retry(selected);

for exception e:Error <- batch.exceptions.drain() {
    report_or_retry(e);
}
}
END
cat > "$work/types/DrainGaps.cod" <<'END'
proc consume() -> void {
    for exception e: <- {{ report_or_retry(e) }}
    val later <- ;
}
END
cat > "$work/types/RelayBatch.cod" <<'END'
proc relay() -> void {
    inspect(failure:BatchError[Batch[UInt64]] -> problem, audit)
    consume(failure:BatchError[Batch[UInt64]][slot])
    log(failure:BatchError[ptr Batch].tip)
}
END
cat > "$work/types/Catch.cod" <<'END'
proc recover_batch(id:UInt64) {
    try { submit(id) }
    catch (exception:const BatchError[Batch[UInt64]]) { report(exception) }
}
END
printf '%s\n%s\r\n%s\n%s\n%s\n%s\n' 'proc release() {' '    defer open(res_var)( # ) 界' \
    '        ;' '    defer f(g(;' '}' 'val later <- ;' > "$work/types/EmptyCalls.cod"
cat > "$work/types/DeferredCalls.cod" <<'END'
proc release() {
    defer open(res_var) # 界
        ();
    defer factory(a())(b());
    defer device.close();
    defer visit(e);
}
END
cat > "$work/types/DeferredVisit.cod" <<'END'
proc drain() {
# Helpers handle their checked failures; error_one/error_two are unchecked Error values.
defer catch (e:const Exception) { report(e); }  # H
      finally { close_log(); }
defer { throw error_one; }                    # D1
defer { throw error_two; }                    # D2
# Registration: H, D1, D2.
# Drain: D2 appends error_two; D1 appends error_one;
# H handles error_two, then error_one; close_log runs once.
}
END
printf '%s\r\n' \
    'proc discard(flag:bool) -> void {' \
    '    act(); { if (flag) { true } else { 17:UInt64 } }:void' \
    '    act() { if (flag) { true } else { 17:UInt64 } }:void' \
    '    act(); {{ if (flag) { true } else { 17:UInt64 } }}:void' \
    '    act(); { work() } # 界' \
    '    :void' \
    '    { x <- y }:void' \
    '    { x <- y } := fetch();' \
    '    {{ x <- y }} := fetch();' \
    '    { return; }; done()' \
    '}' > "$work/types/Standalone.cod"
cat > "$work/types/NormalTails.cod" <<'END'
func select(flag:bool) -> void {
    case flag of {
        true -> { if (flag) { fallthrough } else { true } };
        _ -> { try { x } catch (e:const E) { 17:UInt64 } finally { close() } }
    }
}
proc visit() -> void {
    consume() { try { ready } catch (e) { missing } }
}
END
cat > "$work/types/DeferredGroup.cod" <<'END'
proc attempt() {
    defer { body(); } catch (e:const E) { recover(e); } finally { cleanup(); }
}
END
cat > "$work/types/AttemptHandlers.cod" <<'END'
proc retry() {
try {
  operation()
} catch (error : const OutOfMemoryError) {
  recover(error)
} catch (error) {
  report_or_rethrow(error)
} finally {
  finish_attempt()
}
}
END
cat > "$work/types/Attempt.cod" <<'END'
proc attempt() {
    try { operation() }
    catch (exception) { report_or_rethrow(exception) }
}
END
cat > "$work/types/MissingHandler.cod" <<'END'
proc retry() -> void {
    try { operation() }
}
val later <- ;
END
cat > "$work/types/CatchGap.cod" <<'END'
proc recover_batch(id:UInt64) {
    try { submit(id) }
    catch (exception: # 界
        ) { report(exception) }
    val later <- ;
}
END
cat > "$work/types/Wrapper.cod" <<'END'
using "std:exceptions" NullPointerException;

proc relay(exception e:NullPointerException) -> void throws NullPointerException {
    rethrow from e;
}
proc retry_layer(exception e:NullPointerException) -> void throws NullPointerException {
    try { relay(e); }
    catch (caught:const NullPointerException) { rethrow from caught; }
}
END
sed 's/rethrow from caught;/rethrow;/' "$work/types/Wrapper.cod" > "$work/types/Incoming.cod"
sed 's/rethrow from caught;/rethrow DomainError() from echo(caught);/' "$work/types/Wrapper.cod" > "$work/types/Domain.cod"
cat > "$work/types/Actions.cod" <<'END'
default export proc log() -> void {}
END
cat > "$work/types/SelectPlace.cod" <<'END'
val current <- 0:UInt64
using "./Actions.cod"
var cuts -> current
using "./Actions.cod" log as var
var other -> current
var()
END
cat > "$work/types/ThrowReceiver.cod" <<'END'
using "./Actions.cod" log as abort
make exception SaveError from make exception WriteException(id) { job_id <- id; }.report();

using "./Actions.cod"
throw make exception SaveError from make exception WriteException { job_id <- id; }.wrap() { job_id <- id; };
END
cat > "$work/types/Propagate.cod" <<'END'
proc fail_job(exception original:WriteException) throws SaveException {
    throw make exception SaveException from original { job_id <- original.job_id; };
}
proc retry(exception original:WriteException) throws SaveException {
    throw make exception SaveException(original.job_id) from original;
}
END
cat > "$work/types/Save.cod" <<'END'
proc wrap(exception prev:SaveException) throws SaveException {
    throw SaveException from prev { code <- 7:UInt64; };
}
proc retry() -> void {
    throw RetryError from take_failure() {
        plan = make RetryPlan { ticket <- issue_ticket(); };
    };
}
END
cat > "$work/types/Cost.cod" <<'END'
proc quota(requested:UInt64) {
    throw QuotaError(requested -> capacity) in region (50000000:UInt64 -> capacity);
}
data SaveError <: Error { job_id:u64 }
proc fail_job(id:u64, diagnostic_bytes:u64) {
    throw SaveError in region (diagnostic_bytes -> capacity) { job_id <- id; };
}
END

cat > "$work/types/Tip.cod" <<'END'
using "std:exceptions" NullPointerException;
proc relay() -> void {
    try { run(); }
    catch (e:const NullPointerException) {
        report(e.tip);
        throw e;
    }
}
END
cat > "$work/types/Retry.cod" <<'END'
proc send_job(id:UInt64) -> void throws UploadInterrupted {
    try { upload_parts(id) }
    catch (e:UploadInterrupted) {
        case e.status of {
            Pending -> { record_attempt(id) }
            () -> throw;
        }
        case retry(id) of {
            true -> { enqueue(id) }
            () -> { throw; }
        }
    }
}
END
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
func update(ref active:bool in O, on:bool) -> UInt64 ∀[const owner O] {
    return case active <- on of { true -> 1; false -> 0 }
}
func decide(flag:bool, paid:bool, stock:bool, locked:bool) -> UInt64 {
    return case case flag of { true -> paid; _ -> false } and
        (case case flag of { true -> stock; _ -> true } and not locked of { true -> true; _ -> false })
    of { true -> 1; _ -> 0 }
}
proc later() -> T { val x <- 1; return 42 }
proc add_sheet() -> void {
    case tally.lookup(sheet) of {
        _ -> { audit_lookup(sheet); fallthrough }
        null -> { tally.put(sheet, 1) }
        ref count -> { count <-:+ 1 }
    }
}
func level(x:UInt8) -> UInt8 { return case x of { val n:UInt8 -> n; _ -> 0 } }
END
sed -n '/^func merge_custom_messages(/,/^}/p' bundled/pcl/WorkingDiagnostics.cod >> "$work/types/WholeArms.cod"
cat >> "$work/types/WholeArms.cod" <<'END'
proc inspect() -> void {
    case result of {
        Decoded { val value <-, val end <- past, } | following(value) && ready -> { accept(end) };
        _ -> {}
    }
    val level <- case code of { val n:UInt8 | -> n; _ -> 0 }
    val later <- 1;
}
END
sed '/case diagnostic.custom of/ { s/case diagnostic.custom of/case of/; s/null -> false/-> false/; s/_ -> true }/_ -> }/; }
     s/&& ok -> a;/\&\& -> ;/; s/| test -> !b/| -> !/; s/<- on of/<- of/; s/case case flag of/case case of/; s/<- 1;/<- ;/; s/val n:UInt8 ->/val n: ->/;
     s/ ready -> { accept(end) }//; s/| -> n;/|;/
     s/ref messages:const CustomMessage in P ->/ref messages:const CustomMessage in ->/' "$work/types/WholeArms.cod" > "$work/types/Arms.cod"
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
    view c := x()' workloads/projects/types/Apply.cod > "$work/types/DamagedApply.cod"
# At top level the brace cannot close a block. It stops collection at
# the same byte as the two locally recovered delimiter omissions.
printf 'g([x,}\n' > "$work/types/Tied.cod"
cat > "$work/types/Brackets.cod" <<'END'
using "cod/operators" (+)
proc first() -> T { return source[at + ,g(i),token.first + ] }
proc feed() -> void { for (word in String[]) {} }
proc words() -> void { for (name in ["Jo", "Lin"]) {} }
func pick() -> T { return m[[r, c,],] }
func gaps() -> T { return m[[,],i,,j,] }
func cut() -> T { return m[[,],i,,j, }
func outer() -> T { return [[x]}
func both() -> T { return m[[x}
func index() -> T { return m[g(x,]}
func tied() -> T { return g([x,}
func nested() -> T { return m[f(g(x]}
proc names() -> void { for (name in ["Jo", "Lin") {} }
func input() -> T { return f(m[x,) }
func add() -> T { return f(x + [y) }
func matrix() -> T { return f(m[[x)}
func stopped() -> T { g(x,; return m[x; }
proc arms() -> void { case m of { A -> g(x; B -> m[x; _ -> { h() } } }
func missing_right() -> T { return m[k,g(x + ] }
func missing_prefix() -> T { return g(y,m[- ) }
proc tests() -> void { if (! ) return; else {} while (x + ) {} for (n in - ) {} }
proc later() -> T { val x <- ; return 42 }
END
cat > "$work/types/Braces.cod" <<'END'
proc open() -> T { val v <- }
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
mkdir -p "$work/rates/arguments"
cat > "$work/rates/arguments/__main__.cod" <<'END'
using "os" { argv as words, exit as finish }
using "cod/operators" (==)
proc inspect(text:const String in T) -> Int32 ∀[const owner T] { return 0 }
if (words.size == 2) {
    inspect(words[1])
    inspect(words[2])
} else { inspect(words[1]) }
finish(inspect(words[0]))
END
mkdir -p "$work/rates/renamed"
sed 's/{ rate }/{ rate as amount }/;s/rate()/amount()/' "$work/rates/__main__.cod" > "$work/rates/renamed/__main__.cod"
echo 'export func rate() -> UInt64 { return 42 }' > "$work/rates/billing/__modu__.cod"
cat > "$work/revised/billing/__modu__.cod" <<'END'
func earlier(n:UInt32) -> UInt32 { return n }
export func rate() -> UInt64 { return 43 }
END
echo 'export func charge() -> UInt64 { return 13 }' > "$work/rates/billing/__main__.cod"
cat > "$work/rates/billing/Client.cod" <<'COD'
using "./../billing/__main__.cod" charge
export from "billing/__main__.cod" charge
proc later() -> UInt64 { val x <- ; return 42 }
COD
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
proc left(x:UInt64) -> void {}
proc next(x:UInt64) -> void {}
proc export() -> void {}
left(3)
val n <- 4
next(n);
export()
behave Log::@abort()
using "ordering" Comparable as Cap
val order <- Cap::cmp("a":Rune, "b":Rune)
COD
echo 'symbol from "std:io" @prnt' > "$work/rates/Typo.cod"
echo 'using "std:io" var @print' > "$work/rates/Variable.cod"
cat > "$work/rates/Incomplete.cod" <<'COD'
cap Log { export here @stop() -> ⊥ }
behave Log::@stop()
behave Log::@discard(;
COD
sed 's/@discard(;/@discard(]/' "$work/rates/Incomplete.cod" > "$work/rates/Mismatched.cod"

# Clients of the distribution do not also offer the small local pcl,
# bytes and string sources that the isolated declaration reads use.
mkdir -p "$work/clients"
cp "$work/types/"*.cod "$work/clients/"
# The rejected group still identifies the enum named in this default.
sed -e 's/default { Ordering {\.\.}/default { Ordering { LT, Bad }/' -e 's/Comparable, cmp };/Comparable, cmp, Absent };/' \
    bundled/ordering/Vocabulary.cod > "$work/clients/EnumDefault.cod"
echo 'val later <- ;' >> "$work/clients/EnumDefault.cod"
# Keep the real exported operation and damage only the import group.
sed -e 's|\./Vocabulary.cod|ordering/Vocabulary.cod|g' -e '/^import /s/Comparable;/{ Comparable, Absent };/' \
    bundled/ordering/RuneOrder.cod > "$work/clients/Withheld.cod"
echo 'val later <- ;' >> "$work/clients/Withheld.cod"
