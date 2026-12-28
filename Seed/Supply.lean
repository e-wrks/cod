import Seed.Code

namespace Seed

private structure BodyKey where
  callable : Nat
  body : Option Nat := none
  deriving BEq, Hashable

private structure Caller where
  site : BodyKey
  supplied : List Link
  callbacks : List (Nat × HereSource)

private inductive Need where
  | read
  | invoke (formal : Nat)
  deriving BEq

/-- Each missing symbol can reach a call directly or through invocation of
    an incoming here argument. Only the selected head binds actual callbacks.
    Direct requirements still reach callers of every visible sibling. -/
def checkSupply (definitions : List Definition) (output : SymbolRef)
    (variables procedures : List SymbolRef) (slots : List SymbolSlot)
    (selected : List ProcedureSymbol) (entry : List Demand) :
    Except String (ActionEntries × List (Link × HandlerPlan) × List Link) := do
  let rows := variables ++ procedures
  let symbols := output :: rows
  let mut captures := []
  let mut entryProducts := []
  let mut presentations := []
  let mut presented := []
  let mut callers : Std.HashMap Nat (List Caller) := {}
  let mut pending : List (BodyKey × Link × Need) := []
  for fn in definitions do
    let owner := fn.signature.link.index
    let bodies := fn.observers.toList.zipIdx.map fun (body, i) => (some i, body.demands)
    for (index, uses) in (none, fn.demands) :: bodies do
      let site : BodyKey := ⟨owner, index⟩
      for use in uses do
        match use with
        | .capture source symbol method => captures := (source, symbol, method) :: captures
        | .receiver site call => presented := (site, call) :: presented
        | .actionEntry product => entryProducts := product :: entryProducts
        | .present source cap target kind =>
          presentations := (source, cap, target, kind) :: presentations
        | .read _ sym => pending := (site, sym.link, .read) :: pending
        | .invoke _ i supplied =>
          for sym in symbols do
            unless supplied.contains sym.link do
              pending := (site, sym.link, .invoke i) :: pending
        | .call _ family supplied callbacks =>
          for target in family do
            let callbackSites := match callbacks with
              | some (head, args) => if head == target then args else []
              | none => []
            let edges := callers.getD target.index []
            callers := callers.insert target.index (⟨site, supplied, callbackSites⟩ :: edges)

  -- A body has one supplying call. Join its needs with unsupplied
  -- invocations in either discovery order, including recursive forwarding.
  let mut known : Std.HashMap (BodyKey × Nat) (List Need) := {}
  let mut invoked : Std.HashMap (BodyKey × Nat) BodyKey := {}
  while let (site, symbol, need) :: rest := pending do
    pending := rest
    let key := (site, symbol.index)
    let seen := known.getD key []
    if seen.contains need then continue
    known := known.insert key (need :: seen)
    if site.body.isSome then
      if let some parent := invoked[key]? then pending := (parent, symbol, need) :: pending
      continue
    for edge in callers.getD site.callable [] do
      if edge.supplied.contains symbol then continue
      match need with
      | .read => pending := (edge.site, symbol, .read) :: pending
      | .invoke i =>
        match edge.callbacks.lookup i with
        | none => pure ()
        | some (.forwarded j) => pending := (edge.site, symbol, .invoke j) :: pending
        | some (.body index) =>
          let body := (BodyKey.mk edge.site.callable (some index), symbol.index)
          if invoked.contains body then continue
          invoked := invoked.insert body edge.site
          for item in known.getD body [] do pending := (edge.site, symbol, item) :: pending

  -- Presentation is checked even if the action is never invoked. Installed
  -- symbols at the construction site cannot discharge a receiver requirement.
  let admit := fun (source : Token) (cap : Capability) (target : Link) => do
    for sym in symbols do
      if (known.getD (⟨target.index, none⟩, sym.link.index) []).contains .read &&
          !cap.ceiling.any (·.link == sym.link) then
        throw (source.error s!"action cap does not cover {sym.name}")
  -- Check even unused declarations against the body's transitive requirements.
  for fn in definitions do
    if let some (.qualified (site, cap)) := fn.signature.rule then admit site cap fn.signature.link
  let mut actions : List (Link × ActionEntry) := []
  for use in entry do
    if let .present source cap target kind := use then
      presentations := (source, cap, target, kind) :: presentations
  for (source, cap, target, kind) in presentations.reverse do
    admit source cap target
    let product := match kind with
      | .product link .. => some link
      | _ => none
    unless actions.any (fun (id, a) => id == target && a.product == product) do
      -- Check every presentation above, even when its delivery code is shared.
      -- Scalars share a carrier. Products require their own nominal result.
      let some body := definitions.find? (·.signature.link == target)
        | throw (source.error "missing action method")
      let some (.bits result) := body.signature.single | throw (source.error "expected an action with a bits result")
      -- Only the optional scalar input is passed by value. A configured
      -- receiver is a separate loan and a named rule has no such loan.
      let entry := { product, receiver := body.signature.rule.isNone,
                     input := body.signature.params.any (· matches .bits _), result : ActionEntry }
      actions := (target, entry) :: actions

  let required := fun (family : List Link) (sym : SymbolRef) =>
    family.any fun head => (known.getD (⟨head.index, none⟩, sym.link.index) []).contains .read
  -- Start each family against the same fresh defaults. The host is
  -- available. Another eligible procedure cannot bootstrap this one.
  let mut plans : List (Link × HandlerPlan) := []
  for symbol in selected do
    let some method := symbol.method | continue
    if (plans.lookup symbol.link).isSome || rows.any (required symbol.incoming) then continue
    plans := (symbol.link, ⟨method.link, []⟩) :: plans
  let startup := plans.map Prod.fst
  let initial := output.link :: startup
  for use in entry.reverse do
    match use with
    | .capture source symbol method => captures := (source, symbol, method) :: captures
    | .actionEntry product => entryProducts := product :: entryProducts
    | .receiver site call => presented := (site, call) :: presented
    | .present .. => pure ()
    | .read site sym =>
      unless initial.contains sym.link do throw (site.error s!"no active binding for {sym.name}")
    | .invoke site .. => throw (site.error "entry has no incoming here argument")
    | .call site family supplied _ =>
      for target in family do
        for sym in symbols do
          unless initial.contains sym.link || supplied.contains sym.link do
            if (known.getD (⟨target.index, none⟩, sym.link.index) []).contains .read then
              throw (site.error s!"call needs an active binding for {sym.name}")
  -- Read the family's own requirements before subtracting anything
  -- supplied by its installer. The ordinary call edge checked the latter.
  for (site, symbol, method) in captures do
    if let some prior := plans.lookup symbol then
      unless prior.method == method.link do throw (site.error "expected one handler implementation")
      continue
    let mut saved := []
    -- The host output operation cannot be rebound in the seed. Its
    -- demand reaches the installer, but there is no mutable row to copy.
    for sym in rows do
      unless required method.family sym do continue
      let contract : Option SymbolValue := (slots.find? (·.link == sym.link)).map (·.contract)
      let kind ← match contract with
        | some (.scalar k) => pure (CapturedSlot.scalar k)
        | some (.reference k _) => pure (.reference k)
        | some (.bits shape _) => pure (.bits shape)
        | some .exit => pure .exit
        | none =>
          unless procedures.any (·.link == sym.link) do
            throw (site.error s!"unsupported handler capture of {sym.name}")
          pure .handler
        | _ => throw (site.error s!"unsupported handler capture of {sym.name}")
      saved := (sym.link, kind) :: saved
    plans := (symbol, ⟨method.link, saved⟩) :: plans
  -- A method needs one place to read the stored target tag *before*
  -- selecting its typed case. Only then can the layout of a saved
  -- argument depend on the monomorphic target's signature.
  let mut receivers : List ReceiverCall := []
  for (site, call) in presented.reverse do
    let cases := receivers.filter (·.method == call.method)
    if cases.any (·.targetOffset != call.targetOffset) then
      throw (site.error "inconsistent target position in receiver")
    if let some prior := cases.find? (·.target == call.target) then
      -- Each invocation already requires its own concrete source cap.
      unless prior.source.input == call.source.input && prior.source.result == call.source.result &&
          prior.result == call.result do
        throw (site.error "incompatible receiver specialization")
      continue
    for kind in [call.source.result, call.result] do
      if let .product link .. := kind then entryProducts := link :: entryProducts
    receivers := call :: receivers
  return (⟨actions, entryProducts.eraseDups, receivers⟩, plans, startup)

end Seed
