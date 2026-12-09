# The Herald (angel starter set 4 of 4, on angel_body.gd): a blue tabard with a golden sun, puffed red-and-gold
# sleeves, a small brass horn at the hip, curly hair with a ribbon; the team's plain halo (CROWN ""). The one who
# announces the good news, loudly.
#   head   angel_head.gd "curly": a mop of dark curls, a red ribbon round them tied in a bow over the left ear; deep
#          brown skin, dark eyes
#   upper  a cream doublet (high round neck, long sleeves), puffed slashed sleeves at the shoulders (red, gold
#          stripes), the tabard (front and back panels over the shoulders, a gold-edged sun on the chest, short flaps
#          over the hips), a belt
#   lower  puffed red-and-gold trunk hose, cream stockings, red-brown shoes with gold buckles, the horn on its cord at
#          the back of the right hip
# Every piece fits every other starter set's (angel_body.gd's seams).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const AB = preload("res://scripts/tall/starter/angel_body.gd")
const AH = preload("res://scripts/tall/starter/angel_head.gd")

const NAME := "AngelHerald"
const LABEL := "Herald"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""

const PALETTE := {
	"skin": "#8e6a52",
	"hair": "#2a1d16", "hair_dark": "#0c0806", "hair_light": "#6e5a4c",
	"eyes": "#3e2414", "eyes_ring": "#140a04",
	"brows": "#1a120c", "lashes": "#0a0604", "lids": "#5a3426",
	"lips": "#8a4a40", "blush": "#a85a48",
	"cloth2": "#c42a3c",
}
const CREAM := Color(0.95, 0.92, 0.84)
const BLUE := Color(0.19, 0.36, 0.7)
const RED := Color(0.74, 0.16, 0.2)
const GOLD := Color(0.9, 0.74, 0.36)
const SHOE := Color(0.42, 0.17, 0.12)
const LEATHER := Color(0.36, 0.22, 0.13)
const BRASS := Color(0.88, 0.7, 0.34)
const NECKLINE := [1.895, 1.912, 1.9, 0.0, 0.5]
const CUFF := 0.952
const MAT := {"trim": "#e8c060", "stripe": "#e6bc52", "emblem": "#f3c640"}
const SUN_Y := 1.63
const SUN_R := 0.07

static var _cache := {}


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else PALETTE["skin"]
	match slot:
		"head":
			var pal := PALETTE.duplicate()
			pal["skin"] = skin
			AH.add(sk, role, "curly", pal)
		"upper":
			K.put(sk, "Herald_Upper", _upper(), AB.material("herald", skin, MAT))
		"lower":
			K.put(sk, "Herald_Lower", _lower(), AB.material("herald", skin, MAT))


static func hull() -> PackedVector3Array:
	return AH.hull("curly")


static func crown(_h: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return AB.wings({"white": "#fffdf6", "cream": "#f4e8cc", "shade": "#d6d2c8", "edge": "#f0cc6a", "tip": "#ecc664",
			"tip_k": 0.16})


# ---------------- the upper ----------------

# The tabard: front and back panels joined over the shoulders, [d, edge, sun u, sun v] at a torso point.
static func _tabard(p0: Vector3, y: float, a: float) -> Vector4:
	var e := absf(p0.x) - 0.148
	e = maxf(e, AB.neck_sd(p0, [1.862, 1.895, 1.885, 0.022, 0.42]))
	var on := 1.0 - smoothstep(0.0015, 0.014, e)
	var front := sin(a) > 0.0
	var d := 0.0118 + 0.003 * smoothstep(AB.UPPER_HEM + 0.05, AB.UPPER_HEM, y)
	var sun := Vector2(p0.x / SUN_R, (y - SUN_Y) / SUN_R) if front else Vector2(9.0, 9.0)
	return Vector4(lerpf(-0.003, d, on), e, sun.x, sun.y)


static func _upper() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	AB.upper_skin(b, CREAM, NECKLINE, 0.0052, CUFF)
	AB.hem_roll(b, AB.UPPER_HEM + 0.002, AB.UPPER_D, 0.0036, CREAM)
	b.use(AB.rule())
	b.group()
	b.paint(BLUE, AB.P_EMBLEM)
	AB.torso_garment(b, AB.UPPER_HEM - 0.004, 1.92, 72, _tabard)
	# the flaps over the hips, front and back (each a thin slab), gold-edged
	for fb: float in [1.0, -1.0]:
		var rows_o := []
		var rows_i := []
		var uvo := []
		var u2o := []
		var cols := 13
		for i in 8:
			var t := float(i) / 7.0
			var ro := []
			var ri := []
			var ru := []
			var r2 := []
			for j in cols:
				var x := lerpf(-0.148, 0.148, float(j) / (cols - 1))
				var dag := 0.012 * absf(sin(x * PI / 0.074))
				var y := lerpf(AB.UPPER_HEM + 0.012, 1.18 - dag, t)
				var a := AB.front_a(y, x) * fb
				var d := 0.0132 + 0.016 * smoothstep(0.2, 1.0, t)
				var p := AB.torso_out(y, a, d)
				var n := AB.torso_normal(y, a)
				ro.append(p)
				ri.append(p - n * 0.002)
				var edge := -minf(0.148 - absf(x), y - (1.18 - dag))
				ru.append(Vector2(edge, 0.0))
				r2.append(Vector2(9.0, 9.0))
			rows_o.append(ro)
			rows_i.append(ri)
			uvo.append(ru)
			u2o.append(r2)
		b.group()
		b.paint(BLUE, AB.P_EMBLEM)
		b.grid(rows_o, func(p: Vector3) -> Vector3: return Vector3(0, 0, fb), false, uvo, u2o)
		b.group()
		b.grid(rows_i, func(p: Vector3) -> Vector3: return Vector3(0, 0, -fb), false, uvo, u2o)
	# the puffed sleeves: slashed puffs over the shoulders, red with gold stripes
	for side: float in [-1.0, 1.0]:
		var rings := []
		for i in 13:
			var t := float(i) / 12.0
			var x := lerpf(0.215, 0.44, t)
			var ring := []
			for j in 24:
				var phi := TAU * j / 24.0
				var puff := pow(sin(PI * t), 0.7)
				var d := 0.0085 + 0.03 * puff + 0.0045 * cos(phi * 8.0) * puff
				ring.append(AB.arm_point(side, x, phi, d))
			rings.append(ring)
		b.group()
		b.paint(RED, AB.P_STRIPE)
		AB.seam_tube(b, rings)
		for x0: float in [0.217, 0.438]:
			var pts := []
			var outs := []
			for j in 24:
				var phi := TAU * j / 24.0
				pts.append(AB.arm_point(side, x0, phi, 0.009))
				outs.append(AB.arm_normal(side, x0, phi))
			b.group()
			b.paint(GOLD, AB.P_METAL)
			AB.roll(b, pts, outs, 0.0026, 0.003, 5)
		# a ruffled cuff at the wrist
		var cp := []
		var co := []
		for j in 24:
			var phi := TAU * j / 24.0
			cp.append(AB.arm_point(side, 0.948, phi, 0.0068 + 0.0022 * cos(phi * 7.0)))
			co.append(AB.arm_normal(side, 0.948, phi))
		b.group()
		b.paint(CREAM, AB.P_CLOTH)
		AB.roll(b, cp, co, 0.003, 0.0045, 5)
	# the belt over the tabard
	b.group()
	b.paint(LEATHER, AB.P_LEATHER)
	var belt := []
	for s in 41:
		var a := TAU * s / 40.0 - PI * 0.5
		var c := AB.torso_out(1.37, a, 0.0172)
		var o := AB.torso_normal(1.37, a)
		belt.append([c - Vector3.UP * 0.009, c - Vector3.UP * 0.009 + o * 0.0035, c + Vector3.UP * 0.009 + o * 0.0035, c + Vector3.UP * 0.009])
	b.tube(belt, false)
	b.group()
	b.paint(GOLD, AB.P_METAL)
	b.blob(AB.torso_out(1.37, PI * 0.5, 0.0225), 4, 8, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.013, d.y * 0.012, d.z * 0.0035))
	var m := AB.true_normals(b, b.commit())
	_cache["upper"] = m
	return m


# ---------------- the lower ----------------

static func _lower() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(AB.rule())
	# the trunk hose: hugging the waist under the upper's hem, puffing out over the hips and thighs
	b.group()
	b.paint(RED, AB.P_STRIPE)
	AB.torso_garment(b, AB.CROTCH_Y, AB.LOWER_TOP, 40, func(_p0: Vector3, y: float, a: float) -> Vector2:
		return Vector2(AB.LOWER_D + 0.014 * smoothstep(1.24, 1.08, y) + 0.003 * cos(a * 16.0) * smoothstep(1.22, 1.1, y), -1.0))
	for side: float in [-1.0, 1.0]:
		var rings := []
		var ys := []
		for i in 11:
			ys.append(lerpf(AB.LEG_TOP, 0.83, float(i) / 10.0))
		for y: float in ys:
			var t := (AB.LEG_TOP - y) / (AB.LEG_TOP - 0.83)
			var ring := []
			for j in 24:
				var a := TAU * j / 24.0
				var puff := pow(sin(PI * clampf(t * 0.85 + 0.15, 0.0, 1.0)), 0.6)
				ring.append(AB.leg_point(side, y, a, 0.006 + 0.02 * puff + 0.004 * cos(a * 8.0) * puff))
			rings.append(ring)
		b.group()
		b.paint(RED, AB.P_STRIPE)
		AB.seam_tube(b, rings)
		var gp := []
		var go := []
		for j in 24:
			var a := TAU * j / 24.0
			gp.append(AB.leg_point(side, 0.835, a, 0.006))
			go.append(((gp[j] as Vector3) - AB.leg_center(side, 0.835)).normalized())
		b.group()
		b.paint(GOLD, AB.P_METAL)
		AB.roll(b, gp, go, 0.0028, 0.0034, 5)
		# the stockings and shoes
		b.group()
		b.paint(CREAM, AB.P_CLOTH)
		AB.leg_tube(b, side, 0.9, 0.11, func(_y: float, _a: float) -> float: return 0.0022, 18, false)
		b.group()
		b.paint(SHOE, AB.P_LEATHER)
		AB.foot(b, side, 0.0055, 0.006)
		b.group()
		b.paint(SHOE * 0.55, AB.P_LEATHER)
		AB.sole(b, side, 0.006, 0.012, 0.01)
		b.group()
		b.paint(GOLD, AB.P_METAL)
		b.blob(Vector3(AB.HIP_X * side, 0.072, 0.05), 4, 8, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.014, d.y * 0.005, d.z * 0.011))
	# the horn: a small brass hunting horn curled at the back of the right hip, on a red cord (rides the hips)
	b.use(func(_p: Vector3) -> Dictionary: return {"hips": 1.0})
	var path := []
	for i in 15:
		var t := float(i) / 14.0
		var y := lerpf(1.29, 1.16, t) + 0.05 * sin(PI * t)
		var a := lerpf(-2.55, -2.02, t)
		path.append(AB.torso_out(y, a, 0.045 + 0.015 * sin(PI * t)))
	b.group()
	b.paint(BRASS, AB.P_METAL)
	var sm := K.spline(path, 22)
	b.round_tube(sm, Vector3.UP, 12, func(t: float) -> float:
		return 0.0055 + 0.007 * pow(t, 2.2) + 0.02 * pow(smoothstep(0.78, 1.0, t), 2.0), false)
	# the bell's dark inside and the mouthpiece's rim
	var tip: Vector3 = sm[-1]
	var tdir: Vector3 = ((sm[-1] as Vector3) - (sm[-2] as Vector3)).normalized()
	b.group()
	b.paint(BRASS * 0.25, AB.P_METAL)
	b.blob(tip - tdir * 0.004, 5, 10, func(d: Vector3) -> Vector3:
		var s := tdir.cross(Vector3.UP).normalized()
		var u := s.cross(tdir)
		return s * d.x * 0.024 + u * d.z * 0.024 + tdir * d.y * 0.003)
	b.group()
	b.paint(BRASS, AB.P_METAL)
	b.blob(sm[0], 4, 8, func(d: Vector3) -> Vector3: return d * 0.0062)
	# its cord, from the belt line to the horn's middle and its bell
	b.group()
	b.paint(RED, AB.P_ROPE)
	var cord := [AB.torso_out(1.36, -2.3, 0.012), (sm[6] as Vector3), (sm[16] as Vector3)]
	b.round_tube(K.spline(cord, 10), Vector3.UP, 6, func(_t: float) -> float: return 0.0022, false)
	var m := AB.true_normals(b, b.commit())
	_cache["lower"] = m
	return m
