# The Bog Brute's head, neck and crown, and the one shader that paints all of him (bog_brute.gd is the body and the
# wings). Dec 9, the three more demons; Ted's picture tools/previews/concepts/dec9/sludge.png was used for its MASS
# and MOOD only (a hulking swamp creature, curled horns, swamp gas): everything here is our own. He is mud, peat and
# moss, wet and rounded, and deliberately NOT the Earth Elemental (no wood grain, no stag skull, no granite) nor the
# Magma Golem (no plates, no lava): a big, goofy lump of a swamp.
#   - the head: a low, lumpy dome of wet mud sunk between his shoulders, a heavy brow, two small swamp-light eyes
#     (yellow-green, a dark pupil each, one a little bigger: goofy) deep under it, a broad squashed nose, fat cheeks,
#     and THE UNDERBITE: a huge lower jaw jutting out past his upper lip, a row of stubby lower teeth standing in front
#     of it and two big upturned tusks up past his nose. The jaw is its own rigid piece on the head bone, hinged
#     (scripts/mouth_rig.gd drops it now and then standing about); inside he glows swamp-green as it opens. Mud
#     drips off his chin (the drips stretch and snap back in the shader). A moss tuft on his crown.
#   - the neck: short and thick, buried in the hump of his shoulders.
#   - the crown "horns_bog": curled ram horns, dark and ridged, caked in wet mud at the roots, bog-weed hanging off
#     the left one.
# One shader (SHADER) paints every part from rest position (CUSTOM0.xyz), part id (CUSTOM0.w), rest normal (CUSTOM1),
# COLOR (a flow axis or a colour) and UV2. Model space at rest (tall_kit.gd).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

# Colours as seen (the shader turns them linear once).
const PALETTE := {
	"mud": "#7f6646", "mud_dark": "#403223", "mud_light": "#b5a27f", "mud_wet": "#523f29",
	"moss": "#4d6a1b", "moss_light": "#9cbf38", "weed": "#8fd13a",
	"eye": "#d4ff4a", "eye_hot": "#fbffd8", "glow": "#8cff3a", "mouth": "#140b05",
	"tooth": "#dccf9c", "claw": "#2a1d14", "horn": "#3f3024", "horn_light": "#9a8466",
	"glass": "#2f7a3c", "boot": "#4a3221", "stone": "#7d7466", "frog": "#4f9a2c", "frog_belly": "#e0d688",
	"pad": "#3b7f2a", "pad_rim": "#8a3a2a",
}

# Part ids (CUSTOM0.w). COLOR.rgb is a flow axis (0.5 + 0.5 * axis: the way mud runs down him) on the mud, the colour
# itself on the junk; COLOR.a a tone (0.5 = as is) on the mud.
const P_MUD := 0.0         # the body's mud
const P_HEAD := 1.0        # the head's mud (UV2.x: how much is inside the mouth)
const P_MOSS := 2.0        # moss cushions
const P_EYE := 3.0
const P_TOOTH := 4.0       # UV2.x 0 at the root .. 1 the tip
const P_CLAW := 5.0        # UV2.x along to the tip
const P_HORN := 6.0        # UV2.x along from the root
const P_DRIP := 7.0        # hanging drips (UV2.x 0 the root .. 1 the tip, UV2.y its own phase): they stretch and snap
const P_VENT := 8.0        # a gas vent's throat (UV2.x 0 its lip .. 1 deep inside: glows)
const P_GLASS := 9.0       # the bottle (COLOR.rgb its glass, UV2.x how far into the mud)
const P_BOOT := 10.0       # the old boot (COLOR.rgb: leather or sole)
const P_REED := 11.0       # reeds and cattails (COLOR.rgb; UV2.x along the blade from its root: it sways)
const P_FROG := 12.0       # the frog (UV2.x 1 its eyes)
const P_PAD := 13.0        # lily pads (UV: polar, x the angle 0..1, y out from the middle)
const P_STONE := 14.0      # pebbles stuck in the mud
const P_WEED := 15.0       # bog-weed strands (UV2.x along)

# The head: a low dome, its middle and half sizes (sunk and forward: a hunched brute)
const HEAD_C := Vector3(0.0, 2.07, 0.052)
const HEAD_R := Vector3(0.122, 0.108, 0.118)
const EYE := Vector3(0.044, 0.006, 0.0)       # from HEAD_C (x, y): the left eye; z is found on the surface
const HINGE := Vector3(0.0, 2.04, -0.012)    # the jaw's hinge
# The whole head (skull, jaw, horns) is built at HEAD_C and then moved by this: low and forward, sunk between his
# shoulders (Ted: a hunched swamp ape, no neck to be seen from the front).
const HEAD_SHIFT := Vector3(0.0, -0.085, 0.1)
const JAW_OPEN := 0.24
const JAW_Z0 := -0.035
const JAW_Z1 := 0.222
# the lower jaw: [z, top (the lip's edge)], [z, bottom], [z, half width]
const JAW_TOP := [[-0.035, 2.03], [0.02, 2.012], [0.08, 2.0], [0.14, 2.003], [0.185, 2.02], [0.208, 2.036], [0.222, 2.038]]
const JAW_BOT := [[-0.035, 1.985], [0.02, 1.958], [0.08, 1.94], [0.14, 1.932], [0.19, 1.938], [0.215, 1.958], [0.222, 1.985]]
const JAW_W := [[-0.035, 0.094], [0.03, 0.106], [0.1, 0.108], [0.16, 0.1], [0.2, 0.085], [0.222, 0.062]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, mat: ShaderMaterial, with_mouth: bool) -> void:
	K.put(sk, "Bog_Head", head_mesh(), mat)
	K.put(sk, "Bog_Neck", neck_mesh(), mat)
	var jaw := K.hang(sk, "head", "BogJaw", jaw_mesh(), mat).get_child(0) as MeshInstance3D
	if with_mouth:
		MouthRig.hinge_jaw(sk, jaw, HINGE + HEAD_SHIFT, JAW_OPEN)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for i in 12:
		var th := PI * (0.5 + 0.5 * float(i) / 11.0)
		for j in 24:
			var ph := TAU * float(j) / 24.0
			var d := Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))
			out.append(to_bone * (head_point(d) + HEAD_SHIFT))
	_cache["hull"] = out
	return out


# ---------------- small tools (shared with bog_brute.gd) ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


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


# A flow axis as a vertex colour (and a tone in alpha).
static func axis_col(t: Vector3, tone := 0.5) -> Color:
	var n := t.normalized()
	return Color(0.5 + 0.5 * n.x, 0.5 + 0.5 * n.y, 0.5 + 0.5 * n.z, tone)


# A mesh with its rest normals in CUSTOM1 (the shader dries the crust on what faced up at rest).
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


# A finished head part moved by HEAD_SHIFT (its points and its rest positions in CUSTOM0).
static func shifted(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i] += HEAD_SHIFT
	arr[Mesh.ARRAY_VERTEX] = v
	var c0: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	for i in c0.size() / 4:
		c0[i * 4] += HEAD_SHIFT.x
		c0[i * 4 + 1] += HEAD_SHIFT.y
		c0[i * 4 + 2] += HEAD_SHIFT.z
	arr[Mesh.ARRAY_CUSTOM0] = c0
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
# from each ring's middle), each end closed with a fan. col(i, j) -> the vertex colour, uv2(i, j).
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


# A tapering round tube along pts (a tooth, a horn, a reed, a finger), radius r(t) at t 0..1; COLOR from col (a
# Color), UV2.x t along it (UV2.y `u2y`).
static func branch(b, pts: Array, n: int, sides: int, r: Callable, part: float, col := Color(0.5, 1.0, 0.5, 0.5), caps := true, u2y := 0.0) -> void:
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
	b.paint(col, part)
	loft(b, rings, func(_i: int, _j: int) -> Color: return col,
			func(i: int, _j: int) -> Vector2: return Vector2(float(i) / (cnt - 1), u2y), caps)


# A drip of mud hanging from `root` (sunk a little into what it hangs off) along `dir` (down, mostly): a neck thinning
# from the root, a fat bead at its end. len its length, r the bead's radius; phase its own clock (the shader stretches
# it slowly and lets it snap back).
static func drip(b, root: Vector3, dir: Vector3, len: float, r: float, phase: float, sides := 8) -> void:
	var d := dir.normalized()
	var pts := [root - d * r * 0.8, root + d * len * 0.35, root + d * len * 0.7, root + d * len]
	var path := K.spline(pts, 10)
	var cnt := path.size()
	var fr := K.frames(path, Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.RIGHT)
	var rings := []
	var ts := []
	for i in cnt:
		var t := float(i) / (cnt - 1)
		# a neck from the root, thinnest above the bead, the bead round at the end (closed off with a fan)
		var rr := r * (0.95 - 0.55 * smoothstep(0.0, 0.55, t)) + r * 0.85 * g(t - 0.86, 0.12)
		rr *= sqrt(maxf(1.0 - pow(maxf(t - 0.9, 0.0) / 0.1, 2.0), 0.0)) * 0.97 + 0.03 * (1.0 - t)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((path[i] as Vector3) + (fr[i][0] as Vector3) * cos(a) * rr + (fr[i][1] as Vector3) * sin(a) * rr)
		rings.append(ring)
		ts.append(t)
	b.group()
	b.paint(axis_col(Vector3.UP, 0.4), P_DRIP)
	loft(b, rings, func(_i: int, _j: int) -> Color: return axis_col(Vector3.UP, 0.4),
			func(i: int, _j: int) -> Vector2: return Vector2(ts[i], phase), true)


# ---------------- the head ----------------

# The plain dome's radius the way d points from HEAD_C (a low skull: flatter on top, fuller at the jowls).
static func _base_r(d: Vector3) -> float:
	var ry := HEAD_R.y * (0.86 if d.y > 0.0 else 1.0)
	var rz := HEAD_R.z * (1.0 if d.z > 0.0 else 0.94)
	return 1.0 / sqrt(pow(d.x / HEAD_R.x, 2.0) + pow(d.y / ry, 2.0) + pow(d.z / rz, 2.0))


# The features at a point q of the plain dome (from HEAD_C), outward along the ray (metres).
static func _feat(q: Vector3) -> float:
	var x := absf(q.x)
	var fr := smoothstep(0.0, 0.08, q.z)
	var f := 0.0
	# a heavy brow, one ridge across (a little dip in the middle), overhanging the eyes
	f += 0.026 * g(q.y - 0.03, 0.014) * smoothstep(0.03, 0.09, q.z) * g(x - 0.032, 0.05) - 0.006 * g(x, 0.012) * g(q.y - 0.03, 0.012) * fr
	# the sockets under it: deep and small
	var sd := Vector2((x - EYE.x) / 0.021, (q.y - EYE.y) / 0.014)
	f -= 0.022 * exp(-sd.length_squared()) * fr
	# a broad squashed nose, two big nostrils on its underside
	f += 0.036 * g(x, 0.027) * g(q.y + 0.022, 0.019) * fr
	f -= 0.012 * exp(-pow((x - 0.016) / 0.008, 2.0) - pow((q.y + 0.036) / 0.008, 2.0)) * fr
	# fat cheeks, pushed up by the jaw
	f += 0.018 * g(x - 0.074, 0.03) * g(q.y + 0.03, 0.03) * smoothstep(-0.03, 0.05, q.z)
	# the upper lip: a soft roll over the jaw (the lower jaw's lip stands out in front of it)
	f += 0.01 * g(q.y + 0.056, 0.012) * g(x, 0.065) * fr
	# under the lip it goes in: the lower jaw is there
	f -= 0.034 * smoothstep(-0.062, -0.08, q.y) * smoothstep(-0.04, 0.03, q.z)
	# a low crest on the crown, lumps all over (gobbets of mud)
	f += 0.008 * g(x, 0.03) * smoothstep(0.04, 0.09, q.y) * smoothstep(-0.08, 0.0, q.z)
	var p := HEAD_C + q
	var calm := 1.0 - exp(-sd.length_squared() * 0.4) * fr
	f += (0.011 * (vn(p * 13.0 + Vector3(3, 1, 2)) - 0.5) + 0.005 * (vn(p * 34.0) - 0.5)) * calm
	return f


static func head_point(d: Vector3) -> Vector3:
	var dn := d.normalized()
	var r := _base_r(dn)
	var q := dn * r
	return HEAD_C + dn * (r + _feat(q))


# Where the left eye sits: on the socket's floor, a little sunk.
static func eye_c() -> Vector3:
	if not _cache.has("eye_c"):
		var d := Vector3(EYE.x, EYE.y, 0.1).normalized()
		_cache["eye_c"] = head_point(d) - d * 0.004
	return _cache["eye_c"]


static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(["head"])
	var lat := 40
	var lon := 56
	var rows := []
	var u2s := []
	for i in lat + 1:
		var th := PI * float(i) / lat
		var row := []
		var ur := []
		for j in lon:
			var ph := TAU * float(j) / lon
			var d := Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))
			var p := head_point(d)
			row.append(p)
			var q := p - HEAD_C
			# the palate: what is under the upper lip and behind it (seen when the jaw drops)
			ur.append(Vector2(smoothstep(-0.064, -0.082, q.y) * smoothstep(-0.05, 0.0, q.z), 0.0))
		rows.append(row)
		u2s.append(ur)
	b.group()
	b.paint(axis_col(Vector3.UP, 0.5), P_HEAD)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - HEAD_C, true, [], u2s)
	# the eyes: small swamp-lights, the right a touch smaller than the left
	b.paint(Color.WHITE, P_EYE)
	for s: float in [-1.0, 1.0]:
		var c := eye_c()
		c.x *= s
		var er := 0.0118 if s > 0.0 else 0.0104
		b.group()
		b.blob(c, 8, 12, func(dd: Vector3) -> Vector3: return dd * Vector3(er, er * 0.92, er * 0.85))
	# a moss tuft on his crown, a little left of the middle
	_head_moss(b)
	# mud dripping off the brow over the left eye and off the nose's tip
	var nose := head_point(Vector3(0.0, -0.23, 1.0)) + Vector3(0, -0.006, -0.004)
	drip(b, nose + Vector3(0.01, 0, 0), Vector3(0.05, -1, 0.1), 0.022, 0.0052, 0.37, 7)
	_cache["head"] = shifted(finish(b.commit()))
	return _cache["head"]


static func _head_moss(b) -> void:
	var c := head_point(Vector3(0.18, 1.0, -0.25))
	var n := (c - HEAD_C).normalized()
	var t1 := n.cross(Vector3.FORWARD).normalized()
	var t2 := n.cross(t1).normalized()
	b.group()
	b.paint(Color(0.5, 0.5, 0.5, 0.55), P_MOSS)
	b.blob(c - n * 0.012, 7, 14, func(d: Vector3) -> Vector3:
		var ang := atan2(d.z, d.x)
		var edge := 0.75 + 0.25 * vn(Vector3(cos(ang) * 2.5 + 4.0, sin(ang) * 2.5, 1.0))
		var lump := 0.8 + 0.4 * vn(d * 3.0 + Vector3(9, 2, 1))
		var yy := d.y * (0.026 * lump if d.y > 0.0 else 0.012)
		return (t1 * d.x + t2 * d.z) * 0.06 * edge + n * yy)


# ---------------- the lower jaw (rigid on the head bone; hinged by MouthRig) ----------------

static func jaw_point(z: float, a: float) -> Vector3:
	var top := K.curve(JAW_TOP, z)
	var bot := K.curve(JAW_BOT, z)
	var w := K.curve(JAW_W, z)
	var c := cos(a)
	var s := sin(a)
	var e := 2.6 if s < 0.0 else 4.0
	var x := signf(c) * pow(absf(c), 2.0 / e) * w
	var cy := (top + bot) * 0.5
	var y := cy + signf(s) * pow(absf(s), 2.0 / e) * (top - bot) * 0.5
	# the floor of the mouth sunk between the lip's edges (all round the U, a trough the teeth stand in front of)
	var xn := absf(x) / maxf(w, 0.001)
	y -= 0.022 * smoothstep(0.3, 0.75, s) * smoothstep(-0.01, 0.04, z) * smoothstep(0.205, 0.18, z) * (1.0 - smoothstep(0.55, 0.85, xn))
	# a fat lower lip rolled out along the front and sides
	var p := Vector3(x, y, z)
	var lip := g(s - 0.62, 0.3) * smoothstep(0.08, 0.17, z) * (0.6 + 0.4 * smoothstep(0.0, 0.8, absf(c)))
	p += Vector3(signf(x) * 0.006, 0.002, 0.01) * lip
	# a soft double chin under, a cleft-less round front (a U)
	p.y -= 0.006 * g(z - 0.17, 0.03) * smoothstep(0.0, -0.6, s)
	# lumps
	p += Vector3(signf(x) * 0.3, -0.6, 0.2).normalized() * 0.006 * (vn(p * 22.0 + Vector3(7, 0, 0)) - 0.5) * smoothstep(0.3, -0.3, s)
	var tb := clampf((z - JAW_Z0) / 0.03, 0.0, 1.0)
	var tf := clampf((JAW_Z1 - z) / 0.028, 0.0, 1.0)
	var k := sqrt(maxf(1.0 - (1.0 - tb) * (1.0 - tb), 0.0)) * sqrt(maxf(1.0 - (1.0 - tf) * (1.0 - tf), 0.0))
	return Vector3(p.x * k, cy + (p.y - cy) * k, p.z)


static func jaw_mesh() -> ArrayMesh:
	if _cache.has("jaw"):
		return _cache["jaw"]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(axis_col(Vector3.UP, 0.5), P_HEAD)
	var zs := []
	for i in 37:
		var t := float(i) / 36.0
		zs.append(lerpf(JAW_Z0, JAW_Z1, 1.0 - pow(1.0 - t, 1.4)))
	var na := 44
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
	loft(b, rings, func(_i: int, _j: int) -> Color: return axis_col(Vector3.UP, 0.5),
			func(i: int, j: int) -> Vector2:
				var s := sin(ang[j])
				var z: float = zs[i]
				return Vector2(smoothstep(0.5, 0.85, s) * smoothstep(0.98, 0.75, absf(cos(ang[j]))) * smoothstep(-0.02, 0.02, z) * smoothstep(0.2, 0.17, z), 0.0))
	_jaw_teeth(b)
	# mud dripping off his chin and the jaw's corners
	var chin := jaw_point(0.205, -PI * 0.5)
	drip(b, chin + Vector3(0.012, 0.004, 0.0), Vector3(0.0, -1.0, 0.15), 0.05, 0.0085, 0.0)
	drip(b, chin + Vector3(-0.03, 0.006, -0.012), Vector3(-0.1, -1.0, 0.05), 0.032, 0.0065, 0.55)
	drip(b, jaw_point(0.09, -PI * 0.5 + 0.0) + Vector3(0.06, 0.006, 0.0), Vector3(0.15, -1.0, 0.0), 0.026, 0.0058, 0.21, 7)
	_cache["jaw"] = shifted(finish(b.commit_rigid()))
	return _cache["jaw"]


# Stubby lower teeth standing along the lip's front edge (in front of the upper lip: the underbite) and two big
# upturned tusks at the corners reaching up past his nose, the right one chipped short.
static func _jaw_teeth(b) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9137
	for k in 6:
		var u := (float(k) - 2.5) / 2.5          # -1 .. 1 across the front
		var z := lerpf(0.206, 0.19, absf(u))
		var x := u * 0.036
		var root := Vector3(x, K.curve(JAW_TOP, z) - 0.004, z - 0.004)
		var len := (0.013 + 0.004 * rng.randf()) * (1.0 - 0.25 * absf(u))
		var tip := root + Vector3(rng.randf_range(-0.002, 0.002), len, rng.randf_range(-0.001, 0.003))
		branch(b, [root, root.lerp(tip, 0.5), tip], 4, 7, func(t: float) -> float:
			return 0.0058 * (1.0 - 0.3 * t * t) * sqrt(maxf(1.0 - pow(t, 6.0), 0.06)), P_TOOTH, Color(1, 1, 1, rng.randf()))
	for s: float in [-1.0, 1.0]:
		var z := 0.172
		var root := Vector3(0.064 * s, K.curve(JAW_TOP, z) - 0.008, z)
		var len := 0.074 if s > 0.0 else 0.058
		var pts := [root, root + Vector3(0.006 * s, len * 0.45, 0.004), root + Vector3(0.016 * s, len * 0.85, -0.004),
				root + Vector3(0.022 * s, len, -0.012)]
		branch(b, pts, 10, 10, func(t: float) -> float:
			var r := 0.0115 * (1.0 - 0.72 * pow(t, 1.3))
			# (the right tusk's tip broken off flat)
			return r * (sqrt(maxf(1.0 - pow(t, 10.0), 0.05)) if s > 0.0 else 1.0), P_TOOTH, Color(1, 1, 1, 0.3 if s > 0.0 else 0.8), true)


# ---------------- the neck: short and thick, buried in his shoulders ----------------

static func neck_mesh() -> ArrayMesh:
	if _cache.has("neck"):
		return _cache["neck"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(axis_col(Vector3.UP, 0.5), P_MUD)
	var rings := []
	for i in 14:
		var y := lerpf(1.8, 2.0, float(i) / 13.0)
		var ring := []
		for j in 36:
			var a := TAU * j / 36.0
			var r := K.curve(M.NECK, minf(y, 2.04)) * (1.32 + 0.6 * smoothstep(2.0, 1.86, y))
			var zc := M.neck_zc(y) + 0.03 * smoothstep(1.88, 2.02, y) + HEAD_SHIFT.z * smoothstep(1.84, 1.98, y)
			var p := Vector3(cos(a) * r * 1.05, y, sin(a) * r + zc)
			p += Vector3(cos(a), 0.0, sin(a)) * 0.006 * (vn(p * 16.0 + Vector3(1, 5, 2)) - 0.5)
			ring.append(p)
		rings.append(ring)
	b.group()
	b.tube(rings, false)
	_cache["neck"] = finish(b.commit())
	return _cache["neck"]


# ---------------- the crown: curled ram horns ----------------

# Curled ram horns from the top of his head's sides: up and back, down behind the ears, then forward with the tips
# beside his cheeks, flaring out as they go. Dark ridged horn, wet mud caked thick at the roots, bog-weed hanging off
# the left one. Built for his head and fitted to whatever head the hull describes (scaled to its width, set on its
# top), as the other bodies' own horns are.
static func crown(hull_pts: PackedVector3Array, mat: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "BogHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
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


# The left horn's line (his left, +x): out of the top of his head, up and back, round behind and below the ear and
# forward past his cheek, the tip turning up and out: a ram's curl that opens OUTWARD (seen from the front it sweeps
# wide, which reads at 60%).
const HORN_PTS := [Vector3(0.072, 2.158, 0.004), Vector3(0.14, 2.226, -0.036), Vector3(0.22, 2.222, -0.096),
		Vector3(0.278, 2.17, -0.11), Vector3(0.302, 2.115, -0.065), Vector3(0.298, 2.1, 0.015), Vector3(0.31, 2.126, 0.072),
		Vector3(0.334, 2.16, 0.088)]


static func horn_point(side: float, t: float) -> Vector3:
	if not _cache.has("horn_path"):
		_cache["horn_path"] = K.spline(HORN_PTS, 120)
	var path: Array = _cache["horn_path"]
	var f := clampf(t, 0.0, 1.0) * (path.size() - 1)
	var i := mini(int(f), path.size() - 2)
	var p := (path[i] as Vector3).lerp(path[i + 1], f - i)
	return Vector3(p.x * side, p.y, p.z) + HEAD_SHIFT


static func horn_r(t: float) -> float:
	return lerpf(0.04, 0.0065, pow(t, 0.8))


static func crown_mesh() -> ArrayMesh:
	if _cache.has("crown"):
		return _cache["crown"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	for s: float in [-1.0, 1.0]:
		# the horn: a swept, slightly three-cornered section with growth ridges round it
		var n := 70
		var path := []
		for i in n + 1:
			path.append(horn_point(s, float(i) / n))
		var fr := K.frames(path, Vector3(s, 0, 0))
		var rings := []
		var sides := 14
		for i in n + 1:
			var t := float(i) / n
			var ridge := 1.0 + 0.07 * pow(absf(sin(t * 46.0)), 3.0) * (1.0 - t)
			var rr := horn_r(t) * ridge
			var ring := []
			for j in sides:
				var a := TAU * j / sides
				var tri := 1.0 + 0.12 * cos(3.0 * a + 0.5)
				ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) * 1.1 + (fr[i][1] as Vector3) * sin(a)) * rr * tri)
			rings.append(ring)
		# (a buried start inside the head, so the root grows out of it)
		var root_in: Vector3 = (path[0] as Vector3) + ((path[0] as Vector3) - (path[3] as Vector3)).normalized() * 0.025
		var r0 := []
		for p in rings[0]:
			r0.append(root_in + ((p as Vector3) - (path[0] as Vector3)) * 0.9)
		rings.insert(0, r0)
		b.group()
		b.paint(Color(0.5, 0.5, 0.5, 0.5), P_HORN)
		loft(b, rings, func(_i: int, _j: int) -> Color: return Color(0.5, 0.5, 0.5, 0.5),
				func(i: int, _j: int) -> Vector2: return Vector2(maxf(float(i - 1) / n, 0.0), 0.0))
		# a cake of wet mud round the root, dripping
		var rc := horn_point(s, 0.06)
		var tg := (horn_point(s, 0.1) - horn_point(s, 0.02)).normalized()
		var sd := tg.cross(Vector3.UP).normalized()
		var up := sd.cross(tg).normalized()
		b.group()
		b.paint(axis_col(Vector3.UP, 0.4), P_HEAD)
		b.blob(rc, 8, 14, func(d: Vector3) -> Vector3:
			var lump := 1.0 + 0.3 * (vn(d * 3.0 + rc * 40.0) - 0.5)
			return (tg * d.y * 0.05 + sd * d.x * 0.042 + up * d.z * 0.042) * lump)
		drip(b, rc + Vector3(0.012 * s, -0.03, 0.01), Vector3(0.1 * s, -1, 0.0), 0.03, 0.0062, 0.62 + 0.2 * s, 7)
	# bog-weed draped over the left horn's curl, hanging in strands
	for k in 4:
		var t0 := 0.34 + 0.05 * k
		var at := horn_point(1.0, t0) + Vector3(0, horn_r(t0) * 0.6, 0)
		var lenw := 0.07 + 0.03 * sin(k * 2.1)
		var sway := Vector3(0.012 * sin(k * 1.7), 0, 0.01 * cos(k * 2.3))
		var pts := [at, at + Vector3(0.012, -lenw * 0.3, 0) + sway * 0.3, at + Vector3(0.018, -lenw * 0.65, 0) + sway, at + Vector3(0.014, -lenw, 0) + sway * 1.4]
		branch(b, pts, 9, 5, func(t: float) -> float: return 0.0035 * (1.0 - 0.6 * t) + 0.0012, P_WEED, Color("#5a7a20"), true, float(k) * 0.23)
	_cache["crown"] = to_space(finish(b.commit_rigid()), to_bone)
	return _cache["crown"]


# ---------------- the material ----------------

static func material() -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	return K.material("bog_brute", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


# A material of one body's own, the same shader and values (the mouth's glow brightens on it alone).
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
	var code := SHADER.replace("$EYE", _v3(eye_c() + HEAD_SHIFT)).replace("$HEADC", _v3(HEAD_C + HEAD_SHIFT)) + NOISE + FRAG
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 mud_col; uniform vec3 mud_dark_col; uniform vec3 mud_light_col; uniform vec3 mud_wet_col;
uniform vec3 moss_col; uniform vec3 moss_light_col; uniform vec3 weed_col;
uniform vec3 eye_col; uniform vec3 eye_hot_col; uniform vec3 glow_col; uniform vec3 mouth_col;
uniform vec3 tooth_col; uniform vec3 claw_col; uniform vec3 horn_col; uniform vec3 horn_light_col;
uniform vec3 glass_col; uniform vec3 boot_col; uniform vec3 stone_col; uniform vec3 frog_col; uniform vec3 frog_belly_col;
uniform vec3 pad_col; uniform vec3 pad_rim_col;
uniform float mouth_open = 0.0;   // (0 shut .. 1 his jaw dropped its widest: scripts/mouth_rig.gd, on his own copy)
varying vec3 rp;
varying vec3 rn;
varying float part;
varying vec4 vc;
varying vec2 uv2v;

const vec3 EYE = $EYE;
const vec3 HEADC = $HEADC;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	rn = CUSTOM1.xyz;
	vc = COLOR;
	uv2v = UV2;
	if (part > 6.5 && part < 7.5) {
		// a drip: stretches slowly down (gravity: the model's down, after skinning) and its bead swells, then it lets
		// go and starts again
		float cyc = fract(TIME * 0.21 + UV2.y * 3.7);
		float grow = cyc * cyc * (3.0 - 2.0 * cyc);
		float t = UV2.x;
		VERTEX.y -= 0.022 * grow * t * t;
		VERTEX += NORMAL * 0.0035 * grow * smoothstep(0.65, 0.95, t);
	} else if (part > 10.5 && part < 11.5) {
		// reeds sway from their roots
		float t = UV2.x * UV2.x;
		float ph = rp.x * 23.0 + rp.z * 17.0;
		VERTEX.x += t * 0.012 * sin(TIME * 1.3 + ph);
		VERTEX.z += t * 0.009 * sin(TIME * 1.1 + ph * 1.3 + 1.0);
	} else if (part > 14.5) {
		// bog-weed strands swing a little
		float t = UV2.x * UV2.x;
		VERTEX.x += t * 0.006 * sin(TIME * 1.7 + UV2.y * 9.0);
		VERTEX.z += t * 0.005 * sin(TIME * 1.4 + UV2.y * 7.0);
	}
}
"""

# Integer-hash noise (never the sin hash), and cells (distance to the nearest and second-nearest jittered point).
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
vec3 cells(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				ivec3 c = i + ivec3(x, y, z);
				vec3 o = vec3(hi(c), hi(c + ivec3(17, 3, 5)), hi(c + ivec3(7, 31, 11)));
				vec3 r = vec3(float(x), float(y), float(z)) + o - f;
				float d = dot(r, r);
				if (d < d1) {
					d2 = d1;
					d1 = d;
					id = hi(c + ivec3(3, 9, 1));
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
	}
	return vec3(sqrt(d1), sqrt(d2), id);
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

// Mud at p (rest position), n (rest normal), T the way it runs down him there. wb: wetter (+) or drier (-) than the
// place says. Writes colour, height, roughness and how wet (the glossy coat).
void mud(vec3 p, vec3 n, vec3 T, float tone, float wb, out vec3 c, out float h, out float rough, out float wet) {
	// the mud's own colour: peat-dark and earth-brown in slow blotches, grit and fibres in it
	float lo = n3(p * 4.0) * 0.6 + n3(p * 11.0) * 0.4;
	c = mix(mud_dark_col, mud_col, smoothstep(0.1, 0.6, lo)) * tone;
	c = mix(c, mud_light_col * 0.85, smoothstep(0.62, 0.9, n3(p * 2.5 + vec3(7.0))) * 0.45);
	// a green bloom of algae on the lower, wetter mud, and darker peat in slow patches
	c = mix(c, mix(moss_col, mud_dark_col, 0.45), smoothstep(0.45, 0.8, n3(p * 3.2 + vec3(1.0, 5.0, 3.0))) * 0.6 * smoothstep(1.6, 0.7, p.y));
	c *= 1.0 - 0.3 * smoothstep(0.55, 0.85, n3(p * 1.7 + vec3(9.0, 2.0, 4.0)));
	// runs: streaks drawn out the way it flows (fine across, long along)
	float al = dot(p, T);
	vec3 acr = p - T * al;
	float streak = n3(acr * 70.0 + T * al * 5.0);
	float streak2 = n3(acr * 26.0 + T * al * 2.2 + vec3(4.0));
	// where it is wet (low down, facing down or out, in the runs) and where it has dried to a cracked crust (on top)
	float dry = smoothstep(0.5, 0.8, n.y * 1.0 + (n3(p * 5.0 + vec3(2.0, 7.0, 1.0)) - 0.5) * 0.6 + 0.08 * smoothstep(1.5, 2.05, p.y) - wb);
	dry *= smoothstep(0.18, 0.42, n3(p * 2.6 + vec3(4.0, 9.0, 1.0))) * smoothstep(1.4, 1.6, p.y);
	wet = clamp(0.2 - 0.45 * n.y + wb + 0.9 * (streak2 - 0.5) + 0.35 * smoothstep(1.0, 0.2, p.y), 0.0, 1.0) * (1.0 - dry);
	wet = smoothstep(0.3, 0.75, wet);
	c = mix(c, mud_wet_col * (0.85 + 0.4 * streak), wet * 0.4);
	c *= 0.86 + 0.24 * streak;
	h = 0.25 * streak2 + 0.12 * streak + 0.5 * n3(p * 38.0) + 0.22 * n3(p * 95.0);
	// the crust: pale dried cells, cracks between them, their edges curling up
	if (dry > 0.01) {
		vec3 cl = cells(p * 34.0 + (vec3(n3(p * 11.0), n3(p * 11.0 + vec3(3.1)), n3(p * 11.0 + vec3(7.3))) - 0.5) * 1.1);
		float edge = cl.y - cl.x;
		float aa = clamp(fwidth(p.x * 34.0) * 3.0, 0.0, 1.0);
		float crack = (1.0 - smoothstep(0.015, 0.06 + aa * 0.2, edge)) * (1.0 - aa * 0.6) * smoothstep(0.3, 0.7, dry) * smoothstep(0.32, 0.55, n3(p * 13.0 + vec3(5.0, 1.0, 2.0)));
		vec3 crust = mix(c, mud_light_col, 0.6) * (0.9 + 0.16 * cl.z) * (0.88 + 0.2 * n3(p * 90.0));
		crust = mix(crust, mud_dark_col * 0.7, crack);
		c = mix(c, crust, dry);
		h = mix(h, smoothstep(0.0, 0.3, edge) * 0.55 + 0.25 * smoothstep(0.1, 0.35, edge) + 0.2 * n3(p * 160.0) - crack * 0.4, dry);
	}
	// bubbles in the wet: glossy little domes that swell and pop, each on its own clock
	vec3 bc = cells(p * 46.0);
	float life = fract(TIME * 0.13 + bc.z * 11.0);
	float br = 0.3 * smoothstep(0.0, 0.85, life) * step(life, 0.97) * step(0.86, bc.z);
	float bub = (1.0 - smoothstep(br * 0.75, br, bc.x)) * step(0.01, br) * wet;
	h += bub * 0.9 * sqrt(max(1.0 - pow(abs(bc.x / max(br, 0.001)), 2.0), 0.0));
	// grit (pale specks) and peat fibres (dark threads)
	float grit = smoothstep(0.82, 0.86, n3(p * 260.0 + vec3(5.0)));
	c = mix(c, mud_light_col * 0.9, grit * 0.35 * (1.0 - wet));
	float fib = 1.0 - smoothstep(0.0, 0.04, abs(n3(acr * 140.0 + T * al * 30.0 + vec3(9.0)) - 0.5));
	c = mix(c, mud_dark_col * 0.5, fib * 0.3 * smoothstep(0.55, 0.75, n3(p * 8.0)));
	// duckweed: tiny bright leaves in drifts on the wettest, lowest mud
	vec3 dw = cells(p * 140.0);
	float drift = smoothstep(0.55, 0.75, n3(p * 7.0 + vec3(3.0, 1.0, 9.0))) * smoothstep(1.05, 0.55, p.y) * wet;
	float leaf = (1.0 - smoothstep(0.22, 0.3, dw.x)) * step(0.35, dw.z) * drift;
	c = mix(c, weed_col * (0.75 + 0.4 * dw.z), leaf);
	h += leaf * 0.3;
	// moss growing in patches on what faces up high on him (shoulders, hump, head, forearm tops), feathered into the mud
	float mz = smoothstep(0.45, 0.8, n.y) * smoothstep(1.45, 1.7, p.y);
	float mf = n3(p * 300.0);
	float moss = mz * smoothstep(0.5, 0.62, n3(p * 6.0 + vec3(3.0, 8.0, 5.0)) * 0.72 + n3(p * 45.0) * 0.28);
	c = mix(c, mix(moss_col, moss_light_col, n3(p * 30.0) * 0.6) * (0.55 + 0.6 * mf), moss);
	h = mix(h, mf * 0.8 + 0.3, moss);
	wet *= 1.0 - moss;
	bub *= 1.0 - moss;
	wet = max(wet, bub);
	rough = mix(mix(0.62, 0.9, dry), 0.28, wet);
	rough = mix(rough, 0.92, moss);
}

// (Dec 10, Ted: his chest and groin read as one dark mass.) The forms bog_brute.gd's _muscles() builds into his chest,
// belly and groin, painted to match: the mud there a lighter, drier earth-brown so the light can model it, palest on
// the fullest part of each form, cool dark shade in the grooves and the fold under each pectoral; the loincloth matted
// peat-and-reed, paler on the tops of its folds, dark between them, a darker roll of a belt.
void forms(vec3 p, vec3 n, inout vec3 c, inout float h, inout float rough, inout float wet) {
	float front = smoothstep(0.1, 0.5, n.z) * step(0.0, p.z) * smoothstep(0.92, 0.98, p.y) * smoothstep(1.92, 1.84, p.y);
	if (front <= 0.0) {
		return;
	}
	float px = abs(p.x);
	float zone = smoothstep(0.27, 0.19, px);
	// the masses: the pectorals, the upper abdominal blocks, the obliques
	float pec = exp(-pow(abs((px - 0.098) / 0.062), 2.0)) * smoothstep(1.86, 1.69, p.y) * smoothstep(1.592, 1.63, p.y);
	float rect = smoothstep(0.15, 0.115, px);
	float abs_ = rect * smoothstep(1.2, 1.32, p.y) * smoothstep(1.56, 1.5, p.y);
	float obl = exp(-pow(abs((p.y - 1.17) / 0.08), 2.0)) * smoothstep(0.13, 0.19, px) * smoothstep(0.27, 0.2, px);
	float mass = max(max(pec, abs_ * 0.8), obl * 0.7);
	// the grooves between them
	float under = exp(-pow(abs((px - 0.1) / 0.075), 2.0)) * exp(-pow(abs((p.y - 1.585) / 0.013), 2.0));
	float stern = exp(-pow(abs(p.x / 0.016), 2.0)) * smoothstep(1.57, 1.62, p.y) * smoothstep(1.86, 1.78, p.y);
	float linea = exp(-pow(abs(p.x / 0.014), 2.0)) * smoothstep(1.22, 1.32, p.y) * smoothstep(1.56, 1.5, p.y);
	float rows = 0.0;
	for (int k = 0; k < 2; k++) {
		float yl = (k == 0 ? 1.47 : 1.395) + 0.6 * px * px;
		rows = max(rows, exp(-pow(abs((p.y - yl) / 0.014), 2.0)) * smoothstep(0.006, 0.02, px) * rect);
	}
	float edge = exp(-pow(abs((px - 0.14) / 0.02), 2.0)) * smoothstep(1.12, 1.22, p.y) * smoothstep(1.56, 1.46, p.y);
	float groove = max(max(stern, linea), max(rows, edge));
	// the loincloth: its belt (a roll of darker, wetter mud) and the matted peat below in folds
	float belt = exp(-pow(abs((p.y - 1.07) / 0.013), 2.0)) * smoothstep(0.26, 0.18, px);
	float cloth = smoothstep(1.062, 1.045, p.y) * smoothstep(0.23, 0.16, px);
	float fold = 0.5 + 0.5 * sin(p.x * 70.0 + 0.8 * sin(p.x * 31.0));
	float hem = smoothstep(0.93, 0.97, p.y + 0.02 * (n3(vec3(p.x * 60.0, 0.0, 1.0)) - 0.5));
	// lighter, drier, warmer mud over the whole chest and belly (the dark peat blotches and the wet sheen held back)
	vec3 lifted = mix(c, mud_col * (0.95 + 0.2 * n3(p * 9.0)), 0.55) * 1.18;
	c = mix(c, lifted, zone * front);
	// the full part of each form palest (as if the mud on it had dried), the grooves dark and cool
	c = mix(c, mix(c, mud_light_col, 0.42), mass * front * smoothstep(0.15, 0.6, n.y + 0.3));
	c = mix(c, mix(c, mud_dark_col, 0.5) * 0.85, (groove * 0.4 + under * 0.6) * front);
	wet = mix(wet, wet * 0.35, zone * front * (1.0 - under));
	rough = mix(rough, 0.72, zone * front * (1.0 - under) * 0.7);
	h += (mass * 0.45 - groove * 0.7 - under * 0.8) * front;
	// the loincloth
	float lc = cloth * front * hem;
	if (lc > 0.001) {
		float fib = n3(vec3(p.x * 420.0, p.y * 40.0, p.z * 420.0));
		vec3 peat = mix(vec3(0.3, 0.23, 0.14), vec3(0.47, 0.39, 0.24), 0.35 + 0.4 * fold) * (0.85 + 0.25 * fib);
		peat = mix(peat, mix(moss_col, peat, 0.6), smoothstep(0.55, 0.8, n3(p * 30.0)) * 0.5);
		peat = mix(peat * 0.7, peat, smoothstep(0.0, 0.5, fold));
		c = mix(c, peat, lc);
		h = mix(h, fold * 0.8 + fib * 0.3, lc);
		rough = mix(rough, 0.85, lc);
		wet *= 1.0 - lc;
	}
	c = mix(c, mud_wet_col * 0.8, belt * front * 0.6);
	h += belt * front * 0.4;
}

void fragment() {
	vec3 c = vec3(0.5);
	float rough = 0.8;
	float spec = 0.35;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	float h = 0.0;
	float bk = 0.0;
	float coat = 0.0;
	vec3 T = normalize(vc.rgb * 2.0 - 1.0);
	float tone = 0.8 + 0.4 * vc.a;
	if (part < 1.5 || (part > 6.5 && part < 8.5)) {
		// mud: the body, the head, the drips and a vent's lip
		bool drip = part > 6.5 && part < 7.5;
		bool vent = part > 7.5;
		float wet;
		mud(rp, rn, T, tone, drip ? 0.8 : (vent ? -0.2 : (part > 0.5 ? 0.04 : 0.0)), c, h, rough, wet);
		if (part < 0.5) {
			forms(rp, rn, c, h, rough, wet);
		}
		bk = 0.0036;
		if (part > 0.5 && part < 1.5) {
			// the head: no crust over the face (the eyes and the lips stay wet), soot-dark round the eyes
			vec3 ea = vec3(abs(rp.x), rp.y, rp.z);
			float de = length((ea - EYE) * vec3(1.0, 1.3, 1.0));
			float sock = 1.0 - smoothstep(0.012, 0.03, de);
			c = mix(c, mud_dark_col * 0.35, sock * 0.9);
			emit += lin(eye_col) * pow(1.0 - smoothstep(0.009, 0.03, de), 2.0) * 0.35;
			// inside the mouth: dark, glowing swamp-green as it opens
			float mo = uv2v.x;
			c = mix(c, mouth_col, mo);
			emit += lin(glow_col) * mo * (0.08 + mouth_open * 0.9) * (0.8 + 0.2 * sin(TIME * 2.1));
			bk *= 1.0 - max(mo, sock);
			wet = max(wet, 0.55 * (1.0 - mo));
			rough = mix(rough, 0.25, 0.5 * (1.0 - mo));
		}
		if (drip) {
			wet = max(wet, 0.7);
			rough = min(rough, 0.3);
			c = mix(c, mud_wet_col, 0.2);
			bk *= 0.4;
		}
		if (vent) {
			// a vent's throat: mud at the lip, dark down the throat, swamp-light deep inside, breathing slowly
			float deep = uv2v.x;
			c = mix(c, mud_dark_col * 0.3, smoothstep(0.25, 0.7, deep));
			float br = 0.75 + 0.25 * sin(TIME * 1.6 + rp.x * 40.0);
			emit += lin(glow_col) * smoothstep(0.45, 1.0, deep) * 2.2 * br;
			c = mix(c, glow_col * 0.4, smoothstep(0.6, 1.0, deep));
			bk *= 1.0 - deep;
		}
		coat = wet * 0.4;
	} else if (part < 2.5) {
		// moss: soft and spongy, lighter tips, darker hollows, a few red sundew-ish dots
		float f = n3(rp * 260.0);
		c = mix(moss_col, moss_light_col, 0.2 + 0.6 * n3(rp * 40.0)) * (0.6 + 0.55 * f) * tone;
		float dot_ = smoothstep(0.86, 0.9, n3(rp * 420.0 + vec3(9.0)));
		c = mix(c, vec3(0.62, 0.16, 0.08), dot_ * 0.6);
		h = f * 0.7 + 0.3 * n3(rp * 900.0);
		bk = 0.0025;
		rough = 0.9;
		spec = 0.2;
		coat = 0.25 * smoothstep(0.5, 0.8, n3(rp * 30.0));
	} else if (part < 3.5) {
		// the eyes: swamp-lights, hot at the heart, a dark pupil looking out, a slow flicker
		float f = smoothstep(0.2, 0.95, dot(NORMAL, VIEW));
		c = mix(eye_col, eye_hot_col, f);
		float pupil = 1.0 - smoothstep(0.42, 0.55, length(vec2(rn.x * 1.1, rn.y + 0.05)) );
		pupil *= smoothstep(0.5, 0.8, rn.z);
		float fl = 0.88 + 0.12 * sin(TIME * 2.7) * sin(TIME * 1.3 + 1.0);
		emit = lin(c) * 2.6 * fl * (1.0 - pupil * 0.95);
		c = mix(c * 0.4, vec3(0.02), pupil);
		rough = 0.12;
		spec = 0.7;
	} else if (part < 4.5) {
		// teeth: old yellowed ivory, mud-stained toward the root, a little gloss
		c = tooth_col * (0.85 + 0.25 * n3(rp * 140.0)) * (0.85 + 0.3 * vc.a);
		c = mix(mud_col * 0.8, c, smoothstep(0.0, 0.45, uv2v.x));
		float ln_ = n3(vec3(rp.x * 300.0, rp.y * 30.0, rp.z * 300.0));
		c *= 0.9 + 0.15 * ln_;
		rough = 0.4;
		spec = 0.5;
		emit += lin(glow_col) * mouth_open * 0.03;
	} else if (part < 5.5) {
		// claws: dark horn, glossy, paler at the tip
		c = mix(claw_col, claw_col * 2.6, smoothstep(0.5, 1.0, uv2v.x)) * (0.85 + 0.3 * n3(rp * 200.0));
		rough = 0.3;
		spec = 0.6;
	} else if (part < 6.5) {
		// horns: ridged dark keratin, the ridges catching the light, paler and smoother toward the tip; wet mud
		// caked on at the root
		float t = uv2v.x;
		float ridge = pow(abs(sin(t * 46.0)), 3.0);
		c = mix(horn_col, horn_light_col, smoothstep(0.35, 1.0, t)) * (0.82 + 0.3 * n3(rp * 90.0));
		c = mix(c, c * 0.55, (1.0 - ridge) * (1.0 - t) * 0.5);
		c *= 0.9 + 0.2 * n3(vec3(rp.x * 400.0, rp.y * 60.0, rp.z * 400.0));
		h = ridge * (1.0 - t) + 0.3 * n3(rp * 200.0);
		bk = 0.0018;
		rough = mix(0.6, 0.35, t);
		float caked = smoothstep(0.2, 0.08, t + 0.06 * (n3(rp * 60.0) - 0.5));
		vec3 mc;
		float mh;
		float mr;
		float mw;
		mud(rp, rn, vec3(0.0, 1.0, 0.0), 0.9, 0.5, mc, mh, mr, mw);
		c = mix(c, mc, caked);
		rough = mix(rough, mr, caked);
		coat = caked * mw;
	} else if (part < 9.5) {
		// the bottle: dark green glass, a bright rim where it turns away, the sky in it; muddy where it goes in
		float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		c = vc.rgb * 0.35;
		emit += lin(vc.rgb) * 0.05;
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		c += vec3(0.5, 0.6, 0.55) * fr * 0.8 + vec3(0.9) * smoothstep(0.75, 0.95, rv.y) * 0.25;
		rough = 0.06;
		spec = 0.9;
		float sm = smoothstep(0.55, 0.25, uv2v.x + 0.08 * (n3(rp * 80.0) - 0.5));
		c = mix(c, mud_wet_col, sm * 0.9);
		rough = mix(rough, 0.2, sm);
	} else if (part < 10.5) {
		// the old boot: wet, cracked leather, a darker sole, mud in its creases
		c = vc.rgb * (0.75 + 0.35 * n3(rp * 30.0));
		float cr = 1.0 - smoothstep(0.0, 0.05, abs(n3(rp * vec3(40.0, 160.0, 40.0)) - 0.5));
		c = mix(c, mud_dark_col * 0.6, cr * 0.5);
		c = mix(c, mud_col, smoothstep(0.6, 0.8, n3(rp * 18.0)) * 0.6);
		h = n3(rp * 220.0) * 0.5 - cr * 0.5;
		bk = 0.0012;
		rough = 0.45;
		coat = 0.5;
	} else if (part < 11.5) {
		// reeds and cattails: their own colours, a paler line up each blade, the cattail's head velvety brown
		c = vc.rgb * (0.82 + 0.3 * n3(rp * vec3(60.0, 8.0, 60.0)));
		c = mix(c, c * 1.35, (1.0 - smoothstep(0.0, 0.18, abs(fract(UV.x * 2.0) - 0.5))) * 0.4);
		c = mix(c * 0.6, c, smoothstep(0.0, 0.25, uv2v.x));
		rough = 0.55;
		BACKLIGHT = lin(vc.rgb) * 0.3;
	} else if (part < 12.5) {
		// the frog: glossy green with dark blotches, a pale belly, gold eyes with a dark bar
		float bl = smoothstep(0.62, 0.68, n3(rp * 140.0 + vec3(2.0)));
		c = mix(frog_col, frog_col * 0.35, bl) * (0.85 + 0.3 * n3(rp * 300.0));
		c = mix(c, frog_belly_col, smoothstep(-0.2, -0.55, rn.y));
		if (uv2v.x > 0.5) {
			float bar = 1.0 - smoothstep(0.18, 0.3, abs(rn.y));
			c = mix(vec3(0.85, 0.62, 0.12), vec3(0.02), bar * smoothstep(0.3, 0.6, dot(rn, normalize(vec3(rp.x, 0.0, 1.0)))));
		}
		rough = 0.22;
		spec = 0.6;
		coat = 0.7;
	} else if (part < 13.5) {
		// lily pads: green, veins running out from the middle, a reddish rim, beads of water
		float ang = UV.x;
		float rad = UV.y;
		float vein = 1.0 - smoothstep(0.0, 0.08 + 0.05 * rad, abs(fract(ang * 22.0) - 0.5) * 2.0);
		c = pad_col * (0.8 + 0.3 * n3(rp * 60.0));
		c = mix(c, c * 1.35, vein * smoothstep(0.05, 0.3, rad) * 0.5);
		c = mix(c, pad_rim_col, smoothstep(0.88, 1.0, rad) * 0.7);
		float bead = 1.0 - smoothstep(0.1, 0.18, cells(rp * 90.0).x);
		bead *= step(0.7, cells(rp * 90.0).z);
		h = bead + vein * 0.2;
		bk = 0.001;
		rough = mix(0.35, 0.05, bead);
		coat = 0.6;
	} else if (part < 14.5) {
		// pebbles: grey-brown, speckled, a film of mud on their lower halves
		c = stone_col * (0.75 + 0.35 * n3(rp * 70.0)) * (0.8 + 0.4 * vc.a);
		c = mix(c, stone_col * 1.4, smoothstep(0.8, 0.85, n3(rp * 300.0)) * 0.5);
		c = mix(c, mud_wet_col, smoothstep(0.1, -0.4, rn.y) * 0.6);
		h = n3(rp * 160.0);
		bk = 0.0006;
		rough = 0.5;
		coat = 0.3;
	} else {
		// bog-weed strands: dark slick green, translucent
		c = vc.rgb * (0.8 + 0.4 * n3(rp * vec3(40.0, 200.0, 40.0)));
		rough = 0.25;
		coat = 0.6;
		BACKLIGHT = lin(vc.rgb) * 0.35;
	}
	if (bk > 0.0) {
		NORMAL = bump_n(NORMAL, VERTEX, h, bk);
	}
	ALBEDO = lin(c);
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = emit;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.12;
}
"""
