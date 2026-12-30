# The horns on the Horn Mill's stands (horn_mill.gd): twelve pairs out of the Wardrobe, made by their own scripts (tall/crowns/horns_...gd)
# and in their own materials, so they look as they do on a demon, but with about a quarter of the triangles: a stand is looked at from two
# meters and more, and seven full pairs would be as heavy as the whole mill may be.
#
# Made once, and kept on disk with the pieces of the characters (piece_cache.gd), whose hash of a crown's sources says when to make them again.
extends RefCounted

const PieceCache = preload("res://scripts/piece_cache.gd")

# In the order they come out of the mill, stroke by stroke. The first six stand on it as a round starts: 0 in front, then 11, 10, 9, 8, 7.
const KINDS := ["ibex", "serpent", "croissant", "spine", "chili", "scorpion", "batwing", "kudu", "tentacle", "beetle", "hands", "ruby"]
const LIGHT := 950           # triangles for each horn of a pair, about
const MAKE := 1              # one more whenever _thinned changes

static var _have := {}       # kind -> [[name, mesh, material, where, casts a shadow, extra_cull_margin], ...]
static var _guard := Mutex.new()


# What a pair is made of: see _have.
static func parts(kind: String) -> Array:
	_guard.lock()
	var had = _have.get(kind)
	if had == null:
		had = _made(kind)
		_have[kind] = had
	_guard.unlock()
	return had


static func _made(kind: String) -> Array:
	var path := "res://scripts/tall/crowns/horns_%s.gd" % kind
	var lock: Mutex = load("res://scripts/characters.gd").build_lock   # (the kept pieces are the body builder's too)
	lock.lock()
	var n := PieceCache.node("mill horns %s %d %d" % [kind, MAKE, LIGHT], PieceCache.source_hash(path), func() -> Node3D: return _thinned(load(path).crown(head())))
	lock.unlock()
	var out := []
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var at := mi.transform
		var up := mi.get_parent()
		while up != null and up != n:
			at = (up as Node3D).transform * at
			up = up.get_parent()
		out.append([str(mi.name), mi.mesh, mi.material_override, n.transform * at, mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, mi.extra_cull_margin])
	n.free()
	return out


# The plain round head they are fitted to: horn_mill.gd draws the same one in iron.
static func head() -> PackedVector3Array:
	var hull := PackedVector3Array()
	for i in 9:
		for j in 16:
			var th := PI * i / 8.0
			var a := TAU * j / 16.0
			hull.append(Vector3(sin(th) * cos(a) * 0.105, 0.16 + cos(th) * 0.135, sin(th) * sin(a) * 0.12))
	return hull


static func _thinned(n: Node3D) -> Node3D:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var full := mi.mesh as ArrayMesh
		if full != null and full.get_surface_count() == 1:
			mi.mesh = _light(full, LIGHT * (1 if mi.name.begins_with("HornL") or mi.name.begins_with("HornR") else 2))
	return n


# The same surface with fewer triangles: some of its corners, each as it was, so whatever its shader reads there is still right.
static func _light(full: ArrayMesh, want: int) -> ArrayMesh:
	var arr := full.surface_get_arrays(0)
	if arr[Mesh.ARRAY_INDEX] == null or (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() <= want * 3:
		return full
	var st := SurfaceTool.new()
	st.create_from(full, 0)
	var few := st.generate_lod(0.05, want * 3)
	if few.is_empty():
		return full
	var to := {}
	var from := PackedInt32Array()
	var index := PackedInt32Array()
	for i in few:
		if not to.has(i):
			to[i] = from.size()
			from.append(i)
		index.append(to[i])
	var count: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for a in Mesh.ARRAY_MAX:
		if arr[a] == null or a == Mesh.ARRAY_INDEX:
			continue
		var each: int = arr[a].size() / count      # (four numbers for a tangent, a CUSTOM0)
		var row = arr[a].duplicate()
		row.resize(from.size() * each)
		for i in from.size():
			for e in each:
				row[i * each + e] = arr[a][from[i] * each + e]
		out[a] = row
	out[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	var custom := full.surface_get_format(0)
	var keep := 0
	for c in 4:      # (how the CUSTOM arrays are packed: the rest of the format follows from what is there)
		keep |= custom & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM_BASE + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS))
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, keep)
	mesh.surface_set_material(0, full.surface_get_material(0))
	mesh.custom_aabb = full.custom_aabb
	return mesh
