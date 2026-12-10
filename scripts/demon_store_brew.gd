# The demon store's cauldron, stirred (Ted, Dec 10, T21: "Can the stirring implement in the cauldron be animated?
# Mixing the solution around, and maybe an animated green bubbly pop every now and then?"). All of it is in the
# store's one "Dressing" mesh, moved by the vertex shader from TIME: no script, no node, no particles, nothing sent
# over the network (looks only; each screen stirs on its own clock).
#   ds_stir    the bone paddle, turned round the pot's axis (built where it stands at rest: leaning out of the brew)
#   ds_brew    the brew's top: a swirl drawn in the fragment shader, its arms trailing the paddle, faster near the
#              middle; the froth lumps on it go round with the current (UV2.y = 1 marks them)
#   ds_bubble  two bubbles (UV2.x = which), built at the brew's middle at BUBBLE_R: each cycle (its own length) a
#              hash of the cycle picks whether one comes up (three in four), where, and how big; it swells, wobbles,
#              bulges, pops, and is gone till the next
#   ds_pop     the ring a pop leaves, spreading and fading (additive, so fog_disabled)
# Randomness is a whole-number hash of the cycle's number (no sin hash). Colours are written as seen and turned
# linear once at the end; a vertex COLOR arrives raw.
#   build(k, at)            into the dressing's buckets k (DemonDen._st), `at` the cauldron's foot (DemonStore.CAULDRON)
#   material(bucket, low, at)  the material for one of BUCKETS (cached; `at` the cauldron's foot, as in build)
extends RefCounted

const DD = preload("res://scripts/demon_den.gd")

const BUCKETS := ["ds_stir", "ds_brew", "ds_bubble", "ds_pop"]
const BREW_Y := 0.945        # the brew's top over the cauldron's foot (its middle; it dishes to 0.93 at the wall)
const BREW_R := 0.42
const BUBBLE_R := 0.05       # the bubbles and rings as built (the shader scales them from this)
const BREW := Color(0.3, 0.95, 0.2, 1.0)
const TURN := 1.6            # radians a second: once round in about four seconds

static var _mats := {}


static func build(k: Dictionary, at: Vector3) -> void:
	var c := at + Vector3(0, BREW_Y, 0)
	# the paddle: a bone shaft into the brew, a knob on its end
	var stir := DD._st(k, "ds_stir")
	DD._sweep(stir, [at + Vector3(0.05, 0.85, 0.1), at + Vector3(0.28, 1.55, 0.3)], [0.022, 0.018], 6, DD.BONE)
	DD._blob(stir, at + Vector3(0.29, 1.57, 0.31), Vector3.ONE * 0.032, DD.BONE, {"lat": 4, "lon": 6})
	# the brew's top (traced inward, so it faces up), then the froth that rides round on it
	var brew := DD._st(k, "ds_brew")
	brew.set_uv2(Vector2(0, 0))
	DD._lathe(brew, [[BREW_R, 0.93], [0.2, 0.94], [0.0, BREW_Y]], at, 24, BREW)
	brew.set_uv2(Vector2(0, 1))
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in 9:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * 0.33
		var r := rng.randf_range(0.015, 0.05)
		DD._blob(brew, at + Vector3(cos(a) * d, BREW_Y + r * 0.2, sin(a) * d), Vector3(r, r * 0.6, r), BREW.lightened(0.2), {"lat": 3, "lon": 6})
	brew.set_uv2(Vector2(0, 0))
	# two bubbles and their rings, all at the middle as built
	var bub := DD._st(k, "ds_bubble")
	var pop := DD._st(k, "ds_pop")
	for id in [1, 2]:
		bub.set_uv2(Vector2(id, 0))
		DD._blob(bub, c, Vector3.ONE * BUBBLE_R, BREW.lightened(0.25), {"lat": 5, "lon": 10})
		pop.set_uv2(Vector2(id, 0))
		var y := c + Vector3(0, 0.004, 0)
		var q := [y + Vector3(-BUBBLE_R, 0, -BUBBLE_R), y + Vector3(BUBBLE_R, 0, -BUBBLE_R), y + Vector3(BUBBLE_R, 0, BUBBLE_R), y + Vector3(-BUBBLE_R, 0, BUBBLE_R)]
		DD._t(pop, q[0], q[1], q[2], BREW, Vector3.UP, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1))
		DD._t(pop, q[0], q[2], q[3], BREW, Vector3.UP, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1))
	bub.set_uv2(Vector2(0, 0))
	pop.set_uv2(Vector2(0, 0))


# What both shaders share: the hash, the turn about the pot's axis, and a bubble's state now.
const COMMON := """
uniform vec3 pot = vec3(0.0);       // the middle of the brew's top (holder space)
uniform float turn = 1.6;
uniform float bubble_r = 0.05;
uint hu(uint x) { x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u; return x; }
float hf(uint x) { return float(hu(x) & 0xffffu) / 65535.0; }
vec3 spin(vec3 v, float a) {
	vec2 d = v.xz - pot.xz;
	float c = cos(a);
	float s = sin(a);
	return vec3(pot.x + d.x * c - d.y * s, v.y, pot.z + d.x * s + d.y * c);
}
// bubble `id` now: xyz the middle of its foot on the brew, w its radius (0: none); ring 0..1 while its ring
// spreads (-1: none), size its radius when it popped
vec4 bubble(float id, out float ring, out float size) {
	float per = id < 1.5 ? 3.7 : 5.3;
	float t = TIME / per + id * 0.37;
	float n = floor(t);
	float f = t - n;
	uint h = hu(uint(int(n) + 100000) * 2u + uint(id) * 7919u);
	float here = hf(h) < 0.75 ? 1.0 : 0.0;
	size = mix(0.028, 0.055, hf(h + 3u)) * here;
	float a = hf(h + 1u) * 6.2831853 + TIME * turn * 0.8;   // (it drifts with the current while it swells)
	float rr = mix(0.22, 0.31, hf(h + 2u));
	vec3 p = pot + vec3(cos(a) * rr, -0.004, sin(a) * rr);
	float s = size * pow(smoothstep(0.0, 0.55, f), 0.8) * (1.0 + 0.14 * smoothstep(0.5, 0.6, f));
	s *= (1.0 + 0.05 * sin(TIME * 9.0 + id * 2.0)) * step(f, 0.6);
	ring = (f >= 0.6 && f < 0.85 && here > 0.5) ? (f - 0.6) / 0.25 : -1.0;
	return vec4(p, s);
}
"""

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int part = 0;   // 0 the paddle, 1 the brew's top and froth, 2 the bubbles
""" + COMMON + """
varying vec3 lp;
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	uvec2 u = uvec2(ivec2(i) + 4096);
	float a = hf(u.x * 73856093u ^ u.y * 19349663u);
	float b = hf((u.x + 1u) * 73856093u ^ u.y * 19349663u);
	float c = hf(u.x * 73856093u ^ (u.y + 1u) * 19349663u);
	float d = hf((u.x + 1u) * 73856093u ^ (u.y + 1u) * 19349663u);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
void vertex() {
	lp = VERTEX;
	if (part == 0) {
		VERTEX = spin(VERTEX, TIME * turn) + vec3(0.0, 0.008 * sin(TIME * turn * 2.0), 0.0);
		NORMAL = spin(NORMAL + pot, TIME * turn) - pot;
	} else if (part == 1) {
		if (UV2.y > 0.5) {
			VERTEX = spin(VERTEX, TIME * turn * 0.8);
			NORMAL = spin(NORMAL + pot, TIME * turn * 0.8) - pot;
		}
	} else {
		float ring;
		float size;
		vec4 b = bubble(UV2.x, ring, size);
		vec3 l = (VERTEX - pot) / bubble_r;
		VERTEX = b.xyz + vec3(0.0, -0.3 * b.w, 0.0) + l * b.w * vec3(1.0, 1.08, 1.0);
	}
}
void fragment() {
	vec3 col = COLOR.rgb;
	vec3 emit = vec3(0.0);
	float rough = 0.6;
	float spec = 0.3;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	if (part == 0) {
		// bone: a little mottled along its length
		col *= 0.88 + 0.2 * vn(vec2(lp.y * 40.0, (lp.x + lp.z) * 25.0));
	} else if (part == 1) {
		// the swirl: arms spiralling out from the middle, turning faster near it, mottled; a dark dimple where the
		// paddle draws the vortex down
		vec2 d = lp.xz - pot.xz;
		float r = length(d);
		float ang = atan(d.y, d.x) - TIME * turn * (1.0 - 0.45 * clamp(r / 0.42, 0.0, 1.0));
		vec2 q = vec2(cos(ang), sin(ang)) * r;
		float arms = 0.5 + 0.5 * sin(3.0 * ang + r * 24.0);
		float mott = vn(q * 14.0 + vec2(0.0, TIME * 0.15)) * 0.6 + vn(q * 37.0) * 0.4;
		float sw = clamp(arms * 0.55 + mott * 0.6 - 0.1, 0.0, 1.0);
		float dimple = smoothstep(0.0, 0.1, r);
		if (UV2.y > 0.5) {
			sw = 0.9;   // (froth: pale)
		}
		col = COLOR.rgb * (0.5 + 0.65 * sw) * (0.55 + 0.45 * dimple);
		emit = COLOR.rgb * (0.3 + 0.3 * sw) * (0.85 + 0.15 * sin(TIME * 1.7 + r * 20.0)) * (0.6 + 0.4 * dimple);
		col += vec3(0.5, 0.9, 0.4) * fres * 0.25;
		rough = 0.07;
		spec = 0.8;
	} else {
		// a bubble's skin: thin, glossy, brighter round its rim, catching the light on top
		col = COLOR.rgb * 0.7 + vec3(0.6, 1.0, 0.5) * fres * 0.6;
		emit = COLOR.rgb * (0.35 + 0.5 * fres);
		rough = 0.04;
		spec = 0.9;
	}
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2)) * 1.6;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
"""

const POP := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
""" + COMMON + """
varying float fade;
void vertex() {
	float ring;
	float size;
	vec4 b = bubble(UV2.x, ring, size);
	vec3 l = (VERTEX - pot) / bubble_r;
	float k = ring < 0.0 ? 0.0 : size * mix(1.1, 3.2, sqrt(ring));
	VERTEX = b.xyz + vec3(0.0, 0.008, 0.0) + vec3(l.x, 0.0, l.z) * k;
	fade = ring < 0.0 ? 0.0 : (1.0 - ring) * (1.0 - ring);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float w = mix(0.22, 0.08, 1.0 - fade);
	float band = smoothstep(1.0 - w * 2.0, 1.0 - w, d) * (1.0 - smoothstep(0.92, 1.0, d));
	ALBEDO = pow(vec3(0.55, 1.0, 0.4), vec3(2.2)) * band * fade * 1.4;
}
"""


static func material(m: String, _low := false, at := Vector3(-4.1, 0.15, -3.15)) -> Material:
	if _mats.has(m):
		return _mats[m]
	if not _mats.has("sh_" + m):
		var sh := Shader.new()
		sh.code = POP if m == "ds_pop" else SHADER
		_mats["sh_" + m] = sh
	var sm := ShaderMaterial.new()
	sm.shader = _mats["sh_" + m]
	if m != "ds_pop":
		sm.set_shader_parameter("part", BUCKETS.find(m))
	sm.set_shader_parameter("turn", TURN)
	sm.set_shader_parameter("bubble_r", BUBBLE_R)
	sm.set_shader_parameter("pot", at + Vector3(0, BREW_Y, 0))   # (the store's cauldron never moves in its holder)
	_mats[m] = sm
	return sm
