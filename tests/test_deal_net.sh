#!/usr/bin/env bash
# A map that deals its loose things anew each round (map_deal.gd, key "deal"), between games: three copies on this computer. Abe hosts, Ben is
# there from the start, Late comes in once the host has pushed one of the dealt things over. Each works the deal out from the round's seed;
# every thing must be the same one, in the same place, on all three (tests/deal_probe.gd). Inside one game: tests/test_map_deal.gd.
#
# Usage: GODOT=/path/to/godot tests/test_deal_net.sh        (PORT=7777; MAP=res://maps/...: another map with "deal")
export HH_ASYNC_BODIES=1
set -u
GODOT="${GODOT:-godot}"
OUT="$(mktemp -d)"
PORT="${PORT:-7777}"
MAP="${MAP:-res://maps/take_a_number.json}"
cd "$(dirname "$0")/.."
PROBE="$OUT/deal"; command -v cygpath > /dev/null && PROBE="$(cygpath -m "$PROBE")"

timeout 150 "$GODOT" --headless -- --host --port=$PORT --any-copy --name=Abe --autobot "--deal-probe=$PROBE" --autostart=2 --hide=70 --hunt=30 \
	--map=$MAP --quit-after-round --roles=Abe:angel,Ben:demon > "$OUT/host.log" 2>&1 &
PIDS=($!)
sleep 3
timeout 140 "$GODOT" --headless -- --join=127.0.0.1 --port=$PORT --name=Ben --autobot "--deal-probe=$PROBE" --quit-after-round > "$OUT/Ben.log" 2>&1 &
PIDS+=($!)
(for i in $(seq 200); do grep -q 'deal-probe: written' "$OUT/host.log" && break; sleep 0.5; done
	timeout 90 "$GODOT" --headless -- --join=127.0.0.1 --port=$PORT --name=Late --autobot "--deal-probe=$PROBE" --quit-after-round > "$OUT/Late.log" 2>&1) &
PIDS+=($!)
wait "${PIDS[@]}"

fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }
says() { grep -oE "deal-probe $2: .*" "$OUT/$1.log" | head -1 | tr -d '\r'; }
check "the host pushed one of the dealt things ($(grep -oE 'pushed [0-9]+ .*' "$OUT/host.log" | head -1 | tr -d '\r'))" "grep -q 'deal-probe: pushed' '$OUT/host.log'"
for who in Ben Late; do
	l=$(says $who laid)
	check "$who: every thing laid out is the host's, to the millimeter (${l:-nothing})" "echo '$l' | awk '{exit !(\$3 > 0 && \$5 == 0 && \$14 < 0.001 && \$17 < 0.001)}'"
	check "...and the map was dealt, not taken as its file has it" "echo '$l' | sed 's/.*; //' | awk '{exit !(\$1 > 20 && \$4 > 10)}'"
	l=$(says $who lies)
	check "...as they lie now, too: the same things in the same places (${l:-nothing})" "echo '$l' | awk '{exit !(\$3 > 0 && \$5 == 0 && \$12 < 0.05)}'"
	l=$(says $who pushed)
	check "...the pushed one where the host has it (${l:-nothing})" "echo '$l' | awk '{exit !(\$6 > 0.1 && \$10 < 0.05)}'"
done
check "Late came in with the round under way" "grep -q 'caught up on the props' '$OUT/Late.log'"
check "no script errors" "! grep -q 'SCRIPT ERROR' '$OUT'/*.log"
if [ $fail = 0 ]; then echo "ALL PASSED (logs in $OUT)"; else echo "SOME FAILED (logs in $OUT)"; fi
exit $fail
