# Draws any map file with the game's own sky, weather and graphics settings, at 1600 x 900. Run hidden (one render at a time, never a window):
#   tools\render_hidden.ps1 -s res://tools/new_maps/view.gd '--' --map=res://tools/previews/cloud_nine.json --out=cloud_nine '--shots=above;top;door:0,1.7,30>0,3,0@72'
# A shot is above (from the south-east, all of it), top (straight down, a plan), or name:eye>target@field of view. Changes go after a "|":
# door:0,1.7,30>0,3,0@72|low|night|fog. --cut=3.5 leaves out every piece that stands higher than that (to see into rooms).
# name~x,y,z,yaw,pitch@a (or @d) is the view of an angel (a demon) standing there, through the game's own camera behind them.
# ...|ssao_enabled=false: any setting of the Environment (it stays that way for the shots after it).
# Writes tools/previews/<out>_<shot>.png.
# --measure draws at 1920 x 1080 and prints, instead of a picture, what each shot costs: the graphics card's time a frame, draws, triangles.
# --walk=x,z,x,z;... leaves the footprints of somebody who walked that way (a snowy map).
# --parts with it: the first shot again and again, each time without one sort of thing, to see what that sort costs.
# --plain leaves out the words over the shrine.
# --clock=20: the round's clock stands at that second (where belts and wheels are, what Take a Number's board says).
# --low loads the map on Low from the start, as a player on Low has it. Compare maps with it on a card nothing else is using
# (on a busy one the "best" frame comes nearest to the truth).
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
var vp: SubViewport
var cam: Camera3D
var args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if args.has("clock"):
		load("res://scripts/rides.gd").preview_time = float(args["clock"])
	_go.call_deferred()


func _go() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(1920, 1080) if args.has("measure") else Vector2i(1600, 900)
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
	if args.has("low"):
		main.graphics.apply(0)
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
	for line: String in str(args.get("walk", "")).split(";", false):
		var at := line.split_floats(",")
		for t in world.get_children():
			if t.has_method("stamp"):
				for i in range(0, at.size() - 3, 2):
					var a := Vector3(at[i], 0, at[i + 1])
					var b := Vector3(at[i + 2], 0, at[i + 3])
					var side := (b - a).normalized().rotated(Vector3.UP, PI * 0.5) * 0.1
					for n in int(a.distance_to(b) / 0.28):
						t.stamp(a.move_toward(b, n * 0.28) + side * (1.0 if n % 2 else -1.0), 0.3)
	if args.has("plain"):
		for l: Label3D in world.find_children("*", "Label3D", true, false):
			l.visible = l.billboard == BaseMaterial3D.BILLBOARD_DISABLED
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
		elif "~" in mods[0]:
			for f in 3:
				await physics_frame
			_behind(mods[0].get_slice("~", 1), world)
		else:
			var spec := mods[0].get_slice(":", 1)
			_look(_v(spec.get_slice(">", 0)), _v(spec.get_slice(">", 1).get_slice("@", 0)), float(spec.get_slice("@", 1)) if "@" in spec else 72.0)
		var time: String = "night" if "night" in mods else "dusk" if "dusk" in mods else "day" if "day" in mods else str(m["time"])
		var weather: String = "clear" if "clear" in mods else "fog" if "fog" in mods else str(m["weather"])
		graphics.set_time_of_day(time)
		graphics.set_weather(weather)
		graphics.apply(0 if "low" in mods or args.has("low") else 1 if "medium" in mods else 2)
		for mod: String in mods.slice(1):
			if "=" in mod:
				graphics.env.set(mod.get_slice("=", 0), str_to_var(mod.get_slice("=", 1)))
		cam.current = true
		for f in 45:   # (fog, exposure and shadows settle)
			await process_frame
		if args.has("measure"):
			await _measure(name)
			if args.has("parts") and s == str(args["shots"]).split(";")[0]:
				await _parts(world, graphics)
			continue
		var path := "res://tools/previews/%s_%s.png" % [str(args.get("out", "map")), name]
		var err := vp.get_texture().get_image().save_png(path)
		print("saved %s" % path if err == OK else "FAILED to save %s" % path)
	OS.kill(OS.get_process_id())


func _measure(name: String) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var id := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(id, true)
	var gpu := []
	var cpu := []
	var began := Time.get_ticks_msec()
	for f in 120 if args.has("parts") else 220:
		if Time.get_ticks_msec() - began > 25000:
			break
		await process_frame
		if f >= 40 or Time.get_ticks_msec() - began > 9000:   # (a busy card: it draws two frames a second then)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(id))
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(id))
	gpu.sort()
	cpu.sort()
	var kinds := [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]
	var draws := []
	var tris := []
	for k in kinds:
		draws.append(RenderingServer.viewport_get_render_info(id, k, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		tris.append(RenderingServer.viewport_get_render_info(id, k, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000)
	print("COST %-10s card %.2f ms (best %.2f), engine %.2f ms, draws %d + %d in shadows, thousand triangles %d + %d" % [name, gpu[gpu.size() / 2], gpu[0], cpu[cpu.size() / 2], draws[0], draws[1], tris[0], tris[1]])


func _parts(world: Node, graphics: Node) -> void:
	var sorts := {}
	for n: Node in world.get_children() + graphics.get_children():
		if not n is Node3D or not (n as Node3D).visible:
			continue
		var sort: String = str((n.get_meta("gmix", {}) as Dictionary).get("kind", ""))
		if sort == "":
			sort = (n.get_script() as Script).resource_path.get_file() if n.get_script() else str(n.name).rstrip("0123456789@_")
		if sort.begins_with("@"):
			sort = n.get_class()
		if not sorts.has(sort):
			sorts[sort] = []
		sorts[sort].append(n)
	for l: Node in world.find_children("*", "OmniLight3D", true, false):
		if not sorts.has("(lights in things)"):
			sorts["(lights in things)"] = []
		sorts["(lights in things)"].append(l)
	for sort: String in sorts:
		for n: Node3D in sorts[sort]:
			n.visible = false
		await _measure("no " + sort + " (%d)" % sorts[sort].size())
		for n: Node3D in sorts[sort]:
			n.visible = true
	var env: Environment = graphics.env
	for what: String in ["volumetric_fog_enabled", "ssao_enabled", "ssil_enabled", "sdfgi_enabled", "glow_enabled"]:
		if env.get(what):
			env.set(what, false)
			await _measure("no " + what)
			env.set(what, true)


# As the game's own camera behind somebody has it (player.gd _apply_camera, _update_boom, _roof_low: held off walls, and down under a low roof).
func _behind(spec: String, world: Node) -> void:
	const PL := preload("res://scripts/player.gd")
	var v := spec.get_slice("@", 0).split_floats(",")
	var tall := 1.12 if spec.ends_with("d") else 1.7
	var at := Vector3(v[0], v[1], v[2])
	var space := (world as Node3D).get_world_3d().direct_space_state
	var up := tall + PL.CAMERA_ABOVE_HEAD
	var roof := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * tall * 0.5, at + Vector3.UP * (up + PL.ROOF_GAP), 1))
	if not roof.is_empty():
		up = maxf(roof["position"].y - at.y - PL.ROOF_GAP, tall * 0.5)
	cam.rotation = Vector3(deg_to_rad(v[4]), deg_to_rad(v[3]), 0)
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = PL.BOOM_BALL
	q.shape = ball
	q.transform.origin = at + Vector3.UP * up
	q.motion = cam.basis.z * PL.THIRD_PERSON_DISTANCE
	q.collision_mask = 1
	var r := space.cast_motion(q)
	cam.position = q.transform.origin + q.motion * r[0]
	cam.fov = 75.0
	var who := MeshInstance3D.new()   # (somebody to see over)
	var body := CapsuleMesh.new()
	body.height = tall
	body.radius = 0.23 if tall < 1.5 else 0.33
	who.mesh = body
	who.position = at + Vector3.UP * tall * 0.5
	world.add_child(who)
	print("behind somebody at %.1v: %.2f m back, %.2f m up" % [at, PL.THIRD_PERSON_DISTANCE * r[0], up])


func _look(eye: Vector3, at: Vector3, fov: float) -> void:
	cam.position = eye
	cam.look_at(at)
	cam.fov = fov


func _v(s: String) -> Vector3:
	var p := s.split_floats(",")
	return Vector3(p[0], p[1], p[2])
