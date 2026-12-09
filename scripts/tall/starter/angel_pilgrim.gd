# The Pilgrim (angel starter set 3 of 4, on angel_body.gd): a hooded travelling cloak (the hood and its shoulder cape
# are the head piece; the face shows), a satchel on its strap, wrapped legs and boots; earthy cream and brown with
# gold trim; the team's plain halo (CROWN "") over the hood. A wandering angel, a long way from home.
#   head   angel_head.gd "hood": a dark fringe under a brown hood framing the face (gold-edged rim), its cowl over the
#          neck and shoulders; warm brown skin, dark brown eyes
#   upper  a cream linen shirt (V neck, long sleeves, leather cuffs) under a brown travelling jerkin (open down the
#          front, gold-edged), a belt, the satchel's strap from the right shoulder to the satchel on the left hip
#   lower  tan breeches, cream cloth wound round the shins, brown boots
# Every piece fits every other starter set's (angel_body.gd's seams).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const AB = preload("res://scripts/tall/starter/angel_body.gd")
const AH = preload("res://scripts/tall/starter/angel_head.gd")

const NAME := "AngelPilgrim"
const LABEL := "Pilgrim"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""

const PALETTE := {
	"skin": "#a8876e",
	"hair": "#47301f", "hair_dark": "#22160d", "hair_light": "#8e7058",
	"eyes": "#4a2c18", "eyes_ring": "#1a0e06",
	"brows": "#24180f", "lashes": "#0e0805", "lids": "#7a4a36",
	"lips": "#9a5a4c", "blush": "#c0705a",
	"cloth": "#7a5638", "trim": "#d6b25c",
}
const LINEN := Color(0.91, 0.86, 0.75, 0.5)
const JERKIN := Color(0.46, 0.33, 0.21)
const LEATHER := Color(0.36, 0.23, 0.14)
const TAN := Color(0.7, 0.58, 0.42)
const WRAP := Color(0.88, 0.83, 0.72)
const GOLD := Color(0.86, 0.72, 0.38)
const NECKLINE := [1.85, 1.897, 1.88, 0.05, 0.5]
const CUFF := 0.952
const MAT := {"trim": "#d6b25c"}

static var _cache := {}


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else PALETTE["skin"]
	match slot:
		"head":
			var pal := PALETTE.duplicate()
			pal["skin"] = skin
			AH.add(sk, role, "hood", pal)
		"upper":
			K.put(sk, "Pilgrim_Upper", _upper(), AB.material("pilgrim", skin, MAT))
		"lower":
			K.put(sk, "Pilgrim_Lower", _lower(), AB.material("pilgrim", skin, MAT))


static func hull() -> PackedVector3Array:
	return AH.hull("hood")


static func crown(_h: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return AB.wings({"white": "#f8f2e6", "cream": "#e6d6ba", "shade": "#cfc6b6", "edge": "#e8cc8a", "tip": "#8a6a48",
			"tip_k": 0.22, "bars": 0.45})


# ---------------- the upper ----------------

# The jerkin over the shirt: [d, edge] at a torso point (edge < 0 on the jerkin): open in a V down the front, armholes
# well clear of the arms' roots, a neck at the base of the neck; elsewhere it sinks under the shirt (d 0).
static func _jerkin(p0: Vector3, y: float, a: float) -> Vector4:
	var s := sin(a)
	var aa := wrapf(a, -PI, PI)
	if absf(aa) > PI * 0.5:
		aa = signf(aa) * PI - aa
	# the front opening: narrow at the waist, wide at the chest
	var open_w := 0.022 + 0.07 * smoothstep(1.45, 1.84, y)
	var e := (open_w - absf(p0.x)) if s > 0.0 else -1.0
	# the armholes
	var arm := (1.32 - absf(aa)) * 0.12 + (smoothstep(1.64, 1.72, y) - 1.0) * 0.25
	e = maxf(e, arm - 0.004)
	# the shoulders: over the trapezius only near the neck
	e = maxf(e, y - (1.895 if s <= 0.0 else 1.88))
	var on := 1.0 - smoothstep(0.0015, 0.014, e)
	var hem := smoothstep(AB.UPPER_HEM + 0.05, AB.UPPER_HEM, y) * 0.004
	return Vector4(lerpf(-0.003, 0.0115 + hem, on), e, 9.0, 9.0)


static func _upper() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	AB.upper_skin(b, LINEN, NECKLINE, 0.0052, CUFF)
	# the jerkin: its own layer, painted by its edge (a gilt edging along it)
	b.use(AB.rule())
	b.group()
	b.paint(JERKIN, AB.P_EMBLEM)
	AB.torso_garment(b, AB.UPPER_HEM - 0.004, 1.9, 72, _jerkin)
	AB.hem_roll(b, AB.UPPER_HEM - 0.002, AB.UPPER_D + 0.0035, 0.0038, JERKIN)
	# leather cuffs at the wrists
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(LEATHER, AB.P_LEATHER)
		AB.arm_tube(b, side, 0.9, 0.955, func(_x: float, _p: float) -> float: return 0.0095, 18, false)
		for x0: float in [0.902, 0.953]:
			var pts := []
			var outs := []
			for j in 18:
				var phi := TAU * j / 18.0
				pts.append(AB.arm_point(side, x0, phi, 0.0095))
				outs.append(AB.arm_normal(side, x0, phi))
			b.group()
			AB.roll(b, pts, outs, 0.0018, 0.0022, 4)
	# the belt
	b.group()
	b.paint(LEATHER, AB.P_LEATHER)
	var belt := []
	for s in 41:
		var a := TAU * s / 40.0 - PI * 0.5
		var c := AB.torso_out(1.37, a, 0.0185)
		var o := AB.torso_normal(1.37, a)
		belt.append([c - Vector3.UP * 0.009, c - Vector3.UP * 0.009 + o * 0.0035, c + Vector3.UP * 0.009 + o * 0.0035, c + Vector3.UP * 0.009])
	b.tube(belt, false)
	b.group()
	b.paint(GOLD, AB.P_METAL)
	b.blob(AB.torso_out(1.37, PI * 0.5 - 0.15, 0.024), 4, 8, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.012, d.y * 0.012, d.z * 0.0035))
	# the satchel's strap: from the right shoulder across the chest to the left hip, and across the back
	var front := []
	var back := []
	for i in 15:
		var t := float(i) / 14.0
		var y := lerpf(1.9, 1.36, t)
		var x := lerpf(-0.085, 0.165, t)
		front.append(AB.torso_out(y, AB.front_a(y, x), 0.0215 + 0.002 * t))
		back.append(AB.torso_out(y, -AB.front_a(y, x), 0.0175 + 0.002 * t))
	var path := []
	for i in range(back.size() - 1, 0, -1):
		path.append(back[i])
	var top: Vector3 = (front[0] + back[0]) * 0.5
	path.append(Vector3(top.x, 1.926, top.z))
	for i in front.size():
		path.append(front[i])
	b.group()
	b.paint(LEATHER, AB.P_LEATHER)
	AB.strap(b, K.spline(path, 40), AB.body_out, 0.022, 0.0032)
	# the satchel on the left hip: a soft leather bag with a flap and a gold buckle (rides the hips)
	b.use(func(_p: Vector3) -> Dictionary: return {"hips": 1.0})
	var bc := Vector3(0.232, 1.245, 0.03)
	b.group()
	b.paint(LEATHER * 1.15, AB.P_LEATHER)
	var box := []
	for i in 9:
		var t := float(i) / 8.0
		var y := lerpf(1.18, 1.3, t)
		var ring := []
		for j in 16:
			var ph := TAU * j / 16.0
			var cx := cos(ph)
			var cz := sin(ph)
			var rx := 0.024 * (1.0 - 0.25 * smoothstep(0.75, 1.0, t)) * (0.9 + 0.1 * sin(PI * t))
			var rz := 0.07 * (0.92 + 0.08 * sin(PI * t))
			var sq := pow(absf(cx), 0.55) * signf(cx)
			var sz := pow(absf(cz), 0.55) * signf(cz)
			ring.append(bc + Vector3(sq * rx, y - bc.y - 0.012 * (1.0 - smoothstep(0.0, 0.18, t)) * (1.0 - absf(sz)), sz * rz))
		box.append(ring)
	b.tube(box, true)
	# the flap and the buckle
	b.group()
	b.paint(LEATHER * 0.9, AB.P_LEATHER)
	var flap := []
	for i in 6:
		var t := float(i) / 5.0
		var y := lerpf(1.305, 1.25, t)
		var ring := []
		for j in 4:
			var zz := lerpf(-0.072, 0.072, float(j) / 3.0) * (1.0 - 0.25 * t * t)
			ring.append(bc + Vector3(0.0285 + 0.004 * (1.0 - t), y - bc.y, zz))
		flap.append(ring)
	var fr := []
	for r: Array in flap:
		fr.append([r[0], r[0] + Vector3(0.003, 0, 0), r[3] + Vector3(0.003, 0, 0), r[3]])
	b.tube(fr, true)
	b.group()
	b.paint(GOLD, AB.P_METAL)
	b.blob(bc + Vector3(0.034, 0.008, 0.0), 4, 8, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.003, d.y * 0.009, d.z * 0.011))
	var m := AB.true_normals(b, b.commit())
	_cache["upper"] = m
	return m


# ---------------- the lower ----------------

static func _lower() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(AB.rule())
	# the breeches: the hips and thighs, a little loose, gathered under the knee
	b.group()
	b.paint(TAN, AB.P_CLOTH)
	AB.torso_garment(b, AB.CROTCH_Y, AB.LOWER_TOP, 40, func(_p0: Vector3, y: float, _a: float) -> Vector2:
		return Vector2(AB.LOWER_D + 0.006 * smoothstep(1.22, 1.08, y), -1.0))
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(TAN, AB.P_CLOTH)
		AB.leg_tube(b, side, AB.LEG_TOP, 0.55, func(y: float, _a: float) -> float:
			return 0.009 + 0.006 * exp(-pow((y - 0.85) / 0.18, 2.0)) + 0.006 * smoothstep(0.95, 1.15, y) - 0.004 * smoothstep(0.62, 0.55, y), 18, false)
		# the wraps, wound from the ankle to just under the knee
		b.group()
		b.paint(WRAP, AB.P_WRAP)
		AB.leg_tube(b, side, 0.585, 0.2, func(y: float, _a: float) -> float: return 0.0085 + 0.001 * sin(y * 120.0), 18, false)
		# the boots
		b.group()
		b.paint(LEATHER, AB.P_LEATHER)
		AB.leg_tube(b, side, 0.24, AB.LEG_BOT, func(y: float, _a: float) -> float: return 0.011 + 0.002 * smoothstep(0.2, 0.24, y), 18, false)
		AB.foot(b, side, 0.0085)
		var pts := []
		var outs := []
		for j in 18:
			var a := TAU * j / 18.0
			pts.append(AB.leg_point(side, 0.238, a, 0.013))
			outs.append(((pts[j] as Vector3) - AB.leg_center(side, 0.238)).normalized())
		b.group()
		AB.roll(b, pts, outs, 0.003, 0.004, 5)
		b.group()
		b.paint(LEATHER * 0.6, AB.P_LEATHER)
		AB.sole(b, side, 0.01, 0.015, 0.007)
	var m := AB.true_normals(b, b.commit())
	_cache["lower"] = m
	return m
