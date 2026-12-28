# The shaders of the shop props (coffee_props_kit.gd FX says which is whose) and where each picture is on their printed sheet.
# NOISE is put in where the word stands (fine_shaders.gd). Read when the first shop prop is built, not before.
extends RefCounted

# assets/textures/shop/print.png, in pixels of 2048: [x, y, width, height] (tools/make_shop_print.py draws into these)
const SHEET := {
	"menu_a": [8, 8, 620, 860], "menu_b": [644, 8, 620, 860],
	"tips": [1280, 8, 420, 300], "beans": [1280, 324, 420, 420], "daily": [1716, 8, 324, 130], "wake": [1716, 154, 324, 110], "gauge": [1716, 280, 300, 300],
	"syrup_0": [1280, 760, 180, 250], "syrup_1": [1468, 760, 180, 250], "syrup_2": [1656, 760, 180, 250], "syrup_3": [1844, 760, 180, 250],
	"last_one": [1716, 596, 324, 150],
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
	float up = 1.0 - pow(1.0 - age, 1.7);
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
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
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
	ALBEDO = pow(col, vec3(2.2));
	ROUGHNESS = mix(0.36, 0.6, white);
	SPECULAR = 0.45;
}
"""
