import Lean
import BoundsCore
import FunctionCore

open Lean

namespace Vslices.IntegratedExperiment

open Vslices.Experiment (natType parseName csName literal operators header fromExcept)

private inductive ValueType where
  | nat
  | bounded (name : Name)
  deriving BEq, Inhabited

private structure Domain where
  name : Name
  source : Expr
  range : Vslices.BoundsExperiment.Interval

private structure Signature where
  name : Name
  parameters : List ValueType
  result : ValueType

private abbrev Locals := List (ValueType × String)
private abbrev Domains := List Domain
private abbrev Known := List Signature

-- Allow only the standard Lean axioms, not arbitrary assumptions or sorryAx.
private def checkAxioms (env : Environment) (name : Name) : Except String Unit := do
  let (_, state) := ((Lean.CollectAxioms.collect name).run env).run {}
  for axiomName in state.axioms do
    if !([``propext, ``Classical.choice, ``Quot.sound].contains axiomName) then
      throw ("untrusted axiom in " ++ toString name ++ ": " ++ toString axiomName)

private def lookupDomain (domains : Domains) (name : Name) : Except String Domain :=
  match domains.find? (fun d => d.name == name) with
  | some d => .ok d
  | none => .error ("unregistered bounded type: " ++ toString name)

private def readDomain (env : Environment) (name : Name) : Except String Domain := do
  let range ← Vslices.BoundsExperiment.inspect env name
  checkAxioms env name
  let some (.defnInfo d) := env.find? name | throw "expected type definition"
  let .const kind _ := d.value.getAppFn | throw "unsupported bounded carrier"
  if kind != ``Subtype && kind != ``Fin then throw "expected Subtype or Fin"
  return { name, source := d.value, range }

private partial def classify (domains : Domains) (e : Expr) : Except String ValueType := do
  if let .mdata _ inner := e then return ← classify domains inner
  if e == natType then return .nat
  if let .const name [] := e then
    if domains.any (fun d => d.name == name) then return .bounded name
  throw ("unsupported value type: " ++ reprStr e)

private partial def signature (domains : Domains) (name : Name) (e : Expr) :
    Except String Signature := do
  match e with
  | .mdata _ inner => signature domains name inner
  | .forallE _ domain body bi =>
    if bi != .default || body.hasLooseBVars then
      throw "unsupported dependent or implicit function binder"
    let t ← classify domains domain
    let s ← signature domains name body
    return { s with parameters := t :: s.parameters }
  | _ =>
    return { name, parameters := [], result := ← classify domains e }

private def csType : ValueType → String
  | .nat => "BigInteger"
  | .bounded name => Vslices.BoundsExperiment.csName name

private def fromInput (t : ValueType) (value : String) : String :=
  match t with
  | .nat => value
  | .bounded _ => csType t ++ ".Create(" ++ value ++ ")"

private def rawValue (t : ValueType) (value : String) : String :=
  match t with
  | .nat => value
  | .bounded _ => "((BigInteger)(" ++ value ++ ").Value)"

private def requireSame (expected actual : ValueType) : Except String Unit :=
  if expected == actual then .ok () else
    .error ("unsupported nominal conversion: " ++ csType actual ++ " -> " ++ csType expected)

private def getLocal (locals : Locals) (i : Nat) : Except String (ValueType × String) :=
  match locals[i]? with
  | some v => .ok v
  | none => .error "unsupported unbound variable"

private def peel (domains : Domains) (parameters : List ValueType) (e : Expr)
    (locals : Locals := []) : Except String (Expr × Locals) := do
  match parameters with
  | [] => return (e, locals)
  | t :: ts =>
    match e with
    | .lam _ domain body bi =>
      if bi != .default then throw "unsupported lambda binder"
      requireSame t (← classify domains domain)
      peel domains ts body ((t, "p" ++ toString locals.length) :: locals)
    | _ => throw "expected explicit lambda"

-- Recover the type of a projection receiver from parameters, locals or known calls.
private partial def receiverType (known : Known) (locals : Locals)
    (e : Expr) : Except String ValueType := do
  match e with
  | .mdata _ inner => receiverType known locals inner
  | .bvar i => return (← getLocal locals i).1
  | _ =>
    let .const name _ := e.getAppFn | throw "unsupported projection receiver"
    let some s := known.find? (fun s => s.name == name) | throw "unknown projection receiver"
    if e.getAppNumArgs != s.parameters.length then throw "unsupported partial application"
    return s.result

private def projectionDomain (domains : Domains) (t : ValueType) (kind : Name) :
    Except String Domain := do
  let .bounded name := t | throw "expected bounded projection receiver"
  let d ← lookupDomain domains name
  let .const actual _ := d.source.getAppFn | throw "unsupported projection kind"
  if actual != kind then throw "projection carrier mismatch"
  return d

private def matchesPrefix (actual : Array Expr) (expected : Array Expr) : Bool :=
  (List.range expected.size).all (fun i => actual[i]? == expected[i]?)

private partial def emitExpr (domains : Domains) (known : Known) (locals : Locals)
    (expected : ValueType) (e : Expr) : Except String String := do
  match e with
  | .mdata _ inner => emitExpr domains known locals expected inner
  | .bvar i =>
    let (actual, value) ← getLocal locals i
    requireSame expected actual
    return value
  | .lit (.natVal n) =>
    requireSame expected .nat
    return literal n
  | .letE _ ty value body _ =>
    let t ← classify domains ty
    let valueCode ← emitExpr domains known locals t value
    let name := "l" ++ toString locals.length
    let bodyCode ← emitExpr domains known ((t,name) :: locals) expected body
    return "Bind(" ++ valueCode ++ ", " ++ name ++ " => " ++ bodyCode ++ ")"
  | .proj kind index receiver =>
    requireSame expected .nat
    if index != 0 then throw "unsupported proof or non-value projection"
    let t ← receiverType known locals receiver
    let _ ← projectionDomain domains t kind
    return rawValue t (← emitExpr domains known locals t receiver)
  | _ =>
    let .const name _ := e.getAppFn | throw ("unsupported expression: " ++ reprStr e)
    let args := e.getAppArgs
    if name == ``Subtype.val || name == ``Fin.val then
      requireSame expected .nat
      let kind := if name == ``Subtype.val then ``Subtype else ``Fin
      let paramCount := if kind == ``Subtype then 2 else 1
      if args.size != paramCount + 1 then throw "unsupported projection arity"
      let receiver := args[paramCount]!
      let t ← receiverType known locals receiver
      let d ← projectionDomain domains t kind
      if !matchesPrefix args d.source.getAppArgs then throw "projection type mismatch"
      return rawValue t (← emitExpr domains known locals t receiver)
    if name == ``Subtype.mk || name == ``Fin.mk then
      let .bounded domainName := expected | throw "bounded constructor requires expected named type"
      let kind := if name == ``Subtype.mk then ``Subtype else ``Fin
      let paramCount := if kind == ``Subtype then 2 else 1
      if args.size != paramCount + 2 then throw "unsupported constructor arity"
      let d ← projectionDomain domains expected kind
      if !matchesPrefix args d.source.getAppArgs then throw "constructor type mismatch"
      -- Omit only the proof field. The generated factory checks the value.
      let value ← emitExpr domains known locals .nat args[paramCount]!
      return csType (.bounded domainName) ++ ".Create(" ++ value ++ ")"
    if let some s := known.find? (fun s => s.name == name) then
      requireSame expected s.result
      if args.size != s.parameters.length then throw "unsupported partial application"
      let values ← (s.parameters.zip args.toList).mapM (fun (t,a) => emitExpr domains known locals t a)
      return csName name ++ "(" ++ String.intercalate ", " values ++ ")"
    if name == ``OfNat.ofNat then
      requireSame expected .nat
      if args.size == 3 then
        if let .lit (.natVal n) := args[1]! then
          if e == mkNatLit n then return literal n
      throw "unsupported numeric literal instance"
    if name == ``Nat.zero && args.isEmpty then
      requireSame expected .nat
      return "BigInteger.Zero"
    if name == ``Nat.succ && args.size == 1 then
      requireSame expected .nat
      let a ← emitExpr domains known locals .nat args[0]!
      return "Add(" ++ a ++ ", BigInteger.One)"
    if let some op := operators.find? (fun op => name == op.direct || name == op.overloaded) then
      requireSame expected .nat
      let offset ←
        if name == op.direct then
          if args.size == 2 then pure 0 else throw "unsupported operator arity"
        else if args.size == 6 && args[0]! == natType && args[1]! == natType &&
            args[2]! == natType && args[3]! == op.instanceExpr then
          pure 4
        else
          throw ("unsupported operator instance: " ++ toString name)
      let a ← emitExpr domains known locals .nat args[offset]!
      let b ← emitExpr domains known locals .nat args[offset + 1]!
      return op.target ++ "(" ++ a ++ ", " ++ b ++ ")"
    throw ("unsupported constant or forward dependency: " ++ toString name)

private def lower (env : Environment) (domains : Domains) (known : Known) (name : Name) :
    Except String (Signature × String) := do
  let some (.defnInfo d) := env.find? name | throw ("unknown definition: " ++ toString name)
  if d.safety != .safe || !d.levelParams.isEmpty then throw "unsupported unsafe or polymorphic definition"
  checkAxioms env name
  let s ← signature domains name d.type
  let (body, locals) ← peel domains s.parameters d.value
  let code ← emitExpr domains known locals s.result body
  let parameters := s.parameters.zip (List.range s.parameters.length)
  let declarations := parameters.map (fun (t,i) => csType t ++ " p" ++ toString i)
  let guards := String.join (parameters.map (fun (t,i) =>
    let p := "p" ++ toString i
    match t with
    | .nat => "        RequireNat(" ++ p ++ ");\n"
    | .bounded _ => "        ArgumentNullException.ThrowIfNull(" ++ p ++ ");\n"))
  return (s, "    // " ++ toString name ++ "\n    public static " ++ csType s.result ++ " " ++
    csName name ++ "(" ++ String.intercalate ", " declarations ++ ")\n    {\n" ++
    guards ++ "        return " ++ code ++ ";\n    }\n\n")

private def dispatch (known : Known) : String :=
  "    public static (string Representation, BigInteger Value) Invoke(string name, params BigInteger[] args)\n    {\n        switch (name)\n        {\n" ++
  String.join (known.map (fun s =>
    let args := (s.parameters.zip (List.range s.parameters.length)).map
      (fun (t,i) => fromInput t ("args[" ++ toString i ++ "]"))
    let result := match s.result with
      | .nat => "(\"BigInteger\", x)"
      | .bounded _ => "(x.Value.GetType().Name, (BigInteger)x.Value)"
    "            case \"" ++ toString s.name ++ "\" when args.Length == " ++
      toString s.parameters.length ++ ":\n            {\n                var x = " ++ csName s.name ++
      "(" ++ String.intercalate ", " args ++ ");\n                return " ++ result ++ ";\n            }\n")) ++
  "            default: throw new ArgumentException(\"Unknown declaration or arity\", nameof(name));\n        }\n    }\n}\n"

private def generate (env : Environment) (typeNames functionNames : List Name) :
    Except String String := do
  let mut domains : Domains := []
  for n in typeNames do
    if domains.any (fun d => d.name == n) then throw ("duplicate type: " ++ toString n)
    domains := domains ++ [← readDomain env n]
  let mut known : Known := []
  let mut methods := ""
  for n in functionNames do
    if known.any (fun s => s.name == n) then throw ("duplicate function: " ++ toString n)
    match lower env domains known n with
    | .error err => throw (toString n ++ ": " ++ err)
    | .ok (s,code) =>
      known := known ++ [s]
      methods := methods ++ code
  let types := String.join (domains.map (fun d => Vslices.BoundsExperiment.emitType d.name d.range))
  return (header.replace "public static class Generated" "public static class IntegratedGenerated") ++
    "    private static U Bind<T,U>(T v, Func<T,U> f) => f(v);\n\n" ++
    methods ++ dispatch known ++ "\n" ++ types

def run (args : List String) : IO Unit := do
  let output :: moduleName :: rest := args
    | throw (IO.userError "usage: Integrated.lean OUTPUT.cs MODULE TYPES... -- FUNCTIONS...")
  let types := rest.takeWhile (· != "--")
  let functions := (rest.drop types.length).drop 1
  if types.isEmpty || functions.isEmpty then throw (IO.userError "expected types and functions separated by --")
  let mod ← fromExcept (parseName moduleName)
  let typeNames ← fromExcept (types.mapM parseName)
  let functionNames ← fromExcept (functions.mapM parseName)
  initSearchPath (← findSysroot)
  let env ← importModules #[{ module := mod }] {}
  let code ← fromExcept (generate env typeNames functionNames)
  IO.FS.writeFile (System.FilePath.mk output) code

end Vslices.IntegratedExperiment

def main (args : List String) : IO Unit := Vslices.IntegratedExperiment.run args
