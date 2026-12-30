# The shaders that come ready made with the game (shader_pack.gd): one of Godot's files taken apart and put together again, and what a first
# start writes out of the pack.
#   godot --headless -s res://tests/test_shader_pack.gd
# (That a finished game finds them, only a run with a graphics card shows: tools/make_shader_pack.gd -- --check.)
extends SceneTree

const ShaderPack = preload("res://scripts/shader_pack.gd")
const DIR := "user://shader_pack_test/"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _init() -> void:
	load("res://scripts/body_pack.gd").wipe(DIR)
	_files()
	_pack()
	_ours()
	load("res://scripts/body_pack.gd").wipe(DIR)
	print("ALL PASSED" if failures == 0 else "%d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)


static func _u32(all: Array) -> PackedByteArray:
	return PackedInt32Array(all).to_byte_array()


# A file as shader_rd.cpp writes it, one kind for every text in `codes`: each with that text as its two stages' code.
static func _made(codes: Array, name := "Scene:0") -> PackedByteArray:
	var out := "GDSC".to_ascii_buffer() + _u32([4, codes.size()])
	for c: String in codes:
		var con := _u32([0x43535247, 2, 0x56, 1, 2])   # (the container: magic, version, format, its version, how many stages)
		con += _u32([7, 0, 1, 2, 0, 0, 0, 0, 0, 0, 2, 16, 1, 2, name.length(), 0])   # (two constants, two sets, two stages, the name's length)
		con += name.to_ascii_buffer()
		while con.size() % 4 != 0:
			con.append(0)
		con += _u32([1]) + _u32([1, 2, 3, 4, 5]) + _u32([0])   # (one uniform in the first set, none in the second)
		con += _u32([1, 0, 3, 1]) + _u32([1, 1, 4, 1]) + _u32([0, 1])
		for stage in 2:
			var code := (c + str(stage)).to_ascii_buffer()
			var z := code.compress(ShaderPack.ZSTD)
			var tight := z.size() < code.size()
			var b := z if tight else code
			con += _u32([stage, b.size(), 0x10000 | (1 if tight else 0), code.size()]) + b
			while con.size() % 4 != 0:
				con.append(0)
		out += _u32([con.size()]) + con
	return out


func _files() -> void:
	var f := _made(["layout(location = 0) in vec4 a; ".repeat(40), "short", "void main() { gl_Position = a; } ".repeat(99)])
	var u := ShaderPack.unpacked(f)
	check(u.size() > f.size(), "a shader's file comes apart (%d bytes, %d unpacked)" % [f.size(), u.size()])
	check(ShaderPack.packed(u) == f, "and together again, byte for byte")
	check(ShaderPack.unpacked(u) == u, "one that is unpacked already stays as it is")
	check(ShaderPack.unpacked(f.slice(0, f.size() - 8)).is_empty(), "one cut short is refused")
	check(ShaderPack.unpacked(PackedByteArray()).is_empty() and ShaderPack.unpacked("something else altogether".to_ascii_buffer()).is_empty(), "and so is anything else")


func _pack() -> void:
	var names := ["Kind/aa/one.vulkan.cache", "Kind/aa/two.vulkan.cache", "Other/bb/three.vulkan.cache"]
	var files := []
	for i in 3:
		files.append(_made(["shader number %d " % i + "x = y * z; ".repeat(50 + i)]))
	var blocks := []
	var all := PackedByteArray()
	for part in [[0, 1], [2]]:
		var raw := PackedByteArray()
		var list := []
		for i in part:
			var u := ShaderPack.unpacked(files[i])
			raw += u
			list.append([names[i], u.size()])
		var z := raw.compress(ShaderPack.ZSTD)
		blocks.append([all.size(), z.size(), raw.size(), list])
		all += z
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(DIR + "p.pack", FileAccess.WRITE)
	f.store_buffer(ShaderPack.MAGIC.to_ascii_buffer())
	f.store_var(blocks)
	f.store_buffer(all)
	f.close()
	ShaderPack.file = DIR + "p.pack"
	ShaderPack.to = DIR + "cache/"
	ShaderPack._index = ShaderPack.read_index(ShaderPack.file)
	check(ShaderPack._index.size() == 2, "the pack's list is read")
	ShaderPack._block(0)
	check(ShaderPack.written == 2 and FileAccess.get_file_as_bytes(ShaderPack.to + names[0]) == files[0] and FileAccess.get_file_as_bytes(ShaderPack.to + names[1]) == files[1],
			"a first start writes the shaders out as Godot does")
	check(not FileAccess.file_exists(ShaderPack.to + names[2]), "(a block at a time)")
	ShaderPack._next = 1
	ShaderPack._rest()
	check(FileAccess.get_file_as_bytes(ShaderPack.to + names[2]) == files[2], "and the rest after it")
	ShaderPack.written = 0
	ShaderPack.had = 0
	DirAccess.remove_absolute(ShaderPack.to + names[1])
	FileAccess.open(ShaderPack.to + names[0], FileAccess.WRITE).store_string("mine")
	ShaderPack._block(0)
	check(ShaderPack.written == 1 and ShaderPack.had == 1 and FileAccess.get_file_as_bytes(ShaderPack.to + names[1]) == files[1], "a later start writes only what is missing")
	check(FileAccess.get_file_as_string(ShaderPack.to + names[0]) == "mine", "and never over what is there")
	check(Array(DirAccess.get_files_at(ShaderPack.to + "Kind/aa")).size() == 2, "nothing half written stays behind")
	check(ShaderPack.read_index(ShaderPack.to + names[0]).is_empty() and ShaderPack.read_index(DIR + "none").is_empty(), "a pack that isn't one, or isn't there, is none")


# The one made for this copy of the game, if there is one, and that every build takes it along.
func _ours() -> void:
	for l in FileAccess.get_file_as_string("res://export_presets.cfg").split("\n"):
		if l.begins_with("include_filter="):
			check("assets/shaders/*.pack" in l, "a build takes the pack along")
	var flow := FileAccess.get_file_as_string("res://.github/workflows/release-builds.yml")
	check("res://tools/make_shader_pack.gd" in flow and "make_shader_pack.gd -- --pack" in flow and "-- " + ShaderPack.CHECK in flow, "the release workflow makes it and asks the finished game")
	check(load("res://scripts/switches.gd").read([ShaderPack.CHECK], true).has(ShaderPack.CHECK.trim_prefix("--")), "which answers")
	var ours := ShaderPack.read_index(ShaderPack.FILE) if FileAccess.file_exists(ShaderPack.FILE) else []
	var n := 0
	for b in ours:
		n += b[3].size()
	if ours.is_empty():
		print("(no pack here: tools/make_shader_pack.ps1)")
	else:
		var first := ShaderPack.files_of(ShaderPack.FILE, ours[0])
		if first.size() != ours[0][3].size() or n < 200:
			check(false, "the pack made here is whole")
