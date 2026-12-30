# The bashful closet: it stands alone; "hitting e opens to door reveal the clothing", "parted so half is on one side of the
# closet and half on the other", and it "lets out a little gasp or shriek and quickly draws all the hanging clothes together as if it feels
# exposed and embarrassed"). Its shape, and how it moves: the doors swing open on eight things parted four and four, with its spotted bloomers
# on a hook between them; a beat; a gasp, the doors flinch, and the clothes rush together over the lot, sway and settle. E again: the doors
# shut, and the clothes part behind them where nobody sees.
# How far along it is, is two numbers: "door" 0 shut .. 1 open, "drawn" 0 parted .. 1 together. Every time and angle is a first guess.
extends RefCounted

const K = preload("res://scripts/household_props_kit.gd")
const EK = preload("res://scripts/electronics_kit.gd")
const S = preload("res://scripts/finish2_b18.gd")

const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)

const W := 1.30          # its carcass; the cornice stands out a little
const D := 0.56
const H := 1.98
const BACK := -0.285     # the carcass's back
const RAIL := Vector3(0, 1.665, -0.005)
const INNER := W * 0.5 - 0.026
const FLOOR := 0.165     # its own floor, inside
const TOP := 1.845       # the ceiling, inside
const OPEN := 1.83       # how far a door swings (105 degrees)

const WOODS := Color(0.56, 0.365, 0.235)
const TRIM := Color(0.43, 0.265, 0.165)

const HANGS := ["robe", "sailor", "gown", "jacket", "cardigan", "dots", "coat", "gingham"]   # left to right
const APART := [-0.500, -0.424, -0.348, -0.272]                       # the left four's places on the rail; the right four mirror them
const TOGETHER := [-0.285, -0.205, -0.125, -0.045]
const LEAN := 0.42       # how far they are turned from edge-on (rad): their fronts toward the middle, or drawn over it

# opening: [doors open, he gasps, the clothes are off, they are there, still]; shutting: [doors shut, the clothes part, there]
const GASP := 1.02
const SNAP := 1.10
const HUG := 0.24
const TIME := [3.2, 1.05]


# ---------------------------------------------------------------- its shape

static func closet(k: Dictionary) -> void:
	var b := "body|soft"
	var w := K.WOOD
	var mid := BACK + D * 0.5
	# the carcass: sides, back, top and floor, each a board
	for s: float in [-1.0, 1.0]:
		K.board(k, b, Vector3(s * (W * 0.5 - 0.0125), 0.98, mid), Vector3(0.025, 1.76, D), 1, WOODS, w + 0.21 + s * 0.05, 0.004)
		# (a flat pilaster with a cap and a foot, as wide as the doors leave)
		K.board(k, b, Vector3(s * (W * 0.5 - 0.021), 0.985, BACK + D + 0.004), Vector3(0.042, 1.72, 0.022), 1, TRIM, w + 0.4, 0.004, 0.55)
	K.board(k, b, Vector3(0, 0.98, BACK + 0.006), Vector3(W - 0.05, 1.74, 0.012), 1, WOODS.darkened(0.12), w + 0.6, 0.0)
	K.board(k, b, Vector3(0, FLOOR - 0.0125, mid - 0.004), Vector3(W - 0.05, 0.025, D - 0.012), 0, WOODS, w + 0.33, 0.003)
	K.board(k, b, Vector3(0, TOP + 0.0125, mid - 0.004), Vector3(W - 0.05, 0.025, D - 0.012), 0, WOODS, w + 0.37, 0.003)
	# the lining: cream paper with a rose stripe, so that what hangs there stands out
	var line := []
	for y: float in [TOP, FLOOR]:
		line.append([Vector3(-INNER, y, BACK + 0.0135), Vector3(INNER, y, BACK + 0.0135)])
	K.skin(k, b, Transform3D(), line, Color(0.85, 0.60, 0.58), K.STRIPE + 0.4, {"swap": true, "pat": 0.075, "al": 0.05, "flip": false})
	# the foot: a plinth in two steps on bracket feet, and the cornice: the same the other way up
	var ring := EK.rr(W + 0.05, D + 0.045, 0.006, 2)
	var o := {"metres": true, "bev": 0.0}
	EK.rise(k, b, EK.at(0, 0.055, mid), ring, [[0.012, 0.0], [0.0, 0.004], [0.0, 0.050], [0.004, 0.056], [0.012, 0.064], [0.021, 0.078], [0.024, 0.088]], TRIM, w + 0.15, 0.5, o)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := Vector3(sx * (W * 0.5 - 0.045), 0.030, mid + sz * (D * 0.5 - 0.045))
			K.turn(k, b, EK.at(c.x, 0, c.z), [[0.026, 0.0], [0.034, 0.012], [0.044, 0.030], [0.044, 0.044], [0.036, 0.057]], 14, TRIM, w + 0.5, 0.55)
	EK.rise(k, b, EK.at(0, TOP + 0.022, mid), EK.rr(W + 0.13, D + 0.115, 0.008, 2), [[0.062, 0.0], [0.058, 0.012], [0.050, 0.020], [0.050, 0.034], [0.044, 0.046], [0.030, 0.060], [0.014, 0.070], [0.006, 0.074], [0.0, 0.080], [0.0, 0.098], [0.005, 0.104]], TRIM, w + 0.17, 0.5, o)
	# its crest: an arched board on the cornice with our mark carved on it
	var arch := []
	for i in 17:
		var a := PI * i / 16.0
		arch.append(Vector2(cos(a) * 0.30, 0.030 + 0.075 * sin(a)))
	arch.append(Vector2(-0.30, 0.0))
	arch.append(Vector2(0.30, 0.0))
	arch.reverse()
	EK.put(k, b, EK.at(0, TOP + 0.124, BACK + D + 0.010), EK.poly(arch), [[0.0, -0.022], [0.0, 0.0], [0.003, 0.003], [0.010, 0.003], [0.013, 0.0008]], TRIM, w + 0.18, 0.55, {"foot": true, "metres": true, "bev": 0.0})
	EK.mark(k, "body|case", EK.at(0, TOP + 0.174, BACK + D + 0.0112), 0.088, K.BRASS, K.BRASS, EK.M, 0.75, 0.004)
	# the rail in its two cups
	K.stick(k, b, Vector3(-INNER, RAIL.y, RAIL.z), Vector3(INNER, RAIL.y, RAIL.z), 0.0125, K.BRASS, K.WIRE + 0.2, {"al": 0.8, "n": 12, "ends": [0, 0]})
	for s: float in [-1.0, 1.0]:
		K.turn(k, b, Transform3D(Basis(Z, s * PI * 0.5), Vector3(s * INNER, RAIL.y, RAIL.z)), [[0.030, 0.0], [0.030, 0.004], [0.024, 0.008], [0.019, 0.010], [0.0175, 0.020], [0.0, 0.020]], 14, K.BRASS, K.WIRE + 0.3, 0.7)
	_bloomers(k)
	_below(k)
	_door(k, "doorL", -1.0)
	_door(k, "doorR", 1.0)
	for i in 8:
		var part := "g%d" % i
		EK.piv(k, part, hang(i, 0.0))
		K.garment(k, part + "|soft", Transform3D(), K.WARDROBE[HANGS[i]])


# What it would rather nobody saw: spotted bloomers with a frill, on a peg in the middle of the back.
static func _bloomers(k: Dictionary) -> void:
	var b := "body|soft"
	var z := BACK + 0.0135
	var col := Color(0.90, 0.42, 0.52)
	K.turn(k, b, Transform3D(Basis(X, PI * 0.5), Vector3(0, 1.36, z)), [[0.022, 0.0], [0.022, 0.006], [0.009, 0.010], [0.007, 0.040], [0.014, 0.046], [0.012, 0.054], [0.0, 0.056]], 10, WOODS, K.WOOD + 0.6, 0.6)
	var rows := []
	var cols := []
	for e: Array in [[1.360, 0.105, 0.020, 0.004], [1.335, 0.110, 0.022, 0.006], [1.330, 0.112, 0.024, 0.006], [1.27, 0.140, 0.040, 0.010], [1.20, 0.160, 0.048, 0.013], [1.14, 0.168, 0.046, 0.013]]:
		var line := []
		for i in 17:
			var x := lerpf(-1.0, 1.0, i / 16.0)
			line.append(Vector3(x * float(e[1]), float(e[0]) - 0.030 * x * x * (1.0 if float(e[0]) > 1.3 else 0.3), z + 0.004 + float(e[2]) * sqrt(maxf(1.0 - pow(x, 4.0), 0.0)) + float(e[3]) * sin(x * 13.0)))
		rows.append(line)
		cols.append(Color(0.97, 0.94, 0.90) if float(e[0]) > 1.332 else col)
	K.skin(k, b, Transform3D(), rows, col, K.DOTS + 0.35, {"pat": 0.040, "cols": cols})
	for s: float in [-1.0, 1.0]:      # (two legs, gathered at the knee over a frill)
		var leg := []
		var lc := []
		for e: Array in [[1.14, 0.0, 0.088, 0.046, 0.013], [1.07, 0.012, 0.086, 0.046, 0.012], [1.00, 0.020, 0.074, 0.038, 0.009], [0.972, 0.022, 0.056, 0.026, 0.005], [0.968, 0.022, 0.056, 0.026, 0.005], [0.935, 0.024, 0.084, 0.040, 0.014]]:
			var line := []
			for i in 11:
				var x := lerpf(-1.0, 1.0, i / 10.0)
				line.append(Vector3(s * (0.084 + float(e[1])) + x * float(e[2]), e[0], z + 0.004 + float(e[3]) * sqrt(maxf(1.0 - pow(x, 4.0), 0.0)) + float(e[4]) * sin(x * 9.0 + s)))
			leg.append(line)
			lc.append(col if float(e[0]) > 0.970 else Color(0.97, 0.94, 0.90))
		K.skin(k, b, Transform3D(), leg, col, K.DOTS + 0.35, {"pat": 0.040, "cols": lc})


# On its floor: two shoe boxes, a pair of boots, a folded blanket.
static func _below(k: Dictionary) -> void:
	var b := "body|soft"
	var y := FLOOR
	var z := BACK + 0.26
	for e: Array in [[-0.44, 0.0, 0.32, 0.115, 0.20, Color(0.33, 0.52, 0.60), 0.10], [-0.45, 0.123, 0.30, 0.105, 0.19, Color(0.86, 0.72, 0.42), -0.13]]:
		var bas := Basis(Y, e[6])
		var c := Vector3(e[0], y + float(e[1]) + float(e[3]) * 0.5, z)
		K.board(k, b, c - Vector3(0, 0.008, 0), Vector3(e[2], float(e[3]) - 0.018, e[4]), 0, e[5], K.CARD + 0.2, 0.002, 0.3, bas)
		K.board(k, b, c + Vector3(0, float(e[3]) * 0.5 - 0.015, 0), Vector3(float(e[2]) + 0.008, 0.032, float(e[4]) + 0.008), 0, (e[5] as Color).darkened(0.18), K.CARD + 0.3, 0.002, 0.3, bas)
		EK.flat(k, b, Transform3D(bas, c) * EK.at(0.06, -0.012, float(e[4]) * 0.5 + 0.0006), 0.085, 0.045, Color(0.95, 0.94, 0.90), K.CARD + 0.4, 0.3)
	for s: float in [-1.0, 1.0]:      # (boots, one a little out of line)
		var xf := Transform3D(Basis(Y, 0.10 * s + 0.06), Vector3(0.355 + s * 0.052, y, z - 0.01 + s * 0.012))
		var col := Color(0.30, 0.17, 0.12)
		var up := []
		var size := []
		for e: Array in [[0.012, 0.030, 0.043, 0.104], [0.045, 0.028, 0.041, 0.098], [0.075, 0.004, 0.038, 0.070], [0.105, -0.022, 0.036, 0.046], [0.17, -0.028, 0.038, 0.045], [0.235, -0.030, 0.043, 0.050]]:
			var line := []
			for p: Vector2 in K.ring(1.0, 10):
				var fr := 1.0 if p.y < 0.0 else 0.94
				line.append(Vector3(p.x * float(e[2]) * (1.0 - 0.18 * maxf(p.y, 0.0)), e[0], float(e[1]) - p.y * float(e[3]) * fr * -1.0))
			up.append(line)
		K.skin(k, b, xf, up, col, K.CARD + 0.6, {"closed": true, "flip": true, "al": 0.3})
		var sole := []
		for p: Vector2 in K.ring(1.0, 10):
			sole.append(Vector2(p.x * 0.046 * (1.0 - 0.18 * maxf(p.y, 0.0)), p.y * 0.108))
		EK.rise(k, b, xf * EK.at(0, 0, 0.030) * Transform3D(Basis(Y, PI), Vector3.ZERO), EK.poly(sole), [[0.0, 0.0], [0.0, 0.013]], Color(0.12, 0.09, 0.08), K.CARD + 0.7, 0.2)
		EK.rise(k, b, xf * EK.at(0, 0.232, -0.030), EK.circle(0.041, 14), [[0.0, 0.0], [0.0, 0.0008]], Color(0.06, 0.04, 0.035), K.CARD + 0.5, 0.0)
	K.folded(k, b, EK.at(0.03, y, z), 0.34, 0.24, 0.030, 3, Color(0.40, 0.55, 0.45), K.KNIT + 0.3, {"al": 0.6})


# One door, its hinge at the part's origin: a frame of stiles and rails round two raised panels, a knob, three hinges; inside it, a mirror
# or a tie rail.
static func _door(k: Dictionary, part: String, s: float) -> void:
	var b := part + "|soft"
	var wide := W * 0.5 - 0.044
	var y0 := 0.150
	var y1 := TOP + 0.012
	var h := y1 - y0
	EK.piv(k, part, place(s, 0.0))
	var t := 0.024
	var x := func(u: float) -> float: return -s * u      # (from the hinge toward the middle)
	var yc := (y0 + y1) * 0.5
	var w := K.WOOD
	for e: Array in [[0.040, 0.0], [wide - 0.041, 0.1]]:
		K.board(k, b, Vector3(x.call(e[0]), yc, t * 0.5), Vector3(0.078, h, t), 1, WOODS, w + 0.24 + float(e[1]), 0.004, 0.55)
	for e: Array in [[y1 - 0.045, 0.090], [0.700, 0.080], [y0 + 0.055, 0.110]]:
		K.board(k, b, Vector3(x.call(wide * 0.5), e[0], t * 0.5 - 0.0005), Vector3(wide - 0.150, e[1], t - 0.001), 0, WOODS, w + 0.27, 0.004, 0.55)
	for e: Array in [[0.740, y1 - 0.090], [y0 + 0.110, 0.660]]:      # (raised panels, front and back)
		var c := (float(e[0]) + float(e[1])) * 0.5
		var ph := float(e[1]) - float(e[0]) + 0.012
		for f: float in [1.0, -1.0]:
			EK.put(k, b, EK.face(Vector3(x.call(wide * 0.5), c, t * 0.5 + f * 0.0015), Z * f), EK.rr(wide - 0.146, ph, 0.001, 1), [[0.0, 0.0], [0.0, 0.0015], [0.032, 0.0065], [0.036, 0.0095], [0.040, 0.0100]], WOODS.lightened(0.05), w + 0.31 + f * 0.02, 0.55, {"metres": true, "bev": 0.0})
	# the meeting edge: a slip of molding on the right one that covers the gap
	if s > 0.0:
		K.board(k, b, Vector3(x.call(wide - 0.002), yc, t + 0.004), Vector3(0.022, h - 0.02, 0.008), 1, TRIM, w + 0.45, 0.003, 0.6)
	var kn := Transform3D(Basis(X, PI * 0.5), Vector3(x.call(wide - 0.041), 0.965, t))
	K.turn(k, b, kn, [[0.024, -0.001], [0.024, 0.003], [0.019, 0.005], [0.008, 0.007], [0.007, 0.020], [0.014, 0.026], [0.021, 0.034], [0.021, 0.041], [0.014, 0.047], [0.0, 0.049]], 16, K.BRASS, K.WIRE + 0.15, 0.85)
	EK.put(k, b, EK.at(x.call(wide - 0.041), 0.895, t), EK.poly(EK.oval(0.010, 0.019, 14)), [[0.0, 0.0], [0.002, 0.0022]], K.BRASS, K.WIRE + 0.2, 0.7, {"bev": 0.0})
	EK.flat(k, b, EK.at(x.call(wide - 0.041), 0.895, t + 0.0026), 0.003, 0.014, Color(0.05, 0.04, 0.03), K.WIRE + 0.2, 0.0)
	for y: float in [0.33, 0.98, 1.63]:
		K.stick(k, b, Vector3(0, y - 0.040, t + 0.002), Vector3(0, y + 0.040, t + 0.002), 0.0065, K.BRASS, K.WIRE + 0.25, {"al": 0.7, "n": 8})
	if s < 0.0:      # (a mirror in a narrow frame)
		var m := EK.face(Vector3(x.call(wide * 0.5), 1.27, -0.0088), -Z)
		EK.frame(k, b, m, EK.rr(0.27, 0.78, 0.03, 4), 0.020, 0.012, 0.007, TRIM, w + 0.5, 0.5)
		EK.put(k, part + "|case", m, EK.rr(0.236, 0.746, 0.016, 4), [[0.0, 0.0], [0.0, 0.005]], Color(0.83, 0.87, 0.90), EK.M, 1.0, {"bev": 0.0})
	else:            # (a rail with two ties and a belt)
		var zb := -0.030
		K.stick(k, b, Vector3(x.call(0.16), 1.52, zb), Vector3(x.call(wide - 0.16), 1.52, zb), 0.006, K.BRASS, K.WIRE + 0.3, {"al": 0.8, "n": 8})
		for u: float in [0.17, wide - 0.17]:
			K.stick(k, b, Vector3(x.call(u), 1.52, zb), Vector3(x.call(u), 1.52, 0.0), 0.005, K.BRASS, K.WIRE + 0.3, {"al": 0.7, "n": 6, "ends": [1, 0]})
		for e: Array in [[0.225, Color(0.72, 0.17, 0.20), K.STRIPE + 0.3, 0.026, 0.47], [0.300, Color(0.16, 0.30, 0.46), K.DOTS + 0.6, 0.018, 0.42], [0.375, Color(0.86, 0.68, 0.30), K.WEAVE + 0.3, 0.02, 0.50]]:
			var cx: float = x.call(e[0])
			for f: float in [-1.0, 1.0]:      # (both ends of it, over the rail)
				var rows := []
				var l: float = float(e[4]) * (1.0 if f < 0.0 else 0.80)
				for q: Array in [[0.0, 0.014], [0.03, 0.014], [0.35, 0.020], [0.88, 0.031], [1.0, 0.002]]:
					var zz := zb + f * (0.0075 + 0.002 * float(q[0]))
					rows.append([Vector3(cx - float(q[1]), 1.5275 - l * float(q[0]), zz), Vector3(cx + float(q[1]), 1.5275 - l * float(q[0]), zz)])
				K.skin(k, b, Transform3D(), rows, e[1], e[2], {"pat": e[3], "flip": f < 0.0})


# ---------------------------------------------------------------- how it moves

static func place(s: float, open: float) -> Transform3D:
	return Transform3D(Basis(Y, s * OPEN * open), Vector3(s * (W * 0.5 - 0.043), 0, BACK + D + 0.001))


# Thing i on the rail, `drawn` 0 where it hangs parted .. 1 together (past 1: thrown a little too far); swing: about the rail's own way and round.
static func hang(i: int, drawn: float, swing := 0.0, twist := 0.0) -> Transform3D:
	var left := i < 4
	var j := i if left else 7 - i
	var s := 1.0 if left else -1.0
	var x := s * lerpf(APART[j], TOGETHER[j], drawn)
	var yaw := s * lerpf(PI * 0.5 - LEAN, PI * 0.5 + LEAN * 0.95, clampf(drawn, 0.0, 1.0)) + twist
	return Transform3D(Basis(Z, swing) * Basis(Y, yaw), Vector3(x, RAIL.y, RAIL.z))


static func now(acts: Dictionary) -> Array:
	return (acts["Body"] as Node3D).get_meta("closet", [0.0, 0.0])


static func _set_to(acts: Dictionary, door: float, flinch: float, drawn: float, since: float) -> void:
	(acts["Body"] as Node3D).set_meta("closet", [door, drawn])
	for p: String in ["doorL", "doorR"]:
		var n: Node3D = acts[p]
		n.transform = n.get_meta("rest") if door == 0.0 else place(-1.0 if p == "doorL" else 1.0, door - flinch)
	for i in 8:
		var n: Node3D = acts["g%d" % i]
		if drawn == 0.0 and since < 0.0:
			n.transform = n.get_meta("rest")
			continue
		var sw := 0.0
		var tw := 0.0
		var dx := 0.0
		if since >= 0.0:
			# (thrown toward the middle and swinging out of it, each a little behind the one before; then it shudders)
			var s := 1.0 if i < 4 else -1.0
			var j := i if i < 4 else 7 - i
			var t := maxf(since - 0.02 * (3 - j), 0.0)
			var rush := sin(clampf(t / HUG, 0.0, 1.0) * PI)
			var after := maxf(t - HUG * 0.7, 0.0)
			sw = -s * 0.30 * rush + s * 0.21 * exp(-2.6 * after) * sin(after * 9.5 + j * 0.25) * smoothstep(0.0, 0.1, after)
			tw = 0.16 * exp(-2.2 * after) * sin(after * 7.0 + i * 1.3) * smoothstep(0.0, 0.15, after)
			var shy := smoothstep(0.42, 0.50, since) * (1.0 - smoothstep(0.80, 1.05, since))
			dx = 0.005 * shy * sin(since * 88.0 + j)
		n.transform = hang(i, drawn, sw, tw)
		n.position.x += dx


static func sounds(opening: bool) -> Array:
	if opening:
		return [[0.0, "n_creak", -13.0], [GASP, "h_gasp", -5.0], [SNAP + 0.03, "h_hangers", -9.0]]
	return [[0.01, "closet_groans", -9.0], [0.40, "n_shut", -9.0], [0.56, "h_hangers", -20.0]]


# t seconds after E, from where it was (from: now()); exactly there at the end.
static func go(acts: Dictionary, opening: bool, t: float, from: Array) -> void:
	if t >= float(TIME[0 if opening else 1]):
		_set_to(acts, 1.0 if opening else 0.0, 0.0, 1.0 if opening else 0.0, -1.0)
	elif opening:
		var u := clampf(t / 0.62, 0.0, 1.0)
		var door := lerpf(from[0], 1.0, 1.0 - pow(1.0 - u, 2.2))
		var g := clampf((t - GASP) / 0.42, 0.0, 1.0)      # (they flinch: halfway to shut again, and back)
		var x := clampf((t - SNAP) / HUG, 0.0, 1.0)
		var drawn := lerpf(from[1], 1.0, x * x * (3.0 - 2.0 * x))
		var fade := 1.0 - smoothstep(2.7, 3.2, t)
		_set_to(acts, door, 0.20 * sin(g * PI) * (1.0 - g * 0.4), drawn, (t - SNAP) if t > SNAP and fade > 0.0 else -1.0)
		if fade < 1.0:      # (the last of the sway dies away, so that it ends where it stays)
			for i in 8:
				var n: Node3D = acts["g%d" % i]
				n.transform = hang(i, 1.0).interpolate_with(n.transform, fade)
	else:
		var u := clampf(t / 0.44, 0.0, 1.0)
		var x := clampf((t - 0.50) / 0.45, 0.0, 1.0)
		_set_to(acts, lerpf(from[0], 0.0, u * u), 0.0, lerpf(from[1], 0.0, x * x * (3.0 - 2.0 * x)), -1.0)
