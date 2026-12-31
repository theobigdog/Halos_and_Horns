# The shaders ready made (Ted, Dec 29: "speed up the shaders instead"). A new player's first visit to a map spent most of its wait turning
# shader TEXT into what a graphics card takes (SPIR-V), some two hundred of them, eight kinds each. That part is the same for every card, and
# Godot keeps it in user://shader_cache, one file per shader, named by a hash of the finished text. So the game brings those files along, all in
# one (each by itself they are four times as big): assets/shaders/shaders.pack, made by tools/make_shader_pack.gd from the very sources of the
# release. At a first start (and after an update: whatever is new) they are written to where Godot looks for them.
#   - A shader that isn't in it, or whose text was changed since, is made on the spot, as before: nothing can be wrong, only slower.
#   - What stays: every card's own driver still makes its pipelines out of these. That can't be brought along.
#   - Not in it: the engine's own shaders (asked for before our first line runs), and those that compute (Godot makes them another way for NVIDIA).
extends RefCounted

const BgTasks = preload("res://scripts/bg_tasks.gd")
const FILE := "res://assets/shaders/shaders.pack"
const TO := "user://shader_cache/"
static var file := FILE     # (a test has its own two)
static var to := TO
const MAGIC := "HHSP"
const KINDS := ["SceneForwardClusteredShaderRD", "SkyShaderRD", "CanvasShaderRD"]
const CHECK := "--check-shaders"
const ZSTD := FileAccess.COMPRESSION_ZSTD
const F_ZSTD := 0x1        # how the engine marks a stage's code (rendering_shader_container.h)

static var written := 0    # files written in this run
static var had := 0        # ...and those that were there already
static var spent := 0      # msec of work
static var _index := []    # a block each: [where it is in the file, its size there, its size unpacked, [[file's name, size], ...]]
static var _next := 0
static var _engines := []  # (for `check`: what was there before anything of ours)


# boot.gd, before the game's scripts are read. The first block (the menu and the map behind it) is waited for, the rest come in the background.
static func start(tree: SceneTree) -> void:
	if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_driver_name() != "vulkan" or not FileAccess.file_exists(file):
		return
	_index = read_index(file)
	if _index.is_empty():
		return
	if CHECK in OS.get_cmdline_user_args():
		_engines = on_disk()
	var t := Time.get_ticks_msec()
	var first := BgTasks.add(_block.bind(0), "shaders brought along")
	while not WorkerThreadPool.is_task_completed(first):
		await tree.process_frame
	print("boot: %d shaders brought along, %d of them new here (%d ms)" % [written + had, written, Time.get_ticks_msec() - t])
	_next = 1
	if _index.size() > 1:
		_later(tree)


# (once the menu is up: writing them all is seconds of work for a slow PC, which has its hands full till then)
static func _later(tree: SceneTree) -> void:
	var main: Node = null
	while main == null or not main.booted or main.loading != null:
		await tree.process_frame
		main = tree.get_first_node_in_group("main_game")
		if BgTasks.stopping:
			return
	BgTasks.add(_rest, "shaders brought along")


# main._prepare_graphics: now, for every map is about to ask for its own.
static func all_now(tree: SceneTree) -> void:
	var id := BgTasks.add(_rest, "shaders brought along")
	while not WorkerThreadPool.is_task_completed(id):
		await tree.process_frame


static func _rest() -> void:
	while _next < _index.size() and not BgTasks.stopping:
		_block(_next)
		_next += 1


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
	var f := FileAccess.open(path, FileAccess.READ)
	f.seek(b[0])
	var all := f.get_buffer(b[1]).decompress(b[2], ZSTD)
	var out := []
	var at := 0
	for e in b[3]:
		if all.size() == b[2] and (not want.is_valid() or want.call(e[0])):
			out.append([e[0], all.slice(at, at + e[1])])
		at += e[1]
	return out


static func _block(n: int) -> void:
	var t := Time.get_ticks_msec()
	var b: Array = _index[n]
	var missing := {}
	for e in b[3]:
		if not FileAccess.file_exists(to + e[0]):
			missing[e[0]] = true
	had += b[3].size() - missing.size()
	if not missing.is_empty():
		for f in files_of(file, b, func(k): return missing.has(k)):
			if BgTasks.stopping:
				break
			if put(to + f[0], packed(f[1])):
				written += 1
	spent += Time.get_ticks_msec() - t


# Whole or not at all: the engine may ask for it this moment.
static func put(path: String, bytes: PackedByteArray) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null or not f.store_buffer(bytes):
		return false
	f.close()
	return DirAccess.rename_absolute(path + ".new", path) == OK


# ---- the files themselves: Godot packs every stage of every kind by itself. Unpacked first, all of them together get four times smaller.

static func unpacked(file: PackedByteArray) -> PackedByteArray:
	return _again(file, func(code: PackedByteArray, size: int) -> Array: return [code.decompress(size, ZSTD), 0], F_ZSTD)


# As Godot would have written it (the same zstd at the same level: the same bytes).
static func packed(file: PackedByteArray) -> PackedByteArray:
	return _again(file, func(code: PackedByteArray, _size: int) -> Array:
		var z := code.compress(ZSTD)
		return [z, F_ZSTD] if z.size() < code.size() else [code, 0], 0)


# shader_rd.cpp's file: "GDSC", version, how many kinds, then each one's size and its container (rendering_shader_container.cpp). `how` gets the
# code of every stage whose zstd mark is `mark`, and its size unpacked, and gives the code back as it shall be, with its mark. Empty: not such a file.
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
			head.encode_u32(4, code.size())
			head.encode_u32(8, (flags & ~F_ZSTD) | r[1])
		out.append_array(head)
		out.append_array(code)
		while out.size() % 4 != 0:
			out.append(0)
	return out if at == c.size() else PackedByteArray()


static func _four(n: int) -> int:
	return (n + 3) / 4 * 4


# ---- is it still the right one? The release workflow asks the finished game (HalosAndHorns.x86_64 -- --check-shaders, in a new user folder; it
# needs a window and Vulkan): the menu and a map, with nothing in 3D drawn. Whatever Godot still had to make then is not in the pack.

static func check(main: Node) -> void:
	var tree := main.get_tree()
	tree.root.disable_3d = true
	tree.node_added.connect(func(n): if n is SubViewport: n.disable_3d = true)
	if not main.booted:
		await main.boot_done
	var there := [false]
	main.change_map("res://maps/last_resort.json", func(): there[0] = true)
	while not there[0] or _next < _index.size():
		await tree.process_frame
	for i in 30:
		await tree.process_frame
	var ours := {}
	for b in _index:
		for e in b[3]:
			ours[e[0]] = true
	var made := on_disk().filter(func(f): return not ours.has(f) and not _engines.has(f))
	print("[shaders] %d came along, %d written here, %d still made here: %s" % [ours.size(), written, made.size(),
			"every shader comes ready made" if made.is_empty() and written > 0 else "STALE or MISSING (run tools/make_shader_pack.gd)"])
	main.close_game()


static func on_disk() -> Array:
	var out := []
	for k in KINDS:
		for g in DirAccess.get_directories_at(to + k):
			for f in DirAccess.get_files_at(to + k + "/" + g):
				if f.ends_with(".vulkan.cache"):
					out.append(k + "/" + g + "/" + f)
	return out
