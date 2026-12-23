#!/usr/bin/env bash
# Online, the host moves out whoever is wedged between two things and pushing to get out (tests/test_wedged.gd has the
# rest): a joined angel put between two blocks sits still 12 s and is left alone, pushes and is out in about 6 s; and a
# game that only says it is stuck, out in the open, is not moved.
#
# Usage: GODOT=/path/to/godot tests/test_wedged_net.sh        (PORT=7777)
export HH_ASYNC_BODIES=1
set -u
GODOT="${GODOT:-godot}"
PORT="${PORT:-7777}"
cd "$(dirname "$0")/.."
OUT="$(mktemp -d)"
DIR="$OUT"; command -v cygpath >/dev/null 2>&1 && DIR="$(cygpath -m "$OUT")"
timeout 170 "$GODOT" --headless -s res://tests/wedge_bot.gd -- --part=host --dir="$DIR" --port=$PORT > "$OUT/host.log" 2>&1 &
for i in $(seq 80); do grep -q "host ready" "$OUT/host.log" 2>/dev/null && break; sleep 0.5; done
timeout 170 "$GODOT" --headless -s res://tests/wedge_bot.gd -- --part=joined --dir="$DIR" --port=$PORT > "$OUT/joined.log" 2>&1 &
wait
fails=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fails=$((fails+1)); fi; }
grep -h "^\[wedge\]\|wedged between" "$OUT"/*.log
check "wedged and not touching a key: left alone" "grep -q 'still: never moved' '$OUT/joined.log'"
check "wedged and pushing: the host moves it out" "grep -q 'push: moved after' '$OUT/joined.log' && grep -q 'Joe was wedged between things' '$OUT/host.log'"
check "...after about 6 s" "awk '/push: moved after/ {ok = (\$5 > 4.5 && \$5 < 10)} END {exit !ok}' '$OUT/joined.log'"
check "saying it is stuck, out in the open, moves nobody" "grep -q 'fibs: never moved' '$OUT/joined.log'"
check "no script errors" "! grep -q 'SCRIPT ERROR' '$OUT'/*.log"
if [ $fails -eq 0 ]; then echo "ALL PASSED"; else echo "FAILED (logs in $OUT)"; fi
[ $fails -eq 0 ]
