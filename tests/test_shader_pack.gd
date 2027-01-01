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
	_second()
	_pack()
	_lighter()
	_ours()
	_engines_own()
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


# A stage's code as Godot keeps it (smol-v), cut down to what matters here: the head, a capability, the GLSL functions, the memory model, the entry
# point of a `kind` of stage (it uses two things), and whatever comes after.
static func _stage(kind: int, name := "edc2a5f30600") -> PackedByteArray:
	return _u32([0x534D4F4C, 0x1010400, 0x8000B, 651, 0, 1000]) + ("910201" + "d11002474c534c2e7374642e34353000000000" + "a0040001"
			+ "ef0e%02x04" % kind + name + "af01d901" + "10001e11").hex_decode()


func _second() -> void:
	var a := _stage(4)
	var b := ShaderPack.second(a)
	var entry := "ef0e0404edc2a5f30600af01d901"
	check(b.size() == a.size() + 14 and b.hex_encode().ends_with(entry + entry.replace("f30600", "f30632") + "10001e11"),
			"a stage gets its entry point a second time, as main2, right behind the first")
	check(b.decode_u32(20) == 1000 + 7 * 4 and b.slice(0, 20) == a.slice(0, 20), "its head says how much longer it is")
	check(ShaderPack.second(b).is_empty(), "and never a third")
	check(ShaderPack.second(_stage(4, "edc2a5f30632")).is_empty(), "one that isn't called main is left alone")
	var cut := range(a.size() - 5).filter(func(n): return not ShaderPack.second(a.slice(0, n)).is_empty())
	check(cut.is_empty() and ShaderPack.second("something else altogether, and long enough".to_ascii_buffer()).is_empty(), "and so is what isn't a whole stage")
	# the tiny one the driver is asked with (SPIR-V as it is: its head, a capability, the memory model, the entry point, how big a group is)
	var head := _u32([0x07230203, 0x10000, 0, 9, 0, 0x20011, 1, 0x3000E, 0, 1])
	var main := _u32([0x5000F, 5, 4])
	var rest := _u32([0x60010, 4, 17, 1, 1, 1])
	var name := _u32([0x6E69616D, 0])   # ("main")
	check(ShaderPack._second_plain(head + main + name + rest) == head + main + name + main + _u32([0x6E69616D, 0x32]) + rest and ShaderPack._second_plain(head + rest).is_empty(),
			"the tiny shader the driver is asked with gets it too")
	check(not ShaderPack.takes_two(), "without a graphics card nobody is asked")


# A file with a vertex and a fragment stage that can get a second entry point.
static func _real() -> PackedByteArray:
	var one := _made(["*"])   # (its two stages, 16 bytes of head and 4 of code each, become those)
	var con := one.slice(16, one.size() - 2 * 20)
	for kind in [0, 4]:
		con += _u32([kind, _stage(kind).size(), 0x10000, _stage(kind).size()]) + _stage(kind)
	return one.slice(0, 12) + _u32([con.size()]) + con


# What a start does with the files that are there already.
func _lighter() -> void:
	ShaderPack.to = DIR + "old/"
	ShaderPack.list = DIR + "list.txt"
	var dir := ShaderPack.to + "Kind/aa/"
	var one := _real()
	var light := ShaderPack.packed(one, true)
	check(ShaderPack.unpacked(light).size() == one.size() + 2 * 16, "a whole file gets it in both its stages")   # (14 bytes, and full words)
	for n in ["one", "three", "two"]:
		ShaderPack.put(dir + n + ".vulkan.cache", "mine".to_ascii_buffer() if n == "three" else one)
	ShaderPack.put(dir + "four.d3d12.cache", one)
	ShaderPack.put(ShaderPack.to + "Kind/bb/old.vulkan.cache", one)   # (Godot's own text around ours was another one then)
	ShaderPack._index = [[0, 0, 0, [["Kind/aa/two.vulkan.cache", 1]]]]
	ShaderPack.read_list()
	check(ShaderPack._todo == ["Kind/aa/two.vulkan.cache", "Kind/aa/one.vulkan.cache", "Kind/aa/three.vulkan.cache"] and ShaderPack._light.is_empty(),
			"nobody has looked at the files on this disk yet; the pack's come first, and what another version left behind stays as it is")
	DirAccess.remove_absolute(ShaderPack.to + "Kind/bb/old.vulkan.cache")
	ShaderPack.put(ShaderPack.to + "Other/bb/its.vulkan.cache", one)
	ShaderPack.read_list()
	check("Other/bb/its.vulkan.cache" in ShaderPack._todo, "(of a kind the pack has none of, nobody can tell: that one gets it)")
	DirAccess.remove_absolute(ShaderPack.to + "Other/bb/its.vulkan.cache")
	ShaderPack.read_list()
	ShaderPack._light_rest()
	check(ShaderPack.lighter == 2 and FileAccess.get_file_as_bytes(dir + "one.vulkan.cache") == light and FileAccess.get_file_as_bytes(dir + "two.vulkan.cache") == light, "they get it")
	check(FileAccess.get_file_as_string(dir + "three.vulkan.cache") == "mine" and FileAccess.get_file_as_bytes(dir + "four.d3d12.cache") == one, "but not what isn't one, or isn't Vulkan's")
	ShaderPack.read_list()
	check(ShaderPack._todo.is_empty() and ShaderPack._light.size() == 3, "the next start has nothing to do")
	check(ShaderPack._light["Kind/aa/one.vulkan.cache"] == light.size(), "and knows how big each of them is")
	ShaderPack.light = true
	ShaderPack._look_over()
	check(ShaderPack.lighter == 2 and ShaderPack._todo.is_empty() and ShaderPack._light.size() == 3, "(as they are: nothing to do once all is calm, either)")
	ShaderPack._at = 8   # (as many as looked for more at the start and found none: each counts on)
	ShaderPack.put(dir + "one.vulkan.cache", one)
	ShaderPack._look_over()
	check(ShaderPack.lighter == 3 and FileAccess.get_file_as_bytes(dir + "one.vulkan.cache") == light, "one that Godot wrote over in some start gets it again, whatever the list said")
	ShaderPack.lighter = 2
	ShaderPack.light = false
	ShaderPack.put(ShaderPack.list, "second entry point 1\nKind/aa/one.vulkan.cache\nKind/aa/two.vulkan.cache".to_ascii_buffer())
	ShaderPack.read_list()
	check(ShaderPack._todo.size() == 3 and ShaderPack._light.is_empty(), "a list of the version before says nothing about that: every file is looked at once more")
	ShaderPack._light_rest()
	check(ShaderPack.lighter == 2 and ShaderPack._light.size() == 3, "(and none is written anew that has it)")
	DirAccess.remove_absolute(dir + "two.vulkan.cache")
	ShaderPack.read_list()
	ShaderPack.put(dir + "two.vulkan.cache", one)
	ShaderPack.read_list()
	check(ShaderPack._todo == ["Kind/aa/two.vulkan.cache"], "one that had gone, and that Godot wrote again since, is looked at again")
	var reader := FileAccess.open(dir + "two.vulkan.cache", FileAccess.READ)   # (the engine, this moment)
	reader.get_8()
	ShaderPack._light_rest()
	var now := FileAccess.get_file_as_bytes(dir + "two.vulkan.cache")
	check(now == (light if ShaderPack.lighter == 3 else one), "one that is being read stays whole")
	reader.close()
	ShaderPack.read_list()
	ShaderPack._light_rest()
	check(ShaderPack.lighter == 3 and FileAccess.get_file_as_bytes(dir + "two.vulkan.cache") == light, "and gets it at the next start at the latest")
	ShaderPack._clear_up()
	check(ShaderPack.on_disk(["Kind"]).size() == 3, "the clean-up before all that leaves what was used lately")
	ShaderPack._drop()
	check(ShaderPack.on_disk(["Kind"]).is_empty() and FileAccess.file_exists(dir + "four.d3d12.cache") and not FileAccess.file_exists(ShaderPack.list),
			"with a card in the same PC whose driver doesn't take it, they go")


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
	var was := ShaderPack._index
	ShaderPack._index = [[0, 0, 0, [["CanvasShaderRD/00/a", 1]]], [0, 0, 0, [["SceneForwardClusteredShaderRD/0123456789abcdef0123/b/c.vulkan.cache", 1]]]]
	check(ShaderPack.how().ends_with(" 0123456789abcdef"), "with another text of Godot's around ours, all the driver kept is of no use")
	ShaderPack._index = was
	ShaderPack._block(0)
	check(ShaderPack.written == 2 and FileAccess.get_file_as_bytes(ShaderPack.to + names[0]) == files[0] and FileAccess.get_file_as_bytes(ShaderPack.to + names[1]) == files[1],
			"a first start writes the shaders out as Godot does")
	check(not FileAccess.file_exists(ShaderPack.to + names[2]), "(a block at a time)")
	ShaderPack._next = 1
	ShaderPack._out = 1
	var others: Array[Thread] = []
	for i in 3:
		others.append(Thread.new())
		others[i].start(ShaderPack._rest)
	ShaderPack.be_out()
	check(FileAccess.get_file_as_bytes(ShaderPack.to + names[2]) == files[2] and ShaderPack._out == 2, "and the rest after it: whoever needs one of them comes back once all are there")
	for t in others:
		t.wait_to_finish()
	check(ShaderPack.written == 3 and ShaderPack._out == 2, "each block once, however many are at it")
	_many()
	ShaderPack.file = DIR + "p.pack"
	ShaderPack.to = DIR + "cache/"
	ShaderPack._index = was
	ShaderPack._next = 2
	ShaderPack._out = 2
	# (the engine was making one of them itself when it came along, and wrote its own over it)
	var was_light := ShaderPack.light
	ShaderPack.light = true
	ShaderPack.list = DIR + "list2.txt"
	ShaderPack._light = {names[0]: files[0].size(), names[1]: files[1].size(), names[2]: files[2].size()}
	DirAccess.remove_absolute(ShaderPack.to + names[2])
	ShaderPack._todo = []
	ShaderPack._at = 3
	ShaderPack.lighter = 0
	ShaderPack.put(ShaderPack.to + names[1], _made(["another one altogether"]))
	ShaderPack._look_over()
	check(ShaderPack._todo == [names[1]] and ShaderPack._at > 0 and ShaderPack._light.get(names[1], 0) == FileAccess.get_size(ShaderPack.to + names[1]), "one that the engine wrote over meanwhile is looked at again once all is calm")
	check(not ShaderPack._light.has(names[2]) and ShaderPack._light.size() == 2, "and one that has gone is forgotten")
	ShaderPack.put(ShaderPack.to + names[2], files[2])
	ShaderPack.light = was_light
	DirAccess.remove_absolute(ShaderPack.list)
	ShaderPack.put(ShaderPack.to + names[1], files[1])
	ShaderPack.written = 0
	ShaderPack.had = 0
	DirAccess.remove_absolute(ShaderPack.to + names[1])
	FileAccess.open(ShaderPack.to + names[0], FileAccess.WRITE).store_string("mine")
	ShaderPack._block(0)
	check(ShaderPack.written == 1 and ShaderPack.had == 1 and FileAccess.get_file_as_bytes(ShaderPack.to + names[1]) == files[1], "a later start writes only what is missing")
	check(FileAccess.get_file_as_string(ShaderPack.to + names[0]) == "mine", "and never over what is there")
	check(Array(DirAccess.get_files_at(ShaderPack.to + "Kind/aa")).size() == 2, "nothing half written stays behind")
	check(ShaderPack.read_index(ShaderPack.to + names[0]).is_empty() and ShaderPack.read_index(DIR + "none").is_empty(), "a pack that isn't one, or isn't there, is none")


# A pack of many blocks, four at it at once, each file with its second entry point, and the list written after every block. And a second game that is at
# the same files in the same folder.
func _many() -> void:
	var one := _real()
	var blocks := []
	var all := PackedByteArray()
	for i in 24:
		var u := ShaderPack.unpacked(one)
		var z := (u + u).compress(ShaderPack.ZSTD)
		blocks.append([all.size(), z.size(), 2 * u.size(), [["Kind/m%d/a.vulkan.cache" % i, u.size()], ["Kind/m%d/b.vulkan.cache" % i, u.size()]]])
		all += z
	var f := FileAccess.open(DIR + "many.pack", FileAccess.WRITE)
	f.store_buffer(ShaderPack.MAGIC.to_ascii_buffer())
	f.store_var(blocks)
	f.store_buffer(all)
	f.close()
	var was := [ShaderPack.light, ShaderPack.list, ShaderPack._light, ShaderPack.written, ShaderPack.had]
	ShaderPack.file = DIR + "many.pack"
	ShaderPack.to = DIR + "many/"
	ShaderPack.list = DIR + "many.txt"
	ShaderPack._index = ShaderPack.read_index(ShaderPack.file)
	ShaderPack.light = true
	ShaderPack._light = {}
	ShaderPack.written = 0
	ShaderPack._next = 0
	ShaderPack._out = 0
	var them: Array[Thread] = []
	for i in 4:
		them.append(Thread.new())
		them[i].start(ShaderPack._rest)
	ShaderPack.be_out()
	for t in them:
		t.wait_to_finish()
	ShaderPack.read_list()
	var light := ShaderPack.packed(one, true)
	check(ShaderPack.written == 48 and ShaderPack._out == 24 and ShaderPack._light.size() == 48 and ShaderPack._todo.is_empty()
			and range(24).all(func(i): return FileAccess.get_file_as_bytes(DIR + "many/Kind/m%d/b.vulkan.cache" % i) == light), "24 blocks by four at once: every file there, light, and on the list")
	var mine := ShaderPack.to + "Kind/m0/a.vulkan.cache"
	FileAccess.open(mine + ".new1", FileAccess.WRITE).store_string("the other game's, half written")
	check(ShaderPack.put(mine, one) and FileAccess.get_file_as_bytes(mine) == one and FileAccess.file_exists(mine + ".new1"), "another game in the same folder that is at the same file: each has its own new one")
	var no := DIR + "many/Kind/m1"   # (a folder: nothing can be put there)
	check(not ShaderPack.put(no, one) and not FileAccess.file_exists(no + ".new%d" % OS.get_process_id()), "what can't be put in its place leaves nothing behind")
	# (a block that is never counted: whoever waits for it gives up, once)
	ShaderPack._next = 24
	ShaderPack._out = 23
	ShaderPack.most = 50
	ShaderPack.be_out()
	var t0 := Time.get_ticks_msec()
	for i in 20:
		ShaderPack.be_out()
	check(ShaderPack._gave_up and Time.get_ticks_msec() - t0 < 40, "a block that never comes is waited for once, not by everybody anew")
	ShaderPack._gave_up = false
	ShaderPack.most = ShaderPack.MOST_MS
	check(ShaderPack.files_of(DIR + "none", blocks[0]).is_empty(), "(a pack that has gone meanwhile gives nothing)")
	ShaderPack.light = was[0]
	ShaderPack.list = was[1]
	ShaderPack._light = was[2]
	ShaderPack.written = was[3]
	ShaderPack.had = was[4]


# The one made for this copy of the game, if there is one, and that every build takes it along.
func _ours() -> void:
	for l in FileAccess.get_file_as_string("res://export_presets.cfg").split("\n"):
		if l.begins_with("include_filter="):
			check("assets/shaders/*.pack" in l, "a build takes the pack along")
	var flow := FileAccess.get_file_as_string("res://.github/workflows/release-builds.yml")
	check("res://tools/make_shader_pack.gd" in flow and "-- " + ShaderPack.CHECK in flow, "the release workflow makes it and asks the finished game")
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


# The engine's own shaders get into a finished game by an export plugin. Without it all goes well, only a new player waits longer: nobody would notice.
func _engines_own() -> void:
	const PLUGIN := "res://addons/engine_shaders/plugin.cfg"
	check(PLUGIN in ProjectSettings.get_setting("editor_plugins/enabled", PackedStringArray()) and FileAccess.file_exists(PLUGIN), "the plugin that brings the engine's own shaders is there, and on")
	var text := FileAccess.get_file_as_string(PLUGIN.get_base_dir() + "/plugin.gd")
	check(text.contains('const FROM := "%s"' % ShaderPack.ENGINE) and text.contains('const TO := "res://.godot/shader_cache/"'), "...takes them where the tool leaves them, and puts them where the engine looks")
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	check(presets.count("addons/*, ") == presets.count("exclude_filter="), "...and isn't in the game itself")
