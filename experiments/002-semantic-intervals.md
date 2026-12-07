# Experiment 002 — Semantic intervals and target realization

## Question

Can a target representation be chosen by querying the elaborated definition of a native Lean type, without embedding target-specific integer widths in that definition?

## Method

Use ordinary Lean definitions of Nat aliases, Fin and Nat subtypes. Recognize an exact interval in the elaborated Expr: canonical comparisons with the subtype binder, conjunctions, natural literals and Fin bounds. Derive lower and upper limits; intersect conjunctions; reject empty intervals or unsupported predicates. No general proof search or heuristic approximation is attempted.

Select the smallest unsigned C# primitive that can represent the interval, falling back to BigInteger when a finite bound is absent or exceeds UInt64. Generate a distinct C# record class with a private constructor and a checked factory accepting BigInteger; only validated values reach the selected representation.

## Evidence and controls

Eleven ordinary Lean type definitions cover finite, singleton-width boundary, open-upper and unbounded domains. The oracle asks Lean to decide membership using the actual subtype predicate or Fin bound inferred from the source type. Compare 3,487 membership and representation cases, including 0 through 300 and large boundary values, plus a negative-integer boundary test for each type. Four negative controls exercise empty intervals, Fin 0, non-interval predicates and unsupported carriers.

## Limits

Only literal interval constraints are admitted; arbitrary predicates, equivalent but differently expressed bounds, named predicates, proof search, dependent functions, operations over bounded types, and cross-target representation policies remain unimplemented. The emitted wrappers address construction and representation, not general preservation of operations or all runtime identity/equality properties.

Status: candidate implementation until CI verifies the experiment.
