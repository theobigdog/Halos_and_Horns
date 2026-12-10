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
const BRASS := 0.9
const TWIST := 0.8      # barley-twist brass (a carousel pole)
const MIRROR := 0.7
const PICTURE := 0.6    # a painted panel: UV2.y 0 = heaven, 1 = hell
const BULB := 0.5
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


func _v(st: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2) -> void:
	st.set_color(Color(col.r, col.g, col.b, finish))
	st.set_normal(n)
	st.set_uv(uv)
	st.set_uv2(tag)
	st.add_vertex(p)


# One triangle, wound so its front faces the way its normals point. Points are in the part's own space (xf).
func tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3,
		ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO) -> void:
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
	var st := thin if two_sided else solid
	_v(st, a, na, ua)
	_v(st, b, nb, ub)
	_v(st, c, nc, uc)
	if two_sided:
		n_thin += 1
	else:
		n_solid += 1


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, uv_scale := 1.0) -> void:
	tri(a, b, c, n, n, n, Vector2(0, 0), Vector2(uv_scale, 0), Vector2(uv_scale, uv_scale))
	tri(a, c, d, n, n, n, Vector2(0, 0), Vector2(uv_scale, uv_scale), Vector2(0, uv_scale))


# A grid of points (rows of the same length) as a smooth surface. `wrap`: the last column joins the first.
# `closed`: the normals are turned to point away from each row's middle (a lathe, tube, ellipsoid or loft);
# otherwise they are taken as built (an open strip; make it two_sided). A repeated row makes a hard crease.
# `hint`: when given, the normals are turned to point its way on the whole (a flat disc, a sector of a roof).
func grid(rows: Array, wrap: bool, closed := true, flip := false, hint := Vector3.ZERO) -> void:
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
			tri(a, b, c, na, nb, nc, ua, ub, uc)
			tri(a, c, d, na, nc, nd, ua, uc, ud)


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
	if (f > 0.955) {           // enamel paint (LIT: a little light of its own)
		if (f < 0.985) {
			emit = lin(c) * 0.3;
		}
		rough = 0.32 + n3(lp * 37.0) * 0.08;
		painted = true;
	} else if (f > 0.85) {     // polished brass / gilt
		metal = 0.85;
		rough = 0.2 + n3(lp * 23.0) * 0.08;
	} else if (f > 0.75) {     // barley-twist brass: UV.x round, UV.y metres along
		float g = fract(UV.x * 2.0 + UV.y * 3.2);
		float groove = smoothstep(0.08, 0.0, abs(g - 0.5) - 0.32);
		c *= mix(1.0, 0.45, groove);
		height = -groove * 0.4;
		metal = 0.85;
		rough = 0.18 + groove * 0.25;
	} else if (f > 0.65) {     // mirror: bright, a little antique at the edges
		c = mix(c, vec3(0.92, 0.93, 0.95), 0.5);
		metal = 1.0;
		float age = n3(lp * 3.0) * 0.5;   // (a faint, broad haze: spots read as a dalmatian)
		rough = 0.03 + age * 0.06;
		c *= 1.0 - age * 0.12;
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
	ALBEDO = lin(c);
	ROUGHNESS = clamp(rough, 0.02, 1.0);
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = emit;
	if (height != 0.0) {
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(height * 0.004) * r1 + dFdy(height * 0.004) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad);
	}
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
		var sh := Shader.new()
		sh.code = SHADER % ("disabled" if two else "back")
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
	var thin_at: int = mesh.get_meta("thin_surface", -1)
	if mi is MeshInstance3D:
		for i in mesh.get_surface_count():
			(mi as MeshInstance3D).set_surface_override_material(i, material(i == thin_at, tint, wear))
	else:
		mi.material_override = material(false, tint, wear)
