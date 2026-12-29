# Scroll: a long parchment ribbon wound once round the head and on past its own beginning, turning over once like a banner, both
# ends rolled up small. Gilt edges, tea-colored parchment near them, and gold penwork on both faces: a running vine with leaves,
# blossoms, small suns and stars, and nothing written. A wax seal with a star hangs from a silk ribbon. The parchment ripples slowly.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_scroll"
const CROWN_LABEL := "Scroll"

const FROM := 8.0              # where round the ring it begins (degrees; 90 is the front) and ends
const TO := 474.0
const ROWS := 150
const HALF := 0.0245           # half the parchment's width
const THICK := 0.0006          # half its thickness; the gilt edge is a little fatter
const ROLL := 23               # rows in each rolled end
const HANG := 47.0             # where the seal hangs (degrees)

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("ScrollHalo", hull, 0.094, -0.17)
	C.put(h[1], "Parchment", _mesh("parchment"), C.mat("scroll", RIPPLE + PARCHMENT, {"skin": "#dbc391", "pale": "#ecdcb6", "tea": "#a06a30", "brown": "#5f3a19",
			"gleam": "#ffd873"})).extra_cull_margin = 0.02
	C.put(h[1], "Seal", _mesh("seal"), C.mat("scroll_seal", RIPPLE.replace("// (sway)", SWAY) + SEAL, {"wax": "#940f19", "deep": "#52060e", "silk": "#b01e2c",
			"hang": _hang(), "at": deg_to_rad(HANG)}, "diffuse_burley, cull_disabled")).extra_cull_margin = 0.03
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		if what == "parchment":
			_parchment(b)
		else:
			_seal(b)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# ---- the parchment ----

# The middle of the parchment at `deg`: it sinks and widens a little as it goes, so that it passes outside and below its own start.
static func _mid(deg: float) -> Vector3:
	var a := deg_to_rad(deg)
	var f := (deg - FROM) / 360.0
	return C.radial(a) * (0.1475 + 0.0125 * f + 0.004 * sin(2.0 * a + 1.0)) + Vector3(0, 0.0135 - 0.021 * f + 0.0065 * sin(3.0 * a + 0.4), 0)


# How it leans there: 0 upright, a quarter turn lying flat. It turns right over once, behind his right ear.
static func _lean(deg: float) -> float:
	var a := deg_to_rad(deg)
	return 0.2 + 0.34 * sin(2.0 * a + 0.5) + 0.12 * sin(3.0 * a) + PI * smoothstep(196.0, 292.0, deg)


# Every row across it, from the one rolled end to the other: [middle, along, across, away from its face, how far along (m)].
static func _rows() -> Array:
	if _cache.has("rows"):
		return _cache["rows"]
	var out := []
	for i in ROWS + 1:
		var deg := lerpf(FROM, TO, float(i) / ROWS)
		var p := _mid(deg)
		var t := (_mid(deg + 0.5) - _mid(deg - 0.5)).normalized()
		var w := Vector3(0, 1, 0) * cos(_lean(deg)) + C.radial(deg_to_rad(deg)) * sin(_lean(deg))
		w = (w - t * w.dot(t)).normalized()
		out.append([p, t, w, w.cross(t)])
	# the rolled ends: tighter and tighter, the first one inward, the last one outward
	for e: float in [-1.0, 1.0]:
		var r: Array = out[0] if e < 0.0 else out[-1]
		var t: Vector3 = r[1]
		var n: Vector3 = r[3]
		if e > 0.0 and cos(_lean(TO)) < 0.0:
			n = -n                                              # (it has turned over by then: outward is the other face)
		var p: Vector3 = r[0]
		var turn := 0.0
		var roll := []
		var ds := 0.128 / ROLL
		for i in ROLL:
			var f := (i + 0.5) / ROLL
			var bend := lerpf(12.0, lerpf(64.0, 150.0, f), smoothstep(0.0, 0.3, f))
			turn += bend * ds * 0.5
			var d := t * cos(turn) + n * sin(turn)
			p += d * ds * e
			turn += bend * ds * 0.5
			d = t * cos(turn) + n * sin(turn)
			roll.append([p, d, r[2], (r[2] as Vector3).cross(d)])
		if e < 0.0:
			roll.reverse()
			out = roll + out
		else:
			out = out + roll
	var along := 0.0
	for i in out.size():
		if i > 0:
			along += (out[i][0] as Vector3).distance_to(out[i - 1][0])
		out[i].append(along)
	_cache["rows"] = out
	return out


# How far its edge stands out at a row (1: HALF): cut by hand once, frayed since.
static func _edge(i: int, side: float) -> float:
	var q := i * 0.61 + side * 40.0
	return 1.0 + 0.06 * (K.noise2(q, 2.0) - 0.5) + 0.012 * (K.hash1(i * 1.7 + side * 9.0) - 0.5) - (0.045 if K.hash1(i * 3.3 + side * 5.0) > 0.95 else 0.0)


# UV.x across it (0..1), UV.y along it (m); UV2.x which face (1, -1; 0 the gilt edge).
static func _parchment(b) -> void:
	var rows := _rows()
	var face := [-0.945, -0.6, -0.2, 0.2, 0.6, 0.945]
	# [how far across, how far off the middle] of each strip's points, and which face it is
	var strips := []
	var front := []
	var back := []
	for v: float in face:
		front.append(Vector2(v, THICK))
		back.append(Vector2(-v, -THICK))
	strips.append([front, 1.0])
	strips.append([[Vector2(0.945, THICK * 0.6), Vector2(0.962, 0.00135), Vector2(1.0, 0.0), Vector2(0.962, -0.00135), Vector2(0.945, -THICK * 0.6)], 0.0])
	strips.append([back, -1.0])
	strips.append([[Vector2(-0.945, -THICK * 0.6), Vector2(-0.962, -0.00135), Vector2(-1.0, 0.0), Vector2(-0.962, 0.00135), Vector2(-0.945, THICK * 0.6)], 0.0])
	for s: Array in strips:
		var pts: Array = s[0]
		var n := pts.size()
		var base: int = b.v.size()
		b.group()
		b.paint(Color.WHITE, 0.0)
		for i in rows.size():
			var r: Array = rows[i]
			for q: Vector2 in pts:
				var x := q.x * HALF * _edge(i, signf(q.x))
				var cup := 0.0016 * (q.x * q.x - 0.4)          # (a skin never dries quite flat)
				b.add((r[0] as Vector3) + (r[2] as Vector3) * x + (r[3] as Vector3) * (q.y + cup), Vector2(q.x * 0.5 + 0.5, r[4]), Vector2(s[1], 0))
		for i in rows.size() - 1:
			for j in n - 1:
				var a: int = base + i * n + j
				var d: Vector2 = (pts[j + 1] as Vector2) - (pts[j] as Vector2)
				d.x *= HALF
				var out: Vector3 = (rows[i][2] as Vector3) * -d.y + (rows[i][3] as Vector3) * d.x
				b.tri(a, a + 1, a + n + 1, out)
				b.tri(a, a + n + 1, a + n, out)


# ---- the seal ----

# The parchment's rows nearest to where the seal hangs: the inner layer's and the outer one's.
static func _layers() -> Array:
	var out := []
	for deg: float in [HANG, HANG + 360.0]:
		out.append(_rows()[ROLL + roundi((deg - FROM) / (TO - FROM) * ROWS)])
	return out


# The loop of silk round both layers, as points (outward, up), from the bottom up the outside, over the top and down behind.
static func _loop() -> Array:
	var o := C.radial(deg_to_rad(HANG))
	var pts := PackedVector2Array()
	for r: Array in _layers():
		for e: float in [-1.0, 1.0]:
			for f: float in [-0.0028, 0.0028]:
				var p: Vector3 = (r[0] as Vector3) + (r[2] as Vector3) * (HALF * 1.03 * e) + (r[3] as Vector3) * f
				pts.append(Vector2(p.dot(o), p.y))
			var m: Vector3 = (r[0] as Vector3) + (r[2] as Vector3) * (HALF * 1.12 * e)
			pts.append(Vector2(m.dot(o), m.y))
	var hull := Geometry2D.convex_hull(pts)
	hull.remove_at(hull.size() - 1)
	# (begin at the lowest point, go up the outside)
	var low := 0
	for i in hull.size():
		if hull[i].y < hull[low].y:
			low = i
	var out := []
	for i in hull.size():
		out.append(hull[(low + i) % hull.size()])
	return out


static func _hang() -> Vector3:
	var p: Vector2 = _loop()[0]
	return C.radial(deg_to_rad(HANG)) * p.x + Vector3(0, p.y, 0)


static func _seal(b) -> void:
	var o := C.radial(deg_to_rad(HANG))
	var t := C.around(deg_to_rad(HANG))
	var up := Vector3(0, 1, 0)
	# the silk round the parchment (part 1: it doesn't sway)
	var loop := _loop()
	loop.append(loop[0])
	var rows := []
	var uvs := []
	var along := 0.0
	for i in loop.size():
		var p: Vector2 = loop[i]
		if i > 0:
			along += p.distance_to(loop[i - 1])
		var row := []
		var uvr := []
		for j in 4:
			var x := j / 3.0
			row.append(o * p.x + up * p.y + t * (x - 0.5) * 0.0105)
			uvr.append(Vector2(x, along))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color.WHITE, 1.0)
	C.cloth(b, rows, uvs)
	# its two ends, hanging down behind the seal and out below it, each cut to a swallowtail (part 2)
	var at := _hang()
	for e: float in [-1.0, 1.0]:
		var rw := []
		var uv := []
		var long := 0.071 if e < 0.0 else 0.06
		for i in 9:
			var f := i / 8.0
			var row := []
			var uvr := []
			for j in 5:
				var x := j / 4.0 - 0.5
				var y := f * long - (0.0072 * (0.5 - absf(x)) * 2.0 * smoothstep(0.7, 1.0, f))
				var spread := e * 0.0125 * smoothstep(0.25, 1.0, f) + 0.0016 * sin(f * 7.0 + e)
				row.append(at - up * y + t * (spread + x * 0.0105) + o * (0.0008 * e - 0.0006 + 0.003 * sin(f * 6.0 + e * 1.4 + x * 1.6) * f))
				uvr.append(Vector2(x + 0.5, 0.2 + y))
			rw.append(row)
			uv.append(uvr)
		b.group()
		b.paint(Color.WHITE, 2.0)
		C.cloth(b, rw, uv)
	# the knot over the place where they leave the loop (part 1)
	b.group()
	b.paint(Color.WHITE, 1.0)
	var kv: int = b.v.size()
	b.blob(at + o * 0.0016 + up * 0.0022, 6, 9, func(e: Vector3) -> Vector3:
		return t * e.x * (0.0064 + 0.0012 * absf(e.y)) + up * e.y * 0.0046 + o * e.z * 0.0032)
	for q in range(kv, b.v.size()):
		b.uv[q] = Vector2(0.3 + 0.4 * b.uv[q].y, b.uv[q].x * 0.02)
	# the wax: poured, pressed, squeezed out round the stamp; its back is plain (part 3)
	var mid := at - up * 0.0335 + o * 0.0014
	var R := 0.0172
	var n := 22
	var rings := []
	for st: Array in [[0.0, 0.0021], [0.62, 0.0021], [0.69, 0.0026], [0.76, 0.0046], [0.88, 0.005], [0.97, 0.0036], [1.0, 0.0012], [0.96, -0.0012], [0.8, -0.0032], [0.0, -0.0042]]:
		var ring := []
		for j in n:
			var a := TAU * j / n
			var wob := 1.0 + (0.055 * sin(3.0 * a + 0.8) + 0.04 * sin(5.0 * a + 2.0) + 0.09 * pow(maxf(cos(a - 4.1), 0.0), 9.0)) * smoothstep(0.7, 1.0, st[0])
			ring.append(mid + (t * cos(a) + up * sin(a)) * R * float(st[0]) * wob + o * float(st[1]))
		rings.append(ring)
	b.group()
	b.paint(Color.WHITE, 3.0)
	var base: int = b.v.size()
	for ring: Array in rings:
		for p: Vector3 in ring:
			b.add(p, Vector2((p - mid).dot(t), (p - mid).dot(up)) / R)
	for i in rings.size() - 1:
		for j in n:
			var a := base + i * n + j
			var a2 := base + i * n + (j + 1) % n
			var out: Vector3 = o if i < 5 else -o
			if i == 5 or i == 6:
				out = (rings[i][j] as Vector3) - mid
			if i == 2:
				out = o * 2.0 - ((rings[i][j] as Vector3) - mid).normalized()
			b.tri(a, a2, a2 + n, out)
			b.tri(a, a2 + n, a + n, out)
	# the star pressed into it: ten flat facets with a low wall round them (part 4)
	var tip := mid + o * 0.0048
	for j in 10:
		var pts := []
		for k in 2:
			var a := PI * 0.5 + TAU * (j + k) / 10.0
			pts.append((t * cos(a) + up * sin(a)) * (0.0099 if (j + k) % 2 == 0 else 0.0043))
		b.group()
		b.paint(Color(float(j % 2), 0, 0), 4.0)
		var p0: Vector3 = mid + pts[0] + o * 0.0031
		var p1: Vector3 = mid + pts[1] + o * 0.0031
		b.tri(b.add(tip), b.add(p0), b.add(p1), o)
		b.group()
		var q := [b.add(p0), b.add(p1), b.add(mid + pts[1] * 1.05 + o * 0.0019), b.add(mid + pts[0] * 1.05 + o * 0.0019)]
		b.tri(q[0], q[1], q[2], (pts[0] as Vector3) + pts[1])
		b.tri(q[0], q[2], q[3], (pts[0] as Vector3) + pts[1])


# ---------------- shaders ----------------

# The slow ripple: the same for everything at the same place round the ring, so the layers never touch. (Every period divides
# an hour, when TIME starts over.)
const RIPPLE := """
uniform vec3 hang; uniform float at;
vec2 ripple(float a) {
	float h = TIME * TAU / 3600.0;
	return vec2(0.0026 * sin(2.0 * a - h * 430.0 + 1.0) + 0.0017 * sin(6.0 * a - h * 640.0), 0.0036 * sin(3.0 * a - h * 520.0) + 0.0014 * sin(5.0 * a + h * 390.0));
}
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	float a = pt > 0.5 ? at : atan(rp.z, rp.x);
	// (sway)
	vec2 d = ripple(a);
	vec3 o = vec3(cos(a), 0.0, sin(a));
	VERTEX += o * d.x + vec3(0.0, d.y, 0.0);
	if (pt < 0.5) {
		vec2 e = (ripple(a + 0.02) - ripple(a - 0.02)) / (0.04 * max(length(rp.xz), 0.05));
		NORMAL = normalize(NORMAL - vec3(-o.z, 0.0, o.x) * (e.x * dot(NORMAL, o) + e.y * NORMAL.y));
	}
}
"""
const SWAY := """if (pt > 1.5) {
		float h = TIME * TAU / 3600.0;
		vec3 q = VERTEX - hang;
		float late = pt < 2.5 ? q.y * 9.0 : -0.3;
		float s1 = 0.13 * sin(h * 560.0 + late);
		float s2 = 0.05 * sin(h * 750.0 + 1.0 + late);
		vec3 t = vec3(-sin(at), 0.0, cos(at));
		vec3 oo = vec3(cos(at), 0.0, sin(at));
		VERTEX += (t * s1 + oo * s2) * -q.y;
		NORMAL = normalize(NORMAL + vec3(0.0, dot(NORMAL, t) * s1 + dot(NORMAL, oo) * s2, 0.0));
	}"""

const PARCHMENT := """
uniform vec3 skin; uniform vec3 pale; uniform vec3 tea; uniform vec3 brown; uniform vec3 gleam;
float stroke(float d, float w, float e) { return smoothstep(w + e * 0.6, w - e * 0.6, d) * clamp(2.0 * w / e, 0.2, 1.0); }
float fill(float d, float e) { return smoothstep(e * 0.6, -e * 0.6, d); }
// a leaf from `at`, turned by `turn`: pointed, a line of bare parchment down its middle
float leaf(vec2 p, vec2 from, float turn, float len, float wid, float e) {
	p -= from;
	p = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * p;
	float t = clamp(p.x / len, 0.0, 1.0);
	p.y -= 0.16 * len * t * t;
	float d = abs(p.y) - wid * pow(max(sin(PI * pow(t, 0.8)), 0.0), 0.9);
	d = max(d, max(-p.x, p.x - len));
	return fill(d, e) * (1.0 - 0.75 * stroke(abs(p.y), 0.16, e) * step(t, 0.75) * step(0.12, t));
}
// what sits in the middle of a curl: a blossom, a small sun or a star
float heart(vec2 p, float kind, float e) {
	float r = length(p);
	float th = atan(p.y, p.x);
	if (kind < 0.5) {
		float k = abs(fract(th * 5.0 / TAU) - 0.5) * 2.0;
		float edge = 3.9 * (0.5 + 0.5 * sqrt(max(1.0 - k * k, 0.0)));
		return max(fill(r - edge, e) * (1.0 - 0.8 * stroke((1.0 - k) * r * 0.6, 0.22, e)) * smoothstep(1.2, 1.2 + e, r), stroke(r, 0.75, e));
	}
	if (kind < 0.78) {
		float k = abs(fract(th * 12.0 / TAU) - 0.5) * r * TAU / 12.0;
		float long_ = 3.3 + 0.8 * step(0.5, fract(th * 6.0 / TAU + 0.25));
		return max(stroke(r, 1.45, e), stroke(k, 0.3 * (1.3 - r / 5.0), e) * step(2.1, r) * step(r, long_));
	}
	float k = abs(fract(th * 8.0 / TAU) - 0.5) * 2.0;           // 0 on a point, 1 between two
	float edge = mix(4.2, 1.5, k);
	return fill(r - edge, e) * mix(1.0, 0.45, step(0.0, sin(th * 8.0)) * smoothstep(0.7, 1.4, r));
}
// the gold penwork on one face; p in mm: along it, across from its middle
float penwork(vec2 p, float seed, float e) {
	const float R = 10.4;
	float w = abs(p.y);
	// the border: a line and a row of beads
	float ink = stroke(abs(w - 18.7), 0.36, e);
	ink = max(ink, stroke(length(vec2((fract(p.x / 3.8) - 0.5) * 3.8, w - 16.9)), 0.72, e));
	if (w > 16.0) { return ink; }
	float i = floor(p.x / (2.0 * R));
	float sg = mod(i, 2.0) < 0.5 ? 1.0 : -1.0;
	vec2 q = vec2(p.x - (i + 0.5) * 2.0 * R, p.y * sg);
	float r = length(q);
	float hand = n3(vec3(p * 0.16, seed)) - 0.5;
	// the vine: half a circle over this place, half a circle under the next, thick and thin like a pen's stroke
	if (q.y > 0.0) { ink = max(ink, stroke(abs(r - R), 0.62 + 0.42 * q.y / R + 0.3 * hand, e)); }
	// the tendril that leaves it and cradles a flower, ending in a leaf (wound any farther, it looks like a letter from afar)
	float al = atan(-q.y, q.x);
	al = al < 0.0 ? al + TAU : al;
	float t = al / (TAU * 0.6);
	if (t < 1.0) { ink = max(ink, stroke(abs(r - R * (1.0 - 0.36 * pow(max(t, 0.0), 0.8))), mix(0.62, 0.32, t) + 0.2 * hand, e)); }
	ink = max(ink, leaf(q, vec2(-5.5, 3.6), 0.95, 5.4, 1.0, e));
	float pick = rnd(ivec3(int(i), int(seed), 5));
	ink = max(ink, heart(mat2(vec2(cos(pick * 6.0), sin(pick * 6.0)), vec2(-sin(pick * 6.0), cos(pick * 6.0))) * q * 0.86, fract(pick * 7.0), e));
	// leaves off the vine, outward, filling the corners by the border
	// (two reach over into the next place, so they are drawn from there as well)
	vec2 qn = vec2(q.x + 2.0 * R, -q.y);
	ink = max(ink, max(leaf(q, vec2(5.6, 8.8), 0.5, 7.0, 1.6, e), leaf(qn, vec2(5.6, 8.8), 0.5, 7.0, 1.6, e)));
	ink = max(ink, max(leaf(q, vec2(8.8, 5.6), 0.95, 8.6, 1.8, e), leaf(qn, vec2(8.8, 5.6), 0.95, 8.6, 1.8, e)));
	ink = max(ink, leaf(q, vec2(-8.0, 6.7), 1.3, 7.4, 1.5, e));
	ink = max(ink, leaf(q, vec2(-2.6, 10.1), 0.25, 5.6, 1.15, e));
	// and off the tendril, below: three in a spray
	ink = max(ink, leaf(q, vec2(6.4, -6.9), -1.25, 7.4, 1.6, e));
	ink = max(ink, leaf(q, vec2(3.2, -8.1), -1.75, 6.8, 1.6, e));
	ink = max(ink, leaf(q, vec2(-1.4, -7.9), -2.45, 7.6, 1.6, e));
	// a few dots where there is still room
	ink = max(ink, max(stroke(length(q - vec2(-8.3, -10.6)), 0.6, e), stroke(length(q - vec2(-10.2, -7.6)), 0.45, e)));
	return ink;
}
void fragment() {
	float x = UV.y * 1000.0;
	float v = UV.x * 2.0 - 1.0;
	float y = v * 24.5;
	float e = max(max(length(vec2(dFdx(x), dFdx(y))), length(vec2(dFdy(x), dFdy(y)))), 0.03);
	float seed = UV2.x > 0.0 ? 3.0 : 11.0;
	bool rim = abs(UV2.x) < 0.5;
	float calm = clamp(1.6 - e * 1.1, 0.0, 1.0);

	// ---- the skin: cloudy, veined, a few pores, stained like tea toward its edges
	float cloud = n3(vec3(x * 0.045, y * 0.07, seed));
	float mott = n3(vec3(x * 0.17, y * 0.2, seed + 5.0));
	float grain = mix(0.5, n3(vec3(x * 1.1, y * 0.55, seed)), calm);
	vec3 c = mix(skin, pale, smoothstep(0.3, 0.75, cloud * 0.6 + mott * 0.4));
	float edge = 1.0 - abs(v);
	float stain = smoothstep(0.52, 0.02, edge + 0.4 * (cloud - 0.5) + 0.2 * (mott - 0.5));
	c = mix(c, tea, stain * 0.8);
	c = mix(c, tea, 0.3 * smoothstep(0.62, 0.8, n3(vec3(x * 0.022, y * 0.03, seed + 14.0))));
	c = mix(c, brown, 0.5 * smoothstep(0.17, 0.05, edge + 0.1 * (mott - 0.5)));
	// old creases across it
	float fold = abs(n3(vec3(x * 0.021, y * 0.006, seed + 21.0)) - 0.5);
	c = mix(c, brown, 0.22 * smoothstep(0.012, 0.0, fold));
	float vein = abs(n3(vec3(x * 0.06, y * 0.11, seed + 9.0)) - 0.5);
	c = mix(c, tea, 0.16 * smoothstep(0.03, 0.0, vein));
	c *= 0.93 + 0.12 * grain;
	// pores: round ones, here and there (specks of plain noise come out crooked, like tiny strokes of a pen)
	vec2 cell = floor(vec2(x, y) / 3.1);
	ivec3 id = ivec3(int(cell.x), int(cell.y), int(seed));
	vec2 off = vec2(x, y) / 3.1 - cell - vec2(0.25 + 0.5 * rnd(id), 0.25 + 0.5 * rnd(id + ivec3(17, 3, 40)));
	c = mix(c, tea, 0.4 * smoothstep(0.13, 0.04, length(off)) * step(0.55, rnd(id + ivec3(5, 61, 9))) * calm);

	// ---- the gold
	float ink = 0.0;
	float solid = smoothstep(0.072, 0.06, edge + 0.045 * (mott - 0.5));       // the gilding runs in a little from the edge
	if (rim) { solid = 1.0; }
	else { ink = penwork(vec2(x, y + 0.5 * (cloud - 0.5)), seed, e); }
	float worn = smoothstep(0.7, 0.84, n3(vec3(x * 0.42, y * 0.42, seed + 7.0)));
	float gold = max(ink * (1.0 - 0.45 * worn), solid * (1.0 - 0.75 * worn * smoothstep(0.02, 0.06, edge)));
	NORMAL = relief(VERTEX, NORMAL, (mott * 0.00045 + cloud * 0.0008 + (grain * 0.00006 + max(ink, solid) * 0.00012) * calm));
	vec3 g = gilt(mirror(INV_VIEW_MATRIX, VIEW, NORMAL));
	// (the penwork keeps a brown line round it, or it is lost on pale skin in the sun)
	g = mix(g, vec3(0.72, 0.47, 0.13), rim ? 0.15 : mix(0.62, 0.25, solid));
	c = mix(c, brown, 0.28 * smoothstep(0.0, 0.5, ink) * (1.0 - gold));
	c = mix(c, g, gold);

	// a gleam runs along the gold, slowly
	float run = fract(x / 640.0 - TIME * 252.0 / 3600.0);
	run = smoothstep(0.0, 0.1, run) * smoothstep(0.26, 0.1, run);
	ALBEDO = lin(c) * mix(0.84, 0.95, gold);
	EMISSION = lin(c) * mix(0.06, 0.2, gold) + lin(gleam) * run * gold * (rim ? 0.5 : 0.62);
	BACKLIGHT = lin(mix(skin, tea, 0.4)) * 0.3 * (1.0 - gold);
	ROUGHNESS = mix(0.72, 0.4, gold);
	SPECULAR = mix(0.3, 0.5, gold);
	METALLIC = 0.25 * gold;
}
"""

const SEAL := """
uniform vec3 wax; uniform vec3 deep; uniform vec3 silk;
void fragment() {
	vec3 c;
	if (pt < 2.5) {
		// silk: a fine rib across it, a sheen that shifts, a gold thread along each side
		float e = fwidth(UV.y) * 1000.0;
		float rib = mix(0.5, 0.5 + 0.5 * sin(UV.y * 1000.0 * TAU / 0.9), clamp(1.3 - e * 1.6, 0.0, 1.0));
		float face = abs(dot(normalize(NORMAL), VIEW));
		c = silk * (0.72 + 0.16 * rib + 0.3 * pow(face, 3.0));
		c *= 0.92 + 0.14 * n3(vec3(UV.x * 3.0, UV.y * 130.0, 1.0));
		float side = min(UV.x, 1.0 - UV.x);
		float px = fwidth(UV.x);
		float thread = smoothstep(0.13 + px, 0.13 - px, side) * smoothstep(0.05 - px, 0.05 + px, side);
		c = mix(c, gilt(mirror(INV_VIEW_MATRIX, VIEW, NORMAL)), thread * 0.9);
		ROUGHNESS = 0.5;
		SPECULAR = 0.4;
		EMISSION = lin(c) * 0.08;
		BACKLIGHT = lin(silk) * 0.2;
	} else {
		float r = length(UV);
		float lump = n3(rp * 190.0);
		float swirl = n3(rp * 85.0 + 4.0);
		c = mix(wax, deep, 0.5 * smoothstep(0.35, 0.8, swirl));
		if (pt < 3.5) {
			// darker in the pressed hollow and round the star, a stray swirl of light in the wax
			c = mix(c, deep, 0.5 * smoothstep(0.76, 0.62, r));
			c = mix(c, wax * 1.25, 0.35 * smoothstep(0.78, 0.9, r));
			float a = atan(UV.y, UV.x);
			float notch = smoothstep(0.75, 1.0, abs(sin(a * 24.0))) * smoothstep(0.6, 0.63, r) * smoothstep(0.7, 0.67, r) * clamp(1.5 - fwidth(a) * 20.0, 0.0, 1.0);
			c = mix(c, wax * 1.3, 0.5 * notch);
			NORMAL = relief(VERTEX, NORMAL, lump * 0.00035 + swirl * 0.0007);
		} else {
			c *= 1.12;
			NORMAL = relief(VERTEX, NORMAL, lump * 0.00012);
		}
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c = mix(c, vec3(1.0, 0.72, 0.68), 0.3 * smoothstep(0.5, 0.9, rr.y));
		ROUGHNESS = 0.34;
		SPECULAR = 0.45;
		EMISSION = lin(c) * 0.08;
	}
	ALBEDO = lin(c);
}
"""
