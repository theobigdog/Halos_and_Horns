# The band's older instruments (Ted, Dec 20: "How would you feel about adding bag-pipes to the instruments, as well as
# one or two 'older' instruments like a lute or harpsichord or something?"): bagpipes, a lute lying on a cushion and a
# wing-shaped harpsichord with its lid up. Built with band.gd's kit into its buckets ("part|material"); what they
# play is in band_music.gd, their recordings in assets/band.
#
# Moving parts (band.gd ANIMS): the pipes' bag is squeezed and lets go, the drones and the chanter riding on it; the
# lute rocks on its round back in the cushion, its strings (three pairs of courses) shivering in turn; the
# harpsichord's keys go down and their jacks hop up behind the jack rail.
extends RefCounted

const B = preload("res://scripts/band.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")

const BLACKWOOD := Color(0.17, 0.09, 0.065)
const BONE := Color(0.93, 0.89, 0.78)
const CRIMSON := Color(0.6, 0.05, 0.09)
const GOLD := Color(0.93, 0.7, 0.22)
const INK := Color(0.06, 0.05, 0.07)


# ---------------------------------------------------------------- the bagpipes

# The bag lies along x, its neck to the front (+x); the drones stand up out of its back and lean over the tail.
const BAG_L := 0.5
const BAG_X := -0.27                                   # its tail
# along the bag (0 tail .. 1 neck): [where, half height, half thickness, height of its middle]
const BAG := [[0.0, 0.012, 0.01, 0.103], [0.03, 0.05, 0.042, 0.101], [0.1, 0.088, 0.078, 0.1], [0.22, 0.12, 0.108, 0.107],
		[0.38, 0.136, 0.124, 0.12], [0.54, 0.131, 0.12, 0.13], [0.7, 0.106, 0.096, 0.146], [0.84, 0.07, 0.064, 0.163],
		[0.94, 0.042, 0.04, 0.175], [1.0, 0.032, 0.032, 0.181]]
# our own tartan: [colour, how wide], thread by thread, the same both ways
const SETT := [[CRIMSON, 3.0], [CRIMSON, 3.0], [INK, 2.2], [CRIMSON, 1.1], [GOLD, 0.55], [CRIMSON, 1.1], [INK, 2.2], [Color(0.2, 0.08, 0.3), 2.4]]


static func _bag_at(u: float) -> Vector3:              # (half height, half thickness, middle) at u
	var i := 0
	while i < BAG.size() - 2 and u > float(BAG[i + 1][0]):
		i += 1
	var ks := []
	for j in range(i - 1, i + 3):
		var e: Array = BAG[clampi(j, 0, BAG.size() - 1)]
		ks.append([float(e[0]), Vector3(e[1], e[2], e[3])])
	var u0: float = ks[1][0]
	var u1: float = ks[2][0]
	# (Hermite, each knot's slope from its neighbours)
	var m0: Vector3 = ((ks[2][1] as Vector3) - (ks[0][1] as Vector3)) / (u1 - float(ks[0][0]))
	var m1: Vector3 = ((ks[3][1] as Vector3) - (ks[1][1] as Vector3)) / (float(ks[3][0]) - u0)
	var t := clampf((u - u0) / (u1 - u0), 0.0, 1.0)
	var span := u1 - u0
	return (ks[1][1] as Vector3) * (2 * t * t * t - 3 * t * t + 1) + m0 * span * (t * t * t - 2 * t * t + t) \
			+ (ks[2][1] as Vector3) * (3 * t * t - 2 * t * t * t) + m1 * span * (t * t * t - t * t)


static func _bag_point(u: float, a: float) -> Vector3:
	var r := _bag_at(u)
	var up := sin(a)
	# (it sits on its own weight: the underside is flatter than the back)
	var y := r.z + r.x * (up if up > 0.0 else -pow(-up, 0.75) * 0.88)
	return Vector3(BAG_X + BAG_L * u, y, cos(a) * r.y)


# The threads over `n` repeats: [[0..1 from, to, colour], ...]
static func _threads(n: int) -> Array:
	var all := 0.0
	for s: Array in SETT:
		all += float(s[1])
	var out := []
	var at := 0.0
	for r in n:
		for s: Array in SETT:
			var w := float(s[1]) / (all * n)
			out.append([at, at + w, s[0]])
			at += w
	out[out.size() - 1][1] = 1.0
	return out


static func g_bagpipes(k: Dictionary) -> void:
	var cloth := B._s(k, "bag|cloth")
	var along := _threads(4)
	var around := _threads(4)
	for i in along.size():
		var u0: float = along[i][0]
		var u1: float = along[i][1]
		var um := (u0 + u1) * 0.5
		var mid := Vector3(BAG_X + BAG_L * um, _bag_at(um).z, 0.0)
		for j in around.size():
			var a0 := TAU * float(around[j][0])
			var a1 := TAU * float(around[(j + 1) % around.size()][0])   # (the last thread ends exactly where the first starts)
			var col := (along[i][2] as Color).lerp(around[j][2], 0.5)
			var p := _bag_point(u0, a0)
			var r := _bag_point(u1, a1)
			CP._quad(cloth, p, _bag_point(u1, a0), r, _bag_point(u0, a1), col, (p + r) * 0.5 - mid)
	for e: float in [0.0, 1.0]:                        # (closed at the tail and the neck)
		P.grp(cloth)
		var c := Vector3(BAG_X + BAG_L * e, _bag_at(e).z, 0.0)
		for j in around.size():
			var a1 := TAU * float(around[(j + 1) % around.size()][0])
			CP._tri(cloth, c, _bag_point(e, TAU * float(around[j][0])), _bag_point(e, a1), CRIMSON, B.X * (e * 2.0 - 1.0))
	P.grp0(cloth)
	var seam := []                                     # (gold piping along its back)
	for i in 25:
		seam.append(_bag_point(0.02 + 0.95 * i / 24.0, PI * 0.5) + Vector3(0, 0.002, 0))
	P.tube(B._s(k, "bag|matte"), seam, 0.0045, GOLD, 6)
	B._hinge(k, "bag", Vector3(-0.03, 0.0, 0.0))

	# the drones: two tenors and the bass between them, each out of its own stock in the bag's back
	var ties := []
	for d: Array in [[0.3, 0.05, 0.62, Vector3(-0.3, 1.0, 0.26)], [0.42, 0.0, 0.8, Vector3(-0.21, 1.0, 0.0)], [0.54, -0.05, 0.6, Vector3(-0.12, 1.0, -0.26)]]:
		var u: float = d[0]
		var r := _bag_at(u)
		var foot := Vector3(BAG_X + BAG_L * u, r.z + r.x * 0.86, float(d[1]))
		var dir: Vector3 = (d[3] as Vector3).normalized()
		_drone(k, foot, dir, d[2], float(d[1]) == 0.0)
		ties.append([foot, dir])
	# silk cords swagged from drone to drone, a tassel at each end
	var cord := B._s(k, "drones|matte")
	for level: float in [0.36, 0.47]:
		var c := CRIMSON if level < 0.4 else GOLD
		for j in 2:
			var a: Vector3 = ties[j][0] + ties[j][1] * level
			var b: Vector3 = ties[j + 1][0] + ties[j + 1][1] * level
			var pts := []
			for i in 11:
				var t := i / 10.0
				pts.append(a.lerp(b, t) + Vector3(0.012, -0.075 * sin(PI * t), 0.0))
			P.tube(cord, pts, 0.0042, c, 6)
		for j in 3:                                    # (a turn of cord round the pipe where it is tied)
			B._turn(cord, [[0.0, 0.0, c], [0.0185, 0.0], [0.0215, 0.005], [0.0185, 0.012], [0.0, 0.012]], ties[j][0] + ties[j][1] * (level - 0.006), ties[j][1], 12)
	for j: int in [0, 2]:
		var side := 1.0 if j == 0 else -1.0
		var from: Vector3 = ties[j][0] + ties[j][1] * 0.36 + Vector3(0.012, 0.0, 0.012 * side)
		var drop := from + Vector3(0.02, -0.085, 0.016 * side)
		P.tube(cord, [from, from.lerp(drop, 0.5) + Vector3(0.008, 0.012, 0.004 * side), drop], 0.0035, CRIMSON, 6)
		_tassel(cord, drop, 0.06)
	# the blowpipe, up and forward from the neck's back
	var rb := _bag_at(0.74)
	_blowpipe(k, Vector3(BAG_X + BAG_L * 0.74, rb.z + rb.x * 0.84, 0.0), Vector3(0.5, 1.0, 0.18).normalized())
	B._hinge(k, "drones", Vector3(-0.06, 0.2, 0.0))
	_chanter(k)
	k["@notes"] = Vector3(-0.2, 0.82, 0.0)


# The chanter, out of the neck and down to the ground in front.
static func _chanter(k: Dictionary) -> void:
	var wood := B._s(k, "chanter|varnish")
	var bone := B._s(k, "chanter|paint")
	var d := BLACKWOOD.lightened(0.05)
	var cf := Vector3(BAG_X + BAG_L * 0.95, _bag_at(0.95).z, 0.0)
	var knee := cf + Vector3(0.07, 0.0, 0.0)
	var foot := Vector3(0.405, 0.02, 0.0)
	var dir := (foot - knee).normalized()
	var l := knee.distance_to(foot)
	B._turn(wood, [[0.0, 0.0, d], [0.024, 0.0], [0.024, 0.032], [0.0, 0.032]], cf, B.X, 16)      # its stock, tied into the neck
	B._turn(bone, [[0.0, 0.03, BONE], [0.031, 0.03], [0.0335, 0.036], [0.031, 0.043], [0.0, 0.043]], cf, B.X, 16)
	P.tube(wood, [cf + B.X * 0.035, cf + Vector3(0.056, -0.001, 0.0), knee + Vector3(0.0, -0.006, 0.0) + dir * 0.006, knee + dir * 0.034], 0.0165, d, 14)
	B._turn(wood, [[0.0, 0.028, d], [0.0205, 0.028], [0.0215, 0.036], [0.0135, 0.044], [0.0115, 0.06], [0.013, l * 0.55], [0.0165, l - 0.02], [0.0, l - 0.02]], knee, dir, 16)
	B._turn(bone, [[0.0, l - 0.023, BONE], [0.0265, l - 0.023], [0.0285, l - 0.016], [0.0265, l - 0.008], [0.013, l - 0.006], [0.011, l - 0.012, B.EBONY], [0.0, l - 0.012]], knee, dir, 18)
	var front := (B.Y - dir * dir.y).normalized()      # (the finger holes, on its upper side)
	for i in 8:
		var t := lerpf(0.082, l - 0.045, i / 7.0)
		var r := lerpf(0.0115, 0.0155, clampf((t - 0.06) / (l - 0.08), 0.0, 1.0))
		B._turn(wood, [[0.0056, -0.004, d.lightened(0.16)], [0.0054, 0.001], [0.0042, 0.0014], [0.0037, 0.0006, B.EBONY.darkened(0.6)], [0.0, 0.0006]], knee + dir * t + front * r, front, 10)
	B._hinge(k, "chanter", cf)


# A drone `l` tall out of the bag at `foot`: the stock, the lower joint, one top joint (the bass has two), bone at
# every joint and round the bell. The combed lines are turned in.
static func _drone(k: Dictionary, foot: Vector3, dir: Vector3, l: float, bass: bool) -> void:
	var wood := B._s(k, "drones|varnish")
	var bone := B._s(k, "drones|paint")
	var pin := B._s(k, "drones|silver")
	var d := BLACKWOOD
	B._turn(wood, [[0.0, -0.035, d], [0.0185, -0.035], [0.02, 0.05], [0.0, 0.05]], foot, dir, 16)
	B._turn(bone, [[0.0, 0.047, BONE], [0.0225, 0.047], [0.0245, 0.053], [0.0235, 0.063], [0.0165, 0.068], [0.0, 0.068]], foot, dir, 16)
	var joints := [[0.066, 0.31], [0.345, l]] if not bass else [[0.066, 0.29], [0.325, 0.55], [0.585, l]]
	for j in joints.size():
		var a: float = joints[j][0]
		var b: float = joints[j][1]
		var last := j == joints.size() - 1
		var prof := [[0.0, a, d], [0.0125, a], [0.0135, a + 0.012]]
		for c in 5:                                    # (beads: little waves on the long joint)
			var y := lerpf(a + 0.03, a + 0.075, c / 4.0)
			prof.append_array([[0.013, y - 0.0045], [0.0156, y], [0.013, y + 0.0045]])
		if last:
			prof.append_array([[0.0125, b - 0.12], [0.0145, b - 0.09], [0.0235, b - 0.055], [0.0265, b - 0.035], [0.025, b - 0.014], [0.0, b - 0.014]])
		else:
			prof.append_array([[0.014, b - 0.05], [0.0175, b - 0.03], [0.0175, b], [0.0, b]])
		B._turn(wood, prof, foot, dir, 14)
		if last:                                       # the bell's ring, a dark bore down the middle
			B._turn(bone, [[0.0, b - 0.018, BONE], [0.0285, b - 0.018], [0.03, b - 0.01], [0.0265, b], [0.0125, b], [0.011, b - 0.008, B.EBONY], [0.0, b - 0.008]], foot, dir, 16)
		else:                                          # the bone cap, and the pin the next joint slides on
			B._turn(bone, [[0.0, b - 0.003, BONE], [0.0195, b - 0.003], [0.021, b + 0.004], [0.0195, b + 0.011], [0.0, b + 0.012]], foot, dir, 16)
			B._turn(pin, [[0.0, b + 0.008, B.SILVER], [0.0095, b + 0.008], [0.0095, b + 0.04], [0.0, b + 0.04]], foot, dir, 12)


static func _blowpipe(k: Dictionary, foot: Vector3, dir: Vector3) -> void:
	var wood := B._s(k, "drones|varnish")
	var bone := B._s(k, "drones|paint")
	var d := BLACKWOOD
	B._turn(wood, [[0.0, -0.035, d], [0.018, -0.035], [0.0195, 0.04], [0.0, 0.04]], foot, dir, 16)
	B._turn(bone, [[0.0, 0.037, BONE], [0.0215, 0.037], [0.0235, 0.043], [0.022, 0.052], [0.0155, 0.056], [0.0, 0.056]], foot, dir, 16)
	B._turn(wood, [[0.0, 0.054, d], [0.0135, 0.054], [0.015, 0.075], [0.0125, 0.1], [0.012, 0.19], [0.0145, 0.205], [0.0145, 0.215], [0.0, 0.215]], foot, dir, 14)
	B._turn(bone, [[0.0, 0.212, BONE], [0.0165, 0.212], [0.018, 0.219], [0.0155, 0.227], [0.0085, 0.235], [0.0065, 0.262], [0.0085, 0.288], [0.0075, 0.296], [0.004, 0.297], [0.0032, 0.29, B.EBONY], [0.0, 0.29]], foot, dir, 14)


static func _tassel(st: SurfaceTool, top: Vector3, l: float) -> void:
	P.lathe(st, [[0.0, -l, CRIMSON.darkened(0.3)], [0.0125, -l, CRIMSON], [0.0105, -l * 0.45], [0.0065, -l * 0.27, GOLD], [0.0095, -l * 0.2], [0.0095, -l * 0.08], [0.004, 0.003], [0.0, 0.004]], top, 12)


# ---------------------------------------------------------------- the lute

# Standing, as band.gd's guitar: the bottom of its body at y = 0, its belly facing +z at z = 0, its round back behind.
const LUTE_W := [[0.0, 0.0], [0.004, 0.034], [0.014, 0.063], [0.036, 0.097], [0.07, 0.127], [0.112, 0.149], [0.16, 0.16], [0.21, 0.1585],
		[0.26, 0.1465], [0.31, 0.126], [0.355, 0.101], [0.4, 0.074], [0.44, 0.051], [0.47, 0.034]]   # [y, half width]
# (the same with a point between every two, on the curve)
static func _lute_outline() -> Array:
	var out := []
	for i in LUTE_W.size() - 1:
		var p := []
		for j in range(i - 1, i + 3):
			var e: Array = LUTE_W[clampi(j, 0, LUTE_W.size() - 1)]
			p.append(Vector2(e[0], e[1]))
		if i == 0:
			p[0] = Vector2(0.004, -0.034)              # (round the bottom from the other side)
		out.append(LUTE_W[i])
		if i > 0:
			var m: Vector2 = ((p[1] as Vector2) + p[2]) * 0.5625 - ((p[0] as Vector2) + p[3]) * 0.0625
			out.append([m.x, m.y])
	out.append(LUTE_W[LUTE_W.size() - 1])
	return out


const YEW := Color(0.72, 0.42, 0.17)
const YEW_D := Color(0.5, 0.24, 0.09)
const BELLY := Color(0.9, 0.71, 0.42)
const LUTE_NUT := 0.69
const LUTE_SADDLE := 0.088


static func g_lute(k: Dictionary) -> void:
	_lute_body(k)
	_lute_neck(k)
	var dark := B._s(k, "lute|paint")
	var top := 0.0035
	# the strings: a single top one and five pairs, each to its own peg
	for i in 11:
		var course := (i + 1) / 2                      # (0: the single, on the right as it faces you)
		var twin := 0.0 if i == 0 else (-0.5 if i % 2 == 1 else 0.5)
		var xs := (2.5 - course) * 0.0195 + twin * 0.0048
		var xn := (2.5 - course) * 0.0088 + twin * 0.0032
		var r := 0.0008 + 0.00012 * course
		var col := BONE.darkened(0.05) if course < 4 else B.BRASS_D.lightened(0.15)
		CP._tube(B._s(k, "course%d|matte" % (1 + course / 2)), [Vector3(xs, LUTE_SADDLE, top + 0.0092), Vector3(xn, LUTE_NUT + 0.002, 0.0096), _peg_at(i) + Vector3(xn * 0.5, 0.0, 0.0)], [r, r, r], col, 4)
	for c in 3:
		B._hinge(k, "course%d" % (c + 1), Vector3(0, 0.35, top + 0.009))
	# the bridge they are tied to, a curl at each end of it
	P.sb(dark, Vector3(0, LUTE_SADDLE - 0.004, top + 0.004), Vector3(0.125, 0.014, 0.009), 0.0035, YEW_D.darkened(0.45), Basis(), 2)
	for sx: float in [-1.0, 1.0]:
		B._turn(dark, [[0.0075, -0.001, YEW_D.darkened(0.45)], [0.007, 0.0028], [0.0, 0.0034]], Vector3(sx * 0.066, LUTE_SADDLE - 0.002, top), B.Z, 10)
	B._hinge(k, "lute", Vector3(0, 0.2, 0.0))
	k["@notes"] = Vector3(0.0, 0.292, 0.05)


static func _lute_body(k: Dictionary) -> void:
	var wood := B._s(k, "lute|varnish")
	var dark := B._s(k, "lute|paint")
	var shape := _lute_outline()
	# the back: eleven ribs of yew, dark and light by turns
	var ribs := 11
	var rim := 0.001                                   # (let into the belly's thickness)
	for i in ribs:
		P.grp(wood)
		var col := YEW if i % 2 == 0 else YEW_D
		for h in 2:
			var a0 := PI * (i + h * 0.5) / ribs
			var a1 := PI * (i + h * 0.5 + 0.5) / ribs
			for j in shape.size() - 1:
				var y0: float = shape[j][0]
				var y1: float = shape[j + 1][0]
				var w0: float = shape[j][1]
				var w1: float = shape[j + 1][1]
				var p := Vector3(-cos(a0) * w0, y0, rim - sin(a0) * w0 * 0.96)
				var q := Vector3(-cos(a1) * w0, y0, rim - sin(a1) * w0 * 0.96)
				var r := Vector3(-cos(a1) * w1, y1, rim - sin(a1) * w1 * 0.96)
				var s := Vector3(-cos(a0) * w1, y1, rim - sin(a0) * w1 * 0.96)
				var out := (p + r) * 0.5 - Vector3(0.0, 0.2, 0.05)
				if j == 0:
					CP._tri(wood, p, r, s, col, out)
				else:
					CP._quad(wood, p, q, r, s, col, out)
	# the belly: a thin spruce board, a hair wider than the back
	var edge := []
	for j in shape.size():
		edge.append(Vector2(float(shape[j][1]) + (0.0015 if j > 0 else 0.0), float(shape[j][0]) - (0.0015 if j == 0 else 0.0)))
	var top := 0.0035
	var last := edge.size() - 1
	P.grp(wood)
	for j in last:                                     # (under it)
		var a: Vector2 = edge[j]
		var b: Vector2 = edge[j + 1]
		if j == 0:
			CP._tri(wood, Vector3(0, a.y, -0.001), Vector3(b.x, b.y, -0.001), Vector3(-b.x, b.y, -0.001), BELLY.darkened(0.2), -B.Z)
		else:
			CP._quad(wood, Vector3(-a.x, a.y, -0.001), Vector3(a.x, a.y, -0.001), Vector3(b.x, b.y, -0.001), Vector3(-b.x, b.y, -0.001), BELLY.darkened(0.2), -B.Z)
	P.grp(wood)
	var grain := [0.0, 0.05, 0.015, 0.07, 0.025, 0.045, 0.0]   # (spruce: its grain runs the long way, the same both sides of the middle)
	for j in last:
		var a: Vector2 = edge[j]
		var b: Vector2 = edge[j + 1]
		for g in 14:
			var u0 := g / 7.0 - 1.0
			var u1 := (g + 1) / 7.0 - 1.0
			var c := BELLY.darkened(grain[g - 7 if g > 6 else 6 - g])
			if j == 0:
				CP._tri(wood, Vector3(0, a.y, top), Vector3(b.x * u0, b.y, top), Vector3(b.x * u1, b.y, top), c, B.Z)
			else:
				CP._quad(wood, Vector3(a.x * u0, a.y, top), Vector3(a.x * u1, a.y, top), Vector3(b.x * u1, b.y, top), Vector3(b.x * u0, b.y, top), c, B.Z)
	for sx: float in [-1.0, 1.0]:
		P.grp(wood)
		for j in last:
			var a: Vector2 = edge[j]
			var b: Vector2 = edge[j + 1]
			CP._quad(wood, Vector3(sx * a.x, a.y, -0.001), Vector3(sx * b.x, b.y, -0.001), Vector3(sx * b.x, b.y, top), Vector3(sx * a.x, a.y, top), YEW_D.darkened(0.3), Vector3(sx, -0.2, 0.0))
	P.grp(wood)
	var e: Vector2 = edge[last]
	for g in 14:
		var u0 := g / 7.0 - 1.0
		var u1 := (g + 1) / 7.0 - 1.0
		CP._quad(wood, Vector3(e.x * u0, e.y, -0.001), Vector3(e.x * u1, e.y, -0.001), Vector3(e.x * u1, e.y, top), Vector3(e.x * u0, e.y, top), YEW_D, B.Y)
	P.grp0(wood)
	var line := []                                      # (a line inlaid round the edge)
	for j in range(last - 1, 1, -1):
		line.append(Vector3(-edge[j].x * 0.95, edge[j].y + (0.004 if j < 7 else 0.0), top))
	line.append(Vector3(0.0, 0.0085, top))
	for j in range(2, last):
		line.append(Vector3(edge[j].x * 0.95, edge[j].y + (0.004 if j < 7 else 0.0), top))
	P.tube(dark, line, 0.0013, YEW_D.darkened(0.4), 4)
	# the rose: a dark hole with a carved knot over it
	var rc := Vector3(0.0, 0.292, top)
	B._turn(dark, [[0.0, -0.002, YEW_D], [0.049, -0.002], [0.049, 0.0004], [0.046, 0.0014], [0.043, 0.0004, B.EBONY], [0.0, 0.0005]], rc, B.Z, 28)
	for i in 6:
		var a := TAU * i / 6.0
		var loop := []
		for j in 13:
			var b := TAU * (j % 12) / 12.0
			loop.append(rc + Vector3(cos(a) * 0.0195 + cos(b) * 0.0215, sin(a) * 0.0195 + sin(b) * 0.0215, 0.0014 + 0.0005 * (i % 2)))
		P.tube(wood, loop, 0.0018, BELLY.darkened(0.05), 5)
	B._turn(wood, [[0.0, -0.001, BELLY], [0.0075, -0.001], [0.006, 0.0036], [0.0, 0.0042]], rc, B.Z, 10)


const PEGBOX := 0.175                                  # long, bent sharply back from the nut
static var _bend := Basis(Vector3.RIGHT, -1.42)
static var _box_at := Vector3(0, LUTE_NUT + 0.004, -0.008)


static func _peg_at(i: int) -> Vector3:
	return _box_at + _bend * Vector3(0, 0.014 + i * 0.0142, 0.002)


static func _lute_neck(k: Dictionary) -> void:
	var wood := B._s(k, "lute|varnish")
	var dark := B._s(k, "lute|paint")
	var matte := B._s(k, "lute|matte")
	var yb := 0.45
	var half := func(y: float) -> float: return lerpf(0.037, 0.0265, (y - yb) / (LUTE_NUT - yb))
	var rings := []
	for y: float in [yb, 0.53, 0.61, LUTE_NUT + 0.006]:
		var hw: float = half.call(y)
		var ring := []
		for j in 11:
			var a := PI * j / 10.0
			ring.append(Vector3(cos(a) * hw, y, -0.0005 - sin(a) * hw * 0.72))
		rings.append(ring)
	P.grp(wood)
	for i in rings.size() - 1:
		for j in 10:
			var p: Vector3 = rings[i][j]
			var r: Vector3 = rings[i + 1][j + 1]
			CP._quad(wood, p, rings[i][j + 1], r, rings[i + 1][j], YEW_D.darkened(0.15), Vector3(p.x + r.x, 0.0, p.z + r.z))
		P.grp(wood)                                    # (its flat front, under the fingerboard)
		CP._quad(wood, rings[i][0], rings[i][10], rings[i + 1][10], rings[i + 1][0], YEW_D, B.Z)
		P.grp(wood)
	for i: int in [0, rings.size() - 1]:
		P.grp(wood)
		for j in range(1, 10):
			CP._tri(wood, rings[i][0], rings[i][j], rings[i][j + 1], YEW_D.darkened(0.2), B.Y * (-1.0 if i == 0 else 1.0))
	P.grp0(wood)
	B._board(dark, Vector3(0, LUTE_NUT, 0.0018), Vector2(0.0275, 0.0025), Vector3(0, 0.405, 0.0056), Vector2(0.041, 0.0022), B.EBONY.lightened(0.03))
	P.hbox(dark, Vector3(0, LUTE_NUT + 0.002, 0.006), Vector3(0.054, 0.0055, 0.006), BONE)
	for n in range(1, 8):                              # frets of gut, tied round
		var y := LUTE_SADDLE + (LUTE_NUT - LUTE_SADDLE) * pow(2.0, -n / 12.0)
		var hw: float = half.call(y) + 0.0014
		var loop := [Vector3(-hw, y, 0.0064), Vector3(hw, y, 0.0064)]
		for j in 9:
			var a := PI * j / 8.0
			loop.append(Vector3(cos(a) * (hw + 0.0006), y, -0.0012 - sin(a) * (hw * 0.72 + 0.0008)))
		loop.append(loop[0])
		P.tube(matte, loop, 0.0012, BONE.darkened(0.12), 5)
	# the pegbox, a peg for every string
	var pl := PEGBOX
	for sx: float in [-1.0, 1.0]:
		B._board(wood, _box_at + _bend * Vector3(sx * 0.0225, -0.006, 0.0), Vector2(0.0125, 0.0035), _box_at + _bend * Vector3(sx * 0.0145, pl, 0.0), Vector2(0.0095, 0.003), YEW_D, _bend.z)
	B._board(wood, _box_at + _bend * Vector3(0, -0.004, -0.0095), Vector2(0.021, 0.0026), _box_at + _bend * Vector3(0, pl - 0.002, -0.0068), Vector2(0.0135, 0.002), YEW)
	P.sb(wood, _box_at + _bend * Vector3(0, pl + 0.004, 0.0), Vector3(0.037, 0.016, 0.026), 0.005, YEW_D, _bend, 2)
	B._ball(wood, _box_at + _bend * Vector3(0, pl + 0.018, 0.001), 0.0095, YEW, 12, 6)
	for i in 11:
		var side := 1.0 if i % 2 == 0 else -1.0
		var hw := lerpf(0.0225, 0.0145, (0.014 + i * 0.0142) / pl)
		B._turn(dark, [[0.0, -hw * 2.0 - 0.006, B.EBONY], [0.0026, -hw * 2.0 - 0.006], [0.0033, 0.004], [0.0048, 0.007], [0.0036, 0.011], [0.0092, 0.0165], [0.0105, 0.0225], [0.0075, 0.0295], [0.0, 0.0315]], _peg_at(i) + B.X * side * hw, B.X * side, 8, Vector2(1.0, 0.5))


# The cushion it lies in: velvet, dented by the lute, corded at the seam, a tassel on every corner. `dent`: the lowest
# the lute's back comes, `dent_r`: how round it is there.
static func g_cushion(k: Dictionary, half: Vector3, dent: Vector3, dent_r: float) -> void:
	var cloth := B._s(k, "cloth")
	var velvet := Color(0.36, 0.07, 0.33)
	var nx := 20
	var nz := 14
	var at := func(i: int, j: int, up: bool) -> Vector3:
		var u := -1.0 + 2.0 * i / nx
		var v := -1.0 + 2.0 * j / nz
		# (the sides draw in between the corners, as a stuffed square's do)
		var x := u * half.x * (1.0 - 0.09 * (1.0 - v * v) * absf(u))
		var z := v * half.z * (1.0 - 0.09 * (1.0 - u * u) * absf(v))
		var puff := pow(maxf((1.0 - pow(absf(u), 2.6)) * (1.0 - pow(absf(v), 2.6)), 0.0), 0.42)
		if not up or puff <= 0.0:
			return Vector3(x, half.y * (1.0 - puff), z)
		var dd := Vector2((x - dent.x) * 0.6, z - dent.z).length()
		return Vector3(x, minf(half.y * (1.0 + puff), dent.y + dd * dd / (2.0 * dent_r) * 1.6), z)
	for up: bool in [true, false]:
		P.grp(cloth)
		for i in nx:
			for j in nz:
				CP._quad(cloth, at.call(i, j, up), at.call(i + 1, j, up), at.call(i + 1, j + 1, up), at.call(i, j + 1, up), velvet if up else velvet.darkened(0.25), B.Y * (1.0 if up else -1.0))
	P.grp0(cloth)
	var cord := B._s(k, "matte")
	var side := func(i0: int, j0: int, di: int, dj: int, n: int) -> void:
		var pts := []
		for i in n + 1:
			pts.append(at.call(i0 + di * i, j0 + dj * i, true))
		P.tube(cord, pts, 0.0055, GOLD, 6)
	side.call(0, 0, 1, 0, nx)
	side.call(nx, 0, 0, 1, nz)
	side.call(nx, nz, -1, 0, nx)
	side.call(0, nz, 0, -1, nz)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := Vector3(sx * half.x, half.y, sz * half.z)
			B._ball(cord, c, 0.0105, GOLD, 10, 6)
			var hang := Vector3(sx * 0.95, -1.0, sz * 0.95).normalized()
			B._turn(cord, [[0.0, 0.0, GOLD], [0.0055, 0.002], [0.0075, 0.012], [0.005, 0.016, GOLD.darkened(0.12)], [0.0075, 0.024], [0.0105, 0.05], [0.0, 0.05]], c + hang * 0.006, hang, 10)


# ---------------------------------------------------------------- the harpsichord

# Seen from above: the keys at +z, the bass side (straight) on the left, the bent side on the right.
const HX := 0.41
const HZ0 := 0.27                                      # the board over the keys: the case runs back from here
const HZ1 := -0.72                                     # the tail
const HZF := 0.475                                     # the front of the keys' well
const HY0 := 0.6                                       # the case's underside
const HY1 := 0.8                                       # its rim
const HSB := 0.744                                     # its soundboard
const JADE := Color(0.05, 0.2, 0.17)
const LID_IN := Color(0.68, 0.14, 0.09)
const H_KEYS := 27
const H_MOVE := [4, 9, 13, 18, 22]                     # which naturals go down as it plays


# The case's outline (x, z), going round from the front left; `grow` metres outward.
static func _plan(grow := 0.0) -> Array:
	var pts := [Vector2(-HX, HZ0), Vector2(HX, HZ0), Vector2(HX, 0.1)]
	for i in range(1, 11):                             # the bent side: a hollow curve to the tail
		pts.append(Vector2(HX, 0.1).bezier_interpolate(Vector2(0.15, -0.12), Vector2(-0.02, -0.38), Vector2(-0.2, HZ1), i / 10.0))
	pts.append(Vector2(-HX, HZ1))
	if grow == 0.0:
		return pts
	var out := []
	var n := pts.size()
	for i in n:
		var p: Vector2 = pts[i]
		var before: Vector2 = pts[(i + n - 1) % n]
		var after: Vector2 = pts[(i + 1) % n]
		var d0 := (p - before).normalized()
		var d1 := (after - p).normalized()
		var n0 := Vector2(-d0.y, d0.x)
		var m := (n0 + Vector2(-d1.y, d1.x)).normalized()
		out.append(p + m * grow / maxf(m.dot(n0), 0.3))
	return out


# A flat sheet cut to the plan, y0 to y1: strips across from the straight side to the bent one. (Fanned from its middle,
# as P.slab does it, it folds over itself at the hollow side.)
static func _sheet(st: SurfaceTool, grow: float, y0: float, y1: float, top: Color, under: Color, side: Color) -> void:
	var pts := _plan(grow)
	var n := pts.size() - 1                            # (the last point is the tail's corner on the straight side)
	var x0: float = pts[0].x
	for face in 2:
		var y := y1 if face == 0 else y0
		P.grp(st)
		for i in range(1, n - 1):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			CP._quad(st, Vector3(x0, y, a.y), Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(x0, y, b.y), top if face == 0 else under, B.Y * (1.0 if face == 0 else -1.0))
	var rim := pts.slice(0, n)
	for i in range(n - 1, 1, -1):                      # (the straight side, stepped where the strips meet it)
		rim.append(Vector2(x0, (pts[i] as Vector2).y))
	for i in rim.size():
		var a: Vector2 = rim[i]
		var b: Vector2 = rim[(i + 1) % rim.size()]
		if a.distance_to(b) < 0.0001:
			continue
		var before: Vector2 = rim[(i + rim.size() - 1) % rim.size()]
		var d := (b - a).normalized()
		if i == 0 or (a - before).normalized().dot(d) < 0.85:
			P.grp(st)
		CP._quad(st, Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y), side, Vector3(-d.y, 0.0, d.x))
	P.grp0(st)


# A wall round the plan from `grow` in to `inner`, y0 to y1: outside, inside and both rims.
static func _hoop(st: SurfaceTool, grow: float, inner: float, y0: float, y1: float, col: Color, inside: Color) -> void:
	var a := _plan(grow)
	var b := _plan(inner)
	var n := a.size()
	var lo := B.Y * y0
	var hi := B.Y * y1
	for face in 4:
		P.grp(st)
		for i in n:
			var j := (i + 1) % n
			var p: Vector2 = a[i]
			var before: Vector2 = a[(i + n - 1) % n]
			var after: Vector2 = a[j]
			if (p - before).normalized().dot((after - p).normalized()) < 0.85:
				P.grp(st)
			var a0 := Vector3(p.x, 0, p.y)
			var a1 := Vector3(after.x, 0, after.y)
			var b0 := Vector3(b[i].x, 0, b[i].y)
			var b1 := Vector3(b[j].x, 0, b[j].y)
			var d := (after - p).normalized()
			var out := Vector3(-d.y, 0.0, d.x)
			match face:
				0: CP._quad(st, a0 + lo, a1 + lo, a1 + hi, a0 + hi, col, out)
				1: CP._quad(st, b0 + lo, b1 + lo, b1 + hi, b0 + hi, inside, -out)
				2: CP._quad(st, a0 + hi, a1 + hi, b1 + hi, b0 + hi, col.lightened(0.04), B.Y)
				3: CP._quad(st, a0 + lo, a1 + lo, b1 + lo, b0 + lo, col.darkened(0.2), -B.Y)
	P.grp0(st)


# Where the lid, the gilt lines, the petals and the notes are drawn (Dec 23).
static func Gear() -> GDScript:
	return load("res://scripts/finish2_b18_gear.gd")


static func g_harpsichord(k: Dictionary) -> void:
	var paint := B._s(k, "paint")
	var gilt := B._s(k, "brass")
	# the case, its floor and its soundboard, gilt mouldings round it
	_hoop(paint, 0.0, -0.016, HY0, HY1, JADE, Color(0.62, 0.36, 0.18))
	_sheet(paint, -0.008, HY0 + 0.006, HY0 + 0.018, JADE.darkened(0.3), JADE.darkened(0.4), JADE)
	_sheet(B._s(k, "varnish"), -0.008, HSB - 0.009, HSB, B.SPRUCE.lightened(0.12), B.SPRUCE, B.SPRUCE)
	_hoop(gilt, 0.0045, -0.004, HY0 + 0.012, HY0 + 0.024, GOLD, GOLD)
	_hoop(gilt, 0.0045, -0.004, HY1 - 0.026, HY1 - 0.016, GOLD, GOLD)
	_keywell(k)
	_strings(k)
	_painting(k)
	_lid(k)
	Gear().harpsichord_lines(k)
	_stand(k)
	_desk(k)
	k["@notes"] = Vector3(0.05, 0.95, -0.1)


# The music on its desk.
static func _desk(k: Dictionary) -> void:
	var wood := B._s(k, "wood")
	var matte := B._s(k, "matte")
	var lean := Basis(B.X, -0.3)
	var dc := Vector3(0.02, HY1 + 0.005, 0.24)
	P.hbox(wood, dc + Vector3(0, 0.003, 0.004), Vector3(0.4, 0.014, 0.05), B.ROSE)
	P.hbox(wood, dc + lean * Vector3(0, 0.095, 0.0), Vector3(0.36, 0.175, 0.009), B.ROSE, lean)
	P.hbox(B._s(k, "brass"), dc + lean * Vector3(0, 0.185, 0.0), Vector3(0.37, 0.007, 0.013), GOLD, lean)
	for sx: float in [-1.0, 1.0]:
		var pb := lean * Basis(B.Y, sx * 0.05)
		var pg := dc + lean * Vector3(sx * 0.063, 0.093, 0.0085)
		P.hbox(matte, pg, Vector3(0.122, 0.152, 0.0025), Color(0.95, 0.92, 0.82), pb)
		for s in 4:                                    # (staves, and the notes on them)
			var y := 0.052 - s * 0.034
			for l in 3:
				Gear().mark(matte, pg + pb * Vector3(0, y - l * 0.0055, 0.0014), Vector3(0.102, 0.0009, 0.0008), Color(0.3, 0.26, 0.24), pb)
			for n in 6:
				var ny := y - 0.0028 * float([0, 2, 1, 3, 4, 2, 1, 0, 3][(n + s * 2 + int(sx) + 1) % 9])
				Gear().mark(matte, pg + pb * Vector3(-0.042 + n * 0.0165, ny, 0.0017), Vector3(0.0055, 0.004, 0.0011), B.EBONY, pb)
				Gear().mark(matte, pg + pb * Vector3(-0.0397 + n * 0.0165, ny + 0.0075, 0.0017), Vector3(0.001, 0.0125, 0.0009), B.EBONY, pb)


# The keys (dark naturals, bone sharps, as old ones have) between two cheeks, the name board behind, the slip in front.
static func _keywell(k: Dictionary) -> void:
	var paint := B._s(k, "paint")
	var wood := B._s(k, "wood")
	var gilt := B._s(k, "brass")
	var matte := B._s(k, "matte")
	for sx: float in [-1.0, 1.0]:
		var x := sx * (HX - 0.008)
		# a cheek: high at the back, sweeping down to the front
		_cut(paint, [Vector2(HZ0 - 0.006, HY0 + 0.003), Vector2(HZF, HY0 + 0.003), Vector2(HZF, 0.7), Vector2(HZF - 0.012, 0.716), Vector2(HZF - 0.05, 0.722), Vector2(HZF - 0.085, 0.74),
				Vector2(HZF - 0.115, 0.775), Vector2(HZF - 0.145, HY1 - 0.003), Vector2(HZ0 - 0.006, HY1 - 0.003)], x - 0.0125, x + 0.0125, JADE)
		P.hbox(gilt, Vector3(x, 0.617, (HZ0 + HZF) * 0.5 + 0.004), Vector3(0.0325, 0.014, HZF - HZ0 + 0.003), GOLD)
	P.hbox(wood, Vector3(0, 0.6345, (HZ0 + HZF) * 0.5 - 0.0125), Vector3(HX * 2.0 - 0.03, 0.034, HZF - HZ0 - 0.009), B.OAK_D)
	P.hbox(paint, Vector3(0, 0.645, HZF - 0.012), Vector3(HX * 2.0 - 0.034, 0.076, 0.012), JADE.lightened(0.03))
	P.hbox(gilt, Vector3(0, 0.6835, HZF - 0.0115), Vector3(HX * 2.0 - 0.036, 0.007, 0.021), GOLD)
	# the name board: printed paper, a gilt rule under and over
	P.hbox(matte, Vector3(0, 0.75, HZ0 + 0.0015), Vector3(HX * 2.0 - 0.034, 0.058, 0.006), Color(0.9, 0.84, 0.66))
	for y: float in [0.721, 0.776]:
		P.hbox(gilt, Vector3(0, y, HZ0 + 0.003), Vector3(HX * 2.0 - 0.0335, 0.008, 0.012), GOLD)
	for i in 13:
		var x := (i - 6) * 0.059
		B._turn(matte, [[0.0, -0.002, LID_IN if i % 2 == 0 else JADE], [0.0115, -0.002], [0.0115, 0.0008], [0.005, 0.0012, GOLD], [0.0, 0.0014]], Vector3(x, 0.75, HZ0 + 0.0044), B.Z, 10)
		if i < 12:
			P.hbox(matte, Vector3(x + 0.0295, 0.75, HZ0 + 0.0046), Vector3(0.012, 0.012, 0.0012), JADE.lightened(0.1), Basis(B.Z, PI * 0.25))
	# the keys, and for each a jack: a wooden slip hopping behind the red rail
	var x0 := -HX + 0.0215
	var step := (HX - 0.0215) * 2.0 / H_KEYS
	var top := 0.7
	for i in H_KEYS:
		var kp := "body"
		var jp := "body"
		var c := Vector3(x0 + step * (i + 0.5), top - 0.009, 0.361)
		if i in H_MOVE:
			kp = "key%d" % (H_MOVE.find(i) + 1)
			jp = "jack%d" % (H_MOVE.find(i) + 1)
			B._hinge(k, kp, Vector3(c.x, top, HZ0))
			B._hinge(k, jp, Vector3(c.x, 0.75, 0.182))
		var st := B._s(k, kp + "|matte")
		P.hbox(st, c, Vector3(step - 0.0022, 0.018, 0.175), B.EBONY.lightened(0.05 + 0.015 * (i % 2)))
		P.hbox(st, c + Vector3(0, 0.0, 0.0885), Vector3(step - 0.005, 0.0125, 0.003), BONE.darkened(0.2))   # (a bone arcade on its front)
		if i < H_KEYS - 1 and i % 7 in [0, 1, 3, 4, 5]:
			P.hbox(matte, Vector3(x0 + step * (i + 1.0), top + 0.0045, 0.329), Vector3(step * 0.5, 0.015, 0.104), BONE)
		P.hbox(B._s(k, jp + "|wood"), Vector3(c.x, 0.7625, 0.182), Vector3(step * 0.42, 0.045, 0.006), B.MAPLE)
		P.hbox(B._s(k, jp + "|matte"), Vector3(c.x, 0.777, 0.1785), Vector3(step * 0.3, 0.01, 0.004), LID_IN)
	P.hbox(wood, Vector3(0, 0.747, 0.181), Vector3(HX * 2.0 - 0.02, 0.014, 0.03), B.OAK)
	P.hbox(paint, Vector3(0, 0.7905, 0.2), Vector3(HX * 2.0 - 0.02, 0.012, 0.024), LID_IN)


# A shape cut in the side view (z, y), x0 to x1 thick; it may be hollow so long as it fans from its middle.
static func _cut(st: SurfaceTool, pts: Array, x0: float, x1: float, col: Color) -> void:
	P.into(st, Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3.ZERO), func(t: SurfaceTool): P.slab(t, pts, x0, x1, col, Vector3.ZERO, col.lightened(0.03)))


# Strings from the nut to a bridge that follows the bent side.
static func _strings(k: Dictionary) -> void:
	var dark := B._s(k, "paint")
	P.hbox(B._s(k, "wood"), Vector3(0, HSB + 0.0065, 0.222), Vector3(HX * 2.0 - 0.02, 0.015, 0.014), B.ROSE)
	var ends := []
	var n := 26
	for i in n:
		var u := i / float(n - 1)
		ends.append(Vector3(lerpf(-HX + 0.04, HX - 0.04, u), 0.7615, lerpf(-0.6, 0.095, pow(u, 0.62))))
	var bridge := [(ends[0] as Vector3) + Vector3(-0.012, -0.0092, 0.01)]
	for i in range(1, n, 2):
		bridge.append((ends[i] as Vector3) + Vector3(0, -0.0092, 0.012))
	P.tube(dark, bridge, 0.0092, B.ROSE.darkened(0.2), 8)
	for i in n:
		var e: Vector3 = ends[i]
		var a := Vector3(e.x, 0.7585, 0.222)
		var along := (a - e).normalized()
		P.hbox(B._s(k, "strings|brass"), (a + e) * 0.5, Vector3(0.0015, 0.0015, a.distance_to(e)), B.BRASS if i < 13 else B.SILVER, Basis(B.X, along.cross(B.X), along))
		P.hbox(dark, Vector3(e.x, 0.7535, e.z - 0.002), Vector3(0.003, 0.021, 0.003), B.EBONY)
	B._hinge(k, "strings", Vector3(0, 0.76, 0.0))


# The soundboard's painting (sprigs of flowers) and its gilt rose.
static func _painting(k: Dictionary) -> void:
	var matte := B._s(k, "matte")
	var gilt := B._s(k, "brass")
	var rose := Vector3(-0.17, HSB, -0.06)
	B._turn(gilt, [[0.0, -0.002, GOLD], [0.05, -0.002], [0.05, 0.0005], [0.047, 0.004], [0.043, 0.0008, B.EBONY], [0.0, 0.0012]], rose, B.Y, 24)
	for i in 8:
		var a := TAU * i / 8.0
		B._turn(gilt, [[0.0, -0.001, GOLD], [0.0095, -0.001], [0.0095, 0.0009], [0.0075, 0.0038], [0.0045, 0.0016, B.EBONY], [0.0, 0.0018]], rose + Vector3(cos(a), 0.0, sin(a)) * 0.028, B.Y, 8)
	B._turn(gilt, [[0.0, -0.001, GOLD], [0.0135, -0.001], [0.0135, 0.0009], [0.009, 0.005], [0.0, 0.0056]], rose, B.Y, 10)
	var cols := [Color(0.78, 0.16, 0.2), Color(0.2, 0.3, 0.68), Color(0.93, 0.68, 0.2), Color(0.82, 0.42, 0.6)]
	var spots := [[0.1, 0.06, 0.4], [-0.31, -0.2, 2.0], [-0.0, -0.15, 1.1], [-0.3, -0.36, 2.6], [-0.2, -0.36, 0.2], [0.25, 0.11, 0.1], [-0.3, 0.08, 1.4], [-0.32, -0.6, 1.8]]
	for s in spots.size():
		var at := Vector3(spots[s][0], HSB, spots[s][1])
		for i in 3:
			var a := float(spots[s][2]) + (i - 1) * 0.75
			var d := Vector3(cos(a), 0.0, sin(a))
			var l: float = [0.034, 0.045, 0.034][i]
			Gear().mark(matte, at + d * l * 0.5 + B.Y * (0.0008 + 0.0002 * i), Vector3(l, 0.0022, 0.0), Color(0.2, 0.4, 0.18), Basis(d, -d.cross(B.Y), B.Y))
			var c: Color = cols[(s + i) % 4]
			var f := at + d * l
			for p in 5:                                # (five petals and an eye)
				var b := TAU * p / 5.0 + a
				Gear().petal(matte, f + Vector3(cos(b) * 0.0066, 0.0019 + 0.0002 * p, sin(b) * 0.0066), 0.006, c, b)
			Gear().petal(matte, f + B.Y * 0.0036, 0.0036, cols[0] if c == cols[2] else cols[2], a)


const LID_TURN := 0.92                                 # rad it stands open


# The lid, hinged on the bass side and propped open: red and gold inside, with the band's badge (horns and a halo).
static func _lid(k: Dictionary) -> void:
	var hinge := Vector3(-HX - 0.002, HY1 + 0.0075, 0.0)
	var turn := Basis(B.Z, LID_TURN)
	var place := Transform3D(turn, hinge + turn * Vector3(HX + 0.002, 0.0, 0.0))   # (from where it lies shut)
	var gilt := B._s(k, "brass")
	Gear().lid(k, place, hinge)   # (its lacquer, gilding, paper and hinges: Dec 23)
	P.into(gilt, place, func(t: SurfaceTool):
		# the badge, a curl of leaf either side
		P.into(t, Transform3D(Basis(B.Y, -PI * 0.5) * Basis.from_scale(Vector3(1.45, 0.45, 1.45)), Vector3(-0.11, -0.004, -0.03)), func(g: SurfaceTool):
			CP._ring(g, Vector3(0.0, -0.0005, -0.115), 0.052, 0.0055, GOLD, 24, 6)
			for sx: float in [-1.0, 1.0]:
				var horn := []
				var rr := []
				for i in 9:
					var u := i / 8.0
					horn.append(Vector3(sx * (0.028 + 0.075 * sin(u * 2.2)), -0.001, 0.055 - 0.115 * u))
					rr.append(lerpf(0.017, 0.0018, u))
				B._pipe(g, horn, rr, GOLD, 8)
				B._ball(g, horn[0], 0.017, GOLD, 8, 6)
				var curl := []
				for i in 13:
					var u := 0.3 + 0.7 * i / 12.0
					var a := u * 7.0
					curl.append(Vector3(sx * (0.045 + 0.13 * u - 0.028 * u * sin(a)), -0.001, 0.09 - 0.028 * u * cos(a)))
				P.tube(g, curl, 0.0045, GOLD, 6)))
	# the stick that holds it up
	var foot := Vector3(HX - 0.008, HY1 - 0.004, 0.13)
	var head: Vector3 = place * Vector3(0.3, 0.001, 0.13)
	var l := foot.distance_to(head)
	B._turn(B._s(k, "varnish"), [[0.0, 0.0, B.ROSE], [0.0075, 0.0], [0.0085, 0.03], [0.0055, 0.045], [0.0065, l * 0.5], [0.005, l], [0.0, l]], foot, head - foot, 10)


# Five turned legs, a frame under the case and a low stretcher joining them.
static func _stand(k: Dictionary) -> void:
	var wood := B._s(k, "varnish")
	var gilt := B._s(k, "brass")
	var col := B.ROSE
	var legs := [Vector3(-0.35, 0, 0.4), Vector3(0.35, 0, 0.4), Vector3(-0.35, 0, -0.12), Vector3(0.11, 0, -0.08), Vector3(-0.32, 0, -0.64)]
	for at: Vector3 in legs:
		P.lathe(wood, [[0.0, 0.0, col], [0.02, 0.0], [0.028, 0.016], [0.026, 0.034], [0.015, 0.044], [0.015, 0.06], [0.0, 0.06]], at, 14)
		P.lathe(wood, [[0.0, 0.08, col], [0.014, 0.08], [0.018, 0.115], [0.014, 0.13], [0.016, 0.15], [0.028, 0.31], [0.031, 0.36], [0.026, 0.395], [0.013, 0.412], [0.0, 0.412]], at, 14)
		P.lathe(gilt, [[0.0, 0.408, GOLD], [0.025, 0.41], [0.029, 0.42], [0.025, 0.43], [0.0, 0.432]], at, 14)
		P.lathe(wood, [[0.0, 0.428, col], [0.014, 0.428], [0.014, 0.44], [0.024, 0.46], [0.02, 0.49], [0.03, 0.52], [0.0, 0.52]], at, 14)
		P.hbox(wood, at + Vector3(0, 0.557, 0), Vector3(0.058, 0.082, 0.058), col)
	var bars := [[0, 1], [0, 2], [2, 4], [2, 3], [1, 3]]
	for i in bars.size():
		var a: Vector3 = legs[bars[i][0]]
		var b: Vector3 = legs[bars[i][1]]
		var d := (b - a).normalized()
		var bas := Basis(d, B.Y, d.cross(B.Y))
		var less := 0.0012 * i                         # (each a hair slimmer, so no two share a face where they cross)
		P.hbox(wood, (a + b) * 0.5 + B.Y * 0.567, Vector3(a.distance_to(b) - 0.03, 0.055 - less, 0.024 + less), col.lightened(0.03), bas)
		P.hbox(wood, (a + b) * 0.5 + B.Y * 0.07, Vector3(a.distance_to(b) + 0.036, 0.036 - less, 0.045 - less), col.lightened(0.04), bas)
