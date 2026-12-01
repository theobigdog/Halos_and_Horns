# Scratch tool: the Demon Den's crest (scripts/den_crest.gd) alone, in neutral daylight on a grey gable, from
# six sides on one sheet, the last cell being the three wardrobe horn kinds it grew from. Run hidden:
#   tools/render_hidden.ps1 -s res://tools/_crest_view.gd '--' --out=crest_sheet
#   --view=N  one view only, full size (0 front, 1 three-quarter, 2 side, 3 from the ground, 4 from the roof,
#             5 wardrobe horns, 6 teeth close, 7 a horn close)     --dark  night     --low  Low graphics
# writes tools/previews/_s_<out>.png and prints the triangle count and bounding box.
extends SceneTree

const HornCrowns = preload("res://scripts/horn_crowns.gd")
const Graphics = preload("res://scripts/graphics.gd")

# [camera, looking at, fov]
const VIEWS := [
	[Vector3(0, 7.4, 19), Vector3(0, 7.6, 5), 36],
	[Vector3(8, 6.5, 16), Vector3(0, 7.6, 5), 38],
	[Vector3(15, 7.6, 5.6), Vector3(0, 7.6, 5.6), 36],
	[Vector3(0, 1.8, 13), Vector3(0, 7.3, 5), 52],
	[Vector3(2.6, 8.7, 8.2), Vector3(0, 6.9, 5.3), 55],
	[Vector3(100, 1.7, 8.5), Vector3(100, 1.45, 0), 36],
	[Vector3(1.2, 4.6, 8.6), Vector3(0, 5.6, 5.5), 36],
	[Vector3(4.2, 8.2, 9.5), Vector3(1.7, 8.6, 5.6), 40],
	[Vector3(100, 2.0, 2.6), Vector3(100, 1.9, 0), 40],
	[Vector3(101.6, 2.0, 2.0), Vector3(100, 1.9, 0), 40],
]


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var low := args.has("low")
	if low:
		Graphics.quality = 0
	var dark := args.has("dark")
	var single := int(args.get("view", "-1"))
	var cell := Vector2i(1600, 1000) if single >= 0 else Vector2i(900, 800)
	var vp := SubViewport.new()
	vp.size = cell
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.57, 0.6) if not dark else Color(0.03, 0.03, 0.07)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	env.environment.ambient_light_energy = 0.55 if not dark else 0.12
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.glow_enabled = true
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.0 if not dark else 0.08
	root.add_child(sun)

	# the crest
	var K = load("res://scripts/demon_den.gd")
	var Crest = load("res://scripts/den_crest.gd")
	var k := {}
	Crest.build(k)
	var mesh := ArrayMesh.new()
	var names: Array = k.keys()
	names.sort()
	var total := 0
	var box := AABB()
	var first := true
	for m: String in names:
		var st: SurfaceTool = k[m]
		var verts: PackedVector3Array = st.commit_to_arrays()[Mesh.ARRAY_VERTEX]
		total += verts.size() / 3
		for v in verts:
			if first:
				box = AABB(v, Vector3.ZERO)
				first = false
			else:
				box = box.expand(v)
		print("  %s: %d triangles" % [m, verts.size() / 3])
		st.index()
		st.generate_normals()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, K.part_material(m, low))
	print("crest: %d triangles (limit 5000); box x %.2f..%.2f  y %.2f..%.2f  z %.2f..%.2f" % [total,
			box.position.x, box.end.x, box.position.y, box.end.y, box.position.z, box.end.z])
	var ok := absf(box.position.x) <= 4.4 and box.end.x <= 4.4 and box.position.y >= 4.0 and box.end.y <= 11.65 and box.position.z >= 4.6 and box.end.z <= 6.2
	print("inside the hard limits: %s" % ok)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	root.add_child(mi)

	# a plain grey gable behind it
	var wall := SurfaceTool.new()
	wall.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in [Vector3(-4, 3.8, 5), Vector3(0, 9.2, 5), Vector3(4, 3.8, 5), Vector3(-4, 0, 5), Vector3(-4, 3.8, 5), Vector3(4, 3.8, 5), Vector3(-4, 0, 5), Vector3(4, 3.8, 5), Vector3(4, 0, 5)]:
		wall.set_normal(Vector3(0, 0, 1))
		wall.add_vertex(p)
	var wmi := MeshInstance3D.new()
	wmi.mesh = wall.commit()
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.3, 0.3, 0.32)
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	wmi.material_override = wm
	root.add_child(wmi)

	# the wardrobe horns it grew from
	var i := 0
	for kind: String in ["horns", "horns_twist", "horns_four"]:
		var h: Node3D = HornCrowns.make(kind, 1.15)
		h.position += Vector3(98.0 + i * 2.0, 0, 0)
		h.rotation.y = 0.0
		root.add_child(h)
		i += 1

	var cam := Camera3D.new()
	cam.near = 0.05
	root.add_child(cam)
	cam.current = true
	var list: Array = [single] if single >= 0 else [0, 1, 2, 3, 4, 5]
	var sheet := Image.create(cell.x * (1 if single >= 0 else 3), cell.y * (1 if single >= 0 else 2), false, Image.FORMAT_RGBA8)
	var n := 0
	for vi: int in list:
		var v: Array = VIEWS[clampi(vi, 0, VIEWS.size() - 1)]
		cam.fov = float(v[2])
		cam.position = v[0]
		cam.look_at(v[1])
		for f in (30 if n == 0 else 6):
			await process_frame
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, cell), Vector2i((n % 3) * cell.x, (n / 3) * cell.y))
		n += 1
	var name := str(args.get("out", "crest_sheet"))
	sheet.save_png("res://tools/previews/_s_%s.png" % name)
	print("crest view %s" % name)
	quit()
