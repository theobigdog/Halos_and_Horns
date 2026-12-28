#!/usr/bin/env bash
# What a host may count on, with five whole copies of the game (tests/visitors_bot.gd): visitors in Build together change nothing until
# the host lets them, nor save a copy of the map, the first kick is 30 seconds and the second a ban, sitting still doesn't count, and a vote to kick somebody while
# the host is away. The rules one by one, on one computer: test_host_rules.gd.
#
# Usage: GODOT=/path/to/godot tests/test_visitors_net.sh        (PORT=7777; RELAY=1 [RPORT=24699]: through a relay server on this computer)
# (bodies built in the background, as in the real game: without it a headless game stands still for seconds on each new look)
export HH_ASYNC_BODIES=1
set -u
GODOT="${GODOT:-godot}"
PORT="${PORT:-7777}"
cd "$(dirname "$0")/.."
OUT="$(mktemp -d)"
fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }
says() { grep -qF -- "$2" "$OUT/$1.log"; }
play() { local who=$1; shift; "$GODOT" --headless -s res://tests/visitors_bot.gd -- --bot=$who "$@" > "$OUT/$who.log" 2>&1 & }

host_arg="--host"; net="--port=$PORT"; join="127.0.0.1"
if [ "${RELAY:-0}" = 1 ]; then
	RPORT="${RPORT:-24699}"
	"$GODOT" --headless -s res://tests/run_relay.gd -- --port=$RPORT --quit-after=240 > "$OUT/relay.log" 2>&1 &
	relay=$!
	sleep 2
	host_arg="--host-relay"; net="--relay=127.0.0.1:$RPORT"
fi
play host $host_arg $net --name=Abe --map=res://tests/test_map.json; host=$!
if [ "${RELAY:-0}" = 1 ]; then
	for i in $(seq 120); do grep -q '\[room\] code' "$OUT/host.log" && break; sleep 0.5; done
	join=$(grep -m1 -oE '\[room\] code [A-Z0-9]{5}' "$OUT/host.log" | awk '{print $3}')
else
	sleep 6
fi
for who in Ava Ben Cid Dee; do play ${who,,} --join=$join $net --name=$who; done
wait $host
sleep 6
[ "${RELAY:-0}" = 1 ] && kill $relay 2>/dev/null
wait

check "visitors: the host reads who only looks, and where to click" "says host 'can look around, and change nothing' && says host 'View only'"
check "...they read that the host can let them" "says ava \"Ava reads: You're looking around. The host can let you build. | can edit: false\" && says ben 'can edit: false'"
check "...and what one's game sends all the same is refused by the host's" "says host 'on the map: false'"
check "one click: she reads it, and builds" "says ava 'Ava reads: The host let you build.' && says host 'Ava built'"
check "...leaves, comes back, and still may; the others don't" "says ava 'Ava is back | can edit: true' && says host 'Ava came back and built; Ben may build: false'"
check "she can't save a copy of the map by that; the host lets her, and she can" "says ava 'Ava saves: false, false | Only the host can let you save a copy of this map.' && says ava 'Ava reads: The host let you save a copy of this map.' && says ava 'Ava saves: true, the same map: true'"
check "...that map, not the next one" "says host 'another map; Ava may save it: false' && says ava 'Ava saves the next one: false, false'"
check "the first kick: 30 seconds" "says ben 'The host kicked you. You can come back in 30 seconds.'"
check "...too early: how many are left" "grep -qE 'You were kicked. You can come back in 2[0-9] seconds' '$OUT/ben.log'"
check "...then back in, and the next kick is a ban" "says host 'Ben is back, the next kick is a ban: true'"
check "...which it is" "says host 'banned: 1' && says ben 'kicked you a second time' && says ben \"The host doesn't want you in this game\""
check "put out for sitting still: back at once, and it doesn't count" "says cid 'kicked for being idle' && says cid 'Cid is in again at once' && says host 'Cid is back, the next kick is a ban: false'"
check "a vote against the host is refused by the host's game" "says ava 'Nobody can vote to kick the host.' && ! grep -q 'a vote to kick Abe' '$OUT/host.log'"
check "the host's hand on the mouse ends a vote" "says host \"the host's hand: the vote is off, Cid here: true\" && says ava 'The host is back: the vote is off.'"
check "the others vote while the host is away: the bar, and out for 30 seconds" "says ava 'Vote: kick Cid?' && says cid 'whether to kick you' && says cid 'The others voted you out. You can come back in 30 seconds.'"
check "...too early, then back in; nothing in the host's list, nor counted as a kick of the host's" "grep -qE 'You were kicked. You can come back in 2[0-9] seconds' '$OUT/cid.log' && says cid 'Cid is in again' && says host 'Cid is back; banned: 1, the next kick is a ban: false'"
check "everybody got to the end" "[ \$(cat '$OUT'/*.log | grep -c '\[visit\] done') -eq 5 ] && ! grep -q 'waited in vain\|took too long' '$OUT'/*.log"
check "no script errors" "! grep -q 'SCRIPT ERROR\|Parse Error' '$OUT'/*.log"
if [ $fail = 0 ]; then echo "ALL PASSED"; else echo "FAILED (logs in $OUT)"; grep -h 'waited in vain\|took too long' "$OUT"/*.log; fi
exit $fail
