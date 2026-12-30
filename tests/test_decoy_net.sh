#!/usr/bin/env bash
# A decoy that looks like a prop goes with a shove as the prop does, a door takes no notice of an invisible demon, and who lies
# on somebody disguised comes down as a prop would when they move off: on every screen (Dec 26: the decoy didn't budge, the door
# stopped in front of nobody, and he was carried off and tipped over). A decoy that walks into something shoves it as whoever sent it
# out does, and a heavy disguise shoved into something gives that as hard a push as the real thing. It sets off the plate it walks over. Sent to
# the foot of a wall it stands beside that, not in it nor under the floor (Dec 30). Three copies of the game on this computer, on
# tests/test_decoy_row.json: Abe hosts and is a demon, Ben is a demon who joined, and Cal an angel who joined. What happens is in
# tests/decoy_probe.gd. Every game prints how it saw each of them go.
#
# Usage: GODOT=/path/to/godot tests/test_decoy_net.sh        (PORT=7777; RELAY=1 [RPORT=24699]: through a relay server on this computer)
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
	"$GODOT" --headless -s res://tests/run_relay.gd -- --port=$RPORT --quit-after=240 > "$OUT/relay.log" 2>&1 &
	RELAY_PID=$!
	sleep 2
	HOST_ARG="--host-relay"
	NET="--relay=127.0.0.1:$RPORT"
fi
timeout 196 "$GODOT" --headless -- $HOST_ARG $NET --any-copy --all-seen --name=Abe --autobot --decoy-probe --autostart=3 --hide=8 --hunt=74 --skills=possess,minion \
	--map=res://tests/test_decoy_row.json --quit-after-round --roles=Abe:demon,Ben:demon,Cal:angel > "$OUT/host.log" 2>&1 &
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
	timeout 176 "$GODOT" --headless -- --join=$JOIN $NET --name=$n --autobot --decoy-probe --quit-after-round $([ $n = Ben ] && echo --skills=possess,minion) > "$OUT/$n.log" 2>&1 &
	PIDS+=($!)
	sleep 0.5
done
wait "${PIDS[@]}"
[ -n "$RELAY_PID" ] && kill "$RELAY_PID" 2>/dev/null

fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }
for who in host Ben Cal; do grep -oE '(decoy|door)-(seen|moved) .*' "$OUT/$who.log" | tr -d '\r' > "$OUT/$who.seen"; done
seen() { grep "^decoy-seen $2 $3 $4 " "$OUT/$1.seen" | head -1; }
# (fields: 6 7 8 how far it went, 10 how high, 12 for how long, 14 how far over, 16 17 18 where it ended)
same() {   # who, what, which[, whose instead of the disguise's, m that may be between them]: the real one and the disguise
	printf '%s\n%s\n' "$(seen $1 $2 real $3)" "$(seen $1 $2 ${4:-disguise} $3)" | awk -v near=${5:-0.12} '
		function off(i) {return a[1, i] > a[2, i] ? a[1, i] - a[2, i] : a[2, i] - a[1, i]}
		{for (i = 1; i <= NF; i++) a[NR, i] = $i; if (NF > 17) n++}
		END {printf "%.2f m on, %.2f up, %.1f s, %d over; disguise %.2f on, %.2f up, %.1f s, %d over|%d", a[1, 6], a[1, 7], a[1, 12], a[1, 14], a[2, 6], a[2, 7], a[2, 12], a[2, 14],
				(n == 2 && off(6) < near && off(7) < 0.08 && off(8) < near && off(10) < 0.12 && off(12) < 0.6 && off(14) < 8)}'
}
for who in host Ben Cal; do
	for what in "into barrel:a crate knocked into the barrel and into Ben's decoy, the barrel" "into crate:...the crate" "host barrel:shoved by the host, the barrel and Ben's decoy" \
			"host crate:...the crate and Abe's decoy" "angel barrel:shoved by the angel who joined, the barrel and Ben's decoy" "angel crate:...the crate and Abe's decoy" \
			"lies crate:he slides out from under a real crate, and from under Ben as one"; do
		line=$(same $who ${what%%:*})
		check "on $who's screen, ${what#*:} go alike (${line%|*})" "[ ${line#*|} = 1 ]"
	done
	check "...and they did go" "seen $who host real barrel | awk '{ok = \$6 > 0.8} END {exit !ok}' && seen $who angel real crate | awk '{ok = \$6 > 0.8} END {exit !ok}' && seen $who lies real crate | awk '{ok = \$7 < -0.9} END {exit !ok}'"
	# (walking is by each game's own steps: a step sooner or later, and it meets what it runs into a little otherwise. How far Ben and
	# his decoy get is not compared: on top of books that slide off he tips over their edge by himself, tipping.gd, and it doesn't)
	for what in "Abe:Abe, a crate, and his decoy walk into a crate each, they" "crate:...and the two crates" "books:Ben, a barrel, and his decoy walk into books: the books"; do
		line=$(same $who walk ${what%%:*} disguise 0.25)
		check "on $who's screen, ${what#*:} go alike (${line%|*})" "[ ${line#*|} = 1 ]"
	done
	for one in Abe Ben decoy; do
		for what in oven crate; do
			line=$(same $who pass $what $one)
			check "on $who's screen, $what: an oven shoved into a crate, and $([ $one = decoy ] && echo "Ben's decoy" || echo $one) as one: go alike (${line%|*})" "[ ${line#*|} = 1 ]"
		done
	done
	line=$(same $who own books disguise 0.25)
	check "on $who's screen, Abe's decoy walks into books and Ben's into Ben, who looks like some: they go alike (${line%|*})" "[ ${line#*|} = 1 ]"
	check "...and they did go" "seen $who walk real crate | awk '{ok = \$6 > 0.25} END {exit !ok}' && seen $who walk real books | awk '{ok = \$6 > 1.0} END {exit !ok}' && seen $who pass real crate | awk '{ok = \$6 > 1.9} END {exit !ok}' && seen $who own real books | awk '{ok = \$6 > 1.0} END {exit !ok}'"
	for one in Ben Abe; do
		line=$(printf '%s\n%s\n' "$(seen $who edge real Ben)" "$(seen $who edge disguise $one)" | awk '{for (i = 1; i <= NF; i++) a[NR, i] = $i; if (NF > 17) n++}
			END {x = a[1, 6] - a[2, 6]; y = a[1, 7] - a[2, 7]; o = a[1, 14] - a[2, 14]; printf "he %.2f m on, %.2f up, %d over; it %.2f, %.2f, %d|%d", a[1, 6], a[1, 7], a[1, 14], a[2, 6], a[2, 7], a[2, 14], (n == 2 && a[1, 7] < -0.7 && x < 0.2 && x > -0.2 && y < 0.05 && y > -0.05 && o < 8 && o > -8)}')
		check "on $who's screen, $one's decoy stops with its middle past an edge, and goes down as Ben does there (${line%|*})" "[ ${line#*|} = 1 ]"
	done
	for one in Abe Ben; do
		line=$(grep -oE "foot-seen $one .*" "$OUT/$who.log" | tr -d '\r' | awk '{printf "%.2f m up at the lowest, %.2f m into the wall|%d", $4, $6, ($4 > -0.02 && $6 < 0.012 && $6 > -1.0 && $12 > 60)}')
		check "on $who's screen, $one's decoy, a bench sent to the foot of a wall, stands on the floor and not in the wall (${line%|*})" "[ ${line#*|} = 1 ]"
	done
	line=$(grep -oE 'plates-seen .*' "$OUT/$who.log" | tr -d '\r' | tr '\n' ' ')
	check "on $who's screen, Abe's decoy and Ben's each set off the plate they walk over, once ($line)" "[ \"$line\" = \"plates-seen before Abe's 0 Ben's 0 plates-seen after Abe's 1 Ben's 1 \" ]"
	for what in shuts opens; do
		line=$(grep "^door-seen $what " "$OUT/$who.seen" | awk '{printf "%s%s %d%% after %.2f s, solid: %s", (NR > 1 ? ", " : ""), $3, $5 * 100 + 0.5, $7, $9; e[NR] = $5; t[NR] = $7; s[NR] = $9}
			END {ok = NR == 3 && (e[1] < 0.001 || e[1] > 0.999); for (i = 2; i <= 3; i++) {d = t[i] - t[1]; ok = ok && e[i] == e[1] && s[i] == s[1] && d < 0.2 && d > -0.2}; printf "|%d", ok}')
		check "on $who's screen, a door that $what goes the same with nobody in it and with an invisible demon (${line%|*})" "[ ${line#*|} = 1 ]"
	done
done
for who in host Ben; do
	for what in shuts opens; do
		moved=$(grep "^door-moved $what " "$OUT/$who.seen" | awk '{print $3}')
		check "...and doesn't move $who's own ($what: ${moved:-?} m)" "awk 'BEGIN {exit !(${moved:-9} < 0.06)}'"
	done
done
for what in shuts:closes opens:opens; do   # (which of its creaks is a door's own, each game works out by itself: door_leaf.gd _mine)
	says=$(for who in host Ben Cal; do grep "^door-seen ${what%:*} " "$OUT/$who.seen" | awk '{printf "%s ", $11} END {print ""}'; done | sort -u)
	check "each door that ${what%:*} creaks the same on every screen ($says)" "[ $(wc -l <<< "$says") = 1 ] && [ $(grep -oE "door_wood_${what#*:}_[a-z]" <<< "$says" | wc -l) = 3 ]"
done
# (the last each game saw of every one of them: in the same place on all three)
for it in "into disguise barrel" "host real barrel" "host disguise barrel" "host real crate" "host disguise crate" "angel real barrel" "angel disguise barrel" "angel real crate" "angel disguise crate" "lies disguise crate" \
		"walk real crate" "walk disguise crate" "walk real books" "walk disguise books" "walk disguise Abe" "walk disguise Ben" "pass real crate" "pass Abe crate" "pass Ben crate" "pass decoy crate" \
		"pass Ben oven" "pass decoy oven" "own real books" "own disguise books" "edge disguise Ben" "edge disguise Abe"; do
	far=$(for who in host Ben Cal; do seen $who $it; done | awk '
		NF > 17 {n++; for (i = 16; i <= 18; i++) {if (n == 1 || $i < lo[i]) lo[i] = $i; if (n == 1 || $i > hi[i]) hi[i] = $i}}
		END {for (i = 16; i <= 18; i++) if (hi[i] - lo[i] > d) d = hi[i] - lo[i]; printf "%.3f", (n == 3 ? d : 99)}')
	check "$it: in the same place on all three screens ($far m apart at most)" "awk 'BEGIN {exit !($far < 0.06)}'"
done
for one in Abe Ben; do
	far=$(for who in host Ben Cal; do grep -oE "foot-seen $one .*" "$OUT/$who.log" | tr -d '\r'; done | awk '{n++; for (i = 8; i <= 10; i++) {if (n == 1 || $i < lo[i]) lo[i] = $i; if (n == 1 || $i > hi[i]) hi[i] = $i}}
		END {for (i = 8; i <= 10; i++) if (hi[i] - lo[i] > d) d = hi[i] - lo[i]; printf "%.3f", (n == 3 ? d : 99)}')
	check "...$one's at the wall: in the same place on all three screens ($far m apart at most)" "awk 'BEGIN {exit !($far < 0.06)}'"
done
check "the host blocked nothing" "grep -q 'host blocked: \[\]' '$OUT/host.log' && ! grep -qE 'host blocked: .*[a-z]{3}' '$OUT/host.log'"
check "no script errors" "! grep -q 'SCRIPT ERROR' '$OUT'/*.log"
if [ $fail = 0 ]; then echo "ALL PASSED (logs in $OUT)"; else echo "SOME FAILED (logs in $OUT)"; fi
exit $fail
