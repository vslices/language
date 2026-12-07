namespace Fixture

def constant : Nat := 42
def huge : Nat := 184467440737095516160000000000000000001
def identity (n : Nat) : Nat := n
def successor (n : Nat) : Nat := Nat.succ n
def add (a b : Nat) : Nat := a + b
def sub (a b : Nat) : Nat := a - b
def mul (a b : Nat) : Nat := a * b
def div (a b : Nat) : Nat := a / b
def mod (a b : Nat) : Nat := a % b
def explicitAdd (a b : Nat) : Nat := Nat.add a b

def composed (a b : Nat) : Nat :=
  sub (add a (mul b b)) constant

def letExample (a b : Nat) : Nat :=
  let s := a + b
  let t := s * s
  t - a

-- Negative controls: valid Lean, outside this experiment's admitted subset.
def unsupportedType (b : Bool) : Bool := b
def unsupportedBranch (n : Nat) : Nat := if n = 0 then 1 else n

def exoticAdd : HAdd Nat Nat Nat := ⟨Nat.mul⟩
def customAddition (a b : Nat) : Nat := @HAdd.hAdd Nat Nat Nat exoticAdd a b

end Fixture
