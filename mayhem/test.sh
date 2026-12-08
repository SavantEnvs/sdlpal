#!/usr/bin/env bash
# mayhem/test.sh — runs upstream's own gtest suite (tests/*.cpp: RLE sprite blitting against
# golden bitmaps, PAL_swprintf formatting, PAL_UnescapeText), built by mayhem/build.sh with the
# project's normal flags as unix/sdlpal-tests, and reports CTRF counts from gtest's XML output.
set -uo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH
: "${MAYHEM_JOBS:=$(nproc)}"
: "${SRC:=$(cd "$(dirname "$0")/.." && pwd)}"
cd "$SRC"

emit_ctrf() {
  local tool="$1" passed="$2" failed="$3" skipped="${4:-0}" pending="${5:-0}" other="${6:-0}"
  local tests=$(( passed + failed + skipped + pending + other ))
  cat > "${CTRF_REPORT:-$SRC/ctrf-report.json}" <<JSON
{
  "results": {
    "tool": { "name": "$tool" },
    "summary": {
      "tests": $tests,
      "passed": $passed,
      "failed": $failed,
      "pending": $pending,
      "skipped": $skipped,
      "other": $other
    }
  }
}
JSON
  printf 'CTRF {"results":{"tool":{"name":"%s"},"summary":{"tests":%d,"passed":%d,"failed":%d,"pending":%d,"skipped":%d,"other":%d}}}\n' \
    "$tool" "$tests" "$passed" "$failed" "$pending" "$skipped" "$other"
  [ "$failed" -eq 0 ]
}

RUNNER="$SRC/unix/sdlpal-tests"
if [ ! -x "$RUNNER" ]; then
  echo "test.sh: $RUNNER missing — mayhem/build.sh should have built it" >&2
  emit_ctrf gtest 0 1 0
  exit 1
fi

# Upstream's suite declares 8 tests; anything fewer reported (e.g. a binary that exits without
# running them) counts the missing ones as failed.
EXPECTED=8
XML="$(mktemp -d)/gtest.xml"
(cd "$SRC/unix" && SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy "$RUNNER" --gtest_output="xml:$XML")
rc=$?
tests=0 failures=0 skipped=0
if [ -s "$XML" ]; then
  line=$(grep -m1 '<testsuites ' "$XML")
  tests=$(sed -n 's/.* tests="\([0-9]*\)".*/\1/p' <<< "$line")
  failures=$(sed -n 's/.* failures="\([0-9]*\)".*/\1/p' <<< "$line")
  errors=$(sed -n 's/.* errors="\([0-9]*\)".*/\1/p' <<< "$line")
  skipped=$(sed -n 's/.* skipped="\([0-9]*\)".*/\1/p' <<< "$line")
  : "${tests:=0}" "${failures:=0}" "${errors:=0}" "${skipped:=0}"
  failures=$(( failures + errors ))
fi
passed=$(( tests - failures - skipped ))
[ "$passed" -lt 0 ] && passed=0
missing=$(( EXPECTED - tests )); [ "$missing" -lt 0 ] && missing=0
failed=$(( failures + missing ))
[ "$rc" -ne 0 ] && [ "$failed" -eq 0 ] && failed=1
emit_ctrf gtest "$passed" "$failed" "$skipped"
