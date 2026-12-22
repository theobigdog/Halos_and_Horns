# Thins out what tools/swamp_sculpt.py sculpted and saves what the game loads (scripts/swamp_pieces.gd):
#   godot --headless -s res://tools/swamp_bake.gd [-- --only=bone_rib,swamp_stump]
# From tools/previews/swamp_raw/NAME.bin + .json, into assets/swamp/:
#   NAME_high.res, NAME_low.res   the mesh for Medium and High, and for Low (each with two plainer versions the engine swaps to
#                                 as it gets smaller on screen)
#   NAME_far.res                  a very plain one for the scenery (lava_swamp.gd), only for the pieces it uses
#   NAME_solid.res                what you bump into: a Resource, meta "shapes" (convex hulls, or a thinned triangle mesh)
extends SceneTree

const RAW := "res://tools/previews/swamp_raw/"
const OUT := "res://assets/swamp/"
# triangles: [High, Low, far (0 none), solid mesh (0: the hulls)]   (all first guesses)
const TARGET := {
	"swamp_stump": [30000, 13000, 1500, 7000],
	"bone_rib": [3600, 1500, 260, 0],
	"bone_ribcage": [20000, 8000, 1600, 0],
	"bone_spine": [14000, 6000, 1100, 0],
	"bone_skull": [15000, 6000, 0, 3200],
	"bone_heap": [19000, 8000, 0, 0],
	"swamp_tree_snag": [6500, 2600, 420, 0],
	"swamp_tree_split": [7000, 2800, 420, 0],
	"swamp_tree_stump": [5000, 2200, 0, 1400],
}


func _initialize() -> void:
	var only := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for name: String in TARGET:
		if only.is_empty() or name in only:
			_bake(name)
	quit()


func _read(name: String) -> Array:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAW + name + ".json"))
	var f := FileAccess.open(RAW + name + ".bin", FileAccess.READ)
	var n := int(j["verts"])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array()
	a[Mesh.ARRAY_COLOR] = f.get_buffer(n * 16).to_color_array()
	a[Mesh.ARRAY_CUSTOM0] = f.get_buffer(n * 16).to_float32_array()
	a[Mesh.ARRAY_INDEX] = f.get_buffer(int(j["tris"]) * 12).to_int32_array()
	return [a, j]


func _bake(name: String) -> void:
	var t: Array = TARGET[name]
	var full := _read(name)
	var j: Dictionary = full[1]
	var said := "%s: from %d triangles:" % [name, int(j["tris"])]
	for k in 3:
		if t[k] == 0:
			continue
		var a: Array = full[0] if k < 2 else _read(name + "_far")[0]
		var idx := _thin(a, t[k])
		var part := _only(a, idx)
		var lods := {}
		if k < 2:
			# (how far off the true surface each plainer version is, in metres, near enough: the engine shows it once that's under a pixel)
			var edge := sqrt(_area(part) / (idx.size() / 3.0))
			lods[edge * 0.16] = _thin(part, t[k] / 3)
			lods[edge * 0.48] = _thin(part, t[k] / 9)
		var m := ArrayMesh.new()
		var custom: PackedFloat32Array = part[Mesh.ARRAY_CUSTOM0]
		var half := PackedByteArray()
		half.resize(custom.size() * 2)
		for i in custom.size():
			half.encode_half(i * 2, custom[i])
		part[Mesh.ARRAY_CUSTOM0] = half
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part, [], lods, Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var path: String = OUT + name + str(["_high", "_low", "_far"][k]) + ".res"
		ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS)
		said += " %s %d (%d KB)" % [["High", "Low", "far"][k], idx.size() / 3, FileAccess.get_file_as_bytes(path).size() / 1024]
	var shapes := []
	var a: Array = full[0]
	if t[3] > 0:
		var idx := _thin(a, t[3])
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var faces := PackedVector3Array()
		for i in idx:
			faces.append(v[i])
		var c := ConcavePolygonShape3D.new()
		c.backface_collision = true
		c.set_faces(faces)
		shapes.append(c)
		said += " solid %d triangles" % (idx.size() / 3)
	else:
		for h: Array in j["hulls"]:
			var pts := PackedVector3Array()
			for p: Array in h:
				pts.append(Vector3(p[0], p[1], p[2]))
			var c := ConvexPolygonShape3D.new()
			c.points = pts
			shapes.append(c)
		said += " solid %d hulls" % shapes.size()
	var r := Resource.new()
	r.set_meta("shapes", shapes)
	ResourceSaver.save(r, OUT + name + "_solid.res", ResourceSaver.FLAG_COMPRESS)
	print(said)


func _area(a: Array) -> float:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var x: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var s := 0.0
	for i in range(0, x.size(), 3):
		s += (v[x[i + 1]] - v[x[i]]).cross(v[x[i + 2]] - v[x[i]]).length() * 0.5
	return s


# The corners to keep for about `tris` triangles.
func _thin(a: Array, tris: int) -> PackedInt32Array:
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if idx.size() <= tris * 3:
		return idx
	var st := SurfaceTool.new()
	st.create_from_arrays([a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], null, null, null, null, null, null, null, null, null, null, idx], Mesh.PRIMITIVE_TRIANGLES)
	return st.generate_lod(0.5, tris * 3)


# The arrays with only the corners `idx` uses.
func _only(a: Array, idx: PackedInt32Array) -> Array:
	var now := {}
	var v0: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n0: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c0: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var q0: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var c := PackedColorArray()
	var q := PackedFloat32Array()
	var x := PackedInt32Array()
	for i in idx:
		if not now.has(i):
			now[i] = v.size()
			v.append(v0[i])
			nn.append(n0[i])
			c.append(c0[i])
			for k in 4:
				q.append(q0[i * 4 + k])
		x.append(now[i])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = nn
	out[Mesh.ARRAY_COLOR] = c
	out[Mesh.ARRAY_CUSTOM0] = q
	out[Mesh.ARRAY_INDEX] = x
	return out
