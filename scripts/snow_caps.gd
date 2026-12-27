# Snow on the walk-in buildings when a map is snowy (Models.festive): thick white blankets on their roofs with a soft lip over the eaves,
# icicles, and strings of lights under them. The snow shader the catalog models get can't be used on these: it would whiten their floors too.
# The shapes are made once by tools/make_snow_caps.gd (run it again after a roof changes); this only loads them.
extends RefCounted

const WinterShaders = preload("res://scripts/winter_shaders.gd")
const FILE := "res://assets/snow_caps.res"
const KINDS := ["tavern", "barn", "cottage", "log_lodge"]
const LIGHTS := {"tavern": 1, "barn": 0, "cottage": 2, "log_lodge": 0}   # which colors (winter_shapes.gd's BULBS, baked in); left out: many colors

# The color is the one lying on the models (SNOW_SHADER in models.gd), so roofs and pines match. It starts out thinner and fills up as snow_cover does.
const SHADER := """
shader_type spatial;
global uniform float snow_cover;
varying vec3 wp;
varying float snow;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	VERTEX += (COLOR.rgb - 0.5) * 0.14 * (1.0 - smoothstep(0.25, 0.9, snow_cover));   // (the way back to the roof: thin at first, never bare in patches)
	snow = COLOR.a;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float near = 1.0 - smoothstep(8.0, 22.0, -VERTEX.z);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * wp.xz + wp.y * vec2(0.11, 0.17);
	float lump = n2(p * 2.5) * 0.6 + n2(p * 9.0) * 0.4;
	if (snow > 0.5) {
		// (soft dents, so a long slope isn't one flat sheet)
		vec2 d = vec2(n2(p * 3.1 + 5.0) - n2(p * 3.1 + vec2(5.35, 5.0)), n2(p * 3.1 + 5.0) - n2(p * 3.1 + vec2(5.0, 5.35))) * 0.17;
		d += vec2(n2(p * 0.9) - n2(p * 0.9 + vec2(0.3, 0.0)), n2(p * 0.9) - n2(p * 0.9 + vec2(0.0, 0.3))) * 0.22;
		d += (vec2(n2(p * 34.0), n2(p * 34.0 + 17.0)) - 0.5) * 0.16 * near;
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wn + vec3(d.x, 0.0, d.y)), 0.0)).xyz);
		ALBEDO = mix(vec3(0.89, 0.92, 1.0), vec3(0.955, 0.965, 1.0), lump);
		ROUGHNESS = 0.85;
		SPECULAR = 0.3;
		// a few grains catch the light as you move
		vec2 g = floor(p * 90.0);
		float r = h(g);
		float tw = fract(r * 57.0 + dot(VIEW, vec3(3.1, 5.3, 2.7)) * 1.7);
		EMISSION = vec3(0.75, 0.85, 1.0) * step(0.988, r) * smoothstep(0.86, 1.0, tw) * near * 0.35;
	} else {
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		ALBEDO = mix(vec3(0.62, 0.77, 0.92), vec3(0.93, 0.97, 1.0), rim);
		ROUGHNESS = 0.12;
		SPECULAR = 0.7;
	}
}
"""

static var _pack: Resource
static var _mat: ShaderMaterial


static func has(kind: String) -> bool:
	return kind in KINDS and _baked(kind, 0) != null


# Every material used here (fx_warmup.gd draws each once behind the menus); the lights' own is among winter_shaders.gd's.
static func materials() -> Array:
	return [_material()]


static func make(kind: String, look := 0) -> Node3D:
	var root := Node3D.new()
	root.name = "FestiveSnow"
	var mesh: Mesh = _baked(kind, look)
	if mesh == null:
		return root
	for part: Array in [["Snow", mesh, _material()], ["Lights", _baked(kind, look, "__lights"), WinterShaders.material("lights")]]:
		if part[1] == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = part[0]
		mi.mesh = part[1]
		mi.material_override = part[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # (the roof right under it casts the same one)
		mi.set_meta("no_grime", true)
		mi.set_meta("no_collide", true)
		root.add_child(mi)
	return root


# What the tool made for a look: its own, or the one all of a kind's looks share.
static func _baked(kind: String, look: int, what := "") -> Variant:
	if _pack == null:
		if not ResourceLoader.exists(FILE):
			return null
		_pack = load(FILE)
	var own := "%s__%d%s" % [kind, look, what]
	return _pack.get_meta(own if _pack.has_meta(own) else kind + what, null)


static func _material() -> ShaderMaterial:
	if _mat == null:
		load("res://scripts/models.gd").grime_material()   # (it registers snow_cover, which the shader reads)
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat
