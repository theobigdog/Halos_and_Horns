# Map pieces and props' looks as they stand once they are made: nodes, meshes, solids, materials, notes. Written down whole
# (finished_writer.gd), and put back here without reading the script that builds them or running a line of it.
#
# Why (Dec 30): map_cache.gd keeps the meshes the building scripts remember, but a map off the disk still had to read those scripts (a big map
# asks for over a hundred: 8 of its 15 seconds) and let them put every piece together again (6 more). The meshes themselves were 1.4.
#
#   piece(p, land, make)   main._piece_node: a map's piece, off the disk if it is there, else made as ever and written down for the next time
#   look(kind)             prop_library.gd make_visual: a prop's look, if it is there (keep_look writes it down: props_ahead.gd)
#   read(data)             a copy of a piece. Resources are known by what is in them (`_live`), so two pieces with the same mesh, material or shader share it.
#
# The files lie beside map_cache.gd's and are named, checked, read ahead and thrown away as those are; a piece that can't be kept whole has one
# that says so, and goes the old way.
extends RefCounted

const GroundMix = preload("res://scripts/ground_mix.gd")
const ShaderAhead = preload("res://scripts/shader_ahead.gd")
const MapCache = preload("res://scripts/map_cache.gd")
const Models = preload("res://scripts/models.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")

const FORMAT := 1
static var BOOKS: int = load("res://scripts/ground_block.gd").KINDS.keys().find("edge_books")

# What a written piece is: [nodes, resources].
# a node: [class, its parent's number, name, place, plain values [name, value, ...], values with something in them [name, value, ...], notes, notes with something in
#          them, groups, more {}]
# a resource: [what it is, whether each copy has its own, its name (a hash of all that is in it), the numbers of those it is made with, what is in it]
enum {FILE, SHADER, PAINT, PLAIN, MESH, MULTI, IMAGE, IMAGE3D, HOME}
enum {N_CLASS, N_UP, N_NAME, N_PLACE, N_PLAIN, N_WITH, N_NOTES, N_NOTES_WITH, N_GROUPS, N_MORE}

static var _live := {}        # a resource's name -> it, for every piece that has it
static var _open := {}        # a piece's key -> its data, once read: the next copy comes from there. null: it has no file, {}: it can't be kept whole
static var _facts := {}       # a building's kind -> how big it is (hollow_buildings.gd `size`, asked as it goes in)
static var _lock := Mutex.new()   # for all three: a round's props are put back on the main thread, maybe while a worker is at the next map
static var there := 0         # (this run) kinds put back from disk...
static var written := 0       # ...and written to it


# ---------------- a piece of the game ----------------

# `make`: given the piece and the land, makes it by its script, in its place (main._make_piece).
static func piece(p: Dictionary, land: Dictionary, make: Callable) -> Node3D:
	if not MapCache.enabled:
		return make.call(p, land)
	var k := MapCache.key(p, land)
	var stays: bool = p["type"] == "ground" and not land.is_empty()   # (one that lies on hills: its place is part of what it is)
	k += _place_in(p)
	var n := copy(k)
	if n != null:
		if not stays:
			_place(n, p)
		return n
	n = MapCache.piece(p, make.bind(p, land), land)
	if n != null and wanted(k):
		# (the second copy stands elsewhere and has none of the names a map gives it: nothing but its own place may hang on those)
		var q := p
		if not stays:
			q = p.duplicate()
			for x in ["id", "group", "power", "by"]:
				q.erase(x)
			if _place_in(p) == "":
				var turn: Array = p.get("rot", [0, 0, 0])
				q["pos"] = [float(p["pos"][0]) + 3.7, float(p["pos"][1]) + 0.4, float(p["pos"][2]) - 2.3]
				q["rot"] = [turn[0], float(turn[1]) + 77.0, turn[2]]
		var other: Node3D = make.call(q, land)
		for x: Node3D in [n, other]:
			if x != null and not stays:
				x.position = Vector3.ZERO
				x.rotation = Vector3.ZERO
		keep(k, n, other, _facts_of(p))
		if other != null:
			other.free()
		if not stays:
			_place(n, p)
	return n


# The few whose look goes by where they stand: a town building's rooms (which are lit, which windows are broken: town_windows.gd `seed_of`),
# floor tiles that lie as the world does however they are turned (models.gd `_align_turn`), and rows of books (book_row.gd).
static func _place_in(p: Dictionary) -> String:
	if p["type"] == "ground" and int(p.get("look", 0)) == BOOKS:
		return str(p["pos"]) + str(p.get("rot", ""))
	if p["type"] != "model":
		return ""
	var id := str(p.get("model", ""))
	if id.begins_with("city/building_") and (p.get("lit", false) or p.get("broken", false)):
		return str([roundi(float(p["pos"][0]) * 10.0), roundi(float(p["pos"][1]) * 10.0), roundi(float(p["pos"][2]) * 10.0)])
	if id in Models.WORLD_ALIGNED:
		return str(roundi(float(p.get("rot", [0, 0, 0])[1]) / 90.0))
	return ""


static func _place(n: Node3D, p: Dictionary) -> void:
	var at: Array = p["pos"]
	var turn: Array = p.get("rot", [0, 0, 0])
	n.position = Vector3(at[0], at[1], at[2])
	n.rotation = Vector3(deg_to_rad(turn[0]), deg_to_rad(turn[1]), deg_to_rad(turn[2]))


static func _facts_of(p: Dictionary) -> Dictionary:
	return {"kind": p["kind"], "size": load("res://scripts/hollow_buildings.gd").size(p["kind"])} if p["type"] == "building" else {}


# A prop's look, or null: it isn't there.
static func look(kind: String) -> Node3D:
	return copy(look_key(kind)) if MapCache.enabled else null


static func look_key(kind: String) -> String:
	return MapCache.key({"type": "prop", "kind": kind.trim_suffix("!")})   # (fixed in place: looks the same)


# Is it still to be written down? (`copy` has looked for it.)
static func wanted(k: String) -> bool:
	_hold()
	var yes: bool = MapCache.enabled and _open.has(k) and _open[k] == null and not MapCache.MultiFill.lost
	_lock.unlock()
	return yes


static func path(k: String) -> String:
	return MapCache.dir + ("%d %s %s" % [FORMAT, MapCache.version(), k]).sha1_text() + ".done"


# Another copy of the piece of that key, or null.
static func copy(k: String) -> Node3D:
	_hold()
	var n: Node3D = null
	if not _open.has(k):
		_open[k] = _file(path(k))
		if _open[k] is Array:
			there += 1
	if _open[k] is Array:
		n = read(_open[k])
	_lock.unlock()
	return n


static func _file(p: String) -> Variant:
	var data = MapCache._take(p)
	if data == null:
		if not FileAccess.file_exists(p):
			return null
		data = MapCache._load(p)
		if data == null:
			DirAccess.remove_absolute(p)   # (damaged: made again)
			return null
	if data[0].is_empty():
		return {}
	var facts: Dictionary = data[2]
	if facts.has("size"):
		_facts[facts["kind"]] = facts["size"]
	return data


# Two copies of a piece, as made: written down, or noted as one that can't be.
static func keep(k: String, a: Node, b: Node, facts := {}) -> void:
	var data = load("res://scripts/finished_writer.gd").of(a, b)
	if MapCache.MultiFill.lost:
		return   # (what is wrong without a window isn't kept: multi_fill.gd)
	if MapCache._store(path(k), [[], [], {}, FORMAT] if data == null else [data[0], data[1], facts, FORMAT]) and data != null:
		written += 1
	_hold()
	_open[k] = {}   # (this run goes on with its script's: both are there)
	_lock.unlock()


static func keep_look(kind: String, make: Callable) -> void:
	var k := look_key(kind)
	if not wanted(k):
		return
	var a: Node = make.call(kind)
	var b: Node = make.call(kind)
	keep(k, a, b)
	for n in [a, b]:
		if n != null:
			n.free()


# How big a building of that kind is, if one of them came off the disk (null: ask its script).
static func size_of(kind: String) -> Variant:
	return _facts.get(kind)


# The main thread can't simply wait for a worker, which may be waiting for an answer from it.
static func _hold() -> void:
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		_lock.lock()
		return
	while not _lock.try_lock():
		RenderingServer.force_sync()
		OS.delay_usec(100)


# ---------------- reading ----------------

# A copy of what finished_writer.gd wrote down. (What the copies share stays in `data` once it is made: read the same `data` again for another copy.)
static func read(data: Array, live := _live) -> Node:
	var res: Array = data[1]
	var got := []          # its resources, by number
	got.resize(res.size())
	for i in res.size():
		var r: Array = res[i]
		if r[1]:
			got[i] = _make(r, got)
			continue
		var o = live.get(r[2])
		if o == null:
			o = _make(r, got)
			live[r[2]] = o
		got[i] = o
	var made: Array[Node] = []
	made.resize((data[0] as Array).size())
	for i in made.size():
		var e: Array = data[0][i]
		var n: Node = ClassDB.instantiate(e[N_CLASS])
		var more: Dictionary = e[N_MORE]
		if more.has("script"):
			n.set_script(script_of(more["script"]))
		if e[N_NAME] != "":
			n.name = e[N_NAME]
		var plain: Array = e[N_PLAIN]
		for k in range(0, plain.size(), 2):
			n.set(plain[k], plain[k + 1])
		var with: Array = e[N_WITH]
		for k in range(0, with.size(), 2):
			n.set(with[k], got[with[k + 1][1]] if with[k + 1][0] == 0 else _back(with[k + 1], got, made))
		var place = e[N_PLACE]
		if place != null:
			if place is Vector3:
				(n as Node3D).position = place
			elif place is Array:
				(n as Node3D).position = place[0]
				(n as Node3D).rotation = place[1]
				(n as Node3D).scale = place[2]
			else:
				(n as Node3D).transform = place
		made[i] = n
		if e[N_UP] >= 0:
			made[e[N_UP]].add_child(n)
	for i in made.size():   # (what may be about any of its nodes)
		var e: Array = data[0][i]
		var n := made[i]
		var notes: Dictionary = e[N_NOTES]
		for k: StringName in notes:
			var v = notes[k]
			n.set_meta(k, v.duplicate(true) if v is Array or v is Dictionary else v)
		notes = e[N_NOTES_WITH]
		for k: StringName in notes:
			n.set_meta(k, _back(notes[k], got, made))
		for g: StringName in e[N_GROUPS]:
			n.add_to_group(g)
		var more: Dictionary = e[N_MORE]
		if more.is_empty():
			continue
		if more.has("vars"):
			for k in range(0, more["vars"].size(), 2):
				var v = more["vars"][k + 1]
				n.set(more["vars"][k], v.duplicate(true) if v is Array or v is Dictionary else v)
			for k in range(0, more["vars_with"].size(), 2):
				n.set(more["vars_with"][k], _back(more["vars_with"][k + 1], got, made))
		for k in range(0, more.get("told", []).size(), 2):
			(n as GeometryInstance3D).set_instance_shader_parameter(more["told"][k], more["told"][k + 1])
		if more.has("hears"):
			(n as Node3D).set_notify_transform(more["hears"][0])
			(n as Node3D).set_notify_local_transform(more["hears"][1])
		if more.has("owner"):
			n.owner = made[more["owner"]]
		if more.has("scene"):
			n.scene_file_path = more["scene"]
		for w: Array in more.get("wires", []):
			var to := Callable(made[w[1]], w[2])
			n.connect(w[0], to if w[3].is_empty() else to.bindv(w[3]), w[4])
		if more.has("watch"):
			GroundMix.watch(n, n.get_meta(&"gmix"))
	return made[0]


# "a.gd", or "a.gd/B": the class B inside it.
static func script_of(called: String) -> Script:
	var s: Script = load("res://scripts/" + called.get_slice("/", 0))
	return s.get(called.get_slice("/", 1)) if "/" in called else s


static func _back(e: Array, got: Array, made: Array) -> Variant:
	match e[0]:
		0:
			return got[e[1]]
		1:
			return made[e[1]]
		2:
			return (e[1] as Array).map(func(x): return _back(x, got, made))
		3:
			var out := {}
			for i in range(0, e[1].size(), 2):
				out[_back(e[1][i], got, made)] = _back(e[1][i + 1], got, made)
			return out
		5:
			return Array((e[1] as Array).map(func(x): return _back(x, got, made)), TYPE_OBJECT, e[2], script_of(e[3]) if e[3] != "" else null)
		6:
			var r := RandomNumberGenerator.new()
			r.seed = e[1]
			r.state = e[2]
			return r
		7:
			var o = script_of(e[1]).new()
			for k in range(0, e[2].size(), 2):
				var v = e[2][k + 1]
				o.set(e[2][k], v.duplicate(true) if v is Array or v is Dictionary else v)
			for k in range(0, e[3].size(), 2):
				o.set(e[3][k], _back(e[3][k + 1], got, made))
			return o
	return e[1].duplicate(true) if e[1] is Array or e[1] is Dictionary else e[1]


static func _make(r: Array, got: Array) -> Resource:
	var with: PackedInt32Array = r[3]
	var e = r[4]
	match r[0]:
		FILE:
			return load(e)
		SHADER:
			var sh := ShaderAhead.of(e[0])
			return _named(sh, e[1], e[2])
		PAINT:
			var m := ShaderMaterial.new()
			if e[0] >= 0:
				m.shader = got[with[e[0]]]
			for i in range(0, e[1].size(), 2):
				m.set_shader_parameter(e[1][i], e[1][i + 1])
			for i in range(0, e[2].size(), 2):
				var v = e[2][i + 1]
				m.set_shader_parameter(e[2][i], got[with[v]] if v is int else (v as Array).map(func(x): return got[with[x]] if x >= 0 else null))
			if e[3] >= 0:
				m.next_pass = got[with[e[3]]]
			if e[4] != 0:
				m.render_priority = e[4]
			return _named(m, e[5], e[6])
		MESH:
			var surfaces := []
			for i in e[0].size():
				var s: Dictionary = e[0][i]
				if r[1]:
					s = s.duplicate()
				if e[1][i] >= 0:
					s["material"] = got[with[e[1][i]]]
				surfaces.append(s)
			var am := ArrayMesh.new()
			if e[3] != null:   # (before the surfaces: they are read by how many there are)
				am.set(&"_blend_shape_names", e[3])
				am.blend_shape_mode = e[4]
			if not surfaces.is_empty():
				am.set(&"_surfaces", surfaces)
			if e[2] != AABB():
				am.custom_aabb = e[2]
			if e[7] >= 0:
				am.shadow_mesh = got[with[e[7]]]
			return _named(am, e[5], e[6])
		MULTI:
			var mm := MultiMesh.new()
			mm.transform_format = e[0]
			mm.use_colors = e[1]
			mm.use_custom_data = e[2]
			if e[7] >= 0:
				mm.mesh = got[with[e[7]]]
			mm.instance_count = e[3]
			mm.visible_instance_count = e[4]
			if e[5] != AABB():
				mm.custom_aabb = e[5]
			if e[3] > 0:
				mm.buffer = e[6]
			return _named(mm, e[8], e[9])
		IMAGE:
			return _named(ImageTexture.create_from_image(Image.create_from_data(e[0], e[1], e[2], e[3], e[4])), e[5], e[6])
		IMAGE3D:
			var layers: Array[Image] = []
			for x: Array in e[5]:
				layers.append(Image.create_from_data(x[0], x[1], x[2], e[0], x[3]))
			var t3 := ImageTexture3D.new()
			t3.create(e[0], e[1], e[2], e[3], e[4], layers)
			return _named(t3, e[6], e[7])
		HOME:
			return _at_home(r, got)
	var o: Resource = ClassDB.instantiate(e[0])
	for i in range(0, e[1].size(), 2):
		o.set(e[1][i], e[1][i + 1])
	for i in range(0, e[2].size(), 2):
		o.set(e[2][i], got[with[e[2][i + 1]]])
	return _named(o, e[3], e[4])


# What changes for every piece at once while the game runs (finished_writer.gd HOMES), by a list in its script: the one there, else this one is put
# there, as it should be right now. (Not the bakery's: a big script, not read for this alone. graphics.gd tells those by `detail`.)
static func _at_home(r: Array, got: Array) -> Resource:
	var h: Array = r[4]   # [script, variable, key, which of its passes, what it is otherwise, what is in it]
	if h[4] == -1:   # (a picture: its script gives it out)
		return load("res://scripts/" + h[0]).call(h[1])
	var bare := [h[4], r[1], r[2], r[3], h[5]]
	if h[0] == "bakery.gd" and not ResourceLoader.has_cached("res://scripts/bakery.gd"):
		var b: Resource = _make(bare, got)
		_bakery.append(b)
		detail(load("res://scripts/graphics.gd").quality >= 1)
		return b
	var s: Script = load("res://scripts/" + h[0])
	var there_now = s.get(h[1])
	var m: Resource = there_now.get(h[2]) if there_now is Dictionary else there_now
	if m == null:
		match h[1]:
			"_grime":
				m = s.grime_material()
			"_lit_mat":
				m = s.lit_material()
			"_inside_mat":
				m = s.inside_material()
			"_mat":
				m = s.material()
	if m != null:
		for i in h[3]:
			m = m.next_pass
		return m
	m = _make(bare, got)
	if h[3] > 0:   # (a later pass of one that is made next, and put there)
		return m
	if there_now is Dictionary:
		there_now[h[2]] = m
	else:
		s.set(h[1], m)
	match h[0]:
		"models.gd":
			if h[1] == "_grimes":
				s._last_pass(m).next_pass = s._snow_for(m)
		"decor.gd":
			m.set_shader_parameter("night", clampf(s._night * 1.4, 0.0, 1.0))
		"flora.gd":
			m.set_shader_parameter("to_sun", s._to_sun)
			m.set_shader_parameter("night", s._night)
		"bakery.gd":
			detail(load("res://scripts/graphics.gd").quality >= 1)
			s.set_detail(load("res://scripts/graphics.gd").quality >= 1)
		"water_deep.gd":
			if m.next_pass != null:
				m.set_shader_parameter("haze", s._haze)
	return m


static var _bakery := []


# (graphics.gd, as bakery.gd set_detail)
static func detail(on: bool) -> void:
	for m: Material in _bakery:
		if m is ShaderMaterial:
			m.set_shader_parameter("detail", on)


static func _named(o: Resource, name: String, notes: Dictionary) -> Resource:
	if name != "":
		o.resource_name = name
	for k: StringName in notes:
		var v = notes[k]
		o.set_meta(k, v.duplicate(true) if v is Array or v is Dictionary else v)
	return o
