# What the beach bar is painted with (beach_bar.gd): the hotel's shader for everything solid (resort_hotel_shaders.gd) with a few more modes and
# the warm shade under the bar's own roof, and one see-through material for the glasses. Two surfaces for a whole bar.
extends RefCounted

const SH = preload("res://scripts/resort_hotel_shaders.gd")

# UV2.x, on from the hotel's 0 to 20
const PLANKS := 21      # boards 0.16 m wide lying along UV.x
const PAN := 22         # the channels between the roof tiles
const VARNISH := 23     # the bar's top: UV.x along the grain
const BOTTLE := 24      # UV.x round it, UV.y 0 foot, 1 shoulder, 2 lip; UV2.y its label (0 none)
const SLATE := 25
const CHALK := 26
const BULB := 27        # a colored bulb or a lamp's globe, brighter after dark

# The roof over it, as the shade below knows it: half the eaves' length and depth, the boards' height at the eaves, their slope.
const EX := 4.6
const EZ := 3.6
const YE := 2.51
const SLOPE := 0.72
# where the four lamps hang (x, z, both signs of x) and how high
const LAMPS := [Vector2(1.0, 1.35), Vector2(1.0, -1.62)]
const LAMP_Y := 2.42

static var _mats := {}


static func solid(key: String, tiles: Array, fan: Vector3, hot := 0.0) -> ShaderMaterial:
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = SH._shader("beach_bar", SH.SOLID_MODES + MODES + SH.SOLID_PAINT + (SHADE % [EX, EZ, YE, SLOPE, EX, EZ, LAMPS[0].x, LAMPS[0].x, LAMP_Y, LAMPS[0].y, LAMPS[1].y]) + SH.SOLID_END)
		for i in 5:
			var c: Color = tiles[i]
			m.set_shader_parameter("t%d" % i, Vector3(pow(c.r, 2.2), pow(c.g, 2.2), pow(c.b, 2.2)))
		m.set_shader_parameter("fan", fan)
		m.set_shader_parameter("hot", hot)
		_mats[key] = m
	return _mats[key]


static func glass() -> ShaderMaterial:
	if not _mats.has("glass"):
		var m := ShaderMaterial.new()
		m.shader = SH._shader("bar_glass", GLASS)
		_mats["glass"] = m
	return _mats["glass"]


const MODES := """
	} else if (mode == 21) {
		float v = UV.y / 0.16;
		float aa = clamp(fwidth(v), 0.004, 0.6);
		float b = floor(v);
		float f = abs(fract(v) - 0.5);
		float det = 1.0 - smoothstep(0.012, 0.05, length(fwidth(UV)));
		float r = h2(vec2(b + 9.0, floor(UV.x / 2.3 + h2(vec2(b, 4.0)) * 5.0)));
		float g = n3(vec3(UV.x * 0.9 + r * 31.0, UV.y * 30.0, 0.5));
		base *= (0.8 + 0.3 * r) * mix(1.0, 0.8 + 0.3 * g, det);
		base *= mix(1.0, 0.42, smoothstep(0.47 - aa, 0.485, f) * (1.0 - smoothstep(0.15, 0.7, aa)));
		base *= 0.93 + 0.1 * n;
		rough = 0.66;
	} else if (mode == 22) {
		float f = fract(UV.y / 0.42);
		float aa = clamp(fwidth(UV.y / 0.42), 0.01, 0.6);
		base *= 0.5 + 0.2 * h2(floor(vec2(UV.x / 0.23, UV.y / 0.42)) + 30.0);
		base *= mix(1.0, 0.6, (1.0 - smoothstep(0.0, 0.1 + aa, f)) * (1.0 - smoothstep(0.2, 0.6, aa)));
		rough = 0.85;
	} else if (mode == 23) {         // oiled and polished by a few thousand elbows
		float det = 1.0 - smoothstep(0.008, 0.035, length(fwidth(UV)));
		float v = UV.y / 0.13;
		float b = floor(v);
		float r = h2(vec2(b + 3.0, 8.0));
		float g = n3(vec3(UV.x * 1.1 + r * 17.0, UV.y * 38.0, 2.5));
		float rg = abs(fract(UV.y * 11.0 + n3(vec3(UV.x * 0.7 + r * 5.0, UV.y * 3.0, 3.0)) * 2.2) - 0.5) * 2.0;
		base *= (0.84 + 0.24 * r) * mix(1.0, 0.66 + 0.34 * g + 0.2 * rg, det);
		base *= mix(1.0, 0.55, smoothstep(0.47, 0.488, abs(fract(v) - 0.5)) * det);
		float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
		emit = vec3(0.42, 0.27, 0.13) * fr * 0.4 * (1.0 - 0.85 * night);
		rough = 0.36;
		spec = 0.22;
	} else if (mode == 24) {         // glass with something in it; the label is drawn on
		float an = (UV.x - 0.25) * 6.2831853;
		float fc = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		vec3 rf = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float fill = 1.0 - smoothstep(0.86, 0.9, UV.y);
		float core = pow(fc, 1.5);
		vec3 body = base * mix(1.35, mix(0.55, 0.95, fill), core);
		emit = body * mix(0.62, 0.32, core) + vec3(0.5, 0.55, 0.55) * pow(1.0 - fc, 4.0) * 0.5;
		emit += vec3(0.75) * smoothstep(0.93, 0.985, dot(normalize(vec3(rf.x, rf.y * 0.18, rf.z)), normalize(vec3(-0.45, 0.0, 0.9)))) * 0.6;
		emit *= 1.0 - 0.8 * night;
		base *= 0.25;
		rough = 0.12;
		spec = 0.6;
		int kind = int(tag + 0.5);
		if (kind > 0) {
			vec2 p = vec2(an / 1.35, (UV.y - 0.44) / (kind == 4 ? 0.2 : 0.27));
			float w = clamp(length(fwidth(p)), 0.01, 1.0);
			float on = 1.0 - smoothstep(1.0 - w, 1.0, max(abs(p.x), abs(p.y)));
			vec3 lab = vec3(0.86, 0.76, 0.56);
			vec3 mark = kind == 2 ? vec3(0.55, 0.05, 0.02) : kind == 3 ? vec3(0.02, 0.28, 0.3) : vec3(0.1, 0.05, 0.03);
			if (kind == 3) { lab = vec3(0.9, 0.88, 0.8); }
			if (kind == 4) { lab = vec3(0.03, 0.02, 0.02); mark = vec3(0.8, 0.42, 0.06); }
			float d = length(p * vec2(1.0, 0.8) - vec2(0.0, 0.12));
			float e = kind == 3 ? abs(length(p * vec2(0.9, 1.6) - vec2(0.0, 0.3)) - 0.42) - 0.1        // a halo
					: kind == 2 ? max(abs(length(p * vec2(1.0, 0.8) - vec2(0.0, 0.42)) - 0.42) - 0.12, p.y - 0.5)   // horns
					: kind == 4 ? abs(p.y) - 0.35 : d - 0.36;
			lab = mix(lab, mark, 1.0 - smoothstep(-w, w, e));
			lab = mix(lab, mark, (1.0 - smoothstep(0.03, 0.03 + w, abs(abs(p.y) - 0.84))) * 0.8);
			base = mix(base, lab, on);
			emit *= 1.0 - on;
			rough = mix(rough, 0.75, on);
		}
	} else if (mode == 25) {
		float w = n3(vec3(lp.x * 2.2 + lp.y, lp.y * 5.0, 1.0)) * 0.6 + n3(vec3(lp.x * 7.0, lp.y * 17.0 + lp.x * 5.0, 6.0)) * 0.4;
		base = mix(base, vec3(0.36, 0.37, 0.34), 0.05 + 0.2 * smoothstep(0.4, 0.85, w));
		rough = 0.95;
		spec = 0.2;
	} else if (mode == 26) {
		float g = n3(vec3(lp.xy * 190.0, 1.0)) * 0.6 + n3(vec3(lp.xy * 60.0, 5.0)) * 0.4;
		base *= mix(0.86, 0.62 + 0.55 * g, 1.0 - smoothstep(0.002, 0.008, px));
		emit = base * 0.14 * (1.0 - 0.6 * night);
		rough = 1.0;
		spec = 0.1;
	} else if (mode == 27) {
		float fc = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		emit = base * mix(0.3, 0.62 + 0.18 * fc, max(night, 0.3));
		base *= 0.55;
		rough = 0.25;
"""

# Under the roof: less blue sky, warm light thrown back by the sunny ground; after dark that of the lamps (they are no real lights, only drawn
# here and on nothing else).
const SHADE := """	{
		vec2 q = abs(lp.xz);
		float in_r = smoothstep(-0.9, 1.4, min(%.3f - q.x, %.3f - q.y) - 0.25) * step(lp.y, %.3f + %.3f * min(%.3f - q.x, %.3f - q.y) + 0.02);
		vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		AO = 1.0 - 0.35 * in_r;
		emit += base * vec3(0.4, 0.25, 0.1) * in_r * (0.85 - 0.3 * wn.y) * (1.0 - 0.95 * night);
		if (night * in_r > 0.01) {
			float l = 0.0;
			for (int i = 0; i < 4; i++) {
				vec3 d = vec3(i < 2 ? %.3f : -%.3f, %.3f, (i == 0 || i == 2) ? %.3f : %.3f) - lp;
				float dd = dot(d, d) + 0.25;
				l += (0.25 + 0.75 * max(dot(wn, d) / sqrt(dd), 0.0)) / dd;
			}
			emit += base * mix(vec3(0.95, 0.56, 0.22), vec3(0.95, 0.27, 0.06), hot) * min(l, 1.6) * night * in_r * 0.6;
		}
	}
"""

# Bar glasses: next to nothing seen straight on, the sky along their edges.
const GLASS := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley;
uniform float night = 0.0;
void fragment() {
	vec3 tint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	float fc = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 rf = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float edge = pow(1.0 - fc, 2.0);
	float glint = smoothstep(0.9, 0.98, dot(normalize(vec3(rf.x, rf.y * 0.2, rf.z)), normalize(vec3(-0.5, 0.0, 0.86))));
	ALBEDO = tint * 0.35;
	EMISSION = (tint * mix(0.25, 0.75, edge) + vec3(0.7) * glint) * (1.0 - 0.75 * night);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	ALPHA = clamp(0.1 + 0.6 * edge + 0.5 * glint, 0.0, 0.85);
}
"""
