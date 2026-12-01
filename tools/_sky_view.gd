# Scratch tool: the backdrop round an empty map, day or night. Run hidden:
#   tools/render_hidden.ps1 -s res://tools/_sky_view.gd '--' --kind=city --yaw=40 --dark --out=sky
extends SceneTree


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var vp := SubViewport.new()
	vp.size = Vector2i(1800, 900)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var dark := args.has("dark")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.9) if not dark else Color(0.16, 0.1, 0.24)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	env.environment.ambient_light_energy = 0.6 if not dark else 0.15
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.light_energy = 1.0 if not dark else 0.1
	vp.add_child(sun)
	vp.add_child(load("res://scripts/backdrop.gd").make(str(args.get("kind", "city")), 50.0, "Muffy's Town"))
	var cam := Camera3D.new()
	cam.fov = float(args.get("fov", "40"))
	cam.far = 800.0
	vp.add_child(cam)
	cam.current = true
	cam.position = Vector3(0, 12, 0)
	cam.rotation_degrees = Vector3(6, float(args.get("yaw", "30")), 0)
	for f in 20:
		await process_frame
	vp.get_texture().get_image().save_png("res://tools/previews/_s_%s.png" % str(args.get("out", "sky")))
	quit()
