# Pictures of a map that isn't square, built by the real game (its floor, wall, shimmer, scenery and sky), from the same
# places as the previews Ted approved (v015_previews/ash_island_dec22). Run hidden:
#   tools\render_hidden.ps1 -s res://tools/ash_isle_view.gd '--' '--shots=flat,above,middle,ten,brink,fly' --out=isle
#   --map=res://...  (the ash daylight starter map if none)    --dry: only says where each camera stands (headless)
#   a shot takes changes after it: above:low, bay:creative (with Creative's line along the edge)
#   --cost=res://other.json   graphics card milliseconds at 1920 x 1080 from the middle of the map, beside another map
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const MapBarrier = preload("res://scripts/map_barrier.gd")
var args := {}
var main: Node
var vp: SubViewport
var cam: Camera3D
var edge: RefCounted


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	_go.call_deferred()
	create_timer(170.0).timeout.connect(func(): print("gave up"); OS.kill(OS.get_process_id()))   # (never sit on the shared render queue)


func _go() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(1920, 1080) if args.has("cost") else Vector2i(1600, 900)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	main = load("res://main.tscn").instantiate()
	vp.add_child(main)
	while main.graphics == null or main.world_root == null:
		await process_frame
	var graphics: Node = main.graphics
	graphics.quality = 2
	load("res://scripts/graphics.gd").quality = 2
	var files := [str(args.get("map", "res://.ted_notes/running/ash_daylight_starter.json"))]
	if args.has("cost"):
		files.append(args["cost"])
	var worlds := []
	for f: String in files:
		var clean: Dictionary = MapData.from_text(FileAccess.get_file_as_string(f))
		main.load_map(clean)
		for p in clean["pieces"]:   # (the game only puts a map's props out when a round starts)
			if p["type"] == "prop":
				var v: Node3D = load("res://scripts/prop_library.gd").make_visual(p["prop"])
				v.position = MapData.vec(p["pos"])
				v.rotation = MapData.rot_rad(p)
				main.world_root.add_child(v)
		if worlds.is_empty():
			edge = main.EDGE
		worlds.append(main.world_root)
		main.world_root.reparent(vp)
		main.world_root = null
	graphics.reparent(vp)
	main.free()
	vp.disable_3d = false   # (the game turns 3D off behind its menus)
	graphics.set_time_of_day("day")
	graphics.set_weather("cloudy")
	graphics.set_scenery_ash(true)
	graphics.apply(2)
	cam = Camera3D.new()
	vp.add_child(cam)
	cam.current = true
	if args.has("cost"):
		await _cost(worlds, graphics)
	else:
		await _shots(worlds[0], graphics)
	OS.kill(OS.get_process_id())


# The spot `out` metres past the brink at `deg` degrees (0 east, 90 south).
func _at(deg: float, out: float) -> Vector2:
	var p := _face(deg)
	return p - edge.inward(p.x, p.y) * (out + 0.3)


func _face(deg: float) -> Vector2:
	var n: int = edge.pts.size()
	var u := fposmod(deg, 360.0) / 360.0 * n
	return (edge.pts[int(u) % n] as Vector2).lerp(edge.pts[(int(u) + 1) % n], u - floorf(u))


func _shots(world: Node, graphics: Node) -> void:
	var barrier: Node = world.find_child("MapBarrier", true, false)
	var who: Node3D = load("res://scripts/bodies.gd").make_now("angel", load("res://scripts/characters.gd").default_outfit("angel"))
	vp.add_child(who)
	var line := MapBarrier.line(edge, func(_q): return 0.0)
	world.add_child(line)
	for full: String in str(args.get("shots", "flat,above,middle,ten,brink,fly,bay,east")).split(","):
		var mods := full.split(":")
		var s := mods[0]
		graphics.apply(0 if "low" in mods else 2)
		line.visible = "creative" in mods
		var env: Environment = vp.find_world_3d().environment
		var dens := env.fog_density
		var foc = null
		var man = null
		var face := Vector3.ZERO
		var shot := []   # [eye, look, fov]
		match s:
			"flat":      # straight down from very high up, no haze (an orthogonal camera breaks the stone tree's twigs)
				env.fog_density = 0.0002
				env.volumetric_fog_enabled = false
				cam.far = 700.0
				shot = [Vector3(0, 325, 0), Vector3(0, 0, 0), 21.0]
			"above":
				env.fog_density = dens * 0.35
				shot = [Vector3(4, 78, 66), Vector3(0, 0, 6), 58.0]
			"middle":
				shot = [Vector3(-9, 1.9, 9), Vector3(-19, 1.2, 34), 72.0]
			"ten":       # ten metres from the south-west bay
				shot = [Vector3(-11.6, 1.8, 11.6), Vector3(-17.5, 0.6, 32.0), 76.0]
			"east":      # due east, where the preview's river had a seam
				shot = [Vector3(27, 6.0, 0), Vector3(42, -1.0, 0), 80.0]
			"brink":     # behind someone at the edge, who looks out over the lava
				var m := _at(121.0, -1.4)
				var e := _at(113.0, -6.4)
				var l := _at(123.5, 5.0)
				man = Vector3(m.x, 0.08, m.y)
				face = Vector3(l.x, 0, l.y)
				foc = man + Vector3(0, 0.9, 0)
				shot = [Vector3(e.x, 2.3, e.y), Vector3(l.x, 0.9, l.y).lerp(man, 0.5), 70.0]
			"bay":       # along the south-east bay's bend
				var e := _at(82.0, -3.0)
				var l := _at(50.0, 2.0)
				shot = [Vector3(e.x, 5.3, e.y), Vector3(l.x, 0.2, l.y), 76.0]
			"fly":       # a flying demon's view over the north bay
				var e := _at(-109.0, -9.0)
				var l := _at(-109.0, 7.0)
				var fo := _at(-109.0, -2.0)
				foc = Vector3(fo.x, 7.4, fo.y)
				shot = [Vector3(e.x, 9.0, e.y), Vector3(l.x, 2.5, l.y), 74.0]
		cam.fov = shot[2]
		cam.position = shot[0]
		if s == "flat":
			cam.rotation = Vector3(-PI * 0.5, 0, 0)
		else:
			cam.look_at(shot[1])
		who.visible = man != null
		if man != null:
			who.position = man
			who.look_at(Vector3(face.x, man.y, face.z), Vector3.UP, true)
		MapBarrier.set_focus(barrier, foc)
		for h in vp.find_children("Haze", "", true, false):
			h._wait = 0.0
		if args.has("dry"):
			print("dry ", full, " eye ", cam.position)
			continue
		for f in 40:
			await process_frame
		env.fog_density = dens
		DirAccess.make_dir_recursive_absolute("res://tools/previews")
		var path := "res://tools/previews/%s_%s.png" % [str(args.get("out", "isle")), full.replace(":", "_")]
		vp.get_texture().get_image().save_png(path)
		print("saved %s at %d ms" % [path, Time.get_ticks_msec()])


# By turns, so a drifting clock speed doesn't lean on one of them.
func _cost(worlds: Array, graphics: Node) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	for w in worlds:
		w.find_child("MapBarrier", true, false).visible = true
	for q in [2, 0]:
		graphics.apply(q)
		for deg in [0, 90, 180, 270, 122]:
			var d := Vector2.from_angle(deg_to_rad(deg))
			cam.position = Vector3(d.x * 8.0, 1.8, d.y * 8.0)
			cam.look_at(Vector3(d.x * 40.0, 2.0, d.y * 40.0))
			cam.fov = 75.0
			var got := [[], []]
			for turn in 6:
				for k in 2:
					worlds[k].visible = k == turn % 2
				for f in 60:
					await process_frame
					if f > 20:
						got[turn % 2].append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
			for k in 2:
				got[k].sort()
			print("%s %d degrees: this map %.3f ms, the other %.3f ms" % ["High" if q == 2 else "Low", deg, got[0][got[0].size() / 2], got[1][got[1].size() / 2]])
