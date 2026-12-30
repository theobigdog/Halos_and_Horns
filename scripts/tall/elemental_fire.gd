# The Fire Elemental (demon; the four Elementals vs the Four Seasons, Dec 8 night). An ORIGINAL design (the SDXL
# pictures in tools/previews/concepts/beasts/elem_fire_* were mood only). Where the Magma Golem is a heavy brute of
# basalt slabs, this one is LEAN and quick: a wiry imp of living fire with a grin to match.
#   - a build of his own (mixable since Dec 17: Characters.TALL_FIGURE "man", so his head, upper and lower go with any man's; tried on the plain men's body), shaped on the tall men's figure
#     (tall_figure_m.gd, M: its torso, arms, legs and joins, so every joint bends as theirs do) and made wiry by
#     elemental_fire_head.gd's bulk(): the shoulders kept, the waist pulled in, ropy arms and legs, the abdominals showing;
#   - charcoal skin crazed all over with ember cracks, hottest on his forearms and hands, his shins and feet and over a
#     heart of fire behind his breastbone (the head file's SHADER: one shader for all of him but the flames and wings);
#   - flames licking off his forearms and shins and rising off the nape of his neck and his shoulders into the mane
#     (ribbons of fire, FLAME_SHADER: they bend up toward the sky whichever way the limb is turned);
#   - long clawed hands (four thin fingers and a thumb, charcoal claws with glowing tips) and lean clawed feet (three
#     long toes and a spur at the heel);
#   - a charred wrap round his hips, its hem burnt ragged and still glowing, a twisted cord belt knotted with an ember;
#   - wings of fire: demon_wings.gd's skeleton of a wing (the rig folds and flaps it) in charcoal bones, the membrane a
#     sheet of flame flowing out to a ragged, burning trailing edge;
#   - his head, mane and crown: elemental_fire_head.gd.
# Model space at rest (tall_kit.gd), skinned by the Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const FH = preload("res://scripts/tall/elemental_fire_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const DT = preload("res://scripts/tall/demon_tail.gd")

const NAME := "ElementalFire"
const LABEL := "Fire Elemental"
const ROLE := "demon"
const CROWN := "horns_fire"
const CROWN_LABEL := "Flame-tipped horns"
const PALETTE := FH.PALETTE

const P_SKIN := FH.P_SKIN
const P_HORN := FH.P_HORN
const P_CLOTH := FH.P_CLOTH
const P_CORD := FH.P_CORD

const BELT_Y := 1.165

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

# Sara, Dec 13: "All demons should have tails." A lean charcoal whip of a tail, crazed with ember cracks, a tongue of fire on its end.
const DEMON_TAIL := {
	"pts": [Vector3(0, 1.2, -0.11), Vector3(0, 1.17, -0.21), Vector3(0.02, 1.08, -0.33), Vector3(0.06, 0.94, -0.44), Vector3(0.13, 0.83, -0.52), Vector3(0.21, 0.79, -0.57), Vector3(0.28, 0.83, -0.58), Vector3(0.32, 0.92, -0.55)],
	"r": [[0.0, 0.026], [1.0, 0.008]],
	"sides": 8,
	"n": 40,
	"part": DT.P_ROUGH,
	"col": "#3a3431",
	"col2": "#151211",
	"seg": [9, 0.06, 0.8, "#ff5a12"],
	"tip": ["flame", 0.12, "#ff5a12", DT.P_FLAME, 0.8],
}


static func add(sk: Skeleton3D, slot: String, _role: String, _skin_hex: String) -> void:
	var tail := DT.Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var m := FH.material()
	var fire := FH.flame_material()
	match slot:
		"head":
			FH.add(sk, m, fire)
		"upper":
			K.put(sk, "FireElem_Body", _upper_mesh(), m)
			_unshadowed(K.put(sk, "FireElem_ArmFlames", _upper_flames(), fire))
		"lower":
			DT.put(sk, "FireElem_Tail", DEMON_TAIL, tail)
			K.put(sk, "FireElem_Legs", _lower_mesh(), m)
			_unshadowed(K.put(sk, "FireElem_LegFlames", _lower_flames(), fire))


static func _unshadowed(mi: MeshInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func hull() -> PackedVector3Array:
	return FH.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return FH.crown(hull_pts, FH.material(), FH.flame_material())


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# The bag's mesh with its first `count` points (all if -1) moved through FH.bulk (his build), skinned as they were
# where the figure put them; normals from the moved shape.
static func _bulked(b, count := -1) -> ArrayMesh:
	var n: int = b.v.size() if count < 0 else count
	var m0: ArrayMesh = b.commit()
	var orig: Array = b.v.duplicate()
	for i in n:
		b.v[i] = FH.bulk(b.v[i])
	var a0 := m0.surface_get_arrays(0)
	var a1 := (b.commit() as ArrayMesh).surface_get_arrays(0)
	a1[Mesh.ARRAY_BONES] = a0[Mesh.ARRAY_BONES]
	a1[Mesh.ARRAY_WEIGHTS] = a0[Mesh.ARRAY_WEIGHTS]
	# up where the torso dives into his neck (elemental_fire_head.gd _neck: a plain column) it takes the neck's own
	# normal, straight out from the column, so the two shade alike where they meet
	var nr: PackedVector3Array = a1[Mesh.ARRAY_NORMAL]
	for i in n:
		var p0: Vector3 = orig[i]
		var w := smoothstep(1.9, 1.935, p0.y) * (1.0 - smoothstep(0.11, 0.16, absf(p0.x)))
		if w > 0.0:
			var zc := M.neck_zc(p0.y)
			var out_n := Vector3(p0.x, 0.0, (p0.z - zc) / 1.1025)
			if out_n.length() > 1e-5:
				nr[i] = nr[i].lerp(out_n.normalized(), w).normalized()
	a1[Mesh.ARRAY_NORMAL] = nr
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a1, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# A wiry neck: the figure's neck flares out into a collar at its foot (about 1.87 to 1.93, hidden under everyone else's
# clothes); bare, that read as a ring round his neck. Front and back (not the trapezius at the sides) taper smoothly
# instead from the chest at 1.84 up into the neck, always a few millimetres outside the head's neck.
static func _lean_neck(b, count: int) -> void:
	for i in count:
		var p: Vector3 = b.v[i]
		if p.y <= 1.84 or p.y >= 1.95 or absf(p.x) > 0.16:
			continue
		var zc := M.neck_zc(p.y)
		var v := Vector2(p.x, (p.z - zc) / 1.05)
		var r := v.length()
		if r < 1e-5:
			continue
		var an := atan2(v.y, v.x)
		var fb := pow(absf(sin(an)), 2.0)
		var q0 := M.torso_point(1.84, an, 0.0)
		var r0 := Vector2(q0.x, (q0.z - M.neck_zc(1.84)) / 1.05).length()
		var s := smoothstep(1.84, 1.95, p.y)
		var rt := maxf(lerpf(r0, 0.0752, s), FH.neck_r(p.y) + 0.003)
		var rn := lerpf(r, minf(r, rt), fb)
		var u := v / r * rn
		b.v[i] = Vector3(u.x, p.y, zc + u.y * 1.05)


# A rule that skins everything to the body's weights at one point (a flame, a claw: rigid on the skin there).
static func _at(p: Vector3) -> Callable:
	var w: Dictionary = M.body_weights(p)
	return func(_q: Vector3) -> Dictionary: return w


# A claw along the points: thick at the root, hooked, to a point (UV2.x along it: the shader's glowing tip).
static func _claw(b, pts: Array, r: float) -> void:
	var path := K.spline(pts, 7)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_HORN)
	b.round_tube(path, Vector3.UP, 7, func(t: float) -> float: return r * (1.0 - pow(t, 1.2) * 0.95))


# A long thin finger along the points (knuckled), its claw carried on from its end.
static func _finger(b, pts: Array, r: float, claw_len: float, curl: Vector3) -> void:
	var path := K.spline(pts, 9)
	var cnt := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SKIN)
	b.round_tube(path, Vector3.UP, 8, func(t: float) -> float:
		return r * (1.0 - 0.3 * t) * (1.0 + 0.16 * g(t - 0.36, 0.06) + 0.12 * g(t - 0.7, 0.05)))
	var last: Vector3 = path[cnt - 1]
	var dir: Vector3 = (last - (path[cnt - 2] as Vector3)).normalized()
	_claw(b, [last - dir * r * 1.2, last + dir * claw_len * 0.5 + curl * claw_len * 0.12, last + dir * claw_len * 0.8 + curl * claw_len * 0.6], r * 0.92)


# ---------------- the upper body: torso, arms, hands ----------------

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SKIN)
	M.torso(b, 48, 0.0)
	_lean_neck(b, b.v.size())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		M.arm(b, side)
	var n := b.v.size()
	for side: float in [-1.0, 1.0]:
		_hand(b, side)
	_cache["upper"] = _bulked(b, n)
	return _cache["upper"]


# A long clawed hand (built where he is, after his build): a slim palm, four long thin fingers curling down a little, a
# thumb forward, each with a dark hooked claw.
static func _hand(b, side: float) -> void:
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.003
	var y0 := M.ARM_Y
	var rings := []
	for i in 9:
		var t := float(i) / 8.0
		var x := lerpf(0.965, 1.078, t)
		var hw := lerpf(0.0305, 0.036, smoothstep(0.0, 0.5, t)) - 0.003 * smoothstep(0.85, 1.0, t)
		var hh := lerpf(0.0225, 0.0135, smoothstep(0.0, 0.7, t))
		var knuck := 0.003 * g(t - 0.9, 0.1)
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			var up := sin(a)
			ring.append(Vector3(x * side, y0 + up * (hh + (knuck if up > 0.0 else 0.0)) - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SKIN)
	b.tube(rings, false)
	b.group()
	b.blob(Vector3(1.074 * side, y0 - 0.002, z0), 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.012, 0.013, 0.034))
	for f in 4:
		var z := z0 + lerpf(0.026, -0.026, f / 3.0)
		var len: float = [0.104, 0.116, 0.11, 0.09][f]
		var x0 := 1.07
		var pts := [Vector3(x0 * side, y0 - 0.001, z), Vector3((x0 + len * 0.38) * side, y0 - 0.004, z0 + (z - z0) * 1.1),
				Vector3((x0 + len * 0.72) * side, y0 - 0.016, z0 + (z - z0) * 1.2), Vector3((x0 + len) * side, y0 - 0.036, z0 + (z - z0) * 1.25)]
		_finger(b, pts, 0.0082 if f < 3 else 0.0074, 0.034, Vector3.DOWN)
	var thumb := [Vector3(0.985 * side, y0 - 0.005, z0 + 0.026), Vector3(1.025 * side, y0 - 0.012, z0 + 0.048),
			Vector3(1.06 * side, y0 - 0.022, z0 + 0.058)]
	_finger(b, thumb, 0.0092, 0.028, Vector3.DOWN)


# ---------------- the lower body: legs, feet, the wrap ----------------

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		M.leg_tube(b, side, M.LEG_TOP, 0.1, 0.0, 22, true)
	# the wrap: round his hips and the tops of his thighs, close over the skin (it rides it exactly)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_CLOTH)
	var rings := []
	for i in 13:
		var y := lerpf(0.962, BELT_Y + 0.012, float(i) / 12.0)
		rings.append(M.torso_ring(y, 48, 0.0055 + 0.002 * smoothstep(1.12, 1.0, y), 0.0))
	b.tube(rings, false)
	for side: float in [-1.0, 1.0]:
		b.group()
		var lr := []
		for y: float in [1.2, 1.15, 1.1, 1.05, 1.0, 0.965, 0.94, 0.915]:
			var ring := []
			for j in 22:
				ring.append(M.leg_point(side, y, TAU * j / 22.0, 0.006 + 0.002 * smoothstep(0.98, 0.88, y)))
			lr.append(ring)
		b.tube(lr, false)
	var n := b.v.size()
	_cord(b)
	_loincloth(b)
	for side: float in [-1.0, 1.0]:
		_foot(b, side)
	_cache["lower"] = _bulked(b, n)
	return _cache["lower"]


# The loincloth: a panel of charred cloth hanging from the cord in front and another behind, down to mid-thigh (the
# shader burns the hem into glowing tatters: P_CLOTH, COLOR.a 0.5). Built where he is (after his build), hanging
# straight, held clear of his thighs; skinned to his hips at the top, easing onto both thighs lower down so it rides
# them in a run and a crouch (gargoyle.gd's tabard).
const LOIN_BOT := [0.7, 0.69]       # front, back (before the tatters)
static func _loin_weights(p: Vector3) -> Dictionary:
	var t := smoothstep(1.08, 0.86, p.y)
	var s := 0.5 + 0.22 * clampf(p.x / 0.1, -1.0, 1.0)
	return {"hips": 1.0 - t, "upperleg.l": t * s, "upperleg.r": t * (1.0 - s)}


static func _loincloth(b) -> void:
	b.use(_loin_weights)
	var top := BELT_Y + 0.004
	for front: bool in [true, false]:
		var sg := 1.0 if front else -1.0
		var y1: float = LOIN_BOT[0 if front else 1]
		var belt := FH.bulk(M.torso_out(top, PI * 0.5 * sg, 0.0, 0.0)).z + 0.012 * sg
		var rows := []
		var nr := 16
		var nc := 10
		for i in nr + 1:
			var t := float(i) / nr
			var front_pts := []
			var back_pts := []
			for j in nc + 1:
				var u := float(j) / nc * 2.0 - 1.0
				var y := lerpf(top, y1, t)
				var w := lerpf(0.092, 0.082, t) if front else lerpf(0.1, 0.088, t)
				var x := u * w
				var z := belt
				if y > M.CROTCH_Y + 0.01:
					var a := M.front_a(y, x) if front else M.back_a(y, x)
					var zs := FH.bulk(M.torso_out(y, a, 0.0, 0.0)).z + 0.011 * sg
					z = maxf(z * sg, zs * sg) * sg
				for side: float in [-1.0, 1.0]:
					var lp := FH.bulk(M.leg_point(side, clampf(y, M.LEG_BOT, M.LEG_TOP), 0.0 if front else PI, 0.0))
					z = maxf(z * sg, (lp.z + 0.04 * sg) * sg) * sg
				# a soft fold or two across it, and its sides curling back toward him
				z += sg * 0.003 * sin(u * 7.0 + 1.3 * t) * smoothstep(0.1, 0.5, t)
				z -= sg * 0.9 * x * x
				front_pts.append(Vector3(x, y, z))
				back_pts.append(Vector3(x, y, z - 0.005 * sg))
			back_pts.reverse()
			rows.append(front_pts + back_pts)
		var last: Array = rows[rows.size() - 1]
		var closed := []
		var half := last.size() / 2
		for j in last.size():
			var k := j if j < half else last.size() - 1 - j
			closed.append(((last[k] as Vector3) + (last[last.size() - 1 - k] as Vector3)) * 0.5)
		rows.append(closed)
		b.group()
		b.paint(Color(1, 1, 1, 0.5), P_CLOTH)
		b.tube(rows, false)
	b.use(M.rule())


# The cord belt: a twisted rope round his hips over the wrap, knotted at his left hip round an ember.
static func _cord(b) -> void:
	var path := []
	for i in 49:
		var a := TAU * i / 48.0 - PI * 0.5
		var y := BELT_Y - 0.012 * cos(a + PI * 0.5) * 0.4
		path.append(FH.bulk(M.torso_out(y, a, 0.011, 0.0)))
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1, 0), P_CORD)
	b.round_tube(path, Vector3.UP, 7, func(_t: float) -> float: return 0.0062, false)
	# the knot and its ember (his left front)
	var a0 := 0.55
	var kp := FH.bulk(M.torso_out(BELT_Y, a0, 0.016, 0.0))
	var kn := (FH.bulk(M.torso_out(BELT_Y, a0, 0.03, 0.0)) - kp).normalized()
	b.use(_at(M.torso_out(BELT_Y, a0, 0.016, 0.0)))
	b.group()
	b.paint(Color(1, 1, 1, 0), P_CORD)
	b.blob(kp, 6, 10, func(d: Vector3) -> Vector3: return d * 0.011)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_CORD)
	b.blob(kp + kn * 0.012, 7, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.0115, 0.013, 0.0115))
	# two short frayed ends hanging from the knot
	for k in 2:
		var e0 := kp + Vector3(0.006 * (k * 2 - 1), -0.006, 0.0) + kn * 0.004
		var pts := [e0, e0 + Vector3(0.004 * (k * 2 - 1), -0.03, 0.006), e0 + Vector3(0.008 * (k * 2 - 1), -0.062, 0.004)]
		b.group()
		b.paint(Color(1, 1, 1, 0), P_CORD)
		b.round_tube(K.spline(pts, 6), Vector3.FORWARD, 6, func(t: float) -> float: return 0.0052 * (1.0 - 0.3 * t))


# A lean clawed foot (built where he is): a slim pad from the heel to the ball, three long toes splayed a little, each
# with a hooked claw down to the floor, a spur at the heel.
static func _foot(b, side: float) -> void:
	var x := M.HIP_X * side
	b.use(M.rule())
	var path := K.spline([Vector3(x, 0.056, -0.1), Vector3(x, 0.066, -0.045), Vector3(x, 0.05, 0.04), Vector3(x, 0.036, 0.1)], 12)
	var n := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SKIN)
	b.sweep(path, Vector3.UP, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (n - 1)
		var w := 0.03 + 0.008 * smoothstep(0.2, 0.9, t)
		var h := lerpf(0.056, 0.032, smoothstep(0.2, 1.0, t))
		var a := TAU * j / 14.0
		var yy := sin(a) * h
		yy = maxf(yy, -((path[i] as Vector3).y - 0.004))
		var round_end := lerpf(0.6, 1.0, sqrt(smoothstep(0.0, 0.2, t)))
		return Vector2(cos(a) * w * round_end, yy), true)
	for k in 3:
		var u := float(k - 1)
		var spread := u * 0.26 * side
		var dir := Vector3(sin(spread), 0.0, cos(spread))
		var root := Vector3(x + u * 0.02 * side, 0.036, 0.08)
		var len := 0.105 - absf(u) * 0.016
		var pts := [root, root + dir * len * 0.4 + Vector3(0, 0.004, 0), root + dir * len * 0.8 + Vector3(0, -0.008, 0),
				root + dir * len + Vector3(0, -0.016, 0)]
		_finger(b, pts, 0.0135, 0.042, Vector3.DOWN)
	_claw(b, [Vector3(x, 0.06, -0.098), Vector3(x, 0.05, -0.128), Vector3(x, 0.03, -0.146), Vector3(x, 0.008, -0.142)], 0.0115)


# ---------------- flames off his limbs, his nape and his shoulders ----------------

# A tongue rooted on the skin at rest point `p0` (on the figure), standing out along `out` (a second point further
# out), bent by `lean`, `L` long; it rides the skin at its root.
static func _limb_tongue(b, p0: Vector3, p1: Vector3, lean: Vector3, L: float, seed: float, rise: float, heat: float) -> void:
	var root := FH.bulk(p0)
	var n := (FH.bulk(p1) - root).normalized()
	var d := (n + lean).normalized()
	b.use(_at(p0))
	var pts := [root - n * 0.006, root + d * L * 0.35, root + (d + lean * 0.5).normalized() * L * 0.7,
			root + (d + lean).normalized() * L]
	FH.tongue(b, pts, L * 0.3, seed, rise, heat)


static func _upper_flames() -> ArrayMesh:
	if _cache.has("upper_flames"):
		return _cache["upper_flames"]
	var b := K.Bag.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4410
	var seed := 100.0
	for side: float in [-1.0, 1.0]:
		# the forearms: tongues off the back and outside, from below the elbow to the wrist, leaning back up the arm
		for k in 10:
			var x := lerpf(0.69, 0.95, (float(k) + rng.randf()) / 10.0)
			var phi := lerpf(-1.9, 0.5, rng.randf())
			var L := lerpf(0.075, 0.125, rng.randf()) * lerpf(0.85, 1.1, (x - 0.69) / 0.26)
			_limb_tongue(b, M.arm_point(side, x, phi, 0.0), M.arm_point(side, x, phi, 0.03), Vector3(-0.45 * side, 0.0, 0.0), L,
					seed, 0.55, rng.randf_range(0.2, 0.9))
			seed += 1.0
	# up the back of his neck and between his shoulders (into the mane), and off the tops of his shoulders
	for k in 7:
		var y := lerpf(1.79, 1.95, float(k) / 6.0)
		var a := -PI * 0.5 + rng.randf_range(-0.25, 0.25)
		var p0: Vector3
		var p1: Vector3
		if y < 1.9:
			p0 = M.torso_point(y, a)
			p1 = M.torso_out(y, a, 0.03, 0.0)
		else:
			p0 = M.neck_point(y, a)
			p1 = M.neck_point(y, a) + Vector3(cos(a), 0.0, sin(a)) * 0.03
		_limb_tongue(b, p0, p1, Vector3(0.0, 0.9, -0.2), lerpf(0.11, 0.16, rng.randf()), seed, 0.4, rng.randf_range(0.3, 0.8))
		seed += 1.0
	for side: float in [-1.0, 1.0]:
		for k in 4:
			var ax := lerpf(0.1, 0.2, float(k) / 3.0)
			var y := M.SHOULDER_Y + 0.02 - 0.12 * (ax - 0.1)
			var a := -PI * 0.5 + side * lerpf(0.45, 0.9, float(k) / 3.0)
			var p0 := M.torso_point(y, a)
			_limb_tongue(b, p0, M.torso_out(y, a, 0.03, 0.0), Vector3(0.0, 0.8, -0.25), lerpf(0.09, 0.13, rng.randf()), seed, 0.4,
					rng.randf_range(0.3, 0.8))
			seed += 1.0
	_cache["upper_flames"] = FH.flame_commit(b)
	return _cache["upper_flames"]


static func _lower_flames() -> ArrayMesh:
	if _cache.has("lower_flames"):
		return _cache["lower_flames"]
	var b := K.Bag.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4433
	var seed := 200.0
	for side: float in [-1.0, 1.0]:
		# the shins: tongues off the front and outside from the ankle to below the knee, licking up
		for k in 11:
			var y := lerpf(0.17, 0.5, (float(k) + rng.randf()) / 11.0)
			var a := lerpf(-0.7, 2.0, rng.randf())
			var L := lerpf(0.08, 0.13, rng.randf()) * lerpf(1.1, 0.85, (y - 0.17) / 0.33)
			_limb_tongue(b, M.leg_point(side, y, a, 0.0), M.leg_point(side, y, a, 0.03), Vector3(0.0, 0.55, -0.15), L, seed, 0.6,
					rng.randf_range(0.3, 0.95))
			seed += 1.0
	_cache["lower_flames"] = FH.flame_commit(b)
	return _cache["lower_flames"]


# ---------------- wings of fire ----------------

const WING_ROOT := Vector3(0.11, 1.7, -0.16)
const WING_SCALE := 0.86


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
	if not _cache.has("wing_mats"):
		var params := {}
		for k in PALETTE:
			params[k + "_col"] = Color(PALETTE[k])
		_cache["wing_mats"] = [K.material("fire_elem_wing", WING_SKIN, params), K.material("fire_elem_wing_bone", WING_BONE, params)]
	return _cache["wing_mats"]


const WING_NOISE := """
uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
uint ih3(ivec3 c) { return ih(uint(c.x) ^ ih(uint(c.y) ^ ih(uint(c.z) + 2654435769u))); }
float h3(vec3 p) { return float(ih3(ivec3(floor(p))) & 16777215u) / 16777215.0; }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float n2(vec2 p) { return n3(vec3(p, 0.5)); }
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
"""

# The membrane (demon_wings.gd's mesh: UV.x along the fingers 0 at the wrist .. 1 at the edge, UV.y panel + across,
# COLOR.r 1 mid-panel .. 0 at the bones): a sheet of fire, sooty and dark red where it grows from the bones, burning
# brighter outward in streams flowing toward the edge, the trailing edge ragged with tongues of flame.
const WING_SKIN := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;
uniform vec3 char_col; uniform vec3 char_dark_col; uniform vec3 ash_col;
uniform vec3 ember_deep_col; uniform vec3 ember_col; uniform vec3 ember_hot_col; uniform vec3 core_col;
varying vec2 pv;
varying float thin;
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
""" + WING_NOISE + """
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	float t = TIME;
	float a = n2(vec2(pv.x * 5.0 - t * 1.3, across * 6.0 + panel * 3.7));
	float b = n2(vec2(pv.x * 12.0 - t * 2.4, across * 14.0 + panel * 5.3));
	float flow = 0.6 * a + 0.4 * b;
	// the ragged burning trailing edge: tongues of flame along it, flickering
	float k = across * 6.0 + panel * 2.3 + 0.6 * n2(vec2(across * 3.0 + panel, t * 0.7));
	float tongue = pow(max(1.0 - abs(fract(k) - 0.5) * 2.0, 0.0), 2.2);
	float edge = 0.83 + 0.06 * n2(vec2(across * 9.0 + panel * 4.0, t * 1.6)) + 0.14 * tongue * (0.7 + 0.3 * sin(t * 5.0 + k * 3.0));
	float d = edge - pv.x;
	if (d < 0.0) { discard; }
	float heat = smoothstep(0.05, 0.85, pv.x) * 0.55 + flow * 0.55;
	heat *= smoothstep(0.0, 0.35, thin) * 0.75 + 0.25;
	heat = max(heat, (1.0 - smoothstep(0.0, 0.05, d)) * 0.95);
	vec3 c = mix(char_dark_col, ember_deep_col, smoothstep(0.05, 0.35, heat));
	c = mix(c, ember_col, smoothstep(0.35, 0.65, heat));
	c = mix(c, ember_hot_col, smoothstep(0.65, 0.92, heat));
	c = mix(c, core_col, smoothstep(0.93, 1.05, heat));
	// soot along the bones
	float soot = (1.0 - smoothstep(0.0, 0.3, thin)) * (1.0 - smoothstep(0.6, 0.9, pv.x));
	c = mix(c, char_dark_col, soot * 0.8);
	ALBEDO = lin(c) * 0.35;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	EMISSION = lin(c) * (0.6 + 2.2 * heat) * (1.0 - soot * 0.85);
	BACKLIGHT = lin(ember_col) * thin * 0.3;
}
"""

# The wings' bones: charcoal crazed with ember cracks; the claws (the mesh's pale ones) glossy black, glowing at the tip.
const WING_BONE := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 char_col; uniform vec3 char_dark_col; uniform vec3 ash_col;
uniform vec3 ember_deep_col; uniform vec3 ember_col; uniform vec3 ember_hot_col; uniform vec3 core_col;
uniform vec3 horn_col;
varying vec3 lp;
varying vec4 vc;
void vertex() {
	lp = VERTEX;
	vc = COLOR;
}
""" + WING_NOISE + """
float crk(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec3 c = vec3(float(x), float(y), float(z));
				vec3 r = c + vec3(h3(i + c), h3(i + c + 31.0), h3(i + c + 57.0)) - f;
				float d = dot(r, r);
				if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
			}
		}
	}
	return sqrt(d2) - sqrt(d1);
}
void fragment() {
	vec3 c;
	vec3 emit = vec3(0.0);
	float rough;
	float pulse = 0.78 + 0.22 * sin(TIME * 1.9 - lp.x * 4.0);
	if (vc.r > 0.4) {
		c = horn_col * (0.85 + 0.3 * n3(lp * 60.0));
		rough = 0.22;
	} else {
		float m = 0.55 * n3(lp * 22.0) + 0.45 * n3(lp * 70.0);
		c = mix(char_dark_col, char_col, smoothstep(0.2, 0.75, m));
		float k = crk(lp * 18.0);
		float fw = max(fwidth(k), 1e-4);
		float cr = 1.0 - smoothstep(0.06 - fw, 0.06 + fw, k);
		c = mix(c, ember_col * 0.3, cr);
		emit = lin(mix(ember_col, ember_hot_col, 0.3)) * cr * 1.8 * pulse;
		rough = 0.65;
	}
	ALBEDO = lin(c);
	ROUGHNESS = rough;
	SPECULAR = 0.4;
	EMISSION = emit;
}
"""
