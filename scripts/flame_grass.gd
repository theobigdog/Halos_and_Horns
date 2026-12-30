# Flame-grass (finish review 160, and Ted, Dec 23: "The quality of the orange stuff on the ground is not very good"): dry grass
# that has been burning for years. Kinds flame_grass (a patch) and flame_grass_strip; ash_stone.gd is the way in.
#   Blades   curved, creased blades: charred at the foot, red where they catch, gold and glowing at the tip and along their
#            edges; about a quarter have burnt out and keep only an ember at the point. A slow draught runs over the island
#            (one field of noise in world space) and everything it touches flares up, so patches answer each other
#   Mat      the scorched ground under them, ragged at its edge, embers alive in its cracks
#   Fire     low see-through flames standing in it, and sparks that let go of the tips and rise: all in the shader (no
#            particles, no random numbers of the game's own)
# Walked through, and it hides nobody. The same on every quality. Every number is a first guess.
extends RefCounted

const Rock = preload("res://scripts/ash_rock.gd")

const LOOKS := ["Orange", "Deep ember", "Gold-tipped"]
# as seen: where a blade catches, its body, its tip, the hottest points; then how bright
const COLORS := [
	[Color("#8f1f0a"), Color("#f0501a"), Color("#ff9a34"), Color("#ffd77a"), 1.0],
	[Color("#6d140a"), Color("#c63a16"), Color("#f2662a"), Color("#ffb060"), 0.8],
	[Color("#a13a0c"), Color("#f77f22"), Color("#ffbd48"), Color("#ffeaa0"), 1.08],
]
const BLADES := 290              # in a patch
const BLADES_STRIP := 330
const ROOT := 0.09               # how far below its own floor it goes on (it lies on paving, on lava, on ash: never floating)
const BLADE_W := 0.028           # a blade's width at its widest
const TALL := 0.345              # the tallest
const FLAMES := 9                # see-through flames in a patch
const FLAMES_STRIP := 12
const SPARKS := 12

static var _mats := {}
static var _shaders := {}
static var _meshes := {}


static func make(strip: bool, look: int, size: Vector3) -> Node3D:
	var root := Node3D.new()
	for part: String in ["Blades", "Mat", "Fire"]:
		var mi := MeshInstance3D.new()
		mi.name = part
		mi.mesh = mesh(part, strip, size)
		mi.material_override = material(part, look)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.extra_cull_margin = 0.15
		mi.set_meta("no_grime", true)
		mi.set_meta("no_collide", true)
		if part == "Fire":
			mi.set_meta("cards", true)
			mi.visibility_range_end = 45.0
			mi.visibility_range_end_margin = 5.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		root.add_child(mi)
	return root


static func materials() -> Array:
	return ["Blades", "Mat", "Fire"].map(func(p: String) -> Material: return material(p, 0))


static func material(part: String, look := 0) -> ShaderMaterial:
	var key := "%s%d" % [part, look]
	if _mats.has(key):
		return _mats[key]
	if not _shaders.has(part):
		var s: Shader = load("res://scripts/shader_ahead.gd").of({"Blades": BLADE_SHADER, "Mat": MAT_SHADER, "Fire": FIRE_SHADER}[part])
		_shaders[part] = s
	var m := ShaderMaterial.new()
	m.shader = _shaders[part]
	var c: Array = COLORS[clampi(look, 0, COLORS.size() - 1)]
	for i in 4:
		m.set_shader_parameter(["catching", "body", "tip", "gold"][i], c[i])
	m.set_shader_parameter("bright", c[4])
	if part == "Mat":
		m.set_shader_parameter("grain", Rock.texture("grain"))
	_mats[key] = m
	return m


static func mesh(part: String, strip: bool, size: Vector3) -> ArrayMesh:
	var key := "%s%s" % [part, strip]
	if not _meshes.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = (909 if strip else 808) + part.length() * 31
		match part:
			"Blades": _meshes[key] = _blades(strip, size, rng)
			"Mat": _meshes[key] = _mat(strip, size, rng)
			_: _meshes[key] = _fire(strip, size, rng)
	return _meshes[key]


# Where the i-th of n things stands: an oval filled evenly, or a long strip. [place, how near the edge 0..1]
static func _place(i: int, n: int, strip: bool, size: Vector3, rng: RandomNumberGenerator, fill := 0.92) -> Array:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	if strip:
		var u := (fposmod(i * 0.618034, 1.0) * 2.0 - 1.0) * fill + rng.randf_range(-0.02, 0.02)
		var w := (fposmod(i * 0.754878, 1.0) * 2.0 - 1.0) * fill * (1.0 - 0.25 * pow(absf(u), 6.0))
		return [Vector3(u * hx, 0, w * hz), maxf(absf(w), pow(absf(u), 4.0))]
	var a := i * 2.399963 + rng.randf_range(-0.25, 0.25)
	var r := sqrt((i + 0.5) / n) * fill
	return [Vector3(cos(a) * r * hx, 0, sin(a) * r * hz), r]


# COLOR: r its own number, g how much of it still burns (0 burnt out), b how far up its blade; UV: across (-1..1), how far up.
static func _blades(strip: bool, size: Vector3, rng: RandomNumberGenerator) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var mid := PackedInt32Array()
	var far := PackedInt32Array()
	var count := BLADES_STRIP if strip else BLADES
	for i in count:
		var pl := _place(i, count, strip, size, rng)
		var foot: Vector3 = pl[0]
		var e: float = pl[1]
		var tall := TALL * lerpf(1.0, 0.5, e * e) * (rng.randf_range(0.55, 1.0) if i % 5 < 3 else rng.randf_range(0.28, 0.5))
		var w := BLADE_W * rng.randf_range(0.65, 1.15) * 0.5
		var yaw := rng.randf() * TAU
		var side := Vector3(cos(yaw), 0, sin(yaw))
		var front := Vector3(-side.z, 0, side.x)
		var bow := tall * rng.randf_range(0.1, 0.62)            # how far over it hangs
		var out := foot.normalized() * tall * 0.22 * e
		var twist := rng.randf_range(-0.5, 0.5)
		var burns := 0.0 if rng.randf() < 0.24 else rng.randf_range(0.65, 1.0)
		var own := rng.randf()
		var at := v.size()
		for h: float in [0.0, 0.36, 0.72]:
			var p := foot + Vector3(0, tall * (h - 0.16 * h * h * h * bow / tall), 0) + front * bow * h * h + out * h
			var s := side.rotated(Vector3.UP, twist * h)
			if h == 0.0:
				p.y -= ROOT
			var ww: float = w * [0.75, 1.0, 0.62][int(h / 0.36 + 0.5)]
			var up := (Vector3.UP * 0.55 + front * -1.0).normalized()
			for x: float in [-1.0, 0.0, 1.0]:
				v.append(p + s * ww * x + front * (0.0 if x == 0.0 else ww * 0.55))      # (creased down the middle)
				n.append((up + s * x * 0.6 + Vector3.UP * 0.5).normalized())
				c.append(Color(own, burns, h))
				uv.append(Vector2(x, h))
		v.append(foot + Vector3(0, tall * (1.0 - 0.16 * bow / tall), 0) + front * bow + out)
		n.append((Vector3.UP * 0.6 - front).normalized())
		c.append(Color(own, burns, 1.0))
		uv.append(Vector2(0.0, 1.0))
		for r in 2:
			for x in 2:
				var q := at + r * 3 + x
				idx.append_array([q, q + 1, q + 4, q, q + 4, q + 3])
		idx.append_array([at + 6, at + 7, at + 9, at + 7, at + 8, at + 9])
		mid.append_array([at, at + 2, at + 5, at, at + 5, at + 3, at + 3, at + 5, at + 9])
		if i % 5 < 3:       # (from far off fewer of them, each one triangle)
			far.append_array([at, at + 2, at + 9])
	return _surface(v, n, c, uv, idx, {0.012: mid, 0.05: far})


# The scorched ground: a low ragged heap. COLOR.r: its own number; UV: metres; COLOR.b: how near its edge
static func _mat(strip: bool, size: Vector3, rng: RandomNumberGenerator) -> ArrayMesh:
	var v := PackedVector3Array([Vector3(0, 0.034, 0)])
	var n := PackedVector3Array([Vector3.UP])
	var c := PackedColorArray([Color(0, 0, 0)])
	var idx := PackedInt32Array()
	var k := 30 if strip else 22
	for ring in 4:
		for i in k:
			var a := i * TAU / k
			var e := Vector2(cos(a), sin(a))
			if strip:
				e /= pow(pow(absf(e.x), 4.0) + pow(absf(e.y), 4.0), 0.25)
			var r: float = float([0.42, 0.74, 0.92, 1.0][ring]) * (rng.randf_range(0.93, 1.0) if ring != 2 else rng.randf_range(0.88, 1.0))
			v.append(Vector3(e.x * size.x * 0.5 * r, [0.036, 0.024, -0.012, -ROOT][ring] + (rng.randf_range(-0.007, 0.010) if ring < 3 else 0.0), e.y * size.z * 0.5 * r))
			n.append((Vector3.UP + Vector3(e.x, 0, e.y) * [0.12, 0.2, 0.5, 0.8][ring]).normalized())
			c.append(Color(rng.randf(), 0, [0.35, 0.65, 0.88, 1.0][ring]))
	for i in k:
		var j := (i + 1) % k
		idx.append_array([0, 1 + i, 1 + j])
		for ring in 3:
			var a := 1 + ring * k
			idx.append_array([a + i, a + k + i, a + k + j, a + i, a + k + j, a + j])
	var uv := PackedVector2Array()
	for p in v:
		uv.append(Vector2(p.x, p.z))
	return _surface(v, n, c, uv, idx, {})


# Flames and sparks: cards turned to whoever looks, about the upright. The middle of each is its corner's place; UV: across and
# up the card; COLOR: r its own number, g 1 a spark, b how wide (m), a how tall (m).
static func _fire(strip: bool, size: Vector3, rng: RandomNumberGenerator) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var flames := FLAMES_STRIP if strip else FLAMES
	for i in flames + SPARKS:
		var spark := i >= flames
		var pl := _place(i - flames if spark else i, SPARKS if spark else flames, strip, size, rng, 0.8)
		var foot: Vector3 = pl[0]
		var e: float = pl[1]
		var tall := 0.016 if spark else lerpf(0.36, 0.2, e) * rng.randf_range(0.8, 1.0)
		var wide := 0.012 if spark else tall * rng.randf_range(0.5, 0.75)
		foot.y = rng.randf_range(0.1, 0.24) if spark else 0.012
		var own := rng.randf()
		var at := v.size()
		for q: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(foot)
			n.append(Vector3.UP)
			c.append(Color(own, 1.0 if spark else 0.0, wide, tall))
			uv.append(q)
		idx.append_array([at, at + 1, at + 2, at, at + 2, at + 3])
	var m := _surface(v, n, c, uv, idx, {})
	m.custom_aabb = AABB(Vector3(-size.x * 0.5, 0, -size.z * 0.5), Vector3(size.x, size.y, size.z))
	return m


static func _surface(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array, idx: PackedInt32Array, lods: Dictionary) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
	return m


# ---------------------------------------------------------------- shaders

const NOISE := """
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
// the draught that fans it, 0..1: slow gusts wandering over the ground
float draught(vec2 at) {
	float a = n3(vec3(at * 0.55 + vec2(TIME * 0.32, TIME * 0.11), TIME * 0.16));
	float b = n3(vec3(at * 2.1 + vec2(TIME * 0.6, 0.0), 9.0 + TIME * 0.4));
	return smoothstep(0.22, 0.85, a * 0.72 + b * 0.28);
}
"""

const LOOK := """
uniform vec3 catching : source_color;
uniform vec3 body : source_color;
uniform vec3 tip : source_color;
uniform vec3 gold : source_color;
uniform float bright = 1.0;
// cold and black .. red .. orange .. gold
vec3 burning(float heat) {
	vec3 c = catching * smoothstep(0.0, 0.3, heat);
	c = mix(c, body, smoothstep(0.22, 0.52, heat));
	c = mix(c, tip, smoothstep(0.52, 0.80, heat));
	return mix(c, gold, smoothstep(0.80, 1.05, heat)) * (0.5 + 1.5 * heat);
}
"""

const BLADE_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
""" + LOOK + NOISE + """
varying float fanned;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float up = UV.y * UV.y;
	fanned = draught(w.xz);
	float t = TIME * 1.1;
	vec2 sway = vec2(n3(vec3(w.xz * 1.4, t)), n3(vec3(w.zx * 1.4 + 7.0, t))) - 0.5;
	vec2 own = vec2(sin(t * 2.3 + COLOR.r * 40.0), cos(t * 1.9 + COLOR.r * 63.0));
	w.xz += (sway * (0.06 + 0.12 * fanned) + own * 0.007) * up;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	float h = UV.y;
	float edge = smoothstep(0.25, 1.0, abs(UV.x));
	float alive = COLOR.g;
	// what is left of it: black at the foot, ashen where it has burnt out
	vec3 dead = mix(vec3(0.018, 0.012, 0.010), vec3(0.075, 0.062, 0.055), smoothstep(0.2, 0.9, h) * (0.35 + 0.65 * (1.0 - alive)));
	float heat = smoothstep(0.10, 0.92, h) * (0.54 + 0.30 * fanned + 0.22 * fract(COLOR.r * 7.0)) + edge * 0.18 * smoothstep(0.12, 0.4, h);
	heat *= step(0.01, alive) * (0.55 + 0.45 * alive);
	// a burnt one: only its point, and that comes and goes
	float point = smoothstep(0.80, 0.97, h) * (0.45 + 0.6 * fanned) * (0.7 + 0.3 * sin(TIME * 1.7 + COLOR.r * 90.0));
	heat = max(heat, point * step(alive, 0.01));
	ALBEDO = dead;
	ROUGHNESS = 1.0;
	EMISSION = burning(heat) * bright;
}
"""

const MAT_SHADER := """
shader_type spatial;
render_mode cull_back, specular_disabled;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
""" + LOOK + NOISE + """
varying vec3 wp;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// (two patches laid over each other never lie in one plane)
	w.y += (n3(vec3(w.xz * 3.0, MODEL_MATRIX[3].x * 1.7 + MODEL_MATRIX[3].z * 2.3)) * 0.02 + 0.004);
	wp = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	vec4 g = texture(grain, wp.xz * 0.9);
	vec4 g2 = texture(grain, wp.xz * 2.7 + 0.3);
	float a = n3(vec3(wp.xz * 5.0, 1.0));
	float b = n3(vec3(wp.xz * 19.0, 5.0));
	float d = n3(vec3(wp.xz * 47.0, 8.0));
	if (COLOR.b > 0.58 + 0.22 * a + 0.30 * b + 0.26 * d) {
		discard;       // (it goes to crumbs at its edge)
	}
	// charred clods with ash caught between them, embers alive in the deepest cracks
	float clod = g.a * 0.65 + g2.a * 0.35;
	float crack = 1.0 - smoothstep(0.02, 0.17, abs(n3(vec3(wp.xz * 8.0 + (a - 0.5) * 1.4, 21.0)) - 0.5) + (clod - 0.30) * 0.35);
	float vein = smoothstep(0.34, 0.12, g2.a);
	float fan = draught(wp.xz);
	float heat = max(crack, vein * 0.8) * (0.46 + 0.56 * fan) * smoothstep(0.98, 0.45, COLOR.b) * smoothstep(0.22, 0.6, a + 0.15);
	vec3 c = mix(vec3(0.006, 0.005, 0.004), vec3(0.036, 0.028, 0.025), smoothstep(0.2, 0.85, clod));
	c = mix(c, vec3(0.14, 0.125, 0.118), smoothstep(0.62, 0.95, b * 0.45 + g.b * 0.65) * 0.45);
	ALBEDO = c * (0.55 + 0.9 * g2.b);
	ROUGHNESS = 1.0;
	EMISSION = burning(heat * 1.05) * bright;
}
"""

const FIRE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_premul_alpha;
""" + LOOK + NOISE + """
varying float fanned;
varying float life;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = length(MODEL_MATRIX[1].xyz);
	fanned = draught(w.xz);
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	life = 0.0;
	if (COLOR.g > 0.5) {
		// a spark lets go of a tip, rises, wanders and goes out
		float t = TIME * (0.16 + 0.12 * COLOR.r) + COLOR.r * 17.0;
		life = fract(t);
		float n = floor(t) + COLOR.r * 100.0;
		vec2 off = vec2(sin(n * 12.9), sin(n * 7.7)) * 0.3;
		w.xz += (off + vec2(sin(life * 7.0 + n), cos(life * 6.0 + n)) * 0.07 * life) * s;
		w.y += life * (0.45 + 0.5 * COLOR.r) * s;
		w += (right * UV.x + INV_VIEW_MATRIX[1].xyz * (UV.y * 2.0 - 1.0)) * COLOR.b * 0.5 * s;
	} else {
		float tall = COLOR.a * (0.55 + 0.45 * fanned) * (0.9 + 0.1 * sin(TIME * 5.0 + COLOR.r * 50.0));
		w += right * UV.x * COLOR.b * 0.5 * s;
		w.y += UV.y * tall * s;
		w.xz += (vec2(n3(vec3(w.xz * 1.4, TIME * 1.1)), n3(vec3(w.zx * 1.4 + 7.0, TIME * 1.1))) - 0.5) * 0.16 * UV.y * UV.y * s;
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	if (COLOR.g > 0.5) {
		float r = length(vec2(UV.x, UV.y * 2.0 - 1.0));
		float a = smoothstep(1.0, 0.2, r) * smoothstep(0.0, 0.08, life) * (1.0 - smoothstep(0.45, 1.0, life));
		ALBEDO = mix(body, gold, 0.5) * 2.4 * a * bright;
		ALPHA = a * 0.6;
	} else {
		// a tongue: wide at the foot, licked thin by noise that runs up it
		float t = TIME * 1.35 + COLOR.r * 31.0;
		float n = n3(vec3(UV.x * 1.7 + COLOR.r * 20.0, UV.y * 2.6 - t, t * 0.3)) * 0.65 + n3(vec3(UV.x * 4.1, UV.y * 6.0 - t * 1.9, 4.0 + COLOR.r * 9.0)) * 0.35;
		float wide = pow(max(1.0 - UV.y, 0.0), 0.8) * sqrt(smoothstep(-0.05, 0.42, UV.y)) * 0.92;       // (a drop, not a cone)
		float x = abs(UV.x + (n - 0.5) * 0.9 * UV.y);
		float body_ = smoothstep(wide, wide * 0.2, x + (n - 0.42) * 0.75 * (0.3 + UV.y));
		float a = body_ * smoothstep(0.02, 0.36, UV.y) * smoothstep(1.0, 0.72, UV.y) * (0.45 + 0.55 * fanned);
		float hot = clamp(body_ * (1.15 - UV.y) , 0.0, 1.0);
		ALBEDO = mix(body, mix(tip, gold, smoothstep(0.55, 1.0, hot)), smoothstep(0.15, 0.6, hot)) * 1.35 * a * bright;
		ALPHA = a * 0.38;
	}
}
"""
