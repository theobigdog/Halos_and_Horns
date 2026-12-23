# Black rose briar: each horn is three thorny canes wound round one another, with big hooked thorns, dark leaves with toothed edges,
# and three roses: a deep crimson one, one that is nearly black, and a bud at the top. The roses are built petal by petal: a scrolled
# heart, then rings of petals that lie over each other's edges, opening wider and wider, every rim rolled back. The leaves stir,
# and a petal or two on each rose.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_briar"
const CROWN_LABEL := "Black rose briar"

const DIR := Vector3(0.5, 0.86, 0.05)
const CANE := 0.0
const THORN := 1.0
const LEAF := 2.0
const CRIMSON := 3.0
const BLACK := 4.0
const GREEN := 5.0             # what holds a rose: its stalk, hip and sepals
# the canes: [thickness at the root, how far round it starts, turns, how far up it goes, how loosely it is wound]
const CANES := [[0.0104, 0.0, 2.1, 1.0, 1.0], [0.0094, 0.5, 2.1, 0.9, 1.0], [0.0058, 0.27, -1.6, 0.74, 1.5]]
# the roses: [how far up the horn, which way it faces (his left), how big, crimson or black]
const ROSES_L := [[0.2, Vector3(0.3, 0.34, 0.9), 0.0365, CRIMSON], [0.56, Vector3(0.84, 0.36, 0.42), 0.032, BLACK]]
const ROSES_R := [[0.22, Vector3(0.36, 0.3, 0.88), 0.035, BLACK], [0.6, Vector3(0.88, 0.4, 0.2), 0.0325, CRIMSON]]
# an open rose's rings of petals, inner first: [petals, half the way round each one goes, out from the axis at four places from its foot to
# its rim, up the axis at the same four, how far the rim rolls back (radians), how big the roll is, rows below the roll, rows in it]
const RINGS := [
	[3, 1.75, [0.1, 0.2, 0.25, 0.25], [0.0, 0.25, 0.47, 0.64], 1.3, 0.05, 1, 2],
	[4, 1.4, [0.1, 0.32, 0.41, 0.44], [-0.15, 0.06, 0.34, 0.54], 1.9, 0.062, 2, 2],
	[5, 1.12, [0.1, 0.42, 0.62, 0.72], [-0.25, -0.1, 0.13, 0.33], 2.2, 0.07, 2, 2],
	[5, 1.0, [0.1, 0.5, 0.82, 1.03], [-0.32, -0.25, -0.1, 0.02], 2.4, 0.075, 2, 3],
]
# a bud: wrapped tight, its outer petals just beginning to turn back
const BUD := [
	[2, 2.0, [0.1, 0.36, 0.3, 0.1], [-0.2, 0.3, 0.85, 1.3], 0.6, 0.04, 3, 1],
	[3, 1.3, [0.1, 0.46, 0.42, 0.24], [-0.3, 0.12, 0.62, 1.04], 1.5, 0.06, 3, 2],
]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	return C.pair("BriarHorns", hull, DIR, 0.014, _briar, C.mat("briar", SHADER, {"cane": "#2f3b24", "cane_dark": "#12160f", "cane_red": "#5a2420", "thorn": "#6d2a1f", "thorn_tip": "#d8b489",
			"leaf": "#21402a", "leaf_dark": "#0e1e15", "leaf_edge": "#6a2a28", "crimson": "#6e0512", "crimson_dark": "#180105", "crimson_rim": "#a81a2b",
			"black": "#260912", "black_dark": "#060204", "black_rim": "#62203a", "green": "#3d5430"}, "diffuse_burley, cull_disabled"))


# ---- the horn's own line, and the canes round it ----

static func _line(t: float) -> Vector3:
	return Vector3(0.086 * sin(t * 1.95), 0.285 * t, 0.012 * sin(t * 4.0))


static func _briar(side: float) -> ArrayMesh:
	if _cache.has(side):
		return _cache[side]
	var b = C.bag()
	var m := func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z)
	var salt := 0.0 if side > 0.0 else 31.0
	var canes := []
	var thicks := []
	for i in CANES.size():
		var c: Array = CANES[i]
		var pts := []
		var steps := 14
		for k in steps + 1:
			var t := lerpf(-0.075, c[3], float(k) / steps)
			var tan := (_line(t + 0.01) - _line(t - 0.01)).normalized()
			var u := tan.cross(Vector3(0, 0, 1)).normalized()
			var w := tan.cross(u)
			var a := TAU * (float(c[1]) + float(c[2]) * t) * (1.0 if side > 0.0 else 1.04) + salt
			# (each cane's end leaves the others and hooks away)
			var free := smoothstep(0.82, 1.0, float(k) / steps) * (1.0 if i < 2 else 1.6)
			var far := (0.0105 * pow(minf(1.0 - t, 1.0), 0.6) + 0.0022) * float(c[4]) * (0.5 + 0.5 * smoothstep(-0.02, 0.17, t)) * (1.0 + 0.24 * sin(t * 17.0 + i * 2.0)) + 0.015 * free * free
			pts.append(m.call(_line(t) + (u * cos(a) + w * sin(a)) * far))
		var r0: float = c[0]
		var thick := func(t: float) -> float: return r0 * (0.2 + 0.8 * pow(1.0 - t, 0.75)) * (1.0 + 0.22 * exp(-t * 14.0)) * (1.0 if t < 0.94 else sqrt(maxf(1.0 - (t - 0.94) / 0.06, 0.0)) * 0.94 + 0.06)
		var path: Array = C.stem(b, pts, 25 if i < 2 else 17, 6, thick, Color(i * 0.37, 0, 0), CANE,
				func(t: float, a: float) -> float: return 1.0 + 0.1 * sin(a * 2.0 + t * 15.0))
		canes.append(path)
		thicks.append(thick)
	var roses: Array = ROSES_L if side > 0.0 else ROSES_R
	var keep := []            # where a rose is, and how much room it needs: no thorn there
	for i in roses.size():
		var r: Array = roses[i]
		var d := (r[1] as Vector3).normalized()
		var at := _on(canes, m, r[0], d)
		_rose(b, m, side, at, d, r[2], r[3], RINGS, salt + i * 9.0 + 3.0)
		keep.append([at + d * (0.0145 + float(r[2]) * 0.42), float(r[2]) * 1.3])
	for i in canes.size():
		_thorns(b, m, canes[i], thicks[i], i, salt, keep)
	# the bud is the end of the second cane
	var end: Vector3 = m.call(canes[1][-1])
	var going := (end - (m.call(canes[1][-3]) as Vector3)).normalized()
	_rose(b, m, side, end - going * 0.011, (going + Vector3(0.45, 0.5, 0.35)).normalized(), 0.0225, CRIMSON, BUD, salt + 27.0)
	# leaves: three to a stalk, below each rose and near the top
	for l: Array in ([[0.3, Vector3(-0.72, 0.45, 0.5), 1.0], [0.42, Vector3(0.95, 0.1, -0.2), 1.1], [0.72, Vector3(-0.8, 0.55, -0.1), 0.85], [0.12, Vector3(0.75, 0.2, -0.65), 1.0]] if side > 0.0
			else [[0.34, Vector3(-0.75, 0.5, 0.35), 1.0], [0.44, Vector3(0.9, 0.05, 0.35), 1.1], [0.76, Vector3(-0.7, 0.6, 0.3), 0.85], [0.14, Vector3(0.7, 0.2, -0.7), 1.0]]):
		_leaves(b, m, side, _on(canes, m, l[0], l[1]), (l[1] as Vector3).normalized(), l[2], salt + float(l[0]) * 40.0)
	_cache[side] = b.commit_rigid()
	return _cache[side]


# The place on the canes, about t of the way up, that lies farthest out the way d (his left's space): where a stalk leaves them.
static func _on(canes: Array, m: Callable, t: float, d: Vector3) -> Vector3:
	var best := _line(t)
	var far := -1.0
	for i in canes.size():
		var path: Array = canes[i]
		for k in path.size():
			var p: Vector3 = m.call(path[k])
			if absf(p.y / 0.285 - t) < 0.035 and (p - _line(t)).dot(d) > far:
				far = (p - _line(t)).dot(d)
				best = p
	return best


# Hooked thorns: long flat feet along the cane, the points bent down toward the root.
static func _thorns(b, m: Callable, path: Array, thick: Callable, cane: int, salt: float, keep: Array) -> void:
	var n := path.size() - 1
	var count: int = [7, 6, 2][cane]
	for k in count:
		var h1 := K.hash1(k * 3.7 + cane * 11.0 + salt)
		var h2 := K.hash1(k * 5.9 + cane * 7.0 + salt + 2.0)
		var i := clampi(roundi((0.13 + 0.84 * (k + 0.7 * h1) / count) * n), 1, n - 1)
		var p: Vector3 = path[i]
		var tan: Vector3 = ((path[i + 1] as Vector3) - (path[i - 1] as Vector3)).normalized()
		# out, away from the horn's middle, so that none grows into another cane
		var t := p.y / 0.285
		var away: Vector3 = p - (m.call(_line(t)) as Vector3)
		var spin := (h2 - 0.5) * 1.5
		var out := (away - tan * away.dot(tan)).normalized()
		out = (out * cos(spin) + tan.cross(out) * sin(spin)).normalized()
		var r: float = thick.call(float(i) / n)
		var l := lerpf(0.025, 0.036, h1) * lerpf(1.0, 0.62, float(i) / n) * (1.0 if cane < 2 else 0.7)
		var s := tan.cross(out).normalized()
		var at := p + out * r * 0.55
		if keep.any(func(q: Array) -> bool: return (q[0] as Vector3).distance_to(m.call(at + out * l * 0.6)) < float(q[1])):
			continue
		var rings := []
		var uv2s := []
		for q in 5:
			var f := q / 4.0
			var c := at + out * l * (f - 0.18 * f * f * f) - tan * l * 0.62 * f * f
			var lie := (-tan * (1.0 - 0.5 * f) - out * 0.75 * f).normalized()       # along the cane at the foot, turning with the hook
			var wide := l * (0.34 * pow(1.0 - f, 1.5) + 0.012)
			var slim := l * (0.13 * pow(1.0 - f, 0.9) + 0.01)
			rings.append([c + lie * wide, c + s * slim, c - lie * wide, c - s * slim])
			uv2s.append(Vector2(f, 0))
		b.group()
		b.paint(Color(h2, 0, 0), THORN)
		b.tube(rings, false, uv2s)


# ---- roses ----

# A rose (or a bud) by `at` on the horn's line, facing `d`: its stalk, hip and sepals, its heart, its rings of petals. big: its radius.
static func _rose(b, m: Callable, side: float, at: Vector3, d: Vector3, big: float, part: float, rings: Array, seed: float) -> void:
	var bud := rings.size() == 2
	var c := at + d * ((0.0145 + big * 0.42) if not bud else big * 1.0)
	var u := d.cross(Vector3(0.1, 1.0, 0.2)).normalized()
	var w := d.cross(u).normalized()
	# the stalk swells into the hip under the petals
	var foot := c - d * big * 0.34
	C.stem(b, [m.call(at - d * 0.002 - (Vector3.ZERO if bud else Vector3(0, 0.008, 0))), m.call(at.lerp(foot, 0.45)), m.call(foot - d * big * 0.12), m.call(foot + d * big * 0.14)], 5, 6,
			func(t: float) -> float: return lerpf(0.0016 if bud else 0.003, big * 0.2, smoothstep(0.1 if bud else 0.4, 0.8, t)), Color(0.5, 1, 0), GREEN)
	for i in 5:
		# sepals: under an open rose they hang back, round a bud they clasp it
		var a := TAU * (i + 0.3 * K.hash1(seed + i)) / 5.0
		var o := u * cos(a) + w * sin(a)
		var s := w * cos(a) - u * sin(a)
		var len := big * (0.85 if not bud else 1.15)
		C.sheet(b, 3, 2, func(f: float, v: float) -> Vector3:
			var x := (v - 0.5) * 2.0
			var wd := big * (0.17 if not bud else 0.24) * pow(1.0 - f, 0.8) * (0.7 + 0.6 * f * (1.0 - f) * 4.0)
			var q := foot + o * big * 0.12 + s * x * wd
			if bud:
				q += o * big * (0.4 * sin(minf(f * 1.5, 1.0) * PI * 0.5) + 0.1 * f * f - 0.05 * x * x) + d * (len * f)
			else:
				q += o * len * f * 0.9 - d * big * (0.42 * f * f - 0.1 * sin(f * PI)) - d * 0.05 * big * x * x
			return m.call(q), Color(K.hash1(seed + i * 2.0), 1, 0), GREEN)
	# the heart: one strip rolled up like a scroll
	if not bud:
		var turns := 2.4
		var strip := []
		var uvs := []
		var uv2s := []
		for q in 4:
			strip.append([])
			uvs.append([])
			uv2s.append([])
		for j in 26:
			var f := j / 25.0
			var a := f * turns * TAU + seed
			var r := lerpf(0.025, 0.205, pow(f, 0.85))
			var o := u * cos(a) + w * sin(a)
			var hi := 0.66 - 0.03 * f + 0.02 * sin(a * 1.5)
			for q in 4:
				var out: float = [r * 0.8, r, r + 0.012, r + 0.04][q]
				var h: float = [0.2, hi - 0.1, hi, hi - 0.012][q]
				strip[q].append(m.call(c + (o * out + d * h) * big))
				uvs[q].append(Vector2(f, [0.35, 0.8, 0.95, 1.0][q]))
				uv2s[q].append(Vector2([0.0, 0.0, 0.5, 1.0][q], 0.0))
		b.group()
		b.paint(Color(K.hash1(seed), [0.45, 1.0][0], 0), part)
		_weave(b, strip, uvs, uv2s, m.call(d) as Vector3)
		# and a dark bed under it all, so that nothing shows through between the petals
		var bed := []
		for q in 2:
			var row := []
			for j in 9:
				var a := TAU * j / 8.0
				row.append(m.call(c + ((u * cos(a) + w * sin(a)) * 0.5 * q - d * 0.17) * big))
			bed.append(row)
		var none := [[], []]
		for q in 2:
			for j in 9:
				none[q].append(Vector2.ZERO)
		b.group()
		b.paint(Color(0, 0.5, 0), part)
		_weave(b, bed, none, none, m.call(d) as Vector3)
	for ring in rings.size():
		var g: Array = rings[ring]
		for i in int(g[0]):
			var id := seed * 3.0 + ring * 7.0 + i * 1.9
			var a := TAU * (i + 0.28 * (K.hash1(id) - 0.5) + ring * 0.37) / float(g[0]) + seed
			_petal(b, m, c, d, u, w, big * lerpf(0.93, 1.06, K.hash1(id + 0.5)), g, a, id, part, float(ring) / maxf(rings.size() - 1, 1), 1.0 if ring == rings.size() - 1 and i % 3 == 1 else 0.0)


# One petal: its section from foot to rim is a curve in the rose's own plane, carried round the axis; it stands a little farther out at one
# edge than at the other, so that each lies over the next; its rim rolls back in a true curl, most at the corners, so it comes to a soft point.
static func _petal(b, m: Callable, c: Vector3, d: Vector3, u: Vector3, w: Vector3, big: float, g: Array, a0: float, id: float, part: float, open: float, stir: float) -> void:
	var half: float = g[1]
	var outs := []
	var ups := []
	for k in 4:
		outs.append([k / 3.0, g[2][k]])
		ups.append([k / 3.0, g[3][k]])
	var low: int = g[6]
	var curl: int = g[7]
	var nv := 8 if open > 0.9 and low == 2 else 6
	var first := 0.3 if open < 0.5 and low < 3 else 0.12
	var rows := []
	var uvs := []
	var uv2s := []
	for i in low + curl + 1:
		var row := []
		var uvr := []
		var uv2r := []
		for j in nv + 1:
			var v := float(j) / nv * 2.0 - 1.0
			var rim := 1.0 - lerpf(0.04, 0.1, open) * absf(v) - lerpf(0.16, 0.3, open) * pow(absf(v), 3.2) + 0.018 * sin(v * 5.0 + id * 3.0)
			var s := lerpf(first, rim, minf(float(i) / low, 1.0))
			var q := Vector2(K.curve(outs, s), K.curve(ups, s))
			var t := (Vector2(K.curve(outs, s + 0.02), K.curve(ups, s + 0.02)) - Vector2(K.curve(outs, s - 0.02), K.curve(ups, s - 0.02)))
			if t.length_squared() < 1e-9:
				t = Vector2(K.curve(outs, 1.0) - K.curve(outs, 0.95), K.curve(ups, 1.0) - K.curve(ups, 0.95))
			t = t.normalized()
			var roll := maxf(float(i - low) / curl, 0.0)
			if roll > 0.0:
				var th := roll * float(g[4]) * (0.78 + 0.4 * absf(v))
				var rr: float = float(g[5]) * (1.0 + 0.35 * absf(v))
				q += (t * sin(th) + Vector2(t.y, -t.x) * (1.0 - cos(th))) * rr
			q.x *= 1.0 + 0.11 * v * (0.4 + 0.6 * s)
			q.x += 0.02 * sin(v * 4.0 + id) * s * open
			q.y += (0.1 * (K.hash1(id + 0.8) - 0.5) + 0.018 * sin(v * 6.0 + id * 2.0)) * s * open
			# (narrower at its foot than at its middle)
			var a := a0 + v * half * (0.72 + 0.28 * sin(minf(s, 1.0) * PI * 0.75))
			row.append(m.call(c + ((u * cos(a) + w * sin(a)) * q.x + d * q.y) * big))
			uvr.append(Vector2(v * 0.5 + 0.5, lerpf(s, 1.0, roll)))
			uv2r.append(Vector2(roll, stir))
		rows.append(row)
		uvs.append(uvr)
		uv2s.append(uv2r)
	b.group()
	b.paint(Color(fposmod(id * 0.317, 1.0), 0.55 + 0.45 * open, 0), part)
	_weave(b, rows, uvs, uv2s, ((m.call(d) as Vector3) - ((m.call(u * cos(a0) + w * sin(a0))) as Vector3) * 0.5))


# A sheet of rows whose front (its inner, upper face) looks toward `to`.
static func _weave(b, rows: Array, uvs: Array, uv2s: Array, to: Vector3) -> void:
	var n: int = rows[0].size()
	var base: int = b.v.size()
	var sum := 0.0
	for i in rows.size():
		for j in n:
			b.add(rows[i][j], uvs[i][j], uv2s[i][j])
			if i == 1 and j > 0:
				sum += ((rows[i][j] as Vector3) - (rows[i - 1][j - 1] as Vector3)).cross((rows[i - 1][j] as Vector3) - (rows[i][j - 1] as Vector3)).dot(to)
	for i in rows.size() - 1:
		for j in n - 1:
			var a := base + i * n + j
			b.idx.append_array([a, a + n + 1, a + 1, a, a + n, a + n + 1] if sum < 0.0 else [a, a + 1, a + n + 1, a, a + n + 1, a + n])


# ---- leaves ----

# A rose's leaf: a stalk from the canes with three leaflets, the last one biggest.
static func _leaves(b, m: Callable, side: float, at: Vector3, d: Vector3, k: float, seed: float) -> void:
	var len := 0.034 * k
	var phase := K.hash1(seed)
	var s := d.cross(Vector3(0, 1, 0)).normalized()
	# (their faces turned up and forward, so that they show from the front and not only from above)
	var look := Vector3(0.1, 0.62, 0.78)
	var up := (look - d * look.dot(d)).normalized()
	s = d.cross(up).normalized()
	var p1 := at + d * 0.022 + up * 0.002
	var p2 := at + d * (0.022 + len * 0.5) + up * 0.001
	C.stem(b, [m.call(at + d * 0.003), m.call(p1), m.call(p2)], 4, 4, func(t: float) -> float: return 0.0017 - 0.0006 * t, Color(phase, 0.4, 0), GREEN)
	for l: Array in [[p2, d, 1.0, 11, 2], [p1.lerp(p2, 0.35), (d * 0.5 + s).normalized(), 0.72, 9, 2], [p1.lerp(p2, 0.35), (d * 0.5 - s).normalized(), 0.76, 9, 2]]:
		var from: Vector3 = l[0]
		var dir: Vector3 = l[1]
		var l_len := len * float(l[2]) * 1.15
		var across := dir.cross(up).normalized()
		var nu: int = l[3]
		var v0: int = b.v.size()
		C.sheet(b, nu, l[4], func(f: float, v: float) -> Vector3:
			var x := (v - 0.5) * 2.0
			var tooth := 1.0
			if absf(x) > 0.9 and f > 0.04 and f < 0.97:
				tooth = 1.13 if roundi(f * nu) % 2 == 0 else 0.87
			var wd := l_len * 0.36 * pow(sin(PI * pow(clampf(f * 0.97 + 0.015, 0.0, 1.0), 0.72)), 0.85) * tooth
			# folded a little along its rib, the point drooping
			var q := from + dir * l_len * (f + (0.025 if tooth > 1.0 else 0.0)) + across * x * wd * 0.95 + up * (absf(x) * wd * 0.38 + l_len * (0.1 * sin(f * PI) - 0.2 * f * f))
			return m.call(q), Color(phase, l[2], 0), LEAF)
		for q in range(v0, b.v.size()):
			b.uv2[q] = Vector2(0, 0.35 + 0.65 * b.uv[q].y)


# ---------------- shader ----------------

const SHADER := """
const float HOUR = 6.2831853 / 3600.0;       // (the clock starts over every hour: every movement fits it a whole number of times)
uniform vec3 cane; uniform vec3 cane_dark; uniform vec3 cane_red; uniform vec3 thorn; uniform vec3 thorn_tip; uniform vec3 leaf; uniform vec3 leaf_dark; uniform vec3 leaf_edge;
uniform vec3 crimson; uniform vec3 crimson_dark; uniform vec3 crimson_rim; uniform vec3 black; uniform vec3 black_dark; uniform vec3 black_rim; uniform vec3 green;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	float a = vc.r * TAU;
	if (pt > 1.5 && pt < 2.5) {
		// a leaf stirs on its stalk and its point flutters a little, slowly
		float g = UV2.y * UV2.y;
		VERTEX += vec3(0.0035 * sin(TIME * 516.0 * HOUR + a), 0.003 * sin(TIME * 630.0 * HOUR + a * 2.0), 0.0035 * sin(TIME * 401.0 * HOUR + a * 3.0)) * g + NORMAL * 0.0022 * g * sin(TIME * 974.0 * HOUR + a + UV.x * 2.0);
	} else if (pt > 2.5 && pt < 4.5) {
		// a loose petal lifts and settles
		VERTEX += NORMAL * UV2.y * UV.y * UV.y * (0.0016 + 0.0016 * sin(TIME * 458.0 * HOUR + a));
	}
}
void fragment() {
	vec3 c;
	float glow = 0.06;
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float grain = n3(rp * 90.0);
	float fine = n3(rp * 380.0);
	ROUGHNESS = 0.6;
	SPECULAR = 0.35;
	if (pt < 0.5) {
		// canes: dark green, ridged along their length, red where the sun gets them, pale flecks
		vec2 cs = vec2(cos(UV.x * TAU), sin(UV.x * TAU));
		float near = clamp(1.3 - fwidth(UV.x) * 12.0, 0.0, 1.0);
		float f = n3(vec3(cs * 4.0, UV2.x * 9.0 + vc.r * 20.0)) * 0.6 + n3(vec3(cs * 9.0, UV2.x * 30.0)) * 0.4;
		c = mix(cane_dark, cane, smoothstep(0.25, 0.6, f));
		c = mix(c, cane_red, 0.65 * smoothstep(0.45, 0.75, n3(rp * 30.0 + 7.0)));
		c = mix(c, vec3(0.5, 0.47, 0.34), 0.55 * smoothstep(0.74, 0.8, n3(rp * vec3(300.0, 170.0, 300.0))) * near);
		c = mix(c, cane * 1.5, 0.4 * smoothstep(0.7, 1.0, UV2.x));
		c *= 0.8 + 0.35 * fine;
		NORMAL = relief(VERTEX, NORMAL, f * 0.00022 * near);
		ROUGHNESS = 0.5;
	} else if (pt < 1.5) {
		// thorns: dark red at the foot, horn-colored at the point
		float t = UV2.x;
		c = mix(cane_red * 0.7, thorn, smoothstep(0.0, 0.35, t));
		c = mix(c, thorn_tip, smoothstep(0.4, 1.0, t));
		c *= 0.85 + 0.25 * grain;
		ROUGHNESS = 0.35;
		SPECULAR = 0.45;
		glow = 0.08;
	} else if (pt < 2.5) {
		// leaves: dark and waxy, veins running out to the teeth, a red edge
		float x = abs(UV.x - 0.5) * 2.0;
		float rib = smoothstep(0.1, 0.02, x);
		float near = clamp(1.4 - fwidth(UV.y) * 22.0, 0.0, 1.0);
		float vein = smoothstep(0.2, 0.05, abs(fract(UV.y * 5.5 - x * 0.9) - 0.5)) * near;
		c = mix(leaf_dark, leaf, 0.35 + 0.5 * grain + 0.2 * (1.0 - x));
		c = mix(c, leaf * 1.75, max(rib * 0.7, vein * 0.4));
		c = mix(c, leaf_edge, 0.7 * smoothstep(0.7, 1.0, x) + 0.3 * smoothstep(0.8, 1.0, UV.y));
		if (!FRONT_FACING) { c = mix(c, vec3(0.3, 0.38, 0.28), 0.35); }
		c *= 0.68 + 0.16 * fine;
		NORMAL = relief(VERTEX, NORMAL, -(rib * 0.00012 + vein * 0.00008) * near * (FRONT_FACING ? 1.0 : -1.0));
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c += vec3(0.03, 0.045, 0.035) * smoothstep(0.35, 0.95, rr.y);
		ROUGHNESS = 0.6;
		SPECULAR = 0.25;
		BACKLIGHT = lin(leaf) * 0.35;
		glow = 0.09;
	} else if (pt < 4.5) {
		// petals: velvet. Black down between them, the body color up the petal, the rolled rim lightest
		bool dark = pt > 3.5;
		vec3 body = dark ? black : crimson;
		vec3 low = dark ? black_dark : crimson_dark;
		vec3 rim = dark ? black_rim : crimson_rim;
		float up = clamp(UV.y, 0.0, 1.0);
		float x = (UV.x - 0.5) * 2.0;
		float open = clamp((vc.g - 0.55) / 0.45, 0.0, 1.0);        // (the outer petals lie open to the light, the inner ones are deep)
		float depth = smoothstep(mix(0.45, 0.34, open), mix(0.98, 0.95, open), up);
		c = mix(low, body, depth);
		// fine veins fanning to the rim, a cloudy bloom
		float near = clamp(1.4 - fwidth(x) * 14.0, 0.0, 1.0);
		float v = n3(vec3(x * 16.0, up * 3.0, vc.r * 50.0)) * 0.6 + n3(vec3(x * 38.0, up * 5.0, vc.r * 70.0)) * 0.4;
		c *= 1.0 + (v - 0.5) * 0.42 * near;
		c *= 0.86 + 0.28 * n3(rp * 60.0 + vc.r * 9.0);
		float roll = UV2.x;
		c = mix(c, rim, 0.42 * smoothstep(0.1, 0.65, roll) * (0.75 + 0.5 * (v - 0.5)));
		// (the last hair of the rim has dried a little darker)
		c = mix(c, body * 0.62, 0.55 * smoothstep(0.86, 1.0, roll));
		if (!FRONT_FACING) { c = mix(c, mix(body, rim, 0.25), 0.3); }
		// velvet: it lightens where you look along it
		float soft = pow(1.0 - face, 2.2);
		c = mix(c, rim, soft * 0.36 * depth);
		NORMAL = relief(VERTEX, NORMAL, (v - 0.5) * 0.00012 * near);
		ROUGHNESS = 0.72;
		SPECULAR = 0.2;
		BACKLIGHT = lin(body) * 0.3 * depth;
		glow = mix(0.04, 0.11, depth);
	} else {
		c = mix(green * 0.6, green, grain) * (0.8 + 0.3 * fine);
		c = mix(c, cane_red, 0.35 * smoothstep(0.45, 0.8, n3(rp * 55.0 + 3.0)));
		if (!FRONT_FACING) { c *= 1.12; }
	}
	ALBEDO = lin(c);
	EMISSION = lin(c) * glow;
}
"""
