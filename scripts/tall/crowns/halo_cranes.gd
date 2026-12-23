# Paper cranes: eleven folded cranes in red, white, gold and blue, hovering just over a thin ring of warm light. Each is folded
# from flat facets with crisp creases, colored outside and plain paper inside, and printed with a pattern of its own (blossoms,
# clouds, waves, checks and so on). The ring carries them slowly round; they bob in turn and tip their wings.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_cranes"
const CROWN_LABEL := "Paper cranes"

const R := 0.166
const N := 11
# each crane: [how far outside the ring, how high, size, heading off the ring's own, nose up, bank, how far up its wings are
# built (degrees)]; which paper it is comes from its place in the row (PAPER)
const CRANES := [
	[0.002, 0.0193, 0.96, 0.10, 0.06, 0.05, 47.0], [-0.004, 0.0293, 0.89, -0.14, 0.16, -0.06, 54.0], [0.004, 0.0198, 0.94, 0.06, 0.02, 0.09, 40.0],
	[-0.002, 0.0308, 0.91, -0.06, 0.10, 0.02, 50.0], [0.003, 0.0188, 0.97, 0.16, 0.08, -0.05, 45.0], [-0.005, 0.0303, 0.88, -0.10, 0.18, 0.07, 57.0],
	[0.004, 0.0203, 0.95, 0.04, 0.04, 0.03, 42.0], [-0.002, 0.0293, 0.93, 0.14, 0.12, -0.08, 51.0], [0.003, 0.0193, 0.96, -0.12, 0.05, 0.06, 46.0],
	[-0.004, 0.0308, 0.89, 0.08, 0.15, 0.00, 55.0], [0.002, 0.0243, 0.92, -0.04, 0.09, 0.08, 43.0]]
const MM := 0.001              # the folds below are in millimeters

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("CraneHalo", hull, 0.082, -0.17)
	h[0].set_meta("card_lift", 0.85)   # (its Wardrobe card seen from higher up, or the ring is a thin line: outfit_thumbs.gd card_lift)
	C.put(h[1], "Ring", _mesh("ring"), C.mat("cranes_ring", RING, {"rim": "#ffb84e", "core": "#fff3cf"}, "unshaded, shadows_disabled"))
	C.put(h[1], "Glow", _mesh("glow"), C.glow_mat("cranes_glow", "#ffb24a", "#ffe6b0", 0.1)).extra_cull_margin = 0.05
	C.put(h[1], "Cranes", _mesh("cranes"), C.mat("cranes", _table() + FLY + PATTERNS + PAPER, {"red": "#c4202b", "wine": "#8e1220", "white": "#ebe6da", "cream": "#f2dfb4",
			"gold": "#d9a63a", "blue": "#2560b4", "navy": "#17336f", "sky": "#8fbbe6", "rose": "#e2798c", "warm": "#ffb95a"}, "diffuse_burley, cull_disabled")).extra_cull_margin = 0.05
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		match what:
			"ring":
				C.torus(b, R, 0.0027, 96, 7, Color.WHITE, 0.0)
			"glow":
				for i in 36:
					C.glow(b, C.radial(TAU * i / 36.0) * R, 0.042, i / 36.0, 0.13)
			"cranes":
				for i in N:
					_crane(b, i)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# ---- where each one is ----

static func _spot(i: int) -> Vector3:
	return C.radial(TAU * i / N) * (R + float(CRANES[i][0])) + Vector3(0, CRANES[i][1], 0)


# Its axes: outward, up, forward along the ring (the shader's `pose` is the same sum).
static func _pose(i: int) -> Array:
	var q: Array = CRANES[i]
	var o := C.radial(TAU * i / N)
	var f: Vector3 = C.around(TAU * i / N) * cos(float(q[3])) + o * sin(float(q[3]))
	var s := Vector3(0, 1, 0).cross(f)
	f = f * cos(float(q[4])) + Vector3(0, sin(float(q[4])), 0)
	var u := f.cross(s)
	var r: float = q[5]
	return [s * cos(r) - u * sin(r), u * cos(r) + s * sin(r), f]


static func _table() -> String:
	var a := []
	var b := []
	for i in N:
		var q: Array = CRANES[i]
		a.append("vec4(%.5f, %.5f, %.5f, %.5f)" % [TAU * i / N, R + float(q[0]), q[1], q[2]])
		b.append("vec4(%.5f, %.5f, %.5f, 0.0)" % [q[3], q[4], q[5]])
	return "\nconst vec4 CRANE_A[11] = {" + ", ".join(a) + "};\nconst vec4 CRANE_B[11] = {" + ", ".join(b) + "};\n"


# ---- how it is folded (x out to the side, y up, z forward, in millimeters) ----

# One flat facet, its printed side toward `out`. Every facet has a smoothing group of its own. `at` puts a crane's own points
# in place, `flat` gives where on the sheet of paper each corner was. UV the place on the paper; how far a point is from the
# facet's three edges goes in UV2 and the color's blue (in mm; blue times 1/100), so the shader can draw the creases; `none`
# has a bit for each edge that is no fold. The color's alpha: how open to the light each corner is.
static func _facet(b, i: int, part: float, at: Callable, p: Array, flat: Array, out: Vector3, ao: Array, none := 0) -> void:
	b.group()
	var v := []
	for k in 3:
		var e0: Vector3 = p[(k + 1) % 3]
		var e1: Vector3 = p[(k + 2) % 3]
		var tall := ((p[k] as Vector3) - e0).cross((e1 - e0).normalized()).length()
		b.paint(Color(i / 255.0, none / 255.0, tall / 100.0 if k == 2 else 0.0, ao[k]), part)
		v.append(b.add(at.call(p[k]), flat[k], Vector2(tall if k == 0 else 0.0, tall if k == 1 else 0.0)))
	b.tri(v[0], v[1], v[2], (at.call(out) as Vector3) - (at.call(Vector3.ZERO) as Vector3))


static func _crane(b, i: int) -> void:
	var c := _spot(i)
	var ax := _pose(i)
	var k: float = float(CRANES[i][2]) * MM
	var at := func(p: Vector3) -> Vector3: return c + ((ax[0] as Vector3) * p.x + (ax[1] as Vector3) * p.y + (ax[2] as Vector3) * p.z) * k
	var up := Vector3(0, 1, 0)
	for sd: float in [1.0, -1.0]:
		var m := Vector3(sd, 1, 1)
		var side := Vector3(sd, 0, 0)
		# ---- the body: a keel below, a small peak between the wings
		var front := Vector3(0, -3, 15)
		var back := Vector3(0, -3, -15)
		var keel := Vector3(0, -11, 0)
		var hip := Vector3(6.4, 1.6, 0) * m
		var peak := Vector3(0, 13.5, 0)
		var side_flat := func(p: Vector3) -> Vector2: return Vector2(p.z, p.y + 40.0 * sd)
		for q: Array in [[keel, front, hip, 0.6, 0.6, 0.75], [keel, hip, back, 0.6, 0.75, 0.6]]:
			_facet(b, i, 1.0, at, [q[0], q[1], q[2]], [side_flat.call(q[0]), side_flat.call(q[1]), side_flat.call(q[2])], side * 2.0 - up, [q[3], q[4], q[5]])
		for q: Array in [[peak, front, hip], [peak, hip, back]]:
			_facet(b, i, 1.0, at, q, [side_flat.call(q[0]), side_flat.call(q[1]), side_flat.call(q[2])], side + up * 0.5, [1.0, 0.5, 0.5])
		_wing(b, i, at, sd)
		# ---- the neck: a narrow strip folded lengthwise, open at the back; each side has one more fold down it
		var n0 := Vector3(0, -7, 10)
		var n1 := Vector3(0, 27, 36)
		var c0 := Vector3(3.7, -0.6, 9) * m
		var c1 := Vector3(1.75, 27.0, 33.8) * m
		var u0 := Vector3(2.6, 5, 6) * m
		var u1 := Vector3(1.0, 26.2, 31.4) * m
		var strip := func(p: Vector3) -> Vector2: return Vector2(p.y * 0.79 + p.z * 0.6 + 90.0, (p.z * 0.79 - p.y * 0.6) * sd)
		_quad(b, i, 2.0, at, [n0, c0, c1, n1], strip, side + Vector3(0, -0.6, 0.8), [0.45, 0.5, 1.0, 1.0])
		_quad(b, i, 2.0, at, [c0, u0, u1, c1], strip, side + Vector3(0, 0.3, -0.4), [0.5, 0.5, 1.0, 1.0])
		# ---- the head: the strip's end folded back over it, down to a point
		var q0 := Vector3(0, 30.6, 34.2)
		var beak := Vector3(0, 19.5, 49.5)
		var jaw := Vector3(2.0, 24.6, 34.4) * m
		_facet(b, i, 2.0, at, [q0, beak, jaw], [strip.call(q0), strip.call(beak), strip.call(jaw)], side + up * 0.4, [1.0, 1.0, 0.85])
		_facet(b, i, 2.0, at, [q0, jaw, Vector3(0, 24.6, 33.6)], [strip.call(q0), strip.call(jaw), strip.call(jaw)], Vector3(0, 0, -1) + side * 0.2, [1.0, 0.9, 0.8], 1)
		# ---- the tail: the same strip, drawn out to a point
		var t0 := Vector3(0, -7, -10)
		var tip := Vector3(0, 30, -43)
		var tc := Vector3(3.4, -0.4, -8.6) * m
		var tu := Vector3(2.6, 5.4, -5.6) * m
		var tail := func(p: Vector3) -> Vector2: return Vector2(p.y * 0.74 - p.z * 0.67 + 190.0, (p.z * 0.74 + p.y * 0.67) * sd)
		_facet(b, i, 3.0, at, [t0, tc, tip], [tail.call(t0), tail.call(tc), tail.call(tip)], side + Vector3(0, -0.6, -0.8), [0.45, 0.5, 1.0])
		_facet(b, i, 3.0, at, [tc, tu, tip], [tail.call(tc), tail.call(tu), tail.call(tip)], side + Vector3(0, 0.3, 0.4), [0.5, 0.5, 1.0])


static func _quad(b, i: int, part: float, at: Callable, p: Array, flat: Callable, out: Vector3, ao: Array) -> void:
	_facet(b, i, part, at, [p[0], p[1], p[2]], [flat.call(p[0]), flat.call(p[1]), flat.call(p[2])], out, [ao[0], ao[1], ao[2]], 2)
	_facet(b, i, part, at, [p[0], p[2], p[3]], [flat.call(p[0]), flat.call(p[2]), flat.call(p[3])], out, [ao[0], ao[2], ao[3]], 4)


# A wing: two layers of paper, closed along the front edge and open behind, with a fold down its middle and one across it.
static func _wing(b, i: int, at: Callable, sd: float) -> void:
	var up := deg_to_rad(float(CRANES[i][6]))
	var bend := 24.0                     # where the fold across it is
	# (out along the wing, forward, above it) -> the crane's own axes
	var w := func(s: float, z: float, lift: float) -> Vector3:
		lift -= maxf(s - bend, 0.0) * 0.27
		return Vector3((4.0 + s * cos(up) - lift * sin(up)) * sd, 1.0 + s * sin(up) + lift * cos(up), z)
	var a := Vector3(1.0 * sd, -1.2, 13.2)
	var m := Vector3(6.4 * sd, 1.8, 0.0)
	var d := Vector3(1.0 * sd, -1.2, -13.2)
	var fa := Vector2(0, 14.5)
	var fm := Vector2(1, 0)
	var fd := Vector2(0, -14.5)
	for low in 2:
		var g := -float(low)             # (the under layer hangs open behind)
		var out := (w.call(10.0, 0.0, 12.0) as Vector3) - (w.call(10.0, 0.0, 0.0) as Vector3)
		if low:
			out = -out
		var a1: Vector3 = w.call(bend, 7.6, 0.0 + g * 0.15)
		var m1: Vector3 = w.call(bend, -0.6, 1.5 + g * 2.7)
		var d1: Vector3 = w.call(bend - 0.8 * low, -9.4 - g * 0.6, 0.0 + g * 3.0)
		var tip: Vector3 = w.call(56.0 - 2.4 * low, -4.0, g * 1.0)
		var m0 := m + Vector3(0, g * 1.4, 0)
		var d0 := d + Vector3(0, g * 2.2, 0)
		var t := Vector2(200.0 * low, 90.0 * (1.0 if sd > 0.0 else 0.0))
		var f1 := [Vector2(bend, 7.6) + t, Vector2(bend, -0.6) + t, Vector2(bend, -9.4) + t, Vector2(56, -4) + t]
		var shut := 0.5 if low else 0.62
		_facet(b, i, 0.0, at, [a, m0, a1], [fa + t, fm + t, f1[0]], out, [shut, shut, 1.0], 0)
		_facet(b, i, 0.0, at, [m0, m1, a1], [fm + t, f1[1], f1[0]], out, [shut, 1.0, 1.0], 0)
		_facet(b, i, 0.0, at, [m0, d1, m1], [fm + t, f1[2], f1[1]], out, [shut, 1.0, 1.0], 0)
		_facet(b, i, 0.0, at, [m0, d0, d1], [fm + t, fd + t, f1[2]], out, [shut, shut, 1.0], 0)
		_facet(b, i, 0.0, at, [a1, m1, tip], [f1[0], f1[1], f1[3]], out, [1, 1, 1], 0)
		_facet(b, i, 0.0, at, [m1, d1, tip], [f1[1], f1[2], f1[3]], out, [1, 1, 1], 0)


# ---------------- shaders ----------------

const RING := """
uniform vec3 rim; uniform vec3 core;
void fragment() {
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float drift = 0.93 + 0.07 * sin(UV.x * TAU * 3.0 - TIME * TAU * 288.0 / 3600.0);
	ALBEDO = lin(mix(rim, core, smoothstep(0.15, 0.75, face))) * 1.1 * drift;
}
"""

# How they move: all carried round together, each bobbing in its turn and tipping its wings. (Every period divides an hour,
# when TIME starts over.)
const FLY := """
mat3 pose(float a, float yaw, float pitch, float roll) {
	vec3 o = vec3(cos(a), 0.0, sin(a));
	vec3 f = vec3(-o.z, 0.0, o.x) * cos(yaw) + o * sin(yaw);
	vec3 s = cross(vec3(0.0, 1.0, 0.0), f);
	f = f * cos(pitch) + vec3(0.0, sin(pitch), 0.0);
	vec3 u = cross(f, s);
	return mat3(s * cos(roll) - u * sin(roll), u * cos(roll) + s * sin(roll), f);
}
varying flat int who;
varying float open;
varying vec3 own;            // where on the crane, in its own millimeters
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	open = COLOR.a;
	int i = int(vc.r * 255.0 + 0.5);
	who = i;
	vec4 A = CRANE_A[i];
	vec4 B = CRANE_B[i];
	mat3 rest = pose(A.x, B.x, B.y, B.z);
	vec3 p = transpose(rest) * (rp - vec3(cos(A.x) * A.y, A.z, sin(A.x) * A.y));
	vec3 n = transpose(rest) * NORMAL;
	own = p / A.w * 1000.0;
	float hour = TIME * TAU / 3600.0;
	float ph = A.x * 2.0;                                  // (a wave that goes twice round the ring)
	float mine = float(i) * 2.39996;
	if (pt < 0.5) {
		float sd = p.x > 0.0 ? 1.0 : -1.0;
		float g = sd * (0.13 * sin(hour * 620.0 - ph - 0.7) + 0.05 * sin(hour * 1010.0 + mine));
		vec2 hinge = vec2(sd * 0.004, 0.001) * A.w;
		mat2 m = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g)));
		p.xy = hinge + m * (p.xy - hinge);
		n.xy = m * n.xy;
	}
	float a = A.x + hour * 72.0;
	mat3 now = pose(a, B.x + 0.05 * sin(hour * 390.0 + mine), B.y + 0.07 * sin(hour * 620.0 - ph + 1.2), B.z + 0.06 * sin(hour * 450.0 + mine));
	float up = A.z + 0.0042 * sin(hour * 620.0 - ph);
	VERTEX = vec3(cos(a) * A.y, up, sin(a) * A.y) + now * p;
	NORMAL = normalize(now * n);
}
"""

# The prints, in mm on the paper: x one ink's cover, y the other's. e: how big a pixel is there.
const PATTERNS := """
float stroke(float d, float w, float e) { return smoothstep(w + e * 0.6, w - e * 0.6, d) * clamp(2.0 * w / e, 0.2, 1.0); }
float fill(float d, float e) { return smoothstep(e * 0.6, -e * 0.6, d); }
// a five-petaled blossom: x its petals, y its heart and stamens
vec2 blossom(vec2 p, float size, float turn, float e) {
	float r = length(p);
	float th = atan(p.y, p.x) + turn;
	float k = abs(fract(th * 5.0 / TAU) - 0.5) * 2.0;
	float edge = size * (0.5 + 0.5 * sqrt(max(1.0 - k * k, 0.0)));
	float petals = fill(r - edge, e) * (1.0 - stroke((1.0 - k) * r * 0.6, 0.12 * size * 0.35, e) * 0.8);
	float rays = stroke(abs(k) * r * 0.62, 0.05 * size, e) * step(r, size * 0.62);
	float dots = stroke(length(vec2(abs(k) * r * 0.62, r - size * 0.62)), 0.09 * size, e);
	return vec2(petals, max(max(rays, dots), fill(r - size * 0.17, e)));
}
vec2 waves(vec2 p, float e) {
	const float r = 4.6;
	float h = r * 0.5;
	float row = floor(p.y / h);
	for (int k = -2; k <= 1; k++) {
		float j = row + float(k);
		float ox = mod(j, 2.0) * r;
		float x = mod(p.x - ox + r, 2.0 * r) - r;
		float d = length(vec2(x, p.y - j * h));
		if (d < r) {
			return vec2(max(stroke(abs(d - r + 0.35), 0.34, e), max(stroke(abs(d - r * 0.62), 0.24, e), stroke(d, r * 0.3, e))), 0.0);
		}
	}
	return vec2(0.0);
}
vec2 plum(vec2 p, float e, float size) {
	vec2 o = vec2(0.0);
	vec2 c = floor(p / size);
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) {
		vec2 q = c + vec2(float(x), float(y));
		ivec3 s = ivec3(int(q.x), int(q.y), 7);
		vec2 mid = (q + 0.5 + (vec2(rnd(s), rnd(s + ivec3(31, 5, 2))) - 0.5) * 0.5) * size;
		float big = size * mix(0.24, 0.46, rnd(s + ivec3(3, 77, 1)));
		o = max(o, blossom(p - mid, big, rnd(s + ivec3(9, 9, 40)) * 6.0, e));
	}
	return o;
}
// rounded clouds with a flat foot, in rows
vec2 clouds(vec2 p, float e) {
	float row = floor(p.y / 7.0);
	vec2 q = vec2(mod(p.x + mod(row, 2.0) * 8.5, 17.0) - 8.5, p.y - row * 7.0 - 1.6);
	float d = min(min(length(q - vec2(-3.4, 0.6)) - 1.7, length(q - vec2(-0.4, 1.6)) - 2.5), length(q - vec2(3.0, 0.7)) - 1.9);
	d = max(min(d, max(abs(q.x + 0.2) - 5.4, abs(q.y + 0.4) - 0.8)), -q.y - 1.2);
	float in_ = fill(d, e);
	return vec2(in_, max(stroke(abs(d + 0.1), 0.3, e), in_ * stroke(abs(d + 1.25), 0.2, e)));
}
vec2 checks(vec2 p, float e) {
	vec2 q = p / 4.2;
	vec2 f = (abs(fract(q) - 0.5) - 0.5) * 4.2;
	float edge = max(f.x, f.y);
	float on = mod(floor(q.x) + floor(q.y), 2.0);
	return vec2(mix(0.5, on, smoothstep(0.0, e * 0.6, -edge + e * 0.1)), on * stroke(length((fract(q) - 0.5) * 4.2), 0.55, e));
}
vec2 hemp(vec2 p, float e) {
	const float s = 8.4;
	vec2 g = vec2(p.x / s - p.y / (s * 1.73205), p.y * 1.1547 / s);
	vec2 f = fract(g);
	vec3 b = f.x + f.y < 1.0 ? vec3(1.0 - f.x - f.y, f) : vec3(f.x + f.y - 1.0, 1.0 - f.x, 1.0 - f.y);
	float lo = min(b.x, min(b.y, b.z));
	float d = lo * s * 0.866;
	float hi = max(b.x, max(b.y, b.z));
	float mid = b.x + b.y + b.z - lo - hi;
	return vec2(max(stroke(d, 0.26, e), stroke((mid - lo) * s * 0.5, 0.22, e)), 0.0);
}
vec2 rings(vec2 p, float e) {
	const float r = 3.9;
	vec2 a = mod(p + r, 2.0 * r) - r;
	vec2 b = mod(p, 2.0 * r) - r;
	float d = min(abs(length(a) - r), abs(length(b) - r));
	for (int k = 0; k < 4; k++) {
		vec2 o = vec2(k < 2 ? (k == 0 ? 2.0 : -2.0) : 0.0, k < 2 ? 0.0 : (k == 2 ? 2.0 : -2.0)) * r;
		d = min(d, min(abs(length(a - o) - r), abs(length(b - o) - r)));
	}
	return vec2(stroke(d, 0.36, e), stroke(min(length(a), length(b)), 0.6, e));
}
vec2 petals(vec2 p, float e) {
	vec2 o = vec2(0.0);
	vec2 c = floor(p / 5.2);
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) {
		vec2 q = c + vec2(float(x), float(y));
		ivec3 s = ivec3(int(q.x), int(q.y), 19);
		vec2 z = p - (q + 0.5 + (vec2(rnd(s), rnd(s + ivec3(31, 5, 2))) - 0.5) * 0.7) * 5.2;
		float a = rnd(s + ivec3(8, 1, 60)) * TAU;
		z = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * z;
		float len = mix(1.3, 2.5, rnd(s + ivec3(2, 90, 3)));
		float t = clamp(z.x / len * 0.5 + 0.5, 0.0, 1.0);
		float d = abs(z.y) - len * 0.62 * sqrt(max(t * (1.0 - t), 0.0)) * (0.7 + 0.8 * t) ;
		d = max(d, 0.45 * len * 0.5 - length(z - vec2(len * 1.12, 0.0)));      // (the notch at its end)
		float in_ = fill(max(d, abs(z.x) - len), e);
		if (rnd(s + ivec3(55, 4, 4)) > 0.42) { o.x = max(o.x, in_); } else { o.y = max(o.y, in_); }
	}
	return o;
}
vec2 scales(vec2 p, float e) {
	const float h = 4.8;
	float row = floor(p.y / h);
	float y = p.y - row * h;
	float x = abs(mod(p.x + mod(row, 2.0) * 2.9, 5.8) - 2.9);
	return vec2(fill((x - 2.9 * (1.0 - y / h)) * 0.85, e), 0.0);
}
vec2 dapple(vec2 p, float e) {
	float row = floor(p.y / 2.7);
	vec2 q = vec2(mod(p.x + mod(row, 2.0) * 1.9, 3.8) - 1.9, p.y - (row + 0.5) * 2.7);
	float d = pow(pow(abs(q.x), 2.6) + pow(abs(q.y) * 1.15, 2.6), 1.0 / 2.6);
	float big = 0.75 + 0.3 * n3(vec3(p * 0.09, 3.0));
	return vec2(stroke(abs(d - big), 0.3, e), 0.0);
}
vec2 stream(vec2 p, float e) {
	float y = p.y + 2.6 * sin(p.x * 0.21) + 0.9 * sin(p.x * 0.47 + p.y * 0.2);
	float d = abs(fract(y / 2.7) - 0.5) * 2.7;
	float some = smoothstep(0.32, 0.42, n3(vec3(p.x * 0.05, floor(y / 2.7) * 1.7, 2.0)));
	vec2 c = floor(p / 11.0);
	ivec3 s = ivec3(int(c.x), int(c.y), 4);
	float r = length(p - (c + 0.5 + (vec2(rnd(s), rnd(s + ivec3(3, 5, 2))) - 0.5) * 0.6) * 11.0);
	return vec2(stroke(d, 0.42, e) * some, stroke(r, 0.95, e));
}
vec2 shells(vec2 p, float e) {
	vec3 h = hexes(p / 8.6);
	float d = h.z * 8.6;
	return vec2(max(stroke(d, 0.42, e), stroke(abs(d - 1.35), 0.17, e)), blossom(p - h.xy * 8.6, 2.1, 0.3, e).x);
}
"""

const PAPER := """
uniform vec3 red; uniform vec3 wine; uniform vec3 white; uniform vec3 cream; uniform vec3 gold; uniform vec3 blue; uniform vec3 navy; uniform vec3 sky;
uniform vec3 rose; uniform vec3 warm;
void fragment() {
	vec2 p = UV + float(who) * vec2(17.3, 5.1);
	float a = 0.6 + float(who) * 0.37;                     // (each sheet was folded at an angle of its own)
	p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
	float e = max(max(length(dFdx(UV)), length(dFdy(UV))), 0.02);
	vec3 c = white;                                        // the plain back of the paper
	float foil = 0.0;
	bool print = FRONT_FACING;
	if (print) {
		vec2 k; vec3 one; vec3 two;
		if (who == 0) { c = red; one = cream; two = gold; k = plum(p, e, 12.5); }
		else if (who == 1) { c = white; one = sky; two = blue; k = clouds(p, e); }
		else if (who == 2) { c = blue; one = white; two = white; k = waves(p, e); }
		else if (who == 3) { c = gold; one = cream; two = wine; k = checks(p, e); foil = 1.0 - k.x * 0.85; }
		else if (who == 4) { c = red; one = mix(gold, cream, 0.4); two = gold; k = hemp(p, e); }
		else if (who == 5) { c = navy; one = sky; two = gold; k = rings(p, e); }
		else if (who == 6) { c = white; one = red; two = rose; k = petals(p, e); }
		else if (who == 7) { c = gold; one = cream; two = cream; k = scales(p, e); foil = 1.0 - k.x; }
		else if (who == 8) { c = mix(red, wine, 0.35); one = white; two = white; k = dapple(p, e); }
		else if (who == 9) { c = white; one = blue; two = gold; k = stream(p, e); }
		else { c = blue; one = mix(gold, cream, 0.25); two = white; k = shells(p, e); }
		c = mix(c, one, k.x * 0.94);
		c = mix(c, two, k.y * 0.94);
	}
	// the paper: long soft fibers every way, a few that show, a little unevenness in the color
	float near_ = clamp(1.5 - e * 2.2, 0.0, 1.0);
	float f1 = n3(vec3(UV.x * 3.4 + UV.y * 1.1, UV.y * 0.42 - UV.x * 0.13, float(who)));
	float f2 = n3(vec3(UV.x * 0.4 + UV.y * 0.3, UV.y * 3.1 - UV.x * 1.6, float(who) + 7.0));
	float fine = n3(vec3(UV * 5.5, 3.0));
	float fiber = mix(0.5, (f1 + f2 + fine) / 3.0, near_);
	c *= 0.9 + 0.2 * fiber;
	float hair = smoothstep(0.035, 0.0, abs(f1 - 0.5)) * smoothstep(0.62, 0.75, n3(vec3(UV * 0.35, 9.0)));
	c = mix(c, white, hair * 0.3 * near_);
	c *= 0.94 + 0.1 * n3(vec3(UV * 0.12, float(who) + 20.0));

	// the folds: the color is broken along each one and the white core shows; the paper dips toward it
	int none = int(vc.g * 255.0 + 0.5);
	vec3 far_ = vec3(UV2, vc.b * 100.0);
	if ((none & 1) != 0) { far_.x = 99.0; }
	if ((none & 2) != 0) { far_.y = 99.0; }
	if ((none & 4) != 0) { far_.z = 99.0; }
	float d = min(far_.x, min(far_.y, far_.z));
	float worn = 0.55 + 0.45 * smoothstep(0.3, 0.65, n3(vec3(own * 0.45)));
	float line = stroke(d, 0.3 + 0.12 * fine, e * 0.9);
	c *= mix(0.84, 1.0, smoothstep(0.2, 2.6, d));
	c = mix(c, print ? mix(white, c, 0.25) : c * 0.86, line * worn * 0.72);
	foil *= 1.0 - line * worn;

	vec3 flat_ = normalize(NORMAL);
	NORMAL = relief(VERTEX, flat_, (n3(vec3(UV * 0.16, float(who))) * 0.0005 + fiber * 0.00007) * near_);
	float shut = mix(1.0, open, 0.75);
	if (foil > 0.0) {
		vec3 g = gilt(mirror(INV_VIEW_MATRIX, VIEW, NORMAL)) * vec3(1.0, 0.97, 0.88);
		c = mix(c, g * (0.88 + 0.2 * fiber), foil * 0.72);
	}
	c *= shut;
	// light from the ring underneath, and light coming through the paper
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float glow = smoothstep(0.35, -0.8, up.y) * exp(-max(own.y + 10.0, 0.0) * 0.035);
	ALBEDO = lin(c) * (print ? 0.9 : 0.8);
	EMISSION = lin(c) * (0.11 + 0.8 * glow * lin(warm)) + lin(warm) * glow * 0.05;
	BACKLIGHT = lin(c) * 0.3 * shut;
	ROUGHNESS = mix(0.78, 0.42, foil);
	SPECULAR = mix(0.25, 0.5, foil);
}
"""
