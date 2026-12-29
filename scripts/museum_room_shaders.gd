# The surfaces of museum_room.gd and museum_stair.gd: plaster, polished stucco and marble, green damask, dressed stone, a painted wall of
# rock layers, striped paper, frosted roof glass, the dusk seen through the dome, a gilt fringe. One shader each with only its own
# substance in it: these are the walls, and a wall fills the screen. UV in meters unless a surface says otherwise; COLOR as seen, its
# alpha as each one says; UV2.y a number of its own (the painted wall: how long it is).
# No textures, no particles, no instance uniforms.
extends RefCounted

const WD = preload("res://scripts/well_done_shaders.gd")

# Surfaces that are the kits' own, under a name of this file's: on a wall they cast no shadow.
const SAME := {"mr_gilt": "x_gilt", "mr_brass": "x_gilt", "mr_wood": "x_stave", "mr_paint": "x_lacquer", "mr_iron": "x_iron"}
# ...and these are two of the ones below, but drawn into a light's shadows as well: a ceiling's back, a column.
const CAST := {"mr_back": "mr_plaster", "mr_pillar": "mr_lustro"}
const TWO := ["mr_fringe"]   # (seen from both sides)

const FUNCS := """
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	vec2 j = floor(i + 1.5);   // (the next corner through floor() like its neighbor's own i, or the hash may jump: fine_shaders.gd's n3)
	return mix(mix(h2(i), h2(vec2(j.x, i.y)), f.x), mix(h2(vec2(i.x, j.y)), h2(j), f.x), f.y);
}
float n1(float x, float s) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h2(vec2(i, s)), h2(vec2(floor(i + 1.5), s)), f); }
float fb2(vec2 p) { return n2(p) * 0.58 + n2(p * 2.3 + 3.7) * 0.28 + n2(p * 5.1 + 9.1) * 0.14; }
// how much of a pattern of frequency f (per meter) can be seen when a pixel is w meters
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
// the normal tilted by the slope g of a height drawn over q (both in meters)
vec3 tip(vec3 nn, vec3 p, vec2 q, vec2 g) {
	vec3 px = dFdx(p); vec3 py = dFdy(p);
	vec2 qx = dFdx(q); vec2 qy = dFdy(q);
	float d = qx.x * qy.y - qx.y * qy.x;
	if (abs(d) < 1e-14) { return nn; }
	vec3 t = (px * qy.y - py * qx.y) / d;
	vec3 b = (py * qx.x - px * qy.x) / d;
	return normalize(nn - normalize(t) * g.x - normalize(b) * g.y);
}
"""

const FRAG := """
void fragment() {
	float u = UV.x;
	float v = UV.y;
	float sd = UV2.y;
	vec3 nn = normalize(NORMAL);
	float far = max(fwidth(u), fwidth(v));
	vec3 col = COLOR.rgb;
	float al = COLOR.a;
	vec3 glow = vec3(0.0);
	float rough = 0.85;
	float spec = 0.25;
	float metal = 0.0;
BODY
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	EMISSION = pow(clamp(glow, vec3(0.0), vec3(2.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	NORMAL = nn;
}
"""

const BODY := {
	# Plaster, painted (alpha 1: a gallery's white, almost flat; 0.5: floated by hand long ago).
	"mr_plaster": """
	float big = fb2(UV * 0.8 + 3.0);
	vec2 q = UV * vec2(4.6, 5.6) + big * 1.5;
	float a0 = n2(q);
	col *= 0.95 + 0.075 * big + 0.03 * (a0 - 0.5);
	vec2 g = vec2(n2(q + vec2(0.35, 0.0)) - a0, n2(q + vec2(0.0, 0.35)) - a0) * seen(6.0, far) * mix(0.075, 0.03, al);
	nn = tip(nn, VERTEX, UV, g);
	rough = 0.84;
	spec = 0.2;
""",
	# Stucco polished to a shine, or marble (alpha 1: deep color, pale veins; 0: pale stone, darker veins).
	"mr_lustro": """
	vec2 p = UV * 1.7 + vec2(sd * 7.3, sd * 3.1);
	float w1 = fb2(p);
	float cl = fb2(p * vec2(3.1, 2.2) + w1 * 2.6);
	float ve = abs(n2(p * vec2(2.4, 1.7) + cl * 1.2) - 0.5);
	float vein = (1.0 - smoothstep(0.004, 0.034 + far * 4.0, ve)) * smoothstep(0.34, 0.66, w1);
	col *= mix(0.86 + 0.22 * cl, 0.66 + 0.62 * cl, al);
	col = mix(col, mix(col * vec3(0.7, 0.68, 0.66), col * 1.7 + vec3(0.05, 0.055, 0.07), al), vein * 0.5);
	float up = smoothstep(-0.6, 0.9, (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).y);
	col *= 0.86 + 0.26 * up;
	float fres = pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 4.0);
	col += vec3(0.8, 0.86, 1.0) * fres * 0.09;
	rough = 0.4 + 0.1 * cl;
	spec = 0.5;
""",
	# Green damask: laurel laid in long diamonds, a flower where they cross, a fan of leaves in each (UV.x fitted to the wall; meters).
	"mr_damask": """
	vec2 c = fract(UV / vec2(0.6, 0.84)) - 0.5;
	if (abs(c.x) + abs(c.y) > 0.5) { c -= sign(c) * 0.5; }
	vec2 p = abs(c) * vec2(0.6, 0.84);
	float e = (0.5 - abs(c.x) - abs(c.y)) * 0.488;                    // meters in from the diamond's side
	float s = (0.5 + abs(c.y) - abs(c.x)) * 0.516;                    // meters along it
	float t = fract(s / 0.0573);
	float dd = abs(e - 0.005 - 0.017 * t) - 0.0082 * sin(3.14159 * sqrt(t));   // a leaf
	dd = min(dd, e - 0.0016);                                         // the stem
	vec2 k0 = vec2(0.3 - p.x, p.y);                                   // the flowers at the crossings
	vec2 k1 = vec2(p.x, 0.42 - p.y);
	vec2 kk = dot(k0, k0) < dot(k1, k1) ? k0 : k1;
	float kr = length(kk);
	if (kr < 0.06) {
		float pet = 0.031 + 0.011 * abs(cos(atan(kk.y, kk.x) * 4.0));
		dd = max(dd, 0.05 - kr);
		dd = min(dd, max(kr - pet, 0.0125 - kr));
		dd = min(dd, kr - 0.0075);
	}
	vec2 f = vec2(p.x, c.y * 0.84 + 0.075);                           // the fan: seven leaves out of a foot
	float fr = length(f);
	if (fr < 0.21) {
		float a = atan(f.x, f.y);
		float lobe = abs(fract(a / 0.42 + 0.5) - 0.5) * 2.0;          // 0 on a leaf's middle, 1 between two
		float reach = (0.175 - 0.032 * a) * (1.0 - 0.3 * lobe * lobe * lobe);
		float fan = max(max(fr - reach, a - 1.47), 0.03 - fr);
		fan = max(fan, 0.0026 - abs(lobe - 1.0) * fr * 0.21);
		fan = max(fan, 0.0016 - lobe * fr * 0.21 - step(reach * 0.74, fr));
		dd = min(dd, fan);
		dd = min(dd, abs(length(f - vec2(0.03, -0.018)) - 0.0125) - 0.0042);
		dd = min(dd, fr - 0.013);
	}
	float aw = far * 0.8 + 1e-5;
	float fig = 1.0 - smoothstep(-aw, aw, dd);
	fig = mix(fig, 0.36, smoothstep(0.012, 0.035, far));
	float near = seen(170.0, far);
	float tw = sin((u + v) * 1000.0) * near;
	float slub = near > 0.0 ? mix(0.5, n2(vec2(u * 18.0, v * 240.0)), near) : 0.5;
	col *= 0.86 + 0.12 * n2(UV * 1.7) + 0.08 * slub + 0.05 * tw * (1.0 - fig);
	col = mix(col, col * 1.42 + vec3(0.012, 0.022, 0.012), fig);
	glow = COLOR.rgb * fig * pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 3.0) * 0.12;
	rough = mix(0.95, 0.6, fig);
	spec = mix(0.12, 0.3, fig);
""",
	# Dressed stone in courses, each block 0.9 x 0.42 m, some cut in two (UV in blocks and courses; alpha under 0.8: one stone, UV in meters).
	"mr_stone": """
	vec2 q = UV;
	float h1 = fract(sd);
	float h3 = fract(sd * 7.3);
	float joint = 0.0;
	vec2 g = vec2(0.0);
	if (al > 0.8) {
		q = UV * vec2(0.9, 0.42);
		far = max(fwidth(q.x), fwidth(q.y));
		float row = floor(v);
		float x = u + 0.5 * mod(row, 2.0);
		vec2 id = vec2(floor(x), row);
		vec2 f = vec2(x - id.x, v - row);
		vec2 d = min(f, 1.0 - f) * vec2(0.9, 0.42);
		float side = f.x < 0.5 ? 1.0 : -1.0;
		if (h2(id + 5.0) > 0.6) {
			float m = f.x - 0.5;
			if (abs(m) * 0.9 < d.x) { d.x = abs(m) * 0.9; side = sign(m); }
			id.x += 0.5 * step(0.0, m);
		}
		h1 = h2(id * 2.0 + 1.0);
		h3 = h2(id * 2.0 + 17.0);
		float cd = min(d.x, d.y) + (n2(q * 34.0) - 0.5) * 0.005 * seen(34.0, far);
		joint = 1.0 - smoothstep(0.0025 - far * 0.4, 0.0065 + far * 0.6, cd);
		float edge = 1.0 - smoothstep(0.004, 0.02, cd);
		if (d.x < d.y) { g.x = edge * side; } else { g.y = edge * (f.y < 0.5 ? 1.0 : -1.0); }
		g *= 0.42 * seen(40.0, far);
		g += (vec2(h1, h3) - 0.5) * 0.07;
	}
	float big = fb2(q * 2.1 + h1 * 9.0);
	float mid = n2(q * vec2(17.0, 21.0) + h3 * 11.0);
	float grit = mix(0.5, n2(q * 150.0), seen(150.0, far));
	col *= (0.8 + 0.28 * h1) * (0.82 + 0.28 * big) * (0.9 + 0.1 * mid + 0.1 * grit);
	col = mix(col, col * vec3(1.1, 0.98, 0.84), h3 * 0.5);
	col = mix(col, vec3(0.6, 0.55, 0.47) * (0.55 + 0.35 * big), joint * 0.75);
	float e0 = n2(q * 26.0);
	g += vec2(n2(q * 26.0 + vec2(0.4, 0.0)) - e0, n2(q * 26.0 + vec2(0.0, 0.4)) - e0) * 0.3 * seen(26.0, far);
	nn = tip(nn, VERTEX, q, g);
	rough = 0.9;
	spec = 0.18;
""",
	# A wall painted for a room of old bones, flat like a stage set: layers of rock to about 1.6 m, shells curled up in them, ferns on
	# top (UV2.y: how long the wall is. The layers run level at its ends, so that two lengths meet; COLOR: the color above).
	"mr_mural": """
	float big = fb2(UV * 0.8 + 3.0);
	float a0 = n2(UV * vec2(4.6, 5.6) + big * 1.5);
	float brush = 0.955 + 0.07 * big + 0.03 * a0;
	float px = far * 0.75 + 1e-4;
	if (v < 2.35) {
		float end = clamp((sd * 0.5 - abs(u)) / 0.9, 0.0, 1.0);
		end = end * end * (3.0 - 2.0 * end);
		float fold = (n1(u * 0.42, 4.0) - 0.5) * 0.34 * end;
		float top = 1.6 + fold * 0.55 + (n1(u * 1.7, 9.0) - 0.5) * 0.09 * end;
		// ferns on the ground line, a shade off the wall behind them: one in most cells of 1.15 m, two fronds each
		float cell = floor(u / 1.15);
		float r0 = h2(vec2(cell, 21.0));
		float fx = (cell + 0.32 + 0.36 * r0) * 1.15;
		if (v > 1.4 && r0 > 0.24 && abs(fx) < sd * 0.5 - 0.5) {
			for (int i = 0; i < 2; i++) {
				float fi = float(i);
				vec2 p = vec2(u - fx, v - 1.5);
				float lean = (i == 0 ? 1.0 : -1.0) * (0.3 + 0.3 * h2(vec2(cell, 23.0 + fi)));
				float len = 0.46 + 0.28 * h2(vec2(cell, 27.0 + fi));
				p.x -= lean * p.y * (0.5 + p.y * 0.8);
				float t = clamp(p.y / len, 0.0, 1.0);
				float w = 0.1 * sin((t * 0.86 + 0.14) * 3.14159) * (1.1 - 0.5 * t);
				float k = fract(p.y * 25.0 - abs(p.x) * 11.0);
				float leaf = max(abs(p.x) - w, (abs(k - 0.5) - 0.33) * 0.04);
				leaf = max(min(leaf, abs(p.x) - 0.004), max(-p.y, p.y - len));
				col = mix(col, COLOR.rgb * 1.5 + vec3(0.02, 0.045, 0.03), (1.0 - smoothstep(-px, px, leaf)) * (0.75 - 0.25 * fi));
			}
		}
		float y = v - fold * smoothstep(0.0, 1.5, v);
		if (v < top + 0.01 + px * 3.0) {
			const float Y[9] = { 0.13, 0.3, 0.41, 0.66, 0.79, 1.02, 1.13, 1.33, 1.46 };
			const vec3 C[10] = { vec3(0.31, 0.225, 0.17), vec3(0.47, 0.34, 0.225), vec3(0.66, 0.53, 0.36), vec3(0.545, 0.375, 0.235), vec3(0.4, 0.33, 0.265),
					vec3(0.69, 0.575, 0.405), vec3(0.49, 0.30, 0.195), vec3(0.6, 0.475, 0.31), vec3(0.74, 0.64, 0.475), vec3(0.42, 0.37, 0.27) };
			vec3 rock = C[0];
			int at = 0;
			float line = 1.0;
			for (int i = 0; i < 9; i++) {
				float d = y - Y[i] - (n1(u * (1.1 + 0.17 * float(i)), 30.0 + float(i)) - 0.5) * 0.085 * end;
				rock = mix(rock, C[i + 1], smoothstep(-px, px, d));
				if (d > 0.0) { at = i + 1; }
				line = min(line, abs(d));
			}
			// what is painted into some of them: pebbles, short strokes
			if (at == 1 || at == 6) {
				vec2 g = vec2(u, y) * vec2(11.0, 15.0);
				vec2 id = floor(g);
				vec2 c = fract(g) - 0.5 - (vec2(h2(id), h2(id + 7.0)) - 0.5) * 0.3;
				float r = 0.15 + 0.15 * h2(id + 3.0);
				rock = mix(rock, rock * (h2(id + 9.0) > 0.5 ? 1.22 : 0.82), 1.0 - smoothstep(r - px * 13.0, r + px * 13.0, length(c)));
			} else if (at == 4 || at == 8) {
				float row = floor(y * 30.0);
				vec2 c = fract(vec2(u * 6.0 + 0.5 * mod(row, 2.0) + h2(vec2(row, 2.0)), y * 30.0)) - 0.5;
				float dash = max((abs(c.x) - 0.3) * 0.167, (abs(c.y) - 0.09) * 0.033);
				rock = mix(rock, rock * 0.84, 1.0 - smoothstep(-px, px, dash));
			}
			rock = mix(rock, rock * 0.72, (1.0 - smoothstep(0.0025, 0.0025 + px * 1.6, line)) * 0.8);
			// a shell: one in most cells of 1.7 m
			float sc = floor(u / 1.7);
			float s1 = h2(vec2(sc, 41.0));
			vec2 mid = vec2((sc + 0.25 + 0.5 * s1) * 1.7, 0.36 + 0.82 * h2(vec2(sc, 43.0)));
			float rad = 0.115 + 0.09 * h2(vec2(sc, 47.0));
			vec2 p = vec2(u, v) - mid;
			float r = length(p);
			if (h2(vec2(sc, 51.0)) > 0.22 && abs(mid.x) < sd * 0.5 - 0.35 && r < rad * 1.3) {
				float a = atan(p.y, p.x * (s1 > 0.5 ? 1.0 : -1.0)) / 6.28318 + 0.5;       // 0..1 once round
				float grow = log(max(r, 0.002) / rad) / 0.62 - a + 1.0;                  // each whole number one whorl further out
				float whorl = fract(grow);
				float rim = r - rad * exp(0.62 * (a - 1.0));
				float edge = min(whorl, 1.0 - whorl) * 0.62 * r;
				float ribs = abs(fract(a * 26.0 + whorl * 1.1) - 0.5) * 2.0;
				vec3 shell = vec3(0.83, 0.745, 0.585) * (0.88 + 0.16 * whorl);
				shell = mix(shell, vec3(0.6, 0.48, 0.34), smoothstep(0.55, 0.8, ribs) * 0.6 * seen(4.2 / max(r, 0.01), far));
				shell = mix(shell, vec3(0.3, 0.21, 0.15), 1.0 - smoothstep(0.0022, 0.0022 + px * 1.5, edge));
				rock = mix(rock, shell, 1.0 - smoothstep(-px, px, rim));
				rock = mix(rock, vec3(0.3, 0.21, 0.15), 1.0 - smoothstep(0.0028, 0.0028 + px * 1.5, abs(rim)));
				float mx = p.x * (s1 > 0.5 ? -1.0 : 1.0);                                // the shell's mouth
				rock = mix(rock, vec3(0.3, 0.21, 0.15), 1.0 - smoothstep(0.0024, 0.0024 + px * 1.5, max(abs(p.y), max(rad * 0.54 - mx, mx - rad))));
			}
			col = mix(col, rock, 1.0 - smoothstep(-px, px, v - top));
			col = mix(col, vec3(0.2, 0.17, 0.12), (1.0 - smoothstep(0.004, 0.004 + px * 1.5, abs(v - top))) * 0.7);
		}
	}
	col *= brush;
	rough = 0.88;
	spec = 0.16;
""",
	# Striped paper (UV.x in pairs of stripes, each 0.3 m or so; UV.y meters; COLOR: the warm stripe).
	"mr_paper": """
	float aw = fwidth(u) * 0.75 + 1e-5;
	float x = u - floor(u);
	float warm = clamp(smoothstep(-aw, aw, 0.25 - abs(x - 0.25)) + smoothstep(-aw, aw, x - 1.0), 0.0, 1.0);
	vec3 cream = vec3(0.925, 0.865, 0.755);
	float pin = 1.0 - smoothstep(0.009, 0.009 + aw * 1.6, abs(abs(x - 0.75) - 0.155));
	vec3 a = mix(cream, col, pin * 0.55);
	vec2 p = vec2(x - 0.25, fract(v / 0.32 + 0.5 * mod(floor(u), 2.0)) - 0.5) * vec2(0.3, 0.32);   // a sprig in every warm stripe
	float fw = fwidth(v) * 0.8 + 1e-5;
	float r = length(p);
	float sprig = r - (0.0125 + 0.0095 * abs(cos(atan(p.y, p.x) * 2.5)));
	sprig = min(sprig, max(abs(p.x) - 0.0014, max(p.y + 0.012, -0.085 - p.y)));
	vec2 lp = vec2(abs(p.x), p.y + 0.062);
	vec2 lq = vec2(lp.x * 0.78 + lp.y * 0.62, lp.y * 0.78 - lp.x * 0.62);
	if (lq.x > 0.0 && lq.x < 0.036) { sprig = min(sprig, abs(lq.y) - 0.0072 * sin(3.14159 * lq.x / 0.036)); }
	vec3 b = mix(col, mix(col, cream, 0.62), (1.0 - smoothstep(-fw, fw, sprig)) * seen(20.0, fwidth(v)));
	b = mix(b, col * 0.8, 1.0 - smoothstep(0.004, 0.004 + fw, r));
	col = mix(a, b, warm);
	float big = fb2(vec2(u * 0.35, v * 0.9));
	col *= 0.94 + 0.08 * big;
	col = mix(col, col * vec3(0.93, 0.9, 0.82), smoothstep(0.55, 0.8, big) * 0.5);
	rough = 0.86;
	spec = 0.2;
""",
	# Frosted glass in a roof, the last of the day behind it (UV in panes; alpha: how bright).
	"mr_frost": """
	vec2 id = floor(UV);
	vec2 f = UV - id;
	vec2 d = min(f, 1.0 - f);
	float rim = smoothstep(0.0, 0.16, d.x) * smoothstep(0.0, 0.2, d.y);
	float day = fb2(UV * 0.33 + 5.0);
	col *= (0.7 + 0.36 * day) * (0.94 + 0.12 * h2(id + 3.0)) * mix(0.72, 1.0, rim);
	col = mix(col, col * vec3(1.05, 0.98, 0.9), day * 0.5);
	glow = col * al;
	col *= 0.3;
	rough = 0.5;
	spec = 0.35;
""",
	# A strip of gold fringe (u meters along, v 0 at its braid to 1 at its tips).
	"mr_fringe": """
	float x = u / 0.0075;
	float id = floor(x);
	float k = seen(133.0, fwidth(u));
	float ply = sqrt(max(sin((x - id) * 3.14159), 0.0));
	if (v > 0.88 + 0.12 * h2(vec2(id, 3.0)) && k > 0.4) { discard; }
	float braid = 1.0 - smoothstep(0.2, 0.24, v);
	float weave = 0.5 + 0.5 * sin((u + v * 0.02) * 700.0) * seen(110.0, fwidth(u));
	col *= mix(mix(0.74, 0.34 + 0.72 * ply, k) * (1.0 + 0.3 * (h2(vec2(id, 8.0)) - 0.5) * k), 0.75 + 0.4 * weave, braid);
	col *= 1.0 - 0.45 * (smoothstep(0.17, 0.22, v) - smoothstep(0.24, 0.36, v));
	float up = smoothstep(-0.4, 0.8, (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).y);
	col *= 0.82 + 0.34 * up;
	metal = 0.25;
	rough = 0.42;
	spec = 0.5;
""",
}

# What is seen through the dome's glass. The sky is worked out from the way one looks, so it stands still behind the bars however one
# moves, as a real one does. Opaque: half the screen of blended glass costs more, and what lies behind it depends on the map's own sky.
# UV in panes; COLOR.a: how much of the glass itself shows (dust in its corners, the hall's lamps in it).
const SKY := """
uniform vec3 top = vec3(0.1, 0.17, 0.36);
uniform vec3 mid = vec3(0.22, 0.34, 0.6);
uniform vec3 low = vec3(0.56, 0.54, 0.68);
uniform vec3 last = vec3(0.96, 0.62, 0.45);
void fragment() {
	vec3 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 d = normalize(at - CAMERA_POSITION_WORLD);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float face = abs(dot(d, n));
	if (!FRONT_FACING) { d = reflect(d, n); }                         // (from outside: the sky in it)
	vec2 id = floor(UV);
	vec2 f = UV - id;
	vec2 lean = vec2(h2(id + 1.0), h2(id + 13.0)) - 0.5;
	d = normalize(d + vec3(lean.x, 0.0, lean.y) * 0.05);               // (no two panes sit quite alike)
	float y = max(d.y, 0.0);
	float hi = smoothstep(0.3, 0.98, y);
	float west = smoothstep(-0.35, 1.0, dot(d.xz / max(length(d.xz), 0.001), vec2(-0.75, -0.66)) * (1.0 - 0.6 * hi));
	vec3 c = mix(mix(low, mid, smoothstep(0.02, 0.5, y)), top, hi);
	c = mix(c, last, west * (1.0 - smoothstep(0.05, 0.75, y)) * 0.65);
	vec2 p = d.xz / (y + 0.28) * 1.5;
	p = vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8);
	float veil = smoothstep(0.46, 0.8, fb2(p * vec2(0.9, 2.3) + n2(p * 1.3) * 0.9 + 6.0));
	c = mix(c, mix(mix(mid, low, 0.55), mix(low, last, 0.6), west), veil * 0.62);
	vec2 g = d.xz / (y + 0.4) * 34.0;
	vec2 gi = floor(g);
	float s = h2(gi + 3.0);
	float star = step(0.972, s) * (1.0 - smoothstep(0.03, 0.09, length(g - gi - 0.3 - 0.4 * vec2(h2(gi + 5.0), h2(gi + 8.0)))));
	c += vec3(0.75, 0.82, 1.0) * star * hi * (1.0 - veil) * (0.25 + 0.5 * fract(s * 91.0));
	// the glass
	float rim = min(min(f.x, 1.0 - f.x) * 2.2, min(f.y * 1.5, (1.0 - f.y) * 3.0));
	c *= mix(1.0, mix(0.74, 1.0, smoothstep(0.0, 0.3, rim)) * (0.92 + 0.14 * h2(id + 21.0)), COLOR.a);
	c = c * COLOR.rgb + vec3(0.5, 0.33, 0.17) * pow(max(1.0 - face, 0.0), 3.0) * 0.3 * COLOR.a;
	ALBEDO = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2));
}
"""

static var _mats := {}


static func owns(b: String) -> bool:
	return b.begins_with("mr_")


static func material(b: String) -> Material:
	if SAME.has(b):
		return WD.material(SAME[b])
	b = CAST.get(b, b)
	if not _mats.has(b):
		var how := "diffuse_burley, cull_back"
		if b == "mr_sky":
			how = "unshaded, cull_disabled, shadows_disabled"
		elif b in TWO:
			how = "diffuse_burley, cull_disabled"
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of("shader_type spatial;\nrender_mode %s;\n" % how + FUNCS + (SKY if b == "mr_sky" else FRAG.replace("BODY", BODY[b])))
		_mats[b] = m
	return _mats[b]


static func dress(mi: MeshInstance3D, b: String) -> void:
	if not CAST.has(b):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# (fx_warmup.gd: one of each shader made here)
static func materials() -> Array:
	return (BODY.keys() + ["mr_sky"] + SAME.keys()).map(material)
