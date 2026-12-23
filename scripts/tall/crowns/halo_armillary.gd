# Armillary sphere: an old astronomer's instrument in brass and gold. A wide horizon ring with degree marks cut in it and
# little pointers round its rim, four slimmer rings pinned one inside another, three planets riding on them (bronze, ivory,
# violet) and a small faceted blue star shining in the middle. The rings turn slowly about their pins, like a gyroscope.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_armillary"
const CROWN_LABEL := "Armillary sphere"

const R := 0.158               # the horizon's middle; it runs from 0.147 to 0.1695
# The rings inside it, each in a shell of its own so none can touch the next however they turn:
# [radius, a flat band? (else a round rail), half its width, half its thickness, where on the ring outside it its pins sit,
#  how far it is turned about them at rest]
const HOOPS := [
	[0.1335, true, 0.0066, 0.0034, 0.22, 1.18],
	[0.1135, false, 0.0041, 0.0041, 1.35, 1.05],
	[0.0940, true, 0.0076, 0.0030, 1.75, 0.95],
	[0.0755, false, 0.0037, 0.0037, 1.3, 1.25],
]
# [which hoop, where on it, size]: none reaches the hoop next to its own, and no two ever come past the same place
const PLANETS := [[0, 0.72, 0.0116], [1, 2.35, 0.0112], [2, 0.8, 0.0114]]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	# (the hoops sweep a whole ball of 0.146 as they turn: its lowest point stays over the head, a hood's peak too)
	var h := C.halo("ArmillaryHalo", hull, 0.168, -0.26)
	var axes := {}
	for i in HOOPS.size():
		axes["a%d" % (i + 1)] = frame(i) * Vector3.RIGHT
	var p := {"dark": "#3c2408", "blue": "#7fc4ff"}
	p.merge(axes)
	C.put(h[1], "Rings", _mesh("rings"), C.mat("armillary", RINGS, p)).extra_cull_margin = 0.04
	C.put(h[1], "Star", _mesh("star"), C.mat("armillary_star", STAR, {"white": "#f4fbff", "blue": "#58aeff", "deep": "#1f63e0"}, "unshaded, shadows_disabled"))
	var g := C.put(h[1], "Glow", _mesh("glow"), C.glow_mat("armillary_glow", "#2f86ff", "#d8f0ff", 0.12))
	g.extra_cull_margin = 0.1
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		if what == "rings":
			_horizon(b)
			for i in HOOPS.size():
				_hoop(b, i)
			for i in PLANETS.size():
				_planet(b, i)
		elif what == "star":
			_star(b)
		else:
			C.glow(b, Vector3.ZERO, 0.09, 0.0, 0.72)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# How hoop i lies at rest (-1 the horizon): the hoop in its own xz plane, its pins on its own x axis, hung in the one outside it.
static func frame(i: int) -> Basis:
	if i < 0:
		return Basis()
	return frame(i - 1) * Basis(Vector3.UP, HOOPS[i][4]) * Basis(Vector3.RIGHT, HOOPS[i][5])


# A color that says which ring a piece moves with (0 the horizon) and which kind it is.
static func _who(ring: int, kind := 0) -> Color:
	return Color(ring / 10.0, kind / 10.0, 0)


# A ring turned on a lathe: `prof` its section (out, up), closed, round radius rr in the frame f. UV.x round the ring; UV2
# where in the section, in meters.
static func _lathe(b, f: Basis, rr: float, prof: Array, segs: int) -> void:
	var rows := []
	var uvs := []
	var uv2s := []
	for i in prof.size() + 1:
		var q: Vector2 = prof[i % prof.size()]
		var row := []
		var uvr := []
		var u2r := []
		for j in segs + 1:
			row.append(f * (C.radial(TAU * j / segs) * (rr + q.x) + Vector3(0, q.y, 0)))
			uvr.append(Vector2(float(j) / segs, float(i) / prof.size()))
			u2r.append(q)
		rows.append(row)
		uvs.append(uvr)
		uv2s.append(u2r)
	var inv := f.inverse()
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3:
		var q := inv * p
		return f * (q - C.radial(atan2(q.z, q.x)) * rr), false, uvs, uv2s)


# Something turned on a lathe along `axis` from the middle: `prof` rows of [how far out, radius].
static func _turned(b, axis: Vector3, prof: Array, sides: int) -> void:
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.8 else Vector3.RIGHT).normalized()
	var w := axis.cross(u)
	var rings := []
	for q: Array in prof:
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append(axis * float(q[0]) + (u * cos(a) + w * sin(a)) * float(q[1]))
		rings.append(ring)
	b.group()
	b.tube(rings, true)


static func _horizon(b) -> void:
	# a flat plate between two raised rims
	b.paint(_who(0), 0.0)
	var half := [Vector2(-0.0112, 0.0028), Vector2(-0.0103, 0.0044), Vector2(-0.0084, 0.0044), Vector2(-0.0075, 0.0032),
			Vector2(0.0075, 0.0032), Vector2(0.0084, 0.0044), Vector2(0.0103, 0.0044), Vector2(0.0112, 0.0028)]
	var prof := half.duplicate()
	for i in 8:
		prof.append((half[7 - i] as Vector2) * Vector2(1, -1))
	_lathe(b, Basis(), R, prof, 84)
	# the pointers round its rim: a long one, two short ones, and a longer one still at the four quarters
	for i in 36:
		var a := TAU * i / 36.0
		var long := 0.019 if i % 9 == 0 else (0.0135 if i % 3 == 0 else 0.0085)
		var fat := 0.0054 if i % 9 == 0 else (0.0042 if i % 3 == 0 else 0.0032)
		var o := C.radial(a) * (R + 0.0105)
		var tip := C.radial(a) * (R + 0.0112 + long)
		var s := C.around(a) * fat
		var up := Vector3(0, 0.0028, 0)
		var foot := [o + s, o + up, o - s, o - up]
		b.paint(_who(0), 2.0)
		for j in 4:
			b.group()
			var p0: Vector3 = foot[j]
			var p1: Vector3 = foot[(j + 1) % 4]
			b.tri(b.add(p0), b.add(p1), b.add(tip), (p0 + p1) * 0.5 - o)
	# the knobs that hold the first hoop's pins
	for sd: float in [1.0, -1.0]:
		var c := frame(0) * Vector3.RIGHT * sd * R
		b.group()
		b.paint(_who(0), 2.0)
		b.blob(c, 6, 8, func(d: Vector3) -> Vector3: return d * Vector3(0.0078, 0.0092, 0.0078))


static func _hoop(b, i: int) -> void:
	var h: Array = HOOPS[i]
	var f := frame(i)
	b.paint(_who(i + 1, i), 1.0)
	var prof := []
	if h[1]:
		var w: float = h[2]
		var t: float = h[3]
		prof = [Vector2(-t, w - 0.001), Vector2(-t + 0.001, w), Vector2(t - 0.001, w), Vector2(t, w - 0.001),
				Vector2(t, 0.001 - w), Vector2(t - 0.001, -w), Vector2(0.001 - t, -w), Vector2(-t, 0.001 - w)]
	else:
		for j in 7:
			prof.append(Vector2(cos(TAU * j / 7.0), sin(TAU * j / 7.0)) * float(h[2]))
	_lathe(b, f, h[0], prof, [68, 60, 54, 44][i])
	# its pins, from the ring outside it: a nut inside, the pin across the gap, a collar and a domed cap outside
	var rr: float = h[0]
	var th: float = h[3]
	for sd: float in [1.0, -1.0]:
		var nut := [[rr - th - 0.0022, 0.0022], [rr - th - 0.0018, 0.0038], [rr - th + 0.0006, 0.0040]]
		var pin := [[rr + th - 0.0006, 0.0038], [rr + th + 0.0016, 0.0036], [rr + th + 0.0018, 0.0018]]
		b.paint(_who(i), 2.0)
		if i == 0:
			pin.append_array([[0.1425, 0.0018], [0.1427, 0.0036], [0.1485, 0.0036]])
		else:
			var ro: float = HOOPS[i - 1][0]
			var to: float = HOOPS[i - 1][3]
			pin.append_array([[ro - to - 0.002, 0.0018], [ro - to - 0.0018, 0.0034], [ro - to + 0.0006, 0.0036]])
			_turned(b, f * Vector3.RIGHT * sd, [[ro + to - 0.0006, 0.0044], [ro + to + 0.0012, 0.0044], [ro + to + 0.0026, 0.0034], [ro + to + 0.0034, 0.0014]], 7)
		_turned(b, f * Vector3.RIGHT * sd, nut, 7)
		_turned(b, f * Vector3.RIGHT * sd, pin, 7)


static func _planet(b, i: int) -> void:
	var p: Array = PLANETS[i]
	var f := frame(p[0])
	var c := f * (C.radial(p[1]) * float(HOOPS[p[0]][0]))
	b.group()
	b.paint(_who(int(p[0]) + 1, i), 3.0)
	b.blob(c, 9, 13, func(d: Vector3) -> Vector3: return d * float(p[2]))
	# a gold collar either side, where it is threaded on the ring
	for sd: float in [1.0, -1.0]:
		var a: float = float(p[1]) + sd * (float(p[2]) + 0.0002) / float(HOOPS[p[0]][0])
		var at := f * (C.radial(a) * float(HOOPS[p[0]][0]))
		var t := f * C.around(a)
		var e := f * C.radial(a)
		var u := f * Vector3.UP
		var rings := []
		var wide: float = maxf(float(HOOPS[p[0]][2]), 0.0046) + 0.0008
		for q: Array in [[-0.0014, 0.55], [-0.0012, 1.0], [0.0012, 1.0], [0.0014, 0.55]]:
			var ring := []
			for j in 8:
				var g := TAU * j / 8.0
				ring.append(at + t * float(q[0]) + (e * cos(g) * 0.0048 + u * sin(g) * wide) * float(q[1]))
			rings.append(ring)
		b.group()
		b.paint(_who(int(p[0]) + 1), 2.0)
		b.tube(rings, true)


# A twelve-pointed star with flat faces: a point over each corner of an icosahedron, their feet at the middles of its faces.
static func _star(b) -> void:
	var g := (1.0 + sqrt(5.0)) * 0.5
	var pts := []
	for s: float in [1.0, -1.0]:
		for t: float in [1.0, -1.0]:
			pts.append_array([Vector3(0, s, t * g).normalized(), Vector3(s, t * g, 0).normalized(), Vector3(t * g, 0, s).normalized()])
	for i in 12:
		var d: Vector3 = pts[i]
		var near := []
		for q: Vector3 in pts:
			if q.dot(d) > 0.3 and q.dot(d) < 0.9:
				near.append(q)
		var u := d.cross((near[0] as Vector3)).normalized()
		var w := d.cross(u)
		near.sort_custom(func(x: Vector3, y: Vector3) -> bool: return atan2(x.dot(w), x.dot(u)) < atan2(y.dot(w), y.dot(u)))
		for j in 5:
			var f0 := (d + (near[j] as Vector3) + (near[(j + 1) % 5] as Vector3)).normalized() * 0.0148
			var f1 := (d + (near[(j + 1) % 5] as Vector3) + (near[(j + 2) % 5] as Vector3)).normalized() * 0.0148
			b.group()
			b.paint(Color(K.hash1(i * 5.0 + j), 0, 0), 0.0)
			b.tri(b.add(f0, Vector2(0, 0)), b.add(f1, Vector2(1, 0)), b.add(d * 0.034, Vector2(0.5, 1)), f0 + f1 + d * 0.01)


const RINGS := """
uniform vec3 dark; uniform vec3 blue; uniform vec3 a1; uniform vec3 a2; uniform vec3 a3; uniform vec3 a4;
varying vec3 mp;
varying vec3 mn;
vec3 turn(vec3 v, vec3 ax, float a) { return v * cos(a) + cross(ax, v) * sin(a) + ax * dot(ax, v) * (1.0 - cos(a)); }
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	// each hoop turned about its own pins, then with every hoop outside it (the first only rocks, so the ball stays a ball)
	float id = floor(vc.r * 10.0 + 0.5);
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	if (id > 3.5) { v = turn(v, a4, TIME * 0.3); n = turn(n, a4, TIME * 0.3); }
	if (id > 2.5) { v = turn(v, a3, -TIME * 0.21); n = turn(n, a3, -TIME * 0.21); }
	if (id > 1.5) { v = turn(v, a2, TIME * 0.16); n = turn(n, a2, TIME * 0.16); }
	if (id > 0.5) { float r = 0.38 * sin(TIME * 0.17); v = turn(v, a1, r); n = turn(n, a1, r); }
	VERTEX = v;
	NORMAL = n;
	mp = v;
	mn = n;
}
// a line cut at distance d, w wide, where one pixel is e across (never fwidth of d itself: it jumps between two marks)
float cut(float d, float w, float e) { e = max(e, 0.00005); return (1.0 - smoothstep(w - e * 0.5, w + e, abs(d))) * clamp(2.2 * w / e, 0.25, 1.0); }
// a row of marks `n` to the turn on a ring of radius r: how far the nearest one is along the ring
float marks(float u, float n, float r) { return (fract(u * n + 0.5) - 0.5) * TAU * r / n; }
void fragment() {
	float kind = floor(vc.g * 10.0 + 0.5);
	float groove = 0.0;
	float edge = 0.0;
	float x = UV2.x;
	float y = UV2.y;
	float u = UV.x;
	float eu = fwidth(u) * TAU * length(rp);
	float ex = fwidth(x);
	float ey = fwidth(y);
	if (pt < 0.5) {
		// the horizon, both faces: a scale of alternate blocks inside, then degrees: every 3, every 15 longer, every 30 right across
		float face = step(abs(x), 0.0073);
		groove = max(cut(x - 0.0012, 0.00022, ex), cut(x + 0.0036, 0.00022, ex));
		groove = max(groove, cut(marks(u, 120.0, 0.163), 0.00028, eu) * step(0.0036, x));
		groove = max(groove, cut(marks(u, 24.0, 0.16), 0.00055, eu) * step(0.0012, x));
		groove = max(groove, cut(marks(u, 12.0, 0.158), 0.0008, eu) * step(-0.0036, x));
		float blocks = smoothstep(-eu, eu, abs(marks(u, 36.0, 0.153)) - 0.0067) * step(x, -0.0038) * step(-0.0066, x);
		groove = max(groove, blocks * 0.8) * face;
		// notches filed across the outer rim
		groove = max(groove, cut(marks(u, 180.0, 0.168), 0.0005, eu) * step(0.0086, x) * 0.8);
		edge = smoothstep(0.0074, 0.0084, abs(x));
	} else if (pt < 1.5 && (kind < 0.5 || (kind > 1.5 && kind < 2.5))) {
		float w = kind < 0.5 ? 0.0066 : 0.0076;
		float r = kind < 0.5 ? 0.1335 : 0.094;
		groove = cut(abs(y) - (w - 0.0016), 0.00022, ey);
		if (kind < 0.5) {
			// ticks standing on one line, longer by fives
			groove = max(groove, cut(marks(u, 144.0, r), 0.00028, eu) * step(y, -0.0018) * step(-0.0046, y));
			groove = max(groove, cut(marks(u, 24.0, r), 0.00042, eu) * step(y, 0.0022) * step(-0.0046, y));
			groove = max(groove, cut(y - 0.0022, 0.00018, ey));
		} else {
			// slanted cuts leaning one way above the middle and the other way below
			groove = max(groove, cut(marks(u + abs(y) * 1.1, 72.0, r), 0.0006, eu + ey) * step(abs(y), w - 0.002) * step(0.0008, abs(y)));
			groove = max(groove, cut(y, 0.0003, ey));
		}
		groove *= step(abs(y), w - 0.0009);
		// notches filed across its two narrow sides
		groove = max(groove, cut(marks(u, 96.0, r), 0.0005, eu) * step(w - 0.0006, abs(y)) * 0.85);
		edge = smoothstep(w - 0.0014, w - 0.0002, abs(y));
	} else if (pt < 1.5) {
		// the round rails: rings cut close together at even places, and a long slow twist between them
		float n = kind < 1.5 ? 16.0 : 12.0;
		float r = kind < 1.5 ? 0.1135 : 0.0755;
		float s = abs(marks(u, n, r));
		groove = max(cut(s - 0.0014, 0.0004, eu), cut(s - 0.0032, 0.0004, eu));
		float g = UV.y * 2.0 + u * n * 3.0;
		groove = max(groove, cut((fract(g) - 0.5) * 0.0105, 0.0006, fwidth(g) * 0.0105) * step(0.0046, s));
		edge = step(s, 0.0014) + 0.3 * step(s, 0.0032);
	}
	if (pt < 1.5) { NORMAL = relief(VERTEX, NORMAL, -groove * 0.0006); }
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	float old = n3(rp * 34.0) * 0.6 + n3(rp * 90.0) * 0.4;           // where a hundred years of hands have and haven't been
	vec3 gold = gilt(rr);
	vec3 brass = metal(vec3(0.27, 0.16, 0.05), vec3(0.70, 0.47, 0.17), vec3(0.98, 0.84, 0.5), rr);
	float worn = smoothstep(0.3, 0.68, old);
	bool rail = pt > 0.5 && pt < 1.5;
	vec3 c = mix(brass, gold, clamp(worn * 0.55 + (rail && kind > 0.5 && kind < 1.5 ? 0.45 : 0.15) + edge * 0.5, 0.0, 1.0));
	c = mix(c, dark, 0.32 * smoothstep(0.42, 0.2, old) * (1.0 - edge));
	c = mix(c, dark, groove * 0.82);
	// (flat faces are kept duller: a whole one turning into the sun at once went white)
	bool flat_ = pt < 0.5 || (pt < 1.5 && (kind < 0.5 || (kind > 1.5 && kind < 2.5)));
	float met = (flat_ ? 0.22 : 0.4) * (1.0 - groove);
	float rough = flat_ ? mix(0.62, 0.5, worn) : mix(0.36, 0.26, worn);
	if (flat_) { c *= 0.9; }
	float glow = 0.12;
	if (pt > 2.5) {
		// planets: bronze with dark belts, ivory with soft seas, violet with pale streaks of cloud
		vec3 q = rp * 1.0;
		float belt = dot(q, normalize(vec3(0.3, 1.0, 0.2)));
		float warp = n3(q * 210.0) * 0.6 + n3(q * 480.0) * 0.4;
		float s = 0.5 + 0.5 * sin(belt * (kind < 0.5 ? 1250.0 : 850.0) + warp * 5.0);
		vec3 lo; vec3 hi;
		if (kind < 0.5) { lo = vec3(0.45, 0.19, 0.08); hi = vec3(0.93, 0.56, 0.29); }
		else if (kind < 1.5) { lo = vec3(0.3, 0.08, 0.6); hi = vec3(0.78, 0.5, 1.0); s = pow(s, 1.6); }
		else { lo = vec3(0.72, 0.62, 0.46); hi = vec3(0.98, 0.94, 0.84); s = smoothstep(0.35, 0.6, warp); }
		c = mix(lo, hi, s);
		float up = smoothstep(-0.6, 0.9, rr.y);
		c *= 0.72 + 0.4 * up;
		c = mix(c, vec3(1.0), 0.7 * smoothstep(0.86, 0.97, rr.y));
		met = 0.0;
		rough = 0.18;
		glow = 0.2;
	}
	// the star's own light on whatever faces it
	vec3 to = -normalize(mp);
	float lit = pow(max(dot(normalize(mn), to), 0.0), 1.4) * smoothstep(0.175, 0.05, length(mp));
	float graze = (0.5 + 0.5 * dot(normalize(mn), to)) * smoothstep(0.15, 0.05, length(mp)) * 0.12;
	ALBEDO = lin(c);
	METALLIC = met;
	ROUGHNESS = rough;
	SPECULAR = flat_ ? 0.3 : 0.55;
	EMISSION = lin(c) * glow + lin(blue) * (lit * 0.5 + graze) * (1.0 - groove * 0.6) * (pt > 2.5 ? 0.35 : 1.0);
}
"""

const STAR := """
uniform vec3 white; uniform vec3 blue; uniform vec3 deep;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	spin(VERTEX, NORMAL, -TIME * 0.22);
}
void fragment() {
	float r = length(rp) / 0.034;
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	// hot in the middle, bluer toward the points; every face its own shade, the ridges between them bright
	vec3 c = mix(white, blue, smoothstep(0.4, 0.9, r) * 0.85);
	c = mix(c, deep, (1.0 - face) * 0.5);
	c *= 0.78 + 0.26 * vc.r;
	float rim = min(UV.x - 0.5 * UV.y, 1.0 - UV.x - 0.5 * UV.y);
	c = mix(c, white, 0.75 * smoothstep(0.07, 0.0, rim));
	ALBEDO = lin(c) * (1.2 + 0.08 * sin(TIME * 0.9));
}
"""
