# More of museum_pieces.gd's rooms: the great hall's stair, its balcony, the shut front doors and the loading door.
# Surfaces and small parts are museum_room.gd's.
#
# A stair is drawn as if it rose toward +x; look 0 is its mirror image (every x times `sg`; faces are told where they look, so that
# nothing turns inside out). Two of its sides are seen from close by: the open one (+z) and, from under the balcony, the back.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const W = preload("res://scripts/well_done_shapes.gd")
const R = preload("res://scripts/museum_room.gd")

const STAIR := Vector3(7.5, 5.0, 1.8)    # 20 steps of 0.2 x 0.3 m and a landing 1.5 m long at 4.0; its open side toward +z has a rail, its back stands against the balcony's edge
const STAIR_LOOKS := ["Rising to the left", "Rising to the right"]
const DEEP := 3.0                        # a balcony's floor, wall (-z) to front (+z)
const THICK := 0.3                       # its top at 0.3, its underside at 0
const DOOR_LOOKS := ["Front doors, shut", "Loading door, rolled steel, shut"]
const DOORS := Vector3(3.6, 3.4, 0.2)    # back at z 0

const SIDE := 0.86                       # the stair's side walls: the treads lie 3 cm over them
const NOSE := 0.025                      # how far a tread stands out over its riser
const RAIL := 0.83                       # the middle line of a rail
const HIGH := 0.85                       # a rail's top over the line along the treads' front edges
const BACK_END := 1.05                   # the back's rail ends here: four steps under the top one, where one can step over
const RUNNER := 0.55                     # half the carpet's width
const TREAD := Color(0.87, 0.83, 0.755, 0.1)
const DARK_STONE := Color(0.27, 0.25, 0.255, 0.55)
const STEEL := Color(0.52, 0.545, 0.56, 1.0)
const OUTSIDE := Color(0.5, 0.6, 0.92, 1.0)   # the evening in the front doors' panes: deeper than what the dome has of it
const YELLOW := Color(0.9, 0.68, 0.1, 1.0)


# ---------------------------------------------------------------- the stair

static func stair_solids(look: int) -> Array:
	var sg := -1.0 if look == 0 else 1.0
	var hx := STAIR.x * 0.5
	var hz := STAIR.z * 0.5
	var slab := func(pts: Array, z0: float, z1: float) -> Array:
		var all := PackedVector3Array()
		for z: float in [z0, z1]:
			for p: Vector2 in pts:
				all.append(Vector3(p.x * sg, p.y, z))
		var c := ConvexPolygonShape3D.new()
		c.points = all
		return [c, Vector3.ZERO, false]
	var out := [slab.call([Vector2(-hx - 0.3, 0.0), Vector2(-hx + 5.7, 4.0), Vector2(hx, 4.0), Vector2(hx, 0.0)], -hz, hz)]   # one slope over the steps, smooth to walk, from the floor a step before the first (a lip there stopped everybody)
	out.append(slab.call([Vector2(-hx, 0.0), Vector2(-hx, _rail_top(-hx)), Vector2(2.1, 4.95), Vector2(hx, 4.95), Vector2(hx, 0.0)], RAIL - 0.05, hz))   # the rails, under their slope
	out.append(slab.call([Vector2(-hx, 0.0), Vector2(-hx, _rail_top(-hx)), Vector2(BACK_END, _rail_top(BACK_END)), Vector2(BACK_END, 0.0)], -hz, -RAIL + 0.05))
	out.append(R._solid(minf(-hx * sg, (-hx + 0.34) * sg), maxf(-hx * sg, (-hx + 0.34) * sg), 0.0, 1.42, hz - 0.34, hz))   # the big newel, its globe
	var ball := CylinderShape3D.new()
	ball.radius = 0.14
	ball.height = 0.42
	out.append([ball, Vector3((-hx + 0.17) * sg, 1.62, hz - 0.17), false])
	return out


# The rail's top at x (as if rising to +x).
static func _rail_top(x: float) -> float:
	return minf(0.2 + (x + STAIR.x * 0.5) * 2.0 / 3.0 + HIGH, 4.95)


static func stair(k: Dictionary, look: int) -> void:
	var sg := -1.0 if look == 0 else 1.0
	var hx := STAIR.x * 0.5
	var lu := FK.s(k, "mr_lustro")
	var pl := FK.s(k, "mr_plaster")
	var g := FK.s(k, "mr_gilt")
	var riser := func(i: int) -> float: return -hx + 0.3 * i + NOSE
	# the body: its two sides, the risers, the end under the landing
	for side: float in [1.0, -1.0]:
		FK.grp(pl, 0.3)
		for i in 20:
			var x0: float = riser.call(i)
			var x1: float = riser.call(i + 1) if i < 19 else hx - 0.03
			var y := 0.2 * (i + 1) - 0.035
			var q := []
			for p: Vector2 in [Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, y), Vector2(x0, y)]:
				q.append([Vector3(p.x * sg, p.y, SIDE * side), R.CREAM, p])
			FK.quad(pl, q[0], q[1], q[2], q[3], Vector3(0, 0, side))
	for i in 20:
		var x: float = float(riser.call(i)) * sg
		R._flat(lu, [Vector3(x, 0.2 * i, -SIDE), Vector3(x, 0.2 * i, SIDE), Vector3(x, 0.2 * (i + 1) - 0.035, SIDE), Vector3(x, 0.2 * (i + 1) - 0.035, -SIDE)], TREAD.darkened(0.06), Vector3(-sg, 0, 0), fposmod(0.29 * i, 0.99))
	var xe := (hx - 0.03) * sg
	R._flat(pl, [Vector3(xe, 0, -SIDE), Vector3(xe, 0, SIDE), Vector3(xe, 3.965, SIDE), Vector3(xe, 3.965, -SIDE)], R.CREAM, Vector3(sg, 0, 0))
	# treads, the landing
	for i in 19:
		F.board(lu, Vector3((-hx + 0.3 * i + 0.16) * sg, 0.2 * (i + 1) - 0.02, -0.0045), Vector3(0.32, 0.04, 1.789), TREAD, 2, 0.006, 0.0, Basis(), fposmod(0.41 * i, 0.99))
	F.board(lu, Vector3((1.95 + hx - 0.001) * 0.5 * sg, 3.98, -0.0045), Vector3(hx - 0.001 - 1.95, 0.04, 1.789), TREAD, 0, 0.006, 0.0)
	_carpet(k, sg)
	for side: float in [1.0, -1.0]:
		_side(k, sg, side)
	# the end: two panels, as beside it
	var end := Transform3D(Basis(Vector3.UP, PI * 0.5 * sg), Vector3(xe, 0, 0))
	_plinth(lu, -SIDE + 0.001, SIDE - 0.001, end)
	_panel(k, end, [Vector2(-0.7, 0.3), Vector2(0.7, 0.3), Vector2(0.7, 2.2), Vector2(-0.7, 2.2)], 0.3)
	_panel(k, end, [Vector2(-0.7, 2.34), Vector2(0.7, 2.34), Vector2(0.7, 3.56), Vector2(-0.7, 3.56)], 0.3)
	_slide(g, [Vector3(xe, 3.72, -SIDE), Vector3(xe, 3.72, SIDE)], [[0.0, -0.016], [0.014, -0.012], [0.018, 0.0], [0.014, 0.012], [0.0, 0.016]], R.GILT, Vector3(sg, 0, 0))
	_rails(k, sg)
	_newel(k, Vector3((-hx + 0.176) * sg, 0.0, STAIR.z * 0.5 - 0.174))


# A crimson carpet down the middle, gold lines along it, held by a brass rod in every corner.
static func _carpet(k: Dictionary, sg: float) -> void:
	var st := FK.s(k, "w_velvet")
	var br := FK.s(k, "mr_brass")
	var hx := STAIR.x * 0.5
	var t := 0.007
	var path := [Vector2(-hx + NOSE - t, 0.0)]
	for i in 20:
		var x := -hx + 0.3 * i
		var y := 0.2 * (i + 1)
		path.append_array([Vector2(x + NOSE - t, y - 0.048), Vector2(x - t, y - 0.036), Vector2(x - 0.002, y + t)])
		path.append(Vector2(x + 0.3 + NOSE - t, y + t) if i < 19 else Vector2(hx - 0.06, y + t))
	var gold := Color(0.8, 0.57, 0.2, 1.0)
	for s: Array in [[-RUNNER, -RUNNER + 0.035, R.CRIMSON], [-RUNNER + 0.035, -RUNNER + 0.08, gold], [-RUNNER + 0.08, RUNNER - 0.08, R.CRIMSON], [RUNNER - 0.08, RUNNER - 0.035, gold], [RUNNER - 0.035, RUNNER, R.CRIMSON]]:
		FK.grp(st, 0.4)
		var along := 0.0
		for i in path.size() - 1:
			var a: Vector2 = path[i]
			var b: Vector2 = path[i + 1]
			var next := along + a.distance_to(b)
			FK.quad(st, [Vector3(a.x * sg, a.y, s[0]), s[2], Vector2(s[0], along)], [Vector3(a.x * sg, a.y, s[1]), s[2], Vector2(s[1], along)], [Vector3(b.x * sg, b.y, s[1]), s[2], Vector2(s[1], next)], [Vector3(b.x * sg, b.y, s[0]), s[2], Vector2(s[0], next)], Vector3(-(b.y - a.y) * sg, b.x - a.x, 0.0))
			along = next
	for i in range(1, 20):
		var c := Vector3((-hx + 0.3 * i + NOSE - t - 0.007) * sg, 0.2 * i + t + 0.007, 0.0)
		FK.sweep(br, [c + Vector3(0, 0, -RUNNER - 0.03), c + Vector3(0, 0, RUNNER + 0.03)], [0.008, 0.008], W.al(R.BRASS, 0.1), 6, 0.0, Vector3.RIGHT, false)
		for e: float in [-1.0, 1.0]:
			R._bar(br, c + Vector3(-0.001 * sg, 0.004, e * (RUNNER + 0.034)), Vector3(-sg, 0, 0), Vector3(0, 0, 1), Vector3(0.022, 0.034, 0.034), R.BRASS)


# One side of the stair: a plinth, blue panels in gilt frames under the slope, a gilt moulding along it, a spray of leaves under each tread.
static func _side(k: Dictionary, sg: float, side: float) -> void:
	var g := FK.s(k, "mr_gilt")
	var hx := STAIR.x * 0.5
	var m := sg * side                # (a side's own x runs to its right)
	var xf := Transform3D(Basis() if side > 0.0 else Basis(Vector3.UP, PI), Vector3(0, 0, SIDE * side))
	_plinth(FK.s(k, "mr_lustro"), minf(-3.4 * m, (hx - 0.031) * m), maxf(-3.4 * m, (hx - 0.031) * m), xf)
	var under := func(x: float) -> float: return (x + hx) * 2.0 / 3.0 - 0.2
	_panel(k, xf, [Vector2(-3.0 * m, 0.3), Vector2(-2.34 * m, 0.3), Vector2(-2.34 * m, under.call(-2.34))], 0.0)
	for b: Array in [[-2.16, -0.84, 0.16], [-0.66, 0.66, 0.28]]:
		_panel(k, xf, [Vector2(b[0] * m, 0.3), Vector2(b[1] * m, 0.3), Vector2(b[1] * m, under.call(b[1])), Vector2(b[0] * m, under.call(b[0]))], b[2])
	_panel(k, xf, [Vector2(0.84 * m, 0.3), Vector2(2.16 * m, 0.3), Vector2(2.16 * m, 2.2), Vector2(0.84 * m, 2.2)], 0.3)
	_panel(k, xf, [Vector2(0.84 * m, 2.34), Vector2(2.16 * m, 2.34), Vector2(2.16 * m, under.call(2.16) - 0.08), Vector2(0.84 * m, under.call(0.84) - 0.0)], 0.2)
	_panel(k, xf, [Vector2(2.34 * m, 0.3), Vector2(3.6 * m, 0.3), Vector2(3.6 * m, 2.2), Vector2(2.34 * m, 2.2)], 0.3)
	_panel(k, xf, [Vector2(2.34 * m, 2.34), Vector2(3.6 * m, 2.34), Vector2(3.6 * m, 3.56), Vector2(2.34 * m, 3.56)], 0.3)
	var z := SIDE * side
	var line := [Vector3(-3.38 * sg, 0.147, z), Vector3(1.98 * sg, 3.72, z), Vector3((hx - 0.03) * sg, 3.72, z)]
	_slide(g, line, [[0.0, -0.016], [0.014, -0.012], [0.018, 0.0], [0.014, 0.012], [0.0, 0.016]], R.GILT, Vector3(0, 0, side))
	if side > 0.0:
		for i in range(1, 20):
			var at := Vector3((-hx + 0.3 * i + 0.175) * sg, 0.2 * (i + 1) - 0.055, z)
			for e: Array in [[-0.85, -0.5, 0.115], [0.85, -0.5, 0.115], [0.0, -1.0, 0.075]]:
				R._leaf_flat(g, at, Vector2(float(e[0]) * sg, e[1]).normalized(), e[2], 0.034, 0.014, R.GILT)


# The stone along the foot of a side, in that side's own x.
static func _plinth(st: SurfaceTool, x0: float, x1: float, xf: Transform3D) -> void:
	F.run(st, [[0.0, 0.0, 0.15], [0.026, 0.0, 0.15], [0.026, 0.13, 0.15], [0.016, 0.145, 0.15, true], [0.0, 0.155, 0.15], [0.0, 0.0, 0.15, true]], x0, x1, R.STONE, xf)


# A blue panel in a gilt frame on a face that looks along xf's z: any shape with no corner turned in. star: how big the one in it is.
static func _panel(k: Dictionary, xf: Transform3D, pts: Array, star: float) -> void:
	var g := FK.s(k, "mr_gilt")
	var area := 0.0
	for i in pts.size():
		area += (pts[i] as Vector2).cross(pts[(i + 1) % pts.size()])
	if area < 0.0:
		pts.reverse()
	var n := pts.size()
	var inset := func(d: float) -> Array:
		var out := []
		for i in n:
			var a: Vector2 = ((pts[i] as Vector2) - pts[(i + n - 1) % n]).normalized().orthogonal() * -1.0
			var b: Vector2 = ((pts[(i + 1) % n] as Vector2) - pts[i]).normalized().orthogonal() * -1.0
			out.append((pts[i] as Vector2) + (a + b) / (1.0 + a.dot(b)) * d)
		return out
	var prof := [[0.0, 0.0], [0.006, 0.014], [0.022, 0.018], [0.036, 0.004]]
	var rings := prof.map(func(p: Array) -> Array: return inset.call(p[0]))
	for i in n:
		var e: Vector2 = ((pts[(i + 1) % n] as Vector2) - pts[i]).normalized()
		var into := e.orthogonal() * -1.0
		FK.grp(g, 0.2)
		for j in prof.size() - 1:
			var q := []
			for c: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var p: Vector2 = rings[c[1]][c[0] % n]
				q.append([xf * Vector3(p.x, p.y, prof[c[1]][1]), R.GILT, Vector2(p.dot(e), prof[c[1]][0])])
			var d := Vector2(prof[j + 1][0] - prof[j][0], prof[j + 1][1] - prof[j][1])
			FK.quad(g, q[0], q[1], q[2], q[3], xf.basis * Vector3(-into.x * d.y, -into.y * d.y, d.x))
	R._flat(FK.s(k, "mr_lustro"), rings[-1].map(func(p: Vector2) -> Vector3: return xf * Vector3(p.x, p.y, 0.004)), R.BLUE, xf.basis.z, fposmod(pts[0].x * 0.37 + pts[0].y * 0.21, 0.99))
	if star > 0.0:
		var mid := Vector2.ZERO
		for p: Vector2 in pts:
			mid += p / n
		R._star(g, xf * Transform3D(Basis(), Vector3(mid.x, mid.y, 0.004)), star, star * 0.12, R.GILT)


# Something with one section all along a line in the plane of x and y: sec [[out, up, new group?], ...], `out` the way it stands out,
# traced up its front, then back.
static func _slide(st: SurfaceTool, line: Array, sec: Array, col: Color, out: Vector3) -> void:
	var up := 0.0
	FK.grp(st, 0.3)
	for j in sec.size() - 1:
		if j > 0 and sec[j].size() > 2 and sec[j][2]:
			FK.grp(st, 0.3)
		var d := Vector2(sec[j + 1][0] - sec[j][0], sec[j + 1][1] - sec[j][1])
		var along := 0.0
		for i in line.size() - 1:
			var next: float = along + (line[i] as Vector3).distance_to(line[i + 1])
			var q := []
			for e: Array in [[i, j, along, up], [i + 1, j, next, up], [i + 1, j + 1, next, up + d.length()], [i, j + 1, along, up + d.length()]]:
				q.append([line[e[0]] + out * sec[e[1]][0] + Vector3.UP * sec[e[1]][1], col, Vector2(e[2], e[3])])
			FK.quad(st, q[0], q[1], q[2], q[3], out * d.y + Vector3.UP * -d.x)
			along = next
		up += d.length()


# The balustrades: on every tread a turned gilt baluster and a slim one, a marble rail on them. The back's ends at BACK_END.
static func _rails(k: Dictionary, sg: float) -> void:
	var g := FK.s(k, "mr_gilt")
	var lu := FK.s(k, "mr_lustro")
	var hx := STAIR.x * 0.5
	for side: float in [1.0, -1.0]:
		var z := RAIL * side
		var last := hx - 0.09 if side > 0.0 else BACK_END - 0.06
		var i := 1
		while true:
			var x := -hx + 0.3 * i + 0.095
			if x > last - 0.06:
				break
			var y := minf(0.2 * (i + 1), 4.0)
			var top := _rail_top(x) - 0.06
			FK.into(g, Transform3D(Basis(), Vector3(x * sg, y, z)), func(s: SurfaceTool) -> void:
				var h := top - y
				FK.turn(s, [[0.028, 0.0, R.GILT], [0.0125, 0.05], [0.027, 0.17], [0.0105, h * 0.64], [0.02, h * 0.7], [0.0115, h + 0.02]], 8))
			if x + 0.15 < last - 0.05:
				var x2 := x + 0.15
				var y1 := _rail_top(x2) - 0.055
				for f in 4:
					var o: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][f]
					var s: Vector3 = o.cross(Vector3.UP) * 0.007
					var c := Vector3(x2 * sg, y, z) + o * 0.007
					R._flat(g, [c - s, c + s, c + s + Vector3.UP * (y1 - y), c - s + Vector3.UP * (y1 - y)], R.GILT, o)
			i += 1
		var from := -hx + (0.3 if side > 0.0 else 0.08)
		var line := [Vector3(from * sg, _rail_top(from), z)]
		if side > 0.0:   # (eased where the slope ends)
			for e: Vector2 in [Vector2(1.9, -0.012), Vector2(2.02, -0.022), Vector2(2.1, -0.032), Vector2(2.18, -0.022), Vector2(2.3, 0.0)]:
				line.append(Vector3(e.x * sg, _rail_top(e.x) + e.y, z))
		line.append(Vector3(last * sg, _rail_top(last), z))
		_slide(lu, line, [[0.03, -0.075], [0.03, -0.062], [0.045, -0.05, true], [0.045, -0.022], [0.034, -0.006], [0.014, 0.0], [-0.014, 0.0], [-0.034, -0.006], [-0.045, -0.022], [-0.045, -0.05, true], [-0.03, -0.062], [-0.03, -0.075, true], [0.03, -0.075]], R.PALE, Vector3(0, 0, 1))
		# posts where it ends
		for x: float in ([last + 0.03] if side > 0.0 else [-hx + 0.075, last]):
			var y := clampf(ceilf((x + hx) / 0.3 - 0.001) * 0.2, 0.2, 4.0)
			var foot := y if x > -hx + 0.2 else 0.0
			var top := _rail_top(x) + 0.03
			F.board(lu, Vector3(x * sg, (foot + top) * 0.5, z), Vector3(0.11, top - foot, 0.11), R.BLUE, 1, 0.006, 0.0)
			F.board(lu, Vector3(x * sg, top + 0.012, z), Vector3(0.135, 0.028, 0.135), R.PALE, 0, 0.006, 0.0)
			FK.into(g, Transform3D(Basis(), Vector3(x * sg, top + 0.024, z)), func(s: SurfaceTool) -> void:
				FK.turn(s, [[0.034, 0.0, R.GILT], [0.02, 0.016], [0.038, 0.04], [0.042, 0.06], [0.032, 0.084], [0.0, 0.098]], 10))


# The big newel at the foot of the flight: a blue pedestal in gilt, on it a gilt globe in a crown of leaves with a star going round.
static func _newel(k: Dictionary, at: Vector3) -> void:
	var g := FK.s(k, "mr_gilt")
	var lu := FK.s(k, "mr_lustro")
	F.board(lu, at + Vector3(0, 0.11, 0), Vector3(0.335, 0.22, 0.335), R.STONE, 0, 0.01, 0.0)
	F.board(lu, at + Vector3(0, 0.74, 0), Vector3(0.265, 1.08, 0.265), R.BLUE, 1, 0.004, 0.0)
	F.board(g, at + Vector3(0, 0.236, 0), Vector3(0.3, 0.036, 0.3), R.GILT, 0, 0.012, 0.0)
	F.board(g, at + Vector3(0, 1.275, 0), Vector3(0.295, 0.034, 0.295), R.GILT, 0, 0.012, 0.0)
	F.board(lu, at + Vector3(0, 1.325, 0), Vector3(0.335, 0.068, 0.335), R.PALE, 0, 0.012, 0.0)
	for i in 4:
		var b := Basis(Vector3.UP, PI * 0.5 * i)
		var xf := Transform3D(b, at + b * Vector3(0, 0.75, 0.1325))
		F.mitred(g, 0.2, 0.92, [[0.0, 0.0, 0.15], [0.004, 0.007, 0.1], [0.012, 0.007, 0.1], [0.016, 0.0, 0.15]], R.GILT, xf)
		R._star(g, xf, 0.075, 0.014, R.GILT)
	FK.into(g, Transform3D(Basis(), at + Vector3(0, 1.359, 0)), func(s: SurfaceTool) -> void:
		var p := [[0.1, 0.0, R.GILT], [0.1, 0.018], [0.075, 0.03], [0.04, 0.05], [0.034, 0.075], [0.05, 0.1]]
		for i in range(2, 13):   # the globe
			var a := PI * (i / 12.0 - 0.5)
			p.append([maxf(cos(a), 0.0) * 0.13, 0.225 + sin(a) * 0.13] if i > 2 else [cos(a) * 0.13, 0.225 + sin(a) * 0.13, W.al(R.GILT, 0.05), true])
		FK.turn(s, p, 20)
		FK.turn(s, [[0.128, 0.21, W.al(R.GILT, 0.3)], [0.142, 0.217], [0.142, 0.233], [0.128, 0.24]], 20))   # its band
	for i in 8:
		var t := Basis(Vector3.UP, TAU * i / 8.0)
		R._leaf_up(g, at + Vector3(0, 1.4, 0) + t * Vector3(0, 0, 0.045), 0.075, 0.13, 0.095, W.al(R.GILT, 0.05), t)


# ---------------------------------------------------------------- the balcony

static func balcony(k: Dictionary, w: float) -> void:
	var lu := FK.s(k, "mr_lustro")
	var pl := FK.s(k, "mr_plaster")
	var g := FK.s(k, "mr_gilt")
	var h := w * 0.5
	var d := DEEP * 0.5
	# the floor: pale stone between two dark borders, the one at the front under the balustrade
	var z := [-d, -d + 0.22, d - 0.44, d - 0.4, d - 0.36, d - 0.006]
	for i in 5:
		var c: Color = [DARK_STONE, TREAD, DARK_STONE, TREAD, DARK_STONE][i]
		R._flat(lu, [Vector3(-h, THICK, z[i]), Vector3(h, THICK, z[i]), Vector3(h, THICK, z[i + 1]), Vector3(-h, THICK, z[i + 1])], c, Vector3.UP, [0.2, 0.7, 0.2, 0.7, 0.4][i])
	# the front edge: a nosing of the dark stone, a gilt bead, blue with stars, cream
	F.run(lu, [[d - 0.03, 0.236, 0.55], [d - 0.006, 0.236, 0.55], [d - 0.001, 0.242, 0.55], [d - 0.001, 0.294, 0.55, true], [d - 0.006, THICK, 0.55, true], [d - 0.03, THICK - 0.002, 0.55], [d - 0.03, 0.236, 0.55, true]], -h, h, DARK_STONE)
	F.run(g, [[d - 0.04, 0.205, 0.15], [d - 0.02, 0.207, 0.1], [d - 0.011, 0.221, 0.1], [d - 0.02, 0.236, 0.15], [d - 0.04, 0.236, 0.15, true], [d - 0.04, 0.205, 0.15, true]], -h, h, R.GILT)
	F.run(lu, [[d - 0.06, 0.064, 1.0], [d - 0.032, 0.064, 1.0], [d - 0.032, 0.21, 1.0], [d - 0.06, 0.21, 1.0, true], [d - 0.06, 0.064, 1.0, true]], -h, h, R.BLUE)
	F.run(pl, [[d - 0.07, 0.0, 0.5], [d - 0.05, 0.0, 0.5], [d - 0.05, 0.02, 0.5, true], [d - 0.03, 0.034, 0.5], [d - 0.02, 0.052, 0.5], [d - 0.02, 0.064, 0.5, true], [d - 0.07, 0.066, 0.5, true], [d - 0.07, 0.0, 0.5, true]], -h, h, R.CREAM.lightened(0.12))
	var n := maxi(roundi(w / 0.75), 1)
	for i in n:
		R._star(g, Transform3D(Basis(), Vector3(-h + w * (i + 0.5) / n, 0.137, d - 0.032)), 0.05, 0.009, R.GILT, true)
	# the back and the ends
	R._flat(pl, [Vector3(-h, 0, -d), Vector3(h, 0, -d), Vector3(h, THICK, -d), Vector3(-h, THICK, -d)], R.CREAM, Vector3.FORWARD)
	for sg: float in [-1.0, 1.0]:
		R._flat(pl, [Vector3(h * sg, 0, -d), Vector3(h * sg, 0, d - 0.07), Vector3(h * sg, THICK, d - 0.07), Vector3(h * sg, THICK, -d)], R.CREAM, Vector3(sg, 0, 0))
	# under it: two rows of shallow coffers, a flower and a star by turns
	var m := maxi(roundi(w / 1.5), 1)
	var a := 0.11
	var iz := (DEEP - 0.07 - a * 2.0) * 0.5
	var cz := -0.035
	F.mitred(pl, w, DEEP - 0.07, [[0.0, 0.0, 0.5], [a, 0.0, 0.5]], R.COFFER, R._down(Vector3(0, 0, cz)))
	var ix := (w - a * 2.0) / m
	for i in m:
		for j in 2:
			var c := Vector3(-h + a + ix * (i + 0.5), 0.12, cz + iz * (j - 0.5))
			var xf := R._down(c)
			var left := F.mitred(pl, ix, iz, [[0.0, 0.12, 0.5], [0.09, 0.12, 0.5], [0.095, 0.112, 0.5, true], [0.1, 0.066, 0.5], [0.14, 0.062, 0.5, true], [0.15, 0.016, 0.5, true]], R.COFFER, xf)
			var in_ := F.mitred(g, left.x, left.y, [[0.0, 0.032, 0.15], [0.02, 0.028, 0.1], [0.03, 0.0, 0.15]], R.GILT, xf)
			R._flat(pl, [Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)].map(func(p: Vector3) -> Vector3: return c + p * Vector3(in_.x + 0.002, 0, in_.y + 0.002)), R.FIELD, Vector3.DOWN)
			if (i + j) % 2 == 0:
				R._rosette(g, xf, minf(minf(in_.x, in_.y) * 0.32, 0.26), R.GILT, 0.5)
			else:
				R._star(g, xf, minf(in_.x, in_.y) * 0.3, 0.04, R.GILT)


static func balcony_solids(w: float) -> Array:
	return [R._solid(-w * 0.5, w * 0.5, 0.0, THICK, -DEEP * 0.5, DEEP * 0.5)]


# ---------------------------------------------------------------- doors

static func doors(k: Dictionary, look: int) -> void:
	R._flat(FK.s(k, "mr_back"), [Vector3(-DOORS.x * 0.5, 0, 0), Vector3(DOORS.x * 0.5, 0, 0), Vector3(DOORS.x * 0.5, DOORS.y, 0), Vector3(-DOORS.x * 0.5, DOORS.y, 0)], R.CREAM, Vector3.FORWARD)
	if look == 0:
		_front(k)
	else:
		_loading(k)


static func doors_solids(_look: int) -> Array:
	return [R._solid(-DOORS.x * 0.5, DOORS.x * 0.5, 0.0, DOORS.y, 0.0, DOORS.z)]


# The front doors: a tall pair in blue and brass, dusk in their panes, a fan of glass over them, a brass bar across.
static func _front(k: Dictionary) -> void:
	var lu := FK.s(k, "mr_lustro")
	var pt := FK.s(k, "mr_paint")
	var br := FK.s(k, "mr_brass")
	var sky := FK.s(k, "mr_sky")
	var half := 1.52
	var top := 2.5
	var hy := DOORS.y - 0.27                                      # (under the head of the surround)
	# a surround of pale marble with a gilt line in it
	var gap := Rect2(-half, 0.0, half * 2.0, hy)
	W._frame(lu, gap, [[-0.28, 0.0, 0.0], [-0.28, 0.17, 0.0], [-0.265, 0.185, 0.0], [-0.2, 0.185, 0.0], [-0.19, 0.16, 0.0, true], [-0.07, 0.16, 0.0], [-0.06, 0.175, 0.0, true], [-0.012, 0.175, 0.0], [0.0, 0.163, 0.0], [0.0, 0.03, 0.0, true]], R.PALE)
	W._frame(FK.s(k, "mr_gilt"), gap, [[-0.145, 0.158, 0.15], [-0.141, 0.17, 0.1], [-0.119, 0.17, 0.1], [-0.115, 0.158, 0.15]], R.GILT)
	R._flat(pt, R._box4(-half - 0.01, half + 0.01, 0.0, hy + 0.01, 0.034), R.DARK, Vector3.BACK)   # (what is dark in the gaps)
	# the beam between doors and fan
	F.board(pt, Vector3(0, top + 0.05, 0.095), Vector3(half * 2.0, 0.1, 0.13), R.DOOR_BLUE, 0, 0.004, 0.0)
	F.board(br, Vector3(0, top + 0.05, 0.162), Vector3(half * 2.0 - 0.08, 0.03, 0.01), R.BRASS, 0, 0.003, 0.0)
	# the leaves
	for sg: float in [-1.0, 1.0]:
		var x0 := 0.004                                             # (from the middle out)
		var x1 := half - 0.004
		var at := func(a: float, b: float, y0: float, y1: float, z0: float, z1: float) -> Array: return [Vector3(sg * (a + b) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(b - a, y1 - y0, z1 - z0)]
		for e: Array in [[x0, 0.13, 0.012, top - 0.004, 1], [x1 - 0.14, x1, 0.012, top - 0.004, 1], [0.13, x1 - 0.14, 0.012, 0.3, 0], [0.13, x1 - 0.14, 0.92, 1.08, 0], [0.13, x1 - 0.14, top - 0.15, top - 0.004, 0]]:
			var b: Array = at.call(e[0], e[1], e[2], e[3], 0.05, 0.11)
			F.board(pt, b[0], b[1], R.DOOR_BLUE, e[4], 0.004, 0.0)
		# below: a panel in a moulding
		var pw := x1 - 0.14 - 0.13
		var c := Vector3(sg * (0.13 + pw * 0.5), 0.61, 0.0)
		var left := F.mitred(pt, pw, 0.62, [[0.0, 0.1, 0.7], [0.02, 0.092, 0.6], [0.03, 0.074, 0.8], [0.05, 0.072, 0.8, true], [0.11, 0.088, 0.8, true]], R.DOOR_BLUE, Transform3D(Basis(), c))
		R._flat(pt, R._box4(c.x - left.x * 0.5, c.x + left.x * 0.5, c.y - left.y * 0.5, c.y + left.y * 0.5, 0.088), R.DOOR_BLUE.lightened(0.05), Vector3.BACK)
		F.board(br, Vector3(sg * (x0 + x1) * 0.5, 0.155, 0.112), Vector3(x1 - x0 - 0.05, 0.25, 0.006), W.al(R.BRASS, 0.1), 0, 0.002, 0.0)
		# above: six panes, brass between them
		var y0 := 1.08
		var y1 := top - 0.15
		_dusk(sky, sg * 0.13, sg * (0.13 + pw), y0, y1, 0.07, 2, 3)
		F.mitred(br, pw, y1 - y0, [[0.0, 0.1, 0.4], [0.012, 0.1, 0.6], [0.02, 0.07, 0.5]], R.BRASS, Transform3D(Basis(), Vector3(c.x, (y0 + y1) * 0.5, 0.0)))
		R._bar(br, Vector3(c.x, (y0 + y1) * 0.5, 0.082), Vector3.BACK, Vector3.RIGHT, Vector3(0.022, y1 - y0 - 0.02, 0.024), R.BRASS)
		for j in [1, 2]:
			R._bar(br, Vector3(c.x, lerpf(y0, y1, j / 3.0), 0.08), Vector3.BACK, Vector3.UP, Vector3(0.022, pw - 0.02, 0.022), R.BRASS)
		# a tall handle, hinges
		var hx := sg * 0.068
		FK.sweep(br, [Vector3(hx, 1.16, 0.105), Vector3(hx, 1.17, 0.15), Vector3(hx, 1.2, 0.165), Vector3(hx, 1.72, 0.165), Vector3(hx, 1.75, 0.15), Vector3(hx, 1.76, 0.105)], [0.013, 0.013, 0.014, 0.014, 0.013, 0.013], W.al(R.BRASS, 0.1), 10)
		for y: float in [0.42, 1.25, 2.2]:
			FK.sweep(br, [Vector3(sg * (half - 0.004), y - 0.07, 0.116), Vector3(sg * (half - 0.004), y + 0.07, 0.116)], [0.012, 0.012], W.al(R.BRASS, 0.1), 8)
		# what holds the bar
		for x: float in [0.32, 1.18]:
			F.board(br, Vector3(sg * x, 1.0, 0.114), Vector3(0.08, 0.15, 0.012), R.BRASS, 1, 0.003, 0.0)
			F.board(br, Vector3(sg * x, 0.95, 0.15), Vector3(0.05, 0.02, 0.07), R.BRASS, 0, 0.004, 0.0)
			F.board(br, Vector3(sg * x, 0.985, 0.19), Vector3(0.05, 0.085, 0.014), R.BRASS, 0, 0.004, 0.0)
	F.board(br, Vector3(0, 1.0, 0.151), Vector3(2.78, 0.078, 0.058), W.al(R.BRASS, 0.1), 0, 0.008, 0.012)
	# the fan: glass in half an oval, gilt rays from a half sun, blue in the corners over it
	var y := top + 0.1
	var ra := Vector2(half - 0.05, hy - y - 0.05)
	var n := 40
	var g := FK.s(k, "mr_gilt")
	var on := func(i: int, s: float) -> Vector2: return Vector2(-cos(PI * i / n) * ra.x * s, y + sin(PI * i / n) * ra.y * s)
	FK.grp(sky)
	for i in n:
		var a: Vector2 = on.call(i, 1.0)
		var b: Vector2 = on.call(i + 1, 1.0)
		FK.tri(sky, [Vector3(0, y, 0.06), OUTSIDE, Vector2(40.5, 0.5)], [Vector3(a.x, a.y, 0.06), OUTSIDE, Vector2(40.5, 0.5)], [Vector3(b.x, b.y, 0.06), OUTSIDE, Vector2(40.5, 0.5)], Vector3.BACK)
	FK.grp(pt, 0.3)
	for i in n:   # the board it is cut from
		var q := []
		for e: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 1]]:
			var p: Vector2 = on.call(e[0], 1.0)
			if e[1] == 1:
				p = Vector2(p.x, hy)
			q.append([Vector3(p.x, p.y, 0.11), R.DOOR_BLUE, p])
		if i == 0 or i == n - 1:   # (out to the sides)
			var sx := -half if i == 0 else half
			var o: Vector2 = on.call(0 if i == 0 else n, 1.0)
			R._flat(pt, R._box4(minf(sx, o.x), maxf(sx, o.x), y, hy, 0.11), R.DOOR_BLUE, Vector3.BACK)
			FK.grp(pt, 0.3)
		FK.quad(pt, q[0], q[1], q[2], q[3], Vector3.BACK)
	var prof := [[1.0, 0.055], [0.992, 0.118], [1.012, 0.126], [1.03, 0.108]]
	for j in 3:
		FK.grp(g, 0.3)
		for i in n:
			var q := []
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var p: Vector2 = on.call(e[0], prof[e[1]][0])
				q.append([Vector3(p.x, p.y, prof[e[1]][1]), R.GILT, Vector2(e[0] * 0.05, prof[e[1]][1])])
			var mid: Vector2 = on.call(i, 1.0) - Vector2(0, y)
			FK.quad(g, q[0], q[1], q[2], q[3], [Vector3(-mid.x, -mid.y, 0.0), Vector3(-mid.x, -mid.y, 2.0), Vector3(mid.x, mid.y, 1.5)][j])
	for i in range(1, 8):
		var p: Vector2 = Vector2(-cos(PI * i / 8.0) * ra.x, sin(PI * i / 8.0) * ra.y)
		var dir := Vector3(p.x, p.y, 0).normalized()
		R._bar(g, Vector3(p.x * 0.56, y + p.y * 0.56, 0.08), Vector3.BACK, dir.cross(Vector3.BACK), Vector3(0.022, p.length() * 0.9, 0.04), R.GILT)
	FK.into(g, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y, 0.06)), func(s: SurfaceTool) -> void:   # the half sun (its lower half is in the beam)
		FK.turn(s, [[0.17, 0.0, R.GILT], [0.17, 0.035], [0.155, 0.045], [0.12, 0.05], [0.06, 0.066], [0.0, 0.07]], 32))


# Panes with the dusk in them, cols x rows.
static func _dusk(st: SurfaceTool, xa: float, xb: float, y0: float, y1: float, z: float, cols: int, rows: int) -> void:
	var x0 := minf(xa, xb)
	var x1 := maxf(xa, xb)
	FK.grp(st)
	for i in cols:
		for j in rows:
			var q := []
			for p: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				q.append([Vector3(lerpf(x0, x1, (i + p.x) / cols), lerpf(y0, y1, (j + p.y) / rows), z), OUTSIDE, Vector2(i + clampf(p.x, 0.0001, 0.9999), j + clampf(p.y, 0.0001, 0.9999))])
			FK.quad(st, q[0], q[1], q[2], q[3], Vector3.BACK)


# The loading door: a rolled steel shutter in a frame painted yellow and black, a box over it that the roll is in, a small switch box.
static func _loading(k: Dictionary) -> void:
	var st := FK.s(k, "x_steel")
	var pt := FK.s(k, "mr_paint")
	var half := 1.52
	var top := 2.98
	var black := Color(0.09, 0.09, 0.095, 1.0)
	# the slats, each a shallow roll
	var prof := []
	var n := 27
	var each := (top - 0.1) / n
	for i in n:
		var y := 0.1 + each * i
		prof.append_array([[0.052, y, 0.35, true], [0.074, y + each * 0.16, 0.3], [0.08, y + each * 0.42, 0.3], [0.074, y + each * 0.7, 0.3], [0.052, y + each * 0.9, 0.35, true]])
	prof.append([0.052, top, 0.35])
	F.run(st, prof, -half + 0.02, half - 0.02, W.al(STEEL, 0.3), Transform3D(), false)
	F.board(st, Vector3(0, 0.066, 0.075), Vector3(half * 2.0 - 0.05, 0.092, 0.06), W.al(STEEL.darkened(0.15), 0.3), 0, 0.006, 0.0)
	F.board(pt, Vector3(0, 0.011, 0.075), Vector3(half * 2.0 - 0.06, 0.022, 0.05), Color(0.07, 0.07, 0.075, 1.0), 0, 0.004, 0.0)
	for sg: float in [-1.0, 1.0]:   # two handles to lift it by
		FK.sweep(FK.s(k, "mr_iron"), [Vector3(sg * 0.55 - 0.08, 0.07, 0.1), Vector3(sg * 0.55 - 0.075, 0.07, 0.14), Vector3(sg * 0.55 + 0.075, 0.07, 0.14), Vector3(sg * 0.55 + 0.08, 0.07, 0.1)], [0.009, 0.009, 0.009, 0.009], R.IRON, 8)
	# the frame: guides, posts and the box, stripes on them
	for sg: float in [-1.0, 1.0]:
		F.board(st, Vector3(sg * (half - 0.005), top * 0.5, 0.075), Vector3(0.05, top, 0.11), W.al(STEEL.darkened(0.3), 0.3), 1, 0.005, 0.0)
		F.board(pt, Vector3(sg * (half + 0.15), top * 0.5, 0.0825), Vector3(0.26, top, 0.155), black, 1, 0.006, 0.0)
		_stripes(pt, Rect2(-(half + 0.27) if sg < 0.0 else half + 0.03, 0.02, 0.24, top - 0.04), 0.1645, -sg)
	F.board(pt, Vector3(0, (top + DOORS.y) * 0.5, 0.1), Vector3(DOORS.x - 0.002, DOORS.y - top - 0.002, 0.19), black, 0, 0.008, 0.0)
	_stripes(pt, Rect2(-DOORS.x * 0.5 + 0.03, top + 0.03, DOORS.x - 0.06, DOORS.y - top - 0.06), 0.1995, 1.0)
	# the switch box: a green button, a red one that is bigger
	var c := Vector3(half + 0.15, 1.3, 0.16)
	F.board(pt, c + Vector3(0, 0, 0.0145), Vector3(0.15, 0.25, 0.021), Color(0.62, 0.64, 0.62, 1.0), 0, 0.005, 0.0)
	for e: Array in [[0.06, 0.026, Color(0.13, 0.5, 0.24, 1.0)], [-0.045, 0.036, Color(0.72, 0.1, 0.08, 1.0)]]:
		FK.into(pt, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c + Vector3(0, e[0], 0.024)), func(s: SurfaceTool) -> void:
			FK.turn(s, [[float(e[1]) + 0.008, 0.0, W.al(black, 1.0)], [float(e[1]) + 0.007, 0.004], [e[1], 0.004, e[2], true], [float(e[1]) * 0.96, 0.011], [float(e[1]) * 0.6, 0.0145], [0.0, 0.0155]], 20))


# Yellow bars leaning over a black face at z.
static func _stripes(st: SurfaceTool, r: Rect2, z: float, lean: float) -> void:
	var box := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var up := r.size.y > r.size.x
	var long := r.size.y if up else r.size.x
	var wide := r.size.x if up else r.size.y
	var each := long / roundi(long / 0.3)
	var s := -wide
	while s < long + wide:
		var bar := PackedVector2Array()
		for p: Vector2 in [Vector2(s, 0), Vector2(s + each * 0.5, 0), Vector2(s + each * 0.5 + wide, wide), Vector2(s + wide, wide)]:
			var a := wide - p.y if lean < 0.0 else p.y
			bar.append(r.position + (Vector2(a, p.x) if up else Vector2(p.x, a)))
		for poly: PackedVector2Array in Geometry2D.intersect_polygons(bar, box):
			R._flat(st, Array(poly).map(func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, z)), YELLOW, Vector3.BACK)
		s += each
