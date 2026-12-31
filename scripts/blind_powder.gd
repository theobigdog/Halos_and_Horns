# A cloud of Blinding Powder (Ted, Dec 17: "It leaves a cloud of dust floating above the ground. If an angel is exposed
# to it, there is a fiery flash or something and their screen goes completely white, and then gradually returns to full
# color"). main.gd decides where it hangs and who walked into it; here is the cloud, the flash (`flash`) and what the
# blinded angel sees (WHITE_SHADER, on main's white_rect). No particles: billboards moved by the shader.
# Sounds are Hellfire's whoosh and burst at other pitches (already made at start-up).
extends Node3D

const Sfx = preload("res://scripts/sfx.gd")
const Effects = preload("res://scripts/effects.gd")
const Fire = preload("res://scripts/fire.gd")
const FireSounds = preload("res://scripts/fire_sounds.gd")
const SoftFlashes = preload("res://scripts/soft_flashes.gd")   # (the switch "Softer flashes")

const GROW := 0.5
const THIN := 1.2         # seconds it takes to thin away at the end
const FLASH_TIME := 0.45
const PUFF_DB := -20.0
const FLASH_DB := -10.0

var radius := 1.6
var life_time := 8.0
var _age := 0.0
var _dust: MeshInstance3D

static var _cache := {}

const DUST_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_never, blend_mix, skip_vertex_transform, fog_disabled, shadows_disabled, specular_disabled;   // (lit: unshaded, the dust glowed at night)
instance uniform float seed = 0.0;
instance uniform float amount = 1.0;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec2 uvv;
varying float sd;
varying float glint;
float h2(ivec2 p) {
	uint n = uint(p.x) * 1597334677u ^ uint(p.y) * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 65535u) / 65535.0;
}
float vn(vec2 x) {
	ivec2 i = ivec2(floor(x));
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + ivec2(1, 0)), f.x), mix(h2(i + ivec2(0, 1)), h2(i + ivec2(1, 1)), f.x), f.y);
}
void vertex() {
	float s = COLOR.r;
	glint = step(0.55, s);
	float ang = COLOR.g * 6.2831853 + TIME * (0.1 + 0.14 * s) + seed;
	float r = mix(0.12, 0.72, fract(s * 7.7)) * mix(0.5, 1.0, amount);
	float y = (fract(s * 13.3 + COLOR.b * 3.1) - 0.5) * 0.65 + 0.06 * sin(TIME * 0.8 + s * 31.0);
	vec4 v = MODELVIEW_MATRIX * vec4(cos(ang) * r, y, sin(ang) * r, 1.0);
	float m = length(MODEL_MATRIX[0].xyz);
	float sz = (glint > 0.5 ? 0.085 : 0.8 + 0.3 * COLOR.b) * m * mix(0.5, 1.0, amount);
	VERTEX = v.xyz + vec3((UV - 0.5) * sz, 0.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + vec3(0.0, 0.0, 0.6));
	uvv = UV;
	sd = s;
}
void fragment() {
	vec2 p = uvv - 0.5;
	float d = length(p) * 2.0;
	if (glint > 0.5) {
		// sparks of the stuff catching the light: this is what warns an angel who looks
		float tw = pow(0.5 + 0.5 * sin(TIME * (3.0 + sd * 5.0) + sd * 91.0), 3.0);
		float star = max(0.0, 1.0 - d) * (0.35 + 0.65 * (1.0 - smoothstep(0.0, 0.16, min(abs(p.x), abs(p.y)))));
		ALBEDO = vec3(0.0);
		EMISSION = mix(vec3(2.2, 0.8, 0.18), vec3(2.4, 2.0, 1.3), tw);
		ALPHA = clamp(star * (0.25 + tw), 0.0, 1.0) * amount;
	} else {
		float n = vn(p * 4.5 + vec2(sd * 37.0, TIME * 0.12)) * 0.6 + vn(p * 10.0 + vec2(TIME * 0.09, sd * 19.0)) * 0.4;
		float body = (1.0 - smoothstep(0.15, 1.0, d + (n - 0.5) * 0.7)) * (1.0 - smoothstep(0.8, 1.0, d));
		vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
		float soft = clamp((VERTEX.z - v.z / v.w) / 0.35, 0.0, 1.0);
		ALBEDO = mix(vec3(0.34, 0.16, 0.12), vec3(0.86, 0.6, 0.36), n * 0.75 + uvv.y * 0.3);
		ROUGHNESS = 1.0;
		ALPHA = body * 0.3 * amount * soft;
	}
}
"""

# What a blinded angel sees: all white, then a washed-out grey world, then its colours again.
const WHITE_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float white = 0.0;
uniform float grey = 0.0;
void fragment() {
	vec3 c = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	c = mix(c, vec3(dot(c, vec3(0.299, 0.587, 0.114))), grey);
	COLOR = vec4(mix(c, vec3(1.0), white), 1.0);
}
"""


static func _mat() -> ShaderMaterial:
	if not _cache.has("dust"):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(DUST_SHADER)
		var m := ShaderMaterial.new()
		m.shader = sh
		_cache["dust"] = m
	return _cache["dust"]


static func white_material() -> ShaderMaterial:
	if not _cache.has("white"):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(WHITE_SHADER)
		var m := ShaderMaterial.new()
		m.shader = sh
		_cache["white"] = m
	return _cache["white"]


# What a blinded angel sees right now, on a ColorRect with that material: `sight` is Skills.blind_look's. With "Softer flashes" black lies
# over it, as thick as the white is: gray instead. That makes every dot darker by the same share, what shines through the white as much as
# the white itself, so nobody makes out more than on a white screen, or sooner (fair play).
static func veil(rect: ColorRect, sight: Vector2) -> void:
	var m := rect.material as ShaderMaterial
	m.set_shader_parameter("white", sight.x)
	m.set_shader_parameter("grey", sight.y)
	var over := rect.get_node_or_null("Softer") as ColorRect
	if over == null:
		over = ColorRect.new()
		over.name = "Softer"
		over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		over.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.add_child(over)
	over.visible = SoftFlashes.on
	over.color = Color(0.0, 0.0, 0.0, sight.x * (1.0 - SoftFlashes.GRAY))


static func _cloud() -> MeshInstance3D:
	var n: int = [26, 40, 56][clampi(Effects.quality, 0, 2)]
	var mi := MeshInstance3D.new()
	mi.mesh = Fire._quads("powder%d" % n, n, 2929, AABB(Vector3(-1.5, -1.2, -1.5), Vector3(3, 2.4, 3)))
	mi.material_override = _mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _ready() -> void:
	_dust = _cloud()
	_dust.scale = Vector3.ONE * radius
	_dust.set_instance_shader_parameter("seed", fposmod(global_position.x * 1.3 + global_position.z * 2.1, 6.28))
	_dust.set_instance_shader_parameter("amount", 0.0)
	add_child(_dust)
	_say(self, FireSounds.whoosh(), PUFF_DB, 0.65)


static func _say(on: Node3D, stream: AudioStream, db: float, pitch: float) -> void:
	var v := AudioStreamPlayer3D.new()
	v.unit_size = 6.0
	v.max_distance = 60.0
	v.volume_db = db
	v.pitch_scale = pitch
	Sfx.put(v, stream)
	on.add_child(v)
	v.play()


func _process(delta: float) -> void:
	_age += delta
	if _age >= life_time:
		queue_free()
		return
	_dust.set_instance_shader_parameter("amount",
			smoothstep(0.0, GROW, _age) * clampf((life_time - _age) / THIN, 0.0, 1.0))


# The dust going off round an angel who walked into it: a ball of fire-white light that swells and is gone.
static func flash(parent: Node, at: Vector3) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = at
	var ball := MeshInstance3D.new()
	ball.mesh = Fire._sphere(16)
	ball.material_override = Fire._shader("core", Fire.CORE_SHADER)
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ball)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.8, 0.5)
	lamp.omni_range = 7.0
	lamp.light_specular = 0.0
	lamp.light_volumetric_fog_energy = 0.0
	root.add_child(lamp)
	var step := func(k: float) -> void:
		var left := SoftFlashes.pop(k)
		ball.scale = Vector3.ONE * lerpf(0.3, 1.5, sqrt(k))
		ball.set_instance_shader_parameter("power", 5.0 * left)
		lamp.light_energy = 6.0 * left
	step.call(0.0)
	_say(root, FireSounds.ignite(), FLASH_DB, 1.6)
	var tw := root.create_tween()
	tw.tween_method(step, 0.0, 1.0, FLASH_TIME)
	tw.tween_interval(1.5)   # (the sound rings out)
	tw.tween_callback(root.queue_free)
	return root


# fx_warmup.gd: the dust, tiny, and the white-out's own shader on a 2 px square of the screen.
static func warm_node() -> Node3D:
	var n := Node3D.new()
	n.add_child(_cloud())
	n.scale = Vector3.ONE * 0.002
	var layer := CanvasLayer.new()
	var r := ColorRect.new()
	r.size = Vector2(2, 2)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = white_material()
	layer.add_child(r)
	n.add_child(layer)
	return n
