#!/usr/bin/env bash
# Runs the test suites: every tests/test_*.gd and test_*.sh there is, so a new one is never forgotten.
#
#   GODOT=/path/to/godot tests/run_all.sh                       all of them, three at a time (about half an hour)
#   GODOT=/path/to/godot tests/run_all.sh props skills still    only these
#   ... --out=DIR   where the logs go            --lanes=2   how many at once
#   ... --record    write the pass counts of the suites that passed to tests/pass_counts.txt
#   ... --no-retry  don't give a failed suite its second go (on its own, at the end: some fail on a busy PC)
#
# A suite fails when it says so (a FAIL line, or its exit code), and also when:
#   - its log, or the log of any game it started, has a SCRIPT ERROR or a SHADER ERROR in it. A script error ends the
#     function it happens in, so the checks after it never run, and the suite used to say "0 failures";
#   - fewer checks passed than tests/pass_counts.txt says (checks went missing). More is fine: --record the new number;
#     ("varies" there: how many run depends on what the bots get up to, so the number is the least, set by hand);
#   - it hangs. Git's `timeout` doesn't stop anything on Windows, so this has a watchdog of its own.
# Every lane has a user folder of its own (settings, maps, caches), kept between runs so the bodies are built once:
# USERS=DIR says where. Nothing here touches the player's own settings.
set -u
cd "$(dirname "$0")/.."
export GODOT="${GODOT:-godot}"
OUT=""; LANES=3; RECORD=0; RETRY=1; ONLY=()
for a in "$@"; do
	case "$a" in
		--out=*) OUT="${a#*=}";;
		--lanes=*) LANES="${a#*=}";;
		--record) RECORD=1;;
		--no-retry) RETRY=0;;
		-*) echo "no such option: $a"; exit 2;;
		*) a="${a#tests/}"; a="${a#test_}"; ONLY+=("$a");;
	esac
done
OUT="${OUT:-$(mktemp -d)}"; mkdir -p "$OUT"; OUT="$(cd "$OUT" && pwd)"
USERS="${USERS:-${TMPDIR:-/tmp}/hh_suite_users}"; mkdir -p "$USERS"; USERS="$(cd "$USERS" && pwd)"
COUNTS=tests/pass_counts.txt
SUM="$OUT/summary.txt"; : > "$SUM"
rm -rf "$OUT/claims"; mkdir "$OUT/claims"

# These time things by the real clock, so they can't run faster than it (--fixed-fps 60 does the physics as fast as the PC can).
REAL_TIME=" prop_riding  skills power portals ride_props ride_gait movers_seen worn_and_shrunk band music map_vote even_pictures ball_floor thuds jingle_seen shove_seen touch_seen pulled "
# These start several copies of the game: one at a time, or they fight over the PC. (:relay = the same through a local relay)
NET_LANE="maps building multiplayer multiplayer:relay fall_net fall_net:relay next_round next_round:relay map_vote_net map_vote_net:relay stack_net stack_net:relay still wedged_net shove_net shove_net:relay gate_net gate_net:relay password_net password_net:relay visitors_net visitors_net:relay prop_tell_net prop_tell_net:relay twin_props_net twin_props_net:relay water_net water_net:relay movers_net movers_net:relay decks_net decks_net:relay comeback comeback:relay updater decoy_net decoy_net:relay skills_net skills_net:relay"

jobs_all() {   # every suite, the longest first (by the seconds in pass_counts.txt; an unknown one counts as long)
	{
		for f in tests/test_*.gd; do t=$(basename "$f" .gd); echo "${t#test_}"; done
		for f in tests/test_*.sh; do
			t=$(basename "$f" .sh); t="${t#test_}"; echo "$t.sh"
			case " $NET_LANE " in *" $t:relay "*) echo "$t.sh:relay";; esac
		done
	} | while read -r j; do echo "$(awk -v j="$j" '$1 == j {print $3; f = 1} END {if (!f) print 500}' "$COUNTS" 2>/dev/null || echo 500) $j"; done | sort -rn | awk '{print $2}'
}
wanted() {
	[ ${#ONLY[@]} -eq 0 ] && return 0
	local o; for o in "${ONLY[@]}"; do case "$1" in "$o"|"$o.sh"|"$o.sh:relay") return 0;; esac; done
	return 1
}
winpid() { cat "/proc/$1/winpid" 2>/dev/null; }
stop_tree() { if command -v taskkill >/dev/null 2>&1; then taskkill //F //T //PID "$2" >/dev/null 2>&1; else pkill -P "$1" 2>/dev/null; kill -9 "$1" 2>/dev/null; fi; }

# run_job JOB LANE TRY: runs one suite and writes its line in the summary. (its log: OUT/JOB.log, its games' logs in OUT/JOB_games)
run_job() {
	local job="$1" lane="$2" try="$3" name rc start secs limit=1500 pid wp quiet=0 size=-1 now why=() passed known errs
	name="${job//[.:]/_}"; [ "$try" -gt 1 ] && name="${name}_again"
	local log="$OUT/$name.log" games="$OUT/${name}_games" user="$USERS/lane$lane"
	mkdir -p "$games" "$user"
	start=$(date +%s)
	if [ "$job" = updater.sh ] && [ "$(uname -s)" != Linux ]; then
		echo "SKIPPED  updater.sh: it needs Linux and the export templates" >> "$SUM"; return 0
	fi
	(
		export APPDATA XDG_DATA_HOME TMPDIR="$games" PORT=$((7800 + 10 * lane + try)) RPORT=$((24800 + 10 * lane + try))
		export RELAY_PORT=$RPORT
		if command -v cygpath >/dev/null 2>&1; then APPDATA="$(cygpath -w "$user")"; else XDG_DATA_HOME="$user"; fi
		case "$job" in
			*.sh:relay) RELAY=1 exec bash "tests/test_${job%.sh:relay}.sh";;
			*.sh) exec bash "tests/test_${job%.sh}.sh";;
			*) case "$REAL_TIME" in *" $job "*) fast="";; *) fast="--fixed-fps 60";; esac
				[ "$job" = stairs_smooth ] && fast="--fixed-fps 144"   # (more pictures than physics steps, or there is nothing to smooth)
				exec "$GODOT" --headless $fast -s "res://tests/test_$job.gd";;
		esac
	) > "$log" 2>&1 &
	pid=$!; sleep 0.2; wp=$(winpid $pid)
	while kill -0 $pid 2>/dev/null; do
		sleep 1; now=$(($(date +%s) - start))
		if [ $now -gt $limit ]; then why+=("stopped after $limit s"); stop_tree $pid "$wp"; break; fi
		# (after a script error a suite often never gets to its quit: no need to sit out the whole limit)
		if [ $((now % 10)) = 0 ] && grep -aq 'SCRIPT ERROR' "$log"; then
			if [ "$(wc -c < "$log")" = "$size" ]; then quiet=$((quiet + 1)); else quiet=0; size=$(wc -c < "$log"); fi
			if [ $quiet -ge 12 ]; then why+=("hung after a script error"); stop_tree $pid "$wp"; break; fi
		fi
	done
	wait $pid; rc=$?; secs=$(($(date +%s) - start))
	passed=$(grep -acE '^PASS( |$)' "$log")
	[ "$passed" = 0 ] && passed=$(grep -aoE '^[0-9]+ passed' "$log" | awk '{n = $1} END {print n + 0}')
	known=$(awk -v j="$job" '$1 == j {print $2}' "$COUNTS" 2>/dev/null)
	errs=$(cat "$log" "$games"/*/*.log 2>/dev/null | grep -acE 'SCRIPT ERROR|SHADER ERROR')
	[ $rc -ne 0 ] && why+=("exit code $rc")
	grep -aqE '^FAIL( |$)' "$log" && why+=("$(grep -acE '^FAIL( |$)' "$log") failed")
	[ "$errs" -gt 0 ] && why+=("$errs script or shader errors")
	[ "$passed" = 0 ] && why+=("no check passed at all")
	[ -n "$known" ] && [ "$passed" -lt "$known" ] && why+=("only $passed checks passed, $known expected")
	local note=""; [ -z "$known" ] && note=" (not in pass_counts.txt yet)"
	[ -n "$known" ] && [ "$passed" -gt "$known" ] && note=" ($known in pass_counts.txt)"
	if [ ${#why[@]} -eq 0 ]; then
		if [ "$try" -gt 1 ]; then echo "FLAKY    $job: passed on its second go, on its own ($passed checks, $secs s): $log" >> "$SUM"
		else echo "ok       $job: $passed checks, $secs s$note" >> "$SUM"; fi
		echo "$job $passed $secs" >> "$OUT/counts.new"
		return 0
	fi
	local IFS=,; echo "FAILED   $job: ${why[*]} ($secs s): $log" >> "$SUM"
	[ "$try" = 1 ] && echo "$job" >> "$OUT/failed.txt"
	return 1
}

: > "$OUT/failed.txt"; : > "$OUT/counts.new"
QUEUE=(); NET=()
for j in $(jobs_all); do
	wanted "$j" || continue
	case "$j" in *.sh*) NET+=("$j");; *) QUEUE+=("$j");; esac
done
[ $((${#QUEUE[@]} + ${#NET[@]})) = 0 ] && { echo "no such suite: ${ONLY[*]}"; exit 2; }
lane() {   # takes the next suite nobody has taken, until there are none left
	local n="$1" j
	if [ "$n" = 1 ]; then for j in ${NET[@]+"${NET[@]}"}; do run_job "$j" 1 1; done; fi
	for j in ${QUEUE[@]+"${QUEUE[@]}"}; do mkdir "$OUT/claims/$j" 2>/dev/null && run_job "$j" "$n" 1; done
}
echo "logs in $OUT"
for n in $(seq "$LANES"); do lane "$n" & done
wait
bad=0
for j in $(cat "$OUT/failed.txt"); do
	if [ $RETRY = 1 ]; then run_job "$j" 1 2 || bad=$((bad + 1)); else bad=$((bad + 1)); fi
done
if [ $RECORD = 1 ]; then
	touch "$COUNTS"
	awk 'NR == FNR {if ($4 ~ /^varies/) kept[$1] = 1; else if (NF) old[$1] = $0; if ($4 ~ /^varies/) print; next} !($1 in kept) {print; delete old[$1]} END {for (k in old) print old[k]}' "$COUNTS" "$OUT/counts.new" | tr -d "\r" | sort > "$OUT/counts.all"
	cp "$OUT/counts.all" "$COUNTS"
fi
sort "$SUM"
if [ $bad = 0 ]; then echo "ALL SUITES PASSED"; else echo "$bad SUITE(S) FAILED"; fi
[ $bad = 0 ]
