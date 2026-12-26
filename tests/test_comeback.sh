#!/usr/bin/env bash
# A player whose game crashes gets their own place back (Dec 22: they stood there silent for up to 49 s, and came back as
# "Dan2", an angel), and the last demon crashing isn't an angels' win. Whole copies of the game on this computer, killed
# on the spot (scripts/autobot.gd --comeback-probe): Abe hosts and is an angel, Ben an angel who watches, Cal and Dan demons.
#   MATCH 1: Dan crashes hurt, short of Hatred, hidden as an oven he has opened; he starts the game again at once and is
#            back in it. A second copy of the game that calls itself Cal, with the first still playing, isn't let into his
#            place. Then Cal leaves, and Dan, the last demon, crashes for good: nobody wins, and no win is paid.
#   MATCH 2: Dan crashes and is given up on; then he comes back, in the same round, as he was. Cal leaves, and then Dan
#            too, properly: the last demon leaving is the angels' win.
#   MATCH 3: Dan is an angel this time: he crashes, and is back among the angels for their win.
#
# Usage: GODOT=/path/to/godot tests/test_comeback.sh        (PORT=7777; MATCH="1 2 3"; RELAY=1 [RPORT=24699]: through a relay
#        server on this computer; STEAM=1 with HH_STEAM_PLUGIN: over Steam's own lines). About two minutes a match: a silent player is waited for, on purpose.
# (bodies built in the background, as in the real game: without it a headless game stands still for seconds on each new look)
export HH_ASYNC_BODIES=1
set -u
GODOT="${GODOT:-godot}"
PORT="${PORT:-7777}"
OVEN=restaurant/oven
cd "$(dirname "$0")/.."
fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }

# has FILE TEXT SECONDS: until it says so
has() { local i; for i in $(seq $(($3 * 2))); do grep -q "$2" "$1" 2>/dev/null && return 0; sleep 0.5; done; echo "(waited $3 s in vain for: $2)"; return 1; }

match() {
	n=$1; hunt=$2; dan=$3; cal=$4
	OUT="$(mktemp -d)"
	local host_arg="--host" net="--port=$PORT" join="127.0.0.1" relay=""
	if [ "${RELAY:-0}" = 1 ]; then
		RPORT="${RPORT:-24699}"
		"$GODOT" --headless -s res://tests/run_relay.gd -- --port=$RPORT --quit-after=200 > "$OUT/relay.log" 2>&1 &
		relay=$!
		sleep 2
		host_arg="--host-relay"; net="--relay=127.0.0.1:$RPORT"
	elif [ "${STEAM:-0}" = 1 ]; then
		host_arg="--host-steam"; net="--steam=127.0.0.1:${RPORT:-24699}"
	fi
	bot() { local log=$1; shift; timeout 190 "$GODOT" --headless -- --join=$join $net --autobot --comeback-probe=$OVEN --quit-after-round "$@" > "$OUT/$log.log" 2>&1 & }
	timeout 200 "$GODOT" --headless -- $host_arg $net --any-copy --name=Abe --autobot --comeback-probe=$OVEN --autostart=4 --hide=5 --hunt=$hunt --hurt=Dan \
		--quit-after-round --roles=Abe:angel,Ben:angel,Cal:demon,Dan:$([ $n = 3 ] && echo angel || echo demon) > "$OUT/host.log" 2>&1 &
	local host=$!
	if [ "$host_arg" != --host ]; then
		has "$OUT/host.log" '\[room\] code' 60
		join=$(grep -m1 -oE '\[room\] code [A-Z0-9]{5}' "$OUT/host.log" | awk '{print $3}')
	else
		sleep 8
	fi
	bot Ben --name=Ben; sleep 1
	bot Cal --name=Cal --leave-at=$cal; sleep 1
	bot Dan --name=Dan --crash-at=$dan; local d=$!
	has "$OUT/Dan.log" 'comeback: crashing' 90
	wait $d
	if [ $n = 1 ]; then
		bot Dan_again --name=Dan --again --crash-at=$((dan - 35)); sleep 1
		bot Cal_too --name=Cal --leave-at=$((cal + 3))
	elif [ $n = 3 ]; then
		bot Dan_again --name=Dan --again
	else
		has "$OUT/host.log" 'Dan left' 70
		bot Dan_again --name=Dan --again --leave-at=$((cal - 5))
	fi
	wait $host
	[ -n "$relay" ] && kill "$relay" 2>/dev/null
	wait
}

# last_of FILE PATTERN BEFORE: the last line like that before the first one with BEFORE
last_of() { sed "/$3/q" "$1" | grep "$2" | tail -1 | tr -d '\r'; }
field() { grep -oE "$1=[^ ]*" | cut -d= -f2; }

# Dan as he was when his game died, by the host; what his new game says of itself in its first second; what Ben saw.
returned() {
	local before="$(last_of "$OUT/host.log" 'comeback-has .* Dan ' "$1")"
	local after="$(grep -m1 'comeback-me' "$OUT/Dan_again.log" | tr -d '\r')"
	echo "      the host had: $before"
	echo "      he comes in:  $after"
	check "he is a demon again, and nobody is called Dan2" "grep -q 'comeback-me [0-9.]* demon' '$OUT/Dan_again.log' && ! grep -q 'Dan2' '$OUT/host.log' '$OUT/Ben.log'"
	check "...hidden as the oven he was, standing open as he left it" "[ '$(field form <<< "$after")' = $OVEN ] && [ '$(field pressed <<< "$after")' = 1 ]"
	check "...as badly hurt ($(field health <<< "$before"))" "[ -n '$(field health <<< "$before")' ] && [ '$(field health <<< "$before")' = '$(field health <<< "$after")' ] && [ '$(field health <<< "$before")' != 1.00 ]"
	check "...with the Hatred he had ($(field hatred <<< "$before")), and his skill still to wait for" \
		"[ $(($(field hatred <<< "$after")0 / 10 - $(field hatred <<< "$before")0 / 10)) -le 8 ] && [ '$(field wait <<< "$after")' -gt 300 ]"
	check "...the same body as far as the host is concerned" "[ -n '$(field eid <<< "$before")' ] && [ \$(grep 'comeback-has .* Dan ' '$OUT/host.log' | tr -d '\r' | grep -oE 'eid=[0-9]+' | sort -u | wc -l) = 1 ]"
	eid=$(field eid <<< "$before")
	sed '1,/comeback-sees/d' "$OUT/Ben.log" | grep -oE "$eid:[^ ]*" | cut -d: -f4 | tr -d '\r' | uniq > "$OUT/moves"
	check "...and Ben sees him walk again" "[ \$(wc -l < '$OUT/moves') -gt 2 ]"
	# (-1: his moves would be drawn as they happen to arrive, jerkily, for the rest of the round, and only his)
	local later="$(grep 'comeback-has .* Dan ' "$OUT/host.log" | tail -1 | tr -d '\r')"
	check "...each move with the time it was made, his body's clock running on ($(field clock <<< "$before"), later $(field clock <<< "$later"))" \
		"[ '$(field clock <<< "$before")' -ge 0 ] && [ '$(field clock <<< "$later")' -gt '$(field clock <<< "$before")' ]"
}

for m in ${MATCH:-1 2 3}; do
	echo "== match $m"
	if [ $m = 1 ]; then
		match 1 112 103 72
		check "Dan is let back into his place" "grep -q '\[host\] Dan is back' '$OUT/host.log'"
		returned '\[host\] Dan is back\|\[host\] Dan2 joined'
		check "Ben's game was told nothing: the same bodies, as the same things, all through" \
			"[ \$(sed -n '/comeback-sees 10[0-9]\./,/comeback-sees 7[4-9]\./p' '$OUT/Ben.log' | grep comeback-sees | tr -d '\r' | sed 's/^[^ ]* [^ ]* //; s@:[-0-9.]*/[-0-9.]*@@g' | tr ' ' '\n' | grep demon | sort -u | wc -l) = 2 ]"
		check "a second game with the first still running gets no place but its own" \
			"grep -q '\[host\] Cal2 joined' '$OUT/host.log' && grep -q 'comeback-me [0-9.]* angel' '$OUT/Cal_too.log' && ! grep -q 'Cal is back' '$OUT/host.log' && grep -q 'comeback-has 7[3-9].* Cal demon' '$OUT/host.log'"
		check "the last demon crashes: nobody wins" "grep -q 'round over: The last demon lost their connection. Nobody wins this one.' '$OUT/host.log'"
		check "...and nobody is paid for a win, only for the round" "grep -q '\[xp\] .*Round' '$OUT/Ben.log' && grep -q '\[xp\] .*Round' '$OUT/host.log' && ! grep -q '\[xp\].*Win' '$OUT/Ben.log' '$OUT/host.log'"
	elif [ $m = 3 ]; then
		match 3 45 38 12
		check "an angel crashes: back in their place, and nobody is called Dan2" "grep -q '\[host\] Dan is back' '$OUT/host.log' && grep -q 'comeback-me [0-9.]* angel' '$OUT/Dan_again.log' && ! grep -q 'comeback-me [0-9.]* demon' '$OUT/Dan_again.log' && ! grep -q 'Dan2' '$OUT/host.log'"
		check "...and in on the angels' win at the end" "grep -q 'round over: The last demon left. Angels win!' '$OUT/host.log' && grep -q '\[xp\].*Win' '$OUT/Dan_again.log'"
	else
		match 2 132 123 50
		check "Dan is given up on, and let back in after that" "grep -A100000 '\[host\] Dan left' '$OUT/host.log' | grep -q '\[host\] Dan is back'"
		returned '\[host\] Dan left'
		check "the last demon leaves: the angels win, and are paid for it" "grep -q 'round over: The last demon left. Angels win!' '$OUT/host.log' && grep -q '\[xp\].*Win' '$OUT/Ben.log'"
	fi
	check "nobody's secret is in any log" "! grep -qE '\b[0-9a-f]{32}\b' '$OUT'/*.log"
	check "no script errors" "! grep -q 'SCRIPT ERROR' '$OUT'/*.log"
	grep -h 'SCRIPT ERROR' -A2 "$OUT"/*.log | head -12
	echo "(logs in $OUT)"
done
[ $fail = 0 ] && echo "ALL PASSED" || echo "FAILED"
exit $fail
