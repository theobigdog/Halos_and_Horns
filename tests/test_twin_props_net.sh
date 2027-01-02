#!/usr/bin/env bash
# A demon in a bicycle, a tricycle, any of the clocks or a giant made small is just like the real one beside him, on every screen
# (Dec 27; the devil ducky, whose laugh is another at every other press, eleven with real recordings, and the wooden cutouts, whose taunt is another at every press: Dec 29 and 30): the same parts, the hands at the same time, the pendulums together, the same size, the same sounds as loud and as often.
# And the little train under the ceiling whistles at the same moment on every screen (Dec 29).
# Three copies of the game on this computer, on tests/test_twin_row.json: Abe hosts, Ben is the demon, Cal an angel; Dee joins in the
# middle, when he is something small already. What happens is in tests/twin_probe.gd.
#
# Usage: GODOT=/path/to/godot tests/test_twin_props_net.sh        (PORT=7777; RELAY=1 [RPORT=24699]: through a relay server on this computer)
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
	"$GODOT" --headless -s res://tests/run_relay.gd -- --port=$RPORT --quit-after=384 > "$OUT/relay.log" 2>&1 &
	RELAY_PID=$!
	sleep 2
	HOST_ARG="--host-relay"
	NET="--relay=127.0.0.1:$RPORT"
fi
timeout 354 "$GODOT" --headless -- $HOST_ARG $NET --any-copy --all-seen --name=Abe --autobot --twin-probe --autostart=3 --hide=249 --hunt=4 \
	--map=res://tests/test_twin_row.json --quit-after-round --roles=Abe:angel,Ben:demon,Cal:angel > "$OUT/host.log" 2>&1 &
PIDS=($!)
sleep 3
if [ -n "$RELAY_PID" ]; then
	for i in $(seq 90); do
		JOIN=$(grep -m1 -oE '\[room\] code [A-Z0-9]{5}' "$OUT/host.log" | awk '{print $3}')
		[ -n "$JOIN" ] && break
		sleep 0.5
	done
fi
join() {
	timeout 339 "$GODOT" --headless -- --join=$JOIN $NET --name=$1 --autobot --twin-probe --quit-after-round > "$OUT/$1.log" 2>&1 &
	PIDS+=($!)
}
join Ben
sleep 0.5
join Cal
for i in $(seq 502); do
	grep -q 'twin: the last one' "$OUT/Ben.log" && break
	sleep 0.5
done
join Dee
wait "${PIDS[@]}"
[ -n "$RELAY_PID" ] && kill "$RELAY_PID" 2>/dev/null

fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }
line() { grep -m1 -E "^$2 $3 " "$OUT/$1.log" | tr -d '\r'; }
heard() { grep -m1 "^twin-heard $2 $3 " "$OUT/$1.log" | tr -d '\r' | cut -d' ' -f4-; }
alike() {   # two lists of sounds: the same ones, as loud, each within 0.2 s of when the other had it
	[ -n "$1" ] && printf '%s\n%s\n' "$1" "$2" | awk '{for (i = 1; i <= NF; i++) a[NR, i] = $i; n[NR] = NF}
		END {ok = n[1] == n[2]; for (i = 1; i <= n[1]; i++) {split(a[1, i], p, ":"); split(a[2, i], q, ":"); d = p[3] - q[3]; if (p[1] != q[1] || p[2] != q[2] || d > 2 || d < -2) ok = 0} exit !ok}'
}
TYPES="sport_bicycle sport_tricycle clock_school_mounted clock_cuckoo_mounted clock_halo_mounted clock_horns_mounted clock_grandfather clock_mantel clock_castle clock_angel clock_coffin cutlery_fork@0.25 toy_chest_blue toy_train toy_chest_pink pool_ducky_devil yard_chair_red laundry_sock_jar laundry_change pool_ball_sunset dungeon/chest restaurant/fridge_A med_dummy tool_box house_closet waiting_chair rocking_chair cutout_demon_medieval cutout_angel_modern med_tankard@0.3"
for t in $TYPES; do
	who="host Ben Cal"
	[ $t = med_tankard@0.3 ] && who="$who Dee"
	for w in $who; do
		l="$(line $w twin-look $t)"
		check "$t on $w's screen: he looks as the real one does, part for part, all the while (${l#twin-look * })" "echo '$l' | awk '{exit !(\$4 > 5 && \$6 == 0)}'"
	done
	sizes=$(for w in $who; do line $w twin-look $t | awk '{print $8; print $10}'; done | sort -u | tr '\n' ' ')
	check "...the same size on every screen, real and disguised ($sizes)" "[ $(wc -w <<< "$sizes") = 1 ] && [ '$sizes' != 'none ' ]"
	check "...he is turned the same way on every screen ($(for w in $who; do line $w twin-faces $t | cut -d' ' -f3- | tr '\n' ';'; done))" "for w in $who; do line \$w twin-faces $t; done | awk '{n++; for (i = 3; i <= 5; i++) {if (n == 1) a[i] = \$i; d = \$i - a[i]; if (d > 0.03 || d < -0.03) off = 1}} END {exit !(n == $(wc -w <<< "$who") && !off)}'"
	case $t in cutlery*) continue;; esac
	case $t in cutout_*)   # (another line each time, so his needn't be the real one's: but the same one for everybody)
		s=${t#cutout_}; s=${s%%_*}
		for w in host Ben Cal; do
			check "...and at its button and at his E it says a line of its own, the same one on $w's as on the host's ($(heard $w $t real); his $(heard $w $t disguise))" "[[ '$(heard $w $t real)' == cut_${s}_* && '$(heard $w $t disguise)' == cut_${s}_* ]] && alike '$(heard host $t real)' '$(heard $w $t real)' && alike '$(heard host $t disguise)' '$(heard $w $t disguise)'"
		done
		continue;;
	esac
	for w in host Ben Cal; do
		check "...and at E sounds as the real one does at its button on $w's ($(heard $w $t disguise); real $(heard $w $t real))" "[ '$(heard $w $t real)' != nothing ] && alike '$(heard $w $t real)' '$(heard $w $t disguise)'"
	done
done
for s in pickle chest train; do
	sizes=$(for w in host Ben Cal Dee; do line $w twin-size $s | cut -d' ' -f3-; done | sort -u)
	check "the map's own small $s is as large on all four screens ($(tr '\n' ' ' <<< "$sizes")m)" "[ $(wc -l <<< "$sizes") = 1 ] && [ '$sizes' != nothing ] && [ -n '$sizes' ]"
done
# (the last one all three heard: by address, on a busy computer, the first answers about the host's clock take seconds, and rides.gd then eases a joined
# game's clock over by 1 s in 20. A whistle in a round's first minute can be as far off as the rides are.)
whistles=$(for w in host Ben Cal; do grep -h '^twin-whistle' "$OUT/$w.log" | tr -d '\r' | awk -v w=$w '{l = $2} END {if (NR) print w, l}'; done)
check "the little train whistles at the same moment on every screen, once the clocks agree ($(tr '\n' ' ' <<< "$whistles"))" "awk '{n++; if (n == 1 || \$2 < a) a = \$2; if (n == 1 || \$2 > b) b = \$2} END {exit !(n == 3 && b - a < 0.35)}' <<< '$whistles'"
check "coming in after the button and his E, Dee hears neither of them ($(heard Dee med_tankard@0.3 real), $(heard Dee med_tankard@0.3 disguise))" "[ '$(heard Dee med_tankard@0.3 real)$(heard Dee med_tankard@0.3 disguise)' = nothingnothing ]"
check "Dee came in the middle" "grep -q '^twin-size' '$OUT/Dee.log'"
check "E was never refused" "! grep -q 'E refused' '$OUT'/*.log"
check "no script errors" "! grep -q 'SCRIPT ERROR' '$OUT'/*.log"
if [ $fail = 0 ]; then echo "ALL PASSED (logs in $OUT)"; else echo "SOME FAILED (logs in $OUT)"; fi
exit $fail
