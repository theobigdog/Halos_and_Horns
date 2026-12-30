# The Hatred Neutralizer's looks and sounds (Dec 14; an angel skill, skills.gd "neutralize", decided in main._neutralize).
#
# beam():   the angel's pulse, about 0.75 s: pale silver-blue rings of light rolling down the crosshair line and
#           widening as they go, a soft streak along it, and droplets of light left hanging in the air behind the
#           front, drifting out and down like a spray of holy water. A whoosh-hiss and a cool glassy chord.
# quench(): on each demon (or minion, or practice bot: they look the same) it washed over, about 1.1 s: a ring of
#           light pouring down over it, steam boiling off, the last red embers of its Hatred spiralling up and
#           cooling to grey ash, a cool ripple on the ground. A sizzle and a dying groan.
#
# Each is ONE MultiMesh of quads moved and drawn by one shader (no particles, no instance uniforms, no script per
# frame: a tween runs the material's `age` from 0 to 1, then the node frees itself). Nothing goes over the glow
# threshold and nothing pulses: each piece fades in and out once. Instance data: INSTANCE_CUSTOM = (kind, random,
# random, place in its group 0..1), from fixed-seed RNGs (never the global one). Its two sounds are files (sfx.gd).
extends RefCounted

const Sfx = preload("res://scripts/sfx.gd")
const Skills = preload("res://scripts/skills.gd")

const BEAM_LIFE := 0.75
const QUENCH_LIFE := 1.1
# kinds (INSTANCE_CUSTOM.r): 0 beam ring, 1 droplet, 2 streak, 3 steam, 4 ember, 5 ground ripple, 6 pouring ring
# pieces per graphics quality (low, medium, high)
const RINGS := [4, 5, 6]
const DROPS := [14, 24, 34]
const STEAM := [5, 8, 10]
const EMBERS := [6, 10, 14]

static var _shader: Shader
static var _mms := {}


const SHADER := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled,
		specular_disabled, skip_vertex_transform;

uniform float age = 0.0;
uniform float blen = 10.0;    // the beam: how far it reaches (m)...
uniform float wid = 1.5;     // ...and how wide (m, from the line)
uniform float h = 1.0;       // the quench: how tall the thing it caught is
uniform float w = 0.8;       // ...and how wide
uniform float dark = 0.0;    // Lamp.darkness: the steam dims at night (the light keeps its own)
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

varying vec2 q;
varying float vk;
varying float vs;
varying float va;
varying float vlt;
varying float vheat;

uint ih(uint x) {
	x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u;
	return x;
}
float h1(ivec2 p, uint s) {
	return float(ih(uint(p.x) * 1597u ^ ih(uint(p.y) * 3571u + s)) & 65535u) / 65535.0;
}
float vn2(vec2 p, uint s) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i, s), h1(i + ivec2(1, 0), s), f.x), mix(h1(i + ivec2(0, 1), s), h1(i + ivec2(1, 1), s), f.x), f.y);
}
float eout(float x) { x = clamp(x, 0.0, 1.0); return 1.0 - (1.0 - x) * (1.0 - x) * (1.0 - x); }
float band(float r, float at, float half_w, float aa) { return 1.0 - smoothstep(half_w, half_w + aa, abs(r - at)); }
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }   // colours are written as seen

void vertex() {
	int k = int(INSTANCE_CUSTOM.r + 0.5);
	float s1 = INSTANCE_CUSTOM.g;
	float s2 = INSTANCE_CUSTOM.b;
	float f = INSTANCE_CUSTOM.a;
	q = VERTEX.xy * 2.0;
	vk = float(k);
	vs = s1 * 61.0 + s2 * 13.0;
	float a = 0.0;
	float lt = 0.0;
	float heat = 0.0;
	if (k == 0) {
		// a ring rolling down the beam, facing along it, widening as it goes
		float st = f * 0.22;
		lt = clamp((age - st) / 0.62, 0.0, 1.0);
		float e = eout(lt);
		float z = -mix(0.8, blen, e);
		float size = wid * mix(0.6, 2.1, e);
		a = step(st, age) * smoothstep(0.0, 0.14, lt) * (1.0 - smoothstep(0.45, 1.0, lt));
		VERTEX = (MODELVIEW_MATRIX * vec4(q * 0.5 * size, z, 1.0)).xyz;
	} else if (k == 1) {
		// a droplet of light, left hanging where the front passed; drifts out and sinks
		float along = mix(0.08, 1.0, s1);
		float st = 0.6 * (1.0 - pow(max(1.0 - along, 0.0), 1.0 / 3.0));   // (when the first ring's front gets there)
		lt = clamp((age - st) / 0.55, 0.0, 1.0);
		float ang = s2 * TAU;
		float rad = wid * mix(0.55, 1.0, along) * sqrt(fract(s1 * 7.31 + s2 * 3.7));
		vec3 out_dir = vec3(cos(ang), sin(ang), 0.0);
		vec3 c = out_dir * rad + vec3(0.0, 0.0, -blen * along) + out_dir * 0.3 * eout(lt);
		vec3 cv = (MODELVIEW_MATRIX * vec4(c, 1.0)).xyz;
		cv += (VIEW_MATRIX * vec4(0.0, -0.5 * lt * lt, 0.0, 0.0)).xyz;   // (sinking: world down, however the beam points)
		float size = (0.05 + 0.06 * fract(s2 * 5.3)) * (1.0 - 0.45 * lt);
		a = step(st, age) * smoothstep(0.0, 0.12, lt) * (1.0 - smoothstep(0.3, 1.0, lt));
		VERTEX = cv + vec3(q * 0.5 * size, 0.0);
	} else if (k == 2) {
		// a soft streak along the line, drawn out with the front (turned to face us round its own length)
		float front = eout(clamp(age / 0.45, 0.0, 1.0));
		vec3 p0 = (MODELVIEW_MATRIX * vec4(0.0, 0.0, -0.6, 1.0)).xyz;
		vec3 p1 = (MODELVIEW_MATRIX * vec4(0.0, 0.0, -max(blen * front, 0.7), 1.0)).xyz;
		vec3 ax = p1 - p0;
		vec3 pm = 0.5 * (p0 + p1);
		vec3 cr = cross(ax, pm);
		float cl = length(cr);
		vec3 side = cl > 1e-6 ? cr / cl : vec3(1.0, 0.0, 0.0);
		float edge_on = cl / max(length(ax) * length(pm), 1e-6);   // (looking straight down it: nothing to draw)
		float t = q.y * 0.5 + 0.5;
		lt = t;
		VERTEX = mix(p0, p1, t) + side * q.x * 0.5 * wid * 0.32 * mix(0.6, 1.0, t);
		a = smoothstep(0.0, 0.1, age) * (1.0 - smoothstep(0.3, 1.0, age)) * smoothstep(0.08, 0.35, edge_on);
	} else if (k == 3) {
		// steam boiling off: pale puffs rising and spreading
		float st = f * 0.25;
		lt = clamp((age - st) / (1.0 - st), 0.0, 1.0);
		float e = eout(lt);
		float ang = s2 * TAU + e * 1.3;
		float r = w * (0.22 + 0.45 * e);
		vec3 c = vec3(cos(ang) * r, h * mix(0.35, 0.95, s1) + (0.45 + 0.6 * s1) * e, sin(ang) * r);
		float size = w * (0.45 + 0.65 * e);
		a = step(st, age) * smoothstep(0.0, 0.1, lt) * (1.0 - smoothstep(0.3, 1.0, lt)) * 0.8;
		VERTEX = (MODELVIEW_MATRIX * vec4(c, 1.0)).xyz + vec3(q * 0.5 * size, 0.0);
	} else if (k == 4) {
		// the last embers of its Hatred, spiralling up out of it and cooling to ash
		float st = 0.03 + f * 0.2;
		lt = clamp((age - st) / 0.8, 0.0, 1.0);
		float ang = s2 * TAU + lt * 3.2;
		float r = w * (0.3 + 0.25 * s1) * (1.0 - 0.35 * lt);
		vec3 c = vec3(cos(ang) * r, h * (0.2 + 0.6 * s1) + 1.1 * eout(lt), sin(ang) * r);
		float size = 0.055 * (1.0 - 0.35 * lt);
		a = step(st, age) * smoothstep(0.0, 0.06, lt) * (1.0 - smoothstep(0.55, 1.0, lt));
		heat = 1.0 - smoothstep(0.0, 0.6, lt);
		VERTEX = (MODELVIEW_MATRIX * vec4(c, 1.0)).xyz + vec3(q * 0.5 * size, 0.0);
	} else if (k == 5) {
		// a cool ripple spreading over the ground
		lt = clamp(age / 0.9, 0.0, 1.0);
		float size = w * mix(0.9, 3.4, eout(lt));
		a = smoothstep(0.0, 0.08, lt) * (1.0 - smoothstep(0.25, 1.0, lt));
		VERTEX = (MODELVIEW_MATRIX * vec4(vec3(q.x, 0.0, q.y) * 0.5 * size + vec3(0.0, 0.04, 0.0), 1.0)).xyz;
	} else {
		// a ring of light pouring down over it, head to foot
		lt = clamp(age / 0.6, 0.0, 1.0);
		float y = (h + 0.35) * (1.0 - eout(lt)) + 0.05;
		float size = w * 1.3;
		a = smoothstep(0.0, 0.12, lt) * (1.0 - smoothstep(0.55, 1.0, lt));
		VERTEX = (MODELVIEW_MATRIX * vec4(vec3(q.x, 0.0, q.y) * 0.5 * size + vec3(0.0, y, 0.0), 1.0)).xyz;
	}
	va = a;
	vlt = lt;
	vheat = heat;
	if (a <= 0.001) {
		VERTEX = vec3(0.0, 0.0, 1000.0);   // gone: behind the camera, nothing to draw
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}

float soft_edge(vec2 suv, float dtex, vec3 vtx, mat4 ip, float dist) {
	vec4 v = ip * vec4(suv * 2.0 - 1.0, dtex, 1.0);
	return clamp((vtx.z - v.z / v.w) / dist, 0.0, 1.0);
}

void fragment() {
	int k = int(vk + 0.5);
	float r = length(q);
	float aa = max(fwidth(r) * 1.2, 0.01);
	vec3 col = vec3(0.0);   // linear, premultiplied
	float cover = 0.0;
	if (k == 0 || k == 5 || k == 6) {
		// rings: a silver-blue rim, a fainter gold line inside it, beads of light round the rim, a faint haze in the middle
		float rim = band(r, 0.86, 0.025, aa);
		float gold = band(r, 0.76, 0.012, aa) * (k == 5 ? 0.0 : 1.0);
		float ang = atan(q.y, q.x) / TAU + 0.5 + fract(vs * 0.37);
		float bead_u = fract(ang * 12.0) - 0.5;
		float beads = (1.0 - smoothstep(0.05, 0.05 + aa * 1.5, length(vec2(bead_u * 0.45, r - 0.86)))) * (k == 0 ? 1.0 : 0.0);
		float haze = (1.0 - smoothstep(0.15, 0.88, r)) * (k == 5 ? 0.18 : 0.08);
		vec3 silver = vec3(0.78, 0.89, 1.0);
		vec3 c = lin(silver) * (rim * 0.75 + beads * 0.55 + haze) + lin(vec3(1.0, 0.88, 0.6)) * gold * 0.5;
		float m = clamp(rim + beads + gold + haze, 0.0, 1.0);
		col = c * va;
		cover = m * va * 0.08;
	} else if (k == 1 || k == 4) {
		float m = 1.0 - smoothstep(0.2, 1.0, r);
		float core = 1.0 - smoothstep(0.0, 0.45, r);
		vec3 c;
		if (k == 1) {
			c = mix(vec3(0.62, 0.8, 1.0), vec3(0.95, 0.98, 1.0), core);
			col = lin(c) * 0.8 * m * va;
		} else {
			vec3 hot = mix(vec3(1.0, 0.3, 0.06), vec3(1.0, 0.7, 0.35), core);
			vec3 ash = vec3(0.42, 0.42, 0.46) * mix(1.0, 0.5, dark);
			c = mix(ash, hot, vheat);
			col = lin(c) * 0.85 * m * va;
			cover = m * va * (1.0 - vheat) * 0.6;   // (grey ash covers, a hot ember only glows)
		}
	} else if (k == 2) {
		float prof = exp(-q.x * q.x * 7.0);
		float along = 1.0 - smoothstep(0.55, 1.0, vlt);
		col = lin(vec3(0.8, 0.9, 1.0)) * 0.35 * prof * along * va;
	} else {
		// steam: a soft lumpy puff, lit from above, thinning from the rim in as it goes
		float soft = soft_edge(SCREEN_UV, texture(depth_tex, SCREEN_UV).r, VERTEX, INV_PROJECTION_MATRIX, 0.25);
		float n = vn2(q * 2.2 + vec2(vs, vs * 0.7) + vec2(0.0, -vlt * 1.6), 5u);
		float n2 = vn2(q * 4.7 + vec2(vs * 1.3, 3.0), 9u);
		float rad = 0.68 + 0.2 * (n - 0.5) + 0.08 * (n2 - 0.5);
		float d = r - rad;
		float body = 1.0 - smoothstep(-0.3, 0.0, d);
		float eat = smoothstep((1.0 - va) - 0.25, (1.0 - va), n * 0.5 + n2 * 0.3 + 0.35 * (1.0 - r));
		vec2 bp = q / max(rad, 0.01);
		float nz = sqrt(max(0.0, 1.0 - min(dot(bp, bp), 1.0)));
		float lam = clamp(dot(normalize(vec3(bp, nz + 0.2)), normalize(vec3(-0.3, 0.8, 0.5))), 0.0, 1.0);
		vec3 sm = mix(vec3(0.6, 0.64, 0.7), vec3(0.93, 0.95, 0.98), smoothstep(0.0, 0.8, lam)) * mix(1.0, 0.5, dark);
		float a = clamp(body * eat * va * 0.55 * soft, 0.0, 1.0);
		col = lin(sm) * a;
		cover = a;
	}
	ALBEDO = col;
	ALPHA = clamp(cover, 0.0, 1.0);
}
"""


static func shader() -> Shader:
	if _shader == null:
		_shader = load("res://scripts/shader_ahead.gd").of(SHADER)
	return _shader


static func material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader()
	return m


# Every beam (or quench) shares the quads and their random numbers, one MultiMesh per graphics quality.
static func _multimesh(which: String, quality: int) -> MultiMesh:
	var key := "%s%d" % [which, quality]
	if _mms.has(key):
		return _mms[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 141226 if which == "beam" else 141227
	var rows := []   # [kind, place]
	if which == "beam":
		rows.append([2, 0.0])
		for i in DROPS[quality]:
			rows.append([1, float(i) / DROPS[quality]])
		for i in RINGS[quality]:
			rows.append([0, float(i) / RINGS[quality]])
	else:
		rows.append([5, 0.0])
		for i in STEAM[quality]:
			rows.append([3, float(i) / STEAM[quality]])
		for i in EMBERS[quality]:
			rows.append([4, float(i) / EMBERS[quality]])
		rows.append([6, 0.0])
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = rows.size()
	for i in rows.size():
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(float(rows[i][0]), rng.randf(), rng.randf(), rows[i][1]))
	_mms[key] = mm
	return mm


static func _darkness() -> float:
	var lamp = load("res://scripts/lamp.gd")
	return clampf(float(lamp.darkness), 0.0, 1.0) if lamp != null else 0.0


# (a delay starts `age` below 0: every piece waits hidden until it reaches 0)
static func _run(mmi: MultiMeshInstance3D, mat: ShaderMaterial, life: float, delay := 0.0) -> void:
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat.set_shader_parameter("age", -delay / life)
	var tw := mmi.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("age", v), -delay / life, 1.0, life + delay)
	tw.tween_callback(mmi.queue_free)


# How long the pulse's front takes to get `dist` metres down a beam `reach` long (the rings' ease-out, from 0.8 m).
static func front_delay(dist: float, reach: float) -> float:
	var a := clampf((dist - 0.8) / maxf(reach - 0.8, 0.1), 0.0, 1.0)
	return 0.62 * BEAM_LIFE * (1.0 - pow(1.0 - a, 1.0 / 3.0))   # (the first ring: 0.62 of the beam's life, eased out)


# The pulse, from `from` along `span` (its whole length), and its sound.
static func beam(parent: Node, from: Vector3, span: Vector3, quality := 1) -> MultiMeshInstance3D:
	if parent == null or not parent.is_inside_tree() or span.length() < 0.1:
		return null
	var L := clampf(span.length(), 0.5, 40.0)
	var aim := span / span.length()
	var up := Vector3.UP if absf(aim.y) < 0.98 else Vector3.FORWARD
	var mat := material()
	mat.set_shader_parameter("blen", L)
	mat.set_shader_parameter("wid", Skills.NEUTRALIZE_WIDTH)
	mat.set_shader_parameter("age", 0.0)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "NeutralizeBeam"
	mmi.multimesh = _multimesh("beam", clampi(quality, 0, 2))
	mmi.custom_aabb = AABB(Vector3(-4.0, -4.0, -L - 2.0), Vector3(8.0, 8.0, L + 3.0))
	parent.add_child(mmi)
	mmi.global_transform = Transform3D(Basis.looking_at(aim, up), from)
	_run(mmi, mat, BEAM_LIFE)
	_play(parent, cast_sound(), from + aim * 1.5, 10.0, 70.0, -2.0)
	return mmi


# What it caught, standing at `feet`, `height` tall; and its sound. `delay`: when the pulse gets there.
static func quench(parent: Node, feet: Vector3, height := 1.0, quality := 1, delay := 0.0) -> MultiMeshInstance3D:
	if parent == null or not parent.is_inside_tree():
		return null
	var hh := clampf(height, 0.3, 2.5)
	var mat := material()
	mat.set_shader_parameter("h", hh)
	mat.set_shader_parameter("w", clampf(0.55 + 0.3 * hh, 0.6, 1.3))
	mat.set_shader_parameter("dark", _darkness())
	mat.set_shader_parameter("age", 0.0)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "NeutralizeQuench"
	mmi.multimesh = _multimesh("quench", clampi(quality, 0, 2))
	mmi.custom_aabb = AABB(Vector3(-3.0, -0.5, -3.0), Vector3(6.0, hh + 3.5, 6.0))
	parent.add_child(mmi)
	mmi.global_transform = Transform3D(Basis.IDENTITY, feet)
	delay = clampf(delay, 0.0, 1.0)
	_run(mmi, mat, QUENCH_LIFE, delay)
	var at := feet + Vector3.UP * hh * 0.5
	if delay > 0.01:
		parent.get_tree().create_timer(delay).timeout.connect(func() -> void: _play_quench(parent, at))
	else:
		_play_quench(parent, at)
	return mmi


static func _play_quench(parent: Node, at: Vector3) -> void:
	if is_instance_valid(parent) and parent.is_inside_tree():
		_play(parent, quench_sound(), at, 7.0, 50.0, 0.0)


static func _play(parent: Node, stream: AudioStream, at: Vector3, unit: float, reach: float, db: float) -> void:
	var v := AudioStreamPlayer3D.new()
	Sfx.put(v, stream)
	v.unit_size = unit
	v.max_distance = reach
	v.volume_db = db
	parent.add_child(v)
	v.global_position = at
	v.play()
	v.finished.connect(v.queue_free)


# For fx_warmup.gd: the shader on both MultiMeshes, as in a game, every piece already gone (age 1: compiled and drawn,
# nothing shows).
static func warm_node() -> Node3D:
	var holder := Node3D.new()
	for which in ["beam", "quench"]:
		var mat := material()
		mat.set_shader_parameter("age", 1.0)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = _multimesh(which, 0)
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.extra_cull_margin = 4.0
		holder.add_child(mmi)
	return holder


# ---------- sounds ----------

static func cast_sound() -> AudioStream:
	return Sfx.file("neutralize_cast")


static func quench_sound() -> AudioStream:
	return Sfx.file("neutralize_quench")

