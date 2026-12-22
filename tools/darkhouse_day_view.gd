# The daytime Darkhouse (darkhouse_gloom.gd) on its small test map, drawn by the real game (its own sky, weather and
# graphics settings) in a SubViewport at 1600 x 900. Run hidden:
#   tools\render_hidden.ps1 -s res://tools/darkhouse_day_view.gd '--' --shots=out40,out20,foot --out=dday
#   a shot takes changes after it: foot:off, out20:night:low, foot:rain, foot:hell, foot:flame, cottage_in:near; --look=0..3 for the tower's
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
	"side": [Vector3(-34, 1.7, 14), Vector3(0, 6, 0), 70.0],
}
var main: Node
var graphics: Node
var vp: SubViewport
var cam: Camera3D
var args := {}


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
	load("res://scripts/darkhouse.gd").set_beam(g.get_parent(), "flame" if "flame" in mods else "dark")
	_aim(mods[0])
	for f in 24:
		await process_frame
	var path := "res://tools/previews/%s_%s.png" % [str(args.get("out", "dday")), s.replace(":", "_")]
	vp.get_texture().get_image().save_png(path)
	print("saved %s at %d ms" % [path, Time.get_ticks_msec()])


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
	for q in [0, 2]:
		graphics.apply(q)
		for s: String in ["out40", "out10", "foot"]:
			_aim(s)
			var mid := {}
			for turn in 4:   # (on and off by turns, so a drifting clock speed doesn't lean on one of them)
				g.visible = turn % 2 == 0
				for f in 90:
					await process_frame
					if f > 30:
						mid.get_or_add(g.visible, []).append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
			for k in mid:
				mid[k].sort()
			var on: float = mid[true][mid[true].size() / 2]
			var off: float = mid[false][mid[false].size() / 2]
			print("%s %s: %.3f ms with it, %.3f without: %+.3f" % [["Low", "Medium", "High"][q], s, on, off, on - off])
