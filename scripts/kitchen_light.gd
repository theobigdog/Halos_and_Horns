# What the things in the bakery's kitchen show of the room round them, without a reflection probe (Dec 30).
#
# There was one, the only one in the game: as soon as any probe has taken its picture, Godot makes one more pipeline for every material of the
# whole map, 10 to 30 s of a first visit. So the picture it took is a file now (tools/bake_kitchen_light.gd takes it, with a probe) and what
# stood in its reach looks at that by itself, by the engine's own sums (scene_forward_clustered.glsl, reflection_process): what shines back goes
# to RADIANCE, the room's soft light to IRRADIANCE, both less and less over the last meter to the walls. The rest of a material stays as it is.
#
# The probe saw the kitchen lit by its lamps, and by the sun and the sky's fill light right through the roof. The file has these apart, so it
# does for every hour and weather and however the bakery is turned: `PARTS` octahedrons one under the other (the room by its lamps; what in it
# looks up, to its sides, to the street and back, each in full white light), all of them sharp to blurred, as the engine blurs for rougher
# metal (its levels 2 to 7). Graphics.gd tells the sun, the fill light and the sky (`set_light`).
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")
const PICTURE := "res://assets/textures/bakery/kitchen_light.png"

# The probe's box in the building's own space, and where in it the picture was taken from its middle.
const MID := Vector3(0, 2.025, -2.875)
const HALF := Vector3(6.25, 1.875, 2.875)
const EYE := Vector3(0, -0.6, 0)
# The picture: its parts, how wide and high one is, where each level's octahedron starts in it and how wide that is (one texel more all round), and
# how bright its white is.
const PARTS := 4
const WIDE := 196
const HIGH := 130
const LEVELS := [Vector3i(1, 1, 128), Vector3i(131, 1, 64), Vector3i(131, 67, 32), Vector3i(165, 67, 16), Vector3i(165, 85, 8), Vector3i(175, 85, 4)]
const WHITE := 1.5

# What stands in the kitchen, by the names of the bakery's surfaces (bakery.gd's buckets; hollow_buildings.gd's numbers: the oven's brick, the
# island's timber; the lamps; the hanging pans). The walls, the floor and the ceiling never showed the probe: it had faded out there.
const HERE := ["steel", "polished", "iron", "chrome", "brass", "enamel", "paint", "wood", "atlas", "slab", "chamber", "goods", "goods_warm", "m308", "m9", "b9_lamp", "b11_pan"]
const NODES := ["Mesh", "Dressing", "FinishRooms", "Fine/FineInside"]

const LIB := """
uniform bool kit_on = false;
uniform sampler2D kit_pic : source_color, hint_default_black, filter_linear, repeat_disable;
uniform vec3 kit_to_sun = vec3(0.0, 1.0, 0.0);
uniform vec3 kit_sun = vec3(0.0);
uniform vec3 kit_to_fill = vec3(0.0, 1.0, 0.0);
uniform vec3 kit_fill = vec3(0.0);
uniform vec3 kit_sky[5];
const vec3 KIT_AT[6] = { LEVELS };
// one level that way (e: the place in the octahedron), each part in the light its faces get
vec3 kit_level(vec2 e, int k, vec3 up, vec3 side, vec3 front) {
	vec2 q = (KIT_AT[k].xy + e * KIT_AT[k].z) / vec2(WIDE, HIGH);
	return WHITE * (textureLod(kit_pic, q, 0.0).rgb + textureLod(kit_pic, q + vec2(0.0, 0.25), 0.0).rgb * up
		+ textureLod(kit_pic, q + vec2(0.0, 0.5), 0.0).rgb * side + textureLod(kit_pic, q + vec2(0.0, 0.75), 0.0).rgb * front);
}
// the kitchen that way (d, in the building's own space, as home turns it there), one level and how much of the next
vec3 kit_room(vec3 d, mat3 home, int k, float next) {
	vec3 s = normalize(home * kit_to_sun);
	vec3 f = normalize(home * kit_to_fill);
	vec2 w = clamp(d.xz * 2.5 + 0.5, 0.0, 1.0);   // (looking one way one sees what faces the other)
	vec3 up = kit_sun * max(s.y, 0.0) + kit_fill * max(f.y, 0.0);
	vec3 side = kit_sun * mix(max(s.x, 0.0), max(-s.x, 0.0), w.x) + kit_fill * mix(max(f.x, 0.0), max(-f.x, 0.0), w.x);
	vec3 front = kit_sun * mix(max(s.z, 0.0), max(-s.z, 0.0), w.y) + kit_fill * mix(max(f.z, 0.0), max(-f.z, 0.0), w.y);
	d /= abs(d.x) + abs(d.y) + abs(d.z);
	vec2 e = d.z >= 0.0 ? d.xy : (1.0 - abs(d.yx)) * vec2(d.x >= 0.0 ? 1.0 : -1.0, d.y >= 0.0 ? 1.0 : -1.0);
	e = e * 0.5 + 0.5;
	vec3 c = kit_level(e, k, up, side, front);
	return next > 0.0 ? mix(c, kit_level(e, k + 1, up, side, front), next) : c;
}
// how much of the light there is the kitchen's (p: that spot from the middle of the probe's box)
float kit_share(vec3 at, mat3 home, mat4 model, mat4 inv_view, out vec3 p) {
	p = home * ((inv_view * vec4(at, 1.0)).xyz - model[3].xyz) - MID;
	vec3 t = clamp(HALF - abs(p), 0.0, 1.0);
	float share = t.x * t.y * t.z;
	return share * share;
}
// where the walls are that way from p, as seen from where the picture was taken
vec3 kit_far(vec3 p, vec3 d) {
	vec3 far = (HALF - p * vec3(d.x > 0.0 ? 1.0 : -1.0, d.y > 0.0 ? 1.0 : -1.0, d.z > 0.0 ? 1.0 : -1.0)) / max(abs(d), 1e-5);
	return normalize(p + d * min(min(far.x, far.y), far.z) - EYE);
}
// at, n, v: where it is, which way it looks, where it is seen from (all three as the camera has them). back: what shines back, soft: the light from all round (a: the kitchen's share of it)
void kit_look(vec3 at, vec3 n, vec3 v, float rough, mat4 model, mat4 inv_view, out vec4 back, out vec4 soft) {
	back = vec4(0.0);
	soft = vec4(0.0);
	// (the engine takes a small round thing for rougher than it is: its roughness limiter)
	vec3 nx = dFdx(n);
	vec3 ny = dFdy(n);
	float r2 = min(rough * rough + min(0.5 * (dot(nx, nx) + dot(ny, ny)), 0.18), 1.0);
	mat3 home = inverse(mat3(model));
	vec3 p;
	float share = kit_share(at, home, model, inv_view, p);
	if (share > 0.0) {
		mat3 turn = home * mat3(inv_view);
		soft = vec4(kit_room(normalize(turn * n), home, 5, 0.0), share);
		vec3 d = kit_far(p, normalize(turn * mix(reflect(-v, n), n, r2 * r2)));
		float k = clamp(sqrt(sqrt(r2)) * 7.0 - 2.0, 0.0, 5.0);
		back = vec4(kit_room(d, home, int(k), fract(k)), share);
	}
}
// Clear lacquer mirrors by itself, and there the engine has the sky whatever RADIANCE says: what makes the kitchen of it (added to what shines by itself).
vec3 kit_lacquer(vec3 at, vec3 n, vec3 v, mat4 model, mat4 inv_view) {
	mat3 home = inverse(mat3(model));
	vec3 p;
	float share = kit_share(at, home, model, inv_view, p);
	if (share == 0.0) {
		return vec3(0.0);
	}
	vec3 d = normalize(mat3(inv_view) * reflect(-v, n));
	vec3 sky = mix(mix(kit_sky[0], kit_sky[1], smoothstep(0.0, 0.25, d.y)), kit_sky[2], smoothstep(0.25, 0.9, d.y));   // (graphics.gd's, without its clouds)
	sky = d.y > 0.0 ? sky : mix(kit_sky[3], kit_sky[0] * 0.8, smoothstep(-0.3, 0.0, d.y));
	float sun = max(dot(d, kit_to_sun), 0.0);
	sky += kit_sky[4] * (pow(sun, 500.0) * 3.3 + pow(sun, 12.0) * 0.25);
	return share * mix(0.04, 1.0, pow(1.0 - max(dot(n, v), 0.0), 5.0)) * (kit_room(kit_far(p, normalize(home * d)), home, 0, 0.0) - sky);
}
"""
const LOOK := """
	if (kit_on) {
		vec4 kit_back;
		vec4 kit_soft;
		kit_look(VERTEX, normalize(NORMAL), VIEW, ROUGHNESS, MODEL_MATRIX, INV_VIEW_MATRIX, kit_back, kit_soft);
		RADIANCE = kit_back;
		IRRADIANCE = kit_soft;
	}
"""

# What the engine's own plain material makes of its numbers, to the last digit, for those that need the kitchen in it, as that one has no place for it
# (`own`). One text for all of them, and for the same steel elsewhere.
const PLAIN := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 drawn;    // how these two are drawn out over each face (0: they lie as the mesh says)
uniform float sharp = 1.0;
uniform float bump;
uniform float metallic;
uniform float roughness;
uniform float specular;
uniform vec2 lacquer;  // how much, how rough
varying vec3 lp;
varying vec3 ln;
vec3 three(sampler2D pic, vec3 p, vec3 w) {
	return texture(pic, p.xy).rgb * w.z + texture(pic, p.xz).rgb * w.y + texture(pic, p.zy * vec2(-1.0, 1.0)).rgb * w.x;
}
void vertex() {
	COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / (1.0 + 0.055)), vec3(2.4)), COLOR.rgb * (1.0 / 12.92), lessThan(COLOR.rgb, vec3(0.04045)));
	vec3 n = abs(NORMAL);
	TANGENT = normalize(vec3(n.y + n.z, 0.0, -n.x));
	BINORMAL = normalize(vec3(0.0, n.x + n.z, -n.y));
	lp = VERTEX * drawn * vec3(1.0, -1.0, 1.0);
	ln = pow(n, vec3(sharp));
	ln /= dot(ln, vec3(1.0));
}
void fragment() {
	bool lies = drawn == vec3(0.0);
	ALBEDO = COLOR.rgb * (lies ? texture(grain, UV).rgb : three(grain, lp, ln));
	if (bump > 0.0) {
		vec3 r = (lies ? texture(relief, UV).rgb : three(relief, lp, ln)) * 2.0 - 1.0;
		r.z = sqrt(max(0.0, 1.0 - dot(r.xy, r.xy)));
		NORMAL = normalize(mix(NORMAL, TANGENT * r.x + BINORMAL * r.y + NORMAL * r.z, bump));
	}
	METALLIC = metallic;
	ROUGHNESS = roughness;
	SPECULAR = specular;
	CLEARCOAT = lacquer.x;
	CLEARCOAT_ROUGHNESS = lacquer.y;
	if (kit_on && lacquer.x > 0.0) {
		EMISSION = lacquer.x * kit_lacquer(VERTEX, normalize(NORMAL), VIEW, MODEL_MATRIX, INV_VIEW_MATRIX);
	}
}
"""

static var _mats := {}      # a surface's name -> its material, the bakery's alone
static var _light := []     # LIB's five, from kit_to_sun on (none yet: they stay black)
static var _lib := ""
static var _guard := Mutex.new()   # for these three (main.gd makes pieces on a worker too). Never held while the engine is asked for something


# A shader's text with that in it. (The same text for every building that has the shader: `kit_on` is for the bakery's own materials only.)
static func into(code: String) -> String:
	_guard.lock()
	if _lib == "":
		_lib = LIB.replace("LEVELS", ", ".join(LEVELS.map(func(l: Vector3i) -> String: return "vec3(%d.0, %d.0, %d.0)" % [l.x, l.y, l.z]))) \
				.replace("vec2(WIDE, HIGH)", "vec2(%d.0, %d.0)" % [WIDE, HIGH * PARTS]).replace("WHITE", "%.2f" % WHITE) \
				.replace("MID", _vec(MID)).replace("HALF", _vec(HALF)).replace("EYE", _vec(EYE)).strip_edges()
	var lib := _lib
	_guard.unlock()
	var at := code.find("void fragment() {")
	var end := code.find("\n}", at) + 1
	return code.left(at) + lib + "\n" + code.substr(at, end - at) + LOOK.trim_prefix("\n") + code.substr(end)


static func _vec(v: Vector3) -> String:
	return "vec3(%.3f, %.3f, %.3f)" % [v.x, v.y, v.z]


# The bakery as it is made: what stands in its kitchen gets a material of its own.
static func on(root: Node3D) -> void:
	for n: String in NODES:
		var mi := root.get_node_or_null(n) as MeshInstance3D
		if mi == null:
			continue
		var mesh := mi.mesh as ArrayMesh
		for i in mesh.get_surface_count():
			if mesh.surface_get_name(i) in HERE:
				mesh.surface_set_material(i, material(mesh.surface_get_name(i)))


# One of the engine's own kind (its colors in the mesh, one-sided, not see-through) in the text above.
static func own(from: StandardMaterial3D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/shader_ahead.gd").of(into(PLAIN))
	m.set_shader_parameter("grain", from.albedo_texture)
	m.set_shader_parameter("drawn", from.uv1_scale if from.uv1_triplanar else Vector3.ZERO)
	m.set_shader_parameter("sharp", from.uv1_triplanar_sharpness)
	if from.normal_enabled:
		m.set_shader_parameter("relief", from.normal_texture)
		m.set_shader_parameter("bump", from.normal_scale)
	m.set_shader_parameter("metallic", from.metallic)
	m.set_shader_parameter("roughness", from.roughness)
	m.set_shader_parameter("specular", from.metallic_specular)
	if from.clearcoat_enabled:
		m.set_shader_parameter("lacquer", Vector2(from.clearcoat, from.clearcoat_roughness))
	return m


static func material(n: String) -> ShaderMaterial:
	_guard.lock()
	var had: ShaderMaterial = _mats.get(n)
	_guard.unlock()
	if had != null:
		return had
	var from: Material
	match n:
		"m9", "m308": from = load("res://scripts/hollow_buildings.gd")._mat(n.to_int(), Graphics.quality <= 0)
		"b9_lamp": from = load("res://scripts/finish2_b9.gd").material(n)
		"b11_pan": from = load("res://scripts/finish2_b11.gd").material(n)
		_: from = load("res://scripts/bakery.gd")._mat(n)
	var m: ShaderMaterial = own(from) if from is StandardMaterial3D else from.duplicate()
	if not "kit_on" in m.shader.code:   # (the pans': fine_kit.gd cuts a text for each of its surfaces, and only this kitchen has these)
		m.shader = load("res://scripts/shader_ahead.gd").of(into(m.shader.code))
	m.set_shader_parameter("kit_pic", load(PICTURE))
	_guard.lock()
	if _mats.has(n):   # (another thread was quicker)
		m = _mats[n]
	_mats[n] = m   # (before it is told: from here on it hears of every change)
	_guard.unlock()
	tell(m)
	return m


# Graphics.gd, whenever the sky changes.
static func set_light(sun: DirectionalLight3D, fill: DirectionalLight3D, sky: ShaderMaterial, mirrored: bool) -> void:
	var colors := PackedVector3Array()
	for k: String in ["horizon", "mid", "top", "ground"]:
		var c: Vector3 = sky.get_shader_parameter(k + "_color")
		if k != "ground":
			c = c.lerp(c.dot(Vector3(0.3, 0.55, 0.15)) * sky.get_shader_parameter("overcast_tint"), sky.get_shader_parameter("overcast"))
		colors.append(c)
	var bare := 1.0 - maxf(sky.get_shader_parameter("overcast"), sky.get_shader_parameter("ash"))
	colors.append(_seen(sun) / maxf(sun.light_energy, 0.001) * bare)   # (the sun and its glow, as the sky has them: however strong it shines)
	if not mirrored:
		colors.fill(Vector3.ZERO)
	var now := [sun.basis.z, _seen(sun), fill.basis.z, _seen(fill), colors]
	if now != _light:   # (nobody else writes it)
		_guard.lock()
		_light = now
		_guard.unlock()
		set_detail()


static func _seen(l: DirectionalLight3D) -> Vector3:
	var c := l.light_color.srgb_to_linear() * (l.light_energy if l.visible else 0.0)
	return Vector3(c.r, c.g, c.b)


# Graphics.gd, whenever the setting changes. (Low never had the probe.)
static func set_detail() -> void:
	_guard.lock()
	var all := _mats.values()
	_guard.unlock()
	for m: ShaderMaterial in all:
		tell(m)


# One of them as things are now (also one that came off the disk: finished_pieces.gd).
static func tell(m: ShaderMaterial) -> void:
	_guard.lock()
	var light := _light
	_guard.unlock()
	var on := Graphics.quality >= 1
	m.set_shader_parameter("kit_on", on)
	m.set_shader_parameter("detail", on)
	for i in light.size():
		m.set_shader_parameter(["kit_to_sun", "kit_sun", "kit_to_fill", "kit_fill", "kit_sky"][i], light[i])
