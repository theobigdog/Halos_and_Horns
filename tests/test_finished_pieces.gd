# A piece off the disk (finished_pieces.gd) is the one its script builds: what the great comparison (test_map_same.gd) can't see, or only on maps that players
# build. Every one of these was wrong once (Dec 31).
#   godot --headless -s res://tests/test_finished_pieces.gd
extends SceneTree

const MapCache = preload("res://scripts/map_cache.gd")
const Finished = preload("res://scripts/finished_pieces.gd")
const Ahead = preload("res://scripts/finished_ahead.gd")
const DIR := "user://finished_pieces_test/"

var failures := 0
var Main: GDScript
var PropLib: GDScript
var PropAnims: GDScript
var Writer: GDScript


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	Main = load("res://scripts/main.gd")
	PropLib = load("res://scripts/prop_library.gd")
	PropAnims = load("res://scripts/prop_anims.gd")
	Writer = load("res://scripts/finished_writer.gd")
	_empty()
	MapCache.enabled = true
	MapCache.dir = DIR
	Ahead.dir = DIR
	Ahead.use_pack("user://no such.pack")
	await _movers()
	load("res://scripts/piece_copies.gd")._settings({"quality": 1})   # (as in a copy of the game: that is who writes)
	_texts()
	_shrine()
	_sound()
	_damaged()
	_let_go()
	_states()
	_fountain()
	_grass()
	_turned()
	_ids()
	await _noise()
	await _switches()
	_empty()
	load("res://scripts/bg_tasks.gd").finish_all()   # (as the game does before it closes)
	print("ALL PASSED" if failures == 0 else "FAILURES: %d failure(s)" % failures)
	quit(1 if failures else 0)


func _empty() -> void:
	if DirAccess.dir_exists_absolute(DIR):
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR + f)


# What a run remembers of the pieces it has read goes: the next one comes off the disk.
func _anew() -> void:
	Finished.writes = false
	Finished._open.clear()
	Ahead.live.clear()


# A map's piece as its script makes it, and off its file (null: it isn't there).
func _both(p: Dictionary) -> Array:
	Finished.writes = true
	var one: Node3D = Finished.piece(p, {}, Main._make_piece)
	_anew()
	return [one, Finished.piece(p, {}, func(_p, _land): return null)]


# The same of a prop.
func _both_looks(kind: String) -> Array:
	Finished.writes = true
	Finished.look(kind)
	Finished.keep_look(kind, PropLib.made_visual)
	_anew()
	return [PropLib.made_visual(kind), Finished.look(kind)]


func _free(them: Array) -> void:
	for n in them:
		if n != null:
			n.free()


# What moves a prop at a press of E is read before anybody presses it: off the disk it needs none of the scripts that build it, and a chest's took 0.6 s.
func _movers() -> void:
	var its := "res://scripts/refined_dungeon.gd"
	check(not ResourceLoader.has_cached(its), "(nobody has asked for the chest's script yet)")
	load("res://scripts/props_ahead.gd").read_movers([["dungeon/chest", Vector3.ZERO]])
	var till := Time.get_ticks_msec() + 30000
	while not ResourceLoader.has_cached(its) and Time.get_ticks_msec() < till:
		await process_frame
	check(ResourceLoader.has_cached(its), "what moves a chest is read before the first E")
	check(ProjectSettings.get_setting("rendering/textures/light_projectors/filter") == RenderingServer.LIGHT_PROJECTOR_FILTER_LINEAR,
			"the game starts with the disco lamps' filter (as it changes, the engine throws away every pipeline it has)")


# ...and so is what a building's first switch asks for, if it has one.
func _switches() -> void:
	var Fountains = load("res://scripts/fountains.gd")
	var Horns = load("res://scripts/horn_mill_horns.gd")
	for kind: String in ["fountain_medium_holy", "hw_mill"]:
		var p := {"type": "building", "kind": kind, "pos": [0, 0, 0], "size": [1, 1, 1]}
		_free(_both(p))
		for on in [false, true]:
			Fountains._built.clear()
			Horns._have.clear()
			if on:
				p["power"] = 3
			var n = await load("res://scripts/off_main.gd").run(func(): return Finished.piece(p, {}, func(_p, _land): return null), "test", true)
			var had: int = Fountains._built.size() if kind != "hw_mill" else Horns._have.size()
			check(n is Node3D and had == (0 if not on else (1 if kind != "hw_mill" else Horns.KINDS.size())), "%s %s: %d things of it made ahead" % [kind, "on a switch" if on else "on none", had])
			_free([n])


# Several of them may stand on one line (the horns' shaders have up to nine, and only the first was kept: they came out nearly black).
func _texts() -> void:
	var its: PackedStringArray = Writer._uniforms_of("shader_type spatial;\nuniform float a = 1.0; uniform vec3 b : source_color; uniform sampler2D c;\nglobal uniform vec4 d;\ninstance uniform float e;\n\tuniform lowp vec4[2] f;")
	check(its == PackedStringArray(["a", "b", "c", "f"]), "every uniform of a shader is found, however many stand on a line (%s)" % [its])
	check(Writer._uniforms_of("shader_type spatial;\ninstance uniform float e; instance uniform float g;", true) == PackedStringArray(["e", "g"]), "...and each thing's own")


# Its sign says which key it is: the player's, not the one of whoever made the piece.
func _shrine() -> void:
	var Keybinds = load("res://scripts/keybinds.gd")
	var two := _both({"type": "shrine", "pos": [0, 0, 0], "rot": [0, 90, 0]})
	check(two[1] != null, "a shrine comes off the disk")
	Keybinds.setup({})
	root.add_child(two[1])
	var says: String = two[1].find_children("*", "Label3D", true, false)[0].text
	check(Keybinds.key_name("shrine").length() > 0 and says == "SHRINE\n%s: swap skills" % Keybinds.key_name("shrine"), "...and its sign has this player's key (%s)" % says.c_escape())
	_free(two)


# What makes a sound plays on the game's own channel for it: the slider in Settings is for that.
func _sound() -> void:
	var bus: String = load("res://scripts/sfx.gd").BUS
	for p: Dictionary in [{"type": "building", "kind": "fountain"}, {"type": "building", "kind": "waterfall"}]:
		p.merge({"pos": [0, 0, 0], "size": [1, 1, 1]})
		if not p["kind"] in load("res://scripts/hollow_buildings.gd").KINDS:
			continue
		var two := _both(p)
		var on: Array = [] if two[1] == null else two[1].find_children("*", "AudioStreamPlayer3D", true, false).map(func(a): return str(a.bus))
		check(not on.is_empty() and on.all(func(b): return b == bus), "%s is heard on %s (%s)" % [p["kind"], bus, on])
		_free(two)


# A part that is damaged (the power went): the thread that reads ahead leaves that to whoever puts the piece together, and then it is made again.
func _damaged() -> void:
	var p := {"type": "building", "kind": "barn", "pos": [0, 0, 0], "size": [1, 1, 1]}
	_free(_both(p))
	var k: String = Finished.key(p, {})
	var bulks := Array(DirAccess.get_files_at(DIR)).filter(func(f): return f.ends_with(".bulk"))
	check(not bulks.is_empty(), "a barn has big parts, in files of their own (%d)" % bulks.size())
	_anew()
	var data = Ahead.piece_file(Finished.path(k))
	for b: String in bulks:
		var zeros := PackedByteArray()
		zeros.resize(FileAccess.get_size(DIR + b))
		var f := FileAccess.open(DIR + b, FileAccess.WRITE)
		f.store_buffer(zeros)
		f.close()
	Ahead._make_ready(data)
	Finished._open[k] = data
	var n: Node3D = Finished.copy(k)
	check(n == null, "with its parts damaged it is not put together")
	_free([n])
	_empty()


# Nothing stays in memory that nobody has any more.
func _let_go() -> void:
	var two := _both({"type": "building", "kind": "barn", "pos": [0, 0, 0], "size": [1, 1, 1]})
	var had := Ahead.live.size()
	Ahead.let_go()
	check(had > 3 and Ahead.live.size() == had, "while the barn stands all it is made of stays (%d)" % had)
	_free(two)
	two.clear()
	Finished._open.clear()
	Ahead.let_go()
	check(Ahead.live.size() * 4 < had, "...and with the barn gone it goes (%d of %d left)" % [Ahead.live.size(), had])


# A prop put down open, unmade, spilled... stands so at once, and off the disk as well.
func _states() -> void:
	var had := {}
	for t: String in PropLib.type_names():
		var kind: String = PropAnims.kind(t)
		if had.has(kind) or not PropAnims.has_state(t):
			continue
		had[kind] = str(PropLib.placed({"type": "prop", "prop": t, "state": 1, "pos": [0, 0, 0]}))   # (its name: the map makes it a type of its own)
	check(had.has("sofabed") and had.has("recline") and had.has("bed") and had.has("oven"), "%d kinds of props have more than one state" % had.size())
	var moving := []
	var other := []
	var none := []
	for kind: String in had:
		var two := _both_looks(had[kind])
		if two[1] == null:
			none.append(had[kind])
		elif Writer.state(two[0]) != Writer.state(two[1]):
			other.append(had[kind])
		for a: Node in two[0].find_children("*", "Node3D", true, false) + [two[0]]:
			var tw = a.get("_tw")
			if tw is Dictionary and tw.values().any(func(x): return x is Tween and x.is_valid() and x.get_loops_left() >= 0):
				moving.append(had[kind])
		_free(two)
	check(had.values().all(func(t): return "#1" in t and PropLib.state_of(t) == 1), "...each put down in its second one (%s...)" % [had.values().slice(0, 3)])
	check(moving.is_empty(), "each of them is there at once: nothing is still on its way (%s)" % [moving])
	check(other.is_empty(), "...and is the same off the disk (%s)" % [other])
	print("      (made by their scripts each time: %s; why pieces aren't kept: %s)" % [none, Writer.why])
	var chair: String = had["recline"]
	var two := _both_looks(chair)
	for n: Node3D in two:
		var rest: Array = n.find_children("*", "Node3D", true, false).filter(func(x): return is_equal_approx(x.rotation.x, -0.12) and x.visible)
		check(rest.size() == 1, "a recliner put down reclined has its footrest up")
	_free(two)


# Flowing or not goes by a switch, for one off the disk as well.
func _fountain() -> void:
	var Fountain = load("res://scripts/fountain.gd")
	var two := _both({"type": "building", "kind": "fountain", "pos": [0, 0, 0], "size": [1, 1, 1]})
	check(two[1] != null, "a fountain comes off the disk")
	Fountain._built = {}   # (a start that never had to build one)
	var shown := func() -> int: return two[1].find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.visible).size()
	var all: int = shown.call()
	Fountain.set_flowing(two[1], false)
	var dry: int = shown.call()
	Fountain.set_flowing(two[1], true)
	check(dry < all and shown.call() == all, "...and its water stops and runs again (%d things seen, %d)" % [all, dry])
	_free(two)


# The blades of all grass are of one material that is told where the picnic blankets lie. A piece off the disk has that very one.
func _grass() -> void:
	var Ground = load("res://scripts/ground_block.gd")
	var blades: ShaderMaterial = Ground._tufts_mat()
	var with := func(n: Node) -> int: return n.find_children("*", "GeometryInstance3D", true, false).filter(func(g): return g.material_override == blades).size()
	var tried := 0
	for look in Ground.KINDS.size():
		var p := {"type": "ground", "look": look, "pos": [0, 0, 0], "size": [4, 0.3, 4]}
		var one: Node3D = Main._make_piece(p, {})
		var many: int = with.call(one)
		one.free()
		if many == 0:
			continue
		var two := _both(p)
		check(two[1] != null and with.call(two[1]) == many, "%s: its blades know of the blankets" % Ground.KINDS.keys()[look])
		_free(two)
		tried += 1
		if tried == 3:
			break
	check(tried > 0, "some ground has blades")


# Main never turns a bouncy pad or a shrine, whatever the map says.
func _turned() -> void:
	for type: String in ["bouncy", "bouncy_super", "shrine"]:
		var two := _both({"type": type, "look": 0, "pos": [1, 2, 3], "rot": [0, 90, 0]})
		check(two[1] != null and two[0].transform.is_equal_approx(two[1].transform), "%s with a turn stands as its script puts it" % type)
		_free(two)


# What is written in a building's own script counts for its ids.
func _ids() -> void:
	var Pack = load("res://tools/make_piece_pack.gd")
	check(Pack._own("building", "wayside_shrine").length() == 32 and Pack._own("building", "wayside_shrine") != Pack._own("building", "gallows"), "a building with a script of its own: its text is in its ids")
	check(Pack._own("building", "gallows") == Pack._own("building", "stocks") and Pack._own("model", "city/bush") == "", "...the same for all in that script, and nothing for the rest")
	var one := {[null, null]: PackedStringArray(["x"])}
	check(Pack._numbers(one, "a") != Pack._numbers(one, "b") and Pack._numbers(one, "a") == Pack._numbers(one, "a"), "another text, another id")


# A picture of noise begins with a few points and gets its size right after: Godot makes the first one on the main thread, whoever asked for it.
func _noise() -> void:
	var noise := FastNoiseLite.new()
	var was := Ahead.small_first
	Ahead.small_first = true   # (without a window they get their size at once)
	var made: Array = [Ahead.make([Ahead.PLAIN, null, null, PackedInt32Array([0]), [&"NoiseTexture2D", ["width", 64, "seamless", true], ["noise", 0], "", {}]], [noise]),
			MapCache._dec({"@r": 0}, [{"plain": "NoiseTexture2D", "vals": {"width": 64, "seamless": true}}], [null])]
	made[1].noise = noise
	Ahead.small_first = was
	for t: NoiseTexture2D in made:
		check(t.get_size() == Vector2(4, 4) and t.seamless, "a picture of noise off the disk begins with a few points")
	for i in 3:
		await process_frame
	for t: NoiseTexture2D in made:
		var till := Time.get_ticks_msec() + 10000   # (by the clock: a thread makes it, and frames without a window take no time at all)
		while Time.get_ticks_msec() < till and (t.get_image() == null or t.get_image().get_size() != Vector2i(64, 512)):
			await process_frame
		check(t.get_size() == Vector2(64, 512) and t.get_image() != null and t.get_image().get_size() == Vector2i(64, 512), "...and has its own size a moment later")
