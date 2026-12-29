# What the household and laundry props (household_props.gd, laundry_props.gd, Dec 27) are made of. Plastic, enamel, metal, rubber,
# lamps and glass are the electronics' (electronics_look.gd: "case", "lit", "glass"); this file adds what those haven't got:
#   soft    everything woven, grown or sawn, both sides drawn. The whole part of UV2.y says what it is, the rest is its own seed, UV is
#           in metres, UV2.x is the size of its pattern (m): 0 plain weave, 1 stripes across uv.y, 2 gingham, 3 dots, 4 denim, 5 knitting,
#           6 toweling, 7 wood (grain along uv.y; alpha: how glossy), 8 straw and bristles along uv.y, 9 wicker, 10 yarn twisted along uv.y,
#           11 a plume (uv.x -1 to 1 across it, uv.y 0 to 1 along it), 12 cardboard with a printed gloss, 13 metal (alpha: how smooth)
#           (cloth: alpha is how fuzzy; the second color of 1, 2 and 3 is cream, or the color itself darkened when that is pale)
#   live    the same with a switch of its own, `on`, and three more sorts that move while it is on, off the clock alone: 14 a ribbon tied
#           to a fan (uv.y metres from its knot, UV2.x how long it is), 15 clothes tumbling in a drum round the part's own z (TUMBLE below:
#           the seed's sixteenths say which lump), 16 the drum itself, perforated steel, 17 a fan's five blades (both round the part's own z)
#   suds    the water and foam behind a washer's window: uv -1 to 1, `on` 0 to 1 how far it runs
#   puff    dust, steam and bubbles: a ball that fades out toward its edge
# All of it asks for the thing's own coordinates and the clock, never where it stands or who is looking: a real one and a disguise are
# the same at the same moment. No textures, no particles, no instance uniforms, no global random numbers.
extends RefCounted

const FS = preload("res://scripts/fine_shaders.gd")
static var Base: GDScript:   # (read when first asked for, not before the menu)
	get:
		if Base == null:
			Base = load("res://scripts/electronics_look.gd")
		return Base

static var _mats := {}


static func material(what: String) -> ShaderMaterial:
	if what in ["case", "lit", "glass"]:
		return Base.material(what)
	if not _mats.has(what):
		var m := ShaderMaterial.new()
		var code := ""
		match what:
			"soft": code = SOFT.replace("NOISE", FS.NOISE).replace("MOVES", "")
			"live": code = SOFT.replace("NOISE", FS.NOISE).replace("MOVES", MOVES)
			"suds": code = SUDS.replace("NOISE", FS.NOISE)
			"puff":
				code = PUFF
				m.render_priority = 2
		m.shader = load("res://scripts/shader_ahead.gd").of(code)
		_mats[what] = m
	return _mats[what]


# (fx_warmup.gd draws each once behind the menus)
static func materials() -> Array:
	return [material("soft"), material("live"), material("suds"), material("puff")]


static func dress(mi: MeshInstance3D, what: String) -> void:
	mi.set_meta("no_grime", true)   # (its dust and wear are its own shader's)
	if what in ["glass", "suds", "puff"]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if what == "live" and mi.mesh != null:      # (what moves in the shader reaches further than it lies)
		mi.custom_aabb = mi.mesh.get_aabb().grow(0.28)


# Where lump i of a load lies in the drum when it stands still, from the drum's middle: how far out, at what angle.
static func lump(i: int) -> Vector2:
	return Vector2(0.158, -PI * 0.5 + (i - 2.0) * 0.47) if i < 5 else Vector2(0.066, -PI * 0.5 + (i - 5.5) * 1.3)


const MOVES := """
#define MOVING
uniform float on = 0.0;      // 0 still .. 1 it runs
vec2 lump(float i) { return i < 4.5 ? vec2(0.158, -1.5708 + (i - 2.0) * 0.47) : vec2(0.066, -1.5708 + (i - 5.5) * 1.3); }
vec2 on_ring(vec2 q) { return vec2(cos(q.y), sin(q.y)) * q.x; }
void move(inout vec3 v, inout vec3 n, vec2 uv, vec2 uv2) {
	float kind = floor(uv2.y + 0.0005);
	float fr = fract(uv2.y + 0.0005);
	if (kind < 14.5) {                               // a ribbon: down from its knot, or out on the wind
		float s = uv.y; float far = s / max(uv2.x, 0.01);
		float a = on * (1.42 + 0.30 * sin(TIME * 8.0 - s * 26.0 + fr * 40.0) * far);
		v += vec3(on * far * 0.012 * sin(TIME * 11.0 - s * 34.0 + fr * 70.0), s - s * cos(a), s * sin(a));
		n = normalize(vec3(n.x, n.y * cos(a) + n.z * sin(a), n.z * cos(a) - n.y * sin(a)));
	} else if (kind < 15.5) {                        // a lump of the load: up the wall with the drum, over, and down again
		float i = floor(fr * 16.0);
		vec2 q = lump(i);
		vec2 c = on_ring(q);
		float t = fract(TIME * 0.62 + i * 0.3819);
		vec2 low = vec2(0.150, -1.95); vec2 high = vec2(0.158, 0.55 + 0.35 * sin(i * 2.4));
		vec2 go;
		if (t < 0.60) { go = on_ring(mix(low, high, t / 0.60)); }
		else {
			float x = (t - 0.60) / 0.40;
			go = mix(on_ring(high), on_ring(low), x) + vec2(-0.03, 0.055) * 4.0 * x * (1.0 - x);
		}
		float spin = 6.28318 * t * on;
		mat2 r = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin)));
		v.xy = mix(c, go, on) + r * (v.xy - c);
		n.xy = r * n.xy;
	} else {                                         // the drum: a third of a turn looks like none. A fan's five blades: a fifth
		float a = (kind < 16.5 ? fract(TIME * 1.116) * 2.0944 : -fract(TIME * 9.3) * 1.2566) * on;
		mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		v.xy = r * v.xy;
		n.xy = r * n.xy;
	}
}
"""

const SOFT := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec3 lp;
varying vec3 ln;
NOISE
MOVES
void vertex() {
	lp = VERTEX; ln = NORMAL;
	#ifdef MOVING
	if (UV2.y > 13.9) { move(VERTEX, NORMAL, UV, UV2); }
	#endif
}
vec3 bump(vec3 nn, vec3 v, float h) {
	vec3 dx = dFdx(v); vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, nn); vec3 r2 = cross(nn, dx);
	float det = dot(dx, r1);
	return normalize(abs(det) * nn - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
}
// how much of a pattern of frequency f (per metre) can still be seen when a dot is w metres
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
float band(float x, float a, float aa) { return smoothstep(-aa, aa, a - abs(x)); }
void fragment() {
	float kind = floor(UV2.y + 0.0005);
	float sd = fract(UV2.y + 0.0005) * 57.0;
	float al = COLOR.a;
	vec3 col = COLOR.rgb;
	float w = length(fwidth(lp)) * 0.7 + 1e-6;
	vec3 nn = normalize(NORMAL);
	if (dot(nn, VIEW) < -0.25) { nn = -nn; }      // (a sheet has two sides)
	if (kind > 13.5 && kind < 15.5) {             // (a ribbon is plain; a load is a bit of everything)
		float i = mod(floor(fract(UV2.y + 0.0005) * 16.0), 4.0);
		kind = kind < 14.5 ? 0.0 : (i < 0.5 ? 0.0 : (i < 1.5 ? 1.0 : (i < 2.5 ? 6.0 : 3.0)));
	}
	float fres = pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 3.0);
	float big = fb(lp * 9.0 + sd);
	float rough = 0.95;
	float spec = 0.15;
	float h = 0.0;
	if (kind < 3.5 || (kind > 3.5 && kind < 6.5)) {          // cloth of some sort
		float lum = dot(col, vec3(0.3, 0.6, 0.1));
		vec3 other = lum > 0.72 ? col * vec3(0.62, 0.70, 0.86) : vec3(0.95, 0.93, 0.87);
		float per = max(UV2.x, 0.004);
		vec2 q = UV / per;
		vec2 aa = fwidth(q) + 0.02;
		if (kind > 0.5 && kind < 1.5) {
			col = mix(col, other, band(fract(q.y) - 0.5, 0.21, aa.y));
		} else if (kind > 1.5 && kind < 2.5) {
			float a = band(fract(q.x) - 0.5, 0.25, aa.x);
			float b = band(fract(q.y) - 0.5, 0.25, aa.y);
			col = mix(other, col, (a + b) * 0.5);
		} else if (kind > 2.5 && kind < 3.5) {
			vec2 c = q; c.x += 0.5 * mod(floor(c.y), 2.0);
			float d = length(fract(c) - 0.5);
			col = mix(col, other, 1.0 - smoothstep(0.24 - aa.x, 0.24 + aa.x, d));
		}
		if (kind < 3.5) {                                     // a fine weave, a little uneven
			vec2 t = UV * 1500.0;
			float k = seen(240.0, w);
			col *= 0.92 + 0.14 * big + 0.09 * sin(t.x) * sin(t.y) * k;
			col *= 1.0 + 0.10 * (n3(vec3(UV * vec2(60.0, 900.0), sd)) - 0.5) * seen(900.0, w);
			h = 0.00016 * sin(t.x) * sin(t.y) * k;
		} else if (kind < 4.5) {                              // denim: a slanting twill, rubbed pale where it stands out
			float tw = sin((UV.x + UV.y) * 2600.0);
			float k = seen(420.0, w);
			float worn = smoothstep(0.45, 0.85, fb(lp * 14.0 + sd));
			col = mix(col, vec3(0.62, 0.71, 0.82), 0.10 + 0.24 * worn + 0.16 * tw * k);
			col *= 0.88 + 0.2 * n3(vec3(UV * vec2(900.0, 90.0), sd));
			h = 0.0003 * tw * k;
		} else if (kind < 5.5) {                              // knitting: rows of little V's
			vec2 g = UV / vec2(0.0095, 0.0075);
			vec2 f = fract(g);
			float x = abs(f.x - 0.5) * 2.0;
			float v = fract(f.y + x * 0.62);
			float k = seen(130.0, w);
			float loop = sin(v * 3.14159) * (1.0 - 0.75 * smoothstep(0.80, 1.0, x)) * smoothstep(0.02, 0.16, x);
			col *= mix(0.86, 0.60 + 0.52 * loop, k) * (0.94 + 0.12 * big);
			h = 0.0016 * loop * k;
		} else {                                              // toweling: loops
			float t = n3(lp * 520.0 + sd);
			float t2 = n3(lp * 260.0 + sd + 4.0);
			float k = seen(520.0, w);
			col *= 0.86 + 0.10 * big + 0.24 * (mix(0.5, t, k) * 0.6 + mix(0.5, t2, seen(260.0, w)) * 0.4);
			h = 0.0018 * t * k;
		}
		col += (vec3(1.0) - col) * fres * mix(0.10, 0.34, al);      // the down on it catches the light
	} else if (kind < 7.5) {                                  // wood: long arches, dark pores, rubbed brighter at its edges
		vec2 g = UV.yx;
		float bend = n3(vec3(g.x * 0.9, g.y * 4.0, sd)) * 0.9 + n3(vec3(g.x * 3.5, g.y * 18.0, sd + 4.0)) * 0.12;
		float ring = mix(0.5, 0.5 + 0.5 * sin((g.y * 26.0 + bend * 3.4 + sd) * 6.28318), seen(60.0, w));
		float fib = mix(0.5, n3(vec3(g.x * 26.0, g.y * 900.0, sd)), seen(900.0, w));
		float pore = smoothstep(0.66, 0.84, n3(vec3(g.x * 55.0, g.y * 1500.0, sd + 7.0))) * seen(1500.0, w);
		col *= 0.79 + 0.13 * ring + 0.20 * fib + 0.18 * big;
		col = mix(col, col * vec3(0.44, 0.36, 0.32), pore * 0.6);
		vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).xyz);
		col += (smoothstep(-0.2, 0.9, rv.y) - 0.45) * 0.07 * al + fres * 0.06;
		rough = mix(0.66, 0.34, al) + 0.15 * pore;
		spec = 0.4;
	} else if (kind < 8.5) {                                  // straw or bristles, along uv.y
		float s1 = n3(vec3(UV.x * 420.0, UV.y * 6.0, sd));
		float s2 = n3(vec3(UV.x * 1100.0, UV.y * 12.0, sd + 3.0));
		float k = seen(420.0, w);
		float d = mix(0.5, s1, k) * 0.65 + mix(0.5, s2, seen(1100.0, w)) * 0.35;
		float s0 = n3(vec3(UV.x * 130.0, UV.y * 3.0, sd + 9.0));
		col *= (0.36 + 1.10 * d) * (0.66 + 0.60 * s0);
		h = 0.0022 * d * k;
		rough = 0.75;
		spec = 0.25;
	} else if (kind < 9.5) {                                  // wicker: over one, under the next
		vec2 q = UV / max(UV2.x, 0.004);
		float row = floor(q.y);
		float fx = fract(q.x * 0.5 + 0.5 * mod(row, 2.0));
		float over = sin(fx * 6.28318);
		float round_ = sqrt(max(1.0 - pow(abs((fract(q.y) - 0.5) * 2.0), 2.0), 0.0));
		float k = seen(1.0 / max(UV2.x, 0.004), w);
		float strand = 0.5 + 0.5 * n3(vec3(q.x * 2.0, UV.y * 1600.0, sd + row));
		float e = round_ * (0.58 + 0.42 * over);
		col *= mix(0.62, 0.22 + 0.92 * e, k) * (0.82 + 0.22 * strand) * (0.90 + 0.2 * n3(vec3(row, sd, 2.0)));
		h = 0.0035 * e * k;
		rough = 0.62;
		spec = 0.35;
	} else if (kind < 10.5) {                                 // yarn: strands twisted round each other
		float tw = fract(UV.y / max(UV2.x, 0.004) + UV.x / max(UV2.x, 0.004) * 0.9);
		float r = sqrt(max(1.0 - pow(abs(tw * 2.0 - 1.0), 2.0), 0.0));
		float k = seen(1.0 / max(UV2.x, 0.004), w);
		col *= mix(0.80, 0.42 + 0.66 * r, k) * (0.90 + 0.18 * big);
		h = 0.0016 * r * k;
		col += (vec3(1.0) - col) * fres * 0.18;
	} else if (kind < 11.5) {                                 // a plume: a pale quill, barbs that part here and there
		float x = abs(UV.x);
		float sl = UV.y * 60.0 - x * 9.0;
		float barb = n3(vec3(sl * 1.7, sd + sign(UV.x) * 3.0, x * 2.0));
		float edge = 1.0 - 0.55 * n3(vec3(sl * 1.1, sd, 5.0)) - 0.22 * n3(vec3(sl * 5.0, sd, 1.0));
		if (x > edge) { discard; }
		col *= 0.70 + 0.34 * barb + 0.16 * big;
		col = mix(col, vec3(0.95, 0.90, 0.80), (1.0 - smoothstep(0.03, 0.08, x)) * (1.0 - UV.y) * 0.35);
		col += (vec3(1.0) - col) * fres * 0.22;
		rough = 0.8;
	} else if (kind < 12.5 || kind > 16.5) {                  // cardboard (and a fan's blades), printed and varnished
		col *= 0.95 + 0.08 * big + 0.05 * (n3(lp * 700.0 + sd) - 0.5) * seen(700.0, w);
		col += fres * 0.08;
		rough = 0.45;
		spec = 0.4;
	} else {                                                  // metal, and a drum's with its holes
		vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).xyz);
		float blur = 0.5 - 0.35 * al;
		float sky = smoothstep(-0.10 - blur, 0.50 + blur, rv.y);
		float hor = exp(-pow(abs((rv.y - 0.02) / (0.14 + blur * 0.6)), 2.0));
		float lit = 0.34 + 0.74 * sky - 0.24 * hor + 0.35 * al * smoothstep(0.55, 0.85, sin(atan(rv.x, rv.z) * 2.0 + 0.6)) * smoothstep(0.0, 0.4, rv.y);
		col *= lit * (0.94 + 0.10 * big);
		col += fres * 0.20 * al;
		rough = mix(0.55, 0.28, al);
		spec = 0.5;
		if (kind > 15.5 && kind < 16.5) {
			vec2 q = UV * 46.0; q.x += 0.5 * mod(floor(q.y), 2.0);
			float d = length(fract(q) - 0.5);
			col *= mix(0.80, mix(0.12, 1.0, smoothstep(0.17, 0.27, d)), seen(46.0, w));
		}
	}
	NORMAL = h == 0.0 ? nn : bump(nn, VERTEX, h);
	float under = 0.5 + 0.5 * smoothstep(-1.0, 0.25, normalize(ln).y);      // (what looks down gathers shade)
	col *= mix(0.80, 1.0, under);
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = spec;
}
"""

const SUDS := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float on = 0.0;      // 0 dry .. 1 it runs
NOISE
// bubbles: how near the middle of one (0..1), and which
vec2 cells(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	float best = 9.0; float id = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(h3(vec3(i + g, 1.7)), h3(vec3(i + g, 7.3)));
			float d = length(g + 0.15 + 0.7 * o - f);
			if (d < best) { best = d; id = o.x; }
		}
	}
	return vec2(best, id);
}
void fragment() {
	vec2 p = UV;
	float slosh = 0.050 * sin(p.x * 4.0 + TIME * 5.2) + 0.030 * sin(p.x * 9.0 - TIME * 7.1);
	float level = mix(-1.15, -0.30, on) + slosh * on;
	float water = smoothstep(0.012, -0.012, p.y - level);
	vec2 q = p * 5.5 + vec2(sin(TIME * 0.9 + p.y * 3.0) * 0.25, -TIME * 0.22);
	vec2 a = cells(q);
	vec2 b = cells(q * 2.3 + 11.0);
	float head = level + (0.10 + 0.20 * n3(vec3(p.x * 3.0, TIME * 0.5, 2.0))) * on;      // the foam that lies on it
	float foam = smoothstep(0.03, -0.03, p.y - head) * (1.0 - smoothstep(0.10, 0.62, level - p.y) * 0.75) * step(0.002, on);
	float rim = smoothstep(0.30, 0.44, a.x) * 0.55 + smoothstep(0.32, 0.46, b.x) * 0.35;
	float glint = smoothstep(0.13, 0.06, length(vec2(a.x - 0.16, 0.0))) * 0.5;
	float inside = step(length(p), 1.0);
	vec3 col = mix(vec3(0.50, 0.70, 0.86), vec3(0.90, 0.96, 1.0), foam * (0.62 + rim * 0.5));
	col += glint * foam * 0.35;
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ALPHA = clamp(max(water * 0.40, foam * (0.50 + rim * 0.55 + glint * 0.3)), 0.0, 0.93) * inside;
	ROUGHNESS = 0.25;
	SPECULAR = 0.6;
}
"""

const PUFF := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_disabled;
void fragment() {
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 1.0;
	// (COLOR.a under a half: a cloud, dense in its middle; over: a bubble, only its rim and a glint)
	if (COLOR.a < 0.5) {
		ALPHA = COLOR.a * 0.95 * f * f;
		EMISSION = ALBEDO * 0.22;
	} else {
		ALPHA = 0.10 + 0.75 * pow(1.0 - f, 2.5) + 0.6 * smoothstep(0.965, 0.985, dot(NORMAL, normalize(VIEW + vec3(-0.5, 0.6, 0.0))));
	}
}
"""
