# The Pan-Pipe Prankster (demon; Dec 13, Ted: "some sort of Pan-Piper demon or something? He's a trickster for sure").
# An ORIGINAL design, a nod through theme and general traits only (a goatee, fit and athletic, a
# fitness-style martial artist, loving but a pain in the backside): no real face is modelled. A satyr trickster on the
# shared men's figure (tall_figure_m.gd, M), so his head, upper and lower mix with every other man's; drawn at 60% like
# every demon:
#   - his head (pan_trickster_head.gd): russet demon skin, golden goat's eyes, goat ears, a
#     goatee drawn to a point, tousled dark curls, a cheeky lopsided grin and a cocked brow;
#   - a sleeveless martial-arts top in forest green hanging open from the collar to the sash (Dec 15: it was a wrap,
#     left over right, open in a V); a harlequin collar and lapel
#     (gold and leaf-green diamonds, gold piping) and cap sleeves cut into jester's points; bare, athletic arms; cream
#     wraps over his hands and forearms (the fingers free);
#   - a marigold sash wrapped twice round his waist, knotted at his left hip, its two ends cut into points with a little
#     gold bell on each;
#   - a very hairy chest (Dec 15, Ted's wife): thick dark curls from his collarbones over his pecs, narrowing down his
#     breastbone into a trail to the sash, the colour of his goat legs; the skin pushed out into tufts (geometry, the
#     tufts' height in vertex colour) and the tight curls drawn by the shader, thinning to stray curls round the edge;
#   - pan pipes (seven reeds bound with red cord) on a cord round his neck, resting on the hair of his chest;
#   - at his back, on the sash, a leather gag pouch with a pink whoopee cushion's neck peeking out;
#   - shaggy chestnut goat-fur trousers to the ankle (tiers of locks), the fur flaring over a pair of cloven hooves;
#   - a short goat's tail with a dark tuft, flicked up (demon_tail.gd: every demon has a tail);
#   - his crown (pan_trickster_horns.gd, "horns_pan"): curling ram's horns;
#   - wings: demon_wings.gd's mesh with his own skins: a moss-green membrane veined like a leaf, warming to russet at the
#     trailing edge, horn-coloured bones, gold claws.
# Model space at rest (tall_kit.gd), skinned by K's Bag. Helpers here are his own (nothing shared at run time).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/pan_trickster_head.gd")
const HORNS = preload("res://scripts/tall/pan_trickster_horns.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const DT = preload("res://scripts/tall/demon_tail.gd")

const NAME := "PanTrickster"
const LABEL := "Pan-Pipe Prankster"
const ROLE := "demon"
const CROWN := "horns_pan"
const CROWN_LABEL := "Ram Curls"
const PALETTE := {
	"skin": "#b65b42",
	"gi": "#24563a", "gi_dark": "#163a26", "gold": "#e2b23c", "gold_dark": "#8e6414", "leaf": "#6fa83c",
	"sash": "#cf6414", "sash_dark": "#8a3a0a", "wrap": "#cdbd9c", "wrap_dark": "#8c7b58",
	"fur": "#7a4c2c", "fur_dark": "#2e1b10", "fur_tip": "#b07a4a", "hoof": "#3a2c24",
	"reed": "#d6b468", "reed_dark": "#8a6a30", "cord": "#c0331e", "leather": "#8a5a32", "rubber": "#ef6f93",
	"chest": "#5a3720", "chest_dark": "#21140b", "chest_tip": "#a5744a",
}

const P_SKIN := 0.0
const P_GI := 1.0          # COLOR.a: 1 the torso, 0.6 an arm, 0.3 a hand
const P_TRIM := 2.0        # harlequin (UV: across from the edge, along; metres)
const P_SASH := 3.0
const P_WRAP := 4.0
const P_GOLD := 5.0
const P_REED := 6.0        # UV.y along a reed (0 its top .. 1 its foot)
const P_CORD := 7.0
const P_FUR := 8.0         # UV.x round (a leg), COLOR.a 1 a leg, 0.6 the hips, 0.3 a fetlock
const P_HOOF := 9.0
const P_POUCH := 10.0
const P_RUBBER := 11.0

const SLEEVE_X := 0.39     # the cap sleeves' points reach here; their notches 0.025 short of it

static var _cache := {}

# Every demon has a tail (demon_tail.gd): a goat's, short and flicked up, out from under the fur below the sash, fur
# lying back along it and a dark tuft.
const DEMON_TAIL := {
	"pts": [Vector3(0, 1.085, -0.12), Vector3(0, 1.09, -0.165), Vector3(0, 1.115, -0.205), Vector3(0, 1.155, -0.232),
			Vector3(0, 1.2, -0.244)],
	"r": [[0.0, 0.022], [0.4, 0.019], [1.0, 0.011]],
	"sides": 8,
	"n": 14,
	"part": DT.P_FUR,
	"col": "#6a4227",
	"col2": "#5a3620",
	"locks": [10, 0.2, 0.95, 0.03, "#7a4c2c", DT.P_FUR],
	"tip": ["tuft", 0.075, "#2e1b10", DT.P_FUR],
	"swish": 0.6,
	"stiff": 1.4,
}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(PALETTE["skin"])
	var tail := DT.Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
				pal["tan"] = Color(skin_hex).darkened(0.1).to_html(false)
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "PanTrickster_Body", _body_mesh(), material(skin))
			K.put(sk, "PanTrickster_Gear", _gear_mesh(), material(skin))
		"lower":
			K.put(sk, "PanTrickster_Legs", _legs_mesh(), material(skin))
			DT.put(sk, "PanTrickster_Tail", DEMON_TAIL, tail)


static func hull() -> PackedVector3Array:
	return H.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return HORNS.crown(hull_pts)


# ================================================================ small geometry helpers

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# A lathe round `axis` through c: prof = [[r, h], ...] (traced bottom to top: it faces out).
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


static func _ellipsoid(b, c: Vector3, bs: Basis, r: Vector3, lat := 6, lon := 10) -> void:
	b.group()
	b.blob(c, lat, lon, func(d: Vector3) -> Vector3: return bs * (d * r))


# A band round the torso (the fitted cloth's surface): rows [y, d], n round.
static func _band(b, rows: Array, n := 48, bump := Callable()) -> void:
	var rings := []
	for e in rows:
		var ring := []
		for j in n:
			var a := TAU * j / n - PI * 0.5
			var d := float(e[1])
			if bump.is_valid():
				d += float(bump.call(float(e[0]), a))
			ring.append(M.torso_out(float(e[0]), a, d, 1.0))
		rings.append(ring)
	b.group()
	b.tube(rings, false)


# A ring round an arm: rows [x, d], n round; bump(x, phi) adds to d.
static func _arm_ring(b, side: float, rows: Array, n := 22, bump := Callable()) -> void:
	var rings := []
	for e in rows:
		var ring := []
		for j in n:
			var phi := TAU * j / n
			var d := float(e[1])
			if bump.is_valid():
				d += float(bump.call(float(e[0]), phi))
			ring.append(M.arm_point(side, float(e[0]), phi, d))
		rings.append(ring)
	b.group()
	b.tube(rings, false)


# His forearms, a little slimmer than the men's figure's (Dec 14, Ted, looking at him in the Wardrobe: "The forearms on
# this male model need to be slightly shrunk. Right now, they're about the same, or thicker than the biceps, and they
# stick out a little weird"): M's forearm swell (FOREARM on top, FLEXORS underneath) stands out further than the upper
# arm on its outside, and his wraps sat on top of that. Most of the swell and a few millimetres all round come off between
# the elbow and the wrist (none at either joint, so the upper arm, the elbow and the hand are M's exactly); the wraps
# follow the slimmer arm. How much less at x, phi (M's arm coordinates, phi 0 the top of the arm in the T-pose).
# Now 0: the same slimming moved into M itself for every man (M.FORE_SLIM, M.FORE_IN; Ted: "Yes, all the men").
const SLIM_SWELL := 0.0        # of M's FOREARM and FLEXORS (was 0.85)
const SLIM_ALL := 0.0          # all round (was 0.0045)
static func slim(x: float, phi: float) -> float:
	var fore := smoothstep(0.62, 0.69, x) * smoothstep(0.95, 0.7, x)
	var swell := M.FOREARM * M.g(M._ang(phi, 0.45), 0.95) * fore
	swell += M.FLEXORS * M.g(M._ang(phi, -2.4), 0.9) * smoothstep(0.63, 0.69, x) * smoothstep(0.88, 0.7, x)
	var all := SLIM_ALL * smoothstep(0.64, 0.72, x) * smoothstep(0.97, 0.86, x)
	return SLIM_SWELL * swell + all


# A point of M's arm moved in by slim() (points outside the forearm are left exactly where they are).
static func _slimmed(side: float, p: Vector3) -> Vector3:
	var x := absf(p.x)
	if x < 0.6 or x > 0.97:
		return p
	var c := M.arm_center(side, x)
	var o := p - c
	var phi := atan2(o.z / K.curve(M._col(M.ARM, 3), x), o.y / K.curve(M._col(M.ARM, 2), x))
	var dn := slim(x, phi)
	if dn <= 0.0:
		return p
	return p - Vector3(0.0, cos(phi), sin(phi)) * dn


# His neck's skin round at y, `d` out, `th` round from the front toward his left.
static func neck_at(y: float, d: float, th: float) -> Vector3:
	var r := H.neck_skin(y) + d
	return Vector3(sin(th) * r, y, cos(th) * r * 1.05 + M.neck_zc(y))


# ================================================================ the body: the wrap top (the torso), arms, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	# the torso: M's own tube up to SEAM_Y (under the sash), his own above it, fine through the chest hair
	b.paint(Color(0, 0, 0, 1), P_GI)
	M.torso(b, 48, 1.0, 0.0, M.CROTCH_Y, SEAM_Y, true)
	b.group()
	var upper := _upper_torso(b)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_GI)
		var a0: int = b.v.size()
		M.arm(b, side)
		for i in range(a0, b.v.size()):
			b.v[i] = _slimmed(side, b.v[i])
		b.group()
		b.paint(Color(1, 1, 1, 0.3), P_GI)
		M.hand(b, side)
	_cache["body"] = _hair_normals(M.true_normals(b, b.commit()), upper)
	return _cache["body"]


# ================================================================ the chest hair (Dec 15, Ted's wife: "a very hairy chest")
# Thick, curly chest hair from his collarbones down his breastbone, over both pecs and down his belly into the sash, in
# his hair's dark brown warming toward his goat legs' chestnut. Like his goatee (and Winter's beard), it is the skin
# itself pushed out where it grows, no shell: the torso above SEAM_Y is his own tube, its rows and front columns about
# a centimetre apart through the hair, each point pushed out along the torso's normal by hair_th(): a mat a few
# millimetres thick heaped into round tufts (TUFT apart). Each vertex carries the hair in COLOR (r the mat, g the tuft's
# height for soft shade between the tufts, b a wider halo of sparse curls on the skin round the mat's ragged edge);
# SHADER draws the tight curls themselves. The front of his top is open (LAPEL) to show it off.
const SEAM_Y := 1.3            # (hidden under the sash and any trousers' waistband: the two tubes meet there)
const HAIR_LO := 1.386         # the mat's foot: just over the sash's top (painted hair carries on to it)
const HAIR_W := [[1.38, 0.028], [1.43, 0.04], [1.49, 0.052], [1.545, 0.058], [1.585, 0.068], [1.625, 0.1], [1.67, 0.126], [1.73, 0.132],
		[1.79, 0.128], [1.835, 0.11], [1.865, 0.08], [1.89, 0.045]]
const HAIR_BASE := 0.0036      # the mat's depth under the tufts
const HAIR_CLUMP := 0.0066     # a tuft's height over it
const TUFT := 0.026            # the tufts' spacing (vertex rows ~1 cm: 2-3 rows a tuft)
const HAIR_STEP := 0.0115      # the rows' and the front columns' spacing through the hair
const HAIR_X := 0.15           # the fine front columns span |x| < this
const HAIR_NB := 24            # the columns round his sides and back (coarser: under the cloth, smooth)


static func hair_top(ax: float) -> float:
	return 1.868 - 0.024 * smoothstep(0.02, 0.12, ax)


# The hair at (y, x) on his front: [mat 0..1, halo 0..1].
static func hair_amount(y: float, x: float) -> Array:
	var ax := absf(x)
	var jit := 0.011 * (K.noise2(x * 55.0 + 3.0, y * 48.0) - 0.5) + 0.005 * (K.noise2(x * 140.0 + 9.0, y * 130.0) - 0.5)
	var w := K.curve(HAIR_W, y) + jit
	var lap := lapel_x(y) - 0.009 - ax
	var e := minf(minf(w - ax, hair_top(ax) + 1.3 * jit - y), minf(y - HAIR_LO, lap))
	var mat := smoothstep(-0.003, 0.016, e)
	# (the halo: sparse curls on the skin a few centimetres round the mat, never under the cloth)
	var eh := minf(minf(w + 0.03 - ax, hair_top(ax) + 0.022 - y), minf(y - 1.37, lap + 0.011))
	var halo := smoothstep(0.0, 0.03, eh) * smoothstep(0.0, 0.004, lap + 0.011)
	return [mat, maxf(halo, mat)]


# The tufts: round heaps packed edge to edge (jittered cells), 0 in the creases between them, 1 a tuft's top.
static func tuft(y: float, x: float) -> float:
	var u := x / TUFT
	var v := y / (TUFT * 0.92)
	var iu := floorf(u)
	var iv := floorf(v)
	var best := 0.0
	for cy in [-1.0, 0.0, 1.0]:
		for cx in [-1.0, 0.0, 1.0]:
			var ix: float = iu + cx
			var iy: float = iv + cy
			var px := ix + 0.18 + 0.64 * K.hash1(ix * 17.31 + iy * 5.13 + 0.7)
			var py := iy + 0.18 + 0.64 * K.hash1(ix * 3.71 + iy * 19.97 + 2.3)
			var r := 0.62 + 0.2 * K.hash1(ix * 7.77 + iy * 11.31 + 4.1)
			# (each heap a little fuller below its middle: hair lies down a touch)
			var dq := Vector2(u - px, (v - py) * (0.85 if v < py else 1.1))
			var d := dq.length() / r
			if d < 1.0:
				best = maxf(best, sqrt(1.0 - d * d))
	return best


# How far the hair stands off his skin at (y, x) (0 where there is none).
static func hair_th(y: float, x: float) -> float:
	var mat: float = hair_amount(y, x)[0]
	if mat <= 0.0:
		return 0.0
	var full := 0.85 + 0.25 * g(x, 0.07) * g(y - 1.69, 0.13)
	return mat * (HAIR_BASE + HAIR_CLUMP * tuft(y, x)) * full


# Where a cord lies on the hair at (y, x): down among the tufts' tops (smooth: no tuft in it), on the skin elsewhere.
static func hair_lie(y: float, x: float) -> float:
	var mat: float = hair_amount(y, x)[0]
	var full := 0.85 + 0.25 * g(x, 0.07) * g(y - 1.69, 0.13)
	return mat * (HAIR_BASE + HAIR_CLUMP * 0.95) * full + 0.0026


# His left lapel's edge x at height y (LAPEL, as SHADER's lapel_x).
static func lapel_x(y: float) -> float:
	var x: float = LAPEL[0][0]
	for i in LAPEL.size() - 1:
		if y < float(LAPEL[i][1]):
			var k := clampf((y - float(LAPEL[i][1])) / (float(LAPEL[i + 1][1]) - float(LAPEL[i][1])), 0.0, 1.0)
			x = lerpf(float(LAPEL[i][0]), float(LAPEL[i + 1][0]), k)
	return x


# The torso from SEAM_Y to its top as rings of the same count: HAIR_STEP rows through the hair (M's spacing elsewhere),
# the front columns evenly spaced across x (|x| < HAIR_X, fewer near the neck), HAIR_NB round the sides and back.
# Returns what _hair_normals needs: [first vertex, rows' y, rings' angles, count round].
static func _upper_torso(b) -> Array:
	var ys := [SEAM_Y]
	var y := SEAM_Y
	while y < M.TOP_Y - 0.004:
		var step := 0.022
		step = minf(step, lerpf(0.022, 0.0075, g(y - 1.9, 0.06)))
		step = minf(step, lerpf(0.022, 0.011, g(y - 1.6, 0.05)))
		if y > HAIR_LO - 0.03 and y < 1.88:
			step = minf(step, HAIR_STEP)
		y = minf(y + step, M.TOP_Y)
		ys.append(y)
	var nf := int(ceil(2.0 * HAIR_X / HAIR_STEP)) + 1
	var n := nf + HAIR_NB
	var rings := []
	var angs := []
	var hair := []
	for yy: float in ys:
		var hw := K.curve(M._col(M.TORSO, 1), yy)
		var xf := minf(HAIR_X, 0.8 * hw)
		var a_l := M.front_a(yy, xf)
		var a_r := M.front_a(yy, -xf)
		var ring := []
		var ra := []
		var rh := []
		for j in n:
			var a: float
			if j < nf:
				a = M.front_a(yy, lerpf(xf, -xf, float(j) / (nf - 1)))
			else:
				a = lerpf(a_r, a_l + TAU, float(j - nf + 1) / (HAIR_NB + 1))
			var p := M.torso_point(yy, a, 1.0)
			var nrm := M.torso_normal(yy, a, 1.0)
			var k := M._root_dip(yy, a)
			if k > 0.0:
				p -= nrm * k
			var h := Color(0, 0, 0, 1)
			if sin(a) > 0.2:
				var am := hair_amount(yy, p.x)
				var front := smoothstep(0.2, 0.5, sin(a))
				var th := hair_th(yy, p.x) * front
				p += nrm * th
				h = Color(float(am[0]) * front, tuft(yy, p.x), float(am[1]) * front, 1.0)
			ring.append(p)
			ra.append(a)
			rh.append(h)
		rings.append(ring)
		angs.append(ra)
		hair.append(rh)
	b.paint(Color(0, 0, 0, 1), P_GI)
	var base: int = b.v.size()
	b.tube(rings, false)
	for i in rings.size():
		for j in n:
			b.col[base + i * n + j] = hair[i][j]
	# (the top: closed inside his neck)
	var top: Array = rings[-1]
	var c := Vector3.ZERO
	for p: Vector3 in top:
		c += p / n
	var m: int = b.add(c)
	var top0: int = base + (rings.size() - 1) * n
	for j in n:
		b.tri(m, top0 + j, top0 + (j + 1) % n, Vector3.UP)
	return [base, ys, angs, n]


# The upper torso's normals: M's true ones where there is no hair (as M.true_normals does for its own tube, the neck's
# own just under the sheath), the hair's own lumps through the mat.
static func _hair_normals(m: ArrayMesh, upper: Array) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var base: int = upper[0]
	var ys: Array = upper[1]
	var angs: Array = upper[2]
	var n: int = upper[3]
	for i in ys.size():
		var yy: float = ys[i]
		for j in n:
			var k := base + i * n + j
			var a: float = angs[i][j]
			var tn := M.torso_normal(yy, a, 1.0)
			var to_neck := smoothstep(1.905, 1.94, yy)
			if to_neck > 0.0:
				var p := M.torso_point(yy, a, 1.0)
				var an := atan2((p.z - M.neck_zc(yy)) / 1.05, p.x)
				tn = tn.lerp(M._neck_normal(yy, an), to_neck).normalized()
			nrm[k] = tn.lerp(nrm[k], smoothstep(0.0, 0.3, cols[k].r)).normalized()
	arr[Mesh.ARRAY_NORMAL] = nrm
	var fmt := 0
	var shifts := [Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT,
			Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT]
	for c in 4:
		if arr[Mesh.ARRAY_CUSTOM0 + c] != null:
			fmt |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << int(shifts[c])
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return out


# ================================================================ the gear

# His left lapel's edge on his front, [x, y] from his left neck down to the sash (the right lapel's is its mirror).
# SHADER's bare front is between the two (lapel_x). Dec 15 (Ted's wife: "a very hairy chest"): the wrap top no longer
# crosses over; it hangs open from the collar to the sash, out over his pecs, so the chest hair shows.
const LAPEL := [[0.0813, 1.895], [0.1, 1.84], [0.122, 1.77], [0.134, 1.7], [0.13, 1.63], [0.115, 1.56], [0.097, 1.49],
		[0.083, 1.43], [0.074, 1.355]]
const LAPEL_W := 0.034
const LAPEL_H := 0.0052


static func _gear_mesh() -> ArrayMesh:
	if _cache.has("gear"):
		return _cache["gear"]
	var b := K.Bag.new()
	b.use(M.rule())
	# the collar and the lapels: harlequin bands standing on the top
	_lapel(b, 1.0)
	# the sash: wrapped twice round his natural waist (Dec 14, Ted's wife: men's trousers to the natural waist; it sat
	# on his hips, 0.1 lower), a diagonal fold between the turns, knotted at his left side
	b.paint(Color(1, 1, 1, 1), P_SASH)
	var srows := [[1.204, 0.005], [1.209, 0.0145]]
	var yy := 1.216
	while yy < 1.368:
		srows.append([yy, 0.0168])
		yy += 0.0075
	srows.append([1.372, 0.0145])
	srows.append([1.377, 0.005])
	_band(b, srows, 48, func(y: float, a: float) -> float:
		# (two turns: the upper one's lower edge rolled over the lower one, running a little down toward his left hip;
		# soft creases pulled toward the knot)
		var k := y - 1.29 + 0.022 * sin(a + 0.6)
		var roll := 0.0042 * exp(-pow(k / 0.009, 2.0)) - 0.0018 * exp(-pow((k + 0.014) / 0.007, 2.0))
		var crease := 0.0012 * sin(a * 9.0 + y * 60.0) * smoothstep(0.0, 0.06, absf(y - 1.29))
		return roll + crease)
	_sash_knot(b)
	for side: float in [-1.0, 1.0]:
		# the forearm wraps: cream strips wound from the wrist up to past mid-forearm, each turn's edge proud
		b.paint(Color(1, 1, 1, 1), P_WRAP)
		var wrows := []
		var x := 0.79
		wrows.append([x - 0.004, -0.0006])
		while x < 0.976:
			wrows.append([x, 0.0024])
			x += 0.009
		wrows.append([0.978, 0.0024])
		_arm_ring(b, side, wrows, 16, func(xx: float, phi: float) -> float:
			var sp := fposmod(xx / 0.019 + phi / TAU, 1.0)
			return 0.0007 * smoothstep(0.7, 0.97, sp) - slim(xx, phi))
	_pipes(b)
	_pouch(b)
	_cache["gear"] = b.commit()
	return _cache["gear"]


# The trim's one edge path: up the right lapel from under the sash, round the back of his neck as the collar, and down
# the left lapel into the sash again: points on the cloth and their outward normals.
static func _lapel_path() -> Array:
	var pts := []
	var nrm := []
	var y0: float = LAPEL[0][1]
	var th0 := PI * 0.5 - M.front_a(y0, float(LAPEL[0][0]))
	var ctrl := []
	for e in LAPEL:
		ctrl.append(Vector3(float(e[0]), float(e[1]), 0.0))
	var line := K.spline(ctrl, 46)
	# up the right lapel (the left's mirror) to his neck
	var right := line.duplicate()
	right.reverse()
	for i in right.size() - 1:
		var q: Vector3 = right[i]
		var a := M.front_a(q.y, -q.x)
		pts.append(M.torso_out(q.y, a, 0.0, 1.0))
		nrm.append(M.torso_normal(q.y, a, 1.0))
	# round the back of his neck from his right side to his left, on the cloth where it meets his neck
	for k in 17:
		var f := float(k) / 16.0
		var th := lerpf(-th0, -TAU + th0, f)
		var y := y0 + 0.012 * sin(PI * f)
		pts.append(M.torso_th(y, th, 0.0, 1.0))
		nrm.append(M.torso_normal(y, PI * 0.5 - th, 1.0))
	# down the left lapel, across him to his right hip
	for i in range(1, line.size()):
		var q: Vector3 = line[i]
		var a := M.front_a(q.y, q.x)
		pts.append(M.torso_out(q.y, a, 0.0, 1.0))
		nrm.append(M.torso_normal(q.y, a, 1.0))
	return [pts, nrm]


# A harlequin band along the lapel's edge: standing LAPEL_H on the cloth, LAPEL_W wide toward the cloth's side, its
# edges rolled; UV (across from the edge, along), metres.
static func _lapel(b, side: float) -> void:
	var pn := _lapel_path()
	var pts: Array = pn[0]
	var nrm: Array = pn[1]
	var cnt := pts.size()
	b.group()
	b.paint(Color(1, 1, 1, 1 if side > 0.0 else 0.8), P_TRIM)
	# the section, round: (across, up) from the edge on the cloth
	var sec := [[-0.0015, 0.0], [-0.0018, LAPEL_H * 0.55], [0.0, LAPEL_H], [LAPEL_W * 0.5, LAPEL_H * 1.08], [LAPEL_W, LAPEL_H * 0.9],
			[LAPEL_W + 0.0012, LAPEL_H * 0.45], [LAPEL_W + 0.0006, 0.0], [LAPEL_W * 0.5, -0.0008]]
	var sn := sec.size()
	var along := 0.0
	var base: int = b.v.size()
	for i in cnt:
		var p: Vector3 = pts[i]
		if i > 0:
			along += p.distance_to(pts[i - 1])
		var t: Vector3 = ((pts[mini(i + 1, cnt - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var n: Vector3 = nrm[i]
		n = (n - t * n.dot(t)).normalized()
		var s := n.cross(t).normalized() * side
		for j in sn:
			var e: Array = sec[j]
			b.add(p + s * float(e[0]) + n * float(e[1]), Vector2(float(e[0]), along))
	for i in cnt - 1:
		var mid: Vector3 = ((pts[i] as Vector3) + (pts[i + 1] as Vector3)) * 0.5
		var n2: Vector3 = nrm[i]
		for j in sn:
			var j2 := (j + 1) % sn
			var a := base + i * sn + j
			var bb := base + i * sn + j2
			var c := base + (i + 1) * sn + j2
			var d := base + (i + 1) * sn + j
			var cen := mid + n2 * LAPEL_H * 0.4
			var o: Vector3 = (b.v[a] + b.v[bb] + b.v[c] + b.v[d]) * 0.25 - cen
			b.tri(a, bb, c, o)
			b.tri(a, c, d, o)
	# (the ends closed)
	for e2 in [0, cnt - 1]:
		var o2: Vector3 = (pts[e2] as Vector3) - (pts[1 if e2 == 0 else cnt - 2] as Vector3)
		var cc := Vector3.ZERO
		for j in sn:
			cc += b.v[base + e2 * sn + j] / sn
		var m: int = b.add(cc, Vector2(LAPEL_W * 0.5, 0.0))
		for j in sn:
			b.tri(m, base + e2 * sn + j, base + e2 * sn + (j + 1) % sn, o2)


# The knot at his left hip: a square knot, its two ends hanging over his thigh, cut into points, a bell on each.


static func _sash_knot(b) -> void:
	b.paint(Color(1, 1, 1, 0.7), P_SASH)
	var a := M.front_a(1.29, 0.105)
	var kc := M.torso_out(1.29, a, 0.03, 1.0)
	var kn := M.torso_normal(1.29, a, 1.0)
	var bs := Basis(Vector3.UP.cross(kn).normalized() * -1.0, Vector3.UP, kn).orthonormalized()
	_ellipsoid(b, kc, bs.rotated(kn, 0.5), Vector3(0.036, 0.025, 0.019), 8, 14)
	# the loops of the knot's wraps, either side of its middle
	_ellipsoid(b, kc + bs * Vector3(0.026, 0.014, -0.004), bs.rotated(kn, -0.5), Vector3(0.024, 0.014, 0.013), 6, 10)
	_ellipsoid(b, kc + bs * Vector3(-0.024, -0.012, -0.004), bs.rotated(kn, -0.3), Vector3(0.022, 0.013, 0.012), 6, 10)
	b.use(M.skirt_rule())
	for k in 2:
		var len := 0.31 if k == 0 else 0.26
		var a0 := 0.25 + 0.42 * k
		var pts := []
		for i in 15:
			var t := float(i) / 14.0
			var y := 1.275 - len * t
			var aa := a0 + 0.18 * t + 0.08 * sin(t * 2.6 + k)
			var d := 0.0
			var p: Vector3
			# (off the knot over the sash and his hip, then down over the fur of his thigh)
			var hip := M.torso_out(maxf(y, 1.0), M.front_a(maxf(y, 1.0), 0.1 + 0.03 * k), 0.031 + 0.003 * k, 1.0)
			var leg := M.leg_point(1.0, y, aa, 0.027 + 0.004 * k + 0.008 * t)
			p = hip.lerp(leg, smoothstep(1.2, 1.1, y))
			pts.append(p)
		b.group()
		b.paint(Color(1, 1, 1, 0.7), P_SASH)
		var cnt := pts.size()
		b.sweep(pts, Vector3.FORWARD, 8, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var w := lerpf(0.019, 0.03, smoothstep(0.0, 0.7, t)) * (1.0 - smoothstep(0.8, 1.0, t))
			var an := TAU * j / 8.0
			return Vector2(cos(an) * maxf(w, 0.0015), sin(an) * 0.0028), true)
		# the bell at the point
		var tip: Vector3 = pts[cnt - 1]
		var bell := tip + Vector3(0.0, -0.012, 0.004)
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		_ellipsoid(b, bell, Basis(), Vector3(0.0105, 0.0105, 0.0105), 6, 12)
		b.paint(Color(1, 1, 1, 0.5), P_GOLD)
		_ellipsoid(b, bell + Vector3(0, 0.011, 0), Basis(), Vector3(0.0028, 0.0034, 0.0028), 3, 6)
	b.use(M.rule())


# The pan pipes: seven reeds side by side, the tops level, the longest on his right, bound with red cord in two places,
# hanging on a cord round his neck to rest just under the V of his top.
const PIPE_TOP := 1.565
const PIPE_R := 0.0066
const PIPE_GAP := 0.0148
const PIPE_LEN := [0.098, 0.088, 0.079, 0.071, 0.063, 0.056, 0.05]


static func _pipe_d(y: float, x: float) -> float:
	# (resting on the chest hair: the reeds' backs on the tufts' tops)
	return HAIR_BASE + HAIR_CLUMP * 1.15 + PIPE_R + 0.0012


static func _pipes(b) -> void:
	var n := PIPE_LEN.size()
	var xs := []
	for i in n:
		xs.append((float(i) - (n - 1) * 0.5) * PIPE_GAP)
	for i in n:
		var x: float = xs[i]
		var len: float = PIPE_LEN[i]
		var path := []
		for k in 7:
			var y := PIPE_TOP - len * float(k) / 6.0
			path.append(M.torso_front(y, x, _pipe_d(y, x), 1.0))
		b.group()
		b.paint(Color(1, 1, 1, 1), P_REED)
		# (a reed: a tube open at the top, a dark hole down it)
		var cnt := path.size()
		b.sweep(path, Vector3.FORWARD, 10, func(_i: int, j: int) -> Vector2:
			var an := TAU * j / 10.0
			return Vector2(cos(an), sin(an)) * PIPE_R, true)
	# the two bindings: red cord wound across all the reeds
	for yb: float in [PIPE_TOP - 0.011, PIPE_TOP - 0.034]:
		var path := []
		for k in 15:
			var x := lerpf(xs[0] - PIPE_R - 0.002, xs[n - 1] + PIPE_R + 0.002, float(k) / 14.0)
			path.append(M.torso_front(yb, x, _pipe_d(yb, x), 1.0))
		b.group()
		b.paint(Color(1, 1, 1, 1), P_CORD)
		var cnt2 := path.size()
		b.sweep(path, Vector3.UP, 8, func(i: int, j: int) -> Vector2:
			var an := TAU * j / 8.0
			var t := float(i) / (cnt2 - 1)
			var ends := 1.0 - 0.3 * (1.0 - smoothstep(0.0, 0.06, t)) - 0.3 * smoothstep(0.94, 1.0, t)
			return Vector2(cos(an) * 0.0035 * ends, sin(an) * (PIPE_R + 0.0016)), true)
	# the neck cord: from the binding's two ends up over his collarbones, round the back of his neck
	var pts := []
	var lx: float = xs[n - 1] + PIPE_R + 0.002
	var rx: float = xs[0] - PIPE_R - 0.002
	var yb0 := PIPE_TOP - 0.011
	var left := [M.torso_front(yb0, lx, _pipe_d(yb0, lx), 1.0), M.torso_front(1.63, 0.062, hair_lie(1.63, 0.062), 1.0),
			M.torso_front(1.72, 0.07, hair_lie(1.72, 0.07), 1.0), M.torso_front(1.81, 0.078, hair_lie(1.81, 0.078), 1.0),
			neck_at(1.878, 0.011, 0.95),
			neck_at(1.885, 0.0105, 1.7), neck_at(1.882, 0.0105, 2.45)]
	for p in left:
		pts.append(p)
	pts.append(neck_at(1.88, 0.0105, PI))
	var right := [M.torso_front(yb0, rx, _pipe_d(yb0, rx), 1.0), M.torso_front(1.63, -0.062, hair_lie(1.63, -0.062), 1.0),
			M.torso_front(1.72, -0.07, hair_lie(1.72, -0.07), 1.0), M.torso_front(1.81, -0.078, hair_lie(1.81, -0.078), 1.0),
			neck_at(1.878, 0.011, -0.95),
			neck_at(1.885, 0.0105, -1.7), neck_at(1.882, 0.0105, -2.45)]
	right.reverse()
	for p in right:
		pts.append(p)
	var path2 := K.spline(pts, 52)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_CORD)
	b.round_tube(path2, Vector3.FORWARD, 5, func(_t: float) -> float: return 0.0024)


# The gag pouch: a little leather drawstring bag hung from the sash at his back, left of his tail; a pink whoopee
# cushion's neck poking out of it.
static func _pouch(b) -> void:
	var th := 2.42
	var y0 := 1.195
	var c := M.torso_th(y0, th, 0.042, 1.0)
	var n := M.torso_normal(y0, PI * 0.5 - th, 1.0)
	var up := Vector3.UP
	b.paint(Color(1, 1, 1, 1), P_POUCH)
	b.group()
	_lathe(b, c - up * 0.034, up, n, [[0.0, 0.0], [0.016, 0.002], [0.027, 0.012], [0.031, 0.027], [0.029, 0.042],
			[0.021, 0.054], [0.0135, 0.06], [0.0125, 0.064], [0.0165, 0.07], [0.0155, 0.073], [0.0105, 0.071]], 14)
	# the drawstring's tie round the neck and its loop up to the sash
	b.paint(Color(1, 1, 1, 0.5), P_CORD)
	var tie := c + up * 0.029
	var ring := []
	for k in 13:
		var a := TAU * k / 12.0
		var xa := n.cross(up).normalized()
		ring.append(tie + (xa * cos(a) + n * sin(a)) * 0.0138)
	b.group()
	b.round_tube(ring, up, 5, func(_t: float) -> float: return 0.0018, false)
	var top := M.torso_th(1.23, th - 0.02, 0.019, 1.0)
	b.group()
	b.round_tube(K.spline([tie + n * 0.012, tie + n * 0.006 + up * 0.012, top + n * 0.004], 8), n, 5,
			func(_t: float) -> float: return 0.002)
	# the whoopee cushion: its round body inside, only its neck and a pink rim showing at the bag's mouth, the neck
	# flopping out over the edge
	b.paint(Color(1, 1, 1, 1), P_RUBBER)
	var mouth := c + up * 0.036
	_ellipsoid(b, mouth + up * 0.002, Basis(), Vector3(0.0105, 0.004, 0.0105), 5, 10)
	var neck := K.spline([mouth, mouth + up * 0.012 + n * 0.003, mouth + up * 0.02 + n * 0.012, mouth + up * 0.018 + n * 0.022], 10)
	b.group()
	b.round_tube(neck, n, 8, func(t: float) -> float: return lerpf(0.0062, 0.0048, t) * (1.0 + 0.25 * smoothstep(0.8, 1.0, t)))


# ================================================================ the legs: shaggy goat-fur trousers, cloven hooves

# How far the fur stands off the leg: locks in seven columns round each leg, each column a ridge with its own tiers
# (each tier fuller at its hem and tucked in under the next), the columns' hems out of step so no ring runs round the
# leg. Returns [distance, tier (0 at a hem .. 1 just under the next), ridge (1 the lock's middle, 0 between locks)].
static func _shag(side: float, y: float, a: float) -> Array:
	var lk := K.noise2(a * 4.2 + (5.0 if side < 0.0 else 0.0), y * 9.0) - 0.5
	var col := a * 7.0 / TAU + 0.3 * (K.noise2(y * 6.0, side * 3.0 + 11.0) - 0.5)
	var ci := floorf(col)
	var cf := col - ci
	# (Dec 14: each column's tiers get a phase and a length of their own from a hash: the old phase came from smooth noise
	# sampled at cell middles, which bunched near one value, so every column's hems lined up into faint rings round the leg)
	var cm := fposmod(ci, 7.0) + (17.0 if side < 0.0 else 0.0)
	var phase := K.hash1(cm * 7.13 + 0.37)
	var period := 0.068 + 0.022 * K.hash1(cm * 3.71 + 1.9)
	var tier := fposmod(y / period + phase + 0.2 * lk, 1.0)
	var foot := smoothstep(0.5, 0.0, tier) * smoothstep(-0.03, 0.04, tier)
	var ridge := sin(PI * cf)
	var d := 0.0095 + 0.003 * foot * ridge + 0.0028 * ridge + 0.0028 * lk + 0.003 * smoothstep(0.6, 0.25, y)
	return [d, tier, ridge]

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	var sides := 28
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_FUR)
		var rings := []
		var tiers := []
		var y := 1.12
		var ys := []
		while y > 0.205:
			ys.append(y)
			y -= 0.017
		ys.append(0.2)
		for yy: float in ys:
			var ring := []
			var tr := []
			for j in sides:
				var a := PI + TAU * j / sides    # (the seam at the back of the leg)
				var sh := _shag(side, yy, a)
				ring.append(M.leg_point(side, yy, a, float(sh[0])))
				var tier: float = sh[1]
				tr.append(Color(smoothstep(0.45, 0.0, tier), float(sh[2]), smoothstep(0.55, 1.0, tier), 1.0))
			rings.append(ring)
			tiers.append(tr)
		var base: int = b.v.size()
		b.tube(rings, false)
		# (for SHADER: COLOR.r how near a hem (the tips), .g the ridge, .b how near the root under the next tier)
		for i in rings.size():
			for j in sides:
				b.col[base + i * sides + j] = tiers[i][j]
		_fetlock(b, side)
		b.use(_hoof_rule)
		_hoof(b, side)
		b.use(M.rule())
	# the hips: the fur carried up round his seat and his hips into the sash (at his natural waist)
	b.paint(Color(1, 1, 1, 0.6), P_FUR)
	var hrows := []
	for yy: float in [1.232, 1.21, 1.19, 1.17, 1.15, 1.13, 1.11, 1.09, 1.07, 1.05, 1.03, 1.01, 0.99, 0.975, 0.962]:
		hrows.append(yy)
	var hr := []
	for yy: float in hrows:
		var ring := []
		for j in 48:
			var a := TAU * j / 48.0 - PI * 0.5
			var lk := K.noise2(a * 5.0, yy * 9.0) - 0.5
			var d := 0.0045 + 0.007 * smoothstep(1.26, 1.2, yy) + 0.003 * lk * smoothstep(1.26, 1.22, yy)
			ring.append(M.torso_out(yy, a, d, 1.0))
		hr.append(ring)
	b.group()
	b.tube(hr, false)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# The fur flaring out over the hoof (the Pegasus's fetlock, made a goat's: three layers of shaggy locks, longest
# behind, each bulging out as it falls and curling in at its tufted hem).
static func _fetlock(b, side: float) -> void:
	for layer in 3:
		b.group()
		b.paint(Color(float(layer) * 0.33, 1.0 if side > 0.0 else 0.0, 1, 0.3), P_FUR)
		var segs := 24
		var rows := []
		var uvs := []
		var nr := 5
		var ph0 := side * 0.7 + layer * 1.9
		for i in nr + 1:
			var t := float(i) / nr
			var row := []
			var uvr := []
			for j in segs + 1:
				var a := TAU * j / segs
				var behind := 0.5 - 0.5 * cos(a)
				var tufts := pow(0.5 + 0.5 * cos(a * 7.0 + ph0), 1.4)
				var hem := 0.082 - 0.018 * behind - 0.022 * tufts + 0.014 * layer
				var y := lerpf(0.3 - 0.035 * layer, hem, t)
				var bulge := sin(PI * minf(t * 1.1, 1.0)) * 0.016 + 0.006 * tufts * t
				var d := 0.014 + 0.006 * layer + (0.03 + 0.014 * behind + 0.008 * layer) * pow(t, 0.9) + bulge
				d -= 0.01 * smoothstep(0.75, 1.0, t)
				row.append(M.leg_point(side, maxf(y, 0.13), a, d) + Vector3(0.0, y - maxf(y, 0.13), 0.0))
				uvr.append(Vector2(float(j) / segs, t))
			rows.append(row)
			uvs.append(uvr)
		var c := M.leg_center(side, 0.17)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - c.x, 0.0, p.z - c.z), false, uvs)


# The hooves: rigid on the foot (the toes' share given to the foot, so a hoof never creases).
static func _hoof_rule(p: Vector3) -> Dictionary:
	var w := M.body_weights(p)
	var out := {}
	for k in w:
		var key := str(k).replace("toes.", "foot.")
		out[key] = float(out.get(key, 0.0)) + float(w[k])
	return out


# A cloven hoof: two toes side by side with a cleft between them, each a D in section (flat sole, the wall sloping in
# over a domed top), rounded at the toe; a heel bulb behind joining them, under the fetlock's fur.
const HOOF_Z0 := -0.122
const HOOF_Z1 := 0.088


static func _hoof(b, side: float) -> void:
	var x0 := M.HIP_X * side
	b.paint(Color(1, 1, 1, 1), P_HOOF)
	for toe: float in [-1.0, 1.0]:
		b.group()
		var cx := x0 + toe * 0.0245
		var rings := []
		var n := 12
		for i in n + 1:
			var t := float(i) / n
			var z := lerpf(-0.08, HOOF_Z1, 0.5 - 0.5 * cos(PI * t))
			# (wide through the middle, rounding off at both ends; the toe a little pointed and turned in)
			var u := (z + 0.08) / (HOOF_Z1 + 0.08)
			var w := 0.0255 * sqrt(maxf(1.0 - pow(2.0 * u - 1.0, 2.0) * (0.6 if u < 0.5 else 1.0), 0.0)) + 0.0008
			var h := lerpf(0.08, 0.024, smoothstep(0.1, 1.0, u)) * (0.55 + 0.45 * sqrt(clampf(w / 0.0255, 0.0, 1.0)))
			var inward := -toe * 0.004 * smoothstep(0.5, 1.0, u)
			var ring := []
			for j in 12:
				var a := TAU * j / 12.0
				var ca := cos(a)
				var sa := sin(a)
				var yy := 0.002 + (h - 0.002) * pow(maxf(sa, 0.0), 0.55)
				# (the cleft side flatter: the two toes meet along a straight line)
				var xs := ca * w
				if signf(ca) == -toe:
					xs *= 0.7
				ring.append(Vector3(cx + xs + inward, yy, z))
			rings.append(ring)
		b.tube(rings, true)
	# the heel bulb
	b.group()
	b.blob(Vector3(x0, 0.045, -0.088), 6, 12, func(d: Vector3) -> Vector3:
		var r := Vector3(0.036, 0.042, 0.034) * d
		if r.y < -0.043:
			r.y = -0.043
		return r)


# ================================================================ his wings: demon_wings.gd's mesh, his own skins

const WING_POS := Vector3(0.12, 1.71, -0.2)
const WING_SCALE := 0.86


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mats := _wing_materials()
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_POS.x * side, WING_POS.y, WING_POS.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = DemonWings.mesh(side)
		mi.scale = Vector3.ONE * WING_SCALE
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
	return n


static func _wing_materials() -> Array:
	if not _cache.has("wing_mats"):
		var out := []
		for code in [WING_SKIN, WING_BONE]:
			var sh := Shader.new()
			sh.code = code.replace("$COMMON", COMMON)
			var m := ShaderMaterial.new()
			m.shader = sh
			out.append(m)
		_cache["wing_mats"] = out
	return _cache["wing_mats"]


const COMMON := """
uint hu(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
float hi(ivec3 c) { return float(hu(uvec3(c)) & 16777215u) / 16777215.0; }
float n3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hi(i), hi(i + ivec3(1, 0, 0)), f.x), mix(hi(i + ivec3(0, 1, 0)), hi(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(hi(i + ivec3(0, 0, 1)), hi(i + ivec3(1, 0, 1)), f.x), mix(hi(i + ivec3(0, 1, 1)), hi(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
"""

# The membrane: moss green veined like a leaf (a midrib along each panel, side veins running out to the edge),
# warming to russet toward the trailing edge, a soft green-gold glow where light comes through it.
const WING_SKIN := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;
const vec3 MOSS = vec3(0.24, 0.33, 0.15);
const vec3 DARK = vec3(0.08, 0.11, 0.05);
const vec3 RUSSET = vec3(0.47, 0.24, 0.12);
const vec3 THROUGH = vec3(0.55, 0.6, 0.2);
varying vec2 pv;
varying float thin;
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
$COMMON
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	vec3 c = mix(DARK, MOSS, smoothstep(0.0, 0.4, thin)) * (0.86 + 0.22 * n3(vec3(pv.x * 9.0, across * 7.0, panel * 3.0)));
	c = mix(c, RUSSET, smoothstep(0.62, 0.97, pv.x) * 0.75);
	// the leaf's veins: a midrib down the panel, side veins slanting out from it (faded where they would shimmer)
	float mid = abs(across - 0.5);
	float side = fract((pv.x * 7.0 - mid * 2.2) + panel * 0.37);
	float sv = 1.0 - smoothstep(0.0, 0.06, abs(side - 0.5) - 0.44);
	float mr = 1.0 - smoothstep(0.008, 0.02, mid);
	float fw = fwidth(pv.x * 7.0);
	float veins = max(sv * 0.7, mr) * (1.0 - smoothstep(0.15, 0.5, fw));
	c = mix(c, c * 0.62, veins * smoothstep(0.1, 0.4, thin));
	ALBEDO = L(c);
	ROUGHNESS = 0.6;
	SPECULAR = 0.35;
	BACKLIGHT = L(THROUGH) * thin * 0.45;
}
"""

# The bones: horn, ridged like his crown; the claws (the mesh's pale ones) gold.
const WING_BONE := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
varying vec4 vc;
void vertex() {
	lp = VERTEX;
	vc = COLOR;
}
$COMMON
void fragment() {
	vec3 c;
	float rough;
	float metal = 0.0;
	if (vc.r > 0.4) {
		c = vec3(0.86, 0.66, 0.22);
		rough = 0.3;
		metal = 0.5;
	} else {
		float rg = 0.5 + 0.5 * sin(length(lp) * 160.0);
		rg = mix(rg, 0.5, smoothstep(0.3, 1.0, fwidth(length(lp) * 160.0)));
		c = mix(vec3(0.38, 0.29, 0.2), vec3(0.62, 0.52, 0.38), 0.4 + 0.4 * rg) * (0.9 + 0.2 * n3(lp * 60.0));
		rough = 0.5;
	}
	ALBEDO = L(c);
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.5;
}
"""


# ================================================================ the material

static func material(skin: String) -> ShaderMaterial:
	# (a Color sent to a vec3 uniform arrives linearised: send it as seen, the shader turns it linear once)
	var params := {"skin_col": Color(skin).linear_to_srgb()}
	for k in PALETTE:
		if k != "skin":
			params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()
	return K.material("pan_trickster_body", "shader_type spatial;\nrender_mode diffuse_burley, cull_disabled;\n" + _code(), params)


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var xs := []
	var ys := []
	for e in LAPEL:
		xs.append("%.4f" % e[0])
		ys.append("%.4f" % e[1])
	var consts := "const float LAP_X[%d] = float[%d](%s);\nconst float LAP_Y[%d] = float[%d](%s);\n" % [LAPEL.size(), LAPEL.size(),
			", ".join(xs), LAPEL.size(), LAPEL.size(), ", ".join(ys)]
	consts += "float lapel_x(float y) {\n\tfloat x = LAP_X[0];\n\tfor (int i = 0; i < %d; i++) { if (y < LAP_Y[i]) { float k = clamp((y - LAP_Y[i]) / (LAP_Y[i + 1] - LAP_Y[i]), 0.0, 1.0); x = mix(LAP_X[i], LAP_X[i + 1], k); } }\n\treturn x;\n}\n" % (LAPEL.size() - 1)
	consts += "const float SLEEVE_X = %.4f;\n" % SLEEVE_X
	var code := SHADER.replace("$COMMON", COMMON).replace("$CONSTS", consts)
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 gi_col; uniform vec3 gi_dark_col; uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 leaf_col;
uniform vec3 sash_col; uniform vec3 sash_dark_col; uniform vec3 wrap_col; uniform vec3 wrap_dark_col;
uniform vec3 fur_col; uniform vec3 fur_dark_col; uniform vec3 fur_tip_col; uniform vec3 hoof_col;
uniform vec3 reed_col; uniform vec3 reed_dark_col; uniform vec3 cord_col; uniform vec3 leather_col; uniform vec3 rubber_col;
uniform vec3 chest_col; uniform vec3 chest_dark_col; uniform vec3 chest_tip_col;
varying vec3 rp;
varying float part;
varying vec4 vc;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vc = COLOR;
}
$COMMON
$CONSTS
float aa(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float lin(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }

vec3 skin(vec3 p) {
	vec3 c = skin_col * (0.985 + 0.03 * n3(p * 140.0));
	return c;
}

// cotton canvas: a fine weave, faded where it would shimmer
float weave(vec3 p) {
	float w = 0.5 + 0.25 * sin(p.x * 1400.0 + p.z * 900.0) + 0.25 * sin(p.y * 1400.0);
	return mix(w, 0.5, smoothstep(0.3, 1.0, length(fwidth(p)) * 600.0));
}

// harlequin: diamonds across a band (q.x across 0..w, q.y along), gold and leaf green, fine dark seams, gold piping
vec3 harlequin(vec2 q, float w, out float pipe) {
	float u = (q.x - w * 0.5) / (w * 0.5);
	float v = q.y / (w * 0.55);
	vec2 dd = vec2(v + u, v - u) * 0.5;
	vec2 cell = floor(dd);
	float chk = mod(cell.x + cell.y, 2.0);
	vec2 f = fract(dd) - 0.5;
	float seam = 0.5 - max(abs(f.x), abs(f.y));
	vec3 c = chk > 0.5 ? gold_col : leaf_col;
	c *= 0.95 + 0.08 * n3(vec3(q * 900.0, 1.0));
	c = mix(c, gi_dark_col, lin(seam, 0.03) * 0.6);
	pipe = smoothstep(0.0024, 0.0012, q.x) + smoothstep(w - 0.0024, w - 0.0012, q.x);
	return mix(c, gold_dark_col * 1.4, clamp(pipe, 0.0, 1.0));
}

// One layer of curls: each jittered cell a loop winding in over most of a turn (a C to a 6, never a closed ring),
// kept where the cell's own number is under the density. x stroke, y its tone.
vec2 curl_layer(vec2 u, float dens, int sd0) {
	vec2 iu = floor(u);
	float stroke = 0.0;
	float tone = 0.5;
	for (int yy = -1; yy <= 1; yy++) {
		for (int xx = -1; xx <= 1; xx++) {
			ivec2 cc = ivec2(iu) + ivec2(xx, yy);
			if (hi(ivec3(cc, sd0)) > dens + 0.04) {
				continue;
			}
			vec2 jp = vec2(cc) + 0.2 + 0.6 * vec2(hi(ivec3(cc, sd0 + 1)), hi(ivec3(cc, sd0 + 2)));
			float sd = hi(ivec3(cc, sd0 + 3));
			vec2 dq = u - jp;
			// (half of them wind the other way)
			float ang = atan(dq.y, dq.x) / 6.2832 * (sd > 0.5 ? 1.0 : -1.0);
			float t = fract(ang + sd * 7.0);
			float span = 0.62 + 0.3 * hi(ivec3(cc, sd0 + 4));
			float r = (0.52 + 0.16 * sd) * (1.0 - 0.45 * t);
			float w = 0.15 * (1.0 - 0.4 * t);
			float s = (1.0 - smoothstep(w * 0.4, w, abs(length(dq) - r)))
					* smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(span - 0.08, span, t));
			if (s > stroke) {
				stroke = s;
				tone = sd;
			}
		}
	}
	return vec2(stroke, tone);
}

// his chest hair (pan_trickster.gd's hair_amount and tuft, in COLOR): tight curls, two layers of them crossing, each
// a loop winding in over most of a turn, packed solid where the mat is, thinning to scattered curls on the skin round
// it (the halo); darker down in the creases between the tufts. Far off the curls blend into their average.
vec4 chest_hair(vec3 p, float mat, float tuft, float halo, out float rough) {
	vec2 u = vec2(p.x, p.y) / 0.0042;
	vec2 wv = vec2(n3(vec3(u * 0.3, 3.0)), n3(vec3(u * 0.3, 9.0)));
	u += 0.9 * wv - 0.45;
	float dens = max(mat, halo * 0.7);
	vec2 a = curl_layer(u, dens, 14);
	// (the second layer smaller, turned and shifted: no lattice shows through)
	vec2 u2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * u * 1.37 + vec2(3.3, 7.1);
	vec2 b2 = curl_layer(u2, dens * 0.85, 24);
	float stroke = max(a.x, b2.x * 0.9);
	float tone = a.x >= b2.x * 0.9 ? a.y : b2.y;
	float far_c = smoothstep(0.3, 0.9, fwidth(u.x));
	stroke = mix(stroke, 0.35, far_c);
	tone = mix(tone, 0.5, far_c);
	float pelt = smoothstep(0.3, 0.8, mat);
	float cov = max(pelt, stroke * smoothstep(0.0, 0.2, dens));
	cov = mix(cov, max(pelt, 0.5 * dens), far_c);
	vec3 deep = mix(chest_dark_col, chest_col, 0.15 + 0.7 * tuft);
	vec3 lit = mix(chest_col, chest_tip_col, 0.15 + 0.45 * tuft) * (0.8 + 0.4 * tone);
	vec3 col = mix(deep, lit, stroke);
	col *= 0.9 + 0.2 * n3(p * 900.0);
	rough = mix(0.82, 0.6, stroke);
	return vec4(col, cov);
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.55;
	float spec = 0.35;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	float ax = abs(rp.x);
	if (part < 0.5) {
		c = skin(rp);
	} else if (part < 1.5) {
		if (vc.a > 0.9) {
			// ---- the torso: forest-green canvas, open down his front to the sash; the chest hair there; the hips under
			// the fur
			c = gi_col * (0.93 + 0.1 * weave(rp)) * (0.94 + 0.08 * n3(rp * 30.0));
			rough = 0.85;
			spec = 0.25;
			bool bare = rp.y > 1.912 || (rp.z > 0.0 && ax < lapel_x(rp.y) - 0.003 && rp.y > 1.37);
			if (bare) {
				c = skin(rp);
				rough = 0.55;
				spec = 0.35;
				if (vc.b > 0.0) {
					float hr;
					vec4 h = chest_hair(rp, vc.r, vc.g, vc.b, hr);
					c = mix(c * (1.0 - 0.12 * vc.b), h.rgb, h.a);
					rough = mix(rough, hr, h.a);
					spec = mix(spec, 0.22, h.a);
				}
			}
			if (rp.y < 1.21) {
				c = fur_col * (0.8 + 0.3 * n3(rp * vec3(300.0, 60.0, 300.0)));
				rough = 0.9;
			}
		} else if (vc.a > 0.45) {
			// ---- an arm: the cap sleeve cut into jester's points (a harlequin band along its edge); bare beyond, the
			// wraps' cloth painted from the wrist on over the hand
			float phi = atan(rp.z + 0.004, rp.y - 1.825);
			float zig = 0.026 * abs(fract(phi / 6.2832 * 7.0 + 0.25) * 2.0 - 1.0);
			float edge = SLEEVE_X - 0.026 + zig - ax;
			c = skin(rp);
			if (edge > 0.0) {
				c = gi_col * (0.93 + 0.1 * weave(rp));
				rough = 0.85;
				spec = 0.25;
				if (edge < 0.022) {
					float pipe;
					c = harlequin(vec2(edge, phi * 0.06), 0.022, pipe);
					rough = 0.6;
				}
			}
		} else {
			// ---- a hand: wrapped over the palm and the back to the knuckles, the fingers free
			c = skin(rp);
			if (ax < 1.071) {
				float sp = fract(ax / 0.016 + atan(rp.z, rp.y - 1.82) / 6.2832);
				c = wrap_col * (0.92 + 0.1 * n3(rp * 500.0));
				c = mix(c, wrap_dark_col, lin(sp - 0.5, 0.06) * 0.6);
				rough = 0.9;
				spec = 0.2;
			}
		}
	} else if (part < 2.5) {
		float pipe;
		c = harlequin(UV, 0.034, pipe);
		rough = mix(0.6, 0.35, pipe);
		metal = 0.3 * pipe;
	} else if (part < 3.5) {
		// ---- the sash: marigold silk-cotton, soft folds and a sheen along them; darker in the knot's creases
		float f = n3(vec3(rp.x * 40.0, rp.y * 160.0, rp.z * 40.0));
		c = mix(sash_dark_col, sash_col, 0.65 + 0.35 * f);
		float st = 0.5 + 0.5 * sin(rp.y * 900.0 + rp.x * 200.0);
		st = mix(st, 0.5, smoothstep(0.3, 1.0, fwidth(rp.y * 900.0)));
		c *= 0.94 + 0.08 * st;
		rough = 0.55;
		spec = 0.45;
	} else if (part < 4.5) {
		// ---- the forearm wraps: cream cloth wound in a spiral, each turn's edge a soft shadow
		float phi = atan(rp.z + 0.004, rp.y - 1.825);
		float sp = fract(ax / 0.019 + phi / 6.2832);
		c = wrap_col * (0.92 + 0.1 * n3(rp * 500.0));
		c = mix(c, wrap_dark_col, smoothstep(0.7, 0.98, sp) * 0.8);
		c *= 1.0 + 0.12 * smoothstep(0.15, 0.0, sp);
		rough = 0.9;
		spec = 0.2;
	} else if (part < 5.5) {
		// ---- gold: the bells, polished
		c = gold_col * (0.9 + 0.15 * n3(rp * 400.0));
		rough = 0.25;
		metal = 0.65;
		spec = 0.6;
		emit += L(gold_col) * 0.03;
	} else if (part < 6.5) {
		// ---- the reeds: cane, a node ring part way down each, the open tops dark inside
		c = mix(reed_dark_col, reed_col, 0.75 + 0.25 * n3(vec3(UV.x * 20.0, rp.y * 600.0, 2.0)));
		float st = 0.5 + 0.5 * sin(UV.x * 6.2832 * 9.0);
		c *= 0.93 + 0.08 * st;
		c = mix(c, reed_dark_col * 0.8, lin(UV.y - 0.62, 0.025) * 0.8);
		rough = 0.4;
		spec = 0.45;
	} else if (part < 7.5) {
		// ---- cord: red, twisted
		float tw = fract(UV.y * (vc.a < 0.75 ? 160.0 : 6.0) + UV.x * 2.0);
		tw = mix(tw, 0.5, smoothstep(0.3, 1.0, fwidth(UV.y * 160.0)));
		c = cord_col * (0.75 + 0.35 * smoothstep(0.0, 0.5, tw) * smoothstep(1.0, 0.5, tw));
		rough = 0.8;
		spec = 0.25;
	} else if (part < 8.5) {
		// ---- goat fur: locks hanging in tiers, dark at their roots under the tier above, lighter at the tips; strands
		// running down them, waving a little; dark partings between the locks (the legs carry their tiers in COLOR)
		float a = UV.x;
		float wave = 0.1 * sin(rp.y * 30.0 + a * 20.0) + 0.25 * n3(vec3(rp.y * 8.0, a * 6.0, 1.0));
		float lk = a * 34.0 + wave;
		float lid = floor(lk);
		float lf = fract(lk);
		float seed = hi(ivec3(int(lid), rp.x > 0.0 ? 1 : 2, 5));
		float tip;
		float root;
		float ridge = 1.0;
		if (vc.a > 0.9) {
			tip = vc.r;
			root = vc.b;
			ridge = vc.g;
		} else if (vc.a > 0.4) {
			float tier = fract(rp.y / (0.062 + 0.02 * seed) + 0.3 * (n3(vec3(a * 26.0, rp.y * 9.0, 0.0)) - 0.5) + seed * 3.7);
			tip = smoothstep(0.45, 0.0, tier);
			root = smoothstep(0.55, 1.0, tier);
		} else {
			// (a fetlock layer: the tips toward its hem)
			tip = smoothstep(0.4, 1.0, UV.y);
			root = smoothstep(0.3, 0.0, UV.y);
		}
		// (strands: straight fine lines down each lock, every one its own tone, a little lighter or darker along it)
		float sid = floor(lk * 7.0);
		float strands = hi(ivec3(int(sid), rp.x > 0.0 ? 3 : 4, 9)) * 0.7 + 0.3 * n3(vec3(sid * 1.7, rp.y * 60.0, 2.0));
		strands = mix(strands, 0.5, smoothstep(0.25, 0.8, fwidth(lk * 7.0)));
		float part_l = mix(1.0, 0.5 + 0.5 * sin(lf * 3.1416), smoothstep(0.6, 0.2, fwidth(lk)));
		vec3 fc = mix(fur_col, fur_tip_col, tip * 0.45) * (0.84 + 0.28 * seed) * (0.78 + 0.44 * strands);
		fc = mix(fc, fur_dark_col, root * 0.38);
		fc *= (0.8 + 0.2 * part_l) * (0.72 + 0.28 * ridge);
		c = fc;
		rough = 0.9;
		spec = 0.18;
	} else if (part < 9.5) {
		// ---- the hooves: dark glossy horn, fine growth rings round them, a paler toe
		float rg = 0.5 + 0.5 * sin(rp.y * 900.0);
		rg = mix(rg, 0.5, smoothstep(0.3, 1.0, fwidth(rp.y * 900.0)));
		c = hoof_col * (0.85 + 0.25 * rg) * (0.9 + 0.2 * n3(rp * 200.0));
		c = mix(c, hoof_col * 1.9, smoothstep(0.03, 0.07, rp.z) * 0.35);
		rough = 0.32;
		spec = 0.55;
	} else if (part < 10.5) {
		// ---- the pouch: soft tan leather, scuffed
		c = leather_col * (0.82 + 0.3 * n3(rp * 260.0));
		rough = 0.7;
		spec = 0.3;
	} else {
		// ---- the whoopee cushion: pink rubber
		c = rubber_col * (0.95 + 0.06 * n3(rp * 300.0));
		rough = 0.3;
		spec = 0.5;
	}
	ALBEDO = L(clamp(c, 0.0, 1.0));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = emit;
}
"""
