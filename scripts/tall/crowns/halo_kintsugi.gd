# Mended porcelain: a fat white porcelain ring that broke long ago and was put back together with gold. Raised gold runs
# along every crack, forks into thin ends and fills the missing chips whole; under the glaze goes a painted band of blue
# flowers, a little out of line from one shard to the next. A slow gleam travels along the gold.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_kintsugi"
const CROWN_LABEL := "Mended porcelain"

const R := 0.156               # the ring's radius
const T := 0.034               # the porcelain's thickness (radius of its section)
const SHARDS := 9
const KNOTS := 8               # where a crack turns, going once round the section
const PROUD := 0.0019          # how high the gold stands

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("KintsugiHalo", hull, 0.094, -0.22)
	C.put(h[1], "Porcelain", _mesh("porcelain"), C.mat("kintsugi", PORCELAIN, {"white": "#e6e7ea", "shade": "#b3c1d4", "craze": "#7d90a8", "ink": "#16307f",
			"blue": "#3560b8", "wash": "#9db8e4", "warm": "#ffc766"}))
	C.put(h[1], "Gold", _mesh("gold"), C.mat("kintsugi_gold", GOLD, {"lacquer": "#5e2413", "gleam": "#ffc648"}))
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		if what == "porcelain":
			for i in SHARDS:
				_shard(b, i)
		else:
			_gold(b)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# ---- the ring and its cracks ----

# A point on the ring: ph round it, a round its section (0 outside, a quarter turn the top), `out` above the glaze.
static func _at(ph: float, a: float, out: float, shift := Vector2.ZERO) -> Vector3:
	return C.radial(ph) * (R + shift.x + cos(a) * (T + out)) + Vector3(0, shift.y + sin(a) * (T + out), 0)


# No shard went back quite where it was.
static func _shift(i: int) -> Vector2:
	var k := posmod(i, SHARDS)
	return Vector2(K.hash1(k * 3.1 + 0.4) - 0.5, K.hash1(k * 5.7 + 1.2) - 0.5) * 0.0019


# Where crack i runs: straight from knot to knot, so that it turns in corners as a break does.
static func _crack(i: int, a: float) -> float:
	var k := posmod(i, SHARDS)
	var base := TAU * (i + 0.42 * (K.hash1(k * 2.3 + 0.7) - 0.5)) / SHARDS
	var x := fposmod(a / TAU, 1.0) * KNOTS
	var j := int(x)
	var f := x - j
	var n0 := _knot(k, j)
	var n1 := _knot(k, (j + 1) % KNOTS)
	return base + lerpf(n0, n1, f) + 0.012 * sin(f * PI) * (K.hash1(k * 9.0 + j * 1.3) - 0.5) * 2.0


static func _knot(k: int, j: int) -> float:
	var side := 1.0 if (j + k) % 2 == 0 else -1.0
	return side * lerpf(0.01, 0.085, K.hash1(k * 11.0 + j * 2.7 + 0.3)) + 0.06 * sin(TAU * j / KNOTS + k * 1.9)


# One shard, from crack to crack. UV round the ring and the section; UV2.x how far (mm) the nearest crack is; its color: how
# far its painting slipped.
static func _shard(b, i: int) -> void:
	var cols := 8
	var turns := 24
	var sh := _shift(i)
	var rows := []
	var uvs := []
	var uv2s := []
	for r in turns + 1:
		var a := TAU * r / turns
		var p0 := _crack(i, a)
		var p1 := _crack(i + 1, a)
		var row := []
		var uvr := []
		var u2r := []
		for c in cols + 1:
			var f := float(c) / cols
			# (columns closer to the cracks at both ends, so the light by the gold has corners to sit on)
			f = lerpf(f, f * f * (3.0 - 2.0 * f), 0.45)
			var ph := lerpf(p0, p1, f)
			row.append(_at(ph, a, 0.0, sh))
			uvr.append(Vector2(ph / TAU, a / TAU))
			u2r.append(Vector2(minf(ph - p0, p1 - ph) * (R + T * cos(a)) * 1000.0, 0.0))
		rows.append(row)
		uvs.append(uvr)
		uv2s.append(u2r)
	b.group()
	b.paint(Color(K.hash1(i * 4.1 + 0.9), K.hash1(i * 6.3 + 0.2), K.hash1(i * 7.7 + 0.5)), 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - C.radial(atan2(p.z, p.x)) * R, false, uvs, uv2s)


# ---- the gold ----

# A run of gold along pts (Vector2: round the ring, round the section): w(t) half its width. UV.x across it, UV.y along (in
# cm); UV2.x where the gleam finds it, UV2.y how thin it has got.
static func _run(b, pts: Array, w: Callable, sh: Vector2, g0: float, g1: float, proud := PROUD) -> void:
	var rows := []
	var uvs := []
	var uv2s := []
	var n := pts.size()
	var along := 0.0
	for i in n:
		var p: Vector2 = pts[i]
		var m := Vector2(R + T * cos(p.y), T)      # (radians to meters here)
		var d := ((pts[mini(i + 1, n - 1)] as Vector2) - (pts[maxi(i - 1, 0)] as Vector2)) * m
		d = d.normalized()
		if i > 0:
			along += ((p - (pts[i - 1] as Vector2)) * m).length() * 100.0
		var t := float(i) / (n - 1)
		var ww: float = w.call(t)
		var hh := proud * clampf(ww / 0.003, 0.35, 1.2)
		var row := []
		var uvr := []
		var u2r := []
		for st: Array in [[-1.0, -0.4], [-0.62, 0.72], [0.0, 1.0], [0.62, 0.72], [1.0, -0.4]]:
			var o := Vector2(-d.y, d.x) * ww * float(st[0]) / m
			row.append(_at(p.x + o.x, p.y + o.y, hh * float(st[1]) if st[1] > 0.0 else -0.0011, sh))
			uvr.append(Vector2(float(st[0]) * 0.5 + 0.5, along))
			u2r.append(Vector2(lerpf(g0, g1, t), 0.0))
		rows.append(row)
		uvs.append(uvr)
		uv2s.append(u2r)
	b.group()
	b.paint(Color(1, 1, 1), 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - C.radial(atan2(p.z, p.x)) * R, false, uvs, uv2s)


# A chip that was never found, filled whole with gold: `corners` round `mid` (both as above, the corners in meters).
static func _chip(b, mid: Vector2, corners: Array, sh: Vector2, g: float) -> void:
	var m := Vector2(R + T * cos(mid.y), T)
	var edge := []
	var n := corners.size()
	for i in n:
		var c0: Vector2 = corners[i]
		var c1: Vector2 = corners[(i + 1) % n]
		for k in 3:
			var f := k / 3.0
			# (the edges waver)
			edge.append(c0.lerp(c1, f) * (1.0 - 0.12 * sin(f * PI) * lerpf(-0.6, 1.0, K.hash1(mid.x * 7.0 + i * 3.0 + k))))
	var rows := []
	var uvs := []
	var uv2s := []
	for st: Array in [[1.0, -1.0], [0.88, 0.75], [0.62, 1.0], [0.3, 0.92], [0.0, 0.88]]:
		var row := []
		var uvr := []
		var u2r := []
		for e: Vector2 in edge:
			var o := e * float(st[0]) / m
			row.append(_at(mid.x + o.x, mid.y + o.y, PROUD * 0.9 * float(st[1]), sh))
			uvr.append(Vector2(0.5 - 0.5 * float(st[0]), e.length() * float(st[0]) * 100.0))
			u2r.append(Vector2(g, 0.0))
		rows.append(row)
		uvs.append(uvr)
		uv2s.append(u2r)
	b.group()
	b.paint(Color(1, 1, 1), 1.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - C.radial(atan2(p.z, p.x)) * R, true, uvs, uv2s)


static func _gold(b) -> void:
	for i in SHARDS:
		var g := K.hash1(i * 3.3 + 0.1)
		# the crack itself, all the way round the section
		var pts := []
		var steps := KNOTS * 4
		for k in steps + 1:
			var a := TAU * k / steps
			pts.append(Vector2(_crack(i, a), a))
		_run(b, pts, func(t: float) -> float:
			var x := fposmod(t, 1.0) * KNOTS
			var corner := absf(x - roundf(x))
			return 0.0024 + 0.0027 * K.noise2(x * 1.3 + i * 9.0, 0.5) * minf(1.0, minf(t, 1.0 - t) * 8.0) + 0.0013 * smoothstep(0.3, 0.0, corner) * K.hash1(roundf(x) * 3.7 + i),
				(_shift(i) + _shift(i - 1)) * 0.5, g, g + 1.0)
		# its forks: [knot it leaves from, which way, how long (m), how steeply it climbs]
		var forks := [[1, 1.0, 0.036, 0.7], [2, -1.0, 0.026, -0.9], [7, -1.0, 0.032, -0.5], [4, 1.0, 0.03, 0.5]]
		for q in 3:
			var f: Array = forks[(q + i * 2 + int(K.hash1(i * 1.9) * 3.0)) % 4]
			_fork(b, i, int(f[0]), f[1] * (1.0 if i % 3 != 1 else -1.0), f[2] * lerpf(0.8, 1.35, K.hash1(i * 2.9 + q)), f[3], g)
	# two shards were in two pieces themselves
	for i: int in [1, 5]:
		var pts := []
		var a0 := TAU * 1.0 / KNOTS
		var a1 := TAU * -1.5 / KNOTS
		for k in 13:
			var f := k / 12.0
			var a := lerpf(a0, a1, f)
			pts.append(Vector2(lerpf(_crack(i, a0), _crack(i + 1, a1), f), a + 0.16 * (absf(fposmod(f * 2.5 + 0.2, 1.0) - 0.5) * 2.0 - 0.5) * sin(f * PI)))
		_run(b, pts, func(t: float) -> float: return 0.0019 + 0.0018 * K.noise2(t * 7.0 + i, 3.5), _shift(i), 0.3, 1.3)
	# the lost chips: [crack, round the section, which side of it, size (m)]
	for c: Array in [[0, 0.55, 1.0, 0.0105], [2, 0.15, -1.0, 0.0125], [3, 1.35, 1.0, 0.0085], [4, 2.7, -1.0, 0.01], [5, 0.75, -1.0, 0.0085], [6, -0.3, 1.0, 0.0115],
			[7, 1.75, -1.0, 0.0095], [8, 0.35, 1.0, 0.0088], [1, -1.3, 1.0, 0.0105], [1, 0.85, -1.0, 0.0095],
			[7, -0.75, 1.0, 0.0105], [4, 0.2, 1.0, 0.0075], [0, 3.5, -1.0, 0.009]]:
		var i: int = c[0]
		var side: float = c[2]
		var size: float = float(c[3]) * 1.35
		var a: float = c[1]
		var m := R + T * cos(a)
		var mid := Vector2(_crack(i, a) + side * size * 0.42 / m, a)
		var turn := K.hash1(i * 5.3) * 0.7 - 0.35
		var corners := []
		# one long side on the crack, the rest an uneven splinter away from it
		var kk := 0
		for e: Vector2 in [Vector2(-0.6, -1.0), Vector2(0.42, -0.66), Vector2(1.08, 0.18), Vector2(-0.58, 0.95)]:
			kk += 1
			var stray := Vector2(K.hash1(i * 4.7 + a + kk * 2.3) - 0.5, K.hash1(i * 6.1 + a + kk * 3.9) - 0.5) * 0.5
			corners.append(((e + stray) * size).rotated(turn) * Vector2(side, 1.0))
		_chip(b, mid, corners, _shift(i if side > 0.0 else i - 1), K.hash1(i * 3.3 + 0.1) + fposmod(a / TAU, 1.0))


# A fork off crack i: a thin run that turns a few times and dies away in the shard.
static func _fork(b, i: int, knot: int, way: float, long: float, climb: float, g: float) -> void:
	var a := TAU * knot / KNOTS
	var m := R + T * cos(a)
	var at := Vector2(_crack(i, a), a)
	var pts := [at]
	var n := 7
	var dir := Vector2(way, climb).normalized()
	for k in n:
		if k % 3 == 1:
			dir = dir.rotated((K.hash1(i * 7.0 + knot * 3.0 + k) - 0.5) * 1.9)
			dir.x = way * maxf(absf(dir.x), 0.35)
		at += dir * long / n / Vector2(m, T)
		pts.append(at)
	var wide := 0.0029
	_run(b, pts, func(t: float) -> float: return lerpf(wide, 0.0006, pow(t, 0.8)) * (0.85 + 0.35 * K.noise2(t * 7.0 + i * 3.0, 1.5)),
			_shift(i if way > 0.0 else i - 1), g + a / TAU, g + a / TAU + 0.35)


# ---------------- shaders ----------------

const PORCELAIN := """
uniform vec3 white; uniform vec3 shade; uniform vec3 craze; uniform vec3 ink; uniform vec3 blue; uniform vec3 wash; uniform vec3 warm;
// how near p is to the edge between two cells of a scattered grid (0 on it)
float cells(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	float d1 = 9.0; float d2 = 9.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		ivec3 o = ivec3(x, y, z);
		ivec3 c = i + o;
		vec3 q = vec3(o) + vec3(rnd(c), rnd(c + ivec3(91, 7, 33)), rnd(c + ivec3(13, 57, 5))) - f;
		float d = dot(q, q);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return sqrt(d2) - sqrt(d1);
}
// a brush stroke's cover: d how far from its middle, w half its width (all in mm), e a pixel
float stroke(float d, float w, float e) { return smoothstep(w + e * 0.6, w - e * 0.6, d) * clamp(2.0 * w / e, 0.25, 1.0); }
// the brush: x its line, y its wash
void leaf(inout vec2 br, vec2 p, vec2 at, float turn, float len, float wid, float e) {
	p -= at;
	p = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * p;
	float t = p.x / len;
	if (t < -0.1 || t > 1.1) { return; }
	float half_ = wid * pow(max(sin(PI * clamp(t, 0.0, 1.0)), 0.0), 0.8) * (1.1 - 0.35 * t);
	float d = abs(p.y - 0.12 * wid * sin(t * 5.0));
	float in_ = smoothstep(half_ + e * 0.5, half_ - e * 0.5, d);
	br.y = max(br.y, in_ * mix(0.95, 0.45, t) * (p.y > 0.0 ? 1.0 : 0.72));
	br.x = max(br.x, in_ * max(stroke(half_ - d, 0.55, e) * 0.8, stroke(d, 0.28, e) * 0.7));
}
void flower(inout vec2 br, vec2 p, vec2 at, float size, float turn, float e) {
	p -= at;
	float r = length(p);
	if (r > size * 1.2) { return; }
	float th = atan(p.y, p.x) + turn;
	float k = abs(fract(th * 5.0 / TAU) - 0.5) * 2.0;      // (0 in the middle of a petal, 1 between two)
	float edge = size * (0.62 + 0.38 * sqrt(max(1.0 - k * k, 0.0)) - 0.1 * smoothstep(0.22, 0.0, k));
	float in_ = smoothstep(edge + e * 0.5, edge - e * 0.5, r);
	float line = max(stroke(abs(edge - r), 0.5, e), stroke((1.0 - k) * r * 0.6, 0.35, e) * smoothstep(size * 0.95, size * 0.6, r));
	float rays = stroke(abs(fract(k * 1.5 + 0.5) - 0.5) * r * 0.42, 0.22, e) * smoothstep(size * 0.72, size * 0.4, r);
	float heart = smoothstep(size * 0.24 + e, size * 0.24, r);
	br.y = max(br.y * (1.0 - in_), in_ * mix(0.85, 0.22, smoothstep(size * 0.25, size * 0.95, r)) * (1.0 - heart));
	br.x = max(br.x * (1.0 - in_), in_ * max(line, rays * 0.75) * (1.0 - heart));
	br.x = max(br.x, stroke(abs(r - size * 0.24), 0.42, e));
	br.x = max(br.x, stroke(r, size * 0.09, e));
}
void fragment() {
	float by_gold = clamp(UV2.x, 0.0, 60.0);
	float ph = UV.x * TAU + (vc.r - 0.5) * 0.05;
	float a = UV.y * TAU;
	a = a > PI * 1.5 ? a - TAU : a;
	a += (vc.g - 0.5) * 0.17;
	// ---- the painting, in mm along the ring and across its band
	float wide = 0.613;      // (20.8 of the section's 34 mm: the brush's own mm below are 1.12 real ones)
	float y = (a - 0.22) / wide;
	float s = ph * 14.0 / TAU;
	vec2 cell = vec2(fract(s) * 76.0, y * 18.6);
	float e = max(fwidth(ph) * 170.0, fwidth(UV.y * TAU) * 30.4) + 0.05;
	float hand = (n3(rp * 130.0) - 0.5) * 1.1;
	vec2 br = vec2(0.0);
	if (abs(y) < 1.25) {
		vec2 p = cell + vec2(hand, hand * 0.7);
		// the vine
		float vy = 9.8 * sin(fract(s) * TAU);
		float slope = 9.8 * TAU / 76.0 * cos(fract(s) * TAU);
		br.x = max(br.x, stroke(abs(p.y - vy) / sqrt(1.0 + slope * slope), 0.62 + 0.25 * sin(s * 17.0), e));
		// leaves along it, big and small, on both sides
		leaf(br, p, vec2(2.0, 1.4), 1.9, 9.5, 2.9, e);
		leaf(br, p, vec2(7.5, 6.0), -0.35, 10.0, 3.0, e);
		leaf(br, p, vec2(27.5, 7.4), 0.55, 9.0, 2.7, e);
		leaf(br, p, vec2(33.0, 3.8), -1.75, 9.0, 2.8, e);
		leaf(br, p, vec2(40.5, -2.0), 0.75, 9.5, 2.9, e);
		leaf(br, p, vec2(44.0, -5.0), -2.3, 8.5, 2.6, e);
		leaf(br, p, vec2(66.0, -7.2), -0.55, 9.0, 2.7, e);
		leaf(br, p, vec2(70.5, -4.2), 1.75, 9.0, 2.8, e);
		// berries on short stalks
		for (int i = 0; i < 3; i++) {
			vec2 q = p - vec2(14.0 + 5.2 * float(i), 13.4 + 1.6 * sin(float(i) * 2.0));
			br.x = max(br.x, stroke(length(q), 1.15, e));
			q = p - vec2(52.0 + 5.2 * float(i), -13.4 - 1.6 * sin(float(i) * 2.0));
			br.x = max(br.x, stroke(length(q), 1.15, e));
		}
		flower(br, p, vec2(19.0, -2.6), 9.6, 0.4, e);
		flower(br, p, vec2(57.0, 2.6), 9.6, 1.0, e);
	}
	// the band's borders, and a plain one round the inside
	float by = abs(y) * 18.6 + hand * 0.35;
	br.x = max(br.x, stroke(abs(by - 18.4), 0.75, e));
	br.x = max(br.x, stroke(abs(by - 20.6), 0.32, e));
	float iy = (abs(UV.y * TAU + (vc.g - 0.5) * 0.17 - PI)) * 30.0 + hand * 0.3;
	br.x = max(br.x, stroke(abs(iy - 9.0), 0.5, e));
	vec2 dot_ = vec2((fract(ph * 48.0 / TAU) - 0.5) * 16.5, iy);
	float d4 = abs(dot_.x) * 0.55 + dot_.y;
	br.x = max(br.x, stroke(d4, 2.1, e) * 0.9);
	br.y = max(br.y, stroke(abs(dot_.x) < 8.3 ? abs(length(vec2(abs(dot_.x) - 8.25, iy)) - 2.0) : 9.0, 0.5, e));

	// ---- the glaze: white, cooler where it turns away and pools, fine crazing all through it
	vec3 nw = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c = mix(white, shade, 0.5 * smoothstep(0.35, -0.95, nw.y) + 0.2 * pow(1.0 - face, 2.0));
	c *= 0.965 + 0.05 * n3(rp * 34.0);
	float cz = fwidth(rp.x * 96.0) + fwidth(rp.y * 96.0) + fwidth(rp.z * 96.0);
	float near = clamp(1.6 - cz * 1.6, 0.0, 1.0);
	if (near > 0.0) {
		float k = cells(rp * 96.0 + vc.b * 31.0 + (n3(rp * 210.0) - 0.5) * 0.35);
		c = mix(c, craze, smoothstep(0.06 + cz * 0.3, 0.0, k) * 0.6 * near * smoothstep(0.2, 0.55, n3(rp * 22.0 + 5.0)));
	}
	float wet = n3(rp * 260.0) * 0.35 + n3(rp * 75.0) * 0.65;
	c = mix(c, mix(wash, blue, clamp(br.y * 0.75 + (wet - 0.5) * 0.7, 0.0, 1.0)), clamp(br.y * 1.05, 0.0, 0.92));
	c = mix(c, mix(ink, blue, 0.55 * smoothstep(0.45, 0.75, wet)), clamp(br.x, 0.0, 1.0) * 0.93);
	// by a crack: a dirty line in the break, and the gold's own light on the glaze
	c *= 1.0 - 0.3 * smoothstep(3.6, 1.8, by_gold);
	c = mix(c, warm, 0.24 * exp(-by_gold / 5.0));
	// the sky and a window lying in the glaze
	NORMAL = relief(VERTEX, NORMAL, n3(rp * 30.0) * 0.0009);
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	c *= mix(0.84, 1.0, smoothstep(-0.25, 0.3, rr.y));
	float win = smoothstep(0.66, 0.7, rr.y) * smoothstep(0.93, 0.9, rr.y) * smoothstep(0.0, 0.03, abs(rr.x + 0.12));
	c = mix(c, vec3(1.0), 0.6 * win);
	c = mix(c, vec3(0.93, 0.96, 1.0), 0.45 * pow(1.0 - face, 3.0) * smoothstep(-0.05, 0.35, rr.y));
	ALBEDO = lin(c) * 0.84;
	EMISSION = lin(c) * 0.07 + lin(warm) * 0.07 * exp(-by_gold / 4.0);
	// (glossier than this and the sun flares white off its edge)
	ROUGHNESS = 0.27;
	SPECULAR = 0.42;
}
"""

const GOLD := """
uniform vec3 lacquer; uniform vec3 gleam;
void fragment() {
	// brushed on by hand: powdery, a little lumpy, worn back to the red lacquer here and there at its edges
	float n = n3(rp * 210.0);
	float fine = n3(rp * 620.0);
	float calm = clamp(1.5 - fwidth(rp.x * 210.0) - fwidth(rp.y * 210.0) - fwidth(rp.z * 210.0), 0.0, 1.0);
	NORMAL = relief(VERTEX, NORMAL, (n * 0.0005 + fine * 0.00012) * calm + n3(rp * 80.0) * 0.0007);
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	vec3 c = gilt(rr) * vec3(1.0, 0.93, 0.78);
	c *= 0.86 + 0.14 * fine;
	float e = pt > 0.5 ? UV.x * 2.0 : min(UV.x, 1.0 - UV.x) * 2.0;
	float worn = smoothstep(0.34, 0.1, e + (n - 0.5) * 0.3);
	c = mix(c, lacquer, worn * 0.8);
	// the gleam: round and round each crack and out along its forks
	float g = fract(UV2.x - TIME * 0.075);
	g = smoothstep(0.0, 0.16, g) * smoothstep(0.34, 0.16, g);
	ALBEDO = lin(c) * 0.88;
	EMISSION = lin(c) * (0.24 + 0.05 * sin(TIME * 0.7)) + lin(gleam) * g * 0.55 * (1.0 - worn);
	ROUGHNESS = 0.5;
	SPECULAR = 0.35;
}
"""
