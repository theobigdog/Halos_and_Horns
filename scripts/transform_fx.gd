# The demon's transformation poof (into a prop and back), Dec 13. Ted: "demon transformation animation includes a very
# basic boring sphere as the extent of the whimsy of the event. Can we make it a little more interesting-looking?"
#
# About 0.8 s, all of it ONE MultiMesh of quads moved and drawn by one shader (no particles, no instance uniforms, no
# script per frame: a tween runs the material's `age` from 0 to 1, then the node frees itself):
#   - a faint ember sigil that draws itself round on the ground (a ring of little marks, a horned circle in the middle)
#   - a ring of smoke puffs rolling out along the ground
#   - plum-black cartoon smoke puffs wound round the body in a helix, lit from below by embers, swept round and out
#     (densest at ~0.1-0.3 s, while the body swaps, then thinning away from the rim inwards)
#   - a quick comic "pop" star at the middle (about 0.2 s, once)
#   - embers and a few little twinkles flung out on the swirl
#   - and a little smoke cloud with devil horns that bobs up out of the top and fades. Dec 16 (Ted: "the horns that
#     it briefly shows are the old, ugly orange, boring style"): the horns are real 3D ones now, transform_horns.gd
#     (a mesh child with its own lit shader on the same clock, one design for every demon); the sprite is just smoke.
# Everything stays under the glow threshold (0.95): nothing blooms or flashes, nothing pulses.
# Instance data: INSTANCE_CUSTOM = (kind, random, random, place in its group 0..1), from a fixed-seed RNG.
# Plays only where the old puff did (Effects.transform_poof): no new network traffic.
extends RefCounted

const Horns = preload("res://scripts/transform_horns.gd")

const LIFE := 0.8
# kinds (INSTANCE_CUSTOM.r): 0 swirl smoke, 1 ember, 2 ground puff, 3 sigil, 4 pop star, 5 horned cloud, 6 twinkle
# pieces per graphics quality (low, medium, high)
const SMOKE := [9, 14, 18]
const GROUND := [7, 10, 12]
const EMBERS := [7, 11, 15]
const TWINKLES := [2, 4, 5]

static var _shader: Shader
static var _mms := {}


const SHADER := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled,
		specular_disabled, skip_vertex_transform;

uniform float age = 0.0;
uniform float h = 1.1;       // how tall the thing changing is (m)
uniform float w = 1.0;       // how wide, against a demon
uniform float dark = 0.0;    // Lamp.darkness: the smoke dims at night (embers keep their own light)
uniform float spin = 0.0;    // where the sigil starts drawing itself (0..1)
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

varying vec2 q;
varying float vk;
varying float vs;
varying float va;
varying float vheat;
varying float vlt;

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
// pops in past full size and settles back (the squash-and-pop)
float pop(float x) { x = clamp(x, 0.0, 1.0) - 1.0; return 1.0 + 2.9 * x * x * x + 1.9 * x * x; }
float seg(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * t) - mix(ra, rb, t);
}
float horn(vec2 p, float s) {
	vec2 a = vec2(0.26 * s, 0.18);
	vec2 b = vec2(0.42 * s, 0.42);
	vec2 c = vec2(0.45 * s, 0.63);
	vec2 d = vec2(0.34 * s, 0.78);
	return min(min(seg(p, a, b, 0.12, 0.085), seg(p, b, c, 0.085, 0.05)), seg(p, c, d, 0.05, 0.012));
}
float smin(float a, float b, float k) {
	float t = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, t) - k * t * (1.0 - t);
}

void vertex() {
	int k = int(INSTANCE_CUSTOM.r + 0.5);
	float s1 = INSTANCE_CUSTOM.g;
	float s2 = INSTANCE_CUSTOM.b;
	float f = INSTANCE_CUSTOM.a;
	q = VERTEX.xy * 2.0;
	vk = float(k);
	vs = s1 * 61.0 + s2 * 13.0;
	float hs = sqrt(h / 1.1);
	vec3 c = vec3(0.0);
	float size = 0.0;
	float lt = 0.0;
	float a = 0.0;
	float heat = 0.0;
	float toward = 0.0;
	if (k == 0) {
		float st = f * 0.12;   // wound on from the feet up
		lt = clamp((age - st) / (0.88 - st), 0.0, 1.0);
		float e = eout(lt);
		float ang = f * TAU * 2.25 + s1 * 0.7 + e * 2.6;
		float r = w * (0.26 + 0.1 * s2 + 0.5 * e);
		c = vec3(cos(ang) * r, h * mix(0.08, 0.92, f) + (0.2 + 0.25 * s2) * e * hs, sin(ang) * r);
		size = w * hs * (0.5 + 0.18 * s2) * pop(lt * 3.2) * (1.0 + 0.3 * e);
		a = smoothstep(0.0, 0.04, lt) * (1.0 - smoothstep(0.42, 1.0, lt));
		heat = 1.0 - smoothstep(0.05, 0.55, lt);
	} else if (k == 1 || k == 6) {
		float st = 0.04 + 0.16 * f;
		lt = clamp((age - st) / (0.97 - st), 0.0, 1.0);
		float tau = lt * 0.62;
		float ang = s2 * TAU;
		vec3 dir = vec3(cos(ang), 0.0, sin(ang));
		vec3 tang = vec3(-dir.z, 0.0, dir.x);
		float sp = w * (1.4 + 1.6 * fract(s1 * 7.31));
		float dr = (1.0 - exp(-2.4 * tau)) / 2.4;
		c = vec3(0.0, h * (0.2 + 0.65 * s1), 0.0) + (dir * sp + tang * 1.3 * w) * dr
				+ vec3(0.0, (1.5 + 1.3 * s2) * tau - 2.4 * tau * tau, 0.0);
		c += dir * w * 0.22;
		size = k == 1 ? 0.05 * hs * (1.0 - 0.5 * lt) : 0.16 * hs * sin(3.14159 * min(lt * 1.15, 1.0));
		a = step(st, age) * (1.0 - smoothstep(0.55, 1.0, lt));
		heat = 1.0 - lt;
	} else if (k == 2) {
		lt = clamp(age / 0.85, 0.0, 1.0);
		float e = eout(lt);
		float ang = f * TAU + s1 * 0.5 + e * 0.6;
		float r = w * (0.3 + 1.05 * e);
		size = w * (0.2 + 0.1 * s2) * (0.5 + 0.9 * e);
		c = vec3(cos(ang) * r, 0.05 + size * 0.28, sin(ang) * r);
		a = smoothstep(0.0, 0.05, lt) * (1.0 - smoothstep(0.35, 1.0, lt)) * 0.9;
		heat = 1.0 - smoothstep(0.0, 0.4, lt);
	} else if (k == 3) {
		lt = age;
		c = vec3(0.0, 0.035, 0.0);
		size = w * 1.9 * sqrt(hs);
		a = smoothstep(0.0, 0.06, lt) * (1.0 - smoothstep(0.45, 0.92, lt));
	} else if (k == 4) {
		lt = clamp(age / 0.22, 0.0, 1.0);
		c = vec3(0.0, h * 0.5, 0.0);
		size = w * hs * (0.55 + 0.8 * eout(lt));
		a = 1.0 - smoothstep(0.35, 1.0, lt);
		heat = 1.0;
		toward = 0.4 * w;
	} else {
		float st = 0.16;
		lt = clamp((age - st) / (1.0 - st), 0.0, 1.0);
		float e = eout(lt);
		c = vec3(0.0, h * 0.88 + 0.16 * hs + 0.45 * e * hs, 0.0);
		size = w * hs * 0.85 * pop(lt * 2.6);
		a = smoothstep(0.0, 0.05, lt) * (1.0 - smoothstep(0.55, 1.0, lt));
		heat = 0.6 * (1.0 - smoothstep(0.0, 0.6, lt));
		toward = 0.3 * w;
	}
	va = a;
	vheat = heat;
	vlt = lt;
	if (k == 3) {
		VERTEX = (MODELVIEW_MATRIX * vec4(c + vec3(q.x, 0.0, q.y) * 0.5 * size, 1.0)).xyz;
	} else {
		vec3 mv = (MODELVIEW_MATRIX * vec4(c, 1.0)).xyz;
		mv.z += toward;   // (the pop and the horned cloud sit in front of the body, not half inside it)
		VERTEX = mv + vec3(q * 0.5 * size, 0.0);
	}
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
	vec3 col = vec3(0.0);   // linear, premultiplied
	float cover = 0.0;
	float soft = soft_edge(SCREEN_UV, texture(depth_tex, SCREEN_UV).r, VERTEX, INV_PROJECTION_MATRIX, 0.25);
	if (k == 0 || k == 2 || k == 5) {
		// a cartoon smoke puff: lumpy round, shaded like a ball lit from above, embers glowing under it
		vec2 p = q;
		float rad0 = 0.70;
		if (k == 5) {
			p = q - vec2(0.0, -0.22);
			rad0 = 0.56;
		}
		float rp = length(p);
		float n = vn2(p * 2.3 + vec2(vs, vs * 0.7) + vec2(0.0, -vlt * 2.0), 3u);
		float n2 = vn2(p * 5.1 + vec2(vs * 1.3, 2.0), 7u);
		float rad = (rad0 + 0.2 * (n - 0.5) + 0.07 * (n2 - 0.5)) * (1.0 - 0.22 * smoothstep(0.5, 1.0, vlt));
		float d = rp - rad;
		// (k 5: the cloud's horns are transform_horns.gd's mesh since Dec 16; the old flat red ones were drawn here)
		float body = 1.0 - smoothstep(-0.24, 0.0, d);
		float eat = smoothstep((1.0 - va) - 0.25, (1.0 - va), n * 0.5 + n2 * 0.3 + 0.35 * (1.0 - rp));
		vec2 bp = p / max(rad, 0.01);
		float nz = sqrt(max(0.0, 1.0 - min(dot(bp, bp), 1.0)));
		vec3 nrm = normalize(vec3(bp, nz + 0.15));
		float lam = clamp(dot(nrm, normalize(vec3(-0.35, 0.75, 0.55))), 0.0, 1.0);
		vec3 sm = mix(vec3(0.10, 0.05, 0.10), vec3(0.30, 0.17, 0.28), smoothstep(0.0, 0.55, lam));
		sm = mix(sm, vec3(0.52, 0.38, 0.50), smoothstep(0.6, 1.0, lam) * 0.7);
		sm *= mix(1.0, 0.45, dark);
		float under = vheat * smoothstep(0.1, -0.75, nrm.y) * (0.45 + 0.55 * smoothstep(-0.3, 0.0, d));
		float a = clamp(body * eat * va * 0.92 * soft, 0.0, 1.0);
		col = pow(max(sm, vec3(0.0)), vec3(2.2)) * a + pow(vec3(1.0, 0.36, 0.08), vec3(2.2)) * under * 0.8 * body * va * soft;
		cover = a;
	} else if (k == 1) {
		float m = 1.0 - smoothstep(0.15, 1.0, r);
		float hot = 1.0 - smoothstep(0.0, 0.55, r);
		vec3 c = mix(vec3(1.0, 0.36, 0.07), vec3(1.0, 0.82, 0.5), hot * vheat);
		col = pow(max(c, vec3(0.0)), vec3(2.2)) * 0.9 * m * va * soft;
	} else if (k == 6) {
		float arms = exp(-abs(q.x) * 13.0) + exp(-abs(q.y) * 13.0);
		float m = clamp(arms * (1.0 - r) + (1.0 - smoothstep(0.0, 0.25, r)), 0.0, 1.0);
		col = pow(vec3(1.0, 0.78, 0.42), vec3(2.2)) * 0.85 * m * va * soft;
	} else if (k == 4) {
		// the comic "pop": an eight-pointed burst star, hollowing out from the middle as it goes
		float ang = atan(q.y, q.x);
		float rr = mix(0.45, 0.95, pow(0.5 + 0.5 * cos(ang * 8.0 + spin * 6.0), 3.0));
		float aa = fwidth(r) * 1.5;
		float inside = 1.0 - smoothstep(rr - aa - 0.04, rr, r);
		float hole = eout(vlt) * 0.85 * rr;
		inside *= smoothstep(hole - 0.05, hole + 0.03, r);
		vec3 c = mix(vec3(1.0, 0.92, 0.6), vec3(1.0, 0.5, 0.16), smoothstep(0.2, 0.8, r / rr));
		col = pow(max(c, vec3(0.0)), vec3(2.2)) * 0.7 * inside * va * soft;
		cover = inside * va * 0.12;
	} else {
		// the sigil: two rings with little marks between them and a horned circle in the middle, drawn round from
		// `spin`, glowing faintly (and darkening the ground a little under its lines, so it reads by day)
		float aa = fwidth(r) * 1.2;
		float u = fract(atan(q.y, q.x) / TAU + 0.5 - spin);
		float reveal = smoothstep(0.0, 0.32, age) * 1.03;
		float drawn = 1.0 - smoothstep(reveal - 0.025, reveal, u);
		float lines = 1.0 - smoothstep(0.0, aa, abs(r - 0.9) - 0.018);
		lines = max(lines, 1.0 - smoothstep(0.0, aa, abs(r - 0.74) - 0.011));
		float sector = floor(u * 9.0);
		vec2 gp = vec2((fract(u * 9.0) - 0.5) * TAU * 0.82 / 9.0, r - 0.82) / 0.055;
		uint gk = ih(uint(sector) + 17u) % 3u;
		float gd;
		if (gk == 0u) {
			gd = min(seg(gp, vec2(-0.7, -0.6), vec2(0.0, 0.7), 0.16, 0.16), seg(gp, vec2(0.0, 0.7), vec2(0.7, -0.6), 0.16, 0.16));
		} else if (gk == 1u) {
			gd = abs(length(gp) - 0.55) - 0.15;
		} else {
			gd = max(length(gp) - 0.7, -(length(gp - vec2(0.3, 0.25)) - 0.6));
		}
		lines = max(lines, 1.0 - smoothstep(0.0, aa, gd * 0.055));
		lines *= drawn;
		float mid = 1.0 - smoothstep(0.0, aa, abs(r - 0.2) - 0.014);
		vec2 hq = (q - vec2(0.0, 0.05)) / 0.6;
		mid = max(mid, 1.0 - smoothstep(0.0, aa, min(horn(hq, 1.0), horn(hq, -1.0)) * 0.6));
		mid = max(mid, 1.0 - smoothstep(0.0, aa, r - 0.05));
		mid *= smoothstep(0.08, 0.3, age);
		float m = max(lines, mid) * va;
		col = pow(vec3(1.0, 0.32, 0.06), vec3(2.2)) * 0.75 * m;
		cover = m * 0.3;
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


# Every poof shares the quads and their random numbers (one MultiMesh per graphics quality); each spawn only
# turns them its own way and gets its own material (age, size, darkness).
static func _multimesh(quality: int) -> MultiMesh:
	if _mms.has(quality):
		return _mms[quality]
	var rng := RandomNumberGenerator.new()
	rng.seed = 131213
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var rows := []   # [kind, place] in drawing order: on the ground first, the pop last
	rows.append([3, 0.0])
	for i in GROUND[quality]:
		rows.append([2, float(i) / GROUND[quality]])
	for i in SMOKE[quality]:
		rows.append([0, float(i) / SMOKE[quality]])
	rows.append([5, 0.0])
	for i in EMBERS[quality]:
		rows.append([1, float(i) / EMBERS[quality]])
	for i in TWINKLES[quality]:
		rows.append([6, float(i) / TWINKLES[quality]])
	rows.append([4, 0.0])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = rows.size()
	for i in rows.size():
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(float(rows[i][0]), rng.randf(), rng.randf(), rows[i][1]))
	_mms[quality] = mm
	return mm


static func _darkness() -> float:
	var lamp = load("res://scripts/lamp.gd")
	return clampf(float(lamp.darkness), 0.0, 1.0) if lamp != null else 0.0


# The poof at `feet` (where the thing stands), sized to `height` metres; `width` 0 = worked out from the height.
static func poof(parent: Node, feet: Vector3, height := 1.1, width := 0.0, quality := 1) -> MultiMeshInstance3D:
	if parent == null or not parent.is_inside_tree():
		return null
	var h := clampf(height, 0.3, 3.0)
	var turn := float(absi(hash(Vector3i((feet * 7.0).round()))) % 10007) / 10007.0
	var mat := material()
	mat.set_shader_parameter("h", h)
	mat.set_shader_parameter("w", width if width > 0.0 else clampf(0.7 + 0.3 * h / 1.1, 0.8, 1.5))
	mat.set_shader_parameter("dark", _darkness())
	mat.set_shader_parameter("spin", turn)
	mat.set_shader_parameter("age", 0.0)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "TransformPoof"
	mmi.multimesh = _multimesh(clampi(quality, 0, 2))
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-3.5, -0.5, -3.5), Vector3(7.0, h + 3.5, 7.0))
	# the horned cloud's horns (Dec 16): their own lit material on the same clock, the same for every demon
	var hmat := Horns.material()
	hmat.set_shader_parameter("h", h)
	hmat.set_shader_parameter("w", mat.get_shader_parameter("w"))
	hmat.set_shader_parameter("age", 0.0)
	var horns := Horns.make(hmat, clampi(quality, 0, 2))
	horns.custom_aabb = mmi.custom_aabb
	mmi.add_child(horns)
	parent.add_child(mmi)
	mmi.global_transform = Transform3D(Basis(Vector3.UP, turn * TAU), feet)
	var tw := mmi.create_tween()
	tw.tween_method(func(v: float) -> void:
		mat.set_shader_parameter("age", v)
		hmat.set_shader_parameter("age", v), 0.0, 1.0, LIFE)
	tw.tween_callback(mmi.queue_free)
	return mmi


# For fx_warmup.gd: the poof's shader on its MultiMesh, as in a game, every piece already gone (age 1: compiled and
# drawn, nothing shows), with the horns' mesh and lit shader as its child the same way (Dec 16).
static func warm_node() -> Node3D:
	var mat := material()
	mat.set_shader_parameter("age", 1.0)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _multimesh(0)
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 4.0
	var hmat := Horns.material()
	hmat.set_shader_parameter("age", 1.0)
	var horns := Horns.make(hmat, 0)
	horns.extra_cull_margin = 4.0
	mmi.add_child(horns)
	return mmi
