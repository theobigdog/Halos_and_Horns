#!/usr/bin/env bash
# The four skills of Jan 1 between three copies of the game on this computer (tests/skills_probe.gd): the host and an angel who joined, and a demon who joined.
# Skin Swap: the angel who joined is told of two angels and no demon while it lasts, and nobody is hurt by what he throws. Hound Out of Hell: he is seen low
# and fast. Wing and a Prayer: she is seen to hang in the air. Righteous Chains: he is slow in them. And the host blocks nothing of it.
#
# Usage: GODOT=/path/to/godot tests/test_skills_net.sh        (PORT=7777; RELAY=1 [RPORT=24699]: through a relay server on this computer)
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
	"$GODOT" --headless -s res://tests/run_relay.gd -- --port=$RPORT --quit-after=150 > "$OUT/relay.log" 2>&1 &
	RELAY_PID=$!
	sleep 2
	HOST_ARG="--host-relay"
	NET="--relay=127.0.0.1:$RPORT"
fi
timeout 140 "$GODOT" --headless -- $HOST_ARG $NET --any-copy --name=Abe --autobot --skills-probe --skills=chains,hover --autostart=3 --hide=6 --hunt=33 \
	--map=res://tests/test_shove_row.json --quit-after-round --roles=Abe:angel,Ben:demon,Cal:angel > "$OUT/host.log" 2>&1 &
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
	s=hover,chains; [ $n = Ben ] && s=guise,hound
	timeout 120 "$GODOT" --headless -- --join=$JOIN $NET --name=$n --autobot --skills-probe --skills=$s --quit-after-round > "$OUT/$n.log" 2>&1 &
	PIDS+=($!)
	sleep 0.5
done
wait "${PIDS[@]}"
[ -n "$RELAY_PID" ] && kill "$RELAY_PID" 2>/dev/null

fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }
for who in host Ben Cal; do tr -d '\r' < "$OUT/$who.log" | grep -oE 'skills-seen .*' > "$OUT/$who.seen"; done
# (fields: 2 when, 3 me or see, 4 name, 5 role, 6 7 8 where, 9 how, 10 the side they are on as far as this game knows)
count() { awk -v a="$2" -v b="$3" "\$2 > a && \$2 < b && ($4) {n++} END {print n + 0}" "$OUT/$1.seen"; }
most() { awk -v a="$2" -v b="$3" "\$2 > a && \$2 < b && ($4) {if (!n++ || \$7 > m) m = \$7} END {printf \"%.2f\", m}" "$OUT/$1.seen"; }
fast() { awk -v a="$2" -v b="$3" "\$2 > a && \$2 < b && ($4) {if (n++ == 0) {t = \$2; x = \$6; z = \$8}; T = \$2; X = \$6; Z = \$8} END {printf \"%.1f\", (T > t ? sqrt((X-x)^2 + (Z-z)^2) / (T - t) : 0)}" "$OUT/$1.seen"; }
for what in guise throw hound hover chains; do check "$what was used" "cat '$OUT'/*.log | grep -q 'skills-did $what true'"; done

check "before it, she sees a demon" "[ $(count Cal 3 7.8 '$3 == "see" && $5 == "demon"') -gt 5 ]"
check "a borrowed skin: no demon on the screen of the angel who joined" "[ $(count Cal 9 15 '$3 == "see" && ($5 == "demon" || $10 == "demon")') = 0 ]"
check "...two angels, each with a name" "[ $(count Cal 9 15 '$3 == "see" && $5 == "angel" && $4 != "<hidden>"') -gt 30 ]"
check "...and none of them is called Ben" "! awk '\$2 > 3 && \$3 == \"see\"' '$OUT/Cal.seen' | grep -q Ben"
check "...on the host's screen he wears it" "[ $(count host 9 15 '$9 == "guise"') -gt 15 ]"
check "...and is himself again after it, on both" "[ $(count Cal 17 18 '$3 == "see" && $5 == "demon"') -gt 1 ] && [ $(count host 17 18 '$9 == "guise"') = 0 ]"
for who in host Cal; do
	check "a hound: low on $who's screen ($(count $who 18.5 21 '$9 == "low"') looks), and up again" "[ $(count $who 18.5 21 '$9 == "low"') -gt 7 ] && [ $(count $who 23 26 '$9 == "low"') = 0 ]"
	v=$(fast $who 18.6 19.4 '$3 == "see" && $5 == "demon"')
	check "...and fast ($v m/s)" "awk 'BEGIN {exit !($v > 10.0 && $v < 15.5)}'"
done
for who in host Ben; do
	h=$(most $who 24.2 25.2 '$3 == "see" && $5 == "angel"')   # (a demon isn't told her name)
	check "she hangs in the air on $who's screen ($h m up)" "awk 'BEGIN {exit !($h > 2.4)}'"
done
v=$(fast host 28.4 29.9 '$3 == "see" && $5 == "demon"')
check "he is slow in the chains, on the host's screen ($v m/s)" "awk 'BEGIN {exit !($v > 1.0 && $v < 5.0)}'"
check "nobody was hit by a borrowed blessing, and the host blocked nothing" "grep -q 'host blocked: {}\|host blocked: \[\]' '$OUT/host.log'"
check "no script errors" "! grep -q 'SCRIPT ERROR' '$OUT'/*.log"
if [ $fail = 0 ]; then echo "ALL PASSED (logs in $OUT)"; else echo "SOME FAILED (logs in $OUT)"; fi
exit $fail
