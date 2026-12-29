#!/usr/bin/env bash
# Online, the host moves out whoever is wedged between two things and pushing to get out (tests/test_wedged.gd has the
# rest): a joined angel put between two blocks sits still 12 s and is left alone, pushes and is out in about 6 s; and a
# game that only says it is stuck, out in the open, is not moved. Then a fridge, and a demon who looks like one (over the network: the host), is
# shoved at that angel while they walk against a wall: neither presses them into it nor lifts them, and it comes to lie at the same place.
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
for what in fridge disguise; do
	check "$what shoved at somebody by a wall: not pressed into it, nor lifted" "awk '/\[wedge\] $what: into/ {ok = (\$4 < 0.012 && \$6 < 0.1)} END {exit !ok}' '$OUT/joined.log'"
done
Z="$(cat "$OUT/joined.log" "$OUT/host.log" | tr -d '\r' | awk '/ fridge: into/ {a = $NF} / disguise: into/ {b = $NF} / fridge: the host/ {c = $9; e = $NF} / disguise: the host/ {d = $9; f = $NF} END {print a + 0, b + 0, c + 0, d + 0, e + 0, f + 0}')"
check "...the host has them where they are, both times" "echo $Z | awk '{exit !(\$1 > 8 && (\$1 - \$3) ^ 2 < 0.0025 && (\$2 - \$4) ^ 2 < 0.0025)}'"
check "...and the demon came to lie where the fridge did" "echo $Z | awk '{exit !(\$5 > 8 && (\$5 - \$6) ^ 2 < 0.0025)}'"
check "no script errors" "! grep -q 'SCRIPT ERROR' '$OUT'/*.log"
if [ $fails -eq 0 ]; then echo "ALL PASSED"; else echo "FAILED (logs in $OUT)"; fi
[ $fails -eq 0 ]
