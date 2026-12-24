# The shapes of the tropical fruit (Dec 23): tropical_fruit.gd says which ones there are and what they do on E. palms.gd hangs
# these same coconuts in its crowns.
#
# Each function writes one thing into the buckets of k (fine_kit.gd: read its header), at its real size in metres, near the
# origin; FK.place(k, xf, func(kk): ..., part) puts it somewhere. `lod` 1 is the lighter one a crate or a pile holds a dozen of.
# Buckets named "t_*" are this fruit's own substances (MODES: modes 100 to 104 of fine_shaders.gd's SOLID); "x_*" are the
# kit's, "s_stalk" is finish_street.gd's coconut fibre.
#   t_banana  u once round (its five edges at 0, 0.2...), v stalk to flower end; alpha how ripe; the seed 2 higher: the ruler sticker
#   t_husk    u once round, v flower end to stalk; alpha 1 green and waxy, 0 dry and brown
#   t_rind    the same; alpha 1 watermelon, 0 mango
#   t_pine    -1..1 across one eye of a pineapple; v 5 to 6: a dry bract, root to tip
#   t_flesh   alpha 1 watermelon, 0.75 coconut meat, 0.5 husk cut across, 0.25 mango, 0 banana (their UVs: the shader)
# No global random numbers, no instance uniforms: every copy is the same.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const FK = preload("res://scripts/fine_kit.gd")
const FF = preload("res://scripts/fine_food.gd")
const Street = preload("res://scripts/finish_street.gd")

const MODES := {"t_banana": 100, "t_husk": 101, "t_rind": 102, "t_pine": 103, "t_flesh": 104}

const YELLOW := Color(0.97, 0.78, 0.13)
const UNRIPE := Color(0.5, 0.66, 0.17)
const GREEN_NUT := Color(0.55, 0.63, 0.17)
const GOLD_NUT := Color(0.78, 0.68, 0.21)
const BROWN_NUT := Color(0.52, 0.38, 0.23)
const RIND := Color(0.115, 0.265, 0.1)
const MELON := Color(0.93, 0.2, 0.19)
const PINE := Color(0.83, 0.55, 0.15)
const PINE_GREEN := Color(0.44, 0.46, 0.16)
const MANGO := Color(1.0, 1.0, 1.0)      # (its colours are the shader's: white leaves them alone)
const MANGO_IN := Color(1.0, 0.63, 0.12)
const MEAT := Color(0.97, 0.96, 0.92)
const SHELL := Color(0.27, 0.165, 0.095)

static var _mats := {}


static func material(bucket: String) -> Material:
	var b := bucket.get_slice(":", 0)
	if b.begins_with("h_"):
		return load("res://scripts/finish_home.gd").material(b)   # (its waxed boards)
	if not MODES.has(b):
		return Street.material(b)   # (the kit's and the street's)
	if not _mats.has(b):
		var m := ShaderMaterial.new()
		m.shader = (FK.material("x_moist") as ShaderMaterial).shader   # (the kit's one shader: nothing new to warm up)
		m.set_shader_parameter("mode", MODES[b])
		_mats[b] = m
	return _mats[b]


# ---------------------------------------------------------------- the kit

# What `keys` ([[at, value], ...]) come to at v, on a smooth curve through them all.
static func _key(keys: Array, v: float) -> float:
	var n := keys.size()
	for i in range(1, n):
		if v <= float(keys[i][0]):
			var x0 := float(keys[i - 1][0])
			var h := float(keys[i][0]) - x0
			var s := (float(keys[i][1]) - float(keys[i - 1][1])) / h
			var m := [s, s]
			for q in 2:   # (its slope at either end: between the two stretches that meet there, level where they turn)
				var o := i - 1 if q == 0 else i + 1
				if o >= 1 and o < n:
					var s2 := (float(keys[o][1]) - float(keys[o - 1][1])) / (float(keys[o][0]) - float(keys[o - 1][0]))
					m[q] = 0.0 if s * s2 <= 0.0 else 2.0 * s * s2 / (s + s2)
			var t := clampf((v - x0) / h, 0.0, 1.0)
			return float(keys[i - 1][1]) * (1.0 + 2.0 * t) * (1.0 - t) * (1.0 - t) + h * float(m[0]) * t * (1.0 - t) * (1.0 - t) + float(keys[i][1]) * t * t * (3.0 - 2.0 * t) + h * float(m[1]) * t * t * (t - 1.0)
	return keys[-1][1]


static func _nz(p: Vector3, s: float) -> float:   # (smooth, -1..1 about)
	return FF._wave(p, s)


# A round thing along pts, closed at both ends: rad(v, a) its radius v of the way along and `a` round from `side`; UV: u once
# round, v along. at: which share of the way each row is (0..1, the pts spread evenly over the same share).
static func tube(st: SurfaceTool, pts: Array, side: Vector3, n: int, rad: Callable, col: Color, seed := 0.0) -> void:
	var m := pts.size()
	var run := [0.0]
	for i in range(1, m):
		run.append(float(run[i - 1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
	var frames := []
	var s := side
	for i in m:
		var t := ((pts[mini(i + 1, m - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		s = (s - t * s.dot(t)).normalized()
		frames.append([s, s.cross(t)])
	FK.sheet(st, m + 1, n, func(i: int, j: int) -> Array:
		var q := clampi(i - 1, 0, m - 1)
		var v: float = run[q] / run[m - 1]
		var a := TAU * (j % n) / n
		var r: float = 0.0 if i == 0 or i == m + 1 else rad.call(v, a)
		return [(pts[q] as Vector3) + ((frames[q][0] as Vector3) * cos(a) + (frames[q][1] as Vector3) * sin(a)) * r, col, Vector2(float(j) / n, v)], true, seed)


# n + 1 points of a bend: from `at` along dir, turning toward `to` by `angle` over its length.
static func bend(at: Vector3, dir: Vector3, to: Vector3, length: float, angle: float, n: int, early := 0.85) -> Array:
	var ax := dir.cross(to).normalized()
	var out := [at]
	var p := at
	for i in n:
		p += dir.normalized().rotated(ax, angle * pow((i + 0.5) / n, early)) * length / n
		out.append(p)
	return out


# A flat ring round the y axis at height y from radius r0 to r1 (their waviness: rad(a)), facing up: UV u once round, v 0 inside, 1 outside.
static func ring(st: SurfaceTool, r0: float, r1: float, y0: float, y1: float, col: Color, n: int, rad: Callable, seed := 0.0) -> void:
	FK.sheet(st, 1, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		var r: float = lerpf(r0, r1, i) * float(rad.call(a))
		return [Vector3(cos(a) * r, lerpf(y0, y1, i), sin(a) * r), col, Vector2(float(j) / n, i)], false, seed)


# ---------------------------------------------------------------- bananas

const BANANA := [[0.0, 0.42], [0.03, 0.34], [0.11, 0.35], [0.19, 0.62], [0.3, 0.93], [0.45, 1.0], [0.7, 0.98], [0.84, 0.8], [0.93, 0.5], [0.965, 0.34], [1.0, 0.26]]


# One along pts, its five edges and all. up: the way u 0.3 looks (where the sticker goes).
static func banana(k: Dictionary, pts: Array, up: Vector3, r := 0.0178, col := YELLOW, ripe := 1.0, seed := 0.1, n := 20, bucket := "t_banana") -> void:
	var t: Vector3 = ((pts[1] as Vector3) - pts[0]).normalized()
	var u: Vector3 = (up - t * up.dot(t)).normalized()
	tube(FK.s(k, bucket), pts, u.rotated(t, 0.3 * TAU), n, func(v: float, a: float) -> float:
		return r * _key(BANANA, v) * (1.0 + 0.055 * cos(a * 5.0) * smoothstep(0.1, 0.25, v) + 0.012 * sin(a * 2.0 + v * 9.0 + seed * 30.0)), Color(col.r, col.g, col.b, ripe), seed)


# One lying on the ground.
static func banana_lying(k: Dictionary, col := YELLOW, ripe := 1.0, seed := 0.1, rows := 24, n := 20) -> void:
	banana(k, bend(Vector3(-0.09, 0.0178, 0.03), Vector3(0.88, 0.0, -0.5), Vector3(0.5, 0.0, 0.88), 0.212, 1.42, rows), Vector3.UP, 0.0178, col, ripe, seed, n)


# A hand of n bananas, set down like a hand on a table: the crown they were cut off by at the back, their tips on the ground.
static func hand(k: Dictionary, n := 6, col := YELLOW, ripe := 1.0, seed := 0.1, rows := 16, sides := 15) -> void:
	for i in n:
		var x := i - (n - 1) * 0.5
		var yaw := x * 0.17
		var out := Vector3(sin(yaw), 0, cos(yaw))
		var own := CP._h(i * 3.7 + seed * 50.0)
		var length := 0.192 + 0.014 * own - 0.004 * absf(x)
		var up := 0.42 + 0.12 * sin(i * 2.4 + seed * 9.0)
		var from := Vector3(x * 0.0145, 0.088 + 0.004 * sin(i * 2.1), -0.062 - 0.0035 * x * x * 0.4)
		var tone := 0.95 + 0.09 * CP._h(i * 5.1 + seed)
		banana(k, bend(from, (out + Vector3.UP * up).normalized(), Vector3.DOWN, length, 1.52 + 0.1 * sin(i * 1.7), rows), out.cross(Vector3.UP), 0.0172, Color(col.r * tone, col.g * tone, col.b * tone), ripe, seed + i * 0.071, sides)
	var pts := []
	var w := (n - 1) * 0.5 * 0.0145 + 0.007
	for i in 7:
		var f := i / 6.0 * 2.0 - 1.0
		pts.append(Vector3(f * w, 0.087 - 0.004 * f * f, -0.071 - 0.006 * f * f))
	FK.sweep(FK.s(k, "x_moist"), pts, [0.006, 0.0115, 0.0135, 0.014, 0.0135, 0.0115, 0.006], Color(0.47, 0.45, 0.16, 0.15).lerp(Color(col.r, col.g, col.b, 0.15), 0.25), 10, seed, Vector3.UP)
	FK.sweep(FK.s(k, "x_moist"), [Vector3(-0.012, 0.09, -0.08), Vector3(-0.011, 0.094, -0.092)], [0.0095, 0.0085], Color(0.3, 0.22, 0.12, 0.05), 9, seed)   # (where the knife went through)


# One tier of a whole bunch: two rows of fingers half round the stalk (radius r0) at height y, turned to `turn`, curving up.
static func tier(k: Dictionary, y: float, turn: float, fingers: int, length: float, r: float, r0: float, col: Color, ripe: float, seed: float, part := "") -> void:
	var b := "t_banana" + (":" + part if part != "" else "")
	for row in 2:
		var n := fingers - row
		for i in n:
			var a := turn + (float(i) / (n - 1) - 0.5) * lerpf(5.3, 4.8, row)
			var own := CP._h(i * 3.3 + row * 17.0 + seed * 40.0)
			var out := Vector3(cos(a), 0, sin(a))
			var from := out * r0 * 0.8 + Vector3(0, y + row * 0.026 + 0.004 * own, 0)
			var tone := 0.92 + 0.14 * own
			banana(k, bend(from, (out + Vector3.UP * (-0.05 + 0.4 * row + 0.1 * own)).normalized(), Vector3.UP, length * (0.94 + 0.12 * own) * (1.0 - 0.1 * row), 1.3 - 0.25 * row, 5, 0.55), out.cross(Vector3.UP),
					r, Color(col.r * tone, col.g * tone, col.b * tone), ripe, fposmod(seed + i * 0.053 + row * 0.4, 1.0), 6, b)
	# the cushion they all grow from
	var pts := []
	for i in 9:
		var a := turn + (i / 8.0 - 0.5) * 5.3
		pts.append(Vector3(cos(a), 0, sin(a)) * r0 * 0.98 + Vector3(0, y + 0.012, 0))
	FK.sweep(FK.s(k, "x_moist" + (":" + part if part != "" else "")), pts, [0.008, 0.015, 0.017, 0.018, 0.018, 0.018, 0.017, 0.015, 0.008], Color(0.44, 0.5, 0.18, 0.2).lerp(Color(col.r, col.g, col.b, 0.2), 0.3), 6, seed, Vector3.UP)


# ---------------------------------------------------------------- coconuts

const NUT := Vector2(0.104, 0.262)   # a nut in its husk: how thick (half) and how long
const HUSK := [[0.0, 0.0], [0.03, 0.2], [0.1, 0.46], [0.22, 0.75], [0.38, 0.95], [0.54, 1.0], [0.7, 0.95], [0.84, 0.76], [0.94, 0.47], [1.0, 0.24]]


static func _husk_r(v: float, a: float, seed: float) -> float:   # (three blunt edges, the nut's own)
	return NUT.x * _key(HUSK, v) * (1.0 + 0.05 * cos(a * 3.0 + seed * 20.0) * sin(PI * v) + 0.02 * sin(a * 2.0 + v * 5.0 + seed * 31.0) + 0.012 * sin(a * 5.0 - v * 7.0 + seed * 11.0))


# In its husk, standing on its flower end, its cap and stalk up. from, to: only that much of it (a cut one).
static func husk(k: Dictionary, col := GREEN_NUT, green := 1.0, seed := 0.1, n := 24, rows := 14, from := 0.0, to := 1.0, bucket := "t_husk") -> void:
	var st := FK.s(k, bucket)
	FK.sheet(st, rows, n, func(i: int, j: int) -> Array:
		var f := float(i) / rows
		var v := lerpf(from, to, f if from > 0.0 else (pow(f, 1.4) if to < 1.0 else f - sin(f * TAU) * 0.07))   # (rows closer together at the ends)
		var a := TAU * (j % n) / n
		var r := _husk_r(v, a, seed)
		return [Vector3(cos(a) * r, v * NUT.y, sin(a) * r), Color(col.r, col.g, col.b, green), Vector2(float(j) / n, v)], true, seed)
	if to < 1.0:
		return
	# the cap: two rounds of three dry lobes clasping it, and the stub of its stalk
	for l in 2:
		var turn := l * PI / 3.0 + seed * 7.0
		var wide := 0.05 - 0.011 * l
		FK.sheet(st, 3, 12 if n < 20 else 18, func(i: int, j: int) -> Array:
			var m := 12 if n < 20 else 18
			var a := TAU * (j % m) / m
			var f := i / 3.0
			var lobe := 0.72 + 0.28 * absf(cos((a - turn) * 1.5))
			var r := maxf(wide * f * (lobe if i == 3 else 0.9), 0.0)
			var v := 1.0
			for q in 5:   # (down the shoulder of the nut, as far as its own outline lets it)
				v = lerpf(1.0, 0.86, smoothstep(0.024, 0.075, r))
			var y := v * NUT.y + 0.0035 + 0.0035 * l + (0.0035 if i == 3 else 0.0) * absf(cos((a - turn) * 1.5))
			var c := Color(0.56, 0.44, 0.24, 0.0).lerp(Color(0.33, 0.23, 0.12, 0.0), f)
			return [Vector3(cos(a) * r, y, sin(a) * r), c, Vector2(float(j) / m, 0.4 + 0.2 * f)], false, seed + 0.3 * l)
	FK.sweep(FK.s(k, bucket), [Vector3(0, NUT.y + 0.003, 0), Vector3(0.002, NUT.y + 0.014, 0.001)], [0.0125, 0.0095], Color(0.46, 0.36, 0.18, 0.0), 6 if n < 20 else 9, seed)


# One whole nut's mesh, for whoever needs it alone (palms.gd): green, or ripe and dry. Its foot at the origin.
static func nut_mesh(brown: bool, small := false) -> ArrayMesh:
	var k := {}
	if small:
		husk(k, GREEN_NUT, 1.0, 0.37, 12, 8)
	else:
		husk(k, BROWN_NUT if brown else GREEN_NUT, 0.0 if brown else 1.0, 0.62 if brown else 0.17)
	return CP._end(k["t_husk"], true)


# A bowl of a nut cut in half, its rim up at y 0: the shell (radius r) with its hairs, the meat inside. what shows above it: `lip`.
static func _nut_bowl(k: Dictionary, r: float, hairy: bool, seed: float, n := 36) -> void:
	var wav := func(a: float) -> float: return 1.0 + 0.014 * sin(a * 3.0 + seed * 9.0) + 0.006 * sin(a * 7.0 + seed)
	var shell := 0.0042
	var meat := 0.0125
	if hairy:
		var st := FK.s(k, "s_stalk")
		FK.sheet(st, 10, n, func(i: int, j: int) -> Array:
			var th := PI * 0.5 * i / 10.0      # (0 its foot, PI / 2 the rim)
			var a := TAU * (j % n) / n
			var rr := r * float(wav.call(a)) * (1.0 + 0.012 * sin(th) * _nz(Vector3(cos(a), th, sin(a)) * 2.0, seed))
			var c := Color(0.56, 0.36, 0.2).lerp(Color(0.36, 0.215, 0.115), clampf(0.5 + 0.8 * _nz(Vector3(cos(a) * 3.0, th * 2.0, sin(a) * 3.0), seed + 2.0), 0.0, 1.0))
			c.a = 0.0
			return [Vector3(cos(a) * sin(th) * rr, -cos(th) * r * 1.02, sin(a) * sin(th) * rr), c, Vector2(th * r, TAU * j / n * r)], true, seed)
	# its broken edge, the thickness of the meat, and the hollow
	ring(FK.s(k, "x_moist"), r - shell, r, 0.0, 0.0, Color(SHELL.r, SHELL.g, SHELL.b, 0.35), n, wav, seed)
	ring(FK.s(k, "t_flesh"), r - shell - meat, r - shell, -0.0008, 0.0, Color(MEAT.r, MEAT.g, MEAT.b, 0.75), n, wav, seed)
	FK.sheet(FK.s(k, "t_flesh"), 9, n, func(i: int, j: int) -> Array:
		var th := PI * 0.5 * (1.0 - i / 9.0)
		var a := TAU * (j % n) / n
		var ri := (r - shell - meat) * float(wav.call(a)) * (1.0 + 0.01 * sin(th) * _nz(Vector3(cos(a), th * 2.0, sin(a)) * 2.0, seed + 5.0))
		var deep := 0.86 + 0.14 * sin(th)
		return [Vector3(cos(a) * sin(th) * ri, -0.0008 - cos(th) * ri * 0.97, sin(a) * sin(th) * ri), Color(MEAT.r * deep, MEAT.g * deep, MEAT.b * deep * 0.99, 0.75), Vector2(float(j) / n, 0.2)], true, seed)


# Half of a nut out of its husk, its rim up at y 0, its round side down.
static func shell_half(k: Dictionary, r := 0.061, seed := 0.3, n := 36) -> void:
	_nut_bowl(k, r, true, seed, n)
	var st := FK.s(k, "s_stalk")
	FK.grp(st, seed)
	for i in 46:   # loose hairs, a few of them standing off
		var a := i * 2.39996
		var th := lerpf(0.35, 1.4, CP._h(i * 1.9 + seed))
		var line := []
		for q in 4:
			var f := q / 3.0
			var t2 := th + 0.4 * f * (1.0 if i % 3 else -0.6)
			var a2 := a + 0.3 * f * (CP._h(i * 7.1) - 0.5)
			var rr := r * 1.012 + 0.0004 + (0.008 if i % 5 == 0 else 0.0015) * f * f * CP._h(i * 2.3)
			line.append(Vector3(cos(a2) * sin(t2) * rr, -cos(t2) * rr * 1.02, sin(a2) * sin(t2) * rr))
		var c := Color(0.62, 0.42, 0.24, 0.0).lerp(Color(0.42, 0.26, 0.14, 0.0), CP._h(i * 4.4))
		Street._along_uv(st, line, [0.0009, 0.0008, 0.0006, 0.0003], c, 3, CP._h(i * 1.1), Vector3.UP, false)


# Half of one in its husk, cut across: the flower end's half, its cut face up at y 0.
static func husk_half(k: Dictionary, col := GREEN_NUT, green := 1.0, seed := 0.17, n := 40) -> void:
	var cut := 0.5
	var y := cut * NUT.y
	FK.place(k, Transform3D(Basis(), Vector3(0, -y, 0)), func(kk: Dictionary) -> void: husk(kk, col, green, seed, n, 14, 0.0, cut))
	var rim := func(a: float) -> float: return _husk_r(cut, a, seed) / NUT.x
	var core := func(a: float) -> float: return lerpf(1.0, float(rim.call(a)), 0.25)
	var r_nut := 0.066
	# (the skin's own edge, the fibre, the nut in the middle of it)
	FK.sheet(FK.s(k, "t_flesh"), 4, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		var f := i / 4.0
		var r := lerpf(r_nut * float(core.call(a)), NUT.x * float(rim.call(a)) - 0.0022, f)
		var c := (Color(0.93, 0.86, 0.66) if green > 0.5 else Color(0.66, 0.46, 0.28)).lerp(Color(0.95, 0.93, 0.78) if green > 0.5 else Color(0.5, 0.34, 0.2), f)
		return [Vector3(cos(a) * r, 0.0012 * sin(f * PI), sin(a) * r), Color(c.r, c.g, c.b, 0.5), Vector2(float(j) / n, f)], false, seed)
	ring(FK.s(k, "x_moist"), NUT.x - 0.0022, NUT.x, 0.0, -0.0004, Color(col.r * 0.9, col.g * 0.95, col.b * 0.8, 0.4), n, rim, seed)
	_nut_bowl(k, r_nut, false, seed, n)


# ---------------------------------------------------------------- watermelon

static func _melon_r(v: float, a: float, seed: float) -> float:
	var s := sin(PI * clampf(v, 0.0, 1.0))
	return pow(s, 0.82) * (1.0 + 0.0035 * cos(a * 10.0) * s + 0.014 * sin(a * 2.0 + seed * 20.0) + 0.01 * sin(a * 3.0 - v * 6.0 + seed * 7.0))


# Along x, its middle at the origin, `half` long each way and r thick; from, to: only that stretch of it.
static func melon(k: Dictionary, half := 0.25, r := 0.165, seed := 0.2, n := 44, rows := 26, from := 0.0, to := 1.0, bucket := "t_rind") -> void:
	FK.sheet(FK.s(k, bucket), rows, n, func(i: int, j: int) -> Array:
		var v := lerpf(from, to, float(i) / rows)
		var a := TAU * (j % n) / n
		var rr := r * _melon_r(v, a, seed)
		return [Vector3(-cos(PI * v) * half, sin(a) * rr, cos(a) * rr), Color(RIND.r, RIND.g, RIND.b, 1.0), Vector2(float(j) / n, v)], true, seed)
	if to < 1.0:
		return
	# the stalk it was cut from, dried into a crook
	var s := r / 0.165
	FK.sweep(FK.s(k, bucket.replace("t_rind", "x_moist")), [Vector3(half * 0.985, 0, 0), Vector3(half + 0.012 * s, 0.003 * s, 0), Vector3(half + 0.024 * s, 0.012 * s, 0.004 * s), Vector3(half + 0.029 * s, 0.025 * s, 0.012 * s), Vector3(half + 0.024 * s, 0.035 * s, 0.02 * s)],
			[0.0085 * s, 0.0055 * s, 0.0045 * s, 0.004 * s, 0.0046 * s], Color(0.5, 0.45, 0.2, 0.1), 7, seed)


# The face of one cut through its middle, round the x axis at x, looking along +x (or -x). r: the rind's, there.
static func melon_face(st: SurfaceTool, x: float, r: float, seed: float, out: float, n := 64, v := 0.5) -> void:
	FK.grp(st, seed)
	var c := Color(MELON.r, MELON.g, MELON.b, 1.0)
	for j in n:
		var q := []
		for jj: int in [j, (j + 1) % n]:
			var a := TAU * jj / n
			var rr := r * _melon_r(v, a, seed)
			q.append([Vector3(x, sin(a) * rr, cos(a) * rr), c, Vector2(cos(a), sin(a))])
		FK.tri(st, [Vector3(x, 0, 0), c, Vector2.ZERO], q[0], q[1], Vector3(out, 0, 0))


# A slice: a wedge of a round one, `wide` radians of it, thick across. Point up, its rind along the ground (z across it).
static func slice(k: Dictionary, r := 0.16, wide := 1.25, thick := 0.026, seed := 0.4, n := 18, bucket := "t_flesh") -> void:
	var flesh := FK.s(k, bucket)
	var c := Color(MELON.r, MELON.g, MELON.b, 1.0)
	var pt := func(f: float, a: float, z: float, uv := Vector2(-9, 0)) -> Array:   # (f of the way out from the point)
		var p := Vector2(sin(a), -cos(a)) * f
		return [Vector3(p.x * r, r + p.y * r, z), c, p.rotated(seed * 9.0) if uv.x < -8.0 else uv]
	for sd: float in [-1.0, 1.0]:
		FK.grp(flesh, seed)
		var z := sd * thick * 0.5
		for j in n:
			var a0 := (float(j) / n - 0.5) * wide
			var a1 := (float(j + 1) / n - 0.5) * wide
			var last: Array = pt.call(0.012, 0.0, z)
			var rows := [0.012, 0.96]
			for i in rows.size():
				var p0: Array = pt.call(rows[i], a0, z)
				var p1: Array = pt.call(rows[i], a1, z)
				if i == 0:
					FK.tri(flesh, last, p0, p1, Vector3(0, 0, sd))
				else:
					FK.quad(flesh, pt.call(rows[i - 1], a0, z), pt.call(rows[i - 1], a1, z), p1, p0, Vector3(0, 0, sd))
	for sd: float in [-1.0, 1.0]:   # the two cut sides, a hair rounded over at the point
		FK.grp(flesh, seed + 0.1)
		var a := sd * wide * 0.5
		var out := Vector3(cos(a) * sd, sin(a) * sd, 0)
		for i in 8:
			var f0 := lerpf(0.012, 0.96, i / 8.0)
			var f1 := lerpf(0.012, 0.96, (i + 1) / 8.0)
			FK.quad(flesh, pt.call(f0, a, -thick * 0.5, Vector2(f0, -0.05)), pt.call(f1, a, -thick * 0.5, Vector2(f1, -0.05)), pt.call(f1, a, thick * 0.5, Vector2(f1, 0.05)), pt.call(f0, a, thick * 0.5, Vector2(f0, 0.05)), out)
	FK.grp(flesh, seed)
	FK.quad(flesh, pt.call(0.012, -wide * 0.5, -thick * 0.5), pt.call(0.012, wide * 0.5, -thick * 0.5), pt.call(0.012, wide * 0.5, thick * 0.5), pt.call(0.012, -wide * 0.5, thick * 0.5), Vector3.UP)
	# the rind, wrapped over both edges
	var rind := FK.s(k, bucket.replace("t_flesh", "t_rind"))
	var sect := [[0.96, -0.5], [0.985, -0.5], [1.0, -0.36], [1.002, 0.0], [1.0, 0.36], [0.985, 0.5], [0.96, 0.5]]
	FK.sheet(rind, sect.size() - 1, n, func(i: int, j: int) -> Array:
		var a := (float(j) / n - 0.5) * wide
		var p: Array = pt.call(sect[i][0], a, float(sect[i][1]) * thick)
		return [p[0], Color(RIND.r, RIND.g, RIND.b, 1.0), Vector2(a / TAU + seed, 0.5 + float(sect[i][1]) * thick * 1.2)], false, seed)
	for sd: float in [-1.0, 1.0]:   # (its two ends)
		FK.grp(rind, seed)
		var a := sd * wide * 0.5
		var mid: Array = [(pt.call(0.975, a, 0.0) as Array)[0], Color(0.62, 0.72, 0.4, 1.0), Vector2(a / TAU + seed, 0.5)]
		for i in sect.size():
			var s0: Array = sect[i]
			var s1: Array = sect[(i + 1) % sect.size()]
			var q0: Array = pt.call(s0[0], a, float(s0[1]) * thick)
			var q1: Array = pt.call(s1[0], a, float(s1[1]) * thick)
			FK.tri(rind, mid, [q0[0], Color(RIND.r, RIND.g, RIND.b, 1.0), mid[2]], [q1[0], Color(RIND.r, RIND.g, RIND.b, 1.0), mid[2]], Vector3(cos(a) * sd, sin(a) * sd, 0))


# ---------------------------------------------------------------- mango

# Lying on its flat side along x, its stalk toward +x; the middle of it at the origin.
static func mango(k: Dictionary, seed := 0.2, n := 28, rows := 18, bucket := "t_rind") -> void:
	var r := Vector3(0.043, 0.062, 0.037)
	FK.sheet(FK.s(k, bucket), rows, n, func(i: int, j: int) -> Array:
		var th := PI * i / rows
		var a := TAU * (j % n) / n
		var d := Vector3(cos(a) * sin(th), -cos(th), sin(a) * sin(th))
		var fat := 1.0 + 0.1 * d.y + 0.025 * _nz(d * 1.3, seed)               # (fuller at the stalk's end)
		var p := Vector3(d.x * r.x * fat, d.y * r.y, d.z * r.z * fat)
		p.x += 0.011 * (1.0 - d.y * d.y) - 0.004 * d.y                       # (one cheek fuller than the other)
		p.x -= 0.0045 * exp(-pow((d.y + 0.72) / 0.17, 2.0)) * maxf(d.x, 0.0)   # (and its little beak)
		p.y -= 0.004 * smoothstep(0.965, 1.0, d.y)                            # (the dimple the stalk stands in)
		return [Vector3(p.y, p.z, p.x), MANGO * Color(1, 1, 1, 0), Vector2(float(j) / n, float(i) / rows)], true, seed)
	FK.sweep(FK.s(k, bucket.replace("t_rind", "x_moist")), [Vector3(0.057, 0, -0.004), Vector3(0.0655, 0.001, -0.004), Vector3(0.069, 0.003, -0.0035)], [0.0032, 0.0026, 0.0034], Color(0.4, 0.29, 0.14, 0.1), 6, seed)


# A cheek of one, scored in squares and turned inside out: a hedgehog of orange cubes on its own skin. Lying on the ground.
static func mango_hedgehog(k: Dictionary, seed := 0.5) -> void:
	var a := 0.06
	var b := 0.04
	var dome := func(x: float, z: float) -> float: return 0.021 * (1.0 - 0.75 * (x * x / (a * a) + z * z / (b * b)))
	for sd: float in [1.0, -1.0]:   # the skin, both sides of it, a shallow boat of it under the cubes
		FK.sheet(FK.s(k, "t_rind" if sd < 0.0 else "t_flesh"), 5, 26, func(i: int, j: int) -> Array:
			var f := i / 5.0
			var an := TAU * (j % 26) / 26.0
			var x := cos(an) * a * f
			var z := sin(an) * b * f
			var y: float = dome.call(x, z)
			return [Vector3(x, y - (0.0 if sd > 0.0 else 0.0026 * (1.0 - f * f)), z), Color(1, 1, 1, 0) if sd < 0.0 else Color(MANGO_IN.r, MANGO_IN.g, MANGO_IN.b, 0.25), Vector2(float(j) / 26.0, 0.35 + 0.3 * f) if sd < 0.0 else Vector2(cos(an), sin(an)) * f], sd < 0.0, seed)
	var step_ := 0.0168
	for i in range(-3, 4):
		for j in range(-2, 3):
			var x := i * step_
			var z := j * step_
			if x * x / (a * a) + z * z / (b * b) > 0.8:
				continue
			var up := Vector3(x * 0.0315 / (a * a), 1.0, z * 0.0315 / (b * b)).normalized()   # (they fan apart)
			var h := 0.0185 * (1.0 - 0.5 * (x * x / (a * a) + z * z / (b * b))) + 0.0015 * sin(i * 2.3 + j * 4.1)
			var side := up.cross(Vector3.BACK).normalized()
			var bas := Basis(side, up, side.cross(up))
			var s := 0.0136
			FK.chunk(FK.s(k, "t_flesh"), Vector3(x, float(dome.call(x, z)) - 0.002, z) + up * h * 0.5, Vector3(s, h, s), 0.0022, Color(MANGO_IN.r, MANGO_IN.g * (0.96 + 0.06 * sin(i * 3.0 + j)), MANGO_IN.b, 0.25), bas, CP._h(i * 7.0 + j * 3.0 + 40.0), 2)


# ---------------------------------------------------------------- pineapple

# Standing on its cut end, h tall to its shoulder and r thick; its eyes wind round it 8 one way and 13 the other. The crown
# of leaves goes into the same buckets, or into those of the part `crown` (its own foot at the origin: put it at CROWN).
static func pineapple(k: Dictionary, r := 0.062, h := 0.17, seed := 0.3, lod := 0, crown := "") -> void:
	const A := 3.6
	const B := 5.8
	const DET := 13.0 * A + 8.0 * B
	var st := FK.s(k, "t_pine")
	var shape := func(z: float) -> float: return pow(maxf(1.0 - pow(absf(z * 2.0 - 1.0), 3.4), 0.0), 0.42)
	var at := func(p: float, q: float, lift: float) -> Vector3:
		var th := (B * p + A * q) / DET * TAU
		var z := clampf((13.0 * p - 8.0 * q) / DET, 0.0, 1.0)
		var rr := r * float(shape.call(z)) * (1.0 + 0.04 * sin(z * PI * 1.1)) + lift * float(shape.call(z))
		return Vector3(cos(th) * rr, 0.004 + z * h, sin(th) * rr)
	var m := 4 if lod == 0 else 2
	var tall := r * 0.085
	for p0 in range(-4, 13):
		for q0 in range(-9, 22):
			var th := (B * (p0 + 0.5) + A * (q0 + 0.5)) / DET
			var z := (13.0 * (p0 + 0.5) - 8.0 * (q0 + 0.5)) / DET
			if th < 0.0 or th >= 1.0 or z < -0.06 or z > 1.06:
				continue
			var own := CP._h(p0 * 5.0 + q0 * 11.0 + seed * 90.0)
			var c := PINE.lerp(PINE_GREEN, clampf(smoothstep(0.25, 1.05, z) * 0.75 + 0.3 * (own - 0.5), 0.0, 1.0))
			c = c * (0.93 + 0.14 * own)
			FK.sheet(st, m, m, func(i: int, j: int) -> Array:
				var x := float(i) / m * 2.0 - 1.0
				var y := float(j) / m * 2.0 - 1.0
				var e := maxf(absf(x), absf(y))
				var up := tall * (1.0 - pow(e, 4.0)) * (1.0 + 0.3 * (own - 0.5)) + tall * 0.35 * maxf(1.0 - Vector2(x, y).length() * 2.4, 0.0)
				return [at.call(p0 + (x + 1.0) * 0.5, q0 + (y + 1.0) * 0.5, up), Color(c.r, c.g, c.b, 1.0), Vector2(x, y)], true, own)
			if z < 0.03 or z > 0.97:
				continue
			# the dry little leaf each eye grew behind, its tip curling off
			var mid: Vector3 = at.call(p0 + 0.5, q0 + 0.5, tall * 1.3)
			var out := Vector3(mid.x, 0, mid.z).normalized()
			var sd := out.cross(Vector3.UP)
			var ln := r * (0.15 + 0.05 * own)
			var dry := Color(0.55, 0.42, 0.23)
			FK.grp(st, own)
			var a0 := [mid - Vector3.UP * ln * 0.45 - sd * ln * 0.36, dry, Vector2(0, 5.0)]
			var a1 := [mid - Vector3.UP * ln * 0.45 + sd * ln * 0.36, dry, Vector2(1, 5.0)]
			var a2 := [mid + out * tall * 0.35 - Vector3.UP * ln * 0.55, dry, Vector2(0.5, 5.0)]
			var tip := [mid + Vector3.UP * ln * 0.55 + out * tall * 0.4, dry, Vector2(0.5, 6.0)]
			FK.tri(st, a0, a2, tip, out - sd * 0.5)
			FK.tri(st, a2, a1, tip, out + sd * 0.5)
	if crown == "-":
		return
	pine_crown(k, r, seed, lod, Vector3(0, h * 0.985, 0) if crown == "" else Vector3.ZERO, crown)


static func pine_crown(k: Dictionary, r: float, seed: float, lod: int, foot: Vector3, part := "") -> void:
	var kk := {}
	var n := 34 if lod == 0 else 15
	for i in n:
		var f := float(i) / (n - 1)                    # (0 the outermost, 1 the heart)
		var a := i * 2.39996 + seed * 9.0
		var out := Vector3(cos(a), 0, sin(a))
		var own := CP._h(i * 3.1 + seed * 60.0)
		var lean := lerpf(1.25, 0.08, pow(f, 0.75))
		var dir := (Vector3.UP * cos(lean) + out * sin(lean)).normalized()
		var ln := r * lerpf(0.75, 2.35, sin(PI * (0.1 + 0.68 * f))) * (0.88 + 0.24 * own)
		var c := Color(0.24, 0.37, 0.19).lerp(Color(0.4, 0.5, 0.24), 0.6 * f + 0.4 * own)
		FF.leaf(kk, out * r * lerpf(0.3, 0.04, f) + Vector3(0, r * 0.12 * f, 0), dir, (Vector3.UP * sin(lean) - out * cos(lean) + Vector3.UP * 0.02).normalized(), ln, r * (0.36 if lod == 0 else 0.46), Color(c.r, c.g, c.b, 0.1), lerpf(1.15, 0.25, f), 0.55, 0.0,
				5 if lod == 0 else 3, 2, own, func(v: float) -> float: return (1.0 - pow(v, 1.7)) * (0.8 + 0.5 * v) + 0.02)
	FK.place(k, Transform3D(Basis(), foot), func(q: Dictionary) -> void: q.merge(kk), part)


# ---------------------------------------------------------------- put together

# A mesh another file has made (its smoothing groups kept in UV2.x), into a bucket of k.
# The nut out of its husk, its three eyes and the last tuft of fibre up: hard, brown, hairy. Its foot at the origin.
static func shelled(k: Dictionary, r := 0.066, seed := 0.4, n := 32) -> void:
	var tall := r * 1.05
	var skin := func(th: float, a: float) -> float:   # (th 0 at its foot; three faint seams run up to between its eyes)
		return r * (1.0 + 0.014 * _nz(Vector3(cos(a) * sin(th), cos(th), sin(a) * sin(th)) * 2.2, seed) + 0.011 * cos(a * 3.0) * smoothstep(0.6, 2.4, th))
	var on := func(th: float, a: float, off: float) -> Vector3:
		var rr: float = float(skin.call(th, a)) + off
		return Vector3(cos(a) * sin(th) * rr, tall - cos(th) * rr * 1.05, sin(a) * sin(th) * rr)
	var st := FK.s(k, "s_stalk")
	FK.sheet(st, 18, n, func(i: int, j: int) -> Array:
		var th := PI * i / 18.0
		var a := TAU * (j % n) / n
		var c := Color(0.6, 0.41, 0.25).lerp(Color(0.4, 0.25, 0.14), clampf(0.5 + 0.8 * _nz(Vector3(cos(a) * 3.0, th * 2.0, sin(a) * 3.0), seed + 2.0), 0.0, 1.0))
		return [on.call(th, a, 0.0), Color(c.r, c.g, c.b, 0.0), Vector2(th * r, TAU * j / n * r)], true, seed)
	for i in 3:   # the eyes: two shut hard, one soft
		var a := TAU * (i + 0.5) / 3.0
		var at: Vector3 = on.call(PI - 0.36, a, -0.0004)
		var up := (at - Vector3(0, tall, 0)).normalized()
		var side := up.cross(Vector3(0.3, 0, 1)).normalized()
		FK.into(st, Transform3D(Basis(side, up, side.cross(up)), at), func(e: SurfaceTool) -> void:
			FK.egg(e, Vector3(0.0082, 0.0016, 0.0098) * (1.12 if i == 0 else 1.0), Color(0.17, 0.105, 0.065, 0.0) if i else Color(0.27, 0.17, 0.1, 0.0), 5, 12, 0.3 + i * 0.1))
	FK.grp(st, seed + 0.05)
	for i in 74:   # hairs lying up it, some standing off, and the tuft
		var tuft := i >= 58
		var a := i * 2.39996
		var th := lerpf(0.4, 2.45, CP._h(i * 1.9 + seed)) if not tuft else PI - 0.16 * CP._h(i * 3.3)
		var line := []
		for q in 4:
			var f := q / 3.0
			if tuft:
				line.append((on.call(th, a, -0.001) as Vector3) + (Vector3(cos(a), 0, sin(a)) * 0.016 * f * f * CP._h(i * 7.1) + Vector3(0, 0.02 * f * (0.5 + 0.5 * CP._h(i * 5.7)), 0)))
			else:
				line.append(on.call(th + 0.36 * f, a + 0.35 * f * (CP._h(i * 7.1) - 0.5), 0.0004 + (0.009 if i % 6 == 0 else 0.0018) * f * f * CP._h(i * 2.3)))
		Street._along_uv(st, line, [0.001, 0.0009, 0.0007, 0.0003], Color(0.68, 0.48, 0.29, 0.0).lerp(Color(0.44, 0.28, 0.15, 0.0), CP._h(i * 4.4)), 3, CP._h(i * 1.1), Vector3.UP if not tuft else Vector3.RIGHT, false)


static func _at(x: float, y: float, z: float, yaw := 0.0, pitch := 0.0, roll := 0.0, s := 1.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(pitch, yaw, roll)).scaled(Vector3.ONE * s), Vector3(x, y, z))


static func _plank(k: Dictionary, c: Vector3, s: Vector3, col: Color, grain: int, seed: float, bas := Basis()) -> void:
	load("res://scripts/finish_home.gd").plank(FK.s(k, "h_wood"), c, s, 0.004, col, grain, seed, bas)


# What `id` looks like (tropical_fruit.gd SPECS), into the buckets of k. "bucket:Part" is a part of its own that E moves,
# "@Part" where it goes, "!Part" hidden till then.
static func build(id: String, k: Dictionary) -> void:
	match id:
		"fruit_watermelon":
			FK.place(k, _at(0, 0.165, 0), func(q: Dictionary) -> void: melon(q))
		"fruit_watermelon_cut": _cut_melon(k)
		"fruit_watermelon_giant": _prize_melon(k)
		"fruit_watermelon_slice":
			FK.place(k, _at(0, 0, 0), func(q: Dictionary) -> void: slice(q, 0.16, 1.25, 0.028, 0.4, 24))
		"fruit_pineapple": pineapple(k)
		"fruit_pineapple_big":
			pineapple(k, 0.155, 0.43, 0.3, 0, "Crown")
			k["@Crown"] = Vector3(0, 0.43 * 0.985, 0)
		"fruit_mango":
			FK.place(k, _at(0, 0.0372, 0), func(q: Dictionary) -> void: mango(q, 0.2, 36, 22))
		"fruit_mango_cut":
			mango_hedgehog(k)
			FK.place(k, _at(0.012, 0.0035, 0.098, 0.35, 0.0, 0.0), func(q: Dictionary) -> void: _mango_cheek(q))
		"fruit_banana": banana_lying(k)
		"fruit_banana_green": banana_lying(k, UNRIPE, 0.12, 0.33)
		"fruit_banana_scale": banana_lying(k, YELLOW, 0.55, 2.27, 30, 25)
		"fruit_banana_giant":
			FK.place(k, _at(0, 0, 0, 0.0, 0.0, 0.0, 5.2), func(q: Dictionary) -> void: banana_lying(q, YELLOW, 0.6, 2.27, 36, 40))
		"fruit_banana_hand": hand(k)
		"fruit_banana_hand_green": hand(k, 7, UNRIPE, 0.1, 0.4)
		"fruit_bananas_yellow": _stem(k, YELLOW, 0.45, 0.13)
		"fruit_bananas_green": _stem(k, UNRIPE, 0.08, 0.55)
		"fruit_coconut_green": husk(k, GREEN_NUT, 1.0, 0.17)
		"fruit_coconut_brown": husk(k, BROWN_NUT, 0.0, 0.62)
		"fruit_coconut_shelled": FK.place(k, Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, 0.0065, -0.028)), func(q: Dictionary) -> void: shelled(q))
		"fruit_coconut_half":
			FK.place(k, _at(-0.067, 0.0622, 0.0, 0.4), func(q: Dictionary) -> void: shell_half(q))
			FK.place(k, _at(0.071, 0.052, 0.012, -0.35, 1.05), func(q: Dictionary) -> void: shell_half(q, 0.0605, 0.71))
		"fruit_coconut_green_half":
			FK.place(k, _at(-0.112, 0.131, 0.0, 0.2), func(q: Dictionary) -> void: husk_half(q))
			FK.place(k, _at(0.118, 0.107, 0.02, -0.4, PI * 0.5 - 0.06), func(q: Dictionary) -> void: husk_half(q, GREEN_NUT, 1.0, 0.44))
		"fruit_coconut_pile": _pile(k)
		"fruit_crate": _crate(k)
		"fruit_bowl": _bowl(k)


# The other cheek of a mango, not scored: face up on its skin.
static func _mango_cheek(k: Dictionary) -> void:
	var a := 0.058
	var b := 0.036
	for up: float in [1.0, -1.0]:
		FK.sheet(FK.s(k, "t_flesh" if up > 0.0 else "t_rind"), 6, 28, func(i: int, j: int) -> Array:
			var f := sin(i / 6.0 * PI * 0.5)
			var an := TAU * (j % 28) / 28.0
			var y := 0.0235 + 0.001 * (1.0 - f * f) if up > 0.0 else 0.0235 - 0.0235 * sqrt(maxf(1.0 - f * f, 0.0))
			return [Vector3(cos(an) * a * f, y, sin(an) * b * f), Color(MANGO_IN.r, MANGO_IN.g, MANGO_IN.b, 0.25) if up > 0.0 else Color(1, 1, 1, 0), Vector2(cos(an), sin(an)) * f if up > 0.0 else Vector2(j / 28.0, 0.5 + 0.3 * f)], up < 0.0, 0.8)


# A melon cut on a board: one half looking at you, two slices stood up beside it, one laid down, a few seeds; more of them
# hidden, for E to spit.
static func _cut_melon(k: Dictionary) -> void:
	_plank(k, Vector3(0, 0.012, 0), Vector3(0.68, 0.024, 0.40), Color(0.62, 0.43, 0.27), 0, 0.31)
	for sx: float in [-1.0, 1.0]:   # (its end battens)
		_plank(k, Vector3(sx * 0.352, 0.012, 0), Vector3(0.024, 0.0232, 0.40), Color(0.5, 0.33, 0.2), 2, 0.6 + 0.1 * sx)
	var top := 0.0245
	FK.place(k, Transform3D(Basis(), Vector3(-0.145, top, -0.03)), func(q: Dictionary) -> void:
		var face := Basis(Vector3.UP, -PI * 0.5 + 0.22) * Basis(Vector3.BACK, 0.16)   # (its cut end round to the front, and tipped back a little)
		FK.place(q, Transform3D(face, Vector3(0, 0.163, 0.075)), func(h: Dictionary) -> void:
			melon(h, 0.225, 0.163, 0.2, 64, 16, 0.0, 0.5)
			melon_face(FK.s(h, "t_flesh"), 0.0, 0.163, 0.2, 1.0)), "Half")
	FK.place(k, _at(0.13, top, 0.045, 0.32), func(q: Dictionary) -> void: slice(q, 0.158, 1.2, 0.03, 0.62, 20), "SliceA")
	FK.place(k, _at(0.215, top, -0.07, -0.12), func(q: Dictionary) -> void: slice(q, 0.16, 1.3, 0.03, 0.83, 20), "SliceB")
	FK.place(k, Transform3D(Basis(Vector3.UP, 2.75) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.235, top + 0.0155, 0.02)), func(q: Dictionary) -> void: slice(q, 0.152, 1.15, 0.03, 0.29, 20))
	for i in 9:
		var at := Vector3(lerpf(-0.03, 0.3, CP._h(i * 3.3)), top + 0.0018, lerpf(0.1, 0.185, CP._h(i * 5.9)))
		FK.place(k, Transform3D(Basis(Vector3.UP, i * 2.1), at), func(q: Dictionary) -> void: _pip(q, i, 1.0))
	for i in 8:
		FK.place(k, Transform3D.IDENTITY, func(q: Dictionary) -> void: _pip(q, i + 20, 1.7), "Seed%d" % i)
		k["!Seed%d" % i] = true


static func _pip(k: Dictionary, i: int, s: float) -> void:
	var st := FK.s(k, "x_moist")
	FK.egg(st, Vector3(0.0033, 0.0018, 0.0056) * s, Color(0.1, 0.07, 0.055, 0.4), 5, 8, i * 0.13)


# The one that won: as big as a barrel, a satin ribbon round it and a rosette.
static func _prize_melon(k: Dictionary) -> void:
	var r := 0.405
	var half := 0.6
	FK.place(k, _at(0, r, 0), func(q: Dictionary) -> void: melon(q, half, r, 0.63, 56, 32))
	var blue := Color(0.12, 0.27, 0.66, 0.5)
	var st := FK.s(k, "x_plastic")
	# the ribbon: a band with rounded edges, lying on the rind
	var sect := [[-0.041, 0.9985], [-0.04, 1.006], [-0.036, 1.0095], [0.0, 1.0105], [0.036, 1.0095], [0.04, 1.006], [0.041, 0.9985]]
	FK.sheet(st, sect.size() - 1, 56, func(i: int, j: int) -> Array:
		var a := TAU * (j % 56) / 56.0
		var x: float = sect[i][0]
		var v := acos(clampf(-x / half, -1.0, 1.0)) / PI
		var rr := r * _melon_r(v, a, 0.63) * float(sect[i][1])
		var edge := absf(x) / 0.041
		var c := blue if edge < 0.8 else Color(0.86, 0.66, 0.24, 0.5)
		return [Vector3(x, r + sin(a) * rr, cos(a) * rr), c, Vector2(j / 56.0, i / 6.0)], true, 0.2)
	# the rosette on its front: two pleated rounds, a gold button, two tails
	var face := Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3(0, r + sin(0.42) * r * 1.03, cos(0.42) * r * 1.03))
	FK.place(k, face, func(q: Dictionary) -> void:
		var s := FK.s(q, "x_plastic")
		for l in 2:
			var ro := 0.115 - 0.036 * l
			var c := blue if l == 0 else Color(0.93, 0.9, 0.82, 0.5)
			for side in 3:   # (its face, its back, and the rim between them)
				FK.sheet(s, 3 if side < 2 else 1, 72, func(i: int, j: int) -> Array:
					var back := side if side < 2 else i
					var a := TAU * (j % 72) / 72.0
					var f := i / 3.0 if side < 2 else 1.0
					var pleat := 0.0075 * f * (1.0 if j % 4 < 2 else -1.0) * (1.0 if j % 2 == 0 else 0.35)
					var rad := lerpf(0.02, ro, f)
					var tone := 0.82 + 0.18 * (0.5 + 0.5 * signf(pleat)) - 0.12 * (1.0 - f)
					return [Vector3(cos(a) * rad, sin(a) * rad, 0.013 + 0.012 * l + pleat - 0.0016 * back), Color(c.r * tone, c.g * tone, c.b * tone, 0.5), Vector2(j / 72.0, f)], side != 1, 0.3 + 0.1 * l + 0.03 * side)
		FK.place(q, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.022)), func(b: Dictionary) -> void:
			FK.turn(FK.s(b, "x_ware_metal"), FK.curve([[0.0, 0.0, Color(0.9, 0.68, 0.24, 1.0)], [0.036, 0.0], [0.039, 0.005], [0.037, 0.011], [0.03, 0.014], [0.0, 0.016]], 3), 36, 0.4))
		for sd: float in [-1.0, 1.0]:
			for side in 3:
				FK.sheet(s, 6 if side < 2 else 1, 4 if side < 2 else 16, func(i: int, j: int) -> Array:
					var back := side if side < 2 else i
					if side == 2:   # (the edge: down one side, along the end, up the other)
						i = mini(j, 6) if j < 11 else 16 - j
						j = clampi(j - 6, 0, 4)
					var f := i / 6.0
					var w := 0.027
					var x := (j / 4.0 - 0.5) * 2.0
					var y := -0.07 - 0.2 * f - (0.022 * (1.0 - absf(x)) * -1.0 if i == 6 else 0.0)   # (a notched end)
					return [Vector3(sd * (0.022 + 0.045 * f) + x * w, y, 0.012 + 0.006 * sin(f * 7.0 + sd) - 0.03 * f * f - 0.0016 * back), Color(blue.r, blue.g, blue.b, 0.5) * (0.9 + 0.1 * sin(f * 7.0 + sd)), Vector2(j / 4.0, f)], side != 1, 0.7 + 0.1 * sd + 0.03 * side))


# A whole stem of them as it is carried off the tree, stood on its cut end: eight hands winding up it, every finger curling up.
static func _stem(k: Dictionary, col: Color, ripe: float, seed: float) -> void:
	var pts := []
	var radii := []
	for i in 10:
		var f := i / 9.0
		pts.append(Vector3(0.012 * sin(f * 3.0), f * 0.93, 0.01 * sin(f * 4.0 + 1.0)))
		radii.append(lerpf(0.022, 0.028, f) * (1.0 + 0.05 * sin(i * 2.3)))
	var cols := []
	for i in 10:
		cols.append(Color(0.33, 0.27, 0.14, 0.1) if i in [0, 9] else Color(0.42, 0.5, 0.2, 0.15).lerp(Color(0.36, 0.34, 0.16, 0.1), 0.3 + 0.3 * sin(i * 2.1)))
	var stalk := FK.s(k, "x_moist")
	FK.sweep(stalk, pts, radii, cols, 18, seed)
	for e: Array in [[pts[9], 1.0], [pts[0], -1.0]]:   # (sawn across: pale, darker in the middle)
		var up: float = e[1]
		FK.sheet(stalk, 3, 18, func(i: int, j: int) -> Array:
			var a := TAU * (j % 18) / 18.0
			var r: float = (float(radii[9]) if up > 0.0 else float(radii[0])) * [1.0, 0.9, 0.5, 0.0][i]
			var c := Color(0.4, 0.33, 0.16, 0.1).lerp(Color(0.72, 0.68, 0.44, 0.1), [0.0, 1.0, 0.92, 0.7][i])
			return [(e[0] as Vector3) + Vector3(cos(a) * r, up * [0.0, 0.0035, 0.0045, 0.004][i], sin(a) * r), c, Vector2(j / 18.0, i / 3.0)], up > 0.0, seed + 0.31 * up)
	for t in 8:
		var f := t / 7.0
		tier(k, 0.065 + 0.095 * t, t * 2.45, 8 if t < 2 else 9, lerpf(0.16, 0.215, sin(f * PI * 0.6)), lerpf(0.0185, 0.0215, f), 0.032, col, ripe, seed + t * 0.11, "T%d" % (t / 2))


# A heap of coconuts, every kind there is; in front of it two halves of one, to clop together.
static func _pile(k: Dictionary) -> void:
	var nut := func(kind: int, sd: float) -> Callable:   # 0 green, 1 gold, 2 brown
		return func(q: Dictionary) -> void: husk(q, [GREEN_NUT, GOLD_NUT, BROWN_NUT][kind], 0.0 if kind == 2 else 1.0, sd, 20, 12)
	# [kind, where its middle is, its axis]
	for e: Array in [
			[0, Vector3(-0.2, 0.104, -0.1), Vector3(0.9, 0.25, -0.35)], [2, Vector3(0.05, 0.104, -0.16), Vector3(-0.9, 0.12, -0.2)],
			[1, Vector3(0.25, 0.108, -0.06), Vector3(0.3, 0.2, -0.95)], [2, Vector3(-0.13, 0.104, 0.13), Vector3(-0.55, 0.15, 0.8)],
			[0, Vector3(-0.07, 0.285, -0.08), Vector3(0.45, 0.4, 0.75)], [2, Vector3(0.135, 0.283, -0.1), Vector3(-0.25, 0.3, 0.9)]]:
		var ax := (e[2] as Vector3).normalized()
		var sd := ax.cross(Vector3.UP).normalized()
		var b := Basis(sd, ax, sd.cross(ax))
		FK.place(k, Transform3D(b, (e[1] as Vector3) - ax * NUT.y * 0.5), nut.call(e[0], CP._h((e[1] as Vector3).x * 31.0 + 3.0)))
	FK.place(k, Transform3D(Basis(Vector3.RIGHT, 0.75).rotated(Vector3.UP, 0.3), Vector3(0.045, 0.018, 0.085)), func(q: Dictionary) -> void: shelled(q, 0.066, 0.4, 28))
	var lie := Basis(Vector3(0.35, 0, 0.94).normalized(), 1.2)
	k["@Top"] = Transform3D(lie, Vector3(0.025, 0.452, -0.03) - lie.y * NUT.y * 0.5)
	FK.place(k, Transform3D.IDENTITY, func(q: Dictionary) -> void: husk(q, GOLD_NUT, 1.0, 0.77, 24, 14), "Top")
	for i in 2:
		k["@Half%d" % i] = _at(0.18 + 0.14 * i, 0.0622 if i == 0 else 0.055, 0.225 - 0.06 * i, 0.4 - i, 0.0 if i == 0 else 0.62)
		FK.place(k, Transform3D.IDENTITY, func(q: Dictionary) -> void: shell_half(q, 0.061, 0.3 + 0.41 * i, 30), "Half%d" % i)


# A slatted fruit crate, full: the fruit lies on a false floor a hand below the rim. Five of them are parts, for E to toss.
static func _crate(k: Dictionary) -> void:
	var w := 0.74
	var d := 0.5
	var h := 0.34
	var pine := Color(0.74, 0.56, 0.36)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_plank(k, Vector3(sx * (w * 0.5 - 0.034), h * 0.5, sz * (d * 0.5 - 0.034)), Vector3(0.036, h - 0.006, 0.036), pine.darkened(0.12), 1, 0.12 + 0.2 * sx + 0.1 * sz)
	for i in 3:
		var y := 0.056 + 0.112 * i
		for s: float in [-1.0, 1.0]:
			_plank(k, Vector3(0, y, s * (d * 0.5 - 0.008)), Vector3(w, 0.086, 0.015), pine * (0.95 + 0.05 * i), 0, 0.23 + 0.17 * i + 0.4 * s)
			_plank(k, Vector3(s * (w * 0.5 - 0.0085), y, 0), Vector3(0.015, 0.086, d - 0.034), pine * (1.02 - 0.05 * i), 2, 0.61 + 0.13 * i + 0.3 * s)
			for sx: float in [-1.0, 1.0]:   # a nail at each end of every slat
				for q: float in [-0.022, 0.022]:
					FK.into(FK.s(k, "x_iron"), Transform3D(Basis(), Vector3(sx * (w * 0.5 - 0.034), y + q, s * (d * 0.5 - 0.0004))), func(nail: SurfaceTool) -> void:
						FK.egg(nail, Vector3(0.0042, 0.0042, 0.0016), Color(0.32, 0.31, 0.32, 0.4), 4, 7, 0.2))
	for i in 5:
		_plank(k, Vector3(0, 0.016, (i - 2) * 0.09), Vector3(w - 0.05, 0.012, 0.076), pine.darkened(0.1), 0, 0.3 + 0.11 * i)
	# straw under the fruit
	var bed := 0.2
	FK.sheet(FK.s(k, "s_stalk"), 6, 8, func(i: int, j: int) -> Array:
		var x := (j / 8.0 - 0.5) * (w - 0.04)
		var z := (i / 6.0 - 0.5) * (d - 0.04)
		return [Vector3(x, bed + 0.012 * sin(x * 21.0 + z * 9.0) * sin(z * 17.0), z), Color(0.8, 0.66, 0.36, 1.0), Vector2(x, z)], true, 0.4)
	var st := FK.s(k, "s_stalk")
	for i in 70:
		var a := i * 2.39996
		var at := Vector3((CP._h(i * 3.1) - 0.5) * (w - 0.16), bed + 0.012 + 0.012 * CP._h(i * 7.7), (CP._h(i * 5.3) - 0.5) * (d - 0.12))
		var v := Vector3(cos(a), 0.12 * sin(i * 1.3), sin(a)) * 0.075
		var line := [at - v, at + Vector3(0, 0.012, 0), at + v]
		Street._along_uv(st, line, [0.0016, 0.0018, 0.0013], Color(0.86, 0.72, 0.42, 1.0).lerp(Color(0.68, 0.53, 0.28, 1.0), CP._h(i * 9.1)), 3, CP._h(i * 1.9), Vector3.UP, false)
	# the fruit
	FK.place(k, _at(-0.2, bed + 0.108, -0.095, 0.12), func(q: Dictionary) -> void: melon(q, 0.15, 0.108, 0.4, 26, 16))
	FK.place(k, Transform3D(Basis(Vector3(1, 0, 0.3).normalized(), -0.24), Vector3(0.09, bed + 0.005, -0.12)), func(q: Dictionary) -> void: pineapple(q, 0.062, 0.17, 0.3, 1), "F0")
	FK.place(k, Transform3D(Basis(Vector3(0.6, 0, 1).normalized(), -0.38), Vector3(0.235, bed + 0.004, -0.1)), func(q: Dictionary) -> void: pineapple(q, 0.058, 0.155, 0.71, 1))
	FK.place(k, _at(-0.235, bed + 0.004, 0.135, 0.35, -0.1), func(q: Dictionary) -> void: hand(q, 6, YELLOW, 0.9, 0.1, 9, 10), "F1")
	FK.place(k, _at(-0.115, bed + 0.085, 0.05, -0.5, 0.05, 0.1), func(q: Dictionary) -> void: hand(q, 5, UNRIPE, 0.1, 0.45, 9, 10), "F2")
	FK.place(k, Transform3D(Basis(Vector3.BACK, 1.25).rotated(Vector3.UP, 0.25), Vector3(0.112, bed + 0.115, 0.075)), func(q: Dictionary) -> void: husk(q, GREEN_NUT, 1.0, 0.27, 20, 12), "F3")
	FK.place(k, _at(-0.045, bed + 0.012, 0.0, 0.3), func(q: Dictionary) -> void: husk(q, BROWN_NUT, 0.0, 0.52, 18, 10))
	var i := 0
	for e: Array in [[0.12, 0.04, 0.17, 0.5], [0.23, 0.04, 0.17, -0.7], [0.29, 0.042, 0.06, 1.2], [0.185, 0.085, 0.165, 2.2], [0.3, 0.09, 0.13, 0.1]]:
		FK.place(k, _at(e[0], bed + float(e[1]), e[2], e[3], 0.15 * sin(i * 2.0)), func(q: Dictionary) -> void: mango(q, 0.13 + 0.17 * i, 20, 12), "F4" if i == 3 else "")
		i += 1


# A turned wooden bowl, heaped. All the fruit is one part, so E can send it round like a merry-go-round.
static func _bowl(k: Dictionary) -> void:
	var wood := Color(0.55, 0.35, 0.2)
	var out := FK.curve([[0.0, 0.0], [0.088, 0.0], [0.096, 0.004], [0.096, 0.014], [0.12, 0.022], [0.17, 0.052], [0.207, 0.098], [0.222, 0.138], [0.2215, 0.1435], [0.216, 0.145], [0.2105, 0.142], [0.197, 0.1], [0.162, 0.058], [0.11, 0.034], [0.0, 0.03]], 3)
	var run := [0.0]
	for i in range(1, out.size()):
		run.append(float(run[i - 1]) + Vector2(out[i][0], out[i][1]).distance_to(Vector2(out[i - 1][0], out[i - 1][1])))
	FK.sheet(FK.s(k, "x_wood"), out.size() - 1, 64, func(i: int, j: int) -> Array:
		var a := TAU * (j % 64) / 64.0
		var r: float = out[i][0]
		var y: float = out[i][1]
		var rub := 1.0 - 0.8 * exp(-pow((y - 0.143) / 0.004, 2.0))
		return [Vector3(cos(a) * r, y, sin(a) * r), Color(wood.r, wood.g, wood.b, rub), Vector2(j / 64.0, 100.0 + float(run[i]))], true, 0.37)
	var put := func(xf: Transform3D, make: Callable) -> void: FK.place(k, xf, make, "Fruit")
	k["@Fruit"] = Vector3(0, 0.05, 0)
	put.call(Transform3D(Basis(Vector3(1, 0, 0.2).normalized(), -0.16), Vector3(0.012, 0.03, -0.055)), func(q: Dictionary) -> void: pineapple(q, 0.064, 0.175, 0.3, 1))
	put.call(_at(-0.085, 0.052, 0.085, -0.42, 0.05, 0.12), func(q: Dictionary) -> void: hand(q, 5, YELLOW, 0.85, 0.2, 10, 10))
	put.call(_at(0.128, 0.082, 0.02, 1.35, 0.1, 0.3), func(q: Dictionary) -> void: mango(q, 0.2, 24, 16))
	put.call(_at(0.062, 0.078, 0.112, -0.35, 0.3, 0.1), func(q: Dictionary) -> void: mango(q, 0.55, 24, 16))
	put.call(_at(0.103, 0.138, 0.075, 0.6, -0.2, 0.15), func(q: Dictionary) -> void: mango(q, 0.81, 24, 16))
	put.call(_at(-0.125, 0.115, -0.06, 0.5, 0.95, 0.5), func(q: Dictionary) -> void: shell_half(q, 0.06, 0.3, 28))
	put.call(_at(0.115, 0.102, -0.115, -0.75, -0.25), func(q: Dictionary) -> void: slice(q, 0.13, 1.2, 0.026, 0.62, 16))
	for e: Array in [[0.0, 0.052, 0.03], [-0.06, 0.05, -0.02], [0.07, 0.05, -0.05]]:   # (what they lie on, mostly out of sight)
		put.call(_at(e[0], e[1], e[2], e[0] * 20.0), func(q: Dictionary) -> void: mango(q, 0.33, 12, 8))
