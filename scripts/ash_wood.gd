# Ash Island's burnt trees as they are drawn: a tall snag, a leaning tree, a split hollow trunk, a fallen one and a stump, the
# stone tree's family but wood: char cracked into plates, gray heartwood where the bark fell off or a trunk snapped, embers only at
# the bottom of the char's cracks. Sculpted by tools/ash_wood.py (tools/ash_sculpt.py says how to remake them); ash_stone.gd is
# the way in: it keeps the kinds, their sizes and their looks; ash_rock.gd loads the files.
#   PIECE.res            the mesh, with plainer versions for farther off. UV: on the piece's own pictures. UV2: on char.res,
#                        wrapped round every root, trunk and limb. TANGENT: which way the grain runs
#   PIECE_n.res          which way its big shapes face (the piece's own axes), alpha how open it is to the sky
#   PIECE_c.res          r how light it is, g ash lying on it, b gray heartwood (0: char), a where embers glow in the cracks
#   PIECE_twigs.res      its thinnest branches, if it has any
#   PIECE_solid.res      what you bump into
#   char.res             shared by all five: r how high the char stands (0: the bottom of a crack), g the wood's fibres
# Every number here is a first guess.
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")
const Rock = preload("res://scripts/ash_rock.gd")

const KINDS := ["charred_snag", "charred_leaning", "charred_hollow", "charred_fallen", "charred_stump"]
const TWIGGY := ["charred_snag", "charred_leaning", "charred_fallen"]
# ash lying on it, char, bare wood; how bright its embers are
const LOOKS := [
	[Color("#8d8783"), Color("#2e2a29"), Color("#857c73"), 1.0],
	[Color("#aca6a1"), Color("#4c4846"), Color("#9c948b"), 0.75],
	[Color("#8d8783"), Color("#2b2928"), Color("#7b756f"), 0.0],
	[Color("#a08a7b"), Color("#41302a"), Color("#8f6f59"), 0.85],
]
const EMBER := Color("#ff5a1e")
const EMBER_GLOW := 1.5
const TILE := Vector2(0.46, 1.10)      # what char.res covers, round a trunk and along it (m): as in tools/ash_wood.py

static var _mats := {}
static var _shaders := {}


static func has(kind: String) -> bool:
	return kind in KINDS


static func material(kind: String, look := 0, twigs := false) -> ShaderMaterial:
	var low: bool = Graphics.quality <= 0
	var key := "%s_%d_%s" % ["twigs" if twigs else kind, look, low]
	if _mats.has(key):
		return _mats[key]
	var l: Array = LOOKS[clampi(look, 0, LOOKS.size() - 1)]
	var m := ShaderMaterial.new()
	m.shader = _shader(low, twigs)
	m.set_shader_parameter("ash", l[0])
	m.set_shader_parameter("coal", l[1])
	m.set_shader_parameter("heart", l[2])
	m.set_shader_parameter("char", Rock.texture("char"))
	if not twigs:
		m.set_shader_parameter("faces", Rock.texture(kind + "_n"))
		m.set_shader_parameter("marks", Rock.texture(kind + "_c"))
		m.set_shader_parameter("tile", TILE)
		m.set_shader_parameter("ember", EMBER)
		m.set_shader_parameter("ember_glow", EMBER_GLOW * float(l[3]))
	_mats[key] = m
	return m


static func _shader(low: bool, twigs: bool) -> Shader:
	var key := "%s%s" % [low, twigs]
	if not _shaders.has(key):
		var s: Shader = load("res://scripts/shader_ahead.gd").of((BRANCH if twigs else WOOD).replace("#define CLOSE_UP", "" if low else "#define CLOSE_UP"))
		_shaders[key] = s
	return _shaders[key]


# (for fx_warmup.gd, by way of ash_stone.gd)
static func materials() -> Array:
	return [material("charred_stump"), material("charred_snag", 0, true)]


# (drawn from both sides: a splinter can end up thinner than its thinned-out mesh can hold, a sheet seen from behind)
const WOOD := """
shader_type spatial;
render_mode cull_disabled;
#define CLOSE_UP
uniform sampler2D faces : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D marks : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D char : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 tile = vec2(0.46, 1.1);
uniform vec3 ash : source_color;
uniform vec3 coal : source_color;
uniform vec3 heart : source_color;
uniform vec3 ember : source_color;
uniform float ember_glow = 0.0;
global uniform float snow_cover;
varying vec3 op;
varying vec3 way;        // which way the grain runs

void vertex() {
	op = VERTEX;
	way = TANGENT;
}

// how high the surface stands (m): plates of char, or the wood's fibres
float high(vec2 t, float bare) {
	return mix(t.r * 0.013, t.g * 0.007, bare);
}

void fragment() {
	bool under = UV.x < -0.5;       // (its underside, flat on the ground, has no picture)
	vec4 f = texture(faces, UV);
	vec4 k = texture(marks, UV);
	vec3 n = under ? vec3(0.0, -1.0, 0.0) : normalize(f.xyz * 2.0 - 1.0);
	float open = under ? 0.4 : f.a;
	if (under) {
		k = vec4(0.3, 0.0, 0.0, 0.0);
	}
	vec2 t = texture(char, UV2).rg;
	float bare = smoothstep(0.30, 0.62, k.b + (t.r - 0.6) * 0.35);        // (the bark ends along its own cracks)
	vec2 dx = dFdx(UV2);
	vec2 dy = dFdy(UV2);
#ifdef CLOSE_UP
	float near = 1.0 - smoothstep(7.0, 18.0, -VERTEX.z);
	if (near > 0.0) {
		float e = clamp(max(length(dx), length(dy)) * 0.5, 0.001, 0.004);
		float h = high(t, bare);
		float round_ = (high(textureGrad(char, UV2 + vec2(e, 0.0), dx, dy).rg, bare) - h) / (e * tile.x);
		float along = (high(textureGrad(char, UV2 + vec2(0.0, e), dx, dy).rg, bare) - h) / (e * tile.y);
		vec3 d = way - n * dot(way, n);
		d /= max(length(d), 0.05);
		n = normalize(n - (cross(d, n) * round_ + d * along) * near);
	}
#endif
	float light = k.r + mix((t.r - 0.62) * 0.55, (t.g - 0.55) * 0.6, bare);
	vec3 c = mix(coal, heart, bare * (0.35 + 0.65 * k.b));
	// (what lies on it lies on the plates, not in the cracks)
	float lies = clamp(k.g + (t.r - 0.6) * (0.4 * smoothstep(0.0, 0.2, k.g) + 1.4 * k.g * (1.0 - k.g)), 0.0, 1.0);
	c = mix(c, ash, lies * 0.8);
	c *= clamp(0.35 + 1.35 * light, 0.08, 2.0);
	c *= 0.5 + 0.5 * smoothstep(0.0, 0.75, open);
	float up = (MODEL_MATRIX * vec4(n, 0.0)).y / max(length(MODEL_MATRIX[1].xyz), 0.001);
	float sn = smoothstep(0.45, 0.8, up + (light - 0.45) * 0.5 - (1.0 - snow_cover) * 0.4) * clamp(snow_cover * 1.4, 0.0, 1.0) * smoothstep(0.2, 0.5, open);
	c = mix(c, vec3(0.85, 0.88, 0.95), sn);
	ALBEDO = c;
	AO = open;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.94 - 0.24 * (1.0 - bare) * (1.0 - lies) * smoothstep(0.45, 0.85, t.r);        // (char has a dull shine)
	SPECULAR = 0.3;
	// embers: only at the bottom of the cracks. Too far off to see a crack, a little of their glow is left
	float px = max(length(dx), length(dy));
	float crack = mix(1.0 - smoothstep(0.02, 0.16, t.r), 0.07, smoothstep(0.03, 0.12, px));
	float hot = k.a * crack * (1.0 - bare);
	float breath = 0.88 + 0.12 * sin(TIME * 0.7 + op.y * 1.3 + op.x * 0.7);
	EMISSION = mix(ember * vec3(0.55, 0.16, 0.08), mix(ember, vec3(1.0, 0.34, 0.08), smoothstep(0.75, 1.0, hot)), smoothstep(0.1, 0.7, hot)) * hot * ember_glow * breath;
}
"""

# The thinnest branches: round tubes (tools/ash_bake.gd _tubes). UV: once round, metres along; UV2: which way out of the branch,
# COLOR.r four times its radius in metres: drawn no thinner than about a pixel, so they don't flicker away far off.
const BRANCH := """
shader_type spatial;
render_mode cull_back;
#define CLOSE_UP
uniform sampler2D char : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 ash : source_color;
uniform vec3 coal : source_color;
uniform vec3 heart : source_color;
global uniform float snow_cover;
varying float up;

vec3 unpack(vec2 e) {
	vec3 d = vec3(e, 1.0 - abs(e.x) - abs(e.y));
	if (d.z < 0.0) {
		d.xy = (1.0 - abs(d.yx)) * vec2(d.x >= 0.0 ? 1.0 : -1.0, d.y >= 0.0 ? 1.0 : -1.0);
	}
	return normalize(d);
}

void vertex() {
	float away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float px = away * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	VERTEX += unpack(UV2) * max(0.0, px * 0.62 - COLOR.r * 0.25);
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}

void fragment() {
	vec2 t = texture(char, vec2(UV.x, UV.y * 2.0)).rg;
	float bare = smoothstep(0.55, 0.75, texture(char, vec2(UV.x, UV.y * 0.21 + 0.4)).g) * 0.5;       // (in places the bark is gone)
	vec3 c = mix(coal * 1.15, heart, bare);
	float lies = smoothstep(0.25, 1.0, up + (t.r - 0.6) * 0.9) * 0.6;
	c = mix(c, ash, lies);
	c *= clamp(0.95 + (t.r - 0.62) * 1.0 * (1.0 - bare) + (t.g - 0.55) * 1.2 * bare, 0.2, 1.7);
	c = mix(c, vec3(0.85, 0.88, 0.95), smoothstep(0.45, 0.8, up - (1.0 - snow_cover) * 0.4) * clamp(snow_cover * 1.4, 0.0, 1.0));
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
#ifdef CLOSE_UP
	float near = 1.0 - smoothstep(3.0, 8.0, -VERTEX.z);
	if (near > 0.0) {
		float h = (t.r * 0.0035 + t.g * 0.001) * near;
		vec3 dpdx = dFdx(VERTEX);
		vec3 dpdy = dFdy(VERTEX);
		vec3 r1 = cross(dpdy, NORMAL);
		vec3 r2 = cross(NORMAL, dpdx);
		float det = dot(dpdx, r1);
		NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
	}
#endif
}
"""
