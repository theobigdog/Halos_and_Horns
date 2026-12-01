# Scratch tool: the Demon Den's skulls (scripts/den_skull.gd) on their own, in daylight, on mid-grey (Nov 30).
#   tools/render_hidden.ps1 -s res://tools/_skull_view.gd '--' --view=sheet --out=skull_sheet
# writes tools/previews/_s_<out>.png and prints each variant's triangles and how far on_surface() is off its mesh.
#   --view=sheet (every variant from the front, and three-quarter under it) | front | quarter | side | back |
#          below | top | teeth (close on one variant's teeth) | one (a single variant, --yaw= --pitch= degrees)
#   --edges (list variant --v's bone edges that only one triangle uses)
#   --v=N (the variant for teeth / one / turn)   '--look=x,y,z' (what the camera centres on)   --dist=metres (the picture's height)   --red (the Den's dim red light instead of daylight)
extends SceneTree

const DenSkull = preload("res://scripts/den_skull.gd")

const NAMES := ["0  whole, with jaw", "1  heavy, teeth lost", "2  no jaw", "3  no jaw, broken", "4  jaw agape, broken"]


func _initialize() -> void:
	_go.call_deferred()


func _mesh(v: int, xf: Transform3D) -> MeshInstance3D:
	var K = load("res://scripts/demon_den.gd")
	var k := {}
	DenSkull.skull(k, xf, 1.0, v)
	var mesh := ArrayMesh.new()
	var names: Array = k.keys()
	names.sort()
	for m: String in names:
		var st: SurfaceTool = k[m]
		st.index()
		st.generate_normals()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, K.part_material(m, false))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	return mi


# The nearest a triangle soup comes to p.
func _nearest(tris: PackedVector3Array, p: Vector3) -> float:
	var best := 1e9
	for i in range(0, tris.size(), 3):
		var a := tris[i]
		var b := tris[i + 1]
		var c := tris[i + 2]
		var n := (b - a).cross(c - a)
		if n.length() < 1e-12:
			continue
		n = n.normalized()
		var q := p - n * (p - a).dot(n)
		var inside := (b - a).cross(q - a).dot(n) >= 0.0 and (c - b).cross(q - b).dot(n) >= 0.0 and (a - c).cross(q - c).dot(n) >= 0.0
		var d := 1e9
		if inside:
			d = absf((p - a).dot(n))
		else:
			for e: Array in [[a, b], [b, c], [c, a]]:
				var e0: Vector3 = e[0]
				var e1: Vector3 = e[1]
				var t := clampf((p - e0).dot(e1 - e0) / (e1 - e0).length_squared(), 0.0, 1.0)
				d = minf(d, p.distance_to(e0.lerp(e1, t)))
		best = minf(best, d)
	return best


func _numbers(args_v: String) -> void:
	for v in DenSkull.VARIANTS:
		var k := {}
		DenSkull.skull(k, Transform3D(), 1.0, v)
		var total := 0
		var parts := ""
		var bone := PackedVector3Array()
		var lo := Vector3.ONE * 9.0
		var hi := -lo
		for m: String in k:
			var arr: Array = (k[m] as SurfaceTool).commit_to_arrays()
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			total += verts.size() / 3
			parts += " %s %d" % [m, verts.size() / 3]
			if m == "bone":
				bone = verts
			for p in verts:
				lo = lo.min(p)
				hi = hi.max(p)
		# on_surface against the mesh as drawn: about 200 directions over the upper half and the back
		var worst := 0.0
		var count := 0
		for i in 400:
			var y := 1.0 - 2.0 * (i + 0.5) / 400.0
			var r := sqrt(1.0 - y * y)
			var a := i * 2.399963
			var d := Vector3(cos(a) * r, y, sin(a) * r)
			if d.y < 0.0 and d.z > -0.5:
				continue
			if d.y < -0.3:
				continue
			count += 1
			worst = maxf(worst, _nearest(bone, DenSkull.on_surface(d, v)))
		if "--edges" in OS.get_cmdline_user_args():   # bone edges only one triangle uses (loose ends: fine if buried)
			var seen := {}
			for i in range(0, bone.size(), 3):
				for e in 3:
					var p := (bone[i + e] * 10000.0).round() / 10.0
					var q := (bone[i + (e + 1) % 3] * 10000.0).round() / 10.0
					var key := [p, q] if str(p) < str(q) else [q, p]
					seen[key] = int(seen.get(key, 0)) + 1
			for key: Array in seen:
				if seen[key] == 1 and v == int(args_v):
					print("   loose edge ", key)
		var low := DenSkull.on_surface(Vector3.DOWN, v).y
		print("variant %d: %d triangles (%s ), size %s mm, lowest %.1f mm (on_surface DOWN %.1f), on_surface off the mesh by at most %.3f mm over %d directions %s" % [
				v, total, parts, str(((hi - lo) * 1000.0).snapped(Vector3.ONE * 0.1)), lo.y * 1000.0, low * 1000.0, worst * 1000.0, count, str(DenSkull.report(v)["warn"])])


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	_numbers(str(args.get("v", "0")))
	var view := str(args.get("view", "sheet"))
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 1000) if view in ["sheet", "teeth", "one"] else Vector2i(2000, 600)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var red := args.has("red")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.42, 0.42, 0.44) if not red else Color(0.03, 0.02, 0.02)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.87, 0.9) if not red else Color(0.5, 0.2, 0.15)
	env.environment.ambient_light_energy = 0.5 if not red else 0.25
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 28, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.1 if not red else 0.0
	root.add_child(sun)
	if red:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0.6, 0.7, 1.0)
		lamp.light_color = Color(1.0, 0.3, 0.15)
		lamp.light_energy = 2.0
		lamp.omni_range = 5.0
		root.add_child(lamp)

	var one := int(args.get("v", "0"))
	var gap := 0.27
	var n := DenSkull.VARIANTS
	var dist := 0.9
	var look := Vector3(0, -0.01, 0)
	var turns := {"front": Vector2(0, 0), "quarter": Vector2(-38, 0), "side": Vector2(-90, 0), "back": Vector2(180, 0),
			"below": Vector2(-20, -62), "top": Vector2(0, 75)}
	if view == "sheet":
		for row in 2:
			for v in n:
				var bas := Basis(Vector3.UP, deg_to_rad(-38.0 * row))
				var at := Vector3((v - (n - 1) * 0.5) * gap, 0.15 - 0.3 * row, 0)
				root.add_child(_mesh(v, Transform3D(bas, at)))
				if row == 0:
					var lb := Label3D.new()
					lb.text = NAMES[v]
					lb.pixel_size = 0.0005
					lb.font_size = 40
					lb.outline_size = 8
					lb.position = at + Vector3(0, 0.135, 0)
					root.add_child(lb)
		dist = 0.95
		look = Vector3(0, 0.01, 0)
	elif view == "turn":   # one variant: front, three-quarter, side, back, from below
		var ts := [Vector2(0, 0), Vector2(-38, 0), Vector2(-90, 0), Vector2(150, 0), Vector2(-25, -60)]
		for i in ts.size():
			var bas := Basis(Vector3.RIGHT, deg_to_rad(ts[i].y)) * Basis(Vector3.UP, deg_to_rad(ts[i].x))
			root.add_child(_mesh(one, Transform3D(bas, Vector3((i - 2) * 0.25, 0, 0))))
		dist = 0.38
	elif view == "teeth" or view == "one":
		var yaw := float(args.get("yaw", "-25" if view == "teeth" else "0"))
		var pitch := float(args.get("pitch", "0"))
		var bas := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(pitch))
		root.add_child(_mesh(one, Transform3D(bas, Vector3.ZERO)))
		dist = 0.16 if view == "teeth" else 0.3
		look = Vector3(0, -0.072, 0) if view == "teeth" else Vector3(0, -0.01, 0)
	else:
		var tv: Vector2 = turns.get(view, Vector2.ZERO)
		var bas := Basis(Vector3.RIGHT, deg_to_rad(tv.y)) * Basis(Vector3.UP, deg_to_rad(tv.x))
		for v in n:
			root.add_child(_mesh(v, Transform3D(bas, Vector3((v - (n - 1) * 0.5) * gap, 0, 0))))
		dist = 0.41
	dist = float(args.get("dist", str(dist)))
	if args.has("look"):
		var lp: PackedStringArray = str(args["look"]).split(",")
		look = Vector3(float(lp[0]), float(lp[1]), float(lp[2]))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL   # (no perspective: the ones at the ends of a row are seen square on too)
	cam.size = dist
	cam.near = 0.02
	root.add_child(cam)
	cam.current = true
	cam.position = look + Vector3(0, 0.0, 2.0)
	cam.look_at(look)
	for f in int(args.get("wait", "30")):
		await process_frame
	var name := str(args.get("out", "skull_" + view))
	vp.get_texture().get_image().save_png("res://tools/previews/_s_%s.png" % name)
	print("skull view %s" % name)
	quit()
