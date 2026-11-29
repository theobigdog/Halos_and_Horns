# Looks a set of models over at their real sizes with a straight-on (orthographic) camera: side, front, back and
# top views for checking proportions, or a three-quarter view. One row, everything standing on one line.
#   tools/render_hidden.ps1 -s res://tools/veh_view.gd '--' --ids=city/car_sedan,city/car_taxi --view=side --out=veh_side
#   --view=side | side2 (the other side) | front | back | top | q (three-quarter, from the front) | q2 (from behind)
#   --gap=0.6   metres between them       --cols=5     how many to a row       --w=1920 --h=1080
#   --style=N   a vehicle's preset paint  --lights     with Models.car_lights added
# writes tools/previews/_s_<out>.png and prints each model's size and triangle count.
extends SceneTree

const Models = preload("res://scripts/models.gd")


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var ids: PackedStringArray = str(args.get("ids", "city/car_sedan")).split(",", false)
	var view := str(args.get("view", "side"))
	var gap := float(args.get("gap", "0.6"))
	var cols := int(args.get("cols", "5"))
	var vp := SubViewport.new()
	vp.size = Vector2i(int(args.get("w", "1920")), int(args.get("h", "1080")))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.8, 0.82, 0.85)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	root.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.62, 0.64, 0.66)
	floor_mi.material_override = fm
	floor_mi.position.y = -0.005
	root.add_child(floor_mi)
	# which way the camera looks, and so which way the row runs
	var dir := Vector3(1, 0, 0)
	match view:
		"side2": dir = Vector3(-1, 0, 0)
		"front": dir = Vector3(0, 0, 1)
		"back": dir = Vector3(0, 0, -1)
		"top": dir = Vector3(0, 1, 0.0001)
		"q": dir = Vector3(0.75, 0.42, 1.0).normalized()
		"q2": dir = Vector3(-0.75, 0.42, -1.0).normalized()
		"q3": dir = Vector3(-0.75, 0.42, 1.0).normalized()
		"q4": dir = Vector3(0.75, 0.42, -1.0).normalized()
	var along := Vector3(0, 0, 1) if absf(dir.z) < 0.5 or view.begins_with("q") else Vector3(1, 0, 0)
	if view == "top":
		along = Vector3(1, 0, 0)
	if view.begins_with("q"):
		along = Vector3(dir.z, 0, -dir.x).normalized()
	var back := Vector3(0, 0, 0)
	if view == "top" or view.begins_with("q"):
		back = (Vector3(0, 0, 1) if view == "top" else Vector3(dir.x, 0, dir.z).normalized())
	sun.rotation_degrees = Vector3(-48, rad_to_deg(atan2(dir.x, dir.z)) + 28.0, 0)
	var at := 0.0
	var row := 0
	var box := AABB()
	var first := true
	var row_deep := 0.0
	for i in ids.size():
		var id := ids[i]
		Models.set_style({"style": int(args.get("style", "0"))})
		var made: Node3D = Models.instance(id)
		Models.set_style({})
		var b := AABB()
		var got := false
		var tris := 0
		for c in made.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = c
			if mi.mesh == null or mi.mesh.get_surface_count() == 0:
				continue
			var xf := Transform3D.IDENTITY
			var up: Node = mi
			while up != null and up != made:
				xf = (up as Node3D).transform * xf
				up = up.get_parent()
			var mb: AABB = xf * mi.mesh.get_aabb()
			b = mb if not got else b.merge(mb)
			got = true
			tris += mi.mesh.get_faces().size() / 3
		print("%s: %.2f wide x %.2f tall x %.2f long, %d triangles, %d meshes" % [id, b.size.x, b.size.y, b.size.z, tris,
				made.find_children("*", "MeshInstance3D", true, false).size()])
		var w := absf(b.size.dot(along.abs()))
		if i > 0 and i % cols == 0:
			row += 1
			at = 0.0
		var deep := maxf(b.size.x, b.size.z) * 1.6 + 1.0
		made.position = along * (at + w * 0.5) - back * (row * (10.0 if view == "top" else 9.0)) + Vector3(0, -row * (0.0 if back != Vector3.ZERO else 4.2), 0)
		if back == Vector3.ZERO and row > 0:
			var shelf := MeshInstance3D.new()   # (a floor under each further row of a straight-on view)
			var sp := PlaneMesh.new()
			sp.size = Vector2(60, 60)
			shelf.mesh = sp
			shelf.material_override = fm
			shelf.position = Vector3(0, -row * 4.2 - 0.005, 0) + along * 10.0
			root.add_child(shelf)
		row_deep = maxf(row_deep, deep)
		at += w + gap
		if args.has("lights") and Models.is_car(id):
			made.add_child(Models.car_lights(id))
		root.add_child(made)
		var wb: AABB = Transform3D(Basis(), made.position) * b
		box = wb if first else box.merge(wb)
		first = false
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(cam)
	cam.current = true
	var mid := box.get_center()
	cam.position = mid + dir * 60.0
	cam.look_at(mid, Vector3.UP if absf(dir.y) < 0.9 else Vector3(0, 0, -1))
	# fit: the box's corners seen by the camera
	var half := Vector2.ZERO
	for k in 8:
		var corner: Vector3 = box.get_endpoint(k)
		var local: Vector3 = cam.global_transform.affine_inverse() * corner
		half.x = maxf(half.x, absf(local.x))
		half.y = maxf(half.y, absf(local.y))
	var aspect := float(vp.size.x) / float(vp.size.y)
	cam.size = maxf(half.y * 2.0, half.x * 2.0 / aspect) * 1.06
	cam.far = 200.0
	for f in 30:
		await process_frame
	var name := str(args.get("out", "veh_view"))
	vp.get_texture().get_image().save_png("res://tools/previews/_s_%s.png" % name)
	print("view %s (%s): %d models, %.3f m across the picture" % [name, view, ids.size(), cam.size * aspect])
	quit()
