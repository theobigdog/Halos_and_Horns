#!/usr/bin/env bash
# The next round starting by itself (Ted, Dec 21), with three whole copies of the game: a host and two guests play three
# rounds. The host starts the first; after it the countdown runs out (10 s here) and the second starts on its own; after
# that everybody presses Ready and the third starts early. All three wear a random saved look each round, never the same
# twice running, and the host has it before the round starts.
#
# Usage: GODOT=/path/to/godot tests/test_next_round.sh        (PORT=7777; RELAY=1 [RPORT=24697]: through a relay server on this computer)
# (bodies built in the background, as in the real game: without it a headless game stands still for seconds on each new look)
export HH_ASYNC_BODIES=1
set -u
GODOT="${GODOT:-godot}"
OUT="$(mktemp -d)"
PORT="${PORT:-7777}"
cd "$(dirname "$0")/.."

HOST_ARG="--host"
NET="--port=$PORT"
JOIN="127.0.0.1"
RELAY_PID=""
if [ "${RELAY:-0}" = 1 ]; then
	RPORT="${RPORT:-24697}"
	"$GODOT" --headless -s res://tests/run_relay.gd -- --port=$RPORT --quit-after=240 > "$OUT/relay.log" 2>&1 &
	RELAY_PID=$!
	sleep 2
	HOST_ARG="--host-relay"
	NET="--relay=127.0.0.1:$RPORT"
fi
BOT="--autobot --still --random-looks --play-rounds=3 --ready-from=2 --quit-after-round"
timeout 240 "$GODOT" --headless -- $HOST_ARG $NET --any-copy --name=Abe $BOT --autostart=3 --hide=3 --hunt=4 --next-round=10 \
	--roles=Abe:angel,Ben:demon,Cal:demon > "$OUT/host.log" 2>&1 &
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
	timeout 240 "$GODOT" --headless -- --join=$JOIN $NET --name=$n $BOT > "$OUT/$n.log" 2>&1 &
	PIDS+=($!)
	sleep 0.5
done
wait "${PIDS[@]}"
[ -n "$RELAY_PID" ] && kill "$RELAY_PID" 2>/dev/null

fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }
count() { grep -c "$1" "$OUT/$2.log"; }
check "the host pressed Start once" "[ $(count 'BOT Abe: starting the round' host) = 1 ]"
check "three rounds were played" "[ $(count 'round started' host) = 3 ]"
check "the second started when the time was up" "[ $(count 'starts by itself (the time is up)' host) = 1 ]"
check "the third as soon as everyone was ready" "[ $(count 'starts by itself (everyone is ready)' host) = 1 ]"
check "...in that order" "grep 'starts by itself' '$OUT/host.log' | head -1 | grep -q 'time is up'"
for who in host Ben Cal; do
	check "$who saw both countdowns, from 10 s" "[ $(count 'next round in \(10\|9\) s' $who) = 2 ]"
	check "$who saw three rounds end" "[ $(count 'BOT .*: round over:' $who) = 3 ]"
	grep -oE 'round [0-9]: wearing .*' "$OUT/$who.log" | tr -d '\r' | awk '!seen[$2]++' > "$OUT/$who.wore"
	check "$who wore another saved look each round ($(awk '{printf "%s ", $4}' "$OUT/$who.wore"))" "awk '\$4 == was {bad = 1} {was = \$4} END {exit bad || NR != 3}' '$OUT/$who.wore'"
	name=$who; [ $who = host ] && name=Abe
	grep -oE "round [0-9]: host has $name in .*" "$OUT/host.log" | tr -d '\r' | awk '{print $1, $2, "wearing", $7}' > "$OUT/$who.told"
	check "...and the host had it when the round started" "cmp -s '$OUT/$who.wore' '$OUT/$who.told'"
	check "no script errors ($who)" "! grep -q 'SCRIPT ERROR' '$OUT/$who.log'"
done
if [ $fail = 0 ]; then echo "ALL PASSED"; else echo "SOME FAILED (logs in $OUT)"; fi
exit $fail
