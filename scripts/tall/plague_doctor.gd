# The Plague Doctor (demon; Dec 9, Ted's pick D4: "Plague Doctors are all missing horns... For horns, I think he'd have
# something stylized, poking through the raggedy hat", and "could he be dangling a little incense thingy with a little
# smoke coming out, that can trail a little behind him when he moves?"). A demon on the tall men's figure (tall_figure_m.gd,
# M), like the Fallen Paladin; goofy-spooky, never gory; big shapes for a demon drawn at 60%: the beak, the hat, the coat.
#   - his head (plague_doctor_head.gd): a leather hood, the cracked bone-white beak mask with two glowing red lenses and
#     a jaw that clacks now and then, the raggedy wide-brimmed hat with torn holes his horns come up through;
#   - his crown ("horns_plague", the head file's crown()): two bone-white horns darkening to black points, up through the
#     hat's holes;
#   - a long black leather coat: fitted over his chest, open down the front over a deep red waistcoat (pewter buttons, a
#     black cravat with a red stone), wide lapels piped in red, a tall collar standing up round the back of his neck, red
#     inside; a belt with an iron buckle at his waist; the skirt down to his shins, lined in red satin, its hem torn
#     ragged, swinging on Krampus's four coat panels (krampus.gd CoatPanels: helper bones every skeleton already has);
#     the legs keep a little less of their swing under it (gown_modifier.gd);
#   - sleeves with wide strapped cuffs, iron studs along his shoulders; black leather gloves, horn-black claws out of
#     their fingertips;
#   - dark pinstriped trousers in black boots with red-edged soles;
#   - a small iron censer on a chain from his left hand, swinging, coals glowing in it, thin wisps of smoke trailing
#     behind him (plague_doctor_censer.gd);
#   - ragged black crow's-feather wings, a blue-violet sheen on them, their flight feathers frayed and notched, in span
#     sections (Arm, Forearm, Hand) for the articulated wing motion (Winter's structure, season_winter.gd).
# Kept apart from the Lantern Ghost (a cyan see-through hooded spectre) and the Demon Cultist (a purple robe): no hood
# shadow and no robe here; his look is the beak, the hat and the coat.
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose), skinned by K's Bag; one shader
# (plague_doctor_look.gd) paints everything but his wings and the smoke.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/plague_doctor_head.gd")
const PL = preload("res://scripts/tall/plague_doctor_look.gd")
const CZ = preload("res://scripts/tall/plague_doctor_censer.gd")
const KR = preload("res://scripts/tall/krampus.gd")
const DT = preload("res://scripts/tall/demon_tail.gd")

const NAME := "PlagueDoctor"
const LABEL := "Plague Doctor"
const ROLE := "demon"
const CROWN := "horns_plague"
const CROWN_LABEL := "Plagued"
const PALETTE := PL.PALETTE

const P_SKIN := PL.P_SKIN
const P_COAT := PL.P_COAT
const P_LEATHER := PL.P_LEATHER
const P_IRON := PL.P_IRON
const P_TROUSER := PL.P_TROUSER
const P_BUTTON := PL.P_BUTTON

const LEG_SWING := {
	"keep": {"upperleg.l": 0.78, "upperleg.r": 0.78, "lowerleg.l": 0.8, "lowerleg.r": 0.8},
	"crouched": {"upperleg.l": 0.45, "upperleg.r": 0.45, "lowerleg.l": 0.6, "lowerleg.r": 0.6},
}

static var _cache := {}


# ================================================================ the pieces Characters asks for

# Sara, Dec 13: "All demons should have tails." A thin black leather tail out through the vent of his coat at the belt, a fan of ragged crow's feathers on
# its end (his wings').
const DEMON_TAIL := {
	"pts": [Vector3(0, 1.24, -0.145), Vector3(0, 1.23, -0.27), Vector3(0.02, 1.17, -0.42), Vector3(0.06, 1.06, -0.55), Vector3(0.13, 0.95, -0.64), Vector3(0.21, 0.89, -0.68), Vector3(0.28, 0.92, -0.69), Vector3(0.32, 1.0, -0.66)],
	"r": [[0.0, 0.028], [1.0, 0.009]],
	"sides": 8,
	"n": 40,
	"part": DT.P_GLOSS,
	"col": "#231f20",
	"col2": "#1d1b1f",
	"tip": ["flame", 0.16, "#1c1a26", DT.P_GLOSS],
}


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var tail := DT.Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var skin: String = skin_hex if skin_hex != "" else str(PALETTE["skin"])
	var m := H.material(skin, false)
	var panels: bool = KR.CoatPanels.ensure_bones(sk)    # (before the first K.put makes the skin)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			var two := H.material(skin, true)
			K.put(sk, "PD_Body", _body_mesh(), m)
			K.put(sk, "PD_Coat", _coat_mesh(), two)
			K.put(sk, "PD_Skirt", KR.CoatPanels.remapped(_skirt_mesh(), sk, panels), two)
			K.put(sk, "PD_Trims", _trims_mesh(), m)
			if panels:
				var cp: SkeletonModifier3D = KR.CoatPanels.new()
				cp.name = "CoatPanels"
				sk.add_child(cp)
			var swing: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			swing.name = "CoatStride"
			swing.keep = LEG_SWING["keep"]
			swing.crouched = LEG_SWING["crouched"]
			sk.add_child(swing)
			var cz = CZ.Censer.new()
			cz.name = "Censer"
			cz.mat = m
			cz.chain_mesh = CZ.mesh()
			cz.smoke_mat = CZ.smoke_material()
			sk.add_child(cz)
		"lower":
			DT.put(sk, "PD_Tail", DEMON_TAIL, tail)
			K.put(sk, "PD_Legs", _legs_mesh(), m)


static func hull() -> PackedVector3Array:
	return H.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return H.crown(hull_pts)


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


static func _th(a: float) -> float:
	return PI * 0.5 - a


static func _lathe(b, c: Vector3, axis: Vector3, x0: Vector3, prof: Array, segs: int) -> void:
	H._lathe(b, c, axis, x0, prof, segs)


# ================================================================ the coat's shape

const WAIST := 1.3             # the coat body's bottom (inside the skirt's top, under the belt)
const BELT_Y := Vector2(1.322, 1.394)
const SKIRT_TOP := 1.37
const HEM_Y := PL.HEM_Y
const COAT_TOP := 1.93         # the coat's body runs up into his neck (inside the head's neck there)
const SLEEVE_END := 0.9


# How far the coat stands off his body at (y, a): a little room over the chest, falling straight past the belly; the
# waistcoat in its open front a little further in, so the lapels' edges stand over it.
const FRONT_FILL := [[1.25, 0.008], [1.36, 0.014], [1.45, 0.018], [1.55, 0.017], [1.64, 0.014], [1.72, 0.011], [1.8, 0.007],
		[1.87, 0.003], [1.95, 0.0]]
static func coat_d(y: float, a: float) -> float:
	var s := sin(a)
	var front := smoothstep(0.15, 0.8, s)
	var back := smoothstep(0.2, 0.85, -s)
	var d := 0.01 + K.curve(FRONT_FILL, y) * front + 0.004 * back * g(y - 1.68, 0.12)
	d *= 1.0 - smoothstep(1.86, 1.93, y) * 0.7
	return d


static func coat_pt(y: float, a: float, extra := 0.0) -> Vector3:
	var d := coat_d(y, a) + extra
	var p0 := M.torso_point(minf(y, M.TOP_Y), a, 1.0)
	if sin(a) > 0.0:
		var ow := PL.open_w(y)
		var op := smoothstep(ow + 0.004, ow - 0.004, absf(p0.x)) * smoothstep(1.4, 1.45, y)
		d -= 0.006 * op
	var dip := M._root_dip(y, a) * 2.5
	return M.torso_out(y, a, d - dip, 1.0)


# A point on the coat's front where x is `x` (his left positive) at height y, `extra` further out.
static func front_pt(y: float, x: float, extra := 0.0) -> Vector3:
	return coat_pt(y, M.front_a(y, x), extra)


# ================================================================ the body: hips under the skirt, gloved hands, claws

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	# the trousers over his hips (seen up the open front of the skirt), up inside the coat
	b.paint(Color(1, 1, 1, 1), P_TROUSER)
	M.torso(b, 32, 1.0, 0.004, M.CROTCH_Y, 1.33)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.7), P_LEATHER)
		M.arm_tube(b, side, 0.84, 0.985, 0.0025, 16, false)
		b.group()
		M.hand(b, side, 0.0025)
	_cache["body"] = M.true_normals(b, b.commit())
	return _cache["body"]


# Horn-black claws out of his glove's fingertips (and the thumb), hooked down (M.hand's fingers, a little longer).
static func _claws(b, side: float) -> void:
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var tips := []
	for f in 4:
		var z := z0 + lerpf(0.029, -0.028, f / 3.0)
		var len: float = [0.088, 0.098, 0.093, 0.074][f]
		var x0 := 1.076
		var tip := Vector3((x0 + len) * side, M.ARM_Y - 0.025, z)
		var prev := Vector3((x0 + len * 0.75) * side, M.ARM_Y - 0.012, z)
		tips.append([tip, (tip - prev).normalized(), 0.0074])
	var th_tip := Vector3(1.066 * side, M.ARM_Y - 0.022, z0 + 0.066)
	var th_prev := Vector3(1.03 * side, M.ARM_Y - 0.013, z0 + 0.057)
	tips.append([th_tip, (th_tip - th_prev).normalized(), 0.0085])
	for e: Array in tips:
		var p: Vector3 = e[0]
		var d: Vector3 = e[1]
		var r: float = e[2]
		var down := Vector3.DOWN
		var pts := []
		for k in 7:
			var t := float(k) / 6.0
			pts.append(p - d * 0.008 + d * 0.034 * t + down * 0.018 * t * t)
		var base: int = b.v.size()
		b.group()
		b.paint(Color(0, 0, 0, 0.3), P_IRON)
		b.round_tube(pts, Vector3.UP, 7, func(t: float) -> float: return r * (1.0 - 0.92 * pow(t, 0.9)))
		for k in range(base, b.v.size()):
			b.col[k] = Color(clampf(((b.v[k] as Vector3) - p).dot(d) / 0.03 + 0.2, 0.0, 1.0), 0, 0, 0.3)


# ================================================================ the coat: body, sleeves, collar, lapels

static func _coat_mesh() -> ArrayMesh:
	if _cache.has("coat"):
		return _cache["coat"]
	var b := K.Bag.new()
	b.use(M.rule())
	var cols := 64
	var angs := []
	for j in cols + 1:
		angs.append(-PI * 0.5 + TAU * float(j) / cols)     # (from his back round by his left, his front, his right)
	# ---- the coat's body from the waist up into his neck (its open front the waistcoat: painted)
	b.paint(Color(1, 1, 1, 1), P_COAT)
	var nb := 30
	var grid := []
	for i in nb + 1:
		var v := float(i) / nb
		var y := lerpf(WAIST, COAT_TOP, 1.0 - pow(1.0 - v, 1.15))
		var row := []
		for j in cols + 1:
			row.append(coat_pt(y, angs[j]))
		grid.append(row)
	b.grid(grid, func(p: Vector3) -> Vector3: return _surf_n(p))
	# ---- the sleeves (each grown out of the coat at its root)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_COAT)
		var rings := []
		for x: float in _sleeve_xs():
			var ring := []
			for j in 26:
				ring.append(_sleeve_pt(side, x, TAU * j / 26.0))
			rings.append(ring)
		b.tube(rings, false)
		# the wide cuff, strapped (COLOR.r along it), turned back over the sleeve's end
		b.group()
		b.paint(Color(0, 1, 1, 0.3), P_COAT)
		var crings := []
		var xs := [0.79, 0.795, 0.81, 0.84, 0.87, 0.895, 0.912, 0.918, 0.914]
		var ds := [0.0, 0.006, 0.01, 0.012, 0.015, 0.019, 0.022, 0.016, 0.004]
		var base: int = b.v.size()
		for k in xs.size():
			var ring := []
			var x: float = minf(float(xs[k]), SLEEVE_END + 0.02)
			for j in 26:
				var phi := TAU * j / 26.0
				var p := _sleeve_pt(side, minf(x, SLEEVE_END), phi)
				var c := M.arm_center(side, minf(x, SLEEVE_END))
				var q := p + (p - c).normalized() * float(ds[k]) + Vector3(side * maxf(x - SLEEVE_END, 0.0), 0, 0)
				ring.append(q)
			crings.append(ring)
		b.tube(crings, false)
		for k in range(base, b.v.size()):
			var f := clampf(((absf((b.v[k] as Vector3).x)) - 0.79) / (0.918 - 0.79), 0.0, 1.0)
			b.col[k] = Color(f, 1, 1, 0.3)
	# ---- the collar: standing up round the back of his neck, flaring out, red inside (its back faces)
	b.use(["chest"])
	b.group()
	b.paint(Color(0, 1, 1, 0.5), P_COAT)
	var crows := []
	var ccols := []
	var nc := 40
	var nr := 7
	for i in nr + 1:
		var v := float(i) / nr
		var row := []
		var col := []
		for j in nc + 1:
			var th := lerpf(COLLAR_TH, TAU - COLLAR_TH, float(j) / nc)
			row.append(_collar_pt(th, v))
			col.append(Color(v, 1, 1, 0.5))
		crows.append(row)
		ccols.append(col)
	var cbase: int = b.v.size()
	b.grid(crows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.01))
	for i in nr + 1:
		for j in nc + 1:
			b.col[cbase + i * (nc + 1) + j] = ccols[i][j]
	# its top edge rolled (black leather)
	var edge := []
	for j in nc + 1:
		edge.append(_collar_pt(lerpf(COLLAR_TH, TAU - COLLAR_TH, float(j) / nc), 1.0))
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_COAT)
	b.round_tube(edge, Vector3.UP, 6, func(_t: float) -> float: return 0.0035)
	# ---- the lapels: lying back over the coat along each edge of its open front, piped in red along the fold
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		var lrows := []
		var lcols := []
		var fold := []
		var ny := 22
		for i in ny + 1:
			var y := lerpf(LAPEL_Y0, LAPEL_Y1, float(i) / ny)
			var ow := PL.open_w(y)
			var lw := _lapel_w(y)
			var row := []
			var col := []
			for k in 6:
				var f := float(k) / 5.0
				var x := (ow - 0.003 + lw * f) * side
				var lift := 0.009 * (1.0 - f * f) + 0.0025 + 0.004 * smoothstep(1.7, 1.86, y) * (1.0 - f)
				row.append(front_pt(y, x, lift))
				col.append(Color(f, 1, 1, 0.4))
			lrows.append(row)
			lcols.append(col)
			fold.append(front_pt(y, (ow - 0.003) * side, 0.0115 + 0.004 * smoothstep(1.7, 1.86, y)))
		b.group()
		b.paint(Color(1, 1, 1, 0.4), P_COAT)
		var lbase: int = b.v.size()
		b.grid(lrows, func(p: Vector3) -> Vector3: return _surf_n(p))
		for i in ny + 1:
			for k in 6:
				b.col[lbase + i * 6 + k] = lcols[i][k]
		b.group()
		b.paint(Color(1, 1, 1, 0.7), P_COAT)
		b.round_tube(fold, Vector3.UP, 6, func(_t: float) -> float: return 0.0036)
		# the coat's front edge on down to the belt (the piping)
		var low := []
		for i in 7:
			var y := lerpf(WAIST + 0.02, LAPEL_Y0 + 0.004, float(i) / 6.0)
			low.append(front_pt(y, (PL.open_w(y) - 0.002) * side, 0.0035))
		b.group()
		b.round_tube(low, Vector3.UP, 6, func(_t: float) -> float: return 0.0032)
	_cache["coat"] = b.commit()
	return _cache["coat"]


const LAPEL_Y0 := 1.43
const LAPEL_Y1 := 1.875
# A lapel's width at height y: narrow at the belt, broad over his chest, a notch cut in it high up.
static func _lapel_w(y: float) -> float:
	var w := 0.01 + 0.062 * smoothstep(1.44, 1.74, y)
	w -= 0.03 * smoothstep(1.765, 1.785, y) * smoothstep(1.815, 1.795, y)
	w -= 0.02 * smoothstep(1.83, 1.875, y)
	return w


# The collar: from where the lapels end at his front (COLLAR_TH round from his front each side) round the back of his
# neck; v 0 on the coat, 1 its top: up and flaring out, tallest behind.
const COLLAR_TH := 0.62
static func _collar_pt(th: float, v: float) -> Vector3:
	var back := 0.5 - 0.5 * cos(th)
	var a := PI * 0.5 - th
	var yb := lerpf(1.858, 1.885, back)
	var base := coat_pt(yb, a, 0.002)
	var yt := lerpf(1.93, 2.0, pow(back, 0.8))
	var dir := Vector3(sin(th), 0.0, cos(th) * 1.08)
	var flare := lerpf(0.022, 0.05, back)
	var top := Vector3(base.x, yt, base.z) + dir * flare
	var p := base.lerp(top, v)
	# (bowed out a little through its middle)
	p += dir * 0.008 * sin(v * PI)
	# its front ends rounded off as they come down to the lapels
	var endk := smoothstep(COLLAR_TH, COLLAR_TH + 0.4, minf(th, TAU - th))
	p.y = lerpf(base.y + (p.y - base.y) * 0.45, p.y, endk)
	return p


# The sleeve's ring positions: close at the root.
static func _sleeve_xs() -> Array:
	var out := []
	var x := M.ARM_X0
	while x < SLEEVE_END - 0.002:
		out.append(x)
		var step := 0.026
		step = minf(step, lerpf(0.026, 0.005, g(x - M.ARM_X0, 0.025)))
		step = minf(step, lerpf(0.026, 0.009, g(x - 0.3, 0.06)))
		step = minf(step, lerpf(0.026, 0.014, g(x - M.ELBOW_X, 0.05)))
		x += step
	out.append(SLEEVE_END)
	return out


# The sleeve at x, phi: out of the coat at the root (the coat's distance out where each part of the root's foot loop
# lies), then a roomy leather sleeve that stops following the arm's muscles, widening a little to the cuff.
static func _sleeve_raw(side: float, x: float, phi: float) -> Vector3:
	var s := clampf((x - M.ARM_X0) / (M.ARM_JOIN - M.ARM_X0), 0.0, 1.0)
	var f: Array = M._foot(phi)
	var fy := float(f[4].x)
	var fa := float(f[4].y)
	var at_foot := coat_d(fy, fa) - M._root_dip(fy, fa) * 2.5
	var d := lerpf(at_foot, 0.012, smoothstep(0.0, 1.0, s))
	if s >= 1.0:
		d = 0.012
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
	var r1 := r0 + 0.008
	var a := lerpf(r0, r1, clampf((x - x0) / (SLEEVE_END - x0), 0.0, 1.0))
	var m := (M.arm_point(side, x, phi) - c).length() + 0.009
	var r := _smaxf(a, m, 0.006)
	var fold := 0.004 * pow(sin(clampf((x - 0.56) / 0.15, 0.0, 1.0) * PI * 2.5), 2.0) * smoothstep(0.54, 0.58, x) \
			* smoothstep(0.72, 0.68, x) * smoothstep(-0.4, 0.7, sin(phi))
	var stiffp := c + (here - c).normalized() * (r + fold)
	return here.lerp(stiffp, stiff)


# ================================================================ the skirt: on Krampus's four coat panels

# [y, half width, half depth, centre z]: from the waist (inside the coat's body there) flaring to the hem at his shins;
# straighter behind than at the sides (the wings fold down his back).
const SKIRT := [[0.32, 0.36, 0.255, -0.008], [0.45, 0.34, 0.243, -0.007], [0.62, 0.312, 0.226, -0.005], [0.8, 0.285, 0.207, -0.002],
		[0.98, 0.258, 0.186, 0.0], [1.1, 0.24, 0.168, -0.003], [1.2, 0.226, 0.152, -0.004], [1.29, 0.213, 0.137, -0.002],
		[1.37, 0.203, 0.128, 0.004]]


static func _skirt_col(k: int) -> Array:
	var key := "skirt_col_%d" % k
	if not _cache.has(key):
		_cache[key] = SKIRT.map(func(r): return [r[0], r[k]])
	return _cache[key]


# Half the opening down the skirt's front (radians round him): wider toward the hem, so a knee coming forward goes out
# through it rather than hauling the panel up.
static func _gap(y: float) -> float:
	return lerpf(0.07, 0.68, pow(smoothstep(SKIRT_TOP - 0.02, HEM_Y, y), 1.1))


static func _skirt_point(y: float, a: float) -> Vector3:
	var hw := K.curve(_skirt_col(1), y)
	var hd := K.curve(_skirt_col(2), y)
	var zc := K.curve(_skirt_col(3), y)
	var c := cos(a)
	var s := sin(a)
	var p := Vector3(signf(c) * pow(absf(c), 0.85) * hw, y, signf(s) * pow(absf(s), 0.85) * hd + zc)
	# soft folds, deepening toward the hem
	var fold := 1.0 + 0.035 * sin(a * 7.0 + 1.1) * smoothstep(1.25, 0.5, y) + 0.014 * sin(a * 13.0 + 0.4) * smoothstep(1.1, 0.4, y)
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
	var cols := 64
	var nr := 34
	for i in nr + 1:
		var t := float(i) / nr
		var y := lerpf(SKIRT_TOP, HEM_Y - 0.004, t)
		var gp := _gap(y)
		var row := []
		for j in cols + 1:
			var a := PI * 0.5 - gp - (TAU - 2.0 * gp) * float(j) / cols
			row.append(_skirt_point(y, a))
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
	for i in rows.size():
		rows[i].reverse()
		var L: float = (uv2s[i][0] as Vector2).x
		var u: Array = uvs[i]
		u.reverse()
		for j in u.size():
			u[j] = Vector2(L - (u[j] as Vector2).x, (u[j] as Vector2).y)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - 0.02), false, uvs, uv2s)
	# a rolled edge down each front, piped in red
	b.paint(Color(1, 1, 1, 0.7), P_COAT)
	for side: float in [-1.0, 1.0]:
		var pts := []
		for i in 27:
			var y := lerpf(SKIRT_TOP - 0.01, HEM_Y + 0.07, float(i) / 26.0)
			var a := PI * 0.5 - _gap(y) * side
			pts.append(_skirt_point(y, a))
		b.group()
		b.round_tube(pts, Vector3.BACK, 6, func(_t: float) -> float: return 0.0032)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# ================================================================ the trims: belt, buttons, studs, claws

static func _trims_mesh() -> ArrayMesh:
	if _cache.has("trims"):
		return _cache["trims"]
	var b := K.Bag.new()
	b.use(M.rule())
	# ---- the belt round his waist, over the coat and the skirt's top
	b.paint(Color(1, 1, 1, 1), P_LEATHER)
	var srings := []
	for k in 6:
		var t := float(k) / 5.0
		var y := lerpf(BELT_Y.x, BELT_Y.y, t)
		var bulge := 0.003 * sin(t * PI)
		var ring := []
		for j in 64:
			var a := -PI * 0.5 + TAU * j / 64.0
			var p := M.torso_point(y, a, 1.0)
			var nrm := M.torso_normal(y, a, 1.0)
			var sp := _skirt_point(y, a)
			var dsk := Vector2(sp.x, sp.z).length() - Vector2(p.x, p.z).length()
			var d := maxf(coat_d(y, a), dsk) + 0.006 + bulge
			ring.append(p + nrm * d)
		srings.append(ring)
	b.group()
	b.tube(srings, false)
	# its iron buckle: a square frame and a prong
	var bc := M.torso_point(1.358, PI * 0.5, 1.0)
	var bz := maxf(bc.z + coat_d(1.358, PI * 0.5) + 0.014, _skirt_point(1.358, PI * 0.5).z + 0.014)
	bc.z = bz
	b.paint(Color(1, 1, 1, 1), P_IRON)
	var fr := []
	var hw := 0.03
	var hh := 0.028
	for k in 21:
		var t := float(k % 20) / 20.0 * 4.0
		var side_i := int(t)
		var f := t - side_i
		var q: Vector2 = [Vector2(-hw + 2.0 * hw * f, -hh), Vector2(hw, -hh + 2.0 * hh * f), Vector2(hw - 2.0 * hw * f, hh), Vector2(-hw, hh - 2.0 * hh * f)][side_i % 4]
		fr.append(bc + Vector3(q.x, q.y, 0.0))
	b.group()
	b.round_tube(fr, Vector3.BACK, 6, func(_t: float) -> float: return 0.0045, false)
	b.group()
	b.round_tube([bc + Vector3(-hw, 0, 0.002), bc + Vector3(hw * 0.4, 0, 0.004)], Vector3.UP, 6, func(_t: float) -> float: return 0.0028)
	# ---- the waistcoat's pewter buttons, down its front between the belt and the cravat
	for y: float in [1.45, 1.5, 1.55, 1.6]:
		var p := front_pt(y, 0.0, 0.0)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_BUTTON)
		_lathe(b, p, Vector3(0, 0.05, 1).normalized(), Vector3.UP, [[0.0, -0.001], [0.0075, -0.001], [0.0078, 0.002], [0.006, 0.0045], [0.0, 0.0055]], 10)
	# ---- iron studs along the tops of his shoulders
	for side: float in [-1.0, 1.0]:
		for k in 5:
			var x := lerpf(0.2, 0.33, float(k) / 4.0)
			for phi: float in [-0.45, 0.0, 0.45]:
				if k % 2 == 1 and phi != 0.0:
					continue
				var p := _sleeve_pt(side, x, phi)
				var c := M.arm_center(side, x)
				var n := (p - c).normalized()
				b.group()
				b.paint(Color(1, 1, 1, 1), P_IRON)
				var tall := 0.016 if phi == 0.0 else 0.01
				_lathe(b, p - n * 0.002, n, Vector3(side, 0, 0), [[0.0, 0.0], [0.0085, 0.0], [0.0085, 0.003], [0.005, tall * 0.5], [0.0, tall]], 8)
	# ---- claws
	for side: float in [-1.0, 1.0]:
		_claws(b, side)
	_cache["trims"] = b.commit()
	return _cache["trims"]


# ================================================================ trousers and boots

const BOOT_TOP := 0.44


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_TROUSER)
		var rings := []
		for y: float in M.leg_ys(M.LEG_TOP, BOOT_TOP - 0.05):
			var ring := []
			for j in 22:
				ring.append(M.leg_point(side, y, TAU * j / 22.0, 0.007 + 0.004 * smoothstep(0.9, 0.7, y)))
			rings.append(ring)
		b.tube(rings, false)
		# the boot's shaft: a folded top, down to the foot inside the shoe's top
		b.group()
		b.paint(Color(1, 1, 1, 0.5), P_LEATHER)
		var shaft := []
		var ys := [BOOT_TOP + 0.012, BOOT_TOP + 0.01, BOOT_TOP, 0.41, 0.37, 0.32, 0.27, 0.22, 0.17, 0.13, 0.1, 0.075]
		var dd := [0.004, 0.02, 0.022, 0.021, 0.017, 0.015, 0.014, 0.013, 0.012, 0.012, 0.012, 0.011]
		for k in ys.size():
			var ring := []
			var y: float = ys[k]
			for j in 22:
				var a := TAU * j / 22.0
				var yy := y + (0.018 * (0.5 + 0.5 * cos(a)) if k < 4 else 0.0)
				ring.append(M.leg_point(side, yy, a, float(dd[k])))
			shaft.append(ring)
		b.tube(shaft, false)
		_boot_foot(b, side)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# The boot's foot (Winter's): rings round it, the sole a slab under it (red-edged) with a raised heel.
const SHOE_Z0 := -0.13
const SHOE_Z1 := 0.228
const SHOE_W := [[0.0, 0.036], [0.2, 0.04], [0.45, 0.048], [0.62, 0.051], [0.78, 0.047], [0.9, 0.038], [1.0, 0.024]]
const SHOE_TOP := [[0.0, 0.11], [0.1, 0.12], [0.28, 0.122], [0.42, 0.11], [0.58, 0.082], [0.74, 0.064], [0.88, 0.055], [1.0, 0.042]]
const SOLE_TOP := [[0.0, 0.034], [0.22, 0.034], [0.3, 0.024], [0.45, 0.019], [0.6, 0.016], [1.0, 0.015]]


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
		var sw := K.curve(SHOE_W, t) * re + 0.0036 * lerpf(0.3, 1.0, re)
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
	b.paint(Color(1, 1, 1, 0.5), P_LEATHER)
	b.tube(rings, true)
	b.group()
	b.paint(Color(1, 1, 1, 0.3), P_LEATHER)
	b.tube(srings, true)


# ================================================================ his wings: ragged black crow's feathers

const WING_ROOT := Vector3(0.09, 1.72, -0.205)
const WING_SCALE := 1.22
const G_ELBOW := Vector2(0.2, 0.32)
const G_WRIST := Vector2(0.44, 0.68)
const G_HAND := Vector2(0.68, 0.64)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	n.set_meta("fold", {"back": 0.08})   # (shut, wing_fold.gd: clear of his tail's root)
	var mat := K.material("plague_doctor_wing", WING_SHADER.replace("$NOISE", PL.NOISE).replace("$CONSTS", PL.consts()))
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


# One feather: UV = (across -1..1, along 0..1), UV2 = (seed, length), COLOR.r its place along the wing, part = kind
# (0 primary, 1 secondary, 2 covert, 3 the leading edge's small feathers).
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0, em := 0.0) -> void:
	b.group()
	var perp := Vector2(-dir.y, dir.x)
	var idx := []
	for u: float in us:
		var w: float
		if shape == 0:
			w = hw * (0.5 + 0.5 * smoothstep(0.0, 0.16, u)) * (1.0 - 0.4 * em * smoothstep(0.4, 0.7, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.66, 0.0) / 0.34, 2.0)))
		elif shape == 1:
			w = hw * (0.55 + 0.45 * smoothstep(0.0, 0.14, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.76, 0.0) / 0.24, 2.0)))
		else:
			w = hw * (0.62 + 0.38 * smoothstep(0.0, 0.3, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.5, 0.0) / 0.5, 2.0)))
		var c := root + dir * len * u - perp * len * curve * u * u
		var row := []
		for v: float in vs:
			var q: Vector2 = c + perp * w * v * (outer if v > 0.0 else 1.0)
			var zz := z - cup * len * (1.0 - v * v) + drop * pow(u, 1.5)
			b.paint(Color(pos, 0, 0, 1.0), kind)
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
	var rng := RandomNumberGenerator.new()
	rng.seed = 6061
	# ---- primaries: nine, from the hand, splayed into a crow's fingers, uneven (two short, broken off)
	for i in 9:
		var s := float(i) / 8.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.4, -0.5, pow(s, 0.9))
		var len := (lerpf(0.52, 0.86, s) - 0.08 * pow(s, 5.0)) * rng.randf_range(0.9, 1.04)
		if i == 3 or i == 6:
			len *= 0.8
		var z := (0.001 + 0.008 * s) * _thick(t)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.04, 0.5, z, 0, 0.0, K.hash1(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, 0.045 * len * _thick(t), 0.035, smoothstep(0.45, 1.0, s))
	# ---- secondaries and tertials: a couple missing, the rest a little uneven
	for i in 21:
		if i == 5 or i == 13:
			continue
		var f := float(i) / 20.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t) + rng.randf_range(-0.04, 0.04)
		var len := (lerpf(0.5, 0.45, smoothstep(0.0, 0.6, f)) + 0.05 * smoothstep(0.75, 1.0, f)) * rng.randf_range(0.88, 1.04)
		var out := smoothstep(0.06, 0.3, root.x)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t)
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.05, 0.78, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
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
				var a := _dir_a(t) + (0.12 if r[0] == "marginal" else 0.0) + rng.randf_range(-0.06, 0.06)
				var len: float = float(r[2]) * lerpf(1.0, 0.8, smoothstep(T_WRIST, 1.0, t)) * rng.randf_range(0.9, 1.1)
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
				b.paint(Color(t, 0, 0, smoothstep(0.35, -0.35, sin(ph))), 3.0)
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


# A crow's black feathers: a blue-violet sheen where the light glances off them, a dark quill, fine barbs; the flight
# feathers ragged: frayed and split toward their ends, notches bitten out of their vanes; their undersides a dull
# soot-brown with a hint of the coat's red.
const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
$CONSTS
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
$NOISE
void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	float av = abs(v);
	vec3 nv = normalize(NORMAL);
	float facing = clamp(dot(nv, VIEW), 0.0, 1.0);
	if (kind < 1.5) {
		// ragged: the vane frayed and split toward its end, notches bitten out of it
		float side_k = v > 0.0 ? 0.0 : 13.0;
		float fr = n2(vec2(u * len * 60.0, seed * 50.0 + side_k));
		float bite = smoothstep(0.55, 0.75, fr) * smoothstep(0.3, 0.9, u);
		float lim = 1.0 - 0.6 * bite - 0.35 * smoothstep(0.8, 1.0, u) * n2(vec2(seed * 40.0, av * 6.0));
		if (av > lim) {
			discard;
		}
		float split = abs(fract(u * len * 28.0 + seed * 5.0) - 0.5);
		if (av > 0.35 && split < 0.05 * step(0.45, fract(seed * 7.13)) * smoothstep(0.45, 0.9, u)) {
			discard;
		}
	}
	vec3 col = C_FEATHER;
	float ph = (u * len - av * 0.025) * 650.0;
	float barbs = 0.5 + 0.5 * sin(ph + seed * 40.0);
	barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
	col *= 0.85 + 0.3 * barbs;
	col *= 0.9 + 0.2 * fract(seed * 29.0);
	if (!FRONT_FACING) {
		col = mix(col * 1.6, C_LINING_DARK * 0.5, 0.25);
	}
	// the quill: a fine dark-grey line
	float rw = mix(0.035, 0.01, u);
	float rl = (1.0 - smoothstep(rw, rw + 2.0 * fwidth(v), av)) * (1.0 - smoothstep(0.75, 0.95, u)) * step(kind, 2.5);
	col = mix(col, vec3(0.2, 0.19, 0.21), rl * 0.6);
	// a crow's sheen: blue to violet as the light glances off
	float gl = pow(1.0 - facing, 1.6);
	vec3 ir = mix(C_SHEEN, vec3(0.26, 0.22, 0.4), 0.3 + 0.3 * sin(gl * 5.0 + u * 2.5 + seed * 4.0));
	col += ir * 0.13 * gl;
	ALBEDO = L(clamp(col, 0.0, 1.0));
	ROUGHNESS = 0.5;
	SPECULAR = 0.32;
	BACKLIGHT = vec3(0.02, 0.01, 0.01);
	RIM = 0.15;
	RIM_TINT = 0.7;
}
"""
