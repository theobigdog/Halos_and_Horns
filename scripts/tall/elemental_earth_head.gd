# The Earth Elemental's head, neck and crown, and the one shader that paints all of him (elemental_earth.gd is the
# body and the wings). Dec 8 night, the four Elementals; concepts tools/previews/concepts/beasts/elem_earth_* (mood
# only). NOT the Magma Golem: no lava, no basalt. A rooted, overgrown forest-and-stone demon.
#   - the head: a skull of old, weathered wood (bleached grey-tan, the grain running front to back), a long-ish
#     muzzle like a stag's skull but a face that reads as a skull from the front: a heavy brow over two deep sockets
#     with amber eyes glowing in them, cheekbones, a dark nose hole, wooden peg teeth (crooked, one missing); the
#     lower jaw is its own rigid piece on the head bone, hinged (scripts/mouth_rig.gd drops it now and then standing
#     about) and the mouth glows amber inside as it opens (sap-light, not fire). Moss and lichen on the crown.
#   - the neck: the figure's (tall_figure_m.gd's NECK, so the torso's sheath fits round it), barked, with root cords
#     running up it into the skull.
#   - the crown "antlers_earth": great branching antlers of bone-pale wood, moss on their tops, a little mushroom
#     sprouting from the right one, bracket fungi on the left, and a beetle climbing it (whimsy).
# Model space at rest (tall_kit.gd), rings lofted along z as infernal_dragon_head.gd's are.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

# Colours as seen (the shader turns them linear once).
const PALETTE := {
	"bark": "#7a6b58", "bark_dark": "#2a2119", "bark_light": "#b5a890", "root": "#8a7a64",
	"moss": "#3f5c1c", "moss_light": "#86a23a", "lichen": "#b9c2a4", "lichen_warm": "#d8892a",
	"stone": "#8b8880", "stone_dark": "#45433f", "skull": "#a49a86", "skull_dark": "#2a2219",
	"eye": "#ffae2a", "eye_hot": "#fff1b8", "claw": "#20150e", "antler": "#cfc3a8", "tooth": "#c2b08a",
	"mouth": "#1a0f08", "beetle": "#1f8a5a", "beetle2": "#3a2aa8", "cap_spot": "#f1e4c4",
}

# Part ids (CUSTOM0.w); COLOR.rgb is a grain axis (0.5 + 0.5 * axis) on the woody parts, the colour itself on the
# rest; COLOR.a a tone (0.5 = as is).
const P_BARK := 0.0        # the body's bark
const P_ROOT := 1.0        # root strands over it (finer, smoother bark)
const P_STONE := 2.0       # stone shards (flat facets)
const P_MOSS := 3.0        # moss cushions
const P_CAP := 4.0         # mushroom caps (COLOR.rgb the cap's colour)
const P_STEM := 5.0        # mushroom stems, bracket fungi undersides (COLOR.rgb)
const P_EYE := 6.0
const P_SKULL := 7.0       # the wooden skull and jaw (UV2.x: how much is inside the mouth)
const P_TOOTH := 8.0
const P_CLAW := 9.0        # thorn claws (UV2.x along to the tip)
const P_ANTLER := 10.0
const P_BEETLE := 11.0
const P_LEAF := 12.0       # a sapling's leaves (COLOR.rgb)

const Z_BACK := -0.12
const Z_TIP := 0.215
const HINGE := Vector3(0.0, 2.055, -0.05)
const JAW_OPEN := 0.3
# the whole skull (and jaw) is built level, then tipped nose-down about PIVOT by TILT: a long face hanging forward
const TILT := 0.3
const PIVOT := Vector3(0.0, 2.12, -0.02)
const E := 2.3                 # the section's squareness

# the skull in profile and plan: [z, y] top, [z, y] underside, [z, half width]. A stag's skull more than a dog's: a
# rounded brain-case, the brow at its widest, then a sharp step in to a long, narrow, bony muzzle (the step is where
# the sockets sit, so they look forward)
const TOP := [[-0.12, 2.15], [-0.09, 2.205], [-0.05, 2.236], [-0.01, 2.245], [0.03, 2.238], [0.06, 2.218], [0.09, 2.192],
		[0.13, 2.166], [0.17, 2.142], [0.215, 2.12]]
const BOT := [[-0.12, 2.1], [-0.09, 2.056], [-0.04, 2.04], [0.02, 2.044], [0.08, 2.053], [0.14, 2.064], [0.215, 2.077]]
const WID := [[-0.12, 0.056], [-0.09, 0.088], [-0.04, 0.1], [0.0, 0.104], [0.035, 0.103], [0.06, 0.094], [0.085, 0.066],
		[0.11, 0.052], [0.15, 0.043], [0.185, 0.035], [0.215, 0.028]]
const EYE_Z := 0.07
const EYE_A := 0.42            # round the section (0 his left side, PI/2 the top)
const EYE_R := 0.0095
const NOSE_Z := 0.158          # the middle of the two nasal slits

# the lower jaw: [z, y] its underside, [z, half width]; its top tucked up inside the skull's underside (a skull's
# overbite: no seam along the side)
const JAW_Z0 := -0.08
const JAW_Z1 := 0.2
const JAW_BOT := [[-0.08, 2.015], [-0.04, 1.99], [0.02, 1.985], [0.08, 1.99], [0.14, 2.002], [0.2, 2.02]]
const JAW_W := [[-0.08, 0.07], [-0.02, 0.072], [0.04, 0.058], [0.1, 0.041], [0.15, 0.033], [0.2, 0.028]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, mat: ShaderMaterial, with_mouth: bool) -> void:
	K.put(sk, "Earth_Head", head_mesh(), mat)
	K.put(sk, "Earth_Neck", neck_mesh(), mat)
	var jaw := K.hang(sk, "head", "EarthJaw", jaw_mesh(), mat).get_child(0) as MeshInstance3D
	if with_mouth:
		MouthRig.hinge_jaw(sk, jaw, tilt(HINGE), JAW_OPEN)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for i in 25:
		var z := lerpf(Z_BACK + 0.02, 0.1, float(i) / 24.0)
		for j in 13:
			var a := PI * float(j) / 12.0
			out.append(to_bone * tilt(head_point(z, a)))
	_cache["hull"] = out
	return out


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# A point of the level-built skull tipped nose-down about PIVOT.
static func tilt(p: Vector3) -> Vector3:
	var q := p - PIVOT
	var c := cos(TILT)
	var s := sin(TILT)
	return PIVOT + Vector3(q.x, q.y * c - q.z * s, q.y * s + q.z * c)


static func _c(table: Array, x: float) -> float:
	return K.curve(table, x)


static func _ih(x: int, y: int, z: int) -> float:
	var h: int = x * 374761393 + y * 668265263 + z * 1274126177
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777215.0


# Smooth value noise from the integer hash, 0..1 (lumps in the geometry: never the sin hash).
static func vn(p: Vector3) -> float:
	var ix := floori(p.x)
	var iy := floori(p.y)
	var iz := floori(p.z)
	var f := p - Vector3(ix, iy, iz)
	f = f * f * (Vector3(3, 3, 3) - 2.0 * f)
	var x0 := lerpf(lerpf(_ih(ix, iy, iz), _ih(ix + 1, iy, iz), f.x), lerpf(_ih(ix, iy + 1, iz), _ih(ix + 1, iy + 1, iz), f.x), f.y)
	var x1 := lerpf(lerpf(_ih(ix, iy, iz + 1), _ih(ix + 1, iy, iz + 1), f.x), lerpf(_ih(ix, iy + 1, iz + 1), _ih(ix + 1, iy + 1, iz + 1), f.x), f.y)
	return lerpf(x0, x1, f.z)


# A grain axis as a vertex colour (and a tone in alpha).
static func axis_col(t: Vector3, tone := 0.5) -> Color:
	var n := t.normalized()
	return Color(0.5 + 0.5 * n.x, 0.5 + 0.5 * n.y, 0.5 + 0.5 * n.z, tone)


# A mesh with its rest normals in CUSTOM1 (the shader puts moss on what faced up at rest).
static func finish(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c1 := PackedFloat32Array()
	c1.resize(nrm.size() * 4)
	for i in nrm.size():
		c1[i * 4] = nrm[i].x
		c1[i * 4 + 1] = nrm[i].y
		c1[i * 4 + 2] = nrm[i].z
		c1[i * 4 + 3] = 1.0
	arr[Mesh.ARRAY_CUSTOM1] = c1
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return out


# A finished mesh's vertices and normals moved into a bone's space (CUSTOM0 / CUSTOM1 stay model space at rest).
static func to_space(m: ArrayMesh, xf: Transform3D) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		v[i] = xf * v[i]
		nr[i] = (xf.basis * nr[i]).normalized()
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return out


# Rings (closed loops, all the same length) joined into a tube with ONE winding (a vote against the outward
# direction from each ring's middle), each end closed with a fan. col(i, j) -> the vertex colour, uv2(i, j).
static func loft(b, rings: Array, col: Callable, uv2: Callable, caps := true) -> void:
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
			b.paint(col.call(i, j), b.cur_part)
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
	if caps:
		for e in [0, rings.size() - 1]:
			b.paint(col.call(e, 0), b.cur_part)
			var m: int = b.add(cen[e], Vector2(0.5, 0.5), uv2.call(e, 0))
			var out: Vector3 = (cen[e] as Vector3) - (cen[1 if e == 0 else rings.size() - 2] as Vector3)
			for j in n:
				b.tri(m, base + e * n + j, base + e * n + (j + 1) % n, out)


# n + 1 values from lo to hi, spaced 1 / dens(value) apart (closer where dens is bigger).
static func spread(n: int, lo: float, hi: float, dens: Callable) -> Array:
	var steps := 600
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


# A tapering, gently bent and knobbly round branch along pts (a root, a tine, a finger), radius r(t) at t 0..1;
# its grain axis runs along it (COLOR.rgb). UV2.x: t along it.
static func branch(b, pts: Array, n: int, sides: int, r: Callable, part: float, tone := 0.5, caps := true) -> void:
	var path := K.spline(pts, n)
	var cnt := path.size()
	var fr := K.frames(path, Vector3.UP if absf(((path[cnt - 1] as Vector3) - (path[0] as Vector3)).normalized().y) < 0.9 else Vector3.FORWARD)
	var rings := []
	for i in cnt:
		var t := float(i) / (cnt - 1)
		var rr: float = r.call(t)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((path[i] as Vector3) + (fr[i][0] as Vector3) * cos(a) * rr + (fr[i][1] as Vector3) * sin(a) * rr)
		rings.append(ring)
	b.group()
	b.paint(Color.WHITE, part)
	loft(b, rings, func(i: int, _j: int) -> Color: return axis_col(fr[i][2], tone),
			func(i: int, _j: int) -> Vector2: return Vector2(float(i) / (cnt - 1), 0.0), caps)


# A faceted stone shard: a prism of `sides` from its root (buried) along dir, tapering to a chisel point, each face
# its own smoothing group (flat, crisp). COLOR.rgb the stone's tint.
static func shard(b, root: Vector3, dir: Vector3, len: float, r: float, rng: RandomNumberGenerator, sides := 5, tint := Color(0.5, 0.5, 0.5, 0.5)) -> void:
	var d := dir.normalized()
	var side := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var up := side.cross(d).normalized()
	var radii := []
	var angs := []
	for j in sides:
		angs.append(TAU * j / sides + rng.randf_range(-0.25, 0.25))
		radii.append(r * rng.randf_range(0.75, 1.15))
	var lean := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.06
	var levels := [-0.25, 0.0, 0.62, 1.0]       # buried foot, the surface, where it starts to point, the tip
	var rings := []
	for lv in levels:
		var t: float = lv
		var k := 1.0 if t < 0.62 else lerpf(1.0, 0.04, (t - 0.62) / 0.38)
		var ring := []
		for j in sides:
			var a: float = angs[j]
			var c := root + d * len * t + lean * len * maxf(t, 0.0)
			# (the point off-centre: a chisel, not a pencil)
			var tipo := (side * 0.35 * r) * smoothstep(0.62, 1.0, t)
			ring.append(c + tipo + (side * cos(a) + up * sin(a)) * float(radii[j]) * k * (1.0 - 0.1 * t))
		rings.append(ring)
	# each face its own group: a quad strip per side, flat
	b.paint(tint, P_STONE)
	for j in sides:
		var j2 := (j + 1) % sides
		b.group()
		for i in levels.size() - 1:
			var q := [rings[i][j], rings[i][j2], rings[i + 1][j2], rings[i + 1][j]]
			var o: Vector3 = ((q[0] + q[1] + q[2] + q[3]) as Vector3) * 0.25 - (root + d * len * float(levels[i]))
			var ia: int = b.add(q[0], Vector2(0, levels[i]), Vector2(levels[i], 0))
			var ib: int = b.add(q[1], Vector2(1, levels[i]), Vector2(levels[i], 0))
			var ic: int = b.add(q[2], Vector2(1, levels[i + 1]), Vector2(levels[i + 1], 0))
			var id: int = b.add(q[3], Vector2(0, levels[i + 1]), Vector2(levels[i + 1], 0))
			b.tri(ia, ib, ic, o)
			b.tri(ia, ic, id, o)


# A mushroom: a stem from `base` along `up` (height h, radius rs), a domed cap of radius rc on it, gills underneath.
static func mushroom(b, base: Vector3, up: Vector3, h: float, rs: float, rc: float, cap_col: Color, lean := Vector3.ZERO) -> void:
	var u := (up.normalized() + lean).normalized()
	var top := base + u * h
	var sx := u.cross(Vector3.FORWARD if absf(u.z) < 0.9 else Vector3.RIGHT).normalized()
	var sz := sx.cross(u).normalized()
	# the stem: a little bulb at its foot, under the ground
	var rings := []
	for i in 6:
		var t := float(i) / 5.0
		var rr := rs * (1.0 + 0.35 * g(t - 0.05, 0.18)) * (1.0 - 0.15 * t)
		var c := base + u * h * lerpf(-0.25, 0.95, t) + (lean * h * 0.6) * t * t
		var ring := []
		for j in 7:
			var a := TAU * j / 7.0
			ring.append(c + (sx * cos(a) + sz * sin(a)) * rr)
		rings.append(ring)
	b.group()
	b.paint(Color("#e8dcc0"), P_STEM)
	b.tube(rings, false)
	# the cap: a dome over a shallow, gilled underside (the shader paints what faced down at rest as gills)
	var tp := top + (lean * h * 0.6)
	var wav := rc * 300.0
	b.group()
	b.paint(cap_col, P_CAP)
	b.blob(tp, 6, 11, func(d: Vector3) -> Vector3:
		var rr := 1.0 + 0.05 * sin(atan2(d.z, d.x) * 3.0 + wav)
		var yy := d.y * rc * 0.62 if d.y > 0.0 else d.y * rc * 0.16
		return (sx * d.x + sz * d.z) * rc * rr + u * yy)


# ---------------- the skull ----------------

# How round the ends are: the ring at z shrinks toward its middle near the back of the skull and the muzzle's tip.
static func _end_k(z: float) -> float:
	var tb := clampf((z - Z_BACK) / 0.055, 0.0, 1.0)
	var tf := clampf((Z_TIP - z) / 0.03, 0.0, 1.0)
	return sqrt(maxf(1.0 - (1.0 - tb) * (1.0 - tb), 0.0)) * sqrt(maxf(1.0 - (1.0 - tf) * (1.0 - tf), 0.0))


# The plain skull (no features) at z, angle a round its section (0 his left, PI/2 the top).
static func _base(z: float, a: float) -> Vector3:
	var t := _c(TOP, z)
	var bo := _c(BOT, z)
	var w := _c(WID, z)
	var c := cos(a)
	var s := sin(a)
	var e := E if s > 0.0 else 3.6
	var x := signf(c) * pow(absf(c), 2.0 / e) * w
	var cy := (t + bo) * 0.5
	var y := cy + signf(s) * pow(absf(s), 2.0 / e) * (t - bo) * 0.5
	var k := _end_k(z)
	return Vector3(x * k, cy + (y - cy) * k, z)


static func _base_n(z: float, a: float) -> Vector3:
	var da := _base(z, a + 0.01) - _base(z, a - 0.01)
	var dz := _base(minf(z + 0.003, Z_TIP), a) - _base(maxf(z - 0.003, Z_BACK), a)
	var n := da.cross(dz).normalized()
	var p := _base(z, a)
	var cen := Vector3(0.0, (_c(TOP, z) + _c(BOT, z)) * 0.5, z)
	if n.dot(p - cen) < 0.0:
		n = -n
	return n


# The left eye socket's middle (on the plain skull) and its normal.
static func eye_spot() -> Array:
	if not _cache.has("eye_spot"):
		_cache["eye_spot"] = [_base(EYE_Z, EYE_A), _base_n(EYE_Z, EYE_A)]
	return _cache["eye_spot"]


# Where the eye glows (the left one; the right mirrors it): deep in its socket.
static func eye_c() -> Vector3:
	var e := eye_spot()
	return (e[0] as Vector3) - (e[1] as Vector3) * 0.028


# The nasal slits' line (the left one): x across at z (they close in toward the muzzle's tip).
static func slit_x(z: float) -> float:
	return lerpf(0.021, 0.011, clampf((z - 0.125) / 0.065, 0.0, 1.0))


static func nose_c() -> Vector3:
	return _base(NOSE_Z, PI * 0.5)


# The features, outward along the plain skull's normal at p (metres).
static func _feat(p: Vector3) -> float:
	var ax := absf(p.x)
	var e := eye_spot()
	var ec: Vector3 = e[0]
	var q := Vector3(ax, p.y, p.z) - ec
	var f := 0.0
	# the sockets: deep hollows, wider than tall, slanting down toward the muzzle (a scowl)
	var qs := Vector3(q.x, q.y + 0.22 * q.z, q.z)
	var sd := Vector3(qs.x / 0.03, qs.y / 0.021, qs.z / 0.03).length()
	f -= 0.04 * exp(-sd * sd * 1.3)
	# the brow ridge over them, overhanging, lower at its inner (front) end
	f += 0.017 * g(qs.y - 0.024, 0.0085) * g(q.z + 0.004, 0.032) * g(q.x + 0.004, 0.036)
	# the cheekbone under each socket, running back as an arch toward the hinge
	f += 0.009 * g(qs.y + 0.025, 0.008) * g(q.x + 0.004, 0.034) * smoothstep(-0.1, -0.04, q.z) * smoothstep(0.03, 0.0, q.z)
	# hollow temples behind the sockets
	f -= 0.008 * g(ax - 0.095, 0.022) * g(p.y - 2.17, 0.025) * g(p.z + 0.015, 0.028)
	# a low crest along the top of the brain-case, knotted between the brows
	f += 0.005 * g(p.x, 0.011) * smoothstep(-0.1, -0.05, p.z) * smoothstep(0.07, 0.03, p.z) * smoothstep(2.2, 2.235, p.y)
	# a keel down the middle of the muzzle, the nasal slits either side of it
	var cy := (_c(TOP, p.z) + _c(BOT, p.z)) * 0.5
	var up := smoothstep(cy + 0.005, cy + 0.03, p.y)
	f += 0.006 * g(p.x, 0.0075) * smoothstep(0.08, 0.12, p.z) * smoothstep(0.215, 0.19, p.z) * up
	f -= 0.011 * g(ax - slit_x(p.z), 0.0048) * smoothstep(0.12, 0.135, p.z) * smoothstep(0.195, 0.18, p.z) * up
	# knots and burls in the old wood (not over the sockets)
	f += (0.005 * (vn(p * 38.0 + Vector3(3, 1, 2)) - 0.5) + 0.0025 * (vn(p * 95.0) - 0.5)) * smoothstep(0.6, 1.6, sd)
	return f


static func head_point(z: float, a: float) -> Vector3:
	var p := _base(z, a)
	return p + _base_n(z, a) * _feat(p) * _end_k(z)


static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(Color.WHITE, P_SKULL)
	var zs := spread(52, Z_BACK, Z_TIP, func(z: float) -> float:
		return 1.0 + 1.6 * g(z - Z_TIP, 0.03) + 1.2 * g(z - Z_BACK, 0.04) + 1.0 * g(z - EYE_Z, 0.035) + 0.6 * g(z - NOSE_Z, 0.02))
	var na := 56
	var ang := []
	for j in na:
		ang.append(TAU * float(j) / na - PI * 0.5)
	var rings := []
	for z: float in zs:
		var ring := []
		for j in na:
			ring.append(head_point(z, ang[j]))
		rings.append(ring)
	b.group()
	loft(b, rings, func(_i: int, _j: int) -> Color: return axis_col(Vector3(0, 0.15, 1)),
			func(i: int, j: int) -> Vector2:
				# the palate (inside the mouth, under the skull between the teeth)
				var s := sin(ang[j])
				return Vector2(smoothstep(-0.55, -0.85, s) * smoothstep(-0.01, 0.03, float(zs[i])), 0.0))
	# the eyes: amber orbs deep in the sockets
	b.paint(Color.WHITE, P_EYE)
	for s: float in [-1.0, 1.0]:
		var c := eye_c()
		c.x *= s
		b.group()
		b.blob(c, 8, 12, func(d: Vector3) -> Vector3: return d * Vector3(EYE_R, EYE_R * 0.85, EYE_R * 0.8))
	_upper_teeth(b)
	for i in b.v.size():
		b.v[i] = tilt(b.v[i])
	_cache["head"] = finish(b.commit())
	return _cache["head"]


# Wooden peg teeth: three short cheek pegs a side tucked up behind the jaw (seen when it drops), and a long thorn of a
# fang a side hanging outside the lower jaw, the left one chipped.
static func _upper_teeth(b) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7321
	for s: float in [-1.0, 1.0]:
		for k in 3:
			var z := lerpf(0.02, 0.09, k / 2.0) + rng.randf_range(-0.006, 0.006)
			var root := Vector3(_c(WID, z) * 0.6 * s, _c(BOT, z) + 0.008, z)
			var tip := root + Vector3(rng.randf_range(-0.002, 0.002), -0.016 * rng.randf_range(0.8, 1.15), rng.randf_range(-0.002, 0.003))
			branch(b, [root, root.lerp(tip, 0.5), tip], 3, 6, func(t: float) -> float: return 0.0058 * (1.0 - 0.35 * t * t) * sqrt(maxf(1.0 - pow(t, 6.0), 0.05)), P_TOOTH, 0.45)
		var fz := 0.142
		var root := Vector3(_c(WID, fz) * 0.98 * s, _c(BOT, fz) + 0.01, fz)
		var len := 0.036 if s < 0.0 else 0.029
		var pts := [root, root + Vector3(0.003 * s, -len * 0.5, 0.001), root + Vector3(0.0055 * s, -len, -0.004)]
		branch(b, pts, 6, 7, func(t: float) -> float: return 0.0062 * (1.0 - 0.75 * pow(t, 1.4)) * sqrt(maxf(1.0 - pow(t, 8.0), 0.12)), P_TOOTH, 0.6)


# ---------------- the lower jaw (rigid on the head bone; hinged by MouthRig) ----------------

static func jaw_point(z: float, a: float) -> Vector3:
	var top := _c(BOT, z) + 0.006
	var bot := _c(JAW_BOT, z)
	var w := _c(JAW_W, z)
	var c := cos(a)
	var s := sin(a)
	var e := 5.0 if s > 0.0 else 3.0
	var x := signf(c) * pow(absf(c), 2.0 / e) * w
	var y := top + 0.004 * pow(absf(s), 2.0 / e) if s > 0.0 else top - (top - bot) * pow(absf(s), 2.0 / e)
	# the floor of the mouth sunk between the tooth rows
	var xn := absf(x) / maxf(w, 0.001)
	y -= 0.012 * smoothstep(0.2, 0.6, s) * smoothstep(0.0, 0.05, z) * smoothstep(0.18, 0.15, z) * (1.0 - smoothstep(0.55, 0.8, xn))
	# a soft U at the chin, a knob under it, a ridge along the lower edge
	y -= 0.005 * g(z - 0.16, 0.025) * smoothstep(0.0, -0.6, s) * g(x, 0.025)
	x += signf(x) * 0.0035 * g(s + 0.55, 0.25) * smoothstep(0.0, 0.1, z)
	var p := Vector3(x, y, z)
	p += Vector3(signf(x) * 0.3, -0.6, 0.0).normalized() * 0.004 * (vn(p * 40.0 + Vector3(7, 0, 0)) - 0.5) * smoothstep(0.2, -0.3, s)
	var tb := clampf((z - JAW_Z0) / 0.03, 0.0, 1.0)
	var tf := clampf((JAW_Z1 - z) / 0.025, 0.0, 1.0)
	var k := sqrt(maxf(1.0 - (1.0 - tb) * (1.0 - tb), 0.0)) * sqrt(maxf(1.0 - (1.0 - tf) * (1.0 - tf), 0.0))
	var cy := (top + bot) * 0.5
	return Vector3(p.x * k, cy + (p.y - cy) * k, z)


static func jaw_mesh() -> ArrayMesh:
	if _cache.has("jaw"):
		return _cache["jaw"]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(Color.WHITE, P_SKULL)
	var zs := spread(32, JAW_Z0, JAW_Z1, func(z: float) -> float: return 1.0 + 1.2 * g(z - JAW_Z1, 0.03) + 0.8 * g(z - JAW_Z0, 0.03))
	var na := 36
	var ang := []
	for j in na:
		ang.append(TAU * float(j) / na - PI * 0.5)
	var rings := []
	for z: float in zs:
		var ring := []
		for j in na:
			ring.append(jaw_point(z, ang[j]))
		rings.append(ring)
	b.group()
	loft(b, rings, func(_i: int, _j: int) -> Color: return axis_col(Vector3(0, -0.1, 1)),
			func(i: int, j: int) -> Vector2:
				var s := sin(ang[j])
				return Vector2(smoothstep(0.45, 0.85, s) * smoothstep(0.98, 0.8, absf(cos(ang[j]))) * smoothstep(-0.03, 0.01, float(zs[i])) * smoothstep(0.19, 0.155, float(zs[i])), 0.0))
	# lower pegs along its top edge (behind the upper row when shut)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7333
	for s: float in [-1.0, 1.0]:
		for k in 4:
			var u := float(k) / 3.0
			var z := lerpf(0.03, 0.12, u) + rng.randf_range(-0.005, 0.005)
			var w := _c(JAW_W, z) * 0.6
			var root := Vector3(w * s, _c(BOT, z) - 0.009, z)
			var len := lerpf(0.009, 0.011, u) * rng.randf_range(0.8, 1.2)
			var tip := root + Vector3(rng.randf_range(-0.002, 0.002), len, rng.randf_range(-0.002, 0.002))
			branch(b, [root, root.lerp(tip, 0.5), tip], 3, 6, func(t: float) -> float: return 0.0052 * (1.0 - 0.3 * t * t) * sqrt(maxf(1.0 - pow(t, 6.0), 0.05)), P_TOOTH, 0.45)
	for i in b.v.size():
		b.v[i] = tilt(b.v[i])
	_cache["jaw"] = finish(b.commit_rigid())
	return _cache["jaw"]


# ---------------- the neck: the figure's, barked, with root cords up it into the skull ----------------

static func neck_mesh() -> ArrayMesh:
	if _cache.has("neck"):
		return _cache["neck"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(axis_col(Vector3.UP), P_BARK)
	var rings := []
	for i in 16:
		var y := lerpf(1.84, 2.075, float(i) / 15.0)
		var ring := []
		for j in 30:
			var a := TAU * j / 30.0
			var r := K.curve(M.NECK, minf(y, 2.04)) + 0.004 * smoothstep(1.86, 1.94, y)
			# its top goes up under the skull behind the mouth (the front pulled back), so nothing of it stands in the
			# mouth when the jaw drops
			var up := smoothstep(1.95, 2.03, y)
			var zc := M.neck_zc(y) - 0.022 * up
			var kf := lerpf(1.0, 0.35, up) if sin(a) > 0.0 else 1.0
			# (and its back goes on up into the back of the tipped skull, no notch under the brain-case)
			var bk := maxf(-sin(a), 0.0) * smoothstep(1.97, 2.075, y)
			ring.append(Vector3(cos(a) * r * (1.0 + 0.1 * bk), y + 0.045 * bk, sin(a) * r * 1.05 * kf + zc - 0.018 * bk))
		rings.append(ring)
	b.group()
	b.tube(rings, false)
	# root cords: up the sides and back of the neck from the shoulders into the skull's underside
	for k in 5:
		var a: float = [-0.35, -1.0, -(PI - 1.0), -(PI - 0.35), PI * 0.62][k]
		var pts := []
		for s in 5:
			var t := float(s) / 4.0
			var y := lerpf(1.83, 2.06, t)
			var aa := a + 0.35 * t * (1.0 if k % 2 == 0 else -1.0)
			var r := K.curve(M.NECK, minf(y, 2.04)) + 0.001 - 0.008 * (1.0 - sin(PI * clampf(t * 1.15, 0.0, 1.0)))
			pts.append(Vector3(cos(aa) * r, y, sin(aa) * r * 1.05 + M.neck_zc(y) - 0.022 * smoothstep(1.95, 2.03, y)))
		b.use(M.rule())
		branch(b, pts, 14, 8, func(t: float) -> float: return 0.0105 * (0.7 + 0.3 * sin(PI * t)) * (1.0 + 0.12 * g(t - 0.55, 0.08)), P_BARK, 0.42 + 0.03 * k, true)
	_cache["neck"] = finish(b.commit())
	return _cache["neck"]


# ---------------- the crown: antlers ----------------

# Great branching antlers of bone-pale wood from the top of the skull, up, out and back, the tips curling forward:
# a brow tine forward over the eyes, two tines up off each beam and one back. Moss on their tops; a mushroom sprouting
# from the right beam, two bracket fungi on the left one, and a beetle climbing it. Built for his head and fitted to
# whatever head the hull describes (scaled to its width, set on its top), as Krampus's horns are.
static func crown(hull_pts: PackedVector3Array, mat: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "EarthAntlers"
	var mi := MeshInstance3D.new()
	mi.name = "Antlers"
	mi.mesh = crown_mesh()
	mi.material_override = mat
	var own := hull()
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull_pts:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := hs / hs0 if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	n.add_child(mi)
	return n


# the left beam, as if on the level skull (model space at rest; the right mirrors it, with its own wobble); the
# whole antler moves with the skull's top when it is tipped (CROWN_SHIFT)
const BEAM := [Vector3(0.046, 2.215, -0.012), Vector3(0.09, 2.285, -0.04), Vector3(0.16, 2.355, -0.075), Vector3(0.235, 2.44, -0.08),
		Vector3(0.285, 2.54, -0.05), Vector3(0.29, 2.63, 0.005), Vector3(0.262, 2.69, 0.055)]


static func _wob(side: float, p: Vector3, t: float) -> Vector3:
	return p + Vector3(vn(p * 18.0 + Vector3(side * 5.0, 0, 0)) - 0.5, vn(p * 18.0 + Vector3(0, 3.0, side)) - 0.5, vn(p * 18.0 + Vector3(1, 0, 7.0)) - 0.5) * 0.024 * t


static func beam_point(side: float, t: float) -> Vector3:
	if not _cache.has("beam"):
		_cache["beam"] = K.spline(BEAM, 60)
	var path: Array = _cache["beam"]
	var f := clampf(t, 0.0, 1.0) * (path.size() - 1)
	var i := mini(int(f), path.size() - 2)
	var p: Vector3 = (path[i] as Vector3).lerp(path[i + 1], f - i)
	var shift := tilt(BEAM[0]) - (BEAM[0] as Vector3)
	return _wob(side, Vector3(p.x * side, p.y, p.z), t) + shift


static func beam_r(t: float) -> float:
	return lerpf(0.034, 0.0085, pow(t, 0.8)) * (1.0 + 0.3 * g(t, 0.07))


static func crown_mesh() -> ArrayMesh:
	if _cache.has("crown"):
		return _cache["crown"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	for s: float in [-1.0, 1.0]:
		var pts := []
		for i in 11:
			pts.append(beam_point(s, float(i) / 10.0))
		branch(b, pts, 44, 12, func(t: float) -> float: return beam_r(t) * (1.0 + 0.08 * sin(t * 37.0 + s)), P_ANTLER, 0.5)
		# the tines: [where on the beam, direction, length, root radius]
		var tines := [[0.13, Vector3(0.3 * s, 0.5, 1.0), 0.115, 0.0145], [0.42, Vector3(0.12 * s, 1.0, 0.6), 0.145, 0.0145],
				[0.62, Vector3(0.8 * s, 0.6, -0.45), 0.095, 0.0115], [0.8, Vector3(-0.25 * s, 1.0, 0.3), 0.085, 0.0105]]
		if s < 0.0:
			tines[3] = [0.78, Vector3(0.45 * s, 1.0, 0.1), 0.09, 0.0105]
		for tn in tines:
			var t0: float = tn[0]
			var root := beam_point(s, t0)
			var d: Vector3 = (tn[1] as Vector3).normalized()
			var len: float = tn[2]
			var tp := []
			for i in 5:
				var t := float(i) / 4.0
				# (curling up toward the tip, like a branch reaching for light)
				tp.append(_wob(s, root - d * beam_r(t0) * 0.5 + d * len * t + Vector3(0, 0.25, 0) * len * t * t, t * 0.6))
			var r0: float = tn[3]
			branch(b, tp, 12, 8, func(t: float) -> float: return lerpf(r0, 0.0035, pow(t, 0.9)) * (1.0 + 0.35 * g(t, 0.12)), P_ANTLER, 0.55)
		# moss growing on the beam's top: lumpy cushions off-centre on it (never a ring round it)
		b.paint(Color(0.5, 0.5, 0.5, 0.5), P_MOSS)
		for tt: float in [0.36, 0.6]:
			var c := beam_point(s, tt)
			var tg := (beam_point(s, tt + 0.03) - beam_point(s, tt - 0.03)).normalized()
			var upn := (Vector3.UP - tg * tg.y).normalized()
			var rr := beam_r(tt)
			var sd := tg.cross(upn).normalized()
			var cc := c + upn * rr * 0.55
			b.group()
			b.blob(cc, 5, 9, func(dd: Vector3) -> Vector3:
				var lump := 1.0 + 0.35 * (vn(dd * 3.0 + cc * 50.0) - 0.5)
				var yy := dd.y * rr * (0.75 if dd.y > 0.0 else 0.3)
				return (tg * dd.z * rr * 1.9 + sd * dd.x * rr * 1.05 + upn * yy) * lump)
	# the right beam: a mushroom sprouting off its top between the tines, a second little one beside it
	var mt := 0.52
	var mp := beam_point(-1.0, mt)
	mushroom(b, mp + Vector3(0, beam_r(mt) * 0.7, 0), Vector3(-0.15, 1.0, 0.1), 0.055, 0.0068, 0.026, Color("#b5532a"), Vector3(-0.08, 0, 0.05))
	mushroom(b, mp + Vector3(0.008, beam_r(mt) * 0.55, -0.014), Vector3(0.1, 1.0, -0.2), 0.03, 0.0045, 0.014, Color("#c4692f"))
	# the left beam: two bracket fungi stepping up its outside
	for k in 2:
		var t := 0.22 + 0.1 * k
		var c := beam_point(1.0, t)
		var out := Vector3(1.0, 0.0, -0.3).normalized()
		_bracket(b, c + out * beam_r(t) * 0.55, out, 0.032 - 0.008 * k, Color("#9c7a4a"))
	# a beetle climbing the left beam, on its front just above the brow tine
	var bt := 0.27
	var bp := beam_point(1.0, bt)
	var tang := (beam_point(1.0, bt + 0.02) - beam_point(1.0, bt - 0.02)).normalized()
	var onn := Vector3(0.2, 0.3, 1.0).normalized()
	onn = (onn - tang * onn.dot(tang)).normalized()
	_beetle(b, bp + onn * (beam_r(bt) * 0.92 + 0.004), onn, tang)
	# into head-bone space (the rest positions and normals the shader reads stay in model space)
	_cache["crown"] = to_space(finish(b.commit_rigid()), to_bone)
	return _cache["crown"]


# A bracket fungus: a half-disc shelf standing out from the bark, a rounded top with growth rings, a flat pale underside.
static func _bracket(b, c: Vector3, out: Vector3, r: float, col: Color) -> void:
	var side := out.cross(Vector3.UP).normalized()
	var rows := []
	var nr := 4
	for i in nr + 1:
		var f := float(i) / nr
		var row := []
		for j in 9:
			var a := PI * float(j) / 8.0 - PI * 0.5
			var rr := r * f * (1.0 + 0.06 * sin(a * 5.0))
			row.append(c - out * r * 0.3 + (out * cos(a) + side * sin(a)) * rr + Vector3.UP * r * 0.35 * (1.0 - f * f))
		rows.append(row)
	b.group()
	b.paint(col, P_CAP)
	b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3.UP + out * 0.2)
	var under := []
	for i in 2:
		var row := []
		for j in 9:
			var a := PI * float(j) / 8.0 - PI * 0.5
			var rr := r * (1.0 if i == 1 else 0.0)
			row.append(c - out * r * 0.3 + (out * cos(a) + side * sin(a)) * rr - Vector3.UP * 0.004)
		under.append(row)
	b.group()
	b.paint(Color("#e2d3b0"), P_STEM)
	b.grid(under, func(_p: Vector3) -> Vector3: return Vector3.DOWN)


# A beetle: a domed, iridescent shell split down the back, a small head, six little legs gripping the bark.
static func _beetle(b, c: Vector3, n: Vector3, fwd: Vector3) -> void:
	var sd := fwd.cross(n).normalized()
	b.paint(Color.WHITE, P_BEETLE)
	b.group()
	b.blob(c, 7, 12, func(d: Vector3) -> Vector3:
		# d: x across, y up (normal), z along; built in the beetle's frame
		var q := Vector3(d.x * 0.0105, maxf(d.y, -0.3) * 0.0075, d.z * 0.016)
		return sd * q.x + n * q.y + fwd * q.z)
	b.group()
	var hc := c + fwd * 0.017 - n * 0.002
	b.blob(hc, 5, 8, func(d: Vector3) -> Vector3: return sd * d.x * 0.0058 + n * d.y * 0.0045 + fwd * d.z * 0.0055)
	b.paint(Color("#120c08"), P_CLAW)
	for s: float in [-1.0, 1.0]:
		for k in 3:
			var at := c + fwd * lerpf(0.009, -0.009, k / 2.0) - n * 0.003 + sd * s * 0.008
			var knee := at + sd * s * 0.008 + n * 0.003 + fwd * lerpf(0.004, -0.004, k / 2.0)
			var foot := knee + sd * s * 0.004 - n * 0.008 + fwd * lerpf(0.006, -0.006, k / 2.0)
			branch(b, [at, knee, foot], 3, 4, func(_t: float) -> float: return 0.0013, P_CLAW, 0.5)
	# feelers
	for s: float in [-1.0, 1.0]:
		var at := hc + fwd * 0.004 + sd * s * 0.003
		branch(b, [at, at + fwd * 0.008 + sd * s * 0.004 + n * 0.003, at + fwd * 0.014 + sd * s * 0.009 + n * 0.002], 4, 4,
				func(_t: float) -> float: return 0.0009, P_CLAW, 0.5)


# ---------------- the material ----------------

static func material() -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	return K.material("elemental_earth", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


# A material of one body's own, the same shader and values (the mouth's glow brightens on it alone).
static func own(shared: ShaderMaterial) -> ShaderMaterial:
	var o := ShaderMaterial.new()
	o.shader = shared.shader
	for u in shared.shader.get_shader_uniform_list():
		o.set_shader_parameter(u["name"], shared.get_shader_parameter(u["name"]))
	return o


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


# The knots in his bark (the shader's grain flows round them): on his trunk and thighs, clear of the stones, as
# "vec4(centre, radius), ..." at rest on the body (built on the figure, moved by the body's bulk).
static func _knots() -> String:
	var body = load("res://scripts/tall/elemental_earth.gd")
	var pts := [[M.torso_out(1.27, PI * 0.5 + 0.3, 0.0, 0.0), 0.02], [M.torso_out(1.2, 0.25, 0.0, 0.0), 0.018],
			[M.torso_out(1.45, -PI * 0.5 - 0.55, 0.0, 0.0), 0.024], [M.leg_point(-1.0, 0.86, 0.35, 0.0), 0.022],
			[M.leg_point(1.0, 0.97, -0.35, 0.0), 0.018], [M.leg_point(1.0, 0.42, PI - 0.4, 0.0), 0.016],
			[M.leg_point(-1.0, 0.75, PI * 0.5 + 0.9, 0.0), 0.017]]
	var out := []
	for e in pts:
		var p: Vector3 = body.bulk(e[0])
		out.append("vec4(%.5f, %.5f, %.5f, %.4f)" % [p.x, p.y, p.z, e[1]])
	return ", ".join(out)


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var code := SHADER.replace("$EYEL", _v3(eye_c())).replace("$EYE", _v3(tilt(eye_c()))).replace("$TILT", "%.5f" % TILT).replace("$HINGE", _v3(tilt(HINGE))).replace("$HEADC", _v3(PIVOT)).replace("$KNOTS", _knots()) + NOISE + FRAG
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 bark_col; uniform vec3 bark_dark_col; uniform vec3 bark_light_col; uniform vec3 root_col;
uniform vec3 moss_col; uniform vec3 moss_light_col; uniform vec3 lichen_col; uniform vec3 lichen_warm_col;
uniform vec3 stone_col; uniform vec3 stone_dark_col; uniform vec3 skull_col; uniform vec3 skull_dark_col;
uniform vec3 eye_col; uniform vec3 eye_hot_col; uniform vec3 claw_col; uniform vec3 antler_col; uniform vec3 tooth_col;
uniform vec3 mouth_col; uniform vec3 beetle_col; uniform vec3 beetle2_col; uniform vec3 cap_spot_col;
uniform float mouth_open = 0.0;   // (0 shut .. 1 his jaw dropped its widest: scripts/mouth_rig.gd, on his own copy)
varying vec3 rp;
varying vec3 rn;
varying float part;
varying vec4 vc;
varying vec2 uv2v;

const vec3 EYE = $EYE;
const vec3 EYE_L = $EYEL;
const float TILT_A = $TILT;
const vec3 HINGE = $HINGE;
const vec3 HEADC = $HEADC;
const vec4 KNOTS[7] = vec4[7]($KNOTS);

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	rn = CUSTOM1.xyz;
	vc = COLOR;
	uv2v = UV2;
}
"""

# Integer-hash noise (never the sin hash).
const NOISE := """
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
"""

const FRAG := """
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }

// a bumped normal from a height h (0..1, times k metres) by screen-space derivatives; faded out where it would alias
vec3 bump_n(vec3 n, vec3 pos, float h, float k) {
	vec3 dpx = dFdx(pos);
	vec3 dpy = dFdy(pos);
	float hx = dFdx(h);
	float hy = dFdy(h);
	vec3 r1 = cross(dpy, n);
	vec3 r2 = cross(n, dpx);
	float det = dot(dpx, r1);
	vec3 gr = sign(det) * (hx * r1 + hy * r2);
	return normalize(abs(det) * n - k * gr);
}

// the level-built skull's space (the skull is tipped nose-down by TILT about HEADC after it is built)
vec3 untilt(vec3 p) {
	vec3 q = p - HEADC;
	float c = cos(TILT_A);
	float s = sin(TILT_A);
	return HEADC + vec3(q.x, q.y * c + q.z * s, -q.y * s + q.z * c);
}

// One furrow family. x counts furrows across the grain (a smooth coordinate: never a noise's level line; furrows sit
// at whole x), al is metres along it. Each furrow has its own width, swelling and thinning along it.
float furrows(float x, float al, float sc, float wlo, float whi, out float fis) {
	float fid = floor(x + 0.5);
	float e = abs(x - fid) * 2.0;
	float wd = mix(wlo, whi, hi(ivec3(int(fid), 7, 3))) * (0.45 + 1.1 * n3(vec3(fid * 1.7, al * 6.0 * sc, 0.5)));
	float aa = clamp(fwidth(x) * 1.4, 0.0, 1.0);
	float fu = 1.0 - smoothstep(0.0, wd + 0.1 + 0.5 * aa, e);
	float h = smoothstep(0.0, wd * 2.0 + 0.3, e);
	fis = mix(fu, 0.3, aa);
	return mix(h, 0.62, aa);
}

// Wood grain across x: unevenly spaced fine lines that run out and start again (so they seem to end and merge), and
// among them a few deep, wide furrows that come and go along their length. Returns the height; fis how much furrow.
float grain(float x, float al, float sc, out float fis) {
	x += 0.9 * (n3(vec3(x * 0.45, al * 3.0 * sc, 3.0)) - 0.5);
	float ff;
	float hf = furrows(x, al, sc, 0.07, 0.2, ff);
	float vis = smoothstep(0.3, 0.62, n3(vec3(floor(x + 0.5) * 2.3, al * 4.0 * sc, 1.0)));
	float xc = x / 3.3 + 0.4 * (n3(vec3(x * 0.12, al * 1.5 * sc, 7.0)) - 0.5);
	float fc;
	float hc = furrows(xc, al * 0.6, sc, 0.05, 0.2, fc);
	float cid = floor(xc + 0.5);
	float deep = smoothstep(0.35, 0.8, hi(ivec3(int(cid), 3, 17))) * (0.35 + 0.65 * n3(vec3(cid * 3.1, al * 2.5 * sc, 4.0)));
	fis = max(ff * vis * 0.62, fc * deep);
	return 1.0 - (1.0 - hf) * vis * 0.35 - (1.0 - hc) * deep * 0.8;
}

// bark along the axis T (n: the rest normal): the grain counted across T by the distance along whichever direction
// across T lies most along the surface here (the two blended where they hand over), drifting with a slow warp, and
// (knots) flowing round the knots on his trunk and thighs, each an oval eye with rings in it.
float bark_h(vec3 p, vec3 T, vec3 n, float sc, bool knots, out float fis) {
	vec3 R = normalize(mix(vec3(0.0, 0.0, 1.0), vec3(1.0, 0.0, 0.0), smoothstep(0.55, 0.85, abs(T.z))));
	vec3 B1 = normalize(cross(T, R));
	vec3 B2 = cross(T, B1);
	float al = dot(p, T);
	float wp = (n3(p * 3.0 * sc) - 0.5) * 0.05 + (n3(p * 9.0 * sc + vec3(3.0)) - 0.5) * 0.014;
	float u1 = dot(p, B1) + wp;
	float u2 = dot(p, B2) + wp;
	float kd = 9.0;
	if (knots) {
		for (int k = 0; k < 7; k++) {
			vec3 dv = p - KNOTS[k].xyz;
			float r = KNOTS[k].w;
			float dl = dot(dv, T);
			vec3 dq = dv - T * dl;
			float dqs = length(dq);
			if (dqs < r * 5.0 && abs(dl) < r * 8.0) {
				float infl = exp(-pow(dl / (r * 2.6), 2.0)) * exp(-pow(dqs / (r * 2.4), 2.0));
				float a1 = dot(dq, B1);
				float a2 = dot(dq, B2);
				u1 += sign(a1) * r * 0.9 * infl * (1.0 - exp(-abs(a1) / r * 4.0));
				u2 += sign(a2) * r * 0.9 * infl * (1.0 - exp(-abs(a2) / r * 4.0));
				kd = min(kd, length(vec2(dqs / r, dl / (r * 1.7))));
			}
		}
	}
	float F = 34.0 * sc;
	float f1;
	float f2;
	float h1 = grain(u1 * F, al, sc, f1);
	float h2 = grain(u2 * F + 0.37, al + 0.31, sc, f2);
	float a1 = dot(n, B2);
	float a2 = dot(n, B1);
	float k = smoothstep(0.3, 0.7, a1 * a1 / max(a1 * a1 + a2 * a2, 1e-4));
	fis = mix(f2, f1, k);
	float h = mix(h2, h1, k);
	// a knot's eye: dark, ringed, sunk, a raised lip round it
	float eye = 1.0 - smoothstep(0.8, 1.05, kd);
	float rings = 0.5 + 0.5 * cos(kd * 17.0);
	fis = mix(fis, clamp(0.3 + 0.45 * (1.0 - kd) + 0.25 * rings, 0.0, 1.0), eye);
	h = mix(h, 0.2 + 0.3 * rings, eye) + 0.3 * exp(-pow((kd - 1.1) / 0.18, 2.0));
	return h;
}

// moss where it would grow: soft patches, mostly on what faced up at rest
float moss_at(vec3 p, vec3 nr, float amount) {
	float m = n3(p * 5.5 + vec3(11.0, 3.0, 5.0)) * 0.65 + n3(p * 15.0) * 0.35;
	m += 0.42 * smoothstep(0.1, 0.8, nr.y) + amount;
	return smoothstep(0.86, 0.96, m);
}

void fragment() {
	vec3 c = vec3(0.5);
	float rough = 0.85;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	float h = 0.0;
	float bk = 0.0;
	vec3 T = normalize(vc.rgb * 2.0 - 1.0);
	float tone = 0.8 + 0.4 * vc.a;
	if (part < 1.5 || (part > 6.5 && part < 7.5) || (part > 9.5 && part < 10.5)) {
		// woody: the body's bark, the roots, the skull, the antlers
		bool skull = part > 6.5 && part < 7.5;
		bool antler = part > 9.5;
		bool root = part > 0.5 && part < 1.5;
		vec3 lv = untilt(rp);
		vec3 ln = untilt(rn + HEADC) - HEADC;
		float fis;
		if (skull) {
			// the skull's grain: lines counted round its long axis, so they run forward along the muzzle and back over
			// the brain-case, closing in toward the muzzle's tip (the seam where the count wraps is underneath)
			vec3 lq = lv - vec3(0.0, 2.14 - 0.17 * max(lv.z, 0.0), 0.0);
			float ang = atan(lq.x, lq.y);
			float wp = (n3(lv * 8.0) - 0.5) * 0.7 + (n3(lv * 22.0 + vec3(2.0)) - 0.5) * 0.35;
			h = grain(ang / 6.2831853 * 24.0 + wp, lv.z, 1.4, fis);
			// (faded where the count closes in on the axis: the muzzle's tip and the back of the brain-case)
			float fade = smoothstep(0.07, 0.14, lv.z) + smoothstep(-0.07, -0.11, lv.z);
			fis *= 1.0 - fade;
			h = mix(h, 0.62, fade);
		} else {
			if (!antler && !root && rp.y > 1.3) {
				T = normalize(mix(vec3(0.0, 1.0, 0.0), T, smoothstep(0.19, 0.33, abs(rp.x))));
			}
			h = bark_h(rp, T, rn, antler ? 2.0 : (root ? 1.5 : 1.0), !antler && !root, fis);
		}
		vec3 base = skull ? skull_col : (antler ? antler_col : (root ? root_col : bark_col));
		vec3 dark = skull ? skull_dark_col : bark_dark_col;
		// tone mottled only gently
		float vr = n3(rp * 3.5 + vec3(2.0, 7.0, 1.0)) * 0.7 + n3(rp * 11.0) * 0.3;
		c = base * tone * (0.88 + 0.2 * vr);
		// weathered pale on the ridges, dark down the furrows, moss creeping along the furrows in places
		c = mix(c, skull ? vec3(0.8, 0.77, 0.7) : bark_light_col, smoothstep(0.45, 1.0, h) * (skull ? 0.06 : 0.3));
		c = mix(c, dark, fis * (skull ? 0.36 : (antler ? 0.35 : 0.62)));
		if (skull) {
			// weathered: a soft blotchy bleaching, a little darker where it was sheltered
			c *= 0.86 + 0.22 * n3(lv * 28.0 + vec3(4.0)) * (0.7 + 0.3 * n3(lv * 90.0)) + 0.06 * smoothstep(0.2, 0.8, ln.y);
		}
		float crev = smoothstep(0.5, 0.72, n3(rp * 7.0 + vec3(9.0, 2.0, 4.0))) * (skull || antler ? 0.25 : 1.0);
		c = mix(c, moss_col * 0.6, fis * crev * 0.85);
		bk = skull ? 0.0009 : (antler ? 0.0012 : 0.0038);
		float mamt = skull ? -0.3 : (antler ? -0.1 : (root ? -0.06 : 0.03));
		if (skull) {
			// soot deep in the sockets, lit amber by the eyes; the nasal slits dark; the mouth's inside dark, glowing as
			// it opens
			vec3 ea = vec3(abs(lv.x), lv.y, lv.z);
			float de = length((ea - EYE_L) * vec3(1.0, 1.25, 1.0));
			float sock = 1.0 - smoothstep(0.014, 0.034, de);
			c = mix(c, skull_dark_col * 0.3, sock);
			emit += lin(eye_col) * pow(1.0 - smoothstep(0.008, 0.032, de), 2.0) * 0.45;
			float sx = mix(0.021, 0.011, clamp((lv.z - 0.125) / 0.065, 0.0, 1.0));
			float sl = (1.0 - smoothstep(0.0022, 0.0042, abs(ea.x - sx))) * smoothstep(0.128, 0.138, lv.z) * smoothstep(0.19, 0.18, lv.z)
					* smoothstep(0.2, 0.5, ln.y);
			c = mix(c, skull_dark_col * 0.2, sl);
			float mo = uv2v.x;
			c = mix(c, mouth_col, mo);
			emit += lin(eye_col) * mo * mouth_open * 0.9 * (0.75 + 0.25 * sin(TIME * 2.3));
			bk *= 1.0 - max(mo, sock);
			// moss on the back of the brain-case
			mamt += 0.35 * smoothstep(-0.02, -0.08, lv.z - (lv.y - 2.2) * 0.3);
		}
		if (antler) {
			// darker and rough at the burr, polished pale toward the tips
			float tip = uv2v.x;
			c = mix(c * 0.62, c * 1.1, smoothstep(0.0, 0.45, tip));
			rough = mix(0.8, 0.45, tip);
			mamt += 0.1 * (1.0 - tip);
		}
		float m = moss_at(rp, rn, mamt);
		// lichen: little crusty rosettes, in colonies (pale green-grey, and orange ones nearer the moss)
		float col1 = smoothstep(0.5, 0.75, n3(rp * 6.0 + vec3(5.0, 0.0, 2.0)));
		float col2 = smoothstep(0.62, 0.8, n3(rp * 5.0 + vec3(3.0, 1.0, 8.0))) * (skull ? 0.4 : 1.0);
		float lich = smoothstep(0.64, 0.72, n3(rp * 150.0 + vec3(5.0))) * col1 * (1.0 - fis) * (1.0 - m);
		float lw = smoothstep(0.66, 0.74, n3(rp * 130.0 + vec3(1.0, 9.0, 4.0))) * col2 * (1.0 - fis) * (1.0 - m);
		c = mix(c, lichen_col * (0.85 + 0.3 * n3(rp * 300.0)), lich * 0.5);
		c = mix(c, lichen_warm_col * (0.8 + 0.3 * n3(rp * 260.0)), lw * 0.5);
		h += 0.25 * max(lich, lw);
		vec3 mc = mix(moss_col, moss_light_col, n3(rp * 220.0) * 0.55 + 0.45 * n3(rp * 37.0));
		mc *= 0.72 + 0.4 * n3(rp * 900.0);
		// (the moss's edge fringed, not a sharp line)
		m *= smoothstep(0.2, 0.6, n3(rp * 300.0) + m * 0.8);
		c = mix(c, mc, m);
		h = mix(h, 1.2 + 0.4 * n3(rp * 600.0), m);
		rough = mix(rough, 1.0, m);
	} else if (part < 2.5) {
		// stone shards: speckled grey granite, flat faces, crusted with lichen
		float sp = n3(rp * 160.0);
		c = vc.rgb * 2.0 * stone_col * (0.82 + 0.3 * n3(rp * 18.0));
		c = mix(c, stone_dark_col, smoothstep(0.62, 0.75, sp) * 0.7);
		c = mix(c, vec3(0.88, 0.88, 0.86), smoothstep(0.8, 0.86, n3(rp * 230.0 + vec3(4.0))) * 0.5);
		float lich = smoothstep(0.72, 0.76, n3(rp * 70.0 + vec3(5.0))) * smoothstep(0.4, 0.7, n3(rp * 8.0));
		c = mix(c, mix(lichen_col, lichen_warm_col, step(0.65, n3(rp * 9.0))), lich * 0.65);
		float m = smoothstep(0.75, 0.85, n3(rp * 9.0) + 0.45 * rn.y - 0.4 * uv2v.x);
		c = mix(c, moss_col * (0.8 + 0.4 * n3(rp * 300.0)), m);
		h = 0.4 * n3(rp * 90.0) + 0.6 * lich;
		bk = 0.0008;
		rough = mix(0.78, 0.95, max(lich, m));
		spec = 0.3;
	} else if (part < 3.5) {
		// moss cushions: soft and fuzzy, lighter tips, a few darker hollows, little sporophytes catching the light
		float f = n3(rp * 260.0);
		c = mix(moss_col, moss_light_col, 0.25 + 0.6 * n3(rp * 45.0)) * (0.62 + 0.55 * f);
		c *= tone;
		float spore = smoothstep(0.86, 0.9, n3(rp * 520.0 + vec3(9.0)));
		c = mix(c, vec3(0.75, 0.55, 0.25), spore * 0.6);
		h = f * 0.7 + 0.3 * n3(rp * 900.0);
		bk = 0.0025;
		rough = 1.0;
		spec = 0.15;
	} else if (part < 4.5) {
		// mushroom caps: their own colour, cream spots on top, darker toward the middle; glossy, a little translucent
		c = vc.rgb * (0.85 + 0.25 * n3(rp * 60.0));
		float spot = smoothstep(0.74, 0.78, n3(rp * 140.0 + vec3(3.0)));
		float under = smoothstep(-0.1, -0.45, rn.y);
		spot *= 1.0 - under;
		c = mix(c, cap_spot_col, spot * 0.85);
		c *= 0.8 + 0.25 * n3(rp * 300.0);
		// underneath: pale gills
		vec3 gill = vec3(0.85, 0.78, 0.62) * (0.7 + 0.3 * n3(rp * vec3(900.0, 40.0, 900.0)));
		c = mix(c, gill, under);
		rough = 0.42;
		spec = 0.45;
		h = spot;
		bk = 0.0006;
		BACKLIGHT = lin(vc.rgb) * 0.25;
	} else if (part < 5.5) {
		// stems and gills: pale, fibrous, fine lines
		c = vc.rgb * (0.85 + 0.2 * n3(rp * 400.0));
		h = n3(rp * 700.0);
		bk = 0.0004;
		rough = 0.8;
	} else if (part < 6.5) {
		// the eyes: amber, hot at the heart, a slow flicker like a lantern
		float f = smoothstep(0.3, 0.95, dot(NORMAL, VIEW));
		c = mix(eye_col, eye_hot_col, f);
		float fl = 0.88 + 0.12 * sin(TIME * 3.1) * sin(TIME * 1.7 + 1.0);
		emit = lin(c) * 2.4 * fl;
		c *= 0.4;
		rough = 0.2;
	} else if (part < 8.5) {
		// teeth: worn wooden pegs
		c = tooth_col * (0.8 + 0.3 * n3(rp * 120.0));
		c *= mix(0.55, 1.0, smoothstep(0.0, 0.5, uv2v.x));
		rough = 0.6;
		emit += lin(eye_col) * mouth_open * 0.05;
	} else if (part < 9.5) {
		// thorn claws: dark, glossy, a little lighter at the root
		c = claw_col * mix(1.9, 0.8, smoothstep(0.0, 0.6, uv2v.x)) * (0.85 + 0.3 * n3(rp * 200.0));
		rough = 0.28;
		spec = 0.6;
	} else if (part < 11.5) {
		// the beetle: an iridescent shell, green to violet with the angle
		float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		c = mix(beetle_col, beetle2_col, smoothstep(0.2, 0.9, fr));
		c = mix(c, vec3(0.9, 0.75, 0.2), smoothstep(0.85, 1.0, fr) * 0.4);
		rough = 0.22;
		spec = 0.8;
		metal = 0.45;
	} else {
		// a sapling's leaves: fresh green, a paler midrib
		c = vc.rgb * (0.8 + 0.3 * n3(rp * 90.0));
		c = mix(c, c * 1.5, 1.0 - smoothstep(0.0, 0.08, abs(UV.x - 0.5)));
		rough = 0.6;
		BACKLIGHT = lin(vc.rgb) * 0.4;
	}
	if (bk > 0.0) {
		NORMAL = bump_n(NORMAL, VERTEX, h, bk);
	}
	ALBEDO = lin(c);
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = emit;
}
"""
