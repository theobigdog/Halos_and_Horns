# Ground blocks bent over the hills (drape.gd, Ted, Dec 2), to look over. Run it hidden:
#   tools/render_hidden.ps1 -s res://tools/_drape_view.gd '--' --shot=0 --out=drape0
# Lays the ground blocks of a saved map (--map=battleground, from the game's own maps folder) on --biome land
# (--seed), or on the map's own land with --own; --rigid shows them as before (flat slabs moved by the ground under their middle);
# --pos=x,y,z --at=x,y,z for any view (y over the land there). Writes tools/previews/_s_<out>.png.
extends SceneTree

const Terrain = preload("res://scripts/terrain.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const Drape = preload("res://scripts/drape.gd")
const MapData = preload("res://scripts/map_data.gd")


func _initialize() -> void:
	_go.call_deferred()


func _v(s: String) -> Vector3:
	var a := s.split(",")
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	load("res://scripts/models.gd").grime_material()
	RenderingServer.global_shader_parameter_set("snow_cover", 0.0)
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 900)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 140, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	root.add_child(sun)
	var mp := str(args.get("map", "battleground"))
	var path := mp if mp.contains("/") else OS.get_environment("APPDATA") + "/Godot/app_userdata/Halos & Horns/maps/%s.json" % mp   # (or a whole path)
	var m: Dictionary = MapData.clean(JSON.parse_string(FileAccess.get_file_as_string(path)))
	var half := float(m["size"])
	var own: bool = args.has("own") and not (m.get("terrain", {}) as Dictionary).is_empty()
	var t: Dictionary = m["terrain"] if own else Terrain.generate(str(args.get("biome", "highlands")), half, int(args.get("seed", "5")))
	var h := Terrain.unpack(t)
	root.add_child(Terrain.make(t))
	var ms := 0
	for p in m["pieces"]:
		if p["type"] != "ground":
			continue
		var pos := MapData.vec(p["pos"])
		if not own:
			pos.y += Terrain.height_at(t, h, pos.x, pos.z)   # (as Creative's land picker moves it)
		var gb := GroundBlock.from_piece(p)
		gb.position = pos
		gb.rotation = MapData.rot_rad(p)
		var t0 := Time.get_ticks_msec()
		if not args.has("rigid"):
			Drape.ground(gb, gb.transform, t)
		ms += Time.get_ticks_msec() - t0
		root.add_child(gb)
	print("bent in %d ms" % ms)
	var cam := Camera3D.new()
	cam.fov = float(args.get("fov", "60"))
	cam.far = 500
	root.add_child(cam)
	cam.current = true
	var shot := int(args.get("shot", "0"))
	if args.has("pos"):
		var cp := _v(args["pos"])
		var ca := _v(args.get("at", "0,0,0"))
		cp.y += Terrain.height_at(t, h, cp.x, cp.z)   # (heights are over the land)
		ca.y += Terrain.height_at(t, h, ca.x, ca.z)
		cam.position = cp
		cam.look_at(ca)
	elif shot == 0:
		cam.position = Vector3(-half * 0.9, half * 1.1, half * 1.3)
		cam.look_at(Vector3(0, 0, -half * 0.2))
	elif shot == 1:
		cam.position = Vector3(half * 1.2, half * 0.9, -half * 0.3)
		cam.look_at(Vector3(0, 0, -half * 0.2))
	else:
		var gy := Terrain.height_at(t, h, half * 0.5, half * 0.6)
		cam.position = Vector3(half * 0.5, gy + 1.8, half * 0.6)
		cam.look_at(Vector3(0.0, gy, -half * 0.3))
	for f in 30:
		await process_frame
	var name := str(args.get("out", "drape"))
	vp.get_texture().get_image().save_png("res://tools/previews/_s_%s.png" % name)
	print("drape %s" % name)
	quit()
