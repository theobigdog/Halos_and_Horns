# Scratch tool: looks the Demon Den over, inside and out (Nov 29). Run hidden:
#   tools/render_hidden.ps1 -s res://tools/_den_view.gd '--' --shot=2 --out=den_door
# writes tools/previews/_s_<out>.png.  --shot=N (see SHOTS), or --pos=x,y,z --at=x,y,z --fov=60
#   --look=0..3   --low (Low graphics)   --dark (night)   --fog (a map's fog)   --wait=N (frames before the picture)
extends SceneTree

const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const Graphics = preload("res://scripts/graphics.gd")

# [camera, looking at, fov]
const SHOTS := [
	[Vector3(9, 5, 15), Vector3(0, 4.4, 2), 55],          # 0 front three-quarter
	[Vector3(0, 2.2, 15), Vector3(0, 4.6, 5), 55],        # 1 front
	[Vector3(0.7, 1.5, 8.6), Vector3(0, 2.5, 5), 60],     # 2 the door and its teeth
	[Vector3(11, 14, 7), Vector3(0, 7.5, 0), 50],         # 3 the roof
	[Vector3(3.2, 10.8, 8.5), Vector3(0, 9.7, 2), 50],    # 4 ridge spikes
	[Vector3(4.5, 7.5, 11.5), Vector3(0, 8.2, 5), 55],    # 5 horns
	[Vector3(3.9, 1.7, 8.0), Vector3(2.3, 1.0, 5.9), 50], # 6 a brazier
	[Vector3(0, 1.8, 4.5), Vector3(0, 1.7, -4), 75],      # 7 inside, from the door
	[Vector3(1.3, 1.7, -1.3), Vector3(0, 1.7, -4.3), 60], # 8 the throne
	[Vector3(0.01, 7.4, 1.6), Vector3(0, 0, 0.5), 75],    # 9 the floor from above
	[Vector3(2.3, 2.0, 2.9), Vector3(0, 0.9, 0.6), 60],   # 10 the altar
	[Vector3(2.6, 1.7, 0.9), Vector3(-3.7, 1.6, 0.3), 75],# 11 left wall (furnace)
	[Vector3(-2.6, 1.7, 0.4), Vector3(3.7, 1.6, 0.4), 75],# 12 right wall
	[Vector3(0, 2.0, -3.3), Vector3(0, 1.9, 5), 75],      # 13 from the throne to the door
	[Vector3(1.5, 1.0, 4.2), Vector3(-0.4, 4.2, -1), 75], # 14 beams and ceiling
	[Vector3(-14, 6, 4), Vector3(0, 4.5, 0), 55],         # 15 left side (chimney)
	[Vector3(7.5, 2.4, -0.6), Vector3(4, 2.2, -2.5), 50], # 16 a broken window, outside
	[Vector3(-8, 6, -14), Vector3(0, 4.5, 0), 55],        # 17 back
	[Vector3(-0.3, 3.3, 2.6), Vector3(0.1, 2.8, 0.5), 60],# 18 what hangs from the ceiling
	[Vector3(7.3, 2.4, 4.0), Vector3(4, 2.3, 2.5), 50],   # 19 a whole window, outside
]


func _initialize() -> void:
	_go.call_deferred()


func _v3(s: String) -> Vector3:
	var p := s.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))


func _tris(n: Node) -> int:
	var total := 0
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		total += (n as MeshInstance3D).mesh.get_faces().size() / 3
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
		var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
		if mm.mesh != null:
			total += mm.mesh.get_faces().size() / 3 * mm.instance_count
	for c in n.get_children():
		total += _tris(c)
	return total


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if args.has("low"):
		Graphics.quality = 0
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 1000)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var dark := args.has("dark")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.9) if not dark else Color(0.03, 0.03, 0.07)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	env.environment.ambient_light_energy = 0.55 if not dark else 0.12
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if "--fog" in OS.get_cmdline_user_args():   # (as a real map has: effect sprites must not show their squares in it)
		env.environment.fog_enabled = true
		env.environment.fog_density = 0.03
		env.environment.fog_light_color = Color(0.85, 0.62, 0.62)
	env.environment.glow_enabled = true
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.0 if not dark else 0.08
	root.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.42, 0.5, 0.36)
	floor_mi.material_override = fm
	floor_mi.position.y = -0.005
	root.add_child(floor_mi)
	var den := HollowBuildings.make(str(args.get("kind", "den")), int(args.get("look", "0")))
	root.add_child(den)
	print("den size %s, %d triangles, %d shapes, %d children" % [HollowBuildings.size("den"), _tris(den),
			den.find_children("*", "CollisionShape3D", true, false).size(), den.get_child_count()])
	var shot: Array = SHOTS[clampi(int(args.get("shot", "0")), 0, SHOTS.size() - 1)]
	var cam := Camera3D.new()
	cam.fov = float(args.get("fov", str(shot[2])))
	cam.near = 0.05
	root.add_child(cam)
	cam.current = true
	cam.position = _v3(args["pos"]) if args.has("pos") else shot[0]
	cam.look_at(_v3(args["at"]) if args.has("at") else shot[1])
	for f in int(args.get("wait", "40")):
		await process_frame
	var name := str(args.get("out", "den_view"))
	vp.get_texture().get_image().save_png("res://tools/previews/_s_%s.png" % name)
	print("den view %s" % name)
	quit()
