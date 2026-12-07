# Experiment 003 — Functions over bounded types

## Question

Can ordinary Lean functions consume and produce bounded domain values, with C# representations selected from the elaborated type constraints and operations preserving natural-number semantics?

## Method

Integrate the verified interval recognizer and target wrapper emitter from experiment 002 with the arithmetic model from experiment 001. Extract shared implementations into importable modules, retaining both regression suites. Add a typed expression lowering for named native Nat subtypes and Fin aliases, explicit first-order functions, field projections, proof-backed constructors, saturated known calls, and local bindings.

The generated public methods use distinct bounded wrapper types; arithmetic on projected values uses BigInteger, and result construction checks the source interval before conversion. This intentionally separates stored representation from the representation of intermediate computations.

The proof position of the native constructor is omitted only after Lean has checked the source and the axiom dependency check admits the declaration. The only admitted axioms are propext, Quot.sound, and Classical.choice. Arbitrary axioms and sorryAx are rejected. This is not a proof of the transpiler's correctness, and compiled-source overrides are outside the experiment's trust model.

## Evidence design

Fourteen definitions exercise complement, subtraction, composition, local bindings, identity, projections, finite-index wraparound, domain conversion, constants and mixed bounded/unbounded arguments. The oracle executes the original Lean functions exhaustively over the small finite domains, including all 101 x 101 pairs of percentages and calculations with intermediates beyond 64 bits. The harness compares values and runtime representations, and checks invalid C# inputs.

Negative controls cover unsupported branching, arbitrary axioms, sorryAx and definitional equality between distinct named domain aliases (the nominal target policy does not silently coerce them).

## Limits

No general dependent function types, arbitrary predicates, recursion, proof search, conditionals, inferred dependencies or arbitrary definitional-equality conversions. Receiver types and constructor parameters must match the admitted fragment. No VSIR-specific syntax, no Lean fork.

Status: candidate until CI verifies the integration and regression suites.
