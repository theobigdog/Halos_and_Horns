# Snapped and capped: a pair of heavy dark horns, ridge over ridge, worn pale on the crests. His right one is whole and wears
# two gold rings; the left one broke off halfway, and gold was poured over its splinters: it stands up in flame-like points
# along the line the horn used to take, and has run down into the cracks. A slow gleam goes over the gold.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_snapped"
const CROWN_LABEL := "Snapped and capped"

const DIR := Vector3(0.52, 0.85, 0.06)
const SINK := 0.014
# the horns' middle line (his left; mirrored for his right): both horns are built on it, the broken one stops at BREAK
const PATH := [Vector3(-0.012, -0.02, 0.0), Vector3(0.016, 0.01, 0.002), Vector3(0.056, 0.048, 0.0), Vector3(0.086, 0.104, -0.008), Vector3(0.091, 0.17, -0.014), Vector3(0.073, 0.234, -0.008), Vector3(0.036, 0.29, 0.008)]
const BREAK := 0.475
const RIDGES := 14
const RIDGE_FROM := 0.055
const RIDGE_TO := 0.86
const SIDES := 18
const LINE := 200
const HORN := 0.0
const GOLD := 1.0
const SPLINTER := 2.0
# the points of the poured gold: [angle, how high over the break, how far it curls round, how far in (+) or out]
const FLAMES := [[0.2, 0.066, 0.3, 0.3], [1.12, 0.033, -0.28, -0.24], [2.0, 0.052, 0.34, 0.12], [2.92, 0.03, -0.3, -0.26], [3.78, 0.059, 0.26, 0.32], [4.66, 0.036, 0.36, -0.2], [5.45, 0.046, -0.3, 0.05]]
# the cracks that run down from the break, and the gold in them: [angle, how far the gold ran, half-width, how thick]
const CRACKS := [[0.55, 0.07, 0.0042, 0.0034], [1.5, 0.034, 0.0034, 0.003], [2.35, 0.055, 0.0038, 0.0032], [3.3, 0.026, 0.003, 0.0028], [4.1, 0.082, 0.0044, 0.0036], [4.95, 0.042, 0.0036, 0.003], [5.75, 0.03, 0.0032, 0.0028]]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	return C.pair("SnappedHorns", hull, DIR, SINK, _horn, C.mat("snapped", SHADER, {"dark": "#191011", "mid": "#3f2a26", "worn": "#94765c", "raw": "#7a5a3c", "deep": "#7c4210", "break_at": BREAK,
			"cracks": PackedFloat32Array(CRACKS.map(func(c: Array) -> float: return c[0]))}))


# ---------------- the horn's own line ----------------

static func _r(t: float) -> float:
	return 0.0335 * pow(maxf(1.0 - t, 0.0), 0.62) * lerpf(1.0, 0.72, smoothstep(0.55, 1.0, t)) + 0.0009 + 0.0055 * exp(-pow(t / 0.045, 2.0))


# LINE + 1 points evenly along the horn, and the frames there.
static func _line() -> Array:
	if not _cache.has("line"):
		var raw: Array = K.spline(PATH, 160)
		var acc := [0.0]
		for i in range(1, raw.size()):
			acc.append(float(acc[i - 1]) + (raw[i] as Vector3).distance_to(raw[i - 1]))
		var path := []
		var k := 0
		for i in LINE + 1:
			var want := float(acc[-1]) * i / LINE
			while k < raw.size() - 2 and float(acc[k + 1]) < want:
				k += 1
			path.append((raw[k] as Vector3).lerp(raw[k + 1], clampf((want - float(acc[k])) / (float(acc[k + 1]) - float(acc[k])), 0.0, 1.0)))
		_cache["line"] = [path, K.frames(path, Vector3(0, 0, 1)), acc[-1]]
	return _cache["line"]


# At t of the length: [the middle, outward, to the front, along].
static func _at(t: float) -> Array:
	var l := _line()
	var f := clampf(t, 0.0, 1.0) * LINE
	var i := mini(int(f), LINE - 1)
	f -= i
	var a: Array = l[1][i]
	var b: Array = l[1][i + 1]
	return [(l[0][i] as Vector3).lerp(l[0][i + 1], f), (a[0] as Vector3).lerp(b[0], f), (a[1] as Vector3).lerp(b[1], f), (a[2] as Vector3).lerp(b[2], f)]


# How high the ridges stand at t, a round the horn: 0 in a furrow .. 1 on a crest; they lean, wander, and are nicked.
static func _ridge(t: float, a: float) -> float:
	var x := (t - RIDGE_FROM) / (RIDGE_TO - RIDGE_FROM) * RIDGES
	x += 0.5 * (K.noise2(cos(a) * 1.4 + 3.0 + x * 0.35, sin(a) * 1.4 + 9.0) - 0.5) + 0.16 * cos(a - 0.8)
	if x < 0.0 or x > RIDGES:
		return 0.0
	var f := x - floorf(x)
	var h := smoothstep(0.0, 0.32, f) * (1.0 - 0.95 * smoothstep(0.34, 1.0, f))
	return h * lerpf(0.55, 1.0, K.hash1(floorf(x) * 7.3)) * (1.0 - 0.45 * smoothstep(0.62, 0.8, K.noise2(a * 2.2 + floorf(x) * 5.1, floorf(x) * 3.7)))


# A point of the horn's skin, `out` off it (left side's measures).
static func _on(t: float, a: float, out: float) -> Vector3:
	var o := _at(t)
	var fade := smoothstep(1.0, 0.8, t)
	# (not round: a keel up the front that slips outward, a flatter back)
	var keel := 1.0 + 0.1 * pow(maxf(cos(a - 1.35 + t * 1.3), 0.0), 3.0) + 0.045 * cos(2.0 * a + 0.6)
	var r := _r(t) * (keel * (1.0 - 0.055 * fade) + (0.155 * lerpf(1.0, 0.62, t)) * _ridge(t, a) * fade) + out
	return (o[0] as Vector3) + ((o[1] as Vector3) * cos(a) + (o[2] as Vector3) * sin(a)) * r


# ---------------- the mesh ----------------

static func _horn(side: float) -> ArrayMesh:
	if _cache.has(side):
		return _cache[side]
	var b = C.bag()
	var whole := side < 0.0
	var ts := [0.0, 0.02, 0.04]
	for i in RIDGES:
		for f: float in [0.0, 0.15, 0.32, 0.52, 0.76]:
			ts.append(RIDGE_FROM + (RIDGE_TO - RIDGE_FROM) * (i + f) / RIDGES)
	ts.append_array([0.86, 0.9, 0.935, 0.965, 0.985, 1.0])
	if not whole:
		ts = ts.filter(func(t: float) -> bool: return t < BREAK)
		ts.append(BREAK + 0.004)
	var rings := []
	for t: float in ts:
		var ring := []
		for j in SIDES:
			ring.append(_on(t, TAU * j / SIDES, 0.0) * Vector3(side, 1, 1))
		rings.append(ring)
	b.group()
	b.paint(Color(1.0 if whole else 0.0, 0, 0), HORN)
	var from: int = b.v.size()
	b.tube(rings, true, ts.map(func(t: float) -> Vector2: return Vector2(t, 0)), true)
	for i in range(from, b.v.size()):
		b.uv2[i] = Vector2(b.uv2[i].x, _ridge(b.uv2[i].x, b.uv[i].x * TAU))
	if whole:
		_band(b, side, 0.585, 0.0066, 0.0033, 0.1, 0.0)
		_band(b, side, 0.665, 0.0036, 0.0036, -0.16, 1.0)
	else:
		_cap(b, side)
	_cache[side] = b.commit_rigid()
	return _cache[side]


# A gold ring worn on the whole horn at t: half as tall as `tall`, `fat` thick, resting a little aslant on the ridges.
static func _band(b, side: float, t: float, tall: float, fat: float, slant: float, which: float) -> void:
	var o := _at(t)
	var ax := ((o[3] as Vector3) + (o[2] as Vector3) * slant + (o[1] as Vector3) * slant * 0.6).normalized()
	var x := ((o[1] as Vector3) - ax * ax.dot(o[1])).normalized()
	var z := ax.cross(x)
	var r := 0.0
	for j in 24:
		for d: float in [-0.012, 0.0, 0.012]:
			r = maxf(r, _on(t + d, TAU * j / 24.0, 0.0).distance_to(_at(t + d)[0]))
	r += fat * 0.45
	var rows := []
	var u2 := []
	for i in 11:
		var a := TAU * i / 10.0
		var row := []
		var u := []
		for j in 41:
			var p := TAU * j / 40.0
			# (hammered: never quite round)
			var dent := 1.0 + 0.022 * (K.noise2(cos(p) * 3.0 + 5.0 + which * 9.0, sin(p) * 3.0 + 5.0) - 0.5)
			var c := cos(a)
			var s := sin(a)
			row.append(((o[0] as Vector3) + (x * cos(p) + z * sin(p)) * (r * dent + fat * signf(c) * pow(absf(c), 0.7)) + ax * tall * signf(s) * pow(absf(s), 0.7)) * Vector3(side, 1, 1))
			u.append(Vector2(which, 0.5 + 0.5 * s))
		rows.append(row)
		u2.append(u)
	b.group()
	b.paint(Color(1, 1.0 if which > 0.5 else 0.5, 0), GOLD)
	var mid: Vector3 = (o[0] as Vector3) * Vector3(side, 1, 1)
	# (the first row faces straight outward)
	_skin(b, rows, u2, func(p: Vector3) -> Vector3: return p - mid, 2)


# Rows of points as one skin wound the same way all over; `probe` rows from the first tell which way is out.
static func _skin(b, rows: Array, uv2s: Array, out: Callable, probe := 99) -> void:
	var n: int = rows[0].size()
	var base: int = b.v.size()
	var sum := 0.0
	for i in rows.size():
		for j in n:
			b.add(rows[i][j], Vector2(float(j) / (n - 1), float(i) / (rows.size() - 1)), uv2s[i][j])
			if i > 0 and j > 0 and i < probe:
				var p: Vector3 = rows[i][j]
				sum += (p - (rows[i - 1][j - 1] as Vector3)).cross((rows[i - 1][j] as Vector3) - (rows[i - 1][j - 1] as Vector3)).dot(out.call(p))
	for i in rows.size() - 1:
		for j in n - 1:
			var a := base + i * n + j
			b.idx.append_array([a, a + 1, a + n + 1, a, a + n + 1, a + n] if sum >= 0.0 else [a, a + n + 1, a + 1, a, a + n, a + n + 1])


# Where a crack runs: its angle at t (the shader draws the same line).
static func _crack(i: int, t: float) -> float:
	var d := BREAK - t
	return float(CRACKS[i][0]) + 0.16 * sin(d * 46.0 + i * 2.1) + 0.07 * sin(d * 103.0 + i * 4.0)


# The poured gold: one skin from its lower edge up the outside to the points, over them and down inside to a pool; its runs;
# and the splinters it didn't cover.
static func _cap(b, side: float) -> void:
	var m := Vector3(side, 1, 1)
	var len: float = _line()[2]
	var n := FLAMES.size()
	# the columns: closer together at each point
	var cols := []
	for k in n:
		var f: Array = FLAMES[k]
		var next: float = float(FLAMES[(k + 1) % n][0]) + (TAU if k == n - 1 else 0.0)
		var mid := lerpf(f[0], next, 0.5)
		for u: float in [0.0, 0.16, 0.42, 0.72]:
			cols.append([lerpf(f[0], mid, u), k, 1.0 - u])
		for u: float in [0.0, 0.28, 0.58, 0.84]:
			cols.append([lerpf(mid, next, u), (k + 1) % n, u])
	cols.append([float(FLAMES[0][0]) + TAU, 0, 1.0])
	var r0 := _r(BREAK) * 1.12
	var rows := []
	var u2 := []
	for i in 17:
		rows.append([])
		u2.append([])
	for q: Array in cols:
		var a: float = q[0]
		var f: Array = FLAMES[q[1]]
		var near: float = q[2]
		# how high the rim is here: hollow-sided points, low saddles between
		var low := 0.004 + 0.007 * K.noise2(cos(a) * 1.7 + 4.0, sin(a) * 1.7 + 4.0)
		var top := low + (float(f[1]) - low) * pow(near, 1.35)
		var hem := -0.024 - 0.012 * K.noise2(cos(a) * 2.6 + 2.0, sin(a) * 2.6 + 7.0)
		for c in CRACKS.size():
			hem -= 0.0085 * exp(-pow(angle_difference(a, _crack(c, BREAK - 0.07)) / 0.2, 2.0))
		var put := func(row: int, h: float, r: float, shade: float) -> void:
			var t := BREAK + h / len
			var up := clampf(h / maxf(float(f[1]), 0.001), 0.0, 1.0)
			var o := _at(t)
			var turn := a + (float(f[2]) * up * up + 0.1 * sin(up * 6.5) * signf(float(f[2]))) * smoothstep(0.0, 0.4, near)
			var lean := 1.0 - float(f[3]) * up * up
			rows[row].append(((o[0] as Vector3) + ((o[1] as Vector3) * cos(turn) + (o[2] as Vector3) * sin(turn)) * r * lean) * m)
			u2[row].append(Vector2(h, shade))
		# outside: the edge sunk into the horn, a fat lip, then up
		var lip := [[0.0, -0.0025, 0.2], [0.0002, 0.0022, 0.55], [0.0035, 0.0044, 0.85], [0.0095, 0.0036, 1.0]]
		for i in 4:
			var h := hem + float(lip[i][0])
			put.call(i, h, _on(BREAK + h / len, a, lip[i][1]).distance_to(_at(BREAK + h / len)[0]), lip[i][2])
		var h3 := hem + 0.0095
		var base_r := _on(BREAK + h3 / len, a, 0.0036).distance_to(_at(BREAK + h3 / len)[0])
		for i in 6:
			var s := (i + 1) / 6.0
			var h := lerpf(h3, top, 1.0 - pow(1.0 - s, 1.25))
			var lump := 0.0022 * (K.noise2(a * 2.3 + 1.0, h * 130.0 + 3.0) - 0.5)
			# (the points swell in their middle, like tongues, and thin out)
			put.call(4 + i, h, lerpf(base_r, r0, smoothstep(0.0, 0.5, s)) * (1.0 + 0.07 * sin(PI * clampf(h / 0.06, 0.0, 1.0))) + lump * (1.0 - s), 1.0)
		var wall := lerpf(0.0062, 0.0016, near * near)
		put.call(10, top + 0.0012 * (1.0 - near), r0 - wall * 0.5, 1.0)
		for i in 4:
			var s := (i + 1) / 4.0
			var h := lerpf(top, 0.0015, s)
			put.call(11 + i, h, r0 - wall - 0.008 * pow(s, 0.6) * near, lerpf(0.9, 0.45, s))
		put.call(15, -0.001, r0 * 0.45, 0.6)
		put.call(16, 0.0005, 0.0002, 0.7)
	b.group()
	b.paint(Color(0, 0, 0), GOLD)
	var c0: Vector3 = (_at(BREAK)[0] as Vector3) * m
	_skin(b, rows, u2, func(p: Vector3) -> Vector3: return p - c0, 9)
	# gold that ran on down the cracks, a bead at the end of each run
	for i in CRACKS.size():
		var q: Array = CRACKS[i]
		var start := -0.026
		_run(b, func(u: float) -> Array:
			var h: float = start - (float(q[1]) + 0.006) * u
			var t := BREAK + h / len
			var a := _crack(i, t)
			var o := _at(t)
			return [_on(t, a, -0.0007 - 0.004 * smoothstep(0.1, 0.0, u)) * m, ((o[1] as Vector3) * cos(a) + (o[2] as Vector3) * sin(a)) * m, -(o[3] as Vector3) * m, h], q[2], q[3], 0.5 + 0.5 * K.hash1(i * 3.3))
	# splinters of the old horn standing up between the points
	for i in 10:
		var k := i % n
		var f: Array = FLAMES[k]
		var next: float = float(FLAMES[(k + 1) % n][0]) + (TAU if k == n - 1 else 0.0)
		var a := lerpf(f[0], next, 0.5 + 0.22 * (K.hash1(i * 4.1) - 0.5)) if i < n else TAU * K.hash1(i * 7.7)
		var r := r0 * (0.68 if i < n else 0.3)
		var h := lerpf(0.014, 0.03, K.hash1(i * 2.7)) if i < n else lerpf(0.022, 0.038, K.hash1(i * 1.9))
		var o := _at(BREAK)
		var up := _at(BREAK + h / len)
		var way := (o[1] as Vector3) * cos(a) + (o[2] as Vector3) * sin(a)
		var foot := (o[0] as Vector3) + way * r - (o[3] as Vector3) * 0.006
		var tip := (up[0] as Vector3) + way * (r + lerpf(-0.003, 0.005, K.hash1(i * 5.3))) + (o[3] as Vector3).cross(way) * 0.006 * (K.hash1(i * 6.7) - 0.5)
		_splinter(b, foot * m, tip * m, way * m, lerpf(0.0042, 0.0066, K.hash1(i * 8.3)), i * 1.0)


# A splinter: a long flat-sided shard, its end torn off in a slant.
static func _splinter(b, foot: Vector3, tip: Vector3, way: Vector3, w: float, seed: float) -> void:
	var d := (tip - foot).normalized()
	var s := d.cross(way).normalized()
	var f := s.cross(d)
	var prev := []
	b.paint(Color(0, 0, K.hash1(seed * 3.9)), SPLINTER)
	for i in 4:
		var u: float = [0.0, 0.45, 0.8, 1.0][i]
		var ring := []
		for c: Vector2 in [Vector2(-1, -0.45), Vector2(-0.2, -0.75), Vector2(1, -0.3), Vector2(0.7, 0.5), Vector2(-0.6, 0.6)]:
			var k: float = [1.0, 0.86, 0.5, 0.05][i]
			var off := K.hash1(seed + i * 3.0 + c.x * 7.0) - 0.5
			ring.append(foot.lerp(tip, u) + (s * c.x + f * c.y) * w * k + d * off * 0.005 * float(i > 0) + s * w * 0.4 * u * (1.0 if K.hash1(seed * 9.1) > 0.5 else -1.0))
		if i > 0:
			for j in 5:
				b.group()
				var v := [b.add(prev[j], Vector2(0, u), Vector2(0, 0)), b.add(prev[(j + 1) % 5], Vector2(1, u), Vector2(0, 0)), b.add(ring[(j + 1) % 5], Vector2(1, u), Vector2(0, 1)), b.add(ring[j], Vector2(0, u), Vector2(0, 1))]
				var out: Vector3 = (prev[j] as Vector3) + prev[(j + 1) % 5] - foot.lerp(tip, [0.0, 0.0, 0.45, 0.8][i]) * 2.0
				b.tri(v[0], v[1], v[2], out)
				b.tri(v[0], v[2], v[3], out)
		prev = ring


# One run of gold lying on what is under it, rounded across, a bead where it stopped. at(u) -> [a point on the surface, the way
# out of it, the way down it, its height] for u 0 (where it starts) to 1 (its end); w its half-width, h how thick.
static func _run(b, at: Callable, w: float, h: float, bead: float) -> void:
	var rows := []
	var uv2s := []
	for q: Array in [[0.0, 1.1, 0.8], [0.12, 1.0, 1.0], [0.25, 0.8, 0.95], [0.38, 0.72, 0.9], [0.51, 0.66, 0.85], [0.64, 0.62, 0.85], [0.76, 0.72 + 0.14 * bead, 1.0 + 0.2 * bead], [0.87, 0.92 + 0.3 * bead, 1.1 + 0.5 * bead], [0.955, 0.75 + 0.18 * bead, 0.85 + 0.25 * bead], [1.0, 0.25, -0.1]]:
		var p: Array = at.call(q[0])
		var n: Vector3 = p[1]
		var side := n.cross(p[2]).normalized()
		var row := []
		var u2 := []
		for c: Array in [[-1.0, -0.35], [-0.72, 0.6], [0.0, 1.0], [0.72, 0.6], [1.0, -0.35]]:
			var out := h * float(c[1]) * (float(q[2]) if float(c[1]) > 0.0 else 1.0)
			row.append((p[0] as Vector3) + side * w * float(q[1]) * float(c[0]) + n * out)
			u2.append(Vector2(p[3], 0.45 + 0.55 * maxf(float(c[1]), 0.0)))
		rows.append(row)
		uv2s.append(u2)
	b.group()
	b.paint(Color(0, 0, 0), GOLD)
	var mid: Vector3 = at.call(0.5)[1]
	_skin(b, rows, uv2s, func(_p: Vector3) -> Vector3: return mid)


const SHADER := """
uniform vec3 dark; uniform vec3 mid; uniform vec3 worn; uniform vec3 raw; uniform vec3 deep; uniform float break_at; uniform float cracks[7];
varying mat3 to_view;
// Slopes are worked out from the pattern itself, not from the screen's pixels (that breaks up into little squares): which way
// a smooth number climbs across the surface, and a normal leaning back from a climb.
vec3 climb(float u, vec3 vtx, vec3 n) {
	vec3 dx = dFdx(vtx);
	vec3 dy = dFdy(vtx);
	vec3 r1 = cross(dy, n);
	vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	return abs(det) > 1e-14 ? (r1 * dFdx(u) + r2 * dFdy(u)) / det : vec3(0.0);
}
vec3 lean(vec3 n, vec3 g) { return normalize(n - g + n * dot(g, n)); }
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	to_view = mat3(MODELVIEW_MATRIX);
	to_view /= length(to_view[0]);
}
// how high the horn's long fibers stand (u once round it, t along it)
float strands(float u, float t, float seed, float fine) {
	vec2 cs = vec2(cos(u * TAU), sin(u * TAU));
	return n3(vec3(cs * 6.0, t * 11.0 + seed)) * 0.0011 + n3(vec3(cs * 15.0, t * 24.0)) * 0.00045 * fine;
}
// and the soft lumps of gold that set as it ran
float pooled(vec3 p) {
	p = vec3(p.x + p.y * 0.6, p.y - p.z * 0.5, p.z + p.x * 0.4);
	return n3(p * 42.0) * 0.0026 + n3(p * 105.0) * 0.0006;
}
void fragment() {
	float px = length(fwidth(rp));
	float near = clamp(1.5 - px * 800.0, 0.0, 1.0);
	vec3 c;
	if (pt < 0.5) {
		float t = UV2.x;
		float ridge = UV2.y;
		vec2 cs = vec2(cos(UV.x * TAU), sin(UV.x * TAU));
		// long fibers, dirt in the furrows, the crests rubbed pale and bare
		float fibre = n3(vec3(cs * 6.0, t * 11.0 + vc.r * 40.0)) * 0.55 + n3(vec3(cs * 17.0, t * 26.0)) * 0.45;
		float broad = n3(rp * 38.0 + vc.r * 11.0);
		float grit = n3(rp * 420.0);
		float hairline = n3(vec3(cs * 46.0, t * 26.0 + 7.0));
		c = mix(dark, mid, smoothstep(0.1, 0.8, 0.55 * fibre + 0.45 * broad));
		float crest = smoothstep(0.38, 0.95, ridge + 0.5 * (fibre - 0.5));
		c = mix(c, worn, crest * (0.3 + 0.4 * broad) * (0.75 + 0.5 * grit * near) * smoothstep(1.0, 0.7, t));
		c *= mix(0.3, 1.0, smoothstep(0.0, 0.36, ridge + 0.6 * smoothstep(0.84, 0.9, t) + 0.12 * fibre));
		c *= mix(1.0, 0.68 + 0.6 * hairline, near);
		c *= mix(0.5, 1.0, smoothstep(0.045, 0.14, t));
		// old checks in the horn, thin and broken off
		float line = abs(n3(vec3(cs * 4.2, t * 5.0 + 20.0 + vc.r * 8.0)) - 0.5);
		float check = smoothstep(0.03, 0.01, line) * smoothstep(0.38, 0.55, n3(vec3(cs * 3.0, t * 14.0))) * near;
		c *= 1.0 - 0.75 * check;
		// the broken one: cracks from the break down, wide at the top
		float open = 0.0;
		if (vc.r < 0.5) {
			float d = break_at - t;
			for (int i = 0; i < 7; i++) {
				float at = cracks[i] + 0.16 * sin(d * 46.0 + float(i) * 2.1) + 0.07 * sin(d * 103.0 + float(i) * 4.0);
				float off = abs(mod(UV.x * TAU - at + PI, TAU) - PI);
				float wide = 0.15 * smoothstep(0.36, 0.0, d + 0.05 * float(i % 3));
				open = max(open, smoothstep(wide, wide * 0.35, off) * step(0.012, wide));
			}
			c = mix(c, raw * 0.8, 0.35 * smoothstep(0.12, 0.0, d) * fibre);
			c = mix(c, dark * 0.25, open);
		}
		float eu = max(fwidth(UV.x), 0.004);
		float et = max(fwidth(t), 0.003);
		float s0 = strands(UV.x, t, vc.r * 40.0, near);
		vec3 up_u = climb(UV.x, VERTEX, NORMAL);
		vec3 up_t = climb(t, VERTEX, NORMAL);
		NORMAL = lean(NORMAL, up_u * (strands(UV.x + eu, t, vc.r * 40.0, near) - s0) / eu + up_t * (strands(UV.x, t + et, vc.r * 40.0, near) - s0) / et);
		float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		float polish = smoothstep(0.6, 0.95, t);
		c += vec3(0.13, 0.12, 0.13) * smoothstep(0.2, 0.85, rr.y) * (0.4 + 0.6 * crest + 0.5 * polish);
		c += vec3(0.1, 0.08, 0.08) * pow(1.0 - face, 3.0);
		ROUGHNESS = mix(0.52, 0.3, max(polish, crest * 0.6));
		SPECULAR = 0.45;
		ALBEDO = lin(c);
		EMISSION = lin(c) * 0.06;
	} else if (pt < 1.5) {
		// poured gold: soft lumps, a few casting pits, darker and redder where it lies in a fold
		float ring = vc.r;
		float lump = n3(rp * 62.0);
		float cut = 0.0;
		if (ring > 0.5) {
			float v = UV2.y;
			// the broad ring: a groove near each edge and a row of leaning strokes; the other is plain and hammered
			float wide = step(vc.g, 0.7);
			float x = UV.x * 34.0 + (v - 0.5) * 2.0;
			float w = fwidth(UV.x) * 34.0;
			float stroke = smoothstep(0.17 + w, 0.17 - w, abs(fract(x) - 0.5)) * smoothstep(0.3, 0.36, v) * smoothstep(0.7, 0.64, v);
			float groove = smoothstep(0.05, 0.02, abs(abs(v - 0.5) - 0.31));
			cut = wide * max(stroke, groove);
		}
		float tight = UV2.y;
		if (ring > 0.5) { tight = 1.0; }
		float e = max(px, 0.0015);
		float h0 = pooled(rp);
		NORMAL = lean(NORMAL, to_view * vec3(pooled(rp + vec3(e, 0.0, 0.0)) - h0, pooled(rp + vec3(0.0, e, 0.0)) - h0, pooled(rp + vec3(0.0, 0.0, e)) - h0) / e * mix(1.0, 0.55, ring));
		// (a lump must not lean out of sight: it would catch the sky in dots along the outline)
		NORMAL = normalize(NORMAL + VIEW * max(0.15 - dot(NORMAL, VIEW), 0.0));
		float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		vec3 g = gilt(rr);
		g = mix(g, deep, 0.6 * smoothstep(0.75, 0.15, tight + 0.25 * (lump - 0.5)));
		g *= (1.0 - 0.55 * cut) * (0.9 + 0.2 * lump);
		g += vec3(0.16, 0.1, 0.02) * pow(1.0 - face, 2.0);
		// a slow gleam climbing from the runs to the points, once in nine seconds; on the rings it goes round
		float when = fract(TIME / 9.0);
		float at = ring > 0.5 ? abs(fract(UV.x - when * 1.0 + vc.g * 0.3 + 0.5) - 0.5) * 0.16 : UV2.x + 0.012 * (lump - 0.5) - mix(-0.13, 0.12, when);
		float gleam = exp(-at * at / 0.00016);
		ALBEDO = lin(g);
		METALLIC = 0.35;
		ROUGHNESS = 0.32;
		EMISSION = lin(g) * 0.13 + lin(vec3(1.0, 0.8, 0.42)) * gleam * 0.55 * (0.4 + 0.6 * tight);
	} else {
		// raw horn inside: split fibers, pale at the torn ends
		float f = n3(vec3(UV.x * 7.0 + vc.b * 30.0, rp.y * 60.0, vc.b * 9.0));
		c = mix(dark, raw, 0.25 + 0.75 * f * (0.45 + 0.55 * UV2.y));
		c *= mix(0.4, 1.1, UV.y);
		ROUGHNESS = 0.6;
		ALBEDO = lin(c);
		EMISSION = lin(c) * 0.06;
	}
}
"""
