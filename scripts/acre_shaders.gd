# The graveyard map's own surfaces (acre_shapes.gd): autumn leaves lying in a heap, the same leaves coming down out of a tree, and
# dried-off grass. The colors are those of the leaves painted on the autumn ground (ground_block.gd leaf_lying). TIME only.
extends RefCounted

# one leaf: u along it 0..1, w across it -1..1, at its own seed; kind 0 oval, 1 five-pointed
const LEAF := """
float ah(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float an(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(ah(i), ah(i + vec2(1.0, 0.0)), f.x), mix(ah(i + vec2(0.0, 1.0)), ah(i + vec2(1.0, 1.0)), f.x), f.y);
}
vec3 leaf_col(vec3 base, vec2 uv, float kind, float seed, float px) {
	vec3 c = base;
	vec2 q = uv * vec2(1.0, 0.55);
	float spots = an(q * 7.0 + seed * 91.0);
	c = mix(c, base * vec3(1.12, 1.25, 1.1), smoothstep(0.35, 0.75, an(q * 3.0 + seed * 37.0)) * 0.55);     // turned more here than there
	c = mix(c, base * vec3(0.62, 0.55, 0.6), smoothstep(0.6, 0.95, spots) * 0.5);                                // brown spots
	float near = 1.0 - smoothstep(0.02, 0.09, px);
	float rib; float side;
	if (kind < 0.5) {
		c = mix(c, vec3(0.36, 0.22, 0.11), smoothstep(0.62, 1.0, abs(uv.y)) * 0.4);
		rib = 1.0 - smoothstep(0.05, 0.13 + px, abs(uv.y));
		float t = fract(uv.x * 7.0 - abs(uv.y) * 1.5);
		side = 1.0 - smoothstep(0.03, 0.12 + px * 7.0, abs(t - 0.5));
	} else {
		// (five ribs out of the stalk's end, one to each point)
		float a = atan(uv.y, uv.x + 0.0001);
		float r = length(uv);
		float ray = abs(fract(a / 1.0472 + 0.5) - 0.5) * 1.0472 * r;
		rib = (1.0 - smoothstep(0.012, 0.045 + px * 0.5, ray)) * step(-2.4, -abs(a));
		side = 0.0;
		c = mix(c, vec3(0.36, 0.22, 0.11), smoothstep(0.5, 1.0, r) * 0.35);
	}
	c *= 1.0 + near * (0.34 * rib + 0.14 * side * (1.0 - rib));
	return c;
}
"""

# A heap of leaves, and the ones in the basket. UV: along, across; UV2: x its seed, y its kind (2: the litter under them)
const HEAP := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
varying vec3 lp;
""" + LEAF + """
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 c = COLOR.rgb;
	if (UV2.y > 1.5) {
		// litter: older leaves, lying every way, dark between
		vec2 p = vec2(lp.x, lp.z) + lp.y * vec2(0.37, 0.21);
		c = vec3(0.17, 0.11, 0.07);
		for (int k = 0; k < 3; k++) {
			float size = 0.12 - 0.013 * float(k);
			vec2 g = p / size + float(k) * 3.37;
			vec2 i = floor(g);
			float r1 = ah(i + float(k) * 17.0);
			float r2 = ah(i + 17.3 + float(k) * 5.0);
			vec2 f = g - i - 0.5 - (vec2(r1, r2) - 0.5) * 0.3;
			float a = ah(i * 1.7 + 5.1) * 6.283;
			f = vec2(cos(a) * f.x + sin(a) * f.y, cos(a) * f.y - sin(a) * f.x);
			float u = f.x / 0.46;
			float w = 0.27 * (1.0 - u * u);
			vec3 lc = r2 < 0.35 ? vec3(0.46, 0.2, 0.09) : r2 < 0.6 ? vec3(0.58, 0.31, 0.11) : vec3(0.34, 0.21, 0.12);
			c = mix(c, lc * (0.6 + 0.5 * r1), smoothstep(-0.02, 0.03, w - abs(f.y)) * step(abs(u), 1.0));
		}
		c *= COLOR.a;
	} else {
		float px = max(fwidth(UV.x), fwidth(UV.y));
		c = leaf_col(c, UV, UV2.y, UV2.x, px) * mix(0.42, 1.0, COLOR.a);
		if (!FRONT_FACING) { c = mix(c, vec3(dot(c, vec3(0.33))), 0.25) * 0.92; }
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.82;
	SPECULAR = 0.25;
}
"""

# Leaves coming down (acre_shapes.gd leaf_fall). An instance stands where one starts, at the top of the box; INSTANCE_CUSTOM: seed,
# start, how fast, how big. The leaf itself keeps its size and its pace however the box is stretched.
const FALL := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform float high = 6.0;
varying float own;
""" + LEAF + """
void vertex() {
	vec3 sc = max(vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)), vec3(0.01));
	float tall = high * sc.y;                                   // (metres in the world from here on)
	float pace = mix(0.55, 0.95, INSTANCE_CUSTOM.z);
	float t = TIME * pace / tall + INSTANCE_CUSTOM.y;
	float go = floor(t);
	t -= go;
	own = fract(INSTANCE_CUSTOM.x + go * 0.618);
	float s1 = ah(vec2(own * 97.0, go + 3.0));
	float s2 = ah(vec2(own * 53.0, go + 11.0));
	float s = t * tall / pace;                                  // (seconds since it came loose)
	// it swings from side to side as it sinks, tipped toward the side it is swinging to, and turns; one in four tumbles
	float w = mix(1.5, 2.3, s1);
	float turn = s1 * 6.283 + s * mix(-0.7, 0.7, s2);
	float swing = sin(s * w + s2 * 6.283);
	float reach = mix(0.18, 0.4, s2) * smoothstep(0.0, 1.5, s);
	float tip = cos(s * w + s2 * 6.283) * 0.75 + (s1 > 0.75 ? s * mix(2.0, 3.5, s2) : 0.0);
	float grow = smoothstep(0.0, 0.09, t) * smoothstep(0.03, 0.22, tall * (1.0 - t)) * mix(0.8, 1.2, INSTANCE_CUSTOM.w);
	mat3 r = mat3(vec3(cos(turn), 0.0, -sin(turn)), vec3(0.0, 1.0, 0.0), vec3(sin(turn), 0.0, cos(turn)));
	mat3 p = mat3(vec3(cos(tip), sin(tip), 0.0), vec3(-sin(tip), cos(tip), 0.0), vec3(0.0, 0.0, 1.0));
	vec3 at = vec3((s1 - 0.5) * 0.8, 0.0, (s2 - 0.5) * 0.8);
	at += r * vec3(swing * reach, 0.0, 0.0);
	at += vec3(sin(s * 0.31 + s1 * 6.0), 0.0, cos(s * 0.27 + s2 * 6.0)) * 0.3;
	at.y = -t * tall - (1.0 - swing * swing) * 0.05 + 0.05;
	VERTEX = (at + r * (p * (VERTEX * grow))) / sc;
	NORMAL = normalize((r * (p * NORMAL)) * sc);
}
void fragment() {
	float px = max(fwidth(UV.x), fwidth(UV.y));
	vec3 c = leaf_col(COLOR.rgb, UV, UV2.y, own, px);
	if (!FRONT_FACING) { c = mix(c, vec3(dot(c, vec3(0.33))), 0.25) * 0.92; }
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	// (a leaf is thin: seen from under, against the sky, the light still comes through it)
	NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), 0.65));
	BACKLIGHT = ALBEDO * 0.6;
	EMISSION = ALBEDO * 0.06;
	ROUGHNESS = 0.82;
	SPECULAR = 0.25;
}
"""

# Dry grass (acre_shapes.gd dry_grass): an instance is a tuft, INSTANCE_CUSTOM its turn (0..1), size, tone, lean; COLOR of a blade: r its
# tone, g how high up the tuft, b 0 a blade, 0.5 a seed head, 1 a dead stalk. A tuft keeps its shape however the patch is stretched.
const GRASS := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform float rusty = 0.0;
varying float tone;
varying vec2 at2;
""" + LEAF + """
void vertex() {
	vec3 sc = max(vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)), vec3(0.01));
	float a = INSTANCE_CUSTOM.x * 6.283;
	mat3 r = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a)));
	vec3 v = r * (VERTEX * mix(0.68, 1.0, INSTANCE_CUSTOM.y));
	vec3 w = MODEL_MATRIX[3].xyz;
	at2 = w.xz;
	float h = COLOR.g * COLOR.g;
	float gust = 0.6 + 0.4 * sin(TIME * 0.43 + w.x * 0.21 + w.z * 0.17);
	v.x += (sin(TIME * 1.3 + w.x * 1.7 + COLOR.r * 5.0) * 0.016 * gust + (INSTANCE_CUSTOM.w - 0.5) * 0.1) * h;
	v.z += cos(TIME * 1.07 + w.z * 1.9 + COLOR.r * 4.0) * 0.012 * gust * h;
	VERTEX = v / sc;
	// (lit mostly as the ground it stands on: a blade's own flat face flickers from light to dark)
	NORMAL = normalize(mix(vec3(0.0, 1.0, 0.0), r * NORMAL, 0.35) * sc);
	tone = INSTANCE_CUSTOM.z;
}
void fragment() {
	float up = COLOR.g;
	float own = fract(COLOR.r * 7.3 + tone * 3.1);
	vec3 straw = own < 0.4 ? vec3(0.76, 0.62, 0.34) : own < 0.72 ? vec3(0.66, 0.5, 0.24) : vec3(0.46, 0.42, 0.21);
	vec3 rust = own < 0.4 ? vec3(0.62, 0.36, 0.17) : own < 0.72 ? vec3(0.52, 0.29, 0.13) : vec3(0.6, 0.47, 0.24);
	vec3 c = mix(straw, rust, rusty) * (0.84 + 0.32 * tone);
	c = mix(c * vec3(0.5, 0.5, 0.42), c, smoothstep(0.0, 0.5, up));         // darker and damper at the foot
	c = mix(c, c * vec3(1.14, 1.08, 0.98), smoothstep(0.6, 1.0, up));
	if (COLOR.b > 0.75) { c = vec3(0.21, 0.145, 0.1) * (0.8 + 0.5 * up); }
	else if (COLOR.b > 0.25) { c = mix(vec3(0.72, 0.55, 0.32), vec3(0.45, 0.27, 0.15), rusty) * (0.8 + 0.3 * an(UV * vec2(5.0, 26.0))); }
	c *= 1.0 - 0.13 * (1.0 - smoothstep(0.1, 0.35, abs(UV.x - 0.5) * 2.0));  // (the crease down a blade)
	if (!FRONT_FACING) { NORMAL = -NORMAL; }                                  // (both sides lit alike)
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
"""

static var _mats := {}


static func _mat(key: String, code: String) -> ShaderMaterial:
	if not _mats.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		var m := ShaderMaterial.new()
		m.shader = sh
		_mats[key] = m
	return _mats[key]


static func heap() -> ShaderMaterial:
	return _mat("heap", HEAP)


static func fall() -> ShaderMaterial:
	return _mat("fall", FALL)


static func grass(look: int) -> ShaderMaterial:
	var m := _mat("grass%d" % look, GRASS)
	m.set_shader_parameter("rusty", float(look))
	return m
