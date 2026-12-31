# After an update the pieces of a map are made again, every one (map_cache.gd: its files belong to one build of the game, because any
# script may have changed): half a minute for a big map, on one worker, for two threads can't share the building scripts. Two
# processes can. So the first start of a new build runs copies of itself, without a window, and each makes a share of the
# remembered map's pieces and of a round's props and writes the usual files. The game reads whatever is there and makes the
# rest itself, as ever: it never waits for a copy, and one that hangs or dies costs its share and nothing else.
# Only the build's own scripts ever make a piece, so nothing old can be left over.
#
#   start()     the game's side, from boot.gd: starts them, if there is a reason to
#   look(m)     ...and from main._map_work: a map this PC has never built (a guest: the host's)
#   next(...)   main._warm_pieces: which piece now? (one that a copy is at just now comes last)
#   stop()      a round begins, another map comes, the game closes
#   work()      a copy's side: its whole life. boot.gd calls it instead of loading the game, so a copy has no player, no settings to
#               save, no port, no updater, and starts no copies.
#
# Shares: all copies go through one list, the dearest first (what each piece took last time is in map_cache.gd's note), and
# whoever makes a folder of that piece's name first has it. (Making a folder either works or fails, for one process at a time.)
# The end: a copy's input is a pipe from the game, which the system closes when the game is gone, however it went. The copy
# reads it on a thread and ends itself there and then. Else when the list is done, or after LONGEST.
# What a windowless game gets wrong isn't kept: MultiFill (multi_fill.gd). A copy makes everything on one thread: without a window the
# engine's own lists of meshes and MultiMeshes aren't made for two (tried: places lost, errors, a crash).
# (Only scripts that are quick to read may be preloaded here: boot.gd reads this one before the loading screen is up.)
extends RefCounted

const SteamApi = preload("res://scripts/steam_api.gd")

const ARG := "--make-pieces="       # the one user argument of a copy, and the folder it works in
const DIR := "user://piece_copies/"
const NOTE := "user://map_cache/ahead.json"
const JOB := "job.json"
const LONGEST := 180.0              # seconds: no copy lives longer
const LEAST_THREADS := 6            # (of the PC: with fewer there is none)
const MOST := 5
const EACH_MB := 700                # memory a copy may come to...
const LEAVE_MB := 3000              # ...and what must be left free beside them (both first guesses)
# What a piece nobody has timed yet counts as (msec, Battleground's on a PC with 16 threads), by kind, or else by type.
const DEAR := {"tavern": 2700.0, "hell_market": 2200.0, "chapel": 1700.0, "hell_cottage": 1000.0, "dungeon/rubble_wood": 2900.0, "dungeon/rubble_large": 1200.0,
	"medieval/building_blacksmith_blue": 1900.0, "medieval/building_lumbermill_blue": 1600.0, "medieval/building_archeryrange_blue": 1200.0, "medieval/building_destroyed": 1000.0}
const USUAL := {"ground": 200.0, "building": 150.0, "model": 100.0, "prop": 50.0}
const LITTLE_MS := 5000.0           # all of the last map's pieces took less than this: no need of any
const FEW := 40                     # a map with fewer kinds of pieces isn't worth it

static var _pids := []
static var _pipes := []             # their ends of the pipes, held: a copy whose pipe is closed ends itself
static var _dir := ""               # the folder of this run's copies
static var _mine := {}              # keys this game makes itself (`taken`)
static var helped := false          # copies ran, this run
static var map := ""                # the one the game is at (main._map_work)...
static var _noted := ""             # ...and the one this build has made here before
static var _order := []             # the pieces' numbers as they are made...
static var _put_off := 0            # ...so many of them later than their turn
static var _lock := Mutex.new()     # (`taken` is asked on a worker)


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
			and not "-s" in OS.get_cmdline_args() and not "--script" in OS.get_cmdline_args() and _pids.is_empty() and _dir == ""


static func how_many(threads := OS.get_processor_count(), free_mb := int(OS.get_memory_info().get("free", 0)) >> 20) -> int:
	if threads < LEAST_THREADS:
		return 0
	return clampi(mini((threads - 2) / 3, (free_mb - LEAVE_MB) / EACH_MB), 0, MOST)


static func start() -> void:
	if not _may() or not FileAccess.file_exists("user://settings.cfg"):
		return
	var was = JSON.parse_string(FileAccess.get_file_as_string(NOTE)) if FileAccess.file_exists(NOTE) else null
	if was is Dictionary and str(was.get("build", "")) == build():
		_noted = str(was.get("map", ""))
		return   # (this build has made a map here; `look` sees to another one)
	var took = was.get("took") if was is Dictionary else null
	if took is Dictionary and not took.is_empty() and took.values().reduce(func(a, b): return a + float(b), 0.0) < LITTLE_MS:
		return   # (a small map: made before a copy has read its scripts)
	launch(how_many())


# A map somebody is waiting for, or will be: has this build ever made its pieces? (From main._map_work, with the map read.) Not if hardly a
# kind of them has a file: those that are quick to make never have one, so none at all would be too much to ask.
static func look(m: Dictionary, path: String) -> void:
	map = path
	if path == _noted or not _may():
		return
	var counts: Array = await load("res://scripts/off_main.gd").run(_there.bind(m), "what this map has", true)
	if counts[1] >= FEW and counts[0] * 10 < counts[1] and _may():
		launch(how_many(), {"map": path})   # (a voted map isn't the remembered one)


# [how many kinds of this map's pieces have a file, how many kinds there are]
static func _there(m: Dictionary) -> Array:
	var MapCache = load("res://scripts/map_cache.gd")
	var Main = load("res://scripts/main.gd")
	var Models = load("res://scripts/models.gd")
	var was: bool = Models.festive
	Models.festive = m["weather"] == "snow"
	var seen := {}
	var files := 0
	for p: Dictionary in m["pieces"]:
		if p["type"] in Main.MADE_AHEAD:
			var k: String = MapCache.key(p, m.get("terrain", {}))
			if not seen.has(k):
				seen[k] = true
				files += int(FileAccess.file_exists(MapCache._path(k)))
	Models.festive = was
	return [files, seen.size()]


# Starts them. Gives back how many run. `job`: what the settings on disk don't say ("map": its file, "quality"; for tests "cache" and "longest").
static func launch(n: int, job := {}, args := PackedStringArray()) -> int:
	if n <= 0:
		return 0
	_dir = DIR + "%d_%d/" % [OS.get_process_id(), int(Time.get_unix_time_from_system())]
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
	print("boot: %d copies of the game make the map's pieces" % _pids.size())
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
	for p: int in _pids:
		_drop_parts(p)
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
	_lock.unlock()


# Files a copy was in the middle of when it was stopped.
static func _drop_parts(pid: int) -> void:
	var cache := NOTE.get_base_dir()
	for n in DirAccess.get_files_at(cache) if DirAccess.dir_exists_absolute(cache) else PackedStringArray():
		if n.ends_with(".part%d" % pid):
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
static func _claim(file: String) -> bool:
	return DirAccess.make_dir_absolute(_dir.path_join(file.left(20))) == OK


# Is a copy at this piece, with nothing to show for it yet? If none is, and it has no file, it's this game's from here on.
static func taken(p: Dictionary, land := {}) -> bool:
	_lock.lock()
	var at_it := false
	if not _pids.is_empty():
		var MapCache = load("res://scripts/map_cache.gd")
		var k: String = MapCache.key(p, land)
		var file: String = MapCache._path(k)
		if not _mine.has(k) and not FileAccess.file_exists(file):
			at_it = not _claim(file.get_file())
			if not at_it:
				_mine[k] = true
	_lock.unlock()
	return at_it


# The number of the piece to make as the `i`th of these. A piece put off comes back once: if it still isn't there then, it's made here.
static func next(pieces: Array, i: int, land: Dictionary) -> int:
	if i == 0:
		_order = []
		_put_off = 0
	if _order.is_empty():
		if _pids.is_empty():
			return i
		_order = range(pieces.size())
	var kinds: Array = load("res://scripts/main.gd").MADE_AHEAD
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
	var MultiFill = load("res://scripts/multi_fill.gd")
	var PropsAhead = load("res://scripts/props_ahead.gd")
	var Models = load("res://scripts/models.gd")
	var Main = load("res://scripts/main.gd")
	var read := Time.get_ticks_msec()
	var job := _job(told)
	if not job.is_empty():
		MapCache.enabled = true
		load("res://scripts/finished_pieces.gd").writes = true
		var land: Dictionary = job["map"].get("terrain", {})
		var list := todo(job["map"])
		var made := 0
		for e: Array in list:
			if MultiFill.lost:
				break   # (it went wrong without a window: nothing it makes from here on is kept)
			Models.festive = e[2]
			var file: String = MapCache._path(e[1])
			if FileAccess.file_exists(file) or not _claim(file.get_file()):
				continue
			made += 1
			if e[3] is String:
				for n: Node in PropsAhead.make([e[3]], 1):
					n.free()
				continue
			var p: Dictionary = e[3]
			var node: Node = Main._piece_node(p, land)
			if node != null:
				node.free()
		var f := FileAccess.open(_dir + "said%d.txt" % OS.get_process_id(), FileAccess.WRITE)
		if f == null:
			return   # (told to stop meanwhile)
		f.store_string("scripts read by %d ms, %d of %d made by %d ms, %d kept%s" % [read, made, list.size(), Time.get_ticks_msec(), MapCache.misses, ", PLACES LOST" if MultiFill.lost else ""])
		f.close()


static func _told() -> Dictionary:
	var got = JSON.parse_string(FileAccess.get_file_as_string(_dir + JOB)) if FileAccess.file_exists(_dir + JOB) else null
	return got if got is Dictionary else {}


# The remembered map, with the settings its pieces are made for. (Only read. If they change meanwhile, the files have
# names nobody asks for: map_cache.gd `key`.)
static func _job(told: Dictionary) -> Dictionary:
	var cfg := ConfigFile.new()
	cfg.load("user://settings.cfg")
	var MapData = load("res://scripts/map_data.gd")
	var m := {}
	for path in [str(told["map"])] if told.has("map") else [str(cfg.get_value("maps", "last", "")), str(cfg.get_value("maps", "home", ""))]:
		m = MapData.load_file(path)
		if not m.is_empty():
			break
	var q := clampi(int(told.get("quality", cfg.get_value("options", "graphics", 1))), 0, 2)   # (graphics.gd `apply`)
	load("res://scripts/graphics.gd").quality = q
	load("res://scripts/effects.gd").quality = q
	var Models = load("res://scripts/models.gd")
	Models.set_grime(q >= 1)
	Models.smooth_on = q >= 1
	Models.entry("")
	if told.has("cache"):
		load("res://scripts/map_cache.gd").dir = str(told["cache"])
	return {"map": m} if not m.is_empty() else {}


# What there is to make: [what it took last time, its key, snow or not, the piece (or the prop's kind)], the dearest first; the props that a
# round only may bring come last. Without those known to be quick: they never have a file.
static func todo(m: Dictionary) -> Array:
	var MapCache = load("res://scripts/map_cache.gd")
	var Main = load("res://scripts/main.gd")
	var PropLib = load("res://scripts/prop_library.gd")
	var Models = load("res://scripts/models.gd")
	var took: Dictionary = MapCache.took_before()
	var snow: bool = m["weather"] == "snow"
	var land: Dictionary = m.get("terrain", {})
	var seen := {}
	var first := []
	var later := []
	var put := func(to: Array, what, asked: Dictionary, festive: bool) -> void:
		Models.festive = festive
		var k: String = MapCache.key(asked, land)
		if seen.has(k):
			return
		seen[k] = true
		var ms := float(took.get(MapCache.short(k), DEAR.get(asked.get("kind", asked.get("model", "")), USUAL.get(asked["type"], 50.0))))
		if ms >= MapCache.SLOW_MS:
			to.append([ms, k, festive, what])
	for kind in ["chapel", "den"]:   # (the title's: title_stage.gd)
		put.call(first, {"type": "building", "kind": kind, "pos": [0, 0, 0]}, {"type": "building", "kind": kind}, false)
	for p: Dictionary in m["pieces"]:
		if p["type"] in Main.MADE_AHEAD:
			put.call(first, p, p, snow)
		elif p["type"] == "prop":
			var kind: String = PropLib.placed(p)
			put.call(first, kind, {"type": "prop", "kind": kind}, snow)
	for kind in PropLib.scatter_names():
		put.call(later, str(kind), {"type": "prop", "kind": str(kind)}, snow)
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
