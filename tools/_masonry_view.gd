# Scratch tool: every wall of scripts/refined_masonry.gd on one sheet, with triangle counts and how each one's size
# compares with the catalog's. Run hidden: tools/render_hidden.ps1 -s res://tools/_masonry_view.gd '--' --out=mas
#   --only=a,b   just those    --yaw=0.5
extends SceneTree


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var M = load("res://scripts/refined_masonry.gd")
	var Models = load("res://scripts/models.gd")
	if args.has("stonework"):
		M = load("res://scripts/refined_stonework.gd")
	var ids: Array = M.BUILDERS.keys()
	if args.has("only"):
		ids = Array(str(args["only"]).split(",")).map(func(n): return "dungeon/" + n)
	elif args.has("from"):
		ids = ids.slice(int(args["from"]), int(args["from"]) + 24)
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1200)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.72, 0.75, 0.8)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	env.environment.ambient_light_energy = 0.6
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	sun.shadow_enabled = true
	vp.add_child(sun)
	var cols := 6 if ids.size() > 4 else 2
	if args.has("close"):
		cols = 3
	for i in ids.size():
		var n := Node3D.new()
		M._piece(n, ids[i])
		vp.add_child(n)
		n.position = Vector3((i % cols - (cols - 1) * 0.5) * float(args.get("gap", "3.4" if args.has("close") else "4.4")), 0, (i / cols) * 4.6)
		n.rotation.y = float(args.get("yaw", "0.45"))
		var tris := 0
		var box := AABB()
		for c in n.get_children():
			tris += (c as MeshInstance3D).mesh.get_faces().size() / 3
			box = (c as MeshInstance3D).mesh.get_aabb() if box.size == Vector3.ZERO else box.merge((c as MeshInstance3D).mesh.get_aabb())
		var want: Vector3 = Models.size(ids[i])
		print("%s: %d tris, size %s, catalog %s%s" % [ids[i], tris, box.size.snappedf(0.01), want.snappedf(0.01), "" if (box.size - want).abs().x < 0.06 and (box.size - want).abs().y < 0.06 and (box.size - want).abs().z < 0.08 else "   <-- differs"])
	var cam := Camera3D.new()
	cam.fov = 40
	vp.add_child(cam)
	cam.current = true
	var rows := (ids.size() + cols - 1) / cols
	cam.position = Vector3(0, 7.0 + rows * 3.0, rows * 4.6 + 13.0) if ids.size() > 4 else Vector3(0, 2.6, rows * 4.6 + 4.0)
	cam.look_at(Vector3(0, 1.0, (rows - 1) * 2.1))
	if args.has("close"):   # (two or three in a row side by side, close up)
		cam.position = Vector3(0, float(args.get("eye", "2.0")), float(args.get("dist", "7.8")))
		cam.fov = 52
		cam.look_at(Vector3(0, 1.45, 0))
	if args.has("pos"):   # (--pos=x,y,z --at=x,y,z --fov=n: a camera of your own)
		var pv := Array(str(args["pos"]).split(",")).map(func(s): return float(s))
		var av := Array(str(args.get("at", "0,1,0")).split(",")).map(func(s): return float(s))
		cam.position = Vector3(pv[0], pv[1], pv[2])
		cam.fov = float(args.get("fov", "40"))
		cam.look_at(Vector3(av[0], av[1], av[2]))
	for f in 20:
		await process_frame
	vp.get_texture().get_image().save_png("res://tools/previews/_s_%s.png" % str(args.get("out", "mas")))
	quit()
