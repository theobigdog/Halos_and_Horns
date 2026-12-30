# Great ibex: a huge old pair, up from the brow and back over the shoulders in one long arc. Fifteen great knobs cross the broad
# front of each, no two the same, sweeping down round the sides and fading at the back; between them the horn is dark, fibrous
# and split, on the knobs it is rubbed to dusty gold, and the ends are worn smooth. Each has a knob broken off at one corner,
# raw horn showing, and moss grows in three of the hollows. (The goat horns are half this size, smooth and black.)
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_ibex"
const CROWN_LABEL := "Great ibex"

# the middle of the horn (his left; x is mirrored for his right)
const PATH := [Vector3(-0.003, -0.016, -0.002), Vector3(0.006, 0.030, 0.007), Vector3(0.018, 0.088, 0.013), Vector3(0.033, 0.148, 0.006), Vector3(0.051, 0.203, -0.022), Vector3(0.071, 0.243, -0.066),
		Vector3(0.092, 0.260, -0.119), Vector3(0.112, 0.249, -0.171), Vector3(0.127, 0.215, -0.213), Vector3(0.134, 0.168, -0.236)]
const FAT := [[0.0, 0.0345], [0.10, 0.0322], [0.25, 0.0288], [0.42, 0.0246], [0.58, 0.0201], [0.73, 0.0152], [0.86, 0.0099], [0.95, 0.0056], [0.985, 0.0034], [1.0, 0.0010]]
const KNOBS := 15
const SIDES := 22
# where moss sits: along, round (a quarter turn is the front), how long and how wide, how high
const MOSS := {1.0: [[0.187, 1.00, 0.0125, 0.027, 0.0052], [0.452, 2.05, 0.0105, 0.017, 0.0042]], -1.0: [[0.310, 1.95, 0.0125, 0.026, 0.0054]]}
const CHIP := {1.0: [5, 1.05], -1.0: [7, 1.15]}      # the knob that is broken, and on which corner

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	return C.pair("IbexHorns", hull, Vector3(0.44, 0.88, 0.17), 0.020, _horn, C.mat("ibex", SHADER, {"dark": "#22160e", "brown": "#50341f", "tan": "#755431",
			"gold": "#b5873f", "pale": "#ead193", "moss_dark": "#1c2c0e", "moss": "#456322", "moss_light": "#8a9e45"}))


# ---------------- the horn's own space ----------------

static func _line(side: float) -> Dictionary:
	var path: Array = K.spline(PATH.map(func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z)), 150)
	var acc := [0.0]
	for i in range(1, path.size()):
		acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	return {"path": path, "fr": K.frames(path, Vector3(0, 0, 1)), "acc": acc, "side": side}


# [middle, outward (away from the other horn), front, along] at t.
static func _on(l: Dictionary, t: float) -> Array:
	var acc: Array = l["acc"]
	var want := clampf(t, 0.0, 1.0) * float(acc[-1])
	var i := 0
	while i < acc.size() - 2 and float(acc[i + 1]) < want:
		i += 1
	var f := clampf((want - float(acc[i])) / maxf(float(acc[i + 1]) - float(acc[i]), 1e-6), 0.0, 1.0)
	var fr: Array = l["fr"]
	return [(l["path"][i] as Vector3).lerp(l["path"][i + 1], f), (fr[i][0] as Vector3).lerp(fr[i + 1][0], f).normalized() * float(l["side"]),
			(fr[i][1] as Vector3).lerp(fr[i + 1][1], f).normalized(), (fr[i][2] as Vector3).lerp(fr[i + 1][2], f).normalized()]


# Where knob k crosses the front, and how high it stands. They crowd together and shrink toward the end.
static func _knob(k: int, side: float) -> Vector2:
	var u := float(k) / (KNOBS - 1)
	var t := 0.062 + 0.735 * pow(u, 0.94) + 0.016 * (K.hash1(k * 3.7 + side) - 0.5)
	return Vector2(t, lerpf(0.0098, 0.0030, pow(u, 1.2)) * lerpf(0.66, 1.26, K.hash1(k * 5.3 + side * 2.0)))


# How much of a knob's height it has `a` round the horn: whole across the front, highest at its two corners, gone at the back.
static func _across(a: float, k: int, side: float) -> float:
	var s := sin(a)
	var m := smoothstep(-0.72, 0.38, s)
	var corner := exp(-pow((absf(angle_difference(a, PI / 2)) - 0.80) / 0.52, 2.0))
	m *= 0.80 + 0.30 * corner * lerpf(0.6, 1.3, K.hash1(k * 2.1 + (3.0 if cos(a) > 0.0 else 7.0) + side)) + 0.10 * sin(a * 5.0 + k * 1.9) + 0.07 * sin(a * 3.0 - k * 2.7 + side)
	return m * (1.0 - 0.80 * _broken(a, k, side))


# 1 where knob k is broken away.
static func _broken(a: float, k: int, side: float) -> float:
	return smoothstep(0.66, 0.40, absf(angle_difference(a, float(CHIP[side][1])))) if k == int(CHIP[side][0]) else 0.0


# A point on the horn's plain body: broad and flattish in front, narrower behind.
static func _body(m: Array, t: float, a: float, lift: float) -> Vector3:
	var c := cos(a)
	var s := sin(a)
	var r := K.curve(FAT, t)
	var flat := smoothstep(0.98, 0.6, t)
	var x := c * (0.93 + 0.12 * s * flat) * (1.0 + 0.10 * flat * pow(absf(s * c) * 2.0, 2.0) * float(s > 0.0))
	var y := s * (1.02 if s > 0.0 else 1.12)
	x *= r + lift
	y *= r + lift
	return (m[0] as Vector3) + (m[1] as Vector3) * x + (m[2] as Vector3) * y


# Rows of points that go round (the last one the first again) joined into a skin; the color carries which way the length runs.
# A point is [where, UV2, UV.y if it isn't the row's own share].
static func _skin(b, rows: Array, alongs: Array, part: float, side: float) -> void:
	var n: int = rows[0].size()
	var base: int = b.v.size()
	b.group()
	for i in rows.size():
		var w: Vector3 = (alongs[i] as Vector3) * 0.5 + Vector3.ONE * 0.5
		b.paint(Color(w.x, w.y, w.z, 1.0 if side > 0.0 else 0.0), part)
		for j in n:
			b.add(rows[i][j][0], Vector2(float(j) / (n - 1), rows[i][j][2] if rows[i][j].size() > 2 else float(i) / (rows.size() - 1)), rows[i][j][1])
	for i in rows.size() - 1:
		for j in n - 1:
			var p := base + i * n + j
			b.idx.append_array([p, p + 1, p + n, p + 1, p + n + 1, p + n] if side > 0.0 else [p, p + n, p + 1, p + 1, p + n, p + n + 1])


# ---------------- the meshes ----------------

static func _horn(side: float) -> ArrayMesh:
	if _cache.has(side):
		return _cache[side]
	var b = C.bag()
	var l := _line(side)
	var stations := _stations(side)
	var rows := []
	var alongs := []
	for st: Array in stations:
		var row := []
		for j in SIDES + 1:
			var a := TAU * (j % SIDES) / SIDES
			var t := maxf(float(st[0]) - _slip(st, a, side), 0.0)
			var up := float(st[1]) * _across(a, st[2], side)
			row.append([_body(_on(l, t), t, a, _knob(st[2], side).y * up), Vector2(t, up), _broken(a, st[2], side) * smoothstep(0.1, 0.8, float(st[1]))])
		rows.append(row)
		alongs.append(_on(l, float(st[0]))[3])
	_skin(b, rows, alongs, 0.0, side)
	for q in MOSS[side].size():
		_moss(b, l, MOSS[side][q], q, stations)
	_cache[side] = b.commit_rigid()
	return _cache[side]


# The horn's rows: [along at the front, how much of its knob's height, which knob].
static func _stations(side: float) -> Array:
	var stations := [[0.0, 0.0, 0], [0.03, 0.0, 0]]
	for k in KNOBS:
		var here := _knob(k, side)
		var before := (here.x - _knob(k - 1, side).x) if k > 0 else 0.052
		var after := (_knob(k + 1, side).x - here.x) if k < KNOBS - 1 else 0.05
		# (a slow rise from below, a rounded crest, a steep fall into the next hollow)
		for q: Array in [[-0.50 * before, 0.04], [-0.27 * before, 0.62], [-0.07 * before, 1.0], [0.13 * after, 0.93], [0.27 * after, 0.30]]:
			stations.append([here.x + float(q[0]), q[1], k])
	for t: float in [0.835, 0.865, 0.895, 0.92, 0.945, 0.965, 0.98, 0.991, 1.0]:
		stations.append([t, 0.0, KNOBS - 1])
	return stations


# How far a row runs down toward the head `a` round from the front: the knobs sweep down round the sides, none quite straight.
static func _slip(st: Array, a: float, side: float) -> float:
	var k: int = st[2]
	return (0.0099 * pow(maxf(1.0 - sin(a), 0.0), 1.3) + 0.0035 * sin(a * 2.0 + k * 2.4 + side) + 0.0022 * sin(a * 3.0 + k)) * smoothstep(0.0, 0.05, float(st[0])) * smoothstep(0.93, 0.82, float(st[0]))


# How far the knobs stand off the plain body at (t, a).
static func _high(stations: Array, t: float, a: float, side: float) -> float:
	for i in range(1, stations.size()):
		var t1 := float(stations[i][0]) - _slip(stations[i], a, side)
		if t1 >= t:
			var t0 := float(stations[i - 1][0]) - _slip(stations[i - 1], a, side)
			var h0 := float(stations[i - 1][1]) * _across(a, stations[i - 1][2], side) * _knob(stations[i - 1][2], side).y
			var h1 := float(stations[i][1]) * _across(a, stations[i][2], side) * _knob(stations[i][2], side).y
			return lerpf(h0, h1, clampf((t - t0) / maxf(t1 - t0, 1e-5), 0.0, 1.0))
	return 0.0


# A cushion of moss bedded in a hollow: lumpy, its edge sunk in the horn, short tufts standing out of it.
static func _moss(b, l: Dictionary, q: Array, seed: int, stations: Array) -> void:
	var side: float = l["side"]
	var long := float(l["acc"][-1])
	var spot := func(x: float, y: float, h: float) -> Vector3:
		var t := float(q[0]) + x * float(q[2]) / long
		var a := float(q[1]) + y * float(q[3]) / K.curve(FAT, t)
		return _body(_on(l, t), t, a, h + _high(stations, t, a, side) * 0.94)
	var lump := func(x: float, y: float) -> float:
		var d := x * x + y * y
		var n := K.noise2(x * 2.6 + seed * 5.0 + side + 9.0, y * 4.6 + 4.0)
		return float(q[4]) * (sqrt(maxf(1.0 - d, 0.0)) * (0.55 + 0.75 * n)) - 0.0012 * smoothstep(0.75, 1.0, d)
	var rows := []
	var first := _on(l, float(q[0]))
	for i in 6:
		var row := []
		for j in 21:
			var a := TAU * (j % 20) / 20.0
			var r := float(i) / 5.0
			var out := r * (1.0 + 0.17 * sin(a * 3.0 + seed * 2.0 + side) + 0.10 * sin(a * 5.0 + seed) + 0.09 * sin(a * 8.0 + seed * 3.0))
			row.append([spot.call(cos(a) * out, sin(a) * out, lump.call(cos(a) * r, sin(a) * r) + 0.0008), Vector2(0.0, 1.0 - r)])
		rows.append(row)
	var alongs := []
	for i in 6:
		alongs.append(first[3])
	_skin(b, rows, alongs, 1.0, side)
	for i in 44:
		var a := i * 2.39996
		var r := sqrt((i + 0.5) / 44.0) * 0.98
		var x := cos(a) * r
		var y := sin(a) * r
		var p: Vector3 = spot.call(x, y, lump.call(x, y) - 0.0004)
		var n: Vector3 = ((spot.call(x, y, 0.01) as Vector3) - (spot.call(x, y, 0.0) as Vector3)).normalized()
		var t: Vector3 = first[3]
		for w in 2:
			var d := (n + t * (K.hash1(i * 3.0 + w + seed) - 0.5) * 1.5 + n.cross(t) * (K.hash1(i * 5.0 + w * 2.0 + seed) - 0.5) * 1.5).normalized()
			var across := d.cross(t if w == 0 else n.cross(t)).normalized() * 0.00115
			var tall := lerpf(0.0024, 0.0050, K.hash1(i * 1.7 + w * 4.0 + seed))
			b.group()
			b.paint(Color(K.hash1(i * 2.1 + w), 0, 0), 2.0)
			var v := [b.add(p, Vector2(0.5, 0)), b.add(p + d * tall * 0.5 + across, Vector2(1, 0.5)), b.add(p + d * tall, Vector2(0.5, 1)), b.add(p + d * tall * 0.5 - across, Vector2(0, 0.5))]
			b.idx.append_array([v[0], v[1], v[2], v[0], v[2], v[3]])


# ---------------- the shader ----------------

const SHADER := """
uniform vec3 dark; uniform vec3 brown; uniform vec3 tan; uniform vec3 gold; uniform vec3 pale; uniform vec3 moss_dark; uniform vec3 moss; uniform vec3 moss_light;
varying mat3 to_view;
varying float hand;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	hand = COLOR.a * 2.0 - 1.0;
	to_view = mat3(MODELVIEW_MATRIX);
}
// the horn's own relief (m): long fibers, fine growth lines across them, and splits that open along the grain
float grain(float t, float a, float up, float calm) {
	vec2 cs = vec2(cos(a), sin(a)) + hand * 5.0;
	float worn = smoothstep(0.98, 0.78, t);
	float f = n3(vec3(cs * 11.0, t * 13.0)) * 0.0010 + n3(vec3(cs * 26.0, t * 30.0)) * 0.0006 * calm;
	float ln = n3(vec3(cs * 2.0, t * 105.0 + n3(vec3(cs * 3.0, t * 12.0)) * 5.0));
	f += ln * 0.0007 * calm * (1.0 - 0.6 * up);
	float sp = n3(vec3(cs * 7.0, t * 6.5 + 40.0));
	f -= pow(max(1.0 - abs(sp * 2.0 - 1.0), 0.0), 9.0) * 0.0013 * smoothstep(0.45, 0.62, n3(vec3(cs * 2.2, t * 8.0 + 9.0))) * calm;
	// knobs are lumpy, not turned on a lathe
	f += up * (n3(vec3(cs * 4.5, t * 60.0)) * 0.0018 + n3(vec3(cs * 9.0, t * 75.0)) * 0.0010 * calm);
	return f * (0.05 + 0.95 * worn);
}
void fragment() {
	vec3 c;
	float px = length(fwidth(rp));
	float calm = clamp(1.7 - px * 600.0, 0.0, 1.0);
	if (pt < 0.5) {
		float t = UV2.x;
		float up = clamp(UV2.y, 0.0, 1.3);
		float a = UV.x * TAU;
		vec2 cs = vec2(cos(a), sin(a)) + hand * 5.0;
		vec3 along = normalize(to_view * (vc * 2.0 - 1.0));
		vec3 round_ = normalize(cross(along, NORMAL)) * -hand;
		float h0 = grain(t, a, up, calm);
		float dt = 0.0012;
		float da = 0.02;
		float rad = 0.036 * (1.0 - 0.8 * t) + 0.003;
		NORMAL = normalize(NORMAL - along * (grain(t + dt, a, up, calm) - h0) / (dt * 0.47) - round_ * (grain(t, a + da, up, calm) - h0) / (da * rad));
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		vec3 up_view = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		float worn = smoothstep(0.80, 0.97, t);
		float fib = n3(vec3(cs * 11.0, t * 13.0)) * 0.55 + n3(vec3(cs * 26.0, t * 30.0)) * 0.45;
		float cloud = n3(vec3(cs * 1.8, t * 11.0));
		float front = smoothstep(-0.6, 0.5, sin(a));
		// dark in the hollows, brown up the sides of the knobs, dusty gold where they are rubbed
		c = mix(dark, brown, 0.22 + 0.62 * fib + 0.25 * (cloud - 0.5));
		c = mix(c, tan, smoothstep(0.30, 0.85, up + (fib - 0.5) * 0.7) * 0.70);
		c = mix(c, tan * 0.86, (1.0 - front) * 0.35 * smoothstep(0.35, 0.7, fib));
		float rub = smoothstep(0.62, 1.10, up + (fib - 0.5) * 0.75 + (cloud - 0.5) * 0.65);
		// (some knobs are rubbed bright, others hardly touched)
		rub *= mix(0.35, 1.0, smoothstep(0.30, 0.62, n3(vec3(hand * 3.0 + 4.5, t * 17.0, 2.5))));
		vec3 g = mix(gold * 0.72, gold, smoothstep(-0.3, 0.5, rr.y));
		g = mix(g, pale, smoothstep(0.35, 0.9, rr.y) * 0.36);
		c = mix(c, g, rub * 0.86);
		// deep under each knob
		c *= 1.0 - 0.60 * smoothstep(0.42, 0.0, up) * front * (1.0 - worn) * smoothstep(0.86, 0.78, t);
		float sp = n3(vec3(cs * 7.0, t * 6.5 + 40.0));
		c = mix(c, dark * 0.6, pow(max(1.0 - abs(sp * 2.0 - 1.0), 0.0), 9.0) * smoothstep(0.45, 0.62, n3(vec3(cs * 2.2, t * 8.0 + 9.0))) * 0.8 * (1.0 - worn));
		// raw where a knob broke: pale, splintery, dull
		float raw = smoothstep(0.35, 0.95, UV.y + (fib - 0.5) * 0.9 + (n3(rp * 130.0) - 0.5) * 0.9);
		c = mix(c, mix(brown, mix(tan, pale, 0.35), 0.2 + 0.8 * fib) * (0.7 + 0.5 * n3(vec3(cs * 17.0, t * 22.0))), raw * 0.62);
		// dust lying on what looks at the sky
		float lie = smoothstep(0.45, 0.95, dot(NORMAL, up_view)) * smoothstep(0.35, 0.7, n3(rp * 60.0));
		c = mix(c, gold * 0.95, lie * 0.28 * (1.0 - worn));
		// the end: worn smooth as a handle, near black, then warm amber right at the point
		vec3 tip = mix(dark * 1.25, tan, smoothstep(0.93, 1.0, t) * 0.7);
		tip = mix(tip, brown, 0.35 * n3(vec3(cs * 6.0, t * 9.0)));
		c = mix(c, tip, worn * 0.85);
		c = mix(c, pale, worn * 0.16 * smoothstep(0.55, 0.95, rr.y));
		float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		c += gold * 0.10 * pow(1.0 - face, 3.0);
		// (the root goes dark where it leaves the head)
		c *= 0.62 + 0.38 * smoothstep(0.03, 0.10, t);
		ROUGHNESS = mix(mix(0.68, 0.48, rub * (1.0 - raw)), 0.38, worn);
		SPECULAR = 0.45;
		EMISSION = lin(c) * 0.05;
	} else {
		float cush = n3(rp * 330.0);
		float fine = n3(rp * 620.0) * 0.6 + n3(rp * 1200.0) * 0.4;
		float h = pt > 1.5 ? 0.42 + 0.5 * UV.y + 0.35 * (vc.r - 0.5) : cush * 0.55 + fine * 0.45 - 0.25 * smoothstep(0.35, 0.0, UV2.y);
		c = mix(moss_dark, moss, smoothstep(0.18, 0.5, h));
		c = mix(c, moss_light, smoothstep(0.5, 0.88, h) * 0.8);
		c = mix(c, vec3(0.52, 0.46, 0.16), 0.35 * smoothstep(0.55, 0.8, n3(rp * 90.0 + 9.0)));
		if (pt < 1.5) { NORMAL = relief(VERTEX, NORMAL, (cush * 0.0013 + fine * 0.0008) * calm); }
		ROUGHNESS = 0.95;
		SPECULAR = 0.2;
		EMISSION = lin(c) * 0.08;
	}
	ALBEDO = lin(c);
}
"""
