# The Cursed Djinn (demon): a hugely fat purple demon, the crown of his bald head bright blue, in sunglasses, roaring. On the
# shared men's figure's bones (tall_figure_m.gd, M), so his head, upper and lower mix with every other man's:
#   - his head (djinn_demon_head.gd): the shades, a wide open mouth full of pointed teeth, a neck as thick as his jaw;
#   - his upper: a huge bare belly, a soft chest and a broad back, very thick arms; round his shoulders a mantle of black rags
#     with torn red ones hanging from it, garlands of chain with skulls on them, one big skull on his chest and a chain from
#     it down over the belly, a spiked cuff with a skull on each wrist;
#   - his lower (djinn_demon_gear.gd): thick legs, a torn black and red skirt on a belt of chains and skulls, the biggest skull,
#     horned, under his belly; armored boots with spikes, his toes bare; a thick tail with a glowing blue point;
#   - his crown (djinn_demon_crown.gd, "horns_torch"): two thick ridged horns; wings of thorny bone (djinn_demon_wings.gd).
# How fat he is and what his things are hung with: djinn_demon_shape.gd; what it is all made of: djinn_demon_look.gd. He
# holds his arms out round his own belly, and it gives when he walks, runs and lands (Heft). Model space at rest (tall_kit.gd).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const Q = preload("res://scripts/tall/djinn_demon_look.gd")
const S = preload("res://scripts/tall/djinn_demon_shape.gd")
const H = preload("res://scripts/tall/djinn_demon_head.gd")
const GEAR = preload("res://scripts/tall/djinn_demon_gear.gd")
const HORNS = preload("res://scripts/tall/djinn_demon_crown.gd")
const WINGS = preload("res://scripts/tall/djinn_demon_wings.gd")
const ST = preload("res://scripts/tall/lantern_guide_staff.gd")
const DemonTail = preload("res://scripts/tall/demon_tail.gd")

const NAME := "DjinnDemon"
const LABEL := "Cursed Djinn"
const ROLE := "demon"
const CROWN := "horns_torch"
const CROWN_LABEL := "Torch-cut"
const PALETTE := {"skin": Q.SKIN}

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(PALETTE["skin"])
	var tail: bool = DemonTail.Sway.ensure_bones(sk)    # (before the first K.put makes the skin)
	match slot:
		"head":
			H.add(sk, role, skin)
		"upper":
			K.put(sk, "DjinnDemon_Bare", _bare_mesh(), Q.skin("body", skin))
			K.put(sk, "DjinnDemon_Rags", _rags_mesh(), Q.gear(true))
			K.put(sk, "DjinnDemon_Chains", _chains_mesh(), Q.gear())
			var heft := Heft.new()
			heft.name = "DjinnDemon_Heft"
			sk.add_child(heft)
		"lower":
			K.put(sk, "DjinnDemon_Legs", GEAR.legs_mesh(), Q.skin("body", skin))
			K.put(sk, "DjinnDemon_Skirt", GEAR.skirt_mesh(), Q.gear(true))
			K.put(sk, "DjinnDemon_Boots", GEAR.gear_mesh(), Q.gear())
			var stance := GEAR.Stance.new()
			stance.name = "DjinnDemon_Stance"
			sk.add_child(stance)
			DemonTail.put(sk, "DjinnDemon_Tail", GEAR.tail(skin), tail)
			K.put(sk, "DjinnDemon_TailTip", DemonTail.Sway.remapped(GEAR.tail_tip(), sk, tail), GEAR.tip_mat())


static func hull() -> PackedVector3Array:
	return H.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return HORNS.crown(hull_pts)


static func wings(_skin := "") -> Node3D:
	return WINGS.wings()


# Every shader he is drawn with (fx_warmup.gd).
static func materials() -> Array:
	return [H.material(Q.SKIN), Q.skin("body", Q.SKIN), Q.gear(), Q.gear(true), HORNS.material(), GEAR.tip_mat()] + WINGS.materials()


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# ================================================================ his bare belly, back and arms

const HAND := 1.36             # his hands, against the figure's

static func _bare_mesh() -> ArrayMesh:
	if _cache.has("bare"):
		return _cache["bare"]
	var b := K.Bag.new()
	b.use(S.trunk_w)
	b.paint(Color(1, 0, 1, 0.5), Q.P_SKIN)
	# the trunk: from a closed end up inside the belt, round the underside of the belly, up into the neck
	var n := 42
	var rows := []
	var cols := []
	var rim := []                  # (the underside rolls in over three rows)
	for e: Array in [[0.62, 0.075, 0.25], [0.80, 0.012, 0.35], [0.93, -0.004, 0.6]]:
		rim.append(e)
	for e: Array in rim:
		var row := []
		var cc := []
		for j in n:
			var th := TAU * j / n
			var yb := S.bottom(th)
			var p := S.fat(yb, th)
			row.append(Vector3(p.x * float(e[0]), yb + float(e[1]), p.z * float(e[0])))
			cc.append(Color(e[2], 0, 1, 0.5))
		rows.append(row)
		cols.append(cc)
	var steps := 32
	for i in steps + 1:
		var t := float(i) / steps
		var row := []
		var cc := []
		for j in n:
			var th := TAU * j / n
			var y := lerpf(S.bottom(th), S.TOP, t)
			row.append(S.fat(y, th))
			# dark in the folds
			var ax := absf(sin(th) * S.fat_r(y, th))
			var c := cos(th)
			var li := lerpf(0.72, 1.0, smoothstep(0.0, 0.10, t))
			if c > 0.0:
				li -= 0.55 * g(y - 1.508 - 0.35 * maxf(ax - 0.12, 0.0), 0.014) * smoothstep(0.01, 0.07, ax) * smoothstep(0.30, 0.2, ax) * smoothstep(0.0, 0.3, c)
				li -= 0.65 * g(ax, 0.013) * g(y - 1.235, 0.015)
			else:
				li -= 0.5 * smoothstep(0.1, 0.6, -c) * (g(y - 1.50 - 0.1 * ax, 0.011) + g(y - 1.33 - 0.12 * ax, 0.011) + 0.7 * g(y - 1.655 - 0.1 * ax, 0.011))
			li -= 0.4 * g(y - 1.475 + 0.06 * c, 0.011) * smoothstep(0.55, 0.9, absf(sin(th)))
			cc.append(Color(li, 0, 1, 0.5))
		rows.append(row)
		cols.append(cc)
	G.grid_c(b, rows, cols, func(p: Vector3) -> Vector3: return Vector3(p.x, -0.3 * smoothstep(1.13, 1.0, p.y), p.z), true)
	# the arms
	for side: float in [-1.0, 1.0]:
		b.use(M.rule())
		b.group()
		b.paint(Color(1, 0, 1, 0.5), Q.P_SKIN)
		var xs := []
		var x := 0.13
		while x < 0.985:
			xs.append(x)
			x += lerpf(0.046, 0.015, maxf(g(x - 0.625, 0.04), g(x - 0.95, 0.03)))
		xs.append(0.985)
		var base: int = b.v.size()
		var rings := []
		for xx: float in xs:
			var ring := []
			for j in 16:
				ring.append(S.arm(side, xx, TAU * j / 16.0))
			rings.append(ring)
		b.tube(rings, false)
		for i in xs.size():
			for j in 16:
				var xx: float = xs[i]
				var phi := TAU * j / 16.0
				var li := 1.0 - 0.45 * g(xx - 0.625, 0.011) * (0.45 + 0.55 * maxf(sin(phi), 0.0)) - 0.4 * g(xx - 0.945, 0.009)
				li *= lerpf(1.0, 0.72, smoothstep(0.2, 1.0, -cos(phi)) * smoothstep(0.62, 0.4, xx))
				b.col[base + i * 16 + j] = Color(li, 0.5 * g(M._ang(phi, -PI * 0.5), 0.7) * g(xx - 0.632, 0.03), 1, 0.5)
		var hb: int = b.v.size()
		_hand(b, side)
		var c := Vector3(0.985 * side, M.ARM_Y, M.arm_center(side, 0.985).z)
		for i in range(hb, b.v.size()):
			b.v[i] = c + (b.v[i] - c) * HAND
	b.use(M.rule())
	_cache["bare"] = S.with_give(b.commit())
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


# ================================================================ the mantle: black rags round his shoulders, red ones under it

static func _rags_mesh() -> ArrayMesh:
	if _cache.has("rags"):
		return _cache["rags"]
	var b := K.Bag.new()
	# the yoke: from round his neck down over chest and back
	b.use(S.trunk_w)
	var d := func(y: float, th: float, t: float) -> float:
		return 0.013 + 0.010 * smoothstep(0.1, 0.9, t) * (0.5 + 0.5 * sin(th * 11.0 + 1.5 * sin(th * 3.0) + y * 6.0))
	S.cloth(b, func(s: float, t: float) -> Vector3:
		var th := PI * s
		var y := lerpf(1.892 - 0.012 * cos(th), lerpf(1.555, 1.60, 0.5 + 0.5 * cos(th)) + 0.03 * sin(th * 2.0 + 0.6), t)
		return S.fat(y, th, d.call(y, th, t)),
		44, 7, 1.7, 0.30, Q.BLACK, 0.21, S.rise, func(s: float, t: float) -> float:
			return 0.62 + 0.38 * (0.5 + 0.5 * sin(PI * s * 11.0 + 1.5 * sin(PI * s * 3.0))) , false)
	# the cap over each shoulder, and red rags out from under it down the arm
	for side: float in [-1.0, 1.0]:
		b.use(M.rule())
		for layer: Array in [[Q.BLACK, 0.16, 0.435, 0.017, 0.37], [Q.RED, 0.30, 0.545, 0.011, 0.62]]:
			S.cloth(b, func(s: float, t: float) -> Vector3:
				var phi := PI * s
				var x := lerpf(layer[1], float(layer[2]) + 0.03 * sin(phi * 2.0 + side), t)
				return S.arm(side, x, phi, float(layer[3]) + 0.010 * t * (0.5 + 0.5 * sin(phi * 8.0 + 2.0 * sin(phi * 2.0 + side)))),
				26, 7, 0.95, float(layer[2]) - float(layer[1]), layer[0], float(layer[4]) + 0.1 * side, func(p: Vector3) -> Vector3:
					return p - M.arm_center(side, absf(p.x)), func(s: float, _t: float) -> float: return 0.66 + 0.34 * (0.5 + 0.5 * sin(PI * s * 8.0 + 2.0 * sin(PI * s * 2.0 + side))), false)
	# torn strips over his chest and back: [where round him, how high it starts, how long, how wide, how far it drifts, red]
	b.use(S.trunk_w)
	var k := 0
	for q: Array in [[-0.98, 1.70, 0.40, 0.15, 0.10, 1], [-0.66, 1.68, 0.30, 0.15, 0.30, 1], [-0.34, 1.67, 0.20, 0.13, 0.35, 0], [-0.05, 1.665, 0.16, 0.14, 0.25, 1], [0.30, 1.67, 0.21, 0.15, -0.20, 1],
			[0.62, 1.68, 0.27, 0.14, -0.28, 0], [0.90, 1.69, 0.36, 0.16, -0.12, 1], [1.25, 1.68, 0.50, 0.16, 0.0, 1], [-1.28, 1.68, 0.52, 0.17, 0.0, 1],
			[1.65, 1.66, 0.42, 0.17, 0.0, 0], [-1.65, 1.66, 0.45, 0.17, 0.0, 0], [2.05, 1.64, 0.40, 0.18, 0.05, 1], [-2.05, 1.64, 0.36, 0.18, -0.05, 1],
			[2.5, 1.64, 0.30, 0.18, 0.0, 0], [-2.5, 1.64, 0.34, 0.18, 0.0, 1], [2.93, 1.64, 0.36, 0.19, 0.05, 1], [-2.93, 1.64, 0.28, 0.18, 0.0, 0]]:
		k += 1
		var kk := k
		S.cloth(b, func(s: float, t: float) -> Vector3:
			var y: float = float(q[1]) - float(q[2]) * t
			var th: float = float(q[0]) + float(q[4]) * t + s * float(q[3]) * 0.5 / maxf(S.fat_r(y, q[0]), 0.1)
			return S.fat(y, th, 0.007 + 0.0035 * (kk % 3) + 0.007 * t * (0.5 + 0.5 * sin(s * 5.0 + kk * 2.0 + t * 4.0))),
			4, 9, q[3], q[2], Q.RED if q[5] == 1 else Q.BLACK, fposmod(k * 0.137, 1.0), S.rise, func(s: float, _t: float) -> float: return 0.78 + 0.22 * sin(s * 5.0 + kk * 2.0))
	_cache["rags"] = S.with_give(b.commit())
	return _cache["rags"]


# ================================================================ chains, skulls and spikes on his shoulders, chest and wrists

# A garland's line: rough points laid on him.
static func _laid(pts: Array, n: int, d: float) -> Array:
	return K.spline(pts, n).map(func(p: Vector3) -> Vector3: return S.lay(p, d)[0])


static func _skull_on(b, p: Vector3, h: float, d: float, seed: float, tilt := 0.0, fine := 0, look := Vector3.ZERO) -> Vector3:
	var q := S.lay(p, d)
	var n: Vector3 = q[1]
	n = (Vector3(n.x, n.y * 0.55, n.z) + look).normalized()
	var up := Vector3.UP.rotated(n, tilt)
	S.skull(b, q[0], n, up, h, seed, S.lie_w(q[0]), fine, true)
	return q[0]


const CHEST := Vector3(0.085, 1.645, 0.30)     # the big skull: a little to his left

static func _chains_mesh() -> ArrayMesh:
	if _cache.has("chains"):
		return _cache["chains"]
	var b := K.Bag.new()
	# two garlands all round, low over the chest, up over the shoulders, low again behind
	for q: Array in [[1.725, 1.685, 0.275, 0.040], [1.655, 1.615, 0.335, 0.036]]:
		var pts := []
		for i in 17:
			var a := TAU * i / 16.0
			var sx := sin(a)
			var up := smoothstep(0.35, 1.0, absf(sx))
			var y := lerpf(float(q[0]) if cos(a) > 0.0 else float(q[1]) + 0.05, 1.95 if absf(sx) > 0.3 else 1.8, up)
			pts.append(Vector3(sx * float(q[2]), y, cos(a) * lerpf(0.27, 0.10, up)))
		S.chain(b, _laid(pts, 76, 0.036), 0.088, 0.0112)
	# a third close round the foot of his neck, over the rags' torn edge
	var round := []
	for i in 17:
		var a := TAU * i / 16.0
		round.append(Vector3(sin(a) * 0.20, 1.892 - 0.016 * maxf(cos(a), 0.0) + 0.006 * maxf(-cos(a), 0.0), cos(a) * 0.17))
	S.chain(b, _laid(round, 60, 0.026), 0.080, 0.0104)
	# the chain from the big skull across his belly to his right side, and a short one to his left
	S.chain(b, _laid([CHEST + Vector3(-0.03, -0.05, 0), Vector3(-0.06, 1.50, 0.40), Vector3(-0.21, 1.34, 0.36), Vector3(-0.35, 1.20, 0.20), Vector3(-0.38, 1.13, 0.02)], 34, 0.014), 0.088, 0.0112)
	S.chain(b, _laid([CHEST + Vector3(0.05, 0.0, 0), Vector3(0.20, 1.60, 0.27), Vector3(0.30, 1.64, 0.12)], 14, 0.030), 0.060, 0.0080)
	_skull_on(b, CHEST, 0.185, 0.060, 0.93, 0.05, 1)
	# small ones along the garlands
	var k := 0
	for q: Array in [[-0.085, 1.735, 0.23, 0.098, 0.1], [-0.190, 1.775, 0.19, 0.108, 0.12], [-0.285, 1.86, 0.12, 0.112, 0.1], [-0.335, 1.92, 0.02, 0.098, -0.1],
			[0.215, 1.765, 0.18, 0.100, -0.1], [0.300, 1.86, 0.11, 0.104, -0.15], [0.345, 1.92, 0.01, 0.094, 0.1],
			[-0.16, 1.77, -0.22, 0.098, 0.1], [0.0, 1.735, -0.24, 0.108, 0.0], [0.17, 1.77, -0.22, 0.096, -0.1]]:
		k += 1
		_skull_on(b, Vector3(q[0], q[1], q[2]), q[3], 0.050, fposmod(k * 0.211, 1.0), q[4])
	# spikes standing out of the mantle, longest on the shoulders
	for side: float in [-1.0, 1.0]:
		for q: Array in [[0.16, 1.95, 0.02, 0.085, 0.020], [0.22, 1.95, -0.05, 0.100, 0.022], [0.245, 1.95, 0.06, 0.110, 0.023], [0.31, 1.97, -0.02, 0.135, 0.026], [0.37, 1.95, 0.05, 0.095, 0.021],
				[0.375, 1.95, -0.06, 0.100, 0.021], [0.345, 1.86, 0.13, 0.075, 0.018], [0.34, 1.87, -0.13, 0.080, 0.018], [0.13, 1.90, 0.14, 0.055, 0.015], [0.12, 1.88, -0.16, 0.070, 0.017]]:
			var e := S.lay(Vector3(float(q[0]) * side, q[1], q[2]), 0.016)
			var w := S.lie_w(e[0])
			b.use(func(_p: Vector3) -> Dictionary: return w)
			S.spike(b, e[0], (e[1] as Vector3) + Vector3(0.25 * side, 0.15, 0), q[3], q[4])
		_cuff(b, side)
	_cache["chains"] = S.with_give(b.commit())
	return _cache["chains"]


# The cuff: a broad leather band between two iron hoops, spikes all round, chain wound on it, a skull on its outside.
static func _cuff(b, side: float) -> void:
	b.use(M.rule())
	for q: Array in [[0.800, 0.945, 0.013, Q.LEATHER, 1.0], [0.795, 0.822, 0.021, Q.IRON, 1.0], [0.922, 0.949, 0.021, Q.IRON, 1.0]]:
		var rings := []
		for e: Array in [[0.0, -0.010], [0.0, 1.0], [0.5, 1.12], [1.0, 1.0], [1.0, -0.010]]:
			var x := lerpf(q[0], q[1], e[0])
			var ring := []
			for j in 18:
				ring.append(S.arm(side, x, TAU * j / 18.0, float(q[2]) * float(e[1]) if float(e[1]) > 0.0 else 0.0))
			rings.append(ring)
		b.group()
		b.paint(Color(0.92, 0, 0), q[3])
		b.tube(rings, false)
	var coil := []
	for i in 45:
		var t := i / 44.0
		coil.append(S.arm(side, lerpf(0.845, 0.900, t), TAU * 2.0 * t + 0.4, 0.024))
	S.chain(b, coil, 0.078, 0.0100, M.rule())
	for r in 2:
		for j in 8:
			var phi := TAU * (j + 0.5 * r) / 8.0
			var x: float = [0.808, 0.936][r]
			var p := S.arm(side, x, phi, 0.018)
			var n := (p - M.arm_center(side, x)).normalized()
			var w := M.body_weights(p)
			b.use(func(_p: Vector3) -> Dictionary: return w)
			S.spike(b, p, n + Vector3([-0.25, 0.15][r] * side, 0, 0), 0.062, 0.0150)
	# (on the back of the wrist, its top toward the elbow)
	var p := S.arm(side, 0.872, 0.25, 0.034)
	S.skull(b, p, (p - M.arm_center(side, 0.872)).normalized(), Vector3(-side, 0, 0), 0.104, 0.4 + 0.3 * side, M.body_weights(p))


# ================================================================ how he carries it: after the animation his arms go out round his own
# trunk, only as far as the pose needs (a thrown arm stays where it is); his belly bobs and sways a beat behind him.
class Heft extends SkeletonModifier3D:
	const SH = preload("res://scripts/tall/djinn_demon_shape.gd")
	const OUT := 1.15              # the most an arm goes out (radians)
	const ROOM := [0.080, 0.082, 0.094, 0.088]     # what it needs at the elbow, mid forearm, cuff, hand
	const PULL := 190.0            # the belly's spring, its damping
	const DAMP := 8.5
	const MESHES := ["DjinnDemon_Bare", "DjinnDemon_Rags", "DjinnDemon_Chains"]

	var _b := []
	var _spine := -1
	var _soft := []
	var _last := Vector3.ZERO
	var _vel := Vector3.ZERO
	var _at := Vector2.ZERO
	var _v := Vector2.ZERO
	var _known := 0

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if _b.is_empty():
			_spine = sk.find_bone("spine")
			for s in ["l", "r"]:
				_b.append([sk.find_bone("upperarm." + s), sk.find_bone("lowerarm." + s), sk.find_bone("wrist." + s), sk.find_bone("hand." + s)])
			for n: String in MESHES:
				var mi := sk.get_node_or_null(n) as MeshInstance3D
				if mi != null and mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_blend_shape_count() > 1:
					_soft.append(mi)
		if _spine < 0 or _b[0].has(-1) or _b[1].has(-1):
			return
		_arms(sk)
		_belly(sk, delta)

	func _arms(sk: Skeleton3D) -> void:
		var ct := sk.get_bone_global_pose(_spine) * sk.get_bone_global_rest(_spine).affine_inverse()
		var inv := ct.affine_inverse()
		for i in 2:
			var side := 1.0 if i == 0 else -1.0
			var ua := inv * sk.get_bone_global_pose(_b[i][0])
			var la := inv * sk.get_bone_global_pose(_b[i][1])
			var s0 := ua.origin
			var e := la.origin
			var w: Vector3 = (inv * sk.get_bone_global_pose(_b[i][2])).origin
			var h: Vector3 = (inv * sk.get_bone_global_pose(_b[i][3])).origin
			h += (h - w) * 0.7
			# the upper arm first, then whatever more the forearm needs about the elbow
			var a := maxf(_need(s0, e, side, ROOM[0]), _need(s0, s0.lerp(e, 0.7), side, 0.085))
			var r := Basis(Vector3.BACK, side * a)
			var e2 := s0 + r * (e - s0)
			var f := 0.0
			for q: Array in [[(e + w) * 0.5, ROOM[1]], [w, ROOM[2]], [h, ROOM[3]]]:
				f = maxf(f, _need(e2, e2 + ((q[0] as Vector3) - e), side, q[1]))
			if a <= 0.0 and f <= 0.0:
				continue
			# (a little of the upper arm's turn goes on down the forearm, or he would look broken at the elbow)
			f = maxf(f, a * 0.35)
			_turn(sk, _b[i][0], ct * Transform3D(r * ua.basis, s0))
			_turn(sk, _b[i][1], ct * Transform3D(Basis(Vector3.BACK, side * f) * la.basis, e2))

	func _turn(sk: Skeleton3D, bone: int, to: Transform3D) -> void:
		var par := sk.get_bone_global_pose(sk.get_bone_parent(bone))
		sk.set_bone_pose_rotation(bone, (par.affine_inverse() * to).basis.get_rotation_quaternion())

	func _gap(p: Vector3) -> float:
		if p.y > 1.80:
			return 1.0
		return Vector2(p.x, p.z).length() - SH.fat_r(clampf(p.y, 1.0, 1.8), atan2(p.x, p.z))

	# How far (radians) the arm must go out about s0 for p to clear him by `room`.
	func _need(s0: Vector3, p: Vector3, side: float, room: float) -> float:
		if _gap(p) >= room:
			return 0.0
		var lo := 0.0
		var hi := OUT
		for k in 7:
			var m := (lo + hi) * 0.5
			if _gap(s0 + Basis(Vector3.BACK, side * m) * (p - s0)) < room:
				lo = m
			else:
				hi = m
		return hi

	func _belly(sk: Skeleton3D, delta: float) -> void:
		if _soft.is_empty() or delta <= 0.0:
			return
		var dt := minf(delta, 0.05)
		var gt := sk.global_transform
		var at := gt * sk.get_bone_global_pose(_spine).origin
		var size := maxf(gt.basis.get_scale().y, 0.01)
		var v := (at - _last) / dt
		_last = at
		if _known < 2 or v.length() > 40.0:
			_known += 1
			_vel = v if v.length() <= 40.0 else Vector3.ZERO
			return
		var acc := ((v - _vel) / dt).limit_length(60.0)
		_vel = v
		var own := gt.basis.orthonormalized().inverse() * acc / size
		for k in 2:       # (two half steps: the spring stays calm at a low frame rate)
			var h := dt * 0.5
			_v += (-PULL * _at - DAMP * _v - Vector2(own.y, own.x) * 0.55) * h
			_at += _v * h
		_at = _at.clamp(Vector2(-0.045, -0.035), Vector2(0.040, 0.035))
		for mi: MeshInstance3D in _soft:
			if is_instance_valid(mi):
				mi.set_blend_shape_value(0, _at.x / SH.GIVE)
				mi.set_blend_shape_value(1, _at.y / SH.GIVE)
