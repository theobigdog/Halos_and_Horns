# The surfaces of museum_things.gd that no kit has: rolled paint on a plinth, honed marble, felt, the rope of a queue, print on a card,
# and a display case's glass. One small shader each, with nothing of the others in it: a built-in graphics chip draws a whole room of them.
# UV in meters unless it says otherwise; UV2.y a number of its own for each thing (0..1); COLOR as seen, its alpha as each one says.
# No textures, no particles, no instance uniforms.
extends RefCounted

const FS = preload("res://scripts/fine_shaders.gd")

const HEAD := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
NOISE
void vertex() { lp = VERTEX; }
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
// a bright room for a polished thing to show: light above, a dark horizon, a window
float room(vec3 rv, float blur) {
	float up = smoothstep(-0.15 - blur, 0.55 + blur, rv.y);
	float hor = exp(-pow(abs((rv.y - 0.02) / (0.16 + blur)), 2.0));
	float az = atan(rv.x, rv.z);
	float win = exp(-pow(abs((az + 0.75) / (0.16 + blur * 0.8)), 2.0)) * smoothstep(-0.1, 0.25, rv.y);
	return mix(0.42, 1.0, up) - 0.34 * hor + 0.55 * win;
}
void fragment() {
	float u = UV.x;
	float v = UV.y;
	float sd = UV2.y * 9.0;
	vec3 nn = normalize(NORMAL);
	float w = max(length(dFdx(lp)), length(dFdy(lp))) + 1e-6;
	vec3 col = COLOR.rgb;
	float al = COLOR.a;
	float facing = clamp(dot(nn, VIEW), 0.0, 1.0);
	float rough = 0.6;
	float spec = 0.35;
	float metal = 0.0;
"""

const TAIL := """
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
}
"""

const BODY := {
	# paint put on with a roller (alpha: 1 matt, 0 satin). UV2.y over 1: it stands on a floor, and shoes and mops have been at its foot
	"mt_paint": """
	float cloud = fb(lp * 2.1 + sd);
	float nap = n3(vec3(UV * 260.0, sd)) * seen(260.0, w);
	col *= 0.965 + 0.05 * cloud + 0.012 * nap;
	if (UV2.y >= 1.0) {
		float low = 1.0 - smoothstep(0.02, 0.2, lp.y);
		float rub = smoothstep(0.6, 0.82, n3(vec3((lp.x + lp.z) * 8.0, lp.y * 62.0, sd)));
		col *= 1.0 - low * (0.05 + 0.2 * rub);
	}
	col *= mix(room(normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).xyz), 0.5), 1.0, 0.86 + 0.14 * al);
	rough = mix(0.42, 0.7, al) + 0.06 * nap;
""",
	# honed marble (alpha 0: an edge, worn smooth and paler)
	"mt_marble": """
	vec3 p = lp * 2.4 + sd * 1.7;
	vec3 q = p + 0.6 * vec3(n3(p * 1.3), n3(p * 1.3 + 17.0), n3(p * 1.3 + 31.0));
	float thick = n3(p * 1.1 + 60.0);
	float vein = exp(-abs(n3(q * 1.3) - 0.5) * mix(64.0, 17.0, thick)) * (0.35 + 0.65 * thick);
	float hair = exp(-abs(n3(q * 3.1 + 40.0) - 0.5) * 36.0) * smoothstep(0.35, 0.7, thick);
	float dark = step(dot(col, vec3(0.33)), 0.4);   // (a dark stone's veins are pale)
	vec3 v1 = mix(col * vec3(0.55, 0.57, 0.62), vec3(0.72, 0.7, 0.64), dark);
	col *= 0.95 + 0.1 * n3(p * 1.6 + 5.0);
	col = mix(col, v1, vein * mix(0.7, 0.5, dark));
	col = mix(col, mix(col * vec3(0.84, 0.75, 0.6), vec3(0.62, 0.55, 0.42), dark), hair * mix(0.5, 0.3, dark));
	col = mix(col, col * 1.07 + 0.03, (1.0 - al) * 0.5);
	vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).xyz);
	col *= mix(1.0, room(rv, 0.4), 0.14 + 0.25 * pow(max(1.0 - facing, 0.0), 3.0));
	rough = 0.42;
	spec = 0.5;
""",
	# felt, pressed wool: no weave, short hairs every way, paler where it turns away from you
	"mt_felt": """
	float hair = n3(vec3(u * 700.0 + 9.0 * n3(vec3(UV * 60.0, sd)), v * 180.0, sd)) * seen(400.0, w) + 0.5 * (1.0 - seen(400.0, w));
	float lay = fb(vec3(UV * 6.0, sd));
	col *= 0.8 + 0.22 * lay + 0.18 * hair;
	col = mix(col, min(col * 1.5 + 0.03, vec3(1.0)), 0.7 * pow(max(1.0 - facing, 0.0), 2.2));
	rough = 0.96;
	spec = 0.1;
""",
	# a queue's rope (u once round, v meters along). alpha 1: velvet over a twisted core. 0: laid cord, a cream strand by a colored one
	"mt_rope": """
	float t = al > 0.5 ? u * 3.0 + v / 0.15 : u * 2.0 + v / 0.13;
	float ply = sqrt(max(sin(fract(t) * 3.14159), 0.0));
	float near = seen(al > 0.5 ? 20.0 : 26.0, w);
	float edge = pow(max(1.0 - facing, 0.0), 1.7);
	if (al > 0.5) {
		float pile = n3(vec3(u * 90.0, v * 520.0, sd)) * seen(520.0, w) + 0.5 * (1.0 - seen(520.0, w));
		col *= mix(0.8, 0.42 + 0.52 * ply, near) * (0.84 + 0.3 * pile);
		col = mix(col, min(COLOR.rgb * 1.6 + 0.05, vec3(1.0)), 0.6 * edge);
	} else {
		float two = mod(floor(t), 2.0);
		float aa = clamp(fwidth(t) * 0.8, 0.0, 1.0);
		col = mix(col, vec3(0.94, 0.88, 0.74), mix(two, 0.5, smoothstep(0.35, 1.0, aa)));
		float fib = n3(vec3(fract(t) * 9.0, v * 240.0, sd)) * seen(240.0, w);
		col *= mix(0.88, 0.5 + 0.5 * ply, near) + 0.1 * fib;
	}
	rough = 0.92;
	spec = 0.12;
""",
	# satin brass with a flat face: the kits' own polish goes dark where a flat face looks straight at you, and letters are read there
	"mt_brass": """
	float br = n3(vec3(u * 14.0, v * 700.0, sd)) * seen(700.0, w) + 0.5 * (1.0 - seen(700.0, w));
	vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).xyz);
	col *= (0.9 + 0.12 * br) * mix(1.0, room(rv, 0.6), 0.3);
	col = mix(col, vec3(1.0, 0.94, 0.78), 0.4 * pow(max(1.0 - facing, 0.0), 3.0));
	metal = 0.2;
	rough = 0.4;
	spec = 0.6;
""",
	# a small card and what is printed on it, all in one draw (alpha 1: paper and ink; 0: its metal trim)
	"mt_ink": """
	col *= 0.985 + 0.03 * n3(lp * 60.0 + sd) * seen(60.0, w);
	if (al < 0.5) {
		col *= mix(1.0, room(normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).xyz), 0.25), 0.6);
		metal = 0.25;
		rough = 0.35;
		spec = 0.6;
	}
""",
}

# A pane, seen from both sides: a breath of green, two slanted streaks of a room that isn't there (they slide as you walk by), and a bright
# line where the glass was cut. UV meters from its middle, UV2 half its size. No noise, no reading of the screen, no shadow, no depth.
const GLASS := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert, specular_schlick_ggx;
void fragment() {
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.0);
	float s = UV.x + UV.y * 0.62 + (eye.x + eye.z) * 0.13 + eye.y * 0.1 + COLOR.a * 3.7;
	float f = fract(s / 1.55) * 1.55;
	float soft = 0.02 + fwidth(s);
	float wide = smoothstep(0.2, 0.2 + soft, f) - smoothstep(0.5, 0.5 + soft, f);
	float slim = smoothstep(0.57, 0.57 + soft, f) - smoothstep(0.63, 0.63 + soft, f);
	float up = clamp(0.5 + UV.y / (2.0 * UV2.y), 0.0, 1.0);
	float streak = (wide * 0.75 + slim) * mix(0.35, 1.0, up);
	vec2 d = UV2 - abs(UV);
	float cut = 1.0 - smoothstep(0.003, 0.008 + fwidth(UV.x + UV.y), min(d.x, d.y));
	float lit = clamp(streak + cut, 0.0, 1.0);
	ALBEDO = pow(max(mix(COLOR.rgb, vec3(0.93, 0.98, 0.97), lit), vec3(0.0)), vec3(2.2));
	EMISSION = vec3(0.5, 0.62, 0.66) * (0.05 * streak + 0.12 * cut + 0.08 * fres);
	ALPHA = clamp(0.055 + 0.1 * streak + 0.34 * cut + 0.3 * fres, 0.0, 0.6);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}
"""

static var _mats := {}


static func owns(b: String) -> bool:
	return b == "mt_glass" or BODY.has(b)


static func material(b: String) -> Material:
	if not _mats.has(b):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of(GLASS if b == "mt_glass" else (HEAD + str(BODY[b]) + TAIL).replace("NOISE", FS.NOISE))
		if b == "mt_glass":
			m.render_priority = 2   # (after what stands in the case, glass bottles too)
		_mats[b] = m
	return _mats[b]


# (fx_warmup.gd: one of each)
static func materials() -> Array:
	return (BODY.keys() + ["mt_glass"]).map(material)
