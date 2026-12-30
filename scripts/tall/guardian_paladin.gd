# The Guardian Paladin angel (Dec 8, from the SDXL concepts in tools/previews/concepts/more/paladin_guard_*): a holy
# knight in white enamel plate with gold filigree, and the twin of the Fallen Paladin (fallen_paladin.gd), who wears
# the very same armour gone black and scorched. Both are built here (every builder takes `fallen`), on the men's figure
# (tall_figure_m.gd, M), so the body under them is one body:
#  - the helm is guardian_paladin_head.gd's: a closed great helm with a gold face plate and a T-visor, gold wings at the
#    temples;
#  - a white enamel cuirass, its keel and abdomen scrolled in gold wire (drawn: SHADER's chest_filigree), a gold sun on
#    the chest with gold feather plates fanning from it like wings; a gorget in lames, gold-rimmed;
#  - pauldrons shaped like small folded wings: a gold cap drawn in rows of little coverts and five long gold feathers
#    lying down the outside of the arm like a folded wing's primaries (plate_feather);
#  - rerebraces, couters, vambraces with gold bands and a gold ridge, flared gold gauntlet cuffs, plated gauntlets;
#  - a leather girdle studded with gold plaques round a gold sun buckle, a fauld of three lames;
#  - a long white tabard hanging from the girdle to below the knee in a point (gold borders, a winged sun, a chain of
#    gold lozenges down the middle), bone-driven by the Knight's helpers (knight_cape.gd: the "tabard" chain, so no new
#    bones);
#  - the legs: mail hose, cuisses, three enamel feather tassets over each thigh, gold knee cops with little gold wings,
#    greaves with a gold ridge, sabatons with gold toe caps;
#  - a kite shield on his left forearm (rigid on lowerarm.l): white enamel, gold rim, a gold cross pattee and a sun boss;
#  - big white wings, gold-tipped coverts, in span sections (Arm, Forearm, Hand) for the articulated wing system;
#  - his own crown: a gold halo ringed with sunburst points, turning slowly.
# The Fallen's differences are listed in fallen_paladin.gd; the geometry that differs is spikes on the pauldrons,
# couters and knees, pointed feather tips and a tattered tabard; the rest is the shader (#define FALLEN).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose), skinned by K's Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/guardian_paladin_head.gd")
const Sway = preload("res://scripts/tall/knight_cape.gd")
const TH = preload("res://scripts/tall/trim_hidden.gd")
const NAME := "GuardianPaladin"
const LABEL := "Guardian Paladin"
const ROLE := "angel"
const CROWN := "sunburst_halo"
const CROWN_LABEL := "Sunburst halo"

# Colours as seen (the shader turns them linear). The Fallen's are the same keys (fallen_paladin.gd's twin).
const PALETTE := {
	"enamel": "#eee4cf", "enamel_dark": "#857a68", "gold": "#f2bb45", "gold_light": "#ffe7a0", "gold_dark": "#9a6a1e",
	"mail": "#c6cbd2", "mail_dark": "#626872", "cloth": "#f4eddd", "cloth_dark": "#cfc5b0",
	"leather": "#6e4429", "leather_dark": "#3a2314", "sun": "#ffd873", "dark": "#15161c",
	"ember": "#ffd27a", "ember_hot": "#fff3c8", "ember_deep": "#a06a10",
}
const PALETTE_FALLEN := {
	"enamel": "#2b2725", "enamel_dark": "#0b0a0a", "gold": "#8d5c2f", "gold_light": "#b98549", "gold_dark": "#3a2010",
	"mail": "#4a4440", "mail_dark": "#161312", "cloth": "#7e1517", "cloth_dark": "#2a0607",
	"leather": "#2e1d14", "leather_dark": "#120a06", "sun": "#ff4a14", "dark": "#080606",
	"ember": "#ff4a10", "ember_hot": "#ffc35a", "ember_deep": "#5a0802",
}

const P_MAIL := H.P_MAIL
const P_PLATE := H.P_PLATE
const P_GOLD := H.P_GOLD
const P_LEATHER := H.P_LEATHER
const P_CLOTH := H.P_CLOTH
const P_GOLDPLATE := H.P_GOLDPLATE
const P_LAME := H.P_LAME
const P_GLOVE := H.P_GLOVE
const P_SUN := H.P_SUN
const P_SHIELD := H.P_SHIELD
const P_BOOT := H.P_BOOT
const P_COVERT := H.P_COVERT

# His crouch (the Knight's: a touch shallower in the thighs, so the tabard and the tassets ride the knees).
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -34.0], "upperleg.r": [Vector3.RIGHT, -34.0],
		"lowerleg.l": [Vector3.RIGHT, 56.0], "lowerleg.r": [Vector3.RIGHT, 56.0],
		"foot.l": [Vector3.RIGHT, -22.0], "foot.r": [Vector3.RIGHT, -22.0],
		"spine": [Vector3.RIGHT, 14.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -14.0],
	},
	"drop": 0.12,
}

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, _role: String, _skin_hex: String) -> void:
	add_body(sk, slot, false)


# A paladin's piece for a slot (`fallen`: the Fallen's).
static func add_body(sk: Skeleton3D, slot: String, fallen: bool) -> void:
	var helpers := Sway.ensure_bones(sk)    # (before the first K.put makes the skin)
	var m := material(fallen, false)
	var tag := "FPaladin_" if fallen else "GPaladin_"
	match slot:
		"head":
			K.put(sk, tag + "Helm", H.helm_mesh(fallen), m)
		"upper":
			K.put(sk, tag + "Body", _body_mesh_f() if fallen else _body_mesh(), m)
			K.put(sk, tag + "Armour", _armour_mesh(fallen), m)
			K.put(sk, tag + "Tabard", Sway.remapped(_tabard_mesh(fallen), sk, helpers), material(fallen, true))
			if helpers and not sk.get_children().any(func(n: Node) -> bool: return n.get_script() == Sway):
				var sway: SkeletonModifier3D = Sway.new()
				sway.name = "PaladinTabard"
				sk.add_child(sway)
		"lower":
			K.put(sk, tag + "Legs", _legs_mesh(fallen), m)


static func hull() -> PackedVector3Array:
	return H.hull()


# ---------------- small helpers ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# A weight rule that skins everything with the weights the body has at `root` (spikes: they ride where they grow).
static func _fixed_rule(root: Vector3) -> Callable:
	var w := M.body_weights(root)
	return func(_p: Vector3) -> Dictionary: return w


# A ring round the arm from x0 to x1, d out (rounded edges). UV: (round, across 0..1).
static func _band(b, side: float, x0: float, x1: float, d: float, segs := 20) -> void:
	var rows := []
	var uvs := []
	var prof := [[0.0, -0.003], [0.12, 0.0], [0.88, 0.0], [1.0, -0.003]]
	for k in prof.size():
		var x := lerpf(x0, x1, prof[k][0])
		var row := []
		var uvr := []
		for j in segs:
			row.append(M.arm_point(side, x, TAU * j / segs, d + float(prof[k][1])))
			uvr.append(Vector2(float(j) / segs, float(k) / 3.0))
		rows.append(row)
		uvs.append(uvr)
	var ac := Vector3((x0 + x1) * 0.5 * side, M.ARM_Y, 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(0, p.y - ac.y, p.z - ac.z), true, uvs)


# ---------------- the body under the armour ----------------

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1), P_MAIL)
	M.torso(b, 34, 1.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_MAIL)
		M.arm(b, side, -1.0, 16)
	_cache["body"] = M.true_normals(b, b.commit())
	return _cache["body"]


# (Dec 14, the triangle trim) The Fallen's body less what his armour hides in every pose (measured from all round on
# 24 poses): the mail under the cuirass, the top of the neck inside the helm and gorget, and the arms' mail where
# the vambraces close round it. The Guardian keeps the whole body (not measured). trim_hidden.gd.
const F_CUIRASS := [1.475, 1.6, 1.675]   # (torso, all corners between the first two, or the first and last nearer his middle)
const F_NECK_TOP := 1.95
const F_VAMBRACE := [0.455, 0.525]  # (|x| along the arms at rest)

static func _body_mesh_f() -> ArrayMesh:
	if not _cache.has("body_f"):
		_cache["body_f"] = TH.cull(_body_mesh(), func(_c: Vector3, _part: float, cs: Array) -> bool:
			return cs.all(func(p: Vector3) -> bool: return absf(p.x) < 0.25 and p.y > F_CUIRASS[0] and p.y < F_CUIRASS[1]) \
					or cs.all(func(p: Vector3) -> bool: return absf(p.x) < 0.15 and p.y > F_CUIRASS[0] and p.y < F_CUIRASS[2]) \
					or cs.all(func(p: Vector3) -> bool: return p.y > F_NECK_TOP) \
					or cs.all(func(p: Vector3) -> bool: return absf(p.x) > F_VAMBRACE[0] and absf(p.x) < F_VAMBRACE[1]))
	return _cache["body_f"]


# ---------------- the gauntlets (built with the armour) ----------------

const HAND_X0 := 0.966
const HAND_X1 := 1.084
const FINGER_X0 := 1.076


# The hand's half width and half height at x along it (tall_figure_m.gd's hand), and its middle line's z.
static func _hand_hw(x: float) -> float:
	var t := clampf((x - 0.972) / 0.114, 0.0, 1.0)
	return lerpf(0.0395, 0.0445, smoothstep(0.0, 0.45, t)) - 0.003 * smoothstep(0.85, 1.0, t)


static func _hand_hh(x: float) -> float:
	var t := clampf((x - 0.972) / 0.114, 0.0, 1.0)
	return lerpf(0.0285, 0.016, smoothstep(0.0, 0.7, t))


static func _hand_z() -> float:
	return K.curve(M.ARM_ZS, 1.0) + 0.004


# A finger's (or the thumb's) line, from its root to its tip.
static func _finger_path(side: float, f: int) -> Array:
	var z0 := _hand_z()
	var ay := M.ARM_Y
	if f == 4:
		return K.spline([Vector3(0.985 * side, ay - 0.006, z0 + 0.032), Vector3(1.03 * side, ay - 0.013, z0 + 0.057),
				Vector3(1.066 * side, ay - 0.022, z0 + 0.066)], 12)
	var z := z0 + lerpf(0.029, -0.028, f / 3.0)
	var len: float = [0.088, 0.098, 0.093, 0.074][f]
	return K.spline([Vector3(FINGER_X0 * side, ay - 0.001, z), Vector3((FINGER_X0 + len * 0.42) * side, ay - 0.004, z),
			Vector3((FINGER_X0 + len * 0.75) * side, ay - 0.012, z), Vector3((FINGER_X0 + len) * side, ay - 0.025, z)], 12)


# Plate gauntlets: a leather glove under it all; over the back of the hand three overlapping lames, each gold-edged toward
# the fingers; a gold knuckle roll; each finger a row of overlapping plate lames down to a rounded tip; the thumb two.
# (The cuff flaring over the wrist is _arm_plates'.)
static func _gauntlet(b, side: float) -> void:
	var z0 := _hand_z()
	var ay := M.ARM_Y
	# the glove: the palm, under the plates
	b.group()
	b.paint(Color(1, 1, 1), P_GLOVE)
	var rings := []
	for i in 7:
		var x := lerpf(HAND_X0, HAND_X1, float(i) / 6.0)
		var ring := []
		for j in 14:
			var a := TAU * j / 14.0
			ring.append(Vector3(x * side, ay - 0.002 + sin(a) * (_hand_hh(x) + 0.004), z0 + cos(a) * (_hand_hw(x) + 0.004)))
		rings.append(ring)
	b.tube(rings, true)
	# the back of the hand: three lames, the one nearer the wrist lying over the next
	var lames := [[0.962, 1.012, 0.0118], [1.003, 1.048, 0.0104], [1.04, 1.088, 0.009]]
	for l in lames.size():
		var e: Array = lames[l]
		b.group()
		b.paint(Color(1, 1, 1), P_LAME)
		var rows := []
		var uvs := []
		for i in 5:
			var t := float(i) / 4.0
			var x: float = lerpf(float(e[0]), float(e[1]), t)
			var row := []
			var uvr := []
			for j in 13:
				var s := float(j) / 12.0
				var a := lerpf(-0.42, PI + 0.42, s)
				var off: float = float(e[2]) * (1.0 - 0.35 * pow(absf(s * 2.0 - 1.0), 6.0))
				row.append(Vector3(x * side, ay - 0.002 + sin(a) * (_hand_hh(x) + off), z0 + cos(a) * (_hand_hw(x) + off)))
				uvr.append(Vector2(s, t))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(0.0, p.y - ay, p.z - z0), false, uvs)
	# the knuckle roll
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var roll := []
	for k in 9:
		var a := lerpf(0.05, PI - 0.05, k / 8.0)
		var x := 1.074
		roll.append(Vector3(x * side, ay - 0.002 + sin(a) * (_hand_hh(x) + 0.0125), z0 + cos(a) * (_hand_hw(x) + 0.0105)))
	b.round_tube(roll, Vector3(side, 0, 0), 6, func(_t: float) -> float: return 0.0036)
	# the fingers and the thumb: lames overlapping toward the tip
	for f in 5:
		var path := _finger_path(side, f)
		var n := path.size() - 1
		var r0: float = [0.0098, 0.0098, 0.0098, 0.0087, 0.0122][f] + 0.0042
		var cuts: Array = [[0, 5], [4, 9], [8, 12]] if f < 4 else [[0, 7], [6, 12]]
		for c in cuts.size():
			var i0: int = cuts[c][0]
			var i1: int = cuts[c][1]
			var sub := path.slice(i0, i1 + 1)
			var last := c == cuts.size() - 1
			b.group()
			b.paint(Color(1, 1, 1), P_LAME)
			b.round_tube(sub, Vector3.UP, 8, func(t: float) -> float:
				var tg := (i0 + t * (i1 - i0)) / float(n)
				var r := r0 * (1.0 - 0.28 * tg) * (1.07 - 0.07 * t)
				if last:
					r *= sqrt(maxf(1.0 - pow(smoothstep(0.55, 1.0, t), 2.0) * 0.9, 0.0))
				return r)


# ---------------- the armour ----------------

# The cuirass's top edge by the angle round him: high at the collar front and back, scooped under each arm.
static func _cuirass_top(a: float) -> float:
	var from_side := acos(absf(cos(a)))
	return lerpf(1.878, 1.708, smoothstep(1.38, 0.78, from_side))


# How far out the cuirass stands at (y, a): a keel down the front, flared over the waist.
static func _cuirass_d(y: float, a: float) -> float:
	var front := g(wrapf(a - PI * 0.5, -PI, PI), 0.15) * smoothstep(1.36, 1.5, y)
	return 0.015 + 0.0062 * front + 0.007 * smoothstep(1.36, 1.27, y)


# The chest's chart: (x across his front, y up) -> on the cuirass, `l` out from it.
static func _chest_at(q: Vector2, l: float) -> Vector3:
	var a := M.front_a(q.y, q.x)
	return M.torso_out(q.y, a, _cuirass_d(q.y, a) + l, 1.0)


static func _armour_mesh(fallen: bool) -> ArrayMesh:
	var key := "armour_f" if fallen else "armour"
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(M.rule())
	_cuirass(b)
	_fauld(b)
	_girdle(b)
	_gorget(b)
	_chest_sun(b, fallen)
	for side: float in [-1.0, 1.0]:
		b.use(M.rule())
		_pauldron(b, side, fallen)
		b.use(M.rule())
		_arm_plates(b, side, fallen)
		b.use(M.rule())
		_gauntlet(b, side)
	_shield(b, fallen)
	_cache[key] = b.commit()
	return _cache[key]


static func _cuirass(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_PLATE)
	var segs := 48
	var ny := 26
	var y0 := 1.255
	var rows := []
	for i in ny:
		var row := []
		for j in segs:
			var a := TAU * j / segs - PI * 0.5
			var y := lerpf(y0, _cuirass_top(a), float(i) / (ny - 1))
			row.append(M.torso_out(y, a, _cuirass_d(y, a), 1.0))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.005), true)
	# a gold roll round the top edge (collar and armholes)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var path := []
	for j in segs:
		var a := TAU * j / segs - PI * 0.5
		var y := _cuirass_top(a)
		path.append(M.torso_out(y, a, _cuirass_d(y, a) - 0.001, 1.0))
	H.loop_tube(b, path, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), 6, 0.0058)


# The fauld: three lames under the girdle, each over the one below, flaring a little.
static func _fauld(b) -> void:
	for k in 3:
		b.group()
		b.paint(Color(1, 1, 1), P_LAME)
		var top := 1.27 - 0.068 * k
		var bot := top - 0.085
		var rows := []
		var uvs := []
		for i in 5:
			var t := float(i) / 4.0
			var y := lerpf(top, bot, t)
			var row := []
			var uvr := []
			for j in 48:
				var a := TAU * j / 48.0 - PI * 0.5
				var d := 0.026 + 0.008 * k + 0.012 * t + 0.004 * smoothstep(0.0, -0.9, sin(a))
				row.append(M.torso_out(y, a, d, 1.0))
				uvr.append(Vector2(float(j) / 48.0, t))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true, uvs)


# The girdle: a dark leather belt studded with gold plaques round a gold sun buckle.
const BELT_Y := 1.302
static func _girdle(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_LEATHER)
	var prof := [[1.264, 0.03], [1.267, 0.036], [1.337, 0.036], [1.34, 0.03]]
	var rows := []
	var uvs := []
	for k in prof.size():
		var row := []
		var uvr := []
		for j in 48:
			var a := TAU * j / 48.0 - PI * 0.5
			row.append(M.torso_out(prof[k][0], a, prof[k][1], 1.0))
			uvr.append(Vector2(float(j) / 48.0, float(k) / 3.0))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true, uvs)
	# the plaques (none where the buckle is)
	for k in 14:
		var a := PI * 0.5 + TAU * (k + 1) / 15.0
		var c := M.torso_out(BELT_Y, a, 0.036, 1.0)
		var n := M.torso_normal(BELT_Y, a, 1.0)
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		H.boss(b, c, n, 0.0135, 0.0055, 10)
	# the buckle: a gold sun, a glowing heart
	var c2 := M.torso_out(BELT_Y, PI * 0.5, 0.04, 1.0)
	var n2 := M.torso_normal(BELT_Y, PI * 0.5, 1.0)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	H.rays(b, c2, n2, 0.026, 0.05, 12, 0.007, 0.006)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	H.boss(b, c2, n2, 0.031, 0.009, 18)
	b.group()
	b.paint(Color(1, 1, 1), P_SUN)
	H.boss(b, c2 + n2 * 0.006, n2, 0.018, 0.006, 14)


static func _gorget_pt(a: float, t: float) -> Vector3:
	var yb := lerpf(1.858, 1.9, pow(absf(cos(a)), 1.4))
	var bottom := M.torso_out(yb, a, 0.03, 1.0)
	var ty := 1.963 - 0.031 * pow(maxf(sin(a), 0.0), 4.0)
	var top := M.neck_point(ty, a)
	var zc := M.neck_zc(ty)
	top += Vector3(top.x, 0.0, top.z - zc).normalized() * 0.013
	var p := bottom.lerp(top, t)
	var out := Vector3(p.x, 0.0, p.z - zc).normalized()
	return p + out * 0.009 * sin(PI * t)


static func _gorget(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_LAME)
	var rows := []
	var uvs := []
	for i in 9:
		var t := float(i) / 8.0
		var row := []
		var uvr := []
		for j in 48:
			row.append(_gorget_pt(TAU * j / 48.0 - PI * 0.5, t))
			uvr.append(Vector2(float(j) / 48.0, 1.0 - t))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true, uvs)
	for t: float in [0.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		var path := []
		for j in 48:
			path.append(_gorget_pt(TAU * j / 48.0 - PI * 0.5, t))
		H.loop_tube(b, path, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), 6, 0.0056 if t == 0.0 else 0.0046)


# The sun on his chest, gold feathers fanning out from it each side like a pair of wings.
const SUN_Y := 1.675
static func _chest_sun(b, fallen: bool) -> void:
	var out := func(p: Vector3) -> Vector3: return Vector3(p.x * 0.3, 0.0, 1.0)
	for side: float in [-1.0, 1.0]:
		for k in 4:
			b.group()
			b.paint(Color(1, 1, 1), P_GOLDPLATE)
			var ang: float = [0.62, 0.3, -0.02, -0.34][k]
			var len: float = [0.118, 0.13, 0.12, 0.096][k]
			var dir := Vector2(cos(ang) * side, sin(ang))
			# (the upper feathers on top, as a wing's leading edge)
			H.plate_feather(b, _chest_at, out, Vector2(0.026 * side, SUN_Y - 0.004 * k), dir, len, 0.0165 - 0.001 * k,
					0.0035 + 0.0016 * (3 - k), 0.0018, 0.0015, 1.0 if fallen else 0.0, 0.0, -0.02 * side, 8, 5)
	var a := PI * 0.5
	var n := M.torso_normal(SUN_Y, a, 1.0)
	var c := M.torso_out(SUN_Y, a, _cuirass_d(SUN_Y, a) + 0.0105, 1.0)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	H.rays(b, c, n, 0.026, 0.056, 16, 0.0068, 0.006, 0.1)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	H.boss(b, c, n, 0.031, 0.008, 20)
	b.group()
	b.paint(Color(1, 1, 1), P_SUN)
	H.boss(b, c + n * 0.005, n, 0.021, 0.007, 18)


# The pauldron: a folded wing over each shoulder. A gold cap (rows of small coverts, P_COVERT) from the gorget out over
# the deltoid, gold-rimmed, and five long gold feathers lying down the outside of the arm from it like a folded wing's
# primaries. MF's rule: it rolls over as the arm comes down.
const PAUL_X0 := 0.152
const PAUL_X1 := 0.4
const PAUL_PHI := 2.0
const PAUL_R := 0.085          # (the arm's chart: phi = s / PAUL_R)
static func _paul_d(x: float, phi: float) -> float:
	var s := clampf((x - PAUL_X0) / (PAUL_X1 - PAUL_X0), 0.0, 1.0)
	return 0.03 + 0.021 * pow(sin(PI * s), 0.7) * (1.0 - 0.25 * pow(absf(phi) / PAUL_PHI, 2.0)) - 0.004 * s


# The height under the wing's feathers at (x, phi): the cap, then the arm a little out beyond it.
static func _wing_base(x: float, phi: float) -> float:
	var cap := _paul_d(minf(x, PAUL_X1), clampf(phi, -PAUL_PHI, PAUL_PHI))
	return lerpf(cap, 0.017, smoothstep(PAUL_X1 - 0.07, PAUL_X1 + 0.01, x))


static func _pauldron(b, side: float, fallen: bool) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_COVERT)
	var nx := 16
	var nphi := 26
	var rows := []
	var uvs := []
	for i in nx:
		var x := lerpf(PAUL_X0, PAUL_X1, float(i) / (nx - 1))
		var row := []
		var uvr := []
		for j in nphi:
			var phi := lerpf(-PAUL_PHI, PAUL_PHI, float(j) / (nphi - 1))
			row.append(M.arm_point(side, x, phi, _paul_d(x, phi)))
			uvr.append(Vector2(float(j) / (nphi - 1), float(i) / (nx - 1)))
		rows.append(row)
		uvs.append(uvr)
	var jc := Vector3(M.JOINT.x * side, M.JOINT.y - 0.03, 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - jc, false, uvs)
	# the gold rim round its front, outer end and back
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var path := []
	for k in 12:
		var x := lerpf(PAUL_X0 + 0.02, PAUL_X1, float(k) / 11.0)
		path.append(M.arm_point(side, x, -PAUL_PHI, _paul_d(x, -PAUL_PHI) + 0.001))
	for k in range(1, 25):
		var phi := lerpf(-PAUL_PHI, PAUL_PHI, float(k) / 24.0)
		path.append(M.arm_point(side, PAUL_X1, phi, _paul_d(PAUL_X1, phi) + 0.001))
	for k in range(1, 12):
		var x := lerpf(PAUL_X1, PAUL_X0 + 0.02, float(k) / 11.0)
		path.append(M.arm_point(side, x, PAUL_PHI, _paul_d(x, PAUL_PHI) + 0.001))
	b.round_tube(path, Vector3.UP, 6, func(_t: float) -> float: return 0.0058)
	# the folded wing's long feathers, back ones first (the front ones lie over them)
	var sd := side
	var map := func(q: Vector2, l: float) -> Vector3:
		var phi := q.y / PAUL_R
		return M.arm_point(sd, q.x, phi, _wing_base(q.x, phi) + l)
	var out := func(p: Vector3) -> Vector3: return Vector3(0.0, p.y - M.ARM_Y, p.z) + Vector3(sd * 0.2, 0, 0)
	var feathers := [[-1.3, 0.265, 0.24], [-0.68, 0.275, 0.27], [-0.05, 0.285, 0.29], [0.58, 0.275, 0.28], [1.2, 0.265, 0.25]]
	for k in feathers.size():
		var f: Array = feathers[k]
		b.group()
		b.paint(Color(1, 1, 1), P_GOLDPLATE)
		var dir := Vector2(1.0, -0.16).normalized()
		H.plate_feather(b, map, out, Vector2(float(f[1]), float(f[0]) * PAUL_R), dir, float(f[2]), 0.031,
				0.003 + 0.0026 * k, 0.003, 0.0024, 1.0 if fallen else 0.0, 0.0, 0.0, 10, 7)
	if fallen:
		# spikes grown out of the cap: they stand up off his shoulder as the arm hangs (toward his head in the T-pose)
		var spikes := [[0.22, -0.25, 0.13, 0.019], [0.29, -0.15, 0.165, 0.022], [0.355, -0.05, 0.12, 0.017]]
		for s: Array in spikes:
			var root := M.arm_point(side, float(s[0]), float(s[1]), _paul_d(float(s[0]), float(s[1])) - 0.004)
			b.use(_fixed_rule(M.arm_point(side, float(s[0]), float(s[1]), 0.0)))
			b.group()
			b.paint(Color(1, 1, 1), P_GOLD)
			H.spike(b, root, Vector3(-0.72 * side, 0.68, -0.16), float(s[2]), float(s[3]), Vector3(0.012 * side, 0.0, -0.02))
		b.use(M.rule())


# The arm's plates: a rerebrace under the wing's feathers, a couter, the vambrace with gold bands and a gold ridge
# along its outside, and a flared gold cuff.
static func _arm_plates(b, side: float, fallen: bool) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_PLATE)
	var rows := []
	for i in 9:
		var x := lerpf(0.4, 0.575, float(i) / 8.0)
		var row := []
		for j in 20:
			row.append(M.arm_point(side, x, TAU * j / 20.0, 0.0075))
		rows.append(row)
	b.tube(rows, false)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	_band(b, side, 0.565, 0.585, 0.0105)
	# the vambrace
	b.group()
	b.paint(Color(1, 1, 1), P_PLATE)
	rows = []
	for i in 12:
		var x := lerpf(0.7, 0.905, float(i) / 11.0)
		var row := []
		for j in 20:
			row.append(M.arm_point(side, x, TAU * j / 20.0, 0.0095))
		rows.append(row)
	b.tube(rows, false)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	_band(b, side, 0.695, 0.718, 0.0128)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var ridge := []
	for k in 10:
		ridge.append(M.arm_point(side, lerpf(0.72, 0.885, k / 9.0), 0.0, 0.0115))
	b.round_tube(ridge, Vector3(0, 0, 1), 6, func(t: float) -> float: return 0.0036 * (1.0 - 0.3 * absf(t * 2.0 - 1.0)))
	# the gauntlet's cuff, flaring over the wrist, gold
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	rows = []
	var uvs := []
	for i in 6:
		var t := float(i) / 5.0
		var x := lerpf(0.885, 0.97, t)
		var row := []
		var uvr := []
		for j in 20:
			row.append(M.arm_point(side, x, TAU * j / 20.0, 0.011 + 0.015 * t * t))
			uvr.append(Vector2(float(j) / 20.0, t))
		rows.append(row)
		uvs.append(uvr)
	var ac := Vector3(0.93 * side, M.ARM_Y, 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(0, p.y - ac.y, p.z - ac.z), true, uvs)
	# the couter: a round cup on the point of the elbow, gold-edged
	b.group()
	b.paint(Color(1, 1, 1), P_LAME)
	rows = []
	uvs = []
	for i in 9:
		var t := float(i) / 8.0
		var x := lerpf(M.ELBOW_X - 0.065, M.ELBOW_X + 0.06, t)
		var row := []
		var uvr := []
		for j in 13:
			var s := float(j) / 12.0
			var phi := -PI * 0.5 + lerpf(-1.35, 1.35, s)
			var e := maxf(absf(t * 2.0 - 1.0), absf(s * 2.0 - 1.0))
			row.append(M.arm_point(side, x, phi, 0.012 + 0.016 * (1.0 - e * e)))
			uvr.append(Vector2(s, 0.15 + 0.85 * pow(e, 6.0)))
		rows.append(row)
		uvs.append(uvr)
	var ec := Vector3(M.ELBOW_X * side, M.ARM_Y, 0.04)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - ec, false, uvs)
	# a little gold rosette on it
	var cc := M.arm_point(side, M.ELBOW_X, -PI * 0.5, 0.028)
	var cn := (cc - M.arm_center(side, M.ELBOW_X)).normalized()
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	H.boss(b, cc, cn, 0.014, 0.006, 12)
	if fallen:
		b.use(_fixed_rule(M.arm_point(side, M.ELBOW_X, -PI * 0.5, 0.0)))
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		H.spike(b, cc - cn * 0.004, cn + Vector3(0.25 * side, 0.0, 0.0), 0.075, 0.013, Vector3(0.0, 0.0, -0.012))
		b.use(M.rule())


# ---------------- the shield (on his left forearm, rigid on lowerarm.l) ----------------

const SH_X := 0.8              # its middle along the forearm
const SH_OFF := 0.074          # its middle out from the forearm's axis
const SH_TILT := 0.42          # turned toward his front (radians) from straight out to his side as the arm hangs
const SH_L := 0.58             # long (the top toward the elbow, the point toward the hand)
const SH_W := 0.19             # half wide
const SH_BULGE := 0.028
const SH_THICK := 0.012
const SH_BOSS_U := 0.32        # where the boss is along it (0 the top)


# Its half width (as a share of SH_W) at u (0 the top, 1 the point): a rounded top, straight sides, curving to the point.
static func sh_w(u: float) -> float:
	if u < 0.12:
		return sqrt(sin(clampf(u / 0.12, 0.0, 1.0) * PI * 0.5))
	if u < 0.36:
		return 1.0
	return pow(cos(clampf((u - 0.36) / 0.64, 0.0, 1.0) * PI * 0.5), 0.85)


# [middle, long axis (toward the point), across, out (its face)]
static func _sh_frame() -> Array:
	var n := Vector3(0.0, cos(SH_TILT), sin(SH_TILT))
	var ax := Vector3(1.0, 0.0, 0.0)
	var acr := n.cross(ax).normalized()
	var c := M.arm_center(1.0, SH_X) + n * SH_OFF
	return [c, ax, acr, n]


static func _sh_pt(u: float, v: float, back: bool) -> Vector3:
	var fr := _sh_frame()
	var w := sh_w(u) * SH_W
	var x := v * w
	var bulge := SH_BULGE * (1.0 - pow(x / SH_W, 2.0)) * (0.65 + 0.35 * sin(PI * u))
	var p: Vector3 = (fr[0] as Vector3) + (fr[1] as Vector3) * ((u - 0.42) * SH_L) + (fr[2] as Vector3) * x
	return p + (fr[3] as Vector3) * (bulge - (SH_THICK + 0.006 * (1.0 - absf(v)) if back else 0.0))


static func _shield(b, fallen: bool) -> void:
	b.use(["lowerarm.l"])
	var fr := _sh_frame()
	var n: Vector3 = fr[3]
	var nu := 26
	var nv := 15
	for face in 2:
		b.group()
		b.paint(Color(1, 1, 1), P_SHIELD if face == 0 else P_LEATHER)
		var rows := []
		var uvs := []
		for i in nu + 1:
			var u := float(i) / nu
			var row := []
			var uvr := []
			for j in nv:
				var v := -1.0 + 2.0 * j / (nv - 1)
				row.append(_sh_pt(u, v, face == 1))
				uvr.append(Vector2(v, u))
			rows.append(row)
			uvs.append(uvr)
		var nn := n if face == 0 else -n
		b.grid(rows, func(_p: Vector3) -> Vector3: return nn, false, uvs)
	# the rim: a gold roll round the outline, joining the faces
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var path := []
	for i in range(0, nu + 1):
		path.append((_sh_pt(float(i) / nu, 1.0, false) + _sh_pt(float(i) / nu, 1.0, true)) * 0.5)
	for i in range(nu - 1, 0, -1):
		path.append((_sh_pt(float(i) / nu, -1.0, false) + _sh_pt(float(i) / nu, -1.0, true)) * 0.5)
	var c0: Vector3 = fr[0]
	H.loop_tube(b, path, func(p: Vector3) -> Vector3: return p - c0, 6, 0.0095)
	# the boss: a sun at the cross's heart
	var bc := _sh_pt(SH_BOSS_U, 0.0, false)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	H.rays(b, bc, n, 0.034, 0.07, 16, 0.009, 0.008, 0.2)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	H.boss(b, bc, n, 0.04, 0.014, 20)
	b.group()
	b.paint(Color(1, 1, 1), P_SUN)
	H.boss(b, bc + n * 0.011, n, 0.025, 0.008, 16)
	# the straps round his forearm
	b.use(M.rule())
	for x: float in [0.735, 0.855]:
		b.group()
		b.paint(Color(1, 1, 1), P_LEATHER)
		_band(b, 1.0, x - 0.016, x + 0.016, 0.0135)
	b.use(M.rule())


# ---------------- the tabard (bone-driven: knight_cape.gd's tabard chain) ----------------

static func _flap_w(p: Vector3) -> Dictionary:
	var t := smoothstep(1.17, 1.05, p.y)
	var f1: float = Sway.TABARD_FOLDS[1].y
	var f2: float = Sway.TABARD_FOLDS[2].y
	var mid := smoothstep(f1 + 0.03, f1 - 0.03, p.y)
	var lo := smoothstep(f2 + 0.03, f2 - 0.03, p.y)
	var out := {}
	if t < 1.0:
		var w := M.body_weights(p)
		for k in w:
			out[k] = float(w[k]) * (1.0 - t)
	if t > 0.0:
		var sw := [t * (1.0 - mid), t * mid * (1.0 - lo), t * lo]
		for c in 3:
			if sw[c] > 0.0:
				var n: String = Sway.STANDINS[Sway.TABARD_BONE + c]
				out[n] = out.get(n, 0.0) + sw[c]
	return M._top4(out)


# The back panel's skinning: the body at its top, the cape's helpers (as their stand-ins) below the seat, its left and
# right halves blending across the middle (as the Knight's cape: knight.gd _cape_w).
static func _back_w(p: Vector3) -> Dictionary:
	var t := smoothstep(1.2, 1.04, p.y)
	var out := {}
	if t < 1.0:
		var w := M.body_weights(p)
		for k in w:
			out[k] = float(w[k]) * (1.0 - t)
	if t > 0.0:
		var l := smoothstep(-0.08, 0.08, p.x)
		out[Sway.STANDINS[0]] = out.get(Sway.STANDINS[0], 0.0) + t * l
		out[Sway.STANDINS[1]] = out.get(Sway.STANDINS[1], 0.0) + t * (1.0 - l)
	return M._top4(out)


const TAB_TOP := 1.276
const TAB_HEM := 0.565         # its point
const TAB_HEM_SIDE := 0.645    # its corners
const TAB_COLS := 15
const TAB_ROWS := 30


static func _tab_hem(u: float, fallen: bool) -> float:
	var y := lerpf(TAB_HEM, TAB_HEM_SIDE, absf(u))
	if fallen:
		# torn: ragged tongues of different lengths, the worst at the corners
		var j := int(round((u + 1.0) * 0.5 * (TAB_COLS - 1)))
		var r := K.hash1(j * 3.17 + 0.41)
		y += 0.02 + 0.1 * r * r + 0.035 * absf(u)
		if j % 3 == 1:
			y -= 0.03
	return y


static func _tabard_mesh(fallen: bool) -> ArrayMesh:
	var key := "tabard_f" if fallen else "tabard"
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(_flap_w)
	b.group()
	b.paint(Color(1, 1, 1), P_CLOTH)
	var rows := []
	var uvs := []
	var uv2s := []
	for i in TAB_ROWS:
		var v := float(i) / (TAB_ROWS - 1)
		var row := []
		var uvr := []
		var u2r := []
		for j in TAB_COLS:
			var u := -1.0 + 2.0 * j / (TAB_COLS - 1)
			var hem := _tab_hem(u, fallen)
			var y := lerpf(TAB_TOP, hem, v)
			var w := lerpf(0.098, 0.124, smoothstep(1.27, 0.8, y))
			var x := u * w
			var on := M.torso_out(y, M.front_a(y, x), 0.06 + 0.005 * smoothstep(1.2, 1.08, y), 1.0)
			var z_free := M.torso_out(1.075, M.front_a(1.075, 0.0), 0.066, 1.0).z - 0.012 * u * u
			# (a few soft folds down it, the cloth's weight)
			z_free += 0.004 * sin(u * PI * 2.0 + 0.7) * smoothstep(1.0, 0.7, y)
			row.append(on.lerp(Vector3(x, y, z_free), smoothstep(1.1, 1.02, y)))
			uvr.append(Vector2(u, TAB_TOP - y))
			u2r.append(Vector2(y - hem, K.hash1(j * 1.7 + 3.0)))
		rows.append(row)
		uvs.append(uvr)
		uv2s.append(u2r)
	b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1), false, uvs, uv2s)
	# the back panel: the same cloth behind, hanging from under the girdle over the seat and down the backs of his thighs,
	# riding the Knight's cape helpers (Sway keeps those clear of his legs) below the seat
	b.use(_back_w)
	b.group()
	b.paint(Color(1, 1, 1), P_CLOTH)
	rows = []
	uvs = []
	uv2s = []
	var z_seat := M.torso_out(1.075, -PI * 0.5, 0.064, 1.0).z
	for i in TAB_ROWS:
		var v := float(i) / (TAB_ROWS - 1)
		var row := []
		var uvr := []
		var u2r := []
		for j in TAB_COLS:
			var u := -1.0 + 2.0 * j / (TAB_COLS - 1)
			var hem := _tab_hem(-u, fallen) + 0.02
			var y := lerpf(TAB_TOP, hem, v)
			var w := lerpf(0.104, 0.13, smoothstep(1.27, 0.8, y))
			var x := u * w
			var on := M.torso_out(y, -M.front_a(y, x), 0.062 + 0.005 * smoothstep(1.2, 1.08, y), 1.0)
			var z_free := minf(z_seat, Sway.cape_z(y) + 0.004) + 0.012 * u * u
			z_free -= 0.004 * sin(u * PI * 2.0 + 1.9) * smoothstep(1.0, 0.7, y)
			row.append(on.lerp(Vector3(x, y, z_free), smoothstep(1.12, 1.04, y)))
			uvr.append(Vector2(-u, TAB_TOP - y))
			u2r.append(Vector2(y - hem, K.hash1(j * 2.3 + 7.0)))
		rows.append(row)
		uvs.append(uvr)
		uv2s.append(u2r)
	b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3(0, 0, -1), false, uvs, uv2s)
	# a gold rod across each panel's top, the cloth hanging from it under the girdle
	b.use(M.rule())
	for back: float in [1.0, -1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		var rod := []
		for k in 9:
			var x := lerpf(-0.112, 0.112, k / 8.0)
			rod.append(M.torso_out(TAB_TOP + 0.004, M.front_a(TAB_TOP, x) * back, 0.066, 1.0))
		b.round_tube(rod, Vector3.UP, 6, func(t: float) -> float: return 0.0052 + 0.0025 * smoothstep(0.85, 1.0, absf(t * 2.0 - 1.0)))
	_cache[key] = b.commit()
	return _cache[key]


# ---------------- legs ----------------

static func _legs_mesh(fallen: bool) -> ArrayMesh:
	var key := "legs_f" if fallen else "legs"
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_MAIL)
		M.leg_tube(b, side, M.LEG_TOP, 0.56, 0.0, 18, true)
		_cuisse(b, side)
		# feather tassets: three enamel feathers over the thigh, gold-rimmed, hanging from under the fauld
		var sd := side
		var map := func(q: Vector2, l: float) -> Vector3: return M.leg_point(sd, q.y, q.x / 0.1, _cuisse_d(q.y, q.x / 0.1) + 0.006 + l)
		var lout := func(p: Vector3) -> Vector3:
			var c := M.leg_center(sd, p.y)
			return Vector3(p.x - c.x, 0.0, p.z - c.z)
		var tass := [[1.4, 0.25], [0.8, 0.285], [0.2, 0.3]]
		for k in tass.size():
			b.group()
			b.paint(Color(0, 1, 1), P_GOLDPLATE)
			H.plate_feather(b, map, lout, Vector2(float(tass[k][0]) * 0.1, 1.095), Vector2(0.0, -1.0), float(tass[k][1]), 0.036,
					0.003 + 0.0028 * k, 0.003, 0.0026, 1.0 if fallen else 0.0, 0.0, 0.0, 10, 7)
		_greave(b, side)
		_sabaton(b, side)
		_knee_cop(b, side, fallen)
	_cache[key] = b.commit()
	return _cache[key]


# The cuisse's height over the thigh at (y, a): fuller over the front of the thigh, a soft crease down its middle.
static func _cuisse_d(y: float, a: float) -> float:
	var t := clampf((1.075 - y) / 0.33, 0.0, 1.0)
	return 0.011 + 0.006 * g(a - 0.35, 0.75) * sin(PI * minf(t * 1.2, 1.0)) + 0.0028 * g(a - 0.3, 0.09)


# The cuisse: a shaped plate over the front and outside of the thigh (rolled top edge, a crease), and below it a lame over
# the top of the knee, gold-edged along its foot.
static func _cuisse(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_LAME)
	var rows := []
	var uvs := []
	for i in 13:
		var t := float(i) / 12.0
		var y := lerpf(1.082, 0.745, t)
		var row := []
		var uvr := []
		for j in 19:
			var s := float(j) / 18.0
			var a := lerpf(-1.5, 2.2, s)
			var roll := 0.003 * g(t, 0.06) + 0.002 * g(t - 1.0, 0.06)
			row.append(M.leg_point(side, y, a, _cuisse_d(y, a) + roll - 0.003 * pow(absf(s * 2.0 - 1.0), 6.0)))
			# (UV.y: 0 inside, rising to 1 only at its foot: the foot of the cuisse is the lame's)
			uvr.append(Vector2(s, 0.15 + 0.5 * pow(maxf(absf(s * 2.0 - 1.0), g(t, 0.08)), 8.0)))
		rows.append(row)
		uvs.append(uvr)
	var lc := M.leg_center(side, 0.9)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - lc.x, 0.0, p.z - lc.z), false, uvs)
	_lame(b, side, 0.762, 0.7, -1.35, 2.0, 0.019, 0.004)


# A lame round the front of the leg from y0 down to y1, a0..a1 round it, d out; gold-edged along its foot.
static func _lame(b, side: float, y0: float, y1: float, a0: float, a1: float, d: float, bulge: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_LAME)
	var rows := []
	var uvs := []
	for i in 5:
		var t := float(i) / 4.0
		var y := lerpf(y0, y1, t)
		var row := []
		var uvr := []
		for j in 17:
			var s := float(j) / 16.0
			var a := lerpf(a0, a1, s)
			row.append(M.leg_point(side, y, a, d + bulge * sin(PI * t) * g(a - 0.2, 0.9) - 0.003 * pow(absf(s * 2.0 - 1.0), 6.0)))
			uvr.append(Vector2(s, t))
		rows.append(row)
		uvs.append(uvr)
	var c := M.leg_center(side, (y0 + y1) * 0.5)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - c.x, 0.0, p.z - c.z), false, uvs)


# The greave: closed round the calf, a keel down the shin, flared over the ankle; gold edging top and foot, a gold ridge
# on the keel.
static func _greave_d(y: float, a: float) -> float:
	var keel := 0.0065 * g(wrapf(a, -PI, PI), 0.28)
	return 0.0125 + 0.003 * g(y - 0.19, 0.05) + keel + 0.006 * smoothstep(0.17, 0.115, y)


static func _greave(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_PLATE)
	var rows := []
	for y: float in M.leg_ys(0.6, 0.115):
		var row := []
		for j in 22:
			var a := TAU * j / 22.0
			row.append(M.leg_point(side, y, a, _greave_d(y, a)))
		rows.append(row)
	b.tube(rows, false)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var ridge := []
	for k in 14:
		var y := lerpf(0.575, 0.15, k / 13.0)
		ridge.append(M.leg_point(side, y, 0.0, _greave_d(y, 0.0) + 0.001))
	b.round_tube(ridge, Vector3(side, 0, 0), 6, func(t: float) -> float: return 0.0032 * (1.0 - 0.35 * t))
	for e: Array in [[0.578, 0.6], [0.113, 0.13]]:
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		var brows := []
		var buvs := []
		var prof := [[0.0, -0.002], [0.15, 0.0022], [0.85, 0.0022], [1.0, -0.002]]
		for k in prof.size():
			var y := lerpf(float(e[1]), float(e[0]), prof[k][0])
			var row := []
			var uvr := []
			for j in 22:
				var a := TAU * j / 22.0
				row.append(M.leg_point(side, y, a, _greave_d(y, a) + float(prof[k][1])))
				uvr.append(Vector2(float(j) / 22.0, float(k) / 3.0))
			brows.append(row)
			buvs.append(uvr)
		var bc := M.leg_center(side, (float(e[0]) + float(e[1])) * 0.5)
		b.grid(brows, func(p: Vector3) -> Vector3: return Vector3(p.x - bc.x, 0.0, p.z - bc.z), true, buvs)


# The sabaton: a heel and ankle piece, then lames down the instep each lying over the next, and a gold toe cap.
static func _sabaton(b, side: float) -> void:
	var x := M.HIP_X * side
	var path := K.spline([Vector3(x, 0.054, -0.108), Vector3(x, 0.062, -0.042), Vector3(x, 0.05, 0.06), Vector3(x, 0.036, 0.145),
			Vector3(x, 0.028, 0.2)], 40)
	var n := path.size() - 1
	var parts := [[0, 17, 0.016, P_LAME], [16, 22, 0.0175, P_LAME], [21, 27, 0.016, P_LAME], [26, 32, 0.0145, P_LAME],
			[31, 40, 0.0135, P_GOLD]]
	for e: Array in parts:
		var i0: int = e[0]
		var i1: int = e[1]
		var d: float = e[2]
		b.group()
		b.paint(Color(1, 1, 1), float(e[3]))
		var sub := path.slice(i0, i1 + 1)
		var m := sub.size() - 1
		b.sweep(sub, Vector3.UP, 14, func(i: int, j: int) -> Vector2:
			var t := float(i0 + i * (i1 - i0) / float(m)) / n
			var w := 0.037 + 0.008 * sin(PI * clampf(t * 1.25 - 0.1, 0.0, 1.0)) - 0.018 * smoothstep(0.8, 1.0, t) + d
			var h := lerpf(0.054, 0.024, smoothstep(0.2, 1.0, t)) * lerpf(0.7, 1.0, sqrt(smoothstep(0.0, 0.16, t))) + d
			var lift := 1.0 + 0.06 * (1.0 - float(i) / m)
			var a := TAU * j / 14.0
			var yy := sin(a) * h * lift
			yy = maxf(yy, -((sub[i] as Vector3).y - 0.003))
			var round_end := (1.0 - 0.3 * smoothstep(0.9, 1.0, t)) * lerpf(0.55, 1.0, sqrt(smoothstep(0.0, 0.16, t)))
			return Vector2(cos(a) * w * round_end * lift, yy), true)


# The poleyn: an enamel knee cop, gold-rimmed, a gold boss on its point; on its outside a fan of three enamel feathers like
# a little folded wing (gold-rimmed); a lame below it over the top of the greave.
static func _knee_cop(b, side: float, fallen: bool) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_LAME)
	var rows := []
	var uvs := []
	for i in 10:
		var t := float(i) / 9.0
		var y := lerpf(0.712, 0.548, t)
		var row := []
		var uvr := []
		for j in 15:
			var s := float(j) / 14.0
			var a := lerpf(-1.45, 1.45, s)
			var e := maxf(absf(t * 2.0 - 1.0) * 0.9, absf(s * 2.0 - 1.0))
			# (a ridge across its point, as a forged cop has)
			var d := 0.023 + 0.013 * (1.0 - e * e) + 0.004 * g(t - 0.5, 0.07) * g(a, 0.9)
			row.append(M.leg_point(side, y, a, d))
			uvr.append(Vector2(s, 0.15 + 0.85 * pow(e, 3.5)))
		rows.append(row)
		uvs.append(uvr)
	var c := M.leg_center(side, 0.63) - Vector3(0, 0, 0.03)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, false, uvs)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var kc := M.leg_point(side, 0.63, 0.0, 0.0395)
	H.boss(b, kc, (kc - M.leg_center(side, 0.63)).normalized(), 0.015, 0.007)
	_lame(b, side, 0.565, 0.53, -1.2, 1.2, 0.02, 0.002)
	var sd := side
	var map := func(q: Vector2, l: float) -> Vector3: return M.leg_point(sd, q.y, q.x / 0.075, 0.03 + l)
	var lout := func(p: Vector3) -> Vector3:
		var cc := M.leg_center(sd, p.y)
		return Vector3(p.x - cc.x, 0.0, p.z - cc.z)
	for k in 3:
		b.group()
		b.paint(Color(0, 1, 1), P_GOLDPLATE)
		var ang: float = [0.55, 1.05, 1.55][k]
		H.plate_feather(b, map, lout, Vector2(1.18 * 0.075, 0.642 - 0.012 * k), Vector2(sin(ang), cos(ang)), [0.1, 0.092, 0.075][k], 0.018,
				0.003 + 0.0028 * (2 - k), 0.0025, 0.0022, 1.0 if fallen else 0.0, 0.01, 0.0, 8, 5)
	if fallen:
		var root := M.leg_point(side, 0.63, 0.0, 0.0)
		b.use(_fixed_rule(root))
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		H.spike(b, M.leg_point(side, 0.635, 0.0, 0.04), Vector3(0.0, 0.25, 1.0), 0.07, 0.014, Vector3(0.0, 0.015, 0.0))
		b.use(M.rule())


# ---------------- the crown: a gold halo ringed with sunburst points ----------------

const HALO_R := 0.165
const HALO_CLEAR := 0.07       # its underside over the top of the helm (head-bone units)
const HALO_TILT := -0.22       # (radians: leaning back a little)

static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "SunburstHalo"
	var top := -INF
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull_pts:
		top = maxf(top, p.y)
	for p in hull_pts:
		if p.y > top - 0.08:
			rx = maxf(rx, absf(p.x))
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	if hull_pts.is_empty() or rx == 0.0:
		top = 0.38
		rx = 0.12
		z0 = 0.0
		z1 = 0.0
	var k := clampf(rx / 0.13, 0.6, 2.2)
	var holder := Node3D.new()
	holder.name = "Ring"
	holder.position = Vector3(0, top + HALO_CLEAR * k, (z0 + z1) * 0.5 - 0.02 * k)
	holder.rotation.x = HALO_TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var mi := MeshInstance3D.new()
	mi.name = "Halo"
	mi.mesh = _halo_mesh()
	mi.material_override = K.material("gpaladin_halo", HALO_SHADER, {"gold_col": Color(PALETTE["gold"]),
			"light_col": Color(PALETTE["gold_light"]), "sun_col": Color(PALETTE["sun"])})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	return n


# The halo in its own frame (the ring in the xz plane round the origin): a rolled gold ring, a finer ring inside it, and
# 24 flat-faceted points standing out from it (long and short by turns). UV.x: 0 the rings, 1 a point (UV.y along it).
static func _halo_mesh() -> ArrayMesh:
	if _cache.has("halo"):
		return _cache["halo"]
	var b := K.Bag.new()
	b.use(["head"])
	var segs := 48
	for ring in 2:
		var R := HALO_R if ring == 0 else HALO_R * 0.82
		var r := 0.011 if ring == 0 else 0.0045
		var rows := []
		var uvs := []
		for i in 7:
			var a := TAU * i / 6.0
			var row := []
			var uvr := []
			for j in segs:
				var ph := TAU * j / segs
				var radial := Vector3(cos(ph), 0.0, sin(ph))
				row.append(radial * (R + cos(a) * r) + Vector3(0, sin(a) * r * 0.8, 0))
				uvr.append(Vector2(float(j) / segs, float(i) / 6.0))
			rows.append(row)
			uvs.append(uvr)
		b.group()
		b.paint(Color(1, 1, 1), 0.0)
		b.grid(rows, func(p: Vector3) -> Vector3:
			var rr := Vector3(p.x, 0.0, p.z).normalized() * R
			return p - rr, true, uvs)
	# the points: diamond-sectioned wedges from the ring outward
	for k in 24:
		var ph := TAU * (k + 0.5) / 24.0
		var radial := Vector3(cos(ph), 0.0, sin(ph))
		var side := Vector3(-sin(ph), 0.0, cos(ph))
		var len := 0.078 if k % 2 == 0 else 0.046
		var w := 0.017 if k % 2 == 0 else 0.013
		var r0 := HALO_R + 0.004
		var tip := radial * (r0 + len)
		var base := radial * r0
		b.group()
		b.paint(Color(1, 1, 1), 1.0)
		# (UVs spread both ways, or the tangents come out NaN and the halo flares white)
		var i_tip: int = b.add(tip, Vector2(0.5, 1.0))
		var i_l: int = b.add(base + side * w, Vector2(0.0, 0.0))
		var i_r: int = b.add(base - side * w, Vector2(1.0, 0.0))
		var i_u: int = b.add(base + radial * len * 0.3 + Vector3(0, 0.007, 0), Vector2(0.45, 0.3))
		var i_d: int = b.add(base + radial * len * 0.3 - Vector3(0, 0.007, 0), Vector2(0.55, 0.3))
		b.tri(i_l, i_u, i_tip, Vector3.UP + side)
		b.tri(i_r, i_tip, i_u, Vector3.UP - side)
		b.tri(i_l, i_tip, i_d, Vector3.DOWN + side)
		b.tri(i_r, i_d, i_tip, Vector3.DOWN - side)
	_cache["halo"] = b.commit_rigid()
	return _cache["halo"]


const HALO_SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform vec3 gold_col; uniform vec3 light_col; uniform vec3 sun_col;
varying float pt;
varying vec2 uvv;
varying vec3 lp;
void vertex() {
	// turning slowly about its own upright
	float a = TIME * 0.35;
	mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xz = r * VERTEX.xz;
	NORMAL.xz = r * NORMAL.xz;
	pt = CUSTOM0.w;
	uvv = UV;
	lp = VERTEX;
}
void fragment() {
	vec3 rr = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sky = smoothstep(-0.2, 0.6, rr.y);
	vec3 col = mix(gold_col, light_col, 0.25 + 0.35 * sky);
	float glow = 0.35;
	if (pt > 0.5) {
		// the points: brighter toward their tips, a glint running round the ring
		// (held to the point: read off its end, seen edge on, the color went below zero, and pow() of that is no number)
		float tipward = clamp(uvv.y, 0.0, 1.0);
		col = mix(gold_col, light_col, tipward * 0.7);
		float ang = atan(lp.z, lp.x);
		glow = 0.3 + 0.45 * tipward * (0.6 + 0.4 * sin(ang * 3.0 - TIME * 2.2));
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	METALLIC = 0.3;
	ROUGHNESS = 0.55;
	SPECULAR = 0.2;
	EMISSION = pow(mix(col, sun_col, 0.4), vec3(2.2)) * glow;
}
"""


# ---------------- wings: white, gold-tipped coverts, in span sections (lightkeeper.gd's articulated build) ----------------

const WING_ROOT := Vector3(0.085, 1.71, -0.165)
const WING_SCALE := 1.38
const G_ELBOW := Vector2(0.2, 0.3)
const G_WRIST := Vector2(0.44, 0.63)
const G_HAND := Vector2(0.66, 0.58)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := K.material("gpaladin_wing", WING_SHADER, {"white_col": Color("#fbfaf6"), "shade_col": Color("#d9d6cf"),
			"under_col": Color("#e9e6df"), "gold_col": Color(PALETTE["gold"]), "gold_light_col": Color(PALETTE["gold_light"])})
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var meshes := _wing_meshes(side)
		var joints := [Vector3.ZERO, _wj(G_ELBOW, side), _wj(G_WRIST, side)]
		var parent: Node3D = wing
		var at := Vector3.ZERO
		for k in 3:
			var sec := Node3D.new()
			sec.name = ["Arm", "Forearm", "Hand"][k]
			sec.position = (joints[k] as Vector3) - at
			at = joints[k]
			parent.add_child(sec)
			var mi := MeshInstance3D.new()
			mi.name = "Feathers"
			mi.mesh = meshes[k]
			mi.material_override = mat
			mi.position = -(joints[k] as Vector3)
			sec.add_child(mi)
			parent = sec
	return n


static func _wj(q: Vector2, side: float) -> Vector3:
	return _wing_warp(Vector3(q.x * side, q.y, 0.0)) * WING_SCALE


static func _wing_warp(p: Vector3) -> Vector3:
	var out := absf(p.x)
	return Vector3(p.x, p.y, p.z - 0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out)


static func _edge(t: float) -> Vector2:
	var pts := [Vector2.ZERO, G_ELBOW, G_WRIST, G_HAND]
	var f := clampf(t, 0.0, 1.0) * 3.0
	var i := mini(int(f), 2)
	var s := f - i
	var p0: Vector2 = pts[i - 1] if i > 0 else (pts[0] as Vector2) * 2.0 - pts[1]
	var p1: Vector2 = pts[i]
	var p2: Vector2 = pts[i + 1]
	var p3: Vector2 = pts[i + 2] if i + 2 < 4 else (pts[3] as Vector2) * 2.0 - pts[2]
	return 0.5 * (2.0 * p1 + (p2 - p0) * s + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * s * s + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * s * s * s)


static func _edge_dn(t: float) -> Vector2:
	var tg := (_edge(minf(t + 0.01, 1.0)) - _edge(maxf(t - 0.01, 0.0))).normalized()
	var dn := Vector2(tg.y, -tg.x)
	return dn if dn.y <= 0.0 else -dn


static func _dir_a(t: float) -> float:
	if t < T_WRIST:
		return lerpf(-1.56, -1.34, t / T_WRIST)
	return lerpf(-1.36, -0.56, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.95))


static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


static func _thick(t: float) -> float:
	return 0.62 * lerpf(1.0, 0.5, smoothstep(0.5, 1.0, t))


static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


# One feather (lightkeeper.gd's _vane): UV = (across -1..1, along 0..1), UV2 = (seed, length), COLOR.r = where along the
# wing it is, part = kind (0 primary, 1 secondary, 2 covert, 3 the leading edge).
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0, em := 0.0) -> void:
	b.group()
	b.paint(Color(pos, 0.0, 0.0, 1.0), kind)
	var perp := Vector2(-dir.y, dir.x)
	var idx := []
	for u: float in us:
		var w: float
		if shape == 0:
			w = hw * (0.5 + 0.5 * smoothstep(0.0, 0.16, u)) * (1.0 - 0.32 * em * smoothstep(0.42, 0.72, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.7, 0.0) / 0.3, 2.0)))
		elif shape == 1:
			w = hw * (0.55 + 0.45 * smoothstep(0.0, 0.14, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.8, 0.0) / 0.2, 2.0)))
		else:
			w = hw * (0.62 + 0.38 * smoothstep(0.0, 0.3, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.5, 0.0) / 0.5, 2.0)))
		var c := root + dir * len * u - perp * len * curve * u * u
		var row := []
		for v: float in vs:
			var q: Vector2 = c + perp * w * v * (outer if v > 0.0 else 1.0)
			var zz := z - cup * len * (1.0 - v * v) + drop * pow(u, 1.5)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz)) * WING_SCALE, Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


const US_PRIMARY := [0.0, 0.2, 0.4, 0.58, 0.74, 0.88, 0.97, 1.0]
const US_SECONDARY := [0.0, 0.22, 0.44, 0.64, 0.8, 0.92, 1.0]
const US_COVERT := [0.0, 0.55, 0.86, 1.0]
const VS_FLIGHT := [-1.0, -0.3, 0.3, 1.0]
const VS_COVERT := [-1.0, 0.0, 1.0]


static func _wing_meshes(side: float) -> Array:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags:
		bg.use(["chest"])
	# primaries: eleven, from the hand, fanned and separate at their tips
	for i in 11:
		var s := float(i) / 10.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.4, -0.56, pow(s, 0.95))
		var len := lerpf(0.52, 0.84, s) - 0.07 * pow(s, 5.0)
		var z := (0.001 + 0.007 * s) * _thick(t)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.04, 0.5, z, 0, 0.0, K.hash1(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, 0.045 * len * _thick(t), 0.03, smoothstep(0.6, 1.0, s))
	# secondaries and tertials, hanging from the forearm and arm
	for i in 21:
		var f := float(i) / 20.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := lerpf(0.54, 0.47, smoothstep(0.0, 0.6, f)) + 0.05 * smoothstep(0.75, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t)
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.044, 0.78, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, 0.015)
	# coverts above (face 1) and beneath (face -1): [row, offset behind the edge, length, half width, count, t from, t to,
	# layer depth]
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.1, 0.21, 0.035, 21, 0.01, T_WRIST - 0.01, 0.013],
			["primary", 0.045, 0.2, 0.027, 10, T_WRIST + 0.005, 0.97, 0.016],
			["median", 0.068, 0.135, 0.031, 16, 0.0, T_WRIST - 0.02, 0.021],
			["lesser", 0.036, 0.088, 0.028, 14, 0.0, T_WRIST - 0.02, 0.029],
			["marginal", 0.012, 0.062, 0.022, 18, 0.0, 0.975, 0.037],
		]
		for r: Array in rows:
			if face < 0.0 and r[0] == "median":
				continue
			var cnt: int = r[4]
			for i in cnt:
				var t := lerpf(float(r[5]), float(r[6]), (float(i) + 0.5) / cnt)
				var dn := _edge_dn(t)
				var root := _edge(t) + dn * float(r[1])
				var a := _dir_a(t) + (0.12 if r[0] == "marginal" else 0.0)
				var len: float = float(r[2]) * lerpf(1.0, 0.8, smoothstep(T_WRIST, 1.0, t))
				var z := (-float(r[7]) * face + _stagger(t, face)) * _thick(t)
				# (the kind's fraction says which row: the gold tips go on the greater and primary coverts above)
				var kind := 2.0 + (0.25 if (r[0] == "greater" or r[0] == "primary") and face > 0.0 else 0.0)
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.9, z, 2, kind,
						K.hash1(i * 7.3 + float(r[1]) * 131.0 + face), t, US_COVERT, VS_COVERT, 0.008 * face, 0.002 * face)
		for i in 3:
			var t := T_WRIST + 0.01
			var a := -0.18 - 0.12 * i
			_vane(bags[2], side, _edge(t) + _edge_dn(t) * (0.006 + 0.006 * i), Vector2(cos(a), sin(a)), 0.078 - 0.012 * i, 0.015,
					0.6, (-0.05 * face - 0.002 * i * face) * _thick(t), 2, 2.0, K.hash1(i + 40.0 + face), t, US_COVERT, VS_COVERT,
					0.01 * face, 0.002 * face)
	_edge_tube(bags, side)
	var out := []
	for bg in bags:
		out.append(bg.commit_rigid())
	_cache[key] = out
	return out


static func _edge_tube(bags: Array, side: float) -> void:
	var sides := 8
	var n := 8
	for k in 3:
		var b = bags[k]
		b.group()
		var ids := []
		var cens := []
		for i in n:
			var t := (float(k) + float(i) / (n - 1)) / 3.0
			var e := _edge(t)
			var dn := _edge_dn(t)
			var endk := sqrt(1.0 - smoothstep(0.9, 1.0, t))
			var aw := 0.022 * lerpf(1.0, 0.6, smoothstep(0.5, 1.0, t)) * endk
			var az := 0.048 * _thick(t) * endk
			var cen := e + dn * 0.012
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				b.paint(Color(t, 0.0, 0.0, smoothstep(0.35, -0.35, sin(ph))), 3.0)
				row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, az * sin(ph))) * WING_SCALE, Vector2(float(j) / sides, t),
						Vector2(0.37 + 0.1 * k, 0.1)))
			ids.append(row)
			cens.append(_wing_warp(Vector3(cen.x * side, cen.y, 0.0)) * WING_SCALE)
		for i in n - 1:
			for j in sides:
				var j2 := (j + 1) % sides
				var o: Vector3 = (b.v[ids[i][j]] as Vector3) - (cens[i] as Vector3)
				b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
				b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)


const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 white_col; uniform vec3 shade_col; uniform vec3 under_col; uniform vec3 gold_col; uniform vec3 gold_light_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
}

uint hu(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h1(float n) { return float(hu(uint(n * 4096.0 + 77.0)) & 65535u) / 65535.0; }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	bool dorsal = FRONT_FACING;
	vec3 col = dorsal ? white_col : under_col;
	float gold = 0.0;
	if (kind > 2.9) {
		// the leading edge: small scalloped feathers, a fine gold lip along its top
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(sp.x));
		col *= mix(0.95 + 0.06 * smoothstep(0.15, 0.5, sc), 0.98, scf);
		gold = vc.a * 0.35 * (1.0 - scf);
	} else {
		float av = abs(v);
		if (kind < 0.5) {
			// primaries: white, a faint warm shade and a breath of gilding toward the tip
			col = mix(col, shade_col, smoothstep(0.75, 1.0, u) * 0.25);
			gold = 0.28 * smoothstep(0.86, 0.99, max(u, av * 0.9));
		} else if (kind < 1.5) {
			col = mix(col, shade_col, smoothstep(0.85, 1.0, u) * 0.15);
			gold = 0.22 * smoothstep(0.88, 0.99, max(u, av * 0.9));
		} else {
			// coverts: each gilded softly round its edge, the greater coverts a little more
			float e = max(av, smoothstep(0.55, 1.0, u));
			gold = smoothstep(0.72, 0.98, e) * (step(2.1, kind) > 0.5 ? 0.62 : 0.45);
		}
		float ph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(ph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.97 + 0.045 * barbs;
		float rw = mix(0.05, 0.012, u);
		float rl = (1.0 - smoothstep(rw, rw + 1.5 * fwidth(v), av)) * (1.0 - smoothstep(0.8, 0.97, u));
		// the rachis: a fine gold-cream line
		col = mix(col, vec3(0.93, 0.86, 0.68), rl * 0.6);
		col *= 1.0 - 0.13 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.7 : 1.0);
		col *= 1.0 - 0.06 * smoothstep(0.7, 1.0, av);
		col *= 0.975 + 0.045 * h1(seed * 29.0);
		float glint = 0.5 + 0.5 * sin(ph * 0.5 + seed * 9.0);
		col = mix(col, mix(gold_col, gold_light_col, 0.35 * glint), gold);
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.8, 0.3, gold);
	METALLIC = gold * 0.5;
	SPECULAR = 0.3;
	EMISSION = pow(gold_col, vec3(2.2)) * gold * 0.08;
	BACKLIGHT = vec3(0.12, 0.12, 0.11) * (1.0 - gold);
}
"""


# ---------------- the material ----------------

static func material(fallen: bool, two_sided: bool) -> ShaderMaterial:
	var params := {}
	var pal: Dictionary = PALETTE_FALLEN if fallen else PALETTE
	for k in pal:
		params[k + "_col"] = Color(pal[k])
	var head := "shader_type spatial;\n" + ("#define FALLEN\n" if fallen else "") + "render_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")
	return K.material(("fpaladin" if fallen else "gpaladin") + ("2" if two_sided else ""),
			head + SHADER.replace("$CONSTS", H.shader_consts()).replace("$SH", "%.4f, %.4f, %.4f" % [SH_W, SH_L, SH_BOSS_U]), params)


const SHADER := """
uniform vec3 enamel_col; uniform vec3 enamel_dark_col; uniform vec3 gold_col; uniform vec3 gold_light_col; uniform vec3 gold_dark_col;
uniform vec3 mail_col; uniform vec3 mail_dark_col; uniform vec3 cloth_col; uniform vec3 cloth_dark_col;
uniform vec3 leather_col; uniform vec3 leather_dark_col; uniform vec3 sun_col; uniform vec3 dark_col;
uniform vec3 ember_col; uniform vec3 ember_hot_col; uniform vec3 ember_deep_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying vec2 uvb;

$CONSTS
const vec3 SH = vec3($SH);    // the shield: half width, length, where its boss is along it

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	uvb = UV2;
}

// integer-hash noise (never the sin hash for lattice noise)
uint hu(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
float hi(ivec3 c) { return float(hu(uvec3(c)) & 16777215u) / 16777215.0; }
vec3 hv3(ivec3 c) {
	uint h = hu(uvec3(c));
	return vec3(float(h & 1023u), float((h >> 10u) & 1023u), float((h >> 20u) & 1023u)) / 1023.0;
}
float n3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hi(i), hi(i + ivec3(1, 0, 0)), f.x), mix(hi(i + ivec3(0, 1, 0)), hi(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(hi(i + ivec3(0, 0, 1)), hi(i + ivec3(1, 0, 1)), f.x), mix(hi(i + ivec3(0, 1, 1)), hi(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return 0.5 * n3(p) + 0.3 * n3(p * 2.1 + 3.1) + 0.2 * n3(p * 4.3 + 7.7); }
// cracks: about how far to the nearest edge between Voronoi cells, and the nearest cell's own number
vec2 cracks(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				ivec3 c = ivec3(x, y, z);
				vec3 r = vec3(c) + hv3(i + c) - f;
				float d = dot(r, r);
				if (d < d1) { d2 = d1; d1 = d; id = hi(i + c + ivec3(17, 5, 3)); } else if (d < d2) { d2 = d; }
			}
		}
	}
	return vec2(sqrt(d2) - sqrt(d1), id);
}
bool is(float id) { return abs(part - id) < 0.5; }
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
// 1 where d < w, antialiased
float lin(float d, float w) { float f = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - f, w + f, d); }

// one gold wire curling in toward c: r0 its outer radius, `turns` round, starting at angle a0, dir 1 / -1
float spiral(vec2 p, vec2 c, float r0, float turns, float a0, float dir, float w) {
	vec2 q = p - c;
	float r = length(q);
	float a = mod((atan(q.y, q.x) - a0) * dir, 6.2832);
	float best = 1e3;
	for (int n = 0; n < 3; n++) {
		float th = a + 6.2832 * float(n);
		if (th <= turns * 6.2832) {
			best = min(best, abs(r - r0 * exp(-0.17 * th)));
		}
	}
	return lin(best, w);
}

// the cuirass's filigree in its front chart (x from the middle, mirrored; y up): scrolls down the abdomen either side
// of the keel's stem, small leaves between them
float chest_filigree(vec2 p) {
	float f = 0.0;
	f = max(f, spiral(p, vec2(0.036, 1.548), 0.034, 1.5, 0.3, -1.0, 0.0021));
	f = max(f, spiral(p, vec2(0.082, 1.47), 0.036, 1.6, 2.0, 1.0, 0.0021));
	f = max(f, spiral(p, vec2(0.042, 1.39), 0.029, 1.4, 0.0, 1.0, 0.0019));
	f = max(f, spiral(p, vec2(0.112, 1.376), 0.022, 1.3, 1.2, -1.0, 0.0018));
	f = max(f, lin(p.x, 0.0022) * step(1.34, p.y) * step(p.y, 1.615));
	f = max(f, lin(length((p - vec2(0.07, 1.545)) * vec2(1.0, 0.6)), 0.0055));
	f = max(f, lin(length((p - vec2(0.104, 1.43)) * vec2(0.7, 1.0)), 0.005));
	f = max(f, lin(length(p - vec2(0.018, 1.44)), 0.0042));
	return f;
}

float cuirass_top(vec3 p) {
	float a = atan(p.z + 0.01, p.x);
	float fs = acos(abs(cos(a)));
	return mix(1.878, 1.708, smoothstep(1.38, 0.78, fs));
}

// a sun (disc and rays) round the origin: 1 inside
float sun(vec2 q, float r) {
	float d = length(q);
	float a = atan(q.y, q.x);
	float rays = r * (1.45 + 0.55 * step(0.5, fract(a * 16.0 / 6.2832 + 0.25)));
	float ray = lin(d - mix(r, rays, pow(abs(cos(a * 8.0)), 6.0)), 0.0);
	return max(lin(d, r), ray * step(r * 0.9, d));
}

// a feather drawn flat: centre c, pointing along angle a, half length l, half width w (1 inside, a rachis line)
float feather2(vec2 p, vec2 c, float a, float l, float w) {
	vec2 q = p - c;
	q = vec2(dot(q, vec2(cos(a), sin(a))), dot(q, vec2(-sin(a), cos(a))));
	float e = length(q / vec2(l, w));
	return lin(e, 1.0) * (1.0 - 0.6 * lin(abs(q.y), w * 0.12) * step(q.x, l * 0.8));
}

// the Fallen's ember cracks: a thin glowing net over the plate (only some of its lines), and the heat round them
float ember_net(vec3 p, out float heat) {
	vec3 w = vec3(n3(p * 17.0), n3(p * 17.0 + 4.1), n3(p * 17.0 + 8.3)) - 0.5;
	vec2 c = cracks(p * 7.0 + w * 0.7);
	float fw = max(fwidth(c.x), 1e-4);
	float lit = step(0.58, c.y);
	heat = (1.0 - smoothstep(0.0, 0.2, c.x)) * lit;
	return (1.0 - smoothstep(0.016 - fw, 0.016 + fw * 1.5, c.x)) * lit;
}

// distance from p to the segment a-b (2D)
float seg2(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - a - ab * t);
}

// the Fallen's few hot gashes: across his chest through the broken sun, across his back, down his right thigh, his left
// greave and the right side of his helm (jagged lines, 1 on them; glow: the heat round them)
float gashes(vec3 p, out float glow) {
	float j = 0.0035 * (n3(p * 70.0) - 0.5) + 0.002 * (n3(p * 190.0) - 0.5);
	float d = 1e3;
	if (p.z > 0.05) { d = min(d, seg2(p.xy, vec2(0.125, 1.8), vec2(-0.035, 1.56))); }
	if (p.z < -0.05) { d = min(d, seg2(p.xy, vec2(0.09, 1.72), vec2(-0.1, 1.46))); }
	if (p.z > 0.0 && p.y < 1.1) {
		d = min(d, seg2(p.xy, vec2(-0.175, 1.02), vec2(-0.125, 0.8)));
		d = min(d, seg2(p.xy, vec2(0.165, 0.5), vec2(0.13, 0.29)));
	}
	if (p.x < -0.08 && p.y > 1.98) { d = min(d, seg2(p.zy, vec2(0.03, 2.2), vec2(-0.06, 2.06))); }
	d = abs(d + j);
	glow = exp(-pow(d / 0.011, 2.0));
	return lin(d, 0.0021);
}

void fragment() {
	vec3 col = enamel_col;
	float rough = 0.5;
	float metal = 0.0;
	float spec = 0.45;
	float shine = 0.0;
	vec3 emit = vec3(0.0);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	bool plate = is(1.0) || is(6.0) || is(7.0) || is(11.0) || is(13.0) || (is(5.0) && vcol.r < 0.5);
	bool allgold = is(2.0) || is(14.0) || (is(5.0) && vcol.r >= 0.5);
	float gold = allgold ? 1.0 : 0.0;     // how much of this point is gold
	float engrave = 0.0;                   // a dark engraved line in the gold
	float crackable = 0.0;                 // where the Fallen's plate may crack
	float seam = 0.0;                      // near a plate's edge or seam (the Fallen's cracks gather there)
	float gold_hi = 0.0;                   // a raised gold edge catching the light

	if (is(0.0)) {
		// chain mail: rows of little rings, each row offset half a ring
		vec2 q = vec2((rp.x + rp.z) * 150.0, rp.y * 170.0);
		q.x += 0.5 * mod(floor(q.y), 2.0);
		float d = length(fract(q) - 0.5);
		float ring = lin(abs(d - 0.32), 0.11);
		float far = smoothstep(0.3, 0.9, fwidth(q.x));
		col = mix(mail_dark_col, mail_col, mix(ring, 0.55, far));
		rough = 0.45;
		metal = 0.6;
		shine = 0.25 * mix(ring, 0.5, far);
	} else if (is(3.0)) {
		col = leather_col * (0.85 + 0.2 * fbm(vec3(UV.x * 60.0, UV.y * 6.0, rp.z * 30.0)));
		col = mix(col, leather_dark_col, smoothstep(0.75, 1.0, abs(UV.y * 2.0 - 1.0)) * 0.6);
		rough = 0.65;
		spec = 0.3;
	} else if (is(8.0)) {
		col = dark_col * (0.8 + 0.4 * n3(rp * 80.0));
		rough = 0.9;
		spec = 0.1;
		// behind the visor's slot: the Fallen's two ember eyes; the Guardian's faint warm light
		float tx = abs(rp.x);
		float fr = smoothstep(HELM_C.z + 0.02, HELM_C.z + 0.06, rp.z);
#ifdef FALLEN
		float e = exp(-pow(abs((tx - 0.034) / 0.016), 2.0) - pow(abs((rp.y - VISOR.x) / 0.009), 2.0)) * fr;
		col = mix(col, ember_col, e);
		emit += L(mix(ember_deep_col, ember_hot_col, e)) * (0.12 * fr + 3.2 * e);
#else
		emit += L(ember_col) * fr * 0.06 * (1.0 - smoothstep(0.0, 0.07, tx));
#endif
	} else if (is(9.0)) {
		// the glove under the gauntlet's plates: dark leather
		col = mix(leather_dark_col, leather_col, 0.35 + 0.3 * fbm(rp * 200.0));
		rough = 0.7;
		spec = 0.3;
	} else if (is(10.0)) {
		col = sun_col;
		emit = L(sun_col) * 1.5;
		metal = 0.3;
		rough = 0.3;
#ifdef FALLEN
		// a broken sun: dark, the light coming through its cracks
		float h;
		float c = ember_net(rp * 3.0, h);
		col = mix(enamel_col, ember_col, 0.35 + 0.65 * c);
		emit = L(mix(ember_deep_col, ember_hot_col, c)) * (0.5 + 2.2 * c) * (0.8 + 0.2 * sin(TIME * 2.3 + rp.y * 30.0));
#endif
	} else if (is(4.0)) {
		// ---- the tabard (UV: across -1..1, down from its top in metres; UV2.x: how far above the hem)
		float u = UV.x;
		float ax = abs(u);
		float weave = n3(vec3(rp.x * 700.0, rp.y * 160.0, 1.0)) * 0.5 + n3(vec3(rp.x * 160.0, rp.y * 700.0, 2.0)) * 0.5;
		col = cloth_col * (0.93 + 0.08 * weave) * (0.95 + 0.06 * fbm(rp * 14.0));
		vec2 p = vec2(u * 0.11, -UV.y);
		float em = 0.0;
		// the winged sun near its top
		vec2 sq = p - vec2(0.0, -0.105);
		em = max(em, sun(sq, 0.024));
		for (int k = 0; k < 4; k++) {
			float fk = float(k);
			float a = 0.2 + 0.32 * fk;
			for (int s = -1; s <= 1; s += 2) {
				float sx = float(s);
				vec2 dir = vec2(cos(a) * sx, sin(a));
				em = max(em, feather2(sq, dir * (0.045 + 0.004 * fk), atan(dir.y, dir.x), 0.024 - 0.002 * fk, 0.0075));
			}
		}
		// a chain of lozenges down the middle, joined by a fine line
		float yy = -p.y;
		float cell = fract((yy - 0.17) / 0.055) - 0.5;
		float loz = lin(abs(p.x) / 0.016 + abs(cell * 0.055) / 0.02, 1.0) * step(0.165, yy) * step(0.06, uvb.x);
		float stem = lin(abs(p.x), 0.0018) * step(0.15, yy) * step(0.04, uvb.x);
		em = max(em, max(loz, stem));
		// borders: down both sides, round the pointed hem, a band across the top, a fine line inside
		float border = max(smoothstep(0.84, 0.87, ax), lin(uvb.x, 0.024));
		border = max(border, lin(UV.y, 0.016));
		float fine = max(lin(abs(ax - 0.74), 0.012) * step(0.04, UV.y) * step(0.07, uvb.x), lin(abs(uvb.x - 0.04), 0.003) * step(ax, 0.75));
		float g = max(max(border, fine * 0.9), em);
#ifdef FALLEN
		// scorched: the gold thread gone dull, charred toward the torn hem, burnt holes edged with embers
		g *= 0.55 + 0.25 * n3(rp * 40.0);
		float burn = smoothstep(0.12, 0.0, uvb.x) + 0.6 * smoothstep(0.55, 0.85, fbm(rp * 9.0 + 3.0));
		col = mix(col, cloth_dark_col * 0.35, clamp(burn, 0.0, 1.0) * 0.8);
		float hole = fbm(rp * 22.0 + vec3(0.0, 0.0, 5.0)) + 0.25 * smoothstep(0.2, 0.0, uvb.x);
		if (hole > 0.74 && uvb.x > 0.015) { discard; }
		float rim = smoothstep(0.66, 0.74, hole);
		col = mix(col, vec3(0.03, 0.02, 0.02), rim);
		float lip = smoothstep(0.7, 0.74, hole) + smoothstep(0.03, 0.0, uvb.x);
		emit += L(mix(ember_deep_col, ember_col, lip)) * lip * 1.6 * (0.75 + 0.25 * sin(TIME * 2.0 + rp.x * 40.0));
#endif
		col = mix(col, gold_col * (0.92 + 0.1 * weave), g);
		vec3 inside = cloth_dark_col * (0.95 + 0.08 * weave);
		col = FRONT_FACING ? col : inside;
		g *= FRONT_FACING ? 1.0 : 0.0;
		metal = g * 0.5;
		rough = mix(0.85, 0.35, g);
		shine = g * 0.35;
		spec = 0.3;
	} else if (is(12.0)) {
		// the Fallen's horns: black horn in growth rings, glossy toward the tip, embers in the cracks at the root
		float t = UV.y;
		float rings = 0.5 + 0.5 * sin(t * 70.0 + 2.0 * n3(rp * 60.0));
		col = mix(vec3(0.05, 0.04, 0.04), vec3(0.2, 0.15, 0.13), smoothstep(0.4, 1.0, t) * 0.7 + 0.2 * rings);
		col *= 0.85 + 0.2 * fbm(rp * 90.0);
		float h;
		float c = ember_net(rp * 2.4 + vec3(0.0, t * 2.0, 0.0), h) * (1.0 - smoothstep(0.15, 0.4, t));
		emit = L(mix(ember_deep_col, ember_hot_col, c)) * c * 2.2 + L(ember_col) * h * (1.0 - smoothstep(0.0, 0.3, t)) * 0.25;
		rough = mix(0.6, 0.18, t);
		spec = 0.55;
		shine = 0.2 + 0.4 * t;
	}

	if (plate) {
		// white enamel (the Fallen's: scorched black steel)
#ifdef FALLEN
		col = enamel_col * (0.75 + 0.5 * fbm(rp * 30.0));
		col = mix(col, enamel_dark_col, smoothstep(0.45, 0.8, fbm(rp * 8.0 + 2.0)) * 0.7);
		col = mix(enamel_dark_col, col, 0.4 + 0.6 * pow(facing, 0.6));
		rough = 0.42;
		metal = 0.55;
		spec = 0.5;
		shine = 0.35;
#else
		// warm ivory enamel: soft shading toward its turning edges and undersides, a faint pearl sheen at grazing angles
		vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		col = enamel_col * (0.96 + 0.06 * fbm(rp * 40.0));
		col = mix(enamel_dark_col, col, 0.38 + 0.62 * pow(facing, 0.55));
		col *= 0.82 + 0.18 * smoothstep(-0.7, 0.6, wn.y);
		col += vec3(0.03, 0.018, 0.045) * pow(1.0 - facing, 2.0);
		rough = 0.3;
		metal = 0.0;
		spec = 0.42;
		shine = 0.1;
#endif
		crackable = 1.0;
		if (is(1.0)) {
			// the cuirass: gold wire scrolls down the front and back, an engraved line under its top edge
			if (rp.y > 1.25 && rp.y < 1.9 && abs(rp.x) < 0.27) {
				float bf = chest_filigree(vec2(abs(rp.x), rp.y + (rp.z < 0.0 ? 0.08 : 0.0)));
				gold = max(gold, bf);
				float dt = cuirass_top(rp) - rp.y;
				gold = max(gold, lin(abs(dt - 0.017), 0.0018) * step(1.3, rp.y));
				seam = max(1.0 - smoothstep(0.0, 0.035, dt), 1.0 - smoothstep(0.0, 0.1, length(vec2(rp.x, rp.y - 1.675))) * step(0.0, rp.z));
			}
		} else if (is(6.0)) {
			// lames: gold along their edges (UV.y near 1), an engraved line just inside it, a shadow where each tucks
			// under the one before (UV.y near 0)
			gold = max(gold, smoothstep(0.82, 0.9, UV.y));
			engrave = max(engrave, lin(abs(UV.y - 0.74), 0.03) * 0.6);
			col *= 1.0 - 0.3 * (1.0 - smoothstep(0.0, 0.12, UV.y));
			seam = max(1.0 - smoothstep(0.0, 0.1, UV.y), smoothstep(0.6, 0.85, UV.y));
		} else if (is(5.0)) {
			// an enamel feather plate: a gold rim and rachis
			float av = abs(UV.x);
			gold = max(gold, smoothstep(0.7, 0.78, av + 0.25 * smoothstep(0.7, 1.0, UV.y)));
			gold = max(gold, lin(av, 0.06 * (1.0 - 0.6 * UV.y)) * step(UV.y, 0.85));
			seam = smoothstep(0.55, 0.75, av);
		} else if (is(13.0)) {
			// sabatons: a gold toe cap and a gold instep band
			gold = max(gold, smoothstep(0.128, 0.14, rp.z));
		} else if (is(7.0)) {
			// ---- the helm: the gold face plate, the T-visor, breaths, scrolls on the shell
			vec2 fq = rp.xy - FP_C;
			if (fq.y > 0.0) { fq.y -= FP.z * max(0.0, 1.0 - abs(fq.x) / FP.x); }
			float fpv = pow(abs(fq.x) / FP.x, 2.0 / FP_E) + pow(abs(fq.y) / FP.y, 2.0 / FP_E) - 1.0;
			float front = smoothstep(HELM_C.z + 0.02, HELM_C.z + 0.06, rp.z);
			float fw = max(fwidth(fpv), 1e-4);
			float face = (1.0 - smoothstep(-fw, fw, fpv)) * front;
			gold = max(gold, face);
			engrave = max(engrave, lin(abs(fpv + 0.16), 0.025) * front);
			// breaths: three neat holes down each cheek of the face plate, each in a little raised ring
			float br = 0.0;
			float brim = 0.0;
			for (int k = 0; k < 3; k++) {
				float dd = length(vec2(abs(rp.x) - 0.05, rp.y - (2.036 + 0.0135 * float(k))));
				br = max(br, step(dd, 0.0034));
				brim = max(brim, lin(abs(dd - 0.0052), 0.0011));
			}
			br *= front;
			brim *= front;
			// the T: the eye slot across, the nose slot down; cut through (the padded lining shows a centimetre behind)
			float tx = abs(rp.x);
			float eye = max(tx - VISOR.y, abs(rp.y - VISOR.x) - VISOR.z);
			float nose = max(tx - VISOR.w, max(rp.y - VISOR.x, NOSE_Y0 - rp.y));
			float ts = min(eye, nose);
			if ((ts < 0.0 || br > 0.5) && front > 0.5) {
				discard;
			}
			// round the slot the plate dips a little toward it (shaded), as if hammered in to its rolled lip
			float dip = (1.0 - smoothstep(0.0, 0.012, ts)) * front;
			// scrolls on the shell's sides and back
			vec2 sp = vec2(rp.z, rp.y);
			float sf = spiral(sp, vec2(-0.045, 2.06), 0.032, 1.5, 1.6, 1.0, 0.0019);
			sf = max(sf, spiral(sp, vec2(-0.105, 2.12), 0.026, 1.4, 4.0, -1.0, 0.0017));
			sf = max(sf, spiral(sp, vec2(0.04, 2.025), 0.022, 1.3, 2.6, -1.0, 0.0016));
			gold = max(gold, sf * smoothstep(0.1, 0.13, abs(rp.x)) * (1.0 - face));
			engrave = max(engrave, dip * 0.55);
			gold_hi = brim;
			seam = lin(abs(fpv), 0.12) * front;
			crackable = (1.0 - face);
		} else if (is(11.0)) {
			// ---- the shield's face (UV: across -1..1, along 0..1 from its top)
			rough = max(rough, 0.45);
			spec = min(spec, 0.35);
			shine *= 0.5;
			float u = UV.y;
			float w = u < 0.12 ? sqrt(sin(clamp(u / 0.12, 0.0, 1.0) * 1.5708)) : (u < 0.36 ? 1.0 : pow(max(cos(clamp((u - 0.36) / 0.64, 0.0, 1.0) * 1.5708), 0.0), 0.85));
			vec2 p = vec2(UV.x * w * SH.x, (SH.z - u) * SH.y);
			float edge = (1.0 - abs(UV.x)) * w * SH.x;
			edge = min(edge, u * SH.y * 0.6);
			float border = lin(abs(edge - 0.02), 0.0055);
			// a cross pattee: its arms flaring toward their ends
			float ay = abs(p.y);
			float vx = abs(p.x) - (0.011 + 0.02 * pow(clamp(ay / 0.25, 0.0, 1.0), 2.0));
			float vert = max(vx, max(-p.y - 0.25, p.y - 0.115));
			float hy = ay - (0.011 + 0.018 * pow(clamp(abs(p.x) / 0.14, 0.0, 1.0), 2.0));
			float hor = max(hy, abs(p.x) - 0.14);
			float crs = lin(min(vert, hor), 0.0);
			float cross_line = lin(abs(min(vert, hor) + 0.004), 0.0012);
			// scrolls in its four quarters
			vec2 ap = vec2(abs(p.x), p.y);
			float sc = spiral(ap, vec2(0.085, 0.06), 0.03, 1.4, 3.6, 1.0, 0.0022);
			sc = max(sc, spiral(ap, vec2(0.075, -0.075), 0.034, 1.5, 0.6, -1.0, 0.0022));
			sc = max(sc, spiral(ap, vec2(0.045, -0.19), 0.022, 1.3, 0.2, -1.0, 0.002));
			gold = max(gold, max(max(border, crs), sc));
			engrave = max(engrave, cross_line);
#ifdef FALLEN
			// split down its length: a jagged crack full of fire
			float zig = p.x - 0.018 - 0.014 * sin(p.y * 45.0) - 0.008 * sin(p.y * 113.0 + 1.0) - 0.01 * (n3(vec3(p * 30.0, 2.0)) - 0.5);
			float split = lin(abs(zig), 0.004 + 0.003 * n3(vec3(p * 60.0, 1.0))) * step(-0.29, p.y) * step(p.y, 0.16);
			float halo = exp(-pow(abs(zig / 0.018), 2.0)) * step(-0.3, p.y) * step(p.y, 0.17);
			emit += L(mix(ember_col, ember_hot_col, split)) * (split * 3.0 + halo * 0.5) * (0.8 + 0.2 * sin(TIME * 3.0 + p.y * 20.0));
			col = mix(col, vec3(0.3, 0.06, 0.02), halo * 0.6);
			gold *= 1.0 - split;
#endif
		}
	}

#ifdef FALLEN
	if (crackable > 0.0) {
		// fine cracks only near the plates' edges and seams and in a few scattered patches; a few hot gashes
		float heat;
		float net = ember_net(rp, heat);
		float zone = max(seam, smoothstep(0.68, 0.78, fbm(rp * 2.4 + 11.0)));
		float gl;
		float gsh = gashes(rp, gl);
		float c = max(net * zone, gsh) * crackable;
		heat = max(heat * zone, gl) * crackable;
		float pulse = 0.72 + 0.28 * sin(TIME * 1.7 - rp.y * 5.0 + 3.0 * n3(rp * 3.0));
		col = mix(col, vec3(0.32, 0.1, 0.05), heat * 0.55);
		col = mix(col, ember_col, c);
		emit += L(mix(ember_col, ember_hot_col, c * 0.6)) * c * 2.4 * pulse + L(ember_deep_col) * heat * 0.25 * pulse;
		gold *= 1.0 - c;
	}
#endif

	if (gold > 0.0) {
		// gold (the Fallen's: tarnished bronze, darker in its hollows)
#ifdef FALLEN
		vec3 gc = mix(gold_dark_col, gold_col, 0.45 + 0.55 * fbm(rp * 50.0));
		gc = mix(gc, gold_light_col, pow(facing, 3.0) * 0.35);
		gc = mix(gc, vec3(0.1, 0.12, 0.09), smoothstep(0.6, 0.85, fbm(rp * 22.0 + 7.0)) * 0.5);
		float gr = 0.48;
		float gs = 0.25;
#else
		vec3 gc = gold_col * (0.92 + 0.1 * fbm(rp * 60.0));
		gc = mix(gc, gold_light_col, pow(facing, 4.0) * 0.25);
		float gr = 0.26;
		float gs = 0.55;
#endif
		if (is(5.0) && vcol.r >= 0.5) {
			// a gold feather plate: its vane engraved in barbs, the rachis a groove down it
			float av = abs(UV.x);
			float bph = (UV.y * 13.0 - av * 3.0) * 6.2832;
			float barb = 0.5 + 0.5 * sin(bph);
			barb = mix(barb, 0.5, smoothstep(0.3, 0.9, fwidth(bph) / 6.2832));
			gc *= 0.86 + 0.16 * barb;
			engrave = max(engrave, lin(av, 0.07 * (1.0 - 0.6 * UV.y)) * step(UV.y, 0.88) * 0.7);
			engrave = max(engrave, lin(abs(av - 0.86), 0.04) * 0.5);
		}
		if (is(14.0)) {
			// the pauldron's cap: rows of little coverts, each a rounded tip over the row beyond it
			vec2 q = vec2(UV.x * 10.0, UV.y * 4.6);
			float row = floor(q.y);
			q.x += 0.5 * mod(row, 2.0);
			vec2 f = fract(q) - vec2(0.5, 0.0);
			float r = length(vec2(f.x, (f.y - 0.42) * 1.15));
			float outline = lin(abs(r - 0.52), 0.035) * step(0.42, f.y);
			outline = max(outline, lin(abs(abs(f.x) - 0.5), 0.03) * step(f.y, 0.42));
			gc *= 0.82 + 0.22 * smoothstep(0.0, 0.9, f.y);
			engrave = max(engrave, 0.55 * outline * (1.0 - smoothstep(0.3, 0.8, fwidth(q.y))));
		}
		gc = mix(gc, gold_dark_col * 0.7, engrave);
		gc = mix(gc, gold_light_col, gold_hi * 0.7);
		col = mix(col, gc, gold);
		rough = mix(rough, gr, gold);
		metal = mix(metal, 0.55, gold);
		shine = mix(shine, gs * (1.0 - engrave * 0.6), gold);
		spec = mix(spec, 0.5, gold);
	} else {
		col = mix(col, col * 0.7, engrave * 0.5);
	}

	// the fake mirror: what a polished surface would show of a bright sky above and the ground below
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sky = smoothstep(-0.2, 0.5, r.y);
	vec3 env = mix(vec3(0.3, 0.28, 0.26), vec3(0.95, 0.97, 1.0), sky);
	env += vec3(1.0, 0.98, 0.9) * 0.5 * exp(-pow(abs((r.y - 0.08) / 0.07), 2.0));
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = emit + pow(max(col * env, vec3(0.0)), vec3(2.2)) * shine * 0.2;
	BACKLIGHT = is(4.0) ? L(cloth_col) * 0.25 : vec3(0.0);
}
"""
