#!/usr/bin/env bash
# The carousel and the merry-go-round (rides.gd), between games: four copies of it on this computer, on tests/test_decks_row.json.
# Abe hosts; Ben is a demon who joined and becomes one of two crates on the carousel's deck; Cal an angel who joined and stands on the
# merry-go-round, across from a crate; Late comes in when the lever has stopped the carousel and started it again. Everybody's own clock is
# off by a second or so. What they do is in tests/decks_probe.gd. On every screen the decks are turned as the host's are, and Ben and Cal are
# at the same place on them, beside the real crates; a crate that was knocked about on a deck rides on from where it came to rest, and one that
# was shoved off it lies where the host has it; the host refuses nothing.
#
# Usage: GODOT=/path/to/godot tests/test_decks_net.sh        (PORT=7777; RELAY=1 [RPORT=24699]: through a relay server on this computer)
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
timeout 150 "$GODOT" --headless -- $HOST_ARG $NET --any-copy --all-seen --name=Abe --autobot --movers-probe --clock-off=0.4 --autostart=3 --hide=10 --hunt=40 \
	--map=res://tests/test_decks_row.json --quit-after-round --roles=Abe:angel,Ben:demon,Cal:angel > "$OUT/host.log" 2>&1 &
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
	timeout 130 "$GODOT" --headless -- --join=$JOIN $NET --name=$n --autobot --movers-probe --clock-off=$off --quit-after-round > "$OUT/$n.log" 2>&1 &
	PIDS+=($!)
	off=-0.9
	sleep 0.5
done
# (once the carousel has stopped and gone on again)
(for i in $(seq 200); do [ "$(grep -c 'decks-probe: lever' "$OUT/host.log")" -ge 2 ] && break; sleep 0.5; done
	timeout 100 "$GODOT" --headless -- --join=$JOIN $NET --name=Late --autobot --movers-probe --clock-off=3.1 --quit-after-round > "$OUT/Late.log" 2>&1) &
PIDS+=($!)
wait "${PIDS[@]}"
[ -n "$RELAY_PID" ] && kill "$RELAY_PID" 2>/dev/null

fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }
says() { grep -oE "$2" "$OUT/$1.log" | head -1 | tr -d '\r'; }
# (how far one thing was from where it belonged on its deck: no more than 3 cm, but for a picture in fifty: a PC that runs four games hangs now
# and then. Late has only the last part of the round to look at)
seen() {
	local l least=300; l=$(says "$1" "decks-seen $2 .*")
	[ "$1" = Late ] && least=100
	check "on $1's screen $3 (${l:-not seen})" "echo '$l' | tr -d '(' | awk '{exit !(\$7 > $least && \$9 * 50 <= \$7 && \$3 < 0.5)}'"
}
# (the same place for both, by the same line of their logs: $4 is what is said of it)
same() {
	local a b; a=$(says "$1" "decks-$2 .*"); b=$(says host "decks-$2 .*")
	check "$4 (${a:-?}; the host's: ${b:-?})" "echo '$a $b' | awk '{n = NF / 2; if (n != $3) exit 1; for (i = n - $5 + 1; i <= n; i++) s += (\$i - \$(i + n)) ^ 2; exit !(s < 0.0009)}'"
}
check "Ben became a crate on the carousel ($(says Ben 'decks-probe: Ben is a.*'))" "grep -q 'decks-probe: Ben is a crate' '$OUT/Ben.log'"
check "Cal stepped onto the merry-go-round ($(says Cal 'decks-probe: Cal is.*'))" "grep -q 'decks-probe: Cal is on at' '$OUT/Cal.log'"
lag=$(says host 'decks-lag .*'); rest=$(says host 'decks-gap crate .*'); shoved=$(says host 'decks-shoved .*')
for who in host Ben Cal; do
	stood=$(says $who 'decks-stood .*' | awk '{print $2}')
	check "on $who's screen the lever stopped the carousel (it went on by ${stood:-?} rad)" "echo '$stood' | awk '{exit !(NF == 1 && \$1 < 0.002)}'"
done
for who in host Ben Cal Late; do
	seen $who Ben "Ben is where a crate would be on the carousel, beside the real one, and turned as it would be"
	seen $who Cal "Cal stays where he stands on the merry-go-round, across from the crate"
	seen $who crate "the crate that was knocked about on the carousel goes round with it from where it came to rest"
	l=$(says $who 'decks-lag .*')
	check "...both decks go by one clock all the time (${l:-?})" "echo '$l' | tr -d '(' | awk '{exit !(\$7 > 100 && \$9 * 50 <= \$7 && \$11 * 50 <= \$7)}'"
done
# (a guest's clock starts with the first answer, which took long while the map was loading. A quicker one puts it right in one go, and with it all that
# rides: Ben and the crate are looked at all the while. Twice if the second was slow as well. The pictures after that are the ones counted above.
# Since maps load beside the game, Dec 31, the first answer may also be a little slow only: up to a quarter of a second, rides.gd TRIP_GOOD. Then it
# is at most half of that off, and runs a little faster or slower till it is right: no jump)
set=$(says Late 'decks-set .*')
check "Late's clock was put right in one go, in its first seconds and not later, or was hardly off (${set:-?})" "echo '$set' | awk '{exit !(NF > 11 && \$2 <= 2 && (\$2 > 0 || \$11 <= 0.13))}'"
for who in Ben Cal Late; do
	l=$(says $who 'decks-lag .*')
	check "$who's decks are where the host's are (${l:-?}; the host's: ${lag:-?})" "echo '$l $lag' | awk 'function off(a, b, p) {a = (a - b) % p; if (a < 0) a = -a; return a > p / 2 ? p - a : a} {exit !(NF == 28 && off(\$3, \$17, 24) < 0.03 && off(\$5, \$19, 10) < 0.03)}'"
	same $who "gap Ben" 4 "for $who Ben is as far from the knocked crate as for the host" 2
	same $who "gap Cal" 4 "for $who Cal stands where the host has him, from the crate beside him" 2
	same $who "gap crate" 4 "for $who the knocked crate rides where the host has it on the deck" 2
	same $who "shoved" 4 "for $who the crate that was shoved off the merry-go-round lies where the host has it" 3
done
# (from 2.569, 0.689, where the map has it)
check "...the knocked one some way off from where the map has it, between the drum and the rim (${rest:-?})" "echo '$rest' | awk '{d = sqrt((\$3 - 2.569) ^ 2 + (\$4 - 0.689) ^ 2); r = sqrt(\$3 ^ 2 + \$4 ^ 2); exit !(NF == 4 && d > 0.15 && d < 1.0 && r > 2.13 && r < 4.5)}'"
check "...the shoved one on the ground beside its rim (${shoved:-?})" "echo '$shoved' | awk '{exit !(NF == 4 && sqrt((\$2 - 8) ^ 2 + \$4 ^ 2) > 1.6 && \$3 > 0.4 && \$3 < 0.6)}'"
check "the host refuses nothing ($(grep -oE '\[host\] blocked .*' "$OUT/host.log" | head -2 | tr -d '\r' | tr '\n' ';'))" "grep -q 'round over' '$OUT/host.log' && ! grep -q '\[host\] blocked' '$OUT/host.log'"
check "no script errors" "! grep -q 'SCRIPT ERROR' '$OUT'/*.log"
if [ $fail = 0 ]; then echo "ALL PASSED (logs in $OUT)"; else echo "SOME FAILED (logs in $OUT)"; fi
exit $fail
