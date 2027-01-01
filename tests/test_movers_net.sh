#!/usr/bin/env bash
# The conveyor belt and the big wheel (rides.gd), between games: four copies of it on this computer, on tests/test_movers_row.json.
# Abe hosts; Ben is a demon who joined and becomes one of two crates on the belt; Cal an angel who joined and rides through the hatch;
# Late comes in when the lever has been pulled twice. Everybody's own clock is off by a second or so. What they do is in
# tests/movers_probe.gd. On every screen Ben is where his crate was behind the real one, whatever the belt did; the belt and the wheel are at
# the same place; the host refuses nothing till the two angels cheat, and then does.
#
# Usage: GODOT=/path/to/godot tests/test_movers_net.sh        (PORT=7777; RELAY=1 [RPORT=24699]: through a relay server on this computer)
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
timeout 150 "$GODOT" --headless -- $HOST_ARG $NET --any-copy --all-seen --name=Abe --autobot --movers-probe --clock-off=0.4 --autostart=3 --hide=11 --hunt=47 \
	--map=res://tests/test_movers_row.json --quit-after-round --roles=Abe:angel,Ben:demon,Cal:angel > "$OUT/host.log" 2>&1 &
PIDS=($!)
sleep 3
if [ -n "$RELAY_PID" ]; then
	for i in $(seq 90); do
		JOIN=$(grep -m1 -oE '\[room\] code [A-Z0-9]{5}' "$OUT/host.log" | awk '{print $3}')
		[ -n "$JOIN" ] && break
		sleep 0.5
	done
fi
off=1.7
for n in Ben Cal; do
	timeout 130 "$GODOT" --headless -- --join=$JOIN $NET --name=$n --autobot --movers-probe --clock-off=$off --quit-after-round $([ $n = Ben ] && echo --skills=possess,minion) > "$OUT/$n.log" 2>&1 &
	PIDS+=($!)
	off=-0.9
	sleep 0.5
done
# (once the belt has stopped and gone on again)
(for i in $(seq 200); do [ "$(grep -c 'movers-probe: lever' "$OUT/host.log")" -ge 2 ] && break; sleep 0.5; done
	timeout 100 "$GODOT" --headless -- --join=$JOIN $NET --name=Late --autobot --movers-probe --clock-off=3.1 --quit-after-round > "$OUT/Late.log" 2>&1) &
PIDS+=($!)
wait "${PIDS[@]}"
[ -n "$RELAY_PID" ] && kill "$RELAY_PID" 2>/dev/null

fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }
says() { grep -oE "$2" "$OUT/$1.log" | head -1 | tr -d '\r'; }
# (how far one thing was from where it belonged: no more than 3 cm, but for a picture in fifty: a PC that runs four games hangs now and then)
seen() {
	local l; l=$(says "$1" "movers-seen $2 .*")
	check "on $1's screen $3 (${l:-not seen})" "echo '$l' | tr -d '(' | awk '{exit !(\$7 > 300 && \$9 * 50 <= \$7 && \$3 < 0.5)}'"
}
check "Ben became a crate on the belt" "grep -q 'movers-probe: Ben is a crate, riding: true' '$OUT/Ben.log'"
check "Cal rode through the hatch, crouched ($(says Cal 'movers-probe: Cal is through.*'))" "grep -q 'Cal is through the hatch at .* riding: true' '$OUT/Cal.log'"
for who in host Ben Cal Late; do
	seen $who crate "Ben is where a crate would be, 2 m behind the real one"
done
for who in host Ben; do
	seen $who Cal "Cal stays where he stands among the goods"
done
lag=$(says host 'movers-lag .*'); rack=$(says host 'movers-rack .*'); gap=$(says host 'movers-gap crate .*')
for who in Ben Cal Late; do
	l=$(says $who 'movers-gap crate .*')
	check "for $who the crate that was knocked about on the belt rides where the host has it (${l:-?} before Ben; the host's: ${gap:-?})" "echo '$l $gap' | awk '{a = \$3 - \$7; b = \$4 - \$8; exit !(NF == 8 && a < 0.03 && a > -0.03 && b < 0.03 && b > -0.03)}'"
	l=$(says $who 'movers-lag .*')   # (each by the second of the thousand it is: that may begin anew between two of them)
	check "$who's belt and wheel are where the host's are (${l:-?}; the host's: ${lag:-?})" "echo '$l $lag' | awk '{a = (\$3 - \$8 + 2500) % 1000 - 500; b = (\$5 - \$10 + 2500) % 1000 - 500; exit !(NF == 10 && a < 0.03 && a > -0.03 && b < 0.03 && b > -0.03)}'"
	l=$(says $who 'movers-rack .*')
	check "...and the rack that didn't fit lies where the host has it (${l:-?})" "echo '$l $rack' | awk '{exit !(NF == 8 && (\$2-\$6)^2 + (\$3-\$7)^2 + (\$4-\$8)^2 < 0.0009)}'"
done
# (Late has all new props, and the list of what moved comes before his belt knows any of them: from his first step on)
for who in host Ben Cal Late; do
	l=$(says $who 'movers-books .*')
	check "for $who the books that were nudged on a riding crate ride on it, all the time (${l:-?})" "echo '$l' | awk '{exit !(\$9 > 300 && \$2 < 0.03)}'"
done
check "...beside the belt" "echo '$rack' | awk '{exit !(\$4 > 2.3 && \$3 < 1.1)}'"
# (Ben's decoy rides for some three seconds before it is held up)
for who in host Cal; do
	l=$(says $who 'movers-seen decoy .*')
	check "on $who's screen Ben's decoy rides among the goods (${l:-not seen})" "echo '$l' | tr -d '(' | awk '{exit !(\$7 > 40 && \$9 * 20 <= \$7 && \$3 < 0.5)}'"
done
decoy=$(says host 'movers-decoy .*')
for who in Ben Cal Late; do
	l=$(says $who 'movers-decoy .*')
	check "...and for $who it lies where the host has it, too tall for the hatch as well (${l:-?})" "echo '$l $decoy' | awk '{exit !(NF == 10 && (\$2-\$7)^2 + (\$3-\$8)^2 + (\$4-\$9)^2 < 0.0025 && (\$5-\$10)^2 < 0.01)}'"
done
check "...on the ground beside the belt (${decoy:-?})" "echo '$decoy' | awk '{exit !(\$4 > 2.3 && \$3 < 1.1 && \$3 > 0.1)}'"
sed '/movers-probe: honest till here/,$d' "$OUT/host.log" > "$OUT/honest"; sed '1,/movers-probe: honest till here/d' "$OUT/host.log" > "$OUT/cheats"
check "the host refuses nothing while all are honest ($(grep -oE '\[host\] blocked .*' "$OUT/honest" | head -2 | tr -d '\r' | tr '\n' ';'))" "[ -s '$OUT/cheats' ] && ! grep -q '\[host\] blocked' '$OUT/honest'"
check "...he who hangs in the air over the belt is refused ($(grep -oE '\[host\] blocked Cal: .*' "$OUT/cheats" | head -1 | tr -d '\r'))" "grep -q 'hanging' '$OUT/Cal.log' && grep -q '\[host\] blocked Cal: floating' '$OUT/cheats'"
check "...and he who goes through the wall beside the hatch ($(grep -oE '\[host\] blocked Late: .*' "$OUT/cheats" | head -1 | tr -d '\r'))" "grep -q 'through the wall' '$OUT/Late.log' && grep -q '\[host\] blocked Late: .*through a wall' '$OUT/cheats'"
at=$(grep -oE 'movers-has Late at \([-0-9.]*' "$OUT/host.log" | tail -1 | grep -oE '[-0-9.]*$')
still=$(grep -oE 'the host stood still at .*' "$OUT/cheats" | head -1 | tr -d '\r')   # (net_game.gd STALL: then it takes everybody's word for a moment)
check "...to the host he never gets past it (${at:-?}${still:+, but $still})" "[ -n '$still' ] || awk 'BEGIN {exit !(\"${at:-9}\" + 0 < 1.45)}'"
check "no script errors" "! grep -q 'SCRIPT ERROR' '$OUT'/*.log"
if [ $fail = 0 ]; then echo "ALL PASSED (logs in $OUT)"; else echo "SOME FAILED (logs in $OUT)"; fi
exit $fail
