#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
build="$PWD/.build"
mkdir -p "$build/integrated"
export LEAN_PATH="$build"
lean --root=src -o "$build/FunctionCore.olean" src/FunctionCore.lean
lean --root=src -o "$build/BoundsCore.olean" src/BoundsCore.lean
lean -o "$build/IntegratedFixture.olean" IntegratedFixture.lean
types=(IntegratedFixture.Percentage IntegratedFixture.Month IntegratedFixture.ByteIndex)
lean --run src/Integrated.lean "$build/integrated/Generated.cs" IntegratedFixture \
  "${types[@]}" -- \
  IntegratedFixture.remaining IntegratedFixture.percentValue IntegratedFixture.identityPercent \
  IntegratedFixture.difference IntegratedFixture.wideIntermediate IntegratedFixture.compose \
  IntegratedFixture.throughLet IntegratedFixture.monthOffset IntegratedFixture.nextMonth \
  IntegratedFixture.monthAsPercent IntegratedFixture.nextIndex IntegratedFixture.indexValue \
  IntegratedFixture.full IntegratedFixture.mixed
lean --run tests/IntegratedOracle.lean "$build/integrated-expected.tsv"
cp tests/integrated/IntegratedCheck.csproj tests/integrated/Program.cs "$build/integrated/"
dotnet run --project "$build/integrated/IntegratedCheck.csproj" -- "$build/integrated-expected.tsv"

expect_rejection() {
  local declaration="$1"
  local diagnostic="$2"
  rm -f "$build/integrated-rejected.cs"
  if lean --run src/Integrated.lean "$build/integrated-rejected.cs" IntegratedFixture \
      "${types[@]}" IntegratedFixture.Twin -- "$declaration" > "$build/integrated-rejection-$declaration.log" 2>&1; then
    echo "Unexpected success: $declaration" >&2
    exit 1
  fi
  cat "$build/integrated-rejection-$declaration.log"
  grep -F "$diagnostic" "$build/integrated-rejection-$declaration.log"
  test ! -e "$build/integrated-rejected.cs"
  echo "PASS: rejected $declaration without producing C#."
}
expect_rejection IntegratedFixture.branch "unsupported constant"
expect_rejection IntegratedFixture.forged "untrusted axiom"
expect_rejection IntegratedFixture.assumed "sorryAx"
expect_rejection IntegratedFixture.crossAlias "unsupported nominal conversion"
