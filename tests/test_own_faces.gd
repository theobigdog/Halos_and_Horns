# One piece of a map with two faces of its OWN in one plane that don't look the same: they fight over every pixel and flicker (Dec 26: the arches of
# the resort's hotel, where the frame and the wall's inner side shared the last 3 cm). test_map_faces.gd compares two different pieces; this
# is the same sum inside each piece of every map, each kind and look once.
#   godot --headless -s res://tests/test_own_faces.gd [-- --maps=last_resort --file=C:/some/map.json --all]
extends "res://tests/test_map_faces.gd"

# What is left on purpose: [the piece, one look, the other, why]
const OWN := []

var _seen := {}      # meshes looked at already


func _known(_map: String) -> Array:
	return OWN.map(func(k: Array) -> Array: return ["%s (%s)" % [k[0], k[1]], "%s (%s)" % [k[0], k[2]], k[3]])


func _said() -> String:
	return "no piece has two faces of its own in one plane that differ and can be seen"


# Each mesh once, on whichever map it comes first.
func _wanted(piece: Node3D) -> bool:
	var fresh := false
	for g in [piece] + piece.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = g.mesh if g is MeshInstance3D else g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh != null else null
		if mesh != null and not _seen.has(mesh):
			_seen[mesh] = true
			fresh = true
	return fresh


func _apart(a: Array, b: Array) -> bool:
	return a[0] == b[0] and a[5] != b[5]


# The flat bits of a mesh, by plane and by how they look (their color, and which of the shader's stuffs they are).
func _bits(mesh: Mesh) -> Array:
	if _plates.has(mesh):
		return _plates[mesh]
	var out := []
	for s in mesh.get_surface_count():
		if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var mat := mesh.surface_get_material(s)
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix = arr[Mesh.ARRAY_INDEX]
		if ix == null or (ix as PackedInt32Array).is_empty():
			ix = PackedInt32Array(range(v.size()))
		var tint = arr[Mesh.ARRAY_COLOR]
		var stuff = arr[Mesh.ARRAY_TEX_UV2]
		var by := {}
		for t in range(0, ix.size() - 2, 3):
			var p := v[ix[t]]
			var q := v[ix[t + 1]]
			var r := v[ix[t + 2]]
			var n := (r - p).cross(q - p)
			var two := n.length()
			if two < 0.00004:
				continue
			n /= two
			var look := "s%d" % s
			if tint != null and not (tint as PackedColorArray).is_empty():
				var c: Color = tint[ix[t]]
				look += " %x%x%x" % [roundi(c.r * 15.0), roundi(c.g * 15.0), roundi(c.b * 15.0)]
			if stuff != null and not (stuff as PackedVector2Array).is_empty():
				look += " u%d" % roundi(stuff[ix[t]].x)
			var key := [roundi(n.x * 200.0), roundi(n.y * 200.0), roundi(n.z * 200.0), roundi(n.dot(p) * 2000.0), look]
			if not by.has(key):
				by[key] = [n, 0.0, PackedVector3Array(), look]
			by[key][1] += two * 0.5
			by[key][2].append_array([p, q, r])
		var two_sided: bool = mat is BaseMaterial3D and mat.cull_mode == BaseMaterial3D.CULL_DISABLED
		for key in by:
			if by[key][1] >= PLATE:
				out.append([by[key][0], 0.0, by[key][2], two_sided, s, mat, by[key][3]])
	_plates[mesh] = out
	return out


func _mat(g: GeometryInstance3D, bit: Array) -> String:
	var word := super(g, bit)
	return word if word == "-" else "%s %s" % [word, bit[6]]
