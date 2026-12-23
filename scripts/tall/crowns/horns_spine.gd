# Backbone: a curved spine for each horn, thirteen vertebrae growing smaller. Each has its round waisted body, an arch behind it,
# a swept-back spike, a wing on either side and two small hooks up to the next, with a pale disc between one body and the next.
# A dark red cord runs up through the arches and ends in a frayed tip. Old bone, pored and cracked. A slow flex runs up them.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_spine"
const CROWN_LABEL := "Backbone"

const COUNT := 13
const PATH := [Vector3(-0.004, -0.02, 0.0), Vector3(0.018, 0.026, 0.0), Vector3(0.063, 0.088, -0.004), Vector3(0.094, 0.165, -0.01), Vector3(0.086, 0.242, -0.012), Vector3(0.045, 0.302, -0.006),
		Vector3(0.006, 0.33, 0.004)]
const BACK := Vector3(0.84, 0.0, -0.54)    # which way the spikes stand
const STEPS := 240
# the parts, as the shader knows them
const BONE := 0.0
const DISC := 1.0
const CORD := 2.0

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n: Node3D = C.pair("SpineHorns", hull, Vector3(0.5, 0.86, 0.0), 0.012, _spine,
			C.mat("spine", _table() + SHADER, {"bone": "#e6d7b1", "old": "#8e6a3b", "pit": "#33220f", "ash": "#b9ab92", "gristle": "#a08a6b", "gristle2": "#4c2e22", "cord": "#7a0c14", "cord2": "#3c060d"}))
	for mi: MeshInstance3D in n.get_children():
		mi.extra_cull_margin = 0.03
	return n


# How big each vertebra is, and where its middle lies along the path (0..1).
static func _size(i: float) -> float:
	return lerpf(1.0, 0.41, pow(i / (COUNT - 1), 0.9))


static func _layout() -> Array:
	var at := [0.0]
	var sum := 0.0
	for i in COUNT:
		if i > 0:
			sum += (_size(i - 1) + _size(i)) * 0.5
			at.append(sum)
	return at.map(func(x: float) -> float: return 0.075 + x / sum * 0.8)


# The path in even steps, with the way it runs, its back and its side at each.
static func _line() -> Array:
	var raw: Array = K.spline(PATH, STEPS)
	var acc := [0.0]
	for i in STEPS:
		acc.append(float(acc[i]) + (raw[i + 1] as Vector3).distance_to(raw[i]))
	var out := []
	var j := 0
	for i in STEPS + 1:
		var want := float(acc[-1]) * i / STEPS
		while j < STEPS - 1 and float(acc[j + 1]) < want:
			j += 1
		out.append([(raw[j] as Vector3).lerp(raw[j + 1], clampf((want - float(acc[j])) / maxf(float(acc[j + 1]) - float(acc[j]), 1e-6), 0.0, 1.0))])
	for i in STEPS + 1:
		var t: Vector3 = ((out[mini(i + 2, STEPS)][0] as Vector3) - out[maxi(i - 2, 0)][0]).normalized()
		var b: Vector3 = (BACK - t * BACK.dot(t)).normalized()
		out[i].append_array([t, b, t.cross(b)])
	return [out, acc[-1]]


# Where the spine bends: halfway between each vertebra and the one below it.
static func _table() -> String:
	var line: Array = _line()[0]
	var at := _layout()
	var out := []
	for i in COUNT:
		var s: float = at[i] - 0.03 if i == 0 else (float(at[i]) + float(at[i - 1])) * 0.5
		var p: Vector3 = line[clampi(roundi(s * STEPS), 0, STEPS)][0]
		out.append("vec3(%.5f, %.5f, %.5f)" % [p.x, p.y, p.z])
	return "\nconst vec3 JOINT[%d] = {%s};\n" % [COUNT, ", ".join(out)]


static func _spine(side: float) -> ArrayMesh:
	if _cache.has(side):
		return _cache[side]
	var b = C.bag()
	var made := _line()
	var line: Array = made[0]
	var long: float = made[1]
	var at := _layout()
	var id := 0.0 if side > 0.0 else 1.0
	var pitch := 0.0
	for i in COUNT:
		pitch += _size(i)
	pitch = 0.8 * long / (pitch - 0.68)             # how far apart two of size 1 stand
	for i in COUNT:
		var k := _size(i)
		var fine := i < 6
		var f: Array = line[clampi(roundi(float(at[i]) * STEPS), 0, STEPS)]
		var o: Vector3 = f[0]
		var t: Vector3 = f[1]
		var bk: Vector3 = f[2]
		var sd: Vector3 = f[3]
		var r := 0.0232 * k
		var h := pitch * k * 0.62
		var h1 := K.hash1(i * 3.1 + 0.7)
		# (a point: sideways, back, up, in body radii and half heights)
		var pt := func(x: float, y: float, z: float) -> Vector3:
			var p := o + sd * x * r + bk * y * r + t * z * h * 0.5
			return Vector3(p.x * side, p.y, p.z)
		var col := Color(id, i / 16.0, h1)
		# the body: a waisted drum with proud rims, a little hollow at the back
		var rings := []
		var u2 := []
		for q: Array in ([[-0.98, 0.55, 0.0], [-1.0, 0.93, 0.35], [-0.82, 1.02, 0.95], [-0.25, 0.8, 0.6], [0.25, 0.79, 0.6], [0.82, 1.0, 0.95], [1.0, 0.91, 0.35], [0.98, 0.55, 0.0]] if fine
				else [[-1.0, 0.6, 0.1], [-0.84, 1.0, 0.9], [0.0, 0.78, 0.6], [0.84, 0.98, 0.9], [1.0, 0.6, 0.1]]):
			var ring := []
			var n := 11 if fine else 8
			for j in n:
				var a := TAU * (j + 0.5) / n
				var w := 1.0 - 0.13 * exp(-pow(wrapf(a - PI * 0.5, -PI, PI) / 0.6, 2.0)) + 0.03 * sin(a * 3.0 + h1 * 9.0)
				ring.append(pt.call(cos(a) * 1.07 * w * float(q[1]), sin(a) * w * float(q[1]), float(q[0]) + 0.05 * sin(a * 2.0 + h1 * 20.0) * absf(q[0])))
			rings.append(ring)
			u2.append(Vector2(i, q[2]))
		b.group()
		b.paint(col, BONE)
		_turned(b, rings, u2, side)
		# the arch round the cord, sloping down to the back
		var pts := []
		for q: Array in [[-0.62, 0.55, 0.25], [-0.82, 1.22, 0.18], [0.0, 1.8, -0.2], [0.82, 1.22, 0.18], [0.62, 0.55, 0.25]]:
			pts.append(pt.call(q[0], q[1], q[2]))
		_limb(b, pts, t * Vector3(side, 1, 1), 5, func(u: float) -> Vector2: return Vector2(0.23, 0.42 + 0.16 * sin(PI * u)) * r, col, i, func(u: float) -> float: return 0.18 + 0.6 * sin(PI * u))
		# the spike: a blade, swept back and down, thick at its end
		var sweep := lerpf(0.55, 1.75, clampf(i / 4.0, 0.0, 1.0)) + 0.16 * (h1 - 0.5)
		var len := 2.1 * (1.0 + 0.1 * (K.hash1(i * 7.7) - 0.5)) * lerpf(0.8, 1.0, clampf(i / 3.0, 0.0, 1.0))
		var lean := 0.22 * (K.hash1(i * 5.3) - 0.5)
		pts = [pt.call(0, 1.62, -0.1), pt.call(0.1 * lean, 1.95 + 0.25 * len, -0.25 - 0.3 * sweep), pt.call(0.5 * lean, 1.95 + 0.62 * len, -0.3 - 0.8 * sweep), pt.call(lean, 1.95 + 0.93 * len, -0.35 - 1.32 * sweep),
				pt.call(1.1 * lean, 1.95 + 1.02 * len, -0.35 - 1.5 * sweep)]
		_limb(b, pts, t * Vector3(side, 1, 1), 6 if fine else 5, func(u: float) -> Vector2:
			return Vector2(K.curve([[0.0, 0.42], [0.25, 0.25], [0.5, 0.19], [0.75, 0.25], [1.0, 0.12]], u), K.curve([[0.0, 0.62], [0.25, 0.45], [0.5, 0.34], [0.75, 0.36], [1.0, 0.16]], u)) * r,
			col, i, func(u: float) -> float: return 0.35 + 0.65 * smoothstep(0.0, 0.3, u))
		for sg: float in [-1.0, 1.0]:
			# a wing: out sideways, a little back and up, knobbed
			var w := 1.4 * (1.0 + 0.14 * (K.hash1(i * 2.9 + sg) - 0.5))
			pts = [pt.call(sg * 0.6, 1.0, 0.18), pt.call(sg * (0.72 + 0.42 * w), 1.2, 0.2), pt.call(sg * (0.72 + 0.85 * w), 1.45, 0.34), pt.call(sg * (0.72 + 1.02 * w), 1.55, 0.4)]
			_limb(b, pts, t * Vector3(side, 1, 1), 6 if fine else 4, func(u: float) -> Vector2:
				return Vector2(K.curve([[0.0, 0.42], [0.35, 0.23], [0.72, 0.26], [1.0, 0.12]], u), K.curve([[0.0, 0.52], [0.35, 0.3], [0.72, 0.34], [1.0, 0.14]], u)) * r,
				col, i, func(u: float) -> float: return 0.25 + 0.75 * smoothstep(0.0, 0.4, u))
			if fine:
				# a hook up toward the next vertebra
				pts = [pt.call(sg * 0.68, 1.32, 0.1), pt.call(sg * 0.74, 1.3, 0.85), pt.call(sg * 0.66, 1.22, 1.42)]
				_limb(b, pts, sd * Vector3(side, 1, 1), 4, func(u: float) -> Vector2: return Vector2(0.28 - 0.12 * u * u, 0.23 - 0.1 * u * u) * r, col, i, func(u: float) -> float: return 0.3 + 0.5 * u)
		# the disc on top of it, drawn in from the rims
		if i < COUNT - 1:
			var s0 := float(at[i]) + h * 0.5 * 0.9 / long
			var s1 := float(at[i + 1]) - pitch * _size(i + 1) * 0.31 * 0.9 / long
			var rd := 0.0232 * (k + _size(i + 1)) * 0.5
			rings = []
			u2 = []
			for q: Array in ([[0.0, 0.56], [0.3, 0.63], [0.7, 0.63], [1.0, 0.56]] if fine else [[0.0, 0.56], [0.5, 0.64], [1.0, 0.56]]):
				var g: Array = line[clampi(roundi(lerpf(s0, s1, q[0]) * STEPS), 0, STEPS)]
				var c: Vector3 = g[0]
				var ring := []
				var n := 8 if fine else 6
				for j in n:
					var a := TAU * j / n
					var p := c + ((g[3] as Vector3) * cos(a) * 1.05 + (g[2] as Vector3) * sin(a)) * rd * float(q[1])
					ring.append(Vector3(p.x * side, p.y, p.z))
				rings.append(ring)
				u2.append(Vector2(i + 0.5, q[0]))
			b.group()
			b.paint(col, DISC)
			b.tube(rings, false, u2, true)
	_cord(b, side, line, at, id)
	_cache[side] = b.commit_rigid()
	return _cache[side]


# Rings joined in order from the head outward, all faces looking the same way round (so a rim may turn in over its hollow end).
static func _turned(b, rings: Array, u2: Array, side: float) -> void:
	var n: int = rings[0].size()
	var base: int = b.v.size()
	for i in rings.size():
		for j in n + 1:
			b.add(rings[i][j % n], Vector2(float(j) / n, float(i) / (rings.size() - 1)), u2[i])
	for i in rings.size() - 1:
		for j in n:
			var q := base + i * (n + 1) + j
			b.idx.append_array([q, q + 1, q + n + 2, q, q + n + 2, q + n + 1] if side > 0.0 else [q, q + n + 2, q + 1, q, q + n + 1, q + n + 2])


# A limb of bone along a path: size(u) its half width across and along `up`; shade(u) how open to the light it is.
static func _limb(b, pts: Array, up: Vector3, sides: int, size: Callable, col: Color, i: int, shade: Callable) -> void:
	var fr: Array = K.frames(pts, up)
	var rings := []
	var u2 := []
	for q in pts.size():
		var u := float(q) / (pts.size() - 1)
		var wh: Vector2 = size.call(u)
		var ring := []
		for j in sides:
			var a := TAU * (j + 0.5) / sides
			ring.append((pts[q] as Vector3) + (fr[q][0] as Vector3) * cos(a) * wh.x + (fr[q][1] as Vector3) * sin(a) * wh.y)
		rings.append(ring)
		u2.append(Vector2(i, shade.call(u)))
	b.group()
	b.paint(col, BONE)
	b.tube(rings, true, u2, true)


# The cord: up through the arches, out past the last vertebra, and there it comes apart into strands.
static func _cord(b, side: float, line: Array, at: Array, id: float) -> void:
	var pts := []
	var rad := []
	var idx := []
	var n := 26
	for i in n + 1:
		var s := lerpf(0.02, 0.945, float(i) / n)
		var g: Array = line[clampi(roundi(s * STEPS), 0, STEPS)]
		# which vertebra it is beside
		var j := 0
		while j < COUNT - 1 and float(at[j + 1]) < s:
			j += 1
		var v := float(j) if s <= float(at[0]) or j == COUNT - 1 else j + (s - float(at[j])) / (float(at[j + 1]) - float(at[j]))
		var k := _size(minf(v, COUNT - 1))
		var free := smoothstep(float(at[-1]), 0.945, s)
		var p := (g[0] as Vector3) + (g[2] as Vector3) * 0.0232 * k * 1.2 * (1.0 - free)
		pts.append(Vector3(p.x * side, p.y, p.z))
		rad.append(0.0232 * k * 0.27 * (1.0 + 0.25 * free))
		idx.append(Vector2(minf(v, COUNT - 1), s))
	var fr: Array = K.frames(pts, Vector3(0, 0, 1))
	var rings := []
	for i in n + 1:
		var ring := []
		for j in 5:
			var a := TAU * j / 5.0
			ring.append((pts[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * float(rad[i]))
		rings.append(ring)
	b.group()
	b.paint(Color(id, 1.0, 0.0), CORD)
	b.tube(rings, true, idx, true)
	var end: Vector3 = pts[-1]
	var dir: Vector3 = ((pts[-1] as Vector3) - pts[-3]).normalized()
	for i in 6:
		var a := TAU * (i + 0.3 * K.hash1(i * 3.0)) / 5.0
		var out: Vector3 = ((fr[-1][0] as Vector3) * cos(a) + (fr[-1][1] as Vector3) * sin(a)) * (0.35 if i == 5 else 1.0)
		var len := lerpf(0.02, 0.034, K.hash1(i * 5.0 + 1.0))
		var p0: Vector3 = end - dir * 0.004 + out * 0.0014
		var strand := [p0, p0 + dir * len * 0.4 + out * len * 0.12, p0 + dir * len * 0.78 + out * len * 0.34, p0 + dir * len * lerpf(0.86, 1.06, K.hash1(i * 9.0)) + out * len * 0.62]
		var from: int = b.v.size()
		b.group()
		b.paint(Color(id, 1.0, 0.5), CORD)
		b.round_tube(strand, Vector3(0, 0, 1), 4, func(u: float) -> float: return 0.0016 * (1.0 - 0.75 * u))
		for q in range(from, b.v.size()):
			b.uv2[q] = Vector2(COUNT - 1, 1.0)


const SHADER := """
uniform vec3 bone; uniform vec3 old; uniform vec3 pit; uniform vec3 ash; uniform vec3 gristle; uniform vec3 gristle2; uniform vec3 cord; uniform vec3 cord2;
varying mat3 to_view;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	float sd = vc.r < 0.5 ? 1.0 : -1.0;
	vec3 p = vec3(rp.x * sd, rp.yz);
	vec3 n = vec3(NORMAL.x * sd, NORMAL.yz);
	// a slow flex runs up it: every joint bends a little, each after the one below
	// (the speeds go round a whole number of times in the hour after which TIME starts over, so nothing jumps then)
	float t = TIME + vc.r * 2.2;
	for (int j = 12; j > 0; j--) {
		float on = clamp(UV2.x - float(j) + 1.0, 0.0, 1.0);
		if (on > 0.0) {
			vec2 a = on * vec2(0.034 * sin(t * 0.699877 - float(j) * 0.55), 0.022 * sin(t * 0.450295 - float(j) * 0.4 + 1.0));
			vec3 q = p - JOINT[j];
			q = vec3(q.x - a.x * q.y, q.y + a.x * q.x, q.z);
			q = vec3(q.x, q.y - a.y * q.z, q.z + a.y * q.y);
			p = JOINT[j] + q;
			n = vec3(n.x - a.x * n.y, n.y + a.x * n.x, n.z);
			n = vec3(n.x, n.y - a.y * n.z, n.z + a.y * n.y);
		}
	}
	VERTEX = vec3(p.x * sd, p.yz);
	NORMAL = normalize(vec3(n.x * sd, n.yz));
	to_view = mat3(normalize(MODELVIEW_MATRIX[0].xyz), normalize(MODELVIEW_MATRIX[1].xyz), normalize(MODELVIEW_MATRIX[2].xyz));
}
// the bone's surface: soft dents, a fine grain, small pores
float dents(vec3 p) { return n3(p * 120.0) * 0.6 + n3(p * 270.0) * 0.4; }
float pores(vec3 p) { return smoothstep(0.27, 0.15, n3(p * mat3(vec3(0.36, 0.48, -0.8), vec3(-0.8, 0.6, 0.0), vec3(0.48, 0.64, 0.6)) * 560.0)) * smoothstep(0.4, 0.62, n3(p * 85.0 + 5.0)); }
float high(vec3 p, float near) { return dents(p) * 0.0011 - pores(p) * 0.0006 * near; }
void fragment() {
	vec3 c;
	float px = length(fwidth(rp));
	if (pt < 0.5) {
		float open = UV2.y;
		float seed = vc.g * 16.0;
		float near = clamp(1.7 - px * 700.0, 0.0, 1.0);
		float big = n3(rp * 50.0 + seed);
		float d = dents(rp);
		c = mix(bone, old, clamp(0.62 * (1.0 - open) + 0.75 * (big - 0.38) + 0.25 * (0.5 - d), 0.0, 1.0));
		c = mix(c, ash, 0.3 * smoothstep(0.5, 0.8, n3(rp * 34.0 + 20.0)));
		// dark in the corners where the limbs grow out of it, and the lowest ones stained by the head
		c *= mix(0.42, 1.0, smoothstep(0.0, 0.62, open));
		c = mix(c, old * 0.62, 0.55 * smoothstep(1.6, -0.6, UV2.x));
		c = mix(c, pit, pores(rp) * 0.5 * near);
		float line_ = abs(n3(vec3(rp.x * 95.0, rp.y * 60.0, rp.z * 95.0) + seed * 3.0) - 0.5);
		float crack = smoothstep(0.02 + px * 40.0, 0.0, line_) * smoothstep(0.52, 0.7, n3(rp * 70.0 + seed)) * 0.02 / (0.02 + px * 14.0);
		c = mix(c, pit, crack * 0.85);
		// rubbed pale along the edges
		c = mix(c, vec3(0.97, 0.93, 0.82), 0.35 * smoothstep(0.8, 1.0, open) * smoothstep(0.45, 0.7, d));
		float e = max(0.0007, px);
		float h = high(rp, near);
		vec3 g = vec3(high(rp + vec3(e, 0.0, 0.0), near), high(rp + vec3(0.0, e, 0.0), near), high(rp + vec3(0.0, 0.0, e), near)) - h;
		g = to_view * (g / e) * clamp(1.8 - px * 420.0, 0.0, 1.0);
		NORMAL = normalize(NORMAL - (g - NORMAL * dot(g, NORMAL)));
		float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		c *= 1.0 - 0.28 * f;
		ROUGHNESS = 0.58;
		SPECULAR = 0.35;
		EMISSION = lin(c) * 0.06 * open;
	} else if (pt < 1.5) {
		// gristle: pale, ringed, yellow-gray to brown at its edges
		float ring_ = 0.5 + 0.5 * sin(UV2.y * 26.0 + 2.0 * n3(rp * 160.0));
		float d = n3(rp * 210.0);
		c = mix(gristle, gristle2, 0.24 * ring_ + 0.5 * smoothstep(0.32, 0.5, abs(UV2.y - 0.5)) + 0.3 * (d - 0.4));
		c *= 0.34 + 0.46 * smoothstep(0.5, 0.12, abs(UV2.y - 0.5));
		ROUGHNESS = 0.4;
		SPECULAR = 0.4;
		EMISSION = lin(c) * 0.03;
	} else {
		// the cord: two dark red strands laid round each other, a dull shine
		float tw = fract(UV.x + UV2.y * 26.0);
		float s = abs(tw - 0.5) * 2.0;
		float near = clamp(1.6 - fwidth(UV.x) * 5.0, 0.0, 1.0);
		if (vc.b > 0.25) { s = 0.3; }
		c = mix(cord, cord2, mix(0.35, smoothstep(0.45, 1.0, s), near));
		c *= 0.8 + 0.4 * n3(rp * 300.0);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c += vec3(0.3, 0.1, 0.1) * smoothstep(0.5, 0.95, rr.y) * 0.6;
		ROUGHNESS = 0.4;
		EMISSION = lin(c) * 0.07;
	}
	ALBEDO = lin(c);
}
"""
