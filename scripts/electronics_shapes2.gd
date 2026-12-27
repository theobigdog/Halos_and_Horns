# The shapes of the electronics (electronics_props.gd), second half: the floor speaker, the boombox, the display telephone, the game
# console with its controller, and the arcade machine. The first half is electronics_shapes.gd; the tools are electronics_kit.gd's.
extends RefCounted

const K = preload("res://scripts/electronics_kit.gd")
const S = preload("res://scripts/finish2_b18.gd")
const SW = preload("res://scripts/finish_switches.gd")

const X := K.X
const Y := K.Y
const Z := K.Z
const BODY := K.BODY
const LIT := K.LIT
const P := K.P
const M := K.M
const UP := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
const SIDE := Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))

const CONE := Color(0.115, 0.105, 0.105)


# A driver let into a face at xf: its rim and roll stay, its cone is a part of its own that E pumps (its pivot at xf).
static func driver(k: Dictionary, part: String, xf: Transform3D, r: float, trim: Color, cone: Color, cap: Color, n := 32) -> void:
	K.turned(k, BODY, xf, [[r, -0.0006], [r, 0.0030], [r * 0.985, 0.0040], [r * 0.93, 0.0040], [r * 0.915, 0.0030], [r * 0.910, 0.0016]], n, trim, M, 0.75)
	K.turned(k, BODY, xf, [[r * 0.915, 0.0014], [r * 0.895, 0.0052], [r * 0.855, 0.0066], [r * 0.815, 0.0050], [r * 0.795, 0.0012], [r * 0.790, -0.0006]], n, K.BLACK, K.R, 0.3)
	K.put(k, BODY, xf, K.circle(r * 0.92, 24), [[0.0, 0.0], [0.0, 0.0006]], K.SOOT, P, 0.0, {"bev": 0.0})
	for i in 6:
		K.screw(k, xf * K.turn(TAU * (i + 0.5) / 6.0) * K.at(r * 0.957, 0, 0.0037), r * 0.026 + 0.0006, i * 1.1, K.DARK_STEEL)
	K.piv(k, part, xf)
	K.turned(k, part + "|case", Transform3D(), [[r * 0.815, 0.0040], [r * 0.80, 0.0046], [r * 0.60, 0.0034], [r * 0.40, 0.0018], [r * 0.345, 0.0010]], n, cone, K.C, 0.3)
	K.turned(k, part + "|case", Transform3D(), [[r * 0.360, 0.0008], [r * 0.350, 0.0034], [r * 0.300, 0.0072], [r * 0.200, 0.0108], [r * 0.090, 0.0126], [0.0, 0.0131]], 20, cap, P, 0.7)
	for i in 3:      # (ribs pressed round the cone)
		K.turned(k, part + "|case", Transform3D(), [[r * (0.46 + 0.085 * i) + 0.0012, 0.0024 + 0.00045 * i], [r * (0.46 + 0.085 * i), 0.0038 + 0.00045 * i], [r * (0.46 + 0.085 * i) - 0.0012, 0.0024 + 0.00045 * i]], 26, cone.lightened(0.06), P, 0.35)


# ---------------------------------------------------------------- the floor speaker

static func speaker(k: Dictionary) -> void:
	var wood := Color(0.44, 0.225, 0.13)
	var black := Color(0.060, 0.058, 0.062)
	# a plinth on four brass spikes
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := Vector3(sx * 0.098, 0, sz * 0.122)
			K.turned(k, BODY, K.face(c, Y, Z), [[0.0, 0.0], [0.0125, 0.0003], [0.0125, 0.0028], [0.0110, 0.0036], [0.0035, 0.0036], [0.0095, 0.0185], [0.0095, 0.0235]], 16, K.GOLD, M, 0.85)
			K.turned(k, BODY, K.face(c + Vector3(0, 0.0438, 0), Y, Z), [[0.0085, -0.0006], [0.0085, 0.0040], [0.0070, 0.0052], [0.0, 0.0052]], 14, K.GOLD, M, 0.85)
	K.rise(k, BODY, K.at(0, 0.0228, 0), K.rr(0.240, 0.300, 0.018, 5), K.soft(0.0212, 0.0045, 0.0015), black, P, 0.75, {"bev": 0.0})
	# the box: veneer all round, its front black, behind it a plate of sockets and a second mouth
	var y0 := 0.0435
	var h := 0.9760
	var w := 0.206
	var f := K.at(0, y0 + h * 0.5, -0.138)
	K.put(k, BODY, f, K.rr(w, h, 0.010, 4), [[0.0040, 0.0], [0.001, 0.001], [0.0, 0.0040], [0.0, 0.2520], [0.001, 0.2550], [0.0040, 0.2560]], wood, K.V, 0.3, {"foot": true, "bev": 0.0, "metres": true})
	var bag := S.bag(k, BODY)      # (the grain of the back goes up it, as it does up the sides)
	for i in bag.v.size():
		if bag.w[i].y >= K.V and bag.w[i].y < K.V + 1.0 and bag.n[i].z < -0.9:
			bag.u[i] = Vector2(bag.v[i].y, bag.v[i].x + 0.4)
	K.put(k, BODY, f * K.at(0, 0, 0.2554), K.rr(w - 0.0085, h - 0.0085, 0.008, 4), [[0.0, 0.0], [0.0, 0.0130], [0.0012, 0.0158], [0.0045, 0.0168]], black, P, 0.62, {"bev": 0.0})
	var fr := K.at(0, 0, f.origin.z + 0.2722)
	# a dome in a flared mouth, a middle one, two that do the work: each inside a halo that glows with the beat
	var t := fr * K.at(0, 0.920, 0)
	K.turned(k, BODY, t, [[0.0500, -0.0006], [0.0500, 0.0024], [0.0480, 0.0034], [0.0440, 0.0030], [0.0320, 0.0010], [0.0220, 0.0004], [0.0190, 0.0004]], 32, Color(0.14, 0.135, 0.14), M, 0.45)
	for i in 3:
		K.screw(k, t * K.turn(TAU * i / 3.0) * K.at(0, 0.0445, 0.0028), 0.0024, i * 0.9, K.DARK_STEEL)
	K.turned(k, BODY, t, [[0.0192, 0.0], [0.0180, 0.0030], [0.0158, 0.0032], [0.0146, 0.0012]], 24, K.BLACK, K.R)
	K.piv(k, "cone0", t)
	K.turned(k, "cone0|case", Transform3D(), [[0.0156, 0.0010], [0.0140, 0.0052], [0.0104, 0.0088], [0.0056, 0.0110], [0.0, 0.0118]], 22, K.GOLD, M, 0.85)
	var spots := [[0.772, 0.066], [0.571, 0.088], [0.372, 0.088]]
	for i in 3:
		var d := fr * K.at(0, spots[i][0], 0)
		var r: float = spots[i][1]
		driver(k, "cone%d" % (i + 1), d, r, K.STEEL, CONE, K.GOLD if i == 0 else Color(0.09, 0.085, 0.09), 36)
		K.turned(k, BODY, d, [[r + 0.0072, -0.0006], [r + 0.0072, 0.0014], [r + 0.0060, 0.0022], [r + 0.0004, 0.0022]], 36, black.lightened(0.05), M, 0.5)
		K.hoop(k, LIT, d * K.at(0, 0, 0.0018), r + 0.0034, 0.0027, 0.0018, 48, 8.2, Color(1.0, 0.72, 0.26, 0.0))
	# the mouth it breathes through, a badge, four pins for a cover nobody puts on
	var mo := fr * K.at(0, 0.205, 0)
	K.turned(k, BODY, mo, [[0.0440, -0.0006], [0.0430, 0.0020], [0.0390, 0.0030], [0.0345, 0.0020], [0.0325, 0.0004]], 30, Color(0.10, 0.098, 0.103), P, 0.55)
	K.put(k, BODY, mo, K.circle(0.0335, 24), [[0.0, 0.0], [0.0, 0.0005]], Color(0.008, 0.008, 0.010), P, 0.0, {"bev": 0.0})
	var ba := fr * K.at(0, 0.112, -0.0002)
	K.put(k, BODY, ba, K.rr(0.086, 0.034, 0.004, 3), [[0.0, 0.0], [0.0, 0.0014], [0.0010, 0.0022]], K.STEEL, M, 0.45, {"bev": 0.0})
	K.mark(k, BODY, ba * K.at(-0.0265, 0.0005, 0.0021), 0.0235, K.GOLD.darkened(0.2), K.EMBER, M, 0.8, 0.0009)
	K.words(k, BODY, ba * K.at(0.0125, 0.0055, 0.0026), "HEREAFTER", 0.0066, 0.050, Color(0.10, 0.10, 0.11))
	K.words(k, BODY, ba * K.at(0.0125, -0.0065, 0.0026), "BIG CHOIR", 0.0058, 0.050, Color(0.45, 0.12, 0.08))
	K.lamp(k, fr * K.at(0, 0.0725, -0.0002), 0.0028, Color(1.0, 0.72, 0.26), 0.0, 0.0)
	for e: Array in [[-0.088, 0.990], [0.088, 0.990], [-0.088, 0.066], [0.088, 0.066]]:
		K.turned(k, BODY, fr * K.at(e[0], e[1], 0), [[0.0044, -0.0004], [0.0044, 0.0008], [0.0034, 0.0014], [0.0018, 0.0014], [0.0014, 0.0004], [0.0, 0.0004]], 12, K.BLACK, K.R)
	# behind
	var b := K.face(Vector3(0, 0, f.origin.z), -Z)
	K.turned(k, BODY, b * K.at(0, 0.800, 0), [[0.0440, -0.0006], [0.0430, 0.0020], [0.0390, 0.0030], [0.0345, 0.0020], [0.0325, 0.0004]], 30, Color(0.10, 0.098, 0.103), P, 0.55)
	K.put(k, BODY, b * K.at(0, 0.800, 0), K.circle(0.0335, 24), [[0.0, 0.0], [0.0, 0.0005]], Color(0.008, 0.008, 0.010), P, 0.0, {"bev": 0.0})
	var pl := b * K.at(0, 0.300, -0.0002)
	K.put(k, BODY, pl, K.rr(0.124, 0.128, 0.006, 3), [[0.0, 0.0], [0.0, 0.0016], [0.0012, 0.0026]], Color(0.09, 0.088, 0.094), M, 0.4, {"bev": 0.0})
	for e: Array in [[-0.052, 0.054], [0.052, 0.054], [-0.052, -0.054], [0.052, -0.054]]:
		K.screw(k, pl * K.at(e[0], e[1], 0.0024), 0.0034, float(e[0]) * 20.0 + float(e[1]) * 9.0)
	for i in 4:
		var c := pl * K.at(-0.024 + 0.048 * (i % 2), 0.022 - 0.048 * (i / 2), 0.0026)
		var col := K.EMBER if i % 2 == 0 else Color(0.05, 0.05, 0.055)
		K.turned(k, BODY, c, [[0.0125, 0.0], [0.0125, 0.0022], [0.0112, 0.0030], [0.0060, 0.0030], [0.0056, 0.0052], [0.0106, 0.0054], [0.0108, 0.0165], [0.0096, 0.0180], [0.0050, 0.0180], [0.0042, 0.0168], [0.0, 0.0168]], 12, col, P, 0.55)
		K.turned(k, BODY, c, [[0.0058, 0.0], [0.0056, 0.0054]], 10, K.GOLD, M, 0.8)
	for s: float in [-1.0, 1.0]:      # (the strips that join the pairs)
		K.box(k, BODY, pl * Vector3(s * 0.024, -0.002, 0.0066), Vector3(0.0054, 0.040, 0.0010), 0.0, K.GOLD, M, 0.8)
	K.words(k, BODY, pl * K.at(0, 0.0475, 0.0030), "LEFT OR RIGHT. ASK HIM.", 0.0050, 0.096, Color(0.70, 0.69, 0.68))
	K.sticker(k, b * K.at(0, 0.445, 0.0005), 0.100, 0.052, 0.27)
	for s: float in [-1.0, 1.0]:
		K.cable(k, [pl * Vector3(s * 0.024, -0.026, 0.0072), pl * Vector3(s * 0.020, -0.050, 0.0110), pl * Vector3(s * 0.0035, -0.100, 0.0100), pl * Vector3(s * 0.0030, -0.180, 0.0066), pl * Vector3(s * 0.0030 + 0.006, -0.236, 0.0086), pl * Vector3(s * 0.0030 + 0.030, -0.2500, 0.0160)], 0.0023,
				Color(0.62, 0.34, 0.20) if s < 0.0 else Color(0.72, 0.70, 0.66), 5, 4)
	for y: float in [0.175, 0.112]:
		K.box(k, BODY, b * Vector3(0.0015, y, 0.0060), Vector3(0.018, 0.007, 0.0116), 0.0015, K.BLACK, P, 0.4)


# ---------------------------------------------------------------- the boombox

static func boombox(k: Dictionary) -> void:
	var red := Color(0.62, 0.115, 0.085)
	var silver := Color(0.74, 0.745, 0.76)
	var dark := Color(0.072, 0.072, 0.080)
	for sx: float in [-1.0, 1.0]:
		for z: float in [-0.050, 0.050]:
			K.rise(k, BODY, K.at(sx * 0.225, 0, z), K.rr(0.050, 0.020, 0.007, 3), [[0.001, 0.0], [0.0, 0.001], [0.0, 0.0070]], K.BLACK, K.R)
	var y := 0.1345
	var h := 0.256
	# the case: a front half and a back half, red, with a black belt where they meet
	K.put(k, BODY, K.at(0, y, -0.0700), K.rr(0.600, h, 0.026, 5), [[0.014, 0.0], [0.005, 0.0026], [0.0012, 0.008], [0.0, 0.0150], [0.0, 0.0660], [0.0014, 0.0672], [0.0014, 0.0708], [0.0, 0.0720], [0.0, 0.1320], [0.0012, 0.1366], [0.0042, 0.1390], [0.0075, 0.1396]], red, P, 0.62, {"foot": true, "bev": 0.0})
	var f := K.at(0, y, 0.0692)
	K.put(k, BODY, f, K.rr(0.574, h - 0.026, 0.016, 4), [[0.0, 0.0], [0.0, 0.0026], [0.0014, 0.0040]], silver, M, 0.30, {"bev": 0.0})
	var g := f * K.at(0, 0, 0.0040)
	# a speaker at either end, in a ring of light
	for i in 2:
		var s := -1.0 + 2.0 * i
		var d := g * K.at(s * 0.196, -0.0215, 0)
		K.turned(k, BODY, d, [[0.0905, -0.0006], [0.0905, 0.0034], [0.0880, 0.0050], [0.0800, 0.0050], [0.0775, 0.0036]], 36, dark, P, 0.6)
		K.hoop(k, LIT, d * K.at(0, 0, 0.0046), 0.0842, 0.0024, 0.0018, 36, 8.1 + 0.4 * i, Color(1.0, 0.50, 0.14, 0.0))
		driver(k, "cone%d" % i, d * K.at(0, 0, 0.0006), 0.0770, silver, Color(0.10, 0.095, 0.10), K.GOLD, 32)
	# the middle: the cassette behind its little window, the big keys that work it
	var c := g * K.at(0, -0.0100, 0)
	K.put(k, BODY, c, K.rr(0.156, 0.106, 0.007, 3), [[0.0, -0.0004], [0.0, 0.0030], [0.0014, 0.0044]], dark, P, 0.55, {"bev": 0.0})
	K.frame(k, BODY, c * K.at(0, 0.003, 0.0038), K.rr(0.138, 0.080, 0.005, 3), 0.0060, 0.0050, 0.0046, silver, M, 0.7)
	var cs := c * K.at(0, 0.003, 0.0044)
	K.put(k, BODY, cs * K.at(0, 0, -0.0002), SW._rect(0.127, 0.069), [[0.0, 0.0], [0.0, 0.0008]], Color(0.86, 0.80, 0.66), P, 0.4, {"bev": 0.0})
	K.flat(k, BODY, cs * K.at(0, 0.0215, 0.0012), 0.116, 0.017, Color(0.96, 0.94, 0.88), P, 0.2)
	K.words(k, BODY, cs * K.at(0, 0.0215, 0.0017), "HYMNS TO SIN TO", 0.0078, 0.106, Color(0.50, 0.10, 0.08))
	K.put(k, BODY, cs * K.at(0, -0.0065, 0.0006), K.rr(0.072, 0.0270, 0.0135, 5), [[0.0, 0.0], [0.0, 0.0008]], Color(0.10, 0.085, 0.080), P, 0.5, {"bev": 0.0})
	for i in 2:
		var rl := cs * K.at(-0.0210 + 0.0420 * i, -0.0065, 0.0016)
		K.piv(k, "reel%d" % i, rl)
		var part := "reel%d|case" % i
		var full := 0.0120 if i == 0 else 0.0096
		K.turned(k, part, Transform3D(), [[full, 0.0], [full, 0.0007], [0.0062, 0.0008]], 18, Color(0.28, 0.16, 0.11), P, 0.7)
		K.turned(k, part, Transform3D(), [[0.0064, 0.0002], [0.0062, 0.0016], [0.0044, 0.0018], [0.0042, 0.0006]], 18, K.INK, P, 0.4)
		for j in 6:
			K.box(k, part, Basis(Z, TAU * j / 6.0) * Vector3(0.0036, 0, 0.0012), Vector3(0.0020, 0.0012, 0.0012), 0.0, K.INK, P, 0.4, Basis(Z, TAU * j / 6.0))
		for j in 3:
			K.flat(k, part, K.turn(TAU * j / 3.0) * K.at((full + 0.0064) * 0.5, 0, 0.0012), full - 0.0074, 0.0008, Color(0.46, 0.29, 0.20), P, 0.7)
	for s: float in [-1.0, 1.0]:
		K.turned(k, BODY, cs * K.at(s * 0.052, -0.0255, 0.0006), [[0.0030, 0.0], [0.0028, 0.0008], [0.0, 0.0008]], 8, K.DARK_STEEL, M, 0.4)
	K.flat(k, K.GLASS, c * K.at(0, 0.003, 0.0076), 0.127, 0.069, Color(0.16, 0.12, 0.10), 0.0, 0.14)
	K.words(k, BODY, c * K.at(0, -0.0455, 0.0048), "OPEN", 0.0046, 0.05, Color(0.70, 0.70, 0.72))
	for i in 6:
		var kx := -0.0650 + i * 0.0260
		var key := g * K.at(kx, -0.0880, 0)
		K.put(k, BODY, key, K.rr(0.0240, 0.0290, 0.0025, 2), [[0.0, -0.0004], [0.0, 0.0085], [0.0010, 0.0100], [0.0024, 0.0106]], silver.lightened(0.1) if i != 0 else K.EMBER, M if i != 0 else P, 0.55, {"bev": 0.0})
		var im := key * K.at(0, 0, 0.0111)
		var ink := Color(0.10, 0.10, 0.12) if i != 0 else K.INK
		match i:
			0: K.put(k, BODY, im, K.circle(0.0040, 12), [[0.0, 0.0], [0.0, 0.0004]], ink, P, 0.4, {"bev": 0.0})
			1: K.put(k, BODY, im, K.poly([Vector2(-0.0036, -0.0044), Vector2(0.0044, 0.0), Vector2(-0.0036, 0.0044)]), [[0.0, 0.0], [0.0, 0.0004]], ink, P, 0.4, {"bev": 0.0})
			2, 3:
				var w := -1.0 if i == 2 else 1.0
				for o: float in [-0.0030, 0.0030]:
					var tri := [Vector2(w * (o - 0.0026), -0.0040), Vector2(w * (o + 0.0028), 0.0), Vector2(w * (o - 0.0026), 0.0040)]
					K.put(k, BODY, im, K.poly(tri), [[0.0, 0.0], [0.0, 0.0004]], ink, P, 0.4, {"bev": 0.0})
			4: K.put(k, BODY, im, SW._rect(0.0072, 0.0072), [[0.0, 0.0], [0.0, 0.0004]], ink, P, 0.4, {"bev": 0.0})
			5:
				for o: float in [-0.0022, 0.0022]:
					K.put(k, BODY, im * K.at(o, 0, 0), SW._rect(0.0022, 0.0080), [[0.0, 0.0], [0.0, 0.0004]], ink, P, 0.4, {"bev": 0.0})
	# along the top of the front: the dial that finds stations, its needle, a row of dancing lights
	var t := g * K.at(0, 0.0885, 0)
	K.put(k, BODY, t, K.rr(0.548, 0.040, 0.005, 3), [[0.0, -0.0004], [0.0, 0.0024], [0.0014, 0.0036], [0.0036, 0.0036], [0.0044, 0.0016]], dark, P, 0.65, {"bev": 0.0})
	K.pane(k, LIT, t * K.at(-0.128, 0, 0.0022), 0.272, 0.0280, Color(1.0, 0.70, 0.30), 0.3, 0.0)
	for i in 21:
		K.flat(k, BODY, t * K.at(-0.252 + i * 0.0124, 0.0075 if i % 5 == 0 else 0.0090, 0.0027), 0.0008, 0.0090 if i % 5 == 0 else 0.0060, Color(0.09, 0.05, 0.03), P, 0.3)
	for i in 5:
		K.words(k, BODY, t * K.at(-0.252 + i * 0.062, -0.0010, 0.0027), ["66", "77", "88", "99", "108"][i], 0.0062, 0.03, Color(0.09, 0.05, 0.03))
	K.words(k, BODY, t * K.at(-0.128, -0.0100, 0.0027), "HEAVEN          LIMBO          HELL", 0.0050, 0.25, Color(0.40, 0.07, 0.04))
	K.box(k, BODY, t * Vector3(-0.0635, 0, 0.0036), Vector3(0.0016, 0.0265, 0.0014), 0.0, K.EMBER, P, 0.6)
	for i in 14:
		K.pane(k, LIT, t * K.at(0.0320 + i * 0.0166, 0, 0.0022), 0.0126, 0.0270, Color.WHITE, 4.03 + 0.067 * i, 0.0)
	K.words(k, BODY, g * K.at(0, 0.0555, 0.0004), "HOLY RACKET", 0.0125, 0.16, red, P, 0.5)
	K.lamp(k, g * K.at(0.0880, 0.0555, 0), 0.0026, Color(1.0, 0.24, 0.10), 0.0, 0.0)
	# on top: four knobs, a switch, the handle folding on its two ears
	var tp := K.face(Vector3(0, y + h * 0.5, 0.030), Y, -Z)
	for i in 4:
		var n := tp * K.at(-0.090 + i * 0.060, 0, 0)
		K.turned(k, BODY, n, [[0.0190, -0.0010], [0.0190, 0.0010], [0.0180, 0.0018], [0.0160, 0.0010]], 16, dark, P, 0.6)
		K.turned(k, BODY, n, [[0.0150, 0.0], [0.0144, 0.0105], [0.0130, 0.0122], [0.0050, 0.0122], [0.0, 0.0116]], 16, silver, M, 0.65)
		K.box(k, BODY, n * K.turn([0.6, -0.5, 0.9, -1.1][i]) * Vector3(0, 0.0090, 0.0126), Vector3(0.0016, 0.0070, 0.0010), 0.0, K.EMBER, P, 0.6, (n * K.turn([0.6, -0.5, 0.9, -1.1][i])).basis)
		K.words(k, BODY, n * K.at(0, -0.0250, 0.0003), ["LOUD", "LOUDER", "BASS", "MERCY"][i], 0.0050, 0.05, Color(0.95, 0.88, 0.80))
	for s: float in [-1.0, 1.0]:
		var e := Vector3(s * 0.2860, y + h * 0.5 - 0.022, -0.012)
		K.turned(k, BODY, K.face(Vector3(s * 0.2990, e.y, e.z), X * s), [[0.0200, -0.0010], [0.0200, 0.0045], [0.0185, 0.0060], [0.0070, 0.0060], [0.0060, 0.0048], [0.0, 0.0048]], 22, dark, P, 0.6)
		K.box(k, BODY, Vector3(s * 0.3030, e.y + 0.0480, e.z), Vector3(0.0085, 0.0960, 0.0230), 0.0022, silver, M, 0.5)
	K.pod(k, BODY, Vector3(0, y + h * 0.5 + 0.0665, -0.012), Vector3(0.026, 0.0190, 0.6145), 0.0085, 0.004, silver, M, 0.5, SIDE, 4)
	K.pod(k, BODY, Vector3(0, y + h * 0.5 + 0.0665, -0.012), Vector3(0.0310, 0.0240, 0.260), 0.0110, 0.006, K.BLACK, K.R, 0.3, SIDE, 4)
	for i in 14:
		K.box(k, BODY, Vector3(-0.104 + i * 0.016, y + h * 0.5 + 0.0665, -0.012), Vector3(0.0040, 0.0252, 0.0322), 0.0010, K.BLACK, K.R, 0.3)
	# behind: the aerial in its clip, the battery door, sockets, louvers, a plate
	var b := K.face(Vector3(0, y, -0.0700), -Z)
	K.put(k, BODY, b * K.at(-0.060, -0.040, -0.0004), K.rr(0.330, 0.120, 0.008, 3), [[0.0, 0.0], [0.0, 0.0010]], dark, P, 0.3, {"bev": 0.0})
	K.put(k, BODY, b * K.at(-0.060, -0.040, 0.0002), K.rr(0.324, 0.114, 0.006, 3), [[0.0, 0.0], [0.0, 0.0024], [0.0016, 0.0036]], red.darkened(0.12), P, 0.4, {"bev": 0.0})
	for i in 9:
		K.box(k, BODY, b * Vector3(-0.060, -0.040 + (i - 4) * 0.0080, 0.0042), Vector3(0.200, 0.0030, 0.0016), 0.0, red.darkened(0.12), P, 0.4)
	for x: float in [-0.170, 0.050]:
		K.put(k, BODY, b * K.at(x, 0.0130, 0.0034), K.rr(0.026, 0.0090, 0.002, 2), [[0.0, 0.0], [0.0, 0.0010], [0.0010, 0.0020]], red.darkened(0.30), P, 0.4, {"bev": 0.0})
	K.words(k, BODY, b * K.at(-0.060, -0.0880, 0.0042), "8 FAT BATTERIES, 1 SMALL PRAYER", 0.0058, 0.22, Color(0.95, 0.86, 0.78))
	K.louvers(k, b * K.at(0.200, 0.020, 0), 0.110, 0.080, 8, red.darkened(0.12), P, 0.45, 0.5, 0.0024)
	var so := b * K.at(0.200, -0.062, -0.0004)
	K.put(k, BODY, so, K.rr(0.110, 0.048, 0.004, 2), [[0.0, 0.0], [0.0, 0.0018], [0.0012, 0.0026]], dark, P, 0.5, {"bev": 0.0})
	K.inlet(k, so * K.at(-0.030, 0.004, 0.0026))
	for i in 3:
		K.jack(k, so * K.at(0.006 + i * 0.018, 0.004, 0.0026), 0.0056, [K.STEEL, K.EMBER, K.INK][i], M if i == 0 else P)
	K.words(k, BODY, so * K.at(0.0, -0.0155, 0.0030), "POWER   EARS   IN   OUT", 0.0044, 0.096, Color(0.80, 0.80, 0.82))
	K.sticker(k, b * K.at(-0.160, 0.0540, 0.0005), 0.088, 0.044, 0.66)
	for e: Array in [[-0.272, 0.104], [0.272, 0.104], [-0.272, -0.104], [0.272, -0.104], [0.128, -0.104], [0.128, 0.075]]:
		K.screw(k, b * K.at(e[0], e[1], -0.0002), 0.0042, float(e[0]) * 9.0 + float(e[1]) * 4.0)
	var ay := 0.0980
	K.turned(k, BODY, b * K.at(-0.240, ay, 0), [[0.0120, -0.0004], [0.0120, 0.0050], [0.0104, 0.0066], [0.0, 0.0066]], 16, dark, P, 0.6)
	S.pipe(k, BODY, [b * Vector3(-0.240, ay, 0.0120), b * Vector3(-0.060, ay, 0.0120), b * Vector3(-0.0592, ay, 0.0120), b * Vector3(0.080, ay, 0.0120), b * Vector3(0.0808, ay, 0.0120), b * Vector3(0.200, ay, 0.0120)], [0.0042, 0.0042, 0.0032, 0.0032, 0.0023, 0.0023], 8, Color(0.80, 0.81, 0.83, 0.9), [2, 0], {"seed": M})
	K.turned(k, BODY, b * K.at(0.2015, ay, 0.0120) * K.turn(PI * 0.5, Y), [[0.0023, -0.002], [0.0052, 0.0], [0.0056, 0.0050], [0.0040, 0.0078], [0.0, 0.0086]], 12, K.STEEL, M, 0.85)
	K.box(k, BODY, b * Vector3(0.150, ay - 0.0010, 0.0070), Vector3(0.012, 0.0125, 0.0140), 0.002, dark, P, 0.5)


# ---------------------------------------------------------------- the display telephone, bigger than life

static func telephone(k: Dictionary) -> void:
	var white := Color(0.88, 0.875, 0.86)
	var rose := Color(0.79, 0.50, 0.40)
	# the stand: a heavy round-cornered foot, a blade that leans back, a card with the price
	for e: Array in [[-0.13, -0.09], [0.13, -0.09], [-0.13, 0.09], [0.13, 0.09]]:
		K.rise(k, BODY, K.at(e[0], 0, e[1]), K.circle(0.016, 14), [[0.001, 0.0], [0.0, 0.001], [0.0, 0.0045]], K.BLACK, K.R)
	K.rise(k, BODY, K.at(0, 0.0036, 0), K.rr(0.360, 0.280, 0.060, 8), K.soft(0.0260, 0.0080, 0.0020), white, P, 0.6, {"bev": 0.0})
	K.rise(k, BODY, K.at(0, 0.0290, 0), K.rr(0.300, 0.220, 0.042, 7), [[0.0, 0.0], [0.0, 0.0014], [0.0010, 0.0024]], Color(0.93, 0.925, 0.91), P, 0.75, {"bev": 0.0})
	var lean := deg_to_rad(9.0)
	var st := Transform3D(Basis(X, -lean), Vector3(0, 0.0300, -0.018))
	K.pod(k, BODY, st * Vector3(0, 0.230, 0), Vector3(0.104, 0.016, 0.475), 0.0070, 0.003, Color(0.77, 0.775, 0.79), M, 0.45, st.basis * UP, 4)
	K.rise(k, BODY, K.at(0, 0.0306, -0.018), K.rr(0.140, 0.052, 0.014, 5), K.soft(0.0100, 0.0040), Color(0.77, 0.775, 0.79), M, 0.45, {"bev": 0.0})
	for x: float in [-0.052, 0.052]:
		K.screw(k, K.face(Vector3(x, 0.0404, -0.018), Y, Z), 0.0042, x * 30.0)
	var fc := K.face(Vector3(0, 0.0170, 0.1400), Z)
	K.words(k, BODY, fc * K.at(0, 0, 0.0005), "HEREAFTER", 0.0105, 0.12, Color(0.45, 0.44, 0.45))
	var cd := Transform3D(Basis(X, -0.35), Vector3(0.0, 0.0318, 0.082))
	K.box(k, BODY, cd * Vector3(0, 0.0030, -0.002), Vector3(0.150, 0.0080, 0.0120), 0.0015, Color(0.77, 0.775, 0.79), M, 0.5, cd.basis)
	K.put(k, BODY, cd * K.at(0, 0.0390, -0.0020), K.rr(0.140, 0.078, 0.004, 2), [[0.0006, 0.0], [0.0, 0.0008], [0.0, 0.0022], [0.0006, 0.0030]], Color(0.95, 0.94, 0.92), P, 0.5, {"foot": true, "bev": 0.0})
	var cf := cd * K.at(0, 0.0390, 0.0010)
	K.flat(k, BODY, cf * K.at(0, 0.0255, 0.0004), 0.1350, 0.0220, K.EMBER, P, 0.4)
	K.words(k, BODY, cf * K.at(0, 0.0255, 0.0009), "PRAYER LINE 7", 0.0128, 0.124, Color(0.99, 0.95, 0.88))
	K.words(k, BODY, cf * K.at(0, 0.0020, 0.0005), "ONE SOUL A MONTH", 0.0098, 0.124, Color(0.12, 0.11, 0.12))
	K.words(k, BODY, cf * K.at(0, -0.0145, 0.0005), "NOBODY EVER HANGS UP", 0.0062, 0.124, Color(0.42, 0.40, 0.40))
	K.words(k, BODY, cf * K.at(0, -0.0270, 0.0005), "TERMS ARE FOREVER", 0.0046, 0.124, Color(0.42, 0.40, 0.40))
	# the telephone itself, all of it one part that rattles
	var W := 0.292
	var HH := 0.575
	var ph := st * K.at(0, 0.5760, 0.0270)
	K.piv(k, "phone", ph)
	var B := "phone|case"
	var o := Transform3D()
	K.put(k, B, o * K.at(0, 0, -0.0165), K.rr(W, HH, 0.046, 9), [[0.0075, 0.0], [0.0030, 0.0008], [0.0008, 0.0030], [0.0, 0.0070], [0.0, 0.0260], [0.0008, 0.0298], [0.0026, 0.0320], [0.0050, 0.0330], [0.0058, 0.0328]], rose, M, 0.75, {"foot": true, "bev": 0.0})
	K.put(k, B, o * K.at(0, 0, 0.0160), K.rr(W - 0.0112, HH - 0.0112, 0.0405, 9), [[0.0, 0.0], [0.0, 0.0008]], K.SOOT, P, 0.9, {"bev": 0.0})
	K.piv(k, "screen", ph * K.at(0, 0, 0.0176))
	k["@screen"] = [0.2660 / 0.5490, 4]
	_glass(k, 0.2660, 0.5490, 0.0345)
	K.put(k, B, o * K.at(0, 0.2590, 0.0170), K.circle(0.0066, 16), [[0.0, 0.0], [0.0, 0.0014]], K.SOOT, P, 0.9, {"bev": 0.0})
	K.put(k, B, o * K.at(0, 0.2590, 0.0184), K.circle(0.0030, 12), [[0.0, 0.0], [0.0, 0.0004]], Color(0.10, 0.12, 0.22), P, 1.0, {"bev": 0.0})
	# its back: pale glass, a round eye that looks like a halo, the mark, small print
	var b := o * K.face(Vector3(0, 0, -0.0165), -Z)
	K.put(k, B, b * K.at(0, 0, -0.0004), K.rr(W - 0.0145, HH - 0.0145, 0.0390, 9), [[0.0, 0.0], [0.0006, 0.0014], [0.0024, 0.0020]], Color(0.93, 0.87, 0.80), P, 0.92, {"bev": 0.0})
	var ey := b * K.at(0, 0.1700, 0.0014)
	K.turned(k, B, ey, [[0.0620, 0.0], [0.0610, 0.0052], [0.0585, 0.0070], [0.0540, 0.0070], [0.0520, 0.0050]], 40, K.GOLD, M, 0.9)
	K.put(k, B, ey, K.circle(0.0525, 32), [[0.0, 0.0], [0.0, 0.0050]], Color(0.05, 0.05, 0.06), P, 0.9, {"bev": 0.0})
	for e: Array in [[0.0, 0.0, 0.0235], [-0.0360, 0.0080, 0.0095], [0.0360, 0.0080, 0.0095]]:
		var r: float = e[2]
		var l := ey * K.at(e[0], e[1], 0.0050)
		K.turned(k, B, l, [[r, -0.0003], [r, 0.0026], [r * 0.90, 0.0034], [r * 0.80, 0.0030], [r * 0.74, 0.0012]], 26, K.DARK_STEEL, M, 0.7)
		K.turned(k, B, l, [[r * 0.76, 0.0010], [r * 0.60, 0.0016], [r * 0.30, 0.0021], [0.0, 0.0022]], 20, Color(0.05, 0.06, 0.13), P, 1.0)
		K.turned(k, B, l, [[r * 0.40, 0.0018], [r * 0.36, 0.0025], [0.0, 0.0028]], 14, Color(0.13, 0.08, 0.22), P, 1.0)
	K.put(k, B, ey * K.at(0, 0.0360, 0.0050), K.circle(0.0060, 14), [[0.0, 0.0], [0.0, 0.0008]], Color(0.97, 0.94, 0.80), P, 0.8, {"bev": 0.0})
	K.mark(k, B, b * K.at(0, 0.0250, 0.0014), 0.062, K.GOLD, rose.darkened(0.15), M, 0.85, 0.0010)
	K.words(k, B, b * K.at(0, -0.0290, 0.0021), "HEREAFTER", 0.0100, 0.14, rose.darkened(0.2), M, 0.7)
	K.words(k, B, b * K.at(0, -0.2480, 0.0021), "MADE UPSTAIRS. TESTED DOWNSTAIRS.", 0.0052, 0.18, Color(0.58, 0.48, 0.42))
	# the clamp the blade holds it by, over its back
	K.put(k, B, b * K.at(0, -0.1420, 0.0014), K.rr(0.124, 0.150, 0.016, 5), [[0.0, 0.0], [0.0, 0.0050], [0.0016, 0.0074], [0.0040, 0.0084]], Color(0.77, 0.775, 0.79), M, 0.45, {"bev": 0.0})
	for e: Array in [[-0.047, 0.058], [0.047, 0.058], [-0.047, -0.058], [0.047, -0.058]]:
		_screw(k, B, b * K.at(e[0], -0.1420 + float(e[1]), 0.0094), 0.0044, float(e[0]) * 20.0)
	# buttons on its edges, its mouth and socket below, seams in the band
	var r_edge := o * K.face(Vector3(W * 0.5, 0, -0.0005), X)
	var l_edge := o * K.face(Vector3(-W * 0.5, 0, -0.0005), -X)
	K.put(k, B, r_edge * K.at(0, 0.1150, -0.0004), K.rr(0.0115, 0.0720, 0.0050, 3), [[0.0, 0.0], [0.0, 0.0022], [0.0012, 0.0034]], rose, M, 0.75, {"bev": 0.0})
	for y: float in [0.1450, 0.0850]:
		K.put(k, B, l_edge * K.at(0, y, -0.0004), K.rr(0.0115, 0.0480, 0.0050, 3), [[0.0, 0.0], [0.0, 0.0022], [0.0012, 0.0034]], rose, M, 0.75, {"bev": 0.0})
	K.put(k, B, l_edge * K.at(0, 0.1960, -0.0004), K.rr(0.0105, 0.0220, 0.0045, 3), [[0.0, 0.0], [0.0, 0.0018], [0.0012, 0.0028]], K.EMBER, P, 0.6, {"bev": 0.0})
	for e: Array in [[r_edge, 0.2180], [r_edge, -0.2180], [l_edge, 0.2320], [l_edge, -0.2180]]:
		K.box(k, B, (e[0] as Transform3D) * Vector3(0, e[1], 0.0002), Vector3(0.0262, 0.0030, 0.0008), 0.0, rose.darkened(0.45), P, 0.4, (e[0] as Transform3D).basis)
	var foot := o * K.face(Vector3(0, -HH * 0.5, -0.0005), -Y, Z)
	K.put(k, B, foot * K.at(0, 0, -0.0004), K.rr(0.0320, 0.0110, 0.0052, 4), [[0.0, 0.0], [0.0, 0.0008]], K.SOOT, P, 0.1, {"bev": 0.0})
	for i in 6:
		for s: float in [-1.0, 1.0]:
			K.put(k, B, foot * K.at(s * (0.0330 + i * 0.0088), 0, -0.0004), K.circle(0.0028, 8), [[0.0, 0.0], [0.0, 0.0008]], K.SOOT, P, 0.1, {"bev": 0.0})
	# the lead that keeps it here: a coil from the foot up to its back
	var a := Vector3(0.090, 0.0320, -0.075)
	var z := st * Vector3(0.040, 0.3500, -0.0160)
	K.turned(k, BODY, K.face(a, Y, Z), [[0.0130, -0.0010], [0.0125, 0.0050], [0.0090, 0.0075], [0.0, 0.0080]], 16, K.BLACK, P, 0.5)
	var coil := [a + Vector3(0, 0.004, 0)]
	for i in 109:
		var u := i / 108.0
		var c := a.lerp(z, u) + Vector3(0.030, 0.0, -0.022) * sin(u * PI) + Vector3(0, 0.022, 0) * (1.0 - u) * minf(u * 12.0, 1.0)
		var g := u * TAU * 18.0
		coil.append(c + (Vector3(cos(g), 0, sin(g)) * 0.0070) * minf(minf(u, 1.0 - u) * 14.0, 1.0))
	S.pipe(k, BODY, coil, 0.0020, 4, Color(0.10, 0.10, 0.11, 0.4), [2, 2], {"seed": K.R})
	K.turned(k, BODY, K.face(z + Vector3(0, 0, 0.004), (st.basis * -Z), Y), [[0.0120, -0.0060], [0.0120, 0.0020], [0.0100, 0.0040], [0.0, 0.0044]], 16, K.BLACK, P, 0.5)


# (electronics_kit.gd's screw, on a part that moves)
static func _screw(k: Dictionary, b: String, xf: Transform3D, r: float, a: float) -> void:
	var t := xf * K.turn(a)
	K.put(k, b, t, K.circle(r, 8), [[0.0, -0.0004], [r * 0.12, r * 0.24], [r * 0.5, r * 0.36]], K.STEEL, M, 0.5, {"bev": 0.0})
	K.flat(k, b, t * K.at(0, 0, r * 0.36 + 0.0003), r * 1.1, r * 0.26, K.SOOT)
	K.flat(k, b, t * K.at(0, 0, r * 0.36 + 0.0005), r * 0.26, r * 1.1, K.SOOT)


# A flat screen with round corners.
static func _glass(k: Dictionary, w: float, h: float, r: float) -> void:
	var bag := S.bag(k, "screen|screen")
	var ring := SW._soft_rect(w, h, r, 8)
	var mid := [Vector3.ZERO, Z, Color.WHITE, Vector2(0.5, 0.5)]
	for i in ring.size():
		var q := []
		for j in 2:
			var p: Vector2 = ring[(i + j) % ring.size()][0]
			q.append([Vector3(p.x, p.y, 0), Z, Color.WHITE, Vector2(p.x / w + 0.5, 0.5 - p.y / h)])
		bag.tri(Transform3D(), mid, q[0], q[1], 0.0)


# ---------------------------------------------------------------- the game console and its controller

static func console(k: Dictionary) -> void:
	var cream := Color(0.875, 0.845, 0.775)
	var plum := Color(0.235, 0.155, 0.255)
	var W := 0.440
	var zc := -0.072
	for e: Array in [[-0.18, -0.09], [0.18, -0.09], [-0.18, 0.09], [0.18, 0.09]]:
		K.rise(k, BODY, K.at(e[0], 0, zc + float(e[1])), K.circle(0.013, 12), [[0.001, 0.0], [0.0, 0.001], [0.0, 0.0065]], K.BLACK, K.R)
	# a plum tray, a line of light all round, a cream lid with rounded shoulders and a raised altar for the cartridge
	K.rise(k, BODY, K.at(0, 0.0050, zc), K.rr(W, 0.250, 0.034, 7), [[0.014, 0.0], [0.005, 0.0022], [0.001, 0.0070], [0.0, 0.0130], [0.0, 0.0360]], plum, P, 0.45, {"bev": 0.0})
	var hem := []
	for e: Array in SW._soft_rect(W - 0.006, 0.244, 0.031, 7):
		hem.append(Vector3((e[0] as Vector2).x, 0.0434, zc + (e[0] as Vector2).y))
	_belt(k, hem, 0.0052, 1.2)
	K.rise(k, BODY, K.at(0, 0.0455, zc), K.rr(W, 0.250, 0.034, 7), [[0.0030, 0.0], [0.0, 0.0016], [0.0, 0.0140], [0.0020, 0.0215], [0.0070, 0.0275], [0.0140, 0.0305], [0.0220, 0.0315], [0.0230, 0.0315]], cream, P, 0.42, {"bev": 0.0})
	var top := K.face(Vector3(0, 0.0770, zc), Y, -Z)
	K.put(k, BODY, top * K.at(0, 0.030, -0.0008), K.rr(0.240, 0.110, 0.030, 7), [[0.0, 0.0], [0.0008, 0.0080], [0.0040, 0.0125], [0.0100, 0.0150], [0.0110, 0.0151]], plum, P, 0.62, {"bev": 0.0})
	var al := top * K.at(0, 0.030, 0.0143)
	K.frame(k, BODY, al, K.rr(0.146, 0.0400, 0.006, 3), 0.0060, 0.0036, 0.0034, K.GOLD, M, 0.8)
	K.hoop(k, LIT, al * K.at(0, 0, 0.0002), 0.0935, 0.0040, 0.0026, 52, 7.1, Color(1.0, 0.74, 0.28, 0.0), 0.46)
	K.put(k, BODY, al, K.rr(0.134, 0.0280, 0.002, 2), [[0.0, 0.0], [0.0, 0.0006]], K.SOOT, P, 0.0, {"bev": 0.0})
	# the cartridge standing in it, its label front and (a warning) back
	var c := al * K.face(Vector3(0, 0, 0.0480), -Y, Z)      # (its face toward who plays, up it is up)
	K.pod(k, BODY, al * Vector3(0, 0, 0.0480), Vector3(0.122, 0.104, 0.0190), 0.006, 0.0025, Color(0.30, 0.295, 0.32), P, 0.3, c.basis, 3)
	for s: float in [-1.0, 1.0]:
		for i in 5:
			K.box(k, BODY, c * Vector3(s * 0.0545, 0.024 - i * 0.0070, 0.0098), Vector3(0.0085, 0.0028, 0.0016), 0.0, Color(0.24, 0.235, 0.26), P, 0.3, c.basis)
	var lb := c * K.at(0, 0.0055, 0.0095)
	K.put(k, BODY, lb, K.rr(0.0940, 0.0740, 0.004, 2), [[0.0, -0.0003], [0.0, 0.0006]], Color(0.98, 0.72, 0.28), P, 0.6, {"bev": 0.0})
	K.put(k, BODY, lb * K.at(0, 0.0040, 0.0003), K.rr(0.0880, 0.0600, 0.003, 2), [[0.0, 0.0], [0.0, 0.0006]], Color(0.24, 0.10, 0.30), P, 0.6, {"bev": 0.0})
	K.put(k, BODY, lb * K.at(0, -0.0010, 0.0007), K.circle(0.0190, 22), [[0.0, 0.0], [0.0, 0.0005]], Color(0.96, 0.46, 0.22), P, 0.6, {"bev": 0.0})
	K.mark(k, BODY, lb * K.at(0, -0.0010, 0.0011), 0.0300, Color(1.0, 0.86, 0.42), Color(0.62, 0.07, 0.07), P, 0.6, 0.0005)
	K.words(k, BODY, lb * K.at(0, 0.0255, 0.0013), "HIDE & SMITE", 0.0092, 0.080, Color(1.0, 0.93, 0.76))
	K.words(k, BODY, lb * K.at(0, -0.0318, 0.0009), "1 OR 2 SOULS", 0.0052, 0.080, Color(0.30, 0.10, 0.08))
	var cb := c * K.face(Vector3(0, 0, -0.0095), -Z)
	K.sticker(k, cb * K.at(0, 0.010, 0.0005), 0.080, 0.044, 0.56, Color(0.86, 0.85, 0.82))
	for x: float in [-0.050, 0.050]:
		K.screw(k, cb * K.at(x, -0.018, -0.0002), 0.0030, x * 40.0)
	# two big keys, the mark between; words
	for i in 2:
		var s := -1.0 + 2.0 * i
		var b := top * K.at(s * 0.166, 0.030, -0.0002)
		K.put(k, BODY, b, K.rr(0.060, 0.044, 0.010, 4), [[0.0, 0.0], [0.0006, 0.0014], [0.0030, 0.0014], [0.0036, 0.0004]], cream.darkened(0.14), P, 0.4, {"bev": 0.0})
		K.put(k, BODY, b, K.rr(0.051, 0.035, 0.007, 4), [[0.0, 0.0], [0.0, 0.0070], [0.0014, 0.0092], [0.0040, 0.0100]], K.GOLD if i == 0 else K.EMBER, P, 0.62, {"bev": 0.0})
		K.words(k, BODY, b * K.at(0, -0.0290, 0.0003), ["RISE", "FALL"][i], 0.0062, 0.05, plum)
	K.lamp(k, top * K.at(-0.166, 0.0600, -0.0002), 0.0028, Color(1.0, 0.72, 0.26), 2.0, 0.0)
	K.words(k, BODY, top * K.at(0, -0.0560, 0.0004), "HEREAFTER II", 0.0150, 0.18, plum)
	for i in 9:
		for s: float in [-1.0, 1.0]:
			K.put(k, BODY, top * K.at(s * (0.128 + i * 0.0082), -0.0560, -0.0002), K.rr(0.0036, 0.0420, 0.0018, 2), [[0.0, 0.0], [0.0, 0.0006]], K.SOOT, P, 0.0, {"bev": 0.0})
	# front: two sockets for controllers, one in use. Behind: what the television wants. Sides: louvers
	var f := K.face(Vector3(0, 0.0240, zc + 0.125), Z)
	for i in 2:
		var p := f * K.at(-0.095 + i * 0.190, 0, -0.0004)
		K.put(k, BODY, p, K.rr(0.052, 0.0220, 0.0105, 5), [[0.0, 0.0], [0.0004, 0.0020], [0.0030, 0.0020], [0.0036, 0.0006]], K.GOLD if i == 0 else K.EMBER, P, 0.55, {"bev": 0.0})
		K.put(k, BODY, p, K.rr(0.045, 0.0150, 0.0070, 4), [[0.0, 0.0], [0.0, 0.0008]], K.SOOT, P, 0.1, {"bev": 0.0})
		if i == 1:
			for j in 5:
				K.box(k, BODY, p * Vector3((j - 2) * 0.0066, 0, 0.0014), Vector3(0.0018, 0.0050, 0.0014), 0.0, K.GOLD, M, 0.8)
	var plug := f * K.at(-0.095, 0, 0)
	K.put(k, BODY, plug, K.rr(0.042, 0.0135, 0.0062, 4), [[0.0, 0.0], [0.0, 0.0130], [0.0010, 0.0150], [0.0030, 0.0158]], plum.lightened(0.06), P, 0.4, {"bev": 0.0})
	var b := K.face(Vector3(0, 0.0245, zc - 0.125), -Z)
	K.put(k, BODY, b * K.at(0, 0, -0.0004), K.rr(0.300, 0.0270, 0.004, 2), [[0.0, 0.0], [0.0, 0.0012]], plum.darkened(0.35), P, 0.3, {"bev": 0.0})
	K.inlet(k, b * K.at(-0.120, 0, 0.0008))
	K.port(k, b * K.at(-0.072, 0, 0.0008), 0.018, 0.0072)
	for i in 3:
		K.jack(k, b * K.at(-0.036 + i * 0.020, 0, 0.0008), 0.0066, [K.GOLD, K.INK, K.EMBER][i], P)
	K.sticker(k, b * K.at(0.090, 0, 0.0012), 0.090, 0.0220, 0.35, Color(0.86, 0.85, 0.82))
	for s: float in [-1.0, 1.0]:
		K.louvers(k, K.face(Vector3(s * W * 0.5, 0.0255, zc), X * s), 0.150, 0.0230, 5, plum, P, 0.45, 0.5, 0.0020)
	var u := K.face(Vector3(0, 0.0050, zc), -Y, Z)
	K.louvers(k, u * K.at(0, -0.030, -0.0002), 0.200, 0.060, 9, plum, P, 0.4, 0.5, 0.0014)
	K.words(k, BODY, u * K.at(0, 0.050, 0.0004), "DO NOT OPEN. SOMETHING LIVES HERE.", 0.0070, 0.26, cream)
	for e: Array in [[-0.15, 0.06], [0.15, 0.06], [-0.15, -0.075], [0.15, -0.075]]:
		K.screw(k, u * K.at(e[0], e[1], -0.0002), 0.0036, float(e[0]) * 13.0)
	# the controller, lying in front on its lead: two horns to hold, a wheel, four keys in an arc
	var pd := Transform3D(Basis(Y, 0.16), Vector3(0.020, 0, 0.126))
	K.piv(k, "pad", pd)
	var B := "pad|case"
	var half := [Vector2(0.0, 0.040), Vector2(0.034, 0.041), Vector2(0.060, 0.043), Vector2(0.080, 0.038), Vector2(0.094, 0.024), Vector2(0.101, 0.002), Vector2(0.103, -0.022), Vector2(0.099, -0.042), Vector2(0.088, -0.050), Vector2(0.077, -0.044), Vector2(0.066, -0.030), Vector2(0.050, -0.021), Vector2(0.026, -0.018)]
	var out := []
	for v: Vector2 in half:
		out.append(v)
	out.append(Vector2(0.0, -0.0175))
	for i in range(half.size() - 1, 0, -1):
		out.append(Vector2(-(half[i] as Vector2).x, (half[i] as Vector2).y))
	var smooth := []      # (rounded twice)
	for i in out.size():
		var p0: Vector2 = out[(i - 1 + out.size()) % out.size()]
		var p1: Vector2 = out[i]
		var p2: Vector2 = out[(i + 1) % out.size()]
		var p3: Vector2 = out[(i + 2) % out.size()]
		smooth.append(p1)
		smooth.append(p1.cubic_interpolate(p2, p0, p3, 0.5))
	var pf := K.face(Vector3.ZERO, Y, -Z)
	K.put(k, B, pf, K.poly(smooth), [[0.0070, 0.0], [0.0024, 0.0016], [0.0004, 0.0056], [0.0, 0.0100], [0.0004, 0.0104]], plum, P, 0.42, {"foot": true, "bev": 0.0})
	K.put(k, B, pf * K.at(0, 0, 0.0112), K.poly(smooth), [[0.0004, 0.0], [0.0, 0.0006], [0.0006, 0.0060], [0.0032, 0.0104], [0.0072, 0.0124], [0.0082, 0.0125]], cream, P, 0.42, {"bev": 0.0})
	K.put(k, B, pf * K.at(0, 0, 0.0098), K.poly(smooth), [[0.0012, 0.0], [0.0012, 0.0020]], K.SOOT, P, 0.2, {"bev": 0.0, "cap": false})
	var pt := pf * K.at(0, 0, 0.0237)
	K.turned(k, B, pt * K.at(-0.0640, 0.0090, 0), [[0.0235, -0.0006], [0.0230, 0.0010], [0.0212, 0.0014], [0.0196, 0.0002]], 26, plum, P, 0.5)
	K.turned(k, B, pt * K.at(-0.0640, 0.0090, 0), [[0.0185, 0.0], [0.0180, 0.0050], [0.0160, 0.0062], [0.0130, 0.0056], [0.0060, 0.0040], [0.0, 0.0036]], 26, Color(0.20, 0.19, 0.21), K.R, 0.4)
	for i in 8:
		K.box(k, B, pt * K.at(-0.0640, 0.0090, 0) * K.turn(TAU * i / 8.0) * Vector3(0.0150, 0, 0.0062), Vector3(0.0034, 0.0014, 0.0010), 0.0, Color(0.36, 0.35, 0.37), K.R, 0.4, (pt * K.turn(TAU * i / 8.0)).basis)
	for i in 4:
		var a := deg_to_rad(162.0 - 48.0 * i)
		var q := pt * K.at(0.0600 + cos(a) * 0.0250, -0.0045 + sin(a) * 0.0250, 0)
		var col: Color = [K.GOLD, Color(0.93, 0.92, 0.90), Color(0.48, 0.30, 0.66), K.EMBER][i]
		K.turned(k, B, q, [[0.0094, -0.0006], [0.0092, 0.0008], [0.0084, 0.0010], [0.0078, 0.0002]], 16, plum, P, 0.5)
		K.turned(k, B, q, [[0.0074, 0.0], [0.0073, 0.0040], [0.0064, 0.0052], [0.0034, 0.0058], [0.0, 0.0059]], 16, col, P, 0.75)
		var s := q * K.at(0, 0, 0.0063)
		var ink := Color(0.12, 0.08, 0.12) if i < 2 else K.INK
		match i:      # (a halo, a cloud, a horn, a flame)
			0: K.stroke(k, B, s, K.oval(0.0036, 0.0017, 14), 0.0005, ink, P, 0.4, true)
			1: K.put(k, B, s, K.poly([Vector2(-0.0038, -0.0016), Vector2(0.0038, -0.0016), Vector2(0.0042, -0.0002), Vector2(0.0030, 0.0008), Vector2(0.0022, 0.0022), Vector2(0.0006, 0.0028), Vector2(-0.0012, 0.0020), Vector2(-0.0020, 0.0010), Vector2(-0.0036, 0.0008), Vector2(-0.0043, -0.0004)]), [[0.0, 0.0], [0.0, 0.0003]], ink, P, 0.4, {"bev": 0.0})
			2: K.put(k, B, s * K.at(-0.0024, -0.0034, 0), K.poly(K.horn(0.0070, 1.0)), [[0.0, 0.0], [0.0, 0.0003]], ink, P, 0.4, {"bev": 0.0})
			3: K.put(k, B, s, K.poly([Vector2(0.0, -0.0034), Vector2(0.0022, -0.0024), Vector2(0.0028, -0.0004), Vector2(0.0016, 0.0014), Vector2(0.0012, 0.0002), Vector2(0.0002, 0.0038), Vector2(-0.0014, 0.0016), Vector2(-0.0026, -0.0002), Vector2(-0.0022, -0.0024)]), [[0.0, 0.0], [0.0, 0.0003]], ink, P, 0.4, {"bev": 0.0})
	K.mark(k, B, pt * K.at(0, 0.0230, -0.0001), 0.0160, K.GOLD.darkened(0.1), K.EMBER, M, 0.8, 0.0008)
	for s: float in [-1.0, 1.0]:
		K.put(k, B, pt * K.at(s * 0.0110, 0.0020, -0.0002), K.rr(0.0130, 0.0046, 0.0022, 3), [[0.0, 0.0], [0.0, 0.0018], [0.0008, 0.0024]], Color(0.20, 0.19, 0.21), K.R, 0.4, {"bev": 0.0})
	# its lead: a boot, once round behind it, into the plug
	var w := plug * Vector3(0, 0, 0.0150)
	K.cable(k, [pd * Vector3(0, 0.0120, -0.0405), pd * Vector3(-0.002, 0.0090, -0.0480), pd * Vector3(-0.030, 0.0040, -0.0600), Vector3(-0.0560, 0.0030, 0.0940), Vector3(-0.1000, 0.0030, 0.1180), Vector3(-0.1360, 0.0030, 0.1080), Vector3(-0.1300, 0.0060, 0.0840), Vector3(-0.1020, 0.0180, 0.0790), w], 0.0026, Color(0.13, 0.11, 0.14), 6, 5)
	K.turned(k, B, K.face(Vector3(0, 0.0120, -0.0390), -Z), [[0.0062, 0.0], [0.0058, 0.0050], [0.0036, 0.0075], [0.0034, 0.0105]], 12, K.BLACK, K.R)


# A line of light round a closed way (level), h high.
static func _belt(k: Dictionary, way: Array, h: float, kind: float) -> void:
	var bag := S.bag(k, LIT)
	var m := way.size()
	var run := [0.0]
	for i in m:
		run.append(float(run[i]) + (way[i] as Vector3).distance_to(way[(i + 1) % m]))
	var n := []
	for i in m:
		var t: Vector3 = ((way[(i + 1) % m] as Vector3) - way[(i - 1 + m) % m]).normalized()
		var o: Vector3 = t.cross(Y)
		n.append(o if o.dot((way[i] as Vector3) - Vector3(0, (way[i] as Vector3).y, -0.072)) > 0.0 else -o)
	for i in m:
		var j := (i + 1) % m
		if (way[i] as Vector3).is_equal_approx(way[j]):
			continue
		var c := Color(1, 1, 1, 0)
		bag.quad(Transform3D(), [way[i] - Y * h * 0.5, n[i], c, Vector2(run[i] / run[m] * 2.0, 0)], [way[j] - Y * h * 0.5, n[j], c, Vector2(run[i + 1] / run[m] * 2.0, 0)],
				[way[j] + Y * h * 0.5, n[j], c, Vector2(run[i + 1] / run[m] * 2.0, 0)], [way[i] + Y * h * 0.5, n[i], c, Vector2(run[i] / run[m] * 2.0, 0)], kind)


# ---------------------------------------------------------------- the arcade machine

static func arcade(k: Dictionary) -> void:
	var paint := Color(0.135, 0.075, 0.185)
	var inner := Color(0.062, 0.058, 0.072)
	var W := 0.660
	var hw := W * 0.5
	var T := 0.022
	# the two sides, cut from one drawing (z forward, y up), their edges capped in gold
	var side := [Vector2(-0.385, 0.030), Vector2(0.225, 0.030), Vector2(0.238, 0.044), Vector2(0.238, 0.740), Vector2(0.262, 0.780), Vector2(0.352, 0.842), Vector2(0.372, 0.866), Vector2(0.374, 0.892),
			Vector2(0.356, 0.918), Vector2(0.190, 0.976), Vector2(0.158, 1.000), Vector2(0.140, 1.036), Vector2(0.046, 1.404), Vector2(0.050, 1.432), Vector2(0.076, 1.452), Vector2(0.205, 1.480), Vector2(0.226, 1.500), Vector2(0.196, 1.690), Vector2(0.180, 1.712), Vector2(0.156, 1.720), Vector2(-0.340, 1.720), Vector2(-0.374, 1.706), Vector2(-0.385, 1.672)]
	for s: float in [-1.0, 1.0]:
		var xf := Transform3D(K.ALONG, Vector3(s * (hw - T * 0.5) - T * 0.5, 0, 0))
		K.rise(k, BODY, xf, SW._outline(side), [[0.0022, 0.0, paint], [0.0, 0.0022, K.GOLD], [0.0, T - 0.0022, K.GOLD], [0.0022, T, paint]], paint, P, 0.5, {"bev": 0.0})
		_side_art(k, K.face(Vector3(s * hw, 0, 0), X * s), s)
	var iw := W - T * 2.0
	# floor, back, top; four leveling feet
	for e: Array in [[-0.27, -0.33], [0.27, -0.33], [-0.27, 0.18], [0.27, 0.18]]:
		K.turned(k, BODY, K.face(Vector3(e[0], 0, e[1]), Y, Z), [[0.0, 0.0], [0.024, 0.0004], [0.024, 0.0060], [0.0200, 0.0090], [0.0090, 0.0100], [0.0085, 0.0420]], 14, K.DARK_STEEL, M, 0.5)
	K.box(k, BODY, Vector3(0, 0.045, -0.075), Vector3(iw, 0.018, 0.600), 0.0, inner, P, 0.2)
	K.box(k, BODY, Vector3(0, 0.880, -0.2035), Vector3(iw, 1.660, 0.347), 0.0, inner, P, 0.25)      # (solid as far as the screen: it is shut)
	K.box(k, BODY, Vector3(0, 1.704, -0.090), Vector3(iw, 0.018, 0.540), 0.0, inner, P, 0.3)
	# the kick panel, and the coin door in it
	K.box(k, BODY, Vector3(0, 0.406, 0.216), Vector3(iw, 0.722, 0.018), 0.0, inner, P, 0.35)
	var kp := K.at(0, 0, 0.2250)
	var cd := kp * K.at(0, 0.440, -0.0004)
	K.put(k, BODY, cd, K.rr(0.310, 0.320, 0.012, 4), [[0.0, 0.0], [0.0, 0.0040], [0.0020, 0.0060], [0.0140, 0.0060], [0.0148, 0.0036]], Color(0.115, 0.112, 0.125), M, 0.3, {"bev": 0.0})
	K.put(k, BODY, cd * K.at(0, 0, 0.0034), K.rr(0.274, 0.284, 0.006, 3), [[0.0, 0.0], [0.0, 0.0030], [0.0012, 0.0042]], Color(0.145, 0.142, 0.155), M, 0.3, {"bev": 0.0})
	var df := cd * K.at(0, 0, 0.0076)
	for s: float in [-1.0, 1.0]:
		var sl := df * K.at(s * 0.062, 0.060, 0)
		K.put(k, BODY, sl, K.rr(0.092, 0.110, 0.006, 3), [[0.0, -0.0004], [0.0, 0.0030], [0.0020, 0.0050]], K.STEEL, M, 0.55, {"bev": 0.0})
		K.put(k, BODY, sl * K.at(0, 0.018, 0.0046), K.rr(0.066, 0.052, 0.004, 3), [[0.0, 0.0], [0.0, 0.0030], [0.0010, 0.0040], [0.0034, 0.0040], [0.0040, 0.0020]], K.BLACK, P, 0.5, {"bev": 0.0})
		K.pane(k, LIT, sl * K.at(0, 0.018, 0.0072), 0.0580, 0.0440, Color(1.0, 0.36, 0.12), 2.0 + (0.1 if s < 0.0 else 0.6), 0.0)
		K.words(k, BODY, sl * K.at(0, 0.0275, 0.0077), "INSERT", 0.0096, 0.050, Color(0.14, 0.02, 0.01))
		K.words(k, BODY, sl * K.at(0, 0.0125, 0.0077), "SOUL", 0.0128, 0.050, Color(0.14, 0.02, 0.01))
		K.put(k, BODY, sl * K.at(0, -0.0330, 0.0048), K.rr(0.0120, 0.0340, 0.004, 3), [[0.0, 0.0], [0.0, 0.0030], [0.0014, 0.0040], [0.0034, 0.0030]], K.GOLD, M, 0.8, {"bev": 0.0})
		K.flat(k, BODY, sl * K.at(0, -0.0330, 0.0083), 0.0024, 0.0240, K.SOOT, P, 0.0)
		var rt := df * K.at(s * 0.062, -0.072, 0)
		K.put(k, BODY, rt, K.rr(0.066, 0.056, 0.006, 3), [[0.0, -0.0004], [0.0, 0.0024], [0.0014, 0.0036], [0.0060, 0.0036], [0.0070, 0.0010]], K.STEEL, M, 0.5, {"bev": 0.0})
		K.put(k, BODY, rt, K.rr(0.052, 0.042, 0.004, 3), [[0.0, 0.0], [0.0, 0.0012]], K.SOOT, P, 0.1, {"bev": 0.0})
		K.box(k, BODY, rt * Vector3(0, 0.0060, 0.0036), Vector3(0.048, 0.0280, 0.0020), 0.0004, K.DARK_STEEL, M, 0.4, (rt * K.turn(-0.18, X)).basis)
	K.turned(k, BODY, df * K.at(0, -0.010, 0), [[0.0130, -0.0004], [0.0130, 0.0030], [0.0115, 0.0044], [0.0060, 0.0044], [0.0054, 0.0036], [0.0, 0.0036]], 18, K.STEEL, M, 0.7)
	K.box(k, BODY, df * Vector3(0, -0.010, 0.0046), Vector3(0.0018, 0.0080, 0.0010), 0.0, K.SOOT, P, 0.0)
	K.words(k, BODY, df * K.at(0, -0.124, 0.0005), "NO REFUNDS IN ANY LIFE", 0.0076, 0.22, Color(0.80, 0.62, 0.30))
	for e: Array in [[-0.145, 0.150], [0.145, 0.150], [-0.145, -0.150], [0.145, -0.150]]:
		K.screw(k, cd * K.at(e[0], e[1], 0.0056), 0.0052, float(e[0]) * 11.0 + float(e[1]) * 7.0)
	K.put(k, BODY, kp * K.at(0, 0.108, -0.0004), K.rr(iw - 0.03, 0.090, 0.004, 2), [[0.0, 0.0], [0.0, 0.0010], [0.0006, 0.0016]], K.STEEL, M, 0.25, {"bev": 0.0})      # (scuffed by shoes)
	# the control panel: its slope, its lip, two sticks, eight keys, two to start with
	var slope := atan2(0.976 - 0.918, 0.356 - 0.190)
	var cp := Transform3D(Basis(X, -(PI * 0.5 - slope)), Vector3(0, 0.9290, 0.2680))
	K.box(k, BODY, cp * Vector3(0, 0, -0.0110), Vector3(iw, 0.200, 0.018), 0.0, inner, P, 0.35, cp.basis)
	K.box(k, BODY, Vector3(0, 0.8800, 0.3500), Vector3(iw, 0.066, 0.018), 0.0, inner, P, 0.35, Basis(X, 0.10))
	K.box(k, BODY, Vector3(0, 0.80374, 0.28870), Vector3(iw, 0.016, 0.158), 0.0, inner, P, 0.25, Basis(X, -0.60))
	K.box(k, BODY, Vector3(0, 0.9850, 0.1380), Vector3(iw, 0.012, 0.118), 0.0, inner, P, 0.25, Basis(X, 0.681))      # (shut between it and the screen)
	var cs := cp * K.at(0, 0, -0.0016)
	K.put(k, BODY, cs * K.at(0, 0.002, -0.0006), K.rr(iw - 0.006, 0.176, 0.006, 3), [[0.0, 0.0], [0.0, 0.0010], [0.0006, 0.0014]], Color(0.32, 0.075, 0.105), P, 0.7, {"bev": 0.0})
	_flames(k, cs * K.at(0, -0.084, 0.0010), 0.600, 0.120, 13, [Color(0.78, 0.22, 0.10), Color(0.95, 0.50, 0.14)], 0.0007, 3.0)
	for i in 2:
		var s := -1.0 + 2.0 * i
		var j := cs * K.at(-0.215 + 0.290 * i, 0.000, 0.0012)
		K.turned(k, BODY, j, [[0.0290, -0.0004], [0.0285, 0.0016], [0.0265, 0.0022], [0.0100, 0.0030], [0.0085, 0.0080]], 24, K.BLACK, P, 0.6)
		K.turned(k, BODY, j, [[0.0056, 0.0030], [0.0052, 0.0560]], 8, K.STEEL, M, 0.85)
		var ball := []
		for a in 8:
			var g := PI * (a / 7.0) - PI * 0.5
			ball.append([maxf(cos(g) * 0.0190, 0.0), 0.0700 + sin(g) * 0.0190])
		K.turned(k, BODY, j, ball, 14, K.GOLD if i == 0 else K.EMBER, P, 0.95)
		for b in 4:
			var q := cs * K.at(-0.145 + 0.290 * i + (b % 2) * 0.050, 0.026 - 0.048 * (b / 2) + 0.008 * (b % 2), 0.0012)
			_button(k, q, 0.0155, [K.GOLD, Color(0.95, 0.93, 0.90), Color(0.58, 0.32, 0.80), K.EMBER][b], 2.0 + 0.11 * (b + 4 * i))
		_button(k, cs * K.at(-0.045 + 0.090 * i, 0.068, 0.0012), 0.0105, K.INK, 2.05 + 0.4 * i)
		K.words(k, BODY, cs * K.at(-0.045 + 0.090 * i, 0.0490, 0.0014), ["1 SINNER", "2 SINNERS"][i], 0.0060, 0.07, Color(1.0, 0.86, 0.60))
	# the screen, leaning back in its hood
	var tilt := atan2(0.140 - 0.046, 1.404 - 1.036)
	var sc := Transform3D(Basis(X, -tilt), Vector3(0, 1.2308, 0.0540))      # (its rim goes up into the hood)
	K.put(k, BODY, sc * K.at(0, 0, -0.0200), SW._rect(iw - 0.001, 0.4300), [[0.0, 0.0], [0.0, 0.0180], [0.0560, 0.0180], [0.0720, 0.0060]], inner, P, 0.55, {"bev": 0.0})
	K.screen(k, sc * K.at(0, 0, -0.0126), 0.4780, 0.2940, 5, 0.014, 0.03)
	K.words(k, BODY, sc * K.at(0, -0.1980, -0.0014), "FIND THE ONE WITH HORNS. OR BE THE ONE WITH HORNS.", 0.0084, 0.52, Color(0.95, 0.74, 0.36))
	for s: float in [-1.0, 1.0]:
		K.mark(k, BODY, sc * K.at(s * 0.2790, 0.150, -0.0019), 0.040, K.GOLD, K.EMBER, P, 0.6, 0.0008)
	# over it: the hood's underside with the voice behind it, then the sign
	var hd := K.face(Vector3(0, 1.4560, 0.1080), Vector3(0, -1.0, 0.20).normalized(), Z)
	K.box(k, BODY, hd * Vector3(0, -0.0060, -0.0090), Vector3(iw, 0.227, 0.016), 0.0, inner, P, 0.35, hd.basis)
	for s: float in [-1.0, 1.0]:
		K.put(k, BODY, hd * K.at(s * 0.170, 0.010, -0.0014), K.circle(0.0560, 20), [[0.0, 0.0], [0.0, 0.0012]], K.DARK_STEEL, K.H, 0.35, {"bev": 0.0, "metres": true})
		K.turned(k, BODY, hd * K.at(s * 0.170, 0.010, -0.0014), [[0.0610, 0.0], [0.0600, 0.0024], [0.0575, 0.0030], [0.0555, 0.0014]], 20, K.STEEL, M, 0.6)
	var lean := atan2(0.226 - 0.196, 1.690 - 1.500)
	var mq := Transform3D(Basis(X, -lean), Vector3(0, 1.5960, 0.2020))
	K.put(k, BODY, mq * K.at(0, -0.0010, -0.0220), SW._rect(iw - 0.001, 0.2120), [[0.0, 0.0], [0.0, 0.0180], [0.0010, 0.0190]], inner, P, 0.5, {"bev": 0.0})
	var mf := mq * K.at(0, 0, -0.0030)
	K.frame(k, BODY, mf, K.rr(iw - 0.004, 0.1960, 0.008, 3), 0.0260, 0.0044, 0.0040, K.GOLD, M, 0.7)
	K.pane(k, LIT, mf * K.at(0, 0, 0.0012), iw - 0.056, 0.1440, Color(0.34, 0.09, 0.42), 0.4, 0.12)
	_flames(k, mf * K.at(0, -0.0715, 0.0016), iw - 0.058, 0.075, 15, [Color(0.86, 0.20, 0.08), Color(1.0, 0.52, 0.14), Color(1.0, 0.80, 0.30)], 0.0006, 0.4, LIT, 0.16)
	K.words(k, LIT, mf * K.at(0.0030, 0.0110, 0.0040), "HIDE & SMITE", 0.0700, iw - 0.10, Color(0.30, 0.02, 0.05), 0.4, 0.05)
	K.words(k, LIT, mf * K.at(0, 0.0150, 0.0046), "HIDE & SMITE", 0.0700, iw - 0.10, Color(1.0, 0.90, 0.56), 0.4, 0.22)
	var around := []
	for i in 14:
		around.append(Vector2(-0.286 + i * 0.044, 0.0850))
	for i in 3:
		around.append(Vector2(0.2945, 0.0440 - i * 0.0440))
	for i in 14:
		around.append(Vector2(0.286 - i * 0.044, -0.0850))
	for i in 3:
		around.append(Vector2(-0.2945, -0.0440 + i * 0.0440))
	for i in around.size():
		var p: Vector2 = around[i]
		var bl := mf * K.at(p.x, p.y, 0.0042)
		K.turned(k, LIT, bl, [[0.0066, 0.0], [0.0060, 0.0036], [0.0036, 0.0062], [0.0, 0.0070]], 6, Color(1.0, 0.84, 0.46), 5.1, 0.05)
		_shift_u(k, LIT, 6 * 3 * 2 * 3, float(i))
	# behind: a door with a lock, louvers, a plate, the cord
	var b := K.face(Vector3(0, 0, -0.3770), -Z)
	K.put(k, BODY, b * K.at(0, 0.980, -0.0004), K.rr(0.520, 0.840, 0.008, 3), [[0.0, 0.0], [0.0, 0.0022], [0.0014, 0.0036]], inner.lightened(0.05), P, 0.3, {"bev": 0.0})
	K.louvers(k, b * K.at(0, 1.280, 0.0032), 0.360, 0.120, 9, inner.lightened(0.08), P, 0.3, 0.5, 0.0040)
	K.louvers(k, b * K.at(0, 0.660, 0.0032), 0.360, 0.080, 6, inner.lightened(0.08), P, 0.3, 0.5, 0.0040)
	K.turned(k, BODY, b * K.at(0, 1.150, 0.0030), [[0.0130, 0.0], [0.0130, 0.0030], [0.0115, 0.0044], [0.0060, 0.0044], [0.0054, 0.0036], [0.0, 0.0036]], 16, K.STEEL, M, 0.7)
	K.sticker(k, b * K.at(0.100, 0.960, 0.0040), 0.160, 0.090, 0.44)
	K.words(k, BODY, b * K.at(-0.110, 0.985, 0.0040), "HEREAFTER", 0.0200, 0.20, Color(0.70, 0.55, 0.28))
	K.words(k, BODY, b * K.at(-0.110, 0.955, 0.0040), "AMUSEMENTS", 0.0120, 0.20, Color(0.70, 0.55, 0.28))
	for e: Array in [[-0.235, 1.370], [0.235, 1.370], [-0.235, 0.590], [0.235, 0.590], [-0.235, 0.980], [0.235, 0.980]]:
		K.screw(k, b * K.at(e[0], e[1], 0.0032), 0.0054, float(e[0]) * 7.0 + float(e[1]) * 3.0)
	var in_ := b * K.at(-0.200, 0.300, -0.0004)
	K.put(k, BODY, in_, K.rr(0.080, 0.060, 0.004, 2), [[0.0, 0.0], [0.0, 0.0018], [0.0012, 0.0028]], K.DARK_STEEL, M, 0.4, {"bev": 0.0})
	K.inlet(k, in_ * K.at(0, 0, 0.0028))
	K.box(k, BODY, in_ * Vector3(0, 0, 0.0130), Vector3(0.028, 0.022, 0.020), 0.003, K.BLACK, P, 0.4)
	K.cable(k, [in_ * Vector3(0, -0.006, 0.0180), in_ * Vector3(0.004, -0.050, 0.0220), in_ * Vector3(0.030, -0.180, 0.0120), in_ * Vector3(0.070, -0.274, 0.0110), in_ * Vector3(0.150, -0.292, 0.0150), in_ * Vector3(0.240, -0.293, 0.0120)], 0.0042, K.BLACK, 7, 5)
	K.box(k, BODY, in_ * Vector3(0.252, -0.2880, 0.0120), Vector3(0.028, 0.022, 0.0180), 0.003, K.BLACK, P, 0.4)
	for s: float in [-1.0, 1.0]:
		K.put(k, BODY, b * K.at(s * 0.240, 0.090, -0.0004), K.rr(0.060, 0.050, 0.004, 2), [[0.0, 0.0], [0.0, 0.0030]], K.DARK_STEEL, M, 0.35, {"bev": 0.0})      # (plates where the wheels are)


# (a lamp's own place in the row: put on the last n corners of a bucket)
static func _shift_u(k: Dictionary, b: String, n: int, u: float) -> void:
	var bag := S.bag(k, b)
	for i in range(maxi(bag.u.size() - n, 0), bag.u.size()):
		if bag.w[i].y >= 5.0 and bag.w[i].y < 6.0 and bag.u[i].x == 0.0:
			bag.u[i] = Vector2(u + 0.001, 0.0)


# A button that breathes light: a collar and a dished cap.
static func _button(k: Dictionary, xf: Transform3D, r: float, col: Color, kind: float) -> void:
	K.turned(k, BODY, xf, [[r, -0.0004], [r * 0.98, 0.0030], [r * 0.88, 0.0042], [r * 0.80, 0.0036], [r * 0.78, 0.0012]], 14, K.BLACK, P, 0.7)
	K.turned(k, LIT, xf, [[r * 0.76, 0.0008], [r * 0.75, 0.0068], [r * 0.68, 0.0080], [r * 0.40, 0.0072], [0.0, 0.0068]], 12, col, kind, 0.03)


# A row of flames along a foot w wide: each tongue a leaning leaf, layer over layer, `lift` apart.
static func _flames(k: Dictionary, xf: Transform3D, w: float, h: float, n: int, cols: Array, lift: float, kind := 0.3, b := BODY, low := 0.6) -> void:
	for l in cols.size():
		var col: Color = cols[l]
		var tall := h * (1.0 - 0.30 * l)
		var pts := [Vector2(-w * 0.5, 0.0), Vector2(w * 0.5, 0.0)]
		var tops := []
		for i in n:
			var x0 := w * (float(i) / n - 0.5)
			var dx := w / n
			var up := tall * (0.62 + 0.38 * absf(sin(i * 2.4 + l * 1.7 + 0.6)))
			if i > 0:
				tops.append(Vector2(x0, tall * 0.16))
			tops.append(Vector2(x0 + dx * 0.10, up * 0.52))
			tops.append(Vector2(x0 + dx * 0.42, up * 0.82))
			tops.append(Vector2(x0 + dx * 0.86, up))
			tops.append(Vector2(x0 + dx * 0.72, up * 0.60))
			tops.append(Vector2(x0 + dx * 0.84, up * 0.30))
		tops.reverse()
		pts.append_array(tops)
		K.put(k, b, xf * K.at(0, 0, l * lift), K.poly(pts), [[0.0, 0.0], [0.0, lift * 0.9]], col, kind if b == LIT else P, low, {"bev": 0.0})


# What is painted on the sides: a fire along the foot, our mark over it in a big pale halo, a stripe.
static func _side_art(k: Dictionary, xf: Transform3D, s: float) -> void:
	var c := s * 0.075      # (the middle of the side; x along the face goes back on one side, forward on the other)
	_flames(k, xf * K.at(c, 0.045, -0.0002), 0.600, 0.500, 6, [Color(0.60, 0.11, 0.09), Color(0.90, 0.34, 0.11), Color(0.98, 0.68, 0.22)], 0.0010)
	K.mark(k, BODY, xf * K.at(s * 0.125, 1.180, -0.0002), 0.340, Color(0.98, 0.78, 0.34), Color(0.78, 0.16, 0.12), P, 0.6, 0.0014)
	K.words(k, BODY, xf * K.at(s * 0.095, 0.830, 0.0008), "HIDE &", 0.085, 0.42, Color(0.98, 0.86, 0.60))
	K.words(k, BODY, xf * K.at(s * 0.095, 0.720, 0.0032), "SMITE", 0.085, 0.42, Color(0.98, 0.86, 0.60))
