# The Earth Elemental's head, neck and crown, and the one shader that paints all of him (elemental_earth.gd is the
# body and the wings). Dec 8 night, the four Elementals; concepts tools/previews/concepts/beasts/elem_earth_* (mood
# only). NOT the Magma Golem: no lava, no basalt. A rooted, overgrown forest-and-stone demon.
#   - the head (rebuilt Dec 13 to Ted's picture, .ted_notes/running/2026-12-13/71g8hkkedgrk.png: "fit better with the
#     rest of the body"): an upright demon's skull carved out of the body's own bark (the grain running up the face and
#     back over the crown), a heavy scowling brow over two deep sockets with amber eyes glowing in them, cheekbones
#     over hollow cheeks, an upside-down-heart nose hole, a grin of long crooked wooden teeth with the mouth glowing a
#     gentle sap-amber between them (well under the glow threshold); roots of bark sweeping up off the brow over his
#     crown and short spiky wooden tendrils flaring up like flames. The lower jaw is its own rigid piece on the head
#     bone, hinged (scripts/mouth_rig.gd drops it now and then standing about; the glow brightens as it opens).
#   - the neck: the figure's (tall_figure_m.gd's NECK, so the torso's sheath fits round it), barked, with root cords
#     running up it into the skull.
#   - the crown "antlers_earth": great branching antlers of weathered wood, moss on their tops, a little mushroom
#     sprouting from the right one, bracket fungi on the left, and a beetle climbing it (whimsy).
# Model space at rest (tall_kit.gd): the skull lofted in rows up y (as zombie_demon_head.gd's), the antlers along z.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

# Colours as seen (the shader turns them linear once).
const PALETTE := {
	"bark": "#7a6b58", "bark_dark": "#2a2119", "bark_light": "#b5a890", "root": "#8a7a64",
	"moss": "#3f5c1c", "moss_light": "#86a23a", "lichen": "#b9c2a4", "lichen_warm": "#d8892a",
	"stone": "#8b8880", "stone_dark": "#45433f", "skull": "#86705a", "skull_dark": "#22170f",
	"eye": "#ffae2a", "eye_hot": "#fff1b8", "claw": "#20150e", "antler": "#a08a6c", "tooth": "#c2b08a",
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
# (Dec 13, Ted's picture: the head rebuilt to fit the body: a demon's skull carved out of the body's own dark bark,
# upright and facing forward, the grain sweeping up off the brow and over the crown, roots and spiky wooden tendrils
# flaring up from it like flames; the old pale stag-skull muzzle is gone.) Built upright: TILT is 0 and tilt() only
# kept for the shader's untilt.
const TILT := 0.0
const PIVOT := Vector3(0.0, 2.16, 0.0)
const HINGE := Vector3(0.0, 2.072, -0.04)
const JAW_OPEN := 0.3
const ZC := 0.0
const SK_BOT := 2.03
const SK_TOP := 2.318
# the skull in rows up y: [y, half width], [y, how far the face comes forward], [y, how far the back goes back] (from
# ZC), [y, how much narrower the face is than the skull's width there] (a skull's: the brain-case widest, the face
# narrowing below the cheekbones to the upper teeth)
const SK_W := [[2.03, 0.0], [2.032, 0.03], [2.04, 0.054], [2.06, 0.07], [2.09, 0.083], [2.12, 0.097], [2.16, 0.105],
		[2.2, 0.108], [2.24, 0.104], [2.27, 0.094], [2.29, 0.079], [2.303, 0.06], [2.312, 0.04], [2.318, 0.0]]
const SK_ZF := [[2.03, 0.0], [2.032, 0.058], [2.04, 0.092], [2.06, 0.108], [2.09, 0.115], [2.13, 0.12], [2.17, 0.119],
		[2.21, 0.112], [2.25, 0.098], [2.28, 0.079], [2.3, 0.056], [2.312, 0.034], [2.318, 0.0]]
const SK_ZB := [[2.03, 0.0], [2.032, 0.04], [2.04, 0.068], [2.06, 0.09], [2.1, 0.11], [2.15, 0.122], [2.2, 0.125],
		[2.24, 0.119], [2.27, 0.105], [2.29, 0.086], [2.303, 0.062], [2.312, 0.038], [2.318, 0.0]]
const SK_N := [[2.03, 0.66], [2.07, 0.66], [2.1, 0.76], [2.13, 0.92], [2.15, 1.0], [2.32, 1.0]]
const SOCKET := Vector2(0.043, 2.166)     # the left socket's middle (face x, y)
const SOCKET_R := 0.026
const SOCKET_DEPTH := 0.04
const EYE_R := 0.0105
const NOSE_Y := 2.098                      # the nose hole's lower point
const TEETH_Y := 2.07                      # where the upper teeth come out of the face
# the lower jaw: one half of its U, hinge to chin (mirrored), and its depth and thickness
const JAW_HALF := [Vector3(0.079, 2.074, -0.036), Vector3(0.086, 2.05, -0.022), Vector3(0.085, 2.026, 0.008),
		Vector3(0.076, 2.002, 0.052), Vector3(0.056, 1.99, 0.084), Vector3(0.029, 1.985, 0.099), Vector3(0.0, 1.983, 0.103)]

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
	for i in 8:
		var y := lerpf(2.13, SK_TOP - 0.004, float(i) / 7.0)
		for j in 24:
			out.append(to_bone * _skull_pt(y, TAU * j / 24.0))
	out.append(to_bone * Vector3(0.0, SK_TOP, ZC))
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
# ---------------- the skull ----------------

static func _sp(x: float, e: float) -> float:
	return signf(x) * pow(absf(x), e)


# Its surface before the features, at height y and angle a round it (0 his left, PI/2 his front).
static func _skull_pt(y: float, a: float) -> Vector3:
	var w := _c(SK_W, y)
	var zf := _c(SK_ZF, y)
	var zb := _c(SK_ZB, y)
	var c := cos(a)
	var s := sin(a)
	var e := 2.25
	var x := _sp(c, 2.0 / e) * w
	if s > 0.0:
		x *= lerpf(1.0, _c(SK_N, y), s * s)
	return Vector3(x, y, _sp(s, 2.0 / e) * (zf if s > 0.0 else zb) + ZC)


# How far forward the plain face is at (x, y): found along its row.
static func _front(x: float, y: float) -> float:
	var lo := 0.0
	var hi := PI * 0.5
	for i in 24:
		var mid := (lo + hi) * 0.5
		if _skull_pt(y, mid).x > absf(x):
			lo = mid
		else:
			hi = mid
	return _skull_pt(y, (lo + hi) * 0.5).z


# The brow's line over a socket at |x|: dipping toward the middle (a scowl), rising at the temples.
static func brow_y(ax: float) -> float:
	return SOCKET.y + SOCKET_R * 0.95 - 0.42 * maxf(0.05 - ax, 0.0) + 0.12 * maxf(ax - 0.06, 0.0)


# The nose hole: an upside-down heart (1 inside, soft-edged), at face point (|x|, y).
static func _nose(ax: float, y: float) -> float:
	var u := (y - NOSE_Y) / 0.036
	var halfw := 0.0165 * pow(clampf(u, 0.0, 1.0), 0.55) * (1.0 - 0.35 * smoothstep(0.82, 1.05, u))
	var m := smoothstep(halfw + 0.0035, halfw - 0.0035, ax) * smoothstep(-0.06, 0.1, u) * smoothstep(1.1, 0.9, u)
	return m * (1.0 - smoothstep(0.75, 1.0, u) * exp(-pow(ax / 0.005, 2.0)))


# The face carved into a point of the plain skull: [moved point, how deep in shadow (0 .. 1), how much is mouth].
static func _features(p: Vector3) -> Array:
	var fw := smoothstep(0.02, 0.075, p.z)
	var ax := absf(p.x)
	var sx := signf(p.x) if p.x != 0.0 else 1.0
	var q := p
	var deep := 0.0
	var yb := brow_y(ax)
	# the sockets: deep bowls under the brow, their tops clipped by it
	var d := Vector2((ax - SOCKET.x) / SOCKET_R, (p.y - SOCKET.y) / (SOCKET_R * 0.92))
	var bowl := smoothstep(1.15, 0.5, d.length())
	bowl = bowl * bowl * (3.0 - 2.0 * bowl) * smoothstep(yb + 0.006, yb - 0.008, p.y)
	q.z -= SOCKET_DEPTH * bowl * fw
	deep = maxf(deep, 0.85 * bowl * fw)
	# a heavy brow ridge along that line, a knot over the bridge of the nose
	var ridge := exp(-pow((p.y - yb - 0.006) / 0.013, 2.0)) * smoothstep(0.115, 0.075, ax)
	q.z += 0.021 * ridge * fw
	q.z += 0.008 * g(ax, 0.013) * g(p.y - yb - 0.012, 0.013) * fw
	# the nose hole
	var nose := _nose(ax, p.y)
	q.z -= 0.02 * nose * fw
	deep = maxf(deep, 0.8 * nose * fw)
	# cheekbones standing out over hollow cheeks; hollow temples behind the sockets
	var cheek := g(ax - 0.072, 0.021) * g(p.y - 2.122, 0.015)
	q.x += sx * 0.013 * cheek
	q.z += 0.01 * cheek * fw
	var side := smoothstep(0.045, 0.085, ax)
	q.x -= sx * 0.01 * g(p.y - 2.088, 0.016) * smoothstep(-0.03, 0.03, p.z) * side
	q.x -= sx * 0.008 * g(p.y - 2.19, 0.028) * g(p.z - 0.03, 0.035) * side
	# the upper jaw under the nose set back a little, so the teeth stand proud of it
	q.z -= 0.009 * smoothstep(TEETH_Y + 0.014, TEETH_Y + 0.002, p.y) * fw
	# knots and burls in the wood (not over the sockets or the nose)
	q += (q - Vector3(0.0, 2.17, ZC)).normalized() * ((vn(p * 38.0 + Vector3(3, 1, 2)) - 0.5) * 0.004) * (1.0 - bowl) * (1.0 - nose)
	# under the teeth: the inside of his mouth (dark, glowing: seen between the teeth and when the jaw drops)
	var mouth := 0.0
	if p.z > -0.02:
		mouth = smoothstep(TEETH_Y + 0.004, TEETH_Y - 0.01, p.y)
	return [q, clampf(deep, 0.0, 1.0), mouth]


# A surface point of the face (features carved) at face (x, y), and its outward direction.
static func face_point(x: float, y: float) -> Array:
	var p: Vector3 = _features(Vector3(x, y, _front(x, y)))[0]
	return [p, (p - Vector3(0.0, 2.17, ZC)).normalized()]


# Where the eye glows (the left one; the right mirrors it): deep in its socket.
static func eye_c() -> Vector3:
	return Vector3(SOCKET.x, SOCKET.y - 0.003, _front(SOCKET.x, SOCKET.y) - SOCKET_DEPTH * 0.82)


# A point on the plain cranium the way `dir` points from its middle (for laying things on it).
static func cranium_point(dir: Vector3) -> Vector3:
	var c := Vector3(0.0, 2.17, ZC)
	var lo := 0.0
	var hi := 0.3
	for i in 22:
		var mid := (lo + hi) * 0.5
		var p := c + dir * mid
		if p.y >= SK_TOP or p.y <= SK_BOT:
			hi = mid
			continue
		var w := _c(SK_W, p.y)
		var zz := _c(SK_ZF, p.y) if p.z > ZC else _c(SK_ZB, p.y)
		var zn := absf(p.z - ZC) / maxf(zz, 1e-4)
		if p.z > ZC:
			w *= lerpf(1.0, _c(SK_N, p.y), clampf(zn * zn, 0.0, 1.0))
		if pow(absf(p.x) / maxf(w, 1e-4), 2.25) + pow(zn, 2.25) < 1.0:
			lo = mid
		else:
			hi = mid
	return c + dir * lo


static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(axis_col(Vector3.UP), P_SKULL)
	var ys := spread(64, SK_BOT, SK_TOP, func(y: float) -> float:
		return 1.0 + 1.4 * g(y - SOCKET.y, 0.04) + 1.4 * g(y - 2.1, 0.035) + 1.2 * g(y - TEETH_Y, 0.02) \
				+ 2.0 * g(y - SK_BOT, 0.01) + 2.0 * g(y - SK_TOP, 0.012))
	var cols := 58
	var rings := []
	var u2 := []
	for y: float in ys:
		var ring := []
		var row := []
		for j in cols:
			var u := -1.0 + 2.0 * j / cols
			var f := _features(_skull_pt(y, PI * 0.5 + PI * signf(u) * pow(absf(u), 1.5)))
			ring.append(f[0])
			row.append(Vector2(f[2], f[1]))
		rings.append(ring)
		u2.append(row)
	b.group()
	loft(b, rings, func(_i: int, _j: int) -> Color: return axis_col(Vector3.UP),
			func(i: int, j: int) -> Vector2: return u2[i][j])
	# the inside of his mouth behind the teeth: dark, glowing sap-amber (gently)
	var base: int = b.v.size()
	b.paint(axis_col(Vector3.UP), P_SKULL)
	b.group()
	b.blob(Vector3(0.0, 2.052, 0.02), 7, 14, func(dd: Vector3) -> Vector3: return dd * Vector3(0.052, 0.024, 0.05))
	for i in range(base, b.v.size()):
		b.uv2[i] = Vector2(1.0, 0.0)
	# the eyes: amber orbs deep in the sockets
	b.paint(Color.WHITE, P_EYE)
	for s: float in [-1.0, 1.0]:
		var c := eye_c()
		c.x *= s
		b.group()
		b.blob(c, 8, 12, func(dd: Vector3) -> Vector3: return dd * Vector3(EYE_R, EYE_R * 0.85, EYE_R * 0.8))
	_upper_teeth(b)
	_strands(b)
	_cache["head"] = finish(b.commit())
	return _cache["head"]


# Long wooden teeth bared in a skull's grin, crooked, one chipped short; the lower row (on the jaw) stands between them.
static func _upper_teeth(b) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7321
	for i in 8:
		var x := (i - 3.5) * 0.0128
		var ax := absf(x)
		var z := _front(x, TEETH_Y) - 0.0115 - 1.6 * x * x
		var root := Vector3(x, TEETH_Y + 0.012, z)
		var len := (0.027 - 0.006 * smoothstep(0.02, 0.045, ax)) * rng.randf_range(0.88, 1.08) * (0.6 if i == 2 else 1.0)
		var tip := root + Vector3(rng.randf_range(-0.0015, 0.0015) - x * 0.06, -len, rng.randf_range(-0.001, 0.002))
		branch(b, [root, root.lerp(tip, 0.5), tip], 4, 6, func(t: float) -> float:
			return (0.0054 - 0.001 * smoothstep(0.02, 0.045, ax)) * (1.0 - 0.45 * t * t) * sqrt(maxf(1.0 - pow(t, 6.0), 0.12)), P_TOOTH, 0.45)


# Roots of his bark laid over the skull, starting at the brow and the bridge of the nose and sweeping up and back over
# his crown, fanning out (the grain of the picture flowing up off the face), and short spiky wooden tendrils flaring
# up off the brow and the crown like flames.
static func _strands(b) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9150
	for k in 11:
		var u := (k - 5) / 5.0                       # -1 his right .. 1 his left
		var x0 := u * 0.06
		var y0 := brow_y(absf(x0)) + 0.016 + 0.006 * absf(u)
		var pts := []
		for s in 9:
			var t := float(s) / 8.0
			# from the brow up over the top and down the back, fanning out toward the sides
			var th := lerpf(0.32, 2.3, t)                       # 0 straight ahead .. PI/2 straight up .. over the back
			var ph := u * (0.32 + 0.55 * t) + 0.06 * sin(t * 7.0 + k)
			var dir := Vector3(sin(ph), sin(th) * cos(ph), cos(th) * cos(ph))
			if s == 0:
				dir = (Vector3(x0, y0, _front(x0, y0)) - Vector3(0.0, 2.17, ZC)).normalized()
			var p := cranium_point(dir.normalized())
			pts.append(p + (p - Vector3(0.0, 2.17, ZC)).normalized() * 0.0015)
		var r0 := rng.randf_range(0.0042, 0.0058)
		var cut := rng.randf_range(0.62, 1.0)
		branch(b, pts.slice(0, maxi(3, int(9 * cut))), 20, 6, func(t: float) -> float:
			return r0 * (0.55 + 0.45 * sin(PI * clampf(t * 1.6, 0.0, 1.0))) * (1.0 - 0.6 * t), P_ROOT, 0.45 + 0.04 * (k % 3))
	# the tendrils: [where (th, ph as above), how long, how it curls]
	var tend := [[0.95, 0.0, 0.07, -0.4], [1.05, 0.42, 0.06, 0.5], [1.05, -0.42, 0.058, -0.5], [1.3, 0.78, 0.055, 0.7],
			[1.3, -0.78, 0.052, -0.7], [1.55, 0.25, 0.05, 0.3], [1.55, -0.25, 0.047, -0.3], [1.15, 1.05, 0.045, 0.9],
			[1.15, -1.05, 0.045, -0.9]]
	for e in tend:
		var th: float = e[0]
		var ph: float = e[1]
		var len: float = e[2]
		var curl: float = e[3]
		var dir := Vector3(sin(ph), sin(th) * cos(ph), cos(th) * cos(ph)).normalized()
		var root := cranium_point(dir)
		var n := (root - Vector3(0.0, 2.17, ZC)).normalized()
		var out := (n + Vector3(0.0, 1.3, -0.35)).normalized()
		var sideways := Vector3(signf(ph) if ph != 0.0 else 0.0, 0.0, 0.0)
		var p1 := root + out * len * 0.45 + sideways * len * 0.12
		var p2 := root + out * len * 0.85 + sideways * len * 0.3 * absf(curl) + Vector3(0.0, 0.0, -len * 0.25)
		var p3 := p2 + (Vector3(sideways.x * 0.6, 0.4, 0.2) * curl * signf(curl)).normalized() * len * 0.25
		var r0 := 0.0075 * (len / 0.06)
		branch(b, [root - n * 0.006, p1, p2, p3], 16, 7, func(t: float) -> float:
			return r0 * (1.0 - 0.92 * pow(t, 0.9)) + 0.0004, P_ROOT, 0.5)


# ---------------- the lower jaw (rigid on the head bone; hinged by MouthRig) ----------------

static func jaw_mesh() -> ArrayMesh:
	if _cache.has("jaw"):
		return _cache["jaw"]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(axis_col(Vector3.UP), P_SKULL)
	var pts := []
	for p: Vector3 in JAW_HALF:
		pts.append(p)
	for i in range(JAW_HALF.size() - 2, -1, -1):
		var p: Vector3 = JAW_HALF[i]
		pts.append(Vector3(-p.x, p.y, p.z))
	var path := K.spline(pts, 44)
	var cnt := path.size()
	b.group()
	b.sweep(path, Vector3.BACK, 12, func(i: int, j: int) -> Vector2:
		var t := absf(float(i) / (cnt - 1) * 2.0 - 1.0)
		var a := TAU * j / 12.0
		var th := K.curve([[0.0, 0.015], [0.4, 0.014], [0.8, 0.011], [1.0, 0.0105]], t)
		var h := K.curve([[0.0, 0.025], [0.3, 0.024], [0.6, 0.025], [0.85, 0.024], [1.0, 0.018]], t)
		return Vector2(_sp(cos(a), 0.7) * th, _sp(sin(a), 0.7) * h))
	for i in b.uv2.size():
		b.uv2[i] = Vector2.ZERO        # (the jaw itself is wood, not the inside of his mouth)
	# the floor of his mouth, dark and glowing, filling the jaw's bowl
	var base: int = b.v.size()
	b.group()
	b.blob(Vector3(0.0, 2.01, 0.035), 7, 12, func(dd: Vector3) -> Vector3: return dd * Vector3(0.068, 0.018, 0.06))
	for i in range(base, b.v.size()):
		b.uv2[i] = Vector2(1.0, 0.0)
	# the lower teeth along its top edge, between the upper ones when shut
	var rng := RandomNumberGenerator.new()
	rng.seed = 7333
	for i in 7:
		var x := (i - 3.0) * 0.0128
		var ax := absf(x)
		var z := 0.093 - 1.9 * x * x
		var root := Vector3(x, 2.012, z)
		var len := (0.03 - 0.006 * smoothstep(0.02, 0.04, ax)) * rng.randf_range(0.88, 1.1) * (0.7 if i == 5 else 1.0)
		var tip := root + Vector3(rng.randf_range(-0.0015, 0.0015), len, rng.randf_range(-0.002, 0.001))
		branch(b, [root, root.lerp(tip, 0.5), tip], 4, 6, func(t: float) -> float:
			return 0.0048 * (1.0 - 0.45 * t * t) * sqrt(maxf(1.0 - pow(t, 6.0), 0.12)), P_TOOTH, 0.45)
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
# (Dec 13: up onto the rebuilt skull's taller crown)
const CROWN_SHIFT := Vector3(0.0, 0.05, 0.0)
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
	var shift := tilt(BEAM[0]) - (BEAM[0] as Vector3) + CROWN_SHIFT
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
				float infl = exp(-pow(abs(dl / (r * 2.6)), 2.0)) * exp(-pow(abs(dqs / (r * 2.4)), 2.0));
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
	h = mix(h, 0.2 + 0.3 * rings, eye) + 0.3 * exp(-pow(abs((kd - 1.1) / 0.18), 2.0));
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
			// (Dec 13) the grain counted round his upright middle, so it runs straight up the face and the sides of his
			// skull and closes in to his crown (faded there), as the picture's wood flows up off the brow
			float ang = atan(lv.x, lv.z - 0.005);
			float wp = (n3(lv * 8.0) - 0.5) * 0.7 + (n3(lv * 22.0 + vec3(2.0)) - 0.5) * 0.35;
			h = grain(ang / 6.2831853 * 44.0 + wp, lv.y, 1.4, fis);
			float fade = smoothstep(2.272, 2.312, lv.y);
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
		c = mix(c, bark_light_col, smoothstep(0.45, 1.0, h) * (skull ? 0.22 : 0.3));
		c = mix(c, dark, fis * (skull ? 0.55 : (antler ? 0.35 : 0.62)));
		float crev = smoothstep(0.5, 0.72, n3(rp * 7.0 + vec3(9.0, 2.0, 4.0))) * (skull || antler ? 0.25 : 1.0);
		c = mix(c, moss_col * 0.6, fis * crev * 0.85);
		bk = skull ? 0.0009 : (antler ? 0.0012 : 0.0038);
		float mamt = skull ? -0.3 : (antler ? -0.1 : (root ? -0.06 : 0.03));
		if (skull) {
			// soot deep in the sockets, lit amber by the eyes; the sockets and the nose hole dark (UV2.y); the mouth's
			// inside dark, glowing a gentle sap-amber between his teeth, brighter as the jaw drops (well under glow)
			vec3 ea = vec3(abs(lv.x), lv.y, lv.z);
			float de = length((ea - EYE_L) * vec3(1.0, 1.25, 1.0));
			float sock = 1.0 - smoothstep(0.014, 0.034, de);
			c = mix(c, skull_dark_col * 0.3, sock);
			emit += lin(eye_col) * pow(1.0 - smoothstep(0.008, 0.032, de), 2.0) * 0.45;
			c = mix(c, skull_dark_col * 0.25, uv2v.y);
			float mo = uv2v.x;
			c = mix(c, mouth_col * 0.6, mo);   // (Dec 13: a soft ember in his mouth, well under the glow threshold)
			emit += lin(eye_col) * mo * (0.16 + 0.5 * mouth_open) * (0.85 + 0.15 * sin(TIME * 1.9));
			bk *= 1.0 - max(max(mo, sock), uv2v.y);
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
