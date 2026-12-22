# The "Ash daylight" scenery (ash_day.gd) and its sky, drawn by the real game (its own sky, weather and graphics
# settings) in a SubViewport at 1600 x 900. Run hidden:
#   tools\render_hidden.ps1 -s res://tools/ash_day_view.gd '--' --shots=l3,north,east --out=ash
#   a shot takes changes after it: l3:night, east:dusk:low, north:rain (weathers: clear, sunny_cloudy, cloudy, fog, snow, rain)
#   --weather=cloudy   the weather when a shot names none        --map=res://some_map.json   a map instead of the little test one
#   --name=<text>      another layout (the scenery's dice come from the map's name)      --size=37   the test map's half-size
#   --backdrop=<kind>  other scenery on the test map
#   --cost             prints graphics card milliseconds at 1920 x 1080 beside "none" and "hellscape" instead
#   --count            prints triangles and build times on High and Low instead (this one works with --headless)
#   --eye=x,y,z --look=x,y,z --fov=70   a shot called "here"
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Backdrop = preload("res://scripts/backdrop.gd")
# name: [the eye, what it looks at, field of view]
const SHOTS := {
	"north": [Vector3(0, 1.7, 0), Vector3(0, 3.4, -40), 75.0],
	"east": [Vector3(0, 1.7, 0), Vector3(40, 3.4, 0), 75.0],
	"south": [Vector3(0, 1.7, 0), Vector3(0, 3.4, 40), 75.0],
	"west": [Vector3(0, 1.7, 0), Vector3(-40, 3.4, 0), 75.0],
	"edge": [Vector3(20, 1.7, 33), Vector3(30, 2.6, 80), 75.0],
	# (the starter map's own: --map=res://.ted_notes/running/ash_daylight_starter.json)
	"m_l3": [Vector3(-0.6, 2.6, 19.2), Vector3(1.6, 5.0, -3), 62.0],
	"m_tree": [Vector3(-5.5, 1.7, 6.5), Vector3(3, 4.2, -3), 80.0],
	"m_west": [Vector3(-31, 1.7, 9.5), Vector3(-14, 3.2, -8), 78.0],
	"m_east": [Vector3(29.5, 1.7, -13), Vector3(8, 4.0, 0), 78.0],
	"m_north": [Vector3(3, 1.7, -29), Vector3(-1, 4.0, 0), 78.0],
	"m_dark": [Vector3(-12, 1.7, -1.5), Vector3(-22, 5.0, -18), 80.0],
	"m_above": [Vector3(6, 50, 52), Vector3(0, 0, 3), 62.0],
	"above": [Vector3(0, 46, 60), Vector3(0, 0, -30), 75.0],
	"high": [Vector3(0, 120, 150), Vector3(0, 0, 0), 75.0],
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


func _test_map() -> Dictionary:
	var pieces := [{"type": "angel_spawn", "pos": [0, 0, 6]}, {"type": "demon_spawn", "pos": [0, 0, -6]}]
	# (props in the four directions, a few metres off, to read against the scenery)
	for k in 4:
		var d := Vector3(0, 0, -1).rotated(Vector3.UP, PI * 0.5 * k)
		var side := d.cross(Vector3.UP)
		var i := 0
		for p: String in ["barrel", "chair", "crate", "pumpkin"]:
			var at := d * (7.0 + i) + side * (i * 1.7 - 3.2)
			pieces.append({"type": "prop", "prop": p, "pos": [at.x, 0, at.z], "rot": [0, 30.0 * i, 0]})
			i += 1
	return {"format": 1, "name": str(args.get("name", "Ash test")), "author": "", "size": int(args.get("size", "37")), "ceiling": 20,
			"ground_color": "#6b625e", "wall_color": "#6b625e", "random_props": 0, "time": "day",
			"weather": "cloudy", "backdrop": str(args.get("backdrop", "ash_day")), "pieces": pieces}


func _go() -> void:
	if args.has("count"):
		_count()
		quit()
		return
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
	main.graphics.quality = 0 if str(args.get("shots", "")).contains(":low") else 2
	load("res://scripts/graphics.gd").quality = main.graphics.quality
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args["map"])) if args.has("map") else _test_map()
	var clean: Dictionary = MapData.clean(m)
	main.load_map(clean)
	graphics = main.graphics
	for p in clean["pieces"]:   # (the game only puts a map's props out when a round starts)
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
	cam = Camera3D.new()
	vp.add_child(cam)
	cam.current = true
	if args.has("cost"):
		await _cost(world)
	else:
		for s: String in str(args.get("shots", ",".join(SHOTS.keys()))).split(","):
			await _shot(s, str(clean["backdrop"]))
	OS.kill(OS.get_process_id())


func _shot(s: String, backdrop: String) -> void:
	var mods := s.split(":")
	graphics.set_time_of_day("night" if "night" in mods else "dusk" if "dusk" in mods else "day")
	var w := str(args.get("weather", "cloudy"))
	for k: String in MapData.WEATHERS:
		if k in mods:
			w = k
	graphics.set_weather(w)
	graphics.set_scenery_ash(backdrop == "ash_day" and not "plain" in mods)
	graphics.set_scenery_hell(backdrop == "hellscape")
	graphics.apply(0 if "low" in mods else 1 if "medium" in mods else 2)
	_aim(mods[0])
	for h in vp.find_children("Haze", "", true, false):   # (it looks at the fog twice a second: now)
		h._wait = 0.0
	for f in 40:
		await process_frame
	var path := "res://tools/previews/%s_%s.png" % [str(args.get("out", "ash")), s.replace(":", "_")]
	DirAccess.make_dir_recursive_absolute("res://tools/previews")
	vp.get_texture().get_image().save_png(path)
	print("saved %s at %d ms" % [path, Time.get_ticks_msec()])


func _v3(s: String) -> Vector3:
	var f := s.split_floats(",")
	return Vector3(f[0], f[1], f[2])


func _aim(s: String) -> void:
	cam.current = true
	var shot: Array
	if s.begins_with("fire") or s.begins_with("tower"):   # (from the middle, at the burning tower, or the k-th tower)
		var n: Node = vp.find_child("Backdrop", true, false)
		var at: Vector3 = n.get_meta("fire_tower_at", Vector3(40, 0, -30)) if s.begins_with("fire") else n.get_meta("tower_at")[int(s.trim_prefix("tower"))]
		var d := Vector3(at.x, 0, at.z).normalized()
		shot = [d * (0.0 if not s.ends_with("near") else 30.0) + Vector3(0, 1.7, 0), at + Vector3(0, 7, 0), 60.0]
	elif s == "l3":   # (the picture's own camera: low, a wide view, the horizon a little over half way down)
		var n: Node = vp.find_child("Backdrop", true, false)
		var at: Vector3 = n.get_meta("fire_tower_at", Vector3(40, 0, -30))
		var d := Vector3(at.x, 0, at.z).normalized().rotated(Vector3.UP, -0.42)
		shot = [Vector3(0, 1.7, 0), Vector3(0, 1.7, 0) + d * 40.0 + Vector3(0, 3.0, 0), 58.0]
	elif s == "here":
		shot = [_v3(args["eye"]), _v3(args["look"]), float(args.get("fov", "70"))]
	else:
		shot = SHOTS[s]
	cam.fov = shot[2]
	cam.position = shot[0]
	cam.look_at(shot[1])


func _count() -> void:
	for q in [2, 0]:
		load("res://scripts/graphics.gd").quality = q
		for half in [10.0, 37.0, 70.0]:
			for hole in [0.0, half + 1.5]:
				var t0 := Time.get_ticks_msec()
				var n: Node3D = Backdrop.make("ash_day", half, "Ash test", hole)
				var ms := Time.get_ticks_msec() - t0
				var total := 0
				var row := []
				for mi in n.find_children("*", "GeometryInstance3D", true, false):
					var tris := 0
					if mi is MultiMeshInstance3D:
						tris = mi.multimesh.mesh.get_faces().size() / 3 * mi.multimesh.instance_count
					else:
						tris = mi.mesh.get_faces().size() / 3
					total += tris
					row.append("%s %d" % [mi.name, tris])
				print("%s half %d hole %d: %d triangles, built in %d ms (%s)" % ["High" if q == 2 else "Low", half, hole, total, ms, ", ".join(row)])
				n.free()


# Milliseconds a frame on the graphics card: the test map with each scenery by turns, so a drifting clock speed
# doesn't lean on one of them.
func _cost(world: Node) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	world.find_child("Backdrop", true, false).free()
	for q in [2, 0]:
		graphics.apply(q)
		var sets := {}
		for k: String in ["none", "hellscape", "ash_day"]:
			sets[k] = Backdrop.make(k, 37.0, "Ash test", 0.0, Color("6b625e"))
			world.add_child(sets[k])
		for s: String in ["north", "east", "south", "west"]:
			cam.position = SHOTS[s][0]
			cam.look_at(SHOTS[s][1])
			cam.fov = SHOTS[s][2]
			var got := {}
			for turn in 9:
				var k: String = sets.keys()[turn % 3]
				for o: String in sets:
					sets[o].visible = o == k
				graphics.set_scenery_ash(k == "ash_day")
				graphics.set_scenery_hell(k == "hellscape")
				for f in 90:
					await process_frame
					if f > 30:
						got.get_or_add(k, []).append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
			var row := []
			for k: String in got:
				got[k].sort()
				row.append("%s %.3f" % [k, got[k][got[k].size() / 2]])
			print("%s %s: %s ms" % ["High" if q == 2 else "Low", s, ", ".join(row)])
		for k: String in sets:
			sets[k].free()
