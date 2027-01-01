# Makes two files for a release, in assets/pieces/ (not in git: the release workflow runs this before it exports, and anyone may run it here):
#   pieces.ids    an id for every kind of map piece and prop, and for all that a map can say about one (a look, a color, a size, a style...): a hash of what
#                 the code makes of it. The finished pieces that a player's PC keeps are named after it, so an update throws away what it changed and
#                 nothing else (scripts/finished_ids.gd).
#   pieces.pack   the finished pieces, props' looks, scenery, hills and title set of the maps that come with the game (scripts/finished_ahead.gd PACK), so
#                 that a new player has them at once, and everybody after an update.
#   <godot console exe> --headless -s res://tools/make_piece_pack.gd                  both, the maps at every graphics setting
#   ... -- --quality=1        the maps at these settings only: 0 Low, 1 Medium, 2 High. (Medium is what a new player starts with, Low with a laptop's own
#                             graphics. What is the same in two of them is in there once: all three are 208 MB, Medium alone 171)
#   ... -- --maps=0           the ids alone
#   ... -- --ids=0            the maps alone, with the ids that are there
#   ... -- --shuffle=7        the kinds in another order: every id has to come out as before (what the scripts remember from kind to kind must not count)
#   ... -- --jobs=3           that many Godots at once; else by the cores
#   ... -- --check            makes nothing: is everything there that should be, and whole? (exit code 1 if not)
#
# How: this one writes down all there is to make and starts copies of itself (--worker) that each take the next thing nobody has. Each of them makes
# everything on one thread: without a window the engine loses meshes made on two (finished_ahead.gd `may`). And each has one graphics setting for its
# whole life: the building scripts remember what they made, and at which setting they don't say.
extends SceneTree

const Ids = preload("res://scripts/finished_ids.gd")
const Ahead = preload("res://scripts/finished_ahead.gd")
const TO := "res://assets/pieces/"
const WORK := "user://piece_pack/"
const MADE := WORK + "made/"
const TIGHT := WORK + "tight/"
const LEVEL := 19    # (zstd, as make_body_pack.gd)
const NAMES := ["Low", "Medium", "High"]

# ---- what is tried of each kind, for the ids ----

# What a map may say about a piece (map_data.gd `clean`), and the values it is tried with. A number instead of a list: every one from 0 up to the last there is.
const ALL := 999
const OF_BUILDINGS := {"size": [[1.3, 1.2, 1.15], [2.0, 2.0, 2.0], [0.8, 1.0, 1.0], [1.0, 1.0, 2.5], [4.7, 1.8, 1.0]], "color": ["#b04a4a"], "repeat": [3], "still": [true], "dry": [true],
		"fire": ["out", "dusk"], "tub_lights": ["off", "dusk"], "tub_color": ["blue", "aqua", "green", "violet", "pink", "red", "amber", "white"], "tub_jets": ["off"], "no_bars": [true], "no_sign": [true],
		"beam": ["flame"], "gloom": [true], "sign": ["Grace & Sons", ""], "tempo": ALL, "bright": [0, 15], "lie": ["flat"],
		"stamp": ["star", "heart", "smile", "flower", "halo", "horns", "arrow", "check", "bolt", "moon", "paw"]}
const OF_MODELS := {"size": [[1.3, 1.2, 1.15]], "repeat": [3, 9], "repeat2": [4], "color": ["#b04a4a"], "style": ALL, "fringe": [false], "lit": [true], "broken": [true], "inside": ALL, "hours": ALL,
		"letters": ALL, "sign": ["Halo & Sons", ""], "plate": ["H4L0"], "streets": ["Harp Street|Ash Lane"], "bright": [0, 15], "lights": [true], "flicker": [3]}
const OF_GROUND := {"color": ["#b04a4a"], "wear": ALL, "style": ALL, "grow": ALL, "rough": [true], "edge": [0.4], "smooth": [0.5], "straight": [5, 10], "blend": [false], "round": [60, [30, 0, 80, 0]],
		"crop": [[0.4, 0.0, 0.3, 0.0]], "bend": [90.0, -180.0], "cut": [[0.0, 45.0]], "cells": ["11011/10111/11111/11110"]}
const OF_PROPS := {"scale": [0.5, 1.7], "color": ["#b04a4a"], "state": ALL, "canvas": ALL, "frame": ALL, "picture": ALL}
const CHOICES := ["fire", "tub_lights", "tub_color", "lie", "stamp"]   # (of the lists: each value has its own id, for each may have its own code)
const OF_PAINTINGS := ["canvas", "frame", "picture"]   # (said all three in the name of one, the usual ones too: paintings.gd)
const GROUNDS := [[4.0, 0.3, 4.0], [11.0, 0.6, 7.5], [2.6, 1.0, 0.3], [38.0, 0.3, 26.0]]
const ON_HILLS := [["res://maps/battleground_polished.json", [7, 0, -9], 0], ["res://maps/lava_swamp.json", [-13, 0.4, 11], 65]]   # (a map's hills, and where on them)

var _t0 := 0
var _jobs := 1
var _qualities := [0, 1, 2] # the maps are made at (--quality)
var _wait := []             # workers still to start: [what they do, at which setting]
var _pids := []
var _then := Callable()     # what comes when all of them are done
var _lots := []
var _step := 0
var _lost := []             # what went wrong


func _initialize() -> void:
	_t0 = Time.get_ticks_msec()
	_go.call_deferred()


func _go() -> void:
	var a := {}
	for x in OS.get_cmdline_user_args():
		a[x.get_slice("=", 0).trim_prefix("--")] = x.get_slice("=", 1) if "=" in x else "1"
	load("res://scripts/prop_library.gd").scatter_names()   # (made up once, of the props there are by then: before any map brings paintings of its own)
	if a.has("worker"):
		if a["worker"] == "ids":
			_work_on_ids(int(a["q"]))
		else:
			_work_on_maps(int(a["q"]))
		_leave(0)
		return
	if a.has("check"):
		_leave(_check())
		return
	if a.has("quality"):
		_qualities = Array(a["quality"].split(",")).map(func(q): return clampi(int(q), 0, 2))
		_qualities.sort()
	if str(a.get("maps", "1")) == "0":
		_qualities = []
	var with_ids := str(a.get("ids", "1")) != "0"
	_jobs = maxi(1, int(a.get("jobs", clampi(OS.get_processor_count() / 2, 1, 8))))
	_wipe(WORK)
	for d in [WORK + "claims", MADE, TIGHT, TO]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
	for f in [Ids.FILE, Ahead.PACK] if with_ids else [Ahead.PACK]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	if not with_ids:
		_make_maps()
		return
	_lots = lots()
	if a.has("shuffle"):
		seed(int(a["shuffle"]))
		_lots.shuffle()
	var f := FileAccess.open(WORK + "lots", FileAccess.WRITE)
	f.store_var(_lots)
	f.close()
	print("[piece_pack] %d kinds and more to try, %d at once" % [_lots.size(), _jobs])   # (never two workers at one kind: what a script remembers of it stays the same)
	for q in [2, 1, 0]:
		for i in _jobs:
			_wait.append(["ids", q])
	_then = _gather_ids


func _process(_delta: float) -> bool:
	if _then.is_null():
		return false
	_pids = _pids.filter(func(p): return OS.is_process_running(p))
	while _pids.size() < _jobs and not _wait.is_empty():
		var what: Array = _wait.pop_front()
		_step += 1
		var ask := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--log-file", ProjectSettings.globalize_path(WORK + "worker%d.log" % _step), "-s", "res://tools/make_piece_pack.gd", "--",
				"--worker=" + what[0], "--q=%d" % what[1]]
		if what[0] == "squeeze":
			ask = ["--headless", "--path", ProjectSettings.globalize_path(WORK + "packer"), "-s", "res://squeeze_pieces.gd", "--", "--in=" + ProjectSettings.globalize_path(MADE),
					"--out=" + ProjectSettings.globalize_path(TIGHT), "--part=%d/%d" % [what[1], _jobs]]
		_pids.append(OS.create_process(OS.get_executable_path(), ask))
	if _pids.is_empty():
		var next := _then
		_then = Callable()
		next.call()
	else:
		OS.delay_msec(50)
	return false


func _leave(code: int) -> void:
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(code)


func _seconds() -> float:
	return (Time.get_ticks_msec() - _t0) / 1000.0


static func _wipe(d: String) -> void:
	if not DirAccess.dir_exists_absolute(d):
		return
	for n in DirAccess.get_directories_at(d):
		_wipe(d.path_join(n))
	for n in DirAccess.get_files_at(d):
		DirAccess.remove_absolute(d.path_join(n))
	DirAccess.remove_absolute(d)


# A worker's last word, read back by the first (one that died leaves none).
static func _note(name: String, what: Dictionary) -> void:
	var f := FileAccess.open(WORK + "%s_%d.note" % [name, OS.get_process_id()], FileAccess.WRITE)
	f.store_var(what)
	f.store_var("whole")


func _notes(name: String, of: int) -> Array:
	var out := []
	for n in DirAccess.get_files_at(WORK):
		if n.begins_with(name + "_") and n.ends_with(".note"):
			var f := FileAccess.open(WORK + n, FileAccess.READ)
			var what = f.get_var()
			if str(f.get_var()) == "whole":
				out.append(what)
	if out.size() < of:
		_lost.append("%d of %d workers died (their logs: %s)" % [of - out.size(), of, ProjectSettings.globalize_path(WORK)])
	return out


# ---------------- the ids: what there is to try ----------------

# Lots of [type, kind, samples]. A sample: [what it is for, the thing itself, is it snowing, at which settings, on which hills (ON_HILLS, or -1)].
# What it is for: [what is said ("": nothing; two together: a list of both), the value if that is a choice, the look if each has its own].
# The thing: a piece as a map has it, a prop's name, or ["title", part], ["scenery", a map], ["hills", a map].
static func lots() -> Array:
	var HB = load("res://scripts/hollow_buildings.gd")
	var out := []
	for k: String in HB.KINDS:
		out.append(["building", k, _building(k)])
	for k: String in load("res://scripts/models.gd").ids():
		out.append(["model", k, _model(k)])
	for i in load("res://scripts/ground_block.gd").KINDS.size():
		out.append(["ground", i, _ground(i)])
	for k: String in load("res://scripts/prop_library.gd").type_names():
		out.append(["prop", k, _prop(k)])
	for t: String in ["shrine", "bouncy", "bouncy_super"]:
		var samples := []
		for i in int(_clean({"type": t, "look": ALL}).get("look", 0)) + 1:
			samples.append_array(_bare(_clean({"type": t, "look": i}), i))
		out.append([t, t, samples])
	out.append_array(_things())
	out.sort_custom(func(a, b): return a[2].size() > b[2].size())   # (the longest first, or one worker is at it when all the others are done)
	return out


# A piece as the map reader lets it through ({}: it doesn't).
static func _clean(p: Dictionary, and_say := {}) -> Dictionary:
	var q := {"pos": [3, 0, 4]}
	q.merge(p, true)
	q.merge(and_say, true)
	return load("res://scripts/map_data.gd").clean_piece(q)


static func _bare(p: Dictionary, look) -> Array:
	return [[["", null, look], p, false, [0, 1, 2], -1], [["", null, look], p, true, [2], -1]]


static func _building(k: String) -> Array:
	var out := []
	var twos := []
	for look in int(_clean({"type": "building", "kind": k, "look": ALL}).get("look", 0)) + 1:
		var p := _clean({"type": "building", "kind": k, "look": look})
		var words := _words(p, OF_BUILDINGS)
		if load("res://scripts/hollow_buildings.gd").is_of(k, "Blankets"):
			words.append(["drape", null, {"drape": _hanging()}])
		out.append_array(_bare(p, look) + _one_by_one(p, words, look))
		twos.append_array(_two_by_two(p, words + [["snow", null, {}]], look))
	return out + twos


# (a blanket hung over something: blanket_props_drape.gd)
static func _hanging() -> String:
	var Drape = load("res://scripts/blanket_props_drape.gd")
	var size: Vector2 = load("res://scripts/blanket_props.gd").cloth_size(Vector3.ONE)
	var n: Vector2i = Drape.points(size)
	var at := PackedVector3Array()
	for j in n.y:
		for i in n.x:
			at.append(Vector3((i / (n.x - 1.0) - 0.5) * size.x, 0.4 - 0.6 * absf(i / (n.x - 1.0) - 0.5), (j / (n.y - 1.0) - 0.5) * size.y))
	return Drape.pack(at, size)


static func _model(k: String) -> Array:
	var out := []
	var looks := []
	for look in 8:
		out.append_array(_bare(_clean({"type": "model", "model": k, "look": look}), look))
		if look > 0:
			looks.append(["look", null, {"look": look}])
	var p := _clean({"type": "model", "model": k})
	var words := _words(p, OF_MODELS)
	return out + _one_by_one(p, words, null) + _two_by_two(p, words + [["snow", null, {}]] + looks, null)


static func _ground(look: int) -> Array:
	var out := []
	for size in GROUNDS:
		out.append_array(_bare(_clean({"type": "ground", "look": look, "size": size}), null))
	var p := _clean({"type": "ground", "look": look, "size": GROUNDS[0]})
	var words := _words(p, OF_GROUND)
	for i in ON_HILLS.size():
		words.append(["hills", null, {"hills": i}])
	return out + _one_by_one(p, words, null) + _two_by_two(p, words + [["snow", null, {}]], null)


static func _prop(k: String) -> Array:
	var PropLib = load("res://scripts/prop_library.gd")
	var p := _clean({"type": "prop", "prop": k})
	if p.is_empty():   # (a map has it as something else by now: asked for by its name alone)
		return [[["", null, null], k, false, [0, 1, 2], -1], [["", null, null], k, true, [2], -1]]
	var words := _words(p, OF_PROPS)
	var out := _bare(p, null) + _one_by_one(p, words, null) + _two_by_two(p, words + [["snow", null, {}]], null)
	for s: Array in out:
		s[1] = str(PropLib.placed(s[1]))
	return out


# What may be said of this very piece: [what, the value if it is a choice, how a map says it].
static func _words(p: Dictionary, say: Dictionary) -> Array:
	var out := []
	var takes := {}
	if p["type"] != "ground":   # (all at once first, to see what it takes. A ground piece may take one or another, but not both)
		var all := {}
		for what: String in say:
			all[what] = say[what] if say[what] is int else say[what][0]
		takes = _clean(p, all)
	for what: String in say:
		if not takes.is_empty() and not takes.has(what):
			continue
		var each: bool = say[what] is int
		for v in range(int(_clean(p, {what: ALL}).get(what, -1)) + 1) if each else say[what]:
			var said := {what: v}
			if what == "cells":
				said["cell"] = 1.0
			var q := _clean(p, said)
			if what in OF_PAINTINGS or q.has(what) and (not each or q[what] == v):
				out.append([what, q.get(what, v) if each or what in CHOICES else null, said])
	return out


# (Of several values that share an id only the first is made at every setting, the others at High.)
static func _one_by_one(p: Dictionary, words: Array, look) -> Array:
	var out := []
	var known := {}
	for w: Array in words:
		var s := _sample([w[0], w[1], look], p, [w], [0, 1, 2] if w[1] != null or not known.has(w[0]) else [2])
		if not s.is_empty():
			known[w[0]] = true
			out.append(s)
	return out


# Each two of them, at High only: the last value of each, but every look.
static func _two_by_two(p: Dictionary, words: Array, look) -> Array:
	var out := []
	var last := {}
	for w: Array in words:
		last[w[0]] = w
	for i in words.size():
		for j in i:
			var a: Array = words[j]
			var b: Array = words[i]
			if a[0] == b[0] or not is_same(last[a[0]], a) or not is_same(last[b[0]], b) and b[0] != "look" or a[0] == "snow" and b[0] == "look":   # (the bare one has been out in the snow in every look)
				continue
			var s := _sample([[a[0], b[0]], null, b[2]["look"] if b[0] == "look" else look], p, [a, b], [2])
			if not s.is_empty():
				out.append(s)
	return out


static func _sample(what_for: Array, p: Dictionary, words: Array, at: Array) -> Array:
	var said := {}
	var hills := -1
	var snow := false
	for w: Array in words:
		if w[0] == "hills":
			hills = w[2]["hills"]
			said["pos"] = ON_HILLS[hills][1]
			said["rot"] = [0, ON_HILLS[hills][2], 0]
		elif w[0] == "snow":
			snow = true
		else:
			said.merge(w[2])
	var q := _clean(p, said)
	for w: Array in words:
		if not w[0] in ["hills", "snow"] and not w[0] in OF_PAINTINGS and not q.has(w[0]):   # (the two don't go together)
			return []
	return [what_for, q, snow, at, hills]


# Scenery (of a map of another size, name, ground, outline, in the snow, with hills), hills of each sort, the parts of the title's set.
static func _things() -> Array:
	var MapData = load("res://scripts/map_data.gd")
	var Terrain = load("res://scripts/terrain.gd")
	var out := []
	var shaped: Dictionary = MapData.load_file("res://maps/cloud_nine.json")
	var land: Dictionary = Terrain.generate("meadow", 28.0, 3)
	for b: String in MapData.BACKDROPS:
		var samples := []
		for and_say: Dictionary in [{}, {"size": 41.0, "name": "Ash", "ground_color": "#806040"}, {"outline": shaped["outline"], "size": shaped["size"]}, {"weather": "snow"}, {"weather": "snow", "snowed": true},
				{"terrain": land}]:
			var m := {"backdrop": b, "size": 28.0, "pieces": [{"type": "building", "kind": "chapel", "pos": [20, 0, 21], "look": 0}, {"type": "model", "model": "medieval/tent", "pos": [-18, 0, 17]}]}
			m.merge(and_say, true)
			samples.append([["", null, null], ["scenery", MapData.clean(m)], false, [0, 1, 2], -1])
		out.append(["scenery", b, samples])
	var hills := []
	for b: String in Terrain.BIOMES:
		land = Terrain.generate(b, 28.0, 3)
		for weather in ["clear", "snow"]:
			hills.append([["", null, null], ["hills", MapData.clean({"size": 28.0, "weather": weather, "terrain": land})], false, [0, 1, 2], -1])
	out.append(["hills", "hills", hills])
	for part: String in load("res://scripts/title_stage.gd").SET:
		out.append(["title", part, [[["", null, null], ["title", part], false, [0, 1, 2], -1]]])
	return out


# ---------------- the ids: a worker's side ----------------

static func settings(q: int) -> void:
	load("res://scripts/graphics.gd").quality = q
	load("res://scripts/effects.gd").quality = q
	var Models = load("res://scripts/models.gd")
	Models.set_grime(q >= 1)
	Models.smooth_on = q >= 1
	Models.entry("")
	load("res://scripts/ground_mix.gd").globals()
	load("res://scripts/sfx.gd").setup_bus()   # (the splash of a fountain says which of the game's own channels it plays on: without them the engine makes that "Master")


# What two makings of the same thing must not differ in: the clock that lights keep time with. (The rest: finished_writer.gd `state`.)
static func _hold_still() -> void:
	load("res://scripts/disco.gd").preview_time = 0.0
	load("res://scripts/finished_pieces.gd").writes = true


func _work_on_ids(q: int) -> void:
	settings(q)
	_hold_still()
	var all: Array = FileAccess.open(WORK + "lots", FileAccess.READ).get_var()
	var lands := ON_HILLS.map(func(e): return load("res://scripts/map_data.gd").load_file(e[0])["terrain"])
	var found := {}
	var made := 0
	for i in all.size():
		if DirAccess.make_dir_absolute(WORK + "claims/%d_%d" % [q, i]) == OK:
			found[i] = _states(all[i], q, lands)
			made += all[i][2].size()
	_note("ids", {"q": q, "found": found})
	print("[piece_pack] %s: %d made in %.0f s; can't be kept: %s" % [NAMES[q], made, _seconds(), load("res://scripts/finished_writer.gd").why])


# The hash of each sample at this setting ("-": not made).
static func _states(l: Array, q: int, lands: Array) -> PackedStringArray:
	var out := PackedStringArray()
	var plain := {}       # a building's look -> its hash with nothing said about it
	var sized := false    # it comes out another way at another size
	for s: Array in l[2]:
		var what: Array = s[0]
		var h := "-"
		if q in s[3] and not (l[0] == "building" and what[0] is Array and "size" in what[0] and not sized):   # (`list_of` leaves those two out: time lost)
			h = state(s, lands[s[4]] if s[4] >= 0 else {})
			if l[0] == "building" and what[0] is String and not s[2]:
				if what[0] == "":
					plain[what[2]] = h
				elif what[0] == "size":
					sized = sized or h != plain[what[2]]
		out.append(h)
	return out


static func state(s: Array, land := {}) -> String:
	var Models = load("res://scripts/models.gd")
	Models.festive = s[2] or s[1] is Array and s[1][0] != "title" and s[1][1]["weather"] == "snow"
	var n := _made(s[1], land)
	var out: String = load("res://scripts/finished_writer.gd").state(n, load("res://scripts/finished_pieces.gd")._facts_of(s[1]) if s[1] is Dictionary else {})
	if n != null:
		n.free()
	Models.festive = false
	return out


# One copy of it, standing nowhere.
static func _made(what, land: Dictionary) -> Node3D:
	if what is String:
		return load("res://scripts/prop_library.gd").made_visual(what)
	var Main = load("res://scripts/main.gd")
	if what is Dictionary:
		var n: Node3D = Main._make_piece(what, land)
		if n != null and land.is_empty():
			n.position = Vector3.ZERO
			n.rotation = Vector3.ZERO
		return n
	match what[0]:
		"title":
			return load("res://scripts/title_stage.gd")._make_part(what[1])
		"hills":
			return Main._bare_hills(what[1], load("res://scripts/terrain.gd").unpack(what[1]["terrain"]))
	var both: Array = Main._round_about(what[1])
	if both[0] != null:
		both[0].free()
	return both[1]


# ---------------- the ids: put together ----------------

func _gather_ids() -> void:
	var got := [{}, {}, {}]     # setting -> lot -> its hashes
	for note: Dictionary in _notes("ids", _step):
		got[note["q"]].merge(note["found"])
	if not Ids.write(Ids.FILE, list_of(_lots, got, _lost)):
		_lost.append("not written: " + Ids.FILE)
	print("[piece_pack] %d ids, %.2f MB, after %.0f s" % [_count, FileAccess.get_size(Ids.FILE) / 1e6, _seconds()])
	if _qualities.is_empty() or not _lost.is_empty():
		_end()
		return
	_make_maps()


static var _count := 0

# What the file of ids holds (finished_ids.gd). `lost`: what has no hash goes in there.
static func list_of(all: Array, got: Array, lost: Array) -> Dictionary:
	var slots := {}             # [type, what is said] -> kind -> [value, look] -> hashes
	var plain := {}             # a building -> [look, setting] -> its hash with nothing said about it
	var by_size := {}           # the buildings that come out another way at another size
	for i in all.size():
		var l: Array = all[i]
		for j in l[2].size():
			var s: Array = l[2][j]
			var at := [l[0], s[0][0]]
			if not slots.has(at):
				slots[at] = {}
			var kinds: Dictionary = slots[at]
			if not kinds.has(l[1]):
				kinds[l[1]] = {}
			var one := [s[0][1], s[0][2]]     # (the value if it is a choice, the look)
			if not kinds[l[1]].has(one):
				kinds[l[1]][one] = PackedStringArray()
			for q: int in s[3]:
				var h: String = got[q][i][j] if got[q].has(i) else ""
				if h == "":
					lost.append("no hash of %s %s" % [l[0], l[1]])
				kinds[l[1]][one].append(h)
				if l[0] == "building" and s[0][0] is String:
					if s[0][0] == "" and not s[2]:
						plain[[l[1], s[0][2], q]] = h
					elif s[0][0] == "size" and h != plain[[l[1], s[0][2], q]]:
						by_size[l[1]] = true
	var of := {}
	var two := {"model": {"look": {"snow": 0}}}
	_count = 0
	for at: Array in slots:
		var type: String = at[0]
		if not of.has(type):
			of[type] = {}
			for what: String in load("res://scripts/map_cache.gd").UNSEEN + ["type", "pos", "rot", "look", Ids.KIND.get(type, "kind")] + (["size", "cell"] if type == "ground" else []):
				of[type][what] = 0
		var into := {}
		for kind in slots[at]:
			var sized: bool = type != "building" or by_size.has(kind)
			if at[1] is String and at[1] == "size" and not sized:
				into[kind] = 0
			elif not (at[1] is Array and "size" in at[1] and not sized):
				into[kind] = _numbers(slots[at][kind], _own(type, str(kind)))
				_count += slots[at][kind].size()
		if at[1] is String:
			of[type][at[1]] = into
		else:
			if not two.has(type):
				two[type] = {}
			if not two[type].has(at[1][0]):
				two[type][at[1][0]] = {}
			two[type][at[1][0]][at[1][1]] = into
	return {"of": of, "two": two}


# What is written in the script of a building that has one of its own goes into its ids as well: a change there may show in none of the samples (at another
# size, or with three choices at once), and a player's old pieces would stay as they were without anybody noticing.
static var _texts := {}

static func _own(type: String, kind: String) -> String:
	var part: String = load("res://scripts/building_owners.gd").OF.get(kind, "") if type == "building" else ""
	if part == "":
		return ""
	if not _texts.has(part):
		_texts[part] = FileAccess.get_file_as_string(load("res://scripts/hollow_buildings.gd")._part(part).resource_path).replace("\r", "").md5_text()
	return _texts[part]


# One kind's ids: a number; one for each look; one for each value; one for each look of each value.
static func _numbers(of: Dictionary, own := "") -> Variant:
	var out = null
	for one: Array in of:
		var id := (",".join(of[one]) + own).md5_buffer().decode_s64(0)
		if "-" in of[one] and one[0] == null and of[one].count("-") == of[one].size():
			id = 0   # (none was made)
		if one[0] != null and out == null:
			out = {}
		if one[1] == null:
			if one[0] == null:
				return id
			out[one[0]] = id
			continue
		var list = out if one[0] == null else out.get(one[0])
		if list == null:
			list = PackedInt64Array()
		list.resize(maxi(list.size(), one[1] + 1))
		list[one[1]] = id
		if one[0] == null:
			out = list
		else:
			out[one[0]] = list
	return out


# ---------------- the maps ----------------

# What a map needs: a key (finished_pieces.gd) -> what it is: a piece, a prop's kind, or ["title", a part]. (But its scenery and its hills, whose keys
# main._round_about makes: `_about`.) Leaves the festive lights as the map has them.
static func _needs(m: Dictionary) -> Dictionary:
	var Finished = load("res://scripts/finished_pieces.gd")
	var Models = load("res://scripts/models.gd")
	var PropLib = load("res://scripts/prop_library.gd")
	var types: Array = load("res://scripts/map_pieces.gd").MADE_AHEAD
	var land: Dictionary = m.get("terrain", {})
	var out := {}
	Models.festive = false
	for part: String in load("res://scripts/title_stage.gd").SET:
		out[Finished.thing_key(["title", part])] = ["title", part]
	Models.festive = m["weather"] == "snow"
	var kinds := {}
	for p: Dictionary in m["pieces"]:
		if p["type"] in types:
			out[Finished.key(p, land)] = p
		elif p["type"] == "prop":
			kinds[str(PropLib.placed(p))] = true
	for kind in PropLib.scatter_names():   # (what a round may bring besides)
		kinds[str(kind)] = true
	for kind: String in kinds:
		out[Finished.look_key(kind)] = kind
	return out


# It has no id: its file would go by the build, and no player's game has this one's.
static func _by_build(k: String) -> bool:
	return k.ends_with(load("res://scripts/map_cache.gd").version())


func _make_maps() -> void:
	for q: int in _qualities:
		for i in _jobs:
			_wait.append(["maps", q])
	_then = _after_maps


# A piece may be missing though nothing is wrong with it: its file couldn't be written just then (finished_ahead.gd store_file). Whatever is missing is made once more. (What can't be kept has
# a file, too, that says so.)
var _once_more := false

func _after_maps() -> void:
	var path_of: Callable = load("res://scripts/finished_pieces.gd").path
	var gone := {}
	for q: int in _qualities:
		settings(q)
		for path: String in load("res://scripts/map_data.gd").BUILT_IN:
			for k: String in _needs(load("res://scripts/map_data.gd").load_file(path)):
				if not _by_build(k) and not FileAccess.file_exists(MADE + path_of.call(k)):
					gone[path_of.call(k)] = k.get_slice("\n", 0)
	if gone.is_empty() or _once_more:
		_squeeze()
		return
	_once_more = true
	print("[piece_pack] made once more: ", gone.values().slice(0, 20))
	for n: String in gone:
		DirAccess.remove_absolute(WORK + "claims/" + n)
	_make_maps()


func _work_on_maps(q: int) -> void:
	var MapData = load("res://scripts/map_data.gd")
	var MapCache = load("res://scripts/map_cache.gd")
	var Finished = load("res://scripts/finished_pieces.gd")
	var Models = load("res://scripts/models.gd")
	var Main = load("res://scripts/main.gd")
	settings(q)
	_hold_still()
	MapCache.enabled = true
	MapCache.dir = MADE
	var about := {}
	for path: String in MapData.BUILT_IN:
		var m: Dictionary = MapData.load_file(path)
		var land: Dictionary = m.get("terrain", {})
		var needs := _needs(m)
		for k: String in needs:
			if _by_build(k) or DirAccess.make_dir_absolute(WORK + "claims/" + Finished.path(k)) != OK:
				continue
			var what = needs[k]
			if what is String:
				if not Finished.has_look(what):
					Finished.keep_look(what, load("res://scripts/prop_library.gd").made_visual)
				continue
			var n: Node
			if what is Array:
				Models.festive = false
				n = load("res://scripts/title_stage.gd").part(what[1])
				Models.festive = m["weather"] == "snow"
			else:
				MapCache._tried[MapCache.key(what, land)] = true   # (the files of its own, of the meshes alone, nobody needs beside these)
				n = Main._piece_node(what, land)
			if n != null:
				n.free()
		if DirAccess.make_dir_absolute(WORK + "claims/%d_%s" % [q, path.get_file()]) == OK:
			var known: Dictionary = Finished._open.duplicate()
			for n: Node in Main._round_about(m):
				if n != null:
					n.free()
			about[path] = Finished._open.keys().filter(func(k): return not known.has(k))
	_note("maps", {"q": q, "about": about})
	print("[piece_pack] the maps at %s: %d kept in %.0f s; can't be kept: %s" % [NAMES[q], Finished.written, _seconds(), load("res://scripts/finished_writer.gd").why])


var _about := {}     # [setting, a map] -> the keys of its scenery and hills

# All of it packed tighter (squeeze_pieces.gd, in a project of its own: the level is a project's setting, read as it starts).
func _squeeze() -> void:
	for note: Dictionary in _notes("maps", _jobs * _qualities.size()):
		for path: String in note["about"]:
			_about[[note["q"], path]] = note["about"][path]
	print("[piece_pack] %d files made after %.0f s" % [DirAccess.get_files_at(MADE).size(), _seconds()])
	DirAccess.make_dir_recursive_absolute(WORK + "packer")
	DirAccess.copy_absolute("res://tools/squeeze_pieces.gd", WORK + "packer/squeeze_pieces.gd")
	var f := FileAccess.open(WORK + "packer/project.godot", FileAccess.WRITE)
	f.store_string("config_version=5\n\n[application]\n\nconfig/name=\"piece packer\"\n\n[compression]\n\nformats/zstd/compression_level=%d\nformats/zstd/long_distance_matching=true\n" % LEVEL)
	f.close()
	for i in _jobs:
		_wait.append(["squeeze", i])
	_then = _put_together


func _put_together() -> void:
	var MapData = load("res://scripts/map_data.gd")
	var path_of: Callable = load("res://scripts/finished_pieces.gd").path
	var order := {}          # a file -> how long it is, in the order they will be read
	var of := {}             # setting -> the files it needs
	var marks := []
	var by_build := {}
	for q: int in _qualities:
		settings(q)
		of[q] = {}
		for path: String in MapData.BUILT_IN:
			var whole: bool = _about.has([q, path])
			var needs := _needs(MapData.load_file(path))
			if needs.is_empty():   # (an error in there. Without this the pack came out all but empty, with every map called whole: Jan 1)
				_lost.append("%s at %s: nobody knows what it needs" % [path, NAMES[q]])
				whole = false
			for k: String in needs.keys() + _about.get([q, path], []):
				if _by_build(k):
					by_build[k.get_slice("\n", 0)] = true
					whole = false
					continue
				var data = Ahead.read_file(TIGHT + path_of.call(k))
				if data == null:
					var l := "not made at %s: %s" % [NAMES[q], k.get_slice("\n", 0)]
					if not l in _lost:
						_lost.append(l)
					whole = false
					continue
				for name: String in [path_of.call(k)] + data[1].filter(func(r): return r.size() > 5).map(func(r): return r[5]):
					order[name] = FileAccess.get_size(TIGHT + name)
					of[q][name] = true
			if whole:
				marks.append(("%s %d" % [path, q]).sha1_text() + ".made")
	if not write_pack(Ahead.PACK, TIGHT, order.keys(), marks, {"qualities": _qualities, "about": _about}):
		_lost.append("not written: " + Ahead.PACK)
	for k in by_build:
		print("[piece_pack] goes by the build, so not in here: ", k)
	print("[piece_pack] %d pieces and parts, %d of %d maps whole, %.1f MB, after %.0f s" % [order.size(), marks.size(), MapData.BUILT_IN.size() * _qualities.size(), FileAccess.get_size(Ahead.PACK) / 1e6, _seconds()])
	for some in range(1, 1 << _qualities.size()):   # (what it would weigh with fewer settings)
		var which := range(_qualities.size()).filter(func(i): return some >> i & 1).map(func(i): return _qualities[i])
		var bytes := 0
		for name: String in order:
			if which.any(func(q): return of[q].has(name)):
				bytes += order[name]
		print("[piece_pack]    %s: %.1f MB" % [" and ".join(PackedStringArray(which.map(func(q): return NAMES[q]))), bytes / 1e6])
	_end()


# One file of these files in `from`: where its list starts, then every one of them, then the list (finished_ahead.gd `_list_pack`). `marks`: names that only
# have to be there. `more`: for `_check`.
static func write_pack(to: String, from: String, files: Array, marks: Array, more := {}) -> bool:
	var rows := []           # [name as a number, where, how long]
	var f := FileAccess.open(to, FileAccess.WRITE)
	if f == null:
		return false
	f.store_64(0)
	for name: String in files:
		var b := FileAccess.get_file_as_bytes(from + name)
		rows.append([name.left(15).hex_to_int(), f.get_position(), b.size()])
		f.store_buffer(b)
	for name: String in marks:
		rows.append([name.left(15).hex_to_int(), 0, 0])
	rows.sort_custom(func(a, b): return a[0] < b[0])
	for i in range(1, rows.size()):
		if rows[i][0] == rows[i - 1][0]:   # (two names that begin alike: one of ten to the ten or so)
			return false
	var at := f.get_position()
	var list := to + ".list"
	Ahead.store_file(list, [PackedInt64Array(rows.map(func(r): return r[0])), PackedInt64Array(rows.map(func(r): return r[1])), PackedInt32Array(rows.map(func(r): return r[2])), more])
	f.store_buffer(FileAccess.get_file_as_bytes(list))
	DirAccess.remove_absolute(list)
	f.seek(0)
	f.store_64(at)
	return f.get_error() == OK


func _end() -> void:
	for l: String in _lost.slice(0, 40):
		print("[piece_pack] LOST: ", l)
	if _lost.size() > 40:
		print("[piece_pack] LOST: %d more" % (_lost.size() - 40))
	if _lost.is_empty():
		_wipe(WORK)
	_leave(0 if _lost.is_empty() else 1)


# ---------------- is it all there? ----------------

func _check() -> int:
	var MapData = load("res://scripts/map_data.gd")
	var none := {}
	var n := 0
	for l: Array in lots():
		for s: Array in l[2]:
			var id := 0
			if s[1] is Dictionary:
				id = Ids.of(s[1], s[4] >= 0, s[2])
			elif s[1] is String:
				id = Ids.look(s[1], s[2])
			else:
				id = Ids.thing([s[1][0], s[1][1]["backdrop"]] if s[1][0] == "scenery" else s[1], false)
			n += 1
			if id == 0:
				none["no id: %s %s" % [l[0], l[1]]] = true
	print("[piece_pack] %d things a map can ask for, %d kinds of them without an id" % [n, none.size()])
	var f := FileAccess.open(Ahead.PACK, FileAccess.READ)
	var list = null
	if f != null:
		f.seek(f.get_64())
		list = Ahead._read(f, f.get_length() - f.get_position())
	if list == null:
		none["no pieces: %s isn't there, or damaged" % Ahead.PACK] = true
	var seen := {}
	var path_of: Callable = load("res://scripts/finished_pieces.gd").path
	for q: int in list[3]["qualities"] if list != null else []:
		settings(q)
		for path: String in MapData.BUILT_IN:
			var needs := _needs(MapData.load_file(path))
			if needs.is_empty():
				none["%s at %s: nobody knows what it needs" % [path, NAMES[q]]] = true
			for k: String in needs.keys() + list[3]["about"][[q, path]]:
				var file: String = path_of.call(k)
				if seen.has(file):
					continue
				var data = Ahead._packed(file)
				seen[file] = data != null
				if data == null:
					none["%s at %s: not in the pack: %s" % [path, NAMES[q], k.get_slice("\n", 0).left(200)]] = true
					continue
				for r: Array in data[1]:
					if r.size() > 5 and not seen.has(r[5]):
						seen[r[5]] = Ahead._packed(r[5]) != null
						if not seen[r[5]]:
							none["%s at %s: a part is missing" % [path, NAMES[q]]] = true
			if not Ahead.is_there(("%s %d" % [path, q]).sha1_text() + ".made"):
				none["%s at %s has no mark" % [path, NAMES[q]]] = true
	for k: String in none.keys().slice(0, 40):
		print("[piece_pack] ", k)
	print("[piece_pack] %d pieces and parts read%s" % [seen.size(), ": everything is there" if none.is_empty() else ", NOT all there"])
	return 0 if none.is_empty() else 1
