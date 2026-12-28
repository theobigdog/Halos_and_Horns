# Circuit halo, try C (work in progress, not chosen yet: theo_angel_halo.gd TRY): a circuit that isn't closed. The ring is a cable
# with a plug on one end and its own socket on the other, and both have a mind of their own: the wide-eyed plug chases the shocked
# socket round the head, lunges, misses, winds up and gets it. Click: the circuit is closed, light runs round from the joint, the
# lamps on the cable come on one after another and it is the finest halo in the sky, for four seconds. Then it overloads, the plug is
# thrown out in a shower of sparks, and off they go again. All from TIME in the shader, so every screen shows the same.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")
const Q = preload("res://scripts/tall/theo_angel_kit.gd")

const R := 0.165
const WIRE := 0.0108           # the cable's thickness (its radius)
const LAMPS := 9

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("CircuitHalo", hull, 0.092, -0.2)
	C.put(h[1], "Cable", _made("cable"), C.mat("circuit_plug", MOVES + CABLE)).extra_cull_margin = 0.15
	C.put(h[1], "Glow", _made("glow"), C.mat("circuit_plug_glow", MOVES + SHINE, {}, "unshaded, shadows_disabled, depth_draw_never, fog_disabled")).extra_cull_margin = 0.15
	(h[0] as Node3D).set_meta("card_lift", 0.6)
	return h[0]


static func _made(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		if what == "cable":
			_cable(b)
		else:
			C.torus(b, R, 0.026, 72, 10, Color.WHITE, 0.0)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# Parts, all placed by the shader: 0 the cable (built as a ring, UV2.x along it 0 at the plug .. 1 at the socket), 1 the plug, 2 the
# socket (built at the origin: x onward round the ring, y up, z inward), 3 lamps (UV2.x where on the cable), 4 sparks.
# COLOR for 1 and 2 is the paint, its alpha how much it shines when the circuit is closed; for a lamp r 0 its foot, 1 its glass.
static func _cable(b) -> void:
	var rows := []
	var u2 := []
	var n := 110
	for i in 9:
		var row := []
		var ur := []
		for j in n + 1:
			var a := TAU * i / 8.0
			row.append(Vector3(float(j) / n, cos(a) * WIRE, sin(a) * WIRE))
			ur.append(Vector2(float(j) / n, float(i) / 8.0))
		rows.append(row)
		u2.append(ur)
	b.group()
	b.paint(Color.WHITE, 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(0, p.y, p.z), false, [], u2)
	var red := Color(0.8, 0.07, 0.05, 0.5)
	var ivory := Color(0.96, 0.9, 0.78, 0.25)
	var gold := Color(0.93, 0.68, 0.24, 0.3)
	var ink := Color(0.03, 0.02, 0.03, 0.0)
	# the plug: x onward. A ribbed tail, a fat body, a gold collar, two prongs, two big eyes on top
	var X := Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3.ZERO)   # (a lathe's height along x)
	b.paint(red.darkened(0.35), 1.0)
	for i in 3:
		Q.lathe(b, X * Transform3D(Basis(), Vector3(0, 0, -0.078 + i * 0.011)), [[0.0, 0.0], [0.0125 + i * 0.002, 0.0], [0.0145 + i * 0.002, 0.004], [0.0125 + i * 0.002, 0.008], [0.0, 0.008]], 12)
	b.paint(red, 1.0)
	Q.lathe(b, X, [[0.0, -0.047], [0.019, -0.046], [0.0265, -0.038], [0.029, -0.024], [0.029, -0.008], [0.027, -0.003]], 18)
	b.paint(gold, 1.0)
	Q.lathe(b, X, [[0.027, -0.003], [0.0305, -0.002], [0.0305, 0.005], [0.027, 0.007], [0.0, 0.007]], 18, true)
	b.paint(Color(0.9, 0.92, 0.95, 0.3), 1.0)
	for s: float in [-1.0, 1.0]:
		Q.box(b, Transform3D(Basis(), Vector3(0.019, 0, s * 0.012)), Vector3(0.028, 0.013, 0.0055), 0.0015, true)
	for s: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.3), 1.0)
		var e := Vector3(-0.008, 0.029, s * 0.0135)
		b.blob(e, 8, 12, func(d: Vector3) -> Vector3: return d * 0.0148)
		b.group()
		b.paint(ink, 1.0)
		b.blob(e + Vector3(0.0085, 0.0025, 0), 6, 9, func(d: Vector3) -> Vector3: return d * 0.0085)
	# the socket: a thick ivory plate facing back at the plug, two slots for eyes and a round hole for a mouth; a gold frame
	var back := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3.ZERO)    # (z of a box looks back)
	b.paint(ivory, 2.0)
	Q.box(b, back * Transform3D(Basis(), Vector3(0, 0, -0.012)), Vector3(0.07, 0.074, 0.024), 0.007, true)
	b.paint(gold, 2.0)
	Q.box(b, back * Transform3D(Basis(), Vector3(0, 0, -0.014)), Vector3(0.078, 0.082, 0.010), 0.003, true)
	b.paint(red.darkened(0.35), 2.0)
	Q.lathe(b, X * Transform3D(Basis(), Vector3(0, 0, 0.024)), [[0.024, 0.0], [0.02, 0.01], [0.0125, 0.02], [0.0, 0.02]], 14)
	b.paint(ink, 2.0)
	for s: float in [-1.0, 1.0]:
		Q.box(b, back * Transform3D(Basis(), Vector3(s * 0.0145, 0.012, 0.0)), Vector3(0.0085, 0.023, 0.002), 0.0008, true)
	Q.lathe(b, back * Transform3D(Basis(), Vector3(0, -0.017, -0.001)), [[0.0095, 0.0], [0.0095, 0.002], [0.0, 0.002]], 16, true)
	# the lamps
	for i in LAMPS:
		var u := (i + 0.7) / (LAMPS + 0.4)
		var from: int = b.v.size()
		var S := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO)
		b.paint(Color(0, 0, 0), 3.0)
		Q.lathe(b, S, [[0.0125, 0.004], [0.0145, 0.007], [0.0145, 0.012], [0.0125, 0.0145], [0.0, 0.0145]], 12, true)
		b.paint(Color(1, 0, 0), 3.0)
		Q.lathe(b, S, [[0.0112, 0.0145], [0.0125, 0.024], [0.0112, 0.033], [0.0065, 0.0395], [0.0, 0.041]], 12)
		for k in range(from, b.v.size()):
			b.uv2[k] = Vector2(u, 0)
	# the sparks
	for i in 26:
		var from: int = b.v.size()
		b.paint(Color(K.hash1(i * 3.1), K.hash1(i * 5.7 + 1.0), K.hash1(i * 9.3 + 2.0)), 4.0)
		Q.cube(b, Transform3D(Basis(), Vector3.ZERO), lerpf(0.005, 0.011, K.hash1(i * 7.7)))
		for k in range(from, b.v.size()):
			b.uv2[k] = Vector2(i, 0)


# The chase, for both shaders. q: where the socket's face is round the ring, gap: how far behind it the plug's collar is (radians).
const MOVES := """
uniform float clk = -1.0;       // (a tool can hold the clock still)
const float R = 0.165;
const float ROUND = 12.0;
const float CLICK = 4.7;
const float POP = 9.0;
const float NEAR = 0.055;       // the gap when it is plugged in
float now() { return clk < 0.0 ? mod(TIME, ROUND) : clk; }
float bumpy(float t, float at, float up, float down) { return smoothstep(at - up, at, t) * (1.0 - smoothstep(at, at + down, t)); }
float gap(float t) {
	float g = 0.95 + 0.06 * sin(t * 7.0);
	g -= 0.62 * bumpy(t, 1.15, 0.22, 0.5);
	g -= 0.72 * bumpy(t, 2.55, 0.2, 0.5);
	g += 0.55 * smoothstep(3.5, 4.2, t);
	g = mix(g, NEAR, smoothstep(4.45, CLICK, t));
	float x = t - POP;
	if (x > 0.0) { g = 0.95 + 0.06 * sin(t * 7.0) * smoothstep(0.5, 2.0, x) - 0.905 * exp(-7.0 * x) * cos(9.0 * x) + 0.55 * exp(-1.6 * x) * smoothstep(0.0, 0.3, x); }
	return g;
}
// two whole turns in a round: running, coming to a stop to tease, turning calmly when it is closed, running again
float socket(float t) {
	float a = 1.55 * min(t, 3.6) + 0.35 * clamp(t - 3.6, 0.0, POP - 3.6);
	float left = 2.0 * TAU - 1.55 * 3.6 - 0.35 * (POP - 3.6);
	float x = max(t - POP, 0.0) / (ROUND - POP);
	return a + left * x * (1.35 - 0.35 * x);
}
float closed(float t) { return step(CLICK, t) * step(t, POP); }
// how lit the cable is at u of its length: it runs in from both ends, and drops out in the same way
float lit(float t, float u) {
	float far = min(u, 1.0 - u) * 2.0;
	float on = smoothstep(far - 0.04, far + 0.04, (t - CLICK) / 0.75) * step(CLICK, t);
	on *= 1.0 - smoothstep(far * 0.35, far * 0.35 + 0.06, t - POP);
	// the overload: it stutters
	float bad = smoothstep(7.7, 8.2, t) * step(t, POP);
	return on * (1.0 - bad * step(0.62, rnd(ivec3(int(t * 14.0), 2, 5))));
}
// how high the plug flies when it is thrown out, and the socket when it hops out of the way
float flung(float t) { float x = t - POP; return x > 0.0 ? 0.11 * exp(-2.4 * x) * sin(min(x * 3.6, 3.14159)) : 0.0; }
float hop(float t) { return 0.05 * bumpy(t, 1.2, 0.16, 0.34) + 0.06 * bumpy(t, 2.6, 0.16, 0.36); }
// where the cable is: x out from the ring, y up, z its angle
vec3 wire(float t, float u) {
	float g = gap(t);
	float from = socket(t) - g - 0.5;
	float to = socket(t) + 0.27 - TAU;
	float loose = smoothstep(0.06, 0.4, g);
	float env = smoothstep(0.0, 0.14, u) * smoothstep(1.0, 0.86, u);
	float bunch = 1.0 + 0.8 * smoothstep(3.5, 4.2, t) * step(t, CLICK);
	float a = mix(from, to, u);
	float y = 0.017 * sin(u * 17.0 + t * 8.0) * env * loose * bunch;
	float o = 0.008 * sin(u * 11.0 + t * 6.0 + 1.0) * env * loose * bunch;
	y += flung(t) * exp(-u * u * 90.0) + hop(t) * exp(-(1.0 - u) * (1.0 - u) * 90.0);
	// a shiver when it is overloaded
	y += 0.004 * sin(u * 60.0 + t * 90.0) * smoothstep(7.7, POP, t) * step(t, POP);
	return vec3(o, y, a);
}
vec3 radial(float a) { return vec3(cos(a), 0.0, sin(a)); }
"""

const CABLE := """
varying flat float t_;
varying float on;
varying float alp;
void set_down(inout vec3 v, inout vec3 n, vec3 l, vec3 ln, float a, vec3 off, float tip, float roll, float yaw) {
	// l: x onward, y up, z inward; tip: nose up; roll: about its own length
	mat2 m = mat2(vec2(cos(roll), sin(roll)), vec2(-sin(roll), cos(roll)));
	l.yz = m * l.yz; ln.yz = m * ln.yz;
	m = mat2(vec2(cos(tip), sin(tip)), vec2(-sin(tip), cos(tip)));
	l.xy = m * l.xy; ln.xy = m * ln.xy;
	m = mat2(vec2(cos(yaw), sin(yaw)), vec2(-sin(yaw), cos(yaw)));
	l.xz = m * l.xz; ln.xz = m * ln.xz;
	vec3 o = radial(a);
	vec3 fw = vec3(-o.z, 0.0, o.x);
	v = o * (R + off.x) + vec3(0.0, off.y, 0.0) + fw * (l.x + off.z) + vec3(0.0, l.y, 0.0) - o * l.z;
	n = normalize(fw * ln.x + vec3(0.0, ln.y, 0.0) - o * ln.z);
}
void vertex() {
	rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb;
	alp = COLOR.a;
	float t = now();
	t_ = t;
	float g = gap(t);
	float q = socket(t);
	float shut = closed(t);
	float bad = smoothstep(7.7, POP, t) * step(t, POP);
	float hit = exp(-9.0 * max(t - CLICK, 0.0)) * step(CLICK, t);
	float free_ = 1.0 - shut;
	if (pt < 0.5) {
		float u = UV2.x;
		vec3 w = wire(t, u);
		vec3 w2 = wire(t, u + 0.004);
		float slope = clamp((w2.y - w.y) / ((w2.z - w.z) * R - 0.00001), -1.5, 1.5);
		on = lit(t, u);
		float fat = 1.0 + 0.3 * on + 0.5 * exp(-pow(u * 12.0 - 1.0, 2.0)) * bad * abs(sin(t * 20.0));
		vec3 o = radial(w.z);
		vec3 up = normalize(vec3(0.0, 1.0, 0.0) - vec3(-o.z, 0.0, o.x) * slope);
		VERTEX = o * (R + w.x) + vec3(0.0, w.y, 0.0) + (o * VERTEX.z + up * VERTEX.y) * fat;
		NORMAL = normalize(o * NORMAL.z + up * NORMAL.y);
	} else if (pt < 1.5) {
		// the plug: gallops, throws itself forward, tumbles when it is thrown out
		on = lit(t, 0.0);
		float run = free_ * smoothstep(0.1, 0.5, g);
		float x = t - POP;
		float tumble = x > 0.0 ? 12.566 * (1.0 - exp(-3.2 * x)) * step(x, 2.9) : 0.0;
		float tip = run * 0.28 * sin(t * 13.0) - 0.35 * smoothstep(3.6, 4.2, t) * step(t, 4.45);
		vec3 v = VERTEX * 1.18;
		v.x *= 1.0 + 0.28 * bumpy(t, 1.05, 0.15, 0.3) + 0.28 * bumpy(t, 2.45, 0.15, 0.3) + 0.35 * bumpy(t, 4.6, 0.12, 0.1) - 0.3 * hit;
		v.yz *= 1.0 + 0.22 * hit + 0.12 * bad * abs(sin(t * 20.0));
		vec3 off = vec3(0.0, run * 0.014 * abs(sin(t * 6.5)) + flung(t), 0.0);
		off.y += 0.005 * bad * sin(t * 80.0);
		set_down(VERTEX, NORMAL, v, NORMAL, q - g, off, tip, tumble, 0.0);
	} else if (pt < 2.5) {
		// the socket: looks back at it and hops out of its way
		on = lit(t, 1.0);
		float jog = free_ * 0.012 * abs(sin(t * 8.0 + 1.0)) * (1.0 - smoothstep(3.6, 3.8, t) * step(t, CLICK));
		vec3 v = VERTEX * 1.25;
		// (it stretches tall with fright, and wags while it teases)
		float fright = bumpy(t, 1.15, 0.2, 0.4) + bumpy(t, 2.55, 0.2, 0.4) + bumpy(t, 4.62, 0.12, 0.08);
		v.y *= 1.0 + 0.22 * fright + 0.18 * hit;
		v.z *= 1.0 - 0.12 * fright + 0.18 * hit;
		float wag = 0.4 * sin(t * 14.0) * smoothstep(3.6, 3.8, t) * step(t, 4.45);
		set_down(VERTEX, NORMAL, v, NORMAL, q, vec3(0.0, hop(t) + jog + 0.005 * bad * sin(t * 80.0 + 1.0), 0.0), 0.1 * free_ * sin(t * 8.0), wag, 0.75 * smoothstep(0.1, 0.5, g));
	} else if (pt < 3.5) {
		float u = UV2.x;
		vec3 w = wire(t, u);
		on = lit(t, u);
		float far = min(u, 1.0 - u) * 2.0;
		float x = t - CLICK - far * 0.75;
		vec3 v = VERTEX;
		float s = 1.0 + 0.9 * exp(-6.0 * max(x, 0.0)) * step(0.0, x) * step(t, POP);
		v *= s * mix(0.92, 1.12, on);
		set_down(VERTEX, NORMAL, v, NORMAL, w.z, vec3(w.x, w.y, 0.0), 0.0, 0.0, 0.0);
	} else {
		// sparks: a few at the click, a shower at the pop
		on = 1.0;
		float i = UV2.x;
		float at = i < 7.5 ? CLICK : POP;
		float x = t - at;
		float life = 0.35 + 0.75 * vc.r;
		vec3 o = radial(socket(at) - 0.02);
		vec3 fw = vec3(-o.z, 0.0, o.x);
		vec3 go_ = fw * (vc.g - 0.5) * 0.62 + o * (vc.b - 0.35) * 0.5 + vec3(0.0, 0.25 + 0.4 * vc.r, 0.0);
		float s = step(0.0, x) * smoothstep(life, life * 0.5, x);
		float a = x * 14.0 + i;
		spin(VERTEX, NORMAL, a);
		VERTEX = VERTEX * s + o * R + go_ * x - vec3(0.0, 0.62 * x * x, 0.0);
	}
}
void fragment() {
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	vec3 col; vec3 glow;
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 hot = mix(vec3(1.0, 0.24, 0.1), vec3(1.0, 0.78, 0.36), 0.35 + 0.3 * sin(t_ * 5.0));
	if (pt < 0.5) {
		// the cable: braided red and black, a light under its skin when the circuit is closed
		float u = UV2.x * 150.0; float v = UV2.y * 4.0;
		float w1 = abs(fract(u * 0.5 + v) - 0.5) * 2.0; float w2 = abs(fract(u * 0.5 - v) - 0.5) * 2.0;
		float fade = clamp(1.3 - fwidth(u) * 0.7, 0.0, 1.0);
		float weave = mix(0.5, smoothstep(0.35, 0.65, max(w1, w2)), fade);
		col = mix(vec3(0.12, 0.05, 0.05), vec3(0.62, 0.07, 0.05), weave);
		float run = smoothstep(0.6, 1.0, fract(UV2.x * 5.0 - t_ * 1.6));
		glow = (hot * 0.95 + vec3(1.0, 0.85, 0.5) * run * 0.7) * on + vec3(0.85, 0.06, 0.04) * (1.0 - on) * (0.25 + 0.75 * weave) * 0.75;
	} else if (pt < 2.5) {
		col = vc;
		glow = vc * (0.1 + alp * on * 1.1);
		col = mix(col, vec3(1.0), 0.25 * smoothstep(0.75, 0.95, rr.y) * step(0.1, alp));
	} else if (pt < 3.5) {
		if (vc.r < 0.5) { col = gilt(rr); glow = col * 0.12 + hot * 0.25 * on; }
		else {
			vec3 cc = mod(floor(UV2.x * 9.4), 2.0) < 0.5 ? vec3(1.0, 0.2, 0.09) : vec3(1.0, 0.66, 0.16);
			col = mix(mix(cc, vec3(1.0), 0.3) * 0.62, cc, on);
			col = mix(col, vec3(1.0), 0.45 * smoothstep(0.7, 0.95, rr.y));
			glow = mix(cc, vec3(1.0, 0.95, 0.8), 0.45 * face) * on * 1.5 + cc * 0.06;
		}
	} else {
		col = vec3(1.0, 0.85, 0.45); glow = col * 1.6;
	}
	ALBEDO = lin(col);
	EMISSION = lin(glow);
	ROUGHNESS = 0.32;
	SPECULAR = 0.45;
}
"""

# A soft body of light round the cable while the circuit is closed (laid over, not added: a card has no background).
const SHINE := """
varying float on;
void vertex() {
	rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb;
	float t = now();
	float u = fract((socket(t) - atan(rp.z, rp.x)) / TAU);
	on = lit(t, u) * step(CLICK, t) * step(t, POP + 0.4);
	VERTEX *= step(0.0001, closed(t));
}
void fragment() {
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	ALBEDO = lin(vec3(1.0, 0.42, 0.16)) * 1.4;
	ALPHA = clamp(on * 0.42 * pow(face, 2.2), 0.0, 1.0);
}
"""
