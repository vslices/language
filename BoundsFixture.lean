namespace BoundsFixture

def Month := { n : Nat // 1 ≤ n ∧ n ≤ 12 }
def Percentage := { n : Nat // n ≤ 100 }
def Port := { n : Nat // n ≤ 65535 }
def Population := { n : Nat // n ≤ 10000000000 }
def ByteIndex := Fin 256
def WordIndex := Fin 65537
def MaxWord := { n : Nat // n ≤ 4294967295 }
def MaxLong := { n : Nat // n ≤ 18446744073709551615 }
def Huge := { n : Nat // n < 18446744073709551617 }
def AfterSeven := { n : Nat // 7 < n }
def Unbounded := Nat

def Empty := { n : Nat // 5 ≤ n ∧ n < 5 }
def ZeroFin := Fin 0
def NonInterval := { n : Nat // n % 2 = 1 }
def NotANat := Bool

end BoundsFixture
