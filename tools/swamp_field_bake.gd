# The steps of the lava swamp's playing field that only Godot can do (tools/swamp_field.py has the whole order; the thinning, the
# laying flat and the packing are ash_bake.gd's own), into assets/swamp/:
#   godot --headless -s res://tools/swamp_field_bake.gd -- --only=basalt               a kit as sculpted, thinned out and laid flat for its
#         picture: field_raw/basalt_uv.bin, and basalt_lods.bin with each version's triangles, for the painting and the putting together
#   godot --headless -s res://tools/swamp_field_bake.gd -- --pictures --only=basalt    its painted pictures, packed for the graphics card:
#         basalt_n.res, basalt_c.res
#   godot --headless -s res://tools/swamp_field_bake.gd -- --build [--only=basalt_hill,...]      what tools/swamp_field_build.py put together:
#         (with --pictures too: both)
#         NAME_high.res, NAME_low.res (each with its plainer versions) and NAME_solid.res (what you bump into: meta "shapes")
extends "res://tools/ash_bake.gd"

const BUILT := "res://tools/previews/field_raw/built/"


func _initialize() -> void:
	RAW = "res://tools/previews/field_raw/"
	OUT = "res://assets/swamp/"
	KIT = true
	FLOOR = -0.008            # (many small undersides, and not all of them came out quite flat)
	var only := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	var args := OS.get_cmdline_user_args()
	for f in DirAccess.get_files_at(RAW):
		var name := f.get_basename()
		if f.get_extension() == "json" and (only.is_empty() or name in only):
			if "--pictures" in args:
				if FileAccess.file_exists(RAW + name + "_n.png"):
					_pack(name)
			elif not "--build" in args and FileAccess.file_exists(RAW + name + ".bin"):
				_bake(name)
	if "--build" in args:
		for f in DirAccess.get_files_at(BUILT):
			if f.get_extension() == "json" and (only.is_empty() or f.get_basename() in only):
				_built(f.get_basename())
	quit()


# built/NAME.bin: High, then Low. Each: how many corners, how many versions; places, normals, uv, which way its part is turned (a
# quaternion, halves), colours (r light or dark, g may glow, b what it is made of, a how open it is); then each version's error and triangles.
func _built(name: String) -> void:
	var f := FileAccess.open(BUILT + name + ".bin", FileAccess.READ)
	var said := name + ":"
	for q in ["_high", "_low"]:
		var n := f.get_32()
		var lists := f.get_32()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array()
		arr[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array()
		arr[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array()
		arr[Mesh.ARRAY_CUSTOM0] = f.get_buffer(n * 8)
		arr[Mesh.ARRAY_COLOR] = f.get_buffer(n * 16).to_color_array()
		var lods := {}
		var tris := []
		for k in lists:
			var e := f.get_float()
			var x := f.get_buffer(f.get_32() * 4).to_int32_array()
			tris.append(x.size() / 3)
			if k == 0:
				arr[Mesh.ARRAY_INDEX] = x
			else:
				lods[e] = x
		var m := small(arr, lods, Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		ResourceSaver.save(m, OUT + name + q + ".res", ResourceSaver.FLAG_COMPRESS)
		said += "  %s %s triangles, %d corners, %d KB" % [q.trim_prefix("_"), tris, n, FileAccess.get_file_as_bytes(OUT + name + q + ".res").size() / 1024]
	f.close()
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BUILT + name + ".json"))
	var shapes := []
	for h: Array in j["hulls"]:
		var c := ConvexPolygonShape3D.new()
		var pts := PackedVector3Array()
		for p: Array in h:
			pts.append(Vector3(p[0], p[1], p[2]))
		c.points = pts
		shapes.append(c)
	if not (j["faces"] as Array).is_empty():       # (corners of triangles, three by three: what no block can stand in for)
		var c := ConcavePolygonShape3D.new()
		c.backface_collision = true
		var pts := PackedVector3Array()
		for p: Array in j["faces"]:
			pts.append(Vector3(p[0], p[1], p[2]))
		c.set_faces(pts)
		shapes.append(c)
	var r := Resource.new()
	r.set_meta("shapes", shapes)
	ResourceSaver.save(r, OUT + name + "_solid.res", ResourceSaver.FLAG_COMPRESS)
	print(said + "  %d solid blocks, %d solid triangles" % [j["hulls"].size(), j["faces"].size() / 3])
