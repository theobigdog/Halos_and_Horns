# Sculpted solid summer clouds to stand along an edge or at a foot (Dec 23 2026: the map Cloud Nine, outside its golden railing).
#   cumulus_bank    long and low; a few of them, their ends pushed into each other, read as one bank
#   cumulus_tower   a tall heap
#   cumulus_puff    a small one
# Finished all round, so turning, mirroring and scaling them makes more of them. The shapes are baked: tools/cumulus_bake.gd sculpts
# them into assets/cumulus.res (skin, shadow shape, solids, and a small tiling 3-D picture of billows); this only loads them.
# Two sculpts of white (looks 0 and 1), one of them gilded.
# Solid: five round heaps each (a puff: three), level with the skin where one can stand. Nobody can get in, and nothing here depends on
# the graphics quality: one shader, no fading out far off (meta "keep_far"), its own light from the sky (`cloud_sky`, cloud_bank.gd)
# in place of Godot's, so Low and High match.
# (The sun's part is yellower than it looks: the sky's blue comes on top of it, together a warm white.)
# One draw each. The skin casts no shadow: a plain shape a hand's breadth inside it does, so it never shades itself in patches.
extends RefCounted

const CloudBank = preload("res://scripts/cloud_bank.gd")

const KINDS := {"cumulus_bank": "Cloud bank (long, low)", "cumulus_tower": "Cloud tower (tall heap)", "cumulus_puff": "Cloud puff (small)"}
const SIZES := {"cumulus_bank": Vector3(8.2, 2.4, 3.9), "cumulus_tower": Vector3(6.2, 5.6, 5.0), "cumulus_puff": Vector3(2.5, 1.2, 2.0)}   # x, y, z in metres; origin = bottom middle, front +z
const _NAMES := ["Morning white", "Gilded white (another shape)", "Rose", "Storm"]
const LOOKS := {"cumulus_bank": _NAMES, "cumulus_tower": _NAMES, "cumulus_puff": _NAMES}
const FILE := "res://assets/cumulus.res"
const SCULPT := {"cumulus_bank": [0, 1, 2, 1], "cumulus_tower": [0, 1, 1, 0], "cumulus_puff": [0, 1, 2, 0]}   # look -> which shape
const BILLOW := {"cumulus_bank": 1.0, "cumulus_tower": 1.35, "cumulus_puff": 0.46}   # how big its billows are (the bake's `sc`)

# Light, not paint (1 = as bright as the light gives): sun: how it glows in the sun; open: the sky's light out in the open; fold: deep in a
# fold; edge: the sun through its thin edges, and how much of that.
const COLORS := [
	{"sun": Vector3(1.0, 0.98, 0.60), "open": Vector3(0.63, 0.92, 1.52), "fold": Vector3(0.42, 0.66, 1.42), "edge": Vector3(1.0, 0.78, 0.42), "gild": 0.5},
	{"sun": Vector3(1.0, 0.94, 0.42), "open": Vector3(0.68, 0.92, 1.42), "fold": Vector3(0.46, 0.66, 1.32), "edge": Vector3(1.0, 0.58, 0.10), "gild": 1.3},
	{"sun": Vector3(1.0, 0.70, 0.50), "open": Vector3(1.00, 0.70, 0.86), "fold": Vector3(0.84, 0.42, 0.62), "edge": Vector3(1.0, 0.52, 0.24), "gild": 0.7},
	{"sun": Vector3(0.30, 0.33, 0.36), "open": Vector3(0.24, 0.35, 0.60), "fold": Vector3(0.12, 0.19, 0.38), "edge": Vector3(0.9, 0.80, 0.6), "gild": 0.45},
]

# COLOR: r how open it lies, g how deep in a fold, b how thin, a one over how round (eighths). UV: which way it sees most sky.
# UV2.x: how deep its outline may be frayed there before one looks into it (3 cm times this).
const SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled, alpha_to_coverage;
global uniform vec3 cloud_sky;
uniform sampler3D puffs : filter_linear_mipmap, repeat_enable;
uniform float billow = 1.0;
uniform float tall = 2.4;
uniform vec3 in_sun;
uniform vec3 in_open;
uniform vec3 in_fold;
uniform vec3 edge;
uniform float gild = 0.45;
uniform float drift = 0.0;       // 1: its small billows roll over very slowly (a whole number of times in the hour after which TIME starts again)
varying vec3 q;                 // places are the piece's own, so scaling one scales its billows too
varying vec3 on;
varying vec3 sky_way;
varying float high;
varying flat vec3 mx;
varying flat vec3 my;
varying flat vec3 mz;
varying float keep;             // (fragment to light: how much of the sun gets to it past its own folds)
varying float rim;
varying float cone;
varying float fray;

void vertex() {
	fray = UV2.x;
	q = VERTEX / billow;
	on = NORMAL;
	high = VERTEX.y / tall;
	vec2 f = UV * 2.0 - 1.0;
	vec3 b = vec3(f.x, 1.0 - abs(f.x) - abs(f.y), f.y);
	float t = max(-b.y, 0.0);
	b.xz -= sign(b.xz) * t;
	mx = MODELVIEW_NORMAL_MATRIX[0];
	my = MODELVIEW_NORMAL_MATRIX[1];
	mz = MODELVIEW_NORMAL_MATRIX[2];
	sky_way = normalize(mat3(mx, my, mz) * normalize(b));
}

void fragment() {
	// billows too small for the shape: middling ones, little ones on them, and a fine grain close by
	float hour = drift * TIME / 3600.0;
	vec4 a = texture(puffs, q / 1.05 + 0.13 - hour * vec3(5.0, 14.0, 3.0));
	vec4 b = texture(puffs, q.zxy / 0.41 + 0.37 - hour * vec3(6.0, 11.0, 24.0));
	vec4 c = texture(puffs, q.yzx / 0.115 + 0.71 - hour * vec3(48.0, 12.0, 20.0));
	float crown = smoothstep(0.05, 0.55, high);
	vec3 n0 = normalize(on);
	vec3 g = (a.rgb * 2.0 - 1.0) * 0.42 * (0.4 + 0.6 * crown) + (b.gbr * 2.0 - 1.0) * (0.26 + 0.12 * crown) + (c.brg * 2.0 - 1.0) * 0.13;
	mat3 to_view = mat3(mx, my, mz);
	vec3 n = normalize(to_view * (n0 - (g - n0 * dot(g, n0))));
	NORMAL = n;

	// a feathered outline: over the last two or three centimetres (worked out from how round it is there) it thins out, a grain at
	// a time, in wisps of uneven width. Low has the grain as it is, multisampling softens it.
	float in_by = 0.5 * dot(normalize(to_view * n0), VIEW);
	in_by = 2.0 * in_by * in_by / max(COLOR.a * 8.0, 0.02);
	float loose = smoothstep(0.45, 1.0, fray) * smoothstep(0.20, 0.50, high);   // (not low down, where the ground is behind it)
	float wisp = 0.030 * loose * (0.35 + 0.65 * smoothstep(0.35, 0.95, b.a * 0.6 + c.a * 0.5));
	float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	ALPHA = clamp(smoothstep(0.0, 1.0, in_by / max(wisp, 0.0005)) * 1.7 - 0.10 - 0.6 * grain, 0.0, 1.0);
	ALPHA = max(ALPHA, 1.0 - smoothstep(0.05, 0.30, loose));
	ALPHA_SCISSOR_THRESHOLD = 0.25;
	ALPHA_ANTIALIASING_EDGE = 0.20;
	ALPHA_TEXTURE_COORDINATE = UV * 0.001;

	float crease = (1.0 - smoothstep(0.25, 0.72, a.a)) * (0.4 + 0.6 * crown) * 0.35 + (1.0 - smoothstep(0.25, 0.70, b.a)) * 0.30;
	float open = COLOR.r * (1.0 - 0.7 * crease) * (1.0 - 0.45 * COLOR.g);
	vec3 up = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	cone = sqrt(clamp(1.0 - COLOR.r, 0.0, 1.0));
	keep = (1.0 - 0.8 * COLOR.g) * (1.0 - crease) * (0.66 + 0.34 * smoothstep(0.0, 0.5, high)) * (0.42 + 0.58 * smoothstep(-0.45, 0.55, up.y)) * (0.92 + 0.14 * c.a);
	float thin = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	rim = pow(thin, 2.4) * (0.35 + 0.65 * COLOR.b) * (1.0 - 0.92 * smoothstep(0.15, 0.55, COLOR.g) * smoothstep(0.25, -0.15, up.y));   // (none from below, deep in a fold: a glint there looked like a gap)
	float sky = min(dot(cloud_sky, vec3(0.3, 0.5, 0.2)), 0.40) / 0.32;
	EMISSION = mix(in_fold, in_open, smoothstep(0.15, 0.85, open)) * sky * (0.62 + 0.38 * (0.5 + 0.5 * up.y)) * (0.55 + 0.45 * open);
	if (!FRONT_FACING) {   // (its inside, should one ever look past a frayed edge into it: between the skin's sunny color and its shady one)
		keep = 0.0;
		rim = 0.0;
		EMISSION = mix(in_open, in_sun * 2.0, 0.35) * sky;
	}
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
}

void light() {
	vec3 sun = mix(LIGHT_COLOR, vec3(dot(LIGHT_COLOR, vec3(0.3333))), 0.2) / PI;   // (a cloud mixes the sun's color paler)
	float lit = LIGHT_IS_DIRECTIONAL ? mix(0.22, 1.0, ATTENUATION) : ATTENUATION;  // (some light always gets through one)
	float past = smoothstep(-0.22, 0.38, dot(normalize(sky_way), LIGHT) - cone + 0.10);
	const vec3 WRAP = vec3(0.34, 0.27, 0.21);
	vec3 w = pow(clamp((vec3(dot(NORMAL, LIGHT)) + WRAP) / (1.0 + WRAP), 0.0, 1.0), vec3(1.3));
	float behind = clamp(0.5 - 0.5 * dot(VIEW, LIGHT), 0.0, 1.0);
	// (what comes through its thin edges isn't kept back by its own shadow as much as the rest)
	vec3 through = edge * gild * rim * (0.35 + 2.6 * behind * behind) * (LIGHT_IS_DIRECTIONAL ? mix(0.55, 1.0, ATTENUATION) : ATTENUATION);
	DIFFUSE_LIGHT += sun * (in_sun * 1.12 * w * past * keep * lit + through);
}
"""

static var _pack: Resource
static var _shader: Shader
static var _puffs: ImageTexture3D
static var _mats := {}
static var _solids := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func cats(_kind: String) -> Array:
	return ["Ground", "Heavenly garden"]


# Every material a piece here may use (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	return [_material("cumulus_bank", 0)]   # (the others differ only in their numbers)


static func _baked(what: String) -> Variant:
	if _pack == null:
		_pack = load(FILE)
	return _pack.get_meta(what)


static func _material(kind: String, look: int) -> ShaderMaterial:
	return cloth("%s_%d" % [kind, look], BILLOW[kind], (SIZES[kind] as Vector3).y, COLORS[look])


# The same cloud stuff for another cloud (cloud_houses.gd's): how big its billows are, how tall it stands, its light (as in COLORS), 1 if it drifts.
# Its skin carries what this shader reads: tools/cumulus_bake.gd `_corners`.
static func cloth(key: String, billow: float, tall: float, c: Dictionary, drift := 0.0) -> ShaderMaterial:
	if _mats.has(key):
		return _mats[key]
	if _shader == null:
		CloudBank.globals()
		_shader = load("res://scripts/shader_ahead.gd").of(SHADER)
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("puffs", billows())
	m.set_shader_parameter("billow", billow)
	m.set_shader_parameter("tall", tall)
	m.set_shader_parameter("drift", drift)
	m.set_shader_parameter("in_sun", c["sun"])
	m.set_shader_parameter("in_open", c["open"])
	m.set_shader_parameter("in_fold", c["fold"])
	m.set_shader_parameter("edge", c["edge"])
	m.set_shader_parameter("gild", c["gild"])
	_mats[key] = m
	return m


# The small tiling 3-D picture of billows: rgb which way each looks, a how high it stands.
static func billows() -> ImageTexture3D:
	if _puffs == null:
		var pic: Dictionary = _baked("picture")
		var slices: Array[Image] = []
		var n: int = pic["n"]
		var at := 0
		while n > 0:   # (with its smaller copies)
			for i in n:
				slices.append(Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, (pic["bytes"] as PackedByteArray).slice(at, at + n * n * 4)))
				at += n * n * 4
			n /= 2
		_puffs = ImageTexture3D.new()
		_puffs.create(Image.FORMAT_RGBA8, pic["n"], pic["n"], pic["n"], true, slices)
	return _puffs


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, COLORS.size() - 1)
	var root := Node3D.new()
	var shape := "%s_%d" % [kind, SCULPT[kind][look]]
	var mi := MeshInstance3D.new()
	mi.name = "Cloud"
	mi.mesh = _baked(shape)
	mi.material_override = _material(kind, look)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep_far", true)
	root.add_child(mi)
	var sh := MeshInstance3D.new()
	sh.name = "Shade"
	sh.mesh = _baked(shape + "__shadow")
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	sh.set_meta("keep_far", true)
	root.add_child(sh)
	if not _solids.has(shape):
		_solids[shape] = []
		for pts: PackedVector3Array in _baked(shape + "__solids"):
			var s := ConvexPolygonShape3D.new()
			s.points = pts
			_solids[shape].append(s)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	for s: ConvexPolygonShape3D in _solids[shape]:
		var cs := CollisionShape3D.new()
		cs.shape = s
		body.add_child(cs)
	root.add_child(body)
	return root
