# The Scamp: a demon STARTER set (Dec 8 night; demon_body.gd is the body every starter piece shares, so each of these
# pieces goes with any other starter set's). A ragged little troublemaker: a scruffy mop of dark hair falling over the
# brow and round the ears, a chest bound in grubby bandages and wraps up the forearms; burlap shorts with a frayed hem,
# held up by a knotted rope, bandaged shins, bare clawed feet; brick-red skin; dusky red bat wings.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const DB = preload("res://scripts/tall/starter/demon_body.gd")

const NAME := "DemonScamp"
const LABEL := "Scamp"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const OUTFIT := 0
const PALETTE := {
	"skin": "#c4452f",
	"hair": "#7a3624", "hair_dark": "#2a100a", "hair_light": "#b06a48",
	"eye": "#ffb31c", "brow": "#2a0e0c",
}
const BANDAGE := Color("#b4a27e")
const BURLAP := Color("#8c6c44")
const ROPE := Color("#c2a468")

static var _cache := {}


static func mat(skin_hex: String, opts := {}) -> ShaderMaterial:
	return DB.material(PALETTE, skin_hex, OUTFIT, opts)


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	match slot:
		"head":
			K.put(sk, "DScamp_Head", _head_mesh(), mat(skin_hex))
			K.put(sk, "DScamp_Neck", DB.neck_mesh(), mat(skin_hex, {"no_shadows": true}))
		"upper":
			K.put(sk, "DScamp_Body", DB.upper_body_mesh(), mat(skin_hex))
			K.put(sk, "DScamp_Wraps", _wraps_mesh(), mat(skin_hex))
		"lower":
			K.put(sk, "DScamp_Legs", _legs_mesh(), mat(skin_hex))


static func hull() -> PackedVector3Array:
	if not _cache.has("hull"):
		_cache["hull"] = DB.skull_hull()
	return _cache["hull"]


# The head with its hair (the ears left out), for a crown that lies on it (Characters.crown_hull): hull() is the bare skull.
static func worn_hull() -> PackedVector3Array:
	return DB.hull_of([_head_mesh()], 2.0, 0.13)


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return DB.wings(Color("#7a2018"), Color("#2c0806"), Color("#4a0e0a"), Color("#ff5a24"))


# ---------------- the head: a scruffy mop ----------------

# The hairline (height from HEAD_C) round the head (ph 0 the front, + his left): a ragged fringe low over the brow in
# pointed tufts, over the temples and the tops of the ears, low at the nape.
static func _line(ph: float) -> float:
	var a := absf(ph)
	var base := K.curve([[0.0, 0.05], [0.5, 0.048], [0.95, 0.03], [1.35, 0.012], [1.7, 0.0], [2.3, -0.035], [PI, -0.06]], a)
	var amp := 0.6 + 0.8 * DB.vnoise(ph * 2.3 + 4.0, 0.5, 9)
	var tuft := 0.032 * amp * pow(0.5 + 0.5 * cos(ph * 8.0 + 0.6 + 0.8 * sin(ph * 3.0)), 3.0) * smoothstep(1.8, 0.6, a)
	tuft += 0.03 * amp * pow(0.5 + 0.5 * cos(ph * 9.0 + 1.0), 3.0) * smoothstep(1.2, 1.9, a)
	return base - tuft


static func _vol(d: Vector3) -> float:
	var top := smoothstep(-0.2, 0.8, d.y)
	var ph := atan2(d.x, d.z)
	var el := asin(clampf(d.y, -1.0, 1.0))
	var lump := DB.vnoise(ph * 3.2 + 5.0, el * 3.2, 3) - 0.5
	return 0.009 + 0.007 * top + 0.013 * lump + 0.004 * smoothstep(0.2, -0.5, d.z)


static func _head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	DB.head(b, true)
	b.group()
	b.paint(Color(1, 1, 1, 1), DB.P_HAIR)
	DB.hair_shell(b, _line, _vol, 18, 80, 0.007)
	_cache["head"] = b.commit()
	return _cache["head"]


# ---------------- the upper: bandages ----------------

static func _wraps_mesh() -> ArrayMesh:
	if _cache.has("wraps"):
		return _cache["wraps"]
	var b := K.Bag.new()
	b.use(M.rule())
	# the chest: seven strips wound round, criss-crossing (front up, back down, then the other way), below the armpits
	# at the sides
	for i in 7:
		var yc := 1.425 + 0.041 * i
		var tilt := (0.034 + 0.008 * float(i % 3)) * (1.0 if i % 2 == 0 else -1.0)
		var half := 0.021 + 0.003 * float((i * 5) % 3)
		b.group()
		b.paint(BANDAGE, DB.P_BANDAGE)
		var base: int = b.v.size()
		DB.torso_band(b, func(a: float) -> float: return yc - half + tilt * sin(a),
				func(a: float) -> float: return yc + half + tilt * sin(a), 0.0035 + 0.0011 * i, 3, 48, 0.0016)
		for k in range(base, b.v.size()):
			b.uv2[k] = Vector2((float(i) + b.uv[k].y) / 52.0, 0.0)
	# a loose end hanging off the back
	var p0 := DB.tp(1.57, -PI * 0.5 + 0.35, 0.006)
	var p1 := DB.tp(1.5, -PI * 0.5 + 0.38, 0.012)
	var p2 := DB.tp(1.43, -PI * 0.5 + 0.43, 0.02)
	_ribbon(b, [p0, p1, p2], 0.028, Vector3.BACK)
	# the arms: wrapped from the wrist to below the elbow, and a band round each upper arm
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(BANDAGE, DB.P_BANDAGE)
		DB.arm_shell(b, side, 0.66, 0.96, func(x: float) -> float: return 0.0035 + 0.0012 * sin(x * 90.0), 14, 22)
		b.group()
		b.paint(BANDAGE, DB.P_BANDAGE)
		DB.arm_shell(b, side, 0.43, 0.47, func(_x: float) -> float: return 0.0035, 2, 22)
	_cache["wraps"] = b.commit()
	return _cache["wraps"]


# A thin flat strip along points (both faces), `w` wide, facing `face`.
static func _ribbon(b, pts: Array, w: float, face: Vector3) -> void:
	var path := K.spline(pts, 8)
	var rows := []
	for i in path.size():
		var i2 := mini(i + 1, path.size() - 1)
		var i1 := maxi(i - 1, 0)
		var t := ((path[i2] as Vector3) - (path[i1] as Vector3)).normalized()
		var acr := t.cross(face).normalized()
		var ww := w * (1.0 - 0.3 * float(i) / path.size())
		rows.append([(path[i] as Vector3) - acr * ww * 0.5, (path[i] as Vector3) + acr * ww * 0.5])
	b.group()
	b.paint(BANDAGE, DB.P_BANDAGE)
	var base: int = b.v.size()
	DB.sheet(b, rows, func(_q: Vector3) -> Vector3: return face, func(i: int, j: int) -> Vector2: return Vector2(j, float(i) / (rows.size() - 1)))
	DB.sheet(b, rows, func(_q: Vector3) -> Vector3: return -face, func(i: int, j: int) -> Vector2: return Vector2(j, float(i) / (rows.size() - 1)))
	for k in range(base, b.v.size()):
		b.uv2[k] = Vector2(b.uv[k].y * 0.06, 0.0)


# ---------------- the lower: frayed shorts, a rope belt, wrapped shins, bare feet ----------------

static func _hem(a: float) -> float:
	return 0.86 + 0.022 * (0.5 + 0.5 * sin(a * 7.0 + 0.5)) - 0.018 * pow(0.5 + 0.5 * cos(a * 13.0), 6.0)


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	DB.legs(b, BURLAP, DB.P_CLOTH, 0.75)
	# the shorts: over the hips, and down each thigh to a ragged hem (in the figure's space, bulked with the legs)
	b.use(M.rule())
	b.group()
	b.paint(Color(BURLAP.r, BURLAP.g, BURLAP.b, 0.75), DB.P_CLOTH)
	M.torso(b, 48, 0.0, 0.017, M.CROTCH_Y, DB.WAIST_HI + 0.01, true)
	for side: float in [-1.0, 1.0]:
		var rings := []
		var n := 24
		for i in 9:
			var t := float(i) / 8.0
			var ring := []
			for j in n:
				var a := TAU * j / n
				var y := lerpf(1.14, _hem(a + side), t)
				ring.append(M.leg_point(side, y, a, 0.02 + 0.008 * t))
			rings.append(ring)
		b.group()
		b.paint(Color(BURLAP.r, BURLAP.g, BURLAP.b, 0.75), DB.P_CLOTH)
		b.tube(rings, false)
		# the hem turned under a little (its thickness)
		var under := []
		for k in 2:
			var ring := []
			for j in n:
				var a := TAU * j / n
				ring.append(M.leg_point(side, _hem(a + side) + 0.004 * k, a, 0.028 - 0.012 * k))
			under.append(ring)
		b.tube(under, false)
		# wraps round the shins
		b.group()
		b.paint(BANDAGE, DB.P_BANDAGE)
		var wr := []
		for i in 11:
			var y := lerpf(0.44, 0.085, float(i) / 10.0)
			var ring := []
			for j in 20:
				ring.append(M.leg_point(side, y, TAU * j / 20.0, 0.0045 + 0.0015 * sin(y * 120.0)))
			wr.append(ring)
		var wb: int = b.v.size()
		b.tube(wr, false)
		for i in 11:
			for j in 20:
				b.uv2[wb + i * 20 + j] = Vector2(lerpf(0.44, 0.085, float(i) / 10.0) * 0.8, float(j) / 20.0)
	var nb: int = b.v.size()
	for side: float in [-1.0, 1.0]:
		DB.foot(b, side)
	DB.tail(b)
	# the rope belt, knotted at his left hip, its two ends hanging
	b.use(["hips"])
	var ring := []
	for s in 41:
		var a := TAU * s / 40.0
		ring.append(DB.tp(1.245 + 0.008 * sin(a), a, DB.WAIST_D + 0.012))
	DB.rope(b, ring, 0.0075, ROPE, 80, 7)
	var kc := DB.tp(1.245, 0.75, DB.WAIST_D + 0.02)
	b.group()
	b.paint(Color(ROPE.r, ROPE.g, ROPE.b, 1), DB.P_ROPE)
	DB.blob_fixed(b, kc, 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.014, 0.012, 0.012))
	b.use(func(p: Vector3) -> Dictionary: return DB.skirt_weights(p, 0.6))
	for e in [[0.62, 0.0], [0.86, 0.01]]:
		var a0: float = e[0]
		var pts := [kc, DB.tp(1.19, a0, DB.WAIST_D + 0.03), DB.tp(1.12, a0 + 0.04, DB.WAIST_D + 0.034 + float(e[1])),
				DB.tp(1.06, a0 + 0.06, DB.WAIST_D + 0.036)]
		DB.rope(b, pts, 0.0062, ROPE, 16, 7)
		var tip: Vector3 = pts[3]
		b.group()
		b.paint(Color(ROPE.r * 0.9, ROPE.g * 0.9, ROPE.b * 0.9, 1), DB.P_ROPE)
		DB.blob_fixed(b, tip + Vector3(0, -0.01, 0), 5, 8, func(d: Vector3) -> Vector3: return d * Vector3(0.009, 0.016, 0.009))
	var m := DB.bulked(b, 0, nb)
	_cache["legs"] = m
	return m
