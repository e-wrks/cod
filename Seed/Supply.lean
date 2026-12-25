import Seed.Code

namespace Seed

/-- Collect each use once. A new incoming writer on any sibling reaches
    exactly those callers that did not supply that identity at that use. -/
def checkSupply (definitions : List Definition) (entry : List Demand) : Except String Unit := do
  let mut callers : Std.HashMap Nat (List (Link × List Link)) := {}
  let mut pending := []
  for fn in definitions do
    let caller := fn.signature.link
    for use in fn.demands do
      match use with
      | .read _ writer => pending := (caller, writer) :: pending
      | .call _ family supplied =>
        for target in family do
          let edges := callers.getD target.index []
          callers := callers.insert target.index ((caller, supplied) :: edges)
  let mut needs : Std.HashMap Nat (List Writer) := {}
  while let (target, writer) :: rest := pending do
    pending := rest
    let known := needs.getD target.index []
    if known.any (·.link == writer.link) then continue
    needs := needs.insert target.index (writer :: known)
    for (caller, supplied) in callers.getD target.index [] do
      unless supplied.contains writer.link do pending := (caller, writer) :: pending

  for use in entry.reverse do
    match use with
    | .read site writer => throw (site.error s!"no active binding for {writer.name}")
    | .call site family supplied =>
      for target in family do
        for writer in needs.getD target.index [] do
          unless supplied.contains writer.link do
            throw (site.error s!"call needs an active binding for {writer.name}")

end Seed
