# Which finished pieces outlive an update (finished_ids.gd: a number for what the code makes of each kind), and the pack of those that come with the game
# (finished_ahead.gd). tools/make_piece_pack.gd makes both files.
#   - the number is the same whatever a game has made before, and another once the piece is another, what a script keeps for itself included
#   - a piece goes by the build when there is no list, a list of other scripts, or something said of it that nobody has tried
#   - what a file's name leaves out (a lock, the size of a building that is only drawn bigger) makes no difference to what is put back
#   - what comes out of the pack is what was put in, for several threads at once too, and a mark is there from the first moment on
#   - the release workflow makes both files, and every build takes them along
#   godot --headless -s res://tests/test_finished_ids.gd
extends SceneTree

const MapCache = preload("res://scripts/map_cache.gd")
const Finished = preload("res://scripts/finished_pieces.gd")
const Ahead = preload("res://scripts/finished_ahead.gd")
const Ids = preload("res://scripts/finished_ids.gd")
const Models = preload("res://scripts/models.gd")
const Writer = preload("res://scripts/finished_writer.gd")
const Pack = preload("res://tools/make_piece_pack.gd")
var DIR := "user://finished_ids_test_%d/" % OS.get_process_id()
var LIST := DIR + "test.ids"

var failures := 0
var Main: GDScript
var _lots := []


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	Main = load("res://scripts/main.gd")
	Pack.settings(2)
	Pack._hold_still()
	# A few of each sort: an oak and a brazier that are only drawn bigger, a wall made again at its size, kits that count their
	# smoothing groups, a floor that keeps time by the clock, materials that several scripts share (the rainbow scenery's fall is the waterfall's water, slowed
	# down), a lantern post with frames of four shapes.
	_lots = [["building", "oak", Pack._building("oak")], ["building", "hell_brazier", Pack._building("hell_brazier")], ["building", "mu_wall", Pack._building("mu_wall").slice(0, 24)],
			["building", "dance_floor", Pack._building("dance_floor").slice(0, 12)], ["model", "dungeon/barrel_large", Pack._model("dungeon/barrel_large")],
			["model", "restaurant/oven", Pack._model("restaurant/oven").slice(0, 20)], ["model", "halloween/post_lantern", Pack._model("halloween/post_lantern").slice(16, 36)], ["ground", 1, Pack._ground(1)], ["prop", "barrel", Pack._prop("barrel")], ["prop", "wheelie_bin", Pack._prop("wheelie_bin")],
			["building", "waterfall", Pack._building("waterfall").slice(0, 3)]]
	for l: Array in _lots:
		for s: Array in l[2]:
			s[3] = [2]   # (High alone: a game has one setting for its whole life, for what the scripts remember)
	var a := OS.get_cmdline_user_args()
	if a.size() == 1 and a[0].begins_with("--say="):
		_say(a[0].trim_prefix("--say=") == "backwards")
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_release()
	await _same_every_time()
	_list()
	_what_it_sees()
	_left_out()
	_wanted()
	_pack()
	_empty(DIR)
	Ids.file = Ids.FILE
	Ids.forget()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILURES", failures])
	quit(1 if failures else 0)


func _empty(d: String) -> void:
	for n in DirAccess.get_files_at(d):
		DirAccess.remove_absolute(d.path_join(n))
	DirAccess.remove_absolute(d)


# ---------------- the same in every game ----------------

func _states() -> Dictionary:
	var out := {}
	var lands := Pack.ON_HILLS.map(func(e): return load("res://scripts/map_data.gd").load_file(e[0])["terrain"])
	for i in _lots.size():
		out[i] = Pack._states(_lots[i], 2, lands)
	return out


# (A game of its own: the last kind first and each kind's samples the other way round, after some others that count, share and paint.)
func _say(backwards: bool) -> void:
	if backwards:
		for p: Dictionary in [{"type": "building", "kind": "mu_case", "look": 1}, {"type": "model", "model": "restaurant/fridge_A", "color": "#40a060"}, {"type": "building", "kind": "sconce_modern_shade", "bright": 7}]:
			p["pos"] = [0, 0, 0]
			Main._make_piece(p, {}).free()
		Pack._made(["scenery", load("res://scripts/map_data.gd").clean({"backdrop": "rainbow", "size": 28.0, "pieces": []})], {}).free()
	var lands := Pack.ON_HILLS.map(func(e): return load("res://scripts/map_data.gd").load_file(e[0])["terrain"])
	var said := {}
	for i in range(_lots.size() - 1, -1, -1) if backwards else range(_lots.size()):
		var n: int = _lots[i][2].size()
		for j in range(n - 1, -1, -1) if backwards else range(n):
			var s: Array = _lots[i][2][j]
			said["%s %s %d" % [_lots[i][0], _lots[i][1], j]] = Pack.state(s, lands[s[4]] if s[4] >= 0 else {})
	var keys := said.keys()
	keys.sort()
	for k in keys:
		print("STATE %s = %s" % [k, said[k]])
	quit()


func _same_every_time() -> void:
	var got := []
	for how in ["forwards", "backwards"]:
		var out := []
		OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://tests/test_finished_ids.gd", "--", "--say=" + how], out, true)
		check(not "SCRIPT ERROR" in str(out), "no script errors (%s)" % how)
		got.append(Array("\n".join(PackedStringArray(out)).split("\n")).filter(func(l): return l.begins_with("STATE ")).map(func(l): return l.strip_edges()))
	var other := range(mini(got[0].size(), got[1].size())).filter(func(i): return got[0][i] != got[1][i])
	for i: int in other.slice(0, 5):
		print("      %s\n      -> %s" % [got[0][i], got[1][i]])
	check(got[0].size() > 200 and got[0].size() == got[1].size() and other.is_empty(), "%d things come out the same in two games that made them in another order (%d differ)" % [got[0].size(), other.size()])
	check(not got[0].any(func(l): return "= -" in l or "= nothing" in l), "every one of them was made")


# ---------------- the list ----------------

func _list() -> void:
	var lost := []
	var list: Dictionary = Pack.list_of(_lots, [{}, {}, _states()], lost)
	check(lost.is_empty() and Ids.write(LIST, list), "a list of ids is made and written")
	var plain := {"type": "building", "kind": "oak", "look": 0, "pos": [1, 0, 2]}
	var some := [plain, plain.merged({"size": [1.2, 1, 1.4]}), {"type": "building", "kind": "hell_brazier", "look": 0, "bright": 4, "pos": [0, 0, 0]}, {"type": "building", "kind": "mu_wall", "look": 0, "size": [2.2, 1.8, 1], "pos": [0, 0, 0]},
			{"type": "model", "model": "dungeon/barrel_large", "look": 2, "color": "#102030", "repeat": 4, "pos": [0, 0, 0], "id": "a7", "group": 3}, {"type": "ground", "look": 1, "size": [5, 0.3, 9], "color": "#304050", "edge": 0.8, "pos": [0, 0, 0]}]
	var looks := ["barrel", "barrel!", "barrel@0.7", "wheelie_bin^ff0000"]
	var keys := func() -> Array: return some.map(func(p): return Finished.path(Finished.key(p, {}))) + looks.map(func(k): return Finished.path(Finished.look_key(k)))
	var was := MapCache.version()
	Ids.file = DIR + "nothing"
	Ids.forget()
	var none: Array = keys.call()
	check(some.all(func(p): return Ids.of(p, false, false) == 0) and Ids.look("barrel", false) == 0 and Ids.looks_at_size("oak"), "no list: no ids")
	MapCache._version = "the next build"
	var none_next: Array = keys.call()
	check(range(none.size()).all(func(i): return none[i] != none_next[i]), "...so another build looks for other files")
	Ids.file = LIST
	Ids.forget()
	var next: Array = keys.call()
	MapCache._version = was
	var without := some.filter(func(p): return Ids.of(p, false, false) == 0) + looks.filter(func(k): return Ids.look(k, false) == 0)
	check(without.is_empty() and next == keys.call(), "with one, another build looks for the same files (without an id: %s)" % [without])
	check(next[0] != none[0] and next[6] == next[7] and next[6] != next[8] and next[8] != next[9], "...a prop fixed in its place is the same file, a bigger one isn't")
	var id := Ids.of(plain, false, false)
	check(not Ids.of(plain.merged({"look": 1}, true), false, false) in [0, id] and not Ids.of(some[1], false, false) in [0] and not Ids.of(some[4], false, true) in [0, Ids.of(some[4], false, false)]
			and not Ids.of(some[5], true, false) in [0, Ids.of(some[5], false, false)], "each look has its own, so has a tint in the snow, and ground on hills")
	check(Ids.of(some[4], false, false) == Ids.of(some[4].merged({"color": "#ffffff", "repeat": 9}, true), false, false) and Ids.of(some[1], false, false) == id, "...another tint or a longer row hasn't, nor a size nothing looks at")
	for p: Dictionary in [plain.merged({"glow": 3}), plain.merged({"kind": "no_such_tree"}, true), plain.merged({"look": 90}, true), some[5].merged({"style": 90}, true), {"type": "water", "pos": [0, 0, 0]}]:
		check(Ids.of(p, false, false) == 0 and Finished.key(p, {}).ends_with(was), "goes by the build, for nobody has tried it: %s" % [p])
	check(Ids.look("barrel#7", false) == 0 and Ids.look("no_such_prop", false) == 0, "...so does a prop")
	list["sources"] = "others"
	var f := FileAccess.open(LIST + "2", FileAccess.WRITE)
	var body := var_to_bytes(list)
	f.store_64(body.size())
	f.store_buffer(body.compress(FileAccess.COMPRESSION_ZSTD))
	f.close()
	Ids.file = LIST + "2"
	Ids.forget()
	check(Ids.of(plain, false, false) == 0, "a list of other scripts than these counts for nothing (run from source)")
	Ids.file = LIST
	Ids.forget()
	var many := []
	for i in 1300:
		many.append(some[i % some.size()])
	Ids.of(plain, false, false)
	var t := Time.get_ticks_usec()
	for p: Dictionary in many:
		Ids.of(p, false, false)
	t = Time.get_ticks_usec() - t
	check(t < 40000, "1,300 pieces' ids are looked up in %.1f ms" % (t / 1000.0))


# ---------------- what an id sees ----------------

func _what_it_sees() -> void:
	var s := [["", null, 0], {"type": "model", "model": "restaurant/oven", "look": 0, "pos": [0, 0, 0]}, false, [2], -1]
	var was := Pack.state(s)
	var FK = load("res://scripts/fine_kit.gd")
	var paint: ShaderMaterial = null
	var n: Node3D = Main._make_piece(s[1], {})
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count() if m.mesh != null else 0:
			if m.mesh.surface_get_material(i) in FK._mats.values():
				paint = m.mesh.surface_get_material(i)
	n.free()
	check(paint != null, "an oven has paint that belongs to a script")
	var code := paint.shader.code
	paint.shader.code = code.replace("void fragment() {", "void fragment() {\n\tALBEDO = vec3(1.0);")
	var changed := Pack.state(s)
	paint.shader.code = code
	check(changed != was and Pack.state(s) == was, "that paint changed: another id; and back again")


# ---------------- what a file's name leaves out ----------------

func _made(p: Dictionary) -> Array:
	var n: Node3D = Main._make_piece(p, {})
	var out := [n.transform, Writer.state(n, Finished._facts_of(p))]
	n.free()
	return out


func _back(p: Dictionary) -> Array:
	Finished._open.clear()
	var there := Finished.there
	var n: Node3D = Main._piece_node(p, {})
	var out := [n.transform, Writer.state(n, Finished._facts_of(p))] if Finished.there == there + 1 else []
	n.free()
	return out


var _some := [{"type": "building", "kind": "oak", "look": 1, "size": [1.4, 0.8, 1.2], "pos": [3, 0.2, -4], "rot": [0, 35, 0]}, {"type": "building", "kind": "hell_brazier", "look": 0, "size": [0.7, 0.9, 0.7], "bright": 4, "pos": [1, 0, 1], "rot": [4, 10, 0]},
		{"type": "model", "model": "dungeon/barrel_large", "look": 1, "size": [1.1, 1, 1], "repeat": 3, "pos": [-3, 0, 1], "rot": [0, 90, 0]},
		{"type": "building", "kind": "slab_ledge_low", "look": 1, "size": [1.2, 1, 1], "pos": [0, 0, 5]}]   # (its pictures are files of the game: named, not kept)

func _left_out() -> void:
	MapCache.enabled = true
	MapCache.dir = DIR
	Ahead.dir = DIR
	Ahead.use_pack("")
	for p: Dictionary in _some:
		Main._piece_node(p.merged({"locked": true, "id": "x1"}), {}).free()   # (written)
		check(_back(p) == _made(p), "%s: put back unlocked as its script makes it" % p.get("kind", p.get("model")))
	for p: Dictionary in _some.slice(0, 2):
		for size in [[0.6, 1.9, 1.0], [1, 1, 1], null]:
			var q := p.duplicate()
			q["size"] = size
			if size == null:
				q.erase("size")
			check(_back(q) == _made(q), "%s: put back at another size as its script makes it (%s)" % [p["kind"], size])
	var wall := {"type": "building", "kind": "mu_wall", "look": 0, "size": [2.2, 1.8, 1], "pos": [0, 0, 0]}
	check(Ids.looks_at_size("mu_wall") and not Ids.looks_at_size("oak") and Finished.key(wall, {}) != Finished.key(wall.merged({"size": [2.3, 1.8, 1]}, true), {}), "a wall made again at its size has a file for each")


# ---------------- the pack ----------------

# What goes into the pack for a map: an empty answer once made a pack with next to nothing in it, and every map called whole (Jan 1).
func _wanted() -> void:
	var m: Dictionary = load("res://scripts/map_data.gd").load_file("res://maps/battleground_polished.json")
	var needs: Dictionary = Pack._needs(m)
	var of := [0, 0, 0]   # pieces, props' looks, parts of the title's set
	for what in needs.values():
		of[0 if what is Dictionary else 1 if what is String else 2] += 1
	check(of[0] > 50 and of[1] > 50 and of[2] == load("res://scripts/title_stage.gd").SET.size(), "the packing tool knows what a map needs: %d pieces, %d props, %d parts of the title's set" % of)


func _pack() -> void:
	var files := Array(DirAccess.get_files_at(DIR)).filter(func(n): return n.ends_with(".done") or n.ends_with(".bulk"))
	var mark := "a map".sha1_text() + ".made"
	var was := 0
	var now := 0
	for n in files:   # (as the tool does it, but for the high level)
		var b := FileAccess.get_file_as_bytes(DIR + n)
		var small: PackedByteArray = load("res://tools/squeeze_pieces.gd").tight(b)
		was += b.size()
		now += small.size()
		var f := FileAccess.open(DIR + n, FileAccess.WRITE)
		f.store_buffer(small)
		f.close()
	check(files.size() > 3 and now < was and was < 3 << 20 and Pack.write_pack(DIR + "test.pack", DIR, files, [mark]), "a pack of %d files is written (%d KB, %d as they were)" % [files.size(), now / 1024, was / 1024])
	for n in files:
		DirAccess.remove_absolute(DIR + n)
	check(not files.any(Ahead.is_there) and _back(_some[0]).is_empty(), "without it nothing is there")
	for n in DirAccess.get_files_at(DIR):
		if n.ends_with(".done") or n.ends_with(".bulk"):
			DirAccess.remove_absolute(DIR + n)
	Finished.writes = false
	Ahead.use_pack(DIR + "test.pack")
	var threads := []
	var said := []
	for i in 4:
		var t := Thread.new()
		t.start(func(): return Ahead.is_there(mark) and files.all(func(n): return Ahead.is_there(n) and Ahead._packed(n) != null) and not Ahead.is_there("another".sha1_text() + ".made"))
		threads.append(t)
	for t: Thread in threads:
		said.append(t.wait_to_finish())
	check(said == [true, true, true, true], "four threads that ask at once, before its list is read, find all of it (%s)" % [said])
	check(Ahead._packed(mark) == null, "...and nothing in a mark")
	for p: Dictionary in _some:
		check(_back(p) == _made(p), "%s: out of the pack as its script makes it" % p.get("kind", p.get("model")))
	var b := FileAccess.get_file_as_bytes(DIR + "test.pack")
	for how in ["cut short", "one byte changed", "empty"]:
		var c := b.slice(0, b.size() / 2) if how == "cut short" else b.duplicate() if how != "empty" else PackedByteArray()
		if how == "one byte changed":
			for i in range(16, c.size() - 200, 1000):
				c[i] ^= 255
		var f := FileAccess.open(DIR + "bad.pack", FileAccess.WRITE)
		f.store_buffer(c)
		f.close()
		Ahead.use_pack(DIR + "bad.pack")
		Finished._open.clear()
		var n: Node3D = Main._piece_node(_some[0], {})
		check(n != null and [n.transform, Writer.state(n, Finished._facts_of(_some[0]))] == _made(_some[0]), "a pack %s: the piece is there all the same" % how)
		n.free()
	Ahead.use_pack(Ahead.PACK)
	MapCache.enabled = false


# ---------------- the release ----------------

func _release() -> void:
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	var n := 0
	while presets.has_section("preset.%d" % n):
		var takes := Array(str(presets.get_value("preset.%d" % n, "include_filter")).split(",")).map(func(x): return x.strip_edges())
		check([Ids.FILE, Ahead.PACK].all(func(p): return takes.any(func(x): return p.trim_prefix("res://").match(x))), "%s takes the ids and the pack along" % presets.get_value("preset.%d" % n, "name"))
		n += 1
	var flow := FileAccess.get_file_as_string("res://.github/workflows/release-builds.yml").replace("\r", "")
	check(n == 4 and flow.contains("res://tools/make_piece_pack.gd") and flow.contains("make_piece_pack.gd -- --check\n") and flow.contains(Ids.FILE.trim_prefix("res://")) and flow.contains(Ahead.PACK.trim_prefix("res://")),
			"the release workflow makes them, and asks for both in the finished game")
