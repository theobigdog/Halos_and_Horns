# What the height on Restless Acre is drawn with (acre_heights.gd says what it is and what is solid): the bell tower, the rope-bridge, the staging,
# the coffin chute, the catacomb. Built with the dungeon's kit (undercroft_shapes.gd) in its stone and its oak, so it stands well beside the wall
# and the Crooked Crypt; the slates are the crypt's. The numbers both files need are here.
extends RefCounted

const U = preload("res://scripts/undercroft_shapes.gd")
const FK = preload("res://scripts/fine_kit.gd")

const WALL := 0.75            # a color's alpha: courses of cut stone at every height (refined_masonry.gd)
const SLATE := Color(0.3, 0.33, 0.37)
const IRON := Color(0.12, 0.115, 0.11)
const BRONZE := Color(0.43, 0.31, 0.16)
const ROPE := Color(0.5, 0.42, 0.3)


static func stone(up := 0.0) -> Color:
	return Color(U.M.STONE.lightened(up) if up >= 0.0 else U.M.STONE.darkened(-up), WALL)


# ---------------------------------------------------------------- shapes more than one piece needs

# A flat wall with holes: u to the right along it, y up, `o` its corner, facing `out`. Holes are outlines (u, y), the middles of their boxes the cuts.
static func wall(b, o: Vector3, u: Vector3, up: Vector3, out: Vector3, outline: PackedVector2Array, holes: Array, col: Color) -> void:
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for p in outline:
		lo = lo.min(p)
		hi = hi.max(p)
	var cuts := [lo.x]
	for h: PackedVector2Array in holes:
		var a := INF
		var c := -INF
		for p in h:
			a = minf(a, p.x)
			c = maxf(c, p.x)
		if not cuts.any(func(x: float) -> bool: return absf(x - (a + c) * 0.5) < 0.001):
			cuts.append((a + c) * 0.5)
	cuts.append(hi.x)
	cuts.sort()
	for i in cuts.size() - 1:
		var polys: Array = Geometry2D.intersect_polygons(outline, U.rect(cuts[i], cuts[i + 1], lo.y, hi.y))
		for h: PackedVector2Array in holes:
			var next := []
			for p: PackedVector2Array in polys:
				next.append_array(Geometry2D.clip_polygons(p, h))
			polys = next
		for p: PackedVector2Array in polys:
			var ix := Geometry2D.triangulate_polygon(p)
			for t in range(0, ix.size() - 2, 3):
				var q := [p[ix[t]], p[ix[t + 1]], p[ix[t + 2]]].map(func(v: Vector2) -> Vector3: return o + u * v.x + up * v.y)
				b.tri(q[0], out, q[1], out, q[2], out, col)


# The sides of a hole through a wall, from `o` (on its one face) to `o` + deep. Edges that lie in `bare` (numbers) are left out.
static func reveal(b, hole: PackedVector2Array, o: Vector3, u: Vector3, up: Vector3, deep: Vector3, col: Color, bare := []) -> void:
	var mid := Vector2.ZERO
	for p in hole:
		mid += p / hole.size()
	for i in hole.size():
		if i in bare:
			continue
		var a := hole[i]
		var c := hole[(i + 1) % hole.size()]
		var n := Vector2(-(c - a).y, (c - a).x)
		if n.dot(mid - (a + c) * 0.5) < 0.0:
			n = -n
		var pa := o + u * a.x + up * a.y
		var pc := o + u * c.x + up * c.y
		b.face(pa, pc, pc + deep, pa + deep, col, u * n.x + up * n.y)


# An opening with a round head: foot at y0, half width r, the arch from `spring` up. Edge 0 is its foot.
static func arched(x: float, r: float, y0: float, spring: float, n := 12) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(x - r, y0), Vector2(x + r, y0)])
	for i in n + 1:
		out.append(Vector2(x + cos(PI * i / n) * r, spring + sin(PI * i / n) * r))
	return out


# A moulding round a square of half size r: prof [[height, r], ...] from its foot up, mitred at the corners.
static func ring(b, prof: Array, col: Color, gap := [], at := Vector3.ZERO) -> void:
	for i in prof.size() - 1:
		var y0: float = prof[i][0]
		var r0: float = prof[i][1]
		var y1: float = prof[i + 1][0]
		var r1: float = prof[i + 1][1]
		for side in 4:
			var out: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][side]
			var u := Vector3.UP.cross(out)
			var n := out * (y1 - y0) + Vector3.UP * (r0 - r1)
			if side == 0 and not gap.is_empty():
				b.face(at + Vector3(-r0, y0, r0), at + Vector3(gap[0], y0, r0), at + Vector3(gap[0], y1, r1), at + Vector3(-r1, y1, r1), col, n)
				b.face(at + Vector3(gap[1], y0, r0), at + Vector3(r0, y0, r0), at + Vector3(r1, y1, r1), at + Vector3(gap[1], y1, r1), col, n)
				continue
			b.face(at + out * r0 - u * r0 + Vector3.UP * y0, at + out * r0 + u * r0 + Vector3.UP * y0, at + out * r1 + u * r1 + Vector3.UP * y1, at + out * r1 - u * r1 + Vector3.UP * y1, col, n)


# A timber from a to c, `wide` across it on the level, `thick` the other way.
static func beam(b, a: Vector3, c: Vector3, wide: float, thick: float, col: Color, bev := 0.008) -> void:
	var way := (c - a).normalized()
	var side := Vector3.UP.cross(way)
	side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
	U.plank(b, (a + c) * 0.5, Vector3(wide, thick, a.distance_to(c)), 2, col, Basis(side, way.cross(side), way), bev)


static func oak(d, up := 0.0) -> Color:
	return Color(0.262, 0.212, 0.168).lightened(up + 0.1 * d.f()).darkened(0.16 * d.f())


# ---------------------------------------------------------------- the bell tower

const T_OUT := 2.4            # half its outside...
const T_IN := 2.0             # ...and its inside
const T_SHAFT := 0.8          # half the open shaft
const T_STEP := Vector2(1.6 / 6.0, 1.1 / 6.0)
const T_FLIGHT := 1.1
const T_FLOOR := 6.6          # the bell floor (six flights up)
const T_SILL := 7.55
const T_SPRING := 8.1
const T_ARCH := 1.0
const T_TOP := 9.45
const T_ROOF := 2.75
const T_TIP := 13.2
const T_LIP := 0.004           # the stones round an opening stand this far past its sides (a slit's: short of them): flush with its sides they would flicker
const T_DOOR := {"x": -1.375, "r": 0.575, "spring": 1.775}
const T_THICK := 0.32         # the stair's
const T_WAYS := [Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT, Vector3.BACK]      # which way each flight goes...
const T_OUTS := [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]      # ...and where its wall is
const T_SLITS := [[1, 2.6, 3.5], [2, 1.0, 1.9], [2, 4.1, 5.0], [3, 2.1, 3.0], [3, 4.7, 5.6], [0, 4.6, 5.5]]   # side, from, to


# A spot on flight f: s along it (0 to 1.6), y, w from the tower's middle out to the wall.
static func t_at(f: int, s: float, y: float, w: float) -> Vector3:
	return (T_WAYS[f % 4] as Vector3) * (s - T_SHAFT) + (T_OUTS[f % 4] as Vector3) * w + Vector3.UP * y


# The landing at the foot of flight f: its middle, its height.
static func t_corner(f: int) -> Vector3:
	return (T_OUTS[f % 4] as Vector3) * 1.4 - (T_WAYS[f % 4] as Vector3) * 1.4 + Vector3.UP * T_FLIGHT * f


static func t_hole(side: int) -> PackedVector2Array:
	return arched(0.0, T_ARCH, T_FLOOR if side == 2 else T_SILL, T_SPRING)


static func t_side(side: int) -> Transform3D:
	var out: Vector3 = T_OUTS[side]
	return Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), Vector3.ZERO)


static func _tower() -> Array:
	var b := U.Bag.new()          # stone
	var w := U.Bag.new()          # oak
	var sl := U.Bag.new()         # slates
	var d := U.Dice.new(311)
	var k := {}
	_tower_walls(b, d)
	_tower_stair(b, w, d)
	_tower_bells(b, w, d, k)
	_tower_roof(b, w, sl, d, k)
	_tower_door(w, d, k)
	var out := [["Stone", b.mesh(), "hung"], ["Oak", w.mesh(), "oak"], ["Slates", sl.mesh(), "slate"]]
	for m: String in k:
		out.append([m.trim_prefix("x_").capitalize(), FK.CP._end(k[m], true), m])
	return out


static func _tower_walls(b, d) -> void:
	for side in 4:
		var xf := t_side(side)
		var u := xf.basis.x
		var out := xf.basis.z
		var holes := [t_hole(side)]
		if side == 0:
			holes.append(arched(T_DOOR["x"], T_DOOR["r"], -0.1, T_DOOR["spring"]))
		for e: Array in T_SLITS:
			if e[0] == side:
				holes.append(U.rect(-0.08, 0.08, e[1], e[2]))
		wall(b, out * T_OUT, u, Vector3.UP, out, U.rect(-T_OUT, T_OUT, 0.0, T_TOP + 0.02), holes, stone(0.1))
		wall(b, out * T_IN, u, Vector3.UP, -out, U.rect(-T_IN, T_IN, 0.0, T_TOP + 0.02), holes, stone(0.02))
		b.face(out * T_IN - u * T_IN + Vector3.UP * (T_TOP + 0.02), out * T_IN + u * T_IN + Vector3.UP * (T_TOP + 0.02), out * T_OUT + u * T_OUT + Vector3.UP * (T_TOP + 0.02), out * T_OUT - u * T_OUT + Vector3.UP * (T_TOP + 0.02), stone(0.0), Vector3.UP)
		for h: PackedVector2Array in holes:
			reveal(b, h, out * T_IN, u, Vector3.UP, out * (T_OUT - T_IN), Color(stone(0.06), U.HEWN))
		# the slits' stones: one either side, a lintel, a sill
		for e: Array in T_SLITS:
			if e[0] != side:
				continue
			var m: float = (e[1] + e[2]) * 0.5
			for s: float in [-1.0, 1.0]:
				for q: Array in [[e[1], m, 0.17], [m, e[2], 0.24]]:
					U.prism(b, U.rect(s * (0.08 + T_LIP), s * (0.08 + float(q[2])), q[0], q[1]), T_OUT - 0.02, T_OUT + 0.035, 0.012, U.tone(d.f(), 0.14), xf, [], Vector2.ZERO, false)
			U.prism(b, U.rect(-0.36, 0.36, e[2] + T_LIP, e[2] + 0.2), T_OUT - 0.02, T_OUT + 0.045, 0.012, U.tone(d.f(), 0.14), xf, [], Vector2.ZERO, false)
			U.prism(b, U.rect(-0.3, 0.3, e[1] - 0.13, e[1] - T_LIP), T_OUT - 0.02, T_OUT + 0.055, 0.012, U.tone(d.f(), 0.14), xf, [], Vector2.ZERO, false)
		# the belfry's arches: wedges over jambs, a coped parapet under three of them
		var o := {"r": T_ARCH, "spring": T_SPRING, "rise": T_ARCH}
		const N := 11
		for i in N:
			var key := i == N / 2
			U.prism(b, U._wedge(o, PI * i / N, PI * (i + 1) / N, 0.34 if key else d.r(0.25, 0.3)), T_IN - 0.02, T_OUT + (0.07 if key else d.r(0.03, 0.045)), 0.016, U.tone(d.f(), 0.2 if key else 0.12), xf)
		var foot := T_FLOOR if side == 2 else T_SILL
		for s: float in [-1.0, 1.0]:
			var n := 4 if side == 2 else 2
			for i in n:
				U.prism(b, U.rect(s * (T_ARCH - T_LIP), s * (T_ARCH + [0.3, 0.2][i % 2]), lerpf(foot, T_SPRING - 0.1, float(i) / n), lerpf(foot, T_SPRING - 0.1, (i + 1.0) / n)), T_IN - 0.015, T_OUT + 0.035, 0.014, U.tone(d.f(), 0.1), xf)
			U.prism(b, U.rect(s * (T_ARCH - 0.03), s * (T_ARCH + 0.34), T_SPRING - 0.1, T_SPRING), T_IN - 0.04, T_OUT + 0.06, 0.014, U.tone(d.f(), 0.18), xf)
		if side != 2:
			U.prism(b, U.rect(-T_ARCH, T_ARCH, T_SILL - 0.11, T_SILL + T_LIP), T_IN - 0.05, T_OUT + 0.08, 0.018, U.tone(d.f(), 0.18), xf)
	# the corners' stones, long and short by turns
	var y := 0.6
	var i := 0
	while y < T_TOP - 0.45:
		var y1 := minf(y + 0.36 + 0.03 * ((i * 7) % 3), T_TOP - 0.3)
		for c in 4:
			var sx := 1.0 if c in [1, 2] else -1.0
			var sz := 1.0 if c < 2 else -1.0
			var long := (i + c) % 2 == 0
			U.box(b, sx * (T_OUT + 0.035), sx * (T_OUT - (0.56 if long else 0.33)), y, y1, sz * (T_OUT + 0.035), sz * (T_OUT - (0.33 if long else 0.56)), 0.018, U.tone(d.f(), 0.13))
		y = y1
		i += 1
	# the foot, a course under the belfry, the cornice: each slopes too steeply to stand on
	ring(b, [[0.0, T_OUT + 0.16], [0.34, T_OUT + 0.16], [0.6, T_OUT - 0.01]], Color(stone(0.12), U.HEWN), [-2.22, -0.53])
	ring(b, [[6.18, T_OUT - 0.01], [6.24, T_OUT + 0.1], [6.3, T_OUT + 0.1], [6.5, T_OUT - 0.01]], Color(stone(0.16), U.HEWN))
	ring(b, [[9.12, T_OUT - 0.01], [9.2, T_OUT + 0.09], [9.28, T_OUT + 0.09], [9.34, T_OUT + 0.19], [9.47, T_OUT + 0.19]], Color(stone(0.16), U.HEWN))
	# the doorway's stones
	var xf := Transform3D(Basis(), Vector3(T_DOOR["x"], 0, 0))
	var o := {"r": T_DOOR["r"], "spring": T_DOOR["spring"], "rise": T_DOOR["r"]}
	for j in 9:
		U.prism(b, U._wedge(o, PI * j / 9.0, PI * (j + 1) / 9.0, 0.33 if j == 4 else d.r(0.24, 0.285)), T_IN - 0.02, T_OUT + (0.1 if j == 4 else 0.065), 0.014, U.tone(d.f(), 0.2 if j == 4 else 0.12), xf)
	for s: float in [-1.0, 1.0]:
		var ys := [0.0, 0.52, 0.86, 1.36, T_DOOR["spring"]]
		for j in 4:
			U.prism(b, U.rect(s * (0.575 - T_LIP), s * (0.575 + [0.3, 0.2, 0.28, 0.2][j]), ys[j], ys[j + 1]), T_IN - 0.015, T_OUT + (0.19 if j == 0 else 0.06), 0.015, U.tone(d.f(), 0.1), xf)


static func _tower_stair(b, w, d) -> void:
	# the floor inside, and the doorstep
	b.face(Vector3(-T_OUT, 0, -T_OUT), Vector3(T_OUT, 0, -T_OUT), Vector3(T_OUT, 0, T_OUT), Vector3(-T_OUT, 0, T_OUT), stone(-0.1), Vector3.DOWN)
	for i in 5:
		for j in 5:
			U.cell(b, [Vector3(-2.02 + 0.808 * i, 0.03, -2.02 + 0.808 * j), Vector3(-2.02 + 0.808 * (i + 1), 0.03, -2.02 + 0.808 * j), Vector3(-2.02 + 0.808 * (i + 1), 0.03, -2.02 + 0.808 * (j + 1)),
					Vector3(-2.02 + 0.808 * i, 0.03, -2.02 + 0.808 * (j + 1))], Vector3.UP, 0.012, 0.018, U.tone(d.f(), 0.0))
	U.box(b, T_DOOR["x"] - 0.56, T_DOOR["x"] + 0.56, 0.0, 0.05, 1.99, 2.72, 0.015, U.tone(0.3, 0.1))
	for f in 6:
		var y0 := T_FLIGHT * f
		var way: Vector3 = T_WAYS[f % 4]
		var wall_w := T_IN + 0.03
		var under := func(s: float) -> float: return 0.0 if f < 2 else y0 - T_THICK + T_FLIGHT * s / 1.6
		# the treads: a worn stone each
		for i in range(1 if f == 0 else 0, 6):   # (the first lies level with the landing)
			var s0 := T_STEP.x * i - (0.02 if i > 0 else 0.0)
			var s1 := T_STEP.x * (i + 1) + 0.03
			var y := y0 + T_STEP.y * i
			var c := []
			for q in U.CORNERS:
				c.append(t_at(f, s1 if q & 1 else s0, y if q & 2 else y - T_STEP.y - 0.02, wall_w if q & 4 else T_SHAFT))
			U.block(b, c, 0.014, U.tone(d.f(), 0.05), [5])
		# the body under them
		var body := PackedVector2Array([Vector2(0, under.call(0.0)), Vector2(0, y0 - 0.03)])
		for i in range(1, 7):
			body.append(Vector2(T_STEP.x * i + 0.01, y0 + T_STEP.y * (i - 1) - 0.03))
			if i < 6:
				body.append(Vector2(T_STEP.x * i + 0.01, y0 + T_STEP.y * i - 0.03))
		body.append(Vector2(1.6, under.call(1.6)))
		wall(b, (T_OUTS[f % 4] as Vector3) * (T_SHAFT + 0.012) - way * T_SHAFT, way, Vector3.UP, -(T_OUTS[f % 4] as Vector3), body, [], stone(0.0))
		if f >= 2:
			b.face(t_at(f, 0.0, under.call(0.0), T_SHAFT + 0.012), t_at(f, 1.6, under.call(1.6), T_SHAFT + 0.012), t_at(f, 1.6, under.call(1.6), wall_w), t_at(f, 0.0, under.call(0.0), wall_w), Color(stone(-0.05), U.HEWN), Vector3.DOWN)
		# the landing at its head
		var at := t_corner(f + 1)
		var low := 0.0 if f < 2 else at.y - T_THICK
		var c0 := Vector3(signf(at.x), 0, signf(at.z))
		var xs := [minf(c0.x * T_SHAFT, c0.x * wall_w), maxf(c0.x * T_SHAFT, c0.x * wall_w)]
		var zs := [minf(c0.z * T_SHAFT, c0.z * wall_w), maxf(c0.z * T_SHAFT, c0.z * wall_w)]
		U.box(b, xs[0], xs[1], at.y - 0.16, at.y, zs[0], zs[1], 0.014, U.tone(d.f(), 0.08))
		if f < 5 or low < at.y - 0.17:
			for e: Array in [[Vector3.LEFT, xs[0] + 0.012], [Vector3.RIGHT, xs[1] - 0.012], [Vector3.FORWARD, zs[0] + 0.012], [Vector3.BACK, zs[1] - 0.012]]:
				var n: Vector3 = e[0]
				if n.dot(c0) > 0.0:
					continue   # (in the wall)
				var u := Vector3.UP.cross(n)
				var foot := Vector3(e[1], 0, (zs[0] + zs[1]) * 0.5) if n.x != 0.0 else Vector3((xs[0] + xs[1]) * 0.5, 0, e[1])
				wall(b, foot, u, Vector3.UP, n, U.rect(-0.6, 0.6, low, at.y - 0.15), [], stone(0.0))
			if f >= 2:
				b.face(Vector3(xs[0], low, zs[0]), Vector3(xs[1], low, zs[0]), Vector3(xs[1], low, zs[1]), Vector3(xs[0], low, zs[1]), Color(stone(-0.05), U.HEWN), Vector3.DOWN)
	# a post at each corner of the shaft, two rails along every flight
	for e: Array in t_posts():
		beam(w, Vector3(e[0], e[3], e[1]), Vector3(e[0], e[2], e[1]), 0.12, 0.12, oak(d), 0.012)
	for e: Array in t_rails():
		beam(w, e[0], e[1], 0.05, 0.1 if e[2] else 0.07, oak(d, 0.05), 0.01)


# [x, z, how high, from where]. (The last one, by the wall, only from the bell floor up: further down it stood in the stair, and a skull caught on it.)
static func t_posts() -> Array:
	return [[0.72, 0.72, 6.62, 0.0], [0.72, -0.72, 7.7, 0.0], [-0.72, -0.72, 6.42, 0.0], [-0.72, 0.72, 7.7, 0.0], [-0.72, 1.94, 7.7, T_FLOOR - 0.06]]


# [from, to, is it the upper one]
static func t_rails() -> Array:
	var out := []
	for f in 6:
		for up: float in [0.5, 0.95]:
			var y := T_FLIGHT * f + up
			out.append([t_at(f, 0.1, y + T_FLIGHT * 0.1 / 1.6, 0.74), t_at(f, 1.5, y + T_FLIGHT * 1.5 / 1.6, 0.74), up > 0.9])
	for up: float in [0.5, 0.95]:
		out.append([Vector3(-0.72, T_FLOOR + up, 0.74), Vector3(-0.72, T_FLOOR + up, 1.94), up > 0.9])
	return out


static func _tower_bells(b, w, d, k: Dictionary) -> void:
	# the boards: along the far wall, then along the west one, over joists
	for i in 6:
		var z := -1.98 + 0.2 * (i + 0.5)
		U.plank(w, Vector3(-0.6, T_FLOOR - 0.035, z), Vector3(2.8, 0.07, 0.192), 0, oak(d), Basis(), 0.006)
		var x := -1.98 + 0.2 * (i + 0.5)
		U.plank(w, Vector3(x, T_FLOOR - 0.035, 0.605), Vector3(0.192, 0.07, 2.8), 2, oak(d), Basis(), 0.006)
	beam(w, Vector3(-2.05, T_FLOOR - 0.15, -0.9), Vector3(0.85, T_FLOOR - 0.15, -0.9), 0.14, 0.16, oak(d, -0.05))
	beam(w, Vector3(-0.9, T_FLOOR - 0.15, -0.83), Vector3(-0.9, T_FLOOR - 0.15, 2.05), 0.14, 0.16, oak(d, -0.05))
	# the beam, its straps, the bell
	beam(w, Vector3(0, 9.3, -2.1), Vector3(0, 9.3, 2.1), 0.22, 0.24, oak(d))
	FK.into(FK.s(k, "x_coin"), Transform3D(Basis(), Vector3(0, 8.38, 0)), func(t: SurfaceTool) -> void:
		var dark := BRONZE.darkened(0.45)
		FK.turn(t, [[0.5, 0.06, dark], [0.545, 0.0, BRONZE], [0.575, 0.03], [0.55, 0.08], [0.545, 0.1, BRONZE.darkened(0.2), true], [0.475, 0.2, BRONZE], [0.415, 0.36], [0.375, 0.52, BRONZE, true], [0.385, 0.535], [0.375, 0.55, BRONZE, true],
				[0.345, 0.64], [0.27, 0.73], [0.12, 0.78], [0.0, 0.79]], 32, 0.3)
		FK.turn(t, [[0.0, 0.74, dark], [0.25, 0.7], [0.33, 0.6], [0.385, 0.36], [0.445, 0.2], [0.5, 0.06]], 32, 0.3))
	FK.into(FK.s(k, "x_iron"), Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
		for s: float in [-1.0, 1.0]:
			FK.sweep(t, [Vector3(s * 0.075, 9.1, 0), Vector3(s * 0.135, 9.2, 0), Vector3(s * 0.135, 9.4, 0), Vector3(s * 0.09, 9.437, 0)], [Vector2(0.03, 0.012), Vector2(0.03, 0.012), Vector2(0.03, 0.012), Vector2(0.03, 0.012)], IRON, 6, 0.1, Vector3.BACK)
		FK.sweep(t, [Vector3(0, 9.12, 0), Vector3(0.01, 8.8, 0.01), Vector3(0.02, 8.5, 0.0)], [0.02, 0.022, 0.03], IRON, 8, 0.2)
		FK.into(t, Transform3D(Basis(), Vector3(0.02, 8.47, 0)), func(q: SurfaceTool) -> void: FK.egg(q, Vector3(0.075, 0.085, 0.075), IRON, 8, 10, 0.4)))
	# its rope down the shaft, a striped grip for the hands
	var way := []
	for i in 15:
		var t := i / 14.0
		way.append(Vector3(0.02 + 0.05 * sin(t * 5.0), lerpf(8.46, 1.15, t), 0.04 * sin(t * 7.0 + 1.0)))
	FK.into(FK.s(k, "x_rope"), Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
		FK.sweep(t, way, way.map(func(_p: Vector3) -> float: return 0.016), ROPE, 7, 0.6)
		var end: Vector3 = way[14]
		FK.sweep(t, [end + Vector3(0, 0.02, 0), end + Vector3(0, -0.06, 0), end + Vector3(0.0, -0.12, 0)], [0.018, 0.045, 0.012], ROPE.darkened(0.1), 8, 0.7))


static func _tower_roof(b, w, sl, d, k: Dictionary) -> void:
	# boards overhead, out to the eaves
	for i in 22:
		var z := -T_ROOF + 0.25 * (i + 0.5)
		U.plank(w, Vector3(0, T_TOP + 0.02, z), Vector3(T_ROOF * 2.0 - 0.02, 0.03, 0.243), 0, oak(d, -0.06))
	var y0 := T_TOP + 0.035
	var y1 := y0 + 0.09
	var tip := Vector3(0, T_TIP, 0)
	for side in 4:
		var out: Vector3 = T_OUTS[side]
		var u := Vector3.UP.cross(out)
		var n := (out * (T_TIP - y1) + Vector3.UP * T_ROOF).normalized()
		var a := out * T_ROOF - u * T_ROOF
		var c := out * T_ROOF + u * T_ROOF
		sl.face(a + Vector3.UP * y0, c + Vector3.UP * y0, c + Vector3.UP * y1, a + Vector3.UP * y1, SLATE.darkened(0.25), out)
		sl.tri(a + Vector3.UP * y1, n, c + Vector3.UP * y1, n, tip, n, SLATE.darkened(0.05 * (side % 2)))
	sl.face(Vector3(-T_ROOF, y0, -T_ROOF), Vector3(T_ROOF, y0, -T_ROOF), Vector3(T_ROOF, y0, T_ROOF), Vector3(-T_ROOF, y0, T_ROOF), SLATE.darkened(0.3), Vector3.DOWN)
	# lead along the four hips
	FK.into(FK.s(k, "x_pewter"), Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
		for c in 4:
			var foot := Vector3(T_ROOF * (1.0 if c in [1, 2] else -1.0), y1, T_ROOF * (1.0 if c < 2 else -1.0))
			FK.sweep(t, [foot * Vector3(1.004, 1, 1.004), foot.lerp(tip, 0.5), tip], [0.055, 0.05, 0.045], Color(0.3, 0.32, 0.35), 8, 0.1 * c)
		FK.into(t, Transform3D(Basis(), Vector3(0, T_TIP - 0.25, 0)), func(q: SurfaceTool) -> void:
			FK.turn(q, [[0.2, -0.02, Color(0.3, 0.32, 0.35)], [0.1, 0.24], [0.075, 0.3], [0.11, 0.36], [0.13, 0.42], [0.1, 0.49], [0.03, 0.54], [0.0, 0.54]], 16, 0.3)))
	# the vane: a ring for the blessed, two horns for the damned
	var top := T_TIP + 0.27
	FK.into(FK.s(k, "x_iron"), Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
		FK.sweep(t, [Vector3(0, top, 0), Vector3(0, top + 1.05, 0)], [0.024, 0.014], IRON, 8, 0.2)
		for s: float in [-1.0, 1.0]:
			var pts := []
			for i in 9:
				var q := i / 8.0
				pts.append(Vector3(0, top + 0.42 + 0.3 * q * q + 0.06 * q, s * (0.03 + 0.42 * sin(q * 1.75))))
			FK.sweep(t, pts, [0.03, 0.036, 0.036, 0.034, 0.03, 0.025, 0.019, 0.012, 0.003], IRON, 8, 0.3, Vector3.UP))
	FK.into(FK.s(k, "x_coin"), Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, top + 1.13, 0)), func(t: SurfaceTool) -> void:
		var pts := []
		for i in 25:
			pts.append(Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * 0.2)
		FK.sweep(t, pts, pts.map(func(_p: Vector3) -> float: return 0.022), Color(0.72, 0.56, 0.24), 8, 0.4, Vector3.UP, false))


# The door, flung wide: its leaf lies back against the wall.
static func _tower_door(w, d, k: Dictionary) -> void:
	var x0 := -0.72
	for i in 5:
		var a := x0 + 0.228 * i
		var m := (a + 0.114 - (x0 + 0.57)) / 0.57
		var h: float = T_DOOR["spring"] + 0.56 * sqrt(maxf(1.0 - m * m, 0.0)) - 0.06
		U.plank(w, Vector3(a + 0.114, 0.07 + h * 0.5, 2.61), Vector3(0.222, h, 0.05), 1, oak(d, 0.06), Basis(), 0.007)
	for y: float in [0.42, 1.5]:
		U.plank(w, Vector3(x0 + 0.57, y, 2.655), Vector3(1.06, 0.15, 0.04), 0, oak(d), Basis(), 0.008)
	FK.into(FK.s(k, "x_iron"), Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
		for y: float in [0.42, 1.5]:
			FK.chunk(t, Vector3(x0 + 0.45, y, 2.68), Vector3(0.95, 0.055, 0.014), 0.005, IRON)
			FK.sweep(t, [Vector3(x0 - 0.03, y - 0.06, 2.65), Vector3(x0 - 0.03, y + 0.06, 2.65)], [0.022, 0.022], IRON, 8, 0.2)
			for i in 4:
				FK.into(t, Transform3D(Basis(), Vector3(x0 + 0.08 + 0.27 * i, y, 2.687)), func(q: SurfaceTool) -> void: FK.egg(q, Vector3(0.018, 0.018, 0.01), IRON, 4, 6, 0.1)))


# ---------------------------------------------------------------- the rope-bridge

# Along x, its ends level at B_END over its foot; the planks hang B_SAG lower in the middle.
const B_LONG := 7.35
const B_END := 0.65
const B_SAG := 0.45
const B_WIDE := 1.25          # the planks; the ropes hang a little wider
const B_SIDE := 0.68          # ...here
const B_LOW := 0.42           # the low rope, over the planks; the hand rope is at B_HAND
const B_HAND := 0.98


static func b_y(x: float) -> float:
	var t := clampf(2.0 * x / B_LONG, -1.0, 1.0)
	return B_END - B_SAG * (1.0 - t * t)


static func _sheets(named: Array, k: Dictionary) -> Array:
	var out := named
	for m: String in k:
		out.append([m.trim_prefix("x_").capitalize(), FK.CP._end(k[m], true), m])
	return out


static func _rope(t: SurfaceTool, pts: Array, r: float, dark := 0.0, sides := 6) -> void:
	FK.sweep(t, pts, pts.map(func(_p: Vector3) -> float: return r), ROPE.darkened(dark), sides, 0.6)


# A few turns of rope round an upright post.
static func _lashing(t: SurfaceTool, at: Vector3, half: float, turns: int, r := 0.016) -> void:
	for i in turns:
		var y := at.y + (i - (turns - 1) * 0.5) * r * 1.9
		var pts := []
		for q in 9:
			var a := TAU * (q + 0.5) / 8.0
			var v := Vector2(cos(a), sin(a))
			v = v / maxf(absf(v.x), absf(v.y)) * (half + r * 0.6)
			pts.append(Vector3(at.x + v.x, y + 0.006 * (q % 2), at.z + v.y))
		_rope(t, pts, r, 0.1 * (i % 2), 5)


static func _bridge() -> Array:
	var w := U.Bag.new()
	var d := U.Dice.new(77)
	var k := {}
	const N := 31
	var step := B_LONG / N
	for i in N:
		var x := -B_LONG * 0.5 + step * (i + 0.5)
		var ends := i == 0 or i == N - 1
		var y := b_y(x) - 0.021
		var up := Vector3(b_y(x - 0.05) - b_y(x + 0.05), 0.1, 0).normalized()
		var wry := 0.0 if ends else d.r(-0.035, 0.035)
		var bas := Basis(Vector3(up.y, -up.x, 0), up, Vector3.BACK).rotated(up, wry)
		var wide := B_WIDE + (0.0 if ends else d.r(0.0, 0.1))
		var gone := 0.0
		if i == 12:
			gone = 0.34       # (broken off short: one looks down through there; what is solid is whole)
		U.plank(w, Vector3(x, y - 0.004 * d.f(), (gone * 0.5 if i == 12 else d.r(-0.03, 0.03))), Vector3(step - d.r(0.03, 0.055), 0.042, wide - gone), 2, oak(d, 0.03), bas, 0.008)
	# the posts at both ends, a tie across their feet
	for s: float in [-1.0, 1.0]:
		var x := s * (B_LONG * 0.5 + 0.12)
		for z: float in [-0.74, 0.74]:
			beam(w, Vector3(x, B_END - 0.02, z), Vector3(x, B_END + 1.24, z), 0.12, 0.12, oak(d), 0.014)
			U.plank(w, Vector3(x, B_END + 1.262, z), Vector3(0.155, 0.045, 0.155), 0, oak(d, -0.04), Basis(), 0.01)
		beam(w, Vector3(x, B_END + 0.012, -0.9), Vector3(x, B_END + 0.012, 0.9), 0.11, 0.07, oak(d, -0.03), 0.014)
	FK.into(FK.s(k, "x_rope"), Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
		for z: float in [-1.0, 1.0]:
			var under := []
			var low := []
			var hand := []
			for i in 17:
				var x := lerpf(-B_LONG * 0.5 - 0.06, B_LONG * 0.5 + 0.06, i / 16.0)
				var end := maxf(absf(x) / (B_LONG * 0.5), 0.0)
				under.append(Vector3(x, b_y(x) - 0.075, z * 0.5))
				low.append(Vector3(x, b_y(x) + B_LOW - 0.03 * (1.0 - end * end), z * B_SIDE))
				hand.append(Vector3(x, b_y(x) + B_HAND - 0.07 * (1.0 - end * end), z * (B_SIDE + 0.02)))
			_rope(t, under, 0.032, 0.15, 7)
			_rope(t, low, 0.019)
			_rope(t, hand, 0.028, 0.0, 7)
			# the hangers, down round the planks' ends and up to the next
			for i in 13:
				var x := lerpf(-B_LONG * 0.5 + 0.28, B_LONG * 0.5 - 0.28, i / 12.0)
				var e := absf(x) / (B_LONG * 0.5)
				var y := b_y(x)
				var lean := d.r(-0.05, 0.05)
				_rope(t, [Vector3(x + lean, y + B_HAND - 0.07 * (1.0 - e * e), z * (B_SIDE + 0.02)), Vector3(x + lean * 0.5, y + B_LOW - 0.03 * (1.0 - e * e), z * (B_SIDE + 0.012)), Vector3(x, y - 0.02, z * (B_WIDE * 0.5 + 0.06)), Vector3(x, y - 0.08, z * 0.5)], 0.0125, 0.08, 5)
				_lashing(t, Vector3(x + lean, y + B_HAND - 0.07 * (1.0 - e * e) - 0.012, z * (B_SIDE + 0.02)), 0.022, 2, 0.012)
			for s: float in [-1.0, 1.0]:
				var at := Vector3(s * (B_LONG * 0.5 + 0.12), 0, z * 0.74)
				_lashing(t, at + Vector3.UP * (B_END + B_HAND), 0.06, 4, 0.02)
				_lashing(t, at + Vector3.UP * (B_END + B_LOW), 0.06, 2)
				_lashing(t, at + Vector3.UP * (B_END + 0.09), 0.06, 3, 0.02)
			# a loose end that hangs
			_rope(t, [Vector3(-3.72, B_END + 0.94, z * 0.82), Vector3(-3.7, B_END + 0.75, z * 0.845), Vector3(-3.71, B_END + 0.5, z * 0.84)], 0.014, 0.0, 5))
	return _sheets([["Oak", w.mesh(), "oak"]], k)


# ---------------------------------------------------------------- the deck on the crypt's roof

# Its foot is the crypt's terrace; x and z from its middle, west (-x) to the bridge, its east edge runs into the slates.
const D_X := 1.45
const D_Z := 1.325
const D_TOP := 3.95
const D_BRIDGE := [-0.365, 1.115]      # the bridge's posts on its west edge, z
const D_WALK := [-2.32, -1.5, -2.475, -0.575, 0.15]   # a plank walk past the ladder, hung on the terrace's wall: x, x, z, z, its top
const D_LADDER := -0.42                # the north edge is open from the west corner to here (x)
const D_CHUTE := [-1.12, 0.12]         # ...and the south edge between these


static func d_rail_posts() -> Array:
	return [Vector2(-D_X + 0.08, -D_Z + 0.08), Vector2(-D_X + 0.08, D_BRIDGE[0] - 0.13), Vector2(D_LADDER + 0.07, -D_Z + 0.08), Vector2(1.0, -D_Z + 0.08), Vector2(D_CHUTE[1] + 0.1, D_Z - 0.08), Vector2(1.0, D_Z - 0.08)]


# [from, to, is it the upper one]
static func d_rails() -> Array:
	var p := d_rail_posts()
	var out := []
	for e: Array in [[p[0], p[1]], [p[2], p[3]], [p[4], p[5]]]:
		for up: float in [0.5, 0.95]:
			out.append([Vector3(e[0].x, D_TOP + up, e[0].y), Vector3(e[1].x, D_TOP + up, e[1].y), up > 0.9])
	return out


static func _staging() -> Array:
	var w := U.Bag.new()
	var d := U.Dice.new(1207)
	var k := {}
	for i in 12:
		var x := -D_X + 2.9 / 12.0 * (i + 0.5)
		var out := d.r(0.0, 0.05)
		U.plank(w, Vector3(x, D_TOP - 0.026 - 0.004 * d.f(), d.r(-0.02, 0.02)), Vector3(2.9 / 12.0 - 0.012, 0.052, D_Z * 2.0 + out), 2, oak(d, 0.02), Basis(), 0.008)
	for z: float in [-1.2, 0.0, 1.2]:
		beam(w, Vector3(-D_X - 0.07, D_TOP - 0.125, z), Vector3(1.3, D_TOP - 0.125, z), 0.13, 0.145, oak(d, -0.03), 0.012)
		# a chock on the slates under each
		beam(w, Vector3(0.45, D_TOP - 0.85, z), Vector3(0.45, D_TOP - 0.19, z), 0.14, 0.14, oak(d, -0.05), 0.012)
	for z: float in [-1.2, 1.2]:
		beam(w, Vector3(-D_X + 0.16, 0.0, z), Vector3(-D_X + 0.16, D_TOP - 0.19, z), 0.16, 0.16, oak(d), 0.016)
		U.plank(w, Vector3(-D_X + 0.16, 0.045, z), Vector3(0.28, 0.09, 0.28), 0, oak(d, -0.05), Basis(), 0.014)
		beam(w, Vector3(-D_X + 0.2, D_TOP - 1.15, z), Vector3(-0.5, D_TOP - 0.2, z), 0.1, 0.11, oak(d, -0.02), 0.012)
	beam(w, Vector3(-D_X + 0.16, D_TOP - 0.255, -1.35), Vector3(-D_X + 0.16, D_TOP - 0.255, 1.35), 0.13, 0.13, oak(d, -0.02), 0.012)
	for s: float in [-1.0, 1.0]:
		beam(w, Vector3(-D_X + 0.16, D_TOP - 1.2, s * 1.15), Vector3(-D_X + 0.16, D_TOP - 0.3, s * 0.45), 0.1, 0.1, oak(d, 0.02), 0.012)
	for p: Vector2 in d_rail_posts():
		beam(w, Vector3(p.x, D_TOP - 0.02, p.y), Vector3(p.x, D_TOP + 1.05, p.y), 0.1, 0.1, oak(d), 0.014)
	for e: Array in d_rails():
		var over: Vector3 = ((e[1] as Vector3) - e[0]).normalized() * 0.11
		beam(w, e[0] - over, e[1] + over, 0.05, 0.1 if e[2] else 0.07, oak(d, 0.05), 0.01)
	# the plank walk beside the ladder (whose back shut the terrace to whoever came from the front)
	for i in 9:
		var deep: float = (D_WALK[3] - D_WALK[2]) / 9.0
		U.plank(w, Vector3((D_WALK[0] + D_WALK[1]) * 0.5 - d.r(0.0, 0.03), D_WALK[4] - 0.026 - 0.004 * d.f(), D_WALK[2] + deep * (i + 0.5)), Vector3(D_WALK[1] - D_WALK[0], 0.052, deep - 0.012), 0, oak(d, 0.02), Basis(), 0.008)
	for z: float in [D_WALK[2] + 0.18, (D_WALK[2] + D_WALK[3]) * 0.5, D_WALK[3] - 0.18]:
		beam(w, Vector3(D_WALK[0] + 0.03, D_WALK[4] - 0.11, z), Vector3(-1.62, D_WALK[4] - 0.11, z), 0.1, 0.11, oak(d, -0.03), 0.012)
		beam(w, Vector3(D_WALK[0] + 0.1, D_WALK[4] - 0.14, z), Vector3(-1.66, D_WALK[4] - 0.72, z), 0.08, 0.08, oak(d, -0.02), 0.01)
	FK.into(FK.s(k, "x_iron"), Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
		for z: float in [-1.2, 1.2]:
			for y: float in [D_TOP - 0.2, D_TOP - 1.13]:
				FK.chunk(t, Vector3(-D_X + 0.16, y, z), Vector3(0.18, 0.05, 0.18), 0.006, IRON)
			for q: float in [-0.9, -0.1, 0.55]:
				FK.into(t, Transform3D(Basis(), Vector3(q, D_TOP + 0.001, z)), func(e: SurfaceTool) -> void: FK.egg(e, Vector3(0.016, 0.006, 0.016), IRON, 3, 6, 0.1)))
	FK.into(FK.s(k, "x_rope"), Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
		for p: Vector2 in d_rail_posts():
			_lashing(t, Vector3(p.x, D_TOP + 0.95, p.y), 0.062, 3, 0.013))
	return _sheets([["Oak", w.mesh(), "oak"]], k)


# ---------------------------------------------------------------- the coffin chute

# Down along +z from C_TOP; z from its top edge. Steeper than anybody stands on, rounded in at the top and out at the foot.
const C_TOP := 6.6
const C_FOOT := 0.26
const C_STEEP := 60.0
const C_IN := 0.7             # the two bends' radii
const C_OUT := 1.9
const C_END := 8.0            # its slope at the very foot
const C_WIDE := 1.15          # clear between the boards
const C_BOARD := 0.3


# [[z, y], ...] from the top to the foot, six places in the first bend, eight in the last.
static func c_way() -> PackedVector2Array:
	var a := deg_to_rad(C_STEEP)
	var e := deg_to_rad(C_END)
	var out := PackedVector2Array()
	for i in 7:
		var q := a * i / 6.0
		out.append(Vector2(C_IN * sin(q), C_TOP - C_IN * (1.0 - cos(q))))
	var fall := C_OUT * (cos(e) - cos(a))
	var at := out[6]
	var down := at.y - C_FOOT - fall
	at += Vector2(down / tan(a), -down)
	out.append(at)
	for i in range(1, 9):
		var q := lerpf(a, e, i / 8.0)
		out.append(at + Vector2(C_OUT * (sin(a) - sin(q)), -C_OUT * (cos(q) - cos(a))))
	return out


static func c_long() -> float:
	var w := c_way()
	return w[w.size() - 1].x


static func _chute() -> Array:
	var w := U.Bag.new()
	var d := U.Dice.new(613)
	var k := {}
	var way := c_way()
	var half := c_long() * 0.5
	var put := func(p: Vector2, x: float, up: float, n: Vector2) -> Vector3: return Vector3(x, p.y + n.y * up, p.x + n.x * up - half)
	# which way is up at each place along it
	var ns := []
	for i in way.size():
		var t := (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]).normalized()
		ns.append(Vector2(-t.y, t.x))
	# its bed, five boards side by side, worn pale by what went down; its sides, a low board each
	for j in 5:
		var x0 := -C_WIDE * 0.5 + C_WIDE / 5.0 * j + 0.004
		var col := oak(d, 0.1)
		for i in way.size() - 1:
			if i == 6:
				col = oak(d, 0.1)
			_board(w, put.call(way[i], x0, 0.0, ns[i]), put.call(way[i + 1], x0, 0.0, ns[i + 1]), Vector3.RIGHT * (C_WIDE / 5.0 - 0.008), put.call(Vector2.ZERO, 0, -0.045, ns[i]) - put.call(Vector2.ZERO, 0, 0, ns[i]), put.call(Vector2.ZERO, 0, -0.045, ns[i + 1]) - put.call(Vector2.ZERO, 0, 0, ns[i + 1]), col, i == 0, i == way.size() - 2)
	for s: float in [-1.0, 1.0]:
		var col := oak(d, -0.02)
		for i in way.size() - 1:
			if i == 6:
				col = oak(d, -0.02)
			var x0 := s * (C_WIDE * 0.5 + 0.025) - 0.025
			_board(w, put.call(way[i], x0, C_BOARD, ns[i]), put.call(way[i + 1], x0, C_BOARD, ns[i + 1]), Vector3.RIGHT * 0.05, put.call(Vector2.ZERO, 0, -C_BOARD - 0.2, ns[i]) - put.call(Vector2.ZERO, 0, 0, ns[i]), put.call(Vector2.ZERO, 0, -C_BOARD - 0.2, ns[i + 1]) - put.call(Vector2.ZERO, 0, 0, ns[i + 1]), col, i == 0, i == way.size() - 2)
	# battens across its back, a strap of iron over each on the boards
	var a := way[6]
	var c := way[7]
	var n: Vector2 = Vector2(sin(deg_to_rad(C_STEEP)), cos(deg_to_rad(C_STEEP)))
	var tilt := Basis(Vector3.RIGHT, Vector3(0, n.y, n.x), Vector3.RIGHT.cross(Vector3(0, n.y, n.x)))
	for i in 7:
		var p := a.lerp(c, (i + 0.5) / 7.0)
		U.plank(w, put.call(p, 0.0, -0.09, n), Vector3(C_WIDE + 0.16, 0.085, 0.11), 0, oak(d, -0.05), tilt, 0.01)
		for s: float in [-1.0, 1.0]:
			U.plank(w, put.call(p, s * (C_WIDE * 0.5 + 0.075), 0.04, n), Vector3(0.05, 0.42, 0.085), 1, oak(d, -0.02), tilt, 0.01)
	# the trestles
	for e: Array in C_LEGS:
		var p := a.lerp(c, e[0])
		var y := p.y - 0.28
		var z := p.x - half - 0.06
		for s: float in [-1.0, 1.0]:
			beam(w, Vector3(s * (0.68 + 0.09 * y), 0.0, z), Vector3(s * 0.64, y + 0.1, z), 0.12, 0.12, oak(d), 0.014)
		beam(w, Vector3(-0.78, y, z), Vector3(0.78, y, z), 0.108, 0.108, oak(d, -0.03), 0.014)
		if y > 1.5:
			beam(w, Vector3(-(0.68 + 0.045 * y), y * 0.45, z + 0.07), Vector3(0.68 + 0.045 * y, y * 0.45, z + 0.07), 0.09, 0.09, oak(d, 0.02), 0.01)
			beam(w, Vector3(-(0.66 + 0.08 * y), 0.3, z - 0.07), Vector3(0.66 + 0.01 * y, y * 0.93, z - 0.07), 0.08, 0.08, oak(d, 0.03), 0.01)
	# a sill under its foot
	var foot := way[way.size() - 1]
	for s: float in [-1.0, 1.0]:
		U.plank(w, Vector3(s * 0.5, (foot.y - 0.07) * 0.5, foot.x - half - 0.12), Vector3(0.14, foot.y - 0.07, 0.14), 1, oak(d, -0.04), Basis(), 0.012)
	FK.into(FK.s(k, "x_iron"), Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
		for i in 7:
			var p := a.lerp(c, (i + 0.5) / 7.0)
			for s: float in [-1.0, 1.0]:
				for up: float in [-0.04, 0.16]:
					FK.into(t, Transform3D(tilt, put.call(p, s * (C_WIDE * 0.5 + 0.1), up, n)), func(q: SurfaceTool) -> void: FK.egg(q, Vector3(0.008, 0.015, 0.015), IRON, 3, 6, 0.1))
		for q: float in [0.0, 1.0]:   # (the lips, shod)
			var p := Vector2(0.03, C_TOP + 0.004) if q == 0.0 else foot + Vector2(-0.03, 0.008)
			FK.chunk(t, Vector3(0, p.y, p.x - half), Vector3(C_WIDE - 0.01, 0.012, 0.07), 0.004, IRON))
	return _sheets([["Oak", w.mesh(), "oak"]], k)


const C_LEGS := [[0.18], [0.72]]      # how far down the straight part each trestle stands


# A length of a board that bends: its near corner's place at either end, across, and how its thickness goes at either end.
static func _board(b, a: Vector3, c: Vector3, across: Vector3, ta: Vector3, tc: Vector3, col: Color, first: bool, last: bool) -> void:
	var from: int = b.v.size()
	var n := across.cross(c - a).normalized()
	if n.dot(ta) > 0.0:
		n = -n
	b.face(a, c, c + across, a + across, col, n)
	b.face(a + ta, c + tc, c + tc + across, a + ta + across, col.darkened(0.15), -n)
	b.face(a, c, c + tc, a + ta, col.darkened(0.05), -across)
	b.face(a + across, c + across, c + across + tc, a + across + ta, col.darkened(0.05), across)
	if first:
		b.face(a, a + across, a + across + ta, a + ta, col, a - c)
	if last:
		b.face(c, c + across, c + across + tc, c + tc, col, c - a)
	for i in range(from, b.v.size()):
		var p: Vector3 = b.v[i]
		b.u[i] = Vector2(p.x + (a.x * 2.3), (p.y * -0.87 + p.z * 0.5) + a.x * 1.9)


# ---------------------------------------------------------------- the catacomb

# Its middle lies under the great oak, y 0 is the land. A room round the oak's taproot, a vaulted passage out of either end of it (x), and a stair up
# from each into what was an open grave. Both halves are the same, turned half round.
const K_FLOOR := -2.6         # (never under -3: main.gd's slab that catches who falls)
const K_CEIL := -0.22         # the room's
const K_HALF := 0.9           # half the passage
const K_SPRING := -1.0
const K_RISE := 0.65
const K_ROOM := Vector2(3.0, 2.5)
const K_IN := 9.4             # the open part over the stair: from here...
const K_OUT := 12.8           # ...to here
const K_STEP := Vector2(0.28, 0.2)
const K_STEPS := 13
const K_NICHE := {"r": 0.55, "spring": -1.7, "deep": 0.75}
const K_ALONG := [4.7, 7.2]   # the passage's niches (x), on both sides
const K_ROUND := 1.6          # the room's (x, either side of the middle)
const K_SHELF := {"z": 1.7, "half": 0.55, "deep": 0.7, "rows": [[-2.15, -1.43], [-1.2, -0.48]]}   # in its end walls (a skull fits)
const K_ROOT := Vector3(0.0, 0.0, -0.65)
const BARK := Color(0.2, 0.155, 0.12)


# Where the land is open, and where one may be under it (ground_mix.gd).
static func k_open() -> Dictionary:
	var holes := []
	var r := K_ROOM
	var n: float = K_NICHE["r"]
	var back: float = K_NICHE["deep"]
	var low := K_FLOOR
	var dug := [[-r.x, r.x, -r.y, r.y, low, K_CEIL]]
	for s: float in [-1.0, 1.0]:
		var at := func(x0: float, x1: float, z: float, y0: float, y1: float) -> Array: return [minf(s * x0, s * x1), maxf(s * x0, s * x1), -z, z, y0, y1]
		holes.append([s * (K_IN + K_OUT) * 0.5, 0.0, (K_OUT - K_IN) * 0.5, K_HALF, low])
		dug.append(at.call(r.x - 0.01, K_IN + 0.01, K_HALF, low, K_SPRING + K_RISE))
		for i in 4:   # (the stair's rock is no room)
			dug.append(at.call(K_IN + 0.85 * i, K_IN + 0.85 * (i + 1), K_HALF, low + 0.85 * i * K_STEP.y / K_STEP.x - 0.05, 2.0))
		for x: float in K_ALONG:
			dug.append(at.call(x - n, x + n, K_HALF + back, low, float(K_NICHE["spring"]) + n))
		dug.append(at.call(K_ROUND - n, K_ROUND + n, r.y + back, low, float(K_NICHE["spring"]) + n))
		for z: float in [-1.0, 1.0]:
			for row: Array in K_SHELF["rows"]:
				var e: Array = at.call(r.x - 0.01, r.x + float(K_SHELF["deep"]), 0.0, row[0], row[1])
				e[2] = z * float(K_SHELF["z"]) - float(K_SHELF["half"])
				e[3] = z * float(K_SHELF["z"]) + float(K_SHELF["half"])
				dug.append(e)
	return {"holes": holes, "dug": dug}


# A hole's outline with its arch as round or as flat as `rise` makes it.
static func _vaulted(x: float, r: float, y0: float, spring: float, rise: float, n := 12) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(x - r, y0), Vector2(x + r, y0)])
	for i in n + 1:
		out.append(Vector2(x + cos(PI * i / n) * r, spring + sin(PI * i / n) * rise))
	return out


# A wall's own frame: x to the right, y up, z out of it.
static func _facing(at: Vector3, out: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), at)


# A place for the dead, at floor level: its hole's sides, its back, the stones round its head.
static func _niche(b, d, xf: Transform3D, x: float) -> PackedVector2Array:
	var r: float = K_NICHE["r"]
	var deep: float = K_NICHE["deep"]
	var hole := arched(x, r, K_FLOOR, K_NICHE["spring"], 10)
	reveal(b, hole, xf.origin, xf.basis.x, Vector3.UP, -xf.basis.z * deep, Color(stone(-0.02), U.HEWN), [0])
	wall(b, xf.origin - xf.basis.z * deep, xf.basis.x, Vector3.UP, xf.basis.z, hole, [], stone(-0.06))
	var q := func(u: float, z: float) -> Vector3: return xf * Vector3(u, K_FLOOR - 0.01, z)
	U.cell(b, [q.call(x - r, -deep), q.call(x + r, -deep), q.call(x + r, 0.02), q.call(x - r, 0.02)], Vector3.UP, 0.01, 0.012, U.tone(d.f(), -0.04))
	var o := {"r": r, "spring": K_NICHE["spring"], "rise": r}
	for i in 7:
		U.prism(b, U._wedge(o, PI * i / 7.0, PI * (i + 1) / 7.0, 0.15 if i == 3 else d.r(0.11, 0.14)), -0.03, 0.05 if i == 3 else d.r(0.022, 0.035), 0.01, U.tone(d.f(), 0.1), xf.translated_local(Vector3(x, 0, 0)))
	return hole


static func _catacomb() -> Array:
	var b := U.Bag.new()
	var d := U.Dice.new(4711)
	var k := {}
	_k_room(b, d)
	for turned in 2:
		_k_arm(b, d, Basis(Vector3.UP, PI * turned))
	_k_mouths(b, d, k)
	_k_roots(d, k)
	return _sheets([["Stone", b.mesh(), "hung"]], k)


static func _k_room(b, d) -> void:
	var r := K_ROOM
	for i in 9:
		for j in 8:
			var x0 := -r.x + r.x * 2.0 / 9.0 * i
			var z0 := -r.y + r.y * 2.0 / 8.0 * j
			var x1 := x0 + r.x * 2.0 / 9.0
			var z1 := z0 + r.y * 2.0 / 8.0
			U.cell(b, [Vector3(x0, K_FLOOR - 0.012, z0), Vector3(x1, K_FLOOR - 0.012, z0), Vector3(x1, K_FLOOR - 0.012, z1), Vector3(x0, K_FLOOR - 0.012, z1)], Vector3.UP, 0.012, 0.014, U.tone(d.f(), -0.02), Vector2(d.r(-0.004, 0.004), d.r(-0.004, 0.004)))
	for i in 7:
		for j in 5:
			var x0 := -r.x + r.x * 2.0 / 7.0 * i
			var z0 := -r.y + r.y * 2.0 / 5.0 * j
			var x1 := x0 + r.x * 2.0 / 7.0
			var z1 := z0 + r.y * 2.0 / 5.0
			U.cell(b, [Vector3(x0, K_CEIL + 0.02, z0), Vector3(x1, K_CEIL + 0.02, z0), Vector3(x1, K_CEIL + 0.02, z1), Vector3(x0, K_CEIL + 0.02, z1)], Vector3.DOWN, 0.014, 0.02, U.tone(d.f(), -0.1), Vector2(d.r(-0.01, 0.01), d.r(-0.01, 0.01)))
	# a stone beam over each pair of its niches, on corbels
	for x: float in [-2.45, 2.45]:
		U.box(b, x - 0.16, x + 0.16, K_CEIL - 0.2, K_CEIL + 0.02, -r.y, r.y, 0.02, U.tone(d.f(), 0.06), [3, 4, 5])
		for z: float in [-1.0, 1.0]:
			U.prism(b, PackedVector2Array([Vector2(0, -0.52), Vector2(0.09, -0.52), Vector2(0.24, -0.34), Vector2(0.24, -0.2), Vector2(0, -0.2)]), -0.15, 0.15, 0.014, U.tone(d.f(), 0.1), Transform3D(Basis(Vector3(0, 0, -z), Vector3.UP, Vector3(z, 0, 0)), Vector3(x, K_CEIL, z * r.y)))
	for z: float in [-1.0, 1.0]:
		var xf := _facing(Vector3(0, 0, z * r.y), Vector3(0, 0, -z))
		var holes := [_niche(b, d, xf, -K_ROUND), _niche(b, d, xf, K_ROUND)]
		wall(b, xf.origin, xf.basis.x, Vector3.UP, xf.basis.z, U.rect(-r.x, r.x, K_FLOOR, K_CEIL + 0.03), holes, stone(0.0))
	# the end walls: the way out, shelves either side of it
	for s: float in [-1.0, 1.0]:
		var xf := _facing(Vector3(s * r.x, 0, 0), Vector3(-s, 0, 0))
		var holes := [_vaulted(0.0, K_HALF, K_FLOOR, K_SPRING, K_RISE, 14)]
		for z: float in [-1.0, 1.0]:
			for row: Array in K_SHELF["rows"]:
				var at: float = z * float(K_SHELF["z"])
				var half: float = K_SHELF["half"]
				var deep: float = K_SHELF["deep"]
				var hole := U.rect(at - half, at + half, row[0], row[1])
				holes.append(hole)
				reveal(b, hole, xf.origin, xf.basis.x, Vector3.UP, -xf.basis.z * deep, Color(stone(-0.02), U.HEWN))
				wall(b, xf.origin - xf.basis.z * deep, xf.basis.x, Vector3.UP, xf.basis.z, hole, [], stone(-0.06))
				U.prism(b, U.rect(at - half - 0.08, at + half + 0.08, float(row[0]) - 0.1, row[0]), -0.06, 0.055, 0.012, U.tone(d.f(), 0.12), xf)
		wall(b, xf.origin, xf.basis.x, Vector3.UP, xf.basis.z, U.rect(-r.y, r.y, K_FLOOR, K_CEIL + 0.03), holes, stone(0.0))
		_k_ring(b, d, xf, 11)
	# a low step of stones round the root
	for i in 11:
		var a0 := TAU * i / 11.0
		var a1 := TAU * (i + 1) / 11.0
		var c := []
		for q in U.CORNERS:
			var a: float = a1 if q & 1 else a0
			var far: float = 0.66 if q & 4 else 0.4
			c.append(K_ROOT + Vector3(cos(a) * far, K_FLOOR + (d.r(0.1, 0.12) if q & 2 else -0.02), sin(a) * far))
		U.block(b, c, 0.014, U.tone(d.f(), 0.08), [2])


# The stones of a vault's end, standing a little proud of the wall.
static func _k_ring(b, d, xf: Transform3D, n: int) -> void:
	var o := {"r": K_HALF, "spring": K_SPRING, "rise": K_RISE}
	for i in n:
		var key := i == n / 2
		U.prism(b, U._wedge(o, PI * i / n, PI * (i + 1) / n, 0.2 if key else d.r(0.14, 0.18)), -0.03, 0.075 if key else d.r(0.035, 0.05), 0.012, U.tone(d.f(), 0.16 if key else 0.1), xf)
	for s: float in [-1.0, 1.0]:
		var ys := [K_FLOOR, -2.15, -1.75, -1.3, K_SPRING]
		for j in 4:
			U.prism(b, U.rect(s * K_HALF, s * (K_HALF + [0.17, 0.11][j % 2]), ys[j], ys[j + 1]), -0.03, 0.045, 0.012, U.tone(d.f(), 0.1), xf)


# A passage and its stair, along +x of `r`.
static func _k_arm(b, d, r: Basis) -> void:
	var far := K_OUT
	for zs: float in [-1.0, 1.0]:
		var xf := _facing(r * Vector3(0, 0, zs * K_HALF), r * Vector3(0, 0, -zs))
		var q := signf(xf.basis.x.dot(r.x))
		var outline := PackedVector2Array([Vector2(q * K_ROOM.x, K_FLOOR), Vector2(q * far, K_FLOOR), Vector2(q * far, 0.02), Vector2(q * K_IN, 0.02), Vector2(q * K_IN, K_SPRING), Vector2(q * K_ROOM.x, K_SPRING)])
		if q < 0.0:
			outline.reverse()
		var holes := []
		for x: float in K_ALONG:
			holes.append(_niche(b, d, xf, q * x))
		wall(b, xf.origin, xf.basis.x, Vector3.UP, xf.basis.z, outline, holes, stone(0.0))
	# the floor
	var n := 10
	for i in n:
		for j in 3:
			var x0 := lerpf(K_ROOM.x, K_IN + 0.06, float(i) / n)
			var x1 := lerpf(K_ROOM.x, K_IN + 0.06, (i + 1.0) / n)
			var z0 := -K_HALF + K_HALF * 2.0 / 3.0 * j
			var z1 := z0 + K_HALF * 2.0 / 3.0
			var c := [Vector3(x0, K_FLOOR - 0.012, z0), Vector3(x1, K_FLOOR - 0.012, z0), Vector3(x1, K_FLOOR - 0.012, z1), Vector3(x0, K_FLOOR - 0.012, z1)]
			U.cell(b, c.map(func(p: Vector3) -> Vector3: return r * p), Vector3.UP, 0.012, 0.014, U.tone(d.f(), -0.02), Vector2(d.r(-0.004, 0.004), d.r(-0.004, 0.004)))
	# the vault, stone by stone, a rib under it between the niches
	var o := {"r": K_HALF, "spring": K_SPRING, "rise": K_RISE}
	const ROUND := 7
	const LONG := 9
	for i in ROUND:
		var a0 := PI * i / ROUND
		var a1 := PI * (i + 1) / ROUND
		var p0 := U.on_arch(o, a0, 0.02)
		var p1 := U.on_arch(o, a1, 0.02)
		var out := -(p0 + p1 - Vector2(0, K_SPRING) * 2.0 + Vector2(0, 0.2)).normalized()
		for j in LONG:
			var shift := 0.35 if i % 2 else 0.0
			var x0 := lerpf(K_ROOM.x, K_IN, clampf((j + (shift if j > 0 else 0.0)) / LONG, 0.0, 1.0))
			var x1 := lerpf(K_ROOM.x, K_IN, 1.0 if j == LONG - 1 else (j + 1 + shift) / LONG)
			U.cell(b, [r * Vector3(x0, p0.y, p0.x), r * Vector3(x1, p0.y, p0.x), r * Vector3(x1, p1.y, p1.x), r * Vector3(x0, p1.y, p1.x)], r * Vector3(0, out.y, out.x), 0.011, 0.018, U.tone(d.f(), -0.04))
	for x: float in [5.95, 8.45]:
		var xf := _facing(r * Vector3(x, 0, 0), r * Vector3.LEFT)
		var inner := {"r": K_HALF - 0.07, "spring": K_SPRING, "rise": K_RISE - 0.06}
		for i in 7:
			U.prism(b, U._wedge(inner, PI * i / 7.0, PI * (i + 1) / 7.0, 0.1), -0.13, 0.13, 0.012, U.tone(d.f(), 0.1), xf)
		for s: float in [-1.0, 1.0]:
			U.prism(b, U.rect(s * (K_HALF - 0.1), s * (K_HALF + 0.02), K_SPRING - 0.14, K_SPRING), -0.16, 0.16, 0.012, U.tone(d.f(), 0.14), xf)
			for j in 3:
				U.prism(b, U.rect(s * (K_HALF - 0.07), s * (K_HALF + 0.02), lerpf(K_FLOOR, K_SPRING - 0.14, j / 3.0), lerpf(K_FLOOR, K_SPRING - 0.14, (j + 1) / 3.0)), -0.13, 0.13, 0.012, U.tone(d.f(), 0.08), xf)
	# its end toward the stair
	var face := _facing(r * Vector3(K_IN, 0, 0), r.x)
	wall(b, face.origin, face.basis.x, Vector3.UP, face.basis.z, U.rect(-K_HALF, K_HALF, K_SPRING - 0.01, 0.02), [_vaulted(0.0, K_HALF, K_SPRING - 0.02, K_SPRING, K_RISE, 14)], stone(0.06))
	for i in 9:
		U.prism(b, U._wedge(o, PI * i / 9.0, PI * (i + 1) / 9.0, 0.24 if i == 4 else d.r(0.15, 0.19)), -0.03, 0.06 if i == 4 else 0.035, 0.012, U.tone(d.f(), 0.14), face)
	# the steps, hollowed by feet
	for i in K_STEPS - 1:
		var c := []
		var x1 := far - K_STEP.x * i
		for q in U.CORNERS:
			c.append(r * Vector3(x1 + 0.005 if q & 1 else x1 - K_STEP.x - 0.025, -K_STEP.y * (i + 1) - (0.0 if q & 2 else 0.24), K_HALF + 0.02 if q & 4 else -K_HALF - 0.02))
		U.block(b, c, 0.016, U.tone(d.f(), 0.04), [1, 2, 4, 5])


# What shows above ground: a kerb round each stair, a slab at its head over the vault, two stones at the way in.
static func _k_mouths(b, d, k: Dictionary) -> void:
	for turned in 2:
		var r := Basis(Vector3.UP, PI * turned)
		var xf := Transform3D(r, Vector3.ZERO)
		for zs: float in [-1.0, 1.0]:
			var x := K_IN - 0.05
			while x < K_OUT - 0.1:
				var x1 := minf(x + d.r(0.5, 0.72), K_OUT)
				if K_OUT - x1 < 0.3:
					x1 = K_OUT
				var c := []
				var tip: float = d.r(-0.015, 0.02)
				for q in U.CORNERS:
					c.append(xf * Vector3(x1 - 0.006 if q & 1 else x + 0.006, (0.17 + (tip if q & 1 else -tip)) if q & 2 else -0.24, zs * (K_HALF + 0.3) if (q & 4 > 0) == (zs > 0.0) else zs * (K_HALF - 0.012)))
				U.block(b, c, 0.02, U.tone(d.f(), 0.08), [2])
				x = x1
			# the stones at the way in, each with its cap
			var at := Vector3(K_OUT + 0.1, 0, zs * (K_HALF + 0.14))
			for e: Array in [[0.17, -0.2, 0.44, 0.1], [0.205, 0.44, 0.52, 0.16], [0.15, 0.52, 0.57, 0.12]]:
				var c := []
				for q in U.CORNERS:
					c.append(xf * (at + Vector3(float(e[0]) * (1.0 if q & 1 else -1.0), e[2] if q & 2 else e[1], float(e[0]) * (1.0 if q & 4 else -1.0))))
				U.block(b, c, 0.016, U.tone(d.f(), e[3]), [2] if float(e[1]) < 0.0 else [])
		# the sill one steps over, a hair proud of the ground (level with it, it flickered)
		var sill := []
		for q in U.CORNERS:
			sill.append(xf * Vector3(K_OUT + 0.26 if q & 1 else K_OUT - 0.01, 0.012 if q & 2 else -0.26, (K_HALF - 0.02) * (1.0 if q & 4 else -1.0)))
		U.block(b, sill, 0.014, U.tone(d.f(), 0.06), [2])
		# the slab at its head
		var face := _facing(r * Vector3(K_IN - 0.02, 0, 0), r.x)
		var h := PackedVector2Array([Vector2(-1.2, -0.02), Vector2(1.2, -0.02), Vector2(1.2, 0.42)])
		for i in 9:
			h.append(Vector2(cos(PI * (0.17 + 0.66 * i / 8.0)) * 1.0, 0.3 + sin(PI * (0.17 + 0.66 * i / 8.0)) * 0.5))
		h.append(Vector2(-1.2, 0.42))
		U.prism(b, h, -0.26, 0.0, 0.025, U.tone(0.4, 0.12), face)
		U.prism(b, U.rect(-1.26, 1.26, -0.03, 0.12), -0.32, 0.05, 0.02, U.tone(0.6, 0.06), face)
		# a ring on the one, horns on the other: who was carried in by which
		if turned == 1:
			FK.into(FK.s(k, "x_coin"), face * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.45, 0.012)), func(t: SurfaceTool) -> void:
				var pts := []
				for i in 25:
					pts.append(Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * 0.19)
				FK.sweep(t, pts, pts.map(func(_p: Vector3) -> float: return 0.026), Color(0.6, 0.47, 0.22), 8, 0.4, Vector3.UP, false))
		else:
			FK.into(FK.s(k, "x_iron"), face * Transform3D(Basis(), Vector3(0, 0.3, 0.012)), func(t: SurfaceTool) -> void:
				for s: float in [-1.0, 1.0]:
					var pts := []
					for i in 9:
						var q := i / 8.0
						pts.append(Vector3(s * (0.03 + 0.25 * sin(q * 1.9)), 0.02 + 0.3 * q * q + 0.05 * q, 0.0))
					FK.sweep(t, pts, [0.036, 0.042, 0.042, 0.04, 0.036, 0.03, 0.023, 0.014, 0.004], IRON.lightened(0.05), 8, 0.3, Vector3.BACK))


# The oak's own: its taproot down through the room, arms of it along the ceiling and down the walls, threads in the passages.
static func _k_roots(d, k: Dictionary) -> void:
	FK.into(FK.s(k, "x_bark"), Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
		var tap := []
		var thick := []
		for i in 9:
			var q := i / 8.0
			tap.append(K_ROOT + Vector3(0.05 * sin(q * 4.0), lerpf(K_CEIL + 0.06, K_FLOOR - 0.06, q), 0.045 * sin(q * 5.0 + 1.0)))
			thick.append(0.3 + 0.26 * pow(1.0 - q, 3.0) + 0.1 * pow(q, 6.0))
		FK.sweep(t, tap, thick, BARK, 16, 0.5)
		# what clings to it
		for i in 5:
			var a := TAU * i / 5.0 + 0.4
			var pts := []
			for j in 8:
				var q := j / 7.0
				var far := 0.3 + 0.28 * pow(1.0 - q, 3.0) + 0.07 * pow(q, 4.0)
				pts.append(K_ROOT + Vector3(cos(a + q * 1.5) * far, lerpf(K_CEIL, K_FLOOR + 0.02, q), sin(a + q * 1.5) * far))
			FK.sweep(t, pts, [0.11, 0.095, 0.08, 0.07, 0.065, 0.06, 0.055, 0.05], BARK.lightened(0.04 * (i % 3)), 8, 0.4)
		# along the ceiling, then down the wall
		for e: Array in [[Vector2(2.9, 1.3), 1.0], [Vector2(2.92, -1.6), 0.7], [Vector2(-2.92, 1.1), 1.3], [Vector2(-2.9, -1.9), 0.6], [Vector2(0.35, 2.42), 1.1], [Vector2(-0.5, -2.42), 1.5], [Vector2(1.0, -2.42), 0.5], [Vector2(-0.75, 2.42), 0.45]]:
			var end: Vector2 = e[0]
			var from := Vector2(K_ROOT.x, K_ROOT.z)
			var side := (end - from).orthogonal().normalized()
			var pts := []
			var r := []
			var wave: float = d.r(0.0, 6.0)
			for j in 9:
				var q := j / 8.0
				var p := from.lerp(end, q) + side * 0.16 * sin(q * 7.0 + wave) * (1.0 - q)
				pts.append(Vector3(p.x, K_CEIL - 0.05 - 0.05 * sin(q * 9.0 + wave), p.y))
				r.append(lerpf(0.13, 0.05, q))
			for j in 5:
				var q := (j + 1) / 5.0
				pts.append(Vector3(end.x + 0.05 * sin(q * 5.0 + wave) * absf(side.x), K_CEIL - 0.1 - float(e[1]) * q, end.y + 0.07 * sin(q * 5.0 + wave) * absf(side.y)))
				r.append(lerpf(0.045, 0.004, q))
			FK.sweep(t, pts, r, BARK.lightened(0.05 * d.f()), 8, 0.4)
		# threads that hang, here and in the passages (well over every head)
		for i in 30:
			var x: float = d.r(-2.7, 2.7)
			var z: float = d.r(-2.3, 2.3)
			var top := K_CEIL
			if i >= 14:
				x = (1.0 if i % 2 else -1.0) * d.r(3.2, 6.8)
				z = d.r(-0.45, 0.45)
				top = K_SPRING + K_RISE * sqrt(1.0 - z * z / (K_HALF * K_HALF)) + 0.02
			var long: float = d.r(0.12, 0.3)
			FK.sweep(t, [Vector3(x, top + 0.03, z), Vector3(x + d.r(-0.03, 0.03), top - long * 0.5, z + d.r(-0.03, 0.03)), Vector3(x + d.r(-0.06, 0.06), top - long, z + d.r(-0.06, 0.06))], [0.014, 0.009, 0.002], BARK.lightened(0.08), 5, 0.3))


# kind, look -> [[mesh's name, mesh, material], ...]
static func build(kind: String, _look: int) -> Array:
	match kind:
		"acre_bell_tower": return _tower()
		"acre_rope_bridge": return _bridge()
		"acre_staging": return _staging()
		"acre_coffin_chute": return _chute()
		"acre_catacomb": return _catacomb()
	return []
