# The demons' STARTER body (Dec 8 night; Ted: "new players start with 2 out of 4 basic skins, for each team, that have
# fairly interchangeable pieces ... the taller, better graphics ... not necessarily as amazing quality"). ONE unisex body
# for the four demon starter sets (demon_scamp.gd, demon_brawler.gd, demon_cultist.gd, demon_trickster.gd: TALL_FIGURE
# "demon_starter"), so every head fits every upper and every lower: a wiry, impish, horned figure, neither clearly a man
# nor a woman (the horns are the crown slot: the team's horns fit its hull), big pointed ears, big bright eyes, clawed
# hands and feet, a slim tail with a spade tip on the body itself (in every lower; it swishes in the shader).
#
# HOW IT IS MADE: the tall men's figure (tall_figure_m.gd, M: its torso, arm roots, legs and weight rule, so every joint
# bends as theirs do) moved through one smooth field (`bulk`, the Imp Bandleader's / gargoyle's way: the weights stay the
# figure's): a narrower, flatter chest, a nipped waist, hips between a man's and a woman's, slim contoured arms and legs,
# a slender neck. The head is its own (`head_r`: a skull with real structure, see there).
#
# THE SEAMS every piece keeps (so any piece goes with any other):
#   head   the head, ears, eyes, the neck (its own shadowless mesh, slipping into the torso's sheath) and what the set puts
#          on the head (hair, a hood, a mask). Nothing of a head piece below NECKLINE_Y except a hood's cowl, which
#          stays COWL_CLEAR outside the torso.
#   upper  the torso (crotch to the neck's sheath), the arms and the clawed hands, painted by the set's shader (`outfit`):
#          garments painted on it or lying on it within UPPER_MAX_D of the skin between WAIST_LO and WAIST_HI, so any
#          lower's waistband (WAIST_LO..WAIST_HI, at least WAIST_D out) covers its foot. Its wings.
#   lower  a shell over the hips (the lower's own, HIP_D out), the legs, the feet, the tail; its waistband covers
#          WAIST_LO..WAIST_HI at WAIST_D or more.
# One shader paints every piece; each set has its own material (its colours and `outfit`), all sharing the skin colours
# of whatever head is worn (Characters gives every piece the head's skin).
# Model space at rest (tall_kit.gd: KayKit units, +Z the front, +X its left), skinned by the Bag. Colours as seen, made
# linear once in the shader; lattice noise from an integer hash.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const MF = preload("res://scripts/tall/man_face.gd")
const AH = preload("res://scripts/tall/starter/angel_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")

# ---------------- the seams ----------------
const NECKLINE_Y := 1.84
const COWL_CLEAR := 0.02
const WAIST_LO := 1.2
const WAIST_HI := 1.285
const WAIST_D := 0.014
const UPPER_MAX_D := 0.008
const HIP_D := 0.0045

# ---------------- part ids (CUSTOM0.w) ----------------
const P_SKIN := 0.0       # COLOR.a: 1 the torso and arms (the upper's paint), 0.75 the hands, 0.5 legs and feet, 0.25 the neck
const P_FACE := 1.0
const P_EYE := 2.0
const P_EAR := 3.0        # COLOR.r: how far into the ear's bowl
const P_CLAW := 4.0
const P_TOOTH := 5.0
const P_HAIR := 6.0       # UV2.x along the strands, UV2.y across
const P_CLOTH := 7.0      # COLOR.rgb its colour; COLOR.a 1 wool, 0.75 burlap, 0.5 stripes along UV.x, 0.25 patchwork
const P_LEATHER := 8.0    # COLOR.rgb; COLOR.a 0.5 stitched near UV.y 0 and 1
const P_METAL := 9.0      # COLOR.rgb the metal's colour
const P_BONE := 10.0
const P_ROPE := 11.0      # twisted along UV.y
const P_BANDAGE := 12.0   # COLOR.rgb the cloth; wraps drawn by UV2 (along, round)
const P_TAIL := 13.0
const P_FLAME := 14.0     # UV.y up the flame
const P_GLASS := 15.0     # the lantern's warm panes
const P_MASK := 16.0      # the trickster's half mask (patch_a his left, patch_b his right, trim at its edges by UV.y)

# The skin colours every set shares the shape of (a set's PALETTE gives its own "skin"; the rest derive from it).
const DEFAULT_SKIN := "#c4452f"

static var _cache := {}


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


# An integer hash of a lattice point, 0..1 (never the sin hash).
static func ihash(x: int, y: int, seed := 0) -> float:
	var h := (x * 374761393 + y * 668265263 + seed * 2246822519) & 0xffffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
	h = h ^ (h >> 16)
	return float(h & 0xffffff) / 16777215.0


# Smooth value noise on the integer hash, 0..1.
static func vnoise(x: float, y: float, seed := 0) -> float:
	var ix := floori(x)
	var iy := floori(y)
	var fx := x - ix
	var fy := y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	return lerpf(lerpf(ihash(ix, iy, seed), ihash(ix + 1, iy, seed), fx), lerpf(ihash(ix, iy + 1, seed), ihash(ix + 1, iy + 1, seed), fx), fy)


# ======================================================================== the build (bulk)
# Wiry and unisex: the chest narrower and flatter than M's, the waist nipped, the hips a little fuller than his (between
# a man's and a woman's), slim arms and legs that still have their muscles' contours, a slender neck.
const NECK_K := 0.78
const BONES := 0.75     # how strong his collarbones are (M.use_bones): his skin shines, so a little softer than the others'
const ARM_F := [[0.17, 1.0], [0.26, 0.93], [0.35, 0.86], [0.5, 0.85], [0.63, 0.84], [0.75, 0.88], [0.88, 0.87], [0.95, 0.9],
		[1.2, 0.9]]
const LEG_F := [[0.0, 0.9], [0.2, 0.86], [0.45, 0.86], [0.62, 0.84], [0.85, 0.9], [1.0, 0.95], [1.12, 0.98], [1.25, 0.98]]

static var _zct := PackedFloat32Array()


static func tab(t: Array, x: float) -> float:
	if x <= float(t[0][0]):
		return t[0][1]
	for i in t.size() - 1:
		var x1: float = t[i + 1][0]
		if x <= x1:
			var x0: float = t[i][0]
			var k := (x - x0) / (x1 - x0)
			k = k * k * (3.0 - 2.0 * k)
			return lerpf(t[i][1], t[i + 1][1], k)
	return t[t.size() - 1][1]


# The trunk's middle (front to back) at height y, the neck's above.
static func zc(y: float) -> float:
	if _zct.is_empty():
		_zct.resize(121)
		for i in 121:
			var yy := clampf(0.9 + 0.01 * i, M.CROTCH_Y + 0.005, M.TOP_Y - 0.005)
			_zct[i] = 0.5 * (M.torso_point(yy, PI * 0.5).z + M.torso_point(yy, -PI * 0.5).z)
	var f := clampf((y - 0.9) / 0.01, 0.0, 119.999)
	var i := int(f)
	var z := lerpf(_zct[i], _zct[i + 1], f - i)
	return lerpf(z, M.neck_zc(clampf(y, 1.84, 2.06)), smoothstep(1.86, 1.95, y))


static func _torso_f(p: Vector3) -> Vector3:
	var y := p.y
	var c := zc(y)
	var dz := p.z - c
	# across: the chest in, the waist nipped, the hips about as they were
	var sx := 0.92 - 0.06 * g(y - 1.4, 0.11) + 0.03 * g(y - 1.1, 0.08) - 0.015 * g(y - 1.66, 0.1)
	# front to back: a flatter chest (wiry), a flat tummy; the seat kept
	var sz := (0.9 - 0.04 * g(y - 1.65, 0.1) - 0.04 * g(y - 1.35, 0.1)) if dz > 0.0 else (0.93 + 0.05 * g(y - 1.08, 0.08))
	var nk := smoothstep(1.86, 1.95, y)
	sx = lerpf(sx, NECK_K, nk)
	sz = lerpf(sz, NECK_K, nk)
	return Vector3(p.x * sx, y, c + dz * sz)


static func _arm_f(p: Vector3, side: float) -> Vector3:
	var ax := absf(p.x)
	var c := M.arm_center(side, clampf(ax, M.ARM_X0, 1.12))
	var d := p - c
	d.x = 0.0
	var q := c + d * tab(ARM_F, ax)
	q.x = p.x
	return q


static func _leg_f(p: Vector3) -> Vector3:
	var side := 1.0 if p.x >= 0.0 else -1.0
	var c := M.leg_center(side, clampf(p.y, M.LEG_BOT, M.LEG_TOP))
	var k := tab(LEG_F, p.y)
	var d := Vector2(p.x - c.x, p.z - c.z)
	var ln := maxf(d.length(), 1e-5)
	var fwd := d.y / ln
	var outw := d.x * side / ln
	var y := p.y
	# (slim, but shaped: the thigh's front and outside, a hamstring, a calf behind the shin)
	var kk := k * (1.0 + 0.07 * g(y - 0.92, 0.13) * maxf(fwd, 0.0) + 0.05 * g(y - 0.97, 0.12) * maxf(outw, 0.0)
			+ 0.04 * g(y - 0.85, 0.1) * maxf(-fwd, 0.0) + 0.08 * g(y - 0.44, 0.09) * maxf(-fwd, 0.0))
	return Vector3(c.x + d.x * kk, p.y, c.z + d.y * kk)


# A point of the figure (rest, model space) moved to where it is on this body.
static func bulk(p: Vector3) -> Vector3:
	var ax := absf(p.x)
	var q := _torso_f(p)
	if p.y > 1.45:
		var wa := smoothstep(0.17, 0.32, ax) * lerpf(smoothstep(1.6, 1.72, p.y), 1.0, smoothstep(0.3, 0.42, ax))
		if wa > 0.0:
			q = q.lerp(_arm_f(p, 1.0 if p.x >= 0.0 else -1.0), wa)
	var wl := smoothstep(1.08, 0.94, p.y)
	if wl > 0.0:
		q = q.lerp(_leg_f(p), wl)
	return q


# The bag's mesh with its points [from, to) moved through bulk (all by default), skinned where the figure put them,
# its normals from the moved shape.
static func bulked(b, from := 0, to := -1) -> ArrayMesh:
	var n: int = b.v.size() if to < 0 else to
	var m0: ArrayMesh = b.commit()
	for i in range(from, n):
		b.v[i] = bulk(b.v[i])
	var a0 := m0.surface_get_arrays(0)
	var a1 := (b.commit() as ArrayMesh).surface_get_arrays(0)
	a1[Mesh.ARRAY_BONES] = a0[Mesh.ARRAY_BONES]
	a1[Mesh.ARRAY_WEIGHTS] = a0[Mesh.ARRAY_WEIGHTS]
	if b.has_meta("bones"):
		_bone_normals(b, a1)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a1, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# ---- points on the body (bulked), for things built straight onto it

# The collarbones' own normals (torso_arms): the ones made from the faces step from ring to ring there, the hollows being
# much finer than the columns are wide.
static func _bone_normals(b, arr: Array) -> void:
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var was := M._bones
	M._bones = BONES     # (the columns lie as they did when it was built: M._ring_a)
	for e: Array in b.get_meta("f_true"):
		if e[0] != "t":
			continue
		for i in e[2].size():
			var y: float = e[2][i]
			var w := smoothstep(1.79, 1.82, y) * smoothstep(1.935, 1.91, y)
			if w <= 0.0:
				continue
			for j in int(e[3]):
				var a: float = M._ring_a(j, e[3], y, e.size() > 5 and e[5])
				if sin(a) > 0.0:
					var k: int = e[1] + i * int(e[3]) + j
					nrm[k] = nrm[k].lerp(_bare_n(y, a), w * smoothstep(0.0, 0.25, sin(a))).normalized()
	M._bones = was
	arr[Mesh.ARRAY_NORMAL] = nrm


# (as M.bare_normal, on the bulked body)
static func _bare_n(y: float, a: float) -> Vector3:
	var n := tn(y, a)
	M._smooth = true
	var n0 := tn(y, a)
	var w := smoothstep(1.815, 1.845, y) * smoothstep(1.932, 1.914, y) * smoothstep(0.155, 0.11, absf(tp(y, a).x)) * smoothstep(0.0, 0.3, sin(a))
	if w > 0.02:
		var avg := Vector3.ZERO
		for k in range(-3, 4):
			avg += tn(y + k * 0.008, a) * M.g(k, 2.2)
		n = (n0.lerp(avg.normalized(), w).normalized() + n - n0).normalized()
	M._smooth = false
	return n


# A point of the torso (y, a: M's angle, 0 its left, PI/2 its front), `d` out along its normal.
# (his collarbones are always on: his chest is bare. What lies on him goes over them without their hollows, as M's.)
static func tp(y: float, a: float, d := 0.0) -> Vector3:
	var was := M._bones
	M._bones = BONES
	var p := bulk(M.torso_point(y, a, 0.0, d != 0.0))
	if d != 0.0:
		p += _tp_n(y, a, true) * d
	M._bones = was
	return p


# The torso's outward normal there (the skin's, or what lies on it).
static func _tp_n(y: float, a: float, over: bool) -> Vector3:
	var was := M._bones
	M._bones = BONES
	var e := 0.003
	var pa := bulk(M.torso_point(y, a + e, 0.0, over)) - bulk(M.torso_point(y, a - e, 0.0, over))
	var py := bulk(M.torso_point(minf(y + e, M.TOP_Y), a, 0.0, over)) - bulk(M.torso_point(maxf(y - e, M.CROTCH_Y), a, 0.0, over))
	var p := bulk(M.torso_point(y, a, 0.0, over))
	M._bones = was
	var n := pa.cross(py).normalized()
	return -n if n.dot(Vector3(p.x, 0.0, p.z - zc(y))) < 0.0 else n


# A point of an arm: x out, phi round from its top toward the front, `d` out.
static func ap(side: float, x: float, phi: float, d := 0.0) -> Vector3:
	var p := bulk(M.arm_point(side, x, phi, 0.0))
	if d == 0.0:
		return p
	var c := bulk(M.arm_center(side, maxf(x, M.ARM_JOIN)))
	var e := 0.003
	var pp := bulk(M.arm_point(side, x, phi + e, 0.0)) - bulk(M.arm_point(side, x, phi - e, 0.0))
	var px := bulk(M.arm_point(side, x + e, phi, 0.0)) - bulk(M.arm_point(side, x - e, phi, 0.0))
	var n := pp.cross(px).normalized()
	var o := p - c
	o.x = 0.0 if x >= M.ARM_JOIN else o.x
	if n.dot(o) < 0.0:
		n = -n
	return p + n * d


# A point of a leg, `a` round from the front toward its outside, `d` out (level).
static func lp(side: float, y: float, a: float, d := 0.0) -> Vector3:
	var p := bulk(M.leg_point(side, y, a, 0.0))
	if d == 0.0:
		return p
	var c := bulk(M.leg_center(side, y))
	var o := p - c
	o.y = 0.0
	return p + o.normalized() * d


# The leg's radius (bulked, its fullest way round) at y, and its centre.
static func leg_c(side: float, y: float) -> Vector3:
	return bulk(M.leg_center(side, clampf(y, M.LEG_BOT, M.LEG_TOP)))


# ======================================================================== the head
const HEAD_C := Vector3(0.0, 2.078, 0.02)
const HEAD_R := Vector3(0.113, 0.152, 0.146)
const KS := 0.93                           # MF's face at this size (see head_r)
const UNDER_Y := -0.11                     # the skin's lowest rows, inside the neck
const EYE := Vector2(MF.EYE.x * KS, MF.EYE.y * KS)   # an eye's middle (x out from the nose, y up) from HEAD_C
const EYE_R := 0.0215
const NOSE_Y := MF.NOSE_Y * KS
const MOUTH_Y := MF.MOUTH_Y * KS
const MOUTH_W := 0.025
const CHIN_Y := MF.CHIN_Y * KS
const BROW_Y := MF.BROW_Y * KS             # the brow ridge's line over the eyes
const FACE := {"lips": 0.6}
const EAR_ROOT := Vector3(0.104, -0.008, -0.014)


# The skull and face the way `d` points (from HEAD_C): since v0.15 (Dec 17; the owner-only set's note: every male
# humanoid gets Sysop Seraph's face and head shape, the starters too, nothing made more attractive) man_face.gd's (MF)
# skull and face, the one every man's head is on, at KS (the starter figure is a touch smaller). Before, a face of its
# own (an ellipsoid skull with the features pushed onto it). The lowest rows stop inside the neck (MF's surface runs
# on down a neck of its own). The ears, eyes, horns and each set's hair fit to this as they did to the old face.
static func head_r(d: Vector3) -> Vector3:
	var y := HEAD_C.y - 0.09
	var nc := bulk(Vector3(0.0, y, M.neck_zc(y)))
	return AH.mf_fit(MF.surface(d, FACE) * KS, d, HEAD_C, nc.z, bulk(Vector3(K.curve(M.NECK, y), y, M.neck_zc(y))).x - nc.x)


# The mouth's line: a closed sly smile, its left corner (+x) curling up higher.
static func smirk_y(x: float) -> float:
	var m := clampf(x / MOUTH_W, -1.3, 1.3)
	return MOUTH_Y + 0.0032 * m * m + 0.0022 * m * smoothstep(0.0, 1.0, m)


# The head's surface at face position (x, y) from HEAD_C (marched to it).
static func surface_at(x: float, y: float) -> Vector3:
	var d := Vector3(x / HEAD_R.x, y / HEAD_R.y, 0.0)
	d.z = sqrt(maxf(0.04, 1.0 - d.x * d.x - d.y * d.y))
	d = d.normalized()
	for i in 10:
		var p := head_r(d)
		d = (d + Vector3((x - p.x) / HEAD_R.x, (y - p.y) / HEAD_R.y, 0.0)).normalized()
	return HEAD_C + head_r(d)


static func eye_center(s: float) -> Vector3:
	var rim := surface_at(EYE.x * s, EYE.y)
	return Vector3(EYE.x * s, HEAD_C.y + EYE.y, rim.z - EYE_R + 0.0105)


# n + 1 values from lo to hi, spaced 1 / dens(value) apart.
static func spread(n: int, lo: float, hi: float, dens: Callable) -> Array:
	var steps := 800
	var cum := [0.0]
	for k in steps:
		cum.append(float(cum[k]) + float(dens.call(lerpf(lo, hi, (k + 0.5) / steps))))
	var total: float = cum[steps]
	var out := []
	var kk := 0
	for i in n + 1:
		var want := total * i / n
		while kk < steps - 1 and float(cum[kk + 1]) < want:
			kk += 1
		var f := clampf((want - float(cum[kk])) / maxf(float(cum[kk + 1]) - float(cum[kk]), 1e-9), 0.0, 1.0)
		out.append(lerpf(lo, hi, (kk + f) / steps))
	return out


# A grid of rows with ONE winding for all of it, chosen by a vote of its quads against out(p).
static func grid_fixed(b, rows: Array, out: Callable, wrap := true) -> void:
	var n: int = rows[0].size()
	var base: int = b.v.size()
	for i in rows.size():
		for j in n:
			b.add(rows[i][j], Vector2(float(j) / maxf(n - 1, 1), float(i) / maxf(rows.size() - 1, 1)))
	var cols := n if wrap else n - 1
	var vote := 0.0
	for i in rows.size() - 1:
		for j in cols:
			var j2 := (j + 1) % n
			var a: Vector3 = rows[i][j]
			var bb: Vector3 = rows[i][j2]
			var c: Vector3 = rows[i + 1][j2]
			var o: Vector3 = out.call((a + bb + c) / 3.0)
			vote += signf((bb - a).cross(c - a).dot(o)) * (bb - a).cross(c - a).length()
	for i in rows.size() - 1:
		for j in cols:
			var j2 := (j + 1) % n
			var a := base + i * n + j
			var bb := base + i * n + j2
			var c := base + (i + 1) * n + j2
			var d := base + (i + 1) * n + j
			if vote > 0.0:
				b.idx.append_array([a, c, bb, a, d, c])
			else:
				b.idx.append_array([a, bb, c, a, c, d])


static func blob_fixed(b, c: Vector3, lat: int, lon: int, surf: Callable) -> void:
	var rows := []
	for i in lat + 1:
		var th := PI * float(i) / lat
		var row := []
		for j in lon:
			var ph := TAU * float(j) / lon
			row.append(c + surf.call(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))))
		rows.append(row)
	grid_fixed(b, rows, func(p: Vector3) -> Vector3: return p - c, true)


# A grid (rows x cols, not wrapped) wound to face out(p), its UVs from uvf(row, col).
static func sheet(b, rows: Array, out: Callable, uvf: Callable) -> void:
	var base: int = b.v.size()
	grid_fixed(b, rows, out, false)
	var nc: int = rows[0].size()
	for i in rows.size():
		for j in nc:
			b.uv[base + i * nc + j] = uvf.call(i, j)


# The face, skull, ears (if `ears`), eyes and a little fang, on the head bone. Returns the head's points (for hulls).
static func head(b, ears := true) -> void:
	b.use(K.HEAD)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_FACE)
	var ths := spread(52, 0.0, PI, func(th: float) -> float:
		return 1.0 + 1.6 * exp(-pow((th - 1.52) / 0.22, 2.0)) + 1.3 * exp(-pow((th - 1.95) / 0.2, 2.0)) \
				+ 0.6 * smoothstep(1.0, 1.3, th) * smoothstep(2.4, 2.1, th) - 0.4 * smoothstep(0.9, 0.4, th))
	var phs := spread(60, -PI, PI, func(ph: float) -> float: return 1.0 + 2.4 * exp(-pow(ph / 0.9, 2.0)))
	var rows := []
	for th: float in ths:
		var row := []
		for j in 60:
			var ph: float = phs[j]
			row.append(HEAD_C + head_r(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))))
		rows.append(row)
	grid_fixed(b, rows, func(p: Vector3) -> Vector3: return p - HEAD_C, true)
	for s: float in [-1.0, 1.0]:
		if ears:
			b.group()
			ear(b, s)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_EYE)
		blob_fixed(b, eye_center(s), 10, 16, func(d: Vector3) -> Vector3: return d * EYE_R)
	# a little fang over the lower lip at the smile's high corner
	var fx := 0.0118
	var top := surface_at(fx, smirk_y(fx) + 0.001)
	var c := Vector3(top.x, top.y - 0.0032, top.z - 0.0006)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_TOOTH)
	blob_fixed(b, c, 5, 8, func(d: Vector3) -> Vector3:
		var t := clampf(-d.y * 0.5 + 0.5, 0.0, 1.0)
		var w := lerpf(1.0, 0.25, smoothstep(0.2, 1.0, t))
		return Vector3(d.x * 0.0028 * w, d.y * 0.0042, d.z * 0.0022 * w))


# The frame of an ear: [root, along, across (up the ear's width), its front normal].
static func ear_frame(s: float) -> Array:
	var root := HEAD_C + EAR_ROOT * Vector3(s, 1, 1)
	var along := Vector3(0.86 * s, 0.34, -0.38).normalized()
	var fn := Vector3(0.3 * s, 0.05, 1.0)
	fn = (fn - along * fn.dot(along)).normalized()
	var across := along.cross(fn).normalized()
	if across.y < 0.0:
		across = -across
	return [root, along, across, fn]


# A long pointed ear swept out and back, cupped forward (bent like a gutter so its faces never cross), its rim rolled,
# the tip a touch curled up; its root sunk into the side of the head. COLOR.r: the bowl (the shader's deeper red).
const EAR_L := 0.135
const EAR_W := 0.046
static func ear(b, s: float) -> void:
	var fr := ear_frame(s)
	var c: Vector3 = fr[0]
	var along: Vector3 = fr[1]
	var across: Vector3 = fr[2]
	var fn: Vector3 = fr[3]
	var lat := 14
	var lon := 14
	var base: int = b.v.size()
	b.paint(Color(0, 0, 0, 1), P_EAR)
	blob_fixed(b, c, lat, lon, func(d: Vector3) -> Vector3:
		var t := (d.y + 1.0) * 0.5
		var v := d.z
		var w := d.x
		var prof := pow(sin(PI * clampf(0.1 + 0.9 * t, 0.0, 1.0)), 0.7) * (1.0 - 0.38 * t)
		var vv := v * EAR_W * prof * (1.1 if v > 0.0 else 0.85)
		var gutter := -0.011 * prof * (1.0 - v * v) * smoothstep(0.0, 0.3, t)
		var rim := 0.0025 * prof * smoothstep(0.6, 0.95, absf(v)) * maxf(w, 0.0)
		var curl := 0.018 * t * t * t
		return along * (t * EAR_L - 0.012) + across * (vv + curl) + fn * (0.0075 * prof * w + gutter + rim - 0.006 * t * t))
	for k in (lat + 1) * lon:
		var i := k / lon
		var j := k % lon
		var th := PI * float(i) / lat
		var ph := TAU * float(j) / lon
		var dx := sin(th) * sin(ph)
		var dz := sin(th) * cos(ph)
		var t := float(i) / lat
		var inner := smoothstep(0.0, 0.5, dx) * smoothstep(0.85, 0.45, absf(dz)) * smoothstep(0.1, 0.25, t) * smoothstep(0.98, 0.8, t)
		b.col[base + k] = Color(inner, 0, 0, 1)


# The neck: the figure's, slender, from inside the torso's sheath up inside the head. Its own mesh, shadowless (the
# jaw's shade painted): the jaw's shadow on a neck dithered into a grey grid.
static func neck_mesh() -> ArrayMesh:
	if _cache.has("neck"):
		return _cache["neck"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.25), P_SKIN)
	var rings := []
	var ys := []
	for i in 4:
		ys.append(1.84 + 0.015 * i)
	for i in 11:
		ys.append(1.9 + 0.006 * i)
	for i in 6:
		ys.append(1.966 + 0.0185 * i)
	for y: float in ys:
		var ring := []
		for j in 24:
			var a := TAU * j / 24.0
			var r := K.curve(M.NECK, minf(y, 2.04)) - 0.013 * smoothstep(1.903, 1.868, y)   # (well inside the chest: a bend showed it in the notch)
			ring.append(Vector3(cos(a) * r, y, sin(a) * r * 1.05 + M.neck_zc(y)))
		rings.append(ring)
	b.tube(rings, false)
	_cache["neck"] = bulked(b)
	return _cache["neck"]


# Points of a head mesh (model space) turned into a hull for the crown (head-bone space, above y_min).
static func hull_of(meshes: Array, y_min := 2.0, max_x := 0.14) -> PackedVector3Array:
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for m in meshes:
		for p: Vector3 in (m as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y > y_min and absf(p.x) < max_x:
				out.append(to_bone * p)
	return out


# ---- hair: one smooth shell over the skull (the strands and sheen are the shader's)

# The shell's height off the skull the way `d` points, given the hairline height at that angle round the head (from
# HEAD_C) and a volume. Rows from the hairline (tucked into the skin, then a rolled edge: its thickness shows) up to the
# crown. `line(ph)` -> the hairline's height (ph 0 the front, + his left); `vol(d)` -> how far out.
static func hair_shell(b, line: Callable, vol: Callable, lat := 20, lon := 72, edge := 0.006) -> void:
	var rows := []
	var u2 := []
	for i in lat + 3:
		rows.append([])
		u2.append([])
	for j in lon:
		var ph := TAU * j / lon - PI
		var dir := Vector3(sin(ph), 0, cos(ph))
		var yl: float = line.call(ph)
		var lo := -PI * 0.5
		var hi := PI * 0.5
		for k in 26:
			var mid := (lo + hi) * 0.5
			if head_r(dir * cos(mid) + Vector3.UP * sin(mid)).y < yl:
				lo = mid
			else:
				hi = mid
		var e0 := (lo + hi) * 0.5
		var d0 := dir * cos(e0) + Vector3.UP * sin(e0)
		var s0 := head_r(d0)
		var v0: float = vol.call(d0)
		# the tuck, the edge's underside, then the shell
		rows[0].append(HEAD_C + s0 - d0 * 0.004)
		rows[1].append(HEAD_C + s0 + d0 * (0.0015 + edge * 0.15) + Vector3(0, -edge * 0.1, 0))
		u2[0].append(Vector2(0.0, float(j) / lon))
		u2[1].append(Vector2(0.0, float(j) / lon))
		for i in lat + 1:
			var v := float(i) / lat
			var e := lerpf(e0, PI * 0.5, pow(v, 0.9))
			var d := dir * cos(e) + Vector3.UP * sin(e)
			var vv: float = vol.call(d)
			# (the edge row lifts its full volume at once: the rim's thickness)
			rows[i + 2].append(HEAD_C + head_r(d) + d * (0.002 + (vv - 0.002) * smoothstep(0.0, 0.3, v) * (0.35 + 0.65 * smoothstep(0.0, 0.12, v))))
			u2[i + 2].append(Vector2(v, float(j) / lon))
	var base: int = b.v.size()
	grid_fixed(b, rows, func(p: Vector3) -> Vector3: return p - HEAD_C, true)
	var n := lon
	for i in rows.size():
		for j in n:
			b.uv2[base + i * n + j] = u2[i][j]


# ======================================================================== the upper: torso, arms, hands
static func torso_arms(b) -> void:
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SKIN)
	M.use_bones(BONES)
	b.set_meta("bones", true)
	M.torso(b, 48, 0.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		M.arm_tube(b, side, M.ARM_X0, 0.985, 0.0, 22, false)
	M.use_bones(0.0)


# A clawed hand (M's, slimmer; built in M's space and bulked with the rest), palm down, the fingers a little curled,
# a dark hooked claw on each.
static func hand(b, side: float) -> void:
	b.use(M.rule())
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var rings := []
	for i in 8:
		var t := float(i) / 7.0
		var x := lerpf(0.972, 1.084, t)
		var hw := lerpf(0.037, 0.041, smoothstep(0.0, 0.45, t)) - 0.003 * smoothstep(0.85, 1.0, t)
		var hh := lerpf(0.026, 0.015, smoothstep(0.0, 0.7, t))
		var knuck := 0.0022 * g(t - 0.86, 0.1)
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			var up := sin(a)
			ring.append(Vector3(x * side, M.ARM_Y + up * (hh + (knuck if up > 0.0 else 0.0)) - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 0.75), P_SKIN)
	b.tube(rings, false)
	for f in 4:
		var z := z0 + lerpf(0.027, -0.026, f / 3.0)
		var len: float = [0.086, 0.096, 0.091, 0.072][f]
		var x0 := 1.074
		var pts := [Vector3(x0 * side, M.ARM_Y - 0.001, z), Vector3((x0 + len * 0.42) * side, M.ARM_Y - 0.005, z),
				Vector3((x0 + len * 0.75) * side, M.ARM_Y - 0.014, z), Vector3((x0 + len) * side, M.ARM_Y - 0.028, z)]
		_finger(b, pts, 0.0088 if f < 3 else 0.0078)
	_finger(b, [Vector3(0.985 * side, M.ARM_Y - 0.006, z0 + 0.03), Vector3(1.03 * side, M.ARM_Y - 0.013, z0 + 0.054),
			Vector3(1.064 * side, M.ARM_Y - 0.024, z0 + 0.062)], 0.0108)


static func _finger(b, pts: Array, r: float) -> void:
	var path := K.spline(pts, 5)
	var cnt := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 0.75), P_SKIN)
	b.round_tube(path, Vector3.UP, 7, func(t: float) -> float:
		return r * (1.0 - 0.22 * t) * (1.0 + 0.07 * g(t - 0.42, 0.07) + 0.05 * g(t - 0.75, 0.06)))
	var last: Vector3 = path[cnt - 1]
	var dir: Vector3 = (last - (path[cnt - 2] as Vector3)).normalized()
	var down := Vector3.DOWN
	claw(b, last - dir * r * 0.5, dir, down, r * 0.78, r * 2.6)


# A dark claw from `c` along `dir`, hooking toward `hook`, base radius r, length len.
static func claw(b, c: Vector3, dir: Vector3, hook: Vector3, r: float, len: float) -> void:
	var h := (hook - dir * hook.dot(dir)).normalized()
	var path := K.spline([c, c + dir * len * 0.5 + h * len * 0.06, c + dir * len * 0.92 + h * len * 0.32], 4)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_CLAW)
	b.round_tube(path, h, 6, func(t: float) -> float: return r * (1.0 - t * 0.94))


# The bare body of an upper: torso and arms (bulked), the clawed hands (bulked with them).
static func upper_body_mesh() -> ArrayMesh:
	if _cache.has("upper_body"):
		return _cache["upper_body"]
	var b := K.Bag.new()
	torso_arms(b)
	for side: float in [-1.0, 1.0]:
		hand(b, side)
	_cache["upper_body"] = bulked(b)
	return _cache["upper_body"]


# ======================================================================== the lower: hips, legs, feet, tail
# The legs (bulked; their tops drawn in under the hips' shell) and the hips' shell (the lower's own, HIP_D out over the
# torso from WAIST_HI down to the crotch), painted `hip_col` as `hip_part`/`hip_a`.
static func legs(b, hip_col: Color, hip_part := P_CLOTH, hip_a := 1.0, leg_bottom := M.LEG_BOT) -> void:
	b.use(M.rule())
	b.group()
	b.paint(Color(hip_col.r, hip_col.g, hip_col.b, hip_a), hip_part)
	M.torso(b, 48, 0.0, HIP_D, M.CROTCH_Y, WAIST_HI + 0.006, true)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.5), P_SKIN)
		var rings := []
		for y: float in M.leg_ys(M.LEG_TOP, leg_bottom):
			var ring := []
			for j in 20:
				ring.append(M.leg_point(side, y, TAU * j / 20.0, -0.02 * smoothstep(0.97, 1.08, y)))
			rings.append(ring)
		b.tube(rings, false)


# A bare clawed foot (not bulked: built where it stands), heel to toe, three toes splayed a little at the front, a dark
# claw on each.
static func foot(b, side: float) -> void:
	b.use(M.rule())
	var x := M.HIP_X * side * 0.97
	var path := K.spline([Vector3(x, 0.052, -0.1), Vector3(x, 0.06, -0.04), Vector3(x, 0.048, 0.05), Vector3(x, 0.034, 0.125),
			Vector3(x, 0.03, 0.16)], 14)
	var n := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	b.sweep(path, Vector3.UP, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (n - 1)
		var w := 0.033 + 0.008 * sin(PI * clampf(t * 1.25 - 0.1, 0.0, 1.0)) - 0.01 * smoothstep(0.8, 1.0, t)
		var h := lerpf(0.05, 0.022, smoothstep(0.2, 1.0, t)) * lerpf(0.7, 1.0, sqrt(smoothstep(0.0, 0.16, t)))
		var a := TAU * j / 14.0
		var yy := sin(a) * h
		yy = maxf(yy, -((path[i] as Vector3).y - 0.003))
		var round_end := (1.0 - 0.3 * smoothstep(0.9, 1.0, t)) * lerpf(0.55, 1.0, sqrt(smoothstep(0.0, 0.16, t)))
		return Vector2(cos(a) * w * round_end, yy), true)
	# toes
	for k in 3:
		var ox := (float(k) - 1.0) * 0.022 * side
		var spread_a := (float(k) - 1.0) * 0.18 * side
		var dir := Vector3(sin(spread_a), -0.12, cos(spread_a)).normalized()
		var r0 := Vector3(x + ox * 0.8, 0.026, 0.13)
		var pts := [r0, r0 + dir * 0.03, r0 + dir * 0.055 + Vector3(0, -0.006, 0)]
		var tp2 := K.spline(pts, 6)
		b.group()
		b.paint(Color(1, 1, 1, 0.5), P_SKIN)
		b.round_tube(tp2, Vector3.UP, 8, func(t: float) -> float: return (0.0125 if k == 1 else 0.0112) * (1.0 - 0.25 * t), true)
		var tip: Vector3 = tp2[tp2.size() - 1]
		claw(b, tip - dir * 0.004, (dir + Vector3(0, -0.25, 0)).normalized(), Vector3.DOWN, 0.0085, 0.024)


# The tail: out of the small of the back, down behind and out to the right, the end curling up beside the hip like a
# question mark, a spade on its tip. On the hips; it swishes in the shader (TAIL_ROOT).
const TAIL := [Vector3(0.0, 1.13, -0.07), Vector3(0.0, 1.08, -0.16), Vector3(-0.025, 0.96, -0.25), Vector3(-0.09, 0.82, -0.32),
		Vector3(-0.19, 0.74, -0.36), Vector3(-0.29, 0.76, -0.37), Vector3(-0.35, 0.85, -0.36), Vector3(-0.36, 0.95, -0.33)]
const TAIL_ROOT := Vector3(0.0, 1.12, -0.14)
static func tail(b) -> void:
	b.use(["hips"])
	var path := K.spline(TAIL, 36)
	var cnt := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_TAIL)
	b.round_tube(path, Vector3(1.0, 1.0, -1.0).normalized(), 10, func(t: float) -> float: return lerpf(0.021, 0.0085, pow(t, 0.75)), true)
	var tip: Vector3 = path[cnt - 1]
	var dir: Vector3 = (tip - (path[cnt - 4] as Vector3)).normalized()
	var flat := dir.cross(Vector3.BACK).normalized()
	var spade := []
	for s in 5:
		spade.append(tip + dir * (-0.008 + 0.07 * s / 4.0))
	var sc := K.spline(spade, 14)
	var sn := sc.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_TAIL)
	b.sweep(sc, flat, 10, func(i: int, j: int) -> Vector2:
		var t := float(i) / (sn - 1)
		var a := TAU * j / 10.0
		var wv := lerpf(0.009, 0.034, smoothstep(0.0, 0.28, t)) * (1.0 - smoothstep(0.28, 1.0, t)) + 0.001
		wv = maxf(wv, 0.0085 * (1.0 - t))
		var th := 0.008 * (1.0 - 0.7 * t) + 0.0015
		return Vector2(cos(a) * wv, sin(a) * th), true)


# ======================================================================== garment tools (bulked space)

# A band round the torso: rings at heights ys(a) (a Callable a -> y, or a float), `d` out, `n` round; `rows` rows from
# y0(a) to y1(a). UV.x round, UV.y across.
static func torso_band(b, y0: Callable, y1: Callable, d: float, rows := 4, n := 48, bulge := 0.0) -> void:
	var rr := []
	for i in rows + 1:
		var t := float(i) / rows
		var ring := []
		for s in n:
			var a := TAU * s / n - PI * 0.5
			var y := lerpf(float(y0.call(a)), float(y1.call(a)), t)
			ring.append(tp(y, a, d + bulge * sin(PI * t)))
		rr.append(ring)
	var base: int = b.v.size()
	b.tube(rr, false)
	for i in rows + 1:
		for s in n:
			b.uv[base + i * n + s] = Vector2(float(s) / n, float(i) / rows)


# A sleeve-like shell round an arm from x0 to x1, `d(x)` out, `n` round.
static func arm_shell(b, side: float, x0: float, x1: float, d: Callable, rings_n := 10, n := 20) -> void:
	var rr := []
	for i in rings_n + 1:
		var x := lerpf(x0, x1, float(i) / rings_n)
		var ring := []
		for j in n:
			ring.append(ap(side, x, TAU * j / n, float(d.call(x))))
		rr.append(ring)
	var base: int = b.v.size()
	b.tube(rr, false)
	for i in rings_n + 1:
		for j in n:
			b.uv[base + i * n + j] = Vector2(float(j) / n, float(i) / rings_n)
			b.uv2[base + i * n + j] = Vector2(lerpf(x0, x1, float(i) / rings_n), float(j) / n)


# A shell round a leg from y0 down to y1, `d(y, a)` out.
static func leg_shell(b, side: float, y0: float, y1: float, d: Callable, rings_n := 10, n := 20) -> void:
	var rr := []
	for i in rings_n + 1:
		var y := lerpf(y0, y1, float(i) / rings_n)
		var ring := []
		for j in n:
			var a := TAU * j / n
			ring.append(lp(side, y, a, float(d.call(y, a))))
		rr.append(ring)
	var base: int = b.v.size()
	b.tube(rr, false)
	for i in rings_n + 1:
		for j in n:
			b.uv[base + i * n + j] = Vector2(float(j) / n, float(i) / rings_n)
			b.uv2[base + i * n + j] = Vector2(lerpf(y0, y1, float(i) / rings_n), float(j) / n)


# A strap lying on the torso along knots of [y, a] (M's angle), `w` wide, `th` thick, `d` out (a thin closed slab).
static func strap(b, knots: Array, w: float, th: float, d: float, n := 30) -> void:
	var pts := []
	for k: Vector2 in knots:
		pts.append(Vector3(k.x, k.y, 0.0))
	var path := K.spline(pts, n)
	var loops := []
	var cnt := path.size()
	for i in cnt:
		var y: float = (path[i] as Vector3).x
		var a: float = (path[i] as Vector3).y
		var c := tp(y, a, d)
		var nrm := (tp(y, a, d + 0.01) - c).normalized()
		var i2 := mini(i + 1, cnt - 1)
		var i1 := maxi(i - 1, 0)
		var c2 := tp((path[i2] as Vector3).x, (path[i2] as Vector3).y, d)
		var c1 := tp((path[i1] as Vector3).x, (path[i1] as Vector3).y, d)
		var tng := (c2 - c1).normalized()
		var acr := tng.cross(nrm).normalized()
		var ring := []
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			ring.append(c + acr * q.x * w * 0.5 + nrm * (q.y * th * 0.5 + th * 0.5))
		loops.append(ring)
	var base: int = b.v.size()
	b.tube(loops, true)
	for i in cnt:
		for q in 4:
			b.uv[base + i * 4 + q] = Vector2(float(i) / (cnt - 1), 0.0 if q == 0 or q == 3 else 1.0)


# A twisted rope (or cord) along points.
static func rope(b, pts: Array, r: float, col: Color, n := 24, sides := 7) -> void:
	var path := K.spline(pts, n)
	b.group()
	b.paint(Color(col.r, col.g, col.b, 1.0), P_ROPE)
	b.round_tube(path, Vector3.UP, sides, func(_t: float) -> float: return r, true)


# A metal stud (a low dome) at c facing n.
static func stud(b, c: Vector3, n: Vector3, r: float, col: Color) -> void:
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := n.cross(u).normalized()
	b.group()
	b.paint(Color(col.r, col.g, col.b, 1.0), P_METAL)
	blob_fixed(b, c, 4, 8, func(d: Vector3) -> Vector3: return u * d.x * r + v * d.z * r + n * d.y * r * (0.6 if d.y > 0.0 else 0.2))


# A cone spike from c along n.
static func spike(b, c: Vector3, n: Vector3, r: float, len: float, col: Color) -> void:
	var path := [c - n * r * 0.4, c + n * len * 0.5, c + n * len]
	b.group()
	b.paint(Color(col.r, col.g, col.b, 1.0), P_METAL)
	b.round_tube(K.spline(path, 5), Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT, 8, func(t: float) -> float:
		return r * pow(1.0 - t, 1.2) + 0.0006, true)


# Weights for a skirt or loose leg: the trunk's at the top, easing onto the thigh of its own side lower down (`most`
# of it by the hem); `x_split` how wide the middle's blend between the legs is.
static func skirt_weights(p: Vector3, most := 0.85, x_split := 0.06) -> Dictionary:
	var t := most * smoothstep(1.16, 0.7, p.y)
	var s := smoothstep(-x_split, x_split, p.x)
	var w := M.body_weights(Vector3(p.x * 0.6, maxf(p.y, 1.21), p.z * 0.8))
	var out := {}
	for k in w:
		out[k] = float(w[k]) * (1.0 - t)
	if t > 0.0:
		out["upperleg.l"] = float(out.get("upperleg.l", 0.0)) + t * s
		out["upperleg.r"] = float(out.get("upperleg.r", 0.0)) + t * (1.0 - s)
	return M._top4(out)


# A robe's skirt over moving legs (Ted, Jan 1: thighs out through the robe at every step and jump): the cloth goes with the
# leg behind it exactly as that leg's own skin does (the nearest spot on it), from the hip down to just above the knee; lower
# it hangs on with the thigh. In the middle (`x_split` each side) between the two. Over the hips the trunk's own rule.
static func robe_weights(p: Vector3, x_split := 0.045, knee := 0.74) -> Dictionary:
	var out := {}
	var up := smoothstep(1.14, 1.24, p.y)
	if up > 0.0:
		var w := M.body_weights(Vector3(p.x * 0.6, maxf(p.y, 1.21), p.z * 0.8))
		for k in w:
			out[k] = float(w[k]) * up
	var s := smoothstep(-x_split, x_split, p.x)
	for side: float in [-1.0, 1.0]:
		var part := (s if side > 0.0 else 1.0 - s) * (1.0 - up)
		if part <= 0.0:
			continue
		var y := clampf(p.y, knee, 1.14)
		var c := M.leg_center(side, y)
		var d := Vector2(p.x - c.x, p.z - c.z).limit_length(M.leg_r(y) * 0.95)
		var q := Vector3(c.x + d.x, y, c.z + d.y)
		if q.x * side < 0.02:
			q.x = 0.02 * side
		var w := M.body_weights(q)
		for k in w:
			out[k] = float(out.get(k, 0.0)) + float(w[k]) * part
	return M._top4(out)


# ======================================================================== wings
const WING_ROOT := Vector3(0.075, 1.7, -0.12)
const WING_SCALE := 0.66

static func wings(membrane: Color, edge: Color, vein: Color, through: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var key := "wm_%s_%s" % [membrane.to_html(), edge.to_html()]
	if not _cache.has(key):
		var base: Array = DemonWings.materials()
		var skin := ShaderMaterial.new()
		skin.shader = (base[0] as ShaderMaterial).shader
		skin.set_shader_parameter("skin_col", membrane)
		skin.set_shader_parameter("edge_col", edge)
		skin.set_shader_parameter("vein_col", vein)
		skin.set_shader_parameter("through_col", through)
		_cache[key] = [skin, base[1]]
	var mats: Array = _cache[key]
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = DemonWings.mesh(side)
		mi.scale = Vector3.ONE * WING_SCALE
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
	return n


# ======================================================================== the material
# `pal`: the set's colours (keys as UNIFORMS, as seen). skin_hex: the head's skin (Characters gives every piece the
# head's), or "" for the set's own. outfit: 0 scamp, 1 brawler, 2 cultist, 3 trickster (what the upper's skin wears).
const UNIFORMS := ["skin", "skin_dark", "skin_light", "blush", "lips", "mouth", "inner_ear", "eye", "eye_hot", "pupil", "brow",
		"claw", "tooth", "hair", "hair_dark", "hair_light", "robe", "robe_dark", "trim", "patch_a", "patch_b", "patch_c",
		"patch_d", "paint"]

const CLOTH_KEYS := ["robe", "robe_dark", "trim", "patch_a", "patch_b", "patch_c", "patch_d", "paint"]

static func skin_family(hex: String) -> Dictionary:
	var s := Color(hex)
	var dark := Color.from_hsv(fposmod(s.h - 0.02, 1.0), minf(s.s * 1.12, 1.0), s.v * 0.52)
	var light := Color.from_hsv(fposmod(s.h + 0.025, 1.0), s.s * 0.72, minf(s.v * 1.22, 1.0))
	var blush := Color.from_hsv(fposmod(s.h - 0.01, 1.0), minf(s.s * 1.15, 1.0), s.v * 0.86)
	var lips := Color.from_hsv(fposmod(s.h - 0.03, 1.0), minf(s.s * 1.2, 1.0), s.v * 0.6)
	var ear := Color.from_hsv(fposmod(s.h - 0.02, 1.0), minf(s.s * 1.1, 1.0), s.v * 0.66)
	return {"skin": s, "skin_dark": dark, "skin_light": light, "blush": blush, "lips": lips, "inner_ear": ear}


static func material(pal: Dictionary, skin_hex: String, outfit: int, opts := {}) -> ShaderMaterial:
	var hex: String = skin_hex if skin_hex != "" else str(pal.get("skin", DEFAULT_SKIN))
	var params := {"outfit": outfit, "hooded": float(opts.get("hooded", 0.0)), "stubble": float(opts.get("stubble", 0.0)),
			"derp": float(opts.get("derp", 0.0))}
	var defaults := {"mouth": "#2a0608", "eye": "#ffb01a", "eye_hot": "#fff3a8", "pupil": "#1c0602", "brow": "#2a0c0c",
		"claw": "#1a1012", "tooth": "#f6eedc", "hair": "#2a1418", "hair_dark": "#0e0608", "hair_light": "#6a3a3a",
		"robe": "#2a1a30", "robe_dark": "#0e0812", "trim": "#c89a3a", "patch_a": "#2aa39a", "patch_b": "#e8b030",
		"patch_c": "#7a3a9a", "patch_d": "#c0303a", "paint": "#1a0808"}
	for k in defaults:
		var cc := Color(str(pal.get(k, defaults[k])))
		# (a Color reaches a vec3 uniform made linear, a vertex colour raw: the cloth colours painted on the upper must match
		# the garments drawn in vertex colour, so they go in undone)
		params[k + "_col"] = cc.linear_to_srgb() if k in CLOTH_KEYS else cc
	var fam := skin_family(hex)
	for k in fam:
		params[k + "_col"] = fam[k]
	var key := "demon_starter" + ("n" if opts.get("no_shadows", false) else "") + ("2" if opts.get("two_sided", false) else "")
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", shadows_disabled" if opts.get("no_shadows", false) else "",
			", cull_disabled" if opts.get("two_sided", false) else ""]
	return K.material(key, head + _code(), params)


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var c := "const vec3 HEAD_C = %s;\nconst vec2 EYE = vec2(%.5f, %.5f);\nconst float EYE_R = %.5f;\n" % [_v3(HEAD_C), EYE.x, EYE.y, EYE_R]
	c += "const float NOSE_Y = %.5f;\nconst float MOUTH_Y = %.5f;\nconst float MOUTH_W = %.5f;\nconst float CHIN_Y = %.5f;\n" % [NOSE_Y, MOUTH_Y, MOUTH_W, CHIN_Y]
	c += "const vec3 EYE_CL = %s;\nconst vec3 EYE_CR = %s;\nconst vec3 TAIL_ROOT = %s;\n" % [_v3(eye_center(1.0)), _v3(eye_center(-1.0)), _v3(TAIL_ROOT)]
	c += "const float WAIST_HI = %.4f;\n" % WAIST_HI
	var code := SHADER.replace("$CONSTS", c + M.bone_code())
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col; uniform vec3 skin_dark_col; uniform vec3 skin_light_col; uniform vec3 blush_col; uniform vec3 lips_col;
uniform vec3 mouth_col; uniform vec3 inner_ear_col; uniform vec3 eye_col; uniform vec3 eye_hot_col; uniform vec3 pupil_col;
uniform vec3 brow_col; uniform vec3 claw_col; uniform vec3 tooth_col; uniform vec3 hair_col; uniform vec3 hair_dark_col;
uniform vec3 hair_light_col; uniform vec3 robe_col; uniform vec3 robe_dark_col; uniform vec3 trim_col; uniform vec3 patch_a_col;
uniform vec3 patch_b_col; uniform vec3 patch_c_col; uniform vec3 patch_d_col; uniform vec3 paint_col;
uniform int outfit = 0;
uniform float hooded = 0.0;
uniform float stubble = 0.0;
uniform float derp = 0.0;      // the Derpy Brawler's face (demon_derpy.gd): crossed eyes, a raised brow, plasters, a tongue
varying vec3 rp;
varying float part;
varying vec4 vcol;

$CONSTS

float smirk_y(float x) {
	float m = clamp(x / MOUTH_W, -1.3, 1.3);
	return MOUTH_Y + 0.0032 * m * m + 0.0022 * m * smoothstep(0.0, 1.0, m);
}

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	if (abs(part - 13.0) < 0.5) {
		// the tail swishes lazily, its tip the most (looks only)
		float w = smoothstep(0.06, 0.7, length(rp - TAIL_ROOT));
		float t = TIME * 1.3;
		float sw = sin(t - w * 2.6) * 0.6 + sin(t * 0.47 + 1.3) * 0.4;
		VERTEX.x += 0.06 * w * w * sw;
		VERTEX.y += 0.012 * w * w * sin(t * 1.9 - w * 3.0);
	}
	if (abs(part - 14.0) < 0.5) {
		// a candle flame: it sways and stretches toward its tip
		float k = UV.y * UV.y;
		float ph = TIME * 8.0;
		VERTEX.x += k * 0.006 * sin(ph + rp.y * 80.0);
		VERTEX.z += k * 0.005 * sin(ph * 1.3 + 2.0);
		VERTEX.y += k * 0.006 * (0.5 + 0.5 * sin(ph * 0.9));
	}
}

// ---- integer-hash lattice noise
uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h3(vec3 p) {
	ivec3 c = ivec3(floor(p));
	uint h = ih(uint(c.x) ^ ih(uint(c.y) ^ ih(uint(c.z) + 2654435769u)));
	return float(h & 16777215u) / 16777215.0;
}
float h2(vec2 p) { return h3(vec3(p, 7.0)); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float aa(float v, float x) { return mix(v, 0.5, smoothstep(0.35, 1.0, fwidth(x))); }
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float pw(float x, float y) { return pow(abs(x), y); }

vec3 bump(vec3 N, vec3 V, float h) {
	vec3 dpx = dFdx(V);
	vec3 dpy = dFdy(V);
	vec3 r1 = cross(dpy, N);
	vec3 r2 = cross(N, dpx);
	float det = dot(dpx, r1);
	vec3 gv = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * N - gv);
}

float crease(vec3 p, vec3 n) {
	vec3 dpx = dFdx(p);
	vec3 dpy = dFdy(p);
	float kap = (dot(dFdx(n), dpx) + dot(dFdy(n), dpy)) / max(dot(dpx, dpx) + dot(dpy, dpy), 1e-10);
	return smoothstep(2.0, 18.0, -kap);
}

vec3 polish(vec3 base, vec3 n, vec3 v, mat4 ivm) {
	vec3 rv = (ivm * vec4(reflect(-v, n), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.85, rv.y);
	float hz = exp(-pw((rv.y - 0.1) / 0.09, 2.0));
	float spot = pw(max(dot(normalize(rv), normalize(vec3(0.4, 0.75, 0.5))), 0.0), 24.0);
	vec3 c = mix(base * 0.3, base, 0.25 + 0.75 * sky);
	c += base * hz * 0.4 + vec3(1.0, 0.95, 0.85) * spot * 0.45;
	return c;
}

vec3 skin_tone(vec3 p) {
	float m = n3(p * 50.0);
	float f = aa(n3(p * 400.0), p.x * 400.0 + p.y * 400.0);
	return mix(skin_dark_col, skin_col, 0.84 + 0.16 * m) * (0.96 + 0.07 * f);
}

vec3 wool(vec3 p, vec3 base) {
	float x = (p.x + p.y + p.z) * 900.0;
	float tw = aa(0.5 + 0.5 * sin(x), x);
	float blot = n3(p * 20.0);
	float fz = aa(n3(p * 360.0), p.y * 360.0 + p.x * 360.0);
	return base * (0.8 + 0.2 * blot) * (0.92 + 0.06 * tw + 0.06 * fz);
}

vec3 burlap(vec3 p, vec3 base) {
	float a = aa(0.5 + 0.5 * sin(p.y * 1400.0), p.y * 1400.0);
	float b = aa(0.5 + 0.5 * sin((p.x + p.z) * 1400.0), (p.x + p.z) * 1400.0);
	float blot = n3(p * 16.0);
	float dirt = smoothstep(0.55, 0.8, n3(p * 9.0 + 3.0));
	return base * (0.78 + 0.22 * blot) * (0.86 + 0.08 * a + 0.08 * b) * (1.0 - 0.25 * dirt);
}

vec3 harlequin(vec2 q, out float seam) {
	// diamonds: cells on a grid turned 45 degrees; each its own colour from the four, seams between
	vec2 r = vec2(q.x + q.y, q.y - q.x) * 0.7071;
	vec2 cell = floor(r);
	vec2 f = fract(r);
	seam = 1.0 - smoothstep(0.0, 0.06, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	float k = h2(cell + 11.0);
	vec3 c = k < 0.25 ? patch_a_col : (k < 0.5 ? patch_b_col : (k < 0.75 ? patch_c_col : patch_d_col));
	return c;
}

// ---- the face's paint (q from HEAD_C)
vec3 face(vec3 c, vec3 q, inout float rough, inout vec3 emit) {
	float ax = abs(q.x);
	float s = q.x < 0.0 ? -1.0 : 1.0;
	if (q.z > 0.0) {
		// warm cheeks, lighter over the nose and brow
		c = mix(c, blush_col, 0.3 * exp(-pw((ax - 0.056) / 0.022, 2.0) - pw((q.y + 0.026) / 0.02, 2.0)));
		c = mix(c, skin_light_col, 0.28 * exp(-pw(q.x / 0.009, 2.0) - pw((q.y - NOSE_Y - 0.003) / 0.01, 2.0)));
		c = mix(c, skin_light_col, 0.16 * exp(-pw(q.x / 0.05, 2.0) - pw((q.y - 0.07) / 0.03, 2.0)));
		// shade round the sockets
		vec2 eq = vec2(ax - EYE.x, q.y - EYE.y);
		c *= 1.0 - 0.2 * exp(-pw((length(eq) - EYE_R * 1.0) / 0.0075, 2.0));
		// the brows: dark, sweeping up at their outer ends (mischief)
		float bx = (ax - 0.014) / 0.058;
		float yb = EYE.y + 0.03 + 0.008 * sin(3.1416 * clamp(bx, 0.0, 1.0)) + 0.012 * smoothstep(0.5, 1.0, bx);
		// (derp: his right brow hitched right up in a bewildered arch, the left down over the big eye)
		yb += derp * (s < 0.0 ? 0.011 * sin(3.1416 * clamp(bx * 0.9 + 0.1, 0.0, 1.0)) + 0.004 : -0.003);
		float bw = mix(0.0042, 0.0018, clamp(bx, 0.0, 1.0));
		float brow = inside(abs(q.y - yb) - bw + 0.0006 * (n3(q * 900.0) - 0.5)) * smoothstep(-0.05, 0.05, bx) * smoothstep(1.1, 0.95, bx);
		c = mix(c, brow_col, brow * 0.9);
		// nostrils
		float nos = inside(length(vec2(ax - 0.0085, q.y - NOSE_Y + 0.0055) / vec2(0.0042, 0.0026)) - 1.0);
		c = mix(c, mouth_col, nos * 0.85);
		// the lips a little deeper; the mouth's line, the corners tucked
		float my = smirk_y(q.x);
		float lipm = exp(-pw((q.y - my) / 0.006, 2.0)) * smoothstep(MOUTH_W * 1.15, MOUTH_W * 0.6, ax);
		c = mix(c, lips_col, lipm * 0.45);
		float line = band(q.y - my, 0.0007) * smoothstep(MOUTH_W * 1.1, MOUTH_W * 0.85, ax);
		c = mix(c, mouth_col, line * 0.9);
		vec2 cq = vec2(ax - MOUTH_W * 1.06, q.y - smirk_y(MOUTH_W * s));
		c *= 1.0 - 0.3 * exp(-dot(cq / vec2(0.003, 0.004), cq / vec2(0.003, 0.004)));
		if (derp > 0.0) {
			// plasters: a crossed pair on his forehead (his left), one on his right cheek; each a tan strip with a paler
			// pad in its middle and rows of little holes, the ends rounded
			vec3 pl = vec3(0.86, 0.62, 0.44);
			for (int k = 0; k < 3; k++) {
				vec2 pc = k < 2 ? vec2(0.026, 0.071) : vec2(-0.056, -0.03);
				float pa = k == 0 ? 0.7 : (k == 1 ? -0.75 : 0.35);
				vec2 pq = q.xy - pc;
				pq = vec2(pq.x * cos(pa) + pq.y * sin(pa), -pq.x * sin(pa) + pq.y * cos(pa));
				vec2 ph = vec2(k < 2 ? 0.019 : 0.016, 0.0052);
				float pd = length(max(abs(pq) - ph + 0.003, 0.0)) - 0.003;
				float on = inside(pd) * derp;
				float pad = inside(max(abs(pq.x) - 0.0055, abs(pq.y) - 0.0036));
				vec3 col = mix(pl, pl * 1.12 + 0.04, pad);
				col *= 1.0 - 0.25 * inside(length(fract(pq * 520.0) - 0.5) - 0.18) * (1.0 - pad);
				col *= 1.0 - 0.18 * band(pd + 0.0006, 0.0005);
				c = mix(c, col, on);
				rough = mix(rough, 0.8, on);
			}
		}
	}
	// the brawler's shaved sides: stubble where his mohawk isn't
	if (stubble > 0.0 && q.y > 0.02 && ax > 0.03) {
		float side = smoothstep(0.03, 0.045, ax) * smoothstep(0.02, 0.05, q.y) * (q.z < 0.07 ? 1.0 : smoothstep(0.09, 0.07, q.z) * smoothstep(0.06, 0.09, q.y));
		float dots = aa(step(0.6, h3(floor(q * 1300.0))), q.x * 1300.0);
		c = mix(c, mix(hair_dark_col, c, 0.55), side * stubble * (0.55 + 0.35 * dots));
	}
	// under a hood: the face in shadow
	if (hooded > 0.0) {
		float lit = smoothstep(0.02, -0.11, q.y) * 0.45 + 0.3;
		c *= mix(1.0, lit, hooded);
	}
	return c;
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.6;
	float spec = 0.4;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.15;
	float h = 0.0;
	vec3 nv = normalize(NORMAL);
	vec3 rn = normalize((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz);
	float fold = crease(rp, rn);
	if (part < 1.5 || abs(part - 3.0) < 0.5 || abs(part - 13.0) < 0.5) {
		c = skin_tone(rp) * (abs(part - 1.0) < 0.5 || part < 0.5 ? bone_ao_m(rp) : 1.0);
		rough = 0.5;
		spec = 0.4;
		back = skin_col * vec3(0.7, 0.25, 0.15) * 0.3;
		rim = 0.25;
		if (abs(part - 1.0) < 0.5) {
			rough = 0.55;
			spec = 0.32;
			c = face(c, rp - HEAD_C, rough, emit);
		} else if (abs(part - 3.0) < 0.5) {
			c = mix(c, inner_ear_col, vcol.r * 0.85);
			back = mix(back, vec3(0.9, 0.18, 0.1) * 0.5, vcol.r);
			if (hooded > 0.0) { c *= 0.3; }
		} else if (abs(part - 13.0) < 0.5) {
			c *= 0.94;
			c *= 1.0 - 0.25 * fold;
		} else {
			// (not over the throat: the crease is one value a triangle, which drew the notch as dark facets; bone_ao_m shades it)
			float throat = smoothstep(1.8, 1.83, rp.y) * smoothstep(1.96, 1.925, rp.y) * smoothstep(-0.05, 0.0, rp.z) * smoothstep(0.24, 0.2, abs(rp.x));
			c *= 1.0 - 0.28 * fold * (1.0 - throat);
			float ax = abs(rp.x);
			if (vcol.a < 0.35) {
				// the neck (no shadows): the jaw's shade painted under its front and sides
				vec3 q = rp - HEAD_C;
				float under = smoothstep(-0.07, -0.115, q.y) * smoothstep(-0.155, -0.125, q.y) * smoothstep(-0.04, 0.03, q.z);
				c *= 1.0 - 0.24 * under;
				if (hooded > 0.0) { c *= mix(1.0, 0.35, hooded * smoothstep(1.85, 1.98, rp.y)); }
			} else if (vcol.a > 0.9) {
				// the upper's own paint: what the set wears on its torso and arms
				if (outfit == 0) {
					// the scamp: grubby smudges
					float sm = smoothstep(0.62, 0.8, n3(rp * 11.0));
					c *= 1.0 - 0.22 * sm;
				} else if (outfit == 1) {
					// the brawler: three dark stripes of war paint round each upper arm, a mark on the chest
					if (ax > 0.33 && ax < 0.56) {
						float st = band(fract(ax * 38.0 + 0.2) - 0.5, 0.17) * smoothstep(0.34, 0.36, ax) * step(ax, 0.48);
						c = mix(c, paint_col, st * 0.85);
					}
					vec2 m = vec2(ax - 0.07, rp.y - 1.66);
					float claws = band(m.x + 0.25 * m.y, 0.0028) * step(abs(m.y), 0.04) * step(0.0, rp.z) * step(0.0, rp.x);
					claws = max(claws, band(m.x + 0.25 * m.y - 0.016, 0.0028) * step(abs(m.y), 0.035) * step(0.0, rp.z) * step(0.0, rp.x));
					claws = max(claws, band(m.x + 0.25 * m.y + 0.016, 0.0028) * step(abs(m.y), 0.03) * step(0.0, rp.z) * step(0.0, rp.x));
					c = mix(c, paint_col, claws * 0.8);
				} else if (outfit == 2) {
					// the cultist: a dark robe to the wrists, gold trim at the cuffs and down the front, a sigil on the chest
					if (ax < 0.955) {
						vec3 rc = wool(rp * 0.8, robe_col);
						rc *= 1.0 - 0.45 * fold;
						// soft folds running down the body and along the sleeves
						float fl = ax > 0.3 ? sin(rp.y * 260.0 + rp.z * 120.0) : sin(rp.x * 210.0 + rp.z * 90.0);
						rc *= 0.9 + 0.1 * fl;
						float tr = 0.0;
						if (ax > 0.3) { tr = band(ax - 0.93, 0.012); }
						else if (rp.z > 0.0) { tr = band(rp.x, 0.007) * step(rp.y, 1.88); }
						vec2 sq = vec2(rp.x, rp.y - 1.6);
						float sig = band(length(sq) - 0.032, 0.0022) + band(abs(sq.x) + abs(sq.y + 0.006) * 0.6 - 0.018, 0.0018) * step(length(sq), 0.03);
						sig *= step(0.0, rp.z) * step(0.012, abs(rp.x) + step(0.03, abs(sq.y)));
						tr = clamp(max(tr, sig), 0.0, 1.0);
						c = mix(rc, polish(trim_col, nv, VIEW, INV_VIEW_MATRIX), tr);
						rough = mix(0.85, 0.35, tr);
						spec = mix(0.2, 0.55, tr);
						metal = 0.4 * tr;
						back = vec3(0.0);
						rim = 0.3;
						h = 0.0006 * tr;
					}
				} else {
					// the trickster: a patchwork vest (diamonds) over the chest and the shoulders' caps, open in a V down the front
					float vw = 0.012 + 0.2 * smoothstep(1.3, 1.92, rp.y);
					bool open_v = rp.z > 0.0 && ax < vw;
					float neck_cut = ax < 0.13 ? 1.885 : 1.97;
					if (!open_v && ax < 0.285 && rp.y > 1.285 && rp.y < neck_cut) {
						float seam;
						vec2 qq = vec2(rp.x * (rp.z > 0.0 ? 1.0 : -1.0) + rp.z * 0.3, rp.y) * 18.0;
						vec3 pc = harlequin(qq, seam);
						pc = wool(rp, pc);
						pc *= 1.0 - 0.4 * seam;
						pc *= 1.0 - 0.35 * fold;
						// gold piping along the V and round the back of the neck
						float pip = rp.z > 0.0 ? band(ax - vw - 0.005, 0.0045) : 0.0;
						pip = max(pip, band(rp.y - neck_cut + 0.005, 0.0045) * step(ax, 0.13) * step(rp.z, 0.0));
						pc = mix(pc, polish(trim_col, nv, VIEW, INV_VIEW_MATRIX), pip);
						metal = 0.4 * pip;
						c = pc;
						rough = 0.75;
						spec = 0.25;
						back = vec3(0.0);
						rim = 0.3;
					}
				}
			}
		}
	} else if (part < 2.5) {
		// the eyes: big, bright amber, a tall oval pupil, glancing a little up and to the side; the lids with a blink
		float s = rp.x > 0.0 ? 1.0 : -1.0;
		vec3 ec = s > 0.0 ? EYE_CL : EYE_CR;
		vec2 v = (rp.xy - ec.xy) / EYE_R;
		vec2 look = vec2(0.06, 0.05);
		float ir = 0.58;
		float pk = 1.0;
		if (derp > 0.0) {
			// crossed: both looking in at his nose; his left eye's iris big and staring, his right's small
			look = s > 0.0 ? vec2(-0.3, -0.04) : vec2(0.26, 0.1);
			ir = s > 0.0 ? 0.68 : 0.44;
			pk = s > 0.0 ? 1.35 : 0.75;
		}
		vec2 lv = v - look;
		float rr = length(lv) * 0.58 / ir;
		vec3 iris = mix(eye_hot_col, eye_col, smoothstep(0.1, 0.48, rr));
		iris = mix(iris, eye_col * 0.5, smoothstep(0.4, 0.58, rr));
		float ang = atan(lv.y, lv.x);
		iris *= 0.86 + 0.2 * (0.5 + 0.5 * sin(ang * 17.0 + 2.0 * sin(ang * 3.0))) * smoothstep(0.2, 0.45, rr);
		float pupil = inside(length(lv / (vec2(0.13, 0.3) * pk)) - 1.0);
		vec3 e = mix(iris, pupil_col, pupil);
		float in_i = inside(rr - 0.58);
		vec3 white = mix(vec3(1.0, 0.96, 0.86), vec3(0.95, 0.85, 0.7), smoothstep(0.5, 1.0, length(v)));
		e = mix(white, e, in_i);
		e = mix(e, eye_col * 0.25, band(rr - 0.58, 0.028) * 0.85);
		float gl = inside(length(lv - vec2(-0.18, 0.2)) - 0.1) + 0.6 * inside(length(lv - vec2(0.16, -0.17)) - 0.045);
		e = mix(e, vec3(1.0), clamp(gl, 0.0, 1.0));
		emit += iris * in_i * (1.0 - pupil) * (0.22 + 1.6 * hooded) + eye_hot_col * gl * 0.08;
		// the lids: the upper a little heavy at the outer corner (sly), a blink now and then
		float cyc = mod(TIME + 1.3 * s * 0.0 + 0.4, 5.1);
		float bl = smoothstep(0.0, 0.06, cyc) * smoothstep(0.19, 0.12, cyc);
		float lid_y = 0.52 - 0.14 * v.x * s;
		// (derp: his left eye wide open, his right heavy-lidded and a touch lower)
		lid_y += derp * (s > 0.0 ? 0.3 : -0.2 + 0.08 * v.x * s);
		float seam = -0.2 - 0.12 * (1.0 - v.x * v.x);
		lid_y = mix(lid_y, seam, bl);
		float lo_y = mix(-0.62 + 0.06 * v.x * s, seam - 0.01, bl);
		float lid = smoothstep(lid_y - 0.04, lid_y + 0.04, v.y);
		float lower_lid = smoothstep(lo_y + 0.04, lo_y - 0.04, v.y);
		float l = max(lid, lower_lid);
		vec3 lc = skin_tone(rp) * (0.84 - bl * 0.12);
		if (hooded > 0.0) { lc *= 0.3; }
		c = mix(e, lc, l);
		c *= 1.0 - 0.78 * band(v.y - lid_y, mix(0.07, 0.1, bl));
		emit *= 1.0 - l;
		rough = mix(0.08, 0.6, l);
		spec = mix(0.7, 0.3, l);
	} else if (part < 4.5) {
		c = claw_col * (0.9 + 0.15 * n3(rp * 200.0));
		rough = 0.25;
		spec = 0.6;
	} else if (part < 5.5) {
		c = tooth_col;
		rough = 0.25;
		spec = 0.55;
		if (vcol.g < 0.5) {
			// the Derpy Brawler's tongue (COLOR.g 0): pink-red, a darker groove down its middle, wet
			c = mix(vec3(0.78, 0.26, 0.3), vec3(0.55, 0.12, 0.16), band(rp.x, 0.0012) * 0.7);
			rough = 0.3;
			spec = 0.45;
		}
		if (hooded > 0.0) { c *= 0.35; }
	} else if (part < 6.5) {
		// hair: strands running along UV2.x, a sheen band, darker toward the roots and the edge
		float u = UV2.y * 230.0 + 6.0 * n3(vec3(UV2.y * 9.0, UV2.x * 2.5, 4.0));
		float st = aa(n3(vec3(u, UV2.x * 3.0, 2.0)), u);
		float cl = n3(vec3(UV2.y * 26.0, UV2.x * 3.5, 1.0));
		float cl2 = n3(vec3(UV2.y * 70.0, UV2.x * 5.0, 6.0));
		c = mix(hair_dark_col, hair_col, 0.5 + 0.35 * cl + 0.15 * cl2 + 0.15 * st);
		vec3 L = normalize((VIEW_MATRIX * vec4(0.3, 0.9, 0.4, 0.0)).xyz);
		float sh = pw(max(dot(normalize(L + VIEW), nv), 0.0), 30.0);
		c += hair_light_col * sh * 0.5 * (0.6 + 0.4 * st);
		c *= mix(0.55, 1.0, smoothstep(0.0, 0.25, UV2.x));
		c *= 1.0 - 0.3 * fold;
		rough = 0.55;
		spec = 0.35;
		rim = 0.3;
		h = 0.0004 * st;
		if (hooded > 0.0) { c *= 0.3; }
	} else if (part < 7.5) {
		// cloth in its own colour
		vec3 base = vcol.rgb;
		if (vcol.a > 0.9) { c = wool(rp, base); rough = 0.82; }
		else if (vcol.a > 0.6) { c = burlap(rp, base); rough = 0.92; }
		else if (vcol.a > 0.35) {
			float st = band(fract(UV.x * 10.0) - 0.5, 0.22);
			c = wool(rp, mix(base, base * 0.55 + trim_col * 0.25, st));
			rough = 0.8;
		} else {
			float seam;
			vec3 pc = harlequin(vec2(UV.x * 16.0, UV.y * 6.0), seam);
			c = wool(rp, pc) * (1.0 - 0.35 * seam);
			rough = 0.78;
		}
		c *= 1.0 - 0.4 * fold;
		spec = 0.22;
		rim = 0.3;
	} else if (part < 8.5) {
		// leather: a little shine, stitched edges, scuffs
		vec3 base = vcol.rgb;
		float sc = smoothstep(0.6, 0.85, n3(rp * 60.0));
		c = base * (0.85 + 0.2 * n3(rp * 25.0)) * (1.0 + 0.25 * sc);
		if (vcol.a < 0.75) {
			float e = min(UV.y, 1.0 - UV.y);
			float stitch = band(e - 0.16, 0.035) * step(0.5, fract(UV.x * 60.0));
			c *= 1.0 - 0.45 * stitch;
		}
		c *= 1.0 - 0.35 * fold;
		rough = 0.5;
		spec = 0.45;
		rim = 0.2;
	} else if (part < 9.5) {
		c = polish(vcol.rgb, nv, VIEW, INV_VIEW_MATRIX);
		c *= 0.92 + 0.1 * n3(rp * 80.0);
		rough = 0.3;
		spec = 0.65;
		metal = 0.5;
	} else if (part < 10.5) {
		c = vec3(0.92, 0.87, 0.76) * (0.85 + 0.15 * n3(rp * 120.0));
		c *= 1.0 - 0.3 * fold;
		rough = 0.45;
		spec = 0.4;
	} else if (part < 11.5) {
		float tw = aa(0.5 + 0.5 * cos((UV.y * 60.0 + UV.x * 2.0) * 6.2832), UV.y * 60.0);
		c = vcol.rgb * (0.68 + 0.42 * tw);
		h = 0.0005 * tw;
		rough = 0.9;
		spec = 0.15;
	} else if (part < 12.5) {
		// bandages: wraps overlapping along the limb, each edge a little shadow, grubby
		float wrap = UV2.x * 52.0 + UV2.y * 1.0;
		float f = fract(wrap);
		float edge = smoothstep(0.0, 0.12, f);
		vec3 base = vcol.rgb;
		c = burlap(rp * 0.6, base) * (0.72 + 0.28 * edge);
		c *= 1.0 - 0.25 * smoothstep(0.6, 0.85, n3(rp * 14.0));
		c *= 1.0 - 0.3 * fold;
		h = 0.0006 * edge;
		rough = 0.95;
		spec = 0.12;
		rim = 0.25;
	} else if (part < 14.5) {
		float t = UV.y;
		vec3 fc = mix(vec3(1.0, 0.95, 0.7), vec3(1.0, 0.55, 0.12), smoothstep(0.1, 0.6, t));
		fc = mix(fc, vec3(0.95, 0.25, 0.05), smoothstep(0.6, 1.0, t));
		float fl = 0.85 + 0.2 * sin(TIME * 11.0 + t * 7.0) * sin(TIME * 6.0 + 1.0);
		c = fc * 0.5;
		emit = fc * 1.6 * fl;
		rough = 0.9;
		spec = 0.0;
	} else if (part < 15.5) {
		float fl = 0.85 + 0.15 * sin(TIME * 9.0) * sin(TIME * 5.3 + 1.0);
		c = vec3(1.0, 0.72, 0.35) * 0.6;
		emit = vec3(1.0, 0.55, 0.18) * 0.9 * fl;
		rough = 0.1;
		spec = 0.7;
	} else if (part < 16.5) {
		// the half mask: one side each colour, a gold trim round its edges, a gloss
		vec3 base = rp.x > 0.0 ? patch_a_col : patch_b_col;
		float e = min(UV.y, 1.0 - UV.y);
		float tr = 1.0 - smoothstep(0.1, 0.18, UV.y);
		tr = max(tr, smoothstep(0.86, 0.94, UV.y));
		tr = max(tr, band(rp.x, 0.0012));
		c = mix(base * (0.9 + 0.1 * n3(rp * 200.0)), polish(trim_col, nv, VIEW, INV_VIEW_MATRIX), tr);
		rough = mix(0.25, 0.3, tr);
		spec = 0.6;
		metal = 0.4 * tr;
	}
	if (!FRONT_FACING) { c *= 0.45; }
	NORMAL = bump(nv, VERTEX, h * 1.3);
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""


# The hull of the bare skull (no ears, no hair): the team's horns are sized to it and rooted through the hair into it.
static func skull_hull() -> PackedVector3Array:
	if not _cache.has("skull_hull"):
		var b := K.Bag.new()
		head(b, false)
		_cache["skull_hull"] = hull_of([b.commit()], 2.0, 0.13)
	return _cache["skull_hull"]


# A thin closed slab over a grid of points (rows x cols lying on a surface), `th` thick.
static func slab(b, rows: Array, th: float) -> void:
	var nr := rows.size()
	var nc: int = rows[0].size()
	var loops := []
	for i in nr:
		var a: Vector3 = rows[i][0]
		var z: Vector3 = rows[i][nc - 1]
		var i2 := mini(i + 1, nr - 1)
		var i1 := maxi(i - 1, 0)
		var along: Vector3 = (rows[i2][nc / 2] as Vector3) - (rows[i1][nc / 2] as Vector3)
		var n := (z - a).cross(along).normalized()
		var top := []
		var bot := []
		for j in nc:
			top.append((rows[i][j] as Vector3) + n * th * 0.5)
			bot.append((rows[i][j] as Vector3) - n * th * 0.5)
		bot.reverse()
		loops.append(top + bot)
	var base: int = b.v.size()
	b.tube(loops, true)
	var lw: int = nc * 2
	for i in nr:
		for j in lw:
			var jj := j if j < nc else lw - 1 - j
			b.uv[base + i * lw + j] = Vector2(float(jj) / maxf(nc - 1, 1), float(i) / maxf(nr - 1, 1))


# A ring (torus) round `c` in the plane facing `n`, radius R, tube r.
static func torus(b, c: Vector3, n: Vector3, R: float, r: float, col: Color, part := P_METAL, segs := 20) -> void:
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := n.cross(u).normalized()
	var path := []
	for k in segs + 1:
		var a := TAU * k / segs
		path.append(c + (u * cos(a) + v * sin(a)) * R)
	b.group()
	b.paint(Color(col.r, col.g, col.b, 1.0), part)
	b.round_tube(path, n, 7, func(_t: float) -> float: return r, false)


# The torso's outward normal at (y, a) on the bulked body.
static func tn(y: float, a: float) -> Vector3:
	return _tp_n(y, a, false)
