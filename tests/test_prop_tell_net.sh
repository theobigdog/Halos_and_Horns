#!/usr/bin/env bash
# A prop knocked onto or into a disguised demon ends just as it does on or against the real prop, on every screen (Dec 26: it
# fell through him, and rested on a real one). Three copies of the game on this computer, on tests/test_tell_row.json: Abe
# hosts, Ben is a demon who joined, hidden as a barrel, and Cal an angel who joined. What happens is in tests/tell_probe.gd:
# a crate knocked onto each barrel, the barrels shoved out from under them, a crate knocked into each; then Ben takes over a
# barrel a crate lies on, and walks off from under it. Every game prints how it saw each of them go.
#
# Usage: GODOT=/path/to/godot tests/test_prop_tell_net.sh        (PORT=7777; RELAY=1 [RPORT=24699]: through a relay server on this computer)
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
	RPORT="${RPORT:-24699}"
	"$GODOT" --headless -s res://tests/run_relay.gd -- --port=$RPORT --quit-after=200 > "$OUT/relay.log" 2>&1 &
	RELAY_PID=$!
	sleep 2
	HOST_ARG="--host-relay"
	NET="--relay=127.0.0.1:$RPORT"
fi
timeout 150 "$GODOT" --headless -- $HOST_ARG $NET --any-copy --all-seen --name=Abe --autobot --tell-probe --autostart=3 --hide=42 --hunt=4 \
	--map=res://tests/test_tell_row.json --quit-after-round --roles=Abe:angel,Ben:demon,Cal:angel > "$OUT/host.log" 2>&1 &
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
	timeout 130 "$GODOT" --headless -- --join=$JOIN $NET --name=$n --autobot --tell-probe --quit-after-round > "$OUT/$n.log" 2>&1 &
	PIDS+=($!)
	sleep 0.5
done
wait "${PIDS[@]}"
[ -n "$RELAY_PID" ] && kill "$RELAY_PID" 2>/dev/null

fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }
for who in host Ben Cal; do grep -oE 'tell-seen .*' "$OUT/$who.log" | tr -d '\r' > "$OUT/$who.seen"; done
seen() { grep "^tell-seen $2 $3 $4 " "$OUT/$1.seen" | head -1; }
# (fields: 6 7 8 how far it went, 10 how high, 12 for how long, 14 how far over, 16 17 18 where it ended)
same() {   # who, what, which: the real one and the one with the disguise
	printf '%s\n%s\n' "$(seen $1 $2 real $3)" "$(seen $1 $2 disguise $3)" | awk '
		function off(i) {return a[1, i] > a[2, i] ? a[1, i] - a[2, i] : a[2, i] - a[1, i]}
		{for (i = 1; i <= NF; i++) a[NR, i] = $i; if (NF > 17) n++}
		END {printf "%.2f m on, %.2f up, %.1f s, %d over; disguise %.2f on, %.2f up, %.1f s, %d over|%d", a[1, 6], a[1, 7], a[1, 12], a[1, 14], a[2, 6], a[2, 7], a[2, 12], a[2, 14],
				(n == 2 && off(6) < 0.12 && off(7) < 0.08 && off(8) < 0.12 && off(10) < 0.12 && off(12) < 0.6 && off(14) < 8)}'
}
for who in host Ben Cal; do
	for what in "onto:a crate knocked up onto each barrel" "off:each barrel shoved out from under it" "into:a crate knocked into each barrel"; do
		for which in crate barrel; do
			line=$(same $who ${what%%:*} $which)
			check "on $who's screen, ${what#*:}: the $which goes alike (${line%|*})" "[ ${line#*|} = 1 ]"
		done
	done
	check "...the crate did come to lie on the disguise" "seen $who onto disguise crate | awk '{ok = \$7 > 0.8} END {exit !ok}'"
	check "...and came down as he went" "seen $who off disguise crate | awk '{ok = \$7 < -0.8} END {exit !ok}'"
	check "...one on a barrel he takes over stays up ($(seen $who up map crate | awk '{print $7}') m)" "seen $who up map crate | awk '{ok = NF > 17 && \$7 > -0.03 && \$17 > 1.3} END {exit !ok}'"
	check "...and is down once he has walked off from under it ($(seen $who left map crate | awk '{print $7}') m)" "seen $who left map crate | awk '{ok = \$7 < -0.95 && \$17 < 0.5} END {exit !ok}'"
done
check "he did walk off" "seen host left map barrel | awk '{ok = \$8 < -2} END {exit !ok}'"
# (the last each game saw of every one of them: in the same place on all three)
for it in "onto real crate" "onto disguise crate" "off real crate" "off disguise crate" "off real barrel" "off disguise barrel" "into real crate" "into disguise crate" "into real barrel" "into disguise barrel" "left map crate"; do
	far=$(for who in host Ben Cal; do seen $who $it; done | awk '
		NF > 17 {n++; for (i = 16; i <= 18; i++) {if (n == 1 || $i < lo[i]) lo[i] = $i; if (n == 1 || $i > hi[i]) hi[i] = $i}}
		END {for (i = 16; i <= 18; i++) if (hi[i] - lo[i] > d) d = hi[i] - lo[i]; printf "%.3f", (n == 3 ? d : 99)}')
	check "$it: in the same place on all three screens ($far m apart at most)" "awk 'BEGIN {exit !($far < 0.06)}'"
done
check "the host blocked nothing" "grep -q 'host blocked: \[\]' '$OUT/host.log' && ! grep -qE 'host blocked: .*[a-z]{3}' '$OUT/host.log'"
check "no script errors" "! grep -q 'SCRIPT ERROR' '$OUT'/*.log"
if [ $fail = 0 ]; then echo "ALL PASSED (logs in $OUT)"; else echo "SOME FAILED (logs in $OUT)"; fi
exit $fail
