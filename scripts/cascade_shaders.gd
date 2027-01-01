# The cascade's water, and what lies under it (cascade.gd): bright painted streaks and froth, a clear turquoise pool, a floor of glass tiles.
# Time comes from TIME only, nothing reads the screen, and Low draws the same as High. `lava` = 1 turns each one into its hellish twin.
# Colors are written as seen and turned linear once (pow 2.2) at the end. Whole-number hashes.
extends RefCounted

const NOISE := """
float hh(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(32768));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1.0, 0.0)), f.x), mix(hh(i + vec2(0.0, 1.0)), hh(i + vec2(1.0, 1.0)), f.x), f.y);
}
// 0 in the heart of a cell, near 1 where cells meet: the net of light on a pool's floor, the lace of old foam
float net(vec2 p, float t) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = vec2(float(x), float(y));
			float h1 = hh(i + c);
			float h2 = hh(i + c + 71.0);
			vec2 o = 0.5 + 0.38 * vec2(sin(t * (0.7 + h1) + h1 * 40.0), cos(t * (0.7 + h2) + h2 * 40.0));
			vec2 d = c + o - f;
			a = min(a, dot(d, d));
		}
	}
	return sqrt(a);
}
"""

# Running water, solid (marble right behind it). UV: metres across and along; UV2.x: seconds it takes the water to get here, UV2.y: how far
# down its drop (0 at the lip .. 1 landing). COLOR: r falling, g froth, b a lump of foam, a 0 = a channel on the level (straight sides).
const RUN := """
shader_type spatial;
render_mode cull_back, diffuse_burley;
uniform float lava = 0.0;
varying float stretch;
varying vec3 across;
""" + NOISE + """
void vertex() {
	stretch = COLOR.a < 0.5 ? length(MODEL_MATRIX[2].xyz) : 1.0;
	across = normalize((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	float t = TIME * (lava > 0.5 ? 0.3 : 1.0);
	if (COLOR.b > 0.5) {
		float lump = vn(vec2(UV.x * 7.0 + 3.0, UV.y * 7.0 - t * 2.2)) * 0.6 + vn(vec2(UV.x * 17.0, UV.y * 11.0 - t * 3.1)) * 0.4;
		VERTEX += NORMAL * (lump - 0.55) * 0.11;
	} else {
		VERTEX += NORMAL * (vn(vec2(UV.x * 7.0, (UV2.x - t) * 3.0)) - 0.5) * 0.016 * COLOR.r;
	}
}
void fragment() {
	float t = TIME * (lava > 0.5 ? 0.22 : 1.0);
	float fall = COLOR.r;
	float down = UV2.y;
	float go = UV2.x * stretch - t;
	float slant = dot(VIEW, across);
	float x = UV.x;
	// strands: broad, middling and fine, each a little deeper in the sheet, so they slide over each other as you walk past
	float s1 = vn(vec2(x * 11.0, go * 2.1));
	float s2 = vn(vec2((x + slant * 0.03) * 27.0 + 5.0, go * 3.3 + 9.0));
	float s3 = vn(vec2((x - slant * 0.02) * 61.0 + 2.0, go * 4.7));
	float pw = fwidth(x);
	float fine = 1.0 - smoothstep(0.004, 0.016, pw);
	float s = s1 * 0.46 + s2 * 0.34 + mix(0.5, s3, fine) * 0.2;
	float side = 0.86 - abs(x);
	bool level = COLOR.a < 0.5;
	if (!level && COLOR.b < 0.5) {   // the sheet's edges are ragged
		float rag = vn(vec2(go * 5.0, x > 0.0 ? 3.0 : 9.0)) * 0.6 + vn(vec2(go * 13.0, x > 0.0 ? 13.0 : 19.0)) * 0.4;
		if (side < 0.075 * rag * (0.4 + fall)) {
			discard;
		}
	}
	float bub = 0.0;
	if (COLOR.b > 0.5) {   // froth: a heap of bubbles, thin at its edges
		vec2 q = vec2(x * 19.0, UV2.y * 5.0 - t * 1.4);
		bub = net(q, t * 1.6) * 0.65 + net(q * 2.3 + 4.0, t * 2.0) * 0.35;
		if (bub > 1.05 - 1.1 * abs(UV2.y * 2.0 - 1.0) * (0.55 + 0.45 * s1) + 0.3 * s2) {
			discard;
		}
	}
	vec2 p = vec2(x, UV.y * stretch);
	float rip = vn(vec2(p.x * 9.0 + s1, p.y * 7.0 - t * 3.4));
	vec3 col;
	float white;
	float hot = 0.0;
	if (lava < 0.5) {
		// on the level: turquoise glass tiles seen through it, light running over them
		vec2 b = (p + (vec2(rip, s1) - 0.5) * 0.035) / 0.115;
		vec2 fb = abs(fract(b) - 0.5);
		float aa = pw / 0.115 + 0.02;
		float grout = smoothstep(0.44 - aa, 0.47 + aa, max(fb.x, fb.y)) * (1.0 - smoothstep(0.1, 0.5, aa));
		vec3 flat_col = mix(vec3(0.09, 0.66, 0.76), vec3(0.24, 0.86, 0.89), hh(floor(b)) * 0.75 + 0.25 * rip);
		flat_col = mix(flat_col, vec3(0.62, 0.95, 0.95), grout * 0.45 + smoothstep(0.62, 0.85, rip) * 0.45);
		// falling: pale turquoise in the hollows, white on the strands
		vec3 fall_col = mix(vec3(0.27, 0.75, 0.86), vec3(0.62, 0.89, 0.96), smoothstep(0.24, 0.5, s));
		col = mix(flat_col, fall_col, smoothstep(0.1, 0.75, fall));
		float glassy = 1.0 - smoothstep(0.02, 0.3, down + (s1 - 0.5) * 0.25);        // smooth and clear where it bends over the lip
		white = smoothstep(0.36, 0.72, s + 0.14 * down) * fall * mix(1.0, 0.3, glassy);
		white += smoothstep(0.7, 1.0, down) * fall * 0.3;
		white = max(white, smoothstep(0.66, 0.84, s) * 0.55 * (1.0 - fall));
	} else {
		float plate = vn(vec2(x * 6.0 + 1.0, go * 2.6)) * 0.62 + vn(vec2(x * 17.0, go * 5.0 + 4.0)) * 0.38;
		hot = 1.0 - smoothstep(0.34, 0.56, plate - 0.1 * fall * (1.0 - down));
		hot = max(hot, 0.55 * smoothstep(0.55, 0.8, s2));
		col = mix(vec3(0.17, 0.05, 0.04), vec3(0.98, 0.36, 0.05), hot);
		col = mix(col, vec3(1.0, 0.78, 0.26), smoothstep(0.8, 1.05, hot * (0.55 + 0.6 * s1)));
		white = 0.0;
	}
	// froth where a drop lands, breaking into lace as it runs on
	float g = COLOR.g;
	float foam = 0.0;
	if (g > 0.01) {
		float lace = net(vec2(p.x * 9.0, p.y * 8.0 - t * 2.4), t * 1.5);
		float lace2 = net(vec2(p.x * 21.0, p.y * 19.0 - t * 5.6), t * 2.0);
		foam = smoothstep(0.0, 0.3, g * 1.6 - (1.0 - lace) * 0.8 - (1.0 - lace2) * 0.45);
	}
	if (COLOR.b > 0.5) {
		foam = 1.0;
		white = 1.0;
	}
	float shade = COLOR.b > 0.5 ? 1.0 - 0.95 * bub : mix(1.0, smoothstep(0.2, 0.75, s2 * 0.45 + mix(0.5, s3, fine) * 0.55), fall);
	if (lava < 0.5) {
		white = clamp(max(white, foam), 0.0, 1.0);
		col = mix(col, mix(vec3(0.7, 0.88, 0.96), vec3(0.95, 0.99, 1.0), shade), white);
	} else {
		col = mix(col, vec3(1.0, 0.6, 0.14) * (0.7 + 0.3 * shade), foam * 0.85);
		hot = max(hot, foam);
	}
	// each strand is round: it catches the sun on one side
	float bump = (vn(vec2(x * 27.0 + 5.35, go * 3.3 + 9.0)) - s2) * 0.55 + (vn(vec2(x * 11.0 + 0.3, go * 2.1)) - s1) * 0.5;
	NORMAL = normalize(NORMAL - across * bump * (0.35 + 0.65 * fall));
	col = pow(max(col, vec3(0.0)), vec3(2.2));
	ALBEDO = col * (lava > 0.5 ? 0.6 : 0.92);
	EMISSION = lava > 0.5 ? col * hot * 1.25 : col * 0.1;
	ROUGHNESS = lava > 0.5 ? 0.75 - 0.3 * hot : mix(0.12, 0.6, white);
	SPECULAR = 0.5;
}
"""

# The pool's surface. UV: the pool's own floor plan in metres (the fall lands along z = -1.8). Clear in the middle, so whoever stands
# in it shows; froth and rings only near the fall.
const POOL := """
shader_type spatial;
render_mode cull_back, depth_draw_never, diffuse_burley;
uniform vec2 basin = vec2(3.38, 3.18);   // the water's edge: half across, and along
uniform float lava = 0.0;
varying vec2 pp;
varying vec3 vx;
varying vec3 vz;
""" + NOISE + """
void vertex() {
	pp = UV;
	vx = normalize((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	vz = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
}
void fragment() {
	float t = TIME * (lava > 0.5 ? 0.3 : 1.0);
	vec2 p = pp;
	float rim = (1.0 - length(vec2(p.x, p.y + 1.8) / basin)) * min(basin.x, basin.y) * 0.975;      // metres to the edge, near enough
	float d = length(vec2(max(abs(p.x) - 0.78, 0.0), p.y + 1.74));                 // metres from where the fall lands
	float w1 = vn(p * 2.3 + vec2(t * 0.22, -t * 0.3));
	float w2 = vn(p * 5.1 + vec2(-t * 0.4, t * 0.33) + w1 * 1.4);
	float w3 = vn(p * 11.0 + vec2(t * 0.7, t * 0.55));
	// rings running out from the fall, dying away
	float reach = smoothstep(0.2, 0.5, d) * (1.0 - smoothstep(0.6, 2.7, d));
	float ph = d * 19.0 - t * 4.2 + (w1 - 0.5) * 5.0;
	float ring = sin(ph) * reach;
	vec2 away = normalize(vec2(sign(p.x) * max(abs(p.x) - 0.78, 0.0), p.y + 1.74) + vec2(0.0, 0.0001));
	vec2 g = vec2(vn(p * 5.1 + vec2(0.45 - t * 0.4, t * 0.33) + w1 * 1.4) - w2, vn(p * 5.1 + vec2(-t * 0.4, 0.45 + t * 0.33) + w1 * 1.4) - w2) * 0.55;
	g += away * cos(ph) * reach * 0.22;
	vec3 n = normalize(NORMAL - vx * g.x - vz * g.y);
	float ndv = clamp(dot(n, VIEW), 0.0, 1.0);
	float graze = pow(1.0 - ndv, 3.0);
	// froth: solid white under the fall, lace farther out; a thin broken line where the water laps at the marble
	float amount = 1.0 - smoothstep(0.04, 0.95, d + (w2 - 0.5) * 0.35);
	float lace = net(vec2(p.x, p.y - t * 0.33) * 6.0 + w1, t);
	float lace2 = net(vec2(p.x, p.y - t * 0.4) * 15.0 + w2 * 1.5, t * 1.5);
	float foam = smoothstep(0.0, 0.3, amount * 1.62 - (1.0 - lace) * 0.85 - (1.0 - lace2) * 0.45);
	float lap = (1.0 - smoothstep(0.02, 0.09, rim + (w2 - 0.5) * 0.09)) * 0.7;
	foam = max(foam, lap * smoothstep(0.3, 0.6, w3 + 0.2));
	float crest = smoothstep(0.55, 1.0, ring) * 0.5;
	float glint = 0.0;
	{   // a sparkle here and there, each in its own time
		vec2 q = p * 5.0 + vec2(w1, w2) * 0.6;
		float hc = hh(floor(q) + 40.0);
		vec2 f = fract(q) - 0.5 - (vec2(hh(floor(q) + 3.0), hh(floor(q) + 9.0)) - 0.5) * 0.5;
		float on = pow(max(sin(t * (0.9 + hc * 1.4) + hc * 50.0), 0.0), 6.0) * step(0.5, hc);
		float star = max(1.0 - length(f * vec2(3.2, 14.0)), 1.0 - length(f * vec2(14.0, 3.2)));
		glint = clamp(max(star, 0.0) * 2.2, 0.0, 1.0) * on;
	}
	vec3 col;
	float a;
	if (lava < 0.5) {
		col = mix(vec3(0.1, 0.71, 0.82), vec3(0.3, 0.9, 0.92), smoothstep(0.3, 0.75, w2 * 0.6 + w1 * 0.4));
		col = mix(col, vec3(0.62, 0.97, 0.97), clamp(crest + graze * 0.25, 0.0, 1.0));
		col = mix(col, mix(vec3(0.74, 0.92, 0.97), vec3(0.97, 1.0, 1.0), smoothstep(0.1, 0.6, w3 * 0.6 + lace2 * 0.4)), foam);
		col = mix(col, vec3(1.0, 1.0, 0.94), glint);
		a = 0.28 + 0.34 * graze + crest * 0.25;
	} else {
		// plates of crust adrift on the glow, thicker the farther they have come
		float seam = net(p * 2.4 + vec2(w1, w2) * 0.9 + vec2(0.0, -t * 0.35), t * 0.6);
		float plate = (1.0 - smoothstep(0.36, 0.62, seam + (w3 - 0.5) * 0.16)) * smoothstep(0.25, 1.5, d + (w1 - 0.5));
		col = mix(mix(vec3(0.95, 0.3, 0.03), vec3(1.0, 0.62, 0.14), smoothstep(0.55, 0.95, seam)), vec3(0.2, 0.06, 0.045) * (0.8 + 0.5 * w3), plate * 0.92);
		col = mix(col, vec3(1.0, 0.72, 0.22), max(foam, crest * 0.6));
		a = 0.5 + 0.1 * graze;
		glint = 0.0;
	}
	a = clamp(max(max(a, foam * 0.94), glint), 0.0, 0.96);
	col = pow(max(col, vec3(0.0)), vec3(2.2));
	NORMAL = n;
	ALBEDO = col;
	EMISSION = lava > 0.5 ? col * 1.1 : col * (0.1 + 0.4 * glint);
	ALPHA = a;
	ROUGHNESS = lava > 0.5 ? 0.6 : mix(0.07, 0.7, foam);
	SPECULAR = lava > 0.5 ? 0.15 : 0.5;
}
"""

# The pool's floor: glass tiles in rings round the fall, a gold line, a rising sun of pale glass edged in gold, and the net of light the water throws on it.
const TILES := """
shader_type spatial;
render_mode cull_back, diffuse_burley;
uniform float lava = 0.0;
varying vec2 pp;
""" + NOISE + """
void vertex() {
	pp = UV;
}
void fragment() {
	vec2 q = vec2(pp.x, (pp.y + 1.8) * 1.063);        // (the basin is a hair deeper across than along: make its rings round)
	float r = length(q);
	float ang = atan(q.y, q.x);
	float px = max(fwidth(pp.x), fwidth(pp.y));
	float far = 1.0 - smoothstep(0.02, 0.09, px);
	float row = floor(r / 0.13);
	float many = max(floor((row + 0.5) * 0.13 * 3.14159 / 0.15), 3.0);
	float along = ang / 3.14159 * many + 0.5 * mod(row, 2.0);
	float id = hh(vec2(floor(along) + 7.0, row));
	float wide = (row + 0.5) * 0.13 * 3.14159 / many;
	float gap = min(min(fract(r / 0.13), 1.0 - fract(r / 0.13)) * 0.13, min(fract(along), 1.0 - fract(along)) * wide);
	float grout = 1.0 - smoothstep(0.003, 0.006 + px, gap);
	vec3 col = mix(vec3(0.04, 0.53, 0.66), vec3(0.2, 0.8, 0.85), id);
	col = mix(col, vec3(0.03, 0.4, 0.6), step(0.86, hh(vec2(floor(along), row + 50.0))) * 0.7);
	col *= mix(1.0, 0.94 + 0.12 * smoothstep(0.1, 0.9, fract(r / 0.13)), far);
	// the sun: rays by turns long and short
	float ray = abs(fract(ang / 3.14159 * 9.0) - 0.5) * 2.0;
	float ray2 = abs(fract(ang / 3.14159 * 9.0 + 0.5) - 0.5) * 2.0;
	float edge = px * 2.0 + 0.004;
	float out1 = r - 1.12 - max(1.0 - ray * 1.15, 0.0);
	float out2 = r - 1.12 - 0.55 * max(1.0 - ray2 * 1.15, 0.0);
	float pale = 1.0 - smoothstep(-edge, edge, min(out1, out2));
	float gold = 1.0 - smoothstep(0.05, 0.05 + edge * 2.0, abs(min(out1, out2)));
	float band = 1.0 - smoothstep(0.02, 0.02 + edge, abs(r - 2.62));
	float band2 = 1.0 - smoothstep(0.05, 0.05 + edge, abs(r - 2.62));
	vec3 g_col = lava > 0.5 ? vec3(0.62, 0.3, 0.12) : vec3(0.95, 0.78, 0.36);
	vec3 w_col = lava > 0.5 ? vec3(0.3, 0.12, 0.1) : vec3(0.36, 0.84, 0.88);
	if (lava > 0.5) {
		col = mix(vec3(0.16, 0.1, 0.1), vec3(0.3, 0.16, 0.13), id);
	}
	float speck = mix(1.0, 0.88 + 0.16 * id, far);
	col = mix(col, w_col * speck, max(pale, band2));
	col = mix(col, lava > 0.5 ? vec3(0.9, 0.3, 0.05) : vec3(0.66, 0.92, 0.92), grout * 0.7 * far);
	col = mix(col, g_col * speck, max(gold, band));
	// light, gathered and spread by the water above
	float t = TIME * (lava > 0.5 ? 0.3 : 1.0);
	vec2 c = pp * 2.1 + vec2(vn(pp * 1.7 + t * 0.2), vn(pp * 1.7 - t * 0.17 + 9.0)) * 0.9;
	float l1 = net(c, t * 0.9);
	float l2 = net(c * 1.37 + 5.0, t * 0.8 + 3.0);
	float web = smoothstep(0.5, 0.92, l1) * 0.7 + smoothstep(0.5, 0.92, l2) * 0.45;
	web *= mix(0.4, 1.0, 1.0 - smoothstep(0.03, 0.14, px));
	col = pow(max(col, vec3(0.0)), vec3(2.2));
	ALBEDO = col * (0.8 + 0.45 * web);
	EMISSION = (lava > 0.5 ? vec3(0.75, 0.16, 0.02) : vec3(0.25, 0.6, 0.6)) * web * 0.28;
	ROUGHNESS = 0.3;
	SPECULAR = 0.5;
}
"""
