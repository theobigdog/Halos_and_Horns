# The surfaces only the Horn Mill has (horn_mill.gd): what turns or glows on it, all in one draw, its steam and smoke, and the heat on a pair of
# horns fresh from under the bell. Its paint, metal and enamel are the Great Press's (halo_works_press_shaders.gd "hp_...").
# UV in meters; UV2.y a number of its own for each thing (0..1); COLOR as seen. No textures, no particles, no instance uniforms.
extends RefCounted

const FS = preload("res://scripts/fine_shaders.gd")
const PS = preload("res://scripts/halo_works_press_shaders.gd")

# What is in "hm_turn": a thing's UV2.y is 10 x its number here + its own 0..1. The first ones move: [a point of its axis, the axis, how
# far it turns (radians) when the gauges say 1, or the brows are all the way down].
const EYE_L := 1           # (the needles in its eyes, and on the gauge behind)
const EYE_R := 2
const GAUGE := 3
const BROW_L := 4
const BROW_R := 5
const FIRE := 6            # these stand still and glow: the grin and the fire door
const IRIS := 7            # the faces of its eyes
const THROAT := 8          # down its chimneys
const INSIDE := 9          # up in the bell
const LAMP := 10

const TURN := """
uniform float press = 0.0;    // 0 to 1: what the gauges say
uniform float brow = 0.0;     // 0 to 1: how angry
uniform float heat = 0.0;     // 0 to 1: how hard the fire burns
uniform float lamp = 0.0;
const vec3 AT[] = { ATS };
const vec3 AXIS[] = { AXES };
const float FAR[] = { FARS };
varying flat int part;
vec3 spin(vec3 v, vec3 a, float r) { float c = cos(r); return v * c + cross(a, v) * sin(r) + a * dot(a, v) * (1.0 - c); }
void vertex() {
	lp = VERTEX;
	part = int(floor(UV2.y * 0.1 + 0.001));
	if (part >= 1 && part <= AT.length()) {
		vec3 a = AXIS[part - 1];
		float r = FAR[part - 1] * (part < 4 ? press : brow);
		VERTEX = AT[part - 1] + spin(VERTEX - AT[part - 1], a, r);
		NORMAL = spin(NORMAL, a, r);
	}
}
"""

const GLOWS := """
	float lick = fb(vec3(UV.x * 5.0, UV.y * 2.2 - TIME * 0.9, sd + TIME * 0.13));
	bright(col, al, UV, rv, fres, sd, rough, spec, metal);
	if (part >= 6) {
		float face = clamp(dot(nn, VIEW), 0.0, 1.0);
		col = COLOR.rgb * 0.35;
		rough = 0.45;
		metal = 0.0;
		if (part == 6) {          // fire behind the teeth: UV.y 0 at its foot, 1 at its top
			float f = clamp(lick * 1.3 + 0.08 - UV.y * mix(0.5, 0.15, heat) + 0.3 * heat, 0.0, 1.0);
			vec3 c = mix(vec3(0.6, 0.1, 0.02), vec3(1.0, 0.36, 0.05), smoothstep(0.05, 0.36, f));
			c = mix(c, vec3(1.15, 0.72, 0.22), smoothstep(0.42, 0.85, f));
			glow = c * (0.95 + 0.5 * heat);
			col = vec3(0.05);
		} else if (part == 7) {   // an enameled dial with a lamp behind it, darker toward its rim
			float r = clamp(length(UV), 0.0, 1.0);
			glow = mix(vec3(1.0, 0.63, 0.16), vec3(0.95, 0.27, 0.05), smoothstep(0.35, 1.0, r)) * (0.62 + 0.42 * heat);
			rough = 0.25;
		} else if (part == 8) {
			glow = vec3(1.0, 0.34, 0.05) * (0.3 + 0.35 * lick + 0.75 * heat);
		} else if (part == 9) {
			glow = vec3(1.0, 0.4, 0.09) * (0.34 + 0.12 * lick + 0.7 * heat);
		} else {
			float lens = 0.55 + 0.45 * face;
			col = COLOR.rgb * (0.55 + 0.35 * room(rv, 0.1));
			glow = vec3(1.0, 0.42, 0.1) * lens * (0.08 + 1.1 * lamp);
			rough = 0.2;
		}
	}
"""

# Puffs that wait folded up at their mouth and are blown out one after another, slowing, swelling, thinning away: the Great Press's
# steam, with a second kind. UV2.y under 1: steam from the bell's rim, once it lifts; 1 and over: smoke out of the chimneys, from the
# strike on. COLOR: which way it blows, its alpha how far. `since`: seconds since the strike (under 0: none).
const STEAM := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_disabled;
uniform float since = -1.0;
varying float age;
varying flat float own;
varying flat float smoke;
varying vec2 at;
NOISE
void vertex() {
	own = fract(UV2.y);
	smoke = step(1.0, UV2.y);
	float born = mix(LIFTS + own * 0.7, own * 1.5, smoke);
	float life = mix(1.0, 1.7, smoke) + 0.8 * fract(own * 7.31);
	age = (since - born) / life;
	at = UV;
	vec3 mid = VERTEX - vec3(UV * 0.01, 0.0);
	if (age <= 0.0 || age >= 1.0) {
		VERTEX = mid;
	} else {
		vec3 way = COLOR.rgb * 2.0 - 1.0;
		vec3 off = vec3(fract(own * 13.7), fract(own * 29.3), fract(own * 47.9)) - 0.5;
		float out_ = 1.0 - pow(max(1.0 - age, 0.0), 2.6);
		mid += (way + off * mix(0.42, 0.3, smoke)) * out_ * COLOR.a * 2.0 + vec3(0.0, mix(0.55, 0.9, smoke) * age * age, 0.0);
		float big = mix(0.06, mix(0.34, 0.5, smoke) + 0.24 * fract(own * 5.7), pow(max(age, 0.0), 0.6));
		float turn = own * 40.0 + age * (fract(own * 3.3) - 0.5) * 2.4;
		vec2 c = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * UV * big;
		mat3 back = transpose(mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)));
		VERTEX = mid + back * (INV_VIEW_MATRIX[0].xyz * c.x + INV_VIEW_MATRIX[1].xyz * c.y);
	}
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	float r = length(at);
	float curl = fb(vec3(at * 1.7 + own * 31.0, age * 1.6 + own * 9.0));
	float body = smoothstep(1.0, 0.25, r + (curl - 0.5) * 1.1) * smoothstep(1.0, 0.7, r);     // (gone before the edge of its square)
	float ember = smoke * smoothstep(0.16, 0.0, age);
	ALBEDO = mix(vec3(0.9, 0.91, 0.93), vec3(0.062, 0.055, 0.06), smoke) * (0.8 + 0.2 * curl);
	EMISSION = mix(vec3(0.1, 0.1, 0.105), vec3(0.9, 0.2, 0.02) * ember * (0.4 + curl), smoke);
	ALPHA = body * mix(0.75, 0.94, smoke) * smoothstep(0.0, 0.06, age) * pow(max(1.0 - age, 0.0), mix(1.7, 0.9, smoke)) * step(0.0001, age) * step(age, 0.9999);
	ROUGHNESS = 1.0;
}
"""

# A film over a pair of horns, white-hot (1) to cold (0): the thin and the outer parts lose their glow first, in patches. Horns that move do it
# in their own shader's vertex(), so theirs is that same shader up to there (film()), with this instead of its surface.
const HEAT_FUNCS := """
uniform float hm_hot = 0.0;
varying vec3 hm_at;
float hm_hash(ivec3 p) {
	uint h = uint(p.x) * 374761393u + uint(p.y) * 668265263u + uint(p.z) * 2147483647u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
float hm_noise(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 k = vec4(0.0);
	for (int z = 0; z < 2; z++) {
		vec2 row = vec2(mix(hm_hash(i + ivec3(0, 0, z)), hm_hash(i + ivec3(1, 0, z)), f.x), mix(hm_hash(i + ivec3(0, 1, z)), hm_hash(i + ivec3(1, 1, z)), f.x));
		k[z] = mix(row.x, row.y, f.y);
	}
	return mix(k[0], k[1], f.z);
}
"""

const HEAT_VERTEX := """
	hm_at = VERTEX * length(MODEL_MATRIX[0].xyz);
"""

const HEAT_OUT := """
	vec3 hm_eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX;      // (toward the eye: a wing is as thin as paper)
	VERTEX += normalize(hm_eye) * 0.003 / max(length(MODEL_MATRIX[0].xyz), 0.0001);
"""

const HEAT_FRAGMENT := """
void fragment() {
	float patch_ = hm_noise(hm_at * 17.0) * 0.65 + hm_noise(hm_at * 46.0) * 0.35;
	float h = clamp(hm_hot * 1.3 - 0.3 * patch_ * (1.0 - hm_hot * 0.5), 0.0, 1.0);
	vec3 c = mix(vec3(0.42, 0.02, 0.0), vec3(1.0, 0.25, 0.02), smoothstep(0.05, 0.4, h));
	c = mix(c, vec3(1.0, 0.68, 0.22), smoothstep(0.4, 0.72, h));
	c = mix(c, vec3(1.0, 0.95, 0.82), smoothstep(0.72, 1.0, h));
	float face = clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * (0.8 + 1.1 * h) * (0.6 + 0.4 * face);
	ALPHA = smoothstep(0.02, 0.42, h) * 0.97;
}
"""


# The film for horns whose own shader is `code` ("": for any that stand still).
static func film(code := "") -> String:
	var head := "shader_type spatial;\nrender_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;\n"     # (as the horns are drawn)
	if code == "":
		return head + HEAT_FUNCS + "void vertex() {" + HEAT_VERTEX + HEAT_OUT + "}\n" + HEAT_FRAGMENT
	var own := code.substr(code.find(";", code.find("render_mode")) + 1)      # (after its render modes; up to its surface)
	own = own.substr(0, own.find("void fragment()"))
	var from := own.find("{", own.find("void vertex()"))
	var to := from + 1
	var deep := 1
	while deep > 0:
		deep += 1 if own[to] == "{" else (-1 if own[to] == "}" else 0)
		to += 1
	return head + HEAT_FUNCS + own.substr(0, from + 1) + HEAT_VERTEX + own.substr(from + 1, to - from - 2) + HEAT_OUT + own.substr(to - 1) + HEAT_FRAGMENT


static var _mats := {}


static func owns(b: String) -> bool:
	return b in ["hm_turn", "hm_steam", "hm_heat"]


static func material(b: String) -> Material:
	if not _mats.has(b):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of(_code(b).replace("NOISE", FS.NOISE))
		if b == "hm_steam":
			m.render_priority = 2
		_mats[b] = m
	return _mats[b]


static func _code(b: String) -> String:
	match b:
		"hm_steam":
			var works: GDScript = load("res://scripts/horn_mill_works.gd")
			return STEAM.replace("LIFTS", "%.3f" % (float(works.RISE[0]) - float(works.FALL[1])))
		"hm_heat":
			return film()
	var mill: GDScript = load("res://scripts/horn_mill.gd")
	var at := []
	var axis := []
	var far := []
	for e: Array in mill.pivots():
		at.append(e[0])
		axis.append(e[1])
		far.append(e[2])
	var v := func(p: Vector3) -> String: return "vec3(%.5f, %.5f, %.5f)" % [p.x, p.y, p.z]
	var turn := TURN.replace("ATS", ", ".join(at.map(v))).replace("AXES", ", ".join(axis.map(v))) \
			.replace("FARS", ", ".join(far.map(func(f: float) -> String: return "%.6f" % f)))
	return PS.HEAD + turn + PS.START + GLOWS + PS.TAIL


# (fx_warmup.gd: one of each)
static func materials() -> Array:
	return ["hm_turn", "hm_steam", "hm_heat"].map(material)
