# The shapes of the coffee shop's things you can be (coffee_props.gd): drawn with the pen of coffee_props_kit.gd, in meters, looking
# toward +z. Read when the first of them is built, not before.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const DG = preload("res://scripts/display_goods.gd")
const Ware = preload("res://scripts/fine_ware.gd")

const STEEL := Color(0.80, 0.81, 0.83, 0.35)
const BRIGHT := Color(0.88, 0.89, 0.91, 1.0)
const BRASS := Color(0.86, 0.66, 0.30, 1.0)
const DARK := Color(0.13, 0.12, 0.12, 0.5)
const WALNUT := Color(0.42, 0.25, 0.15)
const OAK := Color(0.68, 0.47, 0.28)
const COFFEE := Color(0.23, 0.115, 0.055, 0.9)
const BEAN := Color(0.27, 0.145, 0.08)

# (the moves in coffee_props.gd read these)
const ESPRESSO_FALL := 0.105
const POUR_BY := Vector3(-0.055, 0.215, 0.0)
const POUR_FALL := 0.12
const DRIP_FALL := 0.115
const CUP_STEP := 0.099
const CUPS := 7
const SPOON_IN := Transform3D(Basis(Vector3(0.45, 0.88, 0.15), Vector3(-0.8903, 0.4553, 0.0), Vector3(-0.0683, -0.1335, 0.9884)), Vector3(0.064, 0.362, 0.021))   # (its bowl down in the foam)


static func build(id: String, p) -> void:
	match id:
		"coffee_espresso": _espresso(p)
		"coffee_grinder": _grinder(p)
		"coffee_pourover": _pourover(p)
		"coffee_pastry_dome": _pastry_dome(p)
		"coffee_tip_jar": _tip_jar(p)
		"coffee_menu_board": _menu_board(p)
		"coffee_syrups": _syrups(p)
		"coffee_cup_tower": _cup_tower(p)
		"coffee_beans": _beans(p)
		"coffee_latte": _latte(p)


static func _lay(axis: Vector3, at: Vector3) -> Transform3D:   # (a lathe's y along `axis`)
	if absf(axis.y) > 0.999:
		return Transform3D(Basis() if axis.y > 0.0 else Basis(Vector3.RIGHT, PI), at)
	return Transform3D(Basis(Quaternion(Vector3.UP, axis.normalized())), at)


# The inside of a glass wall, back down from its rim: every other point of its outside, a little in.
static func inside(wall: Array, t := 0.003) -> Array:
	var out := []
	for i in range(wall.size() - 1, -1, -2):
		out.append([maxf(float(wall[i][0]) - t, 0.0), float(wall[i][1]) + (0.0 if float(wall[i][0]) > 0.0 else t)])
	if float(out[-1][0]) > 0.0 and float(wall[0][0]) <= 0.0:
		out.append([0.0, float(wall[0][1]) + t])
	return out


# A cup standing on its foot: radius r at the rim, h high, with its ear toward `ear` radians round. Foam or nothing in it.
static func cup(p, q: Transform3D, r: float, h: float, col: Color, inner: Color, ear := 0.0, n := 24, bucket := "x_glaze", fine := 2) -> void:
	var rim := Color(col, 0.35)
	p.lathe(bucket, q, FK.curve([[0.0, 0.0, col], [r * 0.52, 0.0, col, false, true], [r * 0.55, h * 0.05, col], [r * 0.55, h * 0.11, col, false, true], [r * 0.80, h * 0.34], [r * 0.955, h * 0.7], [r, h * 0.985, rim]], fine)
			+ [[r * 0.985, h, rim], [r * 0.955, h * 0.99, Color(inner, 0.6)]] + FK.curve([[r * 0.92, h * 0.86, inner], [r * 0.76, h * 0.38], [r * 0.45, h * 0.16], [0.0, h * 0.13]], fine), n)
	var d := Vector3(cos(ear), 0, sin(ear))
	var pts: Array = p.bend([d * r * 0.9 + Vector3(0, h * 0.84, 0), d * r * 1.24 + Vector3(0, h * 0.86, 0), d * r * 1.42 + Vector3(0, h * 0.62, 0), d * r * 1.2 + Vector3(0, h * 0.36, 0), d * r * 0.78 + Vector3(0, h * 0.33, 0)], 2 + fine)
	for i in pts.size():
		pts[i] = q * (pts[i] as Vector3)
	p.tube(bucket, pts, r * 0.075 * q.basis.x.length(), Color(col, 0.8), 6 if fine == 1 else 8, false)


static func saucer(p, q: Transform3D, r: float, col: Color, band: Color, n := 28, bucket := "x_glaze") -> void:
	p.lathe(bucket, q, FK.curve([[0.0, 0.0, col], [r * 0.5, 0.0, col, false, true], [r * 0.53, r * 0.04], [r * 0.85, r * 0.115, col], [r, r * 0.165, Color(band, 0.4)]], 2) + [[r * 0.99, r * 0.18, Color(band, 0.5)], [r * 0.9, r * 0.15, band], [r * 0.88, r * 0.145, col]] + FK.curve([[r * 0.8, r * 0.125, col], [r * 0.52, r * 0.07], [r * 0.46, r * 0.06], [0.0, r * 0.06]], 2), n)


# A roasted bean, round the middle of what it is drawn into, r half its length.
static func bean(st: SurfaceTool, xf: Transform3D, r: float, col: Color, seed: float) -> void:
	FK.into(st, xf, func(t: SurfaceTool) -> void:
		FK.egg(t, Vector3(r * 0.72, r * 0.52, r), func(d: Vector3) -> Color: return Color(col.darkened(0.55 * smoothstep(0.3, 0.05, absf(d.x)) * smoothstep(0.2, 0.7, d.y)), 0.85), 5, 8, seed,
				func(d: Vector3) -> float: return -0.32 * smoothstep(0.28, 0.0, absf(d.x)) * smoothstep(0.1, 0.8, d.y) - (0.25 if d.y < -0.3 else 0.0)))


static func _bean_place(rng: RandomNumberGenerator, at: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.7, 0.7)) * Basis(Vector3.BACK, rng.randf_range(-0.7, 0.7)), at)


static func _rng(seed: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	return r


static func halo(p, at: Transform3D, r: float) -> void:
	p.hoop("x_coin", at, r, r * 0.13, Color(0.95, 0.76, 0.28, 0.0), 24, 8)


static func horn(p, bucket: String, at: Transform3D, len: float, q: float, col: Color) -> void:   # (q: which side it bends to)
	var pts := []
	var rs := []
	for i in 7:
		var u := i / 6.0
		pts.append(at * Vector3(q * len * 0.42 * sin(u * 2.3), len * u * (1.0 - 0.12 * u), 0))
		rs.append(maxf(len * 0.2 * (1.0 - u) * (1.0 - 0.25 * u), len * 0.012))
	p.tube(bucket, pts, rs, col, 8)


# ---------------------------------------------------------------- the espresso machine

static func _espresso(p) -> void:
	var red := Color(0.62, 0.10, 0.11, 1.0)
	for x: float in [-0.34, 0.34]:
		for z: float in [-0.19, 0.19]:
			p.lathe("x_ware_rubber", Vector3(x, 0, z), [[0.0, 0.0], [0.028, 0.0], [0.031, 0.006], [0.026, 0.034], [0.0, 0.034]], 14, Color(0.12, 0.12, 0.13))
	# the drip tray's box and its grid
	p.b("x_ware_sheet")
	p.draw("x_ware_sheet", Vector3(0, 0.075, 0.01), func(st: SurfaceTool) -> void: FK.casing(st, Vector3.ZERO, Vector3(0.80, 0.09, 0.50), 0.012, Color(0.78, 0.79, 0.81), Basis(), Vector2.ZERO, Vector2.ZERO, 2))
	p.block("x_plastic", Vector3(0, 0.1195, 0.115), Vector3(0.70, 0.006, 0.25), 0.002, Color(0.09, 0.09, 0.1, 0.4), 2)
	for i in 13:
		p.board("x_ware_sheet", Vector3(-0.324 + i * 0.054, 0.126, 0.115), Vector3(0.016, 0.009, 0.246), Color(0.82, 0.83, 0.85), 0.0025)
	for z: float in [-0.012, 0.242]:
		p.board("x_ware_sheet", Vector3(0, 0.126, z), Vector3(0.71, 0.013, 0.012), Color(0.84, 0.85, 0.87), 0.003)
	for x: float in [-0.355, 0.355]:
		p.board("x_ware_sheet", Vector3(x, 0.126, 0.115), Vector3(0.012, 0.013, 0.262), Color(0.84, 0.85, 0.87), 0.003)
	# its back, and the head over the tray
	p.draw("x_ware_sheet", Vector3(0, 0.25, -0.135), func(st: SurfaceTool) -> void: FK.casing(st, Vector3.ZERO, Vector3(0.70, 0.29, 0.20), 0.01, Color(0.74, 0.75, 0.77), Basis(), Vector2.ZERO, Vector2.ZERO, 2))
	p.draw("x_ware_enamel", Vector3(0, 0.455, -0.055), func(st: SurfaceTool) -> void: FK.casing(st, Vector3.ZERO, Vector3(0.80, 0.17, 0.37), 0.045, red, Basis(), Vector2.ZERO, Vector2.ZERO, 2))
	for y: float in [0.392, 0.518]:   # (two bright bands round it)
		p.draw("x_steel", Vector3(0, y, -0.055), func(st: SurfaceTool) -> void: FK.casing(st, Vector3.ZERO, Vector3(0.806, 0.011, 0.376), 0.0045, BRIGHT, Basis(), Vector2.ZERO, Vector2.ZERO, 1))
	# the gauge in the middle of its front
	p.lathe("x_steel", _lay(Vector3.BACK, Vector3(0, 0.455, 0.126)), [[0.066, 0.0, BRIGHT], [0.066, 0.012], [0.060, 0.019], [0.055, 0.018], [0.054, 0.0105]], 32)
	p.badge("gauge", Vector3(0, 0.455, 0.1375), 0.0545, 0.3)
	p.on("Needle", Transform3D(Basis(Vector3.BACK, 1.95), Vector3(0, 0.455, 0.1405)))
	p.plate("x_enamel", Transform3D(), PackedVector2Array([Vector2(-0.0045, -0.012), Vector2(0.0045, -0.012), Vector2(0.0012, 0.038), Vector2(-0.0012, 0.038)]), 0.0016, Color(0.75, 0.12, 0.10), false)
	p.lathe("x_steel", _lay(Vector3.BACK, Vector3(0, 0, -0.001)), [[0.008, 0.0, BRIGHT], [0.008, 0.004], [0.0, 0.0055]], 12)
	p.on("")
	# two groups under the head, each with its handle in
	for x: float in [-0.215, 0.215]:
		p.lathe("x_steel", Vector3(x, 0, 0.075), [[0.0, 0.302, STEEL], [0.047, 0.302, STEEL], [0.050, 0.308, BRIGHT], [0.050, 0.338], [0.044, 0.345], [0.044, 0.385]], 24)
		p.lathe("x_steel", Vector3(x, 0, 0.075), [[0.0, 0.272, BRIGHT], [0.030, 0.272], [0.042, 0.282], [0.043, 0.300], [0.0, 0.3005]], 24)
		var tip: Array = [Vector3(x, 0.290, 0.112), Vector3(x, 0.286, 0.142), Vector3(x, 0.279, 0.162)]
		p.tube("x_steel", tip, [0.010, 0.009, 0.010], BRIGHT, 10)
		p.lathe("x_wood", _lay(Vector3(0, -0.22, 1).normalized(), Vector3(x, 0.279, 0.160)), FK.curve([[0.0, 0.0, WALNUT], [0.0125, 0.0, WALNUT, false, true], [0.0145, 0.02], [0.0125, 0.055], [0.0175, 0.098], [0.010, 0.118], [0.0, 0.121]], 3), 14)
		for s: float in [-1.0, 1.0]:   # (its two spouts)
			p.tube("x_steel", [Vector3(x, 0.274, 0.075), Vector3(x + s * 0.010, 0.264, 0.075), Vector3(x + s * 0.017, 0.250, 0.075)], [0.007, 0.0065, 0.006], BRIGHT, 8)
	# the lever over the left one: its column, and the arm that comes down
	for x: float in [-0.215, 0.215]:
		p.lathe("x_steel", Vector3(x, 0, 0.075), [[0.036, 0.532, BRIGHT], [0.036, 0.545], [0.027, 0.553], [0.027, 0.622], [0.030, 0.627], [0.024, 0.646], [0.0, 0.650]], 22)
	for i in 2:
		var arm := Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(-0.215 if i == 0 else 0.215, 0.634, 0.075))
		if i == 0:
			p.on("Lever", arm)
			arm = Transform3D()
		p.tube("x_steel", [arm * Vector3(0.024, 0, 0), arm * Vector3(-0.024, 0, 0)], 0.013, BRIGHT, 12)
		p.tube("x_steel", [arm * Vector3(0, 0, 0), arm * Vector3(0, 0.06, 0.012), arm * Vector3(0, 0.125, 0.012)], [0.0085, 0.0075, 0.007], BRIGHT, 10)
		p.lathe("x_wood", arm * Transform3D(Basis(), Vector3(0, 0.118, 0.012)), FK.curve([[0.0, 0.0, WALNUT], [0.010, 0.0, WALNUT, false, true], [0.0125, 0.012], [0.0135, 0.04], [0.0195, 0.066], [0.012, 0.087], [0.0, 0.09]], 3), 14)
		p.on("")
	# the rail on its roof with the cups to warm, and the sign
	for x: float in [-0.36, 0.36]:
		for z: float in [-0.21, 0.02]:
			p.tube("x_steel", [Vector3(x, 0.535, z), Vector3(x, 0.590, z)], 0.0055, BRASS, 8)
	var rail := [Vector3(0.36, 0.588, 0.02), Vector3(0.36, 0.588, -0.21), Vector3(-0.36, 0.588, -0.21), Vector3(-0.36, 0.588, 0.02)]
	for i in 3:
		p.tube("x_steel", [rail[i], rail[i + 1]], 0.0055, BRASS, 8)
	var cups := [Color(0.93, 0.90, 0.83, 1.0), Color(0.24, 0.42, 0.46, 1.0), Color(0.90, 0.66, 0.30, 1.0), Color(0.93, 0.90, 0.83, 1.0)]
	for i in 4:
		var x: float = [-0.285, -0.10, 0.075, 0.275][i]
		var down := Transform3D(Basis(Vector3.RIGHT, PI), Vector3(x, 0.612, -0.115 - 0.012 * (i % 2)))
		cup(p, down, 0.050, 0.066, cups[i], Color(0.93, 0.90, 0.84, 1.0), 0.8 + i * 1.9, 16, "x_glaze", 1)
	p.plate("x_enamel", Vector3(0, 0.601, 0.052), _arch(0.300, 0.120), 0.012, Color(0.93, 0.80, 0.50, 1.0))
	p.card("wake", Vector3(0, 0.595, 0.0586), Vector2(0.272, 0.0925), 0.35)
	halo(p, Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(-0.092, 0.700, 0.052)), 0.030)
	p.tube("x_steel", [Vector3(-0.092, 0.65, 0.050), Vector3(-0.092, 0.690, 0.034)], 0.0025, BRASS, 6)
	for q: float in [-1.0, 1.0]:
		horn(p, "x_enamel", Transform3D(Basis(), Vector3(0.092 + q * 0.018, 0.648, 0.052)), 0.052, q, Color(0.55, 0.08, 0.08, 1.0))
	# the steam wand and the jug it froths in
	p.tube("x_steel", p.bend([Vector3(0.345, 0.375, 0.11), Vector3(0.347, 0.32, 0.128), Vector3(0.335, 0.26, 0.135), Vector3(0.322, 0.190, 0.140)], 4), 0.0065, BRIGHT, 8)
	p.tube("x_ware_rubber", [Vector3(0.345, 0.312, 0.1295), Vector3(0.3385, 0.275, 0.1345)], 0.0098, Color(0.12, 0.12, 0.13), 8)
	p.lathe("x_plastic", _lay(Vector3.RIGHT, Vector3(0.400, 0.455, 0.05)), [[0.012, 0.0, BRIGHT], [0.012, 0.012, DARK], [0.030, 0.013], [0.032, 0.02], [0.030, 0.036], [0.0, 0.039]], 20, DARK, func(v: float, a: float) -> float: return 1.0 - 0.09 * smoothstep(0.5, 1.0, cos(a * 7.0)) * (1.0 if v > 0.25 else 0.0))
	p.on("Jug", Vector3(0.318, 0.1305, 0.148))
	p.lathe("x_steel", Vector3.ZERO, FK.curve([[0.0, 0.0, STEEL], [0.043, 0.0, STEEL, false, true], [0.046, 0.005], [0.046, 0.02], [0.034, 0.075], [0.037, 0.096, BRIGHT, false, true]], 3) + [[0.0348, 0.0965], [0.032, 0.076, STEEL]], 24, STEEL, func(v: float, a: float) -> float: return 1.0 + 0.30 * smoothstep(0.62, 0.95, v) * exp(-pow(wrapf(a - PI, -PI, PI) * 2.6, 2.0)))
	p.disc("x_moist", Vector3(0, 0.082, 0), 0.0335, Color(0.98, 0.96, 0.91, 0.3), 18, true, 0.004)
	p.tube("x_steel", p.bend([Vector3(0.036, 0.086, 0), Vector3(0.066, 0.083, 0), Vector3(0.072, 0.055, 0), Vector3(0.062, 0.027, 0), Vector3(0.045, 0.025, 0)], 4), 0.0045, BRIGHT, 8)
	# the cup under the left group, the coffee that runs, what is in it, and steam
	p.on("")
	cup(p, Transform3D(Basis(), Vector3(-0.215, 0.1305, 0.078)), 0.050, 0.062, Color(0.93, 0.90, 0.83, 1.0), Color(0.95, 0.93, 0.88, 1.0), 0.7, 20, "x_glaze", 1)
	p.on("Brew", Vector3(-0.215, 0.1305 + 0.047, 0.078), true)
	p.disc("x_moist", Vector3.ZERO, 0.0430, Color(0.46, 0.24, 0.10, 0.9), 18)
	p.on("Stream", Vector3(-0.215, 0.250, 0.075), true)
	for s: float in [-1.0, 1.0]:
		p.lathe("x_moist", Vector3(s * 0.017, 0, 0), [[0.0, -ESPRESSO_FALL, COFFEE], [0.0024, -ESPRESSO_FALL], [0.0022, -0.05], [0.0036, 0.0], [0.0, 0.001]], 8)
	p.on("Steam", Vector3(0.318, 0.23, 0.148), true)
	for i in 14:
		p.puff("fx_steam", Vector3(0, 0, 0), 0.10 + 0.05 * p.num(), i / 14.0, Color(0.97, 0.98, 1.0, 0.55))
	p.on("")
	for i in 3:
		p.puff("fx_wisp", Vector3(0.318, 0.232, 0.148), 0.075, i / 3.0, Color(0.97, 0.98, 1.0, 0.20))


# A signboard's outline w wide and h high, its top rising to an arch, its middle at 0.
static func _arch(w: float, h: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(-w * 0.5, -h * 0.5), Vector2(w * 0.5, -h * 0.5), Vector2(w * 0.5, h * 0.36)])
	for i in 9:
		var u := i / 8.0
		out.append(Vector2(lerpf(w * 0.5 - 0.016, -w * 0.5 + 0.016, u), h * 0.36 + h * 0.10 + h * 0.10 * sin(PI * u)))
	out.append(Vector2(-w * 0.5, h * 0.36))
	return out


# ---------------------------------------------------------------- the grinder

static func _grinder(p) -> void:
	var green := Color(0.17, 0.36, 0.34, 1.0)
	p.board("x_stave", Vector3(0, 0.0175, 0), Vector3(0.36, 0.035, 0.32), WALNUT, 0.008)
	# the box: four dovetailed sides, an opening for the drawer in front
	for x: float in [-0.146, 0.146]:
		p.board("x_stave", Vector3(x, 0.147, 0), Vector3(0.024, 0.224, 0.27), WALNUT.lightened(0.06), 0.004, 2)
	p.board("x_stave", Vector3(0, 0.147, -0.123), Vector3(0.268, 0.224, 0.022), WALNUT.lightened(0.04), 0.004, 0)
	p.board("x_stave", Vector3(0, 0.215, 0.123), Vector3(0.268, 0.088, 0.022), WALNUT.lightened(0.04), 0.004, 0)
	p.board("x_stave", Vector3(0, 0.0445, 0.123), Vector3(0.268, 0.019, 0.022), WALNUT, 0.003, 0)
	p.board("x_stave", Vector3(0, 0.27, 0), Vector3(0.348, 0.024, 0.308), WALNUT, 0.007)
	p.card("daily", Vector3(0, 0.215, 0.1346), Vector2(0.172, 0.069), 0.4)
	for x: float in [-0.095, 0.095]:
		p.lathe("x_steel", _lay(Vector3.BACK, Vector3(x, 0.215, 0.134)), [[0.006, 0.0, BRASS], [0.005, 0.003], [0.0, 0.0038]], 10)
	# the drawer, with what was ground in it
	p.on("Drawer", Vector3(0, 0.112, 0.0))
	p.board("x_stave", Vector3(0, 0, 0.126), Vector3(0.262, 0.108, 0.02), OAK, 0.005, 0)
	p.lathe("x_steel", _lay(Vector3.BACK, Vector3(0, 0, 0.136)), FK.curve([[0.009, 0.0, BRASS], [0.007, 0.010], [0.0175, 0.022], [0.0135, 0.031], [0.0, 0.033]], 3), 18)
	for x: float in [-0.118, 0.118]:
		p.board("x_stave", Vector3(x, -0.004, 0.0), Vector3(0.012, 0.082, 0.232), OAK.darkened(0.1), 0.002)
	p.board("x_stave", Vector3(0, -0.041, 0.0), Vector3(0.226, 0.010, 0.232), OAK.darkened(0.12), 0.002)
	p.draw("x_moist", Vector3(0, -0.012, 0.012), func(st: SurfaceTool) -> void: FK.sheet(st, 8, 8, func(i: int, j: int) -> Array:
		var a := (j / 8.0 - 0.5) * 0.222
		var c := (i / 8.0 - 0.5) * 0.205
		return [Vector3(a, 0.030 * exp(-(a * a + c * c) * 150.0) + 0.006 * sin(a * 61.0) * cos(c * 47.0), c), Color(0.25, 0.14, 0.085, 0.0), Vector2(a, c)], true, 0.3))
	p.on("")
	# the iron collar, the glass with the beans, the lid
	p.lathe("x_enamel", Vector3.ZERO, [[0.128, 0.282, green], [0.130, 0.290], [0.112, 0.304], [0.098, 0.318], [0.096, 0.334], [0.103, 0.338], [0.103, 0.350], [0.088, 0.352], [0.086, 0.330]], 32)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		p.lathe("x_steel", Vector3(cos(a) * 0.119, 0.291, sin(a) * 0.119), [[0.0075, 0.0, BRASS], [0.0068, 0.005], [0.0, 0.0065]], 8)
	var bowl := [[0.088, 0.344], [0.092, 0.370], [0.112, 0.420], [0.133, 0.470], [0.139, 0.520], [0.139, 0.545]]
	p.lathe("x_glass", Vector3.ZERO, FK.curve(bowl, 2), 32, Color(0.42, 0.50, 0.49, 0.0))
	var rng := _rng(11)
	p.lathe("x_moist", Vector3.ZERO, [[0.080, 0.349, BEAN.darkened(0.45)], [0.082, 0.372], [0.101, 0.422], [0.118, 0.468], [0.112, 0.482], [0.0, 0.488]], 20, Color(BEAN.darkened(0.45), 0.2))
	p.on("Beans")
	for i in 104:
		var y := 0.352 + 0.118 * sqrt(rng.randf())
		var r := _bowl(bowl, y) - 0.0125
		var a := i * 2.399963
		if i > 66:   # (and the ones on top)
			y = 0.488 + 0.007 * rng.randf()
			r = 0.108 * sqrt((i - 66) / 38.0)
		var at := Vector3(cos(a) * r, y, sin(a) * r)
		var xf := Transform3D(_bean_place(rng, at).basis if i > 66 else Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -PI * 0.5) * Basis(Vector3.UP, rng.randf() * TAU), Vector3.ZERO)
		var col := BEAN.lightened(0.05 * rng.randf()).darkened(0.18 * rng.randf())
		p.fly("fx_beans", at, rng.randf(), func(st: SurfaceTool) -> void: bean(st, xf, 0.0155, col, 0.0))
	p.on("")
	p.lathe("x_enamel", Vector3.ZERO, FK.curve([[0.130, 0.540, green], [0.146, 0.542, green, false, true], [0.147, 0.556], [0.132, 0.568], [0.070, 0.590], [0.030, 0.599], [0.024, 0.612, green, false, true]], 2) + [[0.0, 0.613]], 32)
	p.hoop("x_steel", Vector3(0, 0.549, 0), 0.1465, 0.0035, BRASS, 32, 6)
	# the crank
	p.on("Crank", Vector3(0, 0.612, 0))
	p.lathe("x_steel", Vector3.ZERO, [[0.0165, 0.0, BRASS], [0.0165, 0.018], [0.011, 0.022], [0.011, 0.032], [0.0, 0.035]], 16)
	p.tube("x_steel", p.bend([Vector3(0.0, 0.014, 0), Vector3(0.06, 0.017, 0), Vector3(0.125, 0.036, 0), Vector3(0.165, 0.038, 0)], 3), [0.0085, 0.0085, 0.008, 0.008, 0.0075, 0.0075, 0.0075, 0.008, 0.009, 0.010], BRIGHT, 10)
	p.tube("x_steel", [Vector3(0.165, 0.034, 0), Vector3(0.165, 0.052, 0)], 0.0048, BRASS, 8)
	p.lathe("x_wood", Vector3(0.165, 0.044, 0), FK.curve([[0.0, 0.0, OAK], [0.012, 0.0, OAK, false, true], [0.0185, 0.016], [0.0205, 0.030], [0.013, 0.046], [0.0, 0.049]], 3), 16)


static func _bowl(prof: Array, y: float) -> float:
	for i in prof.size() - 1:
		if y <= prof[i + 1][1]:
			return lerpf(prof[i][0], prof[i + 1][0], clampf((y - prof[i][1]) / (prof[i + 1][1] - prof[i][1]), 0.0, 1.0))
	return prof[-1][0]


# ---------------------------------------------------------------- the pour-over stand

static func _pourover(p) -> void:
	var cx := -0.125
	p.board("x_stave", Vector3(0, 0.018, 0), Vector3(0.58, 0.036, 0.25), OAK, 0.008)
	for x: float in [-0.25, 0.25]:
		p.board("x_stave", Vector3(x, 0.004, 0), Vector3(0.03, 0.008, 0.21), WALNUT, 0.002)
	# a post, an arm and a brass ring to hold the cone
	p.board("x_stave", Vector3(cx - 0.145, 0.205, 0), Vector3(0.032, 0.34, 0.042), WALNUT, 0.006)
	p.board("x_stave", Vector3(cx - 0.108, 0.355, 0), Vector3(0.090, 0.026, 0.042), WALNUT, 0.005)
	p.hoop("x_steel", Vector3(cx, 0.356, 0), 0.0675, 0.0065, BRASS, 32, 8)
	p.lathe("x_steel", _lay(Vector3.LEFT, Vector3(cx - 0.161, 0.355, 0)), [[0.010, 0.0, BRASS], [0.009, 0.005], [0.0, 0.0065]], 12)
	# the glass cone, its paper, the grounds
	p.lathe("x_glass", Vector3(cx, 0, 0), [[0.016, 0.288], [0.019, 0.303], [0.064, 0.362], [0.094, 0.415], [0.096, 0.418], [0.093, 0.417], [0.062, 0.364], [0.017, 0.305], [0.016, 0.288]], 32, Color(0.52, 0.58, 0.57, 0.0))
	p.lathe("shop_paper", Vector3(cx, 0, 0), [[0.0, 0.304, Color(0.95, 0.92, 0.85, 1.0)], [0.014, 0.306], [0.0905, 0.424], [0.0885, 0.4245], [0.0, 0.33]], 30, Color.WHITE, func(v: float, a: float) -> float: return 1.0 + 0.012 * sin(a * 24.0))
	p.lathe("x_moist", Vector3(cx, 0, 0), [[0.074, 0.401, Color(0.23, 0.125, 0.07, 0.1)], [0.060, 0.396], [0.030, 0.384], [0.0, 0.380]], 22)
	# the carafe: a waist, a cork collar, coffee in it
	var jar := FK.curve([[0.0, 0.0370], [0.060, 0.0372, null, false, true], [0.071, 0.050], [0.074, 0.075], [0.060, 0.125], [0.036, 0.165], [0.036, 0.195], [0.052, 0.226]], 3)
	p.lathe("x_glass", Vector3(cx, 0, 0), jar + inside(jar), 32, Color(0.52, 0.58, 0.57, 0.0))
	p.lathe("x_cork", Vector3(cx, 0, 0), [[0.0375, 0.163, Color(0.74, 0.55, 0.36)], [0.0425, 0.168], [0.0425, 0.192], [0.0375, 0.197], [0.0372, 0.163]], 24)
	p.hoop("x_leather", Vector3(cx, 0.180, 0), 0.0432, 0.0028, Color(0.32, 0.18, 0.10), 24, 6)
	p.on("Coffee", Vector3(cx, 0.040, 0))
	p.lathe("x_moist", Vector3.ZERO, FK.curve([[0.0, 0.0, COFFEE], [0.056, 0.001, COFFEE, false, true], [0.066, 0.012], [0.0700, 0.034], [0.066, 0.052, Color(0.30, 0.16, 0.08, 0.95), false, true]], 3) + [[0.0, 0.0525, Color(0.36, 0.20, 0.10, 0.95)]], 28)
	for i in 3:
		p.on("Drop%d" % i, Vector3(cx, 0.285, 0), true)
		p.egg("x_moist", Vector3(0, -0.004, 0), Vector3(0.0038, 0.0065, 0.0038), COFFEE, 5, 8)
	p.on("Stream", Vector3(cx, 0.506, 0), true)
	p.lathe("x_brew", Vector3.ZERO, [[0.0, -POUR_FALL, Color(0.86, 0.93, 0.96, 1.0)], [0.0028, -POUR_FALL], [0.0026, -0.05], [0.0042, 0.0], [0.0, 0.001]], 8)
	p.on("Steam", Vector3(cx, 0.40, 0), true)
	for i in 12:
		p.puff("fx_steam", Vector3(0.05 * (p.num() - 0.5), 0, 0.05 * (p.num() - 0.5)), 0.10 + 0.05 * p.num(), i / 12.0, Color(0.97, 0.98, 1.0, 0.42))
	# the kettle: a trivet's ring under it, a swan's neck, a handle over the back
	p.on("")
	p.hoop("x_iron", Vector3(0.165, 0.040, 0), 0.066, 0.005, Color(0.16, 0.16, 0.17), 28, 6)
	p.on("Kettle", Vector3(0.165, 0.045, 0))
	var blue := Color(0.16, 0.30, 0.42, 1.0)
	p.lathe("x_enamel", Vector3.ZERO, FK.curve([[0.0, 0.0, blue], [0.079, 0.0, blue, false, true], [0.084, 0.006], [0.080, 0.030], [0.061, 0.118], [0.059, 0.124, blue, false, true]], 3), 32)
	p.lathe("x_steel", Vector3.ZERO, FK.curve([[0.0605, 0.120, BRIGHT], [0.0620, 0.127, BRIGHT, false, true], [0.055, 0.134], [0.020, 0.143], [0.0, 0.144]], 2), 28)
	p.lathe("x_wood", Vector3(0, 0.142, 0), FK.curve([[0.0, 0.0, WALNUT], [0.006, 0.0], [0.0065, 0.008], [0.013, 0.018], [0.009, 0.029], [0.0, 0.031]], 2), 14)
	var neck: Array = p.bend([Vector3(-0.071, 0.030, 0), Vector3(-0.108, 0.034, 0), Vector3(-0.122, 0.078, 0), Vector3(-0.117, 0.132, 0), Vector3(-0.140, 0.158, 0), Vector3(-0.172, 0.149, 0)], 4)
	var nr := []
	for i in neck.size():
		nr.append(lerpf(0.0135, 0.0062, pow(float(i) / (neck.size() - 1), 0.7)))
	p.tube("x_steel", neck, nr, BRIGHT, 10)
	p.tube("x_steel", p.bend([Vector3(0.055, 0.128, 0), Vector3(0.082, 0.150, 0), Vector3(0.106, 0.142, 0)], 3), 0.0048, BRIGHT, 8)
	p.tube("x_wood", p.bend([Vector3(0.104, 0.144, 0), Vector3(0.116, 0.112, 0), Vector3(0.112, 0.066, 0), Vector3(0.098, 0.034, 0)], 3), [0.008, 0.0105, 0.0115, 0.0115, 0.011, 0.0115, 0.011, 0.010, 0.009, 0.007], WALNUT, 10)


# ---------------------------------------------------------------- the pastry dome

static func _pastry_dome(p) -> void:
	var china := Color(0.94, 0.93, 0.89, 1.0)
	var pink := Color(0.90, 0.62, 0.62, 1.0)
	p.lathe("x_glaze", Vector3.ZERO, FK.curve([[0.0, 0.0, china], [0.118, 0.0, china, false, true], [0.122, 0.010, Color(pink, 0.6)], [0.105, 0.022, china], [0.040, 0.050], [0.030, 0.082], [0.044, 0.108], [0.110, 0.122], [0.236, 0.128, china, false, true]], 3)
			+ [[0.2445, 0.134, Color(pink, 0.3)], [0.2445, 0.146, Color(pink, 0.4)], [0.236, 0.151, Color(pink, 0.8)], [0.229, 0.147, china], [0.0, 0.147]], 40, Color.WHITE, func(v: float, a: float) -> float: return 1.0 + 0.012 * cos(a * 20.0) * (1.0 if v > 0.55 and v < 0.74 else 0.0))
	var y := 0.1475
	var g: SurfaceTool = p.b("goods")
	p.lathe("shop_paper", Vector3(0, y, 0), [[0.176, 0.0, Color(0.97, 0.95, 0.90, 1.0)], [0.176, 0.0016], [0.0, 0.0016]], 40, Color.WHITE, func(_v: float, a: float) -> float: return 1.0 + 0.035 * absf(sin(a * 12.0)))   # (a paper doily)
	y += 0.0016
	DG.croissant(g, Transform3D(Basis(Vector3.UP, 0.5).scaled(Vector3.ONE * 1.12), Vector3(-0.088, y, 0.075)), 1)
	DG.eclair(g, Transform3D(Basis(Vector3.UP, 1.25), Vector3(0.02, y, -0.128)), Color(0.27, 0.14, 0.08), 2)
	DG.cinnamon_roll(g, Transform3D(Basis(Vector3.UP, 0.3), Vector3(-0.125, y, -0.055)), 1)
	DG.donut(g, Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.118, y, 0.045)), 0.056, Color(0.36, 0.19, 0.11), false, 3)
	DG.macaron(g, Transform3D(Basis(Vector3.UP, 0.2) * Basis(Vector3.RIGHT, 0.0), Vector3(0.030, y, 0.158)), Color(0.60, 0.80, 0.62), Color(0.96, 0.93, 0.86))
	DG.macaron(g, Transform3D(Basis(Vector3.UP, 1.2) * Basis(Vector3.BACK, 0.3), Vector3(0.082, y + 0.008, 0.138)), Color(0.95, 0.66, 0.72), Color(0.96, 0.93, 0.86), 14, 1, 0.4)
	p.on("Donut", Vector3(0.122, y + 0.040, 0.030))
	DG.donut(p.b("goods"), Transform3D(Basis(Vector3.UP, 1.4) * Basis(Vector3.RIGHT, 0.10), Vector3.ZERO), 0.056, Color(0.95, 0.60, 0.70), true, 5)
	p.on("Treat", Vector3(-0.005, y, 0.012))
	DG.cupcake(p.b("goods"), Transform3D(Basis().scaled(Vector3.ONE * 1.3), Vector3.ZERO), 0, 16, true)
	p.on("")
	p.on("Dome", Vector3(0, 0.1475, 0))
	var side := FK.curve([[0.208, 0.0], [0.208, 0.09], [0.200, 0.165], [0.150, 0.236], [0.070, 0.262], [0.0, 0.266]], 4)
	p.lathe("x_glass", Vector3.ZERO, [[0.211, 0.0], [0.212, 0.006], [0.2085, 0.011]] + side.slice(1), 44, Color(0.62, 0.68, 0.68, 0.0))
	p.lathe("x_glass", Vector3(0, 0.262, 0), FK.curve([[0.013, 0.0], [0.010, 0.014], [0.021, 0.031], [0.014, 0.046], [0.0, 0.049]], 3), 18, Color(0.90, 0.95, 0.95, 0.35))
	halo(p, Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 0.338, 0)), 0.038)
	p.on("")
	# a tent of card in front, standing on the counter's side of the foot
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.32), Vector3(0, 0.045, 0.172))
	p.card("last_one", lean * Transform3D(Basis(), Vector3(0, 0, 0.0012)), Vector2(0.168, 0.078))
	p.board("shop_paper", lean, Vector3(0.172, 0.082, 0.002), Color(0.96, 0.93, 0.85), 0.0006)
	p.board("shop_paper", Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(0, 0.045, 0.146)), Vector3(0.172, 0.082, 0.002), Color(0.92, 0.89, 0.81), 0.0006)


# ---------------------------------------------------------------- the tip jar

static func _tip_jar(p) -> void:
	var tint := Color(0.52, 0.60, 0.58, 0.0)
	var wall := FK.curve([[0.0, 0.0], [0.140, 0.0, null, false, true], [0.156, 0.012], [0.160, 0.035], [0.160, 0.260], [0.148, 0.318], [0.126, 0.346], [0.124, 0.362, null, false, true]], 3)
	p.lathe("x_glass", Vector3.ZERO, wall + [[0.133, 0.366], [0.134, 0.376], [0.130, 0.384], [0.121, 0.384], [0.118, 0.374]] + inside(wall), 44, tint)
	var r := func(_y: float) -> float: return 0.160
	p.label("tips", Transform3D(), r, 0.075, 0.262, 0.83, 1.0, 0.0016, 18, 2)
	p.tube("x_rope", _ring_pts(Vector3(0, 0.353, 0), 0.1305, 26), 0.0045, Color(0.76, 0.60, 0.38), 6, false)
	p.tube("x_rope", p.bend([Vector3(0.02, 0.353, 0.131), Vector3(0.052, 0.372, 0.150), Vector3(0.060, 0.345, 0.156), Vector3(0.0, 0.350, 0.136), Vector3(-0.056, 0.340, 0.156), Vector3(-0.050, 0.370, 0.152), Vector3(-0.01, 0.353, 0.133)], 4), 0.0035, Color(0.76, 0.60, 0.38), 6)
	# the money: a drift of coins, the top layer loose
	var rng := _rng(5)
	p.lathe("x_coin", Vector3.ZERO, [[0.0, 0.010, Color(0.40, 0.25, 0.07, 0.0)], [0.146, 0.012], [0.150, 0.05], [0.147, 0.118], [0.0, 0.140]], 24)
	for i in 62:   # (against the glass, seen through it)
		var a := i * 2.399963
		var y := 0.026 + 0.100 * fposmod(i * 0.37, 1.0)
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.7 and y > 0.08:
			continue
		_coin(p, Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -PI * 0.5 + rng.randf_range(-0.5, 0.5)) * Basis(Vector3.UP, rng.randf() * TAU), Vector3(cos(a), 0, sin(a)) * 0.146 + Vector3(0, y, 0)), 0.023, i)
	p.on("Coins", Vector3(0, 0.128, 0))
	for i in 30:
		var a := i * 2.399963
		var rr := 0.130 * sqrt((i + 0.5) / 30.0)
		_coin(p, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.45, 0.45)), Vector3(cos(a) * rr, 0.012 + 0.010 * rng.randf() - rr * 0.06, sin(a) * rr)), 0.0225, i)
	# three notes stuffed in the top
	p.on("Notes", Vector3(0, 0.17, 0))
	for e: Array in [[-0.055, -0.03, 0.22, 0.25, Color(0.56, 0.72, 0.54)], [0.045, -0.045, -0.26, -0.5, Color(0.62, 0.76, 0.58)], [0.01, 0.035, 0.05, 1.9, Color(0.80, 0.66, 0.68)]]:
		_note(p, Transform3D(Basis(Vector3.UP, e[3]) * Basis(Vector3.BACK, e[2]), Vector3(e[0], 0, e[1])), e[4])
	p.on("Coin", Vector3(0.02, 0.16, 0.05), true)
	_coin(p, Transform3D(), 0.034, 1)
	p.on("")


static func _ring_pts(c: Vector3, r: float, n: int) -> Array:
	var out := []
	for i in n + 1:
		var a := TAU * (i % n) / n
		out.append(c + Vector3(cos(a), 0, sin(a)) * r)
	return out


static func _coin(p, q: Transform3D, r: float, i: int) -> void:
	var col := [Color(0.95, 0.74, 0.26), Color(0.95, 0.74, 0.26), Color(0.80, 0.80, 0.80), Color(0.78, 0.48, 0.28)][i % 4] as Color
	var kk := {}
	Ware.coin(kk, r, r * 0.16, false, "", col, (i % 2) * 0.9)
	var arr: Array = (kk["x_coin"] as SurfaceTool).commit_to_arrays()
	var st: SurfaceTool = p.b("x_coin")
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for j in v.size():
		st.set_smooth_group(int(arr[Mesh.ARRAY_TEX_UV2][j].x))
		st.set_uv2(arr[Mesh.ARRAY_TEX_UV2][j])
		st.set_uv(arr[Mesh.ARRAY_TEX_UV][j])
		st.set_color(arr[Mesh.ARRAY_COLOR][j])
		st.add_vertex(q * v[j])


# A banknote standing up out of the jar, folded once along: 24 cm long; a halo on it, and no country's.
static func _note(p, q: Transform3D, col: Color) -> void:
	for back: float in [0.0, 1.0]:
		p.draw("shop_paper", q, func(st: SurfaceTool) -> void: FK.sheet(st, 8, 6, func(i: int, j: int) -> Array:
			var x := (j / 6.0 - 0.5) * 0.098
			var y := i / 8.0 * 0.245
			var edge := i == 0 or i == 8 or j == 0 or j == 6
			var z := 0.022 * absf(x) / 0.049 + 0.016 * sin(y * 17.0) - (0.0 if edge else 0.0014 * back)
			return [Vector3(x, y, z), Color(col.lightened(0.30) if edge else col, 1.0), Vector2(x, y)], back > 0.5, 0.2))
	for side: float in [1.0, -1.0]:
		var n := 14
		p.draw("shop_paper", q, func(st: SurfaceTool) -> void: FK.sheet(st, n, 1, func(i: int, j: int) -> Array:
			var a := TAU * (i % n) / n
			var rr := 0.026 if j == 0 else 0.019
			var x := cos(a) * rr
			var y := 0.185 + sin(a) * rr
			return [Vector3(x, y, 0.022 * absf(x) / 0.049 + 0.016 * sin(y * 17.0) + (0.0012 if side > 0.0 else -0.0026)), Color(col.darkened(0.45), 1.0), Vector2(x, y)], side < 0.0, 0.2))


# ---------------------------------------------------------------- the chalkboard

static func _menu_board(p) -> void:
	for x: float in [-0.365, 0.365]:
		p.board("x_stave", Vector3(x, 0.70, 0), Vector3(0.046, 1.22, 0.046), WALNUT, 0.007)
		p.board("x_stave", Vector3(x, 0.045, 0), Vector3(0.058, 0.058, 0.42), WALNUT, 0.009)
		for s: float in [-1.0, 1.0]:   # (a brace each side, a pad under each end)
			p.board("x_stave", Transform3D(Basis(Vector3.RIGHT, -s * 0.75), Vector3(x, 0.125, s * 0.075)), Vector3(0.030, 0.165, 0.026), WALNUT.darkened(0.08), 0.004)
			p.lathe("x_ware_rubber", Vector3(x, 0.0, s * 0.18), [[0.0, 0.0], [0.020, 0.0], [0.021, 0.017], [0.0, 0.017]], 12, Color(0.13, 0.12, 0.12))
		p.lathe("x_wood", Vector3(x, 1.308, 0), FK.curve([[0.0, 0.0, WALNUT], [0.020, 0.0, WALNUT, false, true], [0.013, 0.012], [0.025, 0.034], [0.014, 0.052], [0.0, 0.055]], 3), 16)
		p.lathe("x_steel", _lay(Vector3(signf(x), 0, 0), Vector3(x + signf(x) * 0.023, 0.045, 0)), [[0.011, 0.0, BRASS], [0.010, 0.005], [0.0, 0.007]], 12)
	p.board("x_stave", Vector3(0, 1.255, 0), Vector3(0.690, 0.052, 0.034), WALNUT, 0.006)
	p.board("x_stave", Vector3(0, 0.225, 0), Vector3(0.690, 0.046, 0.034), WALNUT, 0.006)
	for z: float in [-1.0, 1.0]:   # (a ledge each side for the chalk)
		p.board("x_stave", Vector3(0, 0.239, z * 0.040), Vector3(0.560, 0.012, 0.050), WALNUT.lightened(0.05), 0.003)
		p.board("x_stave", Vector3(0, 0.250, z * 0.0635), Vector3(0.560, 0.014, 0.007), WALNUT.lightened(0.05), 0.002)
	for e: Array in [[-0.17, Color(0.95, 0.94, 0.90)], [-0.11, Color(0.95, 0.80, 0.42)], [-0.055, Color(0.90, 0.55, 0.50)]]:
		p.lathe("shop_paper", _lay(Vector3(1, 0, 0.12 * signf(e[0] + 0.1)), Vector3(e[0], 0.2515, 0.042)), [[0.0, 0.0, Color(e[1], 1.0)], [0.0058, 0.0008], [0.0064, 0.040], [0.0052, 0.044], [0.0, 0.0445]], 10)
	p.block("x_wood", Vector3(0.150, 0.2655, 0.042), Vector3(0.110, 0.022, 0.036), 0.007, OAK)
	p.block("x_foam", Vector3(0.150, 0.2490, 0.042), Vector3(0.104, 0.013, 0.032), 0.002, Color(0.30, 0.32, 0.34, 1.0), 2)
	# the slate, hung on a pin at its top and one at its foot
	p.on("Board", Vector3(0, 0.74, 0))
	var w := 0.615
	var h := 0.90
	for y: float in [-1.0, 1.0]:
		p.board("x_stave", Vector3(0, y * (h * 0.5 - 0.021), 0), Vector3(w, 0.042, 0.030), OAK, 0.005)
		p.tube("x_steel", [Vector3(0, y * h * 0.5, 0), Vector3(0, y * (h * 0.5 + 0.030), 0)], 0.0075, BRASS, 10)
	for x: float in [-1.0, 1.0]:
		p.board("x_stave", Vector3(x * (w * 0.5 - 0.021), 0, 0), Vector3(0.042, h - 0.084, 0.030), OAK.darkened(0.04), 0.005)
	for f in 2:
		p.card("menu_a" if f == 0 else "menu_b", Transform3D(Basis(Vector3.UP, PI * f), Vector3(0, 0, 0.0075 * (1.0 - 2.0 * f))), Vector2(w - 0.082, h - 0.082))
	for f in 2:   # (gold corners, on both faces)
		for c in 4:
			var x := (w * 0.5 - 0.021) * (1.0 if c & 1 else -1.0)
			var y := (h * 0.5 - 0.021) * (1.0 if c & 2 else -1.0)
			p.lathe("x_steel", _lay(Vector3(0, 0, 1.0 - 2.0 * f), Vector3(x, y, 0.0148 * (1.0 - 2.0 * f))), [[0.0085, 0.0, BRASS], [0.0075, 0.0032], [0.0, 0.0045]], 10)
	p.on("")
	# a halo at one end of the top, horns at the other
	halo(p, Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(-0.17, 1.325, 0)), 0.042)
	p.tube("x_steel", [Vector3(-0.17, 1.28, -0.004), Vector3(-0.17, 1.312, -0.038)], 0.003, BRASS, 6)
	for q: float in [-1.0, 1.0]:
		horn(p, "x_enamel", Transform3D(Basis(), Vector3(0.17 + q * 0.026, 1.276, 0)), 0.075, q, Color(0.60, 0.10, 0.09, 1.0))


# ---------------------------------------------------------------- the syrups

static func _syrups(p) -> void:
	p.board("x_stave", Vector3(0, 0.018, 0), Vector3(0.60, 0.036, 0.17), OAK, 0.007)
	for z: float in [-0.076, 0.076]:
		p.board("x_stave", Vector3(0, 0.050, z), Vector3(0.566, 0.022, 0.013), OAK.darkened(0.06), 0.004)
	for x: float in [-0.290, 0.290]:
		p.board("x_stave", Vector3(x, 0.066, 0), Vector3(0.020, 0.096, 0.17), OAK, 0.005, 1)
	var syrup := [Color(0.93, 0.74, 0.36, 1.0), Color(0.55, 0.14, 0.07, 1.0), Color(0.50, 0.29, 0.14, 1.0), Color(0.82, 0.42, 0.10, 1.0)]
	var wall := FK.curve([[0.0, 0.0], [0.045, 0.0, null, false, true], [0.053, 0.008], [0.054, 0.02], [0.054, 0.170], [0.048, 0.196], [0.022, 0.222], [0.020, 0.236, null, false, true]], 3)
	var rad := func(_y: float) -> float: return 0.054
	for i in 4:
		var x := -0.2085 + i * 0.139
		p.on("Bottle%d" % i, Vector3(x, 0.0365, 0))
		p.lathe("x_glass", Vector3.ZERO, wall, 26, Color(0.55, 0.57, 0.52, 0.0))
		p.lathe("x_brew", Vector3.ZERO, FK.curve([[0.0, 0.004, syrup[i]], [0.042, 0.004, syrup[i], false, true], [0.050, 0.014], [0.0505, 0.150 - 0.012 * (i % 3), syrup[i], false, true]], 2) + [[0.0, 0.1502 - 0.012 * (i % 3)]], 24)
		p.label("syrup_%d" % i, Transform3D(), rad, 0.028, 0.150, 0.78, 0.6, 0.0012, 12, 1)
		p.lathe("x_plastic", Vector3(0, 0.231, 0), [[0.0225, 0.0, Color(0.14, 0.13, 0.13, 0.3)], [0.0245, 0.003], [0.0245, 0.020], [0.021, 0.024], [0.009, 0.026], [0.009, 0.030], [0.0, 0.030]], 20, Color.WHITE, func(v: float, a: float) -> float: return 1.0 - (0.05 * absf(sin(a * 10.0)) if v > 0.1 and v < 0.5 else 0.0))
		p.on("Pump%d" % i, Vector3(x, 0.0365 + 0.252, 0))
		p.tube("x_steel", [Vector3(0, 0.0, 0), Vector3(0, 0.055, 0)], 0.0058, BRIGHT, 10)
		var cap := Color(0.93, 0.90, 0.82, 0.3)
		p.lathe("x_plastic", Vector3(0, 0.050, 0), FK.curve([[0.0, 0.0, cap], [0.013, 0.0, cap, false, true], [0.0155, 0.004], [0.0215, 0.016], [0.020, 0.024], [0.0, 0.027]], 2), 18)
		p.tube("x_plastic", p.bend([Vector3(0, 0.062, 0.006), Vector3(0, 0.063, 0.052), Vector3(0, 0.054, 0.074), Vector3(0, 0.036, 0.080)], 3), [0.0105, 0.010, 0.0095, 0.009, 0.0085, 0.008, 0.0075, 0.0072, 0.007, 0.0068], cap, 10)
		if i == 0:
			halo(p, Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 0.094, 0)), 0.021)
			p.tube("x_steel", [Vector3(0, 0.074, -0.004), Vector3(0, 0.090, -0.021)], 0.002, BRASS, 5)
		elif i == 1 or i == 3:
			for q: float in [-1.0, 1.0]:
				horn(p, "x_enamel", Transform3D(Basis(), Vector3(q * 0.012, 0.070, 0)), 0.030, q, Color(0.66, 0.10, 0.08, 1.0) if i == 1 else Color(0.20, 0.10, 0.08, 1.0))
		p.on("Drip%d" % i, Vector3(x, 0.0365 + 0.252 + 0.028 - 0.03, 0.080), true)
		p.egg("x_moist", Vector3.ZERO, Vector3(0.0055, 0.0095, 0.0055), Color(syrup[i], 0.95), 6, 10)
	p.on("")


# ---------------------------------------------------------------- the tower of cups

static func _cup_tower(p) -> void:
	var white := Color(0.95, 0.94, 0.90, 1.0)
	var cols := [Color(0.24, 0.42, 0.46, 1.0), Color(0.93, 0.90, 0.82, 1.0), Color(0.78, 0.28, 0.22, 1.0), Color(0.92, 0.70, 0.32, 1.0), Color(0.40, 0.52, 0.36, 1.0), Color(0.86, 0.60, 0.60, 1.0), Color(0.30, 0.34, 0.50, 1.0)]
	var off := [Vector2(0, 0), Vector2(0.010, 0.004), Vector2(0.002, -0.006), Vector2(-0.012, 0.002), Vector2(-0.004, 0.008), Vector2(0.010, 0.0), Vector2(0.018, -0.006)]
	for i in CUPS:
		p.on("Cup%d" % i, Transform3D(Basis(Vector3.BACK, [0.0, -0.02, 0.03, 0.025, -0.03, -0.035, -0.05][i]) * Basis(Vector3.UP, i * 2.1 + 0.5), Vector3(off[i].x, i * CUP_STEP + 0.0005 * i, off[i].y)))
		var c: Color = cols[i]
		saucer(p, Transform3D(), 0.128, white if i % 2 == 0 else c, c if i % 2 == 0 else white, 22)
		cup(p, Transform3D(Basis(), Vector3(0, 0.0085, 0)), 0.088, 0.0905, c, white, 0.0, 20)
		p.hoop("x_glaze", Vector3(0, 0.0085 + 0.0905 * 0.74, 0), 0.0846, 0.0017, white if i != 1 else Color(0.78, 0.28, 0.22, 1.0), 20, 4)
	# a forgotten spoon and a bit of foam in the top one
	p.disc("x_moist", Vector3(0, 0.066, 0), 0.079, Color(0.80, 0.60, 0.42, 0.2), 22, true, 0.002)
	p.tube("x_steel", [Vector3(-0.030, 0.050, 0.02), Vector3(0.046, 0.108, -0.022), Vector3(0.100, 0.152, -0.050)], [Vector2(0.0045, 0.0028), Vector2(0.0040, 0.0024), Vector2(0.0085, 0.0030)], BRIGHT, 8, true)
	p.on("")


# ---------------------------------------------------------------- the sack of beans

static func _beans(p) -> void:
	var jute := Color(0.80, 0.68, 0.47, 1.0)
	var prof := FK.curve([[0.0, 0.0, jute], [0.17, 0.0, jute], [0.222, 0.030], [0.240, 0.110], [0.232, 0.215], [0.212, 0.300], [0.214, 0.352]], 4)
	var lump := func(v: float, a: float) -> float: return 1.0 + 0.020 * sin(a * 3.0 + 1.0 + v * 4.0) + 0.016 * sin(a * 5.0 - v * 7.0) + 0.010 * sin(a * 11.0 + v * 3.0) * smoothstep(0.55, 1.0, v)
	# (cloth: its UVs are meters, across and up)
	_cloth_turn(p, prof, 44, lump, 0.22)
	# the collar: rolled down twice over itself
	for e: Array in [[0.221, 0.352, 0.026, 0.0], [0.205, 0.385, 0.023, 2.0]]:
		var big: float = e[0]
		var th: float = e[2]
		var ph: float = e[3]
		p.draw("x_cloth", Transform3D(), func(st: SurfaceTool) -> void: FK.sheet(st, 44, 10, func(i: int, j: int) -> Array:
			var a := TAU * (i % 44) / 44
			var b := TAU * (j % 10) / 10
			var w := 1.0 + 0.020 * sin(a * 3.0 + 4.0 + ph) + 0.014 * sin(a * 7.0 + ph)
			var t := th * (1.0 + 0.16 * sin(a * 9.0 + ph) + 0.1 * sin(a * 17.0 - ph))
			var d := Vector3(cos(a), 0, sin(a))
			return [d * (big * w + cos(b) * t) + Vector3(0, float(e[1]) + sin(b) * t * 1.08 + 0.006 * sin(a * 4.0 + ph), 0), Color(jute.darkened(0.04 + 0.10 * maxf(-sin(b), 0.0)), 1.0), Vector2(i / 44.0 * 1.35, j / 10.0 * TAU * th) * 5.0], true, 0.4))
	# its print, on the cloth of its belly
	p.label("beans", Transform3D(), func(y: float) -> float: return _bowl([[0.222, 0.030], [0.241, 0.110], [0.2335, 0.215], [0.2125, 0.300]], y) * 1.0 + 0.004, 0.045, 0.300, 0.56, 1.0, 0.0055, 16, 8)
	# the beans: a dark mound, with real ones over it
	var rng := _rng(3)
	p.lathe("x_moist", Vector3.ZERO, [[0.0, 0.350, BEAN.darkened(0.4)], [0.190, 0.350, BEAN.darkened(0.4)], [0.190, 0.372], [0.150, 0.398], [0.080, 0.418], [0.0, 0.424]], 24, Color(BEAN.darkened(0.4), 0.2))
	var st0: SurfaceTool = p.b("x_moist")
	for i in 96:
		var a := i * 2.399963
		var r := 0.182 * sqrt((i + 0.4) / 96.0)
		var y := 0.427 - 0.052 * pow(r / 0.19, 2.0) + 0.006 * rng.randf()
		bean(st0, _bean_place(rng, Vector3(cos(a) * r, y, sin(a) * r)), 0.0185, BEAN.lightened(0.05 * rng.randf()).darkened(0.2 * rng.randf()), rng.randf())
	# the ones that fly
	p.on("Toss", Vector3.ZERO, true)
	for i in 28:
		var a := i * 2.399963 + 0.7
		var r := 0.150 * sqrt((i + 0.5) / 28.0)
		var xf := Transform3D(_bean_place(rng, Vector3.ZERO).basis, Vector3.ZERO)
		p.fly("fx_toss", Vector3(cos(a) * r, 0.405 - 0.045 * pow(r / 0.19, 2.0), sin(a) * r), rng.randf(), func(st: SurfaceTool) -> void: bean(st, xf, 0.0185, BEAN, 0.0))
	# a tin scoop stuck in the top
	p.on("Scoop", Transform3D(Basis(Vector3.UP, 0.75) * Basis(Vector3.RIGHT, 0.70), Vector3(0.040, 0.455, 0.045)))
	p.draw("x_steel", Transform3D(), func(st: SurfaceTool) -> void:
		for side in 2:
			FK.sheet(st, 6, 10, func(i: int, j: int) -> Array:
				var u := i / 6.0
				var a := PI + PI * (j / 10.0)
				var rr := (0.046 - (0.0 if i in [0, 6] or j in [0, 10] else 0.0016 * side)) * (1.0 - 0.10 * u * u)   # (its two faces meet along the edge)
				return [Vector3(cos(a) * rr, sin(a) * rr * 0.92, 0.085 - u * 0.150 + 0.022 * absf(cos(a)) * -(1.0 - u)), STEEL, Vector2(u * 0.15, j * 0.014)], side == 0, 0.3))
	p.draw("x_steel", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, -0.064)), func(st: SurfaceTool) -> void: FK.turn(st, [[0.0, -0.002, STEEL], [0.0455, -0.002, STEEL], [0.0455, 0.0], [0.0, 0.001]], 22, 0.2))
	p.lathe("x_wood", _lay(Vector3(0, 0, -1), Vector3(0, 0, -0.064)), FK.curve([[0.0, 0.0, OAK], [0.0095, 0.0, OAK, false, true], [0.0095, 0.014], [0.0150, 0.045], [0.0135, 0.085], [0.0165, 0.108], [0.0, 0.118]], 3), 14)
	p.on("")


# Cloth turned round y: as Pen.lathe, its UVs in meters, five times over: sacking of a finer thread.
static func _cloth_turn(p, prof: Array, n: int, lump: Callable, seed: float) -> void:
	var m := prof.size()
	var len := [0.0]
	for i in range(1, m):
		len.append(float(len[i - 1]) + Vector2(prof[i][0], prof[i][1]).distance_to(Vector2(prof[i - 1][0], prof[i - 1][1])))
	p.draw("x_cloth", Transform3D(), func(st: SurfaceTool) -> void: FK.sheet(st, m - 1, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		var v: float = float(len[i]) / float(len[m - 1])
		var r: float = float(prof[i][0]) * float(lump.call(v, a))
		return [Vector3(cos(a) * r, prof[i][1], sin(a) * r), prof[0][2], Vector2(float(j) / n * 1.4, len[i]) * 5.0], true, seed))


# ---------------------------------------------------------------- the giant latte

static func _latte(p) -> void:
	var teal := Color(0.20, 0.44, 0.47, 1.0)
	var cream := Color(0.95, 0.93, 0.87, 1.0)
	saucer(p, Transform3D(), 0.385, teal, cream, 48)
	cup(p, Transform3D(Basis(), Vector3(0, 0.024, 0)), 0.268, 0.268, teal, cream, -0.55, 48)
	p.hoop("x_glaze", Vector3(0, 0.024 + 0.268 * 0.80, 0), 0.2625, 0.0032, cream, 48, 6)
	p.on("Art", Vector3(0, 0.024 + 0.236, 0))
	p.disc("fx_latte", Transform3D(Basis(Vector3.UP, 0.0), Vector3.ZERO), 0.2485, Color.WHITE, 48)
	p.on("")
	for i in 5:
		var a: float = p.num() * TAU
		p.puff("fx_wisp", Vector3(cos(a) * 0.11, 0.27, sin(a) * 0.11), 0.20, i / 5.0, Color(1.0, 0.99, 0.97, 0.17))
	# the spoon on the saucer's rim, and a biscuit for later
	p.on("Spoon", Transform3D(Basis(Vector3.UP, 0.42) * Basis(Vector3.BACK, 0.05), Vector3(-0.02, 0.066, 0.318)))
	p.tube("x_steel", p.bend([Vector3(-0.105, 0.004, 0), Vector3(-0.03, 0.007, 0), Vector3(0.09, 0.011, 0), Vector3(0.170, 0.006, 0)], 3), [Vector2(0.0050, 0.0040), Vector2(0.0050, 0.0040), Vector2(0.0050, 0.0038), Vector2(0.0050, 0.0036), Vector2(0.0056, 0.0034), Vector2(0.0066, 0.0032), Vector2(0.0082, 0.0030), Vector2(0.0104, 0.0030), Vector2(0.0116, 0.0030), Vector2(0.0085, 0.0026)], BRIGHT, 10)
	p.draw("x_steel", Vector3(-0.142, 0.004, 0), func(st: SurfaceTool) -> void:
		for side in 2:
			FK.sheet(st, 5, 16, func(i: int, j: int) -> Array:
				var a := TAU * (j % 16) / 16
				var u := i / 5.0
				return [Vector3(cos(a) * u * 0.044, -0.013 * (1.0 - u * u) - 0.0016 * side * (1.0 - u), sin(a) * u * 0.030), BRIGHT, Vector2(cos(a) * u * 0.04, sin(a) * u * 0.03)], side == 1, 0.2))
	p.on("")
	DG.macaron(p.b("goods"), Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, -0.17), Vector3(-0.285, 0.050, 0.155)), Color(0.93, 0.62, 0.68), Color(0.97, 0.94, 0.88), 20)
