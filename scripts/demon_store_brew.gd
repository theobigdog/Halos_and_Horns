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
#              whether it comes this time. Since Ted, Dec 14 ("looks like 3D polygons again"): smooth, 10 to 16 sides,
#              jointed fingers, knuckles, hooked claws; its shader draws scales, creases, veins and glossy claws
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
const FINGER_JOINTS := [0.45, 0.77]   # where along a finger (0..1) its two upper joints swell and crease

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


# The hand, wrist at w, fingers up, palm toward +z (Ted, Dec 14: "could use a little more texture. It's only there
# briefly, but it looks like 3D polygons again"; it was 8-sided tubes and a 4 x 8 lump of a palm): a tapering forearm,
# a wrist into a broad flat palm, knuckles standing up on its back, four long fingers of three joints each (a swell
# at every joint) and a thumb, each tipped with a curved, hooked claw. Smooth-shaded, 10 to 16 sides. The shader
# curls the fingers by how far a point is above the knuckles (0.09) and draws the skin (scales, creases, veins,
# claws) from rest positions; the vertex colour's alpha says which part: 1 skin, 0.8 a finger or the thumb (UV.y
# runs along it, joints at FINGER_JOINTS), 0 a claw.
static func _hand(st: SurfaceTool, w: Vector3) -> void:
	var skin := HAND
	var fing := Color(HAND.r, HAND.g, HAND.b, 0.8)
	var claw := Color(0.08, 0.05, 0.05, 0.0)
	# the forearm: tapering to the wrist, a little flattened front to back, its muscles swelling below the wrist
	var arm := []
	var arm_r := []
	for i in 7:
		var u := i / 6.0
		arm.append(w + Vector3(0.002 * sin(u * PI), lerpf(-0.14, -0.006, u), 0.003 * sin(u * PI)))
		arm_r.append(lerpf(0.04, 0.03, u) * (1.0 + 0.06 * sin(u * PI)))
	DD._sweep(st, arm, arm_r, 16, skin, {"squash": Vector2(1.0, 0.84)})
	# the wrist into the palm: broad and flat, widest across the knuckles, a heel to the thumb's side
	var palm := []
	var palm_r := []
	for i in 8:
		var u := i / 7.0
		palm.append(w + Vector3(0.0, lerpf(-0.012, 0.098, u), 0.002 * sin(u * PI)))
		palm_r.append(lerpf(0.031, 0.046, smoothstep(0.0, 0.55, u)) * (1.0 - 0.45 * smoothstep(0.7, 1.0, u)))   # (domed under the fingers' roots)
	DD._sweep(st, palm, palm_r, 16, skin, {"squash": Vector2(1.0, 0.46), "sec": func(a: float, u: float) -> float:
		# (thicker at the heel of the thumb, +x, toward the palm)
		return 1.0 + 0.14 * maxf(cos(a), 0.0) * (1.0 - smoothstep(0.3, 0.8, u))})
	# the knuckles standing up on the back of the hand
	for i in 4:
		var bx := -0.03 + 0.02 * i
		DD._blob(st, w + Vector3(bx * 1.05, 0.087, -0.011), Vector3(0.0082, 0.0078, 0.0062), skin.lightened(0.06), {"lat": 5, "lon": 9})
	# the fingers: long, spreading a little, three joints each, a claw on the end
	var tips := []
	for i in 4:
		var bx := -0.03 + 0.02 * i
		var ln: float = [0.074, 0.09, 0.086, 0.066][i]
		var base := w + Vector3(bx, 0.086, -0.002)
		var pts := []
		var rad := []
		for j in 12:
			var t := j / 11.0
			pts.append(base + Vector3(bx * 0.65 * t, ln * t, 0.012 * sin(t * PI) + 0.004 * t))
			var r := lerpf(0.0108, 0.0084, t) * (1.0 - 0.27 * smoothstep(0.8, 1.0, t))   # (the tip rounds in toward the claw)
			for jt: float in FINGER_JOINTS:
				r *= 1.0 + 0.11 * exp(-pow((t - jt) / 0.06, 2.0))
			rad.append(r)
		DD._sweep(st, pts, rad, 10, fing, {"squash": Vector2(1.0, 0.86)})
		var end: Vector3 = pts[11]
		tips.append([end, (end - (pts[9] as Vector3)).normalized(), 0.0056, 0.034])
	# the thumb, from the heel of the palm, up and out toward the palm side
	var th := []
	var thr := []
	for j in 10:
		var t := j / 9.0
		th.append(w + Vector3(0.036 + 0.034 * t, 0.018 + 0.05 * t + 0.012 * sin(t * PI), 0.008 + 0.022 * t))
		var r := lerpf(0.0135, 0.0095, t) * (1.0 - 0.27 * smoothstep(0.8, 1.0, t))
		for jt: float in FINGER_JOINTS:
			r *= 1.0 + 0.1 * exp(-pow((t - jt) / 0.07, 2.0))
		thr.append(r)
	DD._sweep(st, th, thr, 10, fing, {"squash": Vector2(1.0, 0.88)})
	tips.append([th[9], ((th[9] as Vector3) - (th[7] as Vector3)).normalized(), 0.0062, 0.03])
	# the claws: rooted in the fingertip, running on along the finger and hooking over toward the palm
	for e: Array in tips:
		var p: Vector3 = e[0]
		var d: Vector3 = e[1]
		var r0: float = e[2]
		var ln: float = e[3]
		var cp := []
		var cr := []
		for j in 8:
			var t := j / 7.0
			cp.append(p - d * 0.01 - Vector3(0, 0, 0.0008) * (1.0 - t) + d * ln * t + Vector3(0, 0, 1) * ln * 0.45 * t * t - Vector3(0, ln * 0.18 * t * t, 0))
			cr.append(maxf(r0 * pow(1.0 - t, 0.75), 0.0004))
		DD._sweep(st, cp, cr, 8, claw, {"squash": Vector2(0.75, 1.0)})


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
varying vec3 rn;   // the normal at rest (the hand's skin is drawn from its rest pose)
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
float h3(ivec3 c) {
	uvec3 u = uvec3(c + 4096);
	return hf(u.x * 73856093u ^ u.y * 19349663u ^ u.z * 83492791u);
}
float vn3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	ivec3 c = ivec3(i);
	float a = mix(h3(c), h3(c + ivec3(1, 0, 0)), f.x);
	float b = mix(h3(c + ivec3(0, 1, 0)), h3(c + ivec3(1, 1, 0)), f.x);
	float d = mix(h3(c + ivec3(0, 0, 1)), h3(c + ivec3(1, 0, 1)), f.x);
	float e = mix(h3(c + ivec3(0, 1, 1)), h3(c + ivec3(1, 1, 1)), f.x);
	return mix(mix(a, b, f.y), mix(d, e, f.y), f.z);
}
// cellular: the nearest and second-nearest of a jittered point in each unit cell (the hand's scales)
vec2 cell3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				ivec3 g = ivec3(x, y, z);
				ivec3 c = ivec3(i) + g;
				vec3 o = vec3(h3(c), h3(c + ivec3(0, 0, 977)), h3(c + ivec3(0, 977, 0)));
				vec3 r = vec3(g) + 0.1 + o * 0.8 - f;
				float d = dot(r, r);
				if (d < d1) {
					d2 = d1;
					d1 = d;
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
	}
	return vec2(sqrt(d1), sqrt(d2));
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
	rn = NORMAL;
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
		// demon skin (Ted, Dec 14: "could use a little more texture"), all from the rest pose so it stays put on
		// the skin as the claws flex: crimson, small raised scales over the back of the hand and the forearm, the
		// knuckles' creases, dark veins with a faint ember in them, a paler, softer palm, and glossy black claws
		// with ridges and horn-pale tips. The brew still runs off the forearm, glowing faintly from below.
		vec3 q = lp - pot;
		float claw = 1.0 - step(0.4, COLOR.a);
		float finger = step(0.4, COLOR.a) * (1.0 - step(0.9, COLOR.a));
		float back = smoothstep(0.15, -0.45, rn.z);     // the back of the hand and forearm (the palm faces +z)
		float palm = smoothstep(0.2, 0.75, rn.z) * (1.0 - finger);
		vec2 cl = cell3(q * 150.0);
		float edge = smoothstep(0.0, 0.16, cl.y - cl.x);   // 0 in the grooves between scales, 1 on a scale
		float scales = back * (1.0 - claw) * (1.0 - 0.6 * finger);
		float vv = 1.0 - abs(2.0 * vn3(q * vec3(34.0, 11.0, 34.0)) - 1.0);
		float vein = smoothstep(0.9, 0.975, vv) * (1.0 - claw) * (1.0 - finger) * (1.0 - palm) * step(q.y, 0.08);
		// the palm's own lines: a few long ridged-noise furrows across it
		float lines = smoothstep(0.955, 0.99, 1.0 - abs(2.0 * vn3(q * vec3(38.0, 24.0, 38.0) + 7.0) - 1.0)) * palm;
		float crease = 0.0;
		for (int j = 0; j < 2; j++) {
			float jt = j == 0 ? 0.45 : 0.77;
			crease += exp(-pow(abs((UV.y - jt) / 0.035), 2.0)) * (0.55 + 0.45 * sin((UV.y - jt) * 280.0));
		}
		crease *= finger * (0.4 + 0.6 * back);
		float mott = vn3(q * 70.0) * 0.6 + vn3(q * 190.0) * 0.4;
		vec3 skin = COLOR.rgb * (0.82 + 0.3 * mott);
		skin = mix(skin, skin * 0.66 + vec3(0.03, 0.0, 0.01), scales * (1.0 - edge));
		skin = mix(skin, skin * 1.12 + vec3(0.04, 0.0, 0.0), scales * edge * 0.6);
		skin = mix(skin, vec3(0.62, 0.2, 0.17) * (0.9 + 0.2 * mott), palm * 0.4);
		skin *= 1.0 - 0.45 * lines;
		skin = mix(skin, skin * 0.6, clamp(crease, 0.0, 1.0) * 0.7);
		skin = mix(skin, vec3(0.2, 0.03, 0.12), vein * 0.85);
		// claws: black horn, ridged lengthwise, paling to the tip
		vec3 nail = vec3(0.05, 0.035, 0.04) * (0.8 + 0.4 * (0.5 + 0.5 * sin(UV.x * 6.2831853 * 6.0)));
		nail = mix(nail, vec3(0.36, 0.3, 0.26), smoothstep(0.55, 1.0, UV.y) * 0.8);
		col = mix(skin, nail, claw);
		float wet = (1.0 - smoothstep(-0.03, 0.04, q.y)) * (1.0 - claw);
		col = mix(col, vec3(0.3, 0.85, 0.2), wet * 0.6);
		col += vec3(0.55, 0.07, 0.04) * fres * 0.45 * (1.0 - claw);   // light through the skin's edge
		emit = vec3(0.3, 0.9, 0.2) * 0.2 * wet + vec3(0.9, 0.22, 0.04) * 0.12 * vein;
		rough = mix(mix(0.42, 0.3, edge * scales), 0.14, claw);
		spec = mix(0.5, 0.85, claw);
		// the relief: scales stand up from their grooves, veins stand out, creases sink (metres, as built)
		float h = (scales * edge * 0.0006 + vein * 0.0005 - crease * 0.0004 - lines * 0.0003) * (1.0 - claw)
				+ claw * 0.00015 * sin(UV.x * 6.2831853 * 6.0);
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad * 1.6);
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
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(POP if m == "ds_pop" else SHADER)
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
