# The Tree-topper angel (Ted, Dec 6: the seasonal pair, with Krampus). Built from scratch on the tall body, from the
# concept pictures Ted picked (tools/previews/concepts/ted_likes_*.png, reference only): "the redhead for the face,
# hair, star-halo and wings" (her eyes a little closer set than the picture's), and "the gorgeous dress": an ivory
# gown, the bodice worked in gold, puffed cap sleeves and fluffy marabou cuffs, a full skirt with gold lines down the
# front panel, gold-edged petals low on it and a scalloped gold hem; a gold crown with a star on her head, and big
# white wings streaked with gold.
#
# Her figure is the tall women's shared one (tall_figure.gd: the hourglass, its arms, hands, legs and skin weights);
# the gown is fitted over it: the bodice IS the figure's torso (its fitted-cloth surface, painted), the skirt follows
# the waist and hips before it falls, the puffs, bands and cuffs sit on the arms by the figure's surface helpers and
# all take the figure's skinning rule, so nothing parts from the body in motion.
# Everything is built in model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left, arms out in the
# T-pose) and skinned by tall_kit's Bag. One shader paints the body (SHADER: the face, the hair's strands, the gold
# work) from each vertex's rest position and part id; the wings have their own (WING_SHADER).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const WF = preload("res://scripts/tall/woman_face.gd")
const DH = preload("res://scripts/tall/drape_hair.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")
const NAME := "Treetopper"
const LABEL := "Tree-topper angel"
const ROLE := "angel"
const CROWN := "tree_star"
const CROWN_LABEL := "Tree-topper's Star"

# Her crouch (TallRig.crouch): a sinking curtsey. The thighs come forward only 22 degrees, so the knees stay inside
# the skirt; the hips drop as far as the bent legs shorten (thigh 0.567, shin 0.463: 1.03 -> 0.935), feet flat.
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -22.0], "upperleg.r": [Vector3.RIGHT, -22.0],
		"lowerleg.l": [Vector3.RIGHT, 50.0], "lowerleg.r": [Vector3.RIGHT, 50.0],
		"foot.l": [Vector3.RIGHT, -28.0], "foot.r": [Vector3.RIGHT, -28.0],
		"spine": [Vector3.RIGHT, 14.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -14.0],
	},
	"drop": 0.095,
}

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#f5d6c2", "hair": "#b97648", "hair_dark": "#6c3720", "hair_light": "#f0c08e",
	"eyes": "#4d84bf", "eyes_ring": "#1e3556", "brows": "#8a4a28", "lashes": "#2a1710",
	"lips": "#d27a7c", "blush": "#f0a09c",
	"dress": "#fbf7ec", "dress_shade": "#e9dfca", "gold": "#e8bb52", "gold_light": "#fff2b8",
	"plush": "#fffbf4", "stockings": "#f6efe4",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_HAIR := 1.0
const P_BODICE := 2.0
const P_SKIRT := 3.0
const P_PLUSH := 4.0
const P_GOLD := 5.0
const P_STOCK := 6.0
const P_GEM := 7.0
const P_SATIN := 8.0

# (Dec 30: 4.8 cm lower, so her chin is as high above her shoulders as every other woman's: her neck showed twice as long)
const HEAD_C := Vector3(0.0, 2.092, 0.012)
const HEAD_R := Vector3(0.11, 0.163, 0.14)
const EYE := Vector2(0.042, 0.012)      # an eye's middle, from HEAD_C (x out from the nose): closer set (Ted)
const PART_X := 0.025                     # her parting, a little to her left

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

# Her figure (Sara, S5: a fuller bust, the gown's neckline showing a little cleavage, nothing more): the C cup; the
# bodice's square neckline lowered a touch and softened into a scoop (NECK_V: its lowest point at her middle, its half
# width where it rises to the straps, its shape), the skin above it gathered by the bodice into a soft cleavage line.
const NECK_V := [1.692, 0.088, 3.0]


# Her body for a slot ("head", "upper", "lower"): skinned meshes on the skeleton. (The figure's bust and neckline are
# set for her while she is built, then put back as they were.)
static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var was := [F.cup, F._oy, F._ow, F._op]
	F.use_cup(F.CUP_C)
	F.use_open(NECK_V[0], NECK_V[1], NECK_V[2])
	_add(sk, slot, role, skin_hex)
	F.use_cup(was[0])
	F.use_open(was[1], was[2], was[3])


static func _add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	var m := material(skin_hex, false)
	var two := material(skin_hex, true)
	match slot:
		"head":
			# (the lower face casts no shadow on the neck and the bodice: woman_face.gd put_skin, cut under her nose)
			WF.put_skin(sk, "Topper_Head", _head_mesh(), m, HEAD_C.y + (WF.NOSE_Y - 0.01 - FACE["eye"].y) * TS + EYE.y)
			K.put(sk, "Topper_Head_Neck", _neck_mesh(), material(skin_hex, false, true))
			K.put(sk, "Topper_Hair", _hair_mesh(), two)
			if DRAPE:
				K.put(sk, "Topper_Fall", _fall_mesh(), two)
		"upper":
			K.put(sk, "Topper_Body", _body_mesh(), m)
			K.put(sk, "Topper_Bare", _bare_mesh(), material(skin_hex, false, true))
			K.put(sk, "Topper_Sleeves", _sleeve_mesh(), two)
		"lower":
			K.put(sk, "Topper_Skirt", _skirt_mesh(), two)
			K.put(sk, "Topper_Legs", _legs_mesh(), m)
			var gown: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			gown.name = "Gown"
			sk.add_child(gown)   # (before the rig's crouch: it softens the animation's swing, not the crouch)


# Her head's points in head-bone space (crowns and halos sit on it).
static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for mesh in [_head_mesh(), _cap_mesh()]:
		for p: Vector3 in (mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y > 1.922:
				out.append(to_bone * p)
	_cache["hull"] = out
	return out


# How much further back than her hull says a disc behind the head has to stand (Characters.tilt_crown), in meters: her long
# hair.
static func crown_behind() -> float:
	return 0.012


static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


# A closed surface round `c`, surf(dir) -> offset, its rows and columns closest together at the front (the face).
static func _shell(b, c: Vector3, lat: int, lon: int, surf: Callable) -> void:
	var rows := []
	for i in lat + 1:
		var w := -1.0 + 2.0 * i / lat
		var th := PI * 0.5 + PI * 0.5 * signf(w) * pow(absf(w), 1.25)
		var row := []
		for j in lon:
			var u := -1.0 + 2.0 * j / lon
			var ph := PI * signf(u) * pow(absf(u), 1.5)
			row.append(c + surf.call(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, true)


# ---------------- the head ----------------

# Her skull and face are the women's shared one (woman_face.gd), drawn a size up (TS) in her own space: from HEAD_C,
# unscaled, with WF's eye line on hers (so her painted eyes, brows and lips keep their places: WF's mouth lands within
# half a millimetre of her lips' line). Her eyes stay closer set (Ted): WF's sockets follow them ("eye"). Her nose a touch less
# prominent than WF's (at her size it would stand 3 mm further out).
const TS := 1.15
const FACE := {"mouth_w": 0.021 / TS, "smile": 0.003 / TS, "eye_w": 0.025 / TS, "eye": Vector2(EYE.x / TS, 0.0056),
		"nose": 0.7}


# A point of woman_face.gd's design space (from WF.DC) in hers (from HEAD_C).
static func _wf(q: Vector3) -> Vector3:
	return Vector3(q.x, q.y - FACE["eye"].y, q.z) * TS + Vector3(0.0, EYE.y, 0.0)


# The head's surface the way `d` points (her space, from HEAD_C).
static func _head_r(d: Vector3) -> Vector3:
	return _wf(WF.surface(d, FACE))


# The same from woman_face.gd's cached table (sub-millimetre off the face's fine forms): what the hair is built on.
static func _head_fast(d: Vector3) -> Vector3:
	return _wf(WF.surface_fast(d, FACE))


static func _head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(PALETTE["skin"]), P_SKIN)
	var from := b.v.size()
	WF.shell(b, 52, 64, FACE)
	for i in range(from, b.v.size()):
		b.v[i] = HEAD_C + _wf(b.v[i])
	_cache["head"] = F.true_normals(b, b.commit())
	return _cache["head"]


# The neck (the figure's: the torso's sheath runs up round its foot and slips inside it at about 1.93; finely round, and
# with its own true normals, so the two meet with no line where they cross): its own mesh, taking no shadows (the
# jaw's shade is painted on it in the shader, marked by the skin colour's alpha): the jaw's shadow falling across it
# came out as a dark grey band under the chin.
static func _neck_mesh() -> ArrayMesh:
	if _cache.has("neck"):
		return _cache["neck"]
	var b := K.Bag.new()
	b.paint(Color(PALETTE["skin"], 0.5), P_SKIN)
	b.use(["chest", "head"])
	F.neck(b, 2.04, 21, 32)
	_cache["neck"] = F.true_normals(b, b.commit())
	return _cache["neck"]


# ---------------- the hair ----------------

# Hair (1) or skin (0) at a point of the head: her hairline by the angle round her head (0 the front, PI the back),
# in WF's design units: high on the forehead for the face's classic thirds, down over the temples and in front of the
# ears, and low behind them (her long hair falls from there, so no skin shows under it).
const HAIRLINE := [[0.0, 0.098], [0.25, 0.094], [0.5, 0.083], [0.72, 0.06], [0.88, 0.032], [1.05, 0.0], [1.25, -0.03],
		[1.45, -0.06], [1.75, -0.09], [2.2, -0.13], [3.1416, -0.153]]


static func _hairline(p: Vector3) -> float:
	return EYE.y + (K.profile(HAIRLINE, atan2(absf(p.x), p.z)) - FACE["eye"].y) * TS


static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_fast(d)
	var line := _hairline(p)
	var m := smoothstep(line - 0.008, line + 0.01, p.y)
	# (thin where it grows from the skin over the forehead, its full volume a few centimetres back; down the sides it
	# lies over the temples and in front of the ears with a soft rolled edge of its own, standing out past the cheekbones)
	var side := smoothstep(0.7, 1.05, absf(atan2(d.x, d.z)))
	var vol := (0.014 + 0.016 * smoothstep(-0.2, 0.9, d.y)) * lerpf(lerpf(0.25, 0.62, side), 1.0, smoothstep(line, line + 0.05, p.y))
	vol += 0.03 * smoothstep(0.35, 0.95, absf(d.x)) * smoothstep(-0.6, 0.2, d.y) * smoothstep(0.9, 0.3, d.y)   # full at the sides
	vol -= 0.006 * exp(-pow((p.x - PART_X) / 0.006, 2.0)) * smoothstep(0.3, 0.7, d.y) * smoothstep(-0.3, 0.3, d.z)   # the parting
	vol += 0.009 * smoothstep(PART_X, -0.06, p.x) * smoothstep(0.2, 0.6, d.y) * smoothstep(-0.2, 0.5, d.z)   # swept over from it
	vol += 0.004 * sin(atan2(p.x, p.z) * 10.0 + p.y * 35.0) * smoothstep(line, line + 0.03, p.y)   # loose waves
	return p + d * lerpf(-0.012, vol, m)


static func _cap_mesh() -> ArrayMesh:
	if _cache.has("cap"):
		return _cache["cap"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(PALETTE["hair"], 0.0), P_HAIR)
	_shell(b, HEAD_C, 44, 72, _cap_r)
	_cache["cap"] = b.commit()
	return _cache["cap"]


# The long hair (Dec 17, the owner's note on the women's hair: the cap's rolled edge read as "a toupee on top of their
# long hair", and the locks went in toward her neck): ONE sheet from up by the crown, draping straight down over her
# back and shoulders (drape_hair.gd, the Prismatic Seraph's), fitted to her own cap (_cap_r). Its strands are painted
# by the hair's branch of SHADER (COLOR.a 0.9: UV.x across in metres, UV2.x the wave's crest). DRAPE false puts back
# the curtain and the face-framing locks in _hair_mesh.
const DRAPE := true


static func _fall_mesh() -> ArrayMesh:
	if _cache.has("fall"):
		return _cache["fall"]
	_cache["fall"] = DH.sheet(DH.cap_from(_cap_r, HEAD_C), HEAD_C, {"part": P_HAIR, "wave": 0.016})
	return _cache["fall"]


# Head to chest by height: long hair hangs from the head and lies on the back.
static func _hair_weights(p: Vector3) -> Dictionary:
	var h := smoothstep(1.9, 2.06, p.y)
	if h > 0.999:
		return {"head": 1.0}
	var s := (1.0 - h) * smoothstep(1.62, 1.42, p.y) * 0.5
	return {"head": h, "chest": (1.0 - h) - s, "spine": s}


static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(PALETTE["hair"], 0.0), P_HAIR)
	_shell(b, HEAD_C, 44, 72, _cap_r)
	if DRAPE:
		_cache["hair"] = b.commit()
		return _cache["hair"]
	# (before Dec 17) The long back: a thick curtain of waves from the crown to below the shoulder blades, wavy locks at the bottom.
	b.group()
	b.use(_hair_weights)
	b.paint(Color(PALETTE["hair"], 0.2), P_HAIR)
	var rows := []
	var n := 28
	for i in 24:
		var y := lerpf(2.22, 1.42, float(i) / 23.0)
		var outer := []
		var inner := []
		var spread := lerpf(1.85, 0.8, smoothstep(2.1, 1.78, y))   # half the arc, radians from straight back
		for j in n:
			var a := lerpf(-spread, spread, float(j) / (n - 1))   # 0 = straight back
			var dir := Vector3(sin(a), 0, -cos(a))
			var r: float
			if y > 1.98:
				var dy := clampf((y - HEAD_C.y) / HEAD_R.y, -0.98, 0.98)
				r = Vector2(dir.x * HEAD_R.x, dir.z * HEAD_R.z * 1.08).length() * sqrt(1.0 - dy * dy) + 0.034
			else:
				var k := smoothstep(1.98, 1.8, y)
				r = lerpf(0.078, Vector2(dir.x * 0.17, dir.z * 0.1).length(), k) + 0.042 + 0.03 * k
			r += 0.013 * sin(a * 7.0 + y * 11.0) + 0.006 * sin(a * 17.0 - y * 23.0)
			var p := Vector3(dir.x * r, y, dir.z * r + 0.01)
			p.y += absf(sin(a * 4.5)) * 0.07 * smoothstep(1.56, 1.42, y)   # wavy lock tips
			var th := lerpf(0.035, 0.012, smoothstep(1.7, 1.42, y))
			outer.append(p)
			inner.append(Vector3(dir.x * (r - th), p.y, dir.z * (r - th) + 0.01))
		inner.reverse()
		rows.append(outer + inner)
	b.tube(rows, true)
	# Wavy locks framing her face: a full layer of them each side, from the parting round to behind the ear, the front
	# ones falling in front of the shoulder, the rest over and behind it. Each is a rounded clump (not a ribbon),
	# its path blended between three guides that are known to clear the face, shoulders and bodice.
	b.paint(Color(PALETTE["hair"], 0.03), P_HAIR)
	var guides := [
		[Vector3(0.03, 2.26, 0.09), Vector3(0.09, 2.2, 0.105), Vector3(0.125, 2.1, 0.085), Vector3(0.128, 1.99, 0.07),
			Vector3(0.12, 1.9, 0.088), Vector3(0.11, 1.8, 0.115), Vector3(0.1, 1.7, 0.135), Vector3(0.09, 1.63, 0.14)],
		[Vector3(0.05, 2.25, 0.07), Vector3(0.115, 2.19, 0.08), Vector3(0.142, 2.08, 0.06), Vector3(0.15, 1.97, 0.055),
			Vector3(0.152, 1.87, 0.075), Vector3(0.145, 1.77, 0.1), Vector3(0.135, 1.68, 0.11), Vector3(0.12, 1.6, 0.108)],
		[Vector3(0.08, 2.27, 0.0), Vector3(0.145, 2.2, -0.01), Vector3(0.165, 2.07, -0.01), Vector3(0.175, 1.95, -0.03),
			Vector3(0.168, 1.85, -0.092), Vector3(0.142, 1.74, -0.128), Vector3(0.122, 1.62, -0.14), Vector3(0.106, 1.52, -0.142)],
	]
	const LOCKS := 9
	for side in [-1.0, 1.0]:
		for li in LOCKS:
			var s := float(li) / (LOCKS - 1) * 2.0        # 0 inner front .. 1 front .. 2 behind the shoulder
			var seed := K.hash1(li * 3.1 + side * 7.7)
			var g0: Array = guides[mini(int(s), 1)]
			var g1: Array = guides[mini(int(s), 1) + 1]
			var f := s - mini(int(s), 1)
			var pts := []
			for k in g0.size():
				var q: Vector3 = (g0[k] as Vector3).lerp(g1[k], f)
				# (fanned a little outward from the head below the crown, so the layer has depth)
				var out := Vector3(q.x, 0, q.z - 0.01).normalized() * (0.006 + 0.01 * seed) * smoothstep(2.2, 2.0, q.y)
				pts.append(Vector3(q.x * side, q.y, q.z) + Vector3(out.x * side, 0, out.z))
			# lengths differ: the tips make an uneven, natural end
			var drop := 0.04 * (seed - 0.5) + 0.03 * sin(li * 2.3)
			pts[pts.size() - 1] += Vector3(0, -drop, 0)
			b.group()
			var path := K.spline(pts, 22)
			var cnt := path.size()
			var ph := seed * TAU
			for i in cnt:
				var t := float(i) / (cnt - 1)
				var wv := smoothstep(0.12, 0.35, t)
				path[i] += Vector3(side * 0.014 * sin(t * TAU * 2.0 + ph), 0, 0.009 * cos(t * TAU * 2.0 + ph)) * wv			# the last stretch curls round toward the face
			for i in cnt:
				var t := float(i) / (cnt - 1)
				var c := smoothstep(0.82, 1.0, t)
				path[i] += Vector3(-side * 0.02 * c, 0.012 * c * c, 0.008 * c)
			# (over her bust and shoulders, never into them: each point at least this far out from the bodice)
			for i in cnt:
				var q: Vector3 = path[i]
				if q.z > 0.0 and q.y < 1.86 and absf(q.x) < 0.2:
					var front := F.torso_front(q.y, q.x, 0.0, 1.0).z + 0.024
					if q.z < front:
						path[i] = Vector3(q.x, q.y, front)
			var wide := lerpf(0.05, 0.058, seed)
			var thick := lerpf(0.016, 0.021, 1.0 - seed)
			var facing := Vector3(side * 0.6, 0, 1.0).lerp(Vector3(side, 0, -0.3), clampf(s - 0.8, 0.0, 1.0))
			b.sweep(path, facing.normalized(), 10, func(i: int, j: int) -> Vector2:
				var t := float(i) / (cnt - 1)
				# full from the scalp, swelling with the wave, tapering to a soft point
				var w := wide * (0.75 + 0.25 * sin(PI * minf(t * 1.3, 1.0))) * sqrt(maxf(0.0, 1.0 - pow(smoothstep(0.7, 1.0, t), 1.6) * 0.92))
				var h := thick * lerpf(1.0, 0.55, t)
				var a := TAU * j / 10.0
				return Vector2(cos(a) * w * 0.5, sin(a) * h * (1.0 + 0.25 * cos(2.0 * a))), true)
	_cache["hair"] = b.commit()
	return _cache["hair"]


# ---------------- the body: torso (bodice), arms, hands ----------------

static func _col(table: Array, k: int) -> Array:
	return table.map(func(r): return [r[0], r[k]])


static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the torso, one piece: the figure's fitted-cloth surface; the shader paints the bodice and the skin above its
	# neckline
	b.paint(Color(PALETTE["dress"]), P_BODICE)
	F.torso(b, 56, 1.0)
	# arms and hands: bare (the figure's). The arm's root (where it flares into the shoulder and armpit) is painted
	# as the torso, so the bodice's straps and neckline carry on across it; the arm proper is skin.
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(PALETTE["skin"]), P_SKIN)
		F.arm(b, side, P_BODICE)
		b.group()
		F.hand(b, side)
	# the gold waistband at her natural waist, over the skirt's top
	b.group()
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	var belt := []
	var segs := 56
	for yg in [[-0.019, 0.004], [-0.016, 0.0085], [0.014, 0.0085], [0.017, 0.004]]:
		belt.append(F.torso_ring(F.WAIST_Y + float(yg[0]), segs, float(yg[1]), 1.0))
	b.tube(belt, false)
	# (the torso's and the arm roots' normals from their true surfaces: no shading step where a root leaves the torso)
	# (the skin above the neckline is its own mesh, taking no shadows as her head's neck does: F.split_bare)
	var both := F.split_bare(F.true_normals(b, b.commit(), true), P_BODICE, NECK_V)
	_cache["body"] = both[0]
	_cache["bare"] = both[1]
	return _cache["body"]


static func _bare_mesh() -> ArrayMesh:
	if not _cache.has("bare"):
		_body_mesh()
	return _cache["bare"]


# The puff sleeve's stand off the arm at u (0 its inner edge on the shoulder, 1 the band), phi round from the arm's top
# toward her front: a millimetre or two at both ends, fullest over the joint, gathered in soft folds toward the band.
const PUFF_X0 := 0.165
const PUFF_X1 := 0.328
const PUFF_RINGS := 20
static func _puff_off(u: float, phi: float) -> float:
	var swell := pow(sin(PI * pow(u, 0.7)), 1.2)
	var top := 0.4 + 0.6 * smoothstep(-0.45, 0.8, cos(phi))
	var gather := 1.0 + 0.1 * cos(phi * 9.0) * smoothstep(0.4, 0.9, u)
	return 0.0025 + 0.036 * swell * top * gather


# Puffed satin cap sleeves, gathered into a gold band; fluffy marabou cuffs from below the elbow to the wrist. All on
# the figure's skinning rule, so the puff bends over the shoulder with the skin under it as the arm comes down.
static func _sleeve_mesh() -> ArrayMesh:
	if _cache.has("sleeves"):
		return _cache["sleeves"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		# the puff: satin laid over the arm's root, growing out of the dress's shoulder (its inner edge lies on it), full
		# over the top of the joint and thinner under the arm, gathered into the band. (It was a ball set on the shoulder,
		# which read as a separate piece; this follows the figure's own shoulder, so it flows on from the bodice.)
		b.group()
		b.paint(Color(PALETTE["dress"]), P_SATIN)
		var puff := []
		var pn := 36
		for i in PUFF_RINGS + 1:
			var u := float(i) / PUFF_RINGS
			var x := lerpf(PUFF_X0, PUFF_X1, u)
			var ring := []
			for j in pn:
				var phi := TAU * j / pn
				ring.append(F.arm_point(side, x, phi, _puff_off(u, phi)))
			puff.append(ring)
		b.tube(puff, false)
		# the gold band that gathers it
		b.group()
		b.paint(Color(PALETTE["gold"]), P_GOLD)
		var band := []
		for e in [[0.322, 0.003], [0.325, 0.0095], [0.342, 0.0095], [0.345, 0.003]]:
			var ring := []
			for j in 24:
				ring.append(F.arm_point(side, float(e[0]), TAU * j / 24.0, float(e[1])))
			band.append(ring)
		b.tube(band, false)
		# the marabou cuff, widening from below the elbow over the wrist
		b.group()
		b.paint(Color(PALETTE["plush"]), P_PLUSH)
		var rings := []
		var n := 16
		var m := 30
		for i in n + 1:
			var t := float(i) / n
			var x := lerpf(0.6, 1.0, t)
			var extra := lerpf(0.007, 0.052, pow(t, 1.4))
			var ring := []
			for j in m:
				var a := TAU * j / m
				var lump := 1.0 + 0.2 * (K.noise2(x * 40.0, a * 3.0 + side) - 0.5) + 0.08 * sin(a * 7.0 + x * 17.0)
				var p := F.arm_point(side, minf(x, 0.985), a, extra * lump) + Vector3(0, -0.008 * t, 0)
				if x > 0.985:
					p.x += (x - 0.985) * side
				if i == n:
					p.x += (0.035 * absf(sin(a * 7.5)) + 0.03 * K.noise2(a * 6.0, side)) * side   # wisps at the end
				ring.append(p)
			rings.append(ring)
		b.tube(rings, false)
	_cache["sleeves"] = b.commit()
	return _cache["sleeves"]


# ---------------- the skirt and legs ----------------

# The bell below the hips: [y, half width, half depth], flaring to a wide hem on the floor. Above it the skirt is fitted:
# the figure's own waist and hips, eased out (SKIRT_EASE), so the gown follows her curves before it falls.
const SKIRT := [[0.0, 0.52, 0.46], [0.1, 0.5, 0.44], [0.3, 0.445, 0.39], [0.6, 0.385, 0.335], [0.9, 0.335, 0.285],
		[1.05, 0.305, 0.25], [1.15, 0.285, 0.225], [1.25, 0.26, 0.2]]
const SKIRT_TOP := 1.405      # just under the waistband
const SKIRT_EASE := [[1.12, 0.03], [1.25, 0.015], [1.35, 0.008], [1.42, 0.006]]


# The skirt's surface at height y, `th` round from her front toward her left. Fitted to her waist and hips (never in
# again below the hips' widest), easing into a bell that falls from just under them.
static func _skirt_pt(y: float, th: float) -> Vector3:
	var fold_k := smoothstep(1.12, 0.2, y)
	var fold := 1.0 + 0.045 * sin(th * 7.0 + 0.5 * sin(th * 3.0)) * fold_k + 0.018 * sin(th * 16.0 + 1.0) * fold_k * fold_k
	var hw := K.curve(_col(SKIRT, 1), y)
	var hd := K.curve(_col(SKIRT, 2), y)
	var bell := Vector3(sin(th) * hw * fold, y, cos(th) * hd * fold - 0.025 - 0.03 * pow(1.0 - y / 1.25, 2.0))
	if cos(th) < 0.0:
		bell.z *= 1.0 + 0.22 * smoothstep(0.7, 0.0, y) * smoothstep(0.0, -0.8, cos(th))   # the train
	var k := smoothstep(1.2, 1.0, y)
	if k >= 1.0:
		return bell
	var yf := maxf(y, F.HIP_Y)
	var fit := F.torso_th(yf, th, K.curve(SKIRT_EASE, yf), 1.0)
	fit.y = y
	return fit.lerp(bell, k)


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
	b.paint(Color(PALETTE["dress"]), P_SKIRT)
	var rings := []
	var m := 72
	var rows := 46
	for i in rows + 1:
		var y := lerpf(SKIRT_TOP, 0.0, pow(float(i) / rows, 0.8))
		var ring := []
		for j in m:
			var th := TAU * j / m   # 0 = front
			var p := _skirt_pt(y, th)
			if i == rows:
				p.y = 0.01 + 0.006 * sin(th * 7.0)
			ring.append(p)
		rings.append(ring)
	b.tube(rings, false)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# Legs in ivory stockings and little gold slippers (the figure's legs and feet): hidden by the gown until she runs or
# jumps.
static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(PALETTE["stockings"]), P_STOCK)
		F.leg(b, side)
		b.group()
		b.paint(Color(PALETTE["gold"]), P_GOLD)
		F.foot(b, side, 0.003)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# ---------------- her crown: a gold circlet with a star on top ----------------

# Any angel can wear it (Characters builds it from the head's hull): a beaded gold band round the head and a beveled
# eight-pointed star standing on it, fine gold rays behind the star, a soft glow. In the head bone's space.
static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "TreeStar"
	var top := -INF
	var hs := 0.0
	for p in hull:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := hs / 0.15   # (her own head with its hair is about 0.15 wide either side)
	var mi := MeshInstance3D.new()
	mi.name = "Crown"
	mi.mesh = _crown_mesh(hull, top, k)
	mi.material_override = material("", false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.42)
	l.light_energy = 0.45
	l.omni_range = 1.4 * k
	l.light_specular = 0.0
	l.position = Vector3(0, top + 0.12 * k, 0.02 * k)
	n.add_child(l)
	return n


static func _crown_mesh(hull: PackedVector3Array, top: float, k: float) -> ArrayMesh:
	var key := "crown_%.3f_%.3f_%d" % [top, k, hull.size()]
	if _cache.has(key):
		return _cache[key]
	# the band sits round the head a little below its top: fit an ellipse to the hull there
	var yb := top - 0.06 * k
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull:
		if absf(p.y - yb) < 0.012 * k:
			rx = maxf(rx, absf(p.x))
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	if rx == 0.0:
		rx = 0.1 * k
		z0 = -0.1 * k
		z1 = 0.1 * k
	var rz := (z1 - z0) * 0.5 + 0.004 * k
	var cz := (z1 + z0) * 0.5
	rx += 0.004 * k
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	var at := func(a: float, grow: float, y: float) -> Vector3:
		return Vector3(sin(a) * (rx + grow), y, cz + cos(a) * (rz + grow))
	var h := 0.024 * k
	var band := []
	var segs := 48
	for e in [[-0.002, 0.0], [0.004, 0.003], [0.004, h - 0.003], [-0.002, h]]:
		var ring := []
		for s in segs:
			ring.append(at.call(TAU * s / segs, float(e[0]) * k, yb + float(e[1])))
		band.append(ring)
	b.tube(band, false)
	# beads along both edges, little points standing up round the top
	for row in [[0.0, 24, 0.0042], [h, 24, 0.0042]]:
		for s in int(row[1]):
			b.group()
			var a := TAU * (s + 0.5 * float(row[0] > 0.0)) / float(row[1])
			b.blob(at.call(a, 0.006 * k, yb + float(row[0])), 4, 6, func(d: Vector3) -> Vector3: return d * float(row[2]) * k)
	for s in 12:
		b.group()
		var a := TAU * s / 12.0
		var foot: Vector3 = at.call(a, 0.003 * k, yb + h)
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(cos(a), 0, -sin(a)) * 0.011 * k
		var tip := foot + Vector3.UP * 0.026 * k + out * 0.004 * k
		var i0 := b.add(foot + side)
		var i1 := b.add(foot - side)
		var i2 := b.add(tip)
		var i3 := b.add(foot + Vector3.UP * 0.008 * k + out * 0.006 * k)
		b.tri(i0, i3, i2, out)
		b.tri(i1, i2, i3, out)
		b.tri(i0, i2, i1, -out)
		b.group()
		b.blob(tip, 4, 6, func(d: Vector3) -> Vector3: return d * 0.0045 * k)
	# the star: eight points (four long), each point bevelled, on a short post at the front of the top
	var sc := Vector3(0, top + 0.07 * k, cz + rz * 0.3)
	var reach := 0.08 * k
	var pts := []
	for s in 16:
		var a := PI * 0.5 + TAU * s / 16.0
		var r := reach if s % 4 == 0 else (reach * 0.62 if s % 2 == 0 else reach * 0.24)
		pts.append(sc + Vector3(cos(a) * r, sin(a) * r, 0))
	for face in [1.0, -1.0]:
		for s in 16:
			b.group()
			var r0 := b.add(pts[s])
			var r1 := b.add(pts[(s + 1) % 16])
			var c2 := b.add(sc + Vector3(0, 0, 0.022 * k * face))
			b.tri(c2, r0, r1, Vector3(0, 0, face))
	b.group()
	b.round_tube([sc + Vector3(0, -reach * 0.3, -0.004 * k), Vector3(0, top - 0.004 * k, cz + rz * 0.18)], Vector3.FORWARD, 8,
			func(t: float) -> float: return lerpf(0.006, 0.01, t) * k)
	# fine rays behind it
	b.paint(Color(PALETTE["gold_light"]), P_GOLD)
	for s in 20:
		b.group()
		var a := TAU * s / 20.0 + 0.09 * sin(s * 2.3)
		var len := reach * (1.25 + 0.45 * K.hash1(s * 3.1))
		var dir := Vector3(cos(a), sin(a), -0.12)
		var side := Vector3(-sin(a), cos(a), 0) * 0.0028 * k
		var p0 := sc + Vector3(0, 0, -0.008 * k)
		var i0 := b.add(p0 + side)
		var i1 := b.add(p0 - side)
		var i2 := b.add(p0 + dir * len)
		var i3 := b.add(p0 + Vector3(0, 0, -0.004 * k))
		b.tri(i0, i1, i2, Vector3(0, 0, 1))
		b.tri(i0, i2, i3, side)
		b.tri(i1, i3, i2, -side)
	_cache[key] = b.commit_rigid()
	return _cache[key]


# ---------------- her wings: big, white, feather by feather, streaked with gold ----------------

const WING_ROOT := Vector3(0.09, 1.70, -0.2)
const WING_SCALE := 1.3
# the wing's bones in its own plane (x out from her back, y up): shoulder, elbow, wrist (its highest point), hand
const W_ELBOW := Vector2(0.16, 0.32)
const W_WRIST := Vector2(0.34, 0.6)
const W_HAND := Vector2(0.5, 0.5)


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Feathers"
		mi.mesh = _wing_mesh(side)
		mi.material_override = K.material("topper_wing", WING_SHADER, {"main_col": Color("#fffdf8"), "tip_col": Color("#f2e6c8"),
				"shade_col": Color("#e6dccb"), "gold_col": Color(PALETTE["gold"])})
		wing.add_child(mi)
	return n


# One feather: a vane round a quill from `root` along `dir` (in the wing's plane), rounded at the tip, cupped a little.
# UV = (across -1..1, along 0..1); UV2 = (seed, length); part = its kind (0 primary, 1 secondary, 2 covert, 3 small).
static func _feather(b, side: float, root: Vector2, dir: Vector2, len: float, wid: float, z: float, kind: float, seed: float, outer := 1.0) -> void:
	b.group()
	b.paint(Color(1, 1, 1), kind)
	var perp := Vector2(-dir.y, dir.x)
	var n := 10
	var idx := []
	for i in n:
		var u := pow(float(i) / (n - 1), 0.75)   # (rows closer together toward the tip, so it rounds smoothly)
		var c := root + dir * len * u + perp * len * 0.05 * u * u
		# full from a narrow root to a square end: WING_SHADER cuts the round tip per pixel (geometry tapering to the
		# tip came out as a row of sawteeth)
		var w := wid * (0.45 + 0.55 * smoothstep(0.0, 0.25, u)) * lerpf(1.0, 0.85, smoothstep(0.7, 1.0, u))
		var row := []
		for v in [-1.0, 0.0, 1.0]:
			var ww: float = w * (outer if v > 0.0 else 1.0)
			var q: Vector2 = c + perp * ww * v
			var cup := 0.004 * len * (1.0 - absf(v))
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, z - cup)) * WING_SCALE, Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in n - 1:
		for j in 2:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


# The wing curls back toward its tip and its outer edge.
static func _wing_warp(p: Vector3) -> Vector3:
	var out := absf(p.x)
	return Vector3(p.x, p.y, p.z - 0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out)


# Where along the leading edge (shoulder, elbow, wrist, hand) a fraction t falls.
static func _edge(t: float) -> Vector2:
	var pts := [Vector2.ZERO, W_ELBOW, W_WRIST, W_HAND]
	var f := t * 3.0
	var i := mini(int(f), 2)
	return (pts[i] as Vector2).lerp(pts[i + 1], f - i)


static func _wing_mesh(side: float) -> ArrayMesh:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(["chest"])
	# primaries: ten long flight feathers from the hand, fanning down and out, the outer ones longest
	for i in 10:
		var t := float(i) / 9.0   # 0 = innermost (at the wrist), 1 = the outermost
		var root := W_WRIST.lerp(W_HAND, t)
		var a := lerpf(-1.5, -0.98, t)
		_feather(b, side, root, Vector2(cos(a), sin(a)), lerpf(1.0, 1.15, t) - 0.12 * t * t, 0.1, 0.004 * i, 0.0, K.hash1(i + 0.5), 0.6)
	# secondaries: twelve from the arm, shorter toward the body, the inner ones on top seen from behind
	for i in 12:
		var t := float(i) / 11.0   # 0 = at the wrist, 1 = at the shoulder
		var root := W_WRIST.lerp(Vector2(0.02, 0.05), t)
		var a := lerpf(-1.5, -1.66, t)
		_feather(b, side, root, Vector2(cos(a), sin(a)), lerpf(0.98, 0.62, t), 0.11, -0.006 - 0.002 * i, 1.0, K.hash1(i + 20.5), 0.85)
	# coverts: three rows over the roots, front and back (the scalloped rows, gold-streaked), smallest at the edge
	for face in [-1.0, 1.0]:
		var rows := [[0.42, 0.085, 15, 0.26], [0.26, 0.08, 14, 0.14], [0.14, 0.065, 13, 0.05]]
		for r in rows.size():
			var len: float = rows[r][0]
			var wid: float = rows[r][1]
			var cnt: int = rows[r][2]
			var down: float = rows[r][3]
			for i in cnt:
				var t := (float(i) + 0.5 * (r % 2)) / cnt
				var e := _edge(t * 0.98 + 0.02)
				var root := e + Vector2(0, -down * 0.6 - 0.01)
				var a := lerpf(-1.62, -1.3, t)
				var z: float = -(0.018 + 0.012 * r + 0.0008 * i) * face
				_feather(b, side, root, Vector2(cos(a), sin(a)), len * lerpf(0.85, 1.0, t), wid, z, 2.0, K.hash1(i * 7.3 + r * 31.0 + face), 0.9)
	# the leading edge: soft small feathers along the wing's bones
	for face in [-1.0, 1.0]:
		for i in 18:
			var t := float(i) / 17.0
			var e := _edge(t)
			var a := lerpf(-1.75, -1.2, t) + 0.25
			_feather(b, side, e + Vector2(0, 0.02), Vector2(cos(a), sin(a)), 0.1, 0.05, -0.045 * face, 3.0, K.hash1(i * 3.7 + face * 9.0), 1.0)
	# its joints (shoulder, elbow, wrist, hand), so wing_motion.gd folds it at the elbow and wrist like a bird's
	var k := WING_SCALE
	_cache[key] = WingMotion.tag(b.commit_rigid(), WingMotion.feathered(Vector3.ZERO, Vector3(W_ELBOW.x, W_ELBOW.y, 0) * k,
			Vector3(W_WRIST.x, W_WRIST.y, 0) * k, Vector3(W_HAND.x, W_HAND.y, 0) * k))
	return _cache[key]


const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 main_col; uniform vec3 tip_col; uniform vec3 shade_col; uniform vec3 gold_col;
varying float kind;
varying vec2 sl;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
}

float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float hv(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hv(i), hv(i + vec2(1, 0)), f.x), mix(hv(i + vec2(0, 1)), hv(i + vec2(1, 1)), f.x), f.y); }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	// the round tip: a half ellipse over the last stretch (the mesh ends square)
	float tip = sqrt(max(0.0, 1.0 - pow(max(u - 0.72, 0.0) / 0.28, 2.0)));
	float av = abs(v) / max(tip, 0.001);
	// a soft edge
	float edge = 0.95 - 0.06 * vn(vec2(u * 24.0 * len + seed * 50.0, sign(v) * 3.0));
	if (av > edge) { discard; }
	// (no split vanes: through the gaps the wing's shaded inside showed as black specks)
	// barbs sweep out from the quill toward the tip
	float barbs = 0.5 + 0.5 * sin((u * len - av * 0.03) * 700.0);
	barbs = mix(barbs, 0.5, smoothstep(0.15, 0.6, fwidth(u * len * 700.0) / 6.2832));
	vec3 col = mix(main_col, tip_col, smoothstep(0.55, 1.0, u) * 0.6);
	col *= 0.96 + 0.04 * barbs;
	col = mix(col, shade_col, (1.0 - smoothstep(0.0, 0.35, u)) * 0.45);   // the covered root
	col = mix(col, shade_col, smoothstep(0.55, 0.9, av) * 0.25);
	col = mix(col, shade_col * 0.9, smoothstep(0.8, 0.95, av) * 0.35);   // each feather's own edge, so they read apart
	col *= 0.97 + 0.05 * h1(seed * 29.0);
	float quill = 1.0 - smoothstep(0.02, 0.06 * (1.0 - u * 0.7), av);
	col = mix(col, vec3(0.96, 0.92, 0.82), quill * 0.8);
	// gold: streaks of glitter down the coverts' and some inner secondaries' middles
	float gold = 0.0;
	if (kind > 1.5 && kind < 2.5 && h1(seed * 17.0) > 0.3) {
		gold = (1.0 - smoothstep(0.04, 0.14 + 0.08 * h1(seed * 3.0), av)) * smoothstep(0.1, 0.3, u) * (1.0 - smoothstep(0.75, 0.95, u));
	} else if (kind > 0.5 && kind < 1.5 && h1(seed * 5.0) > 0.5) {
		gold = (1.0 - smoothstep(0.03, 0.09, av)) * smoothstep(0.1, 0.3, u) * (1.0 - smoothstep(0.45, 0.65, u));
	}
	// glitter: fine specks, thickest along the streak, a few strays across the vane
	float glit = step(0.72, hv(floor(vec2(u * len * 320.0, v * 14.0)) + seed * 91.0));
	gold = max(gold * (0.55 + 0.45 * glit), (kind > 1.5 && kind < 2.5 ? 1.0 : 0.0) * step(0.993, hv(floor(vec2(u * len * 200.0, v * 10.0)) + seed * 17.0)));
	col = mix(col, gold_col * (0.85 + 0.4 * glit), gold * 0.9);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.85, 0.3, gold);
	METALLIC = gold * 0.55;
	SPECULAR = 0.3;
	EMISSION = pow(gold_col, vec3(2.2)) * gold * glit * 0.35;
	BACKLIGHT = vec3(0.3, 0.29, 0.27);
}
"""


# ---------------- the material ----------------

static func material(skin_hex: String, two_sided: bool, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	return K.material("topper" + ("2" if two_sided else "") + ("n" if no_shadows else ""), ("shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "", ", shadows_disabled" if no_shadows else ""]) + SHADER.replace("$NECKLINE", _neckline_code()), params)


# The bodice's neckline for the shader (the figure's line for NECK_V, whatever is set when this is asked).
static func _neckline_code() -> String:
	var was := [F._oy, F._ow, F._op]
	F.use_open(NECK_V[0], NECK_V[1], NECK_V[2])
	var code := F.neckline_code()
	F.use_open(was[0], was[1], was[2])
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 brows_col; uniform vec3 lashes_col;
uniform vec3 lips_col; uniform vec3 blush_col;
uniform vec3 dress_col; uniform vec3 dress_shade_col; uniform vec3 gold_col; uniform vec3 gold_light_col;
uniform vec3 plush_col; uniform vec3 stockings_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

const vec3 HEAD_C = vec3(0.0, 2.092, 0.012);
const vec2 EYE = vec2(0.042, 0.012);
const float HL_A[11] = float[11](0.0000, 0.2500, 0.5000, 0.7200, 0.8800, 1.0500, 1.2500, 1.4500, 1.7500, 2.2000, 3.1416);
const float HL_Y[11] = float[11](0.1183, 0.1137, 0.1010, 0.0746, 0.0424, 0.0056, -0.0289, -0.0634, -0.0979, -0.1439, -0.1704);
// her hairline (as _hairline: HAIRLINE in her space), by the angle round her head
float hairline(float az) {
	float y = HL_Y[0];
	for (int i = 0; i < 11 - 1; i++) {
		if (az > HL_A[i]) {
			float k = clamp((az - HL_A[i]) / (HL_A[i + 1] - HL_A[i]), 0.0, 1.0);
			y = mix(HL_Y[i], HL_Y[i + 1], k * k * (3.0 - 2.0 * k));
		}
	}
	return y;
}
$NECKLINE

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
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

// one eye; q from its middle, x toward the outer corner: almond-shaped, the outer corner lifted a touch
vec4 eye(vec2 q) {
	float W = 0.0245;
	float t = clamp(q.x / W, -1.0, 1.0);
	float k = max(1.0 - t * t, 0.0);
	float up = 0.0142 * pow(k, 0.55) * (1.0 + 0.1 * t) - 0.0008 + 0.002 * t;
	float lo = -0.0095 * pow(k, 0.8) + 0.0016 * t;
	float din = max(max(q.y - up, lo - q.y), abs(q.x) - W);
	vec3 col = vec3(0.0);
	float cov = 0.0;
	if (din < 0.004) {
		vec3 white = vec3(0.96, 0.93, 0.9) * (1.0 - 0.4 * smoothstep(-0.006, 0.0, q.y - up));
		vec2 iq = q - vec2(-0.0014, 0.0024);
		float r = length(iq) / 0.0113;
		float ang = atan(iq.y, iq.x);
		float streak = 0.5 + 0.5 * sin(ang * 23.0 + sin(ang * 5.0) * 2.0);
		vec3 iris = mix(eyes_col * 1.35, eyes_col * 0.7, smoothstep(0.35, 0.95, r));
		iris *= 0.85 + 0.25 * streak * smoothstep(0.4, 0.7, r);
		iris = mix(iris, vec3(0.75, 0.6, 0.35), (1.0 - smoothstep(0.38, 0.6, r)) * 0.35);
		iris = mix(iris, eyes_ring_col, smoothstep(0.84, 0.98, r));
		iris = mix(iris, vec3(0.03, 0.03, 0.05), 1.0 - smoothstep(0.34, 0.4, r));
		iris *= 1.0 - 0.5 * smoothstep(-0.007, 0.0, q.y - up);
		col = mix(white, iris, inside(r - 1.0));
		float glint = max(inside(length(iq - vec2(-0.004, 0.0044)) - 0.0026), inside(length(iq - vec2(0.0035, -0.0035)) - 0.0012) * 0.7);
		col = mix(col, vec3(1.0), glint);
		cov = inside(din);
	}
	// the lash line, thicker toward the outer corner, flicking up past it; a faint line under the eye
	float lw = mix(0.0013, 0.003, smoothstep(-0.5, 1.0, t));
	float lash = band(q.y - up - lw * 0.5, lw * 0.5) * (1.0 - smoothstep(W * 0.97, W * 1.02, abs(q.x)));
	if (q.x > 0.0) {
		vec2 a = vec2(W * 0.92, 0.0142 * pow(max(1.0 - 0.92 * 0.92, 0.0), 0.55) * 1.092 - 0.0008 + 0.002 * 0.92);
		vec2 b2 = a + vec2(0.0062, 0.0036);
		vec2 pa = q - a, ba = b2 - a;
		float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
		lash = max(lash, inside(length(pa - ba * h) - mix(0.0013, 0.0002, h)));
	}
	float under = band(q.y - lo + 0.0004, 0.00045) * (1.0 - smoothstep(0.4, 1.0, -t)) * (1.0 - smoothstep(0.85, 1.0, t)) * 0.45;
	float crease = band(q.y - up - 0.0062 + 0.0025 * t * t, 0.0005) * (1.0 - smoothstep(0.5, 0.95, abs(t))) * 0.3;
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	col = mix(col, lashes_col, under * (1.0 - cov));
	cov = max(cov, under);
	col = mix(col, skin_col * 0.72, crease * (1.0 - cov));
	cov = max(cov, crease);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec) {
	vec2 f = p.xy - HEAD_C.xy;
	float ax = abs(f.x);
	vec3 c = base;
	// warm shading on the lids, soft blush on the cheeks
	float lid = exp(-pow(abs((ax - EYE.x) / 0.025), 2.0) - pow(abs((f.y - EYE.y - 0.012) / 0.009), 2.0));
	c = mix(c, c * vec3(0.88, 0.76, 0.74), lid * 0.5);
	// (high on the cheekbones, out from under the eyes: lower down it read as puffy pads on the new face)
	float cheek = exp(-pow(abs((ax - 0.07) / 0.023), 2.0) - pow(abs((f.y + 0.014) / 0.014), 2.0));
	c = mix(c, blush_col, cheek * 0.34);
	// contour: the sides of the face and under the cheekbones a shade deeper, the nose's sides too
	c *= 1.0 - 0.05 * smoothstep(0.07, 0.11, ax) * smoothstep(0.03, -0.08, f.y);
	c *= 1.0 - 0.06 * exp(-pow(abs((ax - 0.0125) / 0.004), 2.0) - pow(abs((f.y + 0.01) / 0.02), 2.0));
	// nostrils, faint
	c = mix(c, c * 0.7, inside(length((vec2(ax, f.y) - vec2(0.0063, -0.0376)) / vec2(0.0024, 0.0012)) - 1.0) * 0.28);
	// lips: a cupid's bow over a fuller lower lip, smiling
	float lx = f.x / 0.024;
	float mouth = -0.0695 + 0.003 * lx * lx;
	float upper_top = -0.0695 + 0.0065 * pow(max(1.0 - abs(lx), 0.0), 0.55) - 0.0014 * exp(-pow(abs(f.x / 0.0045), 2.0)) + 0.0007 * exp(-pow(abs((ax - 0.006) / 0.0032), 2.0));
	float upper = step(abs(lx), 1.0) * inside(f.y - upper_top) * inside(mouth - f.y);
	float lower_bot = -0.0695 - 0.0098 * sqrt(max(1.0 - pow(abs(f.x / 0.021), 2.0), 0.0));
	float lower = inside(lower_bot - f.y) * inside(f.y - mouth) * step(ax, 0.021);
	c = mix(c, lips_col * 0.88, upper);
	c = mix(c, lips_col, lower);
	c = mix(c, lips_col * 1.25 + 0.05, lower * exp(-pow(abs(f.x / 0.008), 2.0) - pow(abs((f.y + 0.0755) / 0.0018), 2.0)) * 0.6);
	c = mix(c, lips_col * 0.45, band(f.y - mouth, 0.0006) * (1.0 - smoothstep(0.98, 1.12, abs(lx))));
	c = mix(c, c * 0.8, exp(-pow(abs((ax - 0.0255) / 0.0025), 2.0) - pow(abs((f.y + 0.067) / 0.003), 2.0)) * 0.6);   // the smile's corners
	if (max(upper, lower) > 0.5) { rough = 0.32; spec = 0.6; }
	// brows: defined, arched, fuller at the inner end
	float bx = (ax - EYE.x - 0.002) / 0.029;
	float by = f.y - EYE.y - 0.027 - 0.007 * (1.0 - pow(abs(bx - 0.25), 2.0));
	float bw = mix(0.0021, 0.0008, smoothstep(-0.9, 1.0, bx));
	float brow = band(by, bw) * (1.0 - smoothstep(0.85, 1.05, abs(bx)));
	brow *= 0.85 + 0.15 * n3(vec3(f * 2500.0, 1.0));
	c = mix(c, brows_col, clamp(brow, 0.0, 1.0) * 0.92);
	// the eyes
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	vec4 e = eye(q);
	c = mix(c, e.rgb, e.a);
	if (e.a > 0.5) { rough = 0.08; spec = 0.8; }
	return c;
}

vec3 sparkle(vec3 p, vec3 v, float dens) {
	vec3 cell = floor(p * dens);
	float h = h3(cell);
	float s = step(0.965, h) * pow(max(dot(normalize(vec3(h3(cell + 1.0), h3(cell + 2.0), h3(cell + 3.0)) - 0.5), v), 0.0), 6.0);
	return vec3(1.0, 0.92, 0.7) * s;
}

// a damask motif, mirrored left and right in each cell: a C-scroll, a bud, a leaf
float damask(vec2 q) {
	vec2 g = fract(q) - 0.5;
	g.x = abs(g.x);
	vec2 c1 = g - vec2(0.2, 0.06);
	float r1 = length(c1);
	float a1 = atan(c1.y, c1.x);
	float scroll = band(r1 - 0.15, 0.03) * (1.0 - step(-0.6, a1) * step(a1, 1.1));
	float bud = inside(length(g - vec2(0.33, 0.06)) - 0.045);
	float leaf = band(length((g - vec2(0.0, -0.2)) * vec2(2.4, 1.0)) - 0.13, 0.03);
	float stem = band(g.x, 0.022) * step(abs(g.y - 0.08), 0.2);
	float dotc = inside(length(g - vec2(0.0, 0.38)) - 0.05);
	return clamp(max(max(scroll, bud), max(max(leaf, stem), dotc)), 0.0, 1.0);
}

void fragment() {
	vec3 c = vcol.rgb;
	float rough = 0.6;
	float spec = 0.35;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	if (part < 0.5) {
		// skin, warm, with a faint glow through thin parts; the face painted on the head's front
		c = skin_col;
		// (a soft neutral fill on the face, as the other women's heads have: under woman_face.gd's nose and cheekbones the
		// warm back-light read as orange-brown marks; below the jaw it is her body's own, so the neck and bodice match)
		// (Dec 9: the same fill all the way down the neck; her body eases its skin's fill to it up her chest)
		back = vec3(0.63, 0.55, 0.5);
		c *= 0.98 + 0.03 * n3(rp * 140.0);
		if (vcol.a > 0.4 && vcol.a < 0.6) {
			// (the neck takes no shadows. It is the face's own tone down to the bodice (Ted, Dec 9: the warm jaw's shade
			// painted here read as a darker, more orange band): only a soft, light, neutral shade just under her chin,
			// whose underside is at about 1.96)
			float sh = smoothstep(1.937, 1.972, rp.y) * (0.45 + 0.55 * smoothstep(-0.03, 0.03, rp.z - HEAD_C.z));
			c *= mix(vec3(1.0), vec3(0.93, 0.9, 0.89), sh);
		}
		if (rp.y > 1.922 && rp.z > 0.02) {
			c = face(c, rp, rough, spec);
		}
		// the hairline painted on the skin just under the cap's edge (as _hairline), so the cap's coarse border
		// fades into fine roots instead of a jagged line
		if (rp.y > 1.952) {
			vec3 q = rp - HEAD_C;
			float line = hairline(atan(abs(q.x), q.z));
			float roots = 0.5 + 0.5 * sin(atan(q.x - 0.025, q.z) * 260.0 + n3(rp * 300.0) * 3.0);
			float hl = smoothstep(line - 0.016, line + 0.002, q.y + 0.004 * roots);
			c = mix(c, mix(hair_dark_col, hair_col, 0.6) * 0.95, hl * 0.9);
		}
	} else if (part < 1.5) {
		// copper hair: locks of slightly different tones, fine strands, a shine, darker underneath
		vec3 d = rp - HEAD_C;
		float s = vcol.a < 0.005 ? atan(d.x - 0.025, d.z) * 30.0 : UV.x * vcol.a * 400.0;
		s += (n3(rp * 18.0) - 0.5) * 0.6;
		float lockn = n3(vec3(s * 0.35, rp.y * 4.0, 1.0));
		float tone = 0.88 + 0.22 * lockn;
		float fine = 0.5 + 0.5 * sin(s * 12.566);
		fine = mix(fine, 0.5, smoothstep(0.2, 0.7, fwidth(s * 2.0)));
		float lift = smoothstep(1.45, 2.28, rp.y);
		c = mix(hair_dark_col, hair_col, 0.5 + 0.5 * lift) * tone * (0.93 + 0.08 * fine);
		float a = atan(d.x, d.z);
		float shine = exp(-pow(abs((rp.y - 2.182 + 0.02 * sin(a * 3.0)) / 0.03), 2.0)) * 0.45 + exp(-pow(abs((rp.y - 1.82 - 0.04 * sin(a * 7.0 + rp.x * 30.0)) / 0.05), 2.0)) * 0.2;
		c = mix(c, hair_light_col, shine * (0.6 + 0.4 * fine));
		if (vcol.a > 0.85) { c *= mix(0.8, 1.0, UV2.x); }   // (the draping sheet's waves: the troughs a shade deeper)
		if (!FRONT_FACING) { c *= 0.8; }
		rough = 0.42;
		spec = 0.45;
		back = hair_col * 0.25;
	} else if (part < 2.5) {
		// the bodice: ivory satin, a stomacher of gold embroidery down the front, gold along the scooped neckline
		// (the figure's line: NECK_V); skin above it
		float ax = abs(rp.x);
		float front = smoothstep(-0.01, 0.03, rp.z);
		float neck = mix(mix(1.765, min(neck_line(ax), 1.895), front), 1.895, smoothstep(0.085, 0.1, ax));
		float d_neck = rp.y - neck;
		if (d_neck > 0.0) {
			c = skin_col * cleave_ao(rp);
			// (up her chest and neck the skin's fill eases to her face's, so face, neck and chest share one shade tone:
			// Ted, Dec 9, "in shade the base of the neck and upper chest go dark/mauve")
			back = mix(skin_col * vec3(0.5, 0.2, 0.15) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
			// (her collarbones are the figure's own shape now: tall_figure.gd's _collarbones, no painted line)
		} else {
			c = dress_col;
			float w = mix(0.034, 0.088, smoothstep(1.41, 1.7, rp.y));
			float panel = (1.0 - smoothstep(w - 0.001, w + 0.001, ax)) * step(0.5, front);
			float emb = damask(vec2(rp.x, rp.y - 1.41) * 46.0) * panel;
			float rims = (band(ax - w, 0.0016) + band(ax - w + 0.006, 0.0009)) * step(0.5, front) * step(rp.y, neck);
			float edge = band(d_neck + 0.006, 0.0042);
			float beads = inside(length(vec2(fract((rp.x + rp.z) * 110.0) - 0.5, (d_neck + 0.0125) * 110.0)) - 0.32) * step(abs(d_neck + 0.0125), 0.004);
			float g = clamp(max(max(emb, rims), max(edge, beads)), 0.0, 1.0);
			c = mix(c, gold_col * (0.82 + 0.35 * n3(rp * 300.0)), g);
			if (g > 0.5) { metal = 0.75; rough = 0.3; emit = sparkle(rp, v, 900.0) * 2.0; }
			else { rough = 0.36; spec = 0.5; }
			float fold = fold_ao(rp);
			c *= fold;
			metal *= fold;
			emit *= fold;
		}
	} else if (part < 3.5) {
		// the skirt: ivory, three gold lines down each side of the front panel, a gold column of embroidery down
		// its middle, gold-edged petals low on it, a scalloped gold hem
		float a = atan(rp.x, rp.z);
		float R = length(rp.xz);
		float ap = abs(a);
		float e = mix(0.16, 0.6, smoothstep(1.4, 0.0, rp.y));
		float dm = (ap - e) * R;
		float lines = max(band(dm, 0.0028), max(band(dm - 0.014, 0.0012), band(dm + 0.014, 0.0012)));
		float in_panel = 1.0 - smoothstep(-0.016, -0.012, dm);
		float colw = mix(0.012, 0.04, smoothstep(1.38, 0.5, rp.y));
		float column = (1.0 - smoothstep(colw - 0.001, colw + 0.001, abs(a * R))) * damask(vec2(a * R, rp.y) * 60.0) * step(0.55, rp.y);
		column = max(column, band(abs(a * R) - colw, 0.0011) * step(0.55, rp.y));
		// petals: rows of rounded petals hanging point down, each row laid over the one above it (scales)
		vec2 pq = vec2(a * R, rp.y - 0.08) / vec2(0.075, 0.06);
		float petal = 0.0;
		float petal_line = 0.0;
		float vein = 0.0;
		float pshade = 0.0;
		for (int k = 0; k < 3; k++) {
			float row = floor(pq.y) + float(k) - 1.0;
			if (row < 0.0 || row > 6.0) { continue; }
			vec2 g = vec2(pq.x + 0.5 * mod(row, 2.0), pq.y);
			vec2 pf = vec2(fract(g.x) - 0.5, g.y - row - 0.5);
			float keep = row < 5.0 ? 1.0 : step(0.45, h3(vec3(floor(g.x), row, 3.0)));
			// round at the top, drawn to a soft point at the bottom
			float shape = length(pf * vec2(1.0, pf.y > 0.0 ? 0.62 : 0.85 + 0.6 * abs(pf.x))) - 0.56;
			if (shape < 0.0 && keep > 0.5) {
				// the lowest row wins (it lies on top)
				petal = 1.0;
				petal_line = band(shape, 0.03);
				vein = band(pf.x, 0.018) * step(-0.45, pf.y) * step(pf.y, 0.3) * 0.7;
				pshade = smoothstep(-0.15, 0.0, shape);
				break;
			}
		}
		float pmask = in_panel * step(0.075, rp.y);
		petal *= pmask;
		petal_line *= pmask;
		vein *= pmask;
		// the hem: a gold scallop with a glittering band under it
		float sc = abs(sin(a * R / 0.06 * 3.14159));
		float hem = rp.y - 0.06 - 0.022 * sc;
		float hem_line = max(band(hem, 0.0022), band(hem + 0.01, 0.0011));
		float hem_band = inside(hem + 0.012) * step(0.004, rp.y) * 0.7;
		c = mix(dress_col, dress_shade_col, 0.22 * (1.0 - smoothstep(-0.2, 0.6, NORMAL.y)));
		c = mix(c, c * 0.9, petal * pshade);                                // each petal shaded toward its edge
		c = mix(c, vec3(1.0, 0.995, 0.98), petal * (1.0 - pshade) * 0.5);
		float g = clamp(max(max(lines, column), max(max(petal_line, vein), max(hem_line, hem_band))), 0.0, 1.0);
		c = mix(c, gold_col * (0.82 + 0.35 * n3(rp * 260.0)), g);
		rough = 0.4;
		spec = 0.5;
		if (g > 0.5) { metal = 0.7; rough = 0.3; emit = sparkle(rp, v, 700.0) * 1.8; }
		if (!FRONT_FACING) { c *= 0.72; }
	} else if (part < 4.5) {
		// marabou: soft white fluff
		float fur = n3(rp * 180.0) * 0.6 + n3(rp * 480.0) * 0.4;
		c = plush_col * (0.84 + 0.2 * fur);
		rough = 0.95;
		spec = 0.15;
		back = plush_col * 0.4;
		if (!FRONT_FACING) { c *= 0.8; }
	} else if (part < 5.5) {
		c = mix(gold_col, gold_light_col, 0.3 * n3(rp * 90.0) + 0.25 * vcol.b * step(0.9, vcol.g));
		metal = 0.6;
		rough = 0.28;
		emit = gold_col * 0.1 + sparkle(rp * 3.0, v, 300.0) * 1.5;
	} else if (part < 6.5) {
		c = stockings_col;
		rough = 0.55;
	} else if (part < 7.5) {
		c = vec3(0.75, 0.08, 0.12);
		rough = 0.15;
		spec = 0.8;
	} else {
		// satin: the puffed sleeves
		c = mix(dress_col, dress_shade_col, 0.25 * (1.0 - smoothstep(-0.3, 0.7, NORMAL.y)));
		rough = 0.34;
		spec = 0.55;
		if (!FRONT_FACING) { c *= 0.7; }
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(back, vec3(2.2));
	RIM = 0.15;
	RIM_TINT = 0.5;
}
"""
