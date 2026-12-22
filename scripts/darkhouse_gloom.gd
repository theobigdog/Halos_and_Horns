# The daytime Darkhouse (Ted, Dec 22: "a daytime map where the dark house creates a darkening effect on a daytime map").
# A placed darkhouse's "gloom" option (Creative: "Drinks daylight", OFF unless ticked) puts a pocket of dying light round
# the tower: far off it is plain day; walking in, the ground, the air and the sky sink into an ember-lit dusk, deepest
# at the tower's foot, and ease back as you walk away.
#
# It is a PLACE, not a filter on the screen. One soft, squashed ball of dark air (RADIUS across the ground, TALL up)
# sits on the tower, and its shader works out for every pixel, from the depth picture:
#   SURF   how deep in the pocket the thing you are looking at stands (the light on it has been drunk)
#   HAZE   how much dark air lies between it and your eye (an exact integral along the line of sight, no steps)
#   SKY    for the sky only: how deep YOU stand, most of all overhead (the horizon keeps a ring of far daylight)
# So from out in the sun the tower stands in a smoky dark dome, and from its foot you look out at a bright world.
# The light is taken away reddest-last (EXT), so what is left is ember-coloured, never purple, and a dim ember light
# (EMBER) is put back into the dark: it never goes black (`through()`, LIMIT).
#
# FAIR (don't break these):
#   * the same for angels and demons, and on every graphics setting: ONE shader, no quality switch, meta "keep_far" so
#     perf.gd never fades it. Don't give Low a cheaper one;
#   * it only knows WHERE a pixel is, never what it belongs to: a disguised demon darkens exactly as the prop beside it.
# CHEAP: it never touches graphics.gd's sky, sun or fog (changing those redraws the sky's light on everything), so
# nothing is rebuilt as you walk, and time of day, the day cycle, weather, the Hellscape sky and the team lean go on
# underneath by themselves. It is only drawn where the ball is on the screen.
# NEVER A JUMP: walking is smooth by distance. After a teleport or a portal, `_process` lets the dark come and go at EASE a
# second: jumping in, it gathers round you; jumping out, what you stood in lifts off the screen (`carry`).
# At night there is no daylight to drink: `set_light` (from Graphics._apply_look) weakens it as the map itself darkens.
# Nothing is sent over the network. Every number here is a FIRST GUESS.
extends MultiMeshInstance3D

const RADIUS := 28.0         # metres from the tower's middle to plain day, along the ground
const TALL := 22.0           # ...and straight up from CENTRE
const CENTRE := 4.0          # how high the pocket's middle sits
const SURF := 2.7            # how much light is gone from things at the very middle (optical depth, before LIMIT)
const HAZE := 1.9            # how dark the air is, looking right through it from one side to the other
const SKY := 2.6             # how much darker still the sky gets over someone at the foot
const LIMIT := 3.2           # the most all of it together can ever add up to (reached softly)
const EXT := Vector3(0.74, 1.3, 1.9)          # red goes last
const EMBER := Vector3(0.03, 0.009, 0.003)    # the light in the dark itself
const SHAFT := [1.65, 2.3, 9.45]   # the tower's own inside (radius, out to the middle of its wall; up to the gallery's floor):
                             # no daylight comes in there to be drunk, and it is dark enough: it stays as it was, for eyes in there.
                             # From outside (eased over SHAFT_IN metres through the doorway) it is as dark as the rest
const SHAFT_IN := 1.4
const EASE := 1.25           # how fast the dark follows a jump (all of it in 0.8 s; running never outpaces it)
const CARRY := 2.4           # how dark the screen still is the moment after jumping from the foot out into the day
const NIGHT_KEEP := 0.22     # what is left of it on a map as dark as night

const MESH_R := 1.04         # (the drawn ball is a little bigger than the pocket: its flat faces must not cut into it)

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
uniform vec3 ember;
instance uniform float power = 1.0;   // how much of it there is (the map's own light, a neighbour's pocket, easing in)
instance uniform float carry = 0.0;   // what still clings to the screen after jumping out
varying vec3 at;                      // this point of the ball, and the eye, in the pocket's own space (radius 1)
varying flat vec3 eye;

void vertex() {
	if (carry > 0.0) {
		VERTEX *= 60.0;   // (round the camera wherever it is, so the whole screen is covered)
	}
	at = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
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
	t = limit * (1.0 - exp(-t / limit));
	return exp(-t * ext);
}
"""
const MUL := "void fragment() { ALBEDO = through(SCREEN_UV, INV_PROJECTION_MATRIX, VERTEX.z); }"
const ADD := "void fragment() { ALBEDO = ember * (1.0 - through(SCREEN_UV, INV_PROJECTION_MATRIX, VERTEX.z)); }"

static var _mat: ShaderMaterial = null
static var _ball: MultiMesh = null
static var _day := 1.0               # how much daylight the map has for it to drink (NIGHT_KEEP..1)

var _felt := -1.0                    # how deep in it this screen's eye feels (follows the real depth at EASE)
var _shown_day := -1.0
var _power := -1.0
var _carry := -1.0


static func make() -> MultiMeshInstance3D:
	var g: MultiMeshInstance3D = load("res://scripts/darkhouse_gloom.gd").new()
	g.name = "Gloom"
	g.multimesh = _mesh()
	g.material_override = material()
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
		_mat = _pass("blend_mul", MUL)
		_mat.next_pass = _pass("blend_add", ADD)
	return _mat


static func _pass(blend: String, body: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = HEAD.replace("%BLEND%", blend) + body
	var m := ShaderMaterial.new()
	m.shader = sh
	m.render_priority = 4   # (after glass, fire, water and clouds; before names and signs, 5 and 6: those stay readable)
	for u: Array in [["surf", SURF], ["haze", HAZE], ["sky", SKY], ["limit", LIMIT], ["carry_k", CARRY], ["ext", EXT], ["ember", EMBER],
			["size", Vector3(RADIUS, TALL, RADIUS)], ["centre", CENTRE], ["shaft", Vector3(SHAFT[0], SHAFT[1], SHAFT[2])], ["shaft_in", SHAFT_IN]]:
		m.set_shader_parameter(u[0], u[1])
	return m


# From Graphics._apply_look: the look's own light, and the weather's. A clear or cloudy noon is 1; night, NIGHT_KEEP.
static func set_light(t: Dictionary, w: Dictionary, hell: bool) -> void:
	_day = day_of(t, w, hell)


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
# through from a thing at `p` (or the sky that way), seen from `eye`.
func through(eye_w: Vector3, p_w: Vector3, is_sky: bool, power := 1.0, carry := 0.0) -> Vector3:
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
	t = LIMIT * (1.0 - exp(-t / LIMIT))
	return Vector3(exp(-t * EXT.x), exp(-t * EXT.y), exp(-t * EXT.z))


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


func _process(delta: float) -> void:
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
	_put("carry", maxf(_felt - here, 0.0) * _shown_day)


func _put(what: String, v: float) -> void:
	var now: float = _power if what == "power" else _carry
	if v == now or (absf(v - now) < 0.001 and v > 0.0):
		return
	if what == "power":
		_power = v
	else:
		if (v > 0.0) != (now > 0.0):   # (while it clings, the ball is blown up round the camera: always drawn)
			custom_aabb = AABB(Vector3.ONE * -1000.0, Vector3.ONE * 2000.0) if v > 0.0 else AABB()
		_carry = v
	set_instance_shader_parameter(what, v)
