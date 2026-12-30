# The two shaders behind the neon (neon_signs.gd): GLASS, the lit tubes and bulbs (unshaded, a near-white core in a colored edge, kept a
# pixel wide far off so thin tubes do not shimmer), and METAL, the sheet metal, steel, paint and blacked-out glass they stand on, with the
# tubes' light painted softly on it. Both know up to 12 tube groups (color, and how each moves), so a tube and its light on the board always
# go on and off together. All movement comes from TIME; where a sign stands sets it apart from the next.
#   GLASS: UV x the group, y a phase (bulbs that chase); UV2 x the tube's radius, y 0 tube / 1 bulb
#   METAL: COLOR as seen, alpha the wear (1 at an edge); UV the drawing's own metres; UV2 x how much of the tubes' light it takes,
#          y 0 painted sheet, 1 bare steel, 2 blacked-out glass, 3 clean (porcelain, glass posts), 4 painted lettering
extends RefCounted

const SHARED := """
uniform vec3 gcol[12];
uniform vec4 ganim[12];   // x: 0 steady, 1 steps (y seconds a round, z where it starts, w how much of it is on), 2 flicker (y seconds between), 3 breathing, 4 chasing bulbs

uint hu(uint x) { x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u; return x; }
float h1(int a, int b) { return float(hu(uint(a) * 1664525u ^ hu(uint(b) + 77u)) & 0xffffu) / 65535.0; }

float place_seed(mat4 m) { return fract(dot(m[3].xyz, vec3(0.137, 0.071, 0.233))); }

float level(int g, float ph, float seed) {
	vec4 a = ganim[g];
	float t = TIME + seed * 53.0;
	if (a.x < 0.5) { return 1.0; }
	if (a.x < 1.5) {
		float c = fract(t / a.y + a.z) * a.y;   // (seconds into the round: gas strikes at once and dies a little slower)
		return smoothstep(0.0, 0.05, c) * (1.0 - smoothstep(a.w * a.y, a.w * a.y + 0.14, c));
	}
	if (a.x < 2.5) {
		float n = floor(t / a.y);
		float c = t - n * a.y - h1(int(n), 3) * a.y * 0.6;
		float buzz = 0.965 + 0.035 * sin(t * 50.0);
		if (c > 0.0 && c < 0.75) { return h1(int(floor(t * 17.0)), 5) > 0.42 ? buzz : 0.22; }
		return buzz;
	}
	if (a.x < 3.5) { return 0.86 + 0.14 * sin(t * TAU / a.y + a.z * TAU); }
	float c = fract(ph - t / a.y);
	return 0.34 + 0.66 * smoothstep(0.45, 0.85, 0.5 + 0.5 * cos(c * TAU));
}
"""

const GLASS := """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
SHARED
varying flat vec3 v_c;
varying flat float v_l;
varying flat float v_bulb;
varying float v_far;
varying float v_dim;

void vertex() {
	int g = int(UV.x + 0.5);
	v_c = pow(gcol[g], vec3(2.2));
	v_l = level(g, UV.y, place_seed(MODEL_MATRIX));
	v_bulb = UV2.y;
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float px = d * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float more = clamp(px * 0.8 - UV2.x, 0.0, UV2.x * 2.2);
	VERTEX += NORMAL * more;
	v_dim = mix(1.0, UV2.x / (UV2.x + more), 0.45);
	v_far = smoothstep(5.0, 26.0, d);
}

void fragment() {
	float f = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float core = smoothstep(0.5, 0.98, f) * mix(1.0, 0.4, v_far);
	vec3 on = v_c * (1.25 + 1.15 * f) + mix(v_c, vec3(1.0), 0.72) * core * 2.4;
	on = mix(on, v_c * 2.0 + mix(v_c, vec3(1.0), 0.4) * (0.4 + 1.7 * f * f), v_bulb);
	vec3 off = v_c * 0.07 * (0.35 + 0.65 * f) + vec3(0.03) + vec3(0.10) * pow(1.0 - f, 3.0);
	ALBEDO = mix(off, on * v_dim, v_l);
}
"""

const METAL := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
SHARED
uniform sampler2D glow_pic : filter_linear, repeat_disable, hint_default_black;   // 12 groups: 3 pictures one over the other, 4 channels each
uniform vec4 glow_rect = vec4(0.0, 0.0, 1.0, 1.0);   // where the picture lies in the drawing's metres: left, foot, width, height
uniform float glow_rows = 64.0;
varying flat vec4 l0;
varying flat vec4 l1;
varying flat vec4 l2;
varying vec3 v_p;
varying vec3 v_n;
varying flat float v_kind;

void vertex() {
	float s = place_seed(MODEL_MATRIX);
	l0 = vec4(level(0, 0.0, s), level(1, 0.0, s), level(2, 0.0, s), level(3, 0.0, s));
	l1 = vec4(level(4, 0.0, s), level(5, 0.0, s), level(6, 0.0, s), level(7, 0.0, s));
	l2 = vec4(level(8, 0.0, s), level(9, 0.0, s), level(10, 0.0, s), level(11, 0.0, s));
	for (int i = 0; i < 4; i++) {   // (chasing bulbs: their light on the board stays even)
		if (ganim[i].x > 3.5) { l0[i] = 0.62; }
		if (ganim[i + 4].x > 3.5) { l1[i] = 0.62; }
		if (ganim[i + 8].x > 3.5) { l2[i] = 0.62; }
	}
	v_p = VERTEX;
	v_n = NORMAL;
	v_kind = UV2.y;
}

float cell(ivec2 c) { return float(hu(uint(c.x + 5000) * 1597334677u ^ uint(c.y + 5000) * 3812015801u) & 0xffffu) / 65535.0; }
float vn(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell(i), cell(i + ivec2(1, 0)), f.x), mix(cell(i + ivec2(0, 1)), cell(i + ivec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.5 + vn(p * 2.03 + 7.1) * 0.3 + vn(p * 4.1 + 3.7) * 0.2; }

vec3 tubes_light(vec2 at) {
	vec2 q = (at - glow_rect.xy) / glow_rect.zw;
	float in_it = step(0.0, q.x) * step(q.x, 1.0) * step(0.0, q.y) * step(q.y, 1.0);
	float y = clamp(q.y, 0.6 / glow_rows, 1.0 - 0.6 / glow_rows);
	vec4 a = texture(glow_pic, vec2(q.x, y / 3.0)) * l0;
	vec4 b = texture(glow_pic, vec2(q.x, (y + 1.0) / 3.0)) * l1;
	vec4 c = texture(glow_pic, vec2(q.x, (y + 2.0) / 3.0)) * l2;
	vec3 o = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		o += pow(gcol[i], vec3(2.2)) * a[i] + pow(gcol[i + 4], vec3(2.2)) * b[i] + pow(gcol[i + 8], vec3(2.2)) * c[i];
	}
	return o * in_it;
}

void fragment() {
	vec3 an = abs(v_n);
	vec2 q = an.z > 0.6 ? v_p.xy : an.x > 0.6 ? v_p.zy + 3.7 : v_p.xz + 9.1;
	float d = length(VERTEX);
	float fine = 1.0 - smoothstep(6.0, 18.0, d);
	vec3 col = COLOR.rgb;
	float rough = 0.42;
	float metal = 0.0;
	int k = int(v_kind + 0.5);
	float big = fbm(q * 2.3);
	if (k == 0) {
		float wear = COLOR.a;
		col *= 0.88 + 0.22 * big;
		// chips: paint gone at the edges and here and there in between, rust under it, a dark line round each
		float n = fbm(q * 21.0) * 0.62 + big * 0.38;
		float lim = mix(0.77, 0.63, wear);
		float chip = smoothstep(lim, lim + 0.02, n);
		float rim = smoothstep(lim - 0.035, lim, n) * (1.0 - chip);
		vec3 rust = mix(vec3(0.27, 0.12, 0.06), vec3(0.47, 0.24, 0.10), vn(q * 60.0) * fine + 0.5 * (1.0 - fine));
		// rust runs down from the chips and seams
		float run = smoothstep(0.60, 0.86, vn(vec2(q.x * 26.0, q.y * 1.7))) * smoothstep(0.42, 0.7, fbm(vec2(q.x * 7.0, q.y * 1.1) + 21.0));
		col = mix(col, mix(col, vec3(0.36, 0.19, 0.10), 0.55), run * (0.35 + 0.65 * wear));
		col = mix(col, col * 0.62, rim * 0.7);
		col = mix(col, rust, chip);
		rough = mix(0.30 + 0.16 * big, 0.85, max(chip, run * 0.5));
	} else if (k == 1) {
		float brush = vn(vec2(q.x * 9.0, q.y * 240.0)) * fine + 0.5 * (1.0 - fine);
		col *= 0.80 + 0.22 * big + 0.12 * brush;
		float r = smoothstep(0.64, 0.73, fbm(q * 6.0) * 0.7 + 0.3 * vn(q * 38.0));
		col = mix(col, vec3(0.34, 0.17, 0.09), r * 0.8);
		rough = mix(0.36, 0.85, r);
		metal = mix(0.35, 0.0, r);
	} else if (k == 2) {
		col *= 0.8 + 0.5 * vn(q * 90.0) * fine;
		rough = 0.22;
	} else if (k == 4) {
		float n = fbm(q * 24.0) * 0.7 + big * 0.3;
		col *= 0.9 + 0.2 * big;
		col = mix(col, col * 0.38, smoothstep(0.66, 0.69, n));
		rough = 0.5;
	} else {
		rough = 0.2;
	}
	vec3 lin = pow(max(col, vec3(0.0)), vec3(2.2));
	ALBEDO = lin;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.5;
	vec3 glow = tubes_light(UV) * UV2.x;
	EMISSION = glow * (lin * 2.1 + 0.16);
}
"""

static var _shaders := {}


static func shader(what: String) -> Shader:
	if not _shaders.has(what):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of({"glass": GLASS, "metal": METAL}[what].replace("SHARED", SHARED))
		_shaders[what] = sh
	return _shaders[what]


# groups: [[Color, Vector4], ...] as the pen gathers them (up to 12)
static func material(what: String, groups: Array, pic: Texture2D = null, rect := Rect2(0, 0, 1, 1), rows := 64) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(what)
	var cols := PackedVector3Array()
	var anims: Array[Vector4] = []
	for i in 12:
		var g: Array = groups[i] if i < groups.size() else [Color.BLACK, Vector4.ZERO]
		cols.append(Vector3(g[0].r, g[0].g, g[0].b))
		anims.append(g[1])
	m.set_shader_parameter("gcol", cols)
	m.set_shader_parameter("ganim", PackedVector4Array(anims))
	if what == "metal" and pic != null:
		m.set_shader_parameter("glow_pic", pic)
		m.set_shader_parameter("glow_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
		m.set_shader_parameter("glow_rows", float(rows))
	return m
