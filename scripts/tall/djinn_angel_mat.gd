# The Blessed Djinn's paint (djinn_angel.gd): MAIN for his clothes, skin and gear, WING for the forged wings, FIRE for the burning blade.
# What ties them together is heat: steel that has been hot keeps its colors (straw, bronze, violet, blue: temper()), and every weld is
# a row of stacked coins (coins()). Metal carries its own painted reflections (metal()), as the crowns' does: a really metallic surface
# only mirrors a flat sky. Colors are written as seen and turned linear once at the end (L).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")

const P_SKIN := 0.0      # his chest, arms, hands, neck
const P_CLOTH := 1.0     # the vest: ivory, its back faces the teal lining. COLOR.r 1 the gold edge, .g: 0 plain, 0.5 a border of flames,
                         # 1 teal cloth with a fine gold line (the collar)
const P_SASH := 2.0      # teal silk. UV.y across it, UV.x along; COLOR.r the gold edge, .g 1 a hanging end (stripes, its foot gold)
const P_LEATHER := 3.0   # COLOR.g: 0 saddle brown, 0.5 dark, 1 the scarred apron; .b 1: stitches along the edges
const P_GOLD := 4.0      # hammered. COLOR.g: 0 gold, 1 brass
const P_STEEL := 5.0     # COLOR.g: 0 plain, 1 tempered from its edges in; .b 1 duller, out of the forge (the bracer)
const P_TROUSER := 6.0   # ivory. UV.x round the leg, UV2 (height, side), COLOR.r 0 in a fold, 1 on a ridge
const P_BOOT := 7.0      # COLOR.g 1 the sole, .b 1 the shaft
const P_WOOD := 8.0      # walnut (UV2.x metres along it)
const P_STONE := 9.0     # the stone at his neck, a slow light in it
const P_CORD := 10.0
const P_BEAD := 11.0     # a weld (UV2.x metres along it, UV.x round)
const P_GLASS := 12.0    # the goggles' (UV from its middle, -1..1)
const P_WRAP := 13.0     # the headwrap. UV.y across a fold, UV.x along (metres); COLOR.r its edge, .g 1 the gold-threaded one
const P_TIP := 14.0      # a glowing tip


static func main(skin: String, two_sided := false) -> ShaderMaterial:
	return K.material("djinn_angel" + ("_2" if two_sided else ""),
			"shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "") + M.bone_code() + COMMON + MAIN, {"skin_col": Color(skin)})


static func wing() -> ShaderMaterial:
	return K.material("djinn_angel_wing", "shader_type spatial;\nrender_mode cull_disabled, diffuse_burley;\n" + COMMON + WING)


static func fire() -> ShaderMaterial:
	return K.material("djinn_angel_fire", "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;\n" + COMMON + FIRE)


const COMMON := """
varying vec3 rp;
varying float part;
varying vec4 vc;
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
uint _vh(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
float _vr(ivec3 c) { return float(_vh(uvec3(c + ivec3(4096))) & 16777215u) / 16777215.0; }
float vn(vec3 p) {
	ivec3 i = ivec3(floor(p)); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(_vr(i), _vr(i + ivec3(1, 0, 0)), f.x), mix(_vr(i + ivec3(0, 1, 0)), _vr(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(_vr(i + ivec3(0, 0, 1)), _vr(i + ivec3(1, 0, 1)), f.x), mix(_vr(i + ivec3(0, 1, 1)), _vr(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
float ga(float x, float s) { return exp(-(x / s) * (x / s)); }
vec3 bump(vec3 n, vec3 pos, float h) {
	vec3 dx = dFdx(pos); vec3 dy = dFdy(pos);
	vec3 r1 = cross(dy, n); vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	vec3 o = abs(det) * n - g;
	return dot(o, o) > 1e-20 ? normalize(o) : n;
}
float line(float d, float w) { float fw = fwidth(d); return 1.0 - smoothstep(w - fw * 0.5, w + fw, abs(d)); }
// a metal's dark, body and light tones by the way its reflection looks (up: sky, down: ground, a horizon between)
vec3 metal(vec3 dark, vec3 body, vec3 light, vec3 refl) {
	float y = refl.y + 0.12 * refl.x;
	vec3 c = mix(dark, body, smoothstep(-0.6, 0.0, y));
	c = mix(c, light, smoothstep(0.1, 0.65, y) * 0.8);
	return mix(c, dark, 0.3 * smoothstep(0.1, 0.0, abs(y - 0.04)));
}
vec3 mirror(mat4 inv_view, vec3 view, vec3 nrm) { return (inv_view * vec4(reflect(-view, nrm), 0.0)).xyz; }
// the colors steel keeps where it was hot: 0 untouched, then straw, bronze, violet, deep blue, pale blue at 1
vec4 temper(float h) {
	vec3 c = mix(vec3(0.95, 0.81, 0.49), vec3(0.79, 0.50, 0.25), smoothstep(0.25, 0.6, h));
	c = mix(c, vec3(0.51, 0.27, 0.40), smoothstep(0.6, 0.76, h));
	c = mix(c, vec3(0.25, 0.32, 0.56), smoothstep(0.76, 0.9, h));
	c = mix(c, vec3(0.45, 0.62, 0.74), smoothstep(0.93, 1.0, h));
	return vec4(c, smoothstep(0.02, 0.4, h));
}
// a weld seen from above: coins leaning on one another. s metres along, across -1..1, d a coin's length. x height 0..1, y how deep in the joint between two
vec2 coins(float s, float across, float d) {
	float q = s / d + 0.45 * across * across;
	float f = fract(q);
	float far = smoothstep(0.35, 1.2, fwidth(s / d));
	float h = mix(smoothstep(0.0, 0.24, f) * (1.0 - 0.45 * f), 0.5, far);
	return vec2(h, mix(1.0 - smoothstep(0.0, 0.16, f), 0.2, far));
}
// hot metal cooling: 1 white, then yellow, orange, a dull red, nothing (linear light)
vec3 hot(float k) {
	vec3 c = vec3(0.5, 0.02, 0.004) * smoothstep(0.02, 0.3, k);
	c = mix(c, vec3(1.3, 0.24, 0.02), smoothstep(0.25, 0.55, k));
	c = mix(c, vec3(1.8, 0.95, 0.3), smoothstep(0.55, 0.8, k));
	return mix(c, vec3(2.1, 1.9, 1.6), smoothstep(0.85, 1.0, k));
}
"""

const MAIN := """
uniform vec3 skin_col;
void vertex() { rp = CUSTOM0.xyz; part = CUSTOM0.w; vc = COLOR; }

// a row of small flames standing on a line: x along, y up (metres), w each one's width, h its height. Below 0 inside one
float flames(float x, float y, float w, float h) {
	float i = floor(x / w);
	float q = (fract(x / w) - 0.5) * w;
	float k = clamp(y / h, 0.0, 1.0);
	float big = mod(i, 2.0) < 0.5 ? 1.0 : 0.62;
	k /= big;
	float lean = 0.16 * w * sin(k * 5.2);
	float wd = 0.46 * w * sqrt(max(sin(3.14159 * pow(clamp(k, 0.0, 1.0), 0.62)), 0.0)) * (1.0 - 0.35 * k);
	return max(abs(q - lean) - wd, max(-y, y - h * big));
}
// one tongue of flame standing on o, w half as wide as its belly, h tall, its point bent over. Below 0 inside it
float flame1(vec2 p, vec2 o, float w, float h) {
	vec2 q = p - o;
	float k = clamp(q.y / h, 0.0, 1.0);
	float wd = w * sqrt(max(sin(3.14159 * pow(k, 0.55)), 0.0)) * (1.0 - 0.3 * k);
	return max(abs(q.x - w * 0.75 * sin(k * 4.6) * k) - wd, max(-q.y, q.y - h));
}
vec3 ivory(vec3 p, float fold) {
	vec3 c = mix(vec3(0.66, 0.56, 0.43), vec3(0.93, 0.875, 0.77), smoothstep(0.1, 0.8, fold));
	return c * (0.97 + 0.05 * vn(p * 420.0));
}

void fragment() {
	vec3 c = vec3(0.5);
	float rough = 0.7;
	float spec = 0.35;
	float metl = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.0;
	float ao = 1.0;
	vec3 n = normalize(NORMAL);
	float fc = clamp(dot(n, VIEW), 0.0, 1.0);
	float dx = UV2.x - abs(UV.x);          // (plates: metres in from the side, the foot, the top)
	float dl = UV2.y - UV.y;
	float de = min(dx, min(dl, UV.y));
	float rimk = smoothstep(0.3, 0.85, vc.r);
	bool gold_it = false;                  // (this spot is gold, whatever it lies on)
	float brass = 0.0;
	if (part < 0.5) {
		// ------------------------------------------------ skin: his chest's and belly's forms, pressed in softly
		vec3 q = rp;
		float ax = abs(q.x);
		float front = smoothstep(0.02, 0.07, q.z) * step(ax, 0.2) * smoothstep(1.24, 1.3, q.y);
		float h = 0.0;
		h -= 0.0042 * ga(q.x, 0.0085) * smoothstep(1.80, 1.68, q.y) * smoothstep(1.34, 1.42, q.y);
		float cut = 0.0;
		for (int i = 0; i < 3; i++) {
			float yy = 1.575 - 0.066 * float(i) + 0.05 * ax;
			cut += ga(q.y - yy, 0.0085) * smoothstep(0.012, 0.028, ax) * smoothstep(0.088, 0.062, ax);
		}
		h -= 0.0034 * cut;
		float side = ga(ax - 0.088 - 0.12 * max(1.5 - q.y, 0.0) * 0.4, 0.011) * smoothstep(1.6, 1.55, q.y) * smoothstep(1.34, 1.4, q.y);
		h -= 0.0036 * side;
		float pec = ga(q.y - (1.592 + 0.9 * max(ax - 0.05, 0.0) * max(ax - 0.05, 0.0) * 6.0), 0.0085) * smoothstep(0.012, 0.04, ax) * smoothstep(0.17, 0.12, ax);
		h -= 0.003 * pec;
		float navel = length(vec2(q.x, (q.y - 1.395) * 0.8));
		n = bump(n, VERTEX, h * front + 0.00016 * vn(q * 330.0));
		c = skin_col * (0.96 + 0.07 * vn(q * 24.0) + 0.03 * vn(q * 150.0)) * bone_ao_m(rp);
		float sh = (0.3 * ga(q.x, 0.007) * smoothstep(1.78, 1.66, q.y) + 0.26 * cut + 0.2 * side + 0.34 * pec) * front;
		c *= mix(vec3(1.0), vec3(0.74, 0.6, 0.53), clamp(sh, 0.0, 1.0));
		float np = length(vec2(ax - 0.098, (q.y - 1.642)) ) / 0.0105;
		c = mix(c, c * vec3(0.7, 0.5, 0.46), (1.0 - smoothstep(0.7, 1.1, np)) * front * step(0.05, q.z));
		c *= 1.0 - 0.3 * (1.0 - smoothstep(0.4, 1.3, navel / 0.009)) * front;
		// (a little soot from the forge over his knuckles and forearms)
		float soot = smoothstep(0.62, 0.84, vn(q * vec3(21.0, 30.0, 30.0) + 5.0)) * smoothstep(0.78, 1.02, ax);
		c = mix(c, c * 0.55, soot * 0.35);
		rough = 0.5; spec = 0.42; rim = 0.16;
		back = skin_col * vec3(0.8, 0.36, 0.24) * 0.22;
	} else if (part < 1.5) {
		// ------------------------------------------------ the vest's cloth
		float lining = FRONT_FACING ? 0.0 : 1.0;
		float f1 = vn(rp * vec3(15.0, 2.6, 15.0) + 3.0);
		float f2 = vn(rp * vec3(38.0, 7.0, 38.0));
		float f3 = vn(vec3(rp.x * 12.0 + rp.y * 7.0, rp.y * 5.0 - rp.x * 6.0, rp.z * 13.0));
		n = bump(n, VERTEX, f1 * 0.011 + f3 * 0.007 + f2 * 0.003);
		float fold = 0.55 * f1 + 0.25 * f3 + 0.2 * f2;
		c = ivory(rp, 0.28 + 0.9 * fold);
		rough = 0.78; spec = 0.25;
		// (small flames woven into it, ivory on ivory: seen where the light runs over them)
		if (vc.g < 0.75) {
			vec2 g = UV / vec2(0.036, 0.054);
			g.x += 0.5 * mod(floor(g.y), 2.0);
			vec2 w = (fract(g) - vec2(0.5, 0.0)) * vec2(0.036, 0.054);
			w.y = 0.054 - w.y;
			float wv = 1.0 - smoothstep(-0.0008, 0.0008, flame1(w, vec2(0.0, 0.007), 0.0085, 0.038));
			wv *= smoothstep(0.0035, 0.0012, fwidth(UV.y));
			c = mix(c, c * vec3(0.86, 0.82, 0.74), wv * 0.5);
			rough -= 0.22 * wv;
		}
		float ew = min(dx, dl);
		float al = dl < dx ? UV.x : UV.y;
		vec3 teal = mix(vec3(0.045, 0.24, 0.25), vec3(0.11, 0.47, 0.46), smoothstep(0.2, 0.75, fold));
		if (lining > 0.5) {
			c = teal * 0.8;
			rough = 0.55;
		} else if (vc.g > 0.75) {
			c = teal;
			float gl = line(de - 0.0155, 0.0011);
			if (gl > 0.5) { gold_it = true; }
			rough = 0.5; spec = 0.4;
		} else if (vc.g > 0.25) {
			// a teal band along the edge, gold flames standing on it
			float fl = flames(al + 0.5, ew - 0.0345, 0.034, 0.05);
			float in_f = 1.0 - smoothstep(-0.0008, 0.0008, fl);
			float band = 1.0 - smoothstep(0.0325, 0.0335, ew);
			c = mix(c, teal, max(band, in_f * step(fl, -0.0025)));
			float gl = max(line(ew - 0.0345, 0.0013), max(line(fl, 0.0012) * step(0.034, ew), line(ew - 0.016, 0.0008)));
			// (small gold seeds down the middle of the band)
			vec2 sd = vec2((fract(al / 0.017) - 0.5) * 0.017, ew - 0.0252);
			gl = max(gl, 1.0 - smoothstep(0.0022, 0.0032, length(sd)));
			if (gl > 0.5) { gold_it = true; }
		} else {
			// the body of it: a teal band and a gold cord round each armhole, gold seams down its back, a flame of three tongues worked between them
			float arm = length(vec2(rp.y - 1.795, rp.z + 0.008)) - 0.128;
			float on = smoothstep(0.1, 0.13, abs(rp.x));
			c = mix(c, teal, (1.0 - smoothstep(0.0, 0.001, arm)) * on);
			float gl = max(line(arm, 0.0013), line(arm + 0.008, 0.0008)) * step(0.5, on);
			float ax = abs(rp.x);
			float bk = step(rp.z, -0.04);
			gl = max(gl, line(ax - 0.112 - 0.12 * (rp.y - 1.55) * (rp.y - 1.55), 0.001) * bk);
			gl = max(gl, line(ax - 0.118 - 0.12 * (rp.y - 1.55) * (rp.y - 1.55), 0.0006) * bk);
			vec2 q = vec2(ax, rp.y - 1.5);
			float f0 = flame1(vec2(rp.x, q.y), vec2(0.0, 0.0), 0.03, 0.17);
			float f4 = flame1(q, vec2(0.05, 0.01), 0.02, 0.1);
			float f5 = flame1(q, vec2(0.083, 0.03), 0.013, 0.062);
			float fl = min(f0, min(f4, f5));
			c = mix(c, teal, (1.0 - smoothstep(-0.0035, -0.0025, fl)) * bk);
			gl = max(gl, line(fl, 0.0012) * bk);
			gl = max(gl, line(abs(q.y + 0.022) - 0.005, 0.0008) * bk * step(ax, 0.1));
			if (gl > 0.5) { gold_it = true; }
		}
		ao = 1.0 - 0.4 * (1.0 - rimk) * smoothstep(0.02, 0.01, ew) * (1.0 - lining);
		c *= 1.0 - 0.16 * pow(1.0 - fc, 2.0);
		back = c * 0.12;
		if (rimk > 0.5 && lining < 0.5) { gold_it = true; }
	} else if (part < 2.5) {
		// ------------------------------------------------ teal silk
		float f = vn(vec3(UV.x * 22.0, UV.y * 60.0, 2.0));
		float g = 0.5 + 0.5 * sin(UV.y * 230.0 + 5.0 * vn(vec3(UV.x * 7.0, UV.y * 9.0, 7.0)) + 2.5 * sin(UV.x * 7.0));
		if (vc.g > 0.5) { g = 0.5 + 0.5 * sin(UV.x * 260.0 + 2.5 * vn(vec3(UV.x * 20.0, UV.y * 7.0, 4.0))); }
		n = bump(n, VERTEX, (vc.g > 0.5 ? 0.0024 : 0.0046) * g + 0.002 * f);
		float sh = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.0);
		c = mix(vec3(0.03, 0.2, 0.22), vec3(0.09, 0.47, 0.46), 0.15 + 0.6 * g + 0.25 * f);
		c = mix(c, vec3(0.42, 0.78, 0.7), 0.28 * sh);
		if (vc.g > 0.5) {
			float y = dl;
			float st = max(line(y - 0.082, 0.0042), max(line(y - 0.098, 0.0016), line(y - 0.066, 0.0016)));
			float fl = flames(UV.x + 0.5, y - 0.108, 0.03, 0.055);
			st = max(st, line(fl, 0.0011));
			if (st > 0.5 && dx > 0.004) { gold_it = true; }
			// (its fringe: gold threads, parted to the cloth's foot)
			if (y < 0.055) { gold_it = true; }
		}
		rough = 0.42; spec = 0.5;
		ao = 0.72 + 0.28 * g;
		if (rimk > 0.5) { gold_it = true; }
	} else if (part < 3.5) {
		// ------------------------------------------------ leather
		vec3 a = vc.g < 0.3 ? vec3(0.43, 0.25, 0.14) : (vc.g < 0.75 ? vec3(0.235, 0.14, 0.095) : vec3(0.45, 0.28, 0.17));
		float w = vn(rp * 30.0) * 0.5 + vn(rp * 95.0) * 0.5;
		float gr = vn(rp * 280.0);
		float h = w * 0.0016 + gr * 0.0006;
		c = a * (0.7 + 0.5 * w) * (0.93 + 0.12 * gr);
		rough = 0.56 - 0.1 * w; spec = 0.42;
		if (vc.g > 0.75) {
			// (the forge has left its marks: round burns with a pale lip, long scrapes, soot toward the foot)
			vec2 cell = floor(UV * 17.0);
			vec2 q = fract(UV * 17.0) - 0.5;
			float r1 = _vr(ivec3(int(cell.x) + 50, int(cell.y) + 50, 3));
			float r2 = _vr(ivec3(int(cell.x) + 50, int(cell.y) + 50, 9));
			float rb = 0.1 + 0.2 * r2;
			float d = length(q + vec2(r1 - 0.5, r2 - 0.5) * 0.35) + 0.07 * (vn(vec3(UV * 120.0, 1.0)) - 0.5);
			float on = step(0.62, r1);
			float burn = on * (1.0 - smoothstep(rb - 0.04, rb, d));
			float lip = on * ga(d - rb - 0.015, 0.03);
			c = mix(c, vec3(0.085, 0.05, 0.038), burn * 0.9);
			c = mix(c, vec3(0.66, 0.47, 0.31), lip * 0.5);
			h += -0.0012 * burn + 0.0007 * lip;
			float sc = ga((UV.x * 0.9 + UV.y * 0.42 - 0.085) + 0.004 * vn(vec3(UV.y * 40.0, 3.0, 3.0)), 0.0016) * smoothstep(0.06, 0.1, UV.y) * smoothstep(0.27, 0.2, UV.y);
			sc = max(sc, ga((UV.x * 0.95 - UV.y * 0.3 + 0.07) + 0.004 * vn(vec3(UV.y * 30.0, 8.0, 3.0)), 0.0013) * smoothstep(0.15, 0.2, UV.y) * smoothstep(0.34, 0.3, UV.y));
			c = mix(c, vec3(0.7, 0.53, 0.37), sc * 0.75);
			h -= 0.001 * sc;
			c *= mix(vec3(1.0), vec3(0.42, 0.37, 0.36), smoothstep(0.12, 0.0, dl) * (0.5 + 0.5 * w) + 0.35 * smoothstep(0.55, 0.8, vn(rp * 12.0)));
			rough = 0.68;
		}
		c = mix(c, a * 1.45 + 0.03, rimk * (0.3 + 0.4 * w));
		float st = 0.0;
		if (vc.b > 0.5) {
			float ew = min(dx, min(UV.y, dl));
			float al = (min(UV.y, dl) < dx) ? UV.x : UV.y;
			st = line(ew - 0.0105, 0.0012) * smoothstep(0.3, 0.42, abs(fract(al * 78.0) - 0.5));
			c = mix(c, vec3(0.84, 0.68, 0.46), st * 0.85);
			ao = 1.0 - 0.4 * (1.0 - rimk) * smoothstep(0.013, 0.007, ew);
		}
		n = bump(n, VERTEX, h + 0.0006 * st);
	} else if (part < 4.5) {
		gold_it = true;
		brass = vc.g;
	} else if (part < 5.5) {
		// ------------------------------------------------ steel, ground bright, its edges tempered
		float gr = vn(vec3(rp.x * 30.0, rp.y * 420.0, rp.z * 420.0)) * 0.6 + 0.4 * vn(rp * 70.0);
		float ham = vn(rp * 46.0);
		n = bump(n, VERTEX, ham * 0.0015 + gr * 0.0002);
		vec3 r = mirror(INV_VIEW_MATRIX, VIEW, n);
		c = metal(vec3(0.2, 0.2, 0.22), vec3(0.46, 0.46, 0.46), vec3(0.8, 0.79, 0.76), r) * (0.78 + 0.3 * gr);
		if (vc.g > 0.5) {
			float ht = 1.0 - clamp((de + 0.007 * (vn(rp * 30.0) - 0.5)) / min(0.021, UV2.x * 0.62), 0.0, 1.0);
			vec4 tp = temper(ht);
			c = mix(c, tp.rgb * (0.45 + 0.85 * dot(c, vec3(0.333))), tp.a * 0.86);
		}
		c = mix(c, vec3(0.97, 0.93, 0.84), rimk * 0.3 * (1.0 - vc.b));
		c *= mix(vec3(1.0), vec3(0.58, 0.575, 0.59), vc.b);
		rough = mix(0.42, 0.55, vc.b); spec = mix(0.5, 0.3, vc.b); metl = 0.15;
	} else if (part < 6.5) {
		// ------------------------------------------------ the gathered trousers
		float k = smoothstep(0.6, 0.45, rp.y) + 0.8 * smoothstep(1.24, 1.35, rp.y);
		float a = UV.x * 6.28318;
		float wob = vn(vec3(abs(rp.x) * 12.0, rp.y * 5.0, 3.0 + rp.z * 12.0));
		float pl = 0.5 + 0.5 * sin(a * 17.0 + 4.0 * wob);
		pl = mix(pl, 0.5, smoothstep(0.5, 1.6, fwidth(a * 17.0)));
		// (soft creases, long ones down the cloth)
		float f1 = vn(vec3(abs(rp.x) * 21.0, rp.y * 3.6, rp.z * 21.0) + 1.5);
		n = bump(n, VERTEX, pl * 0.0036 * k + f1 * 0.0062);
		float fold = mix(0.72 * vc.r + 0.28 * f1, pl, 0.5 * k);
		c = mix(vec3(0.72, 0.72, 0.725), vec3(0.935, 0.895, 0.815), smoothstep(0.02, 0.6, fold)) * (0.97 + 0.05 * vn(rp * 420.0));
		c *= 1.0 - 0.1 * pow(1.0 - fc, 2.0);
		// (a fine teal stripe down the outside of each leg, two gold threads beside it)
		if (rp.y > 0.43) {
			float sx = (UV.x - 0.25) * 0.85;
			c = mix(c, vec3(0.075, 0.35, 0.35) * (0.7 + 0.5 * fold), 1.0 - smoothstep(0.0068, 0.0078, abs(sx)));
			if (line(abs(sx) - 0.0125, 0.0013) > 0.5) { gold_it = true; }
		}
		rough = 0.8; spec = 0.22; back = c * 0.1;
	} else if (part < 7.5) {
		float w = vn(rp * 26.0) * 0.55 + vn(rp * 90.0) * 0.45;
		float cr = 0.5 + 0.5 * sin(rp.y * 150.0 + 4.0 * vn(rp * vec3(14.0, 9.0, 14.0)));
		float h = w * 0.002 + vn(rp * 300.0) * 0.0005 + 0.0016 * cr * vc.b * smoothstep(0.13, 0.17, rp.y) * smoothstep(0.34, 0.26, rp.y);
		c = mix(vec3(0.47, 0.285, 0.165) * (0.66 + 0.5 * w), vec3(0.15, 0.1, 0.075), vc.g);
		c *= 1.0 - 0.22 * (1.0 - cr) * vc.b * smoothstep(0.13, 0.17, rp.y) * smoothstep(0.34, 0.26, rp.y);
		if (vc.b < 0.5 && vc.g < 0.5) {
			c *= mix(0.55, 1.0, smoothstep(0.01, 0.045, rp.y));
			float sm = line(rp.z - 0.03 + rp.y * 0.35, 0.0016);
			c *= 1.0 - 0.5 * sm;
		}
		n = bump(n, VERTEX, h);
		rough = 0.5; spec = 0.42;
	} else if (part < 8.5) {
		// ------------------------------------------------ oiled walnut, its grain along the stock
		float gx = UV2.x;
		float wav = vn(vec3(gx * 9.0, UV.x * 3.0, 2.0));
		float ring = 0.5 + 0.5 * sin((rp.x * 240.0 + rp.z * 190.0) + 7.0 * wav + gx * 9.0);
		float fine = vn(vec3(gx * 22.0, rp.x * 520.0, rp.z * 520.0));
		c = mix(vec3(0.24, 0.125, 0.07), vec3(0.52, 0.31, 0.175), 0.55 * ring + 0.45 * fine);
		c *= 0.9 + 0.2 * wav;
		rough = 0.36; spec = 0.5;
	} else if (part < 9.5) {
		float t = TIME * 0.8;
		float sw = vn(vec3(rp.xy * 90.0, t * 0.4)) * 0.6 + 0.4 * vn(vec3(rp.xy * 190.0 + 4.0, t * 0.5));
		c = mix(vec3(0.02, 0.26, 0.28), vec3(0.2, 0.75, 0.68), sw);
		emit = L(mix(vec3(0.05, 0.4, 0.4), vec3(1.0, 0.82, 0.45), smoothstep(0.45, 0.8, sw))) * (0.35 + 0.5 * fc) * (0.85 + 0.15 * sin(t));
		rough = 0.1; spec = 0.8;
	} else if (part < 10.5) {
		float tw = 0.5 + 0.5 * sin(UV2.x * 900.0 + UV.x * 12.566);
		tw = mix(tw, 0.5, smoothstep(0.4, 1.5, fwidth(UV2.x * 900.0)));
		c = mix(vec3(0.5, 0.42, 0.3), vec3(0.9, 0.84, 0.7), tw);
		rough = 0.8;
	} else if (part < 11.5) {
		vec2 k = coins(UV2.x, abs(fract(UV.x * 2.0) - 0.5) * 2.0, 0.0075);
		n = bump(n, VERTEX, k.x * 0.0022);
		vec3 r = mirror(INV_VIEW_MATRIX, VIEW, n);
		c = metal(vec3(0.3, 0.26, 0.25), vec3(0.72, 0.68, 0.63), vec3(1.0, 0.97, 0.9), r);
		c = mix(c, temper(0.3 + 0.55 * vn(vec3(UV2.x * 30.0, 3.0, 1.0))).rgb * (0.4 + 0.9 * c.g), 0.5) * (1.0 - 0.5 * k.y);
		rough = 0.35; spec = 0.6;
	} else if (part < 12.5) {
		// ------------------------------------------------ dark green glass, a window of sky in it and a small far spark
		float d = length(UV);
		vec3 r = mirror(INV_VIEW_MATRIX, VIEW, n);
		c = mix(vec3(0.015, 0.075, 0.06), vec3(0.05, 0.2, 0.15), smoothstep(1.0, 0.2, d));
		float sky = smoothstep(0.25, 0.45, r.y) * smoothstep(0.95, 0.8, r.y);
		c = mix(c, vec3(0.42, 0.72, 0.68), sky * 0.75);
		c = mix(c, vec3(1.0), smoothstep(0.12, 0.02, length(UV - vec2(-0.35, 0.42))) * 0.9);
		rough = 0.08; spec = 0.9;
	} else if (part < 13.5) {
		// ------------------------------------------------ the headwrap's folds
		float al = UV.x;
		float cr = 0.5 + 0.5 * sin(UV.y * 19.0 + 3.0 * vn(vec3(al * 16.0, UV.y * 2.0, 1.0)) + al * 6.0);
		float f = vn(vec3(al * 30.0, UV.y * 4.0, 5.0));
		n = bump(n, VERTEX, 0.0022 * cr + 0.0018 * f);
		c = ivory(rp, 0.3 + 0.45 * cr + 0.3 * f);
		c *= 1.0 - 0.22 * smoothstep(0.16, 0.0, min(UV.y, 1.0 - UV.y)) * step(UV2.y, 0.5);
		if (vc.g > 0.5) {
			float y = min(UV.y, 1.0 - UV.y);
			if (line(y - 0.15, 0.022) > 0.5) { gold_it = true; }
			float zz = abs(fract(al / 0.018) - 0.5) * 2.0;
			if (line(y - 0.27 - 0.11 * zz, 0.018) > 0.5) { gold_it = true; }
		}
		rough = 0.8; spec = 0.22; back = c * 0.08;
	} else {
		// ------------------------------------------------ a glowing tip: white at its point, through gold to orange where it starts (COLOR.r)
		float k = clamp(vc.r + 0.06 * sin(TIME * 2.3 + rp.y * 40.0), 0.0, 1.0);
		c = vec3(0.3, 0.12, 0.05);
		emit = hot(k) * 0.9;
		rough = 0.4;
	}
	if (gold_it) {
		// gold, beaten by hand
		float ham = vn(rp * 120.0) * 0.6 + vn(rp * 260.0) * 0.4;
		n = bump(n, VERTEX, ham * (part > 3.5 && part < 4.5 ? 0.0011 : 0.0006));
		vec3 r = mirror(INV_VIEW_MATRIX, VIEW, n);
		vec3 au = metal(vec3(0.42, 0.24, 0.07), vec3(0.86, 0.6, 0.2), vec3(1.0, 0.88, 0.54), r);
		vec3 br = metal(vec3(0.33, 0.19, 0.07), vec3(0.72, 0.49, 0.2), vec3(0.97, 0.81, 0.46), r);
		c = mix(au, br, brass) * (0.88 + 0.2 * ham);
		rough = 0.34; spec = 0.55; metl = 0.25; back = vec3(0.0); ao = 1.0; rim = 0.0;
	}
	NORMAL = n;
	ALBEDO = L(clamp(c, 0.0, 1.0));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = spec;
	METALLIC = metl;
	AO = ao;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = emit;
	BACKLIGHT = L(back);
	RIM = rim;
	RIM_TINT = 0.5;
}
"""

# A forged feather: UV (across -1..1, along 0..1), UV2 (half its width there, its length, metres), COLOR (r its own number, g how
# bright, b how far the heat went in, a how far out on the wing its root is). part 1 a weld (UV2.x metres along it), 2 a rivet.
const WING := """
void vertex() { rp = CUSTOM0.xyz; part = CUSTOM0.w; vc = COLOR; }
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 c; vec3 emit = vec3(0.0);
	float rough = 0.62;
	if (part > 0.5 && part < 1.5) {
		// a weld: stacked coins; now and then a slow warmth runs out along the wing through all of them
		vec2 k = coins(UV2.x, abs(fract(UV.x * 2.0) - 0.5) * 2.0, 0.0085);
		n = bump(n, VERTEX, k.x * 0.0028);
		vec3 r = mirror(INV_VIEW_MATRIX, VIEW, n);
		c = metal(vec3(0.42, 0.28, 0.13), vec3(0.85, 0.66, 0.34), vec3(1.0, 0.94, 0.74), r);
		c = mix(c, temper(0.2 + 0.4 * vn(vec3(UV2.x * 12.0, vc.r * 50.0, 1.0))).rgb * (0.4 + 0.9 * c.g), 0.25) * (1.0 - 0.5 * k.y);
		float w = fract(vc.a * 0.55 - TIME / 7.0);
		float heat = exp(-pow(abs((w - 0.5) * 5.0), 2.0));
		emit = hot(0.5 * heat) * (0.45 + 0.55 * k.x) * 0.5;
	} else if (part > 1.5) {
		vec3 r = mirror(INV_VIEW_MATRIX, VIEW, n);
		// (COLOR.g: 1 gold, 0 bare steel)
		c = metal(mix(vec3(0.36, 0.31, 0.27), vec3(0.42, 0.24, 0.07), vc.g), mix(vec3(0.68, 0.62, 0.54), vec3(0.86, 0.61, 0.22), vc.g), mix(vec3(0.9, 0.87, 0.8), vec3(1.0, 0.92, 0.64), vc.g), r) * mix(0.55, 1.0, vc.g);
	} else {
		float v = UV.x; float u = UV.y; float hw = UV2.x; float len = UV2.y;
		float av = abs(v);
		float seed = vc.r * 90.0;
		// hammer marks, and the grinder's fine lines slanting out from the shaft
		float ham = vn(vec3(rp.xy * 34.0, seed));
		float gl = (u * len - av * hw * 0.7) * 520.0;
		float gr = mix(vn(vec3(gl, v * 2.0, seed)), 0.5, smoothstep(0.4, 1.4, fwidth(gl)));
		// two cuts a side, chased out from the shaft as a feather's vane is parted
		float cs = (u * len - av * hw * 1.15) / max(len * 0.27, 0.001) + 0.35 * vc.r;
		float cut = line((fract(cs) - 0.5) * len * 0.27, 0.0009) * smoothstep(0.14, 0.2, av) * smoothstep(0.93, 0.86, av) * smoothstep(0.12, 0.2, u) * smoothstep(0.9, 0.84, u);
		n = bump(n, VERTEX, ham * 0.0024 + gr * 0.00022 - cut * 0.0012);
		vec3 r = mirror(INV_VIEW_MATRIX, VIEW, n);
		c = metal(vec3(0.5, 0.42, 0.34), vec3(0.86, 0.79, 0.66), vec3(1.0, 0.985, 0.94), r);
		c *= (0.8 + 0.2 * vc.g) * (0.9 + 0.16 * gr);
		// the heat's colors, in from the edges, deepest at the tip
		float ed = min((1.0 - av) * hw, (1.0 - u) * len * 0.5);
		float wide = mix(0.012, 0.034, vc.b) * (0.6 + 1.5 * smoothstep(0.5, 1.0, u));
		float ht = 1.0 - clamp((ed + 0.011 * (vn(vec3(rp.xy * 30.0, seed + 4.0)) - 0.5)) / wide, 0.0, 1.0);
		vec4 tp = temper(ht);
		c = mix(c, tp.rgb * (0.42 + 0.72 * dot(c, vec3(0.333))), tp.a * 0.8);
		// (the worn bright line of the edge itself, the shaft's gold ridge)
		c = mix(c, vec3(0.9, 0.93, 0.95), smoothstep(0.945, 0.985, av) * 0.55);
		float sh = 1.0 - smoothstep(0.0032, 0.0048, av * hw + 0.0022 * u);
		c = mix(c, metal(vec3(0.42, 0.24, 0.07), vec3(0.88, 0.64, 0.25), vec3(1.0, 0.93, 0.66), r), sh * smoothstep(0.96, 0.9, u));
		c *= 1.0 - 0.3 * cut;
		// (darker under the row that lies over it)
		c *= mix(0.6, 1.0, smoothstep(0.0, 0.3, u));
		if (!FRONT_FACING) { c *= 0.86; }
	}
	NORMAL = n;
	ALBEDO = L(clamp(c, 0.0, 1.0));
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	METALLIC = 0.1;
	EMISSION = emit;
}
"""

# The burning blade. part 0 the blade itself (UV.x across, UV.y along): hot steel, a cutting torch's blue-white cone at the hilt, pale
# gold on to the point. part 1 the flame round it: sheets in the blade's plane and across it (UV.x -1..1, UV.y 0 hilt .. 1 past the tip).
const FIRE := """
void vertex() {
	rp = CUSTOM0.xyz; part = CUSTOM0.w; vc = COLOR;
	if (part > 0.5) {
		float w = UV.y * UV.y;
		VERTEX += NORMAL * w * (0.012 * sin(TIME * 5.1 - UV.y * 9.0 + vc.r * 6.0) + 0.007 * sin(TIME * 8.3 - UV.y * 15.0));
	}
}
void fragment() {
	float u = UV.y;
	float t = TIME;
	if (part < 0.5) {
		float e = abs(UV.x);
		float run = vn(vec3(UV.x * 2.0, u * 9.0 - t * 2.6, 3.0));
		vec3 body = mix(vec3(1.0, 0.72, 0.3), vec3(1.0, 0.93, 0.7), smoothstep(0.85, 0.2, e));
		vec3 c = mix(body, vec3(1.0, 0.62, 0.22), smoothstep(0.55, 1.0, u) * 0.55 * smoothstep(0.1, 0.8, e));
		c = mix(c, vec3(0.62, 0.86, 1.0), smoothstep(0.34, 0.02, u) * (0.45 + 0.55 * e));
		ALBEDO = L(c) * (1.15 + 0.5 * run * (1.0 - e));
		ALPHA = 1.0;
	} else {
		float x = UV.x;
		float n1 = vn(vec3(x * 2.4 + vc.r * 9.0, u * 5.5 - t * 2.9, vc.r * 5.0 + t * 0.2));
		float n2 = vn(vec3(x * 5.5 - vc.r * 7.0, u * 12.0 - t * 4.6, 2.0 + vc.r));
		float wd = (0.34 + 0.5 * smoothstep(0.0, 0.3, u)) * (1.0 - 0.75 * smoothstep(0.62, 1.0, u));
		float v = 1.0 - abs(x + (n1 - 0.5) * 0.5 * u) / max(wd, 0.05) - (n2 - 0.3) * 0.95 * (0.35 + u) - (n1 - 0.5) * 0.5;
		v *= smoothstep(1.0, 0.8, u + 0.12 * n1) * smoothstep(0.0, 0.05, u);
		vec3 c = mix(vec3(1.0, 0.5, 0.14), vec3(1.0, 0.82, 0.44), smoothstep(0.05, 0.5, v));
		c = mix(c, vec3(0.5, 0.76, 1.0), smoothstep(0.3, 0.0, u) * 0.7);
		ALBEDO = L(c) * mix(1.0, 1.4, smoothstep(0.2, 0.7, v));
		ALPHA = clamp(smoothstep(0.0, 0.42, v) * 0.62, 0.0, 1.0);
	}
}
"""
