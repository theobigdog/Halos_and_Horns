#!/usr/bin/env bash
# A disguised demon who gets shoved goes as the real prop does, on his own screen, on the host's and on anybody else's
# (Dec 22: running into things found the demons; a crate hopped, an oven stood still). Three copies of the game on this
# computer, on tests/test_shove_row.json: the host and a joined angel, and a joined demon who hides as one thing after
# another (--shove-probe). The host shoves him and a real one the same way at the same moment, and each game prints how it
# saw the two go. The last shove counts as the joined angel's, who moves heavy things as far as an angel who hosts does.
#
# Usage: GODOT=/path/to/godot tests/test_shove_net.sh        (PORT=7777; RELAY=1 [RPORT=24699]: through a relay server on this computer)
#        LATE: how many tenths of a second one may be behind or ahead of the other on the way (2: what comes over the network
#        starts and stops a little softer, and waits when the computer is busy).
# (bodies built in the background, as in the real game: without it a headless game stands still for seconds on each new look)
export HH_ASYNC_BODIES=1
set -u
GODOT="${GODOT:-godot}"
OUT="$(mktemp -d)"
PORT="${PORT:-7777}"
LATE="${LATE:-2}"
STARTS="${STARTS:-0.07}"   # s the disguise may set off before or after the real one
cd "$(dirname "$0")/.."

# (crate, oven, fridge, bed, couch, books: at a jog or a sprint; the same numbers as the map's props. "blast": a smite beside it. The last, by an angel)
PROBE="crate:8.3,restaurant/oven:5.2,restaurant/fridge_A:8.3,furniture/bed_double_A:5.2,furniture/couch:8.3,books:5.2,crate:blast,restaurant/oven:blast,restaurant/oven:8.3"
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
"$GODOT" --headless -- $HOST_ARG $NET --any-copy --all-seen --name=Abe --autobot --shove-probe=$PROBE --autostart=3 --hide=41 --hunt=6 \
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
	timeout 120 "$GODOT" --headless -- --join=$JOIN $NET --name=$n --autobot --shove-probe=$PROBE --quit-after-round > "$OUT/$n.log" 2>&1 &
	PIDS+=($!)
	sleep 0.5
done
wait "${PIDS[@]}"
[ -n "$RELAY_PID" ] && kill "$RELAY_PID" 2>/dev/null

fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }
for who in Ben host Cal; do
	grep -oE 'shove-seen .*' "$OUT/$who.log" | tr -d '\r' > "$OUT/$who.seen"
	check "$who saw all nine shoves" "[ $(grep -c 'real far' "$OUT/$who.seen") = 9 ] && [ $(grep -c 'disguise far' "$OUT/$who.seen") = 9 ]"
	for n in 0 1 2 3 4 5 6 7 8; do
		r=$(grep "^shove-seen $n .* real " "$OUT/$who.seen")
		d=$(grep "^shove-seen $n .* disguise " "$OUT/$who.seen")
		[ -z "$r" ] || [ -z "$d" ] && continue
		# (fields: 6 far, 8 up, 10 for, 12 turned, 14 on: the way. One that has stopped stays where it is)
		line=$(printf '%s\n%s\n' "$r" "$d" | awk '
			{far[NR] = $6; up[NR] = $8; secs[NR] = $10; turned[NR] = $12; n[NR] = NF - 13; for (i = 14; i <= NF; i++) way[NR, i - 14] = $i; type = $3}
			END {
				for (i = 0; i < 20; i++) {
					a = i < n[1] ? way[1, i] : far[1]; b = i < n[2] ? way[2, i] : far[2]
					d = a - b; if (d < 0) d = -d; if (d > off) off = d
					lo = hi = a
					for (j = i - '"$LATE"'; j <= i + '"$LATE"'; j++) {
						r = j < 0 ? 0 : (j < n[1] ? way[1, j] : far[1]); if (r < lo) lo = r; if (r > hi) hi = r
					}
					if (b < lo - 0.1 || b > hi + 0.1) late = 1
				}
				ok = far[1] > 0.15 && far[1] - far[2] < 0.1 && far[2] - far[1] < 0.1 && up[1] - up[2] < 0.08 && up[2] - up[1] < 0.08
				ok = ok && secs[1] - secs[2] < 0.5 && secs[2] - secs[1] < 0.5 && turned[1] - turned[2] < 8 && turned[2] - turned[1] < 8 && !late
				printf "%s: real %.2f m, up %.2f, %.1f s, turned %d; disguise %.2f m, up %.2f, %.1f s, turned %d; at most %.2f apart|%d", type,
					far[1], up[1], secs[1], turned[1], far[2], up[2], secs[2], turned[2], off, ok
			}')
		check "on $who's screen, ${line%|*}" "[ ${line#*|} = 1 ]"
	done
done
# (Dec 27: the disguise was drawn as word of it came back from its own game, 0.1 to 0.3 s after the real one had set off. One of nine may be off: a picture that takes long)
for who in Ben host Cal; do
	s=$(grep -oE 'shove-starts .*' "$OUT/$who.log" | tr -d '\r' | awk '$2 >= 0 {n++; d = $4 < 0 ? -$4 : $4; if (d < '"$STARTS"') ok++; l = l " " sprintf("%.0f", $4 * 1000)} END {printf "%d of %d within %.0f ms:%s|%d", ok, n, '"$STARTS"' * 1000, l, n == 9 && ok >= 8}')
	check "on $who's screen, they set off with the real ones (${s%|*})" "[ ${s#*|} = 1 ]"
done
check "an angel who joined shoves an oven further than a demon would" "awk '\$2 == 8 && \$4 == \"disguise\" && \$6 > 1.0 {ok = 1} END {exit !ok}' '$OUT/host.seen'"
check "the host blocked nothing" "! grep -qE 'host blocked: .*(too fast|floating|out of bounds)' '$OUT/host.log'"
check "no script errors" "! grep -q 'SCRIPT ERROR' '$OUT'/*.log"
if [ $fail = 0 ]; then echo "ALL PASSED"; else echo "SOME FAILED (logs in $OUT)"; fi
exit $fail
