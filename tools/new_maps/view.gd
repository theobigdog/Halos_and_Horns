# Draws any map file with the game's own sky, weather and graphics settings, at 1600 x 900. Run hidden (one render at a time, never a window):
#   tools\render_hidden.ps1 -s res://tools/new_maps/view.gd '--' --map=res://tools/previews/cloud_nine.json --out=cloud_nine '--shots=above;top;door:0,1.7,30>0,3,0@72'
# A shot is above (from the south-east, all of it), top (straight down, a plan), or name:eye>target@field of view. Changes go after a "|":
# door:0,1.7,30>0,3,0@72|low|night|fog. --cut=3.5 leaves out every piece that stands higher than that (to see into rooms).
# Writes tools/previews/<out>_<shot>.png.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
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
	vp.size = Vector2i(1600, 900)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	var main: Node = load("res://main.tscn").instantiate()
	vp.add_child(main)
	# (the game is only started as far as its sky and its first map: its menus and title screen take a minute more)
	while main.graphics == null or main.world_root == null:
		await process_frame
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(args["map"])))
	if args.has("cut"):
		m["pieces"] = m["pieces"].filter(func(p): return float(p["pos"][1]) < float(args["cut"]))
	m = MapData.clean(m)
	await main.load_map(m)
	var graphics: Node = main.graphics
	var world: Node = main.world_root
	var PL = load("res://scripts/prop_library.gd")
	for e: Array in main.PLACED_PROPS:   # (the game only puts a map's props out when a round starts)
		var v: Node3D = PL.make_visual(e[0])
		v.position = e[1]
		v.rotation = e[2]
		world.add_child(v)
	if m["weather"] in ["rain", "snow"]:   # (the game feels out where the roofs are first: roof_map.gd)
		await load("res://scripts/roof_map.gd").feel(main, m["size"], main.CEILING - 0.05, func(): return true, 60000)
	for n: Node in [graphics, world]:
		n.reparent(vp)
	main.free()
	vp.disable_3d = false
	graphics.set_scenery_rainbow(m["backdrop"] == "rainbow")
	graphics.set_scenery_hell(m["backdrop"] in ["hellscape", "lava_swamp"], graphics.SWAMP_LOOK if m["backdrop"] == "lava_swamp" else graphics.HELL_LOOK)
	graphics.set_scenery_ash(m["backdrop"] == "ash_day")
	cam = Camera3D.new()
	cam.far = 4000.0
	vp.add_child(cam)
	cam.current = true
	var half: float = m["size"]
	for s: String in str(args.get("shots", "above")).split(";"):
		var mods := s.split("|")
		var name := mods[0].get_slice(":", 0)
		if name == "above":
			_look(Vector3(half * 0.55, half * 1.15, half * 1.25), Vector3(0, -half * 0.06, half * 0.06), 58.0)
		elif name == "top":
			cam.position = Vector3(0, half * 2.6, 0)
			cam.rotation = Vector3(-PI * 0.5, 0, 0)
			cam.fov = rad_to_deg(2.0 * atan(half * 1.04 / (half * 2.6)))
		else:
			var spec := mods[0].get_slice(":", 1)
			_look(_v(spec.get_slice(">", 0)), _v(spec.get_slice(">", 1).get_slice("@", 0)), float(spec.get_slice("@", 1)) if "@" in spec else 72.0)
		var time: String = "night" if "night" in mods else "dusk" if "dusk" in mods else "day" if "day" in mods else str(m["time"])
		var weather: String = "clear" if "clear" in mods else "fog" if "fog" in mods else str(m["weather"])
		graphics.set_time_of_day(time)
		graphics.set_weather(weather)
		graphics.apply(0 if "low" in mods else 1 if "medium" in mods else 2)
		cam.current = true
		for f in 45:   # (fog, exposure and shadows settle)
			await process_frame
		var path := "res://tools/previews/%s_%s.png" % [str(args.get("out", "map")), name]
		var err := vp.get_texture().get_image().save_png(path)
		print("saved %s" % path if err == OK else "FAILED to save %s" % path)
	OS.kill(OS.get_process_id())


func _look(eye: Vector3, at: Vector3, fov: float) -> void:
	cam.position = eye
	cam.look_at(at)
	cam.fov = fov


func _v(s: String) -> Vector3:
	var p := s.split_floats(",")
	return Vector3(p[0], p[1], p[2])
