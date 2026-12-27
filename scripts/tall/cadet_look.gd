# The Oddest Cadet's look (Dec 26): what the angel (cadet_angel.gd) and the demon (cadet_demon.gd) share, so the suit, the
# helmet, the wings, the crowns, the blessing, the flame and the auras are one instrument. A space cadet whose flight suit
# is a modular synthesizer. The angel is the clean signal: ivory, walnut, warm amber lights, soft round waves. The demon is
# the same patch overdriven: charcoal, plum, hot magenta and orange lights, waves clipped square.
#   - VARIANTS: the colors as seen (hex), by the piece's own words;
#   - wave(): one turn of the cadet's wave (GDScript; WAVE has the same in GLSL): shape 0 sine .. 1 triangle .. 2 square ..
#     3 saw, in between a blend. Every edge is eased, so nothing flickers;
#   - LED: a small light behind a lens, and STEP: a sequencer's running light, slow and soft.
# Light rules, the whole set's: no flashes; a light swells and fades over a third of a second or more; glow stays under
# EMISSION 1.6 so the bloom never blots.
extends RefCounted

const VARIANTS := {
	"angel": {
		"suit": "#e2dccf", "suit_shade": "#9a9488", "panel": "#2b2b31", "panel_hi": "#4a4a54", "wood": "#7a4526", "wood_dark": "#40210f",
		"metal": "#c9ccd2", "metal_dark": "#6d7078", "rubber": "#3a3a41", "glass": "#0d1016",
		"light": "#ffae42", "light2": "#46dcea", "light3": "#ff7fa8", "knob": "#efe9dc",
	},
	"demon": {
		"suit": "#33303b", "suit_shade": "#17151c", "panel": "#1a171f", "panel_hi": "#4b3a5c", "wood": "#4a1730", "wood_dark": "#210913",
		"metal": "#8d8794", "metal_dark": "#3f3a46", "rubber": "#19171c", "glass": "#0c060d",
		"light": "#ff3d9a", "light2": "#ff8a2a", "light3": "#9a5cff", "knob": "#cfc6d6",
	},
}
const STEPS := 16              # a row of step lights
const STEP_TIME := 0.42        # s a step stays lit (slow and soft: see the light rules)

# The sockets' cables: which of the three lights each takes.
const CABLES := ["light", "light2", "light3"]


# The colors as shader parameters ("<name>_col"), as seen (a shader turns the finished color linear once, at its end).
static func params(variant: String) -> Dictionary:
	var out := {}
	for k: String in VARIANTS[variant]:
		out[k + "_col"] = Color(VARIANTS[variant][k]).linear_to_srgb()
	return out


static func hex(variant: String, key: String) -> Color:
	return Color(VARIANTS[variant][key])


# One turn (x 0..1, any x) of the wave, -1..1.
static func wave(x: float, shape := 0.0) -> float:
	var u := fposmod(x, 1.0)
	var si := sin(TAU * u)
	var tri := 1.0 - 4.0 * absf(fposmod(u + 0.25, 1.0) - 0.5)
	tri = -tri
	var sq := clampf(si * 5.0, -1.0, 1.0)
	var saw := (2.0 * u - 1.0) * smoothstep(0.0, 0.07, u) * smoothstep(1.0, 0.93, u)
	if shape <= 1.0:
		return lerpf(si, -tri, clampf(shape, 0.0, 1.0))
	if shape <= 2.0:
		return lerpf(-tri, sq, shape - 1.0)
	return lerpf(sq, saw, clampf(shape - 2.0, 0.0, 1.0))


# GLSL (spatial shaders): paste before your own code. The uniforms are `params(variant)`'s; declare only what you use.
const UNIFORMS := """
uniform vec3 suit_col; uniform vec3 suit_shade_col; uniform vec3 panel_col; uniform vec3 panel_hi_col; uniform vec3 wood_col; uniform vec3 wood_dark_col;
uniform vec3 metal_col; uniform vec3 metal_dark_col; uniform vec3 rubber_col; uniform vec3 glass_col;
uniform vec3 light_col; uniform vec3 light2_col; uniform vec3 light3_col; uniform vec3 knob_col;
"""

const WAVE := """
// wave() of cadet_look.gd, line for line
float cad_wave(float x, float shape) {
	float u = fract(x);
	float si = sin(6.2831853 * u);
	float tri = 4.0 * abs(fract(u + 0.25) - 0.5) - 1.0;
	tri = -tri;
	float sq = clamp(si * 5.0, -1.0, 1.0);
	float saw = (2.0 * u - 1.0) * smoothstep(0.0, 0.07, u) * (1.0 - smoothstep(0.93, 1.0, u));
	if (shape <= 1.0) { return mix(si, tri, clamp(shape, 0.0, 1.0)); }
	if (shape <= 2.0) { return mix(tri, sq, shape - 1.0); }
	return mix(sq, saw, clamp(shape - 2.0, 0.0, 1.0));
}
// how lit step i (0..n-1) of a running row is at time t: it swells as the light arrives and dies away behind it
float cad_step(float i, float n, float t) {
	float at = mod(t / 0.42 - i, n);
	return smoothstep(0.0, 0.7, at) * (1.0 - smoothstep(0.7, 3.2, at));
}
// a small round light: d from its middle in its own radii. x the lens, y its halo on what lies round it
vec2 cad_led(float d) {
	float w = max(fwidth(d), 1e-4);
	return vec2(1.0 - smoothstep(1.0 - w, 1.0 + w, d), exp(-max(d - 1.0, 0.0) * 1.7) * step(1.0, d));
}
float cad_hash(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	return float((h ^ (h >> 13u)) & 65535u) / 65535.0;
}
"""
