# The Frost Demon (demon; Dec 9, one of the three demons Ted asked for so the teams are equal: "I do want 3 more
# demons"). Built from Ted's picture (tools/previews/concepts/dec9/icy.png: "just ideas, not necessary models", the
# brief for the look and the mood) in our tall, stylized style: a white-furred yeti of a demon, crowned and armoured in
# ice, a swirl of snow about his legs. Goofy-spooky: a snowman's grin on a monster.
#   - a build of his own (mixable since Dec 17: Characters.TALL_FIGURE "man", so his head, upper and lower go with any man's; tried on the plain men's body), shaped on the tall men's figure
#     (tall_figure_m.gd, M: every joint bends as theirs do) and made a yeti by frost_demon_head.gd's bulk(): a deep
#     barrel chest, broad lats, a heavy back in a forward hunch, thick arms, gorilla forearms, thick legs;
#   - white fur all over (the shader's: strands and clumps along the flow, cool lilac shadows, a frosty sheen), short
#     over his belly so the muscles read, shaggy elsewhere; locks of fur (FH.lock) in a ruff down his chest under the
#     beard, at the top of his back, in a cuff round each forearm where the fur stops; glowing frost marks on his chest;
#   - his forearms turn to ice past a jagged frost line (the shader), crystals jutting from them like gauntlets, and
#     his hands are clear ice with long hooked claws (the shards that floated round his forearms were removed, Dec 13);
#   - a cluster of ice crystals on each shoulder, a square plate in each with a glowing square spiral (the picture's);
#   - THE LOWER BODY (the picture's is a whirl of snow with no legs; he keeps his legs, so the run reads): a shaggy
#     kilt of long fur locks from his waist to mid-thigh, ribbons of snow spiralling round it and down each leg,
#     thinning into wisps, and snow whirling on the ground round each big furry foot (the veil's: see-through, the snow
#     streaming along the ribbons and round the whirls in the shader, glinting). Packed snow in the fur of his shins;
#   - wings of ice: demon_wings.gd's skin made panes of frosted ice cracked into cells (lilac in some, glowing along
#     the cracks, frosted white at the trailing edge), on bones of faceted crystal with crystals bristling at the
#     elbow and wrist and crystal points for claws; tagged for wing_motion.gd as the demon wings are;
#   - his head, jaw, mane and crown: frost_demon_head.gd;
#   - (Ted, Dec 10, T15) a quickly-fading trail of frost and meltwater at his footfalls as he moves: frost_trail.gd
#     (one top-level MultiMesh; never while he is disguised, invisible or hidden, nor in the Wardrobe or in the air).
# Model space at rest (tall_kit.gd), skinned by the Bag. Shaders: FH's main one (fur, ice, skin), its veil (snow), and
# the wings' panes; everything moves from TIME, no particles, no instance uniforms.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const FH = preload("res://scripts/tall/frost_demon_head.gd")
const TH = preload("res://scripts/tall/trim_hidden.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")
const FrostTrail = preload("res://scripts/tall/frost_trail.gd")

const MOUTH_ROLES := ["demon"]
const NAME := "FrostDemon"
const LABEL := "Frost Demon"
const ROLE := "demon"
const CROWN := "frost_crown"
const CROWN_LABEL := "Ice crown"
const PALETTE := FH.PALETTE

const P_FUR := FH.P_FUR
const P_CLAW := FH.P_CLAW
const P_LOCK := FH.P_LOCK
const P_ICE := FH.P_ICE
const P_GLYPH := FH.P_GLYPH
const P_SHARD := FH.P_SHARD
const P_ICEB := FH.P_ICEB
const V_SNOW := FH.V_SNOW
const V_SWIRL := FH.V_SWIRL

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, role: String, _skin_hex: String) -> void:
	var m := FH.material()
	match slot:
		"head":
			var hm := m
			if role in MOUTH_ROLES:
				# (his own copy, so no one else's maw glows with his)
				hm = FH.own(m)
				MouthRig.mouth_material(sk, hm)
			_unshadowed(K.put(sk, "Frost_Head", FH.head_mesh(), hm))
			K.put(sk, "Frost_HeadShadow", FH.shadow_mesh(), m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			_unshadowed(K.put(sk, "Frost_HeadBits", FH.bits_mesh(), hm))
			var jaw := K.hang(sk, "head", "FrostJaw", FH.jaw_mesh(), hm).get_child(0) as MeshInstance3D
			if role in MOUTH_ROLES:
				MouthRig.hinge_jaw(sk, jaw, FH.JAW_HINGE, FH.JAW_OPEN)
			jaw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"upper":
			K.put(sk, "Frost_Upper", _upper_mesh(), m)
			K.put(sk, "Frost_UpperFur", _upper_fur(), m)
			K.put(sk, "Frost_UpperIce", _upper_ice(), m)
		"lower":
			K.put(sk, "Frost_Lower", _lower_mesh(), m)
			K.put(sk, "Frost_Kilt", _kilt_mesh(), m)
			_unshadowed(K.put(sk, "Frost_Snow", _snow_mesh(), FH.veil()))
			FrostTrail.attach(sk)   # (frost at his footfalls as he moves: never while hidden or disguised)


static func _unshadowed(mi: MeshInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func hull() -> PackedVector3Array:
	return FH.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return FH.crown(hull_pts, FH.material())


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# The bag's mesh with its first `count` points moved through FH.bulk (his build), skinned as they were where the
# figure put them; normals from the moved shape, rest normals in CUSTOM1.
static func _bulked(b, count := -1) -> ArrayMesh:
	var n: int = b.v.size() if count < 0 else count
	var m0: ArrayMesh = b.commit()
	for i in n:
		b.v[i] = FH.bulk(b.v[i])
	var a0 := m0.surface_get_arrays(0)
	var a1 := (b.commit() as ArrayMesh).surface_get_arrays(0)
	a1[Mesh.ARRAY_BONES] = a0[Mesh.ARRAY_BONES]
	a1[Mesh.ARRAY_WEIGHTS] = a0[Mesh.ARRAY_WEIGHTS]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a1, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return FH.finish(out)


# A rule that skins everything to the body's weights at one point (a crystal, a shard, a tuft: rigid on the skin there).
static func _at(p: Vector3) -> Callable:
	var w: Dictionary = M.body_weights(p)
	return func(_q: Vector3) -> Dictionary: return w


# Points on him (after his build): the torso's surface `d` out at height y, angle a (0 his left, PI / 2 his front);
# the arm's at x, phi (0 its top at rest, PI / 2 its front); their outward normals.
static func torso_out(y: float, a: float, d: float) -> Vector3:
	return FH.bulk(M.torso_out(y, a, d, 0.0))


static func torso_nrm(y: float, a: float) -> Vector3:
	return (FH.bulk(M.torso_out(y, a, 0.02, 0.0)) - FH.bulk(M.torso_out(y, a, 0.0, 0.0))).normalized()


static func arm_out(side: float, x: float, phi: float, d: float) -> Vector3:
	return FH.bulk(M.arm_point(side, x, phi, d))


static func arm_nrm(side: float, x: float, phi: float) -> Vector3:
	return (arm_out(side, x, phi, 0.02) - arm_out(side, x, phi, 0.0)).normalized()


# ---------------- the upper body ----------------

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), P_FUR)
	_torso(b)
	var n_torso: int = b.v.size()
	var pre := b.v.slice(0, n_torso)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_FUR)
		M.arm(b, side, -1.0, 18)
		_hand(b, side)
	var m := _bulked(b)
	# how deep in a hollow of his chest and belly each point of the trunk lies (FH.cavity), in CUSTOM1.w for the shader
	var arr := m.surface_get_arrays(0)
	var c1: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM1]
	for i in n_torso:
		c1[i * 4 + 3] = 1.0 - FH.cavity(pre[i])
	arr[Mesh.ARRAY_CUSTOM1] = c1
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	# (Dec 14, the triangle trim: one ring of his trunk round the neck's foot is under it in every pose: not drawn.
	# trim_hidden.gd)
	_cache["upper"] = TH.cull(out, func(_c: Vector3, part: float, cs: Array) -> bool:
		return part == P_FUR and cs.all(func(p: Vector3) -> bool: return p.y > 1.92 and p.y < 1.935))
	return _cache["upper"]


# His trunk: the men's figure's (M.torso), sampled finer over his chest and belly (Dec 13) so the muscles FH.anat()
# carves there have real depth: rings every 1.65 cm from 1.22 to 1.8 (the figure's own rings elsewhere), and round him
# a step of 0.085 rad over his front and sides (the figure's 48 a turn behind).
const TORSO_FINE := [1.22, 1.8, 0.0165]
const TORSO_FRONT := [PI * 0.5 - 1.42, PI * 0.5 + 1.42, 0.085]


static func _torso(b) -> void:
	var ys := []
	for y: float in M.torso_ys():
		if y < TORSO_FINE[0] - 0.004 or y > TORSO_FINE[1] + 0.004:
			ys.append(y)
	var yy: float = TORSO_FINE[0]
	while yy < TORSO_FINE[1] + 1e-5:
		ys.append(yy)
		yy += TORSO_FINE[2]
	ys.sort()
	var a0: float = TORSO_FRONT[0]
	var a1: float = TORSO_FRONT[1]
	var nf := int(ceil((a1 - a0) / TORSO_FRONT[2]))
	var back := TAU - (a1 - a0)
	var nb := int(ceil(back / (TAU / 48.0)))
	var angs := []
	for i in nf:
		angs.append(a0 + (a1 - a0) * i / nf)
	for i in nb:
		angs.append(a1 + back * i / nb)
	var rings := []
	for y: float in ys:
		var ring := []
		for a: float in angs:
			var p := M.torso_point(y, a, 0.0)
			var k := M._root_dip(y, a)
			if k > 0.0:
				p -= M.torso_normal(y, a, 0.0) * k
			ring.append(p)
		rings.append(ring)
	b.tube(rings, true)


# A claw along the points: thick at the root, hooked, to a point (UV.y along it).
static func _claw(b, pts: Array, r: float) -> void:
	var path := K.spline(pts, 8)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_CLAW)
	b.round_tube(path, Vector3.UP, 8, func(t: float) -> float: return r * (1.0 - pow(t, 1.1) * 0.95))


# A finger (or toe) along the points, knuckled, its claw carried on from its end.
static func _finger(b, pts: Array, r: float, claw_len: float, curl: Vector3, part: float) -> void:
	var path := K.spline(pts, 9)
	var cnt := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), part)
	b.round_tube(path, Vector3.UP, 9, func(t: float) -> float:
		return r * (1.0 - 0.22 * t) * (1.0 + 0.1 * g(t - 0.38, 0.07) + 0.08 * g(t - 0.72, 0.06)))
	var last: Vector3 = path[cnt - 1]
	var dir: Vector3 = (last - (path[cnt - 2] as Vector3)).normalized()
	_claw(b, [last - dir * r * 0.9, last + dir * claw_len * 0.5 + curl * claw_len * 0.1, last + dir * claw_len * 0.85 + curl * claw_len * 0.55], r * 0.85)


# The hand: clear ice, palm down (the rest pose): a broad palm, three thick fingers curling down a little and a thumb
# forward, each ending in a long hooked claw of ice.
static func _finger_pts(side: float, f: int) -> Array:
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var y0 := M.ARM_Y
	if f == 3:
		return [Vector3(0.99 * side, y0 - 0.008, z0 + 0.034), Vector3(1.03 * side, y0 - 0.015, z0 + 0.062),
				Vector3(1.066 * side, y0 - 0.026, z0 + 0.074)]
	var z := z0 + lerpf(0.027, -0.027, f / 2.0)
	var len: float = [0.1, 0.112, 0.098][f]
	var x0 := 1.084
	return [Vector3(x0 * side, y0 - 0.002, z), Vector3((x0 + len * 0.4) * side, y0 - 0.007, z0 + (z - z0) * 1.2),
			Vector3((x0 + len * 0.75) * side, y0 - 0.02, z0 + (z - z0) * 1.35), Vector3((x0 + len) * side, y0 - 0.04, z0 + (z - z0) * 1.45)]


static func _hand(b, side: float) -> void:
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var y0 := M.ARM_Y
	var rings := []
	for i in 8:
		var t := float(i) / 7.0
		var x := lerpf(0.966, 1.092, t)
		var hw := lerpf(0.041, 0.047, smoothstep(0.0, 0.45, t)) - 0.004 * smoothstep(0.85, 1.0, t)
		var hh := lerpf(0.031, 0.019, smoothstep(0.0, 0.7, t))
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			var up := sin(a)
			ring.append(Vector3(x * side, y0 + up * (hh + 0.003 * g(t - 0.86, 0.1) * maxf(up, 0.0)) - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_ICEB)
	b.tube(rings, false)
	b.group()
	b.blob(Vector3(1.09 * side, y0 - 0.003, z0), 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.014, 0.018, 0.044))
	for f in 4:
		_finger(b, _finger_pts(side, f), 0.0125 if f < 3 else 0.0135, 0.046 if f < 3 else 0.036, Vector3.DOWN, P_ICEB)


# Locks of fur lying on him: the chest's ruff under the beard, the top of his back, the cuff round each forearm.
static func _upper_fur() -> ArrayMesh:
	if _cache.has("upper_fur"):
		return _cache["upper_fur"]
	var b := K.Bag.new()
	b.use(M.rule())
	var rng := RandomNumberGenerator.new()
	rng.seed = 5521
	# the ruff: rows of locks from round the foot of his neck, down over his upper chest and the tops of his shoulders,
	# longest in the middle under the beard
	for row in 4:
		var y0: float = [1.94, 1.9, 1.86, 1.82][row]
		var nk: int = [13, 12, 11, 8][row]
		var spread: float = [1.3, 1.15, 0.95, 0.6][row]
		for k in nk:
			var u := (float(k) + 0.5 * (row % 2)) / (nk - 1) * 2.0 - 1.0
			if absf(u) > 1.0:
				continue
			var a := PI * 0.5 + u * spread
			var mid := 1.0 - absf(u)
			var ln: float = lerpf(0.08, 0.2, mid * mid) * [1.0, 0.86, 0.74, 0.62][row] * rng.randf_range(0.85, 1.12)
			# (4 segments, not 6, since the Dec 14 triangle trim: side by side a row's locks overlap by up to two-thirds
			# of their width (the lowest row barely), and each row lies under the one above for its upper half)
			_drape(b, y0 + rng.randf_range(-0.008, 0.008), a, ln, 0.038 - 0.004 * row, 0.008, 0.016 + 0.008 * row, u * 0.12, 4)
	# the top of his back, between his shoulder blades (clear of the wings' roots)
	for k in 7:
		var u := float(k) / 6.0 * 2.0 - 1.0
		var a := -PI * 0.5 + u * 0.7
		# (4 segments since the Dec 14 triangle trim: they lie close, each half under its neighbours)
		_drape(b, 1.93, a, lerpf(0.1, 0.07, absf(u)) * rng.randf_range(0.9, 1.1), 0.024, 0.007, 0.01, -u * 0.1, 4)
	# the cuff where his forearm turns to ice: locks laid out along the arm over the ice, all the way round
	for side: float in [-1.0, 1.0]:
		for k in 13:
			var phi := TAU * float(k) / 13.0 + rng.randf_range(-0.12, 0.12)
			var x := 0.705 + rng.randf_range(-0.01, 0.01)
			var root := arm_out(side, x, phi, -0.002)
			var nrm := arm_nrm(side, x, phi)
			var tip := arm_out(side, x + 0.06, phi + rng.randf_range(-0.15, 0.15), 0.012)
			var midp := arm_out(side, x + 0.03, phi, 0.008)
			FH.lock(b, [root, midp, tip], nrm, 0.02, 0.0065)
		# and a few at the back of the elbow, bristling back
		for k in 3:
			var phi := -PI * 0.5 + (k - 1) * 0.45
			var root := arm_out(side, 0.62, phi, -0.002)
			var nrm := arm_nrm(side, 0.62, phi)
			# (4 segments since the Dec 14 triangle trim: in among the elbow's tufts below)
			FH.lock_at(b, root, nrm, Vector3(-side * 0.55, -0.1, -0.85), 0.05, 0.016, 0.005, 0.45, Vector3.ZERO, P_LOCK, 4)
		# tufts on the shoulder's cap under the crystals
		for k in 4:
			var phi := -0.9 + k * 0.6
			var root := arm_out(side, 0.36, phi, -0.002)
			var nrm := arm_nrm(side, 0.36, phi)
			FH.lock_at(b, root, nrm, Vector3(side * 1.0, -0.15, 0.0) + nrm * 0.2, 0.06, 0.02, 0.006, 0.35)
		# shaggy tufts breaking the outline: round the outside of the shoulder (down the arm), at the elbow's
		# point, and bristling up off the forearm's top before the ice
		for k in 6:
			var phi := lerpf(-1.45, 1.45, k / 5.0) + rng.randf_range(-0.1, 0.1)
			var x := 0.43 + rng.randf_range(-0.015, 0.015)
			_tuft(b, arm_out(side, x, phi, -0.003), arm_nrm(side, x, phi), Vector3(side, -0.25, 0.0), 0.075 * rng.randf_range(0.85, 1.15), 0.024, 0.45)
		for k in 4:
			var phi := -PI * 0.5 + (k - 1.5) * 0.4
			var x := 0.6 + rng.randf_range(-0.01, 0.01)
			_tuft(b, arm_out(side, x, phi, -0.003), arm_nrm(side, x, phi), Vector3(side * 0.6, -0.2, -0.7), 0.075 * rng.randf_range(0.85, 1.15), 0.022, 0.55)
		for k in 4:
			var phi := (k - 1.5) * 0.42
			var x := 0.67 + rng.randf_range(-0.012, 0.012)
			_tuft(b, arm_out(side, x, phi, -0.003), arm_nrm(side, x, phi), Vector3(side, 0.25, 0.0), 0.065 * rng.randf_range(0.85, 1.15), 0.02, 0.6)
	# the hips: a shaggy belt of tufts at his sides over the kilt's top
	for side: float in [-1.0, 1.0]:
		for k in 5:
			var a := (0.0 if side > 0.0 else PI) + side * (k - 2) * 0.32
			_drape(b, 1.34 + rng.randf_range(-0.01, 0.01), a, 0.1 * rng.randf_range(0.85, 1.15), 0.03, 0.008, 0.035, side * (k - 2) * 0.04)
	_cache["upper_fur"] = TH.drop_flat(FH.finish(b.commit()))
	return _cache["upper_fur"]


# A cheap shaggy tuft (fewer rings and sides than a lock: there are many of them) from `root` out along `dir`,
# lifting off the surface by `lift` and curling back down a little at the tip.
static func _tuft(b, root: Vector3, nrm: Vector3, dir: Vector3, ln: float, wid: float, lift: float) -> void:
	var d := (dir.normalized() + nrm * lift).normalized()
	var r0 := root - nrm * 0.004
	FH.lock(b, [r0, r0 + d * ln * 0.45 + nrm * ln * 0.12, r0 + d * ln + nrm * ln * 0.05 + Vector3.DOWN * ln * 0.18], nrm, wid, 0.007, P_LOCK, 4, 4)


# A lock draped down his torso from (y0, a): its points on the surface, lifting off it toward the tip, turning by `da`.
static func _drape(b, y0: float, a: float, ln: float, wid: float, thick: float, lift: float, da := 0.0, segs := 6) -> void:
	var pts := []
	for i in 4:
		var t := float(i) / 3.0
		var y := y0 - ln * t
		var d := lerpf(-0.003, lift, smoothstep(0.0, 1.0, t))
		pts.append(torso_out(clampf(y, M.CROTCH_Y + 0.01, M.TOP_Y - 0.005), a + da * t, d))
	FH.lock(b, pts, torso_nrm(clampf(y0, M.CROTCH_Y + 0.01, M.TOP_Y - 0.005), a), wid, thick, P_LOCK, segs)


# The ice on him: the crystal clusters on his shoulders (a glyph plate in each), the crystals jutting from his
# forearms. Each skinned to the body's weights where it grows.
static func _upper_ice() -> ArrayMesh:
	if _cache.has("upper_ice"):
		return _cache["upper_ice"]
	var b := K.Bag.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 6113
	for side: float in [-1.0, 1.0]:
		# the shoulder cluster: crystals rooted over the shoulder's cap where it meets the chest, each riding the skin
		# where it grows. The arm falls nearly a right angle from its rest, so a crystal leans in toward the head as
		# built by about what its root's share of the arm will turn it out (_lean): standing, they splay up and out
		# as the picture's do. Biggest on the top, short at the front and back.
		var cl := [[0.29, -0.1, 0.2], [0.31, 0.3, 0.17], [0.28, 0.45, 0.13], [0.3, -0.55, 0.14], [0.32, -0.15, 0.15],
				[0.27, -0.4, 0.1], [0.32, 0.7, 0.12], [0.29, 0.85, 0.1], [0.33, 0.25, 0.11], [0.26, 0.1, 0.09], [0.33, -0.6, 0.09]]
		for k in cl.size():
			var e: Array = cl[k]
			var x: float = e[0]
			var phi: float = e[1] + rng.randf_range(-0.08, 0.08)
			var root := arm_out(side, x, phi, -0.012)
			var nrm := arm_nrm(side, x, phi)
			var at := M.arm_point(side, x, phi)
			b.use(_at(at))
			var up := _lean(at, side)
			var d := (nrm * 0.45 + up * 0.9 + Vector3(side * 0.12, 0.0, 0.0)).normalized()
			var ln: float = e[2] * rng.randf_range(0.9, 1.1)
			FH.crystal(b, root, d, ln, ln * 0.17, 6, 0.3, rng.randf(), rng.randf_range(0.35, 0.8), rng.randf_range(0.4, 0.8))
		# the glyph plates: square tiles of ice set on the shoulder's front and back among the crystals, stood like
		# diamonds
		for e: Array in [[0.33, 0.95, 0.085, 0.016], [0.33, -0.9, 0.065, 0.013]]:
			var root := arm_out(side, e[0], e[1], 0.01)
			var nrm := arm_nrm(side, e[0], e[1])
			var at := M.arm_point(side, e[0], e[1])
			b.use(_at(at))
			var up := _lean(at, side)
			_plate(b, root, (nrm + up * 0.4).normalized(), up, e[2], e[3], PI * 0.25)
		# the forearm: crystals jutting from its outside and back (its top at rest), leaning toward the elbow, none past it
		for k in 9:
			var t := float(k) / 8.0
			var x := lerpf(0.75, 0.93, t) + rng.randf_range(-0.01, 0.01)
			var phi := lerpf(-0.7, 0.5, rng.randf()) - 0.25
			var root := arm_out(side, x, phi, -0.008)
			var nrm := arm_nrm(side, x, phi)
			b.use(_at(M.arm_point(side, x, phi)))
			var ln := lerpf(0.1, 0.05, t) * rng.randf_range(0.8, 1.15)
			var dir := (nrm + Vector3(-side * lerpf(0.55, 0.3, t), 0.0, 0.0)).normalized()
			FH.crystal(b, root, dir, ln, lerpf(0.017, 0.011, t), 6, 0.32, rng.randf(), rng.randf_range(0.4, 0.85), rng.randf_range(0.5, 0.9))
		# small ones round the wrist and over the back of the hand
		for k in 6:
			var phi := TAU * k / 6.0 + 0.3
			var root := arm_out(side, 0.955, phi, -0.004)
			var nrm := arm_nrm(side, 0.955, phi)
			b.use(_at(M.arm_point(side, 0.955, phi)))
			FH.crystal(b, root, (nrm + Vector3(side * 0.5, 0.0, 0.0)).normalized(), 0.028 + 0.01 * (k % 2), 0.009, 5, 0.35, rng.randf(), 0.6, 0.7)
		for k in 3:
			var root := Vector3((1.02 + 0.025 * k) * side, M.ARM_Y + 0.022, K.curve(M.ARM_ZS, 1.0) + (k - 1) * 0.02)
			b.use(_at(Vector3(1.05 * side, M.ARM_Y, 0.0)))
			FH.crystal(b, root, Vector3(side * 0.6, 1.0, 0.0), 0.026, 0.008, 5, 0.35, rng.randf(), 0.6, 0.7)
		# (Ted, Dec 13: the shards that floated round each forearm "just looks weird": gone. Their four draws a shard
		# are still taken, so the other arm's crystals stay as he has seen them.)
		for k in 16:
			rng.randf()
	_cache["upper_ice"] = TH.drop_flat(FH.finish(b.commit()))
	return _cache["upper_ice"]


# A square plate of ice: its face (UV 0..1 over it, COLOR.a 1: the glyph is painted there) toward `nrm`, its edges
# bevelled, turned `turn` about its normal (PI / 4 stands it as a diamond).
static func _plate(b, c: Vector3, nrm: Vector3, up: Vector3, size: float, thick: float, turn: float) -> void:
	var n := nrm.normalized()
	var u0 := (up - n * up.dot(n)).normalized()
	var r0 := n.cross(u0)
	var u := u0 * cos(turn) + r0 * sin(turn)
	var r := n.cross(u)
	var h := size * 0.5
	var bev := thick * 0.6
	var fc := c + n * thick * 0.5
	var bc := c - n * thick * 0.5
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var front := []
	var mid := []
	var back := []
	for q: Vector2 in corners:
		front.append(fc + r * q.x * (h - bev) + u * q.y * (h - bev))
		mid.append(c + r * q.x * h + u * q.y * h)
		back.append(bc + r * q.x * (h - bev) + u * q.y * (h - bev))
	# the face
	b.paint(Color(0.7, 0.9, 0.0, 1.0), P_GLYPH)
	b.group()
	var i0: int = b.add(front[0], Vector2(0, 0))
	var i1: int = b.add(front[1], Vector2(1, 0))
	var i2: int = b.add(front[2], Vector2(1, 1))
	var i3: int = b.add(front[3], Vector2(0, 1))
	b.tri(i0, i1, i2, n)
	b.tri(i0, i2, i3, n)
	# the bevels and the back (no glyph)
	b.paint(Color(0.5, 0.6, 0.0, 0.0), P_GLYPH)
	for ring_pair in [[front, mid], [mid, back]]:
		var ra: Array = ring_pair[0]
		var rb: Array = ring_pair[1]
		for j in 4:
			var j2 := (j + 1) % 4
			b.group()
			var a0: int = b.add(ra[j], Vector2(0, 0))
			var a1: int = b.add(ra[j2], Vector2(1, 0))
			var a2: int = b.add(rb[j2], Vector2(1, 1))
			var a3: int = b.add(rb[j], Vector2(0, 1))
			var o: Vector3 = ((ra[j] as Vector3) + (ra[j2] as Vector3) + (rb[j] as Vector3) + (rb[j2] as Vector3)) * 0.25 - c
			b.tri(a0, a1, a2, o)
			b.tri(a0, a2, a3, o)
	b.group()
	var k0: int = b.add(back[0], Vector2(0, 0))
	var k1: int = b.add(back[1], Vector2(1, 0))
	var k2: int = b.add(back[2], Vector2(1, 1))
	var k3: int = b.add(back[3], Vector2(0, 1))
	b.tri(k0, k1, k2, -n)
	b.tri(k0, k2, k3, -n)


# ---------------- the lower body ----------------

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_FUR)
		M.leg_tube(b, side, M.LEG_TOP, M.LEG_BOT, 0.0, 18, true)
		_foot(b, side)
	_cache["lower"] = _bulked(b)
	return _cache["lower"]


# A big furry yeti's foot, flat on the floor, three fat toes in front with hooked claws of ice.
static func _toe_pts(side: float, k: int) -> Array:
	var x := M.HIP_X * side
	var u := float(k - 1)
	var spread := u * 0.3 * side
	var dir := Vector3(sin(spread), 0.0, cos(spread))
	var root := Vector3(x + u * 0.03 * side, 0.034, 0.12)
	var len := 0.075 - absf(u) * 0.012
	return [root, root + dir * len * 0.5 + Vector3(0, 0.003, 0), root + dir * len + Vector3(0, -0.008, 0)]


static func _foot(b, side: float) -> void:
	var x := M.HIP_X * side
	var path := K.spline([Vector3(x, 0.06, -0.11), Vector3(x, 0.068, -0.04), Vector3(x, 0.055, 0.05), Vector3(x, 0.04, 0.13)], 12)
	var n := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_FUR)
	b.sweep(path, Vector3.UP, 16, func(i: int, j: int) -> Vector2:
		var t := float(i) / (n - 1)
		var w := 0.046 + 0.018 * smoothstep(0.2, 0.85, t)
		var h := lerpf(0.06, 0.036, smoothstep(0.2, 1.0, t))
		var a := TAU * j / 16.0
		var yy := sin(a) * h
		yy = maxf(yy, -((path[i] as Vector3).y - 0.004))
		var round_end := lerpf(0.6, 1.0, sqrt(smoothstep(0.0, 0.2, t))) * (1.0 - 0.25 * smoothstep(0.85, 1.0, t))
		return Vector2(cos(a) * w * round_end, yy), true)
	for k in 3:
		_finger(b, _toe_pts(side, k), 0.021, 0.04, Vector3.DOWN, P_FUR)


# The kilt: long locks of fur from his waist to mid-thigh in two rows all the way round, hanging over a hull round his
# hips and both thighs (so they hang between the thighs in front and behind like a skirt), flaring a little at the
# hem. Skinned to his hips at the top, easing onto the thigh on its side lower down (both in the middle), so they ride
# his legs in a run.
static func _kilt_weights(p: Vector3) -> Dictionary:
	# (in front and at the sides the thigh swings up into the kilt: there the locks go over to the thigh from nearly
	# their roots, so
	# they lift with it, and split sharply between the legs)
	var front := smoothstep(-0.06, 0.06, p.z)
	var t := lerpf(smoothstep(1.13, 0.88, p.y), smoothstep(1.25, 1.08, p.y), front)
	var sw := lerpf(0.09, 0.03, front)
	var s := smoothstep(-sw, sw, p.x)
	var out := {"hips": 1.0 - t}
	if t * s > 0.001:
		out["upperleg.l"] = t * s
	if t * (1.0 - s) > 0.001:
		out["upperleg.r"] = t * (1.0 - s)
	return out


static var _hull_t := {}


# How far out from his middle (0, y, zc) his hips and thighs reach the way `a` points (0 his left, PI / 2 his front):
# the support of the torso's ring and both thighs' circles (after his build).
static func hull_r(y: float, a: float) -> float:
	var key := Vector2i(roundi(y * 200.0), roundi(fposmod(a, TAU) * 40.0))
	if _hull_t.has(key):
		return _hull_t[key]
	var yy := roundi(y * 200.0) / 200.0
	var aa := roundi(fposmod(a, TAU) * 40.0) / 40.0
	var dir := Vector3(cos(aa), 0.0, sin(aa))
	var c := Vector3(0.0, yy, FH._zc(clampf(yy, M.CROTCH_Y, 1.4)))
	var best := 0.0
	if yy > M.CROTCH_Y + 0.005:
		for j in 32:
			var p := FH.bulk(M.torso_point(yy, TAU * j / 32.0))
			best = maxf(best, (p - c).dot(dir))
	if yy < M.LEG_TOP:
		for side: float in [-1.0, 1.0]:
			for j in 24:
				var p := FH.bulk(M.leg_point(side, yy, TAU * j / 24.0))
				best = maxf(best, (p - c).dot(dir))
	_hull_t[key] = best
	return best


static func hull_pt(y: float, a: float, d: float) -> Vector3:
	var c := Vector3(0.0, y, FH._zc(clampf(y, M.CROTCH_Y, 1.4)))
	return c + Vector3(cos(a), 0.0, sin(a)) * (hull_r(y, a) + d)


static func _kilt_mesh() -> ArrayMesh:
	if _cache.has("kilt"):
		return _cache["kilt"]
	var b := K.Bag.new()
	b.use(_kilt_weights)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8807
	for row in 2:
		var nk: int = [24, 20][row]
		var y0: float = [1.25, 1.17][row]
		for k in nk:
			var a := TAU * (float(k) + 0.5 * row) / nk + rng.randf_range(-0.05, 0.05)
			# (shorter in front, where the thighs swing up into it)
			var front := maxf(sin(a), 0.0)
			var ln: float = lerpf(0.36, 0.25, front) * [1.0, 0.82][row] * rng.randf_range(0.78, 1.12)
			var sway := rng.randf_range(-0.07, 0.07)
			var pts := []
			for i in 5:
				var t := float(i) / 4.0
				var y := y0 - ln * t
				var d := lerpf(0.004 + 0.012 * row, 0.03 + 0.014 * row, t * t) + 0.004 * row + 0.012 * front * t
				pts.append(hull_pt(y, a + sway * t * t, d))
			var nrm := Vector3(cos(a), 0.15, sin(a)).normalized()
			FH.lock(b, pts, nrm, 0.036 - 0.004 * row, 0.008)
	# a short flap of fur in the middle of his front, between the legs (on his hips alone: no thigh lifts into it)
	b.use(func(_q: Vector3) -> Dictionary: return {"hips": 1.0})
	for k in 5:
		var a := PI * 0.5 + (k - 2) * 0.09
		var ln := 0.23 - 0.025 * absf(k - 2)
		var pts := []
		for i in 5:
			var t := float(i) / 4.0
			pts.append(hull_pt(1.15 - ln * t, a, 0.012 + 0.014 * t))
		FH.lock(b, pts, Vector3(cos(a), 0.15, sin(a)).normalized(), 0.034, 0.008)
	# the legs' shag, from under the kilt's hem to the ankles: rows of tufts all round each leg, hanging down and out,
	# longest and widest flaring over the ankles. None on the inside of the thighs (the other leg brushes past
	# there) or in the back of the knee (the calf folds into the thigh crouching).
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		for row in 15:
			var y := lerpf(1.04, 0.13, row / 14.0)
			var n := 5
			for k in n:
				var a := TAU * (k + 0.5 * (row % 2)) / n + rng.randf_range(-0.2, 0.2)
				var sx := sin(a)
				var cz := cos(a)
				if sx < -0.45 and y > 0.68:
					continue
				if cz < -0.55 and y > 0.5 and y < 0.76:
					continue
				var yy := y + rng.randf_range(-0.03, 0.03)
				var root := FH.bulk(M.leg_point(side, yy, a, 0.0))
				var nrm := (FH.bulk(M.leg_point(side, yy, a, 0.02)) - root).normalized()
				var low := smoothstep(0.45, 0.15, yy)
				var ln := lerpf(0.075, 0.11, low) * rng.randf_range(0.7, 1.35)
				var across := Vector3.UP.cross(nrm).normalized() * rng.randf_range(-0.4, 0.4)
				var out := lerpf(0.15, 0.5, low) + rng.randf_range(0.0, 0.35)
				_tuft(b, root, nrm, Vector3.DOWN + nrm * out + across, ln, lerpf(0.02, 0.027, low) * rng.randf_range(0.8, 1.2), rng.randf_range(0.2, 0.6))
	_cache["kilt"] = FH.finish(b.commit())
	return _cache["kilt"]


# The snow: ribbons spiralling round his hips over the kilt and down each leg, and a whirl round each foot.
static func _snow_mesh() -> ArrayMesh:
	if _cache.has("snow"):
		return _cache["snow"]
	var b := K.Bag.new()
	# round the hips: three broad ribbons, a turn each, from the waist down over the kilt
	b.use(_kilt_weights)
	for k in 3:
		var rows := []
		var uvs := []
		var nr := 24      # (36 before the Dec 14 triangle trim: still under 2 mm off the curve)
		for i in nr + 1:
			var t := float(i) / nr
			var y := lerpf(1.27, 0.93, t)
			var a := PI * 0.5 + k * TAU / 3.0 + t * TAU * 0.95
			var d := lerpf(0.04, 0.08, t) + 0.008 * k
			var w := lerpf(0.06, 0.14, sin(PI * minf(t * 1.15, 1.0)))
			var row := []
			var urow := []
			for j in 5:
				var s := float(j) / 4.0
				row.append(hull_pt(clampf(y + (s - 0.5) * w, 0.8, 1.32), a - (s - 0.5) * 0.18, d + 0.01 * (s - 0.5)))
				urow.append(Vector2(t, s))
			rows.append(row)
			uvs.append(urow)
		b.paint(Color(0.2 + 0.3 * k, 0, 0, 1), V_SNOW)
		b.group()
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - 0.0), false, uvs)
	# down each leg: three ribbons a leg, spiralling down from the kilt's hem to the foot, standing further off as they go
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var rows := []
			var uvs := []
			var nr := 28      # (34 before the Dec 14 triangle trim)
			for i in nr + 1:
				var t := float(i) / nr
				var y := lerpf(0.93, 0.08, t)
				var a := k * TAU / 3.0 + side * t * TAU * 1.15 + 0.6
				var d := 0.05 + 0.04 * t * t + 0.006 * k
				var w := lerpf(0.06, 0.11, t) * sin(PI * clampf(t * 1.1 + 0.05, 0.0, 1.0)) + 0.008
				var row := []
				var urow := []
				for j in 5:
					var s := float(j) / 4.0
					var yy := y + (s - 0.5) * w
					row.append(FH.bulk(M.leg_point(side, clampf(yy, 0.09, 1.0), a, d)))
					urow.append(Vector2(t, s))
				rows.append(row)
				uvs.append(urow)
			b.paint(Color(0.1 + 0.27 * k + 0.12 * side, 0, 0, 1), V_SNOW)
			b.group()
			var lc := M.leg_center(side, 0.5)
			b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - lc.x, 0.0, p.z - lc.z), false, uvs)
	# the whirl round each foot: an oval ring of snow a little off the floor, rising toward its rim
	for side: float in [-1.0, 1.0]:
		var fc := Vector3(M.HIP_X * side, 0.0, 0.03)
		b.use(_at(Vector3(M.HIP_X * side, 0.05, 0.02)))
		b.paint(Color(0.2 + 0.5 * side, 0, 0, 1), V_SWIRL)
		var rows := []
		var uvs := []
		for i in 6:
			var r := float(i) / 5.0
			var row := []
			var urow := []
			for j in 25:
				var an := TAU * j / 24.0
				var rx := lerpf(0.08, 0.17, r)
				var rz := lerpf(0.15, 0.24, r)
				row.append(fc + Vector3(cos(an) * rx * side, lerpf(0.012, 0.085, r * r), sin(an) * rz))
				urow.append(Vector2(float(j) / 24.0, r))
			rows.append(row)
			uvs.append(urow)
		b.group()
		b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3.UP, false, uvs)
	_cache["snow"] = TH.drop_flat(FH.finish(b.commit()))
	return _cache["snow"]


# ---------------- the wings ----------------

const WING_ROOT := Vector3(0.12, 1.71, -0.2)
const WING_SCALE := 0.88


# Ice wings: demon_wings.gd's skin (panes of frosted, cracked ice: WING_SKIN) on bones of faceted crystal of our own,
# crystals at the elbow and the wrist, crystal points for claws; tagged for wing_motion as the demon wings are.
static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mats := [_wing_skin(), FH.material()]
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = _wing_mesh(side)
		mi.scale = Vector3.ONE * WING_SCALE
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
	return n


static func _wing_mesh(side: float) -> ArrayMesh:
	var key := "wing%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var src := DemonWings.mesh(side)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(0))
	var b := K.Bag.new()
	b.use(["hips"])
	var m := Vector3(side, 1.0, 1.0)
	var S: Vector3 = DemonWings.S
	var E: Vector3 = DemonWings.E
	var W: Vector3 = DemonWings.W
	var rng := RandomNumberGenerator.new()
	rng.seed = 3301
	var mp := func(pts: Array) -> Array:
		var o := []
		for p: Vector3 in pts:
			o.append(p * m)
		return o
	# the root growing out of his back into the arm, the upper arm, the forearm: faceted ice
	var root := K.spline([Vector3(-0.1, -0.04, 0.07), Vector3(-0.02, 0.0, 0.0), E * 0.45], 6)
	FH.beam(b, mp.call(root), Vector3.FORWARD, 7, func(t: float) -> float: return lerpf(0.1, 0.06, t), 0.35, 0.35)
	var upper := K.spline([E * 0.4, E * 0.75, E], 6)
	FH.beam(b, mp.call(upper), Vector3.FORWARD, 6, func(t: float) -> float: return lerpf(0.058, 0.04, t), 0.45, 0.45)
	var fore := K.spline([E, E.lerp(W, 0.5) + Vector3(0, 0.02, 0.01), W], 8)
	FH.beam(b, mp.call(fore), Vector3.FORWARD, 6, func(t: float) -> float: return lerpf(0.046, 0.034, t) + 0.01 * g(t - 0.5, 0.2), 0.5, 0.5)
	# the fingers, each to a long crystal point
	for f in DemonWings.FINGERS:
		var fp := K.spline([W, W + (f[0] as Vector3), W + (f[1] as Vector3)], 10)
		FH.beam(b, mp.call(fp), Vector3.FORWARD, 5, func(t: float) -> float: return lerpf(0.028, 0.01, t), 0.55, 0.55)
		var tip: Vector3 = W + (f[1] as Vector3)
		var dir: Vector3 = ((f[1] as Vector3) - (f[0] as Vector3)).normalized()
		FH.crystal(b, (tip - dir * 0.02) * m, dir * m, 0.1, 0.012, 5, 0.55, 0.0, 0.8, 0.9)
	# knuckles of crystal: a cluster at the elbow, a bigger one at the wrist (up and back), the thumb a long point
	for e in [[E, 4, 0.07, 0.016], [W, 6, 0.1, 0.02]]:
		var at: Vector3 = e[0]
		for k in int(e[1]):
			var d := Vector3(rng.randf_range(-0.5, 0.6), 1.0, rng.randf_range(-0.7, 0.3))
			FH.crystal(b, (at + Vector3(0, -0.005, 0)) * m, d * m, float(e[2]) * rng.randf_range(0.6, 1.15), float(e[3]) * rng.randf_range(0.7, 1.0), 6, 0.33, rng.randf(), rng.randf_range(0.45, 0.85), 0.75)
	FH.crystal(b, (W + Vector3(0.0, 0.02, 0.02)) * m, Vector3(0.25, 1.0, 0.45) * m, 0.16, 0.016, 5, 0.5, 0.0, 0.75, 0.9)
	# spikes along the forearm's leading edge, raked back
	for k in 4:
		var t := 0.2 + 0.2 * k
		var at := E.lerp(W, t) + Vector3(0, 0.03, 0)
		FH.crystal(b, at * m, Vector3(-0.35, 1.0, -0.15) * m, lerpf(0.06, 0.085, t), 0.012, 5, 0.4, rng.randf(), 0.6, 0.7)
	var bones := FH.finish(b.commit_rigid())
	var arr := bones.surface_get_arrays(0)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	WingMotion.tag(out, WingMotion.membrane(S, E, W, DemonWings.FINGERS))
	_cache[key] = out
	return out


static func _wing_skin() -> ShaderMaterial:
	return K.material("frost_demon_wing", WING_HEAD + FH.UNIFORMS + WING_V + FH.NOISE + WING_F, FH.params())


# The wings' skin (demon_wings.gd's mesh: UV.x along the fingers, UV.y panel + across, COLOR.r 1 mid-panel): panes of
# ice cracked into cells (some lilac), the cracks pale and glowing, frosted white toward the bones and the trailing
# edge, see-through between.
const WING_HEAD := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, diffuse_burley;
"""

const WING_V := """
varying vec2 pv;
varying float thin;
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
"""

const WING_F := """
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	vec2 q = vec2(pv.x * 5.5, across * 3.2 + panel * 3.7);
	vec2 cl = cell2(q);
	float fw = max(fwidth(cl.x), 1e-3);
	float crack = 1.0 - smoothstep(0.025, 0.055 + fw, cl.x);
	vec2 cl2 = cell2(q * 2.6 + vec2(11.0, 3.0));
	float fw2 = max(fwidth(cl2.x), 1e-3);
	float crack2 = 1.0 - smoothstep(0.015, 0.035 + fw2, cl2.x);
	float facing = min(abs(dot(NORMAL, VIEW)), 1.0);
	float fr = pow(1.0 - facing, 2.0);
	float bone = 1.0 - smoothstep(0.0, 0.3, thin);
	float trail = smoothstep(0.84, 0.99, pv.x);
	vec3 c = mix(ice_col, ice_edge_col, 0.3 + 0.35 * pv.x);
	c = mix(c, lilac_col, smoothstep(0.55, 0.95, cl.y) * (0.35 + 0.4 * pv.x));
	c = mix(c, ice_deep_col, smoothstep(0.35, 0.0, cl.y) * 0.3);
	c = mix(c, ice_edge_col, crack * 0.8 + crack2 * 0.35);
	c = mix(c, snow_col, trail * 0.7 + bone * 0.3);
	c = mix(c, ice_edge_col, fr * 0.4);
	ALBEDO = lin(c);
	ALPHA = clamp(0.32 + 0.12 * cl.y + 0.25 * fr + 0.45 * crack + 0.18 * crack2 + 0.45 * trail + 0.3 * bone, 0.0, 0.95);
	ROUGHNESS = 0.1;
	SPECULAR = 0.7;
	EMISSION = lin(glow_col) * (crack * 0.4 + crack2 * 0.1 + 0.04) + lin(ice_edge_col) * trail * 0.08;
	BACKLIGHT = lin(ice_edge_col) * 0.4;
}
"""


# Straight up, leant in toward the head by what the arm's fall will turn a thing at `p` out (its share of the upper
# arm's weight times most of the fall).
static func _lean(p: Vector3, side: float) -> Vector3:
	var arm := 0.0
	var w: Dictionary = M.body_weights(p)
	for k: String in w:
		if k.begins_with("upperarm"):
			arm += float(w[k])
	return Vector3(0.0, 1.0, 0.0).rotated(Vector3.BACK, arm * 1.2 * side)
