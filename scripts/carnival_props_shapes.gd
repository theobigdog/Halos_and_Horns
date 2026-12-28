# The shapes of the carnival's things you can be (carnival_props.gd): drawn with the pen of coffee_props_kit.gd, in meters, looking
# toward +z. Read when the first of them is built, not before.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const DG = preload("res://scripts/display_goods.gd")
const Coffee = preload("res://scripts/coffee_props_shapes.gd")
const Market = preload("res://scripts/market_props_shapes.gd")

const BRIGHT := Color(0.88, 0.89, 0.91, 1.0)
const STEEL := Color(0.80, 0.81, 0.83, 0.35)
const BRASS := Color(0.88, 0.68, 0.30, 1.0)
const RED := Color(0.74, 0.11, 0.10, 1.0)
const CREAM := Color(0.95, 0.91, 0.81, 1.0)
const BLUE := Color(0.13, 0.32, 0.50, 1.0)
const TEAL := Color(0.10, 0.45, 0.46, 1.0)
const PINE := Color(0.76, 0.58, 0.38)
const WALNUT := Color(0.42, 0.25, 0.15)

# (the moves in carnival_props.gd read these)
const DUCKS := 5
const KETTLE := Vector3(0, 0.560, 0)
const PEG := Vector3(-0.301, 0.1488, 0.050)            # where the ring lies, and the neck it goes over
const NECK := Vector3(0.055, 0.303, -0.040)
const RUN := 0.700                                     # how far the striker's puck climbs
const TICKET := 0.062                                  # one ticket's length
const TICKETS := 10
const ROLL_AT := Vector3(0, 0.205, 0)
const ROLL_R := 0.105


static func build(id: String, p) -> void:
	match id:
		"carnival_popcorn": _popcorn(p)
		"carnival_cotton_candy": _cotton_candy(p)
		"carnival_ducks": _ducks(p)
		"carnival_ring_toss": _ring_toss(p)
		"carnival_striker": _striker(p)
		"carnival_balloons": _balloons(p)
		"carnival_teddy": _teddy(p)
		"carnival_goldfish": _goldfish(p)
		"carnival_tickets": _tickets(p)
		"carnival_fortune": _fortune(p)
		"carnival_snow_cone": _snow_cone(p)


static func _lay(axis: Vector3, at: Vector3) -> Transform3D:
	return Coffee._lay(axis, at)


static func _rng(seed: int) -> RandomNumberGenerator:
	return Coffee._rng(seed)


# Bulbs in a row, lit in turn by the clock (fx_bulb): `n` of them from a to b.
static func bulbs(p, a: Vector3, b: Vector3, n: int, out: Vector3, first := 0, r := 0.0085) -> void:
	for i in n:
		var c := a.lerp(b, float(i) / maxi(n - 1, 1))
		p.lathe("x_steel", _lay(out, c), [[r * 1.15, 0.0, BRASS], [r * 1.0, r * 0.5], [r * 0.6, r * 0.5]], 8)
		_seeded(p, "fx_bulb", _lay(out, c + out * r * 0.9), float((i + first) % 3) / 3.0, func(st: SurfaceTool, sd: float) -> void: FK.egg(st, Vector3(r, r * 1.05, r), Color(1.0, 0.84, 0.50), 5, 8, sd))


# Drawn with a number of its own choosing in UV2.y (the lamps' turn).
static func _seeded(p, bucket: String, q: Transform3D, sd: float, make: Callable) -> void:
	p.draw(bucket, q, func(st: SurfaceTool) -> void: make.call(st, sd))


# A strip of canvas with scallops along its foot, from a to b (its face toward out), in two colors turn about.
static func scallops(p, a: Vector3, b: Vector3, out: Vector3, h: float, n: int, one: Color, two: Color) -> void:
	var along := (b - a) / n
	for i in n:
		var o := PackedVector2Array([Vector2(0, 0), Vector2(0, -h * 0.55)])
		for j in 7:
			var u := PI * (1.0 - j / 6.0)
			o.append(Vector2(0.5 + 0.5 * cos(u), 0.0) * along.length() + Vector2(0, -h * 0.55 - h * 0.45 * sin(u)))
		o.append(Vector2(along.length(), 0))
		var x := along.normalized()
		p.plate("x_enamel", Transform3D(Basis(x, out.cross(x), out), a + along * i), o, 0.004, one if i % 2 == 0 else two)


# ---------------------------------------------------------------- popcorn

static func _popcorn(p) -> void:
	var w := 0.44
	var d := 0.38
	# its foot: a red box with a brass-edged door and a shelf before it
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			p.lathe("x_ware_rubber", Vector3(x * (w * 0.5 - 0.035), 0, z * (d * 0.5 - 0.035)), [[0.0, 0.0], [0.018, 0.0], [0.016, 0.018], [0.0, 0.018]], 12, Color(0.12, 0.12, 0.13))
	p.block("x_ware_enamel", Vector3(0, 0.103, 0), Vector3(w, 0.170, d), 0.014, RED, 3)
	p.card("pop_side", Vector3(0, 0.103, d * 0.5 + 0.0012), Vector2(0.350, 0.115), 0.3)
	p.board("x_ware_sheet", Vector3(0, 0.196, 0.010), Vector3(w + 0.030, 0.016, d + 0.050), BRASS, 0.004)
	# the glass case: four brass corners, panes, a roof with a sign
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			p.board("x_ware_sheet", Vector3(x * (w * 0.5 - 0.010), 0.430, z * (d * 0.5 - 0.010)), Vector3(0.020, 0.452, 0.020), BRASS, 0.003, 1)
		DG.pane(p.k, Vector3(x * (w * 0.5 - 0.006), 0.430, 0), Vector3(0, 0, -x * (d * 0.5 - 0.020)), Vector3(0, 0.226, 0))
	DG.pane(p.k, Vector3(0, 0.430, d * 0.5 - 0.006), Vector3(w * 0.5 - 0.020, 0, 0), Vector3(0, 0.226, 0))
	DG.pane(p.k, Vector3(0, 0.430, -d * 0.5 + 0.006), Vector3(-w * 0.5 + 0.020, 0, 0), Vector3(0, 0.226, 0))
	p.block("x_ware_enamel", Vector3(0, 0.690, 0), Vector3(w + 0.020, 0.070, d + 0.020), 0.012, RED, 3)
	for z: float in [-1.0, 1.0]:
		scallops(p, Vector3(-z * (w * 0.5 + 0.012), 0.664, z * (d * 0.5 + 0.0135)), Vector3(z * (w * 0.5 + 0.012), 0.664, z * (d * 0.5 + 0.0135)), Vector3(0, 0, z), 0.040, 10, RED, CREAM)
		scallops(p, Vector3(z * (w * 0.5 + 0.0135), 0.664, z * (d * 0.5 + 0.012)), Vector3(z * (w * 0.5 + 0.0135), 0.664, -z * (d * 0.5 + 0.012)), Vector3(z, 0, 0), 0.040, 8, RED, CREAM)
	p.lathe("x_ware_enamel", Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.85)), Vector3(0, 0.724, 0)), FK.curve([[0.205, 0.0, CREAM, false, true], [0.195, 0.012], [0.120, 0.036], [0.040, 0.048], [0.0, 0.050]], 3), 32)
	p.plate("x_ware_enamel", Vector3(0, 0.722, d * 0.5 - 0.010), Coffee._arch(0.330, 0.115), 0.016, RED)
	p.card("pop_sign", Vector3(0, 0.773, d * 0.5 - 0.0008), Vector2(0.285, 0.082), 0.4)
	Coffee.halo(p, Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0, 0.873, d * 0.5 - 0.010)), 0.038)
	bulbs(p, Vector3(-0.190, 0.694, d * 0.5 + 0.0105), Vector3(0.190, 0.694, d * 0.5 + 0.0105), 9, Vector3.BACK)
	# the heap, a warm light on it
	var corn := Color(1.0, 0.95, 0.80, 0.2)
	p.on("Heap", Vector3(0, 0.205, 0))
	p.draw("x_foam", Transform3D(), func(st: SurfaceTool) -> void: FK.sheet(st, 10, 12, func(i: int, j: int) -> Array:
		var x := (j / 12.0 - 0.5) * (w - 0.044)
		var z := (i / 10.0 - 0.5) * (d - 0.044)
		return [Vector3(x, 0.0 if i % 10 == 0 or j % 12 == 0 else _hill(x, z), z), corn, Vector2(x, z)], true, 0.3))   # (down to the shelf all round)
	var rng := _rng(5)
	for i in 56:
		var x := (fposmod(i * 0.754877, 1.0) - 0.5) * (w - 0.066)
		var z := (fposmod(i * 0.569840, 1.0) - 0.5) * (d - 0.066)
		var s := rng.randf()
		p.draw("fx_kernel", Transform3D(Basis(Vector3(0.6, 0.64, 0.48), s * 40.0), Vector3(x, _hill(x, z) + 0.004, z)), func(st: SurfaceTool) -> void: Market.kernel(st, Transform3D(), 0.0180 + 0.004 * s, s))
	for i in 30:   # (down its slopes, against the panes)
		var s := rng.randf()
		var u := (i % 10) / 9.0 - 0.5
		var at := Vector3(u * 0.38, 0, d * 0.5 - 0.030)
		if i >= 10:
			at = Vector3((w * 0.5 - 0.030) * (1.0 if i < 20 else -1.0), 0, u * 0.32)
		p.draw("fx_kernel", Transform3D(Basis(Vector3(0.6, 0.64, 0.48), s * 40.0), at + Vector3(0, 0.014 + 0.030 * s, 0)), func(st: SurfaceTool) -> void: Market.kernel(st, Transform3D(), 0.018, s))
	# the kettle, hung in a yoke
	p.on("")
	for x: float in [-1.0, 1.0]:
		p.tube("x_steel", [Vector3(x * 0.112, 0.660, 0), Vector3(x * 0.112, KETTLE.y - 0.006, 0)], 0.0055, BRIGHT, 8)
		p.lathe("x_steel", _lay(Vector3(x, 0, 0), Vector3(x * 0.104, KETTLE.y, 0)), [[0.013, 0.0, BRASS], [0.013, 0.012], [0.0, 0.015]], 14)
	p.on("Kettle", KETTLE)
	p.lathe("x_ware_sheet", Vector3.ZERO, FK.curve([[0.0, -0.066, BRIGHT], [0.055, -0.064, BRIGHT], [0.080, -0.050], [0.090, -0.020], [0.092, 0.030, BRIGHT, false, true]], 3) + [[0.096, 0.033, BRIGHT], [0.096, 0.037], [0.090, 0.037]], 32)
	p.tube("x_steel", p.bend([Vector3(0.060, -0.040, 0.066), Vector3(0.066, -0.052, 0.110), Vector3(0.068, -0.040, 0.135)], 3), 0.0045, BRIGHT, 7)
	p.on("Lid", KETTLE + Vector3(0, 0.038, 0))
	for s: float in [-1.0, 1.0]:
		p.draw("x_steel", Transform3D(), func(st: SurfaceTool) -> void: FK.sheet(st, 5, 12, func(i: int, j: int) -> Array:
			var a := PI * j / 12.0 - PI * 0.5
			var r := 0.094 * i / 5.0
			return [Vector3(s * cos(a) * r, 0.010 * (1.0 - pow(i / 5.0, 2.0)), sin(a) * r), BRIGHT, Vector2(r, a)], s < 0.0, 0.2))
	p.lathe("x_plastic", Vector3(0, 0.010, 0), [[0.0, 0.0], [0.006, 0.0], [0.005, 0.008], [0.011, 0.014], [0.009, 0.022], [0.0, 0.024]], 12, Color(0.10, 0.10, 0.11, 0.5))
	# what it throws out
	p.on("Pop", Vector3.ZERO, true)
	for i in 30:
		var s := rng.randf()
		var x := rng.randf_range(-0.15, 0.15)
		var z := rng.randf_range(-0.12, 0.12)
		Market.popped(p, "fx_popcorn", Vector3(x, 0.215 + _hill(x, z), z), 0.017 + 0.004 * s, float(i) / 30.0)
	p.on("")
	# a scoop hung at the side
	p.tube("x_steel", [Vector3(-w * 0.5 - 0.004, 0.115, 0.05), Vector3(-w * 0.5 - 0.016, 0.115, 0.05), Vector3(-w * 0.5 - 0.018, 0.122, 0.05)], 0.003, BRIGHT, 6)
	p.lathe("x_steel", _lay(Vector3(0, -1, 0), Vector3(-w * 0.5 - 0.016, 0.112, 0.05)), FK.curve([[0.005, 0.0, BRIGHT], [0.005, 0.030], [0.014, 0.040], [0.0165, 0.080, BRIGHT, false, true]], 2) + [[0.0145, 0.080, BRIGHT], [0.0125, 0.042], [0.0, 0.040]], 14)


static func _hill(x: float, z: float) -> float:
	return 0.030 + 0.100 * exp(-(x * x * 26.0 + z * z * 34.0)) + 0.009 * sin(x * 61.0 + z * 23.0) * cos(z * 57.0)


# ---------------------------------------------------------------- cotton candy

static func _cotton_candy(p) -> void:
	var pink := Color(0.90, 0.46, 0.58, 1.0)
	var y0 := 0.225
	# a drum on feet, a badge on it, two switches
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		p.lathe("x_ware_rubber", Vector3(cos(a) * 0.150, 0, sin(a) * 0.150), [[0.0, 0.0], [0.018, 0.0], [0.016, 0.016], [0.0, 0.016]], 12, Color(0.12, 0.12, 0.13))
	p.lathe("x_ware_enamel", Vector3(0, 0.014, 0), FK.curve([[0.0, 0.0, pink], [0.180, 0.0, pink, false, true], [0.195, 0.014], [0.198, 0.090], [0.190, 0.170], [0.165, 0.200], [0.130, 0.206, pink, false, true], [0.120, 0.214]], 3), 44)
	for y: float in [0.030, 0.186]:
		p.hoop("x_steel", Vector3(0, y, 0), 0.198 if y < 0.1 else 0.194, 0.0042, BRIGHT, 44, 6)
	p.label("spun", Transform3D(), func(_y: float) -> float: return 0.2000, 0.058, 0.160, 0.86, 0.35, 0.0012, 18, 2)
	for s: float in [-1.0, 1.0]:
		var a := PI * 0.5 + s * 1.20
		p.lathe("x_plastic", _lay(Vector3(cos(a), 0, sin(a)), Vector3(cos(a) * 0.197, 0.108, sin(a) * 0.197)), [[0.020, 0.0, Color(0.93, 0.90, 0.84, 0.5)], [0.020, 0.008], [0.016, 0.022], [0.0, 0.024]], 18)
	# the pan
	p.lathe("x_ware_sheet", Vector3(0, y0, 0), FK.curve([[0.110, 0.0, BRIGHT], [0.215, 0.006, BRIGHT], [0.262, 0.036], [0.280, 0.120, BRIGHT, false, true]], 3) + [[0.292, 0.126, BRIGHT], [0.294, 0.134], [0.284, 0.138], [0.274, 0.130]] + FK.curve([[0.272, 0.118, BRIGHT], [0.255, 0.042], [0.210, 0.014], [0.0, 0.010]], 3), 52)
	p.on("Head", Vector3(0, y0 + 0.012, 0))   # (the head that spins the sugar out through its slots)
	p.lathe("x_steel", Vector3.ZERO, FK.curve([[0.048, 0.0, BRIGHT], [0.050, 0.004], [0.050, 0.046], [0.044, 0.054, BRIGHT, false, true], [0.020, 0.054], [0.018, 0.046], [0.0, 0.044]], 1), 28)
	for i in 18:
		var a := TAU * i / 18.0
		p.board("x_iron", Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 0.0502, 0.025, sin(a) * 0.0502)), Vector3(0.0018, 0.026, 0.005), Color(0.18, 0.16, 0.16), 0.0004, 1)
	# sugar already caught along the pan's wall
	p.on("")
	for i in 11:
		var a := TAU * i / 11.0 + 0.2
		p.egg("fx_floss", Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 0.236, y0 + 0.052, sin(a) * 0.236)), Vector3(0.026, 0.022, 0.066), Color(0.99, 0.70, 0.80, 0.9), 6, 9, func(d: Vector3) -> float: return 0.12 * sin(d.x * 9.0 + i) * cos(d.z * 8.0))
	# flying threads of it
	p.on("Threads", Vector3(0, y0 + 0.060, 0), true)
	for i in 42:
		var a: float = i * 2.399963
		var r := 0.085 + 0.125 * fposmod(i * 0.618, 1.0)
		p.fly("fx_sugar", Vector3(cos(a) * r, 0.030 * fposmod(i * 0.37, 1.0), sin(a) * r), fposmod(i * 0.381, 1.0), func(st: SurfaceTool) -> void: FK.egg(st, Vector3(0.0055, 0.0045, 0.020), Color(1.0, 0.74, 0.84, 1.0), 4, 6, 0.2))
	# what everybody came for, on its paper cone
	p.on("Floss", Vector3(0, y0 + 0.030, 0))
	p.lathe("shop_paper", Vector3.ZERO, [[0.004, 0.030, Color(0.96, 0.94, 0.90, 1.0)], [0.016, 0.130], [0.030, 0.240]], 20)
	p.hoop("shop_paper", Vector3(0, 0.092, 0), 0.0125, 0.0008, Color(0.86, 0.30, 0.40, 1.0), 16, 4)
	var lumps := [[0.0, 0.335, 0.0, 0.140, 0.150], [0.070, 0.290, 0.030, 0.088, 0.080], [-0.072, 0.300, 0.020, 0.090, 0.082], [0.010, 0.285, -0.075, 0.088, 0.080], [0.000, 0.300, 0.078, 0.086, 0.078],
			[0.050, 0.400, 0.030, 0.082, 0.078], [-0.045, 0.415, -0.020, 0.080, 0.080], [0.000, 0.455, 0.010, 0.068, 0.068], [0.010, 0.235, 0.0, 0.070, 0.045]]
	for i in lumps.size():
		var l: Array = lumps[i]
		p.egg("fx_floss", Vector3(l[0], l[1], l[2]), Vector3(l[3], l[4], l[3]), Color(0.99, 0.66, 0.78, 0.9).lerp(Color(1.0, 0.80, 0.87, 1.0), fposmod(i * 0.618, 1.0)), 9, 14, func(d: Vector3) -> float: return 0.07 * sin(d.x * 7.0 + i * 2.0) * cos(d.y * 6.0 + i) + 0.04 * sin(d.z * 11.0 - d.y * 5.0))
	p.on("")
	# a sign on a wire: a halo and a pair of horns to fight over it
	p.tube("x_steel", p.bend([Vector3(0.283, 0.352, 0.060), Vector3(0.292, 0.430, 0.062), Vector3(0.284, 0.500, 0.062)], 4), 0.0038, BRIGHT, 7)
	var tag := Transform3D(Basis(Vector3.UP, 0.10), Vector3(0.268, 0.545, 0.070))
	p.board("x_lacquer", tag, Vector3(0.190, 0.098, 0.009), Color(0.96, 0.94, 0.88), 0.003)
	p.card("on_a_stick", tag * Transform3D(Basis(), Vector3(0, 0, 0.0052)), Vector2(0.180, 0.088), 0.7)


# ---------------------------------------------------------------- the ducks

static func _ducks(p) -> void:
	var R := 0.350
	var H := 0.235
	# a tub of staves, red and cream by turns, two brass hoops
	var n := 24
	for i in n:
		var a := TAU * i / n
		var out := Vector3(cos(a), 0, sin(a))
		p.board("x_lacquer", Transform3D(Basis(Vector3(-out.z, 0, out.x), Vector3.UP, -out) , out * (R - 0.010) + Vector3(0, H * 0.5, 0)), Vector3(TAU * R / n + 0.0005, H, 0.020), RED if i % 2 == 0 else CREAM, 0.003, 1)
	for y: float in [0.045, 0.185]:
		p.hoop("x_steel", Vector3(0, y, 0), R + 0.0012, 0.0050, BRASS, 48, 6)
	p.disc("x_stave", Vector3(0, 0.012, 0), R - 0.018, PINE, 32, false)
	p.disc("fx_water", Vector3(0, H - 0.050, 0), R - 0.019, Color(0.16, 0.55, 0.66, 1.0), 48)
	p.hoop("x_moist", Vector3(0, H - 0.0495, 0), R - 0.0195, 0.0022, Color(0.86, 0.95, 0.97, 0.9), 48, 5)
	var board := Transform3D(Basis(Vector3.RIGHT, -0.04), Vector3(0, 0.122, R + 0.010))
	p.board("x_lacquer", board, Vector3(0.250, 0.105, 0.010), CREAM, 0.004)
	p.card("hook_a_duck", board * Transform3D(Basis(), Vector3(0, 0, 0.0057)), Vector2(0.240, 0.096), 0.6)
	# a pole with a line and a hook, across the rim
	var a0 := Vector3(-0.395, 0.246, 0.115)
	var b0 := Vector3(0.300, 0.290, -0.255)
	p.tube("x_wood", [a0, a0.lerp(b0, 0.4) , b0], [0.0085, 0.0070, 0.0045], PINE.darkened(0.1), 9)
	p.tube("x_leather", [a0.lerp(b0, 0.01), a0.lerp(b0, 0.17)], 0.0105, Color(0.36, 0.20, 0.12), 10)
	p.tube("x_moist", [b0, b0 + Vector3(0.004, -0.050, 0.003), b0 + Vector3(0.0, -0.075, 0.0)], 0.0012, Color(0.94, 0.93, 0.88, 0.1), 4)
	var hook := []
	for i in 9:
		var a := PI * 0.5 - PI * 1.35 * i / 8.0
		hook.append(b0 + Vector3(cos(a) * 0.011 + 0.0, -0.091 + sin(a) * 0.011 + 0.004, 0))
	p.tube("x_steel", hook, 0.0020, BRASS, 6)
	# and who swims in it
	var cols := [Color(0.99, 0.80, 0.14), Color(0.99, 0.80, 0.14), Color(0.86, 0.14, 0.11), Color(0.99, 0.80, 0.14), Color(0.97, 0.97, 0.94)]
	for i in DUCKS:
		var a := TAU * i / DUCKS + 0.9
		var r := 0.205 if i % 2 == 0 else 0.135
		p.on("Duck%d" % i, Transform3D(Basis(Vector3.UP, -a - 0.25), Vector3(cos(a) * r, H - 0.052, sin(a) * r)))
		_duck(p, "fx_duck_%d" % i, cols[i], 1 if i == 4 else (2 if i == 2 else 0))
	p.on("")


# A bath duck looking along +z, floating with its foot a little under y 0. what: 1 a halo, 2 horns.
static func _duck(p, bucket: String, col: Color, what: int) -> void:
	var c := Color(col, 0.8)
	p.egg(bucket, Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0, 0.022, 0)), Vector3(0.038, 0.032, 0.052), c, 9, 14, func(d: Vector3) -> float: return 0.42 * smoothstep(-0.55, -1.0, d.z) * smoothstep(-0.3, 0.8, d.y + 0.35) - 0.10 * smoothstep(-0.4, -1.0, d.y))
	p.egg(bucket, Vector3(0, 0.072, 0.026), Vector3(0.0265, 0.0255, 0.0265), c, 9, 14)
	for s: float in [-1.0, 1.0]:
		p.egg(bucket, Transform3D(Basis(Vector3.UP, s * 0.16) * Basis(Vector3.RIGHT, 0.30), Vector3(s * 0.0355, 0.030, -0.006)), Vector3(0.0085, 0.0165, 0.0285), c, 6, 10)
		p.egg(bucket, Vector3(s * 0.0115, 0.079, 0.0480), Vector3(0.0042, 0.0052, 0.0030), Color(0.05, 0.05, 0.06, 1.0), 6, 8)
		p.egg(bucket, Vector3(s * 0.0105, 0.0812, 0.0505), Vector3(0.0013, 0.0015, 0.0010), Color(1.0, 1.0, 1.0, 1.0), 4, 6)
	var beak := Color(0.96, 0.46, 0.10, 0.7)
	p.egg(bucket, Vector3(0, 0.0700, 0.0545), Vector3(0.0125, 0.0036, 0.0125), beak, 6, 10)
	p.egg(bucket, Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0, 0.0660, 0.0515)), Vector3(0.0105, 0.0030, 0.0095), beak.darkened(0.12), 5, 10)
	if what == 1:
		p.hoop(bucket, Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, 0.110, 0.022)), 0.0165, 0.0026, Color(0.97, 0.76, 0.24, 1.0), 20, 6)
		p.tube(bucket, [Vector3(0, 0.095, 0.010), Vector3(0, 0.107, 0.006)], 0.0012, Color(0.97, 0.76, 0.24, 1.0), 4)
	elif what == 2:
		for s: float in [-1.0, 1.0]:
			p.draw(bucket, Transform3D(Basis(Vector3.BACK, -s * 0.35), Vector3(s * 0.0125, 0.0915, 0.022)), func(st: SurfaceTool) -> void: FK.sweep(st, [Vector3.ZERO, Vector3(s * 0.002, 0.010, 0), Vector3(-s * 0.001, 0.021, 0)], [0.0060, 0.0042, 0.0006], Color(0.16, 0.08, 0.08, 0.8), 8, 0.2))


# ---------------------------------------------------------------- ring toss

static func _ring_toss(p) -> void:
	# a crate of bottles, stepped like a stand, a painted board behind it
	var w := 0.50
	for x: float in [-1.0, 1.0]:
		p.board("x_lacquer", Vector3(x * (w * 0.5 - 0.009), 0.068, 0.0), Vector3(0.018, 0.136, 0.330), BLUE, 0.005, 2)
	p.board("x_lacquer", Vector3(0, 0.068, 0.156), Vector3(w - 0.037, 0.136, 0.018), CREAM, 0.005)
	p.board("x_lacquer", Vector3(0, 0.068, -0.156), Vector3(w - 0.037, 0.136, 0.018), BLUE, 0.005)
	p.board("x_stave", Vector3(0, 0.052, 0), Vector3(w - 0.038, 0.012, 0.292), PINE, 0.002)
	p.card("three_rings", Vector3(0, 0.068, 0.1660), Vector2(0.420, 0.118), 0.6)
	for x: float in [-0.155, 0.155]:
		p.board("x_stave", Vector3(x, 0.230, -0.176), Vector3(0.026, 0.300, 0.018), WALNUT, 0.004, 1)
	p.plate("x_lacquer", Vector3(0, 0.325, -0.158), Coffee._arch(0.440, 0.150), 0.016, RED)
	p.card("ring_sign", Vector3(0, 0.392, -0.1492), Vector2(0.390, 0.110), 0.6)
	Coffee.halo(p, Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(-0.118, 0.500, -0.158)), 0.030)
	for q: float in [-1.0, 1.0]:
		Coffee.horn(p, "x_enamel", Transform3D(Basis(), Vector3(0.118 + q * 0.018, 0.462, -0.158)), 0.046, q, Color(0.16, 0.10, 0.10, 1.0))
	var cols := [Color(0.13, 0.42, 0.28, 1.0), Color(0.62, 0.13, 0.12, 1.0), Color(0.80, 0.52, 0.12, 1.0), Color(0.12, 0.30, 0.52, 1.0)]
	for i in 4:
		for j in 2:
			var at := Vector3(-0.165 + i * 0.110, 0.058, 0.055 - j * 0.095)
			var c: Color = cols[(i + j * 2) % 4]
			p.lathe("x_glaze", at, FK.curve([[0.0, 0.0, c], [0.030, 0.0, c, false, true], [0.033, 0.006], [0.033, 0.110], [0.026, 0.142], [0.0135, 0.170], [0.0125, 0.222, c, false, true], [0.0155, 0.224, c, false, true], [0.0155, 0.236], [0.0115, 0.238]], 2) + [[0.0085, 0.236, c.darkened(0.5)], [0.0085, 0.220, c.darkened(0.7)], [0.0, 0.218]], 18)
			p.label("bottle", Transform3D(Basis(), at), func(_y: float) -> float: return 0.0332, 0.040, 0.092, 0.85, 0.7, 0.0008, 8, 1)
	_hoop(p, Transform3D(Basis(Vector3.BACK, 0.10), Vector3(-0.165, 0.190, -0.040)), Color(0.95, 0.74, 0.16, 0.7))   # (somebody did it once)
	_hoop(p, Transform3D(Basis(Vector3.RIGHT, 0.0), PEG + Vector3(0.004, -0.0053, -0.007)), Color(0.18, 0.50, 0.74, 0.7))
	p.on("Ring", PEG + Vector3(0, 0.0065, -0.010))
	_hoop(p, Transform3D(), Color(0.84, 0.15, 0.12, 0.7))
	p.on("")
	p.board("x_stave", Vector3(-0.301, 0.1320, 0.040), Vector3(0.102, 0.009, 0.112), PINE, 0.003)   # (the shelf they lie on)
	for z: float in [0.004, 0.076]:
		p.board("x_stave", Transform3D(Basis(Vector3.BACK, 0.78), Vector3(-0.283, 0.098, z)), Vector3(0.010, 0.088, 0.012), WALNUT, 0.002, 1)


static func _hoop(p, q: Transform3D, col: Color) -> void:
	p.hoop("x_plastic", q, 0.0420, 0.0058, col, 28, 8)


# ---------------------------------------------------------------- the little high striker

static func _striker(p) -> void:
	p.board("x_lacquer", Vector3(0, 0.024, 0.060), Vector3(0.360, 0.048, 0.420), RED, 0.008)
	p.board("x_lacquer", Vector3(0, 0.051, 0.060), Vector3(0.330, 0.006, 0.390), CREAM, 0.002)
	# the tower: a board with its scale, two side strips, a slot up the middle for the puck's wire
	p.board("x_lacquer", Vector3(0, 0.500, -0.090), Vector3(0.200, 0.900, 0.024), BLUE, 0.006, 1)
	p.card("strike", Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.480, -0.0775)), Vector2(0.790, 0.182), 0.6)   # (printed lying down: its foot to the left)
	for x: float in [-1.0, 1.0]:
		p.board("x_lacquer", Vector3(x * 0.106, 0.500, -0.084), Vector3(0.014, 0.905, 0.040), Color(0.90, 0.66, 0.22), 0.004, 1)
		p.board("x_stave", Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(x * 0.070, 0.180, -0.155)), Vector3(0.024, 0.340, 0.016), WALNUT, 0.004, 1)
	for i in 8:
		var y := 0.120 + i * 0.106
		for x: float in [-1.0, 1.0]:
			bulbs(p, Vector3(x * 0.106, y, -0.064), Vector3(x * 0.106, y, -0.064), 1, Vector3.BACK, i, 0.0062)
	p.tube("x_steel", [Vector3(0, 0.052, -0.056), Vector3(0, 0.915, -0.056)], 0.0030, BRIGHT, 6)
	# the bell, between a halo and horns
	p.plate("x_lacquer", Vector3(0, 0.945, -0.090), Coffee._arch(0.240, 0.090), 0.020, RED)
	p.on("Bell", Vector3(0, 0.962, -0.052))
	p.lathe("x_steel", Vector3.ZERO, FK.curve([[0.052, -0.026, BRASS, false, true], [0.050, -0.018], [0.041, 0.012], [0.022, 0.026], [0.0, 0.029]], 3), 28)
	p.lathe("x_steel", Vector3.ZERO, [[0.0, 0.020, BRASS], [0.036, 0.008], [0.050, -0.026]], 28)
	p.lathe("x_steel", Vector3(0, 0.028, 0), [[0.0065, 0.0, BRASS], [0.0065, 0.006], [0.0, 0.009]], 10)
	p.on("")
	Coffee.halo(p, Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(-0.064, 1.050, -0.090)), 0.026)
	for q: float in [-1.0, 1.0]:
		Coffee.horn(p, "x_enamel", Transform3D(Basis(), Vector3(0.064 + q * 0.015, 1.010, -0.090)), 0.042, q, Color(0.16, 0.10, 0.10, 1.0))
	p.on("Puck", Vector3(0, 0.090, -0.056))
	p.lathe("x_plastic", Vector3.ZERO, FK.curve([[0.004, -0.018, Color(0.86, 0.14, 0.11, 0.8)], [0.020, -0.018, Color(0.86, 0.14, 0.11, 0.8), false, true], [0.024, -0.008], [0.024, 0.008], [0.020, 0.018, Color(0.86, 0.14, 0.11, 0.8), false, true], [0.004, 0.018]], 2), 20)
	p.hoop("x_steel", Vector3.ZERO, 0.0242, 0.0024, BRASS, 20, 6)
	# the pad, and the mallet that lies on it
	p.on("Pad", Vector3(0, 0.054, 0.120))
	p.lathe("x_ware_rubber", Vector3.ZERO, FK.curve([[0.060, 0.0], [0.062, 0.006], [0.058, 0.018], [0.030, 0.023], [0.0, 0.024]], 2), 28, Color(0.14, 0.14, 0.15))
	p.on("Mallet", Transform3D(Basis(Vector3.UP, 0.55), Vector3(0.115, 0.056, 0.215)))
	# (its axis is the end of the handle; the head reaches the pad)
	p.tube("x_wood", [Vector3(0, 0.020, 0), Vector3(0, 0.026, -0.090), Vector3(0, 0.030, -0.180)], [0.0085, 0.0072, 0.0078], PINE, 10)
	p.lathe("x_wood", _lay(Vector3.RIGHT, Vector3(-0.045, 0.030, -0.180)), FK.curve([[0.0, 0.0, WALNUT], [0.026, 0.0, WALNUT, false, true], [0.029, 0.006], [0.029, 0.084], [0.026, 0.090, WALNUT, false, true], [0.0, 0.090]], 2), 22)
	for x: float in [-0.030, 0.030]:
		p.hoop("x_steel", Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, 0.030, -0.180)), 0.0292, 0.0022, BRASS, 22, 5)
	p.on("")


# ---------------------------------------------------------------- balloons

static func _balloons(p) -> void:
	# a little sandbag to hold them down
	var sack := Color(0.80, 0.66, 0.42, 1.0)
	p.lathe("x_cloth", Vector3.ZERO, FK.curve([[0.0, 0.0, sack], [0.075, 0.0, sack, false, true], [0.094, 0.026], [0.088, 0.068], [0.052, 0.104], [0.022, 0.118, sack, false, true], [0.030, 0.140], [0.038, 0.156, sack, false, true]], 3) + [[0.030, 0.154, sack], [0.0, 0.120, sack]], 24, Color.WHITE, func(v: float, a: float) -> float: return 1.0 + 0.03 * sin(a * 7.0 + v * 5.0) * smoothstep(0.3, 0.8, v) + 0.015 * sin(a * 3.0))
	p.hoop("x_rope", Vector3(0, 0.119, 0), 0.0235, 0.0050, Color(0.70, 0.52, 0.30), 18, 6)
	p.label("hold_on", Transform3D(), func(y: float) -> float: return 0.0945 - 0.10 * absf(y - 0.045), 0.020, 0.074, 0.62, 1.0, 0.0022, 10, 4)
	var cols := [Color(0.84, 0.12, 0.13), Color(0.98, 0.76, 0.14), Color(0.13, 0.45, 0.76), Color(0.96, 0.95, 0.92), Color(0.20, 0.60, 0.34), Color(0.94, 0.42, 0.60), Color(0.52, 0.28, 0.66), Color(0.96, 0.48, 0.12)]
	var at := [Vector3(0.0, 1.300, 0.02), Vector3(0.205, 1.150, 0.045), Vector3(-0.205, 1.170, 0.055), Vector3(0.090, 1.080, 0.190), Vector3(-0.110, 1.050, 0.170), Vector3(-0.130, 1.130, -0.170), Vector3(0.125, 1.190, -0.165), Vector3(0.010, 0.920, 0.060)]
	p.on("Bunch", Vector3(0, 0.125, 0))
	for i in cols.size():
		var top: Vector3 = at[i] - Vector3(0, 0.125, 0)
		var s := 0.94 + 0.10 * fposmod(i * 0.618, 1.0)
		var foot := top - Vector3(0, 0.150 * s, 0)
		var pts := []
		for j in 11:
			var u := j / 10.0
			pts.append(Vector3(foot.x * pow(u, 1.6), foot.y * u, foot.z * pow(u, 1.6)))
		p.tube("fx_string", pts, 0.0016, Color(0.93, 0.92, 0.88, 0.1), 4, false)
		_balloon(p, Transform3D(Basis(Vector3.BACK, -top.x * 0.55) * Basis(Vector3.RIGHT, top.z * 0.55), foot), s, Color(cols[i], 1.0))
		if i == 3:
			p.hoop("fx_balloon", Transform3D(Basis(Vector3.RIGHT, 0.2), foot + Vector3(0.012, 0.300 * s, 0.0)), 0.060, 0.0075, Color(0.97, 0.76, 0.24, 1.0), 26, 7)
		elif i == 0:
			for q: float in [-1.0, 1.0]:
				p.draw("fx_balloon", Transform3D(Basis(Vector3.BACK, -q * 0.45), foot + Vector3(q * 0.050, 0.262 * s, 0.0)), func(st: SurfaceTool) -> void: FK.sweep(st, [Vector3.ZERO, Vector3(q * 0.006, 0.030, 0), Vector3(-q * 0.004, 0.062, 0)], [0.017, 0.012, 0.002], Color(0.62, 0.07, 0.09, 1.0), 9, 0.2))
	p.on("")


static func _balloon(p, q: Transform3D, s: float, col: Color) -> void:   # (from its knot up)
	p.draw("fx_balloon", q, func(st: SurfaceTool) -> void: FK.turn(st, FK.curve([[0.004, 0.0, col], [0.013, 0.012], [0.036, 0.034], [0.078, 0.080], [0.104, 0.140], [0.108, 0.180], [0.094, 0.232], [0.056, 0.268], [0.0, 0.280]], 2).map(func(e: Array) -> Array:
		var o := e.duplicate()
		o[0] = float(e[0]) * s
		o[1] = float(e[1]) * s
		return o), 20, 0.3))
	p.draw("fx_balloon", q, func(st: SurfaceTool) -> void: FK.turn(st, [[0.0, -0.0105, col.darkened(0.15)], [0.012, -0.012], [0.004, -0.003], [0.007, 0.002], [0.003, 0.006]], 10, 0.2))


# ---------------------------------------------------------------- the prize teddy

static func _teddy(p) -> void:
	var fur := Color(0.70, 0.44, 0.24, 1.0)
	var pale := Color(0.93, 0.78, 0.56, 1.0)
	p.egg("fx_plush", Vector3(0, 0.190, 0), Vector3(0.150, 0.178, 0.130), fur, 24, 38, func(d: Vector3) -> float: return -0.06 * smoothstep(0.3, 1.0, d.y) - 0.05 * smoothstep(-0.6, -1.0, d.y))
	p.egg("fx_plush", Vector3(0, 0.182, 0.040), Vector3(0.108, 0.132, 0.100), pale, 22, 34)
	for s: float in [-1.0, 1.0]:   # (its legs out in front, a paler sole)
		p.egg("fx_plush", Transform3D(Basis(Vector3.UP, s * 0.38), Vector3(s * 0.105, 0.062, 0.110)), Vector3(0.062, 0.060, 0.110), fur, 9, 14)
		var sole := Transform3D(Basis(Vector3.UP, s * 0.38), Vector3(s * 0.105, 0.062, 0.110)) * Transform3D(Basis(), Vector3(0, 0.010, 0.082))
		p.egg("fx_plush", sole, Vector3(0.064, 0.068, 0.036), fur, 8, 14)
		p.egg("fx_plush", sole * Transform3D(Basis(), Vector3(0, 0.0, 0.026)), Vector3(0.042, 0.046, 0.016), pale, 7, 12)
		p.on("Arm%d" % (0 if s < 0.0 else 1), Transform3D(Basis(Vector3.BACK, s * 0.52) * Basis(Vector3.RIGHT, -0.42), Vector3(s * 0.128, 0.282, 0.012)))
		p.egg("fx_plush", Vector3(0, -0.072, 0), Vector3(0.047, 0.098, 0.049), fur, 10, 14)
		p.egg("fx_plush", Vector3(0, -0.146, 0.012), Vector3(0.036, 0.032, 0.036), pale, 7, 12)
		p.on("")
	# a prize winner's rosette on its chest
	var ro := Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0.058, 0.232, 0.132))
	for s: float in [-1.0, 1.0]:
		p.plate("shop_paper", ro * Transform3D(Basis(Vector3.BACK, s * 0.26), Vector3(s * 0.008, -0.045, -0.002)), PackedVector2Array([Vector2(-0.011, -0.042), Vector2(0, -0.032), Vector2(0.011, -0.042), Vector2(0.011, 0.030), Vector2(-0.011, 0.030)]), 0.002, Color(0.76, 0.12, 0.12, 1.0))
	p.draw("shop_paper", ro, func(st: SurfaceTool) -> void: FK.sheet(st, 2, 48, func(i: int, j: int) -> Array:
		var a := TAU * (j % 48) / 48.0
		var r := lerpf(0.022, 0.040, i / 2.0)
		return [Vector3(cos(a) * r, sin(a) * r, 0.006 + (0.0035 if j % 2 == 0 else -0.0035) * i * 0.5), Color(0.82, 0.14, 0.13, 1.0), Vector2.ZERO], false, 0.2))
	p.badge("first", ro * Transform3D(Basis(), Vector3(0, 0, 0.0085)), 0.0245, 0.4, 20)
	# its head on a neck that turns
	p.on("Head", Vector3(0, 0.352, 0.010))
	p.egg("fx_plush", Vector3(0, 0.100, 0.006), Vector3(0.132, 0.118, 0.116), fur, 20, 32)
	p.egg("fx_plush", Vector3(0, 0.072, 0.098), Vector3(0.060, 0.046, 0.044), pale, 14, 24)
	p.egg("x_moist", Vector3(0, 0.092, 0.138), Vector3(0.0185, 0.0130, 0.0100), Color(0.10, 0.06, 0.05, 1.0), 7, 12)
	p.tube("x_moist", [Vector3(0, 0.080, 0.1405), Vector3(0, 0.062, 0.1405)], 0.0018, Color(0.16, 0.09, 0.07, 0.2), 5)
	for s: float in [-1.0, 1.0]:
		var smile := []
		for i in 6:
			var a := i / 5.0 * PI * 0.5
			smile.append(Vector3(s * sin(a) * 0.022, 0.062 - 0.010 * sin(a * 2.0) + 0.004 * a, 0.1405 - 0.010 * a * a * 0.4))
		p.tube("x_moist", smile, 0.0018, Color(0.16, 0.09, 0.07, 0.2), 5)
		p.egg("x_moist", Vector3(s * 0.046, 0.122, 0.1075), Vector3(0.0125, 0.0140, 0.0085), Color(0.07, 0.04, 0.03, 1.0), 7, 12)
		p.egg("x_moist", Vector3(s * 0.046 + 0.0035, 0.1275, 0.1150), Vector3(0.0032, 0.0034, 0.0018), Color(1, 1, 1, 1.0), 5, 7)
		p.egg("fx_plush", Transform3D(Basis(Vector3.BACK, -s * 0.45), Vector3(s * 0.098, 0.196, -0.004)), Vector3(0.046, 0.046, 0.024), fur, 8, 14)
		p.egg("fx_plush", Transform3D(Basis(Vector3.BACK, -s * 0.45), Vector3(s * 0.097, 0.193, 0.012)), Vector3(0.030, 0.030, 0.015), pale, 7, 12)
		Coffee.horn(p, "x_enamel", Transform3D(Basis(), Vector3(s * 0.040, 0.203, 0.014)), 0.050, s, Color(0.72, 0.10, 0.10, 1.0))
	Coffee.halo(p, Transform3D(Basis(Vector3.RIGHT, 0.18) * Basis(Vector3.BACK, -0.10), Vector3(0, 0.282, 0.004)), 0.062)
	p.on("")
	# a bow under its chin
	for s: float in [-1.0, 1.0]:
		p.egg("x_yarn", Transform3D(Basis(Vector3.BACK, s * 0.16), Vector3(s * 0.037, 0.350, 0.112)), Vector3(0.040, 0.026, 0.014), Color(0.14, 0.38, 0.62, 1.0), 7, 12, func(d: Vector3) -> float: return -0.35 * smoothstep(0.2, 1.0, -d.x * s))
	p.egg("x_yarn", Vector3(0, 0.350, 0.119), Vector3(0.014, 0.015, 0.012), Color(0.11, 0.31, 0.53, 1.0), 6, 10)


# ---------------------------------------------------------------- the goldfish

static func _goldfish(p) -> void:
	var c := Vector3(0, 0.170, 0)
	var R := 0.165
	# (the bowl: a globe with its top off, a rolled lip)
	var wall := FK.curve([[0.0, 0.006, Color(0.62, 0.74, 0.78, 0.05)], [0.085, 0.004], [0.128, 0.050], [0.1600, 0.115], [0.1650, 0.170], [0.1530, 0.232], [0.1160, 0.282], [0.1120, 0.296]], 3)
	p.lathe("x_glass", Vector3.ZERO, wall + Coffee.inside(wall), 40)
	p.hoop("x_glass", Vector3(0, 0.300, 0), 0.1155, 0.0050, Color(0.80, 0.90, 0.92, 0.3), 40, 7)
	p.disc("fx_pond", Vector3(0, 0.236, 0), 0.1480, Color(0.36, 0.70, 0.78, 0.55), 36)
	# gravel, a castle nobody holds, weed
	p.lathe("x_stoneware", Vector3.ZERO, FK.curve([[0.0, 0.010, Color(0.56, 0.44, 0.60, 0.4)], [0.080, 0.010], [0.122, 0.046, Color(0.56, 0.44, 0.60, 0.4), false, true], [0.080, 0.052], [0.0, 0.058]], 2), 30)
	var rng := _rng(3)
	var g := [Color(0.80, 0.34, 0.44, 0.7), Color(0.38, 0.52, 0.74, 0.7), Color(0.93, 0.88, 0.78, 0.7), Color(0.50, 0.36, 0.62, 0.7)]
	for i in 58:
		var a := i * 2.399963
		var r := 0.116 * sqrt((i + 0.5) / 58.0)
		p.egg("x_moist", Transform3D(Basis(Vector3(0.6, 0.64, 0.48), i * 1.7), Vector3(cos(a) * r, 0.057 - 0.004 * smoothstep(0.07, 0.12, r), sin(a) * r)), Vector3(0.010, 0.0065, 0.0085), g[i % 4], 4, 6)
	var stone := Color(0.72, 0.68, 0.62, 0.4)
	for e: Array in [[-0.024, 0.0, 0.019, 0.090], [0.024, 0.0, 0.019, 0.066]]:
		p.lathe("x_stoneware", Vector3(e[0], 0.052, -0.010), [[e[2], 0.0, stone], [float(e[2]) * 0.92, e[3]], [float(e[2]) * 1.12, float(e[3]) + 0.004], [float(e[2]) * 1.12, float(e[3]) + 0.016], [float(e[2]) * 0.8, float(e[3]) + 0.016], [float(e[2]) * 0.8, float(e[3]) + 0.006], [0.0, float(e[3]) + 0.006]], 14)
	p.block("x_stoneware", Vector3(0.0, 0.076, -0.012), Vector3(0.045, 0.052, 0.022), 0.003, stone, 2)
	p.disc("x_plastic", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.070, -0.0005)), 0.0085, Color(0.10, 0.09, 0.10, 0.1), 12)
	for i in 6:
		var a := [0.55, 0.95, 2.45, 3.6, 4.6, 5.6][i] as float
		var b := Vector3(cos(a) * 0.050, 0.052, sin(a) * 0.042)
		var h := 0.080 + 0.045 * rng.randf()
		p.tube("fx_weed", [b, b + Vector3(0.006, h * 0.35, 0.004), b + Vector3(-0.006, h * 0.7, 0.0), b + Vector3(0.004, h, 0.002)], [Vector2(0.006, 0.0016), Vector2(0.0075, 0.0016), Vector2(0.006, 0.0014), Vector2(0.001, 0.001)], Color(0.20, 0.52, 0.24, 0.5), 6)
	# the ribbon and tag: he was won
	p.hoop("x_yarn", Vector3(0, 0.288, 0), 0.1165, 0.0042, Color(0.78, 0.13, 0.13, 1.0), 36, 6)
	var tag := Transform3D(Basis(Vector3.BACK, 0.10) * Basis(Vector3.RIGHT, 0.10), Vector3(0.018, 0.205, 0.1640))
	p.tube("x_yarn", [Vector3(0.008, 0.286, 0.121), Vector3(0.012, 0.262, 0.146), Vector3(0.020, 0.236, 0.1625)], 0.0014, Color(0.78, 0.13, 0.13, 1.0), 4)
	p.board("shop_paper", tag, Vector3(0.094, 0.056, 0.0016), CREAM, 0.0004)
	p.card("his_name", tag * Transform3D(Basis(), Vector3(0, 0, 0.0012)), Vector2(0.088, 0.050), 0.8)
	# he goes round by the clock (fx_goldie turns what is drawn round this part's y)
	p.on("Fish", Vector3(0, 0.155, 0))
	var here := Transform3D(Basis(), Vector3(0.086, 0, 0))   # (looking along his way round)
	var gold := Color(0.98, 0.46, 0.08, 0.9)
	p.egg("fx_goldie", here, Vector3(0.0175, 0.0240, 0.0370), gold, 9, 14, func(d: Vector3) -> float: return -0.18 * smoothstep(-0.3, -1.0, d.z))
	p.egg("fx_goldie", here * Transform3D(Basis(), Vector3(0, -0.006, 0.004)), Vector3(0.0165, 0.0190, 0.0310), Color(1.0, 0.76, 0.36, 0.9), 8, 12)
	for e: Array in [[Vector3(0, 0.0, -0.030), [Vector2(0, -0.007), Vector2(-0.030, -0.030), Vector2(-0.047, -0.026), Vector2(-0.034, 0.0), Vector2(-0.047, 0.030), Vector2(-0.028, 0.030), Vector2(0, 0.007)]],
			[Vector3(0, 0.018, 0.006), [Vector2(0.012, 0.0), Vector2(0.004, 0.018), Vector2(-0.026, 0.020), Vector2(-0.026, 0.0)]], [Vector3(0, -0.018, -0.006), [Vector2(0.006, 0.002), Vector2(-0.020, 0.004), Vector2(-0.022, -0.014)]]]:
		var o := PackedVector2Array(e[1])
		p.plate("fx_goldie", here * Transform3D(Basis(Vector3.UP, -PI * 0.5), e[0]), o, 0.0024, Color(1.0, 0.62, 0.20, 0.5))
	for s: float in [-1.0, 1.0]:
		p.plate("fx_goldie", here * Transform3D(Basis(Vector3.UP, -PI * 0.5 + s * 0.6), Vector3(s * 0.0165, -0.006, 0.006)), PackedVector2Array([Vector2(0.004, 0.004), Vector2(-0.018, 0.008), Vector2(-0.020, -0.006), Vector2(0.002, -0.005)]), 0.0020, Color(1.0, 0.62, 0.20, 0.5))
		p.egg("fx_goldie", here * Transform3D(Basis(), Vector3(s * 0.0130, 0.006, 0.0240)), Vector3(0.0055, 0.0068, 0.0065), Color(0.98, 0.97, 0.93, 1.0), 6, 9)
		p.egg("fx_goldie", here * Transform3D(Basis(), Vector3(s * 0.0165, 0.0065, 0.0262)), Vector3(0.0032, 0.0044, 0.0042), Color(0.05, 0.04, 0.05, 1.0), 5, 8)
	p.on("Splash", Vector3(0, 0.238, 0), true)
	for i in 26:
		var a := i * 2.399963
		var r := 0.030 + 0.070 * fposmod(i * 0.618, 1.0)
		p.fly("fx_drops", Vector3(cos(a) * r, 0, sin(a) * r), fposmod(i * 0.381, 1.0), func(st: SurfaceTool) -> void: FK.egg(st, Vector3(0.0052, 0.0068, 0.0052), Color(0.72, 0.90, 0.96, 1.0), 5, 7, 0.2))
	p.on("")


# ---------------------------------------------------------------- the roll of tickets

static func _tickets(p) -> void:
	p.board("x_lacquer", Vector3(0, 0.012, -0.030), Vector3(0.200, 0.024, 0.210), RED, 0.005)
	for x: float in [-1.0, 1.0]:
		p.plate("x_ware_enamel", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x * 0.072, 0.024, -0.010)), PackedVector2Array([Vector2(-0.070, 0.0), Vector2(0.050, 0.0), Vector2(0.024, 0.150), Vector2(0.020, 0.190), Vector2(0.0, 0.206), Vector2(-0.020, 0.190), Vector2(-0.024, 0.150)]), 0.008, BLUE)
		p.lathe("x_steel", _lay(Vector3(x, 0, 0), ROLL_AT + Vector3(x * 0.076, 0, -0.010)), [[0.0140, 0.0, BRASS], [0.0140, 0.008], [0.0, 0.012]], 16)
	var sign := Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, 0.335, -0.100))
	p.board("x_stave", Vector3(0, 0.170, -0.112), Vector3(0.024, 0.300, 0.014), WALNUT, 0.003, 1)
	p.board("x_lacquer", sign, Vector3(0.230, 0.120, 0.012), CREAM, 0.004)
	p.card("tickets", sign * Transform3D(Basis(), Vector3(0, 0, 0.0068)), Vector2(0.218, 0.108), 0.6)
	p.on("Roll", ROLL_AT + Vector3(0, 0, -0.010))
	var paper := Color(0.86, 0.34, 0.26, 1.0)
	p.lathe("shop_paper", _lay(Vector3.RIGHT, Vector3(-0.044, 0, 0)), [[ROLL_R, 0.0, paper], [ROLL_R, 0.088]], 40)
	for s: float in [-1.0, 1.0]:   # (its two ends: turn upon turn of paper)
		p.draw("shop_paper", _lay(Vector3(s, 0, 0), Vector3(s * 0.044, 0, 0)), func(st: SurfaceTool) -> void: FK.sheet(st, 13, 40, func(i: int, j: int) -> Array:
			var a := TAU * (j % 40) / 40.0
			var r := lerpf(0.026, ROLL_R, i / 13.0)
			return [Vector3(cos(a) * r, 0.0010 * (i % 2), sin(a) * r), paper.lerp(Color(0.97, 0.88, 0.78, 1.0), 0.65 * (i % 2)), Vector2.ZERO], false, 0.2))
		p.lathe("shop_paper", _lay(Vector3(s, 0, 0), Vector3(s * 0.0445, 0, 0)), [[0.026, 0.0, Color(0.62, 0.46, 0.30, 1.0)], [0.026, 0.003], [0.012, 0.003], [0.012, -0.004]], 20)
	for i in 4:   # (something to see it turn by)
		var a := TAU * i / 4.0 + 0.4
		p.draw("shop_print", Transform3D(), func(st: SurfaceTool) -> void: FK.sheet(st, 6, 1, func(m: int, j: int) -> Array:
			var b := a + 0.62 * m / 6.0
			return [Vector3((j - 0.5) * 0.084, cos(b) * (ROLL_R + 0.0008), sin(b) * (ROLL_R + 0.0008)), Color(1, 1, 1, 0.8), p.sheet_uv("soul", j, 1.0 - m / 6.0)], true, 0.2))
	for i in TICKETS:   # (the strip's tickets, each its own; where they go: strip())
		p.on("T%d" % i, strip(3.0 - 0.5 - i), i >= 3)
		p.board("shop_paper", Vector3.ZERO, Vector3(0.0860, TICKET - 0.0012, 0.0009), Color(0.96, 0.84, 0.70, 1.0), 0.0002, 0)
		p.card("soul", Vector3(0, 0, 0.0008), Vector2(0.0840, TICKET - 0.004), 0.8)
	p.on("")


# Where a ticket is that has come `n` tickets' lengths off the roll: over its front and down, along the ground from there.
static func strip(n: float) -> Transform3D:
	var s := n * TICKET
	var r := ROLL_R + 0.0012
	var top := ROLL_AT + Vector3(0, 0, -0.010)
	if s < r * PI * 0.5:   # (still lying on the roll: from its top a quarter round to its front)
		var a := s / r
		return Transform3D(Basis(Vector3.RIGHT, a - PI * 0.5), top + Vector3(0, cos(a) * r, sin(a) * r))
	s -= r * PI * 0.5
	var bend := 0.045
	var fall := top.y - bend - 0.002
	if s < fall:
		return Transform3D(Basis(), top + Vector3(0, -s, r))
	s -= fall
	if s < bend * PI * 0.5:   # (turned out along the ground, its print still up)
		var a := s / bend
		return Transform3D(Basis(Vector3.RIGHT, -a), Vector3(0, 0.002 + bend * (1.0 - sin(a)), top.z + r + bend * (1.0 - cos(a))))
	s -= bend * PI * 0.5
	return Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.002, top.z + r + bend + s))


# ---------------------------------------------------------------- the fortune-teller

static func _fortune(p) -> void:
	var w := 0.60
	var d := 0.52
	var dark := Color(0.30, 0.07, 0.11)
	var gold := Color(0.86, 0.64, 0.26)
	# a cabinet: plinth, a paneled lower half, posts, a head with its name on it
	p.board("x_lacquer", Vector3(0, 0.045, 0), Vector3(w + 0.050, 0.090, d + 0.050), dark.darkened(0.25), 0.010)
	p.board("x_lacquer", Vector3(0, 0.400, 0), Vector3(w, 0.620, d), dark, 0.008, 1)
	for z: float in [-1.0, 1.0]:
		for x: float in [-1.0, 1.0]:
			p.lathe("x_ware_sheet", Vector3(x * (w * 0.5 + 0.002), 0.090, z * (d * 0.5 + 0.002)), FK.curve([[0.026, 0.0, gold], [0.026, 0.020], [0.016, 0.034], [0.016, 0.560], [0.026, 0.590], [0.026, 0.620]], 1), 14)
	p.board("x_lacquer", Vector3(0, 0.722, 0.0), Vector3(w + 0.060, 0.030, d + 0.060), gold, 0.007)
	p.board("x_lacquer", Vector3(0, 0.430, d * 0.5 + 0.004), Vector3(0.440, 0.420, 0.012), dark.lightened(0.10), 0.005)
	p.card("ask", Vector3(0, 0.475, d * 0.5 + 0.0108), Vector2(0.330, 0.300), 0.6)
	# the window's posts, its panes, a curtain behind
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			p.board("x_lacquer", Vector3(x * (w * 0.5 - 0.016), 1.070, z * (d * 0.5 - 0.016)), Vector3(0.034, 0.670, 0.034), dark, 0.005, 1)
		DG.pane(p.k, Vector3(x * (w * 0.5 - 0.010), 1.070, 0), Vector3(0, 0, -x * (d * 0.5 - 0.033)), Vector3(0, 0.334, 0))
	DG.pane(p.k, Vector3(0, 1.070, d * 0.5 - 0.010), Vector3(w * 0.5 - 0.033, 0, 0), Vector3(0, 0.334, 0))
	p.board("x_lacquer", Vector3(0, 1.070, -d * 0.5 + 0.008), Vector3(w - 0.034, 0.670, 0.012), dark.darkened(0.3), 0.002)
	p.draw("x_cloth", Vector3(0, 0, -d * 0.5 + 0.046), func(st: SurfaceTool) -> void: FK.sheet(st, 5, 56, func(i: int, j: int) -> Array:
		var u := j / 56.0
		var v := i / 5.0
		return [Vector3((u - 0.5) * (w - 0.040), 0.738 + 0.664 * v, 0.016 * sin(u * TAU * 7.0) * (1.0 - 0.35 * v) + 0.010 * sin(u * 31.0)), Color(0.34, 0.12, 0.46, 0.3).lerp(Color(0.22, 0.07, 0.32, 0.3), 0.5 - 0.5 * sin(u * TAU * 7.0)), Vector2(u * 1.4, v * 0.66)], false, 0.2))
	# the head
	p.board("x_lacquer", Vector3(0, 1.422, 0.0), Vector3(w + 0.060, 0.034, d + 0.060), gold, 0.007)
	p.board("x_lacquer", Vector3(0, 1.500, 0.0), Vector3(w + 0.010, 0.124, d + 0.010), dark, 0.006)
	p.card("imp_knows", Vector3(0, 1.500, d * 0.5 + 0.0062), Vector2(0.530, 0.104), 0.5)
	p.board("x_lacquer", Vector3(0, 1.574, 0.0), Vector3(w + 0.050, 0.026, d + 0.050), gold, 0.007)
	p.plate("x_lacquer", Vector3(0, 1.586, d * 0.5 - 0.020), Coffee._arch(0.420, 0.120), 0.024, dark)
	for q: float in [-1.0, 1.0]:
		Coffee.horn(p, "x_enamel", Transform3D(Basis(), Vector3(q * 0.075, 1.690, d * 0.5 - 0.020)), 0.115, q, Color(0.80, 0.56, 0.20, 1.0))
	p.on("Eye", Vector3(0, 1.636, d * 0.5 - 0.007))   # (an eye over the door, which opens for business)
	p.egg("x_moist", Vector3.ZERO, Vector3(0.034, 0.034, 0.012), Color(0.98, 0.86, 0.36, 1.0), 9, 18)
	p.egg("x_moist", Vector3(0, 0, 0.0075), Vector3(0.0065, 0.026, 0.0070), Color(0.08, 0.03, 0.04, 1.0), 8, 10)
	p.on("")
	for y: float in [1.422]:
		bulbs(p, Vector3(-0.290, y, d * 0.5 + 0.030), Vector3(0.290, y, d * 0.5 + 0.030), 11, Vector3.BACK, 0, 0.010)
	for x: float in [-1.0, 1.0]:
		bulbs(p, Vector3(x * (w * 0.5 - 0.016), 0.790, d * 0.5 + 0.001), Vector3(x * (w * 0.5 - 0.016), 1.360, d * 0.5 + 0.001), 9, Vector3.BACK, 1, 0.0085)
	# a table with a cloth, and the ball
	p.board("x_lacquer", Vector3(0, 0.752, 0.060), Vector3(w - 0.060, 0.030, 0.300), Color(0.18, 0.06, 0.10), 0.006)
	p.lathe("x_ware_sheet", Vector3(0, 0.767, 0.110), FK.curve([[0.0, 0.0, gold], [0.058, 0.0, gold, false, true], [0.054, 0.012], [0.034, 0.024], [0.048, 0.042, gold, false, true], [0.040, 0.044]], 2), 24)
	p.on("Ball", Vector3(0, 0.874, 0.110))
	p.egg("fx_ball", Vector3.ZERO, Vector3(0.076, 0.076, 0.076), Color(0.96, 0.42, 0.20, 1.0), 14, 24)
	# the imp, down to the waist
	p.on("Imp", Vector3(0, 0.770, -0.060))
	var skin := Color(0.72, 0.13, 0.12, 0.45)
	p.lathe("x_cloth", Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.66)), Vector3.ZERO), FK.curve([[0.105, 0.0, Color(0.14, 0.13, 0.22, 0.2)], [0.128, 0.110], [0.140, 0.190], [0.090, 0.250], [0.040, 0.268]], 3), 26)
	p.plate("shop_paper", Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, 0.180, 0.092)), PackedVector2Array([Vector2(0, -0.110), Vector2(0.034, 0.060), Vector2(-0.034, 0.060)]), 0.003, CREAM)
	for i in 3:
		p.lathe("x_steel", _lay(Vector3(0, -0.10, 1).normalized(), Vector3(0, 0.110 + i * 0.038, 0.0945 - 0.003 * i)), [[0.006, 0.0, BRASS], [0.005, 0.003], [0.0, 0.004]], 8)
	for s: float in [-1.0, 1.0]:   # (bow tie; a lapel in gold braid)
		p.egg("x_yarn", Vector3(s * 0.024, 0.250, 0.078), Vector3(0.024, 0.014, 0.008), Color(0.86, 0.62, 0.18, 1.0), 6, 10)
		p.tube("x_steel", p.bend([Vector3(s * 0.034, 0.244, 0.074), Vector3(s * 0.052, 0.170, 0.094), Vector3(s * 0.020, 0.060, 0.086)], 4), 0.0035, BRASS, 6)
	p.on("Head", Vector3(0, 1.030, -0.050))
	p.lathe("x_moist", Vector3(0, -0.012, 0), [[0.034, 0.0, skin], [0.030, 0.040]], 14)
	p.egg("x_moist", Vector3(0, 0.112, 0.006), Vector3(0.092, 0.100, 0.086), skin, 14, 22, func(d: Vector3) -> float: return -0.16 * smoothstep(-0.2, -1.0, d.y) * (1.0 - absf(d.z) * 0.4) + 0.05 * smoothstep(0.6, 0.0, absf(d.y + 0.15)) * absf(d.x))
	p.egg("x_moist", Transform3D(Basis(Vector3.RIGHT, -0.32), Vector3(0, 0.096, 0.094)), Vector3(0.013, 0.013, 0.028), skin.lightened(0.05), 8, 12)
	p.tube("x_moist", p.bend([Vector3(-0.042, 0.064, 0.072), Vector3(-0.018, 0.050, 0.086), Vector3(0.018, 0.050, 0.086), Vector3(0.044, 0.068, 0.071)], 3), 0.0032, Color(0.24, 0.03, 0.05, 0.3), 6)
	for s: float in [-1.0, 1.0]:
		p.egg("x_moist", Vector3(s * 0.033, 0.126, 0.0745), Vector3(0.0185, 0.0165, 0.0110), Color(0.99, 0.90, 0.52, 1.0), 8, 12)
		p.egg("x_moist", Vector3(s * 0.031, 0.126, 0.0840), Vector3(0.0042, 0.0115, 0.0040), Color(0.06, 0.02, 0.03, 1.0), 6, 8)
		p.tube("x_moist", [Vector3(s * 0.058, 0.158, 0.068), Vector3(s * 0.034, 0.150, 0.084), Vector3(s * 0.014, 0.142, 0.090)], [0.0035, 0.0055, 0.0040], Color(0.13, 0.04, 0.06, 0.1), 7)
		p.draw("x_moist", Transform3D(Basis(Vector3.UP, -s * 0.5), Vector3(s * 0.086, 0.110, -0.004)), func(st: SurfaceTool) -> void: FK.sweep(st, [Vector3.ZERO, Vector3(s * 0.030, 0.014, 0), Vector3(s * 0.066, 0.044, -0.010)], [Vector2(0.024, 0.012), Vector2(0.022, 0.009), Vector2(0.002, 0.002)], skin, 10, 0.2))
		Coffee.horn(p, "x_enamel", Transform3D(Basis(), Vector3(s * 0.050, 0.186, 0.010)), 0.080, s, Color(0.16, 0.12, 0.13, 1.0))
		p.egg("x_moist", Vector3(s * 0.020, 0.052, 0.0850), Vector3(0.0040, 0.0065, 0.0030), Color(0.98, 0.96, 0.90, 0.9), 5, 7)
	p.draw("x_moist", Vector3(0, 0.012, 0.066), func(st: SurfaceTool) -> void: FK.sweep(st, [Vector3(0, 0.016, 0), Vector3(0, -0.012, 0.010), Vector3(0, -0.044, 0.006)], [0.013, 0.010, 0.001], Color(0.12, 0.05, 0.07, 0.1), 9, 0.2))
	# his hands over the ball
	for s: float in [-1.0, 1.0]:
		p.on("Hand%d" % (0 if s < 0.0 else 1), Vector3(s * 0.128, 0.930, 0.020))
		p.tube("x_cloth", [Vector3(s * 0.004, 0.032, -0.082), Vector3(s * 0.052, -0.022, -0.030), Vector3(s * 0.010, -0.010, 0.040)], [0.036, 0.034, 0.032], Color(0.14, 0.13, 0.22, 0.2), 12)
		p.hoop("x_steel", Transform3D(Basis(Vector3.RIGHT, PI * 0.5) , Vector3(s * 0.010, -0.010, 0.042)), 0.0310, 0.0040, BRASS, 18, 6)
		p.egg("x_moist", Vector3(-s * 0.004, -0.006, 0.066), Vector3(0.023, 0.013, 0.028), skin, 8, 12)
		for f in 4:
			var x := -s * 0.004 + (f - 1.5) * 0.0125
			p.tube("x_moist", [Vector3(x, -0.004, 0.084), Vector3(x + (f - 1.5) * 0.003 - s * 0.006, 0.002, 0.108), Vector3(x + (f - 1.5) * 0.004 - s * 0.014, -0.012, 0.126)], [0.0066, 0.0056, 0.0044], skin, 7)
			p.egg("x_moist", Vector3(x + (f - 1.5) * 0.004 - s * 0.0145, -0.0135, 0.1275), Vector3(0.0040, 0.0040, 0.0070), Color(0.12, 0.04, 0.06, 0.9), 5, 7)
		p.tube("x_moist", [Vector3(-s * 0.022, -0.006, 0.060), Vector3(-s * 0.040, -0.004, 0.080), Vector3(-s * 0.046, -0.012, 0.094)], [0.0072, 0.0060, 0.0046], skin, 7)
	p.on("")
	# a slot for the coin, a slot for the card, and the card
	p.board("x_ware_sheet", Vector3(0.205, 0.655, d * 0.5 + 0.004), Vector3(0.058, 0.080, 0.012), gold, 0.004)
	p.board("x_iron", Vector3(0.205, 0.664, d * 0.5 + 0.0104), Vector3(0.005, 0.034, 0.002), Color(0.06, 0.05, 0.05), 0.0005, 1)
	p.board("x_ware_sheet", Vector3(-0.115, 0.232, d * 0.5 + 0.012), Vector3(0.196, 0.044, 0.026), gold, 0.005)
	p.board("x_iron", Vector3(-0.115, 0.238, d * 0.5 + 0.0252), Vector3(0.160, 0.007, 0.002), Color(0.05, 0.04, 0.04), 0.0005)
	p.on("Card", Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3(-0.115, 0.238, d * 0.5 - 0.085)), true)
	p.board("shop_paper", Vector3.ZERO, Vector3(0.150, 0.100, 0.0016), CREAM, 0.0004)
	p.card("fate", Vector3(0, 0, 0.0012), Vector2(0.144, 0.094), 0.8)
	p.on("")


# ---------------------------------------------------------------- snow cones

static func _snow_cone(p) -> void:
	var ice := Color(0.42, 0.72, 0.84, 1.0)
	var w := 0.300
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			p.lathe("x_ware_rubber", Vector3(x * 0.120, 0, z * 0.115), [[0.0, 0.0], [0.018, 0.0], [0.016, 0.016], [0.0, 0.016]], 12, Color(0.12, 0.12, 0.13))
	p.block("x_ware_enamel", Vector3(0, 0.042, 0), Vector3(w, 0.054, 0.300), 0.014, ice, 3)
	p.board("x_ware_sheet", Vector3(0, 0.0705, 0.055), Vector3(0.230, 0.006, 0.150), Color(0.80, 0.82, 0.84), 0.001)
	for i in 9:
		p.board("x_steel", Vector3(-0.096 + i * 0.024, 0.0742, 0.055), Vector3(0.007, 0.004, 0.140), BRIGHT, 0.001, 2)
	# its back and its head, a chute under it
	p.block("x_ware_enamel", Vector3(0, 0.215, -0.095), Vector3(0.200, 0.320, 0.100), 0.016, ice, 3)
	p.block("x_ware_enamel", Vector3(0, 0.420, 0.010), Vector3(0.262, 0.160, 0.286), 0.030, ice, 4)
	p.card("brain_freeze", Vector3(0, 0.420, 0.1542), Vector2(0.200, 0.110), 0.3)
	for y: float in [0.350, 0.492]:
		p.board("x_ware_sheet", Vector3(0, y, 0.010), Vector3(0.268, 0.008, 0.292), BRIGHT, 0.003)
	p.lathe("x_steel", Vector3(0, 0.352, 0.070), [[0.0, -0.006, BRIGHT], [0.045, -0.006], [0.044, -0.028], [0.031, -0.052]] + FK.curve([[0.034, -0.052, BRIGHT], [0.048, -0.030], [0.052, 0.0, BRIGHT, false, true]], 2), 24)
	# a hopper of ice on top, the press over it, and the crank
	p.lathe("x_glass", Vector3(0, 0.496, 0.010), [[0.092, 0.0, Color(0.70, 0.84, 0.90, 0.1)], [0.108, 0.110], [0.110, 0.112], [0.105, 0.112], [0.089, 0.001], [0.0, 0.001]], 32)
	p.hoop("x_steel", Vector3(0, 0.609, 0.010), 0.1095, 0.0042, BRIGHT, 32, 6)
	var rng := _rng(12)
	p.on("Ice", Vector3(0, 0.498, 0.010))
	for i in 34:
		var a := i * 2.399963
		var y := 0.014 + 0.070 * float(i) / 33.0
		var r := (0.068 + 0.010 * y / 0.08) * sqrt(fposmod(i * 0.618, 1.0))
		p.block("x_glass" if i % 4 == 0 else "x_snow", Transform3D(Basis(Vector3(rng.randf() - 0.5, 1, rng.randf() - 0.5).normalized(), rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf()), Vector3(cos(a) * r, y, sin(a) * r)), Vector3.ONE * rng.randf_range(0.026, 0.036), 0.005, Color(0.84, 0.94, 1.0, 1.0 if i % 4 else 0.35), 2)
	p.on("Press", Vector3(0, 0.612, 0.010))
	p.lathe("x_steel", Vector3.ZERO, FK.curve([[0.0, -0.012, BRIGHT], [0.080, -0.010, BRIGHT, false, true], [0.084, 0.0], [0.040, 0.014], [0.013, 0.022, BRIGHT, false, true], [0.012, 0.060], [0.0, 0.062]], 2), 28)
	p.on("Crank", Vector3(0, 0.664, 0.010))
	p.lathe("x_steel", Vector3.ZERO, [[0.016, -0.006, BRASS], [0.018, 0.0], [0.016, 0.014], [0.0, 0.018]], 16)
	p.tube("x_steel", p.bend([Vector3(0.0, 0.006, 0), Vector3(0.060, 0.010, 0), Vector3(0.112, 0.022, 0)], 4), [0.0075] + range(8).map(func(_i: int) -> float: return 0.0070), BRIGHT, 8)
	p.lathe("x_wood", Vector3(0.112, 0.020, 0), FK.curve([[0.0, 0.0, RED], [0.0095, 0.0, RED, false, true], [0.0140, 0.020], [0.0120, 0.042], [0.0, 0.050]], 3), 14)
	p.on("")
	# syrups on their shelf at its side
	p.board("x_ware_sheet", Vector3(0.167, 0.170, -0.012), Vector3(0.136, 0.008, 0.262), BRIGHT, 0.002)
	for z: float in [-0.130, -0.060]:
		p.tube("x_steel", [Vector3(0.097, 0.090, z), Vector3(0.190, 0.167, z)], 0.0045, BRIGHT, 7)
	for i in 3:
		var c: Color = [Color(0.86, 0.10, 0.16, 0.9), Color(0.12, 0.42, 0.86, 0.9), Color(0.98, 0.74, 0.10, 0.9)][i]
		var at := Vector3(0.192, 0.174, -0.092 + i * 0.080)
		p.lathe("x_plastic", at, FK.curve([[0.0, 0.0, c], [0.028, 0.0, c, false, true], [0.031, 0.006], [0.031, 0.094], [0.022, 0.116], [0.012, 0.122, c, false, true]], 2), 18)
		p.lathe("x_plastic", at + Vector3(0, 0.122, 0), [[0.0140, 0.0, Color(0.96, 0.95, 0.92, 0.6)], [0.0140, 0.012], [0.0065, 0.016], [0.0035, 0.044], [0.0, 0.045]], 12)
		p.label("snow_%d" % i, Transform3D(Basis(Vector3.UP, 0.05), at), func(_y: float) -> float: return 0.0312, 0.022, 0.082, 0.95, 0.7, 0.0008, 8, 1)
	# the cone in its ring under the chute
	p.tube("x_steel", [Vector3(0, 0.180, -0.046), Vector3(0, 0.180, 0.026)], 0.0050, BRIGHT, 8)
	p.hoop("x_steel", Vector3(0, 0.180, 0.070), 0.0400, 0.0042, BRIGHT, 28, 6)
	p.lathe("shop_paper", Vector3(0, 0.086, 0.070), [[0.002, 0.0, CREAM], [0.050, 0.126, CREAM]], 28)
	p.lathe("shop_paper", Vector3(0, 0.086, 0.070), [[0.049, 0.126, CREAM.darkened(0.1)], [0.020, 0.052]], 28)
	for i in 3:
		var y := 0.050 + i * 0.026
		p.hoop("shop_paper", Vector3(0, 0.086 + y, 0.070), 0.002 + 0.048 * y / 0.126 + 0.0004, 0.0012, [Color(0.78, 0.13, 0.13, 1.0), Color(0.13, 0.32, 0.50, 1.0), Color(0.78, 0.13, 0.13, 1.0)][i], 26, 4)
	p.on("Snow", Vector3(0, 0.206, 0.070))
	p.draw("x_snow", Transform3D(), func(st: SurfaceTool) -> void: FK.egg(st, Vector3(0.052, 0.050, 0.052), func(dv: Vector3) -> Color:
		var u := dv.x * 1.5 + 0.25 * sin(dv.y * 6.0)
		return Color(0.98, 0.42, 0.48, 1.0).lerp(Color(0.98, 0.97, 0.96, 1.0), smoothstep(-0.65, -0.35, u)).lerp(Color(0.44, 0.66, 0.96, 1.0), smoothstep(0.35, 0.65, u)), 12, 20, 0.3, func(dv: Vector3) -> float: return 0.05 * sin(dv.x * 13.0) * cos(dv.z * 11.0 + dv.y * 7.0)))
	p.on("Fall", Vector3(0, 0, 0), true)
	for i in 46:
		var a := i * 2.399963
		var r := 0.034 * sqrt(fposmod(i * 0.618, 1.0))
		p.fly("fx_flakes", Vector3(cos(a) * r, 0.232, 0.070 + sin(a) * r), float(i) / 46.0, func(st: SurfaceTool) -> void: FK.egg(st, Vector3(0.0060, 0.0048, 0.0060), Color(0.95, 0.98, 1.0, 0.6), 4, 6, 0.2))
	p.on("")
