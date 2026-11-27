#!/usr/bin/env bash
# build.sh -- assemble the whole game into build/trivia.exe with ARMIPS.
#
#   ./build.sh          build
#   ./build.sh run      build, then launch PCSX-Redux on the result
#
# Needs `armips` on your PATH, or set ARMIPS=/path/to/armips.
# For `run`, needs `pcsx-redux` on your PATH, or set PCSX_REDUX=/path/to/it.
set -euo pipefail

cd "$(dirname "$0")"                 # always build from the project root

ARMIPS="${ARMIPS:-armips}"
OUT="build/trivia.exe"

if ! command -v "$ARMIPS" >/dev/null 2>&1; then
    echo "error: armips not found. Install it (https://github.com/Kingcom/armips)" >&2
    echo "       and put it on your PATH, or run: ARMIPS=/path/to/armips ./build.sh" >&2
    exit 1
fi

mkdir -p build
rm -f "$OUT"

# -sym writes a symbol file (label -> address), handy when debugging.
# -erroronwarning: treat warnings as errors so nobody commits a shaky build.
"$ARMIPS" main.asm -sym build/trivia.sym -erroronwarning

# Sanity checks on the output.
if [ "$(head -c 8 "$OUT")" != "PS-X EXE" ]; then
    echo "error: $OUT does not start with the PS-X EXE magic" >&2
    exit 1
fi
size=$(wc -c < "$OUT" | tr -d ' ')
if [ $((size % 2048)) -ne 0 ]; then
    echo "error: $OUT is $size bytes, not a multiple of 2048" >&2
    exit 1
fi
echo "built $OUT ($size bytes)"

if [ "${1:-}" = "run" ]; then
    REDUX="${PCSX_REDUX:-pcsx-redux}"
    if ! command -v "$REDUX" >/dev/null 2>&1; then
        mac_app="/Applications/PCSX-Redux.app/Contents/MacOS/PCSX-Redux"
        if [ -x "$mac_app" ]; then REDUX="$mac_app"; else
            echo "error: PCSX-Redux not found; set PCSX_REDUX=/path/to/pcsx-redux" >&2
            echo "       or open $OUT from PCSX-Redux's File menu." >&2
            exit 1
        fi
    fi
    # -loadexe: side-load our EXE   -run: start right away
    # -stdout:  also print the TTY (our debug text) in this terminal
    exec "$REDUX" -loadexe "$OUT" -run -stdout
fi
