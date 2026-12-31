# What burns in the holy and unholy lights (holy_lights.gd): lit wax and glowing coals. In a script of its own for the fire pits (firepit_burning.gd),
# whose coals these are too: they ask for them each time they are lit.
extends RefCounted

# bucket -> how it is drawn
const MODES := {"wax_white": 0, "wax_red": 0, "coals": 1}

# Wax (lit, a little warmth of its own) and coals (dark lumps whose cracks and hot middles glow in a slow wave,
# 0.25 a second, under the glow threshold). Whole-number hash noise (no sin hash).
const SHADER := """
shader_type spatial;
uniform int mode = 0;   // 0 wax, 1 coals
varying vec3 lp;
void vertex() {
	lp = VERTEX;
}
float h3(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + ivec3(32768));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}
void fragment() {
	vec3 base = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	if (mode == 0) {
		ALBEDO = base * (0.94 + 0.08 * n3(lp * 60.0));
		ROUGHNESS = 0.55;
		SPECULAR = 0.35;
		EMISSION = base * 0.04;
	} else {
		float n = n3(lp * 22.0) * 0.6 + n3(lp * 47.0 + 7.0) * 0.4;
		float crack = 1.0 - smoothstep(0.0, 0.09, abs(n - 0.5));
		float heat = clamp(COLOR.a, 0.0, 1.0);
		float wave = 0.82 + 0.18 * sin(TIME * 1.57 + lp.x * 9.0 + lp.z * 7.0);
		ALBEDO = base * (0.7 + 0.5 * n) * (1.0 - 0.6 * crack);
		ROUGHNESS = 0.9;
		EMISSION = pow(vec3(1.0, 0.32, 0.07), vec3(2.2)) * clamp(heat * (0.2 + 0.6 * crack), 0.0, 1.0) * wave * 0.78;
	}
}
"""

static var _mats := {}


static func material(bucket: String) -> ShaderMaterial:
	if not _mats.has(bucket):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		m.set_shader_parameter("mode", MODES[bucket])
		_mats[bucket] = m
	return _mats[bucket]
