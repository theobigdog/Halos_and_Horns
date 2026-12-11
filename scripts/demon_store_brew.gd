# The demon store's cauldron, stirred (Ted, Dec 10, T21: "Can the stirring implement in the cauldron be animated?
# Mixing the solution around, and maybe an animated green bubbly pop every now and then?"). All of it is in the
# store's one "Dressing" mesh, moved by the vertex shader from TIME: no script, no node, no particles, nothing sent
# over the network (looks only; each screen stirs on its own clock).
#   ds_stir    the bone paddle, held by an unseen stirrer standing at the pot (Ted, Dec 10 c: "as if the invisible
#              person using it is standing in one place"): the handle pivots about HOLD, where the hands would be,
#              while its end goes round the brew in a circle (a cone, not a merry-go-round); built at rest, its end
#              at angle STIR_A0
#   ds_brew    the brew's top: a swirl drawn in the fragment shader, its arms trailing the paddle, faster near the
#              middle; the froth lumps on it go round with the current (UV2.y = 1 marks them)
#   ds_bubble  two bubbles (UV2.x = which), built at the brew's middle at BUBBLE_R: each cycle (its own length) a
#              hash of the cycle picks whether one comes up (three in four), where, and how big; it swells, wobbles,
#              bulges, pops, and is gone till the next
#   ds_pop     the ring a pop leaves, spreading and fading (additive, so fog_disabled)
#   ds_hand    now and then (Ted: "a slightly-animated hand which pops out once-in-a-while") a clawed demon hand rises
#              out of the brew, flexes its claws, and sinks again; built at the brew's middle, fingers up; it rides
#              the current a quarter turn behind the paddle (so the two never meet); a hash of the cycle says
#              whether it comes this time
# Randomness is a whole-number hash of the cycle's number (no sin hash). Colours are written as seen and turned
# linear once at the end; a vertex COLOR arrives raw.
#   build(k, at)            into the dressing's buckets k (DemonDen._st), `at` the cauldron's foot (DemonStore.CAULDRON)
#   material(bucket, low, at)  the material for one of BUCKETS (cached; `at` the cauldron's foot, as in build)
extends RefCounted

const DD = preload("res://scripts/demon_den.gd")

const BUCKETS := ["ds_stir", "ds_brew", "ds_bubble", "ds_hand", "ds_pop"]
const BREW_Y := 0.945        # the brew's top over the cauldron's foot (its middle; it dishes to 0.93 at the wall)
const BREW_R := 0.42
const BUBBLE_R := 0.05       # the bubbles and rings as built (the shader scales them from this)
const BREW := Color(0.3, 0.95, 0.2, 1.0)
const TURN := 1.6            # radians a second: once round in about four seconds
const HOLD := Vector3(0.5, 1.6, 0.5)   # where the stirrer's hands hold the paddle (from the cauldron's foot)
const STIR_R := 0.15         # the paddle's end goes round at this radius...
const STIR_Y := 0.8          # ...this high over the foot (under the brew)
const STIR_A0 := PI * 0.25   # its angle as built
const HAND := Color(0.5, 0.09, 0.08)

static var _mats := {}


static func build(k: Dictionary, at: Vector3) -> void:
	var c := at + Vector3(0, BREW_Y, 0)
	# the paddle: a bone shaft from its end in the brew up through the hands and a little past, a knob on its top
	var stir := DD._st(k, "ds_stir")
	var t0 := at + Vector3(cos(STIR_A0) * STIR_R, STIR_Y, sin(STIR_A0) * STIR_R)
	var top := at + HOLD + (at + HOLD - t0).normalized() * 0.2
	DD._sweep(stir, [t0, top], [0.024, 0.018], 6, DD.BONE)
	DD._blob(stir, top, Vector3.ONE * 0.032, DD.BONE, {"lat": 4, "lon": 6})
	_hand(DD._st(k, "ds_hand"), c)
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


# The hand, wrist at w, fingers up, palm toward +z: a forearm, a palm, four long jointed fingers and a thumb, each
# with a black hooked claw. The shader curls the fingers by how far each point is above the knuckles (0.09).
static func _hand(st: SurfaceTool, w: Vector3) -> void:
	var claw := Color(0.07, 0.05, 0.05)
	DD._sweep(st, [w + Vector3(0, -0.12, 0), w + Vector3(0, -0.01, 0)], [0.036, 0.03], 8, HAND)
	DD._blob(st, w + Vector3(0, 0.05, 0.002), Vector3(0.044, 0.055, 0.022), HAND, {"lat": 4, "lon": 8})
	var tips := []
	for i in 4:
		var bx := -0.03 + 0.02 * i
		var ln: float = [0.06, 0.075, 0.072, 0.056][i]
		var a := w + Vector3(bx, 0.09, 0.0)
		var b := w + Vector3(bx * 1.3, 0.09 + ln * 0.55, 0.008)
		var e := w + Vector3(bx * 1.6, 0.09 + ln, 0.02)
		DD._sweep(st, [a, b, e], [0.0105, 0.009, 0.0065], 6, HAND)
		tips.append([e, Vector3(bx * 0.3, 0.018, 0.03)])
	var th := [w + Vector3(0.038, 0.025, 0.01), w + Vector3(0.062, 0.06, 0.024), w + Vector3(0.068, 0.092, 0.04)]
	DD._sweep(st, th, [0.012, 0.01, 0.007], 6, HAND)
	tips.append([th[2], Vector3(0.0, 0.014, 0.03)])
	for e: Array in tips:
		var p: Vector3 = e[0]
		var d: Vector3 = e[1]
		var sx := d.cross(Vector3.RIGHT).normalized() * 0.0055
		DD._point(st, p, Vector3(0.0055, 0, 0), sx, p + d, claw, 4)


# What both shaders share: the hash, the turn about the pot's axis, and a bubble's state now.
const COMMON := """
uniform vec3 pot = vec3(0.0);       // the middle of the brew's top (holder space)
uniform float turn = 1.6;
uniform float bubble_r = 0.05;
uniform vec3 hold = vec3(0.0);      // where the paddle is held (holder space)
uniform vec3 stir = vec3(0.15, -0.145, 0.785);   // the paddle end's radius, height under the brew's top, angle as built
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
uniform int part = 0;   // 0 the paddle, 1 the brew's top and froth, 2 the bubbles, 3 the hand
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
// v turned by the rotation that takes unit a to unit b
vec3 swing(vec3 v, vec3 a, vec3 b) {
	vec3 k = cross(a, b);
	float s = length(k);
	if (s < 1e-5) {
		return v;
	}
	k /= s;
	float c = dot(a, b);
	return v * c + cross(k, v) * s + k * dot(k, v) * (1.0 - c);
}
void vertex() {
	lp = VERTEX;
	if (part == 0) {
		// the end goes round; the shaft pivots about the hands and slides a little through them
		vec3 t0 = pot + vec3(cos(stir.z) * stir.x, stir.y, sin(stir.z) * stir.x);
		float a = stir.z + TIME * turn;
		vec3 t1 = pot + vec3(cos(a) * stir.x, stir.y + 0.01 * sin(TIME * turn * 2.0), sin(a) * stir.x);
		vec3 d0 = normalize(t0 - hold);
		vec3 d1 = normalize(t1 - hold);
		VERTEX = hold + swing(VERTEX - hold, d0, d1) + d1 * 0.5 * (length(t1 - hold) - length(t0 - hold));
		NORMAL = swing(NORMAL, d0, d1);
	} else if (part == 3) {
		// the hand: one cycle in 11 s, up for about a third of it in the cycles the hash picks
		float t = TIME / 11.0 + 0.1;
		float n = floor(t);
		float f = t - n;
		float here = hf(hu(uint(int(n) + 7000) * 3u + 17u)) < 0.7 ? 1.0 : 0.0;
		float up = smoothstep(0.0, 0.08, f) * (1.0 - smoothstep(0.26, 0.36, f)) * here;
		vec3 l = VERTEX - pot;
		// the claws: clenched under the brew, opening and grasping while it is up
		float flex = mix(0.95, 0.25 + 0.5 * (0.5 + 0.5 * sin(TIME * 3.3)), up);
		float d = max(l.y - 0.09, 0.0);
		l.z += flex * d * d * 11.0;
		l.y -= flex * d * d * 3.5;
		// a slow sway at the wrist
		float sw = 0.18 * sin(TIME * 1.9) * up;
		l.xy = vec2(l.x * cos(sw) - l.y * sin(sw), l.x * sin(sw) + l.y * cos(sw));
		l *= 1.6 * step(0.001, up);   // (drawn 1.6 times as built; gone between times, so the forearm never shows through the pot)
		float A = stir.z + TIME * turn - 1.5707963;
		vec3 fw = -vec3(cos(A), 0.0, sin(A));
		vec3 rt = vec3(fw.z, 0.0, -fw.x);
		vec3 base = pot + vec3(cos(A), 0.0, sin(A)) * 0.22 + vec3(0.0, mix(-0.37, 0.04, up), 0.0);
		VERTEX = base + rt * l.x + vec3(0.0, l.y, 0.0) + fw * l.z;
		NORMAL = rt * NORMAL.x + vec3(0.0, NORMAL.y, 0.0) + fw * NORMAL.z;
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
	} else if (part == 3) {
		// demon skin, wet: the brew still on the forearm, glowing faintly from below (the claws stay black)
		float wet = (1.0 - smoothstep(-0.03, 0.04, lp.y - pot.y)) * step(0.2, COLOR.r);
		col = mix(COLOR.rgb, vec3(0.3, 0.85, 0.2), wet * 0.6);
		col *= 0.9 + 0.2 * vn(vec2(lp.y * 60.0, (lp.x + lp.z) * 60.0));
		emit = vec3(0.3, 0.9, 0.2) * 0.2 * wet;
		rough = 0.3;
		spec = 0.6;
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
	sm.set_shader_parameter("pot", at + Vector3(0, BREW_Y, 0))
	sm.set_shader_parameter("hold", at + HOLD)
	sm.set_shader_parameter("stir", Vector3(STIR_R, STIR_Y - BREW_Y, STIR_A0))   # (the store's cauldron never moves in its holder)
	_mats[m] = sm
	return sm
