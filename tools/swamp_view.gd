# Scratch tool: the lava swamp's pieces, one at a time, in neutral daylight on a grey floor (with a 1.8 m post for scale).
#   tools/render_hidden.ps1 -s res://tools/swamp_view.gd '--' --shots=raw:bone_rib,piece:bone_skull:2,...  [--cell=900x700] [--low]
# raw:NAME          tools/previews/swamp_raw/NAME.bin as sculpted, plain vertex colours
# piece:KIND:LOOK   the finished piece (scripts/swamp_pieces.gd)
# each shot draws a front, three-quarter, side and back (or --cam=x,y,z,tx,ty,tz,fov for one of your own)
# and writes tools/previews/_sw_<name>.png (a 2 x 2 sheet, or one picture with --cam).
extends SceneTree

const RAW := "res://tools/previews/swamp_raw/"


func _initialize() -> void:
	_go.call_deferred()


static func raw_mesh(name: String) -> ArrayMesh:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAW + name + ".json"))
	var f := FileAccess.open(RAW + name + ".bin", FileAccess.READ)
	var n := int(j["verts"])
	var pos := f.get_buffer(n * 12).to_vector3_array()
	var nor := f.get_buffer(n * 12).to_vector3_array()
	var col := f.get_buffer(n * 16).to_color_array()
	var par := f.get_buffer(n * 16).to_float32_array()
	var idx := f.get_buffer(int(j["tris"]) * 12).to_int32_array()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pos
	a[Mesh.ARRAY_NORMAL] = nor
	a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_CUSTOM0] = par
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if args.has("low"):
		load("res://scripts/graphics.gd").quality = 0
	var cs: PackedStringArray = str(args.get("cell", "900x700")).split("x")
	var cell := Vector2i(int(cs[0]), int(cs[1]))
	var vp := SubViewport.new()
	vp.size = cell
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.57, 0.6)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.82, 0.9)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = not args.has("low")
	env.glow_enabled = true
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	root.add_child(sun)
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	floor_.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.36, 0.37, 0.38)
	floor_.material_override = fm
	root.add_child(floor_)
	var post := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.height = 1.8
	cap.radius = 0.3
	post.mesh = cap
	var pmm := StandardMaterial3D.new()
	pmm.albedo_color = Color(0.2, 0.45, 0.8)
	post.material_override = pmm
	root.add_child(post)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.current = true
	for s: String in str(args.get("shots", "")).split(",", false):
		var b := s.split(":")
		var holder := Node3D.new()
		root.add_child(holder)
		var box := AABB()
		if b[0] == "raw":
			var mi := MeshInstance3D.new()
			mi.mesh = raw_mesh(b[1])
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.roughness = 0.9
			m.metallic_specular = 0.2
			mi.material_override = m
			holder.add_child(mi)
			box = mi.mesh.get_aabb()
		else:
			var node: Node3D = load("res://scripts/hollow_buildings.gd").make(b[1], int(b[2]) if b.size() > 2 else 0)
			holder.add_child(node)
			var first := true
			for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh == null:
					continue
				var bb := holder.global_transform.affine_inverse() * mi.global_transform * mi.mesh.get_aabb()
				box = bb if first else box.merge(bb)
				first = false
		print("%s box %s %s" % [s, box.position, box.size])
		var c := box.get_center()
		var r := box.size.length() * 0.5
		post.position = Vector3(box.position.x - 0.8, 0.9, box.end.z * 0.6)
		var views := []
		if args.has("cam"):
			var v := PackedFloat32Array()
			for x in str(args["cam"]).split(","):
				v.append(float(x))
			views = [[Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]), v[6]]]
		else:
			for dir: Vector3 in [Vector3(0, 0.12, 1), Vector3(0.75, 0.35, 0.75), Vector3(1, 0.12, 0), Vector3(-0.6, 0.5, -0.8)]:
				views.append([c + dir.normalized() * r * 2.75, c, 40.0])
		var sheet := Image.create(cell.x * (2 if views.size() > 1 else 1), cell.y * (2 if views.size() > 1 else 1), false, Image.FORMAT_RGB8)
		for i in views.size():
			cam.fov = views[i][2]
			cam.look_at_from_position(views[i][0], views[i][1], Vector3.UP)
			for k in (12 if i == 0 else 5):
				await process_frame
			await RenderingServer.frame_post_draw
			var im := vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i((i % 2) * cell.x, (i / 2) * cell.y))
		var out := "res://tools/previews/_sw_%s%s.png" % [b[1] + ("" if b[0] == "raw" else "_p" + (b[2] if b.size() > 2 else "0")), str(args.get("tag", ""))]
		sheet.save_png(out)
		holder.queue_free()
		await process_frame
	quit()
