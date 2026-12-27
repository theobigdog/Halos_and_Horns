# A darkhouse's beam has caught this screen's own angel (darkhouse.gd tick_blind, from main.gd). A full-screen canvas
# shader on THIS screen only: nobody else sees it and nothing is sent. It never flashes: the dark eases in over IN
# seconds, holds, and eases out over OUT, closing in from the edges with slow smoke curling in it, so the middle is the
# last to go and the first to come back. "flame": the same, sooty brown with a faint ember glow at the edges (still dark,
# never bright). Frees itself at the end. Numbers are first guesses.
extends CanvasLayer

const IN := 0.6
const OUT := 0.9
const DEEP := 0.85   # the darkest it gets (a first guess: you can still just make out where you are)

const SHARE := 0.4    # by a "Drinks daylight" darkhouse the beam's own night is on the screen too: the blinding is this much
                     # lighter in its very middle, and takes over as it moves off, so the two together are never black

const SHADER := """
shader_type canvas_item;
uniform float k = 0.0;          // 0..1: how far in the dark has come
uniform float t = 0.0;          // seconds (the smoke's drift)
uniform float aspect = 1.78;
uniform bool flame = false;
uniform float deep = 0.93;
uniform vec3 dark = vec3(0.012, 0.0, 0.022);
float hh(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float nn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1.0, 0.0)), f.x), mix(hh(i + vec2(0.0, 1.0)), hh(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * aspect, UV.y - 0.5);
	float r = length(p) / (0.5 * length(vec2(aspect, 1.0)));      // 0 in the middle, 1 in the corners
	vec2 q = p * 3.0 + vec2(t * 0.12, -t * 0.08);
	float sm = nn(q) * 0.6 + nn(q * 2.3 + 5.0) * 0.4;
	// the edge of the dark: it closes in from the rim as k grows, ragged with smoke
	float front = 1.15 - k * 1.25 + (sm - 0.5) * 0.25;
	float a = smoothstep(front - 0.35, front + 0.05, r);
	a = max(a, k * deep * (0.88 + 0.12 * sm));
	a = clamp(a * min(1.0, k * 1.6), 0.0, min(deep + 0.1 * r, 0.97));   // (the middle never quite black)
	vec3 col = flame ? vec3(0.05, 0.025, 0.012) : dark;
	if (flame) {
		col += vec3(0.22, 0.06, 0.01) * smoothstep(0.75, 1.1, r) * (0.6 + 0.4 * sm) * k;   // (embers at the rim, dim)
	}
	COLOR = vec4(col * (0.85 + 0.3 * sm), a);
}
"""

var flame := false
var life := 2.0
var night: Node3D = null   # that darkhouse's darkhouse_gloom.gd node (null: a plain beam)
var _rect: ColorRect
var _mat: ShaderMaterial
var _t := 0.0


func _ready() -> void:
	layer = 39   # (under Cakie's frosting, over the world)
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = _shader()
	_mat.set_shader_parameter("flame", flame)
	_mat.set_shader_parameter("deep", DEEP)
	if night != null:
		_mat.set_shader_parameter("dark", Vector3(0.02, 0.008, 0.003))   # (ember-black, as its beam)
	_rect.material = _mat
	add_child(_rect)
	_apply()


static var _sh: Shader


static func _shader() -> Shader:
	if _sh == null:
		_sh = load("res://scripts/shader_ahead.gd").of(SHADER)
	return _sh


# How far in the dark is at `t` seconds of a blinding `life` long: eased in, held, eased out (no step anywhere).
static func amount(t: float, life_s: float) -> float:
	return smoothstep(0.0, IN, t) * (1.0 - smoothstep(maxf(life_s - OUT, IN), life_s, t))


# The darkest it gets with the eye `into` (0..1) the beam's own night.
static func deepest(into: float) -> float:
	return DEEP - SHARE * into


func _process(delta: float) -> void:
	_t += delta
	_apply()
	if _t >= life:
		queue_free()


func _apply() -> void:
	var vs := get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(16, 9)
	_mat.set_shader_parameter("aspect", vs.x / maxf(vs.y, 1.0))
	_mat.set_shader_parameter("t", _t)
	if is_instance_valid(night) and get_viewport() != null and get_viewport().get_camera_3d() != null:
		_mat.set_shader_parameter("deep", deepest(night.beam_at(get_viewport().get_camera_3d().global_position)))
	_mat.set_shader_parameter("k", amount(_t, life))
