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

## Observed result — 2026-12-07

The combined [CI run 47948261532](https://github.com/vslices/language/actions/runs/47948261532) completed successfully at [commit 097ad5e](https://github.com/vslices/language/commit/097ad5e7c1479d554c55392a231a8db83d5dabf8).

- 12,164 integrated behavior/representation comparisons passed across 14 functions, including all 10,201 pairs of percentage values for subtraction.
- Nine invalid input checks passed.
- All four negative controls were rejected without producing C#: unsupported branching, an arbitrary axiom, sorryAx, and an implicit conversion between named, definitionally equal aliases.
- All previous regression suites passed (5,835 additional comparisons and 22 additional controls).
- The [run artifact](https://github.com/vslices/language/actions/runs/47948261532/artifacts/16117622030) contains the generated source, Lean oracles and rejection diagnostics.

The initial CI attempt exposed a reserved Lean identifier (prefix); the second exposed a command-line separator consumed by lean --run. Both were corrected before the successful run. The deliberate sorry fixture produces an expected Lean warning and is rejected by the transpiler.

The nominal wrapper policy is a target policy, not a claim that Lean's definitionally equal aliases are intrinsically distinct. Arithmetic stays in BigInteger even when the stored representation is smaller. Proof dependencies are checked against an explicit allowlist; the generated factories retain runtime validation. Differential evidence does not establish universal correctness.

## Next question

Can native Lean conditionals and case distinctions on bounded values be lowered without losing evaluation semantics or proof obligations? A useful next fragment would admit decidable comparisons, lazy branches and proof-independent computations, followed by proof-aware dependent branches where justified by actual examples. Keep general recursion, polymorphism and VSIR-specific syntax outside this next fragment until there is evidence to extend it.
