import Lean

namespace IntegratedFixture

def Percentage := { n : Nat // n ≤ 100 }
def Month := { n : Nat // 1 ≤ n ∧ n ≤ 12 }
def ByteIndex := Fin 256

def remaining (p : Percentage) : Percentage :=
  ⟨100 - p.val, by omega⟩

def percentValue (p : Percentage) : Nat := p.val

def identityPercent (p : Percentage) : Percentage := p

def difference (a b : Percentage) : Percentage :=
  ⟨a.val - b.val, by have h := a.property; omega⟩

def wideIntermediate (p : Percentage) : Percentage :=
  ⟨p.val * 18446744073709551616 % 101, by
    have h := Nat.mod_lt (p.val * 18446744073709551616) (by decide : 0 < 101)
    omega⟩

def compose (p : Percentage) : Percentage := difference (remaining p) p

def throughLet (p : Percentage) : Nat :=
  let r := remaining p
  let v := r.val
  v + p.val

def monthOffset (m : Month) : Nat := m.val - 1

def nextMonth (m : Month) : Month :=
  ⟨m.val % 12 + 1, by
    have h := Nat.mod_lt m.val (by decide : 0 < 12)
    omega⟩

def monthAsPercent (m : Month) : Percentage :=
  ⟨m.val, by have h := m.property.2; omega⟩

def nextIndex (i : ByteIndex) : ByteIndex :=
  ⟨(i.val + 1) % 256, Nat.mod_lt _ (by decide)⟩

def indexValue (i : ByteIndex) : Nat := i.val

def full : Percentage := ⟨100, by decide⟩

def mixed (p : Percentage) (n : Nat) : Percentage :=
  ⟨(p.val + n) % 101, by
    have h := Nat.mod_lt (p.val + n) (by decide : 0 < 101)
    omega⟩

-- Valid Lean outside the admitted fragment.
def branch (p : Percentage) : Percentage := if p.val = 0 then full else p

axiom forgedBound : (101 : Nat) ≤ 100

def forged : Percentage := ⟨101, forgedBound⟩

def assumed : Percentage := ⟨101, by sorry⟩

-- Definitional equality is broader than the nominal target policy.
def Twin := { n : Nat // n ≤ 100 }
def crossAlias (p : Percentage) : Twin := p

end IntegratedFixture
