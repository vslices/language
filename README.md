# VSlices Language

> Experimental research and development towards VSIR as a semantic language for software.

## Purpose

Explore whether Lean 4 can serve as the language infrastructure for VSIR: a language in which software semantics can be expressed, examined, composed, verified and realized across supported target languages.

VSIR is not intended to be merely a configuration format for code generation. Its semantic definitions should have meaning independently of their particular realization.

## Initial experiment: Lean to C#

The first objective is to establish the feasibility of transpiling ordinary, valid Lean 4 programs into compilable and executable C#.

The experiment starts with Lean itself, without introducing VSIR-specific syntax, domain constructs, or dependencies on VSlices Framework.

The proposed semantic boundary is Lean's elaborated representation:

- `Lean.Expr`: elaborated terms and types.
- `Lean.Environment` and `ConstantInfo`: declarations and their semantic context.

Transpilation should consume this knowledge rather than rely on source-text patterns or Lean's lower-level compiler IR.

```text
Lean source
    -> Lean elaboration and checking
    -> Expr / Environment
    -> Experimental semantic transpilation
    -> C# source
    -> Compilation and execution
```

## Semantic realization

Target representations should be selected according to the properties of the source concept, not imposed on its definition.

For example, a bounded natural number can be expressed in Lean:

```lean
def CalendarMonth := { n : Nat // 1 ≤ n ∧ n ≤ 12 }
```

The definition does not need to know about C# integral types. A transpiler may establish that the permitted values fit within a `byte`, or choose another compatible representation according to target-specific policies.

Representability is only one part of semantic conservation: construction constraints, operations, intermediate values and observable behavior must also be considered.

## Experimental progression

1. Load Lean modules and inspect elaborated declarations, types and bodies.
2. Transpile basic expressions and pure functions.
3. Explore structures, inductive types and pattern matching.
4. Query semantic properties and use them to select target representations.
5. Compile and execute generated C#, comparing observable results against Lean.
6. Record supported constructs, semantic preservation conditions, unsupported cases and limitations.

## Success criteria

- Source programs are valid, ordinary Lean 4.
- Transpilation operates on elaborated semantic information.
- Generated C# compiles and executes.
- Behavioral correspondence is tested for the supported subset.
- Representation choices are explainable through semantic properties and target policies.
- Unsupported constructs are reported explicitly rather than silently approximated.
- Experiments and their evidence are reproducible.

The initial preference is to reuse Lean without modifying it. Any need for adaptation should be discovered through implementation and recorded as evidence.

## Beyond the experiment

A successful experiment would provide evidence to begin exploring VSIR-specific semantic constructs, such as Spaces and domain transformations, and additional target languages.

The relationship with existing VSIR, Tooling, Ruleset and Framework mechanisms remains open to investigation. No migration, replacement, or final language architecture is assumed at this stage.

## Status

Experimental — three fragments have demonstrated differential correspondence in the [successful combined CI run](https://github.com/vslices/language/actions/runs/47948261532) (tested commit 097ad5e):

- Natural-number functions: 2,348 behavior comparisons, two API boundary checks, five negative controls.
- Semantic intervals: 3,487 membership/representation comparisons, 11 negative integer boundary checks, four negative controls.
- Functions over bounded types: 12,164 integrated behavior/representation comparisons, nine invalid input checks, four negative controls.

Combined: 17,999 comparisons and 35 additional controls passed.

All three experiments use ordinary Lean source and consume elaborated declarations through Expr and Environment. Neither introduces VSIR syntax. General feasibility and semantic conservation remain open; these are experimental fragments, not a production-ready language or transpiler.

## Reproduce the experiments

With Elan/Lean 4.19.0 and .NET 10 installed, run:

```sh
bash scripts/test.sh
bash scripts/test-bounds.sh
bash scripts/test-integrated.sh
```

The GitHub Actions workflow also builds and publishes experimental evidence. See [Experiment 001 — Natural-number functions](experiments/001-natural-functions.md), [Experiment 002 — Semantic intervals](experiments/002-semantic-intervals.md) and [Experiment 003 — Functions over bounded types](experiments/003-bounded-functions.md).

## References

- [Lean 4](https://github.com/leanprover/lean4)
- [Lean Language Reference](https://lean-lang.org/doc/reference/latest/)
- [VSlices Intermediate Representation](https://github.com/vslices/intermediate-representation)
