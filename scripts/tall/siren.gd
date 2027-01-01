# The Siren (demon; Dec 31): both things the word means, the singer who calls sailors down and the alarm on the roof. Her head
# is siren_head.gd (porcelain skin, blue eyes, long waved blue hair, a mouth that sings); this file is everything else:
#   - a torch singer's gown of midnight sequins that are fish scales: each lies a little its own way and turns from navy to
#     violet to sea-green as she moves. A halter: its high collar stands round her throat under two strands of pearls and a
#     pearl drop, a keyhole under it, her shoulders and back bare;
#   - its skirt close to the knee, slit high over her left thigh from a brass shell at her hip, where the cloth gathers;
#     from the knee down and up both edges of the slit it breaks into foam: frills of sea-green tulle, paler to the edge,
#     longer behind her;
#   - a string of pearls slung round her hips;
#   - long black satin gloves past the elbow, a chrome microphone in her left hand, its cord wound up the glove (her right
#     hand is free to throw) (siren_gear.gd);
#   - navy court shoes, a pearl strap round each ankle;
#   - wings: siren_wings.gd (fans like stage curtains and ray fins); crown "Brass Sirens": siren_crown.gd.
# Her figure is tall_figure.gd's (F). The gown's halter is the UPPER's (it ends under the waist, where the skirt's sash lies
# over it), the skirt the LOWER's, so either mixes. Model space at rest (tall_kit.gd: +Z her front, +X her left, the T-pose).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/siren_head.gd")
const G = preload("res://scripts/tall/siren_gear.gd")
const TH = preload("res://scripts/tall/trim_hidden.gd")
const HORNS = preload("res://scripts/tall/siren_crown.gd")
const WINGS = preload("res://scripts/tall/siren_wings.gd")

const NAME := "Siren"
const LABEL := "Siren"
const ROLE := "demon"
const CROWN := "horns_siren"
const CROWN_LABEL := "Brass Sirens"

# Her crouch (TallRig.crouch): a small curtsey, her feet left standing under so close a skirt (crouch_modifier.gd
# kneels a gown whose thighs may not come forward enough, and her shins came out behind).
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -32.0], "upperleg.r": [Vector3.RIGHT, -32.0],
		"lowerleg.l": [Vector3.RIGHT, 48.0], "lowerleg.r": [Vector3.RIGHT, 48.0],
		"foot.l": [Vector3.RIGHT, -22.0], "foot.r": [Vector3.RIGHT, -22.0],
		"spine": [Vector3.RIGHT, 20.0], "chest": [Vector3.RIGHT, 11.0], "head": [Vector3.RIGHT, -20.0],
	},
	"drop": 0.04,
}

# Colours as seen (the shaders turn them linear). Her skin is her head's.
const PALETTE := {
	"skin": "#f6f0f1",
	"scale": "#1b2f86", "scale_deep": "#0a1038", "scale_violet": "#6a3fd0", "scale_sea": "#22b7c9", "scale_hi": "#c9f2ff",
	"satin": "#232a72", "satin_hi": "#7f93ee",
	"glove": "#12131f", "glove_hi": "#6f83c4",
	"foam": "#effffa", "foam_mid": "#a9e6dc", "foam_deep": "#3f8fa6",
	"pearl": "#f6eff2", "brass": "#d9a441", "brass_dark": "#7a4a18", "brass_hi": "#fff0b8",
	"chrome": "#c4ccda", "chrome_dark": "#3a4258", "chrome_hi": "#ffffff", "enamel": "#15161f",
}

# Part ids (CUSTOM0.w); 5 to 8 are siren_gear.gd's
const P_SKIN := 0.0
const P_TORSO := 1.0      # the torso: scales inside the halter, skin outside it
const P_SCALE := 2.0      # the skirt: scales. COLOR.r how deep in a gather
const P_GLOVE := 3.0      # UV.x round, UV.y along
const P_FOAM := 4.0       # the frills. UV.x along (metres), UV.y down; COLOR.r its tier's shade, COLOR.g how far it stirs
const P_LEG := 9.0        # bare leg, the shoe painted on the foot
const P_SASH := 10.0      # pleated satin. UV.y across it

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	F.use_cup(F.CUP_D)
	F.use_open(-1.0)
	_add(sk, slot, role, skin_hex)
	F.use_cup(F.CUP_C)


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	match slot:
		"head":
			H.add(sk, role, {"skin": skin_hex} if skin_hex != "" else {})
			G.put_song(sk, H.mouth())
		"upper":
			K.put(sk, "Siren_Body", _body_mesh(), material(skin, false))
			# (the skin of her shoulders takes no shadows, as her head's neck: the jaw's and the hair's lay on it as grey patches)
			K.put(sk, "Siren_Bare", _bare_mesh(), material(skin, false, true))
			K.put(sk, "Siren_Jewels", _jewels_mesh(), material(skin, false))
			K.hang(sk, "hand.l", "Siren_Mic", _mic_mesh(), material(skin, false))
		"lower":
			K.put(sk, "Siren_Skirt", _skirt_mesh(), material(skin, true))
			K.put(sk, "Siren_Foam", _foam_mesh(), material(skin, true))
			K.put(sk, "Siren_Legs", _legs_mesh(), material(skin, false, true))   # (no shadows, as her arms: grey in the slit)
			K.put(sk, "Siren_Hip", _hip_mesh(), material(skin, false))
			# (a floor-length gown: the legs keep part of their swing: gown_modifier.gd)
			var gown: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			gown.name = "Gown"
			gown.set("keep", {"upperleg.l": 0.33, "upperleg.r": 0.3, "lowerleg.l": 0.12, "lowerleg.r": 0.12})
			gown.set("crouched", {"upperleg.l": 0.06, "upperleg.r": 0.06, "lowerleg.l": 0.04, "lowerleg.r": 0.04})
			sk.add_child(gown)   # (before the rig's crouch: it softens the animation's swing, not the crouch)


static func hull() -> PackedVector3Array:
	return H.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return HORNS.crown(hull_pts)


static func wings(_skin := "") -> Node3D:
	return WINGS.wings()


static func materials() -> Array:
	return [material(PALETTE["skin"], false), material(PALETTE["skin"], true)]


# ================================================================ the halter's line

# The halter's half width in front by height (at the throat its collar takes over), its keyhole, and how high the cloth comes
# behind by how far out from her spine. SHADER's halter_d draws the same.
const HALTER := [[1.655, 0.19], [1.7, 0.15], [1.745, 0.121], [1.79, 0.101], [1.835, 0.088], [1.88, 0.083], [1.95, 0.083]]
const BACK_LOW := 1.345
const BACK_HIGH := 1.655
const KEY_Y := 1.772          # the keyhole: its middle, half height, half width
const KEY_H := 0.062
const KEY_W := 0.027


static func _back_line(ax: float) -> float:
	return lerpf(BACK_LOW, BACK_HIGH, pow(smoothstep(0.0, 0.185, ax), 1.25))


# How far a point is inside the cloth (metres or so; below 0 bare).
static func _halter_d(p: Vector3) -> float:
	var ax := absf(p.x)
	var fr := smoothstep(-0.02, 0.03, p.z)
	var f := K.curve(HALTER, p.y) - ax if p.y > 1.655 else 0.19 - ax + (1.655 - p.y)
	var d := lerpf(_back_line(ax) - p.y, f, fr)
	return minf(d, -_key_d(p))


# How far a point is inside the keyhole: a drop, round below, drawn to a point at the collar.
static func _key_d(p: Vector3) -> float:
	if p.z < 0.0:
		return -1.0
	var v := (p.y - KEY_Y) / KEY_H
	var w := KEY_W * sqrt(maxf(1.0 - v * v, 0.0)) * (1.0 - 0.42 * v)
	return w - absf(p.x) if absf(v) < 1.0 else -0.02


# ================================================================ her body

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1), P_TORSO)
	F.torso(b, 32, 1.0, 0.0, 1.38, F.TOP_Y)
	b.group()
	F.torso(b, 16, 1.0, 0.0, F.CROTCH_Y, 1.38)   # (under the skirt's waist, coarser: glass_saint.gd)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_SKIN)
		F.arm(b, side, P_TORSO, 16)
		b.group()
		b.paint(Color(1, 1, 1), P_GLOVE)
		if side > 0.0:
			G.fist(b)
		else:
			F.hand(b, side)
	var m := F.true_normals(b, b.commit(), true)
	# (the arms under the gloves are not drawn)
	m = TH.cull(m, func(_c: Vector3, part: float, cs: Array) -> bool:
		return part < 1.5 and cs.all(func(p: Vector3) -> bool: return absf(p.x) > GLOVE_0 + 0.02))
	var both := _split(m)
	_cache["body"] = both[0]
	_cache["bare"] = both[1]
	return _cache["body"]


static func _bare_mesh() -> ArrayMesh:
	if not _cache.has("bare"):
		_body_mesh()
	return _cache["bare"]


# [the rest, the bare skin above the halter] of her torso and arms (F.split_bare for her own line).
static func _split(m: ArrayMesh) -> Array:
	var arr := m.surface_get_arrays(0)
	var custom: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var bare := PackedByteArray()
	bare.resize(custom.size() / 4)
	for i in bare.size():
		var p := Vector3(custom[i * 4], custom[i * 4 + 1], custom[i * 4 + 2])
		var part := custom[i * 4 + 3]
		bare[i] = 1 if part < 0.5 or (part < 1.5 and p.y > 1.42 and _halter_d(p) < 0.004) else 0
	var keep := PackedInt32Array()
	var skin := PackedInt32Array()
	for t in idx.size() / 3:
		var tri := PackedInt32Array([idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]])
		if bare[tri[0]] + bare[tri[1]] + bare[tri[2]] > 0:
			skin.append_array(tri)
		else:
			keep.append_array(tri)
	var out := []
	for list: PackedInt32Array in [keep, skin]:
		arr[Mesh.ARRAY_INDEX] = list
		var mm := ArrayMesh.new()
		mm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.append(mm)
	return out


# ================================================================ piping, collar, pearls, gloves

const GLOVE_0 := 0.5          # the gloves' tops (out along the arm, a hand above the elbow)
const GLOVE_1 := 0.987


static func _on_front(x: float, y: float, d: float) -> Vector3:
	return F.torso_front(y, x, d, 1.0)


# The halter's edge on her left: from the collar down the side of her chest to under the arm, then round and down her back to
# the middle.
static func _halter_edge(d: float) -> Array:
	var out := []
	for i in 13:
		var y := lerpf(1.882, 1.69, i / 12.0)
		out.append(_on_front(K.curve(HALTER, y), y, d))
	var th0 := atan2((out[-1] as Vector3).x, (out[-1] as Vector3).z)
	for i in range(1, 21):
		var th := lerpf(th0, PI, i / 20.0)
		var lo := 1.3
		var hi := 1.72
		for k in 18:
			var m := (lo + hi) * 0.5
			if _halter_d(F.torso_th(m, th, 0.0, 1.0)) > 0.0:
				lo = m
			else:
				hi = m
		out.append(F.torso_th((lo + hi) * 0.5, th, d, 1.0))
	for k in 2:
		var src := out.duplicate()
		for i in range(1, out.size() - 1):
			out[i] = (src[i - 1] as Vector3) * 0.25 + (src[i] as Vector3) * 0.5 + (src[i + 1] as Vector3) * 0.25
	return out


# A point off her neck (or the body's sheath round it) at height y, `a` round from her front toward her left.
static func _neck_pt(y: float, a: float, d: float) -> Vector3:
	var r := F.neck_skin_r(y) + d
	return Vector3(sin(a) * r, y, cos(a) * r * 1.05 + F.neck_zc(y))


static func _collar_dip(a: float) -> float:
	return -0.012 * pow(maxf(cos(a), 0.0), 2.0)


static func _jewels_mesh() -> ArrayMesh:
	if _cache.has("jewels"):
		return _cache["jewels"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the halter's edge and the keyhole's: satin piping
	for side: float in [1.0, -1.0]:
		b.group()
		b.paint(Color(0, 0, 0), G.P_CORD)
		G.cord(b, _halter_edge(0.0016).map(func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z)), 0.0034, 5)
	var key := []
	for i in 25:
		var t := -PI * 0.5 + TAU * i / 24.0
		var v := sin(t)
		var x := KEY_W * cos(t) * (1.0 - 0.42 * v)
		key.append(_on_front(x, KEY_Y + KEY_H * v, 0.0012))
	key[24] = key[0]
	b.group()
	b.paint(Color(0, 0, 0), G.P_CORD)
	G.cord(b, key, 0.0027, 6)
	# the collar: a band of the gown's own cloth standing round her throat, rolled at both edges
	b.group()
	b.paint(Color(0.3, 0, 0), P_SASH)
	var rings := []
	var uv2s := []
	for e: Array in [[-0.03, 0.0015], [-0.0285, 0.0055], [-0.022, 0.0072], [0.0, 0.0062], [0.018, 0.0062], [0.0245, 0.007], [0.0285, 0.0052], [0.0285, 0.001]]:
		var ring := []
		for j in 30:
			var a := TAU * j / 30.0
			ring.append(_neck_pt(COLLAR_Y + float(e[0]) + _collar_dip(a), a, float(e[1])))
		rings.append(ring)
		uv2s.append(Vector2(float(e[0]), 0.0))
	b.tube(rings, false, uv2s, true)
	# two strands of pearls on it, and a drop from a little brass shell at her throat
	for e: Array in [[0.0125, 0.0074], [-0.0085, 0.0086]]:
		var pts := []
		for j in 25:
			var a := TAU * j / 24.0 + PI
			pts.append(_neck_pt(COLLAR_Y + float(e[0]) + _collar_dip(a), a, 0.0062 + float(e[1]) * 0.55))
		G.pearls(b, pts, float(e[1]) * 1.1, float(e[1]) * 0.9, true, 1.04, 4, 6)
	var tc := _neck_pt(COLLAR_Y - 0.004 - 0.012, 0.0, 0.0125)
	G.shell(b, tc + Vector3(0, 0.011, 0.002), Vector3(0, 0.05, 1), Vector3.DOWN, 0.031, 7)
	G.drop(b, _on_front(0.0, 1.838, 0.0085), 0.044)
	# the gloves: satin with a few soft wrinkles at the elbow and wrist, a rolled top
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_GLOVE)
		var xs := [GLOVE_0 - 0.001]
		for x: float in F.arm_xs(GLOVE_0, GLOVE_1):
			xs.append(x)
		var gr := []
		var uv2 := []
		for i in xs.size():
			var x: float = xs[i]
			var ring := []
			for j in 16:
				var phi := TAU * j / 16.0
				var d := 0.0036 + 0.0035 * exp(-pow((x - GLOVE_0) / 0.005, 2.0))
				d += 0.0022 * exp(-pow((x - F.ELBOW_X) / 0.05, 2.0)) * (0.5 + 0.5 * sin(x * 250.0 + 1.6 * cos(phi)))
				d += 0.0018 * exp(-pow((x - 0.93) / 0.035, 2.0)) * (0.5 + 0.5 * sin(x * 300.0 + 1.9 * sin(phi)))
				ring.append(F.arm_point(side, x, phi, -0.001 if i == 0 else d))
			gr.append(ring)
			uv2.append(Vector2(x, 0.0))
		b.tube(gr, false, uv2, true)
	# a pearl bracelet over the right glove
	var br := []
	for j in 21:
		br.append(F.arm_point(-1.0, 0.945 + 0.008 * sin(TAU * j / 20.0), TAU * j / 20.0, 0.0105))
	G.pearls(b, br, 0.0092)
	G.mic_cord(b)
	_cache["jewels"] = b.commit()
	return _cache["jewels"]


const COLLAR_Y := 1.912


static func _mic_mesh() -> ArrayMesh:
	if not _cache.has("mic"):
		var b := K.Bag.new()
		b.use(["hand.l"])
		G.mic(b)
		_cache["mic"] = b.commit_rigid()
	return _cache["mic"]


# ================================================================ the skirt

# Below the hips: [y, half width, half depth in front, half depth behind]: close to the knee, then opening to the floor, more behind.
const COLUMN := [[0.0, 0.42, 0.37, 0.58], [0.12, 0.355, 0.32, 0.46], [0.26, 0.28, 0.258, 0.315], [0.4, 0.23, 0.232, 0.228],
		[0.54, 0.216, 0.226, 0.19], [0.68, 0.228, 0.228, 0.187], [0.84, 0.255, 0.226, 0.2], [1.0, 0.27, 0.236, 0.212], [1.1, 0.27, 0.232, 0.214], [1.2, 0.262, 0.204, 0.206]]
const EASE := [[1.12, 0.036], [1.25, 0.018], [1.35, 0.008], [1.42, 0.006]]
const ZC := -0.02
const TOP := 1.405
const HIP_TH := 0.95          # where the slit begins, round from her front toward her left
const HIP_SLIT := 1.02        # ...and how high
const SCALE_END := 0.34        # the scales run down to here, under the first frill


# So close a skirt goes with the legs in it: from her hips onto the nearer thigh, at the knee onto the shin (tall_figure.gd
# skirt_weights leaves a wide gown hanging more from her hips, and a knee came out through this one).
static func _close(p: Vector3) -> Dictionary:
	if p.y > 1.22:
		return F.skirt_weights(p)
	var t := maxf(smoothstep(1.22, 0.8, p.y), 0.33 * smoothstep(1.2, 1.08, p.y))
	var k := smoothstep(0.76, 0.4, p.y)
	var s := smoothstep(-0.1, 0.1, p.x)
	var out := {}
	for e: Array in [["hips", 1.0 - t], ["upperleg.l", t * s * (1.0 - k)], ["upperleg.r", t * (1.0 - s) * (1.0 - k)],
			["lowerleg.l", t * s * k], ["lowerleg.r", t * (1.0 - s) * k]]:
		if float(e[1]) > 0.0005:
			out[e[0]] = e[1]
	return out


static var _tabs := []


static func _column(y: float, th: float) -> Vector3:
	if _tabs.is_empty():
		_tabs = [1, 2, 3].map(func(k): return COLUMN.map(func(r): return [r[0], r[k]]))
	var hw := K.curve(_tabs[0], y)
	var hf := K.curve(_tabs[1], y)
	var hb := K.curve(_tabs[2], y)
	var c := cos(th)
	return Vector3(sin(th) * hw, y, ZC + c * lerpf(hb, hf, smoothstep(-0.6, 0.6, c)))


# The slit's two edges at height y, as angles round her: [the one toward her front, the one toward her back]. Above the slit
# both lie at its line.
static func _slit(y: float) -> Array:
	var k := smoothstep(HIP_SLIT, 0.1, y)
	var mid := lerpf(HIP_TH, 0.74, smoothstep(HIP_SLIT, 0.5, y))
	var w := 0.44 * pow(clampf((HIP_SLIT - y) / HIP_SLIT, 0.0, 1.0), 0.62) + 0.02 * k
	return [mid - w, mid + w * 0.9]


static func _skirt_pt(y: float, th: float, d := 0.0) -> Vector3:
	var p := _column(y, th)
	# (gathers fanning out from the shell on her hip, and soft folds as it opens below the knee)
	var fk := smoothstep(0.62, 0.1, y)
	var fold := fk * (0.02 * sin(th * 9.0 + 0.5 * sin(th * 3.0)) + 0.008 * sin(th * 19.0 + 1.0))
	p.x *= 1.0 + fold
	p.z = ZC + (p.z - ZC) * (1.0 + fold)
	# (room for the leg behind the slit, which stands a little out and back)
	var room := 0.045 * exp(-pow(wrapf(th - 1.75, -PI, PI) / 0.62, 2.0)) * smoothstep(0.95, 0.6, y) * smoothstep(0.0, 0.25, y)
	p += Vector3(sin(th), 0.0, cos(th)) * room
	var k := smoothstep(1.2, 1.0, y)
	if k < 1.0:
		var yf := maxf(y, F.HIP_Y)
		var fit := F.torso_th(yf, th, K.curve(EASE, yf), 1.0)
		fit.y = y
		p = fit.lerp(p, k)
	var n := Vector3(p.x, 0.0, p.z - ZC).normalized()
	return p + n * (d + _gather(y, th))


# How far the cloth's gathers stand out: creases running from the shell across her front and round her hip.
static func _gather(y: float, th: float) -> float:
	var q := Vector2((wrapf(th - HIP_TH, -PI, PI)) * 0.25, y - HIP_SLIT - 0.02)
	var r := q.length()
	var a := atan2(q.y, -q.x)
	var on := smoothstep(0.02, 0.07, r) * smoothstep(0.42, 0.12, r)
	return 0.0042 * on * sin(a * 11.0 + 0.6 * sin(r * 22.0))


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(_close)
	b.paint(Color(1, 1, 1), P_SCALE)
	var ys := []
	for i in 12:
		ys.append(lerpf(TOP, HIP_SLIT, i / 11.0))
	for i in range(1, 17):
		ys.append(lerpf(HIP_SLIT, SCALE_END - 0.06, pow(i / 16.0, 0.92)))
	var m := 48
	var rows := []
	var uvs := []
	for y: float in ys:
		var e := _slit(y)
		var row := []
		var ur := []
		for j in m + 1:
			var th := lerpf(e[1], float(e[0]) + TAU, float(j) / m)
			row.append(_skirt_pt(y, th))
			ur.append(Vector2(th, y))
		rows.append(row)
		uvs.append(ur)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - ZC), false, uvs)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# ================================================================ the foam

# A frill along `line` (points), falling the way down(i) says and standing out from her: `long` deep, its edge waved `waves` times
# along it. shade: 0 the deepest tier .. 1 the palest. rows across it.
static func _frill(b, line: Array, falls: Array, outs: Array, longs: Array, waves: float, amp: float, shade: float, rows_n := 4) -> void:
	var n := line.size()
	var at := [0.0]
	for i in range(1, n):
		at.append(float(at[i - 1]) + (line[i] as Vector3).distance_to(line[i - 1]))
	var len: float = at[n - 1]
	b.group()
	var base: int = b.v.size()
	var rows := []
	var uvs := []
	for r in rows_n + 1:
		var t := float(r) / rows_n
		var row := []
		var ur := []
		for i in n:
			var s: float = float(at[i]) / len
			var ph := TAU * waves * s + 1.7 * sin(s * 23.0 + shade * 5.0)
			var side := ((line[mini(i + 1, n - 1)] as Vector3) - (line[maxi(i - 1, 0)] as Vector3)).normalized()
			var l: float = longs[i]
			var k := pow(t, 1.25)
			var p: Vector3 = (line[i] as Vector3) + (falls[i] as Vector3) * l * t + (outs[i] as Vector3) * (0.004 + l * 0.2 * sqrt(t))
			p += (outs[i] as Vector3) * amp * k * sin(ph) + side * amp * 0.55 * k * sin(ph * 2.0 + 0.6)
			p += (falls[i] as Vector3) * 0.1 * l * k * sin(ph + 1.9) * 0.6
			p.y = maxf(p.y, 0.008)
			row.append(p)
			ur.append(Vector2(at[i], t))
		rows.append(row)
		uvs.append(ur)
	b.paint(Color(shade, 0, 0), P_FOAM)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - ZC), false, uvs)
	for r in rows_n + 1:
		for i in n:
			b.col[base + r * n + i] = Color(shade, float(r) / rows_n, fposmod(float(i) * 0.37, 1.0))


static func _foam_mesh() -> ArrayMesh:
	if _cache.has("foam"):
		return _cache["foam"]
	var b := K.Bag.new()
	b.use(_close)
	# the hem: three frills one over the other, each from one edge of the slit round her to the other, lower behind
	for e: Array in [[0.17, 0.175, 0.15, 13.0, 98], [0.285, 0.19, 0.6, 12.0, 92], [0.405, 0.185, 1.0, 11.0, 86]]:
		var line := []
		var falls := []
		var outs := []
		var longs := []
		var n: int = e[4]
		for i in n:
			var f := float(i) / (n - 1)
			var y: float = e[0]
			var ed := _slit(y)
			var th := lerpf(float(ed[1]) - 0.03, float(ed[0]) + TAU + 0.03, f)
			# (the tiers ride up toward the slit and dip and rise between, as surf does; lower behind her)
			y += 0.05 * exp(-pow(f / 0.16, 2.0)) + 0.05 * exp(-pow((1.0 - f) / 0.16, 2.0)) + 0.016 * sin(th * 4.0 + float(e[2]) * 4.0) - 0.03 * (0.5 - 0.5 * cos(th))
			var p := _skirt_pt(y, th, 0.003)
			var o := Vector3(p.x, 0.0, p.z - ZC).normalized()
			line.append(p)
			outs.append(o)
			falls.append((_skirt_pt(y - 0.05, th) - _skirt_pt(y + 0.05, th)).normalized())
			longs.append(float(e[1]))
		_frill(b, line, falls, outs, longs, e[3], 0.03, e[2])
	# up both edges of the slit: a frill that thins out as it climbs to the shell
	for s in 2:
		var line := []
		var falls := []
		var outs := []
		var longs := []
		for i in 54:
			var f := i / 53.0
			var y := lerpf(0.22, HIP_SLIT - 0.005, f)
			var th: float = _slit(y)[s]
			var p := _skirt_pt(y, th, 0.002)
			var o := Vector3(p.x, 0.0, p.z - ZC).normalized()
			# (it turns out over the cloth, away from her leg, and down a little)
			var away := Vector3.UP.cross(o).normalized() * (-1.0 if s == 0 else 1.0)
			line.append(p)
			outs.append(o)
			falls.append((away * 0.75 + Vector3.DOWN * 0.55 + o * 0.15).normalized())
			longs.append(lerpf(0.13, 0.03, pow(f, 0.75)))
		_frill(b, line, falls, outs, longs, 9.0, 0.018, 0.85, 3)
	_back_foam(b)
	_cache["foam"] = b.commit()
	return _cache["foam"]


# ================================================================ hips and legs

static func _hip_mesh() -> ArrayMesh:
	if _cache.has("hip"):
		return _cache["hip"]
	var b := K.Bag.new()
	b.use(_close)
	# the sash: pleated satin round her waist, lower in front, over the join of halter and skirt
	b.group()
	b.paint(Color(1, 1, 1), P_SASH)
	var rings := []
	var uv2s := []
	for e: Array in [[-0.03, 0.005], [-0.029, 0.0095], [-0.022, 0.0118], [-0.013, 0.01], [-0.005, 0.0122], [0.004, 0.0102], [0.013, 0.012], [0.021, 0.0098], [0.0265, 0.0088], [0.027, 0.001]]:
		var ring := []
		for j in 40:
			var th := TAU * j / 40.0
			ring.append(F.torso_th(SASH_Y + float(e[0]) * (1.0 + 0.25 * cos(th)) - 0.014 * pow(maxf(cos(th * 0.5), 0.0), 4.0) + 0.007 * sin(th), th, float(e[1]), 1.0))
		rings.append(ring)
		uv2s.append(Vector2(float(e[0]), 0.0))
	b.tube(rings, false, uv2s, true)
	# the shell on her hip, the gathers running out from under it
	var c := _skirt_pt(HIP_SLIT + 0.006, HIP_TH, 0.008)
	var n := Vector3(sin(HIP_TH) * 1.1, 0.12, cos(HIP_TH)).normalized()
	G.shell(b, c - Vector3(0, 0.012, 0), n, Vector3(-0.12, 1, 0), 0.066, 9)
	G.drop(b, c + Vector3(0, -0.018, 0) + n * 0.011, 0.05)
	# the pearls slung round her hips: from the shell low across her front and round, a second strand hanging under it
	for e: Array in [[0.045, 0.0142, 0.0], [0.115, 0.0118, 1.0]]:
		var pts := []
		for i in 33:
			var f := i / 32.0
			var th := HIP_TH - 0.12 - f * (TAU - 0.24)
			var y := HIP_SLIT + 0.02 + 0.15 * sin(PI * f) - float(e[0]) * (sin(PI * clampf(f * 2.0, 0.0, 1.0)) + 0.5 * sin(PI * clampf(f * 2.0 - 1.0, 0.0, 1.0)))
			pts.append(_skirt_pt(y, th, float(e[1]) * 0.85 + 0.002))
			if float(e[2]) > 0.5 and f > 0.5:
				break
		G.pearls(b, pts, e[1], -1.0, false, 1.08, 3, 6)
	_back_seam(b)
	_cache["hip"] = b.commit()
	return _cache["hip"]


const SASH_Y := 1.402
const BACK_SHELL := 0.86      # where her back seam ends in a shell and the foam opens out of it


# Half the width of the foam let into the back of her skirt, as an angle, at height y.
static func _godet(y: float) -> float:
	return 0.03 + 0.5 * pow(clampf((BACK_SHELL - y) / 0.56, 0.0, 1.0), 1.15)


# Down the middle of her back: a satin seam from the sash, pearls on it growing smaller as they go, to a brass shell; from under the
# shell a fan of foam let into the skirt opens down to the hem, a frill along each side of it.
static func _back_seam(b) -> void:
	var line := []
	var beads := []
	for i in 15:
		var y := lerpf(SASH_Y - 0.035, BACK_SHELL + 0.02, i / 14.0)
		line.append(_skirt_pt(y, PI, 0.0012))
		beads.append(_skirt_pt(y, PI, 0.0075))
	for s: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0), G.P_CORD)
		G.cord(b, line.map(func(p: Vector3) -> Vector3: return p + Vector3(0.0125 * s, 0, 0)), 0.0038, 4)
	G.pearls(b, beads, 0.0118, 0.0072, false, 1.35)
	var c := _skirt_pt(BACK_SHELL, PI, 0.008)
	G.shell(b, c, Vector3(0, 0.06, -1), Vector3.UP, 0.052, 7)


static func _back_foam(b) -> void:
	b.group()
	b.paint(Color(0.5, 0, 0), P_FOAM)
	var rows := []
	var uvs := []
	for i in 9:
		var f := i / 8.0
		var y := lerpf(BACK_SHELL - 0.01, 0.33, f)
		var w := _godet(y)
		var row := []
		var ur := []
		for j in 17:
			var a := lerpf(-1.0, 1.0, j / 16.0)
			var fold := (0.5 + 0.5 * cos(a * PI * 6.0)) * 0.016 * smoothstep(0.0, 0.5, f)
			row.append(_skirt_pt(y, PI + a * w, 0.004 + fold))
			ur.append(Vector2(a * 0.11, lerpf(0.02, 0.62, f)))
		rows.append(row)
		uvs.append(ur)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - ZC), false, uvs)
	for s: float in [-1.0, 1.0]:
		var line := []
		var falls := []
		var outs := []
		var longs := []
		for i in 32:
			var f := i / 31.0
			var y := lerpf(0.35, BACK_SHELL - 0.012, f)
			var p := _skirt_pt(y, PI + s * _godet(y), 0.004)
			var o := Vector3(p.x, 0.0, p.z - ZC).normalized()
			line.append(p)
			outs.append(o)
			falls.append((Vector3.UP.cross(o).normalized() * s * 0.8 + Vector3.DOWN * 0.5 + o * 0.15).normalized())
			longs.append(lerpf(0.095, 0.025, pow(f, 0.8)))
		_frill(b, line, falls, outs, longs, 6.0, 0.015, 0.85, 3)


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_LEG)
		F.leg(b, side)
		b.group()
		b.paint(Color(1, 1, 1), P_LEG)
		F.foot(b, side, 0.003)
		var pts := []
		for j in 17:
			var a := TAU * j / 16.0
			pts.append(F.leg_point(side, 0.128 + 0.006 * cos(a), a, 0.005))
		G.pearls(b, pts, 0.0092)
	_cache["legs"] = TH.cull(b.commit(), func(_c: Vector3, part: float, cs: Array) -> bool:
		return part == P_LEG and cs.all(func(p: Vector3) -> bool: return p.y > HIP_SLIT))
	return _cache["legs"]


# ================================================================ the material

static func material(skin_hex: String, two_sided: bool, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	return K.material("siren" + ("2" if two_sided else "") + ("n" if no_shadows else ""), ("shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [
			", cull_disabled" if two_sided else "", ", shadows_disabled" if no_shadows else ""]) + _code(), params)


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var code := SHADER.replace("$HN", str(HALTER.size())).replace("$HY", ", ".join(HALTER.map(func(r): return "%.4f" % r[0]))) \
			.replace("$HX", ", ".join(HALTER.map(func(r): return "%.4f" % r[1]))) \
			.replace("$BACK_LOW", "%.4f" % BACK_LOW).replace("$BACK_HIGH", "%.4f" % BACK_HIGH) \
			.replace("$KEY", "vec3(%.4f, %.4f, %.4f)" % [KEY_Y, KEY_H, KEY_W])
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 scale_col; uniform vec3 scale_deep_col; uniform vec3 scale_violet_col; uniform vec3 scale_sea_col; uniform vec3 scale_hi_col;
uniform vec3 satin_col; uniform vec3 satin_hi_col; uniform vec3 glove_col; uniform vec3 glove_hi_col;
uniform vec3 foam_col; uniform vec3 foam_mid_col; uniform vec3 foam_deep_col;
uniform vec3 pearl_col; uniform vec3 brass_col; uniform vec3 brass_dark_col; uniform vec3 brass_hi_col;
uniform vec3 chrome_col; uniform vec3 chrome_dark_col; uniform vec3 chrome_hi_col; uniform vec3 enamel_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
const float HY[$HN] = float[$HN]($HY);
const float HX[$HN] = float[$HN]($HX);
const vec3 KEY = $KEY;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	if (part > 3.5 && part < 4.5) {
		// the foam stirs, as the edge of a wave does
		float a = atan(rp.x, rp.z);
		VERTEX += NORMAL * COLOR.g * COLOR.g * (0.0055 * sin(TIME * 1.5 + a * 7.0 + COLOR.r * 3.0) + 0.003 * sin(TIME * 2.3 - a * 13.0));
	}
}

uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h2(vec2 p, uint s) { ivec2 c = ivec2(floor(p + 0.5)); return float(ih(uint(c.x) ^ ih(uint(c.y) + s * 2654435769u)) & 16777215u) / 16777215.0; }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i, 1u), h2(i + vec2(1, 0), 1u), f.x), mix(h2(i + vec2(0, 1), 1u), h2(i + vec2(1, 1), 1u), f.x), f.y);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

// tall_kit.gd curve over HALTER: the halter's half width in front at height y
float halter_x(float y) {
	int i = 0;
	for (int k = 0; k < $HN - 2; k++) { if (y > HY[k + 1]) { i = k + 1; } }
	float h = HY[i + 1] - HY[i];
	float v0 = HX[i];
	float v1 = HX[i + 1];
	float m0 = i == 0 ? (v1 - v0) / h : (v1 - HX[max(i - 1, 0)]) / (HY[i + 1] - HY[max(i - 1, 0)]);
	float m1 = i + 2 >= $HN ? (v1 - v0) / h : (HX[min(i + 2, $HN - 1)] - v0) / (HY[min(i + 2, $HN - 1)] - HY[i]);
	float t = clamp((y - HY[i]) / h, 0.0, 1.0);
	float t2 = t * t;
	float t3 = t2 * t;
	return (2.0 * t3 - 3.0 * t2 + 1.0) * v0 + (t3 - 2.0 * t2 + t) * h * m0 + (-2.0 * t3 + 3.0 * t2) * v1 + (t3 - t2) * h * m1;
}

// siren.gd _halter_d: how far inside the cloth
float halter_d(vec3 p) {
	float ax = abs(p.x);
	float fr = smoothstep(-0.02, 0.03, p.z);
	float f = p.y > 1.655 ? halter_x(p.y) - ax : 0.19 - ax + (1.655 - p.y);
	float bl = mix($BACK_LOW, $BACK_HIGH, pow(smoothstep(0.0, 0.185, ax), 1.25));
	float d = mix(bl - p.y, f, fr);
	float v = (p.y - KEY.x) / KEY.y;
	float w = KEY.z * sqrt(max(1.0 - v * v, 0.0)) * (1.0 - 0.42 * v);
	if (p.z > 0.0 && abs(v) < 1.0) { d = min(d, ax - w); }
	return d;
}

// A metal that carries its own painted reflections (a real mirror here would only show the flat sky): dark ground, body, sky.
vec3 metal(vec3 dark, vec3 body, vec3 light, float ry) {
	vec3 c = mix(dark, body, smoothstep(-0.7, 0.05, ry));
	c = mix(c, light, smoothstep(0.1, 0.62, ry) * 0.85);
	return mix(c, dark, 0.45 * smoothstep(0.13, 0.0, abs(ry - 0.03)));
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.6;
	float spec = 0.35;
	float mtl = 0.0;
	float rim = 0.12;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	vec3 nv = dot(NORMAL, NORMAL) > 1e-12 ? normalize(NORMAL) : vec3(0.0, 0.0, 1.0);
	NORMAL = nv;
	vec3 vv = normalize(VIEW);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(vv, 0.0)).xyz);
	float ndv = clamp(dot(nv, vv), 0.0, 1.0);
	float ry = reflect(-wv, wn).y;
	float fres = pow(1.0 - ndv, 3.0);
	float hd = halter_d(rp);
	// the scales' rows: round her by angle, down her by height, every other row half a scale over
	float ang = atan(rp.x, rp.z + 0.012);
	const float AROUND = 78.0;
	const float ROW = 0.0115;
	float gy = rp.y / ROW;
	float gx = ang / 6.2831853 * AROUND;
	float gfw = max(fwidth(rp.y) / ROW, 0.0);
	bool skin = part < 0.5;
	bool scales = part > 1.5 && part < 2.5;
	if (part > 0.5 && part < 1.5) {
		// (under the waist, where only another set's slit skirt could show it, she is bare)
		skin = hd < 0.0 || rp.y < 1.3;
		scales = !skin;
	}
	if (skin) {
		c = skin_col;
		// (the cloth's own soft shade on the skin beside it)
		if (part > 0.5) { c *= 1.0 - 0.16 * smoothstep(-0.016, 0.0, hd); }
		back = mix(skin_col * vec3(0.5, 0.42, 0.44) * 0.45, vec3(0.63, 0.55, 0.5), smoothstep(1.6, 1.9, rp.y) * (1.0 - smoothstep(0.2, 0.34, abs(rp.x))));
		rough = 0.52; spec = 0.4;
	} else if (scales) {
		// one scale: a rounded end over the two under it. (own: its cell, for its own lean and tone; edge: how near its rim)
		float r0 = floor(gy);
		vec2 best = vec2(0.0);
		float edge = 0.0;
		float up = 0.0;
		for (int k = 1; k >= 0; k--) {
			float row = r0 + float(k);
			float ox = gx + 0.5 * mod(row, 2.0);
			float cx = floor(ox);
			vec2 q = vec2(ox - cx - 0.5, gy - row);           // (q.y 0 at its row's line, 1 a row up; the scale hangs from above)
			float d = length(vec2(q.x * 1.02, (q.y - 0.42) * 0.62)) - 0.5;
			if (q.y > -0.45 && d < 0.0 && (k == 0 || q.y < 0.42)) {
				best = vec2(mod(cx, AROUND), row);
				edge = -d;
				up = q.y;
			}
		}
		float near = 1.0 - smoothstep(0.22, 0.7, gfw);
		float id = h2(best, 3u);
		// (from further off, where single scales blur together: soft clouds of light and dark, and small round glints)
		float far = (1.0 - near) * (1.0 - smoothstep(0.5, 1.3, gfw / 2.4));
		vec2 pq = vec2(gx / 2.0 + 0.5 * mod(floor(gy / 2.4), 2.0), gy / 2.4);
		float pid = h2(floor(pq), 31u);
		float spark = smoothstep(0.55, 0.1, length(fract(pq) - 0.5)) * smoothstep(0.62, 1.0, pid);
		float cloud = n2(vec2(gx / 3.4, gy / 5.5)) * 0.6 + n2(vec2(gx / 1.7, gy / 2.6) + 9.0) * 0.4;
		vec2 lean = vec2(id - 0.5, h2(best, 11u) - 0.5);
		// each leans its own way; its colour goes by the way it meets the eye: navy, violet, sea-green
		vec3 tn = normalize(nv + (vec3(lean, 0.0) * 0.5) * near);
		float tnv = clamp(dot(tn, vv), 0.0, 1.0);
		float tr = reflect(-wv, normalize((INV_VIEW_MATRIX * vec4(tn, 0.0)).xyz)).y;
		float turn = tnv * 1.35 + 0.34 * (id - 0.5) * near + 0.8 * (cloud - 0.5) * far + 0.22 * sin(rp.y * 5.0 + ang * 1.5) + 0.12 * sin(TIME * 0.5 + rp.y * 4.0) + 0.4 * (1.0 - near);
		c = mix(scale_sea_col, scale_violet_col, smoothstep(0.1, 0.5, turn));
		c = mix(c, scale_col, smoothstep(0.6, 1.05, turn));
		c = mix(c, scale_deep_col, 0.42 * (1.0 - smoothstep(-0.5, 0.4, tr)));
		float shine = smoothstep(0.5, 1.0, tr);
		c = mix(c, scale_hi_col, shine * (0.08 + 0.5 * id * id * near));
		c *= 1.0 + 0.8 * (cloud - 0.4) * far;
		c = mix(c, scale_hi_col, far * spark * (0.3 + 0.5 * smoothstep(-0.2, 0.7, tr)));
		// (its rim catches the light, the one over it shades its top)
		c *= mix(1.0, 0.62 + 0.38 * smoothstep(0.0, 0.14, edge), near);
		c *= mix(1.0, 0.78 + 0.22 * smoothstep(0.95, 0.3, up), near);
		// (seen along the cloth it goes dark, not pale with the sky)
		c *= mix(0.5, 1.0, smoothstep(0.1, 0.6, ndv));
		NORMAL = normalize(nv + vec3(lean, 0.0) * 0.34 * near);
		rough = mix(0.6, 0.34, smoothstep(0.1, 0.6, ndv)); spec = 0.6 * smoothstep(0.05, 0.6, ndv); mtl = 0.25;
		emit = c * 0.16 + scale_violet_col * 0.06 * fres;
		// (a fine glint on a few at a time, slow to come and go)
		float gl = smoothstep(0.93, 1.0, sin(TIME * 0.9 + id * 50.0)) * step(0.72, h2(best, 23u)) * near * smoothstep(0.1, 0.2, edge);
		emit += scale_hi_col * gl * 0.5;
		if (!FRONT_FACING) { c = satin_col * 0.8; emit = satin_col * 0.42; NORMAL = nv; rough = 0.8; spec = 0.1; mtl = 0.0; }
		rim = 0.08;
	} else if (part < 3.5) {
		// the gloves: black satin, its light in long soft bands
		c = mix(glove_col * 0.7, glove_col, ndv);
		c = mix(c, glove_hi_col, 0.55 * smoothstep(0.25, 0.9, ry) * smoothstep(0.1, 0.5, ndv) + 0.4 * fres);
		rough = 0.36; spec = 0.5;
		rim = 0.3;
	} else if (part < 4.5) {
		// the foam: sea-green tulle, deep where it is sewn on, paling to a lace of bubbles along its edge
		float t = UV.y;
		float shade = vcol.r;
		vec2 q = vec2(UV.x * 62.0, t * 7.0);
		vec2 ci = floor(q);
		float bub = 1.0;
		for (int i = -1; i <= 1; i++) {
			for (int j = -1; j <= 1; j++) {
				vec2 g = ci + vec2(float(i), float(j));
				vec2 o = g + 0.5 + 0.34 * (vec2(h2(g, 5u), h2(g, 9u)) - 0.5) * 2.0;
				bub = min(bub, length(q - o) / (0.2 + 0.3 * h2(g, 13u)));
			}
		}
		float fine = 1.0 - smoothstep(0.35, 1.0, fwidth(q.x));
		float e = t + 0.035 * sin(UV.x * 95.0) + 0.02 * sin(UV.x * 210.0 + 1.0);
		float lace = smoothstep(0.52, 0.86, t);
		// (its edge: where no bubble is, there is no cloth)
		if (e > 0.975 || (bub > 1.02 && e > mix(0.9, 0.97, step(fine, 0.5)))) { discard; }
		// (each tier comes out of the dark of the gown: midnight where it is sewn on, then the sea)
		c = mix(scale_deep_col * 1.4, foam_deep_col, smoothstep(0.0, 0.2, t));
		c = mix(c, foam_mid_col, smoothstep(0.12, 0.6, t + 0.12 * shade));
		c = mix(c, foam_col, smoothstep(0.35, 0.95, t + 0.15 * shade));
		c = mix(c, vec3(1.0), lace * smoothstep(0.62, 0.86, bub) * (1.0 - smoothstep(0.92, 1.12, bub)) * fine * 0.9);
		// (fine pleats running down from where it is gathered)
		c *= 0.9 + 0.1 * sin(UV.x * 330.0 + sin(t * 4.0)) * (1.0 - smoothstep(0.3, 1.0, fwidth(UV.x * 330.0) / 3.14)) * (1.0 - 0.6 * t);
		c *= 0.82 + 0.18 * ndv;
		rough = 0.8; spec = 0.15;
		back = c * 0.55;
		emit = c * 0.17;
		rim = 0.1;
	} else if (part < 5.5) {
		// pearls: milk white, a breath of rose and sea where they turn away
		c = mix(pearl_col * vec3(0.66, 0.68, 0.8), pearl_col, smoothstep(-0.7, 0.35, ry));
		c = mix(c, mix(vec3(0.98, 0.78, 0.86), vec3(0.68, 0.94, 0.98), smoothstep(-0.3, 0.3, wn.x)), 0.5 * fres + 0.12);
		c = mix(c, vec3(1.0), 0.6 * smoothstep(0.55, 0.9, ry));
		emit = c * 0.14;
		rough = 0.16; spec = 0.6;
	} else if (part < 6.5) {
		// brass, darker in the grooves between its ribs
		c = metal(brass_dark_col, brass_col, brass_hi_col, ry);
		emit = brass_col * 0.07;
		rough = 0.26; spec = 0.6; mtl = 0.35;
	} else if (part < 7.5) {
		if (vcol.a > 0.75) {
			c = metal(chrome_dark_col, chrome_col, chrome_hi_col, ry + 0.1 * wn.x);
			emit = chrome_col * 0.1;
			rough = 0.14; spec = 0.7; mtl = 0.45;
		} else if (vcol.a > 0.25) {
			c = mix(enamel_col, vec3(0.55, 0.6, 0.75), 0.6 * smoothstep(0.55, 0.9, ry));
			rough = 0.25; spec = 0.6;
		} else {
			// the cloth behind the ribs, lit by what it hears
			float beat = 0.55 + 0.45 * sin(TIME * 1.55 + 1.2 * sin(TIME * 0.61));
			c = scale_deep_col;
			emit = scale_sea_col * (0.25 + 0.5 * beat);
			rough = 0.9; spec = 0.1;
		}
	} else if (part < 8.5) {
		// cord and piping (COLOR.r 1 the microphone's: black rubber)
		c = vcol.r > 0.5 ? mix(vec3(0.05, 0.05, 0.07), vec3(0.5, 0.55, 0.7), 0.6 * smoothstep(0.3, 0.9, ry)) : mix(satin_col, satin_hi_col, 0.8 * smoothstep(0.0, 0.8, ry));
		rough = 0.4; spec = 0.5;
	} else if (part < 9.5) {
		// her bare leg, a court shoe of midnight satin on the foot: low over the toes, high at the heel
		float top = mix(0.07, 0.096, smoothstep(0.02, -0.07, rp.z)) - 0.004;
		float vamp = smoothstep(0.055, 0.1, rp.z) * step(rp.y, 0.12);
		float shoe = max(vamp, inside(rp.y - top) * smoothstep(-0.035, -0.06, rp.z) );
		shoe = max(shoe, inside(rp.y - 0.028));
		float fw = fwidth(shoe) + 0.02;
		shoe = smoothstep(0.5 - fw, 0.5 + fw, shoe);
		vec3 sat = mix(satin_col, satin_hi_col, 0.7 * smoothstep(0.0, 0.8, ry));
		c = mix(skin_col, sat, shoe);
		back = mix(skin_col * vec3(0.5, 0.42, 0.44), vec3(0.0), shoe);
		// (the gown's own soft shade high in the slit, and the light the cloth gives back)
		c *= 1.0 - (1.0 - shoe) * 0.12 * smoothstep(0.75, 1.0, rp.y);
		emit = skin_col * vec3(0.3, 0.27, 0.29) * (1.0 - shoe);
		rough = mix(0.5, 0.3, shoe); spec = mix(0.4, 0.6, shoe);
	} else {
		// pleated satin: the collar and the sash, the pleats running round her and wandering into one another
		float pl = UV2.x * 520.0 + 1.1 * sin(ang * 2.0 + 0.7) + 0.5 * sin(ang * 5.0);
		float pfw = clamp(1.0 - fwidth(pl) * 0.4, 0.0, 1.0);
		float pleat = 0.5 + 0.5 * sin(pl);
		c = mix(satin_col * 0.55, satin_col, smoothstep(0.0, 0.7, ndv));
		c = mix(c, satin_hi_col, 0.6 * smoothstep(0.1, 0.85, ry + 0.5 * (pleat - 0.5) * pfw));
		c *= mix(1.0, 0.5 + 0.6 * smoothstep(0.0, 0.5, pleat), pfw);
		rough = 0.4; spec = 0.45;
		emit = c * 0.1;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = mtl;
	EMISSION = pow(clamp(emit, 0.0, 1.0), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
