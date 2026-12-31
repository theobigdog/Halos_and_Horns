# Makes assets/pieces/: the slow parts of every built-in map's pieces, and of every prop, ready made (map_cache.gd BROUGHT), so a new player's
# PC doesn't have to make them: half a minute to a minute for a big map. Not in git (about 250 MB): the release workflow makes them from the
# release's own source, as it does the characters and the shaders.
# They are made for one graphics setting, Medium: what most new players get. On another a PC makes its own, as before.
# It needs a window (a game without one loses some of them: multi_fill.gd) and Vulkan, or Mesa's in software, but draws nothing in 3D.
# Every map has a game of its own, one after another: what is made stays in that game's memory, and a file holds only what was new there. A
# piece on several maps has one file, and each map's game adds what it finds missing in it.
# The user folder must be a new one: the graphics setting goes in it, for it has to hold from the first piece on.
#   Linux:    XDG_DATA_HOME=<empty folder> xvfb-run -a godot --headless -s res://tools/make_piece_files.gd
#   ... -- --maps=last_resort,last_call      (only these, and no props: a trial)
extends SceneTree

const MapCache = preload("res://scripts/map_cache.gd")
const MapData = preload("res://scripts/map_data.gd")
const MEDIUM := 1                  # (main.gd's settings: "options", "graphics")
const SETTINGS := "user://settings.cfg"
const MOST_MS := 900000            # for one game
const PROPS := "props"             # the run that makes every prop...
const SNOWY := "props_in_snow"     # ...and those that a round scatters as they are on a snowy map

class Main extends "res://scripts/main.gd":
	func _refresh_mouse() -> void:   # (never asks for it)
		menus.sync()
		player.input_enabled = false


var t0 := 0


func _init() -> void:
	t0 = Time.get_ticks_msec()
	var only := PackedStringArray()
	var one := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--maps="):
			only = a.trim_prefix("--maps=").split(",", false)
		elif a.begins_with("--one="):
			one = a.trim_prefix("--one=")
	if one == "":
		_all.call_deferred(only)
	else:
		MapCache.enabled = true
		MapCache.baking = true
		MapCache.dir = MapCache.BROUGHT
		_one.call_deferred(one)


func _say(w: String) -> void:
	print("[piece_files] %6.1f s  %s" % [(Time.get_ticks_msec() - t0) / 1000.0, w])


func _all(only: PackedStringArray) -> void:
	if FileAccess.file_exists(SETTINGS):
		push_error("%s has settings in it: run this with a new user folder" % OS.get_user_data_dir())
		quit(1)
		return
	var cfg := ConfigFile.new()
	cfg.set_value("options", "graphics", MEDIUM)
	cfg.save(SETTINGS)
	for n in DirAccess.get_files_at(MapCache.BROUGHT) if DirAccess.dir_exists_absolute(MapCache.BROUGHT) else PackedStringArray():
		DirAccess.remove_absolute(MapCache.BROUGHT + n)   # (made from another source, perhaps)
	var runs: Array = MapData.BUILT_IN.map(func(p): return p.get_file().get_basename())
	if only.is_empty():
		runs.append_array([PROPS, SNOWY])
	else:
		runs = Array(only)
	for r: String in runs:
		var args := ["--path", ProjectSettings.globalize_path("res://"), "--audio-driver", "Dummy", "--resolution", "64x64",
				"--log-file", ProjectSettings.globalize_path("user://piece_files_%s.log" % r)]
		if OS.get_name() == "Windows":
			args.append_array(["--position", "-32000,-32000"])
		args.append_array(["-s", "res://tools/make_piece_files.gd", "--", "--one=" + r])
		var t := Time.get_ticks_msec()
		var id := OS.create_process(OS.get_executable_path(), args)
		while id > 0 and OS.is_process_running(id):
			if Time.get_ticks_msec() - t > MOST_MS:
				OS.kill(id)
			await create_timer(0.2).timeout
		if id <= 0 or OS.get_process_exit_code(id) != 0:
			push_error("%s didn't get through: see piece_files_%s.log in the user folder" % [r, r])
			quit(1)
			return
		_say("%s: %s" % [r, _there()])
	quit()


func _there() -> String:
	var size := 0
	var n := 0
	for f in DirAccess.get_files_at(MapCache.BROUGHT):
		if f.ends_with(".piece"):
			n += 1
			size += FileAccess.get_size(MapCache.BROUGHT + f)
	return "%d files, %.1f MB" % [n, size / 1048576.0]


func _one(what: String) -> void:
	if DisplayServer.get_name() == "headless":
		push_error("this needs a window (not --headless)")
		quit(1)
		return
	root.disable_3d = true
	node_added.connect(func(n): if n is SubViewport: n.disable_3d = true)
	AudioServer.set_bus_mute(0, true)
	var main: Node = load("res://main.tscn").instantiate()
	main.set_script(Main)
	root.add_child(main)
	if not main.booted:
		await main.boot_done
	while main.map_pending() or main.title_screen != null and not main.title_screen.built():   # (the chapel and the Den on it are pieces too)
		await process_frame
	if main.Graphics.quality != MEDIUM:
		push_error("made for the wrong graphics setting")
		OS.kill(OS.get_process_id())
	if what in [PROPS, SNOWY]:
		main.Models.festive = what == SNOWY
		for n: Node in main.PropsAhead.make(main.PropLib.type_names() if what == PROPS else main.PropLib.scatter_names(), MOST_MS):
			n.free()
	else:
		var there := [false]
		main.map_path = ""   # (by way of an empty one: the same map again is a map to make)
		main.change_map("res://maps/%s.json" % what, func(): there[0] = true)
		while not there[0]:
			await process_frame
	print("[piece_files] %s: %d read, %d written, left out: %s" % [what, MapCache.hits, MapCache.misses, MapCache.why])
	if MapCache.MultiFill.lost:
		push_error("places were lost: nothing made after that was kept")
		OS.kill(OS.get_process_id())
	main.close_game()
