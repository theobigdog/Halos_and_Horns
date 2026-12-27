# The Infernal Dragon's fire breath (Ted, Dec 16: "add fire animation from the Infernal Dragon's mouth once in a while.
# The same color as whatever flame he has selected if possible"). Looks only: no gameplay, no sound, no light.
#   - **Who:** any demon body wearing the Infernal Dragon's head (his head brings his body). Dressed in Characters._build
#     beside the full-set aura, from the outfit every game already has (s_looks): its colour is the flame he wears
#     (Characters.trail_color), so a blue-flame dragon breathes blue fire. **Nothing is sent.**
#   - **When:** now and then, during one of his own idle gapes (mouth_rig.gd: only standing about, never on the move):
#     once his jaw is well open and his own cooldown (WAIT, from this body's own RandomNumberGenerator) has run out, a
#     jet of BREATH seconds rolls out of his mouth; it stops early if his jaw shuts. Every screen times it on its own.
#   - **Never a giveaway:** shown only as SetAuras shows an aura: on a player's body (a "snow_walker" up the tree, a
#     minion too: a decoy dressed as its owner must look like him) who is not disguised or invisible
#     (SetAuras.hidden_for) and is shown; or in the Wardrobe's preview. Not on the title, the baked pictures or tools.
#     A disguise or Invisibility mid-breath hides it at once.
#   - **Cheap and gentle:** ONE MultiMesh of camera-facing quads (SPRITES; Low graphics about half), moved in the shader
#     from TIME and their own random numbers; one material per dragon (his colour, and when this breath began and
#     ended, so the jet leaves his mouth and its tail follows it out). Sprites fade in and out over their lives and never
#     shrink under ~2 px (they dim instead); the hottest core stays near the auras' brightness; nothing strobes.
# Use: Characters._build calls DragonBreath.dress(rig, outfit, role). Tools: DragonBreath.demo = true (always breathing).
extends Node3D

const Effects = preload("res://scripts/effects.gd")
const SetAuras = preload("res://scripts/set_auras.gd")
const K = preload("res://scripts/tall/tall_kit.gd")
const DH = preload("res://scripts/tall/infernal_dragon_head.gd")

const HEAD := "InfernalDragon"
const SPRITES := 56
const LOW_SHARE := 0.55
const WAIT := Vector2(10.0, 22.0)      # seconds between breaths (first guesses)
const FIRST := Vector2(4.0, 12.0)      # before his first
const BREATH := Vector2(1.1, 1.8)      # how long one lasts
const OPEN := 0.55                     # how far his jaw must be open (mouth_rig's 0..1) to start one
const SHUT := 0.25                     # ... and below this it stops
# the jet in model space (tall body units, at rest): from just inside the tip of his snout, between the jaws, forward and
# a little down
const MOUTH := Vector3(0.0, 2.04, 0.3) + DH.HEAD_OFF
const AIM := Vector3(0.0, -0.28, 1.0)

static var demo := false               # tools: always breathing, wherever it is
static var _shader: Shader
static var _quad_mesh: QuadMesh

var color := Color("#d23a1e")
var _mmi: MultiMeshInstance3D
var _mat: ShaderMaterial
var _mouth: Node = null
var _walker: Node = null
var _stage := false
var _found := false
var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _left := -1.0                      # seconds of this breath still to go (-1: not breathing)
var _t := 0.0                          # this node's own clock (seconds)
var _on_at := -100.0                   # when this breath began, and ended (on _t)
var _off_at := -50.0


# Dresses a body built for this outfit with his breath, if it wears the Infernal Dragon's head. Returns the body.
static func dress(rig: Node3D, o: Dictionary, role: String) -> Node3D:
	if rig == null or role != "demon":
		return rig
	var C = load("res://scripts/characters.gd")
	if C.body_piece(str(o.get("head", "")).get_slice(":", 0)) != HEAD:
		return rig
	var n: Node3D = load("res://scripts/dragon_breath.gd").new()
	n.name = "DragonBreath"
	n.color = C.trail_color(role, o)
	rig.add_child(n)
	return rig


static func _quad() -> QuadMesh:
	if _quad_mesh == null:
		_quad_mesh = QuadMesh.new()
		_quad_mesh.size = Vector2.ONE
	return _quad_mesh


static func material(col: Color) -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://scripts/shader_ahead.gd").of(SHADER)
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.render_priority = 1
	m.set_shader_parameter("flame_col", col)
	m.set_shader_parameter("on_t", 100.0)
	m.set_shader_parameter("off_t", -1.0)
	return m


static func _multimesh(n: int, rng: RandomNumberGenerator) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _quad()
	mm.instance_count = n
	for i in n:
		# (x: its phase, spread evenly; y, z its own random numbers; w spare)
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color((i + rng.randf()) / n, rng.randf(), rng.randf(), 0.0))
	return mm


# The material drawn once, tiny (fx_warmup.gd puts it in front of a new camera).
static func warm_node() -> Node3D:
	var root := Node3D.new()
	root.scale = Vector3.ONE * 0.002
	var mmi := MultiMeshInstance3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	mmi.multimesh = _multimesh(4, rng)
	mmi.material_override = material(Color("#d23a1e"))
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 4.0
	root.add_child(mmi)
	return root


func _ready() -> void:
	_rng.seed = hash(HEAD) ^ get_instance_id()   # (two dragons side by side don't breathe together)
	_wait = _rng.randf_range(FIRST.x, FIRST.y)
	var sk: Skeleton3D = null
	for s in get_parent().find_children("*", "Skeleton3D", true, false):
		sk = s
		break
	if sk == null or sk.find_bone("head") < 0:
		queue_free()
		return
	var n: int = maxi(4, int(round(SPRITES * (LOW_SHARE if clampi(Effects.quality, 0, 2) == 0 else 1.0))))
	_mat = material(color)
	_mmi = MultiMeshInstance3D.new()
	_mmi.name = "Sprites"
	_mmi.multimesh = _multimesh(n, _rng)
	_mmi.material_override = _mat
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_mmi.custom_aabb = AABB(Vector3(-1.2, -1.2, -0.3), Vector3(2.4, 2.4, 3.2))   # (model units: everything the shader places)
	_mmi.visible = false
	# on the head bone, at his mouth, its +Z down the jet (as K.hang hangs a model-space piece)
	var z := AIM.normalized()
	var x := Vector3.UP.cross(z).normalized()
	var att := BoneAttachment3D.new()
	att.name = "DragonBreathMount"
	att.bone_name = "head"
	sk.add_child.call_deferred(att)
	_mmi.transform = K.space("head") * Transform3D(Basis(x, z.cross(x), z), MOUTH)
	att.add_child(_mmi)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PARENTED or what == NOTIFICATION_ENTER_TREE:
		_found = false   # (a capsule adopting the built body moves this to it: look again)


func _process(delta: float) -> void:
	step(delta)


# One frame (tests call it themselves).
func step(delta: float) -> void:
	if _mmi == null:
		return
	_t += delta
	var on := wanted()
	if _mmi.visible != on:
		_mmi.visible = on
	if demo:
		_mat.set_shader_parameter("on_t", 100.0)
		_mat.set_shader_parameter("off_t", -1.0)
		return
	if not on:
		_left = -1.0
		_off_at = _t - 50.0     # (nothing of an old breath comes back when it shows again)
		_mat.set_shader_parameter("off_t", 50.0)
		return
	var jaw := _jaw()
	if _left < 0.0:
		_wait -= delta
		if _wait <= 0.0 and jaw >= OPEN:
			_left = _rng.randf_range(BREATH.x, BREATH.y)
			_on_at = _t
	else:
		_left -= delta
		if _left <= 0.0 or jaw < SHUT:
			_left = -1.0
			_off_at = _t
			_wait = _rng.randf_range(WAIT.x, WAIT.y)
	_mat.set_shader_parameter("on_t", minf(_t - _on_at, 100.0))
	_mat.set_shader_parameter("off_t", -1.0 if _left >= 0.0 else minf(_t - _off_at, 50.0))


# Should it show now? (as SetAuras.wanted)
func wanted() -> bool:
	var p := get_parent() as Node3D
	if p == null or not p.is_visible_in_tree():
		return false
	if demo or SetAuras.preview:
		return true
	if not _found:
		_find()
	if is_instance_valid(_walker):
		return not SetAuras.hidden_for(_walker) and (SetAuras.ON_MINIONS or not SetAuras._is_minion(_walker))
	return _stage


func _find() -> void:
	_found = true
	_walker = null
	_stage = false
	_mouth = null
	var n := get_parent()
	while n != null:
		if n.is_in_group("snow_walker"):
			_walker = n
			return
		if n.has_meta("set_aura_stage") or (n is SubViewportContainer and n.has_method("show_outfit")):
			_stage = true
			return
		n = n.get_parent()


# How far his jaw is open (mouth_rig.gd's, 0 shut .. 1 its widest; 0 with none).
func _jaw() -> float:
	if _mouth == null or not is_instance_valid(_mouth):
		_mouth = get_parent().get_node_or_null("Mouth")
	if _mouth == null:
		return 0.0
	var v = _mouth.get("mouth")
	return float(v) if v != null else 0.0


# The sprites, in the jet's own space (model units: its +Z down the jet from his mouth, +Y about up). Each quad's
# INSTANCE_CUSTOM: x its phase, y and z its own random numbers. A sprite lives P seconds, is born again with new random
# numbers (a whole-number hash of its life's count), travels out and spreads, cooling from a hot core through his
# flame's colour to soot that rises a little. `on_t` / `off_t`: seconds since this breath began / ended (-1 while it
# lasts): only sprites born inside it show, so the jet rolls out of his mouth and its tail follows it away.
# Premultiplied: ALBEDO = colour * coverage, ALPHA = coverage * (1 - glow).
const SHADER := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 flame_col : source_color = vec4(0.82, 0.23, 0.12, 1.0);
uniform float on_t = 100.0;
uniform float off_t = -1.0;
const float P = 0.62;      // a sprite's life (s)
const float REACH = 1.7;   // how far the jet carries (model units)
varying vec2 uvv;
varying vec4 md;           // x its age 0..1, y a random number for this life, z its heat, w how much shows
varying float vsz;

uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float hf(float cy, float s) { return float(ih(uint(int(cy) + 7919) ^ ih(uint(int(s * 65536.0)) + 2654435769u)) & 16777215u) / 16777215.0; }
float h3(vec3 p) { ivec3 c = ivec3(floor(p)); return float(ih(uint(c.x) ^ ih(uint(c.y) ^ ih(uint(c.z) + 374761393u))) & 16777215u) / 16777215.0; }
float vnoise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
			mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float t = TIME / P + c.x;
	float cy = floor(t);
	float age = fract(t);
	float rnd = hf(cy, c.z);
	float born = age * P;      // seconds since it was born
	float fade = smoothstep(0.0, 0.05, age) * (1.0 - smoothstep(0.6, 1.0, age));
	// only what was born during this breath (soft edges: no pop)
	fade *= smoothstep(0.0, 0.05, on_t - born);
	if (off_t >= 0.0) {
		fade *= smoothstep(0.0, 0.05, born - off_t);
	}
	// out along the jet, slowing as it goes; spreading into a cone; the sooty end lifting
	float d = REACH * pow(age, 0.7) * (0.85 + 0.3 * hf(cy, c.y)) - 0.04;   // (from just inside his mouth)
	float an = 6.2832 * hf(cy, c.z + 0.37);
	float sp = (0.01 + 0.17 * age) * REACH * sqrt(hf(cy, c.y + 0.61));
	vec3 pc = vec3(cos(an) * sp, sin(an) * sp + 0.22 * age * age, d);
	pc.x += (vnoise(vec3(d * 3.0, TIME * 1.5, rnd * 9.0)) - 0.5) * 0.12 * age;
	float sz = mix(0.12, 0.52, pow(age, 0.7)) * (0.8 + 0.4 * rnd);
	vec2 asp = vec2(0.75, 1.0);
	// to the camera: stretched along the jet as it looks on screen
	vec3 vc = (MODELVIEW_MATRIX * vec4(pc, 1.0)).xyz;
	float s = sz * length(MODEL_MATRIX[1].xyz);
	float dist = max(-vc.z, 0.05);
	float px = 2.0 * dist / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float k = max(1.0, px * 2.0 / max(s * min(asp.x, asp.y), 1e-5));   // (never under ~2 px: it dims instead)
	fade *= 1.0 / (k * k) * (1.0 - smoothstep(25.0, 38.0, dist));
	vec3 fw = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz;
	vec2 u2 = length(fw.xy) > 1e-3 ? normalize(fw.xy) : vec2(0.0, 1.0);
	u2 = normalize(mix(vec2(0.0, 1.0), u2, smoothstep(0.05, 0.4, length(fw.xy) / max(length(fw), 1e-4))));
	vec2 r2 = vec2(u2.y, -u2.x);
	vec2 o = VERTEX.xy;
	uvv = o * 2.0;
	VERTEX = vc + vec3((r2 * o.x * asp.x + u2 * o.y * asp.y) * s * k, 0.0);
	vsz = s * k;
	md = vec4(age, rnd, 1.12 - 1.05 * age - 0.25 * rnd * age, fade);
}

void fragment() {
	vec2 p = uvv;
	float age = md.x;
	float rnd = md.y;
	float heat = md.z;
	// a ragged billow
	float n1 = vnoise(vec3(p * 1.8 + rnd * 11.0, TIME * 2.2 + rnd * 5.0));
	float n2 = vnoise(vec3(p * 4.0 - rnd * 7.0, TIME * 3.1));
	float e = length(p * vec2(1.0, 0.85)) + (n1 - 0.5) * 0.75 + (n2 - 0.5) * 0.3;
	float a = 1.0 - smoothstep(0.3, 0.95, e);
	float k = heat + (0.55 - e) * 0.35;
	// his flame's colour (as the uniform gives it, linear): soot -> the flame -> a hot core
	vec3 fc = flame_col.rgb;
	vec3 hot = mix(fc, vec3(1.0, 0.9, 0.66), 0.3) * 1.25;
	vec3 col = mix(fc * 0.05 + vec3(0.01), fc * 1.05, smoothstep(0.05, 0.4, k));
	col = mix(col, hot, smoothstep(0.78, 1.08, k));
	float glow = 0.5 * smoothstep(0.35, 0.85, k);
	a *= mix(0.55, 1.0, smoothstep(0.1, 0.5, k));   // (the soot thinner)
	a *= 1.0 - smoothstep(0.9, 1.0, max(abs(p.x), abs(p.y)));
	vec4 sv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	a *= clamp((VERTEX.z - sv.z / sv.w) / max(0.4 * vsz, 0.02), 0.0, 1.0);
	a = clamp(a * md.w, 0.0, 1.0);
	if (a < 0.002) {
		discard;
	}
	ALBEDO = col * a;
	ALPHA = a * (1.0 - glow);
}
"""
