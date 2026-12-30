# The Mummy Demon's head, neck, horns and the one shader that paints all of him (mummy_demon.gd is the body and the
# wings). Dec 9, three new demons so the teams are equal (Ted: "I do want 3 more demons"); his picture
# tools/previews/concepts/dec9/mummy.png is the brief for the look, in our tall, stylized style. Goofy-spooky, never gory.
#   - the head: a skull bound in linen. The bandage is a shell of real overlapping bands (bands(): each band's lower edge
#     stands proud and sinks under the next one up) over a carved skull of dried, dark flesh. The shell is one wrapped
#     form down to the chin: the jaw is the same bands (bands() with the same pole, seed and width, cut per pixel where
#     the jaw begins), rigid on the head bone and hinged (scripts/mouth_rig.gd drops it now and then); on the cheeks its
#     top tucks under the cranium's bands, so the hinge never shows. Openings (two angry almond slits, a nose hollow, a wide
#     grin) are soft: the linen frays and curls down into a dark hollow, the eyes' amber glow spilling onto it. In the
#     grin the skull's own teeth (narrow, uneven, yellowed, fangs at the corners) stand in ridges of bare bone, a glow at
#     the back of the throat as it opens;
#   - the neck: wrapped too, from inside the gold collar up into the skull;
#   - the crown "horns_mummy": great ram horns curling out and down past his cheeks, aged tan horn going dark at the tips, ridged all the way
#     round, a bandage tied round the root of each (whimsy: he wrapped those too);
#   - bands(): the bandage builder the body uses for his trunk, arms and legs;
#   - the shader: linen (weave, frayed edges, the shadow under each band's edge, tea stains, grime low down), gold
#     (engraved rims and rows of invented glyphs, enamel inlay bands for the collar and belt), gems, teeth, horn, claws,
#     the eyes and the cloth of his kilt.
# Model space at rest (tall_kit.gd), skinned by the Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

# Colours as seen (the shader turns them linear once).
const PALETTE := {
	"linen": "#d2c6a6", "linen_old": "#b39d72", "linen_dark": "#5e5341", "stain": "#7a5a30", "grime": "#4a3f33",
	"flesh": "#3a2a22", "socket": "#0e0605",
	"gold": "#e0a93a", "gold_dark": "#5a3a0c", "gold_hi": "#fff0b8",
	"turq": "#20a49c", "lapis": "#2c4596", "carnelian": "#c23a1c",
	"gem": "#ff6a12", "gem_hot": "#ffe7a6",
	"bone": "#c9b083", "bone_dark": "#5e4a30", "mouth": "#2a0808", "gum": "#6e1a1c",
	"tooth": "#e2cf98", "tooth_dark": "#7a5c2e",
	"eye": "#ffae1a", "eye_hot": "#fff6cc", "eye_rim": "#e0340a",
	# (Dec 10, Ted: the wine-red horns and wings "don't match very well with the outfit": aged ram's horn now, tan and ivory
	# going dark umber at the tips; the wings dusty tan and umber, faded linen at the edge, darker veins)
	"horn": "#a2865c", "horn_hi": "#e0cda4", "horn_dark": "#3a2a1b",
	"wing": "#9c8461", "wing_deep": "#5a4430", "wing_vein": "#35261a", "wing_bone": "#7a5f40", "wing_bone_dark": "#2e2117",
	"claw": "#1b1412", "cloth": "#958a72", "cloth_dark": "#4a4034",
}

# Part ids (CUSTOM0.w).
const P_WRAP := 0.0        # bandage. UV2 (s, arc): s = band (whole) + how far across it; UV (arc, s * width) metres.
                           # COLOR r: seed, g: 1 = cut away where bare (the head's shell), b: cover (1 bandaged, 0 bare),
                           # a: tone
const P_GOLD := 1.0        # gold. UV metres along / across the plate, UV2 the plate's size; COLOR r: pattern / 8,
                           # g: enamel kind / 4 for the inlay bands, a: tone
const P_ENAMEL := 2.0      # enamel and beads: COLOR.rgb the colour
const P_GEM := 3.0         # glowing gems: COLOR.rgb the colour
const P_BONE := 4.0        # teeth and the gum ridges they stand in: UV2.x root 0 .. tip 1; COLOR r: tone, g: 1 a ridge, b: seed
const P_HORN := 5.0        # horn: UV2.x along it (root 0 .. tip 1), UV2.y round it
const P_CLAW := 6.0        # claws: UV2.x root 0 .. tip 1
const P_EYE := 7.0
const P_CLOTH := 8.0       # his kilt: UV (across 0..1, down 0..1), COLOR r: seed
const P_SKULL := 9.0       # the dried skull under the shell: COLOR r: shade (1 lit .. 0 deep), g: mouth (1 inside it)

# the head: a skull about C, its base shape _base(dir)
const C := Vector3(0.0, 2.152, 0.004)
const RX := 0.104
const RU := 0.14
const RD := 0.118
const RF := 0.122
const RB := 0.128
const SE := 2.3                # its squareness
# the face (on the front of the base, x and y)
const EYE := Vector2(0.044, 2.16)
const NOSE_Y := 2.108
const GUM_Y := 2.079           # where the upper teeth leave the gum (in the middle)
const LIP_Y := 2.034           # the lower lip (the jaw's top edge) in the middle
const CORNER := Vector2(0.089, 2.094)   # the grin's corners, where upper and lower lips meet (on the ring JAW_S)
const JAW_S := 3.0             # the band the jaw ends at: past the grin's corners the cranium's band JAW_S laps over the jaw's
                               # band below it, as every band laps the one below (bands there are plain rings round the chin)
const MOUTH_W := 0.068
const HINGE := Vector3(0.0, 2.09, -0.032)
const JAW_OPEN := 0.3
# the pole the head's bandages go round: tipped back, so they run low over the brow and higher behind
const POLE := Vector3(0.0, 1.0, -0.42)
# bandage: how far the shell stands off what it covers, how thick a band is
const D0 := 0.0035
const THICK := 0.0075

# rows across one band: [f (0 its lower edge .. 1), height (0 flat .. 1 the band's full thickness)]. The lower edge
# stands proud (it lies over the band below), the band sinks toward its upper edge, where the next one laps over it.
const BAND := [[0.0, 0.66], [0.07, 1.0], [0.4, 0.66], [0.78, 0.25], [0.93, 0.08]]
const BAND_FINE := [[0.0, 0.66], [0.06, 1.0], [0.2, 0.86], [0.36, 0.7], [0.52, 0.52], [0.68, 0.34], [0.84, 0.16], [0.94, 0.06]]
const BAND4 := [[0.0, 0.66], [0.08, 1.0], [0.46, 0.58], [0.86, 0.12]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, mat: ShaderMaterial, with_mouth: bool) -> void:
	K.put(sk, "Mummy_Head", head_mesh(), mat)
	K.put(sk, "Mummy_Neck", neck_mesh(), mat)
	var jaw := K.hang(sk, "head", "MummyJaw", jaw_mesh(), mat).get_child(0) as MeshInstance3D
	if with_mouth:
		MouthRig.hinge_jaw(sk, jaw, HINGE, JAW_OPEN)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for i in 14:
		for j in 24:
			var th := lerpf(0.1, PI * 0.5, float(i) / 13.0)
			var ph := TAU * j / 24.0
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			out.append(to_bone * (_base(d) + d * (D0 + THICK)))
	_cache["hull"] = out
	return out


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _ih(x: int, y: int, z: int) -> float:
	var h: int = x * 374761393 + y * 668265263 + z * 1274126177
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777215.0


# Smooth value noise from the integer hash, 0..1 (never the sin hash).
static func vn(p: Vector3) -> float:
	var ix := floori(p.x)
	var iy := floori(p.y)
	var iz := floori(p.z)
	var f := p - Vector3(ix, iy, iz)
	f = f * f * (Vector3(3, 3, 3) - 2.0 * f)
	var x0 := lerpf(lerpf(_ih(ix, iy, iz), _ih(ix + 1, iy, iz), f.x), lerpf(_ih(ix, iy + 1, iz), _ih(ix + 1, iy + 1, iz), f.x), f.y)
	var x1 := lerpf(lerpf(_ih(ix, iy, iz + 1), _ih(ix + 1, iy, iz + 1), f.x), lerpf(_ih(ix, iy + 1, iz + 1), _ih(ix + 1, iy + 1, iz + 1), f.x), f.y)
	return lerpf(x0, x1, f.z)


# A mesh with its rest normals in CUSTOM1.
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


# Rings (closed loops, all the same length) joined into a tube with ONE winding (a vote against the outward direction
# from each ring's middle), each end closed with a fan if asked. uv2(i, j) per vertex.
static func loft(b, rings: Array, uv2: Callable, caps := true) -> void:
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
	if caps:
		for e in [0, rings.size() - 1]:
			var m: int = b.add(cen[e], Vector2(0.5, 0.5), uv2.call(e, 0))
			var out: Vector3 = (cen[e] as Vector3) - (cen[1 if e == 0 else rings.size() - 2] as Vector3)
			for j in n:
				b.tri(m, base + e * n + j, base + e * n + (j + 1) % n, out)


# A tapering round tube along pts (a claw, a strap's roll), radius r(t); UV2.x = t along it.
static func branch(b, pts: Array, n: int, sides: int, r: Callable, caps := true) -> void:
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
	loft(b, rings, func(i: int, j: int) -> Vector2: return Vector2(float(i) / (cnt - 1), float(j) / sides), caps)


# A claw: a curved, flattened hook from root along dir, curling toward `curl`, `len` long, `r` thick at the root.
static func claw(b, root: Vector3, dir: Vector3, curl: Vector3, len: float, r: float) -> void:
	var d := dir.normalized()
	var c := (curl - d * curl.dot(d)).normalized()
	var pts := []
	for i in 5:
		var t := float(i) / 4.0
		pts.append(root + d * len * t * (1.0 - 0.15 * t) + c * len * 0.55 * t * t)
	b.paint(Color(0.5, 0.5, 0.5, 0.5), P_CLAW)
	branch(b, pts, 6, 5, func(t: float) -> float: return r * pow(1.0 - t, 0.9) + 0.0006)


# ---------------- the bandage builder ----------------
# A surface wrapped in linen bands: rows follow the bands. Row s (band k = floor(s), f = s - k across it) runs round at
#   t = t0 + w * (s + tilt(s) * sin(a + turn(s))),
# so each band is a ring tipped a little its own way (tilt eases off to plain rings at the two ends, `ends` bands long).
# surf(t, a, h) -> the point at t along, a round, h of a band's thickness out (0..1); inside(t, a) -> a point inside
# (which way is out); cols the angles round (closed: one more is added, a full turn on, for the seam). paint(t, a, s)
# -> the vertex colour (default: Color(seed, 0, 1, a tone per band)). Rows past t0 or t1 are clamped onto the end.
static func bands(b, surf: Callable, inside: Callable, t0: float, t1: float, w: float, cols: Array, seed: float, tilt: float,
		paint := Callable(), ends := 0.8, band := BAND, closed := true, flat := 0.0, stop := INF) -> void:
	var span := (t1 - t0) / w
	var angs: Array = cols.duplicate()
	if closed:
		angs.append(float(cols[0]) + TAU)
	var nc := angs.size()
	var tilt_at := func(s: float) -> float:
		var e := smoothstep(flat, flat + ends, s) * smoothstep(span, span - ends, s) if ends > 0.0 else 1.0
		return tilt * (0.55 + 0.45 * vn(Vector3(s * 0.37 + seed * 7.1, seed * 3.3, 1.7))) * e
	var turn_at := func(s: float) -> float:
		return seed * 6.3 + 0.8 * sin(s * 0.33 + seed * 2.9)
	var rows := []          # [s, [t per column]]
	var k := floori(-tilt) - 1
	var last_below := []
	var done := false
	while not done:
		for e in band:
			var s := float(k) + float(e[0])
			var ts := []
			var below := true
			var above := true
			var A: float = tilt_at.call(s)
			var P: float = turn_at.call(s)
			for j in nc:
				var t := t0 + w * (s + A * sin(float(angs[j]) + P))
				below = below and t <= t0
				above = above and t >= t1
				ts.append(clampf(t, t0, t1))
			if below:
				last_below = [s, ts, e[1]]
				continue
			if not last_below.is_empty():
				rows.append(last_below)
				last_below = []
			rows.append([s, ts, e[1]])
			if above or s > stop:
				done = true
				break
		k += 1
		if k > span + tilt + 4.0:
			done = true
	var base: int = b.v.size()
	for r in rows:
		var s: float = r[0]
		var arc := 0.0
		var prev := Vector3.ZERO
		for j in nc:
			var t: float = r[1][j]
			var a: float = angs[j]
			var h: float = r[2]
			# (flat where it ends: the band tucked under)
			h *= smoothstep(0.0, w * 0.35, minf(t - t0, t1 - t)) if (t <= t0 + w * 0.35 or t >= t1 - w * 0.35) else 1.0
			var p: Vector3 = surf.call(t, a, h)
			if j > 0:
				arc += p.distance_to(prev)
			prev = p
			var bk := floori(s)
			var col: Color = paint.call(t, a, s) if paint.is_valid() else Color(seed, 0.0, 1.0, 0.2 + 0.6 * _ih(bk, int(seed * 1000.0), 5))
			b.paint(col, P_WRAP)
			b.add(p, Vector2(arc, s * w), Vector2(s, arc))
	for i in rows.size() - 1:
		for j in nc - 1:
			var a := base + i * nc + j
			var bb := base + i * nc + j + 1
			var c := base + (i + 1) * nc + j + 1
			var d := base + (i + 1) * nc + j
			var tm: float = (float(rows[i][1][j]) + float(rows[i + 1][1][j + 1])) * 0.5
			var am: float = (float(angs[j]) + float(angs[j + 1])) * 0.5
			var o: Vector3 = (b.v[a] + b.v[c]) * 0.5 - (inside.call(tm, am) as Vector3)
			b.tri(a, bb, c, o)
			b.tri(a, c, d, o)


# n angles round a full turn from a0, closer together where dens(a) is bigger.
static func angles(n: int, a0: float, dens: Callable) -> Array:
	var steps := 720
	var cum := [0.0]
	for i in steps:
		cum.append(float(cum[i]) + float(dens.call(a0 + TAU * (i + 0.5) / steps)))
	var total: float = cum[steps]
	var out := []
	var kk := 0
	for i in n:
		var want := total * i / n
		while kk < steps - 1 and float(cum[kk + 1]) < want:
			kk += 1
		var f := clampf((want - float(cum[kk])) / maxf(float(cum[kk + 1]) - float(cum[kk]), 1e-9), 0.0, 1.0)
		out.append(a0 + TAU * (kk + f) / steps)
	return out


static func even(n: int, a0 := 0.0) -> Array:
	var out := []
	for i in n:
		out.append(a0 + TAU * i / n)
	return out


# ---------------- the skull ----------------

# The plain skull (no features) the way d points from C.
static func _base(d: Vector3) -> Vector3:
	var rx := RX
	var ry := RU if d.y > 0.0 else RD
	var rz := RF if d.z > 0.0 else RB
	var fz := clampf(d.z, 0.0, 1.0)
	# the face narrows below the cheekbones to the muzzle of the upper jaw, the back of the skull round and full
	rx *= 1.0 - 0.2 * smoothstep(0.0, -0.6, d.y) * smoothstep(0.15, 0.75, fz)
	rx *= 1.0 + 0.05 * smoothstep(0.2, -0.6, d.z) * smoothstep(-0.4, 0.3, d.y)
	# a broad, flatter brow
	rz *= 1.0 - 0.04 * smoothstep(0.2, 0.6, d.y) * smoothstep(0.4, 0.9, fz)
	var q := Vector3(absf(d.x) / rx, absf(d.y) / ry, absf(d.z) / rz)
	var l := pow(pow(q.x, SE) + pow(q.y, SE) + pow(q.z, SE), 1.0 / SE)
	# the lower face: a square jaw and a chin, down to about 2.0 (blended in under the cheekbones, at the front)
	var w := smoothstep(-0.25, -0.7, d.y) * smoothstep(-0.1, 0.45, d.z)
	if w > 0.0:
		var jx := 0.095 * (1.0 - 0.12 * smoothstep(0.55, 0.95, fz))
		var jq := Vector3(absf(d.x) / jx, absf(d.y) / 0.152, absf(d.z) / 0.12)
		var lj := pow(pow(jq.x, 3.2) + pow(jq.y, 3.2) + pow(jq.z, 3.2), 1.0 / 3.2)
		l = lerpf(l, lj, w)
	return C + d / l


static func _dir(p: Vector3) -> Vector3:
	return (p - C).normalized()


static func base_n(d: Vector3) -> Vector3:
	var t1 := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
	var t2 := d.cross(t1).normalized()
	var e := 0.004
	var a := _base((d + t1 * e).normalized()) - _base((d - t1 * e).normalized())
	var bb := _base((d + t2 * e).normalized()) - _base((d - t2 * e).normalized())
	var n := a.cross(bb).normalized()
	return n if n.dot(d) > 0.0 else -n


# ---- the face's lines (the shader's FACE has the same, per pixel) ----

# The upper lip: where the cranium's bands stop over the upper teeth at |x| (a strip of bare gum bone shows under it):
# turned up toward the corners, then coming down round them to the grin's corner.
static func upper_lip(ax: float) -> float:
	if ax < MOUTH_W:
		return GUM_Y + 0.008 + 0.009 * pow(ax / MOUTH_W, 2.0)
	return lerpf(GUM_Y + 0.017, CORNER.y, pow(clampf((ax - MOUTH_W) / (CORNER.x - MOUTH_W), 0.0, 1.0), 0.8))


# The lower lip: the jaw's top edge in the grin, rising to meet the upper one at the corners.
static func lower_lip(ax: float) -> float:
	return LIP_Y + (CORNER.y - LIP_Y) * pow(minf(ax / CORNER.x, 1.0), 2.6)


# The chin's pole (the head's bands are rings round it near the chin) and how far round from it p is (the bands' t).
static func ring_t(p: Vector3) -> float:
	return acos(clampf(_dir(p).dot(-POLE.normalized()), -1.0, 1.0))


# How deep in the jaw's region p is (1 well inside, 0 out): inside the ring JAW_S, under the upper lip.
static func jaw_zone(p: Vector3) -> float:
	var ax := absf(p.x)
	return smoothstep(JAW_S * 0.29 + 0.06, JAW_S * 0.29 - 0.04, ring_t(p)) * smoothstep(upper_lip(ax) + 0.006, upper_lip(ax) - 0.004, p.y)


# How far the upper teeth stand forward at x (they follow the front of the skull at the gum, a little in).
static func teeth_z(x: float) -> float:
	return _front_z(x, GUM_Y) - 0.006


# The base skull's front (z) at (x, y), found along the row.
static func _front_z(x: float, y: float) -> float:
	var key := "fz%.4f_%.4f" % [x, y]
	if _cache.has(key):
		return _cache[key]
	# march a ray in from the front
	var z := 0.3
	var lo := C.z
	var hi := 0.3
	for i in 30:
		var mid := (lo + hi) * 0.5
		var p := Vector3(x, y, mid)
		var d := _dir(p)
		var s := _base(d)
		if (p - C).length() > (s - C).length():
			hi = mid
		else:
			lo = mid
	z = (lo + hi) * 0.5
	_cache[key] = z
	return z


# The eye opening's shape at the front point (|x|, y): < 1 inside (an almond, tilted: the inner corners low, a scowl).
static func _eye_q(ax: float, y: float) -> float:
	var dx := ax - EYE.x
	var yc := EYE.y + 0.3 * dx
	var dy := y - yc
	var rx := 0.037
	var ry := 0.025 * (1.0 - 0.45 * smoothstep(0.0, 0.037, absf(dx)))
	return sqrt(pow(dx / rx, 2.0) + pow(dy / ry, 2.0))


# The nose hollow: how far outside it (metres; < 0 inside). A rounded upside-down triangle.
static func nose_d(ax: float, y: float) -> float:
	var u := clampf((y - (NOSE_Y - 0.015)) / 0.028, 0.0, 1.0)
	var hw := 0.0125 * pow(u, 0.7)
	return maxf(ax - hw, maxf(y - (NOSE_Y + 0.013), (NOSE_Y - 0.015) - y))


# How near an opening the cranium's linen is at p (1 at its edge, 0 a little away): there it curls down into the hollow.
static func dip(p: Vector3) -> float:
	var front := smoothstep(0.02, 0.06, p.z - C.z)
	var ax := absf(p.x)
	var e := smoothstep(1.7, 1.0, _eye_q(ax, p.y))
	var nz := smoothstep(0.01, 0.0, nose_d(ax, p.y))
	var m := smoothstep(0.012, 0.0, p.y - upper_lip(ax)) * smoothstep(0.088, 0.07, ax)
	return maxf(maxf(e, nz), m) * front


# The same for the jaw: its lower lip curling into the grin.
static func dip_j(p: Vector3) -> float:
	var front := smoothstep(0.02, 0.06, p.z - C.z)
	var ax := absf(p.x)
	return smoothstep(0.012, 0.0, lower_lip(ax) - p.y) * smoothstep(0.088, 0.07, ax) * front


# The face carved into the skull at base point p: [moved point, shade (1 .. 0 deep), mouth (1 inside it)].
static func _carve(p: Vector3, n: Vector3) -> Array:
	var ax := absf(p.x)
	var front := smoothstep(0.02, 0.07, p.z - C.z)
	var q := p - n * 0.011 * dip(p)        # (under the linen's curl, out of its way)
	var shade := 1.0
	var mouth := 0.0
	# the sockets: deep bowls under the almonds
	var eq := _eye_q(ax, p.y)
	var bowl := smoothstep(1.3, 0.45, eq)
	bowl = bowl * bowl * (3.0 - 2.0 * bowl)
	q -= n * 0.03 * bowl * front
	shade -= 0.85 * bowl * front
	# the nose hollow
	var nose := smoothstep(0.006, -0.006, nose_d(ax, p.y))
	q -= n * 0.02 * nose * front
	shade -= 0.85 * nose * front
	# the jaw's region: the face goes in deep (the jaw's linen closes over it and swings down into it), dark inside
	var mo := jaw_zone(p)
	q -= n * 0.036 * mo
	q.x *= 1.0 - 0.15 * mo
	mouth = mo
	shade -= 0.6 * mo
	return [q, clampf(shade, 0.05, 1.0), mouth]


# The skull under the shell: rows by height round its face, dense across the face. Dried, dark; its sockets, nose and
# mouth deep.
static func _skull(b) -> void:
	var nr := 36
	var nc := 44
	var rows := []
	var shades := []
	for i in nr + 1:
		var th := PI * float(i) / nr          # 0 the bottom .. PI the top
		th = th + 0.12 * sin(th * 2.0)          # (rows a little closer round the face's middle)
		var row := []
		var srow := []
		for j in nc:
			var u := -1.0 + 2.0 * j / nc
			var ph := PI * 0.5 + PI * signf(u) * pow(absf(u), 1.5)     # PI/2 the face, dense there
			var d := Vector3(sin(th) * cos(ph), -cos(th), sin(th) * sin(ph))
			var p := _base(d)
			var c := _carve(p - base_n(d) * 0.0015, base_n(d))
			row.append(c[0])
			srow.append([c[1], c[2]])
		rows.append(row)
		shades.append(srow)
	b.group()
	var base: int = b.v.size()
	for i in rows.size():
		for j in nc:
			b.paint(Color(shades[i][j][0], shades[i][j][1], 0.0, 0.5), P_SKULL)
			b.add(rows[i][j], Vector2(float(j) / nc, float(i) / nr), Vector2.ZERO)
	for i in rows.size() - 1:
		for j in nc:
			var j2 := (j + 1) % nc
			var a := base + i * nc + j
			var bb := base + i * nc + j2
			var c := base + (i + 1) * nc + j2
			var d := base + (i + 1) * nc + j
			var o: Vector3 = (b.v[a] + b.v[c]) * 0.5 - C
			b.tri(a, bb, c, o)
			b.tri(a, c, d, o)


# The pole's frame: [up, side, front] (bands run round `up`).
static func _pole() -> Array:
	var up := POLE.normalized()
	var side := Vector3.RIGHT
	var fr := side.cross(up).normalized()
	return [up, side, -fr if fr.z < 0.0 else fr]


static func _pole_dir(th: float, ph: float) -> Vector3:
	var f := _pole()
	return ((f[0] as Vector3) * -cos(th) + ((f[1] as Vector3) * cos(ph) + (f[2] as Vector3) * sin(ph)) * sin(th)).normalized()


static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(["head"])
	_skull(b)
	_shell(b, false)
	# the eyes: glowing amber orbs deep in the sockets
	for s: float in [-1.0, 1.0]:
		var c := eye_c()
		c.x *= s
		b.paint(Color.WHITE, P_EYE)
		b.group()
		b.blob(c, 8, 12, func(d: Vector3) -> Vector3: return d * Vector3(0.017, 0.013, 0.011))
	_upper_ridge(b)
	_upper_teeth(b)
	_cache["head"] = finish(b.commit())
	return _cache["head"]


# The bandage shell over the head: the cranium (all round; the shader cuts it under the upper lip inside the band JAW_S,
# and at the eyes and nose), or the jaw (the same bands, so they carry on unbroken: from the chin pole up to the band
# JAW_S, a little further tucked in under the cranium's; the shader cuts it over the lower lip). Bands below JAW_S are
# plain rings round the chin (flat), so the jaw's top edge on the cheeks is just a band's edge. Near an opening the linen
# curls down into it (dip).
static func _shell(b, jaw: bool) -> void:
	var surf := func(t: float, a: float, h: float) -> Vector3:
		var d := _pole_dir(t, a)
		var p := _base(d)
		var dp := dip_j(p) if jaw else dip(p)
		var off := D0 + THICK * h * (1.0 - 0.6 * dp) - 0.008 * dp
		if jaw:
			off -= 0.0045 * smoothstep((JAW_S - 0.02) * 0.29, (JAW_S + 0.06) * 0.29, t)   # (tucked under the cranium's band)
		return p + base_n(d) * off
	var cols := angles(44, -PI * 0.5, func(a: float) -> float: return 1.0 + 1.3 * g(fposmod(a - PI * 0.5 + PI, TAU) - PI, 0.9))
	var flag := 0.7 if jaw else 1.0
	var paint := func(_t: float, _a: float, s: float) -> Color:
		return Color(0.31, flag, 1.0, 0.35 + 0.3 * _ih(floori(s), 31, 5))
	bands(b, surf, func(_t: float, _a: float) -> Vector3: return C, 0.0, PI, 0.29, cols, 0.31, 0.55, paint, 1.2, BAND, true, JAW_S, JAW_S + 0.1 if jaw else INF)


# Where the left eye sits: in its socket, forward enough to fill it.
static func eye_c() -> Vector3:
	var y := EYE.y - 0.002
	var z := _front_z(EYE.x, y)
	return Vector3(EYE.x + 0.002, y, z - 0.023)


# ---------------- the teeth: the skull's own, in ridges of bare bone ----------------

# A skull's tooth from root along to its tip: narrow at the neck where it leaves the bone, its crown fuller, then a
# blunt chisel edge (or a point: sharp, a fang); w wide, dp deep, facing out of the mouth (out). tone: how yellowed.
static func _tooth(b, root: Vector3, tip: Vector3, out: Vector3, w: float, dp: float, sharp: float, tone: float, seed: float) -> void:
	var ax := (tip - root)
	var len := ax.length()
	var d := ax / len
	var side := d.cross(out).normalized()
	var fwd := side.cross(d).normalized()
	if fwd.dot(out) < 0.0:
		fwd = -fwd
	var rings := []
	var levels := [0.0, 0.2, 0.5, 0.78, 0.93, 1.0]
	var prof := [0.8, 0.74, 1.0, 0.94, 0.8, 0.55]
	for i in levels.size():
		var lv: float = levels[i]
		var k: float = prof[i]
		k *= 1.0 - sharp * smoothstep(0.45, 1.0, lv) * 0.85
		var ring := []
		for j in 6:
			var a := TAU * (j + 0.5) / 6.0
			var cx := signf(cos(a)) * pow(absf(cos(a)), 0.7)
			var cz := signf(sin(a)) * pow(absf(sin(a)), 0.7)
			ring.append(root + d * len * lv + side * cx * w * 0.5 * k + fwd * cz * dp * 0.5 * k * (1.0 - 0.25 * lv))
		rings.append(ring)
	b.group()
	b.paint(Color(tone, 0.0, seed, 0.5), P_BONE)
	loft(b, rings, func(i: int, _j: int) -> Vector2: return Vector2(float(levels[i]), 0.0), true)


# The upper gum line at x (where the teeth leave the bone), following the grin's curve.
static func gum_up(ax: float) -> float:
	return GUM_Y + 0.009 * pow(minf(ax, MOUTH_W) / MOUTH_W, 2.0)


# The lower gum line at x, a little over the lower lip.
static func gum_lo(ax: float) -> float:
	return lower_lip(ax) + 0.0055


static func teeth_lo_z(x: float) -> float:
	return teeth_z(x) - 0.0095


const UPPER_X := [0.0056, 0.0164, 0.0272, 0.0378, 0.0482, 0.0585, 0.0672, 0.0752]
const UPPER_W := [0.0088, 0.0082, 0.0084, 0.0082, 0.0082, 0.0098, 0.0076, 0.0072]
const UPPER_L := [0.022, 0.02, 0.019, 0.018, 0.0175, 0.033, 0.013, 0.009]
const LOWER_X := [0.0052, 0.0154, 0.0256, 0.0358, 0.0458, 0.0545, 0.0636]
const LOWER_W := [0.0078, 0.0078, 0.008, 0.008, 0.008, 0.0092, 0.0074]


# The upper row: hanging from the gum along the grin's curve, narrow and uneven, a long fang at each corner.
static func _upper_teeth(b) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9021
	for s: float in [-1.0, 1.0]:
		for i in UPPER_X.size():
			var ax: float = UPPER_X[i]
			var x := ax * s
			var fang := i == 5
			var gy := gum_up(ax)
			var z := teeth_z(x)
			var out := Vector3(x * 5.0, 0.0, 1.0).normalized()
			var len: float = float(UPPER_L[i]) * rng.randf_range(0.86, 1.1)
			var root := Vector3(x, gy + 0.005, z - 0.001)
			var lean := Vector3(rng.randf_range(-0.0018, 0.0018) + (0.0015 * s if fang else 0.0), 0.0, rng.randf_range(-0.0006, 0.0016))
			var tip := Vector3(x, gy - len, z + 0.0015) + lean
			_tooth(b, root, tip, out, float(UPPER_W[i]) * rng.randf_range(0.92, 1.06), 0.0085 if not fang else 0.0098, 1.0 if fang else (0.35 if i >= 6 else 0.0),
					rng.randf(), rng.randf())


# The lower row: standing in the jaw's ridge, behind the upper row (they close behind it), a fang at each corner.
static func _lower_teeth(b) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9033
	for s: float in [-1.0, 1.0]:
		for i in LOWER_X.size():
			var ax: float = LOWER_X[i]
			var x := ax * s
			var fang := i == 5
			var gy := gum_lo(ax)
			var z := teeth_lo_z(x)
			var out := Vector3(x * 5.0, 0.0, 1.0).normalized()
			var top := (2.071 if fang else 2.058 + 0.004 * pow(ax / 0.05, 2.0)) + rng.randf_range(-0.003, 0.002)
			top = maxf(top, gy + 0.007)
			var root := Vector3(x, gy - 0.005, z - 0.001)
			var lean := Vector3(rng.randf_range(-0.0016, 0.0016), 0.0, rng.randf_range(-0.0015, 0.0008))
			var tip := Vector3(x, top, z + 0.001) + lean
			_tooth(b, root, tip, out, float(LOWER_W[i]) * rng.randf_range(0.92, 1.06), 0.0078 if not fang else 0.0092, 1.0 if fang else 0.0,
					rng.randf(), rng.randf())


# A ridge of bare bone along an arch (the upper or lower gum): rings across it (closed, 6 points from prof(x) ->
# [[y, z offset] ...] in the y-z plane at x), swelling a little over each tooth's root.
static func _ridge(b, x0: float, n: int, prof: Callable, roots: Array) -> void:
	var rings := []
	for i in n + 1:
		var x := lerpf(-x0, x0, float(i) / n)
		var bump := 0.0
		for r: float in roots:
			bump = maxf(bump, pow(maxf(0.0, cos(clampf((absf(x) - r) / 0.0105, -1.0, 1.0) * PI * 0.5)), 2.0))
		var ring := []
		for q: Vector2 in prof.call(absf(x), bump):
			ring.append(Vector3(x, q.x, q.y))
		rings.append(ring)
	b.group()
	b.paint(Color(0.5, 1.0, 0.3, 0.5), P_BONE)
	loft(b, rings, func(i: int, _j: int) -> Vector2: return Vector2(1.0, float(i) / n), true)


# The upper ridge: from behind the teeth's roots round their front (a bulge over each) up under the upper lip.
static func _upper_ridge(b) -> void:
	_ridge(b, 0.08, 32, func(ax: float, bump: float) -> Array:
		var gy := gum_up(ax)
		var z := teeth_z(ax)
		var top := upper_lip(ax) + 0.007
		return [Vector2(gy - 0.003, z + 0.0035), Vector2(gy + 0.003, z + 0.0058 + 0.0016 * bump), Vector2(top, z + 0.0045),
				Vector2(top, z - 0.011), Vector2(gy + 0.002, z - 0.009), Vector2(gy - 0.003, z - 0.003)],
		UPPER_X)


# The lower ridge: round the lower teeth's roots, from under the lower lip.
static func _lower_ridge(b) -> void:
	_ridge(b, 0.07, 26, func(ax: float, bump: float) -> Array:
		var gy := gum_lo(ax)
		var z := teeth_lo_z(ax)
		var bot := lower_lip(ax) - 0.007
		return [Vector2(gy + 0.003, z - 0.003), Vector2(gy + 0.003, z + 0.0032), Vector2(gy - 0.003, z + 0.0052 + 0.0015 * bump),
				Vector2(bot, z + 0.004), Vector2(bot, z - 0.011), Vector2(gy - 0.002, z - 0.009)],
		LOWER_X)


# ---------------- the jaw (rigid on the head bone; hinged by MouthRig) ----------------

# The jaw: the head's own bands over the lower face (_shell), the lower ridge and teeth in its front, a dark floor to
# the mouth behind them (seen as it drops).
static func jaw_mesh() -> ArrayMesh:
	if _cache.has("jaw"):
		return _cache["jaw"]
	var b := K.Bag.new()
	b.use(["head"])
	_shell(b, true)
	_lower_ridge(b)
	_lower_teeth(b)
	# the floor of the mouth: from behind the lower teeth back into the throat
	var rows := []
	for i in 6:
		var v := float(i) / 5.0
		var row := []
		for j in 9:
			var u := -1.0 + 2.0 * j / 8.0
			var x0 := lerpf(0.05, 0.035, v) * u
			var z0 := teeth_lo_z(x0) - 0.012
			row.append(Vector3(x0, gum_lo(absf(x0)) - 0.008 - 0.006 * v * v - 0.003 * u * u, lerpf(z0, -0.005, v)))
		rows.append(row)
	b.group()
	b.paint(Color(0.15, 1.0, 0.0, 0.5), P_SKULL)
	b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3.UP)
	_cache["jaw"] = finish(b.commit_rigid())
	return _cache["jaw"]


# A band's height across it (the BAND profile, smoothly).
static func _band_h(f: float) -> float:
	for i in BAND.size() - 1:
		if f <= float(BAND[i + 1][0]):
			var t := (f - float(BAND[i][0])) / (float(BAND[i + 1][0]) - float(BAND[i][0]))
			return lerpf(BAND[i][1], BAND[i + 1][1], t * t * (3.0 - 2.0 * t))
	return lerpf(float(BAND[BAND.size() - 1][1]), float(BAND[0][1]), smoothstep(float(BAND[BAND.size() - 1][0]), 1.0, f))


# ---------------- the neck: wrapped, from inside the collar up into the skull ----------------

static func neck_r(y: float) -> float:
	return K.curve(M.NECK, minf(y, 2.04))


static func neck_mesh() -> ArrayMesh:
	if _cache.has("neck"):
		return _cache["neck"]
	var b := K.Bag.new()
	b.use(M.rule())
	var surf := func(y: float, a: float, h: float) -> Vector3:
		var r := neck_r(y) + 0.002 + THICK * h
		# (the throat slopes back up under the chin, into the jaw, and clear of it as it drops)
		var fr := 1.0 - 0.78 * smoothstep(1.935, 1.995, y) * pow(maxf(sin(a), 0.0), 0.8)
		return Vector3(cos(a) * r, y, sin(a) * r * 1.05 * fr + M.neck_zc(y))
	var inside := func(y: float, _a: float) -> Vector3: return Vector3(0.0, y, M.neck_zc(y))
	bands(b, surf, inside, 1.86, 2.08, 0.042, even(24), 0.62, 0.5, Callable(), 0.6, BAND4)
	_cache["neck"] = finish(b.commit())
	return _cache["neck"]


# ---------------- the crown: ram horns ----------------

# Built for his head and fitted to whatever head the hull describes (scaled to its width, set on its top), as the
# Earth Elemental's antlers are.
static func crown(hull_pts: PackedVector3Array, mat: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "MummyHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = horn_mesh()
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


# A ram's horn (his left; x mirrored): out of the top of his head, up and out, round and down outside his temple, the
# tip curling in and forward beside his cheek: most of a turn of a spiral that tightens as it goes, in a plane facing
# forward and a little out.
const HORN_C := Vector3(0.21, 2.235, -0.012)
static func horn_path(s: float) -> Array:
	if _cache.has("hp%d" % int(s)):
		return _cache["hp%d" % int(s)]
	var pts := []
	var n := 18
	for i in n:
		var t := float(i) / (n - 1)
		var ph := lerpf(deg_to_rad(158.0), deg_to_rad(-150.0), t)
		var r := lerpf(0.125, 0.058, pow(t, 0.85))
		var z := lerpf(-0.025, 0.055, smoothstep(0.15, 1.0, t))
		var q := HORN_C + Vector3(cos(ph) * r, sin(ph) * r, z)
		pts.append(Vector3(q.x * s, q.y, q.z))
	# its root sunk well into the head
	var r0: Vector3 = pts[0]
	pts.insert(0, r0 + (Vector3(0.0, 2.2, 0.0) - r0).normalized() * 0.035)
	var path := K.spline(pts, 54)
	_cache["hp%d" % int(s)] = path
	return path


static func horn_r(t: float) -> float:
	return lerpf(0.05, 0.007, pow(t, 0.85))


static func horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	for side: float in [-1.0, 1.0]:
		var path := horn_path(side)
		var cnt := path.size()
		var fr := K.frames(path, Vector3(0, 0, 1))
		var rings := []
		var sides := 12
		for i in cnt:
			var t := float(i) / (cnt - 1)
			var r := horn_r(t)
			# ridged all the way round: a ring every so often, standing proud
			var rid := 1.0 + 0.085 * pow(0.5 + 0.5 * cos(t * TAU * 21.0), 3.0) * smoothstep(0.92, 0.6, t)
			var ring := []
			for j in sides:
				var a := TAU * j / sides
				# (a rounded triangle in section, its flat face toward the head)
				var tri := 1.0 + 0.1 * cos(3.0 * a + 0.4)
				ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) * 0.92 + (fr[i][1] as Vector3) * sin(a)) * r * rid * tri)
			rings.append(ring)
		b.group()
		b.paint(Color(0.5, 0.5, 0.5, 0.5), P_HORN)
		loft(b, rings, func(i: int, j: int) -> Vector2: return Vector2(float(i) / (cnt - 1), float(j) / sides), true)
		# a bandage knotted round its root (he wrapped those too): two turns and a short loose end
		_horn_wrap(b, path, side)
	_cache["horns"] = to_space(finish(b.commit_rigid()), to_bone)
	return _cache["horns"]


# Two turns of linen round the horn's root, just above the head, and a little tail of it sticking out.
static func _horn_wrap(b, path: Array, side: float) -> void:
	var cnt := path.size()
	var fr := K.frames(path, Vector3(0, 0, 1))
	for turn in 2:
		var i0 := 7 + turn * 4
		var i1 := i0 + 5
		var rings := []
		for i in range(i0, i1 + 1):
			var t := float(i) / (cnt - 1)
			var f := float(i - i0) / (i1 - i0)
			var r := horn_r(t) * (1.12 + 0.05 * float(1 - turn)) + 0.004 * sin(PI * f)
			var ring := []
			for j in 14:
				var a := TAU * j / 14.0
				ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) * 0.92 + (fr[i][1] as Vector3) * sin(a)) * r)
			rings.append(ring)
		b.group()
		var base: int = b.v.size()
		b.paint(Color(0.77, 0.0, 1.0, 0.4 + 0.2 * turn), P_WRAP)
		loft(b, rings, func(i: int, j: int) -> Vector2: return Vector2(float(i) / 5.0 + turn, float(j) / 14.0 * 0.12), false)
		var uvs: PackedVector2Array = b.uv
		for k in range(base, b.v.size()):
			uvs[k] = Vector2(b.uv2[k].y, b.uv2[k].x * 0.03)
		b.uv = uvs
	# the loose end: a short strip hanging out from the lower wrap, outward and down
	var p0 := (path[12] as Vector3)
	var outv := Vector3(side, -0.4, 0.3).normalized()
	var pts := [p0 + outv * horn_r(12.0 / (cnt - 1)) * 1.1, p0 + outv * 0.035 + Vector3(0, -0.012, 0.004), p0 + outv * 0.06 + Vector3(0.0, -0.03, 0.01)]
	strip(b, pts, Vector3(0, 0, 1), 0.016, 0.77)


# A strip of linen along pts (a loose end, a tie): `w` wide, facing `face` at its root and turning `twist` radians
# about its length by its end (so it shows a face from most sides), both sides drawn, narrowing a little.
static func strip(b, pts: Array, face: Vector3, w: float, seed: float, n := 8, twist := 0.0) -> void:
	var path := K.spline(pts, n)
	var cnt := path.size()
	for side in 2:
		var base: int = b.v.size()
		var nrms := []
		b.group()
		b.paint(Color(seed, 0.0, 1.0, 0.5), P_WRAP)
		for i in cnt:
			var t := float(i) / (cnt - 1)
			var tg: Vector3 = ((path[mini(i + 1, cnt - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
			var fc := face.rotated(tg, twist * t) if twist != 0.0 else face
			var across := tg.cross(fc).normalized()
			var nrm := across.cross(tg).normalized()
			if nrm.dot(fc) < 0.0:
				nrm = -nrm
			var sg := 1.0 if side == 0 else -1.0
			nrms.append(nrm * sg)
			var ww := w * (1.0 - 0.2 * t) * 0.5
			for j in 3:
				var u := float(j) / 2.0 - 0.5
				var p := (path[i] as Vector3) + across * u * 2.0 * ww + nrm * sg * 0.0006 + nrm * 0.0025 * (1.0 - 4.0 * u * u)
				b.add(p, Vector2((u + 0.5) * w, t * 0.08), Vector2(0.2 + (u + 0.5) * 0.35, t * 0.08))
		for i in cnt - 1:
			for j in 2:
				var a := base + i * 3 + j
				b.tri(a, a + 1, a + 4, nrms[i])
				b.tri(a, a + 4, a + 3, nrms[i])


# ---------------- the material ----------------

static func material() -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()   # (a Color reaches a vec3 uniform darker: undo that, so lin() gets it as seen)
	return K.material("mummy_demon", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


# A material of one body's own, the same shader and values (the throat's glow brightens on it alone).
static func own(shared: ShaderMaterial) -> ShaderMaterial:
	var o := ShaderMaterial.new()
	o.shader = shared.shader
	for u in shared.shader.get_shader_uniform_list():
		o.set_shader_parameter(u["name"], shared.get_shader_parameter(u["name"]))
	return o


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var consts := "const vec3 HC = %s;\nconst vec2 EYEO = vec2(%.5f, %.5f);\nconst float NOSE_Y = %.5f;\nconst float GUM_Y = %.5f;\nconst float MW = %.5f;\n" % [_v3(C), EYE.x, EYE.y, NOSE_Y, GUM_Y, MOUTH_W]
	consts += "const float LIP_Y = %.5f;\nconst vec2 CORNER = vec2(%.5f, %.5f);\nconst float JAW_S = %.5f;\n" % [LIP_Y, CORNER.x, CORNER.y, JAW_S]
	var code := SHADER.replace("$EYE", _v3(eye_c())) + consts + NOISE + FACE + FRAG
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 linen_col; uniform vec3 linen_old_col; uniform vec3 linen_dark_col; uniform vec3 stain_col; uniform vec3 grime_col;
uniform vec3 flesh_col; uniform vec3 socket_col;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col;
uniform vec3 turq_col; uniform vec3 lapis_col; uniform vec3 carnelian_col;
uniform vec3 gem_col; uniform vec3 gem_hot_col;
uniform vec3 bone_col; uniform vec3 bone_dark_col; uniform vec3 mouth_col; uniform vec3 gum_col;
uniform vec3 tooth_col; uniform vec3 tooth_dark_col;
uniform vec3 eye_col; uniform vec3 eye_hot_col; uniform vec3 eye_rim_col;
uniform vec3 horn_col; uniform vec3 horn_hi_col; uniform vec3 horn_dark_col;
uniform vec3 claw_col; uniform vec3 cloth_col; uniform vec3 cloth_dark_col;
uniform float mouth_open = 0.0;   // (0 shut .. 1 his jaw dropped its widest: scripts/mouth_rig.gd, on his own copy)
varying vec3 rp;
varying vec3 rn;
varying float part;
varying vec4 vc;
varying vec2 uv1;
varying vec2 uv2v;

const vec3 EYE = $EYE;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	rn = CUSTOM1.xyz;
	vc = COLOR;
	uv1 = UV;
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

// a bumped normal from a height h (0..1, times k metres) by screen-space derivatives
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

// distance from p to the segment ab
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-8), 0.0, 1.0);
	return length(pa - ba * h);
}

// An invented glyph (never a real script's letter) in a cell, q -0.5..0.5: how far from its stroke.
float glyph(vec2 q, int id) {
	float d = 9.0;
	if (id == 0) { d = abs(length(q) - 0.28); }                                          // a ring
	else if (id == 1) { d = min(abs(length(q) - 0.3), length(q) - 0.06); }               // a ring with a dot
	else if (id == 2) { d = abs(q.y - 0.13 * sin(q.x * 11.0)); d = max(d, abs(q.x) - 0.38); }   // a wave
	else if (id == 3) {                                                                     // a triangle
		d = min(min(seg(q, vec2(-0.3, -0.25), vec2(0.3, -0.25)), seg(q, vec2(0.3, -0.25), vec2(0.0, 0.3))), seg(q, vec2(0.0, 0.3), vec2(-0.3, -0.25)));
	}
	else if (id == 4) {                                                                     // an almond with a dot
		vec2 e = vec2(q.x, q.y * 2.1);
		d = min(abs(length(e) - 0.32) * 0.6, length(q) - 0.05);
	}
	else if (id == 5) { d = abs(length(q - vec2(0.0, 0.18)) - 0.3); d = max(d, q.y - 0.12); }   // a bowl
	else if (id == 6) { d = min(abs(q.y - 0.12), abs(q.y + 0.12)); d = max(d, abs(q.x) - 0.32); } // two bars
	else { d = abs(q.x); d = max(d, abs(q.y) - 0.34); d = min(d, length(q - vec2(0.0, 0.34)) - 0.07); } // a staff with a knob
	return d;
}

void fragment() {
	vec3 c = vec3(0.5);
	float rough = 0.8;
	float spec = 0.35;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	float h = 0.0;
	float bk = 0.0;
	float tone = 0.75 + 0.5 * vc.a;
	vec3 vn_ = normalize((VIEW_MATRIX * vec4(rn, 0.0)).xyz);
	if (part < 0.5 || (part > 7.5 && part < 8.5)) {
		// ---------------- linen: his bandages, and the cloth of his kilt ----------------
		bool kilt = part > 7.5;
		float cov = kilt ? 1.0 : vc.b;
		float rimd = 0.0;     // near an opening's torn edge (1 at it): the linen curls down into the dark hollow there
		float spill = 0.0;    // the eyes' glow on the linen
		if (!kilt && vc.g > 0.5) {
			// the head's shell, cut per pixel: frayed edges, never a hard line. Inside the band JAW_S the cranium stops
			// at the upper lip and the jaw at the lower one (past the grin's corners that leaves the band's own edge)
			float fr = fray_at(rp);
			float ax = abs(rp.x);
			float front = smoothstep(0.02, 0.06, rp.z - HC.z);
			float mouth = front * smoothstep(CORNER.x + 0.004, CORNER.x - 0.012, ax);
			if (vc.g > 0.85) {
				// the cranium: the eyes, the nose hollow, the upper lip
				float de = front > 0.3 ? (eye_q(rp) - 1.0) * 0.024 : 1.0;
				float dn = front > 0.3 ? nose_d(rp) : 1.0;
				float dm = uv2v.x < JAW_S ? rp.y - upper_lip(ax) : 1.0;
				if (min(min(de, dn), dm) < fr) { discard; }
				float re = 1.0 - smoothstep(0.0, 0.01, de - fr);
				float rn_ = 1.0 - smoothstep(0.0, 0.007, dn - fr);
				float rm = (1.0 - smoothstep(0.0, 0.008, rp.y - upper_lip(ax) - fr)) * mouth;
				rimd = max(max(re, rn_), rm);
				spill = exp(-max(de, 0.0) / 0.011) * front;
			} else {
				// the jaw: up to the band JAW_S (a little more, tucked under), under the lower lip
				float dm = lower_lip(ax) - rp.y;
				if (uv2v.x > JAW_S + 0.1 || dm < fr) { discard; }
				rimd = (1.0 - smoothstep(0.0, 0.008, dm - fr)) * mouth;
			}
		}
		vec2 q = uv1;                          // metres: along the band (or across the kilt), across it
		float s = kilt ? 0.0 : uv2v.x;
		float k = floor(s);
		float f = s - k;
		float seed = vc.r;
		float bh = hi(ivec3(int(k) + 50, int(seed * 977.0), 13));
		// the weave: warp and weft, threads of uneven thickness, faded out before it can shimmer
		float F = kilt ? 420.0 : 360.0;
		vec2 tq = kilt ? vec2(q.x * 0.55, q.y * 1.8) * F : q * F;
		float aa = clamp(max(fwidth(tq.x), fwidth(tq.y)) * 0.7, 0.0, 1.0);
		float warp = 0.5 + 0.5 * cos(tq.x * 6.2831853);
		float weft = 0.5 + 0.5 * cos(tq.y * 6.2831853);
		float ov = step(0.5, fract((floor(tq.x) + floor(tq.y)) * 0.5));
		float slub = 0.75 + 0.5 * n3(vec3(tq.x * 0.08, floor(tq.y), seed * 30.0));
		float wv = mix(mix(warp * slub, weft, ov), 0.5, aa);
		// the band's own colour: some whiter, some yellowed with age, some greyer
		vec3 base = mix(linen_col, linen_old_col, smoothstep(0.35, 0.95, bh) * 0.85);
		base = mix(base, linen_col * vec3(0.9, 0.92, 0.95), smoothstep(0.2, 0.0, bh) * 0.6);
		c = base * tone * (0.96 + 0.06 * wv);
		// tea stains and old blotches, in soft-edged patches
		float st = n3(rp * 7.0 + vec3(seed * 9.0, 3.0, 1.0)) * 0.65 + n3(rp * 19.0 + vec3(2.0)) * 0.35;
		float stain = smoothstep(0.58, 0.74, st);
		c = mix(c, c * stain_col * 1.7, stain * 0.3);
		float ring = smoothstep(0.035, 0.0, abs(st - 0.6)) * 0.12;
		c = mix(c, stain_col, ring * (1.0 - aa));
		// grime gathered low down (feet and shins), and on his hands
		float low = smoothstep(0.55, 0.05, rp.y) + smoothstep(0.93, 1.06, abs(rp.x)) * smoothstep(1.6, 1.75, rp.y);
		c = mix(c, grime_col, clamp(low, 0.0, 1.0) * (0.22 + 0.2 * n3(rp * 12.0)));
		if (!kilt) {
			// the shadow under the band above's edge (it laps over this one's top), the lit lip of this band's own edge
			float under = smoothstep(0.45, 1.0, f);
			c *= mix(1.0, 0.48, under * under);
			float lip = 1.0 - smoothstep(0.0, 0.06, f);
			// its edge frayed: loose threads hanging off it, little notches torn out of it
			float fr = n3(vec3(q.x * 260.0, k * 3.7, seed * 11.0));
			float fray = smoothstep(0.55, 0.8, fr) * (1.0 - smoothstep(0.0, 0.07 + 0.05 * fr, f));
			c = mix(c, c * 1.12, lip * 0.6);
			c = mix(c, linen_dark_col, fray * 0.35 * (1.0 - aa));
			// a torn place here and there, the darker layer under it showing
			float tear = smoothstep(0.88, 0.9, n3(vec3(q.x * 40.0, s * 2.3, seed * 17.0))) * smoothstep(0.15, 0.3, f) * smoothstep(0.75, 0.6, f);
			c = mix(c, linen_dark_col, tear * 0.55);
			h = wv * 0.25 + lip * 0.5 - tear * 0.6;
			bk = 0.0011;
			// where the shell is opened (the head), the edge darkened as it rolls in; bare: dried flesh, dark
			float edge = smoothstep(0.5, 0.85, cov);
			c *= mix(0.55, 1.0, edge);
			// (the head) round an opening the linen darkens as it curls away down into the hollow, the curl's crown a
			// little lighter just outside
			float crown = smoothstep(0.35, 0.7, rimd) * (1.0 - smoothstep(0.7, 0.95, rimd));
			c *= mix(1.0, mix(0.3, 0.6, spill), pow(smoothstep(0.55, 1.0, rimd), 1.4)) * (1.0 + 0.1 * crown);
			h += crown * 0.35 - smoothstep(0.6, 1.0, rimd) * 0.6;
			float fl = 0.9 + 0.1 * sin(TIME * 2.7) * sin(TIME * 1.3 + 1.0);
			c = mix(c, c * vec3(1.15, 0.95, 0.75), spill * 0.5);
			emit += lin(mix(eye_rim_col, eye_col, 0.6)) * spill * 0.3 * fl;
			if (vc.g < 0.5) {
				vec3 bare = mix(flesh_col, gum_col, 0.2) * 0.75;
				c = mix(bare, c, smoothstep(0.35, 0.65, cov));
				emit += lin(eye_rim_col) * (1.0 - smoothstep(0.35, 0.65, cov)) * mouth_open * 0.15;
			}
		} else {
			// the kilt: faint lines down it, darker and stained toward its torn hem
			float hem = smoothstep(0.55, 1.0, q.y / max(uv2v.y, 0.01));
			c = mix(c * cloth_col / linen_col, cloth_dark_col, hem * 0.6);
			c *= 0.9 + 0.15 * n3(vec3(q.x * 60.0, q.y * 4.0, seed * 5.0));
			h = wv * 0.3;
			bk = 0.0008;
		}
		rough = 0.92;
		spec = 0.25;
		BACKLIGHT = lin(c) * (kilt ? 0.12 : 0.04);
	} else if (part < 1.5) {
		// ---------------- gold: engraved, its rims chased, inlaid with enamel bands ----------------
		vec2 q = uv1;
		vec2 L = max(uv2v, vec2(0.001));
		int pat = int(vc.r * 8.0 + 0.5);
		int inl = int(vc.g * 4.0 + 0.5);
		float edge = min(min(q.x, L.x - q.x), min(q.y, L.y - q.y));
		float groove = 0.0;
		// a chased line round every plate, a little in from its edge
		groove = max(groove, 1.0 - smoothstep(0.0012, 0.0024, abs(edge - 0.008)));
		vec3 enamel = vec3(0.0);
		float en = 0.0;
		if (pat == 1) {
			// rows of invented glyphs between ruled lines
			float rowh = 0.026;
			float rv = (q.y - 0.013) / rowh;
			float ri = floor(rv);
			float rf = rv - ri;
			groove = max(groove, (1.0 - smoothstep(0.0008, 0.0018, abs(rf * rowh))) * step(0.012, edge));
			float cw = 0.022;
			float ci = floor(q.x / cw);
			vec2 cq = vec2(fract(q.x / cw) - 0.5, (rf - 0.5) * rowh / cw);
			int id = int(hi(ivec3(int(ci), int(ri), 7)) * 8.0);
			float gd = glyph(cq * vec2(1.0, 1.15), id) * cw;
			groove = max(groove, (1.0 - smoothstep(0.0007, 0.0016, gd)) * step(0.013, edge));
		} else if (pat == 2) {
			// chevrons (feathers) pointing down the plate
			float v = q.y / 0.018 + abs(q.x - L.x * 0.5) / 0.022;
			groove = max(groove, (1.0 - smoothstep(0.03, 0.09, abs(fract(v) - 0.5) * 2.0 - 0.85)) * step(0.012, edge) * 0.8);
		} else if (pat == 3) {
			// scales
			vec2 sc = vec2(q.x / 0.02, q.y / 0.014);
			sc.x += 0.5 * mod(floor(sc.y), 2.0);
			vec2 sf = fract(sc) - vec2(0.5, 0.1);
			float sd = abs(length(sf * vec2(1.0, 1.3)) - 0.45);
			groove = max(groove, (1.0 - smoothstep(0.04, 0.1, sd)) * step(0.01, edge) * 0.85);
		}
		if (inl > 0) {
			// enamel inlay bands across the plate (collar, belt): turquoise and lapis cells between gold ribs
			float v = q.y / L.y;
			float bandv = 0.0;
			vec3 bc = turq_col;
			if (inl == 1) {
				// the collar: rows out from the neck: gold, turquoise, gold, lapis, gold, carnelian drops, gold
				if (v > 0.16 && v < 0.33) { bandv = 1.0; bc = turq_col; }
				else if (v > 0.43 && v < 0.6) { bandv = 1.0; bc = lapis_col; }
				else if (v > 0.7 && v < 0.85) { bandv = 1.0; bc = turq_col; }
				float cell = fract(q.x / (v > 0.43 && v < 0.6 ? 0.016 : 0.012));
				float rib = 1.0 - smoothstep(0.05, 0.14, min(cell, 1.0 - cell));
				en = bandv * (1.0 - rib);
			} else if (inl == 2) {
				// the belt: a stripe of lapis between two of turquoise, cells along it
				if (v > 0.18 && v < 0.36) { bandv = 1.0; bc = turq_col; }
				else if (v > 0.42 && v < 0.58) { bandv = 1.0; bc = lapis_col; }
				else if (v > 0.64 && v < 0.82) { bandv = 1.0; bc = turq_col; }
				float cell = fract(q.x / 0.014);
				float rib = 1.0 - smoothstep(0.05, 0.14, min(cell, 1.0 - cell));
				en = bandv * (1.0 - rib);
			} else if (inl == 3) {
				// a cuff: one band of turquoise round it
				if (v > 0.3 && v < 0.7) { bandv = 1.0; bc = turq_col; }
				float cell = fract(q.x / 0.013);
				float rib = 1.0 - smoothstep(0.05, 0.14, min(cell, 1.0 - cell));
				en = bandv * (1.0 - rib);
			} else {
				// the apron: a field of turquoise and lapis bands down it between gold ribs, inside a gold border
				vec2 m = (q - L * 0.5) / (L * 0.5);
				float inside = step(abs(m.x), 0.62 - 0.25 * smoothstep(0.3, 1.0, m.y)) * step(-0.82, m.y) * step(m.y, 0.72);
				float bb = fract(q.y / 0.032);
				float rib = 1.0 - smoothstep(0.06, 0.16, min(bb, 1.0 - bb));
				en = inside * (1.0 - rib);
				bc = mod(floor(q.y / 0.032), 2.0) < 0.5 ? turq_col : lapis_col;
			}
			enamel = bc * (0.85 + 0.25 * n3(rp * 140.0));
		}
		float wear = n3(rp * 30.0);
		c = gold_col * tone * (0.88 + 0.18 * wear);
		c = mix(c, gold_dark_col, groove * 0.75);
		c = mix(c, gold_hi_col, smoothstep(0.0035, 0.0, edge) * 0.35);
		// grime settled in the low places
		c = mix(c, gold_dark_col, smoothstep(0.6, 0.85, n3(rp * 55.0)) * 0.18);
		metal = mix(0.62, 0.0, en);
		rough = mix(mix(0.3, 0.55, groove), 0.42, en);
		spec = mix(0.6, 0.3, en);
		c = mix(c, enamel, en);
		h = 1.0 - groove * 0.8 - en * 0.25;
		bk = 0.0009;
		// (a touch of its own warmth: with nothing to mirror but a plain sky, bare metallic gold reads brown)
		emit += lin(gold_col) * 0.035 * (1.0 - en) * (0.4 + 0.6 * clamp(vn_.y * 0.5 + 0.5, 0.0, 1.0));
	} else if (part < 2.5) {
		// enamel beads: glassy colour
		c = vc.rgb * (0.85 + 0.25 * n3(rp * 160.0));
		rough = 0.5;
		spec = 0.35;
	} else if (part < 3.5) {
		// gems: a deep glow from inside, brighter facing you
		float fr = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		c = mix(vc.rgb * 0.4, gem_hot_col, pow(abs(fr), 4.0) * 0.6);
		emit = lin(mix(gem_col, gem_hot_col, pow(max(fr, 0.0), 3.0))) * (1.1 + 0.15 * sin(TIME * 1.9 + rp.x * 20.0));
		rough = 0.12;
		spec = 0.8;
	} else if (part < 4.5) {
		// the skull's teeth, and the ridges of bare bone they stand in
		float t = uv2v.x;
		if (vc.g > 0.5) {
			// a gum ridge: old dry bone, porous, darker in its pits and down toward the mouth
			float pit = n3(rp * 900.0);
			c = bone_col * (0.82 + 0.2 * n3(rp * 200.0));
			c = mix(c, bone_dark_col, smoothstep(0.5, 0.85, n3(rp * 80.0 + vec3(4.0))) * 0.5);
			c *= 1.0 - 0.18 * smoothstep(0.74, 0.92, pit);
			h = 1.0 - pit * 0.5;
			bk = 0.0002;
			rough = 0.78;
			spec = 0.3;
		} else {
			// a tooth: yellowed ivory (each its own), browner at the root, a stain or two down it, paler at the edge
			c = mix(tooth_col, tooth_col * vec3(0.9, 0.8, 0.55), vc.r * 0.75);
			c *= 0.88 + 0.18 * n3(rp * 180.0);
			c = mix(tooth_dark_col, c, smoothstep(0.04, 0.42, t));
			c = mix(c, tooth_dark_col, smoothstep(0.62, 0.9, n3(vec3(rp.x * 420.0, rp.y * 45.0, vc.b * 30.0))) * 0.4);
			c = mix(c, c * vec3(1.06, 1.06, 1.1), smoothstep(0.8, 1.0, t));
			rough = 0.42;
			spec = 0.45;
		}
		emit += lin(eye_rim_col) * mouth_open * 0.02 * (1.0 - t);
	} else if (part < 5.5) {
		// horn: aged tan, ridged rings proud and ivory, the grooves between dark, umber at the tip
		float t = uv2v.x;
		float rid = pow(0.5 + 0.5 * cos(t * 6.2831853 * 21.0), 3.0) * smoothstep(0.92, 0.6, t);
		float fine = 0.5 + 0.5 * sin(t * 6.2831853 * 120.0 + n3(rp * 40.0) * 4.0);
		c = mix(horn_col, horn_dark_col, smoothstep(0.55, 1.0, t) * 0.85);
		c = mix(c * 0.55, c, smoothstep(0.0, 0.4, rid + 0.15 * fine));
		c = mix(c, horn_hi_col, rid * 0.45 * (1.0 - smoothstep(0.6, 0.95, t)));
		c *= 0.9 + 0.2 * n3(rp * vec3(30.0, 30.0, 30.0));
		h = rid * 0.8 + fine * 0.2;
		bk = 0.0012;
		rough = mix(0.55, 0.32, rid);
		spec = 0.45;
	} else if (part < 6.5) {
		// claws: near black, glossy, lighter and bonier at the root
		c = claw_col * mix(2.4, 0.9, smoothstep(0.0, 0.5, uv2v.x)) * (0.85 + 0.3 * n3(rp * 220.0));
		rough = 0.25;
		spec = 0.6;
	} else if (part < 7.5) {
		// the eyes: amber, a white-hot heart, a red rim; a slow flicker like coals
		float fr = smoothstep(0.15, 0.95, dot(NORMAL, VIEW));
		c = mix(eye_rim_col, eye_col, smoothstep(0.0, 0.45, fr));
		c = mix(c, eye_hot_col, smoothstep(0.7, 1.0, fr));
		float fl = 0.9 + 0.1 * sin(TIME * 2.7) * sin(TIME * 1.3 + 1.0);
		emit = lin(c) * 3.0 * fl;
		c *= 0.3;
		rough = 0.3;
	} else {
		// the skull under his bandages: dried, dark, the sockets and the mouth deeper still; lit amber round the eyes
		float sh = vc.r;
		float mo = vc.g;
		c = mix(socket_col, flesh_col, sh) * (0.85 + 0.3 * n3(rp * 90.0));
		c = mix(c, mouth_col, mo);
		vec3 ea = vec3(abs(rp.x), rp.y, rp.z);
		float de = length(ea - EYE);
		float gl = 1.0 - smoothstep(0.01, 0.05, de);
		emit += lin(mix(eye_rim_col, eye_col, smoothstep(0.3, 0.8, gl))) * pow(gl, 1.6) * 0.75;
		emit += lin(eye_rim_col) * mo * mouth_open * 0.6;
		rough = 0.9;
		spec = 0.2;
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

# The face's lines, per pixel (the same as upper_lip(), lower_lip(), _eye_q(), nose_d()).
const FACE := """
float upper_lip(float ax) {
	if (ax < MW) { return GUM_Y + 0.008 + 0.009 * pow(abs(ax / MW), 2.0); }
	return mix(GUM_Y + 0.017, CORNER.y, pow(clamp((ax - MW) / (CORNER.x - MW), 0.0, 1.0), 0.8));
}
float lower_lip(float ax) { return LIP_Y + (CORNER.y - LIP_Y) * pow(max(min(ax / CORNER.x, 1.0), 0.0), 2.6); }
float eye_q(vec3 p) {
	float ax = abs(p.x);
	float dx = ax - EYEO.x;
	float dy = p.y - (EYEO.y + 0.3 * dx);
	float ry = 0.025 * (1.0 - 0.45 * smoothstep(0.0, 0.037, abs(dx)));
	return length(vec2(dx / 0.037, dy / ry));
}
float nose_d(vec3 p) {
	float ax = abs(p.x);
	float u = clamp((p.y - (NOSE_Y - 0.015)) / 0.028, 0.0, 1.0);
	float hw = 0.0125 * pow(u, 0.7);
	return max(ax - hw, max(p.y - (NOSE_Y + 0.013), (NOSE_Y - 0.015) - p.y));
}
// a frayed edge: how far (metres) the linen's torn edge wanders at p, fine threads and bigger bites
float fray_at(vec3 p) {
	float th = n3(p * vec3(1100.0, 1100.0, 1100.0));
	float bite = n3(p * 260.0 + vec3(3.1, 0.0, 7.7));
	return (bite - 0.5) * 0.0028 + pow(max(th, 0.0), 3.0) * 0.0022;
}
"""
