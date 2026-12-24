# Outdoor pieces finished in the second round (Dec 24): the horned skull of the evil fountains and the hellish lights, and what
# stands along a map's edges and ditches. The old files keep the kinds, sizes and solids and send the drawing here.
# No particles, no instance uniforms, no global random numbers.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const MODES := {"n_rock": 155}   # this file's own substances: modes 155 to 159 of fine_shaders.gd's SOLID (what they read is said there)
static var _mats := {}


static func material(bucket: String, moss := Color(0.3, 0.44, 0.2)) -> Material:
	if not MODES.has(bucket):
		return FK.material(bucket)
	var key := bucket + moss.to_html()
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = (FK.material("x_moist") as ShaderMaterial).shader   # (the kit's one shader: nothing new to warm up)
		m.set_shader_parameter("mode", MODES[bucket])
		m.set_shader_parameter("moss155", Vector3(moss.r, moss.g, moss.b))
		_mats[key] = m
	return _mats[key]


# ---------------------------------------------------------------- low edgings
# (Laid by ground_block.gd _build_edging, stone by stone; from here come what they are made of and their shading.)
const EDGES := {"curb": 156, "brick": 157, "rocks": 158}
static var _edges := {}
static var _edge_meshes := {}


static func edge_material(name: String) -> Material:   # (map_cache.gd asks for it by name)
	if not _edges.has(name):
		var m := ShaderMaterial.new()
		m.shader = (FK.material("x_moist") as ShaderMaterial).shader
		m.set_shader_parameter("mode", EDGES[name])
		_edges[name] = m
	return _edges[name]


# The same block, corner for corner, that also knows where in it each corner is (UV: x and y, UV2.x: z). `round_`: shaded as
# one round stone instead of facet by facet.
static func edge_mesh(mesh: Mesh, round_ := false) -> Mesh:
	var key := "%d|%s" % [mesh.get_instance_id(), round_]
	if _edge_meshes.has(key):
		return _edge_meshes[key][0]
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for p in v:
		uv.append(Vector2(p.x, p.y))
		uv2.append(Vector2(p.z, 0.0))
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	if round_:
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var sum := {}
		for i in v.size():
			var k := Vector3i((v[i] * 1000.0).round())
			sum[k] = (sum.get(k, Vector3.ZERO) as Vector3) + n[i]
		for i in v.size():
			n[i] = ((sum[Vector3i((v[i] * 1000.0).round())] as Vector3).normalized() + v[i].normalized()).normalized()
		a[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_edge_meshes[key] = [out, mesh]   # (the old one held on to, so its number stays its own)
	return out


const BONE := Color(0.88, 0.82, 0.68)
const STAIN := Color(0.5, 0.39, 0.25)     # what has settled in a hollow
const DARK := Color(0.055, 0.04, 0.035)
const HORN := Color(0.2, 0.16, 0.14)

# ---------------------------------------------------------------- shapes

# A smooth sheet of corners, rows x cols, at.call(i, j) -> [place, colour, uv]; every face is turned to look away from
# from.call(i) (a point inside it). Rows drawn together to a point are fine.
static func _sheet(k, st: SurfaceTool, rows: int, cols: int, at: Callable, from: Callable) -> void:
	k.grp(st)
	var g := []
	for i in rows + 1:
		var row := []
		for j in cols + 1:
			row.append(at.call(i, j))
		g.append(row)
	for i in rows:
		var c: Vector3 = ((from.call(i) as Vector3) + (from.call(i + 1) as Vector3)) * 0.5
		for j in cols:
			var a: Array = g[i][j]
			var b: Array = g[i + 1][j]
			var d: Array = g[i + 1][j + 1]
			var e: Array = g[i][j + 1]
			var out := ((a[0] as Vector3) + (d[0] as Vector3)) * 0.5 - c
			if not (a[0] as Vector3).is_equal_approx(b[0]) and not (b[0] as Vector3).is_equal_approx(d[0]):
				_face(st, a, b, d, out)
			if not (d[0] as Vector3).is_equal_approx(e[0]) and not (a[0] as Vector3).is_equal_approx(e[0]):
				_face(st, a, d, e, out)


static func _face(st: SurfaceTool, a: Array, b: Array, c: Array, out: Vector3) -> void:
	var o := [a, b, c]
	var n: Vector3 = ((b[0] as Vector3) - a[0]).cross((c[0] as Vector3) - a[0])
	if n.length_squared() < 1e-14:
		return
	if n.dot(out) > 0.0:
		o = [a, c, b]
	for q: Array in o:
		st.set_color(q[1])
		st.set_uv(q[2])
		st.add_vertex(q[0])


static func _wound(st: SurfaceTool, a: Array, b: Array, c: Array, flip: bool) -> void:
	if ((b[0] as Vector3) - a[0]).cross((c[0] as Vector3) - a[0]).length_squared() < 1e-14:
		return
	for q: Array in ([a, c, b] if flip else [a, b, c]):
		st.set_color(q[1])
		st.set_uv(q[2])
		st.add_vertex(q[0])


# A round path through these points, each stretch cut in n.
static func curve(pts: Array, n := 4) -> Array:
	var out := []
	for i in pts.size() - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(i + 2, pts.size() - 1)]
		for j in n:
			out.append(p1.cubic_interpolate(p2, p0, p3, float(j) / n))
	out.append(pts[-1])
	return out


# A bar along pts, rx.call(f) across `side` and ry.call(f) the other way at f 0..1 along it; col a Color or col.call(f, a);
# uv.call(f, a) (a 0..1 round). A radius of 0 closes it to a point; an end that is not a point is closed flat.
static func _limb(k, st: SurfaceTool, pts: Array, rx: Callable, ry: Callable, n: int, col, uv: Callable, side := Vector3.RIGHT) -> void:
	var m := pts.size()
	var along := [0.0]
	for i in range(1, m):
		along.append(float(along[i - 1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
	var frames := []
	var sd := side
	for i in m:
		var t := ((pts[mini(i + 1, m - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		sd = sd - t * sd.dot(t)
		if sd.length() < 0.01:
			sd = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT)
		sd = sd.normalized()
		frames.append([sd, t.cross(sd)])
	var at := func(i: int, j: int) -> Array:
		var f: float = float(along[i]) / float(along[m - 1])
		var a := TAU * (j % n) / n
		var fr: Array = frames[i]
		return [(pts[i] as Vector3) + (fr[0] as Vector3) * cos(a) * float(rx.call(f)) + (fr[1] as Vector3) * sin(a) * float(ry.call(f)),
				col.call(f, float(j) / n) if col is Callable else col, uv.call(f, float(j) / n)]
	_sheet(k, st, m - 1, n, at, func(i: int) -> Vector3: return pts[i])
	for e: int in [0, m - 1]:
		var f := 0.0 if e == 0 else 1.0
		if float(rx.call(f)) < 0.0005:
			continue
		var t: Vector3 = (pts[0] as Vector3) - pts[1] if e == 0 else (pts[m - 1] as Vector3) - pts[m - 2]
		k.grp(st)
		var mid := [pts[e], col.call(f, 0.0) if col is Callable else col, uv.call(f, 0.0)]
		for j in n:
			_face(st, mid, at.call(e, j), at.call(e, j + 1), t)


# ---------------------------------------------------------------- the horned skull (number 162)

# The fountains' and lights' horned skull (fountains.gd _skull: its place, size, eyes and mouth are as they were): a braincase
# with an occiput, temples and a crest, sockets that go in, a jaw hung from its hinges, horns grown out of bony collars.
# The sutures, cracks, pores and the horns' growth rings are drawn by fountains.gd's bone (mode 7), which reads the UVs:
#   9 to 19  the braincase: 14 + how far (radians) this point lies from its crown (CROWN), x to the side, y to the front
#   40 up    a horn: 40 + round it, foot to tip
const CROWN := Vector3(0.0, 0.75, -0.6614)
const BROW := Vector3(0.0, 0.6614, 0.75)

const HEAD := Vector3(0.0, 0.0, -0.01)    # every corner of the head is a distance from here
const HULLS := [   # the big shapes it is grown from: middle, half sizes
	[Vector3(0.0, 0.066, -0.085), Vector3(0.196, 0.18, 0.196)],
	[Vector3(0.0, 0.07, 0.025), Vector3(0.162, 0.162, 0.135)],
	[Vector3(0.0, -0.05, -0.05), Vector3(0.128, 0.072, 0.14)],
	[Vector3(0.0, -0.07, 0.07), Vector3(0.098, 0.082, 0.142)],
]
# what is raised on it (or, under 0, sunk): direction, how much, how wide across and up (radians)
const BUMPS := [
	[Vector3(0.0, 0.02, -1.0), 0.026, 0.46, 0.3],       # the occiput
	[Vector3(0.0, -0.2, -1.0), 0.02, 0.13, 0.085],      # its knob
	[Vector3(0.36, -0.2, -1.0), 0.015, 0.3, 0.07],     # the line the neck pulled on
	[Vector3(0.0, 1.0, -0.25), 0.009, 0.075, 0.8],       # the crest along the crown
	[Vector3(0.8, 0.62, -0.42), 0.01, 0.42, 0.36],      # the parietal boss
	[Vector3(0.86, -0.36, -0.28), 0.034, 0.17, 0.24],   # the knuckle behind the ear
	[Vector3(0.74, -0.16, 0.6), 0.046, 0.26, 0.17],     # the cheekbone
	[Vector3(0.96, -0.12, 0.2), 0.022, 0.34, 0.1],      # its bar, back to the ear
	[Vector3(0.36, 0.45, 1.0), 0.024, 0.34, 0.13],      # the brow
	[Vector3(0.0, 0.4, 1.0), 0.008, 0.14, 0.14],
	[Vector3(0.0, -0.02, 1.0), 0.012, 0.1, 0.25],       # the bridge of the nose
	[Vector3(0.86, 0.22, 0.5), -0.02, 0.24, 0.26],      # the temple
	[Vector3(0.5, -0.45, 0.86), -0.014, 0.15, 0.15],    # under the cheek
	[Vector3(0.0, -1.0, -0.42), -0.045, 0.22, 0.22],    # where the neck went in
]
static var _heads := {}


# How far out the bone lies in direction d, and how sunk that place is (0..1, for the stains).
static func _head_at(d: Vector3) -> Vector2:
	var sum := 0.0
	for h: Array in HULLS:
		var r: Vector3 = h[1]
		var o: Vector3 = (HEAD - h[0]) / r
		var v := d / r
		var a := v.length_squared()
		var b := o.dot(v)
		var c := o.length_squared() - 1.0
		var q := b * b - a * c
		if q > 0.0:
			sum += exp((-b + sqrt(q)) / a * 62.0)
	var out := log(maxf(sum, 1.0)) / 62.0
	var ax := absf(d.x)
	var sunk := 0.0
	for e: Array in BUMPS:
		var p: Vector3 = (e[0] as Vector3).normalized()
		if d.dot(p) < 0.2 and d.dot(Vector3(-p.x, p.y, p.z)) < 0.2:
			continue
		var side := Vector3(p.z, 0.0, -p.x)
		side = side.normalized() if side.length() > 0.05 else Vector3.RIGHT
		var up := p.cross(side)
		var m := Vector3(ax, d.y, d.z)
		var f := exp(-pow(m.dot(side) / float(e[2]), 2.0) - pow(m.dot(up) / float(e[3]), 2.0))
		out += float(e[1]) * f
		if float(e[1]) < -0.01:
			sunk = maxf(sunk, f * 0.75)
	return Vector2(out, sunk)


# The braincase and upper face, sampled once per fineness: [rows, cols, [place, sunk, uv]...]
static func _head(rows: int, cols: int) -> Array:
	var key := rows * 100 + cols
	if _heads.has(key):
		return _heads[key]
	var g := []
	for i in rows + 1:
		var th := PI * i / rows
		var row := []
		for j in cols + 1:
			var a := TAU * (j % cols) / cols
			var ph := a + 0.32 * sin(a)          # (closer together round the face: a is PI there)
			var d := Vector3(-sin(ph) * sin(th), cos(th), -cos(ph) * sin(th))
			var h := _head_at(d)
			var p := HEAD + d * h.x
			# the sockets and the nose are pushed in here; their own rims and floors are drawn over them
			if d.z > 0.1:
				var e := Vector2((absf(p.x) - 0.079) / 0.062, (p.y - 0.012 - (absf(p.x) - 0.079) * 0.12) / 0.05).length()
				var m := 1.0 - smoothstep(0.86, 1.06, e)
				if m > 0.0:
					p = p.lerp(HEAD + d * 0.085, m)
					h.y = maxf(h.y, m)
			var ang := acos(clampf(d.dot(CROWN), -1.0, 1.0))
			var off := d - CROWN * d.dot(CROWN)
			var uv := Vector2(14.0, 14.0)
			if off.length() > 0.0001:
				off = off.normalized()
				uv += Vector2(off.x, off.dot(BROW)) * minf(ang, 2.6)
			h.y = maxf(h.y, 0.55 * smoothstep(-0.12, -0.75, d.y) * smoothstep(0.35, -0.1, d.z))   # (brown underneath, where the neck was)
			row.append([p, h.y, uv])
		g.append(row)
	_heads[key] = g
	return g


static func horned_skull(k, xf: Transform3D, eye: Color, sc := 1.0, cut := -1) -> Vector3:
	var st: SurfaceTool = k.st("bone")
	var x := xf * Transform3D(Basis.from_scale(Vector3.ONE * sc), Vector3.ZERO)
	var fine := cut if cut >= 0 else (3 if sc > 0.9 else (2 if sc > 0.46 else 1))   # (0: a hand's breadth across, high on a lamp post)
	var rows: int = [10, 18, 24, 32][fine]
	var cols: int = [16, 26, 34, 46][fine]
	var g := _head(rows, cols)
	var mid := x * HEAD
	_sheet(k, st, rows, cols, func(i: int, j: int) -> Array:
		var e: Array = g[i][j]
		var c := BONE.lerp(STAIN, float(e[1]) * 0.9)
		return [x * (e[0] as Vector3), c, e[2]], func(_i: int) -> Vector3: return mid)
	var plain := func(_f: float, _a: float) -> Vector2: return Vector2.ZERO
	var gl: SurfaceTool = k.st("glow")
	for sx: float in [-1.0, 1.0]:
		var X := x * Transform3D(Basis.from_scale(Vector3(sx, 1.0, 1.0)), Vector3.ZERO)
		# the socket: a rim of bone, its upper edge heavy and drawn down toward the nose, then a funnel going back into the dark
		var rn: int = [8, 12, 16, 22][fine]
		var ring := func(a: float, s: float) -> Vector3:
			var u := cos(a) * 0.06 * s
			var v := sin(a) * 0.047 * s
			var px := 0.079 + u
			var py := 0.012 + v + u * 0.2 * (1.0 if v > 0.0 else 0.35)
			var h := _head_at((Vector3(px, py, 0.17) - HEAD).normalized()).x
			var p := HEAD + (Vector3(px, py, 0.17) - HEAD).normalized() * h
			return p
		var pts := []
		for j in rn + 1:
			pts.append(X * (ring.call(TAU * (j % rn) / rn, 1.0) as Vector3))
		var hollow := X * Vector3(0.07, 0.008, 0.085)
		var fwd := (x.basis * Vector3(0.28 * sx, 0.0, 1.0)).normalized()
		k.grp(st)
		var sect := []   # rings of the rim, from outside it over the top and in: [out along the ring's own radius, forward]
		for e: Vector2 in [Vector2(0.016, -0.012), Vector2(0.012, 0.004), Vector2(0.001, 0.0095), Vector2(-0.0085, 0.004), Vector2(-0.012, -0.012)]:
			sect.append(e)
		_sheet(k, st, sect.size(), rn, func(i: int, j: int) -> Array:
			var jj := j % rn
			var a := TAU * jj / rn
			var c: Vector3 = pts[jj]
			if i == sect.size():
				return [hollow, DARK, Vector2.ZERO]
			var rad := (x.basis * Vector3(cos(a) * sx, sin(a) * 0.9, 0.0)).normalized()
			var hv := 1.0 + 0.75 * maxf(sin(a), 0.0)     # (the brow side is the heavy one)
			var e: Vector2 = sect[i]
			return [c + rad * e.x * sc * hv + fwd * e.y * sc * hv, [BONE.lerp(STAIN, 0.25), BONE, BONE.lightened(0.04), BONE.lerp(STAIN, 0.45), Color(0.2, 0.14, 0.1)][i], Vector2.ZERO],
			func(i: int) -> Vector3: return hollow - fwd * 0.2 * sc if i < 4 else hollow + fwd * 5.0 * sc)
		k.grp(gl)
		_ball(k, gl, X, Vector3(0.074, 0.01, 0.133), Vector3(0.03, 0.026, 0.026), eye, [4, 5, 6, 8][fine], [6, 8, 10, 14][fine])
		# the nose: two slanting hollows either side of a splinter of bone
		_ball(k, st, X * Transform3D(Basis(Vector3.BACK, -0.3), Vector3(0.0165, -0.052, 0.2)), Vector3.ZERO, Vector3(0.0125, 0.027, 0.02), DARK, 5, 8)
		# horns: out, up, back and curling forward at the tip, grown out of a rough collar that lies on the bone
		var hp := []
		for p: Vector3 in [Vector3(0.135, 0.105, -0.02), Vector3(0.28, 0.19, -0.06), Vector3(0.4, 0.31, -0.09), Vector3(0.46, 0.47, -0.06),
				Vector3(0.45, 0.62, 0.02), Vector3(0.39, 0.72, 0.11), Vector3(0.32, 0.76, 0.18)]:
			hp.append(X * p)
		horn(k, st, hp, 0.076 * sc, [2, 3, 4, 5][fine], [6, 9, 12, 16][fine])
		var c0 := Vector3(0.158, 0.118, -0.026)
		var dir := Vector3(0.145, 0.085, -0.035).normalized()
		var s1 := dir.cross(Vector3.BACK).normalized()
		var s2 := dir.cross(s1)
		var cn: int = [8, 12, 16, 24][fine]
		_sheet(k, st, 4, cn, func(i: int, j: int) -> Array:
			var a := TAU * (j % cn) / cn
			var knob := 1.0 + 0.06 * sin(a * 5.0 + 0.7) + 0.045 * sin(a * 8.0 + 2.0)
			var e: Vector2 = [Vector2(0.118, -0.006), Vector2(0.104, 0.007), Vector2(0.094, 0.018), Vector2(0.083, 0.02), Vector2(0.066, 0.004)][i]
			var p := c0 + (s1 * cos(a) + s2 * sin(a)) * e.x * (knob if i > 0 and i < 4 else 1.0)
			var o := (p - HEAD).normalized()
			p = HEAD + o * (_head_at(o).x + e.y)   # (it follows the skull, however that curves away)
			return [X * p, [BONE, BONE.lerp(STAIN, 0.15), BONE.lerp(STAIN, 0.35), STAIN, STAIN.darkened(0.5)][i], Vector2.ZERO],
			func(_i: int) -> Vector3: return X * (HEAD * 0.5 + c0 * 0.35))
	# the jaw, hung open: from the hinge down its upright, round the angle and forward to the chin, all one bone
	var half := [Vector3(0.142, -0.035, -0.012), Vector3(0.136, -0.12, -0.02), Vector3(0.127, -0.205, -0.004), Vector3(0.11, -0.262, 0.05), Vector3(0.076, -0.288, 0.125), Vector3(0.03, -0.298, 0.168)]
	var jaw := []
	for p: Vector3 in half:
		jaw.append(p)
	for i in half.size():
		var p: Vector3 = half[half.size() - 1 - i]
		jaw.append(Vector3(-p.x, p.y, p.z))
	jaw = curve(jaw, [1, 1, 2, 3][fine])
	for i in jaw.size():
		jaw[i] = x * (jaw[i] as Vector3)
	# (across the bone it is thin, up and down it is deep: `side` starts sideways and stays so round the bend)
	_limb(k, st, jaw, func(f: float) -> float:
			var e := absf(f - 0.5) * 2.0
			return sc * lerpf(0.02, 0.014, e), func(f: float) -> float:
			var e := absf(f - 0.5) * 2.0
			return sc * (0.037 + 0.01 * exp(-pow((e - 0.62) / 0.16, 2.0)) - 0.012 * smoothstep(0.75, 1.0, e)),
			[5, 7, 8, 12][fine], func(f: float, a: float) -> Color: return BONE.lerp(STAIN, 0.28 + 0.3 * (0.5 + 0.5 * sin(a * TAU)) * absf(f - 0.5)), plain, x.basis.x.normalized())
	# teeth in their row, roots swelling out of the bone: small cutters in front, a long fang each side, blunt ones behind
	var tn: int = [3, 5, 6, 8][fine]
	for i in 10:
		var t := (i - 4.5) / 4.5
		var a := t * 1.32
		var fang := i == 2 or i == 7
		var tx := sin(a) * 0.088
		var tz := 0.062 + cos(a) * 0.137
		var ln := 0.1 if fang else (0.05 if absf(t) < 0.4 else 0.04)
		var tr := 0.0165 if fang else 0.0135
		var o := Vector3(sin(a), 0.0, cos(a))
		_tooth(k, st, x, Vector3(tx, -0.118, tz), Vector3(tx, -0.118 - ln - 0.03, tz) + o * (0.006 if fang else 0.002), o * (0.012 if fang else 0.0), tr, tn, fang, sc)
	for i in 8:
		var t := (i - 3.5) / 3.5
		var a := t * 1.15
		var tusk := i == 1 or i == 6
		var tx := sin(a) * 0.092
		var tz := 0.052 + cos(a) * 0.108
		var up := 0.075 if tusk else 0.042
		var o := Vector3(sin(a), 0.0, cos(a))
		var y0 := -0.275 + 0.03 * (1.0 - cos(a))
		_tooth(k, st, x, Vector3(tx, y0, tz), Vector3(tx, y0 + up + 0.01, tz), o * 0.004, 0.014 if tusk else 0.0115, tn, tusk, sc)
	return x * Vector3(0, -0.2, 0.17)


# A horn along pts, r thick at its foot, each stretch cut in `n`, its rings of growth drawn by fountains.gd's bone (mode 7).
static func horn(k, st: SurfaceTool, pts: Array, r: float, n := 4, sides := 12, col := HORN) -> void:
	var thick := func(f: float) -> float: return r * pow(1.0 - f, 0.62) * (1.0 - 0.12 * f) if f < 0.999 else 0.0
	_limb(k, st, curve(pts, n), thick, thick, sides, func(f: float, _a: float) -> Color: return col.lerp(Color(0.44, 0.36, 0.28), smoothstep(0.7, 1.0, f) * 0.7),
			func(f: float, a: float) -> Vector2: return Vector2(40.0 + a, f))


static func _ball(k, st: SurfaceTool, x: Transform3D, c: Vector3, r: Vector3, col: Color, lat: int, lon: int) -> void:
	var mid := x * c
	_sheet(k, st, lat, lon, func(i: int, j: int) -> Array:
		var th := PI * i / lat
		var a := TAU * (j % lon) / lon
		return [x * (c + Vector3(cos(a) * sin(th) * r.x, cos(th) * r.y, sin(a) * sin(th) * r.z)), col, Vector2.ZERO], func(_i: int) -> Vector3: return mid)


# One tooth from its root to its tip, bowed by `bow`, r thick; a fang ends in a point, the others in a worn edge.
static func _tooth(k, st: SurfaceTool, x: Transform3D, root: Vector3, tip: Vector3, bow: Vector3, r: float, n: int, fang: bool, sc: float) -> void:
	var pts := []
	for i in 5:
		var f := i / 4.0
		pts.append(x * (root.lerp(tip, f) + bow * sin(f * PI)))
	var wide := func(f: float) -> float:
		var e: float = [1.0, 1.18, 0.92, 0.55, 0.0][int(roundf(f * 4.0))] if fang else [1.0, 1.15, 1.08, 0.8, 0.0][int(roundf(f * 4.0))]
		return r * e * sc
	_limb(k, st, pts, wide, func(f: float) -> float: return float(wide.call(f)) * 0.82, n,
			func(f: float, _a: float) -> Color: return Color(0.72, 0.56, 0.34).lerp(Color(0.95, 0.9, 0.78), smoothstep(0.15, 0.6, f)), func(_f: float, _a: float) -> Vector2: return Vector2.ZERO)


# ---------------------------------------------------------------- a bank of split rock (number 159: bone_bridge.gd's lava moat)

static var _group := 900000
static func _grp(st: SurfaceTool) -> void:   # what comes next is its own piece: a crisp edge against whatever went before
	_group += 1
	st.set_smooth_group(_group)


# A number 0..1 for a place, the same wherever it is asked.
static func _at_rand(p: Vector2, s: int) -> float:
	var h := hash(Vector3i(roundi(p.x * 400.0), roundi(p.y * 400.0), s))
	return float(h & 0xffff) / 65535.0


static func _cut(poly: Array, n: Vector2, d: float) -> Array:   # what of it lies at n.p <= d
	var out := []
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		var da := n.dot(a) - d
		var db := n.dot(b) - d
		if da <= 0.0:
			out.append(a)
		if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out


# Stones fitted together over a sheet, a gap of rock dust between them. `sites` [place on the sheet (metres), number]: each grows
# to halfway to its neighbors. bounds [[normal, d, cut]]: the sheet ends at normal.p = d; a cut end is flat, for the next section to
# stand against (what is drawn there goes to `ends`, [a, b] places on the sheet). on.call(p) -> [place, way out, metres in from the
# sheet's open edges]. col.call(p, number) -> Color (alpha: brimstone). o: "gap" how deep, "rise" how far a stone may stand out,
# "gray" (the crust's kind: n_rock's UV2.x), "round" smooth stones, "tilt" how much they may lean, "swell".call(p) times "rise" there.
static func stones(st: SurfaceTool, sites: Array, reach: float, bounds: Array, on: Callable, col: Callable, ends: Array, o := {}) -> void:
	var gap: float = o.get("gap", 0.045)
	var rise: float = o.get("rise", 0.03)
	var soft: bool = o.get("round", false)
	# (which way round the stones' corners run once they lie on the sheet: asked of each face apart, a steep one came out inside out)
	var mid0: Vector2 = o.get("mid", sites[sites.size() / 2][0])
	var e0: Array = on.call(mid0)
	var flip: bool = ((on.call(mid0 + Vector2(0.02, 0.0)) as Array)[0] - (e0[0] as Vector3)).cross((on.call(mid0 + Vector2(0.0, 0.02)) as Array)[0] - (e0[0] as Vector3)).dot(e0[1]) > 0.0
	for s: Array in sites:
		if s.size() > 2:      # (a stand-in for one that is drawn elsewhere: a sheet that runs round and meets itself)
			continue
		var c: Vector2 = s[0]
		var id: int = s[1]
		var poly := [c + Vector2(-reach, -reach), c + Vector2(reach, -reach), c + Vector2(reach, reach), c + Vector2(-reach, reach)]
		for t: Array in sites:
			var q: Vector2 = t[0]
			var to := q - c
			var l := to.length()
			if l > 0.001 and l < reach * 2.0:
				poly = _cut(poly, to / l, ((c + q) * 0.5).dot(to / l))
				if poly.size() < 3:
					break
		for b: Array in bounds:
			var n: Vector2 = b[0]
			if poly.size() >= 3:
				poly = _cut(poly, n, b[1])
		if poly.size() < 3:
			continue
		# long sides broken once, out of line (both stones beside it break it alike)
		var ring := []
		for i in poly.size():
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[(i + 1) % poly.size()]
			var l := a.distance_to(b)
			if l < 0.0005:
				continue
			ring.append(a)
			if l > 0.2:
				var m := (a + b) * 0.5
				var edge := false
				for e: Array in bounds:
					if absf((e[0] as Vector2).dot(m) - float(e[1])) < 0.002:
						edge = true
				ring.append(m if edge else m + (b - a).orthogonal().normalized() * sin(m.x * 37.1 + m.y * 51.7) * 0.06 * l * (1.0 if (a.x < b.x or (a.x == b.x and a.y < b.y)) else -1.0))
		if ring.size() < 3 or (o.has("on") and ring.all(func(p: Vector2) -> bool: return not o["on"].call(p))):
			continue
		var tilt := Vector2(_at_rand(Vector2(id, 1), 5) - 0.5, _at_rand(Vector2(id, 2), 5) - 0.5) * 0.2
		rise = float(o.get("rise", 0.03)) * (float(o["swell"].call(c)) if o.has("swell") else 1.0)
		tilt *= float(o.get("tilt", rise / 0.03))
		var hc := (_at_rand(Vector2(id, 3), 5) - 0.4) * rise * 1.2
		var up := func(p: Vector2) -> float:
			var h: float = hc + tilt.dot(p - c)
			h += (_at_rand(Vector2(id * 7.0 + roundf((p - c).angle() * 1.6), roundf((p - c).length() * 6.0)), 9) - 0.5) * rise * 0.55
			return clampf(h, -rise * 0.5, rise)
		var place := func(p: Vector2, h: float) -> Vector3:
			var e: Array = on.call(p)
			return (e[0] as Vector3) + (e[1] as Vector3) * h * clampf(float(e[2]) / 0.12, 0.0, 1.0)
		var rows := []
		var cut := {}      # a cut end's bit -> [the corners on it added up, how many]
		var shut := []     # which of the ring's corners lie on a cut end
		for p: Vector2 in ring:
			var on_cut := 0      # (a bit for each)
			for bi in bounds.size():
				var b: Array = bounds[bi]
				if b[2] and absf((b[0] as Vector2).dot(p) - float(b[1])) < 0.002:
					on_cut |= 1 << bi
					var was: Array = cut.get(1 << bi, [Vector2.ZERO, 0])
					cut[1 << bi] = [(was[0] as Vector2) + p, int(was[1]) + 1]
			shut.append(on_cut)
		var inside := c
		for b: Array in bounds:
			var n: Vector2 = b[0]
			var over := n.dot(inside) - float(b[1])
			if over > -0.02:
				inside = Vector2.ZERO
				for p: Vector2 in ring:
					inside += p / ring.size()
				break
		for r in 3:
			var row := []
			for i in ring.size():
				var p: Vector2 = ring[i]
				var to := inside - p
				if int(shut[i]) > 0:      # (toward the middle of its own cut: toward the stone's, the outline there could cross itself)
					var bit: int = int(shut[i]) & -int(shut[i])
					to = (c if soft else (cut[bit][0] as Vector2) / int(cut[bit][1])) - p
				var q := p
				if r == 1:
					q = p + to.normalized() * minf(0.03, to.length() * 0.3)
				elif r == 2:
					q = p + to * 0.52
				for bi in bounds.size():
					if r > 0 and int(shut[i]) & (1 << bi):
						var b: Array = bounds[bi]
						q += (b[0] as Vector2) * (float(b[1]) - (b[0] as Vector2).dot(q))
				var cc: Color = col.call(q, id)
				if r == 0 and soft:      # (marble: its own substance knows nothing of gaps)
					cc = cc * Color(0.6, 0.62, 0.68)
				row.append([place.call(q, -gap if r == 0 else float(up.call(q))), cc, Vector2([0.0, 0.004, 0.3][r], [1.0, 0.0, 0.0][r]), q])
			rows.append(row)
		var top := [place.call(inside, float(up.call(inside))), col.call(inside, id), Vector2(0.4, 0.0), inside]
		st.set_uv2(Vector2(o.get("gray", 0.0), _at_rand(Vector2(id, 4), 5)))
		if soft:
			_grp(st)
		else:
			st.set_smooth_group(-1)
		for i in ring.size():
			var j := (i + 1) % ring.size()
			var same: int = int(shut[i]) & int(shut[j])
			for r in 2:
				if same > 0:
					break
				for t: Array in [[rows[r][i], rows[r][j], rows[r + 1][j]], [rows[r][i], rows[r + 1][j], rows[r + 1][i]]]:
					if not o.has("on") or t.any(func(q: Array) -> bool: return o["on"].call(q[3])):
						_wound(st, t[0], t[1], t[2], flip)
			if not o.has("on") or [rows[2][i], rows[2][j], top].any(func(q: Array) -> bool: return o["on"].call(q[3])):
				_wound(st, rows[2][i], rows[2][j], top, flip)
			if same > 0:
				ends.append([0 if same & 1 else 1, rows[0][i], rows[0][j], rows[1][i], rows[1][j], rows[2][i], rows[2][j]])


# The two banks of a section of moat. prof: bone_bridge.gd's PROF (across, height), nd its ways out; P its colors.
# A straight's far bank is its near one turned half round, and a stone the end cuts through goes on in the next section.
static func moat_banks(st: SurfaceTool, corner: bool, prof: Array, nd: Array, P: Dictionary, look: int, half: float, sec: float) -> void:
	var run := [0.0]
	for j in range(1, prof.size()):
		run.append(float(run[j - 1]) + (prof[j] as Vector2).distance_to(prof[j - 1]))
	var V: float = run[-1]
	var on_prof := func(v: float) -> Array:   # [across, height, way out (across, up)]
		var j := 1
		while j < prof.size() - 1 and v > float(run[j]):
			j += 1
		var f := clampf((v - float(run[j - 1])) / (float(run[j]) - float(run[j - 1])), 0.0, 1.0)
		var p: Vector2 = (prof[j - 1] as Vector2).lerp(prof[j], f)
		var n: Vector2 = (nd[j - 1] as Vector2).lerp(nd[j], f).normalized()
		return [p.x, p.y, n]
	var stone: Color = P["stone"]
	var amt: float = P["sulph_amt"]
	var noise := FastNoiseLite.new()
	noise.seed = 811 + look
	noise.frequency = 0.62
	var paint := func(p: Vector2, id: int, v: float) -> Color:
		var c := (stone * 0.88 if look == 2 else stone) * (0.8 + (0.24 if look == 2 else 0.5) * _at_rand(Vector2(id, 6), 5))
		c = c.lerp(P["scorch"], 0.75 * (1.0 - smoothstep(0.08, 0.42, v)))
		var hot := exp(-pow((v - 0.72) / 0.3, 2.0))
		c.a = 1.0 - clampf((0.06 + 0.5 * hot + 0.75 * noise.get_noise_2dv(p)) * amt * 1.5, 0.0, 1.0) * smoothstep(0.2, 0.5, v)
		return c
	var opt := {"gray": 1.0 if look == 3 else 0.0, "round": look == 2, "mid": Vector2(0.1, 0.8), "rise": 0.016 if look == 2 else 0.03, "gap": 0.03 if look == 2 else 0.045}
	for bank: float in [1.0, -1.0]:
		var ends := []
		var sites := []
		var bounds := []
		var on: Callable
		var col: Callable
		if not corner:
			if bank < 0.0:
				break      # (both are drawn from the one)
			var cols := 12
			var step := sec / cols
			for i in range(-2, cols + 2):
				for r in 6:
					var ii := posmod(i, cols)
					var id := ii * 6 + r + look * 100
					if _at_rand(Vector2(id, 8), 5) < 0.2:
						continue
					var p := Vector2((i + 0.5 + 0.5 * (r % 2)) * step - half, (r + 0.5) * V / 6.0)
					p += Vector2(_at_rand(Vector2(id, 9), 5) - 0.5, _at_rand(Vector2(id, 10), 5) - 0.5) * Vector2(step, V / 6.0) * 1.05
					sites.append([p, id])
			bounds = [[Vector2.LEFT, half, true], [Vector2.RIGHT, half, true], [Vector2.UP, 0.0, false], [Vector2.DOWN, V, false]]
			opt["swell"] = func(p: Vector2) -> float: return 1.0 + 1.1 * smoothstep(1.25, 1.7, p.y) * float(look != 2)   # (the slope outside is rougher than what is walked on)
			for turn: float in [1.0, -1.0]:
				ends = []
				on = func(p: Vector2) -> Array:
					var e: Array = on_prof.call(p.y)
					return [Vector3(p.x * turn, e[1], e[0] * turn), Vector3(0, (e[2] as Vector2).y, (e[2] as Vector2).x * turn), minf(p.y, V - p.y)]
				col = func(p: Vector2, id: int) -> Color: return paint.call(Vector2(p.x * TAU / sec, p.y), id, p.y)
				col = func(p: Vector2, id: int) -> Color:   # (the noise runs round, so it meets itself in the next section)
					var a := p.x / sec * TAU
					return paint.call(Vector2(cos(a) * 1.0 + p.y * 0.3, sin(a) * 1.0 + p.y), id, p.y)
				stones(st, sites, 1.6, bounds, on, col, ends, opt)
				_ends(st, ends, [Vector3(-turn, 0, 0), Vector3(turn, 0, 0)], [Vector3(-half * turn, 0, 0), Vector3(half * turn, 0, 0)], [Vector3(0, 0, turn), Vector3(0, 0, turn)], P)
			continue
		# round a bend the sheet is a slice of a disc (metres along the bank's top come out true), its two ends straight
		var O := Vector3(-half, 0, -half)
		var R0 := 4.3 if bank > 0.0 else V
		var R := func(v: float) -> float: return R0 + v * bank
		on = func(p: Vector2) -> Array:
			var v := clampf((p.length() - R0) * bank, 0.0, V)
			var a := p.normalized() if p.length() > 0.001 else Vector2(0.7071, 0.7071)
			a = Vector2(maxf(a.x, 0.0), maxf(a.y, 0.0)).normalized()
			var e: Array = on_prof.call(v)
			var d := Vector3(a.x, 0, a.y)
			return [O + d * (half + float(e[0]) * bank) + Vector3.UP * float(e[1]), d * (e[2] as Vector2).x * bank + Vector3.UP * (e[2] as Vector2).y, minf(v, V - v)]
		col = func(p: Vector2, id: int) -> Color: return paint.call(p, id, clampf((p.length() - R0) * bank, 0.0, V))
		opt["swell"] = func(p: Vector2) -> float: return 1.0 + 1.1 * smoothstep(1.25, 1.7, (p.length() - R0) * bank) * float(look != 2)
		opt["mid"] = Vector2(1.0, 1.0).normalized() * (R0 + 0.8 * bank)
		opt["on"] = func(p: Vector2) -> bool: return (p.length() - R0) * bank > 0.0 and (p.length() - R0) * bank < V   # (what lies past its round edges is not drawn)
		var top := R0 + V if bank > 0.0 else V
		var step := 0.5
		for i in range(-3, int(top / step) + 4):
			for j in range(-3, int(top / step) + 4):
				var id := i * 31 + j + 5000 + look * 1000
				if _at_rand(Vector2(id, 8), 5) < 0.12:
					continue
				var p := Vector2(i + 0.5 * (absi(j) % 2), j) * step + Vector2(_at_rand(Vector2(id, 9), 5) - 0.5, _at_rand(Vector2(id, 10), 5) - 0.5) * step * 1.0
				var r := p.length()
				if r < (R0 if bank > 0.0 else 0.0) - 0.9 or r > top + 0.9 or p.x < -1.0 or p.y < -1.0:
					continue
				sites.append([p, id])
		bounds = [[Vector2.UP, 0.0, true], [Vector2.LEFT, 0.0, true]]   # (its round edges: `on` draws in what lies past them)
		stones(st, sites, 1.6, bounds, on, col, ends, opt)
		_ends(st, ends, [Vector3(0, 0, -1), Vector3(-1, 0, 0)], [O + Vector3(half, 0, 0), O + Vector3(0, 0, half)], [Vector3(bank, 0, 0), Vector3(0, 0, bank)], P)


# What a cut end shows: the rock behind the stones, and each stone cut through.
static func _ends(st: SurfaceTool, ends: Array, ways: Array, mids: Array, across: Array, P: Dictionary) -> void:
	_grp(st)
	# (every stone's cut is closed corner by corner, so no two of them leave a slit between; which way round they run is the
	# same for a whole end)
	var sum := [Vector3.ZERO, Vector3.ZERO]
	for e: Array in ends:
		for t: Array in [[1, 3, 5], [1, 5, 6], [1, 6, 2], [2, 6, 4]]:
			sum[e[0]] += ((e[t[1]][0] as Vector3) - e[t[0]][0]).cross((e[t[2]][0] as Vector3) - e[t[0]][0])
	for e: Array in ends:
		var w: int = e[0]
		var way: Vector3 = ways[w]
		var flip: bool = (sum[w] as Vector3).dot(way) > 0.0
		var dark: Color = (P["stone"] as Color).lerp(P["scorch"], 0.45)
		dark.a = 1.0
		var c := [(mids[w] as Vector3) + (across[w] as Vector3) * 2.25 + Vector3.UP * 0.02, dark, Vector2(0.3, 0.35)]
		var order := [1, 3, 5, 6, 4, 2]
		var flat := PackedVector2Array()
		var own := Vector3.ZERO
		for t: Array in [[1, 3, 5], [1, 5, 6], [1, 6, 2], [2, 6, 4]]:
			own += ((e[t[1]][0] as Vector3) - e[t[0]][0]).cross((e[t[2]][0] as Vector3) - e[t[0]][0])
		for q: int in order:
			flat.append(Vector2((e[q][0] as Vector3).dot(across[w]), (e[q][0] as Vector3).y))
		var tri := Geometry2D.triangulate_polygon(flat)
		if tri.size() == 12 and own.dot(sum[w]) > 0.0:
			_wound(st, c, [e[1][0], dark, Vector2(0.3, 0.3)], [e[2][0], dark, Vector2(0.3, 0.3)], flip)
			for i in range(0, 12, 3):
				_face(st, e[order[tri[i]]], e[order[tri[i + 1]]], e[order[tri[i + 2]]], way)
		else:      # (one that lies lower than the rock's line between its two gaps: closed straight from behind)
			var all := [c]
			for q: int in order:
				all.append(e[q])
			flat.insert(0, Vector2((c[0] as Vector3).dot(across[w]), (c[0] as Vector3).y))
			tri = Geometry2D.triangulate_polygon(flat)
			if tri.is_empty():
				tri = PackedInt32Array([0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 5, 0, 5, 6])
			for i in range(0, tri.size(), 3):
				_face(st, all[tri[i]], all[tri[i + 1]], all[tri[i + 2]], way)
	for w in 2:
		var dark: Color = (P["stone"] as Color).lerp(P["scorch"], 0.45)
		dark.a = 1.0
		var at := func(d: float, y: float) -> Array: return [(mids[w] as Vector3) + (across[w] as Vector3) * d + Vector3.UP * y, dark, Vector2(0.3, 0.35)]
		_face(st, at.call(2.25, 0.02), at.call(1.5, 0.02), at.call(1.5, 0.0), ways[w])
		_face(st, at.call(2.25, 0.02), at.call(1.5, 0.0), at.call(3.2, 0.0), ways[w])


# A rock split along flat faces, its corners broken off: the solid cut out of a box by `n` planes that all but touch the ball r
# about c, turned by bas. col.call(place on the ball, face) or a Color; alpha as n_rock's.
static func boulder(st: SurfaceTool, c: Vector3, r: Vector3, bas: Basis, col, seed: int, n := 13, uv2 := Vector2.ZERO, chamfer := 0.12, floor_y := -INF) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var pl := []
	for i in n:       # (spread evenly over the ball, then shaken)
		var y := 1.0 - 2.0 * (i + 0.5) / n
		var a := i * 2.39996 + rng.randf_range(-0.35, 0.35)
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		d = (d + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.22).normalized()
		pl.append([d, rng.randf_range(0.74, 0.96)])
	var turned := func(p: Vector3) -> Vector3:
		var q := c + bas * (p * r)
		return Vector3(q.x, maxf(q.y, floor_y), q.z)
	var faces := []
	for i in n:
		var d: Vector3 = pl[i][0]
		var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var v := d.cross(u)
		var poly := [Vector2(-2, -2), Vector2(2, -2), Vector2(2, 2), Vector2(-2, 2)]
		for j in n:
			if j == i or poly.size() < 3:
				continue
			var e: Vector3 = pl[j][0]
			var n2 := Vector2(e.dot(u), e.dot(v))
			var l := n2.length()
			if l > 0.0001:
				poly = _cut(poly, n2 / l, (float(pl[j][1]) - e.dot(d) * float(pl[i][1])) / l)
		var pts := []
		for q: Vector2 in poly:
			var w := d * float(pl[i][1]) + u * q.x + v * q.y
			if pts.is_empty() or ((pts[-1] as Vector3).distance_to(w) > 0.0005 and (pts[0] as Vector3).distance_to(w) > 0.0005):
				pts.append(w)
		if pts.size() >= 3:
			faces.append([d, pts])
	st.set_uv2(uv2)
	st.set_smooth_group(-1)
	var corners := {}    # a corner of the whole -> what each face makes of it
	var sides := {}
	var seen := []
	var key := func(p: Vector3) -> int:
		for i in seen.size():
			if (seen[i] as Vector3).distance_to(p) < 0.002:
				return i
		seen.append(p)
		return seen.size() - 1
	for f in faces.size():
		var d: Vector3 = faces[f][0]
		var pts: Array = faces[f][1]
		var mid := Vector3.ZERO
		for p: Vector3 in pts:
			mid += p / pts.size()
		var out: Vector3 = bas * (d / r)
		var ring := []
		for p: Vector3 in pts:
			ring.append(p.lerp(mid, minf(chamfer / maxf(p.distance_to(mid), 0.01), 0.45)))
		var cm: Color = col.call(mid, f) if col is Callable else col
		for i in pts.size():
			var j := (i + 1) % pts.size()
			_face(st, [turned.call(ring[i]), cm, Vector2(0.004, 0.0)], [turned.call(ring[j]), cm, Vector2(0.004, 0.0)], [turned.call(mid), cm, Vector2(0.3, 0.0)], out)
			var a: int = key.call(pts[i])
			var b: int = key.call(pts[j])
			if not corners.has(a):
				corners[a] = []
			corners[a].append(ring[i])
			sides[[a, b]] = [ring[i], ring[j], cm, d]
	for e: Array in sides:
		var back := [e[1], e[0]]
		if sides.has(back) and int(e[0]) < int(e[1]):
			var x: Array = sides[e]
			var y: Array = sides[back]
			var cm: Color = (x[2] as Color).lerp(y[2], 0.5)
			var out: Vector3 = bas * (((x[3] as Vector3) + y[3]) / r)
			var q := [[turned.call(x[0]), cm, Vector2.ZERO], [turned.call(x[1]), cm, Vector2.ZERO], [turned.call(y[0]), cm, Vector2.ZERO], [turned.call(y[1]), cm, Vector2.ZERO]]
			_face(st, q[0], q[1], q[2], out)
			_face(st, q[0], q[2], q[3], out)
	for ck: int in corners:
		var ps: Array = corners[ck]
		if ps.size() < 3:
			continue
		var mid := Vector3.ZERO
		for p: Vector3 in ps:
			mid += p / ps.size()
		var u := (mid.cross(Vector3.UP if absf(mid.normalized().y) < 0.9 else Vector3.RIGHT)).normalized()
		var v := mid.normalized().cross(u)
		ps.sort_custom(func(a: Vector3, b: Vector3) -> bool: return atan2((a - mid).dot(v), (a - mid).dot(u)) < atan2((b - mid).dot(v), (b - mid).dot(u)))
		var cm: Color = col.call(mid, 0) if col is Callable else col
		for i in range(1, ps.size() - 1):
			_face(st, [turned.call(ps[0]), cm, Vector2.ZERO], [turned.call(ps[i]), cm, Vector2.ZERO], [turned.call(ps[i + 1]), cm, Vector2.ZERO], bas * (mid / r))


# ---------------------------------------------------------------- the waterfall's cliff (number 163)

# waterfall.gd's cliff in ledges of split rock. at.call(way) -> the place on its skin that way from its middle c (half sizes r);
# paint.call(place, number) -> Color (alpha: moss). thin.call(place) -> 0..1, how far a stone may stand out there (the water runs by).
static func cliff(st: SurfaceTool, c: Vector3, r: Vector3, at: Callable, paint: Callable, thin: Callable) -> void:
	var W := r.x * 2.0
	var D := r.z * 2.0
	var L := (W + D) * 2.0
	var T := r.y * 2.0
	const FLAT := 2.3     # (a ledge is longer than it is high: the sheet is stretched upward and the stones on it are not)
	var side := func(u: float, y: float, inward: float) -> Vector3:   # a place on the plain box, u metres round it from the front's left end
		var q := fposmod(u, L)
		var p: Vector3
		if q < W:
			p = Vector3(-r.x + q, 0, r.z)
		elif q < W + D:
			p = Vector3(r.x, 0, r.z - (q - W))
		elif q < W * 2.0 + D:
			p = Vector3(r.x - (q - W - D), 0, -r.z)
		else:
			p = Vector3(-r.x, 0, -r.z + (q - W * 2.0 - D))
		var k := 1.0 - inward / r.z
		return Vector3(p.x * k, y - r.y, p.z * k)
	for part in 2:
		var on: Callable
		var sites := []
		var bounds := []
		if part == 0:      # the wall, and half a metre in over the top
			var tall := (T + 0.55) * FLAT
			on = func(p: Vector2) -> Array:
				var skin := func(u: float, v: float) -> Vector3:
					var y := v / FLAT
					return at.call((side.call(u, minf(y, T), maxf(y - T, 0.0)) as Vector3) / r)
				var a: Vector3 = skin.call(p.x, p.y)
				var n: Vector3 = (skin.call(p.x + 0.06, p.y) as Vector3 - skin.call(p.x - 0.06, p.y)).cross((skin.call(p.x, p.y + 0.09) as Vector3) - skin.call(p.x, p.y - 0.09))
				return [a, n.normalized() if n.length_squared() > 1e-10 else Vector3.UP, minf(p.y, tall - p.y) + 0.02]
			var rows := 13
			var step := tall / rows
			var cols := int(L / 1.45)
			for i in cols:
				for j in rows:
					var id := i * 13 + j * 101 + 7000
					if _at_rand(Vector2(id, 8), 5) < 0.16:
						continue
					var p := Vector2((i + 0.5 * (j % 2) + 0.5 + 0.8 * (_at_rand(Vector2(id, 9), 5) - 0.5)) * L / cols, (j + 0.5 + 0.7 * (_at_rand(Vector2(id, 10), 5) - 0.5)) * step)
					sites.append([p, id])
					if p.x < 2.9:
						sites.append([p + Vector2(L, 0), id, true])
					if p.x > L - 2.9:
						sites.append([p - Vector2(L, 0), id, true])
			bounds = [[Vector2.UP, 0.0, false], [Vector2.DOWN, tall, false]]
		else:              # the top, its rim tucked under the wall's
			var hx := r.x - 0.3
			var hz := r.z - 0.3
			on = func(p: Vector2) -> Array:
				var skin := func(x: float, z: float) -> Vector3: return at.call(Vector3(x, r.y, z) / r)
				var a: Vector3 = skin.call(p.x, p.y)
				var n: Vector3 = (skin.call(p.x, p.y + 0.06) as Vector3 - skin.call(p.x, p.y - 0.06)).cross((skin.call(p.x + 0.06, p.y) as Vector3) - skin.call(p.x - 0.06, p.y))
				var by := minf(hx - absf(p.x), hz - absf(p.y))
				return [a - Vector3.UP * 0.14 * (1.0 - smoothstep(0.0, 0.2, by)), n.normalized() if n.length_squared() > 1e-10 else Vector3.UP, by + 0.02]
			for i in range(-1, 6):
				for j in range(-1, 4):
					var id := i * 17 + j * 59 + 9000
					sites.append([Vector2(-hx + (i + 0.5 + 0.8 * (_at_rand(Vector2(id, 9), 5) - 0.5)) * hx * 0.4, -hz + (j + 0.5 + 0.8 * (_at_rand(Vector2(id, 10), 5) - 0.5)) * hz * 0.67), id])
			bounds = [[Vector2.LEFT, hx, false], [Vector2.RIGHT, hx, false], [Vector2.UP, hz, false], [Vector2.DOWN, hz, false]]
		stones(st, sites, 2.3, bounds, on, func(p: Vector2, id: int) -> Color: return paint.call((on.call(p) as Array)[0], id), [],
				{"gap": 0.1, "rise": 0.15, "tilt": 0.3, "gray": 2.0, "mid": Vector2(1.0, 1.0 if part == 0 else 0.2), "swell": func(p: Vector2) -> float: return float(thin.call((on.call(p) as Array)[0])) * (0.7 + 0.9 * _at_rand(Vector2(roundf(p.x * 9.0), roundf(p.y * 9.0)), 6))})


# ---------------------------------------------------------------- dead trees (number 165)

# How far p is outside a limb [places, radii, ..] and which way its skin faces there: [metres, direction, metres along it, its radius].
static func _off_limb(own: Array, p: Vector3) -> Array:
	var pts: Array = own[0]
	var best := [INF, Vector3.UP, 0.0, 0.1]
	var run := 0.0
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var t := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 1e-9), 0.0, 1.0)
		var q := a.lerp(b, t)
		var r := lerpf(own[1][i], own[1][i + 1], t)
		var d := p.distance_to(q) - r
		if d < float(best[0]):
			best = [d, (p - q).normalized(), run + a.distance_to(b) * t, r]
		run += a.distance_to(b)
	return best


# A dead limb along pts in refined_timber.gd's dead wood. from: what it grows from, [places, radii, metres of grain below]: it
# leaves that one's flank in a curve, thick at the collar, its shading running over from the wood it leaves; metres -1: it IS that
# one, carried on (the trunk with its first limb). Returns itself in the same form, for the limbs on it.
static func dead_limb(st: SurfaceTool, pts: Array, radii: Array, col: Color, seed: float, from := []) -> Array:
	pts = pts.duplicate()
	radii = radii.duplicate()
	var start := 0.0
	var bole := false
	var parent := []
	if not from.is_empty():
		var fp: Array = from[0]
		if float(from[2]) < 0.0:
			bole = true
			pts = fp.slice(0, -1) + [(fp[-1] as Vector3).lerp(pts[1], 0.18)] + pts.slice(1)
			radii = (from[1] as Array).slice(0, -1) + [float(from[1][-1]) * 0.97] + radii.slice(1)
		else:
			parent = from
			var at := _off_limb(from, pts[0])
			var pr: float = at[3]
			# back down inside the wood it grows from, so that it comes out of the flank at a slant
			var back := maxf(float(at[2]) - pr * 2.6, 0.0)
			var run := 0.0
			var low: Vector3 = fp[0]
			for i in fp.size() - 1:
				var l := (fp[i] as Vector3).distance_to(fp[i + 1])
				if run + l >= back:
					low = (fp[i] as Vector3).lerp(fp[i + 1], (back - run) / l)
					break
				run += l
			start = float(from[2]) + back
			var first: Vector3 = (pts[1] as Vector3) - (pts[0] as Vector3)
			pts[0] = (pts[0] as Vector3) + first * 0.12
			pts.push_front(low)
			radii.push_front(minf(float(radii[0]) * 1.1, pr * 0.8))
			radii[1] = minf(float(radii[1]) * 1.16, pr * 0.92)
	var thick: float = radii[1] if parent.size() else radii[0]
	var n := 16 if bole else (10 if thick > 0.045 else (8 if thick > 0.022 else 5))
	var per := 4 if bole else (3 if thick > 0.022 else 2)
	var line := curve(pts, per)
	var rs := []
	for i in radii.size() - 1:
		for j in per:
			rs.append(lerpf(radii[i], radii[i + 1], float(j) / per))
	rs.append(radii[-1])
	var round_ := maxf(1.0, roundf(TAU * thick / 0.5)) * 0.5      # (the grain meets itself round the back)
	var side := Vector3.RIGHT
	var run := start
	var rings := []
	for i in line.size():
		var t := ((line[mini(i + 1, line.size() - 1)] as Vector3) - (line[maxi(i - 1, 0)] as Vector3)).normalized()
		side = side - t * side.dot(t)
		if side.length() < 0.01:
			side = t.cross(Vector3.FORWARD)
		side = side.normalized()
		var up := t.cross(side)
		if i > 0:
			run += (line[i] as Vector3).distance_to(line[i - 1])
		var ring := []
		var hgt: float = (line[i] as Vector3).y - (line[0] as Vector3).y
		var foot := pow(clampf(1.0 - hgt / 0.55, 0.0, 1.0), 2.0) if bole else 0.0
		for j in n + 1:
			var a := TAU * j / n
			# sinews that wind up the trunk, spreading into the feet
			var sinew := (0.085 * sin(a * 3.0 + run * 2.1 + seed) + 0.05 * sin(a * 5.0 - run * 3.4 + 2.0)) * (1.0 if bole else 0.7) * smoothstep(0.012, 0.05, float(rs[i]))
			var w := 1.0 + sinew + foot * (0.3 + 0.75 * pow(maxf(0.0, cos(a * 4.0 + 9.0)), 2.0))
			w += 0.05 * (_at_rand(Vector2(i, j % n), seed) - 0.5)
			var out := side * cos(a) + up * sin(a)
			ring.append([(line[i] as Vector3) + out * float(rs[i]) * w, out, Vector2(round_ * j / n, run)])
		rings.append(ring)
	# the skin's own directions, then over at the collar to the ones of the wood it leaves
	for i in rings.size():
		for j in n + 1:
			var e: Array = rings[i][j]
			var ja := posmod(j - 1, n)
			var jb := (j + 1) % n
			var across: Vector3 = (rings[i][jb][0] as Vector3) - rings[i][ja][0]
			var along: Vector3 = (rings[mini(i + 1, rings.size() - 1)][j][0] as Vector3) - rings[maxi(i - 1, 0)][j][0]
			var nn := across.cross(along)
			nn = nn.normalized() if nn.length_squared() > 1e-14 else (e[1] as Vector3)
			if nn.dot(e[1]) < 0.0:
				nn = -nn
			var shade := 1.0
			if parent.size():
				var off := _off_limb(parent, e[0])
				var w := smoothstep(0.0, float(off[3]) * 0.8, float(off[0]))
				nn = (off[1] as Vector3).lerp(nn, w).normalized()
				shade = lerpf(0.84, 1.0, smoothstep(0.0, float(off[3]) * 0.6, float(off[0])))
			e.append(nn)
			e.append(Color(col.r * shade, col.g * shade, col.b * shade, col.a))
	for i in rings.size() - 1:
		for j in n:
			var q := [rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1]]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(q[k][4])
				st.set_normal(q[k][3])
				st.set_uv(q[k][2])
				st.set_uv2(Vector2(seed, 2.0))
				st.add_vertex(q[k][0])
	return [line, rs, start]


# A limb snapped off short: a collar, and a splintered end with the bare wood showing in it.
static func dead_stub(st: SurfaceTool, at: Vector3, d: Vector3, len: float, r: float, col: Color, bare: Color, from: Array) -> void:
	var side := d.cross(Vector3.UP).normalized()
	var up := side.cross(d)
	var rings := []
	const N := 11
	for i in 5:
		var f := float(i) / 4.0
		var ring := []
		for j in N:
			var a := TAU * j / N
			var out := side * cos(a) + up * sin(a)
			var rr := r * lerpf(1.35, 0.86, smoothstep(0.0, 0.75, f)) * (1.0 + 0.08 * sin(a * 3.0 + 1.0))
			var reach := len * f
			if i == 4:        # splinters: long ones on top, where it held on last
				reach += len * (0.1 * sin(a) + 0.17 * (_at_rand(Vector2(j, 3), 2) - 0.4))
			ring.append([at + d * reach + out * rr, out, Vector2(0.5 * j / N, reach)])
		rings.append(ring)
	for i in 4:
		for j in N:
			var q := [rings[i][j], rings[i + 1][j], rings[i + 1][(j + 1) % N], rings[i][(j + 1) % N]]
			for k: int in [0, 1, 2, 0, 2, 3]:
				var off := _off_limb(from, q[k][0])
				var w := smoothstep(0.0, float(off[3]) * 0.8, float(off[0]))
				st.set_color(col)
				st.set_normal((off[1] as Vector3).lerp(q[k][1], w).normalized())
				st.set_uv(Vector2(0.5, q[k][2].y) if j == N - 1 and (q[k][2] as Vector2).x < 0.01 else q[k][2])
				st.set_uv2(Vector2(9.0, 2.0))
				st.add_vertex(q[k][0])
	var mid := at + d * len * 0.9
	bare = bare.lerp(col, 0.6)      # (it broke years ago: gone gray like the rest)
	for j in N:
		var a: Vector3 = rings[4][j][0]
		var b: Vector3 = rings[4][(j + 1) % N][0]
		var nn := (a - mid).cross(b - mid).normalized()
		var tri := [mid, a, b]
		if nn.dot(d) < 0.0:
			nn = -nn
		else:
			tri = [mid, b, a]
		for p: Vector3 in tri:
			st.set_color(Color(bare.r, bare.g, bare.b, 0.5))
			st.set_normal(nn)
			st.set_uv(Vector2((p - mid).dot(side) + 0.13 * j, (p - mid).dot(up) + (p - mid).dot(d)))
			st.set_uv2(Vector2(4.0, 2.0))      # (blotched by the place, as the limb: by the UV it had bark on the break)
			st.add_vertex(p)


# ---------------------------------------------------------------- field walls (number 168)

# The end of a dry-stone wall that runs along z (refined_village_c.gd), its face at z, facing dir: courses of one long stone right
# across and of two side by side, by turns, going deeper into the wall and less deep. Returns its courses, [top, how deep].
static func wall_end(st: SurfaceTool, z: float, dir: float, foot: float, head: float, top: float, seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1680 + seed
	var out := []
	var y := 0.0
	var row := seed % 2
	while y < top - 0.02:
		var h := rng.randf_range(0.15, 0.24) * (1.2 if y == 0.0 else 1.0)
		if top - y - h < 0.12:
			h = top - y
		var deep := rng.randf_range(0.17, 0.22) if row % 2 == 0 else rng.randf_range(0.3, 0.38)
		var w := lerpf(foot, head, (y + h * 0.5) / top) + 0.035
		var parts := [[-w, w]]
		if row % 2 == 1 or w > 0.4:
			var m := rng.randf_range(-0.3, 0.3) * w
			parts = [[-w, m], [m, w]]
		for p: Array in parts:
			var tone := Color(0.62, 0.6, 0.55).darkened(rng.randf_range(-0.05, 0.16)).lerp(Color(0.6, 0.54, 0.44), rng.randf() * 0.4)
			cut_stone(st, Vector3((float(p[0]) + float(p[1])) * 0.5, y + h * 0.5, z - dir * (deep * 0.5 + rng.randf_range(0.012, 0.03))),
					Vector3(float(p[1]) - float(p[0]) - 0.014, h - 0.012, deep), Color(tone.r, tone.g, tone.b, 0.5), rng)
		out.append([y + h, deep])
		y += h
		row += 1
	return out


static func tied_at(ends: Array, y: float) -> float:
	for e: Array in ends:
		if y <= float(e[0]):
			return e[1]
	return ends[-1][1]


# One squared stone, as a mason leaves it: flat faces a little out of true, every edge knocked off, two or three corners broken.
static func cut_stone(st: SurfaceTool, c: Vector3, s: Vector3, col: Color, rng: RandomNumberGenerator, edge := 0.018) -> void:
	var h := s * 0.5
	var planes := []
	for ax in 3:
		for sg: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[ax] = sg
			var lean := Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05))
			lean[ax] = 0.0
			n = (n + lean).normalized()
			var far := absf(n.x) * h.x + absf(n.y) * h.y + absf(n.z) * h.z
			planes.append([n, far - (far - h[ax]) * 1.0])
	for i in 6:
		for j in range(i + 1, 6):
			if j == (i ^ 1):
				continue
			var n: Vector3 = ((planes[i][0] as Vector3) + planes[j][0]).normalized()
			var far := absf(n.x) * h.x + absf(n.y) * h.y + absf(n.z) * h.z
			planes.append([n, far - edge * rng.randf_range(0.5, 1.3)])
	for i in 3:
		var n := Vector3(-1.0 if rng.randf() < 0.5 else 1.0, -1.0 if rng.randf() < 0.5 else 1.0, -1.0 if rng.randf() < 0.5 else 1.0)
		n = Vector3(n.x * rng.randf_range(0.5, 1.2), n.y * rng.randf_range(0.5, 1.2), n.z * rng.randf_range(0.5, 1.2)).normalized()
		var far := absf(n.x) * h.x + absf(n.y) * h.y + absf(n.z) * h.z
		planes.append([n, far - rng.randf_range(0.03, 0.06)])
	# (the face each plane cuts: a big square on it, clipped by all the others)
	for i in planes.size():
		var n: Vector3 = planes[i][0]
		var u := n.cross(Vector3.UP if absf(n.y) < 0.8 else Vector3.RIGHT).normalized()
		var v := n.cross(u)
		var o: Vector3 = n * float(planes[i][1])
		var poly := [o + (u + v) * 4.0, o + (v - u) * 4.0, o - (u + v) * 4.0, o + (u - v) * 4.0]
		for j in planes.size():
			if j == i or poly.size() < 3:
				continue
			var m: Vector3 = planes[j][0]
			var d: float = planes[j][1]
			var cut := []
			for k in poly.size():
				var a: Vector3 = poly[k]
				var b: Vector3 = poly[(k + 1) % poly.size()]
				var da := a.dot(m) - d
				var db := b.dot(m) - d
				if da <= 0.0:
					cut.append(a)
				if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
					cut.append(a.lerp(b, da / (da - db)))
			poly = cut
		if poly.size() < 3:
			continue
		_grp(st)
		st.set_color(col if i < 6 else Color(col.r * 1.07, col.g * 1.07, col.b * 1.07, col.a))
		for k in range(1, poly.size() - 1):
			var a: Vector3 = poly[0]
			var b: Vector3 = poly[k]
			var e: Vector3 = poly[k + 1]
			if (b - a).cross(e - a).length_squared() < 1e-12:
				continue
			var turn := (b - a).cross(e - a).dot(n) > 0.0
			for p: Vector3 in ([a, e, b] if turn else [a, b, e]):
				st.set_uv(Vector2(p.dot(u), p.dot(v)))
				st.add_vertex(c + p)
