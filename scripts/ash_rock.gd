# Ash Island's stone as it is drawn: the outcrops, ledges, leaning stack and petrified tree sculpted by tools/ash_sculpt.py and
# tools/ash_tree.py (their headers say how to remake them), loaded from assets/ash/ the first time a map has one. ash_stone.gd
# is the way in: it keeps the kinds, their sizes and their looks.
#   PIECE.res            the mesh (the tree's thinnest branches are stone_tree_twigs.res). The same on every quality; the engine
#                        swaps to plainer versions as it gets smaller on screen
#   PIECE_n.res          its picture: which way the surface faces (the piece's own axes), alpha how open it is to the sky
#   PIECE_c.res          r how light the stone is, g ash lying on it, b rust, a how hot (the tree's cracks)
#   PIECE_solid.res      what you bump into
#   PIECE_far3.res       its plainest version on its own (not the tree)
#   grain.res            the grain you only see close up: rg the way it faces, b how light, a the crust on lava (ash_ground.gd)
# A look is only colours. Every number here is a first guess.
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")

const DIR := "res://assets/ash/"
const KINDS := ["stone_tree", "slab_mound_small", "slab_mound_large", "slab_ledge_low", "slab_ledge_mid", "slab_ledge_high", "stone_pillar_leaning"]
# as seen: ash lying on it, bare stone, rusty and scorched stone; then the same for the tree
const PALS := [
	[Color("#8a8582"), Color("#4b494a"), Color("#4a3029"), Color("#77757a"), Color("#3a3a3f"), Color("#3a2a25")],
	[Color("#b3aea9"), Color("#7b7674"), Color("#665148"), Color("#a19d9a"), Color("#6c6967"), Color("#5a4a42")],
	[Color("#a08474"), Color("#6b4d41"), Color("#5a3026"), Color("#8b6c5e"), Color("#563b31"), Color("#4a281f")],
	[Color("#8a8582"), Color("#4b494a"), Color("#4a3029"), Color("#77757a"), Color("#3a3a3f"), Color("#36302e")],
]
const EMBER := Color("#ff6a2c")
const EMBER_GLOW := 2.2

static var _res := {}
static var _mats := {}
static var _shaders := {}


static func has(kind: String) -> bool:
	return kind in KINDS


static func _load(name: String) -> Resource:
	if not _res.has(name):
		_res[name] = load(DIR + name + ".res")
	return _res[name]


static func texture(name: String) -> Texture2D:
	var key := name + "_tex"
	if not _res.has(key):
		_res[key] = ImageTexture.create_from_image(_load(name) as Image)
	return _res[key]


static func mesh(kind: String) -> ArrayMesh:
	return _load(kind)


# A stone's plainest version on its own: a few hundred points to measure it by (ash_isle.gd).
static func plain(kind: String) -> ArrayMesh:
	return _load(kind + "_far3")


static func shapes(kind: String) -> Array:
	return _load(kind + "_solid").get_meta("shapes")


# The stone of one kind in one look; twigs: the tree's thin branches, which have no picture of their own.
static func material(kind: String, look := 0, twigs := false) -> ShaderMaterial:
	var low: bool = Graphics.quality <= 0
	var key := "%s_%d_%s_%s" % [kind, look, twigs, low]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = shader(twigs, low)
	var at := 3 if kind == "stone_tree" else 0
	var pal: Array = PALS[clampi(look, 0, PALS.size() - 1)]
	for i in 3:
		m.set_shader_parameter(["ash", "stone", "rust"][i], pal[at + i])
	m.set_shader_parameter("grain", texture("grain"))
	if not twigs:
		m.set_shader_parameter("faces", texture(kind + "_n"))
		m.set_shader_parameter("marks", texture(kind + "_c"))
		m.set_shader_parameter("ember", EMBER)
		m.set_shader_parameter("ember_glow", 0.0 if look == 3 else EMBER_GLOW)
	_mats[key] = m
	return m


static func shader(twigs: bool, low: bool) -> Shader:
	var key := "%s%s" % [twigs, low]
	if not _shaders.has(key):
		var s: Shader = load("res://scripts/shader_ahead.gd").of(TWIGS if twigs else ROCK.replace("#define CLOSE_UP", "" if low else "#define CLOSE_UP"))
		_shaders[key] = s
	return _shaders[key]


# (for fx_warmup.gd, by way of ash_stone.gd: drawn once ahead of time)
static func materials() -> Array:
	return [material("slab_mound_small"), material("stone_tree"), material("stone_tree", 0, true)]


# (drawn from both sides: a thin edge can end up thinner than its thinned-out mesh can hold, a sheet seen from behind)
const ROCK := """
shader_type spatial;
render_mode cull_disabled;
#define CLOSE_UP
uniform sampler2D faces : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D marks : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 ash : source_color;
uniform vec3 stone : source_color;
uniform vec3 rust : source_color;
uniform vec3 ember : source_color;
uniform float ember_glow = 0.0;
global uniform float snow_cover;
varying vec3 op;

void vertex() {
	op = VERTEX;
}

void fragment() {
	bool under = UV.x < -0.5;       // (its underside, flat on the ground, has no picture)
	vec4 f = texture(faces, UV);
	vec4 k = texture(marks, UV);
	vec3 n = under ? vec3(0.0, -1.0, 0.0) : normalize(f.xyz * 2.0 - 1.0);
	float open = under ? 0.4 : f.a;
	if (under) {
		k = vec4(0.3, 0.0, 0.5, 0.0);
	}
	float light = k.r;
#ifdef CLOSE_UP
	// the grain of it, from close by: laid on from three sides
	vec3 dx = dFdx(op) * 1.7;
	vec3 dy = dFdy(op) * 1.7;
	float near = 1.0 - smoothstep(3.0, 11.0, -VERTEX.z);
	if (near > 0.0) {
		vec3 w = pow(abs(n), vec3(5.0));
		w /= w.x + w.y + w.z;
		vec3 q = op * 1.7;
		vec3 a = textureGrad(grain, q.zy, dx.zy, dy.zy).rgb - 0.5;
		vec3 b = textureGrad(grain, q.xz + 0.37, dx.xz, dy.xz).rgb - 0.5;
		vec3 c = textureGrad(grain, q.xy + 0.71, dx.xy, dy.xy).rgb - 0.5;
		n = normalize(n + (vec3(0.0, a.y, a.x) * w.x + vec3(b.x, 0.0, b.y) * w.y + vec3(c.x, c.y, 0.0) * w.z) * 1.1 * near);
		float g = (a.b * w.x + b.b * w.y + c.b * w.z) * near;
		// (and finer still from a step or two away, where the picture itself goes soft)
		float touch = 1.0 - smoothstep(1.2, 4.5, -VERTEX.z);
		if (touch > 0.0) {
			q *= 3.7;
			dx *= 3.7;
			dy *= 3.7;
			a = textureGrad(grain, q.zy, dx.zy, dy.zy).rgb - 0.5;
			b = textureGrad(grain, q.xz + 0.37, dx.xz, dy.xz).rgb - 0.5;
			c = textureGrad(grain, q.xy + 0.71, dx.xy, dy.xy).rgb - 0.5;
			n = normalize(n + (vec3(0.0, a.y, a.x) * w.x + vec3(b.x, 0.0, b.y) * w.y + vec3(c.x, c.y, 0.0) * w.z) * 0.9 * touch);
			g += (a.b * w.x + b.b * w.y + c.b * w.z) * 0.85 * touch;
		}
		light += g * 0.62;
		// (the edges of what lies on it follow the grain, instead of blurring)
		k.gb = clamp(k.gb + g * (0.25 + 5.0 * k.gb * (1.0 - k.gb)), vec2(0.0), vec2(1.0));
		light += g * 2.2 * light * (1.0 - min(light, 1.0));
	}
#endif
	vec3 c = mix(stone, rust, k.b * 0.75);
	c = mix(c, ash, k.g * 0.85);
	c *= clamp(0.35 + 1.35 * light, 0.08, 2.0);
	c *= 0.5 + 0.5 * smoothstep(0.0, 0.75, open);
	float up = (MODEL_MATRIX * vec4(n, 0.0)).y / max(length(MODEL_MATRIX[1].xyz), 0.001);
	float sn = smoothstep(0.45, 0.8, up + (light - 0.45) * 0.5 - (1.0 - snow_cover) * 0.4) * clamp(snow_cover * 1.4, 0.0, 1.0) * smoothstep(0.2, 0.5, open);
	c = mix(c, vec3(0.85, 0.88, 0.95), sn);
	ALBEDO = c;
	AO = open;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.93 - 0.14 * smoothstep(0.5, 0.9, light) * (1.0 - k.g);
	SPECULAR = 0.25;
	float hot = k.a * k.a * (3.0 - 2.0 * k.a);
	float breath = 0.88 + 0.12 * sin(TIME * 0.7 + op.y * 1.3 + op.x * 0.7);
	EMISSION = mix(ember * vec3(0.55, 0.16, 0.08), mix(ember, vec3(1.0, 0.62, 0.2), smoothstep(0.75, 1.0, hot)), smoothstep(0.15, 0.7, hot)) * hot * ember_glow * breath;
}
"""

# The tree's thin branches: never thinner than about a pixel, so a far one doesn't break into dots.
const TWIGS := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 ash : source_color;
uniform vec3 stone : source_color;
uniform vec3 rust : source_color;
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
	vec3 g = texture(grain, vec2(UV.x, UV.y * 1.3)).rgb;
	vec3 c = mix(stone, rust, 0.25);
	c = mix(c, ash, smoothstep(0.35, 0.95, up + (g.b - 0.5) * 0.6) * 0.7);
	c *= 0.45 + 0.95 * g.b;
	c = mix(c, vec3(0.85, 0.88, 0.95), smoothstep(0.45, 0.8, up - (1.0 - snow_cover) * 0.4) * clamp(snow_cover * 1.4, 0.0, 1.0));
	ALBEDO = c;
	ROUGHNESS = 0.93;
	SPECULAR = 0.25;
}
"""
