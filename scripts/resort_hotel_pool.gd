# The hotel's pool (kind resort_pool, see resort_hotel.gd): a kidney of little glass tiles behind a broad stone rim, its bay to the front (+z).
# You wade in it: the floor is at 0.03 m, the water (or thin lava) at 0.2 is no solid; the rim's top is at 0.28.
extends RefCounted

const S = preload("res://scripts/resort_hotel_shapes.gd")
const SH = preload("res://scripts/resort_hotel_shaders.gd")
const UP := Vector3.UP

const BED := 0.03
const LEVEL := 0.2
const RIM := 0.28
const LOOKS := [
	{"stone": "#f2e8d6", "sign": "#a5683a", "board": "#1fa9a6", "ink": "#fff5e2", "chrome": "#dde2e6", "tiles": ["#eafcf6", "#1fbcc6", "#c4140a", "#ffc21f", "#1f6f9a"]},
	{"stone": "#5a4a47", "sign": "#3a2a25", "board": "#a3241a", "ink": "#ffd9a0", "chrome": "#8d8078", "tiles": ["#d9a07a", "#4a1512", "#ff5a1f", "#ffa53a", "#1c1112"]},
]


# The pool's edge as [core, normal], n points round (from +x toward +z).
static func _edge(n: int) -> Array:
	var at := func(t: float) -> Vector3:
		var x := 4.85 * signf(cos(t)) * pow(absf(cos(t)), 0.88)
		var z := 2.6 * signf(sin(t)) * pow(absf(sin(t)), 0.94)
		if z > 0.0:
			z -= 0.95 * exp(-pow(x / 1.55, 2.0)) * smoothstep(0.0, 1.6, z)
		return Vector3(x, 0.0, z)
	var out := []
	for i in n + 1:
		var t := TAU * (i % n) / n
		var d: Vector3 = at.call(t + 0.02) - at.call(t - 0.02)
		out.append([at.call(t), Vector3(d.z, 0.0, -d.x).normalized()])
	return out


static func build(look: int) -> Dictionary:
	var P := {}
	for key: String in LOOKS[look]:
		var v = LOOKS[look][key]
		P[key] = Color(v) if v is String else (v as Array).map(func(c): return Color(c))
	var k := S.K.new()
	var s: SurfaceTool = k.s
	var ink := Color.WHITE
	var plan := _edge(80)
	k.band(plan, [[0.6, -0.02, ink, false, SH.TESSERA], [0.6, 0.195, P["stone"], true, SH.COPING], [0.645, 0.2], [0.665, 0.222], [0.665, 0.25], [0.645, 0.272], [0.61, RIM], [0.02, RIM], [-0.015, 0.272], [-0.032, 0.25],
			[-0.032, 0.228], [-0.015, 0.212], [0.0, 0.21, ink, true, SH.TESSERA], [0.0, BED - 0.01]])
	var flat := PackedVector2Array()
	for i in plan.size() - 1:
		var p: Vector3 = plan[i][0]
		flat.append(Vector2(p.x, p.z))
	var idx := Geometry2D.triangulate_polygon(flat)
	var wt := SurfaceTool.new()
	wt.begin(Mesh.PRIMITIVE_TRIANGLES)
	k.m(SH.POOL_FLOOR)
	k.grp(s)
	for i in range(0, idx.size(), 3):
		var t := [flat[idx[i]], flat[idx[i + 1]], flat[idx[i + 2]]]
		k.tri(s, Vector3(t[0].x, BED, t[0].y), Vector3(t[1].x, BED, t[1].y), Vector3(t[2].x, BED, t[2].y), ink, UP, t[0], t[1], t[2])
		if (t[1] - t[0]).cross(t[2] - t[0]) < 0.0:   # (clockwise seen from above)
			t = [t[0], t[2], t[1]]
		for v: Vector2 in t:
			wt.set_normal(UP)
			wt.add_vertex(Vector3(v.x, LEVEL, v.y))
	# solids: the rim piece by piece, the floor in strips that are nearly convex
	var rough := _edge(40)
	k.wall(rough, -0.02, 0.655, -0.1, RIM)
	var n := 12
	for i in n:
		var x0 := lerpf(-4.95, 4.95, float(i) / n)
		var x1 := lerpf(-4.95, 4.95, (i + 1.0) / n)
		for bit: PackedVector2Array in Geometry2D.intersect_polygons(flat, PackedVector2Array([Vector2(x0, -9), Vector2(x1, -9), Vector2(x1, 9), Vector2(x0, 9)])):
			var p := []
			for v in bit:
				p.append(Vector3(v.x, BED, v.y))
				p.append(Vector3(v.x, -0.15, v.y))
			k.hull(p)
	# the way in for the dignified: two chrome rails over the left end, and a step nobody needs
	k.m(SH.CHROME)
	for sg: float in [-1.0, 1.0]:
		var z := sg * 0.43
		var line := [Vector3(-5.3, RIM - 0.02, z), Vector3(-5.3, 0.76, z)]
		for i in range(1, 9):
			var a := PI - PI * i / 8.0
			line.append(Vector3(-5.005 + cos(a) * 0.295, 0.76 + sin(a) * 0.24, z))
		line.append(Vector3(-4.71, BED - 0.01, z))
		k.tube(s, line, 0.026, P["chrome"], 10)
		k.lathe(s, [[0.06, RIM - 0.005, P["chrome"]], [0.06, RIM + 0.012], [0.045, RIM + 0.022], [0.026, RIM + 0.024]], 12, Vector3(-5.3, 0.0, z))
		k.box_shape(Vector3(-5.005, 0.62, z), Vector3(0.64, 0.8, 0.06))
	k.cbox(s, Vector3(-4.71, 0.115, 0.0), Vector3(0.1, 0.022, 0.84), 0.006, P["chrome"])
	# the sign on the far rim
	var at := Vector3(0.0, 0.0, -2.9)
	k.m(SH.WOOD)
	for sg: float in [-1.0, 1.0]:
		k.board(s, at + Vector3(sg * 0.6, 0.76, -0.03), Vector3(0.07, 1.0, 0.07), P["sign"].darkened(0.1), Basis(), 0.012)
	k.board(s, at + Vector3(0.0, 0.95, 0.03), Vector3(1.5, 0.62, 0.05), P["sign"], Basis(), 0.016)
	k.m(SH.PAINT)
	k.bx(at + Vector3(0.0, 0.95, 0.045), Vector3(1.4, 0.53, 0.032), P["board"])
	var y := 1.075
	for w: String in ["NO", "AFTERLIFEGUARD", "ON DUTY"]:
		k.words(w, Transform3D(Basis(), at + Vector3(0.0, y, 0.061)), 0.105, 0.1, 0.006, P["ink"], null, 0.16, false, 16.0)
		y -= 0.165
	for sg: float in [-1.0, 1.0]:
		k.torus(s, at + Vector3(sg * 0.42, 1.13, 0.066), Vector3(0.0, 0.55, 1.0), 0.06, 0.009, (P["tiles"] as Array)[3], 14, 5)
	k.box_shape(at + Vector3(0.0, 0.77, 0.0), Vector3(1.5, 0.98, 0.13))
	var mesh := ArrayMesh.new()
	s.index()
	s.generate_normals()
	s.commit(mesh)
	mesh.surface_set_material(0, SH.solid("pool%d" % look, P["tiles"], 0.0, Vector3.ZERO, Vector3.ZERO, float(look)))
	wt.index()
	wt.commit(mesh)
	mesh.surface_set_material(1, SH.lava() if look == 1 else SH.water())
	return {"mesh": mesh, "shapes": k.shapes}


static func materials() -> Array:
	var out := [SH.water(), SH.lava()]
	for look in 2:
		out.append(SH.solid("pool%d" % look, (LOOKS[look]["tiles"] as Array).map(func(c): return Color(c)), 0.0, Vector3.ZERO, Vector3.ZERO, float(look)))
	return out
