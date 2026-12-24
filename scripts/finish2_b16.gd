# Outdoor pieces finished in the second round (Dec 24): the horned skull of the evil fountains and the hellish lights, and what
# stands along a map's edges and ditches. The old files keep the kinds, sizes and solids and send the drawing here.
# No particles, no instance uniforms, no global random numbers.
extends RefCounted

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
	if ((b[0] as Vector3) - a[0]).cross((c[0] as Vector3) - a[0]).dot(out) > 0.0:
		o = [a, c, b]
	for q: Array in o:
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


static func horned_skull(k, xf: Transform3D, eye: Color, sc := 1.0) -> Vector3:
	var st: SurfaceTool = k.st("bone")
	var x := xf * Transform3D(Basis.from_scale(Vector3.ONE * sc), Vector3.ZERO)
	var fine := 2 if sc > 0.9 else (1 if sc > 0.46 else 0)
	var rows: int = [18, 24, 32][fine]
	var cols: int = [26, 34, 46][fine]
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
		var rn: int = [12, 16, 22][fine]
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
		_ball(k, gl, X, Vector3(0.074, 0.01, 0.133), Vector3(0.03, 0.026, 0.026), eye, [5, 6, 8][fine], [8, 10, 14][fine])
		# the nose: two slanting hollows either side of a splinter of bone
		_ball(k, st, X * Transform3D(Basis(Vector3.BACK, -0.3), Vector3(0.0165, -0.052, 0.2)), Vector3.ZERO, Vector3(0.0125, 0.027, 0.02), DARK, 5, 8)
		# horns: out, up, back and curling forward at the tip, grown out of a rough collar that lies on the bone
		var hp := []
		for p: Vector3 in [Vector3(0.135, 0.105, -0.02), Vector3(0.28, 0.19, -0.06), Vector3(0.4, 0.31, -0.09), Vector3(0.46, 0.47, -0.06),
				Vector3(0.45, 0.62, 0.02), Vector3(0.39, 0.72, 0.11), Vector3(0.32, 0.76, 0.18)]:
			hp.append(X * p)
		horn(k, st, hp, 0.076 * sc, [3, 4, 5][fine], [9, 12, 16][fine])
		var c0 := Vector3(0.158, 0.118, -0.026)
		var dir := Vector3(0.145, 0.085, -0.035).normalized()
		var s1 := dir.cross(Vector3.BACK).normalized()
		var s2 := dir.cross(s1)
		var cn: int = [12, 16, 24][fine]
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
	jaw = curve(jaw, [1, 2, 3][fine])
	for i in jaw.size():
		jaw[i] = x * (jaw[i] as Vector3)
	# (across the bone it is thin, up and down it is deep: `side` starts sideways and stays so round the bend)
	_limb(k, st, jaw, func(f: float) -> float:
			var e := absf(f - 0.5) * 2.0
			return sc * lerpf(0.02, 0.014, e), func(f: float) -> float:
			var e := absf(f - 0.5) * 2.0
			return sc * (0.037 + 0.01 * exp(-pow((e - 0.62) / 0.16, 2.0)) - 0.012 * smoothstep(0.75, 1.0, e)),
			[7, 8, 12][fine], func(f: float, a: float) -> Color: return BONE.lerp(STAIN, 0.28 + 0.3 * (0.5 + 0.5 * sin(a * TAU)) * absf(f - 0.5)), plain, x.basis.x.normalized())
	# teeth in their row, roots swelling out of the bone: small cutters in front, a long fang each side, blunt ones behind
	var tn: int = [5, 6, 8][fine]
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
