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

## Observed result — 2026-12-07

Verified by [CI run 47946777426](https://github.com/vslices/language/actions/runs/47946777426) at commit [10f65fe](https://github.com/vslices/language/commit/10f65fe8e9d1e9545a2194a221fe5bbe7a57532d). The workflow completed successfully, including the full regression suite for Experiment 001.

- 3,487 membership/representation comparisons passed: 2,849 admitted and 638 rejected.
- 11 negative integer boundary checks passed.
- Four unsupported/empty type controls were rejected without producing C#.
- The generated C#, Lean oracle outputs and rejection diagnostics are preserved in the [run artifact](https://github.com/vslices/language/actions/runs/47946777426/artifacts/16115428626).

This is evidence for the specified interval fragment and target policy, not general semantic equivalence or a proof of correctness.

## Next question

Can the function lowering of Experiment 001 and the bounded type realization of Experiment 002 be composed, so that functions take and return native Lean bounded types while the C# realization preserves their construction constraints and intermediate arithmetic?
