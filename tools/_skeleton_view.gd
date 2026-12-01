# Scratch tool: looks over den_skeleton.gd's three pieces on their own, in daylight (Nov 30). Run hidden:
#   tools/render_hidden.ps1 -s res://tools/_skeleton_view.gd '--' --out=skel --sheets=abc
# writes tools/previews/_s_<out>_<sheet>.png, four views a sheet (see SHEETS), and prints the triangle counts.
#   '--pos=x,y,z' '--at=x,y,z' --fov=30   one picture from there instead (tools/previews/_s_<out>.png)
# The cage is at the origin as DemonDen draws it (stand-in iron), the maiden's arm in a space at x = 6, the
# floor bones on a floor at y = 0 where the throne would be.
extends SceneTree

const DenSkeleton = preload("res://scripts/den_skeleton.gd")
const DenSkull = preload("res://scripts/den_skull.gd")

# [camera, looking at, fov]
const SHEETS := {
	"a": [
		[Vector3(0, 2.4, 2.9), Vector3(0, 2.32, 0), 30],        # the cage from the front
		[Vector3(0.6, 1.6, 2.7), Vector3(0, 2.35, 0), 32],      # ...as a player sees it
		[Vector3(2.9, 2.4, 0.3), Vector3(0, 2.32, 0), 30],      # from +x
		[Vector3(-2.9, 2.4, 0.3), Vector3(0, 2.32, 0), 30],     # from -x
	],
	"b": [
		[Vector3(0.2, 0.5, 0.45), Vector3(0, 2.05, 0), 34],     # from below
		[Vector3(0.4, 2.5, -2.9), Vector3(0, 2.4, 0), 30],      # from behind
		[Vector3(0.45, 2.5, 1.5), Vector3(-0.05, 2.42, -0.08), 26],   # ribs and pelvis
		[Vector3(1.25, 2.25, 0.5), Vector3(0.39, 2.2, -0.04), 22],    # the hanging hand
	],
	"c": [
		[Vector3(7.1, 0.8, 1.7), Vector3(6.38, 0.55, 0.38), 30], # the maiden's arm
		[Vector3(6.72, 0.36, 0.95), Vector3(6.38, 0.27, 0.4), 30],# its hand
		[Vector3(-1.75, 1.0, -2.9), Vector3(-1.75, 0, -3.6), 34],# floor bones, -x
		[Vector3(1.74, 1.0, -2.9), Vector3(1.74, 0, -3.63), 34], # floor bones, +x
	],
}


func _initialize() -> void:
	_go.call_deferred()


func _v3(s: String) -> Vector3:
	var p := s.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))


func _count(k: Dictionary) -> int:
	var n := 0
	for m: String in k:
		var arr: Array = (k[m] as SurfaceTool).commit_to_arrays()
		if arr[Mesh.ARRAY_VERTEX] != null:
			n += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n


func _mesh(K, k: Dictionary) -> MeshInstance3D:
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


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var K = load("res://scripts/demon_den.gd")
	var vp := SubViewport.new()
	vp.size = Vector2i(800, 600) if not args.has("pos") else Vector2i(1400, 1000)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.36, 0.37, 0.39)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.87, 0.9)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 30, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, -150, 0)
	fill.light_energy = 0.35
	root.add_child(fill)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.3, 0.3, 0.32)
	floor_mi.material_override = fm
	floor_mi.position.y = -0.001
	root.add_child(floor_mi)

	# the skull's own triangles, to take off
	var ks := {}
	DenSkull.skull(ks, Transform3D(), 1.0, 1 % DenSkull.VARIANTS)
	var skull_tris := _count(ks)
	# the caged skeleton
	var c := Vector3.ZERO
	var rr := 0.34
	var y_top := 2.95
	var y_bot := 2.05
	var k := {}
	DenSkeleton.caged(k, c, rr, y_top, y_bot)
	var caged_tris := _count(k) - skull_tris
	# (the cage, as DemonDen._gibbet draws it)
	var st: SurfaceTool = K._st(k, "iron")
	for y: float in [y_top, 2.5, y_bot]:
		K._ring(st, c + Vector3(0, y, 0), Vector3.RIGHT, Vector3.BACK, rr, 0.018, K.IRON_PALE, 16, 4)
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		var dir := Vector3(cos(a), 0, sin(a))
		K._sweep(st, [c + Vector3(0, 3.14, 0) + dir * 0.03, c + Vector3(0, 3.1, 0) + dir * 0.2, c + Vector3(0, y_top, 0) + dir * rr], [0.012, 0.012, 0.012], 4, K.IRON_PALE, {"hard": true, "open": true})
		var bow := 0.13 if i == 2 else 0.0
		var pts := []
		for j in 6:
			var t := j / 5.0
			pts.append(c + Vector3(0, lerpf(y_top, y_bot, t), 0) + dir * (rr + bow * sin(t * PI)))
		K._sweep(st, pts, [0.013, 0.013, 0.013, 0.013, 0.013, 0.013], 4, K.IRON_PALE, {"hard": true, "open": true, "twist": 3.0})
	for i in 3:
		var a := PI * i / 3.0 + 0.2
		K._box(st, c + Vector3(0, y_bot, 0), Vector3(rr * 2.0, 0.014, 0.04), K.IRON_PALE, Basis(Vector3.UP, -a))
	root.add_child(_mesh(K, k))
	# the maiden's arm
	k = {}
	DenSkeleton.maiden_arm(k, Transform3D(Basis(), Vector3(6, 0, 0)))
	var arm_tris := _count(k)
	root.add_child(_mesh(K, k))
	# the floor bones (and the three skulls DemonDen lays there)
	k = {}
	DenSkeleton.floor_bones(k, 0.0)
	var floor_tris := _count(k)
	for sk: Array in [[-1.22, -3.72, 0.5, 0.0], [-1.46, -3.95, -0.7, 0.3], [1.3, -3.78, -0.4, 0.2]]:
		var lie := Basis(Vector3.UP, sk[2]) * Basis(Vector3.BACK, sk[3])
		var low: Vector3 = DenSkull.on_surface(lie.inverse() * Vector3.DOWN, 0)
		DenSkull.skull(k, Transform3D(lie, Vector3(sk[0], -(lie * low).y, sk[1])), 1.0, 0)
	root.add_child(_mesh(K, k))
	print("TRIANGLES caged %d (limit 2400, skull's %d taken off)   maiden_arm %d (260)   floor_bones %d (160)" % [caged_tris, skull_tris, arm_tris, floor_tris])

	var cam := Camera3D.new()
	cam.near = 0.02
	root.add_child(cam)
	cam.current = true
	var name := str(args.get("out", "skel"))
	if args.has("pos"):
		cam.fov = float(args.get("fov", "30"))
		cam.position = _v3(args["pos"])
		cam.look_at(_v3(args["at"]))
		for f in 12:
			await process_frame
		vp.get_texture().get_image().save_png("res://tools/previews/_s_%s.png" % name)
	else:
		for s in str(args.get("sheets", "abc")):
			if not SHEETS.has(s):
				continue
			var sheet := Image.create(1600, 1200, false, Image.FORMAT_RGBA8)
			var views: Array = SHEETS[s]
			for i in views.size():
				cam.fov = views[i][2]
				cam.position = views[i][0]
				cam.look_at(views[i][1])
				for f in 8:
					await process_frame
				var img := vp.get_texture().get_image()
				img.convert(Image.FORMAT_RGBA8)
				sheet.blit_rect(img, Rect2i(0, 0, 800, 600), Vector2i((i % 2) * 800, (i / 2) * 600))
			sheet.save_png("res://tools/previews/_s_%s_%s.png" % [name, s])
	print("skeleton view %s" % name)
	quit()
