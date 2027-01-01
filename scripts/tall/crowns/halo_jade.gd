# Carved jade: a fat ring of polished green jade with clouds and leaves carved round it in low relief on a winding stem,
# milky in places and deep green in others, with pale veins, and a slow light moving about inside it. Engraved gold clasps
# sit over its five joints, and at the sides two silk tassels hang on cords, a jade bead and a gold one on each.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_jade"
const CROWN_LABEL := "Carved Jade"

const R := 0.154
const T := 0.0255              # the jade's thickness (radius of its section)
const TILT := -0.2
const SIDE := 0.33             # how far behind his ears the tassels hang (radians)

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("JadeHalo", hull, 0.100, TILT)
	var sway := "const vec3 HANG[2] = { vec3%s, vec3%s };\n" % [_hook(0), _hook(1)] + SWAY
	C.put(h[1], "Jade", _mesh("jade"), C.mat("jade", sway + JADE, {"deep": "#065029", "green": "#138049", "milky": "#93dba6", "vein": "#e6f6dc", "lit": "#7dff9e"})).extra_cull_margin = 0.02
	C.put(h[1], "Gold", _mesh("gold"), C.mat("jade_gold", sway + GOLD, {"dark": "#33200a", "cord": "#d8a02c", "silk": "#0e8a49", "sheen": "#8ff0ab", "shade": "#04381f"})).extra_cull_margin = 0.02
	return h[0]


# Which way is down for something hanging from the leaning ring.
static func _down() -> Vector3:
	return Basis(Vector3.RIGHT, -TILT) * Vector3.DOWN


# A point on the jade: ph round the ring, a round its section (0 outside, a quarter turn the top), `out` proud of it.
static func _at(ph: float, a: float, out: float) -> Vector3:
	return C.radial(ph) * (R + cos(a) * (T + out)) + Vector3(0, sin(a) * (T + out), 0)


static func _tassel_angle(i: int) -> float:
	return -SIDE if i == 0 else PI + SIDE


# Where a tassel hangs from: low on the jade's outer side, so that it hangs well clear of the head.
static func _hook(i: int) -> Vector3:
	return _at(_tassel_angle(i), -0.95, 0.0014)


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		if what == "jade":
			C.torus(b, R, T, 100, 18, Color.BLACK, 0.0)
			for i in 5:
				_cabochon(b, _clasp_angle(i))
			for i in 2:
				_hung(b, i, 1.0)
				_ball(b, _hook(i) + _down() * 0.0200, 0.0084, 8, 10)
		else:
			for i in 5:
				_clasp(b, _clasp_angle(i))
				_collet(b, _clasp_angle(i))
			for i in 2:
				_tassel(b, i)
		_cache[what] = b.commit_rigid()
	return _cache[what]


static func _clasp_angle(i: int) -> float:
	return PI * 0.5 + TAU * i / 5.0


# ---------------- gold ----------------

# A band right round the jade at ph: rows of [along the ring, how proud]. UV.x round the section; UV2.x along the ring (m).
static func _wrap(b, ph: float, prof: Array, sides: int, part: float, col: Color) -> void:
	var rows := []
	var u2 := []
	var uvs := []
	for q: Array in prof:
		var row := []
		var u2r := []
		var uvr := []
		for j in sides + 1:
			var a := TAU * j / sides
			row.append(_at(ph + float(q[0]) / (R + T * cos(a)), a, q[1]))
			u2r.append(Vector2(q[0], 0))
			uvr.append(Vector2(float(j) / sides, 0))
		rows.append(row)
		u2.append(u2r)
		uvs.append(uvr)
	b.paint(col, part)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3: return p - C.radial(ph) * R, false, uvs, u2)


static func _clasp(b, ph: float) -> void:
	_wrap(b, ph, [[-0.0112, -0.002], [-0.0112, 0.0022], [-0.0094, 0.0036], [-0.0076, 0.0021], [0.0076, 0.0021], [0.0094, 0.0036], [0.0112, 0.0022], [0.0112, -0.002]], 22, 0.0, Color.BLACK)


# Where a clasp's stone sits: on the outside of it, a little below the middle so that it is seen from below too.
static func _seat(ph: float) -> Array:
	var o := (C.radial(ph) * 0.97 + Vector3(0, -0.24, 0)).normalized()
	return [C.radial(ph) * R + o * (T + 0.0018), C.around(ph), o.cross(C.around(ph)), o]


static func _dome(b, ph: float, rows_: Array, part: float) -> void:
	var s := _seat(ph)
	var rows := []
	var uvs := []
	for q: Array in rows_:
		var row := []
		var uvr := []
		for j in 11:
			var a := TAU * j / 10.0
			row.append((s[0] as Vector3) + ((s[1] as Vector3) * cos(a) + (s[2] as Vector3) * sin(a) * 1.25) * float(q[0]) + (s[3] as Vector3) * float(q[1]))
			uvr.append(Vector2(j / 10.0, q[0]))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color.BLACK, part)
	var mid: Vector3 = (s[0] as Vector3)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - mid + (s[3] as Vector3) * 0.0005, false, uvs)


static func _cabochon(b, ph: float) -> void:
	_dome(b, ph, [[0.0060, 0.0005], [0.0055, 0.0030], [0.0036, 0.0047], [0.0002, 0.0053]], 2.0)


static func _collet(b, ph: float) -> void:
	_dome(b, ph, [[0.0088, -0.0012], [0.0084, 0.0012], [0.0072, 0.0026], [0.0060, 0.0022], [0.0055, 0.0008]], 1.0)


# ---------------- tassels ----------------

# Everything from here on hangs: its color says from which hook, and the shader measures how far below it a point is.
static func _hung(b, i: int, part: float) -> void:
	b.paint(Color((i + 1) / 4.0, 0, 0), part)


static func _ball(b, c: Vector3, r: float, lat: int, lon: int) -> void:
	b.group()
	b.blob(c, lat, lon, func(d: Vector3) -> Vector3: return d * r)


# Turned or gathered work hanging down from p: rows of [how far down, radius].
static func _spun(b, p: Vector3, prof: Array, sides: int, wave := Callable()) -> void:
	var d := _down()
	var s := d.cross(Vector3(0, 0, 1)).normalized()
	var u := d.cross(s)
	var rows := []
	var uvs := []
	for i in prof.size():
		var row := []
		var uvr := []
		for j in sides + 1:
			var a := TAU * j / sides
			var w: Vector2 = wave.call(i, j % sides) if wave.is_valid() else Vector2(1, 0)
			row.append(p + d * (float(prof[i][0]) + w.y) + (s * cos(a) + u * sin(a)) * float(prof[i][1]) * w.x)
			uvr.append(Vector2(float(j) / sides, float(i) / (prof.size() - 1)))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	var n := sides + 1
	var base: int = b.v.size()
	for i in rows.size():
		for j in n:
			b.add(rows[i][j], uvs[i][j], Vector2(prof[i][0], 0))
	for i in rows.size() - 1:
		var dr: float = float(prof[i + 1][1]) - float(prof[i][1])
		var dy: float = float(prof[i + 1][0]) - float(prof[i][0])
		for j in sides:
			var a := TAU * (j + 0.5) / sides
			var out: Vector3 = (s * cos(a) + u * sin(a)) * dy - d * dr
			b.tri(base + i * n + j, base + i * n + j + 1, base + (i + 1) * n + j + 1, out)
			b.tri(base + i * n + j, base + (i + 1) * n + j + 1, base + (i + 1) * n + j, out)


static func _tassel(b, i: int) -> void:
	var ph := _tassel_angle(i)
	var d := _down()
	var hook := _hook(i)
	# the cord, wound three times round the jade
	_wrap(b, ph, [[-0.0066, -0.001], [-0.0056, 0.0018], [0.0, 0.0022], [0.0056, 0.0018], [0.0066, -0.001]], 20, 2.0, Color.BLACK)
	_hung(b, i, 3.0)
	b.group()
	b.round_tube([hook - d * 0.002, hook + d * 0.024, hook + d * 0.050], Vector3(0, 0, 1), 5, func(_t: float) -> float: return 0.0017, false)
	# the gold bead under the jade one, with a collar each side, and the bell the threads come out of
	_hung(b, i, 4.0)
	_spun(b, hook, [[0.0088, 0.0012], [0.0098, 0.0038], [0.0112, 0.0044], [0.0126, 0.0034]], 8)
	_spun(b, hook, [[0.0276, 0.0034], [0.0290, 0.0044], [0.0302, 0.0036], [0.0316, 0.0050], [0.0342, 0.0063], [0.0368, 0.0050], [0.0380, 0.0014]], 9)
	_spun(b, hook, [[0.0440, 0.0014], [0.0452, 0.0040], [0.0476, 0.0050], [0.0530, 0.0066], [0.0560, 0.0074], [0.0572, 0.0066], [0.0560, 0.0050]], 10)
	# the threads: a gathered skirt, uneven at its hem, closed underneath, and loose threads round it
	_hung(b, i, 5.0)
	var hem := func(r: int, j: int) -> Vector2:
		var t := r / 5.0
		return Vector2(1.0 + (0.10 if j % 2 == 0 else -0.10) * minf(t * 2.0, 1.0), (K.hash1(j * 3.7 + i * 5.0) - 0.5) * 0.007 * t * t if r < 6 else 0.0)
	_spun(b, hook, [[0.0555, 0.0060], [0.0600, 0.0071], [0.0680, 0.0084], [0.0790, 0.0094], [0.0900, 0.0100], [0.1010, 0.0104], [0.0930, 0.0010]], 16, hem)
	var s := d.cross(Vector3(0, 0, 1)).normalized()
	var u := d.cross(s)
	for j in 18:
		var a := TAU * (j + 0.6 * K.hash1(j * 2.3 + i)) / 18.0
		var o := s * cos(a) + u * sin(a)
		var w := (u * cos(a) - s * sin(a)) * 0.0010
		var len_ := lerpf(0.036, 0.051, K.hash1(j * 5.1 + i * 3.0))
		var fan := lerpf(0.0102, 0.0132, K.hash1(j * 7.9 + i * 2.0))
		b.group()
		var v := []
		for q in 4:
			var t := q / 3.0
			var c := hook + d * (0.0585 + len_ * t) + o * lerpf(0.0072, fan, sqrt(t))
			for sd: float in [-1.0, 1.0]:
				v.append(b.add(c + w * sd * (1.0 - 0.5 * t), Vector2(j / 18.0, t), Vector2(0.0585 + len_ * t, 1)))
		for q in 3:
			b.tri(v[q * 2], v[q * 2 + 1], v[q * 2 + 3], o)
			b.tri(v[q * 2], v[q * 2 + 3], v[q * 2 + 2], o)


# ---------------- shaders ----------------

# How the tassels swing: the further down, the later (measured from the hook, HANG).
const SWAY := """
const float TILTED = 0.2;
void sway(inout vec3 v, inout vec3 n, float who, float loose) {
	int i = int(who * 4.0 + 0.5) - 1;
	vec3 down = vec3(0.0, -cos(TILTED), -sin(TILTED));
	vec3 hook = HANG[i];
	float s = max(dot(v - hook, down), 0.0);
	vec3 f = normalize(cross(down, vec3(1.0, 0.0, 0.0)));
	float p = float(i) * 2.1;
	float lag = s * 15.0 + loose * max(s - 0.056, 0.0) * 22.0;
	vec2 g = vec2(0.075 * sin(TIME * TAU / 5.0 + p - lag), 0.065 * sin(TIME * TAU / 6.0 + p * 1.7 + 1.0 - lag));
	v += (vec3(1.0, 0.0, 0.0) * g.x + f * g.y) * s;
	v -= down * s * dot(g, g) * 0.5;
	n = normalize(n - down * dot(vec2(n.x, dot(n, f)), g));
}
"""

const JADE := """
uniform vec3 deep; uniform vec3 green; uniform vec3 milky; uniform vec3 vein; uniform vec3 lit;
varying vec3 along;
varying vec3 upward;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	if (vc.r > 0.1) { sway(VERTEX, NORMAL, vc.r, 0.0); }
	float a = UV.y * TAU;
	vec3 r = normalize(vec3(rp.x, 0.0, rp.z));
	along = MODELVIEW_NORMAL_MATRIX * vec3(-r.z, 0.0, r.x);
	upward = MODELVIEW_NORMAL_MATRIX * (-r * sin(a) + vec3(0.0, cos(a), 0.0));
}
// a rolled-up ridge round q's middle: 1 along its top, 0 in the groove
float curl(vec2 q, float hand, float pitch, float start) {
	return 0.5 - 0.5 * cos((length(q) / pitch - hand * atan(q.y, q.x) / TAU + start) * TAU);
}
// a leaf from the origin toward `ang`, bending over: x how far outside it, y how high it stands there
vec2 leaf(vec2 p, float ang, float len, float wid, float bend) {
	vec2 e = vec2(cos(ang), sin(ang));
	vec2 q = vec2(dot(p, e), dot(p, vec2(-e.y, e.x)));
	float t = clamp(q.x / len, 0.0, 1.0);
	q.y -= bend * len * t * t;
	float w = wid * pow(max(sin(3.0 * pow(t, 0.62) + 0.1), 0.0), 0.8);
	float d = max(abs(q.y) - w, max(-q.x, q.x - len));
	float y = min(abs(q.y) / max(w, 0.0003), 1.0);
	float ribs = 0.5 + 0.5 * cos((q.x - abs(q.y) * 0.9) / 0.0048 * TAU);
	return vec2(d, (0.62 + 0.38 * sqrt(1.0 - y * y)) * (0.62 + 0.38 * smoothstep(0.0, 0.22, y)) - 0.12 * ribs * smoothstep(0.1, 0.3, y) * smoothstep(0.95, 0.6, y));
}
// the carving at a place on the ring: x its height (0 the ground .. 1), y how far outside the nearest carved thing, z leaf (1) or cloud (0)
vec3 carve(vec2 uv) {
	// twenty-two hollows round the ring in three rows, the rows winding once round the section; every other one upside down
	float cx = uv.x * 22.0;
	float col = floor(cx);
	float odd = mod(col, 2.0);
	float x = fract(cx);
	float y = uv.y * 3.0 + uv.x * 3.0 + 0.1;
	y = odd > 0.5 ? -y : y;
	vec2 p = vec2((x - 0.5) * 0.0564, (fract(y + 0.36) - 0.36) * 0.0685);   // (drawn in a cell a quarter bigger than the real one)
	// the stem, passing under what sits in the hollow
	float bow = 0.0185;
	float ys = -bow * sin(PI * x);
	float slope = -bow * PI / 0.0564 * cos(PI * x);
	float dy = (p.y - ys) / sqrt(1.0 + slope * slope);
	float best = abs(dy) - 0.0025;
	float h = 0.75 * sqrt(max(1.0 - pow(abs(dy / 0.0029), 2.0), 0.0)) + 0.1;
	float kind = 1.0;
	if (odd < 0.5) {
		// a cloud: four curls and a long wisp under them
		vec4 L[4] = { vec4(-0.0118, 0.0150, 0.0098, 1.0), vec4(0.0022, 0.0258, 0.0122, 1.0), vec4(0.0142, 0.0148, 0.0088, -1.0), vec4(-0.0105, 0.0320, 0.0062, -1.0) };
		for (int i = 0; i < 4; i++) {
			vec2 q = p - L[i].xy;
			float d = length(q) - L[i].z;
			if (d < best) {
				best = d;
				h = 0.50 + 0.50 * curl(q, L[i].w, L[i].z / 2.35, 0.85);
				kind = 0.0;
			}
		}
		float yt = 0.0028 + 0.0030 * sin(p.x * 170.0 + 0.9);
		float w = 0.0040 * (1.0 - pow(min(abs(p.x) / 0.0225, 1.0), 2.0));
		float dt = abs(p.y - yt) - w;
		if (dt < best) {
			best = dt;
			h = 0.55 + 0.35 * (0.5 - 0.5 * cos(clamp((p.y - yt) / max(w, 0.0004), -1.0, 1.0) * TAU));
			kind = 0.0;
		}
	} else {
		// leaves: three broad ones along the stem, all blown over the same way, and a tendril rolled up above them
		vec2 l;
		l = leaf(p - vec2(-0.0225, -0.0050), 1.28, 0.0370, 0.0092, -0.34); if (l.x < best) { best = l.x; h = l.y; }
		l = leaf(p - vec2(-0.0060, -0.0165), 1.12, 0.0430, 0.0104, -0.36); if (l.x < best) { best = l.x; h = l.y; }
		l = leaf(p - vec2(0.0125, -0.0140), 0.95, 0.0260, 0.0078, -0.36); if (l.x < best) { best = l.x; h = l.y; }
		vec2 q = p - vec2(-0.0030, 0.0335);
		float d = length(q) - 0.0066;
		if (d < best) { best = d; h = 0.42 + 0.50 * curl(q, -1.0, 0.0030, 0.7); }
	}
	// a berry in each upper corner
	vec2 g = vec2(abs(p.x) - 0.0232, p.y - 0.0352);
	float db = length(g) - 0.0030;
	if (db < best) { best = db; h = 0.35 + 0.6 * sqrt(max(1.0 - pow(length(g) / 0.0032, 2.0), 0.0)); }
	return vec3(h * smoothstep(0.0009, -0.0009, best), best, kind);
}
void fragment() {
	float px = length(fwidth(rp)) * 0.7;
	vec3 c;
	float up = 0.6;                                              // how far a spot stands out of the stone
	float hollow = 0.0;
	float around_ = atan(rp.z, rp.x);
	// the stone: milky and deep green running into each other round the ring, with pale veins
	vec3 w = rp * 13.0 + 1.3 * vec3(n3(rp * 21.0), n3(rp * 21.0 + 7.0), n3(rp * 21.0 + 19.0));
	float cloud = n3(w) * 0.62 + n3(w * 2.7 + 3.0) * 0.38;
	float fine = n3(rp * 150.0) * 0.5 + n3(rp * 340.0) * 0.5;
	float line = abs(n3(w * 1.6 + 11.0) - 0.5);
	if (pt < 0.5) {
		vec3 q = carve(UV);
		float far = clamp(1.8 - px / 0.0016, 0.0, 1.0);
		float e = max(0.0003, px * 0.8);
		vec2 m = vec2(TAU * length(rp.xz), TAU * 0.0255);
		float gs = (carve(UV + vec2(e / m.x, 0.0)).x - q.x) / e;
		float gy = (carve(UV + vec2(0.0, e / m.y)).x - q.x) / e;
		vec3 climb = (normalize(along) * gs + normalize(upward) * gy) * 0.00115 * far;
		climb *= 1.0 / max(1.0, length(climb) / 1.1);
		NORMAL = normalize(NORMAL - climb);
		up = q.x;
		hollow = smoothstep(0.0052, 0.0, q.y) * (1.0 - smoothstep(0.1, 0.5, q.x));
		hollow = max(hollow, (1.0 - smoothstep(0.35, 0.75, q.x)) * smoothstep(0.0003, -0.0010, q.y) * 0.75) * mix(0.6, 1.0, far);
		// the ground is left matt from the tool, the carving is polished
		ROUGHNESS = mix(0.55, 0.27, smoothstep(0.1, 0.4, up));
		SPECULAR = mix(0.22, 0.55, smoothstep(0.1, 0.4, up));
	} else {
		ROUGHNESS = 0.24;
		SPECULAR = 0.55;
	}
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	c = mix(deep, green, smoothstep(0.26, 0.52, cloud));
	c = mix(c, milky, 0.80 * smoothstep(0.54, 0.74, cloud));
	c = mix(c, vein, 0.62 * smoothstep(0.030, 0.004, line) * smoothstep(0.30, 0.50, cloud));
	c *= 0.92 + 0.16 * fine;
	// what stands out is thin and lets light through; the ground behind it is dark
	c = mix(c, c * vec3(0.30, 0.46, 0.38), hollow * 0.95);
	c = mix(c, mix(green, milky, 0.6), 0.26 * smoothstep(0.55, 1.0, up) * (pt < 0.5 ? 1.0 : 0.3));
	float thin = pow(1.0 - face, 2.0);
	c = mix(c, mix(green, milky, 0.6), 0.3 * thin);
	// polish: a soft window of sky
	float sky = smoothstep(0.55, 0.95, rr.y);
	c = mix(c, vec3(0.93, 1.0, 0.94), 0.34 * sky * smoothstep(0.1, 0.5, up));
	// the light inside, wandering slowly round
	float wander = 0.5 + 0.5 * cos(around_ * 2.0 - TIME * TAU / 24.0 + 1.5 * cloud);
	float glow = (0.16 + 0.5 * wander * wander) * smoothstep(0.35, 0.75, cloud + 0.18 * up) * (1.0 - 0.8 * hollow) + 0.2 * thin;
	ALBEDO = lin(c) * 0.80;
	EMISSION = lin(c) * 0.16 + lin(mix(green, lit, 0.55)) * glow * 0.38;
}
"""

const GOLD := """
uniform vec3 dark; uniform vec3 cord; uniform vec3 silk; uniform vec3 sheen; uniform vec3 shade;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	if (vc.r > 0.1) { sway(VERTEX, NORMAL, vc.r, pt > 4.5 ? 1.0 : 0.0); }
}
float cut(float d, float w, float e) { e = max(e, 0.00005); return (1.0 - smoothstep(w - e * 0.5, w + e, abs(d))) * clamp(2.2 * w / e, 0.25, 1.0); }
void fragment() {
	float h = 0.0;
	float gr = 0.0;
	float hi = 0.0;
	vec3 c;
	if (pt > 4.5) {
		// silk threads: each its own shade, a band of sheen sliding over them
		float th = UV.x * 46.0;
		float far = clamp(1.6 - fwidth(th) * 1.3, 0.0, 1.0);
		float one = UV2.y > 0.5 ? 0.6 : abs(sin(th * PI));
		float own = rnd(ivec3(int(floor(th)), UV2.y > 0.5 ? 1 : 0, 7));
		one = mix(0.6, one, far);
		own = mix(0.5, own, far);
		NORMAL = relief(VERTEX, NORMAL, UV2.y > 0.5 ? 0.0 : one * 0.0006 * far);
		vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		c = mix(shade, silk, 0.02 + 0.70 * one + 0.42 * own);
		c = mix(c, sheen, 0.55 * smoothstep(0.35, 0.95, face) * smoothstep(0.35, 0.9, one) * (0.45 + 0.55 * own));
		c = mix(c, sheen, 0.3 * smoothstep(0.1, 0.8, wn.y));
		c = mix(c, shade, 0.75 * smoothstep(0.0600, 0.0560, UV2.x));
		if (dot(wn, vec3(0.0, -1.0, 0.0)) > 0.75) { c = mix(c, shade, 0.5); }
		ALBEDO = lin(c);
		EMISSION = lin(c) * 0.16;
		ROUGHNESS = 0.42;
		SPECULAR = 0.4;
	} else if (pt > 1.5 && pt < 3.5) {
		// the cord: gold silk, twisted; round the jade it lies in three turns side by side
		float s = pt < 2.5 ? UV.x * 58.0 + fract(UV2.x / 0.0042) * 0.8 : UV.y * 17.0 + UV.x;
		float far = clamp(1.5 - fwidth(s) * 1.8, 0.0, 1.0);
		float tw = mix(0.6, abs(sin(s * PI)), far);
		float turnsof = pt < 2.5 ? abs(sin(PI * (UV2.x + 0.0063) / 0.0042)) : 1.0;
		NORMAL = relief(VERTEX, NORMAL, tw * 0.0004 * far + sqrt(turnsof) * 0.0014);
		c = mix(cord * 0.42, cord, 0.25 + 0.75 * tw) * mix(0.45, 1.0, smoothstep(0.0, 0.5, turnsof));
		c = mix(c, vec3(1.0, 0.92, 0.6), 0.35 * tw * smoothstep(0.2, 0.8, mirror(INV_VIEW_MATRIX, VIEW, NORMAL).y));
		ALBEDO = lin(c);
		EMISSION = lin(c) * 0.14;
		ROUGHNESS = 0.5;
	} else {
		if (pt < 0.5) {
			// a clasp: a row of rolling waves cut into it between two beaded rims
			float x = UV2.x;
			float arc = UV.x * TAU * 0.0275;
			float wv = UV.x * 12.0 * TAU;
			float ex = length(vec2(fwidth(x), fwidth(arc))) * 0.8;
			// two lines plaited round it, with a bead in every eye between them
			float amp = 0.0042;
			float steep = 1.0 / sqrt(1.0 + pow(abs(amp * cos(wv) * 12.0 / 0.0275), 2.0));
			float d1 = abs(x - amp * sin(wv)) * steep;
			float d2 = abs(x + amp * sin(wv)) * steep;
			gr = max(max(cut(d1 - 0.0009, 0.00028, ex), cut(d2 - 0.0009, 0.00028, ex)), 0.0);
			float eye = length(vec2(x, (fract(UV.x * 24.0) - 0.5) * TAU * 0.0275 / 24.0));
			gr = max(gr, cut(eye - 0.0014, 0.00024, ex));
			gr = max(gr, 0.45 * step(min(d1, d2), 0.0066) * step(0.0011, min(d1, d2)) * step(0.0016, eye) * step(abs(x), 0.0064));
			hi = 0.2 * smoothstep(0.0009, 0.0003, min(d1, d2)) + 0.25 * smoothstep(0.0013, 0.0004, eye);
			gr = max(gr, cut(abs(x) - 0.0066, 0.00026, ex));
			float bk = UV.x * 72.0;
			float far = clamp(1.6 - fwidth(bk) * 2.2, 0.0, 1.0);
			vec2 e = vec2((fract(bk) - 0.5) * 2.1, (abs(x) - 0.0094) / 0.0014);
			float bead = sqrt(max(1.0 - dot(e, e), 0.0));
			float rim = step(0.0078, abs(x)) * step(abs(x), 0.0110);
			h = bead * 0.0008 * far * rim;
			gr = max(gr, rim * (1.0 - smoothstep(0.0, 0.5, bead)) * 0.7 * mix(0.4, 1.0, far));
			hi = mix(hi, 0.3 * bead * far, rim);
			h -= gr * 0.0004 * (1.0 - rim);
			h += n3(rp * 260.0) * 0.00018;
		} else if (pt > 3.5) {
			hi = 0.12;
			// flutes on the bell and the bead
			float fl = abs(sin(UV.x * PI * 12.0));
			h = fl * 0.0004;
			gr = (1.0 - fl) * 0.25;
		} else {
			hi = 0.15;
		}
		NORMAL = relief(VERTEX, NORMAL, h);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		float old = n3(rp * 50.0) * 0.55 + n3(rp * 150.0) * 0.45;
		c = gilt(rr);
		c = mix(c, vec3(0.60, 0.36, 0.10), 0.35 * smoothstep(0.52, 0.32, old));
		c = mix(c, vec3(1.0, 0.95, 0.72), hi);
		c = mix(c, dark, gr * 0.78);
		ALBEDO = lin(c);
		METALLIC = 0.34 * (1.0 - gr);
		ROUGHNESS = pt < 1.5 ? 0.42 : 0.32;
		EMISSION = lin(c) * 0.14;
	}
}
"""
