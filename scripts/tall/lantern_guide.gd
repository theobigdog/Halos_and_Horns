# The Lantern Guide (angel; Dec 9, Ted's pick from the SDXL sheets: "Lantern Guide L24 with H36"; the face and the
# staff from L5; the lantern's glow from L16; pictures in tools/previews/concepts/batch_dec9b/, never committed). An
# old wayfarer who lights the way, on the tall men's figure (tall_figure_m.gd, M); built on a copy of season_winter.gd
# (Winter's coat, skirt and wing structure), everything else his own:
#   - his head (lantern_guide_head.gd): bushy white hair, a big bushy white beard, a kind, wrinkled face;
#   - a long robe of grey wool: fitted over his chest, then a skirt open down the front to below the knee, on Krampus's
#     four coat panels (krampus.gd CoatPanels), the legs keeping a little less of their swing under it
#     (gown_modifier.gd); "faded golden highlights": worn gold thread down its fronts and round its hem and cuffs, and
#     little gold feathers scattered over it, rubbed away in places;
#   - a white fur shawl collar over his shoulders, down his chest in a deep U (the robe's own surface pushed out, so the
#     two are one piece), a fur roll round the back of his neck;
#   - a rope belt wound twice round his waist, knotted at his left hip, its two ends hanging to his knee (riding the
#     skirt's front panels, so they swing with it); turned-back wool cuffs; baggy dark trousers in laced brown boots;
#   - a falconer's leather pad strapped over his right shoulder (stitched, a strap under his left arm), and on it his
#     hunting companion, a golden eagle (lantern_guide_eagle.gd: rigid on the chest bone, alive in its shader);
#   - a gnarled crooked staff in his left fist with a glowing brass lantern hanging from its crook
#     (lantern_guide_staff.gd), kept out of the right hand's throws; since Dec 10 his left arm holds it upright at
#     his side (the staff's ArmHold) in a real fist, his right hand relaxed (both hands on the staff file's fingers);
#   - his crown (crown(), "thorn_lights_halo", "Wayfinder's wreath"): a halo of woven gold thorny twigs with little
#     lantern lights and firefly glows set round it, twinkling out of step (lantern_guide_staff.gd builds it too: the
#     glows are the lantern's);
#   - golden-eagle wings: dark brown, a golden tawny wash over the coverts, pale bands near the flight feathers' ends,
#     in span sections (Arm, Forearm, Hand) for the articulated wing system (Winter's structure).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose), skinned by K's Bag; one
# shader (SHADER) paints everything but his face, the eagle, the staff and his wings from the rest position, part id,
# COLOR and UVs.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/lantern_guide_head.gd")
const KR = preload("res://scripts/tall/krampus.gd")
const EG = preload("res://scripts/tall/lantern_guide_eagle.gd")
const ST = preload("res://scripts/tall/lantern_guide_staff.gd")

const NAME := "LanternGuide"
const LABEL := "Lantern Guide"
const ROLE := "angel"
const CROWN := "thorn_lights_halo"
const CROWN_LABEL := "Wayfinder's wreath"
# (his skin as drawn: another man's upper or lower under his head takes it)
const PALETTE := {
	"skin": "#ecc8b0",
	"coat": "#9d9a93", "coat_dark": "#5c5953", "facing": "#a7a39b", "lining": "#77736c",
	"gold": "#d3aa52", "gold_dark": "#7a5a26", "gold_hi": "#fbe7a8",
	"fur": "#f4f0e8", "fur_shade": "#bdb5a8",
	"leather": "#6a4329", "leather_dark": "#33200f", "stitch": "#d9c49a",
	"rope": "#b8955f", "rope_dark": "#6e5332", "trouser": "#575550", "boot": "#6b4428", "sole": "#2b1d12",
}

# Part ids (CUSTOM0.w, SHADER).
const P_SKIN := 0.0
const P_COAT := 1.0        # COLOR.a: 1 the body, 0.8 the skirt (UV: around from its right front edge, in m; UV2.x the row's length), 0.7 its rolled front edges, 0.65 a turned-back cuff, 0.6 a sleeve
const P_FUR := 2.0         # COLOR.a: 1 the shawl, 0.4 the collar roll
const P_GOLD := 3.0        # worn gold (the shawl's clasp, the rope's aglets)
const P_LEATHER := 4.0     # the falconer's pad and its strap (UV2.x: 1 on the pad, the shader stitches its edge)
const P_TROUSER := 5.0
const P_BOOT := 6.0        # COLOR.a: 1 the leather, 0.5 the sole, 0.3 a lace
const P_ROPE := 7.0        # UV.x along the rope (m), UV.y round it (0..1): the shader twists the strands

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
			K.put(sk, "LG_Body", _body_mesh(), m)
			K.put(sk, "LG_Coat", _coat_mesh(), m)
			K.put(sk, "LG_Skirt", KR.CoatPanels.remapped(_skirt_mesh(), sk, panels), material(skin, true))
			K.put(sk, "LG_Trims", _trims_mesh(), m)
			# his eagle on the pad over his right shoulder, his staff and lantern in his left fist
			EG.add(sk, perch())
			ST.add(sk)
			# (his left arm holds the staff upright at his side: ArmHold, after the animation, before the rig's crouch)
			sk.add_child(ST.hold())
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
			K.put(sk, "LG_Legs", _legs_mesh(), m)


static func hull() -> PackedVector3Array:
	return H.hull()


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
static func _lathe(b, c: Vector3, axis: Vector3, x0: Vector3, prof: Array, segs: int, local_uv := false) -> void:
	var ax := axis.normalized()
	var xa := (x0 - ax * x0.dot(ax)).normalized()
	var ya := ax.cross(xa)
	var base: int = b.v.size()
	var m := prof.size()
	var rmax := 0.0
	for e in prof:
		rmax = maxf(rmax, float(e[0]))
	for i in m:
		for j in segs:
			var a := TAU * j / segs
			var r := float(prof[i][0])
			var uv := Vector2(cos(a), sin(a)) * r / maxf(rmax, 1e-5) if local_uv else Vector2(float(j) / segs, float(i) / (m - 1))
			b.add(c + ax * float(prof[i][1]) + (xa * cos(a) + ya * sin(a)) * r, uv)
	for i in m - 1:
		var dr := float(prof[i + 1][0]) - float(prof[i][0])
		var dh := float(prof[i + 1][1]) - float(prof[i][1])
		for j in segs:
			var j2 := (j + 1) % segs
			var a := TAU * (j + 0.5) / segs
			var o := (xa * cos(a) + ya * sin(a)) * dh - ax * dr
			b.tri(base + i * segs + j, base + i * segs + j2, base + (i + 1) * segs + j2, o)
			b.tri(base + i * segs + j, base + (i + 1) * segs + j2, base + (i + 1) * segs + j, o)


# A ring round c in the plane facing `nrm`: radius R, wire r.
static func _torus(b, c: Vector3, nrm: Vector3, R: float, r: float, n := 12, m := 5) -> void:
	var nn := nrm.normalized()
	var xa := nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized()
	var ya := nn.cross(xa)
	var rows := []
	for i in n + 1:
		var a := TAU * float(i % n) / n
		var q := c + (xa * cos(a) + ya * sin(a)) * R
		var d := (q - c).normalized()
		var row := []
		for j in m:
			var bb := TAU * float(j) / m
			row.append(q + d * cos(bb) * r + nn * sin(bb) * r)
		rows.append(row)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3:
		var f := p - c
		var fp := f - nn * f.dot(nn)
		return p - (c + fp.normalized() * R), true)


# ================================================================ the coat's shape

const WAIST := 1.3             # the coat body's bottom (inside the skirt's top, under the rope)
const ROPE_Y := 1.352          # the rope belt's middle (two turns, one above the other)
const SKIRT_TOP := 1.37
const HEM_Y := 0.49            # the skirt's hem (a hand below the knee)
const FUR := 0.03              # the shawl's thickness
const CLASP_Y := 1.6           # the shawl's two fronts meet here, held by a worn gold clasp


# How far the coat stands off his body at (y, a): a little room over the chest, falling straight past the belly.
const FRONT_FILL := [[1.25, 0.008], [1.36, 0.014], [1.45, 0.018], [1.55, 0.017], [1.64, 0.014], [1.72, 0.011], [1.8, 0.007],
		[1.87, 0.002], [1.95, 0.0]]
static func coat_d(y: float, a: float) -> float:
	var s := sin(a)
	var front := smoothstep(0.15, 0.8, s)
	var back := smoothstep(0.2, 0.85, -s)
	return 0.01 + K.curve(FRONT_FILL, y) * front + 0.004 * back * g(y - 1.68, 0.12)


# The shawl's hem by the angle from his front (th, 0 his front, PI his back) and x: a deep U down his chest to the
# clasp, up under his arms, a broad collar over his shoulder blades; tufted.
const MANTLE_HEM := [[0.0, CLASP_Y - 0.012], [0.3, 1.606], [0.65, 1.652], [1.0, 1.706], [1.35, 1.752], [1.57, 1.772],
		[1.8, 1.766], [2.2, 1.735], [2.7, 1.705], [3.1416, 1.698]]
static func mantle_hem(th: float, x: float) -> float:
	var at := absf(wrapf(th, -PI, PI))
	var h := K.curve(MANTLE_HEM, at)
	# the fur's tufts along its edge (soft scallops, uneven)
	h -= 0.007 * (0.5 + 0.5 * sin(at * 21.0 + 0.7)) * (0.6 + 0.4 * sin(at * 7.3 + 1.9)) * smoothstep(0.0, 0.04, absf(x) + at * 0.1)
	return h


static func _th(a: float) -> float:
	return PI * 0.5 - a


# The mantle's fur over the coat at height y, `over` metres above its hem: a rounded fur roll at the hem, full above.
static func _fur_t(over: float) -> float:
	if over <= 0.0:
		return 0.0
	var t := clampf(over / 0.03, 0.0, 1.0)
	return FUR * sqrt(1.0 - (1.0 - t) * (1.0 - t))


# A point on the coat at (y, a): `extra` further out. The mantle's fur is added above its hem.
static func coat_pt(y: float, a: float, extra := 0.0, fur := true) -> Vector3:
	var d := coat_d(y, a) + extra
	if fur:
		var p0 := M.torso_point(minf(y, M.TOP_Y), a, 1.0)
		d += _fur_t(y - mantle_hem(_th(a), p0.x))
	var dip := M._root_dip(y, a) * 2.5
	return M.torso_out(y, a, d - dip, 1.0)


# ================================================================ the body: hands and the hips under the skirt

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	# the trousers over his hips (seen up the open front of the skirt), up inside the coat
	b.paint(Color(1, 1, 1, 1), P_TROUSER)
	M.torso(b, 24, 1.0, 0.004, M.CROTCH_Y, 1.33)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		M.arm_tube(b, side, 0.86, 0.985, 0.0, 16, false)
	# (Dec 10, Ted: "The Lantern Guide's hands are bizarre": both rebuilt on lantern_guide_staff.gd's hand, the
	# fingers three bones each)
	b.use(["wrist.r", "hand.r"])
	_open_hand(b, -1.0)
	b.use(["wrist.l", "hand.l"])
	b.group()
	ST.fist(b)
	_cache["body"] = M.true_normals(b, b.commit())
	return _cache["body"]


# His right hand, empty and relaxed at his side: the fingers in a soft cascade (a little more curl toward the little
# finger), the thumb resting forward along the index.
const OPEN_BENDS := [Vector3(14, 26, 14), Vector3(18, 30, 16), Vector3(22, 34, 18), Vector3(26, 38, 20)]
const OPEN_SPREAD := [5.0, 1.5, -2.0, -6.0]


static func _open_hand(b, side: float) -> void:
	b.group()
	ST.palm(b, side, 0.0, 0.002)
	for f in 4:
		b.group()
		ST.digit(b, ST.curled(side, f, OPEN_BENDS[f], OPEN_SPREAD[f]), ST.FINGER_R[f], Vector3(0, 1, 0))
	var tr := ST.thumb_root(side)
	var z0 := ST.hand_z0()
	var tl: Array = ST.THUMB_LEN
	var j1 := tr + Vector3(0.68 * side, -0.4, 0.62).normalized() * float(tl[0])
	var j2 := j1 + Vector3(0.8 * side, -0.42, 0.3).normalized() * float(tl[1])
	var j3 := j2 + Vector3(0.78 * side, -0.58, 0.1).normalized() * float(tl[2])
	b.group()
	ST.digit(b, [tr, j1, j2, j3], ST.THUMB_R, Vector3(-0.3 * side, 1, 0.4).normalized())
	b.use(M.rule())


# ================================================================ the coat: body, mantle, sleeves, collar

static func _coat_mesh() -> ArrayMesh:
	if _cache.has("coat"):
		return _cache["coat"]
	var b := K.Bag.new()
	b.use(M.rule())
	var cols := 48
	var angs := []
	for j in cols + 1:
		angs.append(-PI * 0.5 + TAU * float(j) / cols)     # (from his back round by his left, his front, his right)
	# ---- the coat's body from the waist up to the mantle's hem (closed down the front)
	b.paint(Color(1, 1, 1, 1), P_COAT)
	var hems := []
	for a: float in angs:
		var p0 := M.torso_point(1.7, a, 1.0)
		hems.append(mantle_hem(_th(a), p0.x))
	var nb := 22
	var grid := []
	for i in nb + 1:
		var v := float(i) / nb
		var row := []
		for j in cols + 1:
			var y := lerpf(WAIST, float(hems[j]), v)
			row.append(coat_pt(y, angs[j], 0.0, false))
		grid.append(row)
	b.grid(grid, func(p: Vector3) -> Vector3: return _surf_n(p))
	# ---- the mantle: from its hem (the coat's top row) up round his neck, the fur rising in a rounded roll
	b.group()
	b.paint(Color(1, 1, 1, 1), P_FUR)
	var nm := 20
	var mg := []
	for i in nm + 1:
		var v := float(i) / nm
		var row := []
		for j in cols + 1:
			var a: float = angs[j]
			var h0: float = hems[j]
			var top := lerpf(1.905, 1.895, smoothstep(0.5, 0.0, absf(_th(a))))
			# (rows crowd at the hem, where the fur rolls over)
			var y := lerpf(h0, top, pow(v, 1.6))
			var p := coat_pt(y, a)
			row.append(p)
		mg.append(row)
	b.grid(mg, func(p: Vector3) -> Vector3:
		var n := _surf_n(p)
		return (n + Vector3(0, 0.6 * smoothstep(1.8, 1.9, p.y), 0)).normalized())
	# ---- the sleeves (each grown out of the coat at its root; the mantle's fur over its top)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_COAT)
		var rings := []
		var furs := []
		for x: float in _sleeve_xs():
			var ring := []
			for j in 20:
				ring.append(_sleeve_pt(side, x, TAU * j / 20.0))
				# (COLOR.r: 0.5 on the mantle's edge, more on the fur, linear in x so it interpolates true)
				furs.append(clampf(0.5 + (_arm_edge(TAU * j / 20.0) - x) * 25.0, 0.0, 1.0))
			rings.append(ring)
		var base: int = b.v.size()
		b.tube(rings, false)
		for k in furs.size():
			b.col[base + k] = Color(furs[k], 1, 1, 0.6)
	_cache["coat"] = b.commit()
	return _cache["coat"]


# The sleeve's ring positions: close at the root and round the mantle's edge on the arm.
static func _sleeve_xs() -> Array:
	var out := []
	var x := M.ARM_X0
	while x < SLEEVE_END - 0.002:
		out.append(x)
		var step := 0.026
		step = minf(step, lerpf(0.026, 0.005, g(x - M.ARM_X0, 0.025)))
		step = minf(step, lerpf(0.026, 0.006, g(x - 0.3, 0.06)))
		step = minf(step, lerpf(0.026, 0.014, g(x - M.ELBOW_X, 0.05)))
		x += step
	out.append(SLEEVE_END)
	return out


const SLEEVE_END := 0.9
# Where the mantle's fur ends on the arm (x) by phi round it from its top: over the shoulder's cap on top, back to the
# armpit underneath.
static func _arm_edge(phi: float) -> float:
	return lerpf(0.12, 0.215, smoothstep(-0.8, 0.3, cos(phi))) + 0.007 * sin(phi * 9.0)


# The fur's thickness on the sleeve at x, phi (a rounded roll at its edge).
static func _arm_fur(x: float, phi: float) -> float:
	return _fur_t(_arm_edge(phi) - x)


# The sleeve at x, phi: out of the coat at the root (the coat's distance out, fur and all, where each part of the
# root's foot loop lies), then a roomy sleeve that stops following the arm's muscles, widening a little to the cuff.
static func _sleeve_raw(side: float, x: float, phi: float) -> Vector3:
	var s := clampf((x - M.ARM_X0) / (M.ARM_JOIN - M.ARM_X0), 0.0, 1.0)
	var f: Array = M._foot(phi)
	var fy := float(f[4].x)
	var fa := float(f[4].y)
	var fp := M.torso_point(fy, fa, 1.0)
	var at_foot := coat_d(fy, fa) + _fur_t(fy - mantle_hem(_th(fa), fp.x)) - M._root_dip(fy, fa) * 2.5
	var d := lerpf(at_foot, 0.015 + _arm_fur(x, phi), smoothstep(0.0, 1.0, s))
	if s >= 1.0:
		d = 0.015 + _arm_fur(x, phi)
	d += 0.004 * smoothstep(0.4, 0.9, x)
	return M.arm_point(side, x, phi, d)


static func _sleeve_pt(side: float, x: float, phi: float) -> Vector3:
	var here := _sleeve_raw(side, x, phi)
	var stiff := smoothstep(0.36, 0.48, x)
	if stiff <= 0.0:
		return here
	var c := M.arm_center(side, x)
	var x0 := 0.46
	var r0 := (_sleeve_raw(side, x0, phi) - M.arm_center(side, x0)).length()
	var r1 := r0 + 0.02           # (a roomy wool sleeve, widening to the cuff)
	var a := lerpf(r0, r1, clampf((x - x0) / (SLEEVE_END - x0), 0.0, 1.0))
	var m := (M.arm_point(side, x, phi) - c).length() + 0.009
	var r := _smaxf(a, m, 0.006)
	var fold := 0.004 * pow(sin(clampf((x - 0.56) / 0.15, 0.0, 1.0) * PI * 2.5), 2.0) * smoothstep(0.54, 0.58, x) \
			* smoothstep(0.72, 0.68, x) * smoothstep(-0.4, 0.7, sin(phi))
	var stiffp := c + (here - c).normalized() * (r + fold)
	return here.lerp(stiffp, stiff)


# ================================================================ the skirt: on Krampus's four coat panels

# [y, half width, half depth, centre z]: from the waist (inside the coat's body there) flaring to the hem; it hangs
# straighter behind than at the sides (the wings fold down his back).
const SKIRT := [[0.45, 0.33, 0.24, -0.005], [0.62, 0.305, 0.222, -0.004], [0.8, 0.282, 0.205, -0.002], [0.98, 0.258, 0.186, 0.0],
		[1.1, 0.24, 0.168, -0.003], [1.2, 0.226, 0.152, -0.004], [1.29, 0.213, 0.137, -0.002], [1.37, 0.203, 0.128, 0.004]]


static func _skirt_col(k: int) -> Array:
	var key := "skirt_col_%d" % k
	if not _cache.has(key):
		_cache[key] = SKIRT.map(func(r): return [r[0], r[k]])
	return _cache[key]


# Half the opening down the skirt's front (radians round him): wider toward the hem, so a knee coming forward goes out
# through it rather than hauling the panel up.
static func _gap(y: float) -> float:
	return lerpf(0.06, 0.62, pow(smoothstep(SKIRT_TOP - 0.02, HEM_Y, y), 1.1))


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
	var cols := 48
	var nr := 24
	for i in nr + 1:
		var t := float(i) / nr
		var y := lerpf(SKIRT_TOP, HEM_Y, t)
		var gp := _gap(y)
		var row := []
		for j in cols + 1:
			var a := PI * 0.5 - gp - (TAU - 2.0 * gp) * float(j) / cols
			var p := _skirt_point(y, a)
			if i == nr:
				p.y -= 0.006 * K.noise2(j * 0.6, 2.0)
			row.append(p)
		# arc length round the row, from his right front edge (UV.x, metres) and the row's whole length (UV2.x)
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
	# (the row order runs his left edge to his right going round behind him: reversed below, so UV.x starts at his
	# right front edge)
	for i in rows.size():
		rows[i].reverse()
		var L: float = (uv2s[i][0] as Vector2).x
		var u: Array = uvs[i]
		u.reverse()
		for j in u.size():
			u[j] = Vector2(L - (u[j] as Vector2).x, (u[j] as Vector2).y)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - 0.02), false, uvs, uv2s)
	# a rolled edge down each front (a little thickness where the facing turns: COLOR.a 0.7, all white)
	b.paint(Color(1, 1, 1, 0.7), P_COAT)
	for side: float in [-1.0, 1.0]:
		var pts := []
		for i in 25:
			var y := lerpf(SKIRT_TOP - 0.01, HEM_Y + 0.004, float(i) / 24.0)
			var a := PI * 0.5 - _gap(y) * side
			var p := _skirt_point(y, a)
			pts.append(p)
		b.group()
		b.round_tube(pts, Vector3.BACK, 6, func(_t: float) -> float: return 0.0032)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# ================================================================ the trims: collar roll, cuffs, rope belt, clasp, pad

# A point on max(the torso, his neck) at height y, th round from his front toward his left, `off` out.
static func _neck_base(y: float, th: float, off: float) -> Vector3:
	var a := PI * 0.5 - th
	var zc := M.neck_zc(y)
	var pt := M.torso_point(minf(y, M.TOP_Y), a, 1.0)
	var v := Vector2(pt.x, (pt.z - zc) / 1.05)
	var rt := v.length()
	var rn := M.neck_skin_r(y)
	var ex := maxf(rt * (1.0 - smoothstep(1.872, 1.9, y)) - rn, 0.0)
	var r := rn + 0.01 * (1.0 - exp(-ex / 0.01))
	return Vector3(sin(th) * (r + off), y, zc + cos(th) * (r * 1.05 + off))


# A fur roll along a path: clumped (the radius wobbles round it and along it), a little flatter underneath.
static func _fur_tube(b, path: Array, up0: Vector3, sides: int, r: Callable, seed: float) -> void:
	var n := path.size()
	b.sweep(path, up0, sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / maxf(n - 1, 1)
		var a := TAU * j / sides
		var rr: float = r.call(t)
		var clump := 1.0 + 0.15 * pow(K.noise2(i * 0.8 + seed, j * 1.1), 1.5) + 0.06 * sin(j * 2.3 + i * 1.9 + seed)
		var q := Vector2(cos(a), sin(a)) * rr * clump
		if q.y < 0.0:
			q.y *= 0.75
		return q, true)


# The rope belt's middle line at height y, angle a round him (outside the coat's body and the skirt's top there).
static func _rope_pt(y: float, a: float, r: float) -> Vector3:
	var p := M.torso_point(y, a, 1.0)
	var nrm := M.torso_normal(y, a, 1.0)
	var sp := _skirt_point(y, a)
	var dsk := Vector2(sp.x, sp.z).length() - Vector2(p.x, p.z).length()
	return p + nrm * (maxf(coat_d(y, a), dsk) + 0.004 + r)


const ROPE_R := 0.0085
const KNOT_A := 0.62           # the knot's place round him (torso angle: his left front hip)
const PAD_X := Vector2(0.165, 0.37)
const PAD_PHI := 1.3
const PAD_LIFT := 0.011


# The falconer's pad over his right shoulder: the sleeve's surface there (the shawl's fur and all) smoothed out under
# stiff leather, PAD_LIFT over it, thinning to its edge. side -1, x out from his middle, phi round from the top.
static func _pad_pt(x: float, phi: float, lift := PAD_LIFT) -> Vector3:
	var c := M.arm_center(-1.0, x)
	var p := _sleeve_pt(-1.0, clampf(x, M.ARM_X0 + 0.002, SLEEVE_END), phi)
	var r := 0.0
	for k in 5:
		var xx := clampf(x + (k - 2) * 0.014, M.ARM_X0 + 0.002, SLEEVE_END)
		r = maxf(r, (_sleeve_pt(-1.0, xx, phi) - M.arm_center(-1.0, xx)).length())
	return c + (p - c).normalized() * (r + lift)


# Where the eagle's feet are (on the pad's top, a little forward of its ridge).
static func perch() -> Vector3:
	return _pad_pt(0.252, 0.12, PAD_LIFT + 0.002)


# The pad's skinning: the body's rule, but next to his neck (under the eagle) all chest, so the perch keeps still.
static func _pad_weights(p: Vector3) -> Dictionary:
	var w := M.body_weights(p)
	var keep := smoothstep(0.265, 0.335, absf(p.x))
	var out := {}
	var s := 0.0
	for k in w:
		var v: float = w[k]
		if String(k).begins_with("upperarm") or String(k).begins_with("lowerarm"):
			v *= keep
		if v > 0.0:
			out[k] = v
			s += v
	if s <= 0.0:
		return {"chest": 1.0}
	for k in out:
		out[k] = out[k] / s
	return out


static func _trims_mesh() -> ArrayMesh:
	if _cache.has("trims"):
		return _cache["trims"]
	var b := K.Bag.new()
	# ---- the fur roll round the back of his neck, lower and thinner toward the front, open at his throat (on the chest:
	# the neck turns inside it)
	b.use(["chest"])
	b.paint(Color(1, 1, 1, 0.4), P_FUR)
	var path := []
	var n := 36
	for i in n + 1:
		var t := float(i) / n
		var th := lerpf(0.85, TAU - 0.85, t)
		var back := 0.5 - 0.5 * cos(th)
		var y := lerpf(1.875, 1.9, back)
		path.append(_neck_base(y, th, 0.026 + 0.012 * back))
	b.group()
	_fur_tube(b, path, Vector3.UP, 12, func(t: float) -> float:
		var back := 0.5 - 0.5 * cos(lerpf(0.85, TAU - 0.85, t))
		return lerpf(0.016, 0.032, back) * (0.25 + 0.75 * smoothstep(0.0, 0.18, minf(t, 1.0 - t))), 3.0)
	# ---- turned-back wool cuffs at the sleeves' ends (the shader puts a worn gold band round them)
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.paint(Color(1, 1, 1, 0.65), P_COAT)
		var rings := []
		var xs := [0.795, 0.8, 0.815, 0.85, 0.885, 0.9, 0.906]
		var ds := [0.0, 0.006, 0.009, 0.009, 0.0085, 0.006, 0.0]
		for k in xs.size():
			var ring := []
			for j in 22:
				var phi := TAU * j / 22.0
				var p := _sleeve_pt(side, minf(float(xs[k]), SLEEVE_END), phi)
				var c := M.arm_center(side, float(xs[k]))
				ring.append(p + (p - c).normalized() * (float(ds[k]) - (0.004 if k == xs.size() - 1 else 0.0)))
			rings.append(ring)
		b.group()
		b.tube(rings, false)
	# ---- the rope belt: two turns round his waist, one over the other (UV.y along, UV.x round: the shader twists it)
	b.paint(Color(0.0, 0.5, 1, 1), P_ROPE)
	for k in 2:
		var y := ROPE_Y + (k - 0.5) * ROPE_R * 2.05
		var loop := []
		for j in 57:
			var a := -PI * 0.5 + TAU * j / 56.0
			loop.append(_rope_pt(y, a, ROPE_R))
		b.group()
		b.round_tube(loop, Vector3.UP, 6, func(_t: float) -> float: return ROPE_R, false)
	# the knot at his left front hip: a lump of turns, and the two ends hanging from it, frayed (on the skirt's panels,
	# so they swing with it)
	var kp := _rope_pt(ROPE_Y, KNOT_A, ROPE_R)
	if kp.x < 0.0:
		kp = _rope_pt(ROPE_Y, PI - KNOT_A, ROPE_R)
	var kn := Vector3(kp.x, 0.0, kp.z - 0.02).normalized()
	b.paint(Color(0.5, 0.05, 1, 1), P_ROPE)
	b.group()
	b.blob(kp + kn * 0.006, 8, 10, func(d: Vector3) -> Vector3:
		return d * Vector3(0.019, 0.022, 0.019) * (1.0 + 0.12 * sin(d.x * 9.0 + d.y * 7.0)))
	var kt := Vector3(kn.z, 0.0, -kn.x)
	for w: Array in [[-1.0, 0.42], [1.0, 0.5]]:
		var ring := []
		var c := kp + kn * 0.008 + kt * float(w[0]) * 0.011
		for j in 13:
			var a := TAU * j / 12.0
			ring.append(c + (kt * cos(a) * 0.0 + Vector3.UP * cos(a) + kn * sin(a)) * 0.017)
		b.group()
		b.round_tube(ring, kt, 6, func(_t: float) -> float: return ROPE_R * 0.95, false)
	b.use(_skirt_weights)
	var ka := atan2(kp.z - 0.0, kp.x)       # (the skirt's angle of the knot: x = cos(a) hw, z = sin(a) hd)
	for e: Array in [[-0.05, 0.43, 0.0], [0.07, 0.36, 1.0]]:
		var pts := []
		var drop: float = e[1]
		for i in 11:
			var t := float(i) / 10.0
			var y := ROPE_Y - 0.02 - drop * t
			var a := ka + float(e[0]) * smoothstep(0.0, 0.4, t) + 0.03 * sin(t * 5.0 + float(e[2]) * 2.0)
			var sp := _skirt_point(y, a)
			var zc := K.curve(_skirt_col(3), y)
			var nn := Vector3(sp.x, 0.0, sp.z - zc).normalized()
			var p := sp + nn * (ROPE_R + 0.006)
			if i == 0:
				p = kp + kn * 0.012 + Vector3.DOWN * 0.012 + kt * float(e[0]) * 0.1
			pts.append(p)
		b.paint(Color(float(e[2]), drop * 0.5, 0.5, 1), P_ROPE)
		b.group()
		b.round_tube(K.spline(pts, 22), Vector3.FORWARD, 7, func(t: float) -> float:
			return ROPE_R * (0.95 + 0.5 * smoothstep(0.86, 1.0, t)) * (1.0 - 0.45 * smoothstep(0.985, 1.0, t)))
	# ---- the clasp where the shawl's fronts meet: a worn gold oval with a feather on it
	b.use(M.rule())
	var cc := coat_pt(CLASP_Y + 0.018, PI * 0.5) + Vector3(0, 0, 0.004)
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.group()
	_lathe(b, cc, Vector3(0, 0.2, 1).normalized(), Vector3.RIGHT, [[0.0, -0.002], [0.024, -0.002], [0.026, 0.002],
			[0.022, 0.006], [0.0, 0.0075]], 16)
	# ---- the falconer's pad over his right shoulder, and the strap round his upper arm that holds it
	b.use(_pad_weights)
	b.paint(Color(1, 1, 1, 1), P_LEATHER)
	var nx := 12
	var np := 14
	var grid := []
	var uvs := []
	for i in nx + 1:
		var u := float(i) / nx
		var x := lerpf(PAD_X.x, PAD_X.y, u)
		var row := []
		var urow := []
		for j in np + 1:
			var v := float(j) / np
			var phi := lerpf(-PAD_PHI, PAD_PHI, v) * (1.0 - 0.18 * (1.0 - u) * (1.0 - u))
			var edge := minf(minf(u, 1.0 - u) * 3.0, minf(v, 1.0 - v) * 3.0)
			var lift := lerpf(0.004, PAD_LIFT, smoothstep(0.0, 1.0, minf(edge, 1.0)))
			row.append(_pad_pt(x, phi, lift))
			# (UV: metres-ish across the pad for the shader's stitching, its distance to the edge in UV2-like y)
			urow.append(Vector2(x, phi))
		grid.append(row)
		uvs.append(urow)
	b.grid(grid, func(p: Vector3) -> Vector3: return p - M.arm_center(-1.0, absf(p.x)), false, uvs)
	b.paint(Color(1, 1, 1, 0.5), P_LEATHER)
	var srings := []
	for xx: float in [0.36, 0.362, 0.376, 0.39, 0.392]:
		var ring := []
		for j in 18:
			var phi := TAU * j / 18.0
			var p := _sleeve_pt(-1.0, xx, phi)
			var c := M.arm_center(-1.0, xx)
			var d := 0.0 if xx < 0.361 or xx > 0.391 else 0.0045
			ring.append(p + (p - c).normalized() * (d + 0.001))
		srings.append(ring)
	b.group()
	b.tube(srings, false)
	# its buckle, on the outside of the arm
	var bk := _sleeve_pt(-1.0, 0.376, -PI * 0.5 + 0.2)
	var bc := M.arm_center(-1.0, 0.376)
	var bo := (bk - bc).normalized()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.group()
	var fr := []
	for i in 13:
		var a := TAU * float(i % 12) / 12.0
		fr.append(bk + bo * 0.008 + Vector3.RIGHT * cos(a) * 0.013 + bo.cross(Vector3.RIGHT).normalized() * sin(a) * 0.011)
	b.round_tube(fr, bo, 5, func(_t: float) -> float: return 0.0022, false)
	_cache["trims"] = b.commit()
	return _cache["trims"]


# A flat bar from a to e: `pv` across it, `nn` its face; w half its width, h its thickness.
static func _bar(b, a: Vector3, e: Vector3, pv: Vector3, nn: Vector3, w: float, h: float) -> void:
	b.group()
	var dirv := (e - a).normalized()
	var side := dirv.cross(nn).normalized()
	var rings := []
	for k in 2:
		var t := float(k)
		var p: Vector3 = a.lerp(e, t)
		var ww := w * lerpf(1.0, 0.55, t)
		rings.append([p + side * ww, p + side * ww * 0.6 + nn * h, p - side * ww * 0.6 + nn * h, p - side * ww])
	b.tube(rings, true)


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
		b.paint(Color(1, 1, 1, 1), P_TROUSER)
		var rings := []
		for y: float in M.leg_ys(M.LEG_TOP, BOOT_TOP - 0.05):
			var ring := []
			for j in 18:
				ring.append(M.leg_point(side, y, TAU * j / 18.0, (0.01 + 0.008 * smoothstep(0.9, 0.6, y)) * lerpf(0.6, 1.0, smoothstep(BOOT_TOP - 0.01, BOOT_TOP + 0.01, y)) + 0.014 * g(y - BOOT_TOP - 0.04, 0.03) * smoothstep(BOOT_TOP, BOOT_TOP + 0.02, y)))
			rings.append(ring)
		b.tube(rings, false)
		# the boot's shaft: from its top down to the foot, inside the shoe's top
		b.group()
		b.paint(Color(1, 1, 1, 1), P_BOOT)
		var shaft := []
		var ys := [BOOT_TOP + 0.008, BOOT_TOP + 0.006, BOOT_TOP, 0.34, 0.3, 0.26, 0.22, 0.17, 0.13, 0.1, 0.075]
		var dd := [0.004, 0.017, 0.019, 0.018, 0.016, 0.015, 0.014, 0.013, 0.013, 0.012, 0.011]
		for k in ys.size():
			var ring := []
			var y: float = ys[k]
			for j in 18:
				var a := TAU * j / 18.0
				# (the top a little higher at the front, as a riding boot's)
				var yy := y + (0.012 * (0.5 + 0.5 * cos(a)) if k < 3 else 0.0)
				ring.append(M.leg_point(side, yy, a, float(dd[k])))
			shaft.append(ring)
		b.tube(shaft, false)
		_boot_foot(b, side)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# The boot's foot (the Pearly-gates Bouncer's shoe, a touch fuller): rings round it, the sole a slab under it with a
# raised heel and a gap under the arch.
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
	var ns := 18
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


# ================================================================ his crown: the Wayfinder's wreath (lantern_guide_staff.gd)

static func crown(hull: PackedVector3Array) -> Node3D:
	return ST.crown(hull)


# ================================================================ his wings: a golden eagle's

# (Dec 13, Ted: "The Lantern Guide's wings are not attached!": at z -0.2 the roots stood 4-6 cm behind his mantle and
# coat (Winter's numbers; his back is flatter). They come out from under the mantle's fur now, as the Alchemist's do.)
const WING_ROOT := Vector3(0.09, 1.72, -0.148)
const WING_SCALE := 1.32
const G_ELBOW := Vector2(0.2, 0.32)
const G_WRIST := Vector2(0.44, 0.68)
const G_HAND := Vector2(0.68, 0.64)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	# (as seen: a Color reaches a vec3 uniform turned linear, so linear_to_srgb() undoes that; without it these came
	# out coppery orange over near-black)
	var mat := K.material("lantern_guide_wing", WING_SHADER, {"dark_col": Color("#1a1009").linear_to_srgb(),
			"brown_col": Color("#382417").linear_to_srgb(), "tawny_col": Color("#87602f").linear_to_srgb(),
			"gold_col": Color("#ad8443").linear_to_srgb(), "pale_col": Color("#86786a").linear_to_srgb(),
			"shaft_col": Color("#140d08").linear_to_srgb()})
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


static var _edge_pts := PackedVector2Array()


static func _fields(q: Vector2) -> Vector2:
	if _edge_pts.is_empty():
		for i in 61:
			_edge_pts.append(_edge(float(i) / 60.0))
	var d := INF
	for i in 60:
		var a := _edge_pts[i]
		var ab := _edge_pts[i + 1] - a
		var h := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		d = minf(d, q.distance_to(a + ab * h))
	return Vector2(0.75 * (1.0 - smoothstep(0.015, 0.13, d)) + 0.12 * smoothstep(0.1, 0.0, q.x) * smoothstep(-0.2, 0.1, q.y),
			smoothstep(0.08, 0.38, d))


# One feather (the Pearly-gates Bouncer's vane): UV = (across -1..1, along 0..1), UV2 = (seed, length),
# COLOR = (pos, paleness above, depth in the wing, 1), part = kind (0 primary, 1 secondary, 2 covert).
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0, em := 0.0) -> void:
	b.group()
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
			var f := _fields(q)
			b.paint(Color(pos, f.x, f.y, 1.0), kind)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz)) * WING_SCALE, Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)



const US_PRIMARY := [0.0, 0.12, 0.28, 0.44, 0.58, 0.7, 0.8, 0.88, 0.94, 0.98, 1.0]
const US_SECONDARY := [0.0, 0.22, 0.44, 0.64, 0.8, 0.9, 0.96, 1.0]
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
	# ---- primaries: ten, from the hand, fanned, the outer ones longest
	for i in 10:
		var s := float(i) / 9.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.38, -0.56, pow(s, 0.95))
		var len := lerpf(0.52, 0.84, s) - 0.07 * pow(s, 5.0)
		var z := (0.001 + 0.007 * s) * _thick(t)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.045, 0.5, z, 0, 0.0, K.hash1(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, 0.045 * len * _thick(t), 0.03, smoothstep(0.6, 1.0, s))
	# ---- secondaries and tertials
	for i in 21:
		var f := float(i) / 20.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := lerpf(0.5, 0.45, smoothstep(0.0, 0.6, f)) + 0.05 * smoothstep(0.75, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t)
		var dir := Vector2(cos(a), sin(a))
		_vane(bags[_sec(t)], side, root, dir, len, 0.05, 0.78, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, 0.015)
	# ---- coverts, above (face 1) and beneath (face -1)
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.1, 0.2, 0.034, 21, 0.01, T_WRIST - 0.01, 0.013],
			["primary", 0.045, 0.19, 0.026, 10, T_WRIST + 0.005, 0.97, 0.016],
			["median", 0.068, 0.13, 0.03, 19, 0.0, T_WRIST - 0.02, 0.021],
			["lesser", 0.036, 0.085, 0.027, 18, 0.0, T_WRIST - 0.02, 0.029],
			["marginal", 0.012, 0.06, 0.021, 26, 0.0, 0.975, 0.037],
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
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.9, z, 2, 2.0,
						K.hash1(i * 7.3 + float(r[1]) * 131.0 + face), t, US_COVERT, VS_COVERT, 0.008 * face, 0.002 * face)
		for i in 3:
			var t := T_WRIST + 0.01
			var a := -0.18 - 0.12 * i
			_vane(bags[2], side, _edge(t) + _edge_dn(t) * (0.006 + 0.006 * i), Vector2(cos(a), sin(a)), 0.075 - 0.012 * i, 0.014,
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
			var aw := 0.021 * lerpf(1.0, 0.6, smoothstep(0.5, 1.0, t)) * endk
			var az := 0.047 * _thick(t) * endk
			var cen := e + dn * 0.012
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				var f := _fields(q)
				b.paint(Color(t, f.x, f.y, smoothstep(0.35, -0.35, sin(ph))), 3.0)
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


# Golden-eagle feathers: dark brown, the coverts edged and washed golden-tawny (palest toward the shoulder), the flight
# feathers dark with faint grey bars at their bases, a pale band before each nearly black tip, the undersides greyer.
const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 dark_col; uniform vec3 brown_col; uniform vec3 tawny_col; uniform vec3 gold_col; uniform vec3 pale_col;
uniform vec3 shaft_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;
varying vec3 lp;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
	lp = CUSTOM0.xyz;
}

uint hu(uint x) { x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u; return x; }
float h1(float n) { return float(hu(uint(int(floor(n * 997.0)) + 1000000))) / 4294967295.0; }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	float pos = vc.r;
	float deep = vc.b;
	bool top = FRONT_FACING;
	float av = abs(v);
	vec3 col;
	float rs = h1(seed * 29.0);
	if (kind > 2.5) {
		// the leading edge: small golden-brown feathers in offset scallops
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(sp.x));
		col = mix(brown_col, tawny_col, 0.55);
		col *= mix(0.85 + 0.2 * smoothstep(0.15, 0.5, sc), 0.95, scf);
	} else if (kind > 1.5) {
		// a covert: brown with a golden-tawny fringe, the whole feather washed tawny near the shoulder (the pale
		// upperwing bar of a golden eagle), darker toward the hand
		float wash = (1.0 - smoothstep(0.25, 0.7, pos)) * (top ? 1.0 : 0.3);
		col = mix(brown_col, tawny_col, 0.06 + 0.32 * wash + 0.1 * rs);
		float fringe = smoothstep(0.55, 0.95, max(av, u * 0.9 + av * 0.2));
		col = mix(col, mix(tawny_col, gold_col, 0.4), fringe * (0.22 + 0.3 * wash));
		col = mix(col, dark_col, smoothstep(0.65, 1.0, pos) * 0.35);
		if (!top) { col = mix(col, pale_col * 0.75, 0.25); }
	} else {
		// a flight feather: dark brown, grey bars at its base (barely there from above), a pale band then a dark tip
		col = mix(dark_col, brown_col, 0.55 + 0.25 * rs);
		float ph = u * len * 38.0 + av * 0.6;
		float bars = smoothstep(0.35, 0.65, sin(ph * 6.2832) * 0.5 + 0.5) * (1.0 - smoothstep(0.4, 0.62, u));
		bars *= 1.0 - smoothstep(0.2, 0.6, fwidth(ph));
		col = mix(col, mix(pale_col, brown_col, 0.55), bars * (top ? 0.22 : 0.5));
		float band_c = kind < 0.5 ? 0.72 : 0.76;
		float pb = exp(-pow(abs((u - band_c) / 0.055), 2.0));
		col = mix(col, pale_col * 0.85, pb * (top ? 0.45 : 0.6));
		col = mix(col, dark_col * 0.55, smoothstep(band_c + 0.06, band_c + 0.16, u));
		if (!top) { col = mix(col, pale_col * 0.6, 0.18 * (1.0 - smoothstep(0.5, 0.8, u))); }
	}
	if (kind < 2.5) {
		// the vane: barbs angled along it, the quill a darker line, its edge a touch darker
		float ph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(ph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.93 + 0.1 * barbs;
		float rw = mix(0.03, 0.008, u);
		float rl = (1.0 - smoothstep(rw, rw + 2.0 * fwidth(v), av)) * (1.0 - smoothstep(0.8, 0.97, u));
		col = mix(col, shaft_col, rl * 0.5);
		col *= 1.0 - 0.15 * smoothstep(0.85, 1.0, av);
		col *= 1.0 - 0.12 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.6 : 1.0) * deep;
	}
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = 0.78;
	SPECULAR = 0.3;
	METALLIC = 0.0;
	BACKLIGHT = vec3(0.12, 0.08, 0.05);
	RIM = 0.25;
	RIM_TINT = 0.4;
}
"""


# ================================================================ the material

static func material(skin: String, two_sided: bool) -> ShaderMaterial:
	var params := {"skin_col": Color(skin)}
	for k in PALETTE:
		if k != "skin":
			params[k + "_col"] = Color(PALETTE[k])
	return K.material("lantern_guide" + ("2" if two_sided else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + SHADER, params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 coat_col; uniform vec3 coat_dark_col; uniform vec3 facing_col; uniform vec3 lining_col;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col;
uniform vec3 fur_col; uniform vec3 fur_shade_col;
uniform vec3 leather_col; uniform vec3 leather_dark_col; uniform vec3 stitch_col;
uniform vec3 rope_col; uniform vec3 rope_dark_col; uniform vec3 trouser_col; uniform vec3 boot_col; uniform vec3 sole_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
}

uint hu(uint x) { x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u; return x; }
float h3(vec3 p) { ivec3 i = ivec3(floor(p)); return float(hu(uint(i.x) * 73856093u ^ hu(uint(i.y) * 19349663u ^ hu(uint(i.z) * 83492791u)))) / 4294967295.0; }
float h1(float n) { return float(hu(uint(int(floor(n)) + 1000000))) / 4294967295.0; }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
// a thread line d metres from its middle, w its half width: fades to a faint average where it would shimmer
float thread(float d, float w) {
	float fw = max(fwidth(d), 1e-5);
	float l = 1.0 - smoothstep(w - fw, w + fw, d);
	return mix(l, 0.25 * (1.0 - smoothstep(0.0, w * 30.0, d)), smoothstep(w * 0.8, w * 3.0, fw));
}

// worn gold: metallic about 0.55, the light faked from the reflected view, a touch of its own glow
vec3 goldc(vec3 n, vec3 view, mat4 ivm) {
	vec3 rv = (ivm * vec4(reflect(-view, n), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	float fres = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	vec3 c = mix(gold_dark_col, gold_col, 0.35 + 0.65 * sky);
	return mix(c, gold_hi_col, fres * 0.4 + 0.3 * pow(sky, 6.0));
}

// a little feather: q metres from its middle, pointing along +y, s its length; the distance to its lines (shaft, vane
// outline, a few barbs)
float feather_d(vec2 q, float s) {
	q /= s;
	float d = seg_d(q, vec2(0.0, -0.5), vec2(0.0, 0.45));
	float y = clamp(q.y, -0.35, 0.5);
	float w = 0.22 * sqrt(max(0.0, 1.0 - pow(abs((y - 0.05) / 0.45), 2.0)));
	float vane = abs(abs(q.x) - w);
	vane = max(vane, max(-0.35 - q.y, q.y - 0.5));
	d = min(d, vane);
	for (int k = 0; k < 4; k++) {
		float yy = -0.2 + 0.17 * float(k);
		float ww = 0.22 * sqrt(max(0.0, 1.0 - pow(abs((yy + 0.08 - 0.05) / 0.45), 2.0)));
		d = min(d, seg_d(vec2(abs(q.x), q.y), vec2(0.0, yy), vec2(ww * 0.95, yy + 0.08)));
	}
	return d * s;
}

// a running border of laurel-like feathers along a line: q.x across it (0 its middle), q.y along it
float border_d(vec2 q, float per) {
	float k = floor(q.y / per);
	float f = q.y - (k + 0.5) * per;
	float sgn = mod(k, 2.0) < 1.0 ? 1.0 : -1.0;
	vec2 p = vec2(q.x * sgn, f);
	// a feather leaning out from the middle line
	float c = 0.7071;
	vec2 r = vec2(p.x * c - p.y * c, p.x * c + p.y * c) - vec2(0.0, per * 0.35);
	float d = feather_d(r, per * 1.15);
	return min(d, abs(q.x) + 1.0);
}

// wool: a soft twill, flecked, felted in patches (faded where it would shimmer)
vec3 wool(vec3 base, vec3 p) {
	float tw = 0.5 + 0.5 * sin((p.y * 0.7 + (p.x + p.z) * 0.7) * 1900.0);
	tw = mix(tw, 0.5, smoothstep(0.3, 1.0, fwidth(p.y * 1350.0)));
	float blot = n3(p * 22.0);
	float fleck = smoothstep(0.78, 0.9, n3(p * 520.0));
	return base * (0.93 + 0.045 * tw + 0.06 * blot) * (1.0 - 0.08 * fleck);
}

vec3 coatc(vec3 p, vec3 n, vec3 view, mat4 ivm) {
	float facing = clamp(dot(n, view), 0.0, 1.0);
	vec3 wn = (ivm * vec4(n, 0.0)).xyz;
	vec3 c = wool(coat_col, p);
	c = mix(coat_dark_col, c, 0.5 + 0.5 * pow(facing, 0.5));
	c *= 0.84 + 0.16 * smoothstep(-0.7, 0.6, wn.y);
	c += vec3(0.05, 0.05, 0.05) * pow(1.0 - facing, 3.0);
	return c;
}

float crease(float d, float w) { return exp(-pow(abs(d / w), 2.0)) - 0.5 * exp(-pow(abs((d - w * 1.6) / w), 2.0)); }

// how much of a gold thread is left (rubbed off in patches: "faded golden highlights")
float worn(vec3 p) {
	return 0.35 + 0.65 * smoothstep(0.32, 0.62, n3(p * 34.0) * 0.7 + n3(p * 130.0) * 0.3);
}

// fur: soft clumps, strands running down it, brighter at its edges. o = (roughness, specular)
vec3 furc(vec3 p, vec3 wn, float facing, out vec2 o) {
	float clump = 0.6 * n3(p * vec3(150.0, 85.0, 150.0)) + 0.4 * n3(p * vec3(42.0, 28.0, 42.0));
	float sp = 560.0;
	float strands = n3(vec3(p.x * sp, p.y * 100.0, p.z * sp));
	strands = mix(strands, 0.5, smoothstep(0.3, 1.0, fwidth(p.x * sp)));
	vec3 c = mix(fur_shade_col, fur_col, 0.62 + 0.38 * smoothstep(0.25, 0.75, clump)) * (0.88 + 0.15 * strands);
	c = mix(c, vec3(1.0), pow(max(1.0 - facing, 0.0), 1.6) * 0.35);
	c *= 0.84 + 0.16 * smoothstep(-0.6, 0.6, wn.y);
	o = vec2(0.95, 0.15);
	return c;
}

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
	if (part < 0.5) {
		c = skin_col * (0.97 + 0.05 * n3(rp * 120.0));
		float knuck = smoothstep(1.06, 1.09, abs(rp.x)) * step(rp.y, 1.83);
		c = mix(c, c * vec3(1.03, 0.88, 0.86), knuck * 0.55);
		// an old man's hands: a few age spots
		c *= 1.0 - 0.1 * smoothstep(0.72, 0.8, n3(rp * 260.0)) * smoothstep(0.95, 1.0, abs(rp.x));
		rough = 0.6;
		spec = 0.35;
		back = skin_col * vec3(0.55, 0.22, 0.16) * 0.3;
		rim = 0.15;
	} else if (part < 1.5) {
		if (!FRONT_FACING) {
			// the lining: darker grey wool
			c = wool(lining_col, rp * 1.4) * (0.75 + 0.15 * fres);
			rough = 0.9;
			back = vec3(0.1);
		} else {
			c = coatc(rp, nv, VIEW, INV_VIEW_MATRIX);
			float emb = 0.0;      // gold thread
			if (a > 0.9) {
				// the body: closed down his front under the shawl, a gold-thread border either side of the closing,
				// little gold feathers scattered over his chest
				float px = abs(rp.x);
				float front = smoothstep(0.02, 0.05, rp.z) * step(rp.y, 1.62);
				c *= 1.0 - 0.25 * band(px, 0.0012) * front;
				emb = max(emb, thread(abs(px - 0.012), 0.001) * front);
				emb = max(emb, thread(border_d(vec2(px - 0.024, rp.y), 0.028), 0.0007) * front * step(0.012, px) * step(px, 0.05));
				// a seam down his back
				c *= 1.0 - 0.12 * band(rp.x, 0.0006) * step(rp.z, -0.02);
			} else if (a > 0.75) {
				// the skirt: a band of gold feather border up its front edges and round its hem, two fine lines either
				// side of it; little feathers scattered above it, rubbed away in places
				float L = UV2.x;
				float e = min(UV.x, L - UV.x);
				float hh = rp.y - 0.49;
				float m = min(e, hh);
				float bw = 0.045;
				float edge_band = step(m, bw + 0.012);
				emb = max(emb, thread(abs(m - 0.008), 0.0011));
				emb = max(emb, thread(abs(m - bw - 0.004), 0.0009));
				vec2 bq = e < hh ? vec2(e - bw * 0.5 - 0.006, rp.y) : vec2(hh - bw * 0.5 - 0.006, UV.x);
				emb = max(emb, thread(border_d(bq, 0.034), 0.0008) * step(0.012, m) * step(m, bw));
				// scattered feathers (one in some cells of a grid round the skirt)
				vec2 g = vec2(UV.x, rp.y) / 0.11;
				vec2 cell = floor(g);
				float hsh = h1(cell.x * 31.0 + cell.y * 173.0);
				if (hsh > 0.45 && m > bw + 0.04) {
					vec2 f = (fract(g) - 0.5) * 0.11;
					float ang = (hsh - 0.7) * 2.2;
					vec2 r = vec2(f.x * cos(ang) - f.y * sin(ang), f.x * sin(ang) + f.y * cos(ang));
					emb = max(emb, thread(feather_d(r, 0.042), 0.0007));
				}
				c *= 1.0 - 0.06 * smoothstep(0.3, 1.0, sin(UV.x * 40.0 + 1.3)) * smoothstep(1.3, 0.7, rp.y);
				c *= 1.0 - 0.05 * edge_band;
			} else if (a > 0.68) {
				// the rolled front edges: gold-bound
				emb = 0.8;
			} else if (a > 0.62) {
				// a turned-back cuff: two gold bands and a feather border between
				float cu = abs(rp.x);
				emb = max(emb, thread(abs(cu - 0.81), 0.0012));
				emb = max(emb, thread(abs(cu - 0.893), 0.0012));
				float ar = atan(rp.z, rp.y - 1.82) * 0.06;
				emb = max(emb, thread(border_d(vec2(cu - 0.851, ar), 0.03), 0.0007) * step(0.818, cu) * step(cu, 0.886));
			} else if (a > 0.55) {
				// a sleeve: soft folds in the crook of the elbow, a gold line up the outside
				float ex = abs(rp.x) - 0.629;
				float f = 0.0;
				for (int k = -1; k <= 1; k++) {
					float kk = float(k);
					f += crease(ex - kk * 0.022 - (rp.y - 1.82) * 0.35 * kk, 0.0035) * (1.0 - 0.3 * abs(kk));
				}
				c *= 1.0 - 0.14 * f * smoothstep(-0.02, 0.03, rp.z) * exp(-pow(abs(ex / 0.05), 2.0));
			}
			emb *= worn(rp);
			vec3 gv = goldc(nv, VIEW, INV_VIEW_MATRIX);
			c = mix(c, gv, emb);
			metal = 0.55 * emb;
			rough = mix(0.88, 0.38, emb);
			spec = mix(0.25, 0.55, emb);
			emit += gold_col * 0.08 * emb;
			back = vec3(0.12);
			rim = 0.12;
			if (a > 0.55 && a < 0.62) {
				// the shawl's fur carried out over the top of the sleeve (COLOR.r 0.5 on its edge)
				float fwr = max(fwidth(vcol.r), 1e-4);
				float fm = smoothstep(0.5 - fwr, 0.5 + fwr, vcol.r);
				if (fm > 0.0) {
					vec2 fo;
					vec3 fc = furc(rp, wn, facing, fo);
					c = mix(c, fc, fm);
					rough = mix(rough, fo.x, fm);
					spec = mix(spec, fo.y, fm);
					metal *= 1.0 - fm;
					emit *= 1.0 - fm;
					back = mix(back, fur_col * 0.3, fm);
					rim = mix(rim, 0.45, fm);
				}
			}
		}
	} else if (part < 2.5) {
		vec2 fo;
		c = furc(rp, wn, facing, fo);
		rough = fo.x;
		spec = fo.y;
		back = fur_col * 0.3;
		rim = 0.45;
	} else if (part < 3.5) {
		// worn gold pieces (the clasp, the strap's buckle): a feather pressed in the clasp's face
		c = goldc(nv, VIEW, INV_VIEW_MATRIX);
		float fd = feather_d(vec2(rp.x, rp.y - 1.618), 0.034);
		c *= 1.0 - 0.35 * band(fd, 0.0009) * step(abs(rp.x), 0.03) * step(0.0, rp.z - 0.1);
		c *= 0.85 + 0.15 * worn(rp * 2.0);
		metal = 0.55;
		rough = 0.35;
		spec = 0.6;
		emit = gold_col * 0.08;
	} else if (part < 4.5) {
		// the falconer's pad: old oiled leather, darker and scuffed where the talons grip, stitched round its edge
		float sc = n3(rp * 160.0);
		c = mix(leather_dark_col, leather_col, 0.55 + 0.45 * sc);
		float grip = 1.0 - smoothstep(0.02, 0.07, length(vec2(abs(rp.x) - 0.252, rp.z - 0.02)));
		c = mix(c, leather_dark_col, grip * 0.4);
		float scr = smoothstep(0.75, 0.8, n3(vec3(rp.x * 900.0, rp.y * 300.0, rp.z * 900.0)));
		c = mix(c, leather_col * 1.4, scr * grip * 0.5);
		if (a > 0.75) {
			float ex = min(abs(UV.x - 0.165), abs(UV.x - 0.37));
			float ey = (1.3 - abs(UV.y)) * 0.08;
			float e = min(ex, ey);
			float st = band(e - 0.008, 0.0012) * step(0.5, fract((UV.x * 3.0 + UV.y * 0.25) * 60.0 + 0.25));
			c = mix(c, stitch_col, st);
			c *= 1.0 - 0.25 * (1.0 - smoothstep(0.0, 0.004, e));
		} else {
			// the strap: a stitched line along each edge
			float sx = abs(abs(rp.x) - 0.376);
			c *= 1.0 - 0.2 * band(sx - 0.011, 0.0008);
		}
		c = mix(c, c * 1.5 + 0.03, fres * 0.4);
		rough = 0.5;
		spec = 0.45;
		rim = 0.15;
	} else if (part < 5.5) {
		c = wool(trouser_col, rp) * (0.84 + 0.16 * smoothstep(-0.6, 0.6, wn.y));
		c = mix(trouser_col * 0.7, c, 0.6 + 0.4 * pow(facing, 0.5));
		rough = 0.9;
		back = vec3(0.1);
	} else if (part < 6.5) {
		if (a > 0.75) {
			// laced brown boots: worn leather, creased at the ankle, scuffed at the toe; a row of eyelets and a lace
			// criss-crossing up the front
			float ax = abs(rp.x);
			float hx = ax - 0.1453;
			float front = smoothstep(0.0, 0.06, rp.z + 0.02);
			c = boot_col * (0.88 + 0.16 * n3(rp * 80.0));
			float ankle = smoothstep(0.19, 0.13, rp.y) * smoothstep(0.08, 0.11, rp.y);
			c *= 1.0 - 0.18 * ankle * smoothstep(0.4, 1.0, sin(rp.y * 480.0 + rp.x * 40.0));
			float toe = smoothstep(0.14, 0.2, rp.z) * step(rp.y, 0.1);
			c = mix(c, boot_col * 1.35, toe * smoothstep(0.5, 0.8, n3(rp * 300.0)));
			c = mix(c, c * 1.4 + 0.03, fres * 0.5);
			rough = 0.45;
			spec = 0.45;
			float topd = 0.372 + 0.012 * front - rp.y;
			c *= 1.0 - 0.3 * band(topd - 0.006, 0.0008);
			// the lacing: over the instep and up the shin
			float lz = rp.z - 0.06 + (rp.y - 0.2) * 0.1;
			float lace_zone = step(0.13, rp.y) * step(rp.y, 0.36) * step(0.0, lz + 0.05) * front;
			float per = 0.022;
			float ly = rp.y - 0.13;
			float k = floor(ly / per);
			float f = ly - (k + 0.5) * per;
			float eye_d = min(length(vec2(hx - 0.016, f)), length(vec2(hx + 0.016, f)));
			float eyelet = band(eye_d - 0.0026, 0.0009) * lace_zone;
			float x1 = seg_d(vec2(hx, f), vec2(-0.016, -per * 0.5), vec2(0.016, per * 0.5));
			float x2 = seg_d(vec2(hx, f), vec2(0.016, -per * 0.5), vec2(-0.016, per * 0.5));
			float lace = inside(min(x1, x2) - 0.0018) * lace_zone * step(abs(hx), 0.02);
			c = mix(c, gold_col * 0.9, eyelet);
			c = mix(c, rope_dark_col * 0.9, lace);
			c *= 1.0 - 0.3 * band(abs(hx) - 0.019, 0.001) * lace_zone;
		} else {
			c = sole_col;
			rough = 0.6;
			spec = 0.25;
		}
	} else {
		// the rope: three strands twisted, fibres along them; the ends frayed out into loose fibres
		float L = max(vcol.g * 2.0, 0.05);
		float along = UV.y * L;
		float tw = fract(UV.x * 3.0 + along * 38.0);
		float strand = smoothstep(0.0, 0.25, tw) * (1.0 - smoothstep(0.75, 1.0, tw));
		float fib = n3(vec3(UV.x * 40.0, along * 900.0, vcol.r * 7.0));
		c = mix(rope_dark_col, rope_col, 0.35 + 0.65 * strand) * (0.85 + 0.25 * fib);
		if (vcol.b < 0.75) {
			float fray = smoothstep(0.84, 0.92, UV.y);
			float hair = n3(vec3(UV.x * 90.0, along * 60.0, 3.0));
			c = mix(c, mix(rope_dark_col, rope_col * 1.1, hair), fray);
			// a whipping of dark twine above the fray
			c = mix(c, rope_dark_col * 0.7, band(UV.y - 0.825, 0.012));
		}
		rough = 0.92;
		spec = 0.2;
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
