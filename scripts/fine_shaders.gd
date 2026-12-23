# The substances of fine_kit.gd (read its header: what UV, UV2 and COLOR carry). SOLID draws one of them per material (`mode`,
# fine_kit.gd MODES); GLASS and BREW are a bottle and what is in it. NOISE is put in where the word stands.
extends RefCounted

const NOISE := """
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0)), f.x), f.y), f.z);
}
float fb(vec3 p) { return n3(p) * 0.55 + n3(p * 2.1 + 3.7) * 0.3 + n3(p * 4.3 + 9.1) * 0.15; }
"""

const SOLID := """
shader_type spatial;
render_mode diffuse_burley, CULL;
uniform int mode = 0;
uniform sampler2D sheet : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 lp;
varying vec3 ln;
NOISE
void vertex() { lp = VERTEX; ln = NORMAL; }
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
	float hor = exp(-pow((rv.y - 0.02) / (0.16 + blur), 2.0));
	float az = atan(rv.x, rv.z);
	float win = exp(-pow((az + 0.75) / (0.16 + blur * 0.8), 2.0)) * smoothstep(-0.1, 0.25, rv.y);
	win += 0.6 * exp(-pow((az - 1.9) / (0.22 + blur * 0.8), 2.0)) * smoothstep(-0.1, 0.25, rv.y);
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
		float perf = line(fract(v / 0.125 + 0.5) - 0.5, 0.018) * seen(60.0, w);
		float lay = n3(vec3(v * 900.0, 2.0, 1.0)) * 0.6 + n3(vec3(v * 260.0, lp.xz * 9.0)) * 0.4;
		vec3 wall = col * (0.95 + 0.04 * quilt) * (1.0 - perf * 0.2) - dot1 * vec3(0.12, 0.06, 0.02);
		vec3 ends = col * (0.72 + 0.32 * lay);
		col = mix(ends, wall, al);
		rough = 0.95;
		spec = 0.1;
		hh = mix(lay * 0.0008, quilt * 0.0011 - perf * 0.0012, al);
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
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	EMISSION = pow(max(glow, vec3(0.0)), vec3(1.6));
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	SPECULAR = spec;
	METALLIC = metal;
	BACKLIGHT = back;
	if (hh != 0.0) { NORMAL = bump(N, VERTEX, hh); }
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
	EMISSION = vec3(1.0, 0.97, 0.9) * win * 0.28 + pow(tint, vec3(2.2)) * 0.05;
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
