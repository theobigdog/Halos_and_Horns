# What the blankets are made of (blanket_props.gd): one shader, a material for each pattern. A pattern is measured in meters from the
# cloth's middle, so a bigger blanket has more of it, never a larger one. The flowers are our own drawing, petal by petal.
extends RefCounted

const FS = preload("res://scripts/fine_shaders.gd")

# [name, pattern, colors a to d, the binding round its edge, how wide that is, how thick the cloth is] in the order maps keep it by: new ones at the END.
# Patterns: 0 plain, 1 gingham, 2 plaid, 3 stripes, 4 stripes in many colors, 5 flowers, 6 patchwork
const LOOKS := [
	["Red gingham", 1, [Color(0.93, 0.90, 0.85), Color(0.74, 0.07, 0.09), Color.BLACK, Color.BLACK], Color(0.075, 0.07, 0.075), 0.016, 0.007],
	["Blue gingham", 1, [Color(0.93, 0.92, 0.88), Color(0.11, 0.25, 0.56), Color.BLACK, Color.BLACK], Color(0.07, 0.10, 0.22), 0.016, 0.007],
	["Bold flowers on navy", 5, [Color(0.045, 0.085, 0.27), Color(0.86, 0.10, 0.42), Color(0.95, 0.50, 0.09), Color(0.95, 0.90, 0.84)], Color(0.05, 0.05, 0.07), 0.018, 0.008],
	["Bold flowers on cream", 5, [Color(0.93, 0.88, 0.76), Color(0.80, 0.17, 0.20), Color(0.94, 0.62, 0.16), Color(0.30, 0.36, 0.66)], Color(0.24, 0.34, 0.24), 0.018, 0.008],
	["White sheet", 0, [Color(0.90, 0.89, 0.86), Color(0.90, 0.89, 0.86), Color.BLACK, Color.BLACK], Color(0.90, 0.89, 0.86), 0.035, 0.005],
	["Blue sheet", 0, [Color(0.42, 0.57, 0.72), Color(0.42, 0.57, 0.72), Color.BLACK, Color.BLACK], Color(0.42, 0.57, 0.72), 0.035, 0.005],
	["Rose sheet", 0, [Color(0.80, 0.55, 0.56), Color(0.80, 0.55, 0.56), Color.BLACK, Color.BLACK], Color(0.80, 0.55, 0.56), 0.035, 0.005],
	["Red plaid", 2, [Color(0.62, 0.06, 0.07), Color(0.04, 0.10, 0.09), Color(0.88, 0.69, 0.20), Color(0.88, 0.85, 0.78)], Color(0.05, 0.08, 0.075), 0.014, 0.010],
	["Green plaid", 2, [Color(0.09, 0.27, 0.16), Color(0.05, 0.07, 0.19), Color(0.80, 0.20, 0.14), Color(0.85, 0.80, 0.62)], Color(0.05, 0.10, 0.08), 0.014, 0.010],
	["Blue and white stripes", 3, [Color(0.92, 0.90, 0.85), Color(0.13, 0.30, 0.56), Color(0.52, 0.66, 0.80), Color.BLACK], Color(0.10, 0.22, 0.44), 0.014, 0.007],
	["Rainbow stripes", 4, [Color(0.74, 0.12, 0.13), Color(0.91, 0.47, 0.12), Color(0.95, 0.78, 0.24), Color(0.16, 0.50, 0.31)], Color(0.16, 0.13, 0.22), 0.016, 0.008],
	["Patchwork quilt", 6, [Color(0.90, 0.84, 0.72), Color(0.66, 0.16, 0.15), Color(0.16, 0.28, 0.45), Color(0.83, 0.61, 0.24)], Color(0.50, 0.12, 0.13), 0.022, 0.018],
	["Blue patchwork quilt", 6, [Color(0.90, 0.89, 0.85), Color(0.17, 0.31, 0.57), Color(0.47, 0.63, 0.78), Color(0.10, 0.16, 0.33)], Color(0.11, 0.20, 0.41), 0.022, 0.018],
]

static var _shader: Shader
static var _mats := {}


static func names() -> Array:
	return LOOKS.map(func(l: Array) -> String: return l[0])


static func thick(look: int) -> float:
	return LOOKS[clampi(look, 0, LOOKS.size() - 1)][5]


static func materials() -> Array:
	return range(LOOKS.size()).map(func(i: int) -> Material: return material(i))


static func material(look: int) -> ShaderMaterial:
	look = clampi(look, 0, LOOKS.size() - 1)
	if not _mats.has(look):
		if _shader == null:
			_shader = load("res://scripts/shader_ahead.gd").of(CLOTH.replace("NOISE", FS.NOISE))
		var l: Array = LOOKS[look]
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("kind", l[1])
		for i in 4:
			m.set_shader_parameter("c%d" % i, _ink(l[2][i]))
		m.set_shader_parameter("bind", _ink(l[3]))
		m.set_shader_parameter("bind_wide", l[4])
		_mats[look] = m
	return _mats[look]


static func _ink(c: Color) -> Vector3:
	return Vector3(pow(c.r, 2.2), pow(c.g, 2.2), pow(c.b, 2.2))


# UV: where on the cloth, meters from its middle. UV2: half its size. COLOR: r how open to the light, g how much it lies flat (then the
# creases it was folded along show), b how far from its edge (1: 10 cm or more).
const CLOTH := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform int kind = 0;
uniform vec3 c0 = vec3(0.8);
uniform vec3 c1 = vec3(0.5, 0.02, 0.02);
uniform vec3 c2 = vec3(0.0);
uniform vec3 c3 = vec3(0.0);
uniform vec3 bind = vec3(0.01);
uniform float bind_wide = 0.016;
NOISE
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
vec3 tip(vec3 nn, vec3 p, vec2 q, vec2 g) {
	vec3 px = dFdx(p); vec3 py = dFdy(p);
	vec2 qx = dFdx(q); vec2 qy = dFdy(q);
	float d = qx.x * qy.y - qx.y * qy.x;
	if (abs(d) < 1e-16) { return nn; }
	vec3 t = (px * qy.y - py * qx.y) / d;
	vec3 b = (py * qx.x - px * qy.x) / d;
	vec3 r1 = cross(b, nn); vec3 r2 = cross(nn, t);
	float k = dot(t, r1);
	if (abs(k) < 1e-12) { return nn; }
	vec3 lean = (g.x * r1 + g.y * r2) / k;
	float l = length(lean);
	return l < 1e4 ? normalize(nn - lean * min(1.0, 1.4 / max(l, 1e-6))) : nn;
}
// how much of a pixel (w wide, its middle at x) lies between a and b of a pattern that comes again at every whole number
float upto(float x, float a, float b) { return floor(x) * (b - a) + clamp(fract(x) - a, 0.0, b - a); }
float run(float x, float w, float a, float b) { w = max(w, 1e-4); return clamp((upto(x + w * 0.5, a, b) - upto(x - w * 0.5, a, b)) / w, 0.0, 1.0); }
// a number for a whole-numbered place (the same on every card; h3 gave neighbors much the same)
float h2(vec2 p, float s) {
	uint n = uint(int(p.x) + 4096) * 1597334677u ^ uint(int(p.y) + 4096) * 3812015801u ^ uint(int(s)) * 2798796415u;
	n = (n ^ (n >> 15u)) * 2246822519u; n = (n ^ (n >> 13u)) * 3266489917u; n ^= n >> 16u;
	return float(n & 0xffffffu) / 16777216.0;
}
vec2 turned(vec2 p, float a) { float c = cos(a); float s = sin(a); return vec2(c * p.x + s * p.y, c * p.y - s * p.x); }

// one bloom, 1 across the middle to its petals' tips: rgb and how much of it is here
vec4 bloom(vec2 p, float sort, float spin, vec3 a, vec3 b, vec3 heart, float w) {
	float r = length(p);
	if (r > 1.15) { return vec4(0.0); }
	float th = atan(p.y, p.x) + spin;
	float n = sort < 0.3 ? 6.0 : (sort < 0.55 ? 9.0 : (sort < 0.8 ? 13.0 : 5.0));
	float lobe = abs(cos(th * n * 0.5));
	float edge = (n > 10.0 ? 0.60 : 0.76) + (n > 10.0 ? 0.40 : 0.24) * pow(lobe, n > 10.0 ? 0.9 : 0.55);
	float on = 1.0 - smoothstep(-w, w, r - edge);
	float lobe2 = abs(cos((th + 0.3) * n * 0.5));
	float in_ = 1.0 - smoothstep(-w, w, r - edge * 0.62 * (0.78 + 0.22 * lobe2));
	vec3 col = mix(a, b, in_);
	// a stroke down each petal, and a gap between them
	float stroke = smoothstep(0.985 - w, 1.0, lobe) * smoothstep(0.30, 0.45, r) * (1.0 - smoothstep(0.62, 0.80, r));
	col = mix(col, b, stroke * 0.8 * (1.0 - in_));
	float gap = (1.0 - smoothstep(0.03, 0.10 + w * 2.0, lobe)) * smoothstep(0.34, 0.5, r) * (n > 10.0 ? 0.0 : 1.0);
	col = mix(col, a * 0.45, gap * 0.7);
	float core = 1.0 - smoothstep(-w, w, r - 0.24);
	vec3 seeds = mix(heart, heart * 0.35, step(0.6, h2(floor(p * 26.0), 4.0)) * (1.0 - smoothstep(0.02, 0.05, w)));
	col = mix(col, seeds, core);
	return vec4(col, on);
}
// a leaf from the origin along x, 1 long
float leaf(vec2 p, float fat, float w) {
	float x = clamp(p.x, 0.0, 1.0);
	float wide = fat * sqrt(max(x, 0.0)) * (1.0 - x) * 2.2;
	return (1.0 - smoothstep(-w, w, abs(p.y) - wide)) * step(0.0, p.x) * step(p.x, 1.0);
}
vec3 garden(vec2 uv, float w) {
	vec3 col = c0;
	bool night = dot(c0, vec3(1.0)) < 0.5;
	vec3 g1 = night ? vec3(0.01, 0.30, 0.31) : vec3(0.05, 0.16, 0.07);
	vec3 g2 = night ? vec3(0.13, 0.40, 0.10) : vec3(0.20, 0.32, 0.10);
	const float S = 0.205;
	vec2 q = uv / S;
	float pw = w / S;
	vec2 at = floor(q);
	for (int pass = 0; pass < 2; pass++) {
		for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) {
			vec2 c = at + vec2(float(x), float(y));
			vec2 mid = c + 0.5 + (vec2(h2(c, 1.0), h2(c, 2.0)) - 0.5) * 0.42;
			vec2 p = q - mid;
			float big = 0.40 + 0.16 * h2(c, 3.0);
			if (pass == 0) {
				float a = h2(c, 5.0) * 6.283;
				for (int k = 0; k < 3; k++) {
					vec2 lp = turned(p, a + float(k) * 2.2 + h2(c, 6.0 + float(k)));
					float on = leaf(lp / 0.88, 0.20, pw / 0.88);
					vec3 lc = mix(g1, g2, step(0.5, h2(c, 9.0 + float(k))));
					lc = mix(lc, lc * 1.9 + 0.02, (1.0 - smoothstep(0.008, 0.02 + pw, abs(lp.y))) * step(lp.x, 0.72));
					col = mix(col, lc, on);
				}
				// a sprig of dots
				vec2 sp = turned(p, a + 1.1 + h2(c, 12.0));
				for (int k = 0; k < 4; k++) {
					vec2 dp = sp - vec2(0.52 + 0.09 * float(k), 0.07 * sin(float(k) * 2.4));
					col = mix(col, c2 * 1.1, 1.0 - smoothstep(0.028 - pw, 0.028 + pw, length(dp)));
				}
			} else {
				float s = h2(c, 20.0); float pick = h2(c, 21.0);
				vec3 a = pick < 0.34 ? c1 : (pick < 0.62 ? c2 : (pick < 0.86 ? c3 : mix(c1, vec3(0.32, 0.10, 0.60), 0.8)));
				vec3 b = pick < 0.34 ? mix(c1, c3, 0.7) : (pick < 0.62 ? c1 * 0.9 + c2 * 0.35 : (pick < 0.86 ? mix(c3, c2, 0.55) : c3));
				vec3 heart = pick < 0.34 ? c2 * vec3(1.0, 1.25, 1.2) : (pick < 0.62 ? c0 * 0.4 + 0.015 : c2);
				vec4 f = bloom(p / big, s, h2(c, 22.0) * 6.283, a, b, heart, pw / big);
				col = mix(col, f.rgb, f.a);
			}
		} }
	}
	return col;
}
vec3 plaid(vec2 uv, float wu, float wv, float w, float threads) {
	const float S = 0.36;
	vec3 s[2];
	for (int i = 0; i < 2; i++) {
		float x = (i == 0 ? uv.x : uv.y) / S; float pw = (i == 0 ? wu : wv) / S;
		vec3 c = c0;
		c = mix(c, c1, run(x, pw, 0.06, 0.34));
		c = mix(c, c1, run(x, pw, 0.40, 0.44) + run(x, pw, 0.92, 0.96));
		c = mix(c, c2, run(x, pw, 0.655, 0.68));
		c = mix(c, c3, run(x, pw, 0.193, 0.207));
		s[i] = c;
	}
	// twill: the threads of one way and of the other, side by side
	return mix(s[0], s[1], mix(0.5, threads, 0.75 * seen(330.0, w)));
}
void fragment() {
	vec2 uv = UV;
	float wu = max(fwidth(uv.x), 0.0006); float wv = max(fwidth(uv.y), 0.0006);
	float w = max(wu, wv);
	float edge = COLOR.b * 0.1;
	// where the threads cross: slanting, as twill has it
	float threads = step(0.5, fract((uv.x + uv.y) * 330.0));
	vec2 g = vec2(0.0);                // how it slopes, over the cloth
	vec3 col = c0;
	float rough = 0.94;
	if (kind == 1) {
		const float S = 0.11;
		float a = run(uv.x / S + 0.25, wu / S, 0.0, 0.5); float b = run(uv.y / S + 0.25, wv / S, 0.0, 0.5);
		float half_ = a + b - 2.0 * a * b;
		float dye = (a + b) * 0.5 + half_ * (threads - 0.5) * 0.55 * seen(330.0, w);
		col = mix(c0, c1, dye);
	} else if (kind == 2) {
		col = plaid(uv, wu, wv, w, threads);
	} else if (kind == 3) {
		const float S = 0.17;
		float x = uv.x / S; float pw = wu / S;
		col = mix(col, c1, run(x, pw, 0.0, 0.40));
		col = mix(col, c2, run(x, pw, 0.50, 0.55) + run(x, pw, 0.85, 0.90));
	} else if (kind == 4) {
		const float S = 0.72;
		float x = uv.x / S; float pw = wu / S;
		vec3 blue = vec3(0.02, 0.13, 0.42); vec3 plum = vec3(0.16, 0.03, 0.22);
		col = c0 * run(x, pw, 0.0, 0.16) + c1 * run(x, pw, 0.16, 0.33) + c2 * run(x, pw, 0.33, 0.5) + c3 * run(x, pw, 0.5, 0.67) + blue * run(x, pw, 0.67, 0.84) + plum * run(x, pw, 0.84, 1.0);
		float thin = run(x * 6.0 + 0.04, pw * 6.0, 0.0, 0.08);
		col = mix(col, vec3(0.75, 0.70, 0.58), thin);
	} else if (kind == 5) {
		col = garden(uv, w * 0.7);
	} else if (kind == 6) {
		const float S = 0.21;
		vec2 q = uv / S; float pw = w / S;
		vec2 c = floor(q); vec2 f = fract(q);
		bool pieced = mod(c.x + c.y, 2.0) > 0.5;                       // every other patch is two triangles
		bool other = pieced && (mod(c.x, 2.0) > 0.5 ? f.x + f.y > 1.0 : f.x > f.y);
		float seam = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
		if (pieced) { seam = min(seam, abs(mod(c.x, 2.0) > 0.5 ? f.x + f.y - 1.0 : f.x - f.y) * 0.7071); }
		float pick = h2(c, other ? 31.0 : 30.0); float stuff = h2(c, other ? 33.0 : 32.0);
		vec3 a = pick < 0.26 ? c1 : (pick < 0.52 ? c2 : (pick < 0.76 ? c3 : c0)); 
		if (pieced && !other) { a = c0; }
		vec3 b = dot(a, vec3(0.33)) > 0.35 ? (h2(c, 34.0) < 0.5 ? c1 : c2) : c0;
		vec2 m = uv;
		float on = 0.0; float fine = 1.0;
		if (stuff < 0.24) {                                             // dots
			vec2 dq = turned(m, 0.785) / 0.019; float dw = w / 0.019;
			on = (1.0 - smoothstep(0.24 - dw, 0.24 + dw, length(fract(dq) - 0.5))); on = mix(0.18, on, seen(70.0, w));
		} else if (stuff < 0.46) {                                      // small checks
			on = (run(m.x / 0.022, wu / 0.022, 0.0, 0.5) + run(m.y / 0.022, wv / 0.022, 0.0, 0.5)) * 0.5;
		} else if (stuff < 0.64) {                                      // pinstripes
			on = run(m.x / 0.016, wu / 0.016, 0.0, 0.22);
		} else if (stuff < 0.84) {                                      // sprigs
			vec2 dq = m / 0.036; vec2 dc = floor(dq); float dw = w / 0.036;
			vec2 dp = fract(dq) - 0.5 - (vec2(h2(dc, 40.0), h2(dc, 41.0)) - 0.5) * 0.4;
			float th = atan(dp.y, dp.x) + h2(dc, 42.0) * 6.283;
			on = 1.0 - smoothstep(-dw, dw, length(dp) - 0.27 * (0.65 + 0.35 * abs(cos(th * 2.5))));
			on *= smoothstep(0.05, 0.09 + dw, length(dp)); on = mix(0.14, on, seen(38.0, w));
		}
		col = mix(a, b, on * 0.8);
		// puffed up between its seams, stitched beside them
		float puff = exp(-seam * 13.0);
		col *= 1.0 - 0.42 * puff;
		vec2 to = vec2(f.x < 1.0 - f.x ? f.x : -(1.0 - f.x), f.y < 1.0 - f.y ? f.y : -(1.0 - f.y));
		vec2 dir = abs(to.x) < abs(to.y) ? vec2(sign(to.x), 0.0) : vec2(0.0, sign(to.y));
		if (pieced) { vec2 dn = mod(c.x, 2.0) > 0.5 ? vec2(0.7071) : vec2(0.7071, -0.7071); float dd = dot(f - (mod(c.x, 2.0) > 0.5 ? vec2(0.5) : vec2(0.5)), dn); if (abs(dd) < min(abs(to.x), abs(to.y))) { dir = dn * sign(dd); } }
		g += dir * exp(-seam * 11.0) * 0.62;
		float along = abs(dir.x) > abs(dir.y) ? uv.y : uv.x;
		float stitch = (1.0 - smoothstep(0.006, 0.010 + pw, abs(seam - 0.045))) * step(0.42, fract(along / 0.011)) * seen(95.0, w);
		col = mix(col, c0 * 0.9 + 0.05, stitch * 0.7);
	}
	// its edge: bound with a band, or for a sheet a hem sewn down
	if (kind == 0) {
		float sewn = (1.0 - smoothstep(0.0008, 0.0016 + w, abs(edge - bind_wide))) * step(0.3, fract((abs(uv.x) > UV2.x - 0.1 ? uv.y : uv.x) / 0.007)) * seen(150.0, w);
		col *= 1.0 - 0.28 * sewn - 0.10 * (1.0 - smoothstep(0.0, 0.004 + w, abs(edge - bind_wide)));
	} else {
		float on = 1.0 - smoothstep(bind_wide - w * 0.6, bind_wide + w * 0.6, edge);
		col = mix(col, bind, on);
		col *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.004 + w, abs(edge - bind_wide))) * (1.0 - on);
	}
	// folded up small till now: the lines are still in it
	float flat_ = COLOR.g;
	vec2 crease = (fract(uv / 0.52 + 0.5) - 0.5) * 0.52;
	vec2 cr = exp(-abs(crease) / 0.007) * sign(crease) * vec2(1.0, -1.0);
	g += cr * 0.20 * flat_ * (kind == 6 ? 0.0 : 1.0);
	// never quite smooth
	float e = 0.012;
	vec3 at = vec3(uv * 9.0, 1.7);
	float n0 = n3(at); 
	g += vec2(n3(at + vec3(e * 9.0, 0.0, 0.0)) - n0, n3(at + vec3(0.0, e * 9.0, 0.0)) - n0) / e * 0.007;
	// its weave
	float weave = (h3(vec3(floor(uv * 640.0), 1.0)) - 0.5) * seen(500.0, w);
	col *= 1.0 + weave * 0.16;
	col *= 0.93 + 0.14 * n3(vec3(uv * 34.0, 4.0));
	if (!FRONT_FACING) { col = mix(col, vec3(dot(col, vec3(0.33))), 0.12) * 0.86; }
	NORMAL = tip(normalize(NORMAL), VERTEX, uv, g);
	ALBEDO = col * mix(0.45, 1.0, COLOR.r);
	AO = COLOR.r;
	ROUGHNESS = rough;
	SPECULAR = 0.16;
}
"""
