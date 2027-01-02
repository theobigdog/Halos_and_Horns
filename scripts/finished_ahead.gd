# The files of finished_pieces.gd read ahead of time, and what is in them made ready, on threads of their own (Dec 30).
#
# A finished piece needs none of the building scripts, so it does not have to wait for the one worker they share (off_main.gd). While that
# one builds the title's set, or while the game's scripts are still being read at a start, three threads here read the files of the map to come,
# unpack them, and make the meshes, pictures, solids and materials. What is left for the worker is to put the nodes together: 0.3 s for a map
# whose pieces took 40 to build. The shaders go through a lane of their own (shader_ahead.gd `dress`): the engine reads them one at a time whoever asks.
#
#   start()       boot.gd: the files the last start's map took (`note`)
#   want(files)   a map somebody has picked
#   take(file)    finished_pieces.gd: what is in it, read here if no thread has got to it. Nothing hangs on any of this.
#
# A piece's file has its nodes and the small things. A mesh, a picture, anything big has a file of its own named after what is in it (`.bulk`), once for
# all the pieces that have it: the maps that come with the game are a third of the size so. Both are looked for in what came with the game (`pack`: one file
# with everything in it, tools/make_piece_pack.gd), then in the player's folder (`dir`).
#
# Not here: a script (two threads that read scripts can wait for each other for good), and whatever has its home in one (finished_pieces.gd `_at_home`).
# (Only small scripts may be preloaded here: this one runs before the game's own are read.)
extends RefCounted

const BgTasks = preload("res://scripts/bg_tasks.gd")
const ShaderAhead = preload("res://scripts/shader_ahead.gd")
const Ids = preload("res://scripts/finished_ids.gd")
const NOTE := "finished.ahead"
const PACK := "res://assets/pieces/pieces.pack"
const BIG := 4096              # bytes: more than this has a file of its own
const LANES := 3               # threads at the most

# A resource: [what it is, whether each copy has its own, its name (a hash of all that is in it), the numbers of those it is made with, what is in it,
#              and if that has a file of its own: null in its place, and the file's name here,
#              and a mesh some thread has made of it, but for the materials that aren't there yet: [it, which material on which surface]]
enum {FILE, SHADER, PAINT, PLAIN, MESH, MULTI, IMAGE, IMAGE3D, HOME, PICTURE}   # (PICTURE: made of an image that is a file of the game)

static var dir := "user://map_cache/"   # (map_cache.gd `dir`)
static var broken := 0         # parts that weren't there, or were damaged
static var tried_again := 0    # (store_file)
static var live := {}          # a resource's name -> it, for every piece that has it
static var _making := {}       # names somebody is making just now
static var neon := []          # neon tubes' materials (weak) that came off the disk: soft_flashes.gd calms them...
static var neon_made := 0      # ...and how many ever did
static var _names := Mutex.new()   # for these four

static var _todo := []         # files to read, the next one last
static var _state := {}        # file -> 0: still to read, 1: a thread is at it, else what is in it (false: nothing that can be used)
static var _at := 0            # threads at it
static var _lock := Mutex.new()    # for these three

# What came with the game: a file that begins with where its list starts, then every piece and part as it would be in a file of its own, then the list. (Single
# files, some ten thousand, would take the engine longer to list at every start than all this takes to read.)
static var pack := PACK
static var _names_in := PackedInt64Array()    # the first 15 digits of each name, sorted...
static var _starts := PackedInt64Array()      # ...where it is, and how long: 0 for a mark, a name that only has to be there (piece_copies.gd `packed_mark`)
static var _sizes := PackedInt32Array()
static var _listed := false
static var _handles := {}                     # a thread that reads many -> the file, open. (Never for longer: an open game file can't be updated)
static var _pack_lock := Mutex.new()          # for all of these


# As the game starts, never without a window.
static func start() -> void:
	if not may():
		return
	BgTasks.add(Ids.read, "the pieces' ids")
	var data = read_file(dir + NOTE)
	if data is Array and data[0] is PackedStringArray:
		want(Array(data[0]))


# (The engine's stand-in renderer of a run without a window loses meshes made on two threads at once.)
static func may() -> bool:
	return DisplayServer.get_name() != "headless" and OS.get_processor_count() >= 4


static func want(files: Array) -> void:
	if not may():
		return
	_lock.lock()
	for i in range(files.size() - 1, -1, -1):
		if not _state.has(files[i]):
			_state[files[i]] = 0
			_todo.append(files[i])
	var more := clampi(mini(LANES, OS.get_processor_count() >> 2) - _at, 0, _todo.size())
	_at += more
	_lock.unlock()
	for i in more:
		BgTasks.thread(_lane)


# FROM HERE TO THE END, AND IN shader_pack.gd: NO OPERATOR WHOSE TWO SIDES DON'T BOTH HAVE A BUILT-IN TYPE (int, String, Array...), no `match` against a name,
# no `/` or `%` between whole numbers. Several threads run these lines for the first time at the same moment, and there the engine (4.7.2, gdscript_vm.cpp,
# OPCODE_OPERATOR) notes what kinds of things a line compares before it notes which function does it: a second thread in between calls address 0, and the
# game is gone, before the menu. One start in a hundred (Jan 1; tests/test_race_start.gd looks for such lines). So `if x:` and `if x is Array:` instead of
# `x != null`, `var what: int = r[0]` and then `if what == FILE`, `>> 2` and `& 3`. `and`, `or`, `is`, `has()` and ready made functions are no operators here.
static func _lane() -> void:
	_hold_pack(true)
	while true:
		_lock.lock()
		if BgTasks.stopping or _todo.is_empty():
			_at -= 1
			_lock.unlock()
			_hold_pack(false)
			return
		var p: String = _todo.pop_back()
		var s: Variant = _state.get(p)
		var mine: bool = s is int and int(s) == 0   # (not dropped, not read by whoever needed it)
		if mine:
			_state[p] = 1
		_lock.unlock()
		if not mine:
			continue
		var data = piece_file(p)
		if data is Array:
			var nodes: Array = data[0]
			if not nodes.is_empty():
				_make_ready(data)
		_lock.lock()
		if _state.has(p):
			_state[p] = data if data is Array else false
		_lock.unlock()


# What is in it, or null: it isn't there, or it is damaged. Whoever takes it has it alone.
static func take(p: String) -> Variant:
	while true:
		_lock.lock()
		var s = _state.get(p, 0)
		if not (s is int and int(s) == 1):
			_state.erase(p)
		_lock.unlock()
		if s is Array:
			return s
		if s is int and int(s) == 0:
			return piece_file(p)
		if s is bool:
			return null
		pause()
	return null


# Nobody will ask for the rest.
static func drop() -> void:
	_lock.lock()
	_todo.clear()
	_state.clear()
	_lock.unlock()


# How much of it is there, 0..1 (the loading screen's bar).
static func done(files: Array) -> float:
	_lock.lock()
	var left := 0
	for p in files:
		var s = _state.get(p)
		left += 1 if s is int else 0
	_lock.unlock()
	return 1.0 - float(left) / maxi(files.size(), 1)


# The files the next start begins with.
static func note(files: Array) -> void:
	var names := PackedStringArray(files)
	var was = read_file(dir + NOTE)
	if not (was is Array and was[0] is PackedStringArray and PackedStringArray(was[0]) == names):
		store_file(dir + NOTE, [names, [], {}, 1])


# (A moment for whoever this one waits for. The main thread may be the very one that has to answer them.)
static func pause() -> void:
	if OS.get_thread_caller_id() == OS.get_main_thread_id():
		RenderingServer.force_sync()
	OS.delay_usec(100)


# What nobody has any more but this list goes. (A mesh holds its materials, those their shaders: a few times round.)
static func let_go() -> void:
	for i in 4:
		var gone := []
		_names.lock()
		for n in live.keys():
			var o: RefCounted = live[n]
			live.erase(n)   # (taken out first: looked at in there it counts twice, and nothing ever went. Dec 31)
			if o.get_reference_count() > 1:
				live[n] = o
			else:
				gone.append(o)
		_names.unlock()
		if gone.is_empty():
			return


# ---------------- the files ----------------

# A piece's file, all its parts there; null: it isn't, or something of it is missing or damaged.
static func piece_file(name: String) -> Variant:
	var data = _packed(name)
	if not (data is Array):
		data = read_file(dir + name)
	if not (data is Array):
		return null
	for r: Array in data[1]:
		if r.size() > 5 and not is_there(r[5]):
			return null
	return data


# (Right from the first moment on: whoever asks first reads the pack's list, anybody else waits for that. It takes a millisecond or two.)
static func is_there(name: String) -> bool:
	return _place_in_pack(name) >= 0 or FileAccess.file_exists(dir + name)


# `data`: [nodes, resources, facts, format]. What is big in it goes to files of its own.
static func store_piece(name: String, data: Array) -> bool:
	var out := []
	for r: Array in data[1]:
		var body := var_to_bytes(r[4]) if r[4] is Array else PackedByteArray()
		if body.size() <= BIG:
			out.append(r)
			continue
		var part := sum(body).hex_encode() + ".bulk"
		if not is_there(part) and not store_file(dir + part, [r[4], [], {}, 1], true):
			return false
		out.append([r[0], r[1], r[2], r[3], null, part])
	return store_file(dir + name, [data[0], out, data[2], data[3]], true)


static func _part(name: String) -> Variant:
	var data = _packed(name)
	if not (data is Array):
		data = read_file(dir + name)
		if not (data is Array) and FileAccess.file_exists(dir + name):
			DirAccess.remove_absolute(dir + name)   # (damaged: made again)
	if not (data is Array):
		broken += 1
		return null
	return data[0]


# Which one in the pack it is, or -1.
static func _place_in_pack(name: String) -> int:
	if not _listed:
		_list_pack()
	var n := name.left(15).hex_to_int()
	var i := _names_in.bsearch(n)
	return i if i < _names_in.size() and _names_in[i] == n else -1


static func _list_pack() -> void:
	_pack_lock.lock()
	var f := FileAccess.open(pack, FileAccess.READ) if not _listed else null
	if f and f.get_length() > 8:
		f.seek(f.get_64())
		var data = _read(f, f.get_length() - f.get_position())
		if data is Array:
			_names_in = data[0]
			_starts = data[1]
			_sizes = data[2]
	_listed = true
	_pack_lock.unlock()


# (Another pack from here on: the tests.)
static func use_pack(p: String) -> void:
	_pack_lock.lock()
	pack = p
	_names_in = PackedInt64Array()
	_listed = false
	_pack_lock.unlock()


static func _packed(name: String) -> Variant:
	var i := _place_in_pack(name)
	if i < 0 or _sizes[i] == 0:
		return null
	_pack_lock.lock()
	var f: FileAccess = _handles.get(OS.get_thread_caller_id())
	_pack_lock.unlock()
	if not is_instance_valid(f):
		f = FileAccess.open(pack, FileAccess.READ)
	if not is_instance_valid(f):
		return null
	f.seek(_starts[i])
	return _read(f, _sizes[i])


static func _hold_pack(yes: bool) -> void:
	if not _listed:
		_list_pack()
	var f := FileAccess.open(pack, FileAccess.READ) if yes and not _names_in.is_empty() else null
	_pack_lock.lock()
	if f:
		_handles[OS.get_thread_caller_id()] = f
	else:
		_handles.erase(OS.get_thread_caller_id())
	_pack_lock.unlock()


# A file: a list of four, packed, with its checksum.

static func read_file(p: String) -> Variant:
	var f := FileAccess.open(p, FileAccess.READ)
	return _read(f, f.get_length()) if f else null


static func _read(f: FileAccess, length: int) -> Variant:
	if length < 32:
		return null
	var size := f.get_64()
	var packed_size := f.get_64()
	if packed_size != length - 32 or size <= 0 or size > 1 << 30:
		return null
	var packed := f.get_buffer(packed_size)
	if f.get_buffer(16) != sum(packed):
		return null
	var data = bytes_to_var(packed.decompress(size, FileAccess.COMPRESSION_ZSTD))
	if not (data is Array):
		return null
	var four: Array = data
	if four.size() != 4:
		return null
	four.append(size)
	return four


# Whole or not at all. (`once`: its name says what is in it. If another copy of the game has just put it there, that one stays: to put this one in its
# place it would have to go first, and whoever looked at that moment found a part missing.)
static func store_file(p: String, data: Array, once := false) -> bool:
	var dir := p.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir) and DirAccess.make_dir_recursive_absolute(dir) != OK:
		return false
	var body := var_to_bytes(data)
	var packed := body.compress(FileAccess.COMPRESSION_ZSTD)
	var tmp := p + ".part%d" % OS.get_process_id()
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if not is_instance_valid(f):
		return false
	f.store_64(body.size())
	f.store_64(packed.size())
	f.store_buffer(packed)
	f.store_buffer(sum(packed))
	var ok := f.get_error() == OK
	f.close()
	for i in 40 if ok else 0:   # (a virus scanner may just be looking at the new file, which can't be renamed then: one in a thousand; on a full PC it may take its time, so up to three seconds)
		if once and FileAccess.file_exists(p):
			break
		if DirAccess.rename_absolute(tmp, p) == OK:
			return true
		tried_again += 1
		OS.delay_msec(mini(5 * (i + 1), 100))
	DirAccess.remove_absolute(tmp)
	return ok and once and FileAccess.file_exists(p)


static func sum(b: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(b)
	return h.finish()


# ---------------- what is in it ----------------

# Everything in it that all copies share and that needs no script. (And its meshes, each copy's own too, for the first one that asks: the engine makes no
# mesh while it reads a shader, and the worker would stand there.)
static func _make_ready(data: Array) -> void:
	var res: Array = data[1]
	var got := []
	got.resize(res.size())
	for i in res.size():
		var r: Array = res[i]
		var what: int = r[0]
		var own: bool = r[1]
		if what == HOME:   # (its shader is the first it waits for)
			for w: int in r[3]:
				if got[w] is Shader:
					ShaderAhead.dress(null, got[w])
			continue
		if own and what != MESH or (what == FILE and str(r[4]).ends_with(".gd")):
			continue
		var whole := true
		for w: int in r[3]:
			if not (got[w] is Resource):
				whole = false
		if whole and not own:
			got[i] = shared(r, got, live, true)
			if got[i]:   # (else it is damaged, and whoever puts the piece together has to see that)
				res[i] = got[i]   # (what it was made from goes: a big map's is 260 MB)
		elif what == MESH and (own or not _has(r[2])):
			var e = r[4] if r[4] is Array else _part(r[5])
			if not (e is Array):
				continue
			var shadow: int = e[7]   # (which one casts its shadow: -1, itself)
			if shadow < 0 or got[r[3][shadow]]:
				if r.size() < 6:
					r.append("")
				r.append([_mesh(e, got, r[3], own), e[1]])


static func _has(name: String) -> bool:
	_names.lock()
	var yes := live.has(name)
	_names.unlock()
	return yes


# The one of that name: the one there is, or made now. (Two that come at once: the second waits for the first's.)
static func shared(r: Array, got: Array, among: Dictionary, ahead := false) -> Resource:
	var name = r[2]
	while true:
		_names.lock()
		var o = among.get(name)
		var busy := _making.has(name)
		var there: bool = o is Resource
		if not there and not busy:
			_making[name] = true
		_names.unlock()
		if there:
			return o
		if not busy:
			break
		pause()
	var made := make(r, got, ahead)
	_names.lock()
	if made:
		among[name] = made
	_making.erase(name)
	_names.unlock()
	return made


# `ahead`: on one of the threads above, or for a map on its way. A material gets its shader when that is there (shader_ahead.gd); whoever shows it waits for
# ShaderAhead.dressed().
static func make(r: Array, got: Array, ahead := false) -> Resource:
	var with: PackedInt32Array = r[3]
	var e = r[4]
	if r.size() > 6 and r[6] is Array:
		var am: ArrayMesh = r[6][0]
		var paints: PackedInt32Array = r[6][1]
		r[6] = null
		for i in paints.size():
			if paints[i] >= 0 and not is_instance_valid(am.surface_get_material(i)):
				am.surface_set_material(i, got[with[paints[i]]])
		return am
	if typeof(e) == TYPE_NIL and r.size() > 5:
		e = _part(r[5])
		if not (e is Array):
			return null
		if r[1]:
			r[4] = e   # (the next copy needs it as well)
	var what: int = r[0]
	if what == FILE:
		return load(e)
	elif what == SHADER:
		return named(ShaderAhead.of(e[0]), e[1], e[2])
	elif what == PAINT:
		return _paint(e, got, with, ahead)
	elif what == MESH:
		return _mesh(e, got, with, r[1])
	elif what == MULTI:
		var mm := MultiMesh.new()
		mm.transform_format = e[0]
		mm.use_colors = e[1]
		mm.use_custom_data = e[2]
		var mesh: int = e[7]
		if mesh >= 0:
			mm.mesh = got[with[mesh]]
		var count: int = e[3]
		mm.instance_count = count
		mm.visible_instance_count = e[4]
		var box: AABB = e[5]
		if box != AABB():
			mm.custom_aabb = box
		if count > 0:
			mm.buffer = e[6]
		return named(mm, e[8], e[9])
	elif what == IMAGE:
		return named(ImageTexture.create_from_image(Image.create_from_data(e[0], e[1], e[2], e[3], e[4])), e[5], e[6])
	elif what == PICTURE:
		return named(ImageTexture.create_from_image(load(e[1][&"file"])), e[0], e[1])
	elif what == IMAGE3D:
		var layers: Array[Image] = []
		for x: Array in e[5]:
			layers.append(Image.create_from_data(x[0], x[1], x[2], e[0], x[3]))
		var t3 := ImageTexture3D.new()
		t3.create(e[0], e[1], e[2], e[3], e[4], layers)
		return named(t3, e[6], e[7])
	var o: Resource = small(ClassDB.instantiate(e[0]))
	var size := NOISE_SIZE
	var facts: Array = e[1]
	for i in range(0, facts.size(), 2):
		var key := str(facts[i])
		if small_first and o is NoiseTexture2D and key == "width":
			size.x = facts[i + 1]
		elif small_first and o is NoiseTexture2D and key == "height":
			size.y = facts[i + 1]
		else:
			o.set(facts[i], facts[i + 1])
	var others: Array = e[2]
	for i in range(0, others.size(), 2):
		o.set(others[i], got[with[others[i + 1]]])
	grow(o, size)
	return named(o, e[3], e[4])


static func _paint(e: Array, got: Array, with: PackedInt32Array, ahead: bool) -> Resource:
	var m := ShaderMaterial.new()
	var shader: int = e[0]
	if shader >= 0 and not ahead:
		m.shader = got[with[shader]]
	var plain: Array = e[1]
	for i in range(0, plain.size(), 2):
		m.set_shader_parameter(plain[i], plain[i + 1])
		if str(plain[i]) == "ganim":   # (neon_shaders.gd: how the tubes move)
			_names.lock()
			neon.append(weakref(m))
			neon_made += 1
			_names.unlock()
	var others: Array = e[2]
	for i in range(0, others.size(), 2):
		var v = others[i + 1]
		if v is int:
			m.set_shader_parameter(others[i], got[with[v]])
		else:
			var several := []
			for x: int in v:
				several.append(got[with[x]] if x >= 0 else null)
			m.set_shader_parameter(others[i], several)
	var next: int = e[3]
	if next >= 0:
		m.next_pass = got[with[next]]
	var priority: int = e[4]
	if priority != 0:
		m.render_priority = priority
	if shader >= 0 and ahead:
		ShaderAhead.dress(m, got[with[shader]])
	return named(m, e[5], e[6])


# Godot makes the first picture of a NoiseTexture2D on the main thread, whoever asked for it: the fourteen that come with a map's stone and ground held one frame for 0.33 s, right before
# the menu (Dec 31). So it is given a few points first and its real size right after: for that one the engine takes a thread (surfaces.gd _sized does the same).
const NOISE_SIZE := Vector2i(512, 512)   # (the engine's own, if a stored one says nothing)
static var small_first := DisplayServer.get_name() != "headless"

static func small(o: Resource) -> Resource:
	if small_first and o is NoiseTexture2D:
		o.width = 4
		o.height = 4
	return o


static func grow(o: Resource, size: Vector2i) -> void:
	if small_first and o is NoiseTexture2D:
		_grow.call_deferred(o, size)   # (after the small one: that was asked for just above)


static func _grow(o: NoiseTexture2D, size: Vector2i) -> void:
	o.width = size.x
	o.height = size.y


# (`own`: the next copy is made from the same `e`)
static func _mesh(e: Array, got: Array, with: PackedInt32Array, own: bool) -> ArrayMesh:
	var surfaces := []
	var plain := ShaderAhead.FirstDraw.plain   # (a mesh made with its materials waits for their pipelines, on whatever thread it is)
	var paints: Array = []   # (each surface's material, or null)
	for its: int in e[1]:
		paints.append(got[with[its]] if its >= 0 else null)
	var parts: Array = e[0]
	for i in parts.size():
		var s: Dictionary = parts[i]
		if s.has("turned"):   # (out of the pack: its triangles' numbers lie in columns, which packs them half as big. tools/squeeze_pieces.gd)
			var b: PackedByteArray = s["index_data"]
			var high: int = s["turned"]
			var im := Image.create_from_data(int(float(b.size()) / float(high)), high, false, Image.FORMAT_L8, b)
			im.rotate_90(COUNTERCLOCKWISE)
			s["index_data"] = im.get_data()
			s.erase("turned")
		if own:
			s = s.duplicate()
		if paints[i] and not plain:
			s["material"] = paints[i]
		surfaces.append(s)
	var am := ArrayMesh.new()
	if typeof(e[3]) != TYPE_NIL:   # (before the surfaces: they are read by how many there are)
		am.set(&"_blend_shape_names", e[3])
		am.blend_shape_mode = e[4]
	if not surfaces.is_empty():
		am.set(&"_surfaces", surfaces)
	for i in surfaces.size() if plain else 0:
		if paints[i]:
			am.surface_set_material(i, paints[i])
	var box: AABB = e[2]
	if box != AABB():
		am.custom_aabb = box
	var shadow: int = e[7]
	if shadow >= 0:
		am.shadow_mesh = got[with[shadow]]
	return named(am, e[5], e[6])


static func named(o: Resource, name: String, notes: Dictionary) -> Resource:
	if name != "":
		o.resource_name = name
	for k: StringName in notes:
		var v = notes[k]
		o.set_meta(k, v.duplicate(true) if v is Array or v is Dictionary else v)
	return o
