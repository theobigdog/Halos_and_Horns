# The town buildings' front-door handles (Ted, Dec 3: they "don't look right. Can we adjust them to look more like
# real door handles/knobs?"). Each KayKit town building's front door had a 12 cm eight-sided lump in the frame's
# orange, stuck flat on the door just under hip height. Models cuts that lump out of the building (cut()) and puts
# one of these where it was: a brass lever handle as a shop door has one. A tall narrow backplate with a keyhole
# under the lever, a round rose, and the lever on its neck, bent back toward the middle of the door, its end
# turned down a little. About a metre off the floor.
#   cut(arrays, found)   drop a door's knob from a surface's arrays (mesh space); found gets each knob's AABB
#   make(knob, scale)    the handle, as a MeshInstance3D to sit beside the building's mesh (same space)
extends RefCounted

const BRASS := Color(0.8, 0.62, 0.3)
const DARK := Color(0.07, 0.05, 0.04)
const RAISE := 0.2     # the lever sits this much (m) above where the knob was (it was at 0.82 m)


# Every knob in a surface: a small rounded lump (at least 24 triangles, under 20 cm and roughly as deep as wide)
# found by its connected faces. Its triangles are folded flat (not drawn); their boxes go into `found`.
# `metres`: how many metres one unit of the mesh is.
static func cut(arrays: Array, metres: float, found: Array) -> void:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx = arrays[Mesh.ARRAY_INDEX]
	if idx == null or (idx as PackedInt32Array).is_empty():
		return
	var index: PackedInt32Array = idx
	# weld by position: the faces of one lump share corners
	var weld := {}
	var rep := PackedInt32Array()
	rep.resize(verts.size())
	for i in verts.size():
		var k := Vector3i((verts[i] * 10000.0).round())
		if not weld.has(k):
			weld[k] = i
		rep[i] = weld[k]
	var parent := []   # (an Array, not a packed one: the lambda below must share it, not copy it)
	parent.resize(verts.size())
	for i in verts.size():
		parent[i] = i
	var find := func(x: int) -> int:
		while parent[x] != x:
			parent[x] = parent[parent[x]]
			x = parent[x]
		return x
	var tris := index.size() / 3
	for t in tris:
		var a: int = find.call(rep[index[t * 3]])
		for j in [1, 2]:
			var b: int = find.call(rep[index[t * 3 + j]])
			if a != b:
				parent[b] = a
	var comps := {}
	for t in tris:
		var r: int = find.call(rep[index[t * 3]])
		if not comps.has(r):
			comps[r] = []
		comps[r].append(t)
	for r in comps:
		var ts: Array = comps[r]
		if ts.size() < 24:
			continue
		var box := AABB(verts[index[ts[0] * 3]], Vector3.ZERO)
		for t: int in ts:
			for j in 3:
				box = box.expand(verts[index[t * 3 + j]])
		var s := box.size * metres
		if s[s.max_axis_index()] > 0.2 or s[s.min_axis_index()] < 0.05 or s[s.max_axis_index()] > s[s.min_axis_index()] * 1.6:
			continue
		found.append(box)
		for t: int in ts:   # (folded to a point: nothing left to draw)
			index[t * 3 + 1] = index[t * 3]
			index[t * 3 + 2] = index[t * 3]
	arrays[Mesh.ARRAY_INDEX] = index


static var _mesh: ArrayMesh
static var _mat: StandardMaterial3D


# The handle for a knob that was in `knob` (mesh space, the door facing +z, its hinge side at -x: so on every one
# of the eight buildings), `metres` per mesh unit.
#   `metres`: per mesh unit at the model's own size (the handle's height above the old knob grows with the
#   building); `per`: per mesh unit along each axis as the piece stands, so a stretched building still gets a
#   true-size, unstretched handle.
static func make(knob: AABB, metres: float, per := Vector3.ZERO) -> MeshInstance3D:
	if per == Vector3.ZERO:
		per = Vector3.ONE * metres
	if _mesh == null:
		_mesh = _build()
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.metallic = 0.85
		_mat.roughness = 0.3
	var mi := MeshInstance3D.new()
	mi.name = "DoorHandle"
	mi.mesh = _mesh
	mi.material_override = _mat
	mi.set_meta("no_collide", true)
	var c := knob.get_center()
	mi.position = Vector3(c.x, c.y + RAISE / metres, knob.position.z)   # (on the door's face)
	mi.scale = Vector3(1.0 / per.x, 1.0 / per.y, 1.0 / per.z)
	return mi


# Built in metres round the lever's pivot on the door's face: +z out of the door, the lever toward -x.
static func _build() -> ArrayMesh:
	var KP = load("res://scripts/kitchen_parts.gd")
	var CP = load("res://scripts/classic_props.gd")
	var st: SurfaceTool = KP.begin()
	# the backplate: 5 x 24 cm, a centimetre thick, its corners rounded; the lever near its top
	KP.sb(st, Vector3(0, -0.07, 0.005), Vector3(0.05, 0.24, 0.01), 0.004, BRASS)
	# the keyhole under the lever: a round top over a slot, set into the plate
	var out := Basis(Vector3.RIGHT, PI * 0.5)   # (a lathe turns round y: this turns its y out of the door)
	KP.into(st, Transform3D(out, Vector3(0, -0.15, 0.0102)), func(t: SurfaceTool):
		KP.lathe(t, [[0.0, 0.0, DARK], [0.0055, 0.0], [0.0055, 0.0004], [0.0, 0.0004]], Vector3.ZERO, 16))
	KP.hbox(st, Vector3(0, -0.159, 0.0104), Vector3(0.004, 0.014, 0.0008), DARK)
	# the rose: a round boss the lever turns in, and its neck
	KP.into(st, Transform3D(out, Vector3(0, 0, 0.01)), func(t: SurfaceTool):
		KP.lathe(t, [[0.0, 0.0, BRASS], [0.022, 0.0], [0.022, 0.004], [0.017, 0.009], [0.0095, 0.012], [0.0085, 0.036], [0.0, 0.036]], Vector3.ZERO, 24))
	# the lever: out on its neck, round the bend, back along the door, its end turned down and rounded off
	var pts := [Vector3(0, 0, 0.03), Vector3(0, 0, 0.042)]
	for p: Vector3 in KP.arc(Vector3(-0.012, 0, 0.042), Vector3(1, 0, 0), Vector3(0, 0, 1), 0.012, 0.0, PI * 0.5, 6):
		pts.append(p)
	pts.append_array([Vector3(-0.05, -0.001, 0.054), Vector3(-0.095, -0.004, 0.053), Vector3(-0.118, -0.011, 0.051)])
	KP.tube(st, pts, 0.0075, BRASS, 12)
	KP.blob(st, Vector3(-0.121, -0.02, 0.0505), Vector3(0.0085, 0.0095, 0.0085), BRASS)
	return CP._end(st, true)
