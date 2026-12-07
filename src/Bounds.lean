import Lean

open Lean

namespace Vslices.BoundsExperiment

-- This is an exact interval recognizer for a small semantic fragment,
-- not a general theorem prover or a VSIR-specific domain language.
private structure Interval where
  lower : Nat := 0
  upper : Option Nat := none
  deriving Inhabited

private def natType := mkConst ``Nat

private def parseName (s : String) : Except String Name := do
  let parts := s.splitOn "."
  if parts.isEmpty || !parts.all (fun p =>
      !p.isEmpty && p.toList.all (fun c =>
        (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') ||
        (c >= '0' && c <= '9') || c == '_')) then
    throw ("unsupported name: " ++ s)
  return parts.foldl Name.str Name.anonymous

private def csName (n : Name) : String :=
  "B_" ++ String.intercalate "_" (n.toString.toList.map (fun c => toString c.toNat))

private def literal (n : Nat) : String :=
  "BigInteger.Parse(\"" ++ toString n ++ "\", CultureInfo.InvariantCulture)"

private partial def natLiteral? (e : Expr) : Option Nat :=
  match e with
  | .mdata _ inner => natLiteral? inner
  | .lit (.natVal n) => some n
  | _ =>
    if e == mkConst ``Nat.zero then some 0
    else
      let args := e.getAppArgs
      if args.size == 3 then
        match args[1]! with
        | .lit (.natVal n) => if e == mkNatLit n then some n else none
        | _ => none
      else none

private def check (r : Interval) : Except String Interval := do
  if let some upper := r.upper then
    if upper < r.lower then throw "empty semantic interval"
  return r

private def intersect (a b : Interval) : Except String Interval :=
  check {
    lower := max a.lower b.lower
    upper := match a.upper, b.upper with
      | some x, some y => some (min x y)
      | some x, none => some x
      | none, some y => some y
      | none, none => none
  }

private def strictUpper (n : Nat) : Except String Interval :=
  if n == 0 then .error "empty semantic interval" else .ok { upper := some (n - 1) }

private partial def predicateInterval (e : Expr) : Except String Interval := do
  if let .mdata _ inner := e then return ← predicateInterval inner
  if e == mkConst ``True then return {}
  let .const name _ := e.getAppFn
    | throw ("unsupported predicate: " ++ reprStr e)
  let args := e.getAppArgs
  if name == ``And && args.size == 2 then
    return ← intersect (← predicateInterval args[0]!) (← predicateInterval args[1]!)
  let strict := name == ``LT.lt
  if (!strict && name != ``LE.le) || args.size != 4 then
    throw ("unsupported predicate: " ++ toString name)
  let instanceExpr := if strict then Lean.Nat.mkInstLT else Lean.Nat.mkInstLE
  if args[0]! != natType || args[1]! != instanceExpr then
    throw "unsupported ordering instance"
  let left := args[2]!
  let right := args[3]!
  if left == mkBVar 0 then
    let some n := natLiteral? right | throw "unsupported upper bound"
    if strict then return ← strictUpper n
    return { upper := some n }
  if right == mkBVar 0 then
    let some n := natLiteral? left | throw "unsupported lower bound"
    return { lower := if strict then n + 1 else n }
  throw "unsupported predicate: expected a comparison with the subtype value"

private partial def intervalOf (e : Expr) : Except String Interval := do
  if let .mdata _ inner := e then return ← intervalOf inner
  if e == natType then return {}
  let .const name _ := e.getAppFn
    | throw "unsupported type expression"
  let args := e.getAppArgs
  if name == ``Fin && args.size == 1 then
    let some limit := natLiteral? args[0]! | throw "unsupported Fin bound"
    return ← strictUpper limit
  if name == ``Subtype && args.size == 2 && args[0]! == natType then
    let .lam _ ty body _ := args[1]! | throw "unsupported subtype predicate form"
    if ty != natType then throw "unsupported subtype carrier"
    return ← check (← predicateInterval body)
  throw ("unsupported type: " ++ toString name)

private def inspect (env : Environment) (name : Name) : Except String Interval := do
  let some info := env.find? name | throw ("unknown declaration: " ++ toString name)
  let .defnInfo defn := info | throw "unsupported declaration kind"
  if defn.safety != .safe || !defn.levelParams.isEmpty ||
      defn.type != mkSort (.succ .zero) then
    throw "unsupported declaration: expected a monomorphic type definition"
  match intervalOf defn.value with
  | .ok r => return r
  | .error err => throw (toString name ++ ": " ++ err)

-- This policy is specific to the C# destination, not to the Lean definitions.
private def representation (r : Interval) : String :=
  match r.upper with
  | none => "BigInteger"
  | some hi =>
    if hi <= 255 then "byte"
    else if hi <= 65535 then "ushort"
    else if hi <= 4294967295 then "uint"
    else if hi <= 18446744073709551615 then "ulong"
    else "BigInteger"

private def emitType (name : Name) (r : Interval) : String :=
  let target := representation r
  let id := csName name
  let guard := "value < " ++ literal r.lower ++
    (match r.upper with | none => "" | some hi => " || value > " ++ literal hi)
  let converted := if target == "BigInteger" then "value" else "(" ++ target ++ ")value"
  "// " ++ toString name ++ ": lower=" ++ toString r.lower ++
    ", upper=" ++ (match r.upper with | none => "unbounded" | some hi => toString hi) ++ "\n" ++
  "public sealed record " ++ id ++ "\n{\n" ++
  "    public " ++ target ++ " Value { get; }\n" ++
  "    private " ++ id ++ "(" ++ target ++ " value) => Value = value;\n" ++
  "    public static " ++ id ++ " Create(BigInteger value)\n    {\n" ++
  "        if (" ++ guard ++ ") throw new ArgumentOutOfRangeException(nameof(value));\n" ++
  "        return new " ++ id ++ "(" ++ converted ++ ");\n    }\n}\n\n"

private def emitDispatch (names : List Name) : String :=
  "public static class BoundedGenerated\n{\n" ++
  "    public static (string Representation, BigInteger Value) Create(string name, BigInteger value)\n    {\n" ++
  "        switch (name)\n        {\n" ++
  String.join (names.map (fun n =>
    "            case \"" ++ toString n ++ "\":\n            {\n" ++
    "                var x = " ++ csName n ++ ".Create(value);\n" ++
    "                return (x.Value.GetType().Name, (BigInteger)x.Value);\n            }\n")) ++
  "            default: throw new ArgumentException(\"Unknown type\", nameof(name));\n        }\n    }\n}\n"

private def generate (env : Environment) (names : List Name) : Except String String := do
  let mut seen : List Name := []
  let mut code := "// Generated from elaborated Lean types. Do not edit.\nusing System;\nusing System.Globalization;\nusing System.Numerics;\n\n"
  for name in names do
    if seen.contains name then throw ("duplicate declaration: " ++ toString name)
    let range ← inspect env name
    code := code ++ emitType name range
    seen := name :: seen
  return code ++ emitDispatch names

private def fromExcept (x : Except String α) : IO α :=
  match x with
  | .ok value => pure value
  | .error err => throw (IO.userError err)

def run (args : List String) : IO Unit := do
  let output :: moduleName :: declarations := args
    | throw (IO.userError "usage: Bounds.lean OUTPUT.cs MODULE TYPE...")
  if declarations.isEmpty then throw (IO.userError "at least one type is required")
  let mod ← fromExcept (parseName moduleName)
  let names ← fromExcept (declarations.mapM parseName)
  initSearchPath (← findSysroot)
  let env ← importModules #[{ module := mod }] {}
  let code ← fromExcept (generate env names)
  IO.FS.writeFile (System.FilePath.mk output) code

end Vslices.BoundsExperiment

def main (args : List String) : IO Unit :=
  Vslices.BoundsExperiment.run args
