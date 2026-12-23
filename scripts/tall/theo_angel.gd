# Master Crafter (angel; his id is still TheoAngel, so whoever has him keeps him): a calm, stern craftsman in green armor, wired with
# red light. On the shared men's body (tall_figure_m.gd), every slot a piece of its own that mixes with the other sets:
#   - head (theo_angel_head.gd): the shared men's face (man_head.gd) with a full graying beard, brown hair gray over the ears;
#   - upper: a dark gray tunic with an oilslick sheen and two knotwork strips, a dark red shirt under an open, folded-down collar, an
#     engraved green gorget with a badge and two studs, layered pauldrons, bracers; the long split coat with its side tails, front
#     flaps and front panel, red lines of light on all of them; the belts and what hangs on them (theo_angel_gear.gd);
#   - his black cat lying over his right shoulder (theo_angel_cat.gd), in a studded collar with a lit stone, under a halo of its own;
#   - lower: brown trousers, knee plates, greaves and boots; purple stones;
#   - wings (theo_angel_wings.gd) and a halo of lit red wire and stones (theo_angel_halo.gd).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose), skinned by K's Bag. The paint is in
# theo_angel_mat.gd, the shapes' tools in theo_angel_kit.gd. The coat, and all that hangs on it, rides Krampus's four coat panels.
# (theo_demon.gd's coat uses SKIRT, _skirt_point and _skirt_weights below: they stay as they are.)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/theo_angel_head.gd")
const KR = preload("res://scripts/tall/krampus.gd")
const CAT = preload("res://scripts/tall/theo_angel_cat.gd")
const Q = preload("res://scripts/tall/theo_angel_kit.gd")
const Mat = preload("res://scripts/tall/theo_angel_mat.gd")
const OverFit = preload("res://scripts/tall/over_fit.gd")

const NAME := "TheoAngel"
const LABEL := "Master Crafter"
const ROLE := "angel"
const CROWN := "circuit_halo"
const CROWN_LABEL := "Circuit halo"
const PALETTE := {"skin": "#ecd0bb"}   # (written lighter than it is seen, as every angel set writes it: man_head.gd PAL)

# (the long coat shortens his stride a little: gown_modifier.gd, before the rig's crouch)
const LEG_SWING := {
	"keep": {"upperleg.l": 0.74, "upperleg.r": 0.74, "lowerleg.l": 0.76, "lowerleg.r": 0.76},
	"crouched": {"upperleg.l": 0.45, "upperleg.r": 0.45, "lowerleg.l": 0.6, "lowerleg.r": 0.6},
}
const COAT_MESHES := ["TA_Skirt", "TA_Belts"]    # (what is pushed out over another set's lower: over_fit.gd)
const COAT_HANG := 1.3

static var _cache := {}


# ================================================================ the pieces Characters asks for


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(PALETTE["skin"])
	var m := Mat.main(skin)
	var panels: bool = KR.CoatPanels.ensure_bones(sk)    # (before the first K.put makes the skin)
	match slot:
		"head":
			H.add(sk, role, skin_hex)
		"upper":
			K.put(sk, "TA_Body", _made("body", _body_mesh), m)
			K.put(sk, "TA_Armor", _made("armor", _armor_mesh), m)
			K.put(sk, "TA_Skirt", KR.CoatPanels.remapped(_made("skirt", _skirts_mesh), sk, panels), Mat.main(skin, true))
			K.put(sk, "TA_Belts", KR.CoatPanels.remapped(_made("belts", load("res://scripts/tall/theo_angel_gear.gd").mesh), sk, panels), m)
			# his cat on his right shoulder (rigid on the chest bone, alive in its shader)
			CAT.add(sk, m)
			if panels:
				var cp: SkeletonModifier3D = KR.CoatPanels.new()
				cp.name = "CoatPanels"
				sk.add_child(cp)
			var swing: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			swing.name = "CoatStride"
			swing.keep = LEG_SWING["keep"]
			swing.crouched = LEG_SWING["crouched"]
			sk.add_child(swing)
			OverFit.attach(sk, COAT_MESHES, "TA_", COAT_HANG)
		"lower":
			K.put(sk, "TA_Legs", _made("legs", _legs_mesh), m)


static func _made(key: String, make: Callable) -> ArrayMesh:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func hull() -> PackedVector3Array:
	return H.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return load("res://scripts/tall/theo_angel_halo.gd").crown(hull_pts)


static func wings(skin := "") -> Node3D:
	return load("res://scripts/tall/theo_angel_wings.gd").wings(skin)


static func _bag():
	var b := K.Bag.new()
	b.use(M.rule())
	return b


# ================================================================ the coat's old shape and its weights (theo_demon.gd reads both)

# [y, half width, half depth, centre z]: from the waist (just outside the coat's body there) flaring to the hem; it
# hangs straighter behind than at the sides (the wings fold down his back).
const SKIRT := [[0.215, 0.35, 0.262, -0.006], [0.42, 0.332, 0.245, -0.005], [0.6, 0.306, 0.226, -0.004],
		[0.8, 0.281, 0.206, -0.002], [0.98, 0.257, 0.186, 0.0], [1.1, 0.239, 0.167, -0.003], [1.2, 0.224, 0.151, -0.004],
		[1.29, 0.212, 0.14, -0.002], [1.36, 0.205, 0.136, 0.004]]


static func _skirt_col(k: int) -> Array:
	var key := "skirt_col_%d" % k
	if not _cache.has(key):
		_cache[key] = SKIRT.map(func(r): return [r[0], r[k]])
	return _cache[key]


static func _skirt_point(y: float, a: float) -> Vector3:
	var hw := K.curve(_skirt_col(1), y)
	var hd := K.curve(_skirt_col(2), y)
	var zc := K.curve(_skirt_col(3), y)
	var c := cos(a)
	var s := sin(a)
	var p := Vector3(signf(c) * pow(absf(c), 0.85) * hw, y, signf(s) * pow(absf(s), 0.85) * hd + zc)
	# soft folds, deepening toward the hem
	var fold := 1.0 + 0.03 * sin(a * 7.0 + 1.1) * smoothstep(1.25, 0.6, y) + 0.012 * sin(a * 13.0 + 0.4) * smoothstep(1.1, 0.5, y)
	return Vector3(p.x * fold, y, zc + (p.z - zc) * fold)


static func _skirt_weights(p: Vector3) -> Dictionary:
	var dz := p.z - 0.02
	var a := absf(atan2(p.x, dz))
	var h := smoothstep(1.33, 1.02, p.y)
	var fr := smoothstep(2.05, 1.05, a)
	var sl := smoothstep(-0.22, 0.22, p.x / maxf(Vector2(p.x, dz).length(), 0.001))
	var out := {}
	var base := M.body_weights(p)
	for k in base:
		out[k] = base[k] * (1.0 - h)
	var st: Array = KR.CoatPanels.STANDINS
	out[st[0]] = h * sl * fr + 0.0001
	out[st[1]] = h * (1.0 - sl) * fr + 0.0001
	out[st[2]] = h * sl * (1.0 - fr) + 0.0001
	out[st[3]] = h * (1.0 - sl) * (1.0 - fr) + 0.0001
	return M._top4(out)


# ================================================================ the body: tunic, shirt, collar, knotwork strips, sleeves, hands


static func _tunic_d(y: float, a: float) -> float:
	var th := PI * 0.5 - a
	var f := maxf(sin(a), 0.0)
	var d := 0.02 + 0.012 * f * smoothstep(1.62, 1.42, y) * smoothstep(1.2, 1.36, y)
	# folds pulled across from the strap and down into the belt
	d += 0.0065 * sin(th * 9.0 + y * 26.0) * smoothstep(1.76, 1.6, y)
	d += 0.005 * sin(th * 15.0 - y * 9.0) * smoothstep(1.6, 1.4, y)
	return lerpf(d, 0.004, smoothstep(1.83, 1.88, y))


static func _front(y: float, x: float, d: float) -> Vector3:
	return M.torso_front(y, x, d, 1.0)


static func _body_mesh() -> ArrayMesh:
	var b = _bag()
	b.paint(Color(0, 0, 0), Mat.P_CLOTH)
	var rows := []
	for i in 21:
		var row := []
		for j in 41:
			var a := TAU * (j % 40) / 40.0 - PI * 0.5
			# (cut low in front, under the gorget: the shirt and his neck show over it)
			var y := lerpf(1.2, 1.888 - 0.1 * smoothstep(0.1, 0.75, sin(a)), i / 20.0)
			row.append(M.torso_out(y, a, _tunic_d(y, a), 1.0))
		rows.append(row)
	Q.sheet(b, rows, [], [], [], Vector3(0, 0, 1))
	# the two pale knotwork strips down his front
	b.paint(Color(1, 0, 0), Mat.P_KNOT)
	for s: float in [-1.0, 1.0]:
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
			var y := lerpf(1.74, 1.38, v)
			var x := s * lerpf(0.106, 0.1, v) + (u - 0.5) * 0.047
			return _front(y, x, _tunic_d(y, M.front_a(y, x)) + 0.006 + h), 2, 12, {"thick": 0.01, "rim": 0.0022, "rw": 0.0045, "edges": [1, 1, 0, 0]})
	# his neck and the top of his chest, bare in the shirt's opening
	b.group()
	b.paint(Color(0, 1, 0), Mat.P_SKIN)
	M.torso(b, 48, 1.0, 0.0, 1.79, M.TOP_Y, false)    # (fine enough that his neck meets it in an even line)
	# the dark red shirt: a low collar close round the foot of his neck, a small notch in front
	b.paint(Color(1, 0, 1), Mat.P_RED)
	Q.plate(b, _shirt, 20, 4, {"thick": 0.006, "rim": 0.002, "rw": 0.007, "edges": [1, 1, 1, 0], "bl": 1.0})
	# the coat's collar: open, folded down over the armor, a point in front on each side
	b.paint(Color(1, 0, 0), Mat.P_CLOTH)
	for s: float in [-1.0, 1.0]:
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return _collar(u, v, h, s), 10, 5, {"thick": 0.006, "rim": 0.002, "rw": 0.0045, "edges": [1, 0, 0, 1], "g": 0.1})
	for s: float in [-1.0, 1.0]:
		_arm(b, s)
	return b.commit()

# The shirt: u round him from one side of the notch in front to the other, v from its top edge down under the gorget.
static func _shirt(u: float, v: float, h: float) -> Vector3:
	var gap := 0.15 * pow(maxf(1.0 - v / 0.42, 0.0), 0.8)
	var th := lerpf(gap, TAU - gap, u)
	var fr := 0.5 + 0.5 * cos(th)
	var y := lerpf(1.945 - 0.066 * pow(fr, 5.0), 1.875 - 0.085 * fr, v)      # (lower in front: his neck shows over it)
	return M.torso_th(y, th, lerpf(0.0085, 0.001, smoothstep(0.3, 0.9, v) * (1.0 - fr)) + 0.0055 * (1.0 - v) + 0.008 * fr * fr * sin(PI * minf(v * 1.4, 1.0)) + h, 1.0)

# One side of the collar: u from its front edge round to the middle of his back, v from inside the fold, over it, to its outer edge.
static func _collar(u: float, v: float, h: float, s: float) -> Vector3:
	var p := _collar_at(u, v)
	if h != 0.0:
		var n := (_collar_at(u + 0.02, v) - _collar_at(u - 0.02, v)).cross(_collar_at(u, v + 0.03) - _collar_at(u, v - 0.03)).normalized()
		p += (n if n.dot(Vector3(p.x, 0.12, p.z + 0.02)) > 0.0 else -n) * h
	return Vector3(p.x * s, p.y, p.z)


static func _collar_at(u: float, v: float) -> Vector3:
	return _surf(COLLAR, u, v)

# A smooth surface through a table of points (rows along v, each along u).
static func _surf(t: Array, u: float, v: float) -> Vector3:
	var col := []
	for r: Array in t:
		col.append(_path(r, u))
	return _path(col, v)


const COLLAR := [
	[Vector3(0.042, 1.835, 0.13), Vector3(0.071, 1.882, 0.074), Vector3(0.0885, 1.912, 0.002), Vector3(0.0665, 1.918, -0.058), Vector3(0.0, 1.92, -0.09)],
	[Vector3(0.05, 1.858, 0.16), Vector3(0.081, 1.91, 0.094), Vector3(0.099, 1.94, 0.0), Vector3(0.075, 1.95, -0.066), Vector3(0.0, 1.952, -0.1)],
	[Vector3(0.093, 1.835, 0.173), Vector3(0.121, 1.89, 0.125), Vector3(0.134, 1.943, 0.0), Vector3(0.106, 1.946, -0.09), Vector3(0.0, 1.942, -0.127)],
	[Vector3(0.137, 1.797, 0.171), Vector3(0.16, 1.872, 0.131), Vector3(0.163, 1.933, -0.002), Vector3(0.134, 1.91, -0.114), Vector3(0.0, 1.892, -0.154)],
]


static func _path(t: Array, x: float) -> Vector3:
	var f := clampf(x, 0.0, 1.0) * (t.size() - 1)
	var i := mini(int(f), t.size() - 2)
	var k := f - i
	var p1: Vector3 = t[i]
	var p2: Vector3 = t[i + 1]
	var p0: Vector3 = t[i - 1] if i > 0 else p1 * 2.0 - p2
	var p3: Vector3 = t[i + 2] if i + 2 < t.size() else p2 * 2.0 - p1
	return 0.5 * (2.0 * p1 + (p2 - p0) * k + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * k * k + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * k * k * k)


# ================================================================ sleeves, wrapped forearms, gloves


static func _sleeve_d(x: float, phi: float) -> float:
	var d := 0.018 + 0.014 * exp(-pow((x - 0.56) / 0.075, 2.0)) - 0.01 * smoothstep(0.62, 0.7, x)
	d += 0.0062 * sin(x * 105.0 + 2.2 * sin(phi + 0.6)) * exp(-pow((x - 0.6) / 0.055, 2.0))
	d += 0.0052 * sin(x * 58.0 + phi * 2.0 + 1.5 * sin(phi * 2.0)) * smoothstep(0.38, 0.48, x) * smoothstep(0.68, 0.6, x)
	return d


const SLEEVE_XS := [0.14, 0.21, 0.28, 0.35, 0.41, 0.45, 0.485, 0.515, 0.54, 0.558, 0.575, 0.592, 0.61, 0.63, 0.655, 0.69]
# the forearm's brown leather in one piece, its wraps raised: [along the arm, off it]
const WRAPS := [[0.683, 0.008], [0.686, 0.0165], [0.717, 0.018], [0.721, 0.0285], [0.75, 0.0285], [0.754, 0.018], [0.783, 0.0185], [0.787, 0.0265],
		[0.814, 0.0265], [0.818, 0.018], [0.848, 0.019], [0.852, 0.026], [0.879, 0.026], [0.883, 0.019], [0.918, 0.02], [0.922, 0.0265],
		[0.95, 0.0265], [0.954, 0.0205], [0.997, 0.0225], [1.001, 0.012]]


static func _arm(b, s: float) -> void:
	b.group()
	b.paint(Color(0, 0, 0), Mat.P_CLOTH)
	var rows := []
	for x: float in SLEEVE_XS:
		var row := []
		for j in 17:
			var phi := TAU * (j % 16) / 16.0
			row.append(M.arm_point(s, x, phi, _sleeve_d(x, phi)))
		rows.append(row)
	Q.sheet(b, rows, [], [], [], (rows[8][8] as Vector3) - M.arm_center(s, 0.54))
	# a strap round the upper arm under the armor, its buckle in front
	b.paint(Color(1, 0.5, 1), Mat.P_LEATHER)
	Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
		return M.arm_point(s, lerpf(0.505, 0.54, v), u * TAU + PI, 0.026 + h), 14, 1, {"thick": 0.01, "rim": 0.002, "rw": 0.005, "edges": [0, 0, 1, 1], "g": 0.5, "bl": 1.0})
	b.paint(Color(1, 1, 0), Mat.P_STEEL)
	buckle(b, Q.frame(M.arm_point(s, 0.522, 1.15, 0.031), M.arm_point(s, 0.522, 1.15, 0.041) - M.arm_point(s, 0.522, 1.15, 0.031), Vector3(s, 0, 0)), 0.026, 0.03, 0.0042, 12)
	# the forearm
	rows = []
	var cols := []
	for q: Array in WRAPS:
		var up := float(q[1]) > 0.024
		var row := []
		var cr := []
		for j in 15:
			row.append(M.arm_point(s, q[0], TAU * (j % 14) / 14.0 + PI, q[1]))
			cr.append(Color(0.7 if up else 0.0, 0.5 if up else 0.0, 0))
		rows.append(row)
		cols.append(cr)
	b.paint(Color(0, 0, 0), Mat.P_LEATHER)
	for i in rows.size() - 1:      # (each strip its own group: the wraps' edges stay sharp)
		b.group()
		Q.sheet(b, [rows[i], rows[i + 1]], [], [], [cols[i], cols[i + 1]], ((rows[i][7] as Vector3) + rows[i + 1][7]) * 0.5 - M.arm_center(s, (float(WRAPS[i][0]) + float(WRAPS[i + 1][0])) * 0.5)
				+ Vector3(s * (float(WRAPS[i][1]) - float(WRAPS[i + 1][1])) * 100.0, 0, 0))
	# the hand in its glove
	b.group()
	b.paint(Color(1, 0, 0), Mat.P_SKIN)
	M.hand(b, s, 0.0035)

# A square buckle with rounded corners and its pin (in T's plane).
static func buckle(b, T: Transform3D, w: float, h: float, r: float, n := 16) -> void:
	var c := [Vector3(-w, -h, 0), Vector3(w, -h, 0), Vector3(w, h, 0), Vector3(-w, h, 0)]
	var path := []
	for i in n + 1:
		var f := 4.0 * (i % n) / n
		var a: Vector3 = c[int(f) % 4]
		var e: Vector3 = c[(int(f) + 1) % 4]
		var p := a.lerp(e, f - int(f))
		p = p * (1.0 - 0.1 * pow(minf(absf(p.x) / w, absf(p.y) / h), 4.0))
		path.append(T * p)
	Q.tube(b, path, r, 6, 0.0, false, 0.8, T.basis.z)
	Q.tube(b, [T * Vector3(-w * 0.95, 0, r * 0.6), T * Vector3(w * 0.2, 0, r * 1.5), T * Vector3(w * 1.05, 0, r * 0.9)], r * 0.62, 5)


# ================================================================ the green armor: gorget, badge, studs, pauldrons, bracers


static func _gorget(u: float, v: float, h: float) -> Vector3:
	var x := (u - 0.5) * 2.0
	var ax := absf(x)
	var top := 1.83 + 0.036 * pow(ax, 1.6)
	var bot := 1.612 + 0.115 * pow(ax, 0.85)
	var y := lerpf(top, bot, v)
	var w := lerpf(0.182, 0.19, v)
	return _front(y, x * w, 0.043 + 0.012 * sin(PI * v) + 0.01 * (1.0 - ax) - 0.012 * smoothstep(0.6, 1.0, ax) * (1.0 - v) + h)


static func _armor_mesh() -> ArrayMesh:
	var b = _bag()
	b.paint(Color.WHITE, Mat.P_METAL)
	Q.plate(b, _gorget, 16, 7, {"thick": 0.02, "rim": 0.0062, "rw": 0.0135, "rolled": true})
	# ---- the badge: a gold bevelled hexagon with its face set deep
	var c := _gorget(0.5, 0.5, 0.0)
	var nn := ((_gorget(0.5, 0.49, 0.0) - _gorget(0.5, 0.51, 0.0)).cross(_gorget(0.49, 0.5, 0.0) - _gorget(0.51, 0.5, 0.0))).normalized()
	if nn.z < 0.0:
		nn = -nn
	var T := Q.frame(c + nn * 0.007 + Vector3(0, 0.004, 0), nn)
	b.use(["chest"])
	var R := 0.094
	b.paint(Color(0, 1, 0), Mat.P_STEEL)
	var stretch := Transform3D(Basis(Vector3(0.94, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)), Vector3.ZERO)
	Q.lathe(b, T * stretch, [[R, -0.02], [R, 0.006], [R * 0.955, 0.0145], [R * 0.86, 0.0185], [R * 0.8, 0.0165], [R * 0.735, 0.006]], 6, true, PI / 6.0)
	b.paint(Color(1, 0, 0), Mat.P_BADGE)
	b.group()
	var ids := [b.add(T * Vector3(0, 0, 0.008), Vector2.ZERO)]
	for i in 6:
		var a := TAU * i / 6.0 + PI / 6.0
		ids.append(b.add(T * Vector3(cos(a) * R * 0.74 * 0.94, sin(a) * R * 0.74, 0.008), Vector2(cos(a), sin(a)) * 0.95))
	for i in 6:
		b.tri(ids[0], ids[1 + i], ids[1 + (i + 1) % 6], nn)
	# ---- the round studs: a metal ring with beads round a purple stone (his right one gold, his left silver)
	for s: float in [-1.0, 1.0]:
		var p := Vector3(0.186 * s, 1.795, _front(1.79, 0.15 * s, 0.043).z + 0.052)
		var D := Q.frame(p, (Vector3(0.22 * s, 0.1, 1.0)).normalized())
		b.paint(Color(0, 1 if s < 0.0 else 0, 1), Mat.P_STEEL)
		Q.lathe(b, D, [[0.041, -0.045], [0.041, 0.002], [0.038, 0.0076], [0.031, 0.0086], [0.0262, 0.005], [0.0225, 0.0095], [0.0185, 0.0095], [0.017, 0.004]], 14)
		b.paint(Color.WHITE, Mat.P_GEM)
		Q.lathe(b, D, [[0.0185, 0.003], [0.0175, 0.0095], [0.011, 0.0145], [0.0, 0.0155]], 8, true)
	# ---- the pauldrons
	b.use(M.rule())
	b.paint(Color.WHITE, Mat.P_METAL)
	for s: float in [-1.0, 1.0]:
		for l: Array in LAMES:
			Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
				var phi := lerpf(-float(l[2]), float(l[2]), u)
				var x := lerpf(float(l[0]), float(l[1]) - 0.02 * pow(absf(u - 0.5) * 2.0, 3.0), v)
				return M.arm_point(s, x, phi, float(l[3]) + float(l[4]) * v + 0.004 * sin(PI * v) + h), 11, 2, {"thick": 0.016, "rim": 0.0055, "rw": 0.0095, "g": 0.5, "edges": [1, 1, 0, 1]})
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return _cap(u, v, h, s), 14, 6, {"thick": 0.018, "rim": 0.0065, "rw": 0.012, "rolled": true})
		# a second, narrower plate riding on it, its edge standing up
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
			var phi := lerpf(-1.1, 1.15, u)
			var pu := pow(absf(u - 0.5) * 2.0, 2.2)
			var x := lerpf(0.186 + 0.03 * pu, 0.305 - 0.05 * pu, v)
			var d := 0.072 + 0.018 * sin(PI * (0.2 + 0.7 * v)) + 0.012 * pow(1.0 - v, 2.0) + 0.006 * v * v + h
			return M.arm_point(s, x, phi, d), 10, 4, {"thick": 0.016, "rim": 0.006, "rw": 0.011, "g": 0.5, "rolled": true})
	# ---- the bracers: a long shield over the outside of each forearm, its top a point at the elbow, red lines let into it
	for s: float in [-1.0, 1.0]:
		b.paint(Color.WHITE, Mat.P_METAL)
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return _bracer(u, v, h, s), 9, 9, {"thick": 0.018, "rim": 0.0062, "rw": 0.0115, "g": 0.5, "rolled": true})
		# a small plate over the back of the hand
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
			var a := lerpf(-1.0, 1.0, u)
			var x := lerpf(0.99, 1.068 - 0.018 * a * a, v)
			return Vector3(x * s, M.ARM_Y + 0.031 - 0.009 * v - 0.011 * a * a + h, 0.002 + a * 0.04), 4, 2, {"thick": 0.01, "rim": 0.004, "rw": 0.0075, "g": 0.5})
		var B := func(u: float, v: float, h: float) -> Vector3: return _bracer(u, v, h, s)
		# (a long six-sided lamp high on it, lines running down from it, square-cornered)
		b.paint(Color(0.55, 0, 0), Mat.P_GLOW)
		b.group()
		var lamp := []
		var u2 := []
		for q: Array in [[0.2, 0.005], [0.238, 0.05], [0.317, 0.05], [0.355, 0.005]]:
			lamp.append([B.call(0.5 - float(q[1]), q[0], 0.003), B.call(0.5, q[0], 0.0085), B.call(0.5 + float(q[1]), q[0], 0.003)])
			u2.append([Vector2(0.66, 0), Vector2(0.66, 0), Vector2(0.66, 0)])
		Q.sheet(b, lamp, [], u2, [], (B.call(0.5, 0.3, 0.02) as Vector3) - (B.call(0.5, 0.3, 0.0) as Vector3))
		b.paint(Color(0, 0, 0), Mat.P_GLOW)
		Q.trace(b, B, [Vector2(0.5, 0.17), Vector2(0.585, 0.225), Vector2(0.585, 0.33), Vector2(0.5, 0.385), Vector2(0.415, 0.33), Vector2(0.415, 0.225), Vector2(0.5, 0.17)], 0.0028, 0.62, [], 0.003, 0.0, 0.06)
		Q.trace(b, B, [Vector2(0.5, 0.385), Vector2(0.5, 0.62), Vector2(0.4, 0.68), Vector2(0.4, 0.84)], 0.0028, 0.72, [3], 0.003, 0.0085)
		Q.trace(b, B, [Vector2(0.5, 0.5), Vector2(0.66, 0.56), Vector2(0.66, 0.74)], 0.0028, 0.77, [2], 0.003, 0.0085)
		Q.trace(b, B, [Vector2(0.415, 0.28), Vector2(0.26, 0.34), Vector2(0.26, 0.52)], 0.0028, 0.68, [2], 0.003, 0.0085)
		Q.trace(b, B, [Vector2(0.585, 0.28), Vector2(0.74, 0.34), Vector2(0.74, 0.45)], 0.0028, 0.68, [2], 0.003, 0.0085)
	return b.commit()

# [x from, x to, half way round, off the arm, how much its lower edge flares]
const LAMES := [[0.44, 0.528, 1.35, 0.031, 0.024], [0.388, 0.474, 1.42, 0.041, 0.024], [0.335, 0.422, 1.5, 0.051, 0.022]]

# The pauldron's cap, swept up to a lip at his neck.
static func _cap(u: float, v: float, h: float, s: float) -> Vector3:
	var phi := lerpf(-1.72, 1.62, u)
	var pu := pow(absf(u - 0.5) * 2.0, 2.0)
	var x := lerpf(0.168 + 0.058 * pu * pu, 0.372 - 0.035 * pu * pu, v)
	var d := 0.047 + 0.026 * sin(PI * (0.12 + 0.8 * v)) + 0.008 * pow(1.0 - v, 3.0) + h
	return M.arm_point(s, x, phi, d)


static func _bracer(u: float, v: float, h: float, s: float) -> Vector3:
	var a := (u - 0.5) * 2.0
	var half := lerpf(1.2, 0.98, smoothstep(0.0, 0.75, v)) + 0.16 * smoothstep(0.8, 1.0, v)
	var phi := 0.42 + a * half
	var x := lerpf(0.612 + 0.075 * pow(absf(a), 1.4), 0.992 - 0.02 * a * a, v)
	var d := 0.031 + 0.022 * pow(1.0 - v, 2.5) + 0.013 * smoothstep(0.75, 1.0, v) + 0.006 * (1.0 - absf(a)) + h
	return M.arm_point(s, x, phi, d)


# ================================================================ below the belt: long split coat, side tails, front flaps, front panel


static func _r(th: float, y: float, hw: float, hd: float, off: float) -> Vector3:
	var c := cos(th)
	var sn := sin(th)
	return Vector3(signf(sn) * pow(absf(sn), 0.92) * (hw + off), y, signf(c) * pow(absf(c), 0.92) * (hd + off) - 0.004)


static func _coat(u: float, v: float, h: float) -> Vector3:
	var p := _coat_at(u, v)
	if h != 0.0:
		var n := (_coat_at(u + 0.004, v) - _coat_at(u - 0.004, v)).cross(_coat_at(u, v + 0.02) - _coat_at(u, v - 0.02)).normalized()
		p += (n if n.dot(Vector3(p.x, 0.0, p.z)) > 0.0 else -n) * h
	return p

# How the front of the coat runs at its hem, by the angle round him: [angle, x, z]. A broad panel faces forward beside each leg, then
# turns back round the corner. (His legs, a little apart as he stands, carry it out from here.)
const COAT_HEM := [[0.5, 0.216, 0.276], [0.75, 0.302, 0.276], [0.95, 0.374, 0.255], [1.12, 0.418, 0.204], [1.32, 0.426, 0.122], [1.55, 0.398, 0.012]]
const COAT_FRONT := 0.52


static func _coat_at(u: float, v: float) -> Vector3:
	var th := lerpf(COAT_FRONT, TAU - COAT_FRONT, u)
	var a := absf(wrapf(th, -PI, PI))
	var hem := 0.47 - 0.13 * exp(-pow((a - 0.74) / 0.34, 2.0)) + 0.012 * sin(th * 6.0)
	hem += 0.085 * maxf(1.0 - (PI - a) / 0.17, 0.0)                     # (split at the middle of his back)
	var y := lerpf(1.32, hem, v)
	# (narrower at his sides and back than it is seen: his legs, a little apart as he stands, carry it out)
	var hw := lerpf(0.226, 0.53 - 0.17 * smoothstep(0.85, 1.7, a), pow(v, 0.94))
	var hd := lerpf(0.166, 0.33, pow(v, 0.95))
	var f := v * smoothstep(1.2, 1.6, a) * (0.024 * sin(th * 9.0 + 0.8) + 0.012 * sin(th * 17.0 + 2.0))
	f -= 0.03 * v * exp(-pow((PI - a) / 0.09, 2.0))
	var p := _r(th, y, hw, hd, f)
	var k := smoothstep(1.55, 1.3, a)
	if k > 0.0:
		var w := pow(v, 0.94)
		var top := _r(th, y, 0.226, 0.166, 0.0)
		var low := Vector3(_col3(COAT_HEM, 1, a) * signf(p.x), y, _col3(COAT_HEM, 2, a) + 0.007 * sin(a * 11.0) * v)
		p = p.lerp(top.lerp(low, w), k)
	return p


static func _col3(t: Array, k: int, x: float) -> float:
	var key := "col3_%d" % k
	if not _cache.has(key):
		_cache[key] = t.map(func(r): return [r[0], r[k]])
	return K.curve(_cache[key], x)

# (v 0 at his side .. 1 the outer end, u 0 the top edge .. 1 the lower)
static func _tail(u: float, v: float, h: float, s: float) -> Vector3:
	var top: Vector3 = _path(TAIL_TOP, v)
	var low: Vector3 = _path(TAIL_LOW, v)
	var p := top.lerp(low, u)
	p.z += 0.02 * sin(u * 8.0 + v * 2.0) * v + 0.03 * sin(PI * u) * v + h
	return Vector3(p.x * s, p.y, p.z)

const TAIL_TOP := [Vector3(0.2, 1.31, 0.02), Vector3(0.36, 1.26, -0.02), Vector3(0.49, 1.17, -0.05), Vector3(0.585, 1.05, -0.05), Vector3(0.63, 0.955, -0.02)]
const TAIL_LOW := [Vector3(0.2, 0.93, 0.02), Vector3(0.3, 0.95, 0.0), Vector3(0.4, 0.91, -0.02), Vector3(0.475, 0.835, -0.01), Vector3(0.52, 0.745, 0.03)]


static func _flap(u: float, v: float, h: float, s: float) -> Vector3:
	var th := lerpf(0.4 + 0.06 * v, lerpf(1.25, 1.2, v), u)
	var y := lerpf(1.32, 0.905 - 0.065 * u + 0.03 * sin(u * PI), v)
	var hw := lerpf(0.236, 0.318, pow(v, 0.95))
	var hd := lerpf(0.172, 0.222, pow(v, 0.95))
	var p := _r(th, y, hw, hd, h + 0.011 * v * sin(u * 11.0 + 0.5) + 0.006)
	return Vector3(p.x * s, p.y, p.z)


static func _panel(u: float, v: float, h: float) -> Vector3:
	var a := (u - 0.5) * 2.0
	var bot := 0.672 + 0.088 * absf(a)
	var y := lerpf(1.33, bot, v)
	var x := a * lerpf(0.088, 0.104, smoothstep(0.0, 0.8, v))
	var z := lerpf(0.192, 0.238, smoothstep(0.0, 0.75, v)) - 0.9 * x * x + 0.0045 * sin(a * 6.0 + 0.7) * v
	return Vector3(x, y, z + h)


static func _skirts_mesh() -> ArrayMesh:
	var b := K.Bag.new()
	b.use(_skirt_weights)
	b.paint(Color.WHITE, Mat.P_CLOTH)
	Q.plate(b, _coat, 50, 9, {"thick": 0.011, "rim": 0.0045, "rw": 0.011, "edges": [1, 1, 0, 1], "g": 0.25})
	for s: float in [-1.0, 1.0]:
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return _tail(u, v, h, s), 6, 8, {"thick": 0.01, "rim": 0.0045, "rw": 0.011, "edges": [1, 1, 0, 1], "g": 0.25})
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return _flap(u, v, h, s), 9, 5, {"thick": 0.01, "rim": 0.0045, "rw": 0.0095, "edges": [1, 1, 0, 1], "g": 0.5})
	# (the front panel goes with both legs at once, only a little more with the nearer one, so it lifts over a knee but isn't pulled wide)
	var with_both := func(p: Vector3) -> Dictionary: return _skirt_weights(Vector3(p.x * 0.2, p.y, p.z))
	b.use(with_both)
	Q.plate(b, _panel, 6, 7, {"thick": 0.011, "rim": 0.0052, "rw": 0.0105, "edges": [1, 1, 0, 1], "g": 0.75})
	# ---- the red lines
	b.paint(Color(0, 0, 0), Mat.P_GLOW)
	# down the front panel: two lines that meet at a node and part again
	for s: float in [-1.0, 1.0]:
		var X := func(x: float) -> float: return 0.5 + 0.5 * s * x
		Q.trace(b, _panel, [Vector2(X.call(0.62), 0.12), Vector2(X.call(0.62), 0.27), Vector2(X.call(0.0), 0.405)], 0.0028, 0.5, [], 0.003, 0.0, 0.05)
		Q.trace(b, _panel, [Vector2(X.call(0.0), 0.405), Vector2(X.call(0.42), 0.47), Vector2(X.call(0.42), 0.655)], 0.0028, 0.66, [2] if s < 0.0 else [0, 2], 0.003, 0.0095, 0.05)
		Q.trace(b, _panel, [Vector2(X.call(0.42), 0.53), Vector2(X.call(0.66), 0.565), Vector2(X.call(0.66), 0.605)], 0.0024, 0.72, [2], 0.003, 0.007, 0.05)
	b.use(_skirt_weights)
	# down each front of the long coat
	for s: float in [-1.0, 1.0]:
		var U := func(x: float) -> float: return x if s > 0.0 else 1.0 - x
		Q.trace(b, _coat, [Vector2(U.call(0.047), 0.3), Vector2(U.call(0.047), 0.47), Vector2(U.call(0.068), 0.52), Vector2(U.call(0.068), 0.66), Vector2(U.call(0.045), 0.72), Vector2(U.call(0.045), 0.86)], 0.0031, 0.7, [0, 3, 5], 0.003, 0.0105, 0.05)
		Q.trace(b, _coat, [Vector2(U.call(0.068), 0.58), Vector2(U.call(0.1), 0.63), Vector2(U.call(0.1), 0.79)], 0.0031, 0.85, [2], 0.003, 0.0105, 0.05)
		Q.trace(b, _coat, [Vector2(U.call(0.047), 0.4), Vector2(U.call(0.085), 0.45), Vector2(U.call(0.085), 0.5)], 0.0028, 0.75, [2], 0.003, 0.009, 0.05)
		var TL := func(u: float, v: float, h: float) -> Vector3: return _tail(u, v, h, s)
		Q.trace(b, TL, [Vector2(0.62, 0.4), Vector2(0.62, 0.62), Vector2(0.42, 0.7), Vector2(0.42, 0.88)], 0.0029, 0.65, [3], 0.003, 0.0095, 0.05)
		Q.trace(b, TL, [Vector2(0.62, 0.55), Vector2(0.78, 0.63), Vector2(0.78, 0.84)], 0.0029, 0.7, [2], 0.003, 0.0095, 0.05)
	return b.commit()


# ================================================================ trousers, knee plates, greaves, boots


static func _leg_d(y: float, a: float) -> float:
	var d := 0.012 + 0.017 * exp(-pow((y - 0.88) / 0.1, 2.0)) - 0.003 * smoothstep(0.66, 0.56, y)
	d += 0.005 * sin(y * 74.0 + 2.0 * sin(a + 0.4)) * exp(-pow((y - 0.82) / 0.08, 2.0))
	return d + 0.0035 * sin(a * 5.0 + y * 12.0) * smoothstep(0.68, 0.8, y)


const LEG_YS := [1.12, 1.05, 0.98, 0.92, 0.88, 0.855, 0.83, 0.805, 0.78, 0.755, 0.72, 0.67, 0.62, 0.57, 0.5]


static func _legs_mesh() -> ArrayMesh:
	var b = _bag()
	b.paint(Color(1, 0, 0), Mat.P_TROUSER)
	M.torso(b, 16, 1.0, 0.009, M.CROTCH_Y, M.TROUSER_TOP)
	for s: float in [-1.0, 1.0]:
		b.paint(Color(1, 0, 0), Mat.P_TROUSER)
		var rows := []
		for y: float in LEG_YS:
			var row := []
			for j in 17:
				var a := TAU * (j % 16) / 16.0
				row.append(M.leg_point(s, y, a, _leg_d(y, a)))
			rows.append(row)
		b.group()
		Q.sheet(b, rows, [], [], [], (rows[8][8] as Vector3) - M.leg_center(s, 0.78))
		# the boot: a turned-down leather top, the shaft (its straps painted), the foot
		b.paint(Color.WHITE, Mat.P_LEATHER)
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
			var a := PI + u * TAU
			return M.leg_point(s, lerpf(0.548, 0.452 - 0.02 * cos(a * 2.0), v), a, 0.0122 + 0.0028 * v + h), 16, 1, {"thick": 0.01, "rim": 0.002, "rw": 0.007, "edges": [0, 0, 1, 1], "bl": 1.0})
		b.paint(Color(1, 0, 1), Mat.P_BOOT)
		rows = []
		for i in 8:
			var y := lerpf(0.47, 0.1, i / 7.0)
			var row := []
			for j in 17:
				row.append(M.leg_point(s, y, TAU * (j % 16) / 16.0, 0.0115 + 0.009 * smoothstep(0.2, 0.1, y)))
			rows.append(row)
		b.group()
		Q.sheet(b, rows, [], [], [], (rows[4][8] as Vector3) - M.leg_center(s, 0.26))
		b.group()
		b.paint(Color(1, 0, 0), Mat.P_BOOT)
		M.foot(b, s, 0.0145)
		b.paint(Color(1, 1, 0), Mat.P_BOOT)
		b.group()
		var sole := []
		for k in 2:
			var row := []
			for j in 25:
				var a := TAU * (j % 24) / 24.0
				var z := 0.05 + cos(a) * 0.182
				var w := lerpf(0.05, 0.066, smoothstep(-0.1, 0.1, z)) * pow(absf(sin(a)), 0.7) * signf(sin(a))
				row.append(Vector3(M.HIP_X * s + w, 0.018 if k == 0 else -0.004, z))
			sole.append(row)
		Q.sheet(b, sole, [], [], [], (sole[0][12] as Vector3) - Vector3(M.HIP_X * s, 0.01, 0.05))
		# ---- the greave: a long plate close down the shin, two lames at the ankle
		b.paint(Color.WHITE, Mat.P_METAL)
		for l: Array in [[0.155, 0.092, 1.3, 0.0195, 0.013], [0.205, 0.14, 1.26, 0.0192, 0.008]]:
			Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
				var a := (u - 0.5) * 2.0
				return M.leg_point(s, lerpf(float(l[0]), float(l[1]) + 0.02 * a * a, v), a * float(l[2]), float(l[3]) + float(l[4]) * v * (0.5 + 0.5 * cos(a * 1.3)) + h), 8, 2, {"thick": 0.012, "rim": 0.0036, "rw": 0.008, "g": 0.5, "edges": [1, 1, 0, 1]})
		var G := func(u: float, v: float, h: float) -> Vector3:
			var a := (u - 0.5) * 2.0
			var y := lerpf(0.515 - 0.05 * absf(a), 0.185 + 0.012 * a * a, v)
			return M.leg_point(s, y, a * lerpf(1.24, 1.1, v), 0.018 + 0.0055 * (1.0 - absf(a)) + 0.003 * pow(1.0 - v, 3.0) + h)
		Q.plate(b, G, 9, 8, {"thick": 0.013, "rim": 0.004, "rw": 0.0095, "rolled": true})
		_gem(b, G, 0.5, 0.33, 0.019, 0.027)
		_gem(b, G, 0.5, 0.75, 0.0115, 0.0085)
		# ---- the knee: a shield close over it, a little ridge down it, the big stone in the middle
		b.paint(Color.WHITE, Mat.P_METAL)
		var N := func(u: float, v: float, h: float) -> Vector3:
			var a := (u - 0.5) * 2.0
			var w := K.curve([[0.0, 0.58], [0.2, 0.96], [0.45, 1.1], [0.72, 0.95], [1.0, 0.42]], v)
			var y := lerpf(0.752 - 0.035 * absf(a), 0.512 + 0.045 * absf(a), v)
			return M.leg_point(s, y, a * w, 0.0188 + 0.009 * sin(PI * (0.1 + 0.8 * v)) + 0.0055 * (1.0 - absf(a)) + h)
		Q.plate(b, N, 9, 8, {"thick": 0.014, "rim": 0.005, "rw": 0.0115, "rolled": true})
		_gem(b, N, 0.5, 0.47, 0.0235, 0.033)
	return b.commit()

# A diamond-cut purple stone in a gold mount on a plate P at (u, v): half width, half height.
static func _gem(b, P: Callable, u: float, v: float, hw: float, hh: float) -> void:
	var c: Vector3 = P.call(u, v, 0.004)
	var T := Q.frame(c, (P.call(u, v, 0.02) as Vector3) - c)
	T.basis = T.basis * Basis.from_scale(Vector3(hw, hh, 1.0))
	b.paint(Color(0, 1, 0), Mat.P_STEEL)
	Q.lathe(b, T, [[1.36, -0.012], [1.36, 0.0], [1.26, 0.0055], [1.1, 0.0065], [1.0, 0.002]], 4, true)
	b.paint(Color.WHITE, Mat.P_GEM)
	Q.lathe(b, T, [[1.04, 0.001], [0.92, 0.0065], [0.46, 0.0135], [0.0, 0.0135]], 4, true)
