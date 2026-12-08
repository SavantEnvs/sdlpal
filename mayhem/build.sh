#!/usr/bin/env bash
# mayhem/build.sh — builds the sdlpal fuzz harnesses and upstream's gtest suite.
#
# Upstream's own unix/Makefile compiles every project object (through mayhem/objs.mk, which
# includes it and only adds an `objs` target and the object list). Two object sets, told apart by
# the Makefile's INTER suffix: `.fuzz` (sanitizers + coverage, main() renamed so the harnesses can
# link the whole game) and `.test` (normal flags, -DUNIT_TEST, for ./unix/sdlpal-tests).
# Fuzzers land in mayhem/out/ (gitignored). Re-runnable and offline: make skips up-to-date
# objects; SDL3, ALSA and googletest come from the image's apt packages.
set -euo pipefail
shopt -s nullglob
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH

: "${SANITIZER_FLAGS=-fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer}"
: "${DEBUG_FLAGS:=-g -gdwarf-3}"
: "${CC:=clang}" ; : "${CXX:=clang++}" ; : "${LIB_FUZZING_ENGINE:=-fsanitize=fuzzer}"
: "${MAYHEM_JOBS:=$(nproc)}"
: "${COVERAGE_FLAGS=}"
: "${SRC:=$(cd "$(dirname "$0")/.." && pwd)}"
export SANITIZER_FLAGS DEBUG_FLAGS CC CXX LIB_FUZZING_ENGINE MAYHEM_JOBS COVERAGE_FLAGS

cd "$SRC"
OUT="$SRC/mayhem/out"
mkdir -p "$OUT"
GTEST=/usr/src/googletest/googletest
# GENERATED= : no git-revision header (needs the absent `scripts` submodule).
# USE_ALSA=1 : the ALSA MIDI backend (also compiles native_midi/native_midi_common.c).
# DEPFLAGS/POSTCOMPILE empty: no .d files left in the source tree.
MK=(make -C unix -f ../mayhem/objs.mk -j"$MAYHEM_JOBS" GENERATED= USE_ALSA=1 DEPFLAGS= POSTCOMPILE=
    CC="$CC" CXX="$CXX")

# 1) Sanitized + coverage-instrumented project objects. $DEBUG_FLAGS goes last so -gdwarf-3 wins.
FUZZ_CFLAGS="$SANITIZER_FLAGS -fsanitize=fuzzer-no-link $DEBUG_FLAGS -Dmain=sdlpal_main"
"${MK[@]}" INTER=.fuzz CCFLAGS="$FUZZ_CFLAGS" "CXXFLAGS=\$(CCFLAGS) -std=c++11 -DPAL_NO_LAUNCH_UI $DEBUG_FLAGS" objs
read -r -a OBJS <<< "$("${MK[@]}" -s INTER=.fuzz print-objs)"
OBJS=("${OBJS[@]/#/$SRC/unix/}")   # the list is relative to unix/

# 2) Harnesses: each linked against libFuzzer and against the standalone run-once driver.
INC=(-DUSE_SDL3=1 -D_GNU_SOURCE -I"$SRC" -I"$SRC/unix" -I"$SRC/sdl_compat" -I"$SRC/liboggvorbis/include"
     -I"$SRC/libopusfile/include" $(pkg-config --cflags sdl3))
LIBS=($(pkg-config --libs sdl3) -lGL -lasound -lstdc++ -lm -pthread)
$CXX $SANITIZER_FLAGS $DEBUG_FLAGS -c mayhem/lsan_off.cc -o "$OUT/lsan_off.o"
$CC $SANITIZER_FLAGS $DEBUG_FLAGS -c "$STANDALONE_FUZZ_MAIN" -o "$OUT/standalone_main.o"
for h in mayhem/harnesses/fuzz_*.c mayhem/harnesses/fuzz_*.cpp; do
  name=$(basename "${h%.*}")
  case "$h" in
    *.cpp) $CXX $SANITIZER_FLAGS -fsanitize=fuzzer-no-link $DEBUG_FLAGS -std=c++11 "${INC[@]}" -c "$h" -o "$OUT/$name.o" ;;
    *)     $CC  $SANITIZER_FLAGS -fsanitize=fuzzer-no-link $DEBUG_FLAGS -std=gnu99 "${INC[@]}" -c "$h" -o "$OUT/$name.o" ;;
  esac
  $CXX $SANITIZER_FLAGS $DEBUG_FLAGS $LIB_FUZZING_ENGINE "$OUT/$name.o" "${OBJS[@]}" "$OUT/lsan_off.o" \
    "${LIBS[@]}" -o "$OUT/$name"
  $CXX $SANITIZER_FLAGS -fsanitize=fuzzer-no-link $DEBUG_FLAGS "$OUT/standalone_main.o" "$OUT/$name.o" "${OBJS[@]}" \
    "$OUT/lsan_off.o" "${LIBS[@]}" -o "$OUT/$name-standalone"
done

# 2b) File-input drivers (main(argv[1]), one process per input) for code paths that exit() or
#     crash on most inputs; instrumented the same way, no libFuzzer runtime.
for h in mayhem/harnesses/file_*.c mayhem/harnesses/file_*.cpp; do
  name=$(basename "${h%.*}")
  case "$h" in
    *.cpp) $CXX $SANITIZER_FLAGS -fsanitize=fuzzer-no-link $DEBUG_FLAGS -std=c++11 "${INC[@]}" -c "$h" -o "$OUT/$name.o" ;;
    *)     $CC  $SANITIZER_FLAGS -fsanitize=fuzzer-no-link $DEBUG_FLAGS -std=gnu99 "${INC[@]}" -c "$h" -o "$OUT/$name.o" ;;
  esac
  $CXX $SANITIZER_FLAGS -fsanitize=fuzzer-no-link $DEBUG_FLAGS "$OUT/$name.o" "${OBJS[@]}" "$OUT/lsan_off.o" \
    "${LIBS[@]}" -o "$OUT/$name"
done

# 3) Upstream's gtest suite (tests/*.cpp) with normal flags — exactly upstream's `make check`
#    configuration (TEST_CCFLAGS), against distro googletest (C++14 needed by its headers).
"${MK[@]}" INTER=.test GTEST_DIR="$GTEST" TEST_CCFLAGS="-I. -I.. -DUNIT_TEST=1 -isystem $GTEST/include $COVERAGE_FLAGS" \
  "CXXFLAGS=\$(CCFLAGS) -std=c++14 -DPAL_NO_LAUNCH_UI" "LDFLAGS=\$(shell pkg-config --libs sdl3) -lasound -lstdc++ -lm -lGL -pthread $COVERAGE_FLAGS" \
  ./sdlpal-tests
