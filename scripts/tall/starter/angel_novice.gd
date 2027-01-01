# The Novice (angel starter set 1 of 4, on angel_body.gd): a white linen robe with a rope belt, sandals, short soft
# hair, the team's plain gold halo (CROWN ""). The simplest of the four: what a young angel wears on their first day.
#   head   angel_head.gd "soft": short soft light-brown hair with a scalloped fringe; fair skin, blue-grey eyes
#   upper  the robe's top: a wrap-over V neck, bell sleeves to the forearm, a rope belt knotted at the left hip
#   lower  the robe's skirt to just below the knee (soft folds, following the thighs), bare legs, leather sandals
# Every piece fits every other starter set's (angel_body.gd's seams).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const AB = preload("res://scripts/tall/starter/angel_body.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const AH = preload("res://scripts/tall/starter/angel_head.gd")

const NAME := "AngelNovice"
const LABEL := "Novice"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""

const PALETTE := {
	"skin": "#efcfb4",
	"hair": "#7e5e46", "hair_dark": "#3a281c", "hair_light": "#c0a084",
	"eyes": "#6a8cae", "eyes_ring": "#24364e",
	"brows": "#7a5236", "lashes": "#33200f", "lids": "#c8968a",
	"lips": "#d08a82", "blush": "#f2a090",
}
const LINEN := Color(0.955, 0.945, 0.915, 0.5)     # (alpha < 0.75: the linen's slub)
const ROPE := Color(0.82, 0.7, 0.48)
const STRAP := Color(0.52, 0.34, 0.2)
const NECKLINE := [1.85, 1.896, 1.874, 0.065, 0.62]
const CUFF := 0.6
# a robe to mid-calf: the knees come forward less in a crouch (the skirt follows the thighs)
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -26.0], "upperleg.r": [Vector3.RIGHT, -26.0],
		"lowerleg.l": [Vector3.RIGHT, 52.0], "lowerleg.r": [Vector3.RIGHT, 52.0],
		"foot.l": [Vector3.RIGHT, -26.0], "foot.r": [Vector3.RIGHT, -26.0],
	},
	"drop": 0.12,
}

static var _cache := {}


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else PALETTE["skin"]
	match slot:
		"head":
			var pal := PALETTE.duplicate()
			pal["skin"] = skin
			AH.add(sk, role, "soft", pal)
		"upper":
			K.put(sk, "Novice_Upper", _upper(), AB.material("novice", skin, {"trim": "#e8e2d2", "bones": true}))
			K.put(sk, "Novice_Sleeves", _sleeves(), AB.material("novice", skin, {"trim": "#e8e2d2", "bones": true}, true))
		"lower":
			K.put(sk, "Novice_Lower", _lower(), AB.material("novice", skin, {"trim": "#e8e2d2", "bones": true}))
			K.put(sk, "Novice_Skirt", _skirt(), AB.material("novice", skin, {"trim": "#e8e2d2", "bones": true}, true))


static func hull() -> PackedVector3Array:
	return AH.hull("soft")


static func crown(_h: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return AB.wings({"white": "#fdfcf8", "cream": "#f1e9da", "shade": "#d2d6e2", "edge": "#f3dc9a", "tip_k": 0.0})


# ---------------- the robe's top ----------------

static func _upper() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	M.use_bones()      # (the V bares his collarbones)
	AB.upper_skin(b, LINEN, NECKLINE, 0.0055, CUFF)
	AB.hem_roll(b, AB.UPPER_HEM + 0.002, AB.UPPER_D, 0.0042, LINEN)
	# the wrap-over's edge: a fold of linen down the left side of the V (the right crossing over it)
	b.group()
	b.paint(LINEN, AB.P_CLOTH)
	var fold := []
	for i in 12:
		var t := float(i) / 11.0
		var y := lerpf(1.785, 1.43, t)
		var x := lerpf(0.0, 0.07, t)
		fold.append(AB.torso_out(y, AB.front_a(y, x), 0.0085))
	AB.strap(b, fold, AB.body_out, 0.012, 0.002)
	# the rope belt: a twisted cord round the waist, knotted at the left hip, two ends hanging
	b.group()
	b.paint(ROPE, AB.P_ROPE)
	var y_b := 1.348
	var rings := []
	for s in 41:
		var a := TAU * s / 40.0 - PI * 0.5
		var c := AB.torso_out(y_b, a, 0.0185)
		var o := AB.torso_normal(y_b, a)
		var ring := []
		for j in 8:
			var ph := TAU * j / 8.0
			ring.append(c + o * (0.0055 * cos(ph)) + Vector3.UP * (0.0055 * sin(ph)))
		rings.append(ring)
	b.tube(rings, false)
	var ka := AB.front_a(y_b, 0.12)
	var kc := AB.torso_out(y_b, ka, 0.026)
	b.blob(kc, 6, 10, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.012, d.y * 0.011, d.z * 0.009))
	for e in 2:
		var x0 := 0.11 + 0.022 * e
		var path := []
		for i in 9:
			var t := float(i) / 8.0
			var y := y_b - 0.01 - 0.15 * t - 0.02 * e
			path.append(AB.torso_out(maxf(y, AB.CROTCH_Y + 0.05), AB.front_a(maxf(y, 1.0), x0 + 0.01 * t), 0.024 + 0.006 * t))
		b.round_tube(path, Vector3.FORWARD, 7, func(t: float) -> float: return 0.0048 * (1.0 + 0.5 * smoothstep(0.86, 1.0, t)))
	var m := AB.true_normals(b, b.commit())
	M.use_bones(0.0)
	_cache["upper"] = m
	return m


# The bell sleeves: open linen tubes from above the elbow flaring to the forearm (two-sided: their inside shows).
static func _sleeves() -> ArrayMesh:
	if _cache.has("sleeves"):
		return _cache["sleeves"]
	var b := K.Bag.new()
	b.use(AB.rule())
	b.paint(LINEN, AB.P_CLOTH)
	for side: float in [-1.0, 1.0]:
		b.group()
		var rings := []
		var xs := []
		for i in 11:
			xs.append(lerpf(0.5, 0.79, float(i) / 10.0))
		for x: float in xs:
			var t := (x - 0.5) / 0.29
			var ring := []
			for j in 20:
				var phi := TAU * j / 20.0
				# (flaring, fuller hanging under the arm)
				var d := 0.0085 + 0.034 * pow(t, 1.4) * (0.65 + 0.35 * -cos(phi)) + 0.003 * sin(phi * 5.0) * t
				var p := AB.arm_point(side, x, phi, d)
				p.y -= 0.012 * t * t
				ring.append(p)
			rings.append(ring)
		AB.seam_tube(b, rings)
		# the turned edge at its mouth
		var last: Array = rings[-1]
		var outs := []
		for j in last.size():
			var c := AB.arm_center(side, xs[-1])
			outs.append(((last[j] as Vector3) - c).normalized())
		b.paint(LINEN, AB.P_CLOTH)
		AB.roll(b, last, outs, 0.003, 0.0035, 5)
	var m := b.commit()
	_cache["sleeves"] = m
	return m


# ---------------- the robe's skirt, legs and sandals ----------------

static func _lower() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(AB.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), AB.P_SKIN)
		AB.leg_tube(b, side, 0.98, AB.LEG_BOT, func(_y: float, _a: float) -> float: return 0.0, 18, false)
		b.group()
		b.paint(STRAP, AB.P_SANDAL)
		AB.foot(b, side, 0.0)
		b.group()
		b.paint(STRAP * 0.8, AB.P_LEATHER)
		AB.sole(b, side, 0.004, 0.011)
	var m := b.commit()
	_cache["lower"] = m
	return m


static func _skirt() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(func(p: Vector3) -> Dictionary: return AB.robe_weights(p))
	b.paint(LINEN, AB.P_CLOTH)
	var hem := 0.5
	AB.skirt(b, AB.LOWER_TOP, hem, AB.LOWER_D + 0.002, 0.12, 48, 24, 0.006)
	# the hem's turn
	var pts := []
	var outs := []
	for s in 48:
		var a := TAU * s / 48.0 - PI * 0.5
		var p := AB.skirt_point(hem, a, AB.LOWER_D + 0.002, 0.12)
		var fold := sin(a * 9.0) * 0.006
		var c := Vector3(p.x, 0.0, p.z - AB.torso_zc(AB.HIP_Y)).normalized()
		p += c * fold
		pts.append(p + Vector3.UP * 0.004)
		outs.append(c)
	b.group()
	AB.roll(b, pts, outs, 0.0028, 0.0045, 5)
	var m := b.commit()
	_cache["skirt"] = m
	return m
