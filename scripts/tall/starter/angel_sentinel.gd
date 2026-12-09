# The Sentinel (angel starter set 2 of 4, on angel_body.gd): a light silver breastplate over a sky-blue tunic,
# bracers, greaves and boots, a winged circlet; the team's plain halo (CROWN ""). A young guard of the gates.
#   head   angel_head.gd "neat": short dark hair swept back, a slim silver circlet with a pale-blue stone and a small
#          wing at each temple; warm tan skin, brown eyes
#   upper  the tunic (round neck, short sleeves), the breastplate (a cuirass with real armholes, a ridge down the
#          front, gilt-edged), leather shoulder straps, a belt, silver bracers on the forearms
#   lower  the tunic's skirt to mid-thigh (silver-trimmed hem), slate leggings, silver greaves, brown boots
# Every piece fits every other starter set's (angel_body.gd's seams).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const AB = preload("res://scripts/tall/starter/angel_body.gd")
const AH = preload("res://scripts/tall/starter/angel_head.gd")

const NAME := "AngelSentinel"
const LABEL := "Sentinel"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""

const PALETTE := {
	"skin": "#c9976f",
	"hair": "#3a2e28", "hair_dark": "#14100d", "hair_light": "#9a8a7e",
	"eyes": "#6a4628", "eyes_ring": "#24160c",
	"brows": "#2c211a", "lashes": "#140c08", "lids": "#9a6c58",
	"lips": "#b47466", "blush": "#d98a74",
	"metal": "#e2e6ee",
}
const SKY := Color(0.55, 0.77, 0.93)
const SLATE := Color(0.3, 0.35, 0.46)
const SILVER := Color(0.86, 0.88, 0.92)
const GILT := Color(0.9, 0.76, 0.42)
const BROWN := Color(0.42, 0.28, 0.18)
const NECKLINE := [1.868, 1.9, 1.885, 0.0, 0.5]
const CUFF := 0.44
const MAT := {"trim": "#cfd8e6"}

static var _cache := {}


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else PALETTE["skin"]
	match slot:
		"head":
			var pal := PALETTE.duplicate()
			pal["skin"] = skin
			AH.add(sk, role, "neat", pal)
		"upper":
			K.put(sk, "Sentinel_Upper", _upper(), AB.material("sentinel", skin, MAT))
		"lower":
			K.put(sk, "Sentinel_Lower", _lower(), AB.material("sentinel", skin, MAT))
			K.put(sk, "Sentinel_Skirt", _skirt(), AB.material("sentinel", skin, MAT, true))


static func hull() -> PackedVector3Array:
	return AH.hull("neat")


static func crown(_h: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return AB.wings({"white": "#fbfcff", "cream": "#e8eef6", "shade": "#c8d2e2", "edge": "#dfe8f4", "tip": "#9cc2e6",
			"tip_k": 0.3})


# ---------------- the upper ----------------

# The breastplate's top edge at torso angle a: high at the front and back middles, dipping under each arm's root
# (always below the root's foot loop there, angel_body.gd's FOOT_*), so the arm never comes through it.
static func _plate_top(a: float) -> float:
	var s := sin(a)
	var centre := 1.835 if s > 0.0 else 1.828
	var aa := wrapf(a, -PI, PI)
	if absf(aa) > PI * 0.5:
		aa = signf(aa) * PI - aa
	var u := absf(aa) / AB.FOOT_A
	var bot := 1.66
	if u < 1.0:
		var c := sqrt(1.0 - u * u)
		bot = AB.FOOT_Y - c * (AB.FOOT_TOP - AB.FOOT_BOT) * 0.5 + c * c * ((AB.FOOT_TOP + AB.FOOT_BOT) * 0.5 - AB.FOOT_Y) - 0.014
	else:
		bot = 1.9
	bot = maxf(bot, 1.69)
	# (a soft min of the two)
	var k := 0.02
	var h := clampf(0.5 + 0.5 * (bot - centre) / k, 0.0, 1.0)
	return lerpf(bot, centre, h) - k * h * (1.0 - h)


static func _upper() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	AB.upper_skin(b, SKY, NECKLINE, 0.0052, CUFF)
	AB.hem_roll(b, AB.UPPER_HEM + 0.002, AB.UPPER_D, 0.0038, SKY)
	b.use(AB.rule())
	# the short sleeves' turned cuffs
	for side: float in [-1.0, 1.0]:
		var pts := []
		var outs := []
		for j in 20:
			var phi := TAU * j / 20.0
			pts.append(AB.arm_point(side, CUFF - 0.003, phi, 0.0062))
			outs.append(AB.arm_normal(side, CUFF, phi))
		b.group()
		b.paint(SKY * 0.92, AB.P_CLOTH)
		var rr := []
		for j in 6:
			var ph := TAU * j / 6.0
			var ring := []
			for i in 20:
				var t := Vector3(side, 0, 0)
				ring.append((pts[i] as Vector3) + (outs[i] as Vector3) * (0.0028 * cos(ph)) + t * (0.004 * sin(ph)))
			rr.append(ring)
		rr.append(rr[0])
		b.grid(rr, func(p: Vector3) -> Vector3: return p - AB.arm_center(side, CUFF), true)
	# the breastplate: one shell round the chest from the waist to its top edge, a ridge down the front middle
	b.group()
	b.paint(SILVER, AB.P_METAL)
	var segs := 44
	var rows_n := 16
	var rows := []
	var top := []
	var bot := []
	for i in rows_n + 1:
		var v := float(i) / rows_n
		var row := []
		for s in segs + 1:
			var a := TAU * s / segs - PI * 0.5
			var y := lerpf(1.405, _plate_top(a), v)
			var p := AB.torso_out(y, a, 0.0185)
			var n := AB.torso_normal(y, a)
			if sin(a) > 0.0:
				p += n * (0.0045 * exp(-pow(p.x / 0.016, 2.0)) * smoothstep(1.42, 1.5, y) + 0.004 * smoothstep(1.62, 1.75, y) * exp(-pow(p.x / 0.09, 2.0)))
			row.append(p)
			if i == 0:
				bot.append([p, n])
			if i == rows_n:
				top.append([p, n])
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - AB.torso_zc(clampf(p.y, 1.0, 1.9))), false)
	# gilt rolls round its top edge and its bottom
	for edge in [top, bot]:
		b.group()
		b.paint(GILT, AB.P_METAL)
		var pts := []
		var outs := []
		for e: Array in edge:
			pts.append(e[0])
			outs.append(e[1])
		pts.pop_back()
		outs.pop_back()
		AB.roll(b, pts, outs, 0.0032, 0.0032, 6)
	# leather straps over the shoulders, front edge to back edge
	for side: float in [-1.0, 1.0]:
		var path := []
		var x := 0.098 * side
		for i in 9:
			var y := lerpf(1.8, 1.905, float(i) / 8.0)
			path.append(AB.torso_out(y, AB.front_a(y, x), 0.012))
		for i in range(1, 9):
			var y := lerpf(1.905, 1.795, float(i) / 8.0)
			path.append(AB.torso_out(y, -AB.front_a(y, x), 0.012))
		b.group()
		b.paint(BROWN, AB.P_LEATHER)
		AB.strap(b, K.spline(path, 26), AB.body_out, 0.024, 0.003)
		# a silver stud at each end
		for e in [path[0], path[-1]]:
			b.group()
			b.paint(SILVER, AB.P_METAL)
			var o := AB.body_out(e)
			b.blob(e + o * 0.004, 4, 8, func(d: Vector3) -> Vector3: return d * 0.0055)
	# the belt over the tunic, its buckle at the front
	b.group()
	b.paint(BROWN, AB.P_LEATHER)
	var belt := []
	for s in 41:
		var a := TAU * s / 40.0 - PI * 0.5
		var c := AB.torso_out(1.365, a, 0.0148)
		var o := AB.torso_normal(1.365, a)
		belt.append([c - Vector3.UP * 0.011, c - Vector3.UP * 0.011 + o * 0.004, c + Vector3.UP * 0.011 + o * 0.004, c + Vector3.UP * 0.011])
	b.tube(belt, false)
	b.group()
	b.paint(SILVER, AB.P_METAL)
	var bk := AB.torso_out(1.365, PI * 0.5, 0.022)
	b.blob(bk, 4, 8, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.016, d.y * 0.014, d.z * 0.004))
	# the bracers: silver, flaring a little toward the elbow, leather-edged
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(SILVER, AB.P_METAL)
		AB.arm_tube(b, side, 0.715, 0.95, func(x: float, phi: float) -> float:
			return 0.0085 + 0.006 * smoothstep(0.8, 0.715, x) + 0.0015 * exp(-pow(_ang(phi, 0.0) / 0.4, 2.0)), 18, false)
		for x0: float in [0.718, 0.947]:
			var pts := []
			var outs := []
			for j in 18:
				var phi := TAU * j / 18.0
				var dd := 0.0085 + 0.006 * smoothstep(0.8, 0.715, x0)
				pts.append(AB.arm_point(side, x0, phi, dd))
				outs.append(AB.arm_normal(side, x0, phi))
			b.group()
			b.paint(BROWN, AB.P_LEATHER)
			AB.roll(b, pts, outs, 0.0024, 0.003, 5)
	var m := AB.true_normals(b, b.commit())
	_cache["upper"] = m
	return m


static func _ang(a: float, b: float) -> float:
	return wrapf(a - b, -PI, PI)


# ---------------- the lower ----------------

static func _lower() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(AB.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(SLATE, AB.P_CLOTH)
		AB.leg_tube(b, side, 0.98, 0.26, func(_y: float, _a: float) -> float: return 0.003, 18, false)
		# the greave: a silver shell over the shin, its top flaring under the knee
		b.group()
		b.paint(SILVER, AB.P_METAL)
		AB.leg_tube(b, side, 0.565, 0.3, func(y: float, a: float) -> float:
			return 0.0125 + 0.006 * smoothstep(0.5, 0.565, y) + 0.003 * exp(-pow(_ang(a, 0.0) / 0.5, 2.0)), 18, false)
		for y0: float in [0.563, 0.302]:
			var pts := []
			var outs := []
			for j in 18:
				var a := TAU * j / 18.0
				pts.append(AB.leg_point(side, y0, a, 0.0125 + 0.006 * smoothstep(0.5, 0.565, y0)))
				var c := AB.leg_center(side, y0)
				outs.append(((pts[j] as Vector3) - c).normalized())
			b.group()
			b.paint(GILT, AB.P_METAL)
			AB.roll(b, pts, outs, 0.0026, 0.0026, 5)
		# the boots
		b.group()
		b.paint(BROWN, AB.P_LEATHER)
		AB.leg_tube(b, side, 0.32, AB.LEG_BOT, func(y: float, _a: float) -> float: return 0.0085 + 0.004 * smoothstep(0.26, 0.32, y), 18, false)
		AB.foot(b, side, 0.0075)
		var pts2 := []
		var outs2 := []
		for j in 18:
			var a := TAU * j / 18.0
			pts2.append(AB.leg_point(side, 0.318, a, 0.0125))
			outs2.append(((pts2[j] as Vector3) - AB.leg_center(side, 0.318)).normalized())
		b.group()
		AB.roll(b, pts2, outs2, 0.003, 0.0035, 5)
		b.group()
		b.paint(BROWN * 0.6, AB.P_LEATHER)
		AB.sole(b, side, 0.009, 0.014, 0.008)
	var m := b.commit()
	_cache["lower"] = m
	return m


static func _skirt() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(AB.robe_rule(1.0, 1.3, 0.96))
	b.paint(SKY, AB.P_CLOTH)
	var hem := 0.86
	AB.skirt(b, AB.LOWER_TOP, hem, AB.LOWER_D + 0.002, 0.13, 48, 18, 0.004)
	# the silver-embroidered hem band
	var rows := []
	for k in 3:
		var y := hem + 0.022 * (1.0 - k * 0.5)
		var ring := []
		for s in 49:
			var a := TAU * s / 48.0 - PI * 0.5
			var p := AB.skirt_point(y, a, AB.LOWER_D + 0.0035, 0.13)
			var c := Vector3(p.x, 0.0, p.z - AB.torso_zc(AB.HIP_Y)).normalized()
			p += c * (sin(a * 9.0) * 0.004 * smoothstep(AB.HIP_Y, hem, y))
			ring.append(p)
		rows.append(ring)
	var uvs := []
	for k in 3:
		var ru := []
		for s in 49:
			ru.append(Vector2(float(s) / 48.0 * 4.0, k * 0.5))
		uvs.append(ru)
	b.group()
	b.paint(SKY, AB.P_TRIM)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - AB.torso_zc(AB.HIP_Y)), false, uvs)
	var m := b.commit()
	_cache["skirt"] = m
	return m
