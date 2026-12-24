# The built-in Lava Swamp, drawn by the real game (its own sky, weather and graphics settings) in a SubViewport at 1600 x 900. Run hidden:
#   tools\render_hidden.ps1 -s res://tools/swamp_map_view.gd '--' '--shots=front,above:low,stump_in' --out=swamp
#   a shot takes changes after it: front:night, front:fog, front:low.  --map=res://... another map;  --backdrop=hellscape
#   --at="name|eye x,y,z|looks at x,y,z|field of view;..."   shots of your own, to go in --shots like the others
#   --cost  what the whole view costs the graphics card with each backdrop instead (ms a frame, Low and High)
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const MAP := "res://maps/lava_swamp.json"
# name: [the eye, what it looks at, field of view]
static var SHOTS := {
	"front": [Vector3(-3.0, 1.75, 35.0), Vector3(0.6, 4.6, 0), 72.0],
	"left": [Vector3(-34.0, 2.1, -0.5), Vector3(0, 4.0, -2.0), 72.0],
	"right": [Vector3(35.0, 2.6, -10.5), Vector3(0, 3.6, 1), 75.0],
	"back": [Vector3(-8.5, 1.75, -35.0), Vector3(-1, 4.4, 0), 72.0],
	"out": [Vector3(26.0, 2.2, -29.0), Vector3(80, 7.0, -70), 75.0],
	"above": [Vector3(31, 27, 36), Vector3(-3, -3, -3), 75.0],
	"stump_in": [Vector3(0.5, 1.85, 2.7), Vector3(-0.5, 2.2, -3), 84.0],
	"stump_up": [Vector3(-2.0, 1.8, 1.2), Vector3(1.6, 3.2, -0.6), 90.0],
	"ledge": [Vector3(2.1, 5.3, 1.1), Vector3(16, 0.6, 8.5), 82.0],
	"skull": [Vector3(17.5, 1.75, 7.2), Vector3(26.5, 2.6, 13.5), 65.0],
	"cage": [Vector3(-13.6, 1.75, -1.4), Vector3(-26, 2.6, -4.4), 75.0],
}
var main: Node
var graphics: Node
var world: Node
var vp: SubViewport
var cam: Camera3D
var args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	for a: String in str(args.get("at", "")).split(";", false):
		var b := a.split("|")
		var e := b[1].split_floats(",")
		var t := b[2].split_floats(",")
		SHOTS[b[0]] = [Vector3(e[0], e[1], e[2]), Vector3(t[0], t[1], t[2]), float(b[3])]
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
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(args.get("map", MAP))))
	if args.has("backdrop"):
		m["backdrop"] = args["backdrop"]
	m = MapData.clean(m)
	await main.load_map(m)
	graphics = main.graphics
	for p in m["pieces"]:   # (the game only puts a map's props out when a round starts)
		if p["type"] == "prop":
			var v: Node3D = load("res://scripts/prop_library.gd").make_visual(p["prop"])
			v.position = MapData.vec(p["pos"])
			v.rotation = MapData.rot_rad(p)
			main.world_root.add_child(v)
	world = main.world_root
	for n: Node in [graphics, world]:
		n.reparent(vp)
	main.free()
	vp.disable_3d = false
	var look: Dictionary = graphics.SWAMP_LOOK if m["backdrop"] == "lava_swamp" else graphics.HELL_LOOK
	graphics.set_scenery_hell(m["backdrop"] in ["lava_swamp", "hellscape"], look)
	cam = Camera3D.new()
	cam.far = 1200.0
	vp.add_child(cam)
	cam.current = true
	if args.has("cost"):
		await _cost(m)
	else:
		for s: String in str(args.get("shots", ",".join(SHOTS.keys()))).split(","):
			await _shot(s, m)
	OS.kill(OS.get_process_id())


func _shot(s: String, m: Dictionary) -> void:
	var mods := s.split(":")
	graphics.set_time_of_day("night" if "night" in mods else "dusk" if "dusk" in mods else str(m["time"]))
	graphics.set_weather("rain" if "rain" in mods else "fog" if "fog" in mods else str(m["weather"]))
	graphics.apply(0 if "low" in mods else 1 if "medium" in mods else 2)
	var barrier := world.find_child("*Barrier*", true, false) as Node3D
	if barrier != null:   # (the shimmer on the walls near you, not part of the look)
		barrier.visible = not "nobar" in mods
	cam.current = true
	cam.fov = SHOTS[mods[0]][2]
	cam.position = SHOTS[mods[0]][0]
	cam.look_at(SHOTS[mods[0]][1])
	await create_timer(0.8, true, false, true).timeout   # (the haze takes the fog's colour twice a second)
	for f in 12:
		await process_frame
	var path := "%s_%s.png" % [str(args.get("out", "swamp")) if args.has("out") and str(args["out"]).contains("/") else "res://tools/previews/" + str(args.get("out", "swamp")), s.replace(":", "_")]
	vp.get_texture().get_image().save_png(path)
	print("saved %s" % path)


# Each backdrop by turns in the same map, so a drifting clock speed doesn't lean on one of them.
func _cost(m: Dictionary) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	var B = load("res://scripts/backdrop.gd")
	var old := world.find_child("Backdrop", true, false)
	if old != null:
		old.free()
	for q in [0, 2]:
		graphics.apply(q)
		var made := {}
		for k in ["none", "hellscape", "lava_swamp"]:
			var n: Node3D = B.make(k, float(m["size"]), str(m["name"]), float(m["size"]) + 1.5)
			world.add_child(n)
			made[k] = n
		for s: String in ["front", "out", "above"]:
			cam.fov = SHOTS[s][2]
			cam.position = SHOTS[s][0]
			cam.look_at(SHOTS[s][1])
			var mid := {}
			for turn in 9:
				var k: String = made.keys()[turn % 3]
				for o in made:
					made[o].visible = o == k
				for f in 70:
					await process_frame
					if f > 25:
						mid.get_or_add(k, []).append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
			var said := "%s %s:" % [["Low", "Medium", "High"][q], s]
			for k in mid:
				mid[k].sort()
				said += "  %s %.2f ms" % [k, mid[k][mid[k].size() / 2]]
			print(said)
		for k in made:
			made[k].free()
