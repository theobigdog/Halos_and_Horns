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
		m.shader = FK.shader(MODES[b])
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
static func words(s: String, h: float, c: Vector2, turn := 0.0, step := 5.0) -> Array:
	var key := "words|%s|%s" % [s, step]
	if not _made.has(key):
		var tm := TextMesh.new()
		tm.text = s
		tm.font = load("res://assets/fonts/Inter-SemiBold.otf")   # (made bolder by FontVariation, its N, M, A and W come out empty)
		tm.font_size = 96
		tm.pixel_size = 1.0 / 96.0
		tm.depth = 0.0
		tm.curve_step = step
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
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	float part = COLOR.a;
	float height = 0.0;
	float rough = 0.95;
	vec3 n0 = normalize(ln);
	vec3 t = abs(n0.y) > 0.995 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n0));
	vec2 q = vec2(dot(lp, t), dot(lp, cross(n0, t)));   // along the face (level), and up it
	float px = max(fwidth(q.x), fwidth(q.y));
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
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.008, 0.03, px)));
}
"""


# The thatch's own material (hollow_buildings.gd _mat asks for it: house_kit.gd's THATCH), the same at every quality.
static func thatch() -> ShaderMaterial:
	if not _mats.has("thatch"):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(THATCH_SHADER)
		var m := ShaderMaterial.new()
		m.shader = sh
		_mats["thatch"] = m
	return _mats["thatch"]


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

# bucket -> the shader's mode. b_cwall: limestone (COLOR.a 1 and 0.5 the paving of the villa's two roofs, 0.2 the cottage's chimney), b_cshaft: the
# tower's ashlar under its coat of lime, b_ctile: glazed tiles (UV: across the tile -1..1, up it from its foot in courses), b_croom: a window's room.
# b_crender: the villa's render, b_clime: the cottage's old lime plaster, b_cmarble: their marble (COLOR.a 1 in one piece, 0.85 a box in
# blocks, 0.7 a round one in blocks). The three walls (b_cshaft, b_crender, b_clime) read UV: x how much dirt has gathered there, y how worn it is;
# b_crender also UV2: metres to the nearest joint, along the wall and up it (scripts/cloud_house_skin.gd lays all of that).
const CLOUD_MODES := {"b_cwall": 0, "b_cshaft": 1, "b_ctile": 2, "b_croom": 3, "b_crender": 4, "b_clime": 5, "b_cmarble": 6}

const CLOUD_HOUSE_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform float night = 0.0;
varying vec3 lp;
varying vec3 ln;
varying flat vec3 ro;   // (the same at every corner: flat, or it speckles on some cards)
""" + preload("res://scripts/stone_glsl.gd").LIB + """
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
// a joint: 1 in it, 0 off it (d: how far from its middle, half: half its width), never thinner than a pixel, then paler
float joint(float d, float half_w, float px) {
	return (1.0 - smoothstep(half_w, half_w + max(px, 0.0015), d)) * min(1.0, half_w * 3.0 / max(px, 0.0001));
}
// strokes of a trowel laid over one another, `cell` metres apart, turned up to `turn` radians: of those that reach p the topmost. xy: the place in
// that stroke (along it, across it; metres), z its own number, w how far in from its edge (0 the edge, 1 its middle)
vec4 strokes(vec2 p, float cell, float turn) {
	vec2 c0 = floor(p / cell);
	float best = -1.0;
	vec4 got = vec4(p, 0.0, 1.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = c0 + vec2(float(i), float(j));
			float h = h21(c + 3.1);
			vec2 d = p - (c + 0.5 + 0.7 * (vec2(h21(c + 11.7), h21(c + 23.3)) - 0.5)) * cell;
			float a = (h21(c + 37.9) - 0.5) * turn;
			d = vec2(cos(a) * d.x + sin(a) * d.y, cos(a) * d.y - sin(a) * d.x);
			d.y += d.x * d.x * (h21(c + 5.5) - 0.3) * 0.9 / cell;
			vec2 r = d / (vec2(1.1, 0.66) * cell);
			float e = 1.0 - sqrt(length(r * r));          // (a round-cornered oblong)
			if (e > 0.0 && h > best) {
				best = h;
				got = vec4(d, h, e);
			}
		}
	}
	return got;
}
// dirt gathered on a wall: `much` 0..1 from its corners, broken up, drawn down a little by the rain
vec3 soiled(vec3 c, float much, vec2 q) {
	float b = vn(vec2(q.x * 8.0, q.y * 1.3)) * 0.5 + vn(q * 3.1 + 9.0) * 0.3 + vn(q * 21.0) * 0.2;
	float a = smoothstep(0.12, 1.05, much * (0.45 + 1.1 * b) + (b - 0.5) * 0.12);
	return mix(c, c * vec3(0.68, 0.645, 0.6), a);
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
	float swell = 0.0;     // (the slow unevenness of a wall: seen from much farther off)
	float rough = 0.8;
	float spec = 0.4;
	vec3 emit = vec3(0.0);
	float px = max(length(dFdx(lp)), length(dFdy(lp)));
	float fine = 1.0 - smoothstep(0.003, 0.012, px);
	if (mode == 0) {
		bool top = abs(n0.y) > 0.7;
		bool front = abs(n0.z) * 1.05 + 0.01 > abs(n0.x);
		bool up = COLOR.a < 0.75;
		vec2 q = top ? lp.xz : vec2(front ? lp.x : lp.z, lp.y);
		vec2 o = up ? vec2(front ? -1.2 : -2.0, 4.4) : vec2(front ? -4.0 : -2.4, 1.2);
		vec2 s = up ? vec2(front ? 1.375 : 1.25, 0.7) : vec2(front ? 1.33333 : 1.2, 0.75);
		if (top) { o = vec2(-4.0, -2.4); s = vec2(0.66667, 0.6); }
		bool stack = COLOR.a < 0.3;                      // (the cottage's chimney: small blocks, each course breaking the joints of the last)
		if (stack) { o = vec2(front ? 1.0 : -1.25, 0.12); s = vec2(0.6, 0.3); }
		vec2 c = (q - o) / s;
		if (stack) { c.x += 0.5 + (mod(floor(c.y), 2.0) < 0.5 ? 0.2 : -0.17) * (front ? 1.0 : -1.0); }
		vec2 id = floor(c);
		vec2 e = (0.5 - abs(fract(c) - 0.5)) * s;
		float d = min(e.x, e.y);
		float h = h21(id + (up ? 40.0 : 0.0) + (front ? 7.0 : 0.0) + n0.x * 3.0 + n0.z * 5.0);
		float gap = joint(d, stack ? 0.004 : 0.006, px) * (stack ? 0.55 : 1.0);
		// limestone: beds running level, a little shell in it, each panel cut from its own piece
		vec2 g = q + h * 17.0;
		float bed = vn(vec2(g.x * 0.7, g.y * 9.0)) * 0.6 + vn(vec2(g.x * 2.0, g.y * 26.0)) * 0.4;
		float grit = vn(g * 95.0) * 0.6 + vn(g * 210.0) * 0.4;
		float pit = smoothstep(0.76, 0.86, vn(vec2(g.x * 26.0, g.y * 60.0))) * smoothstep(0.45, 0.65, bed) * fine;
		col *= (0.945 + 0.055 * h) * (0.95 + 0.07 * bed) * (1.0 + (grit - 0.5) * 0.05 * fine);
		col *= 1.0 - 0.16 * pit;
		// rain off the copings, a little gray gathered along each foot
		if (!top && !stack) {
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
		// the stones, where they show: a shade darker and warmer than the coat, no two alike
		vec3 bare = col * vec3(0.88, 0.85, 0.795) * (0.84 + 0.24 * h) * (0.94 + 0.08 * cloud) * (1.0 + ((grit - 0.5) * 0.1 + (tool - 0.5) * 0.1) * fine);
		bare = mix(bare, bare * vec3(1.0, 0.95, 0.86), smoothstep(0.7, 0.95, h21(vec2(idx + 31.0, row))));
		bare *= 1.0 - 0.45 * gap - 0.1 * soft;
		float hs = -0.007 * gap - 0.004 * soft + ((h - 0.5) * 0.002) + (grit * 0.0005 + tool * 0.0006) * fine;
		// the coat of lime over them: thin, brushed on, the joints and the taller stones telling through it; gone in patches
		vec2 w = vec2(a * 6.2831853 * r, lp.y);
		float left = UV.y + (vn(w * 1.6 + 4.0) - 0.5) * 0.95 + (vn(w * 4.7) - 0.5) * 0.42 + (vn(w * 15.0) - 0.5) * 0.17 + (vn(w * 47.0) - 0.5) * 0.07 * fine + (h - 0.5) * 0.16;
		float ew = max(px * 3.0, 0.012);
		float off = smoothstep(0.62 - ew, 0.62 + ew, left);
		float thin = smoothstep(0.34, 0.62, left);                  // (worn thin toward a patch's edge: the stone's color comes through)
		vec4 st = strokes(w, 0.5, 1.4);
		float brush = vn(vec2(st.x * 6.0 + st.z * 40.0, st.y * 170.0));
		vec3 coat = col * (0.965 + 0.05 * vn(w * 0.8) + 0.035 * (st.z - 0.5)) * (1.0 + ((brush - 0.5) * 0.05 + (grit - 0.5) * 0.05) * fine);
		coat *= 1.0 - (0.085 * gap + 0.035 * soft) * (1.0 - 0.5 * h);
		coat = mix(coat, coat * vec3(0.93, 0.895, 0.835), thin * 0.75);
		float crk = st_crack(w, 1.9, 0.3, 0.0016) * min(1.0, 0.0022 / max(px, 0.0001));
		coat *= 1.0 - 0.4 * crk;
		float lip = smoothstep(0.62, 0.68, left) * (1.0 - smoothstep(0.68, 0.8, left));
		col = mix(coat, bare * (1.0 - 0.2 * lip), off);
		col = soiled(col, UV.x * 0.75, w);
		height = mix(hs * 0.3 + (brush * 0.0004 + grit * 0.0003) * fine - 0.001 * crk + 0.006 * (1.0 - 0.5 * thin), hs, off);
		swell = (vn(w * 1.4 + 7.0) * 0.011 + dot(st.xy, vec2(h21(vec2(st.z, 1.0)), h21(vec2(st.z, 2.0))) - 0.5) * 0.02) * (1.0 - off);
		rough = 0.9;
	} else if (mode == 2) {
		// glaze: thick and deep where it ran down to the foot, thin and pale up by the head and at the sides
		float x = UV.x;
		float y = UV.y;
		vec2 g = lp.xz * vec2(1.0, 1.3) + lp.y * vec2(0.6, 0.35);
		float run = vn(vec2(x * 5.0 + lp.x * 9.0 + lp.z * 7.0, y * 1.2 + lp.y));
		float pool = smoothstep(0.42, 0.0, y);
		float rim = smoothstep(0.72, 1.0, abs(x));
		float f2 = 1.0 - smoothstep(0.01, 0.05, px);
		float shade = mix(1.0, (0.95 + 0.1 * run) * (1.0 - 0.12 * pool), f2);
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
	} else if (mode == 4) {
		// a mineral render: floated in wide sweeps, scraped before it was hard, so its grain stands open; joints as thin shadow gaps
		bool flat_on = abs(n0.y) > 0.7;
		bool front = abs(n0.z) > abs(n0.x);
		vec2 w = flat_on ? lp.xz : vec2(front ? lp.x : lp.z, lp.y);
		w += floor(n0.xz * 2.0 + 0.5) * 13.7;
		vec4 st = strokes(w, 0.95, 1.1);
		float ring = length(st.xy + vec2(0.0, 1.15));                // (an arm's sweep: rings round a shoulder)
		float sweep = vn(vec2(ring * 75.0, st.x * 2.4 + st.z * 60.0)) * 0.6 + vn(vec2(ring * 24.0, st.x * 1.1 + st.z * 60.0)) * 0.4;
		float seen = 1.0 - smoothstep(0.006, 0.03, px);
		float grit = vn(w * 130.0) * 0.55 + vn(w * 290.0) * 0.45;
		float torn = smoothstep(0.72, 0.92, vn(vec2(st.x * 95.0 + st.z * 90.0, st.y * 210.0)));  // (where the scraper pulled a grain out)
		float tone = vn(w * 0.55) * 0.55 + vn(w * 1.9 + 3.0) * 0.3 + vn(w * 6.5) * 0.15;
		col *= 0.95 + 0.08 * tone + 0.03 * (st.z - 0.5);
		col = mix(col, col * vec3(1.0, 0.975, 0.93), smoothstep(0.4, 0.75, vn(w * 0.9 + 21.0)) * 0.8);
		col *= 1.0 + (sweep - 0.5) * 0.075 * seen + (grit - 0.5) * 0.1 * fine;
		col *= 1.0 - 0.09 * torn * fine;
		float d = min(UV2.x, UV2.y);
		float gap = joint(d, 0.0055, px);
		col = soiled(col, UV.x * 0.62 + 0.14 * smoothstep(0.1, 0.0, d), w);
		col *= 1.0 - 0.62 * gap;
		height = grit * 0.0011 * fine - torn * 0.0011 * fine + sweep * 0.0009 * seen - 0.008 * gap;
		swell = vn(w * 0.9 + 5.0) * 0.012 + vn(w * 2.6) * 0.0035;
		rough = 0.93;
		spec = 0.3;
	} else if (mode == 5) {
		// old lime plaster, laid on by hand between the timbers: every stroke of the trowel a facet of its own, its limewash many coats thick,
		// hairline cracks, the sandy ground coming through where weather and shoulders have rubbed it
		bool front = abs(n0.z) > abs(n0.x);
		vec2 w = vec2(front ? lp.x : lp.z, lp.y) + floor(n0.xz * 2.0 + 0.5) * 9.3;
		vec4 st = strokes(w, 0.36, 2.6);
		float seen = 1.0 - smoothstep(0.006, 0.03, px);
		float drag = vn(vec2(st.x * 3.5 + st.z * 70.0, st.y * 120.0)) * 0.6 + vn(vec2(st.x * 9.0 + st.z * 30.0, st.y * 330.0)) * 0.4;
		float ridge = smoothstep(0.1, 0.02, st.w) * (0.35 + 0.65 * vn(w * 11.0));     // (what squeezed out from under the trowel's edge)
		float sand = vn(w * 170.0) * 0.6 + vn(w * 380.0) * 0.4;
		float hair = smoothstep(0.8, 0.9, vn(vec2(st.x * 40.0, st.y * 7.0 + st.z * 50.0))) * smoothstep(0.55, 0.75, vn(w * 19.0));  // (chopped hair and straw in it)
		float tone = vn(w * 0.7 + 2.0) * 0.5 + vn(w * 2.3) * 0.32 + vn(w * 7.0) * 0.18;
		col *= 0.9 + 0.14 * tone + 0.055 * (st.z - 0.5);
		col = mix(col, col * vec3(1.0, 0.95, 0.85), smoothstep(0.42, 0.72, vn(w * 1.1 + 17.0)));       // (one coat yellower than the next)
		float worn = UV.y + (vn(w * 2.1 + 8.0) - 0.5) * 0.9 + (vn(w * 6.3) - 0.5) * 0.45 + (vn(w * 23.0) - 0.5) * 0.2;
		float off = smoothstep(0.6 - max(px * 4.0, 0.03), 0.6 + max(px * 4.0, 0.03), worn);
		vec3 ground = col * vec3(0.87, 0.79, 0.67) * (0.93 + 0.14 * sand * fine + 0.07 * (1.0 - fine));
		col *= 1.0 + ((drag - 0.5) * 0.09 + ridge * 0.05) * seen + (sand - 0.5) * 0.05 * fine;
		col = mix(col, ground, off * 0.85);
		col *= 1.0 - 0.14 * hair * fine;
		float crk = max(st_crack(w, 1.35, 0.34, 0.0018), st_crack(w + 5.0, 3.4, 0.2, 0.0011) * 0.7) * min(1.0, 0.003 / max(px, 0.0001));
		col = soiled(col, UV.x, w);
		col *= 1.0 - 0.5 * crk;
		height = drag * 0.0011 * seen + ridge * 0.0016 * seen + sand * 0.0005 * fine - 0.0014 * crk + (1.0 - off) * 0.0016;
		swell = vn(w * 1.7 + 5.0) * 0.022 + vn(w * 4.6) * 0.005 + dot(st.xy, vec2(h21(vec2(st.z, 1.0)), h21(vec2(st.z, 2.0))) - 0.5) * 0.05;
		rough = 0.95;
		spec = 0.25;
	} else if (mode == 6) {
		// white marble: gray clouds in it, veins that part and join, thick and thin; honed, not polished
		bool front = abs(n0.z) > abs(n0.x);
		float round_r = max(length(lp.xz), 0.01);
		bool rnd = COLOR.a < 0.78;
		float u = rnd ? atan(lp.z, lp.x) * 1.0 : (front ? lp.x : lp.z);
		float len = rnd ? 6.2831853 / 9.0 : 1.04;
		float cell = COLOR.a > 0.95 ? 0.0 : floor(u / len + 0.37);
		float d = COLOR.a > 0.95 || abs(n0.y) > 0.97 ? 9.0 : (0.5 - abs(fract(u / len + 0.37) - 0.5)) * len * (rnd ? round_r : 1.0);
		vec3 p = lp + cell * vec3(3.7, 1.9, 5.3);
		vec3 a3 = vec3(vn(p.xy * 1.3 + p.z), vn(p.yz * 1.3 + p.x + 7.0), vn(p.zx * 1.3 + p.y + 3.0));
		float run = dot(p, vec3(0.62, 0.55, 0.42)) + dot(a3, vec3(0.42, 0.3, 0.36));
		float small = vn(vec2(run * 9.0, p.y * 7.0 + p.x * 5.0));
		float v1 = abs(fract(run * 1.75 + small * 0.05) - 0.5);
		float v2 = abs(fract(dot(p, vec3(-0.5, 0.7, 0.5)) * 1.7 + a3.x * 0.9 + small * 0.06) - 0.5);
		float w1 = 0.006 + 0.03 * a3.y * a3.y;
		float vein = (1.0 - smoothstep(0.0, w1 + px, v1)) * (0.35 + 0.65 * a3.z) + (1.0 - smoothstep(0.0, 0.006 + px * 1.7, v2)) * 0.45 * smoothstep(0.45, 0.7, a3.y);
		vein *= 1.0 - 0.75 * smoothstep(0.006, 0.03, px);
		float haze = smoothstep(0.2, 0.0, v1) * (0.3 + 0.7 * a3.z);
		float grain = vn(p.xy * 60.0 + p.z * 41.0) * 0.5 + vn(p.zy * 23.0 + p.x * 17.0) * 0.5;       // (its crystals)
		col *= 0.92 + 0.11 * a3.x + (grain - 0.5) * 0.05 * fine;
		col = mix(col, col * vec3(1.0, 0.97, 0.91), smoothstep(0.5, 0.8, a3.y) * 0.7);
		col = mix(col, col * vec3(0.80, 0.82, 0.87), haze * 0.75);
		col = mix(col, col * vec3(0.52, 0.55, 0.62), min(vein, 1.0) * 0.8);
		float gap = joint(d, 0.003, px);
		col *= 1.0 - 0.5 * gap;
		col = soiled(col, 0.5 * smoothstep(1.55, 1.2, lp.y) * step(lp.y, 1.6), vec2(u, lp.y));
		height = -0.003 * gap - 0.0012 * smoothstep(0.012, 0.0, d);
		rough = 0.46 - 0.05 * min(vein, 1.0) + 0.05 * a3.x;
		spec = 0.5;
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
		r.x = abs(r.x) < 0.0001 ? 0.0001 : r.x;
		r.y = abs(r.y) < 0.0001 ? 0.0001 : r.y;
		vec3 t3 = (far - at) / r;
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
	if (mode != 3) {
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		grad *= min(1.0, abs(det) * 0.8 / max(length(grad), 1e-12));
		vec3 slow = sign(det) * (dFdx(swell) * r1 + dFdy(swell) * r2);
		slow *= min(1.0, abs(det) * 0.2 / max(length(slow), 1e-12)) * (1.0 - smoothstep(0.03, 0.09, px));
		NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.008, 0.03, px)) - slow);
	}
}
"""


static func cloud_material(bucket: String) -> ShaderMaterial:
	if not _mats.has(bucket):
		if not _mats.has("cloud_houses"):
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(CLOUD_HOUSE_SHADER)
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
	k.quad(st, a.call(-half, L + 0.003, -0.027), a.call(half, L + 0.003, -0.027), a.call(half, L - 0.35, -0.04), a.call(-half, L - 0.35, -0.04), col.darkened(0.12), nrm,
			Vector2(0, 0.1), Vector2(0, 0.1), Vector2(0, 0.6), Vector2(0, 0.6))
	k.grp(st)
	k.quad(st, a.call(-half, L + 0.003, -0.027), a.call(half, L + 0.003, -0.027), a.call(half, L + 0.003, -0.06), a.call(-half, L + 0.003, -0.06), col.darkened(0.3), down)
	# (each verge bedded in a white fillet, which closes the gap between tiles and deck)
	for sx: float in [-1.0, 1.0]:
		k.cbox(k.st("paint"), o + ex * sx * (half - 0.008) + down * (L * 0.5 + 0.004) - nrm * 0.026, Vector3(0.046, 0.076, L), 0.01, Color(0.93, 0.93, 0.91), Basis(ex, nrm, ex.cross(nrm)))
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


# Beads up an onion dome from the eaves to its point, and a moulded ring round its foot: prof [[radius, height], ...].
static func onion(k, prof: Array, metal: Color) -> void:
	var g: SurfaceTool = k.st("gilt")
	var line := []
	for i in range(1, prof.size() - 2):
		for j in 3:
			var p := []
			for o: int in [-1, 0, 1, 2]:
				var e: Array = prof[clampi(i + o, 0, prof.size() - 1)]
				p.append(Vector2(e[0], e[1]))
			line.append((p[1] as Vector2).lerp(p[2], j / 3.0))
	line.append(Vector2(prof[prof.size() - 2][0], prof[prof.size() - 2][1]))
	for i in 16:
		var a := TAU * (i + 0.5) / 16.0
		var d := Vector3(cos(a), 0, sin(a))
		k.tube(g, line.map(func(p: Vector2) -> Vector3: return d * (p.x + 0.004) + Vector3.UP * p.y), 0.026, metal.darkened(0.1), 5, false)
	var y: float = prof[1][1]
	k.torus(g, Vector3(0, y, 0), Vector3.UP, float(prof[1][0]) + 0.01, 0.045, metal.darkened(0.06), 48, 6)
	var n: Array = prof[prof.size() - 2]
	k.lathe(g, [[float(n[0]) - 0.03, float(n[1]) - 0.1, metal], [float(n[0]) + 0.08, float(n[1]) - 0.09], [float(n[0]) + 0.1, float(n[1]) - 0.02], [float(n[0]) + 0.05, float(n[1]) + 0.04], [float(n[0]) - 0.06, float(n[1]) + 0.05]], 16)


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
	k.lathe(k.st("b_cmarble"), [[r + 0.17, -0.01, stone], [r + 0.17, 0.045, null, true], [r + 0.145, 0.07, null, true], [r + 0.06, 0.085, null, true], [r + 0.035, 0.1, null, true],
			[r - 0.005, 0.1, null, true], [r - 0.03, 0.02]], 44, c, Callable(), bas)
	var g: SurfaceTool = k.st("gilt")
	k.torus(g, c + out * 0.034, out, r - 0.03, 0.02, metal, 44, 5)
	var x := r * 0.36
	var hx := sqrt(r * r - x * x) - 0.03
	k.bar(g, c + out * 0.034 - side * x - Vector3.UP * hx, c + out * 0.034 - side * x + Vector3.UP * hx, 0.012, metal, 6, false)
	k.bar(g, c + out * 0.034 - side * x, c + out * 0.034 + side * (r - 0.03), 0.011, metal, 6, false)


# A screen of upright slats on a wall, u0..u1 along it and y0..y1 up it (o the wall's face at u = 0, wb its x along, z out).
static func slats(k, o: Vector3, wb: Basis, u0: float, u1: float, y0: float, y1: float, col: Color) -> void:
	var ym := (y0 + y1) * 0.5
	var Wear: GDScript = load("res://scripts/cloud_house_skin.gd")
	Wear.plank(k, o + wb.x * ((u0 + u1) * 0.5) + Vector3.UP * ym + wb.z * 0.004, Vector3(u1 - u0, y1 - y0, 0.024), col.darkened(0.5), wb, 32, 0.004)
	var n := int(round((u1 - u0) / 0.115))
	for i in n:
		var u := lerpf(u0, u1, (i + 0.5) / n)
		var h := fposmod(sin(i * 7.1 + u0 * 3.0) * 91.7, 1.0)
		Wear.plank(k, o + wb.x * u + Vector3.UP * ym + wb.z * 0.038, Vector3(0.062, y1 - y0 - 0.03, 0.048), col.lightened(0.12 * h) if h > 0.4 else col.darkened(0.1 * h), wb, 32, 0.006)


# The tower's stone dressings: four shallow pilasters between the windows, corbels under the gallery, a band below them.
static func tower_dress(k, F: float, G: float, rs: Callable, stone: Color) -> void:
	var st: SurfaceTool = k.st("b_cmarble")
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


# ---------------------------------------------------------------- 126: the backs of the town buildings
# (town_buildings.gd's own helpers draw these, handed in as T; metres, the building's own space. u runs to the right along a
# face seen from outside, as there. Everything goes in its "fine" and "glass" parts, which nobody bumps into: what is
# solid stays the plain block it was. Nothing stands out more than 13 cm.)

# kind -> [width, height, its foot over the storey's floor]
const BACK_WIN := {"sash": [0.76, 1.3, 0.94], "kitchen": [1.06, 0.95, 1.2], "bath": [0.5, 0.72, 1.45], "stair": [0.68, 1.4, -0.52], "bar": [0.72, 0.62, 1.55], "blind": [0.76, 1.3, 0.94]}

# Per building: what is where, [kind, u, storey]; stack: the soil pipe's u; meters, grilles [u, y] on the ground floor's back;
# head: how its openings are spanned; door: its make and colour; sash: its windows' paint; inner: H's tall half over its low one.
const BACKS_OF := {
	"A": {"back": [["bar", -0.3, 0], ["sash", -1.55, 1], ["bath", 0.15, 1], ["sash", 1.5, 1]], "right": [["sash", 1.2, 1], ["blind", -0.7, 1]],
			"left": [["bath", -1.9, 1], ["blind", -0.1, 1]], "stack": 0.82, "meters": 1.75, "grilles": [[1.5, 2.45]], "head": "stone", "door": ["ledged", Color(0.24, 0.28, 0.26)], "sash": Color(0.92, 0.91, 0.87)},
	"B": {"back": [["kitchen", -0.8, 0], ["bath", 0.75, 0], ["sash", 2.2, 0], ["stair", -2.5, 1], ["sash", -0.8, 1], ["bath", 0.75, 1], ["sash", 2.2, 1]],
			"right": [["sash", 0.9, 0], ["sash", 0.9, 1], ["blind", -0.9, 1]], "left": [["blind", -0.9, 0], ["sash", -0.9, 1]], "stack": 1.36, "meters": -1.72, "grilles": [[-0.02, 2.3]],
			"head": "arch", "door": ["glazed", Color(0.45, 0.16, 0.13)], "sash": Color(0.92, 0.91, 0.87)},
	"C": {"back": [["bar", 0.15, 0], ["stair", -1.6, 1], ["stair", -1.6, 2], ["sash", 0.1, 1], ["sash", 0.1, 2], ["bath", 1.3, 1], ["bath", 1.3, 2]],
			"right": [["sash", 0.8, 1], ["blind", 0.8, 2]], "left": [["blind", -0.8, 1], ["sash", -0.8, 2]], "stack": 1.86, "meters": 1.15, "grilles": [[-0.62, 2.5]],
			"head": "stone", "door": ["ledged", Color(0.24, 0.28, 0.26)], "sash": Color(0.92, 0.91, 0.87)},
	"D": {"back": [["kitchen", -0.7, 0], ["bar", 1.0, 0], ["bar", 2.35, 0], ["sash", -2.5, 1], ["bath", -0.9, 1], ["sash", 0.75, 1], ["sash", 2.35, 1],
			["sash", -2.5, 2], ["bath", -0.9, 2], ["sash", 0.75, 2], ["blind", 2.35, 2]], "right": [["sash", -0.8, 1], ["sash", -0.8, 2], ["bath", 1.3, 1]],
			"left": [["blind", 0.6, 1], ["sash", 0.6, 2]], "stack": -1.6, "meters": 0.25, "grilles": [[1.7, 2.6]], "head": "arch", "door": ["steel", Color(0.17, 0.25, 0.37)], "sash": Color(0.9, 0.87, 0.76)},
	"E": {"back": [["bar", 0.95, 0], ["bar", 2.65, 0], ["stair", -3.4, 1], ["stair", -3.4, 2], ["sash", -1.75, 1], ["bath", -0.2, 1], ["sash", 1.2, 1], ["sash", 2.9, 1],
			["sash", -1.75, 2], ["bath", -0.2, 2], ["blind", 1.2, 2], ["sash", 2.9, 2]], "right": [["sash", 0.9, 1], ["sash", 0.9, 2]], "left": [["sash", -0.9, 2]],
			"stack": 0.38, "meters": -2.1, "grilles": [], "head": "soldier", "door": ["ledged", Color(0.24, 0.28, 0.26)], "sash": Color(0.92, 0.91, 0.87), "lean": true},
	"F": {"back": [["bar", -1.85, 0], ["bar", 0.0, 0], ["kitchen", 1.9, 0], ["sash", 3.35, 0], ["sash", -3.3, 1], ["bath", -1.9, 1], ["stair", 0.0, 1], ["sash", 1.9, 1], ["sash", 3.35, 1],
			["sash", -3.3, 2], ["bath", -1.9, 2], ["stair", 0.0, 2], ["blind", 1.9, 2], ["sash", 3.35, 2]], "right": [["sash", 0.9, 1], ["blind", 0.9, 2]],
			"left": [["sash", -0.9, 1], ["sash", -0.9, 2], ["blind", 0.8, 1]], "stack": -1.32, "meters": 2.68, "grilles": [[-2.45, 2.6], [0.66, 1.9]], "head": "arch", "door": ["glazed", Color(0.2, 0.34, 0.26)], "sash": Color(0.92, 0.91, 0.87)},
	"G": {"back": [["bar", -1.75, 0], ["bar", 0.6, 0], ["bar", 2.75, 0], ["stair", -3.4, 1], ["stair", -3.4, 2], ["sash", -1.75, 1], ["blind", -1.75, 2], ["sash", 0.1, 1], ["bath", 1.5, 1], ["sash", 2.9, 1],
			["sash", 0.1, 2], ["bath", 1.5, 2], ["sash", 2.9, 2]], "right": [["sash", 0.9, 1], ["sash", 0.9, 2]], "left": [["blind", -0.9, 1], ["sash", -0.9, 2], ["bath", 0.7, 2]],
			"stack": 2.08, "meters": 1.5, "grilles": [[-0.55, 2.55]], "head": "stone", "door": ["steel", Color(0.4, 0.42, 0.44)], "sash": Color(0.86, 0.85, 0.8)},
	"H": {"back": [["kitchen", -1.75, 0], ["bar", 0.7, 0], ["bar", 2.9, 0], ["bath", -3.6, 1], ["sash", -1.9, 1], ["sash", 0.1, 1], ["stair", 1.6, 1], ["sash", 3.0, 1],
			["bath", -3.6, 2], ["sash", -1.9, 2], ["sash", 0.1, 2], ["stair", 1.6, 2], ["sash", 3.0, 2], ["sash", 0.1, 3], ["stair", 1.6, 3], ["blind", 3.0, 3]],
			"right": [["sash", 0.6, 1], ["blind", 0.6, 2]], "left": [["sash", -0.9, 1], ["blind", -0.9, 2], ["sash", -0.9, 3]], "inner": [["bath", 0.3, 3]], "stack": -2.66, "meters": 2.24, "grilles": [[3.75, 2.5], [-0.45, 2.5]],
			"head": "soldier", "door": ["glazed", Color(0.34, 0.24, 0.16)], "sash": Color(0.16, 0.2, 0.2)},
}


# The openings on a face ("back", "right", "left", "inner"), for the wall drawn round them: [u0, y0, u1, y1].
static func town_holes(L: String, face: String) -> Array:
	var out := []
	for w: Array in BACKS_OF[L].get(face, []):
		var s: Array = BACK_WIN[w[0]]
		var y := 3.15 * int(w[2]) + float(s[2])
		out.append([float(w[1]) - float(s[0]) * 0.5, y, float(w[1]) + float(s[0]) * 0.5, y + float(s[1])])
	return out


# Where smoke came out of those openings in the hellish ones (holy_houses/town_a.gd's ops): some windows, each its own amount.
static func town_soot(L: String) -> Array:
	var out := []
	for face: Array in [["back", 1.0], ["right", 2.0], ["left", 3.0]]:
		var hs := town_holes(L, face[0])
		for i in hs.size():
			var h: Array = hs[i]
			var r := fposmod(sin(float(h[0]) * 12.9 + float(h[1]) * 7.7 + float(face[1]) * 3.1) * 437.5, 1.0)
			if r < 0.45 or BACKS_OF[L][face[0]][i][0] == "blind":
				continue
			out.append([face[1], (float(h[0]) + float(h[2])) * 0.5, (float(h[2]) - float(h[0])) * 0.5, h[3], h[1], 0.25 + 0.75 * fposmod(r * 9.3, 1.0)])
	return out


# Everything on the backs and sides of building L. walls: the wall's colour at (face, u, storey).
static func town_back(T, k: Dictionary, L: String, spec: Dictionary, walls: Callable) -> void:
	var o: Dictionary = BACKS_OF[L]
	var blocks: Array = spec["blocks"]
	var zb: float = spec["zb"]
	var x0: float = blocks[0][0]
	var x1: float = blocks[blocks.size() - 1][1]
	var faces := {"back": T._face(Vector3(0, 0, zb), Vector3.LEFT, Vector3.FORWARD), "right": T._face(Vector3(x1, 0, 0), Vector3.FORWARD, Vector3.RIGHT),
			"left": T._face(Vector3(x0, 0, 0), Vector3.BACK, Vector3.LEFT)}
	if o.has("inner"):
		faces["inner"] = T._face(Vector3(blocks[0][1], 0, 0), Vector3.FORWARD, Vector3.RIGHT)
	for name: String in faces:
		var hs := town_holes(L, name)
		for i in hs.size():
			var w: Array = o[name][i]
			_town_window(T, k, faces[name], hs[i], w[0], o, walls.call(name, w[1], w[2]))
	# a course of bricks on edge at every floor, 3 cm proud (the front's stone band carried on, plain)
	var Bk: Dictionary = faces["back"]
	for bi in blocks.size():
		var b: Array = blocks[bi]
		for st in range(1, int(b[3])):
			var y: float = 3.38 + 3.15 * (st - 1)
			_course(T, k, Bk, -float(b[1]) - (0.032 if bi == blocks.size() - 1 else 0.0), -float(b[0]) + (0.032 if bi == 0 else 0.0), y, town_holes(L, "back"), walls.call("back", -float(b[0]) - 0.1, st))
			if bi == blocks.size() - 1:
				_course(T, k, faces["right"], -float(b[2]), -zb, y, town_holes(L, "right"), walls.call("right", 0.0, st))
			if bi == 0:
				_course(T, k, faces["left"], zb, float(b[2]), y, town_holes(L, "left"), walls.call("left", 0.0, st))
	# the soil pipe, its collars and brackets, a branch in from each bathroom
	var iron: Color = T._c(Color(0.2, 0.2, 0.2), T.METAL)
	var su: float = o["stack"]
	var top := 0.0
	for b: Array in blocks:
		if su > -float(b[1]) and su < -float(b[0]):
			top = 0.675 + 3.15 * int(b[3]) - 0.445
	var lean: bool = o.get("lean", false)
	T._pipe(k, "fine", T._p(Bk, su, 0.0, 0.085), T._p(Bk, su, top + 0.02, 0.085), 0.05, iron, 6 if lean else 9, 2)
	for st in int((top - 0.4) / 3.15) + 1:
		var y := 3.15 * st + 0.5
		if lean:
			T._fbox(k, "fine", Bk, su - 0.066, su + 0.066, y, y + 0.09, 0.0, 0.143, iron, ["back"])
		else:
			T._pipe(k, "fine", T._p(Bk, su, y, 0.085), T._p(Bk, su, y + 0.1, 0.085), 0.064, iron, 9, 3)
			T._fbox(k, "fine", Bk, su - 0.085, su + 0.085, y + 0.02, y + 0.07, 0.0, 0.035, iron, ["back"])
	for w: Array in o["back"]:
		if w[0] == "bath":
			var y := 3.15 * int(w[2]) + 0.98
			T._pipe(k, "fine", T._p(Bk, w[1], y + 0.16, 0.0), T._p(Bk, w[1] + signf(su - float(w[1])) * 0.05, y + 0.13, 0.085), 0.034, iron, 4 if lean else 7, 2)
			T._pipe(k, "fine", T._p(Bk, w[1] + signf(su - float(w[1])) * 0.03, y + 0.14, 0.085), T._p(Bk, su, y - 0.12, 0.085), 0.034, iron, 4 if lean else 7, 1)
	_town_meters(T, k, Bk, o["meters"], lean)
	for g: Array in o["grilles"]:
		_town_grille(T, k, Bk, g[0], g[1], 4 if lean else 7)
	if not lean:
		# plates of iron where the floors' tie rods come through the side walls, airbricks at the foot
		for name: String in ["right", "left"]:
			var b: Array = blocks[blocks.size() - 1] if name == "right" else blocks[0]
			var ua := -float(b[2]) if name == "right" else zb
			var ub := -zb if name == "right" else float(b[2])
			for st in range(1, int(b[3])):
				for t: float in [0.24, 0.76]:
					var at: Vector3 = T._p(faces[name], lerpf(ua, ub, t), 3.38 + 3.15 * (st - 1) + 0.06, 0.03)
					var n: Vector3 = faces[name]["n"]
					T._pipe(k, "fine", at, at + n * 0.022, 0.15, iron, 10, 2)
					T._pipe(k, "fine", at + n * 0.02, at + n * 0.05, 0.032, iron, 6, 2)
			for t: float in [0.2, 0.55]:
				_town_airbrick(T, k, faces[name], lerpf(ua, ub, t), 0.34)
	for u: float in [-float(blocks[blocks.size() - 1][1]) + 2.35, -float(blocks[0][0]) - 0.75]:
		_town_airbrick(T, k, Bk, u, 0.3)


static func _course(T, k: Dictionary, f: Dictionary, u0: float, u1: float, y: float, holes: Array, col: Color) -> void:
	var at := u0
	var cuts := []
	for h: Array in holes:
		if h[1] < y + 0.16 and h[3] > y - 0.02 and h[0] > u0 and h[2] < u1:
			cuts.append(h)
	cuts.sort_custom(func(p, q): return p[0] < q[0])
	for h: Array in cuts:
		T._fbox(k, "fine", f, at, h[0], y - 0.02, y + 0.14, -0.01, 0.032, Color(col.darkened(0.14), col.a), ["back"])
		at = h[2]
	T._fbox(k, "fine", f, at, u1, y - 0.02, y + 0.14, -0.01, 0.032, Color(col.darkened(0.14), col.a), ["back"])


# One opening at the back: reveals, a stone sill, what spans it, a painted frame round glass that draws its own sashes
# (town_buildings.gd's glass, COLOR.a 0.4 two sashes, 0.5 a small frosted light); "bar": iron bars; "blind": bricked up long ago.
static func _town_window(T, k: Dictionary, f: Dictionary, h: Array, kind: String, o: Dictionary, col: Color) -> void:
	var u0: float = h[0]
	var y0: float = h[1]
	var u1: float = h[2]
	var y1: float = h[3]
	var um := (u0 + u1) * 0.5
	var lean: bool = o.get("lean", false)
	var rv := 0.045 if kind == "blind" else 0.11
	T._fquad_side(k, f, u0, y0, y1, 0.0, -rv, true, col, "fine")
	T._fquad_side(k, f, u1, y0, y1, 0.0, -rv, false, col, "fine")
	var sf := -0.01 if str(o["head"]) == "stone" else 0.0      # (from the stone head's back on: its own underside is in this plane, and the two flickered)
	T._quad(k, "fine", T._p(f, u0, y1, sf), T._p(f, u1, y1, sf), T._p(f, u1, y1, -rv), T._p(f, u0, y1, -rv), col, Vector3.DOWN)
	var stone: Color = T._c(T.STONE, T.DRESSED)
	T._sweep(k, "fine", f, [Vector2(y0 - 0.1, -0.01), Vector2(y0 - 0.1, 0.06), Vector2(y0 - 0.028, 0.06), Vector2(y0, -rv)], u0 - 0.07, u1 + 0.07, stone)
	match str(o["head"]):
		"stone":
			T._fbox(k, "fine", f, u0 - 0.12, u1 + 0.12, y1, y1 + 0.19, -0.01, 0.012, stone, ["back"])
		"arch":   # (rubbed bricks on end, fanned, a little rise; the mortar is the wall behind them)
			var w := u1 - u0 + 0.16
			var n := int(round(w / 0.078)) | 1
			for i in n:
				var a := (float(i) / n - 0.5) * 2.0 + 0.011
				var c := (float(i + 1) / n - 0.5) * 2.0 - 0.011
				var hs := fposmod(sin(i * 12.9898 + u0 * 78.2 + y0 * 3.1) * 437.5, 1.0)
				var brick := col.darkened(0.06 + 0.3 * hs).lerp(Color(0.42, 0.24, 0.17, col.a), 0.12 + 0.2 * fposmod(hs * 7.3, 1.0))
				T._quad(k, "fine", T._p(f, um + a * w * 0.5, y1 - 0.002, 0.007), T._p(f, um + c * w * 0.5, y1 - 0.002, 0.007), T._p(f, um + c * w * 0.56, y1 + 0.17 + 0.07 * (1.0 - c * c), 0.007),
						T._p(f, um + a * w * 0.56, y1 + 0.17 + 0.07 * (1.0 - a * a), 0.007), Color(brick, T.PBRICK if col.a < 0.95 else T.RENDER), f["n"])
		_:
			T._fquad(k, "fine", f, u0 - 0.1, y1, u1 + 0.1, y1 + 0.2, 0.004, Color(col.darkened(0.2), col.a))
	if kind == "blind":
		var pale := col.lerp(Color(0.62, 0.45, 0.36, col.a), 0.45) if col.a > 0.95 else col.darkened(0.07)
		T._fquad(k, "fine", f, u0, y0 - 0.02, u1, y1, -rv, Color(pale, col.a))
		return
	var paint: Color = o["sash"]
	var pc: Color = T._c(paint, T.PAINT)
	if not lean:
		var fw := 0.045
		var za := -rv + 0.028
		for m: Array in [[u0, u0 + fw, y0, y1, u0 + fw, 1.0], [u1 - fw, u1, y0, y1, u1 - fw, -1.0]]:
			T._fquad(k, "fine", f, m[0], m[2], m[1], m[3], za, pc)
			T._fquad_side(k, f, m[4], y0, y1, za, -rv, float(m[5]) > 0.0, pc, "fine")
		T._fquad(k, "fine", f, u0 + fw, y1 - fw, u1 - fw, y1, za, pc, Vector2(1, 0))
		T._quad(k, "fine", T._p(f, u0 + fw, y1 - fw, za), T._p(f, u1 - fw, y1 - fw, za), T._p(f, u1 - fw, y1 - fw, -rv), T._p(f, u0 + fw, y1 - fw, -rv), pc, Vector3.DOWN)
	_town_pane(T, k, f, u0, y0, u1, y1, -rv + 0.004, Color(paint, 0.5 if kind == "bath" or kind == "stair" else 0.4))
	if kind == "bar":
		var iron: Color = T._c(Color(0.2, 0.2, 0.2), T.METAL)
		var bars := 4 if lean else 5
		for i in bars:
			var u := lerpf(u0, u1, (i + 0.5) / bars)
			T._fbox(k, "fine", f, u - 0.009, u + 0.009, y0 - 0.01, y1, -0.05, -0.032, iron, ["back", "top", "bottom"])
		for y: float in ([(y0 + y1) * 0.5] if lean else [y0 + 0.12, y1 - 0.12]):
			T._fbox(k, "fine", f, u0, u1, y - 0.014, y + 0.014, -0.034, -0.026, iron, ["back", "left", "right"])


# (as town_buildings.gd _glass, with a colour of its own)
static func _town_pane(T, k: Dictionary, f: Dictionary, u0: float, y0: float, u1: float, y1: float, d: float, col: Color) -> void:
	var a: Vector3 = T._p(f, u0, y0, d)
	var b: Vector3 = T._p(f, u1, y0, d)
	var c: Vector3 = T._p(f, u1, y1, d)
	var e: Vector3 = T._p(f, u0, y1, d)
	var m := (a + b) * 0.5
	var bag: Array = T._bag(k, "glass")
	for t: Array in [[a, Vector2(0, 0), e, Vector2(0, 1), m, Vector2(0.5, 0)], [m, Vector2(0.5, 0), e, Vector2(0, 1), c, Vector2(1, 1)], [m, Vector2(0.5, 0), c, Vector2(1, 1), b, Vector2(1, 0)]]:
		for i in 3:
			(bag[0] as Array).append(t[i * 2])
			(bag[1] as Array).append(f["n"])
			(bag[2] as Array).append(col)
			(bag[3] as Array).append(t[i * 2 + 1])
			(bag[4] as Array).append(Vector2(u1 - u0, y1 - y0))


# The gas meter's cupboard, the electric meter over it with its round glass, a conduit up the wall from it.
static func _town_meters(T, k: Dictionary, f: Dictionary, u: float, lean: bool) -> void:
	var grey: Color = T._c(Color(0.55, 0.57, 0.56), T.PAINT)
	var dark: Color = T._c(Color(0.12, 0.12, 0.12), T.PLAIN)
	T._fbox(k, "fine", f, u - 0.2, u + 0.2, 0.42, 0.98, 0.0, 0.1, grey, ["back"])
	T._fquad(k, "fine", f, u - 0.175, 0.445, u + 0.175, 0.955, 0.1015, dark)
	T._fquad(k, "fine", f, u - 0.169, 0.451, u + 0.169, 0.949, 0.1025, Color(grey.lightened(0.06), grey.a))
	T._fbox(k, "fine", f, u + 0.11, u + 0.135, 0.66, 0.74, 0.1, 0.115, dark, ["back"])
	if not lean:
		for i in 4:
			T._fquad(k, "fine", f, u - 0.11, 0.86 - i * 0.026, u + 0.05, 0.872 - i * 0.026, 0.1035, dark)
	T._fbox(k, "fine", f, u - 0.13, u + 0.13, 1.16, 1.52, 0.0, 0.075, T._c(Color(0.42, 0.44, 0.45), T.METAL), ["back"])
	var at: Vector3 = T._p(f, u, 1.39, 0.07)
	var n: Vector3 = f["n"]
	T._pipe(k, "fine", at, at + n * 0.045, 0.082, T._c(Color(0.62, 0.64, 0.65), T.METAL), 8 if lean else 12, 2, T._c(Color(0.86, 0.87, 0.84), T.PLAIN))
	if not lean:
		T._fquad(k, "fine", f, u - 0.045, 1.38, u + 0.045, 1.415, 0.1165, dark)
	T._pipe(k, "fine", T._p(f, u, 0.97, 0.03), T._p(f, u, 1.17, 0.03), 0.014, dark, 4 if lean else 6)
	T._pipe(k, "fine", T._p(f, u, 1.5, 0.03), T._p(f, u, 3.37, 0.03), 0.014, T._c(Color(0.42, 0.44, 0.45), T.METAL), 4 if lean else 6)


# A louvred grille over a kitchen's or a store's fan.
static func _town_grille(T, k: Dictionary, f: Dictionary, u: float, y: float, n: int) -> void:
	var zinc: Color = T._c(Color(0.5, 0.52, 0.53), T.ZINC)
	var w := 0.19
	T._fquad(k, "fine", f, u - w, y - w, u + w, y + w, 0.006, T._c(Color(0.05, 0.05, 0.05), T.PLAIN))
	T._fbox(k, "fine", f, u - w - 0.03, u + w + 0.03, y + w, y + w + 0.03, 0.0, 0.05, zinc, ["back"])
	T._fbox(k, "fine", f, u - w - 0.03, u + w + 0.03, y - w - 0.03, y - w, 0.0, 0.05, zinc, ["back"])
	T._fbox(k, "fine", f, u - w - 0.03, u - w, y - w, y + w, 0.0, 0.05, zinc, ["back", "top", "bottom"])
	T._fbox(k, "fine", f, u + w, u + w + 0.03, y - w, y + w, 0.0, 0.05, zinc, ["back", "top", "bottom"])
	for i in n:   # (each blade slopes down and out, its underside dark, a dark gap over it)
		var a := lerpf(y - w, y + w, float(i) / n) + 0.004
		var e := a + 2.0 * w / n * 0.6
		var q := [T._p(f, u - w, a, 0.046), T._p(f, u + w, a, 0.046), T._p(f, u + w, e, 0.014), T._p(f, u - w, e, 0.014)]
		T._quad(k, "fine", q[0], q[1], q[2], q[3], zinc, (f["n"] as Vector3) + Vector3.UP * 0.6)
		T._quad(k, "fine", q[0], q[1], q[2], q[3], T._c(Color(0.09, 0.09, 0.09), T.PLAIN), -(f["n"] as Vector3) - Vector3.UP * 0.6)


static func _town_airbrick(T, k: Dictionary, f: Dictionary, u: float, y: float) -> void:
	T._fquad(k, "fine", f, u - 0.107, y - 0.07, u + 0.107, y + 0.07, 0.004, T._c(Color(0.5, 0.29, 0.22), T.RENDER))
	for i in 3:
		T._fquad(k, "fine", f, u - 0.085, y - 0.047 + i * 0.037, u + 0.085, y - 0.027 + i * 0.037, 0.005, T._c(Color(0.05, 0.05, 0.05), T.PLAIN))


# The back door in its opening u0..u1 (2.2 m high): "glazed" two panels under four frosted lights, "steel" a flush fire door
# with a slot of wired glass and a kicking plate, "ledged" boards; each in a frame, on hinges, with a lever, a step, a lamp beside it.
static func town_door(T, k: Dictionary, f: Dictionary, u0: float, u1: float, L: String) -> void:
	var o: Dictionary = BACKS_OF[L]
	var h := 2.2
	var rv := 0.12
	var make: String = o["door"][0]
	var paint: Color = o["door"][1]
	var pc: Color = T._c(paint, T.METAL if make == "steel" else T.PAINT)
	var trim: Color = T._c(paint.darkened(0.12), T.PAINT)
	var side: Color = T._c(T.STONE_D, T.PBRICK)
	var iron: Color = T._c(Color(0.2, 0.2, 0.2), T.METAL)
	T._fquad_side(k, f, u0, 0.0, h, 0.0, -rv, true, side)
	T._fquad_side(k, f, u1, 0.0, h, 0.0, -rv, false, side)
	T._quad(k, "body", T._p(f, u0, h, -0.02), T._p(f, u1, h, -0.02), T._p(f, u1, h, -rv), T._p(f, u0, h, -rv), side, Vector3.DOWN)      # (as the windows' above)
	T._fbox(k, "body", f, u0 - 0.06, u1 + 0.06, h, h + 0.17, -0.02, 0.015, T._c(T.STONE, T.DRESSED), ["back"])
	T._fbox(k, "body", f, u0 - 0.04, u1 + 0.04, 0.0, 0.14, -rv, 0.2, T._c(T.STONE_D, T.DRESSED), ["back", "bottom"])
	T._fbox(k, "body", f, u0, u1, 0.14, h, -0.13, -0.11, pc.darkened(0.3), [])
	# frame, threshold
	var a := u0 + 0.055
	var b := u1 - 0.055
	var t := h - 0.055
	T._fbox(k, "fine", f, u0, a, 0.14, h, -0.11, -0.05, trim, ["back", "left", "top", "bottom"])
	T._fbox(k, "fine", f, b, u1, 0.14, h, -0.11, -0.05, trim, ["back", "right", "top", "bottom"])
	T._fbox(k, "fine", f, a, b, t, h, -0.11, -0.05, trim, ["back", "top", "left", "right"], Vector2(1, 0))
	T._fbox(k, "fine", f, a, b, 0.14, 0.158, -0.11, -0.045, T._c(Color(0.6, 0.62, 0.63), T.ZINC), ["back", "bottom", "left", "right"])
	a += 0.004
	b -= 0.004
	t -= 0.004
	var y0 := 0.166
	match make:
		"glazed":
			var st := 0.11
			var mid := (a + b) * 0.5
			for m: Array in [[a, a + st, y0, t], [b - st, b, y0, t]]:
				T._fbox(k, "fine", f, m[0], m[1], m[2], m[3], -0.11, -0.068, pc, ["back", "top", "bottom"])
			for m: Array in [[y0, y0 + 0.2], [0.98, 1.12], [t - 0.1, t]]:
				T._fbox(k, "fine", f, a + st, b - st, m[0], m[1], -0.11, -0.068, pc, ["back", "left", "right"], Vector2(1, 0))
			T._fbox(k, "fine", f, mid - 0.05, mid + 0.05, y0 + 0.2, 0.98, -0.11, -0.068, pc, ["back", "top", "bottom"])
			for m: Array in [[a + st, mid - 0.05], [mid + 0.05, b - st]]:   # (raised and fielded)
				T._fquad(k, "fine", f, m[0], y0 + 0.2, m[1], 0.98, -0.098, Color(pc.darkened(0.08), pc.a))
				T._fbox(k, "fine", f, m[0] + 0.035, m[1] - 0.035, y0 + 0.235, 0.945, -0.098, -0.084, pc, ["back"])
			_town_pane(T, k, f, a + st, 1.12, b - st, t - 0.1, -0.1, Color(paint, 0.4))
		"steel":
			T._fbox(k, "fine", f, a, b, y0, t, -0.11, -0.072, pc, ["back", "bottom"])
			T._fquad(k, "fine", f, a + 0.03, y0 + 0.02, b - 0.03, y0 + 0.27, -0.0705, T._c(Color(0.6, 0.62, 0.63), T.ZINC))
			_town_pane(T, k, f, b - 0.32, 1.2, b - 0.14, 1.86, -0.0695, Color(paint.darkened(0.2), 0.5))
			for y: float in [y0 + 0.05, y0 + 0.24]:
				for u: float in [a + 0.06, (a + b) * 0.5, b - 0.06]:
					T._fquad(k, "fine", f, u - 0.008, y - 0.008, u + 0.008, y + 0.008, -0.0695, iron)
			T._fbox(k, "fine", f, a + 0.1, b - 0.36, t - 0.09, t - 0.03, -0.072, -0.02, iron, ["back"])   # (the closer)
		_:
			var n := 5
			T._fquad(k, "fine", f, a, y0, b, t, -0.1, Color(pc.darkened(0.55), pc.a))
			for i in n:
				var p := lerpf(a, b, float(i) / n)
				var q := lerpf(a, b, float(i + 1) / n)
				T._fbox(k, "fine", f, p + 0.005, q - 0.005, y0, t, -0.1, -0.082, Color(pc.lightened(0.018 * ((i * 5) % 3)), pc.a), ["back", "top", "bottom"])
			for y: float in [0.4, 1.15, 1.85]:
				T._fbox(k, "fine", f, a + 0.03, b - 0.03, y, y + 0.13, -0.082, -0.062, Color(pc.lightened(0.09), pc.a), ["back"], Vector2(1, 0))
	# hinges (straps on the boards), the lock's plate, its lever
	var hd := -0.06 if make == "ledged" else -0.066
	for y: float in ([0.465, 1.915] if make == "ledged" else [0.42, 1.15, 1.9]):
		if make == "ledged":
			T._fbox(k, "fine", f, a - 0.01, a + 0.46, y - 0.022, y + 0.022, hd - 0.004, hd + 0.006, iron, ["back"])
		else:
			T._fbox(k, "fine", f, a - 0.014, a + 0.014, y - 0.05, y + 0.05, hd - 0.008, hd + 0.014, iron, ["back"])
	var hu := b - 0.055
	T._fbox(k, "fine", f, hu - 0.022, hu + 0.022, 0.99, 1.19, -0.082, -0.058, iron, ["back"])
	T._fbox(k, "fine", f, hu - 0.115, hu + 0.01, 1.115, 1.137, -0.05, -0.022, iron)
	T._fbox(k, "fine", f, hu - 0.012, hu + 0.012, 1.114, 1.138, -0.06, -0.03, iron, ["back"])
	# the lamp: a glass bowl in a cast ring, on the wall beside the head
	var at: Vector3 = T._p(f, u1 + 0.24, 1.98, 0.0)
	var n2: Vector3 = f["n"]
	var ln := 7 if o.get("lean", false) else 12
	T._pipe(k, "fine", at, at + n2 * 0.035, 0.105, iron, ln, 2)
	T._pipe(k, "fine", at + n2 * 0.03, at + n2 * 0.085, 0.078, T._c(Color(0.9, 0.88, 0.8), T.PLAIN), ln, 2)
	T._fbox(k, "fine", f, u1 + 0.232, u1 + 0.248, 1.88, 2.08, 0.034, 0.095, iron, ["back"])


# ---------------------------------------------------------------- 131: the open dumpster
# (hollow_buildings.gd _dumpster keeps what is solid; this is what one sees. One mesh, one material: DUMP_SHADER, where
# UV2.y says what a part is made of: STEEL, POLY, BAG, CARD, INK = tens, the rest a seed; COLOR.a how worn it is, 0..1.)

const STEEL := 0.0    # welded plate under old paint
const POLY := 10.0    # black plastic, moulded (lids, wheels)
const BAG := 20.0     # plastic film
const CARD := 30.0
const INK := 40.0     # stickers and stencils

const DUMP_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
varying vec3 ln;
varying flat vec2 what;
uniform float cond = 0.0;   // (Creative's Clean look for the shut one, look_layer.gd CLEAN_COND: under -0.3 it is fresh paint)
float h31(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fb(vec3 p) { return n3(p) * 0.52 + n3(p * 2.1 + 3.7) * 0.3 + n3(p * 4.3 + 9.1) * 0.18; }
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	what = UV2;
}
void fragment() {
	vec3 col = COLOR.rgb;
	float worn = COLOR.a;
	float kind = floor(what.y / 10.0 + 0.001);
	float sd = what.y - kind * 10.0;
	vec3 n = normalize(ln);
	vec3 an = abs(n);
	vec2 q = an.y > 0.75 ? lp.xz : (an.z * 1.07 + 0.01 > an.x ? lp.xy : lp.zy);
	float px = max(length(dFdx(lp)), length(dFdy(lp)));
	float fine = 1.0 - smoothstep(0.002, 0.009, px);
	float mid = 1.0 - smoothstep(0.01, 0.05, px);
	float height = 0.0;
	float rough = 0.6;
	float spec = 0.45;
	float metal = 0.0;
	float wear = cond < -0.3 ? 0.0 : 1.0;
	if (kind < 0.5) {
		float side = 1.0 - smoothstep(0.4, 0.7, an.y);
		bool plate = an.z > 0.93 && an.y < 0.3;                    // (the front and the back, inside and out)
		float big = fb(lp * 2.3 + sd);
		float mott = fb(lp * 17.0 + sd);
		// gloss gone chalky where sun and rain got at it
		float chalk = smoothstep(0.42, 0.7, fb(lp * vec3(2.6, 1.4, 2.6) + 4.0)) * smoothstep(0.3, 1.2, lp.y) * wear;
		col *= 0.88 + 0.2 * big + 0.08 * (mott - 0.5);
		col = mix(col, vec3(dot(col, vec3(0.35, 0.5, 0.15))) * 1.1 + col * 0.3, chalk * 0.34);
		// water marks down it, mud thrown up at its foot
		float run = smoothstep(0.5, 0.85, n3(vec3(q.x * 23.0, q.y * 1.1, sd))) * smoothstep(0.35, 0.7, n3(vec3(q.x * 5.0, q.y * 0.9, 3.0))) * wear;
		col *= 1.0 - 0.24 * run * side;
		float foot = (1.0 - smoothstep(0.18, 0.62, lp.y + 0.35 * (fb(lp * vec3(7.0, 3.0, 7.0)) - 0.5))) * wear;
		col = mix(col, vec3(0.25, 0.225, 0.19) * (0.7 + 0.6 * mott), foot * 0.5);
		// the weld along each rib, dirt in the corner beside it
		float weld = 0.0;
		if (plate) {
			float bx = abs(fract((lp.x + 1.2) / 0.4) - 0.5) * 0.4;
			weld = smoothstep(0.047, 0.051, bx) * (1.0 - smoothstep(0.057, 0.062, bx)) * step(0.246, lp.y);
			float bead = 0.5 + 0.5 * sin(lp.y * 420.0 + 2.0 * sin(lp.y * 37.0));
			height += weld * (0.0035 + 0.0012 * bead);
			col *= 1.0 - 0.3 * (1.0 - smoothstep(0.055, 0.1, bx)) * (0.5 + 0.8 * mott) * mid;
		}
		// where the paint is off: edges and corners first, then the foot, and here and there a knock
		float nk = fb(lp * 9.0 + sd) * 0.6 + n3(lp * 47.0 + sd) * 0.27 + n3(lp * 130.0) * 0.13;
		float low = 1.0 - smoothstep(0.17, 0.34, lp.y);
		float th = (0.315 + 0.25 * worn + 0.1 * low + weld * 0.06) * wear - (1.0 - wear);
		float bare = 1.0 - smoothstep(th - 0.012, th + 0.006, nk);
		float ring = (1.0 - smoothstep(th, th + 0.055, nk)) * (1.0 - bare);
		// rust running down from the rim, from under each knock's height a run of its own
		float rx = q.x * 17.0 + 0.6 * n3(vec3(q.x * 8.0, q.y * 5.0, 1.0));
		float start = smoothstep(0.6, 0.72, n3(vec3(rx, 2.0, sd + n.z * 3.0)));
		float len = 0.08 + 0.75 * pow(n3(vec3(rx, 9.0, sd)), 2.0);
		float d = 1.238 - lp.y;
		float drip = start * (1.0 - smoothstep(len * 0.25, len, d)) * smoothstep(-0.01, 0.015, d) * side * (0.55 + 0.45 * n3(vec3(q.x * 110.0, q.y * 3.0, sd))) * wear;
		vec3 rust = mix(vec3(0.42, 0.21, 0.1), vec3(0.24, 0.125, 0.08), smoothstep(0.3, 0.7, n3(lp * 70.0 + 5.0)));
		rust = mix(rust, vec3(0.62, 0.35, 0.16), smoothstep(0.62, 0.85, n3(lp * 33.0 + 2.0)) * 0.6);
		col = mix(col, vec3(0.5, 0.31, 0.18), drip * 0.72);
		col = mix(col, vec3(0.45, 0.29, 0.18), ring * 0.55);
		col = mix(col, rust, bare);
		// scratches: along it from the truck's arms and other people's bumpers
		for (int i = 0; i < 2; i++) {
			float a0 = 0.06 + 0.5 * float(i) + sd;
			vec2 sq = vec2(q.x * cos(a0) + q.y * sin(a0), q.y * cos(a0) - q.x * sin(a0));
			float scr = smoothstep(0.83, 0.87, n3(vec3(sq.x * 5.0, sq.y * 260.0, sd + 7.0))) * smoothstep(0.52, 0.68, n3(vec3(sq * 4.0, sd + 3.0))) * wear;
			col = mix(col, vec3(0.62, 0.61, 0.58), scr * 0.55 * fine * (1.0 - bare));
			height -= scr * 0.0004 * fine;
		}
		height += (1.0 - bare) * 0.0011 + bare * 0.0009 * n3(lp * 160.0) * fine;
		rough = mix(0.44 + 0.3 * chalk + 0.12 * mott + 0.2 * foot, 0.93, max(bare, drip * 0.8));
		spec = mix(0.5, 0.25, bare);
	} else if (kind < 1.5) {
		// moulded polyethylene: a pebbled skin, faded gray on top, white where it was bent or scraped
		float dust = fb(lp * vec3(5.0, 5.0, 5.0) + sd);
		float up = smoothstep(0.35, 0.9, an.y);
		float grain = n3(lp * 420.0);
		col *= 0.85 + 0.3 * dust;
		col = mix(col, vec3(0.34, 0.335, 0.32), up * smoothstep(0.35, 0.75, dust) * 0.34 * wear);
		col = mix(col, vec3(0.42, 0.42, 0.41), smoothstep(0.62, 0.72, fb(lp * 31.0 + sd)) * worn * 0.6 * wear);
		float a0 = 0.7 + sd;
		vec2 sq = vec2(q.x * cos(a0) + q.y * sin(a0), q.y * cos(a0) - q.x * sin(a0));
		float scr = smoothstep(0.8, 0.86, n3(vec3(sq.x * 6.0, sq.y * 240.0, sd))) * smoothstep(0.5, 0.65, n3(vec3(sq * 5.0, sd + 3.0))) * wear;
		col = mix(col, vec3(0.4), scr * 0.5 * fine);
		// a puddle that dried, more than once
		float pud = fb(vec3(lp.xz * 3.1, sd + 6.0));
		float tide = (1.0 - smoothstep(0.0, 0.011, abs(pud - 0.56))) + 0.6 * (1.0 - smoothstep(0.0, 0.008, abs(pud - 0.6)));
		col = mix(col, vec3(0.44, 0.42, 0.38), tide * up * 0.4 * mid * wear);
		height = grain * 0.0003 * fine;
		rough = 0.58 + 0.2 * dust;
		spec = 0.4;
	} else if (kind < 2.5) {
		// film: creases that gather, soft bulges between them
		vec3 p = lp * vec3(9.0, 6.0, 9.0) + sd * 7.0;
		p += 1.3 * vec3(n3(p * 0.7), n3(p * 0.7 + 5.0), n3(p * 0.7 + 9.0));
		float r1 = 1.0 - abs(2.0 * n3(p) - 1.0);
		float r2 = 1.0 - abs(2.0 * n3(p * 2.3 + 3.0) - 1.0);
		float r3 = 1.0 - abs(2.0 * n3(p * 5.1 + 8.0) - 1.0);
		float cr = pow(r1, 5.0) * 0.6 + pow(r2, 5.0) * 0.3 + pow(r3, 4.0) * 0.14 * fine;
		height = cr * 0.012;
		col *= 0.88 + 0.35 * cr;
		col = mix(col, vec3(0.3, 0.27, 0.22), smoothstep(0.5, 0.85, fb(lp * 8.0 + sd)) * 0.18);
		rough = 0.27 + 0.18 * n3(lp * 14.0);
		spec = 0.55;
	} else if (kind < 3.5) {
		float damp = smoothstep(0.5, 0.62, fb(lp * 5.0 + sd) + 0.35 * (0.42 - lp.y));
		float fib = n3(vec3(q.x * 260.0, q.y * 40.0, sd)) * fine;
		col *= 0.92 + 0.1 * n3(lp * 11.0) + 0.06 * fib;
		col *= mix(vec3(1.0), vec3(0.66, 0.6, 0.54), damp * 0.8);
		col = mix(col, vec3(0.62, 0.47, 0.32), worn * 0.4);
		float fl = sin(q.x * 900.0) * (1.0 - smoothstep(0.0008, 0.002, px));
		height = fl * 0.0002;
		rough = 0.9;
		spec = 0.2;
	} else {
		float d1 = fb(lp * 12.0 + sd);
		float run = smoothstep(0.5, 0.85, n3(vec3(q.x * 23.0, q.y * 1.1, 0.0)));
		col = mix(col, vec3(dot(col, vec3(0.4, 0.45, 0.15))), 0.16);
		col *= 0.84 + 0.22 * d1 - 0.12 * run;
		vec3 under = vec3(floor(UV.x) / 100.0, UV.y, fract(UV.x));
		float wn = fb(lp * vec3(21.0, 34.0, 21.0) + sd) * 0.6 + n3(lp * 120.0 + sd) * 0.4;
		float gone = 1.0 - smoothstep(0.29 + worn * 0.14, 0.32 + worn * 0.14, wn);
		col = mix(col, under * (0.8 + 0.3 * d1), gone * (0.6 + 0.4 * worn) * wear);
		rough = 0.5 + 0.2 * d1;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1v = cross(dpy, NORMAL);
	vec3 r2v = cross(NORMAL, dpx);
	float det = dot(dpx, r1v);
	vec3 grad = sign(det) * (dFdx(height) * r1v + dFdy(height) * r2v);
	grad *= min(1.0, abs(det) * 0.9 / max(length(grad), 1e-12));
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.006, 0.025, px)));
}
"""


static func dump_material() -> ShaderMaterial:
	if not _mats.has("dumpster"):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of(DUMP_SHADER)
		_mats["dumpster"] = m
	return _mats["dumpster"]


# What one sees of the open dumpster, under root. paint: its colour.
static func dumpster(root: Node3D, look: int, paint: Color) -> void:
	var key := "dumpster%d" % look
	if not _made.has(key):
		var st := FK.begin()
		_dump_bin(st, paint)
		_dump_lids(st)
		_dump_trash(st)
		_made[key] = CP._end(st, true)
	var mi := MeshInstance3D.new()
	mi.name = "Bin"
	mi.mesh = _made[key]
	mi.material_override = dump_material()
	mi.set_meta("clean", true)
	mi.set_meta("no_collide", true)
	root.add_child(mi)


# Its twin with both lids down (Dec 27: the town's dumpster, refined_models.gd _dumpster): the same bin, dents, paints and stickers. Nobody sees
# into it, so it has no inside and no bags.
static func shut_dumpster(look: int, paint: Color) -> ArrayMesh:
	var key := "dumpster_shut%d" % look
	if not _made.has(key):
		var st := FK.begin()
		_dump_bin(st, paint, true)
		var dark := Color(paint.darkened(0.88), 0.0)   # (dark is what one sees between the lids, not the ground)
		FK.grp(st, 9.1)
		FK.quad(st, [Vector3(-1.165, 1.205, -0.69), dark, Vector2.ZERO], [Vector3(1.165, 1.205, -0.69), dark, Vector2.ZERO], [Vector3(1.165, 1.205, 0.69), dark, Vector2.ZERO], [Vector3(-1.165, 1.205, 0.69), dark, Vector2.ZERO], Vector3.UP)
		_dump_lids(st, true)
		_made[key] = CP._end(st, true)
	return _made[key]


# A box with its edges taken off by r: faces worn col.a, edges `edge`. 44 triangles (skip: faces nobody sees, "+x" "-y" ...).
static func _block(st: SurfaceTool, c: Vector3, s: Vector3, r: float, col: Color, seed := 0.0, edge := 1.0, bas := Basis(), skip := []) -> void:
	var h := s * 0.5
	var ec := Color(col, edge)
	var pt := func(ax: int, sg: Vector3, k: Color) -> Array:
		var p := h - Vector3.ONE * r
		p[ax] = h[ax]
		return [c + bas * (p * sg), k, Vector2.ZERO]
	for ax in 3:
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		for a: float in [-1.0, 1.0]:
			if ("+" if a > 0.0 else "-") + "xyz"[ax] in skip:
				continue
			var out := Vector3.ZERO
			out[ax] = a
			var q := []
			for e: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var sg := Vector3.ZERO
				sg[ax] = a
				sg[u] = e[0]
				sg[w] = e[1]
				q.append(pt.call(ax, sg, col))
			FK.grp(st, seed)
			FK.quad(st, q[0], q[1], q[2], q[3], bas * out)
		# (the four edges that run along this axis)
		for a: float in [-1.0, 1.0]:
			for b: float in [-1.0, 1.0]:
				var s0 := Vector3.ZERO
				s0[u] = a
				s0[w] = b
				s0[ax] = -1.0
				var s1 := s0
				s1[ax] = 1.0
				var out := s0
				out[ax] = 0.0
				FK.grp(st, seed)
				FK.quad(st, pt.call(u, s0, ec), pt.call(u, s1, ec), pt.call(w, s1, ec), pt.call(w, s0, ec), bas * out)
	FK.grp(st, seed)
	for i in 8:
		var sg := Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0)
		FK.tri(st, pt.call(0, sg, ec), pt.call(1, sg, ec), pt.call(2, sg, ec), bas * sg)


const DUMP_W := 2.4
const DUMP_Y0 := 0.2
const DUMP_Y1 := 1.25
# (where it was hit: [across, up, half width, half height, how deep], front and back)
const DENTS := [[[-0.42, 0.72, 0.17, 0.24, 0.034], [0.8, 0.52, 0.2, 0.2, 0.042], [-0.8, 0.42, 0.16, 0.12, 0.024], [0.38, 0.4, 0.12, 0.1, 0.02], [-0.02, 0.44, 0.13, 0.17, 0.03], [1.1, 0.98, 0.08, 0.14, 0.018]],
		[[0.42, 0.62, 0.18, 0.3, 0.04], [-0.8, 0.8, 0.17, 0.16, 0.026], [0.82, 0.4, 0.15, 0.13, 0.022], [0.0, 0.98, 0.15, 0.14, 0.024]]]


# The plate's outer face at (x, y), front (0) or back (1): leaning, pushed in where it was hit, held by its ribs.
static func _dump_face(e: int, x: float, y: float) -> Vector3:
	var z := lerpf(0.625, 0.725, (y - DUMP_Y0) / (DUMP_Y1 - DUMP_Y0))
	var rib := absf(fposmod((x + 1.2) / 0.4, 1.0) - 0.5) * 0.4
	var free := smoothstep(0.045, 0.12, rib) * smoothstep(0.0, 0.08, 1.2 - absf(x)) * smoothstep(0.0, 0.12, DUMP_Y1 - y) * smoothstep(0.0, 0.08, y - DUMP_Y0)
	if e == 0:   # (and flat where the notice sticks)
		free *= smoothstep(0.0, 0.07, maxf(absf(x) - 0.14, absf(y - 0.9) - 0.12))
	for d: Array in DENTS[e]:
		var r := Vector2((x - float(d[0])) / float(d[2]), (y - float(d[1])) / float(d[3])).length_squared()
		if r < 1.0:
			z -= float(d[4]) * (1.0 - r) * (1.0 - r) * free
	z -= 0.004 * free * (0.5 + 0.5 * sin(x * 5.1 + y * 3.0 + e * 2.0))   # (no plate stays flat between its welds)
	return Vector3(x, y, z if e == 0 else -z)


# ... and an end's.
static func _dump_end(sx: float, y: float, z: float) -> Vector3:
	var d := 0.0
	for h: Array in ([[0.0, 0.36, 0.3, 0.13, 0.024], [0.52, 0.95, 0.14, 0.2, 0.018]] if sx > 0.0 else [[-0.12, 0.4, 0.3, 0.17, 0.026], [-0.5, 1.0, 0.16, 0.14, 0.018]]):
		var r := Vector2((z - float(h[0])) / float(h[2]), (y - float(h[1])) / float(h[3])).length_squared()
		if r < 1.0:
			d += float(h[4]) * (1.0 - r) * (1.0 - r)
	return Vector3(sx * (1.2 - d), y, z)


static func _dump_bin(st: SurfaceTool, paint: Color, shut := false) -> void:
	var skin := Color(paint, 0.0)
	var inner := Color(paint.darkened(0.22), 0.3)
	var lip := Color(paint.darkened(0.12), 0.16)
	var rib := Color(paint.darkened(0.05), 0.08)
	var iron := Color(0.2, 0.2, 0.21, 0.25)
	var tilt := atan(0.1 / (DUMP_Y1 - DUMP_Y0))
	for e in 2:
		var s := 1.0 if e == 0 else -1.0
		var seed := 1.3 + e * 2.1
		FK.sheet(st, 13, 36, func(i: int, j: int) -> Array:
			return [_dump_face(e, -1.19 + 2.38 * j / 36.0, DUMP_Y0 - 0.02 + 1.07 * i / 13.0), skin, Vector2.ZERO], e == 1, seed)
		if not shut: FK.sheet(st, 10, 24, func(i: int, j: int) -> Array:
			return [_dump_face(e, -1.19 + 2.38 * j / 24.0, DUMP_Y0 - 0.02 + 1.07 * i / 10.0) - Vector3(0, 0, s * 0.045), inner, Vector2.ZERO], e == 0, seed + 4.0)
		# the ribs: pressed channels, welded on, cut off slanting at the foot
		for i in 6:
			var x := -1.0 + 0.4 * i
			var up := Vector3(0, cos(tilt), s * sin(tilt))
			var bas := Basis(Vector3.RIGHT * s, Vector3(0, -sin(tilt), s * cos(tilt)), up)   # (outline x across, y out of the plate, z up)
			var foot := Vector3(x, 0.25, s * (0.625 + 0.05 / 1.05 * 0.1))
			extrude(st, [Vector2(-0.05, -0.012), Vector2(0.05, -0.012), Vector2(0.046, 0.006), Vector2(0.036, 0.042), Vector2(0.029, 0.049), Vector2(-0.029, 0.049), Vector2(-0.036, 0.042), Vector2(-0.046, 0.006)],
					0.0, 1.005, Transform3D(bas, foot), rib, 0.6 + i * 1.1 + e * 0.4, 1, 0.3)
	# the ends: flat plate, a stiffening swage across it, corner bars where the plates meet
	for sx: float in [-1.0, 1.0]:
		var ends := func(i: int, j: int, rows: int, cols: int, in_: float) -> Vector3:
			var y := DUMP_Y0 - 0.02 + 1.07 * i / rows
			var hz := lerpf(0.625, 0.725, (y - DUMP_Y0) / 1.05) - 0.02
			return _dump_end(sx, y, lerpf(-hz, hz, float(j) / cols)) - Vector3(sx * in_, 0, 0)
		FK.sheet(st, 12, 14, func(i: int, j: int) -> Array: return [ends.call(i, j, 12, 14, 0.0), skin, Vector2.ZERO], sx > 0.0, 2.4 + sx)
		if not shut: FK.sheet(st, 8, 8, func(i: int, j: int) -> Array: return [ends.call(i, j, 8, 8, 0.045), inner, Vector2.ZERO], sx < 0.0, 6.4 + sx)
		for s: float in [-1.0, 1.0]:
			var a := Vector3(sx * 1.183, 0.17, s * 0.606)
			var b := Vector3(sx * 1.183, 1.25, s * 0.709)
			var up := (b - a).normalized()
			var bas := Basis(Vector3.RIGHT, up.cross(Vector3.RIGHT), up)
			extrude(st, rounded([Vector2(-0.03, -0.03), Vector2(0.03, -0.03), Vector2(0.03, 0.03), Vector2(-0.03, 0.03)], 0.014, 2), 0.0, a.distance_to(b), Transform3D(bas, a), Color(rib, 0.3), 3.1 + sx + s, 1, 0.9)
		# sleeves for the truck's forks: open square tube on a plate, a gusset under each
		for z: float in [-0.4, 0.4]:
			_block(st, Vector3(sx * 1.204, 0.62, z), Vector3(0.012, 0.25, 0.36), 0.003, rib, 5.0 + z, 0.4)
			_sleeve(st, Vector3(sx * 1.243, 0.62, z), Vector3(0.076, 0.14, 0.3), 0.009, Color(paint.darkened(0.16), 0.22), 7.0 + z)
			for zz: float in [-0.11, 0.11]:
				FK.grp(st, 2.0)
				var g := [Vector3(sx * 1.208, 0.552, z + zz), Vector3(sx * 1.272, 0.552, z + zz), Vector3(sx * 1.208, 0.5, z + zz)]
				for f: float in [-1.0, 1.0]:
					FK.grp(st, 2.0)
					FK.tri(st, [g[0] + Vector3(0, 0, f * 0.004), rib, Vector2.ZERO], [g[1] + Vector3(0, 0, f * 0.004), rib, Vector2.ZERO], [g[2] + Vector3(0, 0, f * 0.004), rib, Vector2.ZERO], Vector3(0, 0, f))
				FK.grp(st, 2.0)
				FK.quad(st, [g[1] - Vector3(0, 0, 0.004), rib, Vector2.ZERO], [g[1] + Vector3(0, 0, 0.004), rib, Vector2.ZERO], [g[2] + Vector3(0, 0, 0.004), rib, Vector2.ZERO], [g[2] - Vector3(0, 0, 0.004), rib, Vector2.ZERO], Vector3(sx, -1, 0))
	# the rim: square tube, the short lengths let in between the long ones
	for s: float in [-1.0, 1.0]:
		_block(st, Vector3(0, 1.27, s * 0.73), Vector3(2.48, 0.06, 0.09), 0.009, lip, 1.7 + s, 0.75)
		_block(st, Vector3(s * 1.205, 1.268, 0), Vector3(0.088, 0.054, 1.372), 0.009, lip, 4.2 + s, 0.75, Basis(), ["-z", "+z"])
		_block(st, Vector3(0, 0.185, s * 0.585), Vector3(2.3, 0.07, 0.07), 0.008, Color(paint.darkened(0.25), 0.4), 2.2 + s, 0.8)
	_block(st, Vector3(0, 0.172, 0), Vector3(2.34, 0.066, 1.2), 0.004, Color(paint.darkened(0.45), 0.5), 8.6, 0.8)   # (its floor)
	# the drain, plugged
	var pipe := Vector3(1.08, 0.285, 0.0)
	pipe.z = _dump_face(0, pipe.x, pipe.y).z - 0.004
	stud(st, pipe, Vector3.BACK, [[0.042, 0.0, iron], [0.042, 0.03, null, true], [0.034, 0.033, null, true], [0.034, 0.05, null, true], [0.0, 0.052]], 14, 3.0)
	_block(st, pipe + Vector3(0, 0, 0.058), Vector3(0.02, 0.02, 0.022), 0.003, iron, 3.0)
	# casters: a plate, a swivel, a fork, a rubber tyre on a steel hub
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := Vector3(sx, 0.0, sz * 0.475)
			_block(st, c + Vector3(0, 0.133, 0), Vector3(0.15, 0.012, 0.13), 0.003, iron, 1.0, 0.6)
			var turned := Basis(Vector3.UP, 0.5 * sx + 0.9 * sz)
			var ax := turned * Vector3.RIGHT
			var hub := c + Vector3(0, 0.058, 0) + turned * Vector3(0, 0, -0.016)
			stud(st, c + Vector3(0, 0.129, 0), Vector3.DOWN, [[0.042, 0.0, iron], [0.044, 0.008], [0.03, 0.014, null, true], [0.0, 0.014]], 12, 1.4)
			for f: float in [-1.0, 1.0]:
				var side := [Vector2(-0.024, 0.0), Vector2(0.026, 0.0), Vector2(0.004, -0.07), Vector2(-0.02, -0.079), Vector2(-0.034, -0.066)]
				extrude(st, side, -0.003, 0.003, Transform3D(Basis(turned * Vector3.BACK, Vector3.UP, ax), c + Vector3(0, 0.12, 0) + ax * f * 0.034), iron, 1.8, 3, 0.9)
				hexbolt(st, hub + ax * f * 0.037, ax * f, 0.011, 0.009, Color(0.45, 0.45, 0.45, 0.3), 0.3, 0.0, 1.0)
			_block(st, c + Vector3(0, 0.1195, 0), Vector3(0.074, 0.007, 0.052), 0.002, iron, 1.0, 0.6, turned)
			var tyre := Color(0.075, 0.075, 0.08, 0.7)
			stud(st, hub - ax * 0.026, ax, [[0.0, 0.004, iron], [0.03, 0.004, iron], [0.032, 0.0, null, true]], 16, 0.4)
			stud(st, hub + ax * 0.026, ax, [[0.032, 0.0, iron], [0.03, -0.004, null, true], [0.0, -0.004]], 16, 0.4)
			stud(st, hub - ax * 0.026, ax, [[0.032, 0.0, tyre], [0.05, 0.0, null, true], [0.0572, 0.008], [0.0572, 0.044], [0.05, 0.052], [0.032, 0.052, null, true]], 16, POLY + 2.0)
	# the hinge: a rod along the back, carried by lugs on the rim
	FK.sweep(st, [Vector3(-1.17, 1.32, -0.765), Vector3(1.17, 1.32, -0.765)], [0.011, 0.011], iron, 8, 2.0)
	for x: float in [-1.12, -0.6, -0.045, 0.045, 0.6, 1.12]:
		_block(st, Vector3(x, 1.312, -0.764), Vector3(0.014, 0.052, 0.044), 0.004, iron, 2.0, 0.7)
	_dump_marks(st, paint)


# An open square tube lying along z: outside, inside, the cut ends.
static func _sleeve(st: SurfaceTool, c: Vector3, s: Vector3, wall: float, col: Color, seed: float) -> void:
	var o := rounded([Vector2(-s.x, -s.y) * 0.5, Vector2(s.x, -s.y) * 0.5, Vector2(s.x, s.y) * 0.5, Vector2(-s.x, s.y) * 0.5], 0.014, 2)
	var i := rounded([Vector2(-s.x + wall * 2, -s.y + wall * 2) * 0.5, Vector2(s.x - wall * 2, -s.y + wall * 2) * 0.5, Vector2(s.x, s.y) * 0.5 - Vector2.ONE * wall, Vector2(-s.x + wall * 2, s.y - wall * 2) * 0.5], 0.007, 2)
	var at := Transform3D(Basis(), c)
	extrude(st, o, -s.z * 0.5, s.z * 0.5, at, col, seed, 0, 0.9)
	var dark := Color(col.darkened(0.45), 0.7)
	for q: Array in ring_between(o, i):
		for e: float in [-1.0, 1.0]:
			FK.grp(st, seed)
			var v := q.map(func(p: Vector2) -> Array: return [c + Vector3(p.x, p.y, e * s.z * 0.5), Color(col, 1.0), p])
			FK.quad(st, v[0], v[1], v[2], v[3], Vector3(0, 0, e))
	var m := i.size()
	for j in m:
		var a: Vector2 = i[j]
		var b: Vector2 = i[(j + 1) % m]
		FK.grp(st, seed)
		FK.quad(st, [c + Vector3(a.x, a.y, -s.z * 0.5), dark, a], [c + Vector3(b.x, b.y, -s.z * 0.5), dark, b], [c + Vector3(b.x, b.y, s.z * 0.5), dark, b], [c + Vector3(a.x, a.y, s.z * 0.5), dark, a], Vector3(-(a + b).x, -(a + b).y, 0))


# One moulded lid (its frame: x across, z from the hinge -d/2 to the front, y up out of its top, 0 the top's own level):
# a shell with two ribs across it, rounded corners, a skirt going down to foot(z).
static func _lid(st: SurfaceTool, xf: Transform3D, w: float, d: float, foot: Callable, seed: float) -> void:
	var black := Color(0.115, 0.115, 0.125, 0.2)
	var hx := w * 0.5
	var hz := d * 0.5
	var R := 0.06
	var inset := [0.0, 0.0, 0.004, 0.013, 0.03]    # (over the edge: skirt's foot, its top, the bend)
	var drop := [1.0, 0.026, 0.012, 0.003, 0.0]
	var us := []
	for e: float in inset:
		us.append(-hx + e)
	for t: float in [0.18, 0.5, 0.82]:
		us.append(lerpf(-hx, hx, t))
	for i in inset.size():
		us.append(hx - float(inset[inset.size() - 1 - i]))
	var vs := []
	for e: float in inset:
		vs.append(-hz + e)
	for r: float in [-0.35, 0.35]:
		for o: float in [-0.055, -0.036, 0.036, 0.055]:
			vs.append(r + o)
		if r < 0.0:
			vs.append(0.0)
	for i in inset.size():
		vs.append(hz - float(inset[inset.size() - 1 - i]))
	for shell: float in [0.0, 1.0]:
		var th := 0.007 * shell
		FK.sheet(st, vs.size() - 1, us.size() - 1, func(i: int, j: int) -> Array:
			var x: float = us[j]
			var z: float = vs[i]
			var ei := mini(mini(i, vs.size() - 1 - i), mini(j, us.size() - 1 - j))
			# round corners: where both are near an edge, the ring goes round a circle
			var cx := maxf(absf(x) - (hx - R), 0.0)
			var cz := maxf(absf(z) - (hz - R), 0.0)
			if cx > 0.0 and cz > 0.0:
				var v := Vector2(cx, cz)
				v = v.normalized() * maxf(cx, cz)
				x = signf(x) * (hx - R + v.x)
				z = signf(z) * (hz - R + v.y)
			var y := 0.0
			if ei < 5:
				y = -float(drop[ei]) if ei > 0 else float(foot.call(z))
			for r: float in [-0.35, 0.35]:
				var k := smoothstep(0.056, 0.036, absf(float(vs[i]) - r)) * smoothstep(0.03, 0.09, hx - absf(x))
				y += 0.02 * k
			y -= 0.006 * (1.0 - pow(absf(x) / hx, 2.0)) * (1.0 - pow(absf(z) / hz, 2.0))   # (it sags)
			if shell > 0.0:
				x -= signf(x) * th * (1.0 if ei < 3 else 0.0)
				z -= signf(z) * th * (1.0 if ei < 3 else 0.0)
				y -= th if ei > 0 else 0.0
			return [xf * Vector3(x, y, z), Color(black.darkened(0.25 * shell), 0.75 if ei in [1, 2, 3] else 0.2), Vector2(x, z)], shell < 0.5, POLY + seed)
	# the skirt's cut edge
	FK.grp(st, POLY + seed)
	for sg: float in [-1.0, 1.0]:
		for i in 6:
			var z0 := lerpf(-hz + R, hz - R, i / 6.0)
			var z1 := lerpf(-hz + R, hz - R, (i + 1) / 6.0)
			FK.quad(st, [xf * Vector3(sg * hx, foot.call(z0), z0), black, Vector2.ZERO], [xf * Vector3(sg * hx, foot.call(z1), z1), black, Vector2.ZERO], [xf * Vector3(sg * (hx - 0.007), foot.call(z1), z1), black, Vector2.ZERO], [xf * Vector3(sg * (hx - 0.007), foot.call(z0), z0), black, Vector2.ZERO], xf.basis * Vector3.DOWN)
		var y: float = foot.call(sg * hz)
		FK.quad(st, [xf * Vector3(-hx + R, y, sg * hz), black, Vector2.ZERO], [xf * Vector3(hx - R, y, sg * hz), black, Vector2.ZERO], [xf * Vector3(hx - R, y, sg * (hz - 0.007)), black, Vector2.ZERO], [xf * Vector3(-hx + R, y, sg * (hz - 0.007)), black, Vector2.ZERO], xf.basis * Vector3.DOWN)
	# a strap to lift it by, riveted on
	for x: float in [-0.3, 0.3]:
		FK.sweep(st, [xf * Vector3(x - 0.075, 0.0, hz - 0.055), xf * Vector3(x - 0.055, 0.02, hz - 0.05), xf * Vector3(x, 0.027, hz - 0.048), xf * Vector3(x + 0.055, 0.02, hz - 0.05), xf * Vector3(x + 0.075, 0.0, hz - 0.055)],
				[Vector2(0.013, 0.003), Vector2(0.012, 0.003), Vector2(0.012, 0.003), Vector2(0.012, 0.003), Vector2(0.013, 0.003)], Color(black, 0.6), 6, POLY + seed, xf.basis.z)


static func _dump_lids(st: SurfaceTool, both := false) -> void:
	var w := DUMP_W * 0.5 - 0.03
	# the right one, shut: its top is the top of the solid slab, its skirt comes down to the rim
	var shut := Basis(Vector3.RIGHT, -0.08)
	var at := Vector3(DUMP_W * 0.25, 1.35, 0.02) + shut.y * 0.04
	_lid(st, Transform3D(shut, at), w, 1.49, func(z: float) -> float: return (1.302 - (at.y + z * sin(0.08))) / cos(0.08), 1.0)
	if both:   # (the left one too, in the same place on its side)
		var twin := Vector3(-at.x, at.y, at.z)
		_lid(st, Transform3D(shut, twin), w, 1.49, func(z: float) -> float: return (1.302 - (at.y + z * sin(0.08))) / cos(0.08), 4.0)
		_knuckles(st, true)
		return
	# the left one, thrown right over: it hangs down the back, its hollow side out, its foot on the ground
	var top := Vector3(-DUMP_W * 0.25, 1.335, -0.8)
	var bot := Vector3(-DUMP_W * 0.25, 0.012, -0.872)
	var z := (bot - top).normalized()
	var y := Vector3.LEFT.cross(z).normalized()
	if y.z < 0.0:
		y = -y
	var hang := Basis(y.cross(z), y, z)
	_lid(st, Transform3D(hang, (top + bot) * 0.5), w, top.distance_to(bot), func(zz: float) -> float: return -0.05 - 0.035 * (zz / 1.32 + 0.5), 4.0)
	_knuckles(st, false)


# Knuckles round the hinge's rod, three to a lid (a lid that hangs down the back has them turned that way).
static func _knuckles(st: SurfaceTool, both: bool) -> void:
	for x: float in [-1.0, -0.6 + 0.06, -0.2, 0.2, 0.6 - 0.06, 1.0]:
		FK.sweep(st, [Vector3(x - 0.05, 1.32, -0.765), Vector3(x + 0.05, 1.32, -0.765)], [0.024, 0.024], Color(0.12, 0.12, 0.13, 0.5), 10, POLY + 3.0)
		if x > 0.0 or both:
			_block(st, Vector3(x, 1.327, -0.738), Vector3(0.09, 0.02, 0.05), 0.005, Color(0.12, 0.12, 0.13, 0.3), POLY + 3.0, 0.5)
		else:
			_block(st, Vector3(x, 1.312, -0.787), Vector3(0.09, 0.05, 0.02), 0.005, Color(0.12, 0.12, 0.13, 0.3), POLY + 3.0, 0.5)


# Bags tied at the neck, a carton with its flaps up, boxes folded flat down the side.
static func _dump_trash(st: SurfaceTool) -> void:
	var y0 := DUMP_Y0 + 0.005
	var dark := Color(0.085, 0.085, 0.095, 0.0)
	var white := Color(0.82, 0.83, 0.82, 0.0)
	for b: Array in [[Vector3(-0.86, 0.17, 0.2), Vector3(0.25, 0.17, 0.23), 0.3, dark], [Vector3(-0.82, 0.16, -0.28), Vector3(0.24, 0.16, 0.21), 2.0, dark.lightened(0.04)], [Vector3(-0.3, 0.15, -0.22), Vector3(0.23, 0.15, 0.24), 4.4, dark],
			[Vector3(-0.36, 0.13, 0.27), Vector3(0.2, 0.13, 0.19), 1.2, white], [Vector3(0.22, 0.16, -0.05), Vector3(0.25, 0.165, 0.22), 5.2, dark.lightened(0.05)], [Vector3(0.62, 0.15, -0.3), Vector3(0.22, 0.15, 0.2), 3.1, dark]]:
		_trash_bag(st, Transform3D(Basis(Vector3.UP, b[2]) * Basis(Vector3.RIGHT, 0.12 * sin(float(b[2]) * 3.0)), Vector3(0, y0, 0) + b[0]), b[1], b[3], float(b[2]))
	# the carton
	var card := Color(0.66, 0.49, 0.31, 0.0)
	var bx := Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, 0.06)
	var c := Vector3(0.72, y0 + 0.165, 0.27)
	var s := Vector3(0.42, 0.3, 0.32)
	for f: Array in [[Vector3(0, 0, 0.5), Vector3(1, 1, 0)], [Vector3(0, 0, -0.5), Vector3(1, 1, 0)], [Vector3(0.5, 0, 0), Vector3(0, 1, 1)], [Vector3(-0.5, 0, 0), Vector3(0, 1, 1)], [Vector3(0, -0.5, 0), Vector3(1, 0, 1)]]:
		_block(st, c + bx * ((f[0] as Vector3) * (s - Vector3.ONE * 0.005)), (f[1] as Vector3) * s + (Vector3.ONE - (f[1] as Vector3)) * 0.005, 0.0012, card.darkened(0.04 * absf((f[0] as Vector3).x)), CARD + 1.0, 0.9, bx)
	for f: Array in [[Vector3(0, 0.5, 0.5), 0.9, 0.40, 0.15, 0.0], [Vector3(0, 0.5, -0.5), -0.6, 0.40, 0.15, 0.0], [Vector3(0.5, 0.5, 0), 1.1, 0.30, 0.15, PI * 0.5], [Vector3(-0.5, 0.5, 0), 0.35, 0.30, 0.15, -PI * 0.5]]:
		var turn := bx * Basis(Vector3.UP, float(f[4])) * Basis(Vector3.RIGHT, float(f[1]))
		var up := turn * Vector3.UP
		_block(st, c + bx * ((f[0] as Vector3) * (s - Vector3.ONE * 0.005)) + up * float(f[3]) * 0.5, Vector3(f[2], f[3], 0.005), 0.0012, card.lightened(0.05), CARD + 2.0, 0.9, turn)
	# flattened ones, stood along the end
	for i in 3:
		var lean := Basis(Vector3.BACK, 0.16 + 0.05 * i) * Basis(Vector3.RIGHT, 0.05 * i - 0.03)
		_block(st, Vector3(1.03 - 0.045 * i, y0 + 0.265 - 0.02 * i, -0.12 + 0.13 * i), Vector3(0.008, 0.5 - 0.07 * i, 0.6 - 0.1 * i), 0.0015, card.darkened(0.12 - 0.09 * i), CARD + 3.0 + i, 0.9, lean)


# A full bag, its foot at the origin less r.y, tied at the top, the end standing up in a ruff.
static func _trash_bag(st: SurfaceTool, xf: Transform3D, r: Vector3, col: Color, seed: float) -> void:
	var lump := func(d: Vector3) -> float:
		var a := atan2(d.z, d.x)
		var up := clampf(d.y, 0.0, 1.0)
		var o := 0.09 * sin(a * 3.0 + seed * 5.0) + 0.05 * sin(a * 5.0 + seed + d.y * 4.0) + 0.06 * sin(d.y * 6.0 + seed * 2.0)
		o += 0.05 * sin(a * 11.0 + seed) * smoothstep(0.35, 0.9, up)            # (pleats, up to the knot)
		o += 0.16 * smoothstep(0.86, 1.0, up)
		if d.y < -0.4:                                                          # (it sits: flat below, bulging round the foot)
			o += minf(0.8 / maxf(-d.y, 0.1) - 1.0, 0.0) + 0.1 * smoothstep(-1.0, -0.6, d.y)
		return o
	FK.into(st, xf, func(t: SurfaceTool) -> void:
		FK.egg(t, r, col, 9, 16, BAG + fposmod(seed, 9.0), lump)
		var y := r.y * (1.0 + float(lump.call(Vector3.UP))) - 0.008
		FK.turn(t, [[0.0, y - 0.03, col], [0.03, y - 0.025], [0.034, y - 0.012], [0.019, y + 0.012], [0.021, y + 0.03], [0.05, y + 0.062], [0.075, y + 0.085, null, true], [0.046, y + 0.066], [0.0, y + 0.04]], 12, BAG + fposmod(seed + 3.0, 9.0),
				func(v: float, a: float) -> float: return 1.0 + 0.3 * sin(a * 4.0 + seed) * smoothstep(0.35, 0.6, v), func(v: float, a: float) -> float: return 0.022 * sin(a * 3.0 + seed * 2.0) * smoothstep(0.42, 0.65, v) * smoothstep(1.0, 0.8, v))
		FK.turn(t, [[0.017, y + 0.012, Color(0.72, 0.16, 0.12, 0.0)], [0.027, y + 0.015], [0.027, y + 0.026], [0.017, y + 0.029]], 10, POLY + 1.0))


# What is stuck and stencilled on it: a sign with a corner come loose, reflecting strips, the word on each end.
static func _dump_marks(st: SurfaceTool, paint: Color) -> void:
	# (UV: the colour that shows where the ink is worn through)
	var glue := Vector2(52.45, 0.5)
	var bare := Vector2(floorf(paint.r * 100.0) + minf(paint.b, 0.99), paint.g)
	var on := func(x: float, y: float, lift: float) -> Vector3:
		var p := _dump_face(0, x, y)
		return p + Vector3(0, -0.095, 0.995) * lift
	var white := Color(0.9, 0.9, 0.86, 0.3)
	var c := Vector2(0.0, 0.9)
	var hw := 0.135
	var hh := 0.115
	FK.sheet(st, 5, 7, func(i: int, j: int) -> Array:
		var x := lerpf(-hw, hw, j / 7.0)
		var y := lerpf(-hh, hh, i / 5.0)
		var loose := maxf((x + y) - (hw + hh) * 0.72, 0.0)
		return [on.call(c.x + x - loose * 0.25, c.y + y - loose * 0.3, 0.0022 + loose * loose * 9.0), white, glue], false, INK + 1.0)
	var red := Color(0.72, 0.13, 0.1, 0.35)
	var band := [on.call(c.x - hw + 0.008, c.y + 0.045, 0.0036), on.call(c.x + 0.075, c.y + 0.045, 0.0036), on.call(c.x + 0.075, c.y + hh - 0.012, 0.0036), on.call(c.x - hw + 0.008, c.y + hh - 0.012, 0.0036)]
	FK.grp(st, INK + 2.0)
	FK.quad(st, [band[0], red, glue], [band[1], red, glue], [band[2], red, glue], [band[3], red, glue], Vector3.BACK)
	for w: Array in [["NOTICE", 0.042, Vector2(-0.027, 0.074), white, 0.005], ["KEEP LIDS", 0.043, Vector2(0.0, 0.008), Color(0.08, 0.08, 0.09, 0.3), 0.0036], ["CLOSED", 0.05, Vector2(0.0, -0.055), Color(0.08, 0.08, 0.09, 0.3), 0.0036]]:
		FK.grp(st, INK + 3.0)
		for t: Array in words(w[0], w[1], c + (w[2] as Vector2), 0.0, 14.0):
			FK.tri(st, [on.call(t[0].x, t[0].y, w[4]), w[3], glue], [on.call(t[1].x, t[1].y, w[4]), w[3], glue], [on.call(t[2].x, t[2].y, w[4]), w[3], glue], Vector3.BACK)
	# reflecting tape down the outer ribs
	for x: float in [-1.0, 1.0]:
		for i in 6:
			var ya := 0.42 + 0.06 * i
			var tape := Color(0.74, 0.12, 0.1, 0.4) if i % 2 == 0 else Color(0.86, 0.86, 0.83, 0.4)
			FK.grp(st, INK + 5.0)
			var q := []
			for p: Array in [[-0.024, ya], [0.024, ya], [0.024, ya + 0.06], [-0.024, ya + 0.06]]:
				var zz := lerpf(0.625, 0.725, (float(p[1]) - DUMP_Y0) / 1.05)
				q.append([Vector3(x + float(p[0]), p[1], zz + 0.0525), tape, glue])
			FK.quad(st, q[0], q[1], q[2], q[3], Vector3.BACK)
	# stencilled on the ends
	for sx: float in [-1.0, 1.0]:
		for w: Array in [["TRASH", 0.13, 1.02], ["ONLY", 0.13, 0.86]]:
			FK.grp(st, INK + 6.0)
			for t: Array in words(w[0], w[1], Vector2(0.0, w[2]), 0.0, 9.0):
				var v := t.map(func(p: Vector2) -> Array: return [_dump_end(sx, p.y, -sx * p.x) + Vector3(sx * 0.0025, 0, 0), Color(0.85, 0.86, 0.82, 0.8), bare])
				FK.tri(st, v[0], v[1], v[2], Vector3(sx, 0, 0))


# ---------------------------------------------------------------- 133: the wayside shrine from behind
# (wayside_shrine.gd calls this at the end of each look, S = that script, k = playground.gd's Kit; nx: the frame of its
# niche, foot in the middle of the niche's floor; rx: its gable's. Nothing here is solid: the shrine's boxes stay as they are,
# and nothing stands out past its cornice.)

static func shrine_back(S, k, look: int, nx: Transform3D, rx: Transform3D) -> void:
	match look:
		0: _shrine_stone(S, k, nx, rx)
		1: _shrine_boards(S, k, nx, rx, S.OAK, false)
		2: _shrine_iron(S, k, nx, rx)
		_: _shrine_boards(S, k, nx, rx, S.CHAR, true)


# A flat stone (outline x, y as seen from its front; xf's z points out of the wall): its face t out, the arris taken off by ch.
static func _ashlar(k, s: SurfaceTool, poly: Array, xf: Transform3D, t: float, ch: float, col: Color, smooth_from := -1.0) -> void:
	var m := poly.size()
	var ccw := not Geometry2D.is_polygon_clockwise(PackedVector2Array(poly))
	var inn := []
	for i in m:
		var p: Vector2 = poly[i]
		var a := (p - (poly[(i - 1 + m) % m] as Vector2)).normalized()
		var b := ((poly[(i + 1) % m] as Vector2) - p).normalized()
		var na := Vector2(-a.y, a.x) * (1.0 if ccw else -1.0)
		var nb := Vector2(-b.y, b.x) * (1.0 if ccw else -1.0)
		var h := (na + nb).normalized()
		inn.append(p + h * ch / maxf(h.dot(nb), 0.5))
	for i in m:
		var j := (i + 1) % m
		var d := ((poly[j] as Vector2) - (poly[i] as Vector2)).normalized()
		var o := Vector2(d.y, -d.x) * (1.0 if ccw else -1.0)
		var out := xf.basis * Vector3(o.x, o.y, 0)
		var q := func(p: Vector2, z: float) -> Vector3: return xf * Vector3(p.x, p.y, z)
		k.grp(s)
		k.quad(s, q.call(poly[i], -0.004), q.call(poly[j], -0.004), q.call(poly[j], t - ch), q.call(poly[i], t - ch), col.darkened(0.12), out)
		k.grp(s)
		k.quad(s, q.call(poly[i], t - ch), q.call(poly[j], t - ch), q.call(inn[j], t), q.call(inn[i], t), col.darkened(0.03), out + xf.basis.z)
	k.grp(s)
	for tr: Array in cut_up(PackedVector2Array(inn)):
		k.tri(s, xf * Vector3(tr[0].x, tr[0].y, t), xf * Vector3(tr[1].x, tr[1].y, t), xf * Vector3(tr[2].x, tr[2].y, t), col, xf.basis.z)


static func _box4(x0: float, x1: float, y0: float, y1: float) -> Array:
	return [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]


# White limestone: courses of dressed stone round the back and the sides, a blind arch with three lilies cut in it, a hollow
# moulding under the cornice, a rose in the gable, raised fields on the shaft.
static func _shrine_stone(S, k, nx: Transform3D, rx: Transform3D) -> void:
	var s: SurfaceTool = k.st("lime")
	var lime: Color = S.LIME
	var at := Transform3D(nx.basis * Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), nx * Vector3(0, 0, -0.25))   # (x to the right as seen from behind, z out)
	var rows := [0.012, 0.175, 0.338, 0.5, 0.66, 0.82, 0.984]
	var gap := 0.0025
	var shade := func(i: int, j: int) -> Color:
		var h := fposmod(sin(i * 12.9898 + j * 78.233) * 43758.5453, 1.0)
		var c := lime.darkened(0.13 * h)
		return Color(c.r, c.g * (1.0 - 0.012 * fposmod(h * 7.0, 1.0)), c.b * (1.0 - 0.05 * fposmod(h * 13.0, 1.0)), c.a)
	var W := 0.414
	var w := 0.21     # the arch's half width
	var ro := 0.278   # its stones' outer round
	var spring := 0.5
	for i in 6:
		var y0: float = float(rows[i]) + gap
		var y1: float = float(rows[i + 1]) - gap
		if i < 3:
			for sx: float in [-1.0, 1.0]:
				_ashlar(k, s, _box4(minf(sx * w, sx * W), maxf(sx * w, sx * W), y0, y1), at, 0.018, 0.005, shade.call(i, int(sx) + 3))
		elif i < 5:
			for sx: float in [-1.0, 1.0]:
				var poly := []
				for j in 5:   # (up the arch's back)
					var y := lerpf(y0, minf(y1, spring + ro - 0.004), j / 4.0)
					poly.append(Vector2(sx * (sqrt(maxf(ro * ro - (y - spring) * (y - spring), 0.0)) + 0.004), y))
				if y1 > spring + ro:
					poly.append(Vector2(sx * 0.052, y1))
				poly.append(Vector2(sx * W, y1))
				poly.append(Vector2(sx * W, y0))
				_ashlar(k, s, poly, at, 0.018, 0.005, shade.call(i, int(sx) + 3))
		else:
			var xs := [-W, -0.16, 0.12, W]
			for j in 3:
				_ashlar(k, s, _box4(float(xs[j]) + (gap if j > 0 else 0.0), float(xs[j + 1]) - (gap if j < 2 else 0.0), y0, y1), at, 0.018, 0.005, shade.call(i, j))
		# round the sides, breaking joints
		for sx: float in [-1.0, 1.0]:
			var side := Transform3D(nx.basis * Basis(Vector3.FORWARD * sx, Vector3.UP, Vector3.RIGHT * sx), nx * Vector3(0.4 * sx, 0, 0))
			var cut := (0.07 if i % 2 == 0 else -0.06) * sx
			var a := -0.247 if sx > 0.0 else -0.25
			var b := 0.25 if sx > 0.0 else 0.247
			_ashlar(k, s, _box4(a, cut - gap, y0, y1), side, 0.014, 0.004, shade.call(i + 9, 1 + int(sx)))
			_ashlar(k, s, _box4(cut + gap, b, y0, y1), side, 0.014, 0.004, shade.call(i + 9, 5 + int(sx)))
	# the arch: six stones and a key, a bead round the field inside
	for i in 7:
		var a0 := PI * i / 7.0 + 0.008
		var a1 := PI * (i + 1) / 7.0 - 0.008
		var key := i == 3
		var r0 := w - (0.012 if key else 0.0)
		var r1 := ro + (0.036 if key else 0.0)
		var poly := []
		for j in 4:
			poly.append(Vector2(0, spring) + Vector2.from_angle(lerpf(a0, a1, j / 3.0)) * r0)
		for j in 4:
			poly.append(Vector2(0, spring) + Vector2.from_angle(lerpf(a1, a0, j / 3.0)) * r1)
		_ashlar(k, s, poly, at, 0.034 if key else 0.025, 0.006, shade.call(i, 20).lightened(0.03))
	var bead := [at * Vector3(-w + 0.008, 0.075, 0.004)]
	for j in 17:
		var p := Vector2(0, spring) + Vector2.from_angle(PI - PI * j / 16.0) * (w - 0.008)
		bead.append(at * Vector3(p.x, p.y, 0.004))
	bead.append(at * Vector3(w - 0.008, 0.075, 0.004))
	k.tube(s, bead, 0.009, lime.darkened(0.05), 7, false)
	k.cbox(s, at * Vector3(0, 0.045, 0.016), Vector3(0.4, 0.06, 0.04), 0.007, lime.darkened(0.04), at.basis)
	# three lilies tied together, in low relief
	var carve := lime.lightened(0.05)
	var tie := Vector3(0, 0.235, 0.008)
	for e: Array in [[0.0, 0.64, 0.0], [-0.115, 0.52, 0.5], [0.115, 0.55, -0.45]]:
		var head := Vector3(e[0], e[1], 0.01)
		var bend := Vector3(float(e[0]) * 0.45, lerpf(0.235, float(e[1]), 0.55), 0.008)
		var foot := Vector3(-float(e[0]) * 0.45, 0.1, 0.007)
		var stem := []
		for j in 7:
			var t := j / 6.0
			stem.append(at * (foot.lerp(tie, t * 2.0) if t < 0.5 else tie.lerp(bend, t * 2.0 - 1.0).lerp(bend.lerp(head, t * 2.0 - 1.0), t * 2.0 - 1.0)))
		k.tube(s, stem, 0.006, carve, 6, true)
		_carved_lily(k, s, at * Transform3D(Basis(Vector3.BACK, float(e[2])), head), carve)
	for e: Array in [[-0.012, 0.13, -0.09, 0.3, 0.018], [0.012, 0.14, 0.09, 0.32, 0.018], [-0.015, 0.27, -0.06, 0.45, 0.015], [0.015, 0.26, 0.062, 0.44, 0.015], [-0.07, 0.36, -0.165, 0.4, 0.013], [0.075, 0.37, 0.165, 0.43, 0.013]]:
		_carved_leaf(k, s, at, Vector2(e[0], e[1]), Vector2(e[2], e[3]), e[4], carve)
	k.torus(s, at * tie, at.basis * Vector3(0, 1, 0), 0.02, 0.009, carve, 12, 6)
	for sx: float in [-1.0, 1.0]:
		_carved_leaf(k, s, at, Vector2(0.01 * sx, 0.232), Vector2(0.075 * sx, 0.165), 0.01, carve)
	# the hollow under the cornice, the rose in the gable
	var hollow := [Vector2(0.0, 0.0), Vector2(0.008, 0.0), Vector2(0.011, 0.014), Vector2(0.02, 0.025), Vector2(0.034, 0.03), Vector2(0.034, 0.04), Vector2(0.0, 0.04)]
	for e: Array in [[Vector3(W, 0.948, -0.262), Vector3(-W, 0.948, -0.262), Vector3.FORWARD], [Vector3(0.41, 0.948, 0.24), Vector3(0.41, 0.948, -0.262), Vector3.RIGHT], [Vector3(-0.41, 0.948, -0.262), Vector3(-0.41, 0.948, 0.24), Vector3.LEFT]]:
		var out: Vector3 = e[2]
		for j in hollow.size() - 2:
			var p: Vector2 = hollow[j]
			var q: Vector2 = hollow[j + 1]
			k.grp(s)
			var n2 := Vector2(q.y - p.y, p.x - q.x)
			k.quad(s, nx * ((e[0] as Vector3) + out * p.x + Vector3(0, p.y, 0)), nx * ((e[1] as Vector3) + out * p.x + Vector3(0, p.y, 0)), nx * ((e[1] as Vector3) + out * q.x + Vector3(0, q.y, 0)), nx * ((e[0] as Vector3) + out * q.x + Vector3(0, q.y, 0)), lime.darkened(0.04), nx.basis * (out * n2.x + Vector3(0, n2.y, 0)))
	var rose := Transform3D(rx.basis * Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), rx * Vector3(0, 0.115, -0.27))
	k.torus(s, rose * Vector3(0, 0, 0.002), rose.basis.z, 0.078, 0.011, lime, 28, 6)
	for i in 8:
		var a := TAU * i / 8.0
		_carved_leaf(k, s, rose, Vector2.from_angle(a) * 0.014, Vector2.from_angle(a) * 0.066, 0.021, carve)
	k.blob(s, rose * Vector3(0, 0, 0.006), Vector3(0.017, 0.017, 0.01), carve, 5, 10)
	# the shaft: a raised field in a border on the back and each side
	for e: Array in [[Vector3(0, 0.68, -0.2), Vector3(0.3, 0.56, 0.02)], [Vector3(0.23, 0.68, 0), Vector3(0.02, 0.56, 0.25)], [Vector3(-0.23, 0.68, 0), Vector3(0.02, 0.56, 0.25)]]:
		k.cbox(s, e[0], e[1], 0.007, lime.darkened(0.05))
		var thin := (e[1] as Vector3)
		var ax := 2 if absf((e[0] as Vector3).z) > 0.1 else 0
		for i in 3:
			if i != ax:
				thin[i] -= 0.07
		thin[ax] = 0.036
		k.cbox(s, e[0], thin, 0.01, lime.lightened(0.02))


# A petal or a leaf cut in stone, from a to b on xf's plane: a ridge down its middle, w its half width.
static func _carved_leaf(k, s: SurfaceTool, xf: Transform3D, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	var d := (b - a).normalized()
	var side := Vector2(-d.y, d.x)
	var bend := side * a.distance_to(b) * 0.1 * signf(b.x - a.x + 0.0001)
	var n := 5
	var rows := []
	for i in n + 1:
		var t := float(i) / n
		var c := a.lerp(b, t) + bend * sin(PI * t)
		var half := w * pow(sin(PI * pow(t, 0.8)), 0.8) if i > 0 and i < n else 0.0
		var up := 0.013 * sin(PI * (0.12 + 0.84 * t))
		rows.append([xf * Vector3(c.x + side.x * half, c.y + side.y * half, 0.001), xf * Vector3(c.x, c.y, up), xf * Vector3(c.x - side.x * half, c.y - side.y * half, 0.001)])
	for e in 2:
		k.grp(s)
		for i in n:
			var p: Array = [rows[i][e], rows[i + 1][e], rows[i + 1][e + 1], rows[i][e + 1]]
			var out := xf.basis * Vector3(side.x * (0.5 if e == 0 else -0.5), side.y * (0.5 if e == 0 else -0.5), 1.0)
			if i == 0:
				k.tri(s, p[0], p[1], p[2], col, out)
			elif i == n - 1:
				k.tri(s, p[0], p[1], p[3], col, out)
			else:
				k.quad(s, p[0], p[1], p[2], p[3], col, out)


# A lily's trumpet seen from the side: five petals curling back from the throat.
static func _carved_lily(k, s: SurfaceTool, xf: Transform3D, col: Color) -> void:
	k.lathe(s, [[0.006, -0.012, col], [0.012, 0.004], [0.015, 0.02], [0.022, 0.04], [0.0, 0.045]], 10, xf * Vector3.ZERO, Callable(), xf.basis * Basis.from_scale(Vector3(1, 1, 0.55)))
	for e: Array in [[0.0, 0.03, 0.0, 0.088, 0.017], [-0.008, 0.024, -0.045, 0.074, 0.015], [0.008, 0.024, 0.045, 0.074, 0.015], [-0.012, 0.022, -0.062, 0.044, 0.012], [0.012, 0.022, 0.062, 0.044, 0.012]]:
		_carved_leaf(k, s, xf * Transform3D(Basis(), Vector3(0, 0, 0.004)), Vector2(e[0], e[1]), Vector2(e[2], e[3]), e[4], col)


# Oak or charred boards nailed upright on the back of the box, held by two rails; boards in the gable, the purlins' ends
# under the eaves. The burnt one: boards of all lengths, one gone, and bones lashed across it for rails.
static func _shrine_boards(S, k, bx: Transform3D, rx: Transform3D, wood: Color, burnt: bool) -> void:
	var w: SurfaceTool = k.st("wood")
	var iron := Color(0.13, 0.12, 0.12)
	var z := -0.225
	var n := 6
	var edges := [-0.366, -0.25, -0.12, 0.008, 0.115, 0.245, 0.366]
	for i in n:
		var h := fposmod(sin(i * 91.7 + (5.0 if burnt else 0.0)) * 437.5, 1.0)
		var y0 := 0.012 + (0.0 if not burnt else 0.05 * h)
		var y1 := 0.925
		if burnt and i == 3:
			y1 = 0.6   # (snapped off)
		if burnt and i == 1:
			y0 = 0.17
		var g := 0.003 if not burnt else 0.006
		var x0: float = edges[i] + g
		var x1: float = edges[i + 1] - g
		var t := 0.014 + 0.004 * h
		var col := wood.darkened(0.16 * h) if i % 2 == 0 else wood.lightened(0.05 * h)
		var bas := bx.basis * Basis(Vector3.BACK, (h - 0.5) * (0.05 if burnt else 0.0))
		k.board(w, bx * Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z - t * 0.5 + 0.003), Vector3(x1 - x0, y1 - y0, t + 0.006), col, bas, 0.004)
		if burnt and i == 3:   # (its splintered end)
			for j in 5:
				var x := lerpf(x0 + 0.012, x1 - 0.012, j / 4.0)
				var up := 0.03 + 0.06 * fposmod(j * 0.37 + 0.2, 1.0)
				S.FT._taper(k, w, [bx * Vector3(x, y1 - 0.02, z - 0.007), bx * Vector3(x + 0.004, y1 + up, z - 0.009)], [0.011, 0.0], col.darkened(0.2), 4)
		for y: float in [0.16, 0.77]:
			if burnt and ((i == 3 and y > 0.6) or (i == 1 and y < 0.2)):
				continue
			for q: float in [0.3, 0.7]:
				if burnt:
					_nail(k, bx, Vector3(lerpf(x0, x1, q), y + 0.075 * (1.0 if y > 0.5 else -1.0) + 0.012 * sin(i * 3.0 + q * 9.0), z - t), 0.0075, iron)
	if burnt:
		for e: Array in [[Vector3(-0.37, 0.2, z - 0.034), Vector3(0.36, 0.14, z - 0.034)], [Vector3(-0.36, 0.735, z - 0.034), Vector3(0.37, 0.785, z - 0.034)]]:
			S._bone(k, bx * (e[0] as Vector3), bx * (e[1] as Vector3), 0.024)
			for q: float in [0.17, 0.5, 0.83]:   # (cord round it, through the boards)
				var c: Vector3 = (e[0] as Vector3).lerp(e[1], q)
				for j in 3:
					k.torus(w, bx * (c + Vector3((j - 1) * 0.011, 0, 0.006)), bx.basis * Vector3(1, 0.1 * (j - 1), 0), 0.026, 0.0052, Color(0.33, 0.27, 0.2), 12, 5)
	else:
		for y: float in [0.16, 0.77]:
			k.board(w, bx * Vector3(0, y, z - 0.026), Vector3(0.7, 0.075, 0.02), wood.darkened(0.12), bx.basis, 0.005)
			for i in n:
				for q: float in [0.3, 0.7]:
					_nail(k, bx, Vector3(lerpf(edges[i], edges[i + 1], q), y + (0.016 if q < 0.5 else -0.016), z - 0.036), 0.007, iron)
		# a brace from rail to rail, its ends cut to them
		var a := Vector3(-0.27, 0.1975, z - 0.026)
		var b := Vector3(0.27, 0.7325, z - 0.026)
		var d := (b - a).normalized()
		var side := Vector3(-d.y, d.x, 0)
		var half := 0.034
		var run := half / side.x * d.x if absf(side.x) > 0.01 else 0.0
		var poly := []
		for e: Array in [[a, -1.0], [b, -1.0], [b, 1.0], [a, 1.0]]:   # (level cuts)
			var off := side * half * float(e[1])
			var slide := -off.y / d.y
			var p: Vector3 = (e[0] as Vector3) + off + d * slide
			poly.append(Vector2(-p.x, p.y))
		k.grain_on = true
		k.g_c = bx * a
		k.g_l = (bx.basis * d).normalized()
		k.g_off = Vector2(7.3 + run, 0.4)
		_ashlar(k, w, poly, Transform3D(bx.basis * Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), bx * Vector3(0, 0, z - 0.015)), 0.017, 0.004, wood.darkened(0.06))
		k.grain_on = false
	# the gable: boards cut to the slope, a rail along their feet
	var gh: float = 0.36 if burnt else 0.34
	var gx := Transform3D(rx.basis * Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), rx * Vector3(0, 0, -0.24))
	var cuts := [-0.37, -0.23, -0.085, 0.06, 0.2, 0.37]
	for i in 5:
		var x0: float = float(cuts[i]) + 0.003
		var x1: float = float(cuts[i + 1]) - 0.003
		var top := func(x: float) -> float: return gh * (1.0 - absf(x) / 0.4) - 0.004
		var poly := [Vector2(x0, 0.012), Vector2(x1, 0.012), Vector2(x1, top.call(x1))]
		if x0 < 0.0 and x1 > 0.0:
			poly.append(Vector2(0.0, top.call(0.0)))
		poly.append(Vector2(x0, top.call(x0)))
		k.grain_on = true
		k.g_c = gx * Vector3(x0, 0, 0)
		k.g_l = gx.basis.y.normalized()
		k.g_off = Vector2(3.0 + i * 5.7, 0.9 * i)
		_ashlar(k, w, poly, gx, 0.012 + 0.002 * (i % 2), 0.003, wood.darkened(0.05 + 0.07 * (i % 3)))
		k.grain_on = false
	k.board(w, gx * Vector3(0, 0.03, 0.021), Vector3(0.76, 0.045, 0.02), wood.darkened(0.14), gx.basis, 0.005)
	for i in 5:
		_nail(k, Transform3D(gx.basis * Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), gx.origin), Vector3(-lerpf(-0.31, 0.31, i / 4.0), 0.03, -0.031), 0.007, iron)
	for sx: float in [-1.0, 1.0]:   # (purlins: square ends under the slabs)
		var u := Vector3(sx * 0.4, -gh, 0).normalized()
		var nr := Vector3(sx * gh, 0.4, 0).normalized()
		var c := Vector3(0, gh, 0) + u * 0.3 - nr * 0.021
		k.board(w, rx * Vector3(c.x, c.y, -0.275), Vector3(0.04, 0.036, 0.09), wood.darkened(0.2), rx.basis * Basis(u * sx, nr, Vector3(0, 0, 1)), 0.004)


# A nail's head (xf's -z out of the wood).
static func _nail(k, xf: Transform3D, at: Vector3, r: float, col: Color) -> void:
	var s: SurfaceTool = k.st("iron")
	k.lathe(s, [[r, -0.002, col], [r * 0.9, 0.0025], [0.0, 0.0042]], 7, xf * at, Callable(), xf.basis * Basis(Vector3.RIGHT, -PI * 0.5))


# Black iron: plates lapped and riveted over each other, angle iron up the corners, a barred slit, a patch bolted on
# askew, a chain hung between two rings.
static func _shrine_iron(S, k, nx: Transform3D, _rx: Transform3D) -> void:
	var s: SurfaceTool = k.st("iron")
	var iron: Color = S.IRON
	var at := Transform3D(nx.basis * Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), nx * Vector3(0, 0, -0.25))
	var rivet := func(x: float, y: float, z: float, r := 0.012) -> void:
		k.lathe(s, [[r, 0.0, iron.lightened(0.1)], [r * 0.85, r * 0.45], [r * 0.45, r * 0.72], [0.0, r * 0.8]], 8, at * Vector3(x, y, z), Callable(), at.basis * Basis(Vector3.RIGHT, PI * 0.5))
	# three plates, each lapping the one under it
	for e: Array in [[0.02, 0.37, 0.008, 0.0], [0.34, 0.72, 0.014, 0.004], [0.69, 1.035, 0.008, 0.0]]:
		for sx: float in [-1.0, 1.0]:
			var x0 := 0.0 if sx > 0.0 else -0.385
			_ashlar(k, s, _box4(x0, x0 + 0.385, e[0], e[1]), at, e[2], 0.003, iron.lightened(0.02 + 0.02 * (sx + 1.0) + float(e[3])))
	for y: float in [0.355, 0.705]:
		for i in 9:
			if absf(-0.34 + 0.085 * i) > 0.13 or y < 0.5:
				rivet.call(-0.34 + 0.085 * i, y, 0.014)
	# a strap down the middle seam, below and above the slit
	for e: Array in [[0.03, 0.42], [0.86, 1.03]]:
		_ashlar(k, s, _box4(-0.034, 0.034, e[0], e[1]), at, 0.021, 0.004, iron.lightened(0.05))
		var m := int((float(e[1]) - float(e[0])) / 0.075)
		for i in m:
			for sx: float in [-1.0, 1.0]:
				rivet.call(sx * 0.019, lerpf(e[0], e[1], (i + 0.5) / m), 0.021, 0.0085)
	# the slit: a pointed frame, dark behind, four bars
	var arch := []
	var R := 0.18
	for j in 7:
		var a := lerpf(0.0, acos(0.08 / R), j / 6.0)
		arch.append(Vector2(-0.08 + cos(a) * R, 0.64 + sin(a) * R))
	var hole := [Vector2(-0.1, 0.45), Vector2(0.1, 0.45)]
	hole.append_array(arch)
	for j in range(5, -1, -1):
		hole.append(Vector2(-(arch[j] as Vector2).x, (arch[j] as Vector2).y))
	k.grp(s)
	for t: Array in cut_up(PackedVector2Array(hole)):
		k.tri(s, at * Vector3(t[0].x, t[0].y, 0.0155), at * Vector3(t[1].x, t[1].y, 0.0155), at * Vector3(t[2].x, t[2].y, 0.0155), Color(0.025, 0.02, 0.022), at.basis.z)
	var ring := []
	for p: Vector2 in hole:
		var c := Vector2(0, 0.6)
		ring.append(at * Vector3(p.x + signf(p.x) * 0.006, p.y + (0.006 if p.y > c.y else -0.006), 0.018))
	k.tube(s, ring, 0.013, iron.lightened(0.06), 7, false, true)
	for x: float in [-0.063, -0.021, 0.021, 0.063]:
		var y1 := 0.64 + sqrt(R * R - (0.08 + absf(x)) * (0.08 + absf(x)))
		k.bar(s, at * Vector3(x, 0.44, 0.024), at * Vector3(x, y1, 0.024), 0.0075, iron.darkened(0.1), 6, false)
	k.cbox(s, at * Vector3(0, 0.6, 0.026), Vector3(0.21, 0.022, 0.012), 0.003, iron.darkened(0.05), at.basis)
	# angle iron up the corners, riveted both ways
	for sx: float in [-1.0, 1.0]:
		_ashlar(k, s, _box4(minf(sx * 0.345, sx * 0.409), maxf(sx * 0.345, sx * 0.409), 0.012, 1.04), at, 0.02, 0.004, iron.lightened(0.04))
		var side := Transform3D(nx.basis * Basis(Vector3.FORWARD * sx, Vector3.UP, Vector3.RIGHT * sx), nx * Vector3(0.4 * sx, 0, 0))
		var near := 0.186 if sx > 0.0 else -0.262
		_ashlar(k, s, _box4(near, near + 0.076, 0.012, 1.04), side, 0.009, 0.003, iron.lightened(0.04))
		for i in 6:
			rivet.call(sx * 0.378, 0.09 + 0.172 * i, 0.02, 0.011)
			k.lathe(s, [[0.011, 0.0, iron.lightened(0.1)], [0.009, 0.005], [0.0, 0.0088]], 8, side * Vector3(near + 0.038, 0.09 + 0.172 * i, 0.009), Callable(), side.basis * Basis(Vector3.RIGHT, PI * 0.5))
		# the side: a plate with a sunk middle, a strap across
		var c := -0.03 * sx
		_ashlar(k, s, _box4(c - 0.19, c + 0.19, 0.05, 0.47), side, 0.006, 0.003, iron.lightened(0.03))
		_ashlar(k, s, _box4(c - 0.19, c + 0.19, 0.56, 1.0), side, 0.006, 0.003, iron)
		_ashlar(k, s, _box4(c - 0.2, c + 0.2, 0.48, 0.55), side, 0.012, 0.004, iron.lightened(0.05))
		for i in 5:
			k.lathe(s, [[0.012, 0.0, iron.lightened(0.1)], [0.01, 0.0055], [0.0, 0.0095]], 8, side * Vector3(c - 0.17 + 0.085 * i, 0.515, 0.012), Callable(), side.basis * Basis(Vector3.RIGHT, PI * 0.5))
	# the patch
	var skew := Transform3D(at.basis * Basis(Vector3.BACK, 0.19), at * Vector3(0.205, 0.185, 0.0))
	_ashlar(k, s, [Vector2(-0.09, -0.07), Vector2(0.085, -0.075), Vector2(0.095, 0.06), Vector2(0.06, 0.078), Vector2(-0.085, 0.07)], skew, 0.018, 0.004, iron.lerp(Color(0.33, 0.2, 0.14), 0.35))
	for p: Vector2 in [Vector2(-0.07, -0.052), Vector2(0.066, -0.055), Vector2(0.072, 0.045), Vector2(-0.066, 0.052)]:
		k.lathe(s, [[0.015, 0.0, iron], [0.015, 0.003, null, true], [0.0105, 0.003, null, true], [0.0105, 0.011, null, true], [0.0, 0.012]], 6, skew * Vector3(p.x, p.y, 0.018), Callable(), skew.basis * Basis(Vector3.RIGHT, PI * 0.5))
	# the chain: from ring to ring, hanging in its own curve
	var ends := [Vector3(-0.29, 0.86, 0.0), Vector3(0.29, 0.83, 0.0)]
	for p: Vector3 in ends:
		k.lathe(s, [[0.024, 0.0, iron], [0.022, 0.018], [0.01, 0.021], [0.009, 0.034], [0.0, 0.036]], 10, at * p, Callable(), at.basis * Basis(Vector3.RIGHT, PI * 0.5))
		k.torus(s, at * (p + Vector3(0, -0.021, 0.028)), at.basis * Vector3(0.12, 0, 1), 0.021, 0.0045, iron.lightened(0.08), 14, 5)
	var links := 17
	var hang := func(t: float) -> Vector3:
		var p := (ends[0] as Vector3).lerp(ends[1], t)
		return p + Vector3(0, -0.042 - 0.46 * (1.0 - pow(absf(t * 2.0 - 1.0), 2.1)) * 0.52, 0.03)
	# (equal steps along it)
	var pts := [hang.call(0.0)]
	var lens := [0.0]
	for i in range(1, 81):
		pts.append(hang.call(i / 80.0))
		lens.append(float(lens[i - 1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
	var total: float = lens[80]
	var j0 := 0
	for i in links:
		var want := total * (i + 0.5) / links
		while j0 < 79 and float(lens[j0 + 1]) < want:
			j0 += 1
		var c: Vector3 = (pts[j0] as Vector3).lerp(pts[j0 + 1], (want - float(lens[j0])) / maxf(float(lens[j0 + 1]) - float(lens[j0]), 0.0001))
		var d := ((pts[j0 + 1] as Vector3) - (pts[j0] as Vector3)).normalized()
		var across := Vector3(-d.y, d.x, 0) if i % 2 == 0 else Vector3(0, 0, 1)
		var long := total / links * 0.72
		var loop := []
		for q in 10:
			var a := TAU * q / 10.0
			loop.append(at * (c + d * cos(a) * long + across * sin(a) * 0.0115))
		k.tube(s, loop, 0.0042, iron.lightened(0.07), 5, false, true)
