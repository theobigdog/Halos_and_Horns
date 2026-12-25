#!/usr/bin/env bash
# Water one wades in, over the network (water_deep.gd, water_ripples.gd; Dec 24). Three copies of the game on this computer, on
# tests/test_water_row.json: the host and a joined angel, and a joined demon who hides as one thing after another in water 40 cm
# deep (--shove-probe, as tests/test_shove_net.sh). The host shoves him and a real one the same way at the same moment. On every
# screen the two stir the water alike, nothing stirs it before it is shoved, and the host blocks nobody for wading.
# Nothing about ripples is sent: each game prints the ones it made itself (--ripple-log), as it dies
# away, so with how strong it got.
#
# Usage: GODOT=/path/to/godot tests/test_water_net.sh        (PORT=7777; RELAY=1 [RPORT=24699]: through a relay server on this computer)
export HH_ASYNC_BODIES=1
set -u
GODOT="${GODOT:-godot}"
OUT="$(mktemp -d)"
PORT="${PORT:-7777}"
cd "$(dirname "$0")/.."

PROBE="crate:8.3,restaurant/oven:8.3,restaurant/fridge_A:8.3,furniture/bed_double_A:8.3,furniture/couch:8.3,books:5.2,crate:5.2"
HOST_ARG="--host"
NET="--port=$PORT"
JOIN="127.0.0.1"
RELAY_PID=""
if [ "${RELAY:-0}" = 1 ]; then
	RPORT="${RPORT:-24699}"
	"$GODOT" --headless -s res://tests/run_relay.gd -- --port=$RPORT --quit-after=200 > "$OUT/relay.log" 2>&1 &
	RELAY_PID=$!
	sleep 2
	HOST_ARG="--host-relay"
	NET="--relay=127.0.0.1:$RPORT"
fi
"$GODOT" --headless -- $HOST_ARG $NET --any-copy --all-seen --name=Abe --autobot --ripple-log --shove-probe=$PROBE --autostart=3 --hide=32 --hunt=6 \
	--map=res://tests/test_water_row.json --quit-after-round --roles=Abe:angel,Ben:demon,Cal:angel > "$OUT/host.log" 2>&1 &
PIDS=($!)
sleep 3
if [ -n "$RELAY_PID" ]; then
	for i in $(seq 90); do
		JOIN=$(grep -m1 -oE '\[room\] code [A-Z0-9]{5}' "$OUT/host.log" | awk '{print $3}')
		[ -n "$JOIN" ] && break
		sleep 0.5
	done
fi
for n in Ben Cal; do
	timeout 120 "$GODOT" --headless -- --join=$JOIN $NET --name=$n --autobot --ripple-log --shove-probe=$PROBE --quit-after-round > "$OUT/$n.log" 2>&1 &
	PIDS+=($!)
	sleep 0.5
done
wait "${PIDS[@]}"
[ -n "$RELAY_PID" ] && kill "$RELAY_PID" 2>/dev/null

fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }
for who in Ben host Cal; do
	# (each kind is shoved once in this list, but the crate: its last shove is left out by its time)
	for t in restaurant/oven restaurant/fridge_A furniture/bed_double_A furniture/couch books; do
		line=$(grep -a '^ripple ' "$OUT/$who.log" | tr -d '\r' | awk -v t="$t" '
			$4 == t {n[$3]++; s[$3] += $5; if (!($3 in from)) from[$3] = $2; to[$3] = $2}
			END {
				r = n["real"] + 0; p = n["player"] + 0
				rs = s["real"] + 0; ps = s["player"] + 0
				late = from["player"] - from["real"]; if (late < 0) late = -late
				d = r - p; if (d < 0) d = -d
				e = rs - ps; if (e < 0) e = -e
				ok = r > 0 && p > 0 && d <= 1 + r * 0.1 && e < 0.15 + rs * 0.08 && late < 0.35
				printf "%s: the real one %d ripples, %.2f strong all told; the disguise %d, %.2f strong, %.2f s apart|%d", t, r, rs, p, ps, late, ok
			}')
		check "on $who's screen, ${line%|*}" "[ ${line#*|} = 1 ]"
	done
done
check "the host blocked nothing" "grep -q 'host blocked: \[\]' '$OUT/host.log'"
check "no script errors" "! grep -q 'SCRIPT ERROR\|SHADER ERROR' '$OUT'/*.log"
if [ $fail = 0 ]; then echo "ALL PASSED"; else echo "SOME FAILED (logs in $OUT)"; fi
exit $fail
