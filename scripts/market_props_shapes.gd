# The shapes of the market's things you can be (market_props.gd): drawn with the pen of coffee_props_kit.gd, in meters, looking toward
# +z. Read when the first of them is built, not before.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const DG = preload("res://scripts/display_goods.gd")
const Coffee = preload("res://scripts/coffee_props_shapes.gd")

const BRIGHT := Color(0.88, 0.89, 0.91, 1.0)
const STEEL := Color(0.80, 0.81, 0.83, 0.35)
const BRASS := Color(0.86, 0.66, 0.30, 1.0)
const PINE := Color(0.76, 0.58, 0.38)
const WALNUT := Color(0.42, 0.25, 0.15)
const LEAF := Color(0.30, 0.50, 0.17)

# (the moves in market_props.gd read these)
const HOOK := Vector3(0, 0.955, 0.02)
const DIAL_AT := Vector3(0, -0.215, 0.0)     # (under the hook)
const TOSSED := 4                            # how many of a crate's fruit are juggled
const LOOP := [Vector3(-0.13, 0.283, 0.02), Vector3(-0.04, 0.297, -0.05), Vector3(0.05, 0.297, 0.03), Vector3(0.14, 0.283, -0.03)]
const SLICE_OUT := 0.042                      # how far out the slice stands
const TAIL_AT := Vector3(0.185, 0.004, 0.0)  # (from the middle of the fish)
const AXLE := Vector3(0, 0.085, -0.10)
const FLOWERS := 5


static func build(id: String, p) -> void:
	match id:
		"market_scale": _scale(p)
		"market_crate_oranges", "market_crate_peppers", "market_crate_corn", "market_crate_eggplants": _crate(p, id.trim_prefix("market_crate_"))
		"market_eggs": _eggs(p)
		"market_fish": _fish(p)
		"market_cheese": _cheese(p)
		"market_register": _register(p)
		"market_trolley": _trolley(p)
		"market_spices": _spices(p)
		"market_sunflowers": _sunflowers(p)


static func _lay(axis: Vector3, at: Vector3) -> Transform3D:
	return Coffee._lay(axis, at)


static func _rng(seed: int) -> RandomNumberGenerator:
	return Coffee._rng(seed)


# A leaf from `at` along dir, its face up, drooping by its own length times `droop`; seen from both sides.
static func leaf(p, at: Vector3, dir: Vector3, up: Vector3, len: float, wide: float, col: Color, droop := 0.3, rows := 5, cup := 0.25, tip := 0.75) -> void:
	var d := dir.normalized()
	var sd := d.cross(up).normalized()
	var un := sd.cross(d)
	var s: float = p.num()
	p.draw("x_leaf", Transform3D(), func(st: SurfaceTool) -> void: FK.sheet(st, rows, 4, func(i: int, j: int) -> Array:
		var v := float(i) / rows
		var x := j / 2.0 - 1.0
		var half := wide * 0.5 * pow(maxf(sin(PI * pow(v, tip)), 0.0), 0.8) + 0.0008
		return [at + d * len * (v - 0.25 * droop * v * v) + sd * x * half + un * (cup * half * x * x - droop * len * v * v), Color(col.lightened(0.10 * v), 0.25), Vector2(x, v)], false, s))


# ---------------------------------------------------------------- what is sold (each round its own middle, or on its foot)

static func orange(p, q: Transform3D, r: float, col: Color, lat := 9, lon := 14) -> void:
	p.egg("fx_peel", q, Vector3(r, r * 0.95, r), col, lat, lon, func(d: Vector3) -> float: return -0.05 * smoothstep(0.90, 1.0, absf(d.y)))
	p.draw("x_moist", q, func(st: SurfaceTool) -> void: FK.turn(st, [[r * 0.13, r * 0.885, Color(0.36, 0.44, 0.16, 0.1)], [r * 0.05, r * 0.955], [0.0, r * 0.965]], 5, 0.2))


static func lemon(p, q: Transform3D, r: float) -> void:
	p.egg("fx_peel", q, Vector3(r * 0.86, r * 1.12, r * 0.86), Color(0.94, 0.76, 0.12), 9, 12, func(d: Vector3) -> float: return 0.20 * smoothstep(0.90, 1.0, absf(d.y)) - 0.03 * smoothstep(0.7, 0.88, absf(d.y)))


static func pepper(p, q: Transform3D, r: float, col: Color, seed: float) -> void:
	p.draw("fx_waxy", q, func(st: SurfaceTool) -> void: FK.turn(st, [[0.0, -r * 1.02, col], [r * 0.34, -r * 1.12], [r * 0.66, -r * 0.92], [r * 0.90, -r * 0.35], [r * 1.0, r * 0.25], [r * 0.93, r * 0.72], [r * 0.62, r * 0.98], [r * 0.30, r * 0.90], [0.0, r * 0.76]], 20, seed,
			func(v: float, a: float) -> float: return 1.0 + (0.13 * cos(a * 4.0 + seed * 9.0) - 0.05) * (0.65 + 0.35 * absf(v - 0.5) * 2.0) + 0.04 * cos(a + seed * 20.0)))
	var tip := Vector3(0.18 * r * sin(seed * 20.0), r * 1.42, 0.16 * r)
	p.draw("x_moist", q, func(st: SurfaceTool) -> void:
		FK.turn(st, [[r * 0.30, r * 0.90, Color(0.27, 0.46, 0.16, 0.25)], [r * 0.16, r * 0.97], [r * 0.09, r * 1.04]], 10, 0.3, func(_v: float, a: float) -> float: return 1.0 + 0.16 * cos(a * 5.0))
		FK.sweep(st, [Vector3(0, r * 1.0, 0), Vector3(0.05 * r * sin(seed * 20.0), r * 1.22, 0.05 * r), tip], [r * 0.095, r * 0.08, r * 0.105], Color(0.32, 0.50, 0.18, 0.2), 7, 0.4))


static func eggplant(p, q: Transform3D, r: float, seed: float) -> void:   # (its stalk up, a little bent)
	var bend := 0.18 * sin(seed * 40.0)
	var pts := []
	var rs := []
	for i in 10:
		var u := i / 9.0
		pts.append(Vector3(bend * r * 6.0 * u * (1.0 - u), r * (-1.7 + 3.9 * u), 0))
		rs.append(r * [0.30, 0.74, 0.95, 1.0, 0.93, 0.80, 0.66, 0.56, 0.50, 0.42][i])
	p.draw("fx_waxy", q, func(st: SurfaceTool) -> void: FK.sweep(st, pts, rs, Color(0.22, 0.08, 0.26), 14, seed))
	var top: Vector3 = pts[9]
	p.draw("x_moist", q, func(st: SurfaceTool) -> void:
		FK.turn(st, [[r * 0.70, top.y - r * 0.92, Color(0.33, 0.45, 0.20, 0.15)], [r * 0.60, top.y - r * 0.5], [r * 0.50, top.y - r * 0.05], [r * 0.24, top.y + r * 0.14], [r * 0.13, top.y + r * 0.22]], 15, 0.3, Callable(),
				func(v: float, a: float) -> float: return r * 0.42 * (0.5 + 0.5 * cos(a * 5.0)) * (1.0 - smoothstep(0.0, 0.5, v)))
		FK.sweep(st, [top + Vector3(0, r * 0.1, 0), top + Vector3(0.06 * r, r * 0.46, 0), top + Vector3(0.2 * r, r * 0.78, 0.05 * r)], [r * 0.14, r * 0.12, r * 0.15], Color(0.38, 0.46, 0.22, 0.1), 7, 0.4))


static func cob(p, q: Transform3D, r: float, len: float, seed: float, open := true) -> void:   # (standing on its stalk, half out of its husk)
	p.draw("fx_corn", q, func(st: SurfaceTool) -> void: FK.turn(st, FK.curve([[r * 0.82, 0.0, Color(0.96, 0.78, 0.26)], [r, len * 0.18], [r * 0.97, len * 0.55], [r * 0.70, len * 0.88], [r * 0.24, len * 0.99], [0.0, len]], 2), 16, seed))
	p.draw("x_moist", q, func(st: SurfaceTool) -> void: FK.turn(st, [[0.0, -len * 0.20, Color(0.72, 0.74, 0.44, 0.1)], [r * 0.34, -len * 0.20], [r * 0.40, -len * 0.06], [r * 0.9, 0.0]], 10, 0.2))
	for i in 5:
		var a := TAU * (i + seed) / 5.0
		var d := Vector3(cos(a), 0, sin(a))
		var out := 0.62 if open and i % 2 == 0 else 0.10
		var tilt := q.basis * (Vector3.UP + d * out).normalized()
		leaf(p, q * (d * r * 0.55 + Vector3(0, -len * 0.10, 0)), tilt, q.basis * (d * 1.0 - Vector3.UP * out), len * (0.92 if out > 0.3 else 0.72), r * 1.7, Color(0.52, 0.66, 0.26), -0.10 if out < 0.3 else 0.35, 5, -0.55, 0.62)


# ---------------------------------------------------------------- a crate, and what is heaped in it

static func _crate(p, what: String) -> void:
	var w := 0.58
	var d := 0.40
	var h := 0.225
	for x: float in [-1.0, 1.0]:   # (corner posts, two slats to a side, three underneath)
		for z: float in [-1.0, 1.0]:
			p.board("x_stave", Vector3(x * (w * 0.5 - 0.026), h * 0.5 + 0.004, z * (d * 0.5 - 0.026)), Vector3(0.028, h - 0.004, 0.028), PINE.darkened(0.12), 0.003, 1)
	for z: float in [-1.0, 1.0]:
		for y: float in [0.058, 0.170]:
			p.board("x_stave", Vector3(0, y, z * (d * 0.5 - 0.0065)), Vector3(w, 0.096, 0.013), PINE.lightened(0.06 * p.num()).darkened(0.05), 0.0035)
	for x: float in [-1.0, 1.0]:
		for y: float in [0.058, 0.170]:
			p.board("x_stave", Vector3(x * (w * 0.5 - 0.0065), y, 0), Vector3(0.013, 0.096, d - 0.027), PINE.darkened(0.08 * p.num()), 0.0035)
		p.board("x_stave", Vector3(x * (w * 0.5 - 0.004), h + 0.010, 0), Vector3(0.034, 0.018, d + 0.004), PINE.lightened(0.03), 0.004)
	for z: float in [-0.13, 0.0, 0.13]:
		p.board("x_stave", Vector3(0, 0.012, z), Vector3(w - 0.03, 0.012, 0.115), PINE.darkened(0.16), 0.003)
	for x: float in [-1.0, 1.0]:   # (nails)
		for z: float in [-1.0, 1.0]:
			for y: float in [0.036, 0.080, 0.148, 0.192]:
				p.lathe("x_iron", _lay(Vector3(0, 0, z), Vector3(x * (w * 0.5 - 0.022), y, z * (d * 0.5 - 0.0005))), [[0.0042, 0.0, Color(0.34, 0.33, 0.33)], [0.0036, 0.0016], [0.0, 0.0022]], 6)
	p.card("crate_" + what, Vector3(0, 0.114, d * 0.5 + 0.0012), Vector2(0.385, 0.193), 0.7)
	p.board("shop_paper", Vector3(0, 0.114, d * 0.5 + 0.0003), Vector3(0.391, 0.199, 0.0012), Color(0.93, 0.89, 0.80), 0.0004)
	# shredded paper to lie on
	var rng := _rng(what.hash() % 1000)
	p.draw("x_straw", Vector3(0, 0.155, 0), func(st: SurfaceTool) -> void: FK.sheet(st, 10, 14, func(i: int, j: int) -> Array:
		var x := (j / 14.0 - 0.5) * (w - 0.03)
		var z := (i / 10.0 - 0.5) * (d - 0.03)
		return [Vector3(x, 0.007 * sin(x * 41.0 + z * 13.0) + 0.006 * sin(z * 57.0 - x * 9.0) + 0.010, z), Color(0.66, 0.54, 0.30), Vector2(x + 0.2 * z, z)], true, 0.3))
	for i in 30:
		var a := rng.randf() * TAU
		var c := Vector3(rng.randf_range(-0.23, 0.23), 0.168, rng.randf_range(-0.15, 0.15))
		var e := Vector3(cos(a), 0, sin(a)) * 0.045
		p.tube("x_straw", [c - e, c + Vector3(0, 0.014 + 0.012 * rng.randf(), 0), c + e], 0.0017, Color(0.86, 0.74, 0.46), 3)
	var lay := []   # [where, how it lies]
	match what:
		"oranges":
			for i in 5:
				for j in 3:
					lay.append(Vector3(-0.204 + i * 0.102 + rng.randf_range(-0.004, 0.004), 0.205, -0.112 + j * 0.112))
			for i in 4:
				for j in 2:
					if (i + j) % 4 != 1:
						lay.append(Vector3(-0.150 + i * 0.100, 0.271 if j == 0 else 0.268, -0.060 + j * 0.115))
			for v: Vector3 in lay:
				orange(p, Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-1.3, 1.3)) * Basis(Vector3.BACK, rng.randf_range(-1.0, 1.0)), v), 0.049, Color(0.93, 0.40, 0.03).lerp(Color(0.96, 0.49, 0.05), rng.randf()), 7, 11)
		"peppers":
			var cols := [Color(0.66, 0.05, 0.04), Color(0.90, 0.60, 0.05), Color(0.15, 0.37, 0.09), Color(0.86, 0.33, 0.03)]
			for i in 12:
				var v := Vector3(-0.215 + (i % 4) * 0.143, 0.205, -0.116 + (i / 4) * 0.116)
				pepper(p, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(0.5, 1.5)), v), 0.050, cols[(i * 5 + i / 4) % 4], rng.randf())
			for v: Vector3 in [Vector3(-0.18, 0.265, -0.06), Vector3(0.19, 0.262, 0.07)]:
				pepper(p, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, 1.1), v), 0.049, cols[rng.randi() % 4], rng.randf())
		"corn":
			for i in 9:
				cob(p, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)) * Basis(Vector3.RIGHT, PI * 0.5 - 0.06) * Basis(Vector3.UP, rng.randf() * TAU), Vector3(-0.228 + i * 0.057, 0.200 + 0.012 * (i % 2), -0.110)), 0.029, 0.245, rng.randf(), i % 3 == 0)
			for i in 4:
				cob(p, Transform3D(Basis(Vector3.UP, 0.10 * (i - 1.5)) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, rng.randf() * TAU), Vector3(-0.172 + i * 0.115, 0.250, -0.105)), 0.030, 0.240, rng.randf(), true)
		"eggplants":
			for i in 8:
				var s := 1.0 if i % 2 == 0 else -1.0
				eggplant(p, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.15, 0.15)) * Basis(Vector3.RIGHT, s * (PI * 0.5 - 0.05)) * Basis(Vector3.UP, rng.randf() * TAU), Vector3(-0.227 + i * 0.065, 0.200, -0.02 * s)), 0.046, rng.randf())
			for i in 3:
				eggplant(p, Transform3D(Basis(Vector3.UP, 0.3 * (i - 1) + 0.1) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, rng.randf() * TAU), Vector3(-0.150 + i * 0.150, 0.262, -0.02)), 0.045, rng.randf())
	# the ones on top, loose
	for i in TOSSED:
		p.on("Fruit%d" % i, LOOP[i] + Vector3(0, {"oranges": 0.028, "peppers": 0.0, "corn": 0.012, "eggplants": 0.018}[what], 0))
		match what:
			"oranges": orange(p, Transform3D(Basis(Vector3.RIGHT, 0.7 - 0.5 * i), Vector3.ZERO), 0.049, Color(0.95, 0.45, 0.04))
			"peppers": pepper(p, Transform3D(Basis(Vector3.UP, i * 1.7) * Basis(Vector3.RIGHT, 0.55), Vector3.ZERO), 0.050, [Color(0.66, 0.05, 0.04), Color(0.90, 0.60, 0.05), Color(0.66, 0.05, 0.04), Color(0.15, 0.37, 0.09)][i], i * 0.27 + 0.1)
			"corn": cob(p, Transform3D(Basis(Vector3.UP, 0.5 * i - 0.6) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.10).rotated(Vector3.UP, 0.5 * i - 0.6)), 0.029, 0.215, i * 0.23, true)
			"eggplants": eggplant(p, Transform3D(Basis(Vector3.UP, 0.7 * i) * Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 0.042, i * 0.31 + 0.05)
	p.on("")
	if what == "peppers":   # (hot ones)
		p.on("Smoke", Vector3(0, 0.30, 0), true)
		for i in 16:
			p.puff("fx_steam", Vector3(0.36 * (p.num() - 0.5), 0, 0.20 * (p.num() - 0.5)), 0.13 + 0.06 * p.num(), i / 16.0, Color(0.97, 0.90, 0.86, 0.45))
		p.on("")
	elif what == "corn":   # (a joke too many: it pops)
		p.on("Pop", Vector3.ZERO, true)
		for i in 34:
			popped(p, "fx_pop", Vector3(0.44 * (p.num() - 0.5), 0.225, 0.26 * (p.num() - 0.5)), 0.017 + 0.005 * p.num(), p.num())
		p.on("")


# A popped kernel, for what flies: four or five soft lobes and a bit of its hull.
static func popped(p, bucket: String, at: Vector3, r: float, seed: float) -> void:
	p.fly(bucket, at, seed, func(st: SurfaceTool) -> void: kernel(st, Transform3D(Basis(Vector3(0.6, 0.64, 0.48), seed * 40.0), Vector3.ZERO), r, seed))


static func kernel(st: SurfaceTool, xf: Transform3D, r: float, seed: float) -> void:
	FK.into(st, xf, func(t: SurfaceTool) -> void: FK.egg(t, Vector3.ONE * r, func(d: Vector3) -> Color:
		return Color(1.0, 0.97, 0.86).lerp(Color(0.95, 0.74, 0.34), smoothstep(-0.55, -0.95, d.y) * 0.9 + 0.25 * smoothstep(0.55, 0.9, sin(d.x * 7.0 + seed * 30.0) * cos(d.z * 6.0))), 5, 8, seed,
		func(d: Vector3) -> float: return 0.30 * sin(d.x * 5.0 + seed * 21.0) * cos(d.z * 5.0 + seed * 13.0) + 0.16 * sin(d.y * 7.0 + seed * 9.0)))


# ---------------------------------------------------------------- the hanging scale

static func _scale(p) -> void:
	var green := Color(0.15, 0.33, 0.24, 1.0)
	# a cast foot, and a post that bends over like a crane
	p.lathe("x_enamel", Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.86)), Vector3(0, 0, -0.03)), FK.curve([[0.0, 0.0, green], [0.205, 0.0, green, false, true], [0.212, 0.008], [0.205, 0.022], [0.150, 0.036], [0.060, 0.048], [0.0, 0.052]], 3), 40)
	p.hoop("x_steel", Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.86)), Vector3(0, 0.026, -0.03)), 0.190, 0.0032, BRASS, 40, 6)
	var post: Array = p.bend([Vector3(0, 0.03, -0.165), Vector3(0, 0.35, -0.170), Vector3(0, 0.72, -0.170), Vector3(0, 0.93, -0.150), Vector3(0, 1.012, -0.070), Vector3(0, 1.004, 0.012), Vector3(0, 0.985, 0.022)], 4)
	var rs := []
	for i in post.size():
		rs.append(lerpf(0.0165, 0.0105, float(i) / (post.size() - 1)))
	p.tube("x_enamel", post, rs, green, 12)
	p.lathe("x_enamel", Vector3(0, 0.026, -0.165), FK.curve([[0.044, 0.0, green], [0.040, 0.016], [0.024, 0.030], [0.020, 0.052], [0.0165, 0.056]], 2), 20)
	for y: float in [0.36, 0.70]:
		p.hoop("x_steel", Vector3(0, y, -0.170), 0.0155, 0.0042, BRASS, 18, 6)
	# a curl under the crane's neck, a leaf's end on it
	var curl := []
	for i in 13:
		var u := i / 12.0
		var a := -1.3 + u * 5.2
		var r := 0.052 * (1.0 - 0.72 * u)
		curl.append(Vector3(0, 0.845 + sin(a) * r, -0.098 - cos(a) * r))
	p.tube("x_enamel", curl, 0.0052, green, 7)
	p.hoop("x_steel", Transform3D(Basis(Vector3.BACK, PI * 0.5), HOOK + Vector3(0, 0.014, 0)), 0.0145, 0.0036, BRIGHT, 18, 6)
	# the dial, hung from the hook
	p.on("Dial", HOOK)
	p.tube("x_steel", [Vector3(0, 0.0, 0), Vector3(0, -0.085, 0)], 0.0052, BRIGHT, 8)
	var drum := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), DIAL_AT + Vector3(0, 0, -0.030))
	p.lathe("x_enamel", drum, FK.curve([[0.0, -0.004, green], [0.100, -0.002, green], [0.122, 0.010, green, false, true], [0.124, 0.048, green, false, true]], 2), 40)
	p.lathe("x_steel", drum, [[0.124, 0.046, BRASS], [0.130, 0.050], [0.130, 0.058], [0.122, 0.064], [0.114, 0.063], [0.113, 0.054]], 40)
	p.badge("dial", DIAL_AT + Vector3(0, 0, 0.0255), 0.1135, 0.4, 36)
	Coffee.halo(p, Transform3D(Basis(Vector3.RIGHT, 0.25), DIAL_AT + Vector3(0, 0.150, 0.0)), 0.040)
	p.lathe("x_steel", DIAL_AT + Vector3(0, -0.145, 0), [[0.0, 0.0, BRIGHT], [0.012, 0.0], [0.014, 0.006], [0.014, 0.022], [0.0, 0.024]], 14)
	p.on("Needle", Transform3D(Basis(Vector3.BACK, -0.50), HOOK + DIAL_AT + Vector3(0, 0, 0.0290)))
	p.plate("x_enamel", Transform3D(), PackedVector2Array([Vector2(-0.006, -0.028), Vector2(0.006, -0.028), Vector2(0.0035, 0.04), Vector2(0.007, 0.062), Vector2(0.0, 0.088), Vector2(-0.007, 0.062), Vector2(-0.0035, 0.04)]), 0.0018, Color(0.74, 0.12, 0.09), false)
	p.lathe("x_steel", _lay(Vector3.BACK, Vector3.ZERO), [[0.0125, -0.001, BRASS], [0.0125, 0.005], [0.0, 0.008]], 14)
	# the pan on its three chains, from a rod out of the dial
	p.on("Pan", HOOK + Vector3(0, -0.36, 0))
	p.tube("x_steel", [Vector3(0, 0.085, 0), Vector3(0, -0.018, 0)], 0.0045, BRIGHT, 8)
	p.hoop("x_steel", Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, -0.028, 0)), 0.011, 0.0032, BRIGHT, 16, 6)
	var y0 := -0.420
	for i in 3:
		var a := TAU * i / 3.0 + 0.52
		var foot := Vector3(cos(a) * 0.163, y0 + 0.056, sin(a) * 0.163)
		var top := Vector3(cos(a) * 0.006, -0.036, sin(a) * 0.006)
		for j in 13:   # (links, every other one turned)
			var c := top.lerp(foot, (j + 0.5) / 13.0)
			var along := (foot - top).normalized()
			var b := Basis(Quaternion(Vector3.UP, along)) * Basis(Vector3.UP, PI * 0.5 * (j % 2) + a)
			var pts := []
			for m in 9:
				var e := TAU * m / 8.0
				pts.append(c + b * Vector3(cos(e) * 0.0062, sin(e) * 0.0162, 0))
			p.tube("x_steel", pts, 0.0021, BRIGHT, 4, false)
	p.lathe("x_steel", Vector3(0, y0, 0), FK.curve([[0.0, 0.0, BRASS], [0.090, 0.003], [0.148, 0.026], [0.170, 0.056, BRASS, false, true]], 3) + [[0.173, 0.059, BRASS], [0.169, 0.061]] + FK.curve([[0.165, 0.056, BRASS], [0.144, 0.029], [0.088, 0.0065], [0.0, 0.0035]], 3), 40)
	pepper(p, Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(-0.055, y0 + 0.056, 0.045)), 0.046, Color(0.66, 0.05, 0.04), 0.3)
	orange(p, Transform3D(Basis(Vector3.BACK, 0.4), Vector3(0.060, y0 + 0.058, 0.030)), 0.047, Color(0.95, 0.45, 0.04))
	lemon(p, Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, 1.45), Vector3(0.0, y0 + 0.050, -0.070)), 0.040)
	orange(p, Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(-0.085, y0 + 0.066, -0.045)), 0.045, Color(0.93, 0.41, 0.03))
	p.on("")


# ---------------------------------------------------------------- the basket of eggs

static func _eggs(p) -> void:
	var cane := Color(0.70, 0.50, 0.28)
	# woven: rods in and out of uprights, course upon course
	p.disc("x_straw", Vector3(0, 0.012, 0), 0.170, cane.darkened(0.2), 24, false)
	var many := 9
	for c in many:
		var v := (c + 0.5) / many
		var big := lerpf(0.172, 0.226, sin(v * PI * 0.5))
		var y := 0.013 + v * 0.150
		p.draw("x_straw", Transform3D(), func(st: SurfaceTool) -> void: FK.sheet(st, 48, 5, func(i: int, j: int) -> Array:
			var a := TAU * (i % 48) / 48
			var b := TAU * (j % 5) / 5
			var weave := 0.0055 * (1.0 if c % 2 == 0 else -1.0) * cos(a * 12.0)
			return [Vector3(cos(a), 0, sin(a)) * (big + weave + cos(b) * 0.0072) + Vector3(0, y + sin(b) * 0.0098, 0), cane.lightened(0.07 * sin(c * 2.3)), Vector2(a * big, j * 0.009)], true, c * 0.107))
	for i in 24:
		var a := TAU * (i + 0.5) / 24.0
		p.tube("x_straw", [Vector3(cos(a) * 0.170, 0.006, sin(a) * 0.170), Vector3(cos(a) * 0.207, 0.075, sin(a) * 0.207), Vector3(cos(a) * 0.228, 0.168, sin(a) * 0.228)], 0.0052, cane.darkened(0.12), 5)
	for s in 2:   # (a rim of two strands twisted)
		var pts := []
		for i in 61:
			var a := TAU * (i % 60) / 60
			var b := a * 15.0 + PI * s
			pts.append(Vector3(cos(a), 0, sin(a)) * (0.231 + cos(b) * 0.0062) + Vector3(0, 0.174 + sin(b) * 0.0062, 0))
		p.tube("x_straw", pts, 0.0078, cane.lightened(0.04 * s), 6, false)
	for s in 2:   # (and the handle)
		var pts := []
		for i in 25:
			var u := i / 24.0
			var a := PI * u
			var b := u * 38.0 + PI * s
			var c := Vector3(cos(a) * 0.226, 0.150 + sin(a) * 0.262, 0)
			var out := Vector3(cos(a), sin(a), 0)
			pts.append(c + out * cos(b) * 0.0062 + Vector3(0, 0, sin(b) * 0.0062))
		p.tube("x_straw", pts, 0.0078, cane.lightened(0.04 * s), 6)
	# hay, and the eggs
	var rng := _rng(8)
	p.lathe("x_straw", Vector3.ZERO, [[0.216, 0.128, Color(0.84, 0.72, 0.40)], [0.150, 0.150], [0.070, 0.158], [0.0, 0.160]], 24, Color.WHITE, func(v: float, a: float) -> float: return 1.0 + 0.03 * sin(a * 9.0 + v * 4.0))
	for i in 46:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.06, 0.200)
		var b := a + rng.randf_range(0.8, 2.2)
		var c := Vector3(cos(a) * r, 0.150 + rng.randf() * 0.02, sin(a) * r)
		p.tube("x_straw", [c, c + Vector3(cos(b) * 0.03, 0.016, sin(b) * 0.03), c + Vector3(cos(b) * 0.062, 0.004, sin(b) * 0.062)], 0.0020, Color(0.90, 0.78, 0.44), 3)
	var cols := [Color(0.93, 0.80, 0.66, 0.5), Color(0.97, 0.94, 0.88, 0.0), Color(0.78, 0.56, 0.40, 0.7), Color(0.72, 0.84, 0.82, 0.35), Color(0.90, 0.74, 0.58, 0.2)]
	for i in 15:
		var a := i * 2.399963 + 0.6
		var r := 0.166 * sqrt((i + 0.9) / 15.0)
		if i < 2:
			continue
		var c: Color = Color(0.96, 0.76, 0.28, 0.0) if i == 7 else cols[(i * 3) % 5]
		p.egg("x_coin" if i == 7 else "fx_shell", Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(0.5, 1.5)), Vector3(cos(a) * r, 0.186 - 0.10 * r + 0.012 * (i % 2), sin(a) * r)), Vector3(0.0315, 0.042, 0.0315), c, 8, 11, _egg_shape)
	# the one in the middle isn't one to fry
	var mid := Vector3(0.0, 0.214, 0.012)
	p.on("Shell", mid)
	_shell(p, 0)
	p.on("Cap", mid)
	_shell(p, 1)
	p.on("Chick", mid + Vector3(0, -0.012, 0), true)
	var yellow := Color(0.99, 0.84, 0.32, 1.0)
	p.egg("x_yarn", Vector3.ZERO, Vector3(0.0285, 0.028, 0.0285), yellow, 9, 14)
	p.egg("x_yarn", Vector3(0, 0.036, 0.002), Vector3(0.0225, 0.0215, 0.0220), yellow, 9, 14)
	for s: float in [-1.0, 1.0]:
		p.egg("x_moist", Vector3(s * 0.0098, 0.0400, 0.0205), Vector3(0.0032, 0.0038, 0.0026), Color(0.06, 0.05, 0.05, 1.0), 6, 8)
		p.egg("x_yarn", Transform3D(Basis(Vector3.BACK, s * 0.5), Vector3(s * 0.0285, 0.004, 0.0)), Vector3(0.007, 0.0165, 0.0125), yellow.darkened(0.05), 6, 8)
	p.draw("x_moist", _lay(Vector3(0, -0.12, 1).normalized(), Vector3(0, 0.0350, 0.0205)), func(st: SurfaceTool) -> void: FK.turn(st, [[0.0052, 0.0, Color(0.97, 0.52, 0.12, 0.3)], [0.0036, 0.0055], [0.0, 0.0105]], 8, 0.1))
	p.on("")


static func _egg_shape(d: Vector3) -> float:   # (blunt at its foot, drawn out at its top)
	return -0.09 * d.y * (1.0 - d.y * d.y) * 2.0 - 0.05 * maxf(d.y, 0.0)


# The hatching egg's lower part, or its cap (1): broken along the same teeth, a little thickness to the shell.
static func _shell(p, cap: int) -> void:
	var col := Color(0.95, 0.88, 0.78, 0.35)
	var n := 22
	p.draw("fx_shell", Transform3D(), func(st: SurfaceTool) -> void:
		for side in 2:
			FK.sheet(st, 6, n, func(i: int, j: int) -> Array:
				var a := TAU * (j % n) / n
				var cut := 1.78 + (0.13 if (j % n) % 2 == 0 else -0.13) + 0.05 * sin(a * 3.0)   # (radians from its foot)
				var th := lerpf(cut, PI, i / 6.0) if cap == 1 else lerpf(0.0, cut, i / 6.0)
				var d := Vector3(cos(a) * sin(th), -cos(th), sin(a) * sin(th))
				var k := (1.0 + _egg_shape(d)) * (1.0 - 0.035 * side)
				return [d * Vector3(0.0385, 0.050, 0.0385) * k, col if side == 0 else Color(0.99, 0.97, 0.93, 0.0), Vector2(float(j) / n, i / 6.0)], side == 0, 0.35))


# ---------------------------------------------------------------- fish on ice

static func _fish(p) -> void:
	# a zinc tray on a wooden cradle
	for x: float in [-0.20, 0.20]:
		p.board("x_stave", Vector3(x, 0.026, 0), Vector3(0.045, 0.052, 0.40), WALNUT.lightened(0.1), 0.006)
	p.draw("x_ware_sheet", Vector3(0, 0.105, 0), func(st: SurfaceTool) -> void:
		var ring := func(w: float, d: float, y: float) -> Array:
			var out := []
			for c: Array in [[1, 1, 0.0], [-1, 1, PI * 0.5], [-1, -1, PI], [1, -1, PI * 1.5]]:
				for s in 5:
					var a: float = float(c[2]) + PI * 0.5 * s / 4.0
					out.append(Vector3(float(c[0]) * (w * 0.5 - 0.05) + cos(a) * 0.05, y, float(c[1]) * (d * 0.5 - 0.05) + sin(a) * 0.05))
			return out
		var rows := [ring.call(0.60, 0.38, -0.052), ring.call(0.655, 0.435, 0.050), ring.call(0.690, 0.470, 0.052), ring.call(0.692, 0.472, 0.044), ring.call(0.684, 0.464, 0.043), ring.call(0.646, 0.426, 0.042), ring.call(0.600, 0.380, -0.046)]   # (and down its inside)
		FK.sheet(st, 6, 20, func(i: int, j: int) -> Array:
			var v: Vector3 = rows[i][j % 20]
			return [v, Color(0.78, 0.80, 0.82, 0.7), Vector2(j * 0.09, i * 0.10)], true, 0.2)
		FK.grp(st, 0.3)
		for j in 20:
			FK.tri(st, [Vector3(0, -0.052, 0), Color(0.72, 0.74, 0.76, 1.0), Vector2.ZERO], [rows[0][j], Color(0.72, 0.74, 0.76, 1.0), Vector2(0.1, 0)], [rows[0][(j + 1) % 20], Color(0.72, 0.74, 0.76, 1.0), Vector2(0.1, 0.1)], Vector3.DOWN)
			FK.tri(st, [Vector3(0, -0.046, 0), Color(0.72, 0.74, 0.76, 1.0), Vector2.ZERO], [rows[6][j], Color(0.72, 0.74, 0.76, 1.0), Vector2(0.1, 0)], [rows[6][(j + 1) % 20], Color(0.72, 0.74, 0.76, 1.0), Vector2(0.1, 0.1)], Vector3.UP))
	for x: float in [-1.0, 1.0]:
		p.tube("x_steel", p.bend([Vector3(x * 0.340, 0.140, -0.06), Vector3(x * 0.372, 0.128, -0.045), Vector3(x * 0.372, 0.128, 0.045), Vector3(x * 0.340, 0.140, 0.06)], 3), 0.0055, BRIGHT, 8)
	# the ice: a white bed of it, and lumps
	var rng := _rng(17)
	p.draw("x_snow", Transform3D(), func(st: SurfaceTool) -> void: FK.sheet(st, 12, 18, func(i: int, j: int) -> Array:
		var x := (j / 18.0 - 0.5) * 0.625
		var z := (i / 12.0 - 0.5) * 0.405
		var e := maxf(absf(x) / 0.3125, absf(z) / 0.2025)
		return [Vector3(x * (1.0 - 0.02 * e), 0.150 + 0.020 * (1.0 - e * e) + 0.010 * sin(x * 71.0 + z * 33.0) * cos(z * 83.0 - x * 21.0), z), Color(0.90, 0.96, 1.0, 1.0), Vector2(x, z)], true, 0.3))
	for i in 44:
		var c := Vector3(rng.randf_range(-0.295, 0.295), 0.166 + rng.randf() * 0.010, rng.randf_range(-0.185, 0.185))
		p.block("x_glass" if i % 3 > 0 else "x_snow", Transform3D(Basis(Vector3(rng.randf() - 0.5, 1, rng.randf() - 0.5).normalized(), rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf()), c), Vector3(rng.randf_range(0.022, 0.036), rng.randf_range(0.016, 0.026), rng.randf_range(0.022, 0.034)), 0.004, Color(0.80, 0.90, 0.95, 0.30 if i % 3 > 0 else 1.0), 2)
	_one_fish(p, Transform3D(Basis(Vector3.UP, 0.10) * Basis(Vector3.RIGHT, 0.10), Vector3(0.010, 0.202, -0.110)), Color(0.20, 0.36, 0.44), 0.2, true)
	_one_fish(p, Transform3D(Basis(Vector3.UP, -0.06) * Basis(Vector3.RIGHT, 0.10), Vector3(-0.015, 0.202, 0.125)), Color(0.80, 0.34, 0.26), 0.7, true)
	var here := Transform3D(Basis(Vector3.UP, 0.04) * Basis(Vector3.RIGHT, 0.10), Vector3(0.005, 0.212, 0.008))
	p.on("Fish", here)
	_one_fish(p, Transform3D(), Color(0.24, 0.40, 0.34), 0.45, false)
	p.on("Tail", here * Transform3D(Basis(), TAIL_AT))
	_tail(p, Transform3D(), Color(0.24, 0.40, 0.34))
	p.on("")
	for e: Array in [[-0.22, 0.052, 0.4], [0.235, 0.075, -0.5], [0.225, -0.045, 1.2]]:   # (lemon, and parsley)
		DG.citrus(p.b("goods"), Transform3D(Basis(Vector3.UP, e[2]) * Basis(Vector3.RIGHT, 0.35), Vector3(e[0], 0.192, e[1])), 0.033, Color(0.99, 0.84, 0.22), 14)
	for i in 14:
		var a := rng.randf() * TAU
		leaf(p, Vector3(-0.255 + 0.03 * cos(a), 0.180, -0.03 + 0.04 * sin(a)), Vector3(cos(a), 1.0, sin(a)), Vector3(cos(a), -0.6, sin(a)), 0.045, 0.030, Color(0.22, 0.46, 0.15), 0.4, 3)
	# the sign on its stick
	p.tube("x_steel", [Vector3(0.235, 0.160, -0.165), Vector3(0.232, 0.315, -0.178)], 0.003, BRIGHT, 6)
	var tag := Transform3D(Basis(Vector3.UP, -0.12) * Basis(Vector3.RIGHT, -0.10), Vector3(0.225, 0.355, -0.172))
	p.board("x_lacquer", tag, Vector3(0.158, 0.092, 0.008), Color(0.95, 0.93, 0.86), 0.002)
	p.card("fresh", tag * Transform3D(Basis(), Vector3(0, 0, 0.0047)), Vector2(0.150, 0.085), 0.8)


# A fish 42 cm long lying on its side, its head toward -x, its middle at the origin, its back toward -z.
static func _one_fish(p, q: Transform3D, col: Color, seed: float, tailed: bool) -> void:
	var st := [[-0.205, 0.004, 0.004], [-0.195, 0.016, 0.012], [-0.170, 0.034, 0.022], [-0.135, 0.049, 0.030], [-0.090, 0.060, 0.035], [-0.030, 0.064, 0.036], [0.030, 0.057, 0.032], [0.090, 0.041, 0.024], [0.140, 0.025, 0.015], [0.175, 0.017, 0.009], [0.188, 0.016, 0.007]]
	var m := st.size() - 1
	p.draw("fx_scales", q, func(t: SurfaceTool) -> void: FK.sheet(t, m, 16, func(i: int, j: int) -> Array:
		var a := TAU * (j % 16) / 16   # (0 the side that is up, a quarter round the back)
		var x: float = st[i][0]
		var belly := 1.0 + 0.10 * maxf(-sin(a), 0.0) * smoothstep(0.1, -0.1, x)
		return [Vector3(x, cos(a) * float(st[i][2]), -sin(a) * float(st[i][1]) * belly), Color(col, 1.0 if i > 3 else (0.35 if i == 3 else 0.0)), Vector2(float(j) / 16, float(i) / m)], true, seed))
	p.draw("fx_scales", q, func(t: SurfaceTool) -> void:   # (the edge of its gill, both sides)
		for s: float in [1.0, -1.0]:
			FK.sheet(t, 8, 2, func(i: int, j: int) -> Array:
				var u := lerpf(-1.0, 1.0, i / 8.0)
				var zz := u * 0.043
				var top := 0.031 * sqrt(maxf(1.0 - pow(u * 0.86, 2.0), 0.0))
				return [Vector3(-0.128 + 0.018 * (1.0 - u * u) + 0.007 * j, s * (top + (0.0022 if j == 0 else (0.0018 if j == 1 else -0.002))), zz), Color(col.lerp(Color(0.8, 0.82, 0.84), 0.55), 0.0), Vector2(0, 0)], s > 0.0, seed))
	for s: float in [1.0, -1.0]:
		p.draw("x_moist", q * _lay(Vector3(0, s, 0), Vector3(-0.170, s * 0.0185, -0.010)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0095, 0.0, Color(0.92, 0.86, 0.62, 1.0)], [0.0085, 0.0028], [0.0052, 0.0036, Color(0.05, 0.05, 0.06, 1.0)], [0.0, 0.0040]], 12, 0.1))
	p.draw("x_moist", q, func(t: SurfaceTool) -> void: FK.sweep(t, [Vector3(-0.206, 0.0, 0.004), Vector3(-0.192, 0.0135, 0.010), Vector3(-0.176, 0.0195, 0.013)], [0.0016, 0.0016, 0.0010], Color(0.30, 0.12, 0.12, 0.5), 5, 0.1))
	# fins: a sail on its back, two under it, one laid on its flank
	for e: Array in [[[Vector2(-0.07, 0.056), Vector2(-0.045, 0.098), Vector2(0.0, 0.092), Vector2(0.055, 0.066), Vector2(0.075, 0.040)], -1.0], [[Vector2(-0.075, 0.060), Vector2(-0.055, 0.098), Vector2(-0.025, 0.062)], 1.0], [[Vector2(0.060, 0.046), Vector2(0.085, 0.072), Vector2(0.105, 0.032)], 1.0]]:
		var o := PackedVector2Array()
		for v: Vector2 in e[0]:
			o.append(Vector2(v.x, -v.y * float(e[1])))
		p.plate("fx_scales", q * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), o, 0.004, Color(col.lightened(0.12), 0.0))
	p.plate("fx_scales", q * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.18) * Basis(Vector3.BACK, 0.2), Vector3(-0.108, 0.0335, 0.018)), PackedVector2Array([Vector2(0, -0.008), Vector2(0.050, -0.022), Vector2(0.060, -0.004), Vector2(0.046, 0.012), Vector2(0, 0.008)]), 0.003, Color(col.lightened(0.25), 0.0))
	if tailed:
		_tail(p, q * Transform3D(Basis(), TAIL_AT), col)


static func _tail(p, q: Transform3D, col: Color) -> void:
	p.plate("fx_scales", q * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), PackedVector2Array([Vector2(-0.012, -0.014), Vector2(0.030, -0.040), Vector2(0.066, -0.068), Vector2(0.050, -0.022), Vector2(0.043, 0.0), Vector2(0.050, 0.022), Vector2(0.066, 0.068), Vector2(0.030, 0.040), Vector2(-0.012, 0.014)]), 0.0055, Color(col.lightened(0.10), 0.0))


# ---------------------------------------------------------------- the cheese

static func _cheese(p) -> void:
	p.lathe("x_wood", Vector3.ZERO, [[0.0, 0.0, PINE], [0.262, 0.0, PINE], [0.272, 0.010], [0.272, 0.024], [0.262, 0.032], [0.0, 0.032]], 40)
	p.board("x_stave", Vector3(-0.300, 0.016, 0), Vector3(0.10, 0.026, 0.075), PINE, 0.008)
	var from := 0.62            # (the wedge that comes out: from here, this wide)
	var wide := 0.86
	var y0 := 0.0325
	var R := 0.225
	var H := 0.150
	_wheel(p, Vector3(0, y0, 0), R, H, from + wide, TAU - wide, 30, 5)
	p.badge("holey", Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-0.075, y0 + H + 0.0012, -0.055)), 0.078, 0.8)
	p.on("Slice", Vector3(cos(from + wide * 0.5), 0, sin(from + wide * 0.5)) * SLICE_OUT + Vector3(0, y0, 0))
	_wheel(p, Vector3.ZERO, R, H, from + 0.004, wide - 0.008, 6, 9)
	# who lives in it
	p.on("Mouse", Transform3D(Basis(Vector3.UP, PI * 0.5 - (from + wide * 0.5)) * Basis().scaled(Vector3.ONE * 1.45), Vector3(cos(from + wide * 0.5), 0, sin(from + wide * 0.5)) * 0.088 + Vector3(0, y0, 0)), true)
	var fur := Color(0.62, 0.58, 0.56, 1.0)
	p.egg("x_yarn", Vector3(0, 0.030, -0.012), Vector3(0.026, 0.032, 0.032), fur, 8, 12)
	p.egg("x_yarn", Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(0, 0.066, 0.008)), Vector3(0.0225, 0.0205, 0.0275), fur, 9, 14, func(d: Vector3) -> float: return 0.14 * smoothstep(0.55, 1.0, d.z) - 0.14 * smoothstep(0.2, 0.8, d.z) * (1.0 - smoothstep(0.8, 1.0, d.z)))
	p.egg("x_moist", Vector3(0, 0.0625, 0.0385), Vector3(0.0042, 0.0036, 0.0034), Color(0.92, 0.50, 0.54, 0.7), 6, 8)
	for s: float in [-1.0, 1.0]:
		p.egg("x_moist", Vector3(s * 0.0105, 0.0735, 0.0275), Vector3(0.0036, 0.0042, 0.0030), Color(0.05, 0.04, 0.05, 1.0), 6, 8)
		var ear := Transform3D(Basis(Vector3.UP, s * 0.35) * Basis(Vector3.BACK, -s * 0.35), Vector3(s * 0.0205, 0.0905, -0.004))
		p.egg("x_yarn", ear, Vector3(0.0165, 0.0170, 0.0042), fur, 7, 12)
		p.egg("x_moist", ear * Transform3D(Basis(), Vector3(0, 0, 0.0026)), Vector3(0.0118, 0.0122, 0.0026), Color(0.93, 0.66, 0.66, 0.1), 6, 10)
		p.egg("x_yarn", Vector3(s * 0.0135, 0.034, 0.020), Vector3(0.0062, 0.0062, 0.0100), Color(0.93, 0.72, 0.70, 1.0), 6, 8)
		for w in 3:
			p.tube("x_moist", [Vector3(s * 0.008, 0.0625, 0.0350), Vector3(s * 0.034, 0.0645 + 0.006 * (w - 1), 0.0375)], 0.00045, Color(0.95, 0.94, 0.92, 0.2), 3, false)
	p.on("")
	# a knife with two points, lying ready
	var kn := Transform3D(Basis(Vector3.UP, 0.12), Vector3(-0.13, y0 + H + 0.006, 0.105))
	p.plate("x_steel", kn * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), PackedVector2Array([Vector2(0.0, -0.007), Vector2(0.125, -0.012), Vector2(0.152, -0.020), Vector2(0.146, -0.006), Vector2(0.156, 0.004), Vector2(0.125, 0.012), Vector2(0.0, 0.010)]), 0.0026, BRIGHT)
	p.lathe("x_wood", kn * _lay(Vector3.LEFT, Vector3(0.006, 0.0025, 0.0)), FK.curve([[0.0, 0.0, WALNUT], [0.0075, 0.0, WALNUT, false, true], [0.0085, 0.02], [0.0075, 0.05], [0.0100, 0.085], [0.0, 0.094]], 3), 12)


# Part of a wheel of cheese from angle a0 on, `wide` radians: its rind waxed red, its cut faces full of holes.
static func _wheel(p, at: Vector3, R: float, H: float, a0: float, wide: float, n: int, seed: int) -> void:
	var wax := Color(0.74, 0.13, 0.08, 1.0)
	var inside := Color(0.98, 0.80, 0.36, 1.0)
	var prof := [[0.0, 0.0], [R - 0.022, 0.0], [R - 0.006, 0.006], [R, 0.022], [R, H - 0.022], [R - 0.006, H - 0.006], [R - 0.022, H], [0.0, H]]
	p.draw("x_wax", at, func(st: SurfaceTool) -> void: FK.sheet(st, 7, n, func(i: int, j: int) -> Array:
		var a := a0 + wide * j / n
		return [Vector3(cos(a) * float(prof[i][0]), prof[i][1], sin(a) * float(prof[i][0])), wax, Vector2(float(j) / n, i / 7.0)], true, 0.2))
	var rng := _rng(seed)
	for f in 2:
		var a := a0 if f == 0 else a0 + wide
		var out := Vector3(sin(a), 0, -cos(a)) * (1.0 if f == 0 else -1.0)
		var along := Vector3(cos(a), 0, sin(a))
		p.draw("x_cheese", at, func(st: SurfaceTool) -> void:
			FK.grp(st, 0.2 + 0.3 * f)
			var pt := func(r: float, y: float, c: Color) -> Array: return [along * r + Vector3(0, y, 0), c, Vector2(r, y)]
			var o := [[0.0, 0.0], [R - 0.022, 0.0], [R, 0.022], [R, H - 0.022], [R - 0.022, H], [0.0, H]]
			for i in range(1, 5):
				FK.tri(st, pt.call(o[0][0], o[0][1], inside), pt.call(o[i][0], o[i][1], inside), pt.call(o[i + 1][0], o[i + 1][1], inside), out))
		p.draw("x_wax", at, func(st: SurfaceTool) -> void:   # (the wax's edge round the cut)
			FK.grp(st, 0.2)
			var o := [[0.0, 0.0], [R - 0.022, 0.0], [R - 0.006, 0.006], [R, 0.022], [R, H - 0.022], [R - 0.006, H - 0.006], [R - 0.022, H], [0.0, H]]
			for i in 7:
				var c := Vector2(R * 0.5, H * 0.5)
				var u := Vector2(o[i][0], o[i][1])
				var w := Vector2(o[i + 1][0], o[i + 1][1])
				var ui := u + Vector2(-0.0055 if u.x > 0.01 else 0.0, signf(c.y - u.y) * (0.0055 if absf(u.y - c.y) > H * 0.4 else 0.0))
				var wi := w + Vector2(-0.0055 if w.x > 0.01 else 0.0, signf(c.y - w.y) * (0.0055 if absf(w.y - c.y) > H * 0.4 else 0.0))
				var l := out * 0.0006
				FK.quad(st, [along * u.x + Vector3(0, u.y, 0) + l, wax, Vector2.ZERO], [along * w.x + Vector3(0, w.y, 0) + l, wax, Vector2.ZERO], [along * wi.x + Vector3(0, wi.y, 0) + l, wax, Vector2.ZERO], [along * ui.x + Vector3(0, ui.y, 0) + l, wax, Vector2.ZERO], out))
		for i in 7:   # (holes: a dark bowl with a lit lip)
			var c := along * lerpf(0.030, R - 0.040, (i + rng.randf() * 0.6) / 6.6) + Vector3(0, lerpf(0.030, H - 0.030, fposmod(i * 0.618 + 0.3 * f, 1.0)), 0)
			var r := rng.randf_range(0.009, 0.019)
			p.draw("x_cheese", Transform3D(Basis(Quaternion(Vector3.UP, out)), at + c + out * 0.0009), func(st: SurfaceTool) -> void: FK.turn(st, [[r, 0.0, inside.lightened(0.15)], [r * 0.90, 0.0003, Color(0.80, 0.56, 0.18, 1.0)], [r * 0.55, 0.0005, Color(0.58, 0.36, 0.10, 1.0)], [0.0, 0.0006, Color(0.46, 0.27, 0.07, 1.0)]], 14, 0.3))


# ---------------------------------------------------------------- the cash register

static func _register(p) -> void:
	var mint := Color(0.52, 0.72, 0.64, 1.0)
	p.board("x_stave", Vector3(0, 0.014, 0), Vector3(0.50, 0.028, 0.46), WALNUT, 0.008)
	# the drawer's case, an opening in its front
	p.draw("x_ware_enamel", Vector3(0, 0.083, 0), func(st: SurfaceTool) -> void: FK.casing(st, Vector3.ZERO, Vector3(0.47, 0.11, 0.43), 0.016, mint, Basis(), Vector2(0.41, 0.076), Vector2(0, 0), 2))
	p.block("x_plastic", Vector3(0, 0.083, 0.02), Vector3(0.408, 0.074, 0.36), 0.002, Color(0.10, 0.09, 0.08, 0.1), 2)
	# its body: a sloping bank of keys, a tall back with a window in it
	var side := [Vector2(-0.205, 0.0), Vector2(0.200, 0.0), Vector2(0.200, 0.045), Vector2(0.060, 0.150), Vector2(0.025, 0.300), Vector2(0.0, 0.335), Vector2(-0.160, 0.335), Vector2(-0.200, 0.300)]
	var o := PackedVector2Array(side)
	p.plate("x_ware_enamel", Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT), Vector3(0, 0.138, 0)) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), o, 0.425, mint)
	for x: float in [-1.0, 1.0]:   # (brass cheeks, a beading along them)
		var pts := []
		for v: Vector2 in side:
			pts.append(Vector3(x * 0.2145, 0.138 + v.y, v.x))
		pts.append(pts[0])
		p.tube("x_steel", pts, 0.0062, BRASS, 7, false)
	# whose it is, over the keys
	var brow := Transform3D(Basis(Vector3.RIGHT, -0.229), Vector3(0, 0.365, 0.0420))
	p.board("x_steel", brow, Vector3(0.250, 0.076, 0.006), BRASS, 0.002)
	p.card("maker", brow * Transform3D(Basis(), Vector3(0, 0, 0.0035)), Vector2(0.236, 0.064), 0.3)
	for v: Vector2 in [Vector2(0.317, 0.0535), Vector2(0.413, 0.0310)]:
		p.tube("x_steel", [Vector3(-0.206, v.x, v.y), Vector3(0.206, v.x, v.y)], 0.0030, BRASS, 6)
	# the keys, on the slope
	var a := Vector3(0, 0.138 + 0.045, 0.200)
	var b := Vector3(0, 0.138 + 0.150, 0.060)
	var up := (b - a).normalized()
	var out := Vector3(0, up.z, -up.y) * -1.0
	var face := Basis(Vector3.RIGHT, up, out)
	for r in 3:
		for c in 6:
			var special := c == 5
			var col := Color(0.72, 0.16, 0.13, 0.5) if special else (Color(0.95, 0.93, 0.86, 0.5) if (r + c) % 5 != 0 else Color(0.20, 0.20, 0.22, 0.5))
			var at := a + up * (0.030 + r * 0.050) + Vector3(-0.155 + c * 0.062, 0, 0)
			if r == 1 and c == 5:
				p.on("Key", Transform3D(face, at))
				_key(p, Transform3D(), Color(0.72, 0.16, 0.13, 0.5))
				p.on("")
			else:
				_key(p, Transform3D(face, at), col)
	# the window, and the price that jumps up in it
	p.board("x_steel", Vector3(0, 0.482, -0.085), Vector3(0.36, 0.020, 0.135), BRASS, 0.004)
	for x: float in [-0.170, 0.170]:
		p.board("x_steel", Vector3(x, 0.547, -0.085), Vector3(0.018, 0.112, 0.105), BRASS, 0.003)
	p.board("x_steel", Vector3(0, 0.600, -0.085), Vector3(0.358, 0.018, 0.105), BRASS, 0.004)
	p.plate("x_steel", Vector3(0, 0.628, -0.085), Coffee._arch(0.300, 0.052), 0.016, BRASS)
	Coffee.halo(p, Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(-0.060, 0.678, -0.085)), 0.024)
	for q: float in [-1.0, 1.0]:
		Coffee.horn(p, "x_enamel", Transform3D(Basis(), Vector3(0.060 + q * 0.014, 0.648, -0.085)), 0.040, q, Color(0.66, 0.10, 0.08, 1.0))
	p.board("x_plastic", Vector3(0, 0.545, -0.062), Vector3(0.324, 0.10, 0.006), Color(0.12, 0.11, 0.11, 0.1), 0.001)
	p.card("no_sale", Vector3(-0.078, 0.538, -0.052), Vector2(0.130, 0.078), 0.5)
	p.on("Price", Vector3(0.080, 0.538, -0.050))
	p.board("x_steel", Vector3(0, -0.055, -0.004), Vector3(0.006, 0.060, 0.002), BRASS, 0.0005)
	p.board("shop_paper", Vector3(0, 0, -0.0016), Vector3(0.134, 0.082, 0.002), Color(0.96, 0.94, 0.88), 0.0005)
	p.card("price", Vector3.ZERO, Vector2(0.130, 0.078), 0.5)
	p.on("")
	DG.pane(p.k, Vector3(0, 0.545, -0.0365), Vector3(0.161, 0, 0), Vector3(0, 0.046, 0))
	# the drawer
	p.on("Drawer", Vector3(0, 0.083, 0.0))
	p.board("x_lacquer", Vector3(0, 0, 0.2110), Vector3(0.400, 0.068, 0.014), Color(0.46, 0.66, 0.58), 0.004)
	p.card("souls", Vector3(0, 0.004, 0.2186), Vector2(0.215, 0.050), 0.4)
	for x: float in [-0.155, 0.155]:
		p.tube("x_steel", p.bend([Vector3(x - 0.022, 0.006, 0.217), Vector3(x - 0.014, -0.004, 0.234), Vector3(x + 0.014, -0.004, 0.234), Vector3(x + 0.022, 0.006, 0.217)], 3), 0.0038, BRASS, 7)
	p.board("x_stave", Vector3(0, -0.029, 0.110), Vector3(0.384, 0.006, 0.19), PINE, 0.001)
	for x: float in [-0.189, -0.095, 0.0, 0.095, 0.189]:
		p.board("x_stave", Vector3(x, -0.010, 0.110), Vector3(0.006, 0.038, 0.19), PINE.darkened(0.08), 0.001, 2)
	for i in 4:
		for j in 7:
			Coffee._coin(p, Transform3D(Basis(Vector3.UP, j * 1.3) * Basis(Vector3.RIGHT, 0.12 * sin(j * 5.0)), Vector3(-0.142 + i * 0.0947 + 0.018 * cos(j * 2.4), -0.022 + 0.0032 * (j % 4), 0.150 + 0.030 * sin(j * 2.4))), 0.018, [0, 2, 3, 0][i])
	p.on("")
	# the crank at its side
	p.lathe("x_steel", _lay(Vector3.RIGHT, Vector3(0.2125, 0.245, -0.03)), [[0.030, 0.0, BRASS], [0.030, 0.006], [0.022, 0.012], [0.012, 0.014], [0.012, 0.022], [0.0, 0.022]], 22)
	p.on("Crank", Vector3(0.234, 0.245, -0.03))
	p.lathe("x_steel", _lay(Vector3.RIGHT, Vector3.ZERO), [[0.0, 0.0, BRIGHT], [0.0125, 0.0], [0.0125, 0.014], [0.0, 0.016]], 14)
	p.tube("x_steel", [Vector3(0.007, 0.0, 0.0), Vector3(0.007, 0.045, 0.030), Vector3(0.009, 0.090, 0.040)], [0.0075, 0.0068, 0.0065], BRIGHT, 8)
	p.lathe("x_wood", _lay(Vector3.RIGHT, Vector3(0.010, 0.090, 0.040)), FK.curve([[0.0, 0.0, WALNUT], [0.0085, 0.0, WALNUT, false, true], [0.0130, 0.016], [0.0110, 0.034], [0.0, 0.040]], 3), 14)
	p.on("")


static func _key(p, q: Transform3D, col: Color) -> void:
	p.draw("x_steel", q, func(st: SurfaceTool) -> void: FK.turn(st, [[0.0048, -0.002, BRIGHT], [0.0048, 0.012]], 6, 0.1))
	p.draw("x_plastic", q, func(st: SurfaceTool) -> void: FK.turn(st, [[0.0, 0.010, col], [0.0195, 0.010], [0.0210, 0.013], [0.0200, 0.0185], [0.0165, 0.0190, col.darkened(0.06)], [0.0, 0.0172]], 14, 0.2))


# ---------------------------------------------------------------- the trolley

static func _trolley(p) -> void:
	# a frame of tube bent in one piece, its wheels behind, a stand in front
	for x: float in [-1.0, 1.0]:
		p.tube("x_steel", p.bend([Vector3(x * 0.150, 0.045, 0.165), Vector3(x * 0.150, 0.052, 0.0), Vector3(x * 0.150, 0.075, -0.105), Vector3(x * 0.150, 0.30, -0.155), Vector3(x * 0.150, 0.80, -0.215), Vector3(x * 0.145, 0.930, -0.250), Vector3(x * 0.110, 0.985, -0.285), Vector3(x * 0.070, 0.995, -0.292)], 4), 0.0095, BRIGHT, 9)
		p.tube("x_steel", [Vector3(x * 0.150, 0.046, 0.150), Vector3(x * 0.150, 0.010, 0.158)], 0.0085, BRIGHT, 8)
		p.lathe("x_ware_rubber", Vector3(x * 0.150, 0.0, 0.158), [[0.0, 0.0], [0.013, 0.0], [0.014, 0.004], [0.011, 0.022], [0.0, 0.022]], 12, Color(0.12, 0.12, 0.13))
	p.tube("x_ware_rubber", [Vector3(-0.082, 0.995, -0.292), Vector3(0.0, 0.997, -0.293), Vector3(0.082, 0.995, -0.292)], 0.0150, Color(0.70, 0.17, 0.14), 12)
	for e: Array in [[0.052, 0.045], [0.058, -0.045], [0.40, -0.168], [0.70, -0.204]]:
		p.tube("x_steel", [Vector3(-0.150, e[0], e[1]), Vector3(0.150, e[0], e[1])], 0.0065, BRIGHT, 7)
	p.tube("x_steel", [AXLE + Vector3(-0.190, 0, 0), AXLE + Vector3(0.190, 0, 0)], 0.007, BRIGHT, 8)
	# the bag: tartan of nobody's clan, a flap rolled back
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, 0.072, 0.012))
	var w := 0.150
	var d := 0.110
	var H := 0.50
	var ring := func(v: float, big: float) -> Array:
		var out := []
		for c: Array in [[1, 1, 0.0], [-1, 1, PI * 0.5], [-1, -1, PI], [1, -1, PI * 1.5]]:
			for s in 4:
				var a: float = float(c[2]) + PI * 0.5 * s / 3.0
				var bulge := 0.014 * sin(PI * v) * big
				out.append(Vector3(float(c[0]) * (w - 0.035) + cos(a) * (0.035 + bulge), v * H, float(c[1]) * (d - 0.035) + sin(a) * (0.035 + bulge)))
		return out
	p.draw("shop_print", lean, func(st: SurfaceTool) -> void:
		for side in 2:
			FK.sheet(st, 8, 16, func(i: int, j: int) -> Array:
				var r: Array = ring.call(i / 8.0, 1.0 - 0.05 * side)
				var q: Vector3 = r[j % 16] * Vector3(1.0 - 0.02 * side, 1.0, 1.0 - 0.02 * side)
				return [q + Vector3(0, 0.004 * sin(j * 1.9) * (i / 8.0), 0), Color(1, 1, 1, 1) if side == 0 else Color(0.6, 0.58, 0.55, 1), p.sheet_uv("plaid", [0.25, 0.17, 0.09, 0.02, 0.98, 0.91, 0.83, 0.75][j % 8], 0.02 + 0.96 * (i / 4.0 if i <= 4 else 2.0 - i / 4.0))], side == 0, 0.2)
		FK.grp(st, 0.3)
		var r0: Array = ring.call(0.0, 1.0)
		for j in 16:
			FK.tri(st, [Vector3.ZERO, Color(0.5, 0.5, 0.5, 1), p.sheet_uv("plaid", 0.5, 0.5)], [r0[j], Color(0.5, 0.5, 0.5, 1), p.sheet_uv("plaid", 0.52, 0.5)], [r0[(j + 1) % 16], Color(0.5, 0.5, 0.5, 1), p.sheet_uv("plaid", 0.52, 0.52)], Vector3.DOWN))
	p.draw("x_leather", lean, func(st: SurfaceTool) -> void:   # (its rim, bound in leather)
		var pts: Array = ring.call(1.0, 1.0)
		pts.append(pts[0])
		FK.sweep(st, pts, range(17).map(func(_i: int) -> float: return 0.0075), Color(0.40, 0.22, 0.13), 6, 0.3, Vector3.RIGHT, false))
	for x: float in [-0.075, 0.075]:
		p.block("x_leather", lean * Transform3D(Basis(), Vector3(x, 0.36, 0.126)), Vector3(0.024, 0.250, 0.006), 0.0028, Color(0.40, 0.22, 0.13), 2)
		p.hoop("x_steel", lean * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.300, 0.131)), 0.0150, 0.0030, BRASS, 14, 5)
	# the shopping
	var top := lean * Vector3(0, H - 0.01, 0)
	p.disc("shop_paper", lean * Transform3D(Basis(), Vector3(0, H - 0.10, 0)), 0.132, Color(0.30, 0.22, 0.16, 1.0), 16)
	p.on("Goods0", top + Vector3(-0.070, 0, -0.030))
	_baguette(p, Transform3D(Basis(Vector3.BACK, 0.20) * Basis(Vector3.RIGHT, -0.12), Vector3(0, -0.09, 0)), 0.46, 0.036)
	p.on("Goods1", top + Vector3(0.062, 0, -0.020))
	_leek(p, Transform3D(Basis(Vector3.BACK, -0.16) * Basis(Vector3.RIGHT, -0.05), Vector3(0, -0.10, 0)))
	p.on("Goods2", top + Vector3(-0.010, 0, 0.040))
	orange(p, Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(0.052, 0.018, 0.010)), 0.047, Color(0.95, 0.45, 0.04))
	lemon(p, Transform3D(Basis(Vector3.BACK, 1.1), Vector3(-0.055, 0.022, 0.016)), 0.040)
	pepper(p, Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0.0, 0.034, -0.010)), 0.045, Color(0.66, 0.05, 0.04), 0.6)
	# the wheels
	for x: float in [-1.0, 1.0]:
		p.on("Wheel%d" % (0 if x < 0.0 else 1), AXLE + Vector3(x * 0.186, 0, 0))
		var hub := _lay(Vector3.RIGHT, Vector3.ZERO)
		p.draw("x_ware_rubber", hub, func(st: SurfaceTool) -> void: FK.turn(st, [[0.066, -0.013, Color(0.13, 0.13, 0.14)], [0.080, -0.0125], [0.085, -0.006], [0.085, 0.006], [0.080, 0.0125], [0.066, 0.013], [0.0655, -0.013]], 28, 0.1))
		p.lathe("x_plastic", hub, [[0.0, -0.011, Color(0.90, 0.88, 0.82, 0.3)], [0.066, -0.009], [0.067, 0.009], [0.0, 0.011]], 24, Color(0.90, 0.88, 0.82, 0.3))
		p.lathe("x_steel", hub, [[0.0, -0.020, BRIGHT], [0.014, -0.018], [0.014, 0.018], [0.0, 0.020]], 14)
		for s in 5:
			var a := TAU * s / 5.0
			for f: float in [-1.0, 1.0]:
				p.lathe("x_plastic", _lay(Vector3(f, 0, 0), Vector3(f * 0.0098, cos(a) * 0.040, sin(a) * 0.040)), [[0.0125, 0.0, Color(0.18, 0.18, 0.20, 0.2)], [0.0, 0.0014]], 10)
	p.on("")


static func _baguette(p, q: Transform3D, len: float, r: float) -> void:
	var pts := []
	var rs := []
	for i in 13:
		var u := i / 12.0
		pts.append(Vector3(0.012 * sin(u * 3.0), len * u, 0))
		rs.append(r * pow(maxf(sin(PI * clampf(u * 0.96 + 0.02, 0.0, 1.0)), 0.0), 0.36))
	p.draw("x_bun", q, func(st: SurfaceTool) -> void:
		FK.sweep(st, pts, rs, Color(0.80, 0.52, 0.24, 1.0), 12, 0.4)
		for i in 5:   # (slashed)
			var y := len * (0.18 + i * 0.165)
			FK.into(st, Transform3D(Basis(Vector3.BACK, 0.65), Vector3(0.012 * sin(y / len * 3.0), y, r * 0.90)), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(0.010, 0.040, 0.0065), func(d: Vector3) -> Color: return Color(0.95, 0.80, 0.54, 0.3) if absf(d.x) < 0.75 else Color(0.62, 0.34, 0.13, 1.0), 6, 8, 0.2)))


static func _leek(p, q: Transform3D) -> void:
	p.draw("x_moist", q, func(st: SurfaceTool) -> void: FK.turn(st, [[0.0, -0.01, Color(0.93, 0.95, 0.86, 0.45)], [0.021, 0.0], [0.0215, 0.16, Color(0.90, 0.95, 0.78, 0.45)], [0.025, 0.24, Color(0.58, 0.74, 0.38, 0.35)], [0.031, 0.285, Color(0.36, 0.56, 0.24, 0.3)], [0.0, 0.29]], 14, 0.3))
	for i in 7:
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		leaf(p, q * (Vector3(0, 0.235, 0) + d * 0.017), q.basis * (Vector3.UP * 1.3 + d * (0.30 + 0.09 * i)), q.basis * (d - Vector3.UP * 0.4), 0.235 - 0.012 * i, 0.052, Color(0.27, 0.50, 0.22), 0.24, 5, -0.5, 0.5)


# ---------------------------------------------------------------- the spices

static func _spices(p) -> void:
	p.board("x_stave", Vector3(0, 0.020, 0), Vector3(0.66, 0.022, 0.25), PINE.darkened(0.1), 0.005)
	for z: float in [-0.121, 0.121]:
		p.board("x_stave", Vector3(0, 0.040, z), Vector3(0.68, 0.062, 0.016), PINE, 0.005)
	for x: float in [-0.334, 0.334]:
		p.board("x_stave", Vector3(x, 0.046, 0), Vector3(0.016, 0.074, 0.226), PINE, 0.005, 2)
	var cols := [Color(0.93, 0.66, 0.12, 0.05), Color(0.83, 0.34, 0.08, 0.05), Color(0.66, 0.10, 0.06, 0.05)]
	var brass := Color(0.13, 0.36, 0.44, 1.0)
	for i in 3:
		var x := -0.215 + i * 0.215
		p.lathe("x_glaze", Vector3(x, 0.031, 0), FK.curve([[0.0, 0.0, brass], [0.055, 0.0, brass, false, true], [0.058, 0.008], [0.070, 0.026], [0.094, 0.062], [0.099, 0.094, brass, false, true]], 3) + [[0.103, 0.097, brass], [0.099, 0.101], [0.094, 0.094], [0.088, 0.070]], 32, Color.WHITE, func(v: float, a: float) -> float: return 1.0 + 0.010 * cos(a * 16.0) * smoothstep(0.35, 0.5, v) * (1.0 - smoothstep(0.62, 0.72, v)))
		p.on("Heap%d" % i, Vector3(x, 0.122, 0))
		p.lathe("x_moist", Vector3.ZERO, FK.curve([[0.0935, -0.004, cols[i]], [0.084, 0.012], [0.050, 0.062], [0.020, 0.108], [0.006, 0.122], [0.0, 0.123]], 3), 28, Color.WHITE, func(v: float, a: float) -> float: return 1.0 + 0.022 * sin(a * 5.0 + v * 9.0 + i) + 0.012 * sin(a * 13.0 - v * 15.0))
		p.on("Puff%d" % i, Vector3(x, 0.215, 0), true)
		for j in 12:
			p.puff("fx_spice", Vector3(0.07 * (p.num() - 0.5), 0.02 * p.num(), 0.07 * (p.num() - 0.5)), 0.17 + 0.08 * p.num(), j / 12.0, Color(cols[i].lightened(0.18), 0.55))
		p.on("")
		var tag := Transform3D(Basis(Vector3.RIGHT, -0.16) * Basis(Vector3.BACK, [0.05, -0.04, 0.10][i]), Vector3(x, 0.058, 0.1335))
		p.board("shop_paper", tag, Vector3(0.120, 0.068, 0.003), Color(0.95, 0.90, 0.78), 0.0008)
		p.card("spice_%d" % i, tag * Transform3D(Basis(), Vector3(0, 0, 0.0020)), Vector2(0.114, 0.063))
	# a wooden scoop in the mildest
	p.on("Scoop", Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, -0.80), Vector3(-0.250, 0.190, 0.040)))
	p.egg("x_wood", Transform3D(Basis(), Vector3(0, 0, 0.0)), Vector3(0.021, 0.014, 0.030), PINE.darkened(0.15), 7, 12)
	p.draw("x_wood", _lay(Vector3(0, 0.12, -1).normalized() * -1.0, Vector3(0, 0.002, 0.024)), func(st: SurfaceTool) -> void: FK.turn(st, FK.curve([[0.0070, 0.0, PINE.darkened(0.15)], [0.0058, 0.04], [0.0078, 0.095], [0.0, 0.103]], 3), 10, 0.4))
	p.on("")


# ---------------------------------------------------------------- the sunflowers

static func _sunflowers(p) -> void:
	var zinc := Color(0.70, 0.73, 0.76, 0.4)
	p.lathe("x_ware_sheet", Vector3.ZERO, [[0.0, 0.006, zinc], [0.108, 0.006], [0.110, 0.0], [0.114, 0.0], [0.116, 0.010], [0.128, 0.098, Color(zinc, 1.0)], [0.132, 0.102], [0.132, 0.110], [0.130, 0.114], [0.142, 0.198, Color(zinc, 1.0)], [0.146, 0.202], [0.146, 0.210], [0.144, 0.214], [0.156, 0.292, zinc], [0.163, 0.297], [0.163, 0.303], [0.156, 0.306], [0.151, 0.300], [0.146, 0.262]], 40)
	p.disc("x_moist", Vector3(0, 0.262, 0), 0.148, Color(0.16, 0.12, 0.08, 0.6), 24)
	for x: float in [-1.0, 1.0]:
		p.board("x_ware_sheet", Vector3(x * 0.158, 0.262, 0), Vector3(0.014, 0.034, 0.038), Color(0.66, 0.69, 0.72), 0.003, 1)
		p.lathe("x_iron", _lay(Vector3(x, 0, 0), Vector3(x * 0.165, 0.262, 0)), [[0.008, 0.0, Color(0.40, 0.41, 0.43)], [0.007, 0.004], [0.0, 0.006]], 10)
	var hoop := []
	for i in 15:   # (its handle, hanging down behind)
		var a := PI * i / 14.0
		hoop.append(Vector3(cos(a) * 0.170, 0.262 - 0.128 * sin(a), -0.138 * sin(a) - 0.02 * sin(a) * sin(a)))
	p.tube("x_iron", hoop, 0.0042, Color(0.40, 0.41, 0.43), 7)
	p.card("sunny", Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.150, 0.170)), Vector2(0.140, 0.100))
	p.board("shop_paper", Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.150, 0.1685)), Vector3(0.144, 0.104, 0.002), Color(0.95, 0.90, 0.78), 0.0005)
	var at := [Vector3(0.0, 0.265, 0.030), Vector3(-0.075, 0.265, 0.020), Vector3(0.078, 0.265, 0.012), Vector3(-0.040, 0.265, -0.060), Vector3(0.050, 0.265, -0.062)]
	var tip := [Vector3(0.010, 0.395, 0.080), Vector3(-0.165, 0.320, 0.070), Vector3(0.170, 0.345, 0.050), Vector3(-0.085, 0.560, -0.030), Vector3(0.100, 0.600, -0.040)]
	for i in FLOWERS:
		p.on("Flower%d" % i, at[i])
		var t: Vector3 = tip[i]
		var stem: Array = p.bend([Vector3.ZERO, t * 0.45 + Vector3(0, 0.02, -0.01), t + Vector3(0, -0.02, -0.035), t], 3)
		p.tube("x_moist", stem, 0.0078, Color(0.40, 0.55, 0.20, 0.1), 7)
		for s in 2:
			var u := 0.40 + 0.26 * s
			var d := Vector3(cos(i * 2.1 + s * 2.7), 0.35, sin(i * 2.1 + s * 2.7))
			leaf(p, t * u + Vector3(0, 0.01, 0), d, Vector3(-d.x, 1.4, -d.z), 0.125, 0.088, LEAF, 0.45, 5, 0.2, 0.62)
		p.on("Head%d" % i, Transform3D(Basis(Vector3.UP, [0.05, -0.62, 0.60, -0.28, 0.30][i]) * Basis(Vector3.RIGHT, [0.10, -0.12, -0.05, -0.02, -0.16][i]), at[i] + t))
		_sunflower(p, [0.088, 0.078, 0.080, 0.084, 0.080][i], i)
	p.on("")


# A sunflower looking along +z, its face r across to where the petals start, the stalk's end behind it.
static func _sunflower(p, r: float, seed: int) -> void:
	var face := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.022))
	p.draw("fx_seeds", face, func(st: SurfaceTool) -> void: FK.disc(st, r * 0.62, 0.0, Color.WHITE, 24, true, 0.1, Callable(), 0.012))
	p.draw("x_moist", face, func(st: SurfaceTool) -> void: FK.turn(st, [[0.0, -0.030, LEAF.darkened(0.1)], [r * 0.34, -0.026], [r * 0.62, -0.012], [r * 0.64, 0.0]], 16, 0.2))
	for ring in 2:
		var n := 14
		for i in n:
			var a := TAU * (i + 0.5 * ring) / n + 0.05 * sin(i * 7.0 + seed)
			var d := Vector3(cos(a), sin(a), 0.10 - 0.16 * ring + 0.06 * sin(i * 3.0 + seed))
			leaf(p, Vector3(cos(a), sin(a), 0) * r * 0.54 + Vector3(0, 0, 0.018 - 0.006 * ring), d, Vector3(0, 0, 1), r * (0.92 + 0.08 * sin(i * 5.0)), r * 0.34, Color(0.99, 0.76, 0.10).lerp(Color(0.96, 0.60, 0.06), 0.55 * ring), 0.10, 4, 0.4, 0.62)
	for i in 9:
		var a := TAU * i / 9.0
		leaf(p, Vector3(cos(a), sin(a), 0) * r * 0.40 + Vector3(0, 0, 0.002), Vector3(cos(a), sin(a), -0.05), Vector3(0, 0, 1), r * 0.62, r * 0.30, LEAF, 0.1, 3, 0.3, 0.55)
