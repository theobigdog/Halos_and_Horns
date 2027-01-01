# Map pieces and props' looks as they stand once they are made: nodes, meshes, solids, materials, notes. Written down whole
# (finished_writer.gd), and put back here without reading the script that builds them or running a line of it.
#
# Why (Dec 30): map_cache.gd keeps the meshes the building scripts remember, but a map off the disk still had to read those scripts (a big map
# asks for over a hundred: 8 of its 15 seconds) and let them put every piece together again (6 more). The meshes themselves were 1.4.
#
#   piece(p, land, make)   map_pieces.gd node: a map's piece, off the disk if it is there, else made as ever and written down for the next time
#   look(kind)             prop_library.gd make_visual: a prop's look, if it is there (keep_look writes it down: props_ahead.gd)
#   read(data)             a copy of a piece. Resources are known by what is in them (finished_ahead.gd `live`), so two pieces with the same mesh, material or
#                          shader share it.
#   expect(map)            a map is coming: its files are read, and what is in them made, on threads of their own (finished_ahead.gd)
#   `later`                (all of these) the copy's own materials get their shader once the engine has read it, not here and now: for a map behind its
#                          loading screen, which waits for ShaderAhead.dressed() before anybody sees it
#
# The files lie beside map_cache.gd's; a piece that can't be kept whole has one that says so, and goes the old way.
extends RefCounted

const GroundMix = preload("res://scripts/ground_mix.gd")
const Ahead = preload("res://scripts/finished_ahead.gd")
const MapCache = preload("res://scripts/map_cache.gd")
const Models = preload("res://scripts/models.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")
const Ids = preload("res://scripts/finished_ids.gd")

const FORMAT := 4   # (another one whenever finished_ahead.gd comes to read them another way: files outlive an update, and an old one is told by nothing else)
static var _engine: int = Engine.get_version_info()["hex"]
static var _books := -1
static var BOOKS: int:   # (asked when a ground comes: nobody reads ground_block.gd for a menu)
	get:
		if _books < 0:
			_books = load("res://scripts/ground_block.gd").KINDS.keys().find("edge_books")
		return _books

# What a written piece is: [nodes, resources].
# a node: [class, its parent's number, name, place, plain values [name, value, ...], values with something in them [name, value, ...], notes, notes with something in
#          them, groups, more {}]
# a resource: finished_ahead.gd
enum {N_CLASS, N_UP, N_NAME, N_PLACE, N_PLAIN, N_WITH, N_NOTES, N_NOTES_WITH, N_GROUPS, N_MORE}

static var _open := {}        # a piece's key -> its data, once read: the next copy comes from there. null: it has no file, {}: it can't be kept whole
static var _facts := {}       # a building's kind -> what is noted about it (_facts_of)
static var _used := {}        # the files the map that goes in took, and the round's props (note)
static var _lock := Mutex.new()   # for all three: a round's props are put back on the main thread, maybe while a worker is at the next map
static var writes := false:   # Only a copy of the game without a window, or a tool, writes any (piece_copies.gd): everything there is on one thread. In the game itself the
	set(yes):                 # pieces are made on a worker, and the throwaway ones freed there while the main thread was still told about them: a crash (Dec 30).
		writes = yes
		if yes:   # (what the building kits count on from piece to piece is told from other numbers by this: finished_writer.gd `_count_anew`)
			for i in 2:
				var kit: GDScript = load("res://scripts/" + ["kitchen_parts.gd", "fine_kit.gd"][i])
				kit._group = maxi(kit._group, [1000000, 8000000][i])
static var there := 0         # (this run) kinds put back from disk...
static var written := 0       # ...and written to it
static var missing := 0       # of the map asked for last (expect): kinds of pieces with no file


# ---------------- a piece of the game ----------------

# `make`: given the piece and the land, makes it by its script, in its place (map_pieces.gd make).
static func piece(p: Dictionary, land: Dictionary, make: Callable, later := false) -> Node3D:
	if not MapCache.enabled:
		return make.call(p, land)
	var k := key(p, land)
	var stays: bool = p["type"] == "ground" and not land.is_empty()   # (one that lies on hills: its place is part of what it is)
	var n := copy(k, later)
	if n != null:
		if not stays:
			_place(n, p)
		if (p.has("power") or p.get("dry", false)) and p["type"] == "building" and OS.get_thread_caller_id() != OS.get_main_thread_id():
			_switchable(p["kind"])
		return n
	n = MapCache.piece(p, make.bind(p, land), land)
	if n != null and wanted(k):
		# (the second copy stands elsewhere and has none of the names a map gives it: nothing but its own place may hang on those)
		var q := p
		if not stays:
			q = p.duplicate()
			for x in MapCache.UNSEEN:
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
				if _any_size(p):
					x.scale = Vector3.ONE
		keep(k, n, other, _facts_of(p))
		if other != null:
			other.free()
		if not stays:
			_place(n, p)
	return n


# What the piece is, and after a line's end whose making it is: finished_ids.gd's number, or where there is none the build's.
static func key(p: Dictionary, land: Dictionary) -> String:
	var q := p
	if p.has("size") and _any_size(p):
		q = p.duplicate()
		q.erase("size")
	return _made_by(MapCache.key(q, land) + _place_in(p), Ids.of(p, not land.is_empty(), Models.festive))


static func _made_by(k: String, id: int) -> String:
	return "%s\n%s" % [k, id if id != 0 else MapCache.version()]


# Is its size only how big the whole of it is drawn? Then one file does for every size, and `_place` gives it its own.
static func _any_size(p: Dictionary) -> bool:
	return p["type"] == "building" and not Ids.looks_at_size(p["kind"])


# Something else kept the same way: the scenery round a map, the title's set. `what`: all that decides how it looks, but the settings.
static func thing(what: Array, make: Callable, later := false) -> Node3D:
	if not MapCache.enabled:
		return make.call()
	var k := thing_key(what)
	var n := copy(k, later)
	if n == null:
		n = make.call()
		if n != null and wanted(k):
			var other: Node = make.call()
			keep(k, n, other)
			other.free()
	return n


static func thing_key(what: Array) -> String:
	return _made_by(MapCache.key({"type": "thing", "what": what}), Ids.thing(what, Models.festive))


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
	if not p["type"] in ["bouncy", "bouncy_super", "shrine"]:   # (map_pieces.gd make never turns those)
		n.rotation = Vector3(deg_to_rad(turn[0]), deg_to_rad(turn[1]), deg_to_rad(turn[2]))
	if p.has("size") and _any_size(p):
		n.scale = Vector3(p["size"][0], p["size"][1], p["size"][2])


# What a map asks of a building's script as it goes in, noted with it: how big it is, where its hooks are, a palm's coconuts, a bakery's Cakie
# (main.load_map. Dec 30: half a second there went on reading four big scripts for a handful of numbers).
static func _facts_of(p: Dictionary) -> Dictionary:
	if p["type"] != "building":
		return {}
	var HB = load("res://scripts/hollow_buildings.gd")
	var kind: String = p["kind"]
	return {"kind": kind, "size": HB.size(kind), "hooks": hooks_of(kind), "nuts": nuts_of(kind), "cakie": cakie_of(kind)}


static func fact(kind: String, what: String, ask: Callable) -> Variant:
	var f: Dictionary = _facts.get(kind, {})
	return f[what] if f.has(what) else ask.call()


static func hooks_of(kind: String) -> Array:
	return fact(kind, "hooks", func():
		var HB = load("res://scripts/hollow_buildings.gd")
		return Array(HB.Hooks.spots(kind)) if kind in HB.HOOKS else [])


static func nuts_of(kind: String) -> Array:
	return fact(kind, "nuts", func():
		var HB = load("res://scripts/hollow_buildings.gd")
		return Array(HB.Trees.coconut_spots(kind)) if HB.is_of(kind, "Trees") and HB.Trees.Palms.PALMS.has(kind) else [])


static func cakie_of(kind: String) -> Vector3:
	return fact(kind, "cakie", func(): return load("res://scripts/hollow_buildings.gd").Bakery.cakie_spot() if kind == "bakery" else Vector3.ZERO)


# A prop's look, or null: it isn't there.
static func look(kind: String, later := false) -> Node3D:
	return copy(look_key(kind), later) if MapCache.enabled else null


# Is it there? (Then the next `look` takes it.)
static func has_look(kind: String) -> bool:
	if not MapCache.enabled:
		return false
	var k := look_key(kind)
	_hold()
	_look_for(k)
	var yes: bool = _open[k] is Array
	_lock.unlock()
	return yes


static func look_key(kind: String) -> String:
	return _made_by(MapCache.key({"type": "prop", "kind": kind.trim_suffix("!")}), Ids.look(kind, Models.festive))   # (fixed in place: looks the same)


# Is it still to be written down? (`copy` has looked for it.)
static func wanted(k: String) -> bool:
	_hold()
	var yes: bool = writes and MapCache.enabled and _open.has(k) and _open[k] == null and not MapCache.MultiFill.lost
	_lock.unlock()
	return yes


# The name of its file (finished_ahead.gd).
static func path(k: String) -> String:
	return ("%d %d %s" % [FORMAT, _engine, k]).sha1_text() + ".done"


static func _look_for(k: String) -> void:
	if _open.has(k) and not (_open[k] == null and MapCache.PieceCopies.helped and Ahead.is_there(path(k))):   # (a copy of the game may have made it since)
		return
	_open[k] = _file(path(k))
	if _open[k] is Array:
		there += 1


# Another copy of the piece of that key, or null. (`noted`: it is for the map that is played on.)
static func copy(k: String, later := false, noted := true) -> Node3D:
	_hold()
	var n: Node3D = null
	_look_for(k)
	if _open[k] is Array:
		if noted:
			_used[path(k)] = true
		var broken := Ahead.broken
		n = read(_open[k], Ahead.live, later)
		if Ahead.broken != broken:   # (a part of it is damaged: made by its script, as ever)
			_open[k] = null
			n.queue_free()
			n = null
	_lock.unlock()
	return n


# A map is coming (its pieces of these types; the land's festive lights are part of what they are: Models.festive). How much of it is on the disk, 0..1.
static func expect(m: Dictionary, types: Array) -> float:
	_hold()
	_used.clear()
	_lock.unlock()
	if not MapCache.enabled or not Ahead.may():
		return 0.0
	var files := _files_of(m, types)
	var got := files.keys().filter(Ahead.is_there)
	Ahead.want(got)
	missing = files.size() - got.size()
	return float(got.size()) / maxi(files.size(), 1)


static func _files_of(m: Dictionary, types: Array) -> Dictionary:
	var land: Dictionary = m.get("terrain", {})
	var was := Models.festive
	Models.festive = m["weather"] == "snow"
	var files := {}
	for p: Dictionary in m["pieces"]:
		if p["type"] in types:
			files[path(key(p, land))] = true
	Models.festive = was
	return files


# Creative opens that map (editor.gd made_kept): the same pieces are asked for there, and nothing is noted for the next start.
static func look_forward(m: Dictionary, types: Array) -> void:
	if MapCache.enabled and Ahead.may():
		Ahead.want(_files_of(m, types).keys().filter(Ahead.is_there))


# These props' looks are asked for next.
static func expect_looks(kinds: Array) -> void:
	if MapCache.enabled and Ahead.may():
		_hold()
		var keys := kinds.map(look_key).filter(func(k): return not _open.has(k))
		_lock.unlock()
		Ahead.want(keys.map(path))


# What a building's first switch asks for is made with it, on the worker, as it is where a script builds it: in a round that is a hitch (Dec 31).
static func _switchable(kind: String) -> void:
	if kind == "hw_mill":
		var horns: GDScript = load("res://scripts/horn_mill_horns.gd")
		for one: String in horns.KINDS:
			horns.parts(one)
	elif kind == "fountain":
		load("res://scripts/fountain.gd").ready_to_switch()
	elif kind.begins_with("fountain_"):
		load("res://scripts/fountains.gd")._data(kind)


# The map is in, and the round's props are there: what they took is where the next start begins (finished_ahead.gd `start`). And what only this map's
# pieces had is let go: the looks of props stay, any of them may be put down again.
static func settle(noted: bool) -> void:
	Ahead.drop()
	_hold()
	var files := _used.keys()
	var gone := []
	for k: String in _open.keys():
		if _open[k] is Array and not "\"type\":\"prop\"" in k:
			gone.append(_open[k])
			_open.erase(k)
	_lock.unlock()
	BgTasks.add(func():
		gone.clear()
		Ahead.let_go()
		if noted and MapCache.enabled and not files.is_empty():
			Ahead.note(files), "finished pieces put away")


static func _file(p: String) -> Variant:
	var data = Ahead.take(p)
	if data == null:
		data = Ahead.piece_file(p)   # (it may have been written since a thread looked)
	if data == null:
		if FileAccess.file_exists(Ahead.dir + p):
			DirAccess.remove_absolute(Ahead.dir + p)   # (damaged, or a part of it is gone: made again)
		return null
	if data[0].is_empty():
		return {}
	var facts: Dictionary = data[2]
	if facts.has("size"):
		_facts[facts["kind"]] = facts
	return data


# Two copies of a piece, as made: written down, or noted as one that can't be.
static func keep(k: String, a: Node, b: Node, facts := {}) -> void:
	var data = load("res://scripts/finished_writer.gd").of(a, b)
	if MapCache.MultiFill.lost:
		return   # (what is wrong without a window isn't kept: multi_fill.gd)
	if Ahead.store_piece(path(k), [[], [], {}, FORMAT] if data == null else [data[0], data[1], facts, FORMAT]) and data != null:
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
	return _facts[kind]["size"] if _facts.has(kind) else null


# The main thread can't simply wait for a worker, which may be waiting for an answer from it.
static func _hold() -> void:
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		_lock.lock()
		return
	while not _lock.try_lock():
		BgTasks.main_waits = true
		Ahead.pause()
	BgTasks.main_waits = false


# ---------------- reading ----------------

# A copy of what finished_writer.gd wrote down. (What the copies share stays in `data` once it is made, in the place of what it was made from: read the
# same `data` again for another copy.)
static func read(data: Array, live := Ahead.live, later := false) -> Node:
	var res: Array = data[1]
	var got := []          # its resources, by number
	got.resize(res.size())
	for i in res.size():
		var r = res[i]
		if r is Array:
			if r[0] == Ahead.HOME:
				got[i] = _at_home(r, got, live)   # (asked for each time: whoever keeps it may have another by now)
				continue
			if r[1]:
				got[i] = Ahead.make(r, got, later)
				continue
			r = Ahead.shared(r, got, live, later)
			res[i] = r
		got[i] = r
	var made: Array[Node] = []
	made.resize((data[0] as Array).size())
	var new_here := FirstDraw.paced   # (a graphics card that has to make everything: a little at a time)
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
		if new_here and n is GeometryInstance3D:
			FirstDraw.turn(n)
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


# What changes for every piece at once while the game runs (finished_writer.gd HOMES), by a list in its script: the one there, else this one is put
# there, as it should be right now. (Not the bakery's: a big script, not read for this alone. graphics.gd tells those by `detail`.)
# (Never `later`: the scripts copy these for their own.)
static func _at_home(r: Array, got: Array, live: Dictionary) -> Resource:
	var h: Array = r[4]   # [script, variable, key, which of its passes, what it is otherwise, what is in it]
	if h[4] == -1:   # (a picture: its script gives it out)
		return load("res://scripts/" + h[0]).call(h[1])
	var bare := [h[4], r[1], r[2], r[3], h[5]]
	if h[0] == "bakery.gd" and not ResourceLoader.has_cached("res://scripts/bakery.gd"):
		var b: Resource = Ahead.shared(bare, got, live)
		if not b in _bakery:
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
	m = Ahead.make(bare, got)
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
		"kitchen_light.gd":
			s.tell(m)
		"terrain.gd":
			s._hole_params(m)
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
