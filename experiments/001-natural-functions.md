# Experiment 001 — Natural-number functions

## Question

Can a useful first fragment of ordinary Lean be realized in C# from elaborated declarations, without using Lean's compiler IR or changing Lean?

## Method

Load a compiled Lean module using its environment. Select declarations explicitly, inspect their types and bodies, and lower the admitted fragment of Expr. Emit C# source, compile it and compare the generated functions with the results of running the original Lean definitions.

## Admitted fragment

Monomorphic, safe, first-order definitions with explicit Nat parameters and Nat results. Literals, de Bruijn references, explicit lambdas at declaration boundaries, Nat-valued lets, saturated calls to already admitted declarations, and selected natural-number operations. Overloaded arithmetic is admitted only with the canonical Nat instance; custom instances are rejected.

## Representation decisions

Nat uses System.Numerics.BigInteger, with nonnegative input guards. This deliberately avoids imposing a fixed width on the source. Subtraction saturates at zero; division by zero returns zero; remainder by zero returns the dividend. These follow Lean's Nat semantics rather than C#'s default arithmetic. Each let is evaluated once. The emitted methods use a deterministic encoded identifier and an experimental name-based invocation adapter.

## Evidence

The fixture oracle exercises 17 values including zero, machine-width boundaries and values beyond 64 bits. It emits 2 constant cases, 34 unary cases, and 8 × 17 × 17 binary cases (2,348 total). The harness checks exact equality and two API boundary conditions. Separate negative controls require diagnostics and absence of generated output for unsupported declarations and instances.

## Limits and status

The first differential execution ([run 47946278313](https://github.com/vslices/language/actions/runs/47946278313), commit 7a10bac) confirmed all 2,348 comparisons and the two API boundary conditions. The job failed afterward because the negative-control harness expected a result-type diagnostic for a declaration whose first unsupported type was a Bool parameter. The corrected harness ([run 47946449465](https://github.com/vslices/language/actions/runs/47946449465), commit 8782f76) passed all 2,348 comparisons, both API boundary checks and all five negative controls. Finite differential tests are not a proof of equivalence. The fragment does not yet support arbitrary recursion, pattern matching, higher-order functions, general type aliases, dependent types, proof handling, target-specific range inference, arbitrary typeclass resolution, or runtime effects. The explicit declaration order currently defines the available dependencies. No claim is made about Lean declarations with custom compiler/runtime implementations or adversarial imported modules.

Toolchain: Lean 4.19.0 and .NET 10. The initial implementation relies on stable APIs from the pinned Lean release rather than a fork.

## Next question

Once this fragment is verified, select a real structured or bounded type and derive a target representation from its semantic properties rather than adding a syntax extension.
