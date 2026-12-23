# Flicker that is not in the shapes (Dec 22: the windmill's stone base, an octagon). Many of our surface shaders lay
# their pattern on a face by asking which way it looks more, `an.x > an.z ? p.zy : p.xy`. On a face turned exactly 45
# degrees the two are equal, so rounding picks a side pixel by pixel and frame by frame: two patterns boil through each
# other, though only one face is drawn and test_faces.gd's same-plane check is right to find nothing. The cure is in the
# shader: `an.x > an.z + 0.002`, so that a tie always falls the same way.
# This finds every surface with such a face under a shader that compares two axes of a normal with nothing added.
extends RefCounted

const TIE := 0.0012       # how near two axes must be to count as equal (a stored normal is good to about 0.0001)
const LEAST := 0.01       # m2 of such faces on one surface: less isn't worth a look


# The axes a shader weighs against each other with no bias: ["xz", "xy", "yz"] (any of them).
static var _pairs := {}
static func pairs(code: String) -> Array:
	var key := code.hash()
	if _pairs.has(key):
		return _pairs[key]
	var out := {}
	var plain := RegEx.create_from_string("//[^\\n]*").sub(code, "", true)
	var names := {}
	for m in RegEx.create_from_string("vec3\\s+(\\w+)\\s*=\\s*abs\\s*\\(").search_all(plain):
		names[m.get_string(1)] = true
	for m in RegEx.create_from_string("abs\\(\\s*(\\w+)\\.([xyz])\\s*\\)\\s*[<>]=?\\s*abs\\(\\s*(\\w+)\\.([xyz])\\s*\\)(?!\\s*[-+*/])").search_all(plain):
		if m.get_string(1) == m.get_string(3) and "n" in m.get_string(1):
			out[_pair(m.get_string(2), m.get_string(4))] = true
	for m in RegEx.create_from_string("(?<![\\w.])(\\w+)\\.([xyz])\\s*[<>]=?\\s*(\\w+)\\.([xyz])(?![\\w])(?!\\s*[-+*/])").search_all(plain):
		if m.get_string(1) == m.get_string(3) and names.has(m.get_string(1)):
			out[_pair(m.get_string(2), m.get_string(4))] = true
	_pairs[key] = out.keys()
	return _pairs[key]


static func _pair(a: String, b: String) -> String:
	return a + b if a < b else b + a


# Every surface of `b` that has such faces: [{"what", "at", "size" (side of a square of that area), "src", "from", "cam"}]
static func find(b: Node3D) -> Array:
	var out := []
	var inv := b.global_transform.affine_inverse()
	for gi: GeometryInstance3D in b.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = null
		var xf := inv * gi.global_transform
		if gi is MeshInstance3D:
			mesh = (gi as MeshInstance3D).mesh
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			mesh = (gi as MultiMeshInstance3D).multimesh.mesh
			if (gi as MultiMeshInstance3D).multimesh.instance_count > 0 and (gi as MultiMeshInstance3D).multimesh.transform_format == MultiMesh.TRANSFORM_3D:
				xf = xf * (gi as MultiMeshInstance3D).multimesh.get_instance_transform(0)
		if mesh == null or not gi.is_visible_in_tree() or gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		for s in mesh.get_surface_count():
			var mat: Material = gi.material_override
			if mat == null and gi is MeshInstance3D:
				mat = (gi as MeshInstance3D).get_surface_override_material(s)
			if mat == null:
				mat = mesh.surface_get_material(s)
			if not (mat is ShaderMaterial) or (mat as ShaderMaterial).shader == null:
				continue
			var ps := pairs((mat as ShaderMaterial).shader.code)
			if ps.is_empty() or (mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES):
				continue
			var arr := mesh.surface_get_arrays(s)
			if arr[Mesh.ARRAY_NORMAL] == null:
				continue
			var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			if idx == null or (idx as PackedInt32Array).is_empty():
				idx = PackedInt32Array(range(vs.size()))
			for p: String in ps:
				var i := "xyz".find(p[0])
				var j := "xyz".find(p[1])
				var other := 3 - i - j
				var area := 0.0
				var most := 0.0
				var at := Vector3.ZERO
				var way := Vector3.UP
				for t in range(0, idx.size() - 2, 3):
					var tied := true
					for k in 3:
						var n := ns[idx[t + k]]
						var v := absf(n[i])
						# (a face that looks mostly along the third axis is asked about that first, or shows both as slivers)
						if absf(v - absf(n[j])) > TIE or v < 0.3 or absf(n[other]) > 0.7:
							tied = false
							break
					if not tied:
						continue
					var a := xf * vs[idx[t]]
					var a2 := (xf * vs[idx[t + 1]] - a).cross(xf * vs[idx[t + 2]] - a).length() * 0.5
					area += a2
					if a2 > most:
						most = a2
						at = (a + xf * vs[idx[t + 1]] + xf * vs[idx[t + 2]]) / 3.0
						way = (xf.basis * ns[idx[t]]).normalized()
				if area > LEAST:
					out.append({"what": "tied projection", "at": at, "size": sqrt(area), "src": "%s/surface %d" % [b.get_path_to(gi), s],
							"from": "facing (%.2f, %.2f, %.2f): its shader weighs %s with no bias" % [way.x, way.y, way.z, p], "cam": [at + way, at]})
	return out
