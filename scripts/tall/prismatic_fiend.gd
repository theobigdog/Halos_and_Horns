# The Prismatic Fiend (demon; the Prismatic pair, Dec 8 late: Ted's "can we make a new 'prismatic' set of skins based on
# these gemini-generated images"). The character in tools/previews/concepts/prismatic/prismatic_demon_ref.png, in the
# game's tall stylized look; his twin is the Prismatic Seraph (the same rainbow: she pure and pearlescent, he burning and
# dark). Not lava and cracks (the Magma Golem, the Fire Elemental): dark armour, dark violet skin and rainbow fire.
#   - his body of its own (no TALL_FIGURE entry: only his own pieces mix with him), shaped on the tall men's figure
#     (tall_figure_m.gd, M: its torso, arms, legs and joins, so every joint bends as theirs do) and made a fiend's by
#     prismatic_fiend_head.gd's bulk(): broad shoulders, a deep chest, big arms, a hard narrow waist, powerful thighs;
#     dark charcoal-violet skin, orange rune lines glowing down his front (the head file's SHADER);
#   - dark spiked armour, blackened steel trimmed in dull bronze, every plate inlaid with runes burning in the rainbow:
#     great layered pauldrons with spikes rising off them, bracers with blades raking back toward the elbow, a knee cop
#     with a spike and a greave down each shin, a belt with a V-shaped buckle plate;
#   - a ragged, layered loincloth before and behind, its torn hems burning with rainbow fire;
#   - clawed hands (four fingers and a thumb, black claws); digitigrade clawed feet: standing high on three big clawed
#     toes, the heel lifted into a hock with a spur;
#   - a long spiked tail, barbed fins near its end and an arrowhead blade on the tip edged in rainbow fire, swaying on
#     four bones of its own (Sway);
#   - huge torn bat wings (demon_wings.gd's skeleton, made bigger), their dark membranes veined with rainbow fire running
#     out from the bones (warm at the root, violet at the edge), holed and ragged, every tear's edge burning;
#   - a glaive on his back (the picture's, worn: the throw and attack animations need his hands free): a long haft
#     bound in leather riding up between his wings from a hook on his belt, the blade over his head behind the crest,
#     its edges burning with the rainbow, little rainbow flames licking off them;
#   - his head, crest of rainbow fire and his crown (curled ram horns): prismatic_fiend_head.gd.
# Model space at rest (tall_kit.gd), skinned by the Bag; one material (the head file's) for all of him but his flames
# and his wings.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const FH = preload("res://scripts/tall/prismatic_fiend_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")

const NAME := "PrismaticFiend"
const LABEL := "Prismatic Fiend"
const ROLE := "demon"
const CROWN := "horns_prismatic"
const CROWN_LABEL := "Prismatic ram horns"
const PALETTE := FH.PALETTE

const P_SKIN := FH.P_SKIN
const P_ARMOUR := FH.P_ARMOUR
const P_HORN := FH.P_HORN
const P_CLOTH := FH.P_CLOTH
const P_GLAIVE := FH.P_GLAIVE
const P_LEATHER := FH.P_LEATHER

# kinds in COLOR.a (P_HORN)
const HORN := 1.0
const CLAW := 0.5
const SPIKE := 0.3

const BELT_Y := 1.16

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, _role: String, _skin_hex: String) -> void:
	var tail := Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var m := FH.material()
	var fire := FH.flame_material()
	match slot:
		"head":
			FH.add(sk, m, fire)
		"upper":
			K.put(sk, "Fiend_Body", _upper_mesh(), m)
			K.put(sk, "Fiend_Armour", _armour_mesh(), m)
			K.hang(sk, "chest", "FiendGlaive", _glaive_mesh(), FH.material2())
			var fl := K.hang(sk, "chest", "FiendGlaiveFire", _glaive_flames(), fire)
			_unshadowed(fl.get_child(0) as MeshInstance3D)
		"lower":
			K.put(sk, "Fiend_Legs", _lower_mesh(), m)
			K.put(sk, "Fiend_Loincloth", _loin_mesh(), m)
			K.put(sk, "Fiend_Tail", Sway.remapped(_tail_mesh(), sk, tail), m)
			if tail and sk.get_node_or_null("FiendSway") == null:
				var s := Sway.new()
				s.name = "FiendSway"
				sk.add_child(s)


static func _unshadowed(mi: MeshInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func hull() -> PackedVector3Array:
	return FH.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return FH.crown(hull_pts, FH.material())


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
	# up where the torso dives into his neck (prismatic_fiend_head.gd _neck: a plain column) it takes the neck's own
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


# A strong neck: the figure's neck flares out into a collar at its foot (hidden under everyone else's clothes); bare,
# that read as a ring round it. Front and back taper smoothly instead from the chest at 1.84 up into the neck, always
# a few millimetres outside the head's neck (elemental_fire.gd's _lean_neck, on his thicker column).
static func _strong_neck(b, count: int) -> void:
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
		var rt := maxf(lerpf(r0, FH.neck_r(1.95) + 0.003, s), FH.neck_r(p.y) + 0.003)
		var rn := lerpf(r, minf(r, rt), fb)
		var u := v / r * rn
		b.v[i] = Vector3(u.x, p.y, zc + u.y * 1.05)


# A rule that skins everything to the body's weights at one point (a spike, a claw: rigid on the skin there).
static func _at(p: Vector3) -> Callable:
	var w: Dictionary = M.body_weights(p)
	return func(_q: Vector3) -> Dictionary: return w


# Rings (closed loops, all the same length) joined into a surface with ONE winding for all of it (a vote of its quads
# against the outward direction from each ring's middle): a closed plate's inner face then faces in, as it should.
# uv2(i, j) for each point.
static func _loft(b, rings: Array, uv2: Callable) -> void:
	var n: int = rings[0].size()
	var base: int = b.v.size()
	var cen := []
	for r in rings:
		var c := Vector3.ZERO
		for p in r:
			c += p / n
		cen.append(c)
	for i in rings.size():
		for j in n:
			b.add(rings[i][j], Vector2(float(j) / n, float(i) / maxf(rings.size() - 1, 1)), uv2.call(i, j))
	var vote := 0.0
	for i in rings.size() - 1:
		var mid: Vector3 = (cen[i] + cen[i + 1]) * 0.5
		for j in n:
			var a: int = base + i * n + j
			var bb: int = base + i * n + (j + 1) % n
			var c: int = base + (i + 1) * n + (j + 1) % n
			var o: Vector3 = (b.v[a] + b.v[c]) * 0.5 - mid
			vote += signf((b.v[bb] - b.v[a]).cross(b.v[c] - b.v[a]).dot(o))
	for i in rings.size() - 1:
		for j in n:
			var a: int = base + i * n + j
			var bb: int = base + i * n + (j + 1) % n
			var c: int = base + (i + 1) * n + (j + 1) % n
			var d: int = base + (i + 1) * n + j
			if vote > 0.0:
				b.idx.append_array([a, c, bb, a, d, c])
			else:
				b.idx.append_array([a, bb, c, a, c, d])


# A plate with a thickness lying on a surface: f(u, v) -> [point, outward normal] (u, v 0..1); `th` thick at its
# middle, bevelled to a thin edge all round. The plate is one closed surface (rings along u, each running out along
# its outer face and back along its inner one), its ends pinched shut. uvm(u, v) -> UV2 (the shader's along, across).
static func _shell(b, f: Callable, nu: int, nv: int, th: float, uvm: Callable) -> void:
	var rings := []
	var uvs := []
	for i in nu + 1:
		var u := float(i) / nu
		var tu := smoothstep(0.0, 0.14, u) * smoothstep(1.0, 0.86, u)
		var outer := []
		var inner := []
		var uo := []
		var ui := []
		for j in nv + 1:
			var v := float(j) / nv
			var tv := 0.35 + 0.65 * smoothstep(0.0, 0.12, v) * smoothstep(1.0, 0.88, v)
			var e: Array = f.call(u, v)
			var p: Vector3 = e[0]
			var n: Vector3 = e[1]
			var t := th * tv * maxf(tu, 0.0)
			# (pinched ends: the plate's middle surface)
			outer.append(p + n * (t if i > 0 and i < nu else th * 0.5 * tv))
			inner.append(p + n * (0.0 if i > 0 and i < nu else th * 0.5 * tv))
			uo.append(uvm.call(u, v))
			ui.append(uvm.call(u, v))
		inner.reverse()
		ui.reverse()
		rings.append(outer + inner)
		uvs.append(uo + ui)
	b.group()
	_loft(b, rings, func(i: int, j: int) -> Vector2: return uvs[i][j])


# A curved cone (a spike, a claw, a barb): from `root` along `dir` for `len`, bending toward `bend` as it goes, radius
# r at the root to a point (flattened across by `flat`). UV2.x along it.
static func spike(b, root: Vector3, dir: Vector3, len: float, r: float, bend := Vector3.ZERO, sides := 7, segs := 6, flat := 1.0) -> void:
	var pts := []
	var d := dir.normalized()
	for i in segs + 1:
		var t := float(i) / segs
		pts.append(root + d * len * t + bend * len * t * t)
	var fr := K.frames(pts, Vector3.UP if absf(d.y) < 0.9 else Vector3.FORWARD)
	var rings := []
	for i in pts.size():
		var t := float(i) / segs
		var rr := r * pow(1.0 - t, 1.1) + 0.0006
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((pts[i] as Vector3) + (fr[i][0] as Vector3) * cos(a) * rr * flat + (fr[i][1] as Vector3) * sin(a) * rr)
		rings.append(ring)
	b.group()
	var base: int = b.v.size()
	b.tube(rings, true)
	for k in range(base, b.v.size()):
		b.uv2[k] = Vector2(b.uv2[k].x, 0.0)


# A claw along the points: thick at the root, hooked, to a point.
static func _claw(b, pts: Array, r: float) -> void:
	var path := K.spline(pts, 7)
	b.group()
	b.paint(Color(0, 0, 0, CLAW), P_HORN)
	var base: int = b.v.size()
	b.round_tube(path, Vector3.UP, 7, func(t: float) -> float: return r * (1.0 - pow(t, 1.2) * 0.95))
	for k in range(base, b.v.size()):
		b.uv2[k] = Vector2(b.uv2[k].x, 0.0)


# A strong finger along the points (knuckled), its claw carried on from its end.
static func _finger(b, pts: Array, r: float, claw_len: float, curl: Vector3, plate := false) -> void:
	var path := K.spline(pts, 8)
	var cnt := path.size()
	b.group()
	if plate:
		# a gauntlet's finger: three overlapping plates, each flaring at its lower end
		b.paint(Color(0.6, 0, 0, 0.1), P_ARMOUR)
		var base: int = b.v.size()
		b.round_tube(path, Vector3.UP, 8, func(t: float) -> float:
			return r * 1.15 * (1.0 - 0.22 * t) * (1.0 + 0.16 * smoothstep(0.0, 1.0, fmod(t * 3.0, 1.0))))
		for k in range(base, b.v.size()):
			b.uv2[k] = Vector2(0.5, 0.0)
	else:
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		b.round_tube(path, Vector3.UP, 8, func(t: float) -> float:
			return r * (1.0 - 0.26 * t) * (1.0 + 0.14 * g(t - 0.38, 0.06) + 0.1 * g(t - 0.72, 0.05)))
	var last: Vector3 = path[cnt - 1]
	var dir: Vector3 = (last - (path[cnt - 2] as Vector3)).normalized()
	_claw(b, [last - dir * r * 1.1, last + dir * claw_len * 0.5 + curl * claw_len * 0.12, last + dir * claw_len * 0.82 + curl * claw_len * 0.58], r * 0.9)


# ---------------- the upper body: torso, arms, hands ----------------

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SKIN)
	M.torso(b, 48, 0.0)
	_strong_neck(b, b.v.size())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		M.arm(b, side)
	var n := b.v.size()
	for side: float in [-1.0, 1.0]:
		_hand(b, side)
	_cache["upper"] = _bulked(b, n)
	return _cache["upper"]


# A big clawed hand (built where he is, after his build): a broad palm, four strong fingers curling down, a thumb
# forward, each with a black hooked claw.
static func _hand(b, side: float) -> void:
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.003
	var y0 := M.ARM_Y
	var rings := []
	for i in 9:
		var t := float(i) / 8.0
		var x := lerpf(0.962, 1.082, t)
		var hw := lerpf(0.035, 0.042, smoothstep(0.0, 0.5, t)) - 0.003 * smoothstep(0.85, 1.0, t)
		var hh := lerpf(0.027, 0.016, smoothstep(0.0, 0.7, t))
		var knuck := 0.0035 * g(t - 0.9, 0.1)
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
	b.blob(Vector3(1.078 * side, y0 - 0.002, z0), 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.013, 0.015, 0.04))
	for f in 4:
		var z := z0 + lerpf(0.03, -0.03, f / 3.0)
		var len: float = [0.1, 0.112, 0.106, 0.088][f]
		var x0 := 1.074
		var pts := [Vector3(x0 * side, y0 - 0.001, z), Vector3((x0 + len * 0.38) * side, y0 - 0.005, z0 + (z - z0) * 1.1),
				Vector3((x0 + len * 0.72) * side, y0 - 0.018, z0 + (z - z0) * 1.2), Vector3((x0 + len) * side, y0 - 0.038, z0 + (z - z0) * 1.25)]
		_finger(b, pts, 0.0102 if f < 3 else 0.0092, 0.058, Vector3.DOWN, true)
	var thumb := [Vector3(0.985 * side, y0 - 0.006, z0 + 0.03), Vector3(1.028 * side, y0 - 0.014, z0 + 0.054),
			Vector3(1.064 * side, y0 - 0.025, z0 + 0.064)]
	_finger(b, thumb, 0.011, 0.045, Vector3.DOWN, true)
	_gauntlet(b, side, z0, y0)


# The gauntlet's back: a plate over the back of the hand from the wrist to the knuckles, a short spike off each knuckle.
static func _gauntlet(b, side: float, z0: float, y0: float) -> void:
	b.paint(Color(0.64, 0, 0, 0.1), P_ARMOUR)
	_shell(b, func(u: float, v: float) -> Array:
		var x := lerpf(0.952, 1.078, u)
		var t := clampf((x - 0.962) / 0.12, 0.0, 1.0)
		var hw := lerpf(0.035, 0.042, smoothstep(0.0, 0.5, t)) + 0.006
		var hh := lerpf(0.027, 0.016, smoothstep(0.0, 0.7, t)) + 0.006
		var a := lerpf(0.12 * PI, 0.88 * PI, v)
		var p := Vector3(x * side, y0 + sin(a) * hh, z0 + cos(a) * hw)
		return [p, Vector3(0.0, sin(a) / hh, cos(a) / hw).normalized()], 8, 10, 0.006,
		func(u: float, v: float) -> Vector2: return Vector2(u, v * 2.0 - 1.0))
	b.paint(Color(0, 0, 0, SPIKE), P_HORN)
	for f in 4:
		var z := z0 + lerpf(0.03, -0.03, f / 3.0)
		spike(b, Vector3(1.07 * side, y0 + 0.018, z), Vector3(0.6 * side, 1.0, 0.0), 0.028, 0.006, Vector3.ZERO, 6, 3)


# ---------------- the armour ----------------

# A point on his arm at x, phi `d` off it, and the outward normal there.
static func _arm_f(side: float, x: float, phi: float, d: float) -> Array:
	var p := M.arm_point(side, x, phi, d)
	var q := M.arm_point(side, x, phi, d + 0.01)
	return [p, (q - p).normalized()]


static func _leg_f(side: float, y: float, a: float, d: float) -> Array:
	var p := M.leg_point(side, y, a, d)
	var q := M.leg_point(side, y, a, d + 0.01)
	return [p, (q - p).normalized()]


static func _armour_mesh() -> ArrayMesh:
	if _cache.has("armour"):
		return _cache["armour"]
	var b := K.Bag.new()
	b.use(M.rule())
	var spikes := []      # [root (on the figure), out (further out), len, r, bend, dir nudge] built on him after the bulk
	for side: float in [-1.0, 1.0]:
		var seed := 0.3 if side > 0.0 else 0.7
		# the pauldron: a great domed cap over the shoulder, three lames under it down the upper arm, each lapping over
		# the next and standing further off; round from the front of the shoulder over the top to the back. Only the cap
		# carries a rune seam (COLOR.a 1); the lames are plain (0.1).
		var lames := [[0.12, 0.34, 2.2, 0.05, 0.014, 1.0], [0.29, 0.4, 2.0, 0.034, 0.011, 0.1], [0.36, 0.46, 1.84, 0.026, 0.009, 0.1],
				[0.42, 0.52, 1.66, 0.018, 0.008, 0.1]]
		for k in lames.size():
			var L: Array = lames[k]
			var x0: float = L[0]
			var x1: float = L[1]
			var ph: float = L[2]
			var d0: float = L[3]
			b.paint(Color(seed + 0.1 * k, 0, 0, L[5]), P_ARMOUR)
			_shell(b, func(u: float, v: float) -> Array:
				var x := lerpf(x0, x1, u)
				var phi := lerpf(ph, -ph, v)
				# (it stands off more over the crown of the shoulder: a dome, not a sleeve; its lower rim flared out)
				var d := d0 + (0.026 if k == 0 else 0.008) * sin(PI * u) * cos(phi * 0.5) + 0.008 * smoothstep(0.7, 1.0, u)
				return _arm_f(side, x, phi, d), 12 if k == 0 else 8, 14 if k == 0 else 10, float(L[4]),
				func(u: float, v: float) -> Vector2: return Vector2(v, u * 2.0 - 1.0))
		# spikes off the cap: five, rising from its crown and raking out and back, the biggest nearest his neck; a
		# smaller row down the lames' front
		for k in 5:
			var x := lerpf(0.2, 0.34, k / 4.0)
			var phi := lerpf(0.3, -0.35, k / 4.0)
			spikes.append([M.arm_point(side, x, phi, 0.075), M.arm_point(side, x, phi, 0.105), [0.12, 0.15, 0.14, 0.11, 0.085][k],
					[0.028, 0.027, 0.023, 0.019, 0.016][k], Vector3(0.3 * side, 0.1, -0.4), Vector3(0.75 * side, 0.9, -0.15)])
		for k in 3:
			var x := lerpf(0.34, 0.46, k / 2.0)
			spikes.append([M.arm_point(side, x, 1.0, 0.045 - 0.008 * k), M.arm_point(side, x, 1.0, 0.07), 0.05, 0.011,
					Vector3(0.2 * side, -0.1, 0.0), Vector3(0.3 * side, 0.2, 0.4)])
		# the bracer: a cuff of plate round the forearm, flared at the wrist, a rune down its outside
		_bracer(b, side, seed)
		# blades raking back along its outside toward the elbow
		for k in 3:
			var x := lerpf(0.76, 0.9, k / 2.0)
			var phi := -0.55
			spikes.append([M.arm_point(side, x, phi, 0.016), M.arm_point(side, x, phi, 0.04), lerpf(0.085, 0.06, k / 2.0), 0.013,
					Vector3(-side * 0.45, 0.0, 0.0), Vector3(-side * 0.7, 0.1, -0.2)])
		# the knee cop: a dome over the kneecap, a spike out of it
		b.paint(Color(seed + 0.4, 0, 0, 1.0), P_ARMOUR)
		_shell(b, func(u: float, v: float) -> Array:
			var y := lerpf(0.71, 0.555, u)
			var a := lerpf(-1.35, 1.35, v)
			return _leg_f(side, y, a, 0.016 + 0.01 * sin(PI * u) * cos(a * 0.5)), 8, 12, 0.009,
			func(u: float, v: float) -> Vector2: return Vector2(u, v * 2.0 - 1.0))
		spikes.append([M.leg_point(side, 0.64, 0.0, 0.03), M.leg_point(side, 0.64, 0.0, 0.06), 0.07, 0.016, Vector3(0, 0.3, 0), Vector3(0, 0.25, 0)])
		# the greave: a plate down the front of the shin, its lower end flaring over the hock
		b.paint(Color(seed + 0.6, 0, 0, 1.0), P_ARMOUR)
		_shell(b, func(u: float, v: float) -> Array:
			var y := lerpf(0.565, 0.225, u)
			var a := lerpf(-1.25, 1.25, v)
			return _leg_f(side, y, a, 0.012 + 0.006 * smoothstep(0.75, 1.0, u)), 10, 10, 0.008,
			func(u: float, v: float) -> Vector2: return Vector2(u, v * 2.0 - 1.0))
		# a short spur down the side of each greave
		spikes.append([M.leg_point(side, 0.42, PI * 0.5, 0.02), M.leg_point(side, 0.42, PI * 0.5, 0.05), 0.05, 0.011,
				Vector3(0, -0.2, -0.3), Vector3(0.2 * side, 0.3, -0.3)])
	# the harness: two broad straps up from the plate on his breastbone over his collarbones, under the pauldrons, and
	# down his back to the glaive's clasp between his shoulder blades
	for side: float in [-1.0, 1.0]:
		b.paint(Color(0.5, 0, 0, 1), P_LEATHER)
		_strap(b, [[1.665, 0.048, true], [1.745, 0.1, true], [1.83, 0.158, true]], side, 0.022, 0.006)
		_strap(b, [[1.6, 0.03, false], [1.71, 0.09, false], [1.83, 0.158, false]], side, 0.022, 0.006)
	# the plate on his breastbone that carries his sigil (COLOR.a 0.6: the shader draws it orange)
	b.paint(Color(0.47, 0, 0, 0.6), P_ARMOUR)
	_shell(b, func(u: float, v: float) -> Array:
		var x := lerpf(-0.062, 0.062, u)
		var hh := 0.062 * sqrt(maxf(1.0 - pow(x / 0.062, 2.0), 0.0))
		var y := 1.665 + lerpf(-hh, hh, v)
		var p := M.torso_front(y, x, 0.012)
		var q := M.torso_front(y, x, 0.022)
		return [p, (q - p).normalized()], 10, 10, 0.01,
		func(u: float, v: float) -> Vector2: return Vector2(u, v * 2.0 - 1.0))
	var n := b.v.size()
	b.paint(Color(0, 0, 0, SPIKE), P_HORN)
	for e: Array in spikes:
		var r0 := FH.bulk(e[0])
		var r1 := FH.bulk(e[1])
		var out := (r1 - r0).normalized()
		b.use(_at(e[0]))
		spike(b, r0 - out * 0.012, out + (e[5] as Vector3), e[2], e[3], e[4], 7, 5)
	_cache["armour"] = FH.finish(_bulked(b, n))
	return _cache["armour"]


# A strap lying on his torso along key points [y, |x|, front?] (this side), `w` half wide, `th` thick, `d` off the skin.
static func _strap(b, keys: Array, side: float, w: float, th: float, d := 0.01) -> void:
	var on := func(y: float, x: float, front: bool, dd: float) -> Vector3:
		var a := M.front_a(y, x) if front else M.back_a(y, x)
		return M.torso_out(y, a, dd, 0.0)
	var at := func(t: float, dd: float) -> Vector3:
		var f := clampf(t, 0.0, 1.0) * (keys.size() - 1)
		var i := mini(int(f), keys.size() - 2)
		var k := f - i
		var a: Array = keys[i]
		var c: Array = keys[i + 1]
		return on.call(lerpf(a[0], c[0], k), lerpf(a[1], c[1], k) * side, a[2], dd)
	_shell(b, func(u: float, v: float) -> Array:
		var p: Vector3 = at.call(u, d)
		var n: Vector3 = ((at.call(u, d + 0.01) as Vector3) - p).normalized()
		var tg: Vector3 = ((at.call(u + 0.02, d) as Vector3) - (at.call(u - 0.02, d) as Vector3)).normalized()
		var acr := tg.cross(n).normalized()
		return [p + acr * lerpf(-w, w, v), n], 10, 4, th,
	func(u: float, v: float) -> Vector2: return Vector2(u, v * 2.0 - 1.0))


# The bracer: a thick cuff round the forearm from below the elbow to the wrist (one closed surface: in at the elbow,
# out along its face, flared at the wrist, back in), the flare rolled.
static func _bracer(b, side: float, seed: float) -> void:
	var xs := []
	var ds := []
	var x0 := 0.7
	var x1 := 0.95
	xs.append(x0)
	ds.append(0.001)
	for i in 11:
		var t := float(i) / 10.0
		xs.append(lerpf(x0 + 0.004, x1, t))
		ds.append(0.013 + 0.004 * smoothstep(0.75, 1.0, t) + 0.002 * smoothstep(0.15, 0.0, t))
	xs.append(x1 + 0.002)
	ds.append(0.001)
	var sides := 22
	var rings := []
	for i in xs.size():
		var ring := []
		for j in sides:
			ring.append(M.arm_point(side, xs[i], TAU * j / sides, ds[i]))
		rings.append(ring)
	b.paint(Color(seed + 0.2, 0, 0, 1.0), P_ARMOUR)
	b.group()
	_loft(b, rings, func(i: int, j: int) -> Vector2:
		var phi := wrapf(TAU * j / sides + 0.55, -PI, PI)
		return Vector2(clampf((float(xs[i]) - x0) / (x1 - x0), 0.0, 1.0), phi / PI))


# ---------------- the lower body: legs, feet, belt ----------------

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		M.leg_tube(b, side, M.LEG_TOP, 0.16, 0.0, 22, true)
	# the belt: a heavy band of leather round his hips, plates of iron riveted round it
	var belt := []
	for k in 8:
		var y := BELT_Y - 0.048 + 0.0137 * k
		belt.append(M.torso_ring(y, 48, 0.009 + 0.011 * sin(PI * k / 7.0), 0.0))
	b.group()
	b.paint(Color(1, 1, 1, 1), P_LEATHER)
	b.tube(belt, false)
	for side: float in [-1.0, 1.0]:
		for ac: float in [0.62, -0.05, -0.75]:
			var a0 := ac if side > 0.0 else PI - ac
			b.paint(Color(0.15 + 0.2 * absf(ac), 0, 0, 0.1), P_ARMOUR)
			_shell(b, func(u: float, v: float) -> Array:
				var a := a0 + lerpf(-0.2, 0.2, u)
				var y := BELT_Y + lerpf(-0.042, 0.042, v)
				var p := M.torso_out(y, a, 0.022, 0.0)
				var q := M.torso_out(y, a, 0.032, 0.0)
				return [p, (q - p).normalized()], 6, 6, 0.007,
				func(u: float, v: float) -> Vector2: return Vector2(u, v * 2.0 - 1.0))
	# the great plate on its front: a shield shape pointing down over his groin, a rune seam down it
	b.paint(Color(0.91, 0, 0, 0.9), P_ARMOUR)
	_shell(b, func(u: float, v: float) -> Array:
		var y := lerpf(BELT_Y + 0.062, BELT_Y - 0.13, u)
		var w := 0.09 * (1.0 - smoothstep(0.35, 1.0, u) * 0.94) * (1.0 + 0.12 * smoothstep(0.2, 0.0, u))
		var x := lerpf(-w, w, v)
		var p := M.torso_front(clampf(y, M.CROTCH_Y + 0.02, 1.5), x, 0.04)
		var q := M.torso_front(clampf(y, M.CROTCH_Y + 0.02, 1.5), x, 0.05)
		return [p, (q - p).normalized()], 12, 10, 0.011,
		func(u: float, v: float) -> Vector2: return Vector2(u, v * 2.0 - 1.0))
	var n := b.v.size()
	for side: float in [-1.0, 1.0]:
		_paw(b, side)
	_cache["lower"] = _bulked(b, n)
	return _cache["lower"]


# A digitigrade clawed foot (built where he is): from the ankle the foot runs down and forward to three big toes, the
# heel lifted off the floor into a hock with a spur behind it; long black claws hooking down to the floor.
static func _paw(b, side: float) -> void:
	var x := M.HIP_X * side
	b.use(K.LEG_L if side > 0.0 else K.LEG_R)
	var path := K.spline([Vector3(x, 0.24, -0.062), Vector3(x, 0.17, -0.068), Vector3(x, 0.1, -0.035), Vector3(x, 0.056, 0.025),
			Vector3(x, 0.042, 0.08)], 12)
	var cnt := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SKIN)
	b.sweep(path, Vector3.FORWARD, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 14.0
		var w := lerpf(0.038, 0.052, smoothstep(0.35, 1.0, t))
		var h := lerpf(0.04, 0.034, t)
		var heel := 0.018 * g(t - 0.3, 0.14) * maxf(-sin(a), 0.0)
		return Vector2(cos(a) * w, sin(a) * h - heel), true)
	# three big toes splayed round the front, each knuckled, a long claw hooking down to the floor
	for k in 3:
		var u := float(k) - 1.0
		var spread := u * 0.3 * side
		var dir := Vector3(sin(spread), 0.0, cos(spread))
		var root := Vector3(x + u * 0.026 * side, 0.045, 0.07)
		var len := 0.085 - absf(u) * 0.014
		var pts := [root, root + dir * len * 0.45 + Vector3(0, 0.004, 0), root + dir * len * 0.85 + Vector3(0, -0.01, 0),
				root + dir * len + Vector3(0, -0.018, 0)]
		_finger(b, pts, 0.019, 0.06, Vector3.DOWN)
	# the spur at the hock, back and down
	var hs := Vector3(x, 0.2, -0.09)
	_claw(b, [hs, hs + Vector3(0, -0.012, -0.022), hs + Vector3(0, -0.035, -0.036)], 0.012)
	# a dewclaw up the inside
	var dw := Vector3(x - side * 0.034, 0.11, -0.012)
	_claw(b, [dw, dw + Vector3(-side * 0.008, -0.01, 0.008), dw + Vector3(-side * 0.01, -0.026, 0.006)], 0.008)
	b.use(M.rule())


# ---------------- the loincloth ----------------

# Two layers before and two behind, hanging from the belt (built where he is, after his build, held clear of his
# thighs): a long narrow panel under, a shorter, wider one over it; each torn ragged at the hem, the shader burning the
# tears with rainbow fire. Skinned to his hips at the top, easing onto both thighs lower down, so they ride his legs in
# a run and a crouch (the gargoyle's tabard's rule).
static func _loin_weights(p: Vector3) -> Dictionary:
	var t := smoothstep(1.1, 0.84, p.y)
	var s := 0.5 + 0.24 * clampf(p.x / 0.1, -1.0, 1.0)
	return {"hips": 1.0 - t, "upperleg.l": t * s, "upperleg.r": t * (1.0 - s)}


# [front?, bottom y, top half width, bottom half width, how far out over the one under it, seed]
const LOIN := [[true, 0.5, 0.085, 0.08, 0.0, 0.11], [true, 0.64, 0.12, 0.115, 0.007, 0.37], [true, 0.82, 0.17, 0.19, 0.014, 0.21],
		[false, 0.46, 0.09, 0.085, 0.0, 0.59], [false, 0.62, 0.125, 0.12, 0.007, 0.83], [false, 0.8, 0.17, 0.19, 0.014, 0.71]]

static func _loin_mesh() -> ArrayMesh:
	if _cache.has("loin"):
		return _cache["loin"]
	var b := K.Bag.new()
	b.use(_loin_weights)
	for e: Array in LOIN:
		var front: bool = e[0]
		var sg := 1.0 if front else -1.0
		var y1: float = e[1]
		var top := BELT_Y - 0.01 if front else BELT_Y - 0.022
		var belt := FH.bulk(M.torso_out(top, PI * 0.5 * sg, 0.0, 0.0)).z + (0.017 + float(e[4])) * sg
		var rows := []
		var nr := 12
		var nc := 10
		for i in nr + 1:
			var t := float(i) / nr
			var front_pts := []
			var back_pts := []
			for j in nc + 1:
				var u := float(j) / nc * 2.0 - 1.0
				var y := lerpf(top, y1, t)
				var w := lerpf(float(e[2]), float(e[3]), t)
				var x := u * w
				var z := belt
				if y > M.CROTCH_Y + 0.01:
					var a := M.front_a(y, x) if front else M.back_a(y, x)
					var zs := FH.bulk(M.torso_out(y, a, 0.0, 0.0)).z + (0.012 + float(e[4])) * sg
					z = maxf(z * sg, zs * sg) * sg
				for side: float in [-1.0, 1.0]:
					var lp := FH.bulk(M.leg_point(side, clampf(y, M.LEG_BOT, M.LEG_TOP), 0.0 if front else PI, 0.0))
					z = maxf(z * sg, (lp.z + (0.045 + float(e[4])) * sg) * sg) * sg
				# a soft fold or two across it, its sides curling back toward him
				z += sg * 0.003 * sin(u * 6.0 + 1.3 * t + float(e[5]) * 9.0) * smoothstep(0.1, 0.5, t)
				z -= sg * 0.8 * x * x
				front_pts.append(Vector3(x, y, z))
				back_pts.append(Vector3(x, y, z - 0.005 * sg))
			back_pts.reverse()
			rows.append(front_pts + back_pts)
		# (a last row pinched to the middle, closing the bottom)
		var last: Array = rows[rows.size() - 1]
		var closed := []
		var half := last.size() / 2
		for j in last.size():
			var k := j if j < half else last.size() - 1 - j
			closed.append(((last[k] as Vector3) + (last[last.size() - 1 - k] as Vector3)) * 0.5)
		rows.append(closed)
		b.group()
		# COLOR.r the seed, COLOR.g the hem (in UV.y: the shader tears it from there up)
		b.paint(Color(float(e[5]), 0.97, 0, 1), P_CLOTH)
		var base: int = b.v.size()
		b.tube(rows, false)
		var w2 := (rows[0] as Array).size()
		for i in rows.size():
			for j in w2:
				var k := j if j <= nc else w2 - 1 - j
				b.uv[base + i * w2 + j] = Vector2(float(k) / nc, minf(float(i) / nr, 1.0))
	_cache["loin"] = FH.finish(b.commit())
	return _cache["loin"]


# ---------------- the tail (its own bones: Sway) ----------------

# Out of the small of his back just over the belt, back and down behind him, sweeping out past his right leg and
# curling up at the end (never down between his legs); spines along its top shrinking toward the tip, two barbed fins
# near the end and an arrowhead blade on the tip, edged in rainbow fire.
const TAIL := [Vector3(0.0, 1.27, -0.07), Vector3(0.0, 1.235, -0.2), Vector3(-0.01, 1.12, -0.36), Vector3(-0.05, 0.93, -0.52),
		Vector3(-0.12, 0.72, -0.66), Vector3(-0.22, 0.55, -0.77), Vector3(-0.35, 0.44, -0.82), Vector3(-0.48, 0.41, -0.79),
		Vector3(-0.58, 0.45, -0.7), Vector3(-0.63, 0.54, -0.6)]
const TAIL_SPLIT := [0.2, 0.42, 0.66]     # where along it the second, third and fourth bones take over
const BLADE_LEN := 0.12


static func _tail_path() -> Array:
	if not _cache.has("tail_path"):
		_cache["tail_path"] = K.spline(TAIL, 72)
	return _cache["tail_path"]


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


# The point on the tail's path at fraction t along it.
static func tail_at(t: float) -> Vector3:
	var path := _tail_path()
	var along := _tail_along()
	for i in path.size() - 1:
		if float(along[i + 1]) >= t:
			var f := (t - float(along[i])) / maxf(float(along[i + 1]) - float(along[i]), 1e-6)
			return (path[i] as Vector3).lerp(path[i + 1], f)
	return path[path.size() - 1]


static func tail_r(t: float) -> float:
	return lerpf(0.058, 0.012, pow(t, 0.7))


static func _tail_mesh() -> ArrayMesh:
	if _cache.has("tail"):
		return _cache["tail"]
	var b := K.Bag.new()
	b.use(["hips"])
	var path := _tail_path()
	var cnt := path.size()
	var along := _tail_along()
	var fr: Array = K.frames(path, Vector3(0, 1.0, 0.25).normalized())
	var sides := 12
	var rings := []
	for i in cnt:
		var t: float = along[i]
		var r := tail_r(t)
		var ring := []
		for j in sides:
			var an := TAU * j / sides
			# a ridge along the top, a little flatter underneath
			var rr := r * (1.0 + 0.14 * pow(maxf(sin(an), 0.0), 6.0)) * (0.9 if sin(an) < 0.0 else 1.0)
			ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(an) + (fr[i][1] as Vector3) * sin(an)) * rr)
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SKIN)
	b.tube(rings, false)
	# the spines along its top, leaning toward the tip
	b.paint(Color(0, 0, 0, SPIKE), P_HORN)
	for k in 10:
		var t := lerpf(0.1, 0.78, float(k) / 9.0)
		var i := 0
		while i < cnt - 1 and float(along[i]) < t:
			i += 1
		var upv: Vector3 = fr[i][1]
		var tan: Vector3 = fr[i][2]
		var r := tail_r(t)
		spike(b, (path[i] as Vector3) + upv * r * 0.8, upv + tan * 0.8, lerpf(0.06, 0.03, float(k) / 9.0), lerpf(0.016, 0.008, float(k) / 9.0),
				tan * 0.3, 6, 4, 0.5)
	# two barbed fins either side near the end, swept back along it
	for k in 2:
		var t := 0.82 + 0.06 * k
		var i := 0
		while i < cnt - 1 and float(along[i]) < t:
			i += 1
		var tan: Vector3 = fr[i][2]
		for s: float in [-1.0, 1.0]:
			var out: Vector3 = (fr[i][0] as Vector3) * s
			b.paint(Color(0, 0, 0, SPIKE), P_HORN)
			spike(b, (path[i] as Vector3) + out * tail_r(t) * 0.6, out * 0.8 + tan * 0.55, 0.06 - 0.012 * k, 0.012, -out * 0.25, 6, 4, 0.45)
	# the arrowhead blade on the tip: flat, barbed at its foot, its edges burning with the rainbow
	var tip: Vector3 = path[cnt - 1]
	var dir: Vector3 = (tip - (path[cnt - 3] as Vector3)).normalized()
	var bn := 14
	var br := []
	for s in bn + 1:
		var t := float(s) / bn
		br.append(tip + dir * (-0.012 + BLADE_LEN * t))
	var bfr: Array = K.frames(br, fr[cnt - 1][1])
	var brings := []
	var uv2s := []
	var bsides := 10
	for i in br.size():
		var t := float(i) / bn
		# barbs at the foot (wide, then a notch), then a leaf to the point
		var w := 0.012 + 0.04 * smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.18, 0.3, t)) + 0.034 * sin(PI * clampf((t - 0.26) / 0.74, 0.0, 1.0)) * (1.0 - smoothstep(0.55, 1.0, t))
		w = maxf(w * (1.0 - pow(smoothstep(0.75, 1.0, t), 1.2)), 0.0006)
		var th := 0.008 * (1.0 - 0.75 * t) + 0.0008
		var ring := []
		var urow := []
		for j in bsides:
			var an := TAU * j / bsides
			ring.append((br[i] as Vector3) + (bfr[i][0] as Vector3) * sin(an) * w + (bfr[i][1] as Vector3) * cos(an) * th)
			urow.append(Vector2(t, sin(an)))
		brings.append(ring)
		uv2s.append(urow)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_GLAIVE)
	_loft(b, brings, func(i: int, j: int) -> Vector2: return uv2s[i][j])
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


# The Bag's commit, then each vertex's weights from how far along the tail the nearest point of its path is (spines,
# fins and the blade go with the stretch of tail they stand on).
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
	return FH.finish(out)


# What swings: the tail, on four helper bones in a chain off his hips (each at rest exactly on the hips, so without
# Sway the tail just follows them). Every frame, after the animation and the crouch, Sway turns each about its pivot: a
# slow swish side to side that runs down the tail (each bone a beat behind the one above), a damped spring pushed by his
# motion (it trails as he sets off and streams back and up as he runs, swings on as he stops), never in through his
# legs (its range); the root bone's yaw kept small so the tail never swings into the glaive's foot.
# (infernal_dragon.gd's Sway, its bones his own.)
class Sway extends SkeletonModifier3D:
	# [bone, parent, the stand-in bone the mesh is written with, pivot (model space at rest), yaw range, pitch range,
	#  stiffness, damping, swish amplitude (radians), swish phase lag]
	const BONES := [
		["fiend.tail0", "hips", "IK-toe.l", Vector3(0.0, 1.27, -0.07), Vector2(-0.16, 0.16), Vector2(-0.12, 0.45), 30.0, 5.0, 0.05, 0.0],
		["fiend.tail1", "fiend.tail0", "IK-toe.r", Vector3(-0.013, 1.101, -0.379), Vector2(-0.4, 0.4), Vector2(-0.2, 0.5), 24.0, 4.2, 0.13, 0.8],
		["fiend.tail2", "fiend.tail1", "control-toe-roll.l", Vector3(-0.091, 0.793, -0.613), Vector2(-0.45, 0.45), Vector2(-0.3, 0.45), 20.0, 3.6, 0.17, 1.6],
		["fiend.tail3", "fiend.tail2", "control-toe-roll.r", Vector3(-0.296, 0.476, -0.808), Vector2(-0.55, 0.55), Vector2(-0.35, 0.5), 16.0, 3.0, 0.22, 2.4],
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
			var sw := float(e[8]) * (1.0 - 0.5 * run) * (sin(_t * 1.25 + _ph - float(e[9])) + 0.3 * sin(_t * 0.57 + _ph * 1.7 - float(e[9])))
			var lift := (0.22 if i == 0 else 0.16) * run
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


# ---------------- the glaive on his back ----------------

# The haft runs up his back from a hook on the back of his belt (beside the tail's root, out to his left), between his
# wings' roots and behind his neck, the blade standing over his head behind the crest. Rigid on his chest; the hook
# reaches down to the belt. Built in model space at rest (K.hang puts it in the chest's space).
const GL_BOT := Vector3(0.125, 1.25, -0.25)
const GL_TOP := Vector3(-0.06, 2.12, -0.36)
const GL_BLADE := 0.54


static func _glaive_axis() -> Array:
	var d := (GL_TOP - GL_BOT).normalized()
	# the blade's flat faces back (seen from behind), its edge to his right (-x side of the axis)
	var flat := Vector3(0, 0, -1)
	var side := d.cross(flat).normalized()
	flat = side.cross(d).normalized()
	return [d, side, flat]


static func _glaive_mesh() -> ArrayMesh:
	if _cache.has("glaive"):
		return _cache["glaive"]
	var b := K.Bag.new()
	b.use(["chest"])
	var ax := _glaive_axis()
	var d: Vector3 = ax[0]
	var side: Vector3 = ax[1]
	var flat: Vector3 = ax[2]
	var L := GL_BOT.distance_to(GL_TOP)
	# the haft: bound in leather, a little thicker at the grip
	var path := []
	for i in 25:
		path.append(GL_BOT + d * (L * float(i) / 24.0))
	var base: int = b.v.size()
	b.group()
	b.paint(Color(0, 0, 0, 0), P_GLAIVE)
	b.round_tube(path, flat, 10, func(t: float) -> float: return 0.0145 + 0.0015 * g(t - 0.5, 0.2), true)
	for k in range(base, b.v.size()):
		b.uv2[k] = Vector2(b.uv2[k].x, 0.0)
	# the fittings: a spiked pommel at the foot, a collar under the blade, a ring halfway
	b.paint(Color(0, 0, 0, 0.5), P_GLAIVE)
	for e in [[0.0, 0.021, 0.022], [1.0, 0.024, 0.032], [0.55, 0.019, 0.012]]:
		var at: Vector3 = GL_BOT + d * L * float(e[0])
		var rings := []
		for k in 5:
			var f := float(k) / 4.0
			var ring := []
			var r: float = float(e[1]) * (0.75 + 0.25 * sin(PI * f))
			for j in 10:
				var a := TAU * j / 10.0
				ring.append(at + d * (f - 0.5) * float(e[2]) + (side * cos(a) + flat * sin(a)) * r)
			rings.append(ring)
		b.group()
		b.tube(rings, true)
	b.paint(Color(0, 0, 0, SPIKE), P_HORN)
	spike(b, GL_BOT + d * 0.005, -d, 0.065, 0.014, Vector3.ZERO, 7, 4)
	# the blade: a heavy curved cleaver, its edge sweeping out to his right and curving to a point, its back toothed
	# with two hooked barbs; dark steel, the rune channel and the edges burning (P_GLAIVE, COLOR.a 1)
	var bn := 22
	var brings := []
	var uv2s := []
	var bsides := 14
	var top := GL_TOP + d * 0.012
	for i in bn + 1:
		var t := float(i) / bn
		# the edge side (-side) bellies out, the back side (+side) is a ridge with two barbs; the tip curls back
		var we := 0.02 + 0.085 * sin(PI * clampf(t / 0.9, 0.0, 1.0) * 0.85) * (1.0 - smoothstep(0.65, 1.0, t))
		var wb := 0.016 + 0.03 * maxf(0.0, 1.0 - absf(t - 0.3) / 0.08) + 0.024 * maxf(0.0, 1.0 - absf(t - 0.58) / 0.07)
		wb *= 1.0 - smoothstep(0.7, 1.0, t) * 0.9
		we = maxf(we, 0.001)
		var c := top + d * (GL_BLADE * t) - side * 0.035 * t * t
		var th := 0.009 * (1.0 - 0.6 * t) + 0.0012
		var ring := []
		var urow := []
		for j in bsides:
			var an := TAU * j / bsides
			var s := sin(an)
			var w := we if s < 0.0 else wb
			ring.append(c + side * s * w + flat * cos(an) * th * (1.0 - 0.5 * s * s))
			urow.append(Vector2(t, s))
		brings.append(ring)
		uv2s.append(urow)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_GLAIVE)
	_loft(b, brings, func(i: int, j: int) -> Vector2: return uv2s[i][j])
	# the clasp: a bronze bracket out of a plate on his spine between the wings' roots, a ring round the haft
	var ty := (1.6 - GL_BOT.y) / (GL_TOP.y - GL_BOT.y)
	var hp := GL_BOT + d * L * ty
	var sp := Vector3(0.015, 1.6, FH.bulk(M.torso_out(1.6, -PI * 0.5, 0.0, 0.0)).z + 0.006)
	b.paint(Color(0, 0, 0, 0.5), P_GLAIVE)
	b.group()
	b.round_tube(K.spline([sp, sp.lerp(hp, 0.5) + Vector3(0, 0.012, 0), hp], 5), Vector3.UP, 8, func(t: float) -> float: return 0.009 * (1.0 - 0.25 * t))
	var rr := []
	for k in 4:
		var f := float(k) / 3.0
		var ring := []
		for j in 12:
			var a := TAU * j / 12.0
			ring.append(hp + d * (f - 0.5) * 0.026 + (side * cos(a) + flat * sin(a)) * (0.0215 + 0.004 * sin(PI * f)))
		rr.append(ring)
	b.group()
	b.tube(rr, true)
	b.group()
	b.blob(sp, 5, 10, func(q: Vector3) -> Vector3: return q * Vector3(0.026, 0.034, 0.008))
	# the hook: from the back of his belt up and out to cradle the haft's foot
	b.paint(Color(0, 0, 0, 0.5), P_GLAIVE)
	var hk := [Vector3(0.12, 1.15, -0.168), Vector3(0.124, 1.2, -0.19), Vector3(GL_BOT.x + 0.02, GL_BOT.y + 0.03, GL_BOT.z - 0.012),
			Vector3(GL_BOT.x + 0.004, GL_BOT.y + 0.06, GL_BOT.z - 0.024)]
	b.group()
	b.round_tube(K.spline(hk, 5), Vector3.FORWARD, 7, func(t: float) -> float: return 0.0075 * (1.0 - 0.3 * t))
	_cache["glaive"] = b.commit_rigid()
	return _cache["glaive"]


# Little rainbow flames licking up off the blade's edge and its barbs (rigid on the chest, like the glaive).
static func _glaive_flames() -> ArrayMesh:
	if _cache.has("glaive_flames"):
		return _cache["glaive_flames"]
	var b := K.Bag.new()
	b.use(["chest"])
	var ax := _glaive_axis()
	var d: Vector3 = ax[0]
	var side: Vector3 = ax[1]
	var top := GL_TOP + d * 0.012
	var seed := 120.0
	for k in 7:
		var t := lerpf(0.12, 0.86, k / 6.0)
		var we := 0.02 + 0.085 * sin(PI * clampf(t / 0.9, 0.0, 1.0) * 0.85) * (1.0 - smoothstep(0.65, 1.0, t))
		var root := top + d * (GL_BLADE * t) - side * (0.035 * t * t + we * 0.85)
		var out := (-side * 0.8 + d * 0.5).normalized()
		var L := 0.07 + 0.03 * sin(k * 1.7)
		FH.tongue(b, [root, root + out * L * 0.4, root + out * L * 0.7 + Vector3.UP * L * 0.2, root + out * L * 0.8 + Vector3.UP * L * 0.45],
				L * 0.3, seed, 0.6, 0.6)
		seed += 1.0
	for t: float in [0.3, 0.58]:
		var root := top + d * (GL_BLADE * t) + side * 0.04
		var out := (side * 0.7 + d * 0.6).normalized()
		FH.tongue(b, [root, root + out * 0.025, root + out * 0.04 + Vector3.UP * 0.015, root + out * 0.045 + Vector3.UP * 0.035], 0.016, seed, 0.6, 0.7)
		seed += 1.0
	_cache["glaive_flames"] = FH.flame_commit(b, true)
	return _cache["glaive_flames"]


# ---------------- wings: huge, torn, veined with rainbow fire ----------------

const WING_ROOT := Vector3(0.11, 1.7, -0.19)
# demon_wings.gd's bones, made bigger (the root stays a man's shoulder; the span and the fingers grow)
const W_S := Vector3(0.0, 0.0, 0.0)
const W_E := Vector3(0.45, 0.4, -0.09)
const W_W := Vector3(0.98, 0.66, -0.04)
const W_FINGERS := [
	[Vector3(0.45, 0.2, 0.0), Vector3(0.92, 0.26, -0.05)],
	[Vector3(0.49, -0.12, -0.01), Vector3(0.95, -0.38, -0.08)],
	[Vector3(0.35, -0.46, -0.01), Vector3(0.66, -0.94, -0.08)],
	[Vector3(0.11, -0.62, -0.01), Vector3(0.17, -1.24, -0.07)],
]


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
		mi.mesh = _wing_mesh(side)
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
		# the bat's fold: once WingMotion has jointed the wing, its fingers get bones of their own and close on the run
		var fold := WingFold.new()
		fold.name = "Fold"
		fold.side = side
		wing.add_child(fold)
	return n


# The wing: thick dark bones, knuckled, spurs along the leading edge, a hooked spur at the elbow and the wrist's thumb
# claw. Surface 0 the membranes (UV: x along the fingers, y = panel + across; COLOR.r how far from a bone), surface 1 the
# bones (UV.y along each, COLOR.g 1 a claw or spur). CUSTOM0 the rest position.
static func _wing_mesh(side: float) -> ArrayMesh:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var m := Vector3(side, 1.0, 1.0)
	var W := W_W
	var E := W_E
	var S := W_S
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arm := DemonWings._curve([W, E, S], 10)
	var fingers := []
	for f in W_FINGERS:
		fingers.append(DemonWings._curve([W, W + f[0], W + f[1]], 10))
	var ribs: Array = fingers + [arm]
	for i in ribs.size() - 1:
		var inner := i == ribs.size() - 2
		_panel(skin, ribs[i], ribs[i + 1], -0.55 if inner else 0.24, float(i), m, side)
	skin.generate_normals()
	var out := skin.commit()
	var bone := SurfaceTool.new()
	bone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var root_pts := DemonWings._curve([Vector3(-0.1, -0.04, 0.07), Vector3(-0.02, 0.0, 0.0), E * 0.42], 6)
	_rib(bone, root_pts, [0.085, 0.078, 0.07, 0.064, 0.06, 0.057, 0.055], m, side, 12, 0.0)
	var upper := DemonWings._curve([E * 0.38, E * 0.75, E], 6)
	_rib(bone, upper, _taper(upper.size(), 0.055, 0.044, 0.0), m, side, 10, 0.0)
	var fore := DemonWings._curve([E, E.lerp(W, 0.5) + Vector3(0, 0.025, 0.01), W], 8)
	_rib(bone, fore, _taper(fore.size(), 0.044, 0.034, 0.008), m, side, 10, 0.0)
	for f in fingers:
		_rib(bone, f, _taper(f.size(), 0.028, 0.01, 0.006), m, side, 8, 0.0)
	_rib(bone, DemonWings._curve([E - Vector3(0.025, 0.0, 0.0), E + Vector3(0.03, 0.02, 0.0)], 3), [0.045, 0.06, 0.046], m, side, 10, 0.0)
	_rib(bone, DemonWings._curve([W - Vector3(0.03, 0.0, 0.0), W + Vector3(0.03, 0.0, 0.0)], 3), [0.038, 0.052, 0.038], m, side, 10, 0.0)
	# the thumb claw at the wrist, hooked up and forward (the picture's horn at the top of each wing)
	_rib(bone, DemonWings._curve([W + Vector3(0.0, 0.03, 0.02), W + Vector3(0.03, 0.15, 0.06), W + Vector3(0.1, 0.23, 0.02)], 6),
			[0.036, 0.031, 0.024, 0.016, 0.008, 0.0], m, side, 8, 1.0)
	# a hooked spur off the elbow, back and up
	_rib(bone, DemonWings._curve([E + Vector3(-0.01, 0.02, -0.01), E + Vector3(-0.04, 0.12, -0.04), E + Vector3(-0.02, 0.2, -0.03)], 5),
			[0.03, 0.024, 0.016, 0.009, 0.0], m, side, 8, 1.0)
	# claws on the finger tips
	for f in W_FINGERS:
		var tip: Vector3 = W + f[1]
		var dir: Vector3 = (f[1] - f[0]).normalized()
		_rib(bone, DemonWings._curve([tip - dir * 0.01, tip + dir * 0.05 + Vector3(0, -0.01, -0.01), tip + dir * 0.08 + Vector3(0, -0.04, -0.02)], 4),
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
	WingMotion.tag(final, WingMotion.membrane(S, E, W, W_FINGERS))
	_cache[key] = final
	return final


# ---- the bat's fold (wing_motion.gd folds a membrane only at the elbow and wrist: its fingers are one rigid hand, so
# on the run the tucked wing stayed a broad fan and the inner panel was dragged over the forearm into a flat slab).
# Once WingMotion has made its "WingBones" skeleton, WingFold gives each finger a bone of its own (and a twin for the
# hand's far half), moves the hand's share of every point onto the fingers it lies between, and FoldMod closes the
# fingers back along the forearm, one beside the next, as the wing tucks (on the run, sprinting, crouched); the whole
# wing also draws in a little toward the shoulder. Standing, gliding and flying it is untouched.

class WingFold extends Node:
	var side := 1.0

	func _process(_d: float) -> void:
		var wing := get_parent()
		var sk := wing.get_node_or_null("WingBones") as Skeleton3D if wing else null
		if sk == null:
			return
		set_process(false)
		rig(sk, side)

	# The finger bones, the skin and the re-weighted mesh (once a wing; the mesh cached per side).
	static func rig(sk: Skeleton3D, side: float) -> void:
		if sk.find_bone("finger0") >= 0:
			return
		var mi: MeshInstance3D = null
		for c in sk.get_children():
			if c is MeshInstance3D:
				mi = c
		var hand := sk.find_bone("hand")
		var hand_t := sk.find_bone("hand_t")
		if mi == null or hand < 0 or hand_t < 0 or not (mi.mesh is ArrayMesh):
			return
		var ht := sk.get_bone_rest(hand_t).origin
		var f0 := sk.get_bone_count()
		for i in 4:
			var b := sk.add_bone("finger%d" % i)
			sk.set_bone_parent(b, hand)
			sk.set_bone_rest(b, Transform3D.IDENTITY)
		for i in 4:
			var b := sk.add_bone("finger%d_t" % i)
			sk.set_bone_parent(b, f0 + i)
			sk.set_bone_rest(b, Transform3D(Basis(), ht))
		var sag := sk.add_bone("wing_sag")
		sk.set_bone_parent(sag, 0)
		sk.set_bone_rest(sag, Transform3D(Basis(), sk.get_bone_rest(sk.find_bone("fore")).origin))
		for i in 9:
			sk.reset_bone_pose(f0 + i)
		var skin := Skin.new()
		for b in sk.get_bone_count():
			skin.add_bind(b, Transform3D(Basis(), -sk.get_bone_global_rest(b).origin))
		mi.mesh = _fold_mesh(mi.mesh as ArrayMesh, side, hand, hand_t, f0)
		mi.skin = skin
		var mod := FoldMod.new()
		mod.name = "Fold"
		mod.side = side
		mod.f0 = f0
		for fg in W_FINGERS:
			mod.tip_ang.append(atan2((fg[1] as Vector3).y, (fg[1] as Vector3).x))
		sk.add_child(mod)

	static var _meshes := {}

	# The finger a point (right wing, from the wrist) lies on: {finger index: share}, and how much of the hand's hold
	# goes to the fingers at all (none on the forearm side and over the thumb, none right at the wrist).
	static func _fan(p: Vector3) -> Array:
		var r := Vector2(p.x, p.y).length()
		var a := atan2(p.y, p.x)
		var ang := []
		for fg in W_FINGERS:
			var m: Vector3 = fg[0]
			var t: Vector3 = fg[1]
			var k := clampf((r - Vector2(m.x, m.y).length()) / maxf(Vector2(t.x, t.y).length() - Vector2(m.x, m.y).length(), 0.01), 0.0, 1.0)
			ang.append(lerpf(atan2(m.y, m.x), atan2(t.y, t.x), k))
		var fa := atan2(-W_W.y + W_E.y, -W_W.x + W_E.x)      # the forearm's line, back from the wrist
		var take := smoothstep(0.03, 0.14, r) * smoothstep(float(ang[0]) + 0.3, float(ang[0]) + 0.08, a)
		# (over the forearm's line, toward the elbow spur and the leading edge: the hand keeps it)
		take *= smoothstep(fa - 0.12, fa + 0.04, a)
		var w := {}
		if a >= float(ang[0]):
			w[0] = 1.0
		elif a <= float(ang[3]):
			# the inner panel goes with the last finger all the way to the forearm (on the hand it was swung out from
			# under the forearm by the wrist's turn: the slab)
			w[3] = 1.0
		else:
			for i in 3:
				if a >= float(ang[i + 1]):
					var s := (float(ang[i]) - a) / maxf(float(ang[i]) - float(ang[i + 1]), 1e-4)
					w[i] = 1.0 - s
					w[i + 1] = s
					break
		return [w, take]

	static func _fold_mesh(src: ArrayMesh, side: float, hand: int, hand_t: int, f0: int) -> ArrayMesh:
		var key := "%d|%d" % [src.get_instance_id(), int(side)]
		if _meshes.has(key):
			return _meshes[key]
		var out := ArrayMesh.new()
		for s in src.get_surface_count():
			var arr := src.surface_get_arrays(s)
			var fmt := src.surface_get_format(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var wts: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var nb := bones.size() / maxi(verts.size(), 1)
			var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			for i in verts.size():
				var fan := _fan(Vector3(verts[i].x * side, verts[i].y, verts[i].z) - W_W)
				var on: Dictionary = fan[0]
				var take: float = fan[1]
				var w := {}
				for k in nb:
					var b := bones[i * nb + k]
					var x := wts[i * nb + k]
					if x <= 0.0:
						continue
					if (b == hand or b == hand_t) and take > 0.0:
						var base := f0 if b == hand else f0 + 4
						w[b] = w.get(b, 0.0) + x * (1.0 - take)
						for fi in on:
							w[base + int(fi)] = w.get(base + int(fi), 0.0) + x * take * float(on[fi])
					else:
						w[b] = w.get(b, 0.0) + x
				# the inner panel's sag (the skin billowing down toward his hip) goes partly onto its own bone at the
				# elbow, which draws it in as he tucks
				if s == 0 and uvs.size() == verts.size() and uvs[i].y >= 3.0:
					var sg := clampf(sin(PI * (uvs[i].y - 3.0)) * pow(uvs[i].x, 1.2) * 1.4, 0.0, 1.0)
					if sg > 0.0:
						for kk in w.keys():
							w[kk] = float(w[kk]) * (1.0 - sg)
						w[f0 + 8] = w.get(f0 + 8, 0.0) + sg
				var ks := w.keys()
				ks.sort_custom(func(a, c): return w[a] > w[c])
				var tot := 0.0
				for k in mini(nb, ks.size()):
					tot += float(w[ks[k]])
				for k in nb:
					if k < ks.size() and tot > 0.0:
						bones[i * nb + k] = int(ks[k])
						wts[i * nb + k] = float(w[ks[k]]) / tot
					else:
						bones[i * nb + k] = 0
						wts[i * nb + k] = 0.0
			arr[Mesh.ARRAY_BONES] = bones
			arr[Mesh.ARRAY_WEIGHTS] = wts
			var flags := 0
			for c in 4:
				if arr[Mesh.ARRAY_CUSTOM0 + c] != null:
					var shift: int = Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS
					flags |= ((fmt >> shift) & Mesh.ARRAY_FORMAT_CUSTOM_MASK) << shift
			out.add_surface_from_arrays(src.surface_get_primitive_type(s), arr, [], {}, flags)
			out.surface_set_material(s, src.surface_get_material(s))
		_meshes[key] = out
		return out


class FoldMod extends SkeletonModifier3D:
	var side := 1.0
	var f0 := 6
	var tip_ang := []        # each finger's direction from the wrist (rest, right wing), radians

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		if sk == null or sk.get_bone_count() < f0 + 9:
			return
		var wing := sk.get_parent() as Node3D
		if wing == null:
			return
		# how far tucked: the elbow folded and the wing swept back (the run, sprint and crouch poses; never in flight)
		var qf := sk.get_bone_pose_rotation(2)
		var elbow := 2.0 * atan2(qf.z * side, qf.w)
		var v := wing.basis * Vector3(side, 0.0, 0.0)
		var sweep := atan2(-v.z, absf(v.x))
		var k := smoothstep(0.2, 0.46, elbow) * smoothstep(0.5, 0.7, sweep)
		var qh := sk.get_bone_pose_rotation(4)
		var hw := 2.0 * atan2(qh.z * side, qh.w)
		var qt := sk.get_bone_pose_rotation(5)
		for i in 4:
			# each finger to just under the forearm's line (fore frame), the first nearest, the fan's order kept
			var want := deg_to_rad(-131.0 - 5.0 * i)
			var turn := k * (want - (float(tip_ang[i]) + hw))
			sk.set_bone_pose_rotation(f0 + i, Quaternion(Vector3.BACK, turn * side))
			sk.set_bone_pose_rotation(f0 + 4 + i, Quaternion.IDENTITY.slerp(qt, 1.0 - 0.8 * k))
			# (the fingers drawn in to about the forearm's length, so the folded hand lies along it)
			sk.set_bone_pose_scale(f0 + i, Vector3.ONE * (1.0 - 0.45 * k))
		sk.set_bone_pose_scale(0, Vector3.ONE * (1.0 - 0.18 * k))
		sk.set_bone_pose_scale(f0 + 8, Vector3.ONE * (1.0 - 0.8 * k))


static func _taper(n: int, r0: float, r1: float, knuckle: float) -> Array:
	var out := []
	for i in n:
		var t := float(i) / maxf(n - 1, 1)
		out.append(lerpf(r0, r1, t) + knuckle * exp(-pow((t - 0.5) * 6.0, 2.0)))
	return out


# demon_wings.gd's panel (UV as there), finer, billowed.
static func _panel(st: SurfaceTool, a: Array, b: Array, sag: float, panel: float, m: Vector3, side: float) -> void:
	var rows := 13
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
			p.z -= 0.06 * bow * sin(PI * minf(u * 1.15, 1.0)) * (pa.distance_to(pb) / 0.6)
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
static func _rib(st: SurfaceTool, pts: Array, radii: Array, m: Vector3, _side: float, sides: int, claw: float) -> void:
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


static func wing_materials() -> Array:
	if not _cache.has("wing_mats"):
		var params := {}
		for k in PALETTE:
			params[k + "_col"] = Color(PALETTE[k])
		var code := "shader_type spatial;\nrender_mode diffuse_burley, cull_disabled;\n" + FH.rainbow_code() + WING_SHADER
		var a := K.material("prismatic_fiend_wing", code, params.merged({"ribs": false}))
		var b := K.material("prismatic_fiend_wing", code, params.merged({"ribs": true}))
		_cache["wing_mats"] = [a, b]
	return _cache["wing_mats"]


# The wings. The membrane: dark violet-black leather, veins of rainbow fire branching out along the fingers from the
# bones (warm at the root, through yellow and green to blue and violet at the edge, pulsing outward), a glow round them
# lighting the skin, the light shining through it; torn: holes through it and a ragged trailing edge, every tear's edge
# burning. The bones: his dark skin, ridged; claws and spurs black and polished.
const WING_SHADER := """
uniform vec3 skin_col; uniform vec3 skin_dark_col; uniform vec3 skin_hi_col; uniform vec3 claw_col; uniform vec3 horn_col;
uniform vec3 horn_hi_col; uniform vec3 rune_col;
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
	vec3 c;
	vec3 emit = vec3(0.0);
	float rough = 0.55;
	if (ribs) {
		if (clawv > 0.5) {
			c = mix(horn_col, claw_col, pv.y) * (0.85 + 0.25 * n3(rp * 300.0));
			rough = 0.2;
		} else {
			// his skin over the bones, ridged round them, the rainbow's warm end smouldering in the creases
			float ridge = 0.5 + 0.5 * sin(pv.y * 60.0 + 3.0 * n3(rp * 20.0));
			c = mix(skin_dark_col, skin_col, 0.4 + 0.5 * ridge) * (0.85 + 0.25 * n3(rp * 80.0));
			c = mix(c, skin_hi_col, 0.15 * smoothstep(0.7, 1.0, ridge));
			float crease = smoothstep(0.12, 0.0, ridge) * smoothstep(0.55, 0.75, n3(rp * 14.0));
			emit = lin(rb(0.05 + 0.1 * n3(rp * 6.0) - TIME * 0.05)) * crease * 0.9;
			rough = 0.5;
		}
	} else {
		float across = fract(pv.y);
		float panel = floor(pv.y);
		float t = TIME;
		float jag = n2(vec2(across * 60.0 + panel * 9.0, pv.x * 30.0));
		// the trailing edge: scalloped between the fingertips like a bat's (deepest mid-panel), torn in short
		// nicks and the odd notch
		float k = across * 7.0 + panel * 2.3 + 0.6 * n2(vec2(across * 3.0 + panel, 1.0));
		float tooth = pow(1.0 - abs(fract(k) - 0.5) * 2.0, 2.0);
		float notch = smoothstep(0.7, 0.85, n2(vec2(across * 4.0 + panel * 3.1, 7.0)));
		float edge = 0.985 - 0.2 * pow(thin, 0.8) - 0.035 * tooth - 0.07 * notch - 0.02 * n2(vec2(across * 31.0, panel)) - 0.012 * (jag - 0.5);
		float d = edge - pv.x;
		// a handful of ragged holes, round-ish, away from the bones and the wrist
		float hn = n2(vec2(pv.x * 5.0 + panel * 5.3, across * 3.5 + panel * 1.7)) * 0.78 + 0.16 * n2(vec2(pv.x * 22.0, across * 16.0 + panel)) + 0.06 * jag;
		float hmask = smoothstep(0.3, 0.45, pv.x) * smoothstep(0.35, 0.6, thin) * smoothstep(0.05, 0.15, d);
		float hole = (hn - 0.74) - (1.0 - hmask);
		float tear = min(d, -hole * 0.6);
		if (tear < 0.0) { discard; }
		// the membrane burning: flame noise (domain-warped, on the integer hash) flowing outward from the bones,
		// the whole panel alight, dying to dark char at the torn edges
		vec2 fp = vec2(pv.x * 7.0 - t * 0.9, across * 9.0 + panel * 3.7);
		float wv = n2(fp * 0.6 + vec2(t * 0.2, 0.0));
		fp += vec2(wv * 1.2, (wv - 0.5) * 1.5);
		float fl = n2(fp) * 0.55 + n2(fp * 2.3 + vec2(-t * 1.3, 0.0)) * 0.3 + n2(fp * 5.1 + vec2(-t * 2.2, 0.0)) * 0.15;
		float env = smoothstep(0.0, 0.12, tear) * smoothstep(-0.05, 0.08, pv.x);
		float fire_a = env * (0.22 + 0.78 * smoothstep(0.28, 0.78, fl));
		float core = env * smoothstep(0.62, 0.9, fl) * (1.0 - smoothstep(0.0, 0.35, thin));
		// the whole spectrum across every panel, in bands: 0 at a bone, 1 at the torn edge (how far across from the
		// bone, against how far there is still to go to the edge), the flame noise licking the bands outward
		float db = max(thin - 0.1, 0.0);
		float de = max(d, 0.0) * 1.6;
		float fd = clamp(pow(db / (db + de + 0.001), 1.45) * 1.05 + 0.24 * (fl - 0.5) + 0.03 * sin(t * 0.4 + panel), 0.0, 1.0);
		vec3 fire = spectrum(fd);
		vec3 hot = mix(fire, vec3(1.0, 0.95, 0.82), 0.3);
		float mott = n2(vec2(pv.x * 18.0, across * 14.0 + panel * 7.0));
		c = mix(skin_dark_col * 0.55, skin_dark_col, mott);
		c = mix(c, fire * 0.35, fire_a * 0.6);
		emit = lin(mix(fire, hot, core * 0.4)) * (fire_a * 0.95 + core * 0.5);
		// every tear and the trailing edge: a thin burning rim, charred just inside it
		float rim = 1.0 - smoothstep(0.0, 0.006 + 0.008 * jag, tear);
		float charb = 1.0 - smoothstep(0.0, 0.05, tear);
		c = mix(c, vec3(0.02, 0.015, 0.02), charb * 0.85);
		vec3 ember = mix(rune_col, vec3(1.0, 0.8, 0.42), jag);
		emit = emit * (1.0 - charb * 0.85) + lin(ember) * rim * (1.3 + 0.9 * n2(vec2(across * 40.0 - t * 2.0, pv.x * 20.0)));
		BACKLIGHT = lin(fire) * thin * 0.06 * fire_a;
		rough = 0.85;
	}
	if (!FRONT_FACING) { c *= 0.8; }
	ALBEDO = lin(c);
	EMISSION = emit;
	ROUGHNESS = rough;
	SPECULAR = ribs ? 0.4 : 0.1;
}
"""
