import Fixtures

private def values : List Nat :=
  [0, 1, 2, 12, 255, 256, 65535, 65536, 2147483647, 2147483648,
   4294967295, 4294967296, 9223372036854775807, 9223372036854775808,
   18446744073709551615, 18446744073709551616,
   184467440737095516160000000000000000001]

private def emit (h : IO.FS.Handle) (name : String) (args : List Nat) (result : Nat) : IO Unit :=
  h.putStrLn (String.intercalate "\t" ([name] ++ args.map toString ++ [toString result]))

def main (args : List String) : IO Unit := do
  let [output] := args | throw (IO.userError "usage: Oracle.lean OUTPUT.tsv")
  let h ← IO.FS.Handle.mk (System.FilePath.mk output) .write
  emit h "Fixture.constant" [] Fixture.constant
  emit h "Fixture.huge" [] Fixture.huge
  for a in values do
    emit h "Fixture.identity" [a] (Fixture.identity a)
    emit h "Fixture.successor" [a] (Fixture.successor a)
    for b in values do
      emit h "Fixture.add" [a,b] (Fixture.add a b)
      emit h "Fixture.sub" [a,b] (Fixture.sub a b)
      emit h "Fixture.mul" [a,b] (Fixture.mul a b)
      emit h "Fixture.div" [a,b] (Fixture.div a b)
      emit h "Fixture.mod" [a,b] (Fixture.mod a b)
      emit h "Fixture.explicitAdd" [a,b] (Fixture.explicitAdd a b)
      emit h "Fixture.composed" [a,b] (Fixture.composed a b)
      emit h "Fixture.letExample" [a,b] (Fixture.letExample a b)
