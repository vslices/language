import IntegratedFixture

open IntegratedFixture

private def percentages : List Percentage :=
  (List.range 101).filterMap (fun n => if h : n ≤ 100 then some ⟨n,h⟩ else none)

private def months : List Month :=
  (List.range 13).filterMap (fun n => if h : 1 ≤ n ∧ n ≤ 12 then some ⟨n,h⟩ else none)

private def indices : List ByteIndex :=
  (List.range 256).filterMap (fun n => if h : n < 256 then some ⟨n,h⟩ else none)

private def emit (h : IO.FS.Handle) (name : String) (args : List Nat) (value : Nat)
    (representation : String) : IO Unit :=
  h.putStrLn (String.intercalate "\t" (["IntegratedFixture." ++ name, representation, toString value] ++ args.map toString))

def main (args : List String) : IO Unit := do
  let [output] := args | throw (IO.userError "usage: IntegratedOracle.lean OUTPUT.tsv")
  let h ← IO.FS.Handle.mk (System.FilePath.mk output) .write
  emit h "full" [] full.val "Byte"
  for p in percentages do
    emit h "remaining" [p.val] (remaining p).val "Byte"
    emit h "percentValue" [p.val] (percentValue p) "BigInteger"
    emit h "identityPercent" [p.val] (identityPercent p).val "Byte"
    emit h "wideIntermediate" [p.val] (wideIntermediate p).val "Byte"
    emit h "compose" [p.val] (compose p).val "Byte"
    emit h "throughLet" [p.val] (throughLet p) "BigInteger"
    for q in percentages do
      emit h "difference" [p.val,q.val] (difference p q).val "Byte"
    for n in [0, 1, 100, 101, 255, 65536, 18446744073709551616, 184467440737095516160000000000000000001] do
      emit h "mixed" [p.val,n] (mixed p n).val "Byte"
  for m in months do
    emit h "monthOffset" [m.val] (monthOffset m) "BigInteger"
    emit h "nextMonth" [m.val] (nextMonth m).val "Byte"
    emit h "monthAsPercent" [m.val] (monthAsPercent m).val "Byte"
  for i in indices do
    emit h "nextIndex" [i.val] (nextIndex i).val "Byte"
    emit h "indexValue" [i.val] (indexValue i) "BigInteger"
