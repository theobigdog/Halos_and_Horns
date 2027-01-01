# The copies of the game that make a map's pieces after an update (piece_copies.gd, Dec 25): they fill the map cache with files the
# game reads, touch nothing else of the player's, share the work, and end: when it is done, when they are told, when their time
# is up, and when the game is gone, killed included. (That what they make is the same: tests/test_map_same.gd, "copied".)
#   godot --headless -s res://tests/test_piece_copies.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const MapCache = preload("res://scripts/map_cache.gd")
const MultiFill = preload("res://scripts/multi_fill.gd")
const PieceCopies = preload("res://scripts/piece_copies.gd")
const Finished = preload("res://scripts/finished_pieces.gd")
const Ahead = preload("res://scripts/finished_ahead.gd")
var DIR := "user://map_cache_copies_%d/" % OS.get_process_id()
var FILE := ProjectSettings.globalize_path("user://copies_test_map_%d.json" % OS.get_process_id())
var HERE := PackedStringArray(["--path", ProjectSettings.globalize_path("res://")])

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--game="):   # (the game that gets killed, below)
			_game(a.trim_prefix("--game="))
			return
	_rules()
	_scripts()
	_places()
	_meshes()
	var m := MapData.empty_map("Copies")
	var i := 0
	for k in ["chapel", "tavern", "hell_cottage", "oak", "bone_bridge", "ruin", "gallows", "maple", "fountain", "hell_market"]:
		m["pieces"].append({"type": "building", "kind": k, "look": 1, "size": [1, 1, 1], "pos": [i * 5 - 20, 0, 0], "rot": [0, 0, 0]})
		i += 1
	for id in ["dungeon/rubble_wood", "medieval/building_blacksmith_blue", "medieval/hills_A_trees", "city/car_taxi"]:
		m["pieces"].append({"type": "model", "model": id, "size": [1, 1, 1], "pos": [i * 5 - 40, 0, 10], "rot": [0, 0, 0]})
		i += 1
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string(JSON.stringify(m))
	f.close()
	await _work()
	_turns()
	await _told_to_stop()
	await _time_up()
	await _game_killed()
	DirAccess.remove_absolute(FILE)
	_empty(DIR)
	if DirAccess.dir_exists_absolute(PieceCopies.DIR):
		DirAccess.remove_absolute(PieceCopies.DIR)
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILURES", failures])
	quit(1 if failures else 0)


# Who gets any at all.
func _rules() -> void:
	check(not PieceCopies.is_copy(), "this is no copy")
	check(not PieceCopies._may(), "a test starts none by itself")
	check(PieceCopies.how_many(4, 32000) == 0 and PieceCopies.how_many(5, 32000) == 0, "none with fewer than 6 threads")
	check(PieceCopies.how_many(16, 3000) == 0 and PieceCopies.how_many(16, 100) == 0, "none with little memory free")
	check(PieceCopies.how_many(6, 32000) >= 1 and PieceCopies.how_many(6, 32000) < PieceCopies.how_many(16, 32000), "fewer on a small PC (%d, %d, %d, %d for 6, 8, 12, 16 threads)" %
			[PieceCopies.how_many(6, 32000), PieceCopies.how_many(8, 32000), PieceCopies.how_many(12, 32000), PieceCopies.how_many(16, 32000)])
	check(PieceCopies.how_many(64, 640000) == PieceCopies.MOST, "never more than %d" % PieceCopies.MOST)


# What a game without a window answers differently, looked for in the scripts themselves: a copy can't notice most of it, and what it
# keeps is what the player sees. A script named here has to be changed (the line says how) before its pieces are safe.
func _scripts() -> void:
	var codes := {}
	_read("res://scripts", codes)
	var MF := "multi_fill.gd"
	# asked one by one, every place is zero, even of a MultiMesh that has them all
	var asks := RegEx.create_from_string("\\.get_instance_(transform|color|custom_data)\\(")
	check(_which(codes, func(n: String, code: String) -> bool: return n != MF and asks.search(code) != null).is_empty(),
			"no script reads a MultiMesh place by place (MultiFill.places, .colors, .numbers do): %s" % [_found])
	# told one by one, they are forgotten (the piece isn't kept then: slower, not wrong; but not if only some of them are: `buffer` set, then one changed)
	var tells := RegEx.create_from_string("([\\w.]+)\\.set_instance_(transform|color|custom_data)\\(")
	check(_which(codes, func(n: String, code: String) -> bool:
		if n == MF or n in ONE_BY_ONE:
			return false
		for m in tells.search_all(code):
			if RegEx.create_from_string("var %s\\b[^\\n]*(multi_fill\\.gd\"\\)|MultiFill)\\.of\\(" % m.get_string(1).replace(".", "\\.")).search(code) == null:
				return true
		return code.contains("multimesh_instance_set") or code.contains("multimesh_set_buffer")).is_empty(),
			"no script new to this list fills a MultiMesh place by place (MultiFill.fill, or .of(mm) ... .done(); ONE_BY_ONE here if nothing of it is ever kept): %s" % [_found])
	# a MultiMesh has no size
	var sizes := RegEx.create_from_string("(multimesh|\\b(mm|multi)\\w*)\\.get_aabb\\(")
	check(_which(codes, func(_n: String, code: String) -> bool: return sizes.search(code) != null).is_empty(),
			"no script asks a MultiMesh for its box (go through its places): %s" % [_found])
	# what makes meshes: the same with and without a window, on the thread it was asked on, and nothing the graphics card would have to draw first
	var makes := func(code: String) -> bool: return code.contains("SurfaceTool.new") or code.contains("ArrayMesh.new") or code.contains("MultiMesh.new")
	check(_which(codes, func(n: String, code: String) -> bool: return makes.call(code) and code.contains("\"headless\"") and not n in WINDOWLESS_KNOWN).is_empty(),
			"no other script that makes meshes does something else without a window (or it never touches what is kept: WINDOWLESS_KNOWN here): %s" % [_found])
	check(_which(codes, func(n: String, code: String) -> bool: return makes.call(code) and not n in THREADS_KNOWN and (code.contains("WorkerThreadPool.add")
			or code.contains("Thread.new") or code.contains("BgTasks.add") or code.contains("OffMain.run"))).is_empty(),
			"no other script that makes meshes hands work to another thread (without a window that loses meshes): %s" % [_found])
	check(_which(codes, func(_n: String, code: String) -> bool: return makes.call(code) and (code.contains("get_texture().get_image(")
			or code.contains("shader_get_parameter_default"))).is_empty(), "no script that makes meshes reads back what was drawn, or a shader's default: %s" % [_found])


# MultiMeshes filled place by place that are never part of what is kept (map_cache.gd STORES): effects, what players wear, what moves by
# itself, Creative, the scenery far off.
const ONE_BY_ONE := ["acre_shapes.gd", "angel_school_fliers.gd", "armoury.gd", "ash_day.gd", "awning_piano.gd", "backdrop.gd", "battleground_scenery.gd", "darkhouse_gloom.gd", "disco.gd",
	"dragon_breath.gd", "editor_axes.gd", "editor_locks.gd", "effects.gd", "foam_spray.gd", "fx_warmup.gd", "graphics.gd", "haven_scenery.gd", "hellscape.gd", "lava_swamp.gd",
	"neutralize_fx.gd", "prop_animator.gd", "rides.gd", "righteous_chains.gd", "sandcastle.gd", "set_auras.gd", "shrine.gd", "tall/basics/motes.gd", "tall/drip_fx.gd", "tall/frost_trail.gd",
	"tall/plague_doctor_censer.gd", "tall/rainbow_trail.gd", "transform_fx.gd", "vortex.gd"]
# (looked at: a bell that doesn't swing, frame watching, animations, the warm-up and the cache itself; the piano awning's notes, which only sound
# with a window; a note for the tests on a row of one piece, on its node, which nobody keeps; the loading screen's little pitchforks; finished
# pieces, read ahead on threads only with a window)
const WINDOWLESS_KNOWN := ["awning_piano.gd", "chapel_bell.gd", "models.gd", "perf.gd", "prop_animator.gd", "fx_warmup.gd", "map_cache.gd", "title_art.gd",
	"finished_ahead.gd", "graphics.gd", "looks_ahead.gd", "plain_first.gd"]
# (looked at: the pupils' sounds and the piano awning's; reading files ahead, which only a game with a window does; plain_first.gd does nothing without a window,
# tells the engine alone how to draw a thing, never the thing itself, and its own meshes are gone again at once)
const THREADS_KNOWN := ["angel_school_fliers.gd", "awning_piano.gd", "fx_warmup.gd", "map_cache.gd", "finished_ahead.gd", "looks_ahead.gd", "plain_first.gd"]
var _found := []

func _which(codes: Dictionary, is_it: Callable) -> Array:
	_found = codes.keys().filter(func(n: String) -> bool: return is_it.call(n, codes[n]))
	return _found


# Every script, without its comments.
func _read(d: String, into: Dictionary) -> void:
	for n in DirAccess.get_files_at(d):
		if n.ends_with(".gd"):
			var code := PackedStringArray()
			for line in FileAccess.get_file_as_string(d.path_join(n)).split("\n"):
				code.append(line.get_slice("#", 0))
			into[d.path_join(n).trim_prefix("res://scripts/")] = "\n".join(code)
	for n in DirAccess.get_directories_at(d):
		_read(d.path_join(n), into)


# A MultiMesh's places survive without a window, and one whose places are lost is never kept.
func _places() -> void:
	var at := [Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3(1, 2, 3)), Vector3(4, 5, 6)), Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(-1, 0.5, 9))]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = 2
	MultiFill.fill(mm, at, [Color.RED, Color(0.1, 0.2, 0.3, 0.4)])
	MultiFill.lost = false
	var back := MultiFill.places(mm)
	var cols := MultiFill.colors(mm)
	check(back[0].is_equal_approx(at[0]) and back[1].is_equal_approx(at[1]) and cols[0] == Color.RED and cols[1].is_equal_approx(Color(0.1, 0.2, 0.3, 0.4)),
			"places and colours read back as written")
	check(not MultiFill.lost and mm.buffer.size() == 32, "nothing lost")
	var w := {"res": [], "ids": {}, "no": {}, "on": {}}
	check(not MapCache._enc(mm, w).has("@no") and not w.has("lost"), "such a MultiMesh is kept")
	var bad := MultiMesh.new()
	bad.transform_format = MultiMesh.TRANSFORM_3D
	bad.mesh = BoxMesh.new()
	bad.instance_count = 2
	bad.set_instance_transform(0, at[0])
	check(MapCache._enc([bad], w).has("@no") and w.has("lost"), "one filled place by place isn't")
	MultiFill.places(bad)
	check(MultiFill.lost, "...and reading it says so")
	MultiFill.lost = false


# Nor is a mesh that the engine has lost (Halo Works, Dec 27: made on two threads at once without a window, it came back empty, was kept
# so, and each later start had the hole).
func _meshes() -> void:
	var new_w := func() -> Dictionary: return {"res": [], "ids": {}, "no": {}, "on": {}}
	var make := func() -> ArrayMesh:
		var a := ArrayMesh.new()
		a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, BoxMesh.new().get_mesh_arrays())
		return a
	var w: Dictionary = new_w.call()
	check(MapCache._enc([make.call()], w) is Array and not w.has("lost"), "a mesh is kept")
	w = new_w.call()
	MapCache._enc([ArrayMesh.new()], w)
	check(not w.has("lost") and w["res"].size() == 1, "one with no surface, made so, as well")
	var hole: ArrayMesh = make.call()
	RenderingServer.mesh_clear(hole.get_rid())   # (what is left of a lost one: a surface, and nothing in it)
	w = new_w.call()
	check(hole.get_surface_count() == 1 and MapCache._enc([hole], w) is Dictionary and w.has("lost"), "one that is lost isn't")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = hole
	mm.instance_count = 1
	MultiFill.fill(mm, [Transform3D.IDENTITY])
	w = new_w.call()
	check(MapCache._enc([mm], w) is Dictionary and w.has("lost"), "...nor what is made of it")
	# (and the whole way: the piece's file)
	var was: String = MapCache.dir
	MapCache.dir = DIR
	var shelf: Dictionary = MapCache._script("sundry_props")._cache
	for bad: bool in [false, true]:
		var key := "meshes_%s" % bad
		var had: Dictionary = MapCache._sizes()
		shelf[key] = [hole if bad else make.call()]
		MapCache._keep(key, had, 50.0)
		shelf.erase(key)
		check(FileAccess.file_exists(MapCache._path(key)) == not bad, "a piece with it leaves no file" if bad else "a piece with a whole one leaves a file")
	_empty(DIR)
	MapCache.dir = was


func _empty(d: String) -> void:
	if DirAccess.dir_exists_absolute(d):
		for n in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d.path_join(n))
		DirAccess.remove_absolute(d)


# Everything in the user folder but what the copies may write (and the engine's own log of this run).
func _others(d := "user://") -> Dictionary:
	var out := {}
	for n in DirAccess.get_files_at(d):
		out[d.path_join(n)] = FileAccess.get_md5(d.path_join(n))
	for n in DirAccess.get_directories_at(d):
		if not n in ["piece_copies", "dev_logs", "logs", DIR.trim_prefix("user://").trim_suffix("/")]:
			out.merge(_others(d.path_join(n)))
	return out


func _wait_for(what: Callable, seconds: float) -> bool:
	var t := Time.get_ticks_msec()
	while not what.call():
		if Time.get_ticks_msec() - t > seconds * 1000.0:
			return false
		await create_timer(0.1).timeout
	return true


func _files() -> PackedStringArray:
	return DirAccess.get_files_at(DIR) if DirAccess.dir_exists_absolute(DIR) else PackedStringArray()


func _work() -> void:
	var before := _others()
	var logs := DirAccess.get_files_at("user://dev_logs").size() if DirAccess.dir_exists_absolute("user://dev_logs") else 0
	check(PieceCopies.launch(3, {"maps": [FILE], "quality": 1, "cache": DIR}, HERE) == 3, "three copies started")
	var folder: String = PieceCopies._dir
	check(await _wait_for(func(): return PieceCopies.running() == 0, 175.0), "they end by themselves when the work is done")
	check(_others() == before, "nothing else in the player's folder was touched")
	check((DirAccess.get_files_at("user://dev_logs").size() if DirAccess.dir_exists_absolute("user://dev_logs") else 0) == logs, "no log among the game's own")
	var made := []
	var too := []
	for n in DirAccess.get_files_at(folder):
		if n.begins_with("said"):
			var s := FileAccess.get_file_as_string(folder.path_join(n))
			made.append(s.get_slice(" of ", 0).get_slice(", ", 1).to_int())
			if "MAIN.GD" in s:
				too.append(s)
	check(too.is_empty(), "none had to read main.gd for it (something a piece needs loads it: half of all a copy reads; %s)" % [too])
	var claims := Array(DirAccess.get_directories_at(folder))
	var pieces := claims.filter(func(n): return not n.begins_with("family_")).size()
	check(made.size() == 3 and made.min() > 0 and made.reduce(func(a, b): return a + b) == pieces, "each made a share, and no piece twice (%s, %d pieces)" % [made, pieces])
	check(claims.size() - pieces > 20, "what needs the same building scripts went to one of them (%d families)" % (claims.size() - pieces))
	PieceCopies.stop()
	check(not DirAccess.dir_exists_absolute(folder), "their folder is gone")
	var files := _files()
	check(files.size() > 20 and not Array(files).any(func(n): return n.contains(".part")), "%d files made, none half written" % files.size())
	# read back here: every piece has its file, whole, every one of them is one the game asks for, and the map has its mark
	MapCache.enabled = true
	MapCache.dir = DIR
	load("res://scripts/graphics.gd").quality = 1
	var asked := {}
	var gone := []
	var refused := []
	for e: Array in PieceCopies.todo(MapData.load_file(FILE)):
		asked[e[1]] = true
		var data = Ahead.piece_file(e[1])
		if data == null:
			gone.append(str(e[3]).left(70))
		elif data[0].is_empty():
			refused.append(str(e[3]).left(70))
	check(gone.is_empty(), "every piece of the map, its props, the scenery and the title's set are there, and whole (not: %s)" % [gone])
	check(refused.size() <= 2, "hardly one of them can't be kept (%s)" % [refused])
	check(Array(files).all(func(n): return not n.ends_with(".done") or asked.has(n)), "all of them files the game asks for (%d)" % asked.size())
	check(PieceCopies.is_made(FILE, 1) and not PieceCopies.is_made(FILE, 2), "the map has its mark, for these graphics")
	check(PieceCopies._left.is_empty(), "nothing looked for yet")
	PieceCopies._find(1, [FILE, "res://maps/playground.json"])
	var other := [] if FileAccess.file_exists("res://assets/pieces/pieces.pack") else ["res://maps/playground.json"]   # (where the pack for a release lies, all its pieces are there)
	check(PieceCopies._left == [FILE] + other, "the other map is still to make, and of this one the list of its looks (%s)" % [PieceCopies._left])
	PieceCopies._left = []
	check("res://maps/playground.json" in PieceCopies.maps(), "all maps there are, the game's own with them")
	# (known times: the dearest first)
	MapCache._took = {}
	var all: Array = PieceCopies.todo(MapData.load_file(FILE))
	var known := all.filter(func(e): return e[3] is Dictionary)
	var f := FileAccess.open(DIR + "ahead.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"took": {MapCache.short(Finished.key(known[5][3], {})): 9990.0, MapCache.short(Finished.key(known[7][3], {})): 15000.0}}))
	f.close()
	var timed: Array = PieceCopies.todo(MapData.load_file(FILE))
	check(timed[0][1] == known[7][1] and timed[1][1] == known[5][1] and timed.size() == all.size(), "the dearest first")
	DirAccess.remove_absolute(DIR + "ahead.json")
	# whose scripts a piece needs, and the order a copy goes through the list in: every piece has its turn, what only a round brings after all else
	check(PieceCopies.family({"type": "building", "kind": "oak"}) == PieceCopies.family({"type": "building", "kind": "birch"}) and PieceCopies.family({"type": "building", "kind": "bakery"}) != PieceCopies.family({"type": "building", "kind": "barn"})
			and PieceCopies.family({"type": "model", "model": "dungeon/chest"}) == PieceCopies.family("dungeon/barrel_small@0.7#2!") and PieceCopies.family("tool_box@0.8") == PieceCopies.family("tool_wrench")
			and PieceCopies.family({"type": "ground"}) == "" and PieceCopies.family(["title", "chapel"]) == PieceCopies.family({"type": "building", "kind": "chapel"}), "what needs the same scripts is one family")
	var had := {}
	var early := {}
	for turn: Array in PieceCopies.turns(all).slice(0, -1):
		for e: Array in turn[1]:
			had[e[1]] = true
			if not e[5]:
				early[e[1]] = had.size()
	check(had.size() == all.size() and early.size() == all.filter(func(e): return not e[5]).size() and early.values().max() == early.size(), "every piece has its turn, what only a round may bring comes last (%d and %d)" % [early.size(), had.size() - early.size()])
	# once more: nothing is left to make
	check(PieceCopies.launch(1, {"maps": [FILE], "quality": 1, "cache": DIR}, HERE) == 1 and await _wait_for(func(): return PieceCopies.running() == 0, 60.0), "one more copy looks")
	var said := ""
	for n in DirAccess.get_files_at(PieceCopies._dir):
		if n.begins_with("said"):
			said = FileAccess.get_file_as_string(PieceCopies._dir.path_join(n))
	check(said.contains(", 0 of ") and said.contains(", 0 kept"), "...and finds nothing to do (%s)" % said)
	PieceCopies.stop()
	# what the game took for itself is written down as well: it does not do that, and at the next start all of it would be to make again
	var gone_now: Array = all.filter(func(e): return e[3] is Dictionary).slice(-6)
	DirAccess.remove_absolute(DIR + PieceCopies.mark(FILE, 1))
	for e: Array in gone_now:
		DirAccess.remove_absolute(DIR + e[1])
	check(not PieceCopies.is_made(FILE, 1) and not gone_now.any(func(e): return Ahead.is_there(e[1])), "six pieces and the mark are gone")
	check(PieceCopies.launch(1, {"maps": [FILE], "quality": 1, "cache": DIR}, HERE) == 1, "a copy for them")
	check(gone_now.slice(0, 4).all(func(e): return not PieceCopies.taken_file(e[1])), "the game has begun with four of them")
	check(await _wait_for(func(): return PieceCopies.running() == 0, 60.0) and gone_now.all(func(e): return Ahead.is_there(e[1])) and PieceCopies.is_made(FILE, 1),
			"the copy has written down all six, and the map has its mark again (%d there)" % gone_now.filter(func(e): return Ahead.is_there(e[1])).size())
	PieceCopies.stop()
	await _looks()
	MapCache.enabled = false


# A quiet copy lists the looks of a map whose pieces are there, and a stand-in for each is told to be the same look as the real thing (looks_ahead.gd).
func _looks() -> void:
	var LooksAhead = load("res://scripts/looks_ahead.gd")
	check(PieceCopies.launch(1, {"maps": [FILE], "quality": 1, "cache": DIR, "looks": true}, HERE) == 1 and await _wait_for(func(): return PieceCopies.running() == 0, 120.0),
			"a copy goes through the map's looks")
	PieceCopies.stop()
	PieceCopies._find(1, [FILE])
	check(PieceCopies._left.is_empty(), "nothing is left to do for it")
	var got = LooksAhead.read(PieceCopies.looks_file(FILE, 1))
	check(got != null and got[0] == FILE and got[1].size() > 100, "its list is there (%d looks, %d shaders)" % ([0, 0] if got == null else [got[1].size(), got[2].size()]))
	if got == null:
		return
	var shaders := {}
	for t: String in got[2]:
		shaders[t] = Shader.new()
		shaders[t].code = got[2][t]
	var other := []
	for k: String in got[1]:
		var n: GeometryInstance3D = LooksAhead.stand_in(got[1][k], shaders)
		if load("res://scripts/first_draw.gd")._look(n, {}) != k:
			other.append(k.left(120))
		n.free()
	check(other.is_empty(), "every stand-in is the same look (%d not: %s)" % [other.size(), other.slice(0, 3)])


func _told_to_stop() -> void:
	_empty(DIR)
	PieceCopies.launch(2, {"maps": [FILE], "quality": 1, "cache": DIR}, HERE)
	var folder: String = PieceCopies._dir
	var pids: Array = PieceCopies._pids.duplicate()
	await _wait_for(func(): return not _files().is_empty(), 60.0)
	check(PieceCopies.running() == 2, "at work")
	PieceCopies.stop()
	check(await _wait_for(func(): return pids.all(func(p): return not _alive(p)), 3.0), "told to stop, they are gone")
	check(not DirAccess.dir_exists_absolute(folder), "and their folder with them")


func _time_up() -> void:
	PieceCopies.launch(1, {"maps": [FILE], "quality": 1, "cache": DIR, "longest": 1.0}, HERE)
	check(await _wait_for(func(): return PieceCopies.running() == 0, 6.0), "one whose time is up ends itself")
	PieceCopies.stop()


# A game of its own starts two copies and is killed in the middle of it.
func _game(into: String) -> void:
	PieceCopies.launch(2, {"maps": [into + ".json"], "quality": 1, "cache": into + "_cache/"}, HERE)
	var f := FileAccess.open(into, FileAccess.WRITE)
	f.store_string(JSON.stringify(PieceCopies._pids))
	f.close()


func _game_killed() -> void:
	var into := ProjectSettings.globalize_path("user://copies_test_%d" % OS.get_process_id())
	DirAccess.copy_absolute(FILE, into + ".json")
	var game := OS.create_process(OS.get_executable_path(), ["--headless", "--path", HERE[1], "-s", "res://tests/test_piece_copies.gd", "--", "--game=" + into])
	check(await _wait_for(func(): return DirAccess.dir_exists_absolute(into + "_cache") and DirAccess.get_files_at(into + "_cache").size() > 1, 90.0), "a game with two copies at work")
	var pids: Array = JSON.parse_string(FileAccess.get_file_as_string(into)) if FileAccess.file_exists(into) else []
	check(pids.size() == 2 and pids.all(func(p): return _alive(int(p))), "both alive (%s)" % [pids])
	OS.kill(game)
	check(await _wait_for(func(): return pids.all(func(p): return not _alive(int(p))), 3.0), "the game killed: its copies are gone too")
	_empty(into + "_cache")
	DirAccess.remove_absolute(into)
	DirAccess.remove_absolute(into + ".json")


# The order the game makes its pieces in: those a copy is at come last, and every one comes once.
func _turns() -> void:
	var pieces := []
	for k in ["tavern", "oak", "tavern", "ruin", "maple", "gallows"]:
		pieces.append({"type": "building", "kind": k, "pos": [0, 0, 0], "rot": [0, 0, 0]})
	pieces.append({"type": "angel_spawn", "pos": [0, 0, 0]})
	_empty(DIR)
	MapCache.dir = DIR
	check(range(7).map(func(i): return PieceCopies.next(pieces, i, {})) == range(7), "with no copies, the order they are in")
	PieceCopies._pids = [OS.get_process_id()]
	PieceCopies._dir = "user://copies_test_turns_%d/" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(PieceCopies._dir)
	for i in [0, 3]:   # (a copy has both taverns, which are one piece, and the ruin)
		PieceCopies._claim(Finished.path(Finished.key(pieces[i], {})))
	check(range(7).map(func(i): return PieceCopies.next(pieces, i, {})) == [1, 4, 5, 6, 0, 2, 3], "what a copy is at comes last")
	check(not PieceCopies._claim(Finished.path(Finished.key(pieces[1], {}))), "...and no copy takes what the game has begun")
	var kinds := ["crate", "barrel", "chair"]
	PieceCopies._claim(Finished.path(Finished.look_key("crate")))
	check(range(3).map(func(_i): return PieceCopies.next_kind(kinds)) == ["barrel", "chair", "crate"] and kinds.is_empty(), "nor a prop's look that a copy is at before the others")
	PieceCopies._remove(PieceCopies._dir)
	PieceCopies._pids = []
	PieceCopies._dir = ""
	PieceCopies._mine = {}


# Is a process of that number running? (OS.is_process_running only knows this one's own.)
func _alive(pid: int) -> bool:
	var said := []
	if OS.get_name() == "Windows":
		if OS.execute("tasklist", ["/NH", "/FI", "PID eq %d" % pid], said, true) == 0 and not str(said).contains("ERROR"):
			return str(said).contains(str(pid))
		# (over SSH without admin rights tasklist says "Access denied", and every process looked dead)
		return OS.execute("powershell", ["-NoProfile", "-Command", "if (Get-Process -Id %d -ErrorAction SilentlyContinue) { exit 0 } else { exit 1 }" % pid], said) == 0
	return OS.execute("kill", ["-0", str(pid)], said) == 0
