# Cakie's frosting, on the screen of whoever pressed E as Cakie (Ted, Dec 3: "it shoots frosting at the
# player's screen... it drips down and dissolves"). Only that player's own screen: nobody else sees it, and it
# tells nobody anything. A full-screen rect with one canvas shader: a few blobs of buttercream land, runs
# creep down from them, and then the whole lot breaks up and melts away. main.gd adds one per press.
extends CanvasLayer

const LIFE := 3.6   # seconds from splat to gone (a first guess)

const SHADER := """
shader_type canvas_item;
uniform float t = 0.0;        // seconds since it landed
uniform float seed = 0.0;
uniform float aspect = 1.78;
uniform float life = 3.6;

float h(float n) { return fract(sin(n * 91.345 + seed * 17.13) * 43758.5453); }
float hv(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hv(i), hv(i + vec2(1, 0)), f.x), mix(hv(i + vec2(0, 1)), hv(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);
	float land = smoothstep(0.0, 0.08, t);
	float cover = 0.0;     // how much frosting is here
	float shade = 0.0;     // lit from above-left: brighter on the blobs' upper sides
	float which = 0.0;
	for (int i = 0; i < 6; i++) {
		float fi = float(i);
		vec2 c = vec2(mix(0.15, aspect - 0.15, h(fi)), mix(0.12, 0.6, h(fi + 10.0)));
		float r = mix(0.07, 0.16, h(fi + 20.0)) * mix(0.6, 1.0, land);
		vec2 d = p - c;
		float wob = (noise(d * 9.0 + fi * 3.0) - 0.5) * 0.35 * r + sin(atan(d.y, d.x) * 7.0 + fi) * 0.06 * r;
		float blob = smoothstep(r + wob, r + wob - 0.01, length(d));
		// runs: three per blob, hanging from its lower edge, growing down and slowing
		for (int k = 0; k < 3; k++) {
			float fk = float(k);
			float x = c.x + (h(fi * 3.0 + fk + 40.0) - 0.5) * r * 1.4;
			float len = mix(0.08, 0.35, h(fi * 3.0 + fk + 60.0)) * (1.0 - exp(-t * 0.9));
			float w = mix(0.008, 0.02, h(fi * 3.0 + fk + 80.0));
			float top = c.y + r * 0.5;
			float along = clamp((p.y - top) / max(len, 0.001), 0.0, 1.0);
			float wide = w * (1.0 - along * 0.6);
			float run = smoothstep(wide, wide * 0.5, abs(p.x - x)) * step(top, p.y) * step(p.y, top + len);
			float tip = smoothstep(w * 1.5, w * 1.1, length(p - vec2(x, top + len)));   // (a drop at the end)
			blob = max(blob, max(run, tip));
		}
		if (blob > cover) {
			cover = blob;
			shade = clamp(0.5 - dot(normalize(d + 0.0001), vec2(0.6, 0.8)) * 0.5 * length(d) / r, 0.0, 1.0);
			which = h(fi + 30.0);
		}
	}
	// dissolve: from 55% of its life, holes open by noise and grow until nothing is left
	float gone = smoothstep(life * 0.55, life, t);
	float n = noise(p * 14.0) * 0.6 + noise(p * 40.0) * 0.4;
	float keep = smoothstep(gone - 0.08, gone + 0.02, n) * step(0.001, 1.0 - gone);
	float a = cover * keep * 0.92;
	if (a < 0.01) discard;
	vec3 lilac = vec3(0.82, 0.7, 0.95);
	vec3 pink = vec3(0.97, 0.62, 0.76);
	vec3 col = mix(lilac, pink, step(0.5, which));
	col *= 0.82 + 0.3 * shade;
	col += vec3(0.25) * smoothstep(0.8, 0.95, noise(p * 30.0)) * shade;   // (glossy glints)
	col *= mix(1.0, 0.85, smoothstep(gone, gone + 0.12, n) * gone);       // (melting edges go darker)
	COLOR = vec4(col, a);
}
"""

var _rect: ColorRect
var _mat: ShaderMaterial
var _t := 0.0


func _ready() -> void:
	layer = 40
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER)
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	var rng := RandomNumberGenerator.new()   # (never the global one: it shifts seeded test layouts)
	rng.randomize()
	_mat.set_shader_parameter("seed", rng.randf() * 100.0)
	_mat.set_shader_parameter("life", LIFE)
	_rect.material = _mat
	add_child(_rect)
	_update()


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	_update()


func _update() -> void:
	var size := get_viewport().get_visible_rect().size
	_mat.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	_mat.set_shader_parameter("t", _t)
