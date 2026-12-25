# Pictures and cost of Ash Island and of its pieces one by one, in the map's own light (the real game builds the ground, the
# scenery and the sky). Run hidden:
#   tools\render_hidden.ps1 -s res://tools/ash_rework_view.gd '--' '--shots=eye1,eye2,above' --out=before
#   --map=res://maps/ash_island.json (that one if none)     --yard: a yard of single pieces instead (shots: YARD)
#   --look=N  the pieces' Appearance    --q=0..3  graphics quality    --from=x,y,z --at=x,y,z --fov=N: a shot of your own ("own")
#   --cost: graphics card and frame figures at each eye shot, beside --other=<another map file>
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const MapBarrier = preload("res://scripts/map_barrier.gd")
const FLOOR := "#5d5e66"
# shot -> [eye, looks at, field of view]
const MAP := {
	"eye1": [Vector3(-1.2, 1.7, 24.5), Vector3(1.6, 2.6, 0), 72.0],          # from the angels' start, up the south path to the tree
	"eye2": [Vector3(-5.6, 1.7, 7.6), Vector3(2.6, 3.0, -3), 72.0],          # the tree from close by
	"eye3": [Vector3(-3.6, 1.7, 15.4), Vector3(-13.0, 0.9, 20.5), 72.0],     # the west terrace's ledges, a mound
	"eye4": [Vector3(14.0, 1.7, 1.5), Vector3(20.5, 1.2, -5.5), 72.0],       # the east ledges
	"eye5": [Vector3(3.6, 1.7, -21.5), Vector3(15.5, 1.6, -16.5), 72.0],     # the steps behind the tree
	"eye6": [Vector3(-11.5, 1.7, 1.0), Vector3(-23, 2.6, -10.0), 72.0],      # west, to the Darkhouse
	"above": [Vector3(4, 78, 66), Vector3(0, 0, 6), 58.0],
	"flat": [Vector3(0, 325, 0), Vector3.ZERO, 15.0],
	"wing": [Vector3(-16, 11, 24), Vector3(4, 1, -4), 66.0],                 # a flying demon's
}
const YARD := {
	"tree": [Vector3(0.5, 1.9, 19.5), Vector3(0, 5.6, 0), 52.0],
	"tree_side": [Vector3(17.0, 2.4, 10.5), Vector3(0, 5.6, 0), 52.0],
	"tree_foot": [Vector3(3.6, 1.7, 7.0), Vector3(0.4, 1.7, 0), 62.0],
	"tree_trunk": [Vector3(-2.2, 2.0, 6.4), Vector3(-0.1, 4.6, 0), 60.0],
	"tree_top": [Vector3(-7, 14.0, 11), Vector3(0, 7.0, 0), 55.0],
	"tree_hollow": [Vector3(3.2, 1.6, 3.4), Vector3(0.6, 1.1, 0.4), 62.0],
	"mound_s": [Vector3(20.6, 1.7, 3.6), Vector3(20, 0.35, 0), 52.0],
	"mound_l": [Vector3(31.0, 2.0, 7.2), Vector3(30, 0.9, 0), 58.0],
	"mound_l2": [Vector3(35.4, 3.4, 5.2), Vector3(30, 0.8, 0), 58.0],
	"ledge_low": [Vector3(-18.0, 1.7, 5.2), Vector3(-20, 0.4, 0), 56.0],
	"ledge_mid": [Vector3(-18.0, 1.7, -5.6), Vector3(-20, 0.8, -12), 56.0],
	"ledge_high": [Vector3(-17.4, 1.7, -16.2), Vector3(-20, 1.6, -24), 58.0],
	"ledges_top": [Vector3(-15.0, 5.2, 5.5), Vector3(-20, 0.6, -4), 58.0],
	"pillar": [Vector3(20.6, 1.7, -14.4), Vector3(20, 3.9, -24), 56.0],
	"grass": [Vector3(20.3, 1.1, 12.9), Vector3(20, 0.15, 11), 46.0],
	"grass_eye": [Vector3(22.0, 1.7, 15.4), Vector3(22, 0.1, 11), 56.0],
	"strip": [Vector3(24.2, 1.1, 13.1), Vector3(24, 0.15, 11), 52.0],
	"ground": [Vector3(4, 1.7, 28), Vector3(4, 0, 22), 62.0],
	"ground_low": [Vector3(0.5, 0.7, 26), Vector3(4, 0, 21), 62.0],
}

var args := {}
var vp: SubViewport
var cam: Camera3D
var worlds := []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	_go.call_deferred()
	create_timer(float(args.get("most", "230"))).timeout.connect(func(): print("gave up"); OS.kill(OS.get_process_id()))


func _go() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(1920, 1080) if args.has("cost") else Vector2i(1600, 900)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	var main: Node = load("res://main.tscn").instantiate()
	vp.add_child(main)
	while main.graphics == null or main.world_root == null:
		await process_frame
	var q := int(args.get("q", "2"))
	var graphics: Node = main.graphics
	graphics.quality = q
	load("res://scripts/graphics.gd").quality = q
	var maps := [_yard() if args.has("yard") else MapData.from_text(FileAccess.get_file_as_string(str(args.get("map", "res://maps/ash_island.json"))))]
	if args.has("other"):
		maps.append(MapData.from_text(FileAccess.get_file_as_string(args["other"])))
	for clean: Dictionary in maps:
		var t0 := Time.get_ticks_msec()
		main.load_map(clean)
		print("built %s in %d ms" % [clean["name"], Time.get_ticks_msec() - t0])
		for p in clean["pieces"]:   # (the game only puts a map's props out when a round starts)
			if p["type"] == "prop":
				var v: Node3D = load("res://scripts/prop_library.gd").make_visual(p["prop"])
				v.position = MapData.vec(p["pos"])
				v.rotation = MapData.rot_rad(p)
				main.world_root.add_child(v)
		worlds.append(main.world_root)
		main.world_root.reparent(vp)
		main.world_root = null
	graphics.reparent(vp)
	main.free()
	vp.disable_3d = false   # (the game turns 3D off behind its menus)
	graphics.set_time_of_day(str(args.get("time", "day")))
	graphics.set_weather("cloudy")
	graphics.set_scenery_ash(true)
	graphics.apply(q)
	cam = Camera3D.new()
	vp.add_child(cam)
	cam.current = true
	for w in worlds:
		var b: Node = w.find_child("MapBarrier", true, false)
		if b != null:
			MapBarrier.set_focus(b, null)
	if args.has("cost"):
		await _cost(graphics)
	else:
		await _shots()
	OS.kill(OS.get_process_id())


func _yard() -> Dictionary:
	var look := int(args.get("look", "0"))
	var pcs := [{"type": "angel_spawn", "pos": [0, 0.1, 38]}, {"type": "demon_spawn", "pos": [0, 0.1, -38]}]
	for g: Array in [["crazy", -0.07, FLOOR, [84, 84], [0, 0]], ["lava_pool", -0.04, "#ffffff", [16, 9], [4, 22]], ["lava_flags", 0.0, "#ffffff", [9, 6], [6, 22]]]:
		pcs.append({"type": "ground", "look": GroundBlock.KINDS.keys().find(g[0]), "pos": [g[4][0], g[1], g[4][1]], "size": [g[3][0], 0.1, g[3][1]], "color": g[2]})
	for b: Array in [["stone_tree", 0, 0], ["slab_mound_small", 20, 0], ["slab_mound_large", 30, 0], ["slab_ledge_low", -20, 0], ["slab_ledge_mid", -20, -12],
			["slab_ledge_high", -20, -24], ["stone_pillar_leaning", 20, -24], ["flame_grass", 20, 11], ["flame_grass_strip", 24, 11]] + _extra():
		pcs.append({"type": "building", "kind": b[0], "look": look, "pos": [b[1], 0.0 if not str(b[0]).begins_with("flame") else 0.03, b[2]], "rot": [0, 0, 0]})
		if b.size() > 3:
			pcs[-1].merge({"look": int(b[3]), "rot": [b[4], b[5], b[6]], "pos": [b[1], b[7], b[2]], "size": [b[8], b[8], b[8]]}, true)
	return MapData.clean({"format": 1, "name": "Yard", "author": "", "size": 42, "ground_color": "#6b625e", "wall_color": "#7d726c", "time": "day", "weather": "cloudy", "backdrop": "ash_day", "pieces": pcs})


# --extra=kind:x:z,kind:x:z:look:rx:ry:rz:y:scale  more pieces in the yard
func _extra() -> Array:
	var out := []
	for e in str(args.get("extra", "")).split(",", false):
		var k := e.split(":")
		var one := [k[0]]
		for i in range(1, k.size()):
			one.append(float(k[i]))
		if k.size() > 3:
			for d: float in [0.0, 0.0, 0.0, 0.0, 0.0, 1.0].slice(k.size() - 3):
				one.append(d)
		out.append(one)
	return out


func _shots() -> void:
	var all: Dictionary = YARD if args.has("yard") else MAP
	var names: PackedStringArray = str(args.get("shots", ",".join(all.keys()))).split(",")
	var env: Environment = vp.find_world_3d().environment
	DirAccess.make_dir_recursive_absolute("res://tools/previews")
	for s in names:
		var dens := env.fog_density
		var volumetric := env.volumetric_fog_enabled
		var shot: Array
		if s.begins_with("own"):   # (own1..: --from1=... --at1=...)
			var i := s.trim_prefix("own")
			shot = [_v(args["from" + i]), _v(args["at" + i]), float(args.get("fov" + i, "60"))]
		else:
			shot = all[s]
		if s in ["above", "flat"]:
			env.fog_density = dens * (0.35 if s == "above" else 0.02)
			env.volumetric_fog_enabled = volumetric and s == "above"
			cam.far = 700.0
		cam.fov = shot[2]
		cam.position = shot[0]
		if s == "flat":
			cam.rotation = Vector3(-PI * 0.5, 0, 0)
		else:
			cam.look_at(shot[1])
		for h in vp.find_children("Haze", "", true, false):
			h._wait = 0.0
		for f in 30:
			await process_frame
		env.fog_density = dens
		env.volumetric_fog_enabled = volumetric
		vp.get_texture().get_image().save_png("res://tools/previews/%s_%s.png" % [str(args.get("out", "ash")), s])
		print("saved %s: %d triangles, %d draw calls" % [s, RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
				RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)])


func _v(s: String) -> Vector3:
	var p := s.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))


# By turns, so a drifting clock speed doesn't lean on one of them. One map only: just its own figures.
func _cost(graphics: Node) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for q: int in [2, 1, 0]:
		graphics.apply(q)
		var sum := [0.0, 0.0]
		var said := ["", ""]
		for s in ["eye1", "eye2", "eye3", "eye4", "eye5", "eye6"]:
			cam.fov = MAP[s][2]
			cam.position = MAP[s][0]
			cam.look_at(MAP[s][1])
			var got := [[], []]
			var info := ["", ""]
			for turn in 3 * worlds.size():
				var k := turn % worlds.size()
				for j in worlds.size():
					worlds[j].visible = j == k
				for f in 45:
					await process_frame
					if f > 15:
						got[k].append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				var a: int = RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
				var b: int = RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
				var c: int = RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
				var d: int = RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
				info[k] = "%dk+%dk tris, %d+%d draws" % [a / 1000, c / 1000, b, d]
			for k in worlds.size():
				got[k].sort()
				var ms: float = got[k][got[k].size() / 2]
				sum[k] += ms
				said[k] += "%s %.3f ms %s; " % [s, ms, info[k]]
		for k in worlds.size():
			print("q%d map%d, all six: %.3f ms | %s" % [q, k, sum[k] / 6.0, said[k]])
