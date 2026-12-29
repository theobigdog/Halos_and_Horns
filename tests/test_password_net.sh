#!/usr/bin/env bash
# A room with a password, with four whole copies of the game, driven through the menus (tests/word_bot.gd). Abe opens it from Custom Server.
# Ava knows the word. Ben has it wrong three times, and is sent off for a minute. Cid leaves the window with Esc, comes back, has it wrong
# once and then right. Ava and Cid play: into the round, Esc and back, and out. The rules one by one: test_room_door.gd.
#
# Usage: GODOT=/path/to/godot tests/test_password_net.sh        (PORT=7777; RELAY=1 [RPORT=24699]: through a relay server on this computer)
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
play() { local who=$1; shift; "$GODOT" --headless -s res://tests/word_bot.gd -- --bot=$who --port=$PORT "$@" > "$OUT/$who.log" 2>&1 & }

net=""; room="127.0.0.1"
if [ "${RELAY:-0}" = 1 ]; then
	RPORT="${RPORT:-24699}"
	"$GODOT" --headless -s res://tests/run_relay.gd -- --port=$RPORT --quit-after=210 > "$OUT/relay.log" 2>&1 &
	relay=$!
	sleep 2
	net="--relay=127.0.0.1:$RPORT"
fi
play host $net --name=Abe
for i in $(seq 160); do grep -q '\[word\] open' "$OUT/host.log" && break; sleep 0.5; done
[ -n "$net" ] && room=$(grep -m1 -oE '\[room\] code [A-Z0-9]{5}' "$OUT/host.log" | awk '{print $3}')
for who in Ava Ben Cid; do play ${who,,} $net --room=$room --name=$who; games="${games:-} $!"; done
wait $games
sleep 3
[ -n "$net" ] && kill $relay 2>/dev/null
wait

check "the host opens a room with a password from the menus" "says host 'open, by address: $([ -n "$net" ] && echo false || echo true)'"
check "she is asked for it, knows it, and is in" "says ava 'asked: Say the Word' && says ava \"reads: Abe's room | sees Abe\""
check "he has it wrong: asked three times in all" "says ben 'asked, time 1: Say the Word' && says ben 'asked, time 2: Not that one' && says ben 'asked, time 3: Not that one'"
check "...then he is out, on the page he came from, and reads why" "says ben 'reads: Wrong password. You can try again in 60 seconds. | at the join page: true'"
check "...at once again: not even asked, and how long it still is" "grep -qE 'at once again, reads: Wrong password. You can try again in ([45][0-9]|60) seconds. . at the join page: true' '$OUT/ben.log'"
check "Esc at the window: back on the page, with the room still typed in" "says cid 'Esc: no line: true, no window: true, at the join page: true, the room still typed in: true'"
check "...he comes again, has it wrong once, then right, and is in" "says cid \"reads: Abe's room | sees Abe\""
check "in the room are those who knew it, and nobody is left at the door" "says host 'in the room: Abe, Ava, Cid, at the door: 0'"
check "the host saw four wrong ones, one of them too often" "[ \$(grep -c '\[host\] a wrong password' '$OUT/host.log') = 4 ] && says host 'the password was wrong too often'"
for who in ava cid; do
	check "$who: into the round, Esc and back into it" "says $who 'Esc in the round: true' && says $who 'back in the game: true'"
	check "...and out, to the main menu" "says $who 'left: at the main menu, no window: true'"
done
check "the host's game saw them go" "says host 'they left again'"
check "the password is in nobody's log" "! grep -qi 'sesame' '$OUT'/*.log"
check "everybody got to the end" "[ \$(cat '$OUT'/*.log | grep -c '\[word\] done') -eq 4 ] && ! grep -q 'waited in vain\|took too long' '$OUT'/*.log"
check "no script errors" "! grep -q 'SCRIPT ERROR\|Parse Error' '$OUT'/*.log"
if [ $fail = 0 ]; then echo "ALL PASSED"; else echo "FAILED (logs in $OUT)"; grep -h 'waited in vain\|took too long' "$OUT"/*.log; fi
exit $fail
