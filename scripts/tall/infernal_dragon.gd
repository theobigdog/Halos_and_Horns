# The Infernal Dragon (demon; the Rising Phoenix / Infernal Dragon pair, Dec 8: Ted's "Some kind of Dragon/Phoenix
# combo?"). An ORIGINAL design (the SDXL pictures in tools/previews/concepts/beasts/dragon_demon_* were mood only): a
# tall, powerful dragon-man from the pit, fire and scale to the Phoenix's fire and feather. Menacing, but a game
# character with a glint of mischief (the nostrils breathe embers, the eyes blink, the jaw drops to show a furnace).
#   - his body of its own (Characters.TALL_FIGURE has no entry: only his own pieces mix with him), shaped on the tall
#     men's figure (tall_figure_m.gd, M: its torso, arms, legs and joins, so every joint bends as theirs do) and made a
#     dragon's by infernal_dragon_head.gd's bulk(): a deep chest and broad back, heavy shoulders, a thick neck, big
#     forearms, powerful thighs; dark crimson-to-black scales, ember cracks glowing through them (forearms, knees,
#     shoulders), and down his front the ventral plates with molten seams between, hottest over his chest;
#   - scale-plate armour that grows on him: shingled plates over each shoulder with spikes, a plate and a spike at each
#     knee, plates over the outer thighs, a fauld of small scales hanging from a scaled belt at his hips; a row of
#     spines down each forearm, a spike at each elbow, dorsal spines down his back;
#   - clawed hands (three thick fingers and a thumb) and clawed dragon feet (three splayed toes and a dewclaw);
#   - a long, heavy tail with spines along its top and a molten ember blade at the tip, swaying on four bones of its
#     own (Sway), streaming back when he runs;
#   - big leathery dragon wings: demon_wings.gd's skeleton of a wing, made a dragon's: thick scaled bones with spurs
#     along the leading edge and a hooked spur at the elbow, the membrane dark crimson with veins of fire, the light
#     glowing orange through it (tagged for wing_motion.gd);
#   - his head and crown: infernal_dragon_head.gd.
# Model space at rest (tall_kit.gd), skinned by the Bag; one shader (the head file's) for all of him but his wings.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const IDH = preload("res://scripts/tall/infernal_dragon_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

const MOUTH_ROLES := ["demon"]
const NAME := "InfernalDragon"
const LABEL := "Infernal Dragon"
const ROLE := "demon"
const CROWN := "horns_dragon"
const CROWN_LABEL := "Infernal Spires"
const PALETTE := IDH.PALETTE

const P_HIDE := IDH.P_HIDE
const P_PLATE := IDH.P_PLATE
const P_SPIKE := IDH.P_SPIKE
const P_FLAME := IDH.P_FLAME

# spike / claw / horn kinds (COLOR.a, the shader's P_SPIKE branch)
const CLAW := 1.0
const SPINE := 0.3

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var tail := Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	# (Dec 13, Ted: skin-colour options: the Wardrobe's colour recolours his hide, IDH.palette_for; "" is his own)
	var m := IDH.material(false, skin_hex)
	match slot:
		"head":
			var hm := m
			var mouth := role in MOUTH_ROLES
			if mouth:
				# (his own copy: the throat's glow brightens with his jaw alone)
				hm = IDH.own(m)
				MouthRig.mouth_material(sk, hm)
			IDH.add(sk, hm, mouth)
			if IDH.recolours(skin_hex) and sk.get_node_or_null("DragonCrownTint") == null:
				# (his crown is built without the skin colour: this gives his horns' frill the same colours once it's on)
				var ct := CrownTint.new()
				ct.name = "DragonCrownTint"
				ct.skin = skin_hex
				sk.add_child(ct)
		"upper":
			K.put(sk, "Dragon_Body", _upper_mesh(), m)
			K.put(sk, "Dragon_Armour", _armour_mesh(), m)
		"lower":
			K.put(sk, "Dragon_Legs", _lower_mesh(), m)
			K.put(sk, "Dragon_Fauld", _fauld_mesh(), m)
			K.put(sk, "Dragon_Tail", Sway.remapped(_tail_mesh(), sk, tail), m)
			if tail and sk.get_node_or_null("DragonSway") == null:
				var s := Sway.new()
				s.name = "DragonSway"
				sk.add_child(s)


static func hull() -> PackedVector3Array:
	return IDH.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return IDH.crown(hull_pts, IDH.material())


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# The bag's mesh with its first `count` points (all if -1) moved through IDH.bulk (his build), skinned as they were
# where the figure put them; normals from the moved shape, rest normals in CUSTOM1.
static func _bulked(b, count := -1) -> ArrayMesh:
	var n: int = b.v.size() if count < 0 else count
	var m0: ArrayMesh = b.commit()
	for i in n:
		b.v[i] = IDH.bulk(b.v[i])
	var a0 := m0.surface_get_arrays(0)
	var a1 := (b.commit() as ArrayMesh).surface_get_arrays(0)
	a1[Mesh.ARRAY_BONES] = a0[Mesh.ARRAY_BONES]
	a1[Mesh.ARRAY_WEIGHTS] = a0[Mesh.ARRAY_WEIGHTS]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a1, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return IDH.finish(out)


# A scale plate lying on a surface: along `pts` (points on the surface, root to tip), its face up `up`, half width
# wid (a shield: widest a third of the way, to a point), thickness `thick` (rounded on top, nearly flat under), bent
# across to hug a surface of radius `bend_r`. UV2: along 0..1, across -1..1 (the shader's rim and ridge).
static func _plate(b, pts: Array, up: Vector3, wid: float, thick: float, bend_r: float, kind := 1.0) -> void:
	var path := K.spline(pts, 12)
	var cnt := path.size()
	var fr := K.frames(path, up)
	var n := 14
	var rings := []
	for i in cnt:
		var t := float(i) / (cnt - 1)
		var w := wid * pow(sin(PI * clampf(0.12 + 0.88 * t, 0.0, 1.0)), 0.55) * (1.0 - 0.35 * t * t) + 0.002
		var th := thick * (0.55 + 0.45 * sin(PI * clampf(0.1 + 0.9 * t, 0.0, 1.0))) * (1.0 - 0.6 * smoothstep(0.85, 1.0, t)) + 0.0008
		var ring := []
		for j in n:
			var a := TAU * j / n
			var x := cos(a) * w
			var y := sin(a) * (th if sin(a) > 0.0 else th * 0.25)
			y -= x * x / (2.0 * bend_r)
			ring.append((path[i] as Vector3) + (fr[i][0] as Vector3) * x + (fr[i][1] as Vector3) * y)
		rings.append(ring)
	b.group()
	b.paint(Color(0, 0, 0, kind), P_PLATE)
	var base: int = b.v.size()
	b.tube(rings, true)
	for i in cnt:
		for j in n:
			b.uv2[base + i * n + j] = Vector2(float(i) / (cnt - 1), cos(TAU * j / n))


# A point on the figure moved to him, and the outward normal there (from a second point `d` further out).
static func _on(p0: Vector3, p1: Vector3) -> Array:
	var a := IDH.bulk(p0)
	var b := IDH.bulk(p1)
	return [a, (b - a).normalized()]


# A claw along the points: thick at the root, hooked, to a point.
static func _claw(b, pts: Array, r: float) -> void:
	var path := K.spline(pts, 7)
	b.group()
	b.paint(Color(0, 0, 0, CLAW), P_SPIKE)
	b.round_tube(path, Vector3.UP, 7, func(t: float) -> float: return r * (1.0 - pow(t, 1.2) * 0.95))


# A thick scaled finger along the points (knuckled), its claw carried on from its end.
static func _finger(b, pts: Array, r: float, claw_len: float, curl: Vector3) -> void:
	var path := K.spline(pts, 8)
	var cnt := path.size()
	b.group()
	b.paint(Color(0, 0, 0, 1), P_HIDE)
	b.round_tube(path, Vector3.UP, 8, func(t: float) -> float:
		return r * (1.0 - 0.22 * t) * (1.0 + 0.14 * g(t - 0.42, 0.07) + 0.1 * g(t - 0.76, 0.06)))
	var last: Vector3 = path[cnt - 1]
	var dir: Vector3 = (last - (path[cnt - 2] as Vector3)).normalized()
	_claw(b, [last - dir * r * 0.9, last + dir * claw_len * 0.5 + curl * claw_len * 0.12, last + dir * claw_len * 0.85 + curl * claw_len * 0.55], r * 0.85)


# ---------------- the upper body: torso, arms, hands ----------------

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(0, 0, 0, 1), P_HIDE)
	M.torso(b, 48, 0.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0, 1), P_HIDE)
		M.arm(b, side)
		_hand(b, side)
	_cache["upper"] = _bulked(b)
	return _cache["upper"]


# A clawed hand: a broad scaled palm, three thick fingers curled a little and a thumb forward, black hooked claws.
static func _hand(b, side: float) -> void:
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var y0 := M.ARM_Y
	var rings := []
	for i in 8:
		var t := float(i) / 7.0
		var x := lerpf(0.972, 1.085, t)
		var hw := lerpf(0.038, 0.045, smoothstep(0.0, 0.45, t)) - 0.004 * smoothstep(0.85, 1.0, t)
		var hh := lerpf(0.028, 0.018, smoothstep(0.0, 0.7, t))
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			var up := sin(a)
			ring.append(Vector3(x * side, y0 + up * (hh + 0.003 * g(t - 0.86, 0.1) * maxf(up, 0.0)) - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_HIDE)
	b.tube(rings, false)
	b.group()
	b.blob(Vector3(1.08 * side, y0 - 0.004, z0), 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.016, 0.017, 0.042))
	for f in 3:
		var z := z0 + lerpf(0.03, -0.03, f / 2.0)
		var len: float = [0.095, 0.105, 0.09][f]
		var x0 := 1.074
		var pts := [Vector3(x0 * side, y0 - 0.001, z), Vector3((x0 + len * 0.42) * side, y0 - 0.005, z0 + (z - z0) * 1.2),
				Vector3((x0 + len * 0.78) * side, y0 - 0.016, z0 + (z - z0) * 1.4), Vector3((x0 + len) * side, y0 - 0.032, z0 + (z - z0) * 1.5)]
		_finger(b, pts, 0.0125, 0.05, Vector3.DOWN)
	var thumb := [Vector3(0.99 * side, y0 - 0.006, z0 + 0.032), Vector3(1.03 * side, y0 - 0.014, z0 + 0.057),
			Vector3(1.062 * side, y0 - 0.026, z0 + 0.066)]
	_finger(b, thumb, 0.0125, 0.036, Vector3.DOWN)


# ---------------- the armour: plates, spikes, spines ----------------

static func _armour_mesh() -> ArrayMesh:
	if _cache.has("armour"):
		return _cache["armour"]
	var b := K.Bag.new()
	b.use(M.rule())
	var spikes := []      # [root, dir, len, r, bend, flat] built after the bulk, on the bulked surface
	for side: float in [-1.0, 1.0]:
		# the shoulders: a lower row of three plates over the deltoid's cap, an upper row of three over it from the
		# trapezius out, shingled front to back
		for row in 2:
			var x0: float = [0.27, 0.19][row]
			var x1: float = [0.45, 0.39][row]
			var d0: float = [0.012, 0.03][row]
			for k in 3:
				var u := float(k) / 2.0
				var phi := lerpf(1.15, -1.15, u) * (1.0 if row == 0 else 0.85)
				var pts := []
				for s in 4:
					var f := float(s) / 3.0
					pts.append(M.arm_point(side, lerpf(x0, x1, f), phi * (1.0 + 0.1 * f), d0 + 0.004 * f + 0.01 * f * f))
				var at: Vector3 = pts[1]
				var nrm := (at - M.arm_center(side, maxf(lerpf(x0, x1, 0.33), M.ARM_JOIN))).normalized()
				_plate(b, pts, nrm, [0.06, 0.068][row], [0.012, 0.015][row], 0.09)
				if row == 1:
					var root := M.arm_point(side, lerpf(x0, x1, 0.45), phi, d0 + 0.012)
					var out := M.arm_point(side, lerpf(x0, x1, 0.45), phi, d0 + 0.05)
					spikes.append([root, out, [0.095, 0.115, 0.085][k], 0.02, Vector3(0, 0.25, -0.3), 0.6, Vector3(0.25 * side, 0.55, -0.15)])
		# the outer thighs: two big plates shingled down the outside
		for k in 2:
			var y0 := 1.07 - 0.15 * k
			var pts := []
			for s in 4:
				var f := float(s) / 3.0
				pts.append(M.leg_point(side, y0 - 0.2 * f, PI * 0.5 + 0.15, 0.012 + 0.006 * f + 0.008 * k))
			var nrm := (M.leg_point(side, y0 - 0.06, PI * 0.5 + 0.15, 0.03) - M.leg_point(side, y0 - 0.06, PI * 0.5 + 0.15, 0.0)).normalized()
			_plate(b, pts, nrm, 0.062, 0.012, 0.11)
		# the knee: a round plate over the kneecap
		var kp := []
		for s in 4:
			var f := float(s) / 3.0
			kp.append(M.leg_point(side, 0.69 - 0.13 * f, 0.0, 0.012 + 0.004 * f))
		var kn := (M.leg_point(side, 0.64, 0.0, 0.03) - M.leg_point(side, 0.64, 0.0, 0.0)).normalized()
		_plate(b, kp, kn, 0.055, 0.014, 0.07)
		spikes.append([M.leg_point(side, 0.645, 0.0, 0.022), M.leg_point(side, 0.645, 0.0, 0.06), 0.05, 0.014, Vector3(0, 0.3, 0), 0.7, Vector3(0, 0.6, 0)])
		# a row of spines down the outside of each forearm, raking back toward the elbow
		for k in 4:
			var x := lerpf(0.69, 0.9, float(k) / 3.0)
			var phi := -0.75
			spikes.append([M.arm_point(side, x, phi, 0.0), M.arm_point(side, x, phi, 0.03), lerpf(0.07, 0.045, float(k) / 3.0), 0.012,
					Vector3(-side * 0.3, 0, 0), 0.5, Vector3(-side * 0.85, 0, 0)])
		# a hooked spike at each elbow
		spikes.append([M.arm_point(side, 0.635, -PI * 0.5, 0.0), M.arm_point(side, 0.635, -PI * 0.5, 0.03), 0.065, 0.016,
				Vector3(-side * 0.35, 0.0, 0.0), 0.7, Vector3(-side * 0.5, 0, 0)])
	# the belt: a band of scale round his hips (the fauld hangs from it)
	var belt := []
	for k in 5:
		var y := BELT_Y - 0.03 + 0.015 * k
		belt.append(M.torso_ring(y, 48, 0.008 + 0.009 * sin(PI * k / 4.0), 0.0))
	b.group()
	b.paint(Color(0, 0, 0, 0.3), P_PLATE)
	b.tube(belt, false)
	# dorsal spines down his back (none where the wings grow out between his shoulder blades)
	for y: float in [1.9, 1.56, 1.47, 1.38, 1.29, 1.2]:
		var a := -PI * 0.5
		var sz := 1.0 if y < 1.8 else 0.6
		spikes.append([M.torso_point(y, a, 0.0), M.torso_out(y, a, 0.03, 0.0), 0.06 * sz, 0.02 * sz, Vector3(0, -0.4, 0), 0.4, Vector3(0, -0.55, 0)])
	var n := b.v.size()
	for e: Array in spikes:
		var on := _on(e[0], e[1])
		var dir: Vector3 = (on[1] as Vector3) + (e[6] as Vector3)
		b.use(M.rule())
		b.paint(Color(0, 0, 0, SPINE), P_SPIKE)
		IDH.spike(b, (on[0] as Vector3) - (on[1] as Vector3) * 0.006, dir, e[2], e[3], e[4], 7, 5, e[5])
	_cache["armour"] = _bulked(b, n)
	return _cache["armour"]


# ---------------- the lower body: legs, feet ----------------

const BELT_Y := 1.135

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0, 1), P_HIDE)
		M.leg_tube(b, side, M.LEG_TOP, 0.1, 0.0, 22, true)
		_foot(b, side)
	_cache["lower"] = _bulked(b)
	return _cache["lower"]


# A clawed dragon foot: a broad pad from the heel to the ball, three splayed toes each with a hooked black claw down to
# the floor, a dewclaw behind.
static func _foot(b, side: float) -> void:
	var x := M.HIP_X * side
	var path := K.spline([Vector3(x, 0.06, -0.1), Vector3(x, 0.07, -0.04), Vector3(x, 0.058, 0.05), Vector3(x, 0.045, 0.11)], 12)
	var n := path.size()
	b.group()
	b.paint(Color(0, 0, 0, 1), P_HIDE)
	b.sweep(path, Vector3.UP, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (n - 1)
		var w := 0.04 + 0.014 * smoothstep(0.2, 0.9, t)
		var h := lerpf(0.06, 0.04, smoothstep(0.2, 1.0, t))
		var a := TAU * j / 14.0
		var yy := sin(a) * h
		yy = maxf(yy, -((path[i] as Vector3).y - 0.004))
		var round_end := lerpf(0.6, 1.0, sqrt(smoothstep(0.0, 0.2, t)))
		return Vector2(cos(a) * w * round_end, yy), true)
	for k in 3:
		var u := float(k - 1)
		var spread := u * 0.34 * side
		var dir := Vector3(sin(spread), 0.0, cos(spread))
		var root := Vector3(x + u * 0.028 * side, 0.05, 0.085)
		var len := 0.1 - absf(u) * 0.012
		var pts := [root, root + dir * len * 0.45 + Vector3(0, 0.002, 0), root + dir * len * 0.85 + Vector3(0, -0.012, 0),
				root + dir * len + Vector3(0, -0.02, 0)]
		_finger(b, pts, 0.02, 0.06, Vector3.DOWN)
	_claw(b, [Vector3(x, 0.06, -0.1), Vector3(x, 0.045, -0.13), Vector3(x, 0.022, -0.148), Vector3(x, 0.006, -0.145)], 0.014)


# ---------------- the fauld: rows of small scales hanging from the belt in front ----------------

# Built where he is (after his build), hanging straight from the belt, held clear of his thighs; skinned to his hips at
# the top, easing onto both thighs lower down so it rides them in a run and a crouch (gargoyle.gd's tabard).
const FAULD_TOP := 1.125
static func _fauld_weights(p: Vector3) -> Dictionary:
	var t := smoothstep(1.08, 0.88, p.y)
	var s := 0.5 + 0.22 * clampf(p.x / 0.1, -1.0, 1.0)
	return {"hips": 1.0 - t, "upperleg.l": t * s, "upperleg.r": t * (1.0 - s)}


static func _fauld_mesh() -> ArrayMesh:
	if _cache.has("fauld"):
		return _cache["fauld"]
	var b := K.Bag.new()
	b.use(_fauld_weights)
	var y1 := 0.86
	var a_mid := PI * 0.5
	var belt := IDH.bulk(M.torso_out(FAULD_TOP, a_mid, 0.0, 0.0)).z + 0.016
	var rows := []
	var nr := 16
	var nc := 12
	for i in nr + 1:
		var t := float(i) / nr
		var front_pts := []
		var back_pts := []
		for j in nc + 1:
			var u := float(j) / nc * 2.0 - 1.0
			var ybot := y1 - 0.07 * (1.0 - absf(u))
			var y := lerpf(FAULD_TOP, ybot, t)
			var w := lerpf(0.105, 0.085, t)
			var x := u * w
			var z := belt
			if y > M.CROTCH_Y + 0.01:
				var zs := IDH.bulk(M.torso_out(y, M.front_a(y, x), 0.0, 0.0)).z + 0.014
				z = maxf(z, zs)
			for side: float in [-1.0, 1.0]:
				var lp := IDH.bulk(M.leg_point(side, clampf(y, M.LEG_BOT, M.LEG_TOP), 0.0, 0.0))
				z = maxf(z, lp.z + 0.045)
			z -= 0.6 * x * x
			front_pts.append(Vector3(x, y, z))
			back_pts.append(Vector3(x, y, z - 0.012))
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
	b.paint(Color(0, 0, 0, 0.3), P_PLATE)
	b.tube(rows, false)
	_cache["fauld"] = IDH.finish(b.commit())
	return _cache["fauld"]


# ---------------- the tail (its own bones: Sway) ----------------

# Out of the small of his back above the belt, back and down behind him, sweeping out past his right leg and curling
# up at the end (never down between his legs), spines along its top shrinking toward the tip, an ember blade on the end.
const TAIL := [Vector3(0.0, 1.2, -0.06), Vector3(0.0, 1.16, -0.2), Vector3(-0.01, 1.05, -0.36), Vector3(-0.05, 0.87, -0.52),
		Vector3(-0.12, 0.68, -0.66), Vector3(-0.22, 0.53, -0.77), Vector3(-0.35, 0.43, -0.82), Vector3(-0.48, 0.4, -0.79),
		Vector3(-0.58, 0.44, -0.7), Vector3(-0.63, 0.53, -0.6)]
const TAIL_SPLIT := [0.2, 0.42, 0.66]     # where along it the second, third and fourth bones take over
const BLADE_LEN := 0.13


static func _tail_path() -> Array:
	if _cache.has("tail_path"):
		return _cache["tail_path"]
	var path := K.spline(TAIL, 72)
	_cache["tail_path"] = path
	return path


# The fraction along the tail of each path point.
static func _tail_along() -> Array:
	if _cache.has("tail_along"):
		return _cache["tail_along"]
	var path := _tail_path()
	var acc := [0.0]
	for i in range(1, path.size()):
		acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	var total: float = acc[acc.size() - 1] + BLADE_LEN
	var out := []
	for a in acc:
		out.append(float(a) / total)
	_cache["tail_along"] = out
	return out


static func tail_r(t: float) -> float:
	return lerpf(0.082, 0.014, pow(t, 0.72))


static func _tail_mesh() -> ArrayMesh:
	if _cache.has("tail"):
		return _cache["tail"]
	var b := K.Bag.new()
	b.use(["hips"])
	var path := _tail_path()
	var cnt := path.size()
	var along := _tail_along()
	var fr: Array = K.frames(path, Vector3(0, 1.0, 0.25).normalized())
	var sides := 14
	var rings := []
	for i in cnt:
		var t: float = along[i]
		var r := tail_r(t)
		var ring := []
		for j in sides:
			var an := TAU * j / sides
			# a little flatter underneath (the belly scales run along its underside), a ridge along the top
			var rr := r * (1.0 + 0.12 * pow(maxf(sin(an), 0.0), 6.0)) * (0.92 if sin(an) < 0.0 else 1.0)
			ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(an) + (fr[i][1] as Vector3) * sin(an)) * rr)
		rings.append(ring)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_HIDE)
	b.tube(rings, false)
	# the spines along its top, leaning toward the tip
	b.paint(Color(0, 0, 0, SPINE), P_SPIKE)
	for k in 12:
		var t := lerpf(0.06, 0.82, float(k) / 11.0)
		var i := 0
		while i < cnt - 1 and float(along[i]) < t:
			i += 1
		var upv: Vector3 = fr[i][1]
		var tan: Vector3 = fr[i][2]
		var r := tail_r(t)
		IDH.spike(b, (path[i] as Vector3) + upv * r * 0.8, upv + tan * 0.75, lerpf(0.07, 0.03, float(k) / 11.0), lerpf(0.022, 0.009, float(k) / 11.0),
				tan * 0.3, 6, 4, 0.45)
	# the ember blade on the tip: flat, a flame's wavy edges, set on along the tail's last direction, its flat side out
	var tip: Vector3 = path[cnt - 1]
	var dir: Vector3 = (tip - (path[cnt - 3] as Vector3)).normalized()
	var flat: Vector3 = fr[cnt - 1][0]
	var bn := 16
	var br := []
	for s in bn + 1:
		var t := float(s) / bn
		br.append(tip + dir * (-0.01 + BLADE_LEN * t) + (fr[cnt - 1][1] as Vector3) * 0.03 * t * t)
	var bfr: Array = K.frames(br, fr[cnt - 1][1])
	var brings := []
	var bsides := 10
	for i in br.size():
		var t := float(i) / bn
		var w := 0.014 + 0.034 * sin(PI * clampf(t / 0.5, 0.0, 1.0) * 0.5) * (1.0 - smoothstep(0.35, 1.0, t))
		w *= 1.0 + 0.18 * sin(t * 18.0) * smoothstep(0.2, 0.5, t)
		w = maxf(w * (1.0 - pow(smoothstep(0.6, 1.0, t), 0.8)), 0.0006)
		var th := 0.009 * (1.0 - 0.8 * t) + 0.0008
		var ring := []
		for j in bsides:
			var an := TAU * j / bsides
			ring.append((br[i] as Vector3) + (bfr[i][1] as Vector3) * sin(an) * w + (bfr[i][0] as Vector3) * cos(an) * th)
		brings.append(ring)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_FLAME)
	var base: int = b.v.size()
	b.tube(brings, true)
	for i in brings.size():
		for j in bsides:
			b.uv2[base + i * bsides + j] = Vector2(float(i) / bn, sin(TAU * j / bsides))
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


# The Bag's commit, then each vertex's weights from how far along the tail the nearest point of its path is (spines and
# the blade go with the stretch of tail they stand on).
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
			var d := vs[i].distance_squared_to(path[k])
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
	return IDH.finish(out)


# What swings: the tail, on four helper bones in a chain off his hips (each at rest exactly on the hips, so without
# Sway the tail just follows them). Every frame, after the animation and the crouch, Sway turns each about its pivot: a
# slow, heavy swish side to side that runs down the tail (each bone a beat behind the one above), a damped spring
# pushed by his motion (it trails as he sets off and streams back and up as he runs, swings on as he stops), never in
# through his legs (its range). (hell_receptionist.gd's, with a fourth bone and a heavier tail's numbers.)
class Sway extends SkeletonModifier3D:
	# [bone, parent, the stand-in bone the mesh is written with, pivot (model space at rest), yaw range, pitch range,
	#  stiffness, damping, swish amplitude (radians), swish phase lag]
	const BONES := [
		["dragon.tail0", "hips", "IK-toe.l", Vector3(0.0, 1.2, -0.06), Vector2(-0.3, 0.3), Vector2(-0.12, 0.55), 30.0, 5.0, 0.09, 0.0],
		["dragon.tail1", "dragon.tail0", "IK-toe.r", Vector3(-0.012, 1.041, -0.37), Vector2(-0.4, 0.4), Vector2(-0.2, 0.5), 24.0, 4.2, 0.13, 0.8],
		["dragon.tail2", "dragon.tail1", "control-toe-roll.l", Vector3(-0.091, 0.747, -0.612), Vector2(-0.45, 0.45), Vector2(-0.3, 0.45), 20.0, 3.6, 0.17, 1.6],
		["dragon.tail3", "dragon.tail2", "control-toe-roll.r", Vector3(-0.31, 0.453, -0.813), Vector2(-0.55, 0.55), Vector2(-0.35, 0.5), 16.0, 3.0, 0.22, 2.4],
	]

	var _b := []                   # [bone index, pivot in the parent's rest frame]
	var _th := []                  # spring angles (yaw, pitch)
	var _om := []
	var _last := Vector3.ZERO
	var _vel := Vector3.ZERO
	var _acc := Vector3.ZERO
	var _t := 0.0
	var _ph := 0.0
	var _known := false
	var _ordered := false

	# Adds the helper bones (once; false if the skin was made already without them: the tail then follows the hips).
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
			# (after the crouch and anything else that bends him: the rig adds those after the body is built)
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
			# the swish: slow and heavy, a beat down the tail behind the one above; smaller as he runs (it streams)
			var sw := float(e[8]) * (1.0 - 0.5 * run) * (sin(_t * 1.25 + _ph - float(e[9])) + 0.3 * sin(_t * 0.57 + _ph * 1.7 - float(e[9])))
			var lift := (0.3 if i == 0 else 0.16) * run
			var push := Vector2(-al.x * 0.01, al.z * 0.008) * (1.0 + i * 0.4)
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


# ---------------- wings: a dragon's ----------------

const WING_ROOT := Vector3(0.1, 1.7, -0.19)
const WING_SCALE := 1.12

# The dragon horns' frill in the Wardrobe's skin colour (the crown is built without it, and after his head): once he is
# in the tree, every "DragonHorns" on his skeleton is drawn with his recoloured material.
class CrownTint extends Node:
	const H = preload("res://scripts/tall/infernal_dragon_head.gd")
	var skin := ""

	func _ready() -> void:
		_tint.call_deferred()

	func _tint() -> void:
		var sk := get_parent()
		if sk == null or skin == "":
			return
		var m: Material = H.material(false, skin)
		if H.live(skin) and sk.get_node_or_null("Dragon_Body") != null:
			# (a moving skin, Dec 16: his body's own material, which skin_cycle.gd already moves: the frill moves with him)
			m = (sk.get_node("Dragon_Body") as MeshInstance3D).material_override
		for n in sk.find_children("DragonHorns", "", true, false):
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = m


# A wing skin as the Wardrobe sends it (a skin id, or an outfit's own colour as its hex) -> a colour hex, or "".
static func _wing_hex(skin: String) -> String:
	if skin == "" or skin == "natural":
		return ""
	if skin.begins_with("#"):
		return skin
	return str(load("res://scripts/characters.gd").skin_hex_of(skin))


static func wings(skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mats := wing_materials(_wing_hex(skin))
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


# The wing: demon_wings.gd's bones (S, E, W, FINGERS) and panels; the bones thick and scaled, knuckled, spurs along the
# leading edge, a hooked spur at the elbow and the wrist's thumb claw. Surface 0 the membranes (UV: x along the
# fingers, y = panel + across; COLOR.r how far from a bone), surface 1 the bones (UV.y along each, COLOR.g 1 a claw or
# spur). CUSTOM0 the rest position, so the scales stay put as wing_motion.gd folds it.
static func _wing_mesh(side: float) -> ArrayMesh:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var m := Vector3(side, 1.0, 1.0)
	var W := DemonWings.W
	var E := DemonWings.E
	var S := DemonWings.S
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arm := DemonWings._curve([W, E, S], 10)
	var fingers := []
	for f in DemonWings.FINGERS:
		fingers.append(DemonWings._curve([W, W + f[0], W + f[1]], 10))
	var ribs: Array = fingers + [arm]
	for i in ribs.size() - 1:
		var inner := i == ribs.size() - 2
		_panel(skin, ribs[i], ribs[i + 1], -0.55 if inner else 0.22, float(i), m, side)
	skin.generate_normals()
	var out := skin.commit()
	var bone := SurfaceTool.new()
	bone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var root_pts := DemonWings._curve([Vector3(-0.1, -0.04, 0.07), Vector3(-0.02, 0.0, 0.0), E * 0.45], 6)
	_rib(bone, root_pts, [0.085, 0.078, 0.07, 0.064, 0.06, 0.057, 0.055], m, side, 12, 0.0)
	var upper := DemonWings._curve([E * 0.4, E * 0.75, E], 6)
	_rib(bone, upper, _taper(upper.size(), 0.055, 0.044, 0.0), m, side, 10, 0.0)
	var fore := DemonWings._curve([E, E.lerp(W, 0.5) + Vector3(0, 0.02, 0.01), W], 8)
	_rib(bone, fore, _taper(fore.size(), 0.046, 0.036, 0.008), m, side, 10, 0.0)
	for f in fingers:
		_rib(bone, f, _taper(f.size(), 0.03, 0.011, 0.006), m, side, 8, 0.0)
	_rib(bone, DemonWings._curve([E - Vector3(0.025, 0.0, 0.0), E + Vector3(0.03, 0.02, 0.0)], 3), [0.045, 0.062, 0.048], m, side, 10, 0.0)
	_rib(bone, DemonWings._curve([W - Vector3(0.03, 0.0, 0.0), W + Vector3(0.03, 0.0, 0.0)], 3), [0.04, 0.054, 0.04], m, side, 10, 0.0)
	# the thumb claw at the wrist, hooked forward
	_rib(bone, DemonWings._curve([W + Vector3(0.0, 0.03, 0.02), W + Vector3(0.025, 0.13, 0.07), W + Vector3(0.085, 0.19, 0.035)], 6),
			[0.034, 0.029, 0.022, 0.015, 0.008, 0.0], m, side, 8, 1.0)
	# a hooked spur off the elbow, back and up
	_rib(bone, DemonWings._curve([E + Vector3(-0.01, 0.02, -0.01), E + Vector3(-0.04, 0.11, -0.04), E + Vector3(-0.02, 0.19, -0.03)], 5),
			[0.03, 0.024, 0.016, 0.009, 0.0], m, side, 8, 1.0)
	# spurs along the leading edge (the upper arm and the forearm), raking back toward the tip
	for k in 5:
		var u := float(k) / 4.0
		var on: Vector3 = E * lerpf(0.5, 0.92, u) if k < 2 else E.lerp(W, lerpf(0.2, 0.85, (u - 0.5) / 0.5))
		var lead := Vector3(0.0, 1.0, 0.2).normalized()
		var len := lerpf(0.06, 0.04, u)
		var tip := on + lead * len + Vector3(0.035, 0.0, 0.0)
		_rib(bone, DemonWings._curve([on, on.lerp(tip, 0.5) + Vector3(0, 0.004, 0), tip], 4), [0.017, 0.012, 0.006, 0.0], m, side, 6, 1.0)
	# claws on the finger tips
	for f in DemonWings.FINGERS:
		var tip: Vector3 = W + f[1]
		var dir: Vector3 = (f[1] - f[0]).normalized()
		_rib(bone, DemonWings._curve([tip - dir * 0.01, tip + dir * 0.045 + Vector3(0, -0.01, -0.01), tip + dir * 0.07 + Vector3(0, -0.038, -0.02)], 4),
				[0.014, 0.011, 0.006, 0.0], m, side, 6, 1.0)
	bone.generate_normals()
	out = bone.commit(out)
	var final := ArrayMesh.new()
	for s in out.get_surface_count():
		var arr := out.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var c0 := PackedFloat32Array()
		c0.resize(v.size() * 4)
		for i in v.size():
			c0[i * 4] = v[i].x
			c0[i * 4 + 1] = v[i].y
			c0[i * 4 + 2] = v[i].z
			c0[i * 4 + 3] = float(s)
		arr[Mesh.ARRAY_CUSTOM0] = c0
		final.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	WingMotion.tag(final, WingMotion.membrane(S, E, W, DemonWings.FINGERS))
	_cache[key] = final
	return final


static func _taper(n: int, r0: float, r1: float, knuckle: float) -> Array:
	var out := []
	for i in n:
		var t := float(i) / maxf(n - 1, 1)
		out.append(lerpf(r0, r1, t) + knuckle * exp(-pow((t - 0.5) * 6.0, 2.0)))
	return out


# demon_wings.gd's panel (UV as there), finer, billowed.
static func _panel(st: SurfaceTool, a: Array, b: Array, sag: float, panel: float, m: Vector3, side: float) -> void:
	var rows := 12
	var cols := 9
	var grid := []
	var root: Vector3 = a[0]
	for r in rows + 1:
		var u := float(r) / rows
		var pa := DemonWings._at(a, u)
		var pb := DemonWings._at(b, u)
		var row := []
		for c in cols + 1:
			var v := float(c) / cols
			var p := pa.lerp(pb, v)
			var bow := sin(PI * v)
			p = p.lerp(root, sag * bow * pow(u, 3.0))
			p.z -= 0.055 * bow * sin(PI * minf(u * 1.15, 1.0)) * (pa.distance_to(pb) / 0.6)
			row.append([p * m, Vector2(u, panel + v * 0.999), bow])
		grid.append(row)
	for r in rows:
		for c in cols:
			var q := [grid[r][c], grid[r + 1][c], grid[r + 1][c + 1], grid[r][c + 1]]
			for tri in ([[0, 1, 2], [0, 2, 3]] if side > 0.0 else [[0, 2, 1], [0, 3, 2]]):
				for k in tri:
					var e: Array = q[k]
					st.set_uv(e[1])
					st.set_color(Color(e[2], 0, 0))
					st.add_vertex(e[0])


# A bone along `pts` with these radii (UV.y along it, UV.x round; COLOR.g 1 a claw or spur).
static func _rib(st: SurfaceTool, pts: Array, radii: Array, m: Vector3, side: float, sides: int, claw: float) -> void:
	var n := pts.size()
	var rings := []
	var ref := Vector3.FORWARD
	for i in n:
		var t: Vector3
		if i == 0:
			t = (pts[1] - pts[0]).normalized()
		elif i == n - 1:
			t = (pts[i] - pts[i - 1]).normalized()
		else:
			t = (pts[i + 1] - pts[i - 1]).normalized()
		var x := ref - t * ref.dot(t)
		if x.length() < 0.01:
			x = t.cross(Vector3.UP)
		x = x.normalized()
		var y := t.cross(x)
		var r: float = radii[mini(i, radii.size() - 1)]
		var ring := []
		for j in sides + 1:
			var a := TAU * j / sides
			var d := x * cos(a) + y * sin(a)
			ring.append([(pts[i] + d * r) * m, Vector2(float(j) / sides, float(i) / maxf(n - 1, 1))])
		rings.append(ring)
	var col := Color(1, claw, 0)
	for i in n - 1:
		var mid: Vector3 = (pts[i] + pts[i + 1]) * 0.5 * m
		for j in sides:
			var q := [rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1]]
			var outward: Vector3 = (q[0][0] + q[2][0]) * 0.5 - mid
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var pa: Vector3 = q[tri[0]][0]
				var pb: Vector3 = q[tri[1]][0]
				var pc: Vector3 = q[tri[2]][0]
				var order := [tri[0], tri[1], tri[2]]
				if (pb - pa).cross(pc - pa).dot(outward) > 0.0:
					order = [tri[0], tri[2], tri[1]]
				for k in order:
					st.set_color(col)
					st.set_uv(q[k][1])
					st.add_vertex(q[k][0])
	if radii[0] > 0.0:
		var c0: Vector3 = pts[0] * m
		for j in sides:
			var pa: Vector3 = rings[0][j][0]
			var pb: Vector3 = rings[0][j + 1][0]
			var tdir: Vector3 = (pts[0] - pts[1]) * m
			var order := [c0, pa, pb] if (pa - c0).cross(pb - c0).dot(tdir) > 0.0 else [c0, pb, pa]
			for p in order:
				st.set_color(col)
				st.set_uv(Vector2(0, 0))
				st.add_vertex(p)


static func wing_materials(skin_hex := "") -> Array:
	var pal := IDH.palette_for(skin_hex)
	var key := "wing_mats" + str(pal["hide"]) + ("live" if IDH.live(skin_hex) else "")
	if not _cache.has(key):
		var params := {}
		for k in pal:
			params[k + "_col"] = Color(pal[k])
		params.merge(IDH.live_params(skin_hex))   # (a moving skin: the shader works his colours out, IDH.TONES_GLSL)
		var code := "shader_type spatial;\nrender_mode diffuse_burley, cull_disabled;\n" + IDH.tones_glsl() + WING_SHADER
		var a := K.material("infernal_dragon_wing", code, params.merged({"ribs": false}))
		var b := K.material("infernal_dragon_wing", code, params.merged({"ribs": true}))
		_cache[key] = [a, b]
	return _cache[key]


# The wings. The membrane: dark crimson leather, near black at the bones and along the trailing edge, branching veins of
# fire running out along the fingers (pulsing outward), fine wrinkles across the stretch, the light glowing orange
# through it. The bones: his scaled hide with ember cracks; claws and spurs black and polished.
const WING_SHADER := """
uniform vec3 hide_col; uniform vec3 hide_dark_col; uniform vec3 hide_rim_col;
uniform vec3 ember_col; uniform vec3 ember_hot_col;
uniform vec3 claw_col; uniform vec3 frill_col; uniform vec3 horn_col;
uniform bool ribs = false;
varying vec3 rp;
varying vec2 pv;
varying float thin;
varying float clawv;

void vertex() {
	rp = CUSTOM0.xyz;
	pv = UV;
	thin = COLOR.r;
	clawv = COLOR.g;
}

uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h3(vec3 p) {
	ivec3 c = ivec3(floor(p));
	uint h = ih(uint(c.x) ^ ih(uint(c.y) ^ ih(uint(c.z) + 2654435769u)));
	return float(h & 16777215u) / 16777215.0;
}
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float n2(vec2 p) { return n3(vec3(p, 0.5)); }
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }

void fragment() {
	// his skin's colours: the uniforms, or worked out from a moving skin (skin_tones, IDH.TONES_GLSL)
	vec3 hide_c = hide_col; vec3 hide_dark_c = hide_dark_col; vec3 hide_rim_c = hide_rim_col; vec3 frill_c = frill_col;
	vec3 belly_c = vec3(0.0); vec3 belly_dark_c = vec3(0.0);
	skin_tones(hide_c, hide_dark_c, hide_rim_c, belly_c, belly_dark_c, frill_c);
	vec3 c;
	vec3 emit = vec3(0.0);
	float rough = 0.55;
	float pulse = 0.7 + 0.3 * sin(TIME * 1.5 - pv.x * 4.0);
	if (ribs) {
		if (clawv > 0.5) {
			c = mix(horn_col, claw_col, pv.y) * (0.85 + 0.25 * n3(rp * 300.0));
			rough = 0.2;
		} else {
			// scales along the bone: rings of them, offset row to row
			float u = pv.y * 26.0;
			float row = floor(u);
			float a = pv.x * 10.0 + 0.5 * mod(row, 2.0);
			vec2 f = vec2(fract(a) - 0.5, fract(u) - 0.5);
			float dome = clamp(1.0 - length(f * vec2(1.6, 1.4)), 0.0, 1.0);
			c = mix(hide_dark_c, hide_c, 0.3 + 0.7 * dome) * (0.85 + 0.3 * h3(vec3(row, floor(a), 1.0)));
			c = mix(c, hide_rim_c, 0.25 * smoothstep(0.5, 0.9, dome));
			float crack = smoothstep(0.62, 0.7, n3(rp * 18.0)) * (1.0 - smoothstep(0.0, 0.15, dome));
			emit = lin(mix(ember_col, ember_hot_col, 0.3)) * crack * 1.4 * pulse;
			rough = 0.45;
		}
	} else {
		float across = fract(pv.y);
		float panel = floor(pv.y);
		// veins: out along the fingers, branching as they go (more of them further out)
		float n = floor(2.0 + pv.x * 4.0);
		float w = across * n + (n2(vec2(pv.x * 6.0, panel * 3.1 + across * 2.0)) - 0.5) * 0.9;
		float vein = 1.0 - smoothstep(0.0, 0.06 + 0.05 * (1.0 - pv.x), abs(fract(w) - 0.5) * 2.0);
		vein *= smoothstep(0.03, 0.18, pv.x) * smoothstep(0.0, 0.15, thin);
		float wr = sin(pv.x * 95.0 + n2(vec2(across * 9.0, panel)) * 6.0) * 0.5 + 0.5;
		float mott = n2(vec2(pv.x * 18.0, across * 14.0 + panel * 7.0));
		c = frill_c * (0.7 + 0.4 * mott) * (0.96 + 0.04 * wr);
		c = mix(c, hide_dark_c, (1.0 - smoothstep(0.0, 0.35, thin)) * 0.8);
		c = mix(c, hide_dark_c, smoothstep(0.88, 1.0, pv.x) * 0.7);
		vec3 fire = mix(ember_col, ember_hot_col, 0.25 + 0.3 * pulse);
		c = mix(c, fire * 0.5, vein * 0.8);
		float wave = 0.6 + 0.4 * sin(TIME * 2.2 - pv.x * 9.0 + panel * 1.7);
		emit = lin(fire) * vein * 1.5 * wave;
		BACKLIGHT = lin(ember_col) * thin * (1.0 - vein * 0.6) * 0.8;
		rough = 0.68 + 0.06 * wr;
	}
	if (!FRONT_FACING) { c *= 0.8; }
	ALBEDO = lin(c);
	EMISSION = emit;
	ROUGHNESS = rough;
	SPECULAR = ribs ? 0.4 : 0.22;
}
"""
