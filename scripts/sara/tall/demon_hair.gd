# The owner-only demon's hair and makeup: a sleek deep blue-violet cap parted down the back, high pigtails under her horns'
# arches with short spikes at the ties, jagged bangs, long strands and a thin braid before each ear; plum-black smoke round
# the eyes, a winged liner, thin black brows, oxblood lips; three tiny steel studs (two at her left brow, one in the nose).
# demon_head.gd puts it on her. Her face, skin and eye color are vesper_head.gd's mesh and shader: makeup() swaps some of
# its lines (SWAPS: each must be there exactly once).
#
#   cap(), locks(), bits(), ears()   the meshes, skinned to the head (what hangs down goes over to the chest)
#   material(), bits_material(), makeup(palette)
#
# About 21,000 triangles near by, 5,500 and 2,500 further away (lean_bag.gd). A braid is three strands near by; further off
# it is one plain tube its shader draws the plait on. "D" = design space (head centre DC, grown by VH.grow at the end),
# "M" = model space at rest.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const VH = preload("res://scripts/tall/vesper_head.gd")
const AH = preload("res://scripts/sara/tall/angel_head.gd")
const Lean = preload("res://scripts/sara/tall/lean_bag.gd")

# Her ears and hairline: where the angel's were until Jan 1 (the angel's moved forward; here the strands and braids hang before them).
const EAR := Vector3(0.103, -0.02, -0.03)
const HAIRLINE := [[0.0, 0.09], [0.6, 0.076], [1.0, 0.05], [1.25, 0.018], [1.4, 0.008], [1.58, 0.02],
		[1.8, 0.004], [2.05, -0.04], [2.35, -0.086], [2.7, -0.1], [3.1416, -0.104]]
const DC := VH.DC
const TIE := Vector3(0.109, 2.192, -0.054)      # M, where her left pigtail is tied
const LINKS := 11.0                             # how often a braid's strands cross over
const FLAT := [0, 1, 3, 4]                      # the columns of a six-sided lock its simpler version keeps: both edges, one above, one below
static var _cache := {}


static func ungrow(m: Vector3) -> Vector3:
	return VH.PIVOT + (m - VH.PIVOT) / VH.GROW


static func tie_dir(s: float) -> Vector3:
	return ((ungrow(TIE) - DC) * Vector3(s, 1, 1)).normalized()


# ---------------- the cap ----------------

static func line_at(a: float) -> float:
	return K.profile(HAIRLINE, absf(a))


# D, from DC: the hair's surface that way
static func cap_r(d: Vector3) -> Vector3:
	var p := VH._head_fast(d)
	var line := line_at(atan2(p.x, p.z))
	var m := smoothstep(line - 0.008, line + 0.008, p.y + 0.0081)
	var vol := 0.008 + 0.009 * smoothstep(-0.3, 0.9, d.y) + 0.004 * smoothstep(0.1, -0.7, d.z)
	var s := -1.0 if p.x < 0.0 else 1.0
	var td := tie_dir(s)
	vol += 0.013 * exp(-(d - td).length_squared() / 0.07)
	vol *= lerpf(0.2, 1.0, smoothstep(line, line + 0.035, p.y))
	# the part: from the middle of the crown down the back
	vol -= 0.0065 * exp(-pow(p.x / 0.0055, 2.0)) * maxf(smoothstep(0.6, 0.95, d.y), smoothstep(0.0, -0.4, d.z))
	# soft ridges drawn up to the tie
	var e1 := td.cross(Vector3.BACK).normalized()
	var e2 := td.cross(e1)
	var vv := (d - td * d.dot(td)).normalized()
	var phi := atan2(vv.dot(e2), vv.dot(e1))
	var th := acos(clampf(d.dot(td), -1.0, 1.0))
	vol += 0.0028 * pow(0.5 + 0.5 * cos(phi * 13.0 + 1.3 * sin(phi * 3.0) + 0.6 * sin(th * 4.0 + s)), 1.5) * smoothstep(0.15, 0.5, th) * smoothstep(line, line + 0.03, p.y)
	return p + d * lerpf(-0.012, vol, m)


static func cap() -> ArrayMesh:
	if _cache.has("cap"):
		return _cache["cap"]
	var b := Lean.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0.4, 1.0, 0, 0), 1.0)
	var lat := 18
	var lon := 96
	var rows := []
	for i in lat + 1:
		rows.append([])
	for j in lon:
		# (closer together at the middle of the front and the back: the part is 5 mm wide)
		var ph := TAU * j / lon
		ph -= 0.22 * sin(2.0 * ph)
		var dir := Vector3(sin(ph), 0, cos(ph))
		var line := line_at(ph if ph <= PI else TAU - ph)
		var e0 := _height(dir, line, -PI * 0.5, PI * 0.5)
		for i in lat + 1:
			var e := lerpf(e0, PI * 0.5, pow(float(i) / lat, 0.85))
			rows[i].append(DC + cap_r(dir * cos(e) + Vector3.UP * sin(e)))
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)
	b.net(0, lat + 1, lon, true, [[2, 2], [3, 4]])
	VH._grow(b, 0)
	_cache["cap"] = b.finish(0.0014, 0.004, true, VH._renormal)
	return _cache["cap"]


# The angle up at which the head is `y` high (from DC) on the side `dir`.
static func _height(dir: Vector3, y: float, lo: float, hi: float) -> float:
	for k in 22:
		var mid := (lo + hi) * 0.5
		if VH._head_fast(dir * cos(mid) + Vector3.UP * sin(mid)).y < y:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


# D: the point over the head at azimuth a (0 the front, + her left) and height y from DC, `lift` off the hair or skin
static func over(a: float, y: float, lift: float) -> Vector3:
	var dir := Vector3(sin(a), 0.0, cos(a))
	var e := _height(dir, y, -1.4, 1.55)
	var d := dir * cos(e) + Vector3.UP * sin(e)
	var h := VH._head_fast(d)
	var c := cap_r(d)
	return DC + (h if h.length() > c.length() else c) + d * lift


# ---------------- locks ----------------

# A lock along `path`, flat side to `up`: w(t) wide, h(t) thick. COLOR: r its seed, g how much light reaches it, a 1 = a lock.
# thin: as Bag.net takes it.
static func lock(b, path: Array, up: Vector3, w: Callable, h: Callable, seed: float, lit: float, sides: int, thin: Array) -> void:
	b.paint(Color(seed, lit, 0, 1), 1.0)
	var fr := K.frames(path, up)
	var rings := []
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		var ww := float(w.call(t)) * 0.5
		var hh := float(h.call(t)) * 0.5
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((path[i] as Vector3) + (fr[i][0] as Vector3) * cos(a) * ww + (fr[i][1] as Vector3) * sin(a) * hh)
		rings.append(ring)
	b.pipe(rings, thin)


# Every second point: the paths are worked out finer than they are drawn.
static func half(p: Array) -> Array:
	var out := []
	for i in range(0, p.size(), 2):
		out.append(p[i])
	return out


static func _weights(p: Vector3) -> Dictionary:
	var c := 0.92 * smoothstep(2.02, 1.93, p.y)
	return {"head": 1.0 - c, "chest": c}


# Everything but the cap: one mesh, one draw.
static func locks() -> ArrayMesh:
	if not _cache.has("locks"):
		var b := Lean.Bag.new()
		b.use(K.HEAD)
		_bangs(b)
		VH._grow(b, 0)
		b.use(_weights)
		for s: float in [-1.0, 1.0]:
			_tail(b, s)
			_spikes(b, s)
			_strands(b, s)
			_braid(b, s)
		_cache["locks"] = b.finish(0.0016, 0.0045, true)
	return _cache["locks"]


# Jagged bangs: an under row, shorter and wide, and the long pointed ones over it. D.
static func _bangs(b) -> void:
	var mk := func(a0: float, a1: float, top: float, tip: float, wide: float, lift: float, seed: float, lit: float, far: bool) -> void:
		var path := []
		for i in 8:
			var t := i / 7.0
			var y := lerpf(top, tip, pow(t, 0.92))
			var a := lerpf(a0, a1, t * t) + 0.012 * sin(t * 7.0 + seed * 20.0)
			path.append(over(a, y, lerpf(-0.0035, lift, smoothstep(0.0, 0.3, t)) + 0.004 * sin(PI * minf(t * 1.1, 1.0)) - 0.002 * smoothstep(0.75, 1.0, t)))
		var up := Vector3(sin(a0), 0.55, cos(a0)).normalized()
		lock(b, path, up, func(t: float) -> float: return wide * 1.42 * (0.55 + 0.45 * smoothstep(0.0, 0.3, t)) * minf(1.0, (1.0 - t) / 0.42) + 0.0005,
				func(t: float) -> float: return 0.0085 * (1.0 - 0.75 * t) * smoothstep(-0.12, 0.1, t) + 0.0006, seed, lit, 6, [[2, FLAT], [4, FLAT] if far else []])
	# the under row
	for i in 11:
		var a := lerpf(-0.98, 0.98, i / 10.0)
		mk.call(a * 0.86, a, 0.128 - 0.012 * absf(a), 0.056 - 0.012 * absf(a) + 0.01 * (K.hash1(i * 5.3) - 0.5), 0.034, 0.0035, 0.2 + 0.05 * i, 0.62, false)
	# the long ones: [azimuth, tip's height, width], uneven, longest at the temples
	for q: Array in [[-1.08, -0.034, 0.024], [-0.93, 0.004, 0.026], [-0.78, 0.03, 0.021], [-0.62, 0.041, 0.027], [-0.45, 0.034, 0.02], [-0.32, 0.05, 0.022], [-0.17, 0.037, 0.024],
			[-0.04, 0.047, 0.018], [0.09, 0.033, 0.024], [0.24, 0.048, 0.02], [0.37, 0.036, 0.025], [0.53, 0.053, 0.021], [0.67, 0.051, 0.02], [0.83, 0.026, 0.021], [0.96, -0.004, 0.025], [1.1, -0.03, 0.023]]:
		var a: float = q[0]
		var sd := K.hash1(a * 31.0)
		mk.call(a * 0.82, a + 0.05 * (sd - 0.35) * (1.0 if a > 0.0 else -1.0), 0.134 - 0.016 * absf(a) + 0.006 * sd, q[1], q[2], 0.0068 + 0.002 * sd, sd, 1.0, true)
	# a few hairs that went their own way
	for q: Array in [[-0.55, 0.026, 0.004], [0.16, 0.029, 0.0035], [0.86, 0.012, 0.004], [-0.25, 0.03, 0.003]]:
		mk.call(float(q[0]) * 0.8, float(q[0]) + 0.05, 0.12, q[1], q[2], 0.0105, K.hash1(q[0]), 1.0, false)


# One high pigtail: nineteen locks round seven that only fill it. M.
static func _tail(b, s: float) -> void:
	var guide := [Vector3(0.0, 0, 0), Vector3(0.034, 0.012, 0.0), Vector3(0.063, -0.028, 0.006), Vector3(0.068, -0.115, 0.018), Vector3(0.06, -0.205, 0.046),
			Vector3(0.052, -0.28, 0.096), Vector3(0.045, -0.36, 0.142), Vector3(0.036, -0.45, 0.178), Vector3(0.028, -0.54, 0.2), Vector3(0.024, -0.6, 0.206)]
	var g := K.spline(guide, 90)
	for i in 26:
		var h := func(k: float) -> float: return K.hash1(i * 3.71 + k * 17.3 + s * 5.0)
		var under := i < 7
		var ang := TAU * (i * 0.381966) + s
		var rad := sqrt((i + 0.5) / 26.0)
		var end: float = lerpf(0.62, 1.0, pow(h.call(1.0), 0.8)) if not under else lerpf(0.8, 0.97, h.call(1.0))
		var n := 34
		var path := []
		for j in n + 1:
			var t := float(j) / n * end
			var p := _along(g, t)
			var open := smoothstep(0.0, 0.2, t) * (0.75 + 0.4 * smoothstep(0.4, 1.0, t))
			# spread: across (out and fore-aft) round the middle strand, slack waves of its own
			var o := Vector3(cos(ang) * 0.05, 0.0, sin(ang) * 0.066) * rad * open
			o.y += 0.012 * cos(ang) * open * smoothstep(0.3, 0.05, t)
			var wv := smoothstep(0.12, 0.6, t)
			o.x += 0.021 * sin(t * 12.5 + float(h.call(2.0)) * 6.28) * wv
			o.z += 0.018 * sin(t * 11.0 + float(h.call(3.0)) * 6.28) * wv
			p = (TIE + p + o) * Vector3(s, 1, 1)
			# clear of the horn's arch: nothing higher than its belly
			if absf(p.x) > 0.12:
				p.y = minf(p.y, 2.232)
			p = VH._clear(p, 0.028 + 0.016 * float(h.call(5.0)))
			# flick out at the end
			p.x += s * 0.014 * smoothstep(0.86, 1.0, t / end) * (float(h.call(6.0)) * 2.0 - 0.7)
			path.append(p)
		path = half(smooth(path, 5))
		var ww: float = lerpf(0.03, 0.058, h.call(4.0)) * (1.15 if under else 1.03)
		if under:
			path = half(path)
		lock(b, path, Vector3(s * 0.7, 0.7, 0.1).normalized(), func(t: float) -> float: return ww * (0.42 + 0.58 * smoothstep(0.0, 0.16, t)) * pow(maxf(1.0 - pow(t, 2.2), 0.0), 0.8) + 0.0007,
				func(t: float) -> float: return 0.0125 * (0.8 + 0.2 * smoothstep(0.0, 0.2, t)) * pow(maxf(1.0 - pow(t, 2.4), 0.0), 0.7) + 0.0006, h.call(9.0), lerpf(0.55, 1.0, smoothstep(0.35, 0.95, rad)),
				4 if under else 6, [[2, 1], [4, 1]] if under else [[2, FLAT], [4, FLAT]])


# Short spikes fanning at the tie, bent down at their ends: [out, up, fore-aft, length]. M.
static func _spikes(b, s: float) -> void:
	for q: Array in [[1.0, 0.34, 0.1, 0.125], [1.0, 0.2, 0.42, 0.115], [0.95, 0.05, -0.35, 0.13], [1.0, 0.3, -0.18, 0.15], [0.8, -0.1, 0.65, 0.1], [0.85, 0.12, -0.65, 0.12],
			[1.0, 0.05, 0.12, 0.155], [0.55, 0.15, -0.95, 0.11], [0.9, -0.22, 0.3, 0.13], [0.95, -0.2, -0.3, 0.14], [0.7, 0.38, 0.35, 0.07]]:
		var d := Vector3(q[0], q[1], q[2]).normalized()
		var ln: float = float(q[3]) * 1.25
		var path := []
		for j in 7:
			var t := j / 6.0
			var p := TIE + Vector3(0.004, 0.004, 0) + d * ln * t + Vector3(0.01, -0.62, 0.0) * ln * t * t * (0.6 + 0.5 * absf(float(q[2])))
			if p.x > 0.125:
				p.y = minf(p.y, 2.236)
			path.append(p * Vector3(s, 1, 1))
		var sd := K.hash1(ln * 91.0 + float(q[2]) * 7.0 + s)
		lock(b, path, Vector3(0, 1, 0), func(t: float) -> float: return 0.03 * (0.5 + 0.5 * smoothstep(0.0, 0.3, t)) * pow(maxf(1.0 - pow(t, 1.7), 0.0), 0.9) + 0.0005,
				func(t: float) -> float: return 0.009 * (1.0 - 0.8 * t) + 0.0004, sd, 0.95, 4, [[2, 1], [3, 1]])


# The strands before the ear, along her cheek to the collarbone. M.
static func _strands(b, s: float) -> void:
	for q: Array in [[1.2, 0.03, 0.02, 0.022, 0.0], [1.12, 0.042, 0.012, 0.019, 0.05], [1.3, 0.02, 0.026, 0.017, -0.06]]:
		var a0: float = q[0]
		var path := []
		var c := [VH.grow(over(a0 * s, 0.095, -0.003)), VH.grow(over(a0 * s, 0.05, 0.002)), VH.grow(over(a0 * s, -0.005, 0.006)), Vector3(s * (0.1 + float(q[2]) * 0.6), 2.035, 0.052 + float(q[1]) * 0.4),
				Vector3(s * (0.098 + float(q[2])), 1.965, 0.052 + float(q[1]) * 0.4), Vector3(s * (0.1 + float(q[2])), 1.9, 0.085), Vector3(s * (0.104 + float(q[2])), 1.83 + float(q[4]), 0.12), Vector3(s * (0.098 + float(q[2])), 1.76 + float(q[4]), 0.145)]
		for p: Vector3 in K.spline(c, 34):
			path.append(VH._clear(p, 0.027))
		path = half(smooth(path, 3))
		var ww: float = float(q[3]) * 1.39
		lock(b, path, Vector3(s, 0.2, 0.4).normalized(), func(t: float) -> float: return ww * (0.6 + 0.4 * smoothstep(0.0, 0.2, t)) * pow(maxf(1.0 - pow(t, 2.4), 0.0), 0.85) + 0.0006,
				func(t: float) -> float: return 0.0078 * (1.0 - 0.7 * t) + 0.0005, K.hash1(a0 * 13.0 + s), 0.9, 6, [[2, FLAT], [4, FLAT]])


# Evened out: the ends stay, everything between is drawn toward its neighbors.
static func smooth(p: Array, times: int) -> Array:
	for k in times:
		var q := p.duplicate()
		for i in range(1, p.size() - 1):
			q[i] = (p[i] as Vector3) * 0.5 + ((p[i - 1] as Vector3) + p[i + 1]) * 0.25
		p = q
	return p


static func _along(p: Array, u: float) -> Vector3:
	var f := clampf(u, 0.0, 1.0) * (p.size() - 1)
	var i := mini(int(f), p.size() - 2)
	return (p[i] as Vector3).lerp(p[i + 1], f - i)


# A thin braid of three before the ear, down to the chest. M.
static func _braid(b, s: float) -> void:
	var a := 1.32 * s
	var c := [VH.grow(over(a, 0.1, 0.001)), VH.grow(over(a, 0.05, 0.008)), VH.grow(over(a, 0.0, 0.012)), Vector3(s * 0.119, 2.03, 0.044), Vector3(s * 0.121, 1.96, 0.054),
			Vector3(s * 0.122, 1.89, 0.088), Vector3(s * 0.12, 1.81, 0.125), Vector3(s * 0.112, 1.74, 0.15)]
	var mid := []
	for p: Vector3 in K.spline(c, 88):
		mid.append(VH._clear(p, 0.038))
	mid = smooth(mid, 9)
	var fr := K.frames(mid, Vector3(s, 0.1, 0.35).normalized())
	for k in 3:
		var path := []
		for i in mid.size():
			var t := float(i) / (mid.size() - 1)
			var th := t * TAU * LINKS + TAU * k / 3.0
			var r := 0.0068 * (1.0 - 0.35 * t)
			path.append((mid[i] as Vector3) + (fr[i][0] as Vector3) * sin(th) * r + (fr[i][1] as Vector3) * sin(th * 2.0) * r * 0.5)
		lock(b, path, Vector3(s, 0, 0.3).normalized(), func(t: float) -> float: return 0.0128 * (1.0 - 0.35 * t), func(t: float) -> float: return 0.0112 * (1.0 - 0.35 * t), 0.3 + 0.2 * k, 1.0, 4, [[], []])
	# further away: one tube round all three (COLOR.b 1: its shader draws the strands on it)
	var from: int = b.idx.size()
	b.paint(Color(0.5, 1.0, 1.0, 1), 1.0)
	var rings := []
	for i in range(0, mid.size(), 4):
		var t := float(i) / (mid.size() - 1)
		var ring := []
		for j in 6:
			var an := TAU * j / 6.0
			ring.append((mid[i] as Vector3) + ((fr[i][0] as Vector3) * cos(an) * 0.0125 + (fr[i][1] as Vector3) * sin(an) * 0.0082) * (1.0 - 0.35 * t))
		rings.append(ring)
	b.pipe(rings, [[1, FLAT], [3, FLAT]])
	b.only_far(from)
	# its loose end
	for k in 4:
		var e: Vector3 = mid[-1]
		var path := []
		for j in 5:
			var t := j / 4.0
			path.append(VH._clear(e + Vector3(s * (0.006 * (k - 1.5)) * t, -0.045 * t - 0.008 * k * t, 0.006 * t), 0.036))
		lock(b, path, Vector3(0, 0, 1), func(t: float) -> float: return 0.009 * (1.0 - t * t) + 0.0005, func(t: float) -> float: return 0.006 * (1.0 - t) + 0.0005, 0.2 * k, 1.0, 4, [[2, 1], []])


# ---------------- small things ----------------

# A small ear, its face turned out and a little forward, the top leaning back; a soft bowl inside the rim, a lobe.
static func _ear(b, s: float) -> void:
	var c: Vector3 = DC + AH._head_r((EAR * Vector3(s, 1, 1)).normalized())   # (on the skin)
	var out := Vector3(s, 0.0, 0.3).normalized()
	var up := Vector3(0.0, 1.0, -0.22).normalized()
	up = (up - out * up.dot(out)).normalized()
	var fwd := out.cross(up) * s
	b.blob(c, 8, 12, func(d: Vector3) -> Vector3:
		var u := d.x * s          # out
		var v := d.y              # up
		var w := d.z              # forward
		var lobe := lerpf(0.72, 1.0, smoothstep(-0.9, 0.1, v))
		var bowl := 0.0045 * maxf(0.0, 1.0 - (v * v + w * w) / 0.55) if u > 0.0 else 0.0
		return out * (u * 0.0105 - bowl + 0.003) + up * (v * 0.026) + fwd * (w * 0.0155 * lobe))


static func ears() -> ArrayMesh:
	if not _cache.has("ears"):
		var b := K.Bag.new()
		b.use(K.HEAD)
		b.paint(Color(0.5, 1, 1), 0.0)
		for s: float in [-1.0, 1.0]:
			b.group()
			_ear(b, s)
		VH._grow(b, 0)
		_cache["ears"] = b.commit()
	return _cache["ears"]


# D: on her face, in front, at (x, y) from DC
static func on_face(x: float, y: float, lift: float) -> Vector3:
	var z := 0.12
	for i in 14:
		var p := VH._head_r(Vector3(x, y, z).normalized())
		z += p.length() - Vector3(x, y, z).length()
	return DC + Vector3(x, y, z) + Vector3(x, y, z).normalized() * lift


# The studs (part 0: steel) and the ties (part 1: black cord).
static func bits() -> ArrayMesh:
	if _cache.has("bits"):
		return _cache["bits"]
	var b := Lean.Bag.new()
	b.use(K.HEAD)
	b.paint(Color.WHITE, 0.0)
	for q: Array in [[0.0592, 0.0425, 0.0021], [0.0625, 0.0268, 0.0021], [0.0128, VH.NOSE_Y - 0.0005, 0.0015]]:
		var from := b.idx.size()
		b.group()
		b.blob(on_face(q[0], q[1], 0.0006), 5, 7, func(d: Vector3) -> Vector3: return d * float(q[2]))
		b.keep(from, true, false)
	VH._grow(b, 0)
	b.paint(Color.WHITE, 1.0)
	for s: float in [-1.0, 1.0]:
		var ax := Vector3(s * 0.95, 0.3, 0.0).normalized()
		var u := ax.cross(Vector3.BACK).normalized()
		for k in 3:
			b.loop(TIE * Vector3(s, 1, 1) + ax * (0.004 + 0.0055 * k), u, ax.cross(u), 0.0175, 0.0175, 0.0036, 14, 5, [[2, 1], [2, 2]])
	_cache["bits"] = b.finish(0.0014, 0.004, true)
	return _cache["bits"]


static func material() -> ShaderMaterial:
	return K.material("sara_demon_hair", HAIR)


static func bits_material() -> ShaderMaterial:
	return K.material("sara_demon_headbits", BITS)


# ---------------- makeup ----------------

# Vesper's face shader with these lines of it swapped; palette: her keys, as seen.
static func makeup(pal: Dictionary) -> ShaderMaterial:
	if not _cache.has("code"):
		var ha := []
		var hy := []
		for r in HAIRLINE:
			ha.append("%.4f" % r[0])
			hy.append("%.4f" % r[1])
		var v := VH._v3(DC)
		var code: String = VH.SHADER.replace("\r", "").replace("$DC", v).replace("$EYE", "vec2(%.5f, %.5f)" % [VH.EYE.x, VH.EYE.y]).replace("$WEYE", "%.5f" % VH.EYE_W) \
				.replace("$PART_X", "%.4f" % VH.PART_X).replace("$PART_A", VH._v3(VH._part_dir(0.0))).replace("$PART_B", VH._v3(VH._part_dir(1.0))) \
				.replace("$PART_N", VH._v3(VH._part_dir(0.0).cross(VH._part_dir(1.0)).normalized())).replace("$NOSE_Y", "%.4f" % VH.NOSE_Y).replace("$MOUTH_Y", "%.4f" % VH.MOUTH_Y) \
				.replace("$MOUTH_W", "%.4f" % VH.MOUTH_W).replace("$SMILE", "%.4f" % VH.SMILE).replace("$CHIN_Y", "%.4f" % VH.CHIN_Y).replace("$PIVOT", VH._v3(VH.PIVOT)) \
				.replace("$GROW", "%.5f" % VH.GROW).replace("$HL_N", str(HAIRLINE.size())).replace("$HL_A", ", ".join(ha)).replace("$HL_Y", ", ".join(hy))
		for q: Array in SWAPS:
			if code.count(q[0]) != 1:
				push_error("makeup: %d x %s" % [code.count(q[0]), q[0]])
			code = code.replace(q[0], q[1])
		_cache["code"] = "shader_type spatial;\nrender_mode diffuse_burley;\n" + code
	var params := {}
	for k in VH.PALETTE:
		params[k + "_col"] = Color(pal.get(k, VH.PALETTE[k]))
	return K.material("sara_demon_face", _cache["code"], params)


const SWAPS := [
	# (the ears stand free now: no hair painted on them, no sweep on her right)
	["if (q.y > -0.14) {", "if (q.y > -0.14 && vcol.r > 0.75) {"],
	["float sweep_drop(float a) { return (0.016", "float sweep_drop(float a) { return 0.0 * (0.016"],
	# liner: heavier, with a wing
	["float lw = mix(0.0024, 0.0046, smoothstep(-0.6, 1.0, t));", "float lw = mix(0.003, 0.0062, smoothstep(-0.7, 1.0, t));"],
	["vec2 b = vec2(W + 0.0042, tilt(1.0) + 0.0030);", "vec2 b = vec2(W + 0.0125, tilt(1.0) + 0.0082);"],
	["mix(0.0013, 0.0002, hk), 0.0002)", "mix(0.0024, 0.0002, hk), 0.0002)"],
	["float low_line = band(q.y - lo + 0.0004, 0.00045) * smoothstep(-0.5, 0.4, t)", "float low_line = band(q.y - lo + 0.0006, 0.00095) * smoothstep(-0.95, -0.2, t)"],
	["* (1.0 - smoothstep(W * 0.95, W * 1.02, abs(q.x))) * 0.6;", "* (1.0 - smoothstep(W * 0.97, W * 1.03, abs(q.x))) * 0.95;"],
	["float len = 0.0022 + 0.0018 *", "float len = 0.0028 + 0.0024 *"],
	# smoky plum-black round the eye
	["on_lid * mix(0.3, 0.62, smoothstep(-0.6, 1.0, lt)));", "on_lid * mix(0.75, 0.95, smoothstep(-0.8, 0.6, lt)));"],
	["c = mix(c, vec3(0.78, 0.55, 0.3), gold * 0.32);", "c = mix(c, vec3(0.42, 0.2, 0.42), gold * 0.3);"],
	["c = mix(c, lids_col * 0.8, smoke * 0.4);", """c = mix(c, lids_col * 0.8, smoke * 0.8);
	{
		float sock = gs(vec2(q.x - 0.0055, q.y - 0.0072), vec2(0.0285, 0.0098)) * smoothstep(-0.004, 0.003, q.y - lid_lo(lt));
		c = mix(c, vec3(0.2, 0.075, 0.17), clamp(sock * 1.25, 0.0, 1.0) * 0.74 * smoothstep(1.52, 1.08, q.x / EYE_W));
		float outer = gs(vec2(q.x - EYE_W * 1.12, q.y - 0.0055), vec2(0.0125, 0.0075));
		c = mix(c, vec3(0.1, 0.03, 0.09), outer * 0.5 * smoothstep(1.5, 1.08, q.x / EYE_W));
		float under = gs(vec2(q.x - 0.0045, q.y - lid_lo(lt) + 0.0022), vec2(0.0225, 0.0038)) * smoothstep(0.001, -0.001, q.y - lid_lo(lt));
		c = mix(c, vec3(0.15, 0.045, 0.12), under * 0.7);
	}"""],
	# brows: thinner, sharper, black
	["float bw = mix(0.0056, 0.0012,", "float bw = mix(0.0038, 0.0008,"],
	["float arch = 0.0058 * exp(-pw((bt - 0.3) / 0.8, 2.0)) - 0.0026 *", "float arch = 0.0074 * exp(-pw((bt - 0.42) / 0.75, 2.0)) - 0.0034 *"],
	["mix(brows_col * 1.6, brows_col * 0.8, hairs), clamp(brow, 0.0, 1.0) * 0.94)", "mix(brows_col * 1.4, brows_col * 0.7, hairs), clamp(brow * 1.15, 0.0, 1.0) * 0.96)"],
	# a cooler hollow under the cheekbones, no freckles
	["c *= mix(vec3(1.0), shade, 0.4 * gs(vec2(ax - 0.072, f.y + 0.03), vec2(0.02, 0.014)));", "c *= mix(vec3(1.0), vec3(0.7, 0.6, 0.66), 0.4 * gs(vec2(ax - 0.074, f.y + 0.034 - 0.35 * (ax - 0.074)), vec2(0.021, 0.0115)));"],
	["c = mix(c, blush_col, bl * 0.1);", "c = mix(c, blush_col, bl * 0.04);"],
	["float fd = freckles(f, halo);", "float fd = freckles(f, halo) * 0.0; halo = 0.0;"],
	# lips: nearly opaque oxblood
	["if (lower > 0.4) { rough = 0.26; spec = 0.58; }", "if (lower > 0.4) { rough = 0.4; spec = 0.22; }"],
	["if (upper > 0.4) { rough = 0.36; spec = 0.5; }", "if (upper > 0.4) { rough = 0.5; spec = 0.16; }"],
	["c = mix(c, lu, upper * 0.88);", "c = mix(c, lu, upper * 0.97);"],
	["c = mix(c, ll, lower * 0.86);", "c = mix(c, ll, lower * 0.97);"],
	["c = mix(c, vec3(0.95, 0.78, 0.8), gs(vec2(f.x + 0.003, f.y - my + 0.0044), vec2(0.0065, 0.0016)) * 0.3 * lower);", "c = mix(c, vec3(0.72, 0.3, 0.36), gs(vec2(f.x + 0.003, f.y - my + 0.0044), vec2(0.0065, 0.0016)) * 0.34 * lower);"],
]


# ---------------- the hair's shader ----------------

# UV.y along a lock, UV.x round it; COLOR.r seed, g light, a 1 a lock, 0 the cap (its strands drawn round the tie), b 1 a braid from
# further away. CUSTOM0.xyz the rest place, M.
const HAIR := "shader_type spatial;\nrender_mode diffuse_burley;\n" + """
varying vec3 rp; varying vec4 vc;
void vertex() { rp = CUSTOM0.xyz; vc = COLOR; }
float h1(float x) { return fract(sin(x * 91.3458) * 47453.5453); }
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
vec3 dir_of(vec3 pos, vec3 n, float v) {
	vec3 a = dFdx(pos); vec3 b = dFdy(pos); vec3 t = cross(b, n) * dFdx(v) + cross(n, a) * dFdy(v); float l = length(t);
	return l > 1e-14 ? t / l : normalize(cross(n, vec3(1.0, 0.01, 0.0)));
}
float kk(vec3 t, vec3 n, vec3 v, vec3 l, float shift, float ex) {
	vec3 ts = normalize(t + n * shift); float th = dot(ts, normalize(l + v));
	return pow(sqrt(max(1.0 - th * th, 0.0)), ex) * smoothstep(-0.1, 0.4, dot(n, l));
}
// strands: fine lines `s` across, broken along `y`, faded out where they are finer than a pixel
float strands(float s, float y, float sd) {
	float a = n3(vec3(s, y * 2.2, sd * 31.0)); float b = n3(vec3(s * 2.7, y * 3.7, sd * 57.0 + 9.0));
	return mix(0.5, a, 1.0 - smoothstep(0.35, 1.0, fwidth(s))) * 0.6 + mix(0.5, b, 1.0 - smoothstep(0.35, 1.0, fwidth(s) * 2.7)) * 0.4;
}
const vec3 TIE = vec3(0.109, 2.192, -0.054); const vec3 MID = vec3(0.0, 2.0866, 0.014);
void fragment() {
	vec3 n = normalize(NORMAL); vec3 v = normalize(VIEW);
	vec3 li = normalize((VIEW_MATRIX * vec4(0.25, 0.92, 0.3, 0.0)).xyz); vec3 li2 = normalize((VIEW_MATRIX * vec4(-0.2, 0.75, -0.62, 0.0)).xyz);
	float st; float al; float lit = vc.g; float seed = vc.r; float deep = 0.0;
	if (vc.a < 0.5) {
		float sd = rp.x < 0.0 ? -1.0 : 1.0; vec3 q = normalize((rp - MID) * vec3(sd, 1.0, 1.0)); vec3 ax = normalize(TIE - MID);
		vec3 e1 = normalize(cross(ax, vec3(0.0, 0.0, 1.0))); vec3 e2 = cross(ax, e1);
		float th = acos(clamp(dot(q, ax), -1.0, 1.0)); float phi = atan(dot(q, e2), dot(q, e1));
		al = th;
		float s1 = phi * 46.0; float fw = fwidth(phi) > 1.0 ? 1.0 : 0.0;
		st = mix(strands(s1, th * 2.0, sd + 3.0), 0.5, fw);
		// between the horns, in front: straight down to the bangs
		float az = atan(rp.x, rp.z - 0.014); float fr = smoothstep(0.03, 0.07, rp.z) * smoothstep(0.09, 0.05, abs(rp.x));
		st = mix(st, strands(az * 60.0, rp.y * 14.0, 2.0), fr); al = mix(al, rp.y * 8.0, fr);
		deep = exp(-pow(rp.x / 0.004, 2.0)) * smoothstep(0.02, -0.03, rp.z) * 0.75;   // the part
		deep = max(deep, 0.5 * smoothstep(0.42, 0.14, th));                            // gathered in at the tie
	} else {
		al = UV.y; st = strands(UV.x * 26.0 + seed * 40.0, UV.y * 5.0, seed);
		lit *= mix(0.74, 1.0, smoothstep(0.0, 0.14, UV.y));
		lit *= mix(0.8, 1.0, smoothstep(-0.9, 0.3, sin(UV.x * 6.2832)));
		if (vc.b > 0.5) {
			// a plait: over each half the strands run in slanting to the middle, half a turn apart
			float x = cos(UV.x * 6.2832); float k = fract(UV.y * 22.0 + 0.45 * abs(x) + (x < 0.0 ? 0.5 : 0.0));
			lit *= mix(1.0, 0.3 + 0.7 * smoothstep(0.0, 0.22, k) * smoothstep(1.0, 0.72, k), 1.0 - smoothstep(0.3, 0.9, fwidth(UV.y) * 22.0));
		}
	}
	vec3 dark = vec3(0.062, 0.022, 0.17); vec3 mid = vec3(0.235, 0.095, 0.5); vec3 light = vec3(0.56, 0.4, 0.98);
	vec3 c = mix(dark, mid, clamp(0.25 + 0.85 * st, 0.0, 1.0)) * mix(0.9, 1.1, h1(seed * 7.0 + 0.3));
	c = mix(c, vec3(0.33, 0.11, 0.52), 0.3 * h1(seed * 3.0 + 1.7));       // a warmer violet here and there
	c = mix(c, dark, deep) * mix(0.5, 1.0, lit);
	vec3 t = dir_of(VERTEX, n, al);
	float sh = (kk(t, n, v, li, -0.06, 70.0) * 0.6 + kk(t, n, v, li, 0.09, 16.0) * 0.24 + kk(t, n, v, li2, 0.0, 30.0) * 0.4) * (0.35 + 0.95 * st) * lit * (1.0 - deep);
	c += light * sh * 0.62;
	ALBEDO = L(min(c, vec3(0.8))); ROUGHNESS = 0.5; SPECULAR = 0.18; RIM = 0.25; RIM_TINT = 0.7;
	BACKLIGHT = L(mid) * 0.35;
}
"""

const BITS := """shader_type spatial;
render_mode diffuse_burley;
varying float pt;
void vertex() { pt = CUSTOM0.w; }
void fragment() {
	vec3 n = normalize(NORMAL); float up = 0.5 + 0.5 * dot(n, normalize((VIEW_MATRIX * vec4(0.2, 1.0, 0.3, 0.0)).xyz));
	if (pt < 0.5) { ALBEDO = mix(vec3(0.05, 0.05, 0.07), vec3(0.75, 0.76, 0.82), pow(up, 1.8)); ROUGHNESS = 0.2; SPECULAR = 0.8; }
	else { ALBEDO = vec3(0.012, 0.009, 0.016); ROUGHNESS = 0.55; }
}
"""
