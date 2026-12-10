# The Air Elemental (demon; the four Elementals against the Four Seasons, Dec 8: Ted's pick). An ORIGINAL design (the
# SDXL pictures in tools/previews/concepts/beasts/elem_air_* were mood only): a violet storm wraith of wind and smoke.
# Dark and violet, wind and smoke: not the Storm Seraph's grey cloud gown. Menace with whimsy in it.
#   - his body of its own (Characters.TALL_FIGURE has no entry: only his own pieces mix with him), shaped on the tall
#     men's figure (tall_figure_m.gd, M: every joint bends as theirs do) and made his by elemental_air_head.gd's bulk():
#     lean and muscular, broad shoulders over a waist pulled in, long sinewy arms; dark violet skin with fibres in it,
#     abdominals, a violet glow under his breastbone, and lightning crackling over him (the shader);
#   - long clawed fingers (four and a thumb, hooked black claws) and clawed feet (three long toes and a dewclaw);
#   - from the hips down he is wrapped in smoke: ribbons of it spiralling round each leg, a twisted sash of it at his
#     hips, ragged strands hanging from it over each thigh, a smoky loincloth before and behind, all of it rolling,
#     fluttering and blowing away into wisps at its edges and ends (the shader); he still has legs for the animations;
#   - a train of three smoke streamers from the small of his back to the floor, curling up at the end, swaying on four
#     bones of their own (Sway), streaming back when he runs;
#   - a tiny whirlwind of his own beside his right foot, turning, with a green leaf caught in it going round and round;
#   - wings of storm: demon_wings.gd's wing, the membrane dark violet cloud rolling across it, lightning crackling
#     along its fingers, the trailing edge blowing away into smoke (tagged for wing_motion.gd);
#   - his head and crown: elemental_air_head.gd (ram's horns with lightning arcing between them).
# Model space at rest (tall_kit.gd), skinned by the Bag; one shader (the head file's) for all of him but his wings.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const EAH = preload("res://scripts/tall/elemental_air_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

const MOUTH_ROLES := ["demon"]
const NAME := "ElementalAir"
const LABEL := "Air Elemental"
const ROLE := "demon"
const CROWN := "horns_storm"
const CROWN_LABEL := "Storm horns"
const PALETTE := EAH.PALETTE

const P_SKIN := EAH.P_SKIN
const P_SMOKE := EAH.P_SMOKE
const P_SPIKE := EAH.P_SPIKE
const P_LEAF := EAH.P_LEAF
const P_WIND := EAH.P_WIND

const CLAW := 1.0

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, role: String, _skin_hex: String) -> void:
	var tail := Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var m := material()
	match slot:
		"head":
			var hm := m
			var mouth := role in MOUTH_ROLES
			if mouth:
				# (his own copy: the throat's storm brightens with his jaw alone)
				hm = EAH.own(m)
				MouthRig.mouth_material(sk, hm)
			EAH.add(sk, hm, mouth)
		"upper":
			K.put(sk, "Air_Body", _upper_mesh(), m)
		"lower":
			K.put(sk, "Air_Legs", _lower_mesh(), m)
			K.put(sk, "Air_Wraps", _wraps_mesh(), m)
			K.put(sk, "Air_Train", Sway.remapped(_tail_mesh(), sk, tail), m)
			var whirl := K.hang(sk, "foot.r", "AirWhirl", _whirl_mesh(), m)
			(whirl.get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if tail and sk.get_node_or_null("ElementalAirSway") == null:
				var s := Sway.new()
				s.name = "ElementalAirSway"
				sk.add_child(s)


static func hull() -> PackedVector3Array:
	return EAH.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return EAH.crown(hull_pts, material())


# ---------------- his material: the head file's shader, its lightning calmed ----------------

# Ted, Dec 10 (T13): "The Air Elemental is bad-ass, but the lightning is too frequent/chaotic. Can we slow it down a
# bit?" The shader is elemental_air_head.gd's (EAH); every piece of him draws it through here, with the lines that time
# the lightning swapped for calmer ones (CALM: each [what EAH has, what he draws]). Measured in code (the shaders'
# timing ported, run over 600 s): the skin's crackle re-rolls 4 times a second, not 9, over fewer patches, each strike
# flaring and fading over its quarter second (15.2 -> 5.6 strikes a second over his chest); the horn arcs 4.6 slots a
# second, not 11, two in five empty, each flaring and fading (6.1 -> 2.2); the flicker over it all slower and
# shallower; the storm in his smoke 2.5 a second, not 6. If EAH's lines change so one no longer matches, he draws EAH's
# shader unchanged and says so (push_error) rather than half of it.
const CALM := [
	["\tfloat beat = floor(TIME * 9.0);\n\tvec3 w = p",
		"\tfloat tt = TIME * 4.0;\n\tfloat beat = floor(tt);\n\tfloat ph = fract(tt);\n\tfloat env = smoothstep(0.0, 0.05, ph) * (1.0 - smoothstep(0.35, 0.95, ph)) * (0.85 + 0.15 * cos(ph * 25.0));\n\tvec3 w = p"],
	["\tfloat on = smoothstep(0.42, 0.52, n3(p * 2.3", "\tfloat on = smoothstep(0.47, 0.57, n3(p * 2.3"],
	["1.0 - smoothstep(0.0, 0.14, edge)) * mask * on;", "1.0 - smoothstep(0.0, 0.14, edge)) * mask * on * env;"],
	["\tfloat flick = 0.75 + 0.25 * sin(TIME * 23.0) * sin(TIME * 7.3 + 1.0);",
		"\tfloat flick = 0.86 + 0.14 * sin(TIME * 9.0) * sin(TIME * 3.1 + 1.0);"],
	["floor(TIME * 6.0 + seed * 3.0)", "floor(TIME * 2.5 + seed * 3.0)"],
	["\t\tfloat slot = floor(TIME * 11.0);\n\t\tfloat pick = floor(h3(vec3(slot, 5.0, 2.0)) * 4.0);\n\t\tfloat id = floor(vc.a * 3.0 + 0.5);\n\t\tif (abs(pick - id) > 0.5) { discard; }\n\t\tc = bolt_hot_col;\n\t\temit = lin(bolt_hot_col) * 5.0 + lin(bolt_col) * 3.0;",
		"\t\tfloat st = TIME * 4.6;\n\t\tfloat slot = floor(st);\n\t\tfloat sp = fract(st);\n\t\tfloat pick = floor(h3(vec3(slot, 5.0, 2.0)) * 5.0);\n\t\tfloat id = floor(vc.a * 3.0 + 0.5);\n\t\tfloat env = smoothstep(0.0, 0.04, sp) * (1.0 - smoothstep(0.45, 0.92, sp)) * (0.8 + 0.2 * cos(sp * 30.0));\n\t\tif (abs(pick - id) > 0.5 || env < 0.04) { discard; }\n\t\tc = bolt_hot_col * env;\n\t\temit = (lin(bolt_hot_col) * 5.0 + lin(bolt_col) * 3.0) * env;"],
]


static func material() -> ShaderMaterial:
	if _cache.has("calm_mat"):
		return _cache["calm_mat"]
	var code := calm_code()
	if code == "":
		_cache["calm_mat"] = EAH.material()
		return _cache["calm_mat"]
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	_cache["calm_mat"] = K.material("elemental_air_calm", "shader_type spatial;\nrender_mode diffuse_burley;\n" + code, params)
	return _cache["calm_mat"]


# EAH's shader code with CALM's lines swapped in ("" if any of them is missing from it).
static func calm_code() -> String:
	var code: String = EAH._code()
	for pair in CALM:
		if not code.contains(pair[0]):
			push_error("elemental_air.gd: EAH's shader no longer has \"%s\": he draws EAH's lightning unchanged" % str(pair[0]).left(50))
			return ""
		code = code.replace(pair[0], pair[1])
	return code


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# The bag's mesh with its first `count` points (all if -1) moved through EAH.bulk (his build), skinned as they were
# where the figure put them; normals from the moved shape, rest normals in CUSTOM1.
static func _bulked(b, count := -1) -> ArrayMesh:
	var n: int = b.v.size() if count < 0 else count
	var m0: ArrayMesh = b.commit()
	for i in n:
		b.v[i] = EAH.bulk(b.v[i])
	var a0 := m0.surface_get_arrays(0)
	var a1 := (b.commit() as ArrayMesh).surface_get_arrays(0)
	a1[Mesh.ARRAY_BONES] = a0[Mesh.ARRAY_BONES]
	a1[Mesh.ARRAY_WEIGHTS] = a0[Mesh.ARRAY_WEIGHTS]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a1, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return EAH.finish(out)


# A claw along the points: thick at the root, hooked, to a point.
static func _claw(b, pts: Array, r: float) -> void:
	var path := K.spline(pts, 8)
	b.group()
	b.paint(Color(0, 0, 0, CLAW), P_SPIKE)
	var base: int = b.v.size()
	b.round_tube(path, Vector3.UP, 7, func(t: float) -> float: return r * (1.0 - pow(t, 1.15) * 0.96))
	for q in range(base, b.v.size()):
		b.uv2[q] = Vector2(b.uv[q].y, 0.0)


# A long sinewy finger along the points (knuckled), its claw carried on from its end.
static func _finger(b, pts: Array, r: float, claw_len: float, curl: Vector3) -> void:
	var path := K.spline(pts, 9)
	var cnt := path.size()
	b.group()
	b.paint(Color(0, 0, 0, 1), P_SKIN)
	b.round_tube(path, Vector3.UP, 8, func(t: float) -> float:
		return r * (1.0 - 0.3 * t) * (1.0 + 0.16 * g(t - 0.36, 0.06) + 0.12 * g(t - 0.7, 0.05)))
	var last: Vector3 = path[cnt - 1]
	var dir: Vector3 = (last - (path[cnt - 2] as Vector3)).normalized()
	_claw(b, [last - dir * r * 0.8, last + dir * claw_len * 0.5 + curl * claw_len * 0.12, last + dir * claw_len * 0.85 + curl * claw_len * 0.5], r * 0.82)


# ---------------- the upper body: torso, arms, hands ----------------

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(0, 0, 0, 1), P_SKIN)
	M.torso(b, 48, 0.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0, 1), P_SKIN)
		M.arm(b, side)
		_hand(b, side)
	_cache["upper"] = _bulked(b)
	return _cache["upper"]


# A long, bony hand: a narrow palm, four long fingers curled a little, the thumb forward, black hooked claws.
static func _hand(b, side: float) -> void:
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var y0 := M.ARM_Y
	var rings := []
	for i in 8:
		var t := float(i) / 7.0
		var x := lerpf(0.972, 1.08, t)
		var hw := lerpf(0.035, 0.041, smoothstep(0.0, 0.45, t)) - 0.004 * smoothstep(0.85, 1.0, t)
		var hh := lerpf(0.026, 0.0155, smoothstep(0.0, 0.7, t))
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			var up := sin(a)
			ring.append(Vector3(x * side, y0 + up * (hh + 0.0025 * g(t - 0.86, 0.1) * maxf(up, 0.0)) - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_SKIN)
	b.tube(rings, false)
	b.group()
	b.blob(Vector3(1.076 * side, y0 - 0.003, z0), 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.012, 0.0145, 0.038))
	for f in 4:
		var z := z0 + lerpf(0.027, -0.027, f / 3.0)
		var len: float = [0.118, 0.132, 0.124, 0.1][f]
		var x0 := 1.07
		var spreadz := (z - z0) * 1.35
		var pts := [Vector3(x0 * side, y0 - 0.001, z), Vector3((x0 + len * 0.38) * side, y0 - 0.004, z0 + spreadz * 1.1),
				Vector3((x0 + len * 0.72) * side, y0 - 0.014, z0 + spreadz * 1.25), Vector3((x0 + len) * side, y0 - 0.032, z0 + spreadz * 1.35)]
		_finger(b, pts, 0.0088, 0.046, Vector3.DOWN)
	var thumb := [Vector3(0.99 * side, y0 - 0.006, z0 + 0.03), Vector3(1.03 * side, y0 - 0.014, z0 + 0.056),
			Vector3(1.07 * side, y0 - 0.026, z0 + 0.068)]
	_finger(b, thumb, 0.0105, 0.036, Vector3.DOWN)


# ---------------- the lower body: legs, feet ----------------

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0, 1), P_SKIN)
		M.leg_tube(b, side, M.LEG_TOP, 0.1, 0.0, 20, true)
		_foot(b, side)
	_cache["lower"] = _bulked(b)
	return _cache["lower"]


# A clawed foot: a narrow pad from the heel to the ball, three long splayed toes each with a hooked black claw down to
# the floor, a dewclaw behind.
static func _foot(b, side: float) -> void:
	var x := M.HIP_X * side
	var path := K.spline([Vector3(x, 0.06, -0.1), Vector3(x, 0.068, -0.04), Vector3(x, 0.054, 0.05), Vector3(x, 0.042, 0.1)], 12)
	var n := path.size()
	b.group()
	b.paint(Color(0, 0, 0, 1), P_SKIN)
	b.sweep(path, Vector3.UP, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (n - 1)
		var w := 0.036 + 0.01 * smoothstep(0.2, 0.9, t)
		var h := lerpf(0.058, 0.036, smoothstep(0.2, 1.0, t))
		var a := TAU * j / 14.0
		var yy := sin(a) * h
		yy = maxf(yy, -((path[i] as Vector3).y - 0.004))
		var round_end := lerpf(0.6, 1.0, sqrt(smoothstep(0.0, 0.2, t)))
		return Vector2(cos(a) * w * round_end, yy), true)
	for k in 3:
		var u := float(k - 1)
		var spread := u * 0.3 * side
		var dir := Vector3(sin(spread), 0.0, cos(spread))
		var root := Vector3(x + u * 0.024 * side, 0.046, 0.08)
		var len := 0.105 - absf(u) * 0.014
		var pts := [root, root + dir * len * 0.45 + Vector3(0, 0.003, 0), root + dir * len * 0.85 + Vector3(0, -0.01, 0),
				root + dir * len + Vector3(0, -0.018, 0)]
		_finger(b, pts, 0.0155, 0.05, Vector3.DOWN)
	_claw(b, [Vector3(x, 0.06, -0.1), Vector3(x, 0.045, -0.128), Vector3(x, 0.022, -0.142), Vector3(x, 0.006, -0.138)], 0.012)


# ---------------- the smoke round his legs and hips ----------------

const SASH_Y := 1.155

static func _wraps_mesh() -> ArrayMesh:
	if _cache.has("wraps"):
		return _cache["wraps"]
	var b := K.Bag.new()
	b.use(M.rule())
	var rng := RandomNumberGenerator.new()
	rng.seed = 30211
	for side: float in [-1.0, 1.0]:
		for k in 2:
			_leg_wrap(b, side, k, rng)
	_sash(b)
	for side: float in [-1.0, 1.0]:
		var angles := [0.35, 1.5, 2.65]
		for k in angles.size():
			_strand(b, side, float(angles[k]) + rng.randf_range(-0.12, 0.12), rng)
	var n := b.v.size()
	b.use(_cloth_weights)
	_cloth(b, 1.0, rng)
	_cloth(b, -1.0, rng)
	var mesh := _bulked(b, n)
	_cache["wraps"] = mesh
	return mesh


# One thin ribbon of smoke spiralling loosely down a leg from under the sash toward the ankle, swelling in the middle and
# thinning to wisps at both ends; the two on a leg at their own depths so they never touch. Where it ends it curls off
# the leg into the air (on the same bones as the shin, so it moves with it).
static func _leg_wrap(b, side: float, k: int, rng: RandomNumberGenerator) -> void:
	var y0 := 1.11 - 0.05 * k
	var y1 := 0.2 + 0.12 * k
	var turns := 1.55 + 0.4 * k
	var a0 := 0.4 + k * PI + rng.randf_range(-0.3, 0.3)
	var hw0 := 0.034 - 0.004 * k
	var d0 := 0.013 + 0.01 * k
	var steps := 48
	var sides := 8
	var rings := []
	var uv2s := []
	var length := 0.0
	var last := Vector3.ZERO
	var ph := rng.randf() * TAU
	var a_end := 0.0
	for i in steps + 1:
		var t := float(i) / steps
		var y := lerpf(y0, y1, t)
		var a := a0 + turns * TAU * t
		a_end = a
		var r := M.leg_r(clampf(y, M.LEG_BOT, M.LEG_TOP))
		# the path's direction in (round, up) on the leg: across it is at right angles
		var ds := turns * TAU * r
		var dy := y1 - y0
		var dl := Vector2(ds, dy).normalized()
		var w := hw0 * (0.12 + 0.95 * pow(sin(PI * t), 0.7)) * (1.0 + 0.2 * sin(t * 15.0 + ph))
		var dd := d0 + 0.004 * (0.5 + 0.5 * sin(t * 13.0 + ph * 1.7))
		var ring := []
		var urow := []
		for j in sides:
			var an := TAU * j / sides
			var ac := cos(an)
			var yy := clampf(y + dl.x * ac * w, M.LEG_BOT, M.LEG_TOP)
			var aa := a - dl.y * ac * w / r
			ring.append(M.leg_point(side, yy, aa, dd + sin(an) * 0.0024))
			urow.append(Vector2(t, ac))
		var mid := M.leg_point(side, y, a, dd)
		if i > 0:
			length += mid.distance_to(last)
		last = mid
		rings.append(ring)
		uv2s.append(urow)
	b.group()
	b.paint(Color(0, length, 0, rng.randf()), P_SMOKE)
	var base: int = b.v.size()
	b.tube(rings, false)
	for i in rings.size():
		for j in sides:
			b.uv2[base + i * sides + j] = uv2s[i][j]
	# the curl off the leg at its lower end: out, round and up, thinning away
	var yc := clampf(y1 + 0.01, M.LEG_BOT, M.LEG_TOP)
	var p0 := M.leg_point(side, yc, a_end, d0)
	var outv := (M.leg_point(side, yc, a_end, d0 + 0.05) - p0).normalized()
	var tang := (M.leg_point(side, yc, a_end + 0.1, d0) - M.leg_point(side, yc, a_end - 0.1, d0)).normalized()
	var pts := [p0, p0 + outv * 0.03 + tang * 0.02 + Vector3(0, 0.01, 0), p0 + outv * 0.07 + tang * 0.025 + Vector3(0, 0.04, 0),
			p0 + outv * 0.085 - tang * 0.005 + Vector3(0, 0.085, 0), p0 + outv * 0.06 - tang * 0.03 + Vector3(0, 0.11, 0)]
	EAH.ribbon_free(b, pts, outv, 20, func(t: float) -> float: return 0.014 * (1.0 - 0.8 * t) + 0.002,
			func(t: float) -> float: return 0.0025 * (1.0 - 0.6 * t) + 0.0005, func(t: float) -> float: return 1.4 * t, rng.randf(), P_SMOKE, 6)


# The sash: two ribbons of smoke twisted round each other round his hips (loops: COLOR.b 1, no ends to blow away).
static func _sash(b) -> void:
	for k in 2:
		var path := []
		var acr := []
		var nrm := []
		var n := 64
		for i in n + 1:
			var a := TAU * float(i) / n - PI * 0.5
			var y := SASH_Y + 0.016 * sin(a * 3.0 + k * PI)
			var d := 0.03 + 0.006 * (0.5 + 0.5 * cos(a * 3.0 + k * PI)) + 0.004 * k
			path.append(M.torso_out(y, a, d, 0.0))
			nrm.append(M.torso_normal(y, a, 0.0))
			acr.append(Vector3.UP)
		var base: int = b.v.size()
		EAH.ribbon(b, path, acr, nrm, func(_t: float) -> float: return 0.02, func(_t: float) -> float: return 0.006, 0.5 + 0.3 * k)
		for q in range(base, b.v.size()):
			b.col[q] = Color(0, 0.5, 1.0, b.col[q].a)


# A ragged strand hanging from the sash down the outside of a thigh to about the knee, swirling a little round it.
static func _strand(b, side: float, a0: float, rng: RandomNumberGenerator) -> void:
	var yb := rng.randf_range(0.7, 0.84)
	var steps := 20
	var path := []
	var acr := []
	var nrm := []
	var swirl := rng.randf_range(-0.35, 0.35)
	for i in steps + 1:
		var t := float(i) / steps
		var y := lerpf(SASH_Y - 0.01, yb, t)
		var a := a0 + swirl * t * t
		var d := 0.042 + 0.012 * t
		var p := M.leg_point(side, clampf(y, M.LEG_BOT, M.LEG_TOP), a, d)
		path.append(p)
		var tan := (M.leg_point(side, clampf(y, M.LEG_BOT, M.LEG_TOP), a + 0.02, d) - M.leg_point(side, clampf(y, M.LEG_BOT, M.LEG_TOP), a - 0.02, d)).normalized()
		acr.append(tan)
		nrm.append((p - M.leg_center(side, clampf(y, M.LEG_BOT, M.LEG_TOP))).normalized())
	var wid := rng.randf_range(0.028, 0.038)
	EAH.ribbon(b, path, acr, nrm, func(t: float) -> float: return wid * (1.0 - 0.8 * t * t) + 0.003,
			func(t: float) -> float: return 0.003 + 0.002 * sin(PI * t), rng.randf())


# The loincloth of smoke before (front 1) and behind (-1): a broad ragged panel hanging from the sash, held clear of his
# thighs, skinned to his hips at the top and easing onto both thighs lower down (gargoyle.gd's tabard).
static func _cloth_weights(p: Vector3) -> Dictionary:
	var t := smoothstep(1.08, 0.88, p.y)
	var s := 0.5 + 0.22 * clampf(p.x / 0.1, -1.0, 1.0)
	return {"hips": 1.0 - t, "upperleg.l": t * s, "upperleg.r": t * (1.0 - s)}


static func _cloth(b, face: float, rng: RandomNumberGenerator) -> void:
	var top := SASH_Y - 0.005
	var bot := 0.74 if face > 0.0 else 0.7
	var steps := 18
	var path := []
	var acr := []
	var nrm := []
	for i in steps + 1:
		var t := float(i) / steps
		var y := lerpf(top, bot, t)
		var z := 0.0
		# clear of his belly / seat and of both thighs (in the figure's shape: bulk() leaves his legs as they are)
		if y > M.CROTCH_Y + 0.01:
			var tp := M.torso_point(y, PI * 0.5 * face, 0.0)
			z = tp.z + 0.028 * face
		for sd: float in [-1.0, 1.0]:
			var lp := M.leg_point(sd, clampf(y, M.LEG_BOT, M.LEG_TOP), 0.0 if face > 0.0 else PI, 0.0)
			z = maxf(z, lp.z + 0.05) if face > 0.0 else minf(z, lp.z - 0.05)
		path.append(Vector3(0.0, y, z))
		acr.append(Vector3.RIGHT)
		nrm.append(Vector3(0, 0, face))
	var wid := 0.068 if face > 0.0 else 0.08
	EAH.ribbon(b, path, acr, nrm, func(t: float) -> float: return wid * (1.0 - 0.6 * t * t) + 0.008,
			func(_t: float) -> float: return 0.004, rng.randf())


# ---------------- the train: three smoke streamers from the small of his back (its own bones: Sway) ----------------

# Out of the sash behind him, down and back to the floor, out past his right heel and curling up at the end (never
# down between his legs); the three part a little as they go.
const TAIL := [Vector3(0.0, 1.15, -0.15), Vector3(0.0, 1.07, -0.25), Vector3(0.01, 0.9, -0.37), Vector3(0.03, 0.7, -0.49),
		Vector3(0.06, 0.5, -0.59), Vector3(0.11, 0.32, -0.67), Vector3(0.18, 0.19, -0.73), Vector3(0.27, 0.13, -0.75),
		Vector3(0.35, 0.16, -0.71), Vector3(0.39, 0.25, -0.64)]
const TAIL_SPLIT := [0.2, 0.42, 0.66]     # where along it the second, third and fourth bones take over


static func _tail_path() -> Array:
	if _cache.has("tail_path"):
		return _cache["tail_path"]
	var path := K.spline(TAIL, 72)
	_cache["tail_path"] = path
	return path


static func _tail_along() -> Array:
	if _cache.has("tail_along"):
		return _cache["tail_along"]
	var path := _tail_path()
	var acc := [0.0]
	for i in range(1, path.size()):
		acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	var total: float = acc[acc.size() - 1]
	var out := []
	for a in acc:
		out.append(float(a) / total)
	_cache["tail_along"] = out
	return out


static func _tail_mesh() -> ArrayMesh:
	if _cache.has("tail"):
		return _cache["tail"]
	var b := K.Bag.new()
	b.use(["hips"])
	var path := _tail_path()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5521
	# [sideways drift at the end, how much of the path, width, twist]
	for e: Array in [[0.0, 1.0, 0.07, 1.6], [-0.16, 0.8, 0.055, -1.9], [0.12, 0.68, 0.05, 2.4]]:
		var cnt := int(path.size() * float(e[1]))
		var pts := []
		for i in cnt:
			var t := float(i) / (path.size() - 1)
			var q: Vector3 = path[i]
			pts.append(q + Vector3(float(e[0]) * t * t, 0.03 * sin(t * 9.0 + float(e[0]) * 20.0) * t, 0.0))
		var fr := K.frames(pts, Vector3(0, 0, -1))
		var acr := []
		var nrm := []
		for i in pts.size():
			var t := float(i) / (pts.size() - 1)
			var tw := float(e[3]) * t * t
			var sd: Vector3 = fr[i][0]
			var up: Vector3 = fr[i][1]
			acr.append(sd * cos(tw) + up * sin(tw))
			nrm.append(up * cos(tw) - sd * sin(tw))
		var wid: float = e[2]
		EAH.ribbon(b, pts, acr, nrm, func(t: float) -> float: return wid * (0.55 + 0.7 * sin(PI * clampf(t * 0.85 + 0.1, 0.0, 1.0))),
				func(t: float) -> float: return 0.006 * (1.0 - 0.6 * t) + 0.001, rng.randf())
	var m := _commit_tail(b)
	_cache["tail"] = m
	return m


static func _tail_weights(t: float) -> Dictionary:
	var w := {}
	var prev := 1.0
	var shares := []
	for k in 3:
		var s := smoothstep(float(TAIL_SPLIT[k]) - 0.06, float(TAIL_SPLIT[k]) + 0.06, t)
		shares.append(prev - s)
		prev = s
	shares.append(prev)
	for k in 4:
		if float(shares[k]) > 0.001:
			w[Sway.BONES[k][2]] = shares[k]
	return w


# The Bag's commit, then each vertex's weights from how far along the train the nearest point of its path is.
static func _commit_tail(b) -> ArrayMesh:
	var path := _tail_path()
	var along := _tail_along()
	var mesh: ArrayMesh = b.commit()
	var arr := mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in vs.size():
		var best := INF
		var t := 0.0
		for k in range(0, path.size(), 2):
			var d := Vector2(vs[i].y - (path[k] as Vector3).y, vs[i].z - (path[k] as Vector3).z).length_squared()
			if d < best:
				best = d
				t = along[k]
		var w := _tail_weights(t)
		var sum := 0.0
		for key in w:
			sum += float(w[key])
		for q in 4:
			bones[i * 4 + q] = 0
			weights[i * 4 + q] = 0.0
		var k2 := 0
		for key in w:
			bones[i * 4 + k2] = K.bone_index(key)
			weights[i * 4 + k2] = float(w[key]) / sum
			k2 += 1
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return EAH.finish(out)


# What swings: the train, on four helper bones in a chain off his hips (each at rest exactly on the hips, so without
# Sway it just follows them). Every frame, after the animation and the crouch, Sway turns each about its pivot: a slow
# drifting swish side to side that runs down the train (each bone a beat behind the one above), a damped spring pushed
# by his motion (it trails as he sets off and streams back and up as he runs), never in through his legs (its range).
# (infernal_dragon.gd's, lighter: smoke, not a tail.)
class Sway extends SkeletonModifier3D:
	# [bone, parent, the stand-in bone the mesh is written with, pivot (model space at rest), yaw range, pitch range,
	#  stiffness, damping, swish amplitude (radians), swish phase lag]
	const BONES := [
		["airwisp.0", "hips", "IK-toe.l", Vector3(0.0, 1.15, -0.15), Vector2(-0.3, 0.3), Vector2(-0.1, 0.6), 22.0, 4.0, 0.08, 0.0],
		["airwisp.1", "airwisp.0", "IK-toe.r", Vector3(0.008, 0.93, -0.34), Vector2(-0.4, 0.4), Vector2(-0.2, 0.55), 17.0, 3.2, 0.13, 0.9],
		["airwisp.2", "airwisp.1", "control-toe-roll.l", Vector3(0.037, 0.65, -0.505), Vector2(-0.5, 0.5), Vector2(-0.3, 0.5), 13.0, 2.6, 0.18, 1.8],
		["airwisp.3", "airwisp.2", "control-toe-roll.r", Vector3(0.106, 0.335, -0.654), Vector2(-0.6, 0.6), Vector2(-0.35, 0.55), 10.0, 2.0, 0.24, 2.7],
	]

	var _b := []
	var _th := []
	var _om := []
	var _last := Vector3.ZERO
	var _vel := Vector3.ZERO
	var _acc := Vector3.ZERO
	var _t := 0.0
	var _ph := 0.0
	var _known := false
	var _ordered := false

	# Adds the helper bones (once; false if the skin was made already without them: the train then follows the hips).
	static func ensure_bones(sk: Skeleton3D) -> bool:
		if sk.find_bone(BONES[0][0]) >= 0:
			return true
		if sk.has_meta("tall_skin"):
			return false
		if sk.find_bone("hips") < 0:
			return false
		for e in BONES:
			var i := sk.add_bone(e[0])
			sk.set_bone_parent(i, sk.find_bone(e[1]))
			sk.set_bone_rest(i, Transform3D.IDENTITY)
			sk.reset_bone_pose(i)
		return true

	# A mesh with its stand-in bones swapped for the helper bones (or for the hips).
	static func remapped(mesh: ArrayMesh, sk: Skeleton3D, have: bool) -> ArrayMesh:
		var key := "sway" if have else "plain"
		if mesh.has_meta(key):
			return mesh.get_meta(key)
		var swap := {}
		for e in BONES:
			swap[K.bone_index(e[2])] = sk.find_bone(e[0]) if have else K.bone_index("hips")
		var arr := mesh.surface_get_arrays(0)
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		for i in bones.size():
			if swap.has(bones[i]):
				bones[i] = swap[bones[i]]
		arr[Mesh.ARRAY_BONES] = bones
		var out := ArrayMesh.new()
		var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
		mesh.set_meta(key, out)
		return out

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if not _ordered:
			_ordered = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _b.is_empty():
			for e in BONES:
				var bi := sk.find_bone(e[0])
				var pi := sk.find_bone(e[1])
				if bi < 0 or pi < 0:
					return
				_b.append([bi, sk.get_bone_global_rest(pi).affine_inverse() * (e[3] as Vector3)])
				_th.append(Vector2.ZERO)
				_om.append(Vector2.ZERO)
			_ph = float(get_instance_id() % 1000) * 0.37
		var dt := clampf(delta, 0.0, 1.0 / 20.0)
		_t += dt
		var gx := sk.global_transform
		var gb := gx.basis.orthonormalized()
		var hips := sk.find_bone("hips")
		var hp := sk.get_bone_global_pose(hips)
		var turn := (hp.basis * sk.get_bone_global_rest(hips).basis.inverse()).orthonormalized()
		var at := gx * hp.origin
		var vl := Vector3.ZERO
		var al := Vector3.ZERO
		if _known and dt > 0.0:
			var v := (at - _last) / dt
			var nv := _vel.lerp(v, 1.0 - exp(-dt * 6.0))
			_acc = _acc.lerp((nv - _vel) / dt, 1.0 - exp(-dt * 6.0))
			_vel = nv
			vl = turn.inverse() * (gb.inverse() * _vel)
			al = turn.inverse() * (gb.inverse() * _acc)
			if not vl.is_finite() or vl.length() > 40.0:
				vl = Vector3.ZERO
			if not al.is_finite() or al.length() > 80.0:
				al = Vector3.ZERO
		_last = at
		var speed := Vector2(vl.x, vl.z).length() / maxf(gx.basis.get_scale().x, 0.01)
		var run := clampf(speed / 7.0, 0.0, 1.0)
		for i in BONES.size():
			var e: Array = BONES[i]
			var bi: int = _b[i][0]
			var piv: Vector3 = _b[i][1]
			var sw := float(e[8]) * (1.0 - 0.5 * run) * (sin(_t * 1.1 + _ph - float(e[9])) + 0.35 * sin(_t * 0.53 + _ph * 1.7 - float(e[9])))
			var lift := (0.38 if i == 0 else 0.18) * run
			var push := Vector2(-al.x * 0.012, al.z * 0.01) * (1.0 + i * 0.4)
			var lo := Vector2((e[4] as Vector2).x, (e[5] as Vector2).x)
			var hi := Vector2((e[4] as Vector2).y, (e[5] as Vector2).y)
			var aim := (Vector2(sw, lift) + push).clamp(lo, hi)
			var th: Vector2 = _th[i]
			var om: Vector2 = _om[i]
			om += (float(e[6]) * (aim - th) - float(e[7]) * om) * dt
			th += om * dt
			th = th.clamp(lo, hi)
			_th[i] = th
			_om[i] = om
			var bs := Basis(Vector3.UP, th.x) * Basis(Vector3.RIGHT, th.y)
			sk.set_bone_pose_position(bi, piv - bs * piv)
			sk.set_bone_pose_rotation(bi, bs.get_rotation_quaternion())
		_known = true


# ---------------- the whirlwind at his feet (rigid on his right foot; the shader turns it) ----------------

# A little dust-devil of his own just outside his right foot: four pale streaks spiralling up a funnel, and a leaf
# caught in it, going round and round (the shader's P_LEAF: tumbling, carried round, bobbing).
static func _whirl_mesh() -> ArrayMesh:
	if _cache.has("whirl"):
		return _cache["whirl"]
	var b := K.Bag.new()
	b.use(["foot.r"])
	var c := EAH.WIND_C
	var hgt := 0.27
	for k in 4:
		var path := []
		var acr := []
		var nrm := []
		var steps := 40
		var y0 := 0.008 + 0.02 * k
		var y1 := hgt - 0.03 * (k % 2)
		var turns := 1.5 + 0.2 * k
		var a0 := k * TAU / 4.0
		for i in steps + 1:
			var t := float(i) / steps
			var y := lerpf(y0, y1, t)
			var r := 0.016 + 0.075 * pow(y / hgt, 1.4)
			var a := a0 + turns * TAU * t
			var dir := Vector3(cos(a), 0.0, sin(a))
			path.append(c + dir * r + Vector3(0, y, 0))
			nrm.append(dir)
			var tan := Vector3(-sin(a), 0.0, cos(a))
			acr.append((Vector3.UP - tan * 0.0).normalized())
		EAH.ribbon(b, path, acr, nrm, func(t: float) -> float: return 0.006 + 0.012 * t,
				func(_t: float) -> float: return 0.0015, 0.2 + 0.2 * k, P_WIND, 6)
	# the leaf: pointed at both ends, its midrib along it, a little curled
	var lc := EAH.LEAF_C
	var rings := []
	var uvs := []
	var n := 10
	var sides := 10
	for i in n + 1:
		var t := float(i) / n
		var w := 0.017 * pow(sin(PI * t), 0.75) + 0.0004
		var ring := []
		var urow := []
		for j in sides:
			var a := TAU * j / sides
			var across := cos(a) * w
			var curl := 0.006 * (across / 0.017) * (across / 0.017)
			ring.append(lc + Vector3(0.0, 0.0, (t - 0.5) * 0.05) + Vector3(across, sin(a) * 0.0012 + curl + 0.004 * sin(PI * t), 0.0))
			urow.append(Vector2(t, 0.5 + 0.5 * cos(a)))
		rings.append(ring)
		uvs.append(urow)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_LEAF)
	var base: int = b.v.size()
	b.tube(rings, true)
	for i in rings.size():
		for j in sides:
			b.uv[base + i * sides + j] = uvs[i][j]
	var m := EAH.finish(b.commit_rigid())
	_cache["whirl"] = m
	return m


# ---------------- wings: of storm ----------------

const WING_ROOT := Vector3(0.1, 1.72, -0.15)
const WING_SCALE := 0.9

static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mats := wing_materials()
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


static func wing_materials() -> Array:
	if _cache.has("wing_mats"):
		return _cache["wing_mats"]
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	var skin := K.material("elemental_air_wing", WING_SHADER, params)
	var bone := K.material("elemental_air_wing_bone", BONE_SHADER, params)
	_cache["wing_mats"] = [skin, bone]
	return _cache["wing_mats"]


const _NOISE := """
uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h2(vec2 p) {
	ivec2 c = ivec2(floor(p));
	uint h = ih(uint(c.x) ^ ih(uint(c.y) + 2654435769u));
	return float(h & 16777215u) / 16777215.0;
}
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float fbm2(vec2 p) { return 0.5 * n2(p) + 0.27 * n2(p * 2.03 + 7.1) + 0.15 * n2(p * 4.11 + 3.3) + 0.08 * n2(p * 8.3 + 1.7); }
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
"""

# demon_wings.gd's membrane (UV.x along the fingers, 0 at the wrist; UV.y panel + across; COLOR.r how far from a bone):
# dark violet storm cloud rolling slowly across it, darker along the bones, lightning crackling out along the fingers
# (each panel on its own beat), the trailing edge blowing away into wisps of smoke.
const WING_SHADER := "shader_type spatial;\nrender_mode cull_disabled, depth_draw_opaque, diffuse_burley;\n" + """
uniform vec3 smoke_col; uniform vec3 smoke_lit_col; uniform vec3 smoke_dark_col; uniform vec3 skin_col; uniform vec3 skin_dark_col;
uniform vec3 bolt_col; uniform vec3 bolt_hot_col;
varying vec2 pv;
varying float thin;
""" + _NOISE + """
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	float mid = sin(3.1416 * across);
	// the trailing edge blown away into wisps (deepest between the finger tips, none at the bones), drifting
	float wisp = fbm2(vec2(across * 6.0 + panel * 3.7, pv.x * 2.5 - TIME * 0.5));
	float tear = 1.0 - mid * (0.06 + 0.3 * wisp);
	float edge = tear - pv.x;
	if (edge < 0.0) { discard; }
	float cl = fbm2(vec2(pv.x * 4.0 - TIME * 0.12, across * 3.0 + panel * 2.3));
	vec3 c = mix(smoke_dark_col, skin_col * 0.8, 0.35 + 0.5 * cl);
	c = mix(c, smoke_lit_col, 0.35 * smoothstep(0.55, 0.85, cl));
	c = mix(c, skin_dark_col, (1.0 - smoothstep(0.0, 0.3, thin)) * 0.6);
	c = mix(c, smoke_lit_col * 0.9, (1.0 - smoothstep(0.0, 0.07, edge)) * 0.5);
	// lightning out along the fingers, jagged, each panel striking on its own beat (Ted, Dec 10: calmer. 3.6 beats a
	// second, not 8, two in five struck, each flaring and fading over its beat: 31.9 -> 12.0 strikes a second, both wings)
	float bt = TIME * 3.6 + panel * 1.37;
	float beat = floor(bt);
	float bp = fract(bt);
	float on = step(0.58, h2(vec2(beat, panel * 3.0 + 1.0))) * smoothstep(0.0, 0.05, bp) * (1.0 - smoothstep(0.4, 0.92, bp));
	float nb = floor(2.0 + pv.x * 3.0);
	float w = across * nb + (n2(vec2(pv.x * 10.0 + beat * 3.1, panel * 3.1 + across * 2.0)) - 0.5) * 0.7;
	float core = 1.0 - smoothstep(0.0, 0.035, abs(fract(w) - 0.5) * 2.0);
	float halo = 1.0 - smoothstep(0.0, 0.22, abs(fract(w) - 0.5) * 2.0);
	float vein = smoothstep(0.05, 0.2, pv.x) * smoothstep(0.0, 0.15, thin) * smoothstep(0.0, 0.08, edge) * on;
	c = mix(c, bolt_hot_col, core * vein * 0.8);
	float flick = 0.85 + 0.15 * sin(TIME * 11.0 + panel);
	ALBEDO = lin(c);
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
	BACKLIGHT = lin(smoke_lit_col) * thin * 0.25;
	EMISSION = (lin(bolt_hot_col) * core * 2.4 + lin(bolt_col) * halo * 0.5) * vein * flick + lin(bolt_col) * 0.04 * cl;
}
"""

# The wing's bones (demon_wings.gd: COLOR its shade, the claws pale): his skin, sinewy, dark; the claws black.
const BONE_SHADER := "shader_type spatial;\nrender_mode diffuse_burley;\n" + """
uniform vec3 skin_col; uniform vec3 skin_dark_col; uniform vec3 skin_rim_col; uniform vec3 claw_col; uniform vec3 horn_tip_col;
varying vec3 lp;
varying vec3 vcol;
""" + _NOISE + """
void vertex() {
	lp = VERTEX;
	vcol = COLOR.rgb;
}
void fragment() {
	bool claw = vcol.r > 0.4;
	float shade = clamp(vcol.r / 0.13, 0.5, 1.6);
	float fib = n2(vec2(lp.x * 60.0 + lp.z * 30.0, lp.y * 8.0));
	vec3 c = mix(skin_dark_col, skin_col, 0.45 + 0.3 * fib) * shade;
	c = mix(c, skin_rim_col, 0.15 * smoothstep(1.05, 1.4, shade));
	if (claw) { c = mix(claw_col, horn_tip_col * 0.5, 0.2 * fib); }
	ALBEDO = lin(c);
	ROUGHNESS = claw ? 0.25 : 0.75;
	SPECULAR = claw ? 0.6 : 0.25;
}
"""
