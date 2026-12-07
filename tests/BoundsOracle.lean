import BoundsFixture

-- Recover the predicate/limit from the actual source type through elaboration.
private def subtypeAccepts {p : Nat → Prop} (_ : Subtype p → Unit) (n : Nat)
    [Decidable (p n)] : Bool := decide (p n)

private def finAccepts {limit : Nat} (_ : Fin limit → Unit) (n : Nat) : Bool :=
  decide (n < limit)

private def values : List Nat :=
  List.range 301 ++
  [65534, 65535, 65536, 65537,
   4294967294, 4294967295, 4294967296, 4294967297,
   9999999999, 10000000000, 10000000001,
   18446744073709551614, 18446744073709551615, 18446744073709551616,
   18446744073709551617, 184467440737095516160000000000000000001]

private def emit (h : IO.FS.Handle) (name : String) (n : Nat) (accepted : Bool)
    (targetType : String) : IO Unit :=
  h.putStrLn (String.intercalate "\t" [name, toString n, toString accepted, targetType])

def main (args : List String) : IO Unit := do
  let [output] := args | throw (IO.userError "usage: BoundsOracle.lean OUTPUT.tsv")
  let h ← IO.FS.Handle.mk (System.FilePath.mk output) .write
  for n in values do
    emit h "BoundsFixture.Month" n (subtypeAccepts (fun (_ : BoundsFixture.Month) => ()) n) "Byte"
    emit h "BoundsFixture.Percentage" n (subtypeAccepts (fun (_ : BoundsFixture.Percentage) => ()) n) "Byte"
    emit h "BoundsFixture.Port" n (subtypeAccepts (fun (_ : BoundsFixture.Port) => ()) n) "UInt16"
    emit h "BoundsFixture.Population" n (subtypeAccepts (fun (_ : BoundsFixture.Population) => ()) n) "UInt64"
    emit h "BoundsFixture.ByteIndex" n (finAccepts (fun (_ : BoundsFixture.ByteIndex) => ()) n) "Byte"
    emit h "BoundsFixture.WordIndex" n (finAccepts (fun (_ : BoundsFixture.WordIndex) => ()) n) "UInt32"
    emit h "BoundsFixture.MaxWord" n (subtypeAccepts (fun (_ : BoundsFixture.MaxWord) => ()) n) "UInt32"
    emit h "BoundsFixture.MaxLong" n (subtypeAccepts (fun (_ : BoundsFixture.MaxLong) => ()) n) "UInt64"
    emit h "BoundsFixture.Huge" n (subtypeAccepts (fun (_ : BoundsFixture.Huge) => ()) n) "BigInteger"
    emit h "BoundsFixture.AfterSeven" n (subtypeAccepts (fun (_ : BoundsFixture.AfterSeven) => ()) n) "BigInteger"
    emit h "BoundsFixture.Unbounded" n true "BigInteger"
