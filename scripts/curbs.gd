# Curbs (Sara, Nov 27: "add curbs - straight and 90 degree curves"). Map pieces of type "building" (kinds
# "curb" and "curb_corner"), placed, turned, resized and coloured in Creative like the signs. Solid: you can
# step up onto it.
# Since Nov 28 it IS the kerb the road pieces have built in (Sara: "make the curb match the built in curbs on
# the various street pieces"), measured off city/road_straight: 0.45 m wide and 0.45 m tall, flat on top for
# 0.315 m, then sloping down 0.14 m to the road's surface (0.31 m up) and straight down from there; the same
# smooth blue-grey concrete, the top a shade lighter than the faces, crisp edges. Set against the end or side
# of a road piece it carries the road's own kerb on. (It was a 0.25 x 0.18 m rounded, rough white stone.) The
# sloped side is +z for the straight one and the outside of the curve for the corner. Beside a thin asphalt or
# parking block, make it lower with T.
extends RefCounted

const Surfaces = preload("res://scripts/surfaces.gd")

const KINDS := {"curb": "Curb (straight)", "curb_corner": "Curb (90° corner)"}
const W := 0.45
const H := 0.45
const SLOPE := 0.135     # how far the sloped face runs across
const ROAD := 0.31       # the road's surface: where the slope comes down to
const LENGTH := 2.0
const RADIUS := 1.5      # the corner's middle radius

static var _cache := {}


static func size(kind: String) -> Vector3:
	if kind == "curb_corner":
		return Vector3(RADIUS + W * 0.5, H, RADIUS + W * 0.5)
	return Vector3(LENGTH, H, W)


static func make(kind: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Curb"
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(kind)
	if not _cache.has("mat"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.9   # (smooth cast concrete, like the road's: no stone texture)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED   # (Sara, Nov 29: a curb seen from underneath or inside was see-through)
		_cache["mat"] = m
	mi.material_override = _cache["mat"]
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var path := _path(kind)
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(a.distance_to(b) + 0.02, H, W)
		cs.shape = box
		cs.transform = Transform3D(Basis(Vector3.UP, -atan2(b.z - a.z, b.x - a.x)), (a + b) * 0.5 + Vector3.UP * H * 0.5)
		body.add_child(cs)
	root.add_child(body)
	return root


# The curb's centre line: straight along x, or a quarter circle (from +x round to +z), centred on its footprint.
static func _path(kind: String) -> Array:
	var out := []
	if kind == "curb_corner":
		var n := 24
		var off := Vector3(-(RADIUS + W * 0.5) * 0.5, 0, -(RADIUS + W * 0.5) * 0.5)
		for k in n + 1:
			var a := PI * 0.5 * k / n
			out.append(Vector3(cos(a) * RADIUS, 0, sin(a) * RADIUS) + off)
		return out
	return [Vector3(-LENGTH * 0.5, 0, 0), Vector3(LENGTH * 0.5, 0, 0)]


# One continuous piece (Sara, Nov 28: "make the curved curb look just like the straight one, but curved - one
# continuous piece, not individual pavers"): the section is swept round the path with the normals worked out, so
# the curve shades as one smooth sweep while the kerb's own edges stay crisp. (It used to be built a segment at a
# time, each with its own flat faces.)
static func _mesh(kind: String) -> ArrayMesh:
	if _cache.has(kind):
		return _cache[kind]
	var path := _path(kind)
	# the cross-section (across, up), across = + toward the road side
	var prof := [Vector2(-W * 0.5, 0.0), Vector2(-W * 0.5, H), Vector2(W * 0.5 - SLOPE, H), Vector2(W * 0.5, ROAD), Vector2(W * 0.5, 0.0)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Color("7d878c")     # the road kerb's top; its faces are 70797e
	var face := Color("70797e")
	# which way "across" points at each point of the path: +z for the straight one, outward for the corner
	var acr := []
	for i in path.size():
		var across := Vector3(0, 0, 1)
		if kind == "curb_corner":
			var a0: Vector3 = path[maxi(i - 1, 0)]
			var a1: Vector3 = path[mini(i + 1, path.size() - 1)]
			var dir := (a1 - a0).normalized()
			across = Vector3(dir.z, 0, -dir.x)
		acr.append(across)
	for i in path.size() - 1:
		for k in prof.size() - 1:
			var p0: Vector2 = prof[k]
			var p1: Vector2 = prof[k + 1]
			var e := (p1 - p0).normalized()
			# this face's OUTWARD normal, in the section (the profile runs clockwise in (across, up)). (Dec 10, "Curb
			# (straight) will not recolor ... other curbs have the same issue": it was the inward one, so every face
			# was wound inside out. The two-sided material hid that, but Creative's colour and the wear looks are an
			# overlay drawn on front faces only (Models.tint / grime_for: cull_back), so they never showed.)
			var n2 := Vector2(-e.y, e.x)
			var col := top if k == 1 else face
			var pts := []
			var nrm := []
			for end in [i, i + 1]:
				var at: Vector3 = path[end]
				var ac: Vector3 = acr[end]
				for pp in [p0, p1]:
					pts.append(at + ac * (pp as Vector2).x + Vector3.UP * (pp as Vector2).y)
					nrm.append((ac * n2.x + Vector3.UP * n2.y).normalized())
			# pts: [a0, a1, b0, b1]
			for tri in [[0, 2, 3], [0, 3, 1]]:
				var order: Array = tri
				var out: Vector3 = nrm[0]
				if ((pts[order[1]] as Vector3) - (pts[order[0]] as Vector3)).cross((pts[order[2]] as Vector3) - (pts[order[0]] as Vector3)).dot(out) > 0.0:
					order = [tri[0], tri[2], tri[1]]
				for v in order:
					st.set_normal(nrm[v])
					st.set_color(col)
					st.add_vertex(pts[v])
	# the two ends
	for e in [[0, -1.0], [path.size() - 1, 1.0]]:
		var at: Vector3 = path[e[0]]
		var ac: Vector3 = acr[e[0]]
		# (outward: back along the path at its start, on along it at its end; the corner's were turned inward too)
		var dir := Vector3(-ac.z, 0, ac.x) * float(e[1])
		if kind != "curb_corner":
			dir = Vector3(float(e[1]), 0, 0)
		var pts := []
		for v in prof:
			pts.append(at + ac * (v as Vector2).x + Vector3.UP * (v as Vector2).y)
		for k in range(1, pts.size() - 1):
			var order := [0, k, k + 1]
			if ((pts[k] as Vector3) - (pts[0] as Vector3)).cross((pts[k + 1] as Vector3) - (pts[0] as Vector3)).dot(dir) > 0.0:
				order = [0, k + 1, k]
			for v in order:
				st.set_normal(dir)
				st.set_color(face)
				st.add_vertex(pts[v])
	_cache[kind] = st.commit()
	return _cache[kind]


static func _quad(st: SurfaceTool, q: Array, col: Color, out: Vector3) -> void:
	_tri(st, q[0], q[1], q[2], col, out)
	_tri(st, q[0], q[2], q[3], col, out)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var t := b
		b = c
		c = t
	for v in [a, b, c]:
		st.set_color(col)
		st.add_vertex(v)
