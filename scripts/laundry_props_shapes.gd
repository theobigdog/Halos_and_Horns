# The shapes of the laundromat's loose things (laundry_props.gd). x across, y up, z toward whoever looks. All of it is our own: every name on
# them is made up.
extends RefCounted

const K = preload("res://scripts/household_props_kit.gd")
const EK = preload("res://scripts/electronics_kit.gd")
const S = preload("res://scripts/finish2_b18.gd")
const SW = preload("res://scripts/finish_switches.gd")
const Look = preload("res://scripts/household_props_look.gd")

const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const SOFT := "body|soft"
const CASE := "body|case"
const GLASS := "body|glass"
const LIT := "body|lit"

const WHITE := Color(0.90, 0.91, 0.90)
const SEA := Color(0.16, 0.50, 0.50)
const DARK := Color(0.12, 0.125, 0.14)


static func build(k: Dictionary, id: String) -> void:
	match id:
		"laundry_washer": washer(k)
		"laundry_dryer": dryer(k)
		"laundry_cart": cart(k)
		"laundry_table": table(k)
		"laundry_detergent": detergent(k)
		"laundry_powder": powder(k)
		"laundry_change": change(k)
		"laundry_vending": vending(k)
		"laundry_sock_jar": sock_jar(k)


# ---------------------------------------------------------------- washers and dryers

# A panel facing z, w by h round the origin, with a round hole of radius r at c.
static func _holed(k: Dictionary, xf: Transform3D, w: float, h: float, c: Vector2, r: float, col: Color, al: float) -> void:
	var pts := []
	var cs := [Vector2(-w, -h) * 0.5, Vector2(w, -h) * 0.5, Vector2(w, h) * 0.5, Vector2(-w, h) * 0.5]
	for i in 4:
		for j in 12:
			pts.append((cs[i] as Vector2).lerp(cs[(i + 1) % 4], j / 12.0))
	var bag := S.bag(k, CASE)
	var cc := Color(col.r, col.g, col.b, al)
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		var a1 := c + (a - c).normalized() * r
		var b1 := c + (b - c).normalized() * r
		var q := []
		for p: Vector2 in [a, b, b1, a1]:
			q.append([Vector3(p.x, p.y, 0), Z, cc, p])
		bag.quad(xf, q[0], q[1], q[2], q[3], EK.P)


# A cabinet w by h by d on the ground at y0, its front (with the round hole) at z = d / 2; everything of its shell.
static func _cabinet(k: Dictionary, y0: float, w: float, h: float, d: float, cy: float, r: float) -> void:
	EK.put(k, CASE, EK.at(0, y0 + h * 0.5, -d * 0.5), EK.rr(w, h, 0.018, 3), [[0.006, 0.0], [0.0, 0.004], [0.0, d - 0.006], [0.0018, d - 0.0018], [0.006, d], [0.007, d]], WHITE, EK.P, 0.55, {"cap": false, "foot": true, "bev": 0.0})
	_holed(k, EK.at(0, y0 + h * 0.5, d * 0.5), w - 0.0135, h - 0.0135, Vector2(0, cy - y0 - h * 0.5), r, WHITE, 0.55)


# The round door at (0, cy, z): the drum behind it with its load (parts drum<i>, load<i>), a gasket, a chrome ring, bulging glass, a hinge and a handle.
static func _door(k: Dictionary, i: int, cy: float, z: float, r: float, loads: Array, wet: bool) -> void:
	var o := Vector3(0, cy, z)
	var out := Transform3D(Basis(X, PI * 0.5), Vector3.ZERO)      # (a turned thing's height is z)
	var drum := "drum%d" % i
	EK.piv(k, drum, Transform3D(Basis(), o))
	var steel := Color(0.70, 0.72, 0.75)
	K.turn(k, drum + "|live", out, [[r * 0.98, -0.012], [r * 1.02, -0.045], [r * 1.02, -0.330], [r * 0.96, -0.345], [0.0, -0.352]].map(func(e: Array) -> Array: return e), 36, steel, 16.2, 0.55)
	for j in 3:      # (what lifts the clothes)
		var a := TAU * j / 3.0
		var bas := Basis(Z, a)
		K.loft(k, drum + "|live", Transform3D(bas, Vector3.ZERO), [Vector3(r * 0.985, 0, -0.325), Vector3(r * 0.985, 0, -0.050)], [Vector2(0.004, -0.034), Vector2(0.004, 0.034), Vector2(-0.030, 0.012), Vector2(-0.034, 0.0), Vector2(-0.030, -0.012)], steel, 16.4, {"side": X, "al": 0.5})
	var load := "load%d" % i
	EK.piv(k, load, Transform3D(Basis(), o + Vector3(0, 0, -0.155)))
	for j in loads.size():
		var q := Look.lump(j)
		var sc := (r - 0.055) / 0.158
		K.crumple(k, load + "|live", Transform3D(Basis(Vector3(0.3, 1.0, 0.5 + j).normalized(), j * 1.7), Vector3(cos(q.y) * q.x, sin(q.y) * q.x, 0.075 * sin(j * 2.6))), 0.062 + 0.010 * sin(j * 3.3), 0.050, loads[j], K.TUMBLE + (j + 0.5) / 16.0,
				{"round": true, "n": 11, "rings": 3, "rough": 0.22, "pat": 0.030, "al": 0.5, "sc": sc})
	if wet:
		EK.piv(k, "suds", Transform3D(Basis(), o + Vector3(0, 0, -0.022)))
		var b := S.bag(k, "suds|suds")
		var sq := []
		for p: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			sq.append([Vector3(p.x, p.y, 0) * r * 0.97, Z, Color.WHITE, p])
		b.quad(Transform3D(), sq[0], sq[1], sq[2], sq[3], 0.0)
	var at := Transform3D(Basis(X, PI * 0.5), o)
	K.turn(k, CASE, at, [[r * 1.10, 0.001], [r * 1.09, 0.006], [r * 1.0, 0.008], [r * 0.955, 0.002], [r * 0.955, -0.030], [r * 0.99, -0.040]], 40, Color(0.09, 0.09, 0.10), EK.R, 0.3)
	K.turn(k, CASE, at, [[r * 1.24, 0.001], [r * 1.24, 0.014], [r * 1.215, 0.024], [r * 1.16, 0.029], [r * 1.06, 0.028], [r * 1.02, 0.022], [r * 1.00, 0.012]], 44, K.CHROME, EK.M, 0.95)
	K.turn(k, GLASS, at, [[r * 1.01, 0.018], [r * 0.98, 0.030], [r * 0.86, 0.045], [r * 0.62, 0.057], [r * 0.32, 0.063], [0.0, 0.065]], 36, Color(0.72, 0.84, 0.88), 0.0, 0.10)
	for s: float in [-1.0, 1.0]:      # (hinge on the left)
		EK.pod(k, CASE, Vector3(-r * 1.27, cy + s * r * 0.36, z + 0.012), Vector3(0.050, 0.044, 0.024), 0.006, 0.004, K.CHROME, EK.M, 0.8)
	K.bar(k, CASE, [Vector3(-r * 1.33, cy - r * 0.50, z + 0.016), Vector3(-r * 1.33, cy + r * 0.50, z + 0.016)], 0.008, K.CHROME, EK.M, 0.8, 9)
	EK.pod(k, CASE, Vector3(r * 1.23, cy, z + 0.030), Vector3(0.036, 0.120, 0.030), 0.012, 0.007, DARK, EK.P, 0.5)


# A dial with ticks round it, a pointer on its knob.
static func _dial(k: Dictionary, xf: Transform3D, r: float, a: float, col := DARK) -> void:
	for i in 9:
		var g := lerpf(-2.2, 2.2, i / 8.0)
		EK.flat(k, CASE, xf * EK.turn(-g) * EK.at(0, r * 1.42, 0.0008), r * 0.10, r * 0.26, DARK, EK.P, 0.3)
	K.turn(k, CASE, xf * Transform3D(Basis(X, PI * 0.5), Vector3.ZERO), [[r * 1.12, 0.0], [r * 1.10, 0.003], [r, 0.004], [r * 0.94, 0.018], [r * 0.84, 0.021], [0.0, 0.022]], 22, col, EK.P, 0.6)
	EK.box(k, CASE, xf * EK.turn(a) * Vector3(0, r * 0.55, 0.0225), Vector3(r * 0.13, r * 0.70, 0.002), 0.0, WHITE, EK.P, 0.4, xf.basis * Basis(Z, a))


# Where quarters go: a slide with three slots in a steel plate.
static func _slide(k: Dictionary, xf: Transform3D) -> void:
	EK.put(k, CASE, xf, EK.rr(0.120, 0.064, 0.006, 3), [[0.0, 0.0], [0.0006, 0.003], [0.003, 0.004]], K.CHROME, EK.M, 0.7, {"bev": 0.0})
	EK.pod(k, CASE, xf * Vector3(0, -0.006, 0.026), Vector3(0.100, 0.012, 0.050), 0.004, 0.003, K.CHROME, EK.M, 0.8, xf.basis)
	for i in 3:
		EK.flat(k, CASE, xf * EK.at(-0.030 + i * 0.030, 0.016, 0.0046), 0.0040, 0.020, EK.SOOT, EK.P, 0.0)


const WASH := [Color(0.90, 0.88, 0.84), Color(0.82, 0.28, 0.32), Color(0.24, 0.42, 0.66), Color(0.90, 0.70, 0.30), Color(0.22, 0.54, 0.52), Color(0.70, 0.42, 0.62), Color(0.35, 0.33, 0.42)]


static func washer(k: Dictionary) -> void:
	var w := 0.68
	var d := 0.64
	var h := 0.93
	_cabinet(k, 0.055, w, h, d, 0.485, 0.206)
	EK.box(k, CASE, Vector3(0, 0.032, -0.012), Vector3(w - 0.05, 0.060, d - 0.06), 0.0, DARK, EK.P, 0.2)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			K.turn(k, CASE, EK.at(sx * 0.285, 0, sz * 0.265), [[0.022, 0.0], [0.024, 0.006], [0.020, 0.012], [0.010, 0.014], [0.010, 0.055]], 12, EK.BLACK, EK.R, 0.3)
	_door(k, 0, 0.485, d * 0.5, 0.200, WASH, true)
	EK.louvers(k, EK.at(0, 0.118, d * 0.5 + 0.0002), 0.40, 0.040, 6, WHITE, EK.P, 0.5)
	for x: float in [-0.29, 0.29]:
		EK.screw(k, EK.at(x, 0.118, d * 0.5), 0.0055, x * 9.0)
	# a sea-green band under the top, with the drawer for the powder, its name, and the coin slide
	var by := 0.850
	EK.put(k, CASE, EK.at(0, by, d * 0.5 + 0.0002), EK.rr(w - 0.020, 0.150, 0.008, 3), [[0.0, 0.0], [0.0006, 0.003], [0.003, 0.004]], SEA, EK.P, 0.6, {"bev": 0.0})
	var f := EK.at(0, by, d * 0.5 + 0.0042)
	EK.put(k, CASE, f * EK.at(-0.215, 0, 0), EK.rr(0.170, 0.094, 0.010, 3), [[0.0, 0.0], [0.0, 0.006], [0.003, 0.009]], WHITE, EK.P, 0.55, {"bev": 0.0})
	EK.put(k, CASE, f * EK.at(-0.215, -0.020, 0.0092), EK.rr(0.090, 0.022, 0.010, 4), [[0.0, 0.0], [0.002, 0.002], [0.006, 0.0008]], DARK, EK.P, 0.4, {"bev": 0.0})
	EK.words(k, CASE, f * EK.at(-0.215, 0.024, 0.0096), "SOAP", 0.014, 0.10, DARK, EK.P, 0.4)
	EK.words(k, CASE, f * EK.at(0.030, 0.026, 0.0006), "CLEAN SLATE", 0.027, 0.24, WHITE, EK.P, 0.5)
	EK.words(k, CASE, f * EK.at(0.030, -0.018, 0.0006), "WASHES SOULS AND SMALLS", 0.0105, 0.24, Color(0.80, 0.92, 0.90), EK.P, 0.5)
	_slide(k, f * EK.at(0.255, -0.002, 0))
	# the console at the back of the top: a sloping face with a dial and four lamps
	var top := 0.985
	EK.rise(k, CASE, EK.at(0, top - 0.001, -d * 0.5 + 0.075), EK.rr(w - 0.004, 0.146, 0.012, 3), [[0.0, 0.0], [0.0, 0.105], [0.004, 0.112], [0.012, 0.115]], WHITE, EK.P, 0.55, {"bev": 0.0})
	var cf := EK.at(0, top + 0.056, -d * 0.5 + 0.1484)
	EK.put(k, CASE, cf, EK.rr(w - 0.05, 0.084, 0.008, 3), [[0.0, 0.0], [0.0006, 0.002], [0.002, 0.0026]], Color(0.70, 0.86, 0.85), EK.P, 0.6, {"bev": 0.0})
	_dial(k, cf * EK.at(-0.200, -0.004, 0.0026), 0.024, 0.7)
	for i in 4:
		EK.lamp(k, cf * EK.at(-0.075 + i * 0.062, 0.012, 0.0026), 0.0065, [Color(0.35, 1.0, 0.55), Color(1.0, 0.75, 0.22), Color(0.35, 0.75, 1.0), Color(1.0, 0.35, 0.25)][i], [0.0, 2.2, 3.4, 2.7][i], 0.05)
		EK.words(k, CASE, cf * EK.at(-0.075 + i * 0.062, -0.018, 0.0030), ["WASH", "RINSE", "SPIN", "REPENT"][i], 0.0085, 0.054, DARK, EK.P, 0.4)
	EK.mark(k, CASE, cf * EK.at(0.235, 0, 0.0028), 0.056, EK.GOLD, EK.EMBER, EK.P, 0.6)
	# behind: hoses, the lead, a plate
	var b := EK.face(Vector3(0, 0.55, -d * 0.5), -Z)
	EK.sticker(k, b * EK.at(0.15, 0.20, 0.0006), 0.11, 0.070, 0.31)
	for x: float in [-0.10, -0.04]:
		K.turn(k, CASE, b * EK.at(x, 0.32, 0) * Transform3D(Basis(X, PI * 0.5), Vector3.ZERO), [[0.018, 0.0], [0.018, 0.012], [0.012, 0.014], [0.012, 0.024], [0.0, 0.024]], 12, Color(0.72, 0.18, 0.16) if x < -0.07 else Color(0.18, 0.32, 0.66), EK.P, 0.4)
	EK.louvers(k, b * EK.at(0, -0.30, 0.0002), 0.34, 0.12, 9, WHITE.darkened(0.1), EK.P, 0.3)
	K.bar(k, CASE, [b * Vector3(0.24, -0.38, -0.002), b * Vector3(0.24, -0.40, 0.022), b * Vector3(0.21, -0.500, 0.026), b * Vector3(0.14, -0.543, 0.030)], 0.006, EK.BLACK, EK.R, 0.2, 7, 4)


static func dryer(k: Dictionary) -> void:
	var w := 0.68
	var d := 0.64
	EK.box(k, CASE, Vector3(0, 0.030, -0.012), Vector3(w - 0.04, 0.060, d - 0.05), 0.0, DARK, EK.P, 0.2)
	for i in 2:
		var y0 := 0.055 + 0.915 * i
		_cabinet(k, y0, w, 0.905, d, y0 + 0.385, 0.226)
		var loads := [WASH[(i * 3 + 1) % 7], WASH[(i * 3 + 4) % 7], WASH[(i * 3) % 7], WASH[(i * 3 + 3) % 7], WASH[(i * 3 + 5) % 7], WASH[(i * 3 + 2) % 7]]
		_door(k, i, y0 + 0.385, d * 0.5, 0.220, loads, false)
		var by := y0 + 0.785
		EK.put(k, CASE, EK.at(0, by, d * 0.5 + 0.0002), EK.rr(w - 0.020, 0.170, 0.008, 3), [[0.0, 0.0], [0.0006, 0.003], [0.003, 0.004]], SEA, EK.P, 0.6, {"bev": 0.0})
		var f := EK.at(0, by, d * 0.5 + 0.0042)
		EK.words(k, CASE, f * EK.at(-0.175, 0.024, 0.0006), "HOT AIR", 0.032, 0.24, WHITE, EK.P, 0.5)
		EK.words(k, CASE, f * EK.at(-0.175, -0.024, 0.0006), "DRY HEAT, NO BRIMSTONE" if i == 0 else "10 MIN. OR ETERNITY", 0.0105, 0.26, Color(0.80, 0.92, 0.90), EK.P, 0.5)
		EK.put(k, CASE, f * EK.at(0.065, 0, 0), EK.rr(0.110, 0.110, 0.010, 3), [[0.0, 0.0], [0.0006, 0.002], [0.002, 0.0026]], Color(0.70, 0.86, 0.85), EK.P, 0.6, {"bev": 0.0})
		_dial(k, f * EK.at(0.065, -0.006, 0.0026), 0.027, 1.1 - 1.9 * i)
		_slide(k, f * EK.at(0.230, -0.016, 0))
		for j in 2:
			EK.lamp(k, f * EK.at(0.205 + 0.050 * j, 0.048, 0.0), 0.0070, [Color(1.0, 0.45, 0.16), Color(0.35, 1.0, 0.55)][j], [0.0, 2.3][j], 0.05)
		EK.louvers(k, EK.at(0, y0 + 0.075, d * 0.5 + 0.0002), 0.34, 0.034, 5, WHITE, EK.P, 0.5)
		# (a warm light inside, round the mouth of the drum)
		EK.hoop(k, LIT, EK.at(0, y0 + 0.385, d * 0.5 - 0.030), 0.203, 0.006, 0.006, 36, 0.0, Color(1.0, 0.62, 0.26, 0.03))
	EK.box(k, CASE, Vector3(0, 0.9650, 0.002), Vector3(w - 0.012, 0.012, d - 0.012), 0.0, DARK, EK.P, 0.2)
	var b := EK.face(Vector3(0, 0.95, -d * 0.5), -Z)
	for y: float in [-0.55, 0.45]:      # (the exhausts behind)
		K.turn(k, CASE, b * EK.at(0, y, 0) * Transform3D(Basis(X, PI * 0.5), Vector3.ZERO), [[0.066, 0.0], [0.066, 0.008], [0.052, 0.010], [0.052, 0.030], [0.048, 0.030], [0.048, 0.004], [0.0, 0.003]], 24, EK.STEEL, EK.M, 0.6)
	EK.sticker(k, b * EK.at(0.18, 0.12, 0.0006), 0.11, 0.070, 0.47)


# ---------------------------------------------------------------- the cart and the table

static func cart(k: Dictionary) -> void:
	var w := 0.62
	var d := 0.44
	var steel := K.CHROME
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			K.castor(k, Vector3(sx * (w * 0.5 - 0.055), 0.045, sz * (d * 0.5 - 0.055)), 0.045, 0.024, 0.052, Color(0.30, 0.31, 0.33))
			K.bar(k, CASE, [Vector3(sx * (w * 0.5 - 0.055), 0.108, sz * (d * 0.5 - 0.055)), Vector3(sx * (w * 0.5 - 0.055), 0.200, sz * (d * 0.5 - 0.055))], 0.009, steel, EK.M, 0.8, 8)
	var loop := func(y: float, gw: float, gd: float, r: float) -> void:
		SW._round(S.bag(k, CASE), Transform3D(), EK.rr(gw, gd, 0.07, 5).map(func(e: Array) -> Vector3: return Vector3(e[0].x, y, e[0].y)), r, 6, Color(steel.r, steel.g, steel.b, 0.8), {"closed": true, "side": Y, "seed": EK.M})
	loop.call(0.205, w - 0.06, d - 0.06, 0.0085)
	for i in 5:
		var u := i / 4.0
		loop.call(0.205 + 0.375 * u, w - 0.060 + 0.055 * u, d - 0.060 + 0.055 * u, 0.0095 if i == 4 else 0.0032)
	var lo := EK.rr(w - 0.060, d - 0.060, 0.07, 5)
	var hi := EK.rr(w - 0.005, d - 0.005, 0.07, 5)
	var run := 0.0
	var total := 0.0
	for i in lo.size():
		total += (lo[i][0] as Vector2).distance_to(lo[(i + 1) % lo.size()][0])
	var n := 44
	var at := 0.0
	for i in lo.size():      # (upright wires, evenly round)
		var a: Vector2 = lo[i][0]
		var c: Vector2 = lo[(i + 1) % lo.size()][0]
		var l := a.distance_to(c)
		while at < run + l:
			var u := (at - run) / l
			var p := a.lerp(c, u)
			var q: Vector2 = (hi[i][0] as Vector2).lerp(hi[(i + 1) % hi.size()][0], u)
			S.pipe(k, CASE, [Vector3(p.x, 0.205, p.y), Vector3(q.x, 0.580, q.y)], 0.0021, 4, Color(steel.r, steel.g, steel.b, 0.8), [0, 0], {"seed": EK.M})
			at += total / n
		run += l
	for i in 13:
		var x := lerpf(-0.255, 0.255, i / 12.0)
		S.pipe(k, CASE, [Vector3(x, 0.205, -d * 0.5 + 0.032), Vector3(x, 0.205, d * 0.5 - 0.032)], 0.0021, 4, Color(steel.r, steel.g, steel.b, 0.8), [0, 0], {"seed": EK.M})
	# two posts and the rail, a bumper round the basket
	var rail := 1.660
	K.bar(k, CASE, [Vector3(-w * 0.5 - 0.004, 0.205, 0), Vector3(-w * 0.5 - 0.006, 0.60, 0), Vector3(-w * 0.5 - 0.006, rail - 0.05, 0), Vector3(-w * 0.5 + 0.038, rail, 0), Vector3(w * 0.5 - 0.038, rail, 0), Vector3(w * 0.5 + 0.006, rail - 0.05, 0), Vector3(w * 0.5 + 0.006, 0.60, 0), Vector3(w * 0.5 + 0.004, 0.205, 0)],
			0.0115, steel, EK.M, 0.9, 10, 5)
	EK.rise(k, CASE, EK.at(0, 0.560, 0), EK.rr(w + 0.022, d + 0.022, 0.080, 6), [[0.004, 0.0], [0.0, 0.004], [0.0, 0.022], [0.004, 0.026], [0.012, 0.026], [0.014, 0.022], [0.014, 0.004], [0.004, 0.0]], SEA, EK.R, 0.4, {"cap": false, "bev": 0.0})
	EK.put(k, CASE, EK.at(0, 0.405, d * 0.5 + 0.004), EK.rr(0.210, 0.086, 0.008, 3), [[0.0, -0.002], [0.0, 0.0012], [0.001, 0.002]], WHITE, EK.P, 0.4, {"foot": true, "bev": 0.0})
	EK.words(k, CASE, EK.at(0, 0.418, d * 0.5 + 0.0064), "THOU SHALT NOT", 0.017, 0.19, SEA.darkened(0.2), EK.P, 0.4)
	EK.words(k, CASE, EK.at(0, 0.390, d * 0.5 + 0.0064), "RIDE IN THE CART", 0.015, 0.19, SEA.darkened(0.2), EK.P, 0.4)
	for e: Array in [[-0.120, 0.150, Color(0.92, 0.90, 0.86), K.TERRY + 0.3], [0.110, 0.165, Color(0.60, 0.77, 0.74), K.TERRY + 0.6], [0.0, 0.140, Color(0.85, 0.40, 0.42), K.CHECK + 0.4]]:
		K.crumple(k, SOFT, EK.at(e[0], 0.212, 0.03 * sin(float(e[0]) * 30.0)), 0.175, float(e[1]) + 0.06, e[2], e[3], {"squash": 0.95, "al": 0.6})
	for i in 3:
		var part := "g%d" % i
		EK.piv(k, part, Transform3D(Basis(Y, PI * 0.5 - 0.10 * (i - 1)), Vector3([-0.165, 0.012, 0.170][i], rail, 0)))
		K.garment(k, part + "|soft", Transform3D(), K.WARDROBE[["sailor", "gingham", "jacket"][i]])


static func table(k: Dictionary) -> void:
	var w := 1.26
	var d := 0.60
	var y := 0.880
	# a laminate top with a steel edge, four tube legs, a wire shelf below
	EK.rise(k, CASE, EK.at(0, y - 0.034, 0), EK.rr(w, d, 0.030, 4), [[0.004, 0.0], [0.0, 0.004], [0.0, 0.028], [0.003, 0.0325], [0.008, 0.034]], Color(0.84, 0.88, 0.86), EK.P, 0.35, {"bev": 0.0})
	K.skin(k, CASE, Transform3D(), [EK.rr(w + 0.0020, d + 0.0020, 0.031, 4).map(func(e: Array) -> Vector3: return Vector3(e[0].x, y - 0.008, e[0].y)), EK.rr(w + 0.0020, d + 0.0020, 0.031, 4).map(func(e: Array) -> Vector3: return Vector3(e[0].x, y - 0.028, e[0].y))], K.CHROME, EK.M, {"closed": true, "al": 0.8})
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(sx * (w * 0.5 - 0.060), 0, sz * (d * 0.5 - 0.060))
			K.bar(k, CASE, [p + Y * 0.010, p + Y * (y - 0.034)], 0.0150, K.CHROME, EK.M, 0.85, 12, 0, [0, 0])
			K.turn(k, CASE, EK.at(p.x, 0, p.z), [[0.020, 0.0], [0.021, 0.004], [0.019, 0.026], [0.015, 0.028]], 12, EK.BLACK, EK.R, 0.2)
		K.bar(k, CASE, [Vector3(sx * (w * 0.5 - 0.060), 0.250, -(d * 0.5 - 0.060)), Vector3(sx * (w * 0.5 - 0.060), 0.250, d * 0.5 - 0.060)], 0.0095, K.CHROME, EK.M, 0.85, 8)
		K.bar(k, CASE, [Vector3(sx * (w * 0.5 - 0.060), 0.810, -(d * 0.5 - 0.060)), Vector3(sx * (w * 0.5 - 0.060), 0.810, d * 0.5 - 0.060)], 0.0095, K.CHROME, EK.M, 0.85, 8)
	for i in 9:
		var z := lerpf(-0.200, 0.200, i / 8.0)
		S.pipe(k, CASE, [Vector3(-w * 0.5 + 0.060, 0.262, z), Vector3(w * 0.5 - 0.060, 0.262, z)], 0.0038, 5, Color(K.CHROME.r, K.CHROME.g, K.CHROME.b, 0.8), [1, 1], {"seed": EK.M})
	# on the shelf: two towers of towels and a box of pegs; on the top: what is done already
	for e: Array in [[-0.36, [Color(0.60, 0.77, 0.74), Color(0.92, 0.90, 0.86), Color(0.85, 0.55, 0.52)]], [0.02, [Color(0.92, 0.90, 0.86), Color(0.40, 0.55, 0.68)]]]:
		var yy := 0.266
		for c: Color in e[1]:
			yy += K.folded(k, SOFT, Transform3D(Basis(Y, 0.05 * sin(yy * 70.0)), Vector3(e[0], yy, 0.01)), 0.31, 0.34, 0.021, 3, c, K.TERRY + fposmod(yy * 7.0, 0.9), {"al": 0.6}) + 0.001
	EK.box(k, SOFT, Vector3(0.385, 0.344, 0.0), Vector3(0.24, 0.155, 0.24), 0.003, Color(0.77, 0.60, 0.40), K.CARD + 0.3, 0.1)
	EK.words(k, SOFT, EK.at(0.385, 0.350, 0.1206), "ODD SOCKS", 0.026, 0.19, Color(0.24, 0.17, 0.12), K.CARD + 0.4, 0.1)
	var ty := y + 0.0005
	for i in 5:
		var q: Array = [[0.0125, 3, Color(0.24, 0.37, 0.57), K.DENIM + 0.43], [0.0190, 2, Color(0.84, 0.60, 0.22), K.KNIT + 0.37], [0.0125, 3, Color(0.85, 0.35, 0.39), K.CHECK + 0.52], [0.0125, 3, Color(0.93, 0.91, 0.86), K.WEAVE + 0.2], [0.0125, 3, Color(0.20, 0.52, 0.52), K.DOTS + 0.29]][i]
		ty += K.folded(k, SOFT, Transform3D(Basis(Y, 0.06 * sin(i * 2.3)), Vector3(0.405 + 0.006 * cos(i * 2.0), ty, 0.02)), 0.315, 0.265, q[0], q[1], q[2], q[3], {"al": 0.4}) + 0.0008
	K.neck(k, SOFT, EK.at(0.405, ty - 0.0008, -0.055), Color(0.20, 0.52, 0.52), K.DOTS + 0.29, 0.03)
	# the shirt that folds itself: a chest, two sleeves, the tails, each a flat double layer hinged on the chest
	var o := Vector3(-0.235, y + 0.0045, -0.020)
	var col := Color(0.20, 0.30, 0.50)
	var pat := {"pat": 0.030, "al": 0.35}
	EK.piv(k, "chest", EK.at(o.x, o.y, o.z))
	EK.piv(k, "tails", EK.at(o.x, o.y, o.z))
	EK.piv(k, "sleeveL", EK.at(o.x - 0.158, o.y, o.z))
	EK.piv(k, "sleeveR", EK.at(o.x + 0.158, o.y, o.z))
	_panel(k, "chest|soft", [[-0.262, 0.070], [-0.254, 0.095], [-0.228, 0.157], [-0.12, 0.158], [0.004, 0.158]], 0.0, col, pat)
	_panel(k, "tails|soft", [[0.0, 0.157], [0.10, 0.158], [0.20, 0.161], [0.225, 0.161]], 0.0, col, pat)
	K.neck(k, "chest|soft", EK.at(0, 0.0032, -0.232), Color(0.92, 0.91, 0.87), K.WEAVE + 0.3)
	for s: float in [-1.0, 1.0]:      # (short sleeves)
		var part := "sleeveL|soft" if s < 0.0 else "sleeveR|soft"
		var line := [[Vector3(0, 0, -0.226), Vector3(s * 0.140, 0, -0.150)], [Vector3(0, 0, -0.080), Vector3(s * 0.112, 0, -0.052)]]
		for f: float in [1.0, -1.0]:
			var rows := []
			for i in 5:
				var u := i / 4.0
				var a: Vector3 = (line[0][0] as Vector3).lerp(line[0][1], u)
				var b: Vector3 = (line[1][0] as Vector3).lerp(line[1][1], u)
				var row := []
				for j in 5:
					var v := j / 4.0
					row.append(a.lerp(b, v) + Y * f * 0.0032 * pow(sin(PI * v), 0.5))
				rows.append(row)
			K.skin(k, part, Transform3D(), rows, col, K.STRIPE + 0.31, {"pat": 0.030, "flip": (f > 0.0) == (s > 0.0)})
		EK.box(k, part, Vector3(s * 0.1275, 0, -0.100), Vector3(0.0040, 0.0072, 0.096), 0.001, Color(0.92, 0.91, 0.87), K.WEAVE + 0.4, 0.3, Basis(Y, s * 0.28))


# A flat double layer of cloth lying at y 0: [[z, half as wide], ...] from the far end to the near one.
static func _panel(k: Dictionary, b: String, def: Array, cx: float, col: Color, o: Dictionary) -> void:
	for f: float in [1.0, -1.0]:
		var rows := []
		for e: Array in def:
			var row := []
			for j in 11:
				var u := lerpf(-1.0, 1.0, j / 10.0)
				row.append(Vector3(cx + u * float(e[1]), f * 0.0034 * pow(maxf(1.0 - pow(absf(u), 6.0), 0.0), 0.5), e[0]))
			rows.append(row)
		var oo := o.duplicate()
		oo["flip"] = f < 0.0
		K.skin(k, b, Transform3D(), rows, col, K.STRIPE + 0.31, oo)


# ---------------------------------------------------------------- soap

static func detergent(k: Dictionary) -> void:
	var violet := Color(0.40, 0.26, 0.58)
	EK.piv(k, "jug", Transform3D())
	var b := "jug|case"
	# the jug: a rounded body, a shoulder that runs up to the neck on the left, a grip on the right with room for a hand
	var rows := []
	for e: Array in [[0.0, 0.124, 0.074, 0.0, 0.36], [0.004, 0.134, 0.084, 0.0, 0.36], [0.014, 0.140, 0.090, 0.0, 0.36], [0.040, 0.140, 0.090, 0.0, 0.36], [0.055, 0.137, 0.087, 0.0, 0.36], [0.200, 0.137, 0.087, 0.0, 0.36], [0.215, 0.140, 0.090, 0.0, 0.36], [0.232, 0.139, 0.089, 0.0, 0.40], [0.262, 0.114, 0.084, -0.020, 0.55],
			[0.292, 0.080, 0.070, -0.046, 0.75], [0.318, 0.054, 0.054, -0.062, 0.92], [0.336, 0.043, 0.043, -0.066, 1.0], [0.350, 0.041, 0.041, -0.066, 1.0]]:      # (e[4]: how round it is there, 1 a circle)
		rows.append(K.ring(1.0, 32).map(func(p: Vector2) -> Vector3: return Vector3(signf(p.x) * pow(absf(p.x), e[4]) * float(e[1]) + float(e[3]), e[0], signf(p.y) * pow(absf(p.y), e[4]) * float(e[2]))))
	K.skin(k, b, Transform3D(), rows, violet, EK.P, {"closed": true, "flip": true, "al": 0.45})
	EK.rise(k, b, Transform3D(), K.ring(1.0, 32).map(func(p: Vector2) -> Array: return [Vector2(signf(p.x) * pow(absf(p.x), 0.36) * 0.124, signf(p.y) * pow(absf(p.y), 0.36) * 0.074), p, p]), [[0.0, 0.0002], [0.0, 0.0006]], violet, EK.P, 0.3, {"bev": 0.0})
	K.loft(k, b, Transform3D(), S.bend([Vector3(-0.040, 0.326, 0), Vector3(0.030, 0.338, 0), Vector3(0.094, 0.318, 0), Vector3(0.118, 0.272, 0), Vector3(0.116, 0.222, 0)], 4), K.ring(0.0175, 12, 1.25), violet, EK.P, {"side": Vector3(0, 1, 0), "al": 0.45, "ends": [0, 0]})
	for f: float in [1.0, -1.0]:
		var xf := EK.face(Vector3(0, 0.127, f * 0.0872), Z * f)
		EK.put(k, b, xf, EK.rr(0.192, 0.128, 0.014, 4), [[0.0, -0.0045], [0.0, 0.0008]], K.CREAM, EK.P, 0.35, {"bev": 0.0})
		EK.put(k, b, xf * EK.at(0, 0.022, 0.0008), EK.poly(EK.oval(0.088, 0.034, 28)), [[0.0, 0.0], [0.0, 0.0006]], violet, EK.P, 0.35, {"bev": 0.0})
		EK.words(k, b, xf * EK.at(0, 0.022, 0.0018), "PURGATORY", 0.022, 0.158, EK.GOLD, EK.P, 0.4)
		EK.words(k, b, xf * EK.at(0, -0.026, 0.0012), "GETS EVERYTHING OUT", 0.0115, 0.172, violet.darkened(0.3), EK.P, 0.35)
		EK.words(k, b, xf * EK.at(0, -0.045, 0.0012), "EVENTUALLY", 0.0095, 0.18, violet.darkened(0.3), EK.P, 0.35)
	K.turn(k, b, EK.at(-0.066, 0.350, 0), [[0.036, 0.0], [0.036, 0.022], [0.031, 0.024], [0.029, 0.004], [0.0, 0.003]], 20, violet.darkened(0.25), EK.P, 0.4)
	EK.piv(k, "cap", EK.at(-0.066, 0.352, 0))
	var ribs := []
	for i in 40:
		var a := TAU * i / 40.0
		ribs.append(Vector2(cos(a), sin(a)) * (0.0455 if i % 2 == 0 else 0.0435))
	EK.rise(k, "cap|case", Transform3D(), EK.poly(ribs), [[0.001, 0.0], [0.0, 0.002], [0.002, 0.068], [0.006, 0.074], [0.012, 0.0755]], EK.GOLD, EK.P, 0.55, {"foot": true, "bev": 0.0})
	for i in 7:
		K.puff(k, "bub%d" % i, Vector3(-0.066, 0.372, 0), [0.024, 0.032, 0.019, 0.036, 0.022, 0.029, 0.018][i], Color(0.84, 0.92, 1.0), true)


static func powder(k: Dictionary) -> void:
	var blue := Color(0.15, 0.34, 0.64)
	var w := 0.31
	var h := 0.435
	var d := 0.155
	EK.piv(k, "box", EK.at(0, 0, -d * 0.5))
	var b := "box|soft"
	var c := K.CARD
	# the carton: five sides and a floor of its own up inside, the soap a hand below the rim
	K.board(k, b, Vector3(0, h * 0.5, 0.0015), Vector3(w, h, 0.003), 1, blue, c + 0.2, 0.001, 0.5)
	K.board(k, b, Vector3(0, h * 0.5, d - 0.0015), Vector3(w, h, 0.003), 1, blue, c + 0.2, 0.001, 0.5)
	for s: float in [-1.0, 1.0]:
		K.board(k, b, Vector3(s * (w * 0.5 - 0.0015), h * 0.5, d * 0.5), Vector3(0.003, h - 0.0006, d - 0.006), 1, Color(0.94, 0.80, 0.26), c + 0.3, 0.0, 0.5)
	K.board(k, b, Vector3(0, 0.002, d * 0.5), Vector3(w - 0.006, 0.003, d - 0.006), 0, Color(0.72, 0.62, 0.48), c + 0.4, 0.0, 0.1)
	var top := []
	for i in 9:
		var line := []
		for j in 13:
			var u := Vector2(lerpf(-1.0, 1.0, j / 12.0), lerpf(-1.0, 1.0, i / 8.0))
			line.append(Vector3(u.x * (w * 0.5 - 0.004), h - 0.045 + 0.018 * (1.0 - u.length_squared() * 0.5) + 0.004 * sin(u.x * 9.0 + u.y * 7.0), d * 0.5 + u.y * (d * 0.5 - 0.004)))
		top.append(line)
	K.skin(k, b, Transform3D(), top, Color(0.95, 0.96, 0.98), K.TERRY + 0.3, {"flip": true, "al": 0.4})
	for f: float in [1.0, -1.0]:
		var xf := EK.face(Vector3(0, h * 0.5, d if f > 0.0 else 0.0), Z * f)
		var star := []
		for i in 32:
			var a := TAU * i / 32.0
			star.append(Vector2(cos(a) * 0.122, sin(a) * 0.112) * (1.0 if i % 2 == 0 else 0.80))
		EK.put(k, b, xf * EK.at(0, 0.055, 0), EK.poly(star), [[0.0, 0.0], [0.0, 0.0006]], Color(0.96, 0.82, 0.24), c + 0.5, 0.5, {"bev": 0.0})
		EK.words(k, b, xf * EK.at(0, 0.080, 0.0012), "HOLY", 0.044, 0.17, Color(0.80, 0.14, 0.16), c + 0.5, 0.5)
		EK.words(k, b, xf * EK.at(0, 0.026, 0.0012), "SUDS", 0.044, 0.18, Color(0.80, 0.14, 0.16), c + 0.5, 0.5)
		EK.words(k, b, xf * EK.at(0, -0.090, 0.0008), "GETS THE DEVIL OUT", 0.018, 0.24, Color(0.96, 0.95, 0.92), c + 0.5, 0.5)
		EK.stroke(k, b, xf * EK.at(0, -0.116, 0.0008), [Vector2(-0.105, 0), Vector2(0.105, 0)], 0.0014, Color(0.96, 0.82, 0.24), c + 0.5, 0.5)
		EK.words(k, b, xf * EK.at(0, -0.140, 0.0008), "NOW WITH LESS LYE", 0.012, 0.22, Color(0.96, 0.82, 0.24), c + 0.5, 0.5)
	# the lid, a flap hinged along its back edge, with a tongue in front
	EK.piv(k, "flap", EK.at(0, h, -d * 0.5))
	K.board(k, "flap|soft", Vector3(0, 0.0016, d * 0.5), Vector3(w, 0.003, d), 0, blue, c + 0.25, 0.001, 0.5)
	EK.mark(k, "flap|soft", EK.face(Vector3(0, 0.0034, d * 0.5), Y, -Z), 0.080, Color(0.96, 0.82, 0.24), Color(0.80, 0.14, 0.16), c + 0.5, 0.5, 0.0008)
	for i in 5:
		K.puff(k, "puff%d" % i, Vector3([-0.05, 0.05, 0.0, -0.03, 0.03][i], h - 0.09, [0.0, 0.005, -0.005, 0.005, 0.0][i]), 0.048, Color(0.95, 0.96, 1.0))


# ---------------------------------------------------------------- machines on the wall side

static func change(k: Dictionary) -> void:
	var w := 0.56
	var h := 1.46
	var d := 0.36
	var red := Color(0.62, 0.14, 0.15)
	EK.box(k, CASE, Vector3(0, 0.030, 0), Vector3(w - 0.04, 0.060, d - 0.04), 0.002, DARK, EK.P, 0.3)
	EK.put(k, CASE, EK.at(0, 0.055 + h * 0.5, -d * 0.5), EK.rr(w, h, 0.028, 4), [[0.006, 0.0], [0.0, 0.004], [0.0, d - 0.010], [0.003, d - 0.003], [0.010, d]], red, EK.P, 0.55, {"foot": true, "bev": 0.0})
	var f := EK.at(0, 0, d * 0.5)
	# the sign: a box of light with bulbs that run round it
	var sg := f * EK.at(0, 1.345, 0)
	EK.put(k, CASE, sg, EK.rr(0.500, 0.200, 0.020, 4), [[0.0, 0.0], [0.0, 0.018], [0.004, 0.022]], K.CHROME, EK.M, 0.8, {"bev": 0.0})
	EK.put(k, CASE, sg * EK.at(0, 0, 0.0218), EK.rr(0.430, 0.130, 0.010, 3), [[0.0, 0.0], [0.0, 0.0012]], Color(0.95, 0.90, 0.74), EK.P, 0.35, {"bev": 0.0})
	EK.words(k, CASE, sg * EK.at(0, 0.010, 0.0236), "CHANGE", 0.066, 0.39, red, EK.P, 0.4)
	EK.words(k, CASE, sg * EK.at(0, -0.044, 0.0236), "FOR THE BETTER", 0.018, 0.36, DARK, EK.P, 0.4)
	var ring := EK.rr(0.465, 0.165, 0.014, 3)
	var len := []
	var run := 0.0
	for i in ring.size():
		len.append(run)
		run += (ring[i][0] as Vector2).distance_to(ring[(i + 1) % ring.size()][0])
	var bulbs := 26
	var j := 0
	for i in bulbs:
		var s := run * i / bulbs
		while j < ring.size() - 1 and float(len[j + 1]) <= s:
			j += 1
		var p: Vector2 = (ring[j][0] as Vector2).lerp(ring[(j + 1) % ring.size()][0], (s - float(len[j])) / maxf((float(len[j + 1]) if j < ring.size() - 1 else run) - float(len[j]), 0.0001))
		var b := S.bag(k, LIT)
		var sub := {}
		K.turn(sub, "t|lit", sg * EK.at(p.x, p.y, 0.0215) * Transform3D(Basis(X, PI * 0.5), Vector3.ZERO), [[0.0075, 0.0], [0.0070, 0.004], [0.0040, 0.0070], [0.0, 0.0078]], 7, Color(1.0, 0.84, 0.40), 5.0, 0.10)
		var t: SW.Bag = sub["t|lit"]
		b.v.append_array(t.v)
		b.n.append_array(t.n)
		b.c.append_array(t.c)
		b.w.append_array(t.w)
		for q in t.u.size():
			b.u.append(Vector2(float(i), 0.0))
	# a steel plate with what it takes, the slot for bills, a lamp beside it, a button
	var pl := f * EK.at(0, 0.965, 0)
	EK.put(k, CASE, pl, EK.rr(0.460, 0.420, 0.012, 3), [[0.0, 0.0], [0.0006, 0.004], [0.003, 0.005]], Color(0.76, 0.78, 0.80), EK.M, 0.45, {"bev": 0.0})
	var pf := pl * EK.at(0, 0, 0.0052)
	EK.words(k, CASE, pf * EK.at(0, 0.160, 0.0004), "BILLS - SOULS - IOUS", 0.025, 0.41, red, EK.P, 0.4)
	EK.put(k, CASE, pf * EK.at(-0.070, 0.055, 0), EK.rr(0.200, 0.090, 0.012, 3), [[0.0, 0.0], [0.0, 0.014], [0.006, 0.020], [0.012, 0.020]], DARK, EK.P, 0.5, {"bev": 0.0})
	EK.flat(k, CASE, pf * EK.at(-0.070, 0.050, 0.0206), 0.150, 0.010, EK.SOOT, EK.P, 0.0)
	EK.pane(k, LIT, pf * EK.at(-0.070, 0.072, 0.0206), 0.150, 0.008, Color(0.35, 1.0, 0.50), 0.0, 0.12)
	for i in 2:
		var by := 0.080 - i * 0.056
		K.turn(k, CASE, pf * EK.at(0.115, by, 0) * Transform3D(Basis(X, PI * 0.5), Vector3.ZERO), [[0.020, 0.0], [0.020, 0.004], [0.0155, 0.005], [0.0150, 0.012], [0.010, 0.014], [0.0, 0.014]], 18, [Color(0.92, 0.70, 0.25), Color(0.30, 0.55, 0.36)][i], EK.P, 0.6)
		EK.words(k, CASE, pf * EK.at(0.178, by, 0.0004), ["$1", "$5"][i], 0.018, 0.06, DARK, EK.P, 0.4)
	EK.words(k, CASE, pf * EK.at(0, -0.050, 0.0004), "QUARTERS ONLY. REPENTANCE NOT ACCEPTED.", 0.0125, 0.41, DARK, EK.P, 0.4)
	for e: Array in [[-0.212, 0.192], [0.212, 0.192], [-0.212, -0.192], [0.212, -0.192]]:
		EK.screw(k, pf * EK.at(e[0], e[1], -0.0008), 0.0060, float(e[0]) * 7.0 + float(e[1]) * 3.0)
	_lock(k, pf * EK.at(0.0, -0.130, 0))
	# the tray: a cup let into the front, a few coins in it, and the ones that fall
	var tr := f * EK.at(0, 0.580, 0)
	EK.put(k, CASE, tr * EK.at(0, 0.030, 0), EK.rr(0.340, 0.230, 0.030, 5), [[0.0, 0.0], [0.0, 0.006], [0.005, 0.009], [0.014, 0.008], [0.017, 0.001]], K.CHROME, EK.M, 0.85, {"bev": 0.0})
	EK.flat(k, CASE, tr * EK.at(0, 0.030, 0.0018), 0.300, 0.190, EK.SOOT, EK.P, 0.2)
	EK.put(k, CASE, tr * EK.at(0, 0.108, 0.0), EK.rr(0.120, 0.034, 0.008, 3), [[0.0, 0.0], [0.0, 0.026], [0.004, 0.030]], K.CHROME, EK.M, 0.7, {"bev": 0.0})
	var cup := []
	for e: Array in [[-0.004, 0.006, 0.004], [-0.007, 0.138, 0.060], [-0.004, 0.150, 0.080], [0.012, 0.156, 0.092], [0.049, 0.158, 0.096], [0.0530, 0.156, 0.094], [0.049, 0.154, 0.092], [0.010, 0.150, 0.086], [0.004, 0.140, 0.070], [0.004, 0.006, 0.004]]:
		var line := []
		for i in 17:
			var a := PI * i / 16.0
			line.append(Vector3(cos(a) * float(e[1]), float(e[0]), pow(sin(a), 0.6) * float(e[2])))
		cup.append(line)
	K.skin(k, CASE, tr * EK.at(0, -0.066, 0.002), cup, K.CHROME, EK.M, {"flip": true, "al": 0.8})
	for i in 11:
		_coin(k, CASE, tr * Transform3D(Basis(Y, i * 1.3) * Basis(X, 0.20 * sin(i * 2.7)), Vector3(0.100 * sin(i * 2.3), -0.055 + 0.0024 * (i % 4), 0.042 + 0.022 * cos(i * 1.7))))
	for i in 9:
		EK.piv(k, "coin%d" % i, tr * EK.at(0, 0.090, 0.018))
		K.hide(k, "coin%d" % i)
		_coin(k, "coin%d|case" % i, Transform3D())
	EK.words(k, CASE, f * EK.at(0, 0.370, 0.0004), "KEEP THE CHANGE?", 0.026, 0.40, Color(0.95, 0.84, 0.50), EK.P, 0.4)
	EK.words(k, CASE, f * EK.at(0, 0.332, 0.0004), "SEE SOMEBODY DOWNSTAIRS", 0.0140, 0.40, Color(0.95, 0.84, 0.50), EK.P, 0.4)
	EK.mark(k, CASE, f * EK.at(0, 0.215, 0.0004), 0.110, EK.GOLD, EK.GOLD, EK.M, 0.7)
	var b := EK.face(Vector3(0, 0.8, -d * 0.5), -Z)
	EK.sticker(k, b * EK.at(0.12, 0.30, 0.0006), 0.11, 0.070, 0.63)
	EK.louvers(k, b * EK.at(0, -0.40, 0.0002), 0.30, 0.14, 9, red.darkened(0.2), EK.P, 0.3)


static func _coin(k: Dictionary, b: String, xf: Transform3D) -> void:
	K.turn(k, b, xf, [[0.0, -0.0012], [0.0155, -0.0012], [0.0162, -0.0008], [0.0162, 0.0008], [0.0155, 0.0012], [0.0135, 0.0009], [0.0, 0.0009]], 12, Color(0.80, 0.80, 0.80), EK.M, 0.9)


static func _lock(k: Dictionary, xf: Transform3D) -> void:
	K.turn(k, CASE, xf * Transform3D(Basis(X, PI * 0.5), Vector3.ZERO), [[0.017, 0.0], [0.016, 0.007], [0.012, 0.009], [0.0, 0.009]], 16, K.CHROME, EK.M, 0.9)
	EK.flat(k, CASE, xf * EK.at(0, 0, 0.0094), 0.0024, 0.0110, EK.SOOT, EK.P, 0.0)


static func vending(k: Dictionary) -> void:
	var w := 0.76
	var h := 1.62
	var d := 0.40
	var y0 := 0.055
	EK.box(k, CASE, Vector3(0, 0.030, 0), Vector3(w - 0.04, 0.060, d - 0.04), 0.002, DARK, EK.P, 0.3)
	# the case: a shell open in front, closed by panels round a window
	EK.put(k, CASE, EK.at(0, y0 + h * 0.5, -d * 0.5), EK.rr(w, h, 0.030, 4), [[0.006, 0.0], [0.0, 0.004], [0.0, d - 0.008], [0.0024, d - 0.0024], [0.008, d], [0.030, d], [0.032, d - 0.002]], SEA, EK.P, 0.6, {"cap": false, "foot": true, "bev": 0.0})
	var zf := d * 0.5
	var x0 := -0.300
	var x1 := 0.300
	var y1 := 0.640      # (the window's foot and head)
	var y2 := 1.370
	for e: Array in [[Vector3(0, (y2 + y0 + h - 0.028) * 0.5, 0), Vector2(w - 0.056, y0 + h - 0.028 - y2)], [Vector3(0, (y1 + y0 + 0.028) * 0.5, 0), Vector2(w - 0.056, y1 - y0 - 0.028)],
			[Vector3((x0 - w * 0.5 + 0.028) * 0.5, (y1 + y2) * 0.5, 0), Vector2(x0 + w * 0.5 - 0.028, y2 - y1)], [Vector3((x1 + w * 0.5 - 0.028) * 0.5, (y1 + y2) * 0.5, 0), Vector2(w * 0.5 - 0.028 - x1, y2 - y1)]]:
		EK.box(k, CASE, (e[0] as Vector3) + Vector3(0, 0, zf - 0.0040), Vector3(e[1].x + 0.001, e[1].y + 0.0005, 0.006), 0.0, SEA, EK.P, 0.6)
	EK.frame(k, CASE, EK.at((x0 + x1) * 0.5, (y1 + y2) * 0.5, zf - 0.001), EK.rr(x1 - x0 + 0.036, y2 - y1 + 0.036, 0.022, 4), 0.020, 0.012, 0.016, K.CHROME, EK.M, 0.9)
	EK.put(k, GLASS, EK.at((x0 + x1) * 0.5, (y1 + y2) * 0.5, zf - 0.002), EK.rr(x1 - x0, y2 - y1, 0.008, 2), [[0.0, 0.0], [0.0, 0.002]], Color(0.72, 0.84, 0.88), 0.0, 0.09, {"bev": 0.0})
	# inside: pale walls, a strip of light, three columns of boxes on steel shelves
	EK.box(k, CASE, Vector3(0, (y1 + y2) * 0.5, -0.050), Vector3(x1 - x0 + 0.03, y2 - y1 + 0.02, 0.004), 0.0, Color(0.88, 0.92, 0.90), EK.P, 0.2)
	for s: float in [-1.0, 1.0]:
		EK.box(k, CASE, Vector3(s * (x1 + 0.006), (y1 + y2) * 0.5, 0.070), Vector3(0.006, y2 - y1 + 0.02, 0.240), 0.0, Color(0.80, 0.86, 0.84), EK.P, 0.2)
		EK.box(k, CASE, Vector3(0, (y1 if s < 0.0 else y2) + s * 0.006, 0.070), Vector3(x1 - x0 + 0.02, 0.006, 0.240), 0.0, Color(0.80, 0.86, 0.84), EK.P, 0.2)
		EK.box(k, CASE, Vector3(s * 0.100, (y1 + y2) * 0.5 + 0.020, 0.030), Vector3(0.006, y2 - y1 - 0.040, 0.150), 0.0, K.CHROME, EK.M, 0.6)
	EK.pane(k, LIT, EK.face(Vector3(0, y2 - 0.0005, 0.150), -Y, Z), 0.560, 0.026, Color(0.93, 0.98, 1.0), 0.0, 0.35)
	EK.piv(k, "box", EK.at(0.0, 0.914, 0.066))
	var kinds := [[Color(0.80, 0.24, 0.24), "SUDS"], [Color(0.93, 0.76, 0.26), "STARCH"], [Color(0.24, 0.40, 0.70), "BLEACH"]]
	for c in 3:
		for r in 4:
			var at := Vector3((c - 1) * 0.200, 0.700 + r * 0.166, 0.066)
			EK.box(k, CASE, at + Vector3(0, -0.0035, -0.010), Vector3(0.186, 0.004, 0.120), 0.0, K.CHROME, EK.M, 0.7)
			var it: Array = kinds[(c + r) % 3]
			for deep in 2:
				if deep == 1 and not (c == 1 and r == 1):
					continue
				var part := "box|soft" if c == 1 and r == 1 and deep == 0 else SOFT
				var p := Vector3(0, 0, 0) if part != SOFT else at + Vector3(0, 0.048 + 0.0, -0.075 * deep)
				if part != SOFT:
					p = Vector3.ZERO + Vector3(0, 0.0, 0)
				K.board(k, part, p, Vector3(0.118, 0.096, 0.052), 0, it[0], K.CARD + 0.2 + 0.05 * r, 0.0015, 0.5)
				EK.words(k, part, Transform3D(Basis(), p + Vector3(0, 0.012, 0.0266)), it[1], 0.021, 0.100, Color(0.97, 0.96, 0.92), K.CARD + 0.4, 0.5)
				EK.stroke(k, part, Transform3D(Basis(), p + Vector3(0, -0.022, 0.0266)), [Vector2(-0.045, 0), Vector2(0.045, 0)], 0.0050, Color(0.97, 0.96, 0.92), K.CARD + 0.4, 0.5)
	# the sign over it, the knobs under it, the coin slot, the flap
	var sg := EK.at(0, 1.520, zf)
	EK.put(k, CASE, sg, EK.rr(0.600, 0.190, 0.020, 4), [[0.0, 0.0], [0.0, 0.010], [0.004, 0.014]], Color(0.95, 0.93, 0.86), EK.P, 0.4, {"bev": 0.0})
	EK.words(k, CASE, sg * EK.at(0, 0.024, 0.0144), "SOAP OPERA", 0.062, 0.54, Color(0.80, 0.20, 0.30), EK.P, 0.4)
	EK.words(k, CASE, sg * EK.at(0, -0.050, 0.0144), "TURN THE KNOB. TURN OVER A NEW LEAF.", 0.0165, 0.54, DARK, EK.P, 0.4)
	for i in 3:
		var x := (i - 1) * 0.200
		var kn := EK.at(x, 0.555, zf)
		EK.put(k, CASE, kn, EK.circle(0.046, 28), [[0.0, 0.0], [0.0006, 0.003], [0.004, 0.004]], K.CHROME, EK.M, 0.8, {"bev": 0.0})
		EK.words(k, CASE, EK.at(x, 0.492, zf + 0.0006), ["25c", "50c", "1 SIN"][i], 0.018, 0.09, Color(0.95, 0.93, 0.86), EK.P, 0.4)
		var part := "knob|case" if i == 1 else CASE
		var kx := Transform3D() if i == 1 else kn * EK.at(0, 0, 0.0040)
		if i == 1:
			EK.piv(k, "knob", kn * EK.at(0, 0, 0.0040))
		K.turn(k, part, kx * Transform3D(Basis(X, PI * 0.5), Vector3.ZERO), [[0.030, 0.0], [0.029, 0.012], [0.024, 0.015], [0.0, 0.016]], 20, DARK, EK.P, 0.6)
		EK.pod(k, part, kx * Vector3(0, 0, 0.022), Vector3(0.013, 0.056, 0.022), 0.005, 0.004, DARK, EK.P, 0.6, kx.basis)
		EK.box(k, part, kx * Vector3(0, 0.020, 0.0336), Vector3(0.003, 0.012, 0.0012), 0.0, WHITE, EK.P, 0.4, kx.basis)
	_slide(k, EK.at(0.270, 0.400, zf + 0.0002))
	_lock(k, EK.at(-0.295, 0.400, zf + 0.0002))
	var tr := EK.at(0, 0.260, zf)
	EK.put(k, CASE, tr, EK.rr(0.420, 0.170, 0.018, 4), [[0.0, 0.0], [0.0, 0.010], [0.004, 0.014], [0.014, 0.013], [0.018, 0.001]], K.CHROME, EK.M, 0.85, {"bev": 0.0})
	EK.flat(k, CASE, tr * EK.at(0, 0, 0.0016), 0.384, 0.134, EK.SOOT, EK.P, 0.1)
	EK.piv(k, "flap", tr * EK.at(0, 0.060, 0.0090))
	EK.put(k, "flap|case", EK.at(0, -0.060, -0.0030), EK.rr(0.376, 0.122, 0.006, 2), [[0.0, 0.0], [0.0, 0.004], [0.001, 0.005]], Color(0.62, 0.64, 0.67), EK.M, 0.6, {"foot": true, "bev": 0.0})
	EK.words(k, "flap|case", EK.at(0, -0.060, 0.0024), "PUSH", 0.030, 0.2, DARK, EK.P, 0.4)
	var b := EK.face(Vector3(0, 0.8, -d * 0.5), -Z)
	EK.sticker(k, b * EK.at(0.16, 0.40, 0.0006), 0.11, 0.070, 0.27)
	EK.louvers(k, b * EK.at(0, -0.45, 0.0002), 0.36, 0.14, 9, SEA.darkened(0.2), EK.P, 0.3)


static func sock_jar(k: Dictionary) -> void:
	var r := 0.152
	# the jar: thick glass, inside and out, a rolled rim; a paper label tied on with string
	K.turn(k, GLASS, Transform3D(), [[r - 0.022, 0.0005], [r - 0.006, 0.004], [r, 0.018], [r, 0.330], [r - 0.006, 0.366], [r - 0.026, 0.396], [r - 0.034, 0.412], [r - 0.034, 0.432], [r - 0.026, 0.438], [r - 0.024, 0.446], [r - 0.032, 0.452], [r - 0.042, 0.448], [r - 0.044, 0.430], [r - 0.040, 0.408], [r - 0.032, 0.392], [r - 0.012, 0.362], [r - 0.006, 0.330], [r - 0.006, 0.020], [r - 0.012, 0.008], [r - 0.030, 0.005], [0.0, 0.005]], 40, Color(0.74, 0.86, 0.88), 0.0, 0.10)
	K.turn(k, CASE, Transform3D(), [[0.0, 0.0], [r - 0.024, 0.0], [r - 0.022, 0.002]], 32, Color(0.62, 0.72, 0.74), EK.P, 0.8)
	var lab := []
	for y: float in [0.262, 0.128]:
		var line := []
		for i in 17:
			var a := lerpf(-0.86, 0.86, i / 16.0)
			line.append(Vector3(sin(a) * (r + 0.0012), y, cos(a) * (r + 0.0012)))
		lab.append(line)
	K.skin(k, SOFT, Transform3D(), lab, Color(0.93, 0.87, 0.72), K.CARD + 0.3, {"al": 0.1})
	for e: Array in [["LOST", 0.234, 0.026, 0.12], ["SOCKS", 0.200, 0.026, 0.15], ["LAST SEEN IN THE DRYER", 0.166, 0.0100, 0.165], ["REWARD: THE OTHER ONE", 0.148, 0.0085, 0.165]]:
		var sub := {}
		EK.words(sub, "t", Transform3D(), e[0], e[2], e[3], Color(0.30, 0.16, 0.12), K.CARD + 0.4, 0.1)
		var t: SW.Bag = sub["t"]
		var b := S.bag(k, SOFT)
		for i in t.v.size():      # (bent round the jar)
			var a := t.v[i].x / (r + 0.0022)
			b.v.append(Vector3(sin(a) * (r + 0.0022), t.v[i].y + float(e[1]), cos(a) * (r + 0.0022)))
			b.n.append(Vector3(sin(a), 0, cos(a)))
		b.c.append_array(t.c)
		b.u.append_array(t.u)
		b.w.append_array(t.w)
	EK.piv(k, "socks", EK.at(0, 0.0045, 0))
	var cols := [Color(0.82, 0.24, 0.28), Color(0.93, 0.90, 0.84), Color(0.24, 0.44, 0.68), Color(0.90, 0.68, 0.26), Color(0.24, 0.54, 0.46), Color(0.62, 0.40, 0.62), Color(0.34, 0.33, 0.40), Color(0.92, 0.58, 0.60)]
	var kinds := [K.STRIPE, K.KNIT, K.DOTS, K.STRIPE, K.TERRY, K.CHECK, K.KNIT, K.DOTS]
	for i in 21:      # (rolled up, three rings of seven, room in the middle for somebody)
		var lay := i / 7
		var a := TAU * (i % 7) / 7.0 + lay * 0.45
		var at := Vector3(cos(a) * 0.092, 0.054 + lay * 0.080, sin(a) * 0.092)
		K.crumple(k, "socks|soft", Transform3D(Basis(Vector3(sin(i * 2.0), 0.6, cos(i * 3.0)).normalized(), i * 1.9), at), 0.046, 0.042, cols[(i * 3) % 8], float(kinds[(i * 5) % 8]) + fposmod(0.13 + i * 0.17, 0.9), {"round": true, "n": 12, "rings": 4, "rough": 0.11, "pat": 0.018, "al": 0.5})
	# two odd ones that come up when it shrugs (laundry_props.gd): a leg each, and a foot that turns over on it like a hand
	for e: Array in [[-1.0, "L", Color(0.24, 0.44, 0.68), Color(0.93, 0.90, 0.84), K.DOTS + 0.4], [1.0, "R", Color(0.82, 0.24, 0.28), Color(0.90, 0.68, 0.26), K.STRIPE + 0.7]]:
		var wrist := EK.at(float(e[0]) * 0.068, 0.262, 0.016)
		EK.piv(k, "arm" + e[1], wrist)
		EK.piv(k, "hand" + e[1], wrist)
		K.hide(k, "arm" + e[1])
		K.hide(k, "hand" + e[1])
		K.loft(k, "arm%s|soft" % e[1], Transform3D(), [Vector3(0, -0.250, 0), Vector3(0, -0.170, 0), Vector3(0, -0.080, 0), Vector3(0, -0.012, 0), Vector3(0, 0.004, 0), Vector3(0, 0.012, 0)], K.ring(0.0190, 12), e[2], e[4],
				{"pat": 0.018, "al": 0.6, "ends": [0, 2], "size": [1.05, 1.0, 1.0, 1.0, 0.86, 0.5]})
		K.loft(k, "hand%s|soft" % e[1], Transform3D(), [Vector3(0, -0.012, 0), Vector3(0, 0.0, 0), Vector3(0, 0.020, 0), Vector3(0, 0.040, 0), Vector3(0, 0.056, 0), Vector3(0, 0.064, 0), Vector3(0, 0.068, 0)], K.ring(0.0260, 12, 0.72), e[2], e[4],
				{"side": Z, "pat": 0.018, "al": 0.6, "ends": [2, 2], "size": [0.60, 0.84, 0.98, 1.08, 1.06, 0.92, 0.70], "cols": [e[2], e[2], e[2], e[2], e[2], e[2], e[2], e[3], e[3], e[3], e[3], e[3], e[3]]})   # (its ends are three rows more each: loft())
	# the puppet: a striped sock on nobody's hand, button eyes, a red mouth, two knots for horns
	EK.piv(k, "puppet", EK.at(0, 0.0, 0))
	var sk := Color(0.90, 0.62, 0.24)
	var p := "puppet|soft"
	K.loft(k, p, Transform3D(), S.bend([Vector3(0, 0.030, -0.004), Vector3(0, 0.120, -0.008), Vector3(0, 0.200, -0.010), Vector3(0, 0.252, -0.004), Vector3(0, 0.282, 0.022), Vector3(0, 0.284, 0.058)], 3), K.ring(0.040, 14, 0.86), sk, K.STRIPE + 0.35, {"pat": 0.030, "al": 0.6, "ends": [0, 2],
			"size": [1.0, 1.0, 1.0, 0.98, 0.97, 0.96, 0.95, 0.94, 0.95, 0.98, 1.0, 1.02, Vector2(1.06, 0.95), Vector2(1.08, 0.80), Vector2(1.06, 0.66), Vector2(1.0, 0.50)]})
	EK.piv(k, "jaw", EK.at(0, 0.262, 0.014))
	K.loft(k, "jaw|soft", Transform3D(), [Vector3(0, -0.006, -0.012), Vector3(0, -0.010, 0.016), Vector3(0, -0.006, 0.046), Vector3(0, -0.003, 0.058)], K.ring(0.036, 12, 0.34), sk, K.STRIPE + 0.35, {"pat": 0.030, "al": 0.6, "ends": [2, 2], "size": [0.9, 1.0, 0.95, 0.70]})
	EK.put(k, "jaw|soft", EK.face(Vector3(0, 0.0052, 0.022), Y, -Z), EK.poly(EK.oval(0.026, 0.032, 14)), [[0.0, 0.0], [0.003, 0.0022]], Color(0.80, 0.16, 0.22), K.TERRY + 0.4, 0.4, {"bev": 0.0})
	for s: float in [-1.0, 1.0]:
		var e := Transform3D(Basis(), Vector3(s * 0.020, 0.308, 0.040)) * Transform3D(Basis(X, 0.75), Vector3.ZERO)
		K.turn(k, p, e, [[0.0135, 0.0], [0.0135, 0.004], [0.0115, 0.0055], [0.009, 0.0045], [0.0, 0.0045]], 14, Color(0.96, 0.95, 0.92) if s < 0.0 else Color(0.32, 0.55, 0.74), K.CARD + 0.2, 0.7)
		K.turn(k, p, e * EK.at(0, 0.0046, 0), [[0.0050, 0.0], [0.0042, 0.0022], [0.0, 0.0030]], 8, Color(0.06, 0.05, 0.06), K.CARD + 0.3, 0.8)
		K.loft(k, p, Transform3D(), [Vector3(s * 0.024, 0.310, 0.008), Vector3(s * 0.036, 0.328, 0.004), Vector3(s * 0.034, 0.346, 0.004)], K.ring(0.0075, 7), Color(0.78, 0.18, 0.20), K.YARN + 0.4, {"pat": 0.008, "size": [1.0, 0.8, 0.30], "ends": [0, 2]})
