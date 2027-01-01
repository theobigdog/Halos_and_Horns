# Makes assets/shaders/shaders.pack: the shaders of the menus, every map on every graphics setting, the props, the skins and the effects, ready
# made (shader_pack.gd says what for). Not in git: the release workflow makes it from the release's own source, as it does the characters.
# It plays through all of that with nothing in 3D drawn: Godot turns a shader's text into its file as soon as it is given it. So it needs a
# Vulkan card, or Mesa's one in software, but hardly uses it. The user folder must be a new one: what a run leaves in its shader_cache is what
# goes in, in the order it was asked for.
# It does so in several runs, one after another: this one, without a window, starts them (MAPS maps each, the skins and props by themselves) and
# packs what they left. With a card in software all a game has loaded is in the computer's own memory, and every map leaves some of it there: one
# run for everything, and the packers beside it, took all the release workflow's computer has, and it was shut down.
#   Linux:    XDG_DATA_HOME=<empty folder> xvfb-run -a godot --headless -s res://tools/make_shader_pack.gd
#   Windows:  tools\make_shader_pack.ps1     (hidden, in a user folder of its own)
#   ... -- --maps=last_resort,last_call      (only these: a trial)
# And beside it assets/shaders/looks.pack: what each map draws, by its shaders and the layouts of its meshes (looks_ahead.gd: a new player's graphics card
# gets ready for all of them in the menu), and what one of every kind of piece does (every_piece.gd), for the maps players build themselves.
extends SceneTree

const ShaderPack = preload("res://scripts/shader_pack.gd")
const FxWarmup = preload("res://scripts/fx_warmup.gd")
const BodyPack = preload("res://scripts/body_pack.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const LooksAhead = preload("res://scripts/looks_ahead.gd")
const PlainFirst = preload("res://scripts/plain_first.gd")
const EveryPiece = preload("res://tools/every_piece.gd")
const WORK := "user://shader_pack/"
const BLOCK := 32 * 1024 * 1024   # (unpacked: the game unpacks one at a time)
const LEVEL := 19
const PRESETS := [2, 1, 0, 3]      # Medium first: most new players get that one
const MOST_MS := 600000            # for one map
const MOST_RUN := 1500000          # ...and for one run of several
const MAPS := 9                    # in one run
const FOUND := WORK + "found"      # what the runs before found: `steps`, `first_steps`, `seen`, `engines`, and whether that was all

class Main extends "res://scripts/main.gd":
	func _refresh_mouse() -> void:   # (never asks for it)
		menus.sync()
		player.input_enabled = false


var main: Node
var t0 := 0
var seen := {}
var engines := {}   # the engine's own few, made before our first line runs: ours can't bring them in time, so they go another way (_engines_own)
var steps := []   # [what it was, [files new with it]]
var first_steps := 0   # so many of them are the first block
var only := PackedStringArray()   # --maps=
var _is_all := false
var lists := {}                   # "<map> <quality>" -> the names of its looks
var looks := {}                   # their names -> how to make a stand-in
var texts := {}
var part := -1                    # which of the runs this is (-1: the one that starts them)


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--maps="):
			only = a.trim_prefix("--maps=").split(",", false)
		elif a.begins_with("--run="):
			part = a.trim_prefix("--run=").to_int()
	t0 = Time.get_ticks_msec()
	if part < 0:
		_all.call_deferred()
	else:
		_go.call_deferred()


func _say(w: String) -> void:
	print("[shader_pack] %6.1f s  %s (%.1f GB of memory left)" % [(Time.get_ticks_msec() - t0) / 1000.0, w, OS.get_memory_info().available / 1073741824.0])


# One run after another, each in a window, till one says that was all; then the packing.
func _all() -> void:
	if not ShaderPack.on_disk().is_empty() or FileAccess.file_exists(FOUND):
		_stop("%s has shaders in it already: run it with a new user folder" % OS.get_user_data_dir())
		return
	DirAccess.make_dir_recursive_absolute(WORK)
	var n := 0
	var all := false
	while not all:
		var args := ["--path", ProjectSettings.globalize_path("res://"), "--audio-driver", "Dummy", "--resolution", "64x64",
				"--log-file", ProjectSettings.globalize_path(WORK + "run%d.log" % n)]
		if OS.get_name() == "Windows":
			args.append_array(["--position", "-32000,-32000"])
		args.append_array(["-s", "res://tools/make_shader_pack.gd", "--", "--run=%d" % n])
		if not only.is_empty():
			args.append("--maps=" + ",".join(only))
		_say("run %d" % (n + 1))
		var id := OS.create_process(OS.get_executable_path(), args)
		var t := Time.get_ticks_msec()
		while id > 0 and OS.is_process_running(id):
			if Time.get_ticks_msec() - t > MOST_RUN:
				OS.kill(id)
			await create_timer(0.5).timeout
		if _found() != n + 1:
			_stop("run %d didn't get through" % (n + 1))
			return
		all = _is_all
		n += 1
	_new("as the last run ended")
	await _gather()


# What the runs so far found -> how many runs that was.
func _found() -> int:
	var f := FileAccess.open(FOUND, FileAccess.READ)
	if f == null:
		return 0
	var had: Array = f.get_var()
	steps = had[1]
	first_steps = had[2]
	seen = had[3]
	engines = had[4]
	_is_all = had[5]
	lists = had[6]
	looks = had[7]
	texts = had[8]
	return had[0]


func _go() -> void:
	if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_driver_name() != "vulkan":
		_stop("this needs a window and Vulkan (not --headless)")
		return
	if _found() != part:
		_stop("run %d comes after %d others: start it without --run" % [part + 1, part])
		return
	if part == 0:
		for f in ShaderPack.on_disk():
			engines[f] = true
			seen[f] = true
	else:
		_new("as the last run ended")   # (a game goes on making some till it has quit)
	_say("on " + RenderingServer.get_video_adapter_name())
	root.disable_3d = true
	node_added.connect(func(n): if n is SubViewport: n.disable_3d = true)
	AudioServer.set_bus_mute(0, true)
	PlainFirst.on = false   # (nothing is ever drawn here, so it would wait for looks that never come)
	main = load("res://main.tscn").instantiate()
	main.set_script(Main)
	root.add_child(main)
	if not main.booted:
		await main.boot_done
	var t := Time.get_ticks_msec()
	while main.map_pending() or main.title_screen != null and not main.title_screen.built() and Time.get_ticks_msec() - t < MOST_MS:
		await process_frame
	await _note("the menu")
	if part == 0:   # (a new player's first map is covered in these two: plain_first.gd)
		await _looked_at(_in(PlainFirst.hidden()))
		await _looked_at(_in(PlainFirst.thin()))
		await _note("what stands in for looks that are still coming")
	var maps: Array = main.MapData.BUILT_IN.duplicate()
	if not only.is_empty():
		maps = maps.filter(func(m): return m == main.MapData.BUILT_IN[0] or m.get_file().get_basename() in only)
	if part == 0:
		for p in PRESETS:
			await _map(maps[0], p)
		# (what fx_warmup.gd draws once in the quiet moments of the menus, without its waiting: what every round needs, and in the last run the rest)
		while FxWarmup.busy:
			FxWarmup.FirstDraw.under_screen = true
			await process_frame
		await _note("what every round draws")
		first_steps = steps.size()
	# (one of each piece: on Medium and on Low. High's are Medium's and Potato's are Low's: all of them compared, Dec 31. It takes a few seconds a map)
	var every := EveryPiece.files(main, WORK + "every/", true) if only.is_empty() else []
	maps.append_array(every)
	var from := 1 + part * MAPS
	for p in PRESETS:
		for m in maps.slice(from, from + MAPS):
			if not m in every:
				await _map(m, p)
			elif p == PRESETS[0] or p == PRESETS[1]:
				await _map(m, p, true)
	var maps_done := from + MAPS >= maps.size()
	var last := maps_done and not only.is_empty() or from >= maps.size()
	if last and only.is_empty():
		await _the_rest()
	var f := FileAccess.open(FOUND, FileAccess.WRITE)
	f.store_var([part + 1, steps, first_steps, seen, engines, last, lists, looks, texts])
	f.close()
	main.close_game()


func _the_rest() -> void:
	main.graphics.apply_preset(2)
	while is_instance_valid(FxWarmup._view):
		FxWarmup.FirstDraw.under_screen = true
		await process_frame
	await _note("every other effect")
	for l in BodyPack.looks():
		await _looked_at(main.Characters.build_unready(l[0], l[1], 1.7))
	await _note("the skins")
	for k in PropLib.type_names():
		await _looked_at(PropLib.make_visual(k))
	await _note("the props")


# (a frame in the game: a plain material's own shader is made as the frame is drawn)
func _looked_at(n: Node3D) -> void:
	if n != null:
		main.add_child(n)
		await process_frame
		await process_frame
		n.free()


func _in(m: Material) -> Node3D:
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.material_override = m
	return box


# `every`: one of those with every piece.
func _map(path: String, preset: int, every := false) -> void:
	if main.Graphics.preset_index() != preset:
		main.graphics.apply_preset(preset)
	var there := [false]
	var t := Time.get_ticks_msec()
	# (by way of an empty one: the same map again, on another setting, is a map to make)
	main.map_path = ""
	main.change_map(path, func(): there[0] = true)
	while not there[0] and Time.get_ticks_msec() - t < MOST_MS:
		await process_frame
	if not there[0]:
		_say("GAVE UP on " + path)
	elif every:
		for q in [0] if main.Graphics.quality == 0 else [1, 2]:
			_list("%s %d" % [LooksAhead.EVERY, q], path)
	else:
		_list("%s %d" % [path, main.Graphics.quality], path)
	await _note("%s, %s" % [path.get_file().get_basename(), main.Graphics.PRESET_NAMES[preset]])


# All that stands on the map now, and the props a round may bring, made with it: those lying about anywhere, and the map's own (a round puts them there).
func _list(name: String, path: String) -> void:
	var its := {}
	var mats := {}
	for n in main.get_children():
		if n != main.title_screen:
			LooksAhead.of(n, its, texts, mats)
	var kinds := {}
	for kind in PropLib.scatter_names():
		kinds[str(kind)] = true
	for p: Dictionary in main.MapData.load_file(path)["pieces"]:
		if p["type"] == "prop":
			kinds[p["prop"]] = true
	for kind: String in kinds:
		var n := PropLib.make_visual(kind)
		if n != null:
			LooksAhead.of(n, its, texts, mats)
			n.free()
	var had: Dictionary = lists.get(name, {})
	for k: String in its:
		had[k] = true
		looks[k] = its[k]
	lists[name] = had


# What is new in the cache since the last time, once Godot is through with it.
func _note(what: String) -> void:
	for i in 10:
		await process_frame
	var id := main.BgTasks.add(func(): pass, "shaders written") as int   # (behind everything the engine still has to compile)
	while not WorkerThreadPool.is_task_completed(id):
		await process_frame
	for i in 3:
		await process_frame
	_new(what)


func _new(what: String) -> void:
	var new := ShaderPack.on_disk().filter(func(f): return not seen.has(f))
	for f in new:
		seen[f] = true
	steps.append([what, new])
	_say("%s: %d new, %d in all" % [what, new.size(), seen.size()])


# The files unpacked, one after another, in blocks; and those packed.
func _gather() -> void:
	DirAccess.make_dir_recursive_absolute(WORK)
	var blocks := []
	var raw := PackedByteArray()
	var files := []
	var size := 0
	for i in steps.size():
		for name in steps[i][1]:
			var b := FileAccess.get_file_as_bytes(ShaderPack.TO + name)
			size += b.size()
			var u := ShaderPack.unpacked(b)
			if u.is_empty() or ShaderPack.packed(u) != b:
				_stop("%s doesn't come out the same again: has Godot's file changed?" % name)
				return
			files.append([name, u.size()])
			raw.append_array(u)
			if raw.size() >= BLOCK:
				blocks.append(_block(blocks.size(), raw, files))
				raw = PackedByteArray()
				files = []
		if i == first_steps - 1 and not files.is_empty():   # (the first block: the menu and the map behind it)
			blocks.append(_block(blocks.size(), raw, files))
			raw = PackedByteArray()
			files = []
	if not files.is_empty():
		blocks.append(_block(blocks.size(), raw, files))
	var goes_in := {}
	for b in blocks:
		for f in b[3]:
			goes_in[f[0]] = true
	var left := ShaderPack.on_disk().filter(func(f): return not goes_in.has(f) and not engines.has(f))
	if not left.is_empty() or engines.size() > 30:
		_stop("%d shaders would be left out, %d are taken for the engine's own" % [left.size(), engines.size()])
		return
	var own := _engines_own()
	if own < 40:   # (62 on Dec 31)
		_stop("only %d of the engine's own shaders are there" % own)
		return
	_say("%d of the engine's own shaders put aside for the export" % own)
	await _pack(blocks, size, goes_in.size())


# The engine's own as they are, those that don't draw a scene too: addons/engine_shaders puts them into the game where the engine looks for them as it begins.
func _engines_own() -> int:
	BodyPack.wipe(ShaderPack.ENGINE)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ShaderPack.ENGINE))
	FileAccess.open(ShaderPack.ENGINE + ".gdignore", FileAccess.WRITE).close()
	var them := engines.keys()
	them.append_array(ShaderPack.on_disk(Array(DirAccess.get_directories_at(ShaderPack.TO)).filter(func(k): return not k in ShaderPack.KINDS)))
	var n := 0
	for f: String in them:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path((ShaderPack.ENGINE + f).get_base_dir()))
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(ShaderPack.TO + f), ProjectSettings.globalize_path(ShaderPack.ENGINE + f)) == OK:
			n += 1
	return n


# Each block packed as tight as it goes by another Godot (the level is a project setting), a few at a time.
func _pack(blocks: Array, size: int, count: int) -> void:
	var own := ProjectSettings.globalize_path(WORK)
	var f := FileAccess.open(WORK + "project.godot", FileAccess.WRITE)
	f.store_string("config_version=5\n\n[application]\n\nconfig/name=\"shader packer\"\n\n[compression]\n\nformats/zstd/compression_level=%d\nformats/zstd/long_distance_matching=true\n" % LEVEL)
	f.close()
	f = FileAccess.open(WORK + "squeeze.gd", FileAccess.WRITE)
	f.store_string("extends SceneTree\nfunc _init() -> void:\n\tfor n in OS.get_cmdline_user_args():\n\t\tvar f := FileAccess.open(n + '.z', FileAccess.WRITE)\n\t\tf.store_buffer(FileAccess.get_file_as_bytes(n).compress(FileAccess.COMPRESSION_ZSTD))\n\tquit()\n")
	f.close()
	var at_once := clampi(OS.get_processor_count(), 1, 4)
	_say("packing %d blocks, %d at a time" % [blocks.size(), at_once])
	var at_it := []
	for i in blocks.size():
		while at_it.size() >= at_once:
			await create_timer(0.2).timeout
			at_it = at_it.filter(func(p): return OS.is_process_running(p))
		at_it.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", own, "-s", "res://squeeze.gd", "--", own + "%d.raw" % i]))
	while at_it.any(func(p): return OS.is_process_running(p)):
		await create_timer(0.2).timeout
	var at := 0
	var all := PackedByteArray()
	for i in blocks.size():
		var z := FileAccess.get_file_as_bytes(WORK + "%d.raw.z" % i)
		if z.decompress(blocks[i][2], ShaderPack.ZSTD) != FileAccess.get_file_as_bytes(WORK + "%d.raw" % i):
			_stop("block %d didn't get packed" % i)
			return
		blocks[i][0] = at
		blocks[i][1] = z.size()
		at += z.size()
		all.append_array(z)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ShaderPack.FILE.get_base_dir()))
	f = FileAccess.open(ShaderPack.FILE, FileAccess.WRITE)
	f.store_buffer(ShaderPack.MAGIC.to_ascii_buffer())
	f.store_var(blocks)
	f.store_buffer(all)
	f.close()
	_say("%s: %d shaders, %d blocks, %.1f MB (%.1f MB as Godot keeps them)" % [ShaderPack.FILE, count, blocks.size(), FileAccess.get_size(ShaderPack.FILE) / 1048576.0, size / 1048576.0])
	_marks()
	_write_lists()
	quit()


# "<map> <quality>" -> the numbers of its looks, the looks, the texts of their shaders.
func _write_lists() -> void:
	var names := looks.keys()
	var at := {}
	for i in names.size():
		at[names[i]] = i
	var by := {}
	for l: String in lists:
		by[l] = PackedInt32Array(lists[l].keys().map(func(k): return at[k]))
	var ok := LooksAhead.Ahead.store_file(LooksAhead.PACK, [by, names.map(func(k): return [k, looks[k]]), texts, 1])
	_say("%s: %d lists, %d looks, %d shaders, %.1f MB%s" % [LooksAhead.PACK, by.size(), names.size(), texts.size(), FileAccess.get_size(LooksAhead.PACK) / 1048576.0, "" if ok else " (NOT WRITTEN)"])


# A fingerprint of each group of them, to hold a pack made on another card beside this one: the names, and the names with the code in the files
# (not the whole files: Godot leaves four bytes of their heads as they happen to be). The line ends of the source count too: a copy with Windows' own has
# other names.
func _marks() -> void:
	var by := {}
	for b in ShaderPack.read_index(ShaderPack.FILE):
		for f in ShaderPack.files_of(ShaderPack.FILE, b):
			var h := HashingContext.new()
			h.start(HashingContext.HASH_SHA256)
			ShaderPack._again(f[1], func(code: PackedByteArray, _size: int) -> Array:
				h.update(code)
				return [code, 0], 0)
			by.get_or_add(f[0].get_base_dir(), {})[f[0]] = h.finish().hex_encode()
	for g in by:
		var names: Array = by[g].keys()
		names.sort()
		print("[shader_pack] %s: %d, names %s, code %s" % [g.left(44), names.size(), "\n".join(names).sha256_text().left(16),
				"\n".join(names.map(func(n): return n + by[g][n])).sha256_text().left(16)])
		print("[shader_pack] each: ", "".join(names.map(func(n): return n.get_file().left(5) + by[g][n].left(3))))   # (which ones differ, if they do)


func _block(n: int, raw: PackedByteArray, files: Array) -> Array:
	var f := FileAccess.open(WORK + "%d.raw" % n, FileAccess.WRITE)
	f.store_buffer(raw)
	f.close()
	return [0, 0, raw.size(), files]


func _stop(why: String) -> void:
	push_error(why)
	print("[shader_pack] NOT made: ", why)
	if main != null:
		main.close_game()
	else:
		quit(1)
