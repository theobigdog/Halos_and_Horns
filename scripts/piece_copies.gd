# A map's pieces are made once and kept as they stand (finished_pieces.gd). Making them is the slow part: half a minute for a big map, on one
# worker, for two threads can't share the building scripts. Two processes can. So the game runs copies of itself, without a window, and each makes
# a share. The game reads whatever is there and makes the rest itself, as ever: it never waits for a copy, and one that hangs or dies costs its share
# and nothing else. Nothing but a copy writes a finished piece.
#
#   start()     the game's side, from boot.gd: the map that comes first, if this build has not gone through it here yet
#   look(...)   ...and from main._map_work: the map that is on its way has pieces nobody has made (a guest: the host's)
#   tick(...)   ...and from main._process, in the menu with nobody waiting for anything: all the player's other maps, one after the other,
#               so that whichever is picked next is there already
#   next(...)   main._warm_pieces: which piece now? (one that a copy is at just now comes last)
#   stop()      a round begins, another map comes, the game closes
#   work()      a copy's side: its whole life. boot.gd calls it instead of loading the game, so a copy has no player, no settings to
#               save, no port, no updater, and starts no copies.
#
# Shares: all copies go through one list, the dearest first, and whoever makes a folder of that piece's name first has it. (Making a folder
# either works or fails, for one process at a time.) What needs the same building scripts goes to the same copy as long as it has any (`family`), for each
# copy has to read them again: a third of all its work was that. What the game took for itself the copies make as well, when there is nothing else left: the
# game writes nothing down. (Till Dec 31 they went home then: the second start after an update had a hundred pieces to make again, and took longer than the first.)
# Done: a map all of whose pieces are there gets a mark (`mark`), a file named after the build, the map's file as it is now, and the settings.
# The end: a copy's input is a pipe from the game, which the system closes when the game is gone, however it went. The copy
# reads it on a thread and ends itself there and then. Else when the list is done, or after LONGEST.
# What a windowless game gets wrong isn't kept: MultiFill (multi_fill.gd). A copy makes everything on one thread: without a window the
# engine's own lists of meshes and MultiMeshes aren't made for two (tried: places lost, errors, a crash).
# (Only scripts that are quick to read may be preloaded here: boot.gd reads this one before the loading screen is up.)
extends RefCounted

const SteamApi = preload("res://scripts/steam_api.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")
const Ahead = preload("res://scripts/finished_ahead.gd")

const ARG := "--make-pieces="       # the one user argument of a copy, and the folder it works in
const DIR := "user://piece_copies/"
const NOTE := "user://map_cache/ahead.json"
const JOB := "job.json"
const FIRST := "res://maps/playground.json"   # (map_data.gd BUILT_IN[0], which is a big script)
const LONGEST := 180.0              # seconds: no copy lives longer...
const LONGEST_QUIET := 1200.0       # ...and none that goes through the other maps
const LEAST_THREADS := 6            # (of the PC: with fewer there is none)
const MOST := 6                     # (a big map nobody has gone through, on eight cores: 11.4 s with four, 10.4 with five, 9.8 with six, 9.1 with eight; on four cores 15.9 with two, 13.5 with three, 12.7 with four)
const EACH_MB := 700                # memory a copy may come to...
const LEAVE_MB := 3000              # ...and what must be left free beside them (both first guesses)
# What a piece nobody has timed yet counts as (msec, Battleground's on a PC with 16 threads), by kind, or else by type.
const DEAR := {"tavern": 2700.0, "hell_market": 2200.0, "chapel": 1700.0, "hell_cottage": 1000.0, "dungeon/rubble_wood": 2900.0, "dungeon/rubble_large": 1200.0,
	"medieval/building_blacksmith_blue": 1900.0, "medieval/building_lumbermill_blue": 1600.0, "medieval/building_archeryrange_blue": 1200.0, "medieval/building_destroyed": 1000.0}
const USUAL := {"ground": 200.0, "building": 150.0, "model": 100.0, "prop": 50.0, "thing": 1500.0}
const FEW := 24                     # fewer pieces than this that nobody has made: not worth a copy, somebody is waiting
const ENOUGH := 60                  # a copy that has made so many ends with the map it is at: what the scripts remember of each adds up
const QUIET_AFTER := 8000           # msec with nothing going on before the other maps' turn (a first guess)
const QUIET_MOST := 3
const OURS := ".game"               # a claim's name goes on like this where the game took the piece...
const TOO := ".too"                 # ...and so where a copy makes that one as well
enum {OWN, ANY, LEFT}               # (`turns`)

static var _pids := []
static var _pipes := []             # their ends of the pipes, held: a copy whose pipe is closed ends itself
static var _dir := ""               # the folder of this run's copies
static var _mine := {}              # keys this game makes itself (`taken`)
static var helped := false          # copies ran, this run
static var map := ""                # the one the game is at (main._map_work)
static var _order := []             # the pieces' numbers as they are made...
static var _put_off := 0            # ...so many of them later than their turn
static var _lock := Mutex.new()     # (`taken` is asked on a worker)
static var _quiet := false          # those that run go through the other maps
static var _quiet_since := 0        # (tick)
static var _look_at := 0
static var _runs := 0
static var _swept := false
static var _left := []              # maps still to go through...
static var _asked := -1             # ...once a task has looked for them
static var _tries := {}             # map -> how often it was begun, this run


static func is_copy() -> bool:
	var a := OS.get_cmdline_user_args()
	return a.size() == 1 and a[0].begins_with(ARG) and DisplayServer.get_name() == "headless"


# The build this is: map_cache.gd's files are named after it.
static func build() -> String:
	var exe := OS.get_executable_path()
	return "%s %d %d" % [ProjectSettings.get_setting("application/config/version", ""), FileAccess.get_size(exe), FileAccess.get_modified_time(exe)]


# ---------------- the game's side ----------------

# Somebody playing the released game: no test, no tool, no run from source, nothing asked for on the command line (but to play over Steam).
static func _may() -> bool:
	return OS.has_feature("template") and DisplayServer.get_name() != "headless" and SteamApi.only_steam(OS.get_cmdline_user_args()) \
			and not "-s" in OS.get_cmdline_args() and not "--script" in OS.get_cmdline_args()


static func how_many(threads := OS.get_processor_count(), free := free_mb()) -> int:
	if threads < LEAST_THREADS:
		return 0
	return clampi(mini(threads / 2, (free - LEAVE_MB) / EACH_MB), 0, MOST)


# How much memory the PC has left, MB. (On Linux "free" leaves out what holds files read lately, nearly all there is after a while, and that goes the moment
# somebody needs it: "available" is what can be had.)
static func free_mb() -> int:
	if OS.get_name() == "Linux":
		var f := FileAccess.open("/proc/meminfo", FileAccess.READ)
		while f != null and not f.eof_reached():
			var l := f.get_line()
			if l.begins_with("MemAvailable:"):
				return l.get_slice(":", 1).to_int() >> 10
	return int(OS.get_memory_info().get("free", 0)) >> 20


# The mark of a map that this build has gone through here, with these graphics: all its pieces are there.
static func mark(path: String, quality: int) -> String:
	return ("%s %s %d %d %d" % [build(), path, FileAccess.get_modified_time(path), FileAccess.get_size(path), quality]).sha1_text() + ".made"


static func is_made(path: String, quality: int) -> bool:
	return FileAccess.file_exists(Ahead.dir + mark(path, quality)) or Ahead.is_there(packed_mark(path, quality))


# ...and of one with only a few missing when it was last on its way (`look`). Copies as the game starts would only take the processors from it: the
# game makes those few itself, and the quiet ones in the menu see to them (`tick`).
static func nearly(path: String, quality: int) -> String:
	return Ahead.dir + mark(path, quality).get_basename() + ".few"


# (...and of one all of whose pieces came with the game: tools/make_piece_pack.gd)
static func packed_mark(path: String, quality: int) -> String:
	return ("%s %d" % [path, quality]).sha1_text() + ".made"


# The list of a map's looks (looks_ahead.gd), beside its mark.
static func looks_file(path: String, quality: int) -> String:
	return Ahead.dir + mark(path, quality).get_basename() + ".looks"


# As the game starts, before any of its scripts are read. (A new player has no settings yet: the game's first map, then.)
static func start() -> void:
	if not _may():
		return
	var cfg := ConfigFile.new()
	cfg.load("user://settings.cfg")
	for path in [str(cfg.get_value("maps", "last", "")), str(cfg.get_value("maps", "home", "")), FIRST]:
		if path != "" and FileAccess.file_exists(path):
			var q := clampi(int(cfg.get_value("options", "graphics", 1)), 0, 2)
			if not is_made(path, q) and not FileAccess.file_exists(nearly(path, q)):
				launch(how_many(), {"maps": [path]})
			return


# A map somebody is waiting for, or will be: so many of its pieces have no file (from main._map_work, with the map read).
static func look(path: String, missing: int) -> void:
	map = path
	if not _may():
		return
	var few := nearly(path, load("res://scripts/graphics.gd").quality)
	var made := Ahead.dir + mark(path, load("res://scripts/graphics.gd").quality)
	if missing > 0 and FileAccess.file_exists(made):
		DirAccess.remove_absolute(made)   # (they were all there once, and something took some away)
	if missing < FEW:
		if missing > 0 and not FileAccess.file_exists(few):
			var f := FileAccess.open(few, FileAccess.WRITE)
			if f != null:
				f.close()
		return
	if FileAccess.file_exists(few):
		DirAccess.remove_absolute(few)
	if _quiet:
		stop()
	if running() == 0:
		stop()
		launch(how_many(), {"maps": [path], "quality": load("res://scripts/graphics.gd").quality})   # (a voted map isn't the remembered one)


# Now and then, from main._process. `quiet`: the menu or the lobby is up, and nobody waits for anything.
static func tick(quiet: bool) -> void:
	var now := Time.get_ticks_msec()
	if not quiet:
		_quiet_since = now
		_asked = -1   # (a map may be saved meanwhile)
		if _quiet:
			stop()
	if now < _look_at:
		return
	_look_at = now + 1000
	if not _pids.is_empty():
		if running() == 0:
			stop()
			_asked = -1
		return
	if now - _quiet_since < QUIET_AFTER or not _may() or how_many() == 0:
		return
	if _asked == -1:   # (on a task: a shared folder may lie on a drive that takes its time)
		_left.clear()
		_asked = BgTasks.add(_find.bind(load("res://scripts/graphics.gd").quality), "maps still to make")
	elif WorkerThreadPool.is_task_completed(_asked) and not _left.is_empty():
		var todo_now := _left.filter(func(p): return _tries.get(p, 0) < 2)
		_left.clear()
		if todo_now.is_empty():
			return
		_tries[todo_now[0]] = int(_tries.get(todo_now[0], 0)) + 1
		if launch(clampi(how_many(), 0, mini(QUIET_MOST, OS.get_processor_count() >> 3)), {"maps": todo_now, "quality": load("res://scripts/graphics.gd").quality, "longest": LONGEST_QUIET, "looks": true}) > 0:
			_quiet = true


# The maps with no mark or no list of looks.
static func _find(quality: int, among := maps()) -> void:
	var LooksAhead = load("res://scripts/looks_ahead.gd")
	_left = among.filter(func(p): return not is_made(p, quality) or not (FileAccess.file_exists(looks_file(p, quality)) or LooksAhead.comes_along(p, quality)))
	if map in _left:   # (the one he was at comes first: what the game made of it while he waited was not kept)
		_left.erase(map)
		_left.push_front(map)


# All maps there are, those last changed first and the game's own last.
static func maps() -> Array:
	var MapData = load("res://scripts/map_data.gd")
	var out := []
	for d: String in [MapData.USER_DIR, MapData.shared_dir]:
		if d != "" and DirAccess.dir_exists_absolute(d):
			for n in DirAccess.get_files_at(d):
				if n.ends_with(".json"):
					out.append([FileAccess.get_modified_time(d.path_join(n)), d.path_join(n)])
	out.sort_custom(func(a, b): return a[0] > b[0])
	return out.map(func(e): return e[1]) + MapData.BUILT_IN


# Starts them. Gives back how many run. `job`: what the settings on disk don't say ("maps": their files, "quality", "longest"; for tests "cache").
static func launch(n: int, job := {}, args := PackedStringArray()) -> int:
	if n <= 0:
		return 0
	_runs += 1
	_dir = DIR + "%d_%d_%d/" % [OS.get_process_id(), int(Time.get_unix_time_from_system()), _runs]
	_sweep()
	if DirAccess.make_dir_recursive_absolute(_dir) != OK:
		return 0
	if not job.is_empty():
		var f := FileAccess.open(_dir + JOB, FileAccess.WRITE)
		f.store_string(JSON.stringify(job))
		f.close()
	for i in n:
		var a := PackedStringArray(["--headless", "--quiet", "--log-file", ProjectSettings.globalize_path(_dir + "copy%d.log" % (i + 1))])
		a.append_array(args)
		a.append_array(["--", ARG + _dir])
		var got := OS.execute_with_pipe(OS.get_executable_path(), a, false)
		if got.is_empty():
			break
		_pids.append(int(got["pid"]))
		_pipes.append(got)
	if _pids.is_empty():
		_remove(_dir)
		_dir = ""
		return 0
	helped = true
	_quiet = false
	print("boot: %d copies of the game make the map's pieces" % _pids.size())
	return _pids.size()


# How many were started and haven't been seen to end (`running` asks the system, a moment's work each).
static func at_work() -> int:
	return _pids.size()


static func running() -> int:
	return _pids.filter(func(p): return OS.is_process_running(p)).size()


# `yes`: false while the game itself is still starting, which drops the map that isn't there yet.
static func stop(yes := true) -> void:
	if _pids.is_empty() or not yes:
		return
	var cut := 0
	for p: int in _pids:
		if OS.is_process_running(p):   # (only ever one of ours: the system may have given an old number to somebody else)
			OS.kill(p)
			cut += 1
	var t := Time.get_ticks_msec()
	while running() > 0 and Time.get_ticks_msec() - t < 200:   # (their files can't be removed while the system still tidies them up)
		OS.delay_msec(2)
	if cut > 0:
		_drop_parts(_pids)
	var said := PackedStringArray()
	for n in DirAccess.get_files_at(_dir):
		if n.begins_with("said"):
			said.append(FileAccess.get_file_as_string(_dir.path_join(n)))
	print("boot: the copies are done (%d stopped before their end): %s" % [cut, "; ".join(said)])
	_lock.lock()
	_pids.clear()
	_pipes.clear()
	_mine.clear()
	_remove(_dir)
	_dir = ""
	_quiet = false
	_lock.unlock()


# Files a copy was in the middle of when it was stopped.
static func _drop_parts(pids: Array) -> void:
	var cache := NOTE.get_base_dir()
	for n in DirAccess.get_files_at(cache) if DirAccess.dir_exists_absolute(cache) else PackedStringArray():
		if ".part" in n and int(n.get_slice(".part", 1)) in pids:
			DirAccess.remove_absolute(cache.path_join(n))


static func _remove(d: String) -> void:
	if d == "" or not DirAccess.dir_exists_absolute(d):
		return
	for n in DirAccess.get_directories_at(d):
		DirAccess.remove_absolute(d.path_join(n))
	for n in DirAccess.get_files_at(d):
		DirAccess.remove_absolute(d.path_join(n))
	DirAccess.remove_absolute(d)


# What games that were killed have left.
static func _sweep() -> void:
	if _swept:
		return
	_swept = true
	var cache := NOTE.get_base_dir()
	for n in DirAccess.get_files_at(cache) if DirAccess.dir_exists_absolute(cache) else PackedStringArray():
		if n.contains(".part") and Time.get_unix_time_from_system() - FileAccess.get_modified_time(cache.path_join(n)) > 3600.0:
			DirAccess.remove_absolute(cache.path_join(n))
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for n in DirAccess.get_directories_at(DIR):
		if Time.get_unix_time_from_system() - n.get_slice("_", 1).to_float() > 3600.0:
			_remove(DIR.path_join(n))


# This piece is mine to make, unless somebody else has said so first.
static func _claim(file: String, how := "") -> bool:
	return DirAccess.make_dir_absolute(_dir.path_join(file.left(20) + how)) == OK


# Is a copy at this piece, with nothing to show for it yet? If none is, and it has no file, it's this game's from here on.
static func taken(p: Dictionary, land := {}) -> bool:
	if _pids.is_empty():
		return false
	var Finished = load("res://scripts/finished_pieces.gd")
	return taken_file(Finished.path(Finished.key(p, land)))


static func taken_file(file: String) -> bool:
	_lock.lock()
	var at_it := false
	if not _pids.is_empty() and not _mine.has(file) and not Ahead.is_there(file):
		at_it = not _claim(file)
		if not at_it:
			_mine[file] = true
			_claim(file, OURS)   # (so that a copy writes it down when it has time: `_make_all`)
	_lock.unlock()
	return at_it


# Takes the next of a round's props from the list: the first that no copy is at just now.
static func next_kind(kinds: Array) -> String:
	if not _pids.is_empty() and not _quiet:
		var Finished = load("res://scripts/finished_pieces.gd")
		for i in mini(kinds.size(), 12):
			if not taken_file(Finished.path(Finished.look_key(kinds[i]))):
				return kinds.pop_at(i)
	return kinds.pop_front()


# The number of the piece to make as the `i`th of these. A piece put off comes back once: if it still isn't there then, it's made here.
static func next(pieces: Array, i: int, land: Dictionary) -> int:
	if i == 0:
		_order = []
		_put_off = 0
	if _order.is_empty():
		if _pids.is_empty() or _quiet:
			return i
		_order = range(pieces.size())
	var kinds: Array = load("res://scripts/map_pieces.gd").MADE_AHEAD
	while i + _put_off < pieces.size() and pieces[_order[i]]["type"] in kinds and taken(pieces[_order[i]], land):
		_order.append(_order.pop_at(i))
		_put_off += 1
	return _order[i]


# ---------------- a copy's side ----------------

static func work() -> void:
	var began := Time.get_ticks_msec()
	Engine.print_to_stdout = false   # (nobody reads what it says: a full pipe would hold it for good)
	Engine.print_error_messages = false
	_dir = OS.get_cmdline_user_args()[0].trim_prefix(ARG)
	var told := _told()
	var longest := float(told.get("longest", LONGEST))
	var watch := Thread.new()
	watch.start(_till_the_game_goes)
	var clock := Thread.new()
	clock.start(func():
		while Time.get_ticks_msec() - began < longest * 1000.0:
			OS.delay_msec(500)
		_end())
	_make_all(told)
	_end()   # (a script error in there ends that alone, and comes here)


static func _make_all(told: Dictionary) -> void:
	var MapCache = load("res://scripts/map_cache.gd")
	var MapData = load("res://scripts/map_data.gd")
	var MultiFill = load("res://scripts/multi_fill.gd")
	for s in ["props_ahead", "models", "map_pieces", "title_stage"]:   # (never main.gd: half of all there is to read)
		load("res://scripts/%s.gd" % s)
	var read := Time.get_ticks_msec()
	var quality := _settings(told)
	MapCache.enabled = true
	load("res://scripts/finished_pieces.gd").writes = true
	var made := 0
	var of := 0
	var ours := {}   # the families this copy has read the scripts of
	for path: String in told.get("maps", []):
		var m: Dictionary = MapData.load_file(path)
		if m.is_empty():
			continue
		var land: Dictionary = m.get("terrain", {})
		var list := todo(m)
		of += list.size()
		for turn: Array in turns(list):
			for e: Array in turn[1]:
				if MultiFill.lost:
					break   # (it went wrong without a window: nothing it makes from here on is kept)
				if Ahead.is_there(e[1]):
					continue
				if turn[0] == OWN and not ours.has(e[4]):
					if not _claim("family_" + str(e[4]).sha1_text()):
						continue
					ours[e[4]] = true
				if not (_claim(e[1]) if turn[0] != LEFT else DirAccess.dir_exists_absolute(_dir.path_join(e[1].left(20) + OURS)) and _claim(e[1], TOO)):
					continue
				made += 1
				for n: Node in _nodes(e, m, land):
					n.free()
		if list.all(func(e): return Ahead.is_there(e[1])):   # (else somebody is still at one: the last to look sees them all)
			Ahead.store_file(Ahead.dir + mark(path, quality), [path, [], {}, 1])
			if told.get("looks", false) and not MultiFill.lost and not FileAccess.file_exists(looks_file(path, quality)) and _claim(looks_file(path, quality).get_file()):
				_list_looks(list, m, land, path, quality)
		if made >= ENOUGH or MultiFill.lost:
			break
	var f := FileAccess.open(_dir + "said%d.txt" % OS.get_process_id(), FileAccess.WRITE)
	if f == null:
		return   # (told to stop meanwhile)
	f.store_string("scripts read by %d ms, %d of %d made by %d ms, %d kept%s%s%s" % [read, made, of, Time.get_ticks_msec(), load("res://scripts/finished_pieces.gd").written,
			", %d writes tried again" % Ahead.tried_again if Ahead.tried_again > 0 else "", ", PLACES LOST" if MultiFill.lost else "",
			", MAIN.GD READ TOO" if ResourceLoader.has_cached("res://scripts/main.gd") else ""])
	f.close()


# The order a copy goes through that list in, several times: first what the map itself needs and then what only a round may bring, and of each what belongs to
# this copy's families or to nobody's yet, what needs no scripts to speak of, and whatever nobody is at. In the end what the game took.
static func turns(list: Array) -> Array:
	var out := []
	for l: Array in [list.filter(func(e): return not e[5]), list.filter(func(e): return e[5])]:
		out.append([OWN, l.filter(func(e): return e[4] != "")])
		out.append([ANY, l.filter(func(e): return e[4] == "")])
		out.append([ANY, l])
	out.append([LEFT, list])
	return out


# Whose building scripts does it need? "": next to none, as the ground. (Only a guess from its name: whoever guesses wrong reads a script more.)
static func family(what) -> String:
	if what is Array:
		return "building " + str(what[1]) if what[0] == "title" else str(what[0])
	if what is Dictionary and what["type"] == "building":
		var owner: String = load("res://scripts/building_owners.gd").OF.get(what["kind"], "")
		return "building " + (owner if owner != "" else str(what["kind"]))
	var id := str(what) if what is String else str(what.get("model", ""))
	return id.get_slice("/", 0) if "/" in id else id.get_slice("@", 0).get_slice("_", 0)


# What one line of `todo` stands for, made or put back from its file.
static func _nodes(e: Array, m: Dictionary, land: Dictionary) -> Array:
	load("res://scripts/models.gd").festive = e[2]
	var out := []
	if e[3] is String:
		out = load("res://scripts/props_ahead.gd").make([e[3]], 1)
	elif e[3] is Dictionary:
		out = [load("res://scripts/map_pieces.gd").node(e[3], land)]
	elif e[3][0] == "title":
		out = [load("res://scripts/title_stage.gd").part(e[3][1])]
	else:
		out = load("res://scripts/map_pieces.gd").round_about(m)
	return out.filter(func(n): return n != null)


# All the looks of a map whose pieces are all there, in one file (looks_ahead.gd).
static func _list_looks(list: Array, m: Dictionary, land: Dictionary, path: String, quality: int) -> void:
	var LooksAhead = load("res://scripts/looks_ahead.gd")
	var looks := {}
	var texts := {}
	var mats := {}
	var about := false
	for e: Array in list:
		if e[3] is Array and e[3][0] != "title":
			if about:
				continue   # (round_about makes all of it at once)
			about = true
		for n: Node in _nodes(e, m, land):
			LooksAhead.of(n, looks, texts, mats)
			n.free()
	LooksAhead.write(looks_file(path, quality), path, looks, texts)


static func _told() -> Dictionary:
	var got = JSON.parse_string(FileAccess.get_file_as_string(_dir + JOB)) if FileAccess.file_exists(_dir + JOB) else null
	return got if got is Dictionary else {}


# The settings the pieces are made for. (Only read. If they change meanwhile, the files have names nobody asks for: map_cache.gd `key`.)
static func _settings(told: Dictionary) -> int:
	var cfg := ConfigFile.new()
	cfg.load("user://settings.cfg")
	var q := clampi(int(told.get("quality", cfg.get_value("options", "graphics", 1))), 0, 2)   # (graphics.gd `apply`)
	load("res://scripts/graphics.gd").quality = q
	load("res://scripts/effects.gd").quality = q
	var Models = load("res://scripts/models.gd")
	Models.set_grime(q >= 1)
	Models.smooth_on = q >= 1
	Models.entry("")
	load("res://scripts/sfx.gd").setup_bus()   # (a fountain's splash plays on one of them, and where there is none the engine says "Master")
	if told.has("cache"):
		load("res://scripts/map_cache.gd").dir = str(told["cache"])
	return q


# What a map needs: [how dear it is, its file, snow or not, what it is, its `family`, does only a round bring it?], the dearest first; what only a round may bring comes last.
# What it is: a piece, a prop's kind, or a list: ["title", a part of the title's set], ["hills" or "scenery", ...] (map_pieces.round_about).
static func todo(m: Dictionary) -> Array:
	var MapCache = load("res://scripts/map_cache.gd")
	var MapPieces = load("res://scripts/map_pieces.gd")
	var PropLib = load("res://scripts/prop_library.gd")
	var Models = load("res://scripts/models.gd")
	var Finished = load("res://scripts/finished_pieces.gd")
	var took: Dictionary = MapCache.took_before()
	var snow: bool = m["weather"] == "snow"
	var land: Dictionary = m.get("terrain", {})
	var seen := {}
	var first := []
	var later := []
	var put := func(to: Array, k: String, what, kind: String, type: String) -> void:
		var file: String = Finished.path(k)
		if seen.has(file):
			return
		seen[file] = true
		to.append([float(took.get(MapCache.short(k), DEAR.get(kind, USUAL.get(type, 50.0)))), file, Models.festive, what, family(what), is_same(to, later)])
	Models.festive = false
	for part in load("res://scripts/title_stage.gd").SET:
		put.call(first, Finished.thing_key(["title", part]), ["title", part], part, "thing")
	Models.festive = snow
	for what: Array in MapPieces.about(m):
		put.call(first, Finished.thing_key(what), what, what[0], "thing")
	for p: Dictionary in m["pieces"]:
		if p["type"] in MapPieces.MADE_AHEAD:
			put.call(first, Finished.key(p, land), p, str(p.get("kind", p.get("model", ""))), p["type"])
		elif p["type"] == "prop":
			var kind := str(PropLib.placed(p))
			put.call(first, Finished.look_key(kind), kind, kind, "prop")
	for kind in PropLib.scatter_names():
		put.call(later, Finished.look_key(str(kind)), str(kind), str(kind), "prop")
	for l: Array in [first, later]:
		l.sort_custom(func(a, b): return a[0] > b[0])
	return first + later


# The pipe says nothing as long as the game runs, and that it is closed when it is gone.
static func _till_the_game_goes() -> void:
	while not OS.read_buffer_from_stdin(1).is_empty():
		pass
	_end()


static func _end() -> void:
	OS.kill(OS.get_process_id())   # (at once: it has nothing to save, and nobody waits for it)
