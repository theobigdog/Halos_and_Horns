# Thins out what tools/swamp_sculpt.py sculpted and saves what the game loads (scripts/swamp_pieces.gd):
#   godot --headless -s res://tools/swamp_bake.gd [-- --only=bone_rib,swamp_stump] [--skin]      (--skin: only what you see up
#                                 close, High and Low; what you bump into and the far one stay as they are)
#   ... -- --plainer [--only=...]   makes only the plainer versions again, from the saved meshes themselves (the sculpts aren't needed)
# From tools/previews/swamp_raw/NAME.bin + .json, into assets/swamp/:
#   NAME_high.res, NAME_low.res   the mesh for Medium and High, and for Low (each with two plainer versions the engine swaps to
#                                 as it gets smaller on screen)
#   NAME_far.res                  a very plain one for the scenery (lava_swamp.gd), only for the pieces it uses
#   NAME_solid.res                what you bump into: a Resource, meta "shapes" (convex hulls, or a thinned triangle mesh)
extends SceneTree

const RAW := "res://tools/previews/swamp_raw/"
const OUT := "res://assets/swamp/"
# triangles: [High, Low, far (0 none), solid mesh (0: the hulls)]   (all first guesses)
# (Asked for too few, the thinning gives up early and leaves big faces slung right across a hollow: the great stump's solid
# mesh at 7,000 had a slanted wall you couldn't see across its back door and stairs. Hence STUCK, and these numbers.)
const TARGET := {
	"swamp_stump": [31500, 14500, 1500, 14000],
	"bone_rib": [3600, 1500, 260, 0],
	"bone_ribcage": [20000, 8000, 1600, 0],
	"bone_spine": [14000, 6000, 1100, 0],
	"bone_skull": [31000, 9000, 0, 3200],
	"bone_heap": [19000, 8000, 0, 0],
	"swamp_tree_snag": [6500, 2600, 420, 0],
	"swamp_tree_split": [7000, 2800, 420, 0],
	"swamp_tree_stump": [6500, 4200, 0, 4200],
}

const FIRE_DEPTH := 0.35
const FARTHEST := 0.6    # metres: a plainer version farther than this off the true surface would first show beyond any map's edge
const STUCK := 1.15      # got this many times what it asked for: it gave up, and the result isn't to be trusted


func _initialize() -> void:
	var only := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for name: String in TARGET:
		if only.is_empty() or name in only:
			if "--plainer" in OS.get_cmdline_user_args():
				_again(name)
			else:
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
	var skin := "--skin" in OS.get_cmdline_user_args()
	for k in 3:
		if t[k] == 0 or (skin and k == 2):
			continue
		var a: Array = full[0] if k < 2 else _read(name + "_far")[0]
		var idx := _thin(a, t[k], not name.begins_with("bone_"))
		var part := _only(a, idx, not name.begins_with("bone_"))
		var custom: PackedFloat32Array = part[Mesh.ARRAY_CUSTOM0]
		var half := PackedByteArray()
		half.resize(custom.size() * 2)
		for i in custom.size():
			half.encode_half(i * 2, custom[i])
		part[Mesh.ARRAY_CUSTOM0] = half
		var lods := {}
		if k < 2:
			lods = {} if name.begins_with("swamp_tree_") else _plainer(part)      # (the trees never had any: their bark doesn't thin)
			said += " (%d plainer)" % lods.size()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part, [], lods, Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var path: String = OUT + name + str(["_high", "_low", "_far"][k]) + ".res"
		ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS)
		said += " %s %d (%d KB)" % [["High", "Low", "far"][k], idx.size() / 3, FileAccess.get_file_as_bytes(path).size() / 1024]
	if skin:
		print(said)
		return
	var shapes := []
	var a: Array = full[0]
	if t[3] > 0:
		var idx := _thin(a, t[3])
		if idx.size() / 3 > t[3] * STUCK:
			push_error("%s: the solid mesh came out torn, ask for more than %d" % [name, t[3]])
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


# The plainer versions the engine swaps to: {how far off the true surface, in metres: its corners}. It shows one once that is under a
# pixel, so the number has to be true. Until Dec 28 it was a guess from the size of a triangle, 4 to 16 times too small, and the backbone
# changed shape a few steps away. The engine's own thinning (as every imported model gets) minds which way the surface faces and says
# how far off it is; measured, the farthest spot is about where it says.
func _plainer(a: Array) -> Dictionary:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	im.generate_lods(60.0, 60.0, [])
	var lods := {}
	for k in im.get_surface_lod_count(0):
		if im.get_surface_lod_size(0, k) <= FARTHEST:
			lods[im.get_surface_lod_size(0, k)] = im.get_surface_lod_indices(0, k)
	return lods


# --plainer: the saved meshes with their plainer versions made again. Every corner and triangle seen up close stays as it is.
func _again(name: String) -> void:
	if name.begins_with("swamp_tree_"):
		return
	for q: String in ["_high", "_low"]:
		var path := OUT + name + q + ".res"
		var old: ArrayMesh = load(path)
		var a := old.surface_get_arrays(0)
		var lods := _plainer(a)
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var b := m.surface_get_arrays(0)      # (its normals are packed anew: they turn by up to 0.01 degrees)
		if [Mesh.ARRAY_VERTEX, Mesh.ARRAY_COLOR, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_INDEX].any(func(k: int) -> bool: return b[k] != a[k]) or m.surface_get_format(0) != old.surface_get_format(0):
			push_error("%s%s didn't come out as it went in: not saved" % [name, q])
			continue
		ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS)
		var said := "%s%s: %d triangles, then" % [name, q, (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3]
		for e: float in lods:
			said += " %d (%.0f mm off)" % [(lods[e] as PackedInt32Array).size() / 3, e * 1000.0]
		print(said + ", %d KB" % (FileAccess.get_file_as_bytes(path).size() / 1024))


# The corners to keep for about `tris` triangles.
# burning: more of them kept where a crack glows (the thinning is shown those cracks half a metre deeper than they are,
# so it won't flatten them: the fire's edge would smear over big triangles).
func _thin(a: Array, tris: int, burning := false) -> PackedInt32Array:
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if idx.size() <= tris * 3:
		return idx
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if burning:
		v = v.duplicate()
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var q: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		for i in v.size():
			v[i] -= n[i] * q[i * 4 + 3] * FIRE_DEPTH
	var st := SurfaceTool.new()
	st.create_from_arrays([v, a[Mesh.ARRAY_NORMAL], null, null, null, null, null, null, null, null, null, null, idx], Mesh.PRIMITIVE_TRIANGLES)
	return st.generate_lod(0.5, tris * 3)


# The arrays with only the corners `idx` uses.
# wood: a triangle between trunk, limb and floor belongs to one of them (its bark would run crooked across it).
func _only(a: Array, idx: PackedInt32Array, wood := false) -> Array:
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
	for at in idx.size():
		var i := idx[at]
		var part := Vector4(q0[i * 4], q0[i * 4 + 1], q0[i * 4 + 2], q0[i * 4 + 3])
		var key: Variant = i
		if wood:
			var kinds := []      # 0 floor or step, 1 limb or root, 2 trunk
			for k in 3:
				var o := idx[at - at % 3 + k]
				kinds.append(roundi(Vector2(q0[o * 4], q0[o * 4 + 1]).length() * 2.0))
			var most: int = kinds[1] if kinds[1] == kinds[2] else kinds[0]
			if most == 1:
				# (where two roots meet, the corners count round and along different ones: that drew as fine stripes, so it's
				# marked as floor, which goes by where it is)
				for k in 3:
					var ca := idx[at - at % 3 + k]
					var cb := idx[at - at % 3 + (k + 1) % 3]
					if kinds[k] != 1 or kinds[(k + 1) % 3] != 1:
						continue
					var turned := Vector2(q0[ca * 4], q0[ca * 4 + 1]).normalized().dot(Vector2(q0[cb * 4], q0[cb * 4 + 1]).normalized())
					if turned < 0.35 or absf(q0[ca * 4 + 2] - q0[cb * 4 + 2]) > v0[ca].distance_to(v0[cb]) * 1.6 + 0.02:
						most = 0
			if kinds[at % 3] != most:
				var o := idx[at - at % 3 + maxi(kinds.find(most), 0)]
				part.x = q0[o * 4] if most > 0 else 0.0
				part.y = q0[o * 4 + 1] if most > 0 else 0.0
				if most > 0:
					part.z = v0[i].y if most == 2 else q0[o * 4 + 2]
				key = Vector3i(i, most, o if most > 0 else 0)
		if not now.has(key):
			now[key] = v.size()
			v.append(v0[i])
			nn.append(n0[i])
			c.append(c0[i])
			for k in 4:
				q.append(part[k])
		x.append(now[key])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = nn
	out[Mesh.ARRAY_COLOR] = c
	out[Mesh.ARRAY_CUSTOM0] = q
	out[Mesh.ARRAY_INDEX] = x
	return out
