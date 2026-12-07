#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
build="$PWD/.build"
mkdir -p "$build/bounds"
export LEAN_PATH="$build"
lean --root=src -o "$build/BoundsCore.olean" src/BoundsCore.lean
lean -o "$build/BoundsFixture.olean" BoundsFixture.lean
lean --run src/Bounds.lean "$build/bounds/Generated.cs" BoundsFixture \
  BoundsFixture.Month BoundsFixture.Percentage BoundsFixture.Port \
  BoundsFixture.Population BoundsFixture.ByteIndex BoundsFixture.WordIndex \
  BoundsFixture.MaxWord BoundsFixture.MaxLong BoundsFixture.Huge \
  BoundsFixture.AfterSeven BoundsFixture.Unbounded
lean --run tests/BoundsOracle.lean "$build/bounds-expected.tsv"
cp tests/bounds/BoundsCheck.csproj tests/bounds/Program.cs "$build/bounds/"
dotnet run --project "$build/bounds/BoundsCheck.csproj" -- "$build/bounds-expected.tsv"

expect_rejection() {
  local declaration="$1"
  local diagnostic="$2"
  rm -f "$build/bounds-rejected.cs"
  if lean --run src/Bounds.lean "$build/bounds-rejected.cs" BoundsFixture "$declaration" > "$build/bounds-rejection-$declaration.log" 2>&1; then
    echo "Unexpected success: $declaration" >&2
    exit 1
  fi
  cat "$build/bounds-rejection-$declaration.log"
  grep -F "$diagnostic" "$build/bounds-rejection-$declaration.log"
  test ! -e "$build/bounds-rejected.cs"
  echo "PASS: rejected $declaration without producing C#."
}
expect_rejection BoundsFixture.Empty "empty semantic interval"
expect_rejection BoundsFixture.ZeroFin "empty semantic interval"
expect_rejection BoundsFixture.NonInterval "unsupported predicate"
expect_rejection BoundsFixture.NotANat "unsupported type"
