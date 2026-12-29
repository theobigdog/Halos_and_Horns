# The Frost Demon's head (frost_demon.gd is the body, the wings and the lower body's snow), his build (bulk) that the
# body shares, the crystal and fur-lock builders, and the shaders that paint all of him. From Ted's picture
# (tools/previews/concepts/dec9/icy.png, Dec 9: "just ideas", the brief for the look and the mood): a white-furred
# yeti of a demon out of a frozen cave, ice-blue eyes glaring over a big toothy grin, crowned with ice. Goofy-spooky:
# a snowman's grin on a monster.
#   - the head rebuilt Dec 10 (Ted's T15: "a Polar-Bear style of head/face"), an original design, no film or game bear:
#     a broad, round bear's skull under thick white fur pushed up in clumps, full cheeks, a heavy brow over glowing
#     ice-blue eyes (no pupils, a cold glint, dark rims; a blink now and then), a short, deep muzzle with a black
#     leather nose pad and black lips, small round ears set wide on top;
#   - the lower jaw a piece of its own on the head bone, short and deep with a rounded chin, hinged (scripts/mouth_rig.gd
#     drops it now and then standing about): two lower canines stand up past the upper lip (the demon's tusks), small
#     incisors, upper canines that show as it drops, fur under the chin;
#   - locks of fur (`lock`: pointed blades, the strands drawn along them in the shader) in a ruff round the cheeks and
#     jowls, tufts on the brow, short shaggy locks between the ears, the nape;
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
const TH = preload("res://scripts/tall/trim_hidden.gd")

# Colours as seen (the shaders turn them linear).
const PALETTE := {
	"fur": "#dbe1f0", "fur_dark": "#9ea6cf", "fur_tip": "#f6f9fd", "sheen": "#cfeeff",
	"skin": "#7d90b4", "skin_dark": "#3e4c78", "nose": "#1c2032", "lip": "#181c2e", "maw": "#0b0b26", "tongue": "#5d7fd0",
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

# The head (from HEAD_C; not scaled): the polar bear's (Dec 10; its shape is under "the head's surface")
const HEAD_C := Vector3(0.0, 2.07, 0.05)
const EYE_SLANT := 0.22         # the eyes rise toward the outside
const MOUTH_Y := -0.049         # the upper lip's line along the muzzle (from HEAD_C)
const MOUTH_K := 0.007          # dropping this much more toward the mouth's corners
const GAP := 0.003              # the jaw's top this far under the lip
const JAW_HINGE := HEAD_C + Vector3(0.0, -0.046, -0.036)
const JAW_OPEN := 0.32

static var _cache := {}


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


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
	# a heroic build: a broad chest and heavy shoulders, lats flaring under the arms, a narrower waist
	var sx := 1.0 + 0.12 * g(y - 1.7, 0.13) + 0.045 * g(y - 1.56, 0.08) - 0.03 * g(y - 1.36, 0.09) + 0.02 * g(y - 1.12, 0.08)
	var sz := (1.0 + 0.12 * g(y - 1.66, 0.08) - 0.02 * g(y - 1.36, 0.1)) if dz > 0.0 else (1.0 + 0.14 * g(y - 1.72, 0.12))
	var keep := smoothstep(1.86, 1.95, y)
	sx = lerpf(sx, 1.0, keep)
	sz = lerpf(sz, 1.0, keep)
	# his chest and belly carved in the shape (Ted, Dec 13: "too straight, and not a whole lot of depth"): anat() out
	# along the trunk's own outward direction
	var qx := p.x * sx
	var dzs := dz * sz
	var h := anat(qx, y, atan2(qx, dzs)).x * (1.0 - keep)
	var r := Vector2(qx, dzs)
	r = r / maxf(r.length(), 1e-5)
	return Vector3(qx + r.x * h, y, zc + dzs + r.y * h + hunch(y))


# ---------------- his chest and belly (Dec 13) ----------------
# Real anatomy in the shape, not lines on a flat front: pectorals with a rounded lower edge (lowest under the nipple
# line, sweeping up into the armpit and in to the breastbone, a cleft between them), the rectus as offset, slightly
# arched pads either side of a gently curving linea alba (left and right out of step, as real ones are), a navel, the
# obliques' bulge over the flanks and the serratus' fingers on the ribs under each arm. anat() takes the trunk's x after
# his build (qx), the height, and the angle round from his front (th: 0 front, +-PI/2 his sides) and returns the height
# out (x) and how deep in a hollow the point lies (y, 0..1, for the shading). The shader's anat_front() is the front
# half of this (the same numbers: keep them in step).
const AB_L := [1.556, 1.476, 1.396]      # the tendinous lines across his left rectus (x > 0), at the linea
const AB_R := [1.538, 1.461, 1.408]      # ... and his right: out of step with the left
const AB_TILT_L := [0.008, -0.006, 0.007]
const AB_TILT_R := [-0.005, 0.008, -0.007]
const NAVEL_Y := 1.318


static func linea_x(y: float) -> float:
	return 0.007 * sin((y - 1.22) * 8.0)


static func rectus_w(y: float) -> float:
	return 0.074 + 0.036 * smoothstep(1.2, 1.56, y)


static func pec_edge(ax: float) -> float:
	var k := 2.4 if ax < 0.11 else 5.0
	return 1.63 + k * (ax - 0.11) * (ax - 0.11)


static func anat(qx: float, y: float, th: float) -> Vector2:
	if y < 1.15 or y > 1.88:
		return Vector2.ZERO
	var at := absf(th)
	var h := 0.0
	var cav := 0.0
	var ax := absf(qx)
	var front := smoothstep(1.4, 1.0, at)
	if front > 0.0:
		# the pectorals
		var e := pec_edge(ax)
		var lower := smoothstep(e - 0.006, e + 0.02, y)
		var mass := 0.6 + 0.4 * exp(-pow((y - e - 0.035) / 0.045, 2.0))
		var pec := 0.03 * lower * smoothstep(1.86, 1.76, y) * smoothstep(0.003, 0.028, ax) * smoothstep(0.25, 0.18, ax) * mass
		# under each one's lower edge, and the cleft between them
		cav += 0.6 * smoothstep(e + 0.008, e - 0.002, y) * smoothstep(e - 0.045, e - 0.008, y) * smoothstep(0.24, 0.16, ax) * smoothstep(0.0, 0.02, ax)
		cav += 0.5 * smoothstep(0.022, 0.0, ax) * smoothstep(1.6, 1.65, y) * smoothstep(1.84, 1.76, y)
		# the rectus: pads between the linea, the tendinous lines and its curved outer edge
		var u := qx - linea_x(y)
		var au := absf(u)
		var w := rectus_w(y)
		var in_r := smoothstep(w + 0.006, w - 0.004, au) * smoothstep(1.17, 1.23, y) * smoothstep(1.645, 1.6, y)
		var rect := 0.0
		if in_r > 0.0:
			var rr := clampf(au / w, 0.0, 1.0)
			var ys: Array = AB_L if u >= 0.0 else AB_R
			var tl: Array = AB_TILT_L if u >= 0.0 else AB_TILT_R
			var dl := 1.0
			for k in 3:
				var yk: float = ys[k] + 0.024 * rr * rr - 0.008 * rr + float(tl[k]) * rr
				dl = minf(dl, absf(y - yk))
			var dd := minf(minf(au, dl), (w - au) * 1.2)
			var pad := 1.0 - pow(1.0 - smoothstep(0.0, 0.025, dd), 2.0)
			pad *= lerpf(0.6, 1.0, smoothstep(1.33, 1.38, y))   # (the long segment under the navel is flatter)
			rect = (0.005 + 0.012 * pad) * in_r
			cav += 0.7 * pow(1.0 - smoothstep(0.0, 0.022, dd), 1.5) * in_r
		# the navel
		var nv := exp(-(u * u + pow((y - NAVEL_Y) * 0.8, 2.0)) / (0.0085 * 0.0085))
		cav += 0.8 * nv
		h += (pec + rect - 0.006 * nv) * front
		cav *= front
	# the obliques: a bulge over each flank, over the hip
	var obl := g(at - 1.0, 0.32) * g(y - 1.33, 0.065) * smoothstep(1.22, 1.29, y)
	h += 0.009 * obl
	# where the oblique meets the rectus' edge
	cav += 0.35 * g(at - 0.62, 0.1) * smoothstep(1.24, 1.3, y) * smoothstep(1.52, 1.44, y)
	# the serratus: three fingers on the ribs under each arm, each sloping down toward his front
	var ser := 0.0
	if at > 0.8 and at < 1.6 and y > 1.42 and y < 1.66:
		for k in 3:
			var yk := 1.605 - 0.047 * k
			var tk := 1.24 - 0.06 * k
			var d := Vector2((at - tk) * 0.17, y - yk)
			var along := d.dot(Vector2(-0.876, -0.482))
			var across := d.dot(Vector2(0.482, -0.876))
			ser = maxf(ser, exp(-pow(along / 0.024, 2.0) - pow(across / 0.0085, 2.0)))
		var zone := g(at - 1.15, 0.2) * g(y - 1.555, 0.06)
		h += 0.008 * ser
		cav += 0.45 * (1.0 - ser) * zone
	return Vector2(h, clampf(cav, 0.0, 1.0))


# How deep in a hollow of his chest and belly a point of the figure (rest, before his build) lies (anat()'s y).
static func cavity(p: Vector3) -> float:
	var y := p.y
	var zc := _zc(y)
	var dz := p.z - zc
	var sx := 1.0 + 0.12 * g(y - 1.7, 0.13) + 0.045 * g(y - 1.56, 0.08) - 0.03 * g(y - 1.36, 0.09) + 0.02 * g(y - 1.12, 0.08)
	var sz := (1.0 + 0.12 * g(y - 1.66, 0.08) - 0.02 * g(y - 1.36, 0.1)) if dz > 0.0 else (1.0 + 0.14 * g(y - 1.72, 0.12))
	var keep := smoothstep(1.86, 1.95, y)
	sx = lerpf(sx, 1.0, keep)
	sz = lerpf(sz, 1.0, keep)
	return anat(p.x * sx, y, atan2(p.x * sx, dz * sz)).y * (1.0 - keep)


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
		bend := Vector3.ZERO, part := P_LOCK, segs := 6) -> void:
	var d := dir.normalized()
	var n := nrm.normalized()
	var r0 := root - n * thick * 0.6
	var pts := [r0, r0 + d * len * 0.35 + n * thick * 0.5, r0 + d * len * 0.7 + n * curl * len * 0.25 + bend * len * 0.3,
			r0 + d * len + n * curl * len * 0.6 + bend * len]
	lock(b, pts, n, wid, thick, part, segs)


# ---------------- the head's surface: a polar bear's (Dec 10, Ted's T15) ----------------
# Lofted front to back like the Infernal Dragon's: rings across him at each z (from HEAD_C), each a superellipse
# between a top, a bottom and a half width read smoothly off the tables below. A broad, round skull with full cheeks;
# a short stop under a heavy brow; a short, deep muzzle, a little broader at the lips than over its bridge, its end
# rounded off round the nose pad; the upper lip a level line low on the muzzle (mouth_y). Thick fur pushed up into
# clumps over the skull and cheeks (`_clumps`), none on the muzzle's end or round the eyes.
const ZB := -0.108             # the back of the skull (behind the neck's top: it must cover it)
const ZF := 0.152              # the end of the muzzle
const TOP := [[-0.108, -0.005], [-0.095, 0.04], [-0.07, 0.066], [-0.04, 0.079], [-0.01, 0.084], [0.02, 0.083], [0.045, 0.074],
		[0.062, 0.058], [0.078, 0.04], [0.092, 0.028], [0.11, 0.02], [0.13, 0.012], [0.145, 0.003], [0.152, -0.008]]
const BOT := [[-0.108, -0.035], [-0.095, -0.06], [-0.07, -0.08], [-0.04, -0.09], [-0.01, -0.093], [0.02, -0.09], [0.045, -0.08],
		[0.065, -0.068], [0.09, -0.06]]
const WID := [[-0.108, 0.04], [-0.095, 0.07], [-0.07, 0.089], [-0.04, 0.098], [-0.01, 0.103], [0.02, 0.101], [0.045, 0.092],
		[0.062, 0.077], [0.078, 0.06], [0.092, 0.05], [0.11, 0.046], [0.13, 0.044], [0.145, 0.039], [0.152, 0.03]]
const EYE_Z := 0.071           # the eyes sit on the slope between brow and muzzle
const NOSE := Vector3(0.0, -0.011, 0.141)        # the nose pad's middle (from HEAD_C) and its half sizes
const NOSE_R := Vector3(0.025, 0.016, 0.015)


# A table read smoothly (Catmull-Rom through its points, tangents scaled to the knots' spacing).
static func _cs(table: Array, x: float) -> float:
	var n := table.size()
	if x <= float(table[0][0]):
		return table[0][1]
	if x >= float(table[n - 1][0]):
		return table[n - 1][1]
	var i := 0
	while x > float(table[i + 1][0]):
		i += 1
	var x0: float = table[i][0]
	var x1: float = table[i + 1][0]
	var t := (x - x0) / (x1 - x0)
	var p0: float = table[maxi(i - 1, 0)][1]
	var p1: float = table[i][1]
	var p2: float = table[i + 1][1]
	var p3: float = table[mini(i + 2, n - 1)][1]
	var xa: float = table[maxi(i - 1, 0)][0]
	var xb: float = table[mini(i + 2, n - 1)][0]
	var m1 := (p2 - p0) / maxf(x1 - xa, 1e-6) * (x1 - x0)
	var m2 := (p3 - p1) / maxf(xb - x0, 1e-6) * (x1 - x0)
	var t2 := t * t
	var t3 := t2 * t
	return (2.0 * t3 - 3.0 * t2 + 1.0) * p1 + (t3 - 2.0 * t2 + t) * m1 + (-2.0 * t3 + 3.0 * t2) * p2 + (t3 - t2) * m2


# The upper lip's line (y from HEAD_C) at z: level along the muzzle, dropping a little toward the corners.
static func mouth_y(z: float) -> float:
	return MOUTH_Y - MOUTH_K * smoothstep(0.12, 0.04, z)


# How much of the ring at z is muzzle (0 the skull .. 1 the muzzle).
static func _muz(z: float) -> float:
	return smoothstep(0.05, 0.092, z)


static func _end_k(z: float) -> float:
	var tb := clampf((z - ZB) / 0.026, 0.0, 1.0)
	var tf := clampf((ZF - z) / 0.022, 0.0, 1.0)
	return sqrt(maxf(1.0 - (1.0 - tb) * (1.0 - tb), 0.0)) * sqrt(maxf(1.0 - (1.0 - tf) * (1.0 - tf), 0.0))


# A point of the upper head (from HEAD_C) at z, angle a round its section (0 his left, PI/2 the top), before the fur's
# clumps; and the middle of its section (y), which the ends round toward.
static func _hp(z: float, a: float) -> Vector3:
	var muz := _muz(z)
	var top := _cs(TOP, z)
	var ym := mouth_y(z)
	var bot := lerpf(_cs(BOT, z), ym - 0.003, smoothstep(0.045, 0.085, z))
	var w := _cs(WID, z)
	var mid := lerpf((top + bot) * 0.5, bot + (top - bot) * 0.4, muz)
	var c := cos(a)
	var s := sin(a)
	var et := lerpf(2.3, 2.7, muz)
	var eb := lerpf(2.2, 5.0, muz)
	var x := signf(c) * pow(absf(c), 2.0 / (et if s > 0.0 else eb)) * w
	var y := mid + (top - mid) * pow(absf(s), 2.0 / et) if s > 0.0 else mid - (mid - bot) * pow(absf(s), 2.0 / eb)
	# full, round cheeks low on the skull's sides (a bear's jowls), the muzzle broader at the lips than its bridge
	x *= 1.0 + 0.075 * exp(-pow((s + 0.3) / 0.45, 2.0)) * (1.0 - muz) * smoothstep(-0.08, -0.03, z)
	x *= 1.0 - 0.14 * maxf(s, 0.0) * muz
	var ax := absf(x)
	# the heavy brow: a ridge over each eye, jutting, a furrow between
	var brow := g(z - 0.066, 0.014) * g(ax - 0.04, 0.024) * smoothstep(0.1, 0.5, s)
	y += 0.012 * brow
	x += signf(x) * 0.004 * brow
	y -= 0.004 * g(z - 0.068, 0.02) * g(x, 0.011) * smoothstep(0.3, 0.8, s)
	# the eye's hollow under it
	var ey := g2(z - EYE_Z, s - 0.42, 0.014, 0.22)
	x -= signf(x) * 0.004 * ey
	# the ends rounded off: the back toward the section's middle, the muzzle's end toward its lip (so the upper lip
	# stays down over the jaw to the very front, and the end rounds back from the nose above it)
	var k := _end_k(z)
	var cy := lerpf(mid, bot + 0.003, smoothstep(0.1, 0.14, z))
	return Vector3(x * k, cy + (y - cy) * k, z)


# The fur's clumps: lumps drawn out along the fur's flow (back over the skull), the surface pushed out over them.
static func _clump(p: Vector3) -> float:
	var q := Vector3(p.x * 62.0, p.y * 62.0, p.z * 26.0)
	var v := vn(q + Vector3(3.0, 7.0, 1.0)) * 0.7 + vn(q * 2.1 + Vector3(9.0, 2.0, 5.0)) * 0.3
	return smoothstep(0.38, 0.78, v)


# A point on the head (model space) at z, angle a: with the clumps (none on the muzzle's end, the nose or round the
# eyes; most on the skull and the cheeks).
static func head_point(z: float, a: float) -> Vector3:
	var p := _hp(z, a)
	var amt := (1.0 - 0.9 * smoothstep(0.07, 0.11, z)) * (1.0 - 0.85 * g2(z - EYE_Z, sin(a) - 0.4, 0.022, 0.35))
	if amt > 0.01:
		var n := _hn(z, a)
		p += n * 0.0095 * _clump(p) * amt
	return HEAD_C + p


# The outward normal of the upper head at z, a (before the clumps).
static func _hn(z: float, a: float) -> Vector3:
	var pa := _hp(z, a + 0.01) - _hp(z, a - 0.01)
	var pz := _hp(minf(z + 0.003, ZF), a) - _hp(maxf(z - 0.003, ZB), a)
	var n := pz.cross(pa).normalized()
	var o := _hp(z, a) - Vector3(0.0, mouth_y(z) + 0.03, z - 0.05)
	return n if n.dot(o) > 0.0 else -n


# The angle on the ring at z whose point is at height y (from HEAD_C) on his left (0 .. PI/2).
static func _angle_at(z: float, y: float) -> float:
	var lo := -0.6
	var hi := PI * 0.5
	for it in 30:
		var m := (lo + hi) * 0.5
		if _hp(z, m).y < y:
			lo = m
		else:
			hi = m
	return (lo + hi) * 0.5


# The left eye's middle (model space) and the head's outward normal there.
static func eye_frame() -> Array:
	if _cache.has("eye"):
		return _cache["eye"]
	var a := _angle_at(EYE_Z, 0.021)
	var p := HEAD_C + _hp(EYE_Z, a)
	var n := _hn(EYE_Z, a)
	_cache["eye"] = [p, n]
	return _cache["eye"]


# How much of the head's surface there is mouth (the palate under the muzzle): COLOR.r.
static func _mouthness(z: float, a: float) -> float:
	return smoothstep(-0.6, -0.9, sin(a)) * smoothstep(0.03, 0.07, z) * smoothstep(0.97, 0.85, absf(cos(a)))


static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0, 0, 0, 1), P_HEAD)
	var zs := _spread(54, ZB, ZF, func(z: float) -> float:
		return 1.0 + 1.3 * g(z - EYE_Z, 0.03) + 1.4 * g(z - ZF, 0.025) + 1.0 * g(z - ZB, 0.025))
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
	_loft(b, rings, func(i: int, j: int) -> Color: return Color(_mouthness(zs[i], ang[j]), 0, 0, 1))
	var pts := PackedVector3Array(b.v)
	_cache["head_pts"] = pts
	# the neck, thickening up into the jowls; its foot flares over the torso's sheath (the Water Elemental's); its top
	# goes up under the back of the skull, the front pulled back behind the jaw's hinge (nothing of it stands in the
	# open mouth)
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
			var up := smoothstep(1.97, 2.03, y)
			var kf := lerpf(1.0, 0.3, up) if sin(a) > 0.0 else 1.0
			ring.append(bulk(Vector3(cos(a) * r, y, sin(a) * r * 1.05 * kf + M.neck_zc(y))))
		nr.append(ring)
	b.tube(nr, false)
	b.use(K.HEAD)
	# the eyes: glowing almonds set in under the brow, slanting up toward the outside
	b.paint(Color(1, 1, 1, 1), P_EYE)
	var ef := eye_frame()
	for side: float in [-1.0, 1.0]:
		var c: Vector3 = (ef[0] as Vector3) * Vector3(side, 1.0, 1.0) - (ef[1] as Vector3) * Vector3(side, 1.0, 1.0) * 0.0055
		var ang2 := EYE_SLANT * side
		b.group()
		b.blob(c, 10, 16, func(d: Vector3) -> Vector3:
			var q := d * Vector3(0.0145, 0.0085, 0.0085)
			q.y *= 1.0 - 0.3 * absf(d.x) * absf(d.x)
			return Vector3(q.x * cos(ang2) - q.y * sin(ang2), q.x * sin(ang2) + q.y * cos(ang2), q.z))
	# the nose pad: a broad, rounded wedge of black leather on the muzzle's end (COLOR.g 1)
	b.paint(Color(0, 1, 0, 1), P_HEAD)
	b.group()
	b.blob(HEAD_C + NOSE, 12, 20, func(d: Vector3) -> Vector3:
		var q := d * NOSE_R
		# (a rounded triangle seen from the front: broad on top, narrowing under, its top edge rolled forward)
		q.x *= 1.0 - 0.32 * smoothstep(0.2, -1.0, d.y)
		q.z += 0.004 * smoothstep(-0.2, 0.8, d.y) * smoothstep(-0.2, 0.6, d.z)
		return q)
	# (Dec 14, the triangle trim: only its flat triangles go, trim_hidden.gd drop_flat. The eyes' blobs are NOT hidden: they
	# lie on the skin's own depth and their glow shows, though an ID render called them covered)
	_cache["head"] = TH.drop_flat(finish(b.commit()))
	return _cache["head"]


# n + 1 values from lo to hi, spaced 1 / dens(value) apart.
static func _spread(n: int, lo: float, hi: float, dens: Callable) -> Array:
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


# Rings (closed loops, all the same length) joined with ONE winding for all of them, each end closed with a fan.
# Vertex colours from col(i, j).
static func _loft(b, rings: Array, col: Callable) -> void:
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
			b.add(rings[i][j], Vector2(float(j) / n, float(i) / maxf(rings.size() - 1, 1)))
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
	for e in [0, rings.size() - 1]:
		b.paint(col.call(e, 0), b.cur_part)
		var m: int = b.add(cen[e], Vector2(0.5, 0.5))
		var out: Vector3 = (cen[e] as Vector3) - (cen[1 if e == 0 else rings.size() - 2] as Vector3)
		for j in n:
			b.tri(m, base + e * n + j, base + e * n + (j + 1) % n, out)


# A plain egg inside the head that throws its shadow (the head's fur and crown cast none: they broke up into a blot).
static func shadow_mesh() -> ArrayMesh:
	if _cache.has("shadow"):
		return _cache["shadow"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_HEAD)
	b.blob(HEAD_C + Vector3(0.0, -0.005, 0.0), 8, 12, func(d: Vector3) -> Vector3:
		return d * Vector3(0.1, 0.085, 0.11) + Vector3(0.0, 0.0, 0.035 * smoothstep(0.3, 1.0, d.z)))
	_cache["shadow"] = TH.drop_flat(finish(b.commit()))
	return _cache["shadow"]


# What sticks off the head on its bone (teeth, ears, the fur's locks): its own mesh, casting no shadow.
static func bits_mesh() -> ArrayMesh:
	if _cache.has("bits"):
		return _cache["bits"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	# small incisors across the front of the upper lip and two upper canines behind them (inside the lower jaw while it
	# is shut: they show as it drops)
	b.paint(Color(1, 1, 1, 1), P_TOOTH)
	for k in 6:
		var x := lerpf(-0.017, 0.017, (k + 0.5) / 6.0)
		var z := ZF - 0.018 - 0.006 * pow(absf(x) / 0.017, 2.0)
		_tooth(b, HEAD_C + Vector3(x, mouth_y(z) + 0.003, z), Vector3(0.0, -1.0, 0.1).normalized(), 0.0065, 0.0028)
	for side: float in [-1.0, 1.0]:
		var z := 0.122
		_tooth(b, HEAD_C + Vector3(0.03 * side, mouth_y(z) + 0.004, z), Vector3(side * 0.05, -1.0, 0.08).normalized(), 0.012, 0.0045)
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


# A small, round bear's ear set wide on the top of the skull: a thick rounded leaf standing up and out, cupped forward
# (furred outside, dark skin in the hollow: the shader, by the rest normal), a ruff of fur round its foot.
static func _ear(b, side: float) -> void:
	var z := -0.03
	var a := 0.6 if side > 0.0 else PI - 0.6
	var root := head_point(z, a)
	var n := _hn(z, a) * Vector3(1.0, 1.0, 1.0)
	var up := (n + Vector3(0.0, 0.55, 0.0)).normalized()
	var tip := root + up * 0.03 + Vector3(0.0, 0.0, -0.004)
	var path := K.spline([root - up * 0.006, root.lerp(tip, 0.5), tip], 10)
	var cnt := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_EAR)
	b.sweep(path, Vector3(0.0, 0.0, 1.0), 12, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var aa := TAU * j / 12.0
		# round: a half disc (widest low, closing in a semicircle at the top)
		var w := 0.021 * sqrt(maxf(1.0 - pow(maxf(t - 0.25, 0.0) / 0.75, 2.0), 0.0)) * lerpf(0.85, 1.0, smoothstep(0.0, 0.25, t)) + 0.0008
		var th := 0.0085 * (1.0 - 0.6 * t) + 0.0008
		var yy := sin(aa) * th - 0.006 * (1.0 - t * 0.6) * (1.0 - cos(aa) * cos(aa))
		return Vector2(cos(aa) * w, yy), true)
	# a ruff of fur round the ear's foot (two short locks)
	for k in 2:
		var o := Vector3(side * (0.008 - 0.016 * k), -0.004, 0.006 - 0.014 * k)
		lock_at(b, root + o, n, up * 0.4 + Vector3(side * (0.5 - k), 0.0, -0.6), 0.03, 0.012, 0.004, 0.3)


# The fur: thick white locks in clumps. A ruff round the cheeks and jowls sweeping back and down (fullest at the jaw's
# corners), tufts on the brow, short shaggy locks over the crown between the ears, the nape over the neck.
static func _mane(b) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9091
	for side: float in [-1.0, 1.0]:
		var sa := func(a: float) -> float: return a if side > 0.0 else PI - a
		# the cheek ruff: two rows from behind the mouth's corner up toward the ear, back, out and down
		for row in 2:
			var nk := 7 - row
			for k in nk:
				var t := float(k) / (nk - 1)
				var z := lerpf(0.035, -0.055, t) - 0.012 * row
				var a: float = sa.call(lerpf(-0.75, 0.15, t) + 0.12 * row)
				var root := head_point(z, a)
				var nrm := _hn(z, a)
				var dir := Vector3(side * 0.6, lerpf(-0.7, -0.15, t), -0.65) + Vector3(0.0, rng.randf_range(-0.1, 0.1), rng.randf_range(-0.12, 0.12))
				var ln := lerpf(0.075, 0.05, t) * lerpf(1.0, 0.85, row) * rng.randf_range(0.85, 1.12)
				lock_at(b, root, nrm, dir, ln, 0.027 - 0.004 * row, 0.009, 0.42, Vector3(0.0, -0.12, 0.0))
		# tufts on the brow, up and out (shaggy, scowling)
		for k in 3:
			var t := float(k) / 2.0
			var z := lerpf(0.068, 0.056, t)
			var a: float = sa.call(lerpf(0.95, 0.6, t))
			var root := head_point(z, a)
			var dir := Vector3(side * (0.45 + 0.4 * t), 0.55, -0.35)
			lock_at(b, root, _hn(z, a), dir, lerpf(0.022, 0.03, t), 0.011, 0.0042, 0.25)
	# the crown: short shaggy locks in two rows between the ears, lying back
	for row in 2:
		var nk := 5 - row
		for k in nk:
			var u := (float(k) / (nk - 1)) * 2.0 - 1.0
			var z := lerpf(0.02, -0.03, float(row))
			var a := PI * 0.5 - u * lerpf(0.55, 0.65, float(row))
			var root := head_point(z, a)
			var dir := Vector3(u * 0.35, 0.15, -1.0) + Vector3(rng.randf_range(-0.1, 0.1), 0.0, 0.0)
			lock_at(b, root, _hn(z, a), dir, lerpf(0.045, 0.06, float(row)) * rng.randf_range(0.85, 1.1), 0.02, 0.006, 0.45)
	# the nape: hanging over the back of the neck
	for k in 5:
		var u := (float(k) / 4.0) * 2.0 - 1.0
		var z := ZB + 0.022 + 0.01 * absf(u)
		var a := -PI * 0.5 + (PI * 0.5) * (1.0 + u * 0.75)
		var root := head_point(z, a)
		lock_at(b, root, _hn(z, a), Vector3(u * 0.35, -1.0, -0.45), 0.08 * rng.randf_range(0.85, 1.1), 0.022, 0.0065, 0.2)


# His head's points in head-bone space (horns and halos sit on them): the top of the skull.
static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	head_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in (_cache["head_pts"] as PackedVector3Array):
		if p.y > HEAD_C.y + 0.015 and p.z < HEAD_C.z + 0.07:
			out.append(to_bone * p)
	_cache["hull"] = out
	return out


# ---------------- the jaw: a bear's, short and deep ----------------
# Lofted like the head: from just in front of the hinge to a deep, rounded chin under the nose. Its top a flat floor
# (the tongue in a dark mouth), a dark lower lip round its edge; it widens a little below the lip and turns under in a
# full U. Two lower canines stand up past the upper lip at the front corners (the demon's tusks), short incisors
# between, a tuft of fur under the chin.
const JZ0 := -0.042
const JZ1 := 0.146
const JAW_BOT := [[-0.042, -0.05], [-0.02, -0.072], [0.01, -0.085], [0.05, -0.09], [0.09, -0.089], [0.12, -0.083], [0.136, -0.074],
		[0.146, -0.06]]
const JAW_W := [[-0.042, 0.05], [0.0, 0.064], [0.04, 0.062], [0.08, 0.051], [0.11, 0.0455], [0.13, 0.042], [0.146, 0.032]]
const TUSK_Z := 0.118


static func jaw_point(z: float, a: float) -> Vector3:
	var yt := mouth_y(z) - GAP
	var bot := _cs(JAW_BOT, z)
	var w := _cs(JAW_W, z)
	var c := cos(a)
	var s := sin(a)
	var x := 0.0
	var y := 0.0
	if s > 0.0:
		x = signf(c) * pow(absf(c), 0.4) * w
		y = yt - 0.0015 * pow(absf(s), 0.4)
		# the floor of the mouth sunk between the lips, the tongue lying in it
		var xn := absf(x) / maxf(w, 0.001)
		y -= smoothstep(0.25, 0.6, s) * smoothstep(-0.01, 0.03, z) * smoothstep(0.14, 0.11, z) * (0.01 * (1.0 - smoothstep(0.55, 0.8, xn)) - 0.006 * g(x, 0.014))
	else:
		x = signf(c) * pow(absf(c), 2.0 / 2.5) * w * (1.0 + 0.08 * smoothstep(0.1, 0.55, -s))
		y = yt - (yt - bot) * pow(absf(s), 2.0 / 2.5)
	# a rounded chin
	y -= 0.006 * g(z - 0.12, 0.03) * smoothstep(-0.3, -0.8, s) * g(x, 0.025)
	var tb := clampf((z - JZ0) / 0.028, 0.0, 1.0)
	var tf := clampf((JZ1 - z) / 0.03, 0.0, 1.0)
	var kb := sqrt(maxf(1.0 - (1.0 - tb) * (1.0 - tb), 0.0))
	var kf := sqrt(maxf(1.0 - (1.0 - tf) * (1.0 - tf), 0.0))
	var k := kb * kf
	var cy := lerpf((yt + bot) * 0.5, yt - 0.006, 1.0 - kf)
	return Vector3(x * k, cy + (y - cy) * k, z)


static func jaw_mesh() -> ArrayMesh:
	if _cache.has("jaw"):
		return _cache["jaw"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0, 0, 0, 0.5), P_HEAD)
	var zs := _spread(26, JZ0, JZ1, func(z: float) -> float: return 1.0 + 1.2 * g(z - JZ1, 0.025) + 0.8 * g(z - JZ0, 0.025))
	var na := 36
	var ang := []
	for j in na:
		ang.append(TAU * float(j) / na - PI * 0.5)
	var rings := []
	for z: float in zs:
		var ring := []
		for j in na:
			ring.append(HEAD_C + jaw_point(z, ang[j]))
		rings.append(ring)
	b.group()
	_loft(b, rings, func(i: int, j: int) -> Color:
		var s := sin(ang[j])
		return Color(smoothstep(0.45, 0.8, s) * smoothstep(0.97, 0.82, absf(cos(ang[j]))) * smoothstep(-0.03, 0.0, zs[i]) * smoothstep(0.135, 0.12, zs[i]), 0, 0, 0.5))
	# the lower canines: up past the upper lip at the front corners, turned out a little; small incisors between
	b.paint(Color(1, 1, 1, 1), P_TOOTH)
	for side: float in [-1.0, 1.0]:
		var w := _cs(JAW_W, TUSK_Z)
		var root := HEAD_C + Vector3(side * (w - 0.004), mouth_y(TUSK_Z) - GAP - 0.004, TUSK_Z)
		_tooth(b, root, Vector3(side * 0.42, 1.0, 0.12).normalized(), 0.027, 0.0058)
	for k in 4:
		var x := lerpf(-0.014, 0.014, (k + 0.5) / 4.0)
		var z := JZ1 - 0.016
		_tooth(b, HEAD_C + Vector3(x, mouth_y(z) - GAP - 0.002, z), Vector3(0.0, 1.0, 0.12).normalized(), 0.006, 0.0026)
	# fur under the chin and along the jaw's lower edge, hanging back and down
	var rng := RandomNumberGenerator.new()
	rng.seed = 4417
	for k in 7:
		var u := (float(k) / 6.0) * 2.0 - 1.0
		var z := lerpf(0.11, 0.06, absf(u))
		var a := -PI * 0.5 + u * 0.9
		var root := HEAD_C + jaw_point(z, a)
		var nrm := (jaw_point(z, a) - Vector3(0.0, mouth_y(z) - 0.03, z)).normalized()
		lock_at(b, root, nrm, Vector3(u * 0.4, -0.75, -0.55), lerpf(0.05, 0.035, absf(u)) * rng.randf_range(0.9, 1.1), 0.02, 0.0065, 0.3)
	_cache["jaw"] = TH.drop_flat(finish_rigid(b.commit()))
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
const HORN_SIDES := 10   # (12 before the Dec 14 triangle trim: the horn is about 2 cm across drawn, a facet ~0.5 mm off it)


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
		b.sweep(path, tb.basis * Vector3.UP, HORN_SIDES, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / float(HORN_SIDES)
			var r := lerpf(0.021, 0.004, pow(t, 0.85))
			var ridge := 1.0 + 0.1 * pow(absf(sin(t * 42.0)), 3.0) * (1.0 - 0.7 * t)
			# flatter on its outer face (a ram's horn is a rounded triangle)
			var flat := 1.0 - 0.15 * maxf(cos(a), 0.0)
			return Vector2(cos(a) * r * ridge * flat, sin(a) * r * ridge), true)
		for i in range(base, b.v.size()):
			var t := float((i - base) / HORN_SIDES) / (cnt - 1) if i - base < cnt * HORN_SIDES else (0.0 if i == b.v.size() - 2 else 1.0)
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
	var e: Vector3 = (eye_frame()[0] as Vector3) - HEAD_C
	return src.replace("$HC", _v3(HEAD_C)).replace("$EX", "%.4f" % e.x).replace("$EY", "%.4f" % e.y) \
			.replace("$ES", "%.4f" % EYE_SLANT).replace("$MY", "%.4f" % MOUTH_Y).replace("$MK", "%.4f" % MOUTH_K) \
			.replace("$NC", _v3(NOSE)).replace("$NR", _v3(NOSE_R)).replace("$GEM", _v3(gem_c())).replace("$AY", "%.4f" % M.ARM_Y) \
			.replace("$ABL", _v3(Vector3(AB_L[0], AB_L[1], AB_L[2]))).replace("$ABR", _v3(Vector3(AB_R[0], AB_R[1], AB_R[2]))) \
			.replace("$ATL", _v3(Vector3(AB_TILT_L[0], AB_TILT_L[1], AB_TILT_L[2]))).replace("$ATR", _v3(Vector3(AB_TILT_R[0], AB_TILT_R[1], AB_TILT_R[2]))) \
			.replace("$NVY", "%.4f" % NAVEL_Y)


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
varying float cav;   // (how deep in a hollow of his chest and belly: FH.cavity, baked in CUSTOM1.w as 1 - it)

const vec3 HEAD_C = vec3($HC);
const vec2 EYE = vec2($EX, $EY);
const float SLANT = $ES;
const float MOUTH_Y = $MY;
const float MOUTH_K = $MK;
const vec3 NOSE_C = vec3($NC);
const vec3 NOSE_R = vec3($NR);
const vec3 GEM_C = vec3($GEM);
const float ARM_Y = $AY;
const vec3 AB_L = vec3($ABL);
const vec3 AB_R = vec3($ABR);
const vec3 AB_TL = vec3($ATL);
const vec3 AB_TR = vec3($ATR);
const float NAVEL_Y = $NVY;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	rn = CUSTOM1.xyz;
	cav = 1.0 - CUSTOM1.w;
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
	float fr = pow(max(1.0 - facing, 0.0), 2.2);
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
	// down the breastbone along the curving linea alba (Dec 13), then splitting round the belly to the rectus edges
	float lx = 0.007 * sin((p.y - 1.22) * 8.0);
	if (p.y > 1.48 && p.y < 1.72) { d = min(d, abs(p.x - lx)); }
	float split = clamp((1.48 - p.y) / 0.2, 0.0, 1.0);
	float rw = (0.074 + 0.036 * smoothstep(1.2, 1.56, p.y)) * 0.86;
	if (p.y < 1.49 && p.y > 1.27) { d = min(d, abs(abs(p.x - lx) - rw * sqrt(split))); }
	// short curved chevrons on his ribs, along the serratus
	for (int k = 0; k < 3; k++) {
		float yk = 1.6 - 0.055 * float(k);
		float xk = 0.16 + 0.01 * float(k);
		float dd = abs((p.y - yk) + 0.45 * (ax - xk) + 5.0 * (ax - xk) * (ax - xk));
		if (ax > xk - 0.035 && ax < xk + 0.02) { d = min(d, dd); }
	}
	float fw = max(fwidth(d), 1e-4);
	return vec2(1.0 - smoothstep(0.0018 - fw, 0.0032 + fw, d), exp(-d * d / 0.00006));
}

// His chest and belly (Dec 13): the shape is carved by FH.anat() and the hollows' depth comes baked per point (cav);
// these are the crisp creases along the bottom of those grooves, from the same layout (keep in step with anat()).
float linea_x(float y) { return 0.007 * sin((y - 1.22) * 8.0); }
float rectus_w(float y) { return 0.074 + 0.036 * smoothstep(1.2, 1.56, y); }
float pec_edge(float ax) { float k = ax < 0.11 ? 2.4 : 5.0; return 1.63 + k * (ax - 0.11) * (ax - 0.11); }

// His muscles' creases in the fur, and the hollows of his body (rest position and rest normal): returns a height for
// the bump (grooves negative), and in occ how deep in a fold or a groove a point is (the cool shading there).
float relief(vec3 p, vec3 n, out float occ) {
	float ax = abs(p.x);
	float front = smoothstep(0.1, 0.5, n.z) * step(0.0, p.z);
	float groove = 0.0;
	occ = cav * 0.85;
	if (p.y > 1.15 && p.y < 1.88) {
		// the rectus: the curving linea, the offset arched lines across each side, its curved outer edge
		float u = p.x - linea_x(p.y);
		float au = abs(u);
		float w = rectus_w(p.y);
		float in_r = smoothstep(w + 0.006, w - 0.004, au) * smoothstep(1.17, 1.23, p.y) * smoothstep(1.645, 1.6, p.y);
		float rr = clamp(au / w, 0.0, 1.0);
		vec3 ys = u >= 0.0 ? AB_L : AB_R;
		vec3 tl = u >= 0.0 ? AB_TL : AB_TR;
		float arch = 0.024 * rr * rr - 0.008 * rr;
		float dl = min(abs(p.y - ys.x - arch - tl.x * rr), min(abs(p.y - ys.y - arch - tl.y * rr), abs(p.y - ys.z - arch - tl.z * rr)));
		float across = exp(-pow(dl / 0.0055, 2.0)) * smoothstep(0.003, 0.012, au);
		float mid = exp(-pow(au / 0.004, 2.0));
		float edge = exp(-pow(abs((au - w) / 0.006), 2.0)) * smoothstep(1.24, 1.3, p.y) * smoothstep(1.62, 1.56, p.y);
		groove = max(max(across, mid) * in_r, edge);
		// the pectorals' rounded lower edges, the cleft between them
		float pe = p.y - pec_edge(ax);
		float pedge = exp(-pow(abs(pe / 0.006), 2.0)) * smoothstep(0.235, 0.17, ax) * smoothstep(0.004, 0.03, ax);
		float cleft = exp(-pow(ax / 0.007, 2.0)) * smoothstep(1.6, 1.65, p.y) * smoothstep(1.84, 1.76, p.y);
		// the navel
		float nv = exp(-(u * u + pow(abs((p.y - NAVEL_Y) * 0.8), 2.0)) / (0.006 * 0.006));
		groove = max(max(groove, nv), max(pedge, cleft)) * front;
		// the armpits
		occ += exp(-pow(abs((ax - 0.215) / 0.045), 2.0) - pow(abs((p.y - 1.7) / 0.075), 2.0)) * 0.85;
	}
	// the inner thighs and the crotch, the backs of the knees
	float inward = smoothstep(-0.15, -0.7, n.x * sign(p.x));
	occ += inward * smoothstep(0.6, 0.78, p.y) * smoothstep(1.12, 0.98, p.y) * 0.4;
	occ += exp(-pow(abs((p.y - 0.635) / 0.05), 2.0)) * smoothstep(-0.2, -0.75, n.z) * 0.8 * step(p.y, 1.0);
	occ += groove * 0.28;
	occ = clamp(occ, 0.0, 1.0);
	return -0.0022 * groove;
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
			// (shorter and closer over the muzzle)
			shag = mix(0.6, 0.2, smoothstep(0.075, 0.11, rp.z - HEAD_C.z));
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
			float frost = (rp.y > 1.6 ? exp(-pow(abs((ax - edge) / 0.012), 2.0)) : 0.0);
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
			// the face (a polar bear's, Dec 10): short white fur over the muzzle, a black leather nose and lips, dark
			// rims of bare skin round the glowing eyes, a cool shade under the heavy brow, the dark mouth inside
			vec3 q = rp - HEAD_C;
			float ax = abs(q.x);
			bool jaw = vc.a < 0.75;
			float ym = MOUTH_Y - MOUTH_K * smoothstep(0.12, 0.04, q.z);
			float onm = smoothstep(0.075, 0.1, q.z);
			vec2 e = vec2(ax - EYE.x, q.y - EYE.y - SLANT * (ax - EYE.x));
			float near_eye = smoothstep(0.03, 0.06, q.z) * (1.0 - step(0.5, vc.g));
			float erim = exp(-pow(abs(e.x / 0.019), 2.0) - pow(abs(e.y / 0.0125), 2.0)) * near_eye;
			c = mix(c, skin_dark_col * 0.5, clamp(erim * 1.35 - 0.2, 0.0, 1.0));
			h *= 1.0 - erim;
			emit += lin(glow_col) * exp(-pow(abs(e.x / 0.022), 2.0) - pow(abs(e.y / 0.015), 2.0)) * 0.14 * near_eye;
			float under = exp(-pow(abs((ax - 0.04) / 0.03), 2.0) - pow(abs((q.y - EYE.y - 0.009 - 0.25 * (ax - EYE.x)) / 0.008), 2.0)) * near_eye;
			c *= mix(vec3(1.0), vec3(0.55, 0.58, 0.8), under * 0.6);
			if (!jaw) {
				// the nose pad (its own blob, COLOR.g): black leather, pebbled, glossy over its top, two comma nostrils
				float nose = vc.g;
				if (nose > 0.01) {
					vec3 nq = (q - NOSE_C) / NOSE_R;
					float pebble = n3(rp * 900.0);
					vec3 nc = mix(nose_col, nose_col * 1.8 + vec3(0.03), smoothstep(-0.2, 0.9, nq.y) * 0.4) * (0.85 + 0.3 * pebble);
					float nst = exp(-pow(abs((abs(nq.x) - 0.42) / 0.15), 2.0) - pow(abs((nq.y + 0.12 + 0.4 * (abs(nq.x) - 0.42)) / 0.16), 2.0)) * smoothstep(0.2, 0.7, nq.z);
					nc = mix(nc, vec3(0.004, 0.005, 0.012), nst);
					c = mix(c, nc, nose);
					h = mix(h, pebble * 0.00015, nose);
					rough = mix(rough, mix(0.22, 0.5, nst), nose);
					spec = mix(spec, 0.7, nose);
					rim = mix(rim, 0.05, nose);
					back *= 1.0 - nose;
					emit = mix(emit, lin(sheen_col) * smoothstep(0.4, 0.95, nq.y) * smoothstep(0.2, 0.9, nq.z) * 0.04, nose);
				}
				// the upper lip: a black edge along the mouth's line; a dark line down from the nose to it
				float lip = smoothstep(ym + 0.0075, ym + 0.0025, q.y) * smoothstep(0.04, 0.07, q.z) * (1.0 - vc.r) * (1.0 - nose);
				float phil = exp(-pow(abs(q.x / 0.0022), 2.0)) * smoothstep(ym, ym + 0.004, q.y) * smoothstep(NOSE_C.y - NOSE_R.y * 0.4, NOSE_C.y - NOSE_R.y - 0.003, q.y) * onm * (1.0 - nose);
				c = mix(c, lip_col, max(lip, phil * 0.85));
				h *= 1.0 - lip;
				rough = mix(rough, 0.35, lip);
				back *= 1.0 - lip;
				// the palate, dark, glowing cold as he opens
				float maw = vc.r;
				c = mix(c, maw_col, maw);
				emit = mix(emit, lin(glow_col) * (0.04 + 0.5 * mouth_open), maw);
				rough = mix(rough, 0.4, maw);
				h *= 1.0 - maw;
			} else {
				// the jaw: the floor of the mouth (COLOR.r) a blue tongue in the dark, a black lower lip round its edge
				float floor_m = vc.r;
				float lipl = smoothstep(ym - 0.012, ym - 0.0075, q.y) * (1.0 - floor_m) * smoothstep(0.0, 0.03, q.z);
				float tongue = floor_m * (1.0 - smoothstep(0.018, 0.026, ax)) * smoothstep(0.0, 0.03, q.z) * smoothstep(0.125, 0.105, q.z);
				c = mix(c, lip_col, lipl);
				c = mix(c, maw_col, floor_m);
				c = mix(c, tongue_col * 0.7, tongue);
				emit = mix(emit, lin(glow_col) * (0.03 + 0.4 * mouth_open), floor_m);
				h *= 1.0 - max(lipl, floor_m);
				back *= 1.0 - lipl;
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
	float facing = min(abs(dot(NORMAL, VIEW)), 1.0);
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
