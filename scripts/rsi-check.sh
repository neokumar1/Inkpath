#!/bin/bash
# Measures this version of Inkpath for rsi-log.md, in about a minute. Quit nothing: it uses its own copy with made-up days.
#
#     scripts/rsi-check.sh [folder with the light prints of another version, to compare with]
set -euo pipefail
cd "$(dirname "$0")/.."
out=build/rsi
rm -rf "$out"; mkdir -p "$out"

scripts/swift.sh build -c release --product InkpathRender >"$out/build.log" 2>&1
TRY=1 scripts/bundle.sh >>"$out/build.log" 2>&1
scripts/test.sh >"$out/tests.log" 2>&1 && tests=passed || tests=FAILED
echo "tests      $tests: $(grep -oE 'Test run with [0-9]+' "$out/tests.log" | awk '{ n += $4 } END { print n }')"

.build/release/InkpathRender looks "$out/looks" >/dev/null
[[ -z ${1:-} ]] || echo "prints     $(for f in "$1"/{ink,night,contour}-*.png; do cmp -s "$f" "$out/looks/$(basename "$f")" && echo same || echo CHANGED; done | sort | uniq -c | xargs)"
echo "app        $(du -sk "build/Inkpath Try.app" | cut -f1) KB"

.build/release/InkpathRender days "$out/days" >/dev/null
pid=
trap 'kill $pid 2>/dev/null' EXIT
start() { INKPATH_DAYS="$PWD/$out/days" "build/Inkpath Try.app/Contents/MacOS/Inkpath" >/dev/null 2>&1 & pid=$!; }
# The first start counts the days. After that no stamp may arrive, or it would be measured too.
start; sleep 4; kill $pid; wait $pid 2>/dev/null || true
[[ ! -f $out/days/Album.json ]] || sed -i '' 's/"isSeen" : false/"isSeen" : true/' "$out/days/Album.json"
start
seconds() { ps -o cputime= -p $pid | awk -F'[:.]' '{ print $1 * 60 + $2 + $3 / 100 }'; }
sleep 8
echo "to open    $(seconds) s of work until the window is calm"
echo "memory     $(footprint -p $pid 2>/dev/null | grep -oE 'Footprint: [0-9.]+ [KMG]B' | head -1 | cut -d' ' -f2-) with the window open"
# The calmest of five looks, because someone may be using this Mac and moving the pointer.
for _ in 1 2 3 4 5; do a=$(seconds); sleep 2; b=$(seconds); echo "$a $b"; done | awk 'BEGIN { min = 999 } { p = ($2 - $1) / 2 * 100; if (p < min) min = p } END { printf "at rest    %.1f%% CPU\n", min }'
