#!/bin/bash
# A host on another map than the one the joiner starts on: the joiner must get it and play a round on it. A map of the
# player's own (test_map.json), then the ones that come with the game (tests/test_builtin_maps.gd: the rest about those).
# (bodies built in the background, as in the real game: without it a headless game stands still for seconds on each new look)
export HH_ASYNC_BODIES=1
GODOT=${GODOT:-godot}
PORT=${PORT:-7777}   # (another port, so several of these can run on one PC at once)
cd "$(dirname "$0")/.."
OUT=$(mktemp -d)
fails=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fails=$((fails+1)); fi; }
play() {   # the map's file, its name, a short name for the logs
	local host="$OUT/$3_host.log" ava="$OUT/$3_Ava.log"
	# (Battleground polished: 26 s to build with nothing on disk, for the host and then for the joiner. The game itself shares that among copies)
	timeout 240 "$GODOT" --headless -- --host --port=$PORT --any-copy --name=Abe --autobot --autostart=2 --hide=5 --hunt=25 --quit-after-round \
		--map=$1 --roles=Abe:angel,Ava:demon > "$host" 2>&1 &
	sleep 3
	timeout 180 "$GODOT" --headless -- --join=127.0.0.1 --port=$PORT --name=Ava --autobot --quit-after-round > "$ava" 2>&1
	wait
	check "$2: the joiner got the host's map" "grep -q '\[net\] map: $2 ' '$ava'"
	check "...a round was played on it" "grep -q 'round over' '$ava' && grep -q 'round started: 1 angel(s), 1 demon(s)' '$host'"
	check "...nobody was outside it, or taken for a cheater" "! grep -qE '\[host\] blocked|\[bounds\] put back' '$host' '$ava'"
	check "...no script errors" "! grep -q 'SCRIPT ERROR' '$host' '$ava'"
}
play res://tests/test_map.json "Test Arena" arena
play res://maps/lava_swamp.json "Lava Swamp" swamp
play res://maps/ash_island.json "Ash Island" island
play res://maps/snowed_in.json "Snowed In" snow
play res://maps/last_call.json "Last Call" street
play res://maps/restless_acre.json "Restless Acre" acre
play res://maps/undercroft.json "The Undercroft" undercroft
play res://maps/cloud_nine.json "Cloud Nine" clouds
play res://maps/last_resort.json "The Last Resort" resort
play res://maps/day_care.json "Cherub Day Care" nursery
play res://maps/everything_must_go.json "Everything Must Go" yardsale
play res://maps/well_done.json "Well Done" welldone
play res://maps/do_not_touch.json "Do Not Touch" museum
play res://maps/no_refunds.json "No Refunds" funfair
play res://maps/take_a_number.json "Take a Number" number
play res://maps/halo_works.json "Halo Works" halo_works
play res://maps/choir_practice.json "Choir Practice" choir
play res://maps/lost_and_found.json "Lost & Found" lostfound
play res://maps/battleground_polished.json "Battleground polished" battle
play res://maps/stairway_under_repair.json "Stairway Under Repair" stairway
if [ $fails -eq 0 ]; then echo "ALL PASSED"; else echo "FAILED (logs in $OUT)"; fi
exit $fails
