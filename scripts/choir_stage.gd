# The stage of choir_pieces.gd: the stage floor over its trap room, the orchestra pit's walls and rail, the fly bridge.
# Heights are over the lowest floor, the pit's and the trap room's; x runs east, z south, where the house and its seats are.
# What is the same on both sides is drawn once for |x| and `sg`, as museum_stair.gd does.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const W = preload("res://scripts/well_done_shapes.gd")
const R = preload("res://scripts/museum_room.gd")
const STAGE := Vector3(22.0, 3.4, 12.0)
const PIT := Vector3(18.0, 2.45, 5.0)
const BRIDGE := Vector3(22.0, 1.3, 1.5)
const LOOKS := {}

const TOP := 2.4                         # the stage's floor
const UNDER := 2.2                       # ...its joists' undersides
const LAID := 2.36                       # ...and its boards'
const FACE := 5.95                       # the wall toward the pit: its paneling
const REAR := 5.86                       # ...and its boards toward the trap room
const TRAP := 0.275                      # half the star trap's hole
const BOX := Rect2(-0.55, 4.3, 1.1, 1.7) # the prompter's box, x and z
const BOX_Y := 1.4                       # its floor; the opening toward the pit goes from here to 2.8
const WELL_X := 7.0                      # a stairwell begins here (one can stand up under its edge) and ends at 11
const WELL_Z := -4.0
const WELL_H := 0.72                     # half its width
const FOOT_X := 7.4                      # the stairs' first riser
const POSTS := [[3.0, -1.8], [6.3, -1.8], [3.0, 2.4], [6.3, 2.4]]
const DOOR := [3.7, 5.3, 2.0]            # the doorways: |x|, |x|, high
const LIE := Basis(Vector3.RIGHT, -PI * 0.5)   # (something written on the floor, to be read from the house)

const IVORY := Color(0.90, 0.85, 0.74, 0.5)
const PEARL := Color(0.92, 0.87, 0.77, 0.05)
const PEACOCK := Color(0.03, 0.30, 0.33, 1.0)
const PEACOCK_LIGHT := Color(0.05, 0.42, 0.44, 1.0)
const NIGHT := Color(0.035, 0.13, 0.15, 1.0)
const WALNUT := Color(0.36, 0.20, 0.12, 1.0)
const WALNUT_DARK := Color(0.255, 0.14, 0.085, 1.0)
const TIMBER := Color(0.50, 0.345, 0.21, 1.0)
const BOARDS := Color(0.235, 0.155, 0.105, 1.0)
const HEMP := Color(0.70, 0.57, 0.38, 0.12)
const GLOW := Color(1.0, 0.74, 0.42, 1.0)
const CHALK := Color(0.93, 0.91, 0.84, 1.0)


static func has(kind: String) -> bool:
	return kind in ["choir_stage", "choir_pit", "choir_bridge"]


static func build(k: Dictionary, kind: String, _look: int, _d: Vector3) -> void:
	match kind:
		"choir_stage": _stage(k)
		"choir_pit": _pit(k)
		"choir_bridge": _bridge(k)


static func solids(kind: String, _look: int, _d: Vector3) -> Array:
	match kind:
		"choir_stage": return _stage_solids()
		"choir_pit": return _pit_solids()
		"choir_bridge": return _bridge_solids()
	return []


# ---------------------------------------------------------------- small helps

# A planed board by its bounds; x0 and x1 are |x|, on the side sg.
static func _brd(st: SurfaceTool, sg: float, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col: Color, ax := 0, bevel := 0.004, rub := 0.0) -> void:
	F.board(st, Vector3((x0 + x1) * 0.5 * sg, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(absf(x1 - x0), y1 - y0, z1 - z0), col, ax, bevel, rub)


static func _sol(sg: float, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> Array:
	return R._solid(minf(x0 * sg, x1 * sg), maxf(x0 * sg, x1 * sg), y0, y1, z0, z1)


static func _hull(pts: Array) -> Array:
	var c := ConvexPolygonShape3D.new()
	c.points = PackedVector3Array(pts)
	return [c, Vector3.ZERO, false]


# The fields of a grid less those in a hole (no corner of one field lies on another's side: no cracks between them).
static func _cells(xs: Array, ys: Array, holes: Array) -> Array:
	var out := []
	for i in xs.size() - 1:
		for j in ys.size() - 1:
			var r := Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j])
			if not holes.any(func(h: Rect2) -> bool: return h.has_point(r.get_center())):
				out.append(r)
	return out


# Those fields as a floor or a ceiling at y (rows are z)...
static func _lay(st: SurfaceTool, cells: Array, y: float, up: bool, col: Color, seed := 0.3) -> void:
	FK.grp(st, seed)
	for r: Rect2 in cells:
		var q := []
		for p: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			q.append([Vector3(p.x, y, p.y), col, p])
		FK.quad(st, q[0], q[1], q[2], q[3], Vector3.UP if up else Vector3.DOWN)


# ...or as a wall at z (rows are y).
static func _stand(st: SurfaceTool, cells: Array, z: float, sg: float, col: Color, turned := false, seed := 0.3) -> void:
	FK.grp(st, seed)
	for r: Rect2 in cells:
		var q := []
		for p: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			q.append([Vector3(p.x, p.y, z), col, Vector2(p.y, p.x) if turned else p])
		FK.quad(st, q[0], q[1], q[2], q[3], Vector3(0, 0, sg))


# A curved skin of rows x cols: at.call(i, j) -> [place, color, uv]; it looks away from `c`, or toward it.
static func _skin(st: SurfaceTool, rows: int, cols: int, at: Callable, c: Vector3, away: bool, seed := 0.2) -> void:
	FK.grp(st, seed)
	var g := []
	for i in rows + 1:
		var row := []
		for j in cols + 1:
			row.append(at.call(i, j))
		g.append(row)
	for i in rows:
		for j in cols:
			var out: Vector3 = ((g[i][j][0] as Vector3) + g[i + 1][j + 1][0]) * 0.5 - c
			FK.quad(st, g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j], out if away else -out)


# Frames and panels on a face that looks along xf's z, x0 to x1 and y0 to y1, in n bays; each pair in ys is a row of panels. Walnut round
# gilt mouldings; in them raised walnut, or feathered velvet.
static func _bays(k: Dictionary, xf: Transform3D, x0: float, x1: float, n: int, y0: float, y1: float, ys: Array, velvet := false, post := 0.1) -> Array:
	var wd := FK.s(k, "mr_wood")
	var g := FK.s(k, "mr_gilt")
	var each := (x1 - x0 - post) / n
	var plane := func(st: SurfaceTool, a: float, b: float, lo: float, hi: float, z: float, col: Color, up: bool) -> void:
		FK.grp(st, fposmod(a * 0.37 + lo * 0.71 + xf.origin.z * 0.13, 0.99))
		var q := []
		for p: Vector2 in [Vector2(a, lo), Vector2(b, lo), Vector2(b, hi), Vector2(a, hi)]:
			q.append([xf * Vector3(p.x, p.y, z), col, Vector2(p.y - lo, p.x - (a + b) * 0.5) if up else Vector2(p.x, p.y - (lo + hi) * 0.5)])
		FK.quad(st, q[0], q[1], q[2], q[3], xf.basis.z)
	var from := y0
	for e: Array in ys + [[y1, y1]]:
		if float(e[0]) - from > 0.001:
			plane.call(wd, x0, x1, from, e[0], 0.0, WALNUT, false)
		from = e[1]
	var mids := []
	for e: Array in ys:
		for i in n + 1:
			plane.call(wd, x0 + each * i, x0 + each * i + post, e[0], e[1], 0.0, WALNUT, true)
		for i in n:
			var c := Vector3(x0 + post + each * i + (each - post) * 0.5, (float(e[0]) + e[1]) * 0.5, 0.0)
			mids.append(c)
			var at := xf * Transform3D(Basis(), c)
			var left := F.mitred(g, each - post, float(e[1]) - e[0], [[0.0, 0.0, 0.3], [0.004, 0.011, 0.1], [0.016, 0.015, 0.05], [0.027, 0.006, 0.1], [0.031, -0.014, 0.5]], R.GILT, at)
			var z := -0.014
			if not velvet:
				left = F.mitred(wd, left.x, left.y, [[0.0, -0.014, 1.0], [0.014, -0.014, 1.0], [0.018, -0.010, 0.3, true], [0.058, 0.0, 0.8], [0.061, 0.003, 0.3, true]], WALNUT.lightened(0.04), at, 0.4)
				z = 0.003
			plane.call(FK.s(k, "ch_plume") if velvet else wd, c.x - left.x * 0.5, c.x + left.x * 0.5, c.y - left.y * 0.5, c.y + left.y * 0.5, z, W.al(PEACOCK, 0.75) if velvet else WALNUT.lightened(0.07), not velvet)
	return mids


# A feather lying on a face that looks along xf's z, a keel down its middle; lift.call(x, y): how far that face stands out there.
static func _feather(st: SurfaceTool, xf: Transform3D, at: Vector2, dir: Vector2, long: float, wide: float, high: float, col: Color, lift := Callable()) -> void:
	var s := Vector2(-dir.y, dir.x) * wide * 0.5
	var pt := func(q: Vector2, up: float) -> Array: return [xf * Vector3(q.x, q.y, (float(lift.call(q.x, q.y)) if lift.is_valid() else 0.0) + up), col, q]
	var top: Array = pt.call(at + dir * long * 0.6, high)
	var foot: Array = pt.call(at + dir * long * 0.12, high)
	var rim := [at, at + dir * long * 0.3 + s * 0.8, at + dir * long * 0.7 + s, at + dir * long, at + dir * long * 0.7 - s, at + dir * long * 0.3 - s * 0.8].map(func(q: Vector2) -> Array: return pt.call(q, 0.0))
	for sg in 2:   # (each half of it in one shade)
		FK.grp(st, 0.3)
		var e: Array = [rim[0], rim[1], rim[2], rim[3]] if sg == 0 else [rim[0], rim[5], rim[4], rim[3]]
		FK.tri(st, foot, e[0], e[1], xf.basis.z)
		FK.quad(st, foot, e[1], e[2], top, xf.basis.z)
		FK.tri(st, top, e[2], e[3], xf.basis.z)


# The house's crest: a star in a halo between two wings, r from its middle to a wing's tip; lean: how far
# back the halo leans, where the face under it does.
static func _crest(st: SurfaceTool, xf: Transform3D, r: float, lift := Callable(), lean := 0.0, n := 12) -> void:
	var up := func(x: float, y: float) -> float: return float(lift.call(x, y)) if lift.is_valid() else 0.0
	for sg: float in [-1.0, 1.0]:
		for e: Array in [[6, 1.0, 0.001, 0.02], [5, 0.58, 0.014, 0.022]]:   # (the long feathers, the short ones over them)
			for i in int(e[0]):
				var t := float(i) / (int(e[0]) - 1)
				var a := lerpf(-0.02, 1.2, t)
				_feather(st, xf * Transform3D(Basis(), Vector3(0, 0, float(e[2]) * r * 2.5)), Vector2(sg * (0.2 + 0.05 * (1.0 - t)), -0.1 + 0.2 * t) * r, Vector2(cos(a) * sg, sin(a)), lerpf(0.78, 0.36, t) * r * float(e[1]), 0.125 * r, float(e[3]) * r * 2.0, W.al(R.GILT, 0.05), lift)
	var z: float = up.call(0.0, 0.0)
	var at := xf * Transform3D(Basis(Vector3.RIGHT, -lean), Vector3(0, 0, z))
	FK.into(st, at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.004)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.3 * r, -0.05 if lean > 0.0 else 0.0, W.al(R.GILT, 0.05)], [0.3 * r, 0.05 * r + 0.004], [0.265 * r, 0.09 * r + 0.004], [0.23 * r, 0.05 * r + 0.004], [0.23 * r, 0.02 * r + 0.004, W.al(R.GILT, 0.9), true], [0.0, 0.02 * r + 0.004]], n))
	R._star(st, at * Transform3D(Basis(), Vector3(0, 0, 0.021 * r)), 0.2 * r, 0.07 * r, W.al(R.GILT, 0.0))


# Something with one section all along a path of straight lengths over the floor, mitred at its corners: path [Vector2(x, z), ...], sec
# [[out, y, alpha, new group?], ...], `out` to the right of the way it runs. The outside is on the right of the section as traced.
static func _round(st: SurfaceTool, path: Array, sec: Array, col: Color, ends := [true, true], seed := 0.2) -> void:
	var n := path.size()
	var off := []
	for i in n:
		var a: Vector2 = ((path[maxi(i, 1)] as Vector2) - path[maxi(i, 1) - 1]).normalized()
		var b: Vector2 = ((path[mini(i, n - 2) + 1] as Vector2) - path[mini(i, n - 2)]).normalized()
		var na := Vector2(-a.y, a.x)
		var nb := Vector2(-b.y, b.x)
		off.append((na + nb) / (1.0 + na.dot(nb)))
	var at := func(i: int, j: int) -> Vector3:
		var p: Vector2 = (path[i] as Vector2) + (off[i] as Vector2) * float(sec[j][0])
		return Vector3(p.x, sec[j][1], p.y)
	for i in n - 1:
		var d: Vector2 = ((path[i + 1] as Vector2) - path[i]).normalized()
		var side := Vector3(-d.y, 0, d.x)
		FK.grp(st, seed + 0.17 * i)
		var up := 0.0
		for j in sec.size() - 1:
			if j > 0 and sec[j].size() > 3 and sec[j][3]:
				FK.grp(st, seed + 0.17 * i)
			var s := Vector2(sec[j + 1][0] - sec[j][0], sec[j + 1][1] - sec[j][1])
			var q := []
			for e: Array in [[i, j, up], [i + 1, j, up], [i + 1, j + 1, up + s.length()], [i, j + 1, up + s.length()]]:
				var p: Vector3 = at.call(e[0], e[1])
				q.append([p, W.al(col, sec[e[1]][2]), Vector2(Vector2(p.x, p.z).dot(d), e[2])])
			FK.quad(st, q[0], q[1], q[2], q[3], side * s.y + Vector3.UP * -s.x)
			up += s.length()
	if not ends[0] and not ends[1]:
		return
	var poly := PackedVector2Array()
	for p: Array in sec:
		poly.append(Vector2(p[0], p[1]))
	if poly[-1].is_equal_approx(poly[0]):
		poly.remove_at(poly.size() - 1)
	var tris := Geometry2D.triangulate_polygon(poly)
	for e in 2:
		if not ends[e]:
			continue
		var i := 0 if e == 0 else n - 1
		var d: Vector2 = ((path[1] as Vector2) - path[0]) if e == 0 else ((path[n - 1] as Vector2) - path[n - 2])
		FK.grp(st, seed)
		for t in range(0, tris.size(), 3):
			var q := []
			for c in 3:
				q.append([at.call(i, tris[t + c]), W.al(col, 0.6), Vector2(100.0 + poly[tris[t + c]].x, poly[tris[t + c]].y)])
			FK.tri(st, q[0], q[1], q[2], Vector3(d.x, 0, d.y) * (-1.0 if e == 0 else 1.0))


# ---------------------------------------------------------------- the stage

static func _stage_solids() -> Array:
	var out := []
	# the floor, less the star trap, the prompter's box and the two stairwells
	var w0 := WELL_Z - WELL_H
	var w1 := WELL_Z + WELL_H
	for e: Array in [[-11.0, 11.0, -6.0, w0], [-WELL_X, WELL_X, w0, w1], [-11.0, 11.0, w1, -TRAP], [-11.0, 11.0, TRAP, BOX.position.y]]:
		out.append(R._solid(e[0], e[1], UNDER, TOP, e[2], e[3]))
	for sg: float in [-1.0, 1.0]:
		out.append(_sol(sg, TRAP, 11.0, UNDER, TOP, -TRAP, TRAP))
		out.append(_sol(sg, 0.55, 11.0, UNDER, TOP, BOX.position.y, 4.8))
		out.append(_sol(sg, 0.55, 9.0, UNDER, TOP, 4.8, 6.0))
		# the wall toward the pit
		out.append(_sol(sg, 0.55, DOOR[0], 0.0, UNDER, 5.84, 6.0))
		out.append(_sol(sg, DOOR[1], 9.0, 0.0, UNDER, 5.84, 6.0))
		out.append(_sol(sg, DOOR[0], DOOR[1], DOOR[2], UNDER, 5.84, 6.0))
		# the prompter's box: its sides, its legs, the frame round its opening
		out.append(_sol(sg, 0.55, 0.61, 1.3, UNDER, 4.24, 5.84))
		out.append(_sol(sg, 0.555, 0.655, 0.0, 1.3, 4.195, 4.295))
		out.append(_sol(sg, 0.55, 0.65, TOP, 2.9, 5.9, 6.0))
		# a stair: one slope over the steps, from the floor a step before the first
		var pts := []
		for z: float in [WELL_Z - WELL_H, WELL_Z + WELL_H]:
			for p: Vector2 in [Vector2(FOOT_X - 0.3, 0.0), Vector2(10.7, TOP), Vector2(11.0, TOP), Vector2(11.0, 0.0)]:
				pts.append(Vector3(p.x * sg, p.y, z))
		out.append(_hull(pts))
		for z: float in [-1.0, 1.0]:
			var a := WELL_Z + z * WELL_H
			out.append(_sol(sg, 8.98, 11.0, 0.0, UNDER, minf(a, a + z * 0.03), maxf(a, a + z * 0.03)))
			var b := WELL_Z + z * 0.8
			out.append(_sol(sg, 6.88, 10.98, TOP, TOP + 0.9, b - 0.04, b + 0.04))
		out.append(_sol(sg, 6.88, 6.96, TOP, TOP + 0.9, WELL_Z - 0.76, WELL_Z + 0.76))
		for p: Array in POSTS:
			out.append(_sol(sg, p[0] - 0.1, p[0] + 0.1, 0.0, UNDER, p[1] - 0.1, p[1] + 0.1))
			out.append(_sol(sg, p[0] - 0.15, p[0] + 0.15, 0.0, 0.14, p[1] - 0.15, p[1] + 0.15))
			for s: float in [-1.0, 1.0]:
				var b := []
				for z: float in [-0.05, 0.05]:
					for q: Vector2 in [Vector2(0.09, 1.58), Vector2(0.09, 1.72), Vector2(0.71, UNDER), Vector2(0.57, UNDER)]:
						b.append(Vector3((float(p[0]) + q.x * s) * sg, q.y, float(p[1]) + z))
				out.append(_hull(b))
		for x: float in _footlights():
			var b := []
			for e: Array in [[0.13, 0.0, -0.16, 0.12], [0.11, 0.13, -0.01, 0.05]]:
				for sx: float in [-1.0, 1.0]:
					for z: float in [e[2], e[3]]:
						b.append(Vector3(x * sg + float(e[0]) * sx, TOP + float(e[1]), LIGHTS_Z + z))
			out.append(_hull(b))
	out.append(R._solid(-0.55, 0.55, 0.0, BOX_Y, 5.84, 6.0))
	out.append(R._solid(-0.61, 0.61, 1.3, BOX_Y, 4.24, 5.84))
	out.append(R._solid(-0.55, 0.55, BOX_Y, UNDER, 4.24, 4.3))
	out.append(R._solid(-0.6, 0.6, 0.0, 0.7, 6.0, 6.6))
	out.append(R._solid(-0.65, 0.65, 2.8, 2.9, 5.9, 6.0))
	# the hood
	var ring := [0.0, 18.0, 36.7, 63.0, 90.0, 117.0, 143.3, 162.0, 180.0].map(func(a: float) -> float: return deg_to_rad(a))
	for i in ring.size() - 1:
		for j in 3:
			var pts := []
			for a: float in [ring[i], ring[i + 1]]:
				for th: float in [PI * j / 6.0, PI * (j + 1) / 6.0]:
					pts.append(_hood(a, th, false, 0.6))
					pts.append(_hood(a, th, true, 0.4))
			out.append(_hull(pts))
	return out


static func _stage(k: Dictionary) -> void:
	_floor(k)
	_joists(k)
	_star_trap(k)
	_front(k)
	_prompter(k)
	_shell(k)
	for sg: float in [-1.0, 1.0]:
		_stair(k, sg)
		for x: float in _footlights():
			_footlight(k, x * sg)
	_marks(k)


static func _floor(k: Dictionary) -> void:
	var w := Vector2(11.0 - WELL_X, WELL_H * 2.0)
	var holes := [BOX, Rect2(-TRAP, -TRAP, TRAP * 2.0, TRAP * 2.0), Rect2(WELL_X, WELL_Z - WELL_H, w.x, w.y), Rect2(-11.0, WELL_Z - WELL_H, w.x, w.y), Rect2(9.0, 4.8, 2.0, 2.0), Rect2(-11.0, 4.8, 2.0, 2.0)]
	var xs := [-11.0, -9.0, -WELL_X, -0.55, -TRAP, TRAP, 0.55, WELL_X, 9.0, 11.0]
	var zs := [-6.0, WELL_Z - WELL_H, WELL_Z + WELL_H, -TRAP, TRAP, 4.3, 4.8]
	var st := FK.s(k, "ch_stage")
	_lay(st, _cells(xs, zs + [5.88], holes), TOP, true, BOARDS)
	var low := _cells(xs, zs + [REAR], holes)
	_lay(st, low.filter(func(r: Rect2) -> bool: return absf(r.get_center().x) < 9.0), LAID, false, TIMBER.darkened(0.12))
	# what no lamp shines through, in the thick of it; and its edges, which stand against walls and ground
	var ba := FK.s(k, "mr_back")
	_lay(ba, low, 2.39, true, IVORY)
	_lay(ba, low, 2.375, false, IVORY)
	_lay(ba, low.filter(func(r: Rect2) -> bool: return absf(r.get_center().x) > 9.0), UNDER, false, IVORY)
	_stand(ba, [Rect2(-11.0, UNDER, 22.0, TOP - UNDER)], -6.0, -1.0, IVORY)
	for sg: float in [-1.0, 1.0]:
		_stand(ba, [Rect2(9.0 if sg > 0.0 else -11.0, UNDER, 2.0, TOP - UNDER)], 4.8, 1.0, IVORY)
		for e: Array in [[11.0, -6.0, WELL_Z - WELL_H, UNDER], [11.0, WELL_Z + WELL_H, 4.8, UNDER], [9.0, 4.8, 5.88, UNDER], [9.0, REAR, FACE, 0.0]]:
			var x: float = float(e[0]) * sg
			var hi := TOP if float(e[3]) > 0.0 else UNDER
			R._flat(ba, [Vector3(x, e[3], e[1]), Vector3(x, e[3], e[2]), Vector3(x, hi, e[2]), Vector3(x, hi, e[1])], IVORY, Vector3(sg, 0, 0))


# What carries the boards: joists from the back wall to the front one, trimmed round the holes, on two girders on posts.
static func _joists(k: Dictionary) -> void:
	var st := FK.s(k, "mr_wood")
	var along := func(x: float, z0: float, z1: float, seed: float) -> void:
		var h := 0.035
		var c := 0.008
		var y := UNDER + 0.01
		F.run(st, [[-h, LAID + 0.01, 1.0], [-h, y + c, 1.0], [-h + c, y, 0.4, true], [h - c, y, 1.0, true], [h, y + c, 0.4, true], [h, LAID + 0.01, 1.0, true]], z0, z1, TIMBER, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x, 0, 0)), true, seed)
	var w0 := WELL_Z - WELL_H - 0.07
	var w1 := WELL_Z + WELL_H + 0.07
	for sg: float in [-1.0, 1.0]:
		for i in 15:
			var x := (0.34 + 0.6 * i) * sg
			var seed := fposmod(0.31 * i + 0.17 * sg, 0.99)
			if i == 0:
				along.call(x, -5.92, 4.17, seed)
			elif i < 12:
				along.call(x, -5.92, REAR + 0.01, seed)
			else:
				along.call(x, -5.92, w0, seed)
				along.call(x, w1, REAR + 0.01, seed + 0.1)
		for z: float in [w0, w1]:
			_brd(st, sg, 6.95, 8.95, UNDER + 0.01, LAID + 0.01, z - 0.035, z + 0.035, TIMBER)
		_brd(st, sg, 8.9, 8.995, UNDER, LAID + 0.01, -5.995, w0 - 0.03, TIMBER.darkened(0.1), 2)
		_brd(st, sg, 8.9, 8.995, UNDER, LAID + 0.01, w1 + 0.03, REAR + 0.005, TIMBER.darkened(0.1), 2)
		for e: Array in POSTS:
			var c := Vector3(float(e[0]) * sg, 0.0, e[1])
			F.board(FK.s(k, "mr_lustro"), c + Vector3(0, 0.07, 0), Vector3(0.3, 0.14, 0.3), Color(0.47, 0.45, 0.41, 0.1), 0, 0.012, 0.0)
			F.board(st, c + Vector3(0, 1.12, 0), Vector3(0.2, 1.98, 0.2), TIMBER, 1, 0.014, 0.014)
			F.board(st, c + Vector3(0, 2.155, 0), Vector3(0.62, 0.09, 0.21), TIMBER.darkened(0.08), 0, 0.01, 0.0)
			for s: float in [-1.0, 1.0]:   # (a brace each way, and the pins that hold it)
				F.board(st, c + Vector3(s * 0.36, 1.90, 0), Vector3(0.86, 0.1, 0.1), TIMBER.darkened(0.04), 0, 0.008, 0.0, Basis(Vector3.BACK, PI * 0.25 * s))
				for z: float in [-1.0, 1.0]:
					F.screw(FK.s(k, "mr_iron"), c + Vector3(0, 1.62, z * 0.1), Vector3(0, 0, z), 0.018, R.IRON)
	for z: float in [-1.8, 2.4]:
		F.board(st, Vector3(0, (UNDER + LAID + 0.01) * 0.5, z), Vector3(17.8, LAID + 0.01 - UNDER, 0.2), TIMBER.darkened(0.08), 0, 0.01, 0.0)
	F.board(st, Vector3(0, (UNDER + LAID + 0.01) * 0.5, -5.9475), Vector3(17.8, LAID + 0.01 - UNDER, 0.095), TIMBER.darkened(0.1), 0, 0.004, 0.0)
	F.board(st, Vector3(0, UNDER + 0.09, 4.17), Vector3(1.86, 0.16, 0.07), TIMBER, 0, 0.004, 0.0)   # (round the prompter's box)


# The star trap: a square hole lined with walnut, a star of brass and peacock stone inlaid round it, its four leaves hanging under it.
static func _star_trap(k: Dictionary) -> void:
	var wd := FK.s(k, "mr_wood")
	var br := FK.s(k, "mr_brass")
	var lu := FK.s(k, "mr_lustro")
	for i in 4:
		var b := Basis(Vector3.UP, PI * 0.5 * i)
		var half := TRAP + 0.03 if i % 2 == 0 else TRAP
		F.board(wd, b * Vector3(0, (UNDER - 0.012 + TOP) * 0.5 - 0.0005, TRAP + 0.015), Vector3(half * 2.0, TOP - UNDER + 0.011, 0.03), WALNUT, 0, 0.002, 0.0, b)
		if i % 2 == 0:   # (between two joists)
			F.board(wd, b * Vector3(0, UNDER + 0.085, 0.342), Vector3(0.61, 0.15, 0.07), TIMBER, 0, 0.004, 0.0, b)
		R._bar(br, b * Vector3(0, TOP + 0.002, TRAP + 0.011), Vector3.UP, b * Vector3.BACK, Vector3(0.022, (TRAP + (0.022 if i % 2 == 0 else 0.0)) * 2.0, 0.004), R.BRASS)
		# a leaf: three-cornered, on two hinges, hanging straight down
		var y := UNDER - 0.022
		var z := TRAP + 0.018
		var tip := y - 0.265
		FK.grp(wd, 0.2 * i)
		var p := func(x: float, h: float, e: float) -> Array: return [b * Vector3(x, h, z + e), WALNUT.lightened(0.05), Vector2(x, h)]
		for e: float in [-0.01, 0.01]:
			FK.grp(wd, 0.2 * i)
			FK.tri(wd, p.call(-0.255, y, e), p.call(0.255, y, e), p.call(0.0, tip, e), b * Vector3(0, 0, signf(e)))
		for e: Array in [[-0.255, y, 0.255, y, Vector3.UP], [0.255, y, 0.0, tip, Vector3(1, -1, 0)], [0.0, tip, -0.255, y, Vector3(-1, -1, 0)]]:
			FK.grp(wd, 0.2 * i)
			FK.quad(wd, p.call(e[0], e[1], -0.01), p.call(e[2], e[3], -0.01), p.call(e[2], e[3], 0.01), p.call(e[0], e[1], 0.01), b * (e[4] as Vector3))
		for x: float in [-0.13, 0.13]:
			R._bar(br, b * Vector3(x, y - 0.045, z + 0.01), b * Vector3.BACK, b * Vector3.RIGHT, Vector3(0.03, 0.09, 0.008), R.BRASS)
			FK.sweep(br, [b * Vector3(x - 0.03, y + 0.004, z + 0.006), b * Vector3(x + 0.03, y + 0.004, z + 0.006)], [0.009, 0.009], W.al(R.BRASS, 0.1), 6, 0.0, Vector3.UP)
	# the inlay: every ray in two halves, brass and stone; inside it ends at the hole's brass edge
	var e := TRAP + 0.022
	for i in 8:
		var a := TAU * i / 8.0
		var tip := Vector2.from_angle(a) * (0.98 if i % 2 == 0 else 0.74)
		var root := Vector2.from_angle(a) * (e if i % 2 == 0 else e * sqrt(2.0))
		for sg: float in [-1.0, 1.0]:
			var v := Vector2.from_angle(a + sg * PI / 8.0)
			var q := [root, tip, v * 0.47, v * (e / maxf(absf(v.x), absf(v.y)))]
			R._flat(br if sg > 0.0 else lu, q.map(func(p: Vector2) -> Vector3: return Vector3(p.x, TOP + 0.002, p.y)), W.al(R.BRASS, 0.15) if sg > 0.0 else PEACOCK, Vector3.UP, 0.1 * i)
	for r: Array in [[1.03, 1.055], [1.09, 1.1]]:
		FK.grp(br, 0.3)
		for i in 96:
			var q := []
			for p: Array in [[i, r[0]], [i + 1, r[0]], [i + 1, r[1]], [i, r[1]]]:
				var v := Vector2.from_angle(TAU * float(p[0]) / 96.0) * float(p[1])
				q.append([Vector3(v.x, TOP + 0.002, v.y), W.al(R.BRASS, 0.2), v])
			FK.quad(br, q[0], q[1], q[2], q[3], Vector3.UP)


# The wall between the pit and the trap room: walnut and gilt to the south, boards to the north, two doorways; the stage's edge on it.
static func _front(k: Dictionary) -> void:
	var wd := FK.s(k, "mr_wood")
	var g := FK.s(k, "mr_gilt")
	var lu := FK.s(k, "mr_lustro")
	var doors := [Rect2(-DOOR[1], -1.0, DOOR[1] - DOOR[0], 1.0 + DOOR[2]), Rect2(DOOR[0], -1.0, DOOR[1] - DOOR[0], 1.0 + DOOR[2])]
	var xs := [-9.0, -DOOR[1], -DOOR[0], -0.55, 0.55, DOOR[0], DOOR[1], 9.0]
	_stand(FK.s(k, "ch_boards"), _cells(xs, [0.0, BOX_Y, DOOR[2], LAID + 0.01], doors + [Rect2(-0.55, BOX_Y, 1.1, 2.0)]), REAR, -1.0, W.al(TIMBER.darkened(0.12), 0.2))
	var xf := Transform3D(Basis(), Vector3(0, 0, FACE))
	var skirt := [[0.0, 0.0, 0.55], [0.034, 0.0, 0.55], [0.034, 0.12, 0.55], [0.024, 0.135, 0.55, true], [0.0, 0.14, 0.55]]
	var bead := [[0.0, 0.14, 0.15], [0.014, 0.144, 0.05], [0.014, 0.158, 0.05], [0.0, 0.165, 0.15]]
	for sg: float in [-1.0, 1.0]:
		for e: Array in [[0.65, 3.58, 4], [5.42, 8.998, 5]]:
			var a := minf(float(e[0]) * sg, float(e[1]) * sg)
			var b := maxf(float(e[0]) * sg, float(e[1]) * sg)
			_bays(k, xf, a, b, e[2], 0.14, 2.17, [[0.25, 0.74], [0.84, 2.07]])
			F.run(lu, skirt, a, b, NIGHT, xf)
			F.run(g, bead, a, b, R.GILT, xf)
			var each := (b - a - 0.1) / int(e[2])
			for i in int(e[2]):
				var c := Vector3(a + 0.05 + each * (i + 0.5), 0.495, FACE + 0.003)
				R._star(g, Transform3D(Basis(), c), 0.11, 0.02, R.GILT)
				if i % 2 == 0 if int(e[2]) == 5 else i in [1, 2]:
					_crest(g, Transform3D(Basis(), Vector3(c.x, 1.5, FACE + 0.003)), 0.2)
		# a doorway: one frame through the wall, a gilt line in its face; the strip over it
		var gap := Rect2(minf(DOOR[0] * sg, DOOR[1] * sg), 0.0, DOOR[1] - DOOR[0], DOOR[2])
		W._frame(wd, gap, [[-0.12, FACE, 1.0], [-0.12, 5.978, 0.5], [-0.11, 5.988, 0.4], [-0.02, 5.988, 1.0], [-0.012, 5.98, 0.4, true], [0.0, 5.975, 0.5], [0.0, 5.84, 1.0, true], [-0.008, 5.83, 0.4, true], [-0.09, 5.83, 1.0], [-0.1, 5.84, 0.4, true], [-0.1, REAR, 1.0, true]], WALNUT_DARK)
		W._frame(g, gap, [[-0.08, 5.987, 0.2], [-0.074, 5.996, 0.05], [-0.058, 5.996, 0.05], [-0.052, 5.987, 0.2]], R.GILT)
		_stand(wd, [Rect2(gap.position.x - 0.12, 2.12, gap.size.x + 0.24, 0.05)], FACE, 1.0, WALNUT)
		# the stage's edge: a gilt moulding, a walnut lip over it
		var x0 := minf(0.6 * sg, 8.998 * sg)
		var x1 := maxf(0.6 * sg, 8.998 * sg)
		F.run(g, [[FACE - 0.002, 2.165, 0.3], [FACE + 0.008, 2.166, 0.1], [FACE + 0.012, 2.18, 0.05], [FACE + 0.006, 2.19, 0.6], [FACE + 0.016, 2.2, 0.1], [FACE + 0.036, 2.222, 0.02], [FACE + 0.04, 2.24, 0.05], [FACE + 0.03, 2.25, 0.3], [FACE - 0.002, 2.25, 0.4]], x0, x1, R.GILT)
		F.run(wd, [[FACE - 0.002, 2.249, 1.0], [5.985, 2.249, 0.5], [5.997, 2.262, 0.4], [6.0, 2.28, 0.8], [6.0, 2.345, 0.8], [5.992, 2.375, 0.4], [5.972, 2.394, 0.3], [5.945, TOP, 0.5], [5.88, TOP, 1.0]], x0, x1, WALNUT_DARK)
		for e: Array in [[0.61, DOOR[0] - 0.1], [DOOR[1] + 0.1, 8.998]]:   # (behind it, a plain skirting)
			F.run(wd, [[0.0, 0.0, 1.0], [0.018, 0.0, 1.0], [0.018, 0.1, 1.0], [0.008, 0.115, 0.4, true], [0.0, 0.115, 0.6]], minf(-float(e[0]) * sg, -float(e[1]) * sg), maxf(-float(e[0]) * sg, -float(e[1]) * sg), TIMBER.darkened(0.2), Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, REAR)))
	# under the prompter's opening
	_stand(wd, [Rect2(-0.65, 0.0, 1.3, 0.72)], FACE, 1.0, WALNUT)
	_bays(k, xf, -0.65, 0.65, 1, 0.72, 1.33, [[0.8, 1.27]], true)
	_crest(g, Transform3D(Basis(), Vector3(0, 0.99, FACE - 0.012)), 0.3)


# The prompter's box: quilted felt inside, boards outside, on two legs; the step to it from the pit.
static func _prompter(k: Dictionary) -> void:
	var wd := FK.s(k, "mr_wood")
	var fe := FK.s(k, "ch_quilt")
	var bo := FK.s(k, "ch_boards")
	var br := FK.s(k, "mr_brass")
	var g := FK.s(k, "mr_gilt")
	var z0 := BOX.position.y
	var bare := W.al(TIMBER.darkened(0.05), 0.2)
	_stand(fe, [Rect2(-0.55, BOX_Y, 1.1, 2.34 - BOX_Y)], z0, 1.0, PEACOCK)
	_stand(wd, [Rect2(-0.55, 2.34, 1.1, TOP - 2.34)], z0, 1.0, WALNUT)
	_lay(FK.s(k, "ch_carpet"), [Rect2(-0.55, z0, 1.1, 5.93 - z0)], BOX_Y, true, W.al(PEACOCK, 0.8))
	for sg: float in [-1.0, 1.0]:
		var x := 0.55 * sg
		var xf := x - 0.0025 * sg   # (the felt in front of the gilt at its end, not in one plane with it)
		R._flat(fe, [Vector3(xf, BOX_Y, z0), Vector3(xf, BOX_Y, 5.9), Vector3(xf, 2.34, 5.9), Vector3(xf, 2.34, z0)], PEACOCK, Vector3(-sg, 0, 0))
		R._flat(wd, [Vector3(x, 2.34, z0), Vector3(x, 2.34, 5.9), Vector3(x, TOP, 5.9), Vector3(x, TOP, z0)], WALNUT, Vector3(-sg, 0, 0))
		x = 0.61 * sg
		R._flat(bo, [Vector3(x, 1.3, 4.24), Vector3(x, 1.3, REAR), Vector3(x, LAID + 0.01, REAR), Vector3(x, LAID + 0.01, 4.24)], bare, Vector3(sg, 0, 0))
		_brd(wd, sg, 0.555, 0.655, 0.0, UNDER + 0.02, 4.195, 4.295, TIMBER, 1, 0.008)
		_brd(wd, sg, 0.42, 0.52, 1.2, 1.305, 4.2, REAR + 0.01, TIMBER.darkened(0.06), 2, 0.006)
		R._bar(br, Vector3(0.569 * sg, TOP + 0.002, (z0 + 5.22) * 0.5), Vector3.UP, Vector3.RIGHT, Vector3(0.038, 5.22 - z0, 0.004), R.BRASS)
	_stand(bo, [Rect2(-0.61, 1.3, 1.22, LAID + 0.01 - 1.3)], 4.24, -1.0, bare)
	_lay(bo, [Rect2(-0.61, 4.24, 1.22, REAR - 4.24)], 1.3, false, bare)
	R._bar(br, Vector3(0, TOP + 0.002, z0 - 0.019), Vector3.UP, Vector3.BACK, Vector3(0.038, 1.176, 0.004), R.BRASS)
	# the sill toward the pit
	F.run(wd, [[FACE - 0.002, 1.325, 1.0], [5.985, 1.33, 0.5], [6.004, 1.345, 0.4], [6.006, 1.385, 0.5], [5.996, BOX_Y + 0.002, 0.3], [5.93, BOX_Y + 0.002, 1.0], [5.93, BOX_Y - 0.01, 1.0, true]], -0.65, 0.65, WALNUT_DARK)
	# the step: a carpeted top, gilt under its edge, a panel in front and at each side
	F.board(FK.s(k, "mr_lustro"), Vector3(0, 0.05, 6.2825), Vector3(1.196, 0.1, 0.627), W.al(NIGHT, 0.55), 0, 0.008, 0.0)
	F.board(wd, Vector3(0, 0.365, 6.2675), Vector3(1.13, 0.55, 0.597), WALNUT, 0, 0.004, 0.0)
	F.board(wd, Vector3(0, 0.664, 6.2775), Vector3(1.2, 0.068, 0.645), WALNUT_DARK, 0, 0.012, 0.0)
	_lay(FK.s(k, "ch_carpet"), [Rect2(-0.545, 6.02, 1.09, 0.53)], 0.7, true, W.al(PEACOCK, 0.8))
	for e: Array in [[0.0, 6.566, 1.13], [PI * 0.5, 0.565, 0.56], [-PI * 0.5, 0.565, 0.56]]:
		var b := Basis(Vector3.UP, e[0])
		var at := Vector3(0, 0, e[1]) if e[0] == 0.0 else Vector3(signf(e[0]) * float(e[1]), 0, 6.28)
		var w: float = e[2]
		F.run(g, [[-0.001, 0.606, 0.3], [0.012, 0.61, 0.05], [0.02, 0.624, 0.05], [0.02, 0.632, 0.2], [-0.001, 0.632, 0.3]], -w * 0.5, w * 0.5, R.GILT, Transform3D(b, at))
		var pf := Transform3D(b, at + Vector3(0, 0.355, 0))
		F.mitred(g, w - 0.14, 0.36, [[0.0, 0.0, 0.3], [0.004, 0.01, 0.1], [0.016, 0.012, 0.05], [0.024, 0.0, 0.2]], R.GILT, pf)
		if e[0] == 0.0:
			_crest(g, Transform3D(b, at + Vector3(0, 0.335, 0.0)), 0.24)
		else:
			R._star(g, pf, 0.09, 0.016, R.GILT)


# A place on the prompter's hood: a (0 at its east foot, PI at its west one) goes round it, th from the opening toward the pit (0) over
# to its rim (PI / 2) above the stage; b: 0 between two of its ribs, 1 on one.
static func _hood(a: float, th: float, inner: bool, b: float) -> Vector3:
	var c := cos(a)
	var s := sin(a)
	var o := Vector2(0.55, 0.4) if inner else Vector2(0.65, 0.5)
	var r0 := minf(o.x / maxf(absf(c), 0.0001), o.y / maxf(s, 0.0001))
	var r1 := 1.0 / sqrt(c * c / (0.86 * 0.86) + s * s / (0.95 * 0.95)) - (0.045 if inner else 0.0)
	var z0 := 5.9 if inner else 5.96
	var dr := r1 - r0
	var dz := z0 - 5.2
	var n := Vector2(dz * sin(th), dr * cos(th)).normalized() * (0.02 if inner else 0.04) * b * pow(maxf(sin(th), 0.0), 0.6)
	var r := r0 + dr * sin(th) + n.x
	return Vector3(c * r, TOP + s * r, z0 - dz * (1.0 - cos(th)) + n.y)


const LOBES := 13

# The hood itself, a scallop shell: gilt toward the house, mother of pearl toward the stage, a rolled rim, a lamp in it.
static func _shell(k: Dictionary) -> void:
	var g := FK.s(k, "mr_gilt")
	var lu := FK.s(k, "mr_lustro")
	var a0 := -0.03
	var each := (PI - a0 * 2.0) / LOBES
	var rib := func(f: float) -> float: return pow(maxf(sin(PI * f), 0.0), 0.6)
	var c := Vector3(0, TOP + 0.1, 5.12)
	# (a column on each corner of the opening, or the skin would cut it)
	var on := func(l: float, step: float, corner: float) -> float:
		var a := a0 + each * l
		for e: float in [corner, PI - corner]:
			if absf(a - e) <= each * step * 0.5:
				return e
		return a
	for l in LOBES:
		_skin(g, 8, 6, func(i: int, j: int) -> Array:
			var b: float = rib.call(j / 6.0)
			var p := _hood(on.call(l + j / 6.0, 1.0 / 6.0, atan2(0.5, 0.65)), PI * 0.5 * i / 8.0, false, b)
			return [p, Color(R.GILT.r, R.GILT.g, R.GILT.b, 0.9).darkened(0.35).lerp(W.al(R.GILT, 0.0), b), Vector2(each * j / 6.0, i * 0.1)], c, true, 0.07 * l)
		_skin(lu, 6, 4, func(i: int, j: int) -> Array:
			var b: float = rib.call(j / 4.0)
			var t := i / 6.0
			var p := _hood(on.call(l + j / 4.0, 0.25, atan2(0.4, 0.55)), PI * 0.5 * t, true, b)
			return [p, W.al(PEACOCK_LIGHT.lightened(0.25).lerp(PEARL, smoothstep(0.0, 0.75, t)).darkened(0.16 * (1.0 - b)), 0.05), Vector2(p.x, p.y)], c, false, 0.07 * l)
	var pts := []
	var radii := []
	for j in LOBES * 5 + 1:
		var a := a0 + each * j / 5.0
		var b: float = rib.call(fposmod(j / 5.0, 1.0))
		var p := _hood(a, PI * 0.5, false, b)
		var q := _hood(a, PI * 0.5, true, b)
		pts.append((p + q) * 0.5)
		radii.append(p.distance_to(q) * 0.5 + 0.008)
	FK.sweep(g, pts, radii, W.al(R.GILT, 0.05), 7, 0.3, Vector3.BACK)
	# the frame round its opening, from the sill up
	FK.into(g, Transform3D(Basis(), Vector3(0, BOX_Y, 0)), func(t: SurfaceTool) -> void:
		W._frame(t, Rect2(-0.55, 0.0, 1.1, 1.4), [[-0.1, 5.93, 0.4], [-0.1, 5.988, 0.2], [-0.088, 6.004, 0.05], [-0.064, 6.004, 0.05], [-0.054, 5.986, 0.6, true], [-0.03, 5.986, 0.6], [-0.022, 6.0, 0.05, true], [-0.006, 6.0, 0.05], [0.0, 5.99, 0.1], [0.0, 5.895, 0.3, true], [-0.035, 5.907, 0.5, true]], R.GILT))
	# the crest over it, lying on the ribs
	var y0 := 3.005
	_crest(g, Transform3D(Basis(), Vector3(0, y0, 0)), 0.42, func(x: float, y: float) -> float:
		var v := Vector2(x, y0 + y - TOP)
		var a := v.angle()
		var from := _hood(a, 0.0, false, 0.0)
		var to := _hood(a, PI * 0.5, false, 0.0)
		var r0 := Vector2(from.x, from.y - TOP).length()
		var r1 := Vector2(to.x, to.y - TOP).length()
		return _hood(a, asin(clampf((v.length() - r0) / (r1 - r0), 0.0, 1.0)), false, 1.0).z + 0.004, 0.3, 24)
	# a lamp for whoever reads along: a brass shade under the shell's top
	var at := Vector3(0, 3.215, 5.4)
	var br := FK.s(k, "mr_brass")
	FK.sweep(br, [at + Vector3(0, 0.02, 0), at + Vector3(0, 0.11, 0.0)], [0.007, 0.007], W.al(R.BRASS, 0.1), 6)
	FK.into(br, Transform3D(Basis(), at), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.066, -0.028, W.al(R.BRASS, 0.05)], [0.072, -0.03], [0.05, 0.012], [0.018, 0.03], [0.0, 0.032]], 14)
		FK.turn(t, [[0.0, 0.02, W.al(R.BRASS, 0.05)], [0.044, 0.006], [0.066, -0.028]], 14))
	FK.into(FK.s(k, "w_lit"), Transform3D(Basis(), at + Vector3(0, -0.018, 0)), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(0.026, 0.03, 0.026), GLOW, 6, 10))


# ---------------------------------------------------------------- its lights and stairs

const LIGHTS_Z := 5.8

# How far from the middle they stand: eight on each side, none before the prompter.
static func _footlights() -> Array:
	return range(8).map(func(i: int) -> float: return 1.45 + 1.015 * i)


# A footlight: a brass scallop standing on its hinge, its back to the house, a flame before it.
static func _footlight(k: Dictionary, x: float) -> void:
	var br := FK.s(k, "mr_brass")
	var o := Vector3(x, TOP, LIGHTS_Z)
	var at := func(v: float, a: float, inner: bool) -> Vector3:
		var rib := absf(cos(a * 8.4))   # (seven ribs, and as many lobes on the rim)
		var r := lerpf(0.018, 0.13, v) * (1.0 + 0.085 * rib * v * v)
		var z := 0.012 + 0.034 * sin(v * 2.5) - 0.05 * v * v + 0.009 * rib * v
		return o + Vector3(sin(a) * r, 0.016 + cos(a) * r, z - (0.004 if inner else 0.0))
	F.board(br, o + Vector3(0, 0.006, 0.004), Vector3(0.17, 0.012, 0.1), R.BRASS, 0, 0.003, 0.0)
	F.board(br, o + Vector3(0, 0.02, 0.02), Vector3(0.07, 0.02, 0.026), R.BRASS, 0, 0.004, 0.0)   # (the hinge)
	for inner: bool in [false, true]:
		_skin(br, 3, 28, func(i: int, j: int) -> Array:
			var a := lerpf(-1.309, 1.309, j / 28.0)
			return [at.call(i / 3.0, a, inner), W.al(R.BRASS, 0.0 if inner else 0.7 * (1.0 - absf(cos(a * 8.4)))), Vector2(a * 0.1, i * 0.03)], o + Vector3(0, 0.05, -0.2), not inner)
	var rim := []   # (up one end, along the top, down the other: how thick it is)
	for i in 4:
		rim.append(Vector2(i / 3.0, -1.309))
	for j in range(1, 29):
		rim.append(Vector2(1.0, lerpf(-1.309, 1.309, j / 28.0)))
	for i in range(2, -1, -1):
		rim.append(Vector2(i / 3.0, 1.309))
	FK.grp(br, 0.2)
	for i in rim.size() - 1:
		var q := []
		for e: Array in [[rim[i], false], [rim[i + 1], false], [rim[i + 1], true], [rim[i], true]]:
			q.append([at.call(e[0].x, e[0].y, e[1]), W.al(R.BRASS, 0.0), Vector2(e[0].y * 0.1, e[0].x * 0.1)])
		var a: float = (rim[i].y + rim[i + 1].y) * 0.5
		FK.quad(br, q[0], q[1], q[2], q[3], Vector3(-0.3, -1, 0) if i < 3 else (Vector3(sin(a), cos(a), 0) if i < 31 else Vector3(0.3, -1, 0)))
	FK.into(FK.s(k, "w_lit"), Transform3D(Basis(), o + Vector3(0, 0.06, -0.018)), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(0.024, 0.046, 0.024), GLOW, 5, 8))


# A stair up from the trap room into the wings, rising away from the middle, and the rail round its well.
static func _stair(k: Dictionary, sg: float) -> void:
	var wd := FK.s(k, "mr_wood")
	var br := FK.s(k, "mr_brass")
	var bo := FK.s(k, "ch_boards")
	var ba := FK.s(k, "mr_back")
	var oak := Color(0.46, 0.31, 0.19, 1.0)
	var bare := W.al(TIMBER.darkened(0.1), 0.2)
	var hw := WELL_H - 0.002
	for i in 12:
		var x := FOOT_X + 0.3 * i
		var y := 0.2 * (i + 1)
		var xr := (x + 0.025) * sg
		R._flat(wd, [Vector3(xr, y - 0.21, WELL_Z - 0.705), Vector3(xr, y - 0.21, WELL_Z + 0.705), Vector3(xr, y - 0.035, WELL_Z + 0.705), Vector3(xr, y - 0.035, WELL_Z - 0.705)], WALNUT_DARK, Vector3(-sg, 0, 0), fposmod(0.29 * i, 0.99))
		var wide := 0.335 if i < 11 else 0.3   # (in under the next riser)
		F.board(wd, Vector3((x + wide * 0.5) * sg, y - 0.02, WELL_Z), Vector3(wide, 0.04, hw * 2.0), oak, 2, 0.005, 0.0, Basis(), fposmod(0.41 * i + 0.2 * sg, 0.99))
		R._bar(br, Vector3((x + 0.026) * sg, y + 0.0015, WELL_Z), Vector3.UP, Vector3.RIGHT, Vector3(0.03, hw * 2.0 - 0.06, 0.003), R.BRASS)
		if i < 6:   # (its flanks, as far as the trap room goes)
			var x1 := x + 0.325 if i < 5 else 8.985
			for z: float in [-1.0, 1.0]:
				var zz := WELL_Z + z * 0.705
				R._flat(bo, [Vector3(xr, 0, zz), Vector3(x1 * sg, 0, zz), Vector3(x1 * sg, y - 0.035, zz), Vector3(xr, y - 0.035, zz)], bare, Vector3(0, 0, z))
	for z: float in [-1.0, 1.0]:
		# a string board under the steps' ends, a skirting under it
		var along := Vector2(3.0, 2.0).normalized()
		F.board(wd, Vector3(8.2 * sg, 0.43, WELL_Z + z * 0.7075), Vector3(1.72, 0.13, 0.013), TIMBER.darkened(0.2), 0, 0.003, 0.0, Basis(Vector3.BACK, along.angle() * sg))
		# the well's walls, where there is ground beside it; toward the room, their ends
		var zi := WELL_Z + z * WELL_H
		var zo := WELL_Z + z * (WELL_H + 0.03)
		for e: Array in [[0.0, 1.4, Color(0.07, 0.2, 0.21, 0.8)], [1.4, 1.48, Color(0.62, 0.47, 0.2, 0.9)], [1.48, 2.396, Color(0.68, 0.655, 0.58, 0.85)]]:   # (painted as backstage is)
			R._flat(FK.s(k, "ch_brick"), [Vector3(8.98 * sg, e[0], zi), Vector3(10.998 * sg, e[0], zi), Vector3(10.998 * sg, e[1], zi), Vector3(8.98 * sg, e[1], zi)], e[2], Vector3(0, 0, -z))
		R._flat(ba, [Vector3(8.98 * sg, 0, zo), Vector3(10.998 * sg, 0, zo), Vector3(10.998 * sg, 2.396, zo), Vector3(8.98 * sg, 2.396, zo)], IVORY, Vector3(0, 0, z))
		_brd(wd, sg, 8.955, 8.982, 0.0, UNDER + 0.05, minf(zi - z * 0.004, zo + z * 0.02), maxf(zi - z * 0.004, zo + z * 0.02), WALNUT_DARK, 1, 0.003)
		# the edge of the hole, and brass on it
		_brd(wd, sg, 6.97, 8.98, UNDER - 0.004, 2.3995, minf(zi, zo), maxf(zi, zo), WALNUT, 0, 0.002)
		R._bar(br, Vector3(8.98 * sg, TOP + 0.002, zi + z * 0.0175), Vector3.UP, Vector3.BACK, Vector3(0.035, 3.99, 0.004), R.BRASS)
	_brd(wd, sg, 6.97, WELL_X, UNDER - 0.004, 2.3995, WELL_Z - WELL_H, WELL_Z + WELL_H, WALNUT, 2, 0.002)
	R._bar(br, Vector3(6.9825 * sg, TOP + 0.002, WELL_Z), Vector3.UP, Vector3.RIGHT, Vector3(0.035, WELL_H * 2.0 + 0.07, 0.004), R.BRASS)
	R._flat(ba, [Vector3(10.998 * sg, 0, WELL_Z - 0.75), Vector3(10.998 * sg, 0, WELL_Z + 0.75), Vector3(10.998 * sg, 2.37, WELL_Z + 0.75), Vector3(10.998 * sg, 2.37, WELL_Z - 0.75)], IVORY, Vector3(sg, 0, 0))
	# the rail, and a post at each end and corner
	for z: float in [-0.8, 0.8]:
		_rail(k, Vector3(6.96 * sg, TOP, WELL_Z + z), Vector3(10.9 * sg, TOP, WELL_Z + z))
		for x: float in [6.92, 10.935]:
			_newel(k, Vector3(x * sg, TOP, WELL_Z + z))
	_rail(k, Vector3(6.92 * sg, TOP, WELL_Z - 0.76), Vector3(6.92 * sg, TOP, WELL_Z + 0.76))


# A rail on the floor from a to b: walnut above and below, turned brass between.
static func _rail(k: Dictionary, a: Vector3, b: Vector3) -> void:
	var wd := FK.s(k, "mr_wood")
	var long := a.distance_to(b)
	var d := (b - a) / long
	var xf := Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)), a)
	F.run(wd, [[0.026, 0.838, 0.8], [0.036, 0.855, 0.5], [0.036, 0.88, 0.6], [0.022, 0.9, 0.4], [-0.022, 0.9, 0.4], [-0.036, 0.88, 0.6], [-0.036, 0.855, 0.5], [-0.026, 0.838, 0.8], [0.026, 0.838, 0.8, true]], 0.0, long, WALNUT, xf)
	F.run(wd, [[0.026, 0.05, 1.0], [0.026, 0.088, 0.5], [0.018, 0.098, 0.4], [-0.018, 0.098, 0.4], [-0.026, 0.088, 0.5], [-0.026, 0.05, 1.0], [0.026, 0.05, 1.0, true]], 0.0, long, WALNUT_DARK, xf)
	var n := maxi(roundi(long / 0.165), 2)
	for i in n:
		FK.into(FK.s(k, "mr_brass"), xf * Transform3D(Basis(), Vector3(long * (i + 0.5) / n, 0.096, 0)), func(s: SurfaceTool) -> void:
			FK.turn(s, [[0.016, 0.0, W.al(R.BRASS, 0.1)], [0.0075, 0.03], [0.0075, 0.3], [0.0165, 0.37], [0.0075, 0.44], [0.0075, 0.745]], 6))


static func _newel(k: Dictionary, at: Vector3) -> void:
	var wd := FK.s(k, "mr_wood")
	F.board(wd, at + Vector3(0, 0.46, 0), Vector3(0.085, 0.92, 0.085), WALNUT, 1, 0.006, 0.0)
	F.board(wd, at + Vector3(0, 0.05, 0), Vector3(0.11, 0.1, 0.11), WALNUT_DARK, 1, 0.008, 0.0)
	FK.into(FK.s(k, "mr_brass"), Transform3D(Basis(), at + Vector3(0, 0.918, 0)), func(s: SurfaceTool) -> void:
		FK.turn(s, [[0.05, 0.0, W.al(R.BRASS, 0.15)], [0.05, 0.012], [0.02, 0.022], [0.034, 0.045], [0.036, 0.062], [0.026, 0.082], [0.0, 0.092]], 12))


# What six thousand years of rehearsals leave on a floor: chalk, tape, a brass plate, sockets for lamps.
static func _marks(k: Dictionary) -> void:
	var ch := FK.s(k, "mr_plaster")
	var tp := FK.s(k, "mr_paint")
	var br := FK.s(k, "mr_brass")
	var y := TOP + 0.002
	var sheet := func(st: SurfaceTool, c: Vector2, w: float, d: float, turn: float, col: Color) -> void:
		R._flat(st, [Vector2(-w, -d), Vector2(w, -d), Vector2(w, d), Vector2(-w, d)].map(func(p: Vector2) -> Vector3:
			var q := c + (p * 0.5).rotated(turn)
			return Vector3(q.x, y, q.y)), col, Vector3.UP, 0.4)
	# where the choir stands: two rows in chalk round the conductor, a voice to each quarter of the back one
	var mid := Vector2(0, 5.2)
	for e: Array in [[3.2, 16, 1.05], [6.7, 28, 0.92]]:
		var r: float = e[0]
		for i in int(e[1]):
			var a0: float = lerpf(-float(e[2]), e[2], (i + 0.14) / float(e[1]))
			var a1: float = lerpf(-float(e[2]), e[2], (i + 0.86) / float(e[1]))
			FK.grp(ch, 0.1)
			for s in 2:
				var q := []
				for p: Array in [[s, -0.012], [s + 1, -0.012], [s + 1, 0.012], [s, 0.012]]:
					var a := lerpf(a0, a1, float(p[0]) * 0.5)
					var v := mid + Vector2(sin(a), -cos(a)) * (r + float(p[1]))
					q.append([Vector3(v.x, y, v.y), CHALK, v])
				FK.quad(ch, q[0], q[1], q[2], q[3], Vector3.UP)
	for i in 4:
		var a: float = [-0.72, -0.27, 0.27, 0.72][i]
		var v := mid + Vector2(sin(a), -cos(a)) * 6.98
		W.word(ch, ["SOPRANOS", "ALTOS", "TENORS", "BASSES"][i], Transform3D(Basis(Vector3.UP, -a) * LIE, Vector3(v.x, y, v.y)), Vector3.ZERO, 0.15, CHALK)
	W.word(ch, "BACK IN TEN", Transform3D(LIE, Vector3(0, y, 3.72)), Vector3.ZERO, 0.17, CHALK)
	# tape: a cross for each soloist, the corners of a cloud that stands somewhere else today
	var yellow := Color(0.86, 0.70, 0.30, 1.0)
	for i in 7:
		var a := lerpf(-0.9, 0.9, i / 6.0)
		var c := mid + Vector2(sin(a), -cos(a)) * 3.5
		var col: Color = [yellow, PEACOCK_LIGHT.lightened(0.15), CHALK][i % 3]
		var t := a + PI * 0.25 + 0.06 * sin(i * 5.0)
		sheet.call(tp, c, 0.24, 0.036, t, col)
		for s: float in [-1.0, 1.0]:
			sheet.call(tp, c + Vector2(0, s * 0.069).rotated(t), 0.036, 0.102, t, col)
	for e: Array in [[-6.0, -2.2, 1.0, 1.0], [-3.4, -2.2, -1.0, 1.0], [6.0, -2.2, -1.0, 1.0], [3.4, -2.2, 1.0, 1.0], [-6.0, -0.9, 1.0, -1.0], [6.0, -0.9, -1.0, -1.0]]:
		var c := Vector2(e[0], e[1])
		sheet.call(tp, c + Vector2(float(e[2]) * 0.12, 0), 0.24, 0.036, 0.0, yellow)
		sheet.call(tp, c + Vector2(0, float(e[3]) * 0.102), 0.036, 0.168, 0.0, yellow)
	# the plate by the trap
	F.board(br, Vector3(0, TOP + 0.001, 1.32), Vector3(0.66, 0.007, 0.13), W.al(R.BRASS, 0.3), 0, 0.002, 0.0)
	W.word(tp, "MIND THE STAR", Transform3D(LIE, Vector3(0, TOP + 0.0055, 1.32)), Vector3.ZERO, 0.052, Color(0.10, 0.075, 0.05, 1.0), 0.52)
	for sg: float in [-1.0, 1.0]:
		F.screw(br, Vector3(sg * 0.305, TOP + 0.0045, 1.32), Vector3.UP, 0.009, R.BRASS, sg)
	# sockets: two lids in a brass frame, a finger hole in each
	for e: Array in [[-6.6, 4.5], [6.6, 4.5], [-8.6, 0.6], [8.6, 0.6], [-6.4, -5.2], [6.4, -5.2]]:
		var c := Vector3(e[0], TOP, e[1])
		var xf := Transform3D(LIE, c)
		F.mitred(br, 0.3, 0.2, [[0.0, 0.0, 0.3], [0.004, 0.006, 0.05], [0.022, 0.006, 0.05], [0.026, 0.003, 0.4]], R.BRASS, xf)
		for sg: float in [-1.0, 1.0]:
			F.board(br, c + Vector3(sg * 0.0625, 0.0, 0), Vector3(0.121, 0.009, 0.146), W.al(R.BRASS.darkened(0.12), 0.4), 0, 0.0015, 0.0)
			FK.into(FK.s(k, "mr_iron"), Transform3D(Basis(), c + Vector3(sg * 0.03, 0.0046, 0)), func(t: SurfaceTool) -> void: FK.disc(t, 0.011, 0.0, R.IRON, 10))


# ---------------------------------------------------------------- the pit

const PIT_X := 9.0
const PIT_Z := 2.5
const PIT_N := -2.54                     # its walls run on this far, in under the stage's edge
const RAIL_N := -1.85                    # its rail ends here, against the organ's cases
const HOUSE := 1.6                       # the house's floor


static func _pit_solids() -> Array:
	var out := [R._solid(-PIT_X, PIT_X, 0.0, HOUSE, PIT_Z - 0.1, PIT_Z), R._solid(-PIT_X, PIT_X, HOUSE, HOUSE + 0.85, PIT_Z - 0.075, PIT_Z + 0.075)]
	for sg: float in [-1.0, 1.0]:
		out.append(_sol(sg, PIT_X - 0.1, PIT_X, 0.0, HOUSE, -PIT_Z, PIT_Z))
		out.append(_sol(sg, PIT_X - 0.075, PIT_X + 0.075, HOUSE, HOUSE + 0.85, RAIL_N, PIT_Z + 0.075))
	return out


static func _pit(k: Dictionary) -> void:
	var wd := FK.s(k, "mr_wood")
	var g := FK.s(k, "mr_gilt")
	var lu := FK.s(k, "mr_lustro")
	var ba := FK.s(k, "mr_back")
	var walls := [Vector2(-PIT_X, PIT_N), Vector2(-PIT_X, PIT_Z), Vector2(PIT_X, PIT_Z), Vector2(PIT_X, PIT_N)]
	var line := [Vector2(-PIT_X, RAIL_N), Vector2(-PIT_X, PIT_Z), Vector2(PIT_X, PIT_Z), Vector2(PIT_X, RAIL_N)]
	# the walls: a dark plinth, feathered velvet between walnut, the gilt under the coping
	_round(lu, walls, [[-0.1, 0.155, 0.55], [-0.118, 0.148, 0.55], [-0.13, 0.128, 0.55, true], [-0.13, 0.0, 0.55]], NIGHT, [false, false])
	_round(g, walls, [[-0.1, 0.185, 0.2], [-0.113, 0.18, 0.05], [-0.115, 0.165, 0.05], [-0.1, 0.153, 0.3]], R.GILT, [false, false])
	_round(g, walls, [[-0.1, 1.562, 0.3], [-0.13, 1.556, 0.1], [-0.13, 1.543, 0.02], [-0.116, 1.523, 0.1], [-0.108, 1.512, 0.5], [-0.112, 1.504, 0.05], [-0.1, 1.493, 0.2]], R.GILT, [false, false])
	var faces := [[Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-PIT_X + 0.1, 0, 0)), -(PIT_Z - 0.1), -PIT_N, 5], [Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, PIT_Z - 0.1)), -PIT_X + 0.1, PIT_X - 0.1, 17],
			[Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(PIT_X - 0.1, 0, 0)), PIT_N, PIT_Z - 0.1, 5]]
	for f: Array in faces:
		var xf: Transform3D = f[0]
		var mids := _bays(k, xf, f[1], f[2], f[3], 0.153, 1.495, [[0.27, 1.4]], true, 0.12)
		for i in mids.size():
			if i % 2 == 0:
				_crest(g, xf * Transform3D(Basis(), (mids[i] as Vector3) + Vector3(0, 0.02, -0.013)), 0.3)
			if i > 0:
				var c: Vector3 = ((mids[i] as Vector3) + mids[i - 1]) * 0.5
				R._star(g, xf * Transform3D(Basis(), c), 0.042, 0.01, R.GILT, true)
	_round(ba, walls, [[-0.001, 0.0, 0.5], [-0.001, 1.565, 0.5]], IVORY, [false, false])
	for sg: float in [-1.0, 1.0]:
		_stand(ba, [Rect2(minf((PIT_X - 0.1) * sg, (PIT_X - 0.001) * sg), 0.0, 0.099, 1.565)], PIT_N, -1.0, IVORY)
	# the coping: pale marble, a finger's breadth of it over the house's floor; before the organ only what the pit sees
	var nose := [[-0.12, 1.61, 0.0], [-0.134, 1.604, 0.0], [-0.139, 1.592, 0.0], [-0.139, 1.574, 0.0], [-0.132, 1.562, 0.0], [-0.1, 1.558, 0.0], [-0.001, 1.558, 0.0, true]]
	var full := [Vector2(-PIT_X, RAIL_N - 0.03), Vector2(-PIT_X, PIT_Z), Vector2(PIT_X, PIT_Z), Vector2(PIT_X, RAIL_N - 0.03)]
	_round(lu, full, [[0.13, 1.594, 0.0], [0.13, 1.606, 0.0], [0.125, 1.61, 0.0]] + nose + [[-0.001, 1.594, 0.0, true], [0.13, 1.594, 0.0, true]], PEARL)
	for e: Array in [[[walls[0], full[0]], [true, false]], [[full[3], walls[3]], [false, true]]]:
		_round(lu, e[0], [[-0.001, 1.558, 0.0], [-0.001, 1.61, 0.0]] + nose, PEARL, e[1])
	# the rail: walnut below and above, a post every two meters
	_round(wd, line, [[0.075, 1.608, 1.0], [0.075, 1.655, 0.5], [0.064, 1.668, 0.4, true], [0.058, 1.69, 0.5], [-0.058, 1.69, 0.5], [-0.064, 1.668, 0.4], [-0.075, 1.655, 0.4], [-0.075, 1.608, 1.0, true]], WALNUT_DARK)
	_round(g, line, [[0.05, 2.344, 0.4], [0.064, 2.346, 0.05], [0.068, 2.358, 0.05], [0.058, 2.372, 0.2], [-0.058, 2.372, 0.2], [-0.068, 2.358, 0.05], [-0.064, 2.346, 0.05], [-0.05, 2.344, 0.4], [0.05, 2.344, 0.4, true]], R.GILT)
	_round(wd, line, [[0.056, 2.371, 0.8], [0.074, 2.383, 0.5], [0.079, 2.402, 0.5], [0.07, 2.43, 0.5], [0.045, 2.446, 0.4], [0.0, 2.45, 0.6], [-0.045, 2.446, 0.4], [-0.07, 2.43, 0.5], [-0.079, 2.402, 0.5], [-0.074, 2.383, 0.5], [-0.056, 2.371, 0.8], [0.056, 2.371, 0.8, true]], WALNUT)
	var posts := [[Vector2(-PIT_X, RAIL_N + 0.071), Vector2(-PIT_X, 0.36), Vector2(-PIT_X, PIT_Z)], [], [Vector2(PIT_X, PIT_Z), Vector2(PIT_X, 0.36), Vector2(PIT_X, RAIL_N + 0.071)]]
	for i in 10:
		posts[1].append(Vector2(-PIT_X + 2.0 * i, PIT_Z))
	for s in 3:
		for i in posts[s].size():
			if s != 1 or i > 0 and i < 9:
				_pit_post(k, posts[s][i])
			if i > 0:
				_pit_bay(k, posts[s][i - 1], posts[s][i])


static func _pit_post(k: Dictionary, p: Vector2) -> void:
	var g := FK.s(k, "mr_gilt")
	F.board(FK.s(k, "mr_wood"), Vector3(p.x, 2.018, p.y), Vector3(0.14, 0.664, 0.14), WALNUT, 1, 0.006, 0.0)
	for i in 4:
		var xf := Transform3D(Basis(Vector3.UP, PI * 0.5 * i), Vector3(p.x, 2.018, p.y)) * Transform3D(Basis(), Vector3(0, 0, 0.07))
		F.mitred(g, 0.1, 0.56, [[0.0, 0.0, 0.2], [0.004, 0.007, 0.05], [0.01, 0.0, 0.2]], R.GILT, xf)
		R._star(g, xf, 0.036, 0.01, R.GILT, true)


# From one post to the next: velvet gathered on a brass rod, a gold fringe under it, gilt balusters before it on the house's side.
static func _pit_bay(k: Dictionary, a: Vector2, b: Vector2) -> void:
	var d := (b - a).normalized()
	var o := Vector2(-d.y, d.x)
	a += d * 0.07
	b -= d * 0.07
	var long := a.distance_to(b)
	var at := func(s: float, off: float, y: float) -> Vector3:
		var p := a + d * s + o * off
		return Vector3(p.x, y, p.y)
	FK.sweep(FK.s(k, "mr_brass"), [at.call(-0.004, -0.018, 2.315), at.call(long + 0.004, -0.018, 2.315)], [0.011, 0.011], W.al(R.BRASS, 0.05), 8, 0.0, Vector3.UP, false)
	var folds := roundi(long / 0.125)
	var n := folds * 4
	var seed := fposmod(a.x * 0.37 + a.y * 0.61, 0.99)
	var fold := func(j: int, deep: float) -> float: return -0.018 + deep * sin(TAU * j / 4.0) * (0.75 + 0.25 * sin(j * 0.7 + seed * 9.0))
	FK.sheet(FK.s(k, "w_velvet"), 2, n, func(i: int, j: int) -> Array:
		var s := long * j / n + 0.008 * sin(j * 1.9 + seed * 20.0) * (0.0 if j == 0 or j == n else 1.0)
		return [at.call(s, fold.call(j, [0.017, 0.022, 0.026][i]), [1.735, 2.0, 2.338][i]), PEACOCK, Vector2(s * 1.6, [1.735, 2.0, 2.338][i])], false, seed)
	FK.sheet(FK.s(k, "mr_fringe"), 1, n, func(i: int, j: int) -> Array:
		var s := long * j / n + 0.008 * sin(j * 1.9 + seed * 20.0) * (0.0 if j == 0 or j == n else 1.0)
		return [at.call(s, fold.call(j, 0.017), [1.694, 1.738][i]), Color(0.86, 0.64, 0.28, 1.0), Vector2(s * 1.6, 1.0 - i)], false, seed)
	var m := roundi(long / 0.36)
	for i in m:
		FK.into(FK.s(k, "mr_gilt"), Transform3D(Basis(), at.call(long * (i + 0.5) / m, 0.034, 1.688)), func(s: SurfaceTool) -> void:
			FK.turn(s, [[0.022, 0.0, W.al(R.GILT, 0.1)], [0.022, 0.022], [0.011, 0.045], [0.023, 0.19], [0.0095, 0.44], [0.019, 0.5], [0.0095, 0.55], [0.018, 0.66]], 7))


# ---------------------------------------------------------------- the fly bridge

const DECK := 0.2
const HX := 11.0
const PIN_Z := -0.69                     # the middle of the pin rail, over the stage's back
const HAND_Z := 0.675                    # ...and of the rail toward the house
const FLAT_Z := 0.735                    # the painted sky before it
const UP_TO := 6.0                       # the grid it hangs from


static func _bridge_solids() -> Array:
	return [R._solid(-HX, HX, 0.0, DECK, -0.75, 0.75), R._solid(-HX, HX, DECK, 1.2, -0.75, -0.63), R._solid(-HX, HX, DECK, 1.2, 0.64, 0.76), R._solid(-HX, HX, -0.6, 0.0, 0.72, 0.76)]


static func _bridge(k: Dictionary) -> void:
	var wd := FK.s(k, "mr_wood")
	var ir := FK.s(k, "mr_iron")
	var st := FK.s(k, "ch_stage")
	# planks across, on two beams and what lies between them
	var ends := [-HX, HX]
	for up: bool in [true, false]:
		FK.grp(st, 0.6)
		var y := DECK if up else 0.16
		var q := []
		for p: Vector2 in [Vector2(-HX, -0.75), Vector2(HX, -0.75), Vector2(HX, 0.72), Vector2(-HX, 0.72)]:
			q.append([Vector3(p.x, y, p.y), BOARDS.lightened(0.1) if up else TIMBER.darkened(0.2), Vector2(p.y, p.x)])
		FK.quad(st, q[0], q[1], q[2], q[3], Vector3.UP if up else Vector3.DOWN)
	for z: float in [-0.75, 0.72]:
		R._flat(wd, [Vector3(-HX, 0.16, z), Vector3(HX, 0.16, z), Vector3(HX, DECK, z), Vector3(-HX, DECK, z)], WALNUT_DARK, Vector3(0, 0, signf(z)))
	for x: float in ends:
		R._flat(wd, [Vector3(x, 0.16, -0.75), Vector3(x, 0.16, 0.72), Vector3(x, DECK, 0.72), Vector3(x, DECK, -0.75)], WALNUT_DARK, Vector3(signf(x), 0, 0))
	for z: float in [-0.66, 0.64]:
		F.board(wd, Vector3(0, 0.0825, z), Vector3(HX * 2.0 - 0.02, 0.165, 0.12), TIMBER.darkened(0.12), 0, 0.012, 0.012)
	for i in 21:
		F.run(wd, [[-0.03, 0.17, 1.0], [-0.03, 0.05, 1.0], [0.03, 0.05, 1.0, true], [0.03, 0.17, 1.0, true]], -0.62, 0.6, TIMBER.darkened(0.2), Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-10.5 + 1.05 * i, 0, 0)), false, 0.047 * i)
	# the rods it hangs by, a plate and a nut under each, a turnbuckle where one can reach
	for x: float in [-10.45, -7.0, -3.5, 0.0, 3.5, 7.0, 10.45]:
		for z: float in [PIN_Z, HAND_Z]:
			FK.sweep(ir, [Vector3(x, -0.03, z), Vector3(x, UP_TO, z)], [0.012, 0.012], W.al(R.IRON, 0.5), 6, 0.1)
			F.board(ir, Vector3(x, -0.005, z), Vector3(0.12, 0.012, 0.1), R.IRON, 0, 0.002, 0.0)
			FK.into(ir, Transform3D(Basis(), Vector3(x, -0.029, z)), func(s: SurfaceTool) -> void: FK.turn(s, [[0.0, 0.0, W.al(R.IRON, 0.2)], [0.026, 0.0], [0.026, 0.02, null, true], [0.0, 0.02, null, true]], 6))
			FK.into(ir, Transform3D(Basis(), Vector3(x, 1.95, z)), func(s: SurfaceTool) -> void: FK.turn(s, [[0.012, 0.0, W.al(R.IRON, 0.2)], [0.02, 0.012], [0.02, 0.2], [0.012, 0.212]], 6))
	# the rails: posts, a middle one, the one for the hand; the pin rail is the stouter
	for i in 11:
		var x := -10.75 + 2.15 * i
		F.board(wd, Vector3(x, 0.67, PIN_Z), Vector3(0.08, 0.94, 0.08), TIMBER.darkened(0.12), 1, 0.006, 0.0)
		F.board(wd, Vector3(x, 0.67, HAND_Z), Vector3(0.07, 0.94, 0.06), TIMBER.darkened(0.12), 1, 0.006, 0.0)
	F.board(wd, Vector3(0, 1.155, PIN_Z), Vector3(HX * 2.0 - 0.002, 0.09, 0.12), WALNUT.lightened(0.05), 0, 0.012, 0.012)
	F.board(wd, Vector3(0, 0.68, PIN_Z), Vector3(HX * 2.0 - 0.02, 0.07, 0.045), TIMBER.darkened(0.12), 0, 0.006, 0.0)
	F.board(wd, Vector3(0, 0.255, PIN_Z - 0.03), Vector3(HX * 2.0 - 0.02, 0.112, 0.03), TIMBER.darkened(0.12), 0, 0.004, 0.0)
	F.board(wd, Vector3(0, 1.17, HAND_Z), Vector3(HX * 2.0 - 0.002, 0.06, 0.075), WALNUT.lightened(0.05), 0, 0.014, 0.012)
	F.board(wd, Vector3(0, 0.68, HAND_Z), Vector3(HX * 2.0 - 0.02, 0.07, 0.04), TIMBER.darkened(0.12), 0, 0.006, 0.0)
	_pins(k)
	_sky(k)


# Belaying pins; lines made fast to some, their tails coiled over them; sandbags on the far side.
static func _pins(k: Dictionary) -> void:
	var wd := FK.s(k, "mr_wood")
	var ro := FK.s(k, "x_rope")
	var dice := RandomNumberGenerator.new()
	dice.seed = 610
	for i in 36:
		var x := -10.4 + 0.594 * i
		if absf(fposmod(x + 10.75, 2.15) - 0.0) < 0.08 or absf(fposmod(x + 10.75, 2.15) - 2.15) < 0.08 or absf(fposmod(x + 1.75, 3.5) - 1.75) < 0.05:
			x += 0.12   # (clear of posts and rods)
		FK.into(wd, Transform3D(Basis(), Vector3(x, 0.98, PIN_Z)), func(s: SurfaceTool) -> void:
			FK.turn(s, [[0.0, 0.0, WALNUT_DARK], [0.012, 0.004], [0.014, 0.21], [0.024, 0.222, null, true], [0.022, 0.24], [0.015, 0.27], [0.021, 0.33], [0.018, 0.352], [0.0, 0.362]], 7))
		if i % 3 == 1:
			continue
		var c := Color(HEMP.r, HEMP.g, HEMP.b, 0.18).darkened(dice.randf() * 0.18)
		# up to the grid, and three turns round the pin
		FK.sweep(ro, [Vector3(x + 0.016, 1.23, PIN_Z - 0.02), Vector3(x + 0.03, 1.6, PIN_Z - 0.03), Vector3(x + 0.05, UP_TO, PIN_Z - 0.05)], [0.009, 0.009, 0.009], c, 5, 0.1 * (i % 9))
		var eight := []
		for j in 13:
			var a := TAU * j / 6.0
			eight.append(Vector3(x + 0.028 * sin(a), 1.215 + 0.036 * sin(a * 0.5) + 0.0012 * j, PIN_Z + 0.03 * cos(a)))
		FK.sweep(ro, eight, eight.map(func(_p: Vector3) -> float: return 0.0085), c, 4, 0.3, Vector3.UP)
		if i % 3 == 0:
			var loops := []
			var h := dice.randf_range(0.2, 0.27)
			for j in 26:
				var a := TAU * j / 9.0
				loops.append(Vector3(x + (0.055 + 0.008 * sin(j * 0.6)) * sin(a), 1.19 - h + h * cos(a), PIN_Z + 0.072 + 0.0012 * j + 0.012 * cos(a)))
			FK.sweep(ro, loops, loops.map(func(_p: Vector3) -> float: return 0.0095), c, 5, 0.5, Vector3.BACK)
	for x: float in [-9.6, -6.1, -5.5, -1.3, 2.4, 5.1, 8.2, 8.75]:
		var y := dice.randf_range(0.25, 0.75)
		var z := PIN_Z - 0.2
		var sack := Color(0.55, 0.47, 0.34, 0.8).darkened(dice.randf() * 0.2)
		FK.into(FK.s(k, "x_cloth"), Transform3D(Basis(Vector3.UP, dice.randf() * TAU), Vector3(x, y, z)), func(s: SurfaceTool) -> void:
			FK.turn(s, [[0.0, 0.0, sack], [0.075, 0.012], [0.112, 0.06], [0.108, 0.16], [0.085, 0.27], [0.04, 0.335], [0.026, 0.355], [0.04, 0.38], [0.056, 0.41], [0.0, 0.4]], 10, 0.3, func(v: float, a: float) -> float: return 1.0 + 0.05 * sin(a * 3.0 + v * 5.0) + 0.05 * sin(a * 2.0 + 1.0)))
		FK.into(ro, Transform3D(Basis(), Vector3(x, y + 0.345, z)), func(s: SurfaceTool) -> void: FK.turn(s, [[0.026, 0.0, HEMP], [0.038, 0.006], [0.038, 0.016], [0.026, 0.022]], 8))
		FK.sweep(ro, [Vector3(x, y + 0.36, z), Vector3(x, UP_TO, z + 0.03)], [0.0095, 0.0095], HEMP, 5, 0.2)


# What the house takes the bridge for: a strip of evening sky with clouds before it, painted on canvas and cut out, a gilt line round each.
static func _sky(k: Dictionary) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 6000
	var hi := []
	var lo := []
	var x := -HX - 0.1
	while x < HX + 0.4:
		hi.append(Vector3(x, dice.randf_range(0.42, 0.62), dice.randf_range(0.36, 0.46)))
		lo.append(Vector3(x + 0.2, dice.randf_range(-0.42, -0.3), dice.randf_range(0.34, 0.46)))
		x += dice.randf_range(0.5, 0.66)
	_flat_sheet(k, _puffs(-HX, HX, hi, 0.6, 1.0), _puffs(-HX, HX, lo, -0.4, -1.0), FLAT_Z, [Color(0.36, 0.58, 0.57), Color(0.16, 0.42, 0.46), Color(0.07, 0.28, 0.35), Color(0.045, 0.20, 0.28)], true)
	for e: Array in [[-9.7, 0.18, 1.0], [-7.0, 0.38, 0.86], [-4.35, 0.12, 1.06], [-1.55, 0.36, 0.95], [1.3, 0.14, 1.08], [4.2, 0.36, 0.9], [6.9, 0.12, 1.02], [9.65, 0.32, 0.92]]:
		_cloud(k, dice, e[0], e[1], e[2], FLAT_Z + 0.022, [Color(1.0, 0.92, 0.75), Color(0.97, 0.84, 0.68), Color(0.80, 0.70, 0.64), Color(0.50, 0.54, 0.60)])
	for e: Array in [[-10.1, -0.42, 0.52], [-8.15, -0.24, 0.6], [-5.75, -0.4, 0.62], [-2.95, -0.34, 0.68], [-0.1, -0.42, 0.62], [2.85, -0.32, 0.7], [5.55, -0.42, 0.58], [8.2, -0.3, 0.68], [10.2, -0.44, 0.5]]:
		_cloud(k, dice, e[0], e[1], e[2], FLAT_Z + 0.044, [Color(1.0, 0.96, 0.85), Color(0.99, 0.91, 0.78), Color(0.88, 0.80, 0.72), Color(0.60, 0.62, 0.66)])
	var g := FK.s(k, "mr_gilt")
	for e: Array in [[-8.35, 0.5, 0.1], [-5.7, 0.47, 0.085], [-3.0, 0.5, 0.1], [-0.1, 0.49, 0.09], [2.8, 0.5, 0.1], [5.55, 0.48, 0.085], [8.3, 0.5, 0.1], [-6.9, -0.52, 0.09], [-1.5, -0.56, 0.1], [4.2, -0.54, 0.09], [7.0, -0.58, 0.1]]:
		R._star(g, Transform3D(Basis(Vector3.BACK, 0.2 * sin(float(e[0]) * 3.0)), Vector3(e[0], e[1], FLAT_Z + 0.004)), e[2], float(e[2]) * 0.16, W.al(R.GILT, 0.0))
	# behind it, laths
	for i in 20:
		R._bar(FK.s(k, "mr_wood"), Vector3(-10.45 + 1.1 * i, 0.12, FLAT_Z - 0.019), Vector3.FORWARD, Vector3.RIGHT, Vector3(0.045, 1.24, 0.014), TIMBER.lightened(0.1), true)
	R._bar(FK.s(k, "mr_wood"), Vector3(0, -0.33, FLAT_Z - 0.032), Vector3.FORWARD, Vector3.UP, Vector3(0.05, HX * 2.0 - 0.04, 0.012), TIMBER.lightened(0.1), true)


# One cloud, cut out: puffs that stand together, their outline scalloped all the way round.
static func _cloud(k: Dictionary, dice: RandomNumberGenerator, x: float, y: float, s: float, z: float, cols: Array) -> void:
	var c := []
	for e: Array in [[-0.95, -0.08, 0.27], [-0.58, 0.05, 0.36], [-0.1, 0.14, 0.44], [0.4, 0.06, 0.38], [0.82, -0.04, 0.3], [1.14, -0.11, 0.2], [-1.26, -0.13, 0.18]]:
		c.append(Vector3(x + float(e[0]) * s + dice.randf_range(-0.05, 0.05) * s, y + float(e[1]) * s * 0.9, float(e[2]) * s * dice.randf_range(0.92, 1.06)))
	var x0 := INF
	var x1 := -INF
	for p: Vector3 in c:
		x0 = minf(x0, p.x - p.z)
		x1 = maxf(x1, p.x + p.z)
	var a := _puffs(maxf(x0, -HX), minf(x1, HX), c, -99.0, 1.0)
	var b := _puffs(maxf(x0, -HX), minf(x1, HX), c, 99.0, -1.0)
	for i in b.size():   # (its underside: the same puffs, pressed flat)
		var foot := y - 0.2 * s
		if b[i].y < foot:
			b[i].y = foot + (b[i].y - foot) * 0.35
		b[i].y = minf(b[i].y, _on(a, b[i].x))
	_flat_sheet(k, a, b, z, cols, false)


# The edge of a row of round puffs [(x, y, r), ...], their upper one (up 1) or lower one (-1), `base` where there is none.
static func _puffs(x0: float, x1: float, cs: Array, base: float, up: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := ceili((x1 - x0) / 0.02)
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		var best := base * up
		for c: Vector3 in cs:
			var d := x - c.x
			if absf(d) <= c.z + 0.0001:
				best = maxf(best, c.y * up + sqrt(maxf(c.z * c.z - d * d, 0.0)))
		pts.append(Vector2(x, best * up))
	return _slim(pts, 0.011)


# As few points as keep the line within `tol`.
static func _slim(pts: PackedVector2Array, tol: float) -> PackedVector2Array:
	var keep := PackedByteArray()
	keep.resize(pts.size())
	keep[0] = 1
	keep[pts.size() - 1] = 1
	var todo := [Vector2i(0, pts.size() - 1)]
	while not todo.is_empty():
		var s: Vector2i = todo.pop_back()
		var worst := tol
		var at := -1
		for i in range(s.x + 1, s.y):
			var d := pts[i].distance_to(Geometry2D.get_closest_point_to_segment(pts[i], pts[s.x], pts[s.y]))
			if d > worst:
				worst = d
				at = i
		if at >= 0:
			keep[at] = 1
			todo.append(Vector2i(s.x, at))
			todo.append(Vector2i(at, s.y))
	var out := PackedVector2Array()
	for i in pts.size():
		if keep[i] == 1:
			out.append(pts[i])
	return out


# The height of a line of points at x.
static func _on(line: PackedVector2Array, x: float) -> float:
	for i in line.size() - 1:
		if x <= line[i + 1].x + 0.00001:
			var w := line[i + 1].x - line[i].x
			return line[i].y if w < 0.00001 else lerpf(line[i].y, line[i + 1].y, clampf((x - line[i].x) / w, 0.0, 1.0))
	return line[-1].y


# Canvas between two edges, painted from the upper one down in four colors, a gilt line inside its outline; back: bare linen behind it.
static func _flat_sheet(k: Dictionary, over: PackedVector2Array, under: PackedVector2Array, z: float, cols: Array, back: bool) -> void:
	var st := FK.s(k, "ch_canvas")
	var xs := []
	for p in over:
		xs.append(p.x)
	for p in under:
		xs.append(p.x)
	xs.sort()
	var at := [xs[0]]
	for v: float in xs:
		if v - float(at[-1]) > 0.004:
			at.append(v)
	at[-1] = xs[-1]
	var g := []
	for v: float in at:
		var a := _on(over, v)
		var b := minf(_on(under, v), a)
		var h := maxf(a - b, 0.0001)
		var col := []
		for f: Array in [[0.0, 0], [minf(0.09 / h, 0.14), 1], [minf(0.34 / h, 0.5), 2], [1.0, 3]]:
			col.append([Vector3(v, a - h * float(f[0]), z), W.al(cols[f[1]], 1.0), Vector2(v, a - h * float(f[0]))])
		g.append(col)
	FK.grp(st, 0.3)
	for i in g.size() - 1:
		for j in 3:
			FK.quad(st, g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], Vector3.BACK)
	if back:
		FK.grp(st, 0.5)
		for i in g.size() - 1:
			var q := []
			for c: Array in [g[i][0], g[i + 1][0], g[i + 1][3], g[i][3]]:
				q.append([(c[0] as Vector3) - Vector3(0, 0, 0.01), Color(0.66, 0.58, 0.44, 0.0), c[2]])
			FK.quad(st, q[0], q[1], q[2], q[3], Vector3.FORWARD)
	# the gilt line: once round, inside the edge
	var ring := PackedVector2Array(under)
	for i in range(over.size() - 1, -1, -1):
		if over[i].distance_to(ring[-1]) > 0.004 and over[i].distance_to(ring[0]) > 0.004:
			ring.append(over[i])
	var gl := FK.s(k, "mr_gilt")
	var n := ring.size()
	var in_ := PackedVector2Array()
	for i in n:
		var a := (ring[i] - ring[(i + n - 1) % n]).normalized()
		var b := (ring[(i + 1) % n] - ring[i]).normalized()
		var na := Vector2(-a.y, a.x)
		var nb := Vector2(-b.y, b.x)
		in_.append(ring[i] + (na + nb) / maxf(1.0 + na.dot(nb), 0.5) * 0.022)
	FK.grp(gl, 0.3)
	for i in n:
		var j := (i + 1) % n
		var q := []
		for p: Vector2 in [ring[i], ring[j], in_[j], in_[i]]:
			q.append([Vector3(p.x, p.y, z + 0.0025), W.al(R.GILT, 0.1), p])
		FK.quad(gl, q[0], q[1], q[2], q[3], Vector3.BACK)
