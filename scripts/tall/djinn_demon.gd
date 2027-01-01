# The Cursed Djinn (demon): a big, blue, bald man in sunglasses, a curse cracking his skin and his irons still on him. On
# the shared men's figure (tall_figure_m.gd, M), so his head, upper and lower mix with every other man's:
#   - his head (djinn_demon_head.gd): bald, blue, grinning on one side, black wraparound glasses;
#   - a heavy sleeveless coat of black leather, open over his bare chest, a high stiff collar, split tails behind, steel
#     studs down its edges; leather caps on the shoulders, three lames of torch-blued iron welded over the left one;
#   - a bandolier of glass vials of glittering powder across his chest; bare arms, the curse's cracks over the right one;
#   - a broken iron shackle on each wrist, mended with an ugly weld, a few links of its chain still on it (ShackleChain);
#   - wide indigo trousers into steel-capped boots, a wide belt with powder pouches (djinn_demon_gear.gd);
#   - his crown (djinn_demon_crown.gd, "horns_torch"): thick iron horns cut off with a torch, the cuts still glowing;
#   - leather wings on riveted iron struts (djinn_demon_wings.gd).
# What it is all made of: djinn_demon_look.gd. The coat's skirt hangs on Krampus's four coat panels (krampus.gd CoatPanels)
# and is fitted out over a full skirt from another set (over_fit.gd). Model space at rest (tall_kit.gd).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const Q = preload("res://scripts/tall/djinn_demon_look.gd")
const H = preload("res://scripts/tall/djinn_demon_head.gd")
const GEAR = preload("res://scripts/tall/djinn_demon_gear.gd")
const HORNS = preload("res://scripts/tall/djinn_demon_crown.gd")
const WINGS = preload("res://scripts/tall/djinn_demon_wings.gd")
const ST = preload("res://scripts/tall/lantern_guide_staff.gd")
const KR = preload("res://scripts/tall/krampus.gd")
const OverFit = preload("res://scripts/tall/over_fit.gd")

const NAME := "DjinnDemon"
const LABEL := "Cursed Djinn"
const ROLE := "demon"
const CROWN := "horns_torch"
const CROWN_LABEL := "Torch-cut"
const PALETTE := {"skin": Q.SKIN}

# How much of the animated leg swing he keeps under the long coat, standing and crouched (gown_modifier.gd).
const LEG_SWING := {
	"keep": {"upperleg.l": 0.88, "upperleg.r": 0.88, "lowerleg.l": 0.9, "lowerleg.r": 0.9},
	"crouched": {"upperleg.l": 0.55, "upperleg.r": 0.55, "lowerleg.l": 0.7, "lowerleg.r": 0.7},
}

# The curse's cracks on his right arm and chest: [how wide, then points]. Arm: (x out, round from the top to his front);
# chest: (height, x).
const ARM_CRACKS := [
	[1.0, Vector2(0.33, 0.35), Vector2(0.385, 0.75), Vector2(0.43, 0.55), Vector2(0.475, 1.05), Vector2(0.53, 0.85), Vector2(0.575, 1.2), Vector2(0.64, 0.95), Vector2(0.70, 1.15), Vector2(0.755, 0.8)],
	[0.75, Vector2(0.43, 0.55), Vector2(0.47, 0.1), Vector2(0.52, -0.1), Vector2(0.55, -0.55)],
	[0.7, Vector2(0.385, 0.75), Vector2(0.40, 1.35), Vector2(0.45, 1.65), Vector2(0.475, 2.1)],
	[0.55, Vector2(0.53, 0.85), Vector2(0.57, 0.4), Vector2(0.61, 0.35)],
	[0.5, Vector2(0.64, 0.95), Vector2(0.69, 0.5), Vector2(0.735, 0.35)],
]
const CHEST_CRACKS := [
	[1.0, Vector2(1.80, -0.155), Vector2(1.77, -0.115), Vector2(1.785, -0.085), Vector2(1.745, -0.06), Vector2(1.75, -0.03), Vector2(1.715, -0.014)],
	[0.7, Vector2(1.785, -0.085), Vector2(1.825, -0.07), Vector2(1.845, -0.045), Vector2(1.885, -0.05)],
	[0.75, Vector2(1.77, -0.115), Vector2(1.72, -0.10), Vector2(1.695, -0.075), Vector2(1.65, -0.085), Vector2(1.62, -0.065)],
]

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(PALETTE["skin"])
	var panels: bool = KR.CoatPanels.ensure_bones(sk)    # (before the first K.put makes the skin)
	match slot:
		"head":
			H.add(sk, role, skin)
		"upper":
			K.put(sk, "DjinnDemon_Bare", _bare_mesh(), _bare_mat(skin))
			K.put(sk, "DjinnDemon_Body", _body_mesh(), Q.gear())
			K.put(sk, "DjinnDemon_Coat", KR.CoatPanels.remapped(_coat_mesh(), sk, panels), Q.gear(true))
			if panels:
				var cp: SkeletonModifier3D = CoatSwing.new()
				cp.name = "CoatPanels"
				sk.add_child(cp)
			var swing: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			swing.name = "CoatStride"
			swing.keep = LEG_SWING["keep"]
			swing.crouched = LEG_SWING["crouched"]
			sk.add_child(swing)
			for side: float in [-1.0, 1.0]:
				_hang_chain(sk, side)
			# (over another set's gown the coat is pushed out over the skirt)
			var fit := CoatFit.new()
			fit.name = "DjinnDemon_OverFit"
			sk.add_child(fit)
		"lower":
			K.put(sk, "DjinnDemon_Legs", GEAR.legs_mesh(), Q.gear())


static func hull() -> PackedVector3Array:
	return H.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return HORNS.crown(hull_pts)


static func wings(_skin := "") -> Node3D:
	return WINGS.wings()


# Every shader he is drawn with (fx_warmup.gd).
static func materials() -> Array:
	return [H.material(Q.SKIN), _bare_mat(Q.SKIN), Q.gear(), Q.gear(true), HORNS.material()] + WINGS.materials()


# ================================================================ his bare chest and arms

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# What he has on the shared figure's chest: a deeper shelf of muscle, a ridged belly (metres out).
static func _muscle(y: float, x: float) -> float:
	var ax := absf(x)
	var lo := M.PEC_LO + 0.045 * smoothstep(0.07, 0.19, ax)
	var d := 0.0115 * smoothstep(lo - 0.012, lo + 0.026, y) * smoothstep(1.855, 1.765, y) * smoothstep(0.158, 0.11, ax) * smoothstep(0.0, 0.026, ax)
	var b := smoothstep(1.385, 1.43, y) * smoothstep(1.6, 1.572, y)
	d += b * 0.0052 * smoothstep(0.094, 0.07, ax)
	d -= b * (0.0042 * g(ax, 0.009) + 0.0038 * smoothstep(0.086, 0.066, ax) * (g(y - 1.543, 0.0085) + g(y - 1.478, 0.0085)))
	return d


# A point on his chest at height y and x, d off it; past the front of the shoulder it goes on out and back.
static func fc(x: float, y: float, d: float) -> Vector3:
	var ax := absf(x)
	var a := M.front_a(y, minf(ax, 0.15) * signf(x))
	var p := M.torso_point(y, a, 0.0) + M.torso_normal(y, a, 0.0) * (d + _muscle(y, minf(ax, 0.15)))
	if ax > 0.15:
		p.x += (ax - 0.15) * signf(x)
		p.z -= pow(ax - 0.15, 2.0) * 7.0
	return p


# His arms are thicker than the figure's all round, most in the shoulder, the biceps and the back of the arm.
static func _arm_d(x: float, phi: float) -> float:
	var on := smoothstep(0.21, 0.33, x)
	var d := 0.0055 * smoothstep(0.985, 0.9, x)
	d += 0.0105 * g(M._ang(phi, 0.15), 1.0) * g(x - 0.335, 0.07)
	d += 0.0155 * g(M._ang(phi, PI * 0.5), 0.72) * g(x - 0.475, 0.07)
	d += 0.0135 * g(M._ang(phi, -2.05), 0.8) * g(x - 0.45, 0.085)
	d += 0.0105 * g(M._ang(phi, 0.5), 0.9) * g(x - 0.725, 0.065) + 0.0085 * g(M._ang(phi, -2.3), 0.9) * g(x - 0.725, 0.075)
	# the lines between them: under the shoulder's cap, along the arm between biceps and triceps, in the elbow's crook
	d -= 0.0052 * g(x - 0.402 - 0.03 * cos(phi), 0.013) * smoothstep(-0.6, 0.3, cos(phi))
	d -= 0.0045 * g(M._ang(phi, PI), 0.3) * g(x - 0.47, 0.09)
	d -= 0.0035 * g(M._ang(phi, 0.45), 0.25) * g(x - 0.49, 0.07)
	d -= 0.004 * g(M._ang(phi, PI * 0.5), 0.8) * g(x - 0.615, 0.018)
	return d * on


static func arm(side: float, x: float, phi: float, d := 0.0) -> Vector3:
	return M.arm_point(side, x, phi, _arm_d(x, phi) + d)


# The top of his chest runs up round the foot of his neck in one curve and goes in under its skin there, so nearly level
# with it that no line shows.
static func _to_neck(p: Vector3, y: float) -> Vector3:
	if y < 1.84:
		return p
	var zc := M.neck_zc(y)
	var v := Vector2(p.x, p.z - zc)
	var a := atan2(v.y, v.x)
	var q := M.neck_point(y, a)
	var neck := Vector2(q.x, q.z - zc).length() * H._neck_k(y, -sin(a))
	var r := v.length()
	var want := neck + 0.003
	var h := clampf(0.5 + 0.5 * (r - want) / 0.03, 0.0, 1.0)
	var to := lerpf(want, r, h) + 0.03 * h * (1.0 - h) * smoothstep(1.84, 1.87, y)
	to = lerpf(to, neck + lerpf(0.003, -0.004, smoothstep(1.905, 1.940, y)), smoothstep(1.892, 1.926, y))
	v *= to / maxf(r, 1e-4)
	return Vector3(v.x, p.y, zc + v.y)


static func _bare_mat(skin: String) -> ShaderMaterial:
	if not _cache.has("segs"):
		var s := Q.forks(ARM_CRACKS, func(x: float, phi: float) -> Vector3: return arm(-1.0, x, phi), 0.0031)
		s.append_array(Q.forks(CHEST_CRACKS, func(y: float, x: float) -> Vector3: return fc(x, y, 0.0), 0.0026))
		_cache["segs"] = s
	return Q.skin("body", skin, _cache["segs"])


static func _bare_mesh() -> ArrayMesh:
	if _cache.has("bare"):
		return _cache["bare"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color(1, 0, 1, 0.5), Q.P_SKIN)
	M.use_bones(1.0)
	# the chest, from under his belt up into the neck's sheath
	var rows := []
	var ys := []
	var y := 1.355
	while y < 1.945:
		ys.append(y)
		y += lerpf(0.0155, 0.0085, smoothstep(1.80, 1.87, y))
	for yy: float in ys:
		var row := []
		for j in 31:
			var u := j / 15.0 - 1.0
			var th := 1.5 * signf(u) * pow(absf(u), 1.25)
			var a := PI * 0.5 - th
			var p := M.torso_point(yy, a, 0.0)
			row.append(_to_neck(p + M.torso_normal(yy, a, 0.0) * (_muscle(yy, p.x) - M._root_dip(yy, a) * 1.4), yy))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z))
	# the arms
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 0, 1, 0.5), Q.P_SKIN)
		var xs := []
		var x := 0.195          # (from under the shoulder caps)
		while x < 0.985:
			xs.append(x)
			x += lerpf(0.026, 0.0165, maxf(maxf(g(x - 0.4, 0.05), g(x - 0.62, 0.05)), g(x - 0.97, 0.03)))
		xs.append(0.985)
		var base: int = b.v.size()
		var rings := []
		for xx: float in xs:
			var ring := []
			for j in 18:
				ring.append(arm(side, xx, TAU * j / 18.0))
			rings.append(ring)
		b.tube(rings, false)
		for i in xs.size():
			for j in 18:
				var xx: float = xs[i]
				var phi := TAU * j / 18.0
				var li := 1.0 - 0.22 * g(xx - 0.402 - 0.03 * cos(phi), 0.015) * smoothstep(-0.6, 0.3, cos(phi)) - 0.2 * g(M._ang(phi, 0.45), 0.3) * g(xx - 0.49, 0.07) \
						- 0.25 * g(M._ang(phi, PI * 0.5), 0.7) * g(xx - 0.615, 0.016) - 0.25 * g(M._ang(phi, PI), 0.6) * smoothstep(0.5, 0.3, xx)
				b.col[base + i * 18 + j] = Color(li, 0.55 * g(M._ang(phi, -PI * 0.5), 0.7) * g(xx - 0.632, 0.025), 1, 0.5)
		_hand(b, side)
	M.use_bones(0.0)
	_cache["bare"] = b.commit()
	return _cache["bare"]


# His hands: big, easy, half closed (each finger's bend at its three knuckles, degrees; its spread).
const BENDS := [Vector3(18, 30, 18), Vector3(24, 36, 20), Vector3(28, 40, 22), Vector3(32, 42, 24)]
const SPREAD := [7.0, 2.0, -3.0, -8.0]
const HAND_D := 0.0036


static func _hand(b, side: float) -> void:
	# (the palm by the body's own rule, so it bends with the end of the arm it grows out of)
	b.use(M.rule())
	b.group()
	b.paint(Color(0.96, 0.1, 1, 0.5), Q.P_SKIN)
	var pb: int = b.v.size()
	ST.palm(b, side, HAND_D, 0.002)
	for i in range(pb, b.v.size()):
		# the back of it: sinews fanning to four knuckles, hollow between
		var p: Vector3 = b.v[i]
		if p.y > M.ARM_Y:
			var t := clampf((absf(p.x) - 0.99) / 0.09, 0.0, 1.0)
			var z := (p.z - ST.hand_z0()) / lerpf(0.03, 0.0385, t)
			var ridge := cos(z * TAU * 1.5 + PI)
			var far := smoothstep(0.1, 1.0, t)
			b.v[i].y += (0.0018 * far + 0.0026 * g(t - 0.9, 0.16)) * ridge * smoothstep(1.2, 0.9, absf(z))
			b.v[i].y -= 0.0085 * smoothstep(1.074, 1.085, absf(p.x))      # (rounded off over the fingers' roots)
			b.col[i] = Color(1.0 - 0.34 * maxf(-ridge, 0.0) * far, 0.6 * g(t - 0.93, 0.12) * maxf(ridge, 0.0) + 0.08, 1, 0.5)
		else:
			# the palm: shaded into its cup
			var z := (p.z - ST.hand_z0()) / 0.04
			b.col[i] = Color(0.98 - 0.30 * g(absf(p.x) - 1.045, 0.035) * g(z, 0.6), 0.16, 1, 0.5)
	b.use(["hand.r" if side < 0.0 else "hand.l"])
	var tr := ST.thumb_root(side)
	for f in 5:
		if f == 4:
			b.use(M.rule())      # (the thumb grows out of the wrist's end of the palm)
		b.group()
		b.paint(Color(1, 0, 1, 0.5), Q.P_FINGER)
		var base: int = b.v.size()
		var j: Array
		var r: float
		if f < 4:
			j = ST.curled(side, f, BENDS[f], SPREAD[f])
			r = float(ST.FINGER_R[f]) + HAND_D * 0.75
			ST.digit(b, j, r, Vector3(0, 1, 0))
		else:
			var tl: Array = ST.THUMB_LEN
			var j1 := tr + Vector3(0.68 * side, -0.4, 0.62).normalized() * float(tl[0])
			var j2 := j1 + Vector3(0.8 * side, -0.5, 0.25).normalized() * float(tl[1])
			var j3 := j2 + Vector3(0.74 * side, -0.66, 0.02).normalized() * float(tl[2])
			j = [tr, j1, j2, j3]
			r = ST.THUMB_R + HAND_D * 0.75
			ST.digit(b, j, r, Vector3(-0.3 * side, 1, 0.4).normalized())
		for i in range(base, b.v.size()):
			var t: float = b.uv[i].y
			if t < 0.13:
				# (its root drawn in, so its end stays inside the hand however far it is bent)
				var root := (j[0] as Vector3) - Vector3(0.010 * side, 0.003, 0)
				b.v[i] = b.v[i].lerp(root, 0.62 if t < 0.05 else 0.16)
			b.col[i] = Color(1.0, 0.35 * maxf(g(t - 0.43, 0.06), g(t - 0.71, 0.05)) + 0.15 * smoothstep(0.75, 1.0, t), 1, 0.5)
		# the nail, a dark plate let into the last joint
		var tip: Vector3 = j[3]
		var d := (tip - (j[2] as Vector3)).normalized()
		var up := Vector3(0, 1, 0) if f < 4 else Vector3(-0.1 * side, 0.55, 0.85)
		up = (up - d * up.dot(d)).normalized()
		var s := d.cross(up)
		var c := tip - d * 0.0115 + up * r * 0.5
		var rows := []
		for i in 4:
			var row := []
			for k in 5:
				var u := k / 2.0 - 1.0
				var t := i / 3.0
				row.append(c + d * (t * 0.0135 * (1.0 - 0.2 * u * u) - 0.0015) + s * u * r * 0.60 + up * (r * (0.375 - 0.26 * u * u - 0.16 * t * t) - 0.0006))
			rows.append(row)
		b.group()
		b.paint(Color(1, 0, 1, 0.5), Q.P_NAIL)
		b.grid(rows, func(_p: Vector3) -> Vector3: return up)
	b.use(M.rule())


# ================================================================ the coat

# The skirt's half width and depth by height; how far from his middle the two front edges hang: wide open over his chest,
# wider still over the belt, swept back below.
const SKIRT_W := [[0.24, 0.415], [0.4, 0.386], [0.55, 0.362], [0.7, 0.34], [0.9, 0.315], [1.08, 0.296], [1.24, 0.274], [1.38, 0.25]]
const SKIRT_D := [[0.24, 0.335], [0.4, 0.31], [0.55, 0.284], [0.7, 0.256], [0.9, 0.224], [1.08, 0.206], [1.24, 0.194], [1.38, 0.184]]
const EDGE_X := [[0.24, 0.352], [0.45, 0.316], [0.7, 0.276], [0.95, 0.238], [1.15, 0.208], [1.3, 0.184], [1.42, 0.164], [1.55, 0.142],
		[1.7, 0.130], [1.8, 0.134], [1.86, 0.146], [1.92, 0.156]]
const VENT_Y := 1.16           # the split up the back
static var _edges := {}


static func _coat_d(y: float, th: float) -> float:
	var at := absf(wrapf(th, -PI, PI))
	var side := pow(absf(sin(th)), 1.6)
	return lerpf(0.02, 0.031, smoothstep(1.35, 0.5, at)) * lerpf(1.0, 0.65, smoothstep(1.8, 1.9, y)) + 0.036 * smoothstep(1.74, 1.4, y) * side + 0.01 * smoothstep(1.7, 1.45, y)


static func _coat_plain(y: float, th: float, f: float) -> Vector3:
	var up := Vector3.ZERO
	if y > 1.2:
		var yy := clampf(y, 1.2, 1.905)
		var a := PI * 0.5 - th
		up = M.torso_out(yy, a, _coat_d(y, th) - M._root_dip(yy, a) * 2.5, 1.0)
	var low := smoothstep(1.2, 0.35, y)
	var sk := Vector3(sin(th) * K.curve(SKIRT_W, y) * f, y, -0.01 - 0.014 * low + cos(th) * K.curve(SKIRT_D, y) * f)
	return up.lerp(sk, smoothstep(1.4, 1.24, y)) if y > 1.2 else sk


# The angle round him at which the coat's front edge is EDGE_X out.
static func _edge_th(y: float) -> float:
	var f := y / 0.02
	return lerpf(_edge_at(int(floorf(f))), _edge_at(int(floorf(f)) + 1), f - floorf(f))


static func _edge_at(k: int) -> float:
	if not _edges.has(k):
		var y := k * 0.02
		var want := K.curve(EDGE_X, y)
		var lo := 0.1
		var hi := 1.5
		for i in 14:
			var mid := (lo + hi) * 0.5
			if _coat_plain(y, mid, 1.0).x > want:
				hi = mid
			else:
				lo = mid
		_edges[k] = lo
	return _edges[k]


# Heavy hide hangs in a few broad folds.
static func _fold(th: float, y: float) -> float:
	var s := sin(th * 6.0 + 1.1 * sin(th * 2.0 + 0.7) + 0.4 * sin(y * 4.0 + th))
	var s2 := sin(th * 13.0 + 2.0 * sin(th * 3.0) + y * 2.0)
	return signf(s) * pow(absf(s), 0.8) * 0.82 + s2 * 0.18


static func coat_at(y: float, th: float) -> Vector3:
	return _coat_plain(y, th, 1.0 + _fold(th, y) * 0.07 * smoothstep(1.27, 0.55, y))


static func _hem(th: float) -> float:
	var a := absf(wrapf(th, -PI, PI))
	return 0.345 + 0.05 * smoothstep(1.5, 2.9, a) + 0.01 * sin(th * 9.0) + 0.02 * G.torn(th * 2.6 + 3.0, 5.0)


# How far to each side of his spine the split tails' edges hang.
static func _vent(y: float) -> float:
	return 0.016 + 0.13 * smoothstep(VENT_Y, 0.35, y) if y < VENT_Y else 0.0


# The fit over other sets' clothes, leaving tails out of it: one comes out behind, and measured as if it were a skirt it
# would hold the whole back of the coat out at arm's length.
class CoatFit extends "res://scripts/tall/over_fit.gd":
	func _ready() -> void:
		own = PackedStringArray(["DjinnDemon_Coat"])     # (said here: a copied body's fit has forgotten it)
		prefix = "DjinnDemon_"
		var tails := []
		for n in get_parent().get_children():
			if n is MeshInstance3D and n.visible and str(n.name).contains("Tail"):
				n.visible = false
				tails.append(n)
		super()
		for n in tails:
			n.visible = true


# The coat's panels, the back ones hinged nearer the leather itself: turned about the middle of his hip, as they come, the
# seat of a long coat is lifted into a hump whenever a heel kicks up behind.
class CoatSwing extends KR.CoatPanels:
	const HINGE := Vector3(0, 0, -0.12)

	func _process_modification_with_delta(delta: float) -> void:
		super(delta)
		var sk := get_skeleton()
		if sk == null or _hips < 0 or _b.has(-1) or _legs.size() < 2:
			return
		var to_hips := sk.get_bone_global_rest(_hips).affine_inverse()
		for s in 2:
			var p := to_hips * (sk.get_bone_global_rest(_legs[s][0]).origin + HINGE)
			# (and a little further up than the heel asks: from back there the same turn would leave the boot's sole showing)
			var q := sk.get_bone_pose_rotation(_b[s + 2])
			q = q * Quaternion(Vector3.RIGHT, 0.24 * smoothstep(0.1, 0.9, q.get_euler().x))
			sk.set_bone_pose_rotation(_b[s + 2], q)
			sk.set_bone_pose_position(_b[s + 2], p - Basis(q) * p)


# The body's own weights down to the waist, then the four coat panels (by the stand-in bones CoatPanels.remapped swaps).
# The back ones take over slowly: they swing far up after the heel in a sprint, and what sits over the hip's own joint
# would rise with them as a hump.
static func coat_weights(p: Vector3) -> Dictionary:
	var base := M.body_weights(p)
	if p.y > 1.33 or absf(p.x) > 0.62:
		return base
	var dz := p.z - 0.02
	var a := absf(atan2(p.x, dz))
	var fr := smoothstep(2.05, 1.05, a)
	var h := lerpf(smoothstep(1.25, 0.58, p.y), smoothstep(1.33, 1.02, p.y), smoothstep(2.5, 1.3, a))
	# (the two tails each keep to their own side right up to the split)
	var wide := 0.22 if p.y > VENT_Y or p.z > 0.0 else 0.06
	var sl := smoothstep(-wide, wide, p.x / maxf(Vector2(p.x, dz).length(), 0.001))
	var out := {}
	for k in base:
		out[k] = base[k] * (1.0 - h)
	var st: Array = KR.CoatPanels.STANDINS
	out[st[0]] = h * sl * fr + 0.0001
	out[st[1]] = h * (1.0 - sl) * fr + 0.0001
	out[st[2]] = h * sl * (1.0 - fr) + 0.0001
	out[st[3]] = h * (1.0 - sl) * (1.0 - fr) + 0.0001
	return M._top4(out)


static func _coat_mesh() -> ArrayMesh:
	if _cache.has("coat"):
		return _cache["coat"]
	var b := K.Bag.new()
	b.use(coat_weights)
	var ys := [1.908, 1.895, 1.88, 1.855, 1.81, 1.765, 1.715, 1.65, 1.57, 1.48, 1.4, 1.33, 1.25, VENT_Y + 0.006, VENT_Y - 0.006]
	var nc := 26
	var ns := 12
	b.group()
	b.paint(Color.WHITE, Q.COAT)
	for side: float in [1.0, -1.0]:
		var rows := []
		var uvs := []
		var cols := []
		var vent := []
		for i in ys.size() + ns:
			var row := []
			var u := []
			var cc := []
			var arc := 0.0
			for j in nc + 1:
				var s := float(j) / nc
				var hy := _hem(lerpf(_edge_th(0.5), PI, s) * side)
				var y: float = ys[i] if i < ys.size() else lerpf(ys[-1], hy, pow((i - ys.size() + 1.0) / ns, 0.95))
				var e := _edge_th(y)
				var far := PI - atan2(_vent(y), K.curve(SKIRT_D, y))
				s -= 0.10 * sin(TAU * s) / TAU        # (columns closer together by the edges)
				var th := lerpf(e, far, s) * side
				# (up by the neck the front edge is cut lower, out of sight under the collar)
				var yt := minf(y, lerpf(1.874 - 0.004 * i, 2.0, smoothstep(0.02, 0.34, s))) if i < 3 else y
				var p := coat_at(yt, th)
				if j > 0:
					arc += p.distance_to(row[j - 1])
				row.append(p)
				u.append(Vector2(arc, y))
				var li := 0.7 + 0.34 * _fold(th, y) * smoothstep(1.32, 0.95, y) + 0.2 * smoothstep(1.0, 1.35, y)
				cc.append(Color(li, 0, clampf((y - hy) / 0.3, 0.0, 1.0), 1))
			rows.append(row)
			uvs.append(u)
			cols.append(cc)
			if i >= ys.size() - 1:
				vent.append(row[nc])
		G.grid_c(b, rows, cols, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.01), false, uvs)
		# a thick rolled edge down the front, along the hem and up the split
		var path := []
		for i in rows.size():
			if (rows[i][0] as Vector3).y < 1.86:
				path.append(rows[i][0])
		for j in range(1, nc):
			path.append(rows[-1][j])
		vent.reverse()
		path.append_array(vent)
		var c: int = b.cur_grp
		b.paint(Color(0.95, 0, 0), Q.LEATHER)
		G.cord(b, path, 0.0068, 6)
		b.cur_grp = c
		b.paint(Color.WHITE, Q.COAT)
		# steel studs inside the front edge
		for k in 13:
			var y := 1.60 - 0.094 * k
			var th := (_edge_th(y) + 0.107) * side
			var n := Vector3(sin(th), 0, cos(th)).normalized()
			Q.rivet(b, coat_at(y, th) + n * 0.001, n, 0.0066, Q.STEEL, 8)
		b.group()
		b.cur_grp = c
	# the top of the split, held by a leather tab and two rivets
	b.group()
	var tab := func(s: float, t: float, d: float) -> Vector3:
		var y := lerpf(VENT_Y + 0.052, VENT_Y - 0.004, t)
		var w := 0.034 * (1.0 - 0.45 * t * t)
		return _on_back(y, (1.0 - 2.0 * s) * w, d + 0.0015)
	b.paint(Color(1, 1, 0), Q.LEATHER)
	G.plate(b, tab, 6, 5, -0.003, 0.0065, 0.14, Color(1, 1, 0))
	for s: float in [0.27, 0.73]:
		Q.rivet(b, tab.call(s, 0.34, 0.0062), Vector3(0, 0, -1), 0.0078, Q.STEEL, 8)
	_cache["coat"] = b.commit()
	return _cache["coat"]


# ================================================================ what goes on over it: collar, caps, iron, bandolier, shackles

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	_collar(b)
	_caps(b)
	_iron(b)
	_bandolier(b)
	_halfbelt(b)
	_spine(b)
	for side: float in [-1.0, 1.0]:
		_shackle(b, side)
	_cache["body"] = b.commit()
	return _cache["body"]


# The collar: a thick stiff band standing up round his neck, high behind, its fronts folded back in two broad points.
static func _collar(b) -> void:
	b.use(["chest"])
	for side: float in [-1.0, 1.0]:
		var c0 := K.spline(G.mir([Vector3(0, 1.868, -0.128), Vector3(0.088, 1.872, -0.105), Vector3(0.130, 1.876, -0.03), fc(0.124, 1.868, 0.040), fc(0.114, 1.775, 0.044), fc(0.128, 1.655, 0.040)], side), 30)
		var c1 := K.spline(G.mir([Vector3(0, 2.038, -0.168), Vector3(0.108, 2.03, -0.138), Vector3(0.165, 1.992, -0.035), Vector3(0.186, 1.935, 0.085), fc(0.196, 1.838, 0.074), fc(0.166, 1.69, 0.052)], side), 30)
		var at := func(s: float, t: float, d: float) -> Vector3:
			var k := mini(int(t * 30.0), 29)
			var f := t * 30.0 - k
			var p := (c0[k] as Vector3).lerp(c0[k + 1], f).lerp((c1[k] as Vector3).lerp(c1[k + 1], f), s)
			var o := Vector3(p.x, 0.1 + 0.5 * smoothstep(0.35, 0.7, t), p.z + 0.02).normalized()
			return p + o * (d + 0.012 * sin(PI * s) * (1.0 - 0.3 * t))
		b.paint(Color(1, 1, 0), Q.LEATHER)
		var i0: int = b.idx.size()
		var v0: int = b.v.size()
		G.plate(b, at, 5, 16, 0.0, 0.009, 0.09)
		_reface(b, i0, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.03))
		_one_way(b, i0, v0, 6)
		# (its inside, seen round his neck)
		var rows := []
		for i in 17:
			var t := i / 16.0
			# (a strip from its foot in to his neck, so nobody looks down into the coat)
			var p0: Vector3 = at.call(0.0, t, -0.001)
			var nk := Vector3(0, 1.852, -0.012) + Vector3(p0.x, 0, p0.z + 0.012).normalized() * 0.075
			rows.append([p0.lerp(nk, smoothstep(0.40, 0.24, t)), p0, at.call(0.35, t, -0.002), at.call(0.7, t, -0.002), at.call(1.0, t, 0.0)])
		b.group()
		b.paint(Color(0.55, 0, 0), Q.LEATHER)
		i0 = b.idx.size()
		v0 = b.v.size()
		b.grid(rows, func(p: Vector3) -> Vector3: return -Vector3(p.x, 0.0, p.z + 0.01))
		_one_way(b, i0, v0, 5)
		b.paint(Color(0.95, 0, 0), Q.LEATHER)
		var rim := []
		for i in 25:
			rim.append(at.call(1.0, i / 24.0, 0.004))
		for i in 4:
			rim.append(at.call(1.0 - (i + 1) / 4.0, 1.0, 0.004))
		G.cord(b, rim, 0.0055, 6)
		for q: Array in [[0.80, 0.86], [0.80, 0.70]]:
			var p: Vector3 = at.call(q[0], q[1], 0.0095)
			Q.rivet(b, p, (at.call(q[0], q[1], 0.03) as Vector3) - p, 0.0062, Q.STEEL, 8)
	b.use(M.rule())


# Turns every triangle from index `i0` on to face `out` (a plate is laid facing one way; this one goes half round him).
static func _reface(b, i0: int, out: Callable) -> void:
	for i in range(i0, b.idx.size(), 3):
		var p: Vector3 = b.v[b.idx[i]]
		var q: Vector3 = b.v[b.idx[i + 1]]
		var r: Vector3 = b.v[b.idx[i + 2]]
		if (q - p).cross(r - p).dot(out.call((p + q + r) / 3.0)) > 0.0:
			var k: int = b.idx[i + 1]
			b.idx[i + 1] = b.idx[i + 2]
			b.idx[i + 2] = k


# A grid (from index i0, vertex v0, n to a row) turned to face all one way, the way most of it does: where a lapel rolls over,
# no one direction tells its two sides apart.
static func _one_way(b, i0: int, v0: int, n: int) -> void:
	var turn := func(i: int) -> int:
		var g2 := []
		for k in 3:
			var q: int = b.idx[i + k] - v0
			g2.append(Vector2i(q % n, q / n))
		var u: Vector2i = g2[1] - g2[0]
		var w: Vector2i = g2[2] - g2[0]
		return signi(u.x * w.y - u.y * w.x)
	var sum := 0
	for i in range(i0, b.idx.size(), 3):
		sum += turn.call(i)
	for i in range(i0, b.idx.size(), 3):
		if turn.call(i) * sum < 0:
			var k: int = b.idx[i + 1]
			b.idx[i + 1] = b.idx[i + 2]
			b.idx[i + 2] = k


# A band of leather round the top of an arm: from x0 to x1(phi), d off the arm, its open end turned in.
static func _cap(b, side: float, x0: float, x1: Callable, d0: float, d1: float, part: float, tint: Color, a0 := -PI, a1 := PI, nx := 6, na := 22) -> Callable:
	var at := func(s: float, t: float, dd: float) -> Vector3:
		var phi := lerpf(a0, a1, s)
		var x := lerpf(x0, float(x1.call(phi)), t)
		return arm(side, x, phi, lerpf(d0, d1, t) * smoothstep(-0.05, 0.3, t) - 0.022 * smoothstep(0.3, 0.0, t) + dd + 0.006 * sin(PI * minf(t * 1.1, 1.0)))
	var rows := []
	var uvs := []
	var uv2s := []
	for i in nx + 4:
		var row := []
		var u := []
		var u2 := []
		for j in na + 1:
			var s := float(j) / na
			var t := minf(float(i) / nx, 1.0)
			var dd: float = [0.0, -0.0035, -0.0085, -0.011][maxi(i - nx, 0)]
			var p: Vector3 = at.call(s, t, dd)
			if i > nx + 1:
				p.x -= side * (0.004 if i == nx + 2 else (0.05 if a1 > 3.0 else 0.009))
			row.append(p)
			u.append(Vector2(s * 0.5, maxf(float(nx - i), 0.0) * 0.0165 + 0.002))
			u2.append(Vector2(0.5, 9.0))
		rows.append(row)
		uvs.append(u)
		uv2s.append(u2)
	b.group()
	b.paint(tint, part)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var c := M.arm_center(side, absf(p.x))
		return Vector3(0.0, p.y - c.y, p.z - c.z), false, uvs, uv2s)
	return at


static func _caps(b) -> void:
	for side: float in [-1.0, 1.0]:
		# the armhole's own short cap, long on top and cut away under the arm
		_cap(b, side, 0.165, func(phi: float) -> float: return 0.316 + 0.085 * smoothstep(-0.5, 0.9, cos(phi)), 0.021, 0.0135, Q.LEATHER, Color(0.95, 1, 0))
		if side < 0.0:
			# a second layer over the right one, strapped down with a buckle
			var at := _cap(b, side, 0.19, func(phi: float) -> float: return 0.355 - 0.03 * (phi / 1.75) * (phi / 1.75), 0.036, 0.0245, Q.LEATHER, Color(1, 1, 0), -1.75, 1.75, 6, 18)
			for k in 7:
				var s := lerpf(0.08, 0.92, k / 6.0)
				var p: Vector3 = at.call(s, 0.92, 0.0)
				Q.rivet(b, p, (at.call(s, 0.92, 0.03) as Vector3) - p, 0.0075, Q.STEEL, 8)


# Three lames of iron over his left shoulder, lapped like roof tiles, torch-blued along the welds that hold them.
static func _iron(b) -> void:
	var lames := [[0.200, 0.282, 1.42, 0.030, 0.046], [0.246, 0.342, 1.62, 0.034, 0.039], [0.318, 0.412, 1.5, 0.0265, 0.031]]
	for li in range(2, -1, -1):
		var L: Array = lames[li]
		var half: float = L[2]
		var at := func(s: float, t: float, d: float) -> Vector3:
			var phi := lerpf(-half, half, s)
			var bow := 1.0 - pow(absf(s * 2.0 - 1.0), 2.4)
			var x := lerpf(float(L[0]), float(L[1]), t) + 0.016 * (bow - 1.0) * t
			return arm(1.0, x, phi, lerpf(float(L[3]), float(L[4]), t) + d + 0.005 * sin(PI * t))
		b.paint(Color(1, 0, 0), Q.IRON)
		var base: int = b.v.size()
		G.plate(b, at, 16, 5, -0.006, 0.0042, 0.03, Color(1, 0.34, 0))
		for i in range(base, b.v.size()):
			# (hottest along its lower edge, where the next one is welded on, and by the rivets)
			var t: float = b.uv[i].y / maxf(b.uv2[i].y, 1e-4)
			var s: float = b.uv[i].x / maxf(b.uv2[i].x, 1e-4)
			b.col[i].g = clampf(0.9 * smoothstep(0.55, 1.0, t) + 0.3 * K.noise2(s * 9.0 + li * 5.0, t * 3.0) - 0.05, 0.0, 1.0)
		# its under side
		var rows := []
		for i in 3:
			var row := []
			for j in 17:
				row.append(at.call(j / 16.0, lerpf(0.55, 1.0, i / 2.0), -0.0062))
			rows.append(row)
		b.group()
		b.paint(Color(0.4, 0.1, 0), Q.IRON)
		b.grid(rows, func(p: Vector3) -> Vector3: return -(p - M.arm_center(1.0, absf(p.x))))
		var seam := []
		for j in 25:
			seam.append(at.call(lerpf(0.03, 0.97, j / 24.0), 0.985, 0.0026))
		Q.weld(b, seam, 0.0062, true, 5)
		for s: float in [0.1, 0.9]:
			var p: Vector3 = at.call(s, 0.55, 0.004)
			Q.rivet(b, p, (at.call(s, 0.55, 0.03) as Vector3) - p, 0.0105, Q.STEEL, 9)
	# a cracked place in the top one, filled with an ugly bead
	var mend := []
	for q: Array in [[0.44, 0.14], [0.47, 0.3], [0.455, 0.45], [0.50, 0.62], [0.49, 0.8]]:
		mend.append(arm(1.0, lerpf(0.200, 0.282, q[1]), lerpf(-1.42, 1.42, q[0]), lerpf(0.030, 0.046, q[1]) + 0.0045 + 0.005 * sin(PI * float(q[1]))))
	Q.weld(b, K.spline(mend, 14), 0.0068)


# The bandolier: from under the coat at his left shoulder down across the chest to his right hip, a vial in every loop.
const STRAP := [Vector2(0.165, 1.845), Vector2(0.118, 1.79), Vector2(0.05, 1.705), Vector2(-0.02, 1.612), Vector2(-0.09, 1.508), Vector2(-0.155, 1.40), Vector2(-0.20, 1.33)]


static func _bandolier(b) -> void:
	var line := []
	for p: Vector2 in STRAP:
		line.append(Vector3(p.x, p.y, 0))
	var fine := G.along(K.spline(line, 60), 60)
	var at := func(s: float, t: float, d: float) -> Vector3:
		var f := clampf(t, 0.0, 1.0) * 60.0
		var k := mini(int(f), 59)
		var p := (fine[k] as Vector3).lerp(fine[k + 1], f - k)
		var dir := ((fine[mini(k + 2, 60)] as Vector3) - (fine[maxi(k - 1, 0)] as Vector3)).normalized()
		var q := p + Vector3(-dir.y, dir.x, 0) * (s - 0.5) * 0.062
		# (it spans the hollow between the plates of his chest instead of following it)
		var z := fc(q.x, q.y, 0.0)
		var span := maxf(z.z, (fc(0.055, q.y, 0.0).z if absf(q.x) < 0.055 else z.z) - 0.002)
		var n := M.torso_normal(q.y, M.front_a(q.y, clampf(q.x, -0.15, 0.15)), 0.0)
		return Vector3(z.x, z.y, span) + n * (d + 0.004)
	b.paint(Color(1, 1, 0), Q.LEATHER)
	G.plate(b, at, 5, 24, 0.0, 0.0085, 0.1, Color(1, 1, 0))
	var n := 8
	for k in n:
		var t := lerpf(0.175, 0.80, k / (n - 1.0))
		var mid: Vector3 = at.call(0.5, t, 0.0085)
		var o := ((at.call(0.5, t, 0.03) as Vector3) - mid).normalized()
		var acr := ((at.call(1.0, t, 0.0085) as Vector3) - (at.call(0.0, t, 0.0085) as Vector3)).normalized()
		acr = (acr - o * acr.dot(o)).normalized()
		if acr.y < 0.0:
			acr = -acr
		var r := 0.0128
		var h := 0.074
		var foot := mid + o * (r + 0.001) - acr * 0.034
		Q.vial(b, foot, acr, h, r, [0.1, 0.5, 0.1, 0.9, 0.5, 0.1, 0.5, 0.9][k], K.hash1(k * 3.7 + 1.0))
		# the loop that holds it
		var along := o.cross(acr).normalized()
		var rows := []
		for i in 4:
			var row := []
			for j in 9:
				var a := lerpf(-0.45, PI + 0.45, j / 8.0)
				var rr := r + (0.0042 if i in [1, 2] else 0.0016)
				row.append(foot + acr * [0.026, 0.0275, 0.0415, 0.043][i] + along * cos(a) * rr + o * sin(a) * rr)
			rows.append(row)
		b.group()
		b.paint(Color(1, 0, 0), Q.LEATHER)
		b.grid(rows, func(p: Vector3) -> Vector3: return p - foot - acr * (p - foot).dot(acr))
	# the buckle at the top of it
	var p: Vector3 = at.call(0.5, 0.085, 0.0115)
	var o := ((at.call(0.5, 0.085, 0.04) as Vector3) - p).normalized()
	b.paint(Color(1, 0, 0), Q.STEEL)
	G.buckle(b, p, o, ((at.call(1.0, 0.085, 0.01) as Vector3) - (at.call(0.0, 0.085, 0.01) as Vector3)).normalized(), 0.038, 0.021, 0.0042)


# A point on the coat's back, x out from his spine, d off the leather.
static func _on_back(y: float, x: float, d: float) -> Vector3:
	var k := coat_at(y, PI - 0.14).x / 0.14
	var th := PI - x / k
	return coat_at(y, th) + Vector3(sin(th), 0, cos(th)) * d


# The iron down his back that carries the wings: four lames lapped down his spine, each welded along its lower edge over
# the next, and two straps out to the wings' roots, all riveted through the coat.
static func _spine(b) -> void:
	# [top, bottom, half width at the top, at the bottom, off the coat]
	var lames := [[1.812, 1.712, 0.030, 0.047, 0.0085], [1.735, 1.632, 0.046, 0.043, 0.0075], [1.652, 1.552, 0.042, 0.036, 0.0065], [1.572, 1.462, 0.035, 0.021, 0.0055]]
	# the straps first: they run in under the second lame
	for side: float in [-1.0, 1.0]:
		var bar := func(s: float, t: float, d: float) -> Vector3:
			var x := lerpf(0.03, 0.112, s)
			var hh := 0.0125 + 0.0045 * smoothstep(0.62, 0.9, s)
			return _on_back(1.688 - 0.012 * s + hh * (1.0 - 2.0 * t) * sqrt(clampf((1.06 - s) * 8.0, 0.1, 1.0)), x * side, d + 0.003)
		b.paint(Color(1, 0, 0), Q.IRON)
		var i0: int = b.v.size()
		G.plate(b, bar, 7, 5, -0.003, 0.0042, 0.12)
		for i in range(i0, b.v.size()):
			b.col[i].g = 0.25 + 0.6 * smoothstep(0.5, 1.0, b.uv[i].x / maxf(b.uv2[i].x, 1e-4))
		Q.rivet(b, bar.call(0.84, 0.5, 0.004), Vector3(0.25 * side, 0, -1), 0.0092, Q.STEEL, 8)
	for li in range(3, -1, -1):
		var L: Array = lames[li]
		var at := func(s: float, t: float, d: float) -> Vector3:
			var w := lerpf(float(L[2]), float(L[3]), smoothstep(0.0, 1.0, t)) * (1.0 - 0.09 * sin(PI * t))
			# (its lower edge comes down to a blunt point, the top one's upper edge is cut round)
			var u := 1.0 - 2.0 * s
			var y := lerpf(float(L[0]), float(L[1]) + 0.016 * absf(u) * (1.6 if li == 3 else 1.0), t) - (0.02 * u * u * (1.0 - t) if li == 0 else 0.0)
			return _on_back(y, u * w, float(L[4]) + d + 0.005 * (1.0 - u * u) + 0.005 * t)
		b.paint(Color(1, 0, 0), Q.IRON)
		var i0: int = b.v.size()
		G.plate(b, at, 8, 6, -0.010, 0.0035, 0.09)
		for i in range(i0, b.v.size()):
			var t: float = b.uv[i].y / maxf(b.uv2[i].y, 1e-4)
			var s: float = b.uv[i].x / maxf(b.uv2[i].x, 1e-4)
			b.col[i].g = clampf(0.95 * smoothstep(0.5, 1.0, t) + 0.35 * K.noise2(s * 5.0 + li * 5.0, t * 3.0) - 0.08, 0.0, 1.0)
		var seam := []
		for j in 11:
			seam.append(at.call(lerpf(0.05, 0.95, j / 10.0), 0.975, 0.0015))
		Q.weld(b, seam, 0.0054, true, 5)
		for s: float in ([0.5] if li == 3 else [0.17, 0.83]):
			Q.rivet(b, at.call(s, 0.42, 0.003), Vector3(0.3 * (1.0 - 2.0 * s), 0, -1), 0.0082, Q.STEEL, 8)


# A strap across the small of his back that draws the coat in, two rivets at each end and a buckle in the middle of it.
static func _halfbelt(b) -> void:
	var at := func(s: float, t: float, d: float) -> Vector3:
		var th := PI + lerpf(-0.95, 0.95, s)
		var y := 1.425 + 0.021 * (1.0 - 2.0 * t)
		return coat_at(y, th) + Vector3(sin(th), 0, cos(th)) * (d + 0.0015)
	b.paint(Color(1, 1, 0), Q.LEATHER)
	G.plate(b, at, 16, 6, -0.002, 0.0085, 0.04, Color(1, 1, 0))
	for s: float in [0.07, 0.15, 0.85, 0.93]:
		var p: Vector3 = at.call(s, 0.5, 0.0085)
		Q.rivet(b, p, (at.call(s, 0.5, 0.03) as Vector3) - p, 0.009, Q.STEEL, 8)
	# (the strap's loose end lies over it, through the buckle)
	var end := func(s: float, t: float, d: float) -> Vector3:
		return at.call(lerpf(0.47, 0.655, s), 0.5 + (t - 0.5) * 0.80 * sqrt(clampf((1.03 - s) * 9.0, 0.1, 1.0)), d + 0.0085)
	b.paint(Color(0.95, 1, 0), Q.LEATHER)
	G.plate(b, end, 7, 5, -0.002, 0.005, 0.07, Color(0.95, 1, 0))
	b.paint(Color(1, 0, 0), Q.STEEL)
	G.buckle(b, at.call(0.492, 0.5, 0.0145), Vector3(0, 0, -1), Vector3.UP, 0.029, 0.021, 0.0042)


# ================================================================ the shackles

const SHACKLE_X := 0.918
const SHACKLE_R := 0.0545


# A point round his wrist: r out from its middle, `an` from the top toward his front.
static func _ring(side: float, x: float, r: float, an: float) -> Vector3:
	var c := M.arm_center(side, x)
	return c + Vector3(0, cos(an) * r * 0.93, sin(an) * r * 1.03)


static func _shackle(b, side: float) -> void:
	var sfx := ".l" if side > 0.0 else ".r"
	b.use(func(_p: Vector3) -> Dictionary: return {"lowerarm" + sfx: 1.0})
	# the band: thick, its edges chamfered, hottest where it was broken and mended (on the outside, a little to the front)
	var broke := 0.62 if side > 0.0 else 0.5
	var n := 20
	var rows := []
	var cols := []
	for q: Array in [[-0.0255, -0.0065], [-0.026, 0.0], [-0.0205, 0.0052], [0.0, 0.0062], [0.0205, 0.0052], [0.026, 0.0], [0.0255, -0.0065]]:
		var row := []
		var cc := []
		for j in n + 1:
			var an := TAU * (j % n) / n + broke
			var step := 0.0035 * smoothstep(0.0, 0.5, sin((an - broke) * 0.5)) * (1.0 if j > n / 2 else 0.0) * smoothstep(0.7, 1.0, float(j) / n)
			row.append(_ring(side, SHACKLE_X + float(q[0]), SHACKLE_R + float(q[1]) + step, an))
			cc.append(Color(1, clampf(0.2 + 0.85 * exp(-pow(wrapf(an - broke, -PI, PI) / 0.5, 2.0)), 0.0, 1.0), 0))
		rows.append(row)
		cols.append(cc)
	b.group()
	b.paint(Color(1, 0.3, 0), Q.IRON)
	G.grid_c(b, rows, cols, func(p: Vector3) -> Vector3:
		var c := M.arm_center(side, absf(p.x))
		return Vector3((p.x - SHACKLE_X * side) * 0.8, p.y - c.y, p.z - c.z))
	# (the inside of its two rims, down toward the wrist)
	for k: int in [0, 6]:
		var inner := []
		for j in n + 1:
			inner.append(_ring(side, SHACKLE_X + (-0.02 if k == 0 else 0.02), 0.041, TAU * (j % n) / n + broke))
		b.group()
		b.paint(Color(0.45, 0.1, 0), Q.IRON)
		b.grid([rows[k], inner], func(_p: Vector3) -> Vector3: return Vector3(-side if k == 0 else side, 0, 0))
	# the mend: three rough beads laid across the break and one over them
	for k in 3:
		var seam := []
		for i in 9:
			var t := i / 8.0
			seam.append(_ring(side, SHACKLE_X + lerpf(-0.023, 0.023, t), SHACKLE_R + 0.0062 - 0.001 * absf(t * 2.0 - 1.0), broke + 0.13 * (k - 1) + 0.05 * sin(t * 7.0 + k * 2.0)))
		Q.weld(b, seam, 0.0058 + 0.0012 * (k % 2), true, 5, 1.0)
	# the hinge on the other side, and the lug its chain hangs from
	var back := broke + PI
	b.paint(Color(1, 0.3, 0), Q.IRON)
	G.lathe(b, _ring(side, SHACKLE_X - 0.024, SHACKLE_R + 0.006, back), Vector3(side, 0, 0), [[0.0, 0.006], [0.001, 0.0085], [0.015, 0.0085], [0.0155, 0.0072], [0.017, 0.0072], [0.0175, 0.0085], [0.031, 0.0085], [0.0315, 0.0072], [0.033, 0.0072], [0.0335, 0.0085], [0.047, 0.0085], [0.048, 0.006]], 9)
	var o := _lug(side)
	G.torus(b, o, Vector3(side, 0, 0), 0.0125, 0.0042, 12, 6)
	b.use(M.rule())


const LUG_AN := -0.25          # where round his wrist it is: on the outside, a little behind


static func _lug(side: float) -> Vector3:
	return _ring(side, SHACKLE_X + 0.004, SHACKLE_R + 0.0155, LUG_AN)


# The broken chain: four links hung from the lug, swinging (ShackleChain). Built hanging straight down from the origin.
static func _hang_chain(sk: Skeleton3D, side: float) -> void:
	var sfx := ".l" if side > 0.0 else ".r"
	var att := BoneAttachment3D.new()
	att.bone_name = "lowerarm" + sfx
	att.name = "DjinnDemon_Chain" + sfx.to_upper().right(1)
	sk.add_child(att)
	var c := ShackleChain.new()
	c.name = "Chain"
	c.rest = K.space("lowerarm" + sfx) * Transform3D(Basis(), _lug(side))
	c.transform = c.rest
	c.out = Vector3(side, 0, 0)
	c.mesh = _chain_mesh(4 if side > 0.0 else 3)
	c.material_override = Q.gear()
	att.add_child(c)


static func _chain_mesh(links: int) -> ArrayMesh:
	var key := "chain%d" % links
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(["hips"])
	b.paint(Color(1, 0.3, 0), Q.IRON)
	for i in links:
		var c := Vector3(0, -0.0125 - 0.0245 * i, 0)
		var s := Vector3(1, 0, 0) if i % 2 == 0 else Vector3(0, 0, 1)
		if i == links - 1:
			s = s.rotated(Vector3.UP, 0.5)
		_link(b, c, s, i == links - 1)
	_cache[key] = b.commit_rigid()
	return _cache[key]


# One link, hanging: a stadium of round bar in the plane of down and `s`; the last one cut open.
static func _link(b, c: Vector3, s: Vector3, cut: bool) -> void:
	var path := []
	var n := 14
	var a0 := 0.5 if cut else 0.0
	var a1 := TAU - 0.55 if cut else TAU
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		var v := Vector2(cos(a), sin(a))
		path.append(c + s * v.x * 0.0105 + Vector3.UP * (v.y * 0.0105 + signf(v.y) * 0.0058 * smoothstep(0.0, 0.4, absf(v.y))))
	b.group()
	b.round_tube(path, s.cross(Vector3.UP), 6, func(_t: float) -> float: return 0.0039, cut)


# A few links of chain on a wrist. They hang straight down whatever the arm does, trail behind as it moves and come to rest.
class ShackleChain extends MeshInstance3D:
	const STIFF := 90.0
	const DAMP := 5.0
	const MOST := 1.1

	var rest := Transform3D()          # the lug, in the bone's space
	var out := Vector3.RIGHT
	var _down := Vector3.DOWN          # the way it hangs, in the world
	var _vel := Vector3.ZERO
	var _last := Vector3.ZERO
	var _speed := Vector3.ZERO
	var _known := false

	func _process(delta: float) -> void:
		var bone := get_parent() as Node3D
		if bone == null or not is_visible_in_tree():
			_known = false
			return
		var dt := clampf(delta, 0.0, 0.05)
		var at := bone.global_transform * rest.origin
		if not _known or dt <= 0.0 or at.distance_to(_last) > 1.5:
			_known = true
			_last = at
			_speed = Vector3.ZERO
			_vel = Vector3.ZERO
			_down = Vector3.DOWN
		else:
			var v := (at - _last) / dt
			var s := _speed.lerp(v, 1.0 - exp(-dt * 12.0))
			var pull := Vector3.DOWN - ((s - _speed) / dt * 0.05 + s * 0.045).limit_length(MOST)
			_speed = s
			_last = at
			_vel += ((pull.normalized() - _down) * STIFF - _vel * DAMP) * dt
			_down = (_down + _vel * dt).normalized()
		var x := (bone.global_transform.basis * (rest.basis * Vector3(0, 0, 1))).normalized()
		x = (x - _down * x.dot(_down))
		if x.length() < 0.1:
			x = Vector3.RIGHT - _down * _down.x
		x = x.normalized()
		var size := bone.global_transform.basis.get_scale().x * rest.basis.get_scale().x
		global_transform = Transform3D(Basis(x, -_down, x.cross(-_down)).scaled_local(Vector3.ONE * size), at)
