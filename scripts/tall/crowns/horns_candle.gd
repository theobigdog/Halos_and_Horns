# Black candles: two thick candles of black wax curving up out of the head like horns, layer over layer of old wax run down
# them in long beaded drips, a melted pool in the top and a curled wick with a lit flame. The wax glows warm just under the
# flame, and at the root it has melted out into a skirt that grips the head. The flames sway.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_candle"
const CROWN_LABEL := "Black candles"

const DIR := Vector3(0.52, 0.85, 0.08)       # where on the head they stand
const SINK := 0.018
const SKULL := 0.1                           # about how far the head's surface is from its middle, as drawn
const FLAME := 0.05

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := C.pair("CandleHorns", hull, DIR, SINK, _candle, C.mat("candle", WAX, {"black": "#17111a", "plum": "#6b566c", "warm": "#ff6418", "gold": "#ffc65e",
			"flame": _flame_at(1.0) + Vector3(0, FLAME * 0.35, 0)}))
	for side: float in [1.0, -1.0]:
		var horn: Node3D = n.get_node("HornL" if side > 0.0 else "HornR")
		C.put(horn, "Flame", _light(side, false), C.flame_mat("candle_flame", FLAME)).extra_cull_margin = 0.03
		C.put(horn, "Glow", _light(side, true), C.glow_mat("candle_glow", "#ffa436", "#ffe4a4")).extra_cull_margin = 0.15
	return n


static func _light(side: float, glow: bool) -> ArrayMesh:
	var key := "%s%s" % [side, glow]
	if not _cache.has(key):
		var b = C.bag()
		var p := _flame_at(side)
		if glow:
			C.glow(b, p + Vector3(0, FLAME * 0.4, 0), 0.064, 0.25 + 0.4 * side, 0.7)
		else:
			C.flame(b, p, FLAME, 0.25 + 0.4 * side)
		_cache[key] = b.commit_rigid()
	return _cache[key]


# ---------------- the candle's own line ----------------

static func _pts(side: float) -> Array:
	return [Vector3(0, 0, 0), Vector3(0.026 * side, 0.034, 0.001), Vector3(0.049 * side, 0.082, 0.0), Vector3(0.061 * side, 0.142, -0.005), Vector3(0.056 * side, 0.216, -0.01)]


static func _r(t: float) -> float:
	return lerpf(0.0315, 0.0165, pow(t, 0.8))


static func _line(side: float) -> Dictionary:
	var path: Array = K.spline(_pts(side), 40)
	var acc := [0.0]
	for i in range(1, path.size()):
		acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	var fr: Array = K.frames(path, Vector3(0, 0, 1))
	var f: Array = fr[8]
	var x := Vector3(side, 0, 0)
	# (under: the angle round it that faces the ground where it leans out)
	return {"p": path, "f": fr, "acc": acc, "len": acc[-1], "under": atan2((f[1] as Vector3).dot(x), (f[0] as Vector3).dot(x)), "side": side}


# The middle of the candle at t of its length, and which way is out at angle a round it.
static func _mid(l: Dictionary, t: float) -> Vector3:
	return _seek(l, t, 0.0)[0]


static func _seek(l: Dictionary, t: float, a: float) -> Array:
	var acc: Array = l["acc"]
	var want := clampf(t, 0.0, 1.0) * float(l["len"])
	var i := 0
	while i < acc.size() - 2 and float(acc[i + 1]) < want:
		i += 1
	var f := clampf((want - float(acc[i])) / maxf(float(acc[i + 1]) - float(acc[i]), 1e-6), 0.0, 1.0)
	var p: Vector3 = (l["p"][i] as Vector3).lerp(l["p"][i + 1], f)
	var sd: Vector3 = (l["f"][i][0] as Vector3).lerp(l["f"][i + 1][0], f).normalized()
	var up: Vector3 = (l["f"][i][1] as Vector3).lerp(l["f"][i + 1][1], f).normalized()
	return [p, sd * cos(a) + up * sin(a)]


# A point on the wax: t along, angle a, standing `out` off the candle itself.
static func _on(l: Dictionary, t: float, a: float, out: float) -> Vector3:
	var s := _seek(l, t, a)
	var lump := K.noise2(cos(a) * 1.5 + 5.0, t * 8.0 + sin(a) * 1.5) - 0.5
	return (s[0] as Vector3) + (s[1] as Vector3) * (_r(t) * (1.0 + 0.09 * lump) + out)


static func _flame_at(side: float) -> Vector3:
	var top: Vector3 = _pts(side)[-1]
	return top + Vector3(0.0012 * side, 0.0085, 0.0)


# ---------------- the mesh ----------------

static func _candle(side: float) -> ArrayMesh:
	if _cache.has(side):
		return _cache[side]
	var b = C.bag()
	var l := _line(side)
	var s0 := 0.0 if side > 0.0 else 50.0
	# the candle under all of it
	var rows := []
	var uv2s := []
	for i in 11:
		var t := i / 10.0 * 0.985
		var row := []
		var u2 := []
		for j in 14:
			row.append(_on(l, t, TAU * (j % 13) / 13.0, -0.001))
			u2.append(Vector2(t, 0.0))
		rows.append(row)
		uv2s.append(u2)
	b.group()
	b.paint(Color.WHITE, 0.0)
	_skin(b, rows, uv2s, func(p: Vector3) -> Vector3: return p - _near(l, p))
	# three coats of old wax, each run down in drips of its own, and the newest one over the rim
	_coat(b, l, 0.36, 0.014, 0.0046, 7, 0.02, 0.05, s0 + 1.0)
	_coat(b, l, 0.585, 0.012, 0.0042, 9, 0.02, 0.078, s0 + 2.0)
	_coat(b, l, 0.8, 0.01, 0.0038, 7, 0.024, 0.07, s0 + 3.0)
	_top(b, l, s0 + 4.0)
	_skirt(b, l, s0 + 5.0)
	# drips hanging free where the wax leans out over nothing
	for q: Array in [[0.27, 0.1, 0.03, 0.0038], [0.285, 0.6, 0.018, 0.0032], [0.51, -0.35, 0.024, 0.0033], [0.53, 0.25, 0.013, 0.0028], [0.28, -0.55, 0.012, 0.0028]]:
		_hanging(b, l, q[0], float(l["under"]) + float(q[1]), q[2], q[3])
	# the wick, curled over at its end
	var w: Vector3 = _pts(side)[-1]
	b.group()
	b.paint(Color.WHITE, 2.0)
	C.stem(b, [w + Vector3(0, -0.006, 0), w + Vector3(0.0004 * side, 0.004, 0), w + Vector3(0.0012 * side, 0.0115, 0.0004), w + Vector3(0.0046 * side, 0.0165, 0.001), w + Vector3(0.0078 * side, 0.0142, 0.0014)], 8, 5,
			func(t: float) -> float: return 0.0017 - 0.0004 * t, Color.WHITE, 2.0)
	_cache[side] = b.commit_rigid()
	return _cache[side]


static func _near(l: Dictionary, p: Vector3) -> Vector3:
	var best: Vector3 = l["p"][0]
	for q: Vector3 in l["p"]:
		if q.distance_squared_to(p) < best.distance_squared_to(p):
			best = q
	return best


# Rows of points as one skin wound the same way all over, its front to `out` on the whole. UV2: x how far up the candle.
static func _skin(b, rows: Array, uv2s: Array, out: Callable) -> void:
	var n: int = rows[0].size()
	var base: int = b.v.size()
	var sum := 0.0
	for i in rows.size():
		for j in n:
			b.add(rows[i][j], Vector2(float(j) / (n - 1), float(i) / (rows.size() - 1)), uv2s[i][j])
			if i > 0 and j > 0:
				var p: Vector3 = rows[i][j]
				sum += (p - (rows[i - 1][j - 1] as Vector3)).cross((rows[i - 1][j] as Vector3) - (rows[i - 1][j - 1] as Vector3)).dot(out.call(p))
	for i in rows.size() - 1:
		for j in n - 1:
			var a := base + i * n + j
			b.idx.append_array([a, a + 1, a + n + 1, a, a + n + 1, a + n] if sum >= 0.0 else [a, a + n + 1, a + 1, a, a + n, a + n + 1])


# One run of wax lying on what is under it, rounded across, a bead where it stopped. at(u) -> [a point on the surface, the way
# out of it, the way down it, how far up the candle] for u 0 (where it starts) to 1 (its end); w its half-width, h how thick.
static func _run(b, at: Callable, w: float, h: float, bead: float) -> void:
	var rows := []
	var uv2s := []
	for q: Array in [[0.0, 0.6, 0.2], [0.14, 0.95, 0.85], [0.42, 0.88, 0.95], [0.66, 0.8, 0.9], [0.79, 0.9 + 0.12 * bead, 1.0 + 0.2 * bead], [0.89, 1.0 + 0.24 * bead, 1.1 + 0.5 * bead], [0.965, 0.78 + 0.1 * bead, 0.85 + 0.25 * bead], [1.0, 0.3, -0.1]]:
		var p: Array = at.call(q[0])
		var n: Vector3 = p[1]
		var side := n.cross(p[2]).normalized()
		var row := []
		var u2 := []
		for c: Array in [[-1.0, -0.3], [-0.7, 0.62], [0.0, 1.0], [0.7, 0.62], [1.0, -0.3]]:
			var out := h * float(c[1]) * (float(q[2]) if float(c[1]) > 0.0 else 1.0)
			row.append((p[0] as Vector3) + side * w * float(q[1]) * float(c[0]) + n * out)
			u2.append(Vector2(p[3], maxf(out, 0.0) / 0.006))
		rows.append(row)
		uv2s.append(u2)
	b.group()
	b.paint(Color.WHITE, 0.0)
	var mid: Vector3 = at.call(0.5)[1]
	_skin(b, rows, uv2s, func(_p: Vector3) -> Vector3: return mid)


# The n drips of a coat: [angle, length, half-width, thickness, bead 0..1].
static func _drips(n: int, short: float, long: float, seed: float) -> Array:
	var out := []
	for i in n:
		var k := K.hash1(seed * 7.7 + i * 4.3)
		out.append([TAU * (i + 0.62 * (K.hash1(seed * 3.1 + i * 1.7) - 0.5)) / n, lerpf(short, long, k * k * 0.6 + k * 0.4), lerpf(0.0031, 0.0072, K.hash1(seed * 5.3 + i * 2.9)),
				lerpf(0.0027, 0.0046, K.hash1(seed * 2.2 + i * 6.1)), lerpf(0.4, 1.0, K.hash1(seed * 9.1 + i * 3.3))])
	return out


# How much lower a hem hangs at angle a for the drips that leave it.
static func _pull(drips: Array, a: float) -> float:
	var out := 0.0
	for d: Array in drips:
		out = maxf(out, exp(-pow(angle_difference(a, d[0]) / 0.27, 2.0)))
	return out


# A drip leaving the hem at t of the candle's length: over the coat's edge (`fat` thick there) and on down the candle, slipping
# round toward the side that faces the ground.
static func _drip(b, l: Dictionary, t: float, fat: float, d: Array) -> void:
	var len: float = float(d[1]) + 0.012
	_run(b, func(u: float) -> Array:
		var tt: float = t + (0.012 - len * u) / float(l["len"])
		var a: float = float(d[0]) + 0.35 * sin(float(l["under"]) - float(d[0])) * len * u / 0.09
		var n := _seek(l, tt, a)[1] as Vector3
		var on := fat * smoothstep(0.024, 0.012, len * u) - 0.0006 - 0.005 * smoothstep(0.011, 0.0, len * u)
		return [_on(l, tt, a, on), n, (_mid(l, tt - 0.02) - _mid(l, tt + 0.02)).normalized(), tt], d[2], d[3], d[4])


# A coat of wax all round: a band `band` long from t of the candle's length down, `fat` thick, its hem uneven, and n drips from it.
static func _coat(b, l: Dictionary, t: float, band: float, fat: float, n: int, short: float, long: float, seed: float) -> void:
	var drips := _drips(n, short, long, seed)
	var from := func(a: float) -> float: return t + 0.016 * sin(a + seed) + 0.008 * sin(a * 3.0 + seed * 2.0)
	var rows := []
	var uv2s := []
	for q: Array in [[0.0, -0.3], [0.3, 0.62], [0.72, 1.0], [0.97, 0.62], [0.99, -0.4]]:
		var row := []
		var u2 := []
		for j in 21:
			var a := TAU * (j % 20) / 20.0
			var hem := band * (1.0 + 0.25 * sin(a * 2.0 + seed * 3.0)) + 0.007 * _pull(drips, a)
			var tt: float = from.call(a) - hem * float(q[0]) / float(l["len"])
			row.append(_on(l, tt, a, fat * float(q[1])))
			u2.append(Vector2(tt, maxf(float(q[1]), 0.0) * fat / 0.006))
		rows.append(row)
		uv2s.append(u2)
	b.group()
	b.paint(Color.WHITE, 0.0)
	_skin(b, rows, uv2s, func(p: Vector3) -> Vector3: return p - _near(l, p))
	for d: Array in drips:
		_drip(b, l, float(from.call(d[0])) - band / float(l["len"]), fat, d)


# The newest wax: a pool in the candle's top, a soft rim, lower where it ran over, and the drips it left there.
static func _top(b, l: Dictionary, seed: float) -> void:
	var drips := _drips(7, 0.016, 0.066, seed)
	var end := _mid(l, 1.0)
	var up: Vector3 = l["f"][-1][2]
	var rows := []
	var uv2s := []
	for q: Array in [[0.0, -0.0045], [0.6, -0.0046], [0.78, -0.003], [0.93, 0.0022], [1.1, 0.0016], [1.24, -0.0035], [1.2, -0.0105], [1.06, -0.0135], [0.9, -0.0125]]:
		var row := []
		var u2 := []
		var rim := smoothstep(0.7, 0.93, float(q[0]))
		for j in 21:
			var a := TAU * (j % 20) / 20.0
			var pull := _pull(drips, a)
			var y := float(q[1]) - rim * (0.0016 * pull * (1.0 if float(q[1]) > 0.0 else 0.0) - 0.0011 * sin(a * 2.0 + seed) - 0.0006 * sin(a * 5.0 + seed)) - (0.004 * pull if float(q[1]) < -0.009 else 0.0)
			row.append(end + (_seek(l, 1.0, a)[1] as Vector3) * _r(1.0) * float(q[0]) + up * y)
			u2.append(Vector2(1.0 + y / float(l["len"]), 0.45))
		rows.append(row)
		uv2s.append(u2)
	b.group()
	b.paint(Color.WHITE, 1.0)
	_skin(b, rows, uv2s, func(p: Vector3) -> Vector3: return p - _near(l, p))
	for d: Array in drips:
		_drip(b, l, 1.0 - 0.0125 / float(l["len"]), 0.0034, d)


# The skirt at the root: wax that ran down onto the head and spread there, longer on the way down.
static func _skirt(b, l: Dictionary, seed: float) -> void:
	var drips := _drips(9, 0.1, 0.4, seed)
	var n0 := Vector3(DIR.x * float(l["side"]), DIR.y, DIR.z).normalized()
	var skull := -n0 * (SKULL - SINK)
	# which way over the head angle a goes, and where the skirt ends there (radians from the root's own spot)
	var go := func(a: float) -> Vector3:
		var g := _seek(l, 0.1, a)[1] as Vector3
		return (g - n0 * g.dot(n0)).normalized()
	var far := func(a: float) -> float: return 0.45 + 0.05 * sin(a * 2.0 + seed) + 0.13 * _pull(drips, a) + 0.06 * smoothstep(0.2, -0.7, (go.call(a) as Vector3).y)
	var rows := []
	var uv2s := []
	for i in 7:
		var row := []
		var u2 := []
		for j in 29:
			var a := TAU * (j % 28) / 28.0
			var g: Vector3 = go.call(a)
			var p: Vector3
			if i < 2:
				p = _on(l, [0.25, 0.165][i], a, [-0.001, 0.0026 + 0.0024 * _pull(drips, a)][i])
			else:
				var th: float = lerpf(0.365, far.call(a), [0.0, 0.45, 0.88, 1.0, 1.0][i - 2])
				p = skull + (n0 * cos(th) + g * sin(th)) * (SKULL + [0.0088, 0.0046, 0.0046, 0.003, -0.008][i - 2] + ([0.0026, 0.0024, 0.0014, 0.0, 0.0][i - 2] as float) * _pull(drips, a))
			row.append(p)
			u2.append(Vector2(0.25 - 0.04 * i, 0.5))
		rows.append(row)
		uv2s.append(u2)
	b.group()
	b.paint(Color.WHITE, 0.0)
	_skin(b, rows, uv2s, func(p: Vector3) -> Vector3: return p - skull)
	# the runs that made it: down the candle's foot, over the skirt's edge and on over the head
	for i in drips.size():
		var d: Array = drips[i]
		var line := func(a: float) -> Array:
			var g: Vector3 = go.call(a)
			var e: float = far.call(d[0])
			var stop: float = e + 0.04 + float(d[1]) * lerpf(0.35, 1.0, smoothstep(0.35, -0.5, (go.call(d[0]) as Vector3).y))
			var pts := [_on(l, 0.2, a, -0.0035), _on(l, 0.15, a, 0.0035)] if i % 2 == 0 else [_on(l, 0.13, a, -0.0035)]
			for q: Array in [[0.37, 0.0092], [0.45, 0.0046], [e - 0.03, 0.0034], [(e + stop) * 0.5, -0.0006], [stop, -0.0008]]:
				pts.append(skull + (n0 * cos(q[0]) + g * sin(q[0])) * (SKULL + float(q[1])))
			return _by_length(K.spline(pts, 36), 40)
		var mid: Array = line.call(d[0])
		var left: Array = line.call(float(d[0]) - 0.1)
		var right: Array = line.call(float(d[0]) + 0.1)
		_run(b, func(u: float) -> Array:
			var k := clampi(roundi(u * 40.0), 0, 40)
			var down := ((mid[mini(k + 2, 40)] as Vector3) - (mid[maxi(k - 2, 0)] as Vector3)).normalized()
			var n := ((right[k] as Vector3) - (left[k] as Vector3)).cross(down).normalized()
			return [mid[k], n if n.dot((mid[k] as Vector3) - skull) > 0.0 else -n, down, 0.05], float(d[2]) * 1.15, float(d[3]) * 1.1, d[4])


# The same line at n + 1 points evenly along it.
static func _by_length(path: Array, n: int) -> Array:
	var acc := [0.0]
	for i in range(1, path.size()):
		acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	var out := []
	var i := 0
	for j in n + 1:
		var want := float(acc[-1]) * j / n
		while i < path.size() - 2 and float(acc[i + 1]) < want:
			i += 1
		out.append((path[i] as Vector3).lerp(path[i + 1], clampf((want - float(acc[i])) / maxf(float(acc[i + 1]) - float(acc[i]), 1e-6), 0.0, 1.0)))
	return out


# A drip that lets go of the candle and hangs straight down, thin in its middle, a bead at its end.
static func _hanging(b, l: Dictionary, t: float, a: float, len: float, r: float) -> void:
	var p := _on(l, t, a, -0.001)
	var out := _seek(l, t, a)[1] as Vector3
	var rad := [[0.0, 1.5], [0.2, 1.05], [0.5, 0.72], [0.72, 0.85], [0.87, 1.12], [0.96, 0.8], [1.0, 0.2]]
	b.group()
	C.stem(b, [p, p + out * 0.0055 + Vector3(0, -0.002, 0), p + out * 0.0075 + Vector3(0, -len * 0.5, 0), p + out * 0.0078 + Vector3(0, -len, 0)], 8, 5,
			func(q: float) -> float: return r * K.curve(rad, q), Color.WHITE, 3.0)
	# (stem() put how far down the drip in UV2: the wax wants how far up the candle)
	for i in range(b.uv2.size() - 1, -1, -1):
		if b.grp[i] != b.cur_grp:
			break
		b.uv2[i] = Vector2(t, 0.6)


# ---------------- shader ----------------

const WAX := """
uniform vec3 black; uniform vec3 plum; uniform vec3 warm; uniform vec3 gold; uniform vec3 flame;
varying vec3 on;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	on = NORMAL;
}
void fragment() {
	float t = UV2.x;
	float thick = UV2.y;
	vec3 c;
	if (pt > 1.5 && pt < 2.5) {
		// the wick: charred, an ember at its end
		c = mix(vec3(0.05, 0.04, 0.045), vec3(1.0, 0.36, 0.08), smoothstep(0.8, 1.0, t));
		ALBEDO = lin(c);
		EMISSION = lin(c) * smoothstep(0.7, 1.0, t) * 1.6;
		ROUGHNESS = 0.9;
	} else {
		// soft lumps, and faint flow lines down the wax
		float lump = n3(rp * 85.0);
		float fine = n3(rp * vec3(380.0, 90.0, 380.0));
		NORMAL = relief(VERTEX, NORMAL, lump * 0.00045 + fine * 0.0001);
		float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		float sky = smoothstep(0.0, 0.95, rr.y);
		// black in the thick of it, plum-gray where it turns away or faces the light
		c = mix(black, plum, 0.05 + 0.24 * sky + 0.36 * pow(1.0 - face, 2.4) + 0.1 * lump * thick);
		c *= 0.9 + 0.2 * fine;
		c *= 1.0 - 0.5 * smoothstep(0.14, 0.0, thick);
		// the flame: its light through the wax just under it, deep red where the wax is thick, and on whatever faces it
		vec3 f = flame * vec3(rp.x < 0.0 ? -1.0 : 1.0, 1.0, 1.0) - rp;
		float d = length(f);
		float breath = 0.94 + 0.06 * sin(TIME * 1.3 + sign(rp.x));
		float through = exp(-max(d - 0.026, 0.0) / 0.011) * breath;
		float lit = max(dot(normalize(on), f / d), 0.0) * 0.001 / (d * d + 0.0005) * breath;
		vec3 g = lin(warm) * through * (0.35 + 0.65 * face) * (1.2 - 0.7 * thick) * 0.5 + lin(gold) * through * through * through * 0.4 + lin(gold) * lit * 0.16;
		c = mix(c, black, 0.6 * through);
		ALBEDO = lin(c);
		EMISSION = lin(c) * 0.1 + g;
		ROUGHNESS = 0.2 + 0.16 * lump;
		SPECULAR = 0.5;
	}
}
"""
