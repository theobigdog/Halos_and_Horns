# The graphics card made ready for maps nobody has opened here yet, while the menu is up (Dec 30).
#
# On every PC the graphics card's driver has to make machine code of each look a map has, once: up to a minute of all processors for a big map, and that was
# the longest wait a new player had left. Other games do it at their first start ("compiling shaders"). It needs no map: a look is its shader's text and
# the layout of its mesh (first_draw.gd). So a list of a map's looks is enough, and a stand-in for each: a mesh of the same layout with one triangle of no size,
# in a material with the same shader. It is never in a world and never drawn: the engine asks the driver for its pipelines as soon as it has a mesh. When they
# are done it goes, and what the driver made of it is in the pipeline cache: the map then opens as if it had been played here before.
#
#   of(root, looks, texts)     what there is under `root`, for a list
#   write, read                a list in a file: a copy of the game makes one for every map whose pieces it has made (piece_copies.gd). Those of the
#                              game's own maps come with it, all in one (PACK, made with the shaders by tools/make_shader_pack.gd): a new player has no pieces yet
#   tick(quiet)                main.gd, every frame: goes through the lists while nobody waits for anything, as many at once as the processor has to spare
#
# (The quicker versions the engine makes of each once it is drawn are not made here: nothing waits for those.)
extends RefCounted

const BgTasks = preload("res://scripts/bg_tasks.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")
const Ahead = preload("res://scripts/finished_ahead.gd")
const PACK := "res://assets/shaders/looks.pack"   # [{"<map> <quality>": numbers of its looks}, [[name, how], ...], texts, 1]
const EVERY := "every piece"    # one more list in it: what a map somebody built themselves may have. It comes last
const QUIET_AFTER := 3000       # msec with nothing going on before it begins (a first guess)
const LOOK_AGAIN := 5000        # msec: copies of the game may have written another list
const AT_ONCE := 6              # stand-ins put away in one frame
const SLICE_MS := 200           # a task makes stand-ins for so long, then the next one does: with few processors the engine's pool has one place for all of ours
const LAST_FEW := 6             # (they are saved while so many are still on their way: the engine looks as one gets done)
const ROOM_MB := 1500           # of the PC's memory must be free: the driver takes up to 2 GB more while it is at it (Dec 31)
const SAVE_MB := 96.0           # the engine saves its pipelines each time so much is new, and nothing can be drawn meanwhile (cache_guard.gd)

# How to make a stand-in: [class, casts shadows, how far it can be seen through, how it fades, a crowd's [colours, own values] or null, its mesh's class,
#                          [[layout, primitive, material], ...], the material over all of it, the one on top]
# A material: null, [the name of its shader's text, the next pass], or one of the engine's own: [class, [switch, value, ...], [pictures it has], the next pass]
enum {CLASS, SHADOWS, SEEN_THROUGH, FADES, CROWD, MESH, SURFACES, OVER, ON_TOP}

static var enabled := true      # (a test's or tool's doing)
static var all := 0             # looks this PC had never drawn, in the lists gone through so far in this run...
static var done := 0            # ...and those that are ready now
static var _to_come := 0        # looks there will be in all, as far as the pack's lists tell
static var _go := false
static var _quiet_since := 0
static var _look_at := 0
static var _task := -1
static var _lists := []         # lists to go through, the next one last: a file, or a map of the pack's ("<map> <quality>")
static var _listed := {}        # those that were on it in this run
static var pack := PACK         # (a test has its own)
static var _pack := []          # what is in it, while it is needed
static var _packed := {}        # the maps in it, once it was read
static var _set := ""           # the settings `_todo` is for
static var _asked := -100000    # when they were looked for last
static var _now := ""           # the list it is at
static var _read_in := []       # what is in it, once a task has read it
static var _todo := []          # [its number, its name, how to make it], the next one last
static var _texts := {}
static var _names := {}         # those of them this list's looks have
static var _out := []           # with the driver: [the stand-in, its number, the frame it was made in, the mark behind its pipelines or -1]
static var _through := []       # lists that are done
static var _shaders := {}
static var _saves := 0.0        # (the setting as it was)
static var short := false       # too little memory is free: nothing is made ready till there is more
static var _room_at := 0
static var _no_use := false     # what the engine makes ready now would be the wrong thing (_as_begun)
static var _pictures := 0       # drawn when this looked last
static var _ticked := 0
static var _began := 0          # this list: since when (msec)...
static var _waited := 0         # ...how long nothing more was asked for because the driver had enough (usec)...
static var _took := 0           # ...and how long it took to make the stand-ins (usec)
static var _lock := Mutex.new() # for _go, _todo, _out
static var _pack_lock := Mutex.new()


# ---------------- a list ----------------

# Every look under `root` that isn't in `looks` yet: its name (first_draw.gd) -> how to make a stand-in. `texts`: the shaders' by their names.
static func of(root: Node, looks: Dictionary, texts: Dictionary, mats := {}) -> void:
	for g: GeometryInstance3D in FirstDraw.parts(root):
		var k := FirstDraw._look(g, mats)
		if not looks.has(k) and not FirstDraw.NAKED in k:
			var how = _how(g, texts)
			if how != null:
				looks[k] = how


static func _how(g: GeometryInstance3D, texts: Dictionary) -> Variant:
	var mesh: Mesh = null
	var crowd = null
	if g is MeshInstance3D:
		mesh = g.mesh
	elif g is MultiMeshInstance3D and g.multimesh != null:
		mesh = g.multimesh.mesh
		crowd = [g.multimesh.use_colors, g.multimesh.use_custom_data]
	if mesh == null or not (mesh is ArrayMesh or mesh is PrimitiveMesh):
		return null
	var surfaces := []
	for i in mesh.get_surface_count():
		var m: Material = g.get_active_material(i) if g is MeshInstance3D else mesh.surface_get_material(i)
		var own := mesh is ArrayMesh
		surfaces.append([mesh.surface_get_format(i) if own else 0, mesh.surface_get_primitive_type(i) if own else 0, _paint(m, texts)])
	return [g.get_class(), g.cast_shadow, 0.5 if g.transparency > 0.0 else 0.0, g.visibility_range_fade_mode, crowd, mesh.get_class(), surfaces,
			_paint(g.material_override, texts), _paint(g.material_overlay, texts)]


static func _paint(m: Material, texts: Dictionary, deep := 0) -> Variant:
	if m == null or deep > 8:
		return null
	if m is ShaderMaterial:
		var name := ""
		if m.shader != null:
			name = FirstDraw.name_of(m.shader.code)
			texts[name] = m.shader.code
		return [name, _paint(m.next_pass, texts, deep + 1)]
	FirstDraw._switches(m)
	var names: Array = FirstDraw._switch_names[m.get_class()]
	var values := []
	for n: String in names[0]:
		values.append_array([n, m.get(n)])
	return [m.get_class(), values, names[1].filter(func(n): return m.get(n) != null), _paint(m.next_pass, texts, deep + 1)]


# `where`: the map, or whatever it is a list of.
static func write(file: String, where: String, looks: Dictionary, texts: Dictionary) -> bool:
	return Ahead.store_file(file, [where, looks, texts, 1])


# [what it is of, looks, texts], or null.
static func read(file: String) -> Variant:
	var got = Ahead.read_file(file)
	return got.slice(0, 3) if got is Array and got[1] is Dictionary and got[2] is Dictionary else null


# ---------------- a stand-in ----------------

# `shaders`: text's name -> its shader.
static func stand_in(how: Array, shaders: Dictionary) -> GeometryInstance3D:
	var mesh: Mesh = ClassDB.instantiate(how[MESH])
	if mesh is ArrayMesh:
		mesh.set(&"_surfaces", how[SURFACES].map(func(s): return _surface(s[0], s[1], _painted(s[2], shaders))))
	elif not how[SURFACES].is_empty():
		mesh.surface_set_material(0, _painted(how[SURFACES][0][2], shaders))
	var g: GeometryInstance3D = MeshInstance3D.new() if how[CROWD] == null else MultiMeshInstance3D.new()
	g.cast_shadow = how[SHADOWS]
	g.transparency = how[SEEN_THROUGH]
	g.visibility_range_fade_mode = how[FADES]
	g.material_override = _painted(how[OVER], shaders)
	g.material_overlay = _painted(how[ON_TOP], shaders)
	if how[CROWD] == null:   # (last: from here on the engine knows of it)
		(g as MeshInstance3D).mesh = mesh
	else:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = how[CROWD][0]
		mm.use_custom_data = how[CROWD][1]
		mm.mesh = mesh
		mm.instance_count = 1
		(g as MultiMeshInstance3D).multimesh = mm
	return g


# One triangle, all three corners in one place, laid out as the real one is.
static func _surface(layout: int, primitive: int, m: Material) -> Dictionary:
	const N := 3
	var s := {"format": layout, "primitive": primitive, "vertex_count": N, "aabb": AABB(Vector3.ZERO, Vector3.ONE * 0.01), "uv_scale": Vector4.ZERO,
			"vertex_data": _zeros((RenderingServer.mesh_surface_get_format_vertex_stride(layout, N) + RenderingServer.mesh_surface_get_format_normal_tangent_stride(layout, N)) * N)}
	var more := RenderingServer.mesh_surface_get_format_attribute_stride(layout, N) * N
	if more > 0:
		s["attribute_data"] = _zeros(more)
	more = RenderingServer.mesh_surface_get_format_skin_stride(layout, N) * N
	if more > 0:
		s["skin_data"] = _zeros(more)
	if layout & Mesh.ARRAY_FORMAT_INDEX:
		s["index_count"] = N
		s["index_data"] = _zeros(2 * N)
	if m != null:
		s["material"] = m
	return s


static func _zeros(n: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(n)
	return b


static func _painted(p: Variant, shaders: Dictionary) -> Material:
	if p == null:
		return null
	var m: Material
	if p.size() == 2:
		m = ShaderMaterial.new()
		if p[0] != "":
			m.shader = shaders[p[0]]
	else:
		m = ClassDB.instantiate(p[0])
		for i in range(0, p[1].size(), 2):
			m.set(p[1][i], p[1][i + 1])
		for n: String in p[2]:
			m.set(n, _dot())
	m.next_pass = _painted(p[p.size() - 1], shaders)
	return m


static var _white: ImageTexture

static func _dot() -> ImageTexture:
	if _white == null:
		_white = ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))
	return _white


# The names of the texts a look needs.
static func _needs(how: Array) -> Array:
	var out := {}
	var ask: Array = [how[OVER], how[ON_TOP]] + how[SURFACES].map(func(s): return s[2])
	while not ask.is_empty():
		var p = ask.pop_back()
		if p != null:
			if p.size() == 2 and p[0] != "":
				out[p[0]] = true
			ask.append(p[p.size() - 1])
	return out.keys()


# ---------------- in the menu ----------------

# How far it is, 0..1; 1: there is nothing to do, as far as anybody knows.
static func far() -> float:
	var of := maxi(all, _to_come)
	return 1.0 if done >= of or short or _no_use else float(done) / of


# Has it gone through all of that map's looks? (In this run: at the next start they are among those this PC has drawn.)
static func is_ready(map: String) -> bool:
	var quality: int = load("res://scripts/graphics.gd").quality
	return load("res://scripts/piece_copies.gd").looks_file(map, quality) in _through or "%s %d" % [map, quality] in _through or "%s %d" % [EVERY, quality] in _through


# `quiet`: the menu or the lobby is up, and nobody waits for anything.
static func tick(quiet: bool) -> void:
	if not enabled or DisplayServer.get_name() == "headless":
		return
	_put_away()
	var now := Time.get_ticks_msec()
	if not quiet:
		_quiet_since = now
	if now >= _room_at:
		_room_at = now + 1000
		_look_for_room(load("res://scripts/piece_copies.gd").free_mb())
		_no_use = not _as_begun()
	var pictures := FirstDraw.pictures()
	_lock.lock()
	_go = quiet and not short and not _no_use and pictures > _pictures and now - _quiet_since >= QUIET_AFTER and not BgTasks.stopping
	_lock.unlock()
	_pictures = pictures
	var since := now - _ticked
	_ticked = now
	if quiet:   # (all that is new is saved in one go then, and nothing can be drawn meanwhile: not as a round begins)
		_saving(_go and all > done + LAST_FEW)
	if not _go or _task >= 0 and not WorkerThreadPool.is_task_completed(_task):
		return
	if now >= _look_at and _set != "" and _set != FirstDraw._set_up(null):   # (other graphics settings: other looks, and other pipelines)
		_start_over()
	if not _todo.is_empty():
		FirstDraw.watch()
		if FirstDraw.has_room():
			_task = BgTasks.add(_make, "looks made ready")
		else:
			_waited += since * 1000
		return
	if now < _look_at:
		return
	_look_at = now + 250
	if not _out.is_empty():
		return
	if _now != "":
		if _read_in.is_empty():   # (it is through, or couldn't be read)
			_through.append(_now)
			if _began > 0:
				print("boot: %s is ready after %.1f s (%.1f s of it with enough to do for the driver, %.1f s to make its looks)" % [_now.get_file(), (now - _began) / 1000.0, _waited / 1e6, _took / 1e6])
			_began = 0
			_now = ""
			FirstDraw.now_known_texts(_names.keys())
			_names = {}
			_texts = {}
			_shaders.clear()
		else:
			_begin()
			return
	if not _lists.is_empty():
		_now = _lists.pop_back()
		_read_in = []
		_task = BgTasks.add(_fetch.bind(_now), "looks read")
	elif now - _asked > LOOK_AGAIN:
		_asked = now
		FirstDraw._looks()   # (off the disk)
		_task = BgTasks.add(_find.bind(load("res://scripts/graphics.gd").quality, FirstDraw._set_up(null)), "lists of looks")


# The engine makes ready for the smoothing of edges it was told of (graphics.gd tell_engine; a game run from its project isn't told). For any other, whatever was made
# here would be made for nothing, and the next start would take it for done.
static func _as_begun() -> bool:
	return int(ProjectSettings.get_setting_with_override("rendering/anti_aliasing/quality/msaa_3d")) == (Engine.get_main_loop() as SceneTree).root.msaa_3d


# The game is closing and every task is done (main._free_unplaced): these are in no scene.
static func let_go() -> void:
	_lock.lock()
	for o: Array in _out:
		if is_instance_valid(o[0]):
			o[0].free()
	_out.clear()
	_todo.clear()
	_lock.unlock()


static func _look_for_room(free_mb: int) -> void:
	var was := short
	short = free_mb > 0 and free_mb < (ROOM_MB * 3 / 2 if was else ROOM_MB)
	if short and not was and not _todo.is_empty():
		print("boot: %d MB of memory left: getting the graphics card ready waits" % free_mb)


static func _start_over() -> void:
	_lock.lock()
	_todo.clear()
	for o: Array in _out:
		o[1] = 0   # (not known by any number)
	_lock.unlock()
	all = done + _out.size()
	_to_come = 0
	_set = ""
	_now = ""
	_read_in = []
	_lists.clear()
	_listed.clear()
	_through.clear()
	_asked = -100000


# The lists there are: this map's first, then the player's own, those last changed first, and the game's.
static func _find(quality: int, as_set := "") -> void:
	var PieceCopies = load("res://scripts/piece_copies.gd")
	var maps: Array = PieceCopies.maps()
	if PieceCopies.map in maps:
		maps.erase(PieceCopies.map)
		maps.push_front(PieceCopies.map)
	_open_pack()
	var out := []
	for m: String in maps + [EVERY]:
		var its := "%s %d" % [m, quality]
		if not _packed.has(its):
			its = PieceCopies.looks_file(m, quality)
			if not FileAccess.file_exists(its):
				continue
		if not _listed.has(its):
			_listed[its] = true
			out.push_front(its)
	if out.is_empty():
		_pack = []   # (all of it was gone through)
	var every := {}
	for its: String in out:
		if _packed.has(its):
			for i: int in _pack[0][its]:
				every[i] = true
	var new := 0
	for i: int in every:
		new += 0 if FirstDraw.has_drawn(_pack[1][i][0], as_set) else 1
	_to_come = done + new
	_lists = out


# `again`: what is in it is wanted, not only which maps are.
static func _open_pack(again := false) -> void:
	_pack_lock.lock()   # (asked for on the main thread, and by a task)
	if _pack.is_empty() and (again or _packed.is_empty()):
		var in_it := [{}, [], {}]
		if FileAccess.file_exists(pack):
			var got = Ahead.read_file(pack)
			if got is Array and got[0] is Dictionary and got[1] is Array and got[2] is Dictionary:
				in_it = got.slice(0, 3)
		for k in in_it[0]:
			_packed[k] = true
		_pack = in_it
	_pack_lock.unlock()


# Does the list of that map's looks come with the game?
static func comes_along(map: String, quality: int) -> bool:
	_open_pack()
	return _packed.has("%s %d" % [map, quality])


static func _fetch(its: String) -> void:
	if not _packed.has(its):
		var got = read(its)
		_read_in = got if got != null else []
		return
	_open_pack(true)
	var looks := {}
	for i: int in _pack[0].get(its, []):
		looks[_pack[1][i][0]] = _pack[1][i][1]
	_read_in = [its, looks, _pack[2]]


# What of it this PC hasn't drawn yet. The longest shaders first: the driver may be at one for ten seconds, and has the others made beside it.
static func _begin() -> void:
	var looks: Dictionary = _read_in[1]
	_texts = _read_in[2]
	_read_in = []
	var root := (Engine.get_main_loop() as SceneTree).root
	_set = FirstDraw._set_up(null)
	var had := FirstDraw._looks()
	var new := []
	_names = {}
	for k: String in looks:
		var n := FirstDraw._number_of(k, root)
		var needs := _needs(looks[k])
		for t: String in needs:
			_names[t] = true
		if not had.has(n):
			var size := 0
			for t: String in needs:
				size = maxi(size, (_texts.get(t, "") as String).length())
			new.append([n, k, looks[k], size])
	if new.is_empty():
		return
	new.sort_custom(func(a, b): return a[3] < b[3] or a[3] == b[3] and a[1] < b[1])
	all += new.size()
	_todo = new
	_began = Time.get_ticks_msec()
	_waited = 0
	_took = 0
	print("boot: getting the graphics card ready: %d of the %d looks of %s are new here" % [new.size(), looks.size(), _now.get_file()])


# On a worker.
static func _make() -> void:
	var till_then := Time.get_ticks_msec() + SLICE_MS
	while Time.get_ticks_msec() < till_then and FirstDraw.take_room():
		_lock.lock()
		var e = _todo.pop_back() if _go and not BgTasks.stopping and not _todo.is_empty() else null
		_lock.unlock()
		if e == null:
			return
		var frame := Engine.get_process_frames()
		var picture := FirstDraw.pictures()
		var began := Time.get_ticks_msec()
		var there := true
		for t in _needs(e[2]):
			if not _texts.has(t):
				there = false
			elif not _shaders.has(t):
				if _shaders.size() > 8:   # (the same texts come one after another; whoever has one still, keeps it)
					_shaders.clear()
				var sh := Shader.new()
				sh.code = _texts[t]
				sh.get_rid()   # (the engine reads it now)
				_shaders[t] = sh
		var n: GeometryInstance3D = null
		if there and _needs(e[2]).all(func(t): return _shaders.has(t)):
			n = stand_in(e[2], _shaders)
		_lock.lock()
		_out.append([n, e[0], picture, -1])
		_lock.unlock()
		n = null
		_took += (Time.get_ticks_msec() - began) * 1000
		# (the engine holds the graphics card while it reads one: shader_ahead.gd)
		var till := Time.get_ticks_msec() + maxi(Time.get_ticks_msec() - began, 8)
		while Engine.get_process_frames() < frame + 2 and Time.get_ticks_msec() < till:
			OS.delay_msec(1)


# On the main thread: those that are ready go.
static func _put_away() -> void:
	if _out.is_empty():
		return
	_lock.lock()
	var out := _out.duplicate()
	_lock.unlock()
	var picture := FirstDraw.pictures()
	var gone := []
	for o: Array in out:
		if gone.size() >= AT_ONCE:
			break
		if o[3] < 0:
			if picture > int(o[2]) + 3:   # (asked for as the next picture was drawn)
				o[3] = FirstDraw._mark
		elif FirstDraw._done_till(o[3]):
			if o[0] != null:
				if o[1] != 0:
					FirstDraw._note(o[1])
				o[0].free()
			gone.append(o)
			done += 1
	if gone.is_empty():
		return
	_lock.lock()
	for o in gone:
		_out.erase(o)
	_lock.unlock()


# While it is at it the engine saves its pipelines less often, and once more as it is through.
static func _saving(at_it: bool) -> void:
	const SETTING := "rendering/rendering_device/pipeline_cache/save_chunk_size_mb"
	if BgTasks.stopping:   # (cache_guard.gd `closing` has set it)
		return
	if at_it and _saves == 0.0:
		_saves = float(ProjectSettings.get_setting(SETTING, 32.0))
		ProjectSettings.set_setting(SETTING, SAVE_MB)
	elif not at_it and _saves > 0.0:
		ProjectSettings.set_setting(SETTING, _saves)
		_saves = 0.0
		load("res://scripts/cache_guard.gd").save_soon()
