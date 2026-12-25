#!/usr/bin/env bash
# Someone else's fall looks smooth on your screen (Ted, Dec 17: "There is a bit of skipping, as a demon falls").
# Three copies of the game on this computer: the host (an angel standing still, drawing 144 pictures a second like a
# fast PC), a demon that flies up and drops again and again (--drop-probe), and a joined demon standing still (drawing
# 40 a second, like a slow PC). The host and the joined demon both measure, on every drawn picture, how far the
# falling demon is drawn off a smooth fall (--watch-falls). The joined player's view comes the long way round (the
# demon's game -> the host -> them), like everyone's but the host's.
#
# Usage: GODOT=/path/to/godot tests/test_fall_net.sh        (PORT=7777; RELAY=1 [RPORT=24698]: through a relay server on this computer)
#        LIMIT_CM / RMS_CM change the limits.
# Before the fix (Dec 17) every fall was 26-59 cm off at its worst (rms 9-16); after, 1-2 cm, with the odd 5-7 cm
# frame on a busy PC (up to 14 cm seen while other suites ran; usually the first fall, while the clocks are still
# being matched): hence the limits. The rms is the sure sign: 9-16 cm before, under 2 after.
# (bodies built in the background, as in the real game: without it a headless game stands still for seconds on each new look)
export HH_ASYNC_BODIES=1
set -u
GODOT="${GODOT:-godot}"
OUT="$(mktemp -d)"
PORT="${PORT:-7777}"
LIMIT_CM="${LIMIT_CM:-20.0}"
RMS_CM="${RMS_CM:-2.0}"
cd "$(dirname "$0")/.."

HOST_ARG="--host"
NET="--port=$PORT"
JOIN="127.0.0.1"
RELAY_PID=""
if [ "${RELAY:-0}" = 1 ]; then
	RPORT="${RPORT:-24698}"
	"$GODOT" --headless -s res://tests/run_relay.gd -- --port=$RPORT --quit-after=120 > "$OUT/relay.log" 2>&1 &
	RELAY_PID=$!
	sleep 2
	HOST_ARG="--host-relay"
	NET="--relay=127.0.0.1:$RPORT"
fi
"$GODOT" --headless -- $HOST_ARG $NET --any-copy --all-seen --name=Abe --autobot --still --watch-falls --fps=144 --autostart=3 --hide=24 --hunt=4 \
	--quit-after-round --roles=Abe:angel,Ben:demon,Cal:demon > "$OUT/host.log" 2>&1 &
PIDS=($!)
sleep 3
if [ -n "$RELAY_PID" ]; then
	for i in $(seq 90); do
		JOIN=$(grep -m1 -oE '\[room\] code [A-Z0-9]{5}' "$OUT/host.log" | awk '{print $3}')
		[ -n "$JOIN" ] && break
		sleep 0.5
	done
fi
timeout 120 "$GODOT" --headless -- --join=$JOIN $NET --name=Ben --autobot --drop-probe --skills=possess,fly --quit-after-round > "$OUT/Ben.log" 2>&1 &
PIDS+=($!)
sleep 0.5
timeout 120 "$GODOT" --headless -- --join=$JOIN $NET --name=Cal --autobot --still --watch-falls --fps=40 --quit-after-round > "$OUT/Cal.log" 2>&1 &
PIDS+=($!)
wait "${PIDS[@]}"
[ -n "$RELAY_PID" ] && kill "$RELAY_PID" 2>/dev/null

fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }
drops=$(grep -c 'dropping from' "$OUT/Ben.log")
check "the demon dropped ($drops times)" "[ $drops -ge 3 ]"
for who in host Cal; do
	line=$(grep -m1 -oE 'fall-watch: .*' "$OUT/$who.log")
	echo "$who: ${line:-no report}"
	n=$(echo "$line" | awk '{print $2}')
	worst=$(echo "$line" | grep -oE 'worst [0-9.]+' | awk '{print $2}')
	rms=$(echo "$line" | grep -oE 'mean rms [0-9.]+' | awk '{print $3}')
	check "$who saw the falls (${n:-0})" "[ \"${n:-0}\" -ge 2 ]"
	check "$who saw them drawn smoothly (worst ${worst:-?} cm, limit $LIMIT_CM; rms ${rms:-?} cm, limit $RMS_CM)" \
		"awk 'BEGIN{exit !(${worst:-999} <= $LIMIT_CM && ${rms:-999} <= $RMS_CM)}'"
done
grep -h 'fall seen' "$OUT"/*.log | head -20
check "no script errors" "! grep -q 'SCRIPT ERROR' '$OUT'/*.log"
if [ $fail = 0 ]; then echo "ALL PASSED"; else echo "SOME FAILED (logs in $OUT)"; fi
exit $fail
