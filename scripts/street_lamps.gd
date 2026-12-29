# Cast-iron lamp posts (Dec 22): a fluted post on a flared foot, scrolled arms, and one, two, three or five glass lanterns
# with a bulb you can see and a pointed finial. Four "building" kinds of the holy_lights.gd family (its KINDS list them; it
# makes, lights and sizes them like its own, so they get Brightness, the dusk sensor and the power links from there). This
# file only shapes them. Five looks each (LOOKS): iron black, verdigris, white, heavenly (white and gilt, a halo over each
# lantern), hellish (black iron, red bulbs, a pair of horns on each roof, a skull on the hub).
# However many lanterns, one lamp has ONE light (and the fixture's soft fill, as every light of that family): it stands
# in the middle of them and is a little stronger with more. The bulbs glow by themselves.
extends RefCounted

const FT = preload("res://scripts/fountains.gd")
const RM = preload("res://scripts/refined_models.gd")

const KINDS := {
	"lamp_post_1": "Cast-iron lamp post (one lantern)",
	"lamp_post_2": "Cast-iron lamp post (two lanterns)",
	"lamp_post_3": "Cast-iron lamp post (three lanterns)",
	"lamp_post_5": "Cast-iron lamp post (five lanterns)",
}
const LOOKS := ["Iron black", "Verdigris", "White", "Heavenly (white and gilt, halos)", "Hellish (red bulbs, horns)"]
const BUCKETS := ["castiron", "patina", "pane", "bulb", "filament"]   # (drawn by material() here)
const GLOWS := ["pane", "bulb", "filament"]                           # (these throw no shadow)

const BLACK := Color(0.075, 0.075, 0.08)
const PATINA := Color(0.33, 0.55, 0.47)
const WHITE := Color(0.9, 0.9, 0.88)
const ENAMEL := Color(0.93, 0.92, 0.88)
const HELL_IRON := Color(0.115, 0.09, 0.09)
const GOLD := Color(0.96, 0.77, 0.36)
const HORN := Color(0.24, 0.17, 0.14)
const BRASS := Color(0.72, 0.55, 0.28)
const AMBER := Color(1.0, 0.72, 0.36)     # the bulbs
const EMBER := Color(1.0, 0.24, 0.08)
const WARM := Color(1.0, 0.84, 0.62)      # the light they give
const HELL := Color(1.0, 0.36, 0.14)

const HUB := 2.44           # where the post ends and the hub starts
const HUB_HIGH := 0.3
const REACH := 0.4          # from the post to a side lantern
const SIDE := 0.9           # its size beside the middle one's

static var _own := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func material(bucket: String) -> Material:
	if bucket == "castiron":
		return RM._paint(Color.WHITE, 0.46, 0.22)
	if not _own.has(bucket):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of({"patina": PATINA_SHADER, "pane": PANE_SHADER, "bulb": BULB_SHADER, "filament": FILAMENT_SHADER}[bucket])
		if bucket == "pane":
			m.render_priority = 1   # (over the bulb inside it)
		_own[bucket] = m
	return _own[bucket]


# Fill Kit k; returns the light: [where, colour, energy, range, the fill's reach].
static func build(kind: String, look: int, k) -> Array:
	var heads := int(kind.trim_prefix("lamp_post_"))
	look = clampi(look, 0, LOOKS.size() - 1)
	# what it is made of: [bucket, colour] for the iron and for its trim
	var iron: Array = [["castiron", BLACK], ["patina", PATINA], ["castiron", WHITE], ["castiron", ENAMEL], ["castiron", HELL_IRON]][look]
	var trim: Array = [iron, iron, iron, ["gold", GOLD], iron][look]
	var glow: Color = EMBER if look == 4 else AMBER
	_post(k, iron, trim, look)
	var top := HUB
	if heads == 1:
		k.cyl_shape(Vector3(0, HUB + 0.02, 0), 0.07, 0.1)
		_neck(k, trim, Vector3(0, HUB, 0))
		_lantern(k, Vector3(0, HUB + 0.1, 0), 1.0, 0.0, iron, trim, glow, look)
		top = HUB + 0.1
	else:
		_hub(k, iron, trim, look, heads != 2, PI * 0.25 if heads == 5 else 0.0)
		var n := 2 if heads < 5 else 4
		for i in n:
			var a := TAU * i / n
			_arm(k, a, iron, trim, look)
			_lantern(k, Vector3(cos(a) * REACH, HUB + 0.2, -sin(a) * REACH), SIDE, a, iron, trim, glow, look)
		if heads > 2:
			top = HUB + HUB_HIGH + 0.06
			_lantern(k, Vector3(0, top, 0), 1.0, 0.0, iron, trim, glow, look)
	var at := Vector3(0, HUB + 0.42, 0) if heads == 2 else Vector3(0, top + 0.25, 0)
	return [at, HELL if look == 4 else WARM, {1: 1.5, 2: 1.75, 3: 1.95, 5: 2.2}[heads], {1: 9.0, 2: 9.5, 3: 10.0, 5: 10.5}[heads], 1.5]


# ---------------------------------------------------------------- the parts

static func _flute(a: float) -> float:
	return absf(sin(a * 6.0)) - 1.0


static func _petals(a: float) -> float:
	return absf(cos(a * 4.0)) - 1.0


static func _leaves(a: float) -> float:
	return cos(a * 8.0)


# Eight flat sides through these [radius, height] rings, bottom to top (each side its own smoothing group).
static func _oct(k, s: SurfaceTool, rings: Array, col: Color) -> void:
	var r8 := 1.0 / cos(PI / 8.0)
	for i in 8:
		var a0 := TAU * (i - 0.5) / 8.0
		var a1 := TAU * (i + 0.5) / 8.0
		var am := TAU * i / 8.0
		for j in rings.size() - 1:
			var p: Array = rings[j]
			var q: Array = rings[j + 1]
			k.grp(s)
			var at := func(e: Array, a: float) -> Vector3: return Vector3(cos(a) * float(e[0]) * r8, float(e[1]), sin(a) * float(e[0]) * r8)
			var out := Vector3(cos(am), 0, sin(am)) * (float(q[1]) - float(p[1])) - Vector3.UP * (float(q[0]) - float(p[0]))
			if out.length() < 0.00001:
				continue
			if float(q[0]) < 0.0001:
				k.tri(s, at.call(p, a0), at.call(p, a1), Vector3(0, q[1], 0), col, out)
			else:
				k.quad(s, at.call(p, a0), at.call(p, a1), at.call(q, a1), at.call(q, a0), col, out)


static func _post(k, iron: Array, trim: Array, look: int) -> void:
	var s: SurfaceTool = k.st(iron[0])
	var t: SurfaceTool = k.st(trim[0])
	var c: Color = iron[1]
	# the flared foot: an eight-sided plinth in two steps, a bell with leaves round it, a fluted drum, a turned collar
	_oct(k, s, [[0.215, -0.02], [0.215, 0.055], [0.205, 0.068], [0.182, 0.076], [0.182, 0.118], [0.172, 0.13], [0.0, 0.13]], c)
	k.lathe(s, [[0.0, 0.125, c], [0.158, 0.125, null, true], [0.162, 0.142], [0.156, 0.16, null, false, 0.02], [0.138, 0.19, null, false, 0.05], [0.125, 0.23, null, false, 0.03], [0.121, 0.25, null, true], [0.0, 0.25]], 48, Vector3.ZERO, _leaves)
	k.lathe(s, [[0.0, 0.245, c], [0.119, 0.245, null, true, 0.075], [0.103, 0.4, null, false, 0.09], [0.086, 0.55, null, false, 0.09], [0.082, 0.585, null, true, 0.02], [0.0, 0.585]], 72, Vector3.ZERO, _flute)
	k.lathe(t, [[0.0, 0.58, trim[1]], [0.084, 0.58, null, true], [0.092, 0.588], [0.092, 0.6], [0.082, 0.61, null, true], [0.077, 0.622], [0.08, 0.65],
			[0.092, 0.668, null, true], [0.096, 0.682], [0.092, 0.696], [0.076, 0.708, null, true], [0.066, 0.72], [0.0, 0.72]], 36)
	# the shaft: fluted, thinner as it climbs, a band part way, a capital
	k.lathe(s, [[0.0, 0.71, c], [0.062, 0.71, null, true, 0.09], [0.0535, 1.44, null, false, 0.09], [0.0, 1.44]], 72, Vector3.ZERO, _flute)
	k.lathe(t, [[0.0, 1.415, trim[1]], [0.058, 1.415, null, true], [0.066, 1.424], [0.066, 1.436], [0.058, 1.446, null, true], [0.057, 1.472], [0.066, 1.482, null, true],
			[0.066, 1.494], [0.057, 1.503], [0.0, 1.503]], 36)
	k.lathe(s, [[0.0, 1.49, c], [0.0525, 1.49, null, true, 0.09], [0.044, HUB - 0.05, null, false, 0.09], [0.0, HUB - 0.05]], 72, Vector3.ZERO, _flute)
	k.lathe(t, [[0.0, HUB - 0.07, trim[1]], [0.05, HUB - 0.07, null, true], [0.058, HUB - 0.06], [0.058, HUB - 0.048], [0.05, HUB - 0.04, null, true], [0.056, HUB - 0.022],
			[0.07, HUB - 0.008, null, true], [0.07, HUB + 0.004], [0.0, HUB + 0.004]], 36)
	if look == 4:   # (thorns round the foot)
		for i in 8:
			var a := TAU * (i + 0.5) / 8.0
			var d := Vector3(cos(a), 0, sin(a))
			FT._taper(k, s, [d * 0.15 + Vector3(0, 0.12, 0), d * 0.205 + Vector3(0, 0.17, 0), d * 0.225 + Vector3(0, 0.235, 0), d * 0.215 + Vector3(0, 0.29, 0)], [0.02, 0.016, 0.009, 0.0], c, 6)
	k.cyl_shape(Vector3(0, 0.055, 0), 0.215, 0.15)
	k.cyl_shape(Vector3(0, 0.42, 0), 0.115, 0.6)
	k.cyl_shape(Vector3(0, 1.56, 0), 0.062, 1.76)


# A turned piece from the post to a lone lantern.
static func _neck(k, trim: Array, at: Vector3) -> void:
	k.lathe(k.st(trim[0]), [[0.0, 0.0, trim[1]], [0.062, 0.0, null, true], [0.056, 0.014], [0.036, 0.03], [0.03, 0.05], [0.04, 0.066, null, true], [0.044, 0.078], [0.036, 0.09], [0.028, 0.105], [0.0, 0.105]], 32, at)


# The box the arms grow from: eight-sided, paneled, domed; `on`: a lantern stands on it (or else a finial).
static func _hub(k, iron: Array, trim: Array, look: int, on: bool, face: float) -> void:
	var s: SurfaceTool = k.st(iron[0])
	var t: SurfaceTool = k.st(trim[0])
	var c: Color = iron[1]
	var y := HUB
	_oct(k, s, [[0.058, y], [0.074, y + 0.012], [0.074, y + 0.03], [0.064, y + 0.04], [0.064, y + 0.21], [0.076, y + 0.22], [0.076, y + 0.236], [0.066, y + 0.246], [0.0, y + 0.246]], c)
	for i in 8:   # (a raised panel on every side)
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		k.cbox(t if look == 3 else s, d * 0.0655 + Vector3(0, y + 0.125, 0), Vector3(0.03, 0.12, 0.008), 0.003, trim[1], Basis(Vector3(-d.z, 0, d.x), Vector3.UP, Vector3(-d.z, 0, d.x).cross(Vector3.UP)))
	if on:
		k.lathe(t, [[0.0, y + 0.24, trim[1]], [0.066, y + 0.24, null, true], [0.06, y + 0.262], [0.036, y + 0.284], [0.026, y + 0.3], [0.034, y + 0.314, null, true], [0.037, y + 0.326], [0.03, y + 0.336], [0.024, y + 0.362], [0.0, y + 0.362]], 32)
	else:
		k.lathe(t, [[0.0, y + 0.24, trim[1]], [0.066, y + 0.24, null, true], [0.062, y + 0.262], [0.04, y + 0.29], [0.022, y + 0.305, null, true], [0.03, y + 0.318], [0.022, y + 0.332, null, true],
				[0.016, y + 0.345], [0.034, y + 0.372], [0.04, y + 0.395], [0.03, y + 0.42], [0.013, y + 0.436, null, true], [0.017, y + 0.446], [0.011, y + 0.458], [0.009, y + 0.5], [0.0, y + 0.56]], 32)
	if look == 4:
		for turn: float in [face, face + PI]:   # (between two arms)
			var bs := Basis(Vector3.UP, turn)
			FT._skull(k, Transform3D(bs, bs * Vector3(0, y + 0.12, 0.085)), EMBER, 0.3, 0)
	k.cyl_shape(Vector3(0, y + 0.13, 0), 0.075, 0.26)


# A path through these points, rounded (each stretch cut in n).
static func _curve(pts: Array, n := 6) -> Array:
	var out := []
	for i in pts.size() - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(i + 2, pts.size() - 1)]
		for j in n:
			out.append(p1.cubic_interpolate(p2, p0, p3, float(j) / n))
	out.append(pts[-1])
	return out


# A C-scroll: from `at` it sets off along `dir` and curls toward `side`, tighter and thinner.
static func _scroll(k, s: SurfaceTool, at: Vector3, dir: Vector3, side: Vector3, size: float, r: float, turns: float, col: Color) -> void:
	var pts := []
	var radii := []
	var n := 18
	var c := at + side * size
	for i in n + 1:
		var f := float(i) / n
		var a := f * turns * TAU
		var rr := size * lerpf(1.0, 0.3, pow(f, 0.8))
		pts.append(c - side * cos(a) * rr + dir * sin(a) * rr)
		radii.append(r * lerpf(1.0, 0.62, f))
	FT._taper(k, s, pts, radii, col, 6)
	k.blob(s, pts[-1], Vector3.ONE * r * 1.35, col, 5, 8)


# One arm: out of the hub, down in a bow and up under its lantern, with three scrolls on it.
static func _arm(k, a: float, iron: Array, trim: Array, look: int) -> void:
	var s: SurfaceTool = k.st(iron[0])
	var g: SurfaceTool = k.st(trim[0])
	var c: Color = iron[1]
	var b := Basis(Vector3.UP, a)   # (x out along the arm)
	var o := Vector3(0, HUB, 0)
	var p := func(x: float, y: float) -> Vector3: return o + b * Vector3(x, y, 0)
	var path := _curve([p.call(0.05, 0.075), p.call(0.1, 0.055), p.call(0.17, 0.012), p.call(0.25, -0.004), p.call(0.33, 0.03), p.call(REACH - 0.012, 0.11), p.call(REACH, 0.21)], 4)
	var radii := []
	for i in path.size():
		radii.append(lerpf(0.0165, 0.013, float(i) / (path.size() - 1)))
	FT._taper(k, s, path, radii, c, 9)
	k.lathe(s, [[0.0, 0.0, c], [0.03, 0.0, null, true], [0.03, 0.008], [0.02, 0.02], [0.0, 0.022]], 20, p.call(0.062, 0.071), Callable(), b * Basis(Vector3.BACK, -PI * 0.5 - 0.35))
	_scroll(k, g, p.call(0.075, 0.18), b * Vector3(1, 0.1, 0).normalized(), Vector3.DOWN, 0.044, 0.0095, 1.2, trim[1])
	k.bar(g, p.call(0.06, 0.18), p.call(0.08, 0.18), 0.0085, trim[1], 8)
	_scroll(k, g, p.call(0.14, 0.022), b * Vector3(-0.75, -0.65, 0).normalized(), b * Vector3(0.65, -0.75, 0).normalized(), 0.042, 0.0095, 1.15, trim[1])
	_scroll(k, g, p.call(0.335, 0.035), b * Vector3(1, 0.25, 0).normalized(), b * Vector3(-0.25, 1, 0).normalized(), 0.036, 0.0095, 1.1, trim[1])
	k.lathe(g, [[0.0, 0.155, trim[1]], [0.015, 0.155, null, true], [0.022, 0.163], [0.022, 0.171], [0.015, 0.179], [0.0, 0.179]], 20, p.call(REACH - 0.0015, 0.0))
	k.box_shape(p.call(0.2, 0.03), Vector3(0.3, 0.07, 0.035), b)


# A lantern standing on `at`: a cup, a barrel of eight ribs round clear glass, a bulb, a petaled roof, a finial. 0.76 m at s 1.
static func _lantern(k, at: Vector3, s: float, turn: float, iron: Array, trim: Array, glow: Color, look: int) -> void:
	var st: SurfaceTool = k.st(iron[0])
	var tr: SurfaceTool = k.st(trim[0])
	var c: Color = iron[1]
	var b := Basis(Vector3.UP, turn).scaled(Vector3.ONE * s)
	# the cup, and the floor the bulb stands on
	k.lathe(tr, [[0.0, -0.01, trim[1]], [0.02, -0.01, null, true], [0.024, 0.01], [0.034, 0.026], [0.05, 0.036, null, true], [0.05, 0.045], [0.03, 0.05], [0.0, 0.05]], 18, at, Callable(), b)
	k.lathe(st, [[0.0, 0.108, c], [0.118, 0.108, null, true], [0.126, 0.114], [0.126, 0.124], [0.118, 0.13, null, true], [0.0, 0.13]], 28, at, Callable(), b)
	# the ribs: from the cup, out round the basket, up the barrel to the roof; a hoop round them low down
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		var pts := _curve([d * 0.036 + Vector3(0, 0.04, 0), d * 0.09 + Vector3(0, 0.062, 0), d * 0.128 + Vector3(0, 0.12, 0), d * 0.147 + Vector3(0, 0.2, 0), d * 0.149 + Vector3(0, 0.27, 0),
				d * 0.137 + Vector3(0, 0.35, 0), d * 0.118 + Vector3(0, 0.41, 0)], 2)
		for j in pts.size():
			pts[j] = at + b * (pts[j] as Vector3)
		k.tube(st, pts, 0.0062 * s, c, 5)
	for e: Array in [[0.105, 0.075, 0.0065], [0.143, 0.172, 0.0055]]:
		k.torus(tr, at + b * Vector3(0, e[1], 0), Vector3.UP, float(e[0]) * s, float(e[2]) * s, trim[1], 28, 6)
	# the glass, one barrel (seen from outside), its ends closed inside the floor and the roof
	k.lathe(k.st("pane"), [[0.0, 0.122, glow], [0.107, 0.122, null, true], [0.124, 0.165], [0.134, 0.215], [0.135, 0.265], [0.127, 0.32], [0.114, 0.37], [0.102, 0.406, null, true], [0.0, 0.406]], 28, at, Callable(), b)
	# the bulb: a brass cap, a pear of glass, a cage of wire
	k.lathe(k.st("gold"), [[0.0, 0.128, BRASS], [0.03, 0.128, null, true], [0.03, 0.134], [0.018, 0.14, null, true], [0.018, 0.176], [0.0, 0.178]], 12, at, Callable(), b)
	k.lathe(k.st("bulb"), [[0.0, 0.172, glow], [0.015, 0.172, null, true], [0.02, 0.19], [0.034, 0.225], [0.04, 0.255], [0.037, 0.285], [0.025, 0.308], [0.011, 0.318], [0.0, 0.32]], 16, at, Callable(), b)
	var wire: SurfaceTool = k.st("filament")
	for i in 6:
		var a := TAU * i / 6.0
		var d := Vector3(cos(a), 0, sin(a))
		var a1 := TAU * (i + 1) / 6.0
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var lo := 0.202
		var hi := 0.288
		var up := [d * 0.013 + Vector3(0, lo, 0), d * 0.021 + Vector3(0, 0.25, 0), d * 0.014 + Vector3(0, hi, 0)] if i % 2 == 0 else [d * 0.014 + Vector3(0, hi, 0), d * 0.021 + Vector3(0, 0.25, 0), d * 0.013 + Vector3(0, lo, 0)]
		up.append(d1 * (0.014 if i % 2 == 0 else 0.013) + Vector3(0, hi if i % 2 == 0 else lo, 0))
		for j in up.size():
			up[j] = at + b * (up[j] as Vector3)
		k.tube(wire, up, 0.0021 * s, glow, 4, false)
	# the roof: a rim that flares and scallops, a dome in two steps, a ring of leaves
	k.lathe(st, [[0.0, 0.398, c], [0.128, 0.398, null, true, 0.03], [0.163, 0.387, null, true, 0.09], [0.166, 0.396, null, false, 0.09], [0.15, 0.416, null, false, 0.05], [0.138, 0.432, null, true, 0.02],
			[0.132, 0.458], [0.114, 0.488], [0.088, 0.51], [0.074, 0.518, null, true], [0.074, 0.53], [0.06, 0.544], [0.036, 0.562], [0.026, 0.572, null, true], [0.0, 0.572]], 40, at, _petals, b)
	k.torus(tr, at + b * Vector3(0, 0.521, 0), Vector3.UP, 0.078 * s, 0.006 * s, trim[1], 20, 5)
	# the finial: a ball, a disk, a bud, a spike
	k.lathe(tr, [[0.0, 0.565, trim[1]], [0.026, 0.565, null, true], [0.032, 0.576], [0.03, 0.592], [0.016, 0.604, null, true], [0.012, 0.612], [0.024, 0.62, null, true], [0.026, 0.626], [0.012, 0.634, null, true],
			[0.011, 0.642], [0.019, 0.656], [0.018, 0.67], [0.01, 0.684, null, true], [0.013, 0.69], [0.009, 0.698], [0.007, 0.72], [0.0, 0.765]], 14, at, Callable(), b)
	if look == 3:   # a halo over the spike, on a wire
		k.torus(tr, at + b * Vector3(0, 0.805, 0), Vector3.UP, 0.085 * s, 0.0085 * s, trim[1], 32, 7)
		var wire2 := []
		for q: Vector3 in _curve([Vector3(0, 0.655, 0), Vector3(-0.05, 0.69, 0), Vector3(-0.08, 0.745, 0), Vector3(-0.085, 0.805, 0)], 4):
			wire2.append(at + b * q)
		k.tube(tr, wire2, 0.0032 * s, trim[1], 6)
	elif look == 4:   # a pair of horns out of the dome
		for sx: float in [-1.0, 1.0]:
			var h := []
			for q: Vector3 in _curve([Vector3(0.085, 0.485, 0), Vector3(0.125, 0.505, 0), Vector3(0.158, 0.55, 0), Vector3(0.162, 0.605, 0), Vector3(0.14, 0.66, 0)], 3):
				h.append(at + b * Vector3(q.x * sx, q.y, q.z))
			var radii := []
			for i in h.size():
				radii.append(0.021 * s * (1.0 - pow(float(i) / (h.size() - 1), 1.3)))
			FT._taper(k, k.st("bone"), h, radii, HORN, 7)
	k.cyl_shape(at + Vector3(0, 0.33 * s, 0), 0.15 * s, 0.56 * s)


# ---------------------------------------------------------------- shaders (colours as seen, turned linear once)

const NOISE := """
varying vec3 lp;
void vertex() { lp = VERTEX; }
float h3(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + ivec3(32768));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}
"""

# Old copper: green, paler where the rain runs down it, brown bronze where it is rubbed or never got wet.
const PATINA_SHADER := "shader_type spatial;\n" + NOISE + """
void fragment() {
	float far = 1.0 - smoothstep(0.01, 0.05, max(fwidth(lp.x), max(fwidth(lp.y), fwidth(lp.z))));
	float big = n3(lp * vec3(9.0, 3.0, 9.0));
	float run = n3(lp * vec3(38.0, 5.0, 38.0) + 7.0);
	float fine = mix(0.5, n3(lp * 85.0 + 3.0), far);
	vec3 c = COLOR.rgb * (0.86 + 0.28 * big);
	c = mix(c, vec3(0.56, 0.76, 0.67), 0.55 * smoothstep(0.5, 0.85, run * 0.7 + fine * 0.3));
	float rub = smoothstep(0.62, 0.78, big * 0.5 + fine * 0.28 + n3(lp * 21.0 + 11.0) * 0.34);
	c = mix(c, vec3(0.36, 0.25, 0.15), 0.75 * rub);
	ALBEDO = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = mix(0.82, 0.5, rub);
	METALLIC = 0.35 * rub;
	SPECULAR = 0.35;
}
"""

# Clear glass: next to nothing face on, a pale edge, a breath of the bulb's color in it.
const PANE_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
void fragment() {
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = 1.0 - smoothstep(0.0, 0.62, f);
	ALBEDO = vec3(0.5, 0.56, 0.58);
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	EMISSION = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * (0.16 + 0.1 * f);
	ALPHA = 0.13 + 0.38 * rim;
}
"""

# The bulb's own glass, lit from inside; and the wire in it. Both under the glow threshold.
const BULB_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
void fragment() {
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = vec3(0.3, 0.26, 0.2);
	ROUGHNESS = 0.08;
	vec3 g = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	EMISSION = g * (0.35 + 0.6 * smoothstep(0.1, 0.95, f));
	ALPHA = 0.36 + 0.24 * smoothstep(0.2, 1.0, f);
}
"""

const FILAMENT_SHADER := """
shader_type spatial;
render_mode shadows_disabled;
void fragment() {
	ALBEDO = vec3(0.05, 0.04, 0.035);
	ROUGHNESS = 0.6;
	EMISSION = mix(pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)), vec3(1.0, 0.8, 0.5), 0.45) * 0.92;
}
"""
