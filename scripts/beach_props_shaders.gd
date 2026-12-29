# The one material of the beach things (beach_props.gd; the shapes are in beach_props_shapes.gd): a whole prop is one mesh and one draw.
# What a face is made of sits in its vertex alpha (ink()), its color as seen in the rest; what is printed or woven brings colors of its
# own, and there the vertex color is only light and shade. UV is in metres unless KIND says otherwise.
# No textures: the stripes, the board's painting and the stickers are drawn here, so they stay sharp from a hand's breadth away.
extends RefCounted

const W = preload("res://scripts/winter_shaders.gd")   # (its noise)

const KIND := {
	"wood": 0,       # bleached by the sun: u along the grain, v across it, u over 50 a sawn end; UV2.x its own seed
	"paint": 1,      # the same wood, painted, worn through here and there (UV2.y 1: an edge)
	"cloth": 2,      # canvas: UV2.x 0 plain, 1 the lounger's stripes and badge
	"terry": 3,      # toweling: UV2.x which towel (towel() below; -1 plain, in the vertex color)
	"roll": 4,       # the end of a rolled towel: UV from its middle
	"vinyl": 5,      # blown up and glossy: UV2.x 1 the ring's stripes, 0 plain; UV2.y how far from a weld (ring: 0 the outer weld, 1 the inner; plain: metres)
	"metal": 6,
	"plastic": 7,    # UV2.y how glossy
	"cooler": 8,     # molded plastic: UV2.x 1 the body (stickers on what faces front), 2 the lid's top with its mark
	"rubber": 9,
	"rope": 10,      # u once round, v along; UV2.x its radius
	"straw": 11,     # plaits sewn round and round: u along, v counts the rows; UV2.x 1 a dyed zigzag, UV2.y how far up it
	"board": 12,     # the surfboard's painting: UV from its tail, UV2.y how far out to the rail (-1..1)
	"leather": 13,   # UV2.x half its width: stitched along both edges
	"ice": 14,
	"glass": 15,
	"lens": 16,      # v foot to top of a sunglass lens
	"lotion": 17,    # the sun cream's bottle and its label: UV from the label's middle
	"pad": 18,       # the grip on the board's tail
	"yarn": 19,      # fringe, pompoms
}


# A color carrying its substance.
static func ink(kind: String, c := Color.WHITE) -> Color:
	return Color(c.r, c.g, c.b, (KIND[kind] + 0.5) / 32.0)


const CODE := """
shader_type spatial;
render_mode cull_back, diffuse_burley;
varying vec3 lp;
varying vec3 ln;
NOISE
const vec3 ORANGE = vec3(0.93, 0.265, 0.12);
const vec3 WHITE = vec3(0.965, 0.945, 0.895);
const vec3 TURQ = vec3(0.045, 0.62, 0.65);
const vec3 DEEP = vec3(0.03, 0.29, 0.38);
void vertex() { lp = VERTEX; ln = NORMAL; }

float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }   // (is a pattern of f to the metre still wider than a dot?)
float ins(float d, float px) { return 1.0 - smoothstep(-px, px, d); }
vec2 spin(vec2 p, float a) { float c = cos(a); float s = sin(a); return vec2(p.x * c - p.y * s, p.x * s + p.y * c); }
// a stripe `duty` wide in the middle of every p metres; its average once it is too fine to see
float every(float x, float p, float duty, float px) {
	float t = abs(fract(x / p) - 0.5) * p;
	return mix(ins(t - p * duty * 0.5, px * 0.7), duty, smoothstep(0.35, 1.1, px / p));
}
float line(float x, float at, float hw, float px) { return ins(abs(x - at) - hw, px * 0.7); }

// ---- drawn things, about 1 out from the origin; under 0 inside
float seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a; vec2 ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
float bow(vec2 p, float r, float mid, float wide) {
	p = spin(p, -mid);
	if (abs(atan(p.y, p.x)) < wide) { return abs(length(p) - r); }
	return length(vec2(p.x, abs(p.y)) - r * vec2(cos(wide), sin(wide)));
}
float d_halo(vec2 p) { return (abs(length(p * vec2(1.0, 2.7)) - 0.82) - 0.17) * 0.55; }
float d_horns(vec2 p) {                                    // two of them, thick at the root, their tips turned in
	p = vec2(abs(p.x), p.y + 0.18);
	return max(max(length(p - vec2(0.05, 0.15)) - 0.85, 0.72 - length(p - vec2(-0.1, 0.5))), max(0.11 - p.x, -0.4 - p.y));
}
float d_mark(vec2 p) { return min(d_horns((p + vec2(0.0, 0.24)) / 0.88) * 0.88, d_halo((p - vec2(0.0, 0.64)) / 0.6) * 0.6); }   // (the house's sign: a halo over horns)
float d_trident(vec2 p) {
	float d = seg(p, vec2(0.0, -1.0), vec2(0.0, 0.8));
	d = min(d, bow(p - vec2(0.0, 0.3), 0.44, -1.5708, 1.5));
	vec2 a = vec2(abs(p.x), p.y);
	d = min(d, seg(a, vec2(0.44, 0.3), vec2(0.46, 0.62))) - 0.055;
	d = min(d, max(abs(p.x) * 1.7 + p.y - 1.06, 0.7 - p.y) * 0.52);
	return min(d, max(abs(a.x - 0.46) * 1.7 + p.y - 0.86, 0.52 - p.y) * 0.52);
}
float d_palm(vec2 p) {
	float bend = 0.11 * (p.y + 0.9) * (p.y + 0.9);
	float d = max(abs(p.x - bend + 0.12) - mix(0.085, 0.05, clamp(p.y + 0.9, 0.0, 1.0)), max(p.y - 0.28, -0.95 - p.y));
	vec2 c = p - vec2(0.03, 0.26);
	for (int i = 0; i < 7; i++) {
		float a = -0.08 + 0.55 * float(i);
		vec2 dir = vec2(cos(a), sin(a) * 0.8);
		vec2 q = c;
		float l = length(q) / 0.72;
		q.y += 0.34 * l * l;                               // (each frond hangs from halfway)
		float t = clamp(dot(q, dir) / 0.72, 0.0, 1.0);
		d = min(d, length(q - dir * 0.72 * t) - 0.105 * sin(3.14159 * pow(t, 0.7)) * step(0.001, t));
	}
	return d;
}
// S P F 6
float d_s(vec2 p) { return min(bow(p - vec2(0.0, 0.21), 0.21, 2.5, 2.15), bow(p + vec2(0.0, 0.21), 0.21, -0.64, 2.15)); }
float d_p(vec2 p) { return min(min(seg(p, vec2(-0.2, -0.42), vec2(-0.2, 0.42)), bow(p - vec2(0.0, 0.19), 0.23, 0.0, 1.57)), min(seg(p, vec2(-0.2, 0.42), vec2(0.0, 0.42)), seg(p, vec2(-0.2, -0.04), vec2(0.0, -0.04)))); }
float d_f(vec2 p) { return min(seg(p, vec2(-0.18, -0.42), vec2(-0.18, 0.42)), min(seg(p, vec2(-0.18, 0.42), vec2(0.2, 0.42)), seg(p, vec2(-0.18, 0.02), vec2(0.13, 0.02)))); }
float d_6(vec2 p) { return min(abs(length(p + vec2(0.0, 0.19)) - 0.23), bow(p - vec2(0.4, -0.19), 0.63, 2.55, 0.59)); }

// what shiny things have to show here: a turquoise sky with a few clouds, the bright line of the sea, sand
vec3 shore(vec3 r, float b) {
	vec3 sky = mix(vec3(0.78, 0.94, 0.97), vec3(0.2, 0.6, 0.88), smoothstep(0.0, 0.8 + b, r.y));
	float cl = smoothstep(0.45, 0.72, n3(vec3(r.xz / (abs(r.y) + 0.4) * 1.7, 2.0))) * smoothstep(0.06, 0.3, r.y);
	sky = mix(sky, vec3(1.0), cl * 0.75 * (1.0 - b));
	vec3 sand = mix(vec3(0.93, 0.83, 0.64), vec3(0.6, 0.5, 0.37), smoothstep(0.0, -0.9, r.y));
	return mix(sand, sky, smoothstep(-0.05 - b, 0.05 + b, r.y));
}

// ---- woven
vec3 towel(vec2 q, int k, float px) {
	vec3 c;
	if (k == 0) {                                          // the lounger's: turquoise, white stripes in pairs
		c = mix(TURQ, WHITE, every(q.x, 0.118, 0.36, px));
		c = mix(c, TURQ * 0.85, every(q.x, 0.118, 0.09, px));
	} else if (k == 1) {                                   // broad red-orange and white
		c = mix(WHITE, ORANGE, every(q.x, 0.112, 0.55, px));
		c = mix(c, vec3(1.0, 0.72, 0.3), every(q.x + 0.056, 0.112, 0.07, px));
	} else if (k == 2) {                                   // turquoise, white bands across it
		c = mix(TURQ, WHITE, every(q.y, 0.105, 0.3, px));
		c = mix(c, DEEP, every(q.y, 0.105, 0.08, px));
		c = mix(c, DEEP, every(q.y + 0.0525, 0.105, 0.05, px));
	} else if (k == 3) {                                   // sun yellow and cream, a fine coral line
		c = mix(WHITE, vec3(1.0, 0.73, 0.2), every(q.x, 0.074, 0.52, px));
		c = mix(c, ORANGE, every(q.x + 0.037, 0.074, 0.12, px));
	} else {                                               // the best one: white, its borders striped, the house's sign woven in its middle
		c = WHITE;
		float a = abs(q.x);
		c = mix(c, TURQ, max(line(a, 0.2, 0.021, px), line(a, 0.246, 0.012, px)));
		c = mix(c, ORANGE, max(line(a, 0.167, 0.0055, px), line(a, 0.2275, 0.0035, px)));
		c = mix(c, ORANGE, ins(d_mark(q / 0.088), px / 0.088 * 0.7));
	}
	return c;
}
float loops(vec2 q, float s) { return n3(vec3(q * 430.0, s)) * 0.62 + n3(vec3(q * vec2(1000.0, 760.0), s + 5.0)) * 0.38; }

float grain(vec2 q, float s) {
	float a = n3(vec3(q.x * 4.5, q.y * 62.0 + n3(vec3(q.x * 3.0, q.y * 9.0, s)) * 5.0, s));
	return a * 0.65 + 0.35 * n3(vec3(q.x * 19.0, q.y * 310.0, s + 9.0));
}

// ---- the board's painting: p from its tail
vec3 painting(vec2 p, float px) {
	vec3 c = mix(vec3(1.0, 0.9, 0.62), vec3(1.0, 0.66, 0.36), smoothstep(0.95, 1.3, p.y));
	c = mix(c, vec3(0.95, 0.36, 0.17), smoothstep(1.25, 1.62, p.y));
	c = mix(c, vec3(0.8, 0.13, 0.13), smoothstep(1.6, 1.92, p.y));
	vec2 r = p - vec2(0.0, 1.03);
	float l = length(r);
	float ray = atan(r.x, r.y) * 3.8197;                   // (24 rays round)
	c = mix(c, mix(vec3(1.0, 0.95, 0.76), c, smoothstep(0.2, 0.85, l) * 0.55), ins((abs(fract(ray) - 0.5) - 0.25) * l / 3.8, px * 0.7) * 0.75);
	c = mix(c, WHITE, ins(l - 0.158, px));
	c = mix(c, vec3(1.0, 0.72, 0.16), ins(l - 0.148, px));
	c = mix(c, vec3(1.0, 0.84, 0.35), ins(l - 0.112, px));
	c = mix(c, vec3(1.0, 0.93, 0.6), ins(l - 0.07, px));
	float hl = d_halo((p - vec2(0.0, 1.292)) / 0.135);      // its halo
	c = mix(c, WHITE, ins(hl - 0.075, px / 0.135));
	c = mix(c, vec3(0.98, 0.62, 0.1), ins(hl, px / 0.135));
	c = mix(c, vec3(1.0, 0.86, 0.42), ins(hl + 0.045, px / 0.135));
	for (int i = 0; i < 4; i++) {                          // four seas, one before the other, a pair of tiny horns on every crest
		float fi = float(i);
		float wide = 0.128 + 0.016 * fi;
		float x = p.x / wide + 0.5 * mod(fi, 2.0);
		float id = floor(x + 0.5);
		float f = x - id;                                  // (0 on the crest)
		float up = pow(max(1.0 - abs(f) * 2.0, 0.0), 1.9);
		float top = 1.015 - 0.165 * fi + 0.014 * sin(id * 2.3 + fi);
		float y = 0.953 - 0.165 * fi + (top - 0.953 + 0.165 * fi) * up;
		float d = (p.y - y) * 0.72;
		vec3 sea = mix(vec3(0.42, 0.86, 0.83), vec3(0.02, 0.24, 0.36), fi / 3.0);
		float hd = d_horns(vec2(f * wide, p.y - top - 0.0105) / 0.026) * 0.026;
		c = mix(c, WHITE, ins(hd - 0.0032, px * 0.7));
		c = mix(c, ORANGE, ins(hd, px * 0.7));
		c = mix(c, sea, ins(d, px * 0.7));
		c = mix(c, WHITE, ins(abs(d + 0.0055) - 0.0055, px * 0.7));
		c = mix(c, mix(sea, WHITE, 0.5), min(ins(abs(d + 0.026) - 0.0026, px * 0.7) + ins(abs(d + 0.041) - 0.0016, px * 0.7) * 0.7, 1.0));
	}
	return c;
}
vec3 underside(vec2 p, float px) {
	vec3 c = WHITE;
	float a = abs(p.x);
	c = mix(c, TURQ, ins(a - 0.036, px * 0.7));
	c = mix(c, ORANGE, line(a, 0.06, 0.011, px));
	c = mix(c, vec3(1.0, 0.72, 0.2), line(a, 0.084, 0.0055, px));
	float r = length(p - vec2(0.0, 1.32));
	c = mix(c, WHITE, ins(r - 0.142, px));
	c = mix(c, ORANGE, ins(r - 0.13, px));
	c = mix(c, WHITE, ins(abs(r - 0.117) - 0.0028, px * 0.7));
	return mix(c, WHITE, ins(d_mark((p - vec2(0.0, 1.312)) / 0.088), px / 0.088 * 0.7));
}

// ---- the cooler's stickers: rgb and how much of one is here
vec4 stickers(vec2 q, float px) {
	vec4 o = vec4(0.0);
	vec2 a = spin(q - vec2(-0.175, 0.19), 0.16) / 0.058;    // a halo over a cloud, round
	float pa = px / 0.058;
	float r = length(a);
	vec3 c = mix(vec3(0.99, 0.93, 0.78), vec3(1.0, 0.8, 0.45), smoothstep(-0.8, 0.9, a.y));
	c = mix(c, WHITE, ins(min(min(length(a + vec2(0.34, 0.44)) - 0.27, length(a + vec2(-0.02, 0.32)) - 0.34), min(length(a + vec2(-0.4, 0.46)) - 0.25, max(abs(a.x) - 0.5, abs(a.y + 0.6) - 0.12))), pa));
	c = mix(c, vec3(0.93, 0.54, 0.06), ins(d_halo((a - vec2(0.0, 0.34)) / 0.62) * 0.62, pa));
	c = mix(c, ORANGE, ins(abs(r - 0.93) - 0.05, pa));
	o = mix(o, vec4(c, 1.0), ins(r - 1.0, pa));
	vec2 b = spin(q - vec2(0.012, 0.168), -0.3) / 0.074;     // a trident, cut out along its shape
	float pb = px / 0.074;
	float d = d_trident(b);
	c = mix(WHITE, vec3(0.1, 0.05, 0.06), ins(d - 0.05, pb));
	c = mix(c, vec3(0.86, 0.09, 0.07), ins(d, pb));
	o = mix(o, vec4(c, 1.0), ins(d - 0.14, pb));
	vec2 e = spin(q - vec2(0.186, 0.19), -0.1) / 0.063;      // a palm before the sunset
	float pe = px / 0.063;
	r = length(e);
	c = mix(vec3(1.0, 0.8, 0.3), vec3(0.93, 0.26, 0.3), smoothstep(-0.5, 0.75, e.y));
	c = mix(c, vec3(1.0, 0.95, 0.7), ins(length(e - vec2(0.3, -0.12)) - 0.3, pe));
	c = mix(c, vec3(0.05, 0.42, 0.5), ins(e.y + 0.42, pe));
	c = mix(c, WHITE, ins(abs(e.y + 0.56 + 0.03 * sin(e.x * 14.0)) - 0.022, pe));
	c = mix(c, vec3(0.05, 0.13, 0.17), ins(max(d_palm((e + vec2(0.16, 0.0)) / 0.82) * 0.82, r - 0.9), pe));
	c = mix(c, WHITE, ins(0.88 - r, pe));
	o = mix(o, vec4(c, 1.0), ins(r - 1.0, pe));
	return o;
}

void fragment() {
	int kind = int(COLOR.a * 32.0);
	vec3 col = COLOR.rgb;
	vec2 q = UV;
	vec3 e1 = dFdx(VERTEX); vec3 e2 = dFdy(VERTEX);
	vec2 qx = dFdx(UV); vec2 qy = dFdy(UV);
	float w = length(fwidth(lp)) + 1e-6;
	float pq = max(length(qx), length(qy)) + 1e-6;
	float dv2 = fwidth(UV2.y) + 1e-6;
	vec3 N = NORMAL;
	float ndv = clamp(dot(N, VIEW), 0.0, 1.0);
	mat3 inv = mat3(INV_VIEW_MATRIX);
	vec3 rv = inv * reflect(-VIEW, N);
	float rim = pow(1.0 - ndv, 4.0);
	vec2 g = vec2(0.0);                                    // how a height drawn over q slopes
	vec3 g3 = vec3(0.0);                                   // how one drawn in the prop's own space does
	float rough = 0.7; float spec = 0.35; float metal = 0.0;
	vec3 glow = vec3(0.0);
	float sd = UV2.x * 57.0;

	if (kind <= 1) {                                       // ---- wood, bare or painted
		bool cut = q.x > 50.0;
		vec3 bare = kind == 0 ? col : vec3(0.8, 0.68, 0.5);
		if (cut) {
			float rr = length((q - vec2(100.0, 0.0)) * vec2(1.0, 1.6) + vec2(0.02, 0.05 + 0.01 * UV2.x));
			float ring = 0.5 + 0.5 * sin(rr * 1500.0 + n3(vec3(q * 40.0, sd)) * 3.0);
			bare *= mix(0.72, 0.6 + 0.2 * ring, seen(240.0, w));
		} else {
			float a = grain(q, sd);
			float h = 0.0004;
			g.y = (grain(q + vec2(0.0, h), sd) - a) / h * 0.00042 * seen(310.0, w);
			float pale = n3(vec3(q.x * 2.6, q.y * 13.0, sd + 21.0));
			bare = mix(bare, vec3(dot(bare, vec3(0.33))) * vec3(1.12, 1.07, 0.98), 0.1 + 0.38 * smoothstep(0.35, 0.85, pale));
			bare *= 1.1 - 0.32 * smoothstep(0.4, 0.88, a);
			float split = 1.0 - smoothstep(0.0, 0.035, abs(n3(vec3(q.x * 1.7, q.y * 36.0, sd + 3.0)) - 0.5));
			split *= smoothstep(0.56, 0.72, n3(vec3(q.x * 7.0, q.y * 24.0, sd + 13.0)));
			bare *= 1.0 - 0.5 * split * seen(150.0, w);
		}
		if (kind == 1) {
			float wear = n3(vec3(q.x * 26.0, q.y * 120.0, sd)) * 0.6 + n3(vec3(q * 60.0, sd + 2.0)) * 0.4;
			float on = smoothstep(0.24, 0.31, wear - 0.24 * UV2.y);
			col *= 0.93 + 0.13 * n3(vec3(q.x * 9.0, q.y * 200.0, sd));
			col = mix(bare * 0.95, col, on);
			rough = mix(0.8, 0.5, on);
		} else {
			col = bare;
			rough = 0.8;
		}
		spec = 0.25;
	} else if (kind == 2) {                                // ---- canvas
		if (UV2.x > 0.5) {
			float px = pq / 0.163;
			float od = ins(abs(fract(q.x / 0.163 + 0.5) - 0.5) - 0.25, px * 0.7);   // (white down the middle)
			vec3 c = mix(ORANGE, WHITE, mix(od, 0.5, smoothstep(0.35, 1.1, px)));
			vec2 m = (q - vec2(0.0, 0.335)) * vec2(1.0, -1.0);         // the badge on its back
			float r = length(m);
			c = mix(c, TURQ, ins(r - 0.082, pq));
			c = mix(c, vec3(1.0, 0.83, 0.42), max(ins(abs(r - 0.074) - 0.0022, pq * 0.7), ins(d_mark((m + vec2(0.0, 0.006)) / 0.056), pq / 0.056 * 0.7)));
			col = c * col;
		}
		float f = seen(700.0, pq);
		col *= mix(1.0, 0.86 + 0.24 * (0.5 + 0.25 * (sin(q.x * 4400.0) + sin(q.y * 4400.0))), f);
		col *= 0.95 + 0.09 * n3(lp * 34.0);
		g = vec2(cos(q.x * 4400.0), cos(q.y * 4400.0)) * 0.13 * f;
		col += col * rim * 0.25;
		rough = 0.85; spec = 0.2;
	} else if (kind == 3 || kind == 4) {                   // ---- toweling
		if (kind == 4) {                                   // rolled up: its layers, seen from the end
			float t = length(q) / 0.0092 - atan(q.y, q.x) / 6.28318;
			float fr = abs(fract(t) - 0.5) * 2.0;
			col *= mix(0.75, 1.06 - 0.62 * smoothstep(0.55, 1.0, fr), seen(110.0, w));
		} else if (UV2.x > -0.5) {
			col *= towel(q, int(UV2.x + 0.5), pq);
		}
		float h = 0.0006;
		float a = loops(q, sd);
		float f = seen(430.0, pq);
		g = vec2(loops(q + vec2(h, 0.0), sd) - a, loops(q + vec2(0.0, h), sd) - a) / h * 0.0009 * f;
		col *= mix(0.95, 0.66 + 0.56 * a, f);
		col *= 0.93 + 0.12 * n3(lp * 26.0);
		col += col * pow(1.0 - ndv, 2.5) * 0.3;            // (the light catches in its nap)
		rough = 0.95; spec = 0.1;
	} else if (kind == 5) {                                // ---- vinyl, blown up tight
		float d = UV2.y;
		if (UV2.x > 0.5) {
			d = min(UV2.y, 1.0 - UV2.y) * 0.44;
			float s = q.x / 0.16755 + UV2.y * 0.62;           // (12 round a middle circle of 0.32, twisted like a sweet)
			float px = pq / 0.16755;
			float f = fract(s);
			float od = step(1.0, mod(s, 2.0));
			vec3 c = mix(ORANGE, WHITE, od);
			c = mix(c, TURQ, ins(min(f, 1.0 - f) - 0.045, px * 0.7));
			if (od > 0.5) {                                 // on the white: halos and horns, turn about
				vec2 m = vec2((f - 0.5) * 0.16755, (0.42 - UV2.y) * 0.44) / 0.034;
				bool ha = mod(floor(s * 0.5), 2.0) < 0.5;
				c = mix(c, ha ? vec3(0.96, 0.6, 0.1) : ORANGE, ins(ha ? d_halo(m) : d_horns(m), pq / 0.034 * 0.7));
			}
			col *= c;
		}
		// it puckers along its welds
		float near = exp(-d / 0.014);
		float ph = q.x * 330.0 + 2.2 * sin(q.x * 61.0) + 1.7 * sin(q.x * 23.0);
		g.x = cos(ph) * 0.34 * near * seen(60.0, pq);
		col *= 1.0 - 0.13 * near * (0.5 + 0.5 * sin(ph)) - 0.22 * ins(d - 0.0035, w * 0.7);
		col *= 0.9 + 0.12 * pow(1.0 - ndv, 2.0);
		col = mix(col, shore(rv, 0.05), 0.06 + 0.5 * rim);
		rough = 0.14; spec = 0.6;
	} else if (kind == 6) {                                // ---- brass, steel
		float m = n3(lp * 70.0) * 0.6 + n3(lp * 210.0) * 0.4;
		float lum = dot(shore(rv, 0.12), vec3(0.3, 0.5, 0.2));
		col *= 0.34 + 0.86 * lum * lum + 0.1 * m;
		col = mix(col, col * vec3(0.62, 0.56, 0.46), smoothstep(0.55, 0.8, m) * 0.5);
		col += col * rim * 0.4;
		rough = 0.24 + 0.2 * m; spec = 0.6; metal = 0.25;
	} else if (kind == 7) {                                // ---- plastic
		col = mix(col, shore(rv, 0.2), (0.04 + 0.4 * rim) * UV2.y);
		rough = mix(0.62, 0.2, UV2.y); spec = 0.45;
	} else if (kind == 8) {                                // ---- the cooler
		float h = 0.0009;
		float a = n3(lp * 620.0);
		g3 = (vec3(n3((lp + vec3(h, 0.0, 0.0)) * 620.0), n3((lp + vec3(0.0, h, 0.0)) * 620.0), n3((lp + vec3(0.0, 0.0, h)) * 620.0)) - a) * 0.16 * seen(620.0, w);
		rough = 0.46; spec = 0.45;
		float sc = smoothstep(0.72, 0.8, n3(vec3(lp.x * 40.0, lp.y * 330.0, lp.z * 40.0))) * smoothstep(0.55, 0.75, n3(lp * 9.0));   // (scuffs)
		col = mix(col, vec3(dot(col, vec3(0.33))) * 0.6 + 0.4, sc * 0.35);
		if (UV2.x > 0.5 && UV2.x < 1.5 && ln.z > 0.93) {
			vec4 s = stickers(q, pq);
			float worn = smoothstep(0.86, 0.9, n3(vec3(q * 140.0, 3.0))) * 0.22;
			col = mix(col, s.rgb * (1.0 - 0.1 * n3(vec3(q * 30.0, 1.0))), s.a * (1.0 - worn));
			g3 *= 1.0 - 0.8 * s.a;
			rough = mix(rough, 0.25, s.a);
		} else if (UV2.x > 1.5) {                          // its mark, let into the lid
			float m = max(ins(d_mark(q / 0.085) * 0.085, pq * 0.8), ins(abs(length(q) - 0.112) - 0.0035, pq * 0.8));
			col = mix(col, TURQ, m * 0.92);
		}
		col = mix(col, shore(rv, 0.35), 0.03 + 0.35 * rim);
	} else if (kind == 9) {                                // ---- rubber
		col *= 0.85 + 0.25 * n3(lp * 90.0);
		col = mix(col, vec3(0.72, 0.63, 0.48), 0.22 * smoothstep(0.45, 0.8, n3(lp * 38.0)));   // (sand in it)
		rough = 0.8; spec = 0.25;
	} else if (kind == 10) {                               // ---- rope, three strands
		float r = max(UV2.x, 0.002);
		float tw = q.x * 3.0 + q.y / r / 8.5;
		float t = fract(tw);
		col *= mix(0.86, 0.42 + 0.66 * sqrt(max(sin(t * 3.14159), 0.0)), seen(0.35 / r, w));
		col *= 0.88 + 0.22 * n3(vec3(t * 9.0, q.y * 300.0, floor(tw)));
		rough = 0.85; spec = 0.2;
	} else if (kind == 11) {                               // ---- straw: a flat plait, sewn round and round
		float v = fract(q.y);
		float row = floor(q.y);
		float hf = step(0.5, v);
		float t = q.x / 0.0165 + mix(v, 1.0 - v, hf) * 1.5 + hf * 0.5 + row * 0.37;
		float px = w / 0.0165;
		float id = floor(t);
		float s = fract(t);
		if (UV2.x > 0.5) {                                 // dyed: a zigzag round it, and a line above and below
			float zz = abs(fract(q.x / 0.1096) - 0.5) * 2.0;
			float at = UV2.y;
			col = mix(col, TURQ * 0.95, 0.9 * ins(abs(at - 0.24 - 0.52 * zz) - 0.13, 0.03));
			col = mix(col, ORANGE, 0.9 * max(ins(at - 0.075, 0.02), ins(0.925 - at, 0.02)));
		}
		col *= mix(1.0, 0.8 + 0.34 * h3(vec3(mod(id, 211.0), row, hf)), seen(60.0, w));
		float gap = sqrt(max(sin(s * 3.14159), 0.0)) * smoothstep(0.0, 0.12, min(v, 1.0 - v));
		col *= mix(0.86, 0.44 + 0.62 * gap, 1.0 - smoothstep(0.3, 1.1, px));
		float fib = n3(vec3(s * 16.0, t * 1.2 + v * 6.0, mod(id, 211.0)));
		col *= mix(1.0, 0.86 + 0.26 * fib, 1.0 - smoothstep(0.05, 0.25, px));
		g.x = cos(s * 3.14159) * 0.6 * (1.0 - smoothstep(0.25, 0.8, px));
		rough = 0.68; spec = 0.35;
	} else if (kind == 12) {                               // ---- the surfboard
		float e = abs(UV2.y);
		bool deck = ln.z > 0.0;
		vec3 c = deck ? painting(q, pq) : underside(q, pq);
		float pe = max(dv2, 1e-4);
		c = mix(c, WHITE, 1.0 - ins(e - 0.875, pe));         // white rails, a line inside them
		c = mix(c, deck ? DEEP : ORANGE, ins(abs(e - 0.9) - 0.011, pe * 0.7));
		c = mix(c, vec3(0.42, 0.24, 0.12), line(q.x, 0.0, 0.0021, pq) * (deck ? 0.75 : 0.35));    // the stringer, under the glass
		col *= c * (0.985 + 0.03 * n3(lp * 14.0));
		col = mix(col, shore(rv, 0.04), 0.05 + 0.55 * rim);
		rough = 0.12; spec = 0.6;
	} else if (kind == 13) {                               // ---- leather
		float h = 0.0008;
		float a = n3(lp * 420.0);
		g3 = (vec3(n3((lp + vec3(h, 0.0, 0.0)) * 420.0), n3((lp + vec3(0.0, h, 0.0)) * 420.0), n3((lp + vec3(0.0, 0.0, h)) * 420.0)) - a) * 0.5 * seen(420.0, w);
		col *= 0.8 + 0.3 * n3(lp * 45.0) + 0.1 * a;
		if (UV2.x > 0.0) {
			float st = ins(abs(abs(q.y) - UV2.x + 0.0042) - 0.0008, pq * 0.7) * every(q.x, 0.0072, 0.66, pq);
			col = mix(col, vec3(0.95, 0.87, 0.7), st * (1.0 - smoothstep(0.0012, 0.004, pq)));
		}
		rough = 0.55; spec = 0.4;
	} else if (kind == 14) {                               // ---- ice
		float ck = 1.0 - smoothstep(0.0, 0.07, abs(n3(lp * 55.0) - 0.5));
		float cloud = smoothstep(0.35, 0.75, n3(lp * 31.0 + 4.0));
		col = mix(col, vec3(0.97, 0.995, 1.0), 0.45 * cloud + 0.3 * ck);
		col = mix(col, shore(rv, 0.02), 0.22 + 0.55 * rim);
		glow = pow(max(col, vec3(0.0)), vec3(2.2)) * 0.12;                   // (the light goes through it)
		rough = 0.07; spec = 0.7;
	} else if (kind == 15) {                               // ---- a bottle's glass, with the light behind it
		col *= 0.55 + 0.85 * pow(ndv, 1.5);
		col = mix(col, shore(rv, 0.02), 0.1 + 0.6 * rim);
		glow = pow(max(col, vec3(0.0)), vec3(2.2)) * 0.1;
		rough = 0.06; spec = 0.7;
	} else if (kind == 16) {                               // ---- a sunglass lens
		col = mix(col * 1.9, col * 0.55, smoothstep(0.1, 0.9, q.y));
		col = mix(col, shore(rv, 0.0), 0.1 + 0.6 * rim);
		rough = 0.05; spec = 0.8;
	} else if (kind == 17) {                               // ---- the sun cream
		if (abs(q.y) < 0.044 && UV2.x > 0.5) {
			vec2 m = q / 0.0125;
			float px = pq / 0.0125;
			col = mix(col, WHITE, ins(abs(q.y) - 0.042, pq));
			vec2 t = m - vec2(0.0, 1.85);                    // a small sun with horns
			col = mix(col, ORANGE, ins(min(length(t + vec2(0.0, 0.1)) - 0.62, d_horns((t - vec2(0.0, 0.62)) / 0.62) * 0.62), px));
			t = m * 0.78 + vec2(0.0, 0.05);
			col = mix(col, DEEP, ins(min(min(d_s(t + vec2(0.62, 0.0)), d_p(t)), d_f(t - vec2(0.62, 0.0))) - 0.075, px));
			t = m * 0.62 + vec2(0.0, 1.13);
			col = mix(col, ORANGE, ins(min(min(d_6(t + vec2(0.68, 0.0)), d_6(t)), d_6(t - vec2(0.68, 0.0))) - 0.1, px));
			col = mix(col, TURQ, max(line(q.y, -0.0375, 0.0018, pq), line(q.y, 0.0375, 0.0018, pq)));
		}
		col = mix(col, shore(rv, 0.15), 0.04 + 0.4 * rim);
		rough = 0.25; spec = 0.5;
	} else if (kind == 18) {                               // ---- the grip: cut in little diamonds
		vec2 f = abs(fract(spin(q, 0.7854) / 0.0125) - 0.5);
		float px = pq / 0.0125;
		float gv = smoothstep(0.36 - px, 0.46 + px, max(f.x, f.y));
		col *= mix(1.0 - 0.5 * gv, 0.84, smoothstep(0.3, 1.0, px));
		col *= 0.9 + 0.18 * n3(lp * 160.0);
		rough = 0.85; spec = 0.2;
	} else {                                               // ---- yarn
		float t = 0.5 + 0.5 * sin((q.x * 3.0 + q.y * 420.0) * 6.28318);
		col *= mix(0.92, 0.7 + 0.38 * t, seen(420.0, w));
		col *= 0.9 + 0.18 * n3(lp * 240.0);
		col += col * rim * 0.25;
		rough = 0.95; spec = 0.1;
	}

	// the slopes, turned into the way it faces
	float det2 = qx.x * qy.y - qx.y * qy.x;
	if (abs(det2) > 1e-14) {
		vec3 t = (e1 * qy.y - e2 * qx.y) / det2;
		vec3 b = (e2 * qx.x - e1 * qy.x) / det2;
		vec3 r1 = cross(b, N); vec3 r2 = cross(N, t);
		float det = dot(t, r1);
		if (abs(det) > 1e-9) { N = normalize(N - (g.x * r1 + g.y * r2) / det); }
	}
	N = normalize(N - (VIEW_MATRIX * MODEL_MATRIX * vec4(g3, 0.0)).xyz);
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = glow;
	NORMAL = N;
}
"""

static var _mat: ShaderMaterial


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://scripts/shader_ahead.gd").of(CODE.replace("NOISE", W.NOISE))
	return _mat
