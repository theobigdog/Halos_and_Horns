# The daytime Darkhouse (Ted, Dec 22: "a daytime map where the dark house creates a darkening effect on a daytime map";
# then: "I was thinking a circling 'beam of darkness', rather than just general darkness in proximity... SOME darkness
# effect as you get closer to it, but I want the beam to be the real killer").
# A placed darkhouse's "gloom" option (Creative: "Drinks daylight", OFF unless ticked) does two things to the day:
#   THE BEAM    its turning beam is a solid shaft of night (darkhouse.gd's DAY_ numbers): a black bar across the bright sky,
#               a band of near-night sweeping over ground, houses and props, and night passing over you if you stand there
#   the pocket  a light touch of dusk round the tower itself, ember-lit, easing off as you walk away
#
# They are PLACES, not a filter on the screen. The shader works out for every pixel, from the depth picture:
#   how deep in the pocket (SURF) and in the beam (B_SURF) the thing you are looking at stands: its light has been drunk;
#   how much dark air (HAZE, B_HAZE) lies between it and your eye: the pocket's exactly, the beam's by 8 looks along the
#   stretch of the line inside it (Gauss-Legendre: smooth, no steps, no grain);
#   how deep YOU stand (SKY for the sky from the pocket, B_EYE and B_SKY from the beam).
# The light is taken away reddest-last (EXT), so what is left is ember-coloured, never purple, and a dim ember light
# (EMBER) is put back into the dark. Pocket and beam are added up BEFORE the one LIMIT, so it never goes black.
#
# WHAT IS DARK IS WHAT BLINDS: the beam's dark is 0 on the very outline hits() counts, deep inside it, and stopped by the
# very same walls (darkhouse_walls.gd): indoors, or behind a house, you are in the light and safe. Props never shade.
#
# FAIR (don't break these):
#   * the same for angels and demons, and on every graphics setting: ONE shader, no quality switch, meta "keep_far" so
#     perf.gd never fades it. Don't give Low a cheaper one;
#   * it only knows WHERE a pixel is, never what it belongs to: a disguised demon darkens exactly as the prop beside it.
# CHEAP: it never touches graphics.gd's sky, sun or fog (changing those redraws the sky's light on everything), so
# nothing is rebuilt as you walk or as it turns, and time of day, the day cycle, weather, the Hellscape sky and the team
# lean go on underneath by themselves.
# NEVER A JUMP: walking and sweeping are smooth by distance. After a teleport or a portal, `_process` lets the pocket come
# and go at EASE a second: jumping in, it gathers round you; jumping out, what you stood in lifts off the screen (`carry`).
# At night there is no daylight to drink: `set_light` (from Graphics._apply_look) weakens it as the map itself darkens.
# Nothing is sent over the network: the beam turns by the wall clock (darkhouse.gd now()). Every number is a FIRST GUESS.
extends MultiMeshInstance3D

const DH = preload("res://scripts/darkhouse.gd")
const Walls = preload("res://scripts/darkhouse_walls.gd")

# ---- the beam (its shape: darkhouse.gd DAY_H, DAY_V, DAY_RANGE)
const B_SURF := 3.6          # how much light is gone from things along its middle (optical depth, before LIMIT)
const B_HAZE := 4.4          # how dark the air is, looking straight across it (the same near the tower and far out)
const B_EYE := 0.7           # how much darker everything gets for someone standing in its middle...
const B_SKY := 1.6           # ...and the sky over them, on top of that
const B_CORE := 0.25         # its sides ease from here (0 = its middle) out to nothing on its outline
const B_IN := 3.2            # metres out from the heart where it is at full strength (it starts at 1.5)
const B_OUT := 0.8           # it eases to nothing over the last fifth of its length
const B_NIGHT := 0.55        # what is left of it on a map as dark as night (the beam still has to be seen)
# ---- the pocket round the tower
const RADIUS := 28.0         # metres from the tower's middle to plain day, along the ground
const TALL := 22.0           # ...and straight up from CENTRE
const CENTRE := 4.0          # how high the pocket's middle sits
const SURF := 1.0            # how much light is gone from things at the very middle (optical depth, before LIMIT)
const HAZE := 0.55           # how dark the air is, looking right through it from one side to the other
const SKY := 0.7             # how much darker still the sky gets over someone at the foot
# ---- both
const LIMIT := 2.7           # the most all of it together can ever add up to (reached softly)
const EXT := Vector3(0.86, 1.04, 1.6)         # the pocket: red goes last, blue first (an amber dusk; a blue sky must not turn mauve)
const B_EXT := Vector3(1.24, 1.36, 1.65)      # the beam: near black, only its thin edges ember
const EMBER := Vector3(0.03, 0.009, 0.003)    # the light in the dark itself
const SHAFT := [1.65, 2.3, 9.45]   # the tower's own inside (radius, out to the middle of its wall; up to the gallery's floor):
                             # no daylight comes in there to be drunk, and it is dark enough: it stays as it was, for eyes in there.
                             # From outside (eased over SHAFT_IN metres through the doorway) it is as dark as the rest
const SHAFT_IN := 1.4
const EASE := 1.25           # how fast the dark follows a jump (all of it in 0.8 s; running never outpaces it)
const CARRY := 1.0           # how dark the screen still is the moment after jumping from the foot out into the day
const NIGHT_KEEP := 0.22     # what is left of the pocket on a map as dark as night

const MESH_R := 1.62         # (the drawn ball holds the pocket and the whole beam, with a little over: its faces must not cut into them)
# Gauss-Legendre's 8 looks along a line: how far either side of its middle, and what each counts for
const GL_X := [0.1834346425, 0.5255324099, 0.7966664774, 0.9602898565]
const GL_W := [0.3626837834, 0.3137066459, 0.2223810345, 0.1012285363]

const HEAD := """
shader_type spatial;
render_mode unshaded, %BLEND%, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float surf;
uniform float haze;
uniform float sky;
uniform float limit;
uniform float carry_k;
uniform vec3 size;                    // the pocket's half-axes, metres
uniform float centre;
uniform vec3 shaft;
uniform float shaft_in;
uniform vec3 ext;
uniform vec3 b_ext;
uniform vec3 ember;
uniform float b_surf;
uniform float b_haze;
uniform float b_eye;
uniform float b_sky;
uniform float b_core;
uniform float b_in;
uniform float b_out;
uniform vec3 b_axis;                  // the beam's own line and "up", when it has turned 0
uniform vec3 b_up;
uniform vec2 b_tan;                   // its half-width across, and up and down, as slopes
uniform float b_back;
uniform float b_reach;
uniform float heart;                  // how high the heart is, metres
uniform sampler2D walls : filter_linear, repeat_enable;   // darkhouse_walls.gd
uniform vec2 el;                      // its highest and lowest row, radians
uniform vec2 thin;
instance uniform float beam = 1.0;    // how much of the beam there is
instance uniform float turn = 0.0;    // where it points: darkhouse.gd angle_at
instance uniform float power = 1.0;   // how much of it there is (the map's own light, a neighbour's pocket, easing in)
instance uniform float carry = 0.0;   // what still clings to the screen after jumping out
varying vec3 at;                      // this point of the ball, and the eye, in the pocket's own space (radius 1)
varying flat vec3 eye;
varying flat float eye_in;            // how deep the eye stands in the beam

float where_az(vec3 v) { return atan(-v.z, v.x) / 6.28318530718; }
float where_el(vec3 v) { return clamp((asin(clamp(normalize(v).y, -1.0, 1.0)) - el.x) / (el.y - el.x), 0.0, 1.0); }
float before(vec3 n, vec3 v) { return (1.0 - dot(n, v)) / max(length(n), 1e-4); }
// 1 where the beam reaches a point (metres from the heart), 0 behind a wall: the four cells round it, each by its own plane
// (`back`: the surface looks away from the heart: a room's side of an outside wall, not the face the beam falls on)
float reached(vec3 v, float back) {
	ivec2 size_px = textureSize(walls, 0);
	vec2 c = vec2(fract(where_az(v)), where_el(v)) * vec2(size_px) - 0.5;
	vec2 b = floor(c);
	vec2 f = c - b;
	float o = 0.0;
	for (int j = 0; j < 2; j++) {
		for (int i = 0; i < 2; i++) {
			ivec2 at_px = ivec2((int(b.x) + i + size_px.x) % size_px.x, clamp(int(b.y) + j, 0, size_px.y - 1));
			float k = smoothstep(-thin.x, -thin.y, before(texelFetch(walls, at_px, 0).xyz, v) - back * 0.5);
			o += k * (i == 1 ? f.x : 1.0 - f.x) * (j == 1 ? f.y : 1.0 - f.y);
		}
	}
	return o;
}
// ...and for the air, softer
float reached_air(vec3 v) {
	float half_px = 0.5 / float(textureSize(walls, 0).y);
	return smoothstep(-0.9, 0.3, before(textureLod(walls, vec2(where_az(v), clamp(where_el(v), half_px, 1.0 - half_px)), 0.0).xyz, v));
}
vec3 turned(vec3 v) { return vec3(v.x * cos(turn) - v.z * sin(turn), v.y, v.x * sin(turn) + v.z * cos(turn)); }
// how dark the beam is at a turned point: 1 along its middle, 0 on its outline and at its end
float core(vec3 v) {
	float a = dot(v, b_axis);
	if (a <= 1.5 || a >= b_reach) {
		return 0.0;
	}
	float r = length(vec2(v.z / b_tan.x, dot(v, b_up) / b_tan.y)) / (a + b_back);
	return (1.0 - smoothstep(b_core, 1.0, r)) * smoothstep(1.5, b_in, a) * (1.0 - smoothstep(b_out, 1.0, a / b_reach));
}

void vertex() {
	if (carry > 0.0) {
		VERTEX *= 60.0;   // (round the camera wherever it is, so the whole screen is covered)
	}
	at = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 e = eye * size + vec3(0.0, centre - heart, 0.0);
	eye_in = beam > 0.0 ? core(turned(e)) : 0.0;
	if (eye_in > 0.0) {
		eye_in *= reached(e, 0.0);
	}
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z = POSITION.w * 0.5;   // (never cut off by the far plane)
}

float hh(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float nn(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hh(i), hh(i + vec3(1, 0, 0)), f.x), mix(hh(i + vec3(0, 1, 0)), hh(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hh(i + vec3(0, 0, 1)), hh(i + vec3(1, 0, 1)), f.x), mix(hh(i + vec3(0, 1, 1)), hh(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float deep(vec3 p) { float k = max(1.0 - dot(p, p), 0.0); return k * k; }
// 1 inside the tower's shaft, 0 out in the open
float indoors(vec3 p, float more) {
	return (1.0 - smoothstep(shaft.x, shaft.y + more, length(p.xz) * size.x)) * (1.0 - smoothstep(shaft.z, shaft.z + 0.2, p.y * size.y + centre));
}
float upto(float s, float q) { return s * (q * q - s * s * (q * 2.0 / 3.0 - s * s * 0.2)); }

%LOOKS%
// how much of the beam's dark air lies on the line from `e` along `d` (metres from the heart), as far as `far`
float beam_air(vec3 e, vec3 d, float far) {
	vec3 o = turned(e);
	vec3 w = turned(d);
	// the stretch of the line between the beam's two ends...
	float oa = dot(o, b_axis);
	float wa = dot(w, b_axis);
	wa = abs(wa) < 1e-4 ? 1e-4 : wa;
	float s0 = min((1.5 - oa) / wa, (b_reach - oa) / wa);
	float s1 = max((1.5 - oa) / wa, (b_reach - oa) / wa);
	// ...and inside its cone
	vec3 p = vec3(oa + b_back, o.z / b_tan.x, dot(o, b_up) / b_tan.y);
	vec3 q = vec3(wa, w.z / b_tan.x, dot(w, b_up) / b_tan.y);
	float a = dot(q.yz, q.yz) - q.x * q.x;
	a = abs(a) < 1e-5 ? 1e-5 : a;
	float b = dot(p.yz, q.yz) - p.x * q.x;
	float c = dot(p.yz, p.yz) - p.x * p.x;
	float disc = b * b - a * c;
	if (disc <= 0.0) {
		return 0.0;
	}
	float h = sqrt(disc);
	float r0 = min((-b - h) / a, (-b + h) / a);
	float r1 = max((-b - h) / a, (-b + h) / a);
	if (a > 0.0) {
		s0 = max(s0, r0);
		s1 = min(s1, r1);
	} else if (wa > 0.0) {
		s0 = max(s0, r1);
	} else {
		s1 = min(s1, r0);
	}
	s0 = max(s0, 0.0);
	s1 = min(s1, far);
	if (s1 <= s0) {
		return 0.0;
	}
	float mid = (s0 + s1) * 0.5;
	float hw = (s1 - s0) * 0.5;
	float sum = 0.0;
	float at_s = 0.0;
	for (int i = 0; i < looks; i++) {
		float s = mid + hw * gl_x[i >> 1] * ((i & 1) == 0 ? 1.0 : -1.0);
		float k = core(o + w * s);
		if (k > 0.0) {
			k *= gl_w[i >> 1] / ((oa + wa * s + b_back) * b_tan.x) * reached_air(e + d * s);
			sum += k;
			at_s += k * s;
		}
	}
	if (sum <= 0.0) {
		return 0.0;
	}
	// smoke streaming out along it
	vec3 m = o + w * (at_s / sum);
	m = vec3(dot(m, b_axis) * 0.16 - TIME * 0.55, dot(m, b_up) * 0.42, m.z * 0.42);
	return sum * hw * (0.7 + 0.6 * (nn(m) * 0.65 + nn(m * 2.3 + 7.0) * 0.35));
}

vec3 through(vec2 uv, mat4 unproject, float ball_z) {
	float raw = texture(depth_tex, uv).r;
	bool is_sky = raw <= 0.0;
	vec4 v = unproject * vec4(uv * 2.0 - 1.0, max(raw, 1e-7), 1.0);
	// the thing in this pixel lies on the line from the eye through this point of the ball
	vec3 way = at - eye;
	vec3 p = eye + way * ((v.z / v.w) / ball_z);
	vec3 d = normalize(way);
	float mid = -dot(eye, d);
	float q = 1.0 - (dot(eye, eye) - mid * mid);
	float air = 0.0;
	if (q > 0.0) {
		float h = sqrt(q);
		float s0 = max(-mid, -h);
		float s1 = is_sky ? h : min(length(p - eye) - mid, h);
		if (s1 > s0) {
			air = upto(s1, q) - upto(s0, q);
			// slow smoke in it
			vec3 m = (eye + d * ((s0 + s1) * 0.5 + mid)) * vec3(4.0, 5.0, 4.0) + vec3(TIME * 0.03, -TIME * 0.045, 0.0);
			air *= 0.72 + 0.56 * (nn(m) * 0.65 + nn(m * 2.3 + 7.0) * 0.35);
		}
	}
	float t = haze * air + (is_sky ? sky * deep(eye) * smoothstep(-0.05, 0.75, d.y) : surf * deep(p) * (1.0 - indoors(p, 0.0) * indoors(eye, shaft_in)));
	t = t * power + carry_k * carry;
	float tb = 0.0;
	vec3 flat_n = cross(dFdx(p * size), dFdy(p * size));   // (which way the surface looks: made to face the eye)
	flat_n *= dot(flat_n, way * size) > 0.0 ? -1.0 : 1.0;
	if (beam > 0.0) {
		vec3 up = vec3(0.0, centre - heart, 0.0);
		vec3 e = eye * size + up;
		vec3 v = p * size + up;
		vec3 dm = way * size;
		float u = b_eye * eye_in + b_haze * beam_air(e, normalize(dm), is_sky ? 1e5 : length(v - e));
		if (is_sky) {
			u += b_sky * eye_in * smoothstep(-0.05, 0.75, d.y);
		} else {
			float k = core(turned(v));
			if (k > 0.0) {
				float back = step(0.05, dot(normalize(flat_n + 1e-9), normalize(v)));
				u += b_surf * k * reached(v, back);
			}
		}
		tb = u * beam;
	}
	float all = t + tb;
	float held = all > 1e-4 ? limit * (1.0 - exp(-all / limit)) / all : 1.0;
	return exp(-held * (t * ext + tb * b_ext));
}
"""
# How many looks along the line each of the two goes takes: the dark itself 8; the faint embers put back into it, 4 (nobody
# can see the difference in a glow of a few hundredths, and it is a third of the cost).
const LOOKS_8 := """const int looks = 8;
const float gl_x[4] = { 0.1834346425, 0.5255324099, 0.7966664774, 0.9602898565 };
const float gl_w[4] = { 0.3626837834, 0.3137066459, 0.2223810345, 0.1012285363 };"""
const LOOKS_4 := """const int looks = 4;
const float gl_x[2] = { 0.3399810436, 0.8611363116 };
const float gl_w[2] = { 0.6521451549, 0.3478548451 };"""
const MUL := "void fragment() { ALBEDO = through(SCREEN_UV, INV_PROJECTION_MATRIX, VERTEX.z); }"
const ADD := "void fragment() { ALBEDO = ember * (1.0 - through(SCREEN_UV, INV_PROJECTION_MATRIX, VERTEX.z)); }"

static var _mat: ShaderMaterial = null
static var _ball: MultiMesh = null
static var _day := 1.0               # how much daylight the map has for it to drink (NIGHT_KEEP..1)

var _felt := -1.0                    # how deep in it this screen's eye feels (follows the real depth at EASE)
var _shown_day := -1.0
var _power := -1.0
var _beam := -1.0
var _shade := 0.0                    # the beam comes on once it knows its walls (darkhouse_walls.gd)
var walls = null
var turn := 0.0
var _carry := -1.0


static func make() -> MultiMeshInstance3D:
	_light_now()
	var g: MultiMeshInstance3D = load("res://scripts/darkhouse_gloom.gd").new()
	g.name = "Gloom"
	g.multimesh = _mesh()
	g.walls = Walls.new()
	g.material_override = material().duplicate()   # (each tower knows its own walls; the shaders are the same two)
	g.material_override.next_pass = material().next_pass.duplicate()
	for m: ShaderMaterial in [g.material_override, g.material_override.next_pass]:
		m.set_shader_parameter("walls", g.walls.tex)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	g.position = Vector3(0, CENTRE, 0)
	g.scale = Vector3(RADIUS, TALL, RADIUS)
	for m in ["no_collide", "no_grime", "keep_far"]:
		g.set_meta(m, true)
	g.add_to_group("darkhouse_gloom")
	return g


# A MultiMesh of one: Creative measures a piece by its MeshInstance3Ds (editor.gd _local_box), and a pocket 56 m wide
# must not count as the tower's size.
static func _mesh() -> MultiMesh:
	if _ball == null:
		var s := SphereMesh.new()
		s.radius = MESH_R
		s.height = MESH_R * 2.0
		s.radial_segments = 48
		s.rings = 24
		_ball = MultiMesh.new()
		_ball.transform_format = MultiMesh.TRANSFORM_3D
		_ball.mesh = s
		_ball.instance_count = 1
		_ball.set_instance_transform(0, Transform3D.IDENTITY)
	return _ball


# Drawn in two goes: the light taken away (a multiply), then the embers put back (an add).
static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = _pass("blend_mul", MUL, LOOKS_8)
		_mat.next_pass = _pass("blend_add", ADD, LOOKS_4)
	return _mat


static func _pass(blend: String, body: String, looks: String) -> ShaderMaterial:
	var sh: Shader = load("res://scripts/shader_ahead.gd").of(HEAD.replace("%BLEND%", blend).replace("%LOOKS%", looks) + body)
	var m := ShaderMaterial.new()
	m.shader = sh
	m.render_priority = 4   # (after glass, fire, water and clouds; before names and signs, 5 and 6: those stay readable)
	for u: Array in [["surf", SURF], ["haze", HAZE], ["sky", SKY], ["limit", LIMIT], ["carry_k", CARRY], ["ext", EXT], ["b_ext", B_EXT], ["ember", EMBER],
			["size", Vector3(RADIUS, TALL, RADIUS)], ["centre", CENTRE], ["shaft", Vector3(SHAFT[0], SHAFT[1], SHAFT[2])], ["shaft_in", SHAFT_IN],
			["b_surf", B_SURF], ["b_haze", B_HAZE], ["b_eye", B_EYE], ["b_sky", B_SKY], ["b_core", B_CORE], ["b_in", B_IN], ["b_out", B_OUT],
			["b_axis", DH.AXIS], ["b_up", DH.UPV], ["b_tan", Vector2(tan(DH.DAY_H), tan(DH.DAY_V))], ["b_back", DH.DAY_BACK], ["b_reach", DH.DAY_RANGE],
			["heart", DH.GAL + DH.HEART_Y], ["el", Vector2(Walls.EL_TOP, Walls.EL_LOW)], ["thin", Vector2(Walls.THIN[0], Walls.THIN[1])]]:
		m.set_shader_parameter(u[0], u[1])
	return m


# From Graphics._apply_look: the look's own light, and the weather's. A clear or cloudy noon is 1; night, NIGHT_KEEP.
static func set_light(t: Dictionary, w: Dictionary, hell: bool) -> void:
	_day = day_of(t, w, hell)


# (this script may be read, and one built, after the look was set)
static func _light_now() -> void:
	var l: Array = load("res://scripts/graphics.gd").gloom_light
	if not l.is_empty():
		set_light(l[0], l[1], l[2])


static func day_of(t: Dictionary, w: Dictionary, hell: bool) -> float:
	var light := float(t["sun_energy"]) / 1.15 * float(w["sun"]) * 0.6 + float(t["ambient"]) * 0.4
	if hell:
		light *= 0.8   # (the Hellscape's sky is dark already)
	return lerpf(NIGHT_KEEP, 1.0, smoothstep(0.25, 0.95, light))


# How deep in the pocket a point of the world is: 0 outside it, 1 at its middle, with no corner anywhere.
func depth_at(p: Vector3) -> float:
	return deep(global_transform.affine_inverse() * p)


static func deep(u: Vector3) -> float:
	var k := maxf(1.0 - u.length_squared(), 0.0)
	return k * k


# The shader's sum again, for the tests (keep them the same; its smoke at its average): how much red, green and blue comes
# through from a thing at `p` (or the sky that way), seen from `eye`. `beam_k` 0: the pocket alone.
func through(eye_w: Vector3, p_w: Vector3, is_sky: bool, power := 1.0, carry := 0.0, beam_k := 0.0) -> Vector3:
	var inv := global_transform.affine_inverse()
	var eye := inv * eye_w
	var p := inv * p_w
	var d := (p - eye).normalized()
	var mid := -eye.dot(d)
	var q := 1.0 - (eye.length_squared() - mid * mid)
	var air := 0.0
	if q > 0.0:
		var h := sqrt(q)
		var s0 := maxf(-mid, -h)
		var s1 := h if is_sky else minf((p - eye).length() - mid, h)
		if s1 > s0:
			air = _upto(s1, q) - _upto(s0, q)
	var t := HAZE * air + (SKY * deep(eye) * smoothstep(-0.05, 0.75, d.y) if is_sky else SURF * deep(p) * (1.0 - indoors(p) * indoors(eye, SHAFT_IN)))
	t = t * power + CARRY * carry
	var tb := 0.0
	if beam_k > 0.0:
		var e := _from_heart(eye_w)
		var v := _from_heart(p_w)
		var into := beam_at(eye_w)
		var u := B_EYE * into + B_HAZE * _beam_air(e, (v - e).normalized(), 1e5 if is_sky else (v - e).length())
		u += B_SKY * into * smoothstep(-0.05, 0.75, d.y) if is_sky else B_SURF * beam_at(p_w)
		tb = u * beam_k
	var held := LIMIT * (1.0 - exp(-(t + tb) / LIMIT)) / maxf(t + tb, 1e-4)
	var o := (EXT * t + B_EXT * tb) * held
	return Vector3(exp(-o.x), exp(-o.y), exp(-o.z))


func _from_heart(p_w: Vector3) -> Vector3:
	return (get_parent() as Node3D).global_transform.affine_inverse() * p_w - Vector3(0, DH.GAL + DH.HEART_Y, 0)


# How dark the beam is on a point of the world: 1 along its middle, 0 on its outline, past its end and behind a wall.
func beam_at(p_w: Vector3) -> float:
	var v := _from_heart(p_w)
	var k := core(DH.turned(v, turn))
	return k * walls.reached(v) if k > 0.0 else 0.0


static func core(v: Vector3) -> float:
	var a := v.dot(DH.AXIS)
	return (1.0 - smoothstep(B_CORE, 1.0, DH.inside_deep(v))) * smoothstep(1.5, B_IN, a) * (1.0 - smoothstep(B_OUT, 1.0, a / DH.DAY_RANGE))


func _beam_air(e: Vector3, d: Vector3, far: float) -> float:
	var o := DH.turned(e, turn)
	var w := DH.turned(d, turn)
	var oa := o.dot(DH.AXIS)
	var wa := w.dot(DH.AXIS)
	wa = 1e-4 if absf(wa) < 1e-4 else wa
	var s0 := minf((1.5 - oa) / wa, (DH.DAY_RANGE - oa) / wa)
	var s1 := maxf((1.5 - oa) / wa, (DH.DAY_RANGE - oa) / wa)
	var p := Vector3(oa + DH.DAY_BACK, o.z / tan(DH.DAY_H), o.dot(DH.UPV) / tan(DH.DAY_V))
	var q := Vector3(wa, w.z / tan(DH.DAY_H), w.dot(DH.UPV) / tan(DH.DAY_V))
	var a := q.y * q.y + q.z * q.z - q.x * q.x
	a = 1e-5 if absf(a) < 1e-5 else a
	var b := p.y * q.y + p.z * q.z - p.x * q.x
	var disc := b * b - a * (p.y * p.y + p.z * p.z - p.x * p.x)
	if disc <= 0.0:
		return 0.0
	var r0 := minf((-b - sqrt(disc)) / a, (-b + sqrt(disc)) / a)
	var r1 := maxf((-b - sqrt(disc)) / a, (-b + sqrt(disc)) / a)
	if a > 0.0:
		s0 = maxf(s0, r0)
		s1 = minf(s1, r1)
	elif wa > 0.0:
		s0 = maxf(s0, r1)
	else:
		s1 = minf(s1, r0)
	s0 = maxf(s0, 0.0)
	s1 = minf(s1, far)
	if s1 <= s0:
		return 0.0
	var sum := 0.0
	for i in 8:
		var s := (s0 + s1) * 0.5 + (s1 - s0) * 0.5 * float(GL_X[i >> 1]) * (1.0 if i % 2 == 0 else -1.0)
		var k := core(o + w * s)
		if k > 0.0:
			sum += k * float(GL_W[i >> 1]) / ((oa + wa * s + DH.DAY_BACK) * tan(DH.DAY_H)) * walls.reached(e + d * s)
	return sum * (s1 - s0) * 0.5


static func indoors(u: Vector3, more := 0.0) -> float:
	return (1.0 - smoothstep(SHAFT[0], SHAFT[1] + more, Vector2(u.x, u.z).length() * RADIUS)) * (1.0 - smoothstep(SHAFT[2], SHAFT[2] + 0.2, u.y * TALL + CENTRE))


static func _upto(s: float, q: float) -> float:
	return s * (q * q - s * s * (q * 2.0 / 3.0 - s * s * 0.2))


# Towers close together share one dark: two pockets on the same spot are as dark as one, not twice.
func _share() -> float:
	var n := 1.0
	for o in get_tree().get_nodes_in_group("darkhouse_gloom"):
		if o != self and o.is_visible_in_tree() and o.get_world_3d() == get_world_3d():
			var reach: float = (global_basis.get_scale().x + (o as Node3D).global_basis.get_scale().x) * 0.6
			n += clampf(1.0 - global_position.distance_to(o.global_position) / maxf(reach, 0.01), 0.0, 1.0)
	return 1.0 / n


# Is another tower so close that its beam lies on this one's? (They all turn together.) Then they share that too.
func _share_beam() -> float:
	var n := 1.0
	for o in get_tree().get_nodes_in_group("darkhouse_gloom"):
		if o != self and o.is_visible_in_tree() and o.get_world_3d() == get_world_3d():
			n += clampf(1.5 - global_position.distance_to(o.global_position) / 12.0, 0.0, 1.0)
	return 1.0 / n


func _physics_process(_delta: float) -> void:
	if is_visible_in_tree():
		walls.tick(get_node("../DarkBeam"), get_world_3d().direct_space_state, DH.angle_at(DH.now()))


func _process(delta: float) -> void:
	turn = DH.angle_at(DH.shown(delta))
	set_instance_shader_parameter("turn", turn)
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_visible_in_tree():
		_felt = -1.0
		return
	step(depth_at(cam.global_position), minf(delta, 0.1))


# One frame, the eye standing `here` deep.
func step(here: float, delta: float) -> void:
	_felt = here if _felt < 0.0 else move_toward(_felt, here, EASE * delta)
	_shown_day = _day if _shown_day < 0.0 else move_toward(_shown_day, _day, 0.5 * delta)
	var into := 1.0 if _felt >= here else _felt / here
	_put("power", _shown_day * _share() * into)
	_shade = move_toward(_shade, 1.0 if walls.full else 0.0, delta)
	_put("beam", lerpf(B_NIGHT, 1.0, (_shown_day - NIGHT_KEEP) / (1.0 - NIGHT_KEEP)) * smoothstep(0.0, 1.0, _shade) * _share_beam())
	_put("carry", maxf(_felt - here, 0.0) * _shown_day)


func _put(what: String, v: float) -> void:
	var now: float = _power if what == "power" else _beam if what == "beam" else _carry
	if v == now or (absf(v - now) < 0.001 and v > 0.0):
		return
	if what == "power":
		_power = v
	elif what == "beam":
		_beam = v
	else:
		if (v > 0.0) != (now > 0.0):   # (while it clings, the ball is blown up round the camera: always drawn)
			custom_aabb = AABB(Vector3.ONE * -1000.0, Vector3.ONE * 2000.0) if v > 0.0 else AABB()
		_carry = v
	set_instance_shader_parameter(what, v)
