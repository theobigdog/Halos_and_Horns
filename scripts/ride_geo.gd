# Mesh building for the playground rides (rides.gd: the merry-go-round and the carousel, Dec 10).
# Everything is built from a few smooth primitives (lathe, tube, ellipsoid, loft, box) into two surfaces:
#   0 solid (back faces culled), 1 thin (two-sided: wing membranes, the valance, feathers).
# A vertex carries its colour as seen (COLOR.rgb, turned linear once in the shader), its finish in COLOR.a
# (the constants below), UV (around, metres along) and UV2 (x: 1 = takes the piece's "color", y: its shade
# under that colour, or which picture a panel shows).
# Winding is worked out per triangle from the normals (Godot's front faces are clockwise), and a closed part's
# normals are turned outward from each row's middle, so a primitive can never come out inside-out.
extends RefCounted

# finishes (COLOR.a): see rides.gd's shader
const PAINT := 1.0
const LIT := 0.97        # paint with a little light of its own (the carousel's ceiling, lit by its bulbs)
const ENAMEL := 0.935   # a carousel figure's glossy enamel under a clear coat; UV2.y picks a carved pattern (PAT_*)
const BRASS := 0.9      # burnished gilt; UV2.y picks a moulding (GILT_*)
const JEWEL := 0.86     # a cut stone (or a glass eye): flashes facet by facet as it turns
const TWIST := 0.8      # barley-twist brass (a carousel pole)
const MIRROR := 0.7
const ORNATE := 0.635   # a panel the shader carves and gilds (UV2.y: ORN_*; COLOR.rgb is its field), cut to shape
const PICTURE := 0.6    # a painted panel: UV2.y 0 = heaven, 1 = hell
const BULB := 0.5
# ENAMEL patterns (UV2.y, with no tint): carved into the surface by the shader
const PAT_PLAIN := 1.0
const PAT_QUILT := 0.1     # quilted diamonds in two shades, a gilt stud where four meet (model space x, y)
const PAT_HAIR := 0.2      # carved strands along a tube or loft (a mane, a tail, a tassel)
const PAT_FEATHER := 0.3   # feathers fanning from a card's (0, 0)
const PAT_WRINKLE := 0.4   # an elephant's creased hide (rings along a tube or loft, a fine crease all over)
const PAT_SCALES := 0.5    # scales in offset rows along a tube or loft
const PAT_ZEBRA := 0.6     # a zebra's stripes (model space: down the body, round the legs)
const PAT_FIN := 0.7       # a fin's ribs fanning from a card's (0, 0), pearly (its colour shifts as it turns)
const PAT_PEARL := 0.8     # scales (as PAT_SCALES) with a pearly sheen that shifts as it turns
const PAT_DAPPLE := 0.9    # a dapple grey's rings of lighter coat, darker toward the legs
# BRASS mouldings (UV2.y): along a tube (UV.y metres along it, UV.x round it)
const GILT_BEADS := 0.5
const GILT_ROPE := 0.3
const GILT_LAUREL := 0.2
const GILT_FLUTES := 0.7
# ORNATE designs (UV2.y): see `ornate()` in the shader for what each draws and the UVs it wants
const ORN_BOARD_HEAVEN := 0.1
const ORN_BOARD_HELL := 0.2
const ORN_COFFER := 0.3
const ORN_COLUMN := 0.4
const ORN_SKIRT := 0.5
const ORN_SLEIGH := 0.6
const STEEL := 0.4
const MATTE := 0.3
const TREAD := 0.2      # painted chequer plate
const WOOD := 0.1       # deck boards
const STONE := 0.02

var solid := SurfaceTool.new()
var thin := SurfaceTool.new()
var n_solid := 0
var n_thin := 0
var col := Color.WHITE
var finish := PAINT
var tag := Vector2.ZERO     # UV2
var two_sided := false
var xf := Transform3D.IDENTITY   # applied to everything added (a figure's own place)


func _init() -> void:
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	thin.begin(Mesh.PRIMITIVE_TRIANGLES)


# The colour and finish of what comes next. `tint` 1: the piece's "color" replaces it (times `shade`).
func paint(c: Color, f := PAINT, tint := 0.0, shade := 1.0) -> void:
	col = c
	finish = f
	tag = Vector2(tint, shade)


func triangles() -> int:
	return n_solid + n_thin


func commit() -> ArrayMesh:
	var m := ArrayMesh.new()
	if n_solid > 0:
		solid.commit(m)
	if n_thin > 0:
		thin.commit(m)
	m.set_meta("thin_surface", 1 if n_solid > 0 and n_thin > 0 else (0 if n_thin > 0 else -1))
	return m


func _v(st: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2, s := 1.0) -> void:
	st.set_color(Color(minf(col.r * s, 1.0), minf(col.g * s, 1.0), minf(col.b * s, 1.0), finish))
	st.set_normal(n)
	st.set_uv(uv)
	st.set_uv2(tag)
	st.add_vertex(p)


# One triangle, wound so its front faces the way its normals point. Points are in the part's own space (xf).
# sa, sb, sc: a shade per corner (the colour times it: the carousel figures' glaze pooled in their hollows).
func tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3,
		ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO, sa := 1.0, sb := 1.0, sc := 1.0) -> void:
	a = xf * a
	b = xf * b
	c = xf * c
	var bas := xf.basis
	na = (bas * na).normalized()
	nb = (bas * nb).normalized()
	nc = (bas * nc).normalized()
	var fn := (b - a).cross(c - a)
	if fn.length_squared() < 1e-14:
		return
	if fn.dot(na + nb + nc) > 0.0:   # (Godot: clockwise is the front, so the face normal points AWAY from it)
		var t := b; b = c; c = t
		var tn := nb; nb = nc; nc = tn
		var tu := ub; ub = uc; uc = tu
		var ts := sb; sb = sc; sc = ts
	var st := thin if two_sided else solid
	_v(st, a, na, ua, sa)
	_v(st, b, nb, ub, sb)
	_v(st, c, nc, uc, sc)
	if two_sided:
		n_thin += 1
	else:
		n_solid += 1


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, uv_scale := 1.0) -> void:
	tri(a, b, c, n, n, n, Vector2(0, 0), Vector2(uv_scale, 0), Vector2(uv_scale, uv_scale))
	tri(a, c, d, n, n, n, Vector2(0, 0), Vector2(uv_scale, uv_scale), Vector2(0, uv_scale))


# A flat quad with its own UV at each corner (the ORNATE panels: the shader draws by them).
func quad_uv(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	tri(a, b, c, n, n, n, ua, ub, uc)
	tri(a, c, d, n, n, n, ua, uc, ud)


# A grid of points (rows of the same length) as a smooth surface. `wrap`: the last column joins the first.
# `closed`: the normals are turned to point away from each row's middle (a lathe, tube, ellipsoid or loft);
# otherwise they are taken as built (an open strip; make it two_sided). A repeated row makes a hard crease.
# `hint`: when given, the normals are turned to point its way on the whole (a flat disc, a sector of a roof).
# `shades`: rows of a shade per point (PackedFloat32Array, as `rows`), or empty.
# `nfix`: when given, called (point, its outward unit normal) for every point and returns the normal to use (the
# carousel's figures blend a leg's normals into its body's where the one grows out of the other).
func grid(rows: Array, wrap: bool, closed := true, flip := false, hint := Vector3.ZERO, shades: Array = [],
		nfix := Callable()) -> void:
	var nr := rows.size()
	var m: int = (rows[0] as PackedVector3Array).size()
	var normals := []
	for i in nr:
		var pn := PackedVector3Array()
		pn.resize(m)
		normals.append(pn)
	var cols := m if wrap else m - 1
	for i in nr - 1:
		var r0: PackedVector3Array = rows[i]
		var r1: PackedVector3Array = rows[i + 1]
		for j in cols:
			var j2 := (j + 1) % m
			var qn := (r1[j] - r0[j2]).cross(r1[j2] - r0[j])
			for k in [[i, j], [i, j2], [i + 1, j2], [i + 1, j]]:
				var pn: PackedVector3Array = normals[k[0]]
				pn[k[1]] += qn
				normals[k[0]] = pn
	var sgn := 1.0
	if hint != Vector3.ZERO:
		var sh := 0.0
		for i in nr:
			for j in m:
				sh += (normals[i] as PackedVector3Array)[j].dot(hint)
		sgn = 1.0 if sh >= 0.0 else -1.0
	elif closed:
		var s := 0.0
		for i in nr:
			var r: PackedVector3Array = rows[i]
			var mid := Vector3.ZERO
			for p in r:
				mid += p
			mid /= float(m)
			for j in m:
				s += (normals[i] as PackedVector3Array)[j].dot(r[j] - mid)
		sgn = 1.0 if s >= 0.0 else -1.0
	if flip:
		sgn = -sgn
	if nfix.is_valid():
		for i in nr:
			var r: PackedVector3Array = rows[i]
			var pn: PackedVector3Array = normals[i]
			for j in m:
				if pn[j].length_squared() > 1e-20:
					pn[j] = nfix.call(r[j], pn[j].normalized() * sgn)
			normals[i] = pn
		sgn = 1.0
	# v: metres along the rows (on the first column)
	var vs := PackedFloat32Array([0.0])
	for i in range(1, nr):
		vs.append(vs[i - 1] + ((rows[i] as PackedVector3Array)[0]).distance_to((rows[i - 1] as PackedVector3Array)[0]))
	for i in nr - 1:
		var r0: PackedVector3Array = rows[i]
		var r1: PackedVector3Array = rows[i + 1]
		var n0: PackedVector3Array = normals[i]
		var n1: PackedVector3Array = normals[i + 1]
		for j in cols:
			var j2 := (j + 1) % m
			var a := r0[j]
			var b := r0[j2]
			var c := r1[j2]
			var d := r1[j]
			if (c - a).cross(d - b).length_squared() < 1e-16 and (b - a).cross(d - a).length_squared() < 1e-16:
				continue
			var na := _nz(n0[j], a, d) * sgn
			var nb := _nz(n0[j2], b, c) * sgn
			var nc := _nz(n1[j2], c, b) * sgn
			var nd := _nz(n1[j], d, a) * sgn
			var u0 := float(j) / float(m if wrap else m - 1)
			var u1 := float(j + 1) / float(m if wrap else m - 1)
			var ua := Vector2(u0, vs[i])
			var ub := Vector2(u1, vs[i])
			var uc := Vector2(u1, vs[i + 1])
			var ud := Vector2(u0, vs[i + 1])
			if shades.is_empty():
				tri(a, b, c, na, nb, nc, ua, ub, uc)
				tri(a, c, d, na, nc, nd, ua, uc, ud)
			else:
				var s0: PackedFloat32Array = shades[i]
				var s1: PackedFloat32Array = shades[i + 1]
				tri(a, b, c, na, nb, nc, ua, ub, uc, s0[j], s0[j2], s1[j2])
				tri(a, c, d, na, nc, nd, ua, uc, ud, s0[j], s1[j2], s1[j])


func _nz(n: Vector3, _p: Vector3, _q: Vector3) -> Vector3:
	return n.normalized() if n.length_squared() > 1e-20 else Vector3.UP


# A surface of revolution about the y axis through `at`: profile = [Vector2(radius, y), ...] bottom to top or
# top to bottom. Between `a0` and `a1` (radians; a part of a turn is left open at its sides).
func lathe(profile: Array, segs: int, at := Vector3.ZERO, a0 := 0.0, a1 := TAU, hint := Vector3.ZERO) -> void:
	var full := is_equal_approx(a1 - a0, TAU)
	var n := segs if full else segs + 1
	var rows := []
	for pr: Vector2 in profile:
		var row := PackedVector3Array()
		for j in n:
			var a := a0 + (a1 - a0) * float(j) / float(segs)
			row.append(at + Vector3(cos(a) * pr.x, pr.y, -sin(a) * pr.x))
		rows.append(row)
	grid(rows, full, true, false, hint)


# A ring (torus) of tube radius `r` round the y axis at height y, radius R.
func torus(big_r: float, r: float, y: float, segs: int, sides: int, at := Vector3.ZERO) -> void:
	var path := PackedVector3Array()
	for j in segs:
		var a := TAU * float(j) / float(segs)
		path.append(at + Vector3(cos(a) * big_r, y, -sin(a) * big_r))
	tube(path, [r], sides, true)


# A tube along a path. radii: one per point (or a single one). `loop`: the path closes on itself (no caps).
func tube(path: PackedVector3Array, radii: Array, sides: int, loop := false, caps := true) -> void:
	var n := path.size()
	var tang := PackedVector3Array()
	for i in n:
		var t: Vector3
		if loop:
			t = path[(i + 1) % n] - path[(i - 1 + n) % n]
		else:
			t = path[mini(i + 1, n - 1)] - path[maxi(i - 1, 0)]
		tang.append(t.normalized())
	# parallel transport frames
	var nrm := tang[0].cross(Vector3.UP)
	if nrm.length_squared() < 0.01:
		nrm = tang[0].cross(Vector3.RIGHT)
	nrm = nrm.normalized()
	var rows := []
	var centres := []
	for i in n:
		if i > 0:
			var axis := tang[i - 1].cross(tang[i])
			if axis.length_squared() > 1e-10:
				nrm = nrm.rotated(axis.normalized(), tang[i - 1].angle_to(tang[i]))
			nrm = (nrm - tang[i] * nrm.dot(tang[i])).normalized()
		var bin := tang[i].cross(nrm)
		var r: float = radii[mini(i, radii.size() - 1)]
		var row := PackedVector3Array()
		for j in sides:
			var a := TAU * float(j) / float(sides)
			row.append(path[i] + (nrm * cos(a) + bin * sin(a)) * r)
		rows.append(row)
		centres.append(path[i])
	if loop:
		rows.append(rows[0])
	elif caps:
		var s0 := PackedVector3Array()
		var s1 := PackedVector3Array()
		for j in sides:
			s0.append(path[0])
			s1.append(path[n - 1])
		rows = [s0, rows[0]] + rows + [rows[n - 1], s1]
	grid(rows, true, true)


# An ellipsoid: radii along the basis' own axes.
func ellipsoid(c: Vector3, radii: Vector3, rings := 6, segs := 10, b := Basis.IDENTITY) -> void:
	var rows := []
	for i in rings + 1:
		var la := -PI / 2.0 + PI * float(i) / float(rings)
		var row := PackedVector3Array()
		for j in segs:
			var a := TAU * float(j) / float(segs)
			var p := Vector3(cos(la) * cos(a) * radii.x, sin(la) * radii.y, cos(la) * sin(a) * radii.z)
			row.append(c + b * p)
		rows.append(row)
	grid(rows, true, true)


# A loft: sections = [[centre, half width (sideways), half height (up), up hint (optional)], ...]. The ends are
# closed to a point at their centres. `squ`: >2 makes the sections squarer (superellipse exponent).
func loft(sections: Array, segs: int, squ := 2.0, caps := true) -> void:
	var n := sections.size()
	var rows := []
	for i in n:
		var c: Vector3 = sections[i][0]
		var t: Vector3 = ((sections[mini(i + 1, n - 1)][0] as Vector3) - (sections[maxi(i - 1, 0)][0] as Vector3)).normalized()
		var up: Vector3 = sections[i][3] if (sections[i] as Array).size() > 3 else Vector3.UP
		var side := t.cross(up)
		if side.length_squared() < 1e-6:
			side = t.cross(Vector3.FORWARD)
		side = side.normalized()
		var upv := side.cross(t).normalized()
		var hw: float = sections[i][1]
		var hh: float = sections[i][2]
		var row := PackedVector3Array()
		for j in segs:
			var a := TAU * float(j) / float(segs)
			var ca := cos(a)
			var sa := sin(a)
			var e := 2.0 / squ
			var x := signf(ca) * pow(absf(ca), e)
			var y := signf(sa) * pow(absf(sa), e)
			row.append(c + side * x * hw + upv * y * hh)
		rows.append(row)
	if caps:
		var s0 := PackedVector3Array()
		var s1 := PackedVector3Array()
		for j in segs:
			s0.append(sections[0][0])
			s1.append(sections[n - 1][0])
		rows = [s0] + rows + [s1]
	grid(rows, true, true)


# A box: `bx` places it (its basis scaled by nothing; size given), hard edges.
func box(bx: Transform3D, size: Vector3) -> void:
	var h := size * 0.5
	var b := bx.basis
	var o := bx.origin
	var faces := [
		[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
		[Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT],
		[Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]
	for f in faces:
		var nn: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var cen := nn * h
		var hu := u * h
		var hv := v * h
		var wn := (b * nn).normalized()
		quad(o + b * (cen - hu - hv), o + b * (cen - hu + hv), o + b * (cen + hu + hv), o + b * (cen + hu - hv), wn)


# A flat two-sided card from a closed outline (convex or star-shaped about its first point's centroid), in the
# plane spanned by `u`, `v` at `o`: points are Vector2 in (u, v).
func card(o: Vector3, u: Vector3, v: Vector3, outline: Array, thick := 0.0) -> void:
	var nn := u.cross(v).normalized()
	var mid := Vector2.ZERO
	for p: Vector2 in outline:
		mid += p
	mid /= float(outline.size())
	var was := two_sided
	if thick <= 0.0:
		two_sided = true
		var c3 := o + u * mid.x + v * mid.y
		for i in outline.size():
			var p0: Vector2 = outline[i]
			var p1: Vector2 = outline[(i + 1) % outline.size()]
			tri(c3, o + u * p0.x + v * p0.y, o + u * p1.x + v * p1.y, nn, nn, nn, mid, p0, p1)
		two_sided = was
		return
	# with thickness: two faces and a rim
	for s in [1.0, -1.0]:
		var off: Vector3 = nn * thick * 0.5 * s
		var c3 := o + off + u * mid.x + v * mid.y
		for i in outline.size():
			var p0: Vector2 = outline[i]
			var p1: Vector2 = outline[(i + 1) % outline.size()]
			tri(c3, o + off + u * p0.x + v * p0.y, o + off + u * p1.x + v * p1.y, nn * s, nn * s, nn * s, mid, p0, p1)
	for i in outline.size():
		var p0: Vector2 = outline[i]
		var p1: Vector2 = outline[(i + 1) % outline.size()]
		var a := o + u * p0.x + v * p0.y
		var b := o + u * p1.x + v * p1.y
		var en := (b - a).cross(nn).normalized()
		if en.dot((a + b) * 0.5 - (o + u * mid.x + v * mid.y)) < 0.0:
			en = -en
		var t := nn * thick * 0.5
		quad(a + t, b + t, b - t, a - t, en)


# A smooth curve through points (Catmull-Rom), `per` samples per span.
static func spline(pts: Array, per := 4) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := pts.size()
	for i in n - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(i + 2, n - 1)]
		for k in per:
			var t := float(k) / float(per)
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t
					+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))
	out.append(pts[n - 1])
	return out


# Radii along a spline made by spline(): linear between the given ones.
static func spline_radii(radii: Array, per := 4) -> Array:
	var out := []
	for i in radii.size() - 1:
		for k in per:
			out.append(lerpf(radii[i], radii[i + 1], float(k) / float(per)))
	out.append(radii[radii.size() - 1])
	return out


# ---------------------------------------------------------------- the rides' one shader
# Colours arrive as seen (vertex COLOR raw, `tint` a Vector3 of the colour as seen) and are turned linear once here.
# `clock` is the rides' shared wall-clock seconds (mod 3600: every period used below divides an hour), written
# by rides.gd each frame, so the bulbs chase in step on every screen. No instance uniforms: one material per
# (two-sided, colour, wear), cached.
const SHADER := """
shader_type spatial;
render_mode cull_%s, diffuse_burley, specular_schlick_ggx;

uniform vec3 tint = vec3(1.0);
uniform float use_tint = 0.0;
uniform float wear = 0.0;
uniform float clock = 0.0;

varying vec3 lp;
varying float bulb_phase;

float hh(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2654435761u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hh(i), hh(i + vec3(1, 0, 0)), f.x), mix(hh(i + vec3(0, 1, 0)), hh(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hh(i + vec3(0, 0, 1)), hh(i + vec3(1, 0, 1)), f.x), mix(hh(i + vec3(0, 1, 1)), hh(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec2 p) {
	return n3(vec3(p, 0.5)) * 0.55 + n3(vec3(p * 2.1, 3.5)) * 0.3 + n3(vec3(p * 4.3, 7.5)) * 0.15;
}
vec3 lin(vec3 c) { return pow(clamp(c, 0.0, 1.0), vec3(2.2)); }

// the painted panels on the carousel's middle (UV 0..1 across, v up): heaven or hell
vec3 picture(vec2 uv, float hell) {
	if (hell < 0.5) {
		vec3 sky = mix(vec3(1.0, 0.93, 0.74), vec3(0.42, 0.63, 0.9), smoothstep(0.0, 1.0, uv.y));
		vec2 s = uv - vec2(0.5, 1.02);
		float ang = atan(s.x, -s.y);
		float rays = smoothstep(0.55, 1.0, sin(ang * 16.0)) * smoothstep(1.1, 0.25, length(s));
		sky = mix(sky, vec3(1.0, 0.96, 0.78), rays * 0.45);
		float sun = smoothstep(0.2, 0.17, length((uv - vec2(0.5, 1.0)) * vec2(1.0, 1.4)));
		sky = mix(sky, vec3(1.0, 0.85, 0.42), sun);
		float cl = fbm(uv * vec2(3.0, 5.0) + vec2(0.0, 1.7));
		float cloud = smoothstep(0.5, 0.56, cl + (0.42 - uv.y) * 0.8);
		vec3 cc = mix(vec3(0.86, 0.88, 0.95), vec3(1.0), smoothstep(0.5, 0.75, cl));
		return mix(sky, cc, cloud);
	}
	vec3 bg = mix(vec3(0.98, 0.55, 0.1), vec3(0.22, 0.02, 0.04), smoothstep(0.0, 0.95, uv.y));
	float f = fbm(vec2(uv.x * 4.0, uv.y * 2.2 - 0.6));
	float tongue = uv.y - (0.32 + 0.38 * f + 0.1 * sin(uv.x * 19.0));
	float fire = smoothstep(0.04, -0.04, tongue);
	vec3 fc = mix(vec3(1.0, 0.85, 0.3), vec3(0.9, 0.18, 0.04), smoothstep(-0.35, 0.0, tongue));
	vec3 c = mix(bg, fc, fire);
	float rocks = smoothstep(0.13, 0.1, uv.y + 0.05 * fbm(vec2(uv.x * 9.0, 2.0)));
	return mix(c, vec3(0.12, 0.06, 0.06), rocks);
}

// ---- the carved and gilded panels (ORNATE): shapes as signed distances in metres (< 0 inside)
float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float sd_ell(vec2 p, vec2 c, vec2 r, float a) {
	p -= c;
	p = vec2(cos(a) * p.x + sin(a) * p.y, -sin(a) * p.x + cos(a) * p.y);
	return (length(p / r) - 1.0) * min(r.x, r.y);
}
// a half-round moulding across a band of a distance: 0 at both edges, 1 on its crest
float rnd(float d, float lo, float hi) {
	return sin(3.14159 * clamp((d - lo) / (hi - lo), 0.0, 1.0));
}
// lay a gilt shape (distance d, relief hgt) over what is drawn: gold coverage and height, anti-aliased by aa
void gild(float d, float hgt, float aa, inout float gold, inout float h) {
	float k = smoothstep(aa, -aa, d);
	gold = max(gold, k);
	h = mix(h, max(h, hgt), k);
}
// an acanthus scroll: a wave of stem from x0 to x1 with leaves either side and a curl at its end (|x| mirrored)
void acanthus(vec2 p, float x0, float x1, float amp, float aa, inout float gold, inout float h) {
	float ax = abs(p.x);
	float t = clamp((ax - x0) / (x1 - x0), 0.0, 1.0);
	float wy = amp * sin(t * 6.2831853);
	float w = mix(0.011, 0.006, t);
	float ds = (ax < x0 || ax > x1) ? 1.0 : abs(p.y - wy) - w;
	gild(ds, rnd(-ds, 0.0, 2.0 * w), aa, gold, h);
	for (int k = 0; k < 5; k++) {
		float tk = (float(k) + 0.5) / 5.0;
		float xk = mix(x0, x1, tk);
		float sk = (mod(float(k), 2.0) < 0.5) ? 1.0 : -1.0;
		float slope = amp * 6.2831853 * cos(tk * 6.2831853) / (x1 - x0);
		float dl = sd_ell(vec2(ax, p.y), vec2(xk + 0.012, amp * sin(tk * 6.2831853) + sk * 0.02), vec2(0.026, 0.01), -atan(slope) - sk * 0.7);
		gild(dl, 0.7 * clamp(-dl / 0.01, 0.0, 1.0), aa, gold, h);
	}
	float dc = abs(length(vec2(ax, p.y) - vec2(x1 + 0.018, 0.012)) - 0.02) - 0.006;
	gild(dc, rnd(-dc, 0.0, 0.012), aa, gold, h);
}

// One ORNATE panel. uv: what the design wants (below); col: its field colour in, painted colour out; gold: how much
// of it is gilt; h: relief; cut: 1 where the panel's outline leaves off (discarded); glow: light of its own.
void ornate(vec2 uv, float design, vec2 duv, inout vec3 col, out float gold, out float h, out float cut, out float glow) {
	float aa = max(duv.x, duv.y) + 0.0012;
	gold = 0.0;
	h = 0.0;
	cut = 0.0;
	glow = 0.0;
	if (design < 0.25) {
		// the rounding board's cartouche (uv 0..1 over a 1.56 x 0.56 m quad): a beaded frame with C-scroll ears, a
		// shell on top and a drop below, acanthus either side and an emblem in the middle: heaven's winged halo in
		// a sunburst, or hell's horned, flaming medallion between bat wings
		vec2 p = (uv - 0.5) * vec2(1.56, 0.56);
		aa = max(duv.x * 1.56, duv.y * 0.56) + 0.0012;
		float dr = sd_box(p, vec2(0.62, 0.2), 0.08);
		vec2 ep = vec2(abs(p.x) - 0.655, p.y);
		float de = length(ep) - 0.1;
		float dsh = max(length(p - vec2(0.0, 0.19)) - 0.085, 0.19 - p.y);
		float ddr = length(p - vec2(0.0, -0.215)) - 0.048;
		float dout = min(min(dr, de), min(dsh, ddr));
		if (dout > 0.0) {
			cut = 1.0;
			return;
		}
		// the frame: a half-round 4.5 cm wide, beaded along its crest
		float fb = smoothstep(-0.045 - aa, -0.045 + aa, dr);
		float along = (abs(p.y) > 0.13) ? p.x : p.y * 1.7;
		float beads = 0.75 + 0.25 * cos(along * 6.2831853 / 0.028);
		gold = fb;
		h = rnd(-dr, 0.0, 0.045) * mix(1.0, beads, smoothstep(0.012, 0.0, abs(-dr - 0.0225)));
		// an inner gilt line 1.8 cm in from the frame
		float il = abs(dr + 0.062) - 0.003;
		gild(il, 0.15, aa, gold, h);
		// the ears: a C-scroll curling in from the frame's ends
		if (de < 0.0 && dr > -0.05) {
			float a = atan(ep.y, ep.x * sign(p.x));
			float r = length(ep);
			float s = fract(a / 6.2831853 + r / 0.034);
			gold = 1.0;
			h = 0.55 * rnd(s, 0.08, 0.92) + 0.6 * (1.0 - r / 0.1);
		}
		// the shell: a fan of ribs
		if (dsh < 0.0) {
			vec2 q = p - vec2(0.0, 0.19);
			float rib = 0.5 + 0.5 * cos(atan(q.y, q.x) * 18.0);
			gold = 1.0;
			h = (0.4 + 0.6 * rib) * (0.4 + 0.6 * length(q) / 0.085);
		}
		if (ddr < 0.0) {
			gold = 1.0;
			h = sqrt(max(0.0, 1.0 - pow(length(p - vec2(0.0, -0.215)) / 0.048, 2.0)));
		}
		acanthus(p, 0.25, 0.5, 0.045, aa, gold, h);
		if (design < 0.15) {
			// heaven: a sunburst of gold leaf, a sky-blue disc in a gilt halo, a feathered wing either side
			vec2 q = p - vec2(0.0, 0.01);
			float r = length(q);
			float ray = smoothstep(0.55, 0.9, cos(atan(q.y, q.x) * 16.0)) * smoothstep(0.2, 0.08, r) * step(0.07, r);
			gold = max(gold, ray * step(dr, -0.07));
			if (r < 0.064) {
				col = mix(vec3(0.5, 0.7, 0.96), vec3(0.88, 0.94, 1.0), smoothstep(0.064, 0.0, length(q - vec2(0.0, 0.02))));
			}
			float dh = abs(r - 0.074) - 0.012;
			gild(dh, rnd(-dh, 0.0, 0.024), aa, gold, h);
			vec2 w = vec2(abs(p.x), p.y);
			for (int k = 0; k < 5; k++) {
				float t = float(k) / 4.0;
				float th = mix(0.6, -0.4, t);
				float len = mix(0.16, 0.09, t);
				vec2 dir = vec2(cos(th), sin(th));
				float df = sd_ell(w, vec2(0.09, 0.0) + dir * len * 0.5, vec2(len * 0.5, 0.017), th);
				gild(df, 0.35 + 0.65 * clamp(-df / 0.012, 0.0, 1.0), aa, gold, h);
			}
		} else {
			// hell: a gilt-rimmed medallion of fire, ram's horns rising from it, bat wings either side
			vec2 q = p - vec2(0.0, 0.0);
			float r = length(q);
			if (r < 0.06) {
				float tongue = q.y + 0.02 - 0.035 * (0.5 + 0.5 * sin(q.x * 70.0 + 1.0)) * smoothstep(0.06, 0.0, abs(q.x));
				col = mix(vec3(1.0, 0.82, 0.25), vec3(0.85, 0.16, 0.04), smoothstep(-0.05, 0.02, q.y));
				col = mix(col, vec3(0.16, 0.03, 0.03), smoothstep(-0.004, 0.004, tongue));
				glow = 0.5 * smoothstep(0.004, -0.004, tongue);
			}
			float dm = abs(r - 0.068) - 0.011;
			gild(dm, rnd(-dm, 0.0, 0.022), aa, gold, h);
			vec2 hq = vec2(abs(p.x), p.y) - vec2(0.17, 0.035);
			float ha = atan(hq.y, hq.x);
			float ht = clamp((3.14159 - ha) / 1.45, 0.0, 1.0);
			float dhn = (hq.y < 0.0 || ha < 1.69) ? 1.0 : abs(length(hq) - 0.112) - 0.022 * (1.0 - ht);
			gild(dhn, 0.4 + 0.6 * fract(ht * 6.0), aa, gold, h);
			vec2 bq = vec2(abs(p.x) - 0.075, p.y);
			if (bq.x > 0.0 && bq.x < 0.19) {
				float top = 0.07 + 0.08 * bq.x;
				float bot = -0.055 + 0.035 * abs(sin(3.14159 * bq.x / 0.0633)) + 0.1 * bq.x;
				float db = max(p.y - top, bot - p.y);
				float fing = 1.0;
				for (int k = 1; k <= 3; k++) {
					vec2 tip = vec2(0.0633 * float(k), -0.055 + 0.1 * 0.0633 * float(k));
					vec2 root = vec2(0.0, 0.06);
					vec2 e = tip - root;
					float tt = clamp(dot(bq - root, e) / dot(e, e), 0.0, 1.0);
					fing = min(fing, length(bq - root - e * tt) - 0.006);
				}
				gild(db, 0.3, aa, gold, h);
				gild(fing, 0.8, aa, gold, h);
			}
		}
		return;
	}
	if (design < 0.35) {
		// a ceiling coffer (uv.x: metres across from its middle line, uv.y: metres out from its inner end, 0..1.75): a beaded gilt frame, a
		// gilt line inside it, a rosette of gilt petals round the lamp, and the lamp's own warm light on the paint
		float L = 1.75;
		float hw = mix(0.34, 0.66, uv.y / L);
		vec2 p = uv;
		aa = max(duv.x, duv.y) + 0.0012;
		float e = min(min(hw - abs(p.x), p.y), L - p.y);
		float fb = smoothstep(0.05 + aa, 0.05 - aa, e);
		float along = (e == p.y || e == L - p.y) ? p.x : p.y;
		gold = fb;
		h = rnd(e, 0.0, 0.05) * (0.75 + 0.25 * cos(along * 6.2831853 / 0.03));
		float il = abs(e - 0.085) - 0.004;
		gild(il, 0.2, aa, gold, h);
		vec2 q = p - vec2(0.0, 1.05);
		float r = length(q);
		float pet = 0.13 + 0.06 * abs(cos(atan(q.y, q.x) * 4.0));
		float dp = max(r - pet, 0.075 - r);
		gild(dp, 0.5 + 0.5 * (1.0 - abs(cos(atan(q.y, q.x) * 4.0))) * (r / pet), aa, gold, h);
		glow = 0.25 + 0.5 * exp(-r * r / 0.12);
		return;
	}
	if (design < 0.45) {
		// a face of the big centre drum (uv.x: metres across from its middle, uv.y: metres up from the deck; twelve
		// faces 1.072 m wide, carousel.gd's COL_*): a gilt fillet inside the pilasters, a dado with a carved panel and
		// a beaded rail, a beaded frame round the painted panel, a rope moulding, carved beading and a keystone round
		// the arched mirror (whose gilt frame is geometry), acanthus in the spandrels either side of the arch
		float w = 1.072;
		vec2 p = uv;
		float fil = abs(abs(p.x) - (w * 0.5 - 0.1)) - 0.006;
		gild(fil, 0.5, aa, gold, h);
		if (p.y < 0.42) {
			float dd = abs(sd_box(p - vec2(0.0, 0.21), vec2(0.3, 0.13), 0.04)) - 0.005;
			gild(dd, 0.35, aa, gold, h);
			float db = length(p - vec2(0.0, 0.21)) - 0.035;
			gild(db, sqrt(max(0.0, 1.0 - pow(length(p - vec2(0.0, 0.21)) / 0.035, 2.0))), aa, gold, h);
			acanthus(p - vec2(0.0, 0.21), 0.05, 0.24, 0.025, aa, gold, h);
			col *= 0.8;
		}
		float rail = abs(p.y - 0.44) - 0.022;
		gild(rail, rnd(-rail, 0.0, 0.044) * (0.8 + 0.2 * cos(p.x * 6.2831853 / 0.03)), aa, gold, h);
		float dp = sd_box(p - vec2(0.0, 0.775), vec2(0.31, 0.275), 0.02);
		if (dp > -0.01 && dp < 0.05) {
			float fr = dp - 0.02;
			float bead = (abs(p.y - 0.775) > 0.27) ? 0.75 + 0.25 * cos(p.x * 6.2831853 / 0.026) : 0.75 + 0.25 * cos(p.y * 6.2831853 / 0.026);
			gild(abs(fr) - 0.02, rnd(fr, -0.02, 0.02) * bead, aa, gold, h);
		}
		float rope = abs(p.y - 1.17) - 0.02;
		gild(rope, rnd(fract(p.x / 0.035 + p.y / 0.035), 0.0, 1.0) * 0.9, aa, gold, h);
		float pw = w - 0.3;
		float y0 = 1.25;
		float yc = y0 + 1.6 - pw * 0.5;
		float d = (p.y < yc) ? max(abs(p.x) - pw * 0.5, y0 - p.y) : length(p - vec2(0.0, yc)) - pw * 0.5;
		if (d > 0.03 && d < 0.085) {
			float fr = d - 0.0575;
			float bead = (p.y < yc) ? 0.75 + 0.25 * cos(p.y * 6.2831853 / 0.024) : 0.75 + 0.25 * cos(atan(p.y - yc, p.x) * 70.0);
			gild(abs(fr) - 0.0175, rnd(fr, -0.0175, 0.0175) * bead, aa, gold, h);
		}
		float dk = sd_box(p - vec2(0.0, yc + pw * 0.5 + 0.07), vec2(0.04, 0.05), 0.012);
		gild(dk, 0.7 + 0.3 * smoothstep(0.03, -0.01, abs(p.x)), aa, gold, h);
		if (p.y > yc) {
			acanthus(vec2(p.x, p.y - yc - 0.1), pw * 0.5 + 0.02, w * 0.5 - 0.13, 0.03, aa, gold, h);
		}
		return;
	}
	if (design > 0.55) {
		// a sleigh's carved side (uv: metres in the side's plane from its middle, x forward): a painted medallion in a
		// beaded oval, acanthus scrolls sweeping out either side of it with C-scrolls at their ends, a shell below;
		// nothing else (the painted side shows through: everything not carved is cut away)
		vec2 p = uv;
		float r = length(p / vec2(0.2, 0.15));
		float dov = (r - 1.0) * 0.15;
		if (dov < 0.0) {
			col = picture(p / vec2(0.4, 0.3) + 0.5, step(dot(col, vec3(0.33)), 0.4));
			return;
		}
		float fo = abs(dov - 0.018) - 0.018;
		gild(fo, rnd(dov, 0.0, 0.036) * (0.75 + 0.25 * cos(atan(p.y, p.x) * 44.0)), aa, gold, h);
		acanthus(p * vec2(1.0, 1.0) - vec2(0.0, -0.02), 0.2, 0.52, 0.06, aa, gold, h);
		acanthus(vec2(p.x, -p.y) * 1.25 - vec2(0.0, 0.06), 0.24, 0.6, 0.045, aa, gold, h);
		vec2 q = p - vec2(0.0, -0.17);
		float dsh = max(length(q) - 0.075, q.y);
		if (dsh < 0.0) {
			float rib = 0.5 + 0.5 * cos(atan(-q.y, q.x) * 16.0);
			gild(dsh, (0.4 + 0.6 * rib) * (0.4 + 0.6 * length(q) / 0.075), aa, gold, h);
		}
		vec2 tq = vec2(p.x, p.y - 0.17);
		float dtop = length(tq) - 0.045;
		gild(dtop, sqrt(max(0.0, 1.0 - pow(length(tq) / 0.045, 2.0))), aa, gold, h);
		if (gold < 0.02) {
			cut = 1.0;
		}
		return;
	}
	// the platform's skirt (uv.x: the turn 0..1, uv.y: metres down its face): a gilt-lined panel every 1/32 of the
	// way round with a gilt boss in its middle
	vec2 p = vec2((fract(uv.x * 32.0) - 0.5) * 0.884, uv.y - 0.075);
	aa = max(duv.x * 28.27, duv.y) + 0.0012;
	float dp = abs(sd_box(p, vec2(0.36, 0.042), 0.03)) - 0.005;
	gild(dp, 0.5, aa, gold, h);
	float db = length(p) - 0.024;
	gild(db, sqrt(max(0.0, 1.0 - pow(length(p) / 0.024, 2.0))), aa, gold, h);
	acanthus(p, 0.06, 0.28, 0.014, aa, gold, h);
}

void vertex() {
	lp = VERTEX;
	bulb_phase = INSTANCE_CUSTOM.x;
}

void fragment() {
	vec3 c = COLOR.rgb;
	float f = COLOR.a;
	if (use_tint > 0.5 && UV2.x > 0.5) {
		c = tint * UV2.y;
	}
	float rough = 0.42;
	float metal = 0.0;
	float spec = 0.5;
	vec3 emit = vec3(0.0);
	float height = 0.0;
	bool painted = false;
	// (the carousel's shiny finishes: enamel, gilt and stones carry a little of the light they would mirror, as
	// the chapel's gilt does, so they read as polished under a plain sky and in the canopy's shade)
	float sheen = 0.0;        // 1 enamel, 2 gilt, 3 a stone
	float gilt_k = 0.0;       // how much of an ORNATE panel is gilt
	float pearl = 0.0;        // a pearly enamel (fins, a sea horse's scales): its colour shifts as it turns
	float cc = 0.0;
	float dist = length(VERTEX);
	if (f > 0.955) {           // enamel paint (LIT: a little light of its own)
		if (f < 0.985) {
			emit = lin(c) * 0.3;
		}
		rough = 0.32 + n3(lp * 37.0) * 0.08;
		painted = true;
	} else if (f > 0.92) {     // a carousel figure's enamel: glossy paint under a thick clear lacquer, carved by a pattern
		sheen = 1.0;
		rough = 0.1;
		spec = 0.72;
		cc = 1.0;
		float pat = UV2.x > 0.5 ? 1.0 : UV2.y;
		if (pat < 0.15) {          // quilted diamonds, two shades, a gilt stud where four meet
			vec2 q = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * lp.xy / 0.05;
			vec2 cell = fract(q) - 0.5;
			float e = max(abs(cell.x), abs(cell.y));
			height = (1.0 - smoothstep(0.2, 0.5, e)) * 0.9;
			if (mod(floor(q.x) + floor(q.y), 2.0) > 0.5) {
				c *= vec3(0.78, 0.7, 0.95);
			}
			c *= 1.0 - smoothstep(0.42, 0.5, e) * 0.3;
			float stud = smoothstep(0.17, 0.12, length(0.5 - abs(cell)));
			if (stud > 0.0) {
				c = mix(c, vec3(0.95, 0.76, 0.36), stud);
				sheen = mix(1.0, 2.0, step(0.5, stud));
				height = max(height, stud * 1.2);
			}
		} else if (pat < 0.25) {   // carved strands of hair
			float g = fract(UV.x * 7.0 + UV.y * 2.0);
			float groove = smoothstep(0.16, 0.0, abs(g - 0.5) - 0.3);
			height = -groove * 0.9 + 0.3 * sin(UV.x * 44.0 + UV.y * 13.0);
			c *= 1.0 - groove * 0.22;
		} else if (pat < 0.35) {   // feathers fanning from the card's root
			float a = atan(UV.y, UV.x) * 8.0 / 1.5708;
			float k = fract(a);
			float edge = smoothstep(0.14, 0.0, min(k, 1.0 - k));
			float r = length(UV);
			float rows = smoothstep(0.1, 0.0, abs(fract(r * 9.0) - 0.5) - 0.38) * step(r, 0.55);
			float barb = 0.5 + 0.5 * sin(a * 6.2831853 * 3.0 + r * 60.0);
			height = -max(edge, rows * 0.7) * 0.9 + barb * 0.15;
			c *= 1.0 - max(edge, rows * 0.6) * 0.14;
		} else if (pat < 0.45) {   // an elephant's hide: creases round the limbs and trunk, a fine crease all over
			float ring = smoothstep(0.6, 1.0, sin(UV.y * 6.2831853 / 0.03 + 1.6 * n3(lp * 18.0)));
			float fine = n3(lp * vec3(40.0, 90.0, 40.0));
			height = -ring * 0.35 - fine * 0.12;
			c *= 0.97 + 0.05 * fine - ring * 0.05;
		} else if (pat < 0.55) {   // scales in offset rows (each a soft dome, its lower lip a little darker; no steps,
			                       // which the bump would turn to black specks)
			vec2 q = vec2(UV.x * 22.0, UV.y / 0.032);
			q.x += mod(floor(q.y), 2.0) * 0.5;
			vec2 s = fract(q) - 0.5;
			float d = length(s);
			float bump = smoothstep(0.55, 0.15, d);
			height = bump * 0.5;
			c *= 0.84 + 0.2 * bump - 0.08 * smoothstep(0.1, 0.4, s.y) * bump;
		} else if (pat < 0.65) {   // a zebra: stripes down the body and neck (bending over the haunch), round the legs
			float leg = smoothstep(-0.2, -0.3, lp.y) * (1.0 - smoothstep(0.35, 0.5, lp.x));
			float sb = lp.x * 10.5 + lp.y * (2.5 + 3.0 * smoothstep(-0.2, -0.5, lp.x)) + 0.35 * sin(lp.y * 11.0 + lp.x * 4.0);
			float sl = lp.y * 16.0 + 0.2 * sin(lp.x * 9.0);
			float s = mix(sb, sl, leg);
			float wd = 0.2 + 0.07 * sin(lp.y * 13.0 + lp.x * 7.0) + 0.06 * leg;
			float aw = fwidth(s) + 0.01;
			float st = smoothstep(wd + aw, wd - aw, abs(fract(s) - 0.5));
			c = mix(c, vec3(0.05, 0.045, 0.05), st);
		} else if (pat < 0.75) {   // a fin: ribs fanning from the card's root, the webbing thinner between them, pearly
			float a = atan(UV.y, UV.x) * 14.0 / 1.5708;
			float k = fract(a);
			float rib = smoothstep(0.32, 0.0, abs(k - 0.5) - 0.18);
			height = rib * 0.9;
			c *= 0.78 + 0.3 * rib;
			pearl = 1.0;
		} else if (pat < 0.85) {   // pearly scales (as above, a soft dome each)
			vec2 q = vec2(UV.x * 34.0, UV.y / 0.024);
			q.x += mod(floor(q.y), 2.0) * 0.5;
			vec2 s = fract(q) - 0.5;
			float d = length(s);
			float bump = smoothstep(0.55, 0.15, d);
			height = bump * 0.25;
			c *= 0.9 + 0.14 * bump - 0.06 * smoothstep(0.1, 0.4, s.y) * bump;
			pearl = 1.0;
		} else if (pat < 0.95) {   // a dapple grey: rings of lighter coat on the body, darker toward the legs and muzzle
			float n = n3(lp * 15.0) * 0.7 + n3(lp * 31.0) * 0.3;
			float ring = smoothstep(0.42, 0.5, n) - smoothstep(0.58, 0.7, n);
			c *= 0.92 + 0.12 * smoothstep(0.5, 0.75, n) - 0.06 * ring;
			c *= mix(0.62, 1.0, smoothstep(-0.55, -0.2, lp.y));
		}
	} else if (f > 0.875) {    // burnished gilt, with a moulding along a tube (UV2.y)
		sheen = 2.0;
		float pat = UV2.y;
		if (pat > 0.4 && pat < 0.6) {          // pearls along it
			height = rnd(fract(UV.y / 0.024), 0.05, 0.95) * 1.1 - 0.4;
		} else if (pat > 0.25 && pat < 0.4) {  // a twisted rope
			height = rnd(fract(UV.x * 2.0 + UV.y / 0.03), 0.0, 1.0) - 0.5;
		} else if (pat > 0.15 && pat < 0.25) { // laurel leaves laid along it
			float k = fract(UV.y / 0.045);
			float side = abs(fract(UV.x * 2.0) - 0.5) * 2.0;
			height = smoothstep(0.0, 0.5, k) * smoothstep(1.0, 0.6, k) * (1.0 - side) * 1.2 - 0.3 * abs(sin(UV.x * 6.2831853));
		} else if (pat > 0.6 && pat < 0.8) {   // flutes
			height = -rnd(fract(UV.x * 10.0), 0.15, 0.85);
		}
	} else if (f > 0.845) {    // a cut stone, or a glass eye
		sheen = 3.0;
		rough = 0.05;
		spec = 1.0;
		cc = 0.6;
	} else if (f > 0.75) {     // barley-twist brass: UV.x round, UV.y metres along
		float g = fract(UV.x * 2.0 + UV.y * 3.2);
		float groove = smoothstep(0.08, 0.0, abs(g - 0.5) - 0.32);
		c *= mix(1.0, 0.55, groove);
		height = -groove * 0.4;
		sheen = 2.0;
	} else if (f > 0.65) {     // mirror (the carousel's): bright, a little antique at the edges
		c = mix(c, vec3(0.92, 0.93, 0.95), 0.5);
		metal = 0.72;              // (Dec 13: at 1.0 a mirror facing a plain or dark sky went black; this keeps a
		                           // silvered glass's own pale shine whatever it faces)
		float age = n3(lp * 3.0) * 0.5;   // (a faint, broad haze: spots read as a dalmatian)
		rough = 0.05 + age * 0.08;
		c *= 1.0 - age * 0.12;
		// what a mirror under a carousel's canopy shows: pale light and warm bulbs, sliding as it turns
		vec3 rwm = (INV_VIEW_MATRIX * vec4(reflect(-normalize(VIEW), normalize(NORMAL)), 0.0)).xyz;
		emit = vec3(0.06, 0.065, 0.07) + vec3(1.0, 0.85, 0.6) * 0.2 * pow(0.5 + 0.5 * sin(rwm.x * 7.0 + rwm.y * 11.0 + rwm.z * 5.0), 12.0) * smoothstep(40.0, 15.0, dist);
	} else if (f > 0.62) {     // a carved and gilded panel (ORNATE)
		vec2 duv = vec2(fwidth(UV.x), fwidth(UV.y));
		float g;
		float h;
		float cut;
		float glow;
		ornate(UV, UV2.y, duv, c, g, h, cut, glow);
		if (cut > 0.5) {
			discard;
		}
		gilt_k = g;
		height = h;
		emit = lin(c) * glow * (1.0 - g);
		rough = 0.34;
		painted = true;
	} else if (f > 0.55) {     // a painted picture
		c = picture(UV, UV2.y);
		rough = 0.45;
	} else if (f > 0.45) {     // a light bulb: chases round in step on every screen (2 s a lap)
		float w = 0.5 + 0.5 * sin(6.2831853 * (clock * 0.5 - bulb_phase));
		float on = 0.55 + 0.45 * smoothstep(0.2, 0.9, w);
		emit = lin(c) * 2.6 * on;
		rough = 0.25;
	} else if (f > 0.35) {     // steel
		metal = 0.75;
		rough = 0.36 + n3(lp * 30.0) * 0.1;
	} else if (f > 0.25) {     // matte (rubber, felt, hair)
		rough = 0.88;
		spec = 0.3;
	} else if (f > 0.15) {     // painted chequer plate (diamond bosses)
		vec2 q = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * lp.xz * 6.0;
		vec2 cell = fract(q) - 0.5;
		bool odd = mod(floor(q.x) + floor(q.y), 2.0) > 0.5;
		vec2 dd = odd ? cell.yx : cell;
		float boss = smoothstep(0.1, 0.03, abs(dd.x) * 0.35 + abs(dd.y) * 1.3 - 0.12);
		height = boss * 0.3;
		c *= 0.95 + 0.07 * boss;
		rough = 0.45 - boss * 0.12;
		painted = true;
	} else if (f > 0.06) {     // deck boards: radial planks round the middle
		float a = atan(lp.z, lp.x);
		float r = length(lp.xz);
		float plank = fract(a * 40.0 / 6.2831853);
		float gap = smoothstep(0.035, 0.0, min(plank, 1.0 - plank));
		float ring = smoothstep(0.02, 0.0, abs(fract(r / 1.3) - 0.5) - 0.48);
		float grain = n3(vec3(a * 120.0, r * 2.0, floor(a * 40.0 / 6.2831853)));
		c *= (0.82 + 0.3 * grain) * (1.0 - 0.6 * max(gap, ring)) * (0.92 + 0.16 * hh(vec3(floor(a * 40.0 / 6.2831853), floor(r / 1.3), 1.0)));
		height = -max(gap, ring);
		rough = 0.7;
	} else {                   // stone / concrete
		c *= 0.86 + 0.28 * n3(lp * 5.0) - 0.06 * n3(lp * 31.0);
		rough = 0.92;
		spec = 0.3;
	}
	if (painted && wear > 0.0) {   // old paint: chips down to rust
		float r = n3(lp * 6.0) * 0.6 + n3(lp * 21.0) * 0.4;
		float rust = smoothstep(0.66 - wear * 0.22, 0.7 - wear * 0.22, r);
		c = mix(c * (1.0 - wear * 0.25), mix(vec3(0.45, 0.24, 0.12), vec3(0.3, 0.16, 0.09), n3(lp * 40.0)), rust);
		rough = mix(rough + wear * 0.25, 0.95, rust);
	}
	// (the slopes are taken outside the branch: a derivative inside it is undefined where a 2x2 block of pixels
	// is split between relief and none, which drew black hairlines round every carved scale, groove and bead)
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	float hx = dFdx(height * 0.004);
	float hy = dFdy(height * 0.004);
	if (hx != 0.0 || hy != 0.0) {
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (hx * r1 + hy * r2);
		vec3 bn = abs(det) * NORMAL - grad;
		if (dot(bn, bn) > 1e-24) {
			NORMAL = normalize(bn);
		}
	}
	if (sheen > 0.5 || gilt_k > 0.0) {
		// gilt: burnished gold carrying the light it would mirror (brighter facing up, bright at grazing edges, a
		// soft bar of light sliding over it as it turns); enamel: a clear coat's sky sheen at grazing angles, a band
		// of brighter light and the warm dots of the bulbs mirrored in it; a stone: lit from within, facets flashing.
		// The small bright parts fade out with distance (no sparkle far off).
		float g = (sheen > 1.5 && sheen < 2.5) ? 1.0 : gilt_k;
		c = mix(c, vec3(0.93, 0.74, 0.34), gilt_k);
		vec3 nn = normalize(NORMAL);
		vec3 vv = normalize(VIEW);
		vec3 rw = (INV_VIEW_MATRIX * vec4(reflect(-vv, nn), 0.0)).xyz;
		float nv = clamp(dot(nn, vv), 0.0, 1.0);
		float near = smoothstep(34.0, 12.0, dist);
		float above = smoothstep(-0.3, 0.8, rw.y);
		float ring = atan(rw.z, rw.x);
		if (sheen > 2.5) {
			float flash = pow(0.5 + 0.5 * sin(rw.x * 9.0 + rw.y * 7.0 + rw.z * 5.0), 10.0);
			emit += lin(c) * (0.3 + 0.55 * nv) + vec3(0.9, 0.95, 1.0) * flash * 0.8 * near;
		} else {
			vec3 gem = lin(c) * (0.08 + 0.3 * above * above + 0.35 * pow(1.0 - nv, 3.0))
					+ vec3(0.95, 0.85, 0.6) * pow(0.5 + 0.5 * sin(rw.x * 6.0 + rw.z * 4.0 + rw.y * 2.0), 10.0) * above * 0.3 * near;
			emit += gem * g;
			metal = mix(metal, 0.62, g);
			rough = mix(rough, 0.12, g);
			spec = mix(spec, 0.8, g);
			if (sheen > 0.5 && sheen < 1.5) {
				// (Dec 15, the map builder: "still isn't glossy/glazed enough": a thick lacquer mirrors a crisp window of
				// bright sky between the deck and the canopy (hard-edged, as a glaze shows it), the canopy's warm bulbs
				// above it, the dark deck below; strongest at grazing angles but there head-on too)
				if (pearl > 0.5) {
					vec3 irid = 0.5 + 0.5 * cos(6.2831853 * (nv * 1.3 + vec3(0.0, 0.33, 0.67)));
					c = mix(c, c * (0.55 + 0.9 * irid), 0.45);
				}
				float fres = 0.06 + 0.94 * pow(1.0 - nv, 4.0);
				float win = smoothstep(-0.04, 0.04, rw.y) * (1.0 - 0.55 * smoothstep(0.42, 0.5, rw.y));
				float bar = smoothstep(0.06, 0.0, abs(rw.y - 0.22) - 0.07) * (0.6 + 0.4 * sin(ring * 2.0 + 1.0));
				float dots = pow(max(0.0, sin(ring * 12.0)), 40.0) * smoothstep(0.1, 0.02, abs(rw.y - 0.62)) * near;
				emit += vec3(0.85, 0.9, 1.0) * (win * 0.32 * fres + bar * 0.09 * near) + vec3(1.0, 0.9, 0.7) * dots * 0.4;
				rough = mix(rough, 0.35, smoothstep(25.0, 70.0, dist));
			}
		}
	}
	ALBEDO = lin(c);
	ROUGHNESS = clamp(rough, 0.02, 1.0);
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = emit;
	CLEARCOAT = cc;
	CLEARCOAT_ROUGHNESS = mix(0.03, 0.3, smoothstep(25.0, 70.0, dist));
}
"""

static var _shaders := {}
static var mats := {}


# The material: two-sided or not, the piece's colour (null = as built) and how worn its paint is.
static func material(two: bool, tint = null, wear := 0.0) -> ShaderMaterial:
	var key := "%d|%s|%d" % [int(two), (tint as Color).to_html(false) if tint is Color else "-", roundi(wear * 100.0)]
	if mats.has(key):
		return mats[key]
	if not _shaders.has(two):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER % ("disabled" if two else "back"))
		_shaders[two] = sh
	var m := ShaderMaterial.new()
	m.shader = _shaders[two]
	if tint is Color:
		var s: Color = tint   # (a Vector3, not a Color: Godot sends it as it is, as seen; the shader turns it linear)
		m.set_shader_parameter("tint", Vector3(s.r, s.g, s.b))
		m.set_shader_parameter("use_tint", 1.0)
	m.set_shader_parameter("wear", wear)
	mats[key] = m
	return m


# Puts the rides' materials on a mesh instance built from a commit()ed mesh.
static func dress(mi: GeometryInstance3D, mesh: Mesh, tint = null, wear := 0.0) -> void:
	if mesh.has_meta("painted_by"):   # (the belt and the wheel have paint of their own: mover_geo.gd)
		load(mesh.get_meta("painted_by")).put_on(mi, mesh, tint, wear)
		return
	var thin_at: int = mesh.get_meta("thin_surface", -1)
	if mi is MeshInstance3D:
		for i in mesh.get_surface_count():
			(mi as MeshInstance3D).set_surface_override_material(i, material(i == thin_at, tint, wear))
	else:
		mi.material_override = material(false, tint, wear)
