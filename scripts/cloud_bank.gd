# A cloud lying on the ground that you walk through (Ground kinds "cloud_white", "cloud_sunset", "cloud_storm":
# ground_block.gd's edgings, so it is stretched, turned and rounded corners with in Creative the way the borders are).
# Stretched, it is one long bank: its puffs stay the same size, there are only more of them.
#
# ONE box (12 triangles). Its shader walks each line of sight through the cloud inside the box, a few steps, as far as
# whatever solid thing is in the way: no cards to slice through a player, no hard line at the ground, and the same cloud
# from outside and from inside. The puffs come from one small tiling 3-D noise picture made at the first cloud (seeded).
#
# It is a HIDING PLACE, so everyone must see the same one:
#   * it stands still, and nothing about it depends on the graphics quality: one shader, the same steps, the same noise.
#     DON'T give Low a cheaper one (fewer steps are a thinner cloud in places), or fade it out far off (perf.gd leaves
#     it alone: meta "keep_far");
#   * MOST (or a look's own "most"): it never covers more than this much, so there is always a trace of what stands in or behind it;
#   * it clears within about four metres of the camera, so walking in finds people and nobody inside is blinded;
#   * see-through things (glass, flames, halos) are drawn in order of distance, whole things at a time. cloud_sort.gd
#     makes the cloud count from its NEAREST point: what is in or behind it is drawn first and lies under it, what is in
#     front of it is drawn after. Names and signs are drawn after it, wherever they are (their render_priority).
# The sky's light on it is a global shader value (`cloud_sky`, graphics.gd _apply_look): Godot's own ambient light was a
# fifth of its cost on a weak graphics card.
extends RefCounted

const KINDS := ["cloud_white", "cloud_sunset", "cloud_storm"]
const LOOKS := {
	# lit: in the sun, shade: turned away from it, low: down in the folds and near the ground
	"cloud_white": {"lit": Color(1.0, 0.99, 0.97), "shade": Color(0.93, 0.95, 1.0), "low": Color(0.74, 0.79, 0.95), "thick": 1.9},
	"cloud_sunset": {"lit": Color(1.0, 0.88, 0.70), "shade": Color(0.96, 0.66, 0.68), "low": Color(0.72, 0.52, 0.72), "thick": 1.9},
	"cloud_storm": {"lit": Color(0.70, 0.72, 0.78), "shade": Color(0.42, 0.45, 0.53), "low": Color(0.27, 0.29, 0.37), "thick": 1.9, "most": 0.82}   # (what stands in a grey one shows more: a little more cover),
}
# (first guesses. Standing in one covers the whole screen: 9 ms at 1080p on a two-unit Radeon, 0.2 ms on a 4090)
const MAX_PER_MAP := 12
const LEAST := Vector3(1.2, 0.6, 1.2)
const BIGGEST := Vector3(20.0, 4.0, 6.0)   # its run, how tall, how thick
const MOST := 0.74
const TILE := 3.9           # metres across which the puffs repeat

static var _shader: Shader = null
const N := 32
static var _puffs: ImageTexture3D = null
static var _sky := Vector3(0.55, 0.48, 0.62)
static var _has_global := false


# The cloud, bottom-centre at the origin. `size` as a ground piece's: the longer of x and z is its run.
static func make(kind: String, size: Vector3, color := Color.WHITE) -> MeshInstance3D:
	globals()
	var along := maxf(size.x, size.z)
	var s := Vector3(along, size.y, minf(size.x, size.z))
	var mi: MeshInstance3D = load("res://scripts/cloud_sort.gd").new()
	mi.name = "Cloud"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep_far", true)
	mi.set_meta("no_collide", true)
	if size.z > size.x:
		mi.rotation.y = PI / 2.0
	_dress(mi, kind, s, color, Vector2.ZERO, 0.0)
	mi.set_meta("cloud", [kind, s, color])
	return mi


# On hills (drape.gd): the bank leans with the land under it, and reaches down into its dips. `low_at` gives how far the
# land at a spot of the piece (in its own metres) is over the land under its middle.
static func lie(mi: MeshInstance3D, over: Callable) -> void:
	var c: Array = mi.get_meta("cloud")
	var s: Vector3 = c[1]
	var hx := s.x * 0.4
	var hz := s.z * 0.4
	var at := func(x: float, z: float) -> float: return over.call(mi.basis * Vector3(x, 0.0, z))
	var lean := Vector2((at.call(hx, 0.0) - at.call(-hx, 0.0)) / (2.0 * hx), (at.call(0.0, hz) - at.call(0.0, -hz)) / (2.0 * hz))
	lean = lean.clampf(-0.6, 0.6)
	var dip := 0.0
	for i in 9:
		for j in 5:
			var x := (i / 4.0 - 1.0) * s.x * 0.5
			var z := (j / 2.0 - 1.0) * s.z * 0.5
			dip = maxf(dip, lean.x * x + lean.y * z - at.call(x, z))
	_dress(mi, c[0], s, c[2], lean, minf(dip, 2.5))


static func _dress(mi: MeshInstance3D, kind: String, s: Vector3, color: Color, lean: Vector2, dip: float) -> void:
	var d: Dictionary = LOOKS[kind]
	if _shader == null:
		_shader = load("res://scripts/shader_ahead.gd").of(CODE)
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("size", s)
	m.set_shader_parameter("lean", lean)
	m.set_shader_parameter("dip", dip)
	m.set_shader_parameter("puffs", puffs())
	m.set_shader_parameter("tile", TILE)
	m.set_shader_parameter("most", float(d.get("most", MOST)))
	m.set_shader_parameter("thick", float(d["thick"]))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("cloud|%.2f|%.2f|%.2f" % [s.x, s.y, s.z])
	m.set_shader_parameter("seed", Vector3(rng.randf(), rng.randf(), rng.randf()) * 10.0)
	for k in ["lit", "shade", "low"]:
		var c: Color = (d[k] * color).srgb_to_linear()
		m.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
	var rise := absf(lean.x) * s.x * 0.5 + absf(lean.y) * s.z * 0.5
	var box := BoxMesh.new()
	box.size = Vector3(s.x, s.y + dip + rise * 2.0, s.z)
	mi.mesh = box
	mi.material_override = m
	mi.position.y = (s.y - dip) * 0.5
	m.set_shader_parameter("base", -(s.y - dip) * 0.5)   # (the piece's own ground, from the box's middle)


# The size a cloud may have, whatever was asked for.
static func fit(size: Vector3) -> Vector3:
	var x := clampf(size.x, LEAST.x, BIGGEST.x)
	var z := clampf(size.z, LEAST.z, BIGGEST.x)
	if minf(x, z) > BIGGEST.z:
		if x >= z:
			z = BIGGEST.z
		else:
			x = BIGGEST.z
	return Vector3(x, clampf(size.y, LEAST.y, BIGGEST.y), z)


static func globals() -> void:
	if not _has_global:
		_has_global = true
		RenderingServer.global_shader_parameter_add("cloud_sky", RenderingServer.GLOBAL_VAR_TYPE_VEC3, _sky)


# graphics.gd, whenever the look of the sky changes: its light on a cloud, from the sky's own colours.
static func set_sky(t: Dictionary, overcast: float) -> void:
	var c: Color = (t["top"] as Color) * 0.45 + (t["mid"] as Color) * 0.4 + (t["horizon"] as Color) * 0.15
	var v := Vector3(c.r, c.g, c.b).lerp(Vector3.ONE * c.get_luminance() * 1.1, maxf(overcast, 0.45)) * float(t["ambient"]) * (1.0 + overcast * 0.25)
	_sky = v
	if _has_global:
		RenderingServer.global_shader_parameter_set("cloud_sky", v)


# The puffs: a 32 x 32 x 32 tile. Red the round heaps (cells, each with a smaller one on it), green the fine curls.
static func puffs() -> ImageTexture3D:
	if _puffs != null:
		return _puffs
	var n := N
	var big := _cells(4711, 3.2 / n, 2, n)
	var fine := _cells(1174, 10.0 / n, 2, n)
	var out: Array[Image] = []
	for i in n:
		var a := (big[i] as Image).get_data()
		var b := (fine[i] as Image).get_data()
		var o := PackedByteArray()
		o.resize(n * n * 2)
		for k in n * n:
			o[k * 2] = a[k]
			o[k * 2 + 1] = b[k]
		out.append(Image.create_from_data(n, n, false, Image.FORMAT_RG8, o))
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_RG8, n, n, n, false, out)
	_puffs = tex
	return _puffs


static func _cells(seed: int, freq: float, octaves: int, n: int) -> Array:
	var f := FastNoiseLite.new()
	f.seed = seed
	f.noise_type = FastNoiseLite.TYPE_CELLULAR
	f.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	f.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	f.cellular_jitter = 0.9
	f.frequency = freq
	f.fractal_type = FastNoiseLite.FRACTAL_FBM
	f.fractal_octaves = octaves
	f.fractal_gain = 0.4
	return f.get_seamless_image_3d(n, n, n, true, 0.25, true)   # (inverted: each cell a round puff, bright in its middle)


const CODE := """
shader_type spatial;
render_mode blend_mix, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, specular_disabled, ambient_light_disabled;
uniform vec3 size;
uniform vec2 lean = vec2(0.0);   // the slope it lies on
uniform float dip = 0.0;         // ...and how far it reaches down past its own ground
uniform float base = 0.0;
uniform sampler3D puffs : filter_linear, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform float tile = 3.9;
uniform float most = 0.74;
uniform float thick = 1.9;
uniform vec3 seed;
uniform vec3 lit;
uniform vec3 shade;
uniform vec3 low;
global uniform vec3 cloud_sky;
const int STEPS = 6;
// Places are measured from the middle of the bank's own ground, level with the land (so a leaning one is worked out
// as a level one): y is the height over the ground.
varying flat vec3 eye;
varying vec3 to;
varying flat vec3 sunward;
varying float sunny;        // (from fragment() to light(): how much of the sun gets to it past the other puffs)
varying flat float within;   // 1 with the camera inside the cloud, 0 from 1.2 m outside it

// A cheap sine (a parabola each way): the outline is asked for many times a dot
float wave(float x) {
	x = fract(x * 0.1591549) * 2.0 - 1.0;
	return -4.0 * x * (1.0 - abs(x));
}
// How far inside the bank's outline a spot is (metres; below 0 outside): a long low rounded heap, wavering along its
// length so a stretched one is a row of swells and not a sausage, lower toward its ends.
float body(vec3 p) {
	float s = p.x + seed.x * 7.0;
	float slow = wave(s * 0.83);
	float swell = 0.5 + 0.25 * slow + 0.25 * wave(s * 2.1 + seed.y);
	float r = size.z * 0.5;
	float tall = size.y * (0.86 + 0.14 * swell) * (1.0 - 0.38 * smoothstep(size.x * 0.5 - r * 1.3, size.x * 0.5, abs(p.x)));
	vec3 q = vec3(max(abs(p.x) - max(size.x * 0.5 - r, 0.0), 0.0), max(p.y, 0.0) * r / tall, p.z - 0.10 * r * slow);
	float plan = dot(q.xz, q.xz);
	float up = q.y * q.y;
	return (r - 0.5 * (sqrt(plan + up) + sqrt(sqrt(plan * plan + up * up)))) * min(tall / r, 1.0);   // (fuller shoulders than an ellipse)
}
// How the puffs swell round a spot, for their shading
float swelling(vec3 p) {
	vec2 raw = textureLod(puffs, (p + seed * 3.0) / tile, 0.0).rg;
	return body(p) * 0.6 + raw.r * 0.9 + raw.g * 0.22;
}
// How thick the cloud is at a spot, 0..1: the outline eaten into between the puffs.
float cloud(vec3 p, float b, out vec2 raw) {
	raw = textureLod(puffs, (p + seed * 3.0) / tile, 0.0).rg;
	float eat = min(min(size.y, size.z) * 0.30, 0.95);
	return smoothstep(0.0, 0.18, b - (0.95 - smoothstep(0.12, 0.88, raw.r * 0.72 + raw.g * 0.28)) * eat);
}

void vertex() {
	vec3 e = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 v = VERTEX - e;
	e.y -= base + dot(lean, e.xz);
	v.y -= dot(lean, v.xz);
	eye = e;
	to = v;
	sunward = normalize(transpose(mat3(MODEL_MATRIX)) * vec3(0.32, 0.77, 0.55));   // (graphics.gd's sun by day; near enough at dusk)
	within = 1.0 - smoothstep(0.0, 1.2, -body(eye));
}

void fragment() {
	// (`to` runs to the box's far side: t counts metres along the real line of sight)
	float reach = length(VERTEX);
	vec3 dir = to / reach;
	vec3 inv = 1.0 / (dir + vec3(equal(dir, vec3(0.0))) * 1e-5);
	vec3 half_ = vec3(size.x * 0.5, 0.0, size.z * 0.5);
	vec3 a = (vec3(-half_.x, -dip, -half_.z) - eye) * inv;
	vec3 b = (vec3(half_.x, size.y, half_.z) - eye) * inv;
	vec3 lo = min(a, b);
	vec3 hi = max(a, b);
	float t0 = max(max(lo.x, max(lo.y, lo.z)), 0.6);   // (the first half metre is always clear)
	float t1 = min(hi.x, min(hi.y, hi.z));
	// ...as far as whatever solid thing is in the way
	float raw_d = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 sv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw_d, 1.0);
	t1 = min(t1, length(sv.xyz / sv.w));
	// ...and only where the round heap can be (an ellipse a little outside it, all along its run)
	vec2 o = vec2(eye.y / size.y, eye.z / half_.z);
	vec2 d = vec2(dir.y / size.y, dir.z / half_.z);
	float qa = dot(d, d) + 1e-9;
	float qb = dot(o, d);
	float disc = qb * qb - qa * (dot(o, o) - 1.32);
	if (disc <= 0.0) { t1 = t0; }
	disc = sqrt(max(disc, 0.0));
	if (eye.y + dir.y * t1 >= 0.0) { t1 = min(t1, (-qb + disc) / qa); }
	if (eye.y + dir.y * t0 >= 0.0) { t0 = max(t0, (-qb - disc) / qa); }

	// a different start for each dot of the screen, so the steps don't show as layers; short steps first, long ones after.
	// Dots are worked out four at a time (2 x 2), each of the four a quarter step on, and then share what they found: as
	// good as four times the steps
	vec2 dot_ = floor(FRAGCOORD.xy);
	vec2 odd = mod(dot_, 2.0);
	float jit = fract(52.9829189 * fract(dot(floor(dot_ * 0.5), vec2(0.06711056, 0.00583715))) + odd.x * 0.5 + abs(odd.x - odd.y) * 0.25);
	float span = clamp(t1 - t0, 0.0, 6.5);
	float left = 1.0;       // how much of what is behind still shows
	vec3 sum = vec3(0.0);
	for (int i = 0; i < STEPS; i++) {
		float k = (float(i) + jit) / float(STEPS);
		float t = t0 + span * k * (0.55 + 0.45 * k);
		float dt = span * (0.55 + 0.9 * k) / float(STEPS);
		vec3 p = eye + dir * t;
		float in_by = body(p);
		if (in_by <= 0.0) { continue; }
		vec2 raw;
		float x = cloud(p, in_by, raw) * smoothstep(0.5, 4.0, t) * thick * dt;   // (clear round the camera)
		if (x <= 0.001) { continue; }
		float gone = 1.0 - 1.0 / (1.0 + x + 0.5 * x * x);
		// folds between the puffs and the underside are darker
		float open = clamp(smoothstep(0.2, 0.8, raw.r) * 0.5 + p.y / size.y * 0.7, 0.0, 1.0);
		sum += vec3(open, t, 1.0) * gone * left;
		left *= 1.0 - gone;
		if (left < 0.03) { break; }
	}
	vec4 found = vec4(sum, 1.0 - left);
	found += dFdx(found) * (0.5 - odd.x);
	found += dFdy(found) * (0.5 - odd.y) * sign(dFdy(FRAGCOORD.y));   // (which way round dFdy counts differs between renderers)
	sum = found.rgb;
	float got = clamp(found.a, 0.0, 1.0);
	if (got < 0.004 || sum.z < 0.001) { discard; }
	float open = sum.x / sum.z;
	float mean = sum.y / sum.z;
	// which way the puff we mostly see faces: from the cloud's thickness round that spot
	vec3 p = eye + dir * mean;
	float close = within * (1.0 - smoothstep(3.0, 9.0, mean));
	vec3 n = vec3(0.0, 1.0, 0.0);
	float self = 0.2;       // the puffs between this spot and the sun shade it
	if (close < 0.95) {
		const float e = 0.30;
		vec3 g = vec3(swelling(p + vec3(e, 0.0, 0.0)), swelling(p + vec3(0.0, e, 0.0)), swelling(p + vec3(0.0, 0.0, e))) - swelling(p);
		// (never facing away: a line of sight through a thin veil ends up in the hollow behind it, and its far side showed
		// as a dark hole; leaning a little up and toward you, so a fold is a soft shade. And inside only soft light: no
		// blotches sliding over the view of somebody walking)
		vec3 face = normalize(-g + vec3(0.0, 0.02, 0.0));
		face -= dir * max(dot(face, dir) + 0.1, 0.0);
		n = normalize(mix(normalize(face + vec3(0.0, 0.30, 0.0) - dir * 0.45), n, close * 0.85));
		vec3 sp = p + sunward * 0.42;
		vec2 r0;
		float sb = body(sp);
		self = mix(sb > 0.0 ? cloud(sp, sb, r0) * 0.38 : 0.0, 0.2, close);
	}
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	LIGHT_VERTEX = normalize(VERTEX) * mean;
	vec3 col = mix(low, shade, mix(smoothstep(0.05, 0.7, open), 0.9, close * 0.8));
	ALBEDO = col;
	EMISSION = ALBEDO * cloud_sky;
	ALPHA = got * most;
	sunny = 1.0 - self;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float w = clamp(dot(NORMAL, LIGHT) * 0.6 + 0.4, 0.0, 1.0) * sunny;
	// light also comes through the thin parts toward you when the sun is behind the cloud
	float through = pow(clamp(dot(-VIEW, LIGHT), 0.0, 1.0), 4.0) * 0.3 * (1.0 - ALPHA * 0.6);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (w * lit / max(ALBEDO, vec3(0.05)) * 0.98 + through) / PI;
}
"""
