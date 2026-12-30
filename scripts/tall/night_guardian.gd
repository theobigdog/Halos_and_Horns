# The Night-shift Guardian (angel; Dec 22, Ted's running list #4; the picture that set the mood is
# tools/previews/angel_refs/N19_night.png): a guardian angel who has been up all night, on the tall men's figure
# (tall_figure_m.gd, M). Kept apart from the other angels: no armour, no gown, no gold; blue-and-white stripes.
#   - his head is night_guardian_head.gd's: half-shut eyes with bags under them, one brow up, stubble, bed-hair;
#   - a pajama jacket-robe: striped sky blue and white, roomy, his left front lapped over his right, bloused a little
#     over a tied belt with a loop and two hanging ends, a skirt to mid thigh on Krampus's coat panels, two patch pockets;
#   - fleece: a thick white shawl collar running round his neck and down the lapped front to the hem, big turned-back
#     cuffs, trouser hems: lumpy in shape, napped in the shader;
#   - wide striped pajama trousers falling from the knee, bare feet with toes;
#   - the stripes are woven rings: by height round his body and legs, along the sleeve round his arms, the same width
#     everywhere and in step (with an arm down, its stripes stand level with the jacket's);
#   - a red coffee cup, held level whatever he does (night_guardian_cup.gd), in his left hand (the right throws);
#   - a white patch on his breast with a small crescent moon stitched on it (no words);
#   - ruffled white wings (night_guardian_wings.gd) and a crooked halo left on like a lamp (night_guardian_halo.gd).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose), skinned by K's Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/night_guardian_head.gd")
const GK = preload("res://scripts/tall/garment_kit.gd")
const KR = preload("res://scripts/tall/krampus.gd")
const CUP = preload("res://scripts/tall/night_guardian_cup.gd")

const NAME := "NightGuardian"
const LABEL := "Night-shift Guardian"
const ROLE := "angel"
const CROWN := "sleepy_halo"
const CROWN_LABEL := "Crooked halo"

# Colours as seen.
const PALETTE := {
	"skin": "#efcbae",
	"blue": "#4792cb", "blue_dark": "#235f96", "white": "#bdbec0", "white_dark": "#8290a8",
	"fleece": "#beb9b0", "fleece_dark": "#948f8e",
	"belt": "#2f78bb",
	"cup": "#cf2027", "cup_dark": "#8f1118", "lid": "#dcdbd8", "hole": "#2a1a14",
	"moon": "#f2b83c", "nail": "#f3cdb8",
}

const P_SKIN := 0.0
const P_CLOTH := 1.0       # COLOR.r how far out of a fold (0 its bottom .. 1), COLOR.a: 1 the jacket, 0.6 a sleeve, 0.5
                           # trousers, 0.8 the skirt, 0.7 a pocket (UV 0..1 across and up)
const P_FLEECE := 2.0      # COLOR.r the same (0 in a crease)
const P_BELT := 3.0        # UV.x along it (m)
const P_PATCH := 4.0       # UV -1..1
const P_CUP := 5.0         # night_guardian_cup.gd
const P_LID := 6.0
const P_NAIL := 7.0

const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -40.0], "upperleg.r": [Vector3.RIGHT, -40.0],
		"lowerleg.l": [Vector3.RIGHT, 66.0], "lowerleg.r": [Vector3.RIGHT, 66.0],
		"foot.l": [Vector3.RIGHT, -26.0], "foot.r": [Vector3.RIGHT, -26.0],
		"spine": [Vector3.RIGHT, 14.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -14.0],
	},
	"drop": 0.15,
}
const LEG_SWING := {
	"keep": {"upperleg.l": 0.84, "upperleg.r": 0.84, "lowerleg.l": 0.86, "lowerleg.r": 0.86},
	"crouched": {"upperleg.l": 0.5, "upperleg.r": 0.5, "lowerleg.l": 0.65, "lowerleg.r": 0.65},
}

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(PALETTE["skin"])
	var panels: bool = KR.CoatPanels.ensure_bones(sk)    # (before the first K.put makes the skin)
	var m := material(skin, false)
	match slot:
		"head":
			H.add(sk, role, {"skin": skin_hex} if skin_hex != "" else {})
		"upper":
			K.put(sk, "NG_Body", _body_mesh(), m)
			K.put(sk, "NG_Jacket", _jacket_mesh(), m)
			K.put(sk, "NG_Fleece", _fleece_mesh(), m)
			GK.put_paneled(sk, "NG_Skirt", _skirt_mesh(), material(skin, true), panels)
			K.put(sk, "NG_Cup", CUP.mesh(P_CUP, P_LID), m)
			var steam := K.put(sk, "NG_Steam", CUP.steam_mesh(), CUP.steam_material())
			steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			steam.extra_cull_margin = 0.3
			var swing: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			swing.name = "RobeStride"
			swing.keep = LEG_SWING["keep"]
			swing.crouched = LEG_SWING["crouched"]
			sk.add_child(swing)
			sk.add_child(CUP.hold())
		"lower":
			K.put(sk, "NG_Legs", _legs_mesh(), m)


static func hull() -> PackedVector3Array:
	return H.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return load("res://scripts/tall/night_guardian_halo.gd").crown(hull_pts)


static func wings(skin := "") -> Node3D:
	return load("res://scripts/tall/night_guardian_wings.gd").wings(skin)


# ================================================================ small tools

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _smaxf(a: float, b: float, k: float) -> float:
	return 0.5 * (a + b + sqrt((a - b) * (a - b) + k * k))


# The torso angle (M.torso_point's a) of a point near the torso, and the surface's way out there.
static func _surf_a(p: Vector3) -> float:
	var y := clampf(p.y, M.CROTCH_Y, M.TOP_Y)
	return atan2((p.z - K.curve(M._col(M.TORSO, 3), y)) / K.curve(M._col(M.TORSO, 2), y), p.x / K.curve(M._col(M.TORSO, 1), y))


static func _surf_n(p: Vector3) -> Vector3:
	return M.torso_normal(clampf(p.y, 1.0, 1.94), _surf_a(p), 1.0)


# The fleece's lumps (-1..1) at a point: soft, a couple of centimetres across.
static func _lump(p: Vector3) -> float:
	var a := K.noise2(p.x * 34.0 + p.z * 21.0 + 7.0, p.y * 36.0 - p.z * 17.0 + 3.0)
	var c := K.noise2(p.z * 60.0 - p.y * 23.0 + 11.0, p.x * 61.0 + p.y * 31.0 + 5.0)
	return (a * 0.65 + c * 0.35) * 2.0 - 1.0


# ================================================================ the jacket's shape

const WAIST := 1.34
const BELT_Y := 1.36
const NECK_TOP := 1.893

# His left front's edge (x at each height; his right front's is its mirror): from beside his neck down across his middle.
# They cross at about y 1.5: under that the left laps over the right.
const EDGE := [[0.7, -0.062], [1.1, -0.054], [1.3, -0.046], [1.36, -0.041], [1.44, -0.02], [1.5, 0.002], [1.58, 0.029], [1.66, 0.05],
		[1.74, 0.067], [1.82, 0.08], [1.9, 0.09]]


static func edge_x(y: float) -> float:
	return K.curve(EDGE, y)


# The jacket's own edge: drawn back under the collar, well inside it round his neck.
static func cloth_x(y: float) -> float:
	return edge_x(y) + 0.03 * smoothstep(1.56, 1.8, y)


const FILL_F := [[1.3, 0.004], [1.36, 0.004], [1.42, 0.02], [1.5, 0.02], [1.58, 0.016], [1.66, 0.01], [1.74, 0.008], [1.82, 0.005], [1.9, 0.0]]
const FILL_B := [[1.3, 0.003], [1.36, 0.003], [1.42, 0.021], [1.52, 0.017], [1.62, 0.01], [1.74, 0.006], [1.9, 0.0]]
const FILL_S := [[1.3, 0.003], [1.36, 0.003], [1.42, 0.024], [1.52, 0.022], [1.62, 0.014], [1.74, 0.004], [1.9, 0.0]]


# How far the jacket stands off him at (y, a) and how far out of a fold that is: it hangs from his chest and shoulder
# blades and blouses over the belt, gathered into it in soft pleats, with long drags up from it toward the armpits.
static func jacket_d(y: float, a: float) -> Vector2:
	var s := sin(a)
	var fr := smoothstep(0.1, 0.8, s)
	var bk := smoothstep(0.1, 0.8, -s)
	var d := 0.0135 + K.curve(FILL_F, y) * fr + K.curve(FILL_B, y) * bk + K.curve(FILL_S, y) * (1.0 - fr - bk)
	var low := smoothstep(1.66, 1.43, y) * smoothstep(1.35, 1.4, y)
	var w := 0.5 + 0.5 * sin(a * 11.0 + 1.6 * sin(a * 3.0 + 0.7) + (y - 1.4) * 9.0 * signf(cos(a)))
	var drag := smoothstep(1.46, 1.58, y) * smoothstep(1.78, 1.64, y) * smoothstep(0.35, 0.8, absf(cos(a)))
	var w2 := 0.5 + 0.5 * sin((y * 0.8 + a * signf(cos(a)) * 0.13) * 62.0 + 2.0 * s)
	d += 0.016 * low * (w - 0.5) + 0.0105 * drag * (w2 - 0.5)
	return Vector2(d, lerpf(1.0, w, low * 0.8) * lerpf(1.0, w2, drag * 0.6))


static func jacket_pt(y: float, a: float, extra := 0.0) -> Vector3:
	return M.torso_out(y, a, jacket_d(y, a).x + extra - M._root_dip(y, a) * 2.5, 1.0)


# The left front laid over the right: how far it is lifted at (y, x) in front.
static func _lap(y: float) -> float:
	return 0.009 * smoothstep(1.6, 1.5, y)


# ================================================================ his skin: throat and chest in the V, wrists, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 1), P_SKIN)
	M.use_bones()
	M.torso(b, 44, 0.0, 0.0, 1.42)
	for side: float in [-1.0, 1.0]:
		b.group()
		M.arm_tube(b, side, 0.8, 0.985, 0.0, 18, false)
		b.group()
		if side < 0.0:
			M.hand(b, side)
		else:
			CUP.fist(b)
	_cache["body"] = M.true_normals(b, b.commit())
	M.use_bones(0.0)
	return _cache["body"]


# ================================================================ the jacket: body and sleeves (and trousers over his hips)

static func _jacket_ys() -> Array:
	var out := []
	var y := WAIST
	while y < NECK_TOP - 0.004:
		out.append(y)
		y += lerpf(0.021, 0.009, maxf(g(y - 1.9, 0.05), 0.6 * g(y - 1.41, 0.03)))
	out.append(NECK_TOP)
	return out


static func _jacket_mesh() -> ArrayMesh:
	if _cache.has("jacket"):
		return _cache["jacket"]
	var b := K.Bag.new()
	b.use(M.rule())
	# the trousers over his hips, up inside the jacket
	b.paint(Color(1, 1, 1, 0.5), P_CLOTH)
	M.torso(b, 24, 1.0, 0.0065, M.CROTCH_Y, 1.35)
	b.group()
	var cols := 46
	var ids := []
	for y: float in _jacket_ys():
		var ex := cloth_x(y)
		var a0 := M.front_a(y, ex)
		# (his right front's edge, the long way round: drawn in under its lapel, so no cloth shows beside it at the V)
		var in_v := smoothstep(1.4, 1.46, y) * smoothstep(1.66, 1.56, y)
		var a1 := M.front_a(y, -ex - 0.01 * in_v) - TAU
		var row := []
		for j in cols + 1:
			var a := lerpf(a0, a1, float(j) / cols)
			var dd := jacket_d(y, a)
			# the left front rides over the right where they lap
			var x := M.torso_point(y, a, 1.0).x
			var ext := 0.0
			if j < cols / 4:
				ext = _lap(y) * smoothstep(0.13, 0.06, x)
			elif j > cols * 3 / 4 and x > ex - 0.03:
				ext = -0.004 * smoothstep(1.56, 1.5, y)
			if j > cols * 3 / 4:
				# (and sunk under the lapel, which is thin there)
				ext = minf(ext, -0.012 * in_v * smoothstep(-ex - 0.085, -ex - 0.045, x))
			b.paint(Color(dd.y, 1, 1, 1), P_CLOTH)
			row.append(b.add(jacket_pt(y, a, ext), Vector2(float(j) / cols, y)))
		ids.append(row)
	for i in ids.size() - 1:
		for j in cols:
			var o := _surf_n((b.v[ids[i][j]] + b.v[ids[i + 1][j + 1]]) * 0.5)
			b.tri(ids[i][j], ids[i][j + 1], ids[i + 1][j + 1], o)
			b.tri(ids[i][j], ids[i + 1][j + 1], ids[i + 1][j], o)
	for side: float in [-1.0, 1.0]:
		_sleeve(b, side)
	_cache["jacket"] = b.commit()
	return _cache["jacket"]


const SLEEVE_END := 0.9


# The sleeve at x, phi (0 its top at rest, PI / 2 its front): out of the jacket at its root, then a wide soft tube round
# his arm, wider toward the cuff, crumpled inside the elbow and stacked over the cuff. Returns [point, fold].
static func _sleeve_pt(side: float, x: float, phi: float) -> Array:
	var s := clampf((x - M.ARM_X0) / (M.ARM_JOIN - M.ARM_X0), 0.0, 1.0)
	var f: Array = M._foot(phi)
	var fy := float(f[4].x)
	var fa := float(f[4].y)
	var at_foot := jacket_d(fy, fa).x - M._root_dip(fy, fa) * 2.5
	var p := M.arm_point(side, x, phi, lerpf(at_foot, 0.016, smoothstep(0.0, 1.0, s)))
	var fold := 1.0
	var k := smoothstep(0.24, 0.4, x)
	if k > 0.0:
		var c := M.arm_center(side, x)
		var v := p - c
		v.x = 0.0
		var r0 := v.length()
		var dir := v / maxf(r0, 1e-6)
		var want := lerpf(0.0975, 0.08, smoothstep(0.34, 0.62, x)) + 0.007 * smoothstep(0.62, 0.86, x)
		var least := (M.arm_point(side, x, phi, 0.0) - c).length() + 0.0085
		var r := _smaxf(want, least, 0.006)
		# crumpled in the crook of the elbow, fanning out from it; long lazy folds between; stacked over the cuff
		var crook := smoothstep(-0.35, 0.7, sin(phi))
		var e := x - M.ELBOW_X
		var w1 := 0.5 + 0.5 * sin(e / 0.043 * TAU + 1.3 * cos(phi) * signf(e))
		var z1 := g(e, 0.085) * (0.3 + 0.7 * crook)
		var w2 := 0.5 + 0.5 * sin(x / 0.05 * TAU + 1.7 * sin(phi + 0.6) + side)
		var z2 := g(x - 0.835, 0.05)
		var w3 := 0.5 + 0.5 * sin(phi * 2.0 + x * 26.0 + side * 0.8)
		var z3 := smoothstep(0.32, 0.4, x) * (1.0 - z1) * (1.0 - z2)
		r += 0.018 * z1 * (w1 - 0.4) + 0.0145 * z2 * (w2 - 0.4) + 0.0095 * z3 * (w3 - 0.5)
		fold = lerpf(1.0, w1, z1 * 0.9) * lerpf(1.0, w2, z2 * 0.9) * lerpf(1.0, w3, z3 * 0.6)
		p = p.lerp(c + dir * r, k)
	return [p, fold]


static func _sleeve_xs() -> Array:
	var out := []
	var x := M.ARM_X0
	while x < SLEEVE_END - 0.004:
		out.append(x)
		var step := lerpf(0.021, 0.0055, g(x - M.ARM_X0, 0.025))
		step = minf(step, lerpf(0.021, 0.0095, maxf(g(x - M.ELBOW_X, 0.09), g(x - 0.84, 0.05))))
		x += step
	out.append(SLEEVE_END)
	return out


static func _sleeve(b, side: float) -> void:
	b.group()
	var n := 18
	var xs := _sleeve_xs()
	var ids := []
	for x: float in xs:
		var row := []
		for j in n:
			var q := _sleeve_pt(side, x, TAU * j / n)
			b.paint(Color(q[1], 1, 1, 0.6), P_CLOTH)
			row.append(b.add(q[0], Vector2(float(j) / n, x)))
		ids.append(row)
	for i in xs.size() - 1:
		var c := (M.arm_center(side, xs[i]) + M.arm_center(side, xs[i + 1])) * 0.5
		for j in n:
			var j2 := (j + 1) % n
			var o: Vector3 = (b.v[ids[i][j]] + b.v[ids[i + 1][j2]]) * 0.5 - c
			b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
			b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)


# ================================================================ the fleece: shawl collar and cuffs

# The collar's inner edge A, outer edge B and thickness down his LEFT side, from the back of his neck (first) to under
# the belt. down his front both lie on the jacket (its left front's edge); round his neck they stand off it.
static func _collar_ctl() -> Array:
	var out := [
		[Vector3(0.0, 1.982, -0.118), Vector3(0.0, 1.846, -0.156), 0.024],
		[Vector3(0.08, 1.979, -0.086), Vector3(0.112, 1.858, -0.127), 0.024],
		[Vector3(0.11, 1.965, -0.008), Vector3(0.176, 1.912, -0.02), 0.023],
		[Vector3(0.097, 1.932, 0.064), Vector3(0.166, 1.872, 0.083), 0.022],
	]
	for r: Array in [[1.83, 0.077], [1.74, 0.075], [1.65, 0.07], [1.56, 0.064], [1.48, 0.059], [1.41, 0.053], [1.35, 0.047]]:
		var y: float = r[0]
		var x := edge_x(y)
		var lap := _lap(y)
		var y2 := y - 0.022
		out.append([jacket_pt(y, M.front_a(y, x - 0.006), lap), jacket_pt(y2, M.front_a(y2, x + float(r[1])), lap * 0.6), lerpf(0.0125, 0.0205,
				smoothstep(1.36, 1.48, y))])
	return out


static func _collar_w(p: Vector3) -> Dictionary:
	# (round his neck it rides the chest: the neck turns inside it)
	var w := M.body_weights(p)
	if w.has("head"):
		w["chest"] = float(w.get("chest", 0.0)) + float(w["head"])
		w.erase("head")
	return w


static func _collar(b, side: float) -> void:
	var ctl := _collar_ctl()
	var A := []
	var B := []
	var T := []
	for r: Array in ctl:
		A.append(r[0])
		B.append(r[1])
		T.append(Vector3(r[2], 0, 0))
	var n := 44
	A = K.spline(A, n)
	B = K.spline(B, n)
	T = K.spline(T, n)
	var sec := 13
	b.group()
	var ids := []
	var mids := []
	for i in n:
		var a: Vector3 = A[i]
		var c: Vector3 = B[i]
		var along: Vector3 = ((A[mini(i + 1, n - 1)] as Vector3) - (A[maxi(i - 1, 0)] as Vector3) \
				+ (B[mini(i + 1, n - 1)] as Vector3) - (B[maxi(i - 1, 0)] as Vector3)).normalized()
		var nn := (c - a).cross(along).normalized()
		var from_neck := (a + c) * 0.5 - Vector3(0, 1.6, 0.0)
		if nn.dot(Vector3(from_neck.x, 0.05, from_neck.z)) < 0.0:
			nn = -nn
		if i == 0:
			nn = Vector3(0, 0.28, -0.96)
		var th: float = (T[i] as Vector3).x
		var down := 0.0
		if side < 0.0:
			# his right front's lies under the left's, thinner there
			var under := smoothstep(1.6, 1.5, a.y)
			th = lerpf(th, 0.0085, under)
			down = -_lap(a.y) - 0.003 * under
		var row := []
		mids.append(((a + c) * 0.5 + nn * (down + th * 0.3)) * Vector3(side, 1, 1))
		for j in sec:
			var q := TAU * float(j) / sec
			var u := 0.5 - 0.5 * cos(q)
			var h := sin(q)
			var hh := th * pow(h, 0.62) if h > 0.0 else -0.0045 * absf(h)
			var p := a.lerp(c, u) + nn * (hh + down)
			if h > -0.05:
				p += nn * 0.0062 * _lump(p * Vector3(side, 1, 1)) + (c - a).normalized() * signf(u - 0.5) * 0.0062 * _lump(p * 1.7) * absf(cos(q))
			b.paint(Color(smoothstep(-0.1, 0.75, h), 1, 1, 1), P_FLEECE)
			row.append(b.add(p * Vector3(side, 1, 1)))
		ids.append(row)
	for i in n - 1:
		for j in sec:
			var j2 := (j + 1) % sec
			var o: Vector3 = (b.v[ids[i][j]] + b.v[ids[i + 1][j2]]) * 0.5 - ((mids[i] as Vector3) + (mids[i + 1] as Vector3)) * 0.5
			b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
			b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)


# A fat fleece ring from rows of [along, out, in-a-crease shade]: pt(along, angle, out) -> a point.
static func _roll(b, prof: Array, n: int, pt: Callable, centre: Callable) -> void:
	b.group()
	var ids := []
	for r: Array in prof:
		var row := []
		for j in n:
			var a := TAU * j / n
			var p: Vector3 = pt.call(float(r[0]), a, float(r[1]))
			var c: Vector3 = centre.call(float(r[0]))
			if float(r[2]) > 0.4:
				p += (p - c).normalized() * 0.0062 * _lump(p)
			b.paint(Color(r[2], 1, 1, 1), P_FLEECE)
			row.append(b.add(p))
		ids.append(row)
	# (the middle of the roll's own section: what "out" is measured from)
	for i in prof.size() - 1:
		var al := 0.0
		var ou := 0.0
		for r: Array in prof:
			al += float(r[0]) / prof.size()
			ou += float(r[1]) / prof.size()
		for j in n:
			var j2 := (j + 1) % n
			var core: Vector3 = pt.call(al, TAU * (j + 0.5) / n, ou)
			var o: Vector3 = (b.v[ids[i][j]] + b.v[ids[i + 1][j2]]) * 0.5 - core
			b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
			b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)


# A rolled band's section between l0 and l1 (along), standing `t` off a surface, its far end turned in by `inn`.
static func _band_prof(l0: float, l1: float, t: float, inn: float) -> Array:
	var out := [[l0 + (l1 - l0) * 0.05, -0.02, 0.1]]
	for i in 8:
		var q := PI * i / 7.0
		out.append([lerpf(l0, l1, 0.5 - 0.5 * cos(q)), t * pow(maxf(sin(q), 0.0), 0.5) * (1.0 if i < 7 else 0.0), 0.45 + 0.55 * sin(q)])
	out.append([l1 - signf(l1 - l0) * 0.006, -inn * 0.6, 0.35])
	out.append([lerpf(l1, l0, 0.45), -inn, 0.05])
	return out


static func _fleece_mesh() -> ArrayMesh:
	if _cache.has("fleece"):
		return _cache["fleece"]
	var b := K.Bag.new()
	b.use(_collar_w)
	_collar(b, 1.0)
	_collar(b, -1.0)
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		# the cuff: turned back over the sleeve's end, on the forearm alone (the wrist bends inside it)
		b.use(["lowerarm.l" if side > 0.0 else "lowerarm.r"])
		var sd := side
		_roll(b, _band_prof(0.812, 0.918, 0.023, 0.034), 24, func(x: float, a: float, d: float) -> Vector3:
			var c := M.arm_center(sd, x)
			return c + Vector3(0, cos(a), sin(a)) * (0.089 + 0.006 * smoothstep(0.82, 0.92, x) + d),
			func(x: float) -> Vector3: return M.arm_center(sd, x))
	b.use(M.rule())
	_breast_patch(b)
	_cache["fleece"] = b.commit()
	return _cache["fleece"]


# The white patch on his breast, a crescent moon stitched on it.
static func _breast_patch(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), P_PATCH)
	var rows := []
	var uvs := []
	for i in 7:
		var row := []
		var u := []
		for j in 7:
			var q := Vector2(j / 3.0 - 1.0, i / 3.0 - 1.0)
			# (a square with round corners)
			var l := maxf(absf(q.x), absf(q.y))
			var qq := q * lerpf(1.0, l / maxf(q.length(), 1e-4), 0.35 * l * l) if l > 0.0 else q
			var y := 1.655 + qq.y * 0.034
			var x := 0.152 + qq.x * 0.033
			row.append(jacket_pt(y, M.front_a(y, x), 0.0052 if l < 0.99 else -0.001))
			u.append(q)
		rows.append(row)
		uvs.append(u)
	b.grid(rows, func(p: Vector3) -> Vector3: return _surf_n(p), false, uvs)


# ================================================================ below the belt: skirt, belt, knot, pockets

const SKIRT_TOP := 1.362
const HEM_Y := 0.76
const SKIRT := [[0.7, 0.3, 0.213, -0.004], [0.85, 0.288, 0.207, -0.004], [0.98, 0.274, 0.198, -0.006], [1.08, 0.262, 0.189, -0.008],
		[1.17, 0.247, 0.17, -0.006], [1.26, 0.224, 0.149, -0.002], [1.32, 0.207, 0.135, 0.002], [1.362, 0.2, 0.128, 0.005]]


static func _skirt_col(k: int) -> Array:
	var key := "skirt_col_%d" % k
	if not _cache.has(key):
		_cache[key] = SKIRT.map(func(r): return [r[0], r[k]])
	return _cache[key]


# A point on the skirt at (y, a) and how far out of a fold it is (z): gathered under the belt, soft flutes to the hem.
static func _skirt_f(a: float, y: float) -> float:
	return 0.5 + 0.5 * sin(a * 9.0 + 1.1 + 0.9 * sin(a * 2.0 + 0.5) + (y - 1.0) * 1.2)


static func _skirt_pt(y: float, a: float, extra := 0.0) -> Vector3:
	var hw := K.curve(_skirt_col(1), y)
	var hd := K.curve(_skirt_col(2), y)
	var zc := K.curve(_skirt_col(3), y)
	var c := cos(a)
	var s := sin(a)
	var p := Vector3(signf(c) * pow(absf(c), 0.85) * hw, y, signf(s) * pow(absf(s), 0.85) * hd)
	var deep := 0.01 * smoothstep(1.36, 1.3, y) + 0.015 * smoothstep(1.15, 0.8, y)
	var o := Vector3(p.x, 0, p.z).normalized() * ((_skirt_f(a, y) - 0.5) * deep + extra)
	return Vector3(p.x, y, p.z + zc) + o


# The angle on the skirt's front where x is `x`.
static func _skirt_a(y: float, x: float) -> float:
	var lo := 0.0
	var hi := PI
	for i in 18:
		var mid := (lo + hi) * 0.5
		if _skirt_pt(y, mid).x > x:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


static func _skirt_rule() -> Callable:
	return GK.panel_rule(M.rule(), 1.32, 1.04, 0.6, false, 0.3, 0.95, false)


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(_skirt_rule())
	var cols := 54
	var nr := 16
	var ids := []
	var out := func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z)
	b.group()
	for i in nr + 3:
		var y := lerpf(SKIRT_TOP, HEM_Y, minf(float(i) / nr, 1.0))
		var inn := 0.0
		if i > nr:
			y = HEM_Y + [0.0, 0.03][i - nr - 1]        # (the hem turned in)
			inn = [-0.005, -0.006][i - nr - 1]
		var ex := edge_x(y)
		var a0 := _skirt_a(y, ex)
		var a1 := _skirt_a(y, ex + 0.05) - TAU          # (his right front runs on under the left)
		var row := []
		for j in cols + 1:
			var a := lerpf(a0, a1, float(j) / cols)
			var x := _skirt_pt(y, a).x
			var ext := inn
			if j < cols / 4:
				ext += 0.006 * smoothstep(0.12, 0.04, x)
			elif j > cols * 3 / 4:
				ext -= 0.004 * smoothstep(ex - 0.03, ex + 0.005, x)
			b.paint(Color(lerpf(1.0, _skirt_f(a, y), 0.75) if i <= nr else 0.3, 1, 1, 0.8), P_CLOTH)
			row.append(b.add(_skirt_pt(y, a, ext), Vector2(float(j) / cols, y)))
		ids.append(row)
	for i in ids.size() - 1:
		for j in cols:
			var o: Vector3 = out.call((b.v[ids[i][j]] + b.v[ids[i + 1][j + 1]]) * 0.5)
			if i == nr:
				o = Vector3.DOWN
			elif i > nr:
				o = -o
			b.tri(ids[i][j], ids[i][j + 1], ids[i + 1][j + 1], o)
			b.tri(ids[i][j], ids[i + 1][j + 1], ids[i + 1][j], o)
	# ---- the fleece edge down the lapped front, from the belt to the hem
	b.group()
	var n := 26
	var sec := 11
	var rows := []
	for i in n:
		var t := float(i) / (n - 1)
		var y := lerpf(SKIRT_TOP - 0.004, HEM_Y - 0.007, t)
		var yy := maxf(y, HEM_Y - 0.002)
		var x := edge_x(yy)
		var th := 0.0135 * sqrt(minf((1.0 - t) * 14.0, 1.0)) * smoothstep(0.0, 0.1, t + 0.05)
		var row := []
		for j in sec:
			var q := TAU * j / sec
			var u := 0.5 - 0.5 * cos(q)
			var h := sin(q)
			var a := _skirt_a(yy, x - 0.005 + 0.05 * u)
			var p := _skirt_pt(yy, a, 0.006 + (th * pow(h, 0.62) if h > 0.0 else 0.002 * h))
			p.y = y
			if h > 0.05:
				p += Vector3(0.002 * _lump(p * 1.6), 0, 0.0034 * _lump(p))
			b.paint(Color(smoothstep(-0.1, 0.75, h), 1, 1, 1), P_FLEECE)
			row.append(b.add(p))
		rows.append(row)
	for i in n - 1:
		var core := Vector3.ZERO
		for j in sec:
			core += (b.v[rows[i][j]] + b.v[rows[i + 1][j]]) * 0.5 / sec
		for j in sec:
			var j2 := (j + 1) % sec
			var o: Vector3 = (b.v[rows[i][j]] + b.v[rows[i + 1][j2]]) * 0.5 - core
			b.tri(rows[i][j], rows[i][j2], rows[i + 1][j2], o)
			b.tri(rows[i][j], rows[i + 1][j2], rows[i + 1][j], o)
	for side: float in [-1.0, 1.0]:
		_pocket(b, side)
	_belt(b)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# A patch pocket: cloth standing a little off the skirt, sagging open at the top under a fleece band.
static func _pocket(b, side: float) -> void:
	var y0 := 0.905
	var y1 := 1.105
	var c := 0.84          # (round from his front)
	var hw := 0.3
	b.group()
	var rows := []
	for i in 9:
		var v := float(i) / 8.0
		var row := []
		for j in 11:
			var u := float(j) / 5.0 - 1.0
			var cn := maxf(absf(u), 0.0)
			# (round lower corners)
			var yy := lerpf(y0, y1, v) + 0.02 * pow(cn, 5.0) * (1.0 - v) * (1.0 - v)
			var a := PI * 0.5 - side * (c + hw * u)
			var rim := smoothstep(0.0, 0.18, minf(1.0 - cn, v))
			var d := 0.0015 + 0.0075 * rim + 0.007 * smoothstep(0.55, 1.0, v) * (1.0 - u * u)
			if i == 0 or j == 0 or j == 10:
				d = -0.003
			b.paint(Color(0.55 + 0.45 * rim, 1, 1, 0.7), P_CLOTH)
			row.append(b.add(_skirt_pt(yy, a, d), Vector2(u * 0.5 + 0.5, v)))
		rows.append(row)
	for i in 8:
		for j in 10:
			var o: Vector3 = b.v[rows[i][j]] * Vector3(1, 0, 1)
			b.tri(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], o)
			b.tri(rows[i][j], rows[i + 1][j + 1], rows[i + 1][j], o)
	# the fleece band along its mouth
	b.group()
	var path := []
	for j in 15:
		var u := float(j) / 7.0 - 1.0
		path.append(_skirt_pt(y1 - 0.006, PI * 0.5 - side * (c + (hw + 0.012) * u), 0.0065 + 0.0055 * (1.0 - u * u)))
	b.paint(Color(0.9, 1, 1, 1), P_FLEECE)
	var from: int = b.v.size()
	b.sweep(path, Vector3.UP, 9, func(i: int, j: int) -> Vector2:
		var q := TAU * j / 9.0
		var e := sqrt(maxf(1.0 - pow(absf(i / 7.0 - 1.0), 6.0), 0.12))
		return Vector2(cos(q) * 0.0085 * e, sin(q) * 0.0165 * e))
	for i in range(from, b.v.size()):
		var p: Vector3 = b.v[i]
		b.v[i] = p + (p * Vector3(1, 0, 1)).normalized() * 0.003 * _lump(p) + Vector3(0, 0.0022 * _lump(p * 1.5), 0)


static func _belt_pt(y: float, a: float, d: float) -> Vector3:
	var fr := smoothstep(0.55, 0.95, sin(a))
	return M.torso_out(y, a, 0.0215 + 0.0085 * fr + d + 0.0016 * sin(a * 13.0 + 2.0 * sin(a * 4.0)), 1.0)


# The belt: a wide soft sash pulled in round the waist, knotted a little to his left, one floppy loop, two ends hanging.
static func _belt(b) -> void:
	b.use(M.rule())
	b.group()
	var prof := [[1.33, -0.012], [1.328, 0.004], [1.336, 0.0095], [1.36, 0.0115], [1.384, 0.0095], [1.392, 0.004], [1.39, -0.012]]
	var segs := 52
	var rows := []
	var uvs := []
	for r: Array in prof:
		var row := []
		var u := []
		for j in segs + 1:
			var a := TAU * j / segs
			row.append(_belt_pt(float(r[0]) - 0.005 * sin(a), a, r[1]))
			u.append(Vector2(float(j) / segs * 1.1, (float(r[0]) - 1.33) / 0.06))
		rows.append(row)
		uvs.append(u)
	b.paint(Color(1, 1, 1, 1), P_BELT)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, (p.y - 1.36) * 4.0, p.z), false, uvs)
	var kx := 0.012
	var kc := _belt_pt(1.352, M.front_a(1.352, kx), 0.016)
	b.use(_skirt_rule())
	# the ends, hanging over the fleece edge: soft flat straps, a fleece tip on each
	for e: Array in [[0.0, -0.028, -0.052, 0.86, 0.018], [0.02, 0.05, 0.062, 0.93, 0.024]]:
		var pts := [kc + Vector3(float(e[0]) * 0.5, -0.008, 0.002)]
		for i in 6:
			var t := float(i + 1) / 6.0
			var y := lerpf(1.33, float(e[3]), t)
			var x := lerpf(lerpf(kx, float(e[1]), minf(t * 2.0, 1.0)), float(e[2]), maxf(t * 2.0 - 1.0, 0.0)) + 0.004 * sin(t * 7.0)
			pts.append(_skirt_pt(y, _skirt_a(y, x), float(e[4]) + 0.012 * g(t, 0.25)))
		var path := K.spline(pts, 20)
		b.group()
		b.paint(Color(0.95, 1, 1, 1), P_BELT)
		_strap(b, path, 0.0215, 0.0058)
		var tip: Vector3 = path[19]
		b.group()
		b.paint(Color(0.95, 1, 1, 1), P_FLEECE)
		b.blob(tip + Vector3(0, -0.012, 0), 8, 14, func(d: Vector3) -> Vector3:
			var p := Vector3(d.x * 0.025, d.y * 0.024, d.z * 0.0125)
			return p * (1.0 + 0.16 * _lump(tip + p)))
	# the loop, flopping down to his left
	b.group()
	b.paint(Color(0.9, 1, 1, 1), P_BELT)
	var lp := K.spline([kc + Vector3(0.006, 0.004, 0.004), kc + Vector3(0.044, 0.018, 0.015), kc + Vector3(0.094, -0.002, 0.012), kc + Vector3(0.106, -0.046, 0.01),
			kc + Vector3(0.07, -0.058, 0.014), kc + Vector3(0.03, -0.028, 0.014), kc + Vector3(0.004, -0.006, 0.004)], 22)
	_strap(b, lp, 0.0056, 0.0195)
	# the knot over it all: a soft fist of cloth with a fold across
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_BELT)
	b.blob(kc + Vector3(0, 0, 0.007), 10, 16, func(d: Vector3) -> Vector3:
		var k := 1.0 - 0.13 * g(d.y - 0.35 * d.x, 0.16)
		return Vector3(d.x * 0.028, d.y * 0.0315, d.z * 0.021) * k)


# A flat soft strap along a path: half width w (across the path, in his front's plane), half thickness t.
static func _strap(b, path: Array, w: float, t: float) -> void:
	var rows := []
	for i in path.size():
		var f: Vector3 = ((path[mini(i + 1, path.size() - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var fwd := (Vector3(0, 0, 1) - f * f.z).normalized()
		var sd := f.cross(fwd).normalized()
		var row := []
		for j in 10:
			var q := TAU * j / 10.0
			var c := cos(q)
			var s := sin(q)
			row.append((path[i] as Vector3) + sd * signf(c) * pow(absf(c), 0.7) * w + fwd * signf(s) * pow(absf(s), 0.7) * t)
		rows.append(row)
	b.tube(rows, true)


# ================================================================ trousers and feet

const HEM := 0.205


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	var skins := []
	for side: float in [-1.0, 1.0]:
		b.use(M.rule())
		b.group()
		b.paint(Color(1, 1, 1, 0.5), P_CLOTH)
		var from: int = b.v.size()
		GK.trouser_leg(b, M, side, M.LEG_TOP, {"ease_top": 0.006, "ease_knee": 0.026, "hang": 0.087, "taper": 1.02, "hem": HEM, "stack": 0.0135,
				"knee": 0.009, "phase": 0.9, "fold_h": 0.17}, 20)
		# (the folds' shade, from how far each point stands out against its ring's mean)
		for i in range(from, b.v.size()):
			var p: Vector3 = b.v[i]
			var y := p.y
			var ph := 0.9 + side * 0.7
			var c := M.leg_center(side, y)
			var a := atan2((p.x - c.x) * side, p.z - c.z)
			var top := HEM + 0.015
			var z := smoothstep(top + 0.15, top + 0.03, y)
			var wave := 0.5 + 0.5 * sin((y - top) / 0.034 * TAU + 1.1 * sin(2.0 * a + ph) + 0.6 * sin(a * 3.0 - ph))
			b.col[i] = Color(lerpf(1.0, wave, z * 0.8), 1, 1, 0.5)
		# the fleece hem, turned up over the leg's end, on the shin
		b.use(["lowerleg.l" if side > 0.0 else "lowerleg.r"])
		var sd := side
		_roll(b, _band_prof(0.262, 0.146, 0.021, 0.036), 24, func(y: float, a: float, d: float) -> Vector3:
			var c := M.leg_center(sd, y)
			return c + Vector3(sin(a) * sd, 0, cos(a)) * (0.0925 + d),
			func(y: float) -> Vector3: return M.leg_center(sd, y))
		b.use(M.rule())
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		skins.append(b.v.size())
		_foot(b, side)
		skins.append(b.v.size())
	_cache["legs"] = _soft_ankles(b, b.commit(), skins)
	return _cache["legs"]


# The ankle and the foot are two forms: round where they meet they share their neighbours' normals, so no step shows.
static func _soft_ankles(b, m: ArrayMesh, skins: Array) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var out := nr.duplicate()
	for s in 2:
		var near := []
		for i in range(skins[s * 2], skins[s * 2 + 1]):
			var p: Vector3 = b.v[i]
			if p.y > 0.055 and p.y < 0.19 and p.z < 0.06:
				near.append(i)
		for i: int in near:
			var p: Vector3 = b.v[i]
			var k := smoothstep(0.06, 0.09, p.y) * smoothstep(0.185, 0.145, p.y) * smoothstep(0.06, 0.04, p.z)
			var sum := Vector3.ZERO
			for j: int in near:
				var d := p.distance_to(b.v[j])
				if d < 0.036:
					sum += nr[j] * (1.0 - d / 0.036)
			if sum.length_squared() > 1e-8:
				out[i] = nr[i].lerp(sum.normalized(), k).normalized()
	arr[Mesh.ARRAY_NORMAL] = out
	var am := ArrayMesh.new()
	var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
	return am


# A bare foot: the shin and ankle down into it, a rounded heel, the arch raised on its inside, the instep running
# down to the ball, and five toes, each with its joint and nail.
# [z, half width, top height, inner lift of the sole]
const FOOT := [[-0.121, 0.008, 0.05, 0.02], [-0.117, 0.021, 0.066, 0.009], [-0.105, 0.033, 0.092, 0.003], [-0.085, 0.0395, 0.112, 0.0], [-0.055, 0.0415, 0.128, 0.0],
		[-0.02, 0.0415, 0.119, 0.005], [0.02, 0.0395, 0.094, 0.012], [0.06, 0.0425, 0.07, 0.011], [0.095, 0.047, 0.054, 0.003], [0.12, 0.048, 0.0445, 0.0],
		[0.142, 0.0465, 0.037, 0.0], [0.158, 0.043, 0.03, 0.002]]
# [across (+ toward his little toe), root z, length, radius]
const TOES := [[-0.0285, 0.136, 0.071, 0.0148], [-0.0065, 0.144, 0.058, 0.0105], [0.0085, 0.142, 0.051, 0.0099], [0.0225, 0.136, 0.044, 0.0094],
		[0.0355, 0.124, 0.039, 0.0092]]


static func _foot(b, side: float) -> void:
	var cx := M.HIP_X
	var place := func(across: float, y: float, z: float) -> Vector3:
		# (turned out a little about the heel)
		var q := Vector2(across, z + 0.06).rotated(-0.09)
		return Vector3((cx + q.x) * side, y, q.y - 0.06)
	# the ankle and shin, up inside the trouser leg
	var rings := []
	for y: float in [0.3, 0.25, 0.21, 0.18, 0.155, 0.13, 0.105, 0.085, 0.07]:
		var ring := []
		for j in 18:
			var a := TAU * j / 18.0
			var p := M.leg_point(side, maxf(y, 0.09), a, 0.001 + 0.006 * smoothstep(0.13, 0.08, y))
			p.y = y
			p.z += 0.03 * smoothstep(0.17, 0.095, y) * smoothstep(-0.1, 0.9, cos(a))
			# the ankle bones, inside (higher) and outside
			p.x += side * 0.0065 * g(a - PI * 0.5, 0.5) * g(y - 0.118, 0.018)
			p.x -= side * 0.006 * g(a - PI * 1.5, 0.5) * g(y - 0.13, 0.018)
			# the tendon down to the heel
			p.z -= 0.004 * g(a - PI, 0.45) * smoothstep(0.24, 0.16, y)
			# (spreading softly onto the foot)
			var out := Vector2(p.x - side * cx, p.z + 0.02).normalized() * (0.0015 * smoothstep(0.15, 0.12, y) - 0.0045 * smoothstep(0.105, 0.07, y))
			p.x += out.x
			p.z += out.y
			ring.append(p)
		rings.append(ring)
	b.tube(rings, false)
	b.group()
	var rows := []
	var zs := []
	for r: Array in FOOT:
		zs.append(Vector3(r[0], r[1], r[2]))
	var sm := K.spline(zs, 19)
	var n := 16
	for i in sm.size():
		var r: Vector3 = sm[i]
		var lift := K.curve(FOOT.map(func(q): return [q[0], q[3]]), clampf(r.x, -0.121, 0.158))
		var row := []
		for j in n:
			var a := TAU * j / n
			var c := cos(a)          # + his little toe's side
			var s := sin(a)
			var w := r.y * (1.0 if c > 0.0 else 1.03)
			var ax := signf(c) * pow(absf(c), 0.86) * w
			var bot := 0.003 + lift * smoothstep(0.3, -0.7, c)
			var y: float
			if s > 0.0:
				# (the instep's ridge toward the big toe)
				var ridge := 1.0 - 0.17 * (c + 0.3) * (c + 0.3) * smoothstep(-0.03, 0.08, r.x)
				y = lerpf(bot + 0.3 * (r.z - bot), r.z, pow(s, 0.9)) * ridge if s < 1.0 else r.z * ridge
			else:
				y = lerpf(bot + 0.3 * (r.z - bot), bot, pow(-s, 0.55))
			# (its shoulders rounded in under the ankle)
			ax *= 1.0 - 0.3 * smoothstep(0.2, 1.0, s) * smoothstep(0.05, 0.0, r.x) * smoothstep(-0.125, -0.09, r.x)
			row.append(place.call(ax, y, r.x))
		rows.append(row)
	b.tube(rows, true)
	for t: Array in TOES:
		var x0: float = t[0]
		var z0: float = t[1]
		var L: float = t[2]
		var r: float = t[3]
		var big := r > 0.012
		var fan := x0 * 0.16
		var path := K.spline([place.call(x0 * 0.96, r + 0.006, z0 - 0.018), place.call(x0, r + 0.0065, z0 + L * 0.3), place.call(x0 + fan * 0.5, r + (0.0045 if big else 0.0055), z0 + L * 0.62),
				place.call(x0 + fan, r + 0.0012, z0 + L - r * 0.4)], 9)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		b.round_tube(path, Vector3.UP, 8, func(q: float) -> float:
			# narrow behind the pad, a round pad, a round end
			var pad := 1.0 - 0.13 * g(q - 0.45, 0.16) + 0.05 * g(q - 0.78, 0.13)
			return r * pad * sqrt(maxf(1.0 - pow(smoothstep(0.76, 1.0, q), 2.4) * 0.93, 0.02)))
		var tip: Vector3 = path[7]
		b.group()
		b.paint(Color(1, 1, 1, 1), P_NAIL)
		b.blob(tip + Vector3(0, r * 0.7, -r * 0.12), 4, 8, func(d: Vector3) -> Vector3:
			var q := Vector3(signf(d.x) * pow(absf(d.x), 0.7) * r * 0.62, d.y * r * 0.2, signf(d.z) * pow(absf(d.z), 0.7) * r * 0.62)
			return q + Vector3(0, -q.x * q.x / r * 0.5 - maxf(q.z, 0.0) * 0.45, 0))


# ================================================================ the paint

static func material(skin: String, two_sided: bool) -> ShaderMaterial:
	# (a Color reaches a vec3 uniform darker: linear_to_srgb() undoes that, so the shader's pow 2.2 gets it as written; the
	# skin as every other body takes it, so a Wardrobe skin matches the head's)
	var params := {"skin_col": Color(skin)}
	for k in PALETTE:
		if k != "skin":
			params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()
	return K.material("night_guardian" + ("2" if two_sided else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + M.bone_code() + SHADER.replace("$CLOTH", GK.CLOTH), params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 blue_col; uniform vec3 blue_dark_col; uniform vec3 white_col; uniform vec3 white_dark_col;
uniform vec3 fleece_col; uniform vec3 fleece_dark_col; uniform vec3 belt_col;
uniform vec3 cup_col; uniform vec3 cup_dark_col; uniform vec3 lid_col; uniform vec3 hole_col;
uniform vec3 moon_col; uniform vec3 nail_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

// the stripes: PERIOD a blue and a white one together. By height on his body and legs; down his arm on the sleeves, in
// step with the body's when the arm hangs (the shoulder joint at x 0.254, y 1.821)
const float PERIOD = 0.132;
const float SEAM_X = 0.262;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
$CLOTH
// 1 in a blue stripe, 0 in a white one, at s along them
float stripe(float s) {
	float u = s / PERIOD;
	float fw = max(fwidth(u), 1e-5);
	float d = abs(fract(u) - 0.5) - 0.25;
	return mix(1.0 - smoothstep(-fw, fw, d), 0.5, smoothstep(0.35, 0.8, fw));
}

// the normal nudged by a height h (metres) painted on the surface
vec3 bump(vec3 n, vec3 v, float h) {
	vec3 dx = dFdx(v);
	vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, n);
	vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	vec3 gr = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	vec3 o = abs(det) * n - gr;
	return dot(o, o) > 1e-20 ? normalize(o) : n;
}

// sherpa: round little knots of wool (0 between them .. 1 on top), from the nearest of a jittered lattice
float knots(vec3 p) {
	vec3 i = floor(p - 0.5);
	float d = 4.0;
	for (int k = 0; k < 8; k++) {
		vec3 c = i + vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		vec3 j = vec3(h3(c), h3(c + 17.3), h3(c + 41.7)) * 0.56 + 0.22;
		vec3 v = c + j - p;
		d = min(d, dot(v, v));
	}
	return 1.0 - clamp(d * 1.7, 0.0, 1.0);
}

void fragment() {
	vec3 nv = normalize(NORMAL);
	if (!FRONT_FACING && part > 0.5) { nv = normalize(NORMAL); }
	vec3 c = vec3(1.0);
	float rough = 0.9;
	float spec = 0.2;
	float rim = 0.12;
	vec3 back = vec3(0.0);
	float a = vcol.a;
	float facing = clamp(dot(nv, VIEW), 0.0, 1.0);
	vec3 wn = (INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz;
	if (part < 0.5 || part > 6.5) {
		c = skin_col * (0.975 + 0.04 * n3(rp * 140.0)) * bone_ao_m(rp);
		rough = 0.5;
		spec = 0.45;
		back = skin_col * vec3(0.6, 0.36, 0.28) * 0.22;
		rim = 0.22;
		if (rp.y < 0.35) {
			// feet: warmer at the heel, the ball and the toes; a shade between the toes
			float warm = smoothstep(0.13, 0.19, rp.z) + smoothstep(-0.095, -0.12, rp.z) * smoothstep(0.09, 0.03, rp.y);
			c = mix(c, c * vec3(1.02, 0.84, 0.8), clamp(warm, 0.0, 1.0) * 0.55);
			c *= 1.0 - 0.2 * smoothstep(0.014, 0.004, rp.y);
		} else if (abs(rp.x) > 1.05) {
			c = mix(c, c * vec3(1.02, 0.86, 0.82), smoothstep(1.09, 1.17, abs(rp.x)) * 0.4);
		} else if (abs(rp.x) < 0.3) {
			// the V: the breastbone's shade, the collar's shadow over his skin
			c *= 1.0 - 0.06 * exp(-pow(abs(rp.x / 0.008), 2.0)) * smoothstep(1.86, 1.78, rp.y);
		}
		if (part > 6.5) {
			c = mix(c, nail_col, 0.55);
			rough = 0.3;
		}
	} else if (part < 1.5) {
		// (soft folds too small for the mesh, only where the cloth is pulled: diagonals fanning from the crook of the
		// elbow, across the waist down to the knot, and round the knee)
		float near = 1.0 - smoothstep(0.003, 0.012, length(fwidth(rp)));
		float sx = rp.x < 0.0 ? -1.0 : 1.0;
		float wob = 1.6 * n3(rp * 13.0);
		float fo = 0.0;
		if (a > 0.55 && a < 0.65) {
			float e = abs(rp.x) - 0.629;
			fo = exp(-pow(abs(e / 0.1), 2.0)) * sin(e * 105.0 + (rp.y - 1.82) * 62.0 * clamp(e / 0.035, -1.0, 1.0) + wob);
		} else if (a > 0.9) {
			fo = smoothstep(1.6, 1.42, rp.y) * sin(rp.y * 92.0 + sqrt(rp.x * rp.x + 0.0009) * 55.0 + wob);
		} else if (a < 0.55) {
			float e = rp.y - 0.614;
			fo = exp(-pow(abs(e / 0.1), 2.0)) * sin(e * 100.0 + (rp.x * sx - 0.12) * 60.0 * clamp(rp.z / 0.04, -1.0, 1.0) + wob);
		}
		nv = bump(nv, VERTEX, fo * 0.0013 * near);
		facing = clamp(dot(nv, VIEW), 0.0, 1.0);
		float ax = abs(rp.x);
		float s = rp.y;
		if (a > 0.55 && a < 0.65) {
			s = mix(rp.y, 2.0757 - ax, step(SEAM_X, ax));
		}
		float bl = stripe(s + 0.004);
		float w = gk_weave(rp, 1500.0);
		float soft = n3(rp * 22.0);
		vec3 cb = blue_col * (0.95 + 0.05 * w + 0.05 * soft);
		vec3 cw = white_col * (0.955 + 0.03 * w + 0.03 * soft);
		c = mix(cw, cb, bl);
		vec3 dk = mix(white_dark_col, blue_dark_col, bl);
		// the folds: shade in them, a little light on their crests
		float f = vcol.r;
		c = mix(dk, c, 0.52 + 0.48 * smoothstep(0.0, 0.62, f));
		c *= 1.0 + 0.045 * smoothstep(0.75, 1.0, f);
		c = mix(dk, c, 0.66 + 0.34 * pow(facing, 0.55));
		c *= 0.9 + 0.1 * smoothstep(-0.7, 0.5, wn.y);
		if (a > 0.55 && a < 0.65) {
			// the armhole's seam, and the shade under the cuff
			c *= 1.0 - 0.3 * exp(-pow(abs((ax - SEAM_X) / 0.0022), 2.0)) - 0.1 * exp(-pow(abs((ax - SEAM_X) / 0.009), 2.0));
			c *= 1.0 - 0.35 * smoothstep(0.785, 0.82, ax);
		} else if (a > 0.75 && a < 0.9) {
			// the hem's stitching
			c = mix(c, c * 0.72, gk_stitch(rp.y - 0.79, rp.x + rp.z, 0.0011, 0.011));
			c *= 1.0 - 0.16 * smoothstep(1.3, 1.335, rp.y);
			if (!FRONT_FACING) { c *= 0.62; }
		} else if (a > 0.65 && a < 0.75) {
			// a pocket's stitching along its sides and foot
			vec2 q = vec2(min(UV.x, 1.0 - UV.x) * 0.14, UV.y * 0.2);
			float e = min(q.x, q.y);
			c = mix(c, c * 0.66, gk_stitch(e - 0.011, q.x < q.y ? UV.y * 0.2 : UV.x * 0.14, 0.0011, 0.0105));
			c *= 1.0 - 0.2 * smoothstep(0.006, 0.0, e);
		} else if (a > 0.9) {
			// the jacket: shade under the collar's edge and over the belt
			c *= 1.0 - 0.22 * smoothstep(1.42, 1.385, rp.y);
		} else {
			// trousers: a shade up under the robe and just over the fleece
			c *= 1.0 - 0.3 * smoothstep(0.74, 0.84, rp.y) - 0.28 * smoothstep(0.285, 0.255, rp.y);
		}
		back = c * 0.06;
	} else if (part < 2.5) {
		// fleece: tight soft curls, lit on their tops, blue-grey between them; a halo of nap where it turns away
		float dist = length(fwidth(rp));
		float big = 0.25 * knots(rp * 170.0 + 1.2 * n3(rp * 80.0)) + 0.4 * n3(rp * 130.0) + 0.35 * n3(rp * 270.0);
		float fine = n3(rp * 620.0);
		float kb = 1.0 - smoothstep(0.0018, 0.005, dist);
		float kf = 1.0 - smoothstep(0.0005, 0.0015, dist);
		nv = bump(nv, VERTEX, big * 0.0011 * kb + fine * 0.0003 * kf);
		float curl = mix(0.6, smoothstep(0.2, 0.75, big), kb);
		c = mix(fleece_dark_col, fleece_col, 0.76 + 0.24 * curl);
		c *= mix(1.0, 0.965 + 0.07 * fine, kf);
		c = mix(fleece_dark_col * 0.82, c, 0.4 + 0.6 * smoothstep(0.0, 0.6, vcol.r));
		c = mix(c, fleece_col, 0.5 * pow(1.0 - facing, 2.0));
		rough = 1.0;
		spec = 0.05;
		rim = 0.16;
		back = fleece_col * 0.1;
	} else if (part < 3.5) {
		// the sash: soft towelling in the deeper blue, a woven rib along it
		float rib = 0.5 + 0.5 * sin(rp.y * 900.0 + 3.0 * n3(rp * 60.0));
		rib = mix(rib, 0.5, smoothstep(0.3, 1.0, fwidth(rp.y) * 450.0));
		c = belt_col * (0.93 + 0.08 * rib + 0.08 * n3(rp * 260.0));
		c = mix(blue_dark_col * 0.75, c, 0.55 + 0.45 * pow(facing, 0.6));
		if (a < 0.6) { c *= 0.96; }
		rough = 0.95;
		rim = 0.25;
	} else if (part < 4.5) {
		// the breast patch: white felt, a blue stitched edge, a crescent moon and one small star in yellow thread
		vec2 q = UV;
		c = white_col * (0.95 + 0.06 * n3(rp * 300.0));
		float e = max(abs(q.x), abs(q.y));
		c = mix(c, blue_dark_col, gk_stitch((e - 0.8) * 0.034, (abs(q.x) > abs(q.y) ? q.y : q.x) * 0.034, 0.0011, 0.0085) * 0.85);
		float mo = max(length(q - vec2(-0.02, 0.0)) - 0.5, 0.41 - length(q - vec2(0.2, 0.1)));
		float thr = 0.9 + 0.14 * sin((q.x + q.y) * 60.0) * (1.0 - smoothstep(0.02, 0.08, fwidth(q.x)));
		c = mix(c, moon_col * thr, inside(mo));
		vec2 sq = q - vec2(0.27, 0.16);
		float an = atan(sq.y, abs(sq.x) < 1e-6 ? 1e-6 : sq.x);
		c = mix(c, moon_col * thr, inside(length(sq) - (0.1 + 0.05 * cos(5.0 * an - 1.57))));
		c *= 1.0 - 0.25 * smoothstep(0.93, 1.0, e);
	} else if (part < 5.5) {
		// the cup: red waxed card; its sleeve deeper red, ribbed up and down
		c = cup_col;
		if (vcol.r > 0.6 && vcol.r < 0.75) {
			float u = UV.x * 44.0;
			float rb = 0.5 + 0.5 * cos(u * 6.2832);
			rb = mix(rb, 0.5, smoothstep(0.25, 0.7, fwidth(u)));
			c = mix(cup_dark_col, cup_col, 0.2 + 0.5 * rb);
			rough = 0.8;
		} else {
			c *= 0.96 + 0.06 * smoothstep(0.0, 1.0, UV.y);
			rough = 0.38;
			spec = 0.45;
		}
		if (vcol.r < 0.6) { c *= 0.5; }
	} else {
		c = vcol.r < 0.5 ? hole_col : lid_col;
		c *= 0.86 + 0.14 * facing;
		rough = 0.35;
		spec = 0.45;
	}
	NORMAL = nv;
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	RIM = rim;
	RIM_TINT = 0.5;
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
}
"""
