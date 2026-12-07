import Lean

open Lean

namespace Vslices.Experiment

-- This is a deliberately small, fail-closed semantic lowering.
-- Only elaborated, monomorphic, first-order Nat definitions are accepted.
private def natType : Expr := mkConst ``Nat

private def parseName (s : String) : Except String Name := do
  let parts := s.splitOn "."
  if parts.isEmpty || !parts.all (fun p =>
      !p.isEmpty && p.toList.all (fun c =>
        (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') ||
        (c >= '0' && c <= '9') || c == '_')) then
    throw ("unsupported declaration or module name: " ++ s)
  return parts.foldl Name.str Name.anonymous

private def csName (n : Name) : String :=
  "D_" ++ String.intercalate "_" (n.toString.toList.map (fun c => toString c.toNat))

private def literal (n : Nat) : String :=
  "BigInteger.Parse(\"" ++ toString n ++ "\", CultureInfo.InvariantCulture)"

private partial def natArity (ty : Expr) : Except String Nat := do
  match ty with
  | .mdata _ inner => natArity inner
  | .forallE _ domain body bi =>
    if domain == natType && bi == .default then
      return 1 + (← natArity body)
    throw ("unsupported parameter type or binder: " ++ reprStr domain)
  | _ =>
    if ty == natType then return 0
    throw ("unsupported result type: " ++ reprStr ty)

private def peel (arity : Nat) (e : Expr) (locals : List String := []) :
    Except String (Expr × List String) := do
  match arity with
  | 0 => return (e, locals)
  | k + 1 =>
    match e with
    | .lam _ domain body bi =>
      if domain == natType && bi == .default then
        peel k body (("p" ++ toString locals.length) :: locals)
      else
        throw "unsupported lambda binder"
    | _ => throw "unsupported definition body: expected explicit lambda"

private structure Operator where
  direct : Name
  overloaded : Name
  instanceExpr : Expr
  target : String

private def operators : List Operator := [
  ⟨``Nat.add, ``HAdd.hAdd, Lean.Nat.mkInstHAdd, "Add"⟩,
  ⟨``Nat.sub, ``HSub.hSub, Lean.Nat.mkInstHSub, "Sub"⟩,
  ⟨``Nat.mul, ``HMul.hMul, Lean.Nat.mkInstHMul, "Mul"⟩,
  ⟨``Nat.div, ``HDiv.hDiv, Lean.Nat.mkInstHDiv, "Div"⟩,
  ⟨``Nat.mod, ``HMod.hMod, Lean.Nat.mkInstHMod, "Mod"⟩
]

-- The local list is indexed by Lean's de Bruijn indices (innermost first).
-- The declaration list contains only previously accepted definitions.
private partial def emitExpr (known : List (Name × Nat)) (locals : List String)
    (e : Expr) : Except String String := do
  match e with
  | .mdata _ inner => emitExpr known locals inner
  | .bvar i =>
    match locals[i]? with
    | some v => return v
    | none => throw "unsupported unbound variable"
  | .lit (.natVal n) => return literal n
  | .letE _ ty value body _ =>
    if ty != natType then
      throw "unsupported let binding type"
    let valueCode ← emitExpr known locals value
    let name := "l" ++ toString locals.length
    let bodyCode ← emitExpr known (name :: locals) body
    return "Let(" ++ valueCode ++ ", " ++ name ++ " => " ++ bodyCode ++ ")"
  | _ =>
    let .const name _ := e.getAppFn
      | throw ("unsupported expression: " ++ reprStr e)
    let args := e.getAppArgs
    if name == ``OfNat.ofNat then
      if args.size == 3 then
        if let .lit (.natVal n) := args[1]! then
          if e == mkNatLit n then return literal n
      throw "unsupported numeric literal instance"
    if name == ``Nat.zero && args.isEmpty then
      return "BigInteger.Zero"
    if name == ``Nat.succ && args.size == 1 then
      let a ← emitExpr known locals args[0]!
      return "Add(" ++ a ++ ", BigInteger.One)"
    if let some op := operators.find? (fun op => name == op.direct || name == op.overloaded) then
      let offset ←
        if name == op.direct then
          if args.size == 2 then pure 0 else throw "unsupported operator arity"
        else if args.size == 6 && args[0]! == natType && args[1]! == natType &&
            args[2]! == natType && args[3]! == op.instanceExpr then
          pure 4
        else
          throw ("unsupported operator instance: " ++ toString name)
      let a ← emitExpr known locals args[offset]!
      let b ← emitExpr known locals args[offset + 1]!
      return op.target ++ "(" ++ a ++ ", " ++ b ++ ")"
    if let some (_, arity) := known.find? (fun p => p.1 == name) then
      if args.size != arity then
        throw ("unsupported partial application: " ++ toString name)
      let values ← args.toList.mapM (emitExpr known locals)
      return csName name ++ "(" ++ String.intercalate ", " values ++ ")"
    throw ("unsupported constant or forward dependency: " ++ toString name)

private def lowerDeclaration (env : Environment) (known : List (Name × Nat))
    (name : Name) : Except String (Nat × String) := do
  let some info := env.find? name
    | throw ("unknown declaration: " ++ toString name)
  let .defnInfo defn := info
    | throw ("unsupported declaration kind: " ++ toString name)
  if defn.safety != .safe || !defn.levelParams.isEmpty then
    throw ("unsupported unsafe, partial, or polymorphic declaration: " ++ toString name)
  let arity ← natArity defn.type
  let (body, locals) ← peel arity defn.value
  let code ← emitExpr known locals body
  let names := (List.range arity).map (fun i => "p" ++ toString i)
  let parameters := String.intercalate ", " (names.map (fun n => "BigInteger " ++ n))
  let guards := String.join (names.map (fun n => "        RequireNat(" ++ n ++ ");\n"))
  let method := "    // " ++ toString name ++ "\n" ++
    "    public static BigInteger " ++ csName name ++ "(" ++ parameters ++ ")\n    {\n" ++
    guards ++ "        return " ++ code ++ ";\n    }\n\n"
  return (arity, method)

private def header : String :=
  "// Generated from Lean elaborated declarations. Do not edit.\n" ++
  "using System;\nusing System.Numerics;\nusing System.Globalization;\n\n" ++
  "public static class Generated\n{\n" ++
  "    private static void RequireNat(BigInteger n) { if (n.Sign < 0) throw new ArgumentOutOfRangeException(nameof(n)); }\n" ++
  "    private static BigInteger Add(BigInteger a, BigInteger b) => a + b;\n" ++
  "    private static BigInteger Mul(BigInteger a, BigInteger b) => a * b;\n" ++
  "    private static BigInteger Sub(BigInteger a, BigInteger b) => BigInteger.Max(BigInteger.Zero, a - b);\n" ++
  "    private static BigInteger Div(BigInteger a, BigInteger b) => b.IsZero ? BigInteger.Zero : a / b;\n" ++
  "    private static BigInteger Mod(BigInteger a, BigInteger b) => b.IsZero ? a : a % b;\n" ++
  "    private static BigInteger Let(BigInteger v, Func<BigInteger, BigInteger> f) => f(v);\n\n"

private def dispatch (definitions : List (Name × Nat)) : String :=
  "    public static BigInteger Invoke(string name, params BigInteger[] args)\n    {\n" ++
  "        switch (name)\n        {\n" ++
  String.join (definitions.map (fun (name, arity) =>
    let actuals := String.intercalate ", " ((List.range arity).map (fun i => "args[" ++ toString i ++ "]"))
    "            case \"" ++ toString name ++ "\" when args.Length == " ++ toString arity ++
      ": return " ++ csName name ++ "(" ++ actuals ++ ");\n")) ++
  "            default: throw new ArgumentException(\"Unknown declaration or arity\", nameof(name));\n" ++
  "        }\n    }\n}\n"

def transpile (env : Environment) (names : List Name) : Except String String := do
  let mut known : List (Name × Nat) := []
  let mut methods := ""
  for name in names do
    if known.any (fun p => p.1 == name) then
      throw ("duplicate declaration: " ++ toString name)
    match lowerDeclaration env known name with
    | .error err => throw (toString name ++ ": " ++ err)
    | .ok (arity, code) =>
      known := known ++ [(name, arity)]
      methods := methods ++ code
  return header ++ methods ++ dispatch known

private def fromExcept (x : Except String α) : IO α :=
  match x with
  | .ok value => pure value
  | .error err => throw (IO.userError err)

def run (args : List String) : IO Unit := do
  let output :: moduleName :: declarations := args
    | throw (IO.userError "usage: Transpile.lean OUTPUT.cs MODULE DECLARATION...")
  if declarations.isEmpty then
    throw (IO.userError "at least one declaration is required")
  let mod ← fromExcept (parseName moduleName)
  let names ← fromExcept (declarations.mapM parseName)
  initSearchPath (← findSysroot)
  let env ← importModules #[{ module := mod }] {}
  let code ← fromExcept (transpile env names)
  IO.FS.writeFile (System.FilePath.mk output) code

end Vslices.Experiment

def main (args : List String) : IO Unit :=
  Vslices.Experiment.run args
