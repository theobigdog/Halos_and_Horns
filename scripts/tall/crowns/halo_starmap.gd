# Star map: a flat ring of deep midnight-blue enamel between two silver rims cut with tick marks, a painted milky way across
# it and hundreds of small painted stars, a silver moon and a silver comet let into it, and six constellations nobody has
# named yet (a kite, a fish, a bird, a shell, a cup, a cart) in faceted silver stars and threads of light floating just above.
# Underneath, where people look up at it: a sunburst in gold, its rays standing in blue enamel.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_starmap"
const CROWN_LABEL := "Constellation"

const IN := 0.0965             # the enamel runs from here ...
const OUT := 0.1615            # ... to here
const TURN := 0.045            # how fast the whole map turns (radians a second: a lap in over two minutes)
# Each constellation: [its middle round the ring, its stars [round from there, how far out, how high, size], its lines]
const SKY := [
	[0.35, [[-0.40, 0.128, 0.013, 0.8], [-0.21, 0.150, 0.022, 0.6], [-0.02, 0.134, 0.031, 1.15], [-0.22, 0.110, 0.019, 0.6], [0.14, 0.144, 0.024, 0.5], [0.27, 0.127, 0.017, 0.6], [0.41, 0.143, 0.024, 0.85]],
			[[0, 1], [1, 2], [2, 3], [3, 0], [2, 4], [4, 5], [5, 6]]],
	[1.41, [[-0.37, 0.127, 0.018, 1.1], [-0.17, 0.149, 0.029, 0.6], [0.07, 0.142, 0.034, 0.7], [0.19, 0.127, 0.025, 0.9], [0.05, 0.112, 0.018, 0.6], [-0.17, 0.108, 0.014, 0.5], [0.37, 0.147, 0.032, 0.7], [0.39, 0.112, 0.021, 0.6]],
			[[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 0], [3, 6], [6, 7], [7, 3]]],
	[2.46, [[-0.42, 0.146, 0.036, 0.7], [-0.21, 0.141, 0.024, 0.6], [0.0, 0.128, 0.017, 1.2], [0.2, 0.146, 0.027, 0.6], [0.41, 0.149, 0.041, 0.8], [0.09, 0.106, 0.012, 0.6], [-0.12, 0.108, 0.013, 0.5]],
			[[0, 1], [1, 2], [2, 3], [3, 4], [2, 5], [5, 6], [6, 2]]],
	[3.51, [[-0.38, 0.149, 0.016, 0.6], [-0.12, 0.153, 0.024, 0.7], [0.17, 0.145, 0.033, 0.9], [0.25, 0.122, 0.030, 0.6], [0.05, 0.107, 0.022, 0.7], [-0.16, 0.118, 0.017, 0.55], [-0.06, 0.133, 0.022, 1.15]],
			[[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6]]],
	[4.55, [[-0.31, 0.149, 0.035, 0.8], [-0.25, 0.121, 0.022, 0.6], [0.0, 0.106, 0.013, 1.0], [0.25, 0.121, 0.022, 0.6], [0.31, 0.149, 0.035, 0.8], [0.0, 0.137, 0.029, 1.1]],
			[[0, 1], [1, 2], [2, 3], [3, 4], [3, 5], [5, 1]]],
	[5.60, [[-0.40, 0.113, 0.015, 0.6], [-0.22, 0.106, 0.018, 0.5], [-0.07, 0.126, 0.024, 1.0], [0.16, 0.111, 0.018, 0.7], [0.36, 0.126, 0.028, 0.8], [0.19, 0.150, 0.037, 1.1]],
			[[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 2]]],
]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("StarMapHalo", hull, 0.082, -0.3)
	h[0].set_meta("card_lift", 1.15)   # (its Wardrobe card is seen from well above, or it is a thin line: outfit_thumbs.gd)
	C.put(h[1], "Map", _mesh("map"), C.mat("starmap", MAP, {"night": "#060b34", "deep": "#030620", "royal": "#16288c", "milk": "#aab4f2", "warm": "#ffe3bd", "white": "#f6f9ff",
			"dark": "#141726", "turn": TURN}))
	C.put(h[1], "Stars", _mesh("stars"), C.mat("starmap_stars", PULSE + STARS, {"white": "#fbfdff", "blue": "#9cc0ff", "shade": "#3f528f", "turn": TURN}))
	var soft := "unshaded, blend_mix, depth_draw_never, shadows_disabled"
	_see(C.put(h[1], "Pools", _mesh("pools"), C.mat("starmap_pools", PULSE + POOLS, {"blue": "#6f9dff", "turn": TURN}, soft)), 1)
	_see(C.put(h[1], "Threads", _mesh("threads"), C.mat("starmap_threads", PULSE + THREADS, {"white": "#ffffff", "blue": "#86b4ff", "turn": TURN}, "unshaded, shadows_disabled")), 0)
	_see(C.put(h[1], "Glow", _mesh("glow"), C.mat("starmap_glow", C.GLOW.replace("uniform vec3 tint;", "uniform float turn; uniform vec3 tint;")
			.replace("mat3 inv =", "vec3 none = vec3(0.0); spin(VERTEX, none, TIME * turn);\n\tmat3 inv ="),
			{"tint": "#5a92ff", "core": "#f2f7ff", "breathe": 0.45, "turn": TURN}, "unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled")), 2)
	return h[0]


static func _see(mi: MeshInstance3D, order: int) -> void:
	mi.material_override.render_priority = order
	mi.extra_cull_margin = 0.03


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		match what:
			"map":
				_plate(b)
			"stars":
				for i in SKY.size():
					for j in (SKY[i][1] as Array).size():
						_star(b, i, j)
			"threads", "pools":
				_threads(b, what == "pools")
			"glow":
				for i in SKY.size():
					for j in (SKY[i][1] as Array).size():
						var big: float = SKY[i][1][j][3]
						C.glow(b, _where(i, j), 0.011 + 0.013 * big, _phase(i, j), 0.2 + 0.3 * big)
		_cache[what] = b.commit_rigid()
	return _cache[what]


static func _where(i: int, j: int) -> Vector3:
	var s: Array = SKY[i][1][j]
	return C.radial(float(SKY[i][0]) + float(s[0])) * float(s[1]) + Vector3(0, s[2], 0)


# when a star twinkles
static func _phase(i: int, j: int) -> float:
	return fposmod(i * 0.41 + j * 0.29 + 0.07 * K.hash1(i * 9.0 + j), 1.0)


# A ring turned on a lathe, its section `prof` (how far out, how high) closed and round. UV.x round the ring; UV2 where in
# the section, in meters.
static func _lathe(b, prof: Array, mid: Vector2, segs: int) -> void:
	var rows := []
	var uvs := []
	var uv2s := []
	for i in prof.size() + 1:
		var q: Vector2 = prof[i % prof.size()]
		var row := []
		var uvr := []
		var u2r := []
		for j in segs + 1:
			row.append(C.radial(TAU * j / segs) * q.x + Vector3(0, q.y, 0))
			uvr.append(Vector2(float(j) / segs, float(i) / prof.size()))
			u2r.append(q)
		rows.append(row)
		uvs.append(uvr)
		uv2s.append(u2r)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3: return p - C.radial(atan2(p.z, p.x)) * mid.x - Vector3(0, mid.y, 0), false, uvs, uv2s)


static func _plate(b) -> void:
	# the enamel, above and below, slightly domed
	for side: float in [1.0, -1.0]:
		var rows := []
		var uvs := []
		var uv2s := []
		for k in 4:
			var rr := lerpf(IN - 0.001, OUT + 0.001, k / 3.0)
			var row := []
			var uvr := []
			var u2r := []
			for j in 97:
				row.append(C.radial(TAU * j / 96.0) * rr + Vector3(0, side * (0.0016 + 0.0009 * sin(PI * k / 3.0)), 0))
				uvr.append(Vector2(j / 96.0, k / 3.0))
				u2r.append(Vector2(rr, side))
			rows.append(row)
			uvs.append(uvr)
			uv2s.append(u2r)
		b.group()
		b.paint(Color.WHITE, 0.0 if side > 0.0 else 1.0)
		b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3(0, side, 0), false, uvs, uv2s)
	# the silver rims: a flat-topped band with rounded edges, a thinner raised lip beside it
	b.paint(Color.WHITE, 2.0)
	_lathe(b, _band(0.1602, 0.1688, 0.0031), Vector2(0.1645, 0.0), 108)
	b.paint(Color.WHITE, 3.0)
	_lathe(b, _band(0.0912, 0.0978, 0.0029), Vector2(0.0945, 0.0), 80)
	# small pointed studs round the outside, longer at the quarters
	for i in 24:
		var a := TAU * i / 24.0
		var long := 0.0125 if i % 6 == 0 else (0.0074 if i % 2 == 0 else 0.0048)
		var fat := 0.0044 if i % 6 == 0 else (0.0032 if i % 2 == 0 else 0.0024)
		var o := C.radial(a) * 0.1676
		var tip := C.radial(a) * (0.1682 + long)
		var foot := [o + C.around(a) * fat, o + Vector3(0, fat * 0.7, 0), o - C.around(a) * fat, o - Vector3(0, fat * 0.7, 0)]
		b.paint(Color.WHITE, 4.0)
		for j in 4:
			var p0: Vector3 = foot[j]
			var p1: Vector3 = foot[(j + 1) % 4]
			b.group()
			b.tri(b.add(p0), b.add(p1), b.add(tip), (p0 + p1) * 0.5 - o)


static func _band(r0: float, r1: float, tall: float) -> Array:
	var e := 0.0011
	return [Vector2(r0, tall - e), Vector2(r0 + e, tall), Vector2(r1 - e, tall), Vector2(r1, tall - e),
			Vector2(r1, e - tall), Vector2(r1 - e, -tall), Vector2(r0 + e, -tall), Vector2(r0, e - tall)]


# A star with six points and flat faces, so it looks like a star from everywhere: up and down the longest.
static func _star(b, i: int, j: int) -> void:
	var c := _where(i, j)
	var s: float = SKY[i][1][j][3]
	var turn := Basis(Vector3.UP, K.hash1(i * 7.0 + j * 3.0) * PI) * Basis(Vector3.RIGHT, 0.25 * K.hash1(i * 3.0 + j * 5.0) - 0.12)
	var long := [0.0112, 0.0146, 0.0112]
	b.paint(Color(_phase(i, j), i / 10.0, 0), 0.0)
	var ax := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for sx: float in [1.0, -1.0]:
		for sy: float in [1.0, -1.0]:
			for sz: float in [1.0, -1.0]:
				var sg := [sx, sy, sz]
				# (one eighth of it: three points, the three hollows between them, the little face in the middle)
				var tips := []
				var low := []
				for k in 3:
					tips.append(turn * ((ax[k] as Vector3) * float(sg[k]) * float(long[k]) * s))
					low.append(turn * (((ax[k] as Vector3) * float(sg[k]) + (ax[(k + 1) % 3] as Vector3) * float(sg[(k + 1) % 3])) * 0.00305 * s))
				var u := Vector2(float(j) / (SKY[i][1] as Array).size(), 0)
				var out := turn * Vector3(sx, sy, sz)
				b.group()
				b.tri(b.add(c + low[0], Vector2(0, 0), u), b.add(c + low[1], Vector2(0, 0), u), b.add(c + low[2], Vector2(0, 0), u), out)
				for k in 3:
					b.group()
					b.tri(b.add(c + tips[k], Vector2(0, 1), u), b.add(c + low[k], Vector2(0, 0), u), b.add(c + low[(k + 2) % 3], Vector2(0, 0), u), out)


# The threads between the stars; or the light they throw on the enamel under them (flat soft strips, and a round pool a star).
static func _threads(b, pools: bool) -> void:
	for i in SKY.size():
		var lines: Array = SKY[i][2]
		for k in lines.size():
			var p := _where(i, lines[k][0])
			var q := _where(i, lines[k][1])
			b.group()
			b.paint(Color(0, i / 10.0, 0), 0.0)
			if pools:
				_strip(b, p, q, 0.0042, float(k) / lines.size(), float(k + 1) / lines.size())
				continue
			var rings := []
			for t: float in [0.0, 1.0]:
				var ring := []
				var d := (q - p).normalized()
				var u := d.cross(Vector3.UP).normalized()
				var w := u.cross(d)
				for j in 5:
					ring.append(p.lerp(q, t) + (u * cos(TAU * j / 5.0) + w * sin(TAU * j / 5.0)) * 0.00115)
				rings.append(ring)
			b.tube(rings, false, [Vector2(float(k) / lines.size(), 0), Vector2(float(k + 1) / lines.size(), 0)])
		if pools:
			for j in (SKY[i][1] as Array).size():
				var s := _where(i, j)
				var r := 0.0065 + 0.0055 * float(SKY[i][1][j][3])
				b.group()
				b.paint(Color(_phase(i, j), i / 10.0, 0), 1.0)
				_strip(b, s - C.radial(0.0) * r, s + C.radial(0.0) * r, r, float(j) / (SKY[i][1] as Array).size(), float(j) / (SKY[i][1] as Array).size())


static func _strip(b, p: Vector3, q: Vector3, w: float, t0: float, t1: float) -> void:
	p.y = 0.0029
	q.y = 0.0029
	var s := (q - p).normalized().cross(Vector3.UP) * w
	var v := [b.add(p - s, Vector2(0, 0), Vector2(t0, 0)), b.add(q - s, Vector2(1, 0), Vector2(t1, 0)), b.add(q + s, Vector2(1, 1), Vector2(t1, 0)), b.add(p + s, Vector2(0, 1), Vector2(t0, 0))]
	b.tri(v[0], v[1], v[2], Vector3.UP)
	b.tri(v[0], v[2], v[3], Vector3.UP)


# ---------------- shaders ----------------

# A glow that runs along one constellation after another: how bright it is at `u` along constellation `id` now.
const PULSE := """
float pulse(float u, float id) {
	float t = TIME / 5.5;
	float now = mod(floor(t) * 5.0, 6.0);                          // (not the next one round the ring: the one across it)
	float at = fract(t) * 1.7 - 0.35;
	return step(abs(id - now), 0.5) * exp(-pow(abs((u - at) / 0.2), 2.0));
}
float twinkle(float phase) { return pow(0.5 + 0.5 * sin(TIME * 0.9 - phase * TAU), 4.0); }
"""

const STARS := """
uniform vec3 white; uniform vec3 blue; uniform vec3 shade; uniform float turn;
void vertex() { rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb; spin(VERTEX, NORMAL, TIME * turn); }
void fragment() {
	float lit = pulse(UV2.x, floor(vc.g * 10.0 + 0.5)) * 0.8 + twinkle(vc.r) * 0.5;
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	// cut silver: each face its own tone by where it looks, bright in the middle of the star
	vec3 c = mix(shade, blue, smoothstep(-0.7, 0.0, rr.y + 0.3 * rr.x));
	c = mix(c, white, smoothstep(-0.1, 0.5, rr.y + 0.3 * rr.x));
	c = mix(c, white, clamp((1.0 - UV.y) * 0.3 + lit * 0.6, 0.0, 1.0));
	ALBEDO = lin(c);
	METALLIC = 0.2;
	ROUGHNESS = 0.28;
	EMISSION = lin(c) * (0.22 + 0.75 * lit);
}
"""

const THREADS := """
uniform vec3 white; uniform vec3 blue; uniform float turn;
void vertex() { rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb; spin(VERTEX, NORMAL, TIME * turn); }
void fragment() {
	float lit = pulse(UV2.x, floor(vc.g * 10.0 + 0.5));
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	ALBEDO = lin(mix(blue, white, clamp(face * 0.6 + lit * 0.6, 0.0, 1.0))) * (0.85 + 0.6 * lit);
}
"""

const POOLS := """
uniform vec3 blue; uniform float turn;
void vertex() { rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb; spin(VERTEX, NORMAL, TIME * turn); }
void fragment() {
	float lit = pulse(UV2.x, floor(vc.g * 10.0 + 0.5));
	float a;
	if (pt > 0.5) { a = pow(max(1.0 - length(UV - 0.5) * 2.0, 0.0), 1.8) * (0.26 + 0.3 * twinkle(vc.r) + 0.4 * lit); }
	else { a = pow(max(1.0 - abs(UV.y - 0.5) * 2.0, 0.0), 2.0) * (0.13 + 0.7 * lit); }
	ALBEDO = lin(blue);
	ALPHA = clamp(a, 0.0, 1.0);
}
"""

const MAP := """
uniform vec3 night; uniform vec3 deep; uniform vec3 royal; uniform vec3 milk; uniform vec3 warm; uniform vec3 white; uniform vec3 dark; uniform float turn;
void vertex() { rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb; spin(VERTEX, NORMAL, TIME * turn); }
// a line cut at distance d, w wide, where one pixel is e across
float cut(float d, float w, float e) { e = max(e, 0.00004); return (1.0 - smoothstep(w - e * 0.5, w + e, abs(d))) * clamp(2.2 * w / e, 0.2, 1.0); }
float marks(float u, float n, float r) { return (fract(u * n + 0.5) - 0.5) * TAU * r / n; }
// painted stars: one somewhere in each square of a net g wide, if its number is under `share`. x how bright, y its number
vec2 dots(vec2 p, float g, float share, float size, float e, int seed) {
	vec2 q = p / g;
	ivec2 c = ivec2(floor(q));
	vec2 f = fract(q);
	float n = rnd(ivec3(c, seed));
	vec2 at = vec2(0.25) + 0.5 * vec2(rnd(ivec3(c, seed + 1)), rnd(ivec3(c, seed + 2)));
	float s = size * (0.55 + 0.45 * rnd(ivec3(c, seed + 3)));
	float d = length(f - at) * g;
	return vec2(step(n, share) * (1.0 - smoothstep(s - e * 0.4, s + e * 0.8, d)) * clamp(1.8 * s / max(e, 0.00001), 0.0, 1.0), n / share);
}
// a tapered stroke from a to b
float stroke(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - a - ab * t) - mix(ra, rb, t);
}
void fragment() {
	vec2 p = rp.xz;
	float r = length(p);
	float u = UV.x;
	float er = fwidth(r);
	float eu = fwidth(u) * TAU * r;
	float e = max(length(fwidth(p)) * 0.7, 0.00004);
	vec3 c;
	vec3 c_glow = vec3(0.0);
	float met = 0.0;
	float rough = 0.16;
	float glow = 0.16;
	if (pt < 1.5) {
		float t = (r - 0.0965) / 0.065;
		// enamel: clear blue glass over an engraved ground, darker toward both rims
		float cloud = n3(vec3(p * 38.0, 2.0)) * 0.65 + n3(vec3(p * 90.0, 5.0)) * 0.35;
		c = mix(night, royal, 0.05 + 0.4 * cloud * cloud);
		c = mix(c, deep, smoothstep(0.34, 0.5, abs(t - 0.5)) * 0.75);
		float raised = 0.0;
		float gold = 0.0;
		float silver_ = 0.0;
		float streak = 0.0;
		if (pt < 0.5) {
			// the milky way: a broad river of light across the ring, a dark lane winding down it
			vec2 way = normalize(vec2(0.86, 0.51));
			float along = dot(p, way);
			float off = dot(p, vec2(-way.y, way.x)) - 0.022 - 0.016 * sin(along * 24.0 + 0.6);
			float wisp = n3(vec3(p * 62.0, 8.0)) * 0.55 + n3(vec3(p * 150.0, 3.0)) * 0.3 + n3(vec3(p * 340.0, 1.0)) * 0.15;
			float river = exp(-pow(abs(off / 0.027), 2.0)) * smoothstep(0.24, 0.68, wisp + 0.16);
			float heart = exp(-pow(abs(off / 0.0125), 2.0)) * smoothstep(0.3, 0.7, wisp + 0.1);
			float lane = exp(-pow(abs((off - 0.004 * sin(along * 70.0)) / 0.0036), 2.0)) * smoothstep(0.35, 0.6, n3(vec3(p * 80.0, 12.0)) + 0.1);
			c = mix(c, milk * vec3(0.62, 0.6, 0.95), river * 0.72);
			c = mix(c, mix(milk, warm, 0.8), heart * 0.8);
			c = mix(c, night, lane * 0.75);
			// painted stars in three sizes, thickest along the river; the big ones twinkle
			vec2 s0 = dots(p, 0.0021, 0.3 + 0.55 * river, 0.00021, e, 3);
			vec2 s1 = dots(p + 0.0013, 0.0046, 0.34 + 0.2 * river, 0.00042, e, 11);
			vec2 s2 = dots(p + 0.0031, 0.0105, 0.42, 0.00082, e, 23);
			float tw = 0.65 + 0.35 * sin(TIME * 1.1 + s2.y * 40.0);
			vec3 tint = mix(vec3(0.75, 0.85, 1.0), warm, smoothstep(0.55, 0.7, s1.y));
			c = mix(c, tint, s0.x * 0.75);
			c = mix(c, tint, s1.x * 0.9);
			c = mix(c, white, s2.x);
			c_glow += vec3(0.7, 0.82, 1.0) * (s2.x * tw * 0.7 + s1.x * 0.3);
			// the map's own lines: two circles and the hours, thin as a hair
			float net = max(cut(r - 0.1155, 0.00016, er), cut(r - 0.1425, 0.00016, er));
			net = max(net, cut(marks(u, 24.0, r), 0.00015, eu));
			c = mix(c, vec3(0.62, 0.72, 1.0), net * 0.34);
			// a scale of dots just inside each rim
			float dots_ = max(1.0 - smoothstep(0.0005, 0.0005 + e, length(vec2(marks(u, 96.0, r), r - 0.1585))),
					1.0 - smoothstep(0.0005, 0.0005 + e, length(vec2(marks(u, 60.0, r), r - 0.0998))));
			// a silver crescent moon let into the enamel, and a silver comet across the ring from it
			vec2 m = p - 0.129 * vec2(cos(0.93), sin(0.93));
			float moon = max(length(m) - 0.0158, 0.0131 - length(m - vec2(0.0083, 0.003)));
			vec2 k = p - 0.129 * vec2(cos(3.87), sin(3.87));
			vec2 out_ = vec2(cos(3.87), sin(3.87));
			k = vec2(dot(k, vec2(-out_.y, out_.x)), dot(k, out_)) / 1.4;
			k.y -= 14.0 * k.x * k.x * step(0.0, k.x);                      // (its tail bends)
			float com = length(k) - 0.0046;
			com = min(com, stroke(k, vec2(0.0, 0.0), vec2(0.0275, -0.0012), 0.0042, 0.0003));
			com = min(com, stroke(k, vec2(0.0, -0.0014), vec2(0.0205, -0.0043), 0.0027, 0.0003));
			float comb = min(abs(k.y + 0.0004 - k.x * 0.02), abs(k.y - 0.0016 + k.x * 0.06)) + 0.01 * step(k.x, 0.0062);
			float inlay = min(moon, com * 1.4);
			silver_ = max(1.0 - smoothstep(-e * 0.5, e * 0.5, inlay), dots_);
			c = mix(c, deep, (1.0 - smoothstep(0.0004, 0.0013, inlay)) * 0.8);
			raised = -smoothstep(0.0, -0.0014, inlay) * -0.0005;
			// (craters on the moon, a dimple in the comet's head)
			float pit = min(min(length(m - vec2(-0.0097, 0.003)) - 0.0016, length(m - vec2(-0.0084, -0.0058)) - 0.0021), length(m - vec2(-0.0032, -0.0111)) - 0.0013);
			raised -= (1.0 - smoothstep(-0.0006, 0.0003, pit)) * 0.00025;
			streak = cut(comb, 0.00028, e / 1.4) * step(com, -0.0003);
			raised -= streak * 0.0002;
		} else {
			// underneath: a sunburst, straight rays and wavy ones by turns, polished gold standing in the blue
			c = mix(c, royal * 1.15, 0.7);                                 // (lighter than above: it always lies in shadow)
			float n = 16.0;
			float ds = marks(u, n, r);
			float dw = marks(u + 0.5 / n, n, r) - 0.0024 * sin(t * 15.0) * smoothstep(0.0, 0.2, t);
			float straight = abs(ds) - mix(0.0078, 0.0004, pow(clamp(t / 0.93, 0.0, 1.0), 0.85));
			float wavy = abs(dw) - mix(0.0062, 0.0004, clamp(t / 0.8, 0.0, 1.0));
			straight = max(straight, (t - 0.93) * 0.06);
			wavy = max(wavy, (t - 0.8) * 0.06);
			float ray = min(straight, wavy);
			ray = min(ray, r - 0.1008);
			// a gold bead at the tip of each wavy ray, small ones between
			float bead = length(vec2(marks(u + 0.5 / n, n, r), r - 0.1537)) - 0.0019;
			bead = min(bead, length(vec2(marks(u + 0.25 / n, n * 2.0, r), r - 0.1562)) - 0.0010);
			ray = min(ray, bead);
			gold = 1.0 - smoothstep(-e * 0.5, e * 0.5, ray);
			// each ray cut down its middle, with short strokes leaning off it
			float line = cut(ds, 0.00022, eu) * step(straight, -0.0011) + cut(dw, 0.00018, eu) * step(wavy, -0.001);
			float comb = fract(r * 520.0 - abs(ds) * 420.0);
			line = max(line, smoothstep(0.3, 0.12, abs(comb - 0.5)) * step(straight, -0.0011) * step(0.0007, abs(ds)) * 0.75 * clamp(1.6 - er * 900.0, 0.0, 1.0));
			raised = smoothstep(0.0, -0.0012, ray) * 0.0007 - line * 0.00025;
			c = mix(c, deep, (1.0 - smoothstep(0.0003, 0.0018, ray)) * 0.6);
			vec2 s1 = dots(p + 0.0013, 0.0052, 0.4, 0.00042, e, 31);
			c = mix(c, vec3(0.8, 0.88, 1.0), s1.x * 0.85);
			c_glow += vec3(0.7, 0.82, 1.0) * s1.x * 0.25;
			NORMAL = relief(VERTEX, NORMAL, raised);
			vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
			// (it only ever faces the ground, so its gold takes the light the other way up: polished gold seen from below)
			float flash = 0.5 + 0.5 * sin(u * TAU * 2.0 + rr.x * 3.0 + rr.z * 2.0);
			vec3 g = gilt(vec3(rr.x, -rr.y * 0.75 - 0.35 + 0.5 * flash, rr.z));
			g = mix(g, vec3(0.3, 0.16, 0.05), clamp(line, 0.0, 1.0) * 0.75);
			c = mix(c, g, gold);
			c_glow *= 1.0 - gold;
			glow = mix(0.34, 0.42, gold);
		}
		if (pt < 0.5) {
			NORMAL = relief(VERTEX, NORMAL, raised);
			vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
			// glass: a soft pale sheen low down, a clean gleam high up
			vec3 enamel = mix(c, vec3(0.55, 0.68, 1.0), 0.16 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0));
			enamel = mix(enamel, vec3(0.86, 0.92, 1.0), 0.13 * smoothstep(0.6, 0.95, n3(vec3(rr.xz * 2.2 + 3.0, 1.0)) + 0.3 * rr.y));
			c = mix(enamel, mix(silver(rr), dark, streak * 0.7), silver_);
			c_glow *= 1.0 - silver_;
		}
		met = max(gold, silver_) * 0.35;
		rough = mix(0.3, 0.45, max(gold, silver_));
	} else {
		// silver: ticks across the tops of the rims, longer by fives, a groove each side of them; notches down the outer edge
		float top = step(0.0019, abs(rp.y));
		float x = pt < 2.5 ? r - 0.1645 : 0.0945 - r;
		float n = pt < 2.5 ? 144.0 : 96.0;
		float groove = 0.0;
		if (pt < 3.5) {
			float w = pt < 2.5 ? 0.0028 : 0.0021;
			groove = max(cut(x - w, 0.00018, er), cut(x + w, 0.00018, er));
			groove = max(groove, cut(marks(u, n, r), 0.0002, eu) * step(x, 0.0004) * step(-w, x));
			groove = max(groove, cut(marks(u, n / 6.0, r), 0.0004, eu) * step(abs(x), w));
			groove *= top;
			groove = max(groove, cut(rp.y, 0.00028, fwidth(rp.y)) * (1.0 - top) * 0.4);
		}
		NORMAL = relief(VERTEX, NORMAL, -groove * 0.0005);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		float old = n3(rp * 46.0) * 0.6 + n3(rp * 130.0) * 0.4;
		c = silver(vec3(rr.x, max(rr.y, -0.5 * rr.y - 0.1) * 0.8, rr.z)) * (0.82 + 0.12 * old);
		c = mix(c, vec3(0.42, 0.44, 0.55), 0.3 * smoothstep(0.5, 0.25, old));
		c = mix(c, dark, groove * 0.85);
		met = 0.35 * (1.0 - groove);
		rough = 0.5;
		glow = 0.14;
	}
	ALBEDO = lin(c);
	METALLIC = met;
	ROUGHNESS = rough;
	SPECULAR = pt < 1.5 ? 0.2 : 0.4;
	EMISSION = lin(c) * glow + lin(c_glow) * 0.8;
}
"""
