# The Earth Elemental (demon; the Four Seasons vs the four Elementals, Dec 8 night: Ted's pick). An ORIGINAL design
# (the SDXL pictures in tools/previews/concepts/beasts/elem_earth_* were mood only), and deliberately NOT the Magma
# Golem (no lava, no basalt slabs, not a heavy brute): a lean, rooted, overgrown forest-and-stone demon.
#   - a build of his own (mixable since Dec 17: Characters.TALL_FIGURE "man", so his head, upper and lower go with any man's; tried on the plain men's body), shaped on the tall
#     men's figure (tall_figure_m.gd, M: its torso, arms, legs and joins, so every joint bends as theirs do) and made
#     lean and gnarled by bulk(): a pinched, twisted waist, wiry arms and legs, knobbly knees and elbows, roots
#     flaring at the ankles and wrists; all of it dark bark (the shader's plates and fissures run along each limb),
#     moss in the hollows and on what faces up, pale and orange lichen;
#   - roots over the bark (laid along the figure's own surfaces, skinned as the skin under them): a twisted trunk of
#     roots round his waist, a root down his breastbone, roots up his back, spiralling down his arms and legs;
#   - a few jutting stone shards (grey granite, lichen-crusted): a cluster on his right shoulder, two on his right
#     forearm, two low on his back, one on his left thigh; each rides the bone it grows from;
#   - whimsy: a mossy cushion on his left shoulder with a fairy ring of little mushrooms on it, a sapling sprouting
#     from his left forearm, moss on his right knee; in the crown a mushroom, bracket fungi and a beetle;
#   - root hands (three long knobbly root fingers and a thumb, thorn claws) and root feet (three root toes splayed and
#     dug in, rootlets down into the ground at the sides and the heel);
#   - wings: demon_wings.gd's skeleton of a wing (the rig folds and flaps it) with materials of their own: barked bones,
#     a leathery leaf-skin membrane veined like a leaf, mossy toward the bones;
#   - his head, neck, crown and the one shader: elemental_earth_head.gd.
# Model space at rest (tall_kit.gd), skinned by the Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const EH = preload("res://scripts/tall/elemental_earth_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

const MOUTH_ROLES := ["demon"]
const NAME := "ElementalEarth"
const LABEL := "Earth Elemental"
const ROLE := "demon"
const CROWN := "antlers_earth"
const CROWN_LABEL := "Mossy Antlers"
const PALETTE := EH.PALETTE

const WING_ROOT := Vector3(0.12, 1.72, -0.15)
const WING_SCALE := 0.86

static var _cache := {}
static var _zct := PackedFloat32Array()


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, role: String, _skin_hex: String) -> void:
	var m := EH.material()
	match slot:
		"head":
			var hm := m
			var mouth := role in MOUTH_ROLES
			if mouth:
				# (his own copy: the mouth's sap-glow brightens with his jaw alone)
				hm = EH.own(m)
				MouthRig.mouth_material(sk, hm)
			EH.add(sk, hm, mouth)
		"upper":
			K.put(sk, "Earth_Upper", _upper_mesh(), m)
		"lower":
			K.put(sk, "Earth_Lower", _lower_mesh(), m)


static func hull() -> PackedVector3Array:
	return EH.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return EH.crown(hull_pts, EH.material())


# Demon wings with a forest's materials: demon_wings.gd's mesh (tagged for wing_motion), our own shaders.
static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mats := _wing_materials()
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = _taut(side)
		mi.scale = Vector3.ONE * WING_SCALE
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
	return n


# demon_wings.gd's wing with its membrane drawn taut: each point of a panel pulled most of the way back onto the
# straight line between its two ribs, leaving a shallow belly and a shallow scalloped trailing edge (its inner panel
# hung down in a sack below the lower fingers). The bones and the joints' tags are as they come.
static func _taut(side: float) -> ArrayMesh:
	var key := "taut_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var src: ArrayMesh = DemonWings.mesh(side)
	var a := src.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var panels := 0.0
	var ends := {}
	for i in v.size():
		var pv := floorf(uv[i].y)
		panels = maxf(panels, pv)
		var fv := uv[i].y - pv
		var k := "%d_%d" % [int(pv), roundi(uv[i].x * 9.0)]
		if fv < 0.001:
			ends[k + "a"] = v[i]
		elif fv > 0.998:
			ends[k + "b"] = v[i]
	for i in v.size():
		var pv := floorf(uv[i].y)
		var fv := uv[i].y - pv
		var k := "%d_%d" % [int(pv), roundi(uv[i].x * 9.0)]
		if ends.has(k + "a") and ends.has(k + "b"):
			var straight: Vector3 = (ends[k + "a"] as Vector3).lerp(ends[k + "b"], fv)
			var keep := 0.22 if pv >= panels else 0.32
			v[i] = straight + (v[i] - straight) * keep
	# normals again, from the new shape (each turned the way it was)
	var acc := {}
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var tri := idx.size() if idx.size() > 0 else v.size()
	for t in range(0, tri, 3):
		var i0 := idx[t] if idx.size() > 0 else t
		var i1 := idx[t + 1] if idx.size() > 0 else t + 1
		var i2 := idx[t + 2] if idx.size() > 0 else t + 2
		var fn := (v[i1] - v[i0]).cross(v[i2] - v[i0])
		if fn.dot(nr[i0] + nr[i1] + nr[i2]) < 0.0:
			fn = -fn
		for ii in [i0, i1, i2]:
			var pk := v[ii].snapped(Vector3.ONE * 1e-5)
			acc[pk] = (acc.get(pk, Vector3.ZERO) as Vector3) + fn
	for i in v.size():
		var s: Vector3 = acc.get(v[i].snapped(Vector3.ONE * 1e-5), nr[i])
		var nn := s.normalized()
		nr[i] = nn if nn.dot(nr[i]) >= 0.0 else -nn
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nr
	a[Mesh.ARRAY_TANGENT] = null
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	for s in range(1, src.get_surface_count()):
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(s))
	for m in src.get_meta_list():
		out.set_meta(m, src.get_meta(m))
	_cache[key] = out
	return out


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _tab(t: Array, x: float, col: int) -> float:
	if x <= float(t[0][0]):
		return t[0][col]
	for i in t.size() - 1:
		var x1: float = t[i + 1][0]
		if x <= x1:
			var x0: float = t[i][0]
			var f := (x - x0) / (x1 - x0)
			f = f * f * (3.0 - 2.0 * f)
			return lerpf(t[i][col], t[i + 1][col], f)
	return t[t.size() - 1][col]


# A weight rule that gives every vertex the skin's weights at one point (a shard, a mushroom: rigid on what it grows
# from, never sheared by a joint).
static func _fixed(p: Vector3) -> Callable:
	var w := M.body_weights(p)
	return func(_q: Vector3) -> Dictionary: return w


# The bag's mesh with its first `count` points (all if -1) moved through bulk (his build), skinned as they were
# where the figure put them; normals from the moved shape, rest normals in CUSTOM1.
static func _bulked(b, count := -1) -> ArrayMesh:
	var n: int = b.v.size() if count < 0 else count
	var m0: ArrayMesh = b.commit()
	for i in n:
		b.v[i] = bulk(b.v[i])
	var a0 := m0.surface_get_arrays(0)
	var a1 := (b.commit() as ArrayMesh).surface_get_arrays(0)
	a1[Mesh.ARRAY_BONES] = a0[Mesh.ARRAY_BONES]
	a1[Mesh.ARRAY_WEIGHTS] = a0[Mesh.ARRAY_WEIGHTS]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a1, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return EH.finish(out)


# A root over the figure: control points from surf(t, d) (a point d off the skin at t 0..1), lying on the skin with
# its middle a little proud, its ends sunk in; radius r, a knot or two. Skinned by the bag's current rule.
static func _root(b, surf: Callable, r: float, n := 22, sides := 6, tone := 0.5, ctrl := 7) -> void:
	var pts := []
	for i in ctrl:
		var t := float(i) / (ctrl - 1)
		var sink := 1.0 - pow(sin(PI * t), 0.35)
		pts.append(surf.call(t, r * (0.3 - 1.3 * sink)))
	var kn := r * 31.7
	EH.branch(b, pts, n, sides, func(t: float) -> float:
		return r * (0.55 + 0.45 * pow(sin(PI * t), 0.5)) * (1.0 + 0.18 * g(fposmod(t * 2.7 + kn, 1.0) - 0.5, 0.06)), EH.P_ROOT, tone, false)


# A moss cushion over a patch of surface: surf(u, v, d) (u, v 0..1 across the patch), domed H high in the middle, its
# ragged edge sunk under the skin.
static func _pad(b, surf: Callable, nu: int, nv: int, H: float, seed: float, tone := 0.5) -> void:
	var rows := []
	for i in nu + 1:
		var u := float(i) / nu
		var row := []
		for j in nv + 1:
			var v := float(j) / nv
			var du := 2.0 * u - 1.0
			var dv := 2.0 * v - 1.0
			var ang := atan2(dv, du)
			var edge := 0.78 + 0.22 * EH.vn(Vector3(cos(ang) * 2.2 + seed, sin(ang) * 2.2, seed * 0.7))
			var rr := sqrt(du * du + dv * dv) / edge
			var dome := pow(maxf(1.0 - rr * rr, 0.0), 0.55)
			var lump := 0.8 + 0.4 * EH.vn(Vector3(u * 6.0 + seed, v * 6.0, seed))
			row.append(surf.call(u, v, H * dome * lump - 0.006 * (1.0 - dome)))
		rows.append(row)
	b.group()
	b.paint(Color(0.5, 0.5, 0.5, tone), EH.P_MOSS)
	var c: Vector3 = surf.call(0.5, 0.5, -0.05)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c)


# ---------------- his build: the men's figure made lean and gnarled ----------------
# (the body, roots and moss are built on M's surfaces, then every point is moved through bulk(); the weights stay those
# of the figure's own points, so he bends exactly as it does)
const ARM_F := [[0.13, 1.0], [0.22, 1.05], [0.3, 1.16], [0.38, 1.12], [0.46, 1.14], [0.55, 1.04], [0.63, 0.97], [0.7, 1.24],
		[0.78, 1.2], [0.87, 1.0], [0.94, 0.93], [0.99, 1.0], [1.2, 1.04]]
# down the leg: [y, out, in, front, back]
const LEG_F := [[0.0, 1.0, 1.0, 1.0, 1.0], [0.1, 1.08, 1.04, 1.06, 1.06], [0.19, 0.93, 0.9, 0.93, 0.92], [0.3, 1.05, 1.0, 1.0, 1.12],
		[0.42, 1.18, 1.08, 1.06, 1.3], [0.52, 1.07, 1.0, 1.02, 1.1], [0.62, 1.05, 0.98, 1.07, 0.96], [0.72, 1.03, 1.0, 1.04, 0.98],
		[0.86, 1.18, 1.07, 1.15, 1.14], [1.0, 1.18, 1.05, 1.12, 1.15], [1.2, 1.06, 1.0, 1.04, 1.04]]


static func _zc(y: float) -> float:
	if _zct.is_empty():
		_zct.resize(121)
		for i in 121:
			var yy := clampf(0.9 + 0.01 * i, M.CROTCH_Y + 0.005, M.TOP_Y - 0.005)
			_zct[i] = 0.5 * (M.torso_point(yy, PI * 0.5).z + M.torso_point(yy, -PI * 0.5).z)
	var f := clampf((y - 0.9) / 0.01, 0.0, 119.999)
	var i := int(f)
	var zc := lerpf(_zct[i], _zct[i + 1], f - i)
	return lerpf(zc, M.neck_zc(clampf(y, 1.84, 2.04)), smoothstep(1.86, 1.95, y))


# gnarls: slow lumps in the wood, the same for anything at that place (so roots and moss stay on the skin)
static func _lump(p: Vector3) -> float:
	return 1.0 + 0.075 * (EH.vn(p * 9.0 + Vector3(3.0, 1.0, 7.0)) - 0.5) + 0.04 * (EH.vn(p * 23.0) - 0.5)


static func _torso_f(p: Vector3) -> Vector3:
	var y := p.y
	var zc := _zc(y)
	var dz := p.z - zc
	var keep := smoothstep(1.84, 1.93, y)
	# a trunk: a deep, broad chest and ribcage, the waist only a little in, solid hips
	var sx := 1.0 + 0.15 * g(y - 1.6, 0.15) + 0.05 * g(y - 1.12, 0.08) - 0.03 * g(y - 1.36, 0.07)
	var sz := (1.0 + 0.13 * g(y - 1.62, 0.12) + 0.04 * g(y - 1.18, 0.1) - 0.03 * g(y - 1.37, 0.08)) if dz > 0.0 else (1.0 + 0.04 * g(y - 1.6, 0.15))
	var l := lerpf(_lump(p), 1.0, keep)
	sx = lerpf(sx, 1.0, keep) * l
	sz = lerpf(sz, 1.0, keep) * l
	return Vector3(p.x * sx, y, zc + dz * sz)


static func _arm_f(p: Vector3, side: float) -> Vector3:
	var ax := absf(p.x)
	var c := M.arm_center(side, clampf(ax, M.ARM_X0, 1.12))
	var d := p - c
	d.x = 0.0
	var f := _tab(ARM_F, ax, 1) * _lump(p)
	if d.y < 0.0:
		f = lerpf(1.0 + (f - 1.0) * 0.3, f, smoothstep(0.3, 0.48, ax))
	var q := c + d * f
	q.x = p.x
	return q


static func _leg_f(p: Vector3) -> Vector3:
	var side := 1.0 if p.x >= 0.0 else -1.0
	var c := M.leg_center(side, clampf(p.y, M.LEG_BOT, M.LEG_TOP))
	var d := p - c
	var fx := _tab(LEG_F, p.y, 1) if d.x * side > 0.0 else lerpf(1.0, _tab(LEG_F, p.y, 2), smoothstep(0.0, 0.06, absf(p.x)))
	var fz := _tab(LEG_F, p.y, 3 if d.z > 0.0 else 4)
	var l := _lump(p)
	return Vector3(c.x + d.x * fx * l, p.y, c.z + d.z * fz * l)


# A point of the figure (rest, model space) moved to where it is on him.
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


# A point on the figure moved to him, and the outward normal there (from a second point further out).
static func _on(p0: Vector3, p1: Vector3) -> Array:
	var a := bulk(p0)
	var b := bulk(p1)
	return [a, (b - a).normalized()]


# ---------------- the upper body ----------------

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(EH.axis_col(Vector3.UP), EH.P_BARK)
	M.torso(b, 48, 0.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(EH.axis_col(Vector3.RIGHT, 0.45), EH.P_BARK)
		M.arm(b, side)
	b.use(M.rule())
	_torso_roots(b)
	for side: float in [-1.0, 1.0]:
		_arm_roots(b, side)
	_upper_moss(b)
	var n: int = b.v.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 6113
	for side: float in [-1.0, 1.0]:
		_hand(b, side)
	_shards_upper(b, rng)
	_mushroom_ring(b, rng)
	_sapling(b)
	_cache["upper"] = _bulked(b, n)
	return _cache["upper"]


# The roots on his trunk: a twisted bundle round the waist, one down his breastbone, two up the back.
static func _torso_roots(b) -> void:
	var to := func(y: float, a: float, d: float) -> Vector3: return M.torso_out(y, a, d, 0.0)
	# the waist: eleven roots wound round it, all turning the same way (a trunk's twist)
	for k in 11:
		var a0 := TAU * k / 11.0 + 0.21
		var y0 := 1.07 + 0.025 * sin(k * 2.3)
		var y1 := 1.56 + 0.03 * sin(k * 1.7 + 1.0)
		var r := 0.0125 + 0.003 * sin(k * 3.1)
		_root(b, func(t: float, d: float) -> Vector3: return to.call(lerpf(y0, y1, t), a0 + 0.62 * t, d), r, 22, 6, 0.4 + 0.04 * (k % 3))
	# the breastbone: a root down his middle (no ribs across: bark runs up and down him)
	_root(b, func(t: float, d: float) -> Vector3: return to.call(lerpf(1.83, 1.47, t), PI * 0.5, d), 0.0135, 20, 6, 0.55)
	# up his back either side of the spine, forking out over the shoulder blades (under where the wings grow)
	for side: float in [-1.0, 1.0]:
		_root(b, func(t: float, d: float) -> Vector3:
			var y := lerpf(1.12, 1.8, t)
			return to.call(y, -PI * 0.5 + side * (0.2 + 0.12 * sin(t * 5.0) + 0.25 * t * t), d), 0.0135, 24, 6, 0.45)
		_root(b, func(t: float, d: float) -> Vector3:
			var y := lerpf(1.48, 1.74, t)
			return to.call(y, -PI * 0.5 + side * (0.35 + 0.75 * t), d), 0.0095, 12, 6, 0.5)
	# over each shoulder: a root from the collarbone, over the top, down the back of the shoulder
	for side: float in [-1.0, 1.0]:
		_root(b, func(t: float, d: float) -> Vector3:
			var ph := lerpf(1.35, -1.5, t)
			return M.arm_point(side, 0.235 + 0.04 * sin(PI * t), ph, d), 0.0115, 18, 6, 0.5)


# Down each arm: roots spiralling from the shoulder to the wrist, kept off the inside of the elbow.
static func _arm_roots(b, side: float) -> void:
	var specs := [[0.0, 0.34, 0.97, 0.013], [-1.55, 0.36, 0.97, 0.012], [PI - 0.15, 0.56, 0.965, 0.0105], [-0.75, 0.66, 0.96, 0.009]]
	for sp in specs:
		var phe: float = sp[0]
		var x0: float = sp[1]
		var x1: float = sp[2]
		var r: float = sp[3]
		_root(b, func(t: float, d: float) -> Vector3:
			var x := lerpf(x0, x1, t)
			return M.arm_point(side, x, phe + 2.3 * (x - M.ELBOW_X) * side, d), r, 26, 6, 0.45)


# Moss: a cushion on his left shoulder (the mushrooms' ring), round the right shoulder's shards, on his left forearm,
# low on his belly and on the small of his back.
static func _upper_moss(b) -> void:
	_pad(b, func(u: float, v: float, d: float) -> Vector3: return M.arm_point(1.0, lerpf(0.17, 0.4, u), lerpf(-1.05, 0.75, v), d), 12, 12, 0.03, 1.3, 0.55)
	_pad(b, func(u: float, v: float, d: float) -> Vector3: return M.arm_point(-1.0, lerpf(0.2, 0.38, u), lerpf(-1.1, 0.3, v), d), 9, 9, 0.02, 4.1, 0.45)
	_pad(b, func(u: float, v: float, d: float) -> Vector3: return M.arm_point(1.0, lerpf(0.7, 0.86, u), lerpf(-0.8, 0.55, v), d), 8, 8, 0.016, 7.7, 0.5)
	_pad(b, func(u: float, v: float, d: float) -> Vector3: return M.torso_out(lerpf(1.05, 1.2, u), lerpf(0.1, 0.8, v), d, 0.0), 7, 8, 0.013, 2.6, 0.4)
	_pad(b, func(u: float, v: float, d: float) -> Vector3: return M.torso_out(lerpf(1.15, 1.32, u), lerpf(-1.1, -2.1, v), d, 0.0), 8, 10, 0.014, 5.2, 0.6)


# A root hand: a knotted palm, three long knobbly root fingers curling down and a thumb forward, thorn claws; small
# rootlets over its back from the wrist.
static func _hand(b, side: float) -> void:
	b.use(M.rule())
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var y0 := M.ARM_Y
	var rings := []
	for i in 9:
		var t := float(i) / 8.0
		var x := lerpf(0.955, 1.085, t)
		var hw := lerpf(0.034, 0.043, smoothstep(0.0, 0.5, t)) - 0.005 * smoothstep(0.85, 1.0, t)
		var hh := lerpf(0.03, 0.017, smoothstep(0.0, 0.75, t))
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			var up := sin(a)
			var kn := 0.004 * g(t - 0.85, 0.1) * maxf(up, 0.0) * (0.6 + 0.4 * absf(sin(cos(a) * 6.0)))
			ring.append(Vector3(x * side, y0 + up * (hh + kn) - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.group()
	b.paint(EH.axis_col(Vector3.RIGHT), EH.P_BARK)
	b.tube(rings, false)
	b.group()
	b.blob(Vector3(1.084 * side, y0 - 0.003, z0), 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.014, 0.016, 0.04))
	for f in 3:
		var z := z0 + lerpf(0.029, -0.029, f / 2.0)
		var len: float = [0.118, 0.13, 0.11][f]
		var x0 := 1.072
		var zs := z0 + (z - z0) * 1.35
		var pts := [Vector3(x0 * side, y0 - 0.001, z), Vector3((x0 + len * 0.38) * side, y0 - 0.004, lerpf(z, zs, 0.5)),
				Vector3((x0 + len * 0.72) * side, y0 - 0.016, zs), Vector3((x0 + len) * side, y0 - 0.038, zs)]
		_finger(b, pts, 0.0118, 0.046)
	var thumb := [Vector3(0.985 * side, y0 - 0.006, z0 + 0.03), Vector3(1.025 * side, y0 - 0.014, z0 + 0.058),
			Vector3(1.058 * side, y0 - 0.028, z0 + 0.072)]
	_finger(b, thumb, 0.0122, 0.036)
	# rootlets over the back of the hand
	for k in 3:
		var zk := z0 + lerpf(0.022, -0.022, k / 2.0)
		var pts := [Vector3(0.945 * side, y0 + 0.022, z0 + (zk - z0) * 0.3), Vector3(1.0 * side, y0 + 0.027, z0 + (zk - z0) * 0.8),
				Vector3(1.07 * side, y0 + 0.016, zk)]
		EH.branch(b, pts, 8, 5, func(t: float) -> float: return 0.0055 * (1.0 - 0.5 * t), EH.P_ROOT, 0.5)


# A knobbly root finger along pts, its thorn claw carried on from its end, hooking down.
static func _finger(b, pts: Array, r: float, claw_len: float) -> void:
	EH.branch(b, pts, 9, 7, func(t: float) -> float:
		return r * (1.0 - 0.3 * t) * (1.0 + 0.16 * g(t - 0.4, 0.07) + 0.12 * g(t - 0.74, 0.06)), EH.P_ROOT, 0.5, true)
	var path := K.spline(pts, 9)
	var last: Vector3 = path[path.size() - 1]
	var dir: Vector3 = (last - (path[path.size() - 2] as Vector3)).normalized()
	var cpts := [last - dir * r * 0.8, last + dir * claw_len * 0.5 + Vector3.DOWN * claw_len * 0.1,
			last + dir * claw_len * 0.85 + Vector3.DOWN * claw_len * 0.5]
	EH.branch(b, cpts, 6, 6, func(t: float) -> float: return r * 0.82 * pow(1.0 - t, 1.1) + 0.0005, EH.P_CLAW, 0.5, true)


# A granite boulder set into him, half sunk: a convex rock cut by a few planes (chipped facets, rounded a little by the
# smooth shading), `r` across (stretched along `along`), standing `th` of that proud of `at` along `out`. Stone shader:
# lichen and moss on it.
static func _boulder(b, at: Vector3, out: Vector3, along: Vector3, r: float, th: float, seed: int, stretch := 1.3) -> void:
	var n := out.normalized()
	var s1 := (along - n * along.dot(n)).normalized()
	var s2 := s1.cross(n).normalized()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var planes := []
	for k in 11:
		var pn := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		planes.append([pn, rng.randf_range(0.74, 0.92)])
	var c := at - n * r * th * 0.3
	b.group()
	b.paint(Color(0.5, 0.5, 0.51, 0.5), EH.P_STONE)
	b.blob(c, 8, 14, func(d: Vector3) -> Vector3:
		var rr := 1.1
		for pl in planes:
			var dp := d.dot(pl[0])
			if dp > 0.01:
				rr = minf(rr, float(pl[1]) / dp)
		rr *= 1.0 + 0.06 * (EH.vn(d * 3.0 + Vector3(seed % 7, 1.0, 2.0)) - 0.5)
		var yy := d.y * th * (0.85 if d.y > 0.0 else 1.1)
		return (s1 * d.x * stretch + s2 * d.z) * r * rr + n * yy * r * rr)


# Stone: big granite boulders set into his right shoulder (a pauldron of rock with two shards breaking out of it), his
# left breast and his right forearm; two shards low on his back. Each rigid on what it grows from (the skin's weights
# there).
static func _shards_upper(b, rng: RandomNumberGenerator) -> void:
	var stones := [[M.arm_point(-1.0, 0.285, -0.15, 0.0), M.arm_point(-1.0, 0.285, -0.15, 0.04), Vector3(-1, 0.2, 0), 0.1, 0.62, 31],
			[M.torso_out(1.66, PI * 0.5 - 0.5, 0.0, 0.0), M.torso_out(1.66, PI * 0.5 - 0.5, 0.04, 0.0), Vector3(1, 0.35, 0), 0.08, 0.55, 57],
			[M.arm_point(-1.0, 0.77, -0.35, 0.0), M.arm_point(-1.0, 0.77, -0.35, 0.04), Vector3(-1, 0, 0), 0.06, 0.55, 83]]
	for e in stones:
		var ob := _on(e[0], e[1])
		b.use(_fixed(e[0]))
		_boulder(b, ob[0], ob[1], e[2], e[3], e[4], e[5])
	var list := []    # [root on the figure, a point further out, length, radius, extra direction]
	var sh := -1.0
	for e in [[0.3, -0.05, 0.13, 0.026, Vector3(0.0, 0.9, -0.35)], [0.26, -0.55, 0.095, 0.021, Vector3(0.25, 0.7, -0.6)]]:
		list.append([M.arm_point(sh, e[0], e[1], 0.03), M.arm_point(sh, e[0], e[1], 0.07), e[2], e[3], e[4]])
	for e in [[1.3, -PI * 0.5 + 0.12, 0.065, 0.018, Vector3(0.1, 0.55, -0.3)], [1.4, -PI * 0.5 - 0.2, 0.05, 0.015, Vector3(-0.15, 0.6, -0.2)]]:
		list.append([M.torso_out(e[0], e[1], -0.005, 0.0), M.torso_out(e[0], e[1], 0.03, 0.0), e[2], e[3], e[4]])
	for e in list:
		var on := _on(e[0], e[1])
		var root: Vector3 = on[0]
		b.use(_fixed(e[0]))
		EH.shard(b, root, (on[1] as Vector3) + (e[4] as Vector3), e[2], e[3], rng, 5, Color(0.5, 0.5, 0.52, 0.5))


# A fairy ring of little mushrooms on the moss of his left shoulder.
static func _mushroom_ring(b, rng: RandomNumberGenerator) -> void:
	var cols := ["#b5532a", "#c4692f", "#a8441f", "#d08038", "#b85a2c", "#c97a3a", "#9e4a24"]
	var n := 7
	for k in n:
		var ang := TAU * k / n + 0.3
		var u := 0.5 + 0.3 * cos(ang)
		var v := 0.5 + 0.34 * sin(ang)
		var x := lerpf(0.17, 0.4, u)
		var ph := lerpf(-1.05, 0.75, v)
		var p0 := M.arm_point(1.0, x, ph, 0.012)
		var on := _on(p0, M.arm_point(1.0, x, ph, 0.05))
		var up: Vector3 = ((on[1] as Vector3) + Vector3(0, 0.8, 0)).normalized()
		var s := rng.randf_range(0.75, 1.2)
		b.use(_fixed(p0))
		var lean := Vector3(rng.randf_range(-0.2, 0.2), 0.0, rng.randf_range(-0.2, 0.2))
		EH.mushroom(b, on[0], up, 0.042 * s, 0.0058 * s, 0.019 * s, Color(cols[k % cols.size()]), lean)


# A sapling sprouting from his left forearm: a thin crooked stem and three leaves.
static func _sapling(b) -> void:
	var p0 := M.arm_point(1.0, 0.8, 0.15, -0.004)
	var on := _on(p0, M.arm_point(1.0, 0.8, 0.15, 0.04))
	var base: Vector3 = on[0]
	var up: Vector3 = ((on[1] as Vector3) + Vector3(0.0, 0.6, 0.0)).normalized()
	b.use(_fixed(p0))
	var pts := [base, base + up * 0.025 + Vector3(0.006, 0, 0.004), base + up * 0.05 + Vector3(-0.004, 0, 0.002), base + up * 0.072 + Vector3(0.003, 0, -0.004)]
	EH.branch(b, pts, 8, 5, func(t: float) -> float: return 0.0038 * (1.0 - 0.6 * t) + 0.0006, EH.P_ROOT, 0.6)
	var leaves := [[2, Vector3(1.0, 0.4, 0.3), 0.034], [3, Vector3(-0.8, 0.6, 0.2), 0.03], [3, Vector3(0.2, 0.9, -0.6), 0.026]]
	for lf in leaves:
		var at: Vector3 = pts[lf[0]]
		_leaf(b, at, (lf[1] as Vector3).normalized(), lf[2])


# A leaf: a pointed oval blade from `at` along dir, cupped a little, both faces (UV.x 0..1 across: the midrib at 0.5).
static func _leaf(b, at: Vector3, dir: Vector3, len: float) -> void:
	var side := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	var nrm := side.cross(dir).normalized()
	for face in 2:
		var rows := []
		var uvs := []
		for i in 6:
			var t := float(i) / 5.0
			var w := len * 0.32 * pow(sin(PI * t), 0.8) + 0.0005
			var row := []
			var urow := []
			for j in 5:
				var a := float(j) / 4.0
				var x := (a - 0.5) * 2.0 * w
				row.append(at + dir * len * t + side * x + nrm * (0.25 * absf(x) * 2.0 * 0.4 - 0.004 * t * t + 0.0004 * (1 - face * 2)))
				urow.append(Vector2(a, t))
			rows.append(row)
			uvs.append(urow)
		b.group()
		b.paint(Color("#5d9a2e"), EH.P_LEAF)
		var o := nrm if face == 0 else -nrm
		b.grid(rows, func(_p: Vector3) -> Vector3: return o, false, uvs)


# ---------------- the lower body ----------------

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(EH.axis_col(Vector3.UP, 0.5), EH.P_BARK)
		M.leg_tube(b, side, M.LEG_TOP, 0.1, 0.0, 20, true)
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		_leg_roots(b, side)
	# moss on his right knee and the back of his left thigh
	_pad(b, func(u: float, v: float, d: float) -> Vector3: return M.leg_point(-1.0, lerpf(0.69, 0.55, u), lerpf(-0.8, 0.9, v), d), 8, 9, 0.016, 3.3, 0.5)
	_pad(b, func(u: float, v: float, d: float) -> Vector3: return M.leg_point(1.0, lerpf(1.0, 0.82, u), lerpf(PI - 0.9, PI + 0.5, v), d), 8, 9, 0.014, 8.8, 0.6)
	var n: int = b.v.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 6151
	for side: float in [-1.0, 1.0]:
		_foot(b, side)
	# granite set into his right shin and the outside of his left thigh (a shard breaking out of that one)
	for e in [[-1.0, 0.4, 0.2, 0.064, 0.5, 101], [1.0, 0.88, PI * 0.5 + 0.2, 0.074, 0.5, 113]]:
		var q0 := M.leg_point(e[0], e[1], e[2], 0.0)
		var ob := _on(q0, M.leg_point(e[0], e[1], e[2], 0.04))
		b.use(_fixed(q0))
		_boulder(b, ob[0], ob[1], Vector3.UP, e[3], e[4], e[5])
	var p0 := M.leg_point(1.0, 0.9, PI * 0.5 + 0.2, 0.022)
	var on := _on(p0, M.leg_point(1.0, 0.9, PI * 0.5 + 0.2, 0.06))
	b.use(_fixed(p0))
	EH.shard(b, on[0], (on[1] as Vector3) + Vector3(0, 0.5, -0.3), 0.08, 0.018, rng, 5, Color(0.5, 0.5, 0.52, 0.5))
	_cache["lower"] = _bulked(b, n)
	return _cache["lower"]


# Down each leg: roots spiralling from the hip to the ankle, kept off the back of the knee; the calf's own root.
static func _leg_roots(b, side: float) -> void:
	# [angle at the knee (0 front, PI/2 outside), twist per metre, from y, to y, radius]
	var specs := [[0.95, 1.3, 1.1, 0.13, 0.0135], [2.05, 1.0, 1.08, 0.14, 0.0125], [-1.05, -1.1, 0.98, 0.13, 0.0115],
			[-2.4, 0.6, 1.08, 0.76, 0.0115], [2.55, 0.5, 0.52, 0.2, 0.0105]]
	for sp in specs:
		var ak: float = sp[0]
		var tw: float = sp[1]
		var y0: float = sp[2]
		var y1: float = sp[3]
		var r: float = sp[4]
		_root(b, func(t: float, d: float) -> Vector3:
			var y := lerpf(y0, y1, t)
			return M.leg_point(side, y, ak + tw * (M.KNEE.y - y), d), r, 26, 6, 0.45)


# A root foot: a gnarled heel-to-ball block, three root toes splayed forward and dug into the ground at their thorn
# tips, rootlets running down into the ground at the outside, the inside and the heel.
static func _foot(b, side: float) -> void:
	b.use(M.rule())
	var x := M.HIP_X * side
	var path := K.spline([Vector3(x, 0.062, -0.098), Vector3(x, 0.07, -0.04), Vector3(x, 0.058, 0.04), Vector3(x, 0.044, 0.1)], 12)
	var cnt := path.size()
	b.group()
	b.paint(EH.axis_col(Vector3.BACK), EH.P_BARK)
	b.sweep(path, Vector3.UP, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var w := 0.04 + 0.012 * smoothstep(0.2, 0.9, t)
		var h := lerpf(0.064, 0.042, smoothstep(0.2, 1.0, t))
		var a := TAU * j / 14.0
		var yy := sin(a) * h
		yy = maxf(yy, -((path[i] as Vector3).y - 0.004))
		var round_end := lerpf(0.6, 1.0, sqrt(smoothstep(0.0, 0.2, t))) * lerpf(1.0, 0.85, smoothstep(0.85, 1.0, t))
		var lump := 1.0 + 0.08 * (EH.vn(Vector3(t * 6.0, cos(a) * 2.0, sin(a) * 2.0 + side)) - 0.5)
		return Vector2(cos(a) * w * round_end, yy) * lump, true)
	# root toes
	for k in 3:
		var u := float(k - 1)
		var spread := u * 0.3 * side
		var dir := Vector3(sin(spread), 0.0, cos(spread))
		var root := Vector3(x + u * 0.026 * side, 0.052, 0.07)
		var len := 0.105 - absf(u) * 0.014
		var pts := [root, root + dir * len * 0.4 + Vector3(0, 0.006, 0), root + dir * len * 0.8 + Vector3(0, -0.014, 0),
				root + dir * len + Vector3(0, -0.032, 0)]
		_finger(b, pts, 0.0175, 0.04)
	# rootlets into the ground: outside, inside, the heel
	var outs := [[Vector3(0.042 * side, 0.1, -0.02), Vector3(0.118 * side, 0.004, 0.02), 0.012],
			[Vector3(-0.03 * side, 0.09, -0.01), Vector3(-0.07 * side, 0.004, 0.03), 0.009],
			[Vector3(0.012 * side, 0.08, -0.085), Vector3(0.03 * side, 0.004, -0.17), 0.012],
			[Vector3(0.04 * side, 0.07, 0.03), Vector3(0.105 * side, 0.004, 0.1), 0.0085]]
	for e in outs:
		var a: Vector3 = Vector3(x, 0, 0) + (e[0] as Vector3)
		var z: Vector3 = Vector3(x, 0, 0) + (e[1] as Vector3)
		var mid := a.lerp(z, 0.5) + Vector3(0, 0.03, 0) + ((z - a) * Vector3(1, 0, 1)).normalized() * 0.01
		var rr: float = e[2]
		EH.branch(b, [a, mid, z.lerp(mid, 0.3), z], 10, 6, func(t: float) -> float: return rr * (1.0 - 0.85 * pow(t, 1.3)) + 0.0008, EH.P_ROOT, 0.45)


# ---------------- the wings' materials ----------------

static func _wing_materials() -> Array:
	if not _cache.has("wing_mats"):
		var out := []
		var params := {}
		for k in PALETTE:
			params[k + "_col"] = Color(PALETTE[k])
		for code in [WING_SKIN + EH.NOISE + WING_SKIN_FRAG, WING_BONE + EH.NOISE + WING_BONE_FRAG]:
			var sh := Shader.new()
			sh.code = code
			var m := ShaderMaterial.new()
			m.shader = sh
			for k in params:
				m.set_shader_parameter(k, params[k])
			out.append(m)
		_cache["wing_mats"] = out
	return _cache["wing_mats"]


# The membrane (demon_wings.gd's mesh: UV.x along the fingers, UV.y panel + across, COLOR.r 1 mid-panel): a leathery
# leaf-skin, dark olive-brown, veined like a leaf (a midrib along each panel, veins branching off it toward the edges),
# moss creeping out from the bones, lichen spots, the light coming through it green-gold.
const WING_SKIN := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;
uniform vec3 bark_col; uniform vec3 bark_dark_col; uniform vec3 bark_light_col;
uniform vec3 moss_col; uniform vec3 moss_light_col; uniform vec3 lichen_col; uniform vec3 lichen_warm_col;
varying vec2 pv;
varying float thin;
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
"""

const WING_SKIN_FRAG := """
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float n2(vec2 p) { return n3(vec3(p, 0.5)); }
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	// a leaf's veins: main veins fanning out along the fingers (more of them further out, wandering), and a fine
	// net of little veins between them; darker than the leaf
	float n = floor(2.0 + pv.x * 4.0);
	float w = across * n + (n2(vec2(pv.x * 6.0, panel * 3.1 + across * 2.0)) - 0.5) * 0.9;
	float fw = abs(fract(w) - 0.5) * 2.0;
	float vein = (1.0 - smoothstep(0.0, 0.06 + 0.05 * (1.0 - pv.x), fw)) * smoothstep(0.02, 0.15, pv.x);
	float r1 = n2(vec2(pv.x * 34.0, across * 22.0 + panel * 17.0));
	float net = (1.0 - smoothstep(0.0, 0.07, abs(r1 - 0.5))) * (1.0 - clamp(fwidth(r1) * 3.0, 0.0, 1.0));
	// the leaf: olive-green near the bones, drying to russet-brown toward the trailing edge, mottled
	float mott = n2(vec2(pv.x * 9.0, across * 6.0 + panel * 5.0));
	vec3 green = vec3(0.30, 0.31, 0.13);
	vec3 brown = vec3(0.36, 0.22, 0.10);
	vec3 c = mix(green, brown, smoothstep(0.25, 0.9, pv.x + 0.35 * (mott - 0.5)));
	c *= 0.8 + 0.35 * n2(vec2(pv.x * 50.0, across * 35.0 + panel * 11.0));
	c = mix(c, c * 0.45, net * 0.6);
	c = mix(c, vec3(0.13, 0.09, 0.05), vein * 0.85);
	// thick and dark at the bones, moss creeping out from them, an orange lichen crust here and there
	float bone = 1.0 - smoothstep(0.0, 0.3, thin);
	c = mix(c, bark_dark_col * 1.4, bone * 0.55);
	float m = smoothstep(0.78, 0.92, bone + 0.4 * n2(vec2(pv.x * 14.0, pv.y * 9.0)) - 0.2);
	c = mix(c, mix(moss_col, moss_light_col, n2(vec2(pv.x * 120.0, pv.y * 90.0))), m);
	float li = smoothstep(0.66, 0.7, n2(vec2(pv.x * 70.0, pv.y * 45.0) + vec2(3.0))) * smoothstep(0.55, 0.8, n2(vec2(pv.x * 6.0, pv.y * 4.0) + vec2(7.0)));
	c = mix(c, lichen_warm_col, li * 0.8 * (1.0 - m));
	// the trailing edge withered darker
	c = mix(c, bark_dark_col, smoothstep(0.9, 1.0, pv.x) * 0.5);
	ALBEDO = lin(c);
	ROUGHNESS = mix(0.68, 1.0, m);
	SPECULAR = 0.3;
	// the light through it green-gold, the veins dark against it
	BACKLIGHT = lin(vec3(0.5, 0.48, 0.16)) * thin * (1.0 - vein * 0.8) * (1.0 - net * 0.4) * (1.0 - m);
}
"""

const WING_BONE := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 bark_col; uniform vec3 bark_dark_col; uniform vec3 bark_light_col; uniform vec3 claw_col;
uniform vec3 moss_col; uniform vec3 moss_light_col; uniform vec3 lichen_col;
varying vec3 lp;
varying vec4 vc;
void vertex() {
	lp = VERTEX;
	vc = COLOR;
}
"""

# The wings' bones: bark, fissured along them, moss on their tops; the claws (the mesh's pale ones) thorn.
const WING_BONE_FRAG := """
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
void fragment() {
	vec3 c;
	float rough;
	if (vc.r > 0.4) {
		c = claw_col * (0.85 + 0.3 * n3(lp * 60.0));
		rough = 0.3;
	} else {
		float v = 0.6 * n3(lp * vec3(6.0, 40.0, 40.0)) + 0.4 * n3(lp * vec3(14.0, 95.0, 95.0));
		float fis = 1.0 - smoothstep(0.03, 0.2, abs(v - 0.5) * 2.0);
		c = bark_col * (0.8 + 0.35 * n3(lp * 9.0));
		c = mix(c, bark_dark_col, fis * 0.85);
		c *= 0.75 + 1.4 * (vc.r - 0.13);
		float m = smoothstep(0.7, 0.85, n3(lp * 8.0 + vec3(4.0)) + 0.2 * (vc.r - 0.13) * 5.0);
		c = mix(c, mix(moss_col, moss_light_col, n3(lp * 200.0)), m);
		rough = 0.88;
	}
	ALBEDO = lin(c);
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
"""
