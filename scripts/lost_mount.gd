# Mount Sock, the landmark of the map Lost & Found: a mountain of single lost socks, 8 m high, with three ridges to walk up, a slide,
# a tunnel through its heart and a burrow. Kind "lf_mount" (lost_pieces.gd). Origin: the floor in its middle, north = -z.
# (A rough stand-in of the right outline, until the real one is baked.)
extends RefCounted

const SIZE := Vector3(18.6, 8.1, 17.4)
const FOOT := [8.2, 11.0, 9.0, 9.2, 8.4, 11.0, 9.0, 11.0]   # how far out its foot is: S SE E NE N NW W SW

static var _mat: StandardMaterial3D


static func _at(a: float, t: float) -> Vector3:
	var e := fposmod(a / TAU * 8.0, 8.0)
	var i := int(e) % 8
	var f := e - floorf(e)
	f = f * f * (3.0 - 2.0 * f)
	var r := lerpf(1.3, lerpf(FOOT[i], FOOT[(i + 1) % 8], f), t)
	return Vector3(sin(a) * r, 8.0 * (1.0 - t), cos(a) * r)


static func meshes() -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := [Color("e9e2d4"), Color("8f929b"), Color("33415f"), Color("d9503f"), Color("e8b23a"), Color("3a9d92")]
	for i in 48:
		var a := TAU * i / 48.0
		var b := TAU * (i + 1) / 48.0
		for j in 10:
			st.set_color(cols[(i * 7 + j * 5) % 6])
			var q := [_at(a, j * 0.1), _at(b, j * 0.1), _at(b, (j + 1) * 0.1), _at(a, (j + 1) * 0.1)]
			for v: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[v])
		st.set_color(cols[i % 6])
		for v: Vector3 in [Vector3(0, 8, 0), _at(b, 0.0), _at(a, 0.0)]:
			st.add_vertex(v)
	st.generate_normals()
	return [["lm_heap", st.commit()]]


static func solids() -> Array:
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces((meshes()[0][1] as Mesh).get_faces())
	return [[s, Vector3.ZERO]]


static func owns(b: String) -> bool:
	return b.begins_with("lm_")


static func material(_b: String) -> Material:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 1.0
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat


static func materials() -> Array:
	return [material("lm_heap")]


static func dress(_mi: MeshInstance3D, _b: String) -> void:
	pass
