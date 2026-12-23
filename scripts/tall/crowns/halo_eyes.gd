# Wheel of eyes: the angel of the old visions, wheels within wheels. Three rings of old chased gold, one inside another and
# each tilted its own way, set all round with blue eyes under gold lids, feathers engraved between them. The wheels turn
# very slowly; the eyes glance about and blink now and then, each in its own time. They run from TIME and their own number
# only: they never look at a player or a camera (that would give away where somebody is).
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_eyes"
const CROWN_LABEL := "Wheel of eyes"

# [radius, how many eyes, tilt, which way it is tilted]: far enough apart that no eye ever touches the wheel outside it
const WHEELS := [[0.172, 13, 0.12, 0.0], [0.1445, 12, -0.52, 0.5], [0.1165, 10, 0.85, -0.6]]
const BALL := 0.0155           # an eyeball (MOVE has it too)
const OUT := 0.003             # how far its middle stands out from the middle of the ring (MOVE has it too)
const THICK := 0.0052          # half the ring's thickness

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("EyesHalo", hull, 0.144, -0.2)
	var p := {}
	for i in 3:
		p["up%d" % i] = frame(i) * Vector3.UP
		p["ex%d" % i] = frame(i) * Vector3.RIGHT
	var pe := {"white": "#f3f4f1", "shade": "#8fa3c4", "deep": "#0f2f8a", "blue": "#2478ee", "pale": "#a5e2ff", "ink": "#070a1c"}
	pe.merge(p)
	p["dark"] = "#3a2006"
	for q: Array in [["Wheels", "wheels", C.mat("eyes_wheels", MOVE + GOLD, p)], ["Eyes", "eyes", C.mat("eyes", MOVE + EYES, pe)]]:
		(C.put(h[1], q[0], _mesh(q[1]), q[2])).extra_cull_margin = 0.08
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		for i in 3:
			if what == "wheels":
				_wheel(b, i)
			else:
				for j in int(WHEELS[i][1]):
					_eye(b, i, j)
		_cache[what] = b.commit_rigid()
	return _cache[what]


static func frame(i: int) -> Basis:
	return Basis(Vector3.UP, -float(WHEELS[i][3])) * Basis(Vector3.RIGHT, -float(WHEELS[i][2]))


# A wheel: a band that swells into a socket behind every eye. UV.x round it; UV2 where in its section (out, up) in meters;
# COLOR.g which wheel, COLOR.b half its height there.
static func _wheel(b, i: int) -> void:
	var f := frame(i)
	var rr: float = WHEELS[i][0]
	var n: int = WHEELS[i][1]
	var pitch := TAU * rr / n
	var at := []
	for j in n:
		for d: float in [-0.5 * pitch, -0.0245, -0.0145, -0.0062, 0.0062, 0.0145, 0.0245]:
			at.append((j + d / pitch) / n)
	at.append(float(at[0]) + 1.0)
	b.group()
	var rows := []
	for k in 8:
		rows.append([])
	for u: float in at:
		var d := (fposmod(u * n + 0.5, 1.0) - 0.5) * pitch
		var hh := 0.0092 + 0.0070 * exp(-pow(absf(d) / 0.0162, 3.0))
		b.paint(Color(0, i / 4.0, hh * 50.0), 0.0)
		var sec := [Vector2(-THICK, hh - 0.002), Vector2(0.0018 - THICK, hh), Vector2(THICK - 0.0018, hh), Vector2(THICK, hh - 0.002),
				Vector2(THICK, 0.002 - hh), Vector2(THICK - 0.0018, -hh), Vector2(0.0018 - THICK, -hh), Vector2(-THICK, 0.002 - hh)]
		for k in 8:
			var q: Vector2 = sec[k]
			rows[k].append(b.add(f * (C.radial(TAU * u) * (rr + q.x) + Vector3(0, q.y, 0)), Vector2(u, k / 8.0), q))
	for k in 8:
		for j in at.size() - 1:
			var a: int = rows[k][j]
			var c: int = rows[(k + 1) % 8][j + 1]
			var m: Vector3 = f.inverse() * ((b.v[a] + b.v[c]) * 0.5)
			var out: Vector3 = f * (m - C.radial(atan2(m.z, m.x)) * rr)
			b.tri(a, rows[k][j + 1], c, out)
			b.tri(a, c, rows[(k + 1) % 8][j], out)


# An eye: the ball's front and two lids, all on spheres round its middle. UV: from corner to corner (-1..1), and up (the ball)
# or from the lid's edge back (a lid, 0..1); UV2: how far out in balls, and how the lid's surface leans there. The shader
# puts every point in its place by these (it moves the lids), so what is built here is only the eye at rest.
static func _eye(b, i: int, j: int) -> void:
	var f := frame(i)
	var a := TAU * j / float(WHEELS[i][1])
	var d := f * C.radial(a)
	var t := f * C.around(a)
	var n := f * Vector3.UP
	var c := d * (float(WHEELS[i][0]) + OUT)
	var at := func(s: float, e: float, r: float) -> Vector3:
		return c + (t * sin(s) + n * cos(s) * sin(e) + d * cos(s) * cos(e)) * r * BALL
	var col := Color(j / 16.0, i / 4.0, 0)
	var lay := func(rows: Array, uvs: Array, uv2s: Array, part: float) -> void:
		b.group()
		b.paint(col, part)
		b.grid(rows, func(p: Vector3) -> Vector3: return p - c, false, uvs, uv2s)
	var rows := []
	var uvs := []
	var uv2s := []
	for k in 5:
		var e := lerpf(-0.78, 0.78, k / 4.0)
		rows.append([])
		uvs.append([])
		uv2s.append([])
		for m in 7:
			var s := lerpf(-1.0, 1.0, m / 6.0)
			rows[k].append(at.call(s * PI * 0.5, e, 1.0))
			uvs[k].append(Vector2(s, e))
			uv2s[k].append(Vector2(1, 0))
	lay.call(rows, uvs, uv2s, 0.0)
	for sd: float in [1.0, -1.0]:
		# the edge (its own strip, so it stays crisp), then the lid itself
		for strip: Array in [[[0.0, 0.98, 2.0], [0.0, 1.11, 1.2]], [[0.0, 1.11, 0.55], [0.4, 1.18, 0.0], [1.0, 1.04, -0.5]]]:
			rows = []
			uvs = []
			uv2s = []
			for q: Array in strip:
				var row := []
				var uvr := []
				var u2r := []
				for m in 9:
					var s := lerpf(-1.0, 1.0, m / 8.0)
					row.append(at.call(s * PI * 0.5, sd * lerpf(0.62, 1.75, q[0]), q[1]))
					uvr.append(Vector2(s, q[0]))
					u2r.append(Vector2(q[1], q[2]))
				rows.append(row)
				uvs.append(uvr)
				uv2s.append(u2r)
			lay.call(rows, uvs, uv2s, 1.0 if sd > 0.0 else 2.0)


# How the wheels go round: each on its own axle, while all three drift together round the upright and sway a little against
# each other (never far: left to drift apart they lined up now and then, and looked like one).
const MOVE := """
uniform vec3 up0; uniform vec3 up1; uniform vec3 up2; uniform vec3 ex0; uniform vec3 ex1; uniform vec3 ex2;
const float RADII[3] = float[](0.172, 0.1445, 0.1165);
const float EYES_[3] = float[](13.0, 12.0, 10.0);
vec3 about_y(vec3 v, float a) { return vec3(v.x * cos(a) + v.z * sin(a), v.y, v.z * cos(a) - v.x * sin(a)); }
// wheel w at rest: its own x, y (the axle) and z
void rest_frame(int w, out vec3 x, out vec3 y, out vec3 z) {
	x = w == 0 ? ex0 : (w == 1 ? ex1 : ex2);
	y = w == 0 ? up0 : (w == 1 ? up1 : up2);
	z = cross(x, y);
}
float rolled(int w) { return TIME * (w == 0 ? 0.075 : (w == 1 ? -0.09 : 0.11)); }
float drift(int w) { return TIME * 0.045 + 0.2 * sin(TIME * 0.13 + float(w) * 2.1); }
"""


const GOLD := """
uniform vec3 dark;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	int w = int(vc.g * 4.0 + 0.5);
	vec3 x; vec3 y; vec3 z;
	rest_frame(w, x, y, z);
	vec3 v = vec3(dot(VERTEX, x), dot(VERTEX, y), dot(VERTEX, z));
	vec3 n = vec3(dot(NORMAL, x), dot(NORMAL, y), dot(NORMAL, z));
	spin(v, n, rolled(w));
	VERTEX = about_y(x * v.x + y * v.y + z * v.z, drift(w));
	NORMAL = about_y(x * n.x + y * n.y + z * n.z, drift(w));
}
float cut(float d, float w, float e) { e = max(e, 0.00005); return (1.0 - smoothstep(w - e * 0.5, w + e, abs(d))) * clamp(2.2 * w / e, 0.25, 1.0); }
void fragment() {
	int w = int(vc.g * 4.0 + 0.5);
	float r = RADII[w];
	float n = EYES_[w];
	float pitch = TAU * r / n;
	float hh = vc.b * 0.02;
	float d = (fract(UV.x * n + 0.5) - 0.5) * pitch;          // along the ring from the nearest eye
	float l = abs(d);
	float y = UV2.y;
	float el = fwidth(UV.x) * TAU * r;
	float ey = fwidth(y);
	float far = clamp(1.7 - (el + ey) / 0.0011, 0.0, 1.0);
	float field = smoothstep(hh - 0.0021, hh - 0.0026, abs(y)) * step(0.0044, abs(UV2.x));
	float h = 0.0;
	float gr = 0.0;
	float hi = 0.0;
	// wings: feathers lying one over another, from each eye out to the middle of the gap
	float from = 0.0165;
	float to = pitch * 0.5 - 0.0024;
	vec2 g = vec2((l - from) / 0.0092, y / 0.0068);
	float row = floor(g.x);
	float fx = g.x - row;
	float v = fract(g.y + 0.5 * mod(row, 2.0)) - 0.5;
	float lip = 1.0 - 2.6 * v * v;
	if (fx > lip) {                                           // (past this feather's tip: the one under it, half a place over)
		row += 1.0;
		fx -= 1.0;
		v = fract(g.y + 0.5 * mod(row, 2.0)) - 0.5;
		lip = 1.0 - 2.6 * v * v;
	}
	float in_ = lip - fx;                                    // how far in from its tip
	float eg = (el / 0.0092 + ey / 0.0068) * 0.7;
	float wing = step(from, l) * step(l, to) * field;
	float under = smoothstep(1.35, 1.0, in_);                 // the shadow of the feather lying over it
	float plume = clamp(1.0 - in_ * 0.55, 0.0, 1.0);
	float barb = 0.5 + 0.5 * cos((fx * 1.0 - abs(v) * 1.5) * 30.0);
	float fine = clamp(1.8 - eg * 13.0, 0.0, 1.0);
	h += wing * (plume * 0.0006 + barb * 0.00005 * fine);
	gr = max(gr, wing * (1.0 - under) * 0.85);
	gr = max(gr, wing * cut(v, 0.055, eg) * step(0.12, in_) * 0.7);
	gr = max(gr, wing * (1.0 - barb) * 0.32 * fine);
	hi = max(hi, wing * smoothstep(0.3, 0.06, in_));
	// where two wings meet: a band between two cuts
	gr = max(gr, field * cut(l - (pitch * 0.5 - 0.0024), 0.0003, el));
	gr = max(gr, field * cut(l - from, 0.0003, el));
	// behind each eye (seen from inside the wheel) a sun with fine rays
	if (UV2.x < 0.0 && l < from) {
		vec2 q = vec2(d, y);
		float q1 = length(q);
		float ray = abs(fract(atan(q.y, q.x) / TAU * 28.0) - 0.5) * 2.0;
		h += field * sqrt(max(1.0 - q1 * q1 / 0.0002, 0.0)) * 0.0022;
		gr = max(gr, field * smoothstep(0.55, 0.25, ray) * step(0.0052, q1) * step(q1, 0.0134) * 0.8 * far);
		gr = max(gr, field * max(cut(q1 - 0.0045, 0.0003, ey + el), cut(q1 - 0.0141, 0.0003, ey + el)));
	}
	// the raised borders: a twisted cord
	float cord = smoothstep(hh - 0.0021, hh - 0.0017, abs(y)) * smoothstep(0.0024, 0.0034, abs(UV2.x));
	float tw = 0.5 + 0.5 * sin((UV.x * floor(pitch * n / 0.0031 + 0.5) + (abs(y) - hh) * 130.0 + UV2.x * 90.0) * TAU);
	h += cord * mix(0.5, tw, far) * 0.00035;
	gr = max(gr, cord * (1.0 - tw) * 0.55 * far);
	gr = max(gr, cut(abs(y) - (hh - 0.0021), 0.0003, ey) * 0.9);
	// one fine line along the narrow sides
	gr = max(gr, cut(UV2.x, 0.00025, fwidth(UV2.x)) * step(hh - 0.0012, abs(y)) * 0.8);
	NORMAL = relief(VERTEX, NORMAL, h);
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	vec3 c = gilt(rr);
	float old = n3(rp * 30.0) * 0.6 + n3(rp * 85.0) * 0.4;
	c = mix(c, c * vec3(0.72, 0.6, 0.44), 0.6 * smoothstep(0.55, 0.3, old));
	c = mix(c, vec3(1.0, 0.9, 0.62), hi * 0.4);
	c = mix(c, dark, gr * 0.8);
	ALBEDO = lin(c);
	METALLIC = 0.38 * (1.0 - gr);
	ROUGHNESS = 0.42;
	SPECULAR = 0.4;
	EMISSION = lin(c) * 0.13;
}
"""


const EYES := """
uniform vec3 white; uniform vec3 shade; uniform vec3 deep; uniform vec3 blue; uniform vec3 pale; uniform vec3 ink;
varying vec3 el;                                              // from the eye's middle: along the ring, up, out
varying flat vec2 gaze;
varying flat vec2 lids;                                       // how high the upper lid's edge is, and how low the lower's
varying flat int id;
// where this eye looks in its k-th while: often straight out, else off to a side, never at anyone
vec2 look(int e, int k) {
	if (rnd(ivec3(e, k, 13)) < 0.35) { return vec2(0.0); }
	return (vec2(rnd(ivec3(e, k, 11)), rnd(ivec3(e, k, 12))) - 0.5) * vec2(1.05, 0.5);
}
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	int w = int(vc.g * 4.0 + 0.5);
	float j = floor(vc.r * 16.0 + 0.5);
	id = w * 16 + int(j) + 1;
	float p1 = 3.4 + 3.6 * rnd(ivec3(id, 1, 7));
	float x1 = TIME / p1 + rnd(ivec3(id, 2, 7));
	int k = int(floor(x1));
	gaze = mix(look(id, k - 1), look(id, k), smoothstep(0.0, 0.4, fract(x1) * p1));
	float p2 = 7.0 + 6.0 * rnd(ivec3(id, 3, 7));
	float x2 = fract(TIME / p2 + rnd(ivec3(id, 4, 7))) * p2;
	float shut = smoothstep(0.0, 0.45, x2) * smoothstep(1.15, 0.55, x2);
	lids = mix(vec2(0.66 + gaze.y * 0.45, 0.6 - gaze.y * 0.3), vec2(-0.16, 0.17), shut);
	// this point, in the eye's own space
	float s = UV.x * 1.5707963;
	float e = UV.y;
	float back = 0.0;
	if (pt > 0.5) {
		e = pt < 1.5 ? mix(lids.x, 1.75, UV.y) : -mix(lids.y, 1.75, UV.y);
		back = pt < 1.5 ? -1.0 : 1.0;
	}
	vec3 o = vec3(sin(s), cos(s) * sin(e), cos(s) * cos(e));
	vec3 edge = vec3(0.0, cos(e), -sin(e)) * back;            // toward the opening
	vec3 nn = normalize(o + edge * UV2.y);
	el = o;
	o *= UV2.x * 0.0155;
	// each leans a little up or down, by turns
	float lean = mod(j, 2.0) < 0.5 ? 0.2 : -0.16;
	mat2 m = mat2(vec2(cos(lean), -sin(lean)), vec2(sin(lean), cos(lean)));
	o.yz = m * o.yz;
	nn.yz = m * nn.yz;
	vec3 x; vec3 y; vec3 z;
	rest_frame(w, x, y, z);
	float a = TAU * j / EYES_[w] + rolled(w);
	vec3 out_ = x * cos(a) + z * sin(a);
	vec3 along = z * cos(a) - x * sin(a);
	VERTEX = about_y(out_ * (RADII[w] + 0.003 + o.z) + along * o.x + y * o.y, drift(w));
	NORMAL = about_y(out_ * nn.z + along * nn.x + y * nn.y, drift(w));
}
void fragment() {
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	if (pt > 0.5) {
		// the lids: chased gold, a crease along them and fine lashes cut back from the edge
		float t = UV.y;
		float s = UV.x;
		float wide = sqrt(max(1.0 - s * s, 0.0));
		float e1 = fwidth(t);
		float crease = 1.0 - smoothstep(0.03, 0.05 + e1, abs(t - 0.3));
		float ls = s * 13.0;
		float lash = smoothstep(0.32, 0.12, abs(fract(ls) - 0.5)) * step(0.05, t) * step(t, 0.25) * clamp(1.6 - fwidth(ls) * 2.2, 0.0, 1.0) * step(abs(s), 0.93);
		float ls2 = s * 9.0;
		float fan = smoothstep(0.3, 0.1, abs(fract(ls2) - 0.5)) * step(0.36, t) * clamp(1.6 - fwidth(ls2) * 2.2, 0.0, 1.0) * step(abs(s), 0.93);
		float gr = max(max(crease, lash * 0.8), fan * 0.6);
		NORMAL = relief(VERTEX, NORMAL, -gr * 0.0004);
		rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		vec3 c = gilt(rr);
		c = mix(c, vec3(1.0, 0.92, 0.66), 0.35 * smoothstep(0.06, 0.0, t));
		c = mix(c, vec3(0.25, 0.13, 0.03), max(gr * 0.7, 0.75 * smoothstep(1.08, 1.0, UV2.x) * step(t, 0.01)));
		ALBEDO = lin(c);
		METALLIC = 0.38 * (1.0 - gr);
		ROUGHNESS = 0.28;
		EMISSION = lin(c) * 0.13;
	} else {
		vec3 q = normalize(el);
		vec3 g = normalize(vec3(sin(gaze.x), sin(gaze.y), cos(gaze.x) * cos(gaze.y)));
		vec3 gx = normalize(cross(vec3(0.0, 1.0, 0.0), g));
		vec3 gy = cross(g, gx);
		vec2 ip = vec2(dot(q, gx), dot(q, gy)) / 0.56;        // (the iris is one across)
		float r = length(ip);
		float aa = max(fwidth(r), 0.01);
		float ang = atan(ip.y, ip.x);
		vec2 rim = ip / max(r, 0.001);
		float seed = float(id) * 3.7;
		// the white: warm, cooler and darker toward the corners and under the lids
		float corner = smoothstep(0.35, 1.0, abs(q.x));
		vec3 c = mix(white, shade, corner * 0.55);
		// the iris: two sizes of fibers running out from the pupil, a paler wreath round it, a dark rim
		float f1 = n3(vec3(rim * 7.0, r * 1.1 + seed));
		float f2 = n3(vec3(rim * 19.0, r * 1.6 + seed + 9.0));
		float fib = f1 * 0.55 + f2 * 0.45;
		vec3 ir = mix(deep, blue, smoothstep(0.28, 0.62, fib));
		ir = mix(ir, pale, smoothstep(0.5, 0.78, fib) * 0.75);
		float wreath = smoothstep(0.72 + 0.14 * (f1 - 0.5), 0.46, r);
		ir = mix(ir, pale, wreath * (0.3 + 0.55 * f2));
		ir *= 0.86 + 0.34 * smoothstep(0.5, -0.8, ip.y);       // light gathers low in it, across from where it comes in
		ir = mix(ir, ink, smoothstep(0.76, 0.98, r) * 0.88);
		float iris = 1.0 - smoothstep(0.99 - aa, 1.04 + aa, r);
		c = mix(c, ir, iris);
		float pup = 0.4 + 0.03 * sin(TIME * 0.5 + seed);
		c = mix(c, ink, 1.0 - smoothstep(pup - aa, pup + 0.04 + aa, r));
		float glow = mix(0.26, 0.6, iris * step(pup, r));
		// the lids' shade on it, and the wet line along the lower one
		float e = atan(q.y, q.z);
		float over = smoothstep(0.42, 0.0, lids.x - e);
		float below = smoothstep(0.14, 0.0, e + lids.y);
		c *= 1.0 - 0.5 * over;
		c *= 1.0 - 0.3 * below;
		// catchlights, fixed in the eye: a window high on one side, a small one across from it
		vec2 k1 = (q.xy - g.xy * 0.55 - vec2(-0.17, 0.2)) / vec2(0.105, 0.125);
		vec2 k2 = (q.xy - g.xy * 0.55 - vec2(0.19, -0.2)) / 0.055;
		float a1 = length(k1);
		float a2 = length(k2);
		float shine = 1.0 - smoothstep(0.86 - fwidth(a1), 1.0 + fwidth(a1), a1);
		shine = max(shine, 0.55 * (1.0 - smoothstep(0.7 - fwidth(a2), 1.0 + fwidth(a2), a2)));
		shine = max(shine, 0.5 * smoothstep(0.07, 0.045, abs(e + lids.y - 0.055)) * smoothstep(0.75, 0.3, abs(q.x)) * step(0.0, e + lids.y));
		c = mix(c, vec3(1.0), shine * 0.95);
		c = mix(c, vec3(0.9, 0.96, 1.0), 0.3 * smoothstep(0.75, 0.95, rr.y));
		ALBEDO = lin(c);
		ROUGHNESS = 0.05;
		SPECULAR = 0.7;
		EMISSION = lin(c) * glow + vec3(shine * 0.25);
	}
}
"""
