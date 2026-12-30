# The dinosaur of museum_pieces.gd, whole, on its hollow plinth: 14 m of a beast nobody has dug up yet, a heavy four-legged one
# with a long tail and a long neck, two curved horns, and behind them a round ring of bone like a halo.
#
# You can climb it. The backs of its vertebrae are flat and stand close, from the tail's tip to the skull: KEY below is that path
# (its height, its sway, how big the bones are there), and both what is drawn and what is solid are made from it. There is room
# for a crate inside the ribs, on the breastbone, in through the open belly. The plinth is a crawl space with four ways in.
#
# How it is made
#   _bone       a bone swept along points: how wide, how deep and how clean it is at each, with knuckles where it asks for them
#   Lump        the skull and the lower jaw: grown on a grid out of rods, eggs and planks run together, the sockets cut out of them with
#               a sharp rim, one half mirrored. The hollows are real ones, and darken by how closed in they are.
#   md_head     the head's own: bone as md_bone, with the seams between a skull's plates; UV2.y says what (HEAD_CODE).
#   md_bone     old ivory (COLOR; alpha 1 clean, 0 a hollow gone brown). UV: meters round the bone and along it, for its fibers.
#               UV2.y the bone's own number; 1 and over: a piece missing, made good in smooth gray plaster.
#   md_sand     the bed, with leaf prints painted on it. UV: meters.
# Everything else is the kits': x_stave and x_lacquer wood, x_gilt, w_velvet, x_iron.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const FS = preload("res://scripts/fine_shaders.gd")
const WS = preload("res://scripts/well_done_shapes.gd")

const SIZE := Vector3(14.0, 5.6, 4.0)    # nose toward +x; origin: the plinth's bottom middle
const PLINTH := Vector3(10.0, 1.0, 4.0)
const HOLE := Vector2(0.55, 0.85)        # the ways into the plinth: demons only

const IVORY := Color(0.82, 0.72, 0.545)
const ENAMEL := Color(0.95, 0.9, 0.77)
const HORN := Color(0.66, 0.53, 0.38)
const PLASTER := Color(0.66, 0.655, 0.63)
const BLACK := Color(0.1, 0.1, 0.105, 0.4)      # the steel that carries it
const BRASS := Color(0.9, 0.68, 0.34, 0.2)
const GILT := Color(0.93, 0.7, 0.32, 0.15)
const WALNUT := Color(0.25, 0.125, 0.08)
const RAW := Color(0.62, 0.46, 0.3)
const CRIMSON := Color(0.36, 0.026, 0.05)

# The path along its back: x, height of the path, sway, how far the body of the vertebra is under it, the body's radius, half the
# width of the flat top, half the width over the side processes, how long a vertebra is.
const KEY := [
	[-7.05, 1.555, 0.27, 0.085, 0.046, 0.075, 0.175, 0.165], [-6.2, 1.66, 0.16, 0.13, 0.062, 0.08, 0.18, 0.185],
	[-5.2, 1.93, 0.0, 0.18, 0.085, 0.088, 0.195, 0.21], [-4.2, 2.33, -0.1, 0.24, 0.105, 0.095, 0.21, 0.24],
	[-3.2, 2.77, -0.08, 0.31, 0.122, 0.105, 0.23, 0.265], [-2.2, 3.19, -0.02, 0.37, 0.138, 0.115, 0.25, 0.28],
	[-1.4, 3.47, 0.0, 0.39, 0.142, 0.12, 0.26, 0.28], [-0.4, 3.72, 0.0, 0.39, 0.135, 0.12, 0.25, 0.275],
	[0.6, 3.87, 0.0, 0.385, 0.13, 0.12, 0.245, 0.275], [1.4, 3.9, 0.0, 0.385, 0.13, 0.12, 0.24, 0.275],
	[2.1, 3.8, 0.0, 0.36, 0.13, 0.115, 0.23, 0.27], [2.7, 3.59, 0.0, 0.32, 0.125, 0.11, 0.215, 0.265],
	[3.15, 3.5, 0.0, 0.29, 0.12, 0.105, 0.205, 0.26], [3.55, 3.64, 0.0, 0.27, 0.115, 0.1, 0.2, 0.255],
	[4.0, 3.97, 0.01, 0.255, 0.11, 0.1, 0.195, 0.25], [4.5, 4.4, 0.03, 0.245, 0.105, 0.095, 0.19, 0.25],
	[4.9, 4.69, 0.05, 0.235, 0.1, 0.09, 0.185, 0.24], [5.35, 4.86, 0.07, 0.22, 0.095, 0.09, 0.18, 0.24],
]
const FLANK := 0.1        # how much lower the path's edges are than its middle

# The thirteen pairs of ribs, front to back: half the chest's width there, how low the arc would reach, where round it the rib ends
# (180: under the middle), how far back its lower end swings.
const RIB_X := 2.3
const RIB_STEP := 0.27
const RIBS := [
	[0.45, 2.28, 150.0, -0.06], [0.62, 1.93, 174.5, 0.0], [0.74, 1.85, 175.5, 0.0], [0.8, 1.83, 176.0, 0.0], [0.825, 1.825, 176.0, 0.0],
	[0.83, 1.835, 176.0, 0.0], [0.83, 1.86, 146.0, 0.14], [0.81, 1.9, 134.0, 0.2], [0.79, 1.98, 124.0, 0.24], [0.75, 2.1, 115.0, 0.27],
	[0.68, 2.25, 107.0, 0.28], [0.59, 2.42, 100.0, 0.27], [0.49, 2.6, 94.0, 0.24],
]

# Hips, knees...: hind leg, foreleg (z: its right side, +z); each steps a little forward or back of its fellow.
const HIND := [Vector3(-1.45, 2.98, 0.5), Vector3(-1.06, 2.03, 0.74), Vector3(-1.62, 1.33, 0.8)]
const FORE := [Vector3(2.42, 2.7, 0.6), Vector3(1.98, 1.97, 0.8), Vector3(2.2, 1.29, 0.82)]
const STRIDE := 0.2
const STOUT := 1.24        # how much thicker its legs are than a beast's of ordinary build
const FEET := [1.12, 1.2]  # how big its feet are: fore, hind

const SKULL_AT := Vector3(5.17, 4.6, 0.065)
const HALO := [Vector3(0.15, 0.71, 0.0), 0.335, 0.05]   # the ring: its middle, radius and thickness, in the skull's own space. Clear of the bone all round.
const JAW_AT := Vector3(0.19, -0.205, 0.0)
const GAPE := 0.21

# The edge of the upper jaw, from the hinge to the nose, and the whole lower one, seen from above (the skull's space; the jaw's):
# x, z, its foot, its top, half as thick as it is there. The teeth stand along them.
const UPPER := [
	[0.7, 0.264, -0.095, 0.0, 0.034], [0.9, 0.262, -0.122, 0.0, 0.038], [1.08, 0.25, -0.14, 0.0, 0.042], [1.25, 0.234, -0.142, 0.0, 0.044], [1.4, 0.21, -0.126, 0.0, 0.044],
	[1.485, 0.188, -0.11, 0.0, 0.04], [1.57, 0.155, -0.122, 0.015, 0.042], [1.66, 0.105, -0.124, 0.05, 0.042], [1.71, 0.05, -0.116, 0.075, 0.04], [1.725, 0.0, -0.11, 0.08, 0.038],
]
const LOWER := [
	[-0.12, 0.28, -0.05, -0.012, 0.026], [-0.03, 0.285, -0.078, 0.004, 0.038], [0.1, 0.287, -0.112, 0.022, 0.04], [0.23, 0.288, -0.124, 0.098, 0.034], [0.33, 0.287, -0.124, 0.085, 0.034],
	[0.47, 0.28, -0.112, 0.022, 0.036], [0.62, 0.269, -0.096, 0.012, 0.038], [0.85, 0.25, -0.088, 0.012, 0.041], [1.08, 0.22, -0.09, 0.022, 0.042], [1.24, 0.178, -0.1, 0.034, 0.043],
	[1.34, 0.13, -0.108, 0.043, 0.043], [1.41, 0.075, -0.102, 0.048, 0.041], [1.437, 0.03, -0.088, 0.046, 0.039], [1.442, 0.0, -0.076, 0.036, 0.036],
]
# The teeth of one side, from the front back: how far round from the middle, how long, how wide.
const FANGS := [
	[0.036, 0.08, 0.044], [0.102, 0.118, 0.054], [0.176, 0.142, 0.062], [0.25, 0.112, 0.054], [0.405, 0.138, 0.062], [0.487, 0.178, 0.074], [0.573, 0.152, 0.068],
	[0.65, 0.066, 0.052], [0.728, 0.132, 0.062], [0.808, 0.108, 0.054], [0.882, 0.084, 0.046], [0.946, 0.066, 0.04], [1.0, 0.05, 0.034],
]
const FANGS_LOW := [
	[0.036, 0.064, 0.04], [0.108, 0.1, 0.05], [0.236, 0.148, 0.066], [0.345, 0.096, 0.052], [0.432, 0.116, 0.056], [0.52, 0.104, 0.054], [0.6, 0.056, 0.046],
	[0.682, 0.09, 0.05], [0.758, 0.074, 0.044], [0.826, 0.058, 0.038], [0.884, 0.044, 0.032],
]

const CORNER := 0.22      # the plinth's
const WALL := 0.1
const FACE := 0.03        # how far its panels stand back from its full size
const UNDER := 0.88       # the crawl space's ceiling
const BED := 0.52         # the sand begins this far in
const VENTS := [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)]   # (which way each looks)
const POSTS := [Vector2(-3.0, 0.62), Vector2(-1.0, -0.62), Vector2(1.0, 0.62), Vector2(3.0, -0.62)]

const IVORY_CODE := """
// old ivory: col as clean bone in, stained and cracked out; hh its relief. Gives back how rough, how stained.
vec2 ivory(inout vec3 col, out float hh, vec3 at, vec3 up, vec2 uv, float sd, float open, float w, float big, float mid, float spongy) {
	float fib = n3(vec3(uv.x * 85.0, uv.y * 5.0, sd));                            // the fibers of the bone, along it
	float fine1 = n3(vec3(uv.x * 300.0, uv.y * 17.0, sd + 5.0));
	float k = seen(300.0, w);
	fine1 = mix(0.5, fine1, k);
	fib = mix(0.5, fib, seen(85.0, w));
	float pore = smoothstep(0.7, 0.86, n3(at * 150.0 + sd)) * seen(150.0, w) * smoothstep(0.95, 0.4, open) * spongy;   // spongy at its ends
	float crk = n3(vec3(uv.x * 21.0, uv.y * 1.7, sd + 9.0));                      // and dried out in long thin cracks
	float run = length(vec2(dFdx(crk), dFdy(crk))) / max(w, 0.00001);              // (as wide everywhere, however slowly the noise runs there)
	crk = (1.0 - smoothstep(0.0005, 0.0014 + 0.8 * w, abs(crk - 0.5) / max(run, 6.0))) * smoothstep(5.0, 11.0, run) * smoothstep(0.6, 0.72, n3(at * 5.0 + sd + 3.0)) * seen(60.0, w);
	// brown lies in the hollows, in the fibers, in clouds, and most toward the ground it lay in
	float low = 1.0 - smoothstep(0.9, 4.6, at.y);
	float st = (1.0 - open) * 1.05 + 0.75 * (mid - 0.5) + 0.32 * (0.5 - fib) + 0.4 * (big - 0.45) + 0.13 * low - 0.1 * up.y;
	st = clamp(st, 0.0, 1.0);
	col *= 0.93 + 0.14 * big;
	col = mix(col, col * vec3(0.83, 0.68, 0.49), smoothstep(0.1, 0.5, st));
	col = mix(col, vec3(0.225, 0.13, 0.075), smoothstep(0.42, 1.0, st) * 0.9);
	col *= 0.95 + 0.1 * fine1;
	col = mix(col, vec3(0.16, 0.095, 0.06), max(crk * 0.55, pore * 0.5));
	col = mix(col, vec3(0.8, 0.77, 0.7), 0.16 * smoothstep(0.55, 1.0, up.y) * smoothstep(0.35, 0.65, mid));   // (dust: the closing shift)
	hh = fib * 0.0007 + fine1 * 0.00018 * k + mid * 0.004 - crk * 0.0012 - pore * 0.0007;
	return vec2(0.5 + 0.2 * st + 0.1 * fib, st);
}
"""

const BONE_CODE := """
shader_type spatial;
render_mode diffuse_burley, cull_back;
varying vec3 lp;
varying vec3 ln;
NOISE
void vertex() { lp = VERTEX; ln = NORMAL; }
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
vec3 bump(vec3 nn, vec3 v, float h) {
	vec3 dx = dFdx(v); vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, nn); vec3 r2 = cross(nn, dx);
	float det = dot(dx, r1);
	return normalize(abs(det) * nn - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
}
IVORY
void fragment() {
	vec3 nn = normalize(NORMAL);
	float w = max(length(dFdx(lp)), length(dFdy(lp)));
	float sd = fract(UV2.y) * 37.0;
	float open = COLOR.a;
	vec3 col = COLOR.rgb;
	float hh = 0.0;
	float big = fb(lp * 1.9 + sd);
	float mid = fb(lp * 9.0 + sd);
	if (UV2.y < 1.0) {
		vec2 look = ivory(col, hh, lp, ln, UV, sd, open, w, big, mid, 1.0);
		ROUGHNESS = look.x;
		SPECULAR = 0.4;
	} else {                                                                         // plaster, smoothed with a wet thumb
		float g = n3(lp * 210.0) * seen(210.0, w);
		col *= 0.95 + 0.07 * big + 0.04 * g;
		col *= mix(0.62, 1.0, open);
		hh = n3(lp * 13.0 + sd) * 0.002 + g * 0.00012;
		ROUGHNESS = 0.88;
		SPECULAR = 0.2;
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	NORMAL = bump(nn, VERTEX, hh);
}
"""

# The head's. UV2.y: under 1 plain bone; 1 to 2 the skull and 2 to 3 the lower jaw (UV x and y, UV2.x z in their own space, in meters);
# 3 to 4 a tooth (UV round it, and from root 0 to tip 1); 4 to 5 horn (UV meters round it and along it).
const HEAD_CODE := """
shader_type spatial;
render_mode diffuse_burley, cull_back;
varying vec3 lp;
varying vec3 ln;
NOISE
void vertex() { lp = VERTEX; ln = NORMAL; }
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
vec3 bump(vec3 nn, vec3 v, float h) {
	vec3 dx = dFdx(v); vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, nn); vec3 r2 = cross(nn, dx);
	float det = dot(dx, r1);
	return normalize(abs(det) * nn - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
}
IVORY
// how far a seam wanders off its line, s along it: small teeth on larger ones, never two alike
float zig(float s) {
	float n = n3(vec3(s * 13.0, 3.0, 7.0));
	return (abs(fract(s * 24.0 + n * 3.0) - 0.5) - 0.25) * 0.034 * n + (abs(fract(s * 67.0 + n * 5.0) - 0.5) - 0.25) * 0.011 + 0.012 * (n - 0.5);
}
// how far p is from the seam from a to b, or m if that is less; n the way the surface looks there (a slanting one stretches what is drawn on it)
float seam(float m, vec2 p, vec2 a, vec2 b, vec2 n) {
	vec2 d = b - a;
	float l = length(d);
	d /= l;
	float s = dot(p - a, d);
	vec2 across = vec2(-d.y, d.x);
	float lies = dot(across, n);
	float off = abs(dot(p - a, across) - zig(s + a.x * 7.0 + a.y * 3.0)) * 0.8 / max(sqrt(max(1.0 - lies * lies, 0.0)), 0.3);
	return min(m, max(off, max(-s, s - l)));
}
void fragment() {
	vec3 nn = normalize(NORMAL);
	float w = max(length(dFdx(lp)), length(dFdy(lp)));
	float kind = floor(UV2.y);
	float sd = fract(UV2.y) * 37.0;
	float open = COLOR.a;
	vec3 col = COLOR.rgb;
	float hh = 0.0;
	float big = fb(lp * 1.9 + sd);
	float mid = fb(lp * 9.0 + sd);
	SPECULAR = 0.4;
	if (kind < 2.5) {
		vec3 q = vec3(UV, UV2.x);
		vec2 uv = UV;
		float line = 1.0;
		float pit = 0.0;
		float rough = 0.0;
		if (kind > 0.5) {
			uv = vec2(q.y + q.z, q.x) * 0.5;
			float row;                                       // (small holes in a row over the teeth, where nerves came out)
			if (kind < 1.5) {
				vec2 p = q.xy;
				line = seam(line, p, vec2(1.485, -0.13), vec2(1.5, 0.08), ln.xy);                       // the bone of the nose from the upper jaw's
				line = seam(line, p, vec2(1.5, 0.15), vec2(1.29, 0.15), ln.xy);                        // the long one beside the ridge of the nose
				line = seam(line, p, vec2(1.29, 0.15), vec2(0.92, 0.175), ln.xy);
				line = seam(line, p, vec2(0.92, 0.175), vec2(0.91, 0.08), ln.xy);                        // before the eye, down
				line = seam(line, p, vec2(0.9, -0.01), vec2(0.76, -0.12), ln.xy);
				line = seam(line, p, vec2(0.36, 0.115), vec2(0.54, 0.06), ln.xy);                       // across the bar behind the eye
				line = seam(line, p, vec2(0.3, 0.0), vec2(0.27, -0.14), ln.xy);
				line = seam(line, p, vec2(0.36, 0.26), vec2(0.02, 0.2), ln.xy);
				if (q.y > 0.2) {                                                                 // over the roof, side to side
					line = seam(line, vec2(p.x, abs(q.z)), vec2(0.885, 0.0), vec2(0.84, 0.3), ln.xz);
					line = seam(line, vec2(p.x, abs(q.z)), vec2(0.27, 0.0), vec2(0.36, 0.24), ln.xz);
				}
				if (q.x > 0.02 && q.y > -0.06) { line = min(line, abs(q.z - zig(q.x + q.y) * 0.7) * 0.9); }   // and down its middle
				row = q.y + 0.066 - 0.05 * smoothstep(1.1, 1.7, q.x);
				vec3 b = vec3(q.x - 0.45, q.y - 0.42, abs(q.z) - 0.335);                         // (grooved toward the root of each horn, pitted along the nose)
				float up1 = dot(b, vec3(-0.17, 0.62, 0.766));
				b -= vec3(-0.17, 0.62, 0.766) * up1;
				rough = (n3(b * 62.0 + vec3(0.0, 0.0, up1 * 9.0)) - 0.5) * smoothstep(-0.2, -0.02, up1) * seen(62.0, w);
				rough += (n3(q * vec3(38.0, 60.0, 60.0)) - 0.5) * 0.7 * smoothstep(0.09, 0.02, abs(q.z)) * smoothstep(0.8, 1.1, q.x) * smoothstep(0.14, 0.22, q.y) * seen(60.0, w);
			} else {
				vec2 p = q.xy;
				line = seam(line, p, vec2(0.6, 0.02), vec2(0.5, -0.045), ln.xy);
				line = seam(line, p, vec2(0.5, -0.045), vec2(0.62, -0.105), ln.xy);
				line = seam(line, p, vec2(0.05, -0.05), vec2(0.27, -0.09), ln.xy);
				line = seam(line, p, vec2(0.45, -0.075), vec2(0.27, -0.09), ln.xy);
				if (q.x > 1.3) { line = min(line, abs(q.z - zig(q.y) * 0.4)); }                  // the two halves meet at the chin
				row = q.y + 0.03;
			}
			float i = floor(q.x / 0.085);
			float r = h3(vec3(i, 9.0, kind));                       // (no two alike, one in three missing)
			vec2 c = vec2(q.x - (i + 0.25 + 0.5 * h3(vec3(i, 2.0, kind))) * 0.085, row + 0.034 * (h3(vec3(i, 5.0, kind)) - 0.5));
			pit = (1.0 - smoothstep(0.002, 0.0035 + 0.0035 * r + w, length(c * vec2(0.7, 1.0)))) * step(0.33, r) * step(0.68, q.x) * step(q.x, kind < 1.5 ? 1.68 : 1.4) * seen(55.0, w);
		}
		float out1 = smoothstep(0.3, 0.6, open);                 // (none of it down in the hollows)
		float ink = (1.0 - smoothstep(0.0006, 0.0024 + 0.8 * w, line)) * out1 * mix(0.4, 1.0, seen(55.0, w));
		float near1 = (1.0 - smoothstep(0.0, 0.03, line)) * out1;
		pit *= out1;
		vec2 look = ivory(col, hh, lp, ln, uv, sd, clamp(open - 0.12 * near1 + 0.3 * min(rough, 0.0), 0.0, 1.0), w, big, mid, 0.4);
		col = mix(col, vec3(0.27, 0.165, 0.095), max(ink * 0.64, pit * 0.75));
		hh += rough * 0.009 - ink * 0.0022 - pit * 0.004;
		ROUGHNESS = look.x;
	} else if (kind < 3.5) {                                   // a tooth: enamel, brown where it sat in the gum, a little worn at the tip
		float y = UV.y;
		float str = mix(0.5, n3(vec3(UV.x * 46.0, y * 2.2, sd)), seen(260.0, w));
		float root = 1.0 - smoothstep(0.02, 0.5 + 0.35 * (mid - 0.5), y + 0.12 * (str - 0.5));
		col *= 0.95 + 0.08 * str;
		col = mix(col, col * vec3(0.84, 0.69, 0.47), root * 0.95);
		col = mix(col, vec3(0.27, 0.165, 0.09), (1.0 - smoothstep(-0.03, 0.17 + 0.1 * mid, y)) * 0.85);
		float crk = n3(vec3(UV.x * 13.0, y * 1.3, sd + 4.0));      // hairlines from root to tip
		float run = length(vec2(dFdx(crk), dFdy(crk))) / max(w, 0.00001);
		crk = (1.0 - smoothstep(0.0003, 0.0009 + 0.8 * w, abs(crk - 0.5) / max(run, 8.0))) * smoothstep(8.0, 16.0, run) * smoothstep(0.45, 0.6, n3(vec3(UV.x * 5.0, y * 2.0, sd + 8.0))) * seen(110.0, w);
		col = mix(col, vec3(0.5, 0.37, 0.23), crk * 0.35);
		col = mix(col, vec3(0.86, 0.8, 0.68), 0.4 * smoothstep(0.8, 1.0, y));
		hh = str * 0.0005 - crk * 0.0005;
		ROUGHNESS = 0.3 + 0.3 * root;
		SPECULAR = 0.5;
	} else {                                                   // horn: as the bone is, but grown ring by ring, and smooth and darker at its tip
		float tip = smoothstep(5.18, 5.56, lp.y);
		float ring1 = abs(fract(UV.y * 52.0 + 0.9 * n3(vec3(UV.x * 9.0, UV.y * 8.0, sd))) - 0.5) * 2.0;
		ring1 = mix(0.5, ring1, seen(100.0, w)) * (1.0 - tip);
		vec2 look = ivory(col, hh, lp, ln, UV, sd, open - 0.12 * (1.0 - ring1) * (1.0 - tip), w, big, mid, 0.3);
		col = mix(col, col * vec3(0.62, 0.52, 0.44), tip * 0.8);
		hh = hh * (1.0 - 0.7 * tip) + ring1 * 0.0018;
		ROUGHNESS = mix(look.x, 0.42, tip);
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	NORMAL = bump(nn, VERTEX, hh);
}
"""

const SAND_CODE := """
shader_type spatial;
render_mode diffuse_burley, cull_back;
varying vec3 lp;
NOISE
void vertex() { lp = VERTEX; }
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
// a fern pressed flat: q meters along its stalk and across it, w a pixel
float fern(vec2 q, float len, float w) {
	float t = q.x / len;
	if (t < 0.0 || t > 1.0) { return 0.0; }
	float y = abs(q.y);
	float env = 0.24 * len * pow(max(1.0 - t, 0.0), 0.75) * smoothstep(0.02, 0.2, t);
	float s = (q.x - y * 0.6) / (0.062 * len) + (q.y > 0.0 ? 0.5 : 0.0);
	float r = clamp(y / max(env, 0.001), 0.0, 1.0);
	float half1 = 0.36 * sqrt(max(1.0 - r * r, 0.0)) * smoothstep(0.0, 0.12, r + 0.05);
	float e = w / (0.062 * len) + 0.03;
	float leaf = (1.0 - smoothstep(half1 - e, half1 + e, abs(fract(s) - 0.5))) * (1.0 - smoothstep(env - w, env + w, y));
	return max(leaf, 1.0 - smoothstep(0.004, 0.006 + w, y - 0.003 * (1.0 - t)));
}
// a broad leaf, its veins left bare
float broad(vec2 q, float len, float w) {
	float t = clamp(q.x / len, 0.0, 1.0);
	float y = abs(q.y);
	float env = 0.3 * len * pow(max(sin(3.14159 * pow(t, 0.72)), 0.0), 0.85);
	float in1 = 1.0 - smoothstep(env - w - 0.002, env + w, y);
	float v1 = abs(fract((q.x - y * 0.75) / (0.12 * len)) - 0.5) * 0.12 * len;
	float vein = max(1.0 - smoothstep(0.002, 0.004 + w, v1), 1.0 - smoothstep(0.003, 0.005 + w, y));
	float stalk = (1.0 - smoothstep(0.003, 0.005 + w, y)) * step(-0.2 * len, q.x) * step(q.x, 0.02);
	return max(in1 * (1.0 - 0.8 * vein) * step(0.0, q.x) * step(q.x, len), stalk);
}
void fragment() {
	float w = max(length(dFdx(lp)), length(dFdy(lp)));
	vec2 p = UV;
	float grit = mix(0.5, n3(vec3(p * 430.0, 1.0)), seen(430.0, w));
	float grain = mix(0.5, n3(vec3(p * 130.0, 4.0)), seen(130.0, w));
	float drift = fb(vec3(p * vec2(1.3, 2.4), 2.0));
	vec3 col = COLOR.rgb * (0.8 + 0.2 * drift + 0.13 * grain + 0.14 * grit);
	col = mix(col, vec3(0.42, 0.3, 0.2), smoothstep(0.8, 0.9, n3(vec3(p * 95.0, 8.0))) * seen(95.0, w) * 0.7);
	// one leaf to a square
	vec2 g = p / vec2(1.5, 1.48) + vec2(0.0, 0.5);
	vec2 id = floor(g);
	vec2 q = (fract(g) - 0.5) * vec2(1.5, 1.48);
	float h1 = h3(vec3(id, 2.0));
	float an = 6.28318 * h3(vec3(id, 5.0));
	vec2 dr = vec2(cos(an), sin(an));
	float len = 0.72 + 0.4 * h1;
	q = vec2(dot(q, dr) + len * 0.46, dot(q, vec2(-dr.y, dr.x)));
	q.y += 0.12 * len * pow(abs(q.x / len), 2.0) * (h1 > 0.5 ? 1.0 : -1.0);
	float ink = h3(vec3(id, 9.0)) > 0.36 ? fern(q, len, w) : broad(q, len * 0.78, w);
	ink *= (0.42 + 0.5 * smoothstep(0.3, 0.6, fb(vec3(p * 13.0, 3.0)))) * COLOR.a;
	col = mix(col, vec3(0.33, 0.185, 0.115) * (0.85 + 0.3 * grain), clamp(ink, 0.0, 1.0));
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
}
"""

static var _mats := {}


static func owns(b: String) -> bool:
	return b.begins_with("md_")


static func material(b: String) -> Material:
	if not _mats.has(b):
		var m := ShaderMaterial.new()
		var code: String = {"md_sand": SAND_CODE, "md_head": HEAD_CODE}.get(b, BONE_CODE)
		m.shader = load("res://scripts/shader_ahead.gd").of(code.replace("NOISE", FS.NOISE).replace("IVORY", IVORY_CODE))
		_mats[b] = m
	return _mats[b]


static func materials() -> Array:
	return [material("md_bone"), material("md_head"), material("md_sand")]


static func dress(mi: MeshInstance3D, b: String) -> void:
	if b == "md_sand":
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- bones

# A number of its own for each bone, 0..1.
static func _h(a: float, b := 0.0) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)


# No two bones quite one color.
static func _tint(c: Color, seed: float) -> Color:
	var v := 0.93 + 0.1 * _h(seed, 3.0)
	return Color(c.r * v, c.g * v * (0.975 + 0.035 * _h(seed, 5.0)), c.b * v * (0.9 + 0.14 * _h(seed, 7.0)))


# A bone along rings [[where, half width, half depth, how clean 0..1, knuckle 0..1, turn, crest 0..1], ...]: widths lie toward `wide`,
# depths across it. A knuckle parts its end in two; a crest thins the edge toward `wide`. ends: 1 the first closed (a dome), 2 the last,
# 8 both cut flat, 0 none. joined: the last ring is the first again.
static func _bone(st: SurfaceTool, rings: Array, col: Color, wide: Vector3, n := 8, seed := 0.0, ends := 3, joined := false) -> void:
	var m := rings.size()
	var girth := 0.0
	for r: Array in rings:
		girth += (float(r[1]) + float(r[2])) * PI / m
	var along := _h(seed, 1.0) * 3.0
	var rows := []
	for i in m:
		var t := _along(rings, i, joined)
		var row := []
		if i > 0:
			along += (rings[i][0] as Vector3).distance_to(rings[i - 1][0])
		for j in n + 1:
			row.append([_round(rings[i], t, wide, TAU * (j % n) / n), Color(col, rings[i][3]), Vector2(girth * j / n, along)])
		rows.append(row)
	FK.grp(st, seed)
	for i in m - 1:
		for j in n:
			var out: Vector3 = ((rows[i][j][0] as Vector3) - rings[i][0]) + ((rows[i + 1][j + 1][0] as Vector3) - rings[i + 1][0])
			FK.quad(st, rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1], out)
	for e: int in [1, 2]:
		if ends & (e | 8) == 0:
			continue
		var i := 0 if e == 1 else m - 1
		var t := _along(rings, i, false) * (-1.0 if e == 1 else 1.0)
		var flat := ends & 8 != 0
		if flat:
			FK.grp(st, seed)
		var cap := [[(rings[i][0] as Vector3) + t * minf(rings[i][1], rings[i][2]) * (-0.12 if flat else 0.4), Color(col, 0.0 if flat else rings[i][3]), Vector2(along, 0.0)]]
		var u := (wide - t * wide.dot(t)).normalized()
		for j in n + 1:   # (no fibers run across an end: it has a grain of its own, the same both ways)
			var d: Vector3 = (rows[i][j][0] as Vector3) - rings[i][0]
			cap.append([rows[i][j][0], rows[i][j][1], Vector2(along + d.dot(u) * 0.12, d.dot(t.cross(u)) * 2.0)])
		for j in n:
			FK.tri(st, cap[0], cap[j + 1], cap[j + 2], t)


static func _along(rings: Array, i: int, joined: bool) -> Vector3:
	var m := rings.size()
	if joined and (i == 0 or i == m - 1):
		return ((rings[1][0] as Vector3) - rings[m - 2][0]).normalized()
	return ((rings[mini(i + 1, m - 1)][0] as Vector3) - rings[maxi(i - 1, 0)][0]).normalized()


# The place on a ring at angle a.
static func _round(r: Array, t: Vector3, wide: Vector3, a: float) -> Vector3:
	var sd := (wide - t * wide.dot(t)).normalized()
	if r.size() > 5 and r[5] != 0.0:
		sd = sd.rotated(t, r[5])
	var up := t.cross(sd)
	var c := cos(a)
	var deep: float = r[2]
	if r.size() > 4 and r[4] > 0.0:
		deep *= 1.0 - 0.5 * r[4] * exp(-c * c * 9.0)
	if r.size() > 6:
		deep *= 1.0 - 0.75 * r[6] * smoothstep(-0.3, 0.9, c)
	return (r[0] as Vector3) + sd * c * r[1] + up * sin(a) * deep


# The same bone as plain triangles, for what is solid.
static func _shell(out: PackedVector3Array, rings: Array, wide: Vector3, n := 4, joined := false) -> void:
	var m := rings.size()
	var rows := []
	for i in m:
		var t := _along(rings, i, joined)
		var row := []
		for j in n:
			row.append(_round(rings[i], t, wide, TAU * (j + 0.5) / n))
		rows.append(row)
	for i in m - 1:
		for j in n:
			var jj := (j + 1) % n
			out.append_array([rows[i][j], rows[i + 1][j], rows[i + 1][jj], rows[i][j], rows[i + 1][jj], rows[i][jj]])
	if joined:
		return
	for i: int in [0, m - 1]:
		for j in range(1, n - 1):
			out.append_array([rows[i][0], rows[i][j], rows[i][j + 1]])


# A knob of bone.
static func _knob(st: SurfaceTool, at: Vector3, r: Vector3, col: Color, seed: float, clean := 0.6, lat := 4, lon := 8) -> void:
	FK.sheet(st, lat, lon, func(i: int, j: int) -> Array:
		var th := PI * i / lat
		var a := TAU * (j % lon) / lon
		return [at + Vector3(cos(a) * sin(th), -cos(th), sin(a) * sin(th)) * r, Color(col, clean), Vector2(TAU * j / lon * r.x * 0.12, th * r.y * 2.0)], true, seed)


# ---------------------------------------------------------------- its back

# KEY's column c at x, in one smooth line.
static func _key(c: int, x: float) -> float:
	var n := KEY.size()
	var i := 0
	while i < n - 2 and x > KEY[i + 1][0]:
		i += 1
	var a: Array = KEY[i]
	var b: Array = KEY[i + 1]
	var p: Array = KEY[maxi(i - 1, 0)]
	var q: Array = KEY[mini(i + 2, n - 1)]
	var long: float = b[0] - a[0]
	return cubic_interpolate_in_time(a[c], b[c], p[c], q[c], clampf((x - a[0]) / long, 0.0, 1.0), long, p[0] - a[0] if i > 0 else -long, q[0] - a[0] if i < n - 2 else long * 2.0)


# The path's surface at x: x forward along it, y straight out of it, z to its right; the origin on its middle line.
static func _path(x: float) -> Transform3D:
	var e := 0.02
	var t := Vector3(e * 2.0, _key(1, x + e) - _key(1, x - e), _key(2, x + e) - _key(2, x - e)).normalized()
	var side := t.cross(Vector3.UP).normalized()
	return Transform3D(Basis(t, side.cross(t), side), Vector3(x, _key(1, x), _key(2, x)))


# The middle of the vertebra at x.
static func _body_at(x: float) -> Transform3D:
	var p := _path(x)
	p.origin -= p.basis.y * _key(3, x)
	return p


# Where the vertebrae of a stretch stand, evenly for their size: [[x, how long], ...]
static func _row(x0: float, x1: float) -> Array:
	var cum := [0.0]
	var steps := 120
	for i in steps:
		var a := lerpf(x0, x1, float(i) / steps)
		var b := lerpf(x0, x1, float(i + 1) / steps)
		cum.append(float(cum[i]) + lerpf(_path(a).origin.distance_to(_path(b).origin), _body_at(a).origin.distance_to(_body_at(b).origin), 0.7) / _key(7, (a + b) * 0.5))
	var all: float = cum[steps]
	var n := maxi(roundi(all), 1)
	var out := []
	var j := 0
	for i in n:
		var want := (i + 0.5) * all / n
		while j < steps - 1 and cum[j + 1] < want:
			j += 1
		var x := lerpf(x0, x1, (j + (want - float(cum[j])) / (float(cum[j + 1]) - float(cum[j]))) / steps)
		out.append([x, _key(7, x) * all / n])
	return out


# A vertebra: the drum with its rims, the arch and the blunt flat-topped spine, a process out to each side.
static func _vertebra(st: SurfaceTool, x: float, long: float, seed: float, plaster := false, hips := false) -> void:
	var xf := _body_at(x)
	var r := _key(4, x)
	var top := _key(3, x)
	var flat := _key(5, x)
	var wide := _key(6, x) + (0.1 if hips else 0.0)
	var col := PLASTER if plaster else _tint(IVORY, seed)
	var sd := seed * 0.99 + (1.0 if plaster else 0.0)
	var l := long * 0.5
	var ax := xf.basis.x
	_bone(st, [[xf * Vector3(-l * 0.93, 0, 0), r, r, 0.42], [xf * Vector3(l * 0.05, 0, 0), r * 0.77, r * 0.77, 0.95],
		[xf * Vector3(l * 0.93, 0, 0), r * 1.03, r * 1.03, 0.42]], col, xf.basis.z, 8 if r < 0.09 else 10, sd, 8)
	# (the spine leans back a little, and its top is a table: that is what one walks on)
	var lean := -0.1 * long * smoothstep(0.1, 0.2, top)
	_bone(st, [[xf * Vector3(0, minf(r * 0.4, top - 0.075), 0), long * 0.33, r * 0.5, 0.3], [xf * Vector3(lean, minf(lerpf(r, top, 0.6), top - 0.052), 0), long * 0.24, flat * 0.4, 0.75], [xf * Vector3(lean, top - 0.036, 0), long * 0.4, flat * 0.96, 0.8],
		[xf * Vector3(lean, top - 0.008, 0), long * 0.4, flat, 0.95]], col, ax, 8, sd, 2)
	var low := top - FLANK
	for sg: float in [-1.0, 1.0]:
		_bone(st, [[xf * Vector3(0.0, clampf(low - 0.05, -r * 0.25, r), sg * r * 0.3), long * 0.24, r * 0.34, 0.3], [xf * Vector3(-0.02 * long, low - 0.032, sg * wide * 0.6), long * 0.19, 0.026, 0.8],
			[xf * Vector3(-0.08 * long, low - 0.02, sg * wide * 0.93), long * 0.25, 0.024, 0.75]], col, ax, 5, sd, 2)


# ---------------------------------------------------------------- ribs, hips, shoulders

# One rib as _bone's rings; side 1 is its right (+z).
static func _rib(i: int, side: float) -> Array:
	var e: Array = RIBS[i]
	var x := RIB_X - RIB_STEP * i
	var c := _body_at(x).origin
	var top := c.y + 0.16
	var a: float = (top - float(e[1])) * 0.5
	var steps := 10 if e[2] > 140.0 else (8 if e[2] > 110.0 else 7)
	var floor_ := bool(e[3] == 0.0)   # (it runs in to the breastbone)
	var out := [[Vector3(x, c.y + 0.05, side * 0.07), 0.05, 0.036, 0.25, 0.0, 0.0]]
	for s in steps + 1:
		var f := float(s) / steps
		var phi := deg_to_rad(lerpf(12.0, e[2], f))
		var z: float = float(e[0]) * pow(sin(phi), 0.8)
		var y := top - a * (1.0 - signf(cos(phi)) * pow(absf(cos(phi)), 0.8))
		var u := (1.0 - cos(phi)) * 0.5
		var back: float = float(e[3]) * pow(u, 1.3) + (0.11 * sin(PI * u) if e[3] <= 0.0 else 0.0)
		var wide := lerpf(0.05, 0.036, f) + 0.014 * exp(-pow((f - 0.12) * 9.0, 2.0)) + (0.012 * smoothstep(0.86, 1.0, f) if floor_ else -0.012 * smoothstep(0.7, 1.0, f))
		out.append([Vector3(x - back, y, side * z), wide, lerpf(0.03, 0.021, f), 0.95 - 0.55 * smoothstep(0.22, 0.0, f) - 0.5 * smoothstep(0.9, 1.0, f), 0.0, side * (0.1 + 0.4 * f)])
	return out


# The breastbone's height at x.
static func _breast(x: float) -> float:
	var i := (RIB_X - x) / RIB_STEP
	var j := clampi(floori(i), 1, RIBS.size() - 2)
	return lerpf(RIBS[j][1], RIBS[j + 1][1], clampf(i - j, 0.0, 1.0))


static func _sternum() -> Array:
	var out := []
	for e: Array in [[0.8, 0.05], [0.88, 0.12], [1.05, 0.15], [1.35, 0.165], [1.65, 0.16], [1.88, 0.13], [2.06, 0.1], [2.17, 0.045]]:
		out.append([Vector3(e[0], _breast(e[0]) + 0.004, 0.0), e[1], 0.034 if e[1] > 0.06 else 0.022, 0.9 if e[1] > 0.06 else 0.5])
	return out


static func _ilium(s: float) -> Array:
	var o := func(x: float, y: float, z: float, h: float, d: float, clean: float) -> Array: return [Vector3(x, y, z * s), h, d, clean, 0.0, 0.16 * s, 1.0]
	return [o.call(-2.5, 2.93, 0.29, 0.05, 0.03, 0.4), o.call(-2.4, 2.95, 0.33, 0.1, 0.045, 0.7), o.call(-2.16, 2.99, 0.375, 0.14, 0.05, 0.95), o.call(-1.92, 3.05, 0.41, 0.19, 0.06, 1.0), o.call(-1.66, 3.1, 0.43, 0.245, 0.085, 0.85),
		o.call(-1.4, 3.13, 0.435, 0.26, 0.09, 0.8), o.call(-1.16, 3.2, 0.43, 0.2, 0.055, 0.95), o.call(-0.96, 3.27, 0.44, 0.13, 0.04, 1.0), o.call(-0.8, 3.3, 0.465, 0.115, 0.036, 0.8), o.call(-0.71, 3.3, 0.48, 0.06, 0.026, 0.45)]


static func _pubis(s: float) -> Array:
	return [[Vector3(-1.36, 3.02, s * 0.4), 0.1, 0.06, 0.4], [Vector3(-1.26, 2.82, s * 0.33), 0.062, 0.042, 0.85], [Vector3(-1.14, 2.6, s * 0.19), 0.05, 0.036, 0.95], [Vector3(-1.05, 2.43, s * 0.085), 0.075, 0.04, 0.7], [Vector3(-1.0, 2.35, s * 0.055), 0.05, 0.03, 0.4]]


static func _ischium(s: float) -> Array:
	return [[Vector3(-1.56, 3.02, s * 0.4), 0.1, 0.06, 0.4], [Vector3(-1.74, 2.84, s * 0.32), 0.058, 0.04, 0.85], [Vector3(-2.0, 2.62, s * 0.17), 0.045, 0.034, 0.95], [Vector3(-2.24, 2.43, s * 0.075), 0.062, 0.036, 0.7], [Vector3(-2.33, 2.36, s * 0.05), 0.04, 0.026, 0.4]]


static func _blade(s: float) -> Array:
	return [[Vector3(1.36, 3.45, s * 0.6), 0.1, 0.018, 0.5], [Vector3(1.46, 3.4, s * 0.68), 0.15, 0.022, 0.8], [Vector3(1.72, 3.24, s * 0.785), 0.118, 0.026, 0.95], [Vector3(1.98, 3.06, s * 0.79), 0.088, 0.034, 1.0],
		[Vector3(2.2, 2.9, s * 0.745), 0.105, 0.045, 0.9], [Vector3(2.36, 2.77, s * 0.68), 0.155, 0.058, 0.7], [Vector3(2.46, 2.68, s * 0.63), 0.12, 0.05, 0.4]]


# ---------------------------------------------------------------- legs

# A leg's joints with its stride; s 1 its right, -1 its left.
static func _joints(s: float, hind: bool) -> Array:
	var step := STRIDE * (s if hind else -s)
	var out := []
	for i in 3:
		var p: Vector3 = (HIND if hind else FORE)[i]
		out.append(Vector3(p.x + step * [0.0, 0.45, 1.0][i], p.y, p.z * s))
	return out


# From a to b: rings [[how far along 0..1, half width, half depth, clean, knuckle?], ...], bowed forward by `bow`.
static func _shaft(a: Vector3, b: Vector3, rings: Array, bow := 0.0) -> Array:
	var out := []
	for r: Array in rings:
		out.append([a.lerp(b, r[0]) + Vector3(bow * sin(PI * clampf(r[0], 0.0, 1.0)), 0, 0), r[1] * STOUT, r[2] * STOUT, r[3], r[4] if r.size() > 4 else 0.0])
	return out


static func _leg(st: SurfaceTool, s: float, hind: bool, seed: float) -> void:
	var j := _joints(s, hind)
	var a: Vector3 = j[0]
	var b: Vector3 = j[1]
	var c: Vector3 = j[2]
	var x := Vector3.RIGHT
	var o := Vector3(0, 0, s)
	var col := _tint(IVORY, seed)
	if hind:
		_knob(st, a + Vector3(0.0, 0.03, 0) - o * 0.06, Vector3(0.135, 0.135, 0.125), col, seed, 0.7, 5, 9)
		var thigh := _shaft(a + Vector3(-0.01, 0.13, 0) + o * 0.07, b + Vector3(0.02, 0.0, 0), [[0.0, 0.075, 0.05, 0.5], [0.05, 0.135, 0.09, 0.7], [0.16, 0.14, 0.098, 0.85], [0.3, 0.1, 0.084, 1.0], [0.5, 0.083, 0.08, 1.0], [0.7, 0.09, 0.088, 1.0],
			[0.83, 0.118, 0.115, 0.85, 0.3], [0.92, 0.15, 0.15, 0.7, 0.9], [0.98, 0.14, 0.14, 0.45, 1.0], [1.02, 0.085, 0.095, 0.2, 1.0]], 0.035)
		if s > 0.0:   # (a length of the right one never turned up)
			_bone(st, thigh.slice(0, 5), col, x, 11, seed)
			var p4: Vector3 = thigh[4][0]
			var p5: Vector3 = thigh[5][0]
			_bone(st, [[p4.lerp(p5, -0.09), 0.109, 0.105, 0.55], [p4.lerp(p5, -0.03), 0.112, 0.108, 0.9], [p4.lerp(p5, 1.03), 0.119, 0.117, 0.9], [p4.lerp(p5, 1.09), 0.117, 0.115, 0.55]], PLASTER, x, 11, 1.31, 8)
			_bone(st, thigh.slice(5), col, x, 11, seed)
		else:
			_bone(st, thigh, col, x, 11, seed)
		_knob(st, b + Vector3(0.178, 0.035, 0), Vector3(0.06, 0.092, 0.088), _tint(IVORY, seed + 0.3), seed + 0.02, 0.75)
		_bone(st, _shaft(b + Vector3(0.0, -0.075, 0), c, [[0.0, 0.1, 0.1, 0.25], [0.04, 0.15, 0.15, 0.6, 0.4], [0.12, 0.135, 0.13, 0.8, 0.2], [0.27, 0.088, 0.085, 1.0], [0.52, 0.066, 0.068, 1.0], [0.75, 0.072, 0.074, 0.95],
			[0.9, 0.1, 0.108, 0.75, 0.3], [0.97, 0.1, 0.11, 0.5, 0.6], [1.0, 0.07, 0.08, 0.2, 0.6]], 0.03), _tint(IVORY, seed + 0.1), x, 10, seed + 0.03)
		_bone(st, _shaft(b + Vector3(-0.08, -0.13, 0) + o * 0.165, c + Vector3(-0.06, 0.03, 0) + o * 0.13, [[0.0, 0.045, 0.03, 0.5], [0.08, 0.052, 0.034, 0.7], [0.3, 0.03, 0.025, 1.0], [0.7, 0.027, 0.024, 1.0], [0.92, 0.045, 0.034, 0.7],
			[1.0, 0.034, 0.028, 0.4]], -0.02), _tint(IVORY, seed + 0.2), x, 7, seed + 0.05)
	else:
		_knob(st, a + Vector3(0.0, 0.03, 0) - o * 0.02, Vector3(0.155, 0.15, 0.12), col, seed, 0.65, 5, 9)
		_bone(st, _shaft(a + Vector3(0.0, 0.05, 0) + o * 0.05, b, [[0.0, 0.1, 0.07, 0.5], [0.06, 0.155, 0.1, 0.7], [0.18, 0.15, 0.092, 0.85], [0.33, 0.1, 0.08, 1.0], [0.52, 0.078, 0.074, 1.0], [0.72, 0.09, 0.09, 0.95],
			[0.86, 0.12, 0.13, 0.8, 0.4], [0.94, 0.125, 0.145, 0.65, 0.9], [1.0, 0.09, 0.11, 0.25, 1.0]], -0.02), col, x, 11, seed)
		_bone(st, _shaft(b + Vector3(0.06, -0.08, 0) - o * 0.035, c + Vector3(0.035, 0, 0) - o * 0.035, [[0.0, 0.07, 0.075, 0.3], [0.06, 0.09, 0.09, 0.6], [0.2, 0.066, 0.066, 0.95], [0.5, 0.055, 0.056, 1.0], [0.78, 0.064, 0.066, 0.95],
			[0.92, 0.088, 0.092, 0.7, 0.3], [1.0, 0.062, 0.07, 0.3, 0.3]], 0.03), _tint(IVORY, seed + 0.1), x, 10, seed + 0.03)
		# (the elbow stands out behind)
		_bone(st, _shaft(b + Vector3(-0.2, 0.15, 0) + o * 0.02, c + Vector3(-0.09, 0.03, 0) + o * 0.075, [[0.0, 0.045, 0.05, 0.5], [0.07, 0.072, 0.066, 0.75], [0.26, 0.082, 0.06, 0.8], [0.42, 0.056, 0.046, 1.0], [0.72, 0.04, 0.04, 1.0],
			[0.92, 0.052, 0.052, 0.7], [1.0, 0.036, 0.036, 0.35]], -0.03), _tint(IVORY, seed + 0.2), x, 8, seed + 0.05)
	_foot(st, c, s, FEET[int(hind)], fmod(seed + 0.4, 0.8))


# Four toes, each three bones and a blunt claw, flat on the sand; the ankle's knobs, and the heel's.
const TOES := [-0.4, -0.14, 0.13, 0.42]
static func _foot(st: SurfaceTool, c: Vector3, s: float, k: float, seed: float) -> void:
	_knob(st, c + Vector3(0.0, -0.07, 0), Vector3(0.105, 0.075, 0.13) * k, _tint(IVORY, seed), seed, 0.6)
	_knob(st, c + Vector3(-0.13, -0.105, 0.02 * s), Vector3(0.095, 0.066, 0.062) * k, _tint(IVORY, seed + 0.2), seed + 0.01, 0.65)
	for e: float in [-1.0, 1.0]:
		_knob(st, c + Vector3(0.08, -0.118, 0.057 * e), Vector3(0.06, 0.049, 0.061) * k, _tint(IVORY, seed + 0.3 + 0.1 * e), seed + 0.03 + 0.01 * e, 0.5, 4, 6)
	for i in 4:
		var an: float = TOES[i] * s
		var d := Vector3(cos(an), 0, sin(an))
		var wide := Vector3(-d.z, 0, d.x)
		var mid := 1.0 if i == 1 or i == 2 else 0.86
		var from := c + Vector3(0.09, -0.125, (i - 1.5) * 0.066 * s) * k
		var ball := Vector3(c.x, PLINTH.y + 0.074 * k, c.z + (i - 1.5) * 0.045 * s) + d * 0.34 * k * mid
		var p2 := ball + d * 0.16 * k * mid - Vector3(0, 0.014, 0)
		var p3 := p2 + d * 0.12 * k * mid - Vector3(0, 0.008, 0)
		var claw := p3 + d * 0.17 * k * mid
		var r := 0.047 * k * mid
		var sd := seed + 0.05 * (i + 1)
		_bone(st, [[from, r, r * 0.92, 0.45], [from.lerp(ball, 0.45), r * 0.72, r * 0.72, 1.0], [from.lerp(ball, 0.84), r * 1.1, r * 1.06, 0.7, 0.3],
			[from.lerp(ball, 0.97), r * 0.85, r * 0.8, 0.25, 0.4]], _tint(IVORY, sd), wide, 6, sd)
		for e: Array in [[ball, p2, 1.0], [p2, p3, 0.9]]:
			var u: Vector3 = e[0]
			var v: Vector3 = e[1]
			var q: float = r * float(e[2])
			_bone(st, [[u.lerp(v, 0.05), q * 0.92, q * 0.85, 0.3], [u.lerp(v, 0.2), q * 1.06, q, 0.7], [u.lerp(v, 0.52), q * 0.76, q * 0.72, 1.0], [u.lerp(v, 0.9), q * 0.96, q * 0.9, 0.45]],
				_tint(IVORY, sd + e[2]), wide, 6, sd + 0.01 * float(e[2]))
		_bone(st, [[p3.lerp(claw, 0.04), r * 0.9, r * 0.85, 0.4], [p3.lerp(claw, 0.55) + Vector3(0, 0.002, 0), r * 0.8, r * 0.76, 0.9], [claw - Vector3(0, 0.026, 0), r * 0.32, r * 0.32, 0.9]],
			_tint(HORN, sd), wide, 6, sd + 0.02)


# ---------------------------------------------------------------- the skull

# Bone grown on a grid. solid says how far each point is from the bone before anything was cut out of it (inside: less than 0), gone how far
# from what was cut out; the surface runs where the greater of solid and -gone is 0, with a sharp edge where the two meet. Only the half with
# z over 0 is kept.
class Lump:
	var lo: Vector3
	var h: float
	var nx: int
	var ny: int
	var nz: int
	var solid := PackedFloat32Array()
	var gone := PackedFloat32Array()

	func _init(a: Vector3, b: Vector3, step: float) -> void:
		h = step
		lo = Vector3(a.x, a.y, -step * 0.5)   # (the middle plane runs halfway between the first two layers)
		nx = ceili((b.x - a.x) / h) + 1
		ny = ceili((b.y - a.y) / h) + 1
		nz = ceili(b.z / h + 0.5) + 1
		solid.resize(nx * ny * nz)
		solid.fill(1.0)
		gone = solid.duplicate()

	static func _soft(a: float, b: float, k: float) -> float:   # the greater of the two, the edge between them rounded by k
		var g := maxf(k - absf(a - b), 0.0) / k
		return maxf(a, b) + g * g * k * 0.25

	# Run into what is there with a fillet k.
	func _join(i: int, d: float, k: float) -> void:
		var o := solid[i]
		var g := maxf(k - absf(o - d), 0.0) / k
		solid[i] = minf(o, d) - g * g * k * 0.25

	func _span(a: Vector3, b: Vector3) -> Array:
		var pad := h * 3.0
		return [clampi(floori((a.x - pad - lo.x) / h), 0, nx - 1), clampi(ceili((b.x + pad - lo.x) / h), 0, nx - 1), clampi(floori((a.y - pad - lo.y) / h), 0, ny - 1),
			clampi(ceili((b.y + pad - lo.y) / h), 0, ny - 1), clampi(floori((a.z - pad - lo.z) / h), 0, nz - 1), clampi(ceili((b.z + pad - lo.z) / h), 0, nz - 1)]

	# From p to q, r0 thick at one end and r1 at the other; sq over 1 flattens it that way.
	func rod(p: Vector3, q: Vector3, r0: float, r1: float, k: float, sq := Vector3.ONE) -> void:
		var r := Vector3.ONE * (maxf(r0, r1) + k * 0.5)
		var s := _span(p.min(q) - r / sq, p.max(q) + r / sq)
		var d := q - p
		var inv := 1.0 / maxf(d.length_squared(), 0.000001)
		for i in range(s[0], s[1] + 1):
			for j in range(s[2], s[3] + 1):
				var at: int = (i * ny + j) * nz
				for e in range(s[4], s[5] + 1):
					var v := lo + Vector3(i, j, e) * h - p
					var t := clampf(v.dot(d) * inv, 0.0, 1.0)
					_join(at + e, ((v - d * t) * sq).length() - lerpf(r0, r1, t), k)

	# lean: how far it moves out (z) for each meter up, to lie along a slanting side.
	func _egg(c: Vector3, r: Vector3, turn: float, lean: float, pad: float, to: Callable) -> void:
		var big := Vector3.ONE * maxf(r.x, r.y) if turn != 0.0 else r
		big.z = r.z + absf(lean) * big.y
		var s := _span(c - big - Vector3.ONE * pad, c + big + Vector3.ONE * pad)
		var ct := cos(turn)
		var sn := sin(turn)
		for i in range(s[0], s[1] + 1):
			for j in range(s[2], s[3] + 1):
				var at: int = (i * ny + j) * nz
				for e in range(s[4], s[5] + 1):
					var v := lo + Vector3(i, j, e) * h - c
					v = Vector3(v.x * ct + v.y * sn, v.y * ct - v.x * sn, v.z - lean * v.y)
					var a := (v / r).length()
					to.call(at + e, a * (a - 1.0) / maxf((v / (r * r)).length(), 0.0001))

	func egg(c: Vector3, r: Vector3, k: float) -> void:
		_egg(c, r, 0.0, 0.0, k * 0.5, func(i: int, d: float) -> void: _join(i, d, k))

	# Cut out, its rim standing up by `lip`.
	func hole(c: Vector3, r: Vector3, turn := 0.0, lean := 0.0, lip := 0.0) -> void:
		_egg(c, r, turn, lean, 0.05, func(i: int, d: float) -> void:
			gone[i] = minf(gone[i], d)
			if lip > 0.0:
				solid[i] -= lip * exp(-d * d * 900.0))

	# Column c of rows [[x, ...], ...] at x, in one smooth line.
	static func line(rows: Array, c: int, x: float) -> float:
		var n := rows.size()
		var i := 0
		while i < n - 2 and x > rows[i + 1][0]:
			i += 1
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		var p: Array = rows[maxi(i - 1, 0)]
		var q: Array = rows[mini(i + 2, n - 1)]
		var long: float = b[0] - a[0]
		return cubic_interpolate_in_time(a[c], b[c], p[c], q[c], clampf((x - a[0]) / long, 0.0, 1.0), long, p[0] - a[0] if i > 0 else -long, q[0] - a[0] if i < n - 2 else long * 2.0)

	# A body with a flat roof and slanting sides, along x: rows [[x, foot, top, half its width at the foot, at the top], ...]; its edges rounded by e.
	func hull(rows: Array, e: float, k: float) -> void:
		for i in nx:
			var x := lo.x + i * h
			var end := maxf(float(rows[0][0]) - x, x - float(rows[-1][0]))
			if end > 0.15:
				continue
			var u := clampf(x, rows[0][0], rows[-1][0])
			var foot := line(rows, 1, u)
			var top := line(rows, 2, u)
			var wide := line(rows, 3, u)
			var slant := (wide - line(rows, 4, u)) / (top - foot)
			var n := 1.0 / sqrt(1.0 + slant * slant)
			for j in ny:
				var y := lo.y + j * h
				for c in nz:
					var z := lo.z + c * h
					var d := _soft((z - wide + slant * (y - foot)) * n, y - top + 0.5 * z * z, e)
					_join((i * ny + j) * nz + c, _soft(_soft(d, foot - y, e), end, 0.12), k)

	# A plank on edge that follows a line seen from above: rows [[x, z, foot, top, half as thick], ...]; its edges rounded by e.
	func plank(rows: Array, e: float, k: float) -> void:
		for i in nx:
			for c in nz:
				var p := Vector2(lo.x + i * h, lo.z + c * h)
				var best := 9.0
				var at := 0
				var on := 0.0
				for s in rows.size() - 1:
					var a := Vector2(rows[s][0], rows[s][1])
					var d := Vector2(rows[s + 1][0], rows[s + 1][1]) - a
					var t := clampf((p - a).dot(d) / d.length_squared(), 0.0, 1.0)
					var far := p.distance_to(a + d * t)
					if far < best:
						best = far
						at = s
						on = t
				if best > 0.17:
					continue
				var t := on * on * (3.0 - 2.0 * on) * 0.5 + on * 0.5
				var foot := lerpf(rows[at][2], rows[at + 1][2], t)
				var top := lerpf(rows[at][3], rows[at + 1][3], t)
				best -= lerpf(rows[at][4], rows[at + 1][4], t)
				for j in ny:
					var y := lo.y + j * h
					_join((i * ny + j) * nz + c, _soft(best, maxf(foot - y, y - top), e), k)

	func _read(f: PackedFloat32Array, p: Vector3) -> float:
		var q := Vector3(p.x - lo.x, p.y - lo.y, absf(p.z) - lo.z) / h
		var i := clampi(floori(q.x), 0, nx - 2)
		var j := clampi(floori(q.y), 0, ny - 2)
		var e := clampi(floori(q.z), 0, nz - 2)
		var u := clampf(q.x - i, 0.0, 1.0)
		var v := clampf(q.y - j, 0.0, 1.0)
		var w := clampf(q.z - e, 0.0, 1.0)
		var a := (i * ny + j) * nz + e
		var b := a + ny * nz
		return lerpf(lerpf(lerpf(f[a], f[a + 1], w), lerpf(f[a + nz], f[a + nz + 1], w), v), lerpf(lerpf(f[b], f[b + 1], w), lerpf(f[b + nz], f[b + nz + 1], w), v), u)

	func at(p: Vector3) -> float:
		return maxf(_read(solid, p), -_read(gone, p))

	func _slope(f: PackedFloat32Array, p: Vector3) -> Vector3:
		var e := h * 0.6
		return Vector3(_read(f, p + Vector3(e, 0, 0)) - _read(f, p - Vector3(e, 0, 0)), _read(f, p + Vector3(0, e, 0)) - _read(f, p - Vector3(0, e, 0)), _read(f, p + Vector3(0, 0, e)) - _read(f, p - Vector3(0, 0, e))) / (2.0 * e)

	# Its skin, in about `goal` triangles, most of them where it bends most: [corners, three of them to a triangle].
	func skin(goal: int) -> Array:
		for i in nx * ny:   # (the same on both sides of the middle)
			solid[i * nz] = solid[i * nz + 1]
			gone[i * nz] = gone[i * nz + 1]
		var f := solid.duplicate()
		for i in f.size():
			f[i] = maxf(f[i], -gone[i])
		var verts := PackedVector3Array()
		var norms := PackedVector3Array()
		var id := PackedInt32Array()
		id.resize(f.size())
		id.fill(-1)
		var up := ny * nz
		for i in nx - 1:
			for j in ny - 1:
				for e in nz - 1:
					var a := (i * ny + j) * nz + e
					if absf(f[a]) > h * 3.0:
						continue
					var c := [a, a + 1, a + nz, a + nz + 1, a + up, a + up + 1, a + up + nz, a + up + nz + 1]
					var ins := 0
					for v: int in c:
						if f[v] < 0.0:
							ins += 1
					if ins == 0 or ins == 8:
						continue
					var sum := Vector3.ZERO
					var n := 0
					var cuts := 0
					for g: Array in [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]:
						var x := f[c[g[0]]]
						var y := f[c[g[1]]]
						if (x < 0.0) != (y < 0.0):
							var t := x / (x - y)
							sum += Vector3(g[0] >> 2, (g[0] >> 1) & 1, g[0] & 1).lerp(Vector3(g[1] >> 2, (g[1] >> 1) & 1, g[1] & 1), t)
							n += 1
							if lerpf(solid[c[g[0]]], solid[c[g[1]]], t) < -lerpf(gone[c[g[0]]], gone[c[g[1]]], t):
								cuts += 1
					var p := lo + (Vector3(i, j, e) + sum / n) * h
					var from := p
					if cuts > 0 and cuts < n:   # a rim runs through here: on to it
						for turn in 3:
							var s1 := _slope(solid, p)
							var s2 := _slope(gone, p)
							var aa := s1.length_squared()
							var bb := s2.length_squared()
							var ab := s1.dot(s2)
							var det := aa * bb - ab * ab
							if det < 0.12 * aa * bb:
								break
							var d1 := _read(solid, p)
							var d2 := _read(gone, p)
							p -= s1 * ((d1 * bb - d2 * ab) / det) + s2 * ((d2 * aa - d1 * ab) / det)
						if p.distance_to(from) > h * 0.8:
							p = from + (p - from).limit_length(h * 0.8)
					else:   # down the slope on to the surface itself
						for turn in 2:
							var d1 := _read(solid, p)
							var d2 := -_read(gone, p)
							var s := _slope(solid, p) if d1 > d2 else -_slope(gone, p)
							p -= s * clampf(maxf(d1, d2) / maxf(s.length_squared(), 0.05), -h * 0.4, h * 0.4)
					var nn := _slope(solid, p).normalized() if cuts < n else Vector3.ZERO
					if cuts > 0:
						nn -= _slope(gone, p).normalized()
					if e == 0:
						p.z = 0.0
						nn.z = 0.0
					id[a] = verts.size()
					verts.append(p)
					norms.append(nn.normalized() if nn.length_squared() > 0.0001 else Vector3.UP)
		var tris := PackedInt32Array()
		for i in range(1, nx - 1):
			for j in range(1, ny - 1):
				for e in range(1, nz - 1):
					var a := (i * ny + j) * nz + e
					var s := f[a] < 0.0
					if s != (f[a + up] < 0.0):
						_quad(tris, verts, [id[a - nz - 1], id[a - 1], id[a], id[a - nz]], s)
					if s != (f[a + nz] < 0.0):
						_quad(tris, verts, [id[a - up - 1], id[a - 1], id[a], id[a - up]], not s)
					if s != (f[a + 1] < 0.0):
						_quad(tris, verts, [id[a - up - nz], id[a - nz], id[a], id[a - up]], s)
		return [verts, _thin(verts, norms, tris, goal)]

	static func _quad(tris: PackedInt32Array, v: PackedVector3Array, c: Array, turn: bool) -> void:
		if turn:
			c.reverse()
		if v[c[0]].distance_squared_to(v[c[2]]) <= v[c[1]].distance_squared_to(v[c[3]]):
			tris.append_array([c[0], c[1], c[2], c[0], c[2], c[3]])
		else:
			tris.append_array([c[1], c[2], c[3], c[1], c[3], c[0]])

	# The engine's own thinning-out, the step that comes nearest to `goal`.
	static func _thin(verts: PackedVector3Array, norms: PackedVector3Array, tris: PackedInt32Array, goal: int) -> PackedInt32Array:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_INDEX] = tris
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
		im.generate_lods(25.0, 60.0, [])
		var best := tris
		for i in im.get_surface_lod_count(0):
			var less := im.get_surface_lod_indices(0, i)
			if absi(less.size() / 3 - goal) < absi(best.size() / 3 - goal):
				best = less
		return best


static var _grown := {}

# The upper half: [x, foot, top, half its width at the foot, at the top]
const FACE_ROWS := [
	[-0.03, -0.03, 0.19, 0.16, 0.12], [0.08, -0.09, 0.232, 0.225, 0.165], [0.26, -0.11, 0.295, 0.262, 0.2], [0.46, -0.11, 0.375, 0.278, 0.21], [0.66, -0.1, 0.365, 0.285, 0.198], [0.85, -0.1, 0.325, 0.28, 0.158],
	[1.0, -0.1, 0.275, 0.264, 0.12], [1.2, -0.1, 0.243, 0.24, 0.1], [1.4, -0.1, 0.25, 0.208, 0.095], [1.54, -0.1, 0.238, 0.172, 0.085], [1.65, -0.09, 0.2, 0.13, 0.068], [1.735, -0.08, 0.13, 0.085, 0.045],
]

static func _skull() -> Array:
	if not _grown.has("skull"):
		var g := Lump.new(Vector3(-0.2, -0.3, 0), Vector3(1.88, 0.62, 0.5), 0.036)
		g.hull(FACE_ROWS, 0.05, 0.01)
		g.plank(UPPER, 0.03, 0.035)
		g.rod(Vector3(0.5, 0.325, 0.25), Vector3(0.9, 0.252, 0.222), 0.068, 0.046, 0.02, Vector3(1.0, 1.5, 1.0))        # the brow: it frowns a little
		g.rod(Vector3(0.88, 0.245, 0.185), Vector3(1.42, 0.2, 0.112), 0.03, 0.022, 0.035)                                   # and runs on beside the nose
		g.rod(Vector3(0.48, 0.3, 0.22), Vector3(0.45, 0.405, 0.32), 0.13, 0.116, 0.07)                                        # what a horn stands on
		g.rod(Vector3(0.74, 0.35, 0), Vector3(1.18, 0.255, 0), 0.026, 0.03, 0.035)                                          # the ridge of its nose
		g.rod(Vector3(1.18, 0.255, 0), Vector3(1.42, 0.27, 0), 0.03, 0.034, 0.035)
		g.rod(Vector3(1.42, 0.27, 0), Vector3(1.62, 0.2, 0), 0.034, 0.022, 0.035)
		g.rod(Vector3(0.02, 0.205, 0), Vector3(0.34, 0.325, 0), 0.026, 0.016, 0.03)                                            # and one behind, where the neck pulled
		g.rod(Vector3(0.22, -0.055, 0.3), Vector3(0.84, -0.062, 0.285), 0.05, 0.05, 0.025, Vector3(1.0, 1.0, 1.35))        # the cheekbone, its corner turned out
		g.rod(Vector3(0.5, -0.06, 0.3), Vector3(0.415, -0.118, 0.35), 0.048, 0.017, 0.03)
		g.rod(Vector3(0.475, 0.28, 0.27), Vector3(0.445, -0.03, 0.305), 0.062, 0.054, 0.02, Vector3(1.0, 1.0, 1.75))       # the bars behind and before the eye
		g.rod(Vector3(0.88, 0.24, 0.2), Vector3(0.855, -0.05, 0.268), 0.048, 0.052, 0.02, Vector3(1.0, 1.0, 1.5))
		g.rod(Vector3(0.36, 0.26, 0.245), Vector3(0.05, 0.18, 0.225), 0.056, 0.044, 0.025, Vector3(1.0, 1.0, 1.4))                                  # back over the temple, to a corner
		g.rod(Vector3(0.05, 0.18, 0.225), Vector3(-0.005, 0.095, 0.245), 0.042, 0.026, 0.03)
		g.rod(Vector3(0.2, 0.2, 0.245), Vector3(0.195, -0.12, 0.28), 0.062, 0.05, 0.025, Vector3(1.0, 1.0, 1.5))                                   # down to the jaw's joint
		g.rod(Vector3(0.195, -0.15, 0.245), Vector3(0.195, -0.15, 0.325), 0.044, 0.044, 0.015)
		g.egg(Vector3(-0.02, 0.0, 0), Vector3(0.09, 0.08, 0.08), 0.03)                                                      # what sits on the neck
		g.hole(Vector3(0.668, 0.125, 0.36), Vector3(0.148, 0.128, 0.24), 0.0, 0.0, 0.014)                                   # the eye, narrower below
		g.hole(Vector3(0.65, 0.035, 0.37), Vector3(0.088, 0.078, 0.2))
		g.hole(Vector3(1.085, 0.03, 0.24), Vector3(0.2, 0.088, 0.05), -0.08, -0.3)                                     # a shallow bay before it, and the hole in that
		g.hole(Vector3(1.0, 0.036, 0.28), Vector3(0.1, 0.068, 0.17), -0.25)
		g.hole(Vector3(1.585, 0.125, 0.15), Vector3(0.105, 0.05, 0.12), -0.5, 0.0, 0.016)                                      # the nostril
		g.hole(Vector3(0.325, 0.085, 0.37), Vector3(0.074, 0.13, 0.21), 0.12, 0.0, 0.008)                                   # behind the eye
		g.hole(Vector3(0.2, 0.33, 0.11), Vector3(0.1, 0.075, 0.055))                                                       # on its roof, a scar on either side
		g.hole(Vector3(0.92, -0.2, 0), Vector3(0.72, 0.16, 0.19))                                                            # the roof of the mouth
		_grown["skull"] = [g] + g.skin(2300)
	return _grown["skull"]


static func _jaw() -> Array:   # (its joint at the origin)
	if not _grown.has("jaw"):
		var g := Lump.new(Vector3(-0.24, -0.24, 0), Vector3(1.6, 0.2, 0.41), 0.032)
		g.plank(LOWER, 0.035, 0.01)
		g.rod(Vector3(0.05, -0.02, 0.245), Vector3(0.05, -0.02, 0.325), 0.042, 0.042, 0.025)                              # the cup of the joint
		g.rod(Vector3(-0.055, 0.0, 0.25), Vector3(-0.055, 0.0, 0.32), 0.03, 0.03, 0.025)
		g.rod(Vector3(0.24, -0.09, 0.315), Vector3(0.52, -0.08, 0.31), 0.022, 0.016, 0.03)                                # an edge where the muscle held
		g.hole(Vector3(0.0, 0.056, 0.285), Vector3(0.05, 0.05, 0.3))
		g.hole(Vector3(0.4, -0.032, 0.285), Vector3(0.082, 0.036, 0.2), -0.12, 0.0, 0.008)                                  # the window toward its back: right through
		g.hole(Vector3(0.24, 0.02, 0.335), Vector3(0.075, 0.06, 0.022))
		_grown["jaw"] = [g] + g.skin(950)
	return _grown["jaw"]


static func _head() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -0.12) * Basis(Vector3.BACK, 0.06), SKULL_AT)


static func _jaw_xf() -> Transform3D:
	return _head() * Transform3D(Basis(Vector3.BACK, -GAPE), JAW_AT)


# A grown bone, both halves. Its edges are a little paler, worn; what is cut out of it is a surface of its own, so its rims are sharp.
static func _lay(st: SurfaceTool, grown: Array, xf: Transform3D, col: Color, seed: float) -> void:
	var g: Lump = grown[0]
	var v: PackedVector3Array = grown[1]
	var q: PackedInt32Array = grown[2]
	var seen := {}
	var pale := col.lerp(Color(0.95, 0.89, 0.76), 0.75)
	var c := []
	for t in range(0, q.size(), 3):
		var mid := (v[q[t]] + v[q[t + 1]] + v[q[t + 2]]) / 3.0
		var cut := g._read(g.solid, mid) < -g._read(g.gone, mid)
		for i in 3:
			var key := q[t + i] * 2 + int(cut)
			if not seen.has(key):
				var p := v[q[t + i]]
				var n := _slope_of(g, p, cut)
				var open := clampf(minf(g.at(p + n * 0.05) / 0.05, g.at(p + n * 0.12) / 0.11), 0.0, 1.0)
				var tone := col
				if cut:
					open *= 0.85 * (1.0 - smoothstep(0.0, 0.1, -g._read(g.solid, p)))
				else:
					var thin := clampf(1.0 + g._read(g.solid, p - n * 0.03) / 0.03, 0.0, 1.0)
					tone = col.lerp(pale, thin * open)
				seen[key] = Color(tone, open)
			c.append([v[q[t + i]], seen[key], cut])
	for cut: bool in [false, true]:
		FK.grp(st, seed)
		for sg: float in [1.0, -1.0]:
			var m := Vector3(1, 1, sg)
			for t in range(0, c.size(), 3):
				if c[t][2] != cut:
					continue
				for i: int in ([0, 1, 2] if sg > 0.0 else [0, 2, 1]):
					var e: Array = c[t + i]
					var p: Vector3 = (e[0] as Vector3) * m
					st.set_uv2(Vector2(p.z, fposmod(seed, 1.0) if cut else seed))   # (no seams down in what was cut out)
					FK._v(st, [xf * p, e[1], Vector2(p.y + p.z, p.x) * 0.5 if cut else Vector2(p.x, p.y)])


static func _slope_of(g: Lump, p: Vector3, cut: bool) -> Vector3:
	return (-g._slope(g.gone, p) if cut else g._slope(g.solid, p)).normalized()


# The ring behind the horns, in the skull's space.
static func _on_ring(a: float) -> Vector3:
	return (HALO[0] as Vector3) + (Vector3(0.05, 0.9987, 0.0) * sin(a) + Vector3.BACK * cos(a)) * float(HALO[1])


static func _ring(n := 36) -> Array:
	var out := []
	for i in n + 1:
		var a := TAU * (i % n) / n - PI * 0.5
		var r: float = HALO[2] * (1.0 + 0.05 * sin(a * 3.0 + 1.0) + 0.035 * sin(a * 7.0))
		out.append([_on_ring(a), r * 1.05, r * 0.92, 0.9 + 0.1 * cos(a * 7.0)])
	return out


# What holds it: a short strut out of each corner of the skull's back, and (side 1) one out of the middle.
static func _struts(s: float) -> Array:
	var out := []
	for e: Array in ([[Vector3(0.1, 0.19, 0.215), -0.62]] + ([[Vector3(0.07, 0.21, 0.0), -PI * 0.5]] if s > 0.0 else [])):
		var a: Vector3 = (e[0] as Vector3) * Vector3(1, 1, s)
		var b := _on_ring(e[1]) * Vector3(1, 1, s)
		var bow := Vector3(-0.03, 0.0, 0.03 * signf(a.z))
		out.append([[a, 0.062, 0.056, 0.7], [a.lerp(b, 0.3) + bow * 0.7, 0.043, 0.04, 0.75], [a.lerp(b, 0.62) + bow, 0.033, 0.031, 1.0], [a.lerp(b, 0.85) + bow * 0.5, 0.042, 0.04, 0.8], [b, 0.05, 0.046, 0.75]])
	return out


# A horn's middle line, `steps` stretches from root to tip: rings as _bone's.
static func _horn(s: float, steps := 16) -> Array:
	var pts := [Vector3(0.46, 0.37, 0.3), Vector3(0.43, 0.5, 0.405), Vector3(0.41, 0.6, 0.51), Vector3(0.43, 0.71, 0.585), Vector3(0.49, 0.815, 0.615), Vector3(0.58, 0.9, 0.6), Vector3(0.68, 0.955, 0.56)]
	var thick := [0.106, 0.1, 0.09, 0.076, 0.059, 0.037, 0.005]
	var out := []
	for i in steps + 1:
		var u := 6.0 * i / steps
		var j := mini(int(u), 5)
		var p: Vector3 = (pts[j] as Vector3).cubic_interpolate(pts[j + 1], pts[maxi(j - 1, 0)], pts[mini(j + 2, 6)], u - j)
		var r := lerpf(thick[j], thick[j + 1], u - j)
		out.append([Vector3(p.x, p.y, p.z * s), r, r * 0.93, 0.9])
	return out


# As it is drawn: ridge on ridge out of its root, then smooth to a sharp tip; and the bone it sits on.
static func _horns(st: SurfaceTool, xf: Transform3D) -> void:
	for s: float in [-1.0, 1.0]:
		var line := _horn(s, 60)
		var rings := []
		for e: Array in [[8.8, 0.85, 0.0], [8.95, 1.1, 0.2], [9.5, 1.2, 0.75], [10.6, 1.16, 0.9], [11.4, 1.0, 0.25], [13.0, 1.12, 0.9], [14.0, 0.99, 0.3], [15.6, 1.09, 0.95], [16.6, 0.99, 0.35], [18.2, 1.07, 0.95], [19.2, 0.985, 0.45],
				[20.8, 1.055, 0.95], [21.9, 0.985, 0.5], [23.6, 1.04, 0.95], [24.8, 0.985, 0.6], [26.6, 1.02, 0.95], [28.0, 0.985, 0.7], [31.0, 1.0, 0.9], [36.0, 1.0, 0.95], [41.0, 1.0, 0.95], [46.0, 1.0, 0.95], [51.0, 1.0, 0.95], [56.0, 0.96, 0.95], [60.0, 1.0, 0.95]]:
			var i := int(e[0])
			var a: Array = line[i]
			var b: Array = line[mini(i + 1, 60)]
			var t: float = e[0] - i
			rings.append([(a[0] as Vector3).lerp(b[0], t), lerpf(a[1], b[1], t) * float(e[1]), lerpf(a[2], b[2], t) * float(e[1]), e[2]])
		_bone(st, _moved(rings, xf), HORN.lightened(0.04), xf.basis.x, 12, 4.3 + 0.2 * s, 2)
		var core := []
		for e: Array in [[4, 0.86, 0.6], [7, 0.88, 0.7], [10, 0.88, 0.4]]:
			core.append([line[e[0]][0], float(line[e[0]][1]) * float(e[1]), float(line[e[0]][2]) * float(e[1]), e[2]])
		_bone(st, _moved(core, xf), Color(0.82, 0.715, 0.535), xf.basis.x, 12, 0.35 + s * 0.05, 0)


# A tooth: pointed, bent back, a fine keel down its front and its back. Its root at p on the edge of the bone; it grows along d; `on` runs
# along the gum toward the hinge, `out` away from the tongue.
static func _tooth(st: SurfaceTool, xf: Transform3D, p: Vector3, d: Vector3, on: Vector3, out: Vector3, long: float, half: float, seed: float) -> void:
	var fat := minf(half * 0.7, 0.027)
	var back := (on + Vector3(-1.0, 0.0, 0.0)).normalized()
	var n := 8 if long > 0.06 else 6
	var steps := [[-0.12, 0.88], [0.08, 1.0], [0.34, 0.9], [0.62, 0.64], [0.85, 0.31]] if long > 0.095 else [[-0.16, 0.9], [0.18, 1.0], [0.62, 0.62]]
	var col := ENAMEL * (0.93 + 0.07 * _h(seed, 3.0))
	col.b *= 0.92 + 0.1 * _h(seed, 5.0)
	col.a = 1.0
	var rows := []
	for e: Array in steps + [[1.0, 0.0]]:
		var s: float = e[0]
		var c := p + d * long * s + back * long * 0.3 * s * absf(s) + out * long * 0.09 * sin(PI * s)
		var row := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			row.append([xf * (c - on * cos(a) * half * float(e[1]) + out * sin(a) * fat * float(e[1])), col, Vector2(float(j) / n, s)])
		rows.append([row, xf * c])
	for side in 2:   # (two surfaces, so the keels are sharp)
		FK.grp(st, 3.0 + seed * 0.98)
		for i in rows.size() - 1:
			var a: Array = rows[i][0]
			var b: Array = rows[i + 1][0]
			for j in range(side * n / 2, (side + 1) * n / 2):
				var way: Vector3 = (a[j][0] as Vector3) + a[j + 1][0] - (rows[i][1] as Vector3) * 2.0
				if i == rows.size() - 2:
					FK.tri(st, a[j], a[j + 1], b[j], way)
				else:
					FK.quad(st, a[j], a[j + 1], b[j + 1], b[j], way)


# The socket it stands in: a raised lip of bone, dark inside. An empty one goes in to a point.
static func _socket(st: SurfaceTool, xf: Transform3D, p: Vector3, d: Vector3, on: Vector3, out: Vector3, half: float, seed: float, empty: bool) -> void:
	var fat := minf(half * 0.7, 0.027)
	var n := 8 if half > 0.02 else 6
	var bone := Color(0.84, 0.735, 0.555)
	var rows := []
	for e: Array in [[-0.03, 0.017, 0.95], [0.0095, 0.0095, 0.72], [0.002, -0.0025, 0.0]] + ([[-0.02, -0.012, 0.0]] if empty else []):
		var row := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			row.append([xf * (p + d * float(e[0]) - on * cos(a) * (half + float(e[1])) + out * sin(a) * (fat + float(e[1]))), Color(bone, e[2]), Vector2(a * half, e[0])])
		rows.append(row)
	FK.grp(st, seed)
	for i in rows.size() - 1:
		for j in n:
			var mid: Vector3 = xf * p
			var way: Vector3 = (rows[i][j][0] as Vector3) + rows[i][j + 1][0] - mid * 2.0
			if i > 0:   # (into it)
				way = xf.basis * d - way.normalized()
			FK.quad(st, rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j], way)
	if empty:
		var foot := [xf * (p - d * 0.03), Color(bone, 0.0), Vector2.ZERO]
		for j in n:
			FK.tri(st, rows[-1][j], rows[-1][j + 1], foot, xf.basis * d)


# Both sides' teeth along a jaw's edge (UPPER, LOWER): up 1 or down -1; none: [side, which] that fell out long ago.
static func _teeth(st: SurfaceTool, xf: Transform3D, edge: Array, set1: Array, up: float, none: Array, seed: float) -> void:
	var y := 3 if up > 0.0 else 2
	var line := [Vector3(edge[-1][0], edge[-1][y], edge[-1][1])]
	for i in range(edge.size() - 2, -1, -1):
		line.append(Vector3(edge[i][0], edge[i][y], edge[i][1]))
	for i in set1.size():
		var want: float = set1[i][0]
		var j := 0
		while j < line.size() - 2 and want > (line[j] as Vector3).distance_to(line[j + 1]):
			want -= (line[j] as Vector3).distance_to(line[j + 1])
			j += 1
		var t := want / (line[j] as Vector3).distance_to(line[j + 1])
		var p := (line[j] as Vector3).lerp(line[j + 1], t)
		var on: Vector3 = ((line[j + 1] as Vector3) - line[maxi(j - 1, 0)]).lerp((line[mini(j + 2, line.size() - 1)] as Vector3) - line[j], t)
		if j == 0:   # (across the middle)
			on = Vector3(0, 0, 1).lerp(on.normalized(), t)
		on = Vector3(on.x, 0.0, on.z).normalized()
		var out := Vector3(on.z, 0.0, -on.x)
		for s: float in [1.0, -1.0]:
			var m := Vector3(1, 1, s)
			var sd := _h(seed + i, s)
			var long: float = set1[i][1] * (0.93 + 0.14 * sd)
			var d := Vector3(0.05 - 0.1 * _h(sd, 2.0), up, 0.0) + out * (0.12 if up < 0.0 else 0.04)
			var gap: bool = s == none[0] and i == none[1]
			var at := [p * m, (d * m).normalized(), on * m, out * m]
			_socket(st, xf, at[0], at[1], at[2], at[3], float(set1[i][2]) * 0.5, sd * 0.9, gap)
			if not gap:
				_tooth(st, xf, at[0], at[1], at[2], at[3], long, float(set1[i][2]) * 0.5, sd)


static func _face(st: SurfaceTool) -> void:
	var xf := _head()
	var jw := _jaw_xf()
	_lay(st, _skull(), xf, Color(0.85, 0.755, 0.58), 1.17)
	_lay(st, _jaw(), jw, Color(0.82, 0.72, 0.55), 2.43)
	_teeth(st, xf, UPPER, FANGS, -1.0, [-1.0, 9], 0.3)
	_teeth(st, jw, LOWER, FANGS_LOW, 1.0, [1.0, 7], 0.6)
	_horns(st, xf)
	_bone(st, _moved(_ring(), xf), Color(0.85, 0.76, 0.59), xf.basis.x, 9, 0.81, 0, true)
	for s: float in [1.0, -1.0]:
		for r: Array in _struts(s):
			_bone(st, _moved(r, xf), Color(0.82, 0.72, 0.54), Vector3.RIGHT, 7, 0.55 + 0.1 * s, 0)


# ---------------------------------------------------------------- the whole of it

static func _skeleton(st: SurfaceTool) -> void:
	var n := 0
	for r: Array in _row(-6.72, -1.98):   # the tail
		_vertebra(st, r[0], r[1], _h(n, 0.5), n == 7)
		if r[0] > -5.4 and r[0] < -2.3:   # (a small blade hangs under each of its thicker ones)
			var b := _body_at(r[0] - float(r[1]) * 0.5)
			var rr := _key(4, r[0])
			_bone(st, [[b * Vector3(0, -rr * 0.7, 0), 0.03, 0.035, 0.3], [b * Vector3(-0.05, -rr - 0.07, 0), 0.026, 0.018, 0.8], [b * Vector3(-0.12, -rr - 0.07 - rr * 0.9, 0), 0.036, 0.014, 0.8]], _tint(IVORY, _h(n, 0.8)), b.basis.x, 6, _h(n, 0.9) * 0.9, 2)
		n += 1
	for x: float in [-1.8, -1.52, -1.24]:   # between the hips
		_vertebra(st, x, 0.285, _h(n, 0.5), false, true)
		n += 1
	for i in RIBS.size():
		_vertebra(st, RIB_X - RIB_STEP * i, 0.275, _h(n, 0.5))
		n += 1
	for r: Array in _row(2.44, 5.1):   # the neck, a thin rib trailing from each side
		_vertebra(st, r[0], r[1], _h(n, 0.5))
		var b := _body_at(r[0])
		var rr := _key(4, r[0])
		for s: float in [-1.0, 1.0]:
			_bone(st, [[b * Vector3(0.06, -rr * 0.55, s * rr * 0.6), 0.026, 0.03, 0.3], [b * Vector3(0.0, -rr * 0.95, s * (rr + 0.02)), 0.022, 0.02, 0.8], [b * Vector3(-0.2, -rr * 1.0, s * (rr + 0.035)), 0.009, 0.008, 0.9]], _tint(IVORY, _h(n, s)), b.basis.z, 4, _h(n, s + 3.0) * 0.9, 2)
		n += 1
	# the tail ends in a flat bone like a spade
	var spade := []
	for e: Array in [[-6.7, 0.05, 0.4], [-6.76, 0.075, 0.6], [-6.83, 0.165, 0.9], [-6.88, 0.18, 1.0], [-6.94, 0.13, 1.0], [-6.99, 0.055, 0.9]]:
		var p := _path(e[0])
		spade.append([p.origin - p.basis.y * 0.042, e[1], 0.04 if e[1] > 0.06 else 0.028, e[2]])
	_bone(st, spade, _tint(IVORY, 0.33), Vector3.BACK, 10, 0.33)
	for i in RIBS.size():
		for s: float in [-1.0, 1.0]:
			var rib := _rib(i, s)
			var sd := _h(i, s) * 0.95
			var col := _tint(IVORY, sd)
			if i == 5 and s > 0.0 or i == 8 and s < 0.0:   # (two that were never found whole)
				var cut := 6 if i == 5 else 4
				_bone(st, rib.slice(0, cut + 1), col, Vector3.RIGHT, 6, sd, 1)
				var rest := rib.slice(cut).duplicate(true)
				for r: Array in rest:
					r[1] *= 1.06
					r[2] *= 1.1
					r[3] = maxf(r[3], 0.85)
				rest[0][3] = 0.5
				_bone(st, rest, PLASTER, Vector3.RIGHT, 6, 1.0 + sd)
			else:
				_bone(st, rib, col, Vector3.RIGHT, 6, sd)
	_bone(st, _sternum(), _tint(IVORY, 0.71), Vector3.BACK, 10, 0.71)
	for s: float in [-1.0, 1.0]:
		_bone(st, _ilium(s), _tint(IVORY, 0.12 + s * 0.05), Vector3.UP, 12, 0.12 + s * 0.05)
		_bone(st, _pubis(s), _tint(IVORY, 0.42 + s * 0.05), Vector3.RIGHT, 8, 0.42 + s * 0.05)
		_bone(st, _ischium(s), _tint(IVORY, 0.62 + s * 0.05), Vector3.RIGHT, 8, 0.62 + s * 0.05)
		_bone(st, _blade(s), _tint(IVORY, 0.82 + s * 0.05), Vector3(0.5, 1.0, 0.0), 12, 0.82 + s * 0.05)
		var sh: Vector3 = _joints(s, false)[0]   # (a hooked bone from the shoulder in toward the chest)
		_bone(st, [[sh + Vector3(0.05, 0.05, -0.05 * s), 0.09, 0.05, 0.4], [sh + Vector3(0.1, -0.07, -0.12 * s), 0.11, 0.045, 0.8], [sh + Vector3(0.09, -0.2, -0.2 * s), 0.085, 0.035, 0.9], [sh + Vector3(0.02, -0.3, -0.27 * s), 0.04, 0.026, 0.6]],
			_tint(IVORY, 0.92 + s * 0.05), Vector3.RIGHT, 8, 0.9 + s * 0.04)
		_leg(st, s, true, 0.2 + s * 0.1)
		_leg(st, s, false, 0.55 + s * 0.1)


# What carries it: three thin posts and a rod up the neck, black, its clamps brass.
static func _tail_post() -> Vector3:   # (where it stands on the museum's own floor)
	var x := -6.3
	return Vector3(x, 0.0, _key(2, x))


static func _under(x: float) -> Vector3:   # (the underside of the backbone)
	var b := _body_at(x)
	return b.origin - b.basis.y * (_key(4, x) + 0.012)


static func _steelwork(k: Dictionary) -> void:
	var st := FK.s(k, "x_iron")
	var br := FK.s(k, "x_gilt")
	var chest := Vector3(1.5, _breast(1.5) - 0.036, 0.0)
	var hips := _under(-1.52)
	var tail := _tail_post() + Vector3(0, 0.012, 0)
	var bed := PLINTH.y - 0.012
	for e: Array in [[[Vector3(1.05, bed, 0), Vector3(1.05, 1.3, 0), Vector3(1.09, 1.42, 0), Vector3(1.38, 1.62, 0), Vector3(1.46, 1.72, 0), chest], Vector3(1.05, bed, 0)],
		[[Vector3(-1.95, bed, 0), Vector3(-1.95, 1.85, 0), Vector3(-1.93, 1.98, 0), Vector3(-1.58, 2.4, 0), Vector3(-1.52, 2.54, 0), hips], Vector3(-1.95, bed, 0)],
		[[tail, _under(tail.x)], tail]]:
		var pts: Array = e[0]
		FK.sweep(st, pts, range(pts.size()).map(func(_i: int) -> float: return 0.021), BLACK, 9, 0.2, Vector3.BACK)
		var wide := 0.2 if e[1] == tail else 0.11
		FK.into(st, Transform3D(Basis(), e[1]), func(t: SurfaceTool) -> void:
			FK.turn(t, [[wide, 0.0, BLACK], [wide, 0.014], [wide - 0.008, 0.021, BLACK, true], [0.036, 0.028], [0.021, 0.05]], 18))
	# cradles
	for e: Array in [[chest, 0.15, Vector3.BACK, 0.03], [hips, 0.0, Vector3.BACK, 0.0], [_under(tail.x), 0.0, Vector3.BACK, 0.0]]:
		var at: Vector3 = e[0]
		if e[1] > 0.0:
			F.board(st, at + Vector3(0, -0.006, 0), Vector3(0.05, 0.012, float(e[1]) * 2.0 + 0.06), BLACK, 2, 0.002, 0.0)
			for s: float in [-1.0, 1.0]:
				_clamp(br, Transform3D(Basis(), at + Vector3(0, 0.03, s * (float(e[1]) + 0.022))))
		else:
			_band(br, at.x if e[0] != hips else -1.52)
	# the rod up the neck
	var rod := []
	for i in 15:
		rod.append(_under(lerpf(2.16, 5.02, i / 14.0)) - Vector3(0, 0.012, 0))
	FK.sweep(st, rod, rod.map(func(_p: Vector3) -> float: return 0.015), BLACK, 7, 0.4, Vector3.BACK)
	for x: float in [2.5, 3.02, 3.55, 4.08, 4.6, 4.97]:
		_band(br, x)


# A small brass block, bolted.
static func _clamp(br: SurfaceTool, xf: Transform3D) -> void:
	F.board(br, xf.origin, Vector3(0.036, 0.075, 0.016), BRASS, 1, 0.003, 0.0, xf.basis)


# A brass strap round the backbone's lower half and the rod under it.
static func _band(br: SurfaceTool, x: float) -> void:
	var b := _body_at(x)
	var r := _key(4, x) * 1.02 + 0.006
	var pts := []
	for i in 7:
		var a := PI * (1.0 + i / 6.0) + (0.0 if i > 0 and i < 6 else (-0.25 if i == 0 else 0.25))
		pts.append(b * Vector3(0, sin(a) * r - 0.004, cos(a) * r))
	FK.sweep(br, pts, pts.map(func(_p: Vector3) -> Vector2: return Vector2(0.015, 0.006)), BRASS, 4, 0.3, b.basis.x)
	_bar(br, b, Vector3(0, -r - 0.018, 0), Vector3(0.034, 0.042, 0.05), 0.0, BRASS)


# ---------------------------------------------------------------- the plinth

# Round the plinth, `d` in from its full size: a stop is [side sign x, side sign z, angle] on a corner, or [which, where along] on a side.
static func _stop(d: float, s: Array) -> Vector3:
	var hx := PLINTH.x * 0.5 - d
	var hz := PLINTH.z * 0.5 - d
	var r := maxf(CORNER - d, 0.03)
	if s.size() == 2:
		var most := (hz if int(s[0]) % 2 == 0 else hx) - r - 0.02
		var u := clampf(s[1], -most, most)
		return [Vector3(hx, 0, u), Vector3(u, 0, hz), Vector3(-hx, 0, u), Vector3(u, 0, -hz)][s[0]]
	return Vector3(s[0] * (hx - r) + cos(s[2]) * r, 0, s[1] * (hz - r) + sin(s[2]) * r)


const ROUND := 4
static func _corner(i: int, d := 0.0) -> Array:   # (corner i, from side i to side i + 1; a hair of each side with it)
	var sx: float = [1.0, -1.0, -1.0, 1.0][i]
	var sz: float = [1.0, 1.0, -1.0, -1.0][i]
	var out := []
	for j in ROUND + 1:
		out.append([sx, sz, PI * 0.5 * (i + float(j) / ROUND)])
	var x := sx * (PLINTH.x * 0.5 - CORNER - 0.02 - d)
	var z := sz * (PLINTH.z * 0.5 - CORNER - 0.02 - d)
	out.push_front([i, z if i % 2 == 0 else x])
	out.append([(i + 1) % 4, x if i % 2 == 0 else z])
	return out


# Which way a stop looks.
static func _looks(s: Array) -> Vector3:
	return VENTS[s[0]] if s.size() == 2 else Vector3(cos(s[2]), 0, sin(s[2]))


# A section run round it: prof [[how far in, y, alpha?, new group?], ...], bottom to top up the outside, then inward.
static func _round_run(st: SurfaceTool, stops: Array, prof: Array, col: Color, seed := 0.0, shut := false) -> void:
	var all := stops + ([stops[0]] if shut else [])
	FK.grp(st, seed)
	var v := 0.0
	for i in prof.size() - 1:
		var p: Array = prof[i]
		var q: Array = prof[i + 1]
		if i > 0 and p.size() > 3 and p[3]:
			FK.grp(st, seed)
		var d := Vector2(q[0] - p[0], q[1] - p[1])
		var u := 0.0
		for j in all.size() - 1:
			var long := _stop(0.0, all[j]).distance_to(_stop(0.0, all[j + 1]))
			var c := []
			for e: Array in [[p, j, 0], [p, j + 1, 0], [q, j + 1, 1], [q, j, 1]]:
				var r: Array = e[0]
				c.append([_stop(r[0], all[e[1]]) + Vector3(0, r[1], 0), WS.al(col, r[2] if r.size() > 2 else 1.0), Vector2(u + (long if e[1] == j + 1 else 0.0), v + (d.length() if e[2] == 1 else 0.0))])
			u += long
			FK.quad(st, c[0], c[1], c[2], c[3], (_looks(all[j]) + _looks(all[j + 1])) * d.y + Vector3.UP * d.x * 2.0)
		v += d.length()


# A side of the plinth: x along it, y up, z out of it; the origin on its full size.
static func _side(i: int) -> Transform3D:
	var o: Vector3 = VENTS[i]
	return Transform3D(Basis(Vector3.UP.cross(o), Vector3.UP, o), Vector3(o.x * PLINTH.x * 0.5, 0, o.z * PLINTH.z * 0.5))


# Where the way in is along side i, in _side's x.
static func _hole_x(i: int) -> float:
	return 0.0 if i % 2 == 0 else 2.4


static func _plinth(k: Dictionary) -> void:
	var wood := FK.s(k, "x_stave")
	var gilt := FK.s(k, "x_gilt")
	var cloth := FK.s(k, "w_velvet")
	var iron := FK.s(k, "x_iron")
	var jamb := HOLE.x * 0.5
	var edge := jamb + 0.03    # (the walls run in behind the vents' frames)
	var whole := []
	var parts := []
	for i in 4:
		var c := _corner(i)
		whole.append_array(c)
		var run := c.duplicate()
		for e: int in [i, (i + 1) % 4]:   # from one way in, round the corner, to the next
			var xf := _side(e)
			var h := _hole_x(e)
			var at := xf * Vector3(h + edge * signf((xf.affine_inverse() * _stop(0.0, c[4])).x - h), 0, 0)
			var stop := [e, at.z if e % 2 == 0 else at.x]
			if e == i:
				run.push_front(stop)
			else:
				run.append(stop)
		parts.append(run)
	var body := WS.al(WALNUT, 1.0)
	for i in 4:
		_round_run(wood, parts[i], [[0.004, 0.0, 0.6], [0.004, 0.085, 0.6], [0.012, 0.098, 0.2, true]], WS.al(WS.WALNUT_DARK, 1.0), 0.1 + 0.2 * i)
		_round_run(gilt, parts[i], [[0.012, 0.098, 0.3], [0.006, 0.103, 0.3], [0.006, 0.113, 0.1], [0.014, 0.121, 0.4], [0.022, 0.124, 0.5], [FACE, 0.134, 0.6]], GILT, 0.1)
		_round_run(wood, parts[i], [[FACE, 0.134], [FACE, 0.872]], body, 0.15 + 0.2 * i)
	_round_run(gilt, whole, [[FACE + 0.001, 0.866, 0.7], [0.026, 0.872, 0.5], [0.014, 0.876, 0.3, true], [0.004, 0.888, 0.1], [0.004, 0.9, 0.1], [0.012, 0.91, 0.4, true], [0.012, 0.918, 0.6], [0.02, 0.922, 0.7]], GILT, 0.3, true)
	_round_run(cloth, whole, [[0.024, 0.912], [0.007, 0.918], [0.002, 0.93], [0.001, 0.965], [0.007, 0.986], [0.02, 0.997], [0.04, 1.0], [BED - 0.045, 1.001], [BED - 0.03, 0.994]], CRIMSON, 0.4, true)
	_round_run(gilt, whole, [[BED - 0.036, 0.985, 0.6], [BED - 0.034, 1.004, 0.3], [BED - 0.026, 1.011, 0.1], [BED - 0.012, 1.011, 0.1], [BED - 0.004, 1.003, 0.4], [BED, 0.97, 0.7]], GILT, 0.5, true)
	_bed(k)
	for i in 4:
		var xf := _side(i)
		var h := _hole_x(i)
		# the way in: a frame of dark steel as deep as the wall
		for s: float in [-1.0, 1.0]:
			_bar(iron, xf, Vector3(h + s * (jamb + 0.0225), 0.441, -WALL * 0.5 - 0.0015), Vector3(0.045, 0.882, WALL + 0.009))
		_bar(iron, xf, Vector3(h, 0.866, -WALL * 0.5 - 0.0015), Vector3(HOLE.x, 0.0325, WALL + 0.008))
		# its grille, swung aside flat against the wood
		var g := h + jamb + 0.07
		for e: Array in [[g + 0.014, 0.44, 0.028, 0.83], [g + 0.536, 0.44, 0.028, 0.83], [g + 0.275, 0.039, 0.494, 0.028], [g + 0.275, 0.841, 0.494, 0.028]]:
			_bar(iron, xf, Vector3(e[0], e[1], 0.0), Vector3(e[2], e[3], 0.018))
		for j in 10:
			_bar(iron, xf, Vector3(g + 0.275, 0.094 + 0.0767 * j, -0.001), Vector3(0.494, 0.044, 0.006), 0.45, BLACK, [0, 1, 5])
		for y: float in [0.16, 0.72]:
			FK.sweep(gilt, [xf * Vector3(g - 0.012, y - 0.03, 0.002), xf * Vector3(g - 0.012, y + 0.03, 0.002)], [0.0085, 0.0085], BRASS, 7, 0.2)
			_bar(gilt, xf, Vector3(g - 0.024, y, -0.004), Vector3(0.02, 0.045, 0.006), 0.0, BRASS)
		for e: Array in ([[0.46, 1.68], [-1.68, -0.46]] if i % 2 == 0 else [[-4.68, -3.0], [-2.84, -1.16], [1.16, 1.98], [2.86, 4.68]]):
			_panel(k, xf, e[0], e[1], 0.19, 0.81)
	for i: int in [1, 3]:
		_plate(k, _side(i))
	_crawl(k)


# A plain bar, tilted by `tilt` about its length.
static func _bar(st: SurfaceTool, xf: Transform3D, at: Vector3, s: Vector3, tilt := 0.0, col := BLACK, not_ := []) -> void:
	var b := Basis(Vector3.RIGHT, tilt)
	for f in 6:
		if f in not_:
			continue
		var n := f / 2
		var o := Vector3.ZERO
		o[n] = 1.0 if f % 2 == 0 else -1.0
		var u := Vector3.ZERO
		u[(n + 1) % 3] = 1.0
		var v := Vector3.ZERO
		v[(n + 2) % 3] = 1.0
		FK.grp(st, 0.3)
		var c := []
		for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var p := (o + u * e.x + v * e.y) * s * 0.5
			c.append([xf * (at + b * p), col, Vector2(p.x, p.y + p.z)])
		FK.quad(st, c[0], c[1], c[2], c[3], xf.basis * (b * o))


# A raised panel in a thin gilt line.
static func _panel(k: Dictionary, xf: Transform3D, x0: float, x1: float, y0: float, y1: float) -> void:
	var at := xf * Transform3D(Basis(), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, -FACE))
	var w := x1 - x0
	var h := y1 - y0
	F.mitred(FK.s(k, "x_gilt"), w, h, [[0.0, -0.001, 0.6], [0.003, 0.006, 0.2], [0.011, 0.008, 0.1], [0.018, 0.004, 0.4], [0.02, -0.001, 0.7]], GILT, at)
	var wood := FK.s(k, "x_stave")
	var c := WS.al(WALNUT.lightened(0.05), 1.0)
	var open := F.mitred(wood, w - 0.1, h - 0.1, [[0.0, -0.001, 0.3], [0.0, 0.002, 0.3], [0.05, 0.011, 0.9], [0.053, 0.011, 1.0]], c, at, 0.4)
	FK.grp(wood, 0.35 + 0.1 * _h(x0, y0))
	var q := []
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p := e * open * 0.5
		q.append([at * Vector3(p.x, p.y, 0.011), c, p])
	FK.quad(wood, q[0], q[1], q[2], q[3], at.basis.z)


# The brass plate with its name.
static func _plate(k: Dictionary, side: Transform3D) -> void:
	var xf := side * Transform3D(Basis(), Vector3(0, 0.5, -FACE))
	var br := FK.s(k, "x_gilt")
	F.board(br, xf * Vector3(0, 0, 0.004), Vector3(1.86, 0.56, 0.01), Color(BRASS.darkened(0.12), 0.35), 0, 0.002, 0.0, xf.basis)
	F.mitred(br, 1.92, 0.62, [[0.0, 0.0, 0.5], [0.002, 0.016, 0.2], [0.012, 0.021, 0.1], [0.026, 0.017, 0.2], [0.034, 0.008, 0.5]], GILT, xf)
	var ink := FK.s(k, "x_lacquer")
	var dark := Color(0.09, 0.06, 0.05, 1.0)
	WS.word(ink, "HALOCERATOPS", xf, Vector3(0, 0.125, 0.0125), 0.125, dark, 1.6)
	WS.word(ink, "MAGNIFICUS", xf, Vector3(0, -0.035, 0.0125), 0.08, dark, 1.2)
	for i in 3:   # (what it ate, and who paid)
		FK.card(ink, xf * Vector3(0, -0.125 - 0.03 * i, 0.0125), Vector2([1.3, 1.36, 0.8][i], 0.009), "", xf.basis, dark)
	for p: Vector2 in [Vector2(-0.86, 0.21), Vector2(0.86, 0.21), Vector2(-0.86, -0.21), Vector2(0.86, -0.21)]:
		FK.into(br, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * signf(xf.basis.z.z)), xf * Vector3(p.x, p.y, 0.0085)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.014, 0.0, BRASS], [0.0115, 0.0045], [0.0, 0.0065]], 9))


# The sand, heaped a little round each foot.
static func _bed(k: Dictionary) -> void:
	var feet := []
	for s: float in [-1.0, 1.0]:
		for hind: bool in [true, false]:
			var c: Vector3 = _joints(s, hind)[2]
			feet.append(Vector2(c.x + 0.22, c.z))
	var hx := PLINTH.x * 0.5 - BED + 0.01
	var hz := PLINTH.z * 0.5 - BED + 0.01
	FK.sheet(FK.s(k, "md_sand"), 22, 8, func(i: int, j: int) -> Array:
		var x := lerpf(-hx, hx, i / 22.0)
		var z := lerpf(-hz, hz, j / 8.0)
		var near := 0.0
		for f: Vector2 in feet:
			near = maxf(near, exp(-((Vector2(x, z) - f) * Vector2(2.2, 3.4)).length_squared()))
		var rim := minf(hx - absf(x), hz - absf(z))
		var y := PLINTH.y - 0.014 + 0.006 * sin(x * 2.1 + z * 1.3) * smoothstep(0.0, 0.3, rim) + 0.026 * near
		return [Vector3(x, y, z), Color(0.64, 0.525, 0.365, 1.0 - smoothstep(0.15, 0.6, near)), Vector2(x, z)])


# Inside: raw boards all round, four posts, joists a hand apart from one's head.
static func _crawl(k: Dictionary) -> void:
	var st := FK.s(k, "x_stave")
	var ix := PLINTH.x * 0.5 - WALL
	var iz := PLINTH.z * 0.5 - WALL
	for i in 4:
		var xf := _side(i)
		var half := iz if i % 2 == 0 else ix
		var h := _hole_x(i)
		var hole := Rect2(h - HOLE.x * 0.5 - 0.035, -0.1, HOLE.x + 0.07, 0.975)
		for r in 4:
			var c := WS.al(RAW.lerp(RAW.darkened(0.22), _h(r, i)), 1.0)
			FK.grp(st, _h(i, r + 0.5) * 0.98)
			for e: Rect2 in WS._less(Rect2(-half, UNDER * r / 4.0, half * 2.0, UNDER / 4.0), hole):
				_flat(st, [Vector2(e.position.x, e.position.y), Vector2(e.end.x, e.position.y), e.end, Vector2(e.position.x, e.end.y)].map(func(p: Vector2) -> Vector3: return xf * Vector3(p.x, p.y, -WALL)), c, -xf.basis.z, xf.basis.x)
	for up: bool in [false, true]:
		for r in 10:
			var z0 := lerpf(-iz, iz, r / 10.0)
			var z1 := lerpf(-iz, iz, (r + 1) / 10.0)
			var y := UNDER if up else 0.012
			FK.grp(st, _h(r, 7.0 if up else 9.0) * 0.98)
			_flat(st, [Vector3(-ix, y, z0), Vector3(ix, y, z0), Vector3(ix, y, z1), Vector3(-ix, y, z1)], WS.al(RAW.lerp(RAW.darkened(0.25), _h(r, 3.0 if up else 4.0)), 1.0), Vector3.DOWN if up else Vector3.UP, Vector3.RIGHT)
	for i in 4:   # (the floor's edge at each way in)
		var xf := _side(i)
		var h := _hole_x(i)
		FK.grp(st, 0.5)
		var w := HOLE.x * 0.5
		_flat(st, [xf * Vector3(h - w, 0.012, -WALL), xf * Vector3(h + w, 0.012, -WALL), xf * Vector3(h + w, 0.0, -WALL + 0.03), xf * Vector3(h - w, 0.0, -WALL + 0.03)], WS.al(RAW, 0.5), Vector3.UP + xf.basis.z, xf.basis.x)
	for x: float in [-3.0, -1.0, 1.0, 3.0]:
		F.board(st, Vector3(x, UNDER - 0.0125, 0), Vector3(0.09, 0.028, iz * 2.0 - 0.004), WS.al(RAW.darkened(0.15), 1.0), 2, 0.004, 0.0)
	for p: Vector2 in POSTS:
		F.board(st, Vector3(p.x, 0.434, p.y), Vector3(0.1, 0.84, 0.1), WS.al(RAW.darkened(0.08), 1.0), 1, 0.006, 0.0)


# Four corners in one plane, the grain along `u`.
static func _flat(st: SurfaceTool, p: Array, col: Color, out: Vector3, u: Vector3) -> void:
	var v := u.cross(out)
	var c := p.map(func(a: Vector3) -> Array: return [a, col, Vector2(a.dot(u), a.dot(v))])
	FK.quad(st, c[0], c[1], c[2], c[3], out)


static func build(k: Dictionary) -> void:
	var st := FK.s(k, "md_bone")
	_skeleton(st)
	_face(FK.s(k, "md_head"))
	_steelwork(k)
	_plinth(k)


# ---------------------------------------------------------------- what is solid

static func _hull(pts: Array) -> Array:
	var c := ConvexPolygonShape3D.new()
	c.points = PackedVector3Array(pts)
	return [c, Vector3.ZERO, false]


static func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> Array:
	var b := BoxShape3D.new()
	b.size = Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0))
	return [b, Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5, false]


# Six corners round a limb at each end. (Turned a little: a box whose edge lies exactly along a face sticks to it in Godot's physics.)
static func _limb(a: Vector3, b: Vector3, ra: float, rb: float) -> Array:
	var t := (b - a).normalized()
	var u := (Vector3.BACK - t * t.z).normalized()
	var v := t.cross(u)
	var pts := []
	for e: Array in [[a, ra], [b, rb]]:
		for j in 6:
			pts.append((e[0] as Vector3) + (u * cos(TAU * j / 6.0 + 0.37) + v * sin(TAU * j / 6.0 + 0.37)) * float(e[1]))
	return _hull(pts)


const WALK := [-7.0, -6.0, -5.2, -4.4, -3.4, -2.4, -1.5, -0.7, 0.2, 1.2, 1.9, 2.45, 2.95, 3.35, 3.7, 4.5, 4.85, 5.32]   # (where the path along its back bends)

static func _across(x: float) -> Array:   # the path's section at x: its flat middle, its lower edges, its underside
	var p := _path(x)
	var w := _key(6, x)
	var low := _key(3, x) + _key(4, x)
	return [p * Vector3(0, 0, 0.13), p * Vector3(0, 0, -0.13), p * Vector3(0, -FLANK, w), p * Vector3(0, -FLANK, -w), p * Vector3(0, -low, w * 0.45), p * Vector3(0, -low, -w * 0.45)]


static func solids() -> Array:
	var hx := PLINTH.x * 0.5
	var hz := PLINTH.z * 0.5
	var w := HOLE.x * 0.5
	var slab := []
	for i in 4:
		for j: int in [0, 1, 3, 4]:
			var p := _stop(0.0, _corner(i)[j + 1])
			slab.append_array([p + Vector3(0, UNDER, 0), p + Vector3(0, PLINTH.y, 0)])
	var out := [_hull(slab)]
	for sg: float in [-1.0, 1.0]:   # a hole in the middle of each end, one in each long side, not opposite each other
		out.append(_box(sg * (hx - WALL), sg * hx, 0.0, UNDER, -hz + WALL, -w))
		out.append(_box(sg * (hx - WALL), sg * hx, 0.0, UNDER, w, hz - WALL))
		var c := 2.4 * sg
		out.append(_box(-hx + WALL, c - w, 0.0, UNDER, sg * (hz - WALL), sg * hz))
		out.append(_box(c + w, hx - WALL, 0.0, UNDER, sg * (hz - WALL), sg * hz))
	for p: Vector2 in POSTS:
		out.append(_box(p.x - 0.05, p.x + 0.05, 0.0, UNDER, p.y - 0.05, p.y + 0.05))
	for i in WALK.size() - 1:
		out.append(_hull(_across(WALK[i]) + _across(WALK[i + 1])))
	# the breastbone and the ribs run in to it: a floor
	for s: float in [-1.0, 1.0]:
		var pts := []
		for x: float in [0.82, 1.3, 1.78, 2.1]:
			var y := _breast(x)
			pts.append_array([Vector3(x, y + 0.034, 0), Vector3(x, y - 0.03, 0), Vector3(x, y + 0.055, 0.28 * s), Vector3(x, y - 0.01, 0.28 * s), Vector3(x, y + 0.115, 0.5 * s), Vector3(x, y + 0.05, 0.5 * s)])
		out.append(_hull(pts))
		var hip := []
		for r: Array in _ilium(s):
			for u: float in [-1.0, 1.0]:
				hip.append_array([(r[0] as Vector3) + Vector3(0, r[1] * u, 0.03), (r[0] as Vector3) + Vector3(0, r[1] * u, -0.03)])
		out.append(_hull(hip))
		for hind: bool in [true, false]:
			var j := _joints(s, hind)
			var k: float = FEET[int(hind)]
			out.append(_limb((j[0] as Vector3) + Vector3(0, 0.12, 0.05 * s), (j[1] as Vector3) + Vector3(0.02, -0.03, 0), 0.14, 0.18))
			out.append(_limb(j[1], j[2], 0.175 if hind else 0.165, 0.14 if hind else 0.13))
			var c: Vector3 = j[2]
			var foot := []
			for e: Array in [[-0.2, 0.06, 0.18], [0.12, 0.13, 0.2], [0.42, 0.24, 0.13], [0.8, 0.27, 0.07]]:
				for u: float in [-1.0, 1.0]:
					var at := Vector3(c.x + float(e[0]) * k, PLINTH.y - 0.02, c.z + float(e[1]) * k * u)
					foot.append_array([at, at + Vector3(0, float(e[2]) + 0.02, 0)])
			out.append(_hull(foot))
	out.append(_box(1.03, 1.07, PLINTH.y - 0.02, 1.45, -0.02, 0.02))
	out.append(_box(-1.97, -1.93, PLINTH.y - 0.02, 2.0, -0.02, 0.02))
	var t := _tail_post()
	out.append(_box(t.x - 0.021, t.x + 0.021, 0.0, _under(t.x).y, t.z - 0.021, t.z + 0.021))
	# the skull in slices, over the roof of its mouth (what a horn stands on is the horn's)
	var head := _head()
	var skin := _skull()
	for e: Array in [[-0.05, 0.3], [0.28, 0.6], [0.58, 0.92], [0.92, 1.16], [1.14, 1.45], [1.43, 1.9]]:
		out.append(_hull(_outline(skin[1], head, e[0], e[1])))
	# all that is thin, as it is drawn: ribs, the bones under the hips, shoulder blades, horns, the ring, the lower jaw
	var f := PackedVector3Array()
	for s: float in [-1.0, 1.0]:
		for i in RIBS.size():
			_shell(f, _rib(i, s), Vector3.RIGHT)
		_shell(f, _pubis(s), Vector3.RIGHT)
		_shell(f, _ischium(s), Vector3.RIGHT)
		_shell(f, _blade(s), Vector3(0.5, 1.0, 0.0))
		var horn := []
		for i in range(0, 17, 2):
			horn.append(_horn(s)[i])
		_shell(f, _moved(horn, head), head.basis.x, 6)
		var bar := []   # (the lower jaw's plank)
		for i: int in [1, 3, 5, 7, 9, 10, 13]:
			var r: Array = LOWER[i]
			bar.append([Vector3(r[0], (float(r[2]) + float(r[3])) * 0.5, float(r[1]) * s), (float(r[3]) - float(r[2])) * 0.66, float(r[4]) * 1.3])
		_shell(f, _moved(bar, _jaw_xf()), Vector3.UP)
		for r: Array in _struts(s):
			_shell(f, _moved(r, head), head.basis.x)
	_shell(f, _moved(_ring(20), head), head.basis.x, 6, true)
	var thin := ConcavePolygonShape3D.new()
	thin.backface_collision = true
	thin.set_faces(f)
	out.append([thin, Vector3.ZERO, false])
	return out


static func _moved(rings: Array, xf: Transform3D) -> Array:
	return rings.map(func(r: Array) -> Array:
		var q := r.duplicate()
		q[0] = xf * (r[0] as Vector3)
		return q)


# The skull's outermost corners between x0 and x1 (both sides of it), above the teeth.
static func _outline(v: PackedVector3Array, xf: Transform3D, x0: float, x1: float) -> Array:
	var best := {}
	var far := {}
	for p in v:
		if p.x < x0 or p.x > x1 or p.y > 0.385:
			continue
		for a in 5:
			for b in 12:
				var th := PI * (a + 0.5) / 5.0
				var d := Vector3(sin(th) * cos(TAU * b / 12.0), cos(th), absf(sin(th) * sin(TAU * b / 12.0)))
				var key := a * 12 + b
				if not best.has(key) or p.dot(d) > float(best[key]):
					best[key] = p.dot(d)
					far[key] = p
	var out := []
	var had := {}
	for key: int in far:
		var p: Vector3 = far[key]
		if not had.has(p):
			had[p] = true
			out.append_array([xf * p, xf * (p * Vector3(1, 1, -1))])
	return out
