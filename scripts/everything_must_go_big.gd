# The three big yard-sale structures of everything_must_go_pieces.gd: the open garage, the tree house, the tube man.
extends RefCounted

const Pen = preload("res://scripts/yard_sale_pen.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")
const TreeHouses = preload("res://scripts/tree_house_looks.gd")

const WHITE := Color(0.95, 0.94, 0.90)
const INK := Color(0.10, 0.10, 0.14)
const STEEL := Color(0.62, 0.64, 0.67)
const PINE := Color(0.80, 0.64, 0.42)
const GOLD := Color(1.0, 0.80, 0.34)
const RED := Color(0.86, 0.20, 0.15)
const HEMP := Color(0.82, 0.70, 0.48)

# walls, door, trim, shingles
const GARAGES := [[Color(0.93, 0.92, 0.87), Color(0.78, 0.17, 0.14), Color(0.97, 0.96, 0.93), Color(0.42, 0.40, 0.42)],
	[Color(0.42, 0.54, 0.66), Color(0.94, 0.93, 0.89), Color(0.97, 0.96, 0.93), Color(0.36, 0.36, 0.40)],
	[Color(0.66, 0.20, 0.16), Color(0.95, 0.89, 0.74), Color(0.96, 0.92, 0.82), Color(0.44, 0.34, 0.27)],
	[Color(0.95, 0.79, 0.38), Color(0.10, 0.50, 0.50), Color(0.97, 0.96, 0.93), Color(0.46, 0.38, 0.32)]]


static func draw(k: Pen, kind: String, look: int) -> void:
	match kind:
		"yard_garage": _garage(k, GARAGES[look % 4], look >= 4)
		"tree_house":
			if look == 0: _tree_house(k)
			else: TreeHouses.draw(k, look - 1)
		"tube_man": _tube_man(k, look)


# ---------------------------------------------------------------- the garage: 5.7 x 6.4 inside its walls, open to the rafters

const HX := 2.85      # half its width, outside
const HZ := 3.20
const FLOOR := 0.10
const EAVE := 2.70
const SLOPE := 0.52
const RIDGE := 4.18   # (the underside of its roof, over the middle)
const DOOR := 2.10    # half the big door's width
const LINTEL := 2.36
const STUCK := 0.90   # where a door that jammed half way hangs: a demon ducks under it, an angel doesn't

static func _garage(k: Pen, c: Array, stuck: bool) -> void:
	var wall: Color = c[0]
	var trim: Color = c[2]
	var inner := Color(0.84, 0.74, 0.58)
	# the slab, poured in four, with a lip outside the door
	for ix in 2:
		for iz in 2:
			k.board(Vector3((ix - 0.5) * 2.84, FLOOR - 0.15, (iz - 0.5) * 3.19), Vector3(2.835, 0.30, 3.185), Basis(), Color(0.60, 0.59, 0.57).darkened(0.04 * ((ix + iz) % 2)), S.ROUGH, 0.008, 8)
	k.box(Vector3(0, FLOOR - 0.20, 0), Vector3(HX * 2.0, 0.40, HZ * 2.0))
	# walls: what each lets through ([from, to, foot, head] along it)
	var window := [0.70, 1.85, 0.86, 1.98]
	var back := [-0.56, 0.56, 0.0, 2.16]
	var front := [-DOOR, DOOR, 0.0, LINTEL]
	var runs := [[Vector3(0, 0, HZ), Vector3.RIGHT, Vector3.BACK, HX, [front]], [Vector3(0, 0, -HZ), Vector3.RIGHT, Vector3.FORWARD, HX, [back]],
			[Vector3(HX, 0, 0), Vector3.BACK, Vector3.RIGHT, HZ, [window]], [Vector3(-HX, 0, 0), Vector3.BACK, Vector3.LEFT, HZ, []]]
	for w: Array in runs:
		var o: Vector3 = w[0]
		var al: Vector3 = w[1]
		var out: Vector3 = w[2]
		var half: float = w[3]
		var b := Basis(al, out, al.cross(out).normalized())
		for r: Array in Pen.cut(-half, half, FLOOR, EAVE, w[4]):
			var mid: Vector3 = o + al * ((r[0] + r[1]) * 0.5) + Vector3.UP * ((r[2] + r[3]) * 0.5)
			k.board(mid - out * 0.055, Vector3(r[1] - r[0], 0.07, r[3] - r[2]), b, inner, S.WOOD, 0.001)
			k.box(mid - out * 0.055, Vector3(r[1] - r[0], 0.16, r[3] - r[2]), b)
		k.siding(func(u: float, y: float, d: float) -> Vector3: return o + al * u + Vector3.UP * y + out * (d - 0.018), al, out, -half, half, 0.06, EAVE, 0.176, w[4], wall)
		# studs inside, and a plate along their heads
		var n := roundi(half * 2.0 / 0.62)
		for i in n + 1:
			var u := -half + 0.10 + (half * 2.0 - 0.20) * i / n
			for s: Array in Pen.cut(u - 0.02, u + 0.02, FLOOR, EAVE - 0.05, w[4]):
				if s[1] - s[0] > 0.03:
					k.board(o + al * u + Vector3.UP * ((s[2] + s[3]) * 0.5) - out * 0.135, Vector3(s[3] - s[2], 0.09, 0.042), Basis(Vector3.UP, out, Vector3.UP.cross(out)), inner.darkened(0.10 + 0.06 * Pen.h(i, int(half * 10.0))), S.WOOD, 0.003, 4)
		k.board(o + Vector3.UP * (EAVE - 0.029) - out * 0.125, Vector3(half * 2.0 - 0.2, 0.10, 0.05), b, inner.darkened(0.14), S.WOOD, 0.003)
		# a casing round each opening, and its lining (3 mm proud of the wall's and the studs' own cut ends: flush, they flickered)
		for h: Array in w[4]:
			var foot: float = maxf(h[2], 0.02)
			for sx: float in [0.0, 1.0]:
				var u: float = h[int(sx)] + (0.058 if sx > 0.5 else -0.058)
				k.board(o + al * u + Vector3.UP * ((foot + h[3]) * 0.5) + out * 0.022, Vector3(h[3] - foot, 0.036, 0.13), Basis(Vector3.UP, out, Vector3.UP.cross(out)), trim, S.PAINT, 0.005)
				var li: float = h[int(sx)] + (0.007 if sx > 0.5 else -0.007)
				k.board(o + al * li + Vector3.UP * ((foot + h[3]) * 0.5) - out * 0.085, Vector3(h[3] - foot, 0.020, 0.21), Basis(Vector3.UP, al, Vector3.UP.cross(al)), trim, S.PAINT, 0.003)
			k.board(o + al * ((h[0] + h[1]) * 0.5) + Vector3.UP * (h[3] + 0.075) + out * 0.028, Vector3(h[1] - h[0] + 0.30, 0.046, 0.16), b, trim, S.PAINT, 0.005)
			k.board(o + al * ((h[0] + h[1]) * 0.5) + Vector3.UP * (h[3] + 0.007) - out * 0.085, Vector3(h[1] - h[0], 0.020, 0.21), Basis(al, Vector3.UP, al.cross(Vector3.UP)), trim, S.PAINT, 0.003)
			if h[2] > 0.1:   # a sill
				k.board(o + al * ((h[0] + h[1]) * 0.5) + Vector3.UP * (h[2] - 0.019) - out * 0.045, Vector3(h[1] - h[0] + 0.26, 0.044, 0.33), Basis(al, Vector3.UP, al.cross(Vector3.UP)), trim, S.PAINT, 0.006)
	# corner boards, and one along the foot
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.board(Vector3(sx * (HX - 0.045), (EAVE + 0.04) * 0.5, sz * (HZ + 0.030)), Vector3(EAVE - 0.04, 0.034, 0.15), Basis(Vector3.UP, Vector3(0, 0, sz), Vector3.UP.cross(Vector3(0, 0, sz))), trim, S.PAINT, 0.005)
			k.board(Vector3(sx * (HX + 0.030), (EAVE + 0.04) * 0.5, sz * (HZ - 0.028)), Vector3(EAVE - 0.04, 0.034, 0.15), Basis(Vector3.UP, Vector3(sx, 0, 0), Vector3.UP.cross(Vector3(sx, 0, 0))), trim, S.PAINT, 0.005)
	# the gables: boards shorter and shorter, a slatted vent in the middle, a slab behind them
	for sz: float in [-1.0, 1.0]:
		var tri := PackedVector2Array([Vector2(-HX, EAVE), Vector2(HX, EAVE), Vector2(0, RIDGE + 0.02)])
		k.plate(tri, 0.07, Transform3D(Basis(), Vector3(0, 0, sz * (HZ - 0.055))), inner, S.WOOD)
		k.hull([Vector3(-HX, EAVE, sz * HZ), Vector3(HX, EAVE, sz * HZ), Vector3(0, RIDGE, sz * HZ), Vector3(-HX, EAVE, sz * (HZ - 0.12)), Vector3(HX, EAVE, sz * (HZ - 0.12)), Vector3(0, RIDGE, sz * (HZ - 0.12))])
		var o := Vector3(0, 0, sz * HZ)
		var y := EAVE + 0.012
		while y < RIDGE - 0.10:
			var half := (RIDGE - y - 0.03) / SLOPE
			k.siding(func(u: float, yy: float, d: float) -> Vector3: return o + Vector3(u, yy, sz * (d - 0.018)), Vector3.RIGHT, Vector3(0, 0, sz), -minf(half, HX), minf(half, HX), y, y + 0.176, 0.176, [[-0.30, 0.30, 3.16, 3.66]], wall)
			y += 0.176
		k.board(Vector3(0, 3.41, sz * (HZ + 0.004)), Vector3(0.60, 0.012, 0.50), Basis(Vector3.RIGHT, Vector3(0, 0, sz), Vector3.RIGHT.cross(Vector3(0, 0, sz))), INK, S.PAINT, 0.001)
		for i in 6:
			k.board(Vector3(0, 3.21 + i * 0.08, sz * (HZ + 0.026)), Vector3(0.58, 0.010, 0.075), Basis(Vector3.RIGHT, 0.75 * sz), trim, S.PAINT, 0.002)
		for e: Array in [[Vector3(0, 3.69, 0), 0.72, 0.0], [Vector3(0, 3.13, 0), 0.72, 0.0], [Vector3(-0.33, 3.41, 0), 0.50, 1.0], [Vector3(0.33, 3.41, 0), 0.50, 1.0]]:
			var d := Vector3.UP if e[2] > 0.5 else Vector3.RIGHT
			k.board(e[0] + Vector3(0, 0, sz * (HZ + 0.030)), Vector3(e[1], 0.040, 0.075), Basis(d, Vector3(0, 0, sz), d.cross(Vector3(0, 0, sz))), trim, S.PAINT, 0.004)
	# the roof: two slabs, a board up each edge, a cap along the ridge, rafters under it
	var over := HX + 0.24
	var zz := HZ + 0.22
	var up := 0.135
	for sx: float in [-1.0, 1.0]:
		var ey := RIDGE - SLOPE * over + up
		k.slab([Vector3(0, RIDGE + up, zz), Vector3(sx * over, ey, zz), Vector3(sx * over, ey, -zz), Vector3(0, RIDGE + up, -zz)], 0.12, c[3], trim)
		var d := Vector3(sx, -SLOPE, 0).normalized()
		var nn := Vector3(sx * SLOPE, 1, 0).normalized()
		for i in 6:
			var z := lerpf(-HZ + 0.35, HZ - 0.35, i / 5.0)
			k.board(Vector3(sx * HX * 0.5, RIDGE - SLOPE * HX * 0.5, z) - nn * 0.065, Vector3(HX / d.x * sx - 0.06, 0.12, 0.045), Basis(d, nn, d.cross(nn)), inner.darkened(0.12 + 0.06 * Pen.h(i, 4)), S.WOOD, 0.004, 4)
		k.board(Vector3(sx * 0.085, RIDGE + up + 0.022 - 0.085 * SLOPE, 0), Vector3(zz * 2.0 + 0.04, 0.026, 0.20), Basis(Vector3.BACK, nn, Vector3.BACK.cross(nn)), c[3].darkened(0.2), S.ROUGH, 0.006)
	for i in 3:   # ties across
		k.board(Vector3(0, EAVE - 0.0 + 0.045, lerpf(-2.35, 0.25, i / 2.0)), Vector3(HX * 2.0 - 0.22, 0.13, 0.045), Basis(), inner.darkened(0.16), S.WOOD, 0.004)
	_roll_door(k, c[1], stuck)
	_bench(k)
	_shelves(k)
	# a lamp over the door: a green shade on a bent pipe
	k.tube([Vector3(0, 2.98, HZ + 0.02), Vector3(0, 3.02, HZ + 0.16), Vector3(0, 2.98, HZ + 0.30), Vector3(0, 2.90, HZ + 0.36)], 0.011, 7, INK, S.METAL, 0)
	k.lathe(Vector3(0, 2.72, HZ + 0.36), [[0.150, 0.0], [0.156, 0.012], [0.070, 0.105], [0.030, 0.125], [0.028, 0.18], [0.0, 0.182]], 18, Color(0.10, 0.34, 0.26), S.GLOSS)
	k.lathe(Vector3(0, 2.72, HZ + 0.36), [[0.0, 0.10], [0.066, 0.10], [0.148, 0.002]], 18, WHITE, S.GLOSS)
	k.egg(Vector3(0, 2.765, HZ + 0.36), Vector3(0.034, 0.045, 0.034), 6, 9, Color(1.0, 0.95, 0.80), S.GLOSS)


# Four panels on a track: up under the ties, or jammed half way.
static func _roll_door(k: Pen, col: Color, stuck: bool) -> void:
	var high := (LINTEL - FLOOR) / 4.0 + 0.004
	var z0 := HZ - 0.13
	var top := LINTEL + 0.12
	var turn := 0.30
	# a place on the track, s metres from the floor up: [place, which way the door runs there]
	var track := func(s: float) -> Array:
		var y := FLOOR + s
		var bend := top - turn
		if y < bend:
			return [Vector3(0, y, z0), Vector3.UP]
		var a := (y - bend) / turn
		if a < PI * 0.5:
			return [Vector3(0, bend + sin(a) * turn, z0 - turn + cos(a) * turn), Vector3(0, cos(a), -sin(a))]
		return [Vector3(0, top, z0 - turn - (a - PI * 0.5) * turn), Vector3.FORWARD]
	var lift := STUCK - FLOOR if stuck else 2.52
	for i in 4:
		var a: Vector3 = track.call(lift + high * i)[0]
		var b: Vector3 = track.call(lift + high * (i + 1))[0]
		var d := (b - a).normalized()
		var out := Vector3.RIGHT.cross(d)   # (the way it looks when it is shut)
		var bas := Basis(Vector3.RIGHT, out, Vector3.RIGHT.cross(out).normalized())
		var mid := (a + b) * 0.5
		k.board(mid, Vector3(DOOR * 2.0 + 0.10, 0.036, a.distance_to(b) - 0.010), bas, col.darkened(0.03 * (i % 2)), S.PAINT, 0.006)
		k.box(mid, Vector3(DOOR * 2.0 + 0.10, 0.05, high), bas)
		for j in 4:   # raised fields; the top panel has panes instead
			var x := -1.545 + j * 1.03
			if i == 3:
				k.board(mid + Vector3.RIGHT * x + out * 0.016, Vector3(0.80, 0.022, 0.34), bas, col.lerp(WHITE, 0.4), S.PAINT, 0.004)
				k.board(mid + Vector3.RIGHT * x + out * 0.0235, Vector3(0.70, 0.012, 0.25), bas, Color(0.42, 0.56, 0.62), S.GLOSS, 0.002)
			else:
				k.board(mid + Vector3.RIGHT * x + out * 0.016, Vector3(0.84, 0.028, 0.38), bas, col.lightened(0.04), S.PAINT, 0.012)
				k.board(mid + Vector3.RIGHT * x + out * 0.026, Vector3(0.64, 0.018, 0.20), bas, col.darkened(0.05), S.PAINT, 0.009)
			k.board(mid + Vector3.RIGHT * (x - 0.515 if j > 0 else -DOOR - 0.0) - out * 0.028, Vector3(0.05, 0.022, high - 0.05), bas, STEEL, S.METAL, 0.003)
		for sx: float in [-1.0, 1.0]:
			k.lathe(a + Vector3(sx * (DOOR + 0.04), 0.0, 0.0), [[0.0, 0.0], [0.024, 0.0], [0.024, 0.024], [0.0, 0.025]], 8, INK, S.GLOSS, Pen.basis_y(Vector3(sx, 0, 0)))
	for sx: float in [-1.0, 1.0]:   # the tracks, hung from the ties
		var pts := []
		for s: float in [0.02, 1.0, 1.95, 2.1, 2.2, 2.32, 2.45, 2.6, 3.4, 4.75]:
			pts.append((track.call(s)[0] as Vector3) + Vector3(sx * (DOOR + 0.085), 0, 0))
		k.tube(pts, 0.017, 6, STEEL, S.METAL, 3)
		for z: float in [0.25, -1.05]:
			k.board(Vector3(sx * (DOOR + 0.085), top + 0.13, z), Vector3(0.24, 0.006, 0.035), Basis(Vector3.BACK, PI * 0.5), STEEL, S.METAL, 0.001)
	# handle and a frayed cord
	var h: Vector3 = track.call(lift + 0.16)[0]
	var hd: Vector3 = track.call(lift + 0.16)[1]
	var ho := Vector3.RIGHT.cross(hd)
	k.tube([h - Vector3.RIGHT * 0.09 + ho * 0.02, h - Vector3.RIGHT * 0.08 + ho * 0.055, h + Vector3.RIGHT * 0.08 + ho * 0.055, h + Vector3.RIGHT * 0.09 + ho * 0.02], 0.009, 6, INK, S.METAL, 0)
	var g: Vector3 = track.call(lift + 0.03)[0]
	k.tube([g, g + Vector3(0.0, -0.12, 0.012), g + Vector3(0.01, -0.26, 0.0)], 0.006, 5, HEMP, S.ROPE, 2)


# Along the +x wall, its top 0.94: a vise, drawers, a board behind it with the outlines of tools that are out on the lawn.
static func _bench(k: Pen) -> void:
	var x := HX - 0.45
	var z0 := -2.95
	var z1 := 0.25
	var mid := (z0 + z1) * 0.5
	var along := Basis(Vector3.BACK, Vector3.UP, Vector3.BACK.cross(Vector3.UP))
	for i in 4:
		k.board(Vector3(x - 0.225 + i * 0.15, 0.915, mid), Vector3(z1 - z0, 0.05, 0.147), along, PINE.darkened(0.12 + 0.10 * Pen.h(i, 21)), S.WOOD, 0.006, 0, PINE)
	k.box(Vector3(x, 0.915, mid), Vector3(0.60, 0.05, z1 - z0))
	for z: float in [z0 + 0.08, mid, z1 - 0.08]:
		for dx: float in [-0.25, 0.25]:
			k.board(Vector3(x + dx, 0.49, z), Vector3(0.79, 0.085, 0.085), Basis(Vector3.BACK, PI * 0.5), PINE.darkened(0.2), S.WOOD, 0.006)
			k.box(Vector3(x + dx, 0.49, z), Vector3(0.09, 0.79, 0.09))
		k.board(Vector3(x, 0.845, z), Vector3(0.42, 0.085, 0.04), Basis(), PINE.darkened(0.24), S.WOOD, 0.004)
	k.board(Vector3(x - 0.262, 0.835, mid), Vector3(z1 - z0 - 0.1, 0.03, 0.10), Basis(Vector3.BACK, Vector3.RIGHT, Vector3.DOWN), PINE.darkened(0.22), S.WOOD, 0.004)
	k.board(Vector3(x, 0.30, mid), Vector3(z1 - z0 - 0.06, 0.03, 0.54), along, PINE.darkened(0.26), S.WOOD, 0.004)
	k.box(Vector3(x, 0.30, mid), Vector3(0.54, 0.03, z1 - z0))
	# a vise at its front corner
	var v := Vector3(x - 0.20, 0.94, z1 - 0.28)
	var blue := Color(0.16, 0.34, 0.52)
	k.lathe(v, [[0.0, 0.0], [0.075, 0.0], [0.070, 0.022], [0.040, 0.030], [0.040, 0.062], [0.0, 0.064]], 12, blue, S.PAINT)
	k.board(v + Vector3(0.02, 0.10, 0), Vector3(0.14, 0.075, 0.075), Basis(), blue, S.PAINT, 0.010)
	k.board(v + Vector3(-0.085, 0.10, 0), Vector3(0.05, 0.08, 0.11), Basis(), blue, S.PAINT, 0.008)
	k.board(v + Vector3(-0.03, 0.145, 0), Vector3(0.03, 0.03, 0.12), Basis(), STEEL, S.METAL, 0.003)
	k.tube([v + Vector3(-0.10, 0.085, 0), v + Vector3(-0.20, 0.085, 0)], 0.011, 7, STEEL, S.METAL)
	k.tube([v + Vector3(-0.185, 0.085, -0.075), v + Vector3(-0.185, 0.085, 0.075)], 0.006, 6, STEEL, S.METAL)
	# the board with the holes: painted shapes, nothing on them
	var px := HX - 0.185
	k.board(Vector3(px, 1.62, mid), Vector3(2.7, 0.016, 0.95), Basis(Vector3.BACK, Vector3.LEFT, Vector3.BACK.cross(Vector3.LEFT)), Color(0.88, 0.84, 0.74), S.PAINT, 0.003)
	var on := Pen.flat(Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(px - 0.0098, 0, mid)))
	var c := Color(0.80, 0.28, 0.18)
	var shapes := [[[-1.10, 1.35], [-1.10, 1.80]], [[-1.20, 1.83], [-0.99, 1.83], [-0.97, 1.78]], [[-0.62, 1.36], [-0.62, 1.70]], [[-0.68, 1.86], [-0.68, 1.76], [-0.62, 1.71], [-0.56, 1.76], [-0.56, 1.86]],
			[[-0.25, 1.42], [-0.12, 1.42], [-0.12, 1.56], [-0.25, 1.56], [-0.25, 1.42]], [[-0.10, 1.55], [0.42, 1.72], [0.40, 1.62], [-0.08, 1.44]], [[0.72, 1.36], [0.72, 1.62]], [[0.72, 1.66], [0.72, 1.88]], [[1.0, 1.36], [1.0, 1.58]], [[1.0, 1.62], [1.0, 1.80]],
			[[-0.2, 1.90], [0.02, 1.94], [0.24, 1.90]]]
	for i in shapes.size():
		var p := PackedVector2Array()
		for q: Array in shapes[i]:
			p.append(Vector2(q[0], q[1]))
		k._stroke(p, false, 0.034 if i in [7, 9] else 0.022, 0.0, i * 0.0008, on, c, S.PAINT)
	for i in 16:
		var hk := Vector3(px - 0.008, 1.30 + 0.60 * Pen.h(i, 31), mid - 1.25 + 2.5 * Pen.h(i, 32))
		k.tube([hk, hk + Vector3(-0.030, -0.004, 0), hk + Vector3(-0.034, 0.014, 0)], 0.0028, 4, STEEL, S.METAL, 2)


# Steel shelves along the -x wall: boards at 0.42, 1.14 and 1.86.
static func _shelves(k: Pen) -> void:
	var x := -HX + 0.44
	var z0 := -2.95
	var z1 := 0.05
	var mid := (z0 + z1) * 0.5
	var along := Basis(Vector3.BACK, Vector3.UP, Vector3.BACK.cross(Vector3.UP))
	for z: float in [z0 + 0.03, mid, z1 - 0.03]:
		for dx: float in [-0.23, 0.23]:
			k.board(Vector3(x + dx, 0.99, z), Vector3(1.78, 0.035, 0.035), Basis(Vector3.BACK, PI * 0.5), Color(0.36, 0.40, 0.45), S.PAINT, 0.003)
			k.box(Vector3(x + dx, 0.99, z), Vector3(0.036, 1.78, 0.036))
		for y: float in [0.42, 1.14, 1.86]:
			k.board(Vector3(x, y - 0.035, z), Vector3(0.44, 0.045, 0.02), Basis(), Color(0.36, 0.40, 0.45), S.PAINT, 0.002)
	for y: float in [0.42, 1.14, 1.86]:
		for i in 3:
			k.board(Vector3(x - 0.16 + i * 0.16, y - 0.0115, mid), Vector3(z1 - z0, 0.023, 0.157), along, PINE.darkened(0.06 + 0.10 * Pen.h(i, int(y * 10.0))), S.WOOD, 0.003, 0, PINE)
		k.box(Vector3(x, y - 0.018, mid), Vector3(0.48, 0.036, z1 - z0))


# ---------------------------------------------------------------- the tree house: a deck on four posts, a stair, a hut of whatever boards there were

const DECK := 2.4

static func _tree_house(k: Pen) -> void:
	var hx := 1.6
	var z0 := -2.95
	var z1 := 0.05
	var mz := (z0 + z1) * 0.5
	var posts := [Vector3(-hx + 0.12, 0, z0 + 0.12), Vector3(hx - 0.12, 0, z0 + 0.12), Vector3(-hx + 0.12, 0, z1 - 0.12), Vector3(hx - 0.12, 0, z1 - 0.12)]
	for i in 4:
		var p: Vector3 = posts[i]
		var tall := DECK + 0.93
		k.lathe(p, [[0.0, -0.02], [0.095, -0.02], [0.086, 1.2], [0.080, tall - 0.02], [0.070, tall], [0.0, tall + 0.004]], 12, PINE.darkened(0.22 + 0.10 * Pen.h(i, 41)), S.WOOD, Basis(), func(q: Vector3) -> Vector3: return q + Vector3(0.020 * sin(q.y * 1.7 + i), 0, 0.018 * cos(q.y * 1.3 + i * 2.0)))
		k.cyl(p + Vector3(0, tall * 0.5, 0), 0.09, tall)
		k.wound(p, 0.086, DECK - 0.24, 4, 0.015, 12, HEMP)
	for sx: float in [-1.0, 1.0]:   # beams, and braces to them
		k.board(Vector3(sx * (hx - 0.12), DECK - 0.115, mz), Vector3(z1 - z0 + 0.1, 0.14, 0.075), Basis(Vector3.BACK, Vector3.UP, Vector3.BACK.cross(Vector3.UP)), PINE.darkened(0.25), S.WOOD, 0.008, 0, PINE)
		for e: Array in [[z0 + 0.12, 1.0], [z1 - 0.12, -1.0]]:
			var a := Vector3(sx * (hx - 0.12), DECK - 0.80, e[0])
			var b := Vector3(sx * (hx - 0.12), DECK - 0.18, float(e[0]) + 0.62 * float(e[1]))
			k.board((a + b) * 0.5, Vector3(a.distance_to(b), 0.05, 0.07), Pen.basis_x(b - a), PINE.darkened(0.2), S.WOOD, 0.006, 0, PINE)
	var paints := [Color(0.80, 0.30, 0.22), Color(0.30, 0.52, 0.62), Color(0.93, 0.76, 0.34), Color(0.52, 0.66, 0.40), Color(0.90, 0.88, 0.80)]
	for i in 17:   # the deck, a board each hand's breadth, no two sawn alike
		var z := z0 + 0.09 + (z1 - z0 - 0.18) * i / 16.0
		var long := hx * 2.0 + 0.05 + 0.10 * Pen.h(i, 42)
		k.board(Vector3(0.05 * (Pen.h(i, 43) - 0.5), DECK - 0.021, z), Vector3(long, 0.042, 0.168), Basis(Vector3.UP, 0.008 * (Pen.h(i, 44) - 0.5)), PINE.darkened(0.04 + 0.20 * Pen.h(i, 45)), S.WOOD, 0.006, 0, PINE.lightened(0.1))
	k.box(Vector3(0, DECK - 0.06, mz), Vector3(hx * 2.0, 0.12, z1 - z0))
	# the stair, steep: ten treads between two boards; a smooth way up it
	var run := 2.45
	var sw := 0.42
	var sxm := -0.85
	for sx: float in [-1.0, 1.0]:
		var a := Vector3(sxm + sx * sw, 0.02, z1 + run)
		var b := Vector3(sxm + sx * sw, DECK - 0.09, z1 + 0.02)
		k.board((a + b) * 0.5, Vector3(a.distance_to(b), 0.17, 0.045), Pen.basis_x(b - a), PINE.darkened(0.18), S.WOOD, 0.007, 0, PINE)
		# a rail along it
		var c := Vector3(sxm + sx * (sw + 0.035), 0.0, z1 + run - 0.15)
		k.board(c + Vector3(0, 0.56, 0), Vector3(1.12, 0.05, 0.05), Basis(Vector3.BACK, PI * 0.5), PINE.darkened(0.1), S.WOOD, 0.006)
		k.box(c + Vector3(0, 0.56, 0), Vector3(0.05, 1.12, 0.05))
		k.tube([c + Vector3(0, 1.04, 0.0), c + Vector3(0, 1.85, -1.10), Vector3(sxm + sx * (sw + 0.035), DECK + 0.86, z1 - 0.10)], 0.020, 7, HEMP, S.ROPE)
	for i in 9:
		var t := (i + 1) / 10.0
		k.board(Vector3(sxm, DECK * t - 0.02, z1 + run * (1.0 - t) - 0.03), Vector3(sw * 2.0 - 0.02, 0.040, 0.23), Basis(Vector3.UP, 0.02 * (Pen.h(i, 46) - 0.5)), (paints[i % 5] as Color) if i in [2, 5, 6] else PINE.darkened(0.06 + 0.16 * Pen.h(i, 47)), S.PAINT if i in [2, 5, 6] else S.WOOD, 0.006, 0, PINE)
	k.hull([Vector3(sxm - sw, 0, z1 + run + 0.05), Vector3(sxm + sw, 0, z1 + run + 0.05), Vector3(sxm - sw, DECK, z1), Vector3(sxm + sw, DECK, z1), Vector3(sxm - sw, DECK - 0.3, z1), Vector3(sxm + sw, DECK - 0.3, z1),
			Vector3(sxm - sw, 0, z1 + run - 0.25), Vector3(sxm + sw, 0, z1 + run - 0.25)])
	# the railing: two ropes and odd pickets, open where the stair comes up
	var rails := [[posts[2], posts[0]], [posts[3], posts[1]], [Vector3(0.10, 0, z1 - 0.12), posts[3]]]
	k.lathe(Vector3(0.10, DECK, z1 - 0.12), [[0.0, 0.0], [0.045, 0.0], [0.040, 0.92], [0.0, 0.93]], 9, PINE.darkened(0.2), S.WOOD)
	for r: Array in rails:
		var a: Vector3 = r[0] + Vector3.UP * (DECK + 0.80)
		var b: Vector3 = r[1] + Vector3.UP * (DECK + 0.80)
		var d := (b - a)
		k.board((a + b) * 0.5, Vector3(d.length(), 0.045, 0.085), Pen.basis_x(d), PINE.darkened(0.08), S.WOOD, 0.006)
		var n := roundi(d.length() / 0.17)
		for i in range(1, n):
			var p := a.lerp(b, float(i) / n) + Vector3(0, -0.40 + 0.03 * Pen.h(i, 48), 0)
			var painted := Pen.h(i, 49 + n) > 0.55
			k.board(p, Vector3(0.80 + 0.10 * Pen.h(i, 50), 0.022, 0.085), Basis(Vector3.UP, d.normalized().cross(Vector3.UP), Vector3.UP.cross(d.normalized().cross(Vector3.UP))) * Basis(Vector3.UP, 0.05 * (Pen.h(i, 51) - 0.5)), (paints[(i * 3 + n) % 5] as Color) if painted else PINE.darkened(0.15 * Pen.h(i, 52)), S.PAINT if painted else S.WOOD, 0.005, 0, PINE)
		k.box((a + b) * 0.5 - Vector3.UP * 0.38, Vector3(0.05 if absf(d.x) < 0.1 else absf(d.x), 0.86, 0.05 if absf(d.z) < 0.1 else absf(d.z)))
	_hut(k, paints)


static func _hut(k: Pen, paints: Array) -> void:
	var hx := 1.15
	var z0 := -2.72
	var z1 := -1.02
	var mz := (z0 + z1) * 0.5
	var y0 := DECK
	var y1 := DECK + 1.62
	# walls of upright boards, each its own color; a doorway in front, a window left and right
	var runs := [[Vector3(0, 0, z1), Vector3.RIGHT, Vector3.BACK, hx, [[-0.42, 0.42, y0, y0 + 1.42]]], [Vector3(0, 0, z0), Vector3.RIGHT, Vector3.FORWARD, hx, []],
			[Vector3(hx, 0, mz), Vector3.BACK, Vector3.RIGHT, (z1 - z0) * 0.5, [[-0.34, 0.34, y0 + 0.62, y0 + 1.22]]], [Vector3(-hx, 0, mz), Vector3.BACK, Vector3.LEFT, (z1 - z0) * 0.5, [[-0.34, 0.34, y0 + 0.62, y0 + 1.22]]]]
	for wi in runs.size():
		var w: Array = runs[wi]
		var o: Vector3 = w[0]
		var al: Vector3 = w[1]
		var out: Vector3 = w[2]
		var half: float = w[3]
		var n := roundi(half * 2.0 / 0.19)
		for i in n:
			var u0 := -half + half * 2.0 * i / n
			var u1 := -half + half * 2.0 * (i + 1) / n
			var c: Color = paints[(i * 2 + wi * 3 + int(Pen.h(i, wi) * 3.0)) % 5] if Pen.h(i, 60 + wi) > 0.3 else PINE.darkened(0.12)
			var sub := S.PAINT if Pen.h(i, 60 + wi) > 0.3 else S.WOOD
			for r: Array in Pen.cut((u0 + u1) * 0.5 - 0.01, (u0 + u1) * 0.5 + 0.01, y0, y1, w[4]):
				var foot: float = r[2]
				var head: float = r[3] - (0.03 * Pen.h(i, 70) if r[3] >= y1 - 0.01 else 0.0)
				k.board(o + al * ((u0 + u1) * 0.5) + Vector3.UP * ((foot + head) * 0.5) - out * 0.018 * (i % 2), Vector3(head - foot, 0.030, u1 - u0 + 0.014), Basis(Vector3.UP, out, Vector3.UP.cross(out)), c, sub, 0.005, 0, PINE)
		for r: Array in Pen.cut(-half, half, y0, y1, w[4]):
			k.box(o + al * ((r[0] + r[1]) * 0.5) + Vector3.UP * ((r[2] + r[3]) * 0.5), Vector3(r[1] - r[0], 0.06, r[3] - r[2]), Basis(al, out, al.cross(out).normalized()))
		for h: Array in w[4]:
			for sx in 2:
				k.board(o + al * (float(h[sx]) + (0.03 if sx else -0.03)) + Vector3.UP * ((h[2] + h[3]) * 0.5) + out * 0.030, Vector3(h[3] - h[2], 0.032, 0.085), Basis(Vector3.UP, out, Vector3.UP.cross(out)), PINE.lightened(0.08), S.WOOD, 0.005, 0, PINE)
			k.board(o + al * ((h[0] + h[1]) * 0.5) + Vector3.UP * (float(h[3]) + 0.035) + out * 0.036, Vector3(h[1] - h[0] + 0.24, 0.040, 0.095), Basis(al, out, al.cross(out).normalized()) * Basis(Vector3.UP, 0.02), PINE.lightened(0.05), S.WOOD, 0.005, 0, PINE)
			if h[2] > y0 + 0.1:
				k.board(o + al * ((h[0] + h[1]) * 0.5) + Vector3.UP * (float(h[2]) - 0.02) + out * 0.045, Vector3(h[1] - h[0] + 0.20, 0.036, 0.16), Basis(al, Vector3.UP, al.cross(Vector3.UP)), PINE, S.WOOD, 0.005, 0, PINE)
	# a roof of two sheets of tin, one patched, its gables boarded
	var ridge := y1 + 0.66
	for sz: float in [z0, z1]:
		k.plate(PackedVector2Array([Vector2(-hx, y1 - 0.02), Vector2(hx, y1 - 0.02), Vector2(0, ridge - 0.03)]), 0.035, Transform3D(Basis(), Vector3(0, 0, sz)), PINE.darkened(0.14), S.WOOD)
		k.hull([Vector3(-hx, y1, sz - 0.03), Vector3(hx, y1, sz - 0.03), Vector3(0, ridge - 0.04, sz - 0.03), Vector3(-hx, y1, sz + 0.03), Vector3(hx, y1, sz + 0.03), Vector3(0, ridge - 0.04, sz + 0.03)])
	var over := hx + 0.26
	var s := (ridge - y1) / hx
	for sx: float in [-1.0, 1.0]:
		var tin: Color = [Color(0.36, 0.55, 0.50), Color(0.62, 0.34, 0.24)][0 if sx < 0 else 1]
		var nn := Vector3(sx * s, 1, 0).normalized()
		var d := Vector3(sx, -s, 0).normalized()
		var long := over / absf(d.x)
		for side: float in [1.0, -1.0]:
			k.sheet(1, 60, func(i: int, j: int) -> Array:
				var z := lerpf(z0 - 0.24, z1 + 0.24, j / 60.0)
				var wv := 0.014 * sin(TAU * j / 5.0)
				return [Vector3(0, ridge, z) + d * long * i + nn * (wv + (0.004 * side)), Pen.a(tin, 0.7), Vector2(z, long * i)], nn * side, S.PAINT)
		var e0 := Vector3(0, ridge, z0 - 0.24)
		var e1 := Vector3(0, ridge, z1 + 0.24)
		k.hull([e0, e1, e0 + d * long, e1 + d * long, e0 - nn * 0.05, e1 - nn * 0.05, e0 + d * long - nn * 0.05, e1 + d * long - nn * 0.05])
	k.board(Vector3(0, ridge + 0.022, mz), Vector3(z1 - z0 + 0.52, 0.03, 0.16), Basis(Vector3.BACK, Vector3.UP, Vector3.BACK.cross(Vector3.UP)), PINE.darkened(0.2), S.WOOD, 0.008, 0, PINE)
	# over the door, whose it is
	var f := Transform3D(Basis(Vector3.BACK, 0.05), Vector3(0.0, y1 + 0.03, z1 + 0.055))
	k.board(f.origin + Vector3(0, 0.10, 0), Vector3(1.24, 0.024, 0.24), f.basis * Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Color(0.93, 0.90, 0.80), S.PAINT, 0.005)
	k.words("NO ANGELS", Pen.flat(f * Transform3D(Basis(), Vector3(0, 0.035, 0.0128))), 0.135, RED, {"weight": 0.24, "gap": 0.26, "bounce": 0.9, "fit": 1.10})
	# a flag on a stick
	var m := Vector3(hx - 0.1, y1 - 0.2, z1 + 0.05)
	k.tube([m, m + Vector3(0.05, 1.45, 0.02)], 0.014, 7, PINE.darkened(0.2), S.WOOD)
	k.sheet(6, 8, func(i: int, j: int) -> Array:
		var u := j / 8.0
		var v := i / 6.0
		return [m + Vector3(0.05 + 0.62 * u, 1.42 - 0.40 * v - 0.06 * u * u, 0.02 + 0.05 * sin(u * 4.0)), Pen.a(RED, 0.8 * u), Vector2(u * 0.62, v * 0.4), Vector2(1.0, 1.0)], Vector3.BACK, 0, k.cloth)
	for sx: float in [-1.0, 1.0]:   # (horns painted on it)
		var fl := func(u: float, v: float, w: float) -> Array:
			var q := (u - 0.05) / 0.62
			return [m + Vector3(u, v - 0.06 * q * q, 0.02 + 0.05 * sin(q * 4.0) + 0.006 + w), Vector3.BACK]
		k._stroke(PackedVector2Array([Vector2(0.36 + sx * 0.05, 1.16), Vector2(0.36 + sx * 0.12, 1.21), Vector2(0.36 + sx * 0.11, 1.31)]), false, 0.040, 0.0, 0.0, fl, WHITE, S.PAINT)


# ---------------------------------------------------------------- the tube man

static func _tube_man(k: Pen, look: int) -> void:
	var skin: Color = [Color(0.90, 0.13, 0.10), Color(0.98, 0.97, 0.94)][look]
	var trim: Color = [Color(1.0, 0.74, 0.10), Color(1.0, 0.76, 0.16)][look]
	var ink: Color = [Color(0.08, 0.05, 0.08), Color(0.12, 0.26, 0.55)][look]
	# the blower: a drum on feet, a grille on each side, its throat upward
	k.board(Vector3(0, 0.05, 0), Vector3(0.96, 0.05, 0.80), Basis(), INK, S.PAINT, 0.010)
	for sz: float in [-1.0, 1.0]:
		k.lathe(Vector3(0, 0.36, sz * 0.16), [[0.30, -0.16], [0.30, 0.02], [0.285, 0.045], [0.255, 0.045], [0.25, 0.03], [0.070, 0.03], [0.070, 0.07], [0.055, 0.10], [0.0, 0.10]], 26, trim, S.PAINT, Pen.basis_y(Vector3(0, 0, sz)))
		for r: float in [0.11, 0.155, 0.20, 0.245]:
			k.ring(Vector3(0, 0.36, sz * 0.212), Pen.basis_y(Vector3(0, 0, sz)), r, 0.0045, 24, 5, STEEL, S.METAL)
		for i in 4:
			var d := Vector3(cos(PI * i / 4.0), sin(PI * i / 4.0), 0) * 0.27
			k.tube([Vector3(0, 0.36, sz * 0.218) + d, Vector3(0, 0.36, sz * 0.218) - d], 0.0045, 5, STEEL, S.METAL, 0)
	k.lathe(Vector3(0, 0.50, 0), [[0.0, 0.0], [0.31, 0.0], [0.335, 0.10], [0.350, 0.12], [0.350, 0.17], [0.335, 0.18], [0.31, 0.12], [0.0, 0.12]], 26, INK, S.PAINT)
	k.tube([Vector3(0.40, 0.10, 0.20), Vector3(0.62, 0.02, 0.30), Vector3(0.95, 0.013, 0.22), Vector3(1.3, 0.013, 0.42)], 0.012, 6, INK, S.GLOSS)
	k.box(Vector3(0, 0.34, 0), Vector3(0.72, 0.68, 0.66))
	k.cyl(Vector3(0, 1.6, 0), 0.32, 2.0)
	# himself: one tube, pinched at the neck, his head a little wider, closed over the top
	var foot := 0.62
	var top := 6.15
	var n := 22
	var rows := 46
	var rad := func(y: float) -> float:
		var r := 0.335 + 0.012 * sin(y * 5.0)
		r -= 0.075 * exp(-pow((y - 4.86) / 0.16, 2.0))
		r += 0.05 * exp(-pow((y - 5.45) / 0.40, 2.0))
		return r * sqrt(maxf(1.0 - pow(maxf(y - 5.72, 0.0) / (top - 5.72), 2.0), 0.0))
	k.sheet(rows, n, func(i: int, j: int) -> Array:
		var t := i / float(rows)
		var y := lerpf(foot, 5.72, minf(t / 0.84, 1.0)) if t < 0.84 else 5.72 + (top - 5.72) * sin((t - 0.84) / 0.16 * PI * 0.5)
		var an := TAU * j / n + PI * 0.5
		var r: float = rad.call(y)
		var c := skin
		if y < 0.80 or absf(y - 4.86) < 0.09: c = trim
		elif look == 0 and y < 2.6 and fposmod(y, 0.72) < 0.12: c = trim
		return [Vector3(cos(an) * r, y, sin(an) * r), Pen.a(c, 1.0), Vector2(j * TAU * 0.33 / n, y), Vector2(0, 0)], Vector3.ZERO, 0, k.nylon)
	# arms with three streamers for a hand
	for sx: float in [-1.0, 1.0]:
		var sy := 4.25
		var pts := []
		var rs := []
		var first := k.nylon.v.size()
		for i in 13:
			var s := i / 12.0
			pts.append(Vector3(sx * (0.27 + 1.45 * s), sy + 0.14 * sin(s * 2.4), 0.0))
			rs.append(lerpf(0.165, 0.105, s))
		k.tube(pts, rs, 12, skin, S.GLOSS, 0, false, Vector3.ZERO, k.nylon)
		for q in 4:
			var an := TAU * q / 4.0 + 0.4
			k.sheet(6, 2, func(i: int, j: int) -> Array:
				var s := i / 6.0
				return [Vector3(sx * (1.70 + 0.62 * s), sy + 0.095 + sin(an) * (0.10 + 0.10 * s) - 0.10 * s * s, cos(an) * (0.10 + 0.12 * s)) + Vector3(0, -sin(an + 1.57), -cos(an + 1.57)) * (j - 1) * 0.055, Pen.a(trim, 0.4), Vector2(j * 0.05, sy), Vector2(0, 0)], Vector3(0, sin(an), cos(an)), 0, k.nylon)
		for i in range(first, k.nylon.v.size()):   # (UV2.x: how far out it is; UV.y: his shoulder, whose sway it goes with)
			k.nylon.uv2[i] = Vector2(maxf(absf(k.nylon.v[i].x) - 0.27, 0.0001), sx)
			k.nylon.uv[i] = Vector2(k.nylon.uv[i].y, sy)
	_face(k, rad, ink, [Color(1.0, 0.97, 0.90), Color(1.0, 0.97, 0.90)][look], look)
	# what he has on his head: two horns, or a halo on a stalk of the same cloth
	if look == 0:
		for sx: float in [-1.0, 1.0]:
			var pts := []
			var rs := []
			for i in 8:
				var t := i / 7.0
				pts.append(Vector3(sx * (0.16 + 0.30 * sin(t * 2.0)), 5.92 + 0.62 * t + 0.10 * t * t, 0))
				rs.append(0.115 * (1.0 - 0.9 * pow(t, 1.4)))
			k.tube(pts, rs, 10, trim, S.GLOSS, 0, false, Vector3.ZERO, k.nylon)
	else:
		var pts := []
		for i in 30:
			pts.append(Vector3(cos(TAU * i / 30.0) * 0.40, 6.52 + 0.06 * sin(TAU * i / 30.0), sin(TAU * i / 30.0) * 0.40))
		k.tube(pts, 0.075, 9, trim, S.GLOSS, 0, true, Vector3.UP, k.nylon)
		for i in 3:
			var an := TAU * i / 3.0 + 0.5
			k.tube([Vector3(cos(an) * 0.16, 6.05, sin(an) * 0.16), Vector3(cos(an) * 0.30, 6.30, sin(an) * 0.30), Vector3(cos(an) * 0.39, 6.50, sin(an) * 0.39)], 0.018, 5, trim, S.GLOSS, 0, false, Vector3.ZERO, k.nylon)
	for i in k.nylon.v.size():   # (only an arm carries UV2: a tube puts its own number there)
		if absf(absf(k.nylon.uv2[i].y) - 1.0) > 0.000001:
			k.nylon.uv2[i] = Vector2.ZERO


# Eyes and a grin, sewn on front and back: patches lying on the tube.
static func _face(k: Pen, rad: Callable, ink: Color, white: Color, look: int) -> void:
	for sz: float in [1.0, -1.0]:
		# a patch: f(u, v) -> metres round him from his nose, height (u, v 0..1), in cols x rows so that it bends with him
		var patch := func(f: Callable, cols: int, rows: int, c: Color, off: float) -> void:
			var ids := []
			for i in rows + 1:
				for j in cols + 1:
					var q: Vector2 = f.call(j / float(cols), i / float(rows))
					var an := q.x / 0.37
					var d := Vector3(sin(an), 0, cos(an) * sz)
					ids.append(k.nylon.add(d * (float(rad.call(q.y)) + off) + Vector3.UP * q.y, d, Pen.a(c, 0.2), q, Vector2.ZERO))
			for i in rows:
				for j in cols:
					var g := i * (cols + 1) + j
					k.nylon.quad(ids[g], ids[g + 1], ids[g + cols + 2], ids[g + cols + 1])
		var disc := func(c: Vector2, rx: float, ry: float) -> Callable:
			return func(u: float, v: float) -> Vector2: return c + Vector2(cos(TAU * u) * rx, sin(TAU * u) * ry) * maxf(v, 0.001)
		for sx: float in [-1.0, 1.0]:
			patch.call(disc.call(Vector2(sx * 0.155, 5.60), 0.112, 0.145), 18, 2, white, 0.010)
			patch.call(disc.call(Vector2(sx * 0.135, 5.575), 0.058, 0.082), 14, 1, ink, 0.018)
			patch.call(disc.call(Vector2(sx * 0.135 + 0.018, 5.61), 0.018, 0.024), 8, 1, white, 0.024)
			if look == 0:   # brows that mean mischief
				patch.call(func(u: float, v: float) -> Vector2: return Vector2(sx * lerpf(0.05, 0.27, u), lerpf(5.655, 5.795, u) + (v - 0.5) * 0.062), 4, 1, ink, 0.026)
		patch.call(func(u: float, v: float) -> Vector2:
			var t := u * 2.0 - 1.0
			return Vector2(t * 0.27, 5.33 + 0.075 * t * t - v * 0.20 * (1.0 - t * t)), 12, 2, ink, 0.010)
		patch.call(func(u: float, v: float) -> Vector2:
			var t := u * 2.0 - 1.0
			return Vector2(t * 0.215, 5.322 + 0.05 * t * t - v * 0.058), 10, 1, white, 0.018)
		if look == 0:
			for sx: float in [-1.0, 1.0]:
				patch.call(func(u: float, v: float) -> Vector2: return Vector2(sx * 0.135 + (u - 0.5) * 0.07 * (1.0 - v), 5.272 - 0.08 * v), 2, 1, white, 0.021)
