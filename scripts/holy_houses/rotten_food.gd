# The Hellish Market's food (Ted, Dec 18: the jack-o'-lantern faces were flat glowing stickers, the peppers sat in a
# bucket whose material glows, "you can definitely do a better job making stuff look gross and/or rotten").
# Two shaders carry the detail, so a fruit stays under ~100 triangles:
#   own_rot    all the food. Vertex colour = the skin as seen, its alpha = how far gone it is (0 fresh .. 1): soft brown
#              sunken spots, wrinkles, slime, grey-green fur with a pale edge. Each item may carry ONE drawn feature,
#              in a frame of its own: UV + UV2.x = the place in that frame, UV2.y = which:
#              1 a bite, 2 a fish (scales, gill, clouded eye, a torn belly), 3 a split skin, 4 an eyeball
#   own_gourd  the jack-o'-lanterns: the face is cut THROUGH the rind (the view ray is marched through it: cut walls,
#              lit deeper in), with a flame inside that you see move behind the holes as you walk past. UV + UV2.x = the
#              place in the pumpkin (units of its radius), UV2.y = its turn + 8 x its lean in tenths of a radian.
# Everything is in market.gd's raw space (FIT is its F()). No instance uniforms; colours are written as seen and turned
# to linear once, at the end.
extends RefCounted

const FIT := Transform3D(Vector3(0.997022, 0, 0), Vector3(0, 0.992742, 0), Vector3(0, 0, 0.997768), Vector3(-0.009094, 0.019632, 0.024118))

const NOISE := """
shader_type spatial;
varying vec3 vp;
float hh(ivec3 p) {
	uint n = uint(p.x) * 73856093u ^ uint(p.y) * 19349663u ^ uint(p.z) * 83492791u;
	n = (n ^ (n >> 13u)) * 1274126177u;
	n ^= n >> 16u;
	return float(n & 0xffffu) / 65535.0;
}
float vn(vec3 x) {
	vec3 f = floor(x);
	ivec3 i = ivec3(f);
	vec3 u = x - f;
	u = u * u * (3.0 - 2.0 * u);
	return mix(mix(mix(hh(i), hh(i + ivec3(1, 0, 0)), u.x), mix(hh(i + ivec3(0, 1, 0)), hh(i + ivec3(1, 1, 0)), u.x), u.y),
		mix(mix(hh(i + ivec3(0, 0, 1)), hh(i + ivec3(1, 0, 1)), u.x), mix(hh(i + ivec3(0, 1, 1)), hh(i + ivec3(1, 1, 1)), u.x), u.y), u.z);
}
// the rot itself: c the skin, a how far gone; h the height it gives (m), r the roughness
void rot(vec3 p, float a, float fine, inout vec3 c, inout float h, inout float r) {
	float n1 = vn(p * 30.0) * 0.7 + vn(p * 64.0) * 0.3;
	float n2 = vn(p * 95.0 + 7.0);
	float n3 = mix(0.5, vn(p * 420.0), fine);
	c *= 0.72 + 0.5 * n2;
	float s = smoothstep(0.86 - a * 0.42, 0.93 - a * 0.42, n1);
	float ring = s * (1.0 - s) * 4.0;
	c = mix(c, vec3(0.15, 0.075, 0.03) * (0.6 + 0.8 * n2), s * 0.88);
	c = mix(c, vec3(0.46, 0.34, 0.14), ring * 0.4);
	h -= s * 0.004;
	float w = abs(vn(p * vec3(75.0, 48.0, 75.0) + n1 * 4.0) - 0.5) * 2.0;
	h += w * 0.0035 * a;
	c *= 1.0 - 0.45 * a * (1.0 - smoothstep(0.0, 0.25, w));
	r = mix(r, 0.14, smoothstep(0.5, 0.75, vn(p * 24.0 + 90.0)) * a);
	float m = vn(p * 21.0 + 40.0) * 0.75 + vn(p * 55.0 + 11.0) * 0.25 + (n3 - 0.5) * 0.06 + (a - 0.6) * 0.3;
	float mo = smoothstep(0.66, 0.73, m);
	vec3 fur = mix(vec3(0.7, 0.71, 0.6), vec3(0.32, 0.4, 0.27), smoothstep(0.7, 0.8, m)) * (0.7 + 0.5 * n3);
	c = mix(c, fur, mo);
	h += mo * (0.0015 + n3 * 0.0022);
	r = mix(r, 1.0, mo);
}
vec3 bump(vec3 n, vec3 v, float h) {
	vec3 dx = dFdx(v);
	vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, n);
	vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * n - g * smoothstep(9.0, 2.5, -v.z) + n * 1e-9);
}
"""

const ROT := NOISE + """
varying vec4 q;
void vertex() {
	vp = VERTEX;
	q = vec4(UV, UV2);
}
void fragment() {
	vec3 c = COLOR.rgb;
	float a = COLOR.a;
	float h = 0.0;
	float r = 0.5;
	int kind = int(q.w + 0.5);
	float n2 = vn(vp * 140.0);
	float open = 0.0;   // (inside a bite or a split: wet flesh, no fur)
	vec3 flesh = vec3(0.0);
	if (kind == 1 && q.z > -0.9) {
		float an = atan(q.y, q.x);
		float d = length(q.xyz) + 0.05 * abs(sin(an * 3.5 + 0.6)) + (n2 - 0.5) * 0.08;
		open = smoothstep(1.0, 0.95, d);
		flesh = mix(vec3(0.5, 0.3, 0.1), vec3(0.8, 0.66, 0.36), smoothstep(0.35, 0.95, d)) * (0.75 + 0.4 * n2);
		flesh = mix(flesh, vec3(0.3, 0.15, 0.06), smoothstep(0.35, 0.75, vn(vp * 70.0 + 3.0)) * smoothstep(1.0, 0.5, d) * 0.85);
		c *= 1.0 - 0.6 * smoothstep(1.16, 1.0, d) * (1.0 - open);
	} else if (kind == 3 && q.z > 0.0) {
		float wd = 0.26 * (1.0 - q.y * q.y) + (n2 - 0.5) * 0.12;
		float d = abs(q.x + 0.14 * sin(q.y * 5.0)) - wd;
		open = smoothstep(0.02, -0.03, d) * step(abs(q.y), 1.0);
		flesh = mix(vec3(0.5, 0.26, 0.09), vec3(0.2, 0.04, 0.03), smoothstep(-0.03, -0.14, d)) * (0.7 + 0.6 * n2);
		c = mix(c, vec3(0.66, 0.5, 0.3), smoothstep(0.1, 0.02, d) * (1.0 - open) * step(abs(q.y), 1.05) * 0.8);
		h -= open * 0.006;
	} else if (kind == 2) {
		// q.x 0 the snout .. 1 the tail, q.y across its side (-1 belly .. 1 back)
		float bk = smoothstep(-0.5, 0.75, q.y);
		c *= mix(vec3(1.2, 1.16, 0.98), vec3(0.34, 0.44, 0.42), bk);
		vec2 g = vec2(q.x * 30.0, q.y * 6.0);
		g.x += 0.5 * mod(floor(g.y), 2.0);
		vec2 f = fract(g) - vec2(0.15, 0.5);
		float sc = length(f * vec2(1.0, 1.1));
		float body = smoothstep(0.27, 0.3, q.x) * smoothstep(0.93, 0.88, q.x);
		c *= mix(1.0, 0.55 + 0.6 * smoothstep(0.75, 0.35, sc), body);
		h += body * 0.002 * smoothstep(0.75, 0.3, sc);
		r = 0.24;
		float gill = abs(q.x - 0.27 + q.y * q.y * 0.05);
		c = mix(c, vec3(0.3, 0.03, 0.03), smoothstep(0.016, 0.006, gill) * step(abs(q.y), 0.72));
		c = mix(c, vec3(0.1, 0.02, 0.02), smoothstep(0.02, 0.008, abs(q.y + 0.22 - q.x * 0.6)) * step(q.x, 0.1));
		float e = length(vec2((q.x - 0.14) * 7.0, q.y - 0.24));
		c = mix(c, vec3(0.12, 0.1, 0.08), smoothstep(0.31, 0.27, e));
		c = mix(c, mix(vec3(0.58, 0.58, 0.48), vec3(0.2, 0.22, 0.22), smoothstep(0.15, 0.08, e)), smoothstep(0.25, 0.21, e));
		h += 0.005 * smoothstep(0.28, 0.1, e);
		a *= smoothstep(0.2, 0.3, e) * 0.8;
		// the belly torn open on ribs
		float t = length(vec2((q.x - 0.5) * 5.5, (q.y + 0.4) * 1.9)) + (n2 - 0.5) * 0.35;
		open = smoothstep(1.0, 0.92, t) * step(0.0, q.z) * step(0.55, COLOR.a);
		float rb = smoothstep(0.34, 0.2, abs(fract(q.x * 26.0 + q.y * 1.2) - 0.5));
		flesh = mix(vec3(0.24, 0.02, 0.03), vec3(0.56, 0.42, 0.3), rb);
		h += open * (rb * 0.004 - 0.004);
	} else if (kind == 4) {
		vec3 u = normalize(q.xyz);
		float d = acos(clamp(u.z, -1.0, 1.0));
		float an = atan(u.y, u.x);
		float v = abs(vn(vec3(u.xy * 4.0, d * 2.0) + vp * 20.0) - 0.5) + abs(vn(vp * 110.0) - 0.5) * 0.35;
		vec3 w = mix(vec3(0.85, 0.8, 0.62), vec3(0.7, 0.45, 0.35), smoothstep(1.2, 2.6, d));
		w = mix(w, vec3(0.55, 0.06, 0.04), smoothstep(0.09, 0.02, v) * smoothstep(0.6, 1.1, d));
		vec3 ir = c * (0.7 + 0.6 * abs(sin(an * 11.0 + d * 6.0)));
		w = mix(w, ir, smoothstep(0.62, 0.57, d));
		w = mix(w, ir * 0.25, smoothstep(0.05, 0.0, abs(d - 0.6)));
		c = mix(w, vec3(0.015), smoothstep(0.27, 0.23, d));
		r = 0.12;
		a = 0.0;
	}
	if (a > 0.01) {
		rot(vp, a, smoothstep(3.5, 0.9, -VERTEX.z), c, h, r);
	}
	c = mix(c, flesh, open);
	r = mix(r, 0.2, open);
	NORMAL = bump(NORMAL, VERTEX, h);
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = r;
	SPECULAR = 0.45;
}
"""

const GOURD := NOISE + """
varying vec3 lp;
varying vec3 ld;
varying float ya;
void vertex() {
	vp = VERTEX;
	lp = vec3(UV, UV2.x);
	float tl = floor(UV2.y / 8.0) * 0.1;
	ya = UV2.y - floor(UV2.y / 8.0) * 8.0;
	vec3 f0 = vec3(cos(ya), 0.0, sin(ya));
	vec3 sd = vec3(sin(ya), 0.0, -cos(ya));
	vec3 fw = f0 * cos(tl) + vec3(0.0, sin(tl), 0.0);
	vec3 up = vec3(0.0, cos(tl), 0.0) - f0 * sin(tl);
	vec3 cam = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 d = VERTEX - cam;
	ld = vec3(dot(d, sd), dot(d, up), dot(d, fw));
}
// the face, below 0 inside a hole (units of the pumpkin's radius)
float face(vec2 p) {
	vec2 e = vec2(abs(p.x) - 0.35, p.y - 0.17);
	float d = max(max(-(e.y + 0.11), (e.y - 0.06 - 0.6 * e.x) * 0.86), abs(e.x) - 0.18);
	float n = max(-(p.y + 0.13), (p.y + 0.02) * 0.5 + abs(p.x) * 0.86 - 0.03);
	d = min(d, n);
	float x = abs(p.x);
	float y = p.y + 0.4 - 0.5 * x * x;
	float m = max(x - 0.62, abs(y) - 0.125 + 0.1 * smoothstep(0.35, 0.62, x));
	float t1 = max(abs(x - 0.2) - 0.06, 0.02 - y);
	float t2 = max(min(x, abs(x - 0.4)) - 0.055, y + 0.02);
	m = max(m, -min(t1, t2));
	return min(d, m);
}
float rho(vec3 p) {
	return length(p * vec3(1.0, 1.32, 1.0));
}
void fragment() {
	vec3 c = COLOR.rgb;
	float a = COLOR.a;
	float h = 0.0;
	float r = 0.5;
	float an = atan(lp.z, lp.x);
	float rib = 1.0 - abs(fract(an * 8.0 / 6.28318) - 0.5) * 2.0;   // (1 on a lobe, 0 in the crease between two)
	c *= 0.45 + 0.55 * smoothstep(0.0, 0.55, rib);
	h += 0.006 * smoothstep(0.0, 0.6, rib);
	float m = lp.z > 0.1 ? face(lp.xy) : 1.0;
	rot(vp, a * smoothstep(0.0, 0.16, m), smoothstep(3.5, 0.9, -VERTEX.z), c, h, r);
	vec3 em = vec3(0.0);
	float fl = 0.85 + 0.15 * sin(TIME * 7.0 + ya * 5.0) * sin(TIME * 4.3 + ya) + 0.1 * sin(TIME * 13.0 + ya * 9.0);
	if (m < 0.0) {
		vec3 d = normalize(ld);
		float r0 = rho(lp);
		float th = 0.17;
		float wall = -1.0;
		vec3 p = lp;
		for (int i = 0; i < 20; i++) {
			p += d * 0.022;
			float dp = r0 - rho(p);
			if (dp > th) {
				break;
			}
			if (face(p.xy) > 0.0) {
				wall = clamp(dp / th, 0.0, 1.0);
				break;
			}
		}
		h = 0.0;
		if (wall >= 0.0) {
			// the cut through the rind: pale flesh, the light off the flame on its inner half
			c = mix(vec3(0.86, 0.6, 0.26), vec3(0.95, 0.5, 0.14), wall) * (0.75 + 0.35 * vn(vp * 190.0));
			c = mix(c, vec3(0.25, 0.14, 0.05), smoothstep(0.65, 0.8, vn(vp * 60.0 + 5.0)) * 0.6);
			em = vec3(1.0, 0.36, 0.05) * pow(abs(wall), 2.0) * 0.6 * fl;
			r = 0.6;
		} else {
			vec3 f = vec3(0.0, -0.2, 0.05);
			vec3 cp = p + d * max(dot(f - p, d), 0.0);
			vec3 v = cp - f;
			v.y *= v.y > 0.0 ? 0.42 : 1.3;
			float g = exp(-dot(v, v) * 60.0);
			float w = exp(-length(cp - f) * 2.6);
			c = vec3(0.12, 0.04, 0.01);
			em = (vec3(1.0, 0.2, 0.02) * (0.04 + 0.75 * w * w) + vec3(1.0, 0.5, 0.1) * g * 1.9) * fl;
			r = 1.0;
		}
	} else {
		// the rind round a hole: a pale knife edge, soot over it, a little light coming through
		c = mix(c, vec3(0.1, 0.06, 0.04), smoothstep(0.1, 0.02, face(lp.xy - vec2(0.0, 0.05))) * step(0.1, lp.z) * 0.6);
		c = mix(c, vec3(0.8, 0.56, 0.27), smoothstep(0.022, 0.008, m));
		em = vec3(1.0, 0.25, 0.03) * exp(-m * 16.0) * 0.1 * fl;
	}
	NORMAL = bump(NORMAL, VERTEX, h);
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	EMISSION = em;
	ROUGHNESS = r;
	SPECULAR = 0.35;
}
"""

static var _mats := {}


static func material(bucket: String) -> Material:
	if not _mats.has(bucket):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(GOURD if bucket == "own_gourd" else ROT)
		var m := ShaderMaterial.new()
		m.shader = sh
		_mats[bucket] = m
	return _mats[bucket]


# ---------------------------------------------------------------- the builder

# The feature of what is being built: its frame's inverse, its kind (see the top).
static var _fr := Transform3D()
static var _kind := 0.0
# where a fly could sit: [place, up]
static var perches := []


static func _vert(st: SurfaceTool, p: Vector3, c: Color) -> void:
	var q := _fr * p
	st.set_color(c)
	st.set_uv(Vector2(q.x, q.y))
	st.set_uv2(Vector2(q.z, _kind))
	st.add_vertex(FIT * p)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, out: Vector3) -> void:
	_vert(st, a, ca)
	if (b - a).cross(c - a).dot(out) > 0.0:
		_vert(st, c, cc)
		_vert(st, b, cb)
	else:
		_vert(st, b, cb)
		_vert(st, c, cc)


# Rings of the same number of points joined up, closed to a point at both ends (p0, p1). cols: a colour a ring.
static func _loft(k, st: SurfaceTool, p0: Vector3, rings: Array, p1: Vector3, cols: Array) -> void:
	k.grp(st)
	var mid := []
	for R: Array in rings:
		var m := Vector3.ZERO
		for p: Vector3 in R:
			m += p
		mid.append(m / R.size())
	var last := rings.size() - 1
	var n: int = rings[0].size()
	var whole := ((mid[last] as Vector3) - (mid[0] as Vector3)).normalized()
	var ax := []   # (which way it runs at each step; two rings on one level: the way the whole does)
	for i in last:
		var d := (mid[i + 1] as Vector3) - (mid[i] as Vector3)
		ax.append(d.normalized() if d.length() > 0.0015 else whole)
	# (Dec 20: every face wound the same way round the rings, the way most faces' outward guess says, instead of each
	# face by its own guess: a bite or a bent stalk tipped single faces past the guess and turned them inside out)
	var tris := []
	var vote := 0
	for j in n:
		var j1 := (j + 1) % n
		tris.append([p0, rings[0][j1], rings[0][j], cols[0], cols[0], cols[0], -(ax[0] as Vector3)])
		tris.append([p1, rings[last][j], rings[last][j1], cols[last], cols[last], cols[last], ax[last - 1]])
		for i in last:
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i][j1]
			var c: Vector3 = rings[i + 1][j1]
			var d: Vector3 = rings[i + 1][j]
			var m0: Vector3 = mid[i]
			var m1: Vector3 = mid[i + 1]
			var o := ((a + b + c + d) * 0.25 - (m0 + m1) * 0.5).normalized() * (m1 - m0).length() - (ax[i] as Vector3) * (d.distance_to(m1) - a.distance_to(m0))
			tris.append([a, b, c, cols[i], cols[i], cols[i + 1], o])
			tris.append([a, c, d, cols[i], cols[i + 1], cols[i + 1], o])
	for t: Array in tris:
		var s := ((t[1] as Vector3) - (t[0] as Vector3)).cross((t[2] as Vector3) - (t[0] as Vector3)).dot(t[6])
		vote += -1 if s > 0.0 else (1 if s < 0.0 else 0)
	for t: Array in tris:
		_vert(st, t[0], t[3])
		if vote >= 0:
			_vert(st, t[1], t[4])
			_vert(st, t[2], t[5])
		else:
			_vert(st, t[2], t[5])
			_vert(st, t[1], t[4])


# A turned body: prof [[radius, height] ...] without its closing points (bot, top heights), through xf (its y the axis);
# bend(p, a): moves a point (local, in metres).
# ends(p): moves the two closing points (local), so a bite over the top takes the point with it.
static func _turn(k, st: SurfaceTool, xf: Transform3D, prof: Array, bot: float, top: float, r: float, h: float, n: int, cols: Array, bend := Callable(), ends := Callable()) -> void:
	var rings := []
	for e: Array in prof:
		var ring := []
		for j in n:
			var a := TAU * j / n
			var p := Vector3(cos(a) * float(e[0]) * r, float(e[1]) * h, sin(a) * float(e[0]) * r)
			ring.append(xf * ((bend.call(p, a) as Vector3) if bend.is_valid() else p))
		rings.append(ring)
	var p0 := Vector3(0, bot * h, 0)
	var p1 := Vector3(0, top * h, 0)
	if ends.is_valid():
		p0 = ends.call(p0)
		p1 = ends.call(p1)
	_loft(k, st, xf * p0, rings, xf * p1, cols)


# A bent rod of n sides, its radius at each point.
static func _rod(k, st: SurfaceTool, pts: Array, rad: Array, col: Color, n := 4) -> void:
	var rings := []
	var cols := []
	var last := pts.size() - 1
	var u := Vector3.ZERO
	for i in pts.size():
		var tg := ((pts[mini(i + 1, last)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var cand := tg.cross(Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT).normalized()
		# (Dec 20: where the reference flips from UP to RIGHT (a stalk rising steeply, then hooking over) the ring turned a
		# quarter turn between two points and the rod's sides twisted inside out: carry the last ring's side on instead)
		if i > 0:
			var carried := (u - tg * u.dot(tg)).normalized()
			if cand.dot(carried) < 0.9:
				cand = carried
		u = cand
		var w := tg.cross(u)
		var ring := []
		for j in n:
			var a := TAU * j / n
			ring.append((pts[i] as Vector3) + (u * cos(a) + w * sin(a)) * float(rad[i]))
		rings.append(ring)
		cols.append(col)
	_loft(k, st, pts[0], rings, pts[last], cols)


static func _plain() -> void:
	_kind = 0.0
	_fr = Transform3D()


# A frame whose z is `out`, sized s, at c.
static func _frame(kind: int, c: Vector3, out: Vector3, s: Vector3, roll := 0.0) -> void:
	var z := out.normalized()
	var x := z.cross(Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).normalized().rotated(z, roll)
	_kind = kind
	_fr = Transform3D(Basis(x * s.x, z.cross(x) * s.y, z * s.z), c).affine_inverse()


static func _pose(rng: RandomNumberGenerator, tip: float) -> Basis:
	return Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-tip, tip)) * Basis(Vector3.BACK, rng.randf_range(-tip, tip))


# ---------------------------------------------------------------- the food

# what: 0 as it comes, 1 bitten, 3 split (both toward `face`)
static func apple(k, at: Vector3, r: float, rng: RandomNumberGenerator, face := Vector3(0, 0.8, 0.6), squash := 1.0, what := -1) -> void:
	var st: SurfaceTool = k.st("own_rot")
	var b := _pose(rng, 0.55)
	var h := r * 1.75 * squash
	var xf := Transform3D(b, at - b.y * h * 0.5)
	var col: Color = [Color(0.5, 0.1, 0.06), Color(0.56, 0.36, 0.08), Color(0.34, 0.36, 0.1), Color(0.42, 0.16, 0.07)][rng.randi() % 4]
	col.a = rng.randf_range(0.45, 0.95)
	if what < 0:
		what = [0, 1, 3][rng.randi() % 3]
	var out := (face + Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.3, 0.3))).normalized()
	var c := at + out * r * 0.98
	var R := r * 0.62
	_plain()
	if what == 1:
		_frame(1, c, out, Vector3.ONE * R, rng.randf() * TAU)
	elif what == 3:
		_frame(3, at, out, Vector3(r * 0.9, r * 0.95, r), rng.randf_range(-0.5, 0.5))
	var dent := rng.randf() * TAU
	var lc := xf.affine_inverse() * c
	var lo := b.inverse() * out
	var bite := func(p: Vector3) -> Vector3:
		if what == 1:
			var d := (p - lc).length()
			if d < R:
				p -= lo * sqrt(R * R - d * d) * 0.75
		return p
	var dented := func(p: Vector3, a: float) -> Vector3:
		var v := (p - Vector3(0, h * 0.5, 0))
		v *= 1.0 - 0.16 * maxf(0.0, cos(a - dent)) - 0.05 * cos(a * 3.0 + dent)
		return v + Vector3(0, h * 0.5, 0)
	var bend := func(p: Vector3, a: float) -> Vector3:
		return bite.call(dented.call(p, a))
	# (Dec 20: the stalk's well moves with the top ring (ends: the ring's mean shift by the bite): a bite over the top
	# used to push the top ring past the well's point and turn the well inside out)
	var shift := Vector3.ZERO
	for j in 8:
		var a := TAU * j / 8
		var q := dented.call(Vector3(cos(a) * 0.26 * r, 0.94 * h, sin(a) * 0.26 * r), a) as Vector3
		shift += ((bite.call(q) as Vector3) - q) / 8.0
	var ends := func(p: Vector3) -> Vector3: return p + shift if p.y > h * 0.5 else bite.call(p)
	_turn(k, st, xf, [[0.62, 0.0], [0.97, 0.3], [0.98, 0.62], [0.68, 0.93], [0.26, 0.94]], 0.08, 0.8, r, h, 8, [col, col, col, col, col.darkened(0.45)], bend, ends)
	_plain()
	var tp := xf * (Vector3(0, h * 0.8, 0) + shift)
	_rod(k, st, [tp, tp + b.y * r * 0.5 + b.x * r * 0.12], [r * 0.06, r * 0.09], Color(0.16, 0.1, 0.05, 0.1), 3)
	perches.append([at + Vector3(0, h * 0.5, 0), Vector3.UP])


static func plum(k, at: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	var b := _pose(rng, 1.2)
	var h := r * 1.9
	var col: Color = [Color(0.24, 0.07, 0.2), Color(0.3, 0.09, 0.14), Color(0.19, 0.1, 0.25)][rng.randi() % 3]
	col.a = rng.randf_range(0.5, 1.0)
	_plain()
	if rng.randf() < 0.3:
		_frame(3, at, Vector3(rng.randf_range(-0.4, 0.4), 0.8, 0.6), Vector3(r, r * 1.05, r), rng.randf() * TAU)
	var ph := rng.randf() * TAU
	_turn(k, k.st("own_rot"), Transform3D(b, at - b.y * h * 0.5), [[0.66, 0.1], [1.0, 0.42], [0.9, 0.74], [0.42, 0.96]], 0.0, 0.94, r, h, 7, [col, col, col, col.darkened(0.2)],
		func(p: Vector3, a: float) -> Vector3: return p * Vector3(1.0 - 0.14 * maxf(0.0, cos(a - ph)), 1.0, 1.0 - 0.1 * maxf(0.0, sin(a - ph))))
	_plain()
	perches.append([at + Vector3(0, r * 0.9, 0), Vector3.UP])


# A chilli: broad shoulders under a green cap, the pod tapering to a curled tip. d: stalk to tip.
static func pepper(k, at: Vector3, r: float, rng: RandomNumberGenerator, d: Vector3, n := 5) -> void:
	_plain()
	var st: SurfaceTool = k.st("own_rot")
	var L := r * 5.2
	var side := d.cross(Vector3.UP).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	side = (side * (1.0 if rng.randf() < 0.5 else -1.0) + Vector3.DOWN * 0.15).normalized()
	var curl := rng.randf_range(0.15, 0.4)
	var col: Color = [Color(0.62, 0.05, 0.03), Color(0.5, 0.03, 0.04), Color(0.62, 0.2, 0.04), Color(0.27, 0.32, 0.07)][[0, 0, 1, 1, 2, 3][rng.randi() % 6]]
	col.a = rng.randf_range(0.2, 0.75)
	var tip := col.darkened(0.6)
	tip.a = col.a
	var rad := [0.6, 1.0, 0.88, 0.62, 0.3]
	var rings := []
	var cols := [col, col, col, col.lerp(tip, 0.4), tip]
	var P := func(t: float) -> Vector3: return at + d * (t - 0.5) * L + side * curl * L * t * t
	for i in 5:
		var t: float = [0.0, 0.12, 0.4, 0.7, 0.9][i]
		var p: Vector3 = P.call(t)
		var tg := ((P.call(t + 0.05) as Vector3) - (P.call(t - 0.05) as Vector3)).normalized()
		var u := tg.cross(Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT).normalized()
		var w := tg.cross(u)
		var ring := []
		for j in n:
			var a := TAU * j / n
			ring.append(p + (u * cos(a) + w * sin(a)) * r * float(rad[i]) * (1.0 + 0.1 * cos(a * 2.0)))
		rings.append(ring)
	_loft(k, st, P.call(-0.015), rings, (P.call(1.06) as Vector3) + Vector3.UP * r * 0.15, cols)
	# the cap, its points down the shoulders, and the stalk
	var g := Color(0.2, 0.25, 0.07, 0.3)
	var m: Vector3 = P.call(0.0)
	var top := m - d * r * 0.28
	k.grp(st)
	for j in n:
		var a: Vector3 = rings[0][j]
		var b: Vector3 = rings[0][(j + 1) % n]
		_tri(st, top, m + (a - m) * 1.14, m + (b - m) * 1.14, g, g, g, a + b - m * 2.0 - d * r)
	_rod(k, st, [top + d * r * 0.1, top - d * r * 1.2 + Vector3.UP * r * 0.5], [r * 0.2, r * 0.18], Color(0.26, 0.28, 0.1, 0.2), 3)
	perches.append([at + Vector3(0, r, 0), Vector3.UP])


# A jack-o'-lantern on its foot at `at`, looking along `face` (level), leaning back `lean` tenths of a radian.
static func gourd(k, at: Vector3, r: float, rng: RandomNumberGenerator, face: Vector3, lean := 0) -> void:
	var st: SurfaceTool = k.st("own_gourd")
	var ya := fposmod(atan2(face.z, face.x), TAU)
	var tl := lean * 0.1
	var f0 := Vector3(cos(ya), 0, sin(ya))
	var sd := Vector3(sin(ya), 0, -cos(ya))
	var fw := f0 * cos(tl) + Vector3.UP * sin(tl)
	var up := Vector3.UP * cos(tl) - f0 * sin(tl)
	var h := r * 1.52
	var c := at + Vector3.UP * h * 0.5
	var B := Basis(sd, up, fw)
	_fr = Transform3D(B * Basis.from_scale(Vector3.ONE * r), c).affine_inverse()
	_kind = ya + 8.0 * lean
	var col: Color = [Color(0.78, 0.34, 0.05), Color(0.7, 0.42, 0.1), Color(0.5, 0.45, 0.2)][[0, 0, 1, 2][rng.randi() % 4]]
	col.a = rng.randf_range(0.35, 0.75)
	var n := 16
	var rings := []
	var cols := []
	for e: Array in [[0.62, 0.02], [0.93, 0.2], [1.0, 0.46], [0.93, 0.72], [0.62, 0.95], [0.2, 0.95]]:
		var ring := []
		for j in n:
			var a := TAU * j / n
			var rr := float(e[0]) * r * (1.0 - 0.07 * (1 - j % 2))
			ring.append(c + B * Vector3(cos(a) * rr, (float(e[1]) - 0.5) * h, sin(a) * rr))
		rings.append(ring)
		cols.append(col if float(e[0]) > 0.3 else col.darkened(0.4))
	_loft(k, st, c - up * h * 0.46, rings, c + up * h * 0.36, cols)
	_plain()
	var top := c + up * h * 0.38
	_rod(k, k.st("own_rot"), [top, top + up * r * 0.28, top + up * r * 0.46 + sd * r * 0.16, top + up * r * 0.44 + sd * r * 0.34], [r * 0.15, r * 0.085, r * 0.08, r * 0.11], Color(0.27, 0.25, 0.1, 0.35), 5)
	perches.append([c + up * h * 0.45 - sd * r * 0.5, up])


# A fish on its side: from its snout along d, the belly toward `belly`, L long. bare: only head, spine, ribs and tail.
static func fish(k, at: Vector3, d: Vector3, belly: Vector3, L: float, rng: RandomNumberGenerator, bare := false) -> void:
	var st: SurfaceTool = k.st("own_rot")
	d = d.normalized()
	var y := (-belly - d * d.dot(-belly)).normalized()
	var up := d.cross(y)
	if up.y < 0.0:
		up = -up
	var H := L * 0.16
	var col: Color = [Color(0.46, 0.5, 0.46), Color(0.42, 0.47, 0.36), Color(0.5, 0.46, 0.4)][rng.randi() % 3]
	col.a = rng.randf_range(0.35, 0.7)
	_kind = 2.0
	_fr = Transform3D(Basis(d * L, y * H, up * H), at).affine_inverse()
	var sag := rng.randf_range(-0.05, 0.05) * L
	var P := func(t: float) -> Vector3: return at + d * t * L + y * sag * sin(t * 3.0)
	var secs := [[0.015, 0.16], [0.09, 0.52], [0.24, 0.92], [0.42, 1.0], [0.62, 0.74], [0.8, 0.34], [0.9, 0.2]]
	if bare:
		secs = secs.slice(0, 3)
	var rings := []
	var cols := []
	for e: Array in secs:
		var ring := []
		for j in 8:
			var a := TAU * j / 8
			ring.append((P.call(e[0]) as Vector3) + (y * cos(a) + up * sin(a) * 0.45) * H * float(e[1]))
		rings.append(ring)
		cols.append(col)
	_loft(k, st, P.call(0.0), rings, P.call(0.27 if bare else 0.93), cols)
	_plain()
	# fins and tail (both sides)
	var fc := col.darkened(0.35)
	fc.a = 0.5
	var bone := Color(0.78, 0.71, 0.54, 0.25)
	# (Dec 20: both sides on the same corners, each its own smoothing group: a closed card; two sheets 2 mm apart left
	# open rims to look between them into their backs)
	var sheet := func(a: Vector3, b: Vector3, c: Vector3, cc: Color) -> void:
		k.grp(st)
		_tri(st, a, b, c, cc, cc.darkened(0.25), cc.darkened(0.25), up)
		k.grp(st)
		_tri(st, a, b, c, cc, cc.darkened(0.25), cc.darkened(0.25), -up)
	var tb: Vector3 = P.call(0.87)
	for sg: float in [-1.0, 1.0]:
		sheet.call(tb, tb + d * L * 0.2 + y * sg * H * 1.05, tb + d * L * 0.1 + y * sg * H * 0.1, bone if bare else fc)
	if bare:
		_rod(k, st, [P.call(0.24), P.call(0.6), P.call(0.9)], [L * 0.016, L * 0.013, L * 0.009], bone, 4)
		for i in 7:
			var t := 0.33 + i * 0.075
			var ln := H * (1.0 - i * 0.1)
			for sg: float in [-1.0, 1.0]:
				_rod(k, st, [P.call(t), (P.call(t + 0.06) as Vector3) + y * sg * ln], [L * 0.009, L * 0.004], bone, 3)
	else:
		sheet.call((P.call(0.34) as Vector3) + y * H * 0.8, (P.call(0.5) as Vector3) + y * H * 1.45, (P.call(0.66) as Vector3) + y * H * 0.55, fc)
		sheet.call((P.call(0.3) as Vector3) + up * H * 0.44, (P.call(0.46) as Vector3) - y * H * 0.1 + up * H * 0.55, (P.call(0.42) as Vector3) - y * H * 0.5 + up * H * 0.5, fc)
	perches.append([(P.call(0.36) as Vector3) + up * H * 0.45, Vector3.UP])


# A joint of meat gone green, its bone sticking out with two knuckles. d: meat to bone.
static func haunch(k, at: Vector3, r: float, rng: RandomNumberGenerator, d: Vector3) -> void:
	var st: SurfaceTool = k.st("own_rot")
	d = d.normalized()
	var x := d.cross(Vector3.UP).normalized()
	var b := Basis(x, d, x.cross(d))
	var h := r * 2.7
	var col: Color = [Color(0.45, 0.1, 0.08), Color(0.4, 0.16, 0.1), Color(0.36, 0.2, 0.1)][rng.randi() % 3]
	col.a = rng.randf_range(0.5, 0.85)
	var fat := Color(0.66, 0.54, 0.33, 0.5)
	var xf := Transform3D(b, at - d * h * 0.4)
	_frame(3, at, Vector3(rng.randf_range(-0.5, 0.5), 1, 0.4), Vector3(r * 0.8, r * 1.1, r), rng.randf() * TAU)
	_turn(k, st, xf, [[0.55, 0.02], [0.97, 0.2], [1.0, 0.45], [0.68, 0.7], [0.36, 0.88], [0.27, 0.97]], 0.0, 0.94, r, h, 9, [fat, col, col, col, fat.lerp(col, 0.4), fat])
	_plain()
	var bone := Color(0.76, 0.68, 0.5, 0.2)
	var e := xf * Vector3(0, h * 1.36, 0)
	_rod(k, st, [xf * Vector3(0, h * 0.86, 0), xf * Vector3(0, h * 1.1, 0), e], [r * 0.17, r * 0.14, r * 0.2], bone, 6)
	for sg: float in [-1.0, 1.0]:
		_turn(k, st, Transform3D(b, e + b.x * sg * r * 0.14 - d * r * 0.1), [[0.8, 0.2], [0.95, 0.6]], 0.0, 1.0, r * 0.24, r * 0.4, 6, [bone, bone])
	perches.append([at + Vector3.UP * r * 0.95, Vector3.UP])


static func eye(k, c: Vector3, r: float, look: Vector3, rng: RandomNumberGenerator) -> void:
	var iris: Color = [Color(0.75, 0.5, 0.05), Color(0.6, 0.1, 0.04), Color(0.3, 0.5, 0.12), Color(0.25, 0.4, 0.55)][rng.randi() % 4]
	_frame(4, c, look, Vector3.ONE * r)
	_turn(k, k.st("own_rot"), Transform3D(Basis(), c - Vector3.UP * r), [[0.66, 0.125], [1.0, 0.42], [0.86, 0.76]], 0.0, 1.0, r, r * 2.0, 9, [iris, iris, iris])
	_plain()
	perches.append([c + Vector3.UP * r, Vector3.UP])


# A loaf burnt black and gone mouldy, its crust split along the top. b: its long way is b.x.
static func loaf(k, at: Vector3, r: float, rng: RandomNumberGenerator, b: Basis) -> void:
	var h := r * 1.0
	var col := Color(0.25, 0.14, 0.07).lerp(Color(0.12, 0.08, 0.06), rng.randf())
	col.a = rng.randf_range(0.5, 0.9)
	_kind = 3.0
	_fr = Transform3D(Basis(b.z * r * 0.9, b.x * r * 1.25, b.y * r), at).affine_inverse()
	_turn(k, k.st("own_rot"), Transform3D(b * Basis.from_scale(Vector3(1.5, 1, 1)), at - b.y * h * 0.45), [[0.9, 0.0], [1.0, 0.25], [0.88, 0.62], [0.5, 0.93]], 0.0, 1.0, r, h, 10, [col.darkened(0.3), col, col, col.darkened(0.2)])
	_plain()
	perches.append([at + Vector3(0, h * 0.55, 0), Vector3.UP])


# ---------------------------------------------------------------- what comes with it

# A fly at rest on p: a body, its wings folded back.
static func fly(k, p: Vector3, up: Vector3, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("own_fly")
	_plain()
	var s := rng.randf_range(0.0085, 0.0115)
	var yaw := rng.randf() * TAU
	var f := up.cross(Vector3(cos(yaw), 0.1, sin(yaw))).normalized()
	var x := up.cross(f)
	var c := p + up * s * 0.75
	var dk := Color(0.04, 0.045, 0.05)
	var gr := Color(0.07, 0.12, 0.1)
	k.grp(st)
	var mid := [c + x * s * 0.6, c + up * s * 0.6, c - x * s * 0.6, c - up * s * 0.5]
	for j in 4:
		var a: Vector3 = mid[j]
		var b: Vector3 = mid[(j + 1) % 4]
		_tri(st, c + f * s * 1.2, a, b, Color(0.25, 0.04, 0.03), dk, dk, a + b - c * 2.0 + f * s)
		_tri(st, c - f * s * 1.5, a, b, gr, gr, gr, a + b - c * 2.0 - f * s)
	var w := Color(0.2, 0.2, 0.19)
	for sg: float in [-1.0, 1.0]:
		var r0 := c + up * s * 0.66 + f * s * 0.3
		# (Dec 20: an underside on the same corners, its own smoothing group: a closed card, no open rim)
		for o: Vector3 in [up, -up]:
			k.grp(st)
			_tri(st, r0, r0 - f * s * 2.4 + x * sg * s * 0.3, r0 - f * s * 1.9 + x * sg * s * 1.5 - up * s * 0.2, w, w, w, o)


static func maggot(k, p: Vector3, rng: RandomNumberGenerator, s := 1.0) -> void:
	_plain()
	var a := rng.randf() * TAU
	var d := Vector3(cos(a), 0, sin(a)) * 0.013 * s
	var x := Vector3(-d.z, 0, d.x) * rng.randf_range(-0.9, 0.9)
	_rod(k, k.st("own_rot"), [p - d, p + x + Vector3.UP * 0.005 * s, p + d], [0.0045 * s, 0.0068 * s, 0.004 * s], Color(0.9, 0.84, 0.64, 0.02), 5)


# A fat worm standing out of p.
static func worm(k, p: Vector3, out: Vector3) -> void:
	_plain()
	var x := out.cross(Vector3(0.3, 0.2, 1)).normalized()
	_rod(k, k.st("own_rot"), [p - out * 0.01, p + out * 0.03, p + out * 0.055 + x * 0.018, p + out * 0.05 + x * 0.045, p + out * 0.03 + x * 0.058], [0.0075, 0.0085, 0.008, 0.0075, 0.005], Color(0.72, 0.4, 0.36, 0.05), 5)


# ---------------------------------------------------------------- a bin

const SPECS := {
	"apple": {"r": 0.077, "n": 4, "top": 4, "bed": Color(0.13, 0.07, 0.03, 0.5), "flies": 5},
	"plum": {"r": 0.062, "n": 4, "top": 6, "bed": Color(0.14, 0.05, 0.09, 0.5), "flies": 4},
	"pepper": {"r": 0.036, "n": 4, "top": 6, "bed": Color(0.17, 0.05, 0.03, 0.45), "flies": 2},
	"gourd": {"r": 0.145, "n": 2, "top": 0, "bed": Color(0.2, 0.15, 0.07, 0.5), "flies": 2},
	"fish": {"r": 0.05, "n": 0, "top": 0, "bed": Color(0.2, 0.22, 0.17, 0.4), "flies": 6},
	"meat": {"r": 0.078, "n": 0, "top": 0, "bed": Color(0.2, 0.045, 0.035, 0.4), "flies": 7},
	"eye": {"r": 0.056, "n": 4, "top": 4, "bed": Color(0.3, 0.05, 0.04, 0.4), "flies": 2},
}


# Fill one bin: fm the middle of its floor, yaw its turn, inner its inside, hgt its sides. Returns its top middle.
static func fill(k, kind: String, fm: Vector3, yaw: float, inner: Vector2, hgt: float, rng: RandomNumberGenerator) -> Vector3:
	var b := Basis(Vector3.UP, yaw)
	var spec: Dictionary = SPECS[kind]
	var r: float = spec["r"]
	var base := hgt - r * (1.15 if kind != "gourd" else 0.75)
	_plain()
	var st: SurfaceTool = k.st("own_rot")
	var bed := func(u: float, v: float) -> Vector3:
		return fm + b * Vector3(u * inner.x * 0.5, base + r * 0.7 * (1.0 - u * u) * (1.0 - v * v), v * inner.y * 0.5)
	k.grp(st)
	var bc: Color = spec["bed"]
	for i in 4:
		for j in 4:
			var u0 := i * 0.5 - 1.0
			var v0 := j * 0.5 - 1.0
			_tri(st, bed.call(u0, v0), bed.call(u0 + 0.5, v0), bed.call(u0 + 0.5, v0 + 0.5), bc, bc, bc, Vector3.UP)
			_tri(st, bed.call(u0, v0), bed.call(u0 + 0.5, v0 + 0.5), bed.call(u0, v0 + 0.5), bc, bc, bc, Vector3.UP)
	# (Dec 20: its underside, flat on its rim, as a raised bin's slats show it from below: 16 triangles)
	k.grp(st)
	var rim := []
	for i in 4:
		rim.append(Vector2(i * 0.5 - 1.0, -1.0))
	for i in 4:
		rim.append(Vector2(1.0, i * 0.5 - 1.0))
	for i in 4:
		rim.append(Vector2(1.0 - i * 0.5, 1.0))
	for i in 4:
		rim.append(Vector2(-1.0, 1.0 - i * 0.5))
	var mid := fm + Vector3.UP * base
	for i in 16:
		var e0: Vector2 = rim[i]
		var e1: Vector2 = rim[(i + 1) % 16]
		_tri(st, mid, bed.call(e0.x, e0.y), bed.call(e1.x, e1.y), bc, bc, bc, Vector3.DOWN)
	perches = []
	var front := b.z
	if kind == "fish":
		for i in 5:
			var x := (i - 2) * 0.122
			var sg := 1.0 if i % 2 == 0 else -1.0
			var dd := b * Vector3(rng.randf_range(-0.08, 0.08), 0, -sg)
			fish(k, (bed.call(x * 2.0 / inner.x, 0.0) as Vector3) + Vector3.UP * (0.018 + 0.006 * (i % 2)) + b * Vector3(0, 0, sg * 0.275), dd, b * Vector3(1, 0, 0), 0.5, rng)
		fish(k, fm + b * Vector3(-0.24, base + r * 0.7 + 0.07, 0.17), b * Vector3(1, 0, -0.5), front, 0.46, rng, true)
	elif kind == "meat":
		for e: Array in [[-0.17, -0.15, 0.2, -1.0], [0.16, -0.17, 1.0, 0.25], [-0.17, 0.12, -0.6, 1.0], [0.14, 0.11, 0.8, 1.0], [0.0, 0.0, 1.0, -0.5]]:
			var up := 0.11 if float(e[0]) == 0.0 else 0.035
			haunch(k, (bed.call(float(e[0]) * 2.0 / inner.x, float(e[1]) * 2.0 / inner.y) as Vector3) + Vector3.UP * up, r, rng, b * Vector3(e[2], 0.35, e[3]))
	else:
		var n: int = spec["n"]
		var sp := 1.0 - (r * (1.05 if kind != "pepper" else 1.8) + 0.01) / (minf(inner.x, inner.y) * 0.5)
		var spots := []
		for i in n:
			for j in n:
				spots.append(Vector3(i / (n - 1.0) * 2.0 - 1.0, j / (n - 1.0) * 2.0 - 1.0, 0.0))
		for i in int(spec["top"]):
			var a := TAU * i / float(spec["top"]) + 0.6
			spots.append(Vector3(cos(a) * 0.36, sin(a) * 0.36, 1.0))
		for s: Vector3 in spots:
			var at: Vector3 = (bed.call(s.x * sp, s.y * sp) as Vector3) + b * Vector3(rng.randf_range(-0.1, 0.1) * r, r * (0.5 + s.z * 1.15), rng.randf_range(-0.1, 0.1) * r)
			match kind:
				"apple":
					apple(k, at, r, rng, front * 0.8 + Vector3.UP)
				"plum":
					plum(k, at, r * rng.randf_range(0.9, 1.08), rng)
				"pepper":
					var an := rng.randf() * TAU
					pepper(k, at + Vector3.UP * s.z * 0.012, r, rng, Vector3(cos(an), rng.randf_range(-0.12, 0.12), sin(an)).normalized())
				"eye":
					eye(k, at, r * rng.randf_range(0.92, 1.05), front * rng.randf_range(0.1, 1.2) + Vector3.UP + b.x * rng.randf_range(-0.7, 0.7), rng)
				"gourd":
					gourd(k, at - Vector3.UP * r * 0.55, r, rng, front + b.x * (rng.randf_range(0.0, 0.35) * signf(s.x)), 3)
	var sit := perches.duplicate()
	for i in mini(int(spec["flies"]), sit.size()):
		var e: Array = sit[sit.size() - 1 - i]
		fly(k, (e[0] as Vector3) + Vector3.DOWN * 0.002, e[1], rng)
	if kind in ["apple", "plum", "meat"]:
		for i in 5:
			var e: Array = sit[rng.randi() % sit.size()]
			maggot(k, (e[0] as Vector3) + Vector3(rng.randf_range(-0.02, 0.02), 0.001, rng.randf_range(-0.02, 0.02)), rng, 1.25)
	if kind == "apple":
		worm(k, sit[-2][0], (Vector3.UP + front * 0.4).normalized())
	# (no slime running over the bin's front: Ted, Dec 19, the dribbles "do not at all look like they belong". Its random
	# draws stay, so the rest of the market's rot lies where it did.)
	if kind in ["apple", "plum", "fish", "meat"]:
		for i in 6:
			rng.randf()
	return fm + Vector3.UP * (base + r * 2.0)
