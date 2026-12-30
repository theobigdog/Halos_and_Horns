# Makes assets/shaders/shaders.pack: the shaders of the menus, every map on every graphics setting, the props, the skins and the effects, ready
# made (shader_pack.gd says what for). Not in git: the release workflow makes it from the release's own source, as it does the characters.
# It plays through all of that with nothing in 3D drawn: Godot turns a shader's text into its file as soon as it is given it. So it needs a
# Vulkan card, or Mesa's one in software, but hardly uses it. The user folder must be a new one: what a run leaves in its shader_cache is what
# goes in, in the order it was asked for.
# Then a second run packs them, without a window, once the game is gone: with a card in software all it has loaded is in the computer's own
# memory, and the packers beside it were too much for the release workflow's 16 GB (it was shut down).
#   Linux:    export XDG_DATA_HOME=<empty folder>
#             xvfb-run -a godot --audio-driver Dummy -s res://tools/make_shader_pack.gd
#             godot --headless -s res://tools/make_shader_pack.gd -- --pack
#   Windows:  tools\make_shader_pack.ps1     (both; hidden, in a user folder of its own)
#   ... -- --maps=last_resort,last_call      (only these: a trial)
extends SceneTree

const ShaderPack = preload("res://scripts/shader_pack.gd")
const FxWarmup = preload("res://scripts/fx_warmup.gd")
const BodyPack = preload("res://scripts/body_pack.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const WORK := "user://shader_pack/"
const BLOCK := 32 * 1024 * 1024   # (unpacked: the game unpacks one at a time)
const LEVEL := 19
const PRESETS := [2, 1, 0, 3]      # Medium first: most new players get that one
const MOST_MS := 600000            # for one map

class Main extends "res://scripts/main.gd":
	func _refresh_mouse() -> void:   # (never asks for it)
		menus.sync()
		player.input_enabled = false


var main: Node
var t0 := 0
var seen := {}
var steps := []   # [what it was, [files new with it]]
var first_steps := 0   # so many of them are the first block


func _init() -> void:
	if "--pack" in OS.get_cmdline_user_args():
		_pack.call_deferred()
	else:
		_go.call_deferred()


func _say(w: String) -> void:
	print("[shader_pack] %6.1f s  %s (%.1f GB of memory left)" % [(Time.get_ticks_msec() - t0) / 1000.0, w, OS.get_memory_info().available / 1073741824.0])


func _go() -> void:
	t0 = Time.get_ticks_msec()
	if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_driver_name() != "vulkan":
		_stop("this needs a window and Vulkan (not --headless)")
		return
	for f in ShaderPack.on_disk():
		seen[f] = true   # (the engine's own few, made before our first line runs: a player's are too)
	if seen.size() > 30:
		_stop("%s has shaders in it already: run it with a new user folder" % ProjectSettings.globalize_path(ShaderPack.TO))
		return
	_say("on " + RenderingServer.get_video_adapter_name())
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--maps="):
			only = a.trim_prefix("--maps=").split(",", false)
	root.disable_3d = true
	node_added.connect(func(n): if n is SubViewport: n.disable_3d = true)
	AudioServer.set_bus_mute(0, true)
	main = load("res://main.tscn").instantiate()
	main.set_script(Main)
	root.add_child(main)
	if not main.booted:
		await main.boot_done
	var t := Time.get_ticks_msec()
	while main.map_pending() or main.title_screen != null and not main.title_screen.built() and Time.get_ticks_msec() - t < MOST_MS:
		await process_frame
	await _note("the menu")
	var maps: Array = main.MapData.BUILT_IN.duplicate()
	if not only.is_empty():
		maps = maps.filter(func(m): return m == main.MapData.BUILT_IN[0] or m.get_file().get_basename() in only)
	for p in PRESETS:
		await _map(maps[0], p)
	# (what fx_warmup.gd draws once in the quiet moments of the menus, without its waiting: what every round needs, and at the end the rest)
	while FxWarmup.busy:
		FxWarmup.under_screen = true
		await process_frame
	await _note("what every round draws")
	first_steps = steps.size()
	for p in PRESETS:
		for m in maps.slice(1):
			await _map(m, p)
	if only.is_empty():
		await _the_rest()
	if _gather():
		main.close_game()


func _the_rest() -> void:
	main.graphics.apply_preset(2)
	while is_instance_valid(FxWarmup._view):
		FxWarmup.under_screen = true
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


func _map(path: String, preset: int) -> void:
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
	await _note("%s, %s" % [path.get_file().get_basename(), main.Graphics.PRESET_NAMES[preset]])


# What is new in the cache since the last time, once Godot is through with it.
func _note(what: String) -> void:
	for i in 10:
		await process_frame
	var id := main.BgTasks.add(func(): pass, "shaders written") as int   # (behind everything the engine still has to compile)
	while not WorkerThreadPool.is_task_completed(id):
		await process_frame
	for i in 3:
		await process_frame
	var new := ShaderPack.on_disk().filter(func(f): return not seen.has(f))
	for f in new:
		seen[f] = true
	steps.append([what, new])
	_say("%s: %d new, %d in all" % [what, new.size(), seen.size()])


# The files unpacked, one after another, in blocks.
func _gather() -> bool:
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
				return false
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
	var f := FileAccess.open(WORK + "blocks", FileAccess.WRITE)
	f.store_var([blocks, seen.size(), size])
	f.close()
	_say("%d blocks to pack" % blocks.size())
	return true


# The second run: each block packed as tight as it goes by another Godot (the level is a project setting), a few at a time.
func _pack() -> void:
	t0 = Time.get_ticks_msec()
	var f := FileAccess.open(WORK + "blocks", FileAccess.READ)
	if f == null:
		_stop("nothing to pack in %s: the run with a window comes first, in the same user folder" % ProjectSettings.globalize_path(WORK))
		return
	var had: Array = f.get_var()
	var blocks: Array = had[0]
	f.close()
	var own := ProjectSettings.globalize_path(WORK)
	f = FileAccess.open(WORK + "project.godot", FileAccess.WRITE)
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
	_say("%s: %d shaders, %d blocks, %.1f MB (%.1f MB as Godot keeps them)" % [ShaderPack.FILE, had[1], blocks.size(), FileAccess.get_size(ShaderPack.FILE) / 1048576.0, had[2] / 1048576.0])
	quit()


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
