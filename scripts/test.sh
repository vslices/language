#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
build="$PWD/.build"
mkdir -p "$build/csharp"
export LEAN_PATH="$build"
lean --root=src -o "$build/FunctionCore.olean" src/FunctionCore.lean
lean --version
dotnet --version
lean -o "$build/Fixtures.olean" Fixtures.lean
lean --run src/Transpile.lean "$build/csharp/Generated.cs" Fixtures \
  Fixture.constant Fixture.huge Fixture.identity Fixture.successor \
  Fixture.add Fixture.sub Fixture.mul Fixture.div Fixture.mod \
  Fixture.explicitAdd Fixture.composed Fixture.letExample
lean --run tests/Oracle.lean "$build/expected.tsv"
cp tests/csharp/OracleCheck.csproj tests/csharp/Program.cs "$build/csharp/"
dotnet run --project "$build/csharp/OracleCheck.csproj" -- "$build/expected.tsv"

expect_rejection() {
  local declaration="$1"
  local diagnostic="$2"
  rm -f "$build/rejected.cs"
  if lean --run src/Transpile.lean "$build/rejected.cs" Fixtures "$declaration" > "$build/rejection-$declaration.log" 2>&1; then
    echo "Unexpected success: $declaration" >&2
    exit 1
  fi
  cat "$build/rejection-$declaration.log"
  grep -F "$diagnostic" "$build/rejection-$declaration.log"
  test ! -e "$build/rejected.cs"
  echo "PASS: rejected $declaration without producing C#."
}
expect_rejection Fixture.unsupportedType "unsupported parameter type or binder"
expect_rejection Fixture.unsupportedBranch "unsupported constant"
expect_rejection Fixture.customAddition "unsupported operator instance"
expect_rejection Fixture.composed "unsupported constant or forward dependency"
expect_rejection Fixture.missing "unknown declaration"
