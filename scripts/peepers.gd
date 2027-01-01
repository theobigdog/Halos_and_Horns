# What looks out of the bushes now and then (Ted's notes, Dec 20: "demon-eyes blinking in hellish bushes", "occasionally
# flapping angel wings or halos or something for holy bushes"). Three little things, drawn from maths:
#   EYES    a pair of demon eyes in the dark between the leaves: the lids part, they look about, blink, and shut again
#   WINGS   a pair of small feathered wings that comes up out of the leaves, flutters, rests, flutters, and slips back in
#   HALO    a little gold ring that floats up, a glint running round it, and sinks away
# GLSL holds the pictures and the timing; map_fx.gd's "demon_eyes", "little_wings" and "little_halo" (placed by hand in
# Creative) draw with the same ones.
#
# Built into the hell garden's bushes and heaven's, and the hellish briar and heavenly blossom hedges: add() / part().
# Those can never be a disguise (plants.gd, ground_block.gd: scenery), so what shows in one says nothing about where
# anybody is: each place has its own clock made from where it stands, and nothing in the game touches it. Never put
# these on a prop (tests/test_effects.gd checks).
#
# Cost: one small mesh of two-triangle cards a bush or hedge, moved by the shader; not drawn past RANGE metres; none on
# Low graphics. By day they come out less often and shine less (set_night, with the sunflowers' sun).
extends RefCounted

enum {EYES, WINGS, HALO}

const RANGE := 32.0

const GLSL := """
float pk_h(float n) { return fract(sin(n * 91.345 + 1.7) * 4758.5453); }
// Its turn on show: x how far through it is (0..1; below 0: not out now), y the number of the turn. It is out for `stay`
// seconds, at a moment of its own in every `every` seconds, in `share` of them.
vec2 pk_turn(float t, float sd, float every, float stay, float share) {
	float k = t / every + sd * 7.31;
	float n = floor(k);
	float h = pk_h(n * 0.37 + sd * 13.0);
	float u = (fract(k) * every - h * (every - stay)) / stay;
	bool on = u > 0.0 && u < 1.0 && pk_h(n * 1.91 + sd * 5.0) < share;
	return vec2(on ? u : -1.0, mod(n, 512.0) + sd);
}
// how far the lids are open: they part slowly, blink once or twice, and shut
float pk_lids(float u, float stay, float n) {
	if (u < 0.0) { return 0.0; }
	float s = u * stay;
	float open = smoothstep(0.0, 0.55, s) * (1.0 - smoothstep(stay - 0.35, stay, s));
	float b1 = stay * (0.28 + 0.2 * pk_h(n * 3.1));
	float b2 = pk_h(n * 5.3) < 0.45 ? b1 + 0.26 : stay * (0.62 + 0.2 * pk_h(n * 7.7));   // (sometimes two quick ones)
	open *= smoothstep(0.02, 0.11, abs(s - b1)) * smoothstep(0.02, 0.11, abs(s - b2));
	return open;
}
// where they look: still, then a quick dart to somewhere else
vec2 pk_look(float u, float stay, float n) {
	float k = max(u, 0.0) * stay * 0.9;
	float i = floor(k);
	float m = smoothstep(0.0, 0.14, fract(k));
	vec2 was = vec2(pk_h(n + i * 2.3), pk_h(n + i * 4.1));
	vec2 now = vec2(pk_h(n + (i + 1.0) * 2.3), pk_h(n + (i + 1.0) * 4.1));
	return (mix(was, now, m) - 0.5) * 2.0;
}
// A pair of eyes, p from -1 to 1. Three sorts by `own`: long and slanted with a slit, round and startled, goat-like
// with a bar. ca the iris, cb its rim, cc the hot ring round the pupil. The pupil is black; a little dark round them.
vec4 pk_eyes(vec2 p, float open, vec2 look, float own, vec3 ca, vec3 cb, vec3 cc) {
	float sort = floor(own * 2.999);
	float side = p.x < 0.0 ? -1.0 : 1.0;
	vec2 q = vec2(p.x - side * 0.47, p.y);
	float inn = q.x * side;                              // toward the outer corner
	float wide = sort > 0.5 && sort < 1.5 ? 0.27 : 0.37;
	float up = sort > 0.5 && sort < 1.5 ? 0.27 : 0.23;
	float lo = sort > 0.5 && sort < 1.5 ? 0.22 : 0.12;
	q.y -= inn * (sort > 0.5 && sort < 1.5 ? 0.12 : 0.42);   // (slanted down to the nose)
	float arch = 1.0 - pow(abs(inn / wide), 2.0);
	float lid = min(up * open * arch - q.y, q.y + lo * open * arch);
	float px = max(fwidth(p.x), 0.004);
	float a = smoothstep(-px, px, lid) * step(abs(inn), wide) * step(0.02, open);
	vec2 e = q - vec2(look.x * 0.1, 0.03 + look.y * 0.03);
	float pupil;
	if (sort < 0.5) { pupil = abs(e.x) / 0.05 + pow(abs(e.y) / 0.2, 2.0); }
	else if (sort < 1.5) { pupil = length(e) / 0.085; }
	else { pupil = max(abs(e.x) / 0.13, abs(e.y) / 0.042); }
	float hot = exp(-max(pupil - 1.0, 0.0) * 1.1);
	vec3 c = mix(cb, ca, smoothstep(0.0, 0.09, lid));
	c = mix(c, cc, hot * 0.75);
	c *= smoothstep(0.85, 1.25, pupil);
	// the dark they look out of
	float gone = exp(-dot(q, q) * 14.0) * smoothstep(0.0, 0.5, open) * 0.55;
	return vec4(c * a, max(a, gone));
}
// A pair of small wings, p from -1 to 1, their roots together at the bottom middle; fold 1 spread .. 0 shut. ca the
// feathers, cb their shade and tips, cc the gold at the roots.
vec4 pk_wings(vec2 p, float fold, vec3 ca, vec3 cb, vec3 cc) {
	vec2 q = vec2(abs(p.x) / max(fold, 0.12) - 0.05, p.y + 0.42);
	vec4 o = vec4(0.0);
	for (int i = 0; i < 7; i++) {
		// feathers fanned from the root: long ones up and out, short ones tucked in below, each over the last
		float k = float(i) / 6.0;
		float an = mix(1.05, -0.22, k);
		float ln = mix(1.12, 0.5, k * k) * (i == 0 ? 0.93 : 1.0);
		vec2 d = vec2(cos(an), sin(an));
		vec2 l = vec2(dot(q, d), dot(q, vec2(-d.y, d.x)));
		l.y -= 0.16 * l.x * (1.0 - l.x / ln) ;            // (each a little bowed)
		float t = clamp(l.x / ln, 0.0, 1.0);
		float w = 0.135 * sqrt(sin(3.14159 * pow(t, 0.72)) + 0.02) * step(0.0, l.x) * step(l.x, ln);
		float px = max(fwidth(l.y), 0.004);
		float a = smoothstep(-px, px, w - abs(l.y)) * step(0.0, l.x) * step(l.x, ln);
		vec3 c = mix(ca, cb, smoothstep(0.55, 1.0, t) * 0.55 + smoothstep(0.2, 1.0, -l.y / max(w, 0.01)) * 0.45);
		c = mix(c, cb * 0.8, (1.0 - smoothstep(0.0, 0.016 + px, abs(l.y))) * 0.6);   // (the quill)
		o = mix(o, vec4(c, 1.0), a);
	}
	float r = length(q * vec2(1.0, 1.2));
	o.rgb = mix(o.rgb, cc, (1.0 - smoothstep(0.1, 0.5, r)) * 0.65);
	return vec4(o.rgb * o.a, o.a);
}
// how far spread they are now: a flurry of beats, a rest half open, another flurry
float pk_beat(float u, float stay, float n) {
	float s = max(u, 0.0) * stay;
	float busy = smoothstep(0.15, 0.4, abs(fract(s * 0.42 + pk_h(n)) - 0.5) * 2.0);
	return mix(0.8 + 0.08 * sin(s * 2.0), 0.62 + 0.38 * sin(s * 26.0), busy);
}
// A halo seen a little from above, p from -1 to 1: a ring of gold, a glint running round it, a soft light about it.
vec4 pk_halo(vec2 p, float u, float own, vec3 ca, vec3 cb, vec3 cc) {
	float tl = (own - 0.5) * 0.5;
	vec2 q = vec2(p.x * cos(tl) - p.y * sin(tl), p.x * sin(tl) + p.y * cos(tl));
	vec2 e = vec2(q.x, q.y / 0.36);
	float r = length(e);
	float d = abs(r - 0.68) * mix(0.42, 1.0, abs(e.x) / max(r, 0.01));   // (as thick at its near side as at its ends)
	float px = max(fwidth(q.x), 0.004);
	float ring = 1.0 - smoothstep(0.045 - px, 0.05 + px, d);
	float soft = exp(-d * 9.0) * 0.22 * (1.0 - smoothstep(0.75, 1.0, length(p)));
	float an = atan(e.y, e.x);
	float run = cos(an - u * 11.0 - own * 6.0);
	float glint = pow(max(run, 0.0), 24.0);
	vec2 at = vec2(cos(u * 11.0 + own * 6.0) * 0.68, sin(u * 11.0 + own * 6.0) * 0.68 * 0.36);
	vec2 g = q - at;
	float star = (exp(-abs(g.x) * 34.0 - abs(g.y) * 6.0) + exp(-abs(g.y) * 34.0 - abs(g.x) * 6.0)) * (1.0 - smoothstep(0.2, 0.34, length(g)));
	vec3 c = mix(mix(cb, ca, 0.5 + 0.5 * sin(an)), cc, clamp(glint + star, 0.0, 1.0));
	float a = max(max(ring, soft), star);
	return vec4(c * a, a);
}
"""

const SHADER := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, world_vertex_coords;
uniform float night = 0.0;          // 0 by day .. 1 at night (graphics.gd, by way of flora.gd set_sun)
uniform float range_m = 32.0;
varying vec2 uvv;
varying vec4 act;                   // eyes: how open, where they look; wings: how spread; halo: how far through
varying vec3 kin;                   // which it is, its own number, how strongly it shows
GLSL
void vertex() {
	// (every corner of a card is at its one place in the bush; NORMAL points out of the leaves there)
	float kind = floor(COLOR.r * 4.0 + 0.5);
	vec3 home = MODEL_MATRIX[3].xyz;
	float sd = fract(UV2.y + dot(home, vec3(0.3719, 0.7331, 0.5147)));
	float big = length(MODEL_MATRIX[1].xyz);
	float sz = UV2.x * big;
	float stay = kind < 0.5 ? 4.2 : (kind < 1.5 ? 5.0 : 4.6);
	float every = kind < 0.5 ? 19.0 : 27.0;
	vec2 turn = pk_turn(TIME, sd, every, stay, kind < 0.5 ? mix(0.6, 0.95, night) : 0.8);
	float u = turn.x;
	vec3 at = VERTEX;
	vec3 out_w = normalize(NORMAL);
	vec3 to_cam = CAMERA_POSITION_WORLD - at;
	float dist = length(to_cam);
	to_cam /= max(dist, 0.001);
	float show = u < 0.0 ? 0.0 : 1.0;
	show *= 1.0 - smoothstep(range_m * 0.7, range_m, dist);
	act = vec4(0.0);
	if (kind < 0.5) {
		act.x = pk_lids(u, stay, turn.y);
		act.yz = pk_look(u, stay, turn.y);
		show *= smoothstep(0.05, 0.4, dot(out_w, to_cam));      // (seen from the side they look out of)
	} else {
		float s = u * stay;
		float rise = smoothstep(0.0, 0.7, s) * (1.0 - smoothstep(stay - 0.7, stay, s));
		show *= rise;
		at += (out_w * 0.4 + vec3(0.0, 0.6, 0.0)) * sz * (rise * 1.1 - 0.7);
		at.y += sin(TIME * 2.3 + sd * 20.0) * sz * 0.07;
		act.x = kind < 1.5 ? pk_beat(u, stay, turn.y) : u;
		sz *= 0.6 + 0.4 * rise;
	}
	kin = vec3(kind, sd, show);
	uvv = UV;
	vec3 up = normalize(vec3(0.0, 1.0, 0.0) - to_cam * to_cam.y * 0.999);
	vec3 right = normalize(cross(up, to_cam));
	VERTEX = show > 0.001 ? at + (right * (UV.x - 0.5) + up * (0.5 - UV.y) * (kind < 0.5 ? 0.6 : 1.0)) * sz : at;
	NORMAL = to_cam;
}
void fragment() {
	vec2 p = vec2(uvv.x - 0.5, 0.5 - uvv.y) * 2.0;
	vec4 o;
	float shine = 1.0;
	float solid = 1.0;
	if (kin.x < 0.5) {
		p.y *= 0.6;
		float h = fract(kin.y * 17.3);
		vec3 ca = h < 0.45 ? vec3(1.0, 0.3, 0.02) : (h < 0.8 ? vec3(1.0, 0.07, 0.03) : vec3(0.95, 0.7, 0.04));
		o = pk_eyes(p, act.x, act.yz, fract(kin.y * 31.7), ca, ca * vec3(0.4, 0.12, 0.2), mix(ca, vec3(1.0, 0.9, 0.45), 0.6));
		shine = mix(0.75, 1.9, night);
	} else if (kin.x < 1.5) {
		o = pk_wings(p, act.x, vec3(0.97, 0.96, 0.98), vec3(0.62, 0.68, 0.86), vec3(1.0, 0.78, 0.32));
		shine = mix(0.92, 0.5, night);
	} else {
		o = pk_halo(p, act.x, fract(kin.y * 31.7), vec3(1.0, 0.78, 0.25), vec3(0.85, 0.5, 0.1), vec3(1.0, 0.97, 0.8));
		shine = mix(1.0, 1.7, night);
		solid = 0.55;
	}
	ALBEDO = o.rgb * shine * kin.z;
	ALPHA = o.a * solid * kin.z;
}
"""

static var _mat: ShaderMaterial
static var _night := 0.0
static var _meshes := {}


static func material() -> ShaderMaterial:
	if _mat == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER.replace("GLSL", GLSL))
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_night = clampf(load("res://scripts/lamp.gd").darkness, 0.0, 1.0)   # (as it is now: graphics.gd tells of changes only)
		_mat.set_shader_parameter("night", _night)
		_mat.set_shader_parameter("range_m", RANGE)
	return _mat


static func set_night(night: float) -> void:
	_night = clampf(night, 0.0, 1.0)
	if _mat != null:
		_mat.set_shader_parameter("night", _night)


# The cards: each of `spots` is [where, which way is out of the leaves, how wide (m), EYES / WINGS / HALO].
static func mesh(spots: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var box := AABB(spots[0][0], Vector3.ZERO)
	for i in spots.size():
		var s: Array = spots[i]
		var at: Vector3 = s[0]
		box = box.merge(AABB(at, Vector3.ZERO).grow(float(s[2]) * 1.6))
		for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(at)
			n.append((s[1] as Vector3).normalized())
			c.append(Color(int(s[3]) / 4.0, 0.0, 0.0))
			uv.append(k)
			uv2.append(Vector2(s[2], fposmod(0.137 + i * 0.618034, 1.0)))
		ix.append_array([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = box
	return m


# Eyes or wings and halos for a growing plant (none: nothing is added). Only scenery: never for a prop.
static func add(root: Node3D, key: String, spots: Array) -> void:
	if load("res://scripts/graphics.gd").quality == 0:   # (loaded here: graphics.gd reads flora.gd, which reads this)
		return
	if not _meshes.has(key):
		_meshes[key] = mesh(spots)
	root.add_child(node(_meshes[key]))


static func node(m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Peepers"
	mi.mesh = m
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.visibility_range_end = RANGE + 8.0
	return mi


# Spots spread round a bush `r` across and `h` tall, `n` of them, `size` m wide each; `deep`: how far out they sit (1 its skin).
static func round_bush(n: int, r: float, h: float, size: float, kinds: Array, deep := 0.8, low := 0.45, high := 0.8) -> Array:
	var out := []
	for i in n:
		var a := i * 2.39996 + 0.7
		var y := lerpf(low, high, fposmod(i * 0.618 + 0.3, 1.0))
		var d := Vector3(cos(a), 0, sin(a))
		out.append([d * r * deep * sqrt(maxf(1.0 - pow((y - 0.45) * 1.5, 2.0), 0.1)) + Vector3(0, y * h, 0), d + Vector3(0, 0.25, 0), size * (0.85 + 0.3 * fposmod(i * 0.41, 1.0)), kinds[i % kinds.size()]])
	return out


# A tall hedge's (ground_block.gd's parts: [mesh, material, shadow, where, how far it is drawn]): eyes about every 0.85 m of
# each side, wings and halos a little further apart, out among the tips of the leaves (in the green they were all but
# hidden). `hell`: eyes, else wings and halos.
static func hedge_part(len: float, tall: float, thick: float, hell: bool, q: int, turn: Basis) -> Array:
	if q == 0:
		return []
	var n := clampi(int(len / (0.42 if hell else 0.7)), 2, 80)   # (each pair of eyes is only out about a fifth of the time)
	var spots := []
	for i in n:
		var side := 1.0 if i % 2 == 0 else -1.0
		var x := (float(i) + 0.5 + 0.6 * (fposmod(i * 0.618, 1.0) - 0.5)) / n * len - len * 0.5
		var y := lerpf(0.35, 0.85, fposmod(i * 0.38 + 0.2, 1.0)) * tall
		if hell:
			spots.append([Vector3(x, y, side * (thick * 0.5 + 0.1)), Vector3(0, 0.15, side), 0.24 + 0.08 * fposmod(i * 0.41, 1.0), EYES])
		elif i % 2 == 0:
			spots.append([Vector3(x, y, side * (thick * 0.5 + 0.06)), Vector3(0, 0.2, side), 0.32, WINGS])
		else:
			spots.append([Vector3(x, tall + 0.08, 0.0), Vector3(0, 1, side * 0.2), 0.32, HALO])
	return [[mesh(spots), material(), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, Transform3D(turn, Vector3.ZERO), RANGE + 8.0 + len * 0.5]]
