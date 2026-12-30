# The Alchemist (angel; Dec 9, Ted's pick: "Alchemist A49 but without that shit in his hands, just some cool gloves,
# with H45"; the picture is tools/previews/concepts/batch_dec9b/A49_alchemist.png, the face A38's). A young man on the
# tall men's figure (tall_figure_m.gd, M), in Ted's blue (#002766, "it looks the best on every model") and gold:
#   - his head (alchemist_head.gd): spiky blue hair swept up, dark round tinted goggles in gold eyecups;
#   - a long white coat with a tall standing collar (white outside, navy lining, gold-piped), open down the front over
#     a navy waistcoat: lapels lying back over his chest, gold piping down both front edges, round the hem, the lapels'
#     edges and the collar's; roomy sleeves with navy cuffs; the skirt open from the waist, swinging on Krampus's four
#     coat panels (krampus.gd CoatPanels), lined in navy (two-sided: its back faces are the lining);
#   - the waistcoat (#002766, a faint damask) with two rows of gold buttons and gold piping, pointed at its hem, a white
#     shirt in its V and a bow tie in the fade's lighter blue (Dec 17: it was a cravat; Ted: "a nice bow tie");
#   - nothing in his hands (Ted): navy leather gloves with flared gold gauntlet cuffs and a gold plate over the back of
#     each hand (Ted liked "the beautiful golden things in A37");
#   - his bandolier (Ted: "some kind of waist, or diagonal-across-the-chest belt that has vials of things in them"): a
#     leather strap from his right shoulder across his chest to his left hip, six little corked vials of glowing potions
#     in leather loops on it (the liquid sways and bubbles in the shader, each on its own clock); a gold buckle;
#   - navy trousers, dark boots with two gold-buckled straps each;
#   - his crown (alchemist_halo.gd, "potion_halo"): a thin gold ring over his head, tiny vials hanging from it on fine
#     chains, bubbling, now and then a curl of steam;
#   - his wings (alchemist_wings.gd): A25's shape, golden feathers at the root fading to #002766 at the tips.
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose), skinned by K's Bag; one shader
# (SHADER) paints everything but his head and wings from the rest position, part id, COLOR and UVs.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/alchemist_head.gd")
const KR = preload("res://scripts/tall/krampus.gd")

const NAME := "Alchemist"
const LABEL := "Alchemist"
const ROLE := "angel"
const CROWN := "potion_halo"
const CROWN_LABEL := "Alchemist's Crown"
# Colours as seen (Ted's blue exactly for the navy; the lighter blues from his clear fade).
const PALETTE := {
	"skin": "#efc6a8",
	"coat": "#f7f5ef", "coat_shade": "#bfc8d8",
	"navy": "#002766", "navy_dark": "#001233", "navy_hi": "#0e408f",
	"gold": "#d4a83c", "gold_dark": "#7a5418", "gold_hi": "#fff1c0", "brass": "#b0843a",
	"shirt": "#f7f5ef", "cravat": "#4f7bc3", "cravat_hi": "#92b8f4",
	"glove": "#001944",
	"leather": "#6e4529", "leather_dark": "#38200f",
	"boot": "#0b1630", "sole": "#15110e",
	"glass": "#dcecff", "cork": "#b08355",
}

# Part ids (CUSTOM0.w, SHADER).
const P_SKIN := 0.0
const P_COAT := 1.0        # COLOR.a: 1 the body (UV.x round from his left front edge, m; UV2.x the row's length), 0.8 the
                           # skirt (the same from his right front edge), 0.7 a lapel (UV.x 0 the fold .. 1 its edge), 0.6 a
                           # sleeve, 0.5 the collar's outside (UV.y 0 its foot .. 1 its top)
const P_NAVY := 2.0        # COLOR.a: 1 the waistcoat, 0.8 the collar's lining, 0.6 a cuff, 0.5 the trousers
const P_GOLD := 3.0        # COLOR.a: 1 polished, 0.9 engraved (the gauntlets and hand plates)
const P_SHIRT := 4.0       # COLOR.a: 1 the shirt, 0.5 the bow tie's wings, 0.45 its knot
const P_GLOVE := 5.0
const P_BOOT := 6.0        # COLOR.a: 1 the leather, 0.5 the sole, 0.3 a strap
const P_LEATHER := 7.0     # the bandolier (UV.x across -1..1, UV.y along in m) and the vials' loops
const P_GLASS := 8.0       # a vial: COLOR.r its potion (index / 10), UV (round 0..1, up 0..1)
const P_CORK := 9.0

const LEG_SWING := {
	"keep": {"upperleg.l": 0.8, "upperleg.r": 0.8, "lowerleg.l": 0.8, "lowerleg.r": 0.8},
	"crouched": {"upperleg.l": 0.5, "upperleg.r": 0.5, "lowerleg.l": 0.65, "lowerleg.r": 0.65},
}

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(H.PALETTE["skin"])
	var m := material(skin, false)
	var panels: bool = KR.CoatPanels.ensure_bones(sk)    # (before the first K.put makes the skin)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "AL_Body", _body_mesh(), m)
			K.put(sk, "AL_Waistcoat", _waistcoat_mesh(), m)
			K.put(sk, "AL_Coat", _coat_mesh(), m)
			K.put(sk, "AL_Skirt", KR.CoatPanels.remapped(_skirt_mesh(), sk, panels), material(skin, true))
			K.put(sk, "AL_Trims", _trims_mesh(), m)
			K.put(sk, "AL_Bandolier", _bandolier_mesh(), m)
			K.put(sk, "AL_WingMounts", _wing_mounts_mesh(), m)
			if panels:
				var cp: SkeletonModifier3D = KR.CoatPanels.new()
				cp.name = "CoatPanels"
				sk.add_child(cp)
			# (the long coat shortens his stride a little: gown_modifier.gd, before the rig's crouch)
			var swing: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			swing.name = "CoatStride"
			swing.keep = LEG_SWING["keep"]
			swing.crouched = LEG_SWING["crouched"]
			sk.add_child(swing)
		"lower":
			K.put(sk, "AL_Legs", _legs_mesh(), m)


static func hull() -> PackedVector3Array:
	return H.hull()


static func crown(hull: PackedVector3Array) -> Node3D:
	return load("res://scripts/tall/alchemist_halo.gd").crown(hull)


static func wings(skin := "") -> Node3D:
	return load("res://scripts/tall/alchemist_wings.gd").wings(skin)


# ================================================================ small tools

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _smaxf(a: float, b: float, k: float) -> float:
	return 0.5 * (a + b + sqrt((a - b) * (a - b) + k * k))


# The torso angle (M.torso_point's a) of a point near the torso.
static func _surf_a(p: Vector3) -> float:
	var y := clampf(p.y, M.CROTCH_Y, M.TOP_Y)
	var hw := K.curve(M._col(M.TORSO, 1), y)
	var hd := K.curve(M._col(M.TORSO, 2), y)
	var zc := K.curve(M._col(M.TORSO, 3), y)
	return atan2((p.z - zc) / hd, p.x / hw)


static func _surf_n(p: Vector3) -> Vector3:
	return M.torso_normal(clampf(p.y, 1.0, 1.94), _surf_a(p), 1.0)


# A lathe round `axis` through c: prof = [[r, h], ...] (bottom middle, out, up, back in at the top).
static func _lathe(b, c: Vector3, axis: Vector3, x0: Vector3, prof: Array, segs: int) -> void:
	var ax := axis.normalized()
	var xa := (x0 - ax * x0.dot(ax)).normalized()
	var ya := ax.cross(xa)
	var base: int = b.v.size()
	var m := prof.size()
	for i in m:
		for j in segs:
			var a := TAU * j / segs
			var r := float(prof[i][0])
			b.add(c + ax * float(prof[i][1]) + (xa * cos(a) + ya * sin(a)) * r, Vector2(float(j) / segs, float(i) / (m - 1)))
	for i in m - 1:
		var dr := float(prof[i + 1][0]) - float(prof[i][0])
		var dh := float(prof[i + 1][1]) - float(prof[i][1])
		for j in segs:
			var j2 := (j + 1) % segs
			var a := TAU * (j + 0.5) / segs
			var o := (xa * cos(a) + ya * sin(a)) * dh - ax * dr
			b.tri(base + i * segs + j, base + i * segs + j2, base + (i + 1) * segs + j2, o)
			b.tri(base + i * segs + j, base + (i + 1) * segs + j2, base + (i + 1) * segs + j, o)


# A domed gold button at p facing n, r its radius.
static func _button(b, p: Vector3, n: Vector3, r: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	var x0 := Vector3.UP.cross(n)
	if x0.length_squared() < 0.01:
		x0 = Vector3.RIGHT
	_lathe(b, p - n * 0.001, n, x0, [[0.0, 0.0], [r, 0.0], [r * 0.95, r * 0.4], [r * 0.6, r * 0.7], [0.0, r * 0.8]], 8)


# ================================================================ the coat's shape

const WAIST := 1.3             # the coat body's bottom (inside the skirt's top)
const SKIRT_TOP := 1.37
const HEM_Y := 0.42            # the skirt's hem (a little below his knees)
const NECK_TOP := 1.893        # the coat body's top (the collar stands on it)
const BREAK_Y := 1.45          # where the lapels end down his front

# The opening's half width down his front (x on the coat's surface): narrow at his throat, widest over his chest.
const OPEN := [[1.26, 0.084], [1.37, 0.087], [1.45, 0.093], [1.55, 0.1], [1.65, 0.103], [1.75, 0.098], [1.82, 0.088],
		[1.87, 0.078], [1.9, 0.073]]


static func open_x(y: float) -> float:
	return K.curve(OPEN, y)


# The opening's edge as an angle from his front (th: 0 his front, + his left).
static func th_open(y: float) -> float:
	return PI * 0.5 - M.front_a(minf(y, M.TOP_Y), open_x(y))


# How far the coat stands off his body at (y, a): a little room over the chest, falling straight past the belly.
const FRONT_FILL := [[1.25, 0.008], [1.36, 0.014], [1.45, 0.018], [1.55, 0.017], [1.64, 0.014], [1.72, 0.011], [1.8, 0.007],
		[1.87, 0.002], [1.95, 0.0]]
static func coat_d(y: float, a: float) -> float:
	var s := sin(a)
	var front := smoothstep(0.15, 0.8, s)
	var back := smoothstep(0.2, 0.85, -s)
	return 0.013 + K.curve(FRONT_FILL, y) * front + 0.004 * back * g(y - 1.68, 0.12)


# The waistcoat's distance off him (inside the coat by about half a centimetre and more).
static func vest_d(y: float, a: float) -> float:
	return 0.0065 + 0.55 * K.curve(FRONT_FILL, y) * smoothstep(0.15, 0.8, sin(a))


# A point on the coat at (y, a), `extra` further out (drawn in under each arm's root, where the sleeve covers it).
static func coat_pt(y: float, a: float, extra := 0.0) -> Vector3:
	var dip := M._root_dip(y, a) * 2.5
	return M.torso_out(y, a, coat_d(y, a) + extra - dip, 1.0)


# ================================================================ the body: gloves, and the trousers over his hips

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	# the trousers over his hips (seen up the open front of the skirt), up inside the waistcoat
	b.paint(Color(1, 1, 1, 0.5), P_NAVY)
	M.torso(b, 24, 1.0, 0.004, M.CROTCH_Y, 1.33)
	for side: float in [-1.0, 1.0]:
		# the glove: navy leather up the wrist into the sleeve, over the hand
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GLOVE)
		M.arm_tube(b, side, 0.84, 0.985, 0.0025, 16, false)
		b.group()
		M.hand(b, side, 0.0025)
		_gauntlet(b, side)
		_hand_plate(b, side)
	_cache["body"] = b.commit()
	return _cache["body"]


# The gauntlet's flared gold cuff round his wrist, its rim rolled.
static func _gauntlet(b, side: float) -> void:
	b.paint(Color(1, 1, 1, 0.9), P_GOLD)
	var xs := [0.868, 0.872, 0.885, 0.915, 0.945, 0.962, 0.968, 0.962]
	var ds := [0.004, 0.009, 0.0105, 0.0115, 0.0145, 0.019, 0.0165, 0.012]
	var rings := []
	for k in xs.size():
		var ring := []
		for j in 22:
			var phi := TAU * j / 22.0
			# (a point over the back of the wrist: the cuff rises to a shallow peak on top)
			var peak := 0.004 * pow(maxf(cos(phi), 0.0), 3.0) * smoothstep(0.9, 0.96, float(xs[k]))
			ring.append(M.arm_point(side, float(xs[k]) + peak, phi, float(ds[k])))
		rings.append(ring)
	b.group()
	b.tube(rings, false)


# The gold plate over the back of his hand: a domed shield following the glove, its rim rolled, a ridge down its middle.
static func _hand_plate(b, side: float) -> void:
	b.paint(Color(1, 1, 1, 0.9), P_GOLD)
	var d := 0.0025
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var nt := 7
	var nz := 7
	var rows := []
	var rim := []
	for i in nt:
		var t := lerpf(0.08, 0.78, float(i) / (nt - 1))
		var x := lerpf(0.972, 1.086, t)
		var hw := lerpf(0.0395, 0.0445, smoothstep(0.0, 0.45, t)) - 0.003 * smoothstep(0.85, 1.0, t) + d
		var hh := lerpf(0.0285, 0.016, smoothstep(0.0, 0.7, t)) + d
		# (narrower toward the knuckles, a rounded point at the wrist end)
		var span := hw * lerpf(0.62, 0.78, smoothstep(0.0, 0.4, float(i) / (nt - 1))) * lerpf(1.0, 0.8, smoothstep(0.6, 1.0, float(i) / (nt - 1)))
		var row := []
		for k in nz:
			var u := float(k) / (nz - 1) * 2.0 - 1.0
			var zz := u * span
			var top := hh * sqrt(maxf(1.0 - pow(zz / hw, 2.0), 0.0))
			var ridge := 0.0016 * exp(-pow(u / 0.25, 2.0))
			row.append(Vector3(x * side, M.ARM_Y - 0.002 + top + 0.0024 + ridge, z0 + zz))
		rows.append(row)
	b.group()
	b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3.UP)
	# the rolled rim round the plate
	for k in nz:
		rim.append(rows[0][k])
	for i in range(1, nt):
		rim.append(rows[i][nz - 1])
	for k in range(nz - 2, -1, -1):
		rim.append(rows[nt - 1][k])
	for i in range(nt - 2, 0, -1):
		rim.append(rows[i][0])
	rim.append(rim[0])
	b.group()
	b.round_tube(rim, Vector3.UP, 5, func(_t: float) -> float: return 0.0017, false)


# ================================================================ the waistcoat

const VEST_TOP := 1.888


# Its hem's height by |x|: two points either side of the middle, rising to his sides.
static func vest_hem(ax: float) -> float:
	return 1.19 + 0.055 * smoothstep(0.05, 0.17, ax) - 0.024 * g(ax - 0.04, 0.028)


static func _waistcoat_mesh() -> ArrayMesh:
	if _cache.has("vest"):
		return _cache["vest"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 1), P_NAVY)
	var cols := 34
	var nr := 24
	var rows := []
	for i in nr + 1:
		var v := float(i) / nr
		var row := []
		for j in cols + 1:
			var th := lerpf(-1.4, 1.4, float(j) / cols)
			var a := PI * 0.5 - th
			var x0 := M.torso_point(1.4, a, 1.0).x
			var y := lerpf(vest_hem(absf(x0)), VEST_TOP, v)
			row.append(M.torso_out(y, a, vest_d(y, a), 1.0))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return _surf_n(p))
	# a rolled edge along the hem (its points and the notch between)
	var hem := []
	for j in cols + 1:
		hem.append((rows[0][j] as Vector3) + Vector3(0, 0.001, 0))
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.round_tube(hem, Vector3.BACK, 5, func(_t: float) -> float: return 0.0021, false)
	# two rows of gold buttons
	for side: float in [-1.0, 1.0]:
		for y: float in [1.255, 1.33, 1.405, 1.48, 1.555, 1.63]:
			var x := 0.04 * side
			var a := M.front_a(y, x)
			var p := M.torso_out(y, a, vest_d(y, a), 1.0)
			_button(b, p, _surf_n(p), 0.0072)
	_cache["vest"] = b.commit()
	return _cache["vest"]


# ================================================================ the coat: body and sleeves

static func _coat_mesh() -> ArrayMesh:
	if _cache.has("coat"):
		return _cache["coat"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 1), P_COAT)
	var cols := 44
	var rows := []
	var uvs := []
	var uv2s := []
	for y: float in _coat_ys():
		var t0 := th_open(y)
		var row := []
		for j in cols + 1:
			var th := lerpf(t0, TAU - t0, float(j) / cols)
			row.append(coat_pt(y, PI * 0.5 - th))
		var arc := [0.0]
		for j in cols:
			arc.append(float(arc[j]) + (row[j + 1] as Vector3).distance_to(row[j]))
		var u := []
		var u2 := []
		for j in cols + 1:
			u.append(Vector2(arc[j], y))
			u2.append(Vector2(arc[cols], 0.0))
		rows.append(row)
		uvs.append(u)
		uv2s.append(u2)
	b.grid(rows, func(p: Vector3) -> Vector3: return _surf_n(p), false, uvs, uv2s)
	# ---- the sleeves, each grown out of the coat at its root
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_COAT)
		var srings := []
		for x: float in _sleeve_xs():
			var ring := []
			for j in 22:
				ring.append(_sleeve_pt(side, x, TAU * j / 22.0))
			srings.append(ring)
		b.tube(srings, false)
	# ---- two gold buttons at the back of the waist, over the skirt's seam
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	for da: float in [-0.24, 0.24]:
		var p := coat_pt(1.393, -PI * 0.5 + da)
		_button(b, p, _surf_n(p), 0.0078)
	_cache["coat"] = b.commit()
	return _cache["coat"]


const SLEEVE_END := 0.885


# The coat body's ring heights: closer over the shoulders and round the chest's fullest.
static func _coat_ys() -> Array:
	var out := [WAIST]
	var y := WAIST
	while y < NECK_TOP - 0.004:
		var step := 0.03
		step = minf(step, lerpf(0.03, 0.008, g(y - 1.9, 0.05)))
		step = minf(step, lerpf(0.03, 0.016, g(y - 1.62, 0.06)))
		y = minf(y + step, NECK_TOP)
		out.append(y)
	if out[-1] < NECK_TOP:
		out.append(NECK_TOP)
	return out


static func _sleeve_xs() -> Array:
	var out := []
	var x := M.ARM_X0
	while x < SLEEVE_END - 0.002:
		out.append(x)
		var step := 0.028
		step = minf(step, lerpf(0.028, 0.005, g(x - M.ARM_X0, 0.025)))
		step = minf(step, lerpf(0.028, 0.012, g(x - 0.26, 0.07)))
		step = minf(step, lerpf(0.028, 0.014, g(x - M.ELBOW_X, 0.05)))
		x += step
	out.append(SLEEVE_END)
	return out


# The sleeve at x, phi: out of the coat at the root (the coat's distance out where each part of the root's foot loop
# lies), then a tailored sleeve, close over the upper arm, easing off the forearm a little toward the cuff.
static func _sleeve_raw(side: float, x: float, phi: float) -> Vector3:
	var s := clampf((x - M.ARM_X0) / (M.ARM_JOIN - M.ARM_X0), 0.0, 1.0)
	var f: Array = M._foot(phi)
	var fy := float(f[4].x)
	var fa := float(f[4].y)
	var at_foot := coat_d(fy, fa) - M._root_dip(fy, fa) * 2.5
	var d := lerpf(at_foot, 0.0075, smoothstep(0.0, 1.0, s))
	if s >= 1.0:
		d = 0.0075
	d += 0.003 * smoothstep(0.5, 0.9, x)
	return M.arm_point(side, x, phi, d)


static func _sleeve_pt(side: float, x: float, phi: float) -> Vector3:
	var here := _sleeve_raw(side, x, phi)
	var stiff := 0.55 * smoothstep(0.4, 0.55, x)
	if stiff <= 0.0:
		return here
	var c := M.arm_center(side, x)
	var x0 := 0.46
	var r0 := (_sleeve_raw(side, x0, phi) - M.arm_center(side, x0)).length()
	var r1 := r0 + 0.003
	var a := lerpf(r0, r1, clampf((x - x0) / (SLEEVE_END - x0), 0.0, 1.0))
	var m := (M.arm_point(side, x, phi) - c).length() + 0.0055
	var r := _smaxf(a, m, 0.006)
	var fold := 0.004 * pow(sin(clampf((x - 0.56) / 0.15, 0.0, 1.0) * PI * 2.5), 2.0) * smoothstep(0.54, 0.58, x) \
			* smoothstep(0.72, 0.68, x) * smoothstep(-0.4, 0.7, sin(phi))
	var stiffp := c + (here - c).normalized() * (r + fold)
	return here.lerp(stiffp, stiff)


# ================================================================ the skirt: on Krampus's four coat panels

# [y, half width, half depth, centre z]: from the waist (just outside the coat's body there) flaring to the hem; it
# hangs straighter behind than at the sides (the wings fold down his back).
const SKIRT := [[0.42, 0.332, 0.245, -0.005], [0.6, 0.306, 0.226, -0.004], [0.8, 0.281, 0.206, -0.002], [0.98, 0.257, 0.186, 0.0],
		[1.1, 0.239, 0.167, -0.003], [1.2, 0.224, 0.151, -0.004], [1.29, 0.21, 0.138, -0.002], [1.37, 0.201, 0.133, 0.004]]


static func _skirt_col(k: int) -> Array:
	var key := "skirt_col_%d" % k
	if not _cache.has(key):
		_cache[key] = SKIRT.map(func(r): return [r[0], r[k]])
	return _cache[key]


static func _skirt_point(y: float, a: float) -> Vector3:
	var hw := K.curve(_skirt_col(1), y)
	var hd := K.curve(_skirt_col(2), y)
	var zc := K.curve(_skirt_col(3), y)
	var c := cos(a)
	var s := sin(a)
	var p := Vector3(signf(c) * pow(absf(c), 0.85) * hw, y, signf(s) * pow(absf(s), 0.85) * hd + zc)
	# soft folds, deepening toward the hem
	var fold := 1.0 + 0.03 * sin(a * 7.0 + 1.1) * smoothstep(1.25, 0.6, y) + 0.012 * sin(a * 13.0 + 0.4) * smoothstep(1.1, 0.5, y)
	return Vector3(p.x * fold, y, zc + (p.z - zc) * fold)


# The skirt's opening down his front (x of each front edge): the coat's at the waist, widening to the hem.
static func _skirt_open_x(y: float) -> float:
	return lerpf(open_x(SKIRT_TOP), 0.2, pow(smoothstep(SKIRT_TOP, HEM_Y, y), 1.15))


# Half the opening as an angle round the skirt (found where its edge has that x).
static func _gap(y: float) -> float:
	var want := _skirt_open_x(y)
	var lo := 0.0
	var hi := 1.3
	for i in 20:
		var mid := (lo + hi) * 0.5
		if _skirt_point(y, PI * 0.5 - mid).x < want:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


static func _skirt_weights(p: Vector3) -> Dictionary:
	var dz := p.z - 0.02
	var a := absf(atan2(p.x, dz))
	var h := smoothstep(1.35, 1.02, p.y)
	var fr := smoothstep(2.05, 1.05, a)
	var sl := smoothstep(-0.22, 0.22, p.x / maxf(Vector2(p.x, dz).length(), 0.001))
	var out := {}
	var base := M.body_weights(p)
	for k in base:
		out[k] = base[k] * (1.0 - h)
	var st: Array = KR.CoatPanels.STANDINS
	out[st[0]] = h * sl * fr + 0.0001
	out[st[1]] = h * (1.0 - sl) * fr + 0.0001
	out[st[2]] = h * sl * (1.0 - fr) + 0.0001
	out[st[3]] = h * (1.0 - sl) * (1.0 - fr) + 0.0001
	return M._top4(out)


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(_skirt_weights)
	b.paint(Color(1, 1, 1, 0.8), P_COAT)
	var rows := []
	var uvs := []
	var uv2s := []
	var cols := 52
	var nr := 24
	var gaps := []
	for i in nr + 1:
		var t := float(i) / nr
		var y := lerpf(SKIRT_TOP, HEM_Y, t)
		var gp := _gap(y)
		gaps.append(gp)
		var row := []
		for j in cols + 1:
			var a := PI * 0.5 - gp - (TAU - 2.0 * gp) * float(j) / cols
			var p := _skirt_point(y, a)
			if i == nr:
				p.y -= 0.006 * K.noise2(j * 0.6, 2.0)
			row.append(p)
		var arc := [0.0]
		for j in cols:
			arc.append(float(arc[j]) + (row[j + 1] as Vector3).distance_to(row[j]))
		var u := []
		var u2 := []
		for j in cols + 1:
			u.append(Vector2(arc[j], y))
			u2.append(Vector2(arc[cols], 0.0))
		rows.append(row)
		uvs.append(u)
		uv2s.append(u2)
	# (rows run his left edge round behind him to his right: reversed, so UV.x starts at his right front edge)
	for i in rows.size():
		rows[i].reverse()
		var L: float = (uv2s[i][0] as Vector2).x
		var u: Array = uvs[i]
		u.reverse()
		for j in u.size():
			u[j] = Vector2(L - (u[j] as Vector2).x, (u[j] as Vector2).y)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - 0.02), false, uvs, uv2s)
	# gold piping down each front edge and round the waist seam
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	for side: float in [-1.0, 1.0]:
		var pts := []
		for i in 25:
			var y := lerpf(SKIRT_TOP - 0.004, HEM_Y + 0.003, float(i) / 24.0)
			pts.append(_skirt_point(y, PI * 0.5 - _gap(y) * side))
		b.group()
		b.round_tube(pts, Vector3.BACK, 6, func(_t: float) -> float: return 0.0028)
	var seam := []
	for j in cols + 1:
		seam.append((rows[0][j] as Vector3) + Vector3(0, -0.001, 0))
	b.group()
	b.round_tube(seam, Vector3.UP, 5, func(_t: float) -> float: return 0.0024, false)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# ================================================================ the trims: lapels, collar, cuffs, shirt and bow tie

const LAPEL_W := 0.056


static func lapel_w(y: float) -> float:
	return LAPEL_W * smoothstep(BREAK_Y, 1.64, y) * (1.0 - 0.72 * smoothstep(1.74, NECK_TOP, y))


# A point on the collar: th round from his front (toward his left), v 0 its foot (inside the coat's top) .. 1 its top;
# off: + outward, - inward (its two faces).
static func collar_pt(th: float, v: float, off: float) -> Vector3:
	var a := PI * 0.5 - th
	var y0 := NECK_TOP - 0.012
	var p0 := coat_pt(NECK_TOP, a)
	var zc := M.neck_zc(NECK_TOP)
	var hv := Vector2(p0.x, (p0.z - zc) / 1.05)
	var r0 := hv.length() - 0.003
	var dirh := hv / maxf(r0, 1e-5)
	dirh = dirh.normalized()
	var back := 0.5 - 0.5 * cos(th)
	var ytop := lerpf(1.95, 1.995, back)
	var y := lerpf(y0, ytop, v)
	var r := r0 + 0.005 * v + 0.016 * v * v + off
	return Vector3(dirh.x * r, y, zc + dirh.y * r * 1.05)


static func _trims_mesh() -> ArrayMesh:
	if _cache.has("trims"):
		return _cache["trims"]
	var b := K.Bag.new()
	b.use(M.rule())
	# ---- the lapels: lying back over his chest from the break up to the collar, a gold-piped edge, the fold rolled
	for side: float in [-1.0, 1.0]:
		var rows := []
		var uvs := []
		var outer := []
		var fold := []
		var ny := 18
		for i in ny + 1:
			var y := lerpf(BREAK_Y, NECK_TOP - 0.002, float(i) / ny)
			var w := lapel_w(y)
			var row := []
			var u := []
			for k in 5:
				var x := open_x(y) + w * float(k) / 4.0
				var a := M.front_a(y, x * side)
				row.append(coat_pt(y, a, 0.0058 - 0.0016 * float(k) / 4.0))
				u.append(Vector2(float(k) / 4.0, y))
			rows.append(row)
			uvs.append(u)
			outer.append(row[4])
			fold.append(row[0])
		b.group()
		b.paint(Color(1, 1, 1, 0.7), P_COAT)
		b.grid(rows, func(p: Vector3) -> Vector3: return _surf_n(p), false, uvs)
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		b.group()
		b.round_tube(outer, Vector3.UP, 5, func(t: float) -> float: return 0.0021 * (0.4 + 0.6 * smoothstep(0.0, 0.12, t)), false)
		# the front edge: a gold-piped roll from his waist up the opening to the collar
		var edge := []
		for i in 26:
			var y := lerpf(WAIST + 0.004, NECK_TOP - 0.002, float(i) / 25.0)
			var a := M.front_a(y, open_x(y) * side)
			edge.append(coat_pt(y, a, 0.0015 + 0.003 * smoothstep(BREAK_Y - 0.03, BREAK_Y + 0.02, y)))
		b.group()
		b.round_tube(edge, Vector3.UP, 6, func(_t: float) -> float: return 0.0029, false)
	# ---- the standing collar: round the back of his neck from one lapel's top to the other, flaring out; white
	# outside, navy inside, gold piping round its top and down its front edges (riding the chest: the neck turns in it)
	b.use(["chest"])
	var tc := th_open(NECK_TOP)
	var ccols := 32
	var cr := 8
	var outs := []
	var ins := []
	var cuv := []
	for i in cr + 1:
		var v := float(i) / cr
		var ro := []
		var ri := []
		var u := []
		for j in ccols + 1:
			var th := lerpf(tc, TAU - tc, float(j) / ccols)
			ro.append(collar_pt(th, v, 0.0022))
			ri.append(collar_pt(th, v, -0.0022))
			u.append(Vector2(float(j) / ccols, v))
		outs.append(ro)
		ins.append(ri)
		cuv.append(u)
	var zc := M.neck_zc(NECK_TOP)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_COAT)
	b.grid(outs, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - zc), false, cuv)
	b.group()
	b.paint(Color(1, 1, 1, 0.8), P_NAVY)
	b.grid(ins, func(p: Vector3) -> Vector3: return -Vector3(p.x, 0.0, p.z - zc), false, cuv)
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	var top := []
	for j in ccols + 1:
		top.append(collar_pt(lerpf(tc, TAU - tc, float(j) / ccols), 1.0, 0.0))
	b.group()
	b.round_tube(top, Vector3.UP, 6, func(_t: float) -> float: return 0.0029, false)
	for e: float in [tc, TAU - tc]:
		var fe := []
		for i in cr + 1:
			fe.append(collar_pt(e, float(i) / cr, 0.0))
		b.group()
		b.round_tube(fe, Vector3.UP, 6, func(_t: float) -> float: return 0.0029, false)
	# ---- the cuffs: navy bands round the sleeves' ends, gold-piped at both edges
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		var rings := []
		var xs := [0.808, 0.812, 0.82, 0.87, 0.882, 0.889]
		var ds := [0.0, 0.004, 0.005, 0.005, 0.004, 0.0]
		for k in xs.size():
			var ring := []
			for j in 22:
				var phi := TAU * j / 22.0
				var x: float = minf(float(xs[k]), SLEEVE_END)
				var p := _sleeve_pt(side, x, phi)
				var c := M.arm_center(side, x)
				ring.append(p + (p - c).normalized() * (float(ds[k]) - (0.003 if k == xs.size() - 1 else 0.0)) + Vector3(float(xs[k]) - x, 0, 0) * side)
			rings.append(ring)
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_NAVY)
		b.tube(rings, false)
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		for k: int in [1, 4]:
			var pr: Array = rings[k].duplicate()
			pr.append(pr[0])
			b.group()
			b.round_tube(pr, Vector3.RIGHT, 5, func(_t: float) -> float: return 0.0019, false)
	# ---- the shirt's collar: a white band round his neck above the waistcoat
	b.paint(Color(1, 1, 1, 1), P_SHIRT)
	var srings := []
	for k in 6:
		var y := lerpf(1.874, 1.93, float(k) / 5.0)
		var ring := []
		for j in 28:
			var an := TAU * j / 28.0
			var r := M.neck_skin_r(y) + 0.0032 + (0.0018 if k == 5 else 0.0)
			ring.append(Vector3(cos(an) * r, y, M.neck_zc(y) + sin(an) * r * 1.05))
		srings.append(ring)
	b.group()
	b.tube(srings, false)
	# ---- the bow tie (Ted, Dec 17: the cravat "just sorta ends"; "a nice bow tie"): a pinched knot at the front of the
	# collar and two butterfly wings, broad at their ends, curving back a little round his neck. COLOR.a 0.45 the knot,
	# 0.5 the wings (the shader's crease lines run out from the knot across the wings).
	var ty := 1.884
	var kz := M.neck_zc(ty) + (M.neck_skin_r(ty) + 0.0062) * 1.05 + 0.005
	var kc := Vector3(0.0, ty, kz)
	b.paint(Color(1, 1, 1, 0.5), P_SHIRT)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.blob(kc + Vector3(side * 0.0275, 0.0, -0.0016), 10, 18, func(d: Vector3) -> Vector3:
			# a pillow: the sphere squared off, the wing's height growing from the knot out to its end
			var ex := signf(d.x) * pow(absf(d.x), 0.55)
			var ey := signf(d.y) * pow(absf(d.y), 0.7)
			var s := (ex * side + 1.0) * 0.5
			var hh := 0.0066 + 0.0118 * smoothstep(0.0, 1.0, s)
			# (the end's middle dips in a little: a butterfly's notch)
			hh *= 1.0 - 0.16 * pow(s, 6.0) * (1.0 - absf(ey))
			var dz := 0.0048 * d.z * (1.0 - 0.25 * s)
			return Vector3(0.0262 * ex, hh * ey + 0.001 * sin(s * PI), dz - 0.0075 * s * s))
	b.paint(Color(1, 1, 1, 0.45), P_SHIRT)
	b.group()
	b.blob(kc + Vector3(0.0, 0.0, 0.0012), 8, 14, func(d: Vector3) -> Vector3:
		var ex := signf(d.x) * pow(absf(d.x), 0.7)
		var ey := signf(d.y) * pow(absf(d.y), 0.7)
		return Vector3(ex * 0.0086, ey * 0.0094 * (1.0 - 0.12 * ex * ex), d.z * 0.006))
	_cache["trims"] = b.commit()
	return _cache["trims"]


# ================================================================ the bandolier and its vials

const VIALS := 6
# its path round him: th from his front toward his left; y high over his right shoulder, low at his left hip
const BAND_Y0 := 1.6
const BAND_AMP := 0.29
const BAND_W := 0.021          # half its width
const BAND_T := 0.0026         # half its thickness
const VIAL_THS := [-0.2, 0.05, 0.28, 0.5, 0.71, 0.92]
const VIAL_POTIONS := [0, 1, 2, 3, 4, 5]
const VIAL_R := 0.0132
const VIAL_L := 0.084


# The things the strap lies over, as points (the sleeves' roots over his right shoulder, the skirt's top at his hip).
static func _band_cloud() -> PackedVector3Array:
	if _cache.has("band_cloud"):
		return _cache["band_cloud"]
	var pts := PackedVector3Array()
	for x: float in _sleeve_xs():
		if x > 0.36:
			break
		for j in 40:
			pts.append(_sleeve_pt(-1.0, x, TAU * j / 40.0))
	for i in 8:
		var y := lerpf(SKIRT_TOP, 1.2, float(i) / 7.0)
		for j in 60:
			pts.append(_skirt_point(y, TAU * j / 60.0))
	_cache["band_cloud"] = pts
	return pts


# Where the strap lies at th: on the coat, lifted over whatever the cloud has outside it there.
static func _band_at(th: float) -> Array:
	var y := BAND_Y0 - BAND_AMP * sin(th)
	var a := PI * 0.5 - th
	var q := coat_pt(y, a)
	var n := M.torso_normal(minf(y, 1.94), a, 1.0)
	var lift := 0.0
	for s: Vector3 in _band_cloud():
		var dv := s - q
		var along := dv.dot(n)
		if along < -0.02:
			continue
		if (dv - n * along).length() < 0.012:
			lift = maxf(lift, along)
	return [q + n * (lift + 0.0115), n]


static func _band_path() -> Array:
	if _cache.has("band_path"):
		return _cache["band_path"]
	var n := 72
	var raw := []
	var nrm := []
	for i in n:
		var e := _band_at(TAU * i / n)
		raw.append(e[0])
		nrm.append(e[1])
	# smoothed round the loop (a strap doesn't follow every bump)
	for pass_i in 3:
		var sm := []
		for i in n:
			sm.append((raw[(i + n - 1) % n] as Vector3) * 0.25 + (raw[i] as Vector3) * 0.5 + (raw[(i + 1) % n] as Vector3) * 0.25)
		# (never sinking back under the surface it was lifted to)
		for i in n:
			var out := ((raw[i] as Vector3) - (sm[i] as Vector3)).dot(nrm[i])
			if out > 0.0:
				sm[i] = (sm[i] as Vector3) + (nrm[i] as Vector3) * out
		raw = sm
	_cache["band_path"] = [raw, nrm]
	return _cache["band_path"]


static func _bandolier_mesh() -> ArrayMesh:
	if _cache.has("band"):
		return _cache["band"]
	var b := K.Bag.new()
	b.use(M.rule())
	var bp := _band_path()
	var path: Array = bp[0]
	var nrm: Array = bp[1]
	var n := path.size()
	# ---- the strap: a flat leather band round the loop (UV.x across -1..1, UV.y along in metres)
	b.paint(Color(1, 1, 1, 1), P_LEATHER)
	var sec := [Vector2(-1.0, -1.0), Vector2(-1.0, 0.6), Vector2(-0.85, 1.0), Vector2(0.85, 1.0), Vector2(1.0, 0.6), Vector2(1.0, -1.0)]
	var base: int = b.v.size()
	var frames := []
	var along := 0.0
	for i in n + 1:
		var k := i % n
		var p: Vector3 = path[k]
		var t: Vector3 = ((path[(k + 1) % n] as Vector3) - (path[(k + n - 1) % n] as Vector3)).normalized()
		var nn: Vector3 = (nrm[k] as Vector3)
		nn = (nn - t * nn.dot(t)).normalized()
		var sd := t.cross(nn).normalized()
		frames.append([p, t, nn, sd])
		if i > 0:
			along += p.distance_to(frames[i - 1][0])
		for s: Vector2 in sec:
			b.add(p + sd * s.x * BAND_W + nn * s.y * BAND_T, Vector2(s.x, along))
	var m := sec.size()
	for i in n:
		for j in m:
			var j2 := (j + 1) % m
			var a := base + i * m + j
			var bb := base + i * m + j2
			var c := base + (i + 1) * m + j2
			var d := base + (i + 1) * m + j
			var mid := (frames[i][0] as Vector3)
			var o: Vector3 = (b.v[a] + b.v[bb] + b.v[c] + b.v[d]) * 0.25 - mid
			b.tri(a, bb, c, o)
			b.tri(a, c, d, o)
	# ---- the buckle: a gold frame and its tongue high on his right chest
	var bi := int(round(fposmod(-0.62, TAU) / TAU * n)) % n
	var bf: Array = frames[bi]
	_buckle(b, bf[0], bf[1], bf[2], bf[3], 0.024, 0.028)
	# ---- the vials: each in a leather loop, standing across the strap (pointing up its side), corked
	for k in VIALS:
		var th: float = VIAL_THS[k]
		var f := fposmod(th, TAU) / TAU * n
		var i0 := int(floorf(f)) % n
		var i1 := (i0 + 1) % n
		var w := f - floorf(f)
		var p: Vector3 = (frames[i0][0] as Vector3).lerp(frames[i1][0], w)
		var t: Vector3 = (frames[i0][1] as Vector3).lerp(frames[i1][1], w).normalized()
		var nn: Vector3 = (frames[i0][2] as Vector3).lerp(frames[i1][2], w).normalized()
		var axis := t.cross(nn).normalized()
		if axis.y < 0.0:
			axis = -axis
		_vial(b, p + nn * (BAND_T + VIAL_R + 0.0014) + axis * 0.006, axis, nn, int(VIAL_POTIONS[k]), VIAL_R, VIAL_L)
		# its loop: a leather band round the vial's middle, stitched to the strap
		b.paint(Color(1, 1, 1, 1), P_LEATHER)
		var lc := p + nn * (BAND_T + VIAL_R + 0.0014) + axis * 0.006
		var xa := t
		var ya := nn
		var rings := []
		for e: float in [-0.008, 0.008]:
			var ring := []
			for j in 12:
				var an := TAU * j / 12.0
				var rr := VIAL_R + 0.0022
				var q := lc + axis * e + (xa * cos(an) + ya * sin(an)) * rr
				# (flattened against the strap behind)
				var back := (q - lc).dot(nn)
				if back < -(VIAL_R - 0.002):
					q += nn * (-(VIAL_R - 0.002) - back)
				ring.append(q)
			rings.append(ring)
		b.group()
		b.tube(rings, false)
	_cache["band"] = b.commit()
	return _cache["band"]


# A buckle on the strap at p: t along it, nn out of it, sd across; w, h its outer size along and across.
static func _buckle(b, p: Vector3, t: Vector3, nn: Vector3, sd: Vector3, w: float, h: float) -> void:
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	var c := p + nn * (BAND_T + 0.0016)
	var pts := []
	for i in 21:
		var a := TAU * float(i % 20) / 20.0
		var cx := cos(a)
		var sy := sin(a)
		pts.append(c + t * signf(cx) * pow(absf(cx), 0.45) * w * 0.5 + sd * signf(sy) * pow(absf(sy), 0.45) * h * 0.5)
	b.group()
	b.round_tube(pts, nn, 6, func(_t: float) -> float: return 0.0022, false)
	b.group()
	b.round_tube([c - t * w * 0.5 + nn * 0.0005, c + t * w * 0.05 + nn * 0.0022], nn, 5, func(_t: float) -> float: return 0.0015)


# A little corked glass vial centred at c along `axis` (nn: toward the viewer, for its round's start): a round foot, a
# straight body, a shoulder into a short neck, a gold lip, a cork. COLOR.r: its potion / 10; UV.y up the glass 0..1.
static func _vial(b, c: Vector3, axis: Vector3, nn: Vector3, potion: int, r: float, L: float) -> void:
	var ax := axis.normalized()
	var xa := nn.cross(ax).normalized()
	var ya := ax.cross(xa)
	var bot := c - ax * L * 0.5
	# [radius, height] up the glass (0 .. L * 0.8), then the lip and cork
	var prof := [[0.0, 0.0], [r * 0.55, r * 0.12], [r * 0.88, r * 0.42], [r, r * 0.95], [r, L * 0.58], [r * 0.94, L * 0.64],
			[r * 0.62, L * 0.7], [r * 0.56, L * 0.76]]
	var segs := 12
	var gb: int = b.v.size()
	b.group()
	b.paint(Color(potion / 10.0 + 0.001, 0, 0, 1), P_GLASS)
	var top_h := float(prof[-1][1])
	for i in prof.size():
		for j in segs:
			var a := TAU * j / segs
			b.add(bot + ax * float(prof[i][1]) + (xa * cos(a) + ya * sin(a)) * float(prof[i][0]),
					Vector2(float(j) / segs, float(prof[i][1]) / top_h))
	for i in prof.size() - 1:
		for j in segs:
			var j2 := (j + 1) % segs
			var a := TAU * (j + 0.5) / segs
			var o := (xa * cos(a) + ya * sin(a)) + ax * (0.0 if i > 1 else -1.0)
			b.tri(gb + i * segs + j, gb + i * segs + j2, gb + (i + 1) * segs + j2, o)
			b.tri(gb + i * segs + j, gb + (i + 1) * segs + j2, gb + (i + 1) * segs + j, o)
	# the lip: a gold collar round the neck
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	_lathe(b, bot + ax * (L * 0.74), ax, xa, [[r * 0.5, 0.0], [r * 0.72, 0.0], [r * 0.74, L * 0.07], [r * 0.5, L * 0.07]], 10)
	# the cork, a little proud of the lip, its top rounded
	b.group()
	b.paint(Color(1, 1, 1, 1), P_CORK)
	_lathe(b, bot + ax * (L * 0.8), ax, xa, [[r * 0.5, 0.0], [r * 0.6, L * 0.06], [r * 0.56, L * 0.16], [r * 0.3, L * 0.2], [0.0, L * 0.205]], 9)


# ================================================================ the wings' mounts (Dec 11)
# Ted: "his model's wings are not actually attached". The wings' roots (alchemist_wings.gd WING_ROOT) sit just under his
# coat's back now, and each comes out of a mount on it: a domed leather pad (stitched round, gold piping, four rivets),
# riding over the bandolier where that crosses it, a gold cup round the wing's leading edge where it leaves the pad, and a
# leather strap across his back joining the two pads.
const MOUNT_R := Vector2(0.05, 0.062)   # the pad's half width, half height
const MOUNT_H := 0.009                  # its dome


# How far off the coat (along its normal n at q) something must stand to clear the bandolier there, faded out across
# `fade` past the strap's edge (0 where the strap isn't).
static func _band_clear(q: Vector3, n: Vector3, fade: float) -> float:
	var path: Array = _band_path()[0]
	var best := 0.0
	for i in path.size():
		var bp: Vector3 = path[i]
		var dv := bp - q
		var side := (dv - n * dv.dot(n)).length()
		if side > BAND_W + fade:
			continue
		var k := smoothstep(BAND_W + fade, BAND_W, side)
		best = maxf(best, (dv.dot(n) + BAND_T + 0.0015) * k)
	return best


# A point on the coat's back at (x, y) (x along his width), `off` out along its normal; [point, normal].
static func _back_pt(x: float, y: float, off: float) -> Array:
	var a := -PI * 0.5
	for i in 30:   # (the back angle whose point is at x)
		var p := coat_pt(y, a)
		a += (x - p.x) * 3.0
	var n := M.torso_normal(minf(y, 1.94), a, 1.0)
	return [coat_pt(y, a) + n * off, n]


static func _wing_mounts_mesh() -> ArrayMesh:
	if _cache.has("mounts"):
		return _cache["mounts"]
	var AW = load("res://scripts/tall/alchemist_wings.gd")
	var b := K.Bag.new()
	b.use(M.rule())
	var root0: Vector3 = AW.WING_ROOT
	var segs := 20
	var rhos := [0.0, 0.3, 0.55, 0.75, 0.88, 0.95, 1.0]
	var dome := [1.0, 0.97, 0.88, 0.72, 0.5, 0.3, 0.0]
	for side: float in [-1.0, 1.0]:
		var c := Vector2(root0.x * side + 0.012 * side, root0.y + 0.006)
		var at := func(rho: float, th: float, lift: float) -> Array:
			var x := c.x + cos(th) * MOUNT_R.x * rho
			var y := c.y + sin(th) * MOUNT_R.y * rho
			var s: Array = _back_pt(x, y, 0.0)
			var q: Vector3 = s[0]
			var n: Vector3 = s[1]
			var off := maxf(lift, _band_clear(q, n, 0.012) + lift * 0.5)
			return [q + n * off, n]
		# the pad (UV.x its radius 0..1: the stitching runs round at 0.78; UV.y round it in metres)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_LEATHER)
		var rows := []
		var uvs := []
		for i in rhos.size():
			var row := []
			var urow := []
			for j in segs + 1:
				var th := TAU * j / segs
				var e: Array = at.call(maxf(float(rhos[i]), 0.0005), th, 0.0012 + MOUNT_H * float(dome[i]))
				row.append(e[0])
				urow.append(Vector2(float(rhos[i]), th * 0.056))
			rows.append(row)
			uvs.append(urow)
		var cen: Vector3 = _back_pt(c.x, c.y, -0.05)[0]
		b.grid(rows, func(p: Vector3) -> Vector3: return p - cen, false, uvs)
		# the gold piping round its edge
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		var ring := []
		for j in segs + 1:
			var th := TAU * j / segs
			var e: Array = at.call(0.93, th, 0.0012 + MOUNT_H * 0.4)
			var p: Vector3 = e[0]
			var n: Vector3 = e[1]
			var tg := Vector3(-sin(th) * MOUNT_R.x, cos(th) * MOUNT_R.y, 0.0).normalized()
			var sd := tg.cross(n).normalized()
			var r5 := []
			for k in 5:
				var ph := TAU * k / 5.0
				r5.append(p + (n * sin(ph) + sd * cos(ph)) * 0.0026)
			ring.append(r5)
		b.tube(ring, false)
		# four rivets
		for k in 4:
			var th := PI * 0.25 + PI * 0.5 * k
			var e: Array = at.call(0.8, th, 0.0012 + MOUNT_H * 0.62)
			_button(b, e[0], e[1], 0.0052)
		# the cup round the wing's leading edge, where it leaves the pad: its floor hides the edge's root
		var ax: Vector3 = (AW._wj(AW.G_ELBOW, side) as Vector3).normalized()
		var dn0: Vector2 = AW._edge_dn(0.0)
		var root: Vector3 = Vector3(root0.x * side, root0.y, root0.z) + (AW._wing_warp(Vector3(dn0.x * 0.012 * side, dn0.y * 0.012, 0.0)) as Vector3) * AW.WING_SCALE
		var x0 := Vector3(0, 0, -1).cross(ax).normalized()
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		_lathe(b, root + ax * 0.004, ax, x0, [[0.0, -0.016], [0.047, -0.016], [0.052, -0.004], [0.05, 0.01], [0.046, 0.016],
				[0.042, 0.014], [0.042, -0.004], [0.0, -0.004]], 16)
	# the strap across his back between the pads
	b.group()
	b.paint(Color(1, 1, 1, 1), P_LEATHER)
	var n_s := 18
	var srows := []
	var suvs := []
	var x_end := root0.x + 0.012 - MOUNT_R.x * 0.7
	for i in n_s + 1:
		var x := lerpf(-x_end, x_end, float(i) / n_s)
		var y := root0.y + 0.006 - 0.012 * (1.0 - pow(x / x_end, 2.0))
		var row := []
		var urow := []
		for v: float in [-1.0, -0.85, 0.85, 1.0]:
			var e: Array = _back_pt(x, y + v * 0.011, 0.0)
			var q: Vector3 = e[0]
			var n: Vector3 = e[1]
			var off := maxf(0.0025, _band_clear(q, n, 0.01) + 0.001) + (0.002 if absf(v) < 0.9 else 0.0005)
			row.append(q + n * off)
			urow.append(Vector2(v, x))
		srows.append(row)
		suvs.append(urow)
	var sc: Vector3 = _back_pt(0.0, root0.y, -0.05)[0]
	b.grid(srows, func(p: Vector3) -> Vector3: return p - sc, false, suvs)
	_cache["mounts"] = b.commit()
	return _cache["mounts"]


# ================================================================ trousers and boots

const BOOT_TOP := 0.37


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		# the trousers, down into the boots
		b.group()
		b.paint(Color(1, 1, 1, 0.5), P_NAVY)
		var rings := []
		for y: float in M.leg_ys(M.LEG_TOP, BOOT_TOP - 0.05):
			var ring := []
			for j in 18:
				ring.append(M.leg_point(side, y, TAU * j / 18.0, 0.007 + 0.006 * smoothstep(0.9, 0.55, y)))
			rings.append(ring)
		b.tube(rings, false)
		# the boot's shaft: from its rolled top down to the foot, inside the shoe's top
		b.group()
		b.paint(Color(1, 1, 1, 1), P_BOOT)
		var shaft := []
		var ys := [BOOT_TOP + 0.012, BOOT_TOP + 0.01, BOOT_TOP, BOOT_TOP - 0.03, 0.3, 0.25, 0.21, 0.17, 0.13, 0.1, 0.075]
		var dd := [0.004, 0.018, 0.02, 0.019, 0.016, 0.015, 0.014, 0.013, 0.012, 0.012, 0.011]
		for k in ys.size():
			var ring := []
			var y: float = ys[k]
			for j in 18:
				ring.append(M.leg_point(side, y, TAU * j / 18.0, float(dd[k])))
			shaft.append(ring)
		b.tube(shaft, false)
		# two straps round the shaft, each with a gold buckle on his outside
		for sy: float in [0.205, 0.29]:
			var srings := []
			for e: float in [-0.011, 0.011]:
				var ring := []
				for j in 24:
					var a := TAU * j / 24.0
					var y := sy + e + 0.012 * cos(a)       # (lower at the back, as a strap sits round an ankle)
					ring.append(M.leg_point(side, y, a, _shaft_d(y) + 0.0042))
				srings.append(ring)
			b.group()
			b.paint(Color(1, 1, 1, 0.3), P_BOOT)
			b.tube(srings, false)
			var a0 := PI * 0.5
			var bp := M.leg_point(side, sy + 0.012 * cos(a0), a0, _shaft_d(sy) + 0.0072)
			var out := Vector3(side, 0, 0)
			var fwd := Vector3(0, 0, 1)
			b.paint(Color(1, 1, 1, 1), P_GOLD)
			var fr := []
			for i in 17:
				var an := TAU * float(i % 16) / 16.0
				var cx := cos(an)
				var cy := sin(an)
				fr.append(bp + fwd * signf(cx) * pow(absf(cx), 0.5) * 0.013 + Vector3.UP * signf(cy) * pow(absf(cy), 0.5) * 0.0155)
			b.group()
			b.round_tube(fr, out, 5, func(_t: float) -> float: return 0.0019, false)
			b.group()
			b.round_tube([bp - fwd * 0.013 + out * 0.001, bp + fwd * 0.002 + out * 0.0028], out, 5, func(_t: float) -> float: return 0.0014)
		_boot_foot(b, side)
	_cache["legs"] = b.commit()
	return _cache["legs"]


static func _shaft_d(y: float) -> float:
	return lerpf(0.011, 0.016, smoothstep(0.1, 0.3, y))


# The boot's foot (Winter's): rings round it, the sole a slab under it with a raised heel and a gap under the arch.
const SHOE_Z0 := -0.13
const SHOE_Z1 := 0.224
const SHOE_W := [[0.0, 0.036], [0.2, 0.04], [0.45, 0.048], [0.62, 0.051], [0.78, 0.048], [0.9, 0.04], [1.0, 0.027]]
const SHOE_TOP := [[0.0, 0.11], [0.1, 0.12], [0.28, 0.122], [0.42, 0.11], [0.58, 0.082], [0.74, 0.064], [0.88, 0.055], [1.0, 0.042]]
const SOLE_TOP := [[0.0, 0.03], [0.22, 0.03], [0.3, 0.022], [0.45, 0.017], [0.6, 0.014], [1.0, 0.013]]


static func _shoe_end(t: float) -> float:
	return pow(maxf(1.0 - pow(absf(2.0 * t - 1.0), 7.0), 0.0), 0.5)


static func _boot_foot(b, side: float) -> void:
	var x0 := M.HIP_X * side
	var nr := 24
	var ns := 14
	var rings := []
	var srings := []
	for i in nr + 1:
		var t := float(i) / nr
		t = 0.5 - 0.5 * cos(t * PI)
		var z := lerpf(SHOE_Z0, SHOE_Z1, t)
		var re := _shoe_end(t)
		var w := K.curve(SHOE_W, t) * re + 0.0004
		var top := K.curve(SHOE_TOP, t)
		var bot := K.curve(SOLE_TOP, t) - 0.001
		var mid := (top + bot) * 0.5
		var hh := (top - bot) * 0.5 * lerpf(0.4, 1.0, re) + 0.0004
		var xin := 0.004 * smoothstep(0.5, 1.0, t)
		var ring := []
		for j in ns:
			var a := TAU * j / ns
			var cx := cos(a)
			var sy := sin(a)
			var e := 2.0 / 2.7
			var px := signf(cx) * pow(absf(cx), e) * w
			var py := signf(sy) * pow(absf(sy), e if sy > 0.0 else 0.45) * hh
			ring.append(Vector3(x0 + px - xin * side, mid + py, z))
		rings.append(ring)
		var sw := K.curve(SHOE_W, t) * re + 0.0034 * lerpf(0.3, 1.0, re)
		var arch := smoothstep(0.24, 0.3, t) * smoothstep(0.5, 0.42, t)
		var s0 := 0.0 + 0.012 * arch
		var s1 := K.curve(SOLE_TOP, t) + 0.0015
		var sring := []
		for j in 10:
			var corner: Vector2 = [Vector2(1, -1), Vector2(1, -0.2), Vector2(1, 0.6), Vector2(0.92, 1), Vector2(0.5, 1),
					Vector2(-0.5, 1), Vector2(-0.92, 1), Vector2(-1, 0.6), Vector2(-1, -0.2), Vector2(-1, -1)][j]
			sring.append(Vector3(x0 + corner.x * sw - xin * side, lerpf(s0, s1, corner.y * 0.5 + 0.5), z))
		srings.append(sring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BOOT)
	b.tube(rings, true)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_BOOT)
	b.tube(srings, true)


# ================================================================ the material

static func material(skin: String, two_sided: bool) -> ShaderMaterial:
	# (a Color reaches a vec3 uniform darker: linear_to_srgb() undoes that, so the shader's pow 2.2 gets it as written)
	var params := {"skin_col": Color(skin)}   # (the skin as every other body takes it, so a Wardrobe skin matches)
	for k in PALETTE:
		if k != "skin":
			params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()
	params["plate_z"] = K.curve(M.ARM_ZS, 1.0) + 0.004
	return K.material("alchemist" + ("2" if two_sided else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + SHADER, params)


const SHADER := """
uniform vec3 skin_col;
uniform float plate_z;
uniform vec3 coat_col; uniform vec3 coat_shade_col;
uniform vec3 navy_col; uniform vec3 navy_dark_col; uniform vec3 navy_hi_col;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col; uniform vec3 brass_col;
uniform vec3 shirt_col; uniform vec3 cravat_col; uniform vec3 cravat_hi_col;
uniform vec3 glove_col; uniform vec3 leather_col; uniform vec3 leather_dark_col;
uniform vec3 boot_col; uniform vec3 sole_col; uniform vec3 glass_col; uniform vec3 cork_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

// the potions, as seen: emerald, magenta, amber, cyan, violet, gold
const vec3 POTION[6] = vec3[6](vec3(0.22, 1.0, 0.45), vec3(1.0, 0.3, 0.82), vec3(1.0, 0.55, 0.16), vec3(0.2, 0.86, 1.0),
		vec3(0.66, 0.42, 1.0), vec3(1.0, 0.88, 0.25));

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float h1(float n) { n = fract(n * 0.1031); n *= n + 33.33; n *= n + n; return fract(n); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float crease(float d, float w) { return exp(-pow(abs(d / w), 2.0)) - 0.5 * exp(-pow(abs((d - w * 1.6) / w), 2.0)); }

// polished gold: the room's light faked from the reflected view, warm and a touch of its own light
vec3 goldc(vec3 n, vec3 view, mat4 ivm) {
	vec3 rv = (ivm * vec4(reflect(-view, n), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	float fres = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	vec3 c = mix(gold_dark_col, gold_col, 0.4 + 0.6 * sky);
	return mix(c, gold_hi_col, fres * 0.45 + 0.3 * pow(sky, 6.0));
}

// fine wool, a twill on the diagonal (faded where it would shimmer)
vec3 wool(vec3 base, vec3 p) {
	float tw = 0.5 + 0.5 * sin((p.y * 0.7 + (p.x + p.z) * 0.7) * 2400.0);
	tw = mix(tw, 0.5, smoothstep(0.3, 1.0, fwidth(p.y * 1700.0)));
	float blot = n3(p * 26.0);
	return base * (0.96 + 0.025 * tw + 0.03 * blot);
}

// the white coat: wool, a cool shade turning from the light, a soft sheen at the edges
vec3 coatc(vec3 p, vec3 n, vec3 view, mat4 ivm) {
	float facing = clamp(dot(n, view), 0.0, 1.0);
	vec3 wn = (ivm * vec4(n, 0.0)).xyz;
	vec3 c = wool(coat_col, p);
	c = mix(coat_shade_col, c, 0.62 + 0.38 * pow(facing, 0.5));
	c *= 0.88 + 0.12 * smoothstep(-0.7, 0.6, wn.y);
	return c;
}

// navy wool (the waistcoat a faint damask of diamonds and little flowers in a lighter blue)
vec3 navyc(vec3 p, vec3 n, vec3 view, float damask) {
	float facing = clamp(dot(n, view), 0.0, 1.0);
	vec3 c = wool(navy_col, p * 1.2);
	if (damask > 0.0) {
		vec2 q = vec2(p.x * 1.0 + p.z * 0.3, p.y) * 70.0;
		vec2 dq = vec2(q.x + q.y, q.x - q.y);
		vec2 cell = fract(dq) - 0.5;
		float lines = min(abs(cell.x), abs(cell.y));
		float flower = length(cell) - 0.16;
		float pat = max(1.0 - smoothstep(0.02, 0.06, lines), 1.0 - smoothstep(0.0, 0.05, abs(flower)));
		pat = mix(pat, 0.25, smoothstep(0.2, 0.7, fwidth(dq.x)));
		c = mix(c, navy_hi_col, pat * 0.12 * damask);
	}
	c = mix(navy_dark_col, c, 0.55 + 0.45 * pow(facing, 0.6));
	c += navy_hi_col * 0.12 * pow(1.0 - facing, 3.0);
	return c * 0.84;
}

// the waistcoat's V (the shirt shows above it) and its hem, by x at y
float vneck(float ax) { return 1.69 + 2.4 * ax; }
float vhem(float ax) { return 1.19 + 0.055 * smoothstep(0.05, 0.17, ax) - 0.024 * exp(-pow(abs((ax - 0.04) / 0.028), 2.0)); }

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.8;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.1;
	vec3 nv = normalize(NORMAL);
	vec3 wn = (INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz;
	float a = vcol.a;
	float facing = clamp(dot(nv, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - facing, 2.0);
	float gold = 0.0;          // gold trim painted on cloth
	if (part < 0.5) {
		c = skin_col * (0.97 + 0.05 * n3(rp * 120.0));
		rough = 0.55;
		spec = 0.4;
		back = skin_col * vec3(0.55, 0.22, 0.16) * 0.3;
		rim = 0.15;
	} else if (part < 1.5) {
		if (!FRONT_FACING) {
			// the lining: Ted's navy, a satin sheen
			c = navy_col * (0.72 + 0.2 * fres) + navy_hi_col * 0.08 * fres;
			rough = 0.4;
			spec = 0.45;
			back = vec3(0.04);
		} else {
			c = coatc(rp, nv, VIEW, INV_VIEW_MATRIX);
			if (a > 0.9) {
				// the body: a seam down his back and at his sides
				c *= 1.0 - 0.1 * band(rp.x, 0.0006) * step(rp.z, -0.02);
			} else if (a > 0.75) {
				// the skirt: a gold band round its hem and up its front edges, a fine gold line inside it; soft folds
				float L = UV2.x;
				float e = min(UV.x, L - UV.x);
				float hh = rp.y - 0.42;
				float m = min(e, hh);
				gold = max(inside(m - 0.016) * step(0.0035, m), band(m - 0.03, 0.0012));
				c *= 1.0 - 0.06 * smoothstep(0.3, 1.0, sin(UV.x * 40.0 + 1.3)) * smoothstep(1.3, 0.7, rp.y);
				// the back vent's seam down the middle behind
				c *= 1.0 - 0.12 * band(abs(UV.x - L * 0.5), 0.0007) * smoothstep(0.9, 0.85, rp.y);
			} else if (a > 0.65) {
				// a lapel: a gold line just inside its edge
				gold = band(UV.x - 0.8, 0.045) * smoothstep(1.47, 1.5, UV.y);
			} else if (a > 0.55) {
				// a sleeve: soft folds in the crook of the elbow
				float ex = abs(rp.x) - 0.629;
				float f = 0.0;
				for (int k = -1; k <= 1; k++) {
					float kk = float(k);
					f += crease(ex - kk * 0.022 - (rp.y - 1.82) * 0.35 * kk, 0.0035) * (1.0 - 0.3 * abs(kk));
				}
				c *= 1.0 - 0.12 * f * smoothstep(-0.02, 0.03, rp.z) * exp(-pow(abs(ex / 0.05), 2.0));
				// a gold band round the upper arm (the alchemist's guild), and a small sigil on it
				float ua = abs(rp.x) - 0.4;
				gold = band(ua, 0.0028) + band(ua - 0.011, 0.0011) + band(ua + 0.011, 0.0011);
			} else {
				// the collar's outside: a gold line round it under the piping
				gold = band(UV.y - 0.86, 0.012);
			}
			rough = 0.82;
			spec = 0.3;
			back = vec3(0.16);
			rim = 0.18;
		}
	} else if (part < 2.5) {
		if (a > 0.9) {
			float ax = abs(rp.x);
			c = navyc(rp, nv, VIEW, 1.0);
			// the shirt in its V (fine pleats), gold piping along the V and the hem
			float dv = rp.y - vneck(ax);
			float sh = inside(-dv);
			vec3 shirt = shirt_col * (0.9 + 0.08 * (0.5 + 0.5 * sin(rp.x * 900.0))) * (0.85 + 0.15 * facing);
			c = mix(c, shirt, sh);
			gold = band(dv + 0.0025, 0.0016) * step(rp.z, 1.0);
			gold = max(gold, band(rp.y - vhem(ax) - 0.0035, 0.0015));
			rough = mix(0.7, 0.75, sh);
			spec = 0.3;
		} else if (a > 0.7) {
			c = navyc(rp, nv, VIEW, 0.0) * 0.9;
			rough = 0.45;
			spec = 0.4;
		} else if (a > 0.55) {
			c = navyc(rp, nv, VIEW, 0.0);
			rough = 0.6;
		} else {
			// the trousers: a crease down each front
			c = navyc(rp, nv, VIEW, 0.0);
			float lx = abs(rp.x) - 0.145;
			c *= 1.0 + 0.08 * band(lx, 0.0015) * step(0.0, rp.z) * step(rp.y, 1.0);
			rough = 0.85;
		}
		back = vec3(0.03);
		rim = 0.15;
	} else if (part < 3.5) {
		c = goldc(nv, VIEW, INV_VIEW_MATRIX);
		metal = 0.55;
		rough = 0.26;
		spec = 0.65;
		emit = gold_col * 0.07;
		if (a < 0.95) {
			// engraved: on the cuffs two fine grooves and a chain of lozenges between them, eight round the wrist; on
			// each hand plate an alchemist's mark (a ring round a triangle), with a fine groove inside the rim
			float ax = abs(rp.x);
			float cut = 0.0;
			if (ax < 0.97) {
				float ph = atan(rp.y - 1.8213, rp.z + 0.003);
				float u = (ax - 0.889) / 0.06;
				float v = fract(ph * 8.0 / 6.2832) - 0.5;
				float lz = abs(u - 0.5) * 1.1 + abs(v);
				cut = max(band(ax - 0.889, 0.0005), band(ax - 0.949, 0.0005));
				cut = max(cut, band(lz - 0.4, 0.035) * step(0.0, u) * step(u, 1.0));
				cut = max(cut, (1.0 - smoothstep(0.06, 0.09, length(vec2((u - 0.5) * 1.1, v)))) * step(0.0, u) * step(u, 1.0));
			} else {
				vec2 pq = vec2(rp.z - plate_z, ax - 1.03) / 0.0125;
				float ring = band(length(pq) - 1.0, 0.07);
				vec2 tq = vec2(abs(pq.x), -pq.y);
				float tri = max(tq.x * 0.866 + tq.y * 0.5, -tq.y) - 0.42;
				cut = max(ring, band(tri, 0.06) * step(length(pq), 1.0));
				cut = max(cut, (1.0 - smoothstep(0.1, 0.18, length(pq))));
			}
			cut *= 1.0 - smoothstep(0.5, 1.0, fwidth(rp.x) * 1500.0);
			c *= 1.0 - 0.42 * cut;
		}
	} else if (part < 4.5) {
		if (a > 0.75) {
			c = shirt_col * (0.88 + 0.12 * facing);
			rough = 0.7;
		} else {
			// the bow tie: lighter blue silk, a sheen along its folds; on the wings, soft creases fanning out from the
			// knot; the knot a shade deeper
			c = mix(cravat_col * 0.85, cravat_hi_col, pow(1.0 - facing, 1.5) * 0.6 + 0.12 * n3(rp * 300.0));
			if (a > 0.47) {
				vec2 q = vec2(abs(rp.x), rp.y - 1.884);
				float fan = atan(q.y, q.x + 0.004);
				float cr = 0.5 + 0.5 * sin(fan * 26.0);
				c *= 1.0 - 0.16 * smoothstep(0.55, 1.0, cr) * smoothstep(0.006, 0.014, q.x);
			} else {
				c *= 0.86;
			}
			rough = 0.5;
			spec = 0.35;
		}
		back = vec3(0.12);
		rim = 0.2;
	} else if (part < 5.5) {
		// the gloves: navy leather, soft sheen, a seam over the knuckles
		c = glove_col * (0.9 + 0.12 * n3(rp * 400.0));
		c = mix(c, navy_hi_col * 0.8, pow(1.0 - facing, 2.0) * 0.6);
		c *= 1.0 - 0.25 * band(abs(rp.x) - 1.072, 0.0012);
		rough = 0.42;
		spec = 0.5;
		rim = 0.2;
	} else if (part < 6.5) {
		if (a > 0.75) {
			// boots: dark navy-black leather, polished, a gold band round the top and gold edging round the toe
			float ax = abs(rp.x);
			c = boot_col * (0.95 + 0.08 * n3(rp * 90.0));
			c = mix(c, c * 1.8 + 0.05, fres * 0.55);
			rough = 0.24;
			spec = 0.6;
			float topd = 0.382 - rp.y;
			gold = inside(topd - 0.008) * step(-0.01, topd);
			gold = max(gold, band(rp.z - 0.175 + 0.25 * (rp.y - 0.05), 0.0018) * step(rp.y, 0.11));
		} else if (a > 0.4) {
			c = sole_col;
			rough = 0.6;
			spec = 0.25;
		} else {
			// a strap: darker leather, stitched along its edges
			c = leather_dark_col * (0.95 + 0.1 * n3(rp * 300.0));
			c = mix(c, c * 1.6, fres * 0.5);
			rough = 0.5;
			spec = 0.4;
		}
	} else if (part < 7.5) {
		// the bandolier: brown leather, darker at its edges, stitched along both
		float u = UV.x;
		c = mix(leather_col, leather_dark_col, smoothstep(0.7, 1.0, abs(u)) * 0.6);
		c *= 0.92 + 0.14 * n3(vec3(rp * 500.0));
		float st = band(abs(u) - 0.78, 0.035) * step(0.5, fract(UV.y * 160.0));
		st *= 1.0 - smoothstep(0.3, 1.0, fwidth(UV.y * 160.0));
		c = mix(c, vec3(0.86, 0.76, 0.55), st * 0.8);
		c = mix(c, c * 1.5, fres * 0.4);
		rough = 0.55;
		spec = 0.4;
		rim = 0.15;
	} else if (part < 8.5) {
		// a vial: the potion below its swaying surface, glowing and bubbling; clear glass above it
		int pidx = int(clamp(floor(vcol.r * 10.0 + 0.5), 0.0, 5.0));
		float fi = float(pidx);
		vec3 pc = POTION[pidx];
		float h = UV.y;
		float ar = UV.x * 6.2832;
		float lvl = 0.62 + 0.035 * sin(TIME * (1.3 + 0.17 * fi) + fi * 1.7) + 0.03 * sin(ar + TIME * (0.9 + 0.11 * fi) + fi);
		float liq = 1.0 - smoothstep(lvl - 0.012, lvl + 0.012, h);
		float pulse = 0.75 + 0.25 * sin(TIME * (1.7 + 0.23 * fi) + fi * 2.1);
		vec3 lc = mix(pc * 0.55, pc, smoothstep(0.0, 0.6, h)) * (0.85 + 0.15 * facing);
		// bubbles: little rings rising on their own clocks
		float bub = 0.0;
		for (int k = 0; k < 4; k++) {
			float fk = float(k);
			float u0 = h1(fi * 7.1 + fk * 3.3);
			float sp = 0.25 + 0.2 * h1(fi * 1.9 + fk * 5.7);
			float yb = fract(TIME * sp + h1(fi * 2.3 + fk * 1.1)) * lvl;
			float du = (fract(UV.x - u0 + 0.5) - 0.5) * 0.066;
			float d = length(vec2(du, (h - yb) * 0.056)) - 0.0022;
			bub = max(bub, band(d, 0.0005) + 0.4 * inside(d));
		}
		lc = mix(lc, mix(pc, vec3(1.0), 0.7), clamp(bub, 0.0, 1.0) * liq);
		// the surface: a bright meniscus line
		float men = band(h - lvl, 0.012);
		vec3 gc = mix(glass_col * 0.35 + pc * 0.12, vec3(0.95, 0.98, 1.0), pow(1.0 - facing, 2.5) * 0.7);
		c = mix(gc, lc, liq);
		c = mix(c, pc * 1.2 + 0.2, men * 0.7);
		emit = pc * (0.55 * pulse * liq + 0.2 * men) + pc * 0.1 * (1.0 - liq);
		rough = 0.06;
		spec = 0.8;
		rim = 0.3;
		back = pc * 0.5 * liq;
	} else {
		// cork
		c = cork_col * (0.85 + 0.2 * n3(rp * 900.0));
		rough = 0.9;
		spec = 0.15;
	}
	if (gold > 0.0) {
		vec3 gc = goldc(nv, VIEW, INV_VIEW_MATRIX);
		gold = clamp(gold, 0.0, 1.0);
		c = mix(c, gc, gold);
		metal = mix(metal, 0.5, gold);
		rough = mix(rough, 0.3, gold);
		spec = mix(spec, 0.6, gold);
		emit += gold_col * 0.06 * gold;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(max(back, vec3(0.0)), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.6;
}
"""
