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
def checkSupply (definitions : List Definition) (writers : List Writer)
    (entry : List Demand) : Except String Unit := do
  let mut callers : Std.HashMap Nat (List Caller) := {}
  let mut pending : List (BodyKey × Link × Need) := []
  for fn in definitions do
    let owner := fn.signature.link.index
    let bodies := fn.observers.toList.zipIdx.map fun (body, i) => (some i, body.demands)
    for (index, uses) in (none, fn.demands) :: bodies do
      let site : BodyKey := ⟨owner, index⟩
      for use in uses do
        match use with
        | .read _ writer => pending := (site, writer.link, .read) :: pending
        | .invoke _ i supplied =>
          for writer in writers do
            unless supplied.contains writer.link do
              pending := (site, writer.link, .invoke i) :: pending
        | .call _ family supplied callbacks =>
          for target in family do
            let mappings := match callbacks with
              | some (head, args) => if head == target then args else []
              | none => []
            let edges := callers.getD target.index []
            callers := callers.insert target.index (⟨site, supplied, mappings⟩ :: edges)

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

  for use in entry.reverse do
    match use with
    | .read site writer => throw (site.error s!"no active binding for {writer.name}")
    | .invoke site .. => throw (site.error "entry has no incoming here argument")
    | .call site family supplied _ =>
      for target in family do
        for writer in writers do
          unless supplied.contains writer.link do
            if (known.getD (⟨target.index, none⟩, writer.link.index) []).contains .read then
              throw (site.error s!"call needs an active binding for {writer.name}")

end Seed
