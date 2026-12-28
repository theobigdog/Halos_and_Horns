# The shapes of the household props (household_props.gd). x across, y up, z toward whoever looks. All of it is our own.
extends RefCounted

const K = preload("res://scripts/household_props_kit.gd")
const EK = preload("res://scripts/electronics_kit.gd")
const S = preload("res://scripts/finish2_b18.gd")
const SW = preload("res://scripts/finish_switches.gd")

const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const SOFT := "body|soft"
const CASE := "body|case"


static func build(k: Dictionary, id: String) -> void:
	match id:
		"house_broom": broom(k)
		"house_mop_bucket": mop_bucket(k)
		"house_vacuum": vacuum(k)
		"house_dustpan": dustpan(k)
		"house_ironing_board": ironing_board(k)
		"house_feather_duster": feather_duster(k)
		"house_laundry_basket": basket(k)
		"house_fan": fan(k)
		"house_sewing_machine": sewing_machine(k)
		"house_toaster": toaster(k)


# ---------------------------------------------------------------- folded clothes

# What is in the stack, from the top down, over and over: [how thick a layer is, layers, color, sort and seed, pattern, a neck?, how wide, how deep]
const PILE := [
	[0.0125, 3, Color(0.93, 0.91, 0.86), 0.21, 0.03, true, 0.95, 0.93],
	[0.0190, 2, Color(0.84, 0.60, 0.22), 5.37, 0.03, false, 1.00, 0.98],
	[0.0100, 4, Color(0.24, 0.37, 0.57), 4.43, 0.03, false, 0.90, 0.95],
	[0.0125, 3, Color(0.85, 0.35, 0.39), 2.52, 0.028, true, 0.96, 0.94],
	[0.0220, 2, Color(0.55, 0.74, 0.70), 6.61, 0.03, false, 1.00, 1.00],
	[0.0125, 3, Color(0.19, 0.28, 0.48), 1.18, 0.032, true, 0.94, 0.92],
	[0.0190, 2, Color(0.66, 0.36, 0.42), 5.73, 0.03, false, 0.98, 0.97],
	[0.0110, 4, Color(0.62, 0.55, 0.43), 0.66, 0.03, false, 0.91, 0.95],
	[0.0125, 3, Color(0.20, 0.52, 0.52), 3.29, 0.036, true, 0.95, 0.93],
	[0.0220, 2, Color(0.93, 0.80, 0.60), 6.24, 0.03, false, 0.99, 1.00],
]


static func _thick(i: int) -> float:
	var e: Array = PILE[i % PILE.size()]
	return float(e[0]) * (1.0 + 1.04 * (int(e[1]) - 1))


static func stack_height(n: int) -> float:
	var h := 0.0095
	for i in n:
		h += _thick(i)
	return h


# n garments; they hop in as many as eight bundles (Act_s0 at the bottom).
static func stack(k: Dictionary, n: int) -> void:
	var y := stack_height(n) - 0.0095
	var bundles := mini(n, 8)
	for i in n:      # (from the top)
		var e: Array = PILE[i % PILE.size()]
		var part := "s%d" % int(float(n - 1 - i) * bundles / n)
		y -= _thick(i)
		if y < 0.0005:
			y = 0.0
		var own := sin(i * 12.9898 + 4.1)
		var way := cos(i * 7.31 + 1.0)
		var xf := Transform3D(Basis(Y, 0.045 * own), Vector3(0.006 * way, y, 0.005 * own))
		K.folded(k, part + "|soft", xf, 0.335 * float(e[6]), 0.268 * float(e[7]), e[0], e[1], e[2], e[3], {"pat": e[4], "al": 0.6 if float(e[3]) > 5.0 else 0.35, "seg": 3 if n <= 16 else (2 if n <= 26 else 1)})
		if i == 0:
			K.neck(k, part + "|soft", xf * EK.at(0, _thick(i), -0.075), e[2], e[3], e[4])
			for j in 2:
				K.turn(k, part + "|soft", xf * EK.at(0, _thick(i) + 0.0002, -0.040 + j * 0.062), [[0.0060, 0.0], [0.0057, 0.0018], [0.0036, 0.0026], [0.0, 0.0018]], 8, Color(0.55, 0.42, 0.30), K.WIRE + 0.6, 0.3)
		EK.piv(k, part, Transform3D())


# ---------------------------------------------------------------- brooms and mops

# A flat bunch of straw or bristles, wide above `y0`: rows [[height, half wide, half deep], ...] from the top down, its tips uneven.
static func _bristles(k: Dictionary, b: String, xf: Transform3D, def: Array, col: Color, tips: Color, seed: float, n := 26) -> void:
	var rows := []
	var cols := []
	for i in def.size():
		var e: Array = def[i]
		var line := []
		for j in n:
			var a := TAU * j / n
			var c := cos(a)
			var s := sin(a)
			var last := i == def.size() - 1
			var jag := (0.5 + 0.5 * sin(j * 12.9898 + seed * 40.0)) * 0.016 if last else 0.0
			line.append(Vector3(signf(c) * pow(absf(c), 0.62) * float(e[1]), float(e[0]) + jag, signf(s) * pow(absf(s), 0.75) * float(e[2]) * (1.0 + 0.06 * sin(j * 5.0 + seed * 9.0))))
		rows.append(line)
		cols.append(col.lerp(tips, float(i) / (def.size() - 1)))
	K.skin(k, b, xf, rows, col, K.STRAW + seed, {"closed": true, "cols": cols})
	var under := []
	for f: float in [1.0, 0.45, 0.02]:      # (what is seen from below: a brush, going in a little)
		under.append((rows[def.size() - 1] as Array).map(func(p: Vector3) -> Vector3: return Vector3(p.x * f, p.y + (1.0 - f) * 0.02, p.z * f)))
	K.skin(k, b, xf, under, tips.darkened(0.45), K.STRAW + seed, {"closed": true})


# A cord or a wire round a bunch, at height y.
static func _tie(k: Dictionary, b: String, xf: Transform3D, y: float, hw: float, hd: float, r: float, col: Color, kind: float) -> void:
	var pts := []
	for j in 18:
		var a := TAU * j / 18.0
		pts.append(Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.62) * hw, y, signf(sin(a)) * pow(absf(sin(a)), 0.75) * hd))
	S.bag(k, b).grain = 0.012
	SW._round(S.bag(k, b), xf, pts, r, 5, Color(col.r, col.g, col.b, 0.5), {"closed": true, "side": Y, "seed": kind, "uv": 1})
	S.bag(k, b).grain = 0.0


static func broom(k: Dictionary) -> void:
	var b := "broom|soft"
	EK.piv(k, "broom", Transform3D())
	var straw := Color(0.87, 0.69, 0.36)
	_bristles(k, b, Transform3D(), [[0.400, 0.036, 0.030], [0.375, 0.050, 0.034], [0.335, 0.088, 0.036], [0.290, 0.112, 0.034], [0.200, 0.132, 0.033], [0.100, 0.150, 0.036], [0.0, 0.168, 0.042]], straw, straw.lightened(0.16), 0.23)
	for e: Array in [[0.292, 0.1125, 0.0350], [0.252, 0.1235, 0.0345], [0.212, 0.1310, 0.0340]]:
		_tie(k, b, Transform3D(), e[0], e[1], e[2], 0.0030, Color(0.76, 0.16, 0.18), K.YARN + 0.2)
	# bound to the stick with wire, and a cord over it
	K.turn(k, b, Transform3D(), [[0.041, 0.372], [0.034, 0.402], [0.0225, 0.440], [0.0205, 0.475], [0.0150, 0.479]], 16, Color(0.76, 0.16, 0.18), K.YARN + 0.4, 0.4, 0.006)
	K.stick(k, b, Vector3(0, 0.44, 0), Vector3(0, 1.395, 0), 0.0135, Color(0.80, 0.58, 0.34), K.WOOD + 0.3, {"n": 14, "al": 0.7})
	K.turn(k, b, Transform3D(), [[0.0143, 1.235], [0.0148, 1.238], [0.0148, 1.385], [0.0125, 1.402], [0.0070, 1.411], [0.0, 1.413]], 14, Color(0.76, 0.16, 0.18), K.CARD + 0.3, 0.6)
	K.turn(k, b, Transform3D(), [[0.0147, 1.205], [0.0152, 1.207], [0.0152, 1.219], [0.0147, 1.221]], 14, K.CREAM, K.CARD + 0.4, 0.6)
	K.bar(k, "broom|soft", [Vector3(0, 1.350, 0.014), Vector3(-0.022, 1.375, 0.021), Vector3(-0.030, 1.415, 0.018), Vector3(0.0, 1.440, 0.012), Vector3(0.030, 1.415, 0.018), Vector3(0.022, 1.375, 0.021), Vector3(0, 1.350, 0.014)], 0.0022, Color(0.93, 0.90, 0.82), K.YARN + 0.6, 0.4, 5, 3)
	for i in 3:
		K.puff(k, "dust%d" % i, Vector3([-0.10, 0.10, 0.0][i], 0.055, 0.0), 0.042, Color(0.80, 0.74, 0.64))


static func mop_bucket(k: Dictionary) -> void:
	var yel := Color(0.96, 0.74, 0.12)
	var dark := Color(0.16, 0.165, 0.18)
	# the bucket: a rounded tub that widens upward, open, on four casters
	EK.rise(k, CASE, EK.at(0, 0.062, 0.03), EK.rr(0.40, 0.32, 0.070, 6), [[0.052, 0.0], [0.044, 0.004], [0.038, 0.012], [0.008, 0.262], [0.008, 0.272], [0.0, 0.276], [0.0, 0.290], [0.003, 0.294], [0.012, 0.294], [0.0145, 0.288], [0.044, 0.030]], yel, EK.P, 0.45, {"cap": false, "foot": true, "bev": 0.0})
	EK.rise(k, CASE, EK.at(0, 0.10, 0.03), EK.rr(0.33, 0.25, 0.05, 5), [[0.0, 0.0], [0.0, 0.002]], yel.darkened(0.35), EK.P, 0.3, {"bev": 0.0})
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.085, 0.145]:
			K.castor(k, Vector3(s * 0.130, 0.024, z), 0.024, 0.016, 0.030, dark)
			EK.box(k, CASE, Vector3(s * 0.130, 0.066, z), Vector3(0.05, 0.016, 0.05), 0.003, yel.darkened(0.12), EK.P, 0.4)
	# what it says, front and back
	for f: float in [1.0, -1.0]:
		var xf := EK.face(Vector3(0, 0.205, 0.03 + f * 0.1395), Z * f) * EK.turn(-0.114, X)
		EK.put(k, CASE, xf * EK.at(0, 0.002, 0.0022), EK.poly([Vector2(-0.062, -0.048), Vector2(0.062, -0.048), Vector2(0.0, 0.060)]), [[0.0, 0.0], [0.0, 0.0012]], dark, EK.P, 0.4, {"bev": 0.0})
		EK.stroke(k, CASE, xf * EK.at(0, 0.002, 0.0038), [Vector2(-0.050, -0.041), Vector2(0.050, -0.041), Vector2(0.0, 0.046)], 0.0022, yel, EK.P, 0.4, true)
		# (a little devil going over on his back)
		EK.stroke(k, CASE, xf * EK.at(0, 0.002, 0.0038), [Vector2(-0.018, -0.030), Vector2(0.004, -0.024), Vector2(0.022, -0.006)], 0.0042, yel, EK.P, 0.4)
		EK.stroke(k, CASE, xf * EK.at(0, 0.002, 0.0038), [Vector2(0.004, -0.024), Vector2(0.016, -0.028), Vector2(0.030, -0.020)], 0.0030, yel, EK.P, 0.4)
		EK.put(k, CASE, xf * EK.at(-0.020, -0.012, 0.0034), EK.circle(0.0066, 10), [[0.0, 0.0], [0.0, 0.0004]], yel, EK.P, 0.4, {"bev": 0.0})
		for h: float in [-1.0, 1.0]:
			EK.stroke(k, CASE, xf * EK.at(-0.020, -0.012, 0.0038) * EK.turn(0.5), [Vector2(h * 0.004, 0.004), Vector2(h * 0.0085, 0.011)], 0.0016, yel, EK.P, 0.4)
		EK.words(k, CASE, xf * EK.at(0, -0.064, 0.0030), "WET FLOOR", 0.017, 0.20, dark, EK.P, 0.4)
	# the water, its foam, the wringer at the back with its lever
	EK.piv(k, "water", EK.at(0, 0.268, 0.03))
	EK.rise(k, "water|case", EK.at(0, -0.004, 0), EK.rr(0.365, 0.285, 0.055, 5), [[0.0, 0.0], [0.0, 0.004]], Color(0.42, 0.56, 0.62), EK.P, 0.9, {"bev": 0.0})
	for e: Array in [[-0.115, 0.055, 0.036], [-0.070, 0.085, 0.028], [-0.130, 0.005, 0.026], [0.105, 0.080, 0.032], [0.135, 0.040, 0.022], [0.060, 0.100, 0.022], [-0.030, 0.105, 0.018], [0.14, -0.02, 0.02]]:
		K.turn(k, "water|soft", EK.at(e[0], 0.0, e[1]), [[float(e[2]), 0.0], [float(e[2]) * 0.92, float(e[2]) * 0.30], [float(e[2]) * 0.6, float(e[2]) * 0.52], [0.0, float(e[2]) * 0.60]], 10, Color(0.95, 0.97, 0.99), K.CARD + 0.2, 0.4)
	var w := EK.at(0, 0.345, -0.115)
	EK.rise(k, CASE, w * EK.at(0, 0.0, 0), EK.rr(0.30, 0.13, 0.02, 3), [[0.018, 0.0], [0.0, 0.10], [0.0, 0.125], [0.002, 0.128], [0.009, 0.128], [0.011, 0.124], [0.026, 0.0], [0.018, 0.0]], dark, EK.P, 0.35, {"cap": false, "bev": 0.0})
	for i in 7:
		EK.box(k, CASE, w * Vector3(-0.114 + i * 0.038, 0.030, 0), Vector3(0.016, 0.008, 0.095), 0.0, dark.lightened(0.1), EK.P, 0.3)
	for s: float in [-1.0, 1.0]:
		EK.box(k, CASE, w * Vector3(s * 0.155, 0.045, 0), Vector3(0.012, 0.12, 0.05), 0.002, EK.STEEL, EK.M, 0.5)
	K.bar(k, CASE, [w * Vector3(0.166, 0.06, 0), w * Vector3(0.190, 0.075, 0), w * Vector3(0.196, 0.22, -0.02), w * Vector3(0.196, 0.33, -0.05)], 0.008, EK.STEEL, EK.M, 0.7, 8, 3)
	K.bar(k, CASE, [w * Vector3(0.196, 0.29, -0.0385), w * Vector3(0.196, 0.40, -0.071)], 0.013, Color(0.80, 0.18, 0.15), EK.P, 0.4, 10)
	# the mop, standing in it
	EK.piv(k, "mop", Transform3D(Basis(Z, 0.10) * Basis(X, -0.10), Vector3(0.045, 0.285, 0.055)))
	var mb := "mop|soft"
	K.stick(k, mb, Vector3(0, 0.135, 0), Vector3(0, 1.10, 0), 0.0125, Color(0.80, 0.58, 0.34), K.WOOD + 0.5, {"n": 12, "al": 0.7})
	K.turn(k, mb, EK.at(0, 1.10, 0), [[0.0130, -0.09], [0.0136, -0.088], [0.0136, 0.0], [0.010, 0.010], [0.0, 0.014]], 12, Color(0.22, 0.44, 0.66), K.CARD + 0.3, 0.6)
	K.turn(k, "mop|case", EK.at(0, 0.10, 0), [[0.030, 0.0], [0.034, 0.012], [0.030, 0.036], [0.017, 0.048], [0.0165, 0.085], [0.013, 0.088]], 14, Color(0.22, 0.44, 0.66), EK.P, 0.5)
	for i in 26:      # (strands: out from the clamp, over, and down into the water)
		var a := TAU * i / 26.0 + 0.1 * sin(i * 7.0)
		var out := 0.050 + 0.028 * (0.5 + 0.5 * sin(i * 4.7))
		var d := Vector3(cos(a), 0, sin(a) * 0.85)
		var top := 0.112 if i % 2 == 0 else 0.100
		var path := []
		for u: float in [0.0, 0.25, 0.55, 1.0]:
			path.append(d * (0.016 + out * sin(u * PI * 0.62)) + Vector3(0.004 * sin(i * 3.0 + u * 5.0), top + 0.018 * sin(u * PI * 0.8) - 0.185 * u * u, 0))
		K.loft(k, mb, Transform3D(), path, K.ring(0.0088, 5), Color(0.90, 0.87, 0.78).darkened(0.10 * (0.5 + 0.5 * sin(i * 2.1))), K.YARN + fposmod(i * 0.17, 0.9), {"pat": 0.011, "size": [0.8, 1.05, 1.0, 0.8], "ends": [0, 2]})
	for i in 5:
		K.puff(k, "bub%d" % i, Vector3([-0.12, 0.10, -0.06, 0.13, 0.02][i], 0.285, [0.08, 0.10, 0.12, 0.02, 0.13][i]), [0.022, 0.028, 0.017, 0.020, 0.024][i], Color(0.85, 0.94, 1.0), true)


static func dustpan(k: Dictionary) -> void:
	var g := Color(0.20, 0.52, 0.44)
	# a lobby pan: a hood open in front, on a long handle, tipped back a little on its heel
	EK.piv(k, "pan", EK.at(0, 0.0, -0.075))
	var b := "pan|case"
	var side := []
	for s: float in [-1.0, 1.0]:
		var o := EK.poly([Vector2(-0.125, 0.0), Vector2(0.125, 0.0), Vector2(0.118, 0.020), Vector2(0.010, 0.135), Vector2(-0.100, 0.140), Vector2(-0.125, 0.115)])
		EK.put(k, b, Transform3D(Basis(-Z, Y, X), Vector3(s * 0.139 - 0.003, 0.004, 0.075)) * Transform3D(Basis(Y, PI), Vector3.ZERO) * EK.at(0, 0, -0.006), o, [[0.0, 0.0], [0.0, 0.006]], g, EK.P, 0.45, {"foot": true})
		side.append(s)
	EK.box(k, b, Vector3(0, 0.007, 0.075), Vector3(0.276, 0.006, 0.25), 0.002, g, EK.P, 0.45)
	EK.box(k, b, Vector3(0, 0.0045, 0.206), Vector3(0.276, 0.004, 0.022), 0.0015, EK.BLACK, EK.R, 0.2)
	EK.box(k, b, Vector3(0, 0.065, -0.048), Vector3(0.276, 0.120, 0.006), 0.002, g, EK.P, 0.45)
	EK.box(k, b, Vector3(0, 0.1405, 0.002), Vector3(0.276, 0.006, 0.108), 0.002, g, EK.P, 0.45, Basis(X, 0.045))
	EK.words(k, b, EK.face(Vector3(0, 0.1445, 0.004), Y, -Z), "DUST TO DUST", 0.020, 0.22, K.CREAM, EK.P, 0.4)
	EK.box(k, b, Vector3(0, 0.150, -0.035), Vector3(0.055, 0.030, 0.034), 0.004, g.darkened(0.15), EK.P, 0.45)
	K.bar(k, b, [Vector3(0, 0.150, -0.035), Vector3(0, 0.86, -0.035)], 0.0105, K.CHROME, EK.M, 0.8, 12)
	K.turn(k, b, EK.at(0, 0.80, -0.035), [[0.0112, 0.0], [0.0165, 0.004], [0.0175, 0.05], [0.0160, 0.115], [0.0175, 0.150], [0.012, 0.162], [0.0, 0.165]], 14, EK.BLACK, EK.R, 0.3)
	# (its clip, and the little broom that lives in it)
	EK.box(k, b, Vector3(0.030, 0.62, -0.035), Vector3(0.052, 0.026, 0.024), 0.004, EK.BLACK, EK.P, 0.4)
	EK.piv(k, "brush", EK.at(0.066, 0.012, -0.110))
	var bb := "brush|soft"
	_bristles(k, bb, Transform3D(), [[0.195, 0.054, 0.017], [0.180, 0.066, 0.020], [0.110, 0.074, 0.022], [0.0, 0.088, 0.027]], Color(0.24, 0.25, 0.27), Color(0.34, 0.35, 0.38), 0.47, 20)
	EK.pod(k, "brush|case", Vector3(0, 0.205, 0), Vector3(0.118, 0.040, 0.044), 0.012, 0.006, g, EK.P, 0.45)
	K.bar(k, "brush|case", [Vector3(0, 0.22, 0), Vector3(0, 0.82, 0)], 0.0088, K.CHROME, EK.M, 0.8, 10)
	K.turn(k, "brush|case", EK.at(0, 0.76, 0), [[0.0094, 0.0], [0.0145, 0.004], [0.0150, 0.10], [0.010, 0.112], [0.0, 0.114]], 12, EK.BLACK, EK.R, 0.3)
	# what there is to sweep: a dust bunny (with horns)
	EK.piv(k, "bunny", EK.at(0.0, 0.012, 0.0))
	K.hide(k, "bunny")
	K.crumple(k, "bunny|soft", EK.at(0, 0.030, 0), 0.034, 0.030, Color(0.60, 0.58, 0.60), K.TERRY + 0.3, {"round": true, "n": 12, "rings": 4, "rough": 0.10, "al": 0.9})
	for s: float in [-1.0, 1.0]:
		K.loft(k, "bunny|soft", Transform3D(), [Vector3(s * 0.012, 0.052, 0), Vector3(s * 0.020, 0.068, 0), Vector3(s * 0.017, 0.082, 0)], K.ring(0.005, 5), Color(0.50, 0.48, 0.50), K.TERRY + 0.5, {"size": [1.0, 0.8, 0.2], "ends": [0, 2]})
		K.turn(k, "bunny|soft", Transform3D(Basis(X, PI * 0.5), Vector3(s * 0.011, 0.037, 0.031)), [[0.0052, 0.0], [0.004, 0.003], [0.0, 0.0042]], 8, Color(0.05, 0.04, 0.05), K.CARD + 0.2, 0.8)
	K.puff(k, "dust0", Vector3(0.0, 0.07, 0.0), 0.05, Color(0.80, 0.76, 0.70))


static func feather_duster(k: Dictionary) -> void:
	# it stands on its feathers as on a skirt, its handle up, a loop to hang it by
	var wood := Color(0.40, 0.235, 0.15)
	EK.piv(k, "duster", Transform3D())
	var b := "duster|soft"
	K.turn(k, b, Transform3D(), [[0.0, 0.236], [0.022, 0.238], [0.026, 0.248], [0.026, 0.262], [0.019, 0.276], [0.0125, 0.292], [0.0105, 0.330], [0.0120, 0.360], [0.0165, 0.372], [0.0165, 0.380], [0.0115, 0.392], [0.0110, 0.450], [0.0140, 0.520], [0.0150, 0.560], [0.0125, 0.592], [0.0095, 0.604], [0.0130, 0.614], [0.0135, 0.624], [0.009, 0.634], [0.0, 0.637]], 16, wood, K.WOOD + 0.3, 0.8)
	K.turn(k, b, Transform3D(), [[0.0262, 0.249], [0.0274, 0.251], [0.0274, 0.259], [0.0262, 0.261]], 18, K.BRASS, K.WIRE + 0.2, 0.8)
	K.bar(k, b, [Vector3(0.0, 0.632, 0), Vector3(0.016, 0.650, 0.002), Vector3(0.021, 0.678, 0.003), Vector3(0.0, 0.700, 0.0), Vector3(-0.021, 0.678, -0.003), Vector3(-0.016, 0.650, -0.002), Vector3(0.0, 0.632, 0)], 0.0022, Color(0.30, 0.17, 0.12), K.YARN + 0.3, 0.3, 5, 3)
	var tones := [Color(0.61, 0.50, 0.61), Color(0.71, 0.61, 0.70), Color(0.50, 0.40, 0.51), Color(0.80, 0.73, 0.78)]
	for i in 92:      # (plumes from under the collar: the inner ones straight down, the outer ones out over them, all curling up at their tips)
		var u0 := float(i) / 91.0
		var a := i * 2.39996
		var lean := lerpf(0.16, 1.12, pow(u0, 0.8)) + 0.06 * sin(i * 3.1)
		var long := lerpf(0.255, 0.215, u0) * (1.0 + 0.06 * sin(i * 5.3))
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var wide := lerpf(0.030, 0.037, u0)
		var rows := []
		var c := Vector3(0, 0.240 + 0.010 * u0, 0) + d * lerpf(0.006, 0.020, u0)
		for q in 7:
			var u := q / 6.0
			var w := wide * pow(sin(PI * clampf(0.10 + u * 0.74, 0.0, 1.0)), 0.7)
			var cup := w * 0.38 * (0.3 + u)
			var at := Vector3(c.x, maxf(c.y, 0.004 + 0.010 * u0 + 0.006 * u), c.z)
			rows.append([at - side * w - d * cup, at, at + side * w - d * cup])
			var bend := lean * (0.75 + 0.35 * sin(PI * u)) + 0.55 * u * u * u      # (0 straight down, more: outward)
			c += (Y * -cos(bend) + d * sin(bend)) * long / 6.0
		var col: Color = tones[i % 4]
		var bag := S.bag(k, b)
		for q in 6:
			for h in 2:
				var qd := []
				for e: Array in [[q, h], [q + 1, h], [q + 1, h + 1], [q, h + 1]]:
					var p: Vector3 = rows[e[0]][e[1]]
					var nn := (p - Vector3(0, 0.10, 0)) * Vector3(1.0, 0.8, 1.0)
					qd.append([p, (nn.normalized() + side * (float(e[1]) - 1.0) * 0.30 + Y * 0.12).normalized(), Color(col.r, col.g, col.b, 0.6), Vector2(float(e[1]) - 1.0, float(e[0]) / 6.0)])
				bag.quad(Transform3D(), qd[0], qd[1], qd[2], qd[3], K.PLUME + fposmod(i * 0.137, 0.95))
	for i in 3:
		K.puff(k, "dust%d" % i, Vector3([-0.10, 0.11, 0.01][i], [0.06, 0.09, 0.16][i], [0.06, 0.04, 0.08][i]), 0.045, Color(0.86, 0.83, 0.80))


# ---------------------------------------------------------------- machines

static func vacuum(k: Dictionary) -> void:
	var red := Color(0.70, 0.12, 0.13)
	var dark := Color(0.13, 0.13, 0.145)
	# the head: a low wedge with a rubber bumper, a window onto its brush, a lamp in front, two wheels behind
	EK.rise(k, CASE, EK.at(0, 0.012, 0.055), EK.rr(0.33, 0.235, 0.040, 6), [[0.010, 0.0], [0.002, 0.003], [0.0, 0.010], [0.0, 0.030], [0.004, 0.036], [0.012, 0.048], [0.030, 0.062], [0.052, 0.070], [0.070, 0.072]], red, EK.P, 0.75, {"bev": 0.0})
	EK.rise(k, CASE, EK.at(0, 0.020, 0.055), EK.rr(0.342, 0.247, 0.046, 6), [[0.004, 0.0], [0.0, 0.003], [0.0, 0.013], [0.004, 0.016]], EK.BLACK, EK.R, 0.2, {"bev": 0.0})
	EK.put(k, CASE, EK.face(Vector3(0, 0.0835, 0.105), Y, -Z) * EK.turn(PI), EK.rr(0.17, 0.040, 0.012, 3), [[0.0, -0.004], [0.0, 0.002], [0.004, 0.004]], dark, EK.P, 0.9, {"bev": 0.0})
	EK.words(k, CASE, EK.face(Vector3(0, 0.0880, 0.105), Y, -Z), "DIRT DEVOURER", 0.013, 0.15, EK.GOLD, EK.M, 0.7)
	var nose := EK.face(Vector3(0, 0.047, 0.1735), Z)
	EK.put(k, CASE, nose, EK.rr(0.120, 0.026, 0.012, 4), [[0.0, -0.012], [0.0, 0.002], [0.0025, 0.004], [0.006, 0.002]], K.CHROME, EK.M, 0.8, {"foot": true, "bev": 0.0})
	EK.pane(k, "body|lit", nose * EK.at(0, 0, 0.0030), 0.100, 0.016, Color(1.0, 0.93, 0.70), 0.0, 0.10)
	for s: float in [-1.0, 1.0]:
		K.turn(k, CASE, Transform3D(Basis(Z, PI * 0.5 * -s), Vector3(s * 0.135, 0.036, -0.075)), [[0.0, -0.014], [0.030, -0.014], [0.036, -0.010], [0.036, 0.010], [0.030, 0.014], [0.014, 0.012], [0.0, 0.014]], 18, EK.BLACK, EK.R, 0.3)
	# the motor: a round housing lying across, ribbed, with a chrome band
	var mt := Transform3D(Basis(Z, PI * 0.5), Vector3(0, 0.105, -0.045))
	K.turn(k, CASE, mt, [[0.0, -0.093], [0.030, -0.092], [0.052, -0.084], [0.062, -0.068], [0.066, -0.050], [0.066, 0.050], [0.062, 0.068], [0.052, 0.084], [0.030, 0.092], [0.0, 0.093]], 28, red, EK.P, 0.75)
	for x: float in [-0.036, 0.036]:
		K.turn(k, CASE, mt, [[0.0655, x - 0.006], [0.0690, x - 0.005], [0.0690, x + 0.005], [0.0655, x + 0.006]], 28, K.CHROME, EK.M, 0.85)
	for s: float in [-1.0, 1.0]:
		for i in 6:
			var a := TAU * i / 6.0
			EK.box(k, CASE, Vector3(s * 0.0925, 0.105 + cos(a) * 0.022, -0.045 + sin(a) * 0.022), Vector3(0.003, 0.012, 0.005), 0.0, EK.SOOT, EK.P, 0.0, Basis(X, a))
	# all that leans back with the handle: the neck, the bag on its spring, the tube, the grip, the cord on its hooks
	EK.piv(k, "top", Transform3D(Basis(X, -0.20), Vector3(0, 0.115, -0.060)))
	var t := "top|case"
	K.bar(k, t, [Vector3(0, 0.02, -0.040), Vector3(0, 0.10, -0.055), Vector3(0, 0.98, -0.055)], 0.0125, K.CHROME, EK.M, 0.85, 12, 3)
	K.turn(k, t, EK.at(0, 0.050, 0.0), [[0.030, -0.020], [0.034, 0.0], [0.034, 0.020], [0.026, 0.034], [0.026, 0.046]], 20, dark, EK.P, 0.5)
	K.bar(k, t, [Vector3(0, 0.93, -0.055), Vector3(0, 0.99, -0.055), Vector3(0, 1.030, -0.030), Vector3(0, 1.040, 0.020), Vector3(0, 1.010, 0.050), Vector3(0, 0.965, 0.030), Vector3(0, 0.945, -0.045)], 0.0125, dark, EK.R, 0.35, 10, 4)
	EK.box(k, t, Vector3(0, 0.925, -0.037), Vector3(0.012, 0.022, 0.012), 0.002, Color(0.85, 0.20, 0.16), EK.P, 0.5)
	for y: float in [0.44, 0.76]:
		K.bar(k, t, [Vector3(0, y, -0.060), Vector3(0, y, -0.090), Vector3(0, y + (0.022 if y > 0.6 else -0.022), -0.094)], 0.005, dark, EK.P, 0.4, 6)
	for i in 4:
		var o := 0.004 + i * 0.0058
		var loop := []
		for q in 20:
			var a := TAU * q / 20.0
			loop.append(Vector3(cos(a) * (0.012 + o * 0.8), 0.60 + sin(a) * (0.16 + o * 0.5) * (1.0 + 0.0 * a), -0.078 - 0.004 * (i % 2)))
		SW._round(S.bag(k, t), Transform3D(), loop, 0.0032, 5, Color(0.10, 0.10, 0.11, 0.3), {"closed": true, "side": Z, "seed": EK.R})
	EK.piv(k, "bag", Transform3D(Basis(X, -0.20), Vector3(0, 0.115, -0.060)))
	var rows := []
	var cols := []
	var plum := Color(0.27, 0.28, 0.42)
	for e: Array in [[0.090, 0.022, 0.0], [0.105, 0.030, 0.0], [0.135, 0.060, 0.012], [0.20, 0.082, 0.022], [0.32, 0.090, 0.028], [0.46, 0.086, 0.026], [0.60, 0.076, 0.020], [0.72, 0.060, 0.010], [0.80, 0.042, 0.0], [0.835, 0.022, -0.012]]:
		var line := []
		for j in 24:
			var a := -TAU * j / 24.0
			var f := 1.0 + 0.05 * cos(a * 6.0) * smoothstep(0.10, 0.20, e[0]) * (1.0 - smoothstep(0.65, 0.82, e[0]))
			line.append(Vector3(cos(a) * float(e[1]) * f, e[0], sin(a) * float(e[1]) * f * 0.92 + float(e[2]) + 0.006))
		rows.append(line)
		cols.append(plum)
	K.skin(k, "bag|soft", Transform3D(), rows, plum, K.WEAVE + 0.4, {"closed": true, "cols": cols, "al": 0.5})
	var bs := EK.face(Vector3(0, 0.40, 0.121), Z)
	EK.put(k, "bag|soft", bs * EK.at(0, 0, -0.006), EK.circle(0.046, 26), [[0.0, 0.0], [0.0, 0.0085], [0.004, 0.0100]], K.CREAM, K.WEAVE + 0.2, 0.3, {"bev": 0.0})
	EK.mark(k, "bag|case", bs * EK.at(0, 0, 0.0044), 0.060, EK.GOLD, EK.EMBER, EK.P, 0.4, 0.0012)
	S.pipe(k, "bag|soft", [Vector3(0, 0.80, -0.004), Vector3(0, 0.875, -0.040)], 0.0035, 5, Color(0.8, 0.8, 0.82, 0.6), [2, 2], {"seed": K.WIRE + 0.3})
	for i in 3:
		K.puff(k, "dust%d" % i, Vector3([-0.06, 0.07, 0.0][i], [0.55, 0.62, 0.72][i], [-0.02, 0.0, 0.03][i]), 0.06, Color(0.70, 0.66, 0.62))


static func ironing_board(k: Dictionary) -> void:
	var y := 0.845
	# the board: a long top with a nose to the left, padded, its cover drawn tight under it
	var o := []
	for i in 13:
		var a := lerpf(PI * 0.5, PI * 1.5, i / 12.0)
		o.append(Vector2(-0.44 + cos(a) * 0.19, sin(a) * 0.095))
	o.append_array([Vector2(-0.30, -0.125), Vector2(-0.10, -0.160), Vector2(0.16, -0.175), Vector2(0.58, -0.175), Vector2(0.615, -0.165), Vector2(0.63, -0.135), Vector2(0.63, 0.135), Vector2(0.615, 0.165), Vector2(0.58, 0.175), Vector2(0.16, 0.175), Vector2(-0.10, 0.160), Vector2(-0.30, 0.125)])
	var ring := EK.poly(o)
	var teal := Color(0.24, 0.53, 0.56)
	EK.rise(k, SOFT, EK.at(0, y - 0.040, 0), ring, [[0.030, 0.004], [0.022, 0.0], [0.006, 0.004], [0.0, 0.014], [0.0, 0.028], [0.004, 0.036], [0.012, 0.040], [0.020, 0.041]], teal, K.DOTS + 0.3, 0.35, {"metres": true, "bev": 0.0})
	# (rise() has the wrong uvs for a cloth lying flat: its top is laid on anew)
	var bag := S.bag(k, SOFT)
	bag.grain = 0.045
	var top := EK.poly(o.map(func(p: Vector2) -> Vector2: return p * Vector2(0.972, 0.90)))
	for i in top.size():
		var p: Vector2 = top[i][0]
		var q: Vector2 = top[(i + 1) % top.size()][0]
		var c := Color(teal.r, teal.g, teal.b, 0.35)
		bag.tri(Transform3D(), [Vector3(0, y + 0.0018, 0), Y, c, Vector2.ZERO], [Vector3(p.x, y + 0.0014, p.y), Y, c, p], [Vector3(q.x, y + 0.0014, q.y), Y, c, q], K.DOTS + 0.3)
	bag.grain = 0.0
	EK.rise(k, CASE, EK.at(0, y - 0.052, 0), EK.poly(o.map(func(p: Vector2) -> Vector2: return p * Vector2(0.94, 0.80))), [[0.0, 0.0], [0.0, 0.014]], EK.DARK_STEEL, EK.H, 0.4, {"metres": true, "bev": 0.0})
	# crossed legs on rubber feet, a rod where they meet
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var wide := 0.070 if s < 0.0 else 0.090
			K.bar(k, CASE, [Vector3(s * 0.36, y - 0.050, z * wide), Vector3(-s * 0.40, 0.030, z * (wide + 0.015))], 0.0095, Color(0.86, 0.87, 0.88), EK.P, 0.6, 9)
		var fx := -s * 0.405
		K.bar(k, CASE, [Vector3(fx, 0.0145, -0.165), Vector3(fx, 0.0145, 0.165)], 0.0105, Color(0.86, 0.87, 0.88), EK.P, 0.6, 9)
		for z: float in [-1.0, 1.0]:
			K.bar(k, CASE, [Vector3(fx, 0.0150, z * 0.150), Vector3(fx, 0.0150, z * 0.185)], 0.0150, EK.BLACK, EK.R, 0.2, 9)
	K.bar(k, CASE, [Vector3(-0.012, 0.434, -0.105), Vector3(-0.012, 0.434, 0.105)], 0.006, EK.STEEL, EK.M, 0.7, 7)
	# a shirt lying over it, one half ironed: its back over the board, a sleeve hanging down in front
	var shirt := Color(0.93, 0.90, 0.84)
	var cloth := []
	for i in 15:
		var u := lerpf(-1.0, 1.0, i / 14.0)
		var zz := clampf(u * 0.33, -0.182, 0.182)
		var down := maxf(absf(u * 0.33) - 0.172, 0.0)
		var line := []
		for j in 15:
			var x := lerpf(-0.36, 0.16, j / 14.0)
			var fold := 0.0045 * sin(x * 60.0 + u * 5.0) * smoothstep(-0.12, 0.02, x) if down <= 0.0 else 0.010 * sin(x * 34.0 + signf(u)) * minf(down * 14.0, 1.0)
			var hang := down * (1.0 + 0.10 * sin(x * 21.0 + signf(u) * 2.0))
			line.append(Vector3(x, y + 0.006 + absf(fold) - hang, zz + signf(u) * (0.004 + (fold if down > 0.0 else 0.0))))
		cloth.append(line)
	K.skin(k, SOFT, Transform3D(), cloth, Color(0.80, 0.42, 0.40), K.STRIPE + 0.3, {"pat": 0.040, "swap": true, "flip": true})
	# the iron, standing on its heel at the wide end when it rests
	EK.piv(k, "iron", EK.at(0.40, y + 0.0035, 0.02))
	_iron(k)
	for i in 3:
		K.puff(k, "steam%d" % i, Vector3([0.10, -0.08, -0.22][i], y + 0.10, 0.02), 0.055, Color(0.96, 0.97, 1.0))


# Lying on its sole, its nose toward -x.
static func _iron(k: Dictionary) -> void:
	var b := "iron|case"
	var blue := Color(0.20, 0.36, 0.62)
	var sole := func(f: float) -> Array:
		var o := []
		for i in 9:
			var u := i / 8.0
			o.append(Vector2(-0.120 + 0.150 * u, -0.052 * pow(sin(u * PI * 0.5), 0.72)) * f)
		o.append_array([Vector2(0.080, -0.052) * f, Vector2(0.098, -0.040) * f, Vector2(0.098, 0.040) * f, Vector2(0.080, 0.052) * f])
		for i in 8:
			var u := 1.0 - i / 8.0
			o.append(Vector2(-0.120 + 0.150 * u, 0.052 * pow(sin(u * PI * 0.5), 0.72)) * f)
		return EK.poly(o)
	EK.rise(k, b, Transform3D(), sole.call(1.0), [[0.002, 0.0], [0.0, 0.002], [0.0, 0.010], [0.002, 0.012]], K.CHROME, EK.M, 0.95, {"bev": 0.0})
	var hull := []
	for e: Array in [[0.955, 0.0145], [0.950, 0.028], [0.915, 0.042], [0.82, 0.054], [0.64, 0.0615], [0.40, 0.064], [0.01, 0.0645]]:
		hull.append(sole.call(e[0]).map(func(q: Array) -> Vector3: return Vector3(q[0].x + 0.004, e[1], q[0].y)))
	K.skin(k, b, Transform3D(), hull, blue, EK.P, {"closed": true, "al": 0.8})
	EK.rise(k, b, EK.at(0.002, 0.0125, 0), sole.call(0.965), [[0.0, 0.0], [0.0, 0.003]], EK.GOLD, EK.M, 0.7, {"bev": 0.0})
	K.bar(k, b, [Vector3(-0.052, 0.055, 0), Vector3(-0.050, 0.088, 0), Vector3(-0.026, 0.110, 0), Vector3(0.050, 0.114, 0), Vector3(0.074, 0.098, 0), Vector3(0.076, 0.055, 0)], 0.0125, EK.BLACK, EK.P, 0.55, 10, 4)
	K.turn(k, b, EK.at(0.012, 0.060, 0), [[0.022, 0.0], [0.022, 0.008], [0.019, 0.011], [0.0, 0.012]], 18, K.CREAM, EK.P, 0.5)
	EK.box(k, b, Vector3(0.012, 0.0735, -0.010), Vector3(0.003, 0.003, 0.014), 0.0, Color(0.78, 0.18, 0.15), EK.P, 0.4)
	EK.mark(k, b, Transform3D(Basis(Y, PI), Vector3(0.050, 0.036, -0.0520)), 0.020, EK.GOLD, EK.GOLD, EK.M, 0.8, 0.0008)
	EK.mark(k, b, Transform3D(Basis(), Vector3(0.050, 0.036, 0.0520)), 0.020, EK.GOLD, EK.GOLD, EK.M, 0.8, 0.0008)
	K.bar(k, b, [Vector3(0.074, 0.098, 0), Vector3(0.105, 0.106, 0.004), Vector3(0.140, 0.085, 0.010), Vector3(0.150, 0.030, 0.018), Vector3(0.168, 0.004, 0.050), Vector3(0.150, 0.004, 0.092), Vector3(0.105, 0.004, 0.105)], 0.0035, Color(0.80, 0.30, 0.24), EK.R, 0.2, 6, 5)


static func fan(k: Dictionary) -> void:
	var mint := Color(0.55, 0.74, 0.70)
	EK.rise(k, CASE, Transform3D(), EK.circle(0.170, 40), [[0.006, 0.0], [0.0, 0.004], [0.0, 0.016], [0.006, 0.024], [0.030, 0.032], [0.080, 0.040], [0.130, 0.050], [0.140, 0.060], [0.142, 0.075], [0.150, 0.080]], mint, EK.P, 0.65, {"bev": 0.0})
	K.turn(k, CASE, Transform3D(), [[0.1405, 0.0375], [0.1400, 0.0420], [0.1330, 0.0435], [0.1320, 0.0400]], 40, K.CHROME, EK.M, 0.85)
	K.bar(k, CASE, [Vector3(0, 0.07, 0), Vector3(0, 0.70, 0)], 0.0165, K.CHROME, EK.M, 0.9, 16)
	K.turn(k, CASE, EK.at(0, 0.66, 0), [[0.0170, 0.0], [0.0260, 0.004], [0.0270, 0.030], [0.0170, 0.036]], 18, mint, EK.P, 0.6)
	K.bar(k, CASE, [Vector3(0.024, 0.680, 0), Vector3(0.050, 0.680, 0)], 0.009, EK.BLACK, EK.P, 0.5, 9)
	K.bar(k, CASE, [Vector3(0, 0.69, 0), Vector3(0, 0.885, 0)], 0.0115, K.CHROME, EK.M, 0.9, 12)
	# buttons on the foot, and the lead
	for i in 4:
		EK.box(k, CASE, Vector3(-0.039 + i * 0.026, 0.0385, 0.112), Vector3(0.018, 0.016, 0.014), 0.002, K.CREAM if i > 0 else Color(0.80, 0.22, 0.18), EK.P, 0.5, Basis(X, 0.22))
	K.bar(k, CASE, [Vector3(0, 0.022, -0.160), Vector3(0.012, 0.010, -0.185), Vector3(0.06, 0.004, -0.180), Vector3(0.120, 0.004, -0.140)], 0.0035, EK.BLACK, EK.R, 0.2, 6, 4)
	# the head turns on the post: a motor, a wire guard, the blades, ribbons to show the wind
	EK.piv(k, "head", EK.at(0, 0.945, 0))
	var h := "head|case"
	var zf := 0.070      # (the middle of the blades)
	K.turn(k, h, Transform3D(Basis(X, PI * 0.5), Vector3.ZERO), [[0.0, -0.118], [0.026, -0.114], [0.046, -0.098], [0.056, -0.070], [0.058, -0.020], [0.054, 0.012], [0.044, 0.022], [0.0, 0.022]], 24, mint, EK.P, 0.7)
	K.turn(k, h, Transform3D(Basis(X, PI * 0.5), Vector3.ZERO), [[0.0575, -0.030], [0.0598, -0.028], [0.0592, -0.018], [0.0570, -0.016]], 24, K.CHROME, EK.M, 0.85)
	K.turn(k, h, EK.at(0, -0.062, -0.02), [[0.0, -0.010], [0.018, -0.010], [0.021, 0.0], [0.024, 0.020]], 14, mint, EK.P, 0.6)
	K.bar(k, h, [Vector3(0, 0.05, -0.05), Vector3(0, 0.074, -0.05)], 0.006, K.CHROME, EK.M, 0.8, 8)
	for f: float in [-1.0, 1.0]:      # (the guard: a rim in two halves, 28 bent wires each)
		SW._round(S.bag(k, h), Transform3D(), EK.oval(0.222, 0.222, 32).map(func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, zf + f * 0.0045)), 0.0045, 5, Color(0.80, 0.82, 0.85, 0.8), {"closed": true, "side": Z, "seed": EK.M})
		for i in 28:
			var a := TAU * i / 28.0
			var d := Vector3(cos(a), sin(a), 0)
			var pts := []
			for u: float in [0.0, 0.35, 0.72, 1.0]:
				pts.append(d * lerpf(0.030, 0.221, u) + Z * (zf + f * (0.004 + 0.050 * sqrt(maxf(1.0 - u * u, 0.0)))))
			S.pipe(k, h, pts, 0.0014, 3, Color(0.80, 0.82, 0.85, 0.7), [0, 0], {"seed": EK.M})
		SW._round(S.bag(k, h), Transform3D(), EK.oval(0.125, 0.125, 24).map(func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, zf + f * 0.0450)), 0.0018, 4, Color(0.80, 0.82, 0.85, 0.7), {"closed": true, "side": Z, "seed": EK.M})
	var fr := Transform3D(Basis(), Vector3(0, 0, zf + 0.050))
	EK.put(k, h, fr, EK.circle(0.034, 24), [[0.0, 0.0], [0.0, 0.004], [0.003, 0.007], [0.010, 0.008]], mint, EK.P, 0.7, {"foot": true, "bev": 0.0})
	EK.mark(k, h, fr * EK.at(0, 0, 0.0084), 0.036, EK.GOLD, EK.EMBER, EK.M, 0.8, 0.0012)
	EK.piv(k, "blades", EK.at(0, 0.945, zf))
	var bl := S.bag(k, "blades|live")
	var bc := Color(0.24, 0.42, 0.42, 0.75)
	for i in 5:
		var a0 := TAU * i / 5.0
		for j in 6:
			var q := []
			for e: Array in [[j, 0.0], [j + 1, 0.0], [j + 1, 1.0], [j, 1.0]]:
				var u := float(e[0]) / 6.0
				var r := lerpf(0.034, 0.200, u)
				var wide := lerpf(0.50, 0.86, sin(minf(u * 1.25, 1.0) * PI * 0.5)) * (1.0 - 0.45 * pow(u, 5.0))
				var a := a0 + 0.30 * u + wide * (float(e[1]) - 0.5)
				var d := Vector3(cos(a), sin(a), 0)
				q.append([d * r + Z * 0.030 * (0.5 - float(e[1])) * (1.1 - 0.4 * u), (Z + Vector3(-sin(a), cos(a), 0) * 0.5).normalized(), bc, Vector2(r, a)])
			bl.quad(Transform3D(), q[0], q[1], q[2], q[3], 17.3)
	K.turn(k, "blades|live", Transform3D(Basis(X, PI * 0.5), Vector3.ZERO), [[0.0, -0.030], [0.036, -0.030], [0.038, -0.024], [0.038, 0.018], [0.030, 0.028], [0.0, 0.031]], 20, bc, 17.4, 0.75)
	EK.piv(k, "ribbons", EK.at(0, 0.945, 0))
	for e: Array in [[-0.085, 0.080, Color(0.88, 0.26, 0.28), 0.10, 0.20], [0.0, 0.118, Color(0.96, 0.80, 0.30), 0.45, 0.23], [0.085, 0.080, Color(0.94, 0.92, 0.88), 0.80, 0.19]]:
		var x: float = e[0]
		var y1: float = e[1]
		var z1 := zf + 0.052 * sqrt(maxf(1.0 - pow(Vector2(x, y1).length() / 0.222, 2.0), 0.0)) + 0.010
		var rb := S.bag(k, "ribbons|live")
		rb.grain = e[4]
		var c: Color = e[2]
		c.a = 0.3
		for j in 9:
			var q := []
			for w: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var l := float(e[4]) * (j + w.y) / 9.0
				q.append([Vector3(x + (w.x - 0.5) * 0.015, y1 - l, z1), Z, c, Vector2((w.x - 0.5) * 0.015, l)])
			rb.quad(Transform3D(), q[0], q[1], q[2], q[3], K.RIBBON + float(e[3]))
		rb.grain = 0.0
		K.crumple(k, "head|soft", Transform3D(Basis(X, PI * 0.5), Vector3(x, y1, z1 - 0.004)), 0.010, 0.010, e[2], K.WEAVE + 0.3, {"n": 8, "rings": 3})


static func toaster(k: Dictionary) -> void:
	# four slices, chrome, on a dark foot; it stands with its lever end toward +x
	var w := 0.40
	var d := 0.275
	EK.rise(k, CASE, EK.at(0, 0.0, 0), EK.rr(w - 0.02, d - 0.02, 0.040, 5), [[0.010, 0.0], [0.004, 0.004], [0.002, 0.024], [0.010, 0.028]], EK.BLACK, EK.P, 0.4, {"bev": 0.0})
	var prof := [[0.006, 0.0], [0.001, 0.002], [0.0, 0.008]]
	for i in 9:
		var a := PI * 0.5 * i / 8.0
		prof.append([0.052 * (1.0 - cos(a)), 0.142 + 0.052 * sin(a)])
	EK.rise(k, CASE, EK.at(0, 0.022, 0), EK.rr(w, d, 0.050, 7), prof, K.CHROME, EK.M, 0.95, {"bev": 0.0})
	for y: float in [0.060, 0.074, 0.088]:      # (three speed lines round it)
		K.skin(k, CASE, Transform3D(), [EK.rr(w + 0.0024, d + 0.0024, 0.051, 7).map(func(e: Array) -> Vector3: return Vector3(e[0].x, y, e[0].y)), EK.rr(w + 0.0024, d + 0.0024, 0.051, 7).map(func(e: Array) -> Vector3: return Vector3(e[0].x, y - 0.004, e[0].y))], EK.EMBER, EK.P, {"closed": true, "al": 0.6})
	var ty := 0.2162
	for z: float in [-0.060, 0.060]:      # (its slots, each for two)
		var xf := EK.face(Vector3(0, ty, z), Y, -Z)
		EK.put(k, CASE, xf, EK.rr(0.300, 0.044, 0.008, 3), [[0.0, 0.0], [0.0, 0.003], [0.002, 0.004], [0.005, 0.003], [0.006, 0.0006]], EK.BLACK, EK.P, 0.5, {"bev": 0.0})
		EK.flat(k, CASE, xf * EK.at(0, 0, 0.0009), 0.288, 0.032, EK.SOOT, EK.P, 0.0)
		for s: float in [-1.0, 1.0]:      # (the wires in it, that glow)
			for i in 9:
				EK.pane(k, "body|lit", xf * EK.at(-0.128 + i * 0.032, s * 0.0125, 0.0013), 0.026, 0.0028, Color(1.0, 0.34, 0.08), 0.0, 0.05)
	# the lever end: two slots, two levers, two dials
	for z: float in [-0.060, 0.060]:
		var e := EK.face(Vector3(w * 0.5 - 0.0006, 0.115, z), X)
		EK.put(k, CASE, e * EK.at(0, 0.020, 0), EK.rr(0.012, 0.105, 0.005, 2), [[0.0, 0.0], [0.0, 0.0012]], EK.SOOT, EK.P, 0.0, {"bev": 0.0})
		K.turn(k, CASE, Transform3D(Basis(Z, -PI * 0.5), Vector3(w * 0.5 - 0.001, 0.056, z)), [[0.019, 0.0], [0.019, 0.010], [0.016, 0.014], [0.0, 0.015]], 20, EK.BLACK, EK.P, 0.55)
		EK.box(k, CASE, Vector3(w * 0.5 + 0.0145, 0.064, z), Vector3(0.002, 0.012, 0.003), 0.0, K.CREAM, EK.P, 0.4)
	EK.piv(k, "lever", EK.at(w * 0.5, 0.172, 0))
	for z: float in [-0.060, 0.060]:
		EK.pod(k, "lever|case", Vector3(0.014, 0, z), Vector3(0.030, 0.012, 0.040), 0.005, 0.003, EK.BLACK, EK.P, 0.55)
	EK.mark(k, CASE, EK.face(Vector3(0, 0.130, d * 0.5 + 0.0006), Z), 0.040, EK.GOLD, EK.EMBER, EK.P, 0.6, 0.0014)
	EK.words(k, CASE, EK.face(Vector3(0, 0.130, -d * 0.5 - 0.0008), -Z), "HELL'S BREADBOX", 0.013, 0.20, EK.EMBER, EK.P, 0.5)
	K.bar(k, CASE, [Vector3(-w * 0.5 + 0.004, 0.030, 0.05), Vector3(-w * 0.5 - 0.020, 0.018, 0.05), Vector3(-w * 0.5 - 0.022, 0.004, 0.02), Vector3(-w * 0.5 - 0.012, 0.004, -0.06)], 0.0032, EK.BLACK, EK.R, 0.2, 6, 4)
	for i in 4:      # (the toast, just showing)
		var part := "toast%d" % i
		EK.piv(k, part, EK.at(-0.072 if i % 2 == 0 else 0.072, 0.176, -0.060 if i < 2 else 0.060))
		var o := []
		for q in 9:
			var a := PI * q / 8.0
			o.append(Vector2(cos(a) * 0.057, 0.034 + sin(a) * 0.022))
		o.append_array([Vector2(-0.050, 0.020), Vector2(-0.050, -0.052), Vector2(-0.046, -0.056), Vector2(0.046, -0.056), Vector2(0.050, -0.052), Vector2(0.050, 0.020)])
		o.reverse()
		var crust := Color(0.50, 0.28, 0.13)
		EK.put(k, part + "|soft", EK.at(0, 0, -0.0085), EK.poly(o), [[0.002, 0.0], [0.0, 0.002], [0.0, 0.015], [0.002, 0.017]], crust, K.CARD + 0.1 + 0.2 * i, 0.1, {"foot": true, "bev": 0.0})
		for f: float in [0.0, PI]:
			EK.put(k, part + "|soft", Transform3D(Basis(Y, f), Vector3.ZERO) * EK.at(0, 0, 0.0086), EK.poly(o.map(func(p: Vector2) -> Vector2: return Vector2(p.x * 0.86, p.y * 0.84 - 0.002))), [[0.0, 0.0], [0.0, 0.0005]], Color(0.80, 0.56, 0.30), K.CARD + 0.15 + 0.2 * i, 0.1, {"bev": 0.0})


# ---------------------------------------------------------------- cloth

static func basket(k: Dictionary) -> void:
	# a wicker tub, oval, with a braided rim and two handles
	var cane := Color(0.78, 0.57, 0.33)
	var rows := []
	for e: Array in [[0.0, 0.222, 0.150], [0.02, 0.232, 0.158], [0.10, 0.248, 0.170], [0.20, 0.268, 0.184], [0.30, 0.288, 0.198]]:
		rows.append(K.ring(1.0, 36).map(func(p: Vector2) -> Vector3: return Vector3(p.x * float(e[1]), e[0], p.y * float(e[2]))))
	K.skin(k, SOFT, Transform3D(), rows, cane, K.WICKER + 0.3, {"closed": true, "flip": true, "pat": 0.020})
	var inner := []
	for e: Array in [[0.30, 0.280, 0.190], [0.16, 0.250, 0.166], [0.012, 0.216, 0.144], [0.012, 0.004, 0.003]]:
		inner.append(K.ring(1.0, 36).map(func(p: Vector2) -> Vector3: return Vector3(p.x * float(e[1]), e[0], p.y * float(e[2]))))
	K.skin(k, SOFT, Transform3D(), inner, cane.darkened(0.25), K.WICKER + 0.5, {"closed": true, "flip": true, "pat": 0.020})
	EK.rise(k, SOFT, EK.at(0, 0.0005, 0), K.ring(1.0, 36).map(func(p: Vector2) -> Array: return [Vector2(p.x * 0.222, p.y * 0.150), p, p]), [[0.0, 0.0], [0.0, 0.0005]], cane.darkened(0.3), K.WICKER + 0.1, 0.2, {"metres": true, "bev": 0.0})
	for q in 2:      # (two canes twisted round each other: the rim, and one round the foot)
		for e: Array in [[0.303, 0.284, 0.194, 0.0085, 15.0], [0.010, 0.230, 0.156, 0.0075, 13.0]]:
			var pts := []
			for j in 90:
				var a := TAU * j / 90.0
				var tw := a * float(e[4]) + q * PI
				var r := 1.0 + 0.022 * cos(tw)
				pts.append(Vector3(cos(a) * float(e[1]) * r, float(e[0]) + 0.0065 * sin(tw), sin(a) * float(e[2]) * r))
			SW._round(S.bag(k, SOFT), Transform3D(), pts, e[3], 5, Color(cane.r, cane.g, cane.b, 0.4), {"closed": true, "side": Y, "seed": K.WOOD + 0.2 + q * 0.3, "uv": 0})
	for s: float in [-1.0, 1.0]:
		for q in 2:
			var pts := []
			for j in 15:
				var u := j / 14.0
				var tw := u * 14.0 + q * PI
				var a := lerpf(-1.0, 1.0, u)
				pts.append(Vector3(s * (0.283 + 0.016 * (1.0 - a * a) + 0.005 * cos(tw)), 0.300 + 0.062 * sqrt(maxf(1.0 - a * a, 0.0)) + 0.005 * sin(tw), a * 0.075))
			K.bar(k, SOFT, pts, 0.0062, cane, K.WOOD + 0.4 + 0.2 * q, 0.4, 5, 0)
	# the wash: a heap, a towel over the edge, and on top the sock that jumps
	EK.piv(k, "heap", EK.at(0, 0.235, 0))
	var hb := "heap|soft"
	for e: Array in [[-0.115, 0.010, 0.030, 0.145, 0.110, Color(0.93, 0.91, 0.87), K.WEAVE + 0.2, 0.03], [0.110, 0.000, -0.030, 0.150, 0.125, Color(0.24, 0.37, 0.56), K.DENIM + 0.4, 0.03], [0.030, 0.030, 0.075, 0.125, 0.110, Color(0.86, 0.36, 0.40), K.CHECK + 0.6, 0.028],
			[-0.030, 0.060, -0.055, 0.120, 0.105, Color(0.85, 0.63, 0.24), K.KNIT + 0.8, 0.03], [0.140, 0.045, 0.062, 0.085, 0.080, Color(0.22, 0.52, 0.52), K.DOTS + 0.5, 0.034]]:
		K.crumple(k, hb, EK.at(e[0], e[1], e[2]), e[3], e[4], e[5], e[6], {"pat": e[7], "squash": 0.86, "al": 0.5})
	var towel := []
	for i in 9:      # (over the rim and down outside)
		var u := i / 8.0
		var p: Vector3 = [Vector3(-0.10, 0.345, 0.085), Vector3(-0.115, 0.352, 0.125), Vector3(-0.125, 0.345, 0.168), Vector3(-0.13, 0.327, 0.198), Vector3(-0.132, 0.300, 0.213), Vector3(-0.134, 0.262, 0.210), Vector3(-0.136, 0.225, 0.206), Vector3(-0.137, 0.190, 0.203), Vector3(-0.138, 0.155, 0.200)][i]
		var line := []
		for j in 9:
			var x := lerpf(-1.0, 1.0, j / 8.0)
			line.append(p + Vector3(x * 0.072, -0.010 * x * x, 0.005 * sin(x * 7.0 + u * 2.0) * u - 0.022 * x * x * (0.5 + p.y)))
		towel.append(line)
	K.skin(k, SOFT, Transform3D(), towel, Color(0.60, 0.77, 0.74), K.TERRY + 0.3, {"flip": true, "al": 0.6})
	EK.piv(k, "sock", EK.at(-0.075, 0.395, 0.055))
	K.sock(k, "sock|soft", Transform3D(Basis(Y, 0.5) * Basis(X, -0.25), Vector3.ZERO), [Vector3(-0.085, 0.010, 0), Vector3(-0.030, 0.014, 0), Vector3(0.020, 0.006, 0.006), Vector3(0.050, -0.004, 0.040), Vector3(0.050, -0.012, 0.095)], 0.028, Color(0.93, 0.91, 0.86), K.STRIPE + 0.2, Color(0.80, 0.20, 0.24), 0.026)


static func sewing_machine(k: Dictionary) -> void:
	var iron := Color(0.055, 0.057, 0.066)
	# a wooden foot with a drawer, the bed, the pillar, the arm, the head: black enamel, gold lines
	EK.rise(k, SOFT, Transform3D(), EK.rr(0.46, 0.225, 0.012, 3), [[0.004, 0.0], [0.0, 0.004], [0.0, 0.012], [0.006, 0.018], [0.008, 0.052], [0.002, 0.058], [0.002, 0.062], [0.006, 0.066]], Color(0.40, 0.255, 0.17), K.WOOD + 0.4, 0.7, {"metres": true, "bev": 0.0})
	EK.rise(k, CASE, EK.at(0, 0.066, 0), EK.rr(0.415, 0.180, 0.022, 4), [[0.003, 0.0], [0.0, 0.003], [0.0, 0.016], [0.004, 0.021], [0.010, 0.023]], iron, EK.P, 0.95, {"bev": 0.0})
	var by := 0.0895
	EK.stroke(k, CASE, EK.face(Vector3(0, by + 0.0004, 0), Y, -Z), EK.rr(0.385, 0.150, 0.012, 3).map(func(e: Array) -> Vector2: return e[0]), 0.0011, EK.GOLD, EK.M, 0.7, true)
	EK.put(k, CASE, EK.face(Vector3(-0.142, by + 0.0002, 0.012), Y, -Z), EK.rr(0.060, 0.070, 0.006, 2), [[0.0, 0.0], [0.0008, 0.0012]], K.CHROME, EK.M, 0.9, {"bev": 0.0})
	var o := []      # (its silhouette, from the front: pillar on the right, the arm, the head on the left)
	for p: Vector2 in [Vector2(0.178, 0.0), Vector2(0.172, 0.06), Vector2(0.176, 0.13), Vector2(0.176, 0.19), Vector2(0.160, 0.212), Vector2(0.120, 0.220), Vector2(0.02, 0.213), Vector2(-0.09, 0.214), Vector2(-0.150, 0.216), Vector2(-0.172, 0.206), Vector2(-0.176, 0.185), Vector2(-0.174, 0.118),
			Vector2(-0.168, 0.106), Vector2(-0.120, 0.106), Vector2(-0.112, 0.118), Vector2(-0.108, 0.140), Vector2(-0.085, 0.152), Vector2(0.02, 0.150), Vector2(0.070, 0.140), Vector2(0.092, 0.110), Vector2(0.092, 0.05), Vector2(0.082, 0.0)]:
		o.append(p)
	var curve := S.bend(o.map(func(e: Vector2) -> Vector3: return Vector3(e.x, e.y, 0)), 3).map(func(e: Vector3) -> Vector2: return Vector2(e.x, maxf(e.y, 0.0)))
	curve.reverse()
	EK.put(k, CASE, EK.at(0, by - 0.002, -0.036), EK.poly(curve), [[0.0045, 0.0], [0.0013, 0.0014], [0.0, 0.0050], [0.0, 0.0670], [0.0013, 0.0706], [0.0045, 0.072]], iron, EK.P, 0.95, {"foot": true, "bev": 0.0})
	for f: float in [1.0, -1.0]:      # (gold on both sides: a line, our name, two sprigs)
		var xf := EK.face(Vector3(0.035, by + 0.181, 0.0365 if f > 0.0 else -0.0365), Z * f)
		EK.words(k, CASE, xf, "SOWS & REAPS", 0.0165, 0.16, EK.GOLD, EK.M, 0.7)
		for s: float in [-1.0, 1.0]:
			for i in 3:      # (leaves)
				EK.put(k, CASE, xf * EK.at(s * (0.090 + 0.0075 * i), [0.0045, -0.0035, 0.0040][i], 0) * EK.turn(s * [0.75, -0.75, 0.75][i]), EK.poly(EK.oval(0.0058, 0.0023, 8)), [[0.0, 0.0], [0.0, 0.0005]], EK.GOLD, EK.M, 0.7, {"bev": 0.0})
		EK.mark(k, CASE, EK.face(Vector3(0.133, by + 0.075, 0.0364 if f > 0.0 else -0.0364), Z * f), 0.044, EK.GOLD, EK.GOLD, EK.M, 0.8, 0.0008)
	EK.put(k, CASE, EK.face(Vector3(-0.1745, by + 0.158, 0), -X), EK.rr(0.050, 0.080, 0.006, 3), [[0.0, 0.0], [0.0006, 0.0016], [0.004, 0.0024]], K.CHROME, EK.M, 0.9, {"bev": 0.0})
	# the wheel, the spool on its pin, the needle and its foot
	EK.piv(k, "wheel", EK.at(0.178, by + 0.172, 0))
	var wx := Transform3D(Basis(Z, -PI * 0.5), Vector3.ZERO)
	K.turn(k, "wheel|case", wx, [[0.014, 0.0], [0.014, 0.012], [0.036, 0.014], [0.040, 0.010], [0.047, 0.010], [0.051, 0.014], [0.051, 0.022], [0.047, 0.026], [0.040, 0.026], [0.036, 0.020], [0.014, 0.022], [0.012, 0.030], [0.0, 0.031]], 28, iron, EK.P, 0.95)
	K.turn(k, "wheel|case", wx, [[0.0508, 0.016], [0.0518, 0.017], [0.0518, 0.019], [0.0508, 0.020]], 28, EK.GOLD, EK.M, 0.8)
	K.bar(k, "wheel|case", [Vector3(0.022, 0.040, 0), Vector3(0.052, 0.040, 0)], 0.0055, Color(0.52, 0.28, 0.15), EK.P, 0.6, 9)
	EK.piv(k, "spool", EK.at(0.075, by + 0.215, 0))
	K.bar(k, CASE, [Vector3(0.075, by + 0.21, 0), Vector3(0.075, by + 0.272, 0)], 0.0022, EK.STEEL, EK.M, 0.8, 6)
	K.turn(k, "spool|soft", Transform3D(), [[0.0, 0.004], [0.015, 0.004], [0.016, 0.007], [0.016, 0.009], [0.012, 0.010]], 16, Color(0.76, 0.54, 0.32), K.WOOD + 0.2, 0.5)
	K.turn(k, "spool|soft", Transform3D(), [[0.012, 0.009], [0.0150, 0.013], [0.0155, 0.026], [0.0150, 0.039], [0.012, 0.043]], 16, Color(0.84, 0.22, 0.30), K.YARN + 0.3, 0.5, 0.0024)
	K.turn(k, "spool|soft", Transform3D(), [[0.012, 0.042], [0.016, 0.043], [0.016, 0.046], [0.014, 0.048], [0.0, 0.048]], 16, Color(0.76, 0.54, 0.32), K.WOOD + 0.3, 0.5)
	K.bar(k, CASE, [Vector3(0.060, by + 0.242, 0.004), Vector3(-0.02, by + 0.222, 0.020), Vector3(-0.120, by + 0.219, 0.022), Vector3(-0.1785, by + 0.200, 0.018), Vector3(-0.1785, by + 0.120, 0.010), Vector3(-0.150, by + 0.050, 0.004)], 0.0007, Color(0.84, 0.22, 0.30), EK.P, 0.3, 3, 3, [0, 0])
	K.bar(k, CASE, [Vector3(-0.133, by + 0.105, 0.0), Vector3(-0.133, by + 0.020, 0.0)], 0.0045, K.CHROME, EK.M, 0.9, 8)
	EK.box(k, CASE, Vector3(-0.138, by + 0.0165, 0.006), Vector3(0.022, 0.003, 0.034), 0.0008, K.CHROME, EK.M, 0.9)
	EK.piv(k, "needle", EK.at(-0.150, by + 0.075, 0))
	K.bar(k, "needle|case", [Vector3(0, 0.060, 0), Vector3(0, -0.012, 0)], 0.0045, K.CHROME, EK.M, 0.9, 8)
	K.bar(k, "needle|case", [Vector3(0, -0.012, 0), Vector3(0, -0.050, 0)], 0.0016, K.CHROME, EK.M, 0.9, 5)
	# what it is sewing: gingham running over the bed and down in front, a red seam in it
	EK.piv(k, "cloth", Transform3D())
	var rows := []
	for e: Array in [[-0.120, by + 0.004], [-0.095, by + 0.009], [-0.05, by + 0.0062], [0.0, by + 0.0050], [0.05, by + 0.0056], [0.086, by + 0.0062], [0.112, by - 0.006], [0.128, by - 0.034], [0.133, by - 0.064], [0.138, by - 0.0855]]:
		var line := []
		for i in 13:
			var x := lerpf(-0.205, -0.030, i / 12.0)
			line.append(Vector3(x, float(e[1]) + 0.004 * absf(sin(x * 40.0 + float(e[0]) * 20.0)) * smoothstep(0.03, 0.10, absf(float(e[0]))), float(e[0]) + 0.003 * sin(x * 50.0) * smoothstep(0.09, 0.12, float(e[0]))))
		rows.append(line)
	K.skin(k, "cloth|soft", Transform3D(), rows, Color(0.30, 0.50, 0.72), K.CHECK + 0.3, {"pat": 0.022, "flip": true})
	for i in 9:
		EK.box(k, "cloth|soft", Vector3(-0.150, by + 0.0064 + (0.0022 if i < 2 else 0.0), 0.006 - i * 0.0125 - 0.004), Vector3(0.0018, 0.0014, 0.0075), 0.0, Color(0.84, 0.22, 0.30), K.WEAVE + 0.5, 0.2)
