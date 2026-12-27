# What the electronics (electronics_props.gd, Dec 26) are made of: four materials, all worked out by shaders. A mesh's bucket names one:
#   case    everything solid. The whole part of UV2.y says what it is, the rest is its own seed: 0 molded plastic (alpha: how glossy),
#           1 brushed metal (alpha: how polished), 2 perforated sheet (uv metres, alpha: its pitch), 3 speaker cloth (uv metres),
#           4 veneer (uv metres along and across the grain), 5 a circuit board (uv metres), 6 rubber, 7 a printed sticker (uv metres from
#           its top left corner, UV2.x its width, alpha its height x 5)
#   lit     whatever lights up. `on` 0 to 1: how far it is switched on. UV2.y: 0 a lamp, 1 colors that run along uv.x, 2 a slow breath,
#           3 a busy disk's flicker, 4 a level meter (uv.y up it, against `beat`), 5 bulbs that chase along uv.x, 6 a fan's blades (they
#           turn about their own z), 7 a ring that fills along uv.x as it comes on, 8 a halo that swells with `beat`. alpha: what glows when off
#   glass   a tinted pane
#   screen  dark glass, and on it one of the pictures of electronics_shows.gd
# All of it asks for the thing's own coordinates and the clock, never where it stands or who is looking: a real one and a disguise are
# the same at the same moment. No textures, no particles, no instance uniforms, no global random numbers.
extends RefCounted

const FS = preload("res://scripts/fine_shaders.gd")
const Shows = preload("res://scripts/electronics_shows.gd")

const PLASTIC := 0.0
const METAL := 1.0
const HOLES := 2.0
const CLOTH := 3.0
const VENEER := 4.0
const BOARD := 5.0
const RUBBER := 6.0
const STICKER := 7.0

const LAMP := 0.0
const FLOW := 1.0
const BREATH := 2.0
const BUSY := 3.0
const METER := 4.0
const CHASE := 5.0
const BLADES := 6.0
const SWEEP := 7.0
const BEAT := 8.0

static var _mats := {}


static func material(what: String) -> ShaderMaterial:
	if not _mats.has(what):
		var m := ShaderMaterial.new()
		var code := ""
		match what:
			"case":
				code = CASE.replace("NOISE", FS.NOISE)
			"lit":
				code = LIT
			"glass":
				code = GLASS
				m.render_priority = 1   # (after what is behind it)
			"screen":
				code = SCREEN.replace("PICTURES", Shows.code())
		m.shader = load("res://scripts/shader_ahead.gd").of(code)
		_mats[what] = m
	return _mats[what]


# (fx_warmup.gd draws each once behind the menus)
static func materials() -> Array:
	return [material("case"), material("lit"), material("glass"), material("screen")]


static func dress(mi: MeshInstance3D, what: String) -> void:
	mi.set_meta("no_grime", true)   # (its dust and wear are its own shader's)
	if what == "glass":
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# A room for a glossy thing to show: a pale ceiling, a dark skirting, tall windows. By which way it looks, never where it stands.
const ROOM := """
float room(vec3 rv, float blur) {
	float az = atan(rv.x, rv.z);
	float wd = cos(3.0 * az + 0.7);
	float win = smoothstep(0.66 - blur, 0.78 + blur * 0.6, wd) * smoothstep(0.03 - blur, 0.13 + blur, rv.y) * (1.0 - smoothstep(0.66 - blur, 0.76 + blur, rv.y));
	float sky = mix(0.42, 0.95, smoothstep(0.0, 0.95, rv.y));
	float low = mix(0.40, 0.14, smoothstep(-0.85, -0.02, rv.y));
	return mix(low, sky, smoothstep(-0.04 - blur * 0.6, 0.05 + blur * 0.6, rv.y)) + 0.6 * win;
}
"""

const CASE := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 lp;
varying vec3 ln;
NOISE
""" + ROOM + """
void vertex() { lp = VERTEX; ln = NORMAL; }
// how much of a pattern of frequency f (per metre) can still be seen when a dot is w metres
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
float line(float x, float w) { return 1.0 - smoothstep(w * 0.4, w, abs(x)); }
void fragment() {
	float kind = floor(UV2.y + 0.0005);
	float sd = fract(UV2.y + 0.0005) * 57.0;
	float al = COLOR.a;
	vec3 col = COLOR.rgb;
	float w = length(fwidth(lp)) * 0.7 + 1e-6;
	vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float big = fb(lp * 7.0 + sd);
	float up = smoothstep(0.6, 0.97, normalize(ln).y);
	float rough = 0.5;
	float spec = 0.45;
	float metal = 0.0;
	if (kind < 0.5) {                 // molded plastic: a fine spark-worn grain, or a gloss that shows the room
		float grain = mix(0.5, n3(lp * 1250.0), seen(1250.0, w));
		col *= 0.95 + 0.07 * big + 0.09 * (grain - 0.5) * (1.0 - al);
		float rm = room(rv, mix(0.55, 0.015, al));
		col += (rm - 0.52) * mix(0.012, 0.11, al * al) + fres * mix(0.03, 0.12, al);
		rough = mix(0.60, 0.13, al) + 0.10 * (grain - 0.5) * (1.0 - al);
		spec = mix(0.38, 0.6, al);
	} else if (kind < 1.5) {          // metal, brushed level all round
		vec3 an = abs(normalize(ln));
		vec2 g = an.y > 0.6 ? lp.xz : (an.x > 0.6 ? lp.zy : lp.xy);
		float fw = fwidth(g.y);
		float br = mix(0.5, n3(vec3(g.x * 9.0, g.y * 1500.0, sd)), seen(1500.0, fw)) * 0.5 + mix(0.5, n3(vec3(g.x * 3.0, g.y * 380.0, sd + 2.0)), seen(380.0, fw)) * 0.5;
		float rm = room(normalize(rv + vec3(0.0, (br - 0.5) * 0.4 * (1.0 - al), 0.0)), mix(0.34, 0.02, al));
		col *= mix(0.80 + 0.30 * rm, 0.34 + 0.86 * rm, al) * (0.95 + 0.10 * (br - 0.5) + 0.05 * big);
		col = mix(col, vec3(0.92, 0.95, 1.0), fres * 0.28);
		metal = 0.10 + 0.16 * al;
		rough = mix(0.44, 0.14, al) + 0.08 * (br - 0.5);
		spec = 0.6;
	} else if (kind < 2.5) {          // perforated sheet
		float pitch = mix(0.0035, 0.0125, al);
		vec2 c = UV / vec2(pitch, pitch * 0.866);
		c.x += 0.5 * mod(floor(c.y), 2.0);
		vec2 f = (fract(c) - 0.5) * vec2(1.0, 0.866);
		float d = length(f);
		float aa = max(length(fwidth(UV)) / pitch, 0.02);
		float hole = mix(1.0 - smoothstep(0.35 - aa, 0.35 + aa, d), 0.42, smoothstep(0.35, 1.0, aa));
		vec3 base = col * (0.94 + 0.1 * big);
		col = mix(base, base * 0.10, hole);
		col += base * (1.0 - hole) * (1.0 - smoothstep(0.35, 0.47, d)) * smoothstep(0.0, 0.3, -f.y) * 0.5 * (1.0 - smoothstep(0.2, 0.6, aa));
		rough = 0.42 + 0.4 * hole;
		spec = 0.5 * (1.0 - hole);
	} else if (kind < 3.5) {          // speaker cloth
		vec2 q = UV * 900.0;
		float k = seen(290.0, length(fwidth(UV)));
		col *= 0.86 + 0.20 * big + 0.22 * sin(q.x) * sin(q.y) * k + 0.14 * (n3(vec3(UV * vec2(40.0, 700.0), sd)) - 0.5) * seen(700.0, w);
		rough = 0.95;
		spec = 0.12;
	} else if (kind < 4.5) {          // veneer: long arches, dark pores, a thin satin lacquer
		vec2 g = UV;
		float bend = n3(vec3(g.x * 1.6, g.y * 5.0, sd)) * 0.9 + n3(vec3(g.x * 5.0, g.y * 16.0, sd + 4.0)) * 0.22;
		float ring = mix(0.5, 0.5 + 0.5 * sin((g.y * 26.0 + bend * 6.5) * 6.28318), seen(60.0, w));
		float fib = mix(0.5, n3(vec3(g.x * 26.0, g.y * 900.0, sd)), seen(900.0, w));
		float pore = smoothstep(0.66, 0.84, n3(vec3(g.x * 55.0, g.y * 1500.0, sd + 7.0))) * seen(1500.0, w);
		col *= 0.72 + 0.26 * ring + 0.24 * fib + 0.18 * big;
		col = mix(col, col * vec3(0.42, 0.34, 0.30), pore * 0.7);
		col += (room(rv, 0.32) - 0.55) * 0.035 + fres * 0.05;
		rough = 0.36 + 0.2 * pore;
	} else if (kind < 5.5) {          // a circuit board: copper runs under the lacquer, bright pads
		vec2 q = UV * 170.0;
		vec2 id = floor(q);
		float way = h3(vec3(id, sd));
		vec2 f = fract(q) - 0.5;
		float px = max(length(fwidth(q)), 0.02);
		float run = way < 0.36 ? abs(f.x) : (way < 0.72 ? abs(f.y) : abs(f.x + f.y) * 0.7);
		float near = 1.0 - smoothstep(0.5, 1.4, px);
		col = mix(col, col * 1.55 + 0.02, 0.8 * (1.0 - smoothstep(0.10, 0.10 + px, run)) * step(way, 0.93) * near);
		col = mix(col, vec3(0.80, 0.68, 0.38), (1.0 - smoothstep(0.17, 0.17 + px, length(f))) * step(0.90, h3(vec3(id, sd + 9.0))) * near);
		rough = 0.42;
	} else if (kind < 6.5) {          // rubber
		col *= 0.84 + 0.2 * big + 0.1 * mix(0.5, n3(lp * 260.0 + sd), seen(260.0, w));
		rough = 0.86;
		spec = 0.22;
	} else {                          // a sticker: rows of small print, a bar code at the foot of a tall one
		vec2 q = UV;
		vec2 sz = vec2(UV2.x, al * 0.2);
		float px = max(fwidth(q.x), fwidth(q.y));
		vec2 m = min(q, sz - q);
		float ink = line(min(m.x, m.y) - 0.0022, 0.0006);
		float pitch = 0.0056;
		float row = floor((q.y - 0.0048) / pitch);
		float fy = (q.y - 0.0048) / pitch - row;
		float bars = step(0.036, sz.y);
		float code = bars * step(sz.y - 0.0165, q.y);
		float len = step(q.x, sz.x - 0.0055 - sz.x * 0.45 * h3(vec3(row, sd, 8.0))) * step(0.0055, q.x);
		float glyph = step(0.42, h3(vec3(floor(q.x / 0.00105), row, floor(fy * 5.0) + sd)));
		float gap = step(0.18, fract(q.x / 0.0105 + h3(vec3(row, sd, 4.0))));
		float txt = step(0.22, fy) * step(fy, 0.74) * gap * len * step(q.y, sz.y - 0.0052 - bars * 0.0125) * step(0.0, row);
		ink = max(ink, txt * mix(0.5, 0.95 * glyph, seen(900.0, px)) * (1.0 - code));
		float bx = step(0.35, h3(vec3(floor((q.x - 0.0055) / 0.0008), sd, 6.0))) * step(0.0055, q.x) * step(q.x, sz.x * 0.72);
		ink = max(ink, code * mix(0.6, bx, seen(1250.0, px)) * step(q.y, sz.y - 0.0042));
		col *= 0.95 + 0.06 * big;
		col = mix(col, col.r + col.g + col.b > 1.4 ? vec3(0.09, 0.09, 0.11) : vec3(0.86, 0.87, 0.88), ink * 0.85);
		rough = 0.45;
	}
	if (kind < 6.5) {                 // (a little dust where it lies level)
		float dust = up * smoothstep(0.38, 0.8, fb(lp * 15.0 + sd));
		col = mix(col, mix(vec3(0.60, 0.58, 0.54), col, 0.5), dust * 0.16);
		rough += dust * 0.10;
	}
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = spec;
	METALLIC = metal;
}
"""

const LIT := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float on = 0.0;      // 0 dark .. 1 lit
uniform float beat = 0.0;    // how loud it is just now, 0 .. 1
varying vec3 lp;
void vertex() {
	lp = VERTEX;
	if (UV2.y >= 5.9995 && UV2.y < 6.9995 && on > 0.0) {      // a fan, turning about its own middle
		float a = fract(TIME * 2.3) * 6.2831853;
		mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		VERTEX.xy = m * VERTEX.xy;
		NORMAL.xy = m * NORMAL.xy;
	}
}
// gold, ember, violet, sky, and round again
vec3 flow(float x) {
	x = fract(x) * 4.0;
	vec3 a = vec3(1.0, 0.66, 0.16);
	vec3 b = vec3(1.0, 0.20, 0.05);
	vec3 c = vec3(0.62, 0.16, 1.0);
	vec3 d = vec3(0.16, 0.56, 1.0);
	vec3 r = mix(a, b, smoothstep(0.0, 1.0, x));
	r = mix(r, c, smoothstep(1.0, 2.0, x));
	r = mix(r, d, smoothstep(2.0, 3.0, x));
	return mix(r, a, smoothstep(3.0, 4.0, x));
}
float hash1(float x) { return fract(sin(x * 12.9898) * 43758.5453); }
void fragment() {
	float kind = floor(UV2.y + 0.0005);
	float sd = fract(UV2.y + 0.0005);
	vec3 col = COLOR.rgb;
	float lit = on;
	vec3 light = col;
	vec3 body = mix(vec3(0.05), col, 0.35);      // (the thing itself, unlit: a tinted lens)
	ROUGHNESS = 0.30;
	SPECULAR = 0.5;
	if (kind == 1.0) {
		light = flow(UV.x - TIME * 0.11 + sd);
		body = vec3(0.52, 0.52, 0.55);           // (a milky light guide)
	} else if (kind == 2.0) {
		lit *= 0.55 + 0.45 * sin(TIME * 1.7 + sd * 6.28318);
	} else if (kind == 3.0) {
		lit *= step(0.42, hash1(floor(TIME * 9.0) + sd * 37.0));
	} else if (kind == 4.0) {
		float c = floor(UV.y * 9.0);
		float own = 0.62 + 0.38 * sin(TIME * 7.3 + sd * 41.0) * sin(TIME * 4.1 + sd * 97.0);
		float gap = smoothstep(0.10, 0.18, fract(UV.y * 9.0)) * smoothstep(0.98, 0.90, fract(UV.y * 9.0));
		light = c < 5.0 ? vec3(0.25, 1.0, 0.42) : (c < 7.0 ? vec3(1.0, 0.72, 0.14) : vec3(1.0, 0.18, 0.08));
		body = light * mix(0.05, 0.20, gap);
		lit = step(c + 0.5, beat * own * 9.0) * gap;
	} else if (kind == 5.0) {
		lit *= 0.25 + 0.75 * smoothstep(0.35, 0.75, 0.5 + 0.5 * cos((UV.x - TIME * 1.4) * 2.0943951));
		body = mix(vec3(0.30), col, 0.45);
	} else if (kind == 6.0) {
		light = flow(sd - TIME * 0.11) * smoothstep(0.0, 0.06, length(lp.xy));
		lit = on * 0.42;
		body = col;
		ROUGHNESS = 0.45;
	} else if (kind == 7.0) {
		lit = smoothstep(UV.x, UV.x + 0.06, on * 1.06) * (0.86 + 0.14 * sin(TIME * 1.3 - UV.x * 6.28318));
		body = vec3(0.40, 0.40, 0.42);
	} else if (kind == 8.0) {
		lit = 0.35 * on + 1.1 * beat;
	}
	float g = max(lit, kind == 4.0 ? 0.0 : COLOR.a * (1.0 - on));
	ALBEDO = pow(clamp(body * (1.0 - 0.6 * g), 0.0, 1.0), vec3(2.2));
	EMISSION = pow(clamp(light, 0.0, 1.0), vec3(2.2)) * g * 1.35;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
"""

const GLASS := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
""" + ROOM + """
void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
	float shine = smoothstep(0.62, 1.3, room(rv, 0.03));
	ALBEDO = pow(clamp(mix(COLOR.rgb, vec3(0.93, 0.96, 1.0), shine), 0.0, 1.0), vec3(2.2));
	ALPHA = clamp(COLOR.a + 0.34 * shine + 0.40 * fres, 0.0, 0.9);
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
}
"""

const SCREEN := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float on = 0.0;      // 0 dark glass .. 1 the picture
uniform int program = 0;     // (electronics_shows.gd)
uniform float aspect = 1.6;  // how wide it is for its height
uniform float call = 0.0;    // (the telephone: 0 at rest .. 1 somebody is calling)
""" + ROOM + """
PICTURES
void fragment() {
	vec2 q = vec2((UV.x - 0.5) * aspect, 0.5 - UV.y);      // the picture: 1 high, 0 in its middle, y up
	float w = max(length(fwidth(q)) * 0.7, 0.0005);        // how much of it one dot of ours covers
	vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float shine = smoothstep(0.66, 1.25, room(rv, 0.05));
	bool tube = program == 1 || program == 2 || program == 5;
	vec3 dark = tube ? vec3(0.030, 0.036, 0.034) : vec3(0.011, 0.011, 0.014);
	ALBEDO = dark + vec3(0.070, 0.074, 0.082) * shine * (0.55 + fres) * (1.0 - 0.7 * on);
	ROUGHNESS = 0.16;
	SPECULAR = 0.35;
	if (program == 4 && on <= 0.0) {
		// a display telephone: its picture is printed under the glass until it rings
		vec3 c = clamp(picture(q, TIME, w), vec3(0.0), vec3(1.0));
		ALBEDO = c * c * 0.62 + vec3(0.05) * shine;
	} else if (on > 0.0) {
		vec2 p = q;
		if (tube) {      // (an old tube opens from a line)
			p.y /= max(smoothstep(0.0, 0.35, on), 0.02);
			p.x /= max(smoothstep(0.0, 0.22, on), 0.05);
		}
		vec3 c = abs(p.x) > aspect * 0.5 || abs(p.y) > 0.5 ? vec3(0.0) : clamp(picture(p, TIME, w), vec3(0.0), vec3(1.0));
		if (tube) {
			c *= 1.0 - 0.16 * (0.5 + 0.5 * sin(q.y * 1400.0)) * (1.0 - smoothstep(0.0012, 0.003, w));
			c *= 1.0 - 0.45 * smoothstep(0.25, 0.75, length(q / vec2(aspect, 1.0)));
			c += 0.75 * (1.0 - smoothstep(0.12, 0.5, on)) * step(abs(p.y), 0.5) * step(abs(p.x), aspect * 0.5);
		}
		EMISSION = c * c * (1.0 + 0.45 * c) * 1.2 * smoothstep(0.10, 0.9, on) + vec3(0.006, 0.007, 0.010) * smoothstep(0.0, 0.15, on);
	}
}
"""
