# What an angel burning in Hellfire sees: the whole view wobbles and swims with heat (main.gd, and the Tutorial's Hellfire).
# "strength" 0 is nothing, 1 the middle of the fire.
extends RefCounted

const SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength = 0.0;
void fragment() {
	float t = TIME;
	vec2 uv = SCREEN_UV;
	// Big slow swirls plus fast shimmer, like looking through a bonfire.
	uv.x += strength * (0.025 * sin(uv.y * 9.0 + t * 3.1) + 0.008 * sin(uv.y * 47.0 + t * 17.0));
	uv.y += strength * (0.02 * sin(uv.x * 7.0 - t * 2.3) + 0.008 * cos(uv.x * 39.0 + t * 13.0));
	// Edges pulled in and out, like the view is breathing.
	uv = mix(uv, vec2(0.5) + (uv - vec2(0.5)) * (1.0 + 0.06 * sin(t * 4.0)), strength);
	vec3 c = textureLod(screen_tex, uv, strength * 1.5).rgb;
	// Hot orange cast and a red glow creeping in from the edges.
	float edge = smoothstep(0.35, 0.75, distance(SCREEN_UV, vec2(0.5)));
	c = mix(c, c * vec3(1.35, 0.8, 0.45) + vec3(0.12, 0.03, 0.0), strength * 0.7);
	c = mix(c, vec3(0.9, 0.25, 0.02), edge * strength * 0.55);
	COLOR = vec4(c, 1.0);
}
"""

static var _shader: Shader


static func material() -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://scripts/shader_ahead.gd").of(SHADER)
	var m := ShaderMaterial.new()
	m.shader = _shader
	return m
