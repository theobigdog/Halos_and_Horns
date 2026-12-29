# The shaders of the shop props (coffee_props_kit.gd FX says which is whose) and where each picture is on their printed sheet.
# NOISE is put in where the word stands (fine_shaders.gd). Read when the first shop prop is built, not before.
extends RefCounted

# assets/textures/shop/print.png, in pixels of 2048: [x, y, width, height] (tools/make_shop_print.py draws into these)
const SHEET := {
	"menu_a": [8, 8, 620, 860], "menu_b": [644, 8, 620, 860],
	"tips": [1280, 8, 420, 300], "beans": [1280, 324, 420, 420], "daily": [1716, 8, 324, 130], "wake": [1716, 154, 324, 110], "gauge": [1716, 280, 300, 300],
	"syrup_0": [1280, 760, 180, 250], "syrup_1": [1468, 760, 180, 250], "syrup_2": [1656, 760, 180, 250], "syrup_3": [1844, 760, 180, 250],
	"last_one": [1716, 596, 324, 150],
	"crate_oranges": [8, 1030, 496, 248], "crate_peppers": [518, 1030, 496, 248], "crate_corn": [1028, 1030, 496, 248], "crate_eggplants": [1538, 1030, 496, 248],
	"dial": [8, 1292, 300, 300], "plaid": [322, 1292, 256, 256], "holey": [592, 1292, 240, 240], "fresh": [846, 1292, 264, 150], "sunny": [1124, 1292, 210, 150],
	"spice_0": [1348, 1292, 216, 120], "spice_1": [1578, 1292, 216, 120], "spice_2": [1808, 1292, 216, 120],
	"souls": [846, 1456, 300, 70], "no_sale": [1160, 1456, 200, 120], "price": [1374, 1456, 200, 120], "maker": [1588, 1456, 332, 90],
	"strike": [8, 884, 584, 134],
	"pop_side": [122, 1606, 350, 115], "pop_sign": [122, 1735, 350, 100], "spun": [122, 1849, 350, 104], "on_a_stick": [122, 1967, 162, 76], "first": [298, 1967, 76, 76], "bottle": [388, 1967, 84, 70],
	"hook_a_duck": [486, 1606, 240, 96], "three_rings": [486, 1716, 420, 118], "ring_sign": [486, 1848, 390, 110], "hold_on": [486, 1972, 150, 70], "his_name": [650, 1972, 124, 70],
	"tickets": [740, 1606, 202, 98], "soul": [972, 1606, 168, 116], "ask": [920, 1736, 330, 300], "imp_knows": [1264, 1606, 530, 104], "fate": [1264, 1724, 288, 188],
	"brain_freeze": [1264, 1926, 200, 110], "snow_0": [1566, 1724, 116, 118], "snow_1": [1696, 1724, 116, 118], "snow_2": [1826, 1724, 116, 118],
}

# Puffs of steam or spice that face whoever looks. VERTEX where it comes out, UV its corner, UV2 (when, how big), COLOR its tint.
# idle 1: always there, by the clock; 0: a burst, t seconds after it began (under 0: nothing).
const PUFF := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_disabled, shadows_disabled, diffuse_lambert_wrap;
uniform float idle = 0.0;
uniform float t = -1.0;
uniform float rise = 0.2;
uniform float wide = 1.0;
uniform float gap = 0.8;
varying float age;
varying float sd;
NOISE
void vertex() {
	sd = UV2.x;
	float a = idle > 0.5 ? fract(TIME / 3.4 + sd) : (t - sd * gap) / 1.05;
	float on = idle > 0.5 || (t > 0.0 && a > 0.0 && a < 1.0) ? 1.0 : 0.0;
	age = clamp(a, 0.0, 1.0);
	vec3 c = VERTEX;
	float up = 1.0 - pow(max(1.0 - age, 0.0), 1.7);
	c.y += rise * mix(age, up, 0.6) * (0.8 + 0.4 * fract(sd * 7.3));
	c.x += (sin(age * 4.0 + sd * 40.0) * 0.022 + (fract(sd * 13.7) - 0.5) * 0.09 * up) * wide;
	c.z += (cos(age * 3.3 + sd * 29.0) * 0.016 + (fract(sd * 23.1) - 0.5) * 0.07 * up) * wide;
	vec4 v = MODELVIEW_MATRIX * vec4(c, 1.0);
	v.xy += UV * UV2.y * 0.5 * mix(0.3, 1.0, sqrt(age)) * on * length(MODEL_MATRIX[0].xyz);
	VERTEX = (inverse(MODELVIEW_MATRIX) * v).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	float n = fb(vec3(UV * 1.5 + sd * 31.0, age * 1.4 + sd * 9.0));
	float a = 1.0 - smoothstep(0.15, 0.95, length(UV) + (n - 0.45) * 0.8);
	ALBEDO = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 1.0;
	ALPHA = COLOR.a * a * smoothstep(0.0, 0.14, age) * (1.0 - smoothstep(0.35, 1.0, age));
}
"""

# Many small things that fly (Pen.fly): UV and UV2.x the middle of each, where it lies; UV2.y its own number.
# kind 0: thrown up one after another, t seconds since the first, and back to where it lies (`from` 1: out of `src` to there).
# kind 1: whirled round the y axis, t 0..1 all the way through: whole turns, so it ends where it began. Under 0: at rest.
const FLY := """
shader_type spatial;
render_mode diffuse_burley;
uniform int kind = 0;
uniform float t = -1.0;
uniform float gloss = 0.5;
uniform float spin = 9.0;
uniform float high = 0.3;
uniform float flight = 0.7;
uniform float spread = 0.5;
uniform float from = 0.0;
uniform vec3 src = vec3(0.0);
varying vec3 lp;
NOISE
vec3 turn(vec3 v, vec3 ax, float a) { return v * cos(a) + cross(ax, v) * sin(a) + ax * dot(ax, v) * (1.0 - cos(a)); }
void vertex() {
	vec3 c = vec3(UV, UV2.x);
	float sd = UV2.y;
	vec3 l = VERTEX - c;
	lp = l + sd * 3.0;
	vec3 ax = normalize(vec3(fract(sd * 5.3) - 0.5, fract(sd * 9.7) - 0.5, fract(sd * 3.1) - 0.45));
	if (t >= 0.0) {
		if (kind == 0) {
			float f = clamp((t - sd * spread) / flight, 0.0, 1.0);
			vec3 a = mix(c, src, from);
			c = mix(a, c, f);
			c.y += high * (0.6 + 0.6 * fract(sd * 7.7)) * 4.0 * f * (1.0 - f);
			float an = spin * f;
			l = turn(l, ax, an) * (f > 0.0 && f < 1.0 ? 1.0 : 0.0);
			NORMAL = turn(NORMAL, ax, an);
		} else {
			float k = t * t * (3.0 - 2.0 * t);
			float w = sin(3.14159 * t);
			float an = -6.28318 * k * (3.0 + floor(fract(sd * 6.1) * 3.0));
			c = turn(c, vec3(0.0, 1.0, 0.0), an);
			c.y += w * 0.05 * fract(sd * 11.3) * (0.6 + 0.4 * sin(t * 40.0 + sd * 50.0));
			float an2 = 6.28318 * k * floor(2.0 + spin * fract(sd * 4.7));
			l = turn(turn(l, vec3(0.0, 1.0, 0.0), an), ax, an2);
			NORMAL = turn(turn(NORMAL, vec3(0.0, 1.0, 0.0), an), ax, an2);
		}
	}
	VERTEX = c + l;
}
void fragment() {
	vec3 col = COLOR.rgb * (0.86 + 0.26 * n3(lp * 160.0));
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.85, 0.28, gloss);
	SPECULAR = 0.4;
}
"""

# A latte's top, its middle at UV 0 and the cup's wall at 1: a sleeper with a halo (u 1), stirred round into one with horns (u 0).
const LATTE := """
shader_type spatial;
render_mode diffuse_burley;
uniform float u = 1.0;
varying vec2 q0;
NOISE
void vertex() { q0 = vec2(UV.x, -UV.y); }   // (its top away from who stands in front)
float seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }
float face(vec2 p, float horns) {   // (how white it is)
	float w = 0.02 + fwidth(p.x) * 1.2;
	float head = length((p - vec2(0.0, -0.16)) * vec2(0.94, 1.0)) - 0.44;
	float white = 1.0 - smoothstep(-w, w, head);
	float line = 1.0;
	for (float s = -1.0; s < 2.0; s += 2.0) {
		vec2 e = p - vec2(0.17 * s, -0.1);
		float lid = horns > 0.5 ? seg(e, vec2(-0.09 * s, -0.035), vec2(0.075 * s, 0.05)) : abs(length(e - vec2(0.0, 0.05)) - 0.09) + step(0.02, e.y) * 1.0;
		line = min(line, lid);
	}
	vec2 m = p - vec2(0.0, -0.27);
	float smile = abs(length(m - vec2(0.0, 0.08)) - 0.17) + step(-0.0, m.y) * 1.0;
	line = min(line, smile);
	white *= smoothstep(0.018, 0.018 + w * 1.6, line);
	if (horns > 0.5) {
		for (float s = -1.0; s < 2.0; s += 2.0) {
			vec2 h = p - vec2(0.27 * s, 0.2);
			float y = clamp(h.y / 0.42, 0.0, 1.0);
			float mid = s * (0.14 * sin(y * 2.6));
			float d = abs(h.x - mid) - 0.105 * (1.0 - y);
			white = max(white, (1.0 - smoothstep(-w, w, d)) * step(-0.06, h.y) * step(h.y, 0.42));
		}
	} else {
		float ring = abs(length((p - vec2(0.0, 0.52)) * vec2(1.0, 2.4)) - 0.33) - 0.075;
		white = max(white, 1.0 - smoothstep(-w, w * 2.0, ring));
	}
	return white;
}
void fragment() {
	float r = length(q0);
	float stir = sin(3.14159 * u);
	float an = stir * stir * 5.5 * (1.0 - smoothstep(0.1, 1.0, r)) + (1.0 - u) * 6.28318;
	vec2 p = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * q0;
	p += (vec2(n3(vec3(p * 5.0, 1.0)), n3(vec3(p * 5.0, 7.0))) - 0.5) * (0.035 + 0.35 * stir);
	float white = mix(face(p, 1.0), face(p, 0.0), smoothstep(0.42, 0.58, u));
	white = mix(white, 0.55 + 0.5 * (n3(vec3(p * 4.0, 3.0)) - 0.5), stir * 0.55);
	float cloud = fb(vec3(q0 * 4.0, 2.0));
	float bub = n3(vec3(q0 * 46.0, 5.0));
	vec3 crema = mix(vec3(0.62, 0.36, 0.17), vec3(0.76, 0.5, 0.27), cloud);
	crema *= 0.94 + 0.1 * bub;
	crema = mix(crema, vec3(0.5, 0.27, 0.12), smoothstep(0.82, 1.0, r) * 0.7);
	vec3 foam = vec3(0.985, 0.955, 0.9) * (0.96 + 0.06 * bub);
	vec3 col = mix(crema, foam, white);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.36, 0.6, white);
	SPECULAR = 0.45;
}
"""

# The skins of what grows, hatches or swims (market_props.gd). COLOR as seen, UV2.y a number of its own, UV x once round, y foot to stalk.
# kind 0 citrus peel; 1 waxy (a pepper, an eggplant); 2 a corn cob; 3 an eggshell (alpha: how speckled); 4 a fish (v tail to head,
# u 0.25 its back; alpha 1 scaled); 5 a sunflower's face (UV its middle at 0, its rim at 1).
const SKIN := """
shader_type spatial;
render_mode diffuse_burley;
uniform int kind = 0;
varying vec3 lp;
NOISE
void vertex() { lp = VERTEX; }
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
void fragment() {
	float w = max(length(dFdx(lp)), length(dFdy(lp)));
	float sd = UV2.y * 37.0;
	vec3 col = COLOR.rgb;
	vec3 g = vec3(0.0);        // (the slope of its little hills and dimples)
	float rough = 0.4;
	float spec = 0.45;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	if (kind == 0) {
		float ks = seen(330.0, w);
		vec3 q = lp * 330.0 + sd;
		float p0 = n3(q);
		g = (vec3(n3(q + vec3(0.3, 0.0, 0.0)), n3(q + vec3(0.0, 0.3, 0.0)), n3(q + vec3(0.0, 0.0, 0.3))) - p0) * 0.85 * ks;
		col *= 0.94 + 0.10 * n3(lp * 17.0 + sd) + 0.10 * (p0 - 0.5) * ks;
		col = mix(col, col * vec3(0.80, 0.86, 0.5), smoothstep(0.93, 1.0, UV.y) * 0.6);
		rough = 0.40 + 0.14 * p0;
	} else if (kind == 1) {
		float st = n3(vec3(UV.x * 26.0, UV.y * 2.2, sd));
		float big = n3(lp * 9.0 + sd);
		col *= 0.88 + 0.12 * st + 0.14 * big;
		col = mix(col, col * 1.25 + 0.05, smoothstep(0.88, 0.94, n3(lp * 300.0 + sd)) * 0.4 * seen(300.0, w));
		col += vec3(0.9, 0.95, 1.0) * fres * 0.10;
		rough = 0.17 + 0.10 * st;
		spec = 0.6;
	} else if (kind == 2) {
		vec2 q = vec2(UV.x * 16.0, UV.y * 30.0 + 0.5 * mod(floor(UV.x * 16.0), 2.0));
		vec2 id = floor(q);
		vec2 f = fract(q) - 0.5;
		float d = length(f * vec2(1.0, 1.05));
		float far = 1.0 - smoothstep(0.2, 0.7, fwidth(q.y));
		float tone = h3(vec3(mod(id.x, 16.0), id.y, floor(sd)));
		col *= 0.86 + 0.22 * tone;
		col = mix(col, vec3(0.98, 0.92, 0.70), step(0.86, tone) * 0.6);
		col *= mix(0.88, mix(0.45, 1.06, smoothstep(0.58, 0.34, d)), far);
		col = mix(col, vec3(1.0, 0.97, 0.80), smoothstep(0.22, 0.05, length(f - vec2(-0.12, 0.14))) * 0.35 * far);
		rough = 0.30;
	} else if (kind == 3) {
		float sp = smoothstep(0.80, 0.86, n3(lp * 210.0 + sd)) * seen(210.0, w) + 0.7 * smoothstep(0.80, 0.85, n3(lp * 95.0 + sd * 2.0)) * seen(95.0, w);
		col *= 0.95 + 0.07 * n3(lp * 24.0 + sd);
		col = mix(col, vec3(0.36, 0.22, 0.13), clamp(sp, 0.0, 1.0) * COLOR.a * 0.75);
		col += COLOR.rgb * vec3(0.10, 0.07, 0.05) * fres;
		rough = 0.48;
	} else if (kind == 4) {
		float back = 0.5 + 0.5 * sin(UV.x * 6.28318);              // (1 along its back, 0 its belly)
		vec2 q = vec2(UV.x * 34.0, UV.y * 30.0);
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 f = vec2(fract(q.x) - 0.5, fract(q.y));
		float far = (1.0 - smoothstep(0.25, 0.8, fwidth(q.x))) * COLOR.a;
		float edge = smoothstep(0.10, 0.0, abs(length(f * vec2(1.0, 0.85) - vec2(0.0, 0.82)) - 0.62));
		float tone = h3(vec3(floor(q), 3.0));
		vec3 silver = vec3(0.86, 0.88, 0.90);
		vec3 body = mix(silver, col, smoothstep(0.38, 0.78, back + 0.10 * (n3(vec3(UV.y * 22.0, UV.x * 9.0, sd)) - 0.5)));
		body = mix(body, vec3(0.95, 0.70, 0.66), smoothstep(0.12, 0.0, abs(back - 0.44)) * 0.35);
		body *= 0.94 + 0.12 * tone * far;
		body = mix(body, body * 0.60, edge * far * 0.7);
		body = mix(body, body * 0.35, smoothstep(0.78, 0.84, n3(vec3(UV.y * 46.0, UV.x * 40.0, sd))) * smoothstep(0.6, 0.8, back) * 0.7);
		body += (0.5 + 0.5 * cos(6.28318 * (vec3(0.0, 0.33, 0.67) + fres * 1.2 + UV.y))) * 0.08 * (0.3 + fres);
		col = mix(col * (0.9 + 0.16 * n3(lp * 40.0)), body, COLOR.a);
		rough = 0.20 + 0.15 * tone;
		spec = 0.65;
	} else if (kind == 6) {              // popped corn
		float soft = n3(lp * 130.0 + sd);
		col *= 0.90 + 0.13 * soft;
		col += COLOR.rgb * 0.05 * fres;
		rough = 0.86;
		spec = 0.25;
	} else {
		float r = length(UV);
		float an = atan(UV.y, UV.x);
		float far = seen(260.0, w);
		// seeds in their two sets of spirals
		float s1 = 0.5 + 0.5 * sin(an * 21.0 + sqrt(r) * 46.0);
		float s2 = 0.5 + 0.5 * sin(an * 34.0 - sqrt(r) * 60.0);
		float seed = mix(0.5, s1 * s2 * 1.7, far);
		col = mix(vec3(0.30, 0.26, 0.10), vec3(0.17, 0.09, 0.05), smoothstep(0.15, 0.5, r));
		col = mix(col, vec3(0.62, 0.40, 0.12), smoothstep(0.70, 0.95, r + 0.1 * (seed - 0.5)));
		col *= 0.55 + 0.75 * seed;
		rough = 0.85;
		spec = 0.15;
	}
	NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * g, 0.0)).xyz);
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
}
"""

# What never stands still, by the clock alone. kind 0: held at its foot (`base`), its top swaying: `amp` meters at `tall` above it.
# 1: afloat, bobbing (`phase`). 2: going round its own y, a tail wagging behind it. COLOR's alpha: how glossy.
const DRIFT := """
shader_type spatial;
render_mode diffuse_burley;
uniform int kind = 0;
uniform float base = 0.0;
uniform float tall = 1.0;
uniform float amp = 0.05;
uniform float phase = 0.0;
uniform float glow = 0.0;
varying vec3 lp;
NOISE
vec2 spin(vec2 v, float a) { return vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a)); }
void vertex() {
	lp = VERTEX;
	if (kind == 0) {
		float k = pow(max(VERTEX.y - base, 0.0) / tall, 1.7) * amp;
		VERTEX.x += k * (sin(TIME * 1.05) + 0.45 * sin(TIME * 1.9 + lp.x * 5.0 + lp.z * 4.0));
		VERTEX.z += k * (0.8 * cos(TIME * 0.83 + 1.0) + 0.35 * sin(TIME * 2.2 + lp.x * 4.0 - lp.z * 5.0));
	} else if (kind == 1) {
		float r1 = 0.075 * sin(TIME * 1.55 + phase);
		float r2 = 0.060 * sin(TIME * 1.9 + phase * 1.7);
		VERTEX.xy = spin(VERTEX.xy, r1);
		VERTEX.zy = spin(VERTEX.zy, r2);
		NORMAL.xy = spin(NORMAL.xy, r1);
		NORMAL.zy = spin(NORMAL.zy, r2);
		VERTEX.y += 0.0045 * sin(TIME * 1.9 + phase * 2.3);
	} else {
		float w = smoothstep(0.012, -0.075, VERTEX.z);
		VERTEX.x += w * 0.017 * sin(TIME * 7.5 + VERTEX.z * 38.0);
		float a = TIME * 0.75;
		VERTEX.xz = spin(VERTEX.xz, a);
		NORMAL.xz = spin(NORMAL.xz, a);
		VERTEX.y += 0.016 * sin(TIME * 0.61) + 0.006 * sin(TIME * 1.7);
	}
}
void fragment() {
	vec3 col = COLOR.rgb * (0.95 + 0.08 * n3(lp * 40.0));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(col, vec3(0.0)), vec3(2.2)) * glow * (0.35 + fres);   // (rubber with the light through it)
	ROUGHNESS = mix(0.75, 0.16, COLOR.a);
	SPECULAR = 0.5;
}
"""

const RIPPLE := """
varying vec3 lp;
NOISE
void vertex() { lp = VERTEX; }
float waves(vec2 p) {
	return n3(vec3(p * 26.0 + vec2(TIME * 0.35, 0.0), TIME * 0.55)) * 0.65 + n3(vec3(p * 60.0 - vec2(0.0, TIME * 0.5), TIME * 0.8)) * 0.35;
}
void fragment() {
	float h0 = waves(lp.xz);
	vec2 g = vec2(waves(lp.xz + vec2(0.004, 0.0)) - h0, waves(lp.xz + vec2(0.0, 0.004)) - h0) * 1.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * normalize(vec3(-g.x, 1.0, -g.y)), 0.0)).xyz);
	float line = smoothstep(0.075, 0.0, abs(h0 - 0.52));
	vec3 col = COLOR.rgb * (0.80 + 0.35 * h0) + vec3(0.55, 0.75, 0.78) * line * 0.22;
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
"""
# The top of the water in a tub, and in a bowl one looks through.
const WATER := "shader_type spatial;\nrender_mode diffuse_burley;\n" + RIPPLE + "}\n"
const POND := "shader_type spatial;\nrender_mode diffuse_burley, cull_disabled, depth_draw_never;\n" + RIPPLE + "	ALPHA = COLOR.a * (0.55 + 0.45 * line);\n}\n"

# Little lamps lit in turn (UV2.y: 0, a third, two thirds), by the clock.
const LAMP := """
shader_type spatial;
render_mode diffuse_burley;
void fragment() {
	float x = fract(TIME * 0.55 + UV2.y);
	float on = smoothstep(0.0, 0.06, x) * (1.0 - smoothstep(0.42, 0.52, x));
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ALBEDO = col * 0.6;
	EMISSION = col * mix(0.16, 1.7, on);
	ROUGHNESS = 0.2;
}
"""

# The imp's ball: embers turning slowly in the dark; u 1 wide awake.
const BALL := """
shader_type spatial;
render_mode diffuse_burley;
uniform float u = 0.0;
varying vec3 lp;
NOISE
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 q = lp * 22.0;
	float a = TIME * 0.35 + q.y * 0.5;
	q.xz = vec2(q.x * cos(a) - q.z * sin(a), q.x * sin(a) + q.z * cos(a));
	float n = fb(q + vec3(0.0, -TIME * 0.45, 0.0));
	float veins = smoothstep(0.16, 0.0, abs(n - 0.5)) * 0.8 + smoothstep(0.55, 0.8, n) * 0.6;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 hot = mix(vec3(0.80, 0.10, 0.03), vec3(1.0, 0.72, 0.20), clamp(veins * (0.6 + 0.6 * u), 0.0, 1.0));
	ALBEDO = vec3(0.05, 0.015, 0.03);
	EMISSION = hot * veins * mix(0.45, 2.6, u) + vec3(0.9, 0.25, 0.12) * fres * mix(0.12, 0.6, u);
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
}
"""
