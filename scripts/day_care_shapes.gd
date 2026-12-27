# The shapes of the giant nursery (day_care_pieces.gd has the kinds, their sizes and what is solid). Everything heaven ordered came in
# size "Almighty": about six and a half times what a cherub needs. Meters; origin the bottom middle, front +z.
extends RefCounted

const Kit = preload("res://scripts/day_care_kit.gd")

const CREAM := Color(0.965, 0.93, 0.855)
const WHITE := Color(0.985, 0.965, 0.93)
const LILAC := Color(0.735, 0.645, 0.875)
const ROSE := Color(0.93, 0.60, 0.62)
const SKY := Color(0.50, 0.73, 0.91)
const MINT := Color(0.53, 0.80, 0.68)
const SUN := Color(0.965, 0.76, 0.33)
const CORAL := Color(0.92, 0.46, 0.36)
const PLUM := Color(0.52, 0.40, 0.70)
const BEECH := Color(0.89, 0.72, 0.51)
const GOLD := Color(0.93, 0.72, 0.30)
const INK := Color(0.30, 0.24, 0.40)
const PAGE := Color(0.95, 0.91, 0.80)

# the wall
const W := 11.0
const H := 14.0
const BASE := 1.35                                  # the baseboard's height
const RAIL := 4.35                                  # the chair rail's
const WIN := Rect2(-3.2, 5.4, 6.4, 6.2)             # the window's opening
const DOOR := Vector2(4.8, 10.4)
const HOLE := Vector2(0.64, 1.28)                   # a mouse hole: a demon fits, an angel doesn't
const HOLES := [-1.9, 1.9]
const DEN := Vector3(5.6, 1.7, 1.5)                 # what is behind the two of them

# the crib
const CRIB := Vector3(10.8, 8.0, 6.2)
const BED := 3.45                                   # the mattress's top
const BARS := 12
const BAR_STEP := 0.82
const GONE := {1: [3, 9], -1: [6]}                  # side -> bars that are missing (an angel fits there)

# the bookcase
const CASE := Vector3(9.6, 9.2, 2.6)
const B := 0.24                                     # a board
const BAY := 2.88
const LEVEL := [0.3, 3.39, 6.24, 9.1]               # what one stands on: plinth, two shelves, the top

# the chest
const CHEST := Vector3(9.0, 3.6, 5.6)
const CHEST_FLOOR := 0.75
const ARCH := Vector3(1.7, 2.25, 2.35)              # its two archways: wide, high over the floor, how far from the middle


static func build(kind: String, look: int) -> Array:
	return bag(kind, look).meshes()


static func bag(kind: String, look: int) -> RefCounted:
	var k: RefCounted = Kit.new()
	k.seed_ = fposmod(hash(kind) * 0.000137 + look * 0.29, 1.0)
	match kind:
		"dc_wall": _wall(k, look)
		"dc_block": _block(k, look)
		"dc_crib": _crib(k, look)
		"dc_toy_chest": _chest(k, look)
		"dc_bookcase": _bookcase(k, look)
		"dc_track": _track(k, look)
		"dc_train": _train(k, look)
		"dc_mobile": _mobile(k)
	return k


# ---------------------------------------------------------------- cut-out pictures, about 1 across

static func arc(c: Vector2, r: float, a0: float, a1: float, n: int) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n + 1:
		o.append(c + Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * r)
	return o


static func star(r := 0.5, inner := 0.5, points := 5) -> PackedVector2Array:   # soft-tipped
	var o := PackedVector2Array()
	for i in points:
		var a := PI * 0.5 + TAU * i / points
		for d in [-0.09, 0.0, 0.09]:
			o.append(Vector2.from_angle(a + d) * r * (1.0 if d == 0.0 else 0.955))
		o.append(Vector2.from_angle(a + PI / points) * r * inner)
	return o


static func cloud(s := 1.0) -> PackedVector2Array:
	const C := [[-0.29, -0.02, 0.17], [-0.07, 0.1, 0.24], [0.2, 0.04, 0.2], [0.38, -0.06, 0.13], [-0.4, -0.09, 0.1]]
	var o := PackedVector2Array()
	for i in 56:
		var d := Vector2.from_angle(TAU * i / 56.0 + 0.01)
		var from := Vector2(0.02, -0.05)
		var far := 0.0
		for c: Array in C:
			var m := from - Vector2(c[0], c[1])
			var q := m.dot(d)
			var disc: float = q * q - m.length_squared() + c[2] * c[2]
			if disc >= 0.0:
				far = maxf(far, -q + sqrt(disc))
		var p := from + d * far
		p.y = maxf(p.y, -0.19)
		if o.is_empty() or o[-1].distance_to(p) > 0.004:
			o.append(p)
	for i in o.size():
		o[i] *= s
	return o


static func moon(r := 0.5) -> PackedVector2Array:
	var o := PackedVector2Array()
	# (two circles that meet: the big one's far side, and the bite's edge back again)
	var c := Vector2(0.42, 0.2) * r
	var rb := 0.84 * r
	var d := c.length()
	var x := (d * d + r * r - rb * rb) / (2.0 * d)
	var way := c.angle()
	var ha := acos(clampf(x / r, -1.0, 1.0))
	for i in 29:
		o.append(Vector2.from_angle(way + ha + (TAU - 2.0 * ha) * i / 28.0) * r)
	var hb := acos(clampf((d - x) / rb, -1.0, 1.0))
	for i in range(1, 20):
		o.append(c + Vector2.from_angle(way + PI + hb - 2.0 * hb * i / 20.0) * rb)
	return o


static func heart(s := 0.5) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in 36:
		var t := TAU * (i + 0.5) / 36.0
		if i in [0, 35]:
			t = 0.0 if i == 0 else TAU - 0.32
		o.append(Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t) + 2.0) / 17.0 * s)
	return o


static func leaf(long: float, wide: float, n := 9) -> PackedVector2Array:   # a feather's shape, from its quill up: narrow at the foot, round at the tip
	var o := PackedVector2Array()
	var at_ := func(t: float, sd: float) -> Vector2:
		var w := wide * 0.5 * pow(sin(PI * pow(t, 1.25)), 0.62) * (0.45 + 0.55 * smoothstep(0.0, 0.6, t))
		return Vector2(sd * w + 0.05 * long * t * t, long * t)
	for i in n + 1:
		var t := 1.0 - pow(1.0 - float(i) / n, 1.6)
		o.append(at_.call(clampf(t, 0.004, 0.996), 1.0))
	for i in range(n, -1, -1):
		var t := 1.0 - pow(1.0 - float(i) / n, 1.6)
		o.append(at_.call(clampf(t, 0.004, 0.996), -1.0))
	return o


static func feather(k: RefCounted, mat: String, xf: Transform3D, long: float, deep: float, col: Color) -> void:
	k.plate(mat, xf, leaf(long, long * 0.3), deep, deep * 0.45, col)
	k.tube(mat, [xf * Vector3(0, -long * 0.12, deep * 0.5), xf * Vector3(long * 0.012, long * 0.45, deep), xf * Vector3(long * 0.04, long * 0.9, deep)], [long * 0.016, long * 0.013, long * 0.004], col.darkened(0.14), 5)


# A wing spread to one side (sd 1: to +x), about `s` long.
static func wing(k: RefCounted, mat: String, xf: Transform3D, s: float, sd: float, deep: float, col: Color) -> void:
	for i in 6:
		var a := deg_to_rad(8.0 + i * 15.0)
		var l: float = s * [0.62, 0.8, 0.95, 1.0, 0.92, 0.72][i]
		k.plate(mat, xf * Transform3D(Basis(Vector3.BACK, -sd * (PI * 0.5 - a) ), Vector3(sd * s * 0.05, 0, deep * 0.12 * i)), leaf(l, l * 0.27, 7), deep, deep * 0.45, col.darkened(0.03 * (5 - i)), true)
	for i in 4:
		var a := deg_to_rad(14.0 + i * 19.0)
		k.plate(mat, xf * Transform3D(Basis(Vector3.BACK, -sd * (PI * 0.5 - a)), Vector3(sd * s * 0.03, 0, deep * 0.9 + deep * 0.1 * i)), leaf(s * 0.45, s * 0.15, 6), deep * 0.8, deep * 0.35, col.lightened(0.04), true)


static func halo(k: RefCounted, mat: String, xf: Transform3D, r: float, th: float, col := GOLD, n := 40) -> void:   # a ring lying in the x-z plane
	var pts := []
	for i in n:
		var a := TAU * i / n
		pts.append(xf * Vector3(cos(a) * r, 0, sin(a) * r))
	k.tube(mat, pts, th, col, 10, true)


static func at(x: float, y: float, z: float, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(x, y, z))


# A flat piece of wall in the x-y plane.
static func face(k: RefCounted, mat: String, x0: float, x1: float, y0: float, y1: float, z: float, col: Color, n := Vector3.BACK) -> void:
	var q := []
	for p: Vector2 in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]:
		q.append([Vector3(p.x, p.y, z), n, col, p])
	k.quad(mat, q[0], q[1], q[2], q[3])


# A flat piece in any plane: corner, two sides, its front.
static func flat(k: RefCounted, mat: String, o: Vector3, u: Vector3, v: Vector3, col: Color, n: Vector3) -> void:
	var q := []
	for p: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		q.append([o + u * p.x + v * p.y, n, col, Vector2(p.x * u.length(), p.y * v.length())])
	k.quad(mat, q[0], q[1], q[2], q[3])


# A molding along x: prof [(height, how far out), ...] from its foot up its front.
static func molding(k: RefCounted, mat: String, prof: Array, x0: float, x1: float, col: Color) -> void:
	k.next()
	var up := 0.0
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var c: Vector2 = prof[i + 1]
		var d := (c - a).normalized()
		var n := Vector3(0, -d.y, d.x)
		var l := a.distance_to(c)
		k.quad(mat, [Vector3(x0, a.x, a.y), n, col, Vector2(x0, up)], [Vector3(x1, a.x, a.y), n, col, Vector2(x1, up)], [Vector3(x1, c.x, c.y), n, col, Vector2(x1, up + l)], [Vector3(x0, c.x, c.y), n, col, Vector2(x0, up + l)])
		up += l
	if prof[-1].y > 0.01:   # (its flat top, its foot)
		flat(k, mat, Vector3(x0, prof[-1].x, 0), Vector3(x1 - x0, 0, 0), Vector3(0, 0, prof[-1].y), col, Vector3.UP)
	if prof[0].y > 0.01:
		flat(k, mat, Vector3(x0, prof[0].x, 0), Vector3(x1 - x0, 0, 0), Vector3(0, 0, prof[0].y), col, Vector3.DOWN)
	var o := PackedVector2Array([Vector2(0.0, prof[0].x)])   # (its ends: out from the wall, up)
	for p: Vector2 in prof:
		if o[-1].distance_to(Vector2(p.y, p.x)) > 0.0005:
			o.append(Vector2(p.y, p.x))
	if absf(o[-1].x) > 0.0005:
		o.append(Vector2(0.0, o[-1].y))
	var idx := Geometry2D.triangulate_polygon(o)
	for x: float in [x0, x1]:
		var n := Vector3(signf(x - (x0 + x1) * 0.5), 0, 0)
		for i in range(0, idx.size(), 3):
			var t := []
			for j in 3:
				t.append([Vector3(x, o[idx[i + j]].y, o[idx[i + j]].x), n, col, Vector2.ZERO])
			k.tri(mat, t[0], t[1], t[2])


# The outsides of a box, but for the sides named in `skip` ("+x", "-z"...).
static func shell(k: RefCounted, mat: String, lo: Vector3, hi: Vector3, col: Color, skip := []) -> void:
	var d := hi - lo
	var X := Vector3(d.x, 0, 0)
	var Y := Vector3(0, d.y, 0)
	var Z := Vector3(0, 0, d.z)
	for q: Array in [["-x", lo, Z, Y, Vector3.LEFT], ["+x", lo + X, Z, Y, Vector3.RIGHT], ["-y", lo, X, Z, Vector3.DOWN], ["+y", lo + Y, X, Z, Vector3.UP], ["-z", lo, X, Y, Vector3.FORWARD], ["+z", lo + Z, X, Y, Vector3.BACK]]:
		if not q[0] in skip:
			flat(k, mat, q[1], q[2], q[3], col, q[4])


# ---------------------------------------------------------------- the nursery's wall

const BASE_PROF := [Vector2(0, 0.17), Vector2(0.06, 0.2), Vector2(0.95, 0.2), Vector2(1.0, 0.18), Vector2(1.05, 0.13), Vector2(1.14, 0.12), Vector2(1.2, 0.15), Vector2(1.27, 0.14), Vector2(1.33, 0.08), Vector2(BASE, 0.0)]
const RAIL_PROF := [Vector2(4.02, 0.0), Vector2(4.06, 0.07), Vector2(4.14, 0.1), Vector2(4.17, 0.18), Vector2(4.27, 0.23), Vector2(4.33, 0.21), Vector2(RAIL, 0.16), Vector2(RAIL + 0.002, 0.0)]
const CROWN_PROF := [Vector2(12.95, 0.0), Vector2(12.98, 0.09), Vector2(13.1, 0.11), Vector2(13.14, 0.17), Vector2(13.3, 0.22), Vector2(13.5, 0.34), Vector2(13.66, 0.54), Vector2(13.72, 0.62), Vector2(13.86, 0.66), Vector2(H, 0.66)]


# The floor and the ceiling that go with it, W x W, both standing on y = 0: broad boards, and a sky painted between beams.
const BOARD := 0.113
const LID := 0.45


static func _floor(k: RefCounted) -> void:
	shell(k, "beech", Vector3(-W * 0.5, 0, -W * 0.5), Vector3(W * 0.5, BOARD - 0.024, W * 0.5), Color(0.30, 0.20, 0.14))
	var n := 10
	var w := W / n
	for i in n:
		var cuts := [-W * 0.5, [-1.3, 2.4, 0.2, -3.0, 3.4][i % 5], W * 0.5]
		if i % 3 == 1:
			cuts.insert(1, -4.1 if i % 2 else -4.4)
		for j in cuts.size() - 1:
			var a: float = cuts[j]
			var b: float = cuts[j + 1]
			var tone := 0.05 * sin(i * 2.4 + j * 1.9)
			_board(k, a + 0.006, b - 0.006, -W * 0.5 + w * i + 0.006, -W * 0.5 + w * (i + 1) - 0.006, Color(0.80 + tone, 0.60 + tone, 0.40 + tone * 0.8))


static func _board(k: RefCounted, x0: float, x1: float, z0: float, z1: float, col: Color) -> void:   # its top and its eased edges; it lies too close for more to show
	k.next()
	const R := 0.016
	var at_ := func(x: float, z: float, up: bool, n: Vector3) -> Array:
		var p := Vector2(clampf(x, x0 + R, x1 - R), clampf(z, z0 + R, z1 - R)) if up else Vector2(x, z)
		return [Vector3(p.x, BOARD if up else BOARD - 0.024, p.y), n, Color(col, 1.0 if n == Vector3.UP else 0.25), Vector2(p.x, p.y)]
	var c := [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]
	var top := []
	for i in 4:
		top.append(at_.call(c[i].x, c[i].y, true, Vector3.UP))
	k.quad("beech", top[0], top[1], top[2], top[3])
	for i in 4:
		var d: Vector2 = (c[(i + 1) % 4] - c[i]).normalized()
		var n := Vector3(d.y, 1.0, -d.x).normalized()
		k.quad("beech", at_.call(c[i].x, c[i].y, false, n), at_.call(c[(i + 1) % 4].x, c[(i + 1) % 4].y, false, n), at_.call(c[(i + 1) % 4].x, c[(i + 1) % 4].y, true, n), at_.call(c[i].x, c[i].y, true, n))


static func _lid(k: RefCounted) -> void:
	var x := W * 0.5
	var q := []
	for p: Vector2 in [Vector2(-x, -x), Vector2(x, -x), Vector2(x, x), Vector2(-x, x)]:
		q.append([Vector3(p.x, 0.3, p.y), Vector3.DOWN, SKY.lightened(0.45), Vector2(p.x, 7.6 + p.y * 0.5 + p.y * 0.5)])
	k.quad("paper", q[0], q[1], q[2], q[3])
	flat(k, "gloss", Vector3(-x, LID, -x), Vector3(W, 0, 0), Vector3(0, 0, W), CREAM, Vector3.UP)
	for s: float in [-1.0, 1.0]:
		k.box("gloss", Vector3(s * (x - 0.2), 0.222, 0), Vector3(0.4, 0.444, W), 0.05, WHITE, Basis(), 1)      # (6 mm under the lid's top)
		k.box("gloss", Vector3(0, 0.225, s * (x - 0.2)), Vector3(W - 0.8, 0.44, 0.4), 0.05, WHITE, Basis(), 1)
	var c := (x - 0.4 + 0.2) * 0.5        # a coffer's middle; one beam each way between them
	k.box("gloss", Vector3(0, 0.235, 0), Vector3(0.4, 0.43, W - 0.8), 0.05, WHITE, Basis(), 1)
	for s: float in [-1.0, 1.0]:
		k.box("gloss", Vector3(s * c, 0.235, 0), Vector3(x - 0.6, 0.42, 0.4), 0.05, WHITE, Basis(), 1)
		for t: float in [-1.0, 1.0]:
			var h := (x - 0.6) * 0.5
			k.frame("gloss", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(s * c, 0.3, t * c)), Vector2(h + 0.07, h + 0.07), Vector2(h - 0.22, h - 0.22), 0.13, 0.05, CREAM)
	halo(k, "x_gilt", at(0, 0.02, 0), 0.34, 0.05, GOLD, 24)


static func _wall(k: RefCounted, look: int) -> void:
	if look == 6:
		_lid(k)
		return
	if look == 7:
		_floor(k)
		return
	var x := W * 0.5
	var win := look in [1, 5]
	var door := look == 2
	var dx := DOOR.x * 0.5 + 0.55 if door else 0.0
	# the paper, round whatever is cut in it
	if win:
		var x0 := WIN.position.x
		var x1 := WIN.end.x
		face(k, "paper", -x, x0, RAIL, 13.0, 0.0, LILAC)
		face(k, "paper", x1, x, RAIL, 13.0, 0.0, LILAC)
		face(k, "paper", x0, x1, RAIL, WIN.position.y, 0.0, LILAC)
		face(k, "paper", x0, x1, WIN.end.y, 13.0, 0.0, LILAC)
	elif door:
		face(k, "paper", -x, -dx + 0.1, RAIL, 13.0, 0.0, LILAC)
		face(k, "paper", dx - 0.1, x, RAIL, 13.0, 0.0, LILAC)
		face(k, "paper", -dx + 0.1, dx - 0.1, DOOR.y, 13.0, 0.0, LILAC)
	else:
		face(k, "paper", -x, x, RAIL, 13.0, 0.0, LILAC)
	# baseboard, wainscot, rail, crown
	var spans := [[-x, x]]
	if door:
		spans = [[-x, -dx], [dx, x]]
	for s: Array in spans:
		if look != 3:
			molding(k, "paint", BASE_PROF, s[0], s[1], WHITE)
		molding(k, "paint", RAIL_PROF, s[0], s[1], WHITE)
		var n := roundi((float(s[1]) - float(s[0])) / 1.1)
		var w := (float(s[1]) - float(s[0])) / n
		face(k, "paint", s[0], s[1], BASE - 0.02, 4.1, 0.0, CREAM.darkened(0.08))
		for i in n:
			k.box("paint", Vector3(float(s[0]) + w * (i + 0.5), (BASE + 4.04) * 0.5, 0.0), Vector3(w - 0.05, 4.04 - BASE + 0.1, 0.12), 0.035, CREAM, Basis(), 1, 0.05, 1)
	molding(k, "paint", CROWN_PROF, -x, x, WHITE)
	# its back, ends, top and foot, so that no light comes through
	shell(k, "paint", Vector3(-x, 0, -0.5), Vector3(x, H, 0), CREAM, ["+z"] if not win and look != 3 else ["+z", "-z"])
	match look:
		1: _window(k, false)
		5: _window(k, true)
		2: _door(k)
		3: _mouse_holes(k)
		4: _night_light(k)


static func _window(k: RefCounted, drawn: bool) -> void:
	var x := W * 0.5
	var r := WIN
	for q: Array in [[-x, r.position.x, 0.0, H], [r.end.x, x, 0.0, H], [r.position.x, r.end.x, 0.0, r.position.y], [r.position.x, r.end.x, r.end.y, H]]:
		face(k, "paint", q[0], q[1], q[2], q[3], -0.5, CREAM, Vector3.FORWARD)
	# the reveal
	var y0 := r.position.y
	var y1 := r.end.y
	var x1 := r.end.x
	flat(k, "paint", Vector3(-x1, y0, -0.5), Vector3(0, 0, 0.5), Vector3(0, y1 - y0, 0), WHITE, Vector3.RIGHT)
	flat(k, "paint", Vector3(x1, y0, -0.5), Vector3(0, 0, 0.5), Vector3(0, y1 - y0, 0), WHITE, Vector3.LEFT)
	flat(k, "paint", Vector3(-x1, y1, -0.5), Vector3(2 * x1, 0, 0), Vector3(0, 0, 0.5), WHITE, Vector3.DOWN)
	# casing, sill and apron
	for s: float in [-1.0, 1.0]:
		k.box("paint", Vector3(s * (x1 + 0.26), (y0 + y1) * 0.5 + 0.1, 0.08), Vector3(0.56, y1 - y0 + 0.2, 0.24), 0.05, WHITE)
		k.box("paint", Vector3(s * (x1 + 0.26), y1 + 0.42, 0.1), Vector3(0.66, 0.66, 0.3), 0.05, WHITE)
		halo(k, "x_gilt", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(s * (x1 + 0.26), y1 + 0.42, 0.26)), 0.17, 0.035, GOLD, 20)
	k.box("paint", Vector3(0, y1 + 0.42, 0.07), Vector3(2 * x1 - 0.1, 0.56, 0.2), 0.05, WHITE)
	k.box("paint", Vector3(0, y0 - 0.11, 0.39), Vector3(2 * x1 + 1.5, 0.22, 1.74), 0.07, WHITE)      # (its back a centimeter short of the wall's)
	k.box("paint", Vector3(0, y0 - 0.5, 0.05), Vector3(2 * x1 + 0.9, 0.52, 0.18), 0.05, WHITE)
	# the sashes: the lower one in front of the upper
	var mid := (y0 + y1) * 0.5
	for s: Array in [[y0 + 0.02, mid + 0.12, -0.24], [mid - 0.12, y1 - 0.02, -0.4]]:
		var lo: float = s[0]
		var hi: float = s[1]
		var z: float = s[2]
		for sx: float in [-1.0, 1.0]:
			k.box("paint", Vector3(sx * (x1 - 0.17), (lo + hi) * 0.5, z), Vector3(0.3, hi - lo, 0.14), 0.03, WHITE, Basis(), 1)
		for y: float in [lo + 0.15, hi - 0.13]:
			k.box("paint", Vector3(0, y, z), Vector3(2 * x1 - 0.62, 0.26, 0.135), 0.03, WHITE, Basis(), 1)
		k.box("paint", Vector3(0, (lo + hi) * 0.5, z), Vector3(0.15, hi - lo - 0.5, 0.11), 0.03, WHITE, Basis(), 1)
		face(k, "pane", -x1 + 0.3, x1 - 0.3, lo + 0.25, hi - 0.22, z + 0.006, Color.WHITE)
		face(k, "pane", -x1 + 0.3, x1 - 0.3, lo + 0.25, hi - 0.22, z - 0.006, Color.WHITE, Vector3.FORWARD)
	k.box("x_gilt", Vector3(0, y0 + 0.36, -0.1), Vector3(0.9, 0.12, 0.16), 0.05, GOLD, Basis(), 1)
	# the rod and its curtains
	var ry := 12.45
	k.rod("x_gilt", Vector3(-4.85, ry, 0.5), Vector3(4.85, ry, 0.5), 0.075, GOLD, 12)
	for s: float in [-1.0, 1.0]:
		halo(k, "x_gilt", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(s * 5.08, ry, 0.5)), 0.23, 0.05, GOLD, 24)
		k.rod("x_gilt", Vector3(s * 4.5, ry, 0.5), Vector3(s * 4.5, ry - 0.1, -0.02), 0.05, GOLD, 8)
	for s: float in [-1.0, 1.0]:
		var full := 4.55 if drawn else 2.35       # how far in from its end each curtain reaches at the top
		var low := 4.75
		var at_ := func(u: float, v: float) -> Vector3:
			var pull := 0.0 if drawn else exp(-pow((v - 0.72) / 0.2, 2.0))
			var w := lerpf(full, full * (1.0 if drawn else 0.78), v) * (1.0 - 0.56 * pull)
			var folds := 9.0 if drawn else 6.0
			var deep := (0.10 if drawn else 0.13) * (0.55 + 0.45 * v) * (1.0 - 0.35 * pull)
			var y := lerpf(ry - 0.02, low + 0.05 * sin(u * 11.0), v)
			return Vector3(s * (4.6 - w * u), y, 0.5 + deep * sin(u * TAU * folds + 0.7 * sin(v * 4.0)) + 0.04 * sin(u * 9.0 + v * 6.0))
		k.sheet("curtain", 14, 72 if drawn else 48, at_, WHITE if not drawn else Color(0.95, 0.86, 0.90), Vector2(full * 1.5, 7.7), s > 0.0)
		for i in 7:
			var u := (i + 0.5) / 7.0
			halo(k, "x_gilt", Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * (4.6 - full * u), ry - 0.03, 0.5)), 0.125, 0.018, GOLD, 14)
		if not drawn:
			var ty := lerpf(ry, low, 0.72)
			var loop := []
			for i in 13:
				var a := PI * i / 12.0
				loop.append(Vector3(s * (4.6 - 0.44 + 0.62 * cos(a)), ty + 0.1 * cos(a), 0.46 + 0.34 * sin(a)))
			k.tube("x_gilt", loop, 0.055, GOLD, 8)


static func _door(k: RefCounted) -> void:
	var w := DOOR.x
	var h := DOOR.y
	for s: float in [-1.0, 1.0]:
		k.box("paint", Vector3(s * (w * 0.5 + 0.28), h * 0.5, 0.1), Vector3(0.62, h, 0.34), 0.06, WHITE)
		k.box("paint", Vector3(s * (w * 0.5 + 0.28), 0.8, 0.13), Vector3(0.7, 1.6, 0.36), 0.05, WHITE)
	k.box("paint", Vector3(0, h + 0.32, 0.12), Vector3(w + 1.5, 0.66, 0.38), 0.07, WHITE)
	k.plate("paint", at(0, h + 0.62, 0.0), _crest(5.6, 0.95), 0.26, 0.06, WHITE)
	for s: float in [-1.0, 1.0]:
		wing(k, "paint", at(s * 0.36, h + 0.72, 0.2), 1.35, s, 0.07, SUN.lightened(0.25))
	halo(k, "x_gilt", Transform3D(Basis(Vector3.RIGHT, PI * 0.42), Vector3(0, h + 0.98, 0.3)), 0.34, 0.06, GOLD, 28)
	k.box("paint", Vector3(0, h * 0.5 + 0.04, -0.12), Vector3(w - 0.04, h - 0.1, 0.24), 0.04, MINT.lightened(0.18), Basis(), 2, 0.1, 1)
	for y: Array in [[0.55, 3.55], [4.15, 6.6], [7.2, 9.85]]:
		for s: float in [-1.0, 1.0]:
			var c := Vector2(s * 1.12, (y[0] + y[1]) * 0.5)
			var hs := Vector2(0.93, (y[1] - y[0]) * 0.5)
			k.frame("paint", at(c.x, c.y, -0.002), hs, hs - Vector2(0.16, 0.16), 0.07, 0.03, MINT.lightened(0.26))
			k.box("paint", Vector3(c.x, c.y, -0.01), Vector3(hs.x * 2 - 0.62, hs.y * 2 - 0.62, 0.1), 0.045, MINT.lightened(0.24), Basis(), 2, 0.1, 1)
	k.turn("x_gilt", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-w * 0.5 + 0.42, 5.3, 0.0)), [[0.34, 0.0], [0.34, 0.05], [0.27, 0.1], [0.12, 0.13], [0.11, 0.32], [0.24, 0.4], [0.33, 0.52], [0.34, 0.62], [0.27, 0.74], [0.0, 0.8]], 24, GOLD)
	k.box("beech", Vector3(0, 0.03, 0.1), Vector3(w, 0.1, 0.5), 0.03, BEECH.darkened(0.2), Basis(), 1)


static func _crest(w: float, h: float) -> PackedVector2Array:   # a cloud-edged board
	var o := PackedVector2Array([Vector2(w * 0.5, 0.0)])
	for c: Array in [[0.38, 0.35, 0.14], [0.21, 0.5, 0.15], [0.0, 0.62, 0.19], [-0.21, 0.5, 0.15], [-0.38, 0.35, 0.14]]:
		for i in 9:
			var a := lerpf(0.12, 0.88, i / 8.0) * PI
			o.append(Vector2(float(c[0]) * w + cos(a) * float(c[2]) * w, (float(c[1]) - 0.32) * h + sin(a) * h * 0.62))
	o.append(Vector2(-w * 0.5, 0.0))
	return o


static func _mouse_holes(k: RefCounted) -> void:
	var x := W * 0.5
	var r := HOLE.x * 0.5
	var spring := HOLE.y - r
	var cuts := [-x]
	for hx: float in HOLES:
		cuts.append_array([hx - 0.8, hx + 0.8])
		var o := PackedVector2Array([Vector2(hx - 0.8, 0.0), Vector2(hx - 0.8, BASE), Vector2(hx + 0.8, BASE), Vector2(hx + 0.8, 0.0), Vector2(hx + r, 0.0)])
		for i in 13:
			var a := PI * i / 12.0
			o.append(Vector2(hx + cos(a) * r * (1.0 + 0.03 * sin(i * 2.7)), spring + sin(a) * r * (1.0 + 0.03 * sin(i * 1.9))))
		o.append(Vector2(hx - r, 0.0))
		k.plate("paint", at(0, 0, -0.1), o, 0.3, 0.02, WHITE, true)
		flat(k, "beech", Vector3(hx - r * 1.05, 0.012, -0.1), Vector3(r * 2.1, 0, 0), Vector3(0, 0, 0.34), BEECH.darkened(0.12), Vector3.UP)   # the threshold
		# a doormat, a lintel of cut wood and a lucky star over it
		k.box("quilt", Vector3(hx, 0.02, 0.62), Vector3(0.9, 0.05, 0.6), 0.02, Color(ROSE, 0.0), Basis(), 1)
		k.plate("x_gilt", at(hx, BASE - 0.02 + 0.2, 0.06), star(0.16), 0.05, 0.015, GOLD)
	cuts.append(x)
	for i in range(0, cuts.size(), 2):
		molding(k, "paint", BASE_PROF, cuts[i], cuts[i + 1], WHITE)
	# the room behind: bare boards, papered with a page out of a book
	var dw := DEN.x * 0.5
	var dh := DEN.y
	var z0 := -0.1 - DEN.z
	flat(k, "beech", Vector3(-dw, 0.012, z0), Vector3(2 * dw, 0, 0), Vector3(0, 0, DEN.z), BEECH.darkened(0.12), Vector3.UP)
	flat(k, "pages", Vector3(-dw, 0, z0), Vector3(2 * dw, 0, 0), Vector3(0, dh, 0), Color(0.85, 0.78, 0.88), Vector3.BACK)
	flat(k, "pages", Vector3(-dw, 0, z0), Vector3(0, 0, DEN.z), Vector3(0, dh, 0), Color(0.85, 0.78, 0.88), Vector3.RIGHT)
	flat(k, "pages", Vector3(dw, 0, z0), Vector3(0, 0, DEN.z), Vector3(0, dh, 0), Color(0.85, 0.78, 0.88), Vector3.LEFT)
	flat(k, "beech", Vector3(-dw, dh, z0), Vector3(2 * dw, 0, 0), Vector3(0, 0, DEN.z), BEECH.darkened(0.25), Vector3.DOWN)
	flat(k, "beech", Vector3(-dw, BASE - 0.08, -0.112), Vector3(2 * dw, 0, 0), Vector3(0, dh - BASE + 0.08, 0), BEECH.darkened(0.2), Vector3.FORWARD)
	face(k, "beech", -dw, HOLES[0] - 0.8, 0.0, BASE, -0.1, BEECH.darkened(0.2), Vector3.FORWARD)
	face(k, "beech", HOLES[0] + 0.8, HOLES[1] - 0.8, 0.0, BASE, -0.1, BEECH.darkened(0.2), Vector3.FORWARD)
	face(k, "beech", HOLES[1] + 0.8, dw, 0.0, BASE, -0.1, BEECH.darkened(0.2), Vector3.FORWARD)
	shell(k, "beech", Vector3(-dw - 0.04, 0.0, z0 - 0.04), Vector3(dw + 0.04, dh + 0.04, -0.44), BEECH.darkened(0.2), ["+z"])
	for q: Array in [[-W * 0.5, -dw, 0.0, H], [dw, W * 0.5, 0.0, H], [-dw, dw, dh, H]]:   # (the wall's back, round it)
		face(k, "paint", q[0], q[1], q[2], q[3], -0.5, CREAM, Vector3.FORWARD)
	# matchbox bed, postage stamp picture, a thimble
	k.box("linen", Vector3(0, 0.16, z0 + 0.42), Vector3(1.3, 0.3, 0.7), 0.03, SKY, Basis(), 1)
	k.box("quilt", Vector3(0.1, 0.35, z0 + 0.42), Vector3(1.0, 0.12, 0.62), 0.05, Color(SUN, 1.0), Basis(), 1)
	k.puff("quilt", at(-0.45, 0.4, z0 + 0.42), Vector3(0.2, 0.08, 0.25), Color(WHITE, 0.0), 6, 10, 0.7)
	k.frame("pages", at(0.95, 1.05, z0 + 0.01), Vector2(0.24, 0.3), Vector2(0.18, 0.24), 0.02, 0.006, WHITE)
	k.plate("paint", at(0.95, 1.05, z0 + 0.005), heart(0.15), 0.02, 0.005, CORAL)


static func _night_light(k: RefCounted) -> void:   # it is plugged into the wall over the baseboard, asleep like everyone else
	k.box("paint", Vector3(0, 2.55, 0.1), Vector3(1.5, 2.3, 0.16), 0.07, WHITE)
	k.box("paint", Vector3(0.05, 2.95, 0.3), Vector3(0.75, 0.75, 0.4), 0.1, WHITE)
	var xf := Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0.1, 3.1, 0.42))
	k.plate("glow", xf, _scaled(moon(1.0), 1.55), 0.46, 0.16, Color(1.0, 0.86, 0.58, 0.95), true)
	# a shut eye with three lashes, half a smile, a rosy cheek
	var eye := []
	for i in 9:
		var a := lerpf(PI * 1.12, PI * 1.88, i / 8.0)
		eye.append(xf * Vector3(-0.72 + cos(a) * 0.22, 0.42 + sin(a) * 0.17, 0.47))
	k.tube("paint", eye, 0.03, INK, 6)
	for i in 3:
		var a := lerpf(PI * 1.25, PI * 1.75, i / 2.0)
		var p := Vector3(-0.72 + cos(a) * 0.22, 0.42 + sin(a) * 0.17, 0.47)
		k.tube("paint", [xf * p, xf * (p + Vector3(cos(a) * 0.12, sin(a) * 0.12, 0.01))], 0.02, INK, 5)
	var smile := []
	for i in 7:
		var a := lerpf(PI * 1.15, PI * 1.7, i / 6.0)
		smile.append(xf * Vector3(-0.5 + cos(a) * 0.26, -0.42 + sin(a) * 0.2, 0.47))
	k.tube("paint", smile, 0.03, INK, 6)
	k.turn("glow", xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.98, -0.12, 0.455)), [[0.17, 0.0], [0.15, 0.02], [0.0, 0.03]], 16, Color(1.0, 0.62, 0.52, 0.9))
	halo(k, "x_gilt", Transform3D(Basis(Vector3.BACK, 0.42) * Basis(Vector3.RIGHT, 0.3), Vector3(-0.35, 4.95, 0.65)), 0.62, 0.07, GOLD, 36)


static func _scaled(o: PackedVector2Array, s: float) -> PackedVector2Array:
	var q := PackedVector2Array()
	for p in o:
		q.append(p * s)
	return q


# ---------------------------------------------------------------- building blocks

const CUBES := [["halo", CORAL], ["star", SUN], ["moon", SKY], ["cloud", MINT]]


static func _picture(k: RefCounted, what: String, xf: Transform3D, s: float, col: Color) -> void:
	match what:
		"halo":
			var pts := []
			for i in 28:
				var a := TAU * i / 28.0
				pts.append(xf * Vector3(cos(a) * s * 0.42, sin(a) * s * 0.2 + s * 0.22, 0.012))
			k.tube("x_gilt", pts, s * 0.055, GOLD, 8, true)
			for sd: float in [-1.0, 1.0]:
				wing(k, "paint", xf * Transform3D(Basis(), Vector3(sd * s * 0.06, -s * 0.32, 0)), s * 0.52, sd, 0.02, col)
		"star": k.plate("paint", xf, star(s * 0.52), 0.045, 0.015, col)
		"moon":
			k.plate("paint", xf * Transform3D(Basis(), Vector3(-s * 0.05, 0, 0)), moon(s * 0.46), 0.045, 0.015, col)
			k.plate("paint", xf * Transform3D(Basis(), Vector3(s * 0.2, s * 0.14, 0)), star(s * 0.16), 0.04, 0.012, col)
		"cloud": k.plate("paint", xf, cloud(s * 1.02), 0.045, 0.015, col)
		"heart": k.plate("paint", xf, heart(s * 0.42), 0.045, 0.015, col)
		"feather": feather(k, "paint", xf * Transform3D(Basis(Vector3.BACK, -0.6), Vector3(-s * 0.26, -s * 0.4, 0)), s * 0.98, 0.045, col)


static func _block(k: RefCounted, look: int) -> void:
	match look:
		0, 1, 2, 3:
			var col: Color = CUBES[look][1]
			k.box("beech", Vector3(0, 1.0, 0), Vector3(1.93, 1.93, 1.93), 0.05, BEECH, Basis(), 2)
			var others := ["heart", "feather", "cloud", "star", "moon", "halo"]
			for i in 6:
				var bas: Basis = [Basis(), Basis(Vector3.UP, PI), Basis(Vector3.UP, PI * 0.5), Basis(Vector3.UP, -PI * 0.5), Basis(Vector3.RIGHT, -PI * 0.5), Basis(Vector3.RIGHT, PI * 0.5)][i]
				var xf := Transform3D(bas, Vector3(0, 1.0, 0) + bas.z * 0.955)
				k.frame("paint", xf, Vector2(0.94, 0.94), Vector2(0.7, 0.7), 0.045, 0.018, col)
				_picture(k, CUBES[look][0] if i < 2 else others[(look * 2 + i / 2) % 6], xf, 1.12, col if CUBES[look][0] != "halo" or i >= 2 else WHITE)
		4:
			k.turn("paint", Transform3D(), [[0.0, 0.0], [0.86, 0.0], [0.93, 0.07], [0.93, 0.3], [0.86, 0.37], [0.78, 0.42], [0.76, 1.0], [0.78, 1.58], [0.86, 1.63], [0.93, 1.7], [0.93, 1.93], [0.86, 2.0], [0.0, 2.0]], 36, LILAC)
			for y: float in [0.5, 1.5]:
				halo(k, "x_gilt", at(0, y, 0), 0.775, 0.028, GOLD, 32)
		5:
			var o := PackedVector2Array([Vector2(-2.0, 0.0), Vector2(-2.0, 2.0), Vector2(2.0, 2.0), Vector2(2.0, 0.0), Vector2(1.25, 0.0)])
			for i in range(1, 24):
				o.append(Vector2(cos(PI * i / 24.0), sin(PI * i / 24.0)) * 1.25)
			o.append(Vector2(-1.25, 0.0))
			k.plate("paint", at(0, 0, -1.0), o, 2.0, 0.06, CORAL.lerp(SUN, 0.45), true)
			for z: float in [-1.0, 1.0]:
				k.plate("paint", at(0, 1.62, z * 0.985, 0.0 if z > 0 else 180.0), star(0.24), 0.04, 0.012, CREAM)
		6:
			k.box("paint", Vector3(0, 0.25, 0), Vector3(6.0, 0.5, 2.0), 0.07, MINT.darkened(0.06), Basis(), 2, 0.1)
		7:
			k.plate("paint", at(0, 0, -1.0), PackedVector2Array([Vector2(-2, 0), Vector2(-2, 0.12), Vector2(1.86, 2.0), Vector2(2, 2.0), Vector2(2, 0)]), 2.0, 0.06, ROSE, true)


# ---------------------------------------------------------------- the crib

static func _crib(k: RefCounted, look: int) -> void:
	var col := WHITE if look == 0 else MINT.lightened(0.35)
	var hx := CRIB.x * 0.5 - 0.27
	var hz := CRIB.z * 0.5 - 0.27
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(sx * hx, 0, sz * hz)
			k.box("paint", p + Vector3(0, 3.95, 0), Vector3(0.52, 7.3, 0.52), 0.07, col)
			k.turn("paint", Transform3D(Basis(), p), [[0.2, 0.0], [0.27, 0.06], [0.3, 0.2], [0.27, 0.32], [0.2, 0.38]], 20, col)
			k.turn("paint", Transform3D(Basis(), p), [[0.0, 7.55], [0.3, 7.55], [0.33, 7.62], [0.3, 7.7], [0.15, 7.76], [0.14, 7.84], [0.26, 7.92], [0.335, 8.08], [0.345, 8.22], [0.28, 8.4], [0.12, 8.52], [0.0, 8.54]], 22, col)
			halo(k, "x_gilt", at(p.x, 8.72, p.z), 0.27, 0.045, GOLD, 24)
	# the long sides
	for sz: int in [1, -1]:
		var z := sz * hz
		k.box("paint", Vector3(0, 2.6, z), Vector3(hx * 2 - 0.4, 0.46, 0.34), 0.06, col)
		k.box("paint", Vector3(0, 7.3, z), Vector3(hx * 2 - 0.4, 0.34, 0.44), 0.09, col)
		for i in BARS:
			if i in GONE[sz]:
				for y: float in [2.83, 7.13]:     # (the empty holes it stood in)
					k.turn("beech", at((i - (BARS - 1) * 0.5) * BAR_STEP, y, z), [[0.0, -0.004], [0.13, -0.004]] if y > 5 else [[0.13, 0.004], [0.0, 0.004]], 14, BEECH.darkened(0.45))
				continue
			var x := (i - (BARS - 1) * 0.5) * BAR_STEP
			k.turn("paint", at(x, 0, z), [[0.1, 2.8], [0.11, 3.1], [0.135, 3.3], [0.135, 3.42], [0.115, 3.5], [0.13, 5.0], [0.115, 6.5], [0.135, 6.58], [0.135, 6.7], [0.11, 6.85], [0.1, 7.16]], 12, col)
	# head and foot: boards with a cloud for an edge
	for sx: float in [-1.0, 1.0]:
		var head := sx < 0
		var bas := Basis(Vector3.UP, PI * 0.5)
		var w := hz * 2 - 0.4
		var y0 := 2.38
		var up := 6.6 if head else 5.4
		var o := PackedVector2Array([Vector2(w * 0.5, 0.0), Vector2(w * 0.5, up - 1.5 - y0)])
		var top := _crest(w, 2.1)
		for p in top.slice(1, top.size() - 1):
			o.append(p + Vector2(0, up - 1.5 - y0 + 0.1))
		o.append_array([Vector2(-w * 0.5, up - 1.5 - y0), Vector2(-w * 0.5, 0.0)])
		k.plate("paint", Transform3D(bas, Vector3(sx * hx - 0.14, y0, 0)), o, 0.28, 0.06, col, true)
		for face_: float in [-1.0, 1.0]:
			var xf := Transform3D(Basis(Vector3.UP, PI * 0.5 * face_), Vector3(sx * hx + face_ * 0.135, up - 0.95 - (0.0 if head else 0.1), 0))
			for sd: float in [-1.0, 1.0]:
				wing(k, "paint", xf * Transform3D(Basis(), Vector3(sd * 0.42, -0.25, 0)), 1.7 if head else 1.3, sd, 0.06, SUN.lightened(0.25))
			halo(k, "x_gilt", xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.15, 0.04)), 0.38, 0.055, GOLD, 28)
			k.frame("paint", xf * Transform3D(Basis(), Vector3(0, (y0 + BED) * 0.5 + 0.55 - up + 0.95, 0)), Vector2(w * 0.5 - 0.3, 0.42), Vector2(w * 0.5 - 0.44, 0.28), 0.05, 0.02, col)
	# slats and the mattress on them
	for i in 9:
		k.box("beech", Vector3((i - 4) * 1.12, 2.62, 0), Vector3(0.62, 0.16, hz * 2 - 0.36), 0.03, BEECH, Basis(), 1)
	for z: float in [-1.6, 1.6]:
		k.box("beech", Vector3(0, 2.46, z), Vector3(hx * 2 - 0.3, 0.17, 0.34), 0.03, BEECH.darkened(0.1), Basis(), 1)
	var mx := hx - 0.32
	var mz := hz - 0.24
	k.box("quilt", Vector3(0, (2.71 + BED) * 0.5, 0), Vector3(mx * 2, BED - 2.71, mz * 2), 0.2, Color(LILAC if look == 0 else SUN, 0.5), Basis(), 3, 0.0)
	for y: float in [2.85, BED - 0.12]:   # (piping)
		var loop := []
		for i in 40:
			var a := TAU * i / 40.0
			var c := Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.12) * (mx - 0.02), y, signf(sin(a)) * pow(absf(sin(a)), 0.12) * (mz - 0.02))
			loop.append(c)
		k.tube("quilt", loop, 0.045, Color(ROSE, 0.0), 6, true)
	# a pillow, and the quilt pushed down to the foot, one end over the rail
	k.puff("quilt", Transform3D(Basis(Vector3.UP, 0.12), Vector3(-mx + 1.35, BED + 0.34, 0.1)), Vector3(1.05, 0.42, 1.75), Color(WHITE, 0.0), 12, 24, 0.62)
	k.sheet("quilt", 16, 26, _quilt.bind(mx, mz), Color(LILAC if look == 0 else SKY, 1.0), Vector2(5.2, 4.2), true)
	k.sheet("quilt", 20, 10, _throw.bind(hz), Color(ROSE if look == 0 else LILAC, 1.0), Vector2(1.55, 6.4), false, true)


# The quilt on the mattress: rumpled, thrown back toward the foot.
static func _quilt(u: float, v: float, mx: float, mz: float) -> Vector3:
	var x := lerpf(0.1, mx - 0.1, u)
	var z := lerpf(-mz + 0.12, mz - 0.12, v)
	var ends := minf(minf(u, 1.0 - u) * 9.0, minf(v, 1.0 - v) * 12.0)
	var fold := 0.17 * exp(-pow((u - 0.07) / 0.06, 2.0))
	var y := BED + 0.004 + (0.13 + fold + 0.05 * sin(u * 13.0 + v * 4.0) * sin(v * 9.0 + 1.0) + 0.035 * sin(v * 17.0 + u * 7.0)) * smoothstep(0.0, 1.0, ends)
	return Vector3(x + 0.12 * sin(v * 7.0) * (1.0 - u), y, z)


# A small quilt over the front rail: up from the mattress, over, and down outside.
static func _throw(u: float, v: float, hz: float) -> Vector3:
	var x := lerpf(3.3, 4.75, u) + 0.05 * sin(v * 9.0)
	var over := 7.3
	var r := 0.27
	var in_ := 2.3
	var out_ := 3.6 + 0.1 * sin(u * 5.0)
	var l := in_ + PI * r + out_
	var s := v * l
	var w := 0.035 * sin(u * 15.0 + 0.6 * sin(v * 6.0))
	if s < in_:
		return Vector3(x, over - in_ + s, hz - r + w * (1.0 - s / in_))
	if s < in_ + PI * r:
		var a := (s - in_) / r
		return Vector3(x, over + sin(a) * r, hz - cos(a) * r)
	var d := (s - in_ - PI * r) / out_
	return Vector3(x, over - (s - in_ - PI * r), hz + r + (w * 1.6 + 0.07) * d)


# ---------------------------------------------------------------- the toy chest

# apart: {part: a bag of its own} for what moves on the small one you can be (toy_props.gd); the giant has none.
static func _chest(k: RefCounted, look: int, apart := {}) -> void:
	var col := SKY if look == 0 else ROSE
	var hx := CHEST.x * 0.5
	var hz := CHEST.z * 0.5
	var h := CHEST.y
	const T := 0.34
	var f := CHEST_FLOOR
	# front: a board with two archways cut in it
	var o := PackedVector2Array([Vector2(-hx + 0.2, f - 0.15), Vector2(-hx + 0.2, h - 0.1), Vector2(hx - 0.2, h - 0.1), Vector2(hx - 0.2, f - 0.15)])
	var r := ARCH.x * 0.5
	for s: float in [1.0, -1.0]:
		o.append(Vector2(s * ARCH.z + r, f - 0.15))
		for i in 17:
			var a := PI * i / 16.0
			o.append(Vector2(s * ARCH.z + cos(a) * r, f + ARCH.y - r + sin(a) * r))
		o.append(Vector2(s * ARCH.z - r, f - 0.15))
	k.plate("paint", at(0, 0, hz - T), o, T - 0.04, 0.05, col, true)
	k.box("paint", Vector3(0, (f + h) * 0.5 - 0.12, -hz + T * 0.5), Vector3(CHEST.x - 0.4, h - f + 0.1, T - 0.04), 0.05, col)
	for s: float in [-1.0, 1.0]:
		k.box("paint", Vector3(s * (hx - T * 0.5), (f + h) * 0.5 - 0.12, 0), Vector3(T - 0.04, h - f + 0.1, CHEST.z - 0.4), 0.05, col)
		for sz: float in [-1.0, 1.0]:
			k.box("paint", Vector3(s * (hx - 0.24), h * 0.5, sz * (hz - 0.24)), Vector3(0.56, h, 0.56), 0.08, WHITE)
		# a hand hold at each end, and a cloud under it
		k.plate("paint", at(s * (hx - 0.03), 2.15, 0, 90.0 * s), cloud(2.6), 0.07, 0.025, WHITE)
	# the rim, the floor, the apron with its cut-out feet
	for sz: float in [-1.0, 1.0]:
		k.box("paint", Vector3(0, h - 0.02, sz * (hz - 0.2)), Vector3(CHEST.x + 0.16, 0.24, 0.56), 0.08, WHITE)
	for s: float in [-1.0, 1.0]:
		k.box("paint", Vector3(s * (hx - 0.2), h - 0.021, 0), Vector3(0.56, 0.236, CHEST.z - 0.7), 0.08, WHITE)
	k.box("beech", Vector3(0, f - 0.1, 0), Vector3(CHEST.x - 0.5, 0.2, CHEST.z - 0.5), 0.02, BEECH, Basis(), 1)
	for i in 7:
		k.box("beech", Vector3(0, f + 0.01, (i - 3) * 0.7), Vector3(CHEST.x - 0.7, 0.05, 0.67), 0.015, BEECH.lightened(0.05), Basis(), 1)
	for sz: float in [-1.0, 1.0]:
		k.plate("paint", at(0, 0, sz * (hz - 0.13) - 0.13), _apron(CHEST.x - 0.95, f - 0.12), 0.26, 0.03, WHITE, true)
	for s: float in [-1.0, 1.0]:
		k.plate("paint", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s * (hx - 0.13) - 0.13, 0, 0)), _apron(CHEST.z - 0.95, f - 0.12), 0.26, 0.03, WHITE, true)
	# trims round the archways, the halo between them
	for s: float in [-1.0, 1.0]:
		var pts := [Vector3(s * ARCH.z + r + 0.06, f + 0.02, hz - 0.03)]
		for i in 15:
			var a := PI * i / 14.0
			pts.append(Vector3(s * ARCH.z + cos(a) * (r + 0.06), f + ARCH.y - r + sin(a) * (r + 0.06), hz - 0.03))
		pts.append(Vector3(s * ARCH.z - r - 0.06, f + 0.02, hz - 0.03))
		k.tube("paint", pts, 0.085, WHITE, 8)
	var e := at(0, 2.0, hz - 0.04)
	for s: float in [-1.0, 1.0]:
		wing(k, "paint", e * at(s * 0.2, -0.35, 0), 1.05, s, 0.06, WHITE)
	halo(k, "x_gilt", e * Transform3D(Basis(Vector3.RIGHT, PI * 0.45), Vector3(0, 0.55, 0.05)), 0.4, 0.055, GOLD, 28)
	# the lid, thrown open: it leans on two gold stays
	var lid := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-9.0)), Vector3(0, h + 0.12, -hz + 0.12))
	var l: RefCounted = apart.get("Lid", k)
	l.box("paint", lid * Vector3(0, 2.7, -0.16), Vector3(CHEST.x + 0.1, 5.4, 0.3), 0.1, col, lid.basis)
	l.frame("paint", lid * at(0, 2.7, -0.012), Vector2(hx - 0.1, 2.55), Vector2(hx - 0.55, 2.1), 0.09, 0.035, WHITE)
	l.plate("paint", lid * at(0.1, 2.75, -0.012), cloud(4.4), 0.07, 0.025, WHITE)
	for q: Array in [[-3.0, 3.7, 0.42], [-2.35, 1.55, 0.3], [2.7, 3.9, 0.34], [3.1, 1.75, 0.45], [2.0, 1.1, 0.22]]:
		l.plate("paint", lid * Transform3D(Basis(Vector3.BACK, float(q[0])), Vector3(q[0], q[1], -0.012)), star(q[2]), 0.05, 0.018, SUN)
	for s: float in [-1.0, 1.0]:
		(apart.get("StayL" if s < 0 else "StayR", k) as RefCounted).rod("x_gilt", Vector3(s * (hx - 0.16), h + 0.1, 0.4), lid * Vector3(s * (hx - 0.16), 2.5, 0.02), 0.055, GOLD, 8)
		k.turn("x_gilt", Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * 2.8 + 0.6, h + 0.12, -hz + 0.02)), [[0.0, 0.0], [0.13, 0.0], [0.13, 1.2], [0.0, 1.2]], 14, GOLD)


static func _apron(w: float, h: float) -> PackedVector2Array:   # feet at both ends, a long low arch between them
	var o := PackedVector2Array([Vector2(-w * 0.5, 0.0), Vector2(-w * 0.5, h), Vector2(w * 0.5, h), Vector2(w * 0.5, 0.0)])
	var x := w * 0.5 - 0.5
	for sd: float in [1.0, -1.0]:
		for i in 6:
			var a := PI * 0.5 * (i if sd > 0 else 5 - i) / 5.0
			o.append(Vector2(sd * (x - 0.5 * (1.0 - cos(a))), (h - 0.13) * sin(a)))
	return o


# ---------------------------------------------------------------- the bookcase, and the books that are its stairs

# What lies and stands in it. Lying: [bay, on which height, left edge, wide, how many, color]; standing: [bay, height, left edge, thick, tall, lean, color].
const PILES := [[0, 0.3, 0.14, 1.25, 2, 3], [0, 0.3, 1.45, 1.35, 4, 0], [2, 3.39, 1.45, 1.35, 2, 4], [2, 3.39, 0.06, 1.35, 4, 1], [1, 0.3, 0.3, 1.5, 1, 5]]
const ROWS := [
	[1, 0.3, 2.18, 0.34, 2.35, 0.0, 2], [1, 0.3, 2.52, 0.3, 2.1, 0.0, 5],
	[2, 0.3, 0.06, 0.5, 2.4, 0.0, 4], [2, 0.3, 0.56, 0.36, 2.15, 0.0, 1], [2, 0.3, 0.92, 0.44, 2.5, 0.0, 0], [2, 0.3, 2.42, 0.42, 2.3, 0.0, 3],
	[0, 6.24, 0.04, 0.4, 2.3, 0.0, 1], [0, 6.24, 0.44, 0.34, 2.05, 0.0, 3], [0, 6.24, 0.9, 0.36, 2.2, 0.16, 5],
	[1, 3.39, 1.05, 0.34, 1.0, 0.0, 0], [1, 3.39, 1.39, 0.42, 1.1, 0.0, 3],
]
const COVERS := [CORAL, SKY, MINT, SUN, PLUM, ROSE]
const PILE_T := 0.5          # a lying book's thickness
const PILE_D := 1.9
const PILE_Z := 0.32          # pushed to the front, as books stand


static func bay_x(i: int) -> float:       # a bay's left edge
	return -CASE.x * 0.5 + B + i * (BAY + B)


static func _bookcase(k: RefCounted, look: int) -> void:
	var hx := CASE.x * 0.5
	var hz := CASE.z * 0.5
	var trim := WHITE if look == 0 else LILAC.lightened(0.25)
	for s: Array in solid_boards():
		var c: Vector3 = s[0]
		var z: Vector3 = s[1]
		var up := z.y > z.x
		k.box("beech", c, z, 0.035, BEECH.lightened(0.1), Basis(), 1, 0.08, 1 if up else 0)
	# painted lipping on the front and back edges
	for sz: float in [-1.0, 1.0]:
		for i in 4:
			var x := -hx + B * 0.5 + i * (BAY + B)
			k.box("paint", Vector3(x, CASE.y * 0.5 - 0.06, sz * (hz + 0.02)), Vector3(B + 0.1, CASE.y - 0.16, 0.1), 0.03, trim, Basis(), 1)
		k.box("paint", Vector3(0, 0.12, sz * (hz - 0.1)), Vector3(CASE.x - 0.1, 0.24, 0.2), 0.03, trim, Basis(), 1)
		k.plate("paint", at(0, CASE.y - 0.44, sz * (hz + 0.03) - 0.05), _scallop(CASE.x - 0.02), 0.1, 0.03, trim, true)
	for q: Array in PILES:
		var x: float = bay_x(q[0]) + float(q[2])
		for i in int(q[4]):
			var turned := [0.03, -0.045, 0.02, -0.03][i % 4] as float
			_book(k, Transform3D(Basis(Vector3.UP, turned) * Basis(Vector3.BACK, PI * 0.5), Vector3(x + float(q[3]), float(q[1]) + PILE_T * i, PILE_Z)), PILE_T - 0.004, float(q[3]) - 0.03, PILE_D, COVERS[(int(q[5]) + i * 2) % 6], i)
	for q: Array in ROWS:
		_book(k, Transform3D(Basis(Vector3.BACK, -float(q[5])), Vector3(bay_x(q[0]) + float(q[2]), q[1], PILE_Z)), float(q[3]) - 0.012, q[4], 1.75, COVERS[q[6]], int(q[6]))


# A book standing with its spine to +z: from x 0 to `t`, y 0 to `h`, `d` deep.
static func _book(k: RefCounted, xf: Transform3D, t: float, h: float, d: float, col: Color, n: int) -> void:
	var bs := xf.basis
	const C := 0.05
	k.box("pages", xf * Vector3(t * 0.5, h * 0.5, -0.02), Vector3(t - C * 1.6, h - 0.12, d - 0.14), 0.01, PAGE, bs, 1, 0.0, 1)
	for s: float in [0.0, 1.0]:
		k.box("linen", xf * Vector3(lerpf(C * 0.5, t - C * 0.5, s), h * 0.5, 0.0), Vector3(C, h, d), 0.018, col, bs, 1, 0.12, 1)
	# the spine, a little round
	k.next()
	var hd := d * 0.5
	for i in 6:
		var q := []
		for e: Array in [[i, 0.0], [i + 1, 0.0], [i + 1, h], [i, h]]:
			var a := PI * (float(e[0]) / 6.0)
			q.append([xf * Vector3(t * 0.5 - cos(a) * t * 0.5, e[1], hd - 0.01 + sin(a) * t * 0.13), bs * Vector3(-cos(a) * 0.35, 0, 1).normalized(), Color(col, 0.6 if e[0] in [0, 6] else 1.0), Vector2(float(e[1]), t * float(e[0]) / 6.0)])
		k.quad("linen", q[0], q[1], q[2], q[3])
	for y: float in [0.0, h]:   # (the spine's two ends)
		for i in 6:
			var tri := [[xf * Vector3(t * 0.5, y, hd - 0.03), bs * Vector3(0, signf(y - 0.1), 0), Color(col, 0.6), Vector2.ZERO]]
			for e in [i, i + 1]:
				var a: float = PI * e / 6.0
				tri.append([xf * Vector3(t * 0.5 - cos(a) * t * 0.5, y, hd - 0.01 + sin(a) * t * 0.13), bs * Vector3(0, signf(y - 0.1), 0), Color(col, 0.6), Vector2.ZERO])
			if y > 0.1:
				k.tri("linen", tri[0], tri[1], tri[2])
			else:
				k.tri("linen", tri[0], tri[2], tri[1])
	var ins := []   # (its inside, seen past the pages' ends)
	for e: Array in [[t - C * 0.5, 0.0], [C * 0.5, 0.0], [C * 0.5, h], [t - C * 0.5, h]]:
		ins.append([xf * Vector3(e[0], e[1], hd - 0.032), bs * Vector3.FORWARD, Color(col.darkened(0.25), 1.0), Vector2(e[1], e[0])])
	k.quad("linen", ins[0], ins[1], ins[2], ins[3])
	for y: float in [0.13, 0.2, 0.8, 0.87]:   # gilt bands, and a picture between them
		var pts := []
		for i in 5:
			var a := PI * (0.08 + 0.84 * i / 4.0)
			pts.append(xf * Vector3(t * 0.5 - cos(a) * t * 0.5, h * y, hd - 0.008 + sin(a) * t * 0.13))
		k.tube("x_gilt", pts, 0.014, GOLD, 4)
	var p := xf * Transform3D(Basis(), Vector3(t * 0.5, h * 0.52, hd - 0.02 + t * 0.12))
	var s2 := minf(t * 0.36, 0.17)
	match n % 4:
		0: k.plate("x_gilt", p, star(s2), 0.024, 0.008, GOLD)
		1: k.plate("x_gilt", p, moon(s2), 0.024, 0.008, GOLD)
		2: k.plate("x_gilt", p, heart(s2), 0.024, 0.008, GOLD)
		3: k.plate("x_gilt", p, cloud(s2 * 2.1), 0.024, 0.008, GOLD)


static func _scallop(w: float) -> PackedVector2Array:   # a valance: straight above, clouds below
	var o := PackedVector2Array([Vector2(w * 0.5, 0.42), Vector2(-w * 0.5, 0.42)])
	var n := 9
	for i in n:
		for j in 7:
			var a := PI + PI * (j + 0.5) / 7.0
			o.append(Vector2(-w * 0.5 + w * (i + 0.5) / n + cos(a) * w * 0.5 / n * 1.0, 0.2 + sin(a) * (0.2 if i % 2 == 0 else 0.13)))
	return o


# Its boards: [middle, size]. Drawn and solid alike.
static func solid_boards() -> Array:
	var hx := CASE.x * 0.5
	var hz := CASE.z * 0.5
	var d := CASE.z - 0.02
	var out := []
	for x: float in [-hx + B * 0.5, hx - B * 0.5]:
		out.append([Vector3(x, CASE.y * 0.5 - 0.08, 0), Vector3(B, CASE.y - 0.16, d)])
	for i in 2:                                                # the two uprights between the bays: a way through on both shelves
		var x := bay_x(i + 1) - B * 0.5
		out.append([Vector3(x, 1.72, 0), Vector3(B, 3.44 - 0.1, d)])
		for l: int in [1, 2]:
			var y0: float = LEVEL[l] - 0.02
			var y1: float = LEVEL[l + 1] - B + 0.02
			for s: float in [-1.0, 1.0]:
				out.append([Vector3(x, (y0 + y1) * 0.5, s * (hz - 0.31)), Vector3(B - 0.01, y1 - y0, 0.6)])
			out.append([Vector3(x, y1 - 0.18, 0), Vector3(B - 0.02, 0.36, d - 1.1)])
	out.append([Vector3(0, LEVEL[0] - 0.12, 0), Vector3(CASE.x - 0.3, 0.24, d - 0.06)])
	for q: Array in [[1, 1], [2, 1], [0, 2], [1, 2], [1, 3], [2, 3]]:   # [bay, level]: no board over the first bay's foot, nor under the last one's head
		out.append([Vector3(bay_x(q[0]) + BAY * 0.5, LEVEL[q[1]] - B * 0.5, 0), Vector3(BAY + 0.04, B, d - 0.03)])
	return out


# ---------------------------------------------------------------- the railway

# As a wooden railway's are: at its head a round peg on a neck, at its foot the hole for the next one's, cut right through the board
# (Dec 26: they were a line drawn on top). The peg goes HAIR short of filling the hole, and two boards end END short of each
# other: a hairline all round, and no face of one lies in a face of the other, whichever way they are laid.
const TRACK_W := 2.4
const TRACK_H := 0.2
const TRACK_R := 6.0
const PEG_R := 0.33       # m: its round head
const PEG_NECK := 0.15    # half as wide as its neck
const PEG_OUT := 0.6      # from the board's end to the middle of its head
const HAIR := 0.013
const END := 0.005
const PEG_LOW := 0.004    # it is this much thinner than the board, over and under
const TRACK_RIM := 0.006  # the edges of the peg and the hole, eased


static func track_long(look: int) -> float:
	return 6.0 if look == 0 else TRACK_R * PI * 0.25


# u meters along the middle of the board, `across` it (its left is -).
static func track_at(look: int, u: float, across: float, y: float) -> Vector3:
	if look == 0:
		return Vector3(-3.0 + u, y, across)
	var a := u / TRACK_R - PI * 0.125
	return Vector3(sin(a) * (TRACK_R + across), y, cos(a) * (TRACK_R + across) - TRACK_R)


# The board's foot (0) or head (1): x on the way the track goes there, z across it.
static func track_end(look: int, e: int) -> Transform3D:
	var a := 0.0 if look == 0 else (e - 0.5) * PI * 0.25
	return Transform3D(Basis(Vector3(cos(a), 0, -sin(a)), Vector3.UP, Vector3(sin(a), 0, cos(a))), track_at(look, track_long(look) * e, 0.0, 0.0))


# The keyhole's outline, `more` meters fatter than the peg, from the board's end round and back: runs of [where, which way is out of the peg].
static func _keyhole(more: float, from: float, mouth := 0.0) -> Array:
	var n := PEG_NECK + more
	var r := PEG_R + more
	var x := PEG_OUT - sqrt(r * r - n * n)
	var side := [[Vector2(from + mouth, n), Vector2(0, 1)], [Vector2(x, n), Vector2(0, 1)]]
	var head := []
	var open := atan2(n, -sqrt(r * r - n * n))
	for i in 23:
		var d := Vector2.from_angle(lerpf(open, -open, i / 22.0))
		head.append([Vector2(PEG_OUT, 0) + d * r, d])
	var back := [[Vector2(x, -n), Vector2(0, -1)], [Vector2(from + mouth, -n), Vector2(0, -1)]]
	var out := [side, head, back]
	if mouth > 0.0:   # (its corners eased, so the next one slips in)
		var d := Vector2(1, 1).normalized()
		out.push_front([[Vector2(from, n + mouth), d], [Vector2(from + mouth, n), d]])
		out.append([[Vector2(from + mouth, -n), Vector2(d.x, -d.y)], [Vector2(from, -n - mouth), Vector2(d.x, -d.y)]])
	return out


static func _track(k: RefCounted, look: int) -> void:
	var l := track_long(look)
	var col := BEECH.lightened(0.12)
	var us := [END, 1.3, l - END]
	var zone := 1            # (up to here the hole has its say)
	if look == 1:
		us = range(11).map(func(i: int) -> float: return clampf(l * i / 10.0, END, l - END))
		zone = 3
	k.next()
	# grain along the board, bent with it, and on into the peg
	var grain := func(p: Vector3) -> Vector2:
		if look == 0:
			return Vector2(p.x + 3.0, p.z + 0.3 * p.y)
		return Vector2((atan2(p.x, p.z + TRACK_R) + PI * 0.125) * TRACK_R, Vector2(p.x, p.z + TRACK_R).length() - TRACK_R + 0.3 * p.y)
	var c := func(p: Vector3, n: Vector3, a: float) -> Array: return [p, n, Color(col, a), grain.call(p)]
	var wall := func(p: Vector3, n: Vector3, dim: float) -> Array: return [p, n, Color(col * dim, 0.25), grain.call(p)]   # (the light hardly gets into the crack)
	# a flat face, cut out along `line`: lying (its points are the board's), or standing across an end (across, up)
	var flat_ := func(line: Array, n: Vector3, a: float) -> void:
		var x := Vector3(n.y, 0, 0) if absf(n.y) > 0.5 else n.cross(Vector3.UP)
		var y := n.cross(x) if absf(n.y) > 0.5 else Vector3.UP
		var pl := PackedVector2Array(line.map(func(p: Vector3) -> Vector2: return Vector2(p.dot(x), p.dot(y))))
		var idx := Geometry2D.triangulate_polygon(pl)
		if idx.is_empty():
			push_error("day_care_shapes: a railway track's face that can't be cut out")
		for i in range(0, idx.size(), 3):
			k.tri("beech", c.call(line[idx[i]], n, a), c.call(line[idx[i + 1]], n, a), c.call(line[idx[i + 2]], n, a))
	# across: edge, groove, middle, groove, edge
	const G := [[-1.2, 0.0, -1, 0.0], [-1.2, 0.17, -1, 0.0], [-1.17, 0.2, 0, 0.3], [-0.92, 0.2, 0, 1.0], [-0.92, 0.11, 1, 0.2], [-0.62, 0.11, 0, 0.6], [-0.62, 0.2, -1, 0.2], [0.62, 0.2, 0, 1.0], [0.62, 0.11, 1, 0.2], [0.92, 0.11, 0, 0.6], [0.92, 0.2, -1, 0.2], [1.17, 0.2, 0, 1.0], [1.2, 0.17, 0, 0.3], [1.2, 0.0, 1, 0.0]]
	for i in us.size() - 1:
		for j in range(1, G.size() + 1):   # (the last: its underside)
			var a: Array = G[j - 1]
			var b: Array = G[j % G.size()]
			if i < zone and (j == 7 or j == G.size()):
				continue
			var q := []
			for e: Array in [[us[i], a], [us[i + 1], a], [us[i + 1], b], [us[i], b]]:
				var n := Vector3.UP if j < G.size() else Vector3.DOWN
				if j < G.size() and absf(float(a[1]) - float(b[1])) > 0.02:
					n = track_end(look, 0).basis.z if look == 0 else Vector3(sin(float(e[0]) / TRACK_R - PI * 0.125), 0, cos(float(e[0]) / TRACK_R - PI * 0.125))
					n *= float(b[2]) if j != 1 and j != G.size() - 1 else signf(a[0])
				q.append(c.call(track_at(look, e[0], e[1][0], e[1][1]), n, minf(a[3], b[3])))
			k.quad("beech", q[0], q[1], q[2], q[3])
	# the hole: the board's top and its underside round it, its walls, their eased edge
	var foot := track_end(look, 0)
	var head := track_end(look, 1)
	const MOUTH := 0.02
	var on := func(xf: Transform3D, p: Vector2, y: float) -> Vector3:
		return track_at(look, END, p.y, y) if xf == foot and p.x <= END else xf * Vector3(p.x, y, p.y)   # (its two ends lie on the board's own end)
	var low := _keyhole(HAIR, END, MOUTH)
	var top := _keyhole(HAIR + TRACK_RIM, END, MOUTH)
	for f: Array in [[top, 0.62, TRACK_H, Vector3.UP, 0.2], [low, 1.2, 0.0, Vector3.DOWN, 0.0]]:
		var line := []
		for run: Array in f[0]:
			for q: Array in run:
				var p: Vector3 = on.call(foot, q[0], f[2])
				if line.is_empty() or not p.is_equal_approx(line[-1]):
					line.append(p)
		for i in zone + 1:
			line.append(track_at(look, us[i], -float(f[1]), f[2]))
		for i in range(zone, -1, -1):
			line.append(track_at(look, us[i], f[1], f[2]))
		flat_.call(line, f[3], f[4])
	var peg := _keyhole(0.0, -END)
	var peg_top := _keyhole(-TRACK_RIM, -END)
	for w: Array in [[foot, low, top, 0.0, TRACK_H, -1.0], [head, peg, peg_top, PEG_LOW, TRACK_H - PEG_LOW, 1.0]]:
		for r in (w[1] as Array).size():
			for i in (w[1][r] as Array).size() - 1:
				var rows := []
				for e: int in [i, i + 1]:
					var a: Array = w[1][r][e]
					var b: Array = w[2][r][e]
					var n: Vector3 = (w[0] as Transform3D).basis * Vector3((a[1] as Vector2).x, 0, (a[1] as Vector2).y) * float(w[5])
					rows.append([wall.call(on.call(w[0], a[0], w[3]), n, 0.5), wall.call(on.call(w[0], a[0], float(w[4]) - TRACK_RIM), n, 0.72),
							c.call(on.call(w[0], a[0], float(w[4]) - TRACK_RIM), (n + Vector3.UP).normalized(), 0.0), c.call(on.call(w[0], b[0], w[4]), (n + Vector3.UP).normalized(), 0.0)])
				k.quad("beech", rows[0][0], rows[1][0], rows[1][1], rows[0][1])
				k.quad("beech", rows[0][2], rows[1][2], rows[1][3], rows[0][3])
	for f: Array in [[peg_top, TRACK_H - PEG_LOW, Vector3.UP, 0.2], [peg, PEG_LOW, Vector3.DOWN, 0.0]]:   # the peg's own top and underside
		var line := []
		for run: Array in f[0]:
			for q: Array in run:
				var p: Vector3 = head * Vector3((q[0] as Vector2).x, f[1], (q[0] as Vector2).y)
				if line.is_empty() or not p.is_equal_approx(line[-1]):
					line.append(p)
		flat_.call(line, f[2], f[3])
	# the ends: the board's cut through, whole at its head, in two halves at its foot
	var cut := G.map(func(g: Array) -> Vector2: return Vector2(g[0], g[1]))
	flat_.call(cut.map(func(p: Vector2) -> Vector3: return track_at(look, l - END, p.x, p.y)), head.basis.x, 0.3)
	var m := PEG_NECK + HAIR + MOUTH
	for s: float in [-1.0, 1.0]:
		var half: Array = cut.filter(func(p: Vector2) -> bool: return p.x * s > 0.0)
		if s > 0.0:
			half.reverse()
		half.append_array([Vector2(s * (m + TRACK_RIM), TRACK_H), Vector2(s * m, TRACK_H - TRACK_RIM), Vector2(s * m, 0.0)])
		flat_.call(half.map(func(p: Vector2) -> Vector3: return track_at(look, END, p.x, p.y)), -foot.basis.x, 0.3)


static func _wheel(k: RefCounted, x: float, z: float, r: float, col: Color) -> void:
	var s := signf(z)
	var xf := Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * s), Vector3(x, r, z))
	k.turn("paint", xf, [[0.0, -0.13], [r - 0.05, -0.13], [r, -0.08], [r, 0.08], [r - 0.05, 0.13], [r * 0.72, 0.13], [r * 0.68, 0.09], [r * 0.34, 0.09], [r * 0.3, 0.14], [0.0, 0.15]], 26, col)
	k.turn("x_gilt", xf, [[0.1, 0.1], [0.1, 0.2], [0.05, 0.23], [0.0, 0.235]], 12, GOLD)


static func _train(k: RefCounted, look: int, apart := {}) -> void:
	var y0 := 0.62
	var wheels := [CORAL, SUN, SKY, MINT][look] as Color
	k.box("beech", Vector3(0, y0 + 0.11, 0), Vector3(4.4, 0.24, 1.9), 0.05, BEECH)
	for x: float in [-1.35, 1.35]:
		var w: RefCounted = apart.get("AxleB" if x < 0 else "AxleF", k)
		w.rod("beech", Vector3(x, 0.46, -0.76), Vector3(x, 0.46, 0.76), 0.1, BEECH.darkened(0.2), 10)
		for s: float in [-1.0, 1.0]:
			_wheel(w, x, s * 0.77, 0.46, wheels)
	for s: float in [-1.0, 1.0]:   # hook and eye
		k.box("beech", Vector3(s * 2.28, y0 + 0.08, 0), Vector3(0.3, 0.16, 0.34), 0.05, BEECH.darkened(0.15), Basis(), 1)
	halo(k, "x_gilt", at(2.52, y0 + 0.08, 0), 0.13, 0.03, GOLD, 18)
	k.rod("x_gilt", Vector3(-2.4, y0 + 0.02, 0), Vector3(-2.6, y0 + 0.24, 0), 0.04, GOLD, 8)
	match look:
		0:   # the engine: boiler, dome, a funnel with a halo of steam, the cab behind (it runs toward +x)
			var bas := Basis(Vector3.BACK, -PI * 0.5)
			k.turn("paint", Transform3D(bas, Vector3(-0.35, 1.62, 0)), [[0.0, 0.0], [0.72, 0.0], [0.72, 2.05], [0.8, 2.08], [0.8, 2.24], [0.72, 2.32], [0.3, 2.36], [0.0, 2.36]], 32, SKY)
			for x: float in [0.35, 1.05]:
				halo(k, "x_gilt", Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, 1.62, 0)), 0.725, 0.035, GOLD, 32)
			k.plate("x_gilt", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(2.0, 1.62, 0)), star(0.42), 0.06, 0.02, GOLD)
			k.box("paint", Vector3(0.72, 0.98, 0), Vector3(2.2, 0.32, 1.3), 0.06, CORAL)
			k.turn("paint", at(1.45, 2.2, 0), [[0.24, 0.0], [0.22, 0.4], [0.24, 0.5], [0.38, 0.74], [0.4, 0.86], [0.32, 0.9], [0.27, 0.86], [0.0, 0.8]], 24, CORAL)
			halo(apart.get("Steam", k), "x_gilt", Transform3D(Basis(Vector3.BACK, 0.16), Vector3(1.45, 3.3, 0)), 0.36, 0.055, GOLD, 28)
			k.turn("x_gilt", at(0.7, 2.28, 0), [[0.27, 0.0], [0.27, 0.12], [0.23, 0.24], [0.12, 0.33], [0.0, 0.35]], 20, GOLD)
			for q: Array in cab_boards(-1.25):
				k.box("paint", q[0], q[1], 0.05, CORAL, Basis(), 1)
			k.box("paint", Vector3(-1.25, 2.86, 0), Vector3(2.05, 0.2, 2.1), 0.09, SUN)
		1:   # an open wagon, its tail let down
			for q: Array in wagon_boards():
				k.box("paint", q[0], q[1], 0.05, SUN, q[2], 1)
			for s: float in [-1.0, 1.0]:
				for x: float in [-1.3, 0.0, 1.3]:
					k.plate("paint", at(x, 1.28, s * 0.95 - (0.0 if s > 0 else 0.0), 0.0 if s > 0 else 180.0), [star(0.2), cloud(0.62), heart(0.2)][roundi((x + 1.3) / 1.3)], 0.035, 0.012, WHITE)
		2:   # a flat wagon with a rail at its head
			for z: float in [-0.8, 0.8]:
				k.turn("paint", at(-2.0, y0 + 0.22, z), [[0.1, 0.0], [0.1, 0.9], [0.16, 0.95], [0.16, 1.05], [0.0, 1.12]], 12, PLUM)
			k.rod("paint", Vector3(-2.0, 1.55, -0.8), Vector3(-2.0, 1.55, 0.8), 0.07, PLUM, 10)
			for x: float in [-1.2, 0.0, 1.2]:
				halo(k, "x_gilt", at(x, y0 + 0.235, 0), 0.4, 0.02, GOLD, 24)
		3:   # the guard's van: a little house, open at both ends
			for q: Array in van_boards():
				k.box("paint", q[0], q[1], 0.05, MINT, Basis(), 1)
			k.box("paint", Vector3(0, 2.96, 0), Vector3(4.3, 0.2, 2.16), 0.09, CORAL)
			k.box("paint", Vector3(0.4, 3.14, 0), Vector3(1.5, 0.22, 1.1), 0.08, SUN)
			for s: float in [-1.0, 1.0]:
				k.plate("x_gilt", at(0, 1.35, s * 0.935, 0.0 if s > 0 else 180.0), moon(0.24), 0.04, 0.014, GOLD)


static func cab_boards(x: float) -> Array:
	var out := [[Vector3(x, 1.25, 0), Vector3(1.8, 0.78, 1.72)]]
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			out.append([Vector3(x + sx * 0.78, 2.2, sz * 0.74), Vector3(0.24, 1.2, 0.24)])
	return out


static func wagon_boards() -> Array:   # [middle, size, turned]
	var out := []
	for s: float in [-1.0, 1.0]:
		out.append([Vector3(0, 1.27, s * 0.87), Vector3(4.3, 0.86, 0.16), Basis()])
	out.append([Vector3(-2.07, 1.27, 0), Vector3(0.16, 0.85, 1.6), Basis()])
	out.append([Vector3(2.52, 0.48, 0), Vector3(1.05, 0.12, 1.56), Basis(Vector3.BACK, deg_to_rad(-52.0))])
	return out


static func van_boards() -> Array:
	var out := []
	for s: float in [-1.0, 1.0]:
		out.append([Vector3(0, 1.32, s * 0.86), Vector3(3.8, 0.96, 0.16)])
		for x: float in [-1.78, -0.6, 0.6, 1.78]:
			out.append([Vector3(x, 2.32, s * 0.86), Vector3(0.24, 1.1, 0.16)])
	return out


# ---------------------------------------------------------------- the mobile (it hangs from its origin)

const FLOCK := [["cloud", 0.0, 3.3, -3.4, 1.5], ["star", 45.0, 3.35, -2.5, 0.75], ["moon", 90.0, 3.3, -3.7, 1.2], ["feather", 135.0, 3.35, -2.6, 1.5],
		["cloud", 180.0, 3.3, -3.0, 1.3], ["star", 225.0, 3.35, -3.9, 0.7], ["moon", 270.0, 3.3, -2.7, 1.0], ["feather", 315.0, 3.35, -3.4, 1.4]]


static func _mobile(k: RefCounted) -> void:
	k.turn("paint", Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO), [[0.75, 0.0], [0.72, 0.1], [0.5, 0.2], [0.2, 0.26], [0.0, 0.27]], 28, WHITE)
	k.tube("x_rope", [Vector3(0, -0.2, 0), Vector3(0, -1.75, 0)], 0.045, CREAM, 8)
	halo(k, "x_gilt", at(0, -1.9, 0), 3.35, 0.15, GOLD, 72)
	halo(k, "x_gilt", at(0, -1.9, 0), 0.5, 0.09, GOLD, 28)
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.125
		var d := Vector3(cos(a), 0, sin(a))
		k.rod("x_gilt", d * 0.5 + Vector3(0, -1.9, 0), d * 3.3 + Vector3(0, -1.9, 0), 0.06, GOLD, 8)
		k.tube("x_rope", [Vector3(0, -0.75, 0), d * 3.3 + Vector3(0, -1.8, 0)], 0.022, CREAM, 6)
	# in the middle a fat cloud asleep, with two wings
	k.tube("x_rope", [Vector3(0, -1.9, 0), Vector3(0, -3.0, 0)], 0.03, CREAM, 6)
	fat_cloud(k, Transform3D(Basis(), Vector3(0, -3.75, 0)), 2.9, WHITE)
	for sz: float in [-1.0, 1.0]:
		var f := Transform3D(Basis(Vector3.UP, 0.0 if sz > 0 else PI), Vector3(0, -3.8, sz * 0.62))
		for s: float in [-1.0, 1.0]:
			var eye := []
			for i in 7:
				var a := lerpf(PI * 1.12, PI * 1.88, i / 6.0)
				eye.append(f * Vector3(s * 0.42 + cos(a) * 0.17, 0.08 + sin(a) * 0.12, 0.03))
			k.tube("paint", eye, 0.028, INK, 6)
			k.puff("felt", f * Transform3D(Basis(), Vector3(s * 0.66, -0.16, -0.05)), Vector3(0.13, 0.09, 0.06), ROSE, 6, 10)
	for s: float in [-1.0, 1.0]:
		wing(k, "felt", at(s * 1.2, -3.85, 0.0), 1.5, s, 0.12, SKY.lightened(0.35))
		wing(k, "felt", at(s * 1.2, -3.85, 0.0, 180.0), 1.5, -s, 0.12, SKY.lightened(0.35))
	for q: Array in FLOCK:
		var a := deg_to_rad(q[1])
		var p := Vector3(cos(a) * float(q[2]), q[3], sin(a) * float(q[2]))
		var s: float = q[4]
		var xf := Transform3D(Basis(Vector3.UP, -a + PI * 0.5), p)
		k.tube("x_rope", [Vector3(p.x, -1.9, p.z), p + Vector3(0, s * 0.3, 0)], 0.022, CREAM, 6)
		match q[0]:
			"cloud": fat_cloud(k, xf, s, WHITE)
			"star": k.plate("felt", xf * at(0, 0, -0.14), star(s * 0.62, 0.52), 0.28, 0.13, SUN, true, 0.2)
			"moon": k.plate("felt", xf * at(0, 0, -0.14), moon(s * 0.6), 0.28, 0.13, SUN.lightened(0.35), true, 0.2)
			"feather":
				feather(k, "felt", xf * Transform3D(Basis(Vector3.BACK, PI + 0.25), Vector3(0, s * 0.5, -0.03)), s, 0.07, [ROSE, LILAC][roundi(float(q[1])) / 135 % 2])
				feather(k, "felt", xf * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, PI - 0.25), Vector3(0, s * 0.5, -0.03)), s, 0.07, [ROSE, LILAC][roundi(float(q[1])) / 135 % 2])


static func fat_cloud(k: RefCounted, xf: Transform3D, s: float, col: Color) -> void:
	var lump := func(d: Vector3) -> float:
		var up := smoothstep(-0.55, 0.1, d.y)
		return (0.16 * sin(d.x * 5.0 + 0.7) * cos(d.z * 4.0 + 0.4) + 0.12 * sin(d.x * 8.5 + d.y * 6.0) + 0.08 * cos(d.z * 9.0 + d.y * 5.0)) * up - 0.18 * (1.0 - up)
	k.puff("felt", xf, Vector3(0.5, 0.27, 0.24) * s, col, 14, 26, 0.92, lump)
