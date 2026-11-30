# Scratch tool: the small skulls' teeth (scripts/den_teeth.gd) on their own, in daylight. Run hidden:
#   tools/render_hidden.ps1 -s res://tools/_teeth_view.gd '--' --out=teeth_a
# writes tools/previews/_s_<out>.png: front, three-quarter from below, side.
#   '--one=yaw,pitch' (degrees) one skull close up instead;  --dist=0.6  --fov=14  '--aim=x,y,z'
extends SceneTree

const K = preload("res://scripts/demon_den.gd")
const Teeth = preload("res://scripts/den_teeth.gd")


func _initialize() -> void:
	_go.call_deferred()


func _skull_node(xf: Transform3D) -> MeshInstance3D:
	var k := {}
	K._skull(k, xf, 1.0)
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
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Teeth.small(st, Transform3D(), 1.0, false)
	print("teeth of one skull: %d triangles" % (st.commit_to_arrays()[Mesh.ARRAY_VERTEX].size() / 3))
	var vp := SubViewport.new()
	vp.size = Vector2i(1800, 760)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.42, 0.42, 0.42)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.9, 0.92)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.0
	root.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(25, -40, 0)
	fill.light_energy = 0.3
	root.add_child(fill)
	var cam := Camera3D.new()
	cam.near = 0.02
	root.add_child(cam)
	cam.current = true
	if args.has("one"):
		var yp := str(args["one"]).split(",")
		var bas := Basis(Vector3.RIGHT, deg_to_rad(float(yp[1]))) * Basis(Vector3.UP, deg_to_rad(float(yp[0])))
		root.add_child(_skull_node(Transform3D(bas, Vector3.ZERO)))
		var aim := Vector3(0.0, -0.06, 0.03)
		if args.has("aim"):
			var p := str(args["aim"]).split(",")
			aim = Vector3(float(p[0]), float(p[1]), float(p[2]))
		aim = bas * aim
		cam.fov = float(args.get("fov", "14"))
		cam.position = aim + Vector3(0.0, 0.0, float(args.get("dist", "0.6")))
		cam.look_at(aim)
	else:
		root.add_child(_skull_node(Transform3D(Basis(), Vector3(-0.215, 0.0, 0.0))))
		root.add_child(_skull_node(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-28.0)) * Basis(Vector3.UP, deg_to_rad(38.0)), Vector3(-0.01, -0.02, 0.0))))
		root.add_child(_skull_node(Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(0.19, 0.0, 0.0))))
		cam.fov = 11.5
		cam.position = Vector3(0.01, -0.035, 1.3)
		cam.look_at(Vector3(0.01, -0.035, 0.0))
	for f in int(args.get("wait", "30")):
		await process_frame
	var name := str(args.get("out", "teeth"))
	vp.get_texture().get_image().save_png("res://tools/previews/_s_%s.png" % name)
	print("teeth view %s" % name)
	quit()
