#!/usr/bin/env bash
# A stack of props hung in the air on the map comes down as the round starts, and lies in the same places on every
# screen, a Locked one too; one Fixed in place stays up, bumped or not (Ted, Dec 20). Three copies of the game on this computer: a host and two joined demons,
# one drawing few pictures a second, all standing still on tests/test_hung_stack.json but
# for one of the joined ones, who runs into a fixed crate. Each prints where the map's
# props ended up (--report-props), and they are compared.
#
# Usage: GODOT=/path/to/godot tests/test_stack_net.sh        (PORT=7777; RELAY=1: through a relay server on this computer)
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
	"$GODOT" --headless -s res://tests/run_relay.gd -- --port=$RPORT --quit-after=120 > "$OUT/relay.log" 2>&1 &
	RELAY_PID=$!
	sleep 2
	HOST_ARG="--host-relay"
	NET="--relay=127.0.0.1:$RPORT"
fi
"$GODOT" --headless -- $HOST_ARG $NET --any-copy --all-seen --name=Abe --autobot --still --autostart=3 --hide=16 --hunt=3 --report-props=12 \
	--map=res://tests/test_hung_stack.json --quit-after-round --roles=Abe:angel,Ben:demon,Cal:demon > "$OUT/host.log" 2>&1 &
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
	fps=144; [ $n = Cal ] && fps=25
	walk=""; [ $n = Ben ] && walk="--walk-into=13"   # (runs at the fixed crate for five seconds)
	[ $n = Cal ] && walk="--possess=10"   # (takes over the fixed crate 3 m up, and does nothing more)
	timeout 120 "$GODOT" --headless -- --join=$JOIN $NET --name=$n --autobot --still --fps=$fps $walk --report-props=12 --quit-after-round > "$OUT/$n.log" 2>&1 &
	PIDS+=($!)
	sleep 0.5
done
wait "${PIDS[@]}"
[ -n "$RELAY_PID" ] && kill "$RELAY_PID" 2>/dev/null

fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }
for who in host Ben Cal; do grep -oE 'prop-rest .*' "$OUT/$who.log" | tr -d '\r' > "$OUT/$who.rest"; done
grep . "$OUT/host.rest"
check "the host reported all 15 props" "[ $(wc -l < "$OUT/host.rest") = 15 ]"
# props 0-3, 4-6, 7-8: the three layers; 9: the barrel on top; 10: fixed; 11: a barrel on its own; 12: locked; 13: fixed, and 14 loose on it
check "every layer landed on the one below, upright" \
	"awk '\$2 < 9 {want = (\$2 < 4 ? 0 : (\$2 < 7 ? 0.9 : 1.8)); d = \$4 - want; if (d < -0.06 || d > 0.06 || \$7 < 0.99) bad = 1} END {exit bad}' '$OUT/host.rest'"
check "the fixed crate stayed up" "awk '\$2 == 10 && \$4 > 2.99 {ok = 1} END {exit !ok}' '$OUT/host.rest'"
check "the lone barrel and the locked crate fell" "awk '\$2 >= 11 && \$2 <= 12 && \$4 < 1.0 {n++} END {exit n != 2}' '$OUT/host.rest'"
check "Ben, who joined, ran into the fixed crate" "grep -q 'player [0-9]* shoved p13' '$OUT/host.log'"
check "...which stayed exactly where it was built, the crate on it too" \
	"awk '\$2 == 13 && \$3 == -1 && \$4 == 0.6 && \$5 == 6 {n++} \$2 == 14 && \$3 == -1 && \$4 > 1.49 && \$4 < 1.51 && \$5 == 6 {n++} END {exit n != 2}' '$OUT/host.rest'"
# (Ted, Dec 21: a demon in a fixed prop hangs there as the real one does, until they move. 3 m up for 8 s: longer than
# the host lets anybody else float)
check "Cal took over the fixed crate in mid-air and hangs there" "grep -q 'possessed-rest crate! 6.00 3.00 0.00' '$OUT/Cal.log'"
check "...and the host sees them there, and nobody noted for cheating" \
	"grep -q 'demon-rest crate! 6.00 3.00 0.00' '$OUT/host.log' && ! grep -q 'floating without flying' '$OUT/host.log'"
for who in Ben Cal; do
	far=$(paste -d' ' "$OUT/host.rest" "$OUT/$who.rest" | awk '{for (k = 3; k <= 5; k++) {d = $k - $(k + 9); if (d < 0) d = -d; if (d > m) m = d}} END {print m + 0}')
	check "$who sees every prop where the host does (furthest off: $far m)" \
		"[ $(wc -l < "$OUT/$who.rest") = 15 ] && awk 'BEGIN {exit !($far <= 0.05)}'"
done
check "no script errors" "! grep -q 'SCRIPT ERROR' '$OUT'/*.log"
if [ $fail = 0 ]; then echo "ALL PASSED"; else echo "SOME FAILED (logs in $OUT)"; fi
exit $fail
