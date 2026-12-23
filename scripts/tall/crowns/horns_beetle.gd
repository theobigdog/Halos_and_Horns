# Stag beetle: the great jaws of a stag beetle for horns, curving out and in again. Flattened, with a blunt back and a keen
# inner edge: one big tooth on it, a row of small ones, a forked tip. Red-black shell polished like lacquer, green and violet
# where it turns away; each jaw sits in two overlapping plates with pale gold hairs in the joints. They open and close slowly.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_beetle"
const CROWN_LABEL := "Stag beetle"

const DIR := Vector3(0.6, 0.8, 0.06)
const SINK := 0.012
# the jaw's middle line, from inside the head to the tip (his left; x is mirrored for his right)
const PATH := [Vector3(-0.012, -0.016, 0.0), Vector3(0.016, 0.014, -0.002), Vector3(0.06, 0.05, -0.008), Vector3(0.095, 0.108, -0.01), Vector3(0.099, 0.176, 0.0), Vector3(0.071, 0.236, 0.016), Vector3(0.026, 0.268, 0.032)]
# how far it reaches to the back edge, to the inner edge, and how thick it is, along its length (0 root .. 1 tip)
const BACK := [[0.0, 0.021], [0.07, 0.0225], [0.13, 0.0195], [0.22, 0.0245], [0.3, 0.0262], [0.42, 0.0238], [0.6, 0.0205], [0.76, 0.0145], [0.88, 0.0105], [0.95, 0.0062], [1.0, 0.0008]]
const EDGE := [[0.0, 0.02], [0.07, 0.0215], [0.13, 0.0185], [0.24, 0.0245], [0.38, 0.028], [0.52, 0.0285], [0.66, 0.019], [0.8, 0.0135], [0.88, 0.0105], [0.95, 0.0062], [1.0, 0.0008]]
const THICK := [[0.0, 0.02], [0.07, 0.0215], [0.13, 0.0172], [0.24, 0.0185], [0.45, 0.0158], [0.65, 0.0118], [0.85, 0.0078], [0.95, 0.005], [1.0, 0.0007]]
# the points round its section, from the back edge over the front face to the inner edge (three of them make a furrow)
const ROUND := [0.0, 0.42, 0.78, 0.95, 1.1, 1.25, 1.6, 2.05, 2.5, 2.88]
# the small teeth: [where along, how long, half as wide at the foot]
const SMALL := [[0.262, 0.0065, 0.0105], [0.32, 0.0095, 0.012], [0.385, 0.0075, 0.0105], [0.645, 0.0085, 0.0115], [0.703, 0.0115, 0.0115], [0.757, 0.0105, 0.0105], [0.806, 0.0085, 0.0088], [0.85, 0.006, 0.0072]]
const ROWS := 48
const SHELL := 0.0
const PLATE := 1.0
const SKIN := 2.0
const HAIR := 3.0

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n: Node3D = C.pair("BeetleHorns", hull, DIR, SINK, _jaw, C.mat("beetle", SHADER, {"black": "#130405", "red": "#5e130c", "hot": "#a8321a", "green": "#2c9a63", "violet": "#7a3bb8",
			"skin": "#8a4a2c", "hair": "#e9c878", "sky": "#cfd8ea"}))
	for mi: MeshInstance3D in n.get_children():
		mi.extra_cull_margin = 0.03
	return n


static func _jaw(side: float) -> ArrayMesh:
	if _cache.has(side):
		return _cache[side]
	var b = C.bag()
	var m := func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z)
	var left := 1.0 if side > 0.0 else 0.0
	var path: Array = K.spline(PATH, 120)
	var fr: Array = K.frames(path, Vector3(0, 0, 1))
	var acc := [0.0]
	for i in range(1, path.size()):
		acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	# the jaw at t of its length: [its middle, the way to its back, to the front, along]
	var at := func(t: float) -> Array:
		var i := 0
		while i < path.size() - 2 and float(acc[i + 1]) < t * float(acc[-1]):
			i += 1
		var f := clampf((t * float(acc[-1]) - float(acc[i])) / (float(acc[i + 1]) - float(acc[i])), 0.0, 1.0)
		return [(path[i] as Vector3).lerp(path[i + 1], f), (fr[i][0] as Vector3).lerp(fr[i + 1][0], f).normalized(),
				(fr[i][1] as Vector3).lerp(fr[i + 1][1], f).normalized(), (fr[i][2] as Vector3).lerp(fr[i + 1][2], f).normalized()]
	# a point of its skin at t, angle a round it (0 its back, PI its inner edge)
	var on := func(t: float, a: float, grow: float) -> Vector3:
		var o: Array = at.call(t)
		var c := cos(a)
		var s := sin(a)
		var wide := K.curve(BACK if c > 0.0 else EDGE, t) * grow
		var fold := absf(wrapf(a, -PI, PI))
		var shape := smoothstep(0.1, 0.24, t)
		# (round at the root, blade-like further on; a furrow runs up each face)
		var flat := pow(absf(s), lerpf(1.0, 0.85 if c > 0.0 else 1.4, shape)) * (1.0 - 0.17 * shape * smoothstep(0.93, 0.8, t) * exp(-pow((fold - 1.1) / 0.13, 2.0)))
		return (o[0] as Vector3) + (o[1] as Vector3) * c * wide + (o[2] as Vector3) * signf(s) * flat * K.curve(THICK, t) * grow
	var turns := []
	for a: float in ROUND:
		turns.append(a)
	turns.append(PI)
	for i in ROUND.size() - 1:
		turns.append(TAU - float(ROUND[ROUND.size() - 1 - i]))
	# the jaw itself
	var rings := []
	var ts := []
	for i in ROWS + 1:
		var t := float(i) / ROWS
		t = lerpf(t, 1.0 - pow(1.0 - t, 1.6), 0.45)       # (closer together toward the tip)
		var ring := []
		for a: float in turns:
			ring.append(m.call(on.call(t, a, 1.0)))
		rings.append(ring)
		ts.append(t)
	b.group()
	b.paint(Color(1, left, 0), SHELL)
	var from: int = b.v.size()
	b.tube(rings, true, [], true)
	var n := turns.size()
	for i in range(from, b.v.size()):
		var k := i - from
		if k < rings.size() * n:
			b.uv2[i] = Vector2(ts[k / n], cos(float(turns[k % n])))
		elif k < rings.size() * (n + 1):
			b.uv2[i] = Vector2(ts[k - rings.size() * n], 1.0)
		else:
			b.uv2[i] = Vector2(0.0 if k == rings.size() * (n + 1) else 1.0, 0.0)
	# its teeth: the big one, curving up, and the small ones
	var o: Array = at.call(0.53)
	var foot: Vector3 = on.call(0.53, PI, 1.0)
	_tooth(b, m, [foot + Vector3(0.021, -0.003, 0), foot + Vector3(0.004, 0.001, 0.0), foot + Vector3(-0.013, 0.007, 0.001), foot + Vector3(-0.03, 0.019, 0.004), foot + Vector3(-0.041, 0.037, 0.008)], 0.0215, 0.0098, 13, 10, 0.53, left, 0.42)
	for q: Array in SMALL:
		o = at.call(q[0])
		foot = on.call(q[0], PI, 1.0)
		var d := (-(o[1] as Vector3) + (o[3] as Vector3) * 0.35).normalized()
		var th := minf(K.curve(THICK, q[0]) * 0.5, 0.006)
		_tooth(b, m, [foot - d * 0.0065, foot, foot + d * float(q[1]) * 0.55 + (o[3] as Vector3) * 0.0006, foot + d * float(q[1]) + (o[3] as Vector3) * 0.0028], q[2], th, 6, 7, q[0], left, 0.42)
	# the fork: a second point, going on where the jaw turns in
	o = at.call(0.865)
	var p: Vector3 = o[0]
	var tan_: Vector3 = o[3]
	var back: Vector3 = o[1]
	_tooth(b, m, [p - tan_ * 0.03 - back * 0.001, p - tan_ * 0.008 + back * 0.002, p + tan_ * 0.014 + back * 0.0105, p + tan_ * 0.033 + back * 0.0245], 0.0128, 0.0082, 11, 9, 0.87, left, 0.0)
	# the joint: folded skin round the jaw's foot, in two overlapping plates that lie on the head
	rings = []
	ts = []
	for q: Array in [[0.03, 1.5], [0.055, 1.42], [0.075, 1.22], [0.094, 1.28], [0.113, 1.12], [0.128, 0.9]]:
		var ring := []
		for j in 14:
			ring.append(m.call(on.call(q[0], TAU * j / 14.0, q[1])))
		rings.append(ring)
		ts.append(Vector2(q[0], (float(q[0]) - 0.03) / 0.098))
	b.group()
	b.paint(Color(0, left, 0), SKIN)
	from = b.v.size()
	b.tube(rings, false, ts, true)
	for i in range(from, b.v.size()):
		b.col[i] = Color(smoothstep(0.05, 0.115, b.uv2[i].x), left, 0)
	_plate(b, m, [[-0.018, 0.0415], [-0.006, 0.0445], [0.0025, 0.0445], [0.0088, 0.0412], [0.0118, 0.0365], [0.0108, 0.0335], [0.001, 0.032]], 0.0, left)
	_plate(b, m, [[0.0, 0.0335], [0.0098, 0.036], [0.0162, 0.0352], [0.0205, 0.0318], [0.0218, 0.0285], [0.0188, 0.026], [0.007, 0.0245]], 1.0, left)
	# the hairs: a fringe in each joint
	var ax := Vector3(0.6, 0.8, 0.0)
	var ay := Vector3(-0.8, 0.6, 0.0)
	for i in 88:
		var h := K.hash1(i * 5.9 + left * 31.0)
		var a := TAU * (i / 4 + 0.3 * (i % 4) / 4.0 + 0.3 * K.hash1(i * 3.7 + left)) / 11.0
		if i < 44:
			var r := ay * cos(a) + Vector3(0, 0, 1) * sin(a)
			_hair(b, m, ax * 0.0095 + r * 0.0355, (r * 0.42 + ax * 0.9 + Vector3(h - 0.5, 0, h - 0.5) * 0.35).normalized(), lerpf(0.006, 0.0105, h), 0.0, left)
		else:
			var f: Vector3 = on.call(0.1, a, 1.15)
			var g: Array = at.call(0.1)
			_hair(b, m, f, ((f - (g[0] as Vector3)).normalized() * 0.36 + (g[3] as Vector3) * 0.9 + Vector3(h - 0.5, 0, 0.5 - h) * 0.4).normalized(), lerpf(0.0075, 0.014, h), 0.8, left)
	_cache[side] = b.commit_rigid()
	return _cache[side]


# A tooth along `pts` (the first one inside the jaw): w half as wide at its foot, th half as thick, `spread` how much
# wider still where it leaves the edge. UV2: x where along the jaw, y from -1 at its foot to -2 at its point.
static func _tooth(b, m: Callable, pts: Array, w: float, th: float, n: int, sides: int, t: float, left: float, spread: float) -> void:
	var from: int = b.v.size()
	var q := th / w
	C.stem(b, pts.map(m), n, sides, func(u: float) -> float: return w * (0.72 * pow(maxf(1.0 - u, 0.0), 0.85) + spread * exp(-u * 6.0)) * smoothstep(1.02, 0.9, u) + 0.0005, Color(1, left, 0), SHELL,
			func(u: float, a: float) -> float: return 1.0 / sqrt(pow(cos(a), 2.0) + pow(sin(a) / lerpf(q, 0.85, u * u), 2.0)))
	for i in range(from, b.v.size()):
		b.uv2[i] = Vector2(t, -1.0 - b.uv2[i].x)


# A plate of shell round the joint: `rows` [how high along the joint's axis, how wide], its rim in blunt corners.
static func _plate(b, m: Callable, rows: Array, which: float, left: float) -> void:
	var ax := Vector3(0.6, 0.8, 0.0)
	var ay := Vector3(-0.8, 0.6, 0.0)
	var rings := []
	var u2 := []
	for i in rows.size():
		var ring := []
		for j in 24:
			var a := TAU * j / 24.0
			var out := 1.0 - i / 6.0
			var r := float(rows[i][1]) * (1.0 + out * (0.034 * cos(a * 4.0 + which * 2.2) + 0.02 * cos(a * 3.0 + 1.0 + which)))
			ring.append(m.call(ax * (float(rows[i][0]) + 0.0012 * out * cos(a * 4.0 + which * 2.2)) + (ay * cos(a) + Vector3(0, 0, 1) * sin(a)) * r))
		rings.append(ring)
		u2.append(Vector2(which, i / 6.0))
	b.group()
	b.paint(Color(0, left, which), PLATE)
	b.tube(rings, false, u2, true)


static func _hair(b, m: Callable, p: Vector3, d: Vector3, len: float, w: float, left: float) -> void:
	var s := d.cross(Vector3(0, 0, 1) if absf(d.z) < 0.8 else Vector3(1, 0, 0)).normalized()
	var u := d.cross(s)
	b.group()
	b.paint(Color(w, left, K.hash1(p.x * 977.0 + p.z * 613.0)), HAIR)
	var v := []
	for j in 3:
		v.append(b.add(m.call(p + (s * cos(TAU * j / 3.0) + u * sin(TAU * j / 3.0)) * 0.0009), Vector2.ZERO, Vector2.ZERO))
	var tip: int = b.add(m.call(p + d * len + Vector3(0, -0.12, 0) * len), Vector2(0, 1), Vector2(0, 1))
	for j in 3:
		b.tri(v[j], v[(j + 1) % 3], tip, (b.v[v[j]] as Vector3) + b.v[v[(j + 1) % 3]] - (m.call(p) as Vector3) * 2.0)


const SHADER := """
uniform vec3 black; uniform vec3 red; uniform vec3 hot; uniform vec3 green; uniform vec3 violet; uniform vec3 skin; uniform vec3 hair; uniform vec3 sky;
varying mat3 to_view;
// a normal leaning back from a slope (slopes are worked out from the pattern itself: from the screen's pixels they break up)
vec3 lean(vec3 n, vec3 g) { return normalize(n - g + n * dot(g, n)); }
float dents(vec3 p) { return n3(vec3(p.x + p.y * 0.6, p.y - p.z * 0.5, p.z + p.x * 0.4) * 34.0) * 0.0013; }
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	// both jaws turn in their joints together, once in twelve seconds; the skin of the joint gives
	float sd = vc.g > 0.5 ? 1.0 : -1.0;
	float a = 0.05 * sin(TIME * TAU / 12.0) * vc.r * sd;
	vec2 pin = vec2(0.012 * sd, 0.012);
	mat2 m = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a)));
	VERTEX.xy = pin + m * (VERTEX.xy - pin);
	NORMAL.xy = m * NORMAL.xy;
	to_view = mat3(MODELVIEW_MATRIX) * mat3(vec3(cos(a), -sin(a), 0.0), vec3(sin(a), cos(a), 0.0), vec3(0.0, 0.0, 1.0));
	to_view /= length(to_view[0]);
}
void fragment() {
	vec3 q = rp + vec3(0.0, 0.0, vc.g * 0.71);
	float n = n3(q * 55.0) * 0.6 + n3(q * 150.0) * 0.4;
	float px = length(fwidth(rp));
	float near = clamp(1.8 - px * 800.0, 0.0, 1.0);
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c;
	if (pt < 1.5) {
		float shell = step(pt, 0.5);
		float t = UV2.x;
		float e = UV2.y;
		// the shell: black over the middle of its faces, red where it thins to an edge, black again at every point
		float thin = shell > 0.5 ? smoothstep(0.1, 1.0, -e) : smoothstep(0.55, 0.0, e) * 0.6;
		// (a tooth leaves the jaw in the color it has there)
		thin *= mix(1.0, mix(0.4, 1.0, smoothstep(-1.18, -1.5, e)), step(e, -1.001));
		float point = shell > 0.5 ? max(smoothstep(-1.35, -1.95, e), smoothstep(0.9, 0.99, t) * step(-1.01, e)) : 0.0;
		float back = shell * smoothstep(0.6, 1.0, e);
		c = mix(black, red, clamp(0.16 + 0.75 * thin + 0.5 * back + (n - 0.5) * 0.7, 0.0, 1.0));
		c = mix(c, hot, 0.5 * smoothstep(0.7, 1.0, thin) * smoothstep(0.3, 0.7, n) * (1.0 - point));
		c = mix(c, black * 0.8, 0.8 * point);
		// fine pits on the broad faces, each in its own cell, none on the worn edges
		vec2 g = rp.xy * 205.0 + (rp.z > 0.0 ? 0.0 : 37.0);
		ivec3 id = ivec3(ivec2(floor(g)), 7);
		vec2 off = (vec2(rnd(id), rnd(id + ivec3(0, 0, 1))) - 0.5) * 0.6;
		float size = mix(0.11, 0.26, rnd(id + ivec3(0, 0, 2)));
		vec2 to_pit = fract(g) - 0.5 - off;
		float deep = length(to_pit) / size;
		float bare = step(0.35, rnd(id + ivec3(0, 0, 3))) * near * smoothstep(0.98, 0.55, abs(e) * shell) * (1.0 - point) * smoothstep(0.95, 0.7, t * shell);
		float pit = smoothstep(1.0, 0.25, deep) * bare;
		// long faint growth lines, and slow dents
		float lines = n3(vec3(UV.x * 34.0, t * 9.0 + pt * 5.0, vc.g * 9.0));
		float d0 = dents(q);
		vec3 slope = vec3(dents(q + vec3(0.002, 0.0, 0.0)) - d0, dents(q + vec3(0.0, 0.002, 0.0)) - d0, dents(q + vec3(0.0, 0.0, 0.002)) - d0) / 0.002;
		slope.xy += to_pit / max(length(to_pit), 0.001) * smoothstep(1.15, 0.7, deep) * smoothstep(0.1, 0.6, deep) * 0.5 * bare;
		NORMAL = lean(NORMAL, to_view * slope * mix(0.45, 1.0, shell));
		// (a dent must not lean out of sight: it would catch the sky in dots along the outline)
		NORMAL = normalize(NORMAL + VIEW * max(0.1 - dot(NORMAL, VIEW), 0.0));
		face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		c *= 1.0 - 0.5 * pit;
		c *= 0.86 + 0.28 * lines;
		// lacquer: the sky in it, a hard horizon, a long soft light
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		float edge = pow(1.0 - face, 2.0);
		c += (sky * 0.13 + red * 0.3) * smoothstep(0.1, 0.8, rr.y) * mix(0.55, 1.0, shell);
		c = mix(c, vec3(1.0, 0.96, 0.92), 0.5 * smoothstep(0.86, 0.96, rr.y) * mix(0.6, 1.0, shell));
		c += sky * 0.12 * smoothstep(0.16, 0.0, abs(rr.y + 0.12));
		// green, then violet, as it turns away
		float turn = 1.0 - face + 0.3 * (n3(q * 22.0) - 0.5) + 0.1 * rr.x;
		vec3 sheen = mix(green, violet, smoothstep(0.36, 0.66, turn));
		c = mix(c, sheen * (0.3 + 0.62 * smoothstep(-0.3, 0.8, rr.y)), smoothstep(0.1, 0.4, turn) * mix(0.6, 0.3, smoothstep(0.55, 0.9, turn)));
		// scuffs along the inner edge and the plates' rims
		float scuff = smoothstep(0.62, 0.8, n3(vec3(q.x * 420.0, q.y * 90.0, q.z * 420.0))) * thin * near;
		c = mix(c, hot * 1.15 + 0.06, 0.22 * scuff);
		// (a plate's own edge is worn to a thin bright line)
		c = mix(c, hot * 0.9 + 0.1, 0.6 * (1.0 - shell) * smoothstep(0.1, 0.0, abs(e - 0.62)));
		c *= shell > 0.5 ? smoothstep(-0.01, 0.12, t) * 0.5 + 0.5 : mix(1.0, 0.45, smoothstep(0.7, 1.0, e));
		ROUGHNESS = 0.24 + 0.2 * scuff + 0.3 * pit;
		SPECULAR = 0.5;
	} else if (pt < 2.5) {
		float fold = UV2.y;
		float cr = n3(vec3(cos(UV.x * TAU) * 6.0, sin(UV.x * TAU) * 6.0, fold * 3.0));
		c = skin * (0.5 + 0.7 * cr) * (0.45 + 0.55 * smoothstep(0.0, 0.5, fold));
		ROUGHNESS = 0.5;
	} else {
		c = hair * mix(0.5, 1.08, UV.y) * (0.75 + 0.4 * vc.b);
		ROUGHNESS = 0.5;
	}
	ALBEDO = lin(c);
	EMISSION = lin(c) * 0.06;
}
"""
