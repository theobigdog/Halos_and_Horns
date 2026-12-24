# The backs of things in the street: road signs seen from behind, straw and tiled roofs, the walls behind the town's
# houses, the open dumpster. The files that own these pieces call in here (road_signs.gd, house_cottage.gd,
# cloud_houses.gd, town_buildings.gd, holy_houses/town_*.gd, hollow_buildings.gd, wayside_shrine.gd).
#
# Built with fine_kit.gd: k is a Dictionary, bucket name -> SurfaceTool (FK.s(k, "b_sheet")). Buckets named "b_*" are
# this file's own substances (MODES: modes 160 to 164 of fine_shaders.gd's SOLID); "x_*" are the kit's.
#   b_sheet    metal outdoors. alpha 1 zinc in its flakes, 0.7 bare aluminium plate, 0.4 a post's face punched with holes
#              (u metres across from its middle, v up), 0.1 a dark inside; UV2.y a seed, 1 more: rusty
# No global random numbers, no instance uniforms: every copy of a thing is the same.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const FK = preload("res://scripts/fine_kit.gd")

const MODES := {"b_sheet": 160}

static var _mats := {}
static var _made := {}   # finished meshes by what they are


static func owns(bucket: String) -> bool:
	return bucket.begins_with("b_")


static func material(bucket: String) -> Material:
	var b := bucket.get_slice(":", 0)
	if not owns(b):
		return FK.material(b)
	if not _mats.has(b):
		var m := ShaderMaterial.new()
		m.shader = (FK.material("x_moist") as ShaderMaterial).shader   # (the kit's one shader: nothing new to warm up)
		m.set_shader_parameter("mode", MODES[b])
		_mats[b] = m
	return _mats[b]


static func finish(k: Dictionary) -> Dictionary:
	var out := {}
	for b: String in k:
		out[b] = CP._end(k[b], true)
	return out


# The meshes of k, under root: one a bucket, looks only, without models.gd's blotches of grime (they have wear of their own).
static func put(root: Node3D, meshes: Dictionary, prefix := "") -> void:
	for b: String in meshes:
		var mi := MeshInstance3D.new()
		mi.name = prefix + b
		mi.mesh = meshes[b]
		mi.material_override = material(b)
		mi.set_meta("clean", true)
		mi.set_meta("no_collide", true)
		root.add_child(mi)


# ---------------------------------------------------------------- outlines

# A polygon's corners rounded to radius r (n steps a corner).
static func rounded(pts: Array, r: float, n := 4) -> Array:
	if r <= 0.0:
		return pts.duplicate()
	var out := []
	var m := pts.size()
	for i in m:
		var p: Vector2 = pts[i]
		var a := ((pts[(i - 1 + m) % m] as Vector2) - p).normalized()
		var b := ((pts[(i + 1) % m] as Vector2) - p).normalized()
		var half := absf(a.angle_to(b)) * 0.5
		var back := r / tan(half)
		var c := p + (a + b).normalized() * (r / sin(half))
		var p0 := p + a * back - c
		var p1 := p + b * back - c
		var turn := p0.angle_to(p1)
		for j in n + 1:
			out.append(c + p0.rotated(turn * j / n))
	return out


# Between two outlines of as many corners: a list of quads.
static func ring_between(outer: Array, inner: Array) -> Array:
	var out := []
	var m := outer.size()
	for i in m:
		var j := (i + 1) % m
		out.append([outer[i], outer[j], inner[j], inner[i]])
	return out


# A stroke of changing width along pts, round at its ends and joints: pts [[Vector2, half width], ...] -> one outline.
static func limb(pts: Array, n := 7) -> PackedVector2Array:
	var all := PackedVector2Array()
	for i in pts.size() - 1:
		var a: Vector2 = pts[i][0]
		var b: Vector2 = pts[i + 1][0]
		var hull := PackedVector2Array()
		for j in n * 2:
			var d := Vector2.from_angle(TAU * j / (n * 2))
			hull.append(a + d * float(pts[i][1]))
			hull.append(b + d * float(pts[i + 1][1]))
		hull = Geometry2D.convex_hull(hull)
		hull.remove_at(hull.size() - 1)
		all = hull if all.is_empty() else join([all, hull])[0]
	return all


# Outlines that overlap, joined into as few as can be (a hole left inside one is lost: draw so that none is).
static func join(polys: Array) -> Array:
	var out: Array = [polys[0]]
	for i in range(1, polys.size()):
		var p: PackedVector2Array = polys[i]
		var rest := []
		for q: PackedVector2Array in out:
			var got := Geometry2D.merge_polygons(q, p)
			var solid := []
			for g: PackedVector2Array in got:
				if not Geometry2D.is_polygon_clockwise(g):
					solid.append(g)
			if solid.size() == 1:
				p = solid[0]
			else:
				rest.append(q)
		rest.append(p)
		out = rest
	return out


# The triangles of an outline, each an Array of three corners (road_signs.gd _flat takes them as they are).
static func cut_up(poly: PackedVector2Array) -> Array:
	var ix := Geometry2D.triangulate_polygon(poly)
	var out := []
	for i in range(0, ix.size(), 3):
		out.append([poly[ix[i]], poly[ix[i + 1]], poly[ix[i + 2]]])
	return out


# Words as triangles, in plain sign lettering, `h` as a Label3D of that size was drawn, centred on c and turned:
# paint that lies on a sign's face, where a Label3D hangs in front of it.
static func words(s: String, h: float, c: Vector2, turn := 0.0) -> Array:
	var key := "words|" + s
	if not _made.has(key):
		var tm := TextMesh.new()
		tm.text = s
		tm.font = load("res://assets/fonts/Inter-SemiBold.otf")   # (made bolder by FontVariation, its N, M, A and W come out empty)
		tm.font_size = 96
		tm.pixel_size = 1.0 / 96.0
		tm.depth = 0.0
		tm.curve_step = 5.0
		_made[key] = tm.get_mesh_arrays()
	var arr: Array = _made[key]
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix = arr[Mesh.ARRAY_INDEX]
	var n: int = ix.size() if ix != null else v.size()
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for p in v:
		lo = lo.min(Vector2(p.x, p.y))
		hi = hi.max(Vector2(p.x, p.y))
	var mid := (lo + hi) * 0.5
	var out := []
	for i in range(0, n, 3):
		var t := []
		for j in 3:
			var p: Vector3 = v[ix[i + j] if ix != null else i + j]
			t.append(c + ((Vector2(p.x, p.y) - mid) * h * 1.15).rotated(turn))
		out.append(t)
	return out


# ---------------------------------------------------------------- solid shapes

# An outline (x, y) pushed along z from z0 to z1, landed by xf. Runs of corners that turn less than `soft` radians share
# their shading. UVs in metres: a cap its own x and y, a side round the outline and along z. caps: 1 at z0, 2 at z1.
static func extrude(st: SurfaceTool, poly: Array, z0: float, z1: float, xf: Transform3D, col: Color, seed := 0.0, caps := 3, soft := 0.5) -> void:
	var m := poly.size()
	var ccw := not Geometry2D.is_polygon_clockwise(PackedVector2Array(poly))
	var along := 0.0
	FK.grp(st, seed)
	for i in m:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % m]
		var d := (b - a).normalized()
		var was := (a - (poly[(i - 1 + m) % m] as Vector2)).normalized()
		if absf(was.angle_to(d)) > soft:
			FK.grp(st, seed)
		var out := Vector2(d.y, -d.x) * (1.0 if ccw else -1.0)
		var len := a.distance_to(b)
		FK.quad(st, [xf * Vector3(a.x, a.y, z0), col, Vector2(along, z0)], [xf * Vector3(b.x, b.y, z0), col, Vector2(along + len, z0)],
				[xf * Vector3(b.x, b.y, z1), col, Vector2(along + len, z1)], [xf * Vector3(a.x, a.y, z1), col, Vector2(along, z1)], xf.basis * Vector3(out.x, out.y, 0))
		along += len
	var tris := []
	for e in 2:
		if not caps & (1 << e):
			continue
		if tris.is_empty():
			tris = cut_up(PackedVector2Array(poly))
		FK.grp(st, seed)
		var z := z0 if e == 0 else z1
		for t: Array in tris:
			var c := t.map(func(p: Vector2) -> Array: return [xf * Vector3(p.x, p.y, z), col, p])
			FK.tri(st, c[0], c[1], c[2], xf.basis * Vector3(0, 0, -1.0 if e == 0 else 1.0))


# A strip of sheet metal, `t` thick, bent along pts (an open line in x, y; its left side is where the thickness goes).
static func bent(pts: Array, t: float) -> Array:
	var side := []
	var m := pts.size()
	for i in m:
		var p: Vector2 = pts[i]
		var d0 := (p - (pts[i - 1] as Vector2)).normalized() if i > 0 else ((pts[1] as Vector2) - p).normalized()
		var d1 := ((pts[i + 1] as Vector2) - p).normalized() if i < m - 1 else d0
		var nr := Vector2(-(d0 + d1).y, (d0 + d1).x).normalized()
		side.append(p + nr * t / maxf(nr.dot(Vector2(-d1.y, d1.x)), 0.4))
	side.reverse()
	return pts + side


# A turned thing standing out along `out` from `at` (a washer, a rivet's head): prof as FK.turn's.
static func stud(st: SurfaceTool, at: Vector3, out: Vector3, prof: Array, n: int, seed := 0.0) -> void:
	FK.into(st, Transform3D(_up_to(out), at), func(t: SurfaceTool) -> void: FK.turn(t, prof, n, seed))


static func _up_to(out: Vector3) -> Basis:
	if out.dot(Vector3.UP) > 0.999:
		return Basis()
	if out.dot(Vector3.UP) < -0.999:
		return Basis(Vector3.RIGHT, PI)
	return Basis(Vector3.UP.cross(out).normalized(), Vector3.UP.angle_to(out))


# A hexagon head or nut on a washer, r across its corners, tall h; over: how much of the bolt's end stands out of it.
static func hexbolt(st: SurfaceTool, at: Vector3, out: Vector3, r: float, h: float, col: Color, turn := 0.3, over := 0.0, seed := 0.0) -> void:
	var b := _up_to(out) * Basis(Vector3.UP, turn)
	stud(st, at, out, [[r * 1.42, 0.0, col], [r * 1.4, 0.0022], [r * 0.8, 0.0022]], 14, seed)
	var c2 := col.darkened(0.08)
	var y0 := 0.002
	var pt := func(j: int, rr: float, y: float) -> Vector3:
		var a := TAU * j / 6.0
		return at + b * Vector3(cos(a) * rr, y, sin(a) * rr)
	for j in 6:
		FK.grp(st, seed)
		var out2 := b * Vector3(cos(TAU * (j + 0.5) / 6.0), 0, sin(TAU * (j + 0.5) / 6.0))
		FK.quad(st, [pt.call(j, r, y0), c2, Vector2.ZERO], [pt.call(j + 1, r, y0), c2, Vector2.ZERO], [pt.call(j + 1, r, y0 + h * 0.86), c2, Vector2.ZERO], [pt.call(j, r, y0 + h * 0.86), c2, Vector2.ZERO], out2)
		FK.grp(st, seed)
		FK.quad(st, [pt.call(j, r, y0 + h * 0.86), col, Vector2.ZERO], [pt.call(j + 1, r, y0 + h * 0.86), col, Vector2.ZERO], [pt.call(j + 1, r * 0.8, y0 + h), col, Vector2.ZERO], [pt.call(j, r * 0.8, y0 + h), col, Vector2.ZERO], out2 + out)
	FK.grp(st, seed)
	for j in 4:
		FK.tri(st, [pt.call(0, r * 0.8, y0 + h), col, Vector2.ZERO], [pt.call(j + 1, r * 0.8, y0 + h), col, Vector2.ZERO], [pt.call(j + 2, r * 0.8, y0 + h), col, Vector2.ZERO], out)
	if over > 0.0:
		stud(st, at + out * (y0 + h - 0.001), out, [[r * 0.5, 0.0, col.darkened(0.25)], [r * 0.46, over, col, true], [0.0, over + 0.0008]], 8, seed)


# ---------------------------------------------------------------- 132: road signs

const ZINC := Color(0.80, 0.82, 0.83, 1.0)
const PLATE := Color(0.90, 0.91, 0.92, 0.7)
const POST := 0.0275      # half the post's width (road_signs.gd: a square tube)
const PLATE_Z := 0.045    # how far the plate's back stands before the post's middle
# behind each plate: its rails [height, half length] and its bolts' heights (all over the plate's foot). A bolt at a
# rail's height goes through it; the others have a sleeve of their own to the post.
const BACKS := {
	"sign_stop": {"rails": [[0.15, 0.215], [0.61, 0.215]], "bolts": [0.15, 0.61]},
	"sign_yield": {"rails": [[0.225, 0.078], [0.70, 0.33]], "bolts": [0.225, 0.70]},
	"sign_speed": {"rails": [[0.075, 0.255], [0.685, 0.255]], "bolts": [0.075, 0.685]},
	"sign_noentry": {"rails": [[0.075, 0.165], [0.665, 0.165]], "bolts": [0.075, 0.665]},
	"sign_oneway": {"rails": [[0.062, 0.395], [0.238, 0.395]], "bolts": [0.062, 0.238]},
	"sign_noparking": {"rails": [[0.068, 0.185], [0.532, 0.185]], "bolts": [0.068, 0.532]},
	"sign_crossing": {"rails": [[0.25, 0.2], [0.59, 0.2]], "bolts": [0.1, 0.74]},
	"sign_demons": {"rails": [[0.25, 0.2], [0.59, 0.2]], "bolts": [0.1, 0.74]},
	"sign_deadend": {"rails": [[0.25, 0.2], [0.59, 0.2]], "bolts": [0.1, 0.74]},
	"sign_railroad": {"rails": [[0.44, 0.225], [0.76, 0.225]], "bolts": []},
}


# All the metal of a sign but its painted face: the punched post, the plate's bare back and edge, the rails across it, the
# straps round the post, every bolt and nut. Metres, the sign's own space; `foot` the plate's foot, `h` the post's height,
# outlines: the plate's (over its foot), or the railroad sign's two boards.
static func sign_metal(kind: String, wear: int, foot: float, h: float, outlines: Array) -> ArrayMesh:
	var key := "sign|%s|%d" % [kind, 2 if wear == 2 else 0]
	if _made.has(key):
		return _made[key]
	var k := {}
	var st := FK.s(k, "b_sheet")
	var sd := 1.35 if wear == 2 else 0.35
	var zinc := ZINC if wear != 2 else Color(0.62, 0.61, 0.59, 1.0)
	var bz := zinc.darkened(0.12)
	var spec: Dictionary = BACKS[kind]
	_punched_post(st, h, zinc, sd)
	var at := Vector3(0, foot, PLATE_Z)
	if kind == "sign_railroad":
		_cross_boards(st, at, outlines, bz, sd)
	else:
		# the plate: its back and its edge (the face is painted by road_signs.gd)
		var o: Array = outlines[0]
		var pc := PLATE if wear != 2 else Color(0.66, 0.64, 0.62, 0.7)
		extrude(st, o, 0.0, 0.006, Transform3D(Basis(), at), pc, sd, 1)
	for r: Array in spec["rails"]:
		_rail(st, at + Vector3(0, float(r[0]), 0), float(r[1]), zinc, bz, sd)
		_strap(st, at + Vector3(0, float(r[0]), 0), zinc, bz, sd, (spec["bolts"] as Array).has(r[0]) or kind == "sign_railroad")
	for y: float in spec["bolts"]:
		hexbolt(st, at + Vector3(0, y, 0.0088), Vector3.BACK, 0.0105, 0.0075, Color(0.8, 0.81, 0.82, 1.0) if wear != 2 else bz, 0.35 + y, 0.0, sd)
		var railed := false
		for r: Array in spec["rails"]:
			railed = railed or absf(float(r[0]) - y) < 0.001
		if not railed:
			# its own sleeve between plate and post, a nut on a square plate washer behind
			stud(st, at + Vector3(0, y, 0.001), Vector3.FORWARD, [[0.013, 0.0, bz], [0.013, PLATE_Z - POST + 0.002]], 14, sd)
			var zb := Vector3(0, foot + y, -POST)
			extrude(st, rounded([Vector2(-0.021, -0.021), Vector2(0.021, -0.021), Vector2(0.021, 0.021), Vector2(-0.021, 0.021)], 0.004, 2), -0.004, 0.001, Transform3D(Basis(), zb), zinc, sd, 1)
			hexbolt(st, zb + Vector3(0, 0, -0.004), Vector3.FORWARD, 0.0105, 0.009, bz, 0.8 - y, 0.008, sd)
	_made[key] = CP._end(st, true)
	return _made[key]


# The post: a square tube with rolled corners, holes punched up all four faces (drawn by the shader), its cut end open.
static func _punched_post(st: SurfaceTool, h: float, col: Color, sd: float) -> void:
	var c := 0.006
	var o := POST
	var face := Color(col, 0.4)
	for f in 4:
		var b := Basis(Vector3.UP, PI * 0.5 * f)
		FK.grp(st, sd)
		FK.quad(st, [b * Vector3(-o + c, 0, o), face, Vector2(-o + c, 0)], [b * Vector3(o - c, 0, o), face, Vector2(o - c, 0)],
				[b * Vector3(o - c, h, o), face, Vector2(o - c, h)], [b * Vector3(-o + c, h, o), face, Vector2(-o + c, h)], b * Vector3.BACK)
		FK.grp(st, sd)   # (the corner after it, in two)
		var arc := [Vector3(o - c, 0, o), Vector3(o - c * 0.29, 0, o - c * 0.29), Vector3(o, 0, o - c)]
		for i in 2:
			var p: Vector3 = arc[i]
			var q: Vector3 = arc[i + 1]
			FK.quad(st, [b * p, col, Vector2(0, 0)], [b * q, col, Vector2(0.004, 0)], [b * (q + Vector3(0, h, 0)), col, Vector2(0.004, h)], [b * (p + Vector3(0, h, 0)), col, Vector2(0, h)], b * (p + q))
	# the open end: the wall's thickness, and a little way down inside
	var ring := func(r: float, y: float) -> Array:
		var out := []
		for q: Vector2 in rounded([Vector2(-r, -r), Vector2(r, -r), Vector2(r, r), Vector2(-r, r)], maxf(0.006 - (o - r), 0.002), 2):
			out.append(Vector3(q.x, y, q.y))
		return out
	var a: Array = ring.call(o, h)
	var i0: Array = ring.call(o - 0.003, h)
	var i1: Array = ring.call(o - 0.003, h - 0.03)
	var dark := Color(0.09, 0.09, 0.1, 0.1)
	FK.grp(st, sd)
	for j in a.size():
		var jj := (j + 1) % a.size()
		FK.quad(st, [a[j], col, Vector2.ZERO], [a[jj], col, Vector2.ZERO], [i0[jj], col, Vector2.ZERO], [i0[j], col, Vector2.ZERO], Vector3.UP)
	FK.grp(st, sd)
	for j in a.size():
		var jj := (j + 1) % a.size()
		var mid: Vector3 = ((i0[j] as Vector3) + i0[jj]) * 0.5
		FK.quad(st, [i0[j], dark, Vector2.ZERO], [i0[jj], dark, Vector2.ZERO], [i1[jj], dark, Vector2.ZERO], [i1[j], dark, Vector2.ZERO], Vector3(-mid.x, 0, -mid.z))
	FK.grp(st, sd)
	for j in range(1, a.size() - 1):
		FK.tri(st, [i1[0], dark, Vector2.ZERO], [i1[j], dark, Vector2.ZERO], [i1[j + 1], dark, Vector2.ZERO], Vector3.UP)


# A rail of folded sheet along a plate's back, between it and the post: two flanges riveted to the plate, a raised middle.
static func _rail(st: SurfaceTool, at: Vector3, half: float, zinc: Color, bz: Color, sd: float) -> void:
	var d := PLATE_Z - POST - 0.0004
	var line := [Vector2(-0.036, 0.0006), Vector2(-0.0185, 0.0006), Vector2(-0.0145, -d + 0.0026), Vector2(0.0145, -d + 0.0026), Vector2(0.0185, 0.0006), Vector2(0.036, 0.0006)]
	# (drawn in (y, z), pushed along x; the sheet's thickness goes to the back)
	var poly := bent(line, 0.0026)
	for i in poly.size():
		poly[i] = Vector2((poly[i] as Vector2).x, minf((poly[i] as Vector2).y, 0.0006))
	# the thickness must go away from the plate
	var away := bent(line.map(func(p: Vector2) -> Vector2: return Vector2(p.x, -p.y)), 0.0026).map(func(p: Vector2) -> Vector2: return Vector2(p.x, -p.y))
	extrude(st, away, -half, half, Transform3D(Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT), at), zinc, sd)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var x: float = sx * (half - 0.022)
			stud(st, at + Vector3(x, sy * 0.0275, -0.0018), Vector3.FORWARD, [[0.0064, 0.0, bz], [0.005, 0.0024], [0.0, 0.0038]], 8, sd)


# A strap round the post's back, its ears bolted to the rail.
static func _strap(st: SurfaceTool, at: Vector3, zinc: Color, bz: Color, sd: float, through: bool) -> void:
	var t := 0.003
	var p := POST + 0.0006
	var zr := -(PLATE_Z - POST) - 0.0002          # the rail's outer face
	var zb := -PLATE_Z - POST - 0.0006            # the post's back
	var line := [Vector2(-p - 0.034, zr), Vector2(-p - 0.003, zr), Vector2(-p, zr - 0.003), Vector2(-p, zb + 0.007), Vector2(-p + 0.002, zb + 0.002), Vector2(-p + 0.007, zb),
			Vector2(p - 0.007, zb), Vector2(p - 0.002, zb + 0.002), Vector2(p, zb + 0.007), Vector2(p, zr - 0.003), Vector2(p + 0.003, zr), Vector2(p + 0.034, zr)]
	# (drawn in (x, -z), pushed along y)
	var poly := bent(line.map(func(q: Vector2) -> Vector2: return Vector2(q.x, -q.y)), t)
	extrude(st, poly, -0.0175, 0.0175, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), at), zinc.lightened(0.06), sd + 0.21, 3, 0.95)
	for sx: float in [-1.0, 1.0]:
		hexbolt(st, at + Vector3(sx * (p + 0.0195), 0, zr - t), Vector3.FORWARD, 0.0088, 0.0072, bz, 0.4 + sx * 0.3, 0.006, sd)
	if through:
		hexbolt(st, at + Vector3(0, 0, zb - t), Vector3.FORWARD, 0.0105, 0.009, bz, 0.9 + at.y, 0.008, sd)


# The railroad sign's two boards behind the paint: extruded aluminium, a rib along each edge and one down the middle, bolted
# to the rails where they cross them.
static func _cross_boards(st: SurfaceTool, at: Vector3, outlines: Array, bz: Color, sd: float) -> void:
	for i in 2:
		var z0 := 0.0 if i == 0 else 0.025
		var turn := PI / 4.0 if i == 0 else -PI / 4.0
		extrude(st, outlines[i], z0 + 0.006, z0 + 0.025, Transform3D(Basis(), at), PLATE, sd + 0.17 * i, 1)
		var xf := Transform3D(Basis(Vector3.BACK, turn), at + Vector3(0, 0.6, 0))
		for y: float in [-0.088, 0.0, 0.088]:
			for half: Array in ([[-0.592, 0.592]] if i == 0 else [[-0.592, -0.1012], [0.1012, 0.592]]):   # (the front board's stop at the back one)
				var w := 0.006 if y != 0.0 else 0.0045
				extrude(st, [Vector2(y - w, z0), Vector2(y + w, z0), Vector2(y + w * 1.25, z0 + 0.0062), Vector2(y - w * 1.25, z0 + 0.0062)], float(half[0]), float(half[1]),
						xf * Transform3D(Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT), Vector3.ZERO), PLATE.darkened(0.05), sd + 0.17 * i)
		for s: float in [-1.0, 1.0]:
			var on := at + Vector3(0, 0.6, 0) + Vector3(s * 0.16, s * 0.16 * (1.0 if i == 0 else -1.0), 0)
			hexbolt(st, on + Vector3(0, 0, z0 + 0.0252), Vector3.BACK, 0.0115, 0.008, Color(0.78, 0.79, 0.8, 1.0), 0.5 + s + i, 0.0, sd)
			var zr := -(PLATE_Z - POST) - 0.0002
			if i == 1:
				stud(st, on + Vector3(0, 0, 0.0262), Vector3.FORWARD, [[0.014, 0.0, bz], [0.014, 0.0285]], 14, sd)
			hexbolt(st, on + Vector3(0, 0, zr), Vector3.FORWARD, 0.0105, 0.009, bz, 0.2 + s * 0.4 + i, 0.007, sd)


# The figures on the crossing signs: one outline each, limbs grown out of the body.
static func walker(c: Vector2, demon: bool) -> Array:
	var key := "walker|%s" % demon
	if not _made.has(key):
		var p := []
		var v := func(x: float, y: float) -> Vector2: return Vector2(x, y)
		if not demon:
			p.append(limb([[v.call(0.021, 0.189), 0.041], [v.call(0.023, 0.182), 0.04]], 14))                                              # head
			p.append(limb([[v.call(0.014, 0.16), 0.017], [v.call(0.006, 0.12), 0.02]]))                                                    # neck
			p.append(limb([[v.call(0.002, 0.102), 0.036], [v.call(-0.002, 0.045), 0.0315], [v.call(-0.006, -0.02), 0.034]], 10))           # body
			p.append(limb([[v.call(0.004, -0.022), 0.03], [v.call(0.05, -0.1), 0.0215], [v.call(0.083, -0.192), 0.0145], [v.call(0.112, -0.2), 0.0115]]))    # the leg in front, heel down
			p.append(limb([[v.call(-0.014, -0.022), 0.03], [v.call(-0.028, -0.118), 0.022], [v.call(-0.083, -0.187), 0.0145], [v.call(-0.07, -0.217), 0.0115]]))   # the one behind, on its toes
			p.append(limb([[v.call(0.016, 0.108), 0.021], [v.call(0.064, 0.044), 0.0155], [v.call(0.108, 0.02), 0.0125]]))                  # arms
			p.append(limb([[v.call(-0.012, 0.108), 0.021], [v.call(-0.064, 0.05), 0.0155], [v.call(-0.082, -0.01), 0.0125]]))
		else:
			p.append(limb([[v.call(0.05, 0.128), 0.043], [v.call(0.06, 0.112), 0.032], [v.call(0.076, 0.092), 0.012]], 12))                  # head, a pointed chin
			p.append(limb([[v.call(0.02, 0.15), 0.017], [v.call(-0.002, 0.196), 0.0115], [v.call(0.006, 0.236), 0.0025]]))                   # horns
			p.append(limb([[v.call(0.07, 0.158), 0.016], [v.call(0.094, 0.194), 0.011], [v.call(0.09, 0.232), 0.0025]]))
			p.append(limb([[v.call(0.02, 0.128), 0.014], [v.call(-0.016, 0.146), 0.003]]))                                                  # an ear
			p.append(limb([[v.call(0.03, 0.095), 0.02], [v.call(0.006, 0.064), 0.036], [v.call(-0.02, 0.02), 0.033], [v.call(-0.04, -0.03), 0.032]], 9))   # a hunched back
			p.append(limb([[v.call(-0.03, -0.034), 0.029], [v.call(0.042, -0.068), 0.0215], [v.call(0.03, -0.158), 0.0125], [v.call(0.062, -0.172), 0.0095]]))   # creeping: a knee up
			p.append(limb([[v.call(-0.045, -0.036), 0.029], [v.call(-0.036, -0.118), 0.021], [v.call(-0.092, -0.176), 0.0125], [v.call(-0.064, -0.208), 0.0095]]))
			p.append(limb([[v.call(0.018, 0.084), 0.019], [v.call(0.078, 0.03), 0.0135], [v.call(0.128, 0.058), 0.0105]]))                    # an arm out, three claws
			for cl: Vector2 in [Vector2(0.152, 0.088), Vector2(0.166, 0.066), Vector2(0.16, 0.043)]:
				p.append(limb([[v.call(0.128, 0.058), 0.009], [cl, 0.0022]]))
			p.append(limb([[v.call(-0.05, -0.03), 0.0145], [v.call(-0.098, -0.05), 0.0105], [v.call(-0.142, -0.022), 0.009], [v.call(-0.146, 0.026), 0.0085], [v.call(-0.122, 0.066), 0.0085], [v.call(-0.117, 0.09), 0.0085]]))   # tail
			p.append(PackedVector2Array([v.call(-0.152, 0.082), v.call(-0.118, 0.092), v.call(-0.086, 0.074), v.call(-0.104, 0.142)]))       # and its barb
		var tris := []
		for q: PackedVector2Array in join(p):
			tris.append_array(cut_up(q))
		_made[key] = tris
	return (_made[key] as Array).map(func(t: Array) -> Array: return t.map(func(q: Vector2) -> Vector2: return q + c))


# The lump of concrete a post stands in: poured, a trowelled slope, a little uneven.
static func footing() -> ArrayMesh:
	if not _made.has("footing"):
		var st := FK.begin()
		var c := Color(0.62, 0.61, 0.58)
		FK.turn(st, [[0.158, -0.02, c], [0.161, 0.02], [0.156, 0.052], [0.143, 0.08], [0.116, 0.097], [0.03, 0.108]], 22, 0.3,
				func(v: float, a: float) -> float: return 1.0 + 0.035 * sin(a * 3.0 + 0.7) * (1.0 - v * 0.5) + 0.02 * sin(a * 7.0 + v * 4.0))
		_made["footing"] = CP._end(st, true)
	return _made["footing"]
