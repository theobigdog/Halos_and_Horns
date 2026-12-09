# The Frost Demon's head (frost_demon.gd is the body, the wings and the lower body's snow), his build (bulk) that the
# body shares, the crystal and fur-lock builders, and the shaders that paint all of him. From Ted's picture
# (tools/previews/concepts/dec9/icy.png, Dec 9: "just ideas", the brief for the look and the mood): a white-furred
# yeti of a demon out of a frozen cave, ice-blue eyes glaring over a big toothy grin, crowned with ice. Goofy-spooky:
# a snowman's grin on a monster.
#   - a broad, round yeti's head under a shaggy white mane: angry fur brows slanting down to a frown, a broad short
#     muzzle of blue-grey skin with a navy nose pad, glowing ice-blue eyes (no pupils, a cold glint; a blink now and
#     then), pointed ears sticking out sideways with a tuft on each tip;
#   - a wide grin (the line rising toward the cheeks), two long upper fangs and a row of small teeth; the lower jaw
#     a piece of its own on the head bone, hinged (scripts/mouth_rig.gd drops it now and then standing about), its
#     own teeth, two little lower fangs poking up outside the upper lip (the whimsy), and a beard of fur under it;
#   - locks of fur (`lock`: pointed blades, the strands drawn along them in the shader) in a ruff round the cheeks,
#     a crest swept back over the skull, the nape;
#   - the crown (CROWN "frost_crown"): ram's horns of ice curling round from the temples, two antlers of ice crystal
#     rising from the brow, and a big diamond of ice floating over the forehead between two small ones, turning
#     slowly and bobbing (the shader).
# Fur is drawn in the shader on the REST position and normal (CUSTOM0, CUSTOM1: `finish`): strands along a flow (down
# the body, out along the arms, back over the head; a lock's own direction from its COLOR), clumps, cool shadows, a
# frosty sheen. Ice is opaque but looks through itself: fracture planes seen along the view ray, thin pale edges where
# the light passes through, a cold glow inside, flat facets with bright edges (every facet its own smoothing group).
# Lattice noise uses an integer hash (never the sin hash). Model space at rest (tall_kit.gd), skinned by the Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")

# Colours as seen (the shaders turn them linear).
const PALETTE := {
	"fur": "#dbe1f0", "fur_dark": "#9ea6cf", "fur_tip": "#f6f9fd", "sheen": "#cfeeff",
	"skin": "#7d90b4", "skin_dark": "#3e4c78", "nose": "#4d5b80", "lip": "#232b50", "maw": "#0b0b26", "tongue": "#5d7fd0",
	"tooth": "#eef7ff",
	"ice_deep": "#1c4f9a", "ice": "#4fa8e6", "ice_edge": "#dcf7ff", "glow": "#6fe6ff", "glow_hot": "#eaffff",
	"lilac": "#a596ea", "snow": "#f6f9ff", "snow_shade": "#b5b6e4",
}

# Part ids (CUSTOM0.w), the main shader
const P_FUR := 0.0          # the body's fur (the forearms turn to ice and the shins to snow by where they are)
const P_CLAW := 2.0         # ice claws: UV.y along (0 root .. 1 point)
const P_EYE := 3.0
const P_TOOTH := 4.0
const P_LOCK := 5.0         # a lock of fur: COLOR.rgb its direction (0..1 per axis), UV.y along it
const P_ICE := 6.0          # a crystal: UV.x across a facet, UV.y along, UV2.x how far up a point's facet; COLOR.r tint
const P_HORN := 7.0         # the ice ram's horns: UV2.x along (0 root .. 1 tip)
const P_GLYPH := 8.0        # a crystal plate with the square spiral on its face (UV 0..1 over the face)
const P_SHARD := 9.0        # a floating shard (COLOR.b its phase): bobs in the vertex shader
const P_HEAD := 10.0        # the head's skin (fur, the face painted on it); the jaw's: COLOR.a 0.5
const P_GEM := 11.0         # the crown's floating diamond: turns and bobs round GEM_C
const P_EAR := 12.0
const P_ICEB := 13.0        # smooth ice (the hands)
# Part ids, the veil shader (see-through snow)
const V_SNOW := 0.0         # a ribbon of snow: UV.x along (0 top .. 1 end), UV.y across (0..1); COLOR.r its phase
const V_SWIRL := 1.0        # the snow whirling round a foot: UV.x round, UV.y out (0 inside .. 1 rim)

# The head (from HEAD_C; not scaled)
const HEAD_C := Vector3(0.0, 2.07, 0.05)
const HEAD_R := Vector3(0.088, 0.086, 0.088)
const EYE_X := 0.035
const EYE_Y := 0.016
const EYE_SLANT := 0.3          # the eyes rise toward the outside
const MOUTH_Y := -0.048         # the grin's middle line at the centre
const MOUTH_K := 3.2            # rising toward the corners
const MOUTH_W := 0.056          # its half width
const GAP := 0.003              # the jaw's top this far under the grin
const JAW_C := Vector3(0.0, -0.068, 0.02)
const JAW_R := Vector3(0.056, 0.022, 0.064)
const JAW_HINGE := HEAD_C + Vector3(0.0, -0.032, -0.045)
const JAW_OPEN := 0.34

static var _cache := {}


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


static func grin(x: float) -> float:
	return MOUTH_Y + MOUTH_K * x * x


# An integer hash, 0..1 (lumps in the geometry: never the sin hash).
static func ih(x: int, y: int, z: int) -> float:
	var h: int = x * 374761393 + y * 668265263 + z * 1274126177
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777215.0


static func vn(p: Vector3) -> float:
	var ix := floori(p.x)
	var iy := floori(p.y)
	var iz := floori(p.z)
	var f := p - Vector3(ix, iy, iz)
	f = f * f * (Vector3(3, 3, 3) - 2.0 * f)
	var x0 := lerpf(lerpf(ih(ix, iy, iz), ih(ix + 1, iy, iz), f.x), lerpf(ih(ix, iy + 1, iz), ih(ix + 1, iy + 1, iz), f.x), f.y)
	var x1 := lerpf(lerpf(ih(ix, iy, iz + 1), ih(ix + 1, iy, iz + 1), f.x), lerpf(ih(ix, iy + 1, iz + 1), ih(ix + 1, iy + 1, iz + 1), f.x), f.y)
	return lerpf(x0, x1, f.z)


# Rest normals in CUSTOM1 (the shaders lay the fur out from the body's own shape at rest).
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


# A rigid mesh's version of finish (no bones).
static func finish_rigid(m: ArrayMesh) -> ArrayMesh:
	var arr := finish(m).surface_get_arrays(0)
	arr[Mesh.ARRAY_BONES] = null
	arr[Mesh.ARRAY_WEIGHTS] = null
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return out


# ---------------- his build (the body and the neck both go through it) ----------------
# The men's figure made a yeti: a deep barrel chest and broad lats, a heavy upper back carried forward in a hunch, big
# shoulders, thick upper arms over gorilla forearms (the ice gauntlets grow on them), thick thighs and calves.
const HUNCH := 0.03
const ARM_F := [[0.15, 1.04], [0.3, 1.18], [0.4, 1.22], [0.5, 1.15], [0.6, 1.06], [0.7, 1.2], [0.82, 1.22], [0.93, 1.1], [1.2, 1.0]]
const LEG_F := [[0.0, 1.0], [0.12, 1.04], [0.25, 1.07], [0.45, 1.12], [0.62, 1.05], [0.82, 1.12], [0.98, 1.07], [1.1, 1.0]]

static var _zct := PackedFloat32Array()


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


static func hunch(y: float) -> float:
	return HUNCH * smoothstep(1.45, 1.97, y)


static func _torso_f(p: Vector3) -> Vector3:
	var y := p.y
	var zc := _zc(y)
	var dz := p.z - zc
	var ax := absf(p.x)
	# a heroic build: a broad chest and heavy shoulders, lats flaring under the arms, a narrower waist
	var sx := 1.0 + 0.12 * g(y - 1.7, 0.13) + 0.045 * g(y - 1.56, 0.08) - 0.03 * g(y - 1.36, 0.09) + 0.02 * g(y - 1.12, 0.08)
	var sz := (1.0 + 0.12 * g(y - 1.66, 0.08) - 0.02 * g(y - 1.36, 0.1)) if dz > 0.0 else (1.0 + 0.14 * g(y - 1.72, 0.12))
	var keep := smoothstep(1.86, 1.95, y)
	sx = lerpf(sx, 1.0, keep)
	sz = lerpf(sz, 1.0, keep)
	# the pectorals: a mound each side of the breastbone, their lower edges falling off sharply
	var pec := 0.02 * g(ax - 0.1, 0.06) * exp(-pow(maxf(y - 1.68, 0.0) / 0.07, 2.0) - pow(minf(y - 1.68, 0.0) / 0.035, 2.0)) * smoothstep(0.0, 0.06, dz)
	pec *= 1.0 - keep
	return Vector3(p.x * sx, y, zc + dz * sz + pec + hunch(y))


static func _arm_f(p: Vector3, side: float) -> Vector3:
	var ax := absf(p.x)
	var c := M.arm_center(side, clampf(ax, M.ARM_X0, 1.12))
	var d := p - c
	d.x = 0.0
	var f := K.curve(ARM_F, ax)
	if d.y < 0.0:
		f = lerpf(1.0 + (f - 1.0) * 0.4, f, smoothstep(0.3, 0.48, ax))
	var q := c + d * f
	q.x = p.x
	q.z += HUNCH * 0.8 * smoothstep(0.55, 0.28, ax)
	return q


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
		var side := 1.0 if p.x >= 0.0 else -1.0
		var c := M.leg_center(side, p.y)
		var f := K.curve(LEG_F, p.y)
		var lp := Vector3(c.x + (p.x - c.x) * f, p.y, c.z + (p.z - c.z) * f)
		q = q.lerp(lp, wl)
	return q


# ---------------- crystals and locks (the body and the crown use them too) ----------------

# A crystal: a prism of `sides` faces from `base` along `dir`, `len` long, radius r (squash: its depth across), its
# last `tip` of the length a point; every face its own smoothing group (flat facets). UV.x across a facet, UV.y along
# (0 root .. 1 point), UV2.x how far up a point's facet (0 its foot .. 1 the point); COLOR.r a tint (0 deep .. 1 pale),
# COLOR.g its glow, COLOR.b a phase (shards). The root is open (sunk into whatever it grows from).
static func crystal(b, base: Vector3, dir: Vector3, len: float, r: float, sides := 6, tip := 0.3, twist := 0.0,
		tint := 0.5, glow := 0.5, squash := 1.0, part := P_ICE, phase := 0.0, ref := Vector3.ZERO) -> void:
	var ax := dir.normalized()
	var rv := ref if ref != Vector3.ZERO else (Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT)
	var s0 := ax.cross(rv).normalized()
	var s1 := ax.cross(s0).normalized()
	var shoulder := len * (1.0 - tip)
	var apex := base + ax * len
	var r0 := []
	var r1 := []
	for j in sides:
		var a := TAU * j / sides + twist
		var o := s0 * cos(a) * r + s1 * sin(a) * r * squash
		r0.append(base + o * 0.82)
		r1.append(base + ax * shoulder + o)
	b.paint(Color(tint, glow, phase, 1.0), part)
	var mid := base + ax * shoulder * 0.5
	var top := base + ax * shoulder
	for j in sides:
		var j2 := (j + 1) % sides
		b.group()
		var i0: int = b.add(r0[j], Vector2(0.0, 0.0))
		var i1: int = b.add(r0[j2], Vector2(1.0, 0.0))
		var i2: int = b.add(r1[j2], Vector2(1.0, 1.0 - tip))
		var i3: int = b.add(r1[j], Vector2(0.0, 1.0 - tip))
		var o1: Vector3 = ((r0[j] as Vector3) + (r0[j2] as Vector3) + (r1[j] as Vector3) + (r1[j2] as Vector3)) * 0.25 - mid
		b.tri(i0, i1, i2, o1)
		b.tri(i0, i2, i3, o1)
		b.group()
		var k0: int = b.add(r1[j], Vector2(0.0, 1.0 - tip), Vector2(0.0, 0.0))
		var k1: int = b.add(r1[j2], Vector2(1.0, 1.0 - tip), Vector2(0.0, 0.0))
		var k2: int = b.add(apex, Vector2(0.5, 1.0), Vector2(1.0, 0.0))
		b.tri(k0, k1, k2, ((r1[j] as Vector3) + (r1[j2] as Vector3) + apex) / 3.0 - top)


# A diamond (a bipyramid): `sides` round its girdle (radius r at c, along `ax`), a point `up` above and `dn` below.
static func diamond(b, c: Vector3, ax: Vector3, up: float, dn: float, r: float, sides := 6, tint := 0.6, glow := 0.8,
		part := P_ICE, phase := 0.0, twist := 0.0) -> void:
	var a0 := ax.normalized()
	var s0 := a0.cross(Vector3.FORWARD if absf(a0.z) < 0.9 else Vector3.RIGHT).normalized()
	var s1 := a0.cross(s0).normalized()
	var ring := []
	for j in sides:
		var a := TAU * j / sides + twist
		ring.append(c + (s0 * cos(a) + s1 * sin(a)) * r)
	b.paint(Color(tint, glow, phase, 1.0), part)
	for e in [[c + a0 * up, 1.0], [c - a0 * dn, -1.0]]:
		var apex: Vector3 = e[0]
		for j in sides:
			var j2 := (j + 1) % sides
			b.group()
			var k0: int = b.add(ring[j], Vector2(0.0, 0.5), Vector2(0.0, 0.0))
			var k1: int = b.add(ring[j2], Vector2(1.0, 0.5), Vector2(0.0, 0.0))
			var k2: int = b.add(apex, Vector2(0.5, 1.0 if float(e[1]) > 0.0 else 0.0), Vector2(1.0, 0.0))
			b.tri(k0, k1, k2, ((ring[j] as Vector3) + (ring[j2] as Vector3) + apex) / 3.0 - c)


# A faceted beam of ice along a path (an antler's tine, a wing bone): `sides` flat faces running along it, each its
# own smoothing group, radius r(t), its end a point. UV.x across a face, UV.y along; UV2.x 0.
static func beam(b, path: Array, up0: Vector3, sides: int, r: Callable, tint := 0.5, glow := 0.5, part := P_ICE) -> void:
	var fr: Array = K.frames(path, up0)
	var n := path.size()
	var rings := []
	for i in n:
		var t := float(i) / (n - 1)
		var rr: float = r.call(t)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * rr)
		rings.append(ring)
	b.paint(Color(tint, glow, 0.0, 1.0), part)
	for j in sides:
		var j2 := (j + 1) % sides
		b.group()
		var base: int = b.v.size()
		for i in n:
			var t := float(i) / (n - 1)
			b.add(rings[i][j], Vector2(0.0, t))
			b.add(rings[i][j2], Vector2(1.0, t))
		for i in n - 1:
			var mid: Vector3 = ((path[i] as Vector3) + (path[i + 1] as Vector3)) * 0.5
			var a := base + i * 2
			var o: Vector3 = (b.v[a] + b.v[a + 1] + b.v[a + 2] + b.v[a + 3]) * 0.25 - mid
			b.tri(a, a + 1, a + 3, o)
			b.tri(a, a + 3, a + 2, o)
	# the root's cap (a flat end, sunk in whatever it grows from)
	b.group()
	var c0: int = b.add(path[0], Vector2(0.5, 0.0))
	var dirb: Vector3 = (path[0] as Vector3) - (path[1] as Vector3)
	for j in sides:
		var e0: int = b.add(rings[0][j], Vector2(0.0, 0.0))
		var e1: int = b.add(rings[0][(j + 1) % sides], Vector2(1.0, 0.0))
		b.tri(c0, e0, e1, dirb)


# A lock of fur: a pointed, slightly fat blade along the points (lying with its face up `nrm`, the root sunk a
# little), widest a third of the way, rounded on top and flatter under, tapering to a point. Its direction goes in
# COLOR (the shader lays the strands along it); UV.y along it (0 root .. 1 tip).
static func lock(b, pts: Array, nrm: Vector3, wid: float, thick: float, part := P_LOCK, segs := 6, sides := 5) -> void:
	var path := K.spline(pts, segs)
	var cnt := path.size()
	var flow: Vector3 = ((path[cnt - 1] as Vector3) - (path[0] as Vector3)).normalized()
	b.group()
	b.paint(Color(flow.x * 0.5 + 0.5, flow.y * 0.5 + 0.5, flow.z * 0.5 + 0.5, 1.0), part)
	b.sweep(path, nrm, sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / sides
		var w := wid * (0.62 + 0.38 * sin(PI * minf(t * 1.5, 1.0) * 0.5 + 0.35)) * pow(1.0 - t, 0.62) + 0.0005
		var th := thick * pow(1.0 - t, 0.6) + 0.0004
		var yy := sin(a) * th * (1.0 if sin(a) > 0.0 else 0.45)
		return Vector2(cos(a) * w, yy), true)


# A lock from `root` (on a surface whose outward normal is `nrm`) along `dir`, `len` long, curling by `curl` (toward
# `nrm` at the end: + lifts it off, - lays it down) and bending sideways by `bend`.
static func lock_at(b, root: Vector3, nrm: Vector3, dir: Vector3, len: float, wid: float, thick: float, curl := 0.0,
		bend := Vector3.ZERO, part := P_LOCK) -> void:
	var d := dir.normalized()
	var n := nrm.normalized()
	var r0 := root - n * thick * 0.6
	var pts := [r0, r0 + d * len * 0.35 + n * thick * 0.5, r0 + d * len * 0.7 + n * curl * len * 0.25 + bend * len * 0.3,
			r0 + d * len + n * curl * len * 0.6 + bend * len]
	lock(b, pts, n, wid, thick, part)


# ---------------- the head's surface ----------------

# The head the way `d` points (from HEAD_C).
static func _head_r(d: Vector3) -> Vector3:
	var n := 2.35
	var rx := HEAD_R.x * (1.1 if d.y < 0.0 else 1.0)
	var ry := HEAD_R.y * (1.0 if d.y > 0.0 else 0.92)
	var rz := HEAD_R.z * (1.0 + 0.12 * smoothstep(0.2, 0.95, d.z))
	var r := 1.0 / pow(pow(absf(d.x) / rx, n) + pow(absf(d.y) / ry, n) + pow(absf(d.z) / rz, n), 1.0 / n)
	var p := d * r
	# a low brow and a flatter top (a yeti's sloping forehead), the back of the skull fuller
	p.y -= 0.01 * smoothstep(0.2, 0.9, d.y) * smoothstep(-0.2, 0.6, d.z)
	p.z -= 0.012 * smoothstep(0.0, -0.9, d.z) * smoothstep(-0.2, 0.6, d.y)
	var f := smoothstep(0.15, 0.6, d.z)
	if f > 0.0:
		var x := p.x
		var y := p.y
		var ax := absf(x)
		var z := 0.0
		# the brows: heavy, slanting DOWN toward the middle (a scowl), a furrow between
		var yb := EYE_Y + 0.013 + 0.34 * (ax - EYE_X)
		z += 0.025 * exp(-pow((y - yb) / 0.012, 2.0)) * smoothstep(0.09, 0.035, ax) * smoothstep(0.002, 0.014, ax)
		z += 0.005 * g2(x, y - EYE_Y - 0.004, 0.01, 0.012)
		# the sockets
		var ey := y - EYE_Y - EYE_SLANT * (ax - EYE_X)
		z -= 0.013 * g2(ax - EYE_X, ey, 0.021, 0.012)
		# cheekbones, wide
		z += 0.006 * g2(ax - 0.056, y + 0.008, 0.024, 0.014)
		# the muzzle: broad and short, its top a ridge down from between the eyes to the nose pad
		z += 0.028 * g2(x, y + 0.03, 0.05, 0.032)
		z += 0.008 * g2(x, y + 0.004, 0.016, 0.02)
		# whisker pads either side of the nose, over the grin's corners
		z += 0.007 * g2(ax - 0.026, y + 0.034, 0.018, 0.013)
		# the nose pad
		z += 0.011 * g2(x, y + 0.014, 0.019, 0.012)
		z -= 0.003 * g2(ax - 0.009, y + 0.02, 0.005, 0.003)                              # its nostrils
		var ym := grin(x)
		var inside := smoothstep(MOUTH_W + 0.014, MOUTH_W - 0.006, ax)
		z -= 0.05 * smoothstep(ym + 0.001, ym - 0.012, y) * inside                     # the maw
		z += 0.004 * exp(-pow((y - ym - 0.005) / 0.005, 2.0)) * inside                  # the upper lip
		p.z += z * f
	# under the jaw's sides the head draws in (the jaw is the face's lower half)
	p.x *= 1.0 - 0.1 * smoothstep(-0.045, -0.085, p.y) * smoothstep(-0.03, 0.06, p.z)
	return p


# A closed surface round `c`, rows and columns closest together at the front (the face).
static func _shell(b, c: Vector3, lat: int, lon: int, surf: Callable) -> void:
	var rows := []
	for i in lat + 1:
		var w := -1.0 + 2.0 * i / lat
		var th := PI * 0.5 + PI * 0.5 * signf(w) * pow(absf(w), 1.25)
		var row := []
		for j in lon:
			var u := -1.0 + 2.0 * j / lon
			var ph := PI * signf(u) * pow(absf(u), 1.5)
			row.append(c + surf.call(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, true)


# The point of a shape fn(d) whose x and y are (x, y), on its front (Newton on a direction).
static func _front_at(fn: Callable, x: float, y: float, r: Vector3) -> Vector3:
	var a := x / r.x
	var bb := y / r.y
	for it in 10:
		var p: Vector3 = fn.call(Vector3(a, bb, 1.0).normalized())
		var ex := x - p.x
		var ey := y - p.y
		if absf(ex) + absf(ey) < 1e-5:
			break
		var pa: Vector3 = fn.call(Vector3(a + 0.001, bb, 1.0).normalized())
		var pb: Vector3 = fn.call(Vector3(a, bb + 0.001, 1.0).normalized())
		var j00 := (pa.x - p.x) / 0.001
		var j10 := (pa.y - p.y) / 0.001
		var j01 := (pb.x - p.x) / 0.001
		var j11 := (pb.y - p.y) / 0.001
		var det := j00 * j11 - j01 * j10
		if absf(det) < 1e-8:
			break
		a += (j11 * ex - j01 * ey) / det
		bb += (-j10 * ex + j00 * ey) / det
	return fn.call(Vector3(a, bb, 1.0).normalized())


# A point on the face (x, y from HEAD_C), model space.
static func surface(x: float, y: float) -> Vector3:
	return HEAD_C + _front_at(_head_r, x, y, HEAD_R)


# The head's surface the way d points, and its outward normal there (model space).
static func on_head(d: Vector3) -> Vector3:
	return HEAD_C + _head_r(d.normalized())


static func head_normal(d: Vector3) -> Vector3:
	var dn := d.normalized()
	var t0 := dn.cross(Vector3.UP if absf(dn.y) < 0.9 else Vector3.RIGHT).normalized()
	var t1 := dn.cross(t0).normalized()
	var p := _head_r(dn)
	var pa := _head_r((dn + t0 * 0.01).normalized()) - p
	var pb := _head_r((dn + t1 * 0.01).normalized()) - p
	var nn := pa.cross(pb).normalized()
	return nn if nn.dot(dn) > 0.0 else -nn


static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_HEAD)
	_shell(b, HEAD_C, 36, 56, _head_r)
	var pts := PackedVector3Array(b.v)
	_cache["head_pts"] = pts
	# the neck, thickening up into the jowls; its foot flares over the torso's sheath (the Water Elemental's)
	b.group()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 1), P_FUR)
	var nr := []
	for i in 19:
		var y := lerpf(1.84, 2.05, float(i) / 18.0)
		var ring := []
		for j in 26:
			var a := TAU * j / 26.0
			var r := K.curve(M.NECK, y) + 0.02 * smoothstep(1.95, 2.04, y)
			r = maxf(r + 0.0125 * smoothstep(1.952, 1.914, y) * smoothstep(1.84, 1.87, y), M.neck_base_r(y) + 0.0045)
			ring.append(bulk(Vector3(cos(a) * r, y, sin(a) * r * 1.05 + M.neck_zc(y))))
		nr.append(ring)
	b.tube(nr, false)
	b.use(K.HEAD)
	# the eyes: glowing almonds in the sockets, slanting up toward the outside
	b.paint(Color(1, 1, 1, 1), P_EYE)
	for side: float in [-1.0, 1.0]:
		var c := surface(EYE_X * side, EYE_Y) + Vector3(0.0, 0.0, -0.007)
		var ang := EYE_SLANT * side
		b.group()
		b.blob(c, 10, 16, func(d: Vector3) -> Vector3:
			var q := d * Vector3(0.0175, 0.0105, 0.01)
			q.y *= 1.0 - 0.3 * absf(d.x) * absf(d.x)
			return Vector3(q.x * cos(ang) - q.y * sin(ang), q.x * sin(ang) + q.y * cos(ang), q.z))
	_cache["head"] = finish(b.commit())
	return _cache["head"]


# A plain egg inside the head that throws its shadow (the head's fur and crown cast none: they broke up into a blot).
static func shadow_mesh() -> ArrayMesh:
	if _cache.has("shadow"):
		return _cache["shadow"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_HEAD)
	b.blob(HEAD_C + Vector3(0.0, 0.0, -0.01), 8, 12, func(d: Vector3) -> Vector3: return d * Vector3(0.11, 0.1, 0.1))
	_cache["shadow"] = finish(b.commit())
	return _cache["shadow"]


# What sticks off the head on its bone (teeth, ears, the mane's locks): its own mesh, casting no shadow.
static func bits_mesh() -> ArrayMesh:
	if _cache.has("bits"):
		return _cache["bits"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	# small teeth along the upper lip, and two long fangs
	b.paint(Color(1, 1, 1, 1), P_TOOTH)
	for k in 10:
		var u := lerpf(-1.0, 1.0, (k + 0.5) / 10.0)
		var x := u * (MOUTH_W - 0.012)
		if absf(absf(x) - 0.029) < 0.006:
			continue
		var root := surface(x, grin(x) + 0.004) + Vector3(0.0, 0.0, -0.005)
		_tooth(b, root, Vector3(0.0, -1.0, 0.12).normalized(), 0.0085, 0.0042)
	for side: float in [-1.0, 1.0]:
		var x := 0.029 * side
		var root := surface(x, grin(x) + 0.005) + Vector3(0.0, 0.0, -0.005)
		_tooth(b, root, Vector3(0.0, -1.0, 0.18).normalized(), 0.024, 0.0062)
	for side: float in [-1.0, 1.0]:
		_ear(b, side)
	_mane(b)
	_cache["bits"] = finish(b.commit())
	return _cache["bits"]


# A tooth from root along dir: a cone with a rounded root, curving back a little at its point.
static func _tooth(b, root: Vector3, dir: Vector3, ln: float, r: float) -> void:
	var path := K.spline([root - dir * 0.003, root + dir * ln * 0.5, root + dir * ln + Vector3(0.0, 0.0, -0.002)], 5)
	b.group()
	b.round_tube(path, Vector3.FORWARD if absf(dir.y) > 0.5 else Vector3.UP, 7, func(t: float) -> float:
		return r * (1.0 - 0.9 * pow(t, 1.1)), true)


# A pointed ear sticking out sideways and a little up and back from the side of the head: a leaf cupped forward,
# furred outside, blue-grey skin inside (the shader, by the rest normal), a tuft of fur on its tip.
static func _ear(b, side: float) -> void:
	var d := Vector3(side, 0.18, -0.12).normalized()
	var root := on_head(d) - d * 0.008
	var tip := root + Vector3(side * 0.088, 0.05, -0.032)
	var path := K.spline([root, root.lerp(tip, 0.45) + Vector3(0.0, -0.004, 0.006), tip], 12)
	var cnt := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_EAR)
	b.sweep(path, Vector3(0.0, 0.2, 1.0).normalized(), 12, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 12.0
		var w := 0.027 * pow(1.0 - t, 0.8) * (0.85 + 0.25 * sin(PI * minf(t * 1.6, 1.0))) + 0.0008
		var th := 0.0075 * pow(1.0 - t, 0.5) + 0.0006
		# cupped: its middle pressed back (the hollow faces forward)
		var yy := sin(a) * th - 0.007 * (1.0 - t) * (1.0 - cos(a) * cos(a))
		return Vector2(cos(a) * w, yy), true)
	# a tuft off the tip, and a fringe along its back edge
	var tdir := (tip - (path[cnt - 3] as Vector3)).normalized()
	lock_at(b, tip - tdir * 0.012, Vector3(0.0, 1.0, 0.0), tdir + Vector3(0.0, 0.25, 0.0), 0.038, 0.009, 0.003, 0.2)
	lock_at(b, root.lerp(tip, 0.35) + Vector3(0.0, 0.012, -0.004), Vector3(0.0, 1.0, -0.3), Vector3(side * 0.7, 0.55, -0.4), 0.034, 0.008, 0.0028, 0.3)


# The mane: a ruff of locks round the cheeks sweeping back, a crest from the brow back over the skull, the nape.
static func _mane(b) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9091
	for side: float in [-1.0, 1.0]:
		# the cheek ruff: from the cheeks behind the grin's corners, back, out and down, longest at the jowls
		for k in 9:
			var t := float(k) / 8.0
			var d := Vector3(side * lerpf(0.75, 0.95, t), lerpf(-0.62, 0.22, t), lerpf(0.42, -0.12, t))
			var root := on_head(d)
			var nrm := head_normal(d)
			var dir := Vector3(side * 0.55, lerpf(-0.55, 0.05, t), -0.75) + Vector3(0.0, 0.0, rng.randf_range(-0.1, 0.1))
			var ln := lerpf(0.085, 0.05, t) * rng.randf_range(0.85, 1.1)
			lock_at(b, root, nrm, dir, ln, 0.017, 0.0055, 0.35, Vector3(0.0, -0.15, 0.0))
		# a second, shorter row on the cheekbones, over the first's roots
		for k in 5:
			var t := float(k) / 4.0
			var d := Vector3(side * 0.8, lerpf(-0.35, 0.12, t), lerpf(0.5, 0.2, t))
			var root := on_head(d)
			var nrm := head_normal(d)
			var dir := Vector3(side * 0.7, lerpf(-0.45, -0.1, t), -0.6)
			lock_at(b, root, nrm, dir, 0.042 * rng.randf_range(0.85, 1.1), 0.013, 0.0045, 0.25)
		# the brows: a few short locks up and out off the brow ridge (white, shaggy, angry)
		for k in 3:
			var t := float(k) / 2.0
			var ax := lerpf(0.018, 0.058, t)
			var y := EYE_Y + 0.017 + 0.34 * (ax - EYE_X)
			var root := surface(ax * side, y) + Vector3(0.0, 0.0, -0.004)
			var dir := Vector3(side * 0.85, 0.5 + 0.15 * t, 0.15)
			lock_at(b, root, Vector3(0.0, 0.3, 1.0), dir, lerpf(0.024, 0.034, t), 0.011, 0.004, 0.2)
	# the crest: from the hairline back over the skull, longer toward the back
	for row in 3:
		var nk := 7 - row
		for k in nk:
			var u := (float(k) / (nk - 1)) * 2.0 - 1.0
			var d := Vector3(u * lerpf(0.55, 0.75, row / 2.0), lerpf(0.75, 0.85, row / 2.0), lerpf(0.45, -0.35, row / 2.0))
			var root := on_head(d)
			var nrm := head_normal(d)
			var dir := Vector3(u * 0.35, lerpf(0.3, -0.1, row / 2.0), -1.0)
			lock_at(b, root, nrm, dir, lerpf(0.06, 0.085, row / 2.0) * rng.randf_range(0.85, 1.1), 0.02, 0.006, 0.4)
	# the nape: hanging down the back of the neck
	for k in 7:
		var u := (float(k) / 6.0) * 2.0 - 1.0
		var d := Vector3(u * 0.7, lerpf(-0.05, 0.15, absf(u)), -1.0)
		var root := on_head(d)
		var nrm := head_normal(d)
		lock_at(b, root, nrm, Vector3(u * 0.35, -1.0, -0.4), 0.085 * rng.randf_range(0.85, 1.1), 0.02, 0.006, 0.2)


# His head's points in head-bone space (horns and halos sit on them): the top of the skull.
static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	head_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in (_cache["head_pts"] as PackedVector3Array):
		if p.y > HEAD_C.y + 0.015:
			out.append(to_bone * p)
	_cache["hull"] = out
	return out


# ---------------- the jaw ----------------

static func _jaw_r(d: Vector3) -> Vector3:
	var n := 2.3
	var rz := JAW_R.z * (1.0 if d.z > 0.0 else 0.8)
	var r := 1.0 / pow(pow(absf(d.x) / JAW_R.x, n) + pow(absf(d.y) / JAW_R.y, n) + pow(absf(d.z) / rz, n), 1.0 / n)
	var p := d * r
	var fz := smoothstep(0.0, 1.0, d.z)
	p.x *= 1.0 - 0.25 * fz * fz
	# the chin: a soft U, a little full and forward
	p.y -= 0.006 * smoothstep(0.4, 1.0, d.z) * smoothstep(0.0, -0.6, d.y)
	var top := grin(p.x) - GAP - JAW_C.y
	if p.y > top:
		p.y = top + (p.y - top) * 0.1
	return p


static func jaw_mesh() -> ArrayMesh:
	if _cache.has("jaw"):
		return _cache["jaw"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var c := HEAD_C + JAW_C
	b.paint(Color(1, 1, 1, 0.5), P_HEAD)
	_shell(b, c, 22, 40, _jaw_r)
	# small teeth up from the jaw's front edge, and two little fangs poking up outside the upper lip
	b.paint(Color(1, 1, 1, 1), P_TOOTH)
	for k in 8:
		var u := lerpf(-1.0, 1.0, (k + 0.5) / 8.0)
		var x := u * (MOUTH_W - 0.02)
		var top := grin(x) - GAP - JAW_C.y
		var root := c + _front_at(_jaw_r, x, top - 0.003, JAW_R) + Vector3(0.0, 0.0, -0.005)
		_tooth(b, root, Vector3(0.0, 1.0, 0.1).normalized(), 0.0065, 0.0036)
	for side: float in [-1.0, 1.0]:
		var x := 0.041 * side
		var top := grin(x) - GAP - JAW_C.y
		var root := c + _front_at(_jaw_r, x, top - 0.003, JAW_R) + Vector3(0.0, 0.0, -0.002)
		_tooth(b, root, Vector3(side * 0.12, 1.0, 0.2).normalized(), 0.017, 0.0052)
	# a beard of fur under the chin, hanging down and a little forward
	var rng := RandomNumberGenerator.new()
	rng.seed = 4417
	for k in 9:
		var u := (float(k) / 8.0) * 2.0 - 1.0
		var d := Vector3(u * 0.8, -0.85, 0.35 + 0.25 * (1.0 - absf(u))).normalized()
		var root := c + _jaw_r(d)
		lock_at(b, root, d, Vector3(u * 0.35, -1.0, 0.12), lerpf(0.11, 0.07, absf(u)) * rng.randf_range(0.9, 1.1),
				0.024, 0.007, 0.25)
	# the chin's beard: a shaggy tuft over the whole front of the chin, hanging down forward of the ruff and
	# drawing to a point (the longest locks in the middle), in two layers so no smooth chin shows between them
	for layer in 2:
		var nk := 10 - layer * 2
		for k in nk:
			var u := (float(k) / (nk - 1)) * 2.0 - 1.0
			var d := Vector3(u * lerpf(0.7, 0.5, layer), lerpf(-0.2, -0.5, layer) - 0.15 * absf(u), 0.95).normalized()
			var root := c + _jaw_r(d)
			var ln := lerpf(0.11, 0.075, absf(u)) * lerpf(1.0, 0.8, layer) * rng.randf_range(0.8, 1.15)
			var dir := Vector3(u * 0.22 + rng.randf_range(-0.12, 0.12), -1.0, 0.42 - 0.1 * layer)
			lock_at(b, root, d, dir, ln, lerpf(0.03, 0.026, layer), 0.008, 0.3,
					Vector3(rng.randf_range(-0.15, 0.15), 0.0, 0.25))
	_cache["jaw"] = finish_rigid(b.commit())
	return _cache["jaw"]


# ---------------- the crown: ram's horns and antlers of ice, a floating diamond ----------------

# Where the floating diamond turns (head-bone space; the shader's GEM_C).
static func gem_c() -> Vector3:
	return K.space("head") * (HEAD_C + Vector3(0.0, 0.142, 0.05))


# Fitted to whatever head the hull describes (scaled to its width, set on its top), as the Water Elemental's are.
static func crown(hull_pts: PackedVector3Array, mat: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "FrostCrown"
	var mi := MeshInstance3D.new()
	mi.name = "Crown"
	mi.mesh = _crown_mesh()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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


# The ram's horn (his left; the right mirrors it), from HEAD_C: up off the temple, back, round and down behind the ear,
# forward under it and curling out to a point beside the cheek.
const HORN := [Vector3(0.056, 0.058, 0.012), Vector3(0.085, 0.085, -0.012), Vector3(0.122, 0.088, -0.05),
		Vector3(0.15, 0.052, -0.075), Vector3(0.158, 0.0, -0.06), Vector3(0.148, -0.034, -0.018), Vector3(0.132, -0.036, 0.022),
		Vector3(0.126, -0.01, 0.044), Vector3(0.138, 0.014, 0.04)]
# An antler's main beam (his left) and its tines: [t along the beam, direction, length]
const ANTLER := [Vector3(0.03, 0.07, 0.05), Vector3(0.05, 0.12, 0.04), Vector3(0.072, 0.17, 0.025), Vector3(0.08, 0.215, 0.012),
		Vector3(0.076, 0.25, 0.005)]
const TINES := [[0.35, Vector3(0.55, 0.75, 0.25), 0.05], [0.6, Vector3(-0.35, 0.9, 0.1), 0.045], [0.78, Vector3(0.75, 0.6, -0.1), 0.04]]


static func _crown_mesh() -> ArrayMesh:
	if _cache.has("crown"):
		return _cache["crown"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var tb := K.space("head")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7301
	for side: float in [-1.0, 1.0]:
		var sx := Vector3(side, 1.0, 1.0)
		# the ram's horn: ridged rings round it, thick at the root, to a point
		var pts := []
		for q: Vector3 in HORN:
			pts.append(tb * (HEAD_C + q * sx))
		var path := K.spline(pts, 64)
		var cnt := path.size()
		b.group()
		b.paint(Color(1, 1, 1, 1), P_HORN)
		var base: int = b.v.size()
		b.sweep(path, tb.basis * Vector3.UP, 12, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 12.0
			var r := lerpf(0.021, 0.004, pow(t, 0.85))
			var ridge := 1.0 + 0.1 * pow(absf(sin(t * 42.0)), 3.0) * (1.0 - 0.7 * t)
			# flatter on its outer face (a ram's horn is a rounded triangle)
			var flat := 1.0 - 0.15 * maxf(cos(a), 0.0)
			return Vector2(cos(a) * r * ridge * flat, sin(a) * r * ridge), true)
		for i in range(base, b.v.size()):
			var t := float((i - base) / 12) / (cnt - 1) if i - base < cnt * 12 else (0.0 if i == b.v.size() - 2 else 1.0)
			b.uv2[i] = Vector2(clampf(t, 0.0, 1.0), 0.0)
		# the antler: a faceted beam of ice up off the brow, three tines, crystals at their points
		var ap := []
		for q: Vector3 in ANTLER:
			ap.append(HEAD_C + q * sx)
		var main := K.spline(ap, 14)
		var mp := []
		for p: Vector3 in main:
			mp.append(tb * p)
		beam(b, mp, tb.basis * Vector3.BACK, 6, func(t: float) -> float: return lerpf(0.0105, 0.0035, t) * (1.0 - 0.6 * smoothstep(0.85, 1.0, t)), 0.6, 0.6)
		for tn in TINES:
			var at: Vector3 = main[int(float(tn[0]) * (main.size() - 1))]
			var dir: Vector3 = (tn[1] as Vector3) * sx
			var ln: float = tn[2]
			var tp := K.spline([at, at + dir * ln * 0.5 + Vector3(0, 0.004, 0), at + dir * ln + Vector3(0, 0.012, 0)], 6)
			var tpp := []
			for p: Vector3 in tp:
				tpp.append(tb * p)
			beam(b, tpp, tb.basis * Vector3.BACK, 5, func(t: float) -> float: return lerpf(0.0065, 0.0022, t) * (1.0 - 0.7 * smoothstep(0.8, 1.0, t)), 0.7, 0.7)
		# small crystals at the antler's root on the brow (it grows out of a knot of ice)
		for k in 3:
			var a := TAU * k / 3.0 + 0.4
			var root := HEAD_C + (ANTLER[0] as Vector3) * sx + Vector3(cos(a) * 0.008 * side, -0.006, sin(a) * 0.008)
			var dir := Vector3(side * (0.4 + 0.3 * cos(a)), 1.0, 0.35 + 0.4 * sin(a))
			crystal(b, tb * root, tb.basis * dir, 0.026 + 0.008 * k, 0.0055, 5, 0.35, rng.randf() * 3.0, 0.6, 0.7)
		# a small diamond floating beside the big one
		diamond(b, tb * (HEAD_C + Vector3(0.042 * side, 0.118, 0.06)), tb.basis * Vector3(side * 0.25, 1.0, 0.0), 0.022, 0.012, 0.0085, 6, 0.7, 0.9, P_SHARD, 0.3 + 0.4 * side)
	# the big diamond floating over the brow: tall above its girdle, short below
	diamond(b, gem_c(), tb.basis * Vector3.UP, 0.05, 0.026, 0.017, 8, 0.75, 1.0, P_GEM)
	_cache["crown"] = finish_rigid(b.commit())
	return _cache["crown"]


# ---------------- the materials ----------------

static func own(shared: ShaderMaterial) -> ShaderMaterial:
	var o := ShaderMaterial.new()
	o.shader = shared.shader
	for u in shared.shader.get_shader_uniform_list():
		o.set_shader_parameter(u["name"], shared.get_shader_parameter(u["name"]))
	return o


static func params() -> Dictionary:
	var out := {}
	for k in PALETTE:
		out[k + "_col"] = Color(PALETTE[k])
	return out


static func _v3(p: Vector3) -> String:
	return "%.5f, %.5f, %.5f" % [p.x, p.y, p.z]


static func code(src: String) -> String:
	return src.replace("$HC", _v3(HEAD_C)).replace("$EX", "%.4f" % EYE_X).replace("$EY", "%.4f" % EYE_Y) \
			.replace("$ES", "%.4f" % EYE_SLANT).replace("$MY", "%.4f" % MOUTH_Y).replace("$MK", "%.4f" % MOUTH_K) \
			.replace("$MW", "%.4f" % MOUTH_W).replace("$GEM", _v3(gem_c())).replace("$AY", "%.4f" % M.ARM_Y)


static func material() -> ShaderMaterial:
	return K.material("frost_demon", "shader_type spatial;\nrender_mode diffuse_burley;\n" + code(UNIFORMS + SHADER_V) + NOISE + code(SHADER_F), params())


static func veil() -> ShaderMaterial:
	return K.material("frost_demon_veil", VEIL_HEAD + UNIFORMS + VEIL_V + NOISE + VEIL_F, params())


const UNIFORMS := """
uniform vec3 fur_col; uniform vec3 fur_dark_col; uniform vec3 fur_tip_col; uniform vec3 sheen_col;
uniform vec3 skin_col; uniform vec3 skin_dark_col; uniform vec3 nose_col; uniform vec3 lip_col; uniform vec3 maw_col;
uniform vec3 tongue_col; uniform vec3 tooth_col;
uniform vec3 ice_deep_col; uniform vec3 ice_col; uniform vec3 ice_edge_col; uniform vec3 glow_col; uniform vec3 glow_hot_col;
uniform vec3 lilac_col; uniform vec3 snow_col; uniform vec3 snow_shade_col;
"""

# Integer-hash lattice noise and the helpers every shader of his shares (after the uniforms and varyings).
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
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
// the thin walls between cells of a 3D lattice (fracture planes in ice): 1 on a wall, fading with the distance
float walls(vec3 q, float w) {
	ivec3 i = ivec3(floor(q));
	vec3 f = fract(q);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				ivec3 o = ivec3(x, y, z);
				vec3 c = vec3(o) + hv(i + o) * 0.85 + 0.075 - f;
				float d = dot(c, c);
				if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
			}
		}
	}
	float e = sqrt(d2) - sqrt(d1);
	float fw = max(fwidth(e), 1e-3);
	return (1.0 - smoothstep(w - fw, w + fw, e)) * (1.0 - smoothstep(0.25, 0.6, fw));
}
// a 2D version (the wings' panes, the glyph plates' frost)
vec2 cell2(vec2 q) {
	ivec2 i = ivec2(floor(q));
	vec2 f = fract(q);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			ivec2 o = ivec2(x, y);
			vec3 h = hv(ivec3(i + o, 7));
			vec2 c = vec2(o) + h.xy * 0.8 + 0.1 - f;
			float d = dot(c, c);
			if (d < d1) { d2 = d1; d1 = d; id = h.z; } else if (d < d2) { d2 = d; }
		}
	}
	return vec2(sqrt(d2) - sqrt(d1), id);
}
// glints: tiny bright specks that twinkle as the view moves (snow, frost)
float glint(vec3 p, vec3 v, float scale) {
	vec3 q = p * scale;
	ivec3 i = ivec3(floor(q));
	vec3 h = hv(i);
	if (h.x < 0.86) { return 0.0; }
	float d = length(fract(q) - 0.5 - (h - 0.5) * 0.5);
	float fw = max(fwidth(d), 1e-3);
	float spot = 1.0 - smoothstep(0.08 - fw, 0.14 + fw, d);
	float tw = pow(max(sin(dot(v, h * 40.0) + h.y * 30.0), 0.0), 8.0);
	return spot * tw * (1.0 - smoothstep(0.2, 0.5, fw));
}
"""

const SHADER_V := """
uniform float mouth_open = 0.0;   // (0 shut .. 1 the jaw dropped its widest: scripts/mouth_rig.gd, on its own copy)
varying vec3 rp;
varying vec3 rn;
varying float part;
varying vec3 vin;
varying vec2 u2;
varying vec4 vc;

const vec3 HEAD_C = vec3($HC);
const vec2 EYE = vec2($EX, $EY);
const float SLANT = $ES;
const float MOUTH_Y = $MY;
const float MOUTH_K = $MK;
const float MOUTH_W = $MW;
const vec3 GEM_C = vec3($GEM);
const float ARM_Y = $AY;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	rn = CUSTOM1.xyz;
	u2 = UV2;
	vc = COLOR;
	if (abs(part - 9.0) < 0.5) {
		// a floating shard bobs and drifts on its own rhythm
		float ph = COLOR.b * 6.2832;
		VERTEX += vec3(sin(TIME * 0.7 + ph * 1.3) * 0.003, sin(TIME * 1.4 + ph) * 0.007, cos(TIME * 0.9 + ph) * 0.003);
	} else if (abs(part - 11.0) < 0.5) {
		// the crown's diamond turns slowly about its own upright and bobs
		float a = TIME * 0.7;
		vec3 o = VERTEX - GEM_C;
		float ca = cos(a);
		float sa = sin(a);
		VERTEX = GEM_C + vec3(o.x * ca + o.z * sa, o.y, -o.x * sa + o.z * ca) + vec3(0.0, sin(TIME * 1.3) * 0.006, 0.0);
		NORMAL = vec3(NORMAL.x * ca + NORMAL.z * sa, NORMAL.y, -NORMAL.x * sa + NORMAL.z * ca);
	}
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vin = normalize(VERTEX - cam);
}
"""

const SHADER_F := """
float aa3(float v, vec3 q) { vec3 w = fwidth(q); return mix(v, 0.5, smoothstep(0.35, 1.0, max(w.x, max(w.y, w.z)))); }

// A height on the surface turned into a bent normal (surface-gradient bump; no tangents needed).
vec3 bumped(vec3 n, vec3 pos, float h) {
	vec3 dpdx = dFdx(pos);
	vec3 dpdy = dFdy(pos);
	vec3 r1 = cross(dpdy, n);
	vec3 r2 = cross(n, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * n - grad);
}

// Which way the fur lies at a point of his body at rest: down his trunk and legs, out along his arms, back over his
// head.
vec3 body_flow(vec3 p) {
	float ax = abs(p.x);
	vec3 f = vec3(0.0, -1.0, 0.0);
	if (p.y > 1.6 && ax > 0.24) {
		f = mix(f, vec3(sign(p.x), -0.2, 0.0), smoothstep(0.24, 0.34, ax));
	}
	if (p.y > 1.97) {
		f = mix(f, vec3(0.0, -0.35, -1.0), smoothstep(1.97, 2.03, p.y));
	}
	return normalize(f);
}

// Fur: strands along the flow, gathered in clumps; its colour, and its height (for the bump) in h. The noise is 3D,
// squeezed along the flow. `shag` 0 short and close (the belly), 1 long and shaggy.
vec3 fur(vec3 p, vec3 n, vec3 flow, float tip, float graze, float shag, out float h) {
	vec3 f = flow - n * dot(flow, n);
	if (dot(f, f) < 1e-5) { f = cross(n, vec3(0.0, 0.0, 1.0)); }
	f = normalize(f);
	float along = dot(p, f);
	float sq = mix(0.45, 0.2, shag);
	// (turned off the lattice axes: squeezed along an axis the value noise came out in visible blocks)
	const mat3 RT = mat3(vec3(0.7477, 0.5783, -0.3261), vec3(-0.3261, 0.7477, 0.5783), vec3(0.5783, -0.3261, 0.7477));
	vec3 q1 = RT * (p * 50.0 + f * along * (50.0 * sq - 50.0));
	vec3 q2 = RT * (p * 170.0 + f * along * (170.0 * sq - 170.0));
	float clump = aa3(n3(q1 + vec3(1.3, 0.0, 0.0)), q1 * 1.6);
	float strand = aa3(n3(q2 + vec3(4.1, 0.0, 0.0)), q2 * 1.4);
	float calm = mix(1.0, 0.35, graze);
	clump = mix(0.5, clump, calm);
	strand = mix(0.5, strand, calm);
	float v = mix(0.45, 0.72, shag) * clump + mix(0.55, 0.28, shag) * strand;
	// short close fur (the belly) is calmer: it read as a blotchy noise
	float close = mix(0.45, 1.0, shag);
	clump = mix(0.5, clump, close);
	strand = mix(0.5, strand, close);
	v = mix(0.5, v, close);
	h = (strand * 0.0003 + clump * mix(0.0004, 0.0013, shag)) * calm;
	// colour mostly from the fine strands: the clumps shade only a little (big clumps read as camouflage blotches)
	float vt = 0.3 * clump + 0.7 * strand;
	vec3 c = mix(mix(fur_dark_col, fur_col, 0.55), fur_col, smoothstep(0.15, 0.6, vt));
	c = mix(c, fur_dark_col, (1.0 - smoothstep(0.08, 0.32, vt)) * 0.42 * shag);
	c = mix(c, fur_tip_col, tip * smoothstep(0.5, 0.9, vt));
	return c;
}

// Ice, opaque but looking through itself: fracture planes seen along the view ray at two depths, a cold glow deep
// inside (brightest looking straight in), its thin edges pale where the light passes through.
vec3 ice(vec3 p, vec3 v, float facing, float tint, float glow, float fine, inout vec3 emit) {
	vec3 q1 = p + v * 0.008;
	vec3 q2 = p + v * 0.022;
	float w1 = walls(q1 * fine, 0.035);
	float w2 = walls(q2 * fine * 0.55 + vec3(3.1, 0.0, 1.7), 0.03);
	float cloud = n3(q2 * 60.0);
	vec3 c = mix(ice_deep_col, ice_col, 0.3 + 0.4 * tint + 0.25 * cloud);
	float fr = pow(1.0 - facing, 2.2);
	c = mix(c, ice_edge_col, w1 * 0.3 + w2 * 0.14);
	c = mix(c, ice_edge_col, fr * 0.8);
	emit += lin(glow_col) * (glow * (0.12 + 0.35 * facing * facing) * (0.7 + 0.6 * cloud) + w1 * 0.16 * glow + w2 * 0.06);
	emit += lin(ice_edge_col) * fr * 0.18;
	return c;
}

float seg(vec2 q, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float t = clamp(dot(q - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(q - a - ab * t);
}

// The glowing frost marks on his chest: veins branching up and out over each pectoral from a line down his
// breastbone splitting round his belly. Returns the line (x) and a soft halo round it (y).
vec2 marks(vec3 p) {
	if (p.z < 0.0 || p.y < 1.25 || p.y > 1.86) { return vec2(0.0); }
	float ax = abs(p.x);
	float d = 9.0;
	// frost veins: branches off the breastbone up and out over each pectoral, each with a twig (a fern of frost)
	vec2 q = vec2(ax, p.y);
	for (int k = 0; k < 3; k++) {
		float yk = 1.70 - 0.05 * float(k);
		vec2 a0 = vec2(0.0, yk);
		vec2 a1 = vec2(0.075 + 0.01 * float(k), yk + 0.05 - 0.008 * float(k));
		d = min(d, seg(q, a0, a1));
		vec2 m = mix(a0, a1, 0.55);
		d = min(d, seg(q, m, m + vec2(0.028, -0.004)));
		d = min(d, seg(q, a1, a1 + vec2(0.022, -0.026)));
	}
	// down the breastbone, then splitting round the belly's sides
	if (p.y > 1.48 && p.y < 1.72) { d = min(d, abs(ax - 0.0)); }
	float split = clamp((1.48 - p.y) / 0.2, 0.0, 1.0);
	if (p.y < 1.49 && p.y > 1.27) { d = min(d, abs(ax - mix(0.0, 0.085, sqrt(split)))); }
	// short chevrons on his ribs
	for (int k = 0; k < 3; k++) {
		float yk = 1.6 - 0.055 * float(k);
		float xk = 0.16 + 0.01 * float(k);
		float dd = abs((p.y - yk) + 0.45 * (ax - xk));
		if (ax > xk - 0.035 && ax < xk + 0.02) { d = min(d, dd); }
	}
	float fw = max(fwidth(d), 1e-4);
	return vec2(1.0 - smoothstep(0.0018 - fw, 0.0032 + fw, d), exp(-d * d / 0.00006));
}

// His muscles carved into the fur, and the hollows of his body (rest position and rest normal): returns a height for
// the bump (grooves negative), and in occ how deep in a fold or a groove a point is (the cool shading there).
float relief(vec3 p, vec3 n, out float occ) {
	float ax = abs(p.x);
	float front = smoothstep(0.15, 0.55, n.z) * step(0.0, p.z);
	float groove = 0.0;
	occ = 0.0;
	if (p.y > 1.2 && p.y < 1.85) {
		// the abdominals: the line down the middle, three arched lines across, the outer edges
		float inabs = smoothstep(0.128, 0.105, ax) * smoothstep(1.27, 1.33, p.y) * smoothstep(1.625, 1.575, p.y);
		float mid = exp(-pow(ax / 0.0055, 2.0));
		float across = 0.0;
		for (int k = 0; k < 3; k++) {
			float yl = 1.545 - 0.072 * float(k) + 1.6 * ax * ax;
			across = max(across, exp(-pow((p.y - yl) / 0.0055, 2.0)) * smoothstep(0.004, 0.012, ax));
		}
		float outer = exp(-pow((ax - 0.106) / 0.007, 2.0)) * smoothstep(1.27, 1.33, p.y) * smoothstep(1.64, 1.58, p.y);
		groove = max(max(mid, across) * inabs, outer);
		// the pectorals: a groove along each one's lower edge, the cleft between them
		float pe = p.y - (1.632 + 1.4 * (ax - 0.1) * (ax - 0.1));
		float pedge = exp(-pow(pe / 0.0075, 2.0)) * smoothstep(0.215, 0.17, ax) * smoothstep(0.004, 0.03, ax);
		float cleft = exp(-pow(ax / 0.009, 2.0)) * smoothstep(1.6, 1.64, p.y) * smoothstep(1.82, 1.75, p.y);
		groove = max(groove, max(pedge, cleft));
		groove *= front;
		// the shade under each pectoral and down the cleft
		occ += (smoothstep(0.0, -0.025, pe) * smoothstep(-0.07, -0.025, pe) * smoothstep(0.2, 0.15, ax) * 0.35 + cleft * 0.5) * front;
		// the armpits
		occ += exp(-pow((ax - 0.215) / 0.045, 2.0) - pow((p.y - 1.7) / 0.075, 2.0)) * 0.85;
	}
	// the inner thighs and the crotch, the backs of the knees
	float inward = smoothstep(-0.15, -0.7, n.x * sign(p.x));
	occ += inward * smoothstep(0.6, 0.78, p.y) * smoothstep(1.12, 0.98, p.y) * 0.4;
	occ += exp(-pow((p.y - 0.635) / 0.05, 2.0)) * smoothstep(-0.2, -0.75, n.z) * 0.8 * step(p.y, 1.0);
	occ += groove * 0.55;
	occ = clamp(occ, 0.0, 1.0);
	return -0.0028 * groove;
}

// Where his forearm has turned to ice (the frost line jagged round it), 0..1.
float iced(vec3 p) {
	float ax = abs(p.x);
	if (p.y < 1.6 || ax < 0.55) { return 0.0; }
	float a = atan(p.z, p.y - ARM_Y);
	float edge = 0.735 + 0.022 * sin(a * 5.0 + 1.3) + 0.012 * sin(a * 11.0) + 0.02 * (n3(p * 70.0) - 0.5);
	float fw = max(fwidth(ax), 1e-4);
	return smoothstep(edge - fw, edge + fw, ax);
}

void fragment() {
	vec3 c = vec3(0.8);
	vec3 emit = vec3(0.0);
	float rough = 0.75;
	float spec = 0.3;
	float coat = 0.0;
	float rim = 0.35;
	vec3 back = vec3(0.0);
	vec3 v = normalize(vin);
	float crease = 0.0;
	if (dot(NORMAL, VIEW) < 0.0) {
		NORMAL = -NORMAL;
		crease = 1.0;
	}
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float graze = 1.0 - smoothstep(0.08, 0.45, facing);
	if (part < 0.5 || abs(part - 10.0) < 0.5 || abs(part - 5.0) < 0.5 || abs(part - 12.0) < 0.5) {
		// ---- fur (the body, the head, the locks, the ears)
		vec3 flow = body_flow(rp);
		float tip = 0.6;
		float shag = 0.75;
		if (abs(part - 5.0) < 0.5) {
			flow = normalize(vc.rgb * 2.0 - 1.0);
			tip = smoothstep(0.2, 1.0, UV.y);
			shag = 1.0;
		} else if (part < 0.5) {
			// short and close over his belly and the front of his chest (the muscles read), shaggy elsewhere
			float belly = smoothstep(0.02, 0.07, rp.z - 0.0) * smoothstep(0.17, 0.08, abs(rp.x)) * smoothstep(1.22, 1.3, rp.y) * smoothstep(1.78, 1.68, rp.y);
			shag = mix(0.8, 0.15, belly);
		} else if (abs(part - 10.0) < 0.5) {
			shag = 0.55;
		}
		float h;
		vec3 base = fur(rp, normalize(rn), flow, tip, graze, shag, h);
		c = base;
		rough = 0.82;
		spec = 0.22;
		rim = 0.4;
		back = lin(sheen_col) * 0.12;
		// cool shade in the folds (the crotch, under the arms)
		c *= 1.0 - 0.3 * crease;
		// cool shade (white fur under a sky reads flat): the undersides, and on his body the folds and the grooves of
		// his muscles, lilac-blue; frost-blue toward his hands and feet; a cold rim
		vec3 rnn = normalize(rn);
		float down = smoothstep(0.15, -0.8, rnn.y);
		c *= mix(vec3(1.0), vec3(0.78, 0.81, 0.95), down * 0.65);
		if (part < 0.5) {
			float occ;
			h += relief(rp, rnn, occ);
			c *= mix(vec3(1.0), vec3(0.56, 0.6, 0.84), occ);
		}
		if (part < 0.5 || abs(part - 5.0) < 0.5) {
			float toward = smoothstep(0.48, 0.72, abs(rp.x)) * step(1.6, rp.y) * step(rp.y, 1.95) + smoothstep(0.6, 0.15, rp.y);
			c = mix(c, c * vec3(0.74, 0.86, 1.0), clamp(toward, 0.0, 1.0) * 0.65);
		}
		emit += lin(sheen_col) * pow(1.0 - facing, 3.0) * 0.14;
		if (part < 0.5) {
			// the forearms turn to ice past a jagged frost line, a crust of frost along it
			float ic = iced(rp);
			float ax = abs(rp.x);
			if (ic > 0.0) {
				float ie = 0.0;
				vec3 ci = ice(rp, v, facing, 0.55, 0.55, 55.0, emit);
				c = mix(c, ci, ic);
				rough = mix(rough, 0.07, ic);
				spec = mix(spec, 0.75, ic);
				coat = ic;
				rim = mix(rim, 0.1, ic);
				back *= 1.0 - ic;
				h *= 1.0 - ic;
			}
			float a = atan(rp.z, rp.y - ARM_Y);
			float edge = 0.735 + 0.022 * sin(a * 5.0 + 1.3) + 0.012 * sin(a * 11.0) + 0.02 * (n3(rp * 70.0) - 0.5);
			float frost = (rp.y > 1.6 ? exp(-pow((ax - edge) / 0.012, 2.0)) : 0.0);
			c = mix(c, snow_col, frost * 0.7);
			emit += lin(glow_col) * frost * 0.08;
			// the shins and feet: packed snow in the fur, glinting
			float sn = smoothstep(0.36, 0.16, rp.y) * (0.75 + 0.25 * n3(rp * 40.0));
			c = mix(c, mix(mix(vec3(0.76, 0.87, 1.0), snow_col, 0.45), snow_shade_col, 0.3 * (1.0 - facing)), sn * 0.6);
			emit += lin(glow_hot_col) * glint(rp, v, 260.0) * (0.4 + 1.2 * sn) * (1.0 - ic);
			// the frost marks on his chest, glowing
			vec2 mk = marks(rp);
			c = mix(c, mix(glow_col, glow_hot_col, 0.5), mk.x * 0.85);
			c = mix(c, glow_col * 0.9 + fur_col * 0.1, mk.y * 0.25);
			emit += lin(glow_col) * (mk.x * 2.2 + mk.y * 0.25) * (0.75 + 0.25 * sin(TIME * 1.6 - rp.y * 12.0));
			h *= 1.0 - mk.x;
		}
		if (abs(part - 12.0) < 0.5) {
			// the ear: blue-grey skin on its front (the hollow), fur behind
			float inner = smoothstep(0.15, 0.6, rn.z);
			c = mix(c, mix(skin_col, lilac_col, 0.35), inner * 0.7);
			h *= 1.0 - inner;
		}
		if (abs(part - 10.0) < 0.5) {
			// the face: blue-grey skin round the eyes and over the muzzle, the nose pad, the lips, the maw
			vec3 q = rp - HEAD_C;
			float ax = abs(q.x);
			float front = smoothstep(0.02, 0.06, q.z);
			vec2 e = vec2(ax - EYE.x, q.y - EYE.y - SLANT * (ax - EYE.x));
			float eyes = exp(-pow(e.x / 0.027, 2.0) - pow(e.y / 0.017, 2.0));
			float muzzle = exp(-pow(q.x / 0.038, 2.0) - pow((q.y + 0.03) / 0.03, 4.0));
			float ridge = exp(-pow(q.x / 0.012, 2.0)) * smoothstep(0.03, 0.0, q.y) * smoothstep(-0.03, -0.01, q.y);
			float skin = clamp(max(max(eyes, muzzle), ridge) * front * 1.25 - 0.15, 0.0, 1.0);
			skin *= 1.0 - smoothstep(0.45, 1.0, n3(rp * 180.0)) * 0.5 * (1.0 - skin);
			vec3 sk = mix(skin_col, skin_dark_col, 0.4 * (1.0 - smoothstep(0.0, 0.03, q.y + 0.04)));
			sk = mix(sk, skin_dark_col, exp(-pow(e.x / 0.022, 2.0) - pow(e.y / 0.013, 2.0)) * 0.6);
			c = mix(c, sk, skin);
			rough = mix(rough, 0.5, skin);
			spec = mix(spec, 0.35, skin);
			h *= 1.0 - skin;
			// the eyes' glow on the skin round them
			emit += lin(glow_col) * exp(-pow(e.x / 0.024, 2.0) - pow(e.y / 0.016, 2.0)) * 0.12 * front;
			// under the heavy brow: a deep cool shade over the eyes' sockets
			float under = exp(-pow((ax - 0.042) / 0.035, 2.0) - pow((q.y - EYE.y - 0.006 - 0.34 * (ax - EYE.x)) / 0.008, 2.0)) * front;
			c *= mix(vec3(1.0), vec3(0.55, 0.58, 0.8), under * 0.7);
			// the nose: a rounded beast's nose, dark blue-grey and glossy, wider than tall, two nostrils under it
			vec2 nq = vec2(q.x / 0.021, (q.y + 0.014) / 0.0125);
			float nr = length(nq * vec2(1.0, 1.0 + 0.25 * step(0.0, nq.y)));
			float nose = (1.0 - smoothstep(0.85, 1.0, nr)) * front;
			float nostril = exp(-pow((ax - 0.009) / 0.0045, 2.0) - pow((q.y + 0.02) / 0.0028, 2.0)) * front;
			float shine = exp(-pow(q.x / 0.008, 2.0) - pow((q.y + 0.008) / 0.004, 2.0));
			vec3 nc = mix(nose_col, nose_col * 1.5 + vec3(0.06), smoothstep(-0.6, 0.8, nq.y) * 0.5);
			nc = mix(nc, vec3(0.02, 0.025, 0.06), nostril);
			c = mix(c, nc, nose);
			emit += lin(sheen_col) * shine * nose * 0.08;
			rough = mix(rough, 0.22, nose);
			spec = mix(spec, 0.65, nose);
			bool jaw = vc.a < 0.75;
			float ym = MOUTH_Y + MOUTH_K * q.x * q.x;
			if (!jaw) {
				// the philtrum: a dark line down from the nose to the lip
				float phil = (1.0 - smoothstep(0.0012, 0.0025, abs(q.x))) * smoothstep(ym + 0.002, ym + 0.006, q.y) * smoothstep(-0.02, -0.026, q.y) * front;
				c = mix(c, lip_col, phil * 0.8);
				float maw = smoothstep(ym + 0.0015, ym - 0.004, q.y) * smoothstep(MOUTH_W + 0.012, MOUTH_W - 0.004, ax) * step(0.03, q.z);
				float lip = exp(-pow((q.y - ym - 0.003) / 0.003, 2.0)) * smoothstep(MOUTH_W + 0.012, MOUTH_W - 0.01, ax) * step(0.03, q.z);
				c = mix(c, lip_col, lip * 0.85);
				c = mix(c, maw_col, maw);
				emit = mix(emit, lin(glow_col) * (0.04 + 0.5 * mouth_open), maw);
				rough = mix(rough, 0.4, maw);
			} else {
				// the jaw: the floor of the mouth (its flat top) a blue tongue in the dark, a dark lip round it
				float top = ym - 0.003;
				float floor_m = smoothstep(0.35, 0.7, rn.y) * smoothstep(top - 0.01, top - 0.003, q.y);
				float tongue = floor_m * (1.0 - smoothstep(0.022, 0.03, ax)) * smoothstep(0.0, 0.03, q.z);
				float gum = exp(-pow((q.y - top + 0.003) / 0.003, 2.0)) * step(0.02, q.z);
				c = mix(c, lip_col, gum * 0.8);
				c = mix(c, maw_col, floor_m);
				c = mix(c, tongue_col * 0.7, tongue);
				emit = mix(emit, lin(glow_col) * (0.03 + 0.4 * mouth_open), floor_m);
				// the chin: fur
			}
		}
		NORMAL = bumped(NORMAL, VERTEX, h);
	} else if (part < 2.5) {
		// claws: ice, deep at the root, pale and glowing at the point
		float t = UV.y;
		c = ice(rp, v, facing, 0.3 + 0.6 * t, 0.4 + 0.5 * t, 70.0, emit);
		c = mix(c, ice_edge_col, smoothstep(0.7, 1.0, t) * 0.6);
		emit += lin(glow_col) * smoothstep(0.75, 1.0, t) * 0.5;
		rough = 0.06;
		spec = 0.85;
		coat = 1.0;
		rim = 0.1;
	} else if (part < 3.5) {
		// the eyes: glowing ice-blue, a hot white core, no pupils; a blink now and then
		vec3 q = rp - HEAD_C;
		float ax = abs(q.x);
		vec2 e = vec2(ax - EYE.x, q.y - EYE.y - SLANT * (ax - EYE.x));
		float lit = 1.0 - smoothstep(0.0, 0.016, length(e * vec2(1.0, 1.5)));
		c = mix(glow_col, glow_hot_col, lit);
		float bt = fract(TIME / 4.7 + 0.37);
		float shut = 1.0 - smoothstep(0.0, 0.02, abs(bt - 0.02));
		float lid = smoothstep(-0.001, 0.001, e.y - mix(0.013, -0.013, shut));
		emit = lin(c) * 3.0;
		c = mix(c * 0.5, skin_dark_col, lid);
		emit *= 1.0 - lid;
		rough = 0.05;
		coat = 1.0;
		rim = 0.0;
	} else if (part < 4.5) {
		// teeth: white with an icy edge
		c = mix(tooth_col, ice_edge_col, pow(1.0 - facing, 2.0) * 0.6) * (0.85 + 0.15 * facing);
		emit += lin(ice_edge_col) * 0.04;
		rough = 0.18;
		spec = 0.7;
		rim = 0.1;
	} else if (part < 6.5 || abs(part - 8.0) < 0.5 || abs(part - 9.0) < 0.5 || abs(part - 11.0) < 0.5) {
		// crystals: ice with flat facets and bright edges (UV.x across a facet, UV2.x how far up a point's facet)
		float hgt = u2.x;
		float u = UV.x;
		float across = (min(u, 1.0 - u) - 0.5 * hgt) / max(0.5 - 0.5 * hgt, 1e-3);
		float fw = max(fwidth(across), 1e-3);
		float edge = 1.0 - smoothstep(0.0, 0.07 + fw, across);
		float ring = 1.0 - smoothstep(0.0, 0.05 + fwidth(hgt), hgt);
		ring *= step(0.001, UV.y) * step(UV.y, 0.999);
		float tint = vc.r;
		float gl = vc.g;
		c = ice(rp, v, facing, tint, gl, 45.0, emit);
		float e2 = max(edge, ring * 0.7);
		c = mix(c, ice_edge_col, e2 * 0.7);
		emit += lin(glow_hot_col) * e2 * 0.18 * gl;
		// toward the point: paler, a bright glow in the tip
		c = mix(c, ice_edge_col, smoothstep(0.75, 1.0, UV.y) * 0.35);
		emit += lin(glow_col) * smoothstep(0.8, 1.0, UV.y) * 0.35 * gl;
		// a frosted foot where it grows out of him
		c = mix(c, snow_col, (1.0 - smoothstep(0.0, 0.18, UV.y)) * 0.5 * step(hgt, 0.001));
		if (abs(part - 8.0) < 0.5) {
			// the plate's face: a square spiral glowing in it
			vec2 sq = (UV - 0.5) * 2.0;
			float dch = max(abs(sq.x), abs(sq.y));
			float per;
			if (abs(sq.x) >= abs(sq.y)) {
				per = sq.x > 0.0 ? (0.125 + 0.125 * sq.y / max(dch, 1e-3)) : (0.625 - 0.125 * sq.y / max(dch, 1e-3));
			} else {
				per = sq.y > 0.0 ? (0.375 - 0.125 * sq.x / max(dch, 1e-3)) : (0.875 + 0.125 * sq.x / max(dch, 1e-3));
			}
			float spiral = fract(dch * 3.2 - per);
			float sw = max(fwidth(dch * 3.2), 1e-3);
			float line = (1.0 - smoothstep(0.16 - sw, 0.16 + sw, abs(spiral - 0.5) * 2.0 - 0.66)) * step(dch, 0.86) * step(0.12, dch);
			float frame = (1.0 - smoothstep(0.05, 0.05 + sw, abs(dch - 0.93)));
			float glyph = max(line, frame) * vc.a;
			c = mix(c, glow_hot_col, glyph * 0.8);
			emit += lin(glow_col) * glyph * (1.4 + 0.5 * sin(TIME * 1.7));
		}
		if (abs(part - 11.0) < 0.5) {
			emit += lin(glow_col) * 0.35 * (0.8 + 0.2 * sin(TIME * 2.0));
		}
		rough = 0.05;
		spec = 0.8;
		coat = 1.0;
		rim = 0.05;
	} else if (part < 7.5) {
		// the ram's horns: ice, ridged, frosted white in the grooves, glowing toward the point
		float t = u2.x;
		c = ice(rp, v, facing, 0.25 + 0.5 * t, 0.35 + 0.4 * t, 60.0, emit);
		float groove = 1.0 - smoothstep(0.0, 0.45, abs(sin(t * 42.0 * 0.5 + 0.0)));
		c = mix(c, snow_col, groove * 0.35 * (1.0 - t));
		emit += lin(glow_col) * smoothstep(0.82, 1.0, t) * 0.6;
		rough = 0.1;
		spec = 0.7;
		coat = 0.8;
		rim = 0.1;
	} else if (abs(part - 13.0) < 0.5) {
		// the hands: smooth clear ice, a frost crust at the wrist
		c = ice(rp, v, facing, 0.5, 0.6, 55.0, emit);
		rough = 0.06;
		spec = 0.8;
		coat = 1.0;
		rim = 0.1;
	}
	ALBEDO = lin(c);
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = emit;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.15;
	RIM = rim;
	RIM_TINT = 0.6;
	BACKLIGHT = back;
}
"""

# The veil: snow, see-through, both sides drawn: ribbons spiralling round his legs and hips, and the snow whirling
# round each foot. Streaks of snow run along each ribbon (round each whirl) with TIME, so it swirls; its edges and
# ends fray into wisps; glints twinkle in it.
const VEIL_HEAD := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, diffuse_burley;
"""

const VEIL_V := """
varying vec3 rp;
varying float part;
varying vec4 vc;
void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vc = COLOR;
}
"""

const VEIL_F := """
void fragment() {
	float facing = abs(dot(NORMAL, VIEW));
	float fr = pow(1.0 - facing, 2.0);
	vec3 c;
	float a;
	vec3 emit = vec3(0.0);
	float ph = vc.r * 6.2832;
	if (part < 0.5) {
		float t = UV.x;
		float s = UV.y;
		// streaks running along the ribbon, drifting down it
		float run = t * 9.0 - TIME * 0.55 + ph;
		float st = n3(vec3(run * 2.0, s * 7.0, ph));
		float st2 = n3(vec3(run * 5.0, s * 19.0, ph + 3.0));
		float strand = n3(vec3(run * 1.3, s * 16.0, ph + 7.0));
		float dens = smoothstep(0.32, 0.78, 0.5 * strand + 0.35 * st + 0.15 * st2) * 1.2 + 0.14;
		// frayed edges and a thinning end
		float edge = smoothstep(0.0, 0.22 + 0.12 * st2, s) * smoothstep(1.0, 0.78 - 0.12 * st, s);
		float end = smoothstep(1.0, 0.72, t) * smoothstep(0.0, 0.08, t);
		a = clamp((0.3 + 0.8 * dens) * edge * end, 0.0, 1.0) * 0.92;
		// cold blue-lilac drifts with white crests: it must read against his white fur
		c = mix(vec3(0.5, 0.74, 1.0), snow_col, smoothstep(0.35, 1.0, dens));
		emit = lin(glow_col) * (0.32 + 0.2 * st2) * a + lin(glow_hot_col) * glint(rp, VIEW, 300.0) * 1.2 * a;
	} else {
		// the whirl round a foot: arms of snow spiralling in, turning
		float ang = UV.x * 6.2832;
		float r = UV.y;
		float arm = sin(ang * 2.0 + r * 7.0 - TIME * 3.0 + ph);
		float st = n3(vec3(ang * 3.0 - TIME * 2.5, r * 8.0, ph));
		float wisp = n3(vec3(ang * 2.0 - TIME * 2.5, r * 14.0, ph + 5.0));
		float dens = smoothstep(0.1, 0.95, arm) * smoothstep(0.3, 0.75, 0.6 * wisp + 0.4 * st) * 1.3 + 0.08;
		float ring = smoothstep(0.0, 0.25, r) * smoothstep(1.0, 0.55, r);
		a = clamp((0.2 + 0.8 * dens) * ring, 0.0, 1.0) * 0.92;
		c = mix(vec3(0.5, 0.74, 1.0), snow_col, smoothstep(0.35, 1.0, dens));
		emit = lin(glow_col) * 0.32 * a + lin(glow_hot_col) * glint(rp, VIEW, 300.0) * a;
	}
	c = mix(c, snow_col, fr * 0.2);
	ALBEDO = lin(c);
	ALPHA = a;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	EMISSION = emit;
	BACKLIGHT = lin(snow_col) * 0.3;
}
"""
