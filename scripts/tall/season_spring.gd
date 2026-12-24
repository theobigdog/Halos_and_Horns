# Mother Nature, the Spring of the Four Seasons (an angel; Ted's pick, Dec 8: "Mother Nature as Spring, Summer, Autumn,
# Winter"; concepts in tools/previews/concepts/beasts/mother_nature_*.png, mood only). Gentle and radiant, with whimsy:
#   - head (season_spring_head.gd): fair, rosy, serene; soft green eyes, a painted leaf at each eye's corner, long
#     chestnut hair from a centre parting warming to honey, a sprig of blossom tucked behind her left ear;
#   - a fitted green bodice (the figure's torso, painted: SHADER): rows of overlapping leaves over the bust, a gold rim on
#     the sweetheart neckline, a cream stomacher embroidered with a gold vine below; a fine gold choker with a cherry
#     blossom at its front; leaf sleeves over each shoulder (rows of leaves over a row of pale petals) with blossoms at
#     their roots and a little blue butterfly resting on her right shoulder; gold vines twining round her forearms, leaves
#     on them; a fine living green vine up each arm from the wrist to under the sleeve (Dec 10), tiny leaves, buds, blossoms;
#   - a slim gold belt engraved with a running vine, a primrose and a cherry blossom at its front; under it an overskirt
#     like an upturned flower: long green leaves under a layer of broad cream-gold petals;
#   - a long gown of spring green deepening to moss at the hem, a cream front panel with a gold vine climbing it, a meadow
#     of tiny painted flowers thickening toward the hem, a fringe of grass blades along the hem stirring in a breeze (the
#     shader, from TIME); four leafy vines climbing the gown from the floor to under the overskirt, flowering as they go;
#   - legs in pale green stockings and gold slippers, hidden by the gown (gown_modifier.gd keeps the knees in);
#   - crown (crown()): her own wreath of spring: a twined vine round her head, leaves, cherry, primrose, violet and apricot
#     blossoms, buds, a lemon-yellow butterfly resting on it, a fine gold halo floating over it;
#   - wings (wings()): wings of layered petals and leaves in span sections (Arm, Forearm, Hand) for the articulated wing
#     system (built as rising_phoenix.gd's, rounder): green leaves over the arm and along the leading edge (a vine), pale
#     blush-tipped petals for the flight feathers, notched like cherry petals, a few blossoms at the wrist.
# Her figure is tall_figure.gd's (F): everything on the body is placed with F's surface helpers and skinned by F.rule;
# the gown, overskirt and vines by F.skirt_rule. Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her
# left, the T-pose), skinned by K's Bag. One shader paints the body from each vertex's rest position and part id; the
# leaves, petals, blossoms, vines and butterflies everywhere are the head's FLORA_SHADER.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/season_spring_head.gd")
const NAME := "SeasonSpring"
const LABEL := "Mother Nature"
const ROLE := "angel"
const CROWN := "spring_wreath"
const CROWN_LABEL := "Wreath of spring"

# Her crouch (TallRig.crouch): a sinking curtsey (the Tree-topper's, the Storm Seraph's, the Rising Phoenix's): the thighs
# come forward only 22 degrees, so the knees stay inside the gown; the hips drop as far as the bent legs shorten, feet flat.
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -22.0], "upperleg.r": [Vector3.RIGHT, -22.0],
		"lowerleg.l": [Vector3.RIGHT, 50.0], "lowerleg.r": [Vector3.RIGHT, 50.0],
		"foot.l": [Vector3.RIGHT, -28.0], "foot.r": [Vector3.RIGHT, -28.0],
		"spine": [Vector3.RIGHT, 14.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -14.0],
	},
	"drop": 0.095,
}

# How much of the walk / run / sprint swing her legs keep under the floor-length gown (gown_modifier.gd), standing and
# crouched: about a third of the knee's bend at most, or a slipper showed through the hem behind her as she sprinted.
const LEG_SWING := {
	"keep": {"upperleg.l": 0.36, "upperleg.r": 0.36, "lowerleg.l": 0.3, "lowerleg.r": 0.3},
	"crouched": {"upperleg.l": 0.1, "upperleg.r": 0.1, "lowerleg.l": 0.04, "lowerleg.r": 0.04},
}

# Colours as seen (the shaders turn them linear). Her skin is her head's (H.PALETTE).
const PALETTE := {
	"skin": "#f9e1d2", "gilt": "#ecc95e",
	"gold": "#e3b94e", "gold_dark": "#7a5a18", "gold_hi": "#fff2c0",
	"green": "#5e9a3e", "green_deep": "#2c5528", "green_light": "#a8d070", "moss": "#3f6e2e",
	"cream": "#f2e6bc", "cream_dark": "#cdb67c",
	"cherry": "#f7c3d0", "primrose": "#f8e07a", "violet": "#c09ce6", "leaf": "#6aa63a",
	"stockings": "#d4e4ae",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_GOLD := 1.0       # gold: COLOR.a says which (A_*); UV across / along it
const P_BODICE := 2.0     # the torso: the green bodice below the neckline, skin above
const P_GOWN := 3.0
const P_STOCK := 5.0

const A_VINE := 0.6       # the gold vines round her forearms
const A_BELT := 0.4
const A_SLIPPER := 0.2
const A_RIM := 0.1        # the choker

static var _cache := {}


# ================================================================ the pieces Characters asks for

# Her neckline: a soft sweetheart scoop (its lowest point at her middle, its half width where it rises, its shape).
const NECK_V := [1.692, 0.102, 2.4]


static func _figure() -> void:
	F.use_cup(F.CUP_C)
	F.use_open(NECK_V[0], NECK_V[1], NECK_V[2])


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	_figure()
	_add(sk, slot, role, skin_hex)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "Spring_Body", _body_mesh(), material(skin, false))
			# (the skin above the neckline: its own piece taking no shadows, as her head's neck does (F.split_bare))
			K.put(sk, "Spring_Bare", _bare_mesh(), material(skin, false, true))
			K.put(sk, "Spring_Gold", _gold_mesh(), material(skin, true))
			K.put(sk, "Spring_Sleeves", _sleeves_mesh(), H.flora_material())
		"lower":
			K.put(sk, "Spring_Gown", _gown_mesh(), material(skin, true))
			K.put(sk, "Spring_Legs", _legs_mesh(), material(skin, false))
			K.put(sk, "Spring_Overskirt", _overskirt_mesh(), H.flora_material())
			var gown: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			gown.keep = LEG_SWING["keep"]
			gown.crouched = LEG_SWING["crouched"]
			gown.name = "Gown"
			sk.add_child(gown)   # (before the rig's crouch: it softens the animation's swing, not the crouch)


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ the body: bodice (torso), arms, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the torso, one piece: the figure's fitted-cloth surface; the shader paints the bodice and the skin above it
	b.paint(Color(PALETTE["green"]), P_BODICE)
	F.torso(b, 48, 1.0)
	# bare arms and hands (the figure's); the arm's root painted as the torso, so the bodice carries on over the shoulder
	# under the leaf sleeve
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(PALETTE["skin"]), P_SKIN)
		F.arm(b, side, P_BODICE)
		b.group()
		F.hand(b, side)
	var both := F.split_bare(F.true_normals(b, b.commit(), true), P_BODICE, NECK_V)
	_cache["body"] = both[0]
	_cache["bare"] = both[1]
	return _cache["body"]


static func _bare_mesh() -> ArrayMesh:
	if not _cache.has("bare"):
		_body_mesh()
	return _cache["bare"]


# ================================================================ gold: forearm vines, belt, choker

# A gold vine twining up her forearm: from the wrist (VINE_X1) toward the elbow (VINE_X0), TURNS times round, a fine
# tendril curl at each end. Leaves grow from it (_vine_leaves, in the sleeves' flora mesh).
const VINE_X0 := 0.735
const VINE_X1 := 0.95
const VINE_TURNS := 1.6
const VINE_N := 44


static func _vine_at(side: float, t: float, d := 0.0045) -> Vector3:
	var x := lerpf(VINE_X1, VINE_X0, t)
	var phi := 0.6 + TAU * VINE_TURNS * t * side
	return F.arm_point(side, x, phi, d)


static func _arm_vine(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_VINE), P_GOLD)
	var path := []
	for i in VINE_N:
		path.append(_vine_at(side, float(i) / (VINE_N - 1)))
	b.round_tube(path, Vector3.UP, 6, func(t: float) -> float: return 0.0032 * (0.55 + 0.45 * smoothstep(0.0, 0.08, t) * smoothstep(1.0, 0.9, t)), true)


static func _belt(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_BELT), P_GOLD)
	var belt := []
	var segs := 64
	for yg in [[-0.013, 0.005], [-0.0105, 0.0095], [0.0105, 0.0095], [0.013, 0.005]]:
		belt.append(F.torso_ring(F.WAIST_Y + float(yg[0]), segs, float(yg[1]), 1.0))
	b.tube(belt, false)


# Her choker: a fine gold band round her neck where the head meets the body (it also covers that join); a cherry
# blossom at its front (in the sleeves' flora mesh).
const CHOKER_Y := 1.921


static func _neck_at(y: float) -> Vector3:
	var r := maxf(K.curve(H.NECK, y), F.neck_skin_r(y))
	return Vector3(r, F.neck_zc(y), r * 1.05)


static func _choker(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	var rings := []
	for e in [[-0.0085, 0.0004], [-0.0068, 0.0028], [0.0068, 0.0028], [0.0085, 0.0004]]:
		var y := CHOKER_Y + float(e[0])
		var n := _neck_at(y)
		var ring := []
		for j in 49:
			var a := TAU * j / 48.0
			ring.append(Vector3(sin(a) * (n.x + float(e[1])), y, n.y + cos(a) * (n.z + float(e[1]))))
		rings.append(ring)
	b.tube(rings, false)


static func _gold_mesh() -> ArrayMesh:
	if _cache.has("gold"):
		return _cache["gold"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		_arm_vine(b, side)
	_belt(b)
	_cache["gold"] = b.commit()
	return _cache["gold"]


# ================================================================ leaf sleeves over the shoulders (flora)

# Rows of leaves draping over each shoulder cap, laid like scales: [where along the arm they root (x out from her middle),
# length, how far round from the top they spread either way (radians), count, how high the row stands off the arm, kind,
# shape, tone]. The inner rows lie over the outer (their tips over the next row's roots), so they stand off further. The
# outermost row is pale petals peeping out under the leaves: a flutter sleeve.
const SLEEVE := [
	[0.17, 0.1, 1.2, 7, 0.03, H.FK_LEAF, 3, 0.8],
	[0.205, 0.11, 1.5, 8, 0.021, H.FK_LEAF, 3, 0.45],
	[0.24, 0.112, 1.8, 9, 0.012, H.FK_BIG, 1, 1.0],
]


static func _sleeves_mesh() -> ArrayMesh:
	if _cache.has("sleeves"):
		return _cache["sleeves"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		for ri in SLEEVE.size():
			var r: Array = SLEEVE[ri]
			var cnt: int = r[3]
			var spread: float = r[2]
			var shape: int = r[6]
			for i in cnt:
				var f := (float(i) + 0.5) / cnt
				var phi0 := lerpf(-spread, spread, f)
				var x0: float = r[0]
				var len: float = float(r[1]) * (1.0 - 0.18 * absf(phi0) / 1.9)
				var stand: float = r[4]
				var hw_a := spread * 2.0 / cnt * (0.7 if shape == 3 else 0.62)
				var seed := K.hash1(i * 3.7 + ri * 13.1 + side * 5.0)
				var lift := 0.0006 * float(i % 2)
				var tone: float = float(r[7]) * (0.85 + 0.3 * seed)
				H.vane(b, func(u: float, v: float) -> Vector3:
					var w := H.vane_w(u, shape)
					var d := lerpf(0.004, stand, smoothstep(0.0, 0.35, u)) + 0.012 * u * u + 0.004 * absf(v) * w + lift
					return F.arm_point(side, x0 + len * u, phi0 + hw_a * w * v + 0.06 * u * u * signf(phi0), d),
						5, 2, func(p: Vector3) -> Vector3: return p - F.arm_center(side, absf(p.x)), float(r[5]), seed, len, tone, 1.0, f)
		# blossoms at the sleeve's root, in front: a cherry blossom and a bud on each, a primrose on her left
		var c0 := F.arm_point(side, 0.168, 0.55, 0.036)
		var n0 := (c0 - F.arm_center(side, 0.168)).normalized()
		H.blossom(b, c0, (n0 + Vector3(0, 0, 0.5)).normalized(), 0.02, H.FLOWER_CHERRY, 0.2 + side * 0.1, 0.3)
		var c1 := F.arm_point(side, 0.178, 1.05, 0.03)
		H.blossom(b, c1, (c1 - F.arm_center(side, 0.178)).normalized(), 0.008, H.FLOWER_CHERRY, 0.45, 2.2)
		if side > 0.0:
			var c2 := F.arm_point(side, 0.19, 0.05, 0.034)
			H.blossom(b, c2, (c2 - F.arm_center(side, 0.19)).normalized(), 0.016, H.FLOWER_PRIMROSE, 0.7, 0.25)
		_vine_leaves(b, side)
		_arm_greenery(b, side)
	# a little blue butterfly resting on her right shoulder's leaves, facing forward
	var bc := F.arm_point(-1.0, 0.212, 0.15, 0.05)
	var bn := (bc - F.arm_center(-1.0, 0.215)).normalized()
	H.butterfly(b, bc, Vector3(0.25, 0.0, 1.0), bn, 0.052, 0.0, 0.31)
	_belt_blooms(b)
	_cache["sleeves"] = b.commit()
	return _cache["sleeves"]


# Leaves along each forearm's gold vine: small, alternating sides, pointing on along it toward the elbow.
static func _vine_leaves(b, side: float) -> void:
	for k in 6:
		var t := 0.1 + 0.8 * float(k) / 5.0
		var p := _vine_at(side, t)
		var p2 := _vine_at(side, t + 0.02)
		var tg := (p2 - p).normalized()
		var x := lerpf(VINE_X1, VINE_X0, t)
		var out := (p - F.arm_center(side, x)).normalized()
		var sd := 1.0 if k % 2 == 0 else -1.0
		var dir := (tg + tg.cross(out) * sd * 0.9).normalized()
		H.leaf(b, p + out * 0.0015, dir, out, 0.026, 0.0075, 0.55 + 0.1 * k, K.hash1(k * 1.7 + side), 0.04,
				func(q: Vector3) -> Vector3: return _off_arm(side, q, 0.0045))


# ---------------------------------------------------------------- living vines up her arms
# (Ted, Dec 10: "some 'greenery' added to the skin? Maybe some tiny vines or something going up the arms") A fine green
# vine on each arm from the wrist to under the leaf sleeve: on the forearm it winds with the gold vine half a turn behind
# it (the same pitch, so the two never cross), easing to a looser wind up the upper arm; tiny leaves alternating along
# it, two or three buds and small blossoms, a few curling tendrils. In the sleeves' flora mesh (the flora shader's stem,
# leaf and blossom), skinned by F.rule like the arm under it. Nothing but the stem in the elbow's crease (its front, where
# it folds), and nothing on the upper arm's inner side, which lies against her when her arms hang.
const GVINE_X0 := 0.3         # its top, tucked under the sleeve's petals
const GVINE_X1 := 0.962       # its foot, at the wrist
const GVINE_UP := 0.55        # the upper arm's wind, as a share of the forearm's
const GVINE_N := 84
const GVINE_D := 0.0031       # the stem's middle off the skin
const GVINE_R := 0.0019


# [points, way out from the arm at each, x at each, phi at each], wrist to shoulder.
static func _gvine(side: float) -> Array:
	var key := "gvine_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var rate := TAU * VINE_TURNS / (VINE_X1 - VINE_X0)    # the gold vine's radians per unit along the arm
	var pts := []
	var outs := []
	var xs := []
	var phis := []
	var w := (VINE_X1 - GVINE_X1) * rate
	var x_prev := GVINE_X1
	for i in GVINE_N:
		var x := lerpf(GVINE_X1, GVINE_X0, float(i) / (GVINE_N - 1))
		# (on the forearm exactly the gold vine's wind; above it a looser one, eased in over the gold vine's last few cm)
		w += (x_prev - x) * rate * lerpf(GVINE_UP, 1.0, smoothstep(0.7, 0.76, x))
		x_prev = x
		var phi := 0.6 + PI + w * side + 0.07 * sin(x * 55.0)
		var p := F.arm_point(side, x, phi, GVINE_D)
		pts.append(p)
		outs.append((p - F.arm_point(side, x, phi, 0.0)).normalized())
		xs.append(x)
		phis.append(phi)
	_cache[key] = [pts, outs, xs, phis]
	return _cache[key]


# May a leaf or a flower grow here? Not in the elbow's crease, not on the upper arm's inner side.
static func _gvine_room(x: float, phi: float) -> bool:
	if absf(x - F.ELBOW_X) < 0.055 and sin(phi) > -0.25:
		return false
	if x < F.ELBOW_X and cos(phi) < -0.45:
		return false
	return true


static func _arm_greenery(b, side: float) -> void:
	var g := _gvine(side)
	var pts: Array = g[0]
	var outs: Array = g[1]
	var xs: Array = g[2]
	var phis: Array = g[3]
	var cnt := pts.size()
	b.group()
	b.paint(Color(0.0, 0.0, 0.0, 1.0), H.FK_STEM)
	b.round_tube(pts, Vector3.UP, 4, func(t: float) -> float:
		return GVINE_R * (0.45 + 0.55 * smoothstep(0.0, 0.04, t)) * (1.0 - 0.35 * t), true)
	# tiny leaves, alternating sides, pointing on up the vine; a little smaller toward the shoulder
	var sd := 1.0 if side > 0.0 else -1.0
	var k := 0
	var i := 3
	while i < cnt - 4:
		var x: float = xs[i]
		if _gvine_room(x, phis[i]):
			var p: Vector3 = pts[i]
			var tg: Vector3 = ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
			var out: Vector3 = outs[i]
			var dir := (tg * 0.75 + tg.cross(out).normalized() * sd).normalized()
			var len := lerpf(0.0195, 0.015, float(i) / cnt) * (0.85 + 0.3 * K.hash1(k * 2.3 + side * 3.0))
			H.leaf(b, p + out * 0.0008, dir, out, len, len * 0.38, 0.45 + 0.45 * K.hash1(k * 1.9 + side), K.hash1(k * 4.1 + side * 7.0),
					0.03, func(q: Vector3) -> Vector3: return _off_arm(side, q, 0.0026), 3)
			sd = -sd
			k += 1
		i += 4
	# a few tendrils: fine green curls off the vine, coiling flat against the arm
	for e in [[0.12, 1.0], [0.47, -1.0], [0.8, 1.0]]:
		var j := _gvine_near(side, float(e[0]))
		if j < 0:
			continue
		var p: Vector3 = pts[j]
		var out: Vector3 = outs[j]
		var tg: Vector3 = ((pts[j + 1] as Vector3) - (pts[j - 1] as Vector3)).normalized()
		var s := tg.cross(out).normalized() * float(e[1])
		var path := []
		for m in 9:
			var t := float(m) / 8.0
			var a := t * 4.2
			var r := 0.0055 * (1.0 - 0.7 * t)
			path.append(p + s * (0.002 + r * sin(a) + 0.003 * t) + tg * (r * (1.0 - cos(a)) * 0.9 + 0.002 * t) + out * 0.0004 * t)
		b.group()
		b.paint(Color(0.0, 0.0, 0.0, 1.0), H.FK_STEM)
		b.round_tube(path, out, 3, func(t: float) -> float: return 0.00062 * (1.0 - 0.6 * t), true)
	# blossoms and buds in her spring colours (a cherry blossom and a violet or primrose; buds of cherry and apricot)
	var flowers := [[0.2, H.FLOWER_CHERRY, false], [0.36, H.FLOWER_APRICOT, true], [0.62, H.FLOWER_VIOLET if side > 0.0 else H.FLOWER_PRIMROSE, false],
			[0.78, H.FLOWER_CHERRY, true], [0.93, H.FLOWER_CHERRY, false]]
	for fi in flowers.size():
		var f: Array = flowers[fi]
		var j := _gvine_near(side, float(f[0]))
		if j < 0:
			continue
		var p: Vector3 = pts[j]
		var out: Vector3 = outs[j]
		var bud: bool = f[2]
		var r := 0.0042 if bud else 0.0078 - 0.0012 * float(f[0])
		H.blossom(b, p + out * (0.0016 if bud else 0.0022), out, r, float(f[1]), K.hash1(fi * 3.3 + side * 11.0), 1.9 if bud else 0.3)


# The vine's point nearest `s` of the way along it (0 the wrist .. 1 the shoulder) that has room for a flower, or -1.
static func _gvine_near(side: float, s: float) -> int:
	var g := _gvine(side)
	var cnt: int = (g[0] as Array).size()
	var i0 := clampi(int(s * (cnt - 1)), 2, cnt - 3)
	for dd in 14:
		for sg: int in [1, -1]:
			var i := i0 + dd * sg
			if i >= 2 and i < cnt - 2 and _gvine_room(g[2][i], g[3][i]) and cos(float(g[3][i])) > -0.35:
				return i
	return -1


# Keep a point at least `d` off her arm.
static func _off_arm(side: float, q: Vector3, d: float) -> Vector3:
	var x := absf(q.x)
	var c := F.arm_center(side, x)
	var rel := Vector2(q.y - c.y, q.z - c.z)
	var phi := atan2(rel.y, rel.x)
	var s := F.arm_point(side, x, phi, d)
	var srel := Vector2(s.y - c.y, s.z - c.z)
	if rel.length() < srel.length():
		return Vector3(q.x, s.y, s.z)
	return q


static func _choker_bloom(b) -> void:
	var nf := _neck_at(CHOKER_Y)
	var c := Vector3(0.0, CHOKER_Y - 0.002, nf.y + nf.z + 0.0035)
	H.leaf(b, c + Vector3(0.004, -0.002, -0.001), Vector3(1.0, -0.35, -0.1), Vector3(0, 0, 1), 0.016, 0.005, 0.6, 0.3, 0.03)
	H.leaf(b, c + Vector3(-0.004, -0.002, -0.001), Vector3(-1.0, -0.35, -0.1), Vector3(0, 0, 1), 0.016, 0.005, 0.7, 0.8, 0.03)
	H.blossom(b, c + Vector3(0, 0, 0.002), Vector3(0, 0.15, 1.0), 0.0105, H.FLOWER_CHERRY, 0.11, 0.25)


# The belt's flowers, a little to her left of her middle: a primrose and a cherry blossom, leaves either side.
static func _belt_blooms(b) -> void:
	var c := F.torso_front(F.WAIST_Y, 0.03, 0.012, 1.0)
	var n := Vector3(0.12, 0.0, 1.0).normalized()
	for k in 4:
		var a: float = [-0.5, 0.3, 2.7, 3.5][k]
		var d := Vector3(cos(a), sin(a) * 0.6, 0.0).normalized()
		H.leaf(b, c + d * 0.012 - n * 0.002, d, n, 0.034, 0.01, [0.5, 0.75, 0.6, 0.85][k], K.hash1(k + 40.0), 0.15,
				func(q: Vector3) -> Vector3: return _off_torso(q, 0.011))
	H.blossom(b, c + Vector3(0.012, 0.004, 0.004), n, 0.022, H.FLOWER_PRIMROSE, 0.17, 0.3)
	H.blossom(b, c + Vector3(-0.016, -0.006, 0.006), (n + Vector3(-0.3, -0.1, 0)).normalized(), 0.017, H.FLOWER_CHERRY, 0.53, 0.3)


# Keep a point at least `d` off her torso (round her middle).
static func _off_torso(q: Vector3, d: float) -> Vector3:
	var th := atan2(q.x, q.z)
	var s := F.torso_th(q.y, th, d, 1.0)
	if Vector2(q.x, q.z).length() < Vector2(s.x, s.z).length():
		return Vector3(s.x, q.y, s.z)
	return q


# ================================================================ the gown: spring green, soft flutes widening to the hem

# The bell below the hips: [y, half width, half depth], flaring to the hem on the floor. Above it the gown is fitted:
# her own waist and hips, eased out.
const BELL := [[0.0, 0.58, 0.52], [0.12, 0.555, 0.495], [0.3, 0.5, 0.44], [0.6, 0.425, 0.365], [0.9, 0.355, 0.3],
		[1.05, 0.318, 0.263], [1.15, 0.292, 0.236], [1.25, 0.265, 0.205]]
const GOWN_TOP := 1.4
const GOWN_EASE := [[1.12, 0.032], [1.25, 0.017], [1.35, 0.009], [1.42, 0.007]]
const FLUTES := 12.0


# How far the flutes stand out at height y, th round from her front.
static func _flute(y: float, th: float) -> float:
	var k := smoothstep(1.12, 0.25, y)
	return 0.011 * k * (0.5 + 0.5 * cos(th * FLUTES + 0.6 * sin(th * 2.0)))


# The gown's surface at height y, `th` round from her front toward her left: fitted to her waist and hips, easing into
# a bell that falls from just under them; a short train behind.
static func _gown_pt(y: float, th: float, flutes := true) -> Vector3:
	var hw := K.curve(F._col(BELL, 1), y)
	var hd := K.curve(F._col(BELL, 2), y)
	var bell := Vector3(sin(th) * hw, y, cos(th) * hd - 0.02 - 0.03 * pow(1.0 - y / 1.25, 2.0))
	if cos(th) < 0.0:
		bell.z *= 1.0 + 0.2 * smoothstep(0.65, 0.0, y) * smoothstep(0.0, -0.8, cos(th))   # the train
	var k := smoothstep(1.2, 1.0, y)
	var p := bell
	if k < 1.0:
		var yf := maxf(y, F.HIP_Y)
		var fit := F.torso_th(yf, th, K.curve(GOWN_EASE, yf), 1.0)
		fit.y = y
		p = fit.lerp(bell, k)
	if not flutes:
		return p
	var out := Vector3(p.x, 0.0, p.z).normalized()
	return p + out * _flute(y, th)


static func _gown_mesh() -> ArrayMesh:
	if _cache.has("gown"):
		return _cache["gown"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
	var rings := []
	var m := 72
	var ys := []
	for i in 7:
		ys.append(lerpf(GOWN_TOP, 1.15, float(i) / 6.0))
	var n_low := 29
	for i in range(1, n_low + 1):
		ys.append(lerpf(1.15, 0.03, pow(float(i) / n_low, 0.92)))
	for y: float in ys:
		var ring := []
		for j in m:
			ring.append(_gown_pt(y, TAU * j / m))
		rings.append(ring)
	# the hem rolls under onto the floor, so its edge is round, not a cut
	for e in [[0.012, 0.985], [0.004, 0.94]]:
		var ring := []
		for j in m:
			var p := _gown_pt(0.03, TAU * j / m)
			ring.append(Vector3(p.x * float(e[1]), float(e[0]), (p.z + 0.02) * float(e[1]) - 0.02))
		rings.append(ring)
	b.paint(Color(PALETTE["green"]), P_GOWN)
	var base := b.v.size()
	b.tube(rings, false)
	# (COLOR.a: how far out on a flute, for the shader's light on them)
	for i in rings.size():
		var y: float = ys[i] if i < ys.size() else 0.03
		for j in m:
			var f := _flute(maxf(y, 0.03), TAU * j / m) / 0.011
			b.col[base + i * m + j] = Color(1, 1, 1, f)
	_cache["gown"] = b.commit()
	return _cache["gown"]


# ================================================================ the overskirt: an upturned flower from the belt

# Two layers hanging from under the belt over her hips and the top of the gown, shortest in front, longest behind:
# [count, how far round they start (their roots' phase), length in front, length behind, half width, stand-off, kind,
# shape, tone]. Long green leaves underneath; broad cream-gold petals over their gaps.
const OVER := [
	[16, 0.0, 0.3, 0.46, 0.05, 0.006, H.FK_LEAF, 3, 0.5],
	[11, 0.5, 0.21, 0.34, 0.088, 0.0125, H.FK_BIG, 1, 0.85],
]
const PEP_Y := 1.395


# Where an overskirt petal is: rooted at th0 under the belt, hanging `len` down the gown, u along it, v across (its half
# width `hwm` already applied by the caller as metres across), `off` out from the gown.
static func _pep_pt(th0: float, len: float, hwm: float, u: float, v: float, off: float) -> Vector3:
	var y := PEP_Y - len * u
	var c := _gown_pt(y, th0, false)
	var rad := maxf(Vector2(c.x, c.z).length(), 0.1)
	var th := th0 + hwm * v / rad
	var p := _gown_pt(y, th, false)
	var out := Vector3(p.x, 0.0, p.z).normalized()
	# (clear of the flutes beneath, flaring out a little toward the tip like a petal opening)
	return p + out * (off + _flute(y, th) + 0.03 * u * u)


static func _overskirt_mesh() -> ArrayMesh:
	if _cache.has("over"):
		return _cache["over"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
	for li in OVER.size():
		var r: Array = OVER[li]
		var cnt: int = r[0]
		var shape: int = r[7]
		for i in cnt:
			var f := (float(i) + float(r[1])) / cnt
			var th0 := TAU * f
			var back := 0.5 - 0.5 * cos(th0)
			var len: float = lerpf(float(r[2]), float(r[3]), back) * (0.94 + 0.12 * K.hash1(i * 2.3 + li * 9.0))
			var hw: float = r[4]
			var off: float = float(r[5]) + 0.0008 * float(i % 2)
			var seed := K.hash1(i * 4.1 + li * 17.0 + 3.0)
			var tone: float = float(r[8]) * (0.85 + 0.3 * seed)
			H.vane(b, func(u: float, v: float) -> Vector3:
				var w := hw * H.vane_w(u, shape)
				return _pep_pt(th0, len, w, u, v, off + 0.003 * (1.0 - v * v)),
					7, 2, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), float(r[6]), seed, len, tone, 1.0, f)
	_vines_into(b)
	_cache["over"] = b.commit()
	return _cache["over"]


# ================================================================ leafy vines climbing the gown

# Four vines rising from the floor at the hem, winding round the gown as they climb, to under the overskirt: [th at the
# hem, how far round they wind by the top, how high they climb, which way their leaves start]. Leaves alternate along
# each; a few blossoms and buds open on them.
const VINES := [
	[0.42, 0.85, 1.08, 1.0], [-0.95, -0.7, 0.98, -1.0], [2.35, 0.6, 1.04, 1.0], [-2.55, -0.75, 1.1, -1.0],
]
const VINE_PTS := 40
const VINE_FLOWERS := [H.FLOWER_CHERRY, H.FLOWER_VIOLET, H.FLOWER_PRIMROSE, H.FLOWER_APRICOT]


static func _vine_path(r: Array) -> Array:
	var th0: float = r[0]
	var wind: float = r[1]
	var top: float = r[2]
	var pts := []
	var nrm := []
	for i in VINE_PTS:
		var t := float(i) / (VINE_PTS - 1)
		var y := lerpf(0.02, top, t)
		# (a gentle meander either side of its winding line)
		var th := th0 + wind * t + 0.06 * sin(t * 11.0 + th0 * 3.0)
		var p := _gown_pt(y, th)
		var out := Vector3(p.x, 0.0, p.z).normalized()
		var off := 0.012 + 0.004 * smoothstep(0.05, 0.0, y)
		pts.append(p + out * off)
		nrm.append(out)
	return [pts, nrm]


static func _vines_into(b) -> void:
	for vi in VINES.size():
		var r: Array = VINES[vi]
		var pn := _vine_path(r)
		var pts: Array = pn[0]
		var nrm: Array = pn[1]
		b.group()
		b.paint(Color(0.0, 0.0, 0.0, 1.0), H.FK_STEM)
		b.round_tube(pts, Vector3.UP, 6, func(t: float) -> float: return 0.0058 * (1.0 - 0.5 * t), true)
		# leaves, alternating, pointing on up the vine and out to the side; smaller toward its tip
		var nl := 13
		var sd: float = r[3]
		for k in nl:
			var t := 0.05 + 0.9 * float(k) / (nl - 1)
			var i := int(t * (VINE_PTS - 1))
			var p: Vector3 = pts[i]
			var tg: Vector3 = ((pts[mini(i + 1, VINE_PTS - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
			var out: Vector3 = nrm[i]
			var sdir := tg.cross(out).normalized() * sd
			sd = -sd
			var dir := (tg * 0.55 + sdir).normalized()
			var len := lerpf(0.085, 0.05, t) * (0.9 + 0.2 * K.hash1(k * 3.1 + vi))
			H.leaf(b, p + out * 0.002, dir, out, len, len * 0.34, 0.55 + 0.45 * K.hash1(k * 1.3 + vi * 7.0), K.hash1(k + vi * 13.0), 0.05,
					func(q: Vector3) -> Vector3: return _off_gown(q, 0.009))
		# blossoms along it: two open flowers and a bud, the last at its tip
		var fl: float = VINE_FLOWERS[vi]
		for k in 3:
			var t: float = [0.32, 0.64, 0.97][k]
			var i := int(t * (VINE_PTS - 1))
			var p: Vector3 = pts[i]
			var out: Vector3 = nrm[i]
			var bud := k == 2
			H.blossom(b, p + out * (0.004 if bud else 0.006), (out + Vector3(0, 0.25, 0)).normalized(), 0.013 if bud else 0.036 - 0.005 * k,
					fl, K.hash1(vi * 5.0 + k), 2.0 if bud else 0.32)


# Keep a point at least `d` off the gown (flutes and all).
static func _off_gown(q: Vector3, d: float) -> Vector3:
	var th := atan2(q.x, q.z)
	var y := clampf(q.y, 0.03, 1.39)
	var s := _gown_pt(y, th)
	var out := Vector3(s.x, 0.0, s.z).normalized()
	var want := Vector2(s.x, s.z).length() + d
	var have := Vector2(q.x, q.z).length()
	if have < want:
		return Vector3(out.x * want, q.y, out.z * want)
	return q


# Legs in pale green stockings and gold slippers (the figure's legs and feet): hidden by the gown until she runs.
static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(PALETTE["stockings"]), P_STOCK)
		F.leg_tube(b, side, F.LEG_TOP, F.LEG_BOT, 0.0, 12, true)
		b.group()
		b.paint(Color(1, 1, 1, A_SLIPPER), P_GOLD)
		F.foot(b, side, 0.003)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# ================================================================ her crown: a wreath of spring

# A twined vine ringing her head just above her brow (fitted to the head's hull, so any angel's head), leaves along it,
# blossoms all the way round (the biggest at her front), buds, a lemon-yellow butterfly resting on it at her right; a fine
# gold halo floating over it, tipped back a little. In the head bone's space.
const WREATH_SEGS := 64


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "SpringWreath"
	var top := -INF
	for p in hull:
		top = maxf(top, p.y)
	# the ring where it sits: the hull's extent in a band a little below the top
	var y0 := top - 0.06
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull:
		if absf(p.y - y0) < 0.012:
			rx = maxf(rx, absf(p.x))
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	if rx <= 0.0:
		rx = 0.13
		z0 = -0.14
		z1 = 0.14
	var k := rx / 0.13
	var cz := (z0 + z1) * 0.5
	var rz := (z1 - z0) * 0.5
	var mi := MeshInstance3D.new()
	mi.name = "Wreath"
	mi.mesh = _wreath_mesh(Vector3(0.0, y0, cz), rx + 0.006, rz + 0.006, k)
	mi.material_override = H.flora_material()
	n.add_child(mi)
	var l := OmniLight3D.new()
	l.name = "WreathLight"
	l.light_color = Color(1.0, 0.95, 0.75)
	l.light_energy = 0.3
	l.omni_range = 1.0 * k
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = Vector3(0.0, top + 0.08 * k, cz)
	n.add_child(l)
	return n


# The wreath's ring at angle a (0 her front, + her left): it dips a little at her front and rises over her ears.
static func _ring_at(c: Vector3, rx: float, rz: float, a: float) -> Vector3:
	return c + Vector3(sin(a) * rx, -0.012 * cos(a) + 0.006 * cos(2.0 * a), cos(a) * rz)


static func _wreath_mesh(c: Vector3, rx: float, rz: float, k: float) -> ArrayMesh:
	var key := "wreath_%.3f_%.3f_%.3f_%.3f" % [c.y, c.z, rx, rz]
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(["head"])
	# two vines twined round each other
	for strand in 2:
		var path := []
		for i in WREATH_SEGS + 1:
			var a := TAU * i / WREATH_SEGS
			var p := _ring_at(c, rx, rz, a)
			var out := Vector3(sin(a), 0, cos(a))
			var tw := a * 5.0 + PI * strand
			path.append(p + (out * cos(tw) + Vector3.UP * sin(tw)) * 0.0052 * k)
		b.group()
		b.paint(Color(0, 0, 0, 1), H.FK_STEM)
		b.round_tube(path, Vector3.UP, 5, func(_t: float) -> float: return 0.0042 * k, false)
	# leaves all the way round, in pairs, pointing back along the ring, tipped out and up
	var rng := RandomNumberGenerator.new()
	rng.seed = 41203
	var nl := 40
	for i in nl:
		var a := TAU * (float(i) + rng.randf_range(-0.2, 0.2)) / nl
		var p := _ring_at(c, rx, rz, a)
		var out := Vector3(sin(a), 0, cos(a))
		var along := Vector3(cos(a), 0, -sin(a)) * (1.0 if i % 2 == 0 else -1.0)
		var up_or_down := 0.55 if i % 3 != 2 else -0.25
		var dir := (along + out * 0.45 + Vector3.UP * up_or_down).normalized()
		var nrm := (out * 0.5 + Vector3.UP).normalized()
		var len := rng.randf_range(0.045, 0.065) * k
		H.leaf(b, p - dir * 0.004 * k, dir, nrm, len, len * 0.32, rng.randf_range(0.35, 0.95), rng.randf(), 0.12)
	# blossoms: biggest at her front, all the way round
	var flowers := [H.FLOWER_CHERRY, H.FLOWER_PRIMROSE, H.FLOWER_VIOLET, H.FLOWER_APRICOT]
	var nb := 12
	for i in nb:
		var a := TAU * (float(i) + 0.5) / nb - PI / nb + rng.randf_range(-0.08, 0.08)
		var front := 0.5 + 0.5 * cos(a)
		var p := _ring_at(c, rx, rz, a)
		var out := Vector3(sin(a), 0, cos(a))
		var nrm := (out + Vector3.UP * 0.6).normalized()
		var r := lerpf(0.022, 0.032, front) * k
		H.blossom(b, p + nrm * 0.004 * k, nrm, r, flowers[i % 4], rng.randf(), 0.3)
		# a bud beside every other one
		if i % 2 == 0:
			var a2 := a + 0.17
			var p2 := _ring_at(c, rx, rz, a2)
			var o2 := Vector3(sin(a2), 0, cos(a2))
			H.blossom(b, p2 + (o2 * 0.4 + Vector3.UP).normalized() * 0.008 * k, (o2 * 0.4 + Vector3.UP).normalized(), 0.008 * k,
					flowers[(i + 1) % 4], rng.randf(), 2.2)
	# the butterfly: on the wreath over her right temple, facing out and forward
	var ab := -0.75
	var pb := _ring_at(c, rx, rz, ab) + Vector3.UP * 0.012 * k
	var ob := Vector3(sin(ab), 0, cos(ab))
	H.butterfly(b, pb, (ob * 0.6 + Vector3(0, 0, 1)).normalized(), (Vector3.UP + ob * 0.3).normalized(), 0.03 * k, 1.0, 0.77)
	# the halo: a fine gold ring floating over the wreath, tipped back
	b.group()
	b.paint(Color(1, 1, 1, 0.0), H.FK_GILT)
	var hc := c + Vector3(0, 0.1 * k, -0.025 * k)
	var hr := 0.105 * k
	var rings := []
	var tilt := Basis(Vector3.RIGHT, -0.24)
	for s in 49:
		var a := TAU * s / 48.0
		var cen := Vector3(sin(a), 0, cos(a)) * hr
		var out := Vector3(sin(a), 0, cos(a))
		var ring := []
		for j in 6:
			var ph := TAU * j / 6.0
			ring.append(hc + tilt * (cen + (out * cos(ph) + Vector3.UP * sin(ph)) * 0.0028 * k))
		rings.append(ring)
	b.tube(rings, false)
	_cache[key] = b.commit_rigid()
	return _cache[key]


# ================================================================ her wings: layered petals and leaves

# Built as rising_phoenix.gd's (from storm_seraph.gd's / lightkeeper.gd's), rounder: three sections for the articulated
# wing system, "Arm" (from the shoulder), its child "Forearm" (pivot at the elbow) and its child "Hand" (pivot at the
# wrist), each its own "Feathers" mesh. The leading edge is one smooth curve wrapped in a green vine; rows of leaves over
# the arm like roof tiles (coverts); broad petals along the arm (secondaries) and long rounded petals fanned from the hand
# (primaries), pale cream blushing pink toward their tips, green-gold at the root near the leading edge; a few blossoms at
# the wrist. H.FLORA_SHADER draws them all.
const WING_ROOT := Vector3(0.085, 1.70, -0.135)
const WING_SCALE := 1.3
const G_ELBOW := Vector2(0.2, 0.3)
const G_WRIST := Vector2(0.43, 0.6)
const G_HAND := Vector2(0.64, 0.58)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := H.flora_material()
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


# A joint of the wing (its plane's point) in the wing node's space.
static func _wj(q: Vector2, side: float) -> Vector3:
	return _wing_warp(Vector3(q.x * side, q.y, 0.0), side) * WING_SCALE


static func _wing_warp(p: Vector3, side: float) -> Vector3:
	var out := absf(p.x)
	var z := -0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out
	# (the wing rides the chest, the gown the hips and thighs: where the long inner petals hang down past her waist they
	# lie back over the gown and overskirt, WING_CLEAR behind them, never in them; the whole thickness of the wing moves
	# together, so the petals keep their layers; and as far out as back (WING_OUT), or the shoulder's sweep swung the
	# moved petals in across her spine into the other wing)
	var w := Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z) + Vector3(p.x, p.y, z) * WING_SCALE
	var push := _gown_push(w.x, w.y, w.z) / WING_SCALE
	return Vector3(p.x + side * WING_OUT * push, p.y, p.z + z - push)


# How far a point of the wing's sheet at (x, y, z) (model space) must move back to be WING_CLEAR behind the gown (and the
# overskirt on it): a soft ramp (no crease where the push begins), from a grid of the gown's back made once.
const WING_CLEAR := 0.035
const OVER_CLEAR := 0.06     # (the overskirt's petals flare up to about this far off the gown's back)
const WING_OUT := 0.75
const CLEAR_SOFT := 0.025


static func _gown_push(x: float, y: float, z: float) -> float:
	if y > 1.44 or y < 0.9:
		return 0.0
	if not _cache.has("gown_back"):
		var g := PackedFloat32Array()
		for i in 46:
			for j in 28:
				g.append(_gown_back(-0.45 + 0.02 * i, 0.9 + 0.02 * j))
		_cache["gown_back"] = g
	var gb: PackedFloat32Array = _cache["gown_back"]
	var fx := clampf((x + 0.45) / 0.02, 0.0, 44.999)
	var fy := clampf((y - 0.9) / 0.02, 0.0, 26.999)
	var i0 := int(fx)
	var j0 := int(fy)
	var tx := fx - i0
	var ty := fy - j0
	var b := lerpf(lerpf(gb[i0 * 28 + j0], gb[i0 * 28 + j0 + 1], ty), lerpf(gb[(i0 + 1) * 28 + j0], gb[(i0 + 1) * 28 + j0 + 1], ty), tx)
	var s := z - (b - WING_CLEAR)
	if s <= -CLEAR_SOFT:
		return 0.0
	if s >= CLEAR_SOFT:
		return s
	return (s + CLEAR_SOFT) * (s + CLEAR_SOFT) / (4.0 * CLEAR_SOFT)


# The back of the gown, with the overskirt over it where it hangs (z), behind the point (x, y); 1 (nothing to clear)
# where x is beyond its side.
static func _gown_back(x: float, y: float) -> float:
	var sd := 1.0 if x >= 0.0 else -1.0
	var lo := PI
	var hi := PI - sd * PI * 0.5
	if absf(_gown_pt(y, hi).x) < absf(x):
		return 1.0
	for k in 12:
		var m := (lo + hi) * 0.5
		if absf(_gown_pt(y, m).x) < absf(x):
			lo = m
		else:
			hi = m
	var z := _gown_pt(y, (lo + hi) * 0.5).z
	# (the overskirt hangs to about 0.46 below the belt at her back)
	return z - OVER_CLEAR * smoothstep(PEP_Y - 0.5, PEP_Y - 0.4, y)


# The leading edge at t (0 the shoulder, 1/3 the elbow, 2/3 the wrist, 1 the hand's tip): one smooth curve.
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


# Across the wing at t: in its plane, square to the leading edge, toward the trailing edge.
static func _edge_dn(t: float) -> Vector2:
	var tg := (_edge(minf(t + 0.01, 1.0)) - _edge(maxf(t - 0.01, 0.0))).normalized()
	var dn := Vector2(tg.y, -tg.x)
	return dn if dn.y <= 0.0 else -dn


# The way a petal rooted at t points (angle in the wing's plane, 0 straight out, -PI/2 straight down).
static func _dir_a(t: float) -> float:
	if t < T_WRIST:
		return lerpf(-1.56, -1.32, t / T_WRIST)
	return lerpf(-1.34, -0.5, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.95))


static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


static func _thick(t: float) -> float:
	return 0.62 * lerpf(1.0, 0.5, smoothstep(0.5, 1.0, t))


static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


static var _edge_pts := PackedVector2Array()


# How green a point in the wing's plane is: 1 along the leading edge (leafy), fading to 0 toward the trailing edge and
# the primaries' tips (pale petals).
static func _green(q: Vector2) -> float:
	if _edge_pts.is_empty():
		for i in 61:
			_edge_pts.append(_edge(float(i) / 60.0))
	var d := INF
	for i in 60:
		var a := _edge_pts[i]
		var ab := _edge_pts[i + 1] - a
		var h := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		d = minf(d, q.distance_to(a + ab * h))
	return clampf(1.0 - smoothstep(0.0, 0.45, d), 0.0, 1.0)


# One petal or leaf of the wing: from `root` along `dir`, `len` long, `hw` its half width (the leading side `outer` times
# that), rows at `us`, columns at `vs`. shape: H.vane_w's (0 long petal, 1 broad petal, 3 leaf). z: its depth; cup lifts
# its middle, drop lowers its tip, curve bends it back along its length. UV = (across, along), UV2 = (seed, length),
# COLOR = (pos, green / tone, 1, 1), part = kind (H.FLORA_SHADER).
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0, tone := -1.0) -> void:
	b.group()
	var perp := Vector2(-dir.y, dir.x)
	var idx := []
	for u: float in us:
		var w := hw * H.vane_w(u, shape)
		var c := root + dir * len * u - perp * len * curve * u * u
		var row := []
		for v: float in vs:
			var q: Vector2 = c + perp * w * v * (outer if v > 0.0 else 1.0)
			var zz := z - cup * len * (1.0 - v * v) + drop * pow(u, 1.5)
			var g := tone if tone >= 0.0 else _green(root)
			b.paint(Color(pos, g, 1.0, 1.0), kind)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz), side) * WING_SCALE, Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


const US_PRIMARY := [0.0, 0.14, 0.3, 0.46, 0.6, 0.72, 0.82, 0.9, 0.96, 1.0]
const US_SECONDARY := [0.0, 0.22, 0.44, 0.64, 0.8, 0.9, 0.96, 1.0]
const US_COVERT := [0.0, 0.3, 0.6, 0.85, 1.0]
const VS_FLIGHT := [-1.0, -0.3, 0.3, 1.0]
const VS_COVERT := [-1.0, 0.0, 1.0]


static func _wing_meshes(side: float) -> Array:
	var key := "swing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags:
		bg.use(["chest"])
	# ---- primaries: nine long rounded petals from the hand, fanned and separate at their tips
	for i in 9:
		var s := float(i) / 8.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.36, -0.5, pow(s, 0.95))
		var len := lerpf(0.5, 0.74, s) - 0.05 * pow(s, 5.0)
		var z := (0.001 + 0.007 * s) * _thick(t)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.058, 0.75, z, 0, H.FK_PETAL_LONG, K.hash1(i + 0.5), s, US_PRIMARY,
				VS_FLIGHT, 0.012, 0.04 * len * _thick(t), 0.025)
	# ---- secondaries: broad petals along the forearm and arm, hanging to a scalloped trailing edge
	for i in 19:
		var f := float(i) / 18.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := lerpf(0.46, 0.42, smoothstep(0.0, 0.6, f)) + 0.04 * smoothstep(0.75, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t)
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.056, 0.85, z, 1, H.FK_PETAL, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.01, 0.035 * len * out, 0.012)
	# ---- coverts, above (face 1) and beneath (face -1): rows of leaves [row, offset behind the edge, length, half width,
	# count, t from, t to, layer depth, tone]
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.1, 0.2, 0.034, 19, 0.01, T_WRIST - 0.01, 0.013, 0.9],
			["primary", 0.045, 0.19, 0.028, 9, T_WRIST + 0.005, 0.97, 0.016, 0.85],
			["median", 0.068, 0.14, 0.03, 17, 0.0, T_WRIST - 0.02, 0.021, 0.7],
			["lesser", 0.036, 0.09, 0.026, 16, 0.0, T_WRIST - 0.02, 0.029, 0.9],
			["marginal", 0.012, 0.062, 0.02, 22, 0.0, 0.975, 0.037, 1.0],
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
				var seed := K.hash1(i * 7.3 + float(r[1]) * 131.0 + face)
				var tone: float = clampf(float(r[8]) + 0.25 * (seed - 0.5), 0.0, 1.0)
				var greater: bool = r[0] == "greater"
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]) * (1.25 if greater else 1.0), 0.9, z,
						1 if greater else (2 if r[0] == "marginal" else 3), H.FK_PETAL if greater else H.FK_LEAF, seed, t, US_COVERT, VS_COVERT, 0.006 * face,
						0.002 * face, 0.0, tone)
	_edge_tube(bags, side)
	_wrist_blooms(bags[2], side)
	var out := []
	for bg in bags:
		out.append(bg.commit_rigid())
	_cache[key] = out
	return out


# A little cluster at each wrist, on the wing's upper side (its back, -z): a cherry blossom, a violet and a bud.
static func _wrist_blooms(b, side: float) -> void:
	var t := T_WRIST + 0.012
	var specs := [[0.012, 0.0, 0.026, H.FLOWER_CHERRY, 0.3], [0.04, -0.03, 0.02, H.FLOWER_VIOLET, 0.3], [-0.022, 0.03, 0.009, H.FLOWER_CHERRY, 2.2]]
	for e: Array in specs:
		var q := _edge(t + float(e[0])) + _edge_dn(t) * (0.03 + float(e[1]))
		var z := -0.06 * _thick(t)
		var c := _wing_warp(Vector3(q.x * side, q.y, z), side) * WING_SCALE
		var c2 := _wing_warp(Vector3(q.x * side, q.y, z - 0.02), side) * WING_SCALE
		H.blossom(b, c, (c2 - c).normalized(), float(e[2]), float(e[3]), K.hash1(float(e[0]) * 50.0 + side), float(e[4]))


# The wing's leading edge: a green vine over the bones, one per section, from just in front of the edge line back over
# the marginal leaves' roots (above and beneath), slimmer toward the tip. COLOR.a: 1 its upper side.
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
			var aw := 0.019 * lerpf(1.0, 0.6, smoothstep(0.5, 1.0, t)) * endk
			var az := 0.043 * _thick(t) * endk
			var cen := e + dn * 0.012
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				b.paint(Color(t, 1.0, 0.0, smoothstep(0.35, -0.35, sin(ph))), H.FK_STEM)
				row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, az * sin(ph)), side) * WING_SCALE, Vector2(float(j) / sides, t),
						Vector2(0.37 + 0.1 * k, 0.1)))
			ids.append(row)
			cens.append(_wing_warp(Vector3(cen.x * side, cen.y, 0.0), side) * WING_SCALE)
		for i in n - 1:
			for j in sides:
				var j2 := (j + 1) % sides
				var o: Vector3 = (b.v[ids[i][j]] as Vector3) - (cens[i] as Vector3)
				b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
				b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)


# ================================================================ the body's material and shader

static func material(skin_hex: String, two_sided: bool, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "",
			", shadows_disabled" if no_shadows else ""]
	return K.material("season_spring" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + SHADER.replace("$NECKLINE", _neckline_code()), params)


# The bodice's neckline for the shader (the figure's line for NECK_V, whatever is set when this is asked).
static func _neckline_code() -> String:
	var was := [F._oy, F._ow, F._op]
	F.use_open(NECK_V[0], NECK_V[1], NECK_V[2])
	var code := F.neckline_code()
	F.use_open(was[0], was[1], was[2])
	return code


const SHADER := """
uniform vec3 skin_col; uniform vec3 gilt_col;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col;
uniform vec3 green_col; uniform vec3 green_deep_col; uniform vec3 green_light_col; uniform vec3 moss_col;
uniform vec3 cream_col; uniform vec3 cream_dark_col;
uniform vec3 cherry_col; uniform vec3 primrose_col; uniform vec3 violet_col; uniform vec3 leaf_col;
uniform vec3 stockings_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
$NECKLINE

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	// the gown sways a little: slow swells running round it, strongest low down and on the flutes
	if (part > 2.5 && part < 3.5) {
		float k = smoothstep(1.15, 0.15, rp.y);
		float a = atan(rp.x, rp.z);
		float w = 0.6 * sin(TIME * 0.8 + rp.y * 8.0 + a * 2.0) + 0.4 * sin(TIME * 1.23 - rp.y * 11.0 + a * 3.0 + 1.3);
		VERTEX += NORMAL * w * 0.004 * k * (0.4 + 0.6 * COLOR.a);
	}
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float vn(float x, float s) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h3(vec3(i, s, 3.1)), h3(vec3(i + 1.0, s, 3.1)), f); }
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

// Overlapping leaves in rows, tips pointing down, each row lying over the one below: p in cell units (x across, y
// DOWN). Returns (how far inside the outline, in cells; s 0 root .. 1 tip; across -1..1; which leaf). Where no leaf
// covers, the first is -1.
vec4 leaves(vec2 p) {
	float r0 = floor(p.y);
	vec4 best = vec4(-1.0, 0.0, 0.0, 0.0);
	for (int k = 0; k < 2; k++) {
		float r = r0 - float(k);
		float off = mod(r, 2.0) * 0.5;
		float s = (p.y - r) / 1.7;
		if (s > 1.0) { continue; }
		float cx = floor(p.x - off + 0.5) + off;
		float x = p.x - cx;
		float w = 0.66 * pow(max(sin(3.1416 * clamp(s * 0.92 + 0.08, 0.0, 1.0)), 0.0), 0.7);
		float d = w - abs(x);
		if (d > 0.0) { best = vec4(d, s, x / max(w, 1e-4), r * 7.13 + cx); }
	}
	return best;
}

// The leaves painted in greens: each its own tone, a pale midrib, faint side veins, a darker sliver between.
vec3 paint_leaves(vec2 p, float tone, float env) {
	vec4 lf = leaves(p);
	if (lf.x < 0.0) { return green_deep_col * 0.8; }
	float hz = h3(vec3(lf.w, 3.0, 1.0));
	float t = clamp(tone + 0.3 * (hz - 0.5), 0.0, 1.0);
	vec3 c = mix(green_deep_col, green_col, smoothstep(0.0, 0.6, t));
	c = mix(c, green_light_col, smoothstep(0.6, 1.0, t) * 0.8);
	float mid = band(lf.z, 0.05) * smoothstep(0.95, 0.2, lf.y);
	float vph = (lf.y * 1.7 - abs(lf.z) * 0.5) * 8.0;
	float vein = pow(0.5 + 0.5 * cos(vph * 6.2832), 10.0) * smoothstep(0.15, 0.35, abs(lf.z));
	vein = mix(vein, 0.1, smoothstep(0.2, 0.6, fwidth(vph)));
	c = mix(c, green_light_col, mid * 0.45 + vein * 0.15);
	c *= 0.84 + 0.16 * smoothstep(0.0, 0.45, lf.y);
	float edge = 1.0 - smoothstep(0.0, 0.03 + min(fwidth(lf.x), 0.04) * 1.5, lf.x);
	c = mix(c, green_deep_col * 0.9, edge * 0.5);
	return c * (0.92 + 0.14 * env);
}

// A little five-petalled flower at q (its middle at the origin), r its radius: (petal cover, heart cover).
vec2 flower5(vec2 q, float r, float rot) {
	float d = length(q) / r;
	float a = atan(q.y, q.x) + rot;
	float pr = 0.55 + 0.45 * pow(abs(cos(a * 2.5)), 0.6);
	return vec2(inside(d - pr), inside(d - 0.28));
}

// A gold vine embroidered up a panel: a sinuous stem round x = 0, small leaves off it either side in turn, and now and
// then a tiny flower. q = (across in metres, up in metres). Returns cover.
float vine_stitch(vec2 q, float w) {
	float sway = 0.022 * sin(q.y * 15.0);
	float x = q.x - sway;
	float stem = band(x, w);
	float cell = floor(q.y / 0.055);
	float fy = q.y - (cell + 0.5) * 0.055;
	float sd = mod(cell, 2.0) < 0.5 ? 1.0 : -1.0;
	vec2 lp = vec2(x * sd, fy) - vec2(0.005, -0.006);
	vec2 dir = normalize(vec2(1.0, 0.7));
	float al = dot(lp, dir) / 0.026;
	float ac = dot(lp, vec2(-dir.y, dir.x));
	float lw = 0.0068 * pow(max(sin(3.1416 * clamp(al, 0.0, 1.0)), 0.0), 0.8);
	float leaf = inside(abs(ac) - lw) * step(0.0, al) * step(al, 1.0);
	float edge = band(abs(ac) - lw, w * 0.6) * step(0.0, al) * step(al, 1.0);
	float c = max(stem, max(edge, leaf * 0.35));
	return clamp(c, 0.0, 1.0);
}

void fragment() {
	vec3 c = vcol.rgb;
	float rough = 0.6;
	float spec = 0.35;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	// polished gold: the sky's light from the reflected direction (so it reads as gold indoors too)
	float env = smoothstep(-0.45, 0.75, reflect(-wv, wn).y);
	vec3 gold = mix(gold_col, gold_hi_col, 0.28 * env) * (0.84 + 0.2 * env) * (0.97 + 0.05 * n3(rp * vec3(40.0, 700.0, 40.0)));
	bool is_gold = false;
	if (part < 0.5) {
		// skin (her head's: season_spring_head.gd draws it the same), a soft warm light at its edges
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		// (up her chest and neck the skin's fill eases to her face's, so face, neck and chest share one shade tone:
		// Ted, Dec 9, "in shade the base of the neck and upper chest go dark/mauve")
		back = mix(skin_col * vec3(0.55, 0.28, 0.16) * 0.45, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
		c = mix(c, c * vec3(1.06, 1.0, 0.9) + vec3(0.03, 0.02, 0.0), fres * 0.3);
		rough = 0.5;
		spec = 0.4;
	} else if (part < 1.5) {
		is_gold = true;
		c = gold;
		float kind = vcol.a;
		if (kind > 0.5) {
			// a forearm vine: polished, a fine twist running along it
			c = mix(c, gold_hi_col, band(fract(UV.x * 2.0 + UV.y * 30.0) - 0.5, 0.12) * 0.35);
		} else if (kind > 0.3) {
			// the belt: a running vine engraved all the way round, its leaves picked out, a bright edge top and bottom
			float s = atan(rp.x, rp.z) * 0.2;
			float y = rp.y - 1.41;
			float wave = 0.0055 * sin(s / 0.03 * 6.2832);
			float stem = band(y - wave, 0.0006);
			float f = fract(s / 0.03);
			vec2 lq = vec2((f - 0.25) * 0.03, y - wave * 0.4 - 0.002 * sign(sin(s / 0.03 * 6.2832)));
			float leaf = inside(length(lq / vec2(0.0055, 0.0022)) - 1.0);
			c = mix(c, gold_dark_col, stem * 0.7);
			c = mix(c, mix(leaf_col, green_light_col, 0.3), leaf * 0.75);
			c = mix(c, gold_hi_col, (band(rp.y - 1.4215, 0.0009) + band(rp.y - 1.3985, 0.0009)) * 0.5);
		} else if (kind > 0.15) {
			// the slippers: plain gold
		} else {
			// the choker: brighter, more polished
			c = mix(gold, gold_hi_col, 0.25);
		}
		rough = kind > 0.15 ? 0.3 : 0.22;
		spec = 0.6;
	} else if (part < 2.5) {
		// the bodice: green below the neckline (the figure's line: NECK_V), skin above it
		float ax = abs(rp.x);
		float front = smoothstep(-0.01, 0.03, rp.z);
		float neck = mix(mix(1.765, min(neck_line(ax), 1.895), front), 1.895, smoothstep(0.085, 0.1, ax));
		float dn = rp.y - neck;
		if (dn > 0.0) {
			c = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cleave_ao(rp);
			back = mix(skin_col * vec3(0.55, 0.28, 0.16) * 0.45, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
			c = mix(c, c * vec3(1.06, 1.0, 0.9) + vec3(0.03, 0.02, 0.0), fres * 0.3);
			rough = 0.5;
			spec = 0.4;
		} else {
			float a = atan(rp.x, rp.z);
			// over the bust and round to her back: rows of overlapping leaves from the neckline down to the underbust,
			// fresh green above deepening below
			if (rp.y > 1.548) {
				vec2 p = vec2(a / 6.2832 * 28.0, (1.875 - rp.y) / 0.034);
				float row = clamp((1.86 - rp.y) / 0.3, 0.0, 1.0);
				c = paint_leaves(p, mix(0.9, 0.35, row), env);
				c = mix(green_col, c, smoothstep(1.548, 1.556, rp.y));
				rough = 0.5;
				spec = 0.38;
			} else {
				// below: a cream stomacher down her front, narrowing to the waist, embroidered with a gold vine; soft green
				// satin either side and round her back, a fine gold line at the stomacher's edge
				float cw = mix(0.06, 0.03, smoothstep(1.548, 1.41, rp.y));
				float st = inside(ax - cw) * front;
				vec3 sat = green_col * (0.9 + 0.12 * env) * (0.97 + 0.04 * n3(rp * vec3(60.0, 300.0, 60.0)));
				vec3 crm = cream_col * (0.95 + 0.08 * env);
				float vs = vine_stitch(vec2(rp.x, rp.y), 0.0009);
				crm = mix(crm, gold * 1.05, vs * 0.85);
				c = mix(sat, crm, st);
				c = mix(c, gold, band(ax - cw, 0.0012) * front * 0.85);
				is_gold = vs * st > 0.5;
				rough = mix(0.45, 0.55, st);
				spec = 0.42;
			}
			// the rim along the neckline: raised gold, a dark line under it
			// (measured across the line, not straight down: down a steep V a vertical band thins and wobbles)
			float dd = mix(dn, -neck_d(rp), front * (1.0 - smoothstep(0.085, 0.1, ax)));
			float rim = band(dd + 0.0055, 0.0034);
			float under = band(dd + 0.0105, 0.0007);
			c = mix(c, mix(gold, gold_hi_col, 0.4), rim * 0.9);
			c = mix(c, green_deep_col, under * 0.6);
			float fold = fold_ao(rp);
			c *= fold;
		}
	} else if (part < 3.5) {
		// the gown: spring green at her hips deepening to moss at the hem, its flutes lit on their crowns; a cream front
		// panel widening to the hem with a gold vine climbing it; a meadow of tiny flowers thickening toward the hem; a
		// fringe of grass blades along the hem, stirring
		float fl = vcol.a;
		float a = atan(rp.x, rp.z);
		float hgt = clamp((rp.y - 0.02) / 1.15, 0.0, 1.0);
		vec3 base = mix(moss_col, green_col, smoothstep(0.0, 0.55, hgt));
		base = mix(base, mix(green_col, green_light_col, 0.25), smoothstep(0.7, 1.0, hgt));
		// a soft satin sheen
		float sheen = pow(1.0 - min(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.0), 3.0);
		base = mix(base, green_light_col, sheen * 0.18);
		c = base * mix(0.84, 1.08, smoothstep(0.1, 0.9, fl));
		// the meadow: tiny five-petalled flowers scattered over the green, thickest low down
		vec2 mp = vec2(a * 0.42 / 0.045, rp.y / 0.045);
		vec2 mc = floor(mp);
		float mh = h3(vec3(mc, 21.0));
		float dens = mix(0.97, 0.55, smoothstep(0.85, 0.15, rp.y));
		if (mh > dens) {
			vec2 mo = vec2(h3(vec3(mc, 22.0)), h3(vec3(mc, 23.0))) * 0.5 + 0.25;
			vec2 fq = (fract(mp) - mo) * 0.045;
			vec2 fc = flower5(fq, mix(0.0055, 0.008, h3(vec3(mc, 24.0))), mh * 20.0);
			float pick = h3(vec3(mc, 25.0));
			vec3 pc = pick < 0.33 ? cherry_col : (pick < 0.66 ? primrose_col : (pick < 0.85 ? violet_col : vec3(0.97, 0.96, 0.92)));
			c = mix(c, pc, fc.x * 0.9);
			c = mix(c, gold_col, fc.y * 0.9);
		}
		// the cream front panel
		float pw = mix(0.22, 0.1, smoothstep(0.0, 1.0, hgt));
		float aa = abs(a);
		float panel = inside(aa - pw);
		if (panel > 0.0) {
			vec3 g = mix(cream_col, cream_dark_col, (1.0 - hgt) * 0.25) * (0.88 + 0.18 * env);
			float rad = length(rp.xz);
			float vs = vine_stitch(vec2(a * rad, rp.y), 0.0012);
			g = mix(g, gold * 1.05, vs * 0.85);
			c = mix(c, g, panel);
			is_gold = vs * panel > 0.5;
		}
		c = mix(c, gold_col * 1.05, band(aa - pw, 0.006) * 0.85);
		rough = mix(0.58, 0.48, panel);
		spec = mix(0.38, 0.45, panel);
		back = c * 0.25;
		// the hem's grass: blades all the way round, each its own height, leaning and stirring in the breeze
		float s = a / 6.2832 * 110.0;
		float ci = floor(s);
		float fx = fract(s) - 0.5;
		float ht = 0.05 + 0.07 * h3(vec3(ci, 1.0, 9.0));
		float y = rp.y - 0.01;
		float yt = clamp(y / ht, 0.0, 1.0);
		float lean = (h3(vec3(ci, 4.0, 2.0)) - 0.5) * 0.9 + 0.35 * (vn(TIME * 0.9 + ci * 0.37, 2.0) - 0.5);
		float w = 0.5 * pow(max(1.0 - yt, 0.0), 0.9);
		float bd = abs(fx - lean * yt * yt) - w;
		float blade = inside(bd) * step(0.0, y) * step(y, ht);
		vec3 bc = mix(green_deep_col, mix(green_col, green_light_col, 0.6), yt);
		bc *= 0.9 + 0.2 * h3(vec3(ci, 5.0, 5.0));
		c = mix(c, bc, blade);
		c *= 1.0 - 0.25 * exp(-max(y, 0.0) / 0.03);
		if (!FRONT_FACING) { c *= 0.6; }
	} else {
		// pale green stockings, a soft sheen
		c = stockings_col * (0.96 + 0.04 * n3(rp * 200.0));
		rough = 0.4;
		spec = 0.5;
		c = mix(c, gold_hi_col, fres * 0.25);
	}
	if (is_gold) {
		c *= 1.1;
		metal = 0.3;
		emit += gold_hi_col * env * 0.04;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = is_gold ? 0.15 : 0.2;
	RIM_TINT = 0.5;
}
"""
