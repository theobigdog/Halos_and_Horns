# The shaders ready made (Ted, Dec 29: "speed up the shaders instead"). A new player's first visit to a map spent most of its wait turning
# shader TEXT into what a graphics card takes (SPIR-V), some two hundred of them, eight kinds each. That part is the same for every card, and
# Godot keeps it in user://shader_cache, one file per shader, named by a hash of the finished text. So the game brings those files along, all in
# one (each by itself they are four times as big): assets/shaders/shaders.pack, made by tools/make_shader_pack.gd from the very sources of the
# release. At a first start (and after an update: whatever is new) they are written to where Godot looks for them.
#   - A shader that isn't in it, or whose text was changed since, is made on the spot, as before: nothing can be wrong, only slower.
#   - What stays: every card's own driver still makes its pipelines out of these. That can't be brought along.
#   - Not in it: the engine's own shaders, asked for before our first line runs. They come along another way (Dec 31): addons/engine_shaders/plugin.gd.
#
# And every file gets a SECOND ENTRY POINT (Dec 30). Godot 4.7 sends each shader it reads from there through an optimizer of its own ("re-spirv"),
# one shader at a time, and keeps a copy: 26 ms and 8 MB each, 9 s and 3 GB for a map that has 355 of them. It gives up at once on one with two entry
# points, which are allowed as long as they have two names. So each stage's own, "main", is there once more as "main2": the same function, none of its
# code changed, and Godot only ever asks for "main". The same map: 2.4 s and half a GB. What the optimizer did, the driver does (as up to Godot 4.5);
# what it keeps of that map on disk is 194 MB then, not 330. All 990 shaders of the game were drawn both ways, on NVIDIA and AMD (there a frame costs 1 % more).
#   - The driver is asked first, at every start: a tiny shader that has two must calculate right, and another draw right (takes_two). Intel's and those
#     of Linux were never tried by us, only asked. (The release workflow asks Mesa's: `check`, below.)
#   - A file that begins in a way not known here stays as it is: nothing can be wrong, only slower.
#   - What Godot wrote itself in a run (a shader not in the pack, all the engine's own) gets it at the next start. LIST names the files that have it, and
#     how big each is: one of another size, Godot wrote over it, and it gets it again (_look_over). Dec 31: 183 of a big map's 384 had lost it that way for
#     good, with the list saying they had it, and every start took 2.4 s longer over them.
#   - To the driver these are new shaders: the first start after this makes every pipeline once more.
#   - Another Godot: measure again. Without that optimizer, or with one that takes two entry points, this can go.
extends RefCounted

const BgTasks = preload("res://scripts/bg_tasks.gd")
const FILE := "res://assets/shaders/shaders.pack"
const TO := "user://shader_cache/"
const ENGINE := "res://assets/shaders/engine/"   # the engine's own, where the tool leaves them for the export (a finished game has them elsewhere)
static var file := FILE     # (a test has its own two)
static var to := TO
const MAGIC := "HHSP"
const KINDS := ["SceneForwardClusteredShaderRD", "SkyShaderRD", "CanvasShaderRD"]
const CHECK := "--check-shaders"
const ZSTD := FileAccess.COMPRESSION_ZSTD
const F_ZSTD := 0x1        # how the engine marks a stage's code (rendering_shader_container.h)

const MAKES := ["NVIDIA", "AMD", "Intel"]   # whose drivers are asked whether they take it; the others get the files as Godot writes them
const LIST := "user://shader_files.txt"   # (not beside them: cache_guard.gd clears up there)
const LIST_IS := "second entry point 2"   # its first line. Another one, and every file is looked at again
const HOW := "second entry point 1"       # what that does to the code the driver gets: another one only if the code is another
const WAIT := 5000         # msec the loading screen waits for the files that are there already, at most; the rest get it once the menu is up
const MANY := 2000         # files (300 MB)
static var list := LIST
static var light := false  # is it wanted here?
static var lighter := 0    # files that were there already and got it in this run
static var _light := {}    # name -> how big it is: has it (or can't have it)
static var _todo := []
static var _at := 0
static var _lock := Mutex.new()

static var written := 0    # files written in this run
static var had := 0        # ...and those that were there already
static var spent := 0      # msec of work
static var _index := []    # a block each: [where it is in the file, its size there, its size unpacked, [[file's name, size], ...]]
static var _next := 0      # the first one nobody has taken yet...
static var _out := 0       # ...and how many are on disk
static var _engines := []  # (for `check`: what was there before anything of ours: the engine made that itself)


# boot.gd, before the game's scripts are read. The first block (the menu and the map behind it) is waited for, the rest come in the background, at once (Dec 31):
# they used to wait for a moment with nothing going on, and whoever went for a map the moment the menu was up had 196 of them made on the spot, all
# lying there packed. It takes 1.7 s on four threads here, and the game's scripts take longer than that to read.
static func start(tree: SceneTree) -> void:
	if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_driver_name() != "vulkan":
		return
	_index = read_index(file) if FileAccess.file_exists(file) else []
	light = RenderingServer.get_video_adapter_vendor() in MAKES and OS.get_environment("HH_ONE_ENTRY").is_empty() and takes_two()
	if light:
		await _lighten(tree)
	else:
		_drop()
	if not _index.is_empty():
		if CHECK in OS.get_cmdline_user_args():
			_engines = on_disk(DirAccess.get_directories_at(to))
		var t := Time.get_ticks_msec()
		_next = 1
		await _done(tree, [BgTasks.add(_block.bind(0), "shaders brought along", true)])   # (first: with few processors the engine has one place for what isn't, and the thread at the game's scripts is in it)
		print("boot: %d shaders brought along, %d of them new here (%d ms)" % [written + had, written, Time.get_ticks_msec() - t])
		for i in clampi(OS.get_processor_count() / 4, 1, 4):
			BgTasks.thread(_rest)   # (not in the engine's pool: that has few places for work of ours)
	if _at < _todo.size() or not _index.is_empty():
		_later(tree)


# Does this PC's driver take shaders with two entry points? A tiny one writes a number, another fills a tiny picture (2 msec, the first time on a
# driver up to 100). Both ways, because what draws goes through more of a driver than what calculates.
static func takes_two() -> bool:
	var rd := RenderingServer.get_rendering_device()
	if rd == null:
		return false
	var yes := _calculates(rd) and _draws(rd)
	if not yes:
		print("boot: this driver takes no second entry point")
	return yes


static func _calculates(rd: RenderingDevice) -> bool:
	var text := RDShaderSource.new()
	text.source_compute = "#version 450\nlayout(local_size_x = 1) in;\nlayout(set = 0, binding = 0, std430) buffer B { uint n; };\nvoid main() { n = 42; }\n"
	var code := rd.shader_compile_spirv_from_source(text, false)
	code.bytecode_compute = _second_plain(code.bytecode_compute)
	var shader := rd.shader_create_from_spirv(code) if not code.bytecode_compute.is_empty() else RID()
	var pipeline := rd.compute_pipeline_create(shader) if shader.is_valid() else RID()
	var n := 0
	if pipeline.is_valid():
		var buffer := rd.storage_buffer_create(4)
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		u.add_id(buffer)
		var bound := rd.uniform_set_create([u], shader, 0)
		var work := rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(work, pipeline)
		rd.compute_list_bind_uniform_set(work, bound, 0)
		rd.compute_list_dispatch(work, 1, 1, 1)
		rd.compute_list_end()
		n = rd.buffer_get_data(buffer).decode_u32(0)
		rd.free_rid(buffer)   # (what it was bound with goes with it)
	if shader.is_valid():
		rd.free_rid(shader)   # (and the pipeline with this)
	return n == 42


static func _draws(rd: RenderingDevice) -> bool:
	var text := RDShaderSource.new()
	text.source_vertex = "#version 450\nlayout(location = 0) out vec2 at;\nvoid main() { at = vec2((gl_VertexIndex << 1) & 2, gl_VertexIndex & 2); gl_Position = vec4(at * 2.0 - 1.0, 0.0, 1.0); }\n"
	text.source_fragment = "#version 450\nlayout(location = 0) in vec2 at;\nlayout(location = 0) out vec4 color;\nvoid main() { color = vec4(0.2, 0.6, at.x < 0.5 ? 0.0 : 1.0, 1.0); }\n"
	var code := rd.shader_compile_spirv_from_source(text, false)
	code.bytecode_vertex = _second_plain(code.bytecode_vertex)
	code.bytecode_fragment = _second_plain(code.bytecode_fragment)
	if code.bytecode_vertex.is_empty() or code.bytecode_fragment.is_empty():
		return false
	var shader := rd.shader_create_from_spirv(code)
	if not shader.is_valid():
		return false
	var format := RDTextureFormat.new()   # (2 x 2 pixels)
	format.width = 2
	format.height = 2
	format.format = RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM
	format.usage_bits = RenderingDevice.TEXTURE_USAGE_COLOR_ATTACHMENT_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	var picture := rd.texture_create(format, RDTextureView.new())
	var frame := rd.framebuffer_create([picture])
	var blend := RDPipelineColorBlendState.new()
	blend.attachments = [RDPipelineColorBlendStateAttachment.new()]
	var pipeline := rd.render_pipeline_create(shader, rd.framebuffer_get_format(frame), -1, RenderingDevice.RENDER_PRIMITIVE_TRIANGLES,
			RDPipelineRasterizationState.new(), RDPipelineMultisampleState.new(), RDPipelineDepthStencilState.new(), blend)
	var got := ""
	if pipeline.is_valid():
		var work := rd.draw_list_begin(frame, RenderingDevice.DRAW_CLEAR_COLOR_0, [Color.BLACK])
		rd.draw_list_bind_render_pipeline(work, pipeline)
		rd.draw_list_draw(work, false, 1, 3)
		rd.draw_list_end()
		got = rd.texture_get_data(picture, 0).hex_encode()
	rd.free_rid(shader)    # (and the pipeline with this)
	rd.free_rid(picture)   # (and what was drawn on)
	return got == "339900ff3399ffff".repeat(2)


# `second` for SPIR-V as it is (words: instructions, each with its length and what it is in the first).
static func _second_plain(c: PackedByteArray) -> PackedByteArray:
	var at := 20
	while at + 20 <= c.size() and c.decode_u16(at) != 15 and c.decode_u16(at + 2) > 0:
		at += c.decode_u16(at + 2) * 4
	if at + 20 > c.size() or c.decode_u16(at) != 15 or c.slice(at + 12, at + 20).hex_encode() != "6d61696e00000000":
		return PackedByteArray()
	var end := at + c.decode_u16(at + 2) * 4
	var more := c.slice(at, end)
	more[16] = 0x32
	return c.slice(0, end) + more + c.slice(end)


# What the code the driver gets depends on, beside the shaders' own text ("" = nothing): with another answer than last time all it kept is of no use.
# That is the second entry point, and Godot's own text around ours (tools/cut_shader.py changes it): the folder of those files is named after it.
static func how() -> String:
	var out := HOW if light else ""
	for b in _index:
		for e in b[3]:
			if e[0].begins_with(KINDS[0] + "/"):
				return out + " " + e[0].get_slice("/", 1).left(16)
	return out


static func _done(tree: SceneTree, jobs: Array) -> void:
	while not jobs.all(func(id): return WorkerThreadPool.is_task_completed(id)):
		await tree.process_frame


# (what the loading screen didn't wait for, once the menu is up: seconds of work for a slow PC, which has its hands full till then)
static func _later(tree: SceneTree) -> void:
	var main: Node = null
	while main == null or not main.booted or main.loading != null:
		await tree.process_frame
		main = tree.get_first_node_in_group("main_game")
		if BgTasks.stopping:
			return
	BgTasks.add(_look_over, "shader files")


# Whatever the engine was just making itself when its file came along, it wrote over that, without the second entry point: another size (0.15 s for 1600
# files). And those the loading screen didn't wait for.
static func _look_over() -> void:
	be_out()
	if not light:
		return
	_lock.lock()
	var them := _light.duplicate()
	_lock.unlock()
	var other := {}   # name -> is it there at all?
	for n: String in them:
		other[n] = false
	for n: String in on_disk(DirAccess.get_directories_at(to)):
		if other.has(n):
			if FileAccess.get_size(to + n) == them[n]:
				other.erase(n)
			else:
				other[n] = true
	_lock.lock()
	_at = mini(_at, _todo.size())   # (whoever finds nothing left counts on)
	for n: String in other:
		_light.erase(n)
		if other[n]:
			_todo.append(n)
	_lock.unlock()
	if not other.is_empty() or _at < _todo.size():
		_light_rest()


# One block after another, whichever nobody has taken yet.
# (From here to `_four`: no operator without a built-in type on both sides, no `match` against a name, no `/` or `%` between whole numbers. Several threads are at these lines
# for the first time at once, and the engine can die of that: finished_ahead.gd `_lane` says how.)
static func _rest() -> void:
	while not BgTasks.stopping:
		_lock.lock()
		var n := _next
		_next += 1
		_lock.unlock()
		if n >= _index.size():
			return
		_block(n)


# (On a worker.) Lends a hand, and comes back once all of the pack is on disk: a shader asked for before its file is there would be made on the spot.
const MOST_MS := 20000     # msec, at most, and once: whoever comes after that doesn't wait any more
static var most := MOST_MS
static var _gave_up := false

static func be_out() -> void:
	if _out >= _index.size() or _gave_up:
		return
	_rest()
	var t := Time.get_ticks_msec()
	while _out < _index.size() and not BgTasks.stopping and not _gave_up:
		OS.delay_msec(2)
		_gave_up = _gave_up or Time.get_ticks_msec() - t > most


static func read_index(path: String) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != MAGIC:
		return []
	var i = f.get_var()
	if not i is Array:
		return []
	for b in i:
		b[0] += f.get_position()   # (counted from the end of the index)
	return i


# One block of the pack, as [[name, bytes], ...], the files whose name `want` takes.
static func files_of(path: String, b: Array, want := Callable()) -> Array:
	var out := []
	var f := FileAccess.open(path, FileAccess.READ)
	if not is_instance_valid(f):
		return out
	f.seek(b[0])
	var size: int = b[2]
	var all := f.get_buffer(b[1]).decompress(size, ZSTD)
	var at := 0
	for e: Array in b[3]:
		var long: int = e[1]
		if all.size() == size and (not want.is_valid() or want.call(e[0])):
			out.append([e[0], all.slice(at, at + long)])
		at += long
	return out


static func _block(n: int) -> void:
	var t := Time.get_ticks_msec()
	var b: Array = _index[n]
	var missing := {}
	var its: Array = b[3]
	for e: Array in its:
		if not FileAccess.file_exists(to + str(e[0])):
			missing[e[0]] = true
	var new := 0
	if not missing.is_empty():
		for f: Array in files_of(file, b, func(k): return missing.has(k)):
			if BgTasks.stopping:
				break
			var p := packed(f[1], light)
			if put(to + str(f[0]), p):
				new += 1
				if light:
					_has_it(f[0], p.size())
		if light:
			save_list()
	_lock.lock()
	had += its.size() - missing.size()
	written += new
	spent += Time.get_ticks_msec() - t
	_out += 1
	var all := _out == _index.size() and written > 0
	_lock.unlock()
	if all:
		print("boot: all %d shaders brought along are on disk, %d of them new here (%d ms after the start)" % [written + had, written, Time.get_ticks_msec()])


# Whole or not at all: the engine may ask for it this moment. Putting it in the place of another takes two steps here, the old one goes first: while
# the engine is reading that, or a virus scanner looks at the new one, it can't be done, so it is tried again for half a second. (Two games in one user
# folder, a host and a guest on one PC, may be at the same file: each has its own new one.)
static func put(path: String, bytes: PackedByteArray) -> bool:
	var new := path + ".new%d" % OS.get_process_id()
	var f := FileAccess.open(new, FileAccess.WRITE)
	if not is_instance_valid(f):
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		f = FileAccess.open(new, FileAccess.WRITE)
	if not is_instance_valid(f):
		return false
	var whole := f.store_buffer(bytes)
	f.close()
	for i in 50 if whole else 0:
		if DirAccess.rename_absolute(new, path) == OK:
			return true
		OS.delay_msec(10)
	DirAccess.remove_absolute(new)
	return false


# ---- the second entry point, for the files that are there already: hundreds the first time, later those Godot wrote in the last run. Worth the wait:
# one takes a thread 7 ms, and read without it, 26 ms of everybody's time.

static func _lighten(tree: SceneTree) -> void:
	var t := Time.get_ticks_msec()
	read_list()
	if _todo.size() > MANY:
		await _done(tree, [BgTasks.add(_clear_up, "shader files", true)])
		read_list()
	if _todo.is_empty():
		return
	var jobs := []
	for i in clampi(mini(BgTasks.pool_size() - 1, _todo.size()), 1, 8):
		jobs.append(BgTasks.add(_light_until.bind(t + WAIT), "shader files", true))
	await _done(tree, jobs)
	print("boot: %d of %d shader files made lighter (%d ms)" % [lighter, _todo.size(), Time.get_ticks_msec() - t])
	BgTasks.add(save_list, "shader files")   # (what is left by now: _rest)


# Not wanted here, but files that have it (another card did the last run): they go. The pack brings its own again, Godot makes the rest.
static func _drop() -> void:
	if not FileAccess.file_exists(list):
		return
	var names := Array(FileAccess.get_file_as_string(list).split("\n").slice(1)).map(func(l): return l.get_slice(" ", 0))
	names = names.filter(func(n): return n != "" and FileAccess.file_exists(to + n))
	for n in names:
		DirAccess.remove_absolute(to + n)
	DirAccess.remove_absolute(list)
	print("boot: %d shader files with a second entry point taken away" % names.size())
	_light = {}
	_todo = []


# So many that cache_guard.gd may want to throw some out. It goes by the time each was last used, and after this they all look new: so it comes first.
static func _clear_up() -> void:
	var guard: GDScript = load("res://scripts/cache_guard.gd")
	var t: Array = guard.TRIMS[0]
	guard._trim_lru(to, int(Time.get_unix_time_from_system()) - t[1] * 86400, t[2] * guard.MB, t[3] * guard.MB)


static func _light_rest() -> void:
	_light_until(1 << 62)   # (all of them)
	save_list()


static func _light_until(end: int) -> void:
	while Time.get_ticks_msec() < end and not BgTasks.stopping:
		_lock.lock()
		var i := _at
		_at += 1
		_lock.unlock()
		if i >= _todo.size():
			return
		var name: String = _todo[i]
		var b := FileAccess.get_file_as_bytes(to + name)
		var p := packed(unpacked(b), true)
		if p.is_empty() or p == b:
			_has_it(name, b.size())
		elif put(to + name, p):
			_has_it(name, p.size(), 1)


static func _has_it(name: String, size: int, new := 0) -> void:
	_lock.lock()
	_light[name] = size
	lighter += new
	_lock.unlock()


# What has it, and what is left to do: first those the pack brought, then the others. A file that has gone is forgotten at once (Godot may write it again).
# What another version left behind stays as it is (Godot's own text around ours was another one then: another folder): this one can't ask for it. (Dec 31:
# the first start after an update that changed that text stood 1.3 s longer for 1370 of those.)
static func read_list() -> void:
	var lines := FileAccess.get_file_as_string(list).split("\n") if FileAccess.file_exists(list) else PackedStringArray([""])
	var known := {}
	if lines[0] == LIST_IS:
		for i in range(1, lines.size()):
			known[lines[i].get_slice(" ", 0)] = lines[i].get_slice(" ", 1).to_int()
	var ours := {}
	var folders := {}   # kind -> its folders in the pack
	for b in _index:
		for e in b[3]:
			ours[e[0]] = true
			folders.get_or_add(e[0].get_slice("/", 0), {})[e[0].get_base_dir()] = true
	_light = {}
	_todo = []
	_at = 0
	var old := []
	for f in on_disk(DirAccess.get_directories_at(to)):
		if known.has(f):
			_light[f] = known[f]
		elif ours.has(f):
			_todo.append(f)
		elif not folders.has(f.get_slice("/", 0)) or folders[f.get_slice("/", 0)].has(f.get_base_dir()):
			old.append(f)
	_todo += old
	if _light.size() < known.size():
		save_list()


static func save_list() -> void:
	_lock.lock()
	put(list, (LIST_IS + "\n" + "\n".join(_light.keys().map(func(n): return "%s %d" % [n, _light[n]]))).to_utf8_buffer())
	_lock.unlock()


# ---- the files themselves: Godot packs every stage of every kind by itself. Unpacked first, all of them together get four times smaller.

static func unpacked(file: PackedByteArray) -> PackedByteArray:
	return _again(file, func(code: PackedByteArray, size: int) -> Array: return [code.decompress(size, ZSTD), 0], F_ZSTD)


# As Godot would have written it (the same zstd at the same level: the same bytes). `twice`: with the second entry point, every stage that can take it.
static func packed(file: PackedByteArray, twice := false) -> PackedByteArray:
	return _again(file, func(code: PackedByteArray, _size: int) -> Array:
		var two := second(code) if twice else PackedByteArray()
		if not two.is_empty():
			code = two
		var z := code.compress(ZSTD)
		return [z, F_ZSTD, code.size()] if z.size() < code.size() else [code, 0, code.size()], 0)


# One stage's code with its entry point there twice. It is SPIR-V made smaller by smol-v (Aras Pranckevicius): 24 bytes of head, the last four the size
# as SPIR-V, then one instruction after another. Each begins with a number that says what it is and how many words follow, and those follow as numbers
# of seven bits a byte, or plain. Before the entry point only these can come: capabilities, names of extensions, the GLSL functions, the memory model.
# Empty: something else did, or it isn't called "main", or there are two already.
static func second(c: PackedByteArray) -> PackedByteArray:
	var none := PackedByteArray()
	if c.size() < 24 or c.decode_u32(0) != 0x534D4F4C:
		return none
	var at := 24
	while at + 8 < c.size():
		var from := at
		at = _over(c, at, 1)
		var v := 0
		for i in range(mini(at, from + 5) - 1, from - 1, -1):
			v = v << 7 | (c[i] & 0x7F)
		var what := (v >> 4 & 0xFFF0) | (v & 0xF)
		var words := (v >> 20) << 4 | (v >> 4 & 0xF)
		match what:
			17, 32: at = _over(c, at, words)   # (a capability, the memory model)
			133: at += words * 4               # (an extension's name)
			129: at = _over(c, at, 1) + (words - 1) * 4   # (the GLSL functions)
			127:
				var name := _over(c, at, 2)   # (after what kind of stage, and which function)
				var end := _over(c, name, words - 2)
				if words < 4 or end >= c.size() or c.slice(name, name + 6).hex_encode() != "edc2a5f30600" or c.slice(from, name) == c.slice(end, end + name - from):
					return none
				var more := c.slice(from, end)
				more[name + 5 - from] = 0x32   # ("main" is one word, with an empty one after it: that one is "2" now)
				var out := c.slice(0, end) + more + c.slice(end)
				out.encode_u32(20, c.decode_u32(20) + (words + 1) * 4)
				return out
			_: return none
	return none


static func _over(c: PackedByteArray, at: int, words: int) -> int:
	for i in words:
		while at < c.size() and c[at] >= 0x80:
			at += 1
		at += 1
	return at


# shader_rd.cpp's file: "GDSC", version, how many kinds, then each one's size and its container (rendering_shader_container.cpp). `how` gets the
# code of every stage whose zstd mark is `mark`, and its size unpacked, and gives the code back as it shall be, with its mark (and its size unpacked, if
# that may be another now). Empty: not such a file.
static func _again(file: PackedByteArray, how: Callable, mark: int) -> PackedByteArray:
	if file.size() < 12 or file.slice(0, 4).get_string_from_ascii() != "GDSC":
		return PackedByteArray()
	var out := file.slice(0, 12)
	var at := 12
	for i in file.decode_u32(8):
		var size := file.decode_u32(at)
		at += 4
		var c := _container(file.slice(at, at + size), how, mark) if size > 0 else PackedByteArray()
		if size > 0 and c.is_empty():
			return PackedByteArray()
		var n := PackedByteArray([0, 0, 0, 0])
		n.encode_u32(0, c.size())
		out.append_array(n)
		out.append_array(c)
		at += size
	return out if at == file.size() else PackedByteArray()


static func _container(c: PackedByteArray, how: Callable, mark: int) -> PackedByteArray:
	if c.size() < 84:
		return PackedByteArray()
	var stages := c.decode_u32(16)
	var constants := c.decode_u32(20 + 12)
	var sets := c.decode_u32(20 + 40)
	var stage_list := c.decode_u32(20 + 52)
	var at := 20 + 64 + _four(c.decode_u32(20 + 56))   # (the headers and the name)
	for s in sets:
		if at + 4 > c.size():
			return PackedByteArray()
		at += 4 + c.decode_u32(at) * 20
	at += constants * 16 + stage_list * 4
	if at > c.size():
		return PackedByteArray()
	var out := c.slice(0, at)
	for s in stages:
		if at + 16 > c.size():
			return PackedByteArray()
		var head := c.slice(at, at + 16)
		var size := head.decode_u32(4)
		var flags := head.decode_u32(8)
		var code := c.slice(at + 16, at + 16 + size)
		at += 16 + _four(size)
		if (flags & F_ZSTD) == mark and head.decode_u32(12) > 0:
			var r: Array = how.call(code, head.decode_u32(12))
			code = r[0]
			var zipped: int = r[1]
			head.encode_u32(4, code.size())
			head.encode_u32(8, (flags & ~F_ZSTD) | zipped)
			if r.size() > 2:
				head.encode_u32(12, r[2])
		out.append_array(head)
		out.append_array(code)
		while out.size() & 3 != 0:
			out.append(0)
	return out if at == c.size() else PackedByteArray()


static func _four(n: int) -> int:
	return (n + 3) & ~3


# ---- is it still the right one? The release workflow asks the finished game (HalosAndHorns.x86_64 -- --check-shaders, in a new user folder; it
# needs a window and Vulkan): the menu and a map, with nothing in 3D drawn. Whatever Godot still had to make then is not in the pack.

static func check(main: Node) -> void:
	var tree := main.get_tree()
	tree.root.disable_3d = true
	tree.node_added.connect(func(n): if n is SubViewport: n.disable_3d = true)
	var plain: GDScript = main.PlainFirst
	plain.on = false   # (it would switch the views on again, and wait for looks that never come...)
	var its := [plain.hidden(), plain.thin()]   # (...but its own two shaders have to be in the pack)
	if not main.booted:
		await main.boot_done
	var there := [false]
	main.change_map("res://maps/last_resort.json", func(): there[0] = true)
	while not there[0] or _out < _index.size():
		await tree.process_frame
	for i in 30:
		await tree.process_frame
	var ours := {}
	for b in _index:
		for e in b[3]:
			ours[e[0]] = true
	var made := on_disk().filter(func(f): return not ours.has(f) and not _engines.has(f))
	# (The loading screen's own few are on disk by then too, and they are ours: it asks for them before the first block is out, so a new player's PC makes those.)
	var theirs := _engines.filter(func(f): return not ours.has(f))
	print("[shaders] the engine's own: %s" % ("none had to be made here" if theirs.is_empty() else "%d STILL MADE HERE (addons/engine_shaders): %s" % [theirs.size(), ", ".join(theirs.slice(0, 5))]))
	its.clear()
	print("[shaders] %d came along, %d written here, %d still made here: %s" % [ours.size(), written, made.size(),
			"every shader comes ready made" if made.is_empty() and written > 0 else "STALE or MISSING (run tools/make_shader_pack.gd)"])
	print("[shaders] a second entry point: %s, by %s" % ["taken" if takes_two() else "NOT TAKEN", RenderingServer.get_video_adapter_name()])
	main.close_game()


static func on_disk(kinds := KINDS) -> Array:
	var out := []
	for k in kinds:
		for g in DirAccess.get_directories_at(to + k):
			for f in DirAccess.get_files_at(to + k + "/" + g):
				if f.ends_with(".vulkan.cache"):
					out.append(k + "/" + g + "/" + f)
	return out
