# Smokestacks: two iron chimneys on each side of his head, a tall one with a pointed crown and a short one that comes out of the
# side of the head by an elbow. Riveted plates, brass bands, a ring of fire slots under each flared top, a pressure gauge (ticks
# only), a red valve wheel and a copper pipe behind. Coals glow inside, and a few soft puffs of smoke rise and fade.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_smokestack"
const CROWN_LABEL := "Smokestacks"

# each chimney: where its foot is, which way it stands, how high its lip is over the foot, how wide it is against the tall one
const TALL := [Vector3(0.0, 0.0, -0.004), Vector3(0.17, 1.0, -0.05), 0.206, 1.0]
const SHORT := [Vector3(0.0575, -0.018, 0.004), Vector3(0.27, 1.0, 0.0), 0.122, 0.74]

const STACKED := 0.95

enum { IRON, SLOTS, BRASS, INSIDE, COALS, DIAL, PAINT, COPPER }

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := C.pair("SmokestackHorns", hull, Vector3(0.50, 0.86, 0.02), 0.016, _horn, C.mat("smokestack", GLOWS + LOOK, {"rust": "#7a3a17", "soot": "#0b0a0b", "paint": "#b3201a"}))
	for h: Node3D in n.get_children():
		var side := 1.0 if h.name == "HornL" else -1.0
		var lights: MeshInstance3D = C.put(h, "Embers", _lights(side), C.glow_mat("smokestack_embers", "#ff8a26", "#ffc466", 0.22))
		lights.extra_cull_margin = 0.05
		var smoke: MeshInstance3D = C.put(h, "Smoke", _smoke(side), C.mat("smokestack_smoke", SMOKE, {"pale": "#c9c5c8", "deep": "#5f5b64", "ember": "#ff8a3a"},
				"cull_disabled, depth_draw_never, shadows_disabled, diffuse_lambert_wrap, specular_disabled"))
		smoke.extra_cull_margin = 0.3
		(smoke.material_override as ShaderMaterial).render_priority = 1
	return n


static func _horn(side: float) -> ArrayMesh:
	if not _cache.has(side):
		var b = C.bag()
		_stack(b, _frame(TALL), float(TALL[2]), 1.0, 18, true)
		_stack(b, _frame(SHORT), float(SHORT[2]), float(SHORT[3]), 14, false)
		_foot(b)
		_elbow(b)
		_gauge(b)
		_valve(b)
		_pipe(b)
		_mirror(b, side)
		_cache[side] = b.commit_rigid()
	return _cache[side]


# (built for his left side, mirrored for his right; the gauge's face is turned back so that it still reads the same way)
static func _mirror(b, side: float) -> void:
	if side > 0.0:
		return
	for i in b.v.size():
		b.v[i].x *= -1.0
		if roundi(b.part[i]) == DIAL:
			b.uv2[i].x *= -1.0
	for i in range(0, b.idx.size(), 3):
		var q: int = b.idx[i + 1]
		b.idx[i + 1] = b.idx[i + 2]
		b.idx[i + 2] = q


# A chimney's own frame: z up along it, y to the front.
static func _frame(s: Array) -> Transform3D:
	return _facing(s[0], (s[1] as Vector3).normalized(), Vector3.BACK)


static func _facing(at: Vector3, z: Vector3, up: Vector3) -> Transform3D:
	var y := (up - z * up.dot(z)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), at)


# ---------------- shapes ----------------

# Turned round f's z: `prof` rows of (out, along), its outside on the right hand as it goes up, every step a face of its own with
# crisp edges unless `soft`. UV.x round it, UV.y across the step; UV2 (out, along), and on a flat cap where on it, in meters.
static func _turned(b, f: Transform3D, prof: Array, sides: int, part: float, col := Color.BLACK, soft := false) -> void:
	b.group()
	for i in prof.size() - 1:
		var p: Vector2 = prof[i]
		var q: Vector2 = prof[i + 1]
		if not soft:
			b.group()
		b.paint(col, part)
		var cap := p.x == 0.0 or q.x == 0.0
		var o2 := Vector2(q.y - p.y, p.x - q.x)
		var v := []
		for j in sides + 1:
			var a := TAU * j / sides
			var d := Vector2(cos(a), sin(a))
			for e: Vector2 in [p, q]:
				v.append(b.add(f * Vector3(d.x * e.x, d.y * e.x, e.y), Vector2(float(j) / sides, 0.0 if e == p else 1.0), d * e.x if cap else e))
		for j in sides:
			var m := TAU * (j + 0.5) / sides
			var out: Vector3 = f.basis * Vector3(cos(m) * o2.x, sin(m) * o2.x, o2.y)
			if p.x > 0.0:
				b.tri(v[j * 2], v[j * 2 + 2], v[j * 2 + 1], out)
			if q.x > 0.0:
				b.tri(v[j * 2 + 2], v[j * 2 + 3], v[j * 2 + 1], out)


# A brass band round a chimney: rounded, with a line of its own.
static func _band(b, f: Transform3D, r: float, h0: float, h1: float, sides: int) -> void:
	var m := (h1 - h0) * 0.22
	_turned(b, f, [Vector2(r - 0.0030, h0), Vector2(r - 0.0004, h0), Vector2(r + 0.0010, h0 + m), Vector2(r + 0.0010, h1 - m), Vector2(r - 0.0004, h1), Vector2(r - 0.0030, h1)], sides, BRASS, Color(0.3, 0, 0), true)


# One chimney, `long` from its foot to its lip, k as wide as the tall one.
static func _stack(b, f: Transform3D, long: float, k: float, sides: int, tall: bool) -> void:
	var top := long - 0.066 * k
	# the plates, each course set into the one below it. Color: r a number of its own, g how sooty it gets toward its top
	var n := 3 if tall else 2
	var from := 0.004 if tall else 0.012
	for i in n:
		var h0 := lerpf(from, top, i / float(n))
		var h1 := lerpf(from, top, (i + 1.0) / n)
		var r := (0.0262 - 0.0015 * i) * k
		_turned(b, f, [Vector2(r, h0 - 0.001), Vector2(r - 0.0005, h1), Vector2(r - 0.0024, h1 + 0.0004)], sides, IRON, Color(0.2 + 0.23 * i + (0.1 if tall else 0.0), 0.12 * i, 0.0))
	# the neck: a ring of slots with the fire behind them, a brass band under and over it
	var r1 := 0.0236 * k
	_turned(b, f, [Vector2(r1 - 0.0036, top), Vector2(r1 - 0.0036, top + 0.0215 * k)], sides, SLOTS, Color(1.0 if tall else 0.0, 0, 0))
	_band(b, f, r1 + 0.0022, top - 0.0055 * k, top + 0.0025 * k, sides)
	_band(b, f, r1 + 0.0014, top + 0.0170 * k, top + 0.0240 * k, sides)
	# the flare, its rolled brass lip, and down again inside to the coals
	var z := top + 0.023 * k
	var end := long
	var bell := []
	for q: Vector2 in ([Vector2(0.0212, 0.0), Vector2(0.0222, 0.18), Vector2(0.0250, 0.42), Vector2(0.0302, 0.70), Vector2(0.0372, 0.96)] if tall
			else [Vector2(0.0212, 0.0), Vector2(0.0224, 0.12), Vector2(0.0292, 0.52), Vector2(0.0372, 0.96)]):
		bell.append(Vector2(q.x * k, lerpf(z, end, q.y)))
	_turned(b, f, bell, sides, IRON, Color(0.85, 0.8, 1.0), true)
	_turned(b, f, [Vector2(0.0366 * k, end - 0.0030 * k), Vector2(0.0390 * k, end - 0.0026 * k), Vector2(0.0400 * k, end), Vector2(0.0390 * k, end + 0.0026 * k), Vector2(0.0366 * k, end + 0.0030 * k), Vector2(0.0350 * k, end + 0.0010 * k)],
			sides, BRASS, Color(0.8, 0, 0), true)
	var deep := z + 0.004 * k
	_turned(b, f, [Vector2(0.0356 * k, end + 0.0014 * k), Vector2(0.0282 * k, lerpf(z, end, 0.62)), Vector2(0.0216 * k, lerpf(z, end, 0.30)), Vector2(0.0196 * k, deep)], sides, INSIDE, Color.BLACK, true)
	_turned(b, f, [Vector2(0.0200 * k, deep), Vector2(0.0110 * k, deep + 0.0035 * k), Vector2(0.0, deep + 0.0050 * k)], sides, COALS, Color.BLACK, true)
	if tall:
		_points(b, f, end)


# The tall one's crown: nine iron points standing on its lip, leaning out with the flare.
static func _points(b, f: Transform3D, h: float) -> void:
	for i in 9:
		var a := TAU * (i + 0.5) / 9.0
		var d := Vector3(cos(a), sin(a), 0)
		var s := Vector3(-sin(a), cos(a), 0)
		var up := (Vector3(0, 0, 1) + d * 0.42).normalized()
		var thick := (d - up * d.dot(up)).normalized() * 0.0013
		var at := d * 0.0376 + Vector3(0, 0, h)
		# half its outline, up from the lip: a neck, two shoulders, a point
		var half := [Vector2(0.0066, 0.0), Vector2(0.0050, 0.0062), Vector2(0.0066, 0.0092), Vector2(0.0, 0.0205)]
		var rim := []
		for q: Vector2 in half:
			rim.append(q)
		for k in range(2, -1, -1):
			rim.append(Vector2(-half[k].x, half[k].y))
		for face: float in [1.0, -1.0]:
			b.group()
			b.paint(Color(0.6, 0.62, 0.5), IRON)
			var v := []
			for q: Vector2 in rim:
				v.append(b.add(f * (at + s * q.x + up * q.y + thick * face), Vector2(0.5, 0.5), Vector2(q.x, q.y)))
			for t: Array in [[0, 1, 5], [0, 5, 6], [1, 2, 4], [1, 4, 5], [2, 3, 4]]:
				b.tri(v[t[0]], v[t[1]], v[t[2]], f.basis * (thick * face))
		for k in rim.size() - 1:
			var p: Vector2 = rim[k]
			var q: Vector2 = rim[k + 1]
			b.group()
			b.paint(Color(0.6, 0.4, 0.75), IRON)
			var v := []
			for e: Array in [[p, 1.0], [q, 1.0], [q, -1.0], [p, -1.0]]:
				v.append(b.add(f * (at + s * (e[0] as Vector2).x + up * (e[0] as Vector2).y + thick * float(e[1])), Vector2(0.5, 0.5), e[0]))
			var out := f.basis * (s * (q.y - p.y) - up * (q.x - p.x))
			b.tri(v[0], v[1], v[2], out)
			b.tri(v[0], v[2], v[3], out)


# The tall one's foot: a bolted skirt that goes down into the head.
static func _foot(b) -> void:
	var f := _frame(TALL)
	_turned(b, f, [Vector2(0.0440, -0.034), Vector2(0.0405, -0.010), Vector2(0.0350, 0.003), Vector2(0.0290, 0.0100), Vector2(0.0275, 0.0130), Vector2(0.0245, 0.0132)], 18, IRON, Color(0.5, 0.0, 0.25), true)
	_band(b, f, 0.0288, 0.0125, 0.0205, 18)


# The short one's elbow: out of the side of the head and up, a bolted collar where it meets the chimney.
static func _elbow(b) -> void:
	var f := _frame(SHORT)
	var up := f.basis.z
	var foot := f.origin
	C.stem(b, [foot + Vector3(-0.060, -0.030, 0), foot + Vector3(-0.034, -0.030, 0), foot + Vector3(-0.012, -0.0225, 0) , foot + up * -0.004, foot + up * 0.016], 11, 15,
			func(_t: float) -> float: return 0.0186, Color(0.35, 0.0, 1.0), IRON)
	var g := f
	_turned(b, g, [Vector2(0.017, 0.0025), Vector2(0.0245, 0.0025), Vector2(0.0252, 0.0035), Vector2(0.0252, 0.0066), Vector2(0.0245, 0.0076), Vector2(0.0180, 0.0076)], 14, IRON, Color(0.75, 0.0, 0.25))
	_turned(b, g, [Vector2(0.0180, 0.0080), Vector2(0.0245, 0.0080), Vector2(0.0252, 0.0090), Vector2(0.0252, 0.0121), Vector2(0.0245, 0.0131), Vector2(0.0180, 0.0131)], 14, IRON, Color(0.15, 0.0, 0.25))
	# its bolts, right through both plates
	for i in 7:
		var a := TAU * (i + 0.25) / 7.0
		var t := g * Transform3D(Basis(), Vector3(cos(a) * 0.0222, sin(a) * 0.0222, 0))
		_turned(b, t, [Vector2(0.0022, 0.0125), Vector2(0.0022, 0.0156), Vector2(0.0, 0.0160)], 6, BRASS, Color(0.55, 0, 0))


# The gauge on the tall one's front, on a short brass neck. Its face is drawn in the shader, needle and all.
static func _gauge(b) -> void:
	var f := _frame(TALL)
	var at := f * Vector3(0, 0, 0.083)
	var g := _facing(at, Vector3(0.24, 0.16, 1.0).normalized(), f.basis.z)
	_turned(b, g, [Vector2(0.0052, 0.018), Vector2(0.0052, 0.0290), Vector2(0.0130, 0.0302), Vector2(0.0168, 0.0322), Vector2(0.0172, 0.0385)], 16, BRASS, Color(0.4, 0, 0), true)
	_turned(b, g, [Vector2(0.0172, 0.0385), Vector2(0.0166, 0.0408), Vector2(0.0150, 0.0412), Vector2(0.0143, 0.0398), Vector2(0.0143, 0.0385)], 16, BRASS, Color(0.9, 0, 0), true)
	_turned(b, g, [Vector2(0.0145, 0.0388), Vector2(0.0, 0.0388)], 16, DIAL)


# The valve on the short one, outward and to the front: a red wheel with five spokes on a brass gland.
static func _valve(b) -> void:
	var f := _frame(SHORT)
	var g := _facing(f * Vector3(0, 0, 0.030), Vector3(0.62, -0.05, 0.8).normalized(), f.basis.z)
	_turned(b, g, [Vector2(0.0078, 0.012), Vector2(0.0078, 0.0225), Vector2(0.0066, 0.0240), Vector2(0.0040, 0.0244), Vector2(0.0036, 0.0290)], 8, BRASS, Color(0.35, 0, 0))
	_turned(b, g, [Vector2(0.0018, 0.0285), Vector2(0.0018, 0.0375), Vector2(0.0, 0.0380)], 6, BRASS, Color(0.7, 0, 0))
	_turned(b, g, [Vector2(0.0040, 0.0305), Vector2(0.0046, 0.0320), Vector2(0.0046, 0.0345), Vector2(0.0030, 0.0360), Vector2(0.0015, 0.0360)], 8, PAINT, Color.BLACK, true)
	var rows := []
	for i in 6:
		var a := TAU * i / 5.0
		rows.append(Vector2(0.0142 + cos(a) * 0.0024, 0.0330 - sin(a) * 0.0024))
	rows.reverse()
	_turned(b, g, rows, 18, PAINT, Color.BLACK, true)
	for i in 5:
		var a := TAU * (i + 0.3) / 5.0
		var d := Vector3(cos(a), sin(a), 0)
		var s := Vector3(-sin(a), cos(a), 0)
		var rings := []
		for q: Vector2 in [Vector2(0.0030, 0.0017), Vector2(0.0132, 0.0013)]:
			var ring := []
			for j in 4:
				ring.append(g * (d * q.x + s * cos(TAU * j / 4.0) * q.y * 1.3 + Vector3(0, 0, 0.0332 + sin(TAU * j / 4.0) * q.y)))
			rings.append(ring)
		b.group()
		b.paint(Color.BLACK, PAINT)
		b.tube(rings, false)


# A copper pipe behind: out of the short one, across, and up the tall one's back into its neck, held by two clips.
static func _pipe(b) -> void:
	var t := _frame(TALL)
	var s := _frame(SHORT)
	# (its two bends are drawn as quarter circles, or the pipe pinches in them)
	var pts := [s * Vector3(0.0, -0.012, 0.036), s * Vector3(0.0, -0.024, 0.036)]
	var to := (t * Vector3(0.0, -0.0345, 0.052) - s * Vector3(0.0, -0.036, 0.036)).normalized()
	var back := -s.basis.y
	var knee := s * Vector3(0.0, -0.026, 0.036)
	for i in range(1, 4):
		var g := PI * 0.5 * i / 3.0
		pts.append(knee + (back * sin(g) + to * (1.0 - cos(g))) * 0.0125)
	var foot := t * Vector3(0.0, -0.0345, 0.058)
	var up := t.basis.z
	for i in 4:
		var g := PI * 0.5 * i / 3.0
		pts.append(foot - to * 0.0125 * (1.0 - sin(g)) + up * 0.0125 * (1.0 - cos(g)))
	pts.append_array([t * Vector3(0.0, -0.0335, 0.092), t * Vector3(0.0, -0.0320, 0.114), t * Vector3(0.0, -0.0275, 0.126), t * Vector3(0.0, -0.0170, 0.132)])
	var path: Array = C.stem(b, pts, 34, 7, func(_t: float) -> float: return 0.0046, Color.BLACK, COPPER)
	for q: float in [0.09, 0.42, 0.74]:
		C.cuff(b, path, q, q + 0.05, 0.0017, 7, func(_t: float) -> float: return 0.0046, Color(0.6, 0, 0), BRASS)


# ---------------- light and smoke ----------------

static func _lip(s: Array) -> Vector3:
	return _frame(s) * Vector3(0, 0, s[2])


static func _lights(side: float) -> ArrayMesh:
	var key := "lights%d" % int(side)
	if not _cache.has(key):
		var b = C.bag()
		for s: Array in [TALL, SHORT]:
			var f := _frame(s)
			var k: float = s[3]
			var ph := 0.1 if s == TALL else 0.55
			C.glow(b, f * Vector3(0, 0, float(s[2]) - 0.004), 0.046 * k, ph, 0.62)
			C.glow(b, f * Vector3(0, 0, float(s[2]) - 0.056 * k), 0.046 * k, ph, 0.5)
		_mirror(b, side)
		_cache[key] = b.commit_rigid()
	return _cache[key]


# The puffs: squares that always face the viewer, carried up from their chimney's lip by the shader. At rest they stand one over the
# other, so that the mesh's own box has room for the smoke. UV2: how wide one gets, how far it rises. Color: r when in the round
# it starts, g a number of its own, b which chimney.
static func _smoke(side: float) -> ArrayMesh:
	var key := "smoke%d" % int(side)
	if not _cache.has(key):
		var b = C.bag()
		for s: Array in [TALL, SHORT]:
			var n := 5 if s == TALL else 4
			var k: float = s[3]
			for i in n:
				b.group()
				var when := roundf((i + 0.12 * K.hash1(i * 3.1 + k)) / n * 255.0) / 255.0
				b.paint(Color(when, K.hash1(i * 5.3 + k * 7.0 + side), 0.0 if s == TALL else 1.0), 0.0)
				var v := []
				for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
					v.append(b.add(_lip(s) + Vector3(0, when * STACKED * 0.112 * k, 0), c, Vector2(0.046 * k, 0.112 * k)))
				b.idx.append_array([v[0], v[1], v[2], v[0], v[2], v[3]])
		_mirror(b, side)
		_cache[key] = b.commit_rigid()
	return _cache[key]


# ---------------- shaders ----------------

const GLOWS := """
// how bright the coals are: slow breaths, the chimneys not quite together
// (every period here goes evenly into the hour after which TIME starts over)
float breath(float ph) { return 0.78 + 0.16 * sin(TIME * TAU / 8.0 + ph) + 0.06 * sin(TIME * TAU / 15.0 + ph * 2.7); }
"""

const LOOK := """
uniform vec3 rust; uniform vec3 soot; uniform vec3 paint;
varying mat3 to_view;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	to_view = mat3(MODELVIEW_MATRIX) / length(MODELVIEW_MATRIX[0].xyz);
}
// how a surface tilts under fine bumps: the slope of the noise in the crown's own space (from the screen's pixels it breaks into squares)
vec3 slope(vec3 p) {
	float a = n3(p);
	return vec3(n3(p + vec3(0.4, 0.0, 0.0)) - a, n3(p + vec3(0.0, 0.4, 0.0)) - a, n3(p + vec3(0.0, 0.0, 0.4)) - a) * 2.5;
}
vec3 tilt(vec3 n, vec3 g) { return normalize(n - g + n * dot(g, n)); }
float cut(float d, float w, float e) { e = max(e, 0.00004); return (1.0 - smoothstep(w - e * 0.5, w + e, abs(d))) * clamp(2.2 * w / e, 0.25, 1.0); }
// which way a number climbs over the surface: bumps are given as slopes along this, so that they stay smooth from near and far
vec3 climb(vec3 vtx, vec3 nrm, float f) {
	vec3 px = dFdx(vtx);
	vec3 py = dFdy(vtx);
	vec3 r1 = cross(py, nrm);
	vec3 r2 = cross(nrm, px);
	float det = dot(px, r1);
	return (dFdx(f) * r1 + dFdy(f) * r2) * sign(det) / max(abs(det), 1e-12);
}
// a rivet's round head, r across, at q from its middle: xy its slope, z how much of it is here, w the dark round its foot
vec4 rivet(vec2 q, float r) {
	float d = length(q) / r;
	float on = smoothstep(1.05, 0.9, d);
	return vec4(-q / r * 1.15 * on, on, smoothstep(1.75, 1.0, d) * (1.0 - on));
}
void fragment() {
	float px = length(fwidth(rp));
	float near = clamp(1.6 - px / 0.0016, 0.0, 1.0);
	float n1 = n3(rp * 75.0);
	float n2 = n3(rp * 240.0 + 4.0);
	float n4 = n3(rp * 640.0 + 9.0);
	int part = int(pt + 0.5);
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	vec3 c;
	if (part == 0) {
		// iron plate. vc.b: 0 a course of the chimney, a quarter a flange, a half the crown's points, 1 the elbow and the flare
		float u = UV.x;
		float h = UV2.y;
		float r = UV2.x;
		vec4 rv = vec4(0.0);
		float seam = 0.0;
		bool course = vc.b < 0.1;
		if (course) {
			// a row of rivets along its foot and its top, and up one seam
			float n = r > 0.0215 ? 18.0 : 14.0;
			float a = (fract(u * n) - 0.5) * TAU * r / n;
			float len = max(fwidth(h) / max(fwidth(UV.y), 1e-6), 0.001);           // (how tall this course is)
			float lo = UV.y * len;
			float hi = (1.0 - UV.y) * len;
			rv = rivet(vec2(a, lo - 0.0052), 0.0019);
			vec4 r2 = rivet(vec2(a, 0.0048 - hi), 0.0019);
			rv = lo < hi ? rv : r2;
			float up = (fract(u - vc.r * 1.7 + 0.5) - 0.5) * TAU * r;
			float row = (fract(lo / 0.0072 + 0.5) - 0.5) * 0.0072;
			vec4 r3 = rivet(vec2(up - 0.0032, row), 0.0017) * step(0.0085, lo) * step(0.0085, hi);
			rv = rv.z + rv.w > r3.z + r3.w ? rv : r3;
			seam = cut(up, 0.00045, fwidth(u) * TAU * r) * step(0.0005, lo);
			seam = max(seam, 0.8 * smoothstep(0.0012, 0.0, lo));
		} else if (vc.b < 0.3 && r > 0.030) {
			// the foot: big bolts round the skirt
			float a = (fract(u * 11.0) - 0.5) * TAU * r / 11.0;
			rv = rivet(vec2(a, (h - 0.0010) * 1.25), 0.0031);
		}
		rv *= near;
		vec3 gu = climb(VERTEX, NORMAL, u * TAU * max(r, 0.01));
		vec3 gh = climb(VERTEX, NORMAL, h);
		if (rv.z > 0.0) NORMAL = normalize(NORMAL - gu * rv.x - gh * rv.y);
		// hammered a little uneven, and pitted
		NORMAL = tilt(NORMAL, to_view * (slope(rp * 62.0) * 0.15 + slope(rp * 210.0) * 0.15 * near + slope(rp * 520.0) * 0.08 * near) * (1.0 - rv.z));
		rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c = metal(vec3(0.070, 0.070, 0.084), vec3(0.245, 0.248, 0.280), vec3(0.72, 0.75, 0.82), rr);
		c *= 0.80 + 0.30 * n1 + 0.22 * (vc.r - 0.4);
		if (vc.b > 0.2 && vc.b < 0.3) c = mix(c, vec3(0.11, 0.11, 0.125) * (0.7 + 0.6 * n1), r > 0.0262 ? 0.62 : 0.15);
		// rust: from under the rivets and the seams, running down
		float run = n3(vec3(rp.x * 330.0, rp.y * 28.0, rp.z * 330.0));
		float ru = smoothstep(0.54, 0.80, n1 * 0.42 + n2 * 0.28 + run * 0.30 + 0.16 * rv.w + 0.12 * seam);
		vec3 rc = mix(rust * 0.6, rust * 1.35, n4 * 0.6 + n2 * 0.4);
		c = mix(c, rc, ru * 0.72 * (1.0 - 0.7 * rv.z));
		c = mix(c, vec3(0.74, 0.76, 0.82), rv.z * 0.22 + (vc.b > 0.6 && vc.b < 0.9 ? 0.35 : 0.0) * smoothstep(0.3, 0.6, n2));
		c *= 1.0 - 0.60 * clamp(rv.w + seam, 0.0, 1.0);
		// soot toward the top
		float so = vc.g;
		if (vc.b > 0.9 && vc.g > 0.5) so = mix(0.35, 0.95, UV.y);
		so *= smoothstep(0.15, 0.6, n1 * 0.5 + run * 0.5 + so * 0.35);
		c = mix(c, soot, so * 0.72);
		ALBEDO = lin(c);
		METALLIC = 0.36 * (1.0 - ru) * (1.0 - so);
		ROUGHNESS = mix(mix(0.40, 0.72, ru), 0.85, so);
		SPECULAR = 0.5 * (1.0 - 0.7 * so);
		if (vc.b > 0.2 && vc.b < 0.3 && r > 0.0262) { METALLIC = 0.0; ROUGHNESS = 0.7; SPECULAR = 0.25; }
		EMISSION = lin(c) * 0.07;
	} else if (part == 1) {
		// the neck: slots with the fire behind them
		float n = vc.r > 0.5 ? 10.0 : 8.0;
		float a = (fract(UV.x * n) - 0.5) * TAU * UV2.x / n;
		float len = vc.r > 0.5 ? 0.0215 : 0.0159;
		float y = (UV.y - 0.46) * len;
		float w = vc.r > 0.5 ? 0.0033 : 0.0028;
		float tall_ = vc.r > 0.5 ? 0.0032 : 0.0020;
		float d = length(vec2(a, max(abs(y) - tall_, 0.0))) - w;
		float e = fwidth(d);
		float open = 1.0 - smoothstep(-e, e, d);
		float lip = smoothstep(0.0011, 0.0003, d) * (1.0 - open);
		c = metal(vec3(0.05), vec3(0.17, 0.165, 0.18), vec3(0.5, 0.5, 0.54), rr) * (0.7 + 0.5 * n1);
		c = mix(c, vec3(0.95, 0.42, 0.12), lip * 0.55);
		float b0 = breath(vc.r > 0.5 ? 0.6 : 3.4);
		float coal = n3(vec3(rp.xz * 320.0, rp.y * 240.0 - TIME * 0.35)) * 0.6 + n3(vec3(rp.xz * 700.0, rp.y * 600.0 - TIME * 0.5)) * 0.4;
		vec3 fire = mix(vec3(0.95, 0.20, 0.02), vec3(1.0, 0.72, 0.20), smoothstep(0.32, 0.68, coal - 0.5 * y / tall_ * 0.35 + (b0 - 0.78)));
		ALBEDO = lin(mix(c, fire * 0.5, open));
		METALLIC = 0.0;
		ROUGHNESS = 0.7;
		EMISSION = lin(fire) * open * (0.75 + 0.75 * b0) + lin(vec3(1.0, 0.35, 0.06)) * lip * 0.35 * b0;
	} else if (part == 2 || part == 7) {
		// brass bands and fittings, the copper pipe
		bool cu = part == 7;
		NORMAL = tilt(NORMAL, to_view * slope(rp * 130.0) * 0.10 * near);
		rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c = cu ? metal(vec3(0.24, 0.075, 0.035), vec3(0.74, 0.34, 0.18), vec3(1.0, 0.76, 0.58), rr) : metal(vec3(0.29, 0.165, 0.045), vec3(0.79, 0.54, 0.18), vec3(1.0, 0.90, 0.56), rr);
		float old = smoothstep(0.60, 0.34, n1 * 0.6 + n2 * 0.4);
		c = mix(c, cu ? vec3(0.16, 0.34, 0.27) : vec3(0.25, 0.17, 0.07), old * (cu ? 0.45 : 0.5));
		c = mix(c, soot, (vc.r > 0.75 && vc.r < 0.85 ? 0.45 : 0.0) * smoothstep(0.35, 0.65, n1 * 0.6 + n2 * 0.4));
		ALBEDO = lin(c);
		METALLIC = 0.36;
		ROUGHNESS = mix(0.30, 0.5, old);
		EMISSION = lin(c) * 0.12;
	} else if (part == 3) {
		// inside the flare: soot, lit from below
		float deep = smoothstep(0.0, 1.0, (0.0365 - UV2.x) / 0.0165);
		c = soot * (1.0 + 1.5 * n2);
		vec3 lit = mix(vec3(0.62, 0.10, 0.02), vec3(1.0, 0.55, 0.12), deep);
		ALBEDO = lin(c);
		ROUGHNESS = 0.95;
		SPECULAR = 0.1;
		EMISSION = lin(lit) * (0.06 + 1.0 * deep * deep) * (0.45 + 0.6 * n1 + 0.5 * n2) * breath(0.6);
	} else if (part == 4) {
		// the coals: dark lumps, bright between
		vec2 q = rp.xz * 210.0;
		ivec2 i = ivec2(floor(q));
		float d1 = 9.0;
		float d2 = 9.0;
		for (int k = 0; k < 9; k++) {
			ivec2 o = i + ivec2(k % 3 - 1, k / 3 - 1);
			float d = distance(vec2(o) + 0.5 + (vec2(rnd(ivec3(o, 3)), rnd(ivec3(o, 11))) - 0.5) * 0.7, q);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
		float gap = smoothstep(0.42, 0.05, d2 - d1);
		vec3 fire = mix(vec3(0.70, 0.10, 0.01), vec3(1.0, 0.72, 0.22), gap);
		ALBEDO = lin(vec3(0.05, 0.03, 0.03));
		ROUGHNESS = 0.9;
		EMISSION = lin(fire) * (0.45 + 1.2 * gap) * breath(0.6);
	} else if (part == 5) {
		// the gauge's face: ticks, a red stretch at the end, and a needle that wavers
		vec2 q = UV2 / 0.0143;
		float e = fwidth(q.x) + fwidth(q.y);
		float r = length(q);
		float a = atan(q.x, q.y);                                        // 0 up, clockwise
		c = mix(vec3(0.93, 0.89, 0.78), vec3(0.80, 0.70, 0.50), smoothstep(0.55, 1.0, r) * 0.6 + 0.25 * smoothstep(0.45, 0.7, n1));
		float span = 2.2;
		float in_ = step(abs(a), span + 0.03);
		float t1 = (fract((a + span) / (2.0 * span) * 8.0 + 0.5) - 0.5) / 8.0 * 2.0 * span * r;
		float t2 = (fract((a + span) / (2.0 * span) * 40.0 + 0.5) - 0.5) / 40.0 * 2.0 * span * r;
		vec3 ink = vec3(0.10, 0.08, 0.07);
		float red = smoothstep(-e, e, a - 1.25) * in_ * smoothstep(e, -e, abs(r - 0.79) - 0.075);
		c = mix(c, vec3(0.76, 0.10, 0.06), red);
		c = mix(c, ink, cut(t1, 0.036, e) * in_ * step(0.60, r) * step(r, 0.88));
		c = mix(c, ink, cut(t2, 0.014, e) * in_ * step(0.72, r) * step(r, 0.88) * near);
		float to = 0.55 + 0.22 * sin(TIME * TAU / 9.0) + 0.10 * sin(TIME * TAU / 4.0) + 0.05 * sin(TIME * TAU / 2.5 + 1.0);
		vec2 dir = vec2(sin(to), cos(to));
		float along = dot(q, dir);
		float off = dot(q, vec2(dir.y, -dir.x));
		float nd = max(abs(off) - mix(0.070, 0.018, clamp(along / 0.74, 0.0, 1.0)), max(along - 0.74, -along - 0.26));
		vec2 q2 = q + vec2(-0.05, 0.05);
		float o2 = dot(q2, vec2(dir.y, -dir.x));
		float al2 = dot(q2, dir);
		c *= 1.0 - 0.35 * smoothstep(0.08, -0.02, max(abs(o2) - 0.05, max(al2 - 0.74, -al2 - 0.26)));
		c = mix(c, vec3(0.06, 0.05, 0.06), smoothstep(e * 0.6, -e * 0.6, nd));
		c = mix(c, vec3(0.70, 0.48, 0.16), smoothstep(0.13 + e * 0.5, 0.13 - e * 0.5, r));
		c *= mix(0.55, 1.0, smoothstep(1.0, 0.88, r));
		// the glass over it
		c = mix(c, vec3(0.90, 0.95, 1.0), 0.40 * smoothstep(0.03, 0.0, abs(q.x * 0.7 + q.y * 0.7 - 0.52) - 0.10) * smoothstep(0.96, 0.80, r) * smoothstep(-0.2, 0.7, rr.y + 0.4));
		ALBEDO = lin(c) * 0.9;
		ROUGHNESS = 0.3;
		EMISSION = lin(c) * 0.16;
	} else {
		// red paint, chipped down to the iron
		float chip = smoothstep(0.63, 0.69, n2 * 0.6 + n4 * 0.4);
		c = paint * (0.75 + 0.4 * n1);
		c += vec3(0.55, 0.38, 0.36) * smoothstep(0.55, 0.85, rr.y) * 0.5;
		c = mix(c, vec3(0.22, 0.20, 0.21), chip);
		ALBEDO = lin(c);
		ROUGHNESS = mix(0.34, 0.6, chip);
		EMISSION = lin(c) * 0.09;
	}
}
"""

const SMOKE := """
uniform vec3 pale; uniform vec3 deep; uniform vec3 ember;
varying float age; varying float over; varying float ang;
void vertex() {
	rp = CUSTOM0.xyz;
	vc = COLOR.rgb;
	float sd = sign(rp.x);
	// up out of the chimney, slower as it goes, wider, leaning a little away from him
	float t = fract(TIME * (vc.b > 0.5 ? 0.13 : 0.11) + vc.r);
	age = t;
	float rise = (1.0 - pow(1.0 - t, 1.5)) * UV2.y;
	float size = UV2.x * (0.42 + 0.78 * sqrt(t));
	vec3 lip = VERTEX - vec3(0.0, vc.r * 0.95 * UV2.y, 0.0);                // (STACKED)
	vec3 at = lip + vec3(0.0, rise + 0.004, 0.0);
	at.x += sd * (0.020 * t * t + 0.0055 * sin(t * 6.0 + vc.g * TAU) * t);
	at.z += -0.016 * t * t + 0.0055 * cos(t * 5.0 + vc.g * 11.0) * t;
	mat3 inv = inverse(mat3(MODEL_MATRIX));
	vec3 right = normalize(inv * INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(inv * INV_VIEW_MATRIX[1].xyz);
	vec3 p = at + (right * (UV.x - 0.5) + up * (UV.y - 0.5)) * 2.0 * size;
	over = (p.y - lip.y) / UV2.x;
	ang = (vc.g - 0.5) * 1.6 + (vc.g > 0.5 ? 0.5 : -0.5) * t;
	VERTEX = p;
	NORMAL = normalize(inv * INV_VIEW_MATRIX[2].xyz);
}
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	vec2 s = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * q;
	// a puff: round lumps heaped together, each lit as the ball it is, their edges eaten by slow noise
	float seed = vc.g * 60.0;
	float n = n3(vec3(s * 2.1, seed + age * 1.3)) * 0.65 + n3(vec3(s * 4.6, seed * 2.0 - age * 1.8)) * 0.35;
	vec2 w = s + (vec2(n3(vec3(s * 3.0, seed + 9.0)), n3(vec3(s * 3.0, seed + 19.0))) - 0.5) * 0.38;
	float d = 9.0;
	vec3 ball = vec3(0.0);
	float sum = 0.0;
	for (int k = 0; k < 6; k++) {
		float f = float(k);
		float a = f * 1.2566 + seed;
		float r = k == 5 ? 0.46 : 0.29 + 0.13 * fract(seed * 3.7 + f * 0.37);
		vec2 c = k == 5 ? vec2(0.0) : vec2(cos(a), sin(a)) * (0.40 + 0.10 * fract(seed * 1.9 + f * 0.61));
		vec2 to = (w - c) / r;
		float dk = (length(to) - 1.0) * r;
		d = min(d, dk);
		float near = exp(-dk * 9.0);
		ball += vec3(to, sqrt(max(1.0 - dot(to, to), 0.02))) * near;
		sum += near;
	}
	ball = normalize(ball / sum);
	ball.xy = mat2(vec2(cos(ang), -sin(ang)), vec2(sin(ang), cos(ang))) * ball.xy;
	d += (n - 0.5) * 0.60;
	float a = smoothstep(0.10, -0.30, d);
	a *= smoothstep(1.0, 0.82, length(q));
	// it comes out of nothing at the lip and thins to nothing at the top
	a *= smoothstep(0.0, 0.18, age) * smoothstep(1.0, 0.45, age) * smoothstep(-0.05, 0.45, over);
	vec3 nv = normalize(ball + vec3(q * 0.9, 0.55));
	NORMAL = nv;
	vec3 nw = (INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz;
	vec3 c = mix(deep, pale, clamp(0.46 + 0.50 * nw.y + (n - 0.5) * 0.7, 0.0, 1.0));
	// the fire's light on it, only close over the lip
	float glow = exp(-max(over, 0.0) / 0.42) * smoothstep(0.7, -0.5, nw.y);
	ALBEDO = lin(mix(c, ember, 0.30 * glow));
	ROUGHNESS = 1.0;
	EMISSION = lin(ember) * glow * 0.40 + lin(c) * 0.06;
	ALPHA = clamp(a * 0.60, 0.0, 1.0);
}
"""
