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


# ---------------------------------------------------------------- 130: straw roofs

# The part of a thatched roof a face is, in its colour's alpha (house_cottage.gd paints it, holy_houses/cottage.gd's straw reads it too)
const SLOPE := 1.0
const COMBED := 0.9     # the ridge's coat: laid straight, its stems running down
const ENDS := 0.8       # cut across: the stems' ends
const UNDER := 0.6      # from below: straw between battens

# Reed laid in bundles, each over the butts of those below it. No bundle's foot is level with its neighbour's and every
# stem ends where it likes, so there are no rows. q: metres along the roof (level) and up it; px: a pixel's width there; tidy: 0
# an old roof, 1 new work. Gives how light (about 1), the height (m), the bundle's own number, 1 at a cut end.
# (Wants h21 and vn: every shader here has them.)
const REED := """
vec4 reed12(vec2 q, float px, float tidy) {
	const float W = 0.19;
	const float P = 0.31;
	const float S = 0.0074;
	float fine = 1.0 - smoothstep(0.003, 0.011, px);
	float cx = floor(q.x / W);
	float best = -99.0;
	float next = 99.0;
	vec4 got = vec4(0.5, 0.5, 0.5, 0.0);
	for (int j = -1; j <= 1; j++) {
		float c = cx + float(j);
		float jit = h21(vec2(c, 3.1));
		float r0 = floor(q.y / P - jit);
		for (int k = -1; k <= 1; k++) {
			float r = r0 + float(k);
			float h1 = h21(vec2(c + 0.5, r));
			float h2 = h21(vec2(c + 71.0, r));
			float y0 = (r + jit + (h1 - 0.5) * 0.7) * P;
			float x = q.x - (c + 0.5 + (h2 - 0.5) * 0.6) * W - (h1 - 0.5) * 0.24 * (1.0 - 0.7 * tidy) * (q.y - y0);
			float hw = W * (0.74 + 0.3 * h2);
			if (abs(x) > hw) { continue; }
			float s = floor(x / S);
			float y = y0 + (h21(vec2(s + c * 31.0, r)) - 0.5) * mix(0.1, 0.05, tidy)
					+ (vn(vec2(x * 40.0 + c * 7.0, r)) - 0.5) * mix(0.17, 0.1, tidy);
			if (y <= q.y) {
				if (y > best) { best = y; got = vec4(h1, h21(vec2(s, c * 3.0 + r)), fract(x / S), abs(x) / hw); }
			} else {
				next = min(next, y);
			}
		}
	}
	float d = q.y - best;
	float up = next - q.y;
	float t = got.z * 2.0 - 1.0;
	float stem = 1.0 - t * t;                                        // (each stem round)
	float near = 1.0 - smoothstep(0.0035, 0.012, px);                // (from far off a roof is one coat, not its bundles)
	float tone = 1.0 + (got.x - 0.5) * mix(0.17, 0.11, tidy) * (0.55 + 0.45 * near);
	tone *= mix(0.94, 0.68 + 0.4 * stem, fine) * (1.0 + (got.y - 0.5) * 0.5 * fine);
	tone *= 1.0 - mix(0.46, 0.27, tidy) * (0.42 + 0.58 * near) * (1.0 - smoothstep(0.0, 0.06, up));     // under the butts of the one above
	float cut = (1.0 - smoothstep(0.006, 0.013, d)) * fine;
	tone *= 1.0 + 0.3 * cut;
	float ht = stem * 0.0022 * fine + (1.0 - smoothstep(0.0, 0.22, d)) * 0.014;
	return vec4(tone, ht, got.x, cut);
}
// the stems' ends where the straw is cut across: pale rings, hollow, packed at all angles
vec2 ends12(vec2 q, float px) {
	const float F = 105.0;
	vec2 p = q * F;
	vec2 i = floor(p); vec2 f = fract(p);
	float a = 9.0; float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float d = length(g + 0.15 + 0.7 * vec2(h21(i + g), h21(i + g + 57.0)) - f);
			if (d < a) { a = d; id = h21(i + g + 13.0); }
		}
	}
	float k = 1.0 - smoothstep(0.25, 0.8, px * F);
	float ring = (1.0 - smoothstep(0.36, 0.55, a)) * mix(0.42, 1.0, smoothstep(0.1, 0.2, a));
	float layer = vn(vec2(q.x * 5.0, q.y * 42.0)) * 0.6 + vn(vec2(q.x * 17.0, q.y * 90.0)) * 0.4;
	return vec2(mix(0.62, 0.3 + 0.75 * ring * (0.75 + 0.5 * id), k) * (0.72 + 0.5 * layer), ring * k * 0.003);
}
"""

const THATCH_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform bool detail = true;
varying vec3 lp;
varying vec3 ln;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
""" + REED + """
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 col = pow(COLOR.rgb, vec3(1.0 / 2.2));
	float part = COLOR.a;
	float height = 0.0;
	float rough = 0.95;
	vec3 n0 = normalize(ln);
	vec3 t = abs(n0.y) > 0.995 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n0));
	vec2 q = vec2(dot(lp, t), dot(lp, cross(n0, t)));   // along the face (level), and up it
	float px = max(fwidth(q.x), fwidth(q.y));
	if (detail) {
		if (part < 0.7) {                                // from below: the straw between the battens it is tied to
			float bat = fract(q.y / 0.3);
			float lath = smoothstep(0.0, 0.02, bat) * (1.0 - smoothstep(0.16, 0.18, bat));
			vec3 straw = col * (0.45 + 0.25 * vn(vec2(q.x * 3.0, q.y * 80.0)));
			col = mix(straw, vec3(0.33, 0.23, 0.14) * (0.8 + 0.4 * vn(vec2(q.x * 4.0, q.y * 160.0))), lath);
			height = lath * 0.006;
		} else if (part < 0.85) {
			vec2 e = ends12(q, px);
			col *= e.x;
			height = e.y;
		} else if (part < 0.95) {                        // the ridge's coat, combed
			float fine = 1.0 - smoothstep(0.003, 0.011, px);
			float s = q.x / 0.0072 + (vn(vec2(q.x * 9.0, q.y * 2.0)) - 0.5) * 1.6;
			float st = fract(s) * 2.0 - 1.0;
			float hank = vn(vec2(q.x * 11.0, q.y * 0.8)) * 0.6 + vn(vec2(q.x * 31.0, q.y * 1.7)) * 0.4;
			col *= mix(0.98, 0.8 + 0.36 * hank, 0.45 + 0.55 * fine) * mix(0.97, 0.74 + 0.36 * (1.0 - st * st), fine) * (1.0 + (h21(vec2(floor(s), floor(q.y * 5.0 + h21(vec2(floor(s), 1.0)) * 5.0))) - 0.5) * 0.4 * fine);
			height = (1.0 - st * st) * 0.002 * fine + hank * 0.006;
		} else {
			vec4 r = reed12(q, px, 0.0);
			float run = vn(vec2(q.x * 1.6, q.y * 0.35)) * 0.6 + vn(vec2(q.x * 6.0, q.y * 0.8)) * 0.4;
			col *= r.x * (0.86 + 0.28 * run);
			// weather: straw goes grey stem by stem, in long runs down the slope where the rain goes, and browner at the foot
			float strand = vn(vec2(q.x * 60.0, q.y * 1.3)) * 0.6 + vn(vec2(q.x * 170.0, q.y * 3.0)) * 0.4;
			float wet = smoothstep(0.45, 0.75, vn(vec2(q.x * 6.5 + 9.0, q.y * 0.5)) * 0.4 + strand * 0.6);
			col = mix(col, vec3(dot(col, vec3(0.34, 0.5, 0.16))) * vec3(1.0, 0.93, 0.8), 0.34 * wet);
			col *= mix(vec3(1.0), vec3(0.86, 0.77, 0.66), 0.55 * smoothstep(0.5, 0.8, strand) * (1.0 - wet));
			height = r.y;
			// on the side away from the front, moss in the steps, where the butts keep the damp
			if (n0.z < 0.1) {
				float mo = smoothstep(0.6, 0.74, vn(q * 1.3 + 3.0) * 0.55 + vn(q * 7.0) * 0.45) * smoothstep(0.42, 0.62, vn(q * 45.0) * 0.6 + vn(q * 110.0) * 0.4);
				col = mix(col, vec3(0.34, 0.36, 0.15) * (0.7 + 0.6 * vn(q * 160.0)), mo * 0.75);
				height += mo * 0.004;
			}
		}
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.25;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	float gl = length(grad);
	grad *= min(1.0, abs(det) * 0.9 / max(gl, 1e-12));   // (never past 42 degrees: a stem's edge falls straight down)
	if (detail) { NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.008, 0.03, px))); }
}
"""


# The thatch's own material (hollow_buildings.gd _mat asks for it: house_kit.gd's THATCH). low: a plain straw colour.
static func thatch(low := false) -> ShaderMaterial:
	var key := "thatch|%s" % low
	if not _mats.has(key):
		if not _mats.has("thatch"):
			var sh := Shader.new()
			sh.code = THATCH_SHADER
			_mats["thatch"] = sh
		var m := ShaderMaterial.new()
		m.shader = _mats["thatch"]
		m.set_shader_parameter("detail", not low)
		_mats[key] = m
	return _mats[key]


# A slope of thatch drawn into b (hollow_buildings.gd Bld, material m): pts its top face in order round it, th thick down its
# own normal. soft[i]: the edge from pts[i] to the next is cut in the open (an eave, a verge): rolled over from the
# top, a little uneven along its length, the stems' ends showing below. The others meet another slope. Never outside the
# slab house_kit.gd's prism would draw, which stays what you bump into.
static func thatch_slope(b, m: int, pts: Array, th: float, col: Color, soft: Array, seed := 1) -> void:
	var nrm := Vector3.ZERO
	for i in pts.size():
		var a: Vector3 = pts[i]
		var c: Vector3 = pts[(i + 1) % pts.size()]
		nrm += Vector3((a.y - c.y) * (a.z + c.z), (a.z - c.z) * (a.x + c.x), (a.x - c.x) * (a.y + c.y))
	nrm = nrm.normalized() * (1.0 if nrm.y > 0.0 else -1.0)   # (Newell's normal, the up side)
	var ex := Vector3.UP.cross(nrm).normalized()
	var ey := nrm.cross(ex)
	var o: Vector3 = pts[0]
	var flat: Array = pts.map(func(p: Vector3) -> Vector2: return Vector2((p - o).dot(ex), (p - o).dot(ey)))
	if Geometry2D.is_polygon_clockwise(PackedVector2Array(flat)):
		flat.reverse()
		soft = soft.duplicate()
		soft.reverse()                      # (edge i now runs between corners n-1-i and n-2-i)
		soft.push_back(soft.pop_front())
	var n := flat.size()
	var r := 0.12
	var steps := 4
	var out_of := func(i: int) -> Vector2:
		var d: Vector2 = ((flat[(i + 1) % n] as Vector2) - (flat[i] as Vector2)).normalized()
		return Vector2(d.y, -d.x)
	# a corner moved in by `k` of the roll along each open edge beside it
	var corner := func(i: int, k: float) -> Vector2:
		var p: Vector2 = flat[i]
		var i0 := (i - 1 + n) % n
		var n0: Vector2 = out_of.call(i0)
		var n1: Vector2 = out_of.call(i)
		var d0: float = k if soft[i0] else 0.0
		var d1: float = k if soft[i] else 0.0
		var det := n0.x * n1.y - n0.y * n1.x
		if absf(det) < 0.05:
			return p - n0 * maxf(d0, d1)
		return p + Vector2(-d0 * n1.y + d1 * n0.y, -d1 * n0.x + d0 * n1.x) / det
	var at := func(p: Vector2, down: float) -> Vector3: return o + ex * p.x + ey * p.y - nrm * down
	# the uneven line of an open edge: how much further in, at t along it (nothing at the corners)
	var nz := func(i: int, len: float, t: float) -> float:
		var x := t * len
		return (0.5 - 0.5 * cos(minf(t, 1.0 - t) * len * 6.0) if minf(t, 1.0 - t) * len < 0.5 else 1.0) \
				* (0.017 + 0.011 * sin(x * 4.1 + seed * 2.0 + i) + 0.007 * sin(x * 9.7 + seed + i * 3.0))
	var rings := []
	for s in steps + 1:
		var a := PI * 0.5 * s / steps
		var ring := []
		for i in n:
			var p0: Vector2 = corner.call(i, r * (1.0 - sin(a)))
			var p1: Vector2 = corner.call((i + 1) % n, r * (1.0 - sin(a)))
			var len := p0.distance_to(p1)
			var cuts := maxi(1, int(round((flat[i] as Vector2).distance_to(flat[(i + 1) % n]) / 0.34))) if soft[i] else 1   # (as many in every ring)
			var line := []
			for j in cuts:
				var t := float(j) / cuts
				var p := p0.lerp(p1, t)
				if soft[i]:
					p -= (out_of.call(i) as Vector2) * float(nz.call(i, len, t))
				line.append(p)
			ring.append(line)
		rings.append([ring, r * (1.0 - cos(a)), a])
	var top := PackedVector2Array()
	for line: Array in rings[0][0]:
		top.append_array(PackedVector2Array(line))
	b._face += 1
	b._in_quad = true
	for t: Array in cut_up(top):
		b.tri(m, at.call(t[0], 0.0), at.call(t[1], 0.0), at.call(t[2], 0.0), nrm, Color(col, SLOPE))
	b._in_quad = false
	var low := []                             # (the underside's outline)
	for i in n:
		var o2: Vector2 = out_of.call(i)
		var side: Vector3 = ex * o2.x + ey * o2.y
		var lines := []
		for s in steps + 1:
			lines.append((rings[s][0][i] as Array) + [rings[s][0][(i + 1) % n][0]])
		if soft[i]:
			for s in steps:
				var a: float = (float(rings[s][2]) + float(rings[s + 1][2])) * 0.5
				var nn := nrm * cos(a) + side * sin(a)
				for j in (lines[s] as Array).size() - 1:
					b.quad(m, at.call(lines[s][j], rings[s][1]), at.call(lines[s][j + 1], rings[s][1]), at.call(lines[s + 1][j + 1], rings[s + 1][1]), at.call(lines[s + 1][j], rings[s + 1][1]), nn, Color(col, SLOPE if s < steps - 1 else COMBED))
		var l: Array = lines[steps]
		for j in l.size() - 1:
			b.quad(m, at.call(l[j], r if soft[i] else 0.0), at.call(l[j + 1], r if soft[i] else 0.0), at.call(l[j + 1], th), at.call(l[j], th), side, Color(col.darkened(0.06), ENDS))
		for j in l.size() - 1:
			low.append(l[j])
	b._face += 1
	b._in_quad = true
	for t: Array in cut_up(PackedVector2Array(low)):
		b.tri(m, at.call(t[0], th), at.call(t[1], th), at.call(t[2], th), -nrm, Color(col, UNDER))
	b._in_quad = false


# The dressed ridge: a coat of combed straw over the top of each slope, its foot cut in scallops. on(s, x, sz, h): the
# place s metres down the slope from the ridge's line, h over it; x from -half to half.
static func ridge_coat(b, m: int, on: Callable, nrm: Callable, half: float, col: Color, s0 := 0.42, s1 := 0.98, dip := 0.17, thick := 0.042) -> void:
	var n := int(round(half * 2.0 / 0.44))
	var seg := 8
	for sz: float in [-1.0, 1.0]:
		var up: Vector3 = nrm.call(sz)
		var foot := func(j: int) -> Vector2:   # (x, s) along the scalloped edge
			var t := float(j) / seg
			var f := fposmod(t, 1.0) * 2.0 - 1.0
			return Vector2(-half + half * 2.0 * t / n, s1 + dip * sqrt(maxf(1.0 - f * f, 0.0)))
		for j in n * seg:
			var a: Vector2 = foot.call(j)
			var c: Vector2 = foot.call(j + 1)
			var sm := 0.76
			var tc := Color(col.darkened(0.05 * ((j / seg) % 2)), COMBED)
			b.quad(m, on.call(s0, a.x, sz, thick + 0.02), on.call(s0, c.x, sz, thick + 0.02), on.call(sm, c.x, sz, thick), on.call(sm, a.x, sz, thick), up, tc)
			b.quad(m, on.call(sm, a.x, sz, thick), on.call(sm, c.x, sz, thick), on.call(c.y, c.x, sz, thick - 0.004), on.call(a.y, a.x, sz, thick - 0.004), up, tc)
			var pa: Vector3 = on.call(a.y, a.x, sz, thick - 0.004)
			var pc: Vector3 = on.call(c.y, c.x, sz, thick - 0.004)
			var out := (pc - pa).cross(up).normalized()
			if out.dot((on.call(1.0, 0.0, sz, 0.0) as Vector3) - (on.call(0.0, 0.0, sz, 0.0) as Vector3)) < 0.0:
				out = -out
			b.quad(m, pa, pc, on.call(c.y, c.x, sz, -0.02), on.call(a.y, a.x, sz, -0.02), out, Color(col.darkened(0.1), ENDS))
		for e: float in [-half, half]:
			b.quad(m, on.call(s0, e, sz, thick + 0.02), on.call(s1, e, sz, thick - 0.004), on.call(s1, e, sz, -0.02), on.call(s0, e, sz, -0.02), Vector3(signf(e), 0, 0), Color(col.darkened(0.1), ENDS))


# Loose straws: single blades, `spec` a list of [root, direction, the way its flat faces, length, width, colour].
static func straws(spec: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	var i := 0
	for s: Array in spec:
		var root: Vector3 = s[0]
		var d: Vector3 = (s[1] as Vector3).normalized()
		var n: Vector3 = ((s[2] as Vector3) - d * d.dot(s[2])).normalized()
		var side := d.cross(n).normalized() * float(s[4]) * 0.5
		var tip := root + d * float(s[3])
		var corners := [root - side, tip, root + side]
		if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(n) > 0.0:
			corners = [root + side, tip, root - side]
		var col: Color = s[5]
		for j in 3:
			v.append(corners[j])
			nr.append(n)
			c.append(col.lightened(0.12) if j == 1 else col.darkened(0.14))
			u.append(Vector2(float(s[3]) if j == 1 else 0.0, 0.0 if j == 1 else float(s[4]) * (0.5 if j == 0 else -0.5)))
			u2.append(Vector2(0, fposmod(i * 0.377, 1.0)))
		i += 1
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = u
	arr[Mesh.ARRAY_TEX_UV2] = u2
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


# ---------------------------------------------------------------- 128, 129: the cloud houses
# (cloud_houses.gd builds them with playground.gd's Kit; these add to that kit: k.st(bucket), k.tri, k.cbox.)

# bucket -> the shader's mode. b_cwall: the villa's stone cladding (COLOR.a 1 the lower box, 0.5 the upper), b_cshaft: the
# tower's ashlar, b_ctile: glazed tiles (UV: across the tile -1..1, up it from its foot in courses), b_croom: a window's room.
const CLOUD_MODES := {"b_cwall": 0, "b_cshaft": 1, "b_ctile": 2, "b_croom": 3}

const CLOUD_HOUSE_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform float night = 0.0;
varying vec3 lp;
varying vec3 ln;
varying vec3 ro;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
// a joint: 1 in it, 0 off it (d: how far from its middle, half: half its width), never thinner than a pixel, then paler
float joint(float d, float half_w, float px) {
	return (1.0 - smoothstep(half_w, half_w + max(px, 0.0015), d)) * min(1.0, half_w * 3.0 / max(px, 0.0001));
}
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	ro = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz;
}
void fragment() {
	vec3 col = clamp(COLOR.rgb, vec3(0.0), vec3(1.0));
	vec3 n0 = normalize(ln);
	float height = 0.0;
	float rough = 0.8;
	float spec = 0.4;
	vec3 emit = vec3(0.0);
	float px = max(length(dFdx(lp)), length(dFdy(lp)));
	float fine = 1.0 - smoothstep(0.003, 0.012, px);
	if (mode == 0) {
		bool top = abs(n0.y) > 0.7;
		bool front = abs(n0.z) > abs(n0.x);
		bool up = COLOR.a < 0.75;
		vec2 q = top ? lp.xz : vec2(front ? lp.x : lp.z, lp.y);
		vec2 o = up ? vec2(front ? -1.2 : -2.0, 4.4) : vec2(front ? -4.0 : -2.4, 1.2);
		vec2 s = up ? vec2(front ? 1.375 : 1.25, 0.7) : vec2(front ? 1.33333 : 1.2, 0.75);
		if (top) { o = vec2(-4.0, -2.4); s = vec2(0.66667, 0.6); }
		vec2 c = (q - o) / s;
		vec2 id = floor(c);
		vec2 e = (0.5 - abs(fract(c) - 0.5)) * s;
		float d = min(e.x, e.y);
		float h = h21(id + (up ? 40.0 : 0.0) + (front ? 7.0 : 0.0) + n0.x * 3.0 + n0.z * 5.0);
		float gap = joint(d, 0.006, px);
		// limestone: beds running level, a little shell in it, each panel cut from its own piece
		vec2 g = q + h * 17.0;
		float bed = vn(vec2(g.x * 0.7, g.y * 9.0)) * 0.6 + vn(vec2(g.x * 2.0, g.y * 26.0)) * 0.4;
		float grit = vn(g * 95.0) * 0.6 + vn(g * 210.0) * 0.4;
		float pit = smoothstep(0.76, 0.86, vn(vec2(g.x * 26.0, g.y * 60.0))) * smoothstep(0.45, 0.65, bed) * fine;
		col *= (0.945 + 0.055 * h) * (0.95 + 0.07 * bed) * (1.0 + (grit - 0.5) * 0.05 * fine);
		col *= 1.0 - 0.16 * pit;
		// rain off the copings, a little gray gathered along each foot
		if (!top) {
			float y1 = up ? 7.2 : 4.2;
			float run = smoothstep(0.55, 0.85, vn(vec2(q.x * 7.0, 1.0)) * 0.6 + vn(vec2(q.x * 23.0, q.y * 0.4)) * 0.4);
			col *= 1.0 - 0.1 * run * smoothstep(1.5, 0.0, y1 - q.y);
			col *= 1.0 - 0.07 * smoothstep(0.35, 0.0, q.y - o.y) * (0.5 + 0.5 * vn(vec2(q.x * 5.0, 3.0)));
		}
		col *= 1.0 - 0.62 * gap;
		col *= 1.0 - 0.06 * smoothstep(0.03, 0.0, d);
		height = -0.006 * gap - 0.0012 * smoothstep(0.016, 0.0, d) - pit * 0.0015 + grit * 0.00025 * fine;
		rough = 0.66;
	} else if (mode == 1) {
		float a = atan(lp.z, lp.x) / 6.2831853;
		float r = length(lp.xz);
		float ch = 0.33;
		float cy = lp.y / ch;
		float row = floor(cy);
		float n = 14.0;
		float bx = a * n + 0.5 * mod(row, 2.0) + (h21(vec2(row, 3.0)) - 0.5) * 0.24;
		float idx = mod(floor(bx), n);
		float h = h21(vec2(idx, row));
		vec2 e = vec2((0.5 - abs(fract(bx) - 0.5)) * 6.2831853 * r / n, (0.5 - abs(fract(cy) - 0.5)) * ch);
		vec2 g = vec2(a * 6.2831853 * r, lp.y) + h * 9.0;
		float wob = (vn(g * 14.0) - 0.5) * 0.006;
		float d = min(e.x, e.y) + wob * fine;
		float gap = joint(d, 0.005, px);
		float soft = smoothstep(0.03, 0.0, d);
		float cloud = vn(g * 2.2) * 0.6 + vn(g * 7.0) * 0.4;
		float grit = vn(g * 80.0) * 0.55 + vn(g * 190.0) * 0.45;
		float tool = vn(vec2(g.x * 12.0 + g.y * 9.0, (g.y - g.x) * 120.0));       // (dressed on the slant with a broad chisel)
		col *= (0.9 + 0.1 * h) * (0.94 + 0.08 * cloud) * (1.0 + ((grit - 0.5) * 0.07 + (tool - 0.5) * 0.07) * fine);
		col = mix(col, col * vec3(1.0, 0.965, 0.9), smoothstep(0.7, 0.95, h21(vec2(idx + 31.0, row))));
		col *= 1.0 - 0.4 * gap - 0.07 * soft;
		// damp off the cloud at its foot, rain under the string course and the corbels
		col *= 1.0 - 0.1 * smoothstep(2.6, 1.5, lp.y) * (0.5 + 0.5 * cloud);
		height = -0.007 * gap - 0.004 * soft + ((h - 0.5) * 0.002) + (grit * 0.0004 + tool * 0.0005) * fine;
		rough = 0.86;
	} else if (mode == 2) {
		// glaze: thick and deep where it ran down to the foot, thin and pale up by the head and at the sides
		float x = UV.x;
		float y = UV.y;
		vec2 g = lp.xz * vec2(1.0, 1.3) + lp.y * vec2(0.6, 0.35);
		float run = vn(vec2(x * 5.0 + lp.x * 9.0 + lp.z * 7.0, y * 1.2 + lp.y));
		float pool = smoothstep(0.42, 0.0, y);
		float rim = smoothstep(0.72, 1.0, abs(x));
		float f2 = 1.0 - smoothstep(0.01, 0.05, px);
		float shade = mix(1.0, (0.9 + 0.2 * run) * (1.0 - 0.12 * pool), f2);
		col = mix(col, mix(col * col, col, 0.45), 0.5 * pool * f2);
		col *= shade;
		col = mix(col, mix(col, vec3(1.0, 0.98, 0.94), 0.2), rim * f2 * 0.8);
		float craze = vn(g * 60.0);
		height = -0.0016 * rim * f2 + vn(g * 18.0) * 0.0012 * fine;
		col *= 1.0 + (craze - 0.5) * 0.04 * fine;
		// in under the course above
		col *= 1.0 - 0.45 * smoothstep(0.62, 1.05, y);
		rough = 0.26 + 0.12 * run;
		spec = 0.55;
	} else {
		// a round window: the room behind it (COLOR: how warm its lamp, half its radius, a number of its own, how dark it
		// must be before the lamp is lit)
		vec3 sd = normalize(cross(vec3(0.0, 1.0, 0.0), n0));
		float R = COLOR.g * 2.0;
		float own = COLOR.b;
		vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0 * R;
		vec3 rd = normalize(lp - ro);
		vec3 r = vec3(dot(rd, sd), rd.y, min(dot(rd, n0), -0.02));
		vec3 lamp = pow(mix(vec3(1.0, 0.8, 0.52), vec3(1.0, 0.9, 0.7), COLOR.r), vec3(2.2));
		float on = smoothstep(COLOR.a, COLOR.a + 0.2, night);
		vec3 lo = vec3(-1.5 - own, -1.3, -2.3 - own);
		vec3 hi = vec3(2.4 - own, 1.35, 0.0);
		vec3 at = vec3(p, 0.0);
		vec3 far = mix(lo, hi, step(vec3(0.0), r));
		vec3 t3 = (far - at) / (abs(r) < vec3(0.0001) ? vec3(0.0001) : r);
		float t = min(t3.x, min(t3.y, t3.z));
		vec3 w = at + r * t;
		vec3 wall = own < 0.34 ? vec3(0.86, 0.8, 0.66) : (own < 0.67 ? vec3(0.62, 0.74, 0.86) : vec3(0.88, 0.76, 0.74));
		vec3 room;
		if (t == t3.y) {
			float b = fract(w.x * 6.0);
			room = r.y < 0.0 ? vec3(0.62, 0.44, 0.27) * (0.86 + 0.2 * h21(vec2(floor(w.x * 6.0), 2.0))) * (1.0 - 0.3 * smoothstep(0.93, 1.0, b)) : vec3(0.93, 0.91, 0.86);
		} else {
			float u = t == t3.z ? w.x : w.z;
			room = wall * (t == t3.z ? 1.0 : 0.84);
			room = mix(room, vec3(0.95, 0.94, 0.9), 1.0 - smoothstep(-0.55, -0.53, w.y));             // panelling to waist height
			room *= 1.0 - 0.25 * (1.0 - smoothstep(0.012, 0.03, abs(w.y + 0.54)));
			vec2 pc = vec2(mod(u + own * 3.0, 1.5) - 0.75, w.y - 0.25);                               // pictures in gilt frames
			float fr = max(abs(pc.x) - 0.26, abs(pc.y) - 0.34);
			vec3 pic = mix(vec3(0.42, 0.62, 0.8), vec3(0.72, 0.8, 0.62), smoothstep(0.05, -0.12, pc.y + 0.08 * sin(pc.x * 9.0 + own * 20.0)));
			room = mix(room, vec3(0.86, 0.66, 0.3), 1.0 - smoothstep(0.03, 0.04, fr));
			room = mix(room, pic, 1.0 - smoothstep(-0.02, -0.01, fr));
		}
		room = pow(room, vec3(2.2));
		float day = 0.34 * exp(-0.42 * length(w - at));
		vec3 inside = room * mix(vec3(day) * (1.0 - night), lamp * 0.62 / (1.0 + 0.16 * dot(w - vec3(0.4, 0.9, -1.2), w - vec3(0.4, 0.9, -1.2))), on);
		// curtains tied back to either side, hung just behind the glass
		vec2 c = p + r.xy * (0.09 / -r.z);
		float cy = clamp((c.y + R) / (2.0 * R), 0.0, 1.0);
		float open = R * (0.18 + 0.62 * smoothstep(1.0, 0.36, cy) - 0.16 * smoothstep(0.36, 0.0, cy));
		float cov = smoothstep(open - 0.01, open + 0.01, abs(c.x));
		float fold = 0.5 + 0.5 * sin((abs(c.x) - open) * 74.0 / (0.6 + cy) + cy * 2.0);
		vec3 cloth = pow(own < 0.5 ? vec3(0.93, 0.92, 0.9) : vec3(0.95, 0.86, 0.68), vec3(2.2));
		vec3 cur = cloth * (0.45 + 0.55 * fold) * mix(vec3(0.42) * (1.0 - night), lamp * 0.55, on);
		cur *= 1.0 - 0.5 * (1.0 - smoothstep(0.0, 0.03, abs(cy - 0.36) * R));                          // the tie
		inside = mix(inside, cur, cov);
		vec3 rw = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		vec3 sky = mix(vec3(0.05, 0.07, 0.11), vec3(0.42, 0.56, 0.76), smoothstep(-0.2, 0.7, rw.y)) * (1.0 - 0.8 * night);
		emit = min(mix(inside, sky, 0.12 + 0.5 * fres), vec3(0.75));
		col = vec3(0.0);
		rough = 0.06;
		spec = 0.6;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = emit;
	ROUGHNESS = rough;
	SPECULAR = spec;
	if (mode < 3) {
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		grad *= min(1.0, abs(det) * 0.8 / max(length(grad), 1e-12));
		NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.008, 0.03, px)));
	}
}
"""


static func cloud_material(bucket: String) -> ShaderMaterial:
	if not _mats.has(bucket):
		if not _mats.has("cloud_houses"):
			var sh := Shader.new()
			sh.code = CLOUD_HOUSE_SHADER
			_mats["cloud_houses"] = sh
		var m := ShaderMaterial.new()
		m.shader = _mats["cloud_houses"]
		m.set_shader_parameter("mode", CLOUD_MODES[bucket])
		_mats[bucket] = m
	return _mats[bucket]


# One tile's shade: the kiln never gives two alike.
static func _fired(col: Color, a: int, b: int) -> Color:
	var h := fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)
	var g := fposmod(h * 57.31, 1.0)
	var c := col.lightened(0.16 * (h - 0.5)) if h > 0.5 else col.darkened(0.26 * (0.5 - h))
	if g < 0.12:
		c = c.darkened(0.13)
	elif g > 0.94:
		c = c.lightened(0.2)
	c.h = fposmod(c.h + (g - 0.5) * 0.02, 1.0)
	return c


# One rounded tile: at.call(f, d, h) the place f across it (-1..1), d down from its head end's side of the roof (metres
# from the eave UP), h over the roof's plane. foot: how far up its foot's lowest point is, e a course, dip how much its sides
# rise, th its thickness, f0..f1 the part of it that is there (a verge cuts one in half).
static func _tile(k, st: SurfaceTool, at: Callable, foot: float, e: float, dip: float, th: float, top_end: float, out: Vector3, down: Vector3, col: Color, f0 := -1.0, f1 := 1.0) -> void:
	var seg := 5 if f1 - f0 > 1.2 else 3
	var head := minf(foot + e + dip + 0.03, top_end)
	if head <= foot + dip:
		return
	var hh := func(up: float) -> float: return -(up - foot) / e * th
	var pts := []
	var uv := []
	var low := []
	for j in seg + 1:
		var f := lerpf(f0, f1, float(j) / seg)
		var up := foot + dip * (1.0 - sqrt(maxf(1.0 - f * f, 0.0)))
		pts.append(at.call(f * 0.985, up, hh.call(up)))
		low.append(at.call(f * 0.985, up, float(hh.call(up)) - th * 1.1))
		uv.append(Vector2(f, (up - foot) / e))
	var hl: Vector3 = at.call(f0 * 0.985, head, hh.call(head))
	var hr: Vector3 = at.call(f1 * 0.985, head, hh.call(head))
	var ul := Vector2(f0, (head - foot) / e)
	var ur := Vector2(f1, (head - foot) / e)
	k.grp(st)
	var mid := seg / 2
	for j in mid:
		k.tri(st, hl, pts[j], pts[j + 1], col, out, ul, uv[j], uv[j + 1])
	k.tri(st, hl, pts[mid], hr, col, out, ul, uv[mid], ur)
	for j in range(mid, seg):
		k.tri(st, hr, pts[j], pts[j + 1], col, out, ur, uv[j], uv[j + 1])
	k.grp(st)
	for j in seg:
		var o: Vector3 = down + ((pts[j] as Vector3) + (pts[j + 1] as Vector3) - (pts[0] as Vector3) - (pts[seg] as Vector3)) * 0.6
		k.quad(st, pts[j], pts[j + 1], low[j + 1], low[j], col.darkened(0.22), o, uv[j], uv[j + 1], uv[j + 1], uv[j])


# A slope of fish-scale tiles: o the middle of its ridge, ex along it, down its fall, nrm its normal, half its half
# length, L down the slope. The tiles' feet reach the plane, the rest lies under it. skip(x, s): nothing there (a chimney).
static func tile_slope(k, o: Vector3, ex: Vector3, down: Vector3, nrm: Vector3, half: float, L: float, col: Color, skip := Callable()) -> void:
	var st: SurfaceTool = k.st("b_ctile")
	var cols := int(round(half * 2.0 / 0.32))
	var w := half * 2.0 / cols
	var rows := int(round(L / 0.29))
	var e := L / rows
	# (a course under the first, its foot straight: what shows between the first tiles' round feet)
	var a := func(x: float, s: float, h: float) -> Vector3: return o + ex * x + down * s + nrm * h
	k.grp(st)
	k.quad(st, a.call(-half, L - 0.02, -0.027), a.call(half, L - 0.02, -0.027), a.call(half, L - 0.35, -0.04), a.call(-half, L - 0.35, -0.04), col.darkened(0.12), nrm,
			Vector2(0, 0.1), Vector2(0, 0.1), Vector2(0, 0.6), Vector2(0, 0.6))
	k.grp(st)
	k.quad(st, a.call(-half, L - 0.02, -0.027), a.call(half, L - 0.02, -0.027), a.call(half, L - 0.02, -0.06), a.call(-half, L - 0.02, -0.06), col.darkened(0.3), down)
	for i in rows:
		for j in cols + i % 2:
			var xc := -half + (j + (0.0 if i % 2 == 1 else 0.5)) * w
			var f0 := maxf((-half - xc) / (w * 0.5), -1.0)
			var f1 := minf((half - xc) / (w * 0.5), 1.0)
			if skip.is_valid() and skip.call(xc, L - (i + 0.5) * e):
				continue
			var at := func(f: float, up: float, h: float) -> Vector3: return o + ex * (xc + f * w * 0.5) + down * (L - up) + nrm * h
			_tile(k, st, at, i * e, e, 0.11, 0.024, L - 0.03, nrm, down, _fired(col, i + int(down.z * 50.0), j), f0, f1)


# The same round a pointed roof: prof [[radius, height], ...] from the eaves up.
static func tile_cone(k, prof: Array, stop: float, col: Color) -> void:
	var st: SurfaceTool = k.st("b_ctile")
	var L := 0.0
	var lens := [0.0]
	for i in prof.size() - 1:
		L += Vector2(prof[i][0], prof[i][1]).distance_to(Vector2(prof[i + 1][0], prof[i + 1][1]))
		lens.append(L)
	var on := func(up: float) -> Array:   # [radius, height, the normal outward and up]
		var i := 0
		while i < prof.size() - 2 and up > float(lens[i + 1]):
			i += 1
		var p := Vector2(prof[i][0], prof[i][1])
		var q := Vector2(prof[i + 1][0], prof[i + 1][1])
		var t := (up - float(lens[i])) / maxf(float(lens[i + 1]) - float(lens[i]), 0.001)
		var d := (q - p).normalized()
		var m := p.lerp(q, t)
		return [m.x, m.y, d.y, -d.x]
	var end := L - stop
	var rows := int(round(end / 0.27))
	var e := end / rows
	for i in rows:
		var base: Array = on.call(i * e)
		var n := maxi(6, int(round(TAU * float(base[0]) / 0.3)))
		var dip := minf(0.1, 0.33 * TAU * float(base[0]) / n)
		for j in n:
			var ac := TAU * (j + 0.5 * (i % 2) + 0.13 * sin(i * 2.3)) / n
			var out := Vector3(cos(ac) * float(base[2]), base[3], sin(ac) * float(base[2]))
			var down := Vector3(cos(ac) * float(base[3]), -float(base[2]), sin(ac) * float(base[3]))
			var at := func(f: float, up: float, h: float) -> Vector3:
				var m: Array = on.call(up)
				var a := ac + f * PI / n
				var r: float = float(m[0]) + float(m[2]) * h
				return Vector3(cos(a) * r, float(m[1]) + float(m[3]) * h, sin(a) * r)
			_tile(k, st, at, i * e, e, dip, 0.024, end + 0.08, out, down, _fired(col, i + 90, j))


# A pane with a room behind it, in place of a gray disc: c its middle, r its radius, lamp / own / on numbers of its own (0..1).
static func room_pane(k, c: Vector3, out: Vector3, r: float, lamp: float, own: float, on: float) -> void:
	var side := Vector3.UP.cross(out).normalized()
	var st: SurfaceTool = k.st("b_croom")
	k.grp(st)
	var n := 24
	var col := Color(lamp, r * 0.5, own, on)
	for j in n:
		var a0 := TAU * j / n
		var a1 := TAU * (j + 1) / n
		k.tri(st, c, c + (side * cos(a0) + Vector3.UP * sin(a0)) * r, c + (side * cos(a1) + Vector3.UP * sin(a1)) * r, col, out,
				Vector2(0.5, 0.5), Vector2(0.5 + 0.5 * cos(a0), 0.5 - 0.5 * sin(a0)), Vector2(0.5 + 0.5 * cos(a1), 0.5 - 0.5 * sin(a1)))


# A big round window's deep surround: a turned stone ring the glass sits back in, a slim frame, two thin bars off its middle.
static func porthole(k, c: Vector3, out: Vector3, r: float, stone: Color, metal: Color) -> void:
	var side := Vector3.UP.cross(out).normalized()
	var bas := Basis(side, out, side.cross(out))
	k.lathe(k.st("marble"), [[r + 0.17, -0.01, stone], [r + 0.17, 0.045, null, true], [r + 0.145, 0.07, null, true], [r + 0.06, 0.085, null, true], [r + 0.035, 0.1, null, true],
			[r - 0.005, 0.1, null, true], [r - 0.03, 0.02]], 32, c, Callable(), bas)
	var g: SurfaceTool = k.st("gilt")
	k.torus(g, c + out * 0.034, out, r - 0.03, 0.02, metal, 32, 5)
	var x := r * 0.36
	var hx := sqrt(r * r - x * x) - 0.03
	k.bar(g, c + out * 0.034 - side * x - Vector3.UP * hx, c + out * 0.034 - side * x + Vector3.UP * hx, 0.012, metal, 6, false)
	k.bar(g, c + out * 0.034 - side * x, c + out * 0.034 + side * (r - 0.03), 0.011, metal, 6, false)


# A screen of upright slats on a wall, u0..u1 along it and y0..y1 up it (o the wall's face at u = 0, wb its x along, z out).
static func slats(k, o: Vector3, wb: Basis, u0: float, u1: float, y0: float, y1: float, col: Color) -> void:
	var ym := (y0 + y1) * 0.5
	k.cbox(k.st("timber"), o + wb.x * ((u0 + u1) * 0.5) + Vector3.UP * ym + wb.z * 0.004, Vector3(u1 - u0, y1 - y0, 0.024), 0.004, col.darkened(0.45), wb)
	var n := int(round((u1 - u0) / 0.115))
	for i in n:
		var u := lerpf(u0, u1, (i + 0.5) / n)
		var h := fposmod(sin(i * 7.1 + u0 * 3.0) * 91.7, 1.0)
		k.board(k.st("timber"), o + wb.x * u + Vector3.UP * ym + wb.z * 0.038, Vector3(0.062, y1 - y0 - 0.03, 0.048), col.lightened(0.12 * h) if h > 0.4 else col.darkened(0.1 * h), wb, 0.006)


# The tower's stone dressings: four shallow pilasters between the windows, corbels under the gallery, a band below them.
static func tower_dress(k, F: float, G: float, rs: Callable, stone: Color) -> void:
	var st: SurfaceTool = k.st("marble")
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var out := Vector3(cos(a), 0, sin(a))
		var ex := Vector3.UP.cross(out)
		for part: Array in [[F + 0.4, F + 3.06], [F + 3.24, F + 5.46]]:
			var y0: float = part[0]
			var y1: float = part[1]
			var p0 := out * (float(rs.call(y0)) - 0.02) + Vector3.UP * y0
			var p1 := out * (float(rs.call(y1)) - 0.02) + Vector3.UP * y1
			var ey := (p1 - p0).normalized()
			var bas := Basis(ex, ey, ex.cross(ey))
			k.cbox(st, (p0 + p1) * 0.5, Vector3(0.3, y1 - y0, 0.13), 0.012, stone, bas)
			k.cbox(st, p0 + ey * 0.09, Vector3(0.38, 0.18, 0.18), 0.02, stone.darkened(0.02), bas)
			k.cbox(st, p1 - ey * 0.06, Vector3(0.38, 0.12, 0.18), 0.02, stone.darkened(0.02), bas)
	var yb := F + 5.52
	var rb: float = rs.call(yb)
	k.lathe(st, [[rb - 0.03, yb - 0.07, stone], [rb + 0.05, yb - 0.055], [rb + 0.07, yb], [rb + 0.05, yb + 0.055], [rb - 0.03, yb + 0.07]], 36)
	var prof := [Vector2(1.44, G - 0.98), Vector2(1.545, G - 0.98), Vector2(1.575, G - 0.9), Vector2(1.57, G - 0.8), Vector2(1.6, G - 0.7), Vector2(1.67, G - 0.6), Vector2(1.72, G - 0.5), Vector2(1.72, G - 0.36), Vector2(1.44, G - 0.5)]
	for i in 20:
		var a := TAU * (i + 0.5) / 20.0
		var out := Vector3(cos(a), 0, sin(a))
		var ex := Vector3.UP.cross(out)
		var at := func(p: Vector2, x: float) -> Vector3: return out * p.x + Vector3.UP * p.y + ex * x
		k.grp(st)
		for j in range(1, prof.size() - 2):
			var d: Vector2 = prof[j + 1] - prof[j]
			k.quad(st, at.call(prof[j], -0.065), at.call(prof[j + 1], -0.065), at.call(prof[j + 1], 0.065), at.call(prof[j], 0.065), stone, out * d.y - Vector3.UP * d.x)
		k.grp(st)
		k.quad(st, at.call(prof[0], -0.065), at.call(prof[1], -0.065), at.call(prof[1], 0.065), at.call(prof[0], 0.065), stone, Vector3.DOWN)
		for x: float in [-0.065, 0.065]:
			k.grp(st)
			for t: Array in cut_up(PackedVector2Array(prof)):
				k.tri(st, at.call(t[0], x), at.call(t[1], x), at.call(t[2], x), stone, ex * signf(x))
