#!/usr/bin/env bash
# The vote for the next map (Dec 25), with whole copies of the game: a host and two guests play a round, and back in
# the lobby everybody gets three cards. A third guest comes in while they vote. One changes their mind; the card with the
# most votes wins, everybody's game loads that map, and the next round is played there.
#
# Usage: GODOT=/path/to/godot tests/test_map_vote_net.sh        (VOTE_PORT=7787; RELAY=1 [VOTE_RPORT=24707]: through a relay server on this computer)
export HH_ASYNC_BODIES=1
set -u
GODOT="${GODOT:-godot}"
OUT="$(mktemp -d)"
VOTE_PORT="${VOTE_PORT:-${PORT:-7787}}"
cd "$(dirname "$0")/.."

HOST_ARG="--host"
NET="--port=$VOTE_PORT"
JOIN="127.0.0.1"
RELAY_PID=""
if [ "${RELAY:-0}" = 1 ]; then
	VOTE_RPORT="${VOTE_RPORT:-${RPORT:-24707}}"
	"$GODOT" --headless -s res://tests/run_relay.gd -- --port=$VOTE_RPORT --quit-after=300 > "$OUT/relay.log" 2>&1 &
	RELAY_PID=$!
	sleep 2
	HOST_ARG="--host-relay"
	NET="--relay=127.0.0.1:$VOTE_RPORT"
fi
BOT="--autobot --still --play-rounds=2 --quit-after-round"
# (45 s between rounds, so that the latecomer's game is up before the voting closes ten seconds from the end)
timeout 300 "$GODOT" --headless -- $HOST_ARG $NET --any-copy --name=Abe $BOT --autostart=3 --hide=3 --hunt=4 --next-round=45 --next-map=1 --vote=0 \
	--roles=Abe:angel,Ben:demon,Cal:demon,Dee:demon > "$OUT/host.log" 2>&1 &
PIDS=($!)
sleep 3
if [ -n "$RELAY_PID" ]; then
	for i in $(seq 90); do
		JOIN=$(grep -m1 -oE '\[room\] code [A-Z0-9]{5}' "$OUT/host.log" | awk '{print $3}')
		[ -n "$JOIN" ] && break
		sleep 0.5
	done
fi
guest() {   # name, votes, rounds to stay for
	timeout 300 "$GODOT" --headless -- --join=$JOIN $NET --name=$1 $BOT --vote=$2 --play-rounds=$3 > "$OUT/$1.log" 2>&1 &
	PIDS+=($!)
}
guest Ben 1 2
sleep 0.5
guest Cal 2,1 2
for i in $(seq 240); do
	grep -q 'vote for the next map' "$OUT/host.log" && break
	sleep 0.5
done
guest Dee 1 1
wait "${PIDS[@]}"
[ -n "$RELAY_PID" ] && kill "$RELAY_PID" 2>/dev/null

fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }
count() { grep -c "$1" "$OUT/$2.log"; }
cards() { grep -m1 -oE 'votes for card [0-9] of .*' "$OUT/$1.log" | sed -E 's/votes for card [0-9] of //' | tr -d '\r'; }
WON=$(cards host | awk -F', ' '{print $2}')
check "one vote was held, after the first round" "[ $(count 'vote for the next map' host) = 1 ]"
check "three different maps on the cards ($(cards host))" "[ \$(cards host | tr ',' '\n' | sed 's/^ *//' | sort -u | grep -c .) = 3 ]"
for who in Ben Cal Dee; do
	check "$who saw the same three" "[ \"\$(cards $who)\" = \"\$(cards host)\" ]"
done
check "Cal's second vote counted, not the first; the latecomer's too" "grep -q 'the vote is over: .* (most votes, \[1, 3, 0\])' '$OUT/host.log'"
# only up to "connection ended": when the host quits first, a guest's game goes back to the title's Playground
for who in host Ben Cal Dee; do
	check "$who ended up on the winner ($WON)" "[ -n \"\$WON\" ] && sed '/connection ended/,\$d' '$OUT/$who.log' | grep 'is on ' | tail -1 | tr -d '\r' | grep -qF \"is on \$WON\""
	check "no script errors ($who)" "! grep -q 'SCRIPT ERROR' '$OUT/$who.log'"
done
check "the second round started by itself" "[ $(count 'starts by itself' host) = 1 ] && [ $(count 'round started' host) = 2 ]"
check "nobody's game knows who voted for what" "! grep -hE 'BOT|vote' '$OUT/Ben.log' '$OUT/Dee.log' | grep -E '(Abe|Cal).*(vote|card)'"
if [ $fail = 0 ]; then echo "ALL PASSED"; else echo "SOME FAILED (logs in $OUT)"; fi
exit $fail
