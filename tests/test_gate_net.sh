#!/usr/bin/env bash
# The gate you push open (swing_gate.gd), between games: four copies of it on this computer, on tests/test_gate_row.json.
# Abe hosts; Ben is a demon who joined, hidden as a crate; Cal an angel who joined; Late comes in when it has all begun.
# What they do is in tests/gate_probe.gd. Every game prints what it saw the gates do, and it has to be the same everywhere,
# and the same for a real crate as for Ben.
#
# Usage: GODOT=/path/to/godot tests/test_gate_net.sh        (PORT=7777; RELAY=1 [RPORT=24699]: through a relay server on this computer)
#        LATE: how many tenths of a second one gate may be behind or ahead of the other on the way
export HH_ASYNC_BODIES=1
set -u
GODOT="${GODOT:-godot}"
OUT="$(mktemp -d)"
PORT="${PORT:-7777}"
LATE="${LATE:-2}"
cd "$(dirname "$0")/.."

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
timeout 150 "$GODOT" --headless -- $HOST_ARG $NET --any-copy --all-seen --name=Abe --autobot --gate-probe --autostart=3 --hide=36 --hunt=16 \
	--map=res://tests/test_gate_row.json --quit-after-round --roles=Abe:angel,Ben:demon,Cal:angel > "$OUT/host.log" 2>&1 &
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
	timeout 130 "$GODOT" --headless -- --join=$JOIN $NET --name=$n --autobot --gate-probe --quit-after-round $([ $n = Ben ] && echo --skills=possess,minion) > "$OUT/$n.log" 2>&1 &
	PIDS+=($!)
	sleep 0.5
done
# (once the first gate has been knocked open)
(for i in $(seq 160); do grep -q 'gate-probe: knocked' "$OUT/host.log" && break; sleep 0.5; done
	timeout 100 "$GODOT" --headless -- --join=$JOIN $NET --name=Late --autobot --gate-probe --quit-after-round > "$OUT/Late.log" 2>&1) &
PIDS+=($!)
wait "${PIDS[@]}"
[ -n "$RELAY_PID" ] && kill "$RELAY_PID" 2>/dev/null

fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }
# Two gates' ways, tenth of a second by tenth: as far open, never further apart than LATE tenths explain.
same() {   # who, one gate, the other, how much further open one may be
	grep -oE "gate-trace $2 .*" "$OUT/$1.log" | head -1 | tr -d '\r' > "$OUT/a"
	grep -oE "gate-trace $3 .*" "$OUT/$1.log" | head -1 | tr -d '\r' > "$OUT/b"
	cat "$OUT/a" "$OUT/b" | awk '
		{most[NR] = $4; n[NR] = NF - 5; for (i = 6; i <= NF; i++) way[NR, i - 6] = $i}
		END {
			for (i = 0; i < 60; i++) {
				b = i < n[2] ? way[2, i] : 0
				lo = 9; hi = -9
				for (j = i - '"$LATE"'; j <= i + '"$LATE"'; j++) {
					r = j < 0 || j >= n[1] ? 0 : way[1, j]; if (r < lo) lo = r; if (r > hi) hi = r
				}
				if (b < lo - '"$4"' || b > hi + '"$4"') late++
			}
			d = most[1] - most[2]; if (d < 0) d = -d
			printf "%.2f and %.2f open, %.1f s and %.1f s|%d", most[1], most[2], n[1] / 10, n[2] / 10, (NR == 2 && most[1] > 0.05 && d < '"$4"' && !late)
		}'
}
for who in host Ben Cal; do
	line=$(same $who real disguise 0.06)
	check "on $who's screen, a real crate and a disguise knocked into a gate open it alike (${line%|*})" "[ ${line#*|} = 1 ]"
	# (somebody who stands still may be drawn up to 5 cm from where they are)
	line=$(same $who real-behind disguise-behind 0.1)
	check "...and one standing behind it stops it alike (${line%|*})" "[ ${line#*|} = 1 ]"
	r=$(grep -oE 'gate-stirs real crate at .*' "$OUT/$who.log" | head -1 | awk '{print $5}' | tr -d '\r')
	d=$(grep -oE 'gate-stirs disguise crate at .*' "$OUT/$who.log" | head -1 | awk '{print $5}' | tr -d '\r')
	check "...neither gate stirs before its crate has got there (drawn at ${r:-?} and ${d:-?})" "awk 'BEGIN {d = ${d:-9} - ${r:-0}; exit !(d < 0.2 && d > -0.2)}'"
	line=$(same $who real decoy 0.06)
	check "...and so does his minion, with him nowhere near (${line%|*})" "[ ${line#*|} = 1 ]"
	check "...one that his minion walks into opens away from it" "grep -q 'gate-seen strolled way 1' '$OUT/$who.log' && ! grep -q 'gate-seen strolled way -1' '$OUT/$who.log'"
	check "...a gate a joined demon walks into opens away from him" "grep -q 'gate-seen walked way 1' '$OUT/$who.log'"
	check "...and comes back by itself" "grep -A99 'gate-seen walked way 1' '$OUT/$who.log' | grep -q 'gate-seen walked way 0'"
	check "...one that somebody asked for from 6 m off stays shut" "! grep -q 'gate-seen far' '$OUT/$who.log'"
	check "...and it opens again for a joined angel in the hunt" "[ $(grep -c 'gate-seen walked way 1' "$OUT/$who.log") -ge 2 ]"
done
check "Ben did ask" "grep -qE 'gate-probe: asking for one [5-9]' '$OUT/Ben.log'"
check "...and his minion was knocked with him far off" "grep -qE 'gate-probe: knocked the decoy, [0-9]{2}' '$OUT/host.log'"
check "...and walked through one, with him far off ($(grep -oE 'his minion (walks|got).*' "$OUT/Ben.log" | tr -d '\r' | tr '\n' ' '))" "grep -qE 'gate-probe: his minion walks, [0-9]{2}' '$OUT/Ben.log' && grep -qE 'gate-probe: his minion got to -[1-9]' '$OUT/Ben.log'"
check "Cal got through" "grep -q 'gate-probe: Cal is through' '$OUT/Cal.log'"
check "who comes later finds the gate that stands open as it stands ($(grep -oE 'gate-first .*' "$OUT/Late.log" | tr -d '\r'))" "grep -q 'gate-first held way -1 at -1.00' '$OUT/Late.log'"
check "...as everyone who was there does" "grep -q 'gate-seen held way -1' '$OUT/Cal.log' && ! grep -q 'gate-seen held way 0' '$OUT'/*.log"
check "the host blocked nothing" "! grep -qE 'host blocked: .*(too fast|floating|out of bounds)' '$OUT/host.log'"
check "no script errors" "! grep -q 'SCRIPT ERROR' '$OUT'/*.log"
if [ $fail = 0 ]; then echo "ALL PASSED (logs in $OUT)"; else echo "SOME FAILED (logs in $OUT)"; fi
exit $fail
