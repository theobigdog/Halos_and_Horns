# The Griefer (demon): a gentleman swindler gone to seed. On the shared men's figure (tall_figure_m.gd, M), so his head,
# upper and lower mix with every other man's:
#   - his head (theo_demon_head.gd): a stern dusky red face, narrow green eyes with dark pupils in dark sunken sockets,
#     tousled dark hair streaked silver and green, a graying beard;
#   - a long ragged tailcoat of green satin with a purple lining, wide purple lapels, collar, turned-back cuffs and
#     pocket flaps, all edged in gold (theo_demon_paint.gd: the cloth has a sheen that slides as he moves); it stands off
#     the purple brocade waistcoat under it, which is painted dark along the coat's edge, so the two read apart;
#   - a cream shirt open at the collar, a gold medallion with his name on a chain, a green rose and a bronze pin;
#   - purple gloves, a cane in his left hand (theo_demon_gear.gd: the throws are the right hand's);
#   - a black cat lying across his shoulders (theo_demon_cat.gd: rigid on the chest bone, alive in its shader);
#   - pinstriped trousers, folded boots, two belts with brass tubes, a chain, a strap with two canisters on his thigh
#     (theo_demon_gear.gd);
#   - his crown (theo_demon_horns.gd, "horns_theo"): ridged ram's horns with a second point rising from each, their tips
#     glowing green;
#   - tall, bony, torn wings (theo_demon_wings.gd); green lightning round his forearms (theo_demon_bolts.gd).
# The coat's skirt hangs on Krampus's four coat panels (krampus.gd CoatPanels) and is fitted out over a full skirt from
# another set (over_fit.gd). Model space at rest (tall_kit.gd), skinned by K's Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const Q = preload("res://scripts/tall/theo_demon_paint.gd")
const H = preload("res://scripts/tall/theo_demon_head.gd")
const GEAR = preload("res://scripts/tall/theo_demon_gear.gd")
const HORNS = preload("res://scripts/tall/theo_demon_horns.gd")
const WINGS = preload("res://scripts/tall/theo_demon_wings.gd")
const CAT = preload("res://scripts/tall/theo_demon_cat.gd")
const BOLTS = preload("res://scripts/tall/theo_demon_bolts.gd")
const KR = preload("res://scripts/tall/krampus.gd")
const OverFit = preload("res://scripts/tall/over_fit.gd")

const NAME := "TheoDemon"
const LABEL := "The Griefer"
const ROLE := "demon"
const CROWN := "horns_theo"
const CROWN_LABEL := "Rift horns"
const PALETTE := {"skin": H.SKIN}

# How much of the animated leg swing he keeps under the long coat, standing and crouched (gown_modifier.gd).
const LEG_SWING := {
	"keep": {"upperleg.l": 0.85, "upperleg.r": 0.85, "lowerleg.l": 0.88, "lowerleg.r": 0.88},
	"crouched": {"upperleg.l": 0.55, "upperleg.r": 0.55, "lowerleg.l": 0.7, "lowerleg.r": 0.7},
}

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(PALETTE["skin"])
	var panels: bool = KR.CoatPanels.ensure_bones(sk)    # (before the first K.put makes the skin)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
				pal["tan"] = Color(skin_hex).darkened(0.1).to_html(false)
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "TheoDemon_Chest", _chest_mesh(), H.material({"skin": skin}))
			K.put(sk, "TheoDemon_Body", _body_mesh(), Q.solid())
			K.put(sk, "TheoDemon_Coat", KR.CoatPanels.remapped(_coat_mesh(), sk, panels), Q.solid(true))
			if panels:
				var cp: SkeletonModifier3D = KR.CoatPanels.new()
				cp.name = "CoatPanels"
				sk.add_child(cp)
			var swing: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			swing.name = "CoatStride"
			swing.keep = LEG_SWING["keep"]
			swing.crouched = LEG_SWING["crouched"]
			sk.add_child(swing)
			GEAR.add_cane(sk)
			BOLTS.add(sk)
			CAT.add(sk)
			# (over another set's gown the coat is pushed out over the skirt)
			OverFit.attach(sk, ["TheoDemon_Coat"], "TheoDemon_")
		"lower":
			K.put(sk, "TheoDemon_Legs", GEAR.legs_mesh(), Q.solid())


static func hull() -> PackedVector3Array:
	return H.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return HORNS.crown(hull_pts)


static func wings(_skin := "") -> Node3D:
	return WINGS.wings()


# Every shader he is drawn with (fx_warmup.gd).
static func materials() -> Array:
	return [H.material(), Q.solid(), Q.solid(true), HORNS.material(), CAT.material(0.0), BOLTS.material()] + WINGS.materials()


# ================================================================ the surfaces his clothes lie on

# His chest, d off it, going on out over the front of the shoulder.
static func fc(x: float, y: float, d: float) -> Vector3:
	var ax := absf(x)
	var p := M.torso_front(y, minf(ax, 0.15) * signf(x), d, 1.0)
	if ax > 0.15:
		p.x += (ax - 0.15) * signf(x)
		p.z -= pow(ax - 0.15, 2.0) * 7.0
	return p


# The skin at his open collar, in the head's own paint (so chest and neck are one).
static func _chest_mesh() -> ArrayMesh:
	if _cache.has("chest"):
		return _cache["chest"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.5), H.P_SKIN)
	var rows := []
	for i in 14:
		var y := lerpf(1.68, 1.945, i / 13.0)
		var row := []
		for j in 15:
			row.append(M.torso_th(y, lerpf(-1.15, 1.15, j / 14.0), -0.022 * smoothstep(1.875, 1.945, y), 0.0))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z))
	_cache["chest"] = b.commit()
	return _cache["chest"]


# ================================================================ the coat

# The skirt's half width and half depth by height, and how far out from his middle the two front edges hang: beside the
# neck, straight down past his waist, swept out below.
const SKIRT_W := [[0.24, 0.425], [0.4, 0.392], [0.55, 0.36], [0.7, 0.332], [0.9, 0.298], [1.08, 0.27], [1.24, 0.246], [1.36, 0.23]]
const SKIRT_D := [[0.24, 0.325], [0.4, 0.296], [0.55, 0.27], [0.7, 0.246], [0.9, 0.218], [1.08, 0.198], [1.24, 0.182], [1.36, 0.17]]
const EDGE_X := [[0.24, 0.315], [0.45, 0.272], [0.7, 0.226], [1.0, 0.18], [1.2, 0.156], [1.3, 0.146], [1.42, 0.136], [1.55, 0.122],
		[1.7, 0.106], [1.8, 0.096], [1.86, 0.113], [1.9, 0.127]]
const BREAK_Y := 1.44          # where the lapels end down his front
const SLEEVE_END := 0.9
static var _edges := {}


static func _coat_d(y: float, th: float) -> float:
	var at := absf(wrapf(th, -PI, PI))
	var side := pow(absf(sin(th)), 1.6)
	return lerpf(0.016, 0.0275, smoothstep(1.35, 0.5, at)) * lerpf(1.0, 0.6, smoothstep(1.8, 1.9, y)) + 0.03 * smoothstep(1.74, 1.4, y) * side


static func _coat_plain(y: float, th: float, f: float) -> Vector3:
	var up := Vector3.ZERO
	if y > 1.2:
		var yy := clampf(y, 1.2, 1.905)
		var a := PI * 0.5 - th
		up = M.torso_out(yy, a, _coat_d(y, th) - M._root_dip(yy, a) * 2.5, 1.0)
	var low := smoothstep(1.2, 0.35, y)
	var sk := Vector3(sin(th) * K.curve(SKIRT_W, y) * f, y, -0.01 - 0.012 * low + cos(th) * K.curve(SKIRT_D, y) * f)
	return up.lerp(sk, smoothstep(1.37, 1.23, y)) if y > 1.2 else sk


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


static func _fold(th: float, y: float) -> float:
	var s := sin(th * 8.0 + 1.3 * sin(th * 2.0 + 0.7) + 0.5 * sin(y * 4.0 + th))
	var s2 := sin(th * 17.0 + 2.0 * sin(th * 3.0) + y * 2.0)
	return (signf(s) * pow(absf(s), 0.8)) * 0.78 + s2 * 0.22


static func coat_at(y: float, th: float) -> Vector3:
	return _coat_plain(y, th, 1.0 + _fold(th, y) * 0.085 * smoothstep(1.27, 0.55, y))


# The torn hem: long at the two front corners, shorter behind (his boots show, and it clears the floor as he crouches).
static func _hem(th: float) -> float:
	var a := absf(wrapf(th, -PI, PI))
	var corner := G.g(a - _edge_th(0.4), 0.16)
	var base := lerpf(0.33, 0.42, smoothstep(1.4, 2.8, a)) - 0.07 * corner
	return base + 0.2 * (1.0 - G.torn(th * 3.4 + 7.0, 3.0)) * (1.0 - 0.45 * corner)


# The body's own weights down to the waist, then the four coat panels (by the stand-in bones CoatPanels.remapped swaps).
static func coat_weights(p: Vector3) -> Dictionary:
	var base := M.body_weights(p)
	var h := smoothstep(1.33, 1.02, p.y)
	if h <= 0.0 or absf(p.x) > 0.62:
		return base
	var dz := p.z - 0.02
	var a := absf(atan2(p.x, dz))
	var fr := smoothstep(2.05, 1.05, a)
	var sl := smoothstep(-0.22, 0.22, p.x / maxf(Vector2(p.x, dz).length(), 0.001))
	var out := {}
	for k in base:
		out[k] = base[k] * (1.0 - h)
	var st: Array = KR.CoatPanels.STANDINS
	out[st[0]] = h * sl * fr + 0.0001
	out[st[1]] = h * (1.0 - sl) * fr + 0.0001
	out[st[2]] = h * sl * (1.0 - fr) + 0.0001
	out[st[3]] = h * (1.0 - sl) * (1.0 - fr) + 0.0001
	return M._top4(out)


# The lapel's outer edge (x) by height.
const LAPEL_OUT := [[1.44, 0.14], [1.5, 0.152], [1.57, 0.166], [1.65, 0.179], [1.72, 0.19], [1.8, 0.203], [1.825, 0.21]]


static func _coat_mesh() -> ArrayMesh:
	if _cache.has("coat"):
		return _cache["coat"]
	var b := K.Bag.new()
	b.use(coat_weights)
	var ys := [1.905, 1.894, 1.878, 1.85, 1.81, 1.765, 1.715, 1.65, 1.57, 1.48, 1.4, 1.33]
	var nc := 64
	var ns := 12
	var rows := []
	var uvs := []
	var cols := []
	for i in ys.size() + ns:
		var row := []
		var u := []
		var cc := []
		for j in nc + 1:
			var s := float(j) / nc
			s -= 0.11 * sin(TAU * s) / TAU        # (columns closer together by the two front edges)
			var hy := _hem(lerpf(_edge_th(0.5), TAU - _edge_th(0.5), s))
			var y: float = ys[i] if i < ys.size() else lerpf(1.33, hy, pow((i - ys.size() + 1.0) / ns, 0.93))
			var e := _edge_th(y)
			var th := lerpf(e, TAU - e, s)
			var p := coat_at(y, th)
			row.append(p)
			u.append(Vector2(0, y))
			var li := 0.66 + 0.4 * _fold(th, y) * smoothstep(1.32, 0.95, y) + 0.24 * smoothstep(1.0, 1.35, y)
			if y > BREAK_Y and p.z > 0.0:
				# (the lapels' shade on the cloth beside them)
				li *= lerpf(0.42, 1.0, smoothstep(0.0, 0.04, absf(p.x) - K.curve(LAPEL_OUT, y)))
			cc.append(Color(li, 0, clampf((y - hy) / 0.4, 0.0, 1.0), 1))
		var arc := [0.0]
		for j in nc:
			arc.append(float(arc[j]) + (row[j + 1] as Vector3).distance_to(row[j]))
		for j in nc + 1:
			u[j].x = minf(arc[j], float(arc[nc]) - float(arc[j]))
		rows.append(row)
		uvs.append(u)
		cols.append(cc)
	b.paint(Color.WHITE, Q.COAT)
	G.grid_c(b, rows, cols, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.01), false, uvs)
	# the gold cord down both front edges
	b.paint(Color(1, 0, 0), Q.GOLD)
	for side: float in [-1.0, 1.0]:
		var path := []
		var hy := _hem(_edge_th(0.5) * side)
		for i in 27:
			var y := lerpf(1.49, hy + 0.004, i / 26.0)
			path.append(coat_at(y, _edge_th(y) * side))
		G.cord(b, path, func(t: float) -> float: return 0.0056 * (1.0 - 0.5 * smoothstep(0.93, 1.0, t)), 5)
	# the pocket flaps on his hips, gold round their free edges
	for side: float in [-1.0, 1.0]:
		var at := func(s: float, t: float, d: float) -> Vector3:
			var y := 1.235 - t * 0.066 - 0.012 * s
			var th := (_edge_th(y) + 0.2 + s * 0.42) * side
			return coat_at(y, th) + Vector3(sin(th), 0, cos(th)).normalized() * (d + 0.004)
		b.paint(Color(1, 0, 0), Q.PURPLE)
		G.plate(b, at, 7, 5, 0.0, 0.011, 0.1)
		b.paint(Color(1, 0, 0), Q.GOLD)
		var rim := [at.call(0.0, 0.05, 0.01), at.call(0.0, 0.5, 0.011), at.call(0.0, 1.0, 0.011)]
		for i in 5:
			rim.append(at.call((i + 1) / 5.0, 1.0, 0.011))
		rim.append(at.call(1.0, 0.5, 0.011))
		rim.append(at.call(1.0, 0.05, 0.01))
		G.cord(b, rim, 0.004, 4)
	# brass buttons down his right front, two on his left
	for q: Array in [[-1.0, 1.4], [-1.0, 1.31], [-1.0, 1.11], [1.0, 1.38], [1.0, 1.29]]:
		var th := (_edge_th(q[1]) + 0.13) * float(q[0])
		_button(b, coat_at(q[1], th), Vector3(sin(th), 0, cos(th)).normalized(), 0.0125)
	# the green rose on his left lapel (here, where the cloth is seen from both sides: its petals curl)
	b.use(["chest"])
	_rose(b, fc(0.153, 1.752, 0.052), Vector3(0.2, 0.12, 1).normalized(), 0.046)
	# the shirt's frill at each wrist
	for side: float in [-1.0, 1.0]:
		var sfx := ".l" if side > 0.0 else ".r"
		b.use(func(_p: Vector3) -> Dictionary: return {"lowerarm" + sfx: 0.72, "wrist" + sfx: 0.28})
		var fr := []
		for q: Array in [[0.945, 0.043, 0.0], [0.978, 0.05, 0.35], [0.996, 0.055, 0.8], [1.008, 0.058, 1.0]]:
			var row := []
			for j in 45:
				var an := TAU * (j % 44) / 44.0
				var fl := sin(an * 11.0 + 1.2 * sin(an * 2.0 + side))
				row.append(_ring(side, float(q[0]) + 0.003 * sin(an * 5.0) * float(q[2]), float(q[1]) + 0.0048 * fl * float(q[2]), an))
			fr.append(row)
		b.group()
		b.paint(Color(0.9, 0, 0), Q.SHIRT)
		b.grid(fr, func(p: Vector3) -> Vector3: return Vector3(0, p.y - M.ARM_Y, p.z))
	_cache["coat"] = b.commit()
	return _cache["coat"]


static func _button(b, p: Vector3, o: Vector3, r: float) -> void:
	G.lathe(b, p, o, [[0.0, r], [r * 0.5, r * 1.04], [r * 0.66, r * 0.72], [r * 0.88, r * 0.36], [r * 0.9, r * 0.04]], 8, false)


# A point on a round section of his arm at x: r out from the arm's middle, `an` round from the top toward his front.
static func _ring(side: float, x: float, r: float, an: float) -> Vector3:
	var c := M.arm_center(side, x)
	return c + Vector3(0, cos(an), sin(an)) * r


# ================================================================ the sleeves and their cuffs

static func _sleeves(b) -> void:
	for side: float in [-1.0, 1.0]:
		var xs := []
		var x := M.ARM_X0
		while x < SLEEVE_END - 0.004:
			xs.append(x)
			x += minf(lerpf(0.03, 0.007, G.g(x - M.ARM_X0, 0.03)), minf(lerpf(0.03, 0.017, G.g(x - 0.26, 0.07)), lerpf(0.03, 0.0165, G.g(x - M.ELBOW_X, 0.09))))
		xs.append(SLEEVE_END)
		var sides := 16
		var rows := []
		var cols := []
		for xx: float in xs:
			var row := []
			var cc := []
			# (0 at the shoulder's joint, 4.5 at the elbow, 8 at the wrist)
			var f := (xx - 0.254) / 0.375 * 4.5 if xx < M.ELBOW_X else 4.5 + (xx - M.ELBOW_X) / 0.3505 * 3.5
			for j in sides + 1:
				var an := TAU * (j % sides) / sides
				var inn := maxf(sin(an), 0.0)
				var el := G.g(f - 4.5, 1.4)
				# creases gathered inside the elbow, long slanting pulls down the upper arm and the forearm
				var wr := el * (0.4 + inn) * G.crease(f * 1.9 + 0.5 * cos(an) + 0.8 * K.noise2(cos(an) * 1.6 + side * 4.0, f + sin(an) * 1.6))
				wr += 0.75 * smoothstep(-0.4, 1.2, f) * (1.0 - 0.6 * el) * G.crease(f * 0.95 + 1.2 * cos(an + 0.6 * side) + 1.8 * K.noise2(sin(an) * 1.3 + 5.0, f * 0.7 + side + cos(an) * 1.3))
				var fall := smoothstep(-0.4, 1.0, f)
				var d := 0.0145 + 0.007 * smoothstep(3.6, 5.5, f)
				if xx < M.ARM_JOIN:
					var ft: Array = M._foot(an)
					var at_foot := _coat_d(float(ft[4].x), PI * 0.5 - float(ft[4].y)) - M._root_dip(float(ft[4].x), float(ft[4].y)) * 2.5
					d = lerpf(at_foot, d, smoothstep(0.0, 1.0, (xx - M.ARM_X0) / (M.ARM_JOIN - M.ARM_X0)))
				row.append(M.arm_point(side, xx, an, d + 0.0068 * wr * fall))
				cc.append(Color(clampf(0.82 + 0.4 * wr * fall, 0.25, 1.05), 0, 1, 1))
			rows.append(row)
			cols.append(cc)
		b.use(M.rule())
		b.group()
		b.paint(Color.WHITE, Q.SLEEVE)
		G.grid_c(b, rows, cols, func(p: Vector3) -> Vector3:
			var c := M.arm_center(side, absf(p.x))
			return Vector3(-side * 0.02 if absf(p.x) < 0.16 else 0.0, p.y - c.y, p.z - c.z))
		_cuff(b, side)


# The cuff, turned back: widest at its free edge toward the elbow, a point drawn up on its outer side.
static func _cuff(b, side: float) -> void:
	var sfx := ".l" if side > 0.0 else ".r"
	b.use(func(_p: Vector3) -> Dictionary: return {"lowerarm" + sfx: 1.0})
	var out_a := 0.0
	var prof := [[0.97, 0.05], [0.973, 0.0605], [0.967, 0.0655], [0.94, 0.0685], [0.905, 0.074], [0.872, 0.0805], [0.858, 0.0835], [0.854, 0.0815], [0.857, 0.076], [0.885, 0.064]]
	var n := 20
	var tip := func(an: float, x: float) -> float: return -0.013 * G.g(wrapf(an - out_a, -PI, PI), 0.6) * smoothstep(0.93, 0.865, x)
	var rows := []
	var uvs := []
	var uv2s := []
	for q: Array in prof:
		var row := []
		var u := []
		var u2 := []
		for j in n + 1:
			var an := TAU * (j % n) / n
			row.append(_ring(side, float(q[0]) + float(tip.call(an, q[0])), float(q[1]) * (1.0 + 0.012 * sin(an * 5.0 + side)), an))
			u.append(Vector2(float(j) / n * 0.5, (0.97 - float(q[0])) + 0.03))
			u2.append(Vector2(0.0, 9.0))
		rows.append(row)
		uvs.append(u)
		uv2s.append(u2)
	b.group()
	b.paint(Color(1, 0, 0), Q.PURPLE)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var c := M.arm_center(side, absf(p.x))
		return Vector3(0, p.y - c.y, p.z - c.z), false, uvs, uv2s)
	b.paint(Color(1, 0, 0), Q.GOLD)
	for q: Array in [[0.8555, 0.0835, 1.0], [0.967, 0.0665, 0.0]]:
		var path := []
		for j in n + 1:
			var an := TAU * (j % n) / n
			path.append(_ring(side, float(q[0]) + float(tip.call(an, q[0])) * float(q[2]), q[1], an))
		G.cord(b, path, 0.0045, 4, false)
	for k in 2:
		var an := out_a + 0.75
		var o := Vector3(0, cos(an), sin(an))
		_button(b, _ring(side, 0.935 - 0.032 * k, 0.068 + 0.0052 * k, an), o, 0.0078)


# ================================================================ the front: shirt, waistcoat, lapels, medallion, rose

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	_sleeves(b)
	b.use(M.rule())
	_shirt_and_vest(b)
	_lapels(b)
	_jewels(b)
	GEAR.gloves(b)
	_cache["body"] = b.commit()
	return _cache["body"]


static func _shirt_and_vest(b) -> void:
	# the shirt: two fronts, open at the throat, a button under the medallion's chain
	for side: float in [-1.0, 1.0]:
		b.paint(Color(0.92, 0, 0), Q.SHIRT)
		G.plate(b, func(s: float, t: float, d: float) -> Vector3:
			var y := lerpf(1.9, 1.53, t)
			var xi := K.curve([[1.53, -0.008], [1.745, -0.008], [1.78, 0.004], [1.81, 0.022], [1.86, 0.05], [1.9, 0.07]], y)
			return fc(lerpf(xi, 0.14, s) * side, y, d + 0.0035 * sin(s * 13.0 + y * 40.0) * s * (1.0 - s) + (0.0015 if side > 0.0 else 0.0)), 6, 11, -0.002, 0.0085, 0.08)
	b.paint(Color(0.8, 0, 0), Q.SHIRT)
	b.paint(Color(0.5, 0, 0), Q.SHIRT)
	for y: float in [1.748, 1.703]:
		_button(b, fc(0.003, y, 0.011), Vector3(0, 0.1, 1).normalized(), 0.0066)
	# the waistcoat: two fronts, crossed over a little, two points below. Dark where the coat's edge hangs over it.
	for side: float in [-1.0, 1.0]:
		var at := func(s: float, t: float, d: float) -> Vector3:
			var y := lerpf(1.88, 1.262, t)
			var xi := K.curve([[1.262, 0.028], [1.32, -0.004], [1.4, -0.008], [1.575, -0.008], [1.64, 0.022], [1.72, 0.053], [1.8, 0.075], [1.88, 0.09]], y)
			var x := lerpf(xi, 0.196, s)
			y -= 0.05 * smoothstep(0.86, 1.0, t) * G.g(s - 0.34, 0.27)
			return fc(x * side, y, d + (0.0028 if side > 0.0 else 0.0) * G.g(x, 0.02))
		var shade := func(s: float, t: float) -> float:
			var p: Vector3 = at.call(s, t, 0.0)
			# (the lapels' shadow, and below them the coat's own edge's)
			var e := K.curve(EDGE_X, p.y) - 0.016 * smoothstep(BREAK_Y - 0.03, BREAK_Y + 0.02, p.y)
			return lerpf(1.0, 0.06, smoothstep(e - 0.052, e - 0.01, absf(p.x)))
		b.paint(Color(1, 0, 0), Q.VEST)
		G.plate(b, at, 12, 15, 0.003, 0.0115, 0.05, Color(1, 0, 0), shade)
		b.paint(Color(0.9, 0, 0), Q.GOLD)
		var hem := []
		for i in 10:
			hem.append(at.call(i / 9.0 * 0.72 + 0.01, 1.0, 0.009))
		G.cord(b, hem, 0.003, 4)
		# its own narrow lapel along the V
		b.paint(Color(0.88, 0, 0), Q.PURPLE)
		var roll := func(s: float, t: float, d: float) -> Vector3:
			var y := lerpf(1.875, 1.578, t)
			var xi := K.curve([[1.57, -0.004], [1.64, 0.022], [1.72, 0.053], [1.8, 0.075], [1.88, 0.09]], y)
			return fc((xi + s * (0.016 + 0.03 * sin(PI * minf(t * 0.8 + 0.12, 1.0)))) * side, y - s * 0.012, d)
		# (of the waistcoat's cloth: COLOR.g a half; the coat's lapel throws its shadow on it too)
		G.plate(b, roll, 8, 12, 0.009, 0.0175, 0.14, Color(1, 0.5, 0), func(s: float, t: float) -> float:
			var p: Vector3 = roll.call(s, t, 0.0)
			return lerpf(1.0, 0.06, smoothstep(0.056, 0.012, K.curve(EDGE_X, p.y) - absf(p.x))))
	b.paint(Color(1, 0, 0), Q.GOLD)
	for k in 5:
		_button(b, fc(0.002, 1.542 - 0.058 * k, 0.0135), Vector3(0, 0.05, 1).normalized(), 0.0118)
	# the shirt's collar, wide open, its points out over the coat's
	b.use(["chest"])
	for side: float in [-1.0, 1.0]:
		var c0 := K.spline(G.mir([Vector3(0, 1.978, -0.092), Vector3(0.068, 1.974, -0.07), Vector3(0.1, 1.957, -0.005), Vector3(0.094, 1.938, 0.064), Vector3(0.074, 1.886, 0.132)], side), 24)
		var c1 := K.spline(G.mir([Vector3(0, 1.915, -0.13), Vector3(0.105, 1.93, -0.112), Vector3(0.162, 1.94, -0.015), Vector3(0.166, 1.92, 0.08), fc(0.132, 1.815, 0.07)], side), 24)
		b.paint(Color(1, 0, 0), Q.SHIRT)
		G.plate(b, func(s: float, t: float, d: float) -> Vector3:
			var k := mini(int(t * 24.0), 23)
			var p := (c0[k] as Vector3).lerp(c0[k + 1], t * 24.0 - k).lerp((c1[k] as Vector3).lerp(c1[k + 1], t * 24.0 - k), s)
			var o := Vector3(p.x, 0.1, p.z + 0.01).normalized()
			return p + o * (d + 0.015 * sin(PI * s) + 0.004 + 0.007 * smoothstep(0.6, 1.0, t) * s), 6, 14, 0.0, 0.007, 0.09)
		# (its inside, seen where it stands off his neck)
		var rows := []
		for i in 13:
			var t := i / 12.0
			var k := mini(int(t * 24.0), 23)
			var p := (c0[k] as Vector3).lerp(c0[k + 1], t * 24.0 - k)
			var o := Vector3(p.x, 0.0, p.z + 0.01).normalized()
			rows.append([p + o * 0.004, p + Vector3(0, -0.05, 0) + o * 0.001])
		b.group()
		b.paint(Color(0.6, 0, 0), Q.SHIRT)
		b.grid(rows, func(p: Vector3) -> Vector3: return -Vector3(p.x, 0.0, p.z + 0.01))
	b.use(M.rule())


# The coat's lapels (a peak at the top of each), the collar behind them with a notch between, gold round both.
static func _lapels(b) -> void:
	for side: float in [-1.0, 1.0]:
		b.use(M.rule())
		var at := func(s: float, t: float, d: float) -> Vector3:
			var y := lerpf(1.852, BREAK_Y - 0.01, t)
			var ym := lerpf(1.826, BREAK_Y, t)
			var x := lerpf(K.curve(EDGE_X, y) - 0.016, K.curve(LAPEL_OUT, ym), s)
			y = lerpf(y, ym, s) - 0.014 * G.g(s - 0.6, 0.2) * (1.0 - smoothstep(0.0, 0.3, t))
			# (rolling over at the crease, standing off the chest toward its outer edge)
			return fc(x * side, y, d + _coat_d(y, 0.4) - 0.012 - 0.012 * smoothstep(0.16, 0.0, t) * smoothstep(0.75, 0.5, s) + 0.013 * sin(PI * minf(s * 1.6, 1.0)) * (1.0 - 0.4 * t) - 0.012 * smoothstep(0.75, 1.0, t))
		b.paint(Color(1.05, 0, 0), Q.PURPLE)
		G.plate(b, at, 8, 16, 0.012, 0.038, 0.1)
		b.paint(Color(1, 0, 0), Q.GOLD)
		var rim := []
		for i in 6:
			rim.append(at.call(lerpf(0.62, 1.0, i / 6.0), 0.0, 0.032))
		for i in 21:
			rim.append(at.call(1.0, i / 20.0, 0.031))
		G.cord(b, rim, 0.0046, 5)
		b.use(["chest"])
		var c0 := K.spline(G.mir([Vector3(-0.01, 1.945, -0.105), Vector3(0.09, 1.94, -0.08), Vector3(0.122, 1.928, -0.01), Vector3(0.108, 1.9, 0.07), fc(0.088, 1.812, 0.036)], side), 24)
		var c1 := K.spline(G.mir([Vector3(-0.01, 1.855, -0.15), Vector3(0.13, 1.857, -0.128), Vector3(0.2, 1.876, -0.03), fc(0.198, 1.875, 0.036), fc(0.166, 1.815, 0.036)], side), 24)
		var cat := func(s: float, t: float, d: float) -> Vector3:
			var k := mini(int(t * 24.0), 23)
			var p := (c0[k] as Vector3).lerp(c0[k + 1], t * 24.0 - k).lerp((c1[k] as Vector3).lerp(c1[k + 1], t * 24.0 - k), s)
			return p + Vector3(p.x, 0.12, p.z + 0.02).normalized() * (d + 0.008 * sin(PI * s))
		b.paint(Color(1.05, 0, 0), Q.PURPLE)
		G.plate(b, cat, 6, 15, 0.0, 0.012, 0.12)
		b.paint(Color(1, 0, 0), Q.GOLD)
		var cr := []
		for i in 17:
			cr.append(cat.call(1.0, i / 16.0, 0.01))
		for i in 3:
			cr.append(cat.call(1.0 - (i + 1) / 3.0 * 0.45, 1.0, 0.01))
		G.cord(b, cr, 0.0046, 5)


const MEDAL_R := 0.043


static func _jewels(b) -> void:
	b.use(["chest"])
	var mc := fc(-0.003, 1.633, 0.026)
	b.paint(Color(1, 0, 0), Q.GOLD)
	for side: float in [-1.0, 1.0]:
		G.chain(b, K.spline([fc(0.077 * side, 1.898, 0.008), fc(0.068 * side, 1.835, 0.024), fc(0.036 * side, 1.75, 0.027), mc + Vector3(0.005 * side, 0.052, 0.002)], 30), 0.025, 0.0034)
	var mn := Vector3(0, 0.1, 1).normalized()
	G.torus(b, mc + Vector3(0, 0.05, 0.002), Vector3(1, 0, 0), 0.0075, 0.0024, 8, 4)
	G.lathe(b, mc, mn, [[-0.004, MEDAL_R - 0.01], [-0.003, MEDAL_R], [0.0035, MEDAL_R + 0.0015], [0.0075, MEDAL_R], [0.0085, MEDAL_R - 0.0032], [0.006, MEDAL_R - 0.0052]], 28, false)
	# its face: UV.x runs to the right as you look at him, so his name reads the right way round
	b.group()
	b.paint(Color.WHITE, Q.MEDAL)
	var ry := mn.cross(Vector3.RIGHT)
	var rows := []
	var uvs := []
	for i in 4:
		var row := []
		var u := []
		for j in 25:
			var a := TAU * (j % 24) / 24.0
			var r := i / 3.0
			row.append(mc + mn * (0.006 + 0.0022 * (1.0 - r * r)) + (Vector3.RIGHT * cos(a) + ry * sin(a)) * (MEDAL_R - 0.0045) * r)
			u.append(Vector2(cos(a), sin(a)) * r)
		rows.append(row)
		uvs.append(u)
	b.grid(rows, func(_p: Vector3) -> Vector3: return mn, false, uvs)
	# the pin on his other lapel: a small bronze imp's head round a green stone
	b.paint(Color(0.85, 0, 0), Q.GOLD)
	var pc := fc(-0.149, 1.755, 0.064)
	var pn := Vector3(-0.2, 0.1, 1).normalized()
	G.torus(b, pc, pn, 0.0155, 0.0036, 12, 4)
	for s: float in [-1.0, 1.0]:
		G.cord(b, K.spline([pc + Vector3(0.007 * s, 0.014, 0.002), pc + Vector3(0.0165 * s, 0.024, 0.003), pc + Vector3(0.0185 * s, 0.037, 0.003), pc + Vector3(0.0115 * s, 0.047, 0.003)], 6), func(t: float) -> float: return 0.0044 * (1.0 - 0.85 * t), 4)
	b.group()
	b.paint(Color(1, 1, 0), Q.VIAL)
	b.blob(pc, 5, 8, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.0118, d.y * 0.0118, d.z * 0.008))


static func _rose(b, c: Vector3, n: Vector3, r: float) -> void:
	var x := n.cross(Vector3.UP).normalized()
	var y := x.cross(n)
	b.group()
	b.paint(Color(0.8, 0.45, 0), Q.ROSE)
	b.blob(c + n * r * 0.42, 5, 8, func(d: Vector3) -> Vector3: return d * r * 0.24)
	b.group()
	b.paint(Color(0.5, 0.15, 0), Q.ROSE)
	b.blob(c + n * r * 0.02, 5, 10, func(d: Vector3) -> Vector3: return (d - n * d.dot(n) * 0.7) * r * 0.62)
	for q: Array in [[0.5, 1.5], [2.5, 1.45], [4.1, 1.5], [5.4, 1.35]]:
		var a: float = q[0]
		var d := x * cos(a) + y * sin(a)
		var s := n.cross(d)
		var rows := []
		var cc := []
		for i in 6:
			var t := i / 5.0
			var w := 0.36 * r * pow(sin(PI * pow(t, 0.75)), 0.9) if t > 0.0 and t < 1.0 else 0.0004
			var row := []
			var cr := []
			for j in 3:
				var u := j - 1.0
				row.append(c + d * r * (0.3 + float(q[1]) * t) + s * w * u + n * (-0.008 + 0.006 * absf(u) - 0.01 * t * t))
				cr.append(Color(1.0, 0.25 + 0.6 * absf(u) * t, 0))
			rows.append(row)
			cc.append(cr)
		b.group()
		b.paint(Color.WHITE, Q.LEAF)
		G.grid_c(b, rows, cc, func(_p: Vector3) -> Vector3: return n)
	# petals in five rounds, the outer ones open and curling back
	for ring: Array in [[6, 0.0, 1.0, -0.012, 0.36], [5, 0.5, 0.8, -0.002, 0.5], [5, 0.1, 0.62, 0.006, 0.66], [4, 0.7, 0.42, 0.012, 0.82], [3, 0.2, 0.24, 0.016, 0.95]]:
		var cnt := int(ring[0])
		for k in cnt:
			var a0 := TAU * (k + float(ring[1])) / cnt
			var rows := []
			var cc := []
			for i in 5:
				var t := i / 4.0
				var row := []
				var cr := []
				for j in 5:
					var u := j / 2.0 - 1.0
					var a := a0 + (PI / cnt) * 1.28 * u * sqrt(1.0 - 0.55 * pow(t, 5.0) * u * u)
					var rad := r * float(ring[2]) * lerpf(0.42, 1.0, t) * (1.0 - 0.1 * u * u * t)
					var up := float(ring[3]) + r * float(ring[4]) * 0.62 * sin(t * PI * 0.62) - r * 0.18 * smoothstep(0.7, 1.0, t) * (1.4 - float(ring[4]))
					row.append(c + (x * cos(a) + y * sin(a)) * rad + n * up)
					cr.append(Color(lerpf(0.35, 1.0, pow(t, 0.7)), lerpf(0.2, 1.0, pow(t, 1.3)), 0))
				rows.append(row)
				cc.append(cr)
			b.group()
			b.paint(Color.WHITE, Q.ROSE)
			var mid := (x * cos(a0) + y * sin(a0))
			G.grid_c(b, rows, cc, func(_p: Vector3) -> Vector3: return n + mid * 0.5)
