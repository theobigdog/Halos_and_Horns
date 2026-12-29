# Keyring of Heaven: a thick gold rail with a slim one just above it, bound together by engraved bands, and eleven old keys
# hung on links round it, gold, silver and dark brass by turns. Four kinds of bow (a trefoil, a heart, a wheel, a plate
# pierced with a cross), turned shanks, bits with cut wards. The keys sway on their links, each in its own time.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_keys"
const CROWN_LABEL := "Keyring of Heaven"

const R := 0.168
const RAIL := 0.0066           # the thick rail's thickness
const SLIM_UP := 0.0156        # how far the slim one is over it
const TILT := -0.15
const N := 11
const HANG := 0.0166           # from the rail's middle down to the bow that hangs in the link
const LONG := [0.076, 0.061, 0.070, 0.080, 0.058, 0.067, 0.079, 0.074, 0.065, 0.056, 0.071]      # each key, bow to tip
# the bits' wards, out from the shank, top row first ("#" metal): thick rows of metal with thin slits sawn between them
const WARDS := [["####", "##..", "####", "###.", "####", "#...", "####"], ["####", "#...", "####", "#.##", "####", "#...", "####"],
		["###.", "##..", "####", "##..", "####", "##..", "###."], ["####", "###.", "####", "#..#", "####", "###.", "####"]]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("KeyringHalo", hull, 0.11, TILT)
	var up := _down() * -1.0
	C.put(h[1], "Keyring", _mesh(), C.mat("keys", KEYS, {"dark": "#2c1a08", "up": up})).extra_cull_margin = 0.03
	return h[0]


# Which way is down for something hanging from the tilted ring.
static func _down() -> Vector3:
	return Basis(Vector3.RIGHT, -TILT) * Vector3.DOWN


static func _mesh() -> ArrayMesh:
	if not _cache.has("keys"):
		var b = C.bag()
		C.torus(b, R, RAIL, 55, 7, Color.BLACK, 0.0)
		C.torus(b, R, 0.0034, 55, 5, Color.BLACK, 1.0, 1.0, func(_a: float) -> Vector2: return Vector2(0, SLIM_UP))
		for k in N:
			_band(b, _angle(k + 0.5))
			_key(b, k)
		_cache["keys"] = b.commit_rigid()
	return _cache["keys"]


static func _angle(k: float) -> float:
	return PI * 0.5 + TAU * k / N


# A band round both rails. UV.x round it; UV2 (along the ring, up) in meters.
static func _band(b, a: float) -> void:
	var sec := [Vector2(0.0046, -0.0088), Vector2(0.0092, -0.0036), Vector2(0.0088, 0.0046), Vector2(0.0054, 0.0186), Vector2(0.0, 0.0212),
			Vector2(-0.0054, 0.0186), Vector2(-0.0088, 0.0046), Vector2(-0.0092, -0.0036), Vector2(-0.0046, -0.0088)]
	var rings := []
	var u2 := []
	for st: Array in [[-0.0064, 0.88], [-0.0056, 1.0], [0.0056, 1.0], [0.0064, 0.88]]:
		var ring := []
		for q: Vector2 in sec:
			var w := a + float(st[0]) / R
			var e := Vector2(0, 0.006) + (q - Vector2(0, 0.006)) * float(st[1])
			ring.append(C.radial(w) * (R + e.x) + Vector3(0, e.y, 0))
		rings.append(ring)
		u2.append(Vector2(st[0], 0))
	b.group()
	b.paint(Color.BLACK, 2.0)
	b.tube(rings, true, u2, true)


# A closed wire through `pts` (flat, in a key's own plane), r thick: `at` puts a key's own (x, y, z) in its place.
static func _wire(b, at: Callable, pts: Array, r: float, sides: int, fat := 1.0) -> void:
	var rings := []
	var u2 := []
	var n := pts.size()
	for i in n + 1:
		var p: Vector2 = pts[i % n]
		var t := ((pts[(i + 1) % n] as Vector2) - (pts[(i - 1 + n) % n] as Vector2)).normalized()
		var ring := []
		for j in sides:
			var g := TAU * (j + 0.5) / sides
			var q := p + Vector2(t.y, -t.x) * cos(g) * r
			ring.append(at.call(q.x, q.y, sin(g) * r * fat))
		rings.append(ring)
		u2.append(p)
	b.group()
	b.tube(rings, false, u2)


static func _circle(c: Vector2, r: float, n: int) -> Array:
	var out := []
	for i in n:
		out.append(c + Vector2(cos(TAU * i / n), sin(TAU * i / n)) * r)
	return out


static func _key(b, k: int) -> void:
	var a := _angle(k)
	var up := _down() * -1.0
	var side := (C.around(a) - up * C.around(a).dot(up)).normalized()
	var rail := C.radial(a) * R
	var gold := Color(k / 16.0, 0, 0)
	# the link: a long loop round the rail and through the bow
	var out := side.cross(up)
	var loop := []
	for i in 12:
		var g := TAU * (i + 0.5) / 12.0
		loop.append(Vector2(cos(g) * 0.0095, sin(g) * 0.0095 - (0.0118 if i > 5 else 0.0)))
	b.paint(gold, 3.0)
	_wire(b, func(x: float, y: float, z: float) -> Vector3: return rail + out * x + up * y + side * z, loop, 0.0019, 4)
	# the key itself, turned a little on its link so no two face quite the same way
	var turn := (K.hash1(k * 2.9 + 0.4) - 0.5) * 0.9
	var ex := side * cos(turn) + out * sin(turn)
	if k % 2 == 1:
		ex = -ex                                               # (bits to the left and to the right)
	var ez := ex.cross(up)
	var from := rail - up * HANG
	var at := func(x: float, y: float, z: float) -> Vector3: return from + ex * x + up * y + ez * z
	b.paint(Color(k / 16.0, (k % 3) / 4.0, 0), 4.0)
	var foot: float = [_trefoil, _heart, _wheel, _plate][k % 4].call(b, at)
	_shank(b, at, foot, LONG[k], k)
	_bit(b, at, LONG[k], WARDS[(k * 3 + k / 4) % 4], 0.0165 + 0.003 * K.hash1(k * 1.7))


# The four bows; each hangs by its top at (0, 0) and gives back where its foot is.
static func _trefoil(b, at: Callable) -> float:
	for c: Vector2 in [Vector2(0, -0.0058), Vector2(-0.0077, -0.0168), Vector2(0.0077, -0.0168)]:
		_wire(b, at, _circle(c, 0.0058, 11), 0.0021, 5)
	_bead(b, at, Vector2(0, -0.0133), 0.0036)
	for x: float in [-0.0152, 0.0152]:
		_bead(b, at, Vector2(x, -0.0168), 0.0024)
	return -0.0205


static func _heart(b, at: Callable) -> float:
	for q: Array in [[0.00088, 0.0, 20, 0.0023, 5], [0.00043, -0.0086, 12, 0.0013, 4]]:
		var pts := []
		for i in int(q[2]):
			var t := TAU * i / float(q[2])
			pts.append(Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t) - 5.0) * float(q[0]) + Vector2(0, q[1]))
		_wire(b, at, pts, q[3], q[4])
	return -0.0188


static func _wheel(b, at: Callable) -> float:
	var c := Vector2(0, -0.0116)
	_wire(b, at, _circle(c, 0.0116, 16), 0.0022, 5)
	_bead(b, at, c, 0.0034)
	for i in 6:
		var d := Vector2(sin(TAU * i / 6.0), cos(TAU * i / 6.0))
		var s := Vector2(d.y, -d.x) * 0.0012
		var rings := []
		for q: float in [0.002, 0.0108]:
			var p := c + d * q
			rings.append([at.call(p.x + s.x, p.y + s.y, 0.0), at.call(p.x, p.y, 0.0014), at.call(p.x - s.x, p.y - s.y, 0.0), at.call(p.x, p.y, -0.0014)])
		b.group()
		b.tube(rings, false, [c + d * 0.002, c + d * 0.0108])
		if i > 0 and i != 3:
			_bead(b, at, c + d * 0.0142, 0.0023)
	return -0.0228


static func _plate(b, at: Callable) -> float:
	_wire(b, at, _circle(Vector2(0, -0.0044), 0.0044, 9), 0.0019, 5)
	var c := Vector2(0, -0.0186)
	var inner := []
	var rim := []
	var edge := []
	for q in 4:
		for deg: float in [-45.0, -30.0, -15.6, 0.0, 15.6, 30.0]:
			var g := deg_to_rad(deg)
			var d := Vector2(cos(g), sin(g)).rotated(q * PI * 0.5)
			var far := 0.0104 + 0.0018 * cos(4.0 * g)
			inner.append(c + d * minf(0.0068 / absf(cos(g)), 0.0019 / maxf(absf(sin(g)), 0.0001)))
			rim.append(c + d * (far - 0.0013))
			edge.append(c + d * far)
	for s: Array in [[inner, 0.0014, rim, 0.0021, Vector3(0, 0, 1)], [rim, 0.0021, edge, 0.0008, Vector3(0, 0, 1)], [edge, 0.0008, edge, -0.0008, Vector3.ZERO],
			[edge, -0.0008, rim, -0.0021, Vector3(0, 0, -1)], [rim, -0.0021, inner, -0.0014, Vector3(0, 0, -1)], [inner, -0.0014, inner, 0.0014, Vector3.ONE]]:
		var rows := [[], []]
		var u2 := [[], []]
		for i in 25:
			for e in 2:
				var p: Vector2 = s[e * 2][i % 24]
				rows[e].append(at.call(p.x, p.y, s[e * 2 + 1]))
				u2[e].append(p)
		var mid: Vector3 = at.call(c.x, c.y, 0.0)
		var face: Vector3 = s[4]
		var out: Vector3 = (at.call(0.0, 0.0, face.z) as Vector3) - (at.call(0.0, 0.0, 0.0) as Vector3)
		b.group()
		b.grid(rows, func(p: Vector3) -> Vector3: return (p - mid) * (-1.0 if face == Vector3.ONE else 1.0) if absf(face.z) < 0.5 or face == Vector3.ONE else out, false, [], u2)
	return -0.0294


static func _bead(b, at: Callable, c: Vector2, r: float) -> void:
	var mid: Vector3 = at.call(c.x, c.y, 0.0)
	b.group()
	var v := []
	for z: float in [0.55, -0.55]:
		for j in 6:
			var g := TAU * j / 6.0
			v.append(b.add(at.call(c.x + r * 0.84 * cos(g), c.y + r * 0.84 * sin(g), r * z), Vector2.ZERO, c))
	for z: float in [1.0, -1.0]:
		v.append(b.add(at.call(c.x, c.y, r * z), Vector2.ZERO, c))
	for j in 6:
		var j2 := (j + 1) % 6
		for t: Array in [[12, j, j2], [j, j + 6, j2], [j2, j + 6, j2 + 6], [13, j + 6, j2 + 6]]:
			b.tri(v[t[0]], v[t[1]], v[t[2]], ((b.v[v[t[0]]] as Vector3) + b.v[v[t[1]]] + b.v[v[t[2]]]) / 3.0 - mid)


# The turned shank: two collars under the bow, a swell, a plain length, a ring over the bit and a finial.
static func _shank(b, at: Callable, foot: float, long: float, k: int) -> void:
	var y1 := -long
	var bit := y1 + 0.0248
	var prof := [[foot + 0.0014, 0.0026], [foot - 0.0002, 0.0047], [foot - 0.0024, 0.0047], [foot - 0.0032, 0.0029], [foot - 0.0048, 0.0040], [foot - 0.0064, 0.0028]]
	if foot - bit > 0.022:
		prof.append([lerpf(foot - 0.006, bit, 0.4), 0.0040 if k % 3 != 1 else 0.0035])
	prof.append_array([[bit + 0.0016, 0.0027], [bit + 0.0002, 0.0038], [bit - 0.0016, 0.0038], [bit - 0.0024, 0.0028], [y1 + 0.0042, 0.0028], [y1 + 0.0028, 0.0035], [y1 + 0.0006, 0.0026], [y1, 0.0006]])
	var rings := []
	var u2 := []
	for q: Array in prof:
		var ring := []
		for j in 6:
			var g := TAU * j / 6.0
			ring.append(at.call(cos(g) * float(q[1]), q[0], sin(g) * float(q[1])))
		rings.append(ring)
		u2.append(Vector2(0, q[0]))
	b.group()
	b.cur_part = 5.0
	b.tube(rings, true, u2, true)


# The bit: a plate cut by its wards, `wide` out from the shank.
static func _bit(b, at: Callable, long: float, wards: Array, wide: float) -> void:
	b.cur_part = 6.0
	var xs := [0.0016, 0.0060, 0.0060 + (wide - 0.0060) * 0.36, 0.0060 + (wide - 0.0060) * 0.68, wide]
	# the rows' edges from the top down
	var ys := [-long + 0.0055 + 0.0172]
	for i in 7:
		ys.append(float(ys[i]) - (0.0016 if i % 2 == 1 else 0.0031))
	var solid := func(i: int, j: int) -> bool: return i >= 0 and i < 7 and j >= 0 and j < 4 and str(wards[i])[j] == "#"
	var o: Vector3 = at.call(0.0, 0.0, 0.0)
	var quad := func(p: Array, out: Vector3) -> void:
		b.group()
		var v := []
		for q: Vector3 in p:
			v.append(b.add(at.call(q.x, q.y, q.z), Vector2.ZERO, Vector2(q.x, q.y)))
		var d: Vector3 = (at.call(out.x, out.y, out.z) as Vector3) - o
		b.tri(v[0], v[1], v[2], d)
		b.tri(v[0], v[2], v[3], d)
	var z := 0.0019
	for i in 7:
		var t1: float = ys[i]
		var t0: float = ys[i + 1]
		# each unbroken run of metal: its two faces and its two ends
		var j := 0
		while j < 4:
			if not solid.call(i, j):
				j += 1
				continue
			var k := j
			while solid.call(i, k + 1):
				k += 1
			for sd: float in [1.0, -1.0]:
				quad.call([Vector3(xs[j], t0, z * sd), Vector3(xs[k + 1], t0, z * sd), Vector3(xs[k + 1], t1, z * sd), Vector3(xs[j], t1, z * sd)], Vector3(0, 0, sd))
				if sd > 0.0 or j > 0:
					var x: float = xs[k + 1] if sd > 0.0 else xs[j]
					quad.call([Vector3(x, t0, -z), Vector3(x, t1, -z), Vector3(x, t1, z), Vector3(x, t0, z)], Vector3(sd, 0, 0))
				# above and below, where there is no metal
				var m := j
				while m <= k:
					if solid.call(i - int(sd), m):
						m += 1
						continue
					var n := m
					while n < k and not solid.call(i - int(sd), n + 1):
						n += 1
					var y := t1 if sd > 0.0 else t0
					quad.call([Vector3(xs[m], y, -z), Vector3(xs[n + 1], y, -z), Vector3(xs[n + 1], y, z), Vector3(xs[m], y, z)], Vector3(0, sd, 0))
					m = n + 1
			j = k + 1


const KEYS := """
uniform vec3 dark; uniform vec3 up;
varying float own;                                            // each key's own number, 0..1
vec3 turn(vec3 v, vec3 ax, float a) { return v * cos(a) + cross(ax, v) * sin(a) + ax * dot(ax, v) * (1.0 - cos(a)); }
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	own = 0.0;
	if (pt > 2.5) {
		// the link swings on the rail, and the key on the link a moment later
		int k = int(vc.r * 16.0 + 0.5);
		own = rnd(ivec3(k, 3, 5));
		float o2 = rnd(ivec3(k, 8, 2));
		float a = 1.5707963 + TAU * float(k) / 11.0;
		vec3 rail = vec3(cos(a), 0.0, sin(a)) * 0.168;             // (R)
		vec3 side = normalize(vec3(-sin(a), 0.0, cos(a)) - up * dot(vec3(-sin(a), 0.0, cos(a)), up));
		vec3 out_ = cross(side, up);
		float w = 1.5 + 0.6 * own;
		float t1 = TIME * w + own * TAU;
		float t2 = TIME * (1.25 + 0.5 * o2) + o2 * TAU;
		float a1 = 0.05 * sin(t1) * (0.65 + 0.35 * sin(TIME * 0.31 + o2 * TAU));
		float a2 = 0.04 * sin(t2);
		vec3 v = VERTEX;
		vec3 n = NORMAL;
		if (pt > 3.5) {
			vec3 hook = rail - up * 0.0166;                          // (HANG)
			float b1 = 0.05 * sin(t1 - 0.5) * (0.65 + 0.35 * sin(TIME * 0.31 + o2 * TAU));
			float b2 = 0.035 * sin(t2 - 0.5);
			float b3 = 0.2 * sin(TIME * (0.42 + 0.2 * o2) + own * 9.0);
			v = turn(turn(turn(v - hook, up, b3), side, b2), out_, b1) + hook;
			n = turn(turn(turn(n, up, b3), side, b2), out_, b1);
		}
		VERTEX = turn(turn(v - rail, side, a2), out_, a1) + rail;
		NORMAL = turn(turn(n, side, a2), out_, a1);
	}
}
float cut(float d, float w, float e) { e = max(e, 0.00005); return (1.0 - smoothstep(w - e * 0.5, w + e, abs(d))) * clamp(2.2 * w / e, 0.25, 1.0); }
void fragment() {
	float gr = 0.0;
	float h = 0.0;
	float hi = 0.0;
	float x = UV2.x;
	float y = UV2.y;
	if (pt < 0.5) {
		// the thick rail: a garland of small leaves in pairs running out of every band, on its outside and its inside
		float along = (fract(UV.x * 11.0 - 0.25) - 0.5) * TAU * 0.168 / 11.0;     // from the link between two bands
		float ex = fwidth(UV.x) * TAU * 0.168;
		float g = fract(UV.y * 2.0 + 0.5) - 0.5;                    // 0 along the outside (and the inside)
		float eg = fwidth(UV.y) * 2.0;
		float s = abs(along) / 0.0062;
		float v = abs(g) / 0.2;
		float f = fract(s + v * 0.75);
		float leaf = sqrt(max(1.0 - pow(abs(2.0 * f - 1.0), 2.0), 0.0)) * smoothstep(1.0, 0.75, v) * smoothstep(0.02, 0.12, v);
		float on = step(v, 1.12) * step(0.0125, abs(along));
		float far = clamp(1.6 - ex / 0.0016, 0.0, 1.0);
		h = on * leaf * 0.0007 * far;
		gr = on * (1.0 - smoothstep(0.1, 0.5, leaf)) * 0.75 * mix(0.55, 1.0, far);
		hi = on * leaf * 0.35 * far;
		gr = max(gr, cut(abs(g) - 0.235, 0.012, eg));
		gr = max(gr, max(cut(abs(along) - 0.0115, 0.0004, ex), cut(abs(along) - 0.0098, 0.0004, ex)));
	} else if (pt < 1.5) {
		// the slim one: a twisted cord
		float tw = UV.x * 150.0 + UV.y * 2.0;
		float far = clamp(1.5 - fwidth(tw) * 2.0, 0.0, 1.0);
		float c1 = 0.5 + 0.5 * cos(tw * TAU);
		h = c1 * 0.0006 * far;
		gr = pow(abs(1.0 - c1), 2.0) * 0.7 * far + 0.15 * (1.0 - far);
	} else if (pt < 2.5) {
		// the bands: two lines at each edge and a row of lozenges between
		float s = UV2.x;
		float es = fwidth(s);
		gr = max(cut(abs(s) - 0.0044, 0.0003, es), cut(abs(s) - 0.0034, 0.0002, es));
		float q = (fract(UV.x * 10.0 + 0.5) - 0.5);
		float eq = fwidth(UV.x) * 10.0;
		float loz = abs(q) / 0.42 + abs(s) / 0.0029;
		float el = eq / 0.42 + es / 0.0029;
		gr = max(gr, cut(loz - 0.95, 0.09, el) * step(abs(s), 0.0032));
		hi = 0.6 * (1.0 - smoothstep(0.72 - el, 0.8 + el, loz));
		h = hi * 0.0006;
	} else if (pt > 4.5 && pt < 5.5) {
		// the shank: a pair of fine rings turned in it here and there
		float s = (fract(y / 0.0125) - 0.5) * 0.0125;
		gr = 0.55 * cut(abs(s) - 0.0006, 0.00022, fwidth(y));
	} else if (pt > 5.5) {
		// the bit: a line cut in from its edges, filed bright
		gr = 0.7 * cut(x - 0.0048, 0.0003, fwidth(x));
		hi = 0.3;
	}
	NORMAL = relief(VERTEX, NORMAL, h - gr * 0.0004);
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	float metal_ = floor(vc.g * 4.0 + 0.5);
	float old = n3(rp * 60.0) * 0.55 + n3(rp * 170.0) * 0.45;
	vec3 c = gilt(rr);
	vec3 stain = vec3(0.36, 0.2, 0.06);
	if (pt > 3.5 && metal_ > 1.5) {
		// dark brass, a breath of green in it
		c = metal(vec3(0.13, 0.08, 0.035), vec3(0.45, 0.29, 0.115), vec3(0.88, 0.7, 0.4), rr);
		stain = vec3(0.17, 0.24, 0.17);
	} else if (pt > 3.5 && metal_ > 0.5) {
		c = silver(rr);
		stain = vec3(0.24, 0.23, 0.26);
	}
	c = mix(c, stain, smoothstep(0.52, 0.3, old) * (pt > 3.5 ? 0.5 : 0.3));
	c = mix(c, min(c * 1.25, vec3(1.0)), hi);
	c = mix(c, pt > 3.5 && metal_ > 0.5 && metal_ < 1.5 ? vec3(0.1, 0.1, 0.13) : dark, gr * 0.8);
	// light sliding down each key now and then, and slowly round the rails
	float slide;
	if (pt > 2.5) {
		float s = fract(TIME * (0.07 + 0.04 * own) + own) * 0.3 - 0.06;
		slide = exp(-pow(abs((-y - x * 0.5 - s) / 0.0085), 2.0));
	} else {
		float d = abs(fract(UV.x * 2.0 - TIME * 0.045) - 0.5);
		slide = pt > 1.5 ? 0.0 : exp(-pow(d / 0.045, 2.0));
	}
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	c = mix(c, vec3(1.0, 0.97, 0.86), slide * (0.2 + 0.5 * face) * (1.0 - gr));
	ALBEDO = lin(c);
	METALLIC = 0.38 * (1.0 - gr);
	ROUGHNESS = mix(0.27, 0.45, smoothstep(0.52, 0.3, old));
	EMISSION = lin(c) * (0.12 + 0.3 * slide * (1.0 - gr));
}
"""
