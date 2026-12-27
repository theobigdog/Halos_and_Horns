# The funfair's canvas (funfair_pieces.gd): the big tent's roof on its poles, the walls laced between them, and the small stage.
extends RefCounted

const Pen = preload("res://scripts/funfair_pen.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")

# the tent: 9 x 9 m, its walls not included
const HALF := 4.40       # its eave
const EAVE := 2.75
const POINT := 6.0
const POLES := 4.26      # where its poles stand
# a wall
const TALL := 2.62
const FORMS := ["wall", "doorway (both teams)", "flap tied up (both teams, crouching)", "slit, unlaced (demons only)"]
const DOOR := Vector2(1.7, 2.12)
const FLAP := Vector2(1.14, 1.32)
const SLIT := Vector2(0.56, 1.36)
# the stage: x -3.5..3.5 (its stair on the right), z -2..2
const DECK := 1.50
const DECK_X := [-3.5, 2.6]


static func tent(k: Pen, look: int) -> void:
	var c: Array = Pen.SETS[look]
	k.canopy(Pen.rect(HALF, HALF), EAVE, POINT, 9, c, 0.42, 0.975, 10)
	for x: float in [-POLES, -1.5, 1.5, POLES]:
		for z: float in [-POLES, -1.5, 1.5, POLES]:
			if absf(x) < 2.0 and absf(z) < 2.0:
				continue
			k.lathe(Vector3(x, 0, z), [[0.0, 0.0], [0.085, 0.0], [0.085, 0.10], [0.055, 0.13], [0.052, EAVE + 0.02], [0.0, EAVE + 0.03]], 10, Pen.PINE, S.WOOD)
			k.wound(Vector3(x, 0, z), 0.052, 2.30, 4, 0.014, 10, Pen.HEMP)
			k.cyl(Vector3(x, EAVE * 0.5, z), 0.07, EAVE)
	# the king pole, banded in the tent's colors, with a hoop the lamps can hang from
	var bands := [[0.0, 0.0], [0.19, 0.0, Pen.IRON], [0.19, 0.10], [0.095, 0.14]]
	for i in 8:
		var y := 0.14 + i * 0.44
		bands.append_array([[0.092, y, c[0] if i % 2 == 0 else c[1]], [0.090, y + 0.44, c[0] if i % 2 == 0 else c[1]]])
	bands.append_array([[0.088, 3.66, Pen.PINE], [0.07, POINT - 0.05, Pen.PINE], [0.0, POINT]])
	k.lathe(Vector3.ZERO, bands, 14, Pen.PINE, S.PAINT)
	k.cyl(Vector3(0, POINT * 0.5, 0), 0.10, POINT)
	k.ring(Vector3(0, 3.72, 0), Basis(), 0.62, 0.020, 28, 7, Pen.GOLD, S.METAL)
	for i in 6:
		var an := TAU * i / 6.0
		k.tube([Vector3(cos(an) * 0.08, 4.22, sin(an) * 0.08), Vector3(cos(an) * 0.62, 3.72, sin(an) * 0.62)], 0.008, 5, Pen.HEMP, S.ROPE, 0)
	var hoop := []
	for i in 20:
		hoop.append(Vector3(cos(TAU * i / 20.0) * 0.62, 3.70, sin(TAU * i / 20.0) * 0.62))
	k.bulbs(hoop, 0.33, Vector3.DOWN, 0.045, true, true)
	# bulbs round the eave
	var rim := []
	for q: Vector2 in Pen.rect(HALF + 0.02, HALF + 0.02):
		rim.append(Vector3(q.x, EAVE + 0.045, q.y))
	k.bulbs(rim, 0.55, Vector3.UP, 0.036, true, true)
	k.finial(Vector3(0, POINT + 0.02, 0), 1.25, Pen.GOLD, c[0])
	k.pennant(Vector3(0, POINT + 0.42, 0), 1.05, 1.0, c[0], c[1])


# A canvas wall `long` m between two poles, `tall` high. look: a form for each of the color sets, one after the other.
static func wall(k: Pen, look: int, long: float, tall: float) -> void:
	var c: Array = Pen.SETS[look % 4]
	var form := look / 4
	var hole := [Vector2.ZERO, DOOR, FLAP, SLIT][form] as Vector2
	var holes := [] if form == 0 else [[-hole.x * 0.5, hole.x * 0.5, -0.1, hole.y]]
	var hx := long * 0.5
	var n := maxi(roundi(long / 0.5), 1)
	var w := long / n
	var bow := func(x: float, y: float) -> float:   # it bellies out between its seams, and is drawn tight at head and foot
		return 0.030 * absf(sin(PI * (x + hx) / w)) + 0.022 * sin(x * 2.3 + 1.0) * sin(PI * clampf(y / tall, 0.0, 1.0))
	for i in n:
		var x0 := -hx + w * i
		for r: Array in Pen.cut(x0, x0 + w, 0.012, tall, holes):
			var rows := maxi(roundi((r[3] - r[2]) / 0.45), 1)
			var cols := maxi(roundi((r[1] - r[0]) / 0.09), 2)
			k.sheet(rows, cols, func(a2: int, b2: int) -> Array:
				var x := lerpf(r[0], r[1], b2 / float(cols))
				var y := lerpf(r[2], r[3], a2 / float(rows))
				return [Vector3(x, y, bow.call(x, y)), Pen.a(c[i % 2], 0.0), Vector2(x, y), Vector2(minf(x - x0, x0 + w - x) + 0.001, minf(y, tall - y) + 0.001)], Vector3.BACK, 0, k.cloth)
	for r: Array in Pen.cut(-hx, hx, 0.0, tall, holes):
		k.box(Vector3((r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5, 0.01), Vector3(r[1] - r[0], r[3] - r[2], 0.12))
	# laced to a rope along the top; a rope along the ground, but for the way through
	k.tube([Vector3(-hx, tall + 0.045, 0), Vector3(hx, tall + 0.045, 0)], 0.014, 6, Pen.HEMP, S.ROPE)
	for i in n * 2:
		var x := -hx + w * (i + 0.5) * 0.5
		k.ring(Vector3(x, tall + 0.008, 0.012), Basis(Vector3.BACK, PI * 0.5 + 0.35), 0.042, 0.0055, 9, 4, Pen.HEMP, S.ROPE)
	for r: Array in Pen._spans(-hx, hx, 0.02, holes):
		k.tube([Vector3(r[0], 0.02, 0.012), Vector3(r[1], 0.02, 0.012)], 0.022, 7, c[2], S.GLOSS)
	match form:
		1: _curtains(k, c, hole)
		2: _flap(k, c, hole)
		3: _slit(k, hole, tall)


static func _curtains(k: Pen, c: Array, hole: Vector2) -> void:   # drawn to both sides and tied back, on a brass pole
	var y := hole.y + 0.03
	k.tube([Vector3(-hole.x * 0.5 - 0.16, y, 0.075), Vector3(hole.x * 0.5 + 0.16, y, 0.075)], 0.017, 8, Pen.GOLD, S.METAL)
	for sx: float in [-1.0, 1.0]:
		k.egg(Vector3(sx * (hole.x * 0.5 + 0.19), y, 0.075), Vector3(0.04, 0.04, 0.04), 7, 10, Pen.GOLD, S.METAL)
		k.sheet(12, 22, func(i: int, j: int) -> Array:
			var v := i / 12.0
			var u := j / 22.0
			var tie := exp(-pow((v - 0.56) / 0.13, 2.0))
			var x0 := hole.x * 0.5 + 0.13 - 0.03 * tie
			var span: float = lerpf(0.46, 0.13, smoothstep(0.0, 0.56, v)) if v < 0.56 else lerpf(0.13, 0.25, smoothstep(0.56, 1.0, v))
			var x := x0 - span * u
			return [Vector3(sx * x, y - 0.01 - (y - 0.06) * v, 0.085 + (0.030 - 0.014 * tie) * sin(u * 26.0)), Pen.a(c[0], 0.0), Vector2(u * 0.8, v * 2.1), Vector2(minf(u, 1.0 - u) * 0.8 + 0.001, (1.0 - v) * 2.0 + 0.001)], Vector3.BACK, 0, k.cloth)
		var t := Vector3(sx * (hole.x * 0.5 + 0.04), y - (y - 0.06) * 0.56, 0.085)
		k.ring(t, Basis(Vector3.BACK, sx * 0.2), 0.085, 0.017, 16, 6, c[2], S.GLOSS)
	k.tube([Vector3(-hole.x * 0.5, hole.y - 0.01, 0.012), Vector3(hole.x * 0.5, hole.y - 0.01, 0.012)], 0.016, 6, c[2], S.GLOSS)


# The way through for both teams: the flap rolled up over it and tied, its edge roped in white, a painted arrow on each side of it.
static func _flap(k: Pen, c: Array, hole: Vector2) -> void:
	var hx := hole.x * 0.5
	var white := Color(0.96, 0.94, 0.88)
	k.tube([Vector3(-hx, 0.03, 0.02), Vector3(-hx, hole.y, 0.02), Vector3(hx, hole.y, 0.02), Vector3(hx, 0.03, 0.02)], 0.020, 7, white, S.ROPE)
	var n := 5
	for i in n:   # the roll, in the wall's own stripes
		var x0 := -hx - 0.04 + (hole.x + 0.08) * i / n
		k.tube([Vector3(x0, hole.y + 0.115, 0.115), Vector3(x0 + (hole.x + 0.08) / n, hole.y + 0.115, 0.115)], 0.088, 14, c[i % 2], S.ROUGH, 3 if i in [0, n - 1] else 0)
	for sx: float in [-1.0, 1.0]:
		var x := sx * hx * 0.62
		k.ring(Vector3(x, hole.y + 0.115, 0.115), Basis(Vector3.BACK, PI * 0.5), 0.094, 0.011, 16, 5, white, S.ROPE)
		k.tube([Vector3(x, hole.y + 0.03, 0.17), Vector3(x + 0.03, hole.y - 0.06, 0.16), Vector3(x + 0.015, hole.y - 0.17, 0.12)], 0.009, 5, white, S.ROPE, 2)
		for z: float in [1.0, -1.0]:   # an arrow, down and in, on both faces
			var on := func(u: float, v: float, d: float) -> Array: return [Vector3(sx * (hx + 0.40) + u, 1.02 + v, z * (0.050 + d)), Vector3(0, 0, z)]
			k._stroke(PackedVector2Array([Vector2(sx * 0.17, 0.24), Vector2(sx * 0.10, -0.10), Vector2(-sx * 0.17, -0.22)]), false, 0.058, 0.0, 0.0, on, white, S.GLOSS)
			k._stroke(PackedVector2Array([Vector2(-sx * 0.02, -0.06), Vector2(-sx * 0.18, -0.225), Vector2(sx * 0.03, -0.32)]), false, 0.058, 0.0, 0.0014, on, white, S.GLOSS)


# The way through for demons: a seam that came undone. Black leather down both sides, eyelets, the lace hanging loose over it.
static func _slit(k: Pen, hole: Vector2, tall: float) -> void:
	var hx := hole.x * 0.5
	var top := minf(hole.y + 0.80, tall - 0.12)
	for sx: float in [-1.0, 1.0]:
		k.board(Vector3(sx * (hx + 0.045), hole.y * 0.5, 0.035), Vector3(hole.y, 0.014, 0.09), Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT), Pen.INK, S.GLOSS, 0.004)
		k.board(Vector3(sx * (hx + 0.045), hole.y * 0.5, -0.045), Vector3(hole.y, 0.014, 0.09), Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT), Pen.INK, S.GLOSS, 0.004)
		var d := Vector3(-sx * hx, top - hole.y, 0).normalized()
		for z: float in [0.047, -0.045]:
			k.board(Vector3(sx * (hx + 0.045) * 0.5, (hole.y + top) * 0.5, z), Vector3(Vector2(hx, top - hole.y).length() + 0.06, 0.013, 0.09), Basis(d, Vector3.BACK, d.cross(Vector3.BACK)), Pen.INK, S.GLOSS, 0.004)
		for i in 6:
			k.ring(Vector3(sx * (hx + 0.045), 0.14 + i * 0.22, 0.046), Basis(Vector3.RIGHT, PI * 0.5), 0.016, 0.0055, 9, 4, Pen.GOLD, S.METAL)
	# (what is left over the hole: the cloth behind the two leathers, too dark to see)
	k.plate(PackedVector2Array([Vector2(-hx, hole.y), Vector2(hx, hole.y), Vector2(0, top)]), 0.05, Transform3D(Basis(), Vector3(0, 0, 0.004)), Pen.INK, S.ROUGH)
	var lace := [Vector3(-hx * 0.55, top - 0.30, 0.062), Vector3(hx * 0.45, top - 0.38, 0.066), Vector3(-hx * 0.75, top - 0.52, 0.066), Vector3(hx * 0.7, top - 0.62, 0.064), Vector3(hx * 0.80, hole.y - 0.10, 0.070), Vector3(hx * 0.72, hole.y - 0.34, 0.066)]
	k.tube(lace, 0.009, 5, Color(0.74, 0.60, 0.42), S.ROPE)


# ---------------------------------------------------------------- the small stage

static func stage(k: Pen, look: int) -> void:
	var c: Array = Pen.SETS[look]
	var x0: float = DECK_X[0]
	var x1: float = DECK_X[1]
	var mid := (x0 + x1) * 0.5
	# the deck: boards across it, a bearer under them, legs
	for i in 14:
		var z := -2.0 + 4.0 * (i + 0.5) / 14.0
		k.board(Vector3(mid, DECK - 0.022, z), Vector3(x1 - x0, 0.044, 4.0 / 14.0 - 0.005), Basis(), Pen.PINE.darkened(0.14 * Pen.h(i, 3)), S.WOOD, 0.005, 0, Pen.PINE.lightened(0.15))
	for z: float in [-1.7, 0.0, 1.7]:
		k.board(Vector3(mid, DECK - 0.095, z), Vector3(x1 - x0 - 0.1, 0.10, 0.09), Basis(), Pen.PINE.darkened(0.25), S.WOOD, 0.006)
	k.box(Vector3(mid, DECK - 0.065, 0), Vector3(x1 - x0, 0.13, 4.0))
	for x: float in [x0 + 0.08, mid, x1 - 0.08]:
		for z: float in [-1.9, 1.9]:
			if x == mid and z > 0.0:
				continue
			k.post(Vector3(x, 0, z), DECK - 0.13, 0.11, Pen.PINE.darkened(0.2), c[0])
	# its skirt: boards in turns, with a way under at the front for both teams, another at the back, and a gap for demons on the left
	var skirt := [[Vector3(0, 0, 1.97), Vector3.RIGHT, Vector3.BACK, x0, x1, [[-2.75, -1.60, -0.1, 1.33]]], [Vector3(0, 0, -1.97), Vector3.RIGHT, Vector3.FORWARD, x0, x1, [[0.70, 1.85, -0.1, 1.33]]],
			[Vector3(x0 + 0.03, 0, 0), Vector3.BACK, Vector3.LEFT, -1.95, 1.95, [[0.30, 0.86, -0.1, 0.95]]], [Vector3(x1 - 0.03, 0, 0), Vector3.BACK, Vector3.RIGHT, -1.95, 1.95, []]]
	for s: Array in skirt:
		for r: Array in Pen.cut(s[3], s[4], 0.0, DECK - 0.05, s[5]):
			k.planks(s[0], s[1], s[2], r[0], r[1], r[2], r[3], [c[0], c[1]], 0.29, 0.030)
		for e: Array in s[5]:   # each way under has its edge: white rope for both teams, black boards for demons
			var both: bool = e[1] - e[0] > 0.8
			var o: Vector3 = s[0] + (s[2] as Vector3) * 0.035
			if both:
				k.tube([o + s[1] * e[0], o + s[1] * e[0] + Vector3.UP * e[3], o + s[1] * e[1] + Vector3.UP * e[3], o + s[1] * e[1]], 0.026, 7, Color(0.96, 0.94, 0.88), S.ROPE)
			else:
				for u: float in [e[0] - 0.035, e[1] + 0.035]:
					k.board(o + s[1] * u + Vector3.UP * (e[3] * 0.5 + 0.03), Vector3(e[3] + 0.06, 0.03, 0.07), Basis(Vector3.UP, s[2], Vector3.UP.cross(s[2])), Pen.INK, S.PAINT, 0.004)
				k.board(o + s[1] * ((e[0] + e[1]) * 0.5) + Vector3.UP * (e[3] + 0.035), Vector3(e[1] - e[0] + 0.14, 0.034, 0.07), Basis(s[1], s[2], (s[1] as Vector3).cross(s[2])), Pen.INK, S.PAINT, 0.004)
	# a gilt edge, and lamps along the front in scallop shells
	k.board(Vector3(mid, DECK - 0.03, 2.012), Vector3(x1 - x0, 0.09, 0.03), Basis(), c[2], S.GLOSS, 0.005)
	for i in 8:
		var x := lerpf(x0 + 0.35, x1 - 0.35, i / 7.0)
		k.lathe(Vector3(x, DECK, 1.86), [[0.0, 0.0], [0.09, 0.0], [0.10, 0.02], [0.0, 0.025]], 10, Pen.GOLD, S.METAL)
		for side: float in [1.0, -1.0]:   # (its back and its hollow, joined at the rim)
			k.sheet(4, 8, func(a2: int, b2: int) -> Array:
				var an := PI * b2 / 8.0
				var v := a2 / 4.0
				var thin := 0.0 if side > 0.0 else 0.007 * (1.0 - v) * sin(an)
				return [Vector3(x + cos(an) * (0.09 + 0.05 * v), DECK + 0.015 + 0.17 * v * (0.75 + 0.25 * sin(an)), 1.86 + sin(an) * (0.07 + 0.035 * v) - thin), Pen.GOLD, Vector2(an * 0.1, v * 0.17)], Vector3(0, 0, side), S.METAL)
		k.egg(Vector3(x, DECK + 0.075, 1.85), Vector3(0.042, 0.055, 0.042), 6, 8, Pen.a(Pen.BULB, 1.0), S.GLOW)
	# the stair, up along the right side
	var sx := x1 + 0.45
	for i in 6:
		var y := DECK * (i + 1) / 7.0
		var z := 1.72 - 0.30 * i
		k.board(Vector3(sx, y - 0.022, z), Vector3(0.86, 0.044, 0.31), Basis(), Pen.PINE.darkened(0.12 * Pen.h(i, 9)), S.WOOD, 0.006, 0, Pen.PINE.lightened(0.1))
		k.board(Vector3(sx, y * 0.5 - 0.02, z + 0.135), Vector3(0.80, y - 0.045, 0.024), Basis(), c[i % 2], S.PAINT, 0.004)
		k.box(Vector3(sx, y * 0.5, z), Vector3(0.88, y, 0.30))
	k.box(Vector3(sx, DECK * 0.5, -0.38), Vector3(0.88, DECK, 0.62))
	k.board(Vector3(sx, DECK - 0.022, -0.38), Vector3(0.88, 0.044, 0.62), Basis(), Pen.PINE, S.WOOD, 0.006)
	k.planks(Vector3(0, 0, -0.67), Vector3.RIGHT, Vector3.FORWARD, x1 + 0.02, x1 + 0.88, 0.0, DECK - 0.05, [c[0], c[1]], 0.29, 0.03, false)
	k.planks(Vector3(x1 + 0.865, 0, 0), Vector3.BACK, Vector3.RIGHT, -0.66, -0.10, 0.0, DECK - 0.05, [c[0], c[1]], 0.28, 0.03, false)
	# four posts, the painted sun behind, the awning over it
	for x: float in [x0 + 0.12, x1 - 0.12]:
		k.post(Vector3(x, DECK, -1.86), 3.30, 0.11, c[0], c[2])
		k.post(Vector3(x, DECK, 0.75), 2.72, 0.11, c[0], c[2])
	var foot := Vector3(mid, DECK + 0.02, -1.80)
	var hw := (x1 - x0) * 0.5 - 0.20
	var high := 3.05
	for i in 16:   # rays out of a half sun that stands on the boards
		var a0 := PI * i / 16.0
		var a1 := PI * (i + 1) / 16.0
		var far := func(an: float) -> Vector3:
			var d := Vector2(cos(an), sin(an))
			var r := minf(hw / maxf(absf(d.x), 0.001), high / maxf(d.y, 0.001))
			return foot + Vector3(d.x * r, d.y * r, 0)
		var pts := [far.call(a0), far.call(a1)]
		var corner := Vector3.INF
		if absf(pts[0].x - pts[1].x) > 0.001 and absf(pts[0].y - pts[1].y) > 0.001:
			corner = foot + Vector3(signf(cos((a0 + a1) * 0.5)) * hw, high, 0)
		var tris := [[foot, pts[0], pts[1]]] if corner == Vector3.INF else [[foot, pts[0], corner], [foot, corner, pts[1]]]
		for t: Array in tris:
			var id := []
			for q: Vector3 in t:
				id.append(k.cloth.add(q, Vector3.BACK, Pen.a(c[i % 2], 0.0), Vector2(q.x, q.y), Vector2.ONE))
			k.cloth.tri(id[0], id[1], id[2])
	var sun := PackedVector2Array([Vector2(-0.95, 0.0)])
	for i in 21:
		sun.append(Vector2.from_angle(PI - PI * i / 20.0) * 0.95)
	k.plate(sun, 0.05, Transform3D(Basis(), foot + Vector3(0, 0, 0.04)), Pen.GOLD, S.GLOSS)
	for s: float in [-1.0, 1.0]:   # (he is pleased with himself)
		k.horn(foot + Vector3(s * 0.52, 0.72, 0.05), Vector3(s, 0, 0), 0.62, 0.11, c[0], 9)
		k._stroke(PackedVector2Array([Vector2(s * 0.20, 0.42), Vector2(s * 0.32, 0.50), Vector2(s * 0.45, 0.42)]), false, 0.05, 0.0, 0.0, Pen.flat(Transform3D(Basis(), foot + Vector3(0, 0, 0.066))), Pen.INK, S.GLOSS)
	k._stroke(PackedVector2Array([Vector2(-0.36, 0.20), Vector2(-0.18, 0.12), Vector2(0.0, 0.10), Vector2(0.18, 0.12), Vector2(0.36, 0.20)]), false, 0.05, 0.0, 0.0, Pen.flat(Transform3D(Basis(), foot + Vector3(0, 0, 0.066))), Pen.INK, S.GLOSS)
	k.box(foot + Vector3(0, high * 0.5, -0.03), Vector3(hw * 2.0, high, 0.08))
	var back := DECK + 3.32
	var front := DECK + 2.74
	k.board(Vector3(mid, back - 0.05, -1.86), Vector3(x1 - x0 + 0.1, 0.11, 0.12), Basis(), c[0], S.PAINT, 0.006)
	k.board(Vector3(mid, front - 0.05, 0.75), Vector3(x1 - x0 + 0.1, 0.11, 0.12), Basis(), c[0], S.PAINT, 0.006)
	var n := 12
	for i in n:
		var u0 := lerpf(x0 - 0.10, x1 + 0.10, i / float(n))
		var w := (x1 - x0 + 0.20) / n
		k.sheet(6, 2, func(a2: int, b2: int) -> Array:
			var v := a2 / 6.0
			return [Vector3(u0 + w * b2 / 2.0, lerpf(back + 0.02, front + 0.02, v) - 0.10 * sin(PI * v), lerpf(-1.98, 1.02, v)), Pen.a(c[i % 2], 0.0), Vector2(w * b2 / 2.0, v * 3.1), Vector2(minf(b2, 2 - b2) * w * 0.5 + 0.001, 1.0)], Vector3.UP, 0, k.cloth)
		k.sheet(3, 6, func(a2: int, b2: int) -> Array:
			var u := b2 / 6.0
			var v := a2 / 3.0 * 0.36 * (0.62 + 0.38 * pow(sin(PI * u), 0.7))
			return [Vector3(u0 + w * u, front + 0.02 - v, 1.03 + 0.05 * v), Pen.a(c[i % 2] if a2 < 3 else c[2], 0.35 * v), Vector2(w * u, v), Vector2(1.0, 0.36 - v + 0.001)], Vector3.BACK, 0, k.cloth)
	k.hull([Vector3(x0 - 0.1, back, -1.98), Vector3(x1 + 0.1, back, -1.98), Vector3(x0 - 0.1, front, 1.02), Vector3(x1 + 0.1, front, 1.02), Vector3(x0 - 0.1, back - 0.1, -1.98), Vector3(x1 + 0.1, back - 0.1, -1.98), Vector3(x0 - 0.1, front - 0.1, 1.02), Vector3(x1 + 0.1, front - 0.1, 1.02)])
	k.bulbs([Vector3(x0 - 0.05, front + 0.05, 1.05), Vector3(x1 + 0.05, front + 0.05, 1.05)], 0.33, Vector3(0, 0.6, 1), 0.036, false, true)
	k.sign(Transform3D(Basis(), Vector3(mid, front + 0.42, 1.06)), 3.4, 0.78, "TALENT SHOW", Pen.INK, Pen.GOLD, Pen.GOLD, true, "TALENT OPTIONAL")
	for x: float in [x0 + 0.12, x1 - 0.12]:
		k.finial(Vector3(x, front + 0.12, 0.80), 0.8, Pen.GOLD, c[0])
