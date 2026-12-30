# The substances of fine_kit.gd (read its header: what UV, UV2 and COLOR carry). SOLID draws one of them per material (`mode`,
# fine_kit.gd MODES); GLASS and BREW are a bottle and what is in it. NOISE is put in where the word stands.
extends RefCounted

const NOISE := """
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	vec3 j = floor(i + 1.5);   // (the next corner, through floor() like its neighbour's own i: as i + 1.0 the card may round it another way, and h3 jump: hard-edged patches)
	return mix(mix(mix(h3(i), h3(vec3(j.x, i.yz)), f.x), mix(h3(vec3(i.x, j.y, i.z)), h3(vec3(j.xy, i.z)), f.x), f.y),
		mix(mix(h3(vec3(i.xy, j.z)), h3(vec3(j.x, i.y, j.z)), f.x), mix(h3(vec3(i.x, j.yz)), h3(j), f.x), f.y), f.z);
}
float fb(vec3 p) { return n3(p) * 0.55 + n3(p * 2.1 + 3.7) * 0.3 + n3(p * 4.3 + 9.1) * 0.15; }
"""

const SOLID := """
shader_type spatial;
render_mode diffuse_burley, CULL;
uniform int mode = 0;
uniform sampler2D sheet : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 moss155 = vec3(0.3, 0.44, 0.2);   // (what grows on mode 155's rock)
uniform vec4 dye = vec4(0.0);           // (a rug recolored: Models.recolor. alpha 1: on)
varying vec3 lp;
varying vec3 ln;
NOISE
void vertex() {
	lp = VERTEX; ln = NORMAL;
	if (mode >= 156 && mode <= 158) {      // (an edging's stones are one block each, stretched: their grain is measured in metres)
		lp *= vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
		if (mode == 157) { UV = VERTEX.xy; UV2 = vec2(VERTEX.z, 0.0); }
	}
}
vec3 bump(vec3 nn, vec3 v, float h) {
	vec3 dx = dFdx(v); vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, nn); vec3 r2 = cross(nn, dx);
	float det = dot(dx, r1);
	return normalize(abs(det) * nn - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
}
// how much of a pattern of frequency f (per metre) can be seen when a pixel is w metres
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
float line(float x, float w) { return 1.0 - smoothstep(w * 0.4, w, abs(x)); }
// a bright room for metal to show (there is little to reflect outdoors in this game): sky, a dark horizon, two windows
float room(vec3 rv, float blur) {
	float up = smoothstep(-0.15 - blur, 0.55 + blur, rv.y);
	float hor = exp(-pow(abs((rv.y - 0.02) / (0.16 + blur)), 2.0));
	float az = atan(rv.x, rv.z);
	float win = exp(-pow(abs((az + 0.75) / (0.16 + blur * 0.8)), 2.0)) * smoothstep(-0.1, 0.25, rv.y);
	win += 0.6 * exp(-pow(abs((az - 1.9) / (0.22 + blur * 0.8)), 2.0)) * smoothstep(-0.1, 0.25, rv.y);
	return mix(0.42, 1.0, up) - 0.34 * hor + 0.55 * win;
}
// ---- modes 75 to 79 (finish_street.gd)
// the normal nn tilted by the slope g of a height drawn over q, whatever q measures (no squares, as bump's differences give)
vec3 tip75(vec3 nn, vec3 p, vec2 q, vec2 g) {
	vec3 px = dFdx(p); vec3 py = dFdy(p);
	vec2 qx = dFdx(q); vec2 qy = dFdy(q);
	float d = qx.x * qy.y - qx.y * qy.x;
	if (abs(d) < 1e-16) { return nn; }
	vec3 t = (px * qy.y - py * qx.y) / d;
	vec3 b = (py * qx.x - px * qy.x) / d;
	vec3 r1 = cross(b, nn); vec3 r2 = cross(nn, t);
	float det = dot(t, r1);
	if (abs(det) < 1e-12) { return nn; }
	return normalize(nn - (g.x * r1 + g.y * r2) / det);
}
// cracks a timber dried with: long, along the grain, open in the middle and closing to nothing (q metres along and across)
float check75(vec2 q, float sd, float pw) {
	float ck = 0.0;
	for (int k = 0; k < 2; k++) {
		float wide = k == 0 ? 0.061 : 0.037;
		float len = k == 0 ? 0.74 : 0.41;
		float row = floor(q.y / wide);
		float x = q.x / len + h3(vec3(row, sd, 3.0 + float(k))) * 7.0;
		vec3 id = vec3(row + 11.0, floor(x), sd + float(k) * 17.0);
		float t = (fract(x) - 0.5) / mix(0.16, 0.46, h3(id + 1.7));
		float at = mix(0.25, 0.75, h3(id + 4.1)) * wide + 0.006 * (n3(vec3(q.x * 8.0, row, sd)) - 0.5);
		float open = mix(0.0006, k == 0 ? 0.0027 : 0.0015, h3(id + 8.3)) * max(1.0 - t * t, 0.0);
		float here = step(k == 0 ? 0.35 : 0.6, h3(id)) * step(abs(t), 1.0) * smoothstep(0.0, 0.0004, open);
		ck = max(ck, here * (1.0 - smoothstep(open * 0.5, open + pw, abs(q.y - row * wide - at))) * min(1.0, open / (pw * 0.35 + 0.00001)));
	}
	return ck;
}
float timber75(vec2 q, float sd, float pw) {
	return n3(vec3(q.x * 7.0, q.y * 15.0, sd)) * 0.0035 + n3(vec3(q.x * 14.0, q.y * 420.0, sd)) * 0.0003 * seen(420.0, pw) - check75(q, sd, pw) * 0.0022;
}
// a bag's film: slack folds, folds gathered toward the neck, small crumples (q: once round, foot to neck)
float film76(vec2 q, float sd, float pw) {
	vec2 c = vec2(cos(q.x * 6.28318), sin(q.x * 6.28318));
	vec3 p = vec3(c * 1.9, q.y * 3.4) + sd;
	float warp = n3(p * 1.3);
	vec3 d1 = vec3(0.51, 0.2, 0.837); vec3 d2 = vec3(-0.6, 0.53, 0.6);   // (long creases, two ways: noise drawn out along each)
	vec3 p1 = p - d1 * dot(p, d1) * 0.82; vec3 p2 = p - d2 * dot(p, d2) * 0.85;
	float a1 = abs(n3(p1 * 2.5 + warp * 0.6) - 0.5) * 2.0;
	float a2 = abs(n3(vec3(c * 6.0, q.y * 1.7) + sd + warp) - 0.5) * 2.0;
	float a3 = abs(n3(p2 * 5.5 + 5.0 + warp) - 0.5) * 2.0;
	float up = smoothstep(0.45, 0.8, q.y);
	return -exp(-a1 * 6.0) * 0.0045 * (1.0 - 0.7 * up) - exp(-a2 * 4.0) * mix(0.0012, 0.0036, up) - exp(-a3 * 5.0) * 0.0015 * seen(20.0, pw);
}
// knitting: columns of V stitches (q: metres across the columns, along them)
float knit78(vec2 q, float pw) {
	vec2 k = q * vec2(92.0, 118.0);
	float c = abs(fract(k.x) - 0.5);
	float y = abs(fract(k.y + c * 1.25) - 0.5) * 2.0;
	float leg = smoothstep(0.5, 0.33, c) * smoothstep(0.0, 0.12, c);
	return mix(0.55, sqrt(max(0.0, 1.0 - y * y * 0.92)) * leg, seen(118.0, pw));
}
// a loaf's crust (cr 1: blisters, crackle) or its torn crumb (cr 0: holes and strands); q metres from its crown
float loaf77(vec2 q, float sd, float cr, float pw) {
	float blis = smoothstep(0.66, 0.88, n3(vec3(q * 205.0, sd))) * seen(205.0, pw);
	float big = n3(vec3(q * 24.0, sd + 2.0));
	float hole = smoothstep(0.55, 0.75, n3(vec3(q * 62.0, sd + 4.0))) * seen(62.0, pw) + 0.6 * smoothstep(0.55, 0.75, n3(vec3(q * 150.0, sd + 6.0))) * seen(150.0, pw);
	return mix(-hole * 0.0022 + big * 0.002, blis * 0.0005 + big * 0.0022, cr);
}
// stalks or hairs side by side (q: metres along, across; kind 1 straw, 0 coconut fibre; pv: a pixel's width across them)
// gives how high (0 between two, 1 on one's back) and that one's own shade
vec2 stalk79(vec2 q, float sd, float kind, float pv) {
	float wide = mix(0.0015, 0.0036, kind);
	float y = q.y / wide + mix(3.4, 1.6, kind) * (n3(vec3(q.x * mix(34.0, 7.0, kind), q.y * mix(70.0, 24.0, kind), sd)) - 0.5);
	float row = floor(y);
	vec3 id = vec3(row, floor(q.x / mix(0.034, 0.17, kind) + h3(vec3(row, sd, 1.0)) * 9.0), sd);
	float t = fract(y) * 2.0 - 1.0;
	float see = seen(0.95 / wide, pv);
	return mix(vec2(0.6, 0.5), vec2(sqrt(max(1.0 - t * t, 0.0)) * (0.62 + 0.38 * h3(id + 5.0)), h3(id + 2.0)), see);
}
// ---- modes 100 to 104 (tropical_fruit.gd)
// one pixel of the letters 1 B A N (c which, p across from the left and down from the top; 5 x 7)
const int ROWS100[28] = { 4, 12, 4, 4, 4, 4, 14, 30, 17, 17, 30, 17, 17, 30, 14, 17, 17, 31, 17, 17, 17, 17, 25, 21, 19, 17, 17, 17 };
float letter100(int c, ivec2 p) {
	if (c < 0 || p.x < 0 || p.x > 4 || p.y < 0 || p.y > 6) { return 0.0; }
	return float((ROWS100[c * 7 + p.y] >> (4 - p.x)) & 1);
}
// the ink on the ruler sticker (q: millimeters from its middle, along and up): ten marks from end to end, and what they measure
const int WORD100[8] = { 0, -1, 1, 2, 3, 2, 3, 2 };   // (1 BANANA)
float ruler100(vec2 q) {
	float t = (q.x + 36.0) / 3.6;
	float n = floor(t + 0.5);
	float long_ = mod(n, 10.0) < 0.5 ? 6.6 : (mod(n, 2.0) < 0.5 ? 4.6 : 2.8);
	float mark = step(abs(t - n) * 3.6, 0.24) * step(-0.5, n) * step(n, 20.5) * step(11.0 - long_, q.y) * step(q.y, 11.0);
	vec2 g = vec2((q.x + 24.6) / 1.05, (1.4 - q.y) / 1.12);
	int i = int(floor(g.x / 6.0));
	float ink = i >= 0 && i < 8 && g.x >= 0.0 ? letter100(WORD100[i], ivec2(int(floor(g.x - float(i) * 6.0)), int(floor(g.y)))) : 0.0;
	return max(mark, g.y < 0.0 ? 0.0 : ink);
}
// a watermelon's seeds (p: from its middle, the rind at 1): x a seed, y the pale halo of flesh round it, z how far along it
vec3 pips104(vec2 p, float sd) {
	vec3 out_ = vec3(0.0);
	float r = length(p);
	float a = atan(p.y, p.x) / 6.28318 + 0.5;
	for (int k = 0; k < 3; k++) {
		float n = k == 0 ? 25.0 : (k == 1 ? 19.0 : 11.0);
		float at = k == 0 ? 0.7 : (k == 1 ? 0.54 : 0.36);
		float c = a * n + float(k) * 0.37;
		float id = floor(c);
		vec3 key = vec3(mod(id, n), float(k) + 3.0, sd);
		float here = step(k == 2 ? 0.45 : 0.24, h3(key));
		float ring = at + 0.12 * (h3(key + 7.0) - 0.5);
		float x = (fract(c) - 0.5 + 0.34 * (h3(key + 5.0) - 0.5)) / n * 6.28318 * r;
		float y = r - ring;
		float wide = 0.0165 * (1.0 + 0.35 * clamp(y / 0.034, -1.0, 1.0));   // (a drop, its point to the middle)
		float e = length(vec2(x / wide, y / 0.034));
		float aw = fwidth(e) + 0.05;
		out_.x = max(out_.x, here * (1.0 - smoothstep(1.0 - aw, 1.0 + aw, e)));
		out_.y = max(out_.y, here * smoothstep(2.3, 1.0, e));
		out_.z = max(out_.z, here * (1.0 - smoothstep(0.0, 1.0, length(vec2(x / wide + 0.35, y / 0.034 - 0.2)))));
	}
	return out_;
}
// ---- mode 170 (pool_props.gd)
// the puckers a welded seam pulls into blown-up vinyl: short creases square to it, deepest at the weld (q: metres along it, and from it)
float pucker170(vec2 q, float sd, float pw) {
	float h = 0.0;
	for (int k = 0; k < 2; k++) {
		float f = k == 0 ? 31.0 : 68.0;
		float x = q.x * f + 1.6 * (n3(vec3(q.x * 9.0, sd, float(k))) - 0.5);
		vec3 key = vec3(mod(floor(x), 997.0), sd, float(k) + 3.0);
		float t = q.y / ((k == 0 ? 0.085 : 0.038) * mix(0.3, 1.0, h3(key)));
		float d = (fract(x) - 0.5 - 0.24 * (h3(key + 5.0) - 0.5)) / mix(0.2, 0.09, min(t, 1.0));
		h -= exp(-d * d) * pow(max(1.0 - t, 0.0), 1.5) * (k == 0 ? 0.0021 : 0.0008) * seen(f * 1.6, pw);
	}
	return h;
}
// ---- modes 175 to 177 (pool_chairs.gd: two printed cushions, a mallet's yarn)
// how much of a pixel pw across a printed shape fills there: d metres outside its edge, `size` across where it is thinnest
float ink175(float d, float size, float pw) { return clamp(0.5 - d / max(pw, 0.0005), 0.0, 1.0) * min(1.0, size / pw); }
// one leaf, over what is printed already (p from its middle, along it and across; len long). kind 0 a split leaf, 1 a banana's, 2 a palm frond
void leaf175(inout vec3 col, vec2 p, float len, float kind, vec3 c, float pw) {
	float t = clamp(p.x / len + 0.5, 0.0, 1.0);
	float y = abs(p.y);
	float side = p.y > 0.0 ? 1.0 : 0.0;
	vec3 pale = mix(c, vec3(0.93, 0.95, 0.66), 0.55);
	float ends = abs(p.x) - len * 0.5;
	float rib = y - mix(0.0021, 0.0008, t);
	if (kind < 0.5) {
		float wide = len * 0.47 * pow(max(sin(3.14159 * pow(t, 0.6)), 0.0), 0.72);
		float r = clamp(y / max(wide, 0.0001), 0.0, 1.5);
		float gap = len * 0.137;
		float f = fract((p.x - y * mix(-0.5, 1.05, t)) / gap + 0.3 * side) - 0.5;   // (0 down the middle of a lobe)
		float cut = (0.5 - abs(f)) * gap;
		float d = max(y - wide * (1.0 - 0.2 * pow(abs(f) * 2.0, 3.0)), ends);
		d = max(d, mix(-0.004, gap * 0.23, sqrt(clamp((r - 0.4) / 0.6, 0.0, 1.0))) - cut);
		d = max(d, ((0.19 - t) * len - y * 0.8) * 0.75);
		d = max(d, (1.0 - length(vec2(cut / (gap * 0.13), (y - wide * 0.24) / (len * 0.032)))) * gap * 0.13);   // (the holes beside the rib)
		col = mix(col, pale, ink175(max(rib, max(ends - len * 0.02, p.x + len * 0.25)), 0.004, pw));             // (its stalk, in the notch)
		vec3 leaf = c * (0.86 + 0.14 * side + 0.16 * r * r);
		leaf = mix(leaf, pale, 0.75 * ink175(max(abs(f) * gap - 0.0012, r * wide - wide * 0.82), 0.0024, pw));
		leaf = mix(leaf, pale, ink175(rib, 0.003, pw));
		col = mix(col, leaf, ink175(d, gap * 0.6, pw));
	} else if (kind < 1.5) {
		float wide = len * 0.155 * pow(4.0 * t * (1.0 - t), 0.6) * (1.18 - 0.4 * t);
		float r = y / max(wide, 0.0001);
		float q = p.x - y * 0.62;
		float f = q / 0.052 + 0.4 * side;
		float torn = step(0.45, h3(vec3(floor(f), side + 3.0, floor(len * 900.0))));   // (wind has torn it here and there)
		float d = max(y - wide, ends);
		d = max(d, mix(-0.004, 0.0052, clamp((r - 0.35) / 0.65, 0.0, 1.0)) * torn - 0.004 * (1.0 - torn) - abs(fract(f) - 0.5) * 0.052);
		vec3 leaf = c * (0.88 + 0.16 * side);
		leaf *= 1.0 + 0.1 * cos(q * 6.28318 / 0.0098) * seen(102.0, pw);
		leaf = mix(leaf, pale, 0.3 * smoothstep(0.75, 1.0, r));
		leaf = mix(leaf, pale, ink175(rib - 0.0006, 0.004, pw));
		col = mix(col, leaf, ink175(d, len * 0.12, pw));
	} else {
		float wide = len * 0.33 * pow(max(sin(3.14159 * pow(t, 0.75)), 0.0), 0.55);
		float r = clamp(y / max(wide, 0.0001), 0.0, 1.0);
		float gap = len * 0.062;
		float f = abs(fract((p.x - y * 0.95) / gap + 0.5 * side) - 0.5) * gap * 0.72;
		float half_ = gap * 0.3 * sqrt(max(1.0 - r, 0.0)) * (0.55 + 0.45 * smoothstep(0.0, 0.25, r));
		vec3 leaf = mix(c * (0.88 + 0.16 * side), pale, 0.35 * r);
		float near_ = ink175(max(f - half_, max(y - wide, ends)), 1.0, pw);
		float far = ink175(max(y - wide, ends), 1.0, pw) * 0.62 * (1.0 - 0.6 * r);   // (leaflets thinner than a pixel: what they come to)
		col = mix(col, leaf, mix(far, near_, seen(0.5 / gap, pw)));
		col = mix(col, pale, ink175(max(rib, ends), 0.003, pw));
	}
}
// where each leaf lies (x across from the middle, y up from the foot, the way it points, its length), the hind ones first, and [kind, green]
const int LEAVES175 = 33;
const vec4 LEAF175[33] = {
	vec4(-0.20, 0.10, 2.20, 0.34), vec4(0.22, 0.36, 0.70, 0.36), vec4(-0.18, 0.66, 2.70, 0.34), vec4(0.18, 0.98, 0.35, 0.36), vec4(-0.20, 1.26, 2.30, 0.36), vec4(0.20, 1.58, 0.95, 0.36), vec4(-0.16, 1.92, 2.55, 0.36), vec4(0.22, 2.14, 0.6, 0.34),
	vec4(0.24, 0.08, 1.15, 0.38), vec4(-0.27, 0.40, 1.95, 0.40), vec4(0.26, 0.70, 1.20, 0.38), vec4(-0.26, 0.97, 1.75, 0.38), vec4(0.27, 1.29, 1.45, 0.40), vec4(-0.27, 1.60, 1.90, 0.40), vec4(0.25, 1.88, 1.25, 0.38), vec4(-0.24, 2.20, 1.8, 0.38),
	vec4(0.05, 0.17, 2.55, 0.30), vec4(0.03, 0.55, 0.50, 0.32), vec4(-0.02, 0.86, 2.45, 0.30), vec4(0.02, 1.17, 0.62, 0.32), vec4(-0.03, 1.47, 2.60, 0.30), vec4(0.05, 1.76, 0.55, 0.32), vec4(-0.02, 2.06, 2.5, 0.30),
	vec4(-0.15, 0.02, 0.55, 0.27), vec4(0.17, 0.31, 2.85, 0.28), vec4(-0.17, 0.27, 0.10, 0.27), vec4(0.19, 0.55, 2.35, 0.26), vec4(-0.16, 0.75, 0.75, 0.29), vec4(0.17, 0.88, 2.95, 0.27), vec4(-0.18, 1.12, 0.25, 0.28), vec4(0.18, 1.44, 2.55, 0.29), vec4(-0.17, 1.74, 0.6, 0.29), vec4(0.17, 2.02, 2.75, 0.28)
};
const vec2 LEAFIS175[33] = {
	vec2(1.0, 4.0), vec2(1.0, 4.0), vec2(1.0, 4.0), vec2(1.0, 4.0), vec2(1.0, 4.0), vec2(1.0, 4.0), vec2(1.0, 4.0), vec2(1.0, 4.0),
	vec2(2.0, 3.0), vec2(2.0, 3.0), vec2(2.0, 3.0), vec2(2.0, 3.0), vec2(2.0, 3.0), vec2(2.0, 3.0), vec2(2.0, 3.0), vec2(2.0, 3.0),
	vec2(1.0, 2.0), vec2(1.0, 1.0), vec2(1.0, 2.0), vec2(1.0, 1.0), vec2(1.0, 2.0), vec2(1.0, 1.0), vec2(1.0, 2.0),
	vec2(0.0, 0.0), vec2(0.0, 1.0), vec2(0.0, 0.0), vec2(0.0, 0.0), vec2(0.0, 1.0), vec2(0.0, 0.0), vec2(0.0, 0.0), vec2(0.0, 1.0), vec2(0.0, 0.0), vec2(0.0, 1.0)
};
const vec3 GREEN175[5] = { vec3(0.055, 0.34, 0.24), vec3(0.13, 0.47, 0.25), vec3(0.45, 0.66, 0.27), vec3(0.13, 0.50, 0.42), vec3(0.80, 0.87, 0.70) };
vec3 jungle175(vec2 q, float pw) {
	vec3 col = vec3(0.95, 0.895, 0.765);
	for (int i = 0; i < LEAVES175; i++) {
		vec4 a = LEAF175[i];
		vec2 d = q - a.xy;
		float r = a.w * 0.54 + pw;
		if (dot(d, d) > r * r) { continue; }
		vec2 p = vec2(d.x * cos(a.z) + d.y * sin(a.z), d.y * cos(a.z) - d.x * sin(a.z));
		p.y += (fract(float(i) * 0.37) - 0.5) * 0.7 * (p.x * p.x / a.w - a.w * 0.08);   // (none of them lies quite straight)
		leaf175(col, p, a.w, LEAFIS175[i].x, GREEN175[int(LEAFIS175[i].y)], pw);
	}
	return col;
}
// a leaf off a lemon tree, from its foot at the origin along +x
void sprig176(inout vec3 col, vec2 p, float len, vec3 c, float pw) {
	float t = clamp(p.x / len, 0.0, 1.0);
	p.y += len * 0.12 * sin(3.14159 * t);
	float wide = len * 0.235 * pow(max(sin(3.14159 * pow(t, 0.85)), 0.0), 0.85);
	float d = max(abs(p.y) - wide, abs(p.x - len * 0.5) - len * 0.5);
	vec3 pale = mix(c, vec3(0.90, 0.95, 0.62), 0.6);
	vec3 leaf = c * (p.y > 0.0 ? 1.06 : 0.86);
	float q = (p.x - abs(p.y) * 0.8) / (len * 0.13);
	leaf = mix(leaf, pale, 0.5 * ink175(abs(fract(q) - 0.5) * len * 0.1 - 0.0005, 0.0012, pw));
	leaf = mix(leaf, pale, ink175(abs(p.y) - 0.0011, 0.002, pw));
	col = mix(col, leaf, ink175(d, len * 0.4, pw));
}
// a whole lemon (p from its middle, its tip toward +x; lit: the same turned upright, for its light side), two leaves at its stalk
void lemon176(inout vec3 col, vec2 p, vec2 lit, float sd, float pw) {
	vec2 st = p - vec2(-0.066, 0.0);
	sprig176(col, vec2(-st.x * 0.35 + st.y * 0.937, st.y * 0.35 + st.x * 0.937), 0.075, vec3(0.13, 0.46, 0.26), pw);
	sprig176(col, vec2(-st.x * 0.62 - st.y * 0.785, st.y * 0.62 - st.x * 0.785), 0.062, vec3(0.36, 0.62, 0.26), pw);
	float d = (length(p / vec2(0.066, 0.05)) - 1.0) * 0.05;
	float nib = (length((p - vec2(0.070, 0.0)) / vec2(0.018, 0.0125)) - 1.0) * 0.0125;
	float h = clamp(0.5 + 0.5 * (d - nib) / 0.011, 0.0, 1.0);
	d = mix(d, nib, h) - 0.011 * h * (1.0 - h);
	d = min(d, length(p - vec2(-0.067, 0.0)) - 0.0085);
	vec3 c = mix(vec3(1.0, 0.84, 0.13), vec3(0.94, 0.63, 0.07), smoothstep(0.1, 1.15, dot(lit / 0.055, vec2(0.35, -0.85))));
	c = mix(c, vec3(1.0, 0.94, 0.52), smoothstep(1.0, 0.45, length((lit - vec2(-0.014, 0.02)) / vec2(0.03, 0.017))) * 0.8);
	vec2 g = p / 0.0085;
	vec3 key = vec3(floor(g), sd);
	vec2 o = fract(g) - 0.3 - 0.4 * vec2(h3(key), h3(key + 4.0));
	c = mix(c, vec3(0.90, 0.62, 0.05), 0.55 * smoothstep(0.17, 0.08, length(o)) * seen(200.0, pw));   // (pores)
	c = mix(c, vec3(0.84, 0.52, 0.04), 0.8 * smoothstep(-0.0032, -0.0008, d) * min(1.0, 0.004 / pw));
	col = mix(col, c, ink175(d, 0.08, pw));
	col = mix(col, vec3(0.36, 0.42, 0.12), ink175(length(p - vec2(-0.0735, 0.0)) - 0.0042, 0.008, pw));
}
// a slice, or half of one
void slice176(inout vec3 col, vec2 p, float whole, float sd, float pw) {
	const float R = 0.058;
	float r = length(p);
	float cut = whole > 0.5 ? -1.0 : p.y - 0.012;
	float a = atan(p.y, p.x) / 6.28318 * 9.0 + 9.0 + sd;
	float id = floor(a);
	float in_ = min((0.5 - abs(fract(a) - 0.5)) * 0.698 * r - 0.0016, min(R - 0.0105 - r, r - 0.007));
	in_ = min(in_, -cut - 0.0025);
	vec3 c = mix(vec3(0.99, 0.75, 0.08), vec3(1.0, 0.985, 0.88), ink175(max(r - (R - 0.0052), cut + 0.0001), 0.1, pw));
	vec3 pulp = mix(vec3(1.0, 0.90, 0.36), vec3(0.99, 0.80, 0.17), smoothstep(0.012, 0.045, r));
	float drops = n3(vec3(fract(a) * 9.0, r * 150.0 - 2.0 * abs(fract(a) - 0.5), mod(id, 9.0) + sd * 7.0));
	pulp = mix(pulp, vec3(1.0, 0.97, 0.66), smoothstep(0.55, 0.85, drops) * 0.6 * seen(150.0, pw));
	c = mix(c, pulp, ink175(0.0016 - in_, 0.03, pw) * step(0.0, in_ + pw));
	float pip = step(0.62, h3(vec3(mod(id, 9.0), sd, 2.0)));
	c = mix(c, vec3(0.93, 0.85, 0.62), pip * ink175(length(vec2((r - 0.021) / 1.9, (fract(a) - 0.5) * 0.698 * r)) - 0.0026, 0.005, pw));
	col = mix(col, c, ink175(max(r - R, cut), whole > 0.5 ? 0.1 : 0.05, pw));
}
void bloom176(inout vec3 col, vec2 p, float pw) {
	float r = length(p);
	float a = fract(atan(p.y, p.x) / 6.28318 * 5.0 + 5.0) - 0.5;
	float d = r - 0.027 * (1.0 - 2.4 * a * a);
	vec3 c = mix(vec3(0.98, 0.975, 0.94), vec3(0.99, 0.93, 0.72), smoothstep(0.016, 0.003, r));
	c *= 1.0 - 0.14 * smoothstep(0.36, 0.5, abs(a)) * smoothstep(0.004, 0.012, r) * min(1.0, 0.004 / pw);
	c = mix(c, vec3(0.98, 0.72, 0.12), ink175(r - 0.0058, 0.011, pw));
	col = mix(col, vec3(0.42, 0.72, 0.74), 0.5 * ink175(d - 0.0016, 0.05, pw));
	col = mix(col, c, ink175(d, 0.05, pw));
}
// what lies where (x, y, the way it points, 0 a lemon, 1 a slice, 2 half a slice, 3 a blossom, 4 a sprig)
const int LEMONS176 = 48;
const vec4 LEMON176[48] = {
	vec4(-0.17, 0.09, 0.55, 0.0), vec4(0.04, 0.03, 0.4, 1.0), vec4(0.20, 0.13, 2.3, 0.0), vec4(0.00, 0.19, 1.9, 3.0), vec4(-0.29, 0.21, 0.9, 2.0), vec4(-0.11, 0.27, 2.75, 0.0),
	vec4(0.13, 0.29, 0.8, 1.0), vec4(0.28, 0.32, 2.0, 3.0), vec4(-0.26, 0.36, 0.2, 1.0), vec4(0.02, 0.41, 0.95, 0.0), vec4(0.22, 0.46, 3.6, 0.0), vec4(-0.14, 0.46, 1.0, 3.0),
	vec4(-0.23, 0.57, 5.3, 0.0), vec4(-0.04, 0.58, 0.1, 1.0), vec4(0.13, 0.61, 2.4, 2.0), vec4(0.29, 0.62, 0.3, 1.0), vec4(0.04, 0.72, 2.9, 0.0), vec4(-0.14, 0.72, 0.4, 3.0),
	vec4(0.21, 0.77, 0.7, 0.0), vec4(-0.25, 0.79, 0.6, 1.0), vec4(-0.09, 0.86, 5.6, 0.0), vec4(0.08, 0.89, 1.4, 3.0), vec4(0.25, 0.93, 0.9, 1.0), vec4(-0.26, 0.96, 1.0, 0.0),
	vec4(0.07, 1.01, 3.7, 0.0), vec4(-0.10, 1.05, 0.3, 1.0), vec4(0.22, 1.10, 5.5, 0.0), vec4(-0.27, 1.14, 2.0, 2.0), vec4(0.06, 1.18, 0.7, 1.0), vec4(-0.14, 1.23, 2.5, 0.0),
	vec4(0.29, 1.24, 0.2, 3.0), vec4(0.17, 1.31, 0.65, 0.0), vec4(-0.02, 1.35, 1.2, 3.0), vec4(-0.24, 1.38, 0.5, 1.0), vec4(-0.08, 1.48, 5.9, 0.0), vec4(0.10, 1.50, 0.9, 1.0),
	vec4(0.25, 1.50, 1.1, 0.0), vec4(-0.24, 1.58, 3.9, 0.0), vec4(0.03, 1.63, 2.6, 2.0), vec4(0.19, 1.67, 3.0, 0.0), vec4(-0.11, 1.71, 0.2, 1.0), vec4(0.05, 1.79, 0.8, 0.0),
	vec4(-0.25, 1.78, 0.6, 3.0), vec4(0.24, 1.83, 0.4, 1.0), vec4(-0.17, 1.89, 2.2, 0.0), vec4(-0.02, 1.93, 1.0, 1.0), vec4(0.17, 1.95, 5.6, 0.0),
	vec4(0.07, 2.01, 0.5, 3.0)
};
vec3 lemons176(vec2 q, float pw) {
	vec3 col = vec3(0.66, 0.885, 0.87);
	for (int i = 0; i < LEMONS176; i++) {
		vec4 a = LEMON176[i];
		vec2 d = q - a.xy;
		float r = (a.w < 0.5 ? 0.125 : 0.062) + pw;
		if (dot(d, d) > r * r) { continue; }
		vec2 p = vec2(d.x * cos(a.z) + d.y * sin(a.z), d.y * cos(a.z) - d.x * sin(a.z));
		if (a.w < 0.5) { lemon176(col, p, d, float(i), pw); }
		else if (a.w < 1.5) { slice176(col, p, 1.0, float(i) * 0.37, pw); }
		else if (a.w < 2.5) { slice176(col, p, 0.0, float(i) * 0.37, pw); }
		else { bloom176(col, p, pw); }
	}
	return col;
}
// a cushion's print at q (metres), dx and dy a pixel's two steps over it: seen aslant, several looks along the long one
// From a point on a unit ball to the nearest of PEBBLES points strewn evenly over it, along a spiral (a spherical Fibonacci
// lattice; its inverse, after Keinert and others, 2015: only the four corners round the point need looking at).
const float PEBBLES = 5000.0;
vec3 pebble163(vec3 p) {
	const float PHI = 1.6180339887;
	float k = max(2.0, floor(log2(PEBBLES * 6.2831853 * 0.5 * 2.2360680 * max(1.0 - p.z * p.z, 0.0001)) / log2(PHI + 1.0)));
	float fk = pow(PHI, k) / 2.2360680;
	vec2 f = vec2(round(fk), round(fk * PHI));
	vec2 ka = 2.0 * f / PEBBLES;
	vec2 kb = 6.2831853 * (fract((f + 1.0) * PHI) - (PHI - 1.0));
	mat2 ib = mat2(vec2(ka.y, -ka.x), vec2(kb.y, -kb.x)) / (ka.y * kb.x - ka.x * kb.y);
	vec2 c = floor(ib * vec2(atan(p.y, p.x), p.z - 1.0 + 1.0 / PEBBLES));
	vec3 best = vec3(9.0);
	for (int s = 0; s < 4; s++) {
		float i = clamp(dot(f, c + vec2(float(s & 1), float(s >> 1))), 0.0, PEBBLES - 1.0);
		float a = 6.2831853 * fract(i * PHI);
		float z = 1.0 - (2.0 * i + 1.0) / PEBBLES;
		vec3 q = vec3(vec2(cos(a), sin(a)) * sqrt(max(1.0 - z * z, 0.0)), z) - p;
		if (dot(q, q) < dot(best, best)) { best = q; }
	}
	return best;
}
vec3 print175(int which, vec2 q, vec2 dx, vec2 dy) {
	float lx = length(dx); float ly = length(dy);
	vec2 far = lx > ly ? dx : dy;
	float wide = max(max(lx, ly), 1e-6);
	float thin = max(abs(dx.x * dy.y - dx.y * dy.x) / wide, 1e-6);
	int n = int(clamp(ceil(wide / thin - 0.3), 1.0, 5.0));
	float pw = max(thin, wide / float(n));
	vec3 sum = vec3(0.0);
	for (int i = 0; i < n; i++) {
		vec2 at = q + far * ((float(i) + 0.5) / float(n) - 0.5);
		sum += which == 175 ? jungle175(at, pw) : lemons176(at, pw);
	}
	return mix(sum / float(n), which == 175 ? vec3(0.545, 0.67, 0.515) : vec3(0.745, 0.855, 0.665), smoothstep(0.04, 0.14, pw));   // (from far away: what it all comes to)
}
// everything in one hue: how strongly colored follows the dye, light and dark stay as they were (the sums of models.gd RECOLOR_SHADER)
vec3 dyed(vec3 c, vec3 to) {
	float hi = max(to.r, max(to.g, to.b)); float lo = min(to.r, min(to.g, to.b));
	vec3 hue = hi - lo < 0.0001 ? vec3(1.0) : (to - lo) / (hi - lo);
	float top = max(c.r, max(c.g, c.b)); float low = min(c.r, min(c.g, c.b));
	float s = clamp(mix((top - low) / max(top, 0.0001), (hi - lo) / max(hi, 0.0001), 0.75), 0.0, 1.0);
	return clamp(top * (0.35 + 0.9 * hi), 0.0, 1.0) * mix(vec3(1.0), hue, s);
}
// (modes 85 to 89, finish_switches.gd: alpha 1 on a face, 0 on a rubbed arris; UV.x the dirt that lies there)
vec3 sw_tilt(vec3 n, vec3 slope, mat4 view, mat3 model) {   // a normal in the thing's own space, leaned by its surface's slope there
	slope -= n * dot(slope, n);
	return normalize((view * vec4(model * normalize(n - slope), 0.0)).xyz);
}
float sw_dress(vec3 p, vec3 n, float sd) {   // stone dressed with a chisel: its strokes in ranks, a soft unevenness, pits
	vec3 q = abs(n);
	vec2 f = q.y > max(q.x, q.z) ? p.xz : (q.x > q.z + 0.002 ? p.zy : p.xy);
	float an = 0.55 + 0.5 * sd;
	f = vec2(f.x * cos(an) + f.y * sin(an), f.y * cos(an) - f.x * sin(an));
	float r = f.y * 24.0 + 0.3 * n3(vec3(f * 7.0, sd));
	float rank = floor(r);
	float v = fract(r);
	float t = f.x * 92.0 + rank * 3.7 + v * 1.3;
	float id = floor(t);
	float cut = smoothstep(0.0, 0.7, fract(t)) * (1.0 - smoothstep(0.8, 1.0, fract(t)));   // (each stroke short, straight and its own depth)
	float a0 = 0.05 + 0.25 * h3(vec3(id, rank, sd));
	cut *= smoothstep(a0, a0 + 0.12, v) * (1.0 - smoothstep(0.8, 0.95, v)) * smoothstep(0.35, 0.75, h3(vec3(id + 31.0, rank, sd)));
	float pit = smoothstep(0.7, 0.86, n3(p * 92.0 + sd));
	return cut * 0.0007 + n3(p * 24.0 + sd) * 0.0022 + n3(p * 71.0 + sd) * 0.0007 - pit * 0.0011;
}
float sw_lug(vec2 q) {   // tread plate: lens-shaped lugs, leaning left and right by turns
	vec2 c = q / 0.0275;
	vec2 id = floor(c);
	vec2 f = (fract(c) - 0.5) * 0.0275;
	float s = mod(id.x + id.y, 2.0) < 0.5 ? 0.7071 : -0.7071;
	vec2 r = vec2(f.x * 0.7071 + f.y * s, f.y * 0.7071 - f.x * s) / vec2(0.0142, 0.0042);
	return clamp((1.0 - r.x * r.x - abs(r.y)) * 1.7, 0.0, 1.0);
}
// ---- modes 130 to 134 (finish2_b18.gd: instruments, gear, gold)
// what bright brass has to show: a pale sky, three tall windows with a bar across each, a dark line at the horizon, warm light off the floor
float room130(vec3 rv, float blur) {
	float az = atan(rv.x, rv.z);
	float wd = cos(3.0 * az + 0.7);
	float win = smoothstep(0.66 - blur, 0.78 + blur * 0.6, wd) * smoothstep(0.03 - blur, 0.13 + blur, rv.y) * (1.0 - smoothstep(0.66 - blur, 0.76 + blur, rv.y));
	win *= 1.0 - 0.75 * (1.0 - smoothstep(0.012, 0.04, abs(rv.y - 0.4))) * (1.0 - smoothstep(0.0, 0.2, blur));
	float sky = mix(0.5, 0.95, smoothstep(0.0, 0.95, rv.y));
	float low = mix(0.44, 0.15, smoothstep(-0.85, -0.02, rv.y));
	low += 0.66 * smoothstep(0.3 - blur, 0.88 + blur * 0.4, wd) * smoothstep(0.05, 0.24, -rv.y) * (1.0 - 0.6 * smoothstep(0.55, 0.95, -rv.y));   // (the windows' light lying on the floor)
	return mix(low, sky, smoothstep(-0.04 - blur * 0.6, 0.05 + blur * 0.6, rv.y)) + 0.6 * win;
}
// metal of color c (as seen) with that much light in it: deep and warm in the dark of a reflection, near white at the top
vec3 gild130(vec3 c, float t) {
	vec3 k = mix(c * c * 0.42, c, smoothstep(0.08, 0.62, t));
	return mix(k, mix(c, vec3(1.0, 0.98, 0.88), 0.78), smoothstep(0.7, 1.3, t));
}
// a few shallow dents and the slight waves of hammered tube: how far the surface leans, in the thing's own space
vec3 dents130(vec3 p, float sd, float size, float often) {
	vec3 id = floor(p / size);
	vec3 q = p - (id + 0.5) * size;
	float r = size * mix(0.16, 0.34, h3(id + sd + 2.0));
	vec3 c = (vec3(h3(id + sd + 5.0), h3(id + sd + 7.0), h3(id + sd + 11.0)) - 0.5) * (size - 2.0 * r);
	vec3 d = q - c;
	float s = length(d) / r;
	float on = step(h3(id + sd), often) * step(s, 1.0);
	return d / max(length(d), 1e-5) * on * s * (1.0 - s * s) * 0.6;
}
// (modes 125 to 129, finish2_b15.gd: inside the cottage, the townhouse and the barn)
float rock125(vec3 p, float sd, float mortar, float w) {   // a riven stone's face, or the trowelled lime between stones
	if (mortar > 0.5) { return n3(p * 58.0) * 0.0026 + n3(p * 290.0) * 0.0009 * seen(290.0, w); }
	vec3 q = p * vec3(15.0, 27.0, 15.0) + sd;
	float led = n3(q) * 5.0;
	float ledge = (floor(led) + smoothstep(0.55, 1.0, fract(led))) * 0.2;   // (it splits in steps)
	float pit = smoothstep(0.68, 0.84, n3(p * 120.0 + sd)) * seen(120.0, w);
	return ledge * 0.0042 + n3(p * 42.0 + sd) * 0.0036 + n3(p * 95.0 + sd) * 0.0016 * seen(95.0, w) + n3(p * 210.0 + sd) * 0.0008 * seen(210.0, w) - pit * 0.0012;
}
float brick126(vec3 p, float sd, float mortar, float w) {
	if (mortar > 0.5) { return n3(p * 80.0) * 0.0016 + n3(p * 340.0) * 0.0006 * seen(340.0, w); }
	float crease = abs(n3(vec3(p.x * 21.0, p.y * 60.0, p.z * 21.0) + sd) - 0.5);
	float pop = smoothstep(0.78, 0.9, n3(p * 74.0 + sd));   // (a face blown off here and there)
	return n3(p * 47.0 + sd) * 0.0014 + n3(p * 260.0 + sd) * 0.0005 * seen(260.0, w) - (1.0 - smoothstep(0.0, 0.05, crease)) * 0.0007 - pop * 0.0019;
}
// old paint on boards: x how much of it is left (0..1), y how near its broken edge, z the wood's grain
vec3 flake127(vec2 q, float sd, float edge, float pw) {
	float long_ = n3(vec3(q.x * 5.5, q.y * 95.0, sd)) * 0.6 + n3(vec3(q.x * 19.0, q.y * 230.0, sd + 3.0)) * 0.4;
	float area = fb(vec3(q.x * 2.1, q.y * 6.0, sd + 7.0));
	float t = long_ * 0.62 + area * 0.62 + edge * 0.34 - 0.04 * n3(vec3(q * 260.0, sd));
	float soft = 0.012 + pw * 5.0;
	float gone = smoothstep(0.76 - soft, 0.76 + soft, t);
	float rim = smoothstep(0.66, 0.76, t) * (1.0 - gone);
	return vec3(1.0 - gone, rim, n3(vec3(q.x * 7.0, q.y * 380.0, sd)) * 0.55 + n3(vec3(q.x * 2.6, q.y * 92.0, sd + 5.0)) * 0.45);
}
// loose hay (q metres): forkfuls of stalks, each lying its own way, each layer hiding the ones under it. x how high the one on
// top lies, y which it is
vec2 stalks128(vec2 q, float sd, float pw) {
	vec2 top = vec2(0.0, 0.5);
	vec2 bent = q + 0.05 * vec2(n3(vec3(q * 9.0, sd)) - 0.5, n3(vec3(q * 9.0, sd + 5.0)) - 0.5);
	for (int i = 0; i < 8; i++) {
		float f = float(i);
		vec2 lot = floor(bent / 0.13 + f * vec2(0.37, 0.61));
		float a = 6.2832 * h3(vec3(lot, f * 3.0 + sd));
		vec2 r = vec2(q.x * cos(a) + q.y * sin(a), q.y * cos(a) - q.x * sin(a));
		r.y += 0.03 * (n3(vec3(r.x * 7.0, r.y * 3.0, f * 7.0 + sd)) - 0.5);   // (they bend)
		float pitch = 0.0052 + 0.0009 * f;
		float row = floor(r.y / pitch);
		float id = h3(vec3(row, f * 13.0, sd));
		float seg = r.x * (3.6 + 4.0 * id) + id * 17.0;
		float s = h3(vec3(floor(seg), row, f * 31.0 + 2.0));
		float ends = smoothstep(0.0, 0.05, fract(seg)) * smoothstep(1.0, 0.95, fract(seg));
		float x = abs(fract(r.y / pitch) - 0.5) * 2.0;
		float thick = 0.34 + 0.5 * h3(vec3(row, floor(seg), 5.0));
		float aa = pw / pitch * 1.4 + 0.03;
		float on = step(0.5, s) * ends * (1.0 - smoothstep(thick - aa, thick + aa, x));
		float h = on * (0.3 + 0.7 * (f + 1.0) / 8.0) * (1.0 - 0.3 * x * x);
		if (h > top.x) { top = vec2(h, fract(s * 7.0 + id)); }
	}
	return top;
}
vec2 hay128(vec2 q, float sd, float pw) {   // (from further off only the thicker wisps are left to see, then the forkfuls)
	float far = smoothstep(0.0013, 0.0026, pw);
	vec2 near_ = far < 1.0 ? stalks128(q, sd, pw) : vec2(0.0);
	vec2 wisps = far > 0.0 ? stalks128(q * 0.4, sd + 9.0, pw * 0.4) * vec2(0.85, 1.0) + vec2(0.1, 0.0) : vec2(0.0);
	return mix(mix(near_, wisps, far), vec2(0.6, 0.5), smoothstep(0.0055, 0.014, pw) * 0.8);
}
float wood127(vec2 q, float sd, float edge, float pw) {
	vec3 f = flake127(q, sd, edge, pw);
	float bare = f.z * 0.0011 * seen(380.0, pw) - check75(q, sd, pw) * 0.0018;
	float x = abs(fract(q.x * 46.0 + 1.6 * n3(vec3(q * vec2(20.0, 160.0), sd))) - 0.5);   // (the paint has cracked across the grain, and curls)
	float coat = 0.0009 + 0.0004 * f.y + n3(vec3(q.x * 9.0, q.y * 140.0, sd + 9.0)) * 0.0004 - (1.0 - smoothstep(0.0, 0.07, x)) * 0.0003 * seen(120.0, pw);
	return mix(bare, coat, f.x);
}
// ---- modes 155 to 159 (finish2_b16.gd)
// the flat faces a rock breaks into, f a metre: xyz a direction of its own for each, w its own number
vec4 chip155(vec3 p) {
	vec3 i = floor(p - 0.5); vec3 f = p - i;
	float best = 9.0; vec3 id = vec3(0.0);
	for (int k = 0; k < 8; k++) {
		vec3 g = vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		vec3 c = i + g;
		vec3 o = g + 0.18 + 0.64 * vec3(h3(c), h3(c + 17.3), h3(c + 41.9)) - f;
		float d = dot(o, o);
		if (d < best) { best = d; id = c; }
	}
	return vec4(h3(id + 5.1), h3(id + 27.7), h3(id + 63.3), h3(id + 91.7)) * vec4(2.0, 2.0, 2.0, 1.0) - vec4(1.0, 1.0, 1.0, 0.0);
}
// fine grain, f to a metre (turned off the axes and laid over itself: straight, its little squares showed)
float grain156(vec3 p, float f) {
	vec3 a = mat3(vec3(0.7071, 0.4082, 0.5774), vec3(-0.7071, 0.4082, 0.5774), vec3(0.0, -0.8165, 0.5774)) * p * f;
	return n3(a) * 0.6 + n3(a.zxy * 1.7 + 11.3) * 0.4;
}
// how a number drawn over a face grows, per metre, as a slope on it (view space)
vec3 slope156(vec3 nn, vec3 p, float x) {
	vec3 dx = dFdx(p); vec3 dy = dFdy(p);
	vec3 r1 = cross(dy, nn); vec3 r2 = cross(nn, dx);
	float det = dot(dx, r1);
	return (dFdx(x) * r1 + dFdy(x) * r2) * sign(det) / max(abs(det), 1e-12);
}
// an edge of a block, where x reaches `to`: xyz the way over it, w how many metres off it is
vec4 arris156(vec3 nn, vec3 p, float x, float to) {
	vec3 g = slope156(nn, p, x);
	float l = length(g);
	return l < 1e-3 ? vec4(0.0, 0.0, 0.0, 9.0) : vec4(g / l, (to - x) / l);
}
// lichen: a few round crusts, ragged at the rim. x how much, y how near its rim, z its own number
vec3 lichen156(vec3 p, float many) {
	vec3 i = floor(p * 13.0 - 0.5); vec3 f = p * 13.0 - i;
	vec3 got = vec3(0.0);
	float rag = n3(p * 95.0) * 0.6 + n3(p * 260.0) * 0.4;
	for (int k = 0; k < 8; k++) {
		vec3 g = vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		vec3 c = i + g;
		float own = h3(c + 7.7);
		if (own > many) { continue; }
		vec3 o = g + 0.25 + 0.5 * vec3(h3(c), h3(c + 17.3), h3(c + 41.9)) - f;
		float d = length(o) / (0.14 + 0.24 * h3(c + 3.1)) + (rag - 0.5) * 0.75;
		float on = 1.0 - smoothstep(0.86, 1.0, d);
		if (on > got.x) { got = vec3(on, smoothstep(0.45, 0.9, d), h3(c + 60.2)); }
	}
	return got;
}
// (modes 150 to 154, finish2_b14.gd)
float turn150(vec2 p, float s) {   // noise in four sizes, each turned a little further, so no squares show
	float h = n3(vec3(p, s)) * 0.4;
	p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 1.9;
	h += n3(vec3(p, s + 3.0)) * 0.27;
	p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 1.9;
	h += n3(vec3(p, s + 7.0)) * 0.19;
	p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 1.9;
	return h + n3(vec3(p, s + 11.0)) * 0.14;
}
float lime150(vec2 q, float sd, float pw) {   // plaster laid on with a trowel: each sweep's far edge left as a low ridge, brush hairs over it
	float h = n3(vec3(q * 3.1, sd)) * 0.0042 + n3(vec3(q * 9.0, sd + 4.0)) * 0.0012;
	for (int k = 0; k < 2; k++) {
		float fk = float(k);
		vec2 g = q * vec2(2.3, 2.9) + fk * vec2(0.5, 0.37) + sd;
		vec2 id = floor(g);
		float a = h3(vec3(id, 3.0 + fk)) * 6.28318;
		vec2 f = (fract(g) - 0.5 - 0.16 * vec2(cos(a), sin(a))) * vec2(0.435, 0.345);
		f = vec2(f.x * cos(a) + f.y * sin(a), (f.y * cos(a) - f.x * sin(a)) * 1.7);
		float d = length(f) - 0.1 - 0.05 * h3(vec3(id, 8.0 + fk)) + 0.006 * n3(vec3(q * 21.0, sd));
		h += smoothstep(0.003 + pw, -0.003 - pw, d) * 0.0008 * smoothstep(-0.02, 0.06, f.x) * step(0.35, h3(vec3(id, 11.0 + fk)));   // (only its leading edge)
	}
	h += turn150(q * 34.0, sd + 20.0) * 0.0011;
	h += (n3(vec3(q.x * 9.0 + q.y * 4.0, q.y * 260.0 - q.x * 60.0, sd)) - 0.5) * 0.00022 * seen(260.0, pw);
	return h + (n3(vec3(q * 120.0, sd)) - 0.5) * 0.0003 * seen(120.0, pw);
}
float crack150(vec2 q, float sd, float pw) {   // hairline cracks, a few, running on without a break
	vec2 p = q * 0.9 + 0.13 * vec2(n3(vec3(q * 5.0, sd)), n3(vec3(q * 5.0 + 9.0, sd))) + 0.02 * vec2(n3(vec3(q * 31.0, sd)), n3(vec3(q * 31.0 + 9.0, sd)));
	float a = n3(vec3(p, sd + 1.0)) - 0.5;
	float b = n3(vec3(p + vec2(0.01, 0.0), sd + 1.0)) - 0.5;
	float c = n3(vec3(p + vec2(0.0, 0.01), sd + 1.0)) - 0.5;
	float far = abs(a) / max(length(vec2(b - a, c - a)) * 100.0 * 0.9, 0.2);   // (metres from the line)
	return (1.0 - smoothstep(0.0006, 0.0018 + pw, far)) * smoothstep(0.52, 0.64, n3(vec3(q * 0.75, sd + 6.0))) * min(1.0, 0.0022 / (pw + 0.0005));
}
float chip150(vec2 q, float sd) {   // over 0: the wash has come away
	return n3(vec3(q * 6.5, sd + 12.0)) * 0.62 + turn150(q * 24.0, sd + 13.0) * 0.38 - 0.845;
}
float stone151(vec3 p, vec3 n, float sd, float kind, float pw) {   // 0 dressed, 1 a field stone, 2 mortar
	if (kind > 1.5) {
		return n3(p * 44.0) * 0.0032 + n3(p * 130.0) * 0.0016 * seen(130.0, pw) + n3(p * 270.0) * 0.0006 * seen(270.0, pw);
	}
	if (kind > 0.5) {
		float a = n3(p * 13.0 + sd);
		float b = n3(p * vec3(33.0, 52.0, 33.0) + sd);
		return abs(a - 0.5) * 0.010 + b * 0.0032 + n3(p * 105.0 + sd) * 0.0011 * seen(105.0, pw) - smoothstep(0.72, 0.86, n3(p * 64.0 + sd + 9.0)) * 0.0014;
	}
	vec3 q = abs(n);
	vec2 f = q.y > max(q.x, q.z) ? p.xz : (q.x > q.z + 0.002 ? p.zy : p.xy);
	float an = (h3(vec3(sd, 2.0, 7.0)) - 0.5) * 1.1 + 0.785;
	f = vec2(f.x * cos(an) + f.y * sin(an), f.y * cos(an) - f.x * sin(an));
	float rank = floor(f.x * 17.0 + 0.4 * n3(vec3(f * 6.0, sd)));   // (a claw chisel: ranks of small ruts side by side, each rank starting anew)
	float rut = f.y * 150.0 + 5.0 * h3(vec3(rank, sd, 1.0)) + 1.5 * n3(vec3(f * 14.0, sd + rank));
	float cut = (0.5 + 0.5 * cos(rut * 6.28318)) * smoothstep(0.3, 0.62, n3(vec3(f.x * 17.0, f.y * 5.0, sd + 3.0)));
	return n3(p * 21.0 + sd) * 0.0026 + n3(p * 78.0 + sd) * 0.0008 - cut * 0.00055 * seen(150.0, pw) - smoothstep(0.74, 0.88, n3(p * 88.0 + sd)) * 0.0012;
}
float wool152(vec2 q, float kind, float sd, float pw) {
	float lump = n3(vec3(q * 18.0, sd)) * 0.0022 + n3(vec3(q * 47.0, sd)) * 0.0007;
	if (kind < 0.5) {   // (twill: thick threads stepping sideways a row at a time)
		vec2 t = q * 205.0;
		float row = floor(t.y);
		float a = fract((t.x + row) * 0.5) * 2.0 - 1.0;
		float b = fract(t.y) * 2.0 - 1.0;
		return lump + sqrt(max(0.0, 1.0 - a * a * 0.8 - b * b * 0.5)) * 0.0011 * seen(205.0, pw);
	}
	vec2 t = q * (kind < 1.5 ? 620.0 : 420.0) * 3.14159;
	return lump * 0.7 + sin(t.x) * sin(t.y) * 0.00018 * seen(kind < 1.5 ? 310.0 : 210.0, pw);
}
float fold152(vec2 q, float sd) {   // creases slept into it: long, soft, a few ways
	float h = 0.0;
	for (int k = 0; k < 3; k++) {
		float a = (float(k) - 1.0) * 0.85 + 0.5 * sin(sd + float(k) * 2.1);
		vec2 p = vec2(q.x * cos(a) + q.y * sin(a), q.y * cos(a) - q.x * sin(a));
		float n = n3(vec3(p.x * 1.4, p.y * 6.5 + 0.7 * n3(vec3(q * 5.0, sd)), sd + float(k) * 9.0)) - 0.5;
		h += exp(-abs(n) * 11.0) * smoothstep(0.42, 0.72, n3(vec3(q * 1.7, sd + float(k) * 5.0 + 2.0))) * 0.0055;
	}
	return h + n3(vec3(q * 7.0, sd)) * 0.003;
}
vec2 soil153(vec3 p, float pw) {   // crumbs: how high here, and that crumb's own number
	float h = n3(p * 9.0) * 0.012;
	float id = 0.5;
	for (int k = 0; k < 3; k++) {
		float f = k == 0 ? 34.0 : (k == 1 ? 78.0 : 170.0);
		vec2 g = p.xz * f + float(k) * 7.0;
		vec2 c = floor(g);
		float best = 0.0;
		float bid = 0.5;
		for (int j = 0; j < 9; j++) {
			vec2 o = vec2(float(j % 3) - 1.0, float(j / 3) - 1.0);
			vec3 cid = vec3(c + o, float(k));
			vec2 at = o + 0.15 + 0.7 * vec2(h3(cid), h3(cid + 5.0));
			float r = 0.35 + 0.45 * h3(cid + 9.0);
			vec2 d = (g - c - at) * vec2(1.0, 0.8 + 0.4 * h3(cid + 13.0));
			float up = sqrt(max(0.0, 1.0 - dot(d, d) / (r * r))) * r;
			if (up > best) { best = up; bid = h3(cid + 17.0); }
		}
		float vis = seen(f, pw);
		h += best / f * 0.75 * vis;
		if (best > 0.25 && vis > 0.3) { id = bid; }
	}
	return vec2(h - 0.004, id);
}
// ---- modes 160 to 164 (finish2_b12.gd)
vec2 flat160(vec3 p, vec3 n) { vec3 a = abs(n); return a.y > max(a.x, a.z) ? p.xz : (a.x > a.z + 0.002 ? p.zy : p.xy); }
vec3 cell160(vec2 q) {   // the nearest of a scatter of points: two numbers of its own, and how much nearer than the next
	vec2 i = floor(q); vec2 f = fract(q);
	float a = 9.0; float b = 9.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float d = length(g + vec2(h3(vec3(i + g, 1.7)), h3(vec3(i + g, 5.3))) - f);
			if (d < a) { b = a; a = d; id = i + g; } else if (d < b) { b = d; }
		}
	}
	return vec3(h3(vec3(id, 9.1)), h3(vec3(id, 3.3)), b - a);
}
// ---- modes 145 to 149 (finish2_b11.gd: the forge and the shops' insides); each q is in metres
// charred timber: scales of char, longer along the grain, split deep between them (gives the height and how near a crack is)
vec2 char145(vec2 q, float sd, float pw) {
	vec2 wob = vec2(n3(vec3(q.x * 9.0, q.y * 22.0, sd)), n3(vec3(q.x * 7.0, q.y * 19.0, sd + 4.0))) - 0.5;
	vec2 p = (q + wob * vec2(0.022, 0.011)) / vec2(0.066, 0.033);
	p.x += 0.6 * n3(vec3(q.x * 3.0, floor(p.y) * 3.7, sd));
	vec2 i = floor(p); vec2 f = fract(p);
	float d1 = 9.0; float d2 = 9.0; float own = 0.0;
	for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		float a = h3(vec3(i + g, sd));
		vec2 d = g + 0.12 + 0.76 * vec2(a, h3(vec3(i + g, sd + 7.0))) - f;
		float l = max(abs(d.x) * 0.82, abs(d.y)) * 0.6 + length(d) * 0.4;     // (squarish scales, not round ones)
		if (l < d1) { d2 = d1; d1 = l; own = a; } else if (l < d2) { d2 = l; }
	} }
	float e = d2 - d1;
	float k = seen(26.0, pw);
	float open = mix(0.02, 0.11, own * own);
	float plate = smoothstep(open * 0.3, open + 0.42, e);
	float ck = (1.0 - smoothstep(open * 0.45, open + 0.05 + pw * 18.0, e)) * k;
	float fib = n3(vec3(q.x * 21.0, q.y * 330.0, sd)) * seen(330.0, pw);
	return vec2((0.0056 * sqrt(plate) - 0.002 * ck) * k + 0.0011 * fib, ck);
}
// firebrick in running bond: x its height, y 1 on a brick, z the brick's own shade
vec3 brick145(vec2 q, float sd, float pw) {
	vec2 s = vec2(0.231, 0.077);
	vec2 p = q / s;
	float row = floor(p.y);
	p.x += 0.5 * mod(row, 2.0) + 0.05 * h3(vec3(row, sd, 3.0));
	vec2 id = vec2(floor(p.x), row);
	vec2 f = fract(p);
	vec2 e2 = min(f, 1.0 - f) * s;
	float e = min(e2.x, e2.y) - 0.0034 - 0.0042 * n3(vec3(q * 55.0, sd)) * n3(vec3(q * 17.0, sd + 4.0));
	float on = smoothstep(-0.0005 - pw * 0.6, 0.0012 + pw * 0.6, e);
	float tone = h3(vec3(id, sd + 5.0));
	float high = smoothstep(-0.001, 0.0055, e) * (0.0032 + 0.0028 * tone);
	return vec3(high + 0.0009 * n3(vec3(q * 120.0, sd)) * seen(120.0, pw), on, tone);
}
// hammer blows on hot iron: shallow flats, each its own lean
float blow147(vec2 q, float sd, float pw) {
	vec2 p = q / 0.021;
	vec2 i = floor(p); vec2 f = fract(p);
	float best = 9.0;
	for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = vec2(h3(vec3(i + g, sd)), h3(vec3(i + g, sd + 7.0)));
		vec2 d = g + 0.15 + 0.7 * o - f;
		best = min(best, dot(d, d) + 0.35 * h3(vec3(i + g, sd + 13.0)));
	} }
	return best * 0.0011 * seen(48.0, pw);
}
// a cushion's deep buttoning (kind 1) or cloth hung in folds (kind 2, q.y up from its foot): height in metres
float soft148(vec2 q, float kind, float sd) {
	if (kind < 1.5) {
		vec2 d = vec2(q.x + q.y, q.x - q.y) / 0.17;
		vec2 s = abs(sin(3.14159 * d));
		float pil = pow(s.x * s.y, 0.3);
		vec2 c = fract(d + 0.5) - 0.5;
		float r = length(c) * 0.12;                                    // metres from the nearest button
		float dip = exp(-r * r / 0.0006);
		float btn = sqrt(max(0.0, 1.0 - r * r / 0.0001));
		float pull = 0.0011 * sin(atan(c.y, c.x) * 11.0 + sd) * exp(-pow(abs((r - 0.03) / 0.016), 2.0));
		return 0.017 * pil - 0.007 * dip + 0.0065 * btn + pull;
	}
	float f = q.x / 0.074 + 0.55 * n3(vec3(q.x * 4.0, q.y * 1.1, sd)) + 0.10 * sin(q.y * 9.0 + q.x * 3.0);
	float a = sin(f * 6.28318);
	float deep = mix(1.0, 0.45, smoothstep(0.24, 0.5, q.y));             // (gathered in at the top: shallower, finer)
	float fine = sin(q.x * 6.28318 / 0.0215 + 2.0 * n3(vec3(q.x * 9.0, q.y * 2.0, sd))) * smoothstep(0.2, 0.5, q.y);
	return (0.0125 * (a * 0.8 + 0.2 * a * a) * deep) + 0.0016 * fine + 0.004 * n3(vec3(q.x * 6.0, q.y * 6.0, sd));
}
// planished copper: the small hammer's facets in rows round it (q: metres round, metres up)
vec2 dent149(vec2 q, float sd, float pw) {
	// (each blow a shallow round dish, meeting its neighbours in soft creases: the nearest of the nine round about)
	vec2 p = vec2(q.x / 0.0145, q.y / 0.0125);
	vec2 i = floor(p);
	float best = 9.0;
	float next = 9.0;
	float tone = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			vec2 at = c + vec2(0.5 + 0.5 * mod(c.y, 2.0) - 0.25, 0.5) + (vec2(h3(vec3(c, sd)), h3(vec3(c, sd + 3.0))) - 0.5) * 0.55;
			vec2 d = p - at;
			float l = dot(d, d);
			if (l < best) { next = best; best = l; tone = h3(vec3(c, sd + 7.0)) - 0.5; } else if (l < next) { next = l; }
		}
	}
	float k = seen(74.0, pw);
	float crease = smoothstep(0.0, 0.3, next - best);
	return vec2(best * 0.0008 * mix(0.75, 1.0, crease) * k, tone * crease * k);
}
// (modes 120 to 124, finish2_b13.gd)
float b13_roll(vec2 q, float sd, float w) {   // paint rolled on plaster: the trowel's slow waves, the roller's stipple
	float s = n3(vec3(q * 5.5, sd)) * 0.0042 + n3(vec3(q * vec2(17.0, 13.0), sd + 3.0)) * 0.0011;
	return s + (n3(vec3(q * 210.0, sd)) * 0.0004 + n3(vec3(q * 420.0, sd)) * 0.00018) * seen(260.0, w);
}
float b13_bead(float x) {   // across beaded boards 85 mm wide: a sunk joint, a round bead beside it, the flat (x metres)
	float m = (fract(x / 0.085) - 0.5) * 0.085;
	float b = (abs(m) - 0.0074) / 0.0044;
	return -0.0036 * (1.0 - smoothstep(0.0010, 0.0030, abs(m))) + 0.0010 * sqrt(max(1.0 - b * b, 0.0));
}
float b13_scratch(vec2 q, float sd, float w) {   // fine scratches lying every way
	float s = 0.0;
	for (int i = 0; i < 3; i++) {
		float a = 0.5 + float(i) * 1.9 + sd;
		vec2 r = vec2(q.x * cos(a) + q.y * sin(a), q.y * cos(a) - q.x * sin(a));
		vec2 c = vec2(r.x / 0.11, r.y / 0.021);
		c.x += h3(vec3(floor(c.y), sd, float(i))) * 5.0;
		vec3 id = vec3(floor(c), sd + float(i) * 7.0);
		float t = fract(c.x);
		float at = 0.2 + 0.6 * h3(id + 3.0) + (t - 0.5) * 0.5 * (h3(id + 5.0) - 0.5);
		float d = abs(fract(c.y) - at) * 0.021;
		s = max(s, step(0.6, h3(id)) * smoothstep(0.0, 0.2, t) * smoothstep(0.75, 0.4, t) * (1.0 - smoothstep(0.0003, 0.0004 + w, d)) * min(1.0, 0.0009 / (w + 0.0004)));
	}
	return s;
}
float b13_land(vec3 d) {   // (finish2_b13.gd globe_land() has the same sums)
	vec3 q = d * 2.3 + vec3(4.3, 11.7, 2.9);
	float wa = n3(q * 2.0 + 5.0) - 0.5;
	return (fb(q + vec3(wa, -wa, wa) * 0.5) - 0.47) * 5.0;
}
// (end 120)
void fragment() {
	vec3 col = COLOR.rgb;
	float al = COLOR.a;
	float u = UV.x;
	float v = UV.y;
	float sd = UV2.y * 57.0;
	float an = u * 6.28318;
	vec3 cy = vec3(cos(an), sin(an), 0.0);
	float w = length(fwidth(lp)) + 1e-6;
	float rough = 0.6;
	float spec = 0.4;
	float metal = 0.0;
	float hh = 0.0;
	vec3 glow = vec3(0.0);
	vec3 back = vec3(0.0);
	vec3 N = NORMAL;
	float fres = pow(1.0 - clamp(dot(N, VIEW), 0.0, 1.0), 3.0);
	vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, N), 0.0)).xyz);
	if (mode == 0) {                       // anything damp and plain: a pea, butter, sauce (alpha: how shiny)
		col *= 0.92 + 0.14 * n3(lp * 60.0 + sd);
		rough = mix(0.85, 0.14, al);
		spec = 0.45;
		glow = col * 0.03;
	} else if (mode == 1) {                // tomato (v: foot to stalk)
		float st = n3(vec3(cy.xy * 13.0, v * 2.2) + sd);
		float big = n3(vec3(cy.xy * 1.6, v * 2.0) + sd);
		col *= 0.86 + 0.16 * st + 0.12 * big;
		col = mix(col, vec3(0.92, 0.34, 0.1), smoothstep(0.55, 0.85, big) * 0.35);
		float sh = smoothstep(0.8, 0.98, v + 0.1 * (st - 0.5));
		col = mix(col, vec3(0.8, 0.5, 0.14), sh * 0.75);
		col = mix(col, vec3(0.98, 0.72, 0.42), smoothstep(0.84, 0.9, n3(lp * 330.0 + sd)) * 0.35 * seen(330.0, w));
		col = mix(col, vec3(0.42, 0.26, 0.12), line(v, 0.03) * 0.8);
		rough = 0.2 + 0.1 * st;
		spec = 0.55;
		glow = vec3(0.8, 0.1, 0.03) * (0.03 + 0.08 * fres);
		hh = st * 0.0006;
	} else if (mode == 2) {                // onion: dry skin, its veins gathered at root and neck, torn where it flaked
		float wob = n3(vec3(cy.xy * 2.0, v * 3.0) + sd) * 1.6;
		float vein = pow(0.5 + 0.5 * sin(an * 26.0 + wob * 5.0), 6.0);
		float fine = n3(vec3(cy.xy * 42.0, v * 3.0) + sd);
		float torn = n3(vec3(cy.xy * 2.6, v * 3.4) + sd * 1.7) + 0.12 * (fine - 0.5);
		float gone = smoothstep(0.6, 0.615, torn);
		col *= 0.84 + 0.2 * fine + 0.1 * n3(vec3(cy.xy * 3.0, v * 2.0) + sd);
		col = mix(col, col * vec3(0.66, 0.5, 0.4), vein * 0.55);
		vec3 under = vec3(0.93, 0.79, 0.56) * (0.9 + 0.14 * fine);
		under = mix(under, vec3(0.75, 0.66, 0.4), vein * 0.4);
		col = mix(col, under, gone * 0.85);
		col = mix(col, vec3(0.42, 0.25, 0.12), (smoothstep(0.575, 0.6, torn) - gone) * 0.8);
		col = mix(col, vec3(0.45, 0.33, 0.2), smoothstep(0.07, 0.015, v) * 0.8);
		col = mix(col, vec3(0.72, 0.56, 0.34) * (0.7 + 0.5 * fine), smoothstep(0.8, 0.92, v) * 0.85);
		rough = mix(0.42, 0.24, gone) + 0.2 * smoothstep(0.8, 0.9, v);
		spec = 0.5;
		hh = vein * 0.0009 - gone * 0.0012 + fine * 0.0003;
	} else if (mode == 3) {                // potato: russet, netted, a little earth
		vec3 q = lp + sd;
		float big = fb(q * 9.0);
		float net = 1.0 - smoothstep(0.0, 0.09, abs(n3(q * 44.0) - 0.5));
		float net2 = 1.0 - smoothstep(0.0, 0.12, abs(n3(q * 95.0) - 0.5));
		float fl = seen(95.0, w);
		col *= 0.78 + 0.4 * big;
		col = mix(col, col * vec3(0.78, 0.68, 0.56), net * 0.22 * smoothstep(0.35, 0.65, n3(q * 13.0)) + net2 * 0.25 * fl);
		col = mix(col, vec3(0.34, 0.24, 0.15), smoothstep(0.6, 0.8, n3(q * 7.0 + 11.0)) * 0.45 * (0.5 + 0.5 * n3(q * 60.0)));
		col = mix(col, vec3(0.93, 0.8, 0.52), smoothstep(0.86, 0.9, n3(q * 160.0)) * 0.4 * seen(160.0, w));
		rough = 0.86;
		spec = 0.2;
		hh = big * 0.0025 - net * 0.0007 - net2 * 0.0003 * fl;
	} else if (mode == 4) {                // carrot: creases round it, a green collar
		float cr = n3(vec3(cy.xy * 2.4, v * 58.0) + sd);
		float cr2 = n3(vec3(cy.xy * 1.5, v * 23.0) + sd + 7.0);
		float crease = smoothstep(0.74, 0.86, cr) + smoothstep(0.78, 0.9, cr2) * 0.7;
		float lon = n3(vec3(cy.xy * 16.0, v * 2.0) + sd);
		col *= 0.86 + 0.16 * lon + 0.14 * n3(vec3(cy.xy * 1.5, v * 4.0) + sd);
		col = mix(col, col * vec3(0.66, 0.5, 0.42), clamp(crease, 0.0, 1.0) * 0.38);
		col = mix(col, vec3(0.42, 0.42, 0.16), smoothstep(0.9, 0.985, v) * 0.8);
		col = mix(col, vec3(0.5, 0.3, 0.14), smoothstep(0.04, 0.0, v) * 0.6);
		rough = 0.44 + 0.2 * crease;
		spec = 0.42;
		glow = vec3(0.9, 0.3, 0.02) * (0.02 + 0.05 * fres);
		hh = -crease * 0.0014 + lon * 0.0006;
	} else if (mode == 5) {                // a leaf: x -1..1 across, y stalk to tip (alpha: how blistered and pale-ribbed)
		float x = abs(UV.x);
		float side = UV.x < 0.0 ? 3.0 : 0.0;
		float rib = 1.0 - smoothstep(0.02 + 0.05 * al * (1.0 - v), 0.06 + 0.13 * al * (1.0 - v), x);
		float ph = v * 6.5 - x * 1.9 + 0.35 * n3(vec3(UV.x * 3.0, v * 4.0, sd)) + side * 0.13;
		float vn = (1.0 - smoothstep(0.03, 0.13, abs(fract(ph) - 0.5))) * (1.0 - 0.6 * x) * (1.0 - rib);
		float net = 1.0 - smoothstep(0.0, 0.1, abs(n3(vec3(UV.x * 13.0, v * 18.0, sd)) - 0.5));
		float bl = n3(vec3(UV.x * 7.0, v * 9.0, sd + 4.0));
		col *= 0.8 + 0.32 * bl + 0.1 * n3(vec3(UV * 60.0, sd));
		vec3 pale = vec3(0.93, 0.96, 0.75);
		col = mix(col, mix(col * 1.25 + 0.03, pale, al * 0.55), rib * (0.5 + 0.4 * al));
		col = mix(col, mix(col * 1.2 + 0.02, pale, 0.3 * al), vn * (0.3 + 0.2 * al) + net * 0.14);
		col = mix(col, mix(col, pale, 0.75), al * smoothstep(0.3, 0.0, v) * 0.8);
		rough = 0.42;
		spec = 0.35;
		back = col * vec3(0.55, 0.7, 0.2);
		hh = bl * 0.0045 * al - vn * 0.002 * al + rib * 0.0025 * al - net * 0.0006;
	} else if (mode == 6) {                // a slice of tomato (uv: its middle at 0, the skin at 1)
		float r = length(UV);
		float a = atan(UV.y, UV.x) + sd;
		float wb = 0.05 * (n3(vec3(UV * 4.0, sd)) - 0.5);
		float sec = fract(a / 6.28318 * 5.0);
		float da = abs(sec - 0.5) * 2.0;                                 // 1 on a wall, 0 in a pocket's middle
		float pocket = smoothstep(0.86, 0.72, da + (0.55 - r) * 0.5 + wb) * smoothstep(0.24, 0.34, r + wb) * (1.0 - smoothstep(0.74, 0.8, r + wb));
		float ray = n3(vec3(cos(a) * 14.0, sin(a) * 14.0, r * 3.0 + sd));
		vec3 flesh = mix(vec3(0.95, 0.4, 0.27), col, smoothstep(0.15, 0.95, r)) * (0.9 + 0.16 * ray);
		flesh = mix(flesh, vec3(0.98, 0.76, 0.6), smoothstep(0.24, 0.05, r) * 0.7);
		vec3 jelly = mix(vec3(0.86, 0.3, 0.08), vec3(0.74, 0.44, 0.1), n3(vec3(UV * 5.0, sd))) * (0.85 + 0.2 * ray);
		float ids = floor(a / 6.28318 * 35.0);
		float ring = 0.46 + 0.2 * h3(vec3(ids, 3.0, sd));
		vec2 sp = vec2((fract(a / 6.28318 * 35.0) - 0.5) * r * 0.18, r - ring);
		float seed = 1.0 - smoothstep(0.03, 0.04, length(sp * vec2(1.5, 0.85)));
		seed *= step(0.25, h3(vec3(ids, 7.0, sd)));
		jelly = mix(jelly, vec3(0.95, 0.84, 0.55), seed);
		col = mix(flesh, jelly, pocket);
		col = mix(col, vec3(0.78, 0.08, 0.05), smoothstep(0.955, 0.985, r));
		rough = mix(0.3, 0.1, pocket);
		spec = 0.55;
		glow = col * 0.04;
		hh = (1.0 - pocket) * 0.0016 + seed * pocket * 0.0012;
	} else if (mode == 7) {                // a cut carrot (uv as the tomato's)
		float r = length(UV);
		float a = atan(UV.y, UV.x);
		float star = 0.42 + 0.05 * sin(a * 7.0 + sd) + 0.06 * (n3(vec3(UV * 6.0, sd)) - 0.5);
		float core = smoothstep(star + 0.03, star - 0.03, r);
		float ray = n3(vec3(cos(a) * 17.0, sin(a) * 17.0, r * 2.0 + sd));
		col *= 0.88 + 0.2 * ray;
		col = mix(col, vec3(0.99, 0.74, 0.3) * (0.9 + 0.16 * ray), core);
		col = mix(col, vec3(0.85, 0.42, 0.08), line(r - star, 0.045) * 0.6);
		col = mix(col, vec3(0.82, 0.34, 0.05), smoothstep(0.93, 1.0, r) * 0.6);
		rough = 0.34;
		glow = col * 0.03;
		hh = ray * 0.0005 + core * 0.0007;
	} else if (mode == 8) {                // cut onion (u round, v across the ring's layers)
		float lay = n3(vec3(v * 9.0, 2.0, sd));
		float vein = pow(0.5 + 0.5 * sin(an * 34.0 + sd), 8.0);
		col *= 0.93 + 0.08 * lay;
		col = mix(col, vec3(0.72, 0.78, 0.5), line(fract(v * 3.0) - 0.5, 0.12) * 0.45);
		col = mix(col, vec3(0.86, 0.88, 0.74), vein * 0.3);
		rough = 0.2;
		spec = 0.55;
		glow = col * (0.05 + 0.08 * fres);
	} else if (mode == 9) {                // cheese (alpha 0: its rind)
		float m1 = n3(lp * 14.0 + sd);
		float pin = smoothstep(0.9, 0.94, n3(lp * 95.0 + sd)) * seen(95.0, w);
		col *= 0.94 + 0.09 * m1;
		col = mix(col, col * vec3(0.88, 0.78, 0.6), pin * 0.35);
		vec3 rind = col * (0.82 + 0.3 * n3(lp * vec3(40.0, 160.0, 40.0)));
		col = mix(rind, col, al);
		rough = mix(0.6, 0.34 + 0.12 * m1, al);
		spec = 0.4;
		glow = COLOR.rgb * vec3(0.06, 0.045, 0.01) * al * (0.5 + fres);
		hh = m1 * 0.0012 - pin * 0.0008;
	} else if (mode == 10) {               // bread: alpha 1 the crust, 0 the crumb
		float big = n3(lp * 17.0 + sd);
		float pore = n3(lp * 130.0 + sd);
		float bl = smoothstep(0.62, 0.8, n3(lp * 48.0 + sd)) * seen(48.0, w);
		vec3 crust = col * (0.92 + 0.12 * big) * (0.96 + 0.07 * pore * seen(130.0, w));
		crust = mix(crust, crust * vec3(1.08, 1.05, 0.98), bl * 0.35);
		float hole = smoothstep(0.58, 0.72, n3(lp * 70.0 + sd)) * seen(70.0, w) + smoothstep(0.6, 0.74, n3(lp * 160.0 + sd)) * 0.7 * seen(160.0, w);
		vec3 crumb = col * (0.92 + 0.12 * big) * mix(vec3(1.0), vec3(0.88, 0.8, 0.66), clamp(hole, 0.0, 1.0));
		crumb = mix(crumb, vec3(0.8, 0.56, 0.28), smoothstep(0.55, 0.8, n3(lp * 26.0 + sd)) * 0.3);
		col = mix(crumb, crust, al);
		rough = mix(0.95, 0.4 + 0.15 * big, al);
		spec = mix(0.1, 0.42, al);
		hh = mix(-hole * 0.0008, big * 0.002 + bl * 0.0008, al);
	} else if (mode == 11) {               // a patty of mince (uv: planar, rim at 1; alpha 1 grilled, 0.5 not, 0 burnt)
		vec3 q = lp + sd;
		vec3 wr = vec3(n3(q * 30.0), n3(q * 30.0 + 5.0), n3(q * 30.0 + 9.0)) * 0.022;
		float c1 = n3((q + wr) * 52.0);
		float c2 = n3((q + wr) * 125.0);
		float gap = smoothstep(0.42, 0.2, c1 * 0.65 + c2 * 0.35);
		col *= 0.72 + 0.38 * c1 + 0.22 * c2 * seen(125.0, w);
		col = mix(col, col * 0.5, gap * 0.6);
		float fat = smoothstep(0.7, 0.8, n3(q * 85.0 + 17.0)) * step(0.3, al);
		col = mix(col, col * 1.5 + vec3(0.1, 0.07, 0.05), fat * 0.35);
		float g = dot(UV, vec2(0.86, 0.5)) * 2.1 + 0.05 * (c1 - 0.5);
		float bar = (1.0 - smoothstep(0.12, 0.19, abs(fract(g + 0.5) - 0.5))) * smoothstep(0.75, 1.0, al) * smoothstep(0.4, 0.8, abs(ln.y)) * smoothstep(0.99, 0.9, length(UV));
		col = mix(col, vec3(0.09, 0.045, 0.03) * (0.6 + c2), bar * 0.88);
		if (al < 0.3) {
			col = mix(col, vec3(0.34, 0.32, 0.31), smoothstep(0.62, 0.85, c2) * 0.4);
			glow = vec3(0.9, 0.22, 0.03) * smoothstep(0.05, 0.0, abs(n3(q * 17.0) - 0.5)) * 0.12;
		}
		rough = mix(0.9, 0.42 + 0.3 * c2, step(0.3, al));
		spec = 0.4;
		hh = c1 * 0.0042 + c2 * 0.0013 * seen(125.0, w) - bar * 0.0035 - gap * 0.003;
	} else if (mode == 12) {               // the face of a T-bone (uv: across its width, -1..1; alpha 0 at the rim, 1 inside)
		vec2 p = UV + 0.05 * (vec2(n3(vec3(UV * 3.0, sd)), n3(vec3(UV * 3.0, sd + 9.0))) - 0.5);
		float fib = n3(vec3(dot(p, vec2(0.5, 0.86)) * 40.0, dot(p, vec2(0.86, -0.5)) * 6.0, sd));
		vec3 lean = col * (0.72 + 0.34 * fib + 0.2 * n3(vec3(p * 2.5, sd)));
		vec3 fat = vec3(0.96, 0.86, 0.74) * (0.9 + 0.12 * n3(vec3(p * 9.0, sd + 2.0)));
		vec2 q = p * 3.6 + 1.5 * vec2(n3(vec3(p * 2.4, sd + 1.0)), n3(vec3(p * 2.4, sd + 5.0)));
		float mb = 1.0 - smoothstep(0.0, 0.05, abs(n3(vec3(q, sd)) - 0.5));
		mb *= smoothstep(0.4, 0.62, n3(vec3(p * 3.2, sd + 8.0)));
		float mb2 = (1.0 - smoothstep(0.0, 0.07, abs(n3(vec3(q * 2.6, sd + 3.0)) - 0.5))) * smoothstep(0.5, 0.75, n3(vec3(p * 5.0, sd + 12.0)));
		col = mix(lean, fat, clamp(mb * 0.85 + mb2 * 0.5, 0.0, 1.0));
		float back_fat = smoothstep(0.0, -1.0, p.y) * 0.3 + 0.075;
		float rim = smoothstep(back_fat + 0.03, back_fat - 0.02, al + 0.05 * (fib - 0.5));
		// the T: a bar under the back fat, a leg down between the two muscles
		float bd = min(max(abs(p.x) - 0.4, abs(p.y + 0.56) - 0.1), max(abs(p.x + 0.06 * p.y) - 0.075 * (1.0 - 0.45 * smoothstep(-0.5, 0.5, p.y)), abs(p.y + 0.05) - 0.48));
		bd += 0.03 * (n3(vec3(p * 8.0, sd + 4.0)) - 0.5);
		col = mix(col, fat, max(rim, smoothstep(0.075, 0.03, bd) * 0.85));
		float bone = smoothstep(0.012, -0.008, bd);
		float marrow = smoothstep(-0.028, -0.05, bd);
		vec3 bc = mix(vec3(0.95, 0.9, 0.8), vec3(0.72, 0.36, 0.28) * (0.7 + 0.6 * n3(vec3(p * 60.0, sd))), marrow);
		col = mix(col, bc, bone);
		rough = mix(0.28 + 0.16 * fib, 0.5, max(rim, bone));
		spec = 0.5;
		glow = COLOR.rgb * 0.03;
		hh = fib * 0.0012 + mb * 0.0006 + bone * 0.0022;
	} else if (mode == 13) {               // a ham (u round it, v from the thick end; alpha: how much of the scored rind)
		float top = max(col.r, max(col.g, col.b));
		float raw = smoothstep(0.75, 0.85, top);
		float burnt = 1.0 - smoothstep(0.2, 0.35, top);
		float big = n3(vec3(cy.xy * 1.8, v * 4.0) + sd);
		float fib = mix(n3(lp * 26.0 + sd), n3(vec3(cy.xy * 22.0, v * 5.0) + sd), smoothstep(0.1, 0.25, v));
		vec2 g = vec2(u * 12.0 + v * 6.0, u * 12.0 - v * 6.0);
		vec2 f = abs(fract(g) - 0.5);
		float edge = min(0.5 - f.x, 0.5 - f.y);
		float cut = 1.0 - smoothstep(0.012, 0.06, edge);
		float soft = smoothstep(0.35, 0.06, edge);
		float rind = smoothstep(0.35, 0.6, al) * smoothstep(0.1, 0.17, v);
		col *= 0.86 + 0.2 * big + 0.07 * fib;
		vec3 glaze = mix(col * vec3(1.1, 0.95, 0.8), col * vec3(0.55, 0.42, 0.36), smoothstep(0.35, 0.8, n3(vec3(cy.xy * 3.0, v * 6.0) + sd + 3.0)) * 0.7);
		glaze = mix(glaze, vec3(0.86, 0.5, 0.17), (1.0 - soft) * 0.35);
		vec3 skin = mix(vec3(0.97, 0.83, 0.77), col, 0.45 + 0.4 * (1.0 - soft));
		col = mix(col, mix(glaze, skin, raw), rind * (1.0 - burnt));
		col = mix(col, mix(vec3(0.24, 0.1, 0.04), vec3(0.88, 0.5, 0.48), raw), cut * rind * 0.7);
		// a clove in every other diamond of a cooked one
		vec2 cid = floor(g);
		vec2 cq = fract(g) - 0.5;
		float ck = length(vec2(cq.x + cq.y, cq.x - cq.y));
		float clove = (1.0 - smoothstep(0.07, 0.1, ck)) * step(0.5, fract((cid.x + cid.y) * 0.5)) * rind * (1.0 - raw) * (1.0 - burnt);
		col = mix(col, vec3(0.12, 0.05, 0.03), clove);
		col = mix(col, vec3(0.32, 0.3, 0.29), burnt * smoothstep(0.55, 0.8, fib) * 0.45);
		glow = vec3(0.9, 0.2, 0.03) * burnt * smoothstep(0.045, 0.0, abs(n3(vec3(cy.xy * 3.0, v * 9.0) + sd) - 0.5)) * 0.12;
		rough = mix(mix(0.34, 0.22, rind * (1.0 - raw)), 0.92, burnt) + 0.15 * cut;
		spec = 0.5;
		hh = fib * 0.0006 - cut * rind * 0.005 + clove * 0.003 + (1.0 - soft) * rind * 0.0015;
	} else if (mode == 14) {               // clean bone
		float g = n3(lp * 60.0 + sd);
		col *= 0.88 + 0.16 * g;
		col = mix(col, col * vec3(0.8, 0.62, 0.44), smoothstep(0.55, 0.8, n3(lp * 22.0 + sd)) * 0.4);
		col *= 1.0 - 0.3 * smoothstep(0.76, 0.88, n3(lp * 300.0)) * seen(300.0, w);
		rough = 0.48;
		hh = g * 0.0008;
	} else if (mode == 15) {               // wax (v: foot to top; alpha: how thin, so how much light comes through)
		float cl = n3(lp * 24.0 + sd);
		col *= 0.95 + 0.06 * cl;
		col = mix(col, col * vec3(0.9, 0.82, 0.66), smoothstep(0.35, 0.0, v) * 0.45);
		rough = 0.36 + 0.2 * cl;
		spec = 0.45;
		glow = COLOR.rgb * vec3(0.12, 0.095, 0.05) * (0.25 + al + 1.2 * fres);
		hh = cl * 0.0016 + n3(lp * 150.0) * 0.0002;
	} else if (mode == 16) {               // pewter (v: out from the middle)
		float turn = n3(vec3(v * 150.0, 1.0, sd)) * 0.6 + n3(vec3(v * 420.0, 4.0, sd)) * 0.4;
		float mot = fb(lp * 16.0 + sd);
		float scr = 0.0;
		for (int i = 0; i < 3; i++) {      // knife marks
			float fi = float(i) + sd;
			vec2 d = vec2(cos(fi * 2.4), sin(fi * 2.4));
			float across = dot(lp.xz, vec2(-d.y, d.x)) + 0.02 * sin(dot(lp.xz, d) * 9.0 + fi);
			scr = max(scr, line(fract(across * 21.0 + fi * 0.37) - 0.5, 0.02 + w * 14.0) * smoothstep(0.62, 0.7, n3(vec3(lp.xz * 13.0, fi * 3.0))));
		}
		col *= (0.72 + 0.3 * mot) * (0.96 + 0.08 * turn);
		col = mix(col, col * vec3(0.72, 0.7, 0.66), smoothstep(0.5, 0.8, mot) * 0.5);
		col *= mix(1.0, room(rv, 0.32 + 0.3 * mot), 0.75);
		col += scr * 0.05;
		metal = 0.45;
		rough = 0.36 + 0.26 * mot;
		spec = 0.6;
		hh = mot * 0.0022 + turn * 0.00016;
	} else if (mode == 17) {               // forged iron (alpha 0: rubbed bright)
		float d1 = n3(lp * 62.0 + sd);
		float d2 = n3(lp * 150.0 + sd);
		float rust = smoothstep(0.55, 0.78, fb(lp * 20.0 + sd + 3.0));
		col *= 0.74 + 0.4 * d1 + 0.12 * d2;
		col = mix(col, col * 1.35 + 0.05, (1.0 - al) * smoothstep(0.35, 0.7, d1) * 0.7);
		col *= mix(1.0, room(rv, 0.45), 0.5);
		col = mix(col, vec3(0.42, 0.2, 0.09) * (0.6 + 0.7 * d2), rust * al * 0.55);
		metal = 0.35 * (1.0 - rust * al);
		rough = 0.46 + 0.2 * d1 + 0.25 * rust * al;
		spec = 0.55;
		hh = d1 * 0.0028 + d2 * 0.0006 * seen(150.0, w);
	} else if (mode == 18) {               // struck gold (uv into the printed sheet: its face's relief; alpha 0: the edge)
		float rel = texture(sheet, UV).r * al + (1.0 - al) * 0.6;
		float mot = n3(lp * 45.0 + sd);
		hh = rel * 0.0032 + mot * 0.0004;
		col *= mix(0.72, 1.12, smoothstep(0.15, 0.85, rel)) * (0.88 + 0.2 * mot);
		col = mix(col, vec3(0.42, 0.24, 0.07), smoothstep(0.35, 0.12, rel) * 0.45);
		col *= mix(1.0, room(rv, 0.35), 0.45);
		metal = 0.35;
		rough = 0.3 + 0.18 * mot;
		spec = 0.6;
	} else if (mode == 19) {               // bright steel or silver (u along it, v across, metres; alpha 0 brushed, 1 polished)
		float br = n3(vec3(u * 22.0, v * 1500.0, sd)) * seen(1500.0, fwidth(v)) + n3(vec3(u * 7.0, v * 420.0, sd + 2.0)) * seen(420.0, fwidth(v));
		br *= 0.5;
		float mot = n3(lp * 9.0 + sd);
		float rm = room(normalize(rv + vec3(0.0, (br - 0.4) * 0.35 * (1.0 - al), 0.0)), mix(0.3, 0.02, al) + 0.08 * mot);
		rm = mix(rm, max(rm, 0.86), 0.65 * (1.0 - al));   // (brushed, it never goes as dark as a mirror would)
		col *= rm * (0.97 + 0.08 * (br - 0.4)) * 0.98;
		col = mix(col, vec3(0.9, 0.95, 1.0), fres * 0.35);
		metal = 0.08 + 0.17 * al;
		rough = mix(0.34, 0.12, al) + 0.1 * mot;
		spec = 0.7;
		hh = br * 0.00006;
	} else if (mode == 20) {               // salt-glazed stoneware (v foot to top)
		float sp = smoothstep(0.76, 0.84, n3(lp * 105.0 + sd)) * seen(105.0, w);
		float cloud = n3(vec3(cy.xy * 5.0, v * 3.0) + sd);
		float ring = n3(vec3(lp.y * 95.0, 1.0, sd));
		col *= 0.86 + 0.2 * cloud + 0.05 * ring;
		col = mix(col, vec3(0.32, 0.2, 0.12), sp * 0.65);
		rough = 0.2 + 0.18 * cloud;
		spec = 0.55;
		hh = ring * 0.0008 + n3(lp * 210.0) * 0.00025;
	} else if (mode == 21) {               // moulded plastic (alpha: how glossy)
		float g = n3(lp * 420.0) * seen(420.0, w);
		col *= 0.96 + 0.05 * n3(lp * 12.0 + sd);
		rough = mix(0.5, 0.2, al) + 0.06 * g;
		spec = 0.5;
		glow = COLOR.rgb * (0.03 + 0.07 * fres);
		hh = g * 0.00012;
		if (al > 0.55 && al < 0.8 && ln.y < 0.5 && ln.y > -0.5) {   // a cap's ribs
			float band = smoothstep(0.08, 0.11, v) * (1.0 - smoothstep(0.38, 0.41, v)) * seen(110.0, w);
			band *= 1.0 - smoothstep(0.22, 0.46, abs(ln.y));   // (they run out before the shoulder: a short cap's were cut off there in one step)
			float rb = smoothstep(0.2, 0.4, abs(fract(u * 36.0) - 0.5));
			col *= 1.0 - 0.22 * rb * band;
			hh -= rb * band * 0.0026;
		}
	} else if (mode == 22) {               // print on paper (uv into the sheet; alpha 0: glossy)
		vec4 t = texture(sheet, UV);
		float fibre = n3(lp * 520.0) * seen(520.0, w);
		col *= t.rgb * (0.96 + 0.06 * fibre) * (0.97 + 0.05 * n3(lp * 15.0));
		rough = mix(0.3, 0.86, al);
		spec = 0.25;
		hh = fibre * 0.00008;
	} else if (mode == 23) {               // apple (v foot to stalk)
		float big = n3(vec3(cy.xy * 1.3, v * 1.7) + sd);
		float st = n3(vec3(cy.xy * 19.0, v * 2.6) + sd);
		float st2 = n3(vec3(cy.xy * 44.0, v * 3.5) + sd);
		float ripe = smoothstep(0.32, 0.62, big * 0.75 + st * 0.3 + st2 * 0.12);
		vec3 green = vec3(0.8, 0.72, 0.24) * (0.88 + 0.2 * st2);
		vec3 red = col * mix(0.8, 1.08, smoothstep(0.25, 0.75, st * 0.65 + st2 * 0.35));
		col = mix(green, red, ripe);
		float dimple = max(smoothstep(0.86, 0.97, v + 0.05 * (st - 0.5)), smoothstep(0.1, 0.02, v));
		col = mix(col, vec3(0.6, 0.5, 0.2) * (0.75 + 0.5 * st2), dimple * 0.85);
		float len = smoothstep(0.8, 0.9, n3(lp * 380.0 + sd)) * seen(380.0, w);
		col = mix(col, vec3(0.95, 0.82, 0.55), len * 0.5 * (1.0 - dimple));
		rough = 0.2 + 0.1 * st + 0.35 * dimple;
		spec = 0.55;
		glow = COLOR.rgb * (0.02 + 0.06 * fres);
		hh = st * 0.0003;
	} else if (mode == 24) {               // packed snow
		float big = fb(lp * 7.0 + sd);
		float cr = fb(lp * 30.0 + sd);
		float gr = n3(lp * 230.0) * seen(230.0, w);
		col = mix(vec3(0.8, 0.865, 0.955), vec3(0.965, 0.98, 1.0), smoothstep(0.22, 0.62, big * 0.45 + cr * 0.55)) * COLOR.rgb;
		col *= 0.97 + 0.05 * gr;
		vec3 cell = floor(lp * 260.0);
		float spark = step(0.985, h3(cell)) * pow(clamp(dot(normalize(vec3(h3(cell + 3.0), h3(cell + 7.0), h3(cell + 11.0)) * 2.0 - 1.0), rv), 0.0, 1.0), 12.0) * seen(200.0, w);
		glow = vec3(0.05, 0.07, 0.11) * (0.5 + 1.5 * fres) + vec3(0.9, 0.95, 1.0) * spark * 1.6;
		rough = 0.88;
		spec = 0.3;
		hh = big * 0.006 + cr * 0.0075 + gr * 0.0011;
	} else if (mode == 25) {               // rag soaked in pitch (u along the strip, v across it; alpha 0: burnt)
		float weave = (0.5 + 0.5 * sin(u * 900.0)) * (0.5 + 0.5 * sin(v * 60.0)) * seen(420.0, w);
		float tar = smoothstep(0.5, 0.72, fb(lp * 26.0 + sd));
		col *= 0.7 + 0.4 * n3(lp * 40.0) + 0.25 * weave;
		col = mix(col, vec3(0.055, 0.045, 0.04), tar * 0.6);
		col = mix(vec3(0.06, 0.055, 0.052) + 0.07 * n3(lp * 60.0 + sd), col, al);
		col *= 0.55 + 0.45 * smoothstep(0.0, 0.16, min(v, 1.0 - v));
		rough = mix(0.9, 0.28, tar * al);
		spec = 0.4;
		hh = weave * 0.001 * (1.0 - tar) + n3(lp * 60.0) * 0.002 - line(abs(v - 0.5) - 0.5, 0.12) * 0.002;
	} else if (mode == 26) {               // cork
		float g = n3(lp * 95.0 + sd);
		float pit = smoothstep(0.7, 0.8, n3(lp * vec3(150.0, 60.0, 150.0) + sd));
		col *= 0.82 + 0.3 * g;
		col = mix(col, vec3(0.36, 0.22, 0.12), pit * 0.75);
		rough = 0.92;
		spec = 0.15;
		hh = g * 0.0006 - pit * 0.0014;
	} else if (mode == 27) {               // hewn stone
		float big = fb(lp * 3.0 + sd);
		float mid = fb(lp * 13.0 + sd);
		float gr = n3(lp * 95.0) * seen(95.0, w);
		float pit = smoothstep(0.68, 0.86, n3(lp * 26.0 + 5.0));
		float vein = line(n3(lp * 4.0 + 1.6 * vec3(n3(lp * 5.0), n3(lp * 5.0 + 4.0), 0.0) + 8.0) - 0.5, 0.022) * smoothstep(0.4, 0.6, n3(lp * 3.0 + 2.0));
		col *= 0.66 + 0.42 * mid + 0.26 * big + 0.14 * (gr - 0.5);
		col = mix(col, vec3(0.78, 0.76, 0.72), smoothstep(0.84, 0.9, n3(lp * 130.0 + 7.0)) * 0.5 * seen(130.0, w));
		col = mix(col, vec3(0.2, 0.19, 0.18), smoothstep(0.84, 0.92, n3(lp * 210.0 + 19.0)) * 0.4 * seen(210.0, w));
		col = mix(col, vec3(0.7, 0.67, 0.6), vein * 0.45);
		col *= 1.0 - 0.18 * pit;
		float lich = smoothstep(0.6, 0.66, fb(lp * 9.0 + 31.0)) * smoothstep(0.1, 0.7, ln.y);
		col = mix(col, vec3(0.56, 0.58, 0.4) * (0.8 + 0.4 * gr), lich * 0.55);
		col = mix(col, vec3(0.33, 0.26, 0.18), smoothstep(0.24, 0.0, v + 0.1 * (mid - 0.5)) * 0.55);
		rough = 0.92;
		spec = 0.18;
		hh = big * 0.016 + mid * 0.013 + gr * 0.0012 - pit * 0.0045;
	} else if (mode == 28) {               // kitchen paper (u, v metres round and up it; alpha 0: the roll's end, v out from its middle)
		vec2 q = vec2(u + v, u - v) * 32.0;
		vec2 f = abs(fract(q) - 0.5);
		float quilt = smoothstep(0.02, 0.2, min(0.5 - f.x, 0.5 - f.y)) * seen(32.0, w);
		float dot1 = (1.0 - smoothstep(0.05, 0.1, length(fract(q) - 0.5))) * seen(60.0, w) * 0.5;
		float perf = line(fract(v / 0.125 + 0.5) - 0.5, 0.022 + w * 9.0) * seen(60.0, w);   // (never thinner than a pixel: it broke into dots)
		float lay = n3(vec3(v * 900.0, 2.0, 1.0)) * 0.6 + n3(vec3(v * 260.0, lp.xz * 9.0)) * 0.4;
		vec3 wall = col * (0.95 + 0.04 * quilt) * (1.0 - perf * 0.2) - dot1 * vec3(0.12, 0.06, 0.02);
		vec3 ends = col * (0.72 + 0.32 * lay);
		col = mix(ends, wall, al);
		rough = 0.95;
		spec = 0.1;
		hh = mix(lay * 0.0008, quilt * 0.0011 - perf * 0.0005 * seen(180.0, w), al);
	} else if (mode == 29) {               // macaron (alpha 1 the smooth shell, 0.5 its frilled foot, 0 the filling)
		float g = n3(lp * 260.0 + sd) * seen(260.0, w);
		float fr = n3(lp * 130.0 + sd);
		float ft = 1.0 - smoothstep(0.1, 0.35, abs(al - 0.5));
		col *= 0.93 + 0.08 * n3(lp * 40.0 + sd) + 0.05 * g;
		col = mix(col, col * (0.72 + 0.5 * fr), ft);
		rough = mix(0.5, 0.95, ft);
		spec = mix(0.35, 0.1, ft);
		glow = COLOR.rgb * 0.03;
		hh = g * 0.0001 + ft * fr * 0.004;
	} else if (mode == 30) {               // cut beef (uv: across the face; alpha 1 lean, 0 fat; a dark colour is seared)
		vec3 q = vec3(UV * 3.0, sd);
		float fib = n3(vec3(UV.x * 5.0, UV.y * 26.0, sd));
		float edge = al + 0.4 * (n3(vec3(UV * 5.0, sd + 3.0)) - 0.5);
		float dark = 1.0 - smoothstep(0.42, 0.6, col.r);
		vec3 fat = mix(vec3(0.97, 0.87, 0.75), vec3(0.84, 0.62, 0.36), dark) * (0.9 + 0.14 * n3(q * 2.0));
		float mb = (1.0 - smoothstep(0.0, 0.06, abs(n3(q * vec3(0.9, 1.9, 1.0) + 1.3 * n3(q)) - 0.5))) * smoothstep(0.35, 0.6, n3(q * 0.9 + 6.0));
		vec3 lean = col * (0.72 + 0.4 * fib);
		lean = mix(lean, fat, mb * mix(0.85, 0.35, dark));
		col = mix(fat, lean, smoothstep(0.42, 0.52, edge));
		rough = mix(0.26, 0.5, dark) + 0.12 * fib;
		spec = 0.5;
		glow = col * 0.025;
		hh = fib * 0.0009;
	} else if (mode == 31) {               // turned, waxed wood (its grain runs up y)
		float gr = n3(vec3(lp.x * 26.0, lp.y * 3.0, lp.z * 26.0) + sd);
		float year = 0.5 + 0.5 * sin((gr * 1.0 + n3(vec3(lp.xz * 9.0, lp.y * 1.5) + sd) * 7.0) * 6.28318);
		float por = smoothstep(0.7, 0.85, n3(vec3(lp.x * 330.0, lp.y * 24.0, lp.z * 330.0))) * seen(330.0, w);
		col *= 0.78 + 0.18 * year + 0.2 * gr;
		col *= 1.0 - 0.3 * por;
		rough = 0.5 + 0.2 * por;
		spec = 0.35;
		hh = year * 0.0002 - por * 0.0004;
	} else if (mode == 33) {               // peppercorns heaped behind glass
		vec3 q = lp * 62.0;
		vec3 ip = floor(q);
		float best = 9.0;
		vec3 id = vec3(0.0);
		for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
			vec3 g = ip + vec3(float(x), float(y), float(z));
			vec3 o = g + 0.25 + 0.5 * vec3(h3(g), h3(g + 7.0), h3(g + 13.0));
			float d = length(q - o);
			if (d < best) { best = d; id = g; }
		}
		float ball = sqrt(clamp(1.0 - best * best * 1.7, 0.0, 1.0));
		col = mix(vec3(0.14, 0.1, 0.08), vec3(0.4, 0.3, 0.22), h3(id + 3.0) * h3(id + 5.0));
		col *= (0.25 + 0.9 * ball) * (0.8 + 0.4 * n3(lp * 330.0));
		rough = 0.55;
		hh = ball * 0.006 * seen(62.0, w);
	} else if (mode == 32) {               // stoved enamel on steel (alpha 0: matt, in a cooker's inside)
		float peel = n3(lp * 55.0);
		col *= 0.97 + 0.05 * n3(lp * 5.0);
		col *= mix(1.0, room(rv, 0.12), 0.3 * al);
		col += vec3(0.9, 0.95, 1.0) * fres * 0.12 * al;
		rough = mix(0.6, 0.16, al);
		spec = 0.55;
		hh = peel * 0.00025 * seen(55.0, w);
	}
	if (mode == 34) {                      // wood whose grain runs along x
		float gr = n3(vec3(lp.y * 26.0, lp.x * 3.0, lp.z * 26.0) + sd);
		float year = 0.5 + 0.5 * sin((gr + n3(vec3(lp.yz * 9.0, lp.x * 1.5) + sd) * 7.0) * 6.28318);
		float por = smoothstep(0.7, 0.85, n3(vec3(lp.y * 330.0, lp.x * 24.0, lp.z * 330.0))) * seen(330.0, w);
		col *= (0.78 + 0.18 * year + 0.2 * gr) * (1.0 - 0.3 * por);
		rough = 0.5 + 0.2 * por;
		spec = 0.35;
		hh = year * 0.0002 - por * 0.0004;
	} else if (mode == 35) {               // painted steel, used: scuffed through here and there (alpha: how glossy)
		float peel = n3(lp * 70.0 + sd);
		float wear = n3(lp * 38.0 + sd * 3.0) * 0.62 + n3(lp * 131.0 + sd) * 0.38 - 0.1 * (1.0 - smoothstep(0.45, 0.6, n3(lp * 5.0 + sd)));
		float bare = smoothstep(0.745, 0.765, wear);
		float lip = smoothstep(0.71, 0.745, wear) - bare;
		col *= 0.93 + 0.1 * n3(lp * 9.0 + sd);
		col *= mix(1.0, room(rv, 0.2), 0.28 * al);
		col = mix(col, vec3(0.5, 0.51, 0.53) * (0.7 + 0.5 * peel), bare * 0.85);
		col = mix(col, col * 0.7, lip * 0.6);
		rough = mix(mix(0.6, 0.22, al), 0.45, bare) + 0.08 * peel;
		spec = 0.5;
		metal = 0.3 * bare;
		hh = peel * 0.0002 - bare * 0.0006;
	} else if (mode == 36) {               // bristles (u, v metres along and across; alpha 1: loaded with paint)
		float hr = n3(vec3(v * 900.0, u * 9.0, sd)) * seen(900.0, fwidth(v)) + (1.0 - seen(900.0, fwidth(v))) * 0.5;
		float cl = n3(vec3(v * 160.0, u * 7.0, sd + 4.0));
		col *= mix(0.55 + 0.9 * hr, 0.86 + 0.22 * hr, al) * (0.82 + 0.3 * cl);
		rough = mix(0.75, 0.26, al);
		spec = 0.45;
		hh = (hr * 0.0009 + cl * 0.0016) * mix(1.0, 0.7, al);
	} else if (mode == 37) {               // iron out of the fire (alpha: how hot)
		float sc = n3(lp * 60.0 + sd);
		float crust = smoothstep(0.55, 0.75, n3(lp * 42.0 + sd + 5.0)) * (1.0 - 0.7 * al);
		vec3 heat = mix(vec3(0.5, 0.06, 0.02), vec3(1.0, 0.62, 0.2), smoothstep(0.3, 1.0, al + 0.12 * (sc - 0.5)));
		col = mix(vec3(0.2, 0.1, 0.08), heat, 0.75 - 0.5 * crust);
		glow = heat * (0.5 + 0.38 * al) * (1.0 - 0.75 * crust);
		rough = 0.8;
		hh = sc * 0.0008;
	} else if (mode == 38) {               // hide (alpha as it comes)
		float gr = n3(lp * 210.0 + sd) * seen(210.0, w);
		float big = fb(lp * 13.0 + sd);
		float cr = (1.0 - smoothstep(0.0, 0.08, abs(n3(lp * 55.0 + sd) - 0.5))) * seen(55.0, w);
		col *= 0.72 + 0.45 * big + 0.12 * gr;
		col = mix(col, col * 0.66, cr * 0.45);
		rough = 0.62 + 0.15 * gr;
		spec = 0.32;
		hh = gr * 0.0004 - cr * 0.0007 + big * 0.0012;
	} else if (mode == 39) {               // bark (u once round, v foot to top)
		float wob = n3(vec3(cy.xy * 3.0, lp.y * 6.0) + sd);
		float rd = abs(n3(vec3(cy.xy * 11.0, lp.y * 5.5 + wob) + sd) - 0.5) * 2.0;
		float fur = 1.0 - smoothstep(0.08, 0.34, rd);
		float pl = n3(vec3(cy.xy * 16.0, lp.y * 34.0) + sd);
		col *= 0.62 + 0.5 * pl + 0.25 * n3(lp * 9.0 + sd);
		col = mix(col, vec3(0.1, 0.07, 0.05), fur * 0.75);
		col = mix(col, vec3(0.42, 0.47, 0.3), smoothstep(0.62, 0.72, fb(lp * 7.0 + sd + 20.0)) * 0.45);
		rough = 0.95;
		spec = 0.12;
		hh = pl * 0.004 - fur * 0.008;
	} else if (mode == 40) {               // a sawn end (uv: its middle at 0, its bark at 1)
		float r = length(UV) + 0.035 * (n3(vec3(UV * 2.4, sd)) - 0.5);
		float a = atan(UV.y, UV.x);
		float yr = 0.5 + 0.5 * sin(r * 88.0 + 5.0 * n3(vec3(UV * 1.5, sd)));
		float chk = (1.0 - smoothstep(0.004, 0.02, abs(fract(a * 0.9549 + n3(vec3(r * 3.0, sd, 1.0)) * 0.12) - 0.5) * r)) * smoothstep(0.2, 0.4, r) * step(0.45, h3(vec3(floor(a * 0.9549), sd, 2.0)));
		float saw = n3(vec3(lp.x * 170.0 + lp.z * 60.0, lp.z * 8.0, sd)) * seen(170.0, w);
		col *= 0.76 + 0.24 * yr * seen(60.0, w) + 0.12 * n3(vec3(UV * 6.0, sd)) + 0.07 * saw;
		col = mix(col, col * vec3(0.7, 0.58, 0.46), smoothstep(0.45, 0.1, r) * 0.6);
		col = mix(col, vec3(0.16, 0.1, 0.06), chk * 0.8);
		col = mix(col, vec3(0.3, 0.2, 0.13), smoothstep(0.95, 0.985, r));
		rough = 0.9;
		spec = 0.15;
		hh = yr * 0.0005 + saw * 0.0006 - chk * 0.003;
	} else if (mode == 41) {               // woven cloth (u, v metres across and along; alpha 0 fine wool, 1 sacking)
		float f = mix(520.0, 230.0, al);
		float k = seen(f / 6.28318, w) ;
		float over = sin(u * f) * sin(v * f);
		float slub = n3(vec3(u * 14.0, v * 170.0, sd)) * 0.5 + n3(vec3(u * 170.0, v * 14.0, sd + 5.0)) * 0.5;
		float worn = fb(lp * 5.0 + sd);
		col *= 0.8 + 0.22 * slub + 0.2 * worn + (0.07 + 0.12 * al) * over * k;
		rough = 0.95;
		spec = 0.12;
		hh = over * 0.0005 * k * (0.5 + al) + worn * 0.002;
	} else if (mode == 42) {               // straw (u, v metres along and across the stalks)
		float st = n3(vec3(v * 190.0, u * 5.0, sd)) * seen(190.0, w) + 0.5 * (1.0 - seen(190.0, w));
		float tu = n3(vec3(v * 46.0, u * 6.0 + v * 9.0, sd + 7.0));
		col *= 0.5 + 0.62 * st + 0.42 * tu;
		col = mix(col, col * vec3(0.86, 0.98, 0.7), smoothstep(0.6, 0.8, n3(vec3(v * 80.0, u * 4.0, sd + 2.0))) * 0.4);
		rough = 0.85;
		spec = 0.25;
		hh = st * 0.0016 + tu * 0.004;
	} else if (mode == 43) {               // laid rope (u once round, v metres along; alpha: its thickness, m x 10)
		float t = fract(u * 3.0 + v / max(al * 0.42, 0.02));
		float ply = sin(t * 3.14159);
		float fib = n3(vec3(t * 9.0 + u * 20.0, v * 60.0, sd)) * seen(120.0, w);
		col *= 0.42 + 0.62 * sqrt(max(ply, 0.0)) + 0.16 * fib;
		rough = 0.9;
		spec = 0.15;
		hh = ply * al * 0.018 + fib * 0.0004;
	} else if (mode == 44) {               // unglazed clay (alpha 1: slip painted on it)
		float ring = n3(vec3(lp.y * 70.0, 1.0, sd)) * 0.6 + n3(vec3(lp.y * 210.0, 4.0, sd)) * 0.4 * seen(210.0, w);
		float grit = n3(lp * 260.0 + sd) * seen(260.0, w);
		float soot = fb(lp * 4.0 + sd);
		float chip = smoothstep(0.79, 0.84, n3(lp * 26.0 + sd)) * al;
		col = mix(col, vec3(0.68, 0.38, 0.23), chip);
		col *= 0.74 + 0.2 * ring + 0.1 * grit + 0.28 * soot;
		rough = 0.82;
		spec = 0.22;
		hh = ring * 0.0007 + grit * 0.0002 - chip * 0.0004;
	} else if (mode == 45) {               // wood whose grain runs along z
		float gr = n3(vec3(lp.y * 26.0, lp.z * 3.0, lp.x * 26.0) + sd);
		float year = 0.5 + 0.5 * sin((gr + n3(vec3(lp.yx * 9.0, lp.z * 1.5) + sd) * 7.0) * 6.28318);
		float por = smoothstep(0.7, 0.85, n3(vec3(lp.y * 330.0, lp.z * 24.0, lp.x * 330.0))) * seen(330.0, w);
		col *= (0.78 + 0.18 * year + 0.2 * gr) * (1.0 - 0.3 * por);
		rough = 0.5 + 0.2 * por;
		spec = 0.35;
		hh = year * 0.0002 - por * 0.0004;
	} else if (mode == 65) {               // damask: heavy cloth, its pattern in the weave itself (u, v metres; alpha: how strongly it shows)
		// ogees in a half drop, a seed head with two leaves in each
		vec2 q = vec2(u / 0.17, v / 0.26);
		q.y += 0.5 * mod(floor(q.x), 2.0);
		vec2 p = vec2(abs(fract(q.x) - 0.5) * 0.17, (fract(q.y) - 0.5) * 0.26);
		float aw = fwidth(u) + fwidth(v) + 1e-5;
		float net = abs(p.x - 0.0425 - 0.0425 * cos(p.y * 24.166)) - 0.0034;
		net = min(net, abs(0.1275 - p.x + 0.0425 * cos(p.y * 24.166)) - 0.0034);   // (its neighbors' share of it, so it runs on)
		float yy = p.y + 0.004;
		float bud = p.x - 0.021 * (1.0 - pow(abs(yy - 0.012) / 0.044, 1.6)) * step(abs(yy - 0.012), 0.044);
		bud = max(bud, 0.0035 - abs(p.x - 0.011 * (1.0 - pow(abs(yy - 0.012) / 0.03, 2.0))) * step(abs(yy - 0.012), 0.03) - step(0.03, abs(yy - 0.012)));
		vec2 lq = p - vec2(0.004, -0.044);
		float lt = clamp(dot(lq, vec2(0.62, 0.785)) / 0.062, 0.0, 1.0);
		float lside = dot(lq, vec2(0.785, -0.62)) - 0.013 * sin(lt * 3.14159);
		float lf = abs(lside) - 0.0085 * sin(pow(lt, 0.7) * 3.14159);
		if (lt <= 0.0 || lt >= 1.0) lf = 0.02;
		float dd = min(net, min(bud, lf));
		float fig = (1.0 - smoothstep(-aw * 0.6, aw * 0.6, dd)) * al;
		float k = seen(150.0, w);
		float tw = sin((u + v) * 900.0 + 1.2 * sin(v * 900.0)) * k;                       // twill in the ground, satin in the figure
		float slub = n3(vec3(u * 16.0, v * 210.0, sd)) * 0.5 + n3(vec3(u * 210.0, v * 16.0, sd + 5.0)) * 0.5;
		float worn = fb(vec3(u * 3.0, v * 2.2, sd + 2.0));
		col *= 0.8 + 0.16 * slub + 0.24 * worn;
		col *= mix(1.0 + 0.07 * tw, 1.0, fig) * mix(1.0 - 0.1 * al, 1.0, fig);
		col = mix(col, col * 1.2 + vec3(0.022), fig);
		col = mix(col, vec3(dot(col, vec3(0.33))) * 0.72 + col * 0.3, smoothstep(0.62, 0.85, fb(vec3(u * 9.0, v * 7.0, sd + 8.0))) * 0.22);   // (dust and age)
		glow = col * fres * mix(0.1, 0.2, fig);
		rough = mix(0.95, 0.56, fig);
		spec = mix(0.12, 0.32, fig);
		hh = (1.0 - smoothstep(-0.002 - aw, 0.002 + aw, dd)) * al * 0.0006 * seen(200.0, w) + tw * 0.00022 * (1.0 - fig) + slub * 0.0004 * k;
	} else if (mode == 66) {               // galloon: gold lace woven in a strip (u metres along, v -1..1 across)
		float aw = fwidth(v) + 1e-5;
		float a = abs(fract(u / 0.046) - 0.5) * 2.0;
		float vv = abs(v);
		float loz = a + vv / 0.72;
		float d1 = abs(loz - 0.86) - 0.13;
		float d2 = loz - 0.42;
		float d3 = length(vec2(1.0 - a, vv - 0.66) * vec2(1.0, 0.9)) - 0.15;
		float rim = abs(vv - 0.9) - 0.055;
		float awp = aw + fwidth(u) / 0.023;
		float fig = 1.0 - smoothstep(-awp * 0.6, awp * 0.6, min(min(d1, d2), min(d3, rim)));
		float k = seen(170.0, w);
		float th = sin(u * 1500.0 + (fig > 0.5 ? 1.0 : -1.0) * v * 14.0) * k;
		vec3 gold = col * (0.94 + 0.16 * th + 0.14 * n3(lp * 60.0 + sd)) * mix(1.0, room(rv, 0.4), 0.45) + 0.05;
		vec3 ground = col * vec3(0.5, 0.4, 0.3) * (0.9 + 0.2 * th);
		col = mix(ground, gold, fig);
		rough = mix(0.8, 0.36, fig);
		spec = 0.5;
		metal = 0.3 * fig;
		hh = fig * 0.0012 + th * 0.00025;
	} else if (mode == 67) {               // embroidery in satin stitch (u along the thread, v across the threads, metres; alpha: how much metal thread)
		float f = v / 0.0032;
		float id = floor(f);
		float k = seen(312.0, fwidth(v));
		float rib = sqrt(max(sin(fract(f) * 3.14159), 0.0));
		float r0 = h3(vec3(id, 2.0, sd));
		float s = u / 0.034 + r0;
		float ends = (1.0 - smoothstep(0.0, 0.05, abs(fract(s) - 0.5) * 2.0)) * k;
		float tone = mix(0.5, h3(vec3(id, floor(s), sd + 3.0)), k);
		float lit = n3(vec3(u * 14.0, v * 60.0, sd));
		col *= 0.84 + 0.12 * mix(0.6, rib, k) + 0.16 * tone + 0.12 * lit;
		col = mix(col, col * 0.6, ends * 0.55);
		col *= mix(1.0, room(rv, 0.45), 0.4 * al);
		glow = col * fres * 0.12;
		rough = mix(0.55, 0.34, al) + 0.12 * tone;
		spec = 0.5;
		metal = 0.25 * al;
		hh = (rib * 0.0009 - ends * 0.0006) * k + lit * 0.0004;
	} else if (mode == 68) {               // twisted gold or silk cord, and fringe (u once round, v metres along; alpha: its thickness, m x 10)
		float t = fract(u * 2.0 + v / max(al * 0.36, 0.004));
		float ply = sqrt(max(sin(t * 3.14159), 0.0));
		float k = seen(2.2 / max(al * 0.36, 0.004), w);
		float fib = n3(vec3(t * 7.0, v * 90.0 + t * 4.0, sd)) * seen(200.0, w);
		col *= mix(0.86, 0.42 + 0.68 * ply, k) + 0.16 * fib;
		col = col * mix(1.0, room(rv, 0.4), 0.45) + 0.03;
		rough = 0.42 + 0.2 * (1.0 - ply) * k;
		spec = 0.5;
		metal = 0.25;
		hh = ply * al * 0.014 * k + fib * 0.0002;
	} else if (mode == 69) {               // a shield's boards, painted or oiled, and hacked at (u across, v up, metres; alpha 1 painted, 0.5 bare; under 0.3 a rubbed edge)
		float gr = n3(vec3(u * 130.0, v * 5.0, sd));
		float year = 0.5 + 0.5 * sin((gr * 0.9 + n3(vec3(u * 22.0, v * 1.6, sd + 1.0)) * 6.0) * 6.28318);
		vec3 wood = vec3(0.56, 0.38, 0.22) * (0.66 + 0.26 * year + 0.26 * gr);
		float painted = smoothstep(0.7, 0.9, al);
		float edge = 1.0 - smoothstep(0.1, 0.42, al);
		wood = mix(col * (0.66 + 0.28 * year + 0.26 * gr), wood, painted);
		// flaked first along the grain, and most near an edge
		float fl = n3(vec3(u * 60.0, v * 13.0, sd + 4.0)) * 0.6 + n3(vec3(u * 170.0, v * 60.0, sd)) * 0.4;
		float chip = smoothstep(0.7, 0.73, fl + 0.12 * (n3(vec3(u * 5.0, v * 4.0, sd + 9.0)) - 0.5)) * painted;
		float lip = smoothstep(0.665, 0.7, fl) * painted - chip;
		// cuts: long thin gashes, each its own way
		float cut = 0.0;
		for (int i = 0; i < 5; i++) {
			float fi = float(i) * 7.3 + 1.7;
			vec2 c0 = (vec2(h3(vec3(fi, 1.0, 3.0)), h3(vec3(fi, 5.0, 2.0))) - 0.5) * vec2(0.6, 0.7);
			float an2 = 0.5 + 2.2 * h3(vec3(fi, 9.0, 4.0));
			vec2 dr = vec2(cos(an2), sin(an2));
			vec2 q = vec2(u, v) - c0;
			float cl = 0.05 + 0.07 * h3(vec3(fi, 2.0, 8.0));
			float al2 = clamp(abs(dot(q, dr)) / cl, 0.0, 1.0);
			float wd = 0.0034 * (1.0 - al2 * al2);
			cut = max(cut, (1.0 - smoothstep(wd * 0.5, wd + w * 0.6, abs(dot(q, vec2(-dr.y, dr.x))))) * step(al2, 0.99));
		}
		col *= 0.86 + 0.16 * gr + 0.12 * n3(lp * 7.0 + sd);
		vec3 paint = mix(col, col * 0.72, lip);
		col = mix(wood, paint, painted * (1.0 - chip));
		col = mix(col, vec3(0.74, 0.56, 0.36), cut * 0.75);
		col = mix(col, vec3(0.2, 0.12, 0.07), edge * 0.7);
		rough = mix(0.66, 0.44, painted * (1.0 - chip)) + 0.1 * gr;
		spec = 0.4;
		hh = year * 0.0004 * (1.0 - painted) + gr * 0.0005 - chip * 0.0009 - cut * 0.003;
	} else if (mode == 85) {               // dressed stone
		vec3 n = normalize(ln);
		float dirt = UV.x;
		float big = n3(lp * 7.0 + sd);
		float mid = n3(lp * 31.0 + sd);
		float gr = n3(lp * 240.0) * seen(240.0, w) + 0.5 * (1.0 - seen(240.0, w));
		float h0 = sw_dress(lp, n, sd);
		float e = max(0.0008, w * 0.8);
		float calm = 1.0 - smoothstep(0.002, 0.007, w);
		vec3 slope = calm > 0.0 ? (vec3(sw_dress(lp + vec3(e, 0.0, 0.0), n, sd), sw_dress(lp + vec3(0.0, e, 0.0), n, sd), sw_dress(lp + vec3(0.0, 0.0, e), n, sd)) - h0) / e : vec3(0.0);
		col *= 0.76 + 0.2 * big + 0.16 * mid + 0.2 * gr;
		col *= 0.9 + 0.16 * smoothstep(0.0008, 0.0034, h0);
		col = mix(col, col * vec3(1.1, 1.0, 0.86), smoothstep(0.5, 0.8, n3(lp * 5.0 + sd + 20.0)) * 0.5);
		col = mix(col, vec3(0.86, 0.85, 0.82), smoothstep(0.8, 0.88, n3(lp * 430.0 + 7.0)) * 0.4 * seen(430.0, w));
		col = mix(col, vec3(0.17, 0.165, 0.16), smoothstep(0.8, 0.88, n3(lp * 480.0 + 19.0)) * 0.4 * seen(480.0, w));
		float rub = smoothstep(0.35, 0.8, (1.0 - al) + 0.5 * (n3(lp * 60.0 + sd) - 0.5));
		col = mix(col, col * 1.2 + 0.05, rub * 0.75);
		float grime = clamp(dirt * (0.55 + 0.75 * n3(lp * 26.0 + 3.0)), 0.0, 1.0);
		col = mix(col, col * vec3(0.36, 0.33, 0.28), grime);
		col = mix(col, vec3(0.25, 0.3, 0.13) * (0.7 + 0.6 * gr), smoothstep(0.52, 0.7, n3(lp * 11.0 + 40.0)) * smoothstep(0.35, 0.9, dirt) * 0.7);
		N = sw_tilt(n, slope * calm * mix(0.55, 1.0, al), VIEW_MATRIX, MODEL_NORMAL_MATRIX);
		NORMAL = N;
		rough = 0.9 - 0.12 * rub;
		spec = 0.22;
	} else if (mode == 86) {               // tread plate (its lugs on what faces up in its own space)
		vec3 n = normalize(ln);
		float dirt = UV.x;
		float on = smoothstep(0.9, 0.98, abs(n.y)) * step(0.5, al);
		float see = seen(36.0, w);
		float h0 = sw_lug(lp.xz);
		float e = max(0.0005, w * 0.7);
		vec3 slope = vec3(sw_lug(lp.xz + vec2(e, 0.0)) - h0, 0.0, sw_lug(lp.xz + vec2(0.0, e)) - h0) * 0.0019 / e;
		float lug = mix(0.24, h0, see) * on;
		float mot = fb(lp * 9.0 + sd);
		float fine = n3(vec3(lp.x * 60.0, lp.y * 60.0, lp.z * 900.0)) * seen(900.0, w) + 0.5 * (1.0 - seen(900.0, w));
		N = sw_tilt(n, slope * on * see + vec3(n3(lp * 45.0 + sd) - 0.5, 0.0, n3(lp * 45.0 + sd + 9.0) - 0.5) * 0.05, VIEW_MATRIX, MODEL_NORMAL_MATRIX);
		NORMAL = N;
		rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, N), 0.0)).xyz);
		col *= 0.7 + 0.24 * mot + 0.1 * fine;
		col *= mix(1.0, room(rv, 0.34), 0.7);
		col = mix(col, vec3(0.86, 0.87, 0.89) * mix(1.0, room(rv, 0.15), 0.6), smoothstep(0.55, 0.95, h0) * on * see * 0.7);
		col = mix(col, vec3(0.7, 0.71, 0.73), (1.0 - al) * 0.4);
		col *= 1.0 - 0.42 * on * see * smoothstep(0.0, 0.12, h0) * (1.0 - smoothstep(0.12, 0.4, h0));
		col = mix(col, col * vec3(0.42, 0.38, 0.33), clamp((dirt + 0.35 * (mot - 0.4) * on) * (1.0 - lug), 0.0, 1.0));
		metal = 0.35;
		rough = 0.42 + 0.2 * mot - 0.14 * lug;
		spec = 0.6;
	} else if (mode == 87) {               // baked paint on cast metal: knocked through to the primer and the metal along its arrises
		float dirt = UV.x;
		float nk = n3(lp * 95.0 + sd) * 0.5 + n3(lp * 230.0 + sd) * 0.3 + n3(lp * 31.0 + sd) * 0.2;
		float gone = (1.0 - al) * 0.42 + nk - 0.94;
		float bare = smoothstep(0.0, 0.025, gone);
		float prim = smoothstep(-0.045, -0.02, gone) - bare;
		float peel = n3(lp * 380.0) * seen(380.0, w);
		col *= 0.93 + 0.1 * n3(lp * 14.0 + sd);
		col *= mix(1.0, room(rv, 0.25), 0.22);
		col = mix(col, col * 1.12 + 0.03, (1.0 - al) * 0.5);
		col = mix(col, vec3(0.42, 0.4, 0.37), prim * 0.85);
		col = mix(col, vec3(0.62, 0.63, 0.65) * (0.72 + 0.4 * n3(lp * 160.0)) * mix(1.0, room(rv, 0.3), 0.5), bare);
		float grime = clamp(dirt * (0.5 + 0.8 * n3(lp * 60.0 + 3.0)), 0.0, 1.0);
		col = mix(col, col * vec3(0.4, 0.36, 0.31), grime * 0.85);
		col *= 1.0 - 0.1 * smoothstep(0.55, 0.8, fb(lp * 24.0 + sd + 9.0));
		metal = 0.4 * bare;
		rough = mix(0.36, 0.42, bare) + 0.4 * grime;
		spec = 0.5;
		hh = peel * 0.00007 - bare * 0.00025;
	} else if (mode == 88) {               // cast bronze or gilt: brown in its hollows, green where the wet lies, rubbed bright
		float dirt = UV.x;
		float mot = fb(lp * 30.0 + sd);
		float d1 = n3(lp * 120.0 + sd);
		float rub = smoothstep(0.25, 0.9, (1.0 - al) + 0.5 * (mot - 0.5));
		vec3 old = col * vec3(0.52, 0.46, 0.42) * (0.75 + 0.5 * mot);
		col = mix(old, col * (0.92 + 0.16 * d1), 0.55 + 0.45 * rub);
		col *= mix(1.0, room(rv, 0.3), 0.6);
		col = mix(col, col * 1.25 + 0.05, rub * 0.7);
		col = mix(col, vec3(0.2, 0.36, 0.29) * (0.7 + 0.6 * d1), smoothstep(0.45, 0.7, fb(lp * 17.0 + sd + 5.0) * 0.6 + dirt * 0.55) * (1.0 - rub) * 0.65);
		col = mix(col, col * 0.45, dirt * 0.5);
		metal = 0.45;
		rough = 0.4 + 0.2 * mot - 0.1 * rub;
		spec = 0.6;
		hh = mot * 0.0012 + d1 * 0.0003 * seen(120.0, w);
	} else if (mode == 89) {               // old oiled oak (UV2.x the way its grain runs in x and y)
		float dirt = UV.x;
		vec2 gd = vec2(cos(UV2.x), sin(UV2.x));
		vec3 q = vec3(dot(lp.xy, gd), dot(lp.xy, vec2(-gd.y, gd.x)), lp.z);
		vec2 heart = vec2(0.09 * (h3(vec3(sd, 1.0, 2.0)) - 0.5), -0.035 - 0.06 * h3(vec3(sd, 3.0, 4.0)));
		vec2 off = q.yz - heart + 0.016 * (vec2(n3(vec3(q.x * 3.1, q.y * 9.0, sd)), n3(vec3(q.x * 2.3, q.y * 7.0, sd + 5.0))) - 0.5);
		float rg = length(off) * 175.0 + 0.8 * n3(vec3(q.x * 5.0, q.yz * 40.0) + sd);
		float rp = fract(rg);
		float late = mix(0.4, smoothstep(0.3, 0.85, rp) * (1.0 - smoothstep(0.92, 1.0, rp)), seen(175.0, w));
		float fib = n3(vec3(q.x * 14.0, q.yz * 380.0) + sd) * seen(380.0, w) + 0.5 * (1.0 - seen(380.0, w));
		float por = smoothstep(0.66, 0.84, n3(vec3(q.x * 34.0, q.yz * 520.0) + sd)) * (1.0 - late) * seen(520.0, w);
		float big = n3(vec3(q.x * 2.2, q.yz * 13.0) + sd);
		col *= 0.8 + 0.3 * big + 0.16 * (fib - 0.5);
		col = mix(col, col * vec3(0.62, 0.55, 0.49), late * 0.52);
		col *= 1.0 - 0.5 * por;
		float ck = smoothstep(0.78, 0.83, n3(vec3(q.x * 2.6, q.yz * 75.0) + sd + 30.0)) * seen(75.0, w);   // (a few drying cracks)
		col *= 1.0 - 0.62 * ck;
		float rub = smoothstep(0.3, 0.85, (1.0 - al) + 0.5 * (big - 0.5));
		col = mix(col, col * 1.3 + 0.045, rub * 0.7);
		col = mix(col, col * vec3(0.4, 0.36, 0.33), clamp(dirt * (0.5 + 0.8 * n3(lp * 40.0 + 3.0)), 0.0, 1.0));
		rough = 0.62 + 0.14 * late - 0.16 * rub + 0.15 * dirt;
		spec = 0.32;
		hh = (fib * 0.00022 - por * 0.0004 - late * 0.0003 - ck * 0.0012) + big * 0.0009;
	}
	if (mode == 50) {                      // glazed china (u once round, v out to the rim; 10 more: flat uvs; v 2 and up: under it; alpha 0: bare clay)
		bool lvl = u > 5.0;
		vec2 p = lvl ? UV - 10.0 : v * vec2(cos(an), sin(an));
		float r = lvl ? length(p) : v;
		float a = lvl ? atan(p.y, p.x) : an;
		float top = step(r, 1.5) * al;
		float e = 0.003 + w * 2.4;                                       // (how soft a brush's edge is drawn from here)
		float dab = n3(vec3(p * 17.0, sd)) * 0.6 + n3(vec3(p * 45.0, sd + 3.0)) * 0.4;
		vec3 blue = mix(vec3(0.07, 0.15, 0.42), vec3(0.27, 0.42, 0.7), smoothstep(0.25, 0.75, dab));
		vec3 rust = vec3(0.66, 0.24, 0.12) * (0.85 + 0.3 * dab);
		// a vine round the rim: a wave, a leaf off each bend, three berries where it crosses
		float cx = a / 6.28318 * 14.0;
		float fx = fract(cx);
		float cell = 0.39;                                               // (a repeat's length, the plate's radius 1)
		vec2 q = vec2(fx * cell, r - 0.873 + 0.004 * (dab - 0.5));
		float stem = 1.0 - smoothstep(0.0035, 0.0035 + e, abs(q.y - 0.02 * sin(fx * 6.28318)));
		float lf = 0.0;
		float vein = 0.0;
		for (int i = 0; i < 4; i++) {
			float s1 = i < 2 ? 1.0 : -1.0;
			float s2 = (i == 0 || i == 2) ? 1.0 : -1.0;
			vec2 b = vec2((i < 2 ? 0.25 : 0.75) * cell, 0.02 * s1);
			vec2 d = normalize(vec2(0.9 * s2, s2 > 0.0 ? s1 * 0.42 : -s1 * 0.75));
			vec2 m = q - b;
			vec2 l = vec2(dot(m, d), dot(m, vec2(-d.y, d.x)));
			float x = l.x / 0.088;
			float half_w = 0.0165 * pow(max(sin(clamp(x, 0.0, 1.0) * 3.14159), 0.0), 0.8) * (1.25 - 0.5 * x);
			float in_it = (1.0 - smoothstep(-e * 0.5, e * 0.5, abs(l.y) - half_w)) * step(0.0, x) * step(x, 1.0);
			lf = max(lf, in_it);
			vein = max(vein, in_it * (1.0 - smoothstep(0.0012, 0.0022 + e * 0.5, abs(l.y))) * step(x, 0.8));
		}
		float berry = 0.0;
		for (int i = 0; i < 3; i++) {
			vec2 b = vec2(0.5 * cell, 0.0) + vec2(cos(float(i) * 2.094 + 0.5), sin(float(i) * 2.094 + 0.5)) * 0.0135;
			berry = max(berry, 1.0 - smoothstep(0.009, 0.009 + e, length(q - b)));
		}
		float rings = max(1.0 - smoothstep(0.0045, 0.0045 + e, abs(r - 0.952)), 1.0 - smoothstep(0.002, 0.002 + e, abs(r - 0.932)) * 1.0);
		rings = max(rings, 1.0 - smoothstep(0.003, 0.003 + e, abs(r - 0.803)));
		// a little flower in the middle of the well
		float pet = 0.1 * (0.5 + 0.5 * pow(abs(cos(a * 4.0)), 0.6));
		float flower = (1.0 - smoothstep(pet - e, pet + e, r)) * smoothstep(0.024, 0.024 + e, r);
		flower *= 0.55 + 0.45 * smoothstep(0.02, 0.1, r);
		float ink = max(max(stem, lf * (0.72 + 0.28 * dab)), max(rings, flower)) * (1.0 - vein * 0.7);
		ink *= 0.8 + 0.25 * dab;
		berry = max(berry, 1.0 - smoothstep(0.015, 0.015 + e, r));
		col *= 0.965 + 0.05 * n3(vec3(p * 2.3, sd + 8.0));
		col = mix(col, col * vec3(0.85, 0.91, 0.95), exp(-pow(abs((r - 0.715) / 0.04), 2.0)) * 0.6 * top);   // the glaze lies thicker in the curve
		float crk = 1.0 - smoothstep(0.0, 0.028, abs(n3(vec3(p * 11.0 + 2.0 * n3(vec3(p * 4.0, sd)), sd)) - 0.5));
		col = mix(col, vec3(0.62, 0.52, 0.4), crk * 0.13 * seen(120.0, w) * al);
		col = mix(col, blue, ink * 0.9 * top);
		col = mix(col, rust, berry * 0.92 * top);
		float lip = smoothstep(0.972, 0.985, r + 0.02 * (dab - 0.5)) * step(r, 1.5);
		col = mix(col, vec3(0.5, 0.3, 0.14) * (0.8 + 0.5 * dab), lip * (0.55 + 0.4 * smoothstep(0.3, 0.5, dab)));
		float scr = 0.0;
		for (int i = 0; i < 4; i++) {                                    // knife marks in the well
			float fi = float(i) + sd;
			vec2 d = vec2(cos(fi * 1.7), sin(fi * 1.7));
			float across = dot(p, vec2(-d.y, d.x)) + 0.06 * sin(dot(p, d) * 2.0 + fi);
			scr = max(scr, line(fract(across * 6.0 + fi * 0.37) - 0.5, 0.011 + w * 7.0) * smoothstep(0.66, 0.76, n3(vec3(p * 3.4, fi * 3.0))));
		}
		scr *= smoothstep(0.7, 0.62, r);
		col = mix(col, vec3(0.55, 0.55, 0.55), scr * 0.26);
		col = mix(col, COLOR.rgb * (0.86 + 0.2 * n3(lp * 180.0)), 1.0 - al);
		float rm = room(rv, 0.05);
		col *= mix(1.0, rm, 0.2 * al);
		col += vec3(0.95, 0.98, 1.0) * (smoothstep(1.02, 1.5, rm) * 0.2 + fres * 0.12) * al;
		rough = mix(0.9, 0.1 + 0.25 * scr, al);
		spec = mix(0.2, 0.6, al);
		hh = (ink * 0.00012 * top + n3(lp * 24.0) * 0.0006 * al) ;
	} else if (mode == 51) {               // cookware (v 0 foot to 1 rim; 2 rim to 3 middle inside; 5 cast; alpha 1 bright, 0 anodized)
		float outer = step(v, 1.5);
		float inner = step(1.5, v) * step(v, 3.5);
		float cast = step(3.5, v);
		float k1 = seen(300.0, fwidth(v));
		float ring = mix(0.5, n3(vec3(v * 300.0, u * 5.0, sd)) * 0.6 + n3(vec3(v * 760.0, u * 3.0, sd + 4.0)) * 0.4, k1) * (1.0 - cast) + 0.5 * cast;
		float mot = fb(lp * 9.0 + sd);
		float fine = fb(lp * 38.0 + sd + 5.0);
		float rm = room(normalize(rv + vec3(0.0, (ring - 0.5) * 0.45, 0.0)), mix(0.34, 0.1, al) + 0.12 * mot);
		rm = mix(rm, max(rm, 0.84) + 0.1 * smoothstep(0.9, 1.4, rm), 0.72 * al);   // (kitchen steel is never as black as a mirror would be)
		float az = atan(rv.x, rv.z) + (ring - 0.5) * 0.12;
		float bands = 0.42 * exp(-pow(abs((az + 0.62) / 0.2), 2.0)) + 0.2 * exp(-pow(abs((az + 0.12) / 0.07), 2.0)) + 0.26 * exp(-pow(abs((az - 1.5) / 0.3), 2.0)) - 0.2 * exp(-pow(abs((az - 0.62) / 0.3), 2.0)) - 0.14 * exp(-pow(abs((az + 1.35) / 0.25), 2.0));
		rm += bands * mix(0.45, 1.0, al) * (1.0 - 0.6 * cast);
		vec3 wn = (INV_VIEW_MATRIX * vec4(N, 0.0)).xyz;
		vec2 lean = wn.xz;                                               // a spun dome: light runs out from its middle in two fans
		float tilt = length(lean);
		float fan = exp(-pow(abs(dot(vec2(-lean.y, lean.x) / max(tilt, 0.001), rv.xz) / 0.2), 2.0)) * smoothstep(0.03, 0.14, tilt) * smoothstep(0.55, 0.85, wn.y);
		rm += (0.34 * fan - 0.2 * smoothstep(0.55, 0.85, wn.y) * step(0.9, v) * step(v, 1.5)) * (0.75 + 0.5 * ring);
		vec3 bare = vec3(0.72, 0.73, 0.75);
		float worn = (1.0 - al) * (smoothstep(0.965, 0.99, v) * step(v, 1.02) * (0.35 + 0.5 * smoothstep(0.4, 0.6, fine)) + cast * smoothstep(0.62, 0.74, fine) * 0.35);
		col = mix(col, bare, worn * 0.8);
		col *= mix(mix(0.8, 1.1, rm), rm, al) * (0.92 + 0.14 * mot) * (0.96 + 0.09 * ring);
		// heat: straw, then blue, then burnt on, up from the foot
		float hv = v + 0.3 * (mot - 0.47) + 0.08 * (fine - 0.5);
		col = mix(col, col * vec3(1.06, 0.88, 0.58), outer * al * smoothstep(0.62, 0.3, hv) * 0.75);
		col = mix(col, col * vec3(0.66, 0.68, 1.02), outer * al * exp(-pow(abs((hv - 0.25) / 0.06), 2.0)) * 0.6);
		float burnt = outer * smoothstep(0.24, 0.06, hv + 0.22 * (fine - 0.5));
		burnt = max(burnt, outer * smoothstep(0.7, 0.84, n3(lp * vec3(34.0, 20.0, 34.0) + sd) + 0.14 * (fine - 0.5)) * smoothstep(0.42, 0.16, v) * 0.45);
		col = mix(col, vec3(0.1, 0.066, 0.045) * (0.6 + 0.9 * fine), burnt * 0.82);
		// inside: darker down in it, a brown tide on the floor
		col *= mix(1.0, 0.86, inner * smoothstep(2.0, 2.65, v));
		float seared = inner * smoothstep(2.67, 2.9, v + 0.22 * (mot - 0.47) + 0.12 * (fine - 0.5));
		col = mix(col, col * vec3(0.84, 0.71, 0.54), seared * (0.4 + 0.5 * smoothstep(0.15, 0.85, fine)));
		col = mix(col, col * vec3(0.55, 0.42, 0.32), seared * smoothstep(0.45, 0.95, n3(lp * 46.0 + sd) * 0.6 + fine * 0.5) * 0.7);
		float sc = 0.0;
		for (int i = 0; i < 3; i++) {
			float fi = float(i) * 2.3 + sd;
			vec3 d = normalize(vec3(sin(fi * 3.0), 0.5 * cos(fi * 5.0), cos(fi * 2.0)));
			sc = max(sc, line(fract(dot(lp, d) * 19.0 + 0.2 * n3(lp * 6.0 + fi)) - 0.5, 0.012 + w * 9.0) * smoothstep(0.64, 0.72, n3(lp * 13.0 + fi * 5.0)));
		}
		col += sc * 0.055 * (1.0 - burnt) * seen(260.0, w);
		col = mix(col, vec3(0.92, 0.96, 1.0) * max(COLOR.r, 0.5), fres * 0.3 * (1.0 - burnt));
		metal = 0.2 * (1.0 - burnt);
		rough = mix(mix(0.42, 0.2, al), 0.8, burnt) + 0.12 * mot;
		spec = 0.65;
		hh = ring * 0.00007 * k1 + mot * 0.0022 + burnt * fine * 0.0012;
	} else if (mode == 52) {               // worktop steel, used (alpha 1 brushed, in the flat; 0 rubbed bright: an edge, a ground bevel)
		bool lies = abs(ln.y) > 0.6;
		vec2 g = lies ? lp.xz : (abs(ln.x) > 0.6 ? lp.zy : lp.xy);       // (its grain runs level: along x, or along z on an end)
		float blade = step(5.0, u);                                       // (10 on its u: a knife, everything finer)
		g *= 1.0 + 3.0 * blade;
		float fw = fwidth(g.y);
		float br = mix(0.5, n3(vec3(g.x * 5.0, g.y * 900.0, sd)), seen(900.0, fw)) * 0.45 + mix(0.5, n3(vec3(g.x * 1.8, g.y * 240.0, sd + 2.0)), seen(240.0, fw)) * 0.55;
		float big = fb(lp * 2.4 + sd);
		float mot = fb(lp * 8.0 + sd + 4.0);
		float sw = 0.0;                                                  // scrubbed in circles
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			vec2 m = g - vec2(0.42 * sin(fi * 2.1 + 0.7 + sd), 0.36 * cos(fi * 3.3 + sd));
			sw += (mix(0.5, n3(vec3(length(m) * 330.0, atan(m.y, m.x) * 1.4, fi)), seen(330.0, w)) - 0.5) * smoothstep(0.5, 0.68, fb(vec3(g * 3.0, fi * 7.0)));
		}
		float sc = 0.0;                                                  // cut and dragged across
		for (int i = 0; i < 4; i++) {
			float fi = float(i) * 1.9 + sd;
			vec2 d = vec2(cos(fi * 2.7), sin(fi * 2.7));
			float across = dot(g, vec2(-d.y, d.x)) + 0.025 * sin(dot(g, d) * 5.0 + fi * 4.0);
			sc = max(sc, line(fract(across * 8.0 + fi) - 0.5, 0.007 + w * 5.0) * smoothstep(0.65, 0.73, n3(vec3(g * 5.0, fi * 3.0))));
		}
		sc *= seen(150.0, w) * al * (1.0 - 0.85 * blade);
		float wet = 0.0;                                                 // rings left by a wet pan or glass
		if (lies) {
			vec2 c = floor(g / 0.52);
			float hh1 = h3(vec3(c, 3.0));
			vec2 o = (c + 0.3 + 0.4 * vec2(h3(vec3(c, 1.0)), h3(vec3(c, 2.0)))) * 0.52;
			float rr = length(g - o) - mix(0.045, 0.105, h3(vec3(c, 5.0)));
			wet = (1.0 - smoothstep(0.0015, 0.0045 + w, abs(rr))) * step(0.45, hh1) * smoothstep(0.35, 0.6, n3(vec3(g * 21.0, 1.0))) * al;
			wet += 0.25 * (1.0 - smoothstep(-0.02, 0.0, rr)) * step(0.45, hh1) * al;
		}
		vec3 across = lies ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
		float rm = room(normalize(rv + across * (br - 0.5 + sw * 0.6) * 0.5 * al), mix(0.08, 0.34, al) + 0.1 * mot);
		float coarse = mix(0.5, n3(vec3(g.x * 0.9, g.y * 75.0, sd + 6.0)), seen(75.0, fw));
		float sheen = 0.5 + 0.5 * sin(dot(g, vec2(2.3, 0.7)) + rv.x * 4.2 + rv.z * 2.4 + 0.8 * (big - 0.5) + sd);   // (broad smears of light that move with you)
		sheen = 0.65 * smoothstep(0.25, 1.0, sheen) + 0.35 * smoothstep(0.8, 1.0, 0.5 + 0.5 * sin(dot(g, vec2(5.1, 1.3)) + rv.x * 7.0 + 1.0));
		sheen = mix(sheen, 0.72, blade);
		rm = mix(rm, max(rm, 0.84) + 0.1 * smoothstep(0.95, 1.4, rm), mix(0.5, lies ? 0.82 : 0.6, al));   // (brushed, it never goes as dark as a mirror would)
		rm *= mix(1.0, 0.8 + 0.3 * sheen + 0.12 * (coarse - 0.5), al);
		col *= rm * (0.88 + 0.16 * big + 0.06 * (mot - 0.5)) * (0.95 + 0.1 * br + 0.12 * sw * al);
		col *= mix(vec3(1.0), vec3(0.97, 0.985, 1.02), smoothstep(0.4, 0.65, mot) * al);
		col = mix(col, col * vec3(0.86, 0.85, 0.82), clamp(wet, 0.0, 1.0) * 0.6);
		col += sc * (0.10 - 0.16 * step(0.5, n3(vec3(g * 2.0, 9.0))));
		float nick = smoothstep(0.86, 0.91, n3(lp * 85.0 + sd)) * (1.0 - al) * (1.0 - blade);
		col = mix(col * mix(1.07, 1.0, al), vec3(0.36, 0.36, 0.38), nick * 0.4);
		col = mix(col, vec3(0.92, 0.96, 1.0), fres * 0.25);
		metal = 0.18;
		rough = mix(0.17, 0.36, al) + 0.12 * mot + 0.1 * wet;
		spec = 0.65;
		hh = br * 0.00005 * al - sc * 0.00012 - nick * 0.0005 + smoothstep(0.62, 0.85, n3(lp * 6.5 + sd + 2.0)) * 0.0011 * al;
	} else if (mode == 53) {               // stoved enamel, used (alpha 1 in the flat, 0 on an edge: there it chips)
		float edge = 1.0 - al;
		float n1 = n3(lp * 27.0 + sd) * 0.62 + n3(lp * 74.0 + sd) * 0.38;
		float big = fb(lp * 3.1 + sd);
		float knock = smoothstep(0.56, 0.7, n3(lp * 5.3 + sd + 4.0)) * 0.75 + 0.25 * smoothstep(0.5, 0.15, lp.y);   // (knocked here and there, and low down)
		float lim = mix(0.97, mix(0.86, 0.7, knock), smoothstep(0.3, 1.0, edge));
		float chip = smoothstep(lim, lim + 0.012, n1);
		float ground = smoothstep(lim - 0.028, lim - 0.018, n1) - chip;
		float halo = smoothstep(lim - 0.12, lim, n1) - chip;
		float grit = n3(lp * 160.0);
		col *= 0.93 + 0.13 * big;
		col = mix(col, col * vec3(0.9, 0.86, 0.74), smoothstep(0.55, 0.85, edge) * 0.35);            // hands and dust, where it turns
		float low = smoothstep(0.42, 0.1, lp.y + 0.25 * (fb(lp * vec3(6.0, 2.0, 6.0)) - 0.5));
		col = mix(col, col * vec3(0.72, 0.66, 0.55), low * 0.4);
		col = mix(col, col * vec3(0.85, 0.66, 0.45), halo * 0.3);
		float rm = room(rv, 0.1);
		col *= mix(1.0, rm, 0.3);
		col += vec3(0.92, 0.97, 1.0) * (fres * 0.13 + smoothstep(1.02, 1.45, rm) * 0.16);
		col = mix(col, vec3(0.9, 0.9, 0.87), ground * 0.85);
		col = mix(col, mix(vec3(0.17, 0.16, 0.16), vec3(0.36, 0.2, 0.12), smoothstep(0.4, 0.75, grit)), chip);
		float wipe = n3(vec3(lp.x * 3.0 + lp.z * 3.0, lp.y * 40.0, 2.0)) * seen(40.0, w);
		rough = mix(0.13 + 0.12 * wipe + 0.25 * low, 0.8, chip);
		spec = 0.55;
		hh = n3(lp * 55.0) * 0.00025 * seen(55.0, w) - (chip + 0.4 * ground) * 0.0011;
	} else if (mode == 54) {               // alpha 0 rubber, dusty where it faces up; 1 cast iron, seasoned
		float g = n3(lp * 210.0 + sd) * seen(210.0, w);
		float big = fb(lp * 14.0 + sd);
		vec3 rb = col * (0.84 + 0.2 * big) + 0.05 * smoothstep(0.3, 0.9, ln.y) * big;
		vec3 ir = col * (0.72 + 0.4 * big + 0.12 * g) * mix(1.0, room(rv, 0.4), 0.55);
		ir = mix(ir, ir * vec3(1.35, 1.05, 0.8) + vec3(0.02, 0.01, 0.0), smoothstep(0.5, 0.75, big) * 0.28);
		col = mix(rb, ir, al);
		rough = mix(0.82, 0.42 + 0.15 * g, al);
		spec = mix(0.25, 0.5, al);
		hh = (g * 0.0004 + big * 0.0008) * mix(0.3, 1.0, al);
	}
	// (55 to 59: the kitchen fittings, finish_kitchen_fittings.gd)
	if (mode == 55) {                      // boards whose grain follows the UVs (u metres along the board, v across; u over 50: a sawn end;
		bool cut_end = u > 50.0;           // alpha 1 the face, 0 its edges; UV2.y over 1: a worktop, cut on and stood on)
		float used = step(1.0, UV2.y);
		float bd = fract(UV2.y) * 57.0;
		vec2 g = vec2(cut_end ? u - 100.0 : u, v);
		float wu = fwidth(g.x) + 1e-6;
		float wv = fwidth(g.y) + 1e-6;
		// a board out of a log: the rings are circles round a pith that wanders beside it, so they run out in arches
		float off = (h3(vec3(bd, 1.0, 1.0)) - 0.5) * 0.2;
		float deep = 0.012 + 0.05 * h3(vec3(bd, 5.0, 2.0)) + 0.085 * (n3(vec3(g.x * 1.7, bd, 3.0)) - 0.35);
		vec2 q = vec2(g.y - off + 0.014 * (n3(vec3(g.x * 3.1, g.y * 13.0, bd)) - 0.5), deep);
		vec2 kn = vec2((floor(g.x / 0.62) + 0.2 + 0.6 * h3(vec3(floor(g.x / 0.62), bd, 4.0))) * 0.62, (h3(vec3(floor(g.x / 0.62), bd, 9.0)) - 0.5) * 0.06);
		float kd = length((g - kn) * vec2(0.62, 1.0));
		float knot = step(0.74, h3(vec3(floor(g.x / 0.62), bd, 6.0))) * (1.0 - used) * (cut_end ? 0.0 : 1.0);
		float rr = cut_end ? length(g - vec2(off * 0.6, 0.05)) : length(q) + knot * 0.035 * exp(-kd * 38.0);
		float ring = fract(rr * 118.0 + bd);
		float year = smoothstep(0.0, 0.7, ring) * (1.0 - smoothstep(0.86, 1.0, ring));
		year = mix(0.5, year, seen(118.0, max(wu, wv)));
		float fib = n3(vec3(g.x * 7.0, g.y * 420.0, bd)) * seen(420.0, wv) + 0.5 * (1.0 - seen(420.0, wv));
		float por = smoothstep(0.66, 0.8, n3(vec3(g.x * 26.0, g.y * 760.0, bd + 2.0))) * seen(760.0, wv) * (0.35 + 0.65 * year);
		float big = n3(vec3(g.x * 2.3, g.y * 7.0, bd + 8.0));
		if (cut_end) {
			fib = n3(lp * 340.0) * seen(340.0, w);
			por = 0.4 * fib;
		}
		col *= 0.86 + 0.16 * big + 0.1 * (fib - 0.5);
		col = mix(col, col * vec3(0.7, 0.58, 0.46), (0.2 + 0.42 * year) * 0.62);
		col *= 1.0 - 0.3 * por;
		col = mix(col, col * vec3(0.46, 0.34, 0.26), knot * smoothstep(0.021, 0.006, kd + 0.004 * fib));
		if (cut_end) col *= vec3(0.74, 0.68, 0.62);
		float e = 1.0 - al;
		float nz = n3(lp * 23.0 + bd) * 0.6 + n3(lp * 96.0 + bd) * 0.4;
		float rub = smoothstep(0.62, 1.05, e * 0.92 + (nz - 0.5) * 0.8) * step(0.02, e) * (1.0 - used);
		col = mix(col, min(COLOR.rgb * vec3(1.22, 1.24, 1.24) + 0.05, vec3(1.0)) * (0.86 + 0.2 * fib), rub * 0.6);
		rough = 0.42 + 0.16 * big + 0.16 * por + 0.2 * rub;
		spec = 0.42;
		hh = year * 0.00012 - por * 0.00022 + fib * 0.00005;
		if (used > 0.5 && !cut_end) {
			float joint = smoothstep(0.35, 0.95, e);                       // crumbs and oil in the joints
			col = mix(col, vec3(0.2, 0.12, 0.07), joint * 0.72);
			float cuts = 0.0;
			for (int i = 0; i < 4; i++) {                                  // the marks of the knife
				float fi = float(i);
				vec2 d = vec2(cos(fi * 0.83 + 0.35), sin(fi * 0.83 + 0.35));
				float across = dot(lp.xz, vec2(-d.y, d.x)) + 0.012 * sin(dot(lp.xz, d) * 7.0 + fi * 2.0);
				cuts = max(cuts, line(fract(across * 11.0 + fi * 0.37) - 0.5, 0.012 + wv * 11.0) * smoothstep(0.66, 0.74, n3(vec3(lp.xz * 6.5, fi * 3.0 + 2.0))) * (1.0 - smoothstep(0.002, 0.006, wv)));
			}
			col = mix(col, COLOR.rgb * 1.12 + 0.06, cuts * 0.5);
			float patches = fb(lp * 3.2 + 4.0);
			col *= 0.9 + 0.2 * patches;
			float cup = 0.0;                                               // a ring where a wet pot stood
			vec2 cc = floor(lp.xz * 1.6);
			if (h3(vec3(cc, 5.0)) > 0.62) {
				float cr = length(fract(lp.xz * 1.6) - 0.5) / 1.6;
				cup = line(cr - 0.105 - 0.02 * h3(vec3(cc, 8.0)), 0.007) * smoothstep(0.3, 0.6, n3(vec3(lp.xz * 13.0, 3.0)));
			}
			col = mix(col, col * vec3(0.62, 0.5, 0.42), cup * 0.45);
			rough = 0.3 + 0.24 * patches + 0.12 * cuts + 0.25 * joint;
			hh -= cuts * 0.0002;
		}
	} else if (mode == 56) {               // painted joinery (u metres along the brush, v across; alpha 1 the face, 0 its edges, where it has worn through)
		float st1 = n3(vec3(u * 5.0, v * 460.0, sd)) * seen(460.0, fwidth(v)) + 0.5 * (1.0 - seen(460.0, fwidth(v)));
		float st2 = n3(vec3(u * 2.2, v * 130.0, sd + 4.0)) * seen(130.0, fwidth(v)) + 0.5 * (1.0 - seen(130.0, fwidth(v)));
		float big = n3(lp * 3.7 + sd);
		col *= 0.975 + 0.03 * (big - 0.5) + 0.05 * (st2 - 0.5) + 0.04 * (st1 - 0.5);
		float e = 1.0 - al;
		float nz = n3(lp * 27.0 + sd) * 0.5 + n3(lp * 88.0 + sd) * 0.32 + n3(lp * 230.0 + sd) * 0.18 + 0.22 * (n3(lp * 5.5 + sd * 2.0) - 0.5);
		float t = e * 0.9 + (nz - 0.5) * 1.15;
		float bare = smoothstep(1.1, 1.14, t) * step(0.02, e);
		float lip = smoothstep(1.0, 1.09, t) * step(0.02, e) - bare;
		vec3 wood = vec3(0.6, 0.42, 0.26) * (0.72 + 0.5 * n3(vec3(u * 9.0, v * 210.0, sd)));
		col = mix(col, col * vec3(0.84, 0.8, 0.74), clamp(lip, 0.0, 1.0) * 0.7);
		col = mix(col, wood, bare * 0.92);
		col *= mix(1.0, room(rv, 0.4), 0.1);
		rough = mix(0.3 + 0.12 * st2, 0.75, bare);
		spec = 0.45;
		hh = (st1 * 0.00004 + st2 * 0.00011) * (1.0 - bare) - bare * 0.00035;
	} else if (mode == 57) {               // a glazed tile (alpha 1 the face, 0 its rounded edge, where the glaze ran thin)
		float tone = h3(vec3(floor(sd * 40.0), 2.0, 7.0));
		float cloud = n3(lp * 15.0 + sd);
		col *= 0.9 + 0.12 * tone + 0.07 * cloud;
		float crz = 1.0 - smoothstep(0.0, 0.035, abs(n3(lp * 82.0 + 1.5 * n3(lp * 31.0)) - 0.5));
		col = mix(col, col * vec3(0.8, 0.76, 0.68), crz * 0.3 * seen(82.0, w));
		col = mix(col, col * vec3(0.8, 0.76, 0.7), (1.0 - al) * 0.6);
		col *= mix(1.0, room(rv, 0.05), 0.3);
		col += vec3(0.9, 0.95, 1.0) * fres * 0.14;
		rough = 0.09 + 0.08 * cloud;
		spec = 0.6;
		hh = n3(lp * 17.0 + sd) * 0.0011;
	} else if (mode == 58) {               // a kitchen's walls (u along the wall, v height, metres; alpha 1 tiles, 0.88 plaster,
		float wu = fwidth(u) + 1e-6;       // 0.75 glazed trim, 0.5 paint, 0.1 kitchen paper, 0 the end of a paper roll)
		float wv = fwidth(v) + 1e-6;
		if (al > 0.94) {
			vec2 t = vec2(u / 0.1875, (v - 0.12) / 0.108);                 // running bond, 0.1875 x 0.108
			float row = floor(t.y);
			t.x += 0.5 * mod(row, 2.0);
			vec2 id = vec2(floor(t.x), row);
			vec2 f = fract(t);
			vec2 d = vec2(min(f.x, 1.0 - f.x) * 0.1875, min(f.y, 1.0 - f.y) * 0.108);
			float h1 = h3(vec3(id, 3.0));
			float h2 = h3(vec3(id, 11.0));
			float cd = min(d.x, d.y);
			vec2 q = max(vec2(0.0075) - d, vec2(0.0));                     // (rounded corners)
			cd = min(cd, 0.0075 - length(q));
			float far = max(wu, wv);
			float grout = 1.0 - smoothstep(0.0022 - far * 0.5, 0.0032 + far * 0.7, cd);
			float roll = 1.0 - smoothstep(0.003, 0.0115, cd);              // the edge the glaze ran off
			float near = 1.0 - smoothstep(0.0015, 0.006, far);
			vec3 tile = col * (0.8 + 0.3 * h1);
			tile = mix(tile, tile * vec3(0.86, 1.03, 1.1), h2 * 0.55);
			float cloud = n3(vec3(u * 13.0, v * 21.0, h1 * 40.0));
			tile *= 0.93 + 0.14 * cloud;
			tile = mix(tile, tile * 1.18 + 0.03, roll * 0.55 * near);
			vec3 tip = vec3(h1 - 0.5, h2 - 0.5, h3(vec3(id, 21.0)) - 0.5) * 0.12;   // (no two set quite true)
			tile *= mix(1.0, room(normalize(rv + tip + (cloud - 0.5) * 0.1), 0.08), 0.42);
			tile += vec3(0.9, 0.95, 1.0) * fres * 0.12;
			float dirt = n3(vec3(u * 9.0, v * 9.0, 2.0));
			vec3 gr = vec3(0.8, 0.79, 0.74) * (0.84 + 0.2 * dirt) * (1.0 - 0.18 * smoothstep(0.35, 0.12, v));
			col = mix(tile, gr, grout);
			rough = mix(0.1 + 0.1 * cloud, 0.9, grout);
			spec = mix(0.6, 0.15, grout);
			hh = (-0.0016 * roll * roll - 0.0012 * grout + 0.0005 * cloud) * near;
		} else if (al > 0.82) {            // plaster, floated by hand and painted
			float sweep = fb(vec3(u * 2.1 + 0.6 * sin(v * 2.3), v * 3.4, 4.0));
			float fine1 = n3(vec3(u * 38.0 + sweep * 9.0, v * 90.0, 1.0)) * seen(90.0, wv);
			float grit = n3(vec3(u * 420.0, v * 420.0, 3.0)) * seen(420.0, max(wu, wv));
			col *= 0.95 + 0.08 * sweep + 0.02 * (fine1 - 0.5);
			col = mix(col, col * vec3(0.93, 0.9, 0.84), smoothstep(1.62, 1.22, v) * (0.35 + 0.65 * n3(vec3(u * 6.0, v * 4.0, 9.0))) * 0.8);   // hands and steam over the rail
			rough = 0.82 + 0.1 * grit;
			spec = 0.22;
			hh = sweep * 0.0035 + fine1 * 0.00035 + grit * 0.00012;
		} else if (al > 0.62) {            // the glazed trim: long pieces, a joint between them
			float x = u / 0.375;
			float h1 = h3(vec3(floor(x), floor(sd * 9.0), 6.0));
			float cloud = n3(vec3(u * 12.0, lp.y * 26.0, h1 * 30.0));
			float joint = line(abs(fract(x) - 0.5) - 0.5, 0.0052 + wu * 2.0) * (1.0 - smoothstep(0.004, 0.02, wu));
			col *= (0.84 + 0.2 * h1) * (0.93 + 0.14 * cloud);
			col *= mix(1.0, room(rv, 0.06), 0.4);
			col += vec3(0.9, 0.95, 1.0) * fres * 0.12;
			col = mix(col, vec3(0.72, 0.71, 0.66), joint * 0.8);
			rough = mix(0.12 + 0.08 * cloud, 0.9, joint);
			spec = 0.55;
			hh = cloud * 0.0005 - joint * 0.0012;
		} else if (al > 0.3) {             // satin paint
			float br = n3(vec3(u * 5.0, v * 300.0, sd)) * seen(300.0, wv);
			col *= 0.96 + 0.05 * n3(lp * 4.0 + sd) + 0.03 * br;
			rough = 0.36;
			spec = 0.42;
			hh = br * 0.0001;
		} else if (al > 0.05) {            // quilted kitchen paper, torn off along its holes
			vec2 q = vec2(u + v, u - v) * 30.0;
			vec2 f = abs(fract(q) - 0.5);
			float quilt = smoothstep(0.0, 0.24, min(0.5 - f.x, 0.5 - f.y)) * seen(30.0, w) + 0.8 * (1.0 - seen(30.0, w));
			float perf = line(fract(v / 0.14 + 0.5) - 0.5, 0.014 + wv * 5.0) * step(0.35, fract(u * 130.0)) * seen(130.0, w);
			col *= 0.94 + 0.05 * quilt;
			col *= 1.0 - 0.22 * perf;
			rough = 0.95;
			spec = 0.1;
			hh = quilt * 0.0012 - perf * 0.0008;
		} else {                           // the roll's end, layer on layer
			float lay = n3(vec3(v * 900.0, 2.0, 1.0)) * seen(900.0, w) * 0.5 + 0.25 * (1.0 - seen(900.0, w)) + n3(vec3(v * 230.0, lp.xz * 9.0)) * 0.5;
			col *= 0.76 + 0.28 * lay;
			rough = 0.95;
			spec = 0.1;
			hh = lay * 0.0006;
		}
	} else if (mode == 59) {               // leathercloth over padding (alpha 1 where it lies smooth, 0 in a seam or a crease)
		float peb = (n3(lp * 340.0 + sd) * 0.6 + n3(lp * 610.0 + sd) * 0.4 * seen(610.0, w)) * seen(340.0, w);
		float big = n3(lp * 8.0 + sd);
		float tight = 1.0 - al;
		col *= 0.9 + 0.13 * big;
		col = mix(col, col * vec3(0.62, 0.52, 0.5), smoothstep(0.35, 1.0, tight) * 0.75);
		col *= mix(1.0, room(rv, 0.42), 0.26);
		col += COLOR.rgb * fres * 0.16;
		rough = 0.33 + 0.16 * big + 0.1 * peb;
		spec = 0.5;
		hh = peb * 0.00016 * al * al;   // (none in a seam: on the turn of a groove the bump broke up into black specks)
	}
	if (mode == 60) {                      // old oak, any way up (u, v metres along and across the board, 100 + u its sawn end; alpha 0 where it is rubbed; UV2.y over 1 a table's top)
		float s6 = fract(UV2.y) * 57.0;
		float edge = 1.0 - al;
		float rub = smoothstep(0.55, 1.0, edge + 0.5 * (n3(lp * 46.0 + s6) - 0.5));
		vec3 base = COLOR.rgb;
		if (u > 50.0) {
			vec2 e = vec2(u - 100.0, v) + vec2((h3(vec3(s6, 1.0, 2.0)) - 0.5) * 0.12, 0.03 + 0.07 * h3(vec3(s6, 3.0, 4.0)));
			float r = length(e) + 0.003 * n3(vec3(e * 40.0, s6));
			float yr = 0.5 + 0.5 * sin(r * 1150.0);
			float a = atan(e.y, e.x) * 2.6;
			float chk = (1.0 - smoothstep(0.02, 0.09, abs(fract(a + 0.3 * n3(vec3(e * 60.0, s6))) - 0.5))) * step(0.5, h3(vec3(floor(a), s6, 2.0)));
			col *= 0.6 + 0.2 * yr * seen(190.0, w) + 0.2 * n3(vec3(e * 34.0, s6));
			col = mix(col, vec3(0.11, 0.075, 0.05), chk * 0.7);
			rough = 0.88;
			spec = 0.15;
			hh = yr * 0.0002 - chk * 0.0016;
		} else {
			float cell = floor(u / 0.46 + s6);     // a knot here and there, the grain parting round it
			vec2 kc = vec2((cell + 0.25 + 0.5 * h3(vec3(cell, s6, 1.0)) - s6) * 0.46, (h3(vec3(cell, s6, 5.0)) - 0.5) * 0.1);
			float kr = length((vec2(u, v) - kc) * vec2(0.5, 1.0)) / (0.006 + 0.007 * h3(vec3(cell, s6, 7.0)));
			float has = step(0.62, h3(vec3(cell, s6, 9.0)));
			float f = n3(vec3(u * 1.3, v * 9.0, s6)) * 11.0 + n3(vec3(u * 4.0, v * 34.0, s6 + 3.0)) * 0.9 + has * 3.4 * exp(-kr * 0.5);
			float ls = seen(75.0, w);
			float year = mix(0.4, pow(0.5 + 0.5 * sin(f * 6.28318), 2.2), ls);
			float fib = mix(0.5, n3(vec3(u * 9.0, v * 420.0, s6)), seen(420.0, w));
			float mid = n3(vec3(u * 3.0, v * 120.0, s6 + 6.0));
			float por = smoothstep(0.62, 0.8, n3(vec3(u * 22.0, v * 300.0, s6 + 5.0))) * seen(300.0, w);
			float tone = fb(vec3(u * 0.9, v * 5.0, s6 + 11.0));
			float adze = n3(vec3(u * 9.0, v * 15.0, s6 + 2.0));
			float split = (1.0 - smoothstep(0.02, 0.05, abs(n3(vec3(u * 0.8, v * 21.0, s6 + 9.0)) - 0.5))) * smoothstep(0.7, 0.78, n3(vec3(u * 1.5, v * 4.0, s6 + 14.0)));
			col *= 0.92 - 0.24 * year + 0.12 * (fib - 0.5) + 0.22 * (mid - 0.5) + 0.3 * (tone - 0.5);
			col = mix(col, col * vec3(0.86, 0.9, 0.95), smoothstep(0.45, 0.7, tone) * 0.6);
			col *= 1.0 - 0.32 * por;
			col = mix(col, base * vec3(0.36, 0.3, 0.26), has * (1.0 - smoothstep(0.7, 1.5, kr)) * 0.85);
			col = mix(col, base * vec3(0.4, 0.35, 0.31), smoothstep(0.02, 0.6, edge) * (1.0 - 0.8 * rub) * 0.55);   // (dirt that gathers just in from an edge)
			col = mix(col, base * vec3(1.1, 1.08, 1.02) + vec3(0.04, 0.035, 0.028) + 0.06 * (fib - 0.5), rub * 0.6);
			split *= UV2.y >= 1.0 ? 0.4 : 1.0;   // (a top's are filled and polished over)
			col = mix(col, vec3(0.085, 0.058, 0.042), split * 0.75);
			rough = 0.62 + 0.14 * por + 0.1 * (tone - 0.5) - 0.12 * rub;
			spec = 0.3;
			hh = -year * 0.0002 - por * 0.0003 + adze * 0.0008 - split * 0.0012 - has * (1.0 - smoothstep(0.8, 1.6, kr)) * 0.0005;
			if (UV2.y >= 1.0 && ln.y > 0.7) {      // years of tankards, knives and elbows
				vec2 p = lp.xz + 7.0;
				float ring = 0.0;
				for (int i = 0; i < 2; i++) {
					vec2 q = p + float(i) * 0.171;
					vec2 c = floor(q / 0.27);
					float h1 = h3(vec3(c, 3.0 + float(i)));
					vec2 cc = (c + 0.3 + 0.4 * vec2(h3(vec3(c, 5.0)), h3(vec3(c, 8.0)))) * 0.27;
					float d = abs(length(q - cc) - 0.036 - 0.009 * h1);
					ring = max(ring, step(0.5, h1) * (1.0 - smoothstep(0.001, 0.0045, d)) * smoothstep(0.42, 0.68, n3(vec3(q * 17.0, h1 * 9.0))));
				}
				float cut = 0.0;
				for (int i = 0; i < 2; i++) {
					float fi = float(i);
					vec2 d = vec2(cos(fi * 2.1 + 0.5), sin(fi * 2.1 + 0.5));
					float ac = dot(p, vec2(-d.y, d.x)) + 0.004 * sin(dot(p, d) * 11.0 + fi);
					cut = max(cut, line(fract(ac * 19.0 + fi * 0.37) - 0.5, 0.014 + w * 9.0) * smoothstep(0.76, 0.84, n3(vec3(dot(p, d) * 13.0, floor(ac * 19.0 + fi * 0.37) * 1.7, fi * 3.0 + 1.0))));
				}
				float elbow = smoothstep(0.3, 0.7, n3(vec3(p * 3.1, 2.0)));
				col *= mix(0.86, 1.1, elbow);
				col = mix(col, base * vec3(0.34, 0.26, 0.23), ring * 0.42);
				col = mix(col, base * vec3(0.42, 0.36, 0.32), cut * 0.32);
				rough = mix(rough, 0.46, 0.6 * elbow) + 0.1 * ring;
				hh = hh * 0.6 - cut * 0.0007;
			}
		}
	} else if (mode == 61) {               // hide over a box (u, v metres; alpha 0 where it is rubbed); UV2.y over 1: a strap (v -1..1 across it), stitched along both edges
		float s7 = fract(UV2.y) * 57.0;
		float gr = mix(0.5, n3(lp * 260.0 + s7), seen(260.0, w));
		float peb = mix(0.5, n3(lp * 105.0 + s7), seen(105.0, w));
		float big = fb(lp * 7.0 + s7);
		float vein = (1.0 - smoothstep(0.0, 0.3, abs(n3(lp * 150.0 + s7 + 5.0) - 0.5))) * seen(150.0, w) * smoothstep(0.35, 0.8, n3(lp * 9.0 + s7));
		float scr = smoothstep(0.7, 0.8, n3(vec3(lp.x * 16.0 + lp.z * 11.0, lp.y * 150.0 + lp.x * 40.0, lp.z * 20.0) + s7)) * smoothstep(0.55, 0.75, n3(lp * 5.0 + s7 + 4.0)) * seen(150.0, w);
		float rub = smoothstep(0.45, 1.0, 1.0 - al + 0.6 * (n3(lp * 52.0 + s7) - 0.5));
		vec3 base = COLOR.rgb;
		col *= 0.55 + 0.62 * big + 0.16 * peb + 0.08 * gr;
		col = mix(col, col * 0.7, vein * 0.3);
		col = mix(col, base * vec3(1.18, 1.2, 1.2) + vec3(0.07, 0.055, 0.04), max(rub * 0.5, scr * 0.4));
		rough = 0.5 + 0.14 * gr + 0.18 * rub - 0.16 * (big - 0.5);
		spec = 0.4;
		hh = gr * 0.0002 + peb * 0.0006 - vein * 0.0004 + big * 0.001;
		if (UV2.y >= 1.0) {
			float ed = abs(v);
			float st = line(ed - 0.74, 0.085) * smoothstep(0.14, 0.24, abs(fract(u * 105.0) - 0.5));
			float gv = line(ed - 0.74, 0.17);
			col = mix(col, base * 0.45, smoothstep(0.86, 0.99, ed) * 0.7 + gv * 0.35);
			col = mix(col, vec3(0.74, 0.62, 0.42), st * 0.85 * seen(60.0, w));
			hh += st * 0.0006 - gv * 0.0007;
		}
	} else if (mode == 62) {               // chased gold (u, v metres; alpha 0 burnished, 1 the matted ground); UV2.y over 1: a strap (v -1..1 across it) with a vine cut in it
		float s8 = fract(UV2.y) * 57.0;
		float mot = fb(lp * 24.0 + s8);
		float ham = n3(lp * 60.0 + s8);
		float gv = 0.0;
		float lift = 0.0;
		float punch = 0.0;
		if (UV2.y >= 1.0) {
			float hf = max(length(fwidth(UV)) * 1.2, 0.02);
			float k = u / 0.066;
			float c = floor(k);
			float f = k - c - 0.5;
			float sg = mod(c, 2.0) * 2.0 - 1.0;
			float stem = abs(v - 0.27 * sg * cos(f * 3.14159));
			vec2 p = vec2(f * 1.5, v + sg * 0.27);
			p = mat2(vec2(cos(0.5), sin(0.5) * sg), vec2(-sin(0.5) * sg, cos(0.5))) * p;
			float px = clamp(p.x / 0.62, -1.0, 1.0);
			float leaf = abs(p.y) - 0.27 * (1.0 - px * px) * (0.75 + 0.35 * px);
			gv = 1.0 - smoothstep(0.03, 0.03 + hf, abs(leaf));
			gv = max(gv, (1.0 - smoothstep(0.02, 0.02 + hf, abs(p.y))) * step(leaf, 0.0) * 0.8);
			gv = max(gv, (1.0 - smoothstep(0.03, 0.03 + hf, abs(stem - 0.03))) * step(0.0, leaf));
			gv = max(gv, 1.0 - smoothstep(0.02, 0.02 + hf, abs(abs(v) - 0.62)));
			lift = max(1.0 - smoothstep(-hf, 0.0, leaf), step(0.62, abs(v)));
			gv *= 1.0 - smoothstep(0.25, 0.7, hf);
			punch = (1.0 - lift) * step(abs(v), 0.62);
		} else {
			punch = 0.35 * al;
		}
		float dots = smoothstep(0.35, 0.75, n3(lp * 330.0 + s8)) * seen(330.0, w);
		col *= 0.84 + 0.3 * mot + 0.1 * ham;
		col *= mix(1.0, 0.7 + 0.25 * dots, punch);
		col = mix(col, vec3(0.3, 0.15, 0.045), gv * 0.75);
		col = mix(col, vec3(0.45, 0.25, 0.08), smoothstep(0.5, 0.8, fb(lp * 11.0 + s8 + 4.0)) * al * 0.3);
		col = mix(col, vec3(1.0, 0.86, 0.5), (1.0 - al) * 0.45);
		col *= mix(1.0, room(rv, 0.3), 0.5);
		metal = 0.35 * (1.0 - gv);
		rough = 0.3 + 0.16 * ham * al + 0.2 * punch + 0.3 * gv;
		spec = 0.6;
		hh = ham * 0.0007 * al - gv * 0.0012 + lift * 0.0007 + dots * punch * 0.0003;
	}
	if (mode == 75) {                      // timber out in the weather (u, v metres along and across; u about 100: a sawn end; alpha 0: an edge rubbed pale)
		if (u > 50.0) {
			vec2 q = UV - vec2(100.0, 0.0);
			float r = length(q) + 0.006 * n3(vec3(q * 30.0, sd));
			float a = atan(q.y, q.x) + sd;
			float yr = 0.5 + 0.5 * sin(r * 1050.0);
			float sp = fract(a * 0.7958 + 0.1 * n3(vec3(r * 40.0, sd, 1.0))) - 0.5;
			float star = (1.0 - smoothstep(0.0, 0.0016 + w, abs(sp) * r * 1.2566)) * smoothstep(0.075, 0.02, r) * step(0.35, h3(vec3(floor(a * 0.7958), sd, 2.0)));
			col *= 0.72 + 0.26 * yr * seen(170.0, w) + 0.2 * n3(vec3(q * 60.0, sd));
			col = mix(col, col * 0.25, star * 0.85);
			rough = 0.92;
		} else {
			float big = fb(vec3(u * 1.6, v * 5.0, sd));
			float fib = n3(vec3(u * 6.0, v * 330.0, sd));
			float sv = seen(330.0, w);
			// a knot here and there, the grain running round it
			vec2 kc = vec2(floor(u / 0.55 + h3(vec3(sd, 1.0, 2.0))), floor(v / 0.17));
			vec2 kp = vec2((kc.x + 0.3 + 0.4 * h3(vec3(kc, sd)) - h3(vec3(sd, 1.0, 2.0))) * 0.55, (kc.y + 0.3 + 0.4 * h3(vec3(kc, sd + 5.0))) * 0.17);
			float kd = length((UV - kp) * vec2(0.6, 1.0));
			float has = step(0.6, h3(vec3(kc, sd + 9.0)));
			float f = v * 58.0 + 4.5 * n3(vec3(u * 0.9, v * 7.0, sd)) + 1.2 * n3(vec3(u * 3.1, v * 19.0, sd + 3.0)) + has * 3.0 * exp(-kd * kd / 0.0009);
			float yr = pow(0.5 + 0.5 * sin(f * 6.28318), 2.5) * (1.0 - smoothstep(0.25, 0.8, w * 90.0));
			col *= 0.76 + 0.42 * big + 0.22 * (fib - 0.5) * sv;
			col = mix(col, col * vec3(0.6, 0.48, 0.38), yr * 0.55);
			// weathered silver in patches, and the edges rubbed
			float gone = smoothstep(0.42, 0.72, fb(vec3(u * 2.3 + 5.0, v * 9.0, sd + 9.0)));
			col = mix(col, vec3(dot(col, vec3(0.35, 0.45, 0.2))) * 1.12 + 0.02, gone * 0.3);
			float rub = (1.0 - smoothstep(0.1, 0.75, al)) * smoothstep(0.25, 0.6, n3(vec3(u * 21.0, v * 60.0, sd)) + 0.15);
			col = mix(col, col * 1.2 + 0.025, rub * 0.7);
			col = mix(col, vec3(0.17, 0.095, 0.05), has * smoothstep(0.0125, 0.006, kd) * 0.8);
			float ck = check75(UV, sd, w);
			col = mix(col, col * 0.16, ck * 0.92);
			float e = max(0.0008, w * 0.7);
			float h0 = timber75(UV, sd, w);
			N = tip75(N, VERTEX, UV, vec2(timber75(UV + vec2(e, 0.0), sd, w) - h0, timber75(UV + vec2(0.0, e), sd, w) - h0) / e);
			NORMAL = N;
			rough = 0.84;
		}
		spec = 0.2;
	} else if (mode == 76) {               // a rubbish bag's plastic (u once round, v foot to neck; alpha: how far it is stretched)
		float e = max(0.0014, w * 0.5);
		float h0 = film76(UV, sd, w);
		N = tip75(N, VERTEX, UV, vec2(film76(UV + vec2(e, 0.0), sd, w) - h0, film76(UV + vec2(0.0, e), sd, w) - h0) / e);
		NORMAL = N;
		vec3 r2 = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, N), 0.0)).xyz);
		float sheen = smoothstep(0.7, 1.4, room(r2, 0.12));
		float pale = smoothstep(0.3, 0.7, col.g);
		float rim = pow(1.0 - clamp(dot(N, VIEW), 0.0, 1.0), 3.0);
		col *= 0.78 + 0.3 * n3(vec3(cy.xy * 2.0, v * 4.0) + sd);
		col *= 1.0 + 9.0 * h0 * (4.0 + 0.5 * pale);
		col += vec3(0.27, 0.29, 0.33) * (sheen * 0.85 + rim * 0.5) * mix(1.0, 0.3, pale);
		rough = mix(0.32, 0.25, al);
		spec = 0.55;
		back = col * 0.35 * pale;
	} else if (mode == 78) {               // knitted wool (u, v metres across and along the stitches' columns)
		float e = max(0.0005, w * 0.6);
		float h0 = knit78(UV, w);
		N = tip75(N, VERTEX, UV, vec2(knit78(UV + vec2(e, 0.0), w) - h0, knit78(UV + vec2(0.0, e), w) - h0) * 0.0017 / e);
		NORMAL = N;
		float fuzz = n3(lp * 420.0 + sd) * seen(420.0, w);
		col *= 0.5 + 0.62 * h0 + 0.12 * fuzz + 0.1 * n3(lp * 24.0 + sd);
		col += COLOR.rgb * 0.16 * fres;
		rough = 0.97;
		spec = 0.1;
	} else if (mode == 79) {               // stalks or hairs lying side by side (u, v metres along and across; alpha 1 straw, 0 a coconut's fibre)
		float pv = length(vec2(dFdx(v), dFdy(v))) + 1e-6;
		float wide = mix(0.0015, 0.0036, al);
		vec2 h0 = stalk79(UV, sd, al, pv);
		float e = max(wide * 0.18, pv * 0.6);
		float eu = max(0.004, length(vec2(dFdx(u), dFdy(u))) * 0.6);
		float tall = wide * mix(0.55, 0.42, al);
		N = tip75(N, VERTEX, UV, vec2(stalk79(UV + vec2(eu, 0.0), sd, al, pv).x - h0.x, 0.0) * tall / eu + vec2(0.0, stalk79(UV + vec2(0.0, e), sd, al, pv).x - h0.x) * tall / e);
		NORMAL = N;
		float mat_ = n3(vec3(u * mix(24.0, 5.0, al), v * mix(105.0, 60.0, al), sd + 7.0));   // (stalks that lie together)
		col *= mix(0.42, 0.62, al) + mix(0.62, 0.42, al) * h0.x;
		col *= mix(0.72, 0.84, al) + mix(0.56, 0.32, al) * h0.y;
		col *= mix(0.62, 0.86, al) + mix(0.76, 0.28, al) * mat_;
		col = mix(col, col * vec3(0.9, 0.98, 0.72), al * step(0.86, h0.y) * 0.6);
		rough = mix(0.96, 0.66, al);
		spec = mix(0.12, 0.35, al);
	} else if (mode == 77) {               // a country loaf (u, v metres out from its crown, u over 5: a long loaf, no rings; alpha 1 floured crust, 0.6 bare, 0 torn crumb)
		float r = length(UV);
		float cr = smoothstep(0.15, 0.5, al);
		float big = fb(vec3(UV * 13.0, sd));
		float blis = smoothstep(0.66, 0.88, n3(vec3(UV * 205.0, sd))) * seen(205.0, w);
		float crack = (1.0 - smoothstep(0.0, 0.055, abs(n3(vec3(UV * 40.0 + 1.5 * n3(vec3(UV * 30.0, sd)), sd + 3.0)) - 0.5))) * seen(60.0, w);
		vec3 crust = col * (0.7 + 0.52 * big);
		crust = mix(crust, crust * 1.3 + 0.03, blis * 0.55);
		crust = mix(crust, crust * 0.5, crack * 0.16);
		float ring = smoothstep(0.12, 0.95, 0.5 + 0.5 * cos((r + 0.009 * (n3(vec3(UV * 17.0, sd)) - 0.5)) / 0.0215 * 6.28318) + 0.3 * (n3(vec3(UV * 45.0, sd + 8.0)) - 0.5));
		if (u > 5.0) { ring = 0.25 + 0.5 * n3(vec3(UV * vec2(9.0, 45.0), sd + 8.0)); }
		float pat = smoothstep(0.3, 0.66, fb(vec3(UV * 8.0, sd + 5.0)));
		float dust = mix(0.72, 1.0, n3(vec3(UV * 430.0, sd))) * (0.75 + 0.35 * n3(vec3(UV * 120.0, sd + 1.0)));
		float fl = clamp((ring * (0.05 + 0.52 * pat) + 0.24 * pat) * dust, 0.0, 0.92) * smoothstep(0.68, 0.97, al);
		crust = mix(crust, vec3(0.95, 0.92, 0.85), fl);
		float hole = smoothstep(0.55, 0.75, n3(vec3(UV * 62.0, sd + 4.0))) * seen(62.0, w) + 0.6 * smoothstep(0.55, 0.75, n3(vec3(UV * 150.0, sd + 6.0))) * seen(150.0, w);
		vec3 crumb = col * (0.84 + 0.24 * big) * mix(vec3(1.0), vec3(0.74, 0.58, 0.4), clamp(hole, 0.0, 1.0) * 0.8);
		col = mix(crumb, crust, cr);
		float e = max(0.0007, w * 0.7);
		float h0 = loaf77(UV, sd, cr, w);
		N = tip75(N, VERTEX, UV, vec2(loaf77(UV + vec2(e, 0.0), sd, cr, w) - h0, loaf77(UV + vec2(0.0, e), sd, cr, w) - h0) / e);
		NORMAL = N;
		rough = mix(0.95, mix(0.5, 0.95, fl), cr);
		spec = mix(0.12, 0.4 * (1.0 - fl), cr);
		glow = col * 0.02 * (1.0 - cr);
	}
	// ---- 100-104: the tropical fruit (tropical_fruit.gd)
	if (mode == 100) {                     // a banana's skin (u once round, its five edges at 0, 0.2...; v stalk to flower end; alpha: how ripe. A seed 2 higher: the one with a ruler on it)
		float edge = abs(fract(u * 5.0) - 0.5) * 2.0;
		float big = n3(vec3(cy.xy * 1.1, v * 3.0) + sd);
		float lon = n3(vec3(cy.xy * 13.0, v * 2.4) + sd);
		float fine = n3(vec3(cy.xy * 34.0, v * 9.0) + sd);
		col *= 0.88 + 0.13 * big + 0.09 * lon + 0.05 * fine;
		float ends = max(smoothstep(0.2, 0.05, v), smoothstep(0.88, 0.985, v));
		col = mix(col, vec3(0.56, 0.62, 0.17) * (0.85 + 0.2 * lon), ends * mix(0.55, 0.7, big));
		col = mix(col, col * mix(vec3(0.8, 0.88, 0.7), vec3(0.82, 0.68, 0.45), al), smoothstep(0.8, 1.0, edge) * 0.5);
		float dash = n3(vec3(cy.xy * 11.0, v * 17.0) + sd * 1.7);
		float small = n3(vec3(cy.xy * 27.0, v * 44.0) + sd);
		float fleck = max(smoothstep(0.76, 0.86, dash) * (0.4 + 0.5 * fine), 0.6 * smoothstep(0.8, 0.87, small)) * al;
		fleck = max(fleck, 0.75 * al * smoothstep(0.9, 1.0, edge) * smoothstep(0.52, 0.7, n3(vec3(floor(u * 5.0 + 0.5) * 3.0, v * 26.0, sd))));
		col = mix(col, vec3(0.42, 0.24, 0.09), fleck * 0.75);
		float stalk = smoothstep(0.045, 0.0, v);
		col = mix(col, vec3(0.4, 0.33, 0.13) * (0.7 + 0.5 * lon), stalk * 0.85);
		float tip = smoothstep(0.958, 0.982, v + 0.012 * (lon - 0.5));
		col = mix(col, vec3(0.12, 0.085, 0.05) * (0.7 + 0.7 * fine), tip);
		rough = 0.4 + 0.12 * lon + 0.3 * tip + 0.2 * fleck;
		spec = 0.42;
		glow = COLOR.rgb * (0.015 + 0.05 * fres) * (1.0 - tip);
		hh = lon * 0.0003 - fleck * 0.0002;
		if (UV2.y > 1.5) {                 // (the sticker: paper, its marks and its letters, drawn on the skin so that nothing lies in one plane with it)
			vec2 q = vec2((v - 0.5) * 205.0, (fract(u + 0.25) - 0.5) * 112.0);
			vec2 c = abs(q) - vec2(40.0, 13.0) + 3.5;
			float d = length(max(c, vec2(0.0))) + min(max(c.x, c.y), 0.0) - 3.5;
			float mm = length(fwidth(q)) * 0.7 + 1e-4;
			float on = 1.0 - smoothstep(-mm * 0.5, mm * 0.5, d);
			float ink = 0.0;
			for (int i = 0; i < 9; i++) {
				ink += ruler100(q + (vec2(float(i % 3), float(i / 3)) - 1.0) * mm * 0.33) / 9.0;
			}
			vec3 paper = vec3(0.965, 0.955, 0.915) * (0.95 + 0.06 * fine);
			paper = mix(paper, vec3(0.13, 0.13, 0.15), ink);
			paper = mix(paper, vec3(0.78, 0.2, 0.13), 1.0 - smoothstep(0.35 * 0.5, 0.35 * 0.5 + mm * 0.7, abs(d + 1.1)));
			col = mix(col * (1.0 - 0.35 * smoothstep(1.6, 0.0, d)), paper, on);
			rough = mix(rough, 0.55, on);
			hh = mix(hh, 0.0002, on);
			glow *= 1.0 - on;
		}
	} else if (mode == 101) {              // a coconut in its husk (u once round, v flower end to stalk; alpha 1 green and waxy, 0 dry and brown)
		float big = fb(vec3(cy.xy * 1.2, v * 1.9) + sd);
		float lon = n3(vec3(cy.xy * 17.0, v * 1.8) + sd);
		float hair = n3(vec3(cy.xy * 62.0, v * 3.6) + sd) * seen(180.0, w) + 0.5 * (1.0 - seen(180.0, w));
		float speck = smoothstep(0.7, 0.86, n3(lp * 330.0 + sd)) * seen(330.0, w);
		vec3 wax = col * (0.76 + 0.34 * big + 0.12 * lon);
		wax = mix(wax, vec3(0.78, 0.76, 0.3) * (0.8 + 0.3 * lon), smoothstep(0.46, 0.75, big + 0.35 * smoothstep(0.55, 1.0, v)) * 0.6);
		wax = mix(wax, wax * 1.18 + 0.03, speck * 0.5);
		float scar = smoothstep(0.62, 0.8, fb(vec3(cy.xy * 3.3, v * 7.5) + sd * 1.3) * 0.7 + 0.3 * n3(vec3(cy.xy * 13.0, v * 25.0) + sd));   // (rubbed on its neighbors: brown, corky)
		wax = mix(wax, vec3(0.5, 0.39, 0.2) * (0.7 + 0.5 * hair), scar * 0.7);
		wax = mix(wax, vec3(0.33, 0.24, 0.12), smoothstep(0.03, 0.0, v) * 0.8);
		vec3 dry = col * (0.5 + 0.5 * hair + 0.42 * big);
		dry = mix(dry, vec3(0.6, 0.55, 0.47) * (0.6 + 0.5 * hair), smoothstep(0.42, 0.68, n3(vec3(cy.xy * 1.9, v * 2.6) + sd + 9.0)) * 0.55);
		float split = smoothstep(0.76, 0.84, n3(vec3(cy.xy * 21.0, v * 2.1) + sd + 4.0));
		dry = mix(dry, dry * 0.4, split * 0.8);
		col = mix(dry, wax, al);
		rough = mix(0.88, 0.34 + 0.3 * scar + 0.1 * lon, al);
		spec = mix(0.15, 0.45, al);
		glow = COLOR.rgb * 0.05 * fres * al;
		hh = mix(hair * 0.0011 - split * 0.0016, lon * 0.0004 - scar * 0.0004, al) + big * 0.002;
	} else if (mode == 102) {              // u once round, v flower end to stalk. alpha 1: a watermelon's rind; 0: a mango's skin
		if (al > 0.5) {
			float jag = (n3(vec3(cy.xy * 2.2, v * 15.0) + sd) - 0.5) * 0.62 + (n3(vec3(cy.xy * 6.0, v * 43.0) + sd) - 0.5) * 0.4;
			float s = abs(fract(u * 11.0 + jag * smoothstep(0.0, 0.14, v) * smoothstep(1.0, 0.86, v)) - 0.5) * 2.0;
			float vein = 1.0 - smoothstep(0.0, 0.13, abs(n3(vec3(cy.xy * 9.0, v * 31.0) + sd) - 0.5));
			float wide = 0.44 + 0.16 * n3(vec3(floor(u * 11.0 + 0.5), v * 4.0, sd));
			float pale = smoothstep(wide - 0.09, wide + 0.12, s);
			vec3 light = vec3(0.6, 0.72, 0.36) * (0.86 + 0.24 * n3(vec3(cy.xy * 5.0, v * 9.0) + sd));
			vec3 dark = col * (0.8 + 0.4 * n3(vec3(cy.xy * 4.0, v * 12.0) + sd + 3.0));
			col = mix(dark, light, pale);
			col = mix(col, mix(col, dark * 1.5, 0.6), vein * (0.25 + 0.55 * pale));
			float lay = smoothstep(0.62, 0.9, -ln.y + 0.24 * (n3(vec3(cy.xy * 5.0, v * 7.0) + sd) - 0.5));   // (where it lay on the ground: cream)
			col = mix(col, vec3(0.86, 0.79, 0.46), lay * 0.85);
			float pole = max(smoothstep(0.035, 0.0, v), smoothstep(0.965, 1.0, v));
			col = mix(col, vec3(0.5, 0.45, 0.22), pole * 0.8);
			rough = 0.27 + 0.1 * vein + 0.35 * pole;
			spec = 0.5;
			hh = pale * 0.0003 + n3(lp * 26.0 + sd) * 0.0011;
		} else {
			float big = fb(vec3(cy.xy * 1.1, v * 1.5) + sd);
			float side = cy.x * 0.42 + (v - 0.5) * 0.55 + (big - 0.5) * 1.1;                // (the side the sun had, up by the stalk)
			vec3 green = vec3(0.42, 0.52, 0.17);
			vec3 gold = vec3(0.95, 0.67, 0.15);
			vec3 red = vec3(0.79, 0.17, 0.1);
			col *= mix(green, gold, smoothstep(-0.52, -0.1, side));
			col = mix(col, COLOR.rgb * vec3(0.93, 0.42, 0.13), smoothstep(-0.02, 0.28, side));
			col = mix(col, COLOR.rgb * red * (0.85 + 0.25 * big), smoothstep(0.2, 0.62, side));
			vec3 g = lp * 210.0 + sd;                                                       // (pale lenticels all over it)
			vec3 c = floor(g);
			float dot_ = 1.0 - smoothstep(0.12, 0.3, length(fract(g) - 0.5 - 0.4 * (vec3(h3(c), h3(c + 5.0), h3(c + 9.0)) - 0.5)));
			col = mix(col, vec3(0.97, 0.84, 0.5), dot_ * step(0.5, h3(c + 2.0)) * seen(210.0, w) * 0.6);
			float mark = smoothstep(0.8, 0.88, n3(vec3(cy.xy * 9.0, v * 14.0) + sd * 2.0));
			col = mix(col, vec3(0.38, 0.23, 0.1), mark * 0.5);
			col = mix(col, vec3(0.36, 0.27, 0.12), smoothstep(0.97, 0.995, v) * 0.85);
			rough = 0.32 + 0.14 * big + 0.2 * mark;
			spec = 0.45;
			glow = col * (0.02 + 0.08 * fres);
			hh = big * 0.0008;
		}
	} else if (mode == 103) {              // a pineapple's eyes (u, v -1..1 across one from groove to groove; v 5 and up: a dry bract, 5 its root, 6 its tip)
		if (v > 4.0) {
			col *= 0.75 + 0.4 * n3(vec3(u * 22.0, v * 5.0, sd)) + 0.25 * (v - 5.0);
			rough = 0.85;
			spec = 0.15;
		} else {
			float m = max(abs(u), abs(v));
			float r = length(UV);
			float a = atan(v, u);
			float wrk = n3(vec3(cos(a) * 5.0, sin(a) * 5.0, r * 1.7 + sd));
			float ray = n3(vec3(cos(a) * 15.0, sin(a) * 15.0, r * 1.2 + sd));
			vec3 plate = col * (0.72 + 0.3 * wrk + 0.22 * ray);
			plate = mix(plate, plate * vec3(1.16, 1.1, 0.82) + 0.03, smoothstep(0.35, 0.62, r) * smoothstep(0.9, 0.7, r));
			vec3 bract = vec3(0.53, 0.43, 0.28) * (0.62 + 0.55 * ray);
			plate = mix(plate, bract, smoothstep(0.5, 0.26, r + 0.16 * (wrk - 0.5)));
			float groove = smoothstep(0.72, 0.99, m + 0.06 * (wrk - 0.5));
			col = mix(plate, vec3(0.2, 0.17, 0.07) * (0.7 + 0.6 * wrk), groove * 0.9);
			rough = 0.5 + 0.3 * groove + 0.2 * smoothstep(0.5, 0.3, r);
			spec = 0.35;
			hh = (ray * 0.0004 + wrk * 0.0008) * seen(60.0, w);
		}
	} else if (mode == 104) {              // what is inside. alpha 1 watermelon and 0.25 mango (uv: the middle 0, the rind 1); 0.75 coconut meat and 0.5 husk cut across (u round, v out: 0..1); 0 banana (uv as the melon's)
		if (al > 0.9) {
			float r = length(UV);
			float grain = n3(vec3(UV * 46.0, sd)) * 0.6 + n3(vec3(UV * 105.0, sd + 3.0)) * 0.4;
			float heart = smoothstep(0.42, 0.05, r + 0.12 * (n3(vec3(UV * 4.0, sd)) - 0.5));
			vec3 pips = pips104(UV, sd) * step(r, 0.86);
			vec3 flesh = col * (0.84 + 0.26 * grain);
			flesh = mix(flesh, vec3(0.98, 0.47, 0.42) * (0.9 + 0.16 * grain), heart * 0.55);
			flesh = mix(flesh, vec3(0.99, 0.55, 0.5), pips.y * 0.32);
			float rr = r + 0.012 * (n3(vec3(UV * 9.0, sd)) - 0.5);
			flesh = mix(flesh, vec3(0.97, 0.62, 0.56), smoothstep(0.78, 0.87, rr));
			flesh = mix(flesh, vec3(0.93, 0.95, 0.8), smoothstep(0.855, 0.9, rr));
			flesh = mix(flesh, vec3(0.67, 0.79, 0.43), smoothstep(0.925, 0.965, rr));
			flesh = mix(flesh, vec3(0.13, 0.27, 0.1), smoothstep(0.972, 0.985, rr));
			float white = step(0.8, h3(vec3(floor(atan(v, u) * 5.0), 2.0, sd)));
			vec3 pip = mix(vec3(0.085, 0.06, 0.05), vec3(0.92, 0.84, 0.66), white) + vec3(0.2) * pips.z * (1.0 - white);
			col = mix(flesh, pip, pips.x);
			rough = mix(0.24 + 0.2 * grain, 0.16, pips.x);
			spec = 0.55;
			glow = col * 0.05 * (1.0 - pips.x);
			hh = grain * 0.0006 * seen(200.0, w) + pips.x * 0.0009;
		} else if (al > 0.6) {
			float big = n3(lp * 19.0 + sd);
			col *= 0.94 + 0.07 * big;
			col = mix(col, vec3(0.42, 0.25, 0.13), smoothstep(0.93, 0.985, v));      // (the thin brown skin between it and the shell)
			rough = 0.3 + 0.15 * big;
			spec = 0.5;
			glow = col * 0.07;
			back = col * 0.3;
		} else if (al > 0.4) {
			float hair = n3(vec3(cy.xy * 46.0, v * 3.0) + sd);
			float ring = n3(vec3(cy.xy * 9.0, v * 14.0) + sd);
			col *= 0.62 + 0.38 * hair + 0.24 * ring;
			col = mix(col, vec3(0.34, 0.2, 0.1), smoothstep(0.1, 0.0, v) * 0.7);
			rough = 0.9;
			spec = 0.12;
			hh = hair * 0.0012;
		} else if (al > 0.1) {
			float r = length(UV);
			float th = n3(vec3(UV * vec2(5.0, 34.0), sd));
			col *= 0.88 + 0.18 * th + 0.06 * n3(lp * 160.0);
			col = mix(col, vec3(0.99, 0.79, 0.3), smoothstep(0.75, 0.97, r) * 0.6);
			rough = 0.24;
			spec = 0.55;
			glow = col * (0.05 + 0.06 * fres);
			hh = th * 0.0004;
		} else {
			float th = n3(vec3(cy.xy * 9.0, v * 3.0) + sd);
			col *= 0.9 + 0.12 * th;
			rough = 0.62;
			spec = 0.3;
			glow = col * 0.05;
			back = col * 0.2;
			hh = th * 0.0006;
		}
	}
	// ---- 80-84: the home furniture (finish_home.gd)
	if (mode == 80) {                      // cabinet wood, waxed. u metres along the grain, v metres across it. u under -50: a sawn end; v over 50: turned, u once round it. alpha 0: an edge rubbed pale
		float along = u;
		float across = v;
		float deep = 0.0;
		float endg = 0.0;
		if (v > 50.0) {
			along = v - 100.0;
			across = cy.x * 0.021;
			deep = cy.y * 0.021;
		} else if (u < -50.0) {
			endg = 1.0;
			along = 0.0;
			across = v;
			deep = u + 100.0;
		}
		vec3 at = vec3(along, across, deep);
		// a board sawn from beside the heart: the year rings come up through its face in long arches
		float heart = (h3(vec3(sd, 3.0, 1.0)) - 0.5) * 0.16;
		float below = 0.030 + 0.05 * h3(vec3(sd, 7.0, 2.0)) + 0.055 * (n3(vec3(along * 1.7 + sd, 0.5, sd)) - 0.35) + deep;
		float wav = (n3(vec3(along * 4.0, across * 17.0, sd)) - 0.5) * 0.010;
		float ring = length(vec2(across - heart + wav, below)) * 135.0;
		ring += 2.4 * n3(vec3(ring * 0.42, sd, 4.0));   // (fat years and lean ones)
		float yr = fract(ring);
		float late = smoothstep(0.25, 0.92, yr) * (1.0 - smoothstep(0.92, 1.0, yr));
		float kr = seen(135.0, w);
		late = mix(0.36, late, kr);
		float fib = n3(vec3(along * 11.0, across * 520.0, deep * 520.0 + sd)) * seen(520.0, w) + 0.5 * (1.0 - seen(520.0, w));
		float por = smoothstep(0.66, 0.8, n3(vec3(along * 42.0, across * 900.0, deep * 900.0 + sd))) * (1.0 - late) * seen(700.0, w) * (1.0 - endg);
		float tone = h3(vec3(sd, 11.0, 5.0)) - 0.5;
		float cloud = fb(vec3(along * 2.2, across * 7.0, sd + deep * 7.0)) - 0.5;
		float edge = 1.0 - al;
		col *= 1.12 + 0.16 * tone + 0.26 * cloud;
		col *= mix(vec3(1.0), vec3(1.05, 0.99, 0.9), tone + 0.5);
		col = mix(col, col * vec3(0.66, 0.55, 0.46), late * 0.52);
		col *= 0.93 + 0.14 * fib;
		col = mix(col, col * vec3(0.5, 0.42, 0.36), por * 0.6);
		col = mix(col, col * vec3(0.68, 0.6, 0.54), endg * 0.7);
		// handled for years: paler along its edges, in patches, the wax gone from them
		float rub = edge * smoothstep(0.25, 0.7, n3(vec3(along * 9.0, across * 9.0, deep * 9.0) + sd * 2.0) + 0.3 * edge);
		col = mix(col, col * 1.3 + vec3(0.05, 0.036, 0.02), rub * 0.6);
		float paint = step(1.5, UV2.y);   // (the seed 2 higher: a painted board, brushed on, rubbed through to the wood at its edges)
		if (paint > 0.5) {
			float brush = n3(vec3(along * 14.0, across * 420.0, deep * 420.0 + sd)) * seen(420.0, w) + 0.5 * (1.0 - seen(420.0, w));
			float through = smoothstep(0.5, 0.62, n3(vec3(along * 34.0, across * 120.0, deep * 120.0) + sd) * 0.48 + 0.4 * edge);
			vec3 coat = COLOR.rgb * (0.93 + 0.08 * brush + 0.09 * (cloud + 0.5));
			col = mix(coat, vec3(0.5, 0.33, 0.19) * (0.8 + 0.4 * fib), through * 0.85);
			late *= 0.25;
			por *= 0.2;
		}
		col *= mix(1.0, room(rv, 0.55), 0.16);
		rough = 0.4 + 0.16 * late + 0.16 * por + 0.2 * rub + 0.12 * cloud;
		spec = 0.42;
		hh = late * 0.00022 - por * 0.0003 + fib * 0.00008;
	} else if (mode == 81 || mode == 82) { // upholstery (u, v metres). 81 plain, heathered; 82 a figure woven into it (alpha 1: lattice and flowers, 0: chevrons)
		float f = 1050.0;
		float k = seen(f / 6.28318, w);
		float wu = sin(u * f);
		float wv = sin(v * f);
		float over = wu * wv;
		float ya = n3(vec3(floor(u * f / 3.14159), v * 26.0, sd));
		float yb = n3(vec3(floor(v * f / 3.14159) + 40.0, u * 26.0, sd + 4.0));
		float yarn = mix(0.5, over > 0.0 ? ya : yb, k);
		float slub = n3(vec3(u * 9.0, v * 120.0, sd)) * 0.5 + n3(vec3(u * 120.0, v * 9.0, sd + 5.0)) * 0.5;
		float use = fb(lp * 6.0 + sd);
		float fig = 0.0;
		if (mode == 82) {
			if (al > 0.5) {
				vec2 q = vec2(u, v) / 0.086;
				float L = cos(q.x * 6.28318) + cos(q.y * 6.28318);
				float aw = fwidth(L) + 0.02;
				fig = 1.0 - smoothstep(0.13, 0.13 + aw, abs(L));
				fig = max(fig, 1.0 - smoothstep(0.05, 0.05 + aw, abs(abs(L) - 0.46)));
				vec2 c1 = fract(q + 0.5) - 0.5;
				vec2 c2 = fract(q) - 0.5;
				float r1 = length(c1);
				float a1 = atan(c1.y, c1.x);
				float rw = fwidth(q.x) + 0.012;
				float pet = 0.1 + 0.085 * abs(cos(a1 * 2.0));
				fig = max(fig, (1.0 - smoothstep(pet, pet + rw, r1)) * smoothstep(0.028, 0.028 + rw, r1));
				float r2 = length(c2);
				float a2 = atan(c2.y, c2.x);
				float pt2 = 0.06 + 0.06 * abs(cos(a2 * 2.0 + 0.785));
				fig = max(fig, 1.0 - smoothstep(pt2, pt2 + rw, r2));
			} else {
				float zig = abs(fract(u / 0.052) - 0.5) * 0.052;
				float bd = abs(fract((v + zig * 1.15) / 0.034) - 0.5) * 2.0;
				float aw = fwidth(v / 0.034) * 2.0 + 0.05;
				fig = smoothstep(0.5 - aw, 0.5 + aw, bd);
			}
			fig *= 1.0 - smoothstep(0.004, 0.02, w);
			col = mix(col * 0.84, min(col * 1.1 + 0.05, vec3(1.0)), fig);
		}
		col *= 0.62 + 0.28 * yarn + 0.14 * slub + 0.16 * use + 0.13 * over * k * (1.0 - 0.5 * fig);
		col *= mix(1.0, 0.86 + 0.14 * smoothstep(-0.9, 0.1, over), k);
		col += col * fres * (0.24 + 0.2 * fig);   // (the nap catches the light side on)
		rough = 0.93 - 0.32 * fig;
		spec = 0.14 + 0.16 * fig;
		hh = (over * 0.00042 + (yarn - 0.5) * 0.0004) * k + use * 0.0012 + fig * 0.0006;
	} else if (mode == 83) {               // rugs. v under 50: knotted pile, uv into its sheet (a pixel a knot). over: a plaited band, u plaits along it, v - 100 across it (-1 to 1)
		float kf = seen(420.0, w);
		float fuzz = mix(0.5, n3(lp * vec3(900.0, 300.0, 900.0)) * 0.6 + n3(lp * 420.0 + 9.0) * 0.4, kf);
		float trod = fb(lp * 5.0 + sd);
		float deep = 0.0;
		if (v < 50.0) {
			vec2 n = vec2(textureSize(sheet, 0));
			vec2 p = UV * n;
			vec2 pw = fwidth(p) + 0.001;
			vec2 q = floor(p - 0.5);
			vec2 t = clamp((p - q - 1.0) / max(pw, vec2(0.22)) + 0.5, 0.0, 1.0);   // (each knot its own, however near)
			col *= textureGrad(sheet, (q + 0.5 + t) / n, dFdx(UV), dFdy(UV)).rgb;
			float near = 1.0 - smoothstep(0.3, 0.9, max(pw.x, pw.y));
			vec2 c = fract(p) - 0.5;
			deep = smoothstep(0.32, 0.68, length(c)) * near;
			float own = mix(0.5, h3(vec3(floor(p), 3.0)), near);
			float lot = n3(vec3(p.x * 0.11, 0.5, sd)) * 0.7 + n3(vec3(p.x * 0.5, 4.5, sd)) * 0.3;   // (each batch of yarn dyed a little differently)
			col *= 0.91 + 0.16 * lot + 0.12 * (own - 0.5);
			hh = -deep * 0.0016 + own * 0.0007 * near;
		} else {
			float x = v - 100.0;
			float best = -1.0;
			float who = 0.0;
			float side = 0.0;
			for (int i = 0; i < 3; i++) {
				float t = (u + float(i) / 3.0) * 6.28318;
				float d = (x - 0.52 * sin(t)) / 0.5;
				float z = 0.42 * sin(t * 2.0) + sqrt(max(1.0 - d * d, 0.0)) * 0.6;
				if (abs(d) < 1.0 && z > best) { best = z; who = float(i); side = d; }
			}
			float kp = seen(30.0, w);
			deep = mix(0.35, 1.0 - smoothstep(-0.35, 0.55, best), kp);
			float ply = sin(side * 15.0 + u * 38.0);   // (each strand a twisted rag)
			col *= mix(1.0, who < 0.5 ? 0.86 : (who < 1.5 ? 1.0 : 1.15), kp) * (0.97 + 0.07 * ply * seen(160.0, w));
			hh = (best * 0.0042 + ply * 0.0003 * seen(160.0, w)) * kp;
		}
		col *= (0.8 + 0.24 * fuzz + 0.18 * trod) * (1.0 - 0.45 * deep);
		col += col * fres * 0.3;               // (the wool catches the light side on)
		hh += fuzz * 0.0009 * kf + trod * 0.0012;
		rough = 0.95;
		spec = 0.12;
	} else if (mode == 84) {               // carved and gilded wood (u metres along the rail, v metres across it). alpha: 0 plain, 0.35 a twisted rope, 0.65 a string of pearls, 1 a run of leaves
		float rel = 0.6;
		float vv = v;
		if (al > 0.2) {
			// (v is -1..1 across an ornament's own band)
			float aw = fwidth(u) * 60.0;
			if (al < 0.5) {
				float t = fract(u / 0.022 + v * 0.36);
				rel = sqrt(max(sin(t * 3.14159), 0.0));
			} else if (al < 0.8) {
				vec2 q = vec2((fract(u / 0.0165) - 0.5) * 2.0, v);
				rel = sqrt(max(1.0 - dot(q, q) * 1.15, 0.0));
			} else {
				float t = u / 0.046;
				float c = fract(t) - 0.5;
				float half_w = mix(0.42, 0.06, smoothstep(-0.6, 1.0, v)) + 0.05 * sin(v * 9.0);
				float leaf = 1.0 - smoothstep(half_w - 0.07, half_w + 0.03, abs(c));
				float vein = 1.0 - smoothstep(0.01, 0.05, abs(c));
				float ribs = 0.5 + 0.5 * sin((v * 2.2 - abs(c) * 5.0) * 6.28318);
				float dart = (1.0 - smoothstep(0.03, 0.09, 0.5 - abs(c))) * smoothstep(-0.2, 0.7, v);
				rel = max(leaf * (0.62 + 0.25 * ribs + 0.2 * vein), dart * 0.7);
			}
			rel = mix(rel, 0.6, smoothstep(0.35, 1.1, aw * 0.75));
		}
		float mot = n3(lp * 60.0 + sd);
		float big = fb(lp * 13.0 + sd);
		// leaf over red clay, rubbed through on the high places; old varnish sitting in the low ones
		float worn = smoothstep(0.66, 0.84, big + 0.16 * (rel - 0.6) + 0.10 * (mot - 0.5));
		col *= mix(0.6, 1.16, smoothstep(0.12, 0.92, rel)) * (0.9 + 0.16 * mot);
		col = mix(col, vec3(0.33, 0.18, 0.06), smoothstep(0.42, 0.06, rel) * 0.62);
		col = mix(col, vec3(0.50, 0.17, 0.09) * (0.8 + 0.4 * mot), worn * 0.5);
		col *= mix(1.0, room(rv, 0.3), 0.42 * (1.0 - worn));
		metal = 0.35 * (1.0 - worn);
		rough = mix(0.3 + 0.16 * mot, 0.7, worn);
		spec = 0.6;
		hh = rel * 0.0034 * step(0.2, al) + mot * 0.00025 + big * 0.0006;
	} else if (mode == 150) {              // limewash on trowelled plaster (u, v metres along the wall and up it; UV2.x how high the wall is; alpha 0: a rubbed corner)
		vec2 q = UV + vec2(sd * 3.0, 0.0);
		float e = max(0.0012, w * 0.7);
		float h0 = lime150(q, sd, w);
		vec2 g = vec2(lime150(q + vec2(e, 0.0), sd, w) - h0, lime150(q + vec2(0.0, e), sd, w) - h0) / e;
		N = tip75(N, VERTEX, UV, g * (1.0 - smoothstep(0.006, 0.02, w)));
		NORMAL = N;
		float sw = n3(vec3(q * vec2(1.9, 2.6), sd + 3.0));
		float wash = n3(vec3(q * 0.8, sd + 9.0));
		float ang = 0.5 * sin(floor(sw * 4.0) * 2.4 + sd);
		vec2 bq = vec2(q.x * cos(ang) + q.y * sin(ang), q.y * cos(ang) - q.x * sin(ang));
		float hair = n3(vec3(bq.x * 7.0, bq.y * 230.0, sd)) * seen(230.0, w) + 0.5 * (1.0 - seen(230.0, w));
		col *= 0.95 + 0.07 * wash + 0.035 * (hair - 0.5);
		col *= mix(vec3(1.0), vec3(1.0, 0.972, 0.925), smoothstep(0.35, 0.75, sw));
		col *= 1.0 + 16.0 * clamp(h0 - 0.0035, -0.003, 0.003);   // (the hollows hold a little dust)
		float ck = crack150(q, sd, w);
		col = mix(col, col * vec3(0.5, 0.45, 0.4), ck * 0.62);
		// scuffed along the foot by boots and brooms; chips there, down to the coarse coat; lamp smoke under the ceiling
		float grit = turn150(q * 21.0, sd);
		float foot = 1.0 - smoothstep(0.05, 0.75, v - 0.3 * (n3(vec3(q.x * 2.3, 3.0, sd)) - 0.4));
		col = mix(col, col * vec3(0.72, 0.64, 0.53), foot * (0.22 + 0.6 * smoothstep(0.3, 0.75, grit)) * 0.7);
		float gone = smoothstep(0.0, 0.003 + w, chip150(q, sd) + 0.075 * foot);
		col = mix(col, vec3(0.62, 0.53, 0.41) * (0.72 + 0.5 * grit), gone);
		float top = 1.0 - smoothstep(0.0, 0.55, UV2.x - v + 0.25 * (n3(vec3(q.x * 1.7, 8.0, sd)) - 0.5));
		col = mix(col, col * vec3(0.74, 0.66, 0.55), top * 0.4);
		col = mix(col, col * vec3(0.8, 0.73, 0.64), (1.0 - al) * 0.5);
		rough = 0.93;
		spec = 0.18;
	} else if (mode == 151) {              // stone, by hand. UV2.x: 0 dressed with a claw chisel, 1 a field stone, 2 mortar (10 more: soot lies on it, not moss; 20: ash). UV.x dirt, UV.y what has settled on it; alpha 0 a rubbed edge
		float crust = floor(UV2.x * 0.1 + 0.01);
		float kind = UV2.x - crust * 10.0;
		vec3 n = normalize(ln);
		float e = max(0.0011, w * 0.75);
		float calm = 1.0 - smoothstep(0.004, 0.014, w);
		float h0 = stone151(lp, n, sd, kind, w);
		vec3 g = vec3(stone151(lp + vec3(e, 0.0, 0.0), n, sd, kind, w), stone151(lp + vec3(0.0, e, 0.0), n, sd, kind, w), stone151(lp + vec3(0.0, 0.0, e), n, sd, kind, w)) - h0;
		N = sw_tilt(n, g / e * calm * mix(0.6, 1.0, al), VIEW_MATRIX, MODEL_NORMAL_MATRIX);
		NORMAL = N;
		float big = fb(lp * 5.5 + sd);
		float mid = n3(lp * 38.0 + sd);
		float fine = n3(lp * 210.0 + sd) * seen(210.0, w) + 0.5 * (1.0 - seen(210.0, w));
		if (kind > 1.5) {
			col *= 0.72 + 0.34 * mid + 0.26 * fine;
			col = mix(col, vec3(0.8, 0.77, 0.7), smoothstep(0.77, 0.86, n3(lp * 170.0 + 9.0)) * 0.35 * seen(170.0, w));
			col = mix(col, vec3(0.2, 0.18, 0.16), smoothstep(0.78, 0.86, n3(lp * 150.0 + 29.0)) * 0.35 * seen(150.0, w));
		} else {
			col *= 0.72 + 0.42 * big + 0.14 * (mid - 0.5) + 0.2 * (fine - 0.5);
			float bed = n3(vec3(dot(lp, vec3(1.3, 0.4, 0.9)) * 1.6, lp.y * 26.0 + 3.0 * big, sd));   // (it was laid down in beds)
			col *= 0.95 + 0.11 * bed;
			col = mix(col, col * vec3(1.12, 0.98, 0.8), smoothstep(0.52, 0.72, n3(lp * 4.2 + sd + 20.0)) * 0.36);
			col = mix(col, col * vec3(0.84, 0.9, 1.0), smoothstep(0.55, 0.75, n3(lp * 6.0 + sd + 50.0)) * 0.24);
			col = mix(col, col * 1.32 + 0.03, smoothstep(0.76, 0.86, n3(lp * 260.0 + 7.0)) * 0.5 * seen(260.0, w));
			col = mix(col, col * 0.5, smoothstep(0.78, 0.88, n3(lp * 240.0 + 19.0)) * 0.45 * seen(240.0, w));
		}
		float rub = smoothstep(0.3, 0.85, (1.0 - al) + 0.6 * (n3(lp * 52.0 + sd) - 0.5));
		col = mix(col, col * 1.24 + 0.035, rub * 0.7 * (1.0 - clamp(UV.x, 0.0, 1.0)));
		float grime = clamp(UV.x * (0.6 + 0.8 * (n3(lp * 30.0 + 3.0) - 0.1)), 0.0, 1.0);
		col = mix(col, col * vec3(0.4, 0.36, 0.31), grime);
		float lies = smoothstep(0.42, 0.62, UV.y * 0.75 + 0.42 * (fb(lp * 9.0 + 40.0) - 0.5) + 0.16 * (n3(lp * 95.0) - 0.5));
		vec3 what = crust < 0.5 ? mix(vec3(0.16, 0.2, 0.08), vec3(0.34, 0.38, 0.15), n3(lp * 130.0) * 0.6 + 0.4 * n3(lp * 22.0)) : (crust < 1.5 ? vec3(0.065, 0.06, 0.058) * (0.7 + 0.7 * mid) : vec3(0.6, 0.585, 0.56) * (0.82 + 0.26 * mid));
		col = mix(col, what, lies * (crust < 0.5 ? 0.88 : 0.72));
		rough = mix(0.88, 0.96, lies) - 0.1 * rub;
		spec = 0.22;
	} else if (mode == 152) {              // bedding (u, v metres across and along the bed, v from its head end; alpha 0 where it hangs in a fold or is rubbed). UV2.x 0: a twilled wool blanket, two widths sewn together; 1: linen; 2: a straw tick's striped canvas
		float kind = UV2.x;
		float e = max(0.0006, w * 0.6);
		float h0 = wool152(UV, kind, sd, w);
		vec2 g = vec2(wool152(UV + vec2(e, 0.0), kind, sd, w) - h0, wool152(UV + vec2(0.0, e), kind, sd, w) - h0) / e;
		float e2 = max(0.004, w);
		float f0 = fold152(UV, sd);
		vec2 g2 = vec2(fold152(UV + vec2(e2, 0.0), sd) - f0, fold152(UV + vec2(0.0, e2), sd) - f0) / e2;
		if (kind > 1.5) { g2 *= 0.4; }
		N = tip75(N, VERTEX, UV, g * (1.0 - smoothstep(0.004, 0.012, w)) + g2);
		NORMAL = N;
		col *= 0.93 + 22.0 * f0;
		float slub = n3(vec3(u * 12.0, v * 150.0, sd)) * 0.5 + n3(vec3(u * 150.0, v * 12.0, sd + 5.0)) * 0.5;
		float worn = fb(vec3(UV * 4.0, sd));
		vec3 base = COLOR.rgb;
		if (kind < 0.5) {
			// bands woven across it at head and foot, a check of darker wool, a pilled nap
			float d = min(abs(v - 0.46), abs(v - 1.42));
			float band = (1.0 - smoothstep(0.045, 0.047 + w, d)) - (1.0 - smoothstep(0.027, 0.029 + w, d)) + (1.0 - smoothstep(0.012, 0.014 + w, d));
			vec3 pale = mix(base, vec3(0.86, 0.79, 0.64), 0.72);
			col = mix(col, pale, band);
			vec2 ch = abs(fract(vec2(u + 0.06, v) / 0.12) - 0.5) * 0.12;
			float chk = (1.0 - smoothstep(0.011, 0.013 + w, ch.x)) * 0.5 + (1.0 - smoothstep(0.011, 0.013 + w, ch.y)) * 0.5;
			col = mix(col, col * vec3(0.6, 0.58, 0.6), chk * 0.55 * (1.0 - band));
			float nap = n3(vec3(UV * 310.0, sd)) * seen(310.0, w) + 0.5 * (1.0 - seen(310.0, w));
			col *= 0.74 + 0.2 * slub + 0.2 * worn + 0.16 * nap;
			col *= 1.0 + 130.0 * h0 * seen(200.0, w);
			// the seam down the middle, whipped over with pale yarn
			float s = abs(u);
			col *= 1.0 - 0.45 * (1.0 - smoothstep(0.001, 0.004 + w, s));
			float wh = fract((v + u * 0.9) / 0.018);
			float th = (1.0 - smoothstep(0.0065, 0.008 + w * 0.5, s)) * smoothstep(0.12, 0.2, wh) * (1.0 - smoothstep(0.44, 0.52, wh));
			col = mix(col, pale * 0.95, th * 0.85 * seen(56.0, w));
			col += base * 0.14 * fres;
		} else if (kind < 1.5) {
			col *= 0.85 + 0.1 * slub + 0.1 * worn;
			col *= 1.0 + 60.0 * h0 * seen(300.0, w);
		} else {
			float st = abs(fract(u / 0.034) - 0.5) * 0.034;
			col = mix(col, vec3(0.3, 0.38, 0.5), (1.0 - smoothstep(0.0028, 0.0036 + w * 0.6, abs(st - 0.006))) * 0.65);
			col *= 0.82 + 0.14 * slub + 0.12 * worn;
		}
		col *= mix(0.62, 1.0, smoothstep(0.0, 0.7, al));
		rough = 0.95;
		spec = 0.12;
	} else if (mode == 153 && UV2.x > 0.5) {   // what grows in it (uv in cells). UV2.x 1: florets packed round a spike or a globe; 2: small leaves, thick as a cushion; 3: snow lying on it
		float wc = max(length(vec2(length(dFdx(UV)), length(dFdy(UV)))), 0.0001);
		float near = 1.0 - smoothstep(0.35, 1.1, wc);
		if (UV2.x < 1.5) {
			vec2 q = UV;
			q.x += 0.5 * mod(floor(q.y), 2.0);
			vec2 c = floor(q);
			vec2 f = fract(q) - 0.5;
			float id = h3(vec3(c, sd));
			f += (vec2(h3(vec3(c, sd + 3.0)), h3(vec3(c, sd + 5.0))) - 0.5) * 0.16;
			float r = length(f * vec2(1.0, 1.15 - 0.3 * f.y));
			float bud = smoothstep(0.56, 0.2, r);
			vec3 fl = col * (0.72 + 0.6 * id) * mix(0.66, 1.12, bud);
			fl = mix(fl, fl * 1.35 + 0.05, smoothstep(0.02, 0.34, f.y) * bud * 0.7);
			fl *= 1.0 - 0.5 * smoothstep(0.13, 0.06, length(f - vec2(0.0, 0.06)));
			col = mix(col * 0.82, fl, near);
			N = tip75(N, VERTEX, UV, -f * 0.8 * bud * near);
			NORMAL = N;
			back = col * 0.35;
			rough = 0.8;
		} else if (UV2.x < 2.5) {
			vec2 c = floor(UV);
			float best = -1.0;
			vec3 lf = vec3(0.0, 0.0, 0.5);
			float edge = 0.0;
			vec2 lean = vec2(0.0);
			for (int j = 0; j < 9; j++) {
				vec2 o = vec2(float(j % 3) - 1.0, float(j / 3) - 1.0);
				vec3 cid = vec3(c + o, sd);
				vec2 at = c + o + 0.2 + 0.6 * vec2(h3(cid), h3(cid + 5.0));
				float a = h3(cid + 9.0) * 6.28318;
				vec2 d = UV - at;
				d = vec2(d.x * cos(a) + d.y * sin(a), d.y * cos(a) - d.x * sin(a));
				float s = 1.0 - (d.y * d.y) / 0.62;
				float inn = s * 0.36 - abs(d.x);
				float up = h3(cid + 13.0);
				if (inn > 0.0 && s > 0.0 && up > best) { best = up; lf = vec3(d, h3(cid + 17.0)); edge = smoothstep(0.0, 0.07, inn); lean = vec2(cos(a), sin(a)) * sign(d.x); }
			}
			vec3 leaf = best < 0.0 ? col * 0.2 : col * (0.42 + 0.62 * best) * (0.82 + 0.4 * lf.z) * mix(0.62, 1.0, edge);
			leaf = mix(leaf, leaf * 1.3 + 0.03, best < 0.0 ? 0.0 : 1.0 - smoothstep(0.015, 0.05, abs(lf.x)));
			col = mix(col * 0.66, leaf, near) * mix(0.55, 1.0, al);
			N = tip75(N, VERTEX, UV, best < 0.0 ? vec2(0.0) : lean * 0.35 * near);
			NORMAL = N;
			back = col * vec3(0.4, 0.5, 0.15);
			rough = 0.62;
		} else {
			float soft = fb(lp * 6.0 + sd);
			col *= mix(vec3(0.86, 0.91, 1.0), vec3(1.04), soft) * (0.97 + 0.05 * n3(lp * 180.0) * seen(180.0, w));
			col = mix(col, vec3(1.0), step(0.985, h3(floor(lp * 260.0))) * seen(260.0, w) * 0.5);
			rough = 0.75;
		}
		spec = 0.25;
	} else if (mode == 153) {              // garden soil, raked and crumbly (metres in the thing's own space; UV.x how damp, alpha 0: up against a stone)
		float e = max(0.0014, w * 0.7);
		vec2 h0 = soil153(lp, w);
		vec3 g = vec3(soil153(lp + vec3(e, 0.0, 0.0), w).x, h0.x, soil153(lp + vec3(0.0, 0.0, e), w).x) - h0.x;
		N = sw_tilt(normalize(ln), g / e * (1.0 - smoothstep(0.005, 0.016, w)), VIEW_MATRIX, MODEL_NORMAL_MATRIX);
		NORMAL = N;
		float up = smoothstep(0.0, 0.013, h0.x);
		col *= mix(0.42, 1.12, up) * (0.82 + 0.36 * h0.y) * (0.86 + 0.28 * n3(lp * 5.0));
		col *= 0.86 + 0.3 * n3(lp * 320.0) * seen(320.0, w);
		col = mix(col, vec3(0.46, 0.42, 0.36) * (0.7 + 0.5 * h0.y), step(0.972, h0.y) * smoothstep(0.35, 0.6, up));   // (small stones in it)
		col = mix(col, vec3(0.55, 0.42, 0.24), smoothstep(0.83, 0.87, n3(vec3(lp.x * 26.0 + lp.z * 110.0, lp.z * 21.0 - lp.x * 60.0, 4.0))) * 0.55 * seen(110.0, w));   // (and bits of straw)
		col *= mix(1.0, 0.62, UV.x) * mix(0.66, 1.0, al);
		rough = mix(0.97, 0.7, UV.x);
		spec = 0.2;
	} else if (mode == 154) {              // UV2.x 0: honed marble (COLOR; alpha 0 an edge; UV.x dirt). 1: still water over it (u, v metres from where the spout falls in; COLOR what lies under it; alpha: 1 the middle, 0 at the rim)
		if (UV2.x < 0.5) {
			vec3 p = lp * 1.7 + sd;
			vec3 wv = p + 0.55 * vec3(n3(p * 1.3), n3(p * 1.3 + 17.0), n3(p * 1.3 + 31.0)) + 0.16 * vec3(n3(p * 4.7), n3(p * 4.7 + 7.0), n3(p * 4.7 + 13.0));
			float a = abs(n3(wv * 1.25) - 0.5);
			float b = abs(n3(wv * 2.9 + 40.0) - 0.5);
			float thick = n3(p * 1.1 + 60.0);
			float vein = exp(-a * mix(60.0, 16.0, thick)) * (0.4 + 0.6 * thick);
			float hair = exp(-b * 34.0) * smoothstep(0.35, 0.7, n3(p * 0.9 + 80.0));
			float cloud = fb(p * 1.6 + 5.0);
			col *= 0.93 + 0.13 * cloud;
			col = mix(col, col * vec3(0.52, 0.54, 0.6), vein * 0.75);
			col = mix(col, col * vec3(0.8, 0.71, 0.56), hair * 0.55);
			col *= 0.98 + 0.05 * n3(lp * 160.0) * seen(160.0, w);
			col = mix(col, col * 1.08 + 0.03, (1.0 - al) * 0.6);
			float grime = clamp(UV.x * (0.5 + n3(lp * 24.0)), 0.0, 1.0);
			col = mix(col, col * vec3(0.55, 0.5, 0.42), grime);
			col *= mix(1.0, room(rv, 0.45), 0.13 + 0.3 * fres);
			rough = 0.34 + 0.12 * cloud + 0.4 * grime;
			spec = 0.5;
		} else {
			float r = length(UV);
			float slope = 0.0;
			for (int i = 0; i < 2; i++) {
				float f = i == 0 ? 95.0 : 61.0;
				slope += cos(r * f - TIME * (i == 0 ? 9.0 : 6.6)) * (i == 0 ? 0.16 : 0.11) * exp(-r * (i == 0 ? 7.0 : 4.0));
			}
			vec2 way = UV / max(r, 0.002);
			vec2 g = way * slope * smoothstep(0.012, 0.04, r);
			g += 0.05 * vec2(n3(vec3(UV * 23.0, TIME * 0.7)) - 0.5, n3(vec3(UV * 23.0 + 9.0, TIME * 0.7)) - 0.5);
			N = tip75(N, VERTEX, UV, g * (1.0 - smoothstep(0.01, 0.03, w)));
			NORMAL = N;
			vec3 r2 = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, N), 0.0)).xyz);
			float look = 1.0 - pow(1.0 - clamp(dot(N, VIEW), 0.0, 1.0), 2.0);
			vec2 q = UV + g * 0.06;
			float net = abs(n3(vec3(q * 19.0, TIME * 0.55)) - n3(vec3(q * 19.0 + 5.0, TIME * 0.55 + 3.0)));
			float lit = pow(smoothstep(0.26, 0.0, net), 3.0) * (0.35 + 0.5 * n3(vec3(q * 8.0, TIME * 0.3)));
			col *= mix(1.0, 0.62, al) * mix(vec3(1.0), vec3(0.74, 0.93, 1.0), 0.45 + 0.55 * al);
			col += vec3(0.12, 0.145, 0.145) * lit;
			float shine = room(r2, 0.08);
			col = mix(col, vec3(0.8, 0.88, 0.94) * shine, clamp(0.1 + 0.75 * (1.0 - look), 0.0, 0.7));
			float froth = (1.0 - smoothstep(0.018, 0.05, r + 0.022 * (n3(vec3(UV * 85.0, TIME * 3.0)) - 0.5)));
			col = mix(col, vec3(0.93, 0.96, 0.98), froth * (0.45 + 0.5 * n3(vec3(UV * 210.0, TIME * 5.0))));
			rough = 0.06 + 0.4 * froth;
			spec = 0.6;
		}
	} else if (mode == 155) {              // split rock (finish2_b16.gd). u: metres in from its stone's edge, v: how far down in the gap beside it; alpha: under 1 a crust of brimstone (UV2.x 0 yellow .. 1 ash gray)
		vec3 dir = normalize(vec3(sin(sd * 1.7) * 0.45, 1.0, cos(sd * 2.3) * 0.45));
		vec4 big = chip155(lp * 5.5 + sd);
		vec4 small = chip155(lp * 17.0 + sd);
		float ks = seen(17.0, w);
		float kf = seen(120.0, w);
		float body = fb(lp * 6.0 + sd);
		float bed = n3(vec3(dot(lp, dir) * 34.0 + body * 3.0, body * 4.0, sd));      // (the beds it was laid down in)
		float fine = n3(lp * 120.0);
		float grit = n3(lp * 46.0 + 3.0);
		float edge = 1.0 - smoothstep(0.004, 0.026 + 0.02 * grit, u);
		col *= (0.62 + 0.62 * body) * (0.9 + 0.2 * big.w) * (1.0 + 0.16 * (small.w - 0.5) * ks) * (0.9 + 0.2 * bed);
		col *= 1.0 + 0.22 * (fine - 0.5) * kf + 0.18 * (grit - 0.5) * seen(46.0, w);
		col = mix(col, col * 1.7 + 0.035, edge * (1.0 - v) * smoothstep(0.3, 0.6, grit * 0.5 + body * 0.5) * (UV2.x > 1.5 ? 0.2 : 0.75));   // (its edges knocked pale)
		col = mix(col, col * vec3(1.18, 1.1, 1.0) + 0.05, smoothstep(0.55, 0.95, ln.y) * smoothstep(0.42, 0.7, body) * 0.4);     // (dust on what lies flat)
		col *= 1.0 - 0.78 * v;
		rough = 0.86 - 0.12 * small.w * ks;
		spec = 0.3;
		vec3 lean = big.xyz * 0.24 + small.xyz * 0.17 * ks;
		hh = (bed * 0.0022 * seen(34.0, w) + grit * 0.0011 * seen(46.0, w) + fine * 0.0004 * kf);
		float s = 1.0 - al;
		if (s > 0.01 && UV2.x > 1.5) {
			// moss (UV2.x 2): cushions of it, thickest in the joints and on what lies flat, thinning to a stain at their rims
			float tuft = n3(lp * 34.0) * 0.55 + n3(lp * 88.0) * 0.45 * seen(88.0, w) + 0.22 * (1.0 - seen(88.0, w));
			float spread = s * 1.15 + (body - 0.5) * 0.7 + (grit - 0.5) * 0.3 + (n3(lp * 11.0 + 7.0) - 0.5) * 0.45 + 0.2 * v;
			float on = smoothstep(0.5, 0.6 + w * 4.0, spread);
			vec3 m = moss155 * mix(vec3(0.42, 0.42, 0.44), vec3(1.12, 0.98, 0.9), tuft) * (0.8 + 0.4 * n3(lp * 5.0 + 2.0));
			m *= 1.0 - 0.45 * v;
			col = mix(mix(col, col * (0.55 + moss155), smoothstep(0.3, 0.52, spread) * 0.6), m, on);
			lean *= 1.0 - 0.8 * on;
			rough = mix(rough, 1.0, on);
			spec = mix(spec, 0.08, on);
			hh = mix(hh, 0.007 + 0.009 * tuft * seen(34.0, w), on);
		} else if (s > 0.01) {
			// brimstone: a crust of small crystals with a sharp edge, thickest in the gaps
			vec4 cry = chip155(lp * 62.0 + sd);
			float kc = seen(62.0, w);
			float spread = s * 1.25 + (body - 0.5) * 0.55 + (grit - 0.5) * 0.35 + (n3(lp * 15.0 + 7.0) - 0.5) * 0.4;
			float on = smoothstep(0.5, 0.56 + w * 6.0, spread);
			vec3 m = mix(vec3(0.68, 0.58, 0.24), vec3(0.54, 0.52, 0.49), clamp(UV2.x, 0.0, 1.0));
			m = mix(m * vec3(0.72, 0.56, 0.42), m * vec3(1.08, 1.1, 1.25), smoothstep(0.5, 0.95, spread + 0.3 * (cry.w - 0.5) * kc));
			m *= 0.82 + 0.36 * mix(0.5, cry.w, kc);
			m *= 1.0 - 0.5 * v;
			col = mix(col * (1.0 - 0.35 * smoothstep(0.36, 0.5, spread)), m, on);
			lean = mix(lean, cry.xyz * 0.4 * kc + big.xyz * 0.1, on);
			rough = mix(rough, 0.42 + 0.3 * cry.w, on);
			hh = mix(hh, 0.004 + grit * 0.001, on);
		}
		N = normalize(N + (VIEW_MATRIX * MODEL_MATRIX * vec4(lean, 0.0)).xyz);
	} else if (mode == 156) {              // a dressed curb stone. UV.x, UV.y, UV2.x: where in its own block (-0.5 to 0.5, 0 to 1, -0.5 to 0.5)
		vec3 q = vec3(UV, UV2.x);
		float own = fract(dot(COLOR.rgb, vec3(91.7, 57.3, 133.1)));
		vec3 at = lp + own * 23.0;
		bool flat_ = q.y > 0.998;
		bool cut = !flat_ && q.y > 0.801;
		bool butt = !flat_ && !cut && abs(q.x) > 0.499;
		vec4 ax = arris156(N, VERTEX, abs(q.x), flat_ ? 0.46 : (cut ? mix(0.5, 0.46, (q.y - 0.8) * 5.0) : 0.5));
		vec4 az = arris156(N, VERTEX, abs(q.z), flat_ ? 0.36 : 0.5);
		vec4 ay = arris156(N, VERTEX, q.y, cut ? 1.0 : 0.8);
		vec4 low = arris156(N, VERTEX, -q.y, -0.8);
		float mx = length(slope156(N, VERTEX, q.x)); float my = length(slope156(N, VERTEX, q.y)); float mz = length(slope156(N, VERTEX, q.z));
		vec2 p = flat_ ? vec2(q.x / max(mx, 1e-3), q.z / max(mz, 1e-3)) : (butt ? vec2(q.z / max(mz, 1e-3), q.y / max(my, 1e-3)) : vec2(q.x / max(mx, 1e-3), q.y / max(my, 1e-3)));
		if (butt) { ax.w = 9.0; }
		if (!flat_ && !butt) { az.w = 9.0; }
		if (flat_) { ay.w = 9.0; }
		if (!cut) { low.w = 9.0; }
		float de = min(min(ax.w, az.w), min(ay.w, low.w));
		// the stone: an even gray, freckled with dark mica and pale feldspar
		float tone = fb(at * 7.0);
		float kf = seen(430.0, w);
		col *= 0.84 + 0.3 * tone;
		col *= 1.0 - 0.34 * smoothstep(0.58, 0.72, grain156(at, 430.0)) * kf;
		col = mix(col, col * 1.2 + 0.02, smoothstep(0.56, 0.72, grain156(at + 3.0, 330.0)) * 0.6 * seen(330.0, w));
		// how the mason left it: a smooth band drawn round each face, and inside it rows of short cuts, all one way
		float band = smoothstep(0.011, 0.0145, de + 0.002 * (n3(at * 60.0) - 0.5));
		float lean = own > 0.5 ? 0.62 : -0.62;
		vec2 r = vec2(p.x * cos(lean) + p.y * sin(lean), p.y * cos(lean) - p.x * sin(lean));
		float row = r.y * 74.0 + 0.7 * n3(vec3(r * 16.0, own * 9.0));
		float mark = 1.0 - smoothstep(0.05, 0.6, abs(fract(row) - 0.5) * 2.0);
		mark *= smoothstep(0.32, 0.6, n3(vec3(r.x * 26.0, floor(row) * 1.7, own * 31.0))) * band * seen(74.0, w);
		col *= 1.0 - 0.2 * mark;
		col *= mix(1.1, 1.0, band);
		// arrises rubbed round, and a chip out of them here and there
		float grit = n3(at * 46.0);
		float rr = 0.006 + 0.006 * grit;
		vec3 over = ax.xyz * pow(clamp(1.0 - ax.w / rr, 0.0, 1.0), 1.5) + az.xyz * pow(clamp(1.0 - az.w / rr, 0.0, 1.0), 1.5)
			+ ay.xyz * pow(clamp(1.0 - ay.w / rr, 0.0, 1.0), 1.5) + low.xyz * pow(clamp(1.0 - low.w / rr, 0.0, 1.0), 1.5);
		float big = n3(at * 19.0 + 4.0);
		float chip = smoothstep(0.0, 0.0035, (big - 0.6) * 0.085 + 0.004 * (grit - 0.5) - de) * smoothstep(0.6, 0.64, big);
		vec4 bits = chip155(at * 75.0);
		vec3 way = ax.w <= de ? ax.xyz : (az.w <= de ? az.xyz : (ay.w <= de ? ay.xyz : low.xyz));
		col = mix(col, COLOR.rgb * (1.16 + 0.22 * (bits.w - 0.5)), chip * 0.85);
		N = normalize(N + mix(over * 0.8, way * 0.75 + (VIEW_MATRIX * vec4(bits.xyz * 0.32 * seen(75.0, w), 0.0)).xyz, chip));
		// weather: the foot stained by the ground, the ends dark where two stones stand close, a trace of lichen on what lies open
		float foot = 1.0 - smoothstep(0.004, 0.05, lp.y + 0.03 * (n3(at * 24.0) - 0.5));
		col = mix(col, col * vec3(0.62, 0.55, 0.44), foot * 0.75);
		if (butt) { col *= 0.62; }
		vec3 li = lichen156(at, flat_ || cut ? 0.17 : 0.07) * (1.0 - foot);
		vec3 crust = li.z > 0.55 ? vec3(0.62, 0.66, 0.52) : (li.z > 0.2 ? vec3(0.71, 0.7, 0.63) : vec3(0.7, 0.55, 0.25));
		col = mix(col, crust * (0.8 + 0.22 * li.y) * (0.86 + 0.26 * n3(at * 320.0)), li.x * 0.82);
		rough = 0.88;
		spec = 0.28;
		hh = -mark * 0.0011 - band * 0.0007 - chip * 0.0014 + li.x * 0.0009 + (grit * 0.0008 + grain156(at, 430.0) * 0.0002 * kf) * (1.0 - 0.4 * band);
	} else if (mode == 157) {              // a brick standing on its corner in a row of them (each a box stretched to size: UV.x, UV.y, UV2.x say where in it)
		vec3 q = vec3(UV, UV2.x);
		float own = fract(dot(COLOR.rgb, vec3(91.7, 57.3, 133.1)));
		vec3 at = lp + own * 19.0;
		bool wide = abs(q.y) > 0.499;
		bool head = !wide && abs(q.x) > 0.499;
		bool face_ = !wide && !head;
		vec4 ax = arris156(N, VERTEX, abs(q.x), 0.5);
		vec4 ay = arris156(N, VERTEX, abs(q.y), 0.5);
		vec4 az = arris156(N, VERTEX, abs(q.z), 0.5);
		if (head) { ax.w = 9.0; }
		if (wide) { ay.w = 9.0; }
		if (face_) { az.w = 9.0; }
		// clay out of a kiln: no two alike, some burnt dark, some pale, the flame's side of each a shade off
		float cloud = fb(at * 13.0);
		float grit = n3(at * 70.0);
		float kf = seen(240.0, w);
		col = mix(col, col * vec3(0.7, 0.6, 0.66), smoothstep(0.72, 0.95, own) * 0.8);
		col = mix(col, col * vec3(1.14, 1.2, 1.12), smoothstep(0.3, 0.05, own) * 0.8);
		col = mix(col, col * vec3(0.68, 0.6, 0.64), smoothstep(0.5, 0.78, cloud + 0.3 * q.x) * 0.55);
		col *= 0.84 + 0.3 * cloud;
		// its skin: creased where the clay was thrown, open pores, grains of sand and lime burnt into it
		float crease = n3(vec3(at.x * 22.0, at.y * 95.0, at.z * 34.0));
		float pore = smoothstep(0.68, 0.8, grain156(at + 5.0, 340.0)) * seen(340.0, w);
		float fine = grain156(at, 520.0);
		col = mix(col, vec3(dot(col, vec3(0.4, 0.45, 0.15))), 0.12);
		col *= 1.0 - 0.13 * smoothstep(0.55, 0.8, crease) * seen(95.0, w);
		col *= 1.0 + 0.3 * (fine - 0.5) * seen(520.0, w);
		col *= 1.0 - 0.4 * pore;
		col = mix(col, vec3(0.72, 0.62, 0.5), smoothstep(0.7, 0.8, grain156(at + 1.7, 260.0)) * 0.45 * kf);
		// edges rubbed round, corners worn off: paler clay, rough
		float de = min(ax.w, min(ay.w, az.w));
		float sum = de == ax.w ? min(ay.w, az.w) : (de == ay.w ? min(ax.w, az.w) : min(ax.w, ay.w));      // (the next edge: near both is a corner)
		float rr = 0.005 + 0.006 * grit;
		vec3 over = ax.xyz * pow(clamp(1.0 - ax.w / rr, 0.0, 1.0), 1.4) + ay.xyz * pow(clamp(1.0 - ay.w / rr, 0.0, 1.0), 1.4) + az.xyz * pow(clamp(1.0 - az.w / rr, 0.0, 1.0), 1.4);
		float gone = smoothstep(0.0, 0.003, 0.017 * (0.55 + n3(at * 33.0 + 2.0)) - (de + sum) * 0.8 + 0.006 * (grit - 0.5));
		float knock = smoothstep(0.0, 0.0025, (n3(at * 30.0) - 0.62) * 0.05 - de);
		float worn = max(gone, knock);
		vec4 bits = chip155(at * 85.0);
		vec3 way = de == ax.w ? ax.xyz : (de == ay.w ? ay.xyz : az.xyz);
		col = mix(col, COLOR.rgb * vec3(1.02, 1.04, 1.02) * (0.92 + 0.3 * bits.w * seen(85.0, w)), worn * 0.8);
		col = mix(col, col * 1.12 + 0.02, (1.0 - smoothstep(0.0, rr, de)) * (1.0 - worn) * 0.6);
		N = normalize(N + mix(over * 0.8, way * 0.7 + (VIEW_MATRIX * vec4(bits.xyz * 0.3 * seen(85.0, w), 0.0)).xyz, worn));
		// sand swept into the joints: where the next brick's side meets this one (0.2 by 0.065 laid at 45 degrees: ground_block.gd)
		float ds = 9.0;
		if (wide) { ds = q.y > 0.0 ? max(lp.x - 0.035, 0.012 - lp.x) : 0.1 - lp.x; }      // (the first and the last one show a whole side: bare clay below the joint)
		else if (head && q.x > 0.0) { ds = lp.y + 0.0325; }
		else if (face_) { ds = min(lp.y + 0.0325, lp.x < 0.037 ? 0.0325 - lp.y : 9.0) + 0.007; }
		float grain = mix(0.5, grain156(lp, 480.0), seen(480.0, w));
		float heap = 0.005 + 0.011 * n3(at * 26.0 + 8.0) + 0.005 * (grit - 0.5) + 0.004 * (grain - 0.5);
		float sand = 1.0 - smoothstep(heap - 0.003, heap + 0.002, ds);
		col = mix(col, vec3(0.6, 0.52, 0.4) * (0.6 + 0.75 * grain) * (0.85 + 0.3 * cloud), sand * 0.92);
		col *= 1.0 - 0.16 * (1.0 - smoothstep(0.0, 0.01, abs(ds - heap))) * (1.0 - sand);
		rough = 0.93;
		spec = 0.2;
		hh = (crease * 0.0007 * seen(95.0, w) - pore * 0.0009 + grit * 0.0005 - worn * 0.0012) * (1.0 - sand) + sand * (0.0022 + 0.0005 * grain);
	} else if (mode == 158) {              // a stone rolled round by water, set in a row. UV.y: how high in it (-0.35 under, 1 its crown)
		float own = fract(dot(COLOR.rgb, vec3(91.7, 57.3, 133.1)));
		vec3 at = lp + own * 17.0;
		vec3 bed = normalize(vec3(cos(own * 40.0), 0.7, sin(own * 40.0)));
		float tone = fb(at * 8.0);
		float layer = n3(vec3(dot(at, bed) * 44.0 + 2.5 * tone, own * 50.0, tone * 3.0));
		float grit = n3(at * 60.0);
		float kf = seen(420.0, w);
		col *= mix(vec3(1.0), own > 0.5 ? vec3(1.05, 0.99, 0.91) : vec3(0.94, 0.99, 1.05), 0.8);
		float pit = smoothstep(0.5, 0.85, grain156(at + 7.0, 190.0)) * seen(190.0, w);
		col *= (0.68 + 0.62 * tone) * (0.84 + 0.3 * layer);
		col *= 1.0 - 0.2 * pit;
		col *= 1.0 - 0.3 * smoothstep(0.58, 0.74, grain156(at, 420.0)) * kf;
		col = mix(col, col * 1.18 + 0.02, smoothstep(0.58, 0.74, grain156(at + 3.0, 320.0)) * 0.5 * seen(320.0, w));
		// one in a few has a seam of quartz through it
		float seam = abs(dot(at, normalize(vec3(sin(own * 90.0), 0.35, cos(own * 90.0)))) - 0.03 * tone - own * 17.0 * dot(vec3(1.0), normalize(vec3(sin(own * 90.0), 0.35, cos(own * 90.0)))));
		seam = (1.0 - smoothstep(0.0016, 0.0034 + w, seam + 0.0012 * grit)) * step(fract(own * 7.3), 0.3);
		col = mix(col, vec3(0.86, 0.84, 0.79), seam * 0.75);
		// rubbed pale on top, damp and earthy at the foot, a trace of lichen
		col = mix(col, col * 1.14 + 0.02, smoothstep(0.35, 0.9, UV.y) * smoothstep(0.35, 0.65, tone) * 0.7);
		float foot = 1.0 - smoothstep(-0.12, 0.3, UV.y + 0.3 * (n3(at * 21.0) - 0.5));
		col = mix(col, col * vec3(0.56, 0.49, 0.38), foot * 0.85);
		vec3 li = lichen156(at, 0.09) * (1.0 - foot);
		vec3 crust = li.z > 0.55 ? vec3(0.62, 0.66, 0.52) : (li.z > 0.2 ? vec3(0.72, 0.71, 0.64) : vec3(0.7, 0.55, 0.25));
		col = mix(col, crust * (0.8 + 0.22 * li.y) * (0.86 + 0.26 * n3(at * 320.0)), li.x * 0.8);
		rough = 0.78 + 0.14 * grit;
		spec = 0.32;
		hh = tone * 0.009 + layer * 0.0019 * seen(44.0, w) + grit * 0.0011 * seen(60.0, w) - pit * 0.0007 + grain156(at, 420.0) * 0.0002 * kf + li.x * 0.0009 + seam * 0.0007;
	}
	// ---- modes 90 to 93 (butcher_meat.gd)
	if (mode == 90) {                      // a sausage in its skin (u once round, v counts the links: whole numbers at the twists; alpha 1: smoked)
		float t = abs(fract(v) - 0.5) * 2.0;                              // 0 in a link's middle, 1 at a twist
		vec3 q = lp + sd * 0.1;
		float big = n3(q * 31.0);
		float grain = n3(q * 210.0) * seen(210.0, w);
		float fat = smoothstep(0.6, 0.72, n3(q * 118.0 + 5.0)) * seen(118.0, w);
		float fat2 = smoothstep(0.64, 0.76, n3(q * 235.0 + 9.0)) * seen(235.0, w);
		float herb = smoothstep(0.79, 0.84, n3(q * 190.0 + 40.0)) * seen(190.0, w);
		float wr = pow(0.5 + 0.5 * sin(an * 9.0 + sd + 3.0 * n3(vec3(cy.xy * 2.0, v * 5.0))), 2.0) * smoothstep(0.62, 0.97, t);
		float brown = smoothstep(0.4, 0.75, n3(q * 17.0 + 3.0));
		col *= 0.84 + 0.22 * big + 0.1 * (grain - 0.3);
		col = mix(col, col * vec3(0.72, 0.5, 0.42), brown * mix(0.18, 0.5, al));
		col = mix(col, mix(vec3(0.98, 0.83, 0.75), col * 1.7 + 0.1, al), clamp(fat * 0.62 + fat2 * 0.34, 0.0, 1.0) * mix(0.8, 0.55, al));
		col = mix(col, vec3(0.25, 0.1, 0.06), herb * mix(0.5, 0.35, al));
		col *= 1.0 - 0.38 * wr;
		col = mix(col, col * vec3(0.66, 0.5, 0.46), smoothstep(0.8, 1.0, t) * 0.7);
		rough = 0.24 + 0.14 * big + 0.25 * wr;
		spec = 0.55;
		glow = COLOR.rgb * (0.02 + 0.09 * fres);
		hh = big * 0.0012 + fat * 0.00035 + grain * 0.0002 - wr * 0.0014;
	} else if (mode == 91) {               // a pig's or a bird's skin (alpha 0 bare, 1 roasted in a hot glaze)
		float big = n3(lp * 19.0 + sd);
		float mid = n3(lp * 47.0 + sd + 3.0);
		float pim = smoothstep(0.5, 0.85, n3(lp * 165.0 + sd)) * seen(165.0, w);
		float pore = smoothstep(0.72, 0.82, n3(lp * 260.0 + sd + 8.0)) * seen(260.0, w);
		vec3 bare = col * (0.9 + 0.16 * big + 0.05 * mid);
		bare = mix(bare, bare * vec3(1.0, 0.72, 0.7), smoothstep(0.5, 0.85, n3(lp * 8.0 + sd + 2.0)) * 0.35);
		bare = mix(bare, bare * vec3(0.72, 0.5, 0.46), pore * 0.45);
		vec3 hot = col * (0.82 + 0.34 * mid);
		hot = mix(hot, vec3(0.98, 0.6, 0.16), smoothstep(0.5, 0.8, big) * 0.5);
		hot = mix(hot, vec3(0.36, 0.1, 0.03), smoothstep(0.55, 0.85, n3(lp * 48.0 + sd + 11.0)) * 0.55);       // (caught by the fire)
		hot = mix(hot, vec3(0.16, 0.05, 0.03), smoothstep(0.8, 0.85, n3(lp * 240.0 + 21.0)) * seen(240.0, w) * 0.8);   // (pepper)
		col = mix(bare, hot, al);
		rough = mix(0.42 + 0.14 * mid, 0.16 + 0.16 * mid, al);
		spec = mix(0.42, 0.6, al);
		glow = COLOR.rgb * (0.025 + 0.09 * fres);
		hh = big * 0.0016 + pim * mix(0.00028, 0.0006, al) - pore * 0.0002;
	} else if (mode == 92) {               // a ham cured in a string net (uv as the ham's of mode 13)
		vec2 g = vec2(u * 10.0 + v * 5.5, u * 10.0 - v * 5.5);
		vec2 f = abs(fract(g + 0.03 * vec2(n3(lp * 9.0), n3(lp * 9.0 + 5.0))) - 0.5);
		float e = 0.5 - max(f.x, f.y);                                    // 0 on a string, 0.5 in a mesh's middle
		float gw = max(fwidth(g.x), fwidth(g.y));
		float cord = 1.0 - smoothstep(0.045 - gw * 0.5, 0.06 + gw * 0.6, e);
		float bulge = sqrt(clamp(e * 2.0, 0.0, 1.0));
		float big = n3(vec3(cy.xy * 1.8, v * 4.0) + sd);
		float fib = n3(vec3(cy.xy * 20.0, v * 6.0) + sd);
		float crust = n3(lp * 120.0 + sd) * seen(120.0, w);
		col *= (0.7 + 0.42 * big + 0.16 * fib) * (0.62 + 0.45 * bulge);
		col = mix(col, vec3(0.72, 0.4, 0.2), smoothstep(0.55, 0.85, n3(lp * 13.0 + sd + 4.0)) * 0.35);   // (its fat, gone gold)
		col = mix(col, vec3(0.13, 0.07, 0.05), smoothstep(0.55, 0.75, crust) * 0.55);                    // (peppered)
		float ply = 0.5 + 0.5 * sin((g.x + g.y) * 46.0);
		col = mix(col, vec3(0.86, 0.77, 0.58) * (0.72 + 0.3 * mix(0.5, ply, seen(46.0, gw))), cord * 0.95);
		rough = mix(0.34 + 0.2 * crust, 0.9, cord);
		spec = mix(0.5, 0.15, cord);
		glow = COLOR.rgb * 0.05 * fres;
		hh = bulge * 0.0045 + cord * 0.0022 + crust * 0.0004;
	} else if (mode == 93) {               // mince, as it left the mincer (uv metres: along the worms, across them; v over 5: one worm by itself)
		float wide = 0.0125;
		float lone = step(5.0, v);
		float bend = 3.4 * (n3(vec3(u * 9.0, v * 15.0, sd)) - 0.5) + 1.3 * (n3(vec3(u * 30.0, v * 44.0, sd + 3.0)) - 0.5);
		float y = v / wide + bend;
		float row = floor(y);
		float t = fract(y) * 2.0 - 1.0;
		float x = (u + 0.012 * sin(row * 2.4)) / 0.085 + h3(vec3(row, sd, 1.0)) * 9.0;
		vec3 id = vec3(row, floor(x), sd);
		float fx = fract(x);
		float tip = smoothstep(0.0, 0.09, fx) * smoothstep(1.0, 0.91, fx);
		float gv = max(fwidth(v), 1e-5) / wide;
		float worm = sqrt(max(1.0 - t * t, 0.0)) * mix(1.0, tip, 0.75);
		float see = (1.0 - smoothstep(0.3, 1.0, gv)) * (1.0 - lone);
		float shade = mix(0.5, h3(id + 2.0), see);
		worm = mix(0.75, worm, see);
		vec3 q = lp + sd;
		float bit = n3(q * 230.0) * seen(230.0, w);
		col *= (0.82 + 0.34 * shade) * mix(0.5, 1.06, smoothstep(0.0, 0.7, worm));
		col = mix(col, vec3(0.97, 0.79, 0.72) * mix(0.62, 1.0, worm), smoothstep(0.76, 0.9, shade) * 0.6);     // (a worm of fat)
		col = mix(col, vec3(0.98, 0.8, 0.74), smoothstep(0.6, 0.78, bit) * 0.5);
		rough = 0.34 + 0.2 * bit;
		spec = 0.5;
		glow = COLOR.rgb * (0.015 + 0.04 * fres);
		hh = (worm * 0.0042 + bit * 0.0003) * mix(0.3, 1.0, see);
	} else if (mode == 94) {               // a ham's scored rind (as mode 13, its cuts kept soft from across a room; uv as there; a pale color raw, a brown one glazed, a clove in every other diamond)
		float raw = smoothstep(0.75, 0.85, max(col.r, max(col.g, col.b)));
		vec2 g = vec2(u * 12.0 + v * 6.0, u * 12.0 - v * 6.0);
		vec2 gw = fwidth(g) + 1e-5;
		vec2 f = 0.5 - abs(fract(g) - 0.5);                               // 0 in a cut
		vec2 cw = vec2(0.075) + gw * 0.9;
		vec2 c2 = (1.0 - smoothstep(vec2(0.0), cw, f)) * (0.075 / cw);
		float cut = max(c2.x, c2.y);
		float soft = 1.0 - smoothstep(0.05, 0.4, min(f.x, f.y));
		float far = smoothstep(0.1, 0.35, max(gw.x, gw.y));
		soft = mix(soft, 0.45, far);
		float rind = smoothstep(0.35, 0.6, al);
		float big = n3(vec3(cy.xy * 1.8, v * 4.0) + sd);
		float mid = n3(vec3(cy.xy * 3.0, v * 6.0) + sd + 3.0);
		float fib = n3(lp * 60.0 + sd) * seen(60.0, w);
		col *= 0.86 + 0.2 * big + 0.07 * fib;
		vec3 glaze = mix(col * vec3(1.15, 0.95, 0.78), col * vec3(0.6, 0.45, 0.36), smoothstep(0.35, 0.8, mid) * 0.7);
		glaze = mix(glaze, vec3(0.88, 0.5, 0.16), (1.0 - soft) * 0.4);
		vec3 skin = mix(vec3(0.98, 0.86, 0.8), col, 0.42 + 0.35 * soft);
		col = mix(col, mix(glaze, skin, raw), rind);
		col = mix(col, mix(vec3(0.26, 0.1, 0.04), vec3(0.86, 0.42, 0.42), raw), cut * rind * 0.85);
		vec2 cid = floor(g);
		vec2 cq = fract(g) - 0.5;
		float ck = length(cq) * 1.41421;
		float clove = (1.0 - smoothstep(0.09, 0.13 + gw.x, ck)) * step(0.5, fract((cid.x + cid.y) * 0.5 + 0.25)) * rind * (1.0 - raw) * (1.0 - far);
		col = mix(col, vec3(0.13, 0.05, 0.03), clove);
		rough = mix(0.36, 0.2, rind * (1.0 - raw)) + 0.2 * cut * rind + 0.08 * mid;
		spec = 0.5;
		glow = COLOR.rgb * 0.05 * fres;
		hh = fib * 0.0004 + ((1.0 - soft) * 0.0026 - cut * 0.0016 + clove * 0.002) * rind * (1.0 - far);
	}
	// ---- 130 to 134: instruments, gear and gold (finish2_b18.gd)
	if (mode == 130) {                     // struck gold. alpha 1 a face (uv into the printed sheet: its relief); 0 the rim (u reeds round it, v 0..1 across it)
		vec3 base = COLOR.rgb * mix(vec3(1.02, 1.0, 1.05), vec3(1.0, 0.9, 0.72), h3(vec3(sd, 3.0, 9.0)) * 0.55);
		float mot = fb(lp * 26.0 + sd);
		float deep = 0.0;
		float high = 0.0;
		float px = max(length(fwidth(UV)), 1e-6);
		if (al > 0.5) {
			float e = max(0.0007, px * 0.8);
			float h0 = texture(sheet, UV).r;
			vec2 g = vec2(texture(sheet, UV + vec2(e, 0.0)).r - texture(sheet, UV - vec2(e, 0.0)).r, texture(sheet, UV + vec2(0.0, e)).r - texture(sheet, UV - vec2(0.0, e)).r) / (2.0 * e);
			float near = 1.0 - smoothstep(0.002, 0.012, px);
			N = tip75(N, VERTEX, UV, g * 0.0016 * near);
			float soft = textureLod(sheet, UV, max(4.6, log2(px * 2048.0) + 2.0)).r;
			deep = clamp((soft - h0) * 3.2, 0.0, 1.0) + (1.0 - smoothstep(0.1, 0.36, h0));
			high = smoothstep(0.55, 0.95, h0);
			vec2 sc = vec2(lp.x * 0.8 + lp.z * 0.6, lp.z * 0.8 - lp.x * 0.6);
			mot += (n3(vec3(sc.x * 22.0, sc.y * 900.0, sd)) - 0.5) * 0.35 * seen(900.0, w) * smoothstep(0.45, 0.7, n3(lp * 38.0 + sd));   // (pocket scratches)
		} else {
			float see = 1.0 - smoothstep(0.25, 0.9, fwidth(u));
			float band = smoothstep(0.07, 0.15, v) * (1.0 - smoothstep(0.85, 0.93, v));
			float f = fract(u) - 0.5;
			float cut = 1.0 - smoothstep(0.12, 0.34, abs(f));                      // (the groove between two reeds)
			N = tip75(N, VERTEX, UV, vec2(sign(f) * smoothstep(0.02, 0.16, abs(f)) * (1.0 - smoothstep(0.2, 0.42, abs(f))) * 0.0052 * band * see,
					0.021 * (1.0 - smoothstep(0.0, 0.16, v)) - 0.021 * smoothstep(0.84, 1.0, v)));
			deep = mix(0.3, cut * 0.95, see) * band;
			high = 1.0 - band;
		}
		NORMAL = N;
		rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, N), 0.0)).xyz);
		col = gild130(base, min(room130(rv, 0.10 + 0.16 * mot) * (0.84 + 0.22 * mot), 0.9 + 0.1 * mot));
		col = mix(col, vec3(0.34, 0.165, 0.035) * (0.7 + 0.6 * mot), clamp(deep, 0.0, 1.0) * 0.78);
		col = mix(col, mix(base, vec3(1.0, 0.95, 0.74), 0.55), high * 0.3);
		metal = 0.35;
		rough = mix(0.24, 0.58, step(0.5, al)) + 0.16 * mot + 0.24 * deep;   // (a face is flat: smoother, it went all white in the sun)
		spec = 0.55;
	} else if (mode == 131) {              // lacquered brass and plated silver on an instrument. alpha 1 bright, down to 0 a joint: dull, brown at its edges; uv.x the dirt lying there
		vec3 n = normalize(ln);
		float dirt = clamp(UV.x, 0.0, 1.0);
		float joint = 1.0 - al;
		float big = fb(lp * 9.0 + sd);
		float mot = n3(lp * 46.0 + sd);
		vec3 lean = dents130(lp, sd, 0.085, 0.2) + (vec3(n3(lp * 21.0 + sd), n3(lp * 21.0 + sd + 31.0), n3(lp * 21.0 + sd + 57.0)) - 0.5) * 0.085;
		N = sw_tilt(n, lean, VIEW_MATRIX, MODEL_NORMAL_MATRIX);
		NORMAL = N;
		rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, N), 0.0)).xyz);
		float dull = smoothstep(0.58, 0.8, big + 0.35 * joint + 0.2 * dirt);        // (where the lacquer has gone the brass is brown and soft)
		vec3 base = mix(COLOR.rgb, COLOR.rgb * vec3(0.84, 0.72, 0.56), joint * 0.6);
		float blur = 0.035 + 0.1 * mot * mot + 0.24 * joint + 0.16 * dull;
		col = gild130(base, room130(rv, blur) * (0.95 + 0.1 * mot));
		vec3 old = COLOR.rgb * COLOR.rgb * vec3(0.72, 0.56, 0.42);
		col = mix(col, mix(old, col, 0.5), dull * 0.45);
		col = mix(col, old * 0.45, clamp(dirt * (0.55 + 0.7 * mot), 0.0, 1.0) * 0.75);
		float scr = smoothstep(0.76, 0.84, n3(vec3(dot(lp, vec3(0.7, 0.5, 0.5)) * 14.0, dot(lp, vec3(-0.5, 0.8, 0.2)) * 260.0, sd))) * seen(260.0, w) * smoothstep(0.5, 0.75, n3(lp * 13.0 + sd + 4.0));
		col = mix(col, mix(COLOR.rgb, vec3(1.0), 0.35), scr * 0.35);
		metal = 0.32;
		rough = 0.13 + 0.12 * mot + 0.25 * dull + 0.2 * dirt;
		spec = 0.7;
	} else if (mode == 132) {              // varnished tone wood. u metres along the grain, v across it; alpha 0 a rubbed edge. floor(UV2.y): 0 straight ribbon grain, 1 flamed maple, 2 spruce; +4: two halves joined at v = 0
		float kd = floor(UV2.y + 0.0005);
		float sq = fract(UV2.y) * 57.0;
		float seam = step(3.5, kd);
		kd -= 4.0 * seam;
		float side = seam * sign(v);
		float across = mix(v, abs(v), seam);
		float pw = fwidth(v) + fwidth(u);
		float fib = mix(0.5, n3(vec3(u * 13.0, across * 760.0, sq + side)), seen(760.0, pw));
		float wob = n3(vec3(u * 3.0, across * 16.0, sq + side));
		float big = fb(vec3(u * 3.0, across * 9.0, sq + side * 0.3));
		vec3 base = COLOR.rgb;
		if (kd < 0.5) {                        // mahogany and rosewood: ribbons of light and dark, open pores
			float rib = smoothstep(0.25, 0.8, n3(vec3(u * 1.6, across * 85.0 + wob * 1.6, sq + side)));
			rib = mix(0.45, rib, seen(85.0, pw));
			float fine = mix(0.5, n3(vec3(u * 4.0, across * 270.0 + wob * 2.0, sq + 7.0)), seen(270.0, pw));
			float por = smoothstep(0.68, 0.8, n3(vec3(u * 48.0, across * 1100.0, sq + 3.0))) * seen(1100.0, pw);
			col = base * (0.7 + 0.46 * rib + 0.22 * (fine - 0.5) + 0.2 * big);
			col = mix(col, col * vec3(0.5, 0.42, 0.4), por * 0.7 + smoothstep(0.62, 0.8, n3(vec3(u * 0.9, across * 46.0 + wob, sq + 11.0))) * 0.42);
		} else if (kd < 1.5) {                 // flamed maple: tiger stripes across the grain, slanting away from the seam, that shift as you walk past
			float bend = across * 14.0 + 0.9 * n3(vec3(u * 9.0, across * 11.0, sq));
			float str = n3(vec3(u * 74.0 + bend * 1.7, across * 7.0, sq)) * 0.65 + n3(vec3(u * 155.0 + bend * 3.0, across * 13.0, sq + 3.0)) * 0.35;
			float fl = smoothstep(0.3, 0.7, str);
			fl = mix(0.5, fl, seen(60.0, fwidth(u)));
			fl = mix(fl, 1.0 - fl, 0.35 * smoothstep(0.2, 0.8, abs(rv.x)));
			col = base * (0.8 + 0.34 * fl + 0.12 * (fib - 0.5) + 0.22 * (big - 0.5));
			col = mix(col, col * vec3(0.8, 0.62, 0.5), (1.0 - fl) * 0.28);
		} else {                               // spruce: fine straight lines, close by the seam and wider toward the edge
			float rg = pow(abs(across) * 9.0, 0.82) * 62.0 + 0.5 * wob;
			float ln2 = smoothstep(0.5, 0.95, fract(rg)) * (1.0 - smoothstep(0.95, 1.0, fract(rg)));
			ln2 = mix(0.25, ln2, seen(420.0, pw));
			float way = n3(vec3(u * 1.3, across * 95.0 + wob, sq + 21.0));       // (broader bands, light and dark, with the lines)
			col = base * (0.82 + 0.16 * big + 0.2 * mix(0.5, way, seen(95.0, pw)) + 0.06 * (fib - 0.5));
			col = mix(col, col * vec3(0.72, 0.56, 0.42), ln2 * 0.8);
			float silk = smoothstep(0.6, 0.85, n3(vec3(u * 90.0, across * 24.0, sq + 5.0))) * seen(90.0, pw);
			col *= 1.0 + 0.025 * silk;
		}
		col = mix(col, base * 0.3, seam * (1.0 - smoothstep(0.0004, 0.0004 + max(0.0004, pw), abs(v))) * 0.55 * seen(500.0, pw * 0.4));
		float rub = smoothstep(0.35, 0.95, (1.0 - al) + 0.45 * (n3(lp * 40.0 + sq) - 0.5));
		col = mix(col, col * 1.32 + vec3(0.07, 0.05, 0.025), rub * 0.6);
		float glossy = 1.0 - 0.6 * rub - 0.35 * smoothstep(0.55, 0.8, fb(lp * 8.0 + sq + 9.0));
		float shine = max(room130(rv, 0.12) - 0.62, 0.0);
		col = mix(col, vec3(1.0, 0.95, 0.86), clamp(shine * (0.18 + 0.6 * fres) * glossy, 0.0, 0.5));
		float nick = smoothstep(0.82, 0.88, n3(lp * 120.0 + sq)) * smoothstep(0.55, 0.75, n3(lp * 17.0 + sq)) * seen(120.0, w);
		col = mix(col, col * 0.7, nick * 0.4);
		rough = 0.42 + 0.14 * (1.0 - glossy) + 0.1 * rub;   // (the room above is its shine; smoother, a flat face went all white in the sun)
		spec = 0.4;
		hh = (n3(vec3(u * 7.0, v * 30.0, sq)) * 0.00025) - nick * 0.0003;
	} else if (mode == 133) {              // gear: alpha 1 a face, 0 an arris. floor(UV2.y): 0 moulded plastic, 1 powder-coated steel (both: uv.x the dirt lying there), 2 perforated sheet (uv metres), 3 louvres or fins (v metres across them)
		float kd = floor(UV2.y + 0.0005);
		float sq = fract(UV2.y) * 57.0;
		float dirt = kd < 1.5 ? clamp(UV.x, 0.0, 1.0) : 0.12;
		float tex = mix(0.5, n3(lp * 1150.0), seen(1150.0, w));
		float peel = mix(0.5, n3(lp * 520.0 + 3.0), seen(520.0, w));
		float big = fb(lp * 6.0 + sq);
		float steel = step(0.5, kd);
		vec3 base = COLOR.rgb;
		col = base * (0.93 + 0.09 * big + 0.07 * (tex - 0.5) * (1.0 - steel) + 0.12 * (peel - 0.5) * steel);
		col = mix(col, col * vec3(1.02, 0.985, 0.9), smoothstep(0.4, 0.75, fb(lp * 3.1 + sq + 20.0)) * 0.6 * (1.0 - steel));   // (sun-yellowed in patches)
		float up = smoothstep(0.55, 0.95, normalize(ln).y);
		float dust = clamp(up * (0.2 + 0.55 * smoothstep(0.35, 0.75, fb(lp * 14.0 + sq))), 0.0, 1.0);
		col = mix(col, mix(vec3(0.62, 0.59, 0.54), base, 0.45), dust * 0.38);
		float rub = smoothstep(0.42, 0.95, (1.0 - al) * 0.9 + 0.55 * (n3(lp * 55.0 + sq) - 0.42));
		col = mix(col, mix(col * 1.18 + 0.05, vec3(0.64, 0.65, 0.67), steel * smoothstep(0.55, 0.9, rub)), rub * 0.75);
		float scr = smoothstep(0.78, 0.85, n3(vec3(dot(lp, vec3(0.8, 0.3, 0.5)) * 11.0, dot(lp, vec3(-0.3, 0.9, 0.3)) * 330.0, sq))) * smoothstep(0.52, 0.72, n3(lp * 8.0 + sq + 4.0)) * seen(330.0, w);
		col = mix(col, col * 0.5 + 0.3, scr * 0.4);
		float hole = 0.0;
		if (kd > 1.5 && kd < 2.5) {
			vec2 c = UV / vec2(0.0125, 0.01082);
			c.x += 0.5 * mod(floor(c.y), 2.0);
			vec2 f = fract(c) - 0.5;
			f *= vec2(1.0, 0.8656);
			float d = length(f);
			float aa = max(length(fwidth(UV)) / 0.0125, 0.02);
			hole = 1.0 - smoothstep(0.34 - aa, 0.34 + aa, d);
			hole = mix(hole, 0.4, smoothstep(0.35, 1.0, aa));
			col = mix(col, base * 0.16, hole);
			col += (1.0 - hole) * (1.0 - smoothstep(0.34, 0.46, d)) * smoothstep(0.0, 0.3, -f.y) * 0.09 * (1.0 - smoothstep(0.2, 0.6, aa));
		} else if (kd > 2.5) {
			float f = fract(v / 0.0085);
			float aa = seen(118.0, fwidth(v));
			float slot = smoothstep(0.42, 0.5, f) * (1.0 - smoothstep(0.93, 1.0, f));
			col *= mix(0.62, 1.0 - 0.86 * slot + 0.12 * (1.0 - smoothstep(0.0, 0.42, f)) * (1.0 - slot), aa);
			hole = slot * aa;
		}
		float grime = clamp(dirt * (0.5 + 0.8 * n3(lp * 70.0 + 3.0)), 0.0, 1.0);
		col = mix(col, col * vec3(0.42, 0.39, 0.36), grime * 0.85);
		col *= mix(1.0, room130(rv, 0.35), 0.1 + 0.08 * steel);
		rough = mix(0.44, 0.38, steel) + 0.1 * tex + 0.3 * grime + 0.25 * dust * up + 0.4 * hole - 0.08 * rub;
		spec = 0.45 * (1.0 - hole);
		hh = tex * 0.00005 * (1.0 - steel) + peel * 0.00009 * steel - hole * 0.0002;
	} else if (mode == 134) {              // print. floor(UV2.y) 0: a sticker (uv metres from its top left corner, UV2.x its width, alpha its height x 5): rows of small print, a bar code
		float kd = floor(UV2.y + 0.0005);      // 1: a stick of dynamite in waxed paper (u once round, v metres up it; alpha 0 the crimped end)
		float sq = fract(UV2.y) * 57.0;
		if (kd < 0.5) {
			vec2 q = UV;
			vec2 sz = vec2(UV2.x, al * 0.2);
			float px = max(fwidth(q.x), fwidth(q.y));
			float ink = 0.0;
			vec2 m = min(q, sz - q);
			float edge = min(m.x, m.y);
			ink = max(ink, line(edge - 0.0022, 0.0005) * step(0.0015, sz.y - 0.012));
			float pitch = 0.0052;
			float row = floor((q.y - 0.0048) / pitch);
			float fy = (q.y - 0.0048) / pitch - row;
			float bars = step(0.5, h3(vec3(sq, 1.0, 2.0))) * step(0.03, sz.y);          // (a bar code at the foot of a tall one)
			float code = bars * step(sz.y - 0.0165, q.y);
			float word = floor(q.x / 0.0105 + h3(vec3(row, sq, 4.0)));
			float wx = fract(q.x / 0.0105 + h3(vec3(row, sq, 4.0)));
			float len = step(q.x, sz.x - 0.0055 - sz.x * 0.45 * h3(vec3(row, sq, 8.0))) * step(0.0055, q.x);
			float glyph = step(0.42, h3(vec3(floor(q.x / 0.00105), row, floor(fy * 5.0) + sq))) ;
			float txt = step(0.22, fy) * step(fy, 0.74) * step(0.1, wx) * step(wx, 0.62 + 0.38 * h3(vec3(word, row, sq))) * len * step(q.y, sz.y - 0.0052 - bars * 0.0125) * step(0.0, row);
			ink = max(ink, txt * mix(0.55, 0.95 * glyph, seen(900.0, px)) * (1.0 - code));
			float bx = step(0.35, h3(vec3(floor((q.x - 0.0055) / 0.0008), sq, 6.0))) * step(0.0055, q.x) * step(q.x, sz.x * 0.72);
			ink = max(ink, code * mix(0.6, bx, seen(1250.0, px)) * step(q.y, sz.y - 0.0042));
			float worn = smoothstep(0.62, 0.8, fb(lp * 60.0 + sq));
			col *= 0.94 + 0.08 * n3(lp * 40.0 + sq);
			vec3 inkc = col.r + col.g + col.b > 1.4 ? vec3(0.09, 0.09, 0.11) : vec3(0.86, 0.87, 0.88);
			col = mix(col, inkc, ink * (0.9 - 0.45 * worn));
			col = mix(col, col * vec3(0.8, 0.75, 0.66), (1.0 - smoothstep(0.0, 0.004, edge)) * 0.45);
			rough = 0.42 + 0.2 * worn;
			spec = 0.4;
		} else {
			float turn = u + v * 3.1 + sd * 0.1;                                      // (the sheet is rolled on a slant: its edge winds up the stick)
			float lap = fract(turn);
			float seamd = min(lap, 1.0 - lap);
			vec3 cyl = vec3(cy.x * 0.046, v, cy.y * 0.046);
			float wr = fb(vec3(cy.xy * 1.7, v * 11.0) + sq);
			float cr = 1.0 - smoothstep(0.0, 0.16, abs(n3(vec3(cy.xy * 2.6 + sq, v * 26.0)) - 0.5));
			float fibre = mix(0.5, n3(vec3(cy.xy * 40.0, v * 380.0) + sq), seen(380.0, w));
			float end = smoothstep(0.0, 1.0, 1.0 - al);
			col *= 0.8 + 0.3 * wr + 0.14 * (fibre - 0.5);
			col = mix(col, col * vec3(0.62, 0.52, 0.5), (1.0 - smoothstep(0.0, 0.05, lap)) * 0.75);
			col = mix(col, col * 1.18 + vec3(0.05, 0.03, 0.02), smoothstep(0.9, 1.0, lap) * 0.6);
			col = mix(col, mix(col, vec3(0.86, 0.62, 0.45), 0.5), smoothstep(0.7, 0.84, n3(vec3(cy.xy * 6.0, v * 40.0) + sq + 9.0)) * 0.16);   // (rubbed through to the kraft)
			col = mix(col, col * 0.72, cr * 0.28 * smoothstep(0.4, 0.7, wr));
			col *= 1.0 - 0.35 * end;
			float wax = max(room130(rv, 0.3) - 0.6, 0.0);
			col = mix(col, vec3(1.0, 0.9, 0.84), clamp(wax * (0.12 + 0.35 * fres), 0.0, 0.35));
			rough = 0.42 + 0.22 * wr;
			spec = 0.42;
			hh = wr * 0.0009 - cr * 0.00035 + smoothstep(0.0, 0.03, lap) * 0.0005 + fibre * 0.00005;
		}
	}
	// (135 to 139: home and bakery things, finish2_b17.gd. The whole part of UV2.y is a kind, the rest its seed)
	float kind = floor(UV2.y + 0.0005);
	float s17 = fract(UV2.y + 0.0005) * 57.0;
	if (mode == 135) {                     // from the oven and the piping bag. 0 flaky crust, 1 buttercream, 2 fondant, 3 a cupcake's paper, 4 a cake's top, 5 a rolled wafer, 6 a sprinkle
		float a1 = n3(lp * 27.0 + s17);
		float a2 = mix(0.5, n3(lp * 95.0 + s17), seen(95.0, w));
		float a3 = mix(0.5, n3(lp * 330.0 + s17), seen(330.0, w));
		if (kind < 0.5) {
			// rolls of buttered dough: where one comes out from under the next its cut sheets show, pale; egg-washed and browned on the crowns
			float x = u + (a1 - 0.5) * 0.16;
			float open_ = 1.0 - smoothstep(0.08, 0.5, x);
			float sheets = 0.5 + 0.5 * cos(x * 52.0 + a2 * 2.4);
			sheets = mix(0.5, sheets, smoothstep(0.7, 0.25, fwidth(u) * 52.0));
			float strand = n3(vec3(u * 5.0 + s17, v * 46.0 + a1 * 2.0, s17));
			float br = al + (a1 - 0.5) * 0.42 + (a2 - 0.5) * 0.2 + (strand - 0.5) * 0.26 + 0.3 * smoothstep(0.45, 1.0, u) - 0.42 * (1.0 - smoothstep(0.0, 0.42, x));
			float skin_ = smoothstep(0.045, 0.0, abs(n3(vec3(u * 3.0, v * 13.0, s17) + a1 * 0.8) - 0.5)) * smoothstep(0.35, 0.7, u);   // (its top skin cracked into flakes)
			vec3 pale = mix(col, vec3(0.98, 0.86, 0.60), 0.62);
			vec3 dark = col * vec3(0.60, 0.40, 0.25);
			col = mix(mix(pale, col, smoothstep(0.0, 0.5, br)), dark, smoothstep(0.52, 1.08, br));
			col = mix(col, mix(vec3(0.80, 0.52, 0.22), vec3(1.0, 0.91, 0.68), sheets), open_ * 0.78);
			col = mix(col, vec3(0.99, 0.84, 0.55), skin_ * 0.45);
			float blis = smoothstep(0.62, 0.84, a2) * (1.0 - open_);
			col = mix(col, col * vec3(0.8, 0.62, 0.48), blis * 0.4);
			col *= mix(0.42, 1.0, smoothstep(0.0, 0.16, u)) * (0.95 + 0.1 * a3);
			rough = mix(0.34, 0.75, max(open_, skin_)) + 0.12 * a3;
			spec = 0.45;
			glow = col * vec3(0.10, 0.06, 0.02) * (0.4 + fres);
			hh = sheets * open_ * 0.0011 + blis * 0.0007 + strand * 0.0010 - skin_ * 0.0006 + a1 * 0.0012;
		} else if (kind < 1.5) {
			// buttercream: drawn lines where the nozzle dragged it, a few burst bubbles, light soaking in
			float drag = n3(vec3(u * 9.0, v * 6.0, s17)) * 0.6 + n3(vec3(u * 26.0, v * 9.0, s17 + 3.0)) * 0.4;
			float pit = smoothstep(0.86, 0.93, n3(lp * 110.0 + s17)) * seen(110.0, w);
			vec3 deep = col * mix(vec3(0.86, 0.60, 0.62), col, 0.35);
			col = mix(deep, mix(col, vec3(1.0, 0.99, 0.97), 0.22), smoothstep(0.0, 0.95, al));
			col *= 0.95 + 0.07 * drag + 0.04 * a1;
			col = mix(col, deep, pit * 0.35);
			rough = 0.42 + 0.16 * drag;
			spec = 0.42;
			glow = COLOR.rgb * vec3(0.10, 0.075, 0.07) * (0.35 + al + 0.8 * fres);
			hh = drag * 0.0005 * seen(60.0, w) - pit * 0.0004 + a1 * 0.0006;
		} else if (kind < 2.5) {
			// fondant: smoothed by hand, a bloom of sugar, never quite flat
			float hand = fb(vec3(u * 5.0, v * 9.0, s17));
			float dust = a3 * smoothstep(0.35, 0.75, n3(lp * 9.0 + s17));
			col *= mix(0.80, 1.0, al);
			col = mix(col, col * vec3(0.965, 0.94, 0.90), smoothstep(0.35, 0.8, hand) * 0.6);
			col += 0.025 * dust;
			rough = 0.46 + 0.22 * dust - 0.06 * hand;
			spec = 0.42;
			glow = COLOR.rgb * vec3(0.045, 0.038, 0.032) * (0.5 + 1.4 * fres);
			hh = hand * 0.0030 + a1 * 0.0004 + a3 * 0.00005;
		} else if (kind < 3.5) {
			// a paper case: pressed pleats, broad printed stripes, a line at its lip, butter soaked up from its foot
			float px = fwidth(u) + 0.0001;
			float st = abs(fract(u / 4.0) - 0.5) * 4.0;                     // (0 mid stripe .. 2 mid the other: one stripe two pleats wide)
			float print_ = smoothstep(1.0 - px, 1.0 + px, st);
			float pv = fwidth(v) + 0.0001;
			float band = smoothstep(0.915 - pv, 0.915, v) * (1.0 - smoothstep(0.945, 0.945 + pv, v));
			float fibre = n3(vec3(lp * 210.0)) * seen(210.0, w) + n3(vec3(u * 3.0, v * 70.0, s17)) * 0.5;
			vec3 ink = COLOR.rgb;
			vec3 paper = vec3(0.985, 0.965, 0.935);
			float worn = smoothstep(0.78, 0.95, a2 + 0.2 * al);
			col = mix(paper, ink, max(1.0 - print_, band) * (1.0 - 0.35 * worn));
			float fold = abs(fract(u) - 0.5) * 2.0;                          // (1 down in a pleat, 0 on its back)
			col *= mix(1.0, 0.64, smoothstep(0.35, 1.0, fold));
			col = mix(col, vec3(1.0), (1.0 - smoothstep(0.0, 0.16, fold)) * 0.18);
			float soak = smoothstep(0.30, 0.10, v + 0.16 * (fb(vec3(u * 0.35, v * 3.0, s17)) - 0.5) * 2.0);
			col = mix(col, col * vec3(0.94, 0.83, 0.64), soak * 0.6);
			col = mix(col, paper, smoothstep(0.985, 0.992, v) * 0.8);
			col *= 0.95 + 0.08 * fibre;
			rough = mix(0.72, 0.38, soak);
			spec = 0.32;
			glow = col * 0.05 * (1.0 - soak);
			hh = fibre * 0.0004 - soak * 0.0003;
		} else if (kind < 4.5) {
			// sponge risen over the lip: a thin browned skin, open crumb where it split
			float split = smoothstep(0.60, 0.72, fb(vec3(lp * vec3(13.0, 20.0, 13.0)) + s17));
			float hole = smoothstep(0.62, 0.9, n3(lp * 95.0 + s17) * 0.65 + n3(lp * 210.0 + s17) * 0.45) * seen(120.0, w);
			float br = clamp(al + (a1 - 0.5) * 0.5 + (a2 - 0.5) * 0.2, 0.0, 1.0);
			vec3 crumb = mix(col, vec3(0.99, 0.84, 0.52), 0.7);
			col = mix(mix(col, vec3(0.97, 0.76, 0.40), 0.45), col * vec3(0.62, 0.42, 0.27), smoothstep(0.35, 1.05, br));
			col = mix(col, crumb, split * 0.75);
			col *= 1.0 - 0.30 * hole * (0.25 + 0.75 * split);
			rough = 0.68 + 0.15 * split;
			spec = 0.3;
			hh = -hole * 0.0013 * (0.3 + 0.7 * split) - split * 0.0024 + a1 * 0.0035 + a2 * 0.0010;
		} else if (kind < 5.5) {
			// a rolled wafer: a thin sheet wound on itself, a band of chocolate running round it, toasted at its lip
			float wind = fract(u + v * 2.4);
			float pw = fwidth(v) * 2.4 + 0.004;
			float choc = smoothstep(0.30 - pw, 0.30 + pw, wind) * (1.0 - smoothstep(0.62 - pw, 0.62 + pw, wind));
			float seam = 1.0 - smoothstep(0.0, 0.012 + pw, abs(wind - 0.985));
			float grid = n3(vec3(u * 40.0, v * 60.0, s17));
			col = mix(col * vec3(0.90, 0.82, 0.74), mix(col, vec3(1.0, 0.86, 0.60), 0.45), a1 * 0.5 + a2 * 0.5);
			col = mix(col, col * vec3(0.72, 0.52, 0.36), smoothstep(0.86, 1.0, v) * 0.55);
			col = mix(col, vec3(0.36, 0.19, 0.11) * (0.9 + 0.2 * a2), choc * 0.92);
			col *= 1.0 - 0.45 * seam;
			rough = mix(0.62, 0.40, choc);
			spec = 0.4;
			hh = grid * 0.0004 + choc * 0.0005 - seam * 0.0014;
		} else {
			// a sprinkle: hard sugar, a little rubbed where it lay with the others
			col *= 0.92 + 0.14 * a2;
			col = mix(col, vec3(1.0), smoothstep(0.62, 0.9, a3) * 0.12 + smoothstep(1.0, 1.4, room(rv, 0.12)) * 0.25);
			rough = 0.24 + 0.2 * a2;
			spec = 0.55;
			glow = COLOR.rgb * 0.04;
			hh = a2 * 0.0004;
		}
	} else if (mode == 136) {              // candle wax (u once round, v metres up; alpha how thin). 0 the candle, 1 the wax still wet round its wick, 2 a run set hard
		float cl = fb(lp * 11.0 + s17);
		float grain = mix(0.5, n3(lp * 190.0 + s17), seen(190.0, w));
		float knock = smoothstep(0.66, 0.80, n3(vec3(cy.xy * 3.4, v * 16.0) + s17)) * step(kind, 0.5);
		float scuff = smoothstep(0.62, 0.8, n3(vec3(cy.xy * 5.0, v * 260.0) + s17)) * smoothstep(0.5, 0.75, n3(vec3(cy.xy * 2.0, v * 9.0) + s17 + 4.0)) * seen(260.0, w) * step(kind, 0.5);
		col *= 0.94 + 0.10 * cl;
		col = mix(col, col * vec3(0.93, 0.84, 0.66), smoothstep(0.45, 0.75, cl) * 0.35 + smoothstep(0.05, 0.0, v) * 0.45);
		col = mix(col, vec3(1.0, 0.985, 0.95), knock * 0.10 + scuff * 0.30);       // (bloomed white where it was knocked)
		col = mix(col, vec3(1.0, 0.86, 0.62), al * 0.30);                           // (thin: the light warms it)
		if (kind > 0.5 && kind < 1.5) {
			col = mix(col, vec3(0.95, 0.76, 0.44), 0.55 + 0.25 * cl);
			col = mix(col, vec3(0.16, 0.12, 0.09), smoothstep(0.80, 0.86, n3(lp * 160.0 + s17)) * 0.65 * seen(160.0, w) * al);   // (bits of burnt wick in it)
			col += vec3(1.0, 0.97, 0.9) * smoothstep(1.0, 1.4, room(rv, 0.06)) * 0.3;
			rough = 0.09;
			spec = 0.6;
			hh = cl * 0.0014;
		} else {
			col += vec3(1.0, 0.97, 0.9) * smoothstep(0.95, 1.4, room(rv, 0.25)) * 0.07;
			rough = mix(0.40, 0.24, step(1.5, kind)) + 0.18 * grain + 0.25 * max(knock, scuff);
			spec = 0.5;
			hh = cl * 0.0030 + grain * 0.00016 - knock * 0.0005 - scuff * 0.0002;
		}
		glow = COLOR.rgb * vec3(0.17, 0.115, 0.055) * (0.18 + 1.35 * al + 1.1 * fres);
	} else if (mode == 137) {              // a book. 0 its leaves on edge (u metres across them, v along), 1 bookcloth, 2 a silk headband, 3 gilt (alpha 0 rubbed)
		float a1 = fb(lp * 9.0 + s17);
		float a2 = mix(0.5, n3(lp * 120.0 + s17), seen(120.0, w));
		if (kind < 0.5) {
			// hundreds of thin leaves: fine lines, each a shade of its own, that swell and close a little along their way; coarser
			// ones show through from further off, none dark
			float wavy = (n3(vec3(v * 7.0, u * 60.0, s17)) - 0.5) * 0.0008 + (n3(vec3(v * 23.0, u * 150.0, s17 + 3.0)) - 0.5) * 0.0002;
			float x = u + wavy;
			float px = fwidth(x) + 0.000001;
			float t0 = n3(vec3(x * 2600.0, v * 4.0, s17)) - 0.5;
			float t1 = n3(vec3(x * 1250.0 + 7.0, v * 3.0, s17)) - 0.5;
			float t2 = n3(vec3(x * 620.0 + 3.0, v * 2.0, s17)) - 0.5;
			float t3 = n3(vec3(x * 300.0 + 5.0, v * 1.5, s17)) - 0.5;
			float k0 = seen(2600.0, px);
			float k1 = seen(1250.0, px);
			float k2 = seen(620.0, px);
			float k3 = seen(300.0, px);
			float leaf = t0 * 1.0 * k0 + t1 * 1.0 * k1 + t2 * mix(1.0, 0.40, k1) * k2 + t3 * mix(0.30, 0.12, k2) * k3;
			col *= 0.93 + 0.32 * leaf;
			col *= mix(vec3(0.84, 0.79, 0.70), vec3(1.0), smoothstep(0.40, 0.90, al));     // (darker toward its edges, where the air gets in)
			col = mix(col, col * vec3(0.96, 0.89, 0.76), smoothstep(0.45, 0.8, a1) * 0.6);
			col = mix(col, col * vec3(0.86, 0.68, 0.46), smoothstep(0.80, 0.90, n3(lp * 105.0 + s17)) * 0.30);      // (foxed)
			rough = 0.86;
			spec = 0.2;
			hh = (t0 * k0 + t1 * k1) * 0.00016;
		} else if (kind < 1.5) {
			float f = 820.0;
			float k1 = seen(f / 6.28318, w);
			float over = sin(u * f) * sin(v * f);
			float yarn = mix(0.5, over > 0.0 ? n3(vec3(floor(u * f / 3.14159), v * 22.0, s17)) : n3(vec3(floor(v * f / 3.14159) + 40.0, u * 22.0, s17 + 4.0)), k1);
			float edge = 1.0 - al;
			float rub = smoothstep(0.50, 0.68, edge * 0.92 + (n3(lp * 95.0 + s17) - 0.5) * 0.46 + (a2 - 0.5) * 0.18);   // (through to the board: brown as worn leather)
			float hand = smoothstep(0.52, 0.78, a1);
			col *= 0.90 + 0.20 * yarn + 0.10 * (a1 - 0.5);
			col = mix(col, col * vec3(0.80, 0.78, 0.78), hand * 0.35);
			col = mix(col, mix(col, vec3(0.40, 0.23, 0.12), 0.72) * (0.86 + 0.28 * yarn), rub);
			rough = 0.62 + 0.14 * yarn - 0.12 * hand;
			spec = 0.34;
			hh = over * 0.00016 * k1 + yarn * 0.00012 - rub * 0.0003 + a1 * 0.0007;
		} else if (kind < 2.5) {
			float x = u / 0.0042;
			float t = step(0.5, fract(x * 0.5));
			float px = clamp(fwidth(x), 0.0, 1.0);
			col = mix(mix(col, vec3(0.94, 0.89, 0.76), t), mix(col, vec3(0.94, 0.89, 0.76), 0.5), smoothstep(0.5, 1.0, px));
			float r = abs(fract(x) - 0.5) * 2.0;
			col *= 1.0 - 0.45 * smoothstep(0.55, 1.0, r) * (1.0 - px);
			rough = 0.45;
			spec = 0.45;
			hh = -r * r * 0.0006 * (1.0 - px);
		} else {
			float worn = smoothstep(0.56, 0.70, n3(lp * 46.0 + s17) * 0.6 + n3(lp * 150.0) * 0.4 + 0.22 * (1.0 - al));
			float rm = room(rv, 0.16);
			vec3 leafc = col * (0.62 + 0.62 * rm) * (0.92 + 0.14 * a1);
			col = mix(leafc, vec3(0.34, 0.20, 0.10), worn * 0.62);
			metal = 0.35 * (1.0 - worn);
			rough = mix(0.28, 0.7, worn);
			spec = 0.6;
			glow = leafc * 0.05 * (1.0 - worn);
			hh = -worn * 0.0002 + a2 * 0.0001;
		}
	} else if (mode == 138) {              // a table lamp. 0 its glazed pot (u once round, v metres up; alpha 0: the glaze broke thin there), 1 linen on its shade (v foot to top), 2 the shade's lining
		if (kind < 0.5) {
			float big = fb(vec3(cy.xy * 1.3, v * 6.0) + s17);
			float run_ = n3(vec3(cy.xy * 7.0, v * 5.0) + s17);                 // (runs, drawn down)
			float speck = smoothstep(0.80, 0.88, n3(lp * 130.0 + s17)) * seen(130.0, w);
			float crz = min(abs(n3(lp * 42.0 + s17) - 0.5), abs(n3(lp * 42.0 + s17 + 40.0) - 0.5));
			float craze = (1.0 - smoothstep(0.0, 0.010 + w * 20.0, crz)) * seen(120.0, w);
			vec3 deep = col * vec3(0.50, 0.66, 0.80);
			vec3 light_ = mix(col, vec3(0.80, 0.93, 0.98), 0.42);
			float t = clamp(big * 0.62 + run_ * 0.42, 0.0, 1.0);
			col = mix(deep, mix(col, light_, smoothstep(0.55, 0.85, t)), smoothstep(0.22, 0.60, t));
			float thin = smoothstep(0.35, 0.75, (1.0 - al) + 0.3 * (run_ - 0.5));
			col = mix(col, vec3(0.66, 0.46, 0.29) * (0.85 + 0.3 * n3(lp * 90.0 + s17)), thin * 0.80);
			col = mix(col, deep * 0.7, speck * 0.28 + craze * 0.16);
			float rm = room(rv, 0.05);
			col *= mix(1.0, rm, 0.10);
			col += vec3(0.95, 0.98, 1.0) * (smoothstep(1.0, 1.4, rm) * 0.12 + fres * 0.14);
			rough = 0.15 + 0.10 * run_ + 0.25 * thin;
			spec = 0.6;
			hh = big * 0.0022 + run_ * 0.0007 - craze * 0.00006;
		} else {
			float around = u * 1.95;
			float up = lp.y;
			float f = 1500.0;
			float k1 = seen(f / 6.28318, w);
			float over = sin(around * f) * sin(up * f);
			float ya = n3(vec3(floor(around * f / 3.14159), up * 16.0, s17));
			float yb = n3(vec3(floor(up * f / 3.14159) + 40.0, around * 16.0, s17 + 4.0));
			float yarn = mix(0.5, over > 0.0 ? ya : yb, k1);
			float slub = n3(vec3(around * 7.0, up * 230.0, s17)) * 0.55 + n3(vec3(around * 230.0, up * 7.0, s17 + 5.0)) * 0.45;
			slub = mix(0.5, slub, seen(230.0, w));
			col *= 0.90 + 0.10 * yarn + 0.14 * (slub - 0.3);
			col = mix(col, col * vec3(0.94, 0.89, 0.80), smoothstep(0.42, 0.72, fb(lp * 5.0 + s17)) * 0.55);
			// the wires it is stretched on press through, and the side it is glued shut
			float rib = abs(fract(u * 8.0) - 0.5) * 2.0;
			float wire = smoothstep(0.955, 1.0, rib);
			col *= 1.0 - wire * (kind < 1.5 ? 0.09 : 0.30);
			if (kind < 1.5) {
				float glue = line(u - 0.75 - 0.0045, 0.0020) * 0.14;
				col *= 1.0 - glue;
				hh = over * 0.00010 * k1 + slub * 0.00030 + wire * 0.0009 + step(0.7455, u) * step(u, 0.7545) * 0.0006;
			} else {
				col *= vec3(1.0, 0.975, 0.92) * 0.94;
				hh = wire * 0.0012;
			}
			rough = 0.88;
			spec = 0.2;
			glow = COLOR.rgb * vec3(0.050, 0.042, 0.030);
			back = vec3(0.22, 0.18, 0.12);
		}
	} else if (mode == 139) {              // a stuffed toy's pile (lp is enough: a body without UVs has it too; alpha 0: down in a seam)
		float clump = n3(lp * 62.0 + s17);
		vec3 q = lp + (vec3(clump, n3(lp * 62.0 + 9.0), n3(lp * 62.0 + 21.0)) - 0.5) * 0.010;   // (tufts leaning every way)
		float tuft = n3(q * vec3(330.0, 150.0, 330.0));
		float hair = n3(q * vec3(900.0, 380.0, 900.0));
		float k1 = seen(330.0, w);
		float k2 = seen(900.0, w);
		tuft = mix(0.5, tuft, k1);
		hair = mix(0.5, hair, k2);
		float pile = tuft * 0.65 + hair * 0.35;
		col *= mix(0.66, 1.0, smoothstep(0.0, 0.85, al));
		col *= 0.89 + 0.40 * pile + 0.10 * (clump - 0.5);
		float dark_ = 1.0 - smoothstep(0.05, 0.30, dot(COLOR.rgb, vec3(0.333)));
		col = mix(col, col + vec3(0.10, 0.10, 0.115) * (0.4 + 0.6 * COLOR.rgb), smoothstep(0.10, 0.75, fres) * (0.75 + 0.3 * dark_));   // (light caught in the tips, along its outline)
		rough = 0.95;
		spec = 0.14;
		hh = pile * 0.0022 * k1 + clump * 0.0016;
	}
	if (mode == 125 || mode == 126) {      // 125 field stone, 126 fire brick; UV2.x 1 the mortar between. UV.x soot, UV.y how deep in a joint; alpha 0 a rubbed edge
		vec3 n = normalize(ln);
		float mor = UV2.x;
		bool stone = mode == 125;
		float e = max(0.0008, w * 0.8);
		float calm = 1.0 - smoothstep(0.003, 0.012, w);
		float h0 = stone ? rock125(lp, sd, mor, w) : brick126(lp, sd, mor, w);
		if (calm > 0.0) {
			vec3 px = lp + vec3(e, 0.0, 0.0); vec3 py = lp + vec3(0.0, e, 0.0); vec3 pz = lp + vec3(0.0, 0.0, e);
			vec3 slope = (stone ? vec3(rock125(px, sd, mor, w), rock125(py, sd, mor, w), rock125(pz, sd, mor, w))
				: vec3(brick126(px, sd, mor, w), brick126(py, sd, mor, w), brick126(pz, sd, mor, w))) - h0;
			N = sw_tilt(n, slope / e * calm * 0.9, VIEW_MATRIX, MODEL_NORMAL_MATRIX);
			NORMAL = N;
		}
		float gr = mix(0.5, n3(lp * 330.0), seen(330.0, w));
		float big = n3(lp * 6.0 + sd);
		float mid = n3(lp * 27.0 + sd);
		if (mor > 0.5) {
			col *= 0.74 + 0.2 * big + 0.16 * mid + 0.3 * gr;
			col = mix(col, vec3(0.34, 0.31, 0.28), smoothstep(0.74, 0.84, n3(lp * 190.0)) * 0.6 * seen(190.0, w));   // (grit)
		} else if (stone) {
			float bed = n3(vec3(lp.x * 5.0, lp.y * 46.0 + 3.0 * n3(lp * 9.0 + sd), lp.z * 5.0) + sd);
			col *= 0.62 + 0.18 * big + 0.24 * mid + 0.18 * bed + 0.32 * gr;
			col = mix(col, col * vec3(1.16, 0.98, 0.74), smoothstep(0.55, 0.85, n3(lp * 9.0 + sd + 20.0)) * 0.42);   // (iron in it)
			col = mix(col, col * vec3(0.8, 0.88, 0.98), smoothstep(0.5, 0.8, n3(lp * 4.0 + sd + 60.0)) * 0.3);
			col = mix(col, vec3(0.8, 0.78, 0.73), smoothstep(0.82, 0.9, n3(lp * 390.0 + 7.0)) * 0.45 * seen(390.0, w));
			col = mix(col, vec3(0.15, 0.14, 0.135), smoothstep(0.8, 0.9, n3(lp * 420.0 + 19.0)) * 0.45 * seen(420.0, w));
			col *= 0.88 + 0.2 * smoothstep(0.001, 0.007, h0);
		} else {
			float fire = n3(lp * 11.0 + sd);
			col *= 0.72 + 0.26 * fire + 0.16 * mid + 0.2 * gr;
			col = mix(col, col * vec3(0.62, 0.52, 0.52), smoothstep(0.6, 0.8, n3(lp * vec3(9.0, 30.0, 9.0) + sd + 9.0)) * 0.55);
			col = mix(col, vec3(0.74, 0.62, 0.46), smoothstep(0.8, 0.88, n3(lp * 230.0 + sd)) * 0.5 * seen(230.0, w));
			col = mix(col, vec3(0.12, 0.09, 0.085), smoothstep(0.84, 0.9, n3(lp * 170.0 + sd + 4.0)) * 0.7 * seen(170.0, w));
		}
		float rub = (1.0 - mor) * smoothstep(0.4, 0.85, (1.0 - al) + 0.6 * (n3(lp * 52.0 + sd) - 0.5));
		col = mix(col, col * 1.18 + 0.04, rub * 0.7);
		// lime smeared over a stone's edge; the dust of a joint
		col = mix(col, vec3(0.7, 0.66, 0.57) * (0.7 + 0.4 * gr), (1.0 - mor) * smoothstep(0.25, 0.8, UV.y) * smoothstep(0.35, 0.65, n3(lp * 31.0 + 5.0)) * 0.55);
		col *= 1.0 - 0.3 * smoothstep(0.4, 1.0, UV.y);
		// soot: thick in the hollows, thin on what sticks out; burnt off pale where it was hottest
		float s0 = clamp(UV.x * (0.72 + 0.62 * n3(lp * vec3(13.0, 6.0, 13.0) + 3.0) - 0.25 * rub), 0.0, 1.0);
		col = mix(col, vec3(0.032, 0.029, 0.028) * (0.8 + 0.8 * gr), smoothstep(0.02, 0.95, s0) * 0.95);
		rough = 0.93 - 0.08 * rub;
		spec = 0.2;
	} else if (mode == 127) {              // old paint on weathered boards (u, v metres along and across the grain; u about 100 a sawn end; alpha 0 an edge)
		float edge = 1.0 - al;
		vec3 paint = col;
		if (u > 50.0) {
			vec2 q = UV - vec2(100.0, 0.0);
			float yr = 0.5 + 0.5 * sin((length(q + vec2(0.03, 0.05)) + 0.004 * n3(vec3(q * 40.0, sd))) * 1100.0);
			col = vec3(0.4, 0.36, 0.31) * (0.66 + 0.26 * yr * seen(175.0, w) + 0.24 * n3(vec3(q * 70.0, sd)));
			col = mix(col, paint * 0.86, smoothstep(0.5, 0.62, n3(vec3(q * 26.0, sd + 2.0))) * 0.85);
			rough = 0.9;
		} else {
			float pw = max(fwidth(v), 1e-5);
			vec3 f = flake127(UV, sd, edge, pw);
			float big = fb(vec3(u * 1.4, v * 4.0, sd + 2.0));
			vec3 wood = mix(vec3(0.545, 0.52, 0.475), vec3(0.47, 0.395, 0.31), smoothstep(0.45, 0.72, n3(vec3(u * 3.0, v * 30.0, sd + 8.0)))) * (0.66 + 0.56 * f.z);
			wood = mix(wood, wood * 0.34, check75(UV, sd, w) * 0.9);
			vec3 coat = paint * (0.9 + 0.12 * big + 0.05 * (n3(vec3(u * 9.0, v * 140.0, sd + 9.0)) - 0.5));
			coat = mix(coat, coat * vec3(0.87, 0.82, 0.72), smoothstep(0.46, 0.8, n3(vec3(u * 2.0, v * 11.0, sd + 14.0))) * 0.55);   // (yellowed, and grubby)
			float x = abs(fract(u * 46.0 + 1.6 * n3(vec3(UV * vec2(20.0, 160.0), sd))) - 0.5);
			coat *= 1.0 - 0.16 * (1.0 - smoothstep(0.0, 0.06, x)) * seen(110.0, w) * smoothstep(0.5, 0.75, n3(vec3(u * 6.0, v * 40.0, sd + 21.0)));
			coat = mix(coat, coat * 1.05 + 0.02, f.y * 0.8);
			col = mix(wood, coat, f.x);
			col *= 1.0 - 0.24 * (1.0 - f.x) * smoothstep(0.7, 0.0, f.z);
			float e = max(0.0006, w * 0.8);
			float h0 = wood127(UV, sd, edge, pw);
			N = tip75(N, VERTEX, UV, vec2(wood127(UV + vec2(e, 0.0), sd, edge, pw) - h0, wood127(UV + vec2(0.0, e), sd, edge, pw) - h0) / e * 0.8);
			NORMAL = N;
			rough = mix(0.88, 0.58, f.x);
		}
		spec = 0.25;
	} else if (mode == 128 && u > 50.0) {  // loose hay (u - 100, v metres)
		float pw = max(length(fwidth(UV)) * 0.7, 1e-5);
		vec2 q = UV - vec2(100.0, 0.0);
		vec2 h0 = hay128(q, sd, pw);
		float e = max(0.0007, pw * 0.7);
		N = tip75(N, VERTEX, UV, vec2(hay128(q + vec2(e, 0.0), sd, pw).x - h0.x, hay128(q + vec2(0.0, e), sd, pw).x - h0.x) * 0.0011 / e);
		NORMAL = N;
		col *= 0.2 + 0.92 * h0.x;
		vec3 pale = min(col * vec3(1.24, 1.22, 1.3), vec3(0.95));
		col = mix(col, pale, smoothstep(0.55, 0.95, h0.y));
		col = mix(col, col * vec3(0.8, 0.86, 0.66), smoothstep(0.24, 0.08, h0.y) * 0.8);   // (some of it cut green)
		col *= 0.74 + 0.5 * n3(vec3(q * 7.0, sd + 3.0));
		col = mix(col, col * vec3(0.86, 0.72, 0.56), smoothstep(0.5, 0.8, n3(vec3(q * 5.0, sd))) * 0.6);
		rough = 0.8;
		spec = 0.25;
	} else if (mode == 128) {              // cast plaster, many coats of paint over it: alpha 0 a high edge, UV.x how deep in a hollow (over 50: loose hay)
		float big = n3(lp * 5.0 + 2.0);
		float mid = n3(lp * 34.0);
		float ck = 0.0;   // (hairline cracks, a few, wandering)
		for (int i = 0; i < 2; i++) {
			float fi = float(i);
			float c = abs(n3(lp * (4.6 + 2.3 * fi) + 11.0 * fi + 0.12 * n3(lp * 60.0)) - 0.5);
			ck = max(ck, (1.0 - smoothstep(0.0, 0.0022 + w * 2.2, c)) * smoothstep(0.55, 0.7, n3(lp * 3.1 + 17.0 + fi * 5.0)) * min(1.0, 0.0012 / (w + 0.0004)));
		}
		col *= 0.93 + 0.08 * big + 0.03 * (mid - 0.5);
		float deep = clamp(UV.x, 0.0, 1.0);
		col = mix(col, col * vec3(0.52, 0.47, 0.41), smoothstep(0.15, 1.0, deep) * (0.72 + 0.3 * mid));
		col = mix(col, col * vec3(0.9, 0.85, 0.74), smoothstep(0.42, 0.75, n3(lp * 9.0 + 31.0)) * 0.35);
		col = mix(col, min(col * 1.07 + 0.015, vec3(0.97)), (1.0 - al) * 0.7);
		col = mix(col, col * 0.42, ck * 0.7);
		rough = 0.78 - 0.14 * (1.0 - al);
		spec = 0.3;
		hh = n3(lp * 95.0) * 0.00022 + mid * 0.0003 - ck * 0.0003;
	} else if (mode == 129) {              // honed marble, a hundred years by a fire: alpha 0 a worn arris, UV.x soot and dirt
		vec3 p = lp * 3.1 + sd;
		float wa = fb(p * 1.7);
		float v1 = abs(n3(p * vec3(1.0, 1.35, 1.0) + wa * 1.9) - 0.5);
		float v2 = abs(n3(p * 2.6 + wa * 2.6 + 9.0) - 0.5);
		float where = smoothstep(0.32, 0.62, n3(p * 0.9 + 4.0));
		float vein = (1.0 - smoothstep(0.0, 0.045, v1)) * (0.35 + 0.65 * where);
		float fine = (1.0 - smoothstep(0.0, 0.016 + w * 3.0, v2)) * where * 0.6 * seen(60.0, w);
		float cloud = fb(p * 1.1 + 20.0);
		col *= 0.88 + 0.16 * cloud + 0.03 * (n3(lp * 420.0) - 0.5) * seen(420.0, w);
		col = mix(col, vec3(0.45, 0.46, 0.49), vein * 0.5 + (1.0 - smoothstep(0.02, 0.2, v1)) * 0.12);
		col = mix(col, vec3(0.36, 0.35, 0.37), fine * 0.55);
		col = mix(col, vec3(0.62, 0.5, 0.33), (1.0 - smoothstep(0.0, 0.03, abs(v1 - 0.03))) * where * 0.16);
		col = mix(col, min(col * 1.04 + 0.02, vec3(0.97)), (1.0 - al) * 0.8);
		float s0 = clamp(UV.x * (0.6 + 0.8 * n3(lp * 14.0 + 2.0)), 0.0, 1.0);
		col = mix(col, vec3(0.2, 0.165, 0.13), s0 * 0.85);
		col *= mix(1.0, room(rv, 0.35), 0.12);
		rough = 0.34 + 0.12 * cloud + 0.4 * s0;
		spec = 0.5;
		hh = n3(lp * 40.0 + sd) * 0.00016;
	}
	if (mode == 160) {                     // metal outdoors. alpha 1 zinc in its flakes, 0.7 bare aluminium plate, 0.4 zinc punched with holes (u, v metres), 0.1 a dark inside; UV2.y over 1: rusty
		float rusty = step(1.0, UV2.y);
		vec3 n = normalize(ln);
		vec2 q = flat160(lp, n);
		float mot = fb(lp * 8.0 + sd);
		float fine = mix(0.5, n3(lp * 260.0), seen(260.0, w));
		vec3 slope = vec3(0.0);
		if (al > 0.5 && al < 0.85) {       // plate: rolled one way, bloomed white, rain down it, a scratch here and there
			float br = mix(0.5, n3(vec3(q.x * 5.0, q.y * 520.0, sd)), seen(520.0, w)) * 0.6 + n3(vec3(q.x * 2.2, q.y * 90.0, sd)) * 0.4;
			col *= 0.84 + 0.14 * mot + 0.2 * (br - 0.5);
			col *= mix(1.0, room(rv, 0.55), 0.3);
			float bloom = smoothstep(0.48, 0.74, fb(vec3(q.x * 13.0, q.y * 9.0, sd + 4.0)));
			col = mix(col, vec3(0.9, 0.91, 0.92), bloom * 0.35);
			float run = smoothstep(0.5, 0.9, n3(vec3(q.x * 30.0 + 0.7 * n3(vec3(q * 6.0, sd)), q.y * 1.1, sd + 2.0))) * smoothstep(0.3, 0.75, n3(vec3(q.x * 7.0, q.y * 1.7, sd)));
			col *= 1.0 - 0.2 * run;
			float speck = smoothstep(0.86, 0.93, n3(vec3(q * 120.0, sd)));
			col = mix(col, vec3(0.55, 0.54, 0.52), speck * 0.35 * seen(120.0, w));
			for (int i = 0; i < 2; i++) {      // (two lots of scratches, each its own way and only in places)
				float a0 = 0.5 + 1.9 * float(i) + sd;
				vec2 sq = vec2(q.x * cos(a0) + q.y * sin(a0), q.y * cos(a0) - q.x * sin(a0));
				float scr = smoothstep(0.86, 0.9, n3(vec3(sq.x * 9.0, sq.y * 330.0, sd + 7.0))) * smoothstep(0.55, 0.7, n3(vec3(sq * 7.0, sd + 3.0)));
				col = mix(col, vec3(0.97), scr * 0.5 * seen(330.0, w));
			}
			rough = 0.42 + 0.22 * bloom + 0.1 * br;
			metal = 0.2;
		} else if (al > 0.25) {            // zinc: each flake its own grey, feathered, tipped its own way
			vec2 qq = q * 74.0 + 0.55 * vec2(n3(vec3(q * 60.0, sd)), n3(vec3(q * 60.0, sd + 9.0)));
			vec3 ce = cell160(qq + sd);
			float k = seen(74.0, w);
			float g = ce.y * 6.28318;
			float fern = 0.5 + 0.5 * sin(dot(qq, vec2(cos(g), sin(g))) * 24.0);
			fern = mix(0.5, fern, seen(330.0, w));
			slope = vec3(ce.x - 0.5, ce.y - 0.5, fract(ce.x * 7.3) - 0.5) * 0.17 * k;
			N = sw_tilt(n, slope, VIEW_MATRIX, MODEL_NORMAL_MATRIX);
			NORMAL = N;
			rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, N), 0.0)).xyz);
			col *= 0.76 + mix(0.1, 0.2 * ce.x, k) + 0.06 * (fern - 0.5) + 0.12 * mot;
			col *= mix(1.0, room(rv, 0.4), 0.45);
			float white = smoothstep(0.58, 0.78, fb(lp * 13.0 + sd + 8.0));
			col = mix(col, vec3(0.8, 0.81, 0.81), white * 0.3);
			rough = 0.4 + 0.16 * ce.x * k + 0.2 * white;
			metal = 0.35;
			if (al < 0.55) {               // (the holes: every other inch, their lower lip bright, a tear of rust under some)
				float iv = floor(v / 0.0508);
				vec2 hv = vec2(u, v - (iv + 0.5) * 0.0508);
				float r = length(hv);
				float hole = 1.0 - smoothstep(0.0056 - w * 0.5, 0.0056 + w * 0.7, r);
				float lip = smoothstep(0.0052, 0.0058, r) * (1.0 - smoothstep(0.0062, 0.0074 + w, r));
				col = mix(col, col * (hv.y < 0.0 ? 1.35 : 0.6), lip * 0.8 * seen(180.0, w));
				float tear = (1.0 - smoothstep(0.002, 0.0058, abs(u + 0.002 * sin(v * 90.0)))) * smoothstep(-0.034, -0.006, hv.y) * step(hv.y, 0.0) * step(0.62, h3(vec3(iv, sd, 2.0)));
				col = mix(col, vec3(0.42, 0.25, 0.14), tear * 0.45);
				col = mix(col, vec3(0.035, 0.035, 0.04), hole);
				metal *= 1.0 - hole;
				rough = mix(rough, 0.95, hole);
			}
		} else {
			metal = 0.0;
			rough = 0.95;
		}
		float dirt = smoothstep(0.45, 0.85, fb(lp * vec3(21.0, 7.0, 21.0) + sd + 3.0));
		col = mix(col, col * vec3(0.66, 0.63, 0.58), dirt * 0.28);
		if (rusty > 0.5) {
			float nk = fb(lp * 10.0 + sd) * 0.62 + n3(lp * 54.0 + sd) * 0.38;
			float ru = smoothstep(0.46, 0.6, nk);
			float halo = smoothstep(0.36, 0.5, nk) - ru;
			vec3 rc = mix(vec3(0.4, 0.2, 0.1), vec3(0.23, 0.115, 0.07), smoothstep(0.35, 0.75, n3(lp * 88.0 + 5.0)));
			rc = mix(rc, vec3(0.58, 0.31, 0.13), smoothstep(0.6, 0.85, n3(lp * 37.0 + 2.0)) * 0.7);
			col = mix(col, vec3(0.57, 0.42, 0.29), max(halo, 0.0) * 0.55);
			col = mix(col, rc * (0.8 + 0.4 * fine), ru * step(0.2, al));
			rough = mix(rough, 0.92, ru);
			metal *= 1.0 - ru;
			hh = ru * (0.0004 + 0.0007 * n3(lp * 150.0));
		}
		hh += fine * 0.00006;
		spec = 0.5;
	}
	if (mode == 140) {                     // moulded fiberglass (u, v metres; alpha 1 the shell, 0 its rubbed edge): chopped strands under the gloss
		float st = 0.0;
		for (int i = 0; i < 4; i++) {
			float a = float(i) * 0.83 + 0.3 * sd;
			vec2 q = vec2(u * cos(a) + v * sin(a), v * cos(a) - u * sin(a));
			q += (n3(vec3(q * 9.0, a)) - 0.5) * 0.02;
			st = max(st, smoothstep(0.66, 0.8, n3(vec3(q.x * 42.0, q.y * 620.0, a * 9.0))));
		}
		st *= seen(620.0, w);
		float big = fb(lp * 7.0 + sd);
		float scuff = smoothstep(0.62, 0.8, n3(vec3(u * 14.0, v * 120.0, sd)) * 0.6 + big * 0.5) * 0.6;
		col *= 0.92 + 0.13 * big;
		col = mix(col, col * 1.22 + 0.035, st * 0.42);
		col = mix(col, col * 1.12 + 0.03, scuff * 0.3);
		float rub = smoothstep(0.35, 0.9, (1.0 - al) + 0.6 * (n3(lp * 70.0 + sd) - 0.5));
		col = mix(col, mix(col, vec3(0.78, 0.7, 0.58), 0.55), rub * 0.6);
		col *= mix(1.0, room(rv, 0.12), 0.3 * (1.0 - rub));
		col += vec3(0.95, 0.97, 1.0) * fres * 0.1;
		rough = 0.2 + 0.18 * scuff + 0.35 * rub + 0.06 * st;
		spec = 0.55;
		glow = COLOR.rgb * 0.035;
		hh = st * 0.00012 + big * 0.0006;
	} else if (mode == 141) {              // horn (u metres along it, v round it; alpha 0 the root, 1 the tip): growth ridges that die out toward a polished tip
		float up = 1.0 - smoothstep(0.3, 0.75, al);
		float wob = n3(vec3(v * 30.0, u * 9.0, sd)) * 1.3 + 0.8 * n3(vec3(v * 9.0, u * 24.0, sd + 5.0));
		float rg = 0.5 + 0.5 * sin(u * 330.0 * (1.0 + 0.25 * al) + wob * 2.6);
		float rs = seen(60.0, w);
		rg = mix(0.5, rg, rs);
		float fib = n3(vec3(u * 14.0, v * 520.0, sd)) * seen(520.0, w) + 0.5 * (1.0 - seen(520.0, w));
		float big = fb(lp * 16.0 + sd);
		col *= 0.86 + 0.16 * big + 0.12 * (fib - 0.5);
		col = mix(col, col * vec3(0.5, 0.42, 0.36), (1.0 - rg) * 0.55 * up);
		col = mix(col, col * 1.14 + 0.02, smoothstep(0.7, 1.0, rg) * 0.35 * up);
		col *= mix(1.0, room(rv, 0.2), 0.24 + 0.16 * al);
		col += vec3(1.0, 0.94, 0.85) * fres * 0.1;
		rough = mix(0.46, 0.24, al) + 0.1 * (fib - 0.5);
		spec = 0.5;
		glow = COLOR.rgb * (0.03 + 0.05 * al);
		hh = rg * 0.0016 * up + fib * 0.00012;
	}
	// ---- 145-149: the forge and the shops' insides (finish2_b11.gd). UV2.x says which part of the thing it is
	if (mode == 145) {                     // charred timber (u, v metres along and across the grain; u over 50 its sawn end; alpha 0 an arris burnt to ash). UV2.x 1: a hearth's firebrick (u from its middle, v up from the hearth)
		if (UV2.x > 0.5) {
			vec3 b0 = brick145(UV, sd, w);
			float e = max(0.0007, w * 0.8);
			N = tip75(N, VERTEX, UV, vec2(brick145(UV + vec2(e, 0.0), sd, w).x - b0.x, brick145(UV + vec2(0.0, e), sd, w).x - b0.x) / e);
			NORMAL = N;
			float cloud = fb(vec3(UV * 4.5, sd));
			float fine = n3(vec3(UV * 130.0, sd)) * seen(130.0, w) + 0.5 * (1.0 - seen(130.0, w));
			vec3 br = col * (0.72 + 0.5 * b0.z) * (0.86 + 0.28 * fine);
			br = mix(br, br * vec3(0.62, 0.58, 0.66), step(0.84, b0.z));
			vec3 joint = vec3(0.36, 0.32, 0.28) * (0.8 + 0.3 * fine);
			col = mix(joint * 0.72, br, b0.y);
			// low in the middle the fire burns the brick clean; its smoke has blacked the rest, and most over it
			float far = length(vec2(u * 0.78, max(v - 0.2, 0.0) * 1.25)) + 0.34 * (cloud - 0.5);
			float clean = 1.0 - smoothstep(0.3, 0.74, far);
			float soot = (1.0 - clean) * mix(0.55, 0.86, smoothstep(0.05, 0.75, v + 0.25 * (cloud - 0.5)));
			soot *= 1.0 - 0.35 * smoothstep(0.75, 1.3, abs(u)) * smoothstep(0.9, 0.2, v);
			col = mix(col, col * vec3(1.18, 1.04, 0.9) + vec3(0.05, 0.035, 0.02), clean * 0.8);
			col = mix(col, vec3(0.075, 0.068, 0.064) * (0.6 + 0.9 * cloud), soot);
			rough = 0.94;
			spec = 0.12 + 0.2 * soot;
		} else if (u > 50.0) {
			vec2 q = UV - vec2(100.0, 0.0);
			float r = length(q) + 0.008 * n3(vec3(q * 26.0, sd));
			float yr = 0.5 + 0.5 * sin(r * 900.0);
			float star = 1.0 - smoothstep(0.0, 0.002 + w, abs(fract(atan(q.y, q.x) * 1.114 + 0.14 * n3(vec3(r * 30.0, sd, 1.0))) - 0.5) * r * 0.9);
			col *= 0.7 + 0.5 * yr * seen(145.0, w) + 0.3 * n3(vec3(q * 70.0, sd));
			col = mix(col, col * 0.2, star * 0.85);
			rough = 0.9;
			spec = 0.2;
		} else {
			vec2 c0 = char145(UV, sd, w);
			float e = max(0.0007, w * 0.8);
			vec2 sl = vec2(char145(UV + vec2(e, 0.0), sd, w).x - c0.x, char145(UV + vec2(0.0, e), sd, w).x - c0.x) / e;
			float burn = smoothstep(0.17, 0.42, fb(vec3(u * 2.3, v * 9.0, sd + 3.0)) + 0.12 * (1.0 - al));   // (0: only scorched, the timber still shows)
			float fib = n3(vec3(u * 9.0, v * 330.0, sd)) * seen(330.0, w) + 0.5 * (1.0 - seen(330.0, w));
			float big = n3(vec3(u * 3.0, v * 9.0, sd));
			float yr = pow(0.5 + 0.5 * sin(6.28318 * (v * 62.0 + 3.0 * n3(vec3(u * 1.1, v * 8.0, sd)))), 2.0) * seen(62.0, w);
			N = tip75(N, VERTEX, UV, sl * mix(0.22, 1.0, burn));
			NORMAL = N;
			vec3 wood = vec3(0.17, 0.118, 0.085) * (0.62 + 0.5 * big + 0.3 * (fib - 0.5)) * mix(vec3(1.0), vec3(0.55, 0.46, 0.4), yr * 0.6);
			vec3 coal = col * (0.6 + 0.75 * big + 0.36 * (fib - 0.5));
			float sheen = room(rv, 0.42);
			coal *= mix(1.0, sheen, 0.6);
			// ash along each plate's rim, and lying on the arrises
			float rim = smoothstep(0.0012, 0.003, c0.x) * (1.0 - smoothstep(0.003, 0.0044, c0.x));
			float ash = clamp(0.55 * rim * smoothstep(0.45, 0.7, n3(vec3(u * 13.0, v * 30.0, sd + 6.0))) + (1.0 - al) * smoothstep(0.35, 0.6, n3(vec3(u * 26.0, v * 60.0, sd)) + 0.12), 0.0, 1.0);
			col = mix(wood, coal, burn);
			col = mix(col, vec3(0.46, 0.44, 0.42) * (0.7 + 0.5 * fib), ash * mix(0.3, 0.55, burn));
			col *= 1.0 - 0.8 * c0.y * mix(0.4, 1.0, burn);
			rough = mix(0.8, 0.5 + 0.2 * fib, burn) + 0.25 * ash;
			spec = mix(0.25, 0.5, burn);
		}
	} else if (mode == 146) {              // horn (u once round, v root to tip; alpha: on a growth ring's crest 1, between two 0; UV2.x how black its tip is burnt)
		float ang = u * 6.28318;
		vec3 q = vec3(cos(ang) * 2.6, sin(ang) * 2.6, v * 1.6);
		float str1 = n3(vec3(cos(ang) * 34.0, sin(ang) * 34.0, v * 3.0) + sd);
		float str2 = n3(vec3(cos(ang) * 95.0, sin(ang) * 95.0, v * 7.0) + sd + 5.0);
		float kk = seen(110.0, w);
		str2 = mix(0.5, str2, kk);
		float big = fb(q * 1.6 + sd);
		float fines = n3(vec3(ang * 3.0, v * 210.0, sd)) * seen(150.0, w) + 0.5 * (1.0 - seen(150.0, w));
		float low = 1.0 - al;
		float keep = 1.0 - smoothstep(0.55, 0.9, v);                      // (the tip is worn smooth)
		vec3 base = col * (0.78 + 0.3 * big + 0.24 * (str1 - 0.5) * keep + 0.16 * (str2 - 0.5));
		base = mix(base, base * vec3(0.5, 0.39, 0.29), low * keep * (0.5 + 0.5 * str1) * 0.95);
		base = mix(base, base * vec3(0.76, 0.66, 0.56), smoothstep(0.45, 0.75, n3(vec3(ang * 1.7, v * 9.0, sd + 2.0))) * 0.6 * keep);
		base *= 0.93 + 0.13 * fines * keep;
		// flakes lifting along the grain near the root
		float fl = smoothstep(0.7, 0.78, n3(vec3(cos(ang) * 15.0, sin(ang) * 15.0, v * 11.0) + sd + 9.0)) * (1.0 - smoothstep(0.1, 0.55, v));
		base = mix(base, base * 1.22 + 0.03, fl * 0.7);
		float tipd = smoothstep(0.5, 0.93, v + 0.14 * (str1 - 0.5));
		base = mix(base, base * vec3(0.17, 0.145, 0.14), tipd * UV2.x);
		col = base * mix(1.0, room(rv, 0.35), 0.16 + 0.3 * smoothstep(0.6, 0.95, v));
		back = COLOR.rgb * vec3(0.5, 0.26, 0.1) * 0.35 * (1.0 - tipd);
		rough = mix(0.62, 0.26, smoothstep(0.5, 0.95, v)) + 0.12 * low;
		spec = 0.45;
		hh = (str1 * 0.0022 + str2 * 0.0007) * keep + fines * 0.0006 * keep + fl * 0.0011 + str2 * 0.0002;
	} else if (mode == 147) {              // smith's iron and steel (u, v metres over it; alpha 1 black from the fire, 0 bright with work; UV2.x 1: a cast fireback, sooted)
		float d1 = n3(lp * 46.0 + sd);
		float d2 = n3(lp * 165.0 + sd) * seen(165.0, w) + 0.5 * (1.0 - seen(165.0, w));
		float big = fb(lp * 9.0 + sd);
		float bright = clamp((1.0 - al) * 1.25 - 0.45 * smoothstep(0.42, 0.72, big + 0.15 * (d1 - 0.5)), 0.0, 1.0);
		if (UV2.x > 0.5) { bright *= 0.55; }
		float h0 = blow147(UV, sd, w);
		float e = max(0.0009, w * 0.8);
		vec2 sl = vec2(blow147(UV + vec2(e, 0.0), sd, w) - h0, blow147(UV + vec2(0.0, e), sd, w) - h0) / e;
		N = tip75(N, VERTEX, UV, sl * mix(1.0, 0.16, bright) * (UV2.x > 0.5 ? 0.0 : 1.0));
		NORMAL = N;
		rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, N), 0.0)).xyz);
		vec3 dark = col * (0.66 + 0.42 * d1 + 0.2 * d2) * mix(1.0, room(rv, 0.32), 0.72);
		float rust = smoothstep(0.56, 0.8, fb(lp * 19.0 + sd + 3.0)) * (1.0 - bright) * (UV2.x > 0.5 ? 0.4 : 0.8);
		dark = mix(dark, vec3(0.3, 0.145, 0.07) * (0.6 + 0.7 * d2), rust * 0.5);
		// the working face: fine scratches every way, small crescents where a blow missed, a straw and blue bloom from hot iron
		float sc = 0.0;
		for (int i = 0; i < 3; i++) {
			float fi = float(i) * 2.1 + sd;
			vec2 d = vec2(cos(fi), sin(fi));
			sc = max(sc, line(fract(dot(UV, d) * 27.0 + 0.25 * n3(vec3(UV * 9.0, fi))) - 0.5, 0.02 + w * 14.0) * smoothstep(0.55, 0.68, n3(vec3(UV * 24.0, fi * 5.0))));
		}
		vec2 cell = UV / 0.043; vec2 ci = floor(cell);
		vec2 cd = fract(cell) - 0.5 - 0.44 * (vec2(h3(vec3(ci, sd + 1.0)), h3(vec3(ci, sd + 2.0))) - 0.5);
		float ca = h3(vec3(ci, sd + 3.0)) * 6.28318;
		float cr = length(cd) * 0.043;
		float ding = (1.0 - smoothstep(0.0006, 0.0015 + w, abs(cr - 0.0085))) * smoothstep(0.1, 0.7, dot(normalize(cd + 0.0001), vec2(cos(ca), sin(ca)))) * step(0.76, h3(vec3(ci, sd + 4.0)));
		vec3 steel = vec3(0.62, 0.63, 0.65) * (0.72 + 0.3 * d1 + 0.12 * d2) * mix(0.75, 1.0, room(rv, 0.2));
		steel = mix(steel, steel * vec3(1.05, 0.88, 0.64), smoothstep(0.5, 0.75, n3(lp * 13.0 + sd + 8.0)) * 0.5);
		steel = mix(steel, steel * vec3(0.7, 0.76, 1.0), smoothstep(0.62, 0.8, n3(lp * 17.0 + sd + 14.0)) * 0.4);
		steel += sc * 0.09 * seen(200.0, w);
		steel = mix(steel, steel * 0.62, ding * 0.7);
		col = mix(dark, steel, bright);
		if (UV2.x > 0.5) {
			// a fireback: scorched red-brown where the fire stands against it, sooted above
			float low = 1.0 - smoothstep(0.1, 0.5, v + 0.2 * (big - 0.5));
			col = mix(col, vec3(0.2, 0.125, 0.09) * (0.6 + 0.7 * d1), low * 0.5);
			col = mix(col, vec3(0.03), smoothstep(0.35, 0.85, v + 0.25 * (big - 0.5)) * 0.55);
		}
		metal = mix(0.3, 0.5, bright) * (1.0 - rust);
		rough = mix(0.5 + 0.2 * d1, 0.3 + 0.12 * d1, bright) + 0.25 * rust;
		spec = 0.6;
		hh = d1 * 0.0009 * (1.0 - bright) + d2 * 0.00035 * (1.0 - bright) - ding * bright * 0.0004;
	} else if (mode == 148) {              // velvet (u, v metres). UV2.x: 0 lying plain, 1 deep-buttoned, 2 hung in folds (v up from its foot), 3 a twisted cord (u once round, v metres along)
		float kind = UV2.x;
		float ao = 1.0;
		if (kind > 2.5) {
			float t = fract(v / 0.017 + u);
			float strand = sqrt(max(0.0, 1.0 - pow(abs(t * 2.0 - 1.0), 2.0)));
			strand = mix(0.75, strand, seen(59.0, fwidth(v)));
			float thread = n3(vec3(t * 9.0, v * 420.0, u * 9.0)) * seen(420.0, w) + 0.5 * (1.0 - seen(420.0, w));
			col *= (0.3 + 0.78 * strand) * (0.82 + 0.34 * thread);
			col *= mix(1.0, room(rv, 0.35), 0.4);
			rough = 0.45;
			spec = 0.5;
			hh = strand * 0.0011;
		} else {
			float h0 = 0.0;
			if (kind > 0.5) {
				h0 = soft148(UV, kind, sd);
				float e = max(0.0012, w * 0.8);
				vec2 sl = vec2(soft148(UV + vec2(e, 0.0), kind, sd) - h0, soft148(UV + vec2(0.0, e), kind, sd) - h0) / e;
				N = tip75(N, VERTEX, UV, sl);
				NORMAL = N;
				ao = kind < 1.5 ? mix(0.45, 1.0, smoothstep(-0.001, 0.0085, h0)) : mix(0.52, 1.0, smoothstep(-0.0095, 0.006, h0));
			}
			// the nap: it lies one way here, another there, and shines where it is seen side on
			float lay = fb(vec3(UV * vec2(7.0, 5.0), sd)) + 0.3 * (n3(vec3(UV * vec2(31.0, 24.0), sd)) - 0.5);
			float pile = n3(vec3(UV * 620.0, sd)) * seen(620.0, w) + 0.5 * (1.0 - seen(620.0, w));
			float edge = pow(1.0 - clamp(dot(N, VIEW), 0.0, 1.0), 1.7);
			vec3 deep = col * vec3(0.5, 0.42, 0.45);
			vec3 lit = min(col * 1.55 + 0.045, vec3(1.0));
			col = mix(deep, lit, clamp(0.36 + 0.24 * smoothstep(0.25, 0.8, lay) + 0.62 * edge, 0.0, 1.0));
			col *= (0.86 + 0.28 * pile) * ao;
			float rubd = (1.0 - al) * smoothstep(0.35, 0.65, n3(vec3(UV * 40.0, sd)) + 0.1);   // (alpha 0: worn along a seam)
			col = mix(col, lit * 1.1, rubd * 0.5);
			rough = 0.95;
			spec = 0.08;
			hh = pile * 0.00012;
		}
	} else if (mode == 149) {              // a hung pan. UV2.x 0 its wall outside (u, v metres round and up it), 1 its foot (uv from the middle, its rim at 1), 2 its lining (u round, v 0 rim to 1 floor), 3 the floor inside (as 1), 4 its cast handle. alpha: 1 copper, 0 steel
		float part = UV2.x;
		float cop = step(0.5, al);
		vec3 tin = vec3(0.74, 0.735, 0.72);
		float mot = fb(lp * 13.0 + sd);
		float fine = n3(lp * 88.0 + sd) * seen(88.0, w) + 0.5 * (1.0 - seen(88.0, w));
		vec2 dn = vec2(0.0);
		float ring = 0.5;
		if (part < 0.5) {
			dn = dent149(UV, sd, w);
			float e = max(0.0007, w * 0.8);
			vec2 sl = vec2(dent149(UV + vec2(e, 0.0), sd, w).x - dn.x, dent149(UV + vec2(0.0, e), sd, w).x - dn.x) / e;
			N = tip75(N, VERTEX, UV, sl * cop);
			NORMAL = N;
			ring = n3(vec3(v * 900.0, u * 3.0, sd)) * seen(500.0, w) + 0.5 * (1.0 - seen(500.0, w));
		} else if (part < 3.5) {
			float rr = part < 1.5 || part > 2.5 ? length(UV) : v;
			ring = n3(vec3(rr * 120.0, sd, 2.0)) * seen(900.0, w) + 0.5 * (1.0 - seen(900.0, w));
		}
		rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, N), 0.0)).xyz);
		vec3 bodyc = col;
		if (part > 1.5 && part < 3.5) { bodyc = mix(col, tin, 0.92 * cop); }
		float rm = room(normalize(rv + vec3(0.0, (ring - 0.5) * 0.35, 0.0)), 0.16 + 0.14 * mot);
		rm = max(rm, 0.62) + 0.14 * smoothstep(0.9, 1.4, rm);
		float az = atan(rv.x, rv.z) + (ring - 0.5) * 0.1;
		rm += 0.3 * exp(-pow(abs((az + 0.6) / 0.24), 2.0)) + 0.2 * exp(-pow(abs((az - 1.6) / 0.3), 2.0)) - 0.16 * exp(-pow(abs((az - 0.55) / 0.3), 2.0));
		if (part > 0.5 && part < 1.5 || part > 2.5 && part < 3.5) {      // a spun flat: light runs out from its middle in two fans
			float a = atan(UV.y, UV.x);
			vec3 vv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
			float fan = pow(abs(cos(a - vv.y * 2.2 - 0.5)), 7.0);
			rm += (0.34 * fan - 0.08) * (0.7 + 0.6 * ring);
		}
		vec3 c1 = bodyc * rm * (0.9 + 0.16 * mot) * (0.95 + 0.1 * ring + 0.12 * dn.y);
		if (cop > 0.5) {
			// copper goes brown, then plum, up from the flame and in blotches; the rim stays rubbed bright
			float hot = part < 0.5 ? smoothstep(0.075, 0.0, v + 0.05 * (mot - 0.5)) : (part < 1.5 ? 0.62 + 0.38 * smoothstep(0.15, 0.95, length(UV) + 0.35 * (mot - 0.5)) : 0.0);
			float blot = smoothstep(0.47, 0.66, fb(lp * 24.0 + sd + 6.0)) * (part < 1.5 ? 1.0 : 0.0);
			c1 = mix(c1, c1 * vec3(0.74, 0.56, 0.5), blot * 0.55);
			c1 = mix(c1, c1 * vec3(0.52, 0.38, 0.42), hot * (0.45 + 0.35 * mot));
			c1 = mix(c1, c1 * vec3(0.7, 0.62, 0.95), hot * smoothstep(0.5, 0.62, mot) * 0.5);
		} else if (part < 1.5) {
			float hv = part < 0.5 ? v * 11.0 : 0.25;
			c1 = mix(c1, c1 * vec3(1.05, 0.88, 0.64), smoothstep(0.75, 0.2, hv + 0.5 * (mot - 0.5)) * 0.55);
		}
		if (part > 2.5 && part < 3.5) {                                  // what was cooked in it, scoured but never quite gone
			float t = length(UV) + 0.3 * (mot - 0.5);
			c1 = mix(c1, c1 * vec3(0.76, 0.66, 0.52), (1.0 - smoothstep(0.35, 0.95, t)) * 0.6);
			c1 = mix(c1, c1 * vec3(0.6, 0.5, 0.42), smoothstep(0.5, 0.85, fb(lp * 34.0 + sd)) * 0.3);
		}
		if (part > 3.5) {
			c1 = col * mix(1.0, room(rv, 0.28), 0.62) * (0.78 + 0.3 * fine + 0.14 * mot);
			c1 = mix(c1, c1 * 0.62, smoothstep(0.55, 0.75, fb(lp * 30.0 + sd)) * 0.5);
		}
		col = mix(c1, min(c1 * 1.3 + 0.08, vec3(1.0)), fres * 0.35);
		metal = 0.22;
		rough = (part > 3.5 ? 0.42 : 0.24) + 0.14 * mot + 0.06 * fine;
		spec = 0.62;
		hh = part > 3.5 ? fine * 0.0004 + mot * 0.0006 : mot * 0.0009;
	}
	// (modes 120 to 124)
	if (mode == 120) {                     // a room's walls (u, v metres along and up from the floor; alpha 1 rolled paint on plaster, 0.75 beaded boards, 0.5 and under a painted moulding, 0 its rubbed edge)
		vec2 q = vec2(u, v);
		float e = max(0.0005, w * 0.6);
		float big = fb(vec3(u * 0.8, v * 0.9, sd));
		float grub = smoothstep(0.42, 0.0, v) * smoothstep(0.42, 0.75, n3(vec3(u * 3.1, v * 5.0, sd + 8.0)));   // (what shoes and brooms leave near the floor)
		float kick = smoothstep(0.78, 0.82, n3(vec3(u * 7.0 + v * 9.0, v * 95.0 - u * 6.0, sd + 4.0))) * smoothstep(0.36, 0.1, v) * seen(95.0, w);
		if (al > 0.9) {
			float h0 = b13_roll(q, sd, w);
			vec2 g = vec2(b13_roll(q + vec2(e, 0.0), sd, w) - h0, b13_roll(q + vec2(0.0, e), sd, w) - h0) / e;
			col *= 0.955 + 0.075 * big + 0.03 * (n3(vec3(q * 210.0, sd)) - 0.5) * seen(210.0, w);
			col *= 1.0 - 0.05 * smoothstep(0.55, 0.8, n3(vec3(q * 2.3, sd + 20.0)));
			N = tip75(N, VERTEX, q, g * 0.85);
			NORMAL = N;
			rough = 0.82 - 0.08 * big;
			spec = 0.25;
		} else if (al > 0.6) {
			float id = floor(u / 0.085 + 0.5);
			float h0 = b13_bead(u);
			float see = seen(150.0, w);
			float gx = (b13_bead(u + e) - h0) / e;
			float bow = (fract(u / 0.085 + 0.5) - 0.5) * 0.05 * (h3(vec3(id, sd, 2.0)) - 0.3);   // (a board that has cupped a little)
			float brush = n3(vec3(u * 640.0, v * 9.0, id)) * seen(640.0, w) + 0.5 * (1.0 - seen(640.0, w));
			float m = abs(fract(u / 0.085) - 0.5) * 0.085;
			float gap = 1.0 - smoothstep(0.0014, 0.0034 + w * 0.7, m);
			gap = mix(0.10, gap, seen(85.0, w));
			col *= 0.965 + 0.06 * (h3(vec3(id, sd, 7.0)) - 0.5) + 0.06 * big + 0.04 * (brush - 0.5);
			col *= 1.0 - 0.62 * gap;
			float knock = smoothstep(0.52, 0.74, n3(vec3(u * 1.7, v * 2.6, sd + 31.0)));                      // (knocked only here and there)
			float chip = smoothstep(0.86, 0.88, n3(vec3(u * 74.0, v * 40.0, sd)) + 0.07 * smoothstep(0.009, 0.003, abs(m - 0.0074)) + 0.04 * smoothstep(0.3, 0.05, v) - 0.10 * (1.0 - knock)) * seen(70.0, w);
			col = mix(col, vec3(0.80, 0.73, 0.60) * (0.85 + 0.3 * brush), chip * 0.8);                              // (down to the primer)
			vec2 ng = vec2(abs(fract(u / 0.085) - 0.12) * 0.085, abs(fract(v / 0.4 + 0.15) - 0.5) * 0.4);   // (nail heads under the paint)
			float nail = 1.0 - smoothstep(0.0018, 0.0026 + w, length(ng));
			col *= 1.0 - 0.14 * nail;
			N = tip75(N, VERTEX, q, vec2(gx * see * 0.9 + bow * see + (brush - 0.5) * 0.10, 0.0));
			NORMAL = N;
			rough = 0.42 + 0.22 * chip + 0.1 * big;
			spec = 0.42;
			col = mix(col, col * mix(1.0, room(normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, N), 0.0)).xyz), 0.45), 0.8), 0.4);
		} else {
			float brush = n3(vec3(u * 11.0, lp.y * 520.0, dot(lp.xz, vec2(520.0)))) * seen(520.0, w) + 0.5 * (1.0 - seen(520.0, w));
			float rub = 1.0 - al * 2.0;
			float knock = smoothstep(0.50, 0.72, n3(vec3(u * 2.3, 1.0, sd + 31.0)));
			float chip = smoothstep(0.80, 0.83, n3(vec3(u * 46.0, lp.y * 120.0, sd)) * 0.78 + 0.18 * rub - 0.12 * (1.0 - knock)) * seen(60.0, w);
			col *= 0.96 + 0.05 * big + 0.05 * (brush - 0.5);
			col = mix(col, col * 1.06 + 0.02, rub * 0.7);
			col = mix(col, vec3(0.80, 0.73, 0.60) * (0.85 + 0.3 * brush), chip * 0.8);
			hh = brush * 0.00006 - chip * 0.0002;
			rough = 0.4 + 0.2 * chip;
			spec = 0.45;
			col = mix(col, col * mix(1.0, room(rv, 0.45), 0.8), 0.4);
		}
		col *= 1.0 - 0.16 * grub;
		col = mix(col, vec3(0.16, 0.14, 0.13), kick * 0.22);
	} else if (mode == 121) {              // a school desk's top (u, v metres along and across; alpha 1 the face, 0.5 the plies of its edge, 0 an edge rubbed pale); UV2.y over 1: white lacquer
		float plast = step(2.0, UV2.y);                                 // (over 2: a chair's moulded seat, alpha 1, and backrest, 0.6)
		float white = step(1.0, UV2.y) * (1.0 - plast);
		float edge = smoothstep(0.45, 0.0, al);
		float ply_edge = (1.0 - smoothstep(0.55, 0.7, al)) * (1.0 - edge);
		float ply = ply_edge * (1.0 - white);
		float wav = n3(vec3(u * 1.3, v * 4.0, sd)) * 0.11 + n3(vec3(u * 4.0, v * 13.0, sd + 1.0)) * 0.016;      // (cut across the tree: the rings wander)
		float ring = (v + wav + 0.4 * (u * 0.02)) * 84.0;
		ring += 1.8 * n3(vec3(ring * 0.31, sd, 2.0));
		float late = mix(0.4, smoothstep(0.3, 0.9, fract(ring)) * (1.0 - smoothstep(0.9, 1.0, fract(ring))), seen(100.0, w));
		float fib = n3(vec3(u * 9.0, v * 610.0, sd)) * seen(610.0, w) + 0.5 * (1.0 - seen(610.0, w));
		float leaf = floor(v / 0.093 + 0.5 + sd);   // (veneers laid side by side, one turned over against the next)
		float big = fb(vec3(u * 1.7, v * 6.0, sd));
		vec3 wood = col * (0.95 + 0.14 * big + 0.05 * (h3(vec3(leaf, sd, 1.0)) - 0.5));
		wood = mix(wood, wood * vec3(0.78, 0.66, 0.52), late * 0.15);
		float fig = smoothstep(0.42, 0.62, n3(vec3(u * 1.2, (v + wav) * 24.0, sd + 6.0)));                    // (the broad figure of a flat-cut leaf)
		wood = mix(wood, wood * vec3(0.84, 0.75, 0.62), fig * 0.38);
		wood *= 0.95 + 0.10 * fib;
		float layer = fract(v * 175.0);
		wood = mix(wood, col * mix(vec3(0.62, 0.5, 0.38), vec3(1.0, 0.95, 0.85), smoothstep(0.35, 0.5, layer) * smoothstep(1.0, 0.85, layer)) * (0.85 + 0.3 * fib), ply * seen(175.0, w));
		vec3 lac = col * (0.975 + 0.05 * (big - 0.5));
		col = mix(wood, lac, white);
		float face = smoothstep(0.7, 0.95, al);
		float scr = b13_scratch(vec2(u, v), sd, w) * face;
		float worn = smoothstep(0.52, 0.78, fb(vec3(u * 3.0, v * 5.0, sd + 40.0))) * face;      // (where arms have rubbed the varnish dull)
		vec2 cell = vec2(u, v) / 0.31;
		vec3 ci = vec3(floor(cell), sd);
		vec2 cc = (fract(cell) - vec2(0.3 + 0.4 * h3(ci + 1.0), 0.3 + 0.4 * h3(ci + 2.0))) * 0.31;
		float cup = step(0.90, h3(ci + 4.0)) * (1.0 - smoothstep(0.0012, 0.003 + w, abs(length(cc) - 0.034 - 0.002 * n3(vec3(cc * 60.0, sd))))) * smoothstep(0.2, 0.6, n3(vec3(cc * 40.0, sd + 9.0)));
		float blot = step(0.84, h3(ci + 6.0)) * (1.0 - smoothstep(0.004, 0.005 + w, length(cc + 0.05) + 0.003 * (n3(vec3(cc * 300.0, sd)) - 0.5))) * face;
		col = mix(col, col * mix(vec3(0.62, 0.52, 0.42), vec3(0.86), white), cup * 0.5 * face);
		col = mix(col, vec3(0.10, 0.12, 0.30), blot * 0.75);
		col = mix(col, col * 1.22 + 0.05, scr * 0.75 * (1.0 - white));
		col = mix(col, col * 0.86, scr * 0.5 * white);
		col = mix(col, mix(col * 1.22 + 0.05, vec3(0.66, 0.5, 0.33), white * smoothstep(0.45, 0.7, n3(vec3(u * 40.0, v * 90.0, sd)))), edge * 0.75);
		rough = mix(0.34, 0.56, worn) + 0.2 * scr + 0.25 * ply;
		spec = 0.45;
		col = mix(col, col * mix(1.0, room(rv, 0.35), 0.8), 0.35 * (1.0 - ply));
		hh = (fib * 0.00004 - late * 0.00002) * (1.0 - white) - scr * 0.00018;
		// the groove for pencils, and upstairs the gilt line let in round the top
		vec2 pg = vec2(max(abs(u) - 0.5, 0.0), v - 0.205);
		float gd = (length(pg) - 0.0105) * step(0.7, al);
		float inn = smoothstep(0.0025 + w, -0.0025 - w, gd) * step(0.7, al);
		N = tip75(N, VERTEX, vec2(u, v), vec2(0.0, 0.75 * smoothstep(0.012, 0.004, abs(gd + 0.001)) * sign(v - 0.205)) * step(0.7, al) * seen(90.0, w));
		NORMAL = N;
		col *= 1.0 - 0.34 * inn * smoothstep(0.012, -0.004, v - 0.205);
		vec2 bx = abs(vec2(u, v)) - vec2(0.6, 0.235);
		float bd = abs(length(max(bx + 0.02, 0.0)) + min(max(bx.x, bx.y) + 0.02, 0.0) - 0.02);
		float inlay = (1.0 - smoothstep(0.0022, 0.0022 + w, bd)) * white * step(0.7, al);
		col = mix(col, vec3(0.88, 0.66, 0.28) * mix(1.0, room(rv, 0.25), 0.6), inlay);
		float rimg = white * ply_edge;
		col = mix(col, vec3(0.88, 0.66, 0.28) * mix(1.0, room(rv, 0.25), 0.6), rimg);
		metal = 0.35 * max(inlay, rimg);
		rough = mix(rough, 0.3, max(inlay, rimg));
		if (plast > 0.5) {
			vec3 base = COLOR.rgb;
			float back_ = step(al, 0.8);
			float peb = n3(vec3(lp * 520.0)) * seen(520.0, w) + 0.5 * (1.0 - seen(520.0, w));
			float sunk = n3(vec3(u * 9.0, v * 9.0, sd));
			col = base * (0.93 + 0.08 * sunk + 0.05 * (peb - 0.5));
			float polish = smoothstep(0.17, 0.04, length(vec2(u, v * 1.1))) * (1.0 - back_);     // (sat smooth)
			float sc = b13_scratch(vec2(u, v) * 1.4, sd + 3.0, w);
			col = mix(col, mix(base, vec3(1.0), 0.35), sc * 0.5);
			float worn_ = smoothstep(0.186, 0.2, abs(u)) * smoothstep(0.35, 0.7, n3(vec3(lp * 40.0) + sd));
			col = mix(col, mix(base, vec3(0.92), 0.4), worn_ * 0.6);
			vec2 rv2 = back_ > 0.5 ? vec2(abs(u) - 0.17, abs(v) - 0.045) : vec2(abs(u) - 0.165, abs(v) - 0.135);
			float rd = length(rv2);
			float riv = 1.0 - smoothstep(0.0062, 0.0066 + w, rd);
			vec3 st = vec3(0.70, 0.71, 0.74) * mix(1.0, room(rv, 0.25), 0.7);
			col = mix(col, base * 0.45, (1.0 - smoothstep(0.0066, 0.0085 + w, rd)) * 0.7);
			col = mix(col, st, riv);
			rough = mix(mix(0.5, 0.3, polish) + 0.15 * sc, 0.32, riv);
			metal = 0.45 * riv;
			spec = 0.45;
			col = mix(col, col * mix(1.0, room(rv, 0.4), 0.8), 0.3);
			hh = peb * 0.00012 * (1.0 - polish) + riv * (1.0 - smoothstep(0.0, 0.0062, rd)) * 0.0014 - sc * 0.0001;
		}
	} else if (mode == 122) {              // a stair's stone newel, one drum on another (alpha 1 the face, 0 its arris; UV.x dirt, UV.y how far it is over the tread beside it, metres)
		vec3 n = normalize(ln);
		float dirt = UV.x;
		float over = mod(UV.y, 3.272727);                          // (a turn of the stair up, the next tread is over this one)
		float hand = exp(-pow(abs((over - 1.0) / 0.21), 2.0)) * smoothstep(0.1, 0.5, 0.35 + n3(vec3(lp.xz * 6.0, lp.y * 1.3))) * smoothstep(1.55, 2.1, lp.y);   // (hands have gone round it for a hundred years)
		dirt = max(dirt, 0.75 * exp(-over / 0.035) * step(1.3, lp.y));
		float gr = n3(lp * 240.0) * seen(240.0, w) + 0.5 * (1.0 - seen(240.0, w));
		float big = n3(lp * 6.0 + sd);
		float mid = n3(lp * 33.0 + sd);
		float h0 = sw_dress(lp, n, sd);
		float e = max(0.0008, w * 0.8);
		float calm = 1.0 - smoothstep(0.002, 0.008, w);
		vec3 slope = calm > 0.0 ? (vec3(sw_dress(lp + vec3(e, 0.0, 0.0), n, sd), sw_dress(lp + vec3(0.0, e, 0.0), n, sd), sw_dress(lp + vec3(0.0, 0.0, e), n, sd)) - h0) / e : vec3(0.0);
		col *= 0.80 + 0.17 * big + 0.13 * mid + 0.17 * gr;
		col *= 0.92 + 0.12 * smoothstep(0.0008, 0.0034, h0) * (1.0 - hand);
		col = mix(col, col * vec3(1.07, 0.99, 0.86), smoothstep(0.5, 0.8, n3(lp * vec3(5.0, 2.0, 5.0) + sd + 20.0)) * 0.55);   // (iron in the stone)
		float vein = 1.0 - smoothstep(0.0, 0.02 + w * 14.0, abs(n3(lp * vec3(5.0, 3.5, 5.0) + sd * 2.0 + mid * 0.35) - 0.5));
		col = mix(col, col * vec3(0.72, 0.72, 0.74), vein * 0.35 * step(0.45, h3(vec3(sd, 1.0, 4.0))));
		float shell = smoothstep(0.84, 0.9, n3(lp * 88.0 + 7.0)) * seen(88.0, w);
		col = mix(col, col * 1.18, shell * 0.4);
		float rub = smoothstep(0.35, 0.8, (1.0 - al) + 0.5 * (n3(lp * 60.0 + sd) - 0.5));
		col = mix(col, col * 1.15 + 0.03, rub * 0.7);
		col = mix(col, col * vec3(0.66, 0.60, 0.52), hand * 0.75);
		float grime = clamp(dirt * (0.6 + 0.6 * n3(lp * 26.0 + 3.0)), 0.0, 1.0);
		col = mix(col, col * vec3(0.34, 0.32, 0.29), grime);
		N = sw_tilt(n, slope * calm * mix(1.0, 0.12, hand) * mix(0.55, 1.0, al), VIEW_MATRIX, MODEL_NORMAL_MATRIX);
		NORMAL = N;
		rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, N), 0.0)).xyz);
		col = mix(col, col * mix(1.0, room(rv, 0.3), 0.9), hand * 0.55);
		rough = mix(0.88, 0.36, hand);
		spec = mix(0.22, 0.5, hand);
	} else if (mode == 123) {              // plush, its nap brushed every way (alpha 1 open, 0 deep in a fold)
		float nap = n3(lp * 11.0 + sd);
		float tuft = n3(lp * 300.0) * 0.6 + n3(lp * 620.0) * 0.4;
		float ks = seen(300.0, w);
		float e = max(0.0008, w * 0.7);
		vec3 q = lp * 300.0;
		vec3 g = (vec3(n3(q + vec3(e * 300.0, 0.0, 0.0)), n3(q + vec3(0.0, e * 300.0, 0.0)), n3(q + vec3(0.0, 0.0, e * 300.0))) - n3(q)) / e * 0.0007 * ks;
		vec3 g2 = (vec3(n3(lp * 24.0 + vec3(0.12, 0.0, 0.0) + sd), n3(lp * 24.0 + vec3(0.0, 0.12, 0.0) + sd), n3(lp * 24.0 + vec3(0.0, 0.0, 0.12) + sd)) - n3(lp * 24.0 + sd)) * 1.1;
		N = sw_tilt(normalize(ln), g + g2, VIEW_MATRIX, MODEL_NORMAL_MATRIX);
		NORMAL = N;
		float deep = 1.0 - al;
		col *= 0.93 + 0.09 * nap + 0.12 * (tuft - 0.5) * ks;
		col = mix(col, col * vec3(0.80, 0.85, 0.93), smoothstep(0.15, 0.95, deep) * 0.8);
		if (v > 0.5) {                     // (the twisted cord sewn round its edge; u metres along)
			float tw = abs(fract(u * 62.0 + v * 1.4) - 0.5) * 2.0;
			float kc = seen(62.0, w);
			col = COLOR.rgb * mix(0.86, 0.62 + 0.46 * smoothstep(0.0, 0.55, tw), kc) * (0.92 + 0.16 * (tuft - 0.5) * ks);
			col *= mix(1.0, room(rv, 0.4), 0.45);
		}
		float sheen = pow(1.0 - clamp(dot(N, VIEW), 0.0, 1.0), 2.2);
		col = mix(col, vec3(1.0), sheen * 0.35 * al);
		rough = 0.96;
		spec = 0.08;
		back = vec3(0.12);
		glow = COLOR.rgb * vec3(0.10, 0.105, 0.115) * al * (0.7 + 0.6 * sheen) * step(v, 0.5);
	} else if (mode == 124) {              // a globe of the underworld (u once round, v foot to top; alpha 1), or its engraved ring (alpha 0; u metres along, v -1..1 across)
		if (al < 0.5) {
			float deg = u / 0.15 * 57.29578;
			float aw = fwidth(deg) + 1e-4;
			float t5 = abs(fract(deg / 5.0 + 0.5) - 0.5) * 5.0;
			float t30 = abs(fract(deg / 30.0 + 0.5) - 0.5) * 30.0;
			float cut = (1.0 - smoothstep(0.3, 0.3 + aw, t5)) * step(v, -0.25) * step(-0.8, v);
			cut = max(cut, (1.0 - smoothstep(0.5, 0.5 + aw, t30)) * step(abs(v), 0.8));
			float mid = abs(fract(deg / 30.0) - 0.5) * 30.0;
			cut = max(cut, 1.0 - smoothstep(0.0, 0.08 + aw * 0.2, abs(length(vec2(mid * 0.18, (v - 0.35) * 1.2)) - 0.34)));   // (a small ring for each house)
			cut = max(cut, 1.0 - smoothstep(0.03, 0.05 + fwidth(v), abs(abs(v) - 0.88)));
			float mot = fb(lp * 30.0 + sd);
			col *= 0.74 + 0.36 * mot;
			col *= mix(1.0, room(rv, 0.3), 0.6);
			col = mix(col, vec3(0.07, 0.05, 0.035), cut * 0.85);
			metal = 0.4;
			rough = 0.36 + 0.2 * mot;
			spec = 0.6;
			hh = -cut * 0.0003;
		} else {
			float th = v * 3.14159265;
			vec3 d = vec3(cy.x * sin(th), -cos(th), cy.y * sin(th));
			float pd = length(fwidth(d)) + 1e-5;
			float land = b13_land(d);
			vec3 pit = normalize(vec3(-0.8, 0.36, 0.48));
			// (a torn crater, not a target: its rim and ledges wander, and the deeper they are the lower they sit)
			float far_ = acos(clamp(dot(d, pit), -1.0, 1.0));
			vec3 deep_ = normalize(pit + vec3(0.05, -0.34, 0.02) * (1.0 - smoothstep(0.0, 0.46, far_)) * 0.42);
			float pa = acos(clamp(dot(d, deep_), -1.0, 1.0));
			float torn = (n3(d * 5.0 + 31.0) - 0.5) * 0.17 + (n3(d * 14.0 + 3.0) - 0.5) * 0.055 + (n3(d * 38.0) - 0.5) * 0.014;
			float hole = pa + torn * smoothstep(0.02, 0.2, pa);
			float rings = hole / 0.070 + (n3(d * 8.0 + 60.0) - 0.5) * 0.7;
			float inpit = 1.0 - smoothstep(0.445, 0.449 + pd, hole);
			float rim = exp(-abs(hole - 0.455) * 34.0) * (1.0 - inpit);
			land = mix(land, 1.0, inpit);
			land = max(land, (1.0 - pa / 0.5) * step(pa, 0.62));
			float on = smoothstep(-pd * 2.0, pd * 2.0, land);
			float rock = fb(d * 13.0 + 2.0);
			float fine = n3(d * 70.0);
			// the ground: burnt rock, ash on its heights, ember cracks in it
			vec3 ash = mix(vec3(0.165, 0.112, 0.092), vec3(0.47, 0.38, 0.32), smoothstep(0.42, 0.78, rock * 0.7 + 0.45 * clamp(land, 0.0, 1.0) * rock + 0.12 * fine));
			float rift = abs(n3(d * 6.5 + 0.6 * n3(d * 15.0) + 8.0) - 0.5);
			float crack = (1.0 - smoothstep(0.006, 0.022 + pd, rift)) * smoothstep(0.35, 0.6, n3(d * 3.0 + 21.0)) * (1.0 - inpit);
			float peak = 1.0 - smoothstep(0.02, 0.05, length(fract(d * 3.1 + 0.2 * rock) - 0.5) * 0.3);
			// the fire between: crust rafting on slow currents
			float flow = fb(d * vec3(5.0, 11.0, 5.0) + 1.4 * n3(d * 4.0));
			float raft = smoothstep(0.54, 0.6, n3(d * 19.0 + 2.0 * flow)) * smoothstep(0.35, 0.65, flow);
			vec3 sea = mix(vec3(0.42, 0.045, 0.012), vec3(0.98, 0.36, 0.045), smoothstep(0.36, 0.74, flow));
			sea = mix(sea, vec3(0.20, 0.05, 0.03), raft * 0.85);
			float shore = exp(-abs(land) * 16.0);
			sea = mix(sea, vec3(1.0, 0.66, 0.18), shore * (1.0 - on) * 0.7);
			// the great pit: ledge under ledge of broken rock, down to a lake of fire
			float step_ = fract(rings);
			float down = floor(rings) + smoothstep(0.50, 0.96, step_);
			float wall_ = smoothstep(0.50, 0.58, step_) * (1.0 - smoothstep(0.93, 1.0, step_));
			float gone = 1.0 - smoothstep(0.0, 0.45, hole);                      // (0 at the rim, 1 at the bottom)
			vec3 away = normalize(d - pit * dot(d, pit) + vec3(1e-5));
			float lit = 0.5 + 0.5 * dot(away, normalize(vec3(-0.2, -0.75, 0.6)));  // (day falls on the far side of a hole)
			float ribs = n3(vec3(away * 9.0 + d * 4.0) + 70.0);                  // (gullies down the walls)
			vec3 stone = mix(ash, vec3(0.30, 0.20, 0.15), 0.45);
			stone *= mix(1.0, 0.20 + 0.30 * ribs + 0.25 * lit, wall_) * mix(1.0, 0.50 + 0.5 * lit, 0.8) * (1.0 - 0.45 * gone);
			stone *= 1.0 - 0.45 * (1.0 - smoothstep(0.0, 0.16, step_));          // (dark in the angle at the foot of each wall)
			vec3 ground = mix(ash * (1.0 + 0.55 * rim), stone, inpit);
			col = mix(sea, ground, on);
			// engraved lines, every fifteen degrees and thirty
			float la = (v - 0.5) * 12.0;
			float lo = u * 12.0;
			float g1 = abs(fract(la + 0.5) - 0.5) / 12.0 * 3.14159;
			float g2 = abs(fract(lo + 0.5) - 0.5) / 12.0 * 6.28318 * sin(th);
			float wide = 0.0036 + 0.004 * step(abs(la), 0.5);
			float grid = max(1.0 - smoothstep(wide, wide + pd * 1.2, g1), (1.0 - smoothstep(0.0036, 0.0036 + pd * 1.2, g2)) * smoothstep(0.12, 0.2, sin(th)));
			grid *= 1.0 - 0.85 * inpit;
			col = mix(col, mix(vec3(0.24, 0.035, 0.01), vec3(0.78, 0.56, 0.27), on), grid * 0.8);
			float coast = 1.0 - smoothstep(0.03, 0.06 + pd * 5.0, abs(land - 0.06));
			col = mix(col, vec3(0.05, 0.03, 0.025), coast * on * (1.0 - inpit) * 0.8);
			vec3 fire = vec3(1.0, 0.46, 0.08);
			glow = sea * (1.0 - on) * (1.0 - 0.75 * raft) * (1.0 - 0.6 * grid) * 0.60;
			glow += fire * crack * 0.75 * on;
			float up_ = exp(-hole / 0.115) * inpit;                              // (its glow on the walls above, less the higher)
			glow += vec3(0.95, 0.24, 0.035) * up_ * (0.10 + 0.75 * wall_ * (0.45 + 0.8 * ribs)) * (0.6 + 0.7 * rock);
			float seep = (1.0 - smoothstep(0.012, 0.035 + pd, abs(n3(d * 10.0 + 44.0) - 0.5))) * inpit * smoothstep(0.42, 0.58, n3(d * 6.0 + 13.0));
			glow += fire * seep * (0.25 + 0.6 * gone);
			float lake = 1.0 - smoothstep(0.066, 0.074 + pd, hole);
			glow = mix(glow, mix(vec3(0.85, 0.16, 0.02), vec3(1.0, 0.70, 0.20), smoothstep(0.35, 0.65, n3(d * 30.0 + flow * 3.0))), lake);
			col = mix(col, vec3(0.30, 0.05, 0.01), lake);
			hh = on * (rock * 0.0014 + fine * 0.0003) * (1.0 - 0.7 * inpit) - crack * 0.0006 - grid * 0.0004 + (down * 0.0050 + ribs * wall_ * 0.0018) * inpit + rim * 0.0030;
			rough = mix(0.42, 0.78, on);
			spec = mix(0.5, 0.3, on);
		}
	}
	// (end 124)
	// ---- 170-174: chairs and toys for the pool (pool_props.gd)
	if (mode == 163) {                     // a basketball's hide: pebbles packed all over it, each a little dome (no UVs: nothing meets at a pole)
		vec3 p = normalize(lp);
		float R = length(lp);
		float step163 = R * sqrt(12.566 / PEBBLES);   // (from one pebble to the next: 9.5 mm on a ball twice a real one's size)
		float k = clamp(1.9 - 2.5 * w / step163, 0.0, 1.0);
		float top = 0.62;
		if (k > 0.0) {
			vec3 to = pebble163(p) * R;                // (to the middle of this pebble)
			float r = length(to) / step163;
			float x = clamp((r - 0.08) / 0.50, 0.0, 1.0);
			top = mix(top, 1.0 - x * x * (3.0 - 2.0 * x), k);
			vec3 g = to / max(length(to), 0.00001) * (6.0 * x * (1.0 - x)) * 0.36 * k;
			g -= p * dot(g, p);
			N = normalize(N - (VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * g, 0.0)).xyz);
			NORMAL = N;
		}
		// ...and from further off than one can count them, the hide's own unevenness, coarser and coarser
		float mid = mix(0.5, n3(lp * 105.0 + sd), seen(105.0, w));
		float big = fb(lp * 17.0 + sd);
		col *= 0.60 + 0.54 * top + (0.12 + 0.36 * (1.0 - k)) * (mid - 0.5) + 0.14 * (big - 0.5);
		col = mix(col, col * vec3(1.06, 1.03, 0.98) + 0.03, top * smoothstep(0.45, 0.75, big) * 0.5);   // (rubbed pale where it has been bounced most)
		rough = mix(0.88, 0.54, top);
		spec = 0.42;
		glow = COLOR.rgb * 0.05 * fres;
	}
	if (mode == 170) {                     // blown-up vinyl (u metres along the nearest weld, v metres from it, 9 and more: none near; alpha 1 the taut film, 0 a weld's flat hem)
		float e = max(0.0007, w * 0.7);
		float hem = 1.0 - smoothstep(0.1, 0.4, al);
		float h0 = pucker170(UV, sd, w);
		vec3 creased = tip75(N, VERTEX, UV, vec2(pucker170(UV + vec2(e, 0.0), sd, w) - h0, pucker170(UV + vec2(0.0, e), sd, w) - h0) / e * (1.0 - hem));
		if (v < 0.09) { N = creased; }         // (further out there are no creases, and UVs that may stand still)
		NORMAL = N;
		vec3 rf = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, N), 0.0)).xyz);
		float side = pow(1.0 - clamp(dot(N, VIEW), 0.0, 1.0), 3.0);
		float soft = n3(lp * 6.0 + sd);        // (the film is never quite even: it wavers in the light)
		float rm = room(normalize(rf + vec3(0.0, 0.12 * (soft - 0.5), 0.0)), 0.05);
		col *= 0.95 + 0.07 * soft;
		col *= 1.0 - 0.3 * clamp(-h0 / 0.0021, 0.0, 1.0) * (1.0 - hem);
		col *= mix(1.0, rm, 0.2);
		col = mix(col, vec3(1.0), 0.5 * smoothstep(1.02, 1.4, rm) * (1.0 - hem));
		col = mix(col, min(COLOR.rgb * 1.12 + 0.07, vec3(1.0)), 0.5 * side);
		col *= 1.0 - 0.22 * (1.0 - smoothstep(0.0009, 0.0026 + w, v)) * (1.0 - hem);
		float grid = 0.5 + 0.5 * sin(u * 2400.0) * sin(v * 2400.0) * seen(380.0, w);
		col *= mix(1.0, 0.92 + 0.08 * grid, hem);
		rough = mix(0.17, 0.42, hem);
		spec = 0.55;
		glow = COLOR.rgb * (0.055 + 0.13 * side);   // (light gets into it and comes out at its edges)
	} else if (mode == 171) {              // soft squeezable vinyl, a bath toy's (alpha: how glossy; under 0.1 matt paint on it)
		float big = fb(lp * 9.0 + sd);
		float fine = n3(lp * 400.0 + sd) * seen(400.0, w);
		col *= 0.95 + 0.08 * big;
		col *= mix(1.0, room(rv, 0.32), 0.2);
		glow = COLOR.rgb * (0.05 + 0.15 * fres);
		rough = mix(0.62, 0.24, al) + 0.05 * fine;
		spec = 0.5;
		hh = big * 0.0008 + fine * 0.00006;
	} else if (mode == 172) {              // awning canvas (u, v metres across and along; alpha 1 the cloth, 0.5 a hem: u from its middle, stitched along v)
		float k = seen(400.0, w);
		float over = sin(u * 2500.0) * sin(v * 2500.0);
		float slub = n3(vec3(u * 34.0, v * 620.0, sd)) * 0.5 + n3(vec3(u * 620.0, v * 34.0, sd + 5.0)) * 0.5;
		float sun = fb(vec3(u * 3.1, v * 2.3, 4.0));   // (one bleaching for all its stripes)
		col *= 0.9 + 0.14 * slub + 0.1 * over * k;
		col = mix(col, col * 0.82 + 0.15, smoothstep(0.35, 0.8, sun) * 0.5);
		if (al < 0.8) {
			float row = line(abs(u) - 0.0065, 0.0013 + w * 0.6) * step(0.3, fract(v / 0.0085)) * seen(110.0, w);
			col = mix(col, vec3(0.96, 0.94, 0.87), row * 0.85);
			hh -= row * 0.0004;
		}
		rough = 0.93;
		spec = 0.14;
		back = col * 0.38;                     // (the sun comes through it)
		hh += over * 0.00012 * k + slub * 0.0003;
	} else if (mode == 173) {              // foam: closed cells, drawn out along it (u once round, v metres along; alpha 0: a cut end)
		float cell = n3(vec3(cy.xy * 26.0, v * 640.0) + sd) * seen(640.0, w) + 0.5 * (1.0 - seen(640.0, w));
		float drawn = n3(vec3(cy.xy * 15.0, v * 5.0) + sd);
		float dent = smoothstep(0.8, 0.9, n3(vec3(cy.xy * 1.7, v * 21.0) + sd * 2.0));
		col *= 0.9 + 0.09 * cell + 0.08 * drawn - 0.07 * dent;
		col = mix(col * vec3(0.9), col, smoothstep(0.0, 0.5, al));
		rough = 0.82;
		spec = 0.22;
		glow = COLOR.rgb * (0.04 + 0.1 * fres);
		hh = cell * 0.00025 - dent * 0.0012;
	} else if (mode == 174) {              // woven plastic webbing (u metres along the strap, v -1..1 across it; alpha 1 plain, 0 with a stripe down each side)
		float k = seen(230.0, w);
		float weft = 0.5 + 0.5 * sin(u * 1500.0 + 1.6 * sin(v * 27.0));
		float warp = 0.5 + 0.5 * sin(v * 60.0);
		vec3 pale = vec3(0.95, 0.95, 0.92);
		float st = smoothstep(0.42, 0.46, abs(v)) * (1.0 - smoothstep(0.62, 0.66, abs(v)));
		col = mix(col, pale, st * (1.0 - al));
		col *= mix(0.95, 0.8 + 0.22 * weft * warp + 0.1 * warp, k);
		col *= 1.0 - 0.25 * smoothstep(0.86, 0.98, abs(v));
		col *= 0.95 + 0.1 * n3(vec3(u * 21.0, v * 3.0, sd));
		rough = 0.46;
		spec = 0.4;
		back = col * 0.25;
		hh = weft * 0.0003 * k;
	}
	if (mode == 46) {                      // bamboo (u once round, v meters along; alpha 1 its waxy skin, 0 split: the pale fibers inside)
		vec2 rd = cy.xy;
		vec2 rf = rd * mix(8.0, 23.0, al);
		float fk = 1.0 - smoothstep(0.3, 0.9, length(fwidth(rf)));   // (fades out as they get finer than a pixel)
		float fi = mix(0.5, n3(vec3(rf, v * 6.0 + sd)), fk);
		float mott = fb(vec3(rd * 1.7, v * 8.0) + sd);
		float fleck = smoothstep(0.72, 0.8, n3(vec3(rd * 4.0, v * 42.0) + sd + 9.0)) * smoothstep(0.5, 0.62, n3(vec3(rd * 1.3, v * 5.0) + sd + 21.0));
		col *= 0.74 + 0.24 * fi + 0.3 * mott;
		col = mix(col, col * vec3(0.93, 1.02, 0.78), smoothstep(0.45, 0.7, n3(vec3(rd * 1.1, v * 3.2) + sd + 4.0)) * 0.5 * al);
		col = mix(col, col * vec3(0.55, 0.42, 0.3), fleck * 0.6 * al);
		rough = mix(0.74, 0.36, al) + 0.12 * mott;
		spec = mix(0.2, 0.42, al);
		hh = fi * mix(0.0004, 0.00018, al) * fk;
	}
	// ---- 175-177: printed cushions, the marimba chair's mallets (pool_chairs.gd)
	if (mode == 175 || mode == 176) {      // canvas printed with leaves, with lemons (u, v metres over the sewn cloth, however it curves; alpha 1 the print, times COLOR; 0.5 plain, COLOR alone: the piping)
		vec3 ink = print175(mode, UV, dFdx(UV), dFdy(UV));
		float k = seen(400.0, w);
		float over = sin(u * 2500.0) * sin(v * 2500.0);
		float slub = n3(vec3(u * 34.0, v * 620.0, sd)) * 0.5 + n3(vec3(u * 620.0, v * 34.0, sd + 5.0)) * 0.5;
		slub = mix(0.5, slub, seen(300.0, w));
		if (al > 0.75) { col *= ink; }
		col *= 0.92 + 0.12 * slub + 0.09 * over * k;
		rough = 0.93;
		spec = 0.14;
		hh = over * 0.00012 * k + slub * 0.0003;
	} else if (mode == 177) {              // yarn wound into a ball (u once round, v foot to top; alpha 0: a spark of light)
		float lay = smoothstep(0.46, 0.54, n3(vec3(cy.xy * 1.5, v * 2.6) + sd));
		float t1 = sin((v * 15.0 + u * 3.0) * 6.28318);
		float t2 = sin((v * 15.0 - u * 4.0) * 6.28318);
		float strand = mix(t1, t2, lay) * seen(420.0, w);
		float fuzz = n3(lp * 900.0 + sd) * seen(900.0, w) + 0.5 * (1.0 - seen(900.0, w));
		col *= 0.84 + 0.17 * strand + 0.16 * fuzz;
		rough = 0.96;
		spec = 0.1;
		hh = strand * 0.0005 + fuzz * 0.0002;
		glow = COLOR.rgb * 0.05 * fres;
		if (al < 0.5) { col = COLOR.rgb; glow = COLOR.rgb * 0.9; hh = 0.0; }
	}
	if (dye.a > 0.5) { col = pow(max(dyed(clamp(col, vec3(0.0), vec3(1.0)), pow(dye.rgb, vec3(2.2))), vec3(0.0)), vec3(1.0 / 2.2)); }
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	EMISSION = pow(max(glow, vec3(0.0)), vec3(1.6));
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	SPECULAR = spec;
	METALLIC = metal;
	BACKLIGHT = back;
	vec3 bumped = bump(N, VERTEX, hh);   // (outside the if: a pixel whose neighbour skipped it got a wrong slope, a dark dot)
	if (hh != 0.0) { NORMAL = bumped; }
}
"""

# Glass, clear enough to see what is in it. COLOR its tint as seen; alpha how deep the tint is. As potion_props.gd's: the room
# it would reflect is made up (tall windows to one side, the sky above).
const GLASS := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
varying vec3 lp;
NOISE
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 tint = COLOR.rgb;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
	float az = atan(rv.x, rv.z);
	float el = asin(clamp(rv.y, -1.0, 1.0));
	float tall = smoothstep(-0.12, 0.05, el) * (1.0 - smoothstep(0.65, 0.85, el));
	float win = (1.0 - smoothstep(0.06, 0.12, abs(az + 0.75))) * tall + (1.0 - smoothstep(0.015, 0.04, abs(az + 0.5))) * tall * 0.7;
	win += (1.0 - smoothstep(0.04, 0.1, abs(az - 2.0))) * tall * 0.45;
	float sky = smoothstep(0.6, 1.0, rv.y) * 0.15;
	float hl = clamp(win + sky, 0.0, 1.0);
	float seed = smoothstep(0.86, 0.9, n3(lp * 95.0)) * 0.14;
	float dust = smoothstep(0.55, 0.85, n3(lp * 20.0)) * 0.35;
	vec3 col = mix(tint * (0.85 + 0.35 * seed), vec3(0.97, 0.97, 0.92), hl);
	col = mix(col, vec3(0.7, 0.68, 0.62), dust * 0.25);
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	EMISSION = vec3(1.0, 0.97, 0.9) * win * 0.28 + pow(max(tint, vec3(0.0)), vec3(2.2)) * 0.05;
	ALPHA = clamp(0.1 + 1.1 * COLOR.a + 0.55 * fres + 0.8 * hl + 0.12 * dust, 0.0, 0.94);
	ROUGHNESS = 0.05 + 0.2 * dust;
	SPECULAR = 0.65;
}
"""

# What is in a bottle or a jar: lit through, darker through the thick of it, a pale ring at its top. Alpha 1 a clear drink, 0 thick.
const BREW := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 lp;
varying vec3 ln;
NOISE
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	float thick = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float sw = fb(lp * 13.0 + UV2.y * 31.0);
	vec3 col = COLOR.rgb * (0.7 + 0.5 * sw) * mix(1.25, mix(0.95, 0.6, COLOR.a), thick * thick);
	float top = smoothstep(0.8, 0.95, ln.y);
	col = mix(col, COLOR.rgb * 1.15 + 0.06, top * 0.6);
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	EMISSION = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2)) * (0.06 + 0.22 * (1.0 - thick) * COLOR.a);
	ROUGHNESS = 0.2;
	SPECULAR = 0.5;
}
"""
