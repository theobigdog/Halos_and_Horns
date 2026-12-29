# Daylight on the desk of Box 27: it falls through a window with snow coming down outside. Lies over the whole desk and changes the
# colors of what is under it: darker between the panes, warmer in them.
extends ColorRect

const CODE := "shader_type canvas_item;
render_mode unshaded;
uniform sampler2D under : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec2 room = vec2(480.0, 270.0);   // the desk, 270 high
uniform float now = 0.0;

float edge(float x) { return 0.5 + 0.5 * tanh(x / 3.4 * 1.18); }

float panes(vec2 p) {
	vec2 q = p - vec2(room.x * 0.5, room.y * 0.02);
	q = vec2(q.x + 0.42 * q.y, q.y - 0.16 * q.x) / 1.0672;
	float n = max(4.0, ceil(room.x / 108.0) - 1.0);
	float x = q.x + n * 46.0 - 34.0;
	float a = floor((x + 4.0) / 92.0);
	float across = 0.0;
	for (int i = -1; i <= 1; i++) {
		float c = a + float(i);
		if (c >= 0.0 && c < n) across += edge(x - c * 92.0) - edge(x - c * 92.0 - 84.0);
	}
	float down = 0.0;
	for (int b = 0; b < 2; b++) {
		float y = q.y + 6.0 - float(b) * 132.0;
		down += edge(y) - edge(y - 123.0);
	}
	return clamp(across, 0.0, 1.0) * clamp(down, 0.0, 1.0);
}

vec3 dice(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

// The shadows of the flakes: one in every 36 by 36, each column at a speed of its own.
float snow(vec2 p) {
	float light = 1.0;
	float col = floor(p.x / 36.0);
	for (int i = -1; i <= 1; i++) {
		float c = col + float(i);
		vec3 k = dice(vec2(c, 7.0));
		float y = p.y - now * (12.0 + 26.0 * k.x) + k.y * 400.0;
		float row = floor(y / 36.0);
		for (int j = -1; j <= 1; j++) {
			vec3 f = dice(vec2(c, row + float(j)));
			vec2 at = vec2((c + 0.2 + 0.6 * f.x) * 36.0 + sin(now * (0.3 + f.z) / 1.7 + f.y * 6.3) * 5.0, (row + float(j) + 0.2 + 0.6 * f.y) * 36.0);
			float r = (0.7 + 2.1 * f.z) * 2.1;
			light *= 1.0 - 0.5 * pow(clamp(1.0 - length(vec2(p.x, y) - at) / r, 0.0, 1.0), 1.3);
		}
	}
	return light;
}

void fragment() {
	vec2 p = UV * room;
	float pane = panes(p);
	vec3 c = texture(under, SCREEN_UV).rgb * mix(vec3(0.859, 0.839, 0.839), vec3(1.0), pane * snow(p));
	vec3 sun = 2.0 * vec3(1.0, 0.957, 0.839) - 1.0;
	COLOR = vec4(c + 0.41 * pane * sun * (sqrt(c) - c), 1.0);
}"

static var _shader: Shader


func _init() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var m := ShaderMaterial.new()
	m.shader = _shader
	material = m
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if size.y > 1.0:
		material.set_shader_parameter("room", Vector2(270.0 * size.x / size.y, 270.0))
	material.set_shader_parameter("now", fmod(Time.get_ticks_msec() / 1000.0, 3600.0))


# (fx_warmup.gd: its shader is ready before somebody opens the box)
static func warm_node() -> Control:
	var c := new()
	c.size = Vector2(8, 8)
	return c
