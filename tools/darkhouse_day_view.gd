# The daytime Darkhouse (darkhouse_gloom.gd) on its small test map, drawn by the real game (its own sky, weather and
# graphics settings) in a SubViewport at 1600 x 900. Run hidden:
#   tools\render_hidden.ps1 -s res://tools/darkhouse_day_view.gd '--' --shots=out40,out20,foot --out=dday
#   a shot takes changes after it: foot:off, out20:night:low, foot:rain, foot:hell, foot:flame, path:blind, cottage_in:near; --look=0..3 for the tower's
#   and t9.5 = where the beam is at that second (out40:t0); --strip=path,10.5,14.5,48 saves that many frames of a sweep as jpgs
#   --cost  prints what the pocket costs the graphics card instead (ms a frame, on and off, Low and High)
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
# name: [the eye, what it looks at, field of view]
const SHOTS := {
	"out40": [Vector3(7, 1.7, 39.4), Vector3(0, 6.0, 0), 70.0],
	"out20": [Vector3(4.5, 1.7, 19.5), Vector3(0, 5.0, 0), 75.0],
	"out10": [Vector3(3.0, 1.7, 9.6), Vector3(0, 4.5, 0), 80.0],
	"foot": [Vector3(-1.5, 1.7, 5.6), Vector3(-9, 3.2, 40), 80.0],
	"foot_tower": [Vector3(3.6, 1.6, 5.2), Vector3(0, 7.5, 0), 85.0],
	"up": [Vector3(4.6, 1.7, 3.0), Vector3(22, 22, 14), 85.0],
	"gallery": [Vector3(0.4, 11.3, 2.7), Vector3(-6, 5.5, 40), 80.0],
	"high": [Vector3(34, 26, 38), Vector3(0, 2, 0), 65.0],
	"inside": [Vector3(0.9, 2.6, 1.0), Vector3(-1.2, 3.2, -0.6), 85.0],
	"cottage_in": [Vector3(-20.6, 1.6, 9.2), Vector3(-17.4, 1.2, 11.0), 85.0],
	"path": [Vector3(2, 1.7, 29), Vector3(-15, 3.4, 8), 80.0],        # (in the beam's path: it is right over you at 12.2 s)
	"path_out": [Vector3(2, 1.7, 29), Vector3(24, 4.0, 40), 80.0],
	"path_tower": [Vector3(2, 1.7, 29), Vector3(0, 7.0, 0), 75.0],
	"across": [Vector3(4, 1.7, 39.5), Vector3(-10, 7.0, 0), 75.0],    # (40 m off; t10: the beam lies across the view)
	"top": [Vector3(0, 62, 44), Vector3(0, 0, 3), 60.0],
	"side": [Vector3(-34, 1.7, 14), Vector3(0, 6, 0), 70.0],
}
var main: Node
var graphics: Node
var vp: SubViewport
var cam: Camera3D
var args := {}
var _warm := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	_go.call_deferred()


func _go() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(1600, 900) if not args.has("cost") else Vector2i(1920, 1080)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	main = load("res://main.tscn").instantiate()
	vp.add_child(main)
	# (the game is only started as far as its sky and its first map: its menus and title screen take a minute more)
	while main.graphics == null or main.world_root == null:
		await process_frame
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/darkhouse_day_map.json"))
	for p in m["pieces"]:
		if p.get("kind") == "darkhouse":
			p["look"] = int(args.get("look", "0"))
	if args.has("backdrop"):
		m["backdrop"] = args["backdrop"]
	print("map building at %d ms" % Time.get_ticks_msec())
	main.load_map(MapData.clean(m))
	print("map built at %d ms" % Time.get_ticks_msec())
	graphics = main.graphics
	for p in m["pieces"]:   # (the game only puts a map's props out when a round starts)
		if p["type"] == "prop":
			var v: Node3D = load("res://scripts/prop_library.gd").make_visual(p["prop"])
			v.position = MapData.vec(p["pos"])
			v.rotation = MapData.rot_rad(p)
			main.world_root.add_child(v)
	var world: Node = main.world_root
	for n: Node in [graphics, world]:
		n.reparent(vp)
	main.free()
	vp.disable_3d = false
	load("res://scripts/darkhouse.gd").preview_time = float(args.get("beam_at", "13.0"))
	cam = Camera3D.new()
	cam.far = 400.0
	vp.add_child(cam)
	cam.current = true
	if args.has("cost"):
		await _cost()
	elif args.has("strip"):
		await _strip(str(args["strip"]).split(","))
	else:
		for s: String in str(args.get("shots", ",".join(SHOTS.keys()))).split(","):
			await _shot(s)
	OS.kill(OS.get_process_id())


# "foot", or with changes after it: "foot:off", "out20:night:low", "foot:rain:flame", "foot:hell"
func _shot(s: String) -> void:
	var mods := s.split(":")
	graphics.set_time_of_day("night" if "night" in mods else "dusk" if "dusk" in mods else "day")
	graphics.set_weather("rain" if "rain" in mods else "clear" if "clear" in mods else "snow" if "snow" in mods else "fog" if "fog" in mods else "sunny_cloudy")
	graphics.set_scenery_hell("hell" in mods)
	graphics.potato = "potato" in mods
	graphics.apply(0 if "low" in mods or "potato" in mods else 1 if "medium" in mods else 2)
	var g: Node3D = get_nodes_in_group("darkhouse_gloom")[0]
	g.visible = not "off" in mods
	g.position = Vector3(-10, 4, 10) if "near" in mods else Vector3(0, 4, 0)   # (near: as if the tower stood 9 m from the cottage)
	g._shown_day = -1.0
	g._felt = -1.0
	var beam: Node3D = g.get_parent().get_node("DarkBeam")
	beam.set_deep(g.visible)   # (off: the old beam, as a map without the option has it)
	if not g.walls.full:
		await physics_frame
		await physics_frame
		var t0 := Time.get_ticks_usec()
		g.walls.ask_all(beam, vp.find_world_3d().direct_space_state)
		print("its walls: %d rays in %.0f ms" % [g.walls.AZ * g.walls.EL, (Time.get_ticks_usec() - t0) / 1000.0])
	g._shade = 1.0
	load("res://scripts/darkhouse.gd").set_beam(g.get_parent(), "flame" if "flame" in mods else "dark")
	for md in mods:
		if md.begins_with("t"):   # (t9.5: where the beam is at that second)
			if md.substr(1).is_valid_float():
				load("res://scripts/darkhouse.gd").preview_time = md.substr(1).to_float()
	_aim(mods[0])
	for f in 24 if _warm else 120:   # (the sky's light takes a while to settle the first time)
		await process_frame
	_warm = true
	var blind: Node = null
	if "blind" in mods:   # (an angel caught in it, at the darkest moment)
		blind = load("res://scripts/dark_blind.gd").new()
		blind.life = 1000.0
		blind._t = 1.0
		blind.night = g
		vp.add_child(blind)
		await process_frame
		await process_frame
	var path := "res://tools/previews/%s_%s.png" % [str(args.get("out", "dday")), s.replace(":", "_")]
	vp.get_texture().get_image().save_png(path)
	print("saved %s at %d ms" % [path, Time.get_ticks_msec()])
	if blind != null:
		blind.free()


# The moving picture: "path,10.5,14.5,48" = that spot, from and to those seconds, that many frames.
func _strip(a: PackedStringArray) -> void:
	if args.has("small"):
		vp.size = Vector2i(1280, 720)
	await _shot(a[0] + ":t" + a[1])
	var from := a[1].to_float()
	for i in int(a[3]):
		load("res://scripts/darkhouse.gd").preview_time = from + (a[2].to_float() - from) * i / float(a[3])
		await process_frame
		await process_frame
		vp.get_texture().get_image().save_jpg("res://tools/previews/%s_%04d.jpg" % [str(args.get("out", "strip")), i], 0.92)
	print("saved %s frames" % a[3])


func _aim(s: String) -> void:
	cam.current = true
	cam.fov = SHOTS[s][2]
	cam.position = SHOTS[s][0]
	cam.look_at(SHOTS[s][1])


func _cost() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	var g: Node3D = get_nodes_in_group("darkhouse_gloom")[0]
	var beam: Node3D = g.get_parent().get_node("DarkBeam")
	for f in 60:
		await physics_frame
	g.walls.ask_all(beam, vp.find_world_3d().direct_space_state)
	for q in [0, 2]:
		graphics.apply(q)
		for s: String in ["across:10", "path:12.2", "foot_tower:0"]:   # (the beam across the view, right over you, and beside you)
			_aim(s.get_slice(":", 0))
			load("res://scripts/darkhouse.gd").preview_time = s.get_slice(":", 1).to_float()
			var mid := {}
			for turn in 4:   # (on and off by turns, so a drifting clock speed doesn't lean on one of them)
				g.visible = turn % 2 == 0
				beam.set_deep(g.visible)
				for f in 90:
					await process_frame
					if f > 30:
						mid.get_or_add(g.visible, []).append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
			for k in mid:
				mid[k].sort()
			var on: float = mid[true][mid[true].size() / 2]
			var off: float = mid[false][mid[false].size() / 2]
			# (the fastest too: with a game running, its work cuts into ours and adds about 1 ms to some of the frames)
			print("%s %s: %.3f ms with it, %.3f without: %+.3f (fastest %.3f, %.3f)" % [["Low", "Medium", "High"][q], s, on, off, on - off, mid[true][0], mid[false][0]])
