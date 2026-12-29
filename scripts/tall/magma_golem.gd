# The Magma Golem (Dec 7 night: the Storm Seraph / Magma Golem pair's demon; Ted's list: "cracked lava rock with
# glowing seams"). From the concepts in tools/previews/concepts/storm/golem_hulk_* (mood only): a big, friendly hulk of
# black basalt plates over a body of molten rock, lava glowing in every seam between them, a molten core in the chest
# that beats slowly, heavy shoulders, gauntlet forearms, big stone fists and feet with obsidian claws.
#
# A body of its own (like Krampus: its pieces only fit each other), on the tall rig:
#  - THE CORE: one smooth molten body (torso, arms, legs as lofted tubes), skinned smoothly as Krampus's coat is (the
#    arm's share ramps up across the shoulder; the hips' lowest part leans with the thighs), so every joint bends
#    cleanly. Its shader is lava: flowing, pulsing slowly up the body, a cooling crust floating on it here and there.
#  - THE PLATES: chunky slabs laid over the core between seams (_plates: rows of cells over each lofted surface, the
#    seams zigzag like cracks, the slabs bevelled, tilted into facets, lumpy). Each plate's top and rim are skinned as the
#    core under it (the weights of the surface point beneath, _proj), so a plate rides the body exactly and never parts
#    from it. The seams between show the lava; each rim glows toward its foot, each top near its edge. None lie over the
#    inside of a bending joint (the inner elbows, the backs of the knees, the armpits): those are open lava, the
#    golem's glowing joints. The kneecaps and elbow plates ride the core like the rest (a plate on one bone
#    alone came away from a deeply bent knee).
#  - THE HEART: a molten teardrop in a gap between the chest plates, beating slowly (part P_HEART).
#  - Hands and feet: chipped boulders (_rock: an ellipsoid with flat facets cut off it) with lava between the
#    knuckles and toes, obsidian claws.
#  - The head, its jaw and its horns: magma_golem_head.gd. The wings: the game's demon wings (demon_wings.gd's mesh,
#    the rig folds and flaps them) with materials of their own: rock bones, a charred membrane with lava veins.
# One shader (SHADER) paints every part from rest position, part id and UVs; everything glows from TIME, no particles.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const GH = preload("res://scripts/tall/magma_golem_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")
const MOUTH_ROLES := ["demon"]   # whose jaw drops now and then standing about
const NAME := "MagmaGolem"
const LABEL := "Magma Golem"
const ROLE := "demon"
const CROWN := "horns_magma"
const CROWN_LABEL := "Obsidian horns"

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"rock": "#2e2724", "rock_dark": "#120e0d", "rock_light": "#6d625a",
	"lava": "#ff6a10", "lava_hot": "#ffc84a", "lava_deep": "#b02a06",
	"eye": "#ffb020", "eye_hot": "#fff3b0", "obsidian": "#141017", "tooth": "#7a6d63",
}

# Part ids (CUSTOM0.w; magma_golem_head.gd uses the same)
const P_CORE := 0.0     # the molten body
const P_ROCK := 1.0     # plate tops, boulders (UV2.x: glow toward an edge, UV2.y: the plate's own number)
const P_RIM := 2.0      # a plate's rim (UV.y 0 at its top .. 1 at its foot in the lava)
const P_HEART := 3.0
const P_EYE := 4.0
const P_CLAW := 5.0
const P_HORN := 6.0
const P_HEAD := 7.0
const P_TOOTH := 8.0

const ARM_Y := 1.821344
const GAP := 0.013      # a seam's width at the core

static var _cache := {}
static var _proj := {}  # a plate's vertex (key) -> the core's surface point under it (its weights are that point's)
static var _cols := {}


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, role: String, _skin_hex: String) -> void:
	var m := material()
	match slot:
		"head":
			var hm := m
			if role in MOUTH_ROLES:
				# (its own copy, so no one else's mouth glows with its)
				hm = _own(m)
				MouthRig.mouth_material(sk, hm)
			K.put(sk, "Golem_Head", GH.head_mesh(), hm)
			var jaw := K.hang(sk, "head", "GolemJaw", GH.jaw_mesh(), hm).get_child(0) as MeshInstance3D
			if role in MOUTH_ROLES:
				MouthRig.hinge_jaw(sk, jaw, GH.JAW_HINGE, GH.JAW_OPEN)
		"upper":
			K.put(sk, "Golem_Upper", _upper_mesh(), m)
		"lower":
			K.put(sk, "Golem_Lower", _lower_mesh(), m)


static func hull() -> PackedVector3Array:
	return GH.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return GH.crown(hull_pts, material())


# Demon wings, rock-ribbed with a charred, lava-veined membrane: demon_wings.gd's mesh (tagged for wing_motion), our
# own materials, a little small for his bulk (a whimsical touch: they still lift him).
static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	n.set_meta("fold", {"back": 0.1})   # (shut, wing_fold.gd: clear of his back's boulders)
	var mats := _wing_materials()
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(0.13 * side, 1.72, -0.2)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = DemonWings.mesh(side)
		mi.scale = Vector3.ONE * 0.78
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
	return n


# ---------------- helpers ----------------

static func _col(table: Array, k: int) -> Array:
	var key := Vector2i(table.size() * 1000 + int(table[0][0] * 1000.0), k)
	if not _cols.has(key):
		_cols[key] = table.map(func(r): return [r[0], r[k]])
	return _cols[key]


# An integer hash, 0..1 (lumps in the geometry: never the sin hash).
static func _ih(x: int, y: int, z: int) -> float:
	var h: int = x * 374761393 + y * 668265263 + z * 1274126177
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777215.0


static func _vn(p: Vector3) -> float:
	var ix := floori(p.x)
	var iy := floori(p.y)
	var iz := floori(p.z)
	var f := p - Vector3(ix, iy, iz)
	f = f * f * (Vector3(3, 3, 3) - 2.0 * f)
	var x0 := lerpf(lerpf(_ih(ix, iy, iz), _ih(ix + 1, iy, iz), f.x), lerpf(_ih(ix, iy + 1, iz), _ih(ix + 1, iy + 1, iz), f.x), f.y)
	var x1 := lerpf(lerpf(_ih(ix, iy, iz + 1), _ih(ix + 1, iy, iz + 1), f.x), lerpf(_ih(ix, iy + 1, iz + 1), _ih(ix + 1, iy + 1, iz + 1), f.x), f.y)
	return lerpf(x0, x1, f.z)


static func _smin(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


static func _key(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x * 4000.0), roundi(p.y * 4000.0), roundi(p.z * 4000.0))


# A weight rule for plates: the weights of the core's point under each vertex.
static func _on_core(w: Callable) -> Callable:
	return func(p: Vector3) -> Dictionary: return w.call(_proj.get(_key(p), p))


# The four strongest of some weights (a vertex carries four), summing to 1.
static func _top4(w: Dictionary) -> Dictionary:
	var ks := w.keys()
	ks.sort_custom(func(x, y): return w[x] > w[y])
	var out := {}
	var sum := 0.0
	for i in mini(4, ks.size()):
		sum += w[ks[i]]
	for i in mini(4, ks.size()):
		out[ks[i]] = w[ks[i]] / sum
	return out


# The torso and arms (Krampus's coat rule): the arm's share ramps up slowly across the shoulder, so the torso's top
# corner doesn't hinge with the arm. Low on the hips the thighs take a share, so the hip plates lean with a leg swung
# forward instead of the thigh's plates driving up through them.
static func _body_weights(p: Vector3) -> Dictionary:
	var s := absf(p.x)
	var u := smoothstep(0.12, 0.44, s) * smoothstep(1.52, 1.75, p.y)
	var out := {}
	if u < 0.999:
		var t := K.auto_weights(p, ["hips", "spine", "chest", "head"], 4.0)
		for k in t:
			out[k] = t[k] * (1.0 - u)
	if u > 0.001:
		var side := ".l" if p.x > 0.0 else ".r"
		var a := K.auto_weights(p, ["upperarm" + side, "lowerarm" + side, "wrist" + side, "hand" + side])
		for k in a:
			out[k] = out.get(k, 0.0) + a[k] * u
	var l := 0.5 * smoothstep(1.13, 0.97, p.y) * smoothstep(0.0, 0.09, s)
	if l > 0.001:
		for k in out:
			out[k] *= 1.0 - l
		var leg := "upperleg.l" if p.x > 0.0 else "upperleg.r"
		out[leg] = out.get(leg, 0.0) + l
	return _top4(out)


static func _leg_weights(side: float) -> Callable:
	var bones := K.LEG_L if side > 0.0 else K.LEG_R
	return func(p: Vector3) -> Dictionary: return K.auto_weights(p, bones)


# ---------------- the lofted surfaces: {p(u, a), c(u), out(p)} ----------------

# The torso: [y, half width, half depth, centre z]. A barrel chest and broad back over a thick waist and hips; above
# the shoulders it slopes up into the neck. a = 0 his front, PI/2 his left.
const TORSO := [
	[0.955, 0.06, 0.05, -0.01], [0.975, 0.13, 0.09, -0.012], [1.0, 0.175, 0.115, -0.012], [1.06, 0.215, 0.138, -0.008],
	[1.14, 0.228, 0.15, 0.0], [1.24, 0.222, 0.158, 0.012], [1.34, 0.215, 0.163, 0.022], [1.44, 0.226, 0.168, 0.026],
	[1.54, 0.25, 0.174, 0.026], [1.64, 0.27, 0.178, 0.02], [1.72, 0.278, 0.176, 0.01], [1.8, 0.272, 0.168, -0.004],
	[1.86, 0.248, 0.155, -0.014], [1.91, 0.2, 0.135, -0.018], [1.95, 0.14, 0.11, -0.01], [1.99, 0.1, 0.095, 0.0],
]


static func _torso_p(y: float, a: float) -> Vector3:
	var hw := K.curve(_col(TORSO, 1), y)
	var hd := K.curve(_col(TORSO, 2), y)
	var zc := K.curve(_col(TORSO, 3), y)
	var s := sin(a)
	var c := cos(a)
	if c < 0.0:
		hd *= 1.0 + 0.1 * smoothstep(1.6, 1.84, y) * smoothstep(1.99, 1.87, y)   # the hump over the shoulder blades
	var n := 2.6
	var r := 1.0 / pow(pow(absf(s) / hw, n) + pow(absf(c) / hd, n), 1.0 / n)
	return Vector3(s * r, y, c * r + zc)


static func _torso_s() -> Dictionary:
	return {
		"p": func(u: float, a: float) -> Vector3: return _torso_p(u, a),
		"c": func(u: float) -> Vector3: return Vector3(0.0, u, K.curve(_col(TORSO, 3), u)),
	}


# An arm: [x, radius up, radius forward, centre y offset, centre z] along it; a = 0 up (at rest), PI/2 his front. Big
# shoulders, a slimmer elbow, gorilla forearms. (Hanging, "up" is its outer side: the radius across stays modest, so
# it clears his flanks.)
const ARM := [
	[0.16, 0.128, 0.128, 0.0, 0.0], [0.24, 0.122, 0.124, 0.0, -0.004], [0.32, 0.11, 0.114, -0.004, -0.01],
	[0.4, 0.098, 0.102, -0.006, -0.014], [0.5, 0.088, 0.094, -0.006, -0.018], [0.58, 0.076, 0.082, -0.004, -0.02],
	[0.63, 0.071, 0.077, -0.002, -0.021], [0.69, 0.08, 0.09, 0.0, -0.018], [0.78, 0.087, 0.101, 0.0, -0.012],
	[0.88, 0.082, 0.095, 0.0, -0.007], [0.95, 0.069, 0.08, 0.0, -0.004], [1.0, 0.062, 0.07, 0.0, -0.003],
]


static func _arm_c(side: float, x: float) -> Vector3:
	return Vector3(x * side, ARM_Y + K.curve(_col(ARM, 3), x), K.curve(_col(ARM, 4), x))


static func _arm_p(side: float, x: float, a: float) -> Vector3:
	return _arm_c(side, x) + Vector3(0.0, cos(a) * K.curve(_col(ARM, 1), x), sin(a) * K.curve(_col(ARM, 2), x))


static func _arm_s(side: float) -> Dictionary:
	return {
		"p": func(u: float, a: float) -> Vector3: return _arm_p(side, u, a),
		"c": func(u: float) -> Vector3: return _arm_c(side, u),
	}


# A leg: [y, radius across, radius forward, centre z offset]; its centre follows the bones hip - knee - ankle.
# a = 0 his front, PI/2 the outside of the leg. (A little slimmer on the inside, so the thighs clear each other.)
const LEG := [
	[1.2, 0.135, 0.14, 0.0], [1.08, 0.137, 0.14, 0.005], [0.95, 0.13, 0.132, 0.008], [0.82, 0.115, 0.118, 0.006],
	[0.7, 0.095, 0.1, 0.004], [0.62, 0.088, 0.092, 0.006], [0.54, 0.097, 0.1, -0.004], [0.44, 0.104, 0.108, -0.012],
	[0.32, 0.093, 0.095, -0.008], [0.22, 0.08, 0.083, -0.002], [0.14, 0.074, 0.077, 0.0], [0.08, 0.072, 0.075, 0.0],
]


static func _leg_c(side: float, y: float) -> Vector3:
	var hip := K.at("upperleg.l")
	var knee := K.at("lowerleg.l")
	var ankle := K.at("foot.l")
	var c: Vector3
	if y >= knee.y:
		c = knee.lerp(hip, (y - knee.y) / (hip.y - knee.y))
	else:
		c = ankle.lerp(knee, (y - ankle.y) / (knee.y - ankle.y))
	c.y = y
	return Vector3(c.x * side, y, c.z + K.curve(_col(LEG, 3), y))


static func _leg_p(side: float, y: float, a: float) -> Vector3:
	var rx := K.curve(_col(LEG, 1), y) * (0.88 + 0.14 * sin(a))
	return _leg_c(side, y) + Vector3(sin(a) * rx * side, 0.0, cos(a) * K.curve(_col(LEG, 2), y))


static func _leg_s(side: float) -> Dictionary:
	return {
		"p": func(u: float, a: float) -> Vector3: return _leg_p(side, u, a),
		"c": func(u: float) -> Vector3: return _leg_c(side, u),
	}


static func _normal(S: Dictionary, u: float, a: float) -> Vector3:
	var p: Callable = S["p"]
	var tu: Vector3 = p.call(u + 0.002, a) - p.call(u - 0.002, a)
	var ta: Vector3 = p.call(u, a + 0.01) - p.call(u, a - 0.01)
	var n := tu.cross(ta).normalized()
	var out: Vector3 = p.call(u, a) - (S["c"] as Callable).call(u)
	return n if n.dot(out) > 0.0 else -n


# The core under a surface: rings from u0 to u1, n around.
static func _core(b, S: Dictionary, u0: float, u1: float, rings_n: int, n: int, caps: bool) -> void:
	var rings := []
	for i in rings_n + 1:
		var u := lerpf(u0, u1, float(i) / rings_n)
		var ring := []
		for j in n:
			ring.append((S["p"] as Callable).call(u, TAU * j / n))
		rings.append(ring)
	b.group()
	b.tube(rings, caps)


# ---------------- plates ----------------

# A seam across a surface at u0, zigzagging like a crack (amp, phase), the same for the plates either side of it.
static func _seam(s: Array) -> Callable:
	var u0: float = s[0]
	var amp: float = s[1]
	var ph: float = s[2]
	return func(a: float) -> float:
		var x := absf(wrapf(a, -PI, PI))
		return u0 + amp * (0.6 * _zig(x * 3.0 + ph) + 0.4 * _zig(x * 7.0 + ph * 2.3))


static func _zig(x: float) -> float:
	return 1.0 - 4.0 * absf(fposmod(x / TAU, 1.0) - 0.5)


# One plate over surface S: u from lo(a) to hi(a), a from ab.x..ab.y at its bottom (u lo) to at.x..at.y at its top,
# inset by half a seam all round; its sides wander like cracks (_wander: the same for the plate either side of a seam).
# h its thickness. opts: lift (stands on another plate), dome (thicker over the top of an arm: a pauldron), w (a weight
# rule of its own, Callable(p)), wig (how far its sides wander, metres).
static func _plate(b, S: Dictionary, lo: Callable, hi: Callable, ab: Vector2, at: Vector2, h: float, rng: RandomNumberGenerator, opts := {}) -> void:
	var P: Callable = S["p"]
	var C: Callable = S["c"]
	var g: float = opts.get("gap", GAP) * 0.5
	var lift: float = opts.get("lift", 0.0)
	var dome: bool = opts.get("dome", false)
	var wig: float = opts.get("wig", 0.018)
	var d1 := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)).normalized() * rng.randf_range(0.1, 0.34)
	var d2 := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)).normalized() * rng.randf_range(0.1, 0.34)
	var cham := Vector4(rng.randf_range(0.06, 0.24), rng.randf_range(0.06, 0.24), rng.randf_range(0.06, 0.24), rng.randf_range(0.06, 0.24))
	var d3 := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)).normalized() * rng.randf_range(0.1, 0.3)
	var hole = opts.get("hole")
	var tone := rng.randf_range(0.82, 1.15)
	var pseed := rng.randf()
	if dome:
		d1 *= 0.3
		d2 *= 0.3
	# its size, for the grid and the bevel
	var am := (ab.x + ab.y + at.x + at.y) * 0.25
	var um: float = (lo.call(am) + hi.call(am)) * 0.5
	var rad: float = (P.call(um, am) - C.call(um)).length()
	var W := ((ab.y - ab.x + at.y - at.x) * 0.5) * rad
	var H: float = hi.call(am) - lo.call(am)
	var na := clampi(int(W / 0.024) + 2, 3, 22)
	var nu := clampi(int(H / 0.024) + 2, 3, 18)
	var bev := minf(0.014, 0.3 * minf(W, H))
	var idL := roundi(wrapf((ab.x + at.x) * 0.5, -PI, PI) * 10.0)
	var idR := roundi(wrapf((ab.y + at.y) * 0.5, -PI, PI) * 10.0)
	var tops := []
	var bots := []
	var g2 := []
	var ins := []
	for i in nu + 1:
		var t := float(i) / nu
		var aL0 := lerpf(ab.x, at.x, t)
		var aR0 := lerpf(ab.y, at.y, t)
		var uL: float = lerpf(lo.call(aL0), hi.call(aL0), t)
		var uR: float = lerpf(lo.call(aR0), hi.call(aR0), t)
		var aL := aL0 + (g + wig * _wander(uL, idL)) / rad
		var aR := aR0 - (g - wig * _wander(uR, idR)) / rad
		if hole != null:
			# (the side toward the heart: the cracked opening's edge)
			if ab.x >= -0.01:
				aL = maxf(aL, (hole as Callable).call(uL) + g / rad)
			else:
				aR = minf(aR, -(hole as Callable).call(uR) - g / rad)
		var row := []
		var brow := []
		var grow := []
		var irow := []
		for j in na + 1:
			var s := float(j) / na
			# (its corners chipped off: pulled in toward its middle, each by its own amount, so where seams meet the
			# lava pools a little, as in cracked rock)
			var cs := absf(s - 0.5) * 2.0
			var ct := absf(t - 0.5) * 2.0
			var cq := (cham.x if s < 0.5 else cham.y) if t < 0.5 else (cham.z if s < 0.5 else cham.w)
			var cf := cq * pow(smoothstep(0.35, 1.0, cs) * smoothstep(0.35, 1.0, ct), 1.5)
			var sc := lerpf(s, 0.5, cf)
			var tc := lerpf(t, 0.5, cf)
			var a := lerpf(aL, aR, sc)
			var ulo: float = lo.call(a) + g
			var uhi: float = hi.call(a) - g
			var u := lerpf(ulo, uhi, tc)
			var base: Vector3 = P.call(u, a)
			var n := _normal(S, u, a)
			var wt := (aR - aL) * rad
			var e := minf(minf(s * wt, (1.0 - s) * wt), minf(t * (uhi - ulo), (1.0 - t) * (uhi - ulo)))
			var k := clampf(e / bev, 0.0, 1.0)
			var prof := lerpf(0.5, 1.0, 1.0 - (1.0 - k) * (1.0 - k))
			var q := Vector2(s - 0.5, t - 0.5) * 2.0
			var f := 1.0 + maxf(maxf(q.dot(d1), q.dot(d2)), q.dot(d3)) + 0.18 * (1.0 - minf(q.length_squared(), 1.0))
			if dome:
				f *= 0.6 + 0.4 * maxf(cos(a), 0.0)
			var lump := 0.006 * (_vn(base * 40.0 + Vector3(pseed * 17.0, 0, 0)) - 0.5) + 0.003 * (_vn(base * 110.0) - 0.5)
			var top := base + n * (lift + h * prof * f + lump * k)
			var bot := base + n * (lift - 0.012)
			_proj[_key(top)] = base
			_proj[_key(bot)] = base
			row.append(top)
			brow.append(bot)
			irow.append(base + n * (lift + h * 0.4))
			grow.append(Vector2(1.0 - smoothstep(0.0, 0.012, e), pseed))
		tops.append(row)
		bots.append(brow)
		g2.append(grow)
		ins.append(irow)
	var out := func(p: Vector3) -> Vector3:
		var c: Vector3 = C.call(um)
		return p - c
	if opts.has("w"):
		b.use(_on_core(opts["w"]))
	else:
		b.use(_on_core(S["w"]))
	b.group()
	b.paint(Color(Color(PALETTE["rock"]) * tone, 1.0), P_ROCK)
	b.grid(tops, out, false, [], g2)
	# the rim: round the edge, from the top down into the lava, facing away from the plate's middle
	var ring := []
	for j in na + 1:
		ring.append(Vector2i(0, j))
	for i in range(1, nu + 1):
		ring.append(Vector2i(i, na))
	for j in range(na - 1, -1, -1):
		ring.append(Vector2i(nu, j))
	for i in range(nu - 1, 0, -1):
		ring.append(Vector2i(i, 0))
	b.group()
	b.paint(Color(Color(PALETTE["rock_dark"]) * tone, 1.0), P_RIM)
	var it := []
	var ib := []
	for e in ring:
		it.append(b.add(tops[e.x][e.y], Vector2(0.0, 0.0), Vector2(0.0, pseed)))
		ib.append(b.add(bots[e.x][e.y], Vector2(0.0, 1.0), Vector2(0.0, pseed)))
	var ic := Vector2i(nu / 2, na / 2)
	for m in ring.size():
		var m2 := (m + 1) % ring.size()
		var e0: Vector2i = ring[m]
		var e1: Vector2i = ring[m2]
		# (outward: from the plate's inside, one step in from this edge, to the edge)
		var inner: Vector3 = ins[clampi(e0.x + signi(ic.x - e0.x), 0, nu)][clampi(e0.y + signi(ic.y - e0.y), 0, na)]
		var o: Vector3 = ((tops[e0.x][e0.y] as Vector3) + (tops[e1.x][e1.y] as Vector3)) * 0.5 - inner
		b.tri(it[m], it[m2], ib[m2], o)
		b.tri(it[m], ib[m2], ib[m], o)


# How far a plate's side wanders off its straight line at u (-1..1), the same for both plates either side of it (id: the
# seam's angle, in tenths of a radian).
static func _wander(u: float, id: int) -> float:
	return 0.6 * _zig(u * 21.0 + id * 1.7) + 0.4 * _zig(u * 49.0 + id * 2.9)


# Rows of plates over S. Each row: [seam below, seam above, boundaries, h, skip] where boundaries are the angles
# between its cells ([bottom, top] each, increasing), the last cell wrapping round to the first if `wrap`; skip(a)
# leaves out a cell whose middle is at a.
static func _rows(b, S: Dictionary, seams: Array, rows: Array, rng: RandomNumberGenerator, wrap: bool) -> void:
	for r in rows:
		var lo := _seam(seams[r[0]])
		var hi := _seam(seams[r[1]])
		var bd: Array = r[2]
		var h: float = r[3]
		var skip = r[4]
		var opts: Dictionary = r[5] if r.size() > 5 else {}
		var cells := []
		for i in bd.size() - 1:
			cells.append([bd[i], bd[i + 1]])
		if wrap:
			cells.append([bd[bd.size() - 1], [bd[0][0] + TAU, bd[0][1] + TAU]])
		for cl in cells:
			var ab := Vector2(cl[0][0], cl[1][0])
			var at := Vector2(cl[0][1], cl[1][1])
			var mid := wrapf((ab.x + ab.y + at.x + at.y) * 0.25, -PI, PI)
			if skip != null and (skip as Callable).call(mid):
				rng.randf()
				continue
			_plate(b, S, lo, hi, ab, at, h * rng.randf_range(0.88, 1.12), rng, opts)


# Symmetric boundaries round the torso: `half` for his left side ([bottom, top] each, a > 0), mirrored to his right,
# with a seam down his middle if `centre`; the sides and back jittered a little (rng), so he isn't a pattern.
static func _sym(half: Array, centre: bool, rng: RandomNumberGenerator) -> Array:
	var right := []
	var left := []
	for hb in half:
		var jl := 0.0 if hb[0] < 1.0 else rng.randf_range(-0.06, 0.06)
		var jr := 0.0 if hb[0] < 1.0 else rng.randf_range(-0.06, 0.06)
		left.append([hb[0] + jl, hb[1] + jl])
		right.push_front([-hb[0] - jr, -hb[1] - jr])
	return right + ([[0.0, 0.0]] if centre else []) + left


# ---------------- the upper body ----------------

const T_SEAMS := [[0.975, 0.006, 0.3], [1.2, 0.026, 1.1], [1.335, 0.02, 2.0], [1.47, 0.016, 0.7], [1.8, 0.016, 1.7],
		[1.975, 0.004, 0.0], [1.62, 0.02, 2.6], [1.9, 0.008, 0.4]]
const A_SEAMS := [[0.205, 0.0, 0.0], [0.43, 0.006, 0.5], [0.445, 0.008, 0.3], [0.59, 0.006, 1.2], [0.6, 0.0, 0.0],
		[0.675, 0.0, 0.0], [0.685, 0.008, 2.2], [0.96, 0.006, 1.9], [0.24, 0.0, 0.0], [0.385, 0.0, 0.0]]
const HEART_Y := 1.625
const HEART_H := 0.16         # the opening's half height
const HEART_W := 0.098         # its half width at the widest (metres)


static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5127
	var b := K.Bag.new()
	var TS := _torso_s()
	TS["w"] = _body_weights
	# the molten core
	b.use(_body_weights)
	b.paint(Color(PALETTE["lava"]), P_CORE)
	_core(b, TS, 0.955, 1.99, 46, 48, true)
	for side: float in [-1.0, 1.0]:
		_core(b, _arm_s(side), 0.16, 1.0, 34, 22, true)
	# the torso's plates
	var pecs := func(a: float) -> bool: return absf(a) < 0.1 or absf(a) > 1.08
	var r := (_torso_p(HEART_Y, 0.0) - Vector3(0.0, HEART_Y, K.curve(_col(TORSO, 3), HEART_Y))).length()
	# the opening round the heart: an oval, its edge cracked and jagged (angle from his middle, at height u)
	var hole := func(u: float) -> float:
		var e := clampf((u - HEART_Y) / HEART_H, -1.0, 1.0)
		var w := HEART_W * sqrt(maxf(1.0 - e * e, 0.0)) + 0.012 * _zig(u * 70.0) + 0.007 * _zig(u * 151.0 + 1.0)
		return maxf(w, 0.0) / r
	var rows := [
		[0, 1, _sym([[0.7, 0.65], [1.6, 1.55], [2.45, 2.4]], false, rng), 0.052, null],
		[1, 3, _sym([[0.6, 0.58], [1.45, 1.4], [2.35, 2.3]], true, rng), 0.056, null],
		[3, 4, _sym([[0.0, 0.0], [1.05, 1.0]], false, rng), 0.06, pecs, {"hole": hole}],
		[3, 6, _sym([[1.05, 1.03], [1.95, 1.9], [2.6, 2.55]], false, rng), 0.05, func(a: float) -> bool: return absf(a) < 1.03],
		[6, 4, _sym([[1.03, 1.0], [1.3, 1.25], [1.95, 1.9], [2.6, 2.55]], false, rng), 0.052,
				func(a: float) -> bool: return absf(a) < 1.02 or (absf(a) > 1.27 and absf(a) < 1.92)],
		[4, 7, _sym([[0.45, 0.4]], false, rng), 0.05, func(a: float) -> bool: return absf(a) > 0.3],
		[4, 5, _sym([[0.45, 0.4], [1.3, 1.25], [2.1, 2.05], [2.75, 2.75]], false, rng), 0.058, func(a: float) -> bool: return absf(a) < 0.3],
	]
	_rows(b, TS, T_SEAMS, rows, rng, true)
	# the heart: a molten teardrop in the gap between the chest plates
	b.use(_body_weights)
	b.group()
	b.paint(Color(PALETTE["lava_hot"]), P_HEART)
	var hc := _torso_p(HEART_Y, 0.0) + Vector3(0.0, 0.0, -0.03)
	b.blob(hc, 18, 22, func(d: Vector3) -> Vector3:
		var w := sqrt(maxf(1.0 - d.y * d.y, 0.0))
		var lump := 1.0 + 0.08 * (_vn(d * 4.0 + Vector3(3.0, 1.0, 0.0)) - 0.5)
		return Vector3(d.x * (HEART_W * 1.05) * lump, d.y * HEART_H * 0.98, d.z * (0.05 + 0.016 * w) * lump))
	# the arms' plates: a boulder pauldron and a second on it, the upper arm, the elbow, two rows of gauntlet
	for side: float in [-1.0, 1.0]:
		var AS := _arm_s(side)
		AS["w"] = _body_weights
		var arows := [
			[0, 1, [[-2.15, -2.05], [2.15, 2.05]], 0.07, null, {"dome": true, "wig": 0.0}],
			[8, 9, [[-1.05, -0.95], [0.95, 0.85]], 0.04, null, {"lift": 0.062, "wig": 0.006}],
			[2, 3, [[-2.55, -2.5], [-0.9, -0.95], [0.75, 0.8], [2.5, 2.45]], 0.042, null],
			[4, 5, [[-2.3, -2.2], [-0.85, -0.9]], 0.04, null, {"wig": 0.0}],
			[6, 7, [[-2.6, -2.55], [-0.75, -0.8], [1.0, 0.95], [2.6, 2.55]], 0.052, null],
		]
		_rows(b, AS, A_SEAMS, arows, rng, false)
	_hands(b, rng)
	_cache["upper"] = b.commit()
	_proj.clear()
	return _cache["upper"]


# A chipped boulder round c: an ellipsoid (radii r) with flat facets cut off it (planes from rng; `flat` adds a cut
# facing that way, e.g. a sole). glow(p) -> UV2.x, the shader's glow toward an edge.
static func _rock(b, c: Vector3, r: Vector3, rng: RandomNumberGenerator, lat := 9, lon := 12, flat := Vector4.ZERO, glow = null) -> void:
	var planes := []
	for i in 8:
		var nv := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		var sup := Vector3(r.x * nv.x, r.y * nv.y, r.z * nv.z).length()
		planes.append([nv, sup * rng.randf_range(0.84, 0.96)])
	if flat != Vector4.ZERO:
		planes.append([Vector3(flat.x, flat.y, flat.z).normalized(), flat.w])
	var tone := rng.randf_range(0.85, 1.1)
	var rows := []
	var g2 := []
	for i in lat + 1:
		var th := PI * float(i) / lat
		var row := []
		var grow := []
		for j in lon:
			var ph := TAU * float(j) / lon
			var d := Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))
			var rr := 1.0 / Vector3(d.x / r.x, d.y / r.y, d.z / r.z).length()
			for pl in planes:
				var dn: float = d.dot(pl[0])
				if dn > 0.02:
					rr = _smin(rr, pl[1] / dn, minf(r.x, minf(r.y, r.z)) * 0.18)
			var p := c + d * rr
			row.append(p)
			grow.append(Vector2((glow as Callable).call(p) if glow != null else 0.0, 0.5))
		rows.append(row)
		g2.append(grow)
	b.group()
	b.paint(Color(Color(PALETTE["rock"]) * tone, 1.0), P_ROCK)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, true, [], g2)


static func _claw(b, pts: Array, r: float) -> void:
	var path := K.spline(pts, 8)
	b.group()
	b.paint(Color(PALETTE["obsidian"]), P_CLAW)
	b.round_tube(path, Vector3.UP, 8, func(t: float) -> float: return r * (1.0 - t * 0.95))


static func _lava_bead(b, c: Vector3, r: Vector3) -> void:
	b.group()
	b.paint(Color(PALETTE["lava"]), P_CORE)
	b.blob(c, 6, 10, func(d: Vector3) -> Vector3: return d * r)


# Big stone fists, half open: a palm boulder, three thick two-knuckled fingers curling down and a thumb, lava glowing
# between the knuckles, obsidian claws. Drawn HAND_K times a man's hand, out from the wrist.
const HAND_K := 1.4


static func _hands(b, rng: RandomNumberGenerator) -> void:
	for side: float in [-1.0, 1.0]:
		var s := ".l" if side > 0.0 else ".r"
		var w0 := Vector3(0.975, ARM_Y, -0.003)
		var hp := func(v: Vector3) -> Vector3: return (w0 + (v - w0) * HAND_K) * Vector3(side, 1.0, 1.0)
		var k := HAND_K
		b.use(["lowerarm" + s, "wrist" + s, "hand" + s])
		_lava_bead(b, hp.call(Vector3(0.99, ARM_Y, -0.003)), Vector3(0.036, 0.046, 0.052) * k)
		b.use(["wrist" + s, "hand" + s])
		_rock(b, hp.call(Vector3(1.035, ARM_Y + 0.004, 0.0)), Vector3(0.058, 0.044, 0.064) * k, rng, 10, 14)
		_lava_bead(b, hp.call(Vector3(1.08, ARM_Y - 0.01, -0.002)), Vector3(0.02, 0.026, 0.056) * k)
		b.use(["hand" + s])
		for f in 3:
			var z: float = [0.04, 0.0, -0.04][f]
			var ln: float = [0.94, 1.0, 0.88][f]
			var k1 := Vector3(1.1, ARM_Y - 0.012, z)
			var k2 := Vector3(1.1 + 0.022 * ln, ARM_Y - 0.042 * ln, z * 1.03)
			_rock(b, hp.call(k1), Vector3(0.03, 0.027, 0.021) * k, rng, 8, 11)
			_rock(b, hp.call(k2), Vector3(0.024, 0.028, 0.019) * k, rng, 8, 11)
			var tip := k2 + Vector3(0.004, -0.024 * ln, 0.0)
			_claw(b, [hp.call(tip), hp.call(tip + Vector3(0.0, -0.016, 0.0)), hp.call(tip + Vector3(-0.01, -0.027, 0.0))], 0.011 * k)
		# the thumb, in front
		var t1 := Vector3(1.025, ARM_Y - 0.018, 0.062)
		var t2 := Vector3(1.05, ARM_Y - 0.044, 0.074)
		_rock(b, hp.call(t1), Vector3(0.027, 0.025, 0.023) * k, rng, 8, 11)
		_rock(b, hp.call(t2), Vector3(0.021, 0.025, 0.019) * k, rng, 8, 11)
		var tt := t2 + Vector3(0.006, -0.022, 0.004)
		_claw(b, [hp.call(tt), hp.call(tt + Vector3(0.004, -0.016, 0.0)), hp.call(tt + Vector3(-0.005, -0.026, -0.003))], 0.0105 * k)


# ---------------- the lower body ----------------

const L_SEAMS := [[0.19, 0.006, 0.9], [0.535, 0.01, 0.2], [0.555, 0.0, 0.0], [0.68, 0.0, 0.0], [0.72, 0.01, 0.5],
		[1.0, 0.006, 2.1]]


static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5161
	var b := K.Bag.new()
	for side: float in [-1.0, 1.0]:
		var LS := _leg_s(side)
		var lw := _leg_weights(side)
		LS["w"] = lw
		b.use(lw)
		b.paint(Color(PALETTE["lava"]), P_CORE)
		_core(b, LS, 1.2, 0.08, 40, 22, true)
		var lrows := [
			[4, 5, [[-1.1, -1.15], [0.45, 0.5], [1.9, 1.85], [3.3, 3.25]], 0.052, null],
			[2, 3, [[-0.85, -0.72], [0.85, 0.72]], 0.05, null, {"wig": 0.0}],
			[0, 1, [[-1.5, -1.45], [0.25, 0.2], [1.9, 1.95], [3.5, 3.45]], 0.05, null],
		]
		_rows(b, LS, L_SEAMS, lrows, rng, false)
		_foot(b, side, rng)
	_cache["lower"] = b.commit()
	_proj.clear()
	return _cache["lower"]


# A big stone foot: a block from heel to ball, flat underneath, three toe boulders with obsidian claws, lava between.
static func _foot(b, side: float, rng: RandomNumberGenerator) -> void:
	var s := ".l" if side > 0.0 else ".r"
	var sx := Vector3(side, 1.0, 1.0)
	var x := 0.145
	b.use(["lowerleg" + s, "foot" + s, "toes" + s])
	_lava_bead(b, Vector3(x, 0.1, -0.02) * sx, Vector3(0.078, 0.05, 0.095))
	b.use(["foot" + s, "toes" + s])
	_rock(b, Vector3(x, 0.08, -0.005) * sx, Vector3(0.1, 0.082, 0.14), rng, 11, 16, Vector4(0, -1, 0, 0.08))
	_lava_bead(b, Vector3(x, 0.04, 0.115) * sx, Vector3(0.085, 0.032, 0.03))
	b.use(["toes" + s])
	for t in 3:
		var tx := x + (t - 1) * 0.058
		var c := Vector3(tx + (t - 1) * 0.006, 0.042, 0.155 - absf(t - 1) * 0.016)
		_rock(b, c * sx, Vector3(0.036, 0.042, 0.046), rng, 8, 11, Vector4(0, -1, 0, 0.042))
		var p0 := c + Vector3((t - 1) * 0.006, -0.004, 0.038)
		_claw(b, [p0 * sx, (p0 + Vector3(0.0, -0.006, 0.026)) * sx, (p0 + Vector3((t - 1) * 0.008, -0.034, 0.042)) * sx], 0.017)


# ---------------- the materials ----------------

# A material of one body's own, the same shader and values (set one by one, as krampus.gd does).
static func _own(shared: ShaderMaterial) -> ShaderMaterial:
	var own := ShaderMaterial.new()
	own.shader = shared.shader
	for u in shared.shader.get_shader_uniform_list():
		own.set_shader_parameter(u["name"], shared.get_shader_parameter(u["name"]))
	return own


static func _params() -> Dictionary:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	return params


static func _code() -> String:
	var v := func(p: Vector3) -> String: return "%.4f, %.4f, %.4f" % [absf(p.x), p.y, p.z]
	var hp := _torso_p(HEART_Y, 0.0)
	return SHADER.replace("$GULP", GH.GULP).replace("$HC", v.call(GH.HEAD_C)).replace("$HS", "%.4f" % GH.HS) \
			.replace("$MY", "%.4f" % GH.MOUTH_Y).replace("$MK", "%.4f" % GH.MOUTH_K).replace("$MW", "%.4f" % GH.MOUTH_W) \
			.replace("$MT", "%.4f" % GH.MOUTH_T).replace("$MC", "%.4f" % GH.MOUTH_C) \
			.replace("$EX", "%.4f" % GH.EYE_X).replace("$EY", "%.4f" % GH.EYE_Y) \
			.replace("$HP", v.call(hp)).replace("$HH", "%.4f" % HEART_H).replace("$HW", "%.4f" % HEART_W) \
			.replace("$JS", v.call(K.at("upperarm.l"))).replace("$JE", v.call(K.at("lowerarm.l"))) \
			.replace("$JW", v.call(K.at("wrist.l"))).replace("$JH", v.call(K.at("upperleg.l"))) \
			.replace("$JK", v.call(K.at("lowerleg.l"))).replace("$JA", v.call(K.at("foot.l")))


static func material() -> ShaderMaterial:
	return K.material("magma_golem", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), _params())


static func _wing_materials() -> Array:
	if not _cache.has("wing_mats"):
		var out := []
		for code in [WING_SKIN + NOISE + WING_SKIN_FRAG, WING_BONE + NOISE + WING_BONE_FRAG]:
			var sh := Shader.new()
			sh.code = code
			var m := ShaderMaterial.new()
			m.shader = sh
			for k in _params():
				m.set_shader_parameter(k, _params()[k])
			out.append(m)
		_cache["wing_mats"] = out
	return _cache["wing_mats"]


# Integer-hash noise (shared by the shaders; placed after their uniforms and varyings).
const NOISE := """
uint hu(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
float hi(ivec3 c) { return float(hu(uvec3(c)) & 16777215u) / 16777215.0; }
vec3 hv(ivec3 c) {
	uint h = hu(uvec3(c));
	return vec3(float(h & 1023u), float((h >> 10u) & 1023u), float((h >> 20u) & 1023u)) / 1023.0;
}
float n3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hi(i), hi(i + ivec3(1, 0, 0)), f.x), mix(hi(i + ivec3(0, 1, 0)), hi(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(hi(i + ivec3(0, 0, 1)), hi(i + ivec3(1, 0, 1)), f.x), mix(hi(i + ivec3(0, 1, 1)), hi(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
// cracks: about how far to the nearest edge between Voronoi cells, and the nearest cell's own number
vec2 cracks(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				ivec3 c = ivec3(x, y, z);
				vec3 r = vec3(c) + hv(i + c) - f;
				float d = dot(r, r);
				if (d < d1) { d2 = d1; d1 = d; id = hi(i + c + ivec3(17, 5, 3)); } else if (d < d2) { d2 = d; }
			}
		}
	}
	return vec2(sqrt(d2) - sqrt(d1), id);
}
// lava (as seen): flowing, hot where it wells up; `pulse` swells slowly up the body
vec3 lava_at(vec3 p, float t, vec3 deep, vec3 mid, vec3 hot, out float pulse) {
	float flow = 0.6 * n3(p * 16.0 + vec3(0.0, -t * 0.22, t * 0.05)) + 0.4 * n3(p * 43.0 + vec3(t * 0.12, -t * 0.35, 0.0));
	pulse = 0.72 + 0.28 * sin(t * 1.3 - p.y * 3.5 + 6.0 * n3(p * 2.5));
	vec3 c = mix(deep, mid, smoothstep(0.22, 0.6, flow));
	return mix(c, hot, smoothstep(0.58, 0.85, flow) * (0.45 + 0.55 * pulse));
}
"""

const SHADER := """
uniform vec3 rock_col; uniform vec3 rock_dark_col; uniform vec3 rock_light_col;
uniform vec3 lava_col; uniform vec3 lava_hot_col; uniform vec3 lava_deep_col;
uniform vec3 eye_col; uniform vec3 eye_hot_col; uniform vec3 obsidian_col; uniform vec3 tooth_col;
uniform float mouth_open = 0.0;   // (0 shut .. 1 his jaw dropped its widest: scripts/mouth_rig.gd, on his own copy)
varying vec3 rp;
varying float part;
varying vec4 vcol;

const vec3 HEAD_C = vec3($HC);
const float HS = $HS;
const float MOUTH_Y = $MY;
const float MOUTH_K = $MK;
const float MOUTH_T = $MT;
const float MOUTH_C = $MC;
const float MOUTH_W = $MW;
const vec2 EYE = vec2($EX, $EY);
const vec3 HEART = vec3($HP);
const vec2 HEART_R = vec2($HW, $HH);
// the joints at rest (his left side; the shader mirrors x): shoulder, elbow, wrist, hip, knee, ankle
const vec3 J_SH = vec3($JS);
const vec3 J_EL = vec3($JE);
const vec3 J_WR = vec3($JW);
const vec3 J_HI = vec3($JH);
const vec3 J_KN = vec3($JK);
const vec3 J_AN = vec3($JA);

// the horns' hiccup (magma_golem_head.gd GULP): how much a horn bulges here
$GULP
void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	if (part > 5.5 && part < 6.5) {
		VERTEX += NORMAL * 0.018 * gulp(UV.y, CUSTOM0.x);
	}
}
""" + NOISE + """
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }

// the heart's slow beat, 0..1
float heartbeat(float t) { return pow(0.5 + 0.5 * sin(t * 1.6), 3.0); }

// how near the heart's opening (1 at its edge, 0 a hand's width off), front only
float heart_near(vec3 p) {
	vec3 d = p - HEART;
	float e = length(vec2(d.x / (HEART_R.x + 0.04), d.y / (HEART_R.y + 0.03)));
	return (1.0 - smoothstep(0.8, 1.2, e)) * smoothstep(-0.07, -0.02, d.z);
}

// how near a bending joint (1 at it): the molten core shows through there
float joint_near(vec3 p) {
	vec3 a = vec3(abs(p.x), p.y, p.z);
	float j = 1.0 - smoothstep(0.035, 0.1, length(a - J_EL));
	j = max(j, 1.0 - smoothstep(0.03, 0.085, length(a - J_KN)));
	j = max(j, 0.75 * (1.0 - smoothstep(0.02, 0.07, length(a - J_WR))));
	j = max(j, 0.75 * (1.0 - smoothstep(0.03, 0.08, length(a - J_AN))));
	j = max(j, 0.8 * (1.0 - smoothstep(0.05, 0.12, length(a - J_SH))));
	j = max(j, 0.7 * (1.0 - smoothstep(0.05, 0.13, length(a - J_HI))));
	j = max(j, 0.8 * (1.0 - smoothstep(0.05, 0.11, length((p - vec3(0.0, 1.95, 0.02)) * vec3(1.0, 1.6, 1.0)))));
	return j;
}

// basalt: dark and solid, a rough sheen that comes and goes, a faint speckle of embers, the odd thin dim crack
vec3 basalt(vec3 base, vec3 p, float seed, float pulse, vec3 lv, inout vec3 emit, inout float rough) {
	float m = 0.6 * n3(p * 11.0 + seed * 13.0) + 0.4 * n3(p * 37.0);
	vec3 c = base * (0.78 + 0.4 * smoothstep(0.25, 0.8, m));
	c = mix(c, rock_dark_col, 0.35 * smoothstep(0.55, 0.25, m));
	c = mix(c, rock_light_col, 0.18 * smoothstep(0.72, 0.92, m));
	float ves = smoothstep(0.8, 0.88, n3(p * 230.0));
	ves *= 1.0 - smoothstep(0.15, 0.5, fwidth(p.x * 230.0 + p.y * 230.0 + p.z * 230.0));
	c *= 1.0 - 0.35 * ves;
	float sh = n3(p * 6.0 + vec3(seed * 7.0, 0.0, 3.0));
	rough = mix(0.42, 0.92, smoothstep(0.3, 0.7, sh));
	float sp = n3(p * 420.0 + vec3(seed * 50.0));
	float em = smoothstep(0.86, 0.94, sp) * (1.0 - smoothstep(0.2, 0.6, fwidth(sp) * 6.0));
	em *= smoothstep(0.35, 0.7, n3(p * 9.0 + vec3(1.0, seed * 3.0, 0.0)));
	c = mix(c, lava_deep_col * 0.5, em * 0.6);
	emit += lin(lava_col) * em * 0.9 * pulse;
	vec2 k = cracks(p * 6.0 + vec3(seed * 31.0, 0.0, 0.0));
	float fw = max(fwidth(k.x), 1e-4);
	float cr = 1.0 - smoothstep(0.018 - fw, 0.018 + fw, k.x);
	cr *= step(0.72, k.y) * smoothstep(0.45, 0.65, n3(p * 4.0 + vec3(3.0)));
	c = mix(c, lava_deep_col * 0.2, cr);
	emit += lin(lv) * cr * 0.9 * pulse;
	return c;
}

void fragment() {
	vec3 c = vcol.rgb;
	float rough = 0.85;
	float spec = 0.35;
	vec3 emit = vec3(0.0);
	float pulse;
	vec3 lv = lava_at(rp, TIME, lava_deep_col, lava_col, lava_hot_col, pulse);
	float beat = heartbeat(TIME);
	float hn = heart_near(rp);
	if (part < 0.5) {
		// the molten core: mostly a dark cooled crust with thin dim cracks; it runs molten over the bending joints,
		// round the heart and deep in the seams between the plates
		vec2 k = cracks(rp * 12.0);
		float fw = max(fwidth(k.x), 1e-4);
		float crack = (1.0 - smoothstep(0.012 - fw, 0.022 + fw, k.x)) * smoothstep(0.35, 0.6, n3(rp * 5.0 + vec3(7.0)));
		float warm = n3(rp * 7.0 + vec3(0.0, -TIME * 0.08, 0.0));
		float j = max(joint_near(rp), hn);
		vec3 crust = mix(rock_dark_col, lava_deep_col * 0.12, 0.1 + 0.25 * warm);
		float molten = smoothstep(0.15, 0.85, j + 0.25 * (warm - 0.5));
		c = mix(crust, lv * 0.2, max(crack, molten));
		emit = lin(lv) * (crack * 0.4 * (1.0 - molten) + molten * 1.8 + 0.01 * warm) * pulse;
		emit += lin(lava_hot_col) * hn * hn * 0.8 * (0.5 + 0.5 * beat);
		rough = mix(0.85, 0.45, max(crack, molten));
	} else if (part < 1.5) {
		// plate tops and boulders; toward a seam (UV2.x) lit from the lava below; round the heart lit orange by it
		c = basalt(vcol.rgb, rp, UV2.y, pulse, lv, emit, rough);
		c = mix(c, lv * 0.2, UV2.x * 0.35);
		emit += lin(lv) * UV2.x * (0.3 + 0.7 * mouth_open) * pulse;
		float hl = hn * (0.55 + 0.45 * beat);
		c = mix(c, lava_deep_col * 0.3, hn * 0.3);
		emit += lin(lava_col) * hl * hl * 1.3;
	} else if (part < 2.5) {
		// a plate's rim: rock above, glowing as it goes down into the lava (the main seams: the brightest lava)
		float gg = smoothstep(0.2, 1.0, UV.y);
		float r2;
		c = mix(basalt(vcol.rgb, rp, UV2.y, pulse, lv, emit, r2) * 0.8, lv * 0.2, gg * 0.6);
		emit += lin(lv) * gg * gg * 1.9 * pulse;
		float hl = hn * (0.6 + 0.4 * beat);
		c = mix(c, lv * 0.3, hl * 0.6);
		emit += lin(mix(lava_col, lava_hot_col, 0.5)) * hl * (1.4 + 1.2 * gg);
		rough = 0.75;
	} else if (part < 3.5) {
		// the heart: the hottest lava, churning, a few dark scabs drifting over it, beating slowly
		vec3 fl = vec3(0.0, -TIME * 0.12, TIME * 0.05);
		float sw = n3(rp * 30.0 + vec3(0.0, -TIME * 0.5, TIME * 0.2));
		c = mix(lava_col, lava_hot_col, 0.35 + 0.65 * sw);
		float scab = smoothstep(0.74, 0.82, n3(rp * 48.0 + fl * 2.0)) * (1.0 - 0.7 * beat) * 0.8;
		float sw2 = n3(rp * 70.0 + vec3(TIME * 0.3, -TIME * 0.6, 0.0));
		c = mix(c, lava_deep_col, smoothstep(0.45, 0.2, sw * 0.7 + sw2 * 0.3) * 0.6);
		c = mix(c, vec3(1.0, 0.96, 0.82), smoothstep(0.8, 1.0, dot(NORMAL, VIEW)) * smoothstep(0.55, 0.8, sw) * 0.5 * (0.5 + 0.5 * beat));
		vec3 e = lin(c) * (2.6 + 2.6 * beat);
		emit = mix(e, lin(lava_deep_col) * 0.4, scab);
		c = mix(c * 0.4, rock_dark_col, scab);
		rough = mix(0.3, 0.8, scab);
	} else if (part < 4.5) {
		// the eyes: hot in the middle
		float f = smoothstep(0.35, 0.95, dot(NORMAL, VIEW));
		c = mix(eye_col, eye_hot_col, f);
		emit = lin(c) * 3.4;
		c *= 0.4;
		rough = 0.2;
	} else if (part < 5.5) {
		// claws: glossy obsidian, an ember at the point
		c = obsidian_col * (0.8 + 0.4 * n3(rp * 80.0));
		float tip = smoothstep(0.7, 1.0, UV.y);
		c = mix(c, lv * 0.4, tip * 0.6);
		emit += lin(lv) * tip * 1.4 * pulse;
		rough = 0.16;
		spec = 0.75;
	} else if (part < 6.5) {
		// horns: black glass ringed as they grew, cracked, the tips molten
		float t = UV.y;
		float ridge = 0.5 + 0.5 * sin(t * 95.0 + 2.0 * n3(rp * 30.0));
		c = obsidian_col * (0.75 + 0.35 * ridge);
		vec2 k = cracks(rp * 12.0);
		float fw = max(fwidth(k.x), 1e-4);
		float lump = clamp(gulp(t, rp.x), 0.0, 1.0);      // (a lump of lava on its way up inside: the glass over it cracks and glows)
		float cr = (1.0 - smoothstep(0.03 + 0.05 * lump - fw, 0.03 + 0.05 * lump + fw, k.x)) * max(step(0.5, k.y) * smoothstep(0.2, 0.55, t), smoothstep(0.1, 0.4, lump));
		float tip = smoothstep(0.62, 0.95, t + 0.04 * (n3(rp * 40.0) - 0.5));
		c = mix(c, lv * 0.5, max(cr, tip));
		emit += lin(lv) * (cr * 1.8 + tip * 2.8) * pulse;
		c = mix(c, lv * 0.45, lump * 0.45);
		emit += lin(lv) * lump * 0.75 + lin(lava_hot_col) * cr * lump * 1.2;
		rough = mix(0.1, 0.5, cr);
		spec = 0.9;
	} else if (part < 7.5) {
		// the head: basalt, sooty round the eyes and lit by them; the maw behind the grin-crack glowing
		vec3 q = (rp - HEAD_C) / HS;
		c = basalt(vcol.rgb, rp, 0.2, pulse, lv, emit, rough);
		float de = length(vec2(abs(q.x) - EYE.x, (q.y - EYE.y) * 1.15));
		c *= mix(0.4, 1.0, smoothstep(0.016, 0.042, de));
		emit += lin(eye_col) * 0.5 * (1.0 - smoothstep(0.018, 0.04, de)) * step(0.0, q.z);
		float ym = MOUTH_Y + MOUTH_K * q.x * q.x + MOUTH_T * q.x + MOUTH_C * smoothstep(0.055, 0.1, q.x);
		float maw = smoothstep(ym + 0.004, ym - 0.003, q.y) * smoothstep(MOUTH_W + 0.02, MOUTH_W - 0.004, abs(q.x)) * step(0.0, q.z);
		c = mix(c, lv * 0.35, maw);
		emit += lin(lv) * maw * (1.8 + 2.2 * mouth_open) * pulse;
	} else {
		// stone teeth, lit from the maw
		c = tooth_col * (0.85 + 0.3 * n3(rp * 90.0));
		emit += lin(lv) * 0.12 * pulse;
		rough = 0.7;
	}
	ALBEDO = lin(c);
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = emit;
	RIM = 0.1;
	RIM_TINT = 0.6;
}
"""

# The wings' membrane (demon_wings.gd's mesh: UV.x along the fingers, UV.y panel + across, COLOR.r 1 mid-panel):
# charred crust, lava veins branching out along the fingers and pulsing outward, the thin skin glowing through.
const WING_SKIN := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;
uniform vec3 rock_col; uniform vec3 rock_dark_col; uniform vec3 rock_light_col;
uniform vec3 lava_col; uniform vec3 lava_hot_col; uniform vec3 lava_deep_col;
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
	// veins: out along the fingers, branching as they go
	float n = floor(2.0 + pv.x * 4.0);
	float w = across * n + (n2(vec2(pv.x * 6.0, panel * 3.1 + across * 2.0)) - 0.5) * 0.9;
	float vein = 1.0 - smoothstep(0.0, 0.08 + 0.05 * (1.0 - pv.x), abs(fract(w) - 0.5) * 2.0);
	vein *= smoothstep(0.02, 0.15, pv.x) * smoothstep(0.0, 0.12, thin);
	// charred crust in flakes, the lava showing in the cracks between them
	vec2 k = cracks(vec3(pv.x * 6.0, across * 4.0 + panel * 5.0, panel));
	float flake = smoothstep(0.0, 0.06, k.x);
	vec3 c = mix(rock_dark_col, rock_col * 0.7, 0.3 + 0.5 * n2(vec2(pv.x * 20.0, across * 16.0 + panel * 7.0)));
	c *= 0.8 + 0.2 * flake;
	c = mix(c, rock_dark_col * 0.6, (1.0 - smoothstep(0.0, 0.35, thin)) * 0.7);
	float pulse = 0.65 + 0.35 * sin(TIME * 1.6 - pv.x * 5.0 + panel);
	float pl;
	vec3 lv = lava_at(vec3(pv.x, across + panel, 0.3), TIME, lava_deep_col, lava_col, lava_hot_col, pl);
	float hot = vein * (0.6 + 0.4 * (1.0 - flake));
	c = mix(c, lv * 0.4, hot);
	ALBEDO = lin(c);
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
	EMISSION = lin(lv) * (hot * 1.6 + (1.0 - flake) * thin * 0.12) * pulse;
	BACKLIGHT = lin(lava_col) * thin * 0.35;
}
"""



const WING_BONE := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 rock_col; uniform vec3 rock_dark_col; uniform vec3 rock_light_col;
uniform vec3 lava_col; uniform vec3 lava_hot_col; uniform vec3 lava_deep_col;
uniform vec3 obsidian_col;
varying vec3 lp;
varying vec4 vc;
void vertex() {
	lp = VERTEX;
	vc = COLOR;
}
"""

# The wings' bones: rock, cracked with lava; the claws (the mesh's pale ones) obsidian.
const WING_BONE_FRAG := """
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
void fragment() {
	vec3 c;
	vec3 emit = vec3(0.0);
	float rough;
	float pulse;
	vec3 lv = lava_at(lp, TIME, lava_deep_col, lava_col, lava_hot_col, pulse);
	if (vc.r > 0.4) {
		c = obsidian_col * (0.85 + 0.3 * n3(lp * 60.0));
		rough = 0.18;
	} else {
		float m = 0.55 * n3(lp * 22.0) + 0.45 * n3(lp * 70.0);
		c = mix(rock_dark_col, rock_col, smoothstep(0.2, 0.75, m));
		c = mix(c, rock_light_col, smoothstep(0.66, 0.9, m) * 0.45);
		c *= 0.75 + 1.5 * (vc.r - 0.13);   // (the mesh's own shading: lighter along the top of each bone)
		vec2 k = cracks(lp * 14.0);
		float fw = max(fwidth(k.x), 1e-4);
		float cr = (1.0 - smoothstep(0.05 - fw, 0.05 + fw, k.x)) * step(0.4, k.y);
		c = mix(c, lv * 0.4, cr);
		emit = lin(lv) * cr * 2.0 * pulse;
		rough = 0.85;
	}
	ALBEDO = lin(c);
	ROUGHNESS = rough;
	SPECULAR = 0.4;
	EMISSION = emit;
}
"""
