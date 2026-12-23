# Rhino: one great horn on the brow and a smaller one right behind it, on a thick pad of wrinkled gray hide that follows the
# head. Real rhino horn: matted fiber, stacked in rings and frayed at the foot, split along its length, rubbed dark and smooth
# in front, gouged, chipped at the tip. A hammered iron ring round the big one. It stands in the middle and nothing moves.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_rhino"
const CROWN_LABEL := "Rhino"
const LIES_ON_HEAD := true       # (fitted over hair and shell too: Characters.crown_hull)

const HIDE := 0.0
const HORN := 1.0
const IRON := 2.0
const FRAY := 3.0
# how the head's surface is stored: how far it is from a point inside, every STEP degrees from the face up over the top (UP
# rows from LOW) and out to both sides (OUT columns)
const STEP := 8.0
const LOW := -16.0
const UP := 22
const OUT := 17
const BROW := 46.0             # where the big horn stands: degrees up from straight ahead
const GAP := 40.5              # and how much further back the small one
# each horn: its line from its root [x, up, front], how thick (a share along it), the rings at its foot [how many, up to where],
# its splits [angle, from, to, how deep], its gouges [angle, where, slant, how deep]. Angle: 90 is the front, 0 his left.
const BIG := {"pts": [Vector3(0, -0.016, -0.012), Vector3(0.0008, 0.022, 0.0205), Vector3(0.002, 0.072, 0.049), Vector3(0.0035, 0.135, 0.0625), Vector3(0.0022, 0.2, 0.056), Vector3(-0.001, 0.256, 0.034), Vector3(-0.003, 0.292, 0.0085)],
		"r": [[0.0, 0.034], [0.03, 0.046], [0.055, 0.0515], [0.09, 0.0505], [0.2, 0.0405], [0.36, 0.0318], [0.55, 0.0252], [0.75, 0.0178], [0.9, 0.011], [0.97, 0.0076], [1.0, 0.0042]],
		"rings": [7, 0.36], "splits": [[42.0, 0.1, 0.66, 0.24], [122.0, 0.36, 0.9, 0.2], [262.0, 0.06, 0.74, 0.26], [205.0, 0.3, 0.95, 0.2]],
		"gouges": [[88.0, 0.52, 0.8, 0.14], [64.0, 0.6, 0.55, 0.11], [174.0, 0.52, 0.5, 0.22], [4.0, 0.7, -0.6, 0.24], [20.0, 0.955, 0.0, 0.6]], "sides": 22, "seed": 0.0}
const SMALL := {"pts": [Vector3(0, -0.018, 0.002), Vector3(0, 0.018, 0.001), Vector3(-0.0012, 0.058, 0.0045), Vector3(-0.0015, 0.098, 0.0015), Vector3(0.0005, 0.136, -0.0125)],
		"r": [[0.0, 0.03], [0.06, 0.0352], [0.15, 0.034], [0.35, 0.0268], [0.6, 0.0182], [0.85, 0.009], [0.96, 0.0052], [1.0, 0.0026]],
		"rings": [4, 0.42], "splits": [[60.0, 0.15, 0.8, 0.17], [220.0, 0.1, 0.7, 0.18]], "gouges": [[62.0, 0.6, -0.7, 0.14]], "sides": 16, "seed": 40.0}
const RING_AT := [0.335, 0.4]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "RhinoHorns"
	var key := hash(hull)
	if not _cache.has(key):
		_cache[key] = _build(hull)
	C.put(n, "Horns", _cache[key], C.mat("rhino", SHADER, {"hide": "#746c65", "pale": "#aba194", "crease": "#2e2725", "flesh": "#7d5a50", "fiber": "#5a4c41", "light": "#93836f", "dark": "#1f1917",
			"iron": "#4a4c52", "rust": "#7a3d1c", "bites": _bites()}))
	return n


# The gouges as the shader takes them (angle, where, slant; the small horn's own is the last), so it can draw them finer than
# the mesh does.
static func _bites() -> PackedVector4Array:
	var out := PackedVector4Array()
	for q: Array in BIG["gouges"] + SMALL["gouges"]:
		out.append(Vector4(deg_to_rad(q[0]), q[1], q[2], 0))
	return out


# ---------------- the head's own surface ----------------

# Where the head's skin is, seen from a point inside it: smoothed, its gaps filled, and kept near a plain dome so that a bun
# or a hat's peak doesn't throw the pad about. {"q": the point inside, "r": the distances, "u": how big to build, "gap": ...}
static func _skull(hull: PackedVector3Array) -> Dictionary:
	var h: Dictionary = C.head(hull)
	var k: float = h["k"]
	var top := -INF
	for p in hull:
		if p.z > float(h["z"]) + 0.03 * k:          # (the front half of the top: a bun sits further back)
			top = maxf(top, p.y)
	if top == -INF:
		top = h["top"]
	var q := Vector3(0, top - 0.142 * k, float(h["z"]) + 0.004)
	var r := PackedFloat32Array()
	r.resize(UP * OUT)
	for p in hull:
		var d := p - q
		if d.y < -0.06 * k:
			continue
		var i := roundi((rad_to_deg(atan2(d.y, d.z)) - LOW) / STEP)
		var j := roundi(rad_to_deg(atan2(d.x, sqrt(d.y * d.y + d.z * d.z))) / STEP) + OUT / 2
		if i >= 0 and i < UP and j >= 0 and j < OUT:
			r[i * OUT + j] = maxf(r[i * OUT + j], d.length())
	# the usual distance: the middle one of those on the brow and the top
	var some := []
	for i in range(6, 13):
		for j in range(OUT / 2 - 3, OUT / 2 + 4):
			if r[i * OUT + j] > 0.0:
				some.append(r[i * OUT + j])
	some.sort()
	var usual: float = some[some.size() / 2] if some.size() > 4 else 0.142 * k
	# how far back the small horn can stand before something rises there (a bun, a crest)
	var gap := GAP
	for i in range(UP):
		var a := LOW + i * STEP
		if a > BROW + 26.0 and a < BROW + GAP + 18.0 and r[i * OUT + OUT / 2] > usual * 1.17:
			gap = clampf(a - 17.0 - BROW, 32.0, gap)
			break
	var bare := r.duplicate()
	for pass_ in 24:
		var next := r.duplicate()
		var holes := false
		for i in UP:
			for j in OUT:
				if r[i * OUT + j] > 0.0:
					continue
				holes = true
				var sum := 0.0
				var n := 0
				for o: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					var y := i + o.x
					var x := j + o.y
					if y >= 0 and y < UP and x >= 0 and x < OUT and r[y * OUT + x] > 0.0:
						sum += r[y * OUT + x]
						n += 1
				if n > 0:
					next[i * OUT + j] = sum / n
		r = next
		if not holes:
			break
	for i in UP:
		for j in OUT:
			# (never higher than the head's top: some heads are only a few rings of points with nothing across the top)
			var lid := (float(h["top"]) - q.y) / maxf(_way(LOW + i * STEP, (j - OUT / 2) * STEP).y, 0.2) if bare[i * OUT + j] == 0.0 else INF
			r[i * OUT + j] = minf(clampf(r[i * OUT + j] if r[i * OUT + j] > 0.0 else usual, usual * 0.84, usual * 1.1), lid)
	for pass_ in 2:
		var next := r.duplicate()
		for i in UP:
			for j in OUT:
				var sum := 0.0
				for y in 3:
					for x in 3:
						sum += r[clampi(i + y - 1, 0, UP - 1) * OUT + clampi(j + x - 1, 0, OUT - 1)] * [1.0, 2.0, 1.0][y] * [1.0, 2.0, 1.0][x] / 16.0
				next[i * OUT + j] = sum
		r = next
	return {"q": q, "r": r, "u": k * C.HORNS, "usual": usual, "gap": gap}


# The head's skin `up` degrees over straight ahead and `out` to his left, `off` it.
static func _on_head(s: Dictionary, up: float, out: float, off := 0.0) -> Vector3:
	var y := clampf((up - LOW) / STEP, 0.0, UP - 1.001)
	var x := clampf(out / STEP + OUT / 2, 0.0, OUT - 1.001)
	var i := int(y)
	var j := int(x)
	var r: PackedFloat32Array = s["r"]
	var d := lerpf(lerpf(r[i * OUT + j], r[i * OUT + j + 1], x - j), lerpf(r[(i + 1) * OUT + j], r[(i + 1) * OUT + j + 1], x - j), y - i)
	return (s["q"] as Vector3) + _way(up, out) * (d + off)


static func _way(up: float, out: float) -> Vector3:
	var a := deg_to_rad(up)
	var b := deg_to_rad(out)
	return Vector3(sin(b), cos(b) * sin(a), cos(b) * cos(a))


# ---------------- the mesh ----------------

static func _build(hull: PackedVector3Array) -> ArrayMesh:
	var b = C.bag()
	var s := _skull(hull)
	var u: float = s["u"]
	var deg := rad_to_deg(1.0 / float(s["usual"]))        # (degrees in a meter along the skin)
	var back := float(s["gap"]) / deg                     # from one horn's root to the other's
	_pad(b, s, u, deg, back)
	var at1 := _on_head(s, BROW, 0.0, 0.004 * u)
	var at2 := _on_head(s, BROW + float(s["gap"]), 0.0, 0.006 * u)
	_spike(b, BIG, at1, u)
	_spike(b, SMALL, at2, u * (0.82 + 0.18 * float(s["gap"]) / GAP))
	_iron(b, at1, u)
	return b.commit_rigid()


# How thick the hide is at x (to his left), y (back from the big horn), in the crown's own measures: rolled up into a lip
# round each horn, wrinkled in rings that break up further out, piled high between the two.
static func _thick(x: float, y: float, back: float) -> float:
	var a1 := atan2(x, -y)
	var a2 := atan2(x, y - back)
	var d1 := Vector2(x, y).length() - 0.053
	var d2 := Vector2(x, y - back).length() - 0.0365
	var d := minf(d1, d2) - 0.004 * maxf(0.0, 1.0 - absf(d1 - d2) / 0.012)
	var a := a1 if d1 < d2 else a2 + 3.0
	var wander := K.noise2(cos(a) * 2.2 + 11.0, sin(a) * 2.2 + 4.0) - 0.5
	var e := maxf(d, 0.0) + 0.007 * wander * smoothstep(0.004, 0.02, d)
	var fold := cos(e / 0.0118 * TAU - 2.4) * exp(-maxf(d, 0.0) / 0.05) * lerpf(0.55, 1.2, K.noise2(cos(a) * 2.4 + 23.0, sin(a) * 2.4 + 40.0 + e * 80.0))
	var across := K.noise2(x * 95.0 + 31.0, y * 60.0 + 17.0) - 0.5
	# (in front the lip is a thick roll: a crest of hair can start right there)
	var roll := 0.012 * exp(-pow(x / 0.034, 2.0) - pow((d1 - 0.001) / 0.013, 2.0)) * smoothstep(0.0, 0.03, -y)
	return roll + 0.0098 + 0.0048 * fold + 0.0055 * across * smoothstep(0.0, 0.02, d) + 0.0065 * exp(-pow((d - 0.004) / 0.007, 2.0)) \
			+ 0.036 * exp(-(pow(maxf(d1, 0.0), 2.0) + pow(maxf(d2, 0.0), 2.0)) / 0.00045 - pow(absf(x) / 0.031, 3.0))


static func _pad(b, s: Dictionary, u: float, deg: float, back_m: float) -> void:
	var back := back_m / u
	var rows := []
	var uvs := []
	var u2 := []
	var steps := [0.0, 0.1, 0.21, 0.32, 0.43, 0.52, 0.575, 0.625, 0.675, 0.725, 0.775, 0.825, 0.875, 0.92, 0.96, 1.0, 1.02]
	for i in steps.size():
		var row := []
		var uvr := []
		var ur := []
		for j in 45:
			var a := TAU * j / 44.0             # (0 the front, a quarter his left)
			var w := smoothstep(0.12, 0.88, 0.5 - 0.5 * cos(a))
			# the rim: wider at the temples, uneven
			var rim := lerpf(0.085, 0.07, w) + 0.0125 * pow(absf(sin(a)), 6.0) * (1.0 - w) \
					+ 0.013 * (K.noise2(cos(a) * 3.1 + 7.0, sin(a) * 3.1 + 2.0) - 0.5)
			var f: float = steps[i]
			var x := sin(a) * rim * f
			var y := back * w - cos(a) * rim * f
			var t := _thick(x, y, back)
			# (its edge rounded over and pressed into the head)
			var edge := smoothstep(1.0, 0.8, f)
			t = lerpf(-0.0015, t * lerpf(1.0, 0.62, smoothstep(0.62, 0.95, f)), sqrt(edge)) if f < 1.0 else (-0.004 if f == 1.0 else lerpf(-0.045, -0.07, w))
			row.append(_on_head(s, BROW + y * u * deg, x * u * deg, t * u))
			uvr.append(Vector2(x, y))
			ur.append(Vector2(t / 0.012, f))
		rows.append(row)
		uvs.append(uvr)
		u2.append(ur)
	b.group()
	b.paint(Color.WHITE, HIDE)
	# (wound the same way all over: a fold that leans out over itself must not turn a triangle round)
	var base: int = b.v.size()
	for i in rows.size():
		for j in 45:
			b.add(rows[i][j], uvs[i][j], u2[i][j])
	for i in rows.size() - 1:
		for j in 44:
			var p := base + i * 45 + j
			b.idx.append_array([p, p + 1, p + 46, p, p + 46, p + 45])


# How far out a horn's skin stands at t along it, a (radians) round it, as a share of its thickness there.
static func _form(h: Dictionary, t: float, a: float) -> float:
	var seed: float = h["seed"]
	# broad and flattened in front, narrower behind
	var out := 1.0 + 0.17 * maxf(sin(a), 0.0) * smoothstep(0.32, 0.1, t) + 0.05 * cos(2.0 * a) - 0.05 * pow(maxf(sin(a), 0.0), 6.0) + 0.05 * pow(maxf(-sin(a), 0.0), 3.0)
	# lumps where the fibers are matted, stronger low down
	out += 0.075 * (K.noise2(a * 2.0 + seed + 1.0, t * 5.0 + seed) - 0.5) * smoothstep(1.0, 0.4, t) + 0.05 * (K.noise2(cos(a) * 3.0 + seed + 8.0, sin(a) * 3.0 + t * 3.0) - 0.5)
	# growth rings: each a worn step over the one above it
	var rings: Array = h["rings"]
	var x := (t + 0.034 * (K.noise2(cos(a) * 1.6 + seed + 3.0, sin(a) * 1.6 + 6.0) - 0.5)) / float(rings[1]) * float(rings[0])
	if x < float(rings[0]):
		var f := x - floorf(x)
		out += lerpf(0.07, 0.024, x / float(rings[0])) * (smoothstep(0.0, 0.3, f) * smoothstep(1.0, 0.82, f) - 0.55) * lerpf(0.7, 1.25, K.noise2(a * 3.0 + floorf(x) * 7.0, seed))
	for q: Array in h["splits"]:
		out -= float(q[3]) * exp(-pow(angle_difference(a, deg_to_rad(q[0])) / 0.075, 2.0)) * smoothstep(float(q[1]) - 0.03, float(q[1]) + 0.05, t) * smoothstep(float(q[2]) + 0.03, float(q[2]) - 0.08, t)
	# old gouges, and the chip out of its tip
	for q: Array in h["gouges"]:
		var da := angle_difference(a, deg_to_rad(q[0]))
		var dt := (t - float(q[1])) * 7.0
		var sl: float = q[2]
		var wide := 0.6 if sl == 0.0 else 0.42
		out -= float(q[3]) * exp(-pow((da * cos(sl) + dt * sin(sl)) / wide, 2.0) - pow((dt * cos(sl) - da * sin(sl)) / (0.3 if sl == 0.0 else 0.19), 2.0))
	return out


# A line of points evenly along the horn, and the frames there (side: his left; up: the front).
static func _axis(h: Dictionary, at: Vector3, u: float) -> Array:
	var raw: Array = K.spline((h["pts"] as Array).map(func(p: Vector3) -> Vector3: return at + p * u), 120)
	var acc := [0.0]
	for i in range(1, raw.size()):
		acc.append(float(acc[i - 1]) + (raw[i] as Vector3).distance_to(raw[i - 1]))
	var path := []
	var k := 0
	for i in 101:
		var want := float(acc[-1]) * i / 100.0
		while k < raw.size() - 2 and float(acc[k + 1]) < want:
			k += 1
		path.append((raw[k] as Vector3).lerp(raw[k + 1], clampf((want - float(acc[k])) / (float(acc[k + 1]) - float(acc[k])), 0.0, 1.0)))
	return [path, K.frames(path, Vector3(0, 0, 1))]


static func _along(ax: Array, t: float) -> Array:
	var f := clampf(t, 0.0, 1.0) * 100.0
	var i := mini(int(f), 99)
	f -= i
	return [(ax[0][i] as Vector3).lerp(ax[0][i + 1], f), (ax[1][i][0] as Vector3).lerp(ax[1][i + 1][0], f), (ax[1][i][1] as Vector3).lerp(ax[1][i + 1][1], f), (ax[1][i][2] as Vector3).lerp(ax[1][i + 1][2], f)]


static func _spike(b, h: Dictionary, at: Vector3, u: float) -> void:
	var ax := _axis(h, at, u)
	var turns := []
	var n: int = h["sides"]
	for j in n:
		turns.append(TAU * j / n)
	# (three points across every split, so its walls are steep)
	for q: Array in h["splits"]:
		var a := deg_to_rad(q[0])
		turns = turns.filter(func(x: float) -> bool: return absf(angle_difference(x, a)) > 0.17)
		turns.append_array([a - 0.13, a, a + 0.13])
	turns.sort()
	n = turns.size()
	var ts := [0.0]
	var rings: Array = h["rings"]
	for i in int(rings[0]):
		for f: float in ([0.02, 0.28, 0.6, 0.86] if i > 0 else [0.6, 0.86]):
			ts.append((i + f) / float(rings[0]) * float(rings[1]))
	var more := 26 if n > 24 else 12
	for i in more:
		ts.append(lerpf(float(rings[1]) + 0.004, 0.985, pow((i + 0.5) / more, 0.92)))
	ts.append(1.0)
	var loops := []
	for t: float in ts:
		var o := _along(ax, t)
		var r := K.curve(h["r"], t) * u
		var twist := 0.1 * sin(t * 8.0 + float(h["seed"]))
		var ring := []
		for a: float in turns:
			ring.append((o[0] as Vector3) + ((o[1] as Vector3) * cos(a + twist) + (o[2] as Vector3) * sin(a + twist)) * r * _form(h, t, a))
		loops.append(ring)
	b.group()
	b.paint(Color(float(h["seed"]) / 100.0, 0, 0), HORN)
	var from: int = b.v.size()
	b.tube(loops, true, ts.map(func(t: float) -> Vector2: return Vector2(t, 0)), true)
	for i in range(from, b.v.size()):
		var k := i - from
		if k < loops.size() * n:
			b.uv[i].x = float(turns[k % n]) / TAU
			b.uv2[i].y = _form(h, ts[k / n], turns[k % n])
		elif k < loops.size() * (n + 1):
			b.uv[i].x = float(turns[0]) / TAU + 1.0
			b.uv2[i].y = _form(h, ts[k - loops.size() * n], turns[0])
	# the frayed foot: stiff strands lying up against the horn, a few of them bent away
	var many := 64 if h["seed"] == 0.0 else 34
	for i in many:
		var a := TAU * (i + 0.6 * K.hash1(i * 3.3 + float(h["seed"]))) / many
		var w := K.hash1(i * 7.1 + float(h["seed"]))
		var t := lerpf(0.05, 0.105, K.hash1(i * 5.7 + float(h["seed"])))
		var o := _along(ax, t)
		var way := (o[1] as Vector3) * cos(a) + (o[2] as Vector3) * sin(a)
		var p := (o[0] as Vector3) + way * K.curve(h["r"], t) * u * (_form(h, t, a) + 0.03)
		var d := ((o[3] as Vector3) * 0.95 + way * lerpf(0.05, 0.32, w * w) + way.cross(o[3]) * (K.hash1(i * 9.7) - 0.5) * 0.5).normalized()
		_strand(b, p - d * 0.003 * u, d, way, lerpf(0.01, 0.025, K.hash1(i * 2.3 + 5.0)) * u, lerpf(0.0015, 0.0028, w) * u, w)


# One strand of horn: three-sided, tapering, bent a little inward again.
static func _strand(b, p: Vector3, d: Vector3, way: Vector3, len: float, r: float, seed: float) -> void:
	var s := d.cross(way).normalized()
	b.group()
	b.paint(Color(seed, 0, 0), FRAY)
	var prev := []
	for i in 2:
		var ring := []
		for j in 3:
			var a := TAU * j / 3.0 + 0.5
			ring.append(b.add(p + d * len * 0.55 * i + (s * cos(a) + way * sin(a)) * r * [1.0, 0.72][i], Vector2(j / 3.0, i * 0.55), Vector2(0, 0)))
		if i > 0:
			for j in 3:
				var out: Vector3 = (b.v[prev[j]] as Vector3) + b.v[prev[(j + 1) % 3]] - p * 2.0
				b.tri(prev[j], prev[(j + 1) % 3], ring[(j + 1) % 3], out)
				b.tri(prev[j], ring[(j + 1) % 3], ring[j], out)
		prev = ring
	var tip: int = b.add(p + d * len - way * len * 0.09, Vector2(0.5, 1), Vector2(0, 1))
	for j in 3:
		b.tri(prev[j], prev[(j + 1) % 3], tip, (b.v[prev[j]] as Vector3) + b.v[prev[(j + 1) % 3]] - (p + d * len * 0.55) * 2.0)


# The iron ring: a hammered band beaten round the big horn, one end lapped over the other and held by two rivets.
static func _iron(b, at: Vector3, u: float) -> void:
	var ax := _axis(BIG, at, u)
	var lap := deg_to_rad(62.0)
	var turns := []
	for j in 34:
		turns.append([lap + 0.62 + (TAU - 0.62) * j / 34.0, 0.0])
	turns.append_array([[lap + TAU, 0.0], [lap + TAU, 1.0], [lap + TAU + 0.2, 1.0], [lap + TAU + 0.42, 1.0], [lap + TAU + 0.62, 1.0], [lap + TAU + 0.62, 0.0]])
	var spot := func(a: float, v: float, off: float) -> Vector3:
		var t := lerpf(RING_AT[0], RING_AT[1], v) + 0.006 * sin(a + 1.0)
		var o := _along(ax, t)
		var r := K.curve(BIG["r"], 0.34) * (1.045 + 0.05 * cos(2.0 * a) - 0.12 * v) + 0.0011 * (K.noise2(a * 3.4 + 2.0, v * 3.0 + 5.0) - 0.5) * smoothstep(0.0, 0.2, v) * smoothstep(1.0, 0.8, v)
		return (o[0] as Vector3) + ((o[1] as Vector3) * cos(a) + (o[2] as Vector3) * sin(a)) * (r + off) * u
	var rows := []
	var uvs := []
	var u2 := []
	for q: Array in [[0.0, -0.015], [-0.02, 0.0014], [0.05, 0.0036], [0.16, 0.0031], [0.36, 0.0032], [0.62, 0.0031], [0.84, 0.0032], [0.95, 0.0036], [1.02, 0.0014], [1.0, -0.015]]:
		var row := []
		var uvr := []
		var ur := []
		for w: Array in turns:
			var ragged := 0.05 * (K.noise2(float(w[0]) * 2.2, 3.0 if float(q[0]) < 0.5 else 8.0) - 0.5) * (1.0 if absf(float(q[0]) - 0.5) > 0.4 else 0.0)
			row.append(spot.call(w[0], float(q[0]) + ragged, float(q[1]) + 0.0024 * float(w[1]) * (1.0 if float(q[1]) > 0.0 else 0.0)))
			uvr.append(Vector2(float(w[0]) / TAU, q[0]))
			ur.append(Vector2(w[1], clampf(float(q[1]) / 0.0036, 0.0, 1.0)))
		rows.append(row)
		uvs.append(uvr)
		u2.append(ur)
	b.group()
	b.paint(Color.WHITE, IRON)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var best := INF
		var out := Vector3.UP
		for v: float in RING_AT:
			var o := _along(ax, v)
			var d := p - (o[0] as Vector3)
			var flat := d - (o[3] as Vector3) * d.dot(o[3])
			if absf(d.dot(o[3])) < best:
				best = absf(d.dot(o[3]))
				out = flat
		return out, false, uvs, u2)
	for v: float in [0.27, 0.73]:
		var a := lap + 0.33
		var c: Vector3 = spot.call(a, v, 0.0048)
		var out := (c - (spot.call(a, v, -0.02) as Vector3)).normalized()
		b.group()
		b.paint(Color(0.5, 0, 0), IRON)
		b.blob(c, 6, 9, func(d: Vector3) -> Vector3: return (d - out * d.dot(out)) * 0.0047 * u + out * d.dot(out) * 0.0028 * u)
		for i in range(b.v.size() - 63, b.v.size()):
			b.uv2[i] = Vector2(1, 1)


const SHADER := """
uniform vec3 hide; uniform vec3 pale; uniform vec3 crease; uniform vec3 flesh; uniform vec3 fiber; uniform vec3 light; uniform vec3 dark; uniform vec3 iron; uniform vec3 rust; uniform vec4 bites[6];
varying mat3 to_view;
varying vec3 on;
// Slopes are worked out from the pattern itself, not from the screen's pixels (that breaks up into little squares): which way
// a smooth number climbs across the surface, and a normal leaning back from a climb.
vec3 climb(float u, vec3 vtx, vec3 n) {
	vec3 dx = dFdx(vtx);
	vec3 dy = dFdy(vtx);
	vec3 r1 = cross(dy, n);
	vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	return abs(det) > 1e-14 ? (r1 * dFdx(u) + r2 * dFdy(u)) / det : vec3(0.0);
}
vec3 lean(vec3 n, vec3 g) { return normalize(n - g + n * dot(g, n)); }
// how high the matted fibers stand (u once round the horn, t along it)
float strands(float u, float t, float seed, float fine) {
	vec2 cs = vec2(cos(u * TAU), sin(u * TAU));
	return n3(vec3(cs * 5.0, t * 4.0 + seed)) * 0.0016 + n3(vec3(cs * 15.0, t * 9.0 + seed)) * 0.0006 + n3(vec3(cs * 34.0, t * 16.0 + seed)) * 0.0002 * fine;
}
// how deep a gouge goes here (0 .. 1), a radians round the horn
float bite(float a, float t, float seed) {
	float o = 0.0;
	for (int i = 0; i < 6; i++) {
		vec4 g = bites[i];
		if ((i == 5) != (seed > 10.0)) { continue; }
		float da = mod(a - g.x + PI, TAU) - PI;
		float dt = (t - g.y) * 7.0;
		vec2 q = vec2(da * cos(g.z) + dt * sin(g.z), dt * cos(g.z) - da * sin(g.z)) / (abs(g.z) < 0.01 ? vec2(0.6, 0.3) : vec2(0.42 + 0.12 * float(i % 2), 0.1));
		o = max(o, exp(-dot(q, q)));
	}
	return o;
}
float hammer(vec3 p) { return n3(vec3(p.x + p.y * 0.6, p.y - p.z * 0.5, p.z + p.x * 0.4) * 80.0) * 0.0022; }
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	on = NORMAL;
	to_view = mat3(MODELVIEW_MATRIX);
	to_view /= length(to_view[0]);
}
// hide cut into small uneven plates: x how far from the nearest crack, y which plate, zw the way into it
vec4 plates(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	vec2 a = vec2(0.0);
	float best = 9.0;
	float id = 0.0;
	for (int k = 0; k < 9; k++) {
		ivec2 o = ivec2(k % 3 - 1, k / 3 - 1);
		vec2 q = vec2(o) + vec2(rnd(ivec3(i + o, 3)), rnd(ivec3(i + o, 8))) * 0.86 - f;
		float d = dot(q, q);
		if (d < best) { best = d; a = q; id = rnd(ivec3(i + o, 5)); }
	}
	float edge = 9.0;
	vec2 way = vec2(0.0);
	for (int k = 0; k < 9; k++) {
		ivec2 o = ivec2(k % 3 - 1, k / 3 - 1);
		vec2 q = vec2(o) + vec2(rnd(ivec3(i + o, 3)), rnd(ivec3(i + o, 8))) * 0.86 - f;
		vec2 w = q - a;
		if (dot(w, w) > 0.0001) {
			float d = dot(0.5 * (a + q), normalize(w));
			if (d < edge) { edge = d; way = -normalize(w); }
		}
	}
	return vec4(edge, id, way);
}
void fragment() {
	float px = length(fwidth(rp));
	float near = clamp(1.5 - px * 800.0, 0.0, 1.0);
	vec3 c;
	if (pt < 0.5) {
		vec2 p = UV;
		p += (vec2(n3(rp * 60.0), n3(rp * 60.0 + 9.0)) - 0.5) * 0.008;
		vec4 big = plates(p * vec2(95.0, 150.0));
		vec4 fine = plates(p * vec2(330.0, 360.0) + 5.0);
		float w1 = fwidth(UV.x) * 130.0 + fwidth(UV.y) * 130.0;
		float w2 = w1 * 2.6;
		float calm1 = clamp(1.3 - w1 * 0.9, 0.0, 1.0);
		float calm2 = clamp(1.3 - w2 * 0.9, 0.0, 1.0);
		float c1 = smoothstep(0.17 + w1, 0.0, big.x) * calm1;
		float c2 = smoothstep(0.2 + w2, 0.0, fine.x) * calm2;
		// the slope of both, turned the way the skin lies
		vec3 n = normalize(on);
		vec3 tx = normalize(vec3(1.0, 0.0, 0.0) - n * n.x);
		vec3 ty = cross(n, tx);
		vec2 into = big.zw * smoothstep(0.32, 0.05, big.x) * 0.55 * calm1 + fine.zw * smoothstep(0.3, 0.05, fine.x) * 0.3 * calm2;
		NORMAL = normalize(to_view * normalize(n - tx * into.x - ty * into.y));
		float high = UV2.x;
		float dust = n3(rp * 46.0) * 0.6 + n3(rp * 140.0) * 0.4;
		c = mix(hide, pale, clamp(smoothstep(0.75, 1.9, high) * 0.55 + (dust - 0.5) * 0.7, 0.0, 1.0));
		c = mix(c, flesh, 0.4 * smoothstep(0.55, 0.8, n3(rp * 30.0 + 4.0)));
		c *= 0.86 + 0.24 * big.y;
		c *= mix(0.34, 1.0, smoothstep(0.3, 1.0, high));
		c = mix(c, crease, max(c1 * 0.52, c2 * 0.3));
		float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c += vec3(0.05, 0.05, 0.055) * smoothstep(0.3, 0.9, rr.y);
		ROUGHNESS = 0.68;
		SPECULAR = 0.35;
	} else if (pt < 1.5) {
		float t = UV2.x;
		float form = UV2.y;
		float a = UV.x * TAU;
		vec2 cs = vec2(cos(a), sin(a));
		float seed = vc.r * 100.0;
		// matted fiber: long strands of three sizes, all running up the horn
		float s1 = n3(vec3(cs * 5.0, t * 4.0 + seed));
		float s2 = n3(vec3(cs * 15.0, t * 9.0 + seed));
		float s3 = n3(vec3(cs * 40.0, t * 16.0 + seed));
		float soft = clamp(1.3 - fwidth(UV.x) * 34.0, 0.0, 1.0);
		float strand = s1 * 0.4 + s2 * 0.35 + mix(0.5, s3, soft) * 0.25;
		// in front, and toward the tip, it is rubbed smooth and dark
		float front = smoothstep(0.1, 0.95, sin(a) + 0.35 * (s1 - 0.5)) * smoothstep(0.12, 0.42, t);
		float rub = max(front, smoothstep(0.62, 0.95, t + 0.2 * (s1 - 0.5)));
		c = mix(fiber * 0.7, light, smoothstep(0.2, 0.95, strand * 0.7 + 0.3 * n3(vec3(cs * 1.6, t * 7.0 + seed))));
		c *= (0.8 + 0.34 * n3(rp * 34.0)) * mix(0.6, 1.0, smoothstep(0.02, 0.16, t));
		c = mix(c, mix(dark, fiber, 0.55 * smoothstep(0.3, 0.8, strand)), rub * 0.86);
		// dark down in the splits and between the rings, pale raw horn on every ledge
		float deep = smoothstep(0.97, 0.84, form);
		c = mix(c, dark * 0.55, deep * 0.85);
		float ledge = smoothstep(1.02, 1.09, form) * smoothstep(0.42, 0.3, t);
		c = mix(c, light * 1.08, 0.5 * ledge * (0.4 + 0.6 * s2));
		// a gouge shows raw horn, pale and torn lengthwise
		float b0 = bite(a, t, seed);
		float torn = smoothstep(0.3, 0.75, b0 + 0.16 * (s2 - 0.5));
		c = mix(c, light * (0.55 + 0.6 * s2), 0.68 * torn);
		rub *= 1.0 - torn;
		// fine checks where it dried
		float line = abs(n3(vec3(cs * 7.0, t * 3.0 + 30.0 + seed)) - 0.5);
		float check = smoothstep(0.05, 0.015, line) * smoothstep(0.42, 0.7, n3(vec3(cs * 4.0, t * 10.0 + 3.0))) * soft;
		c *= 1.0 - 0.6 * check;
		float eu = max(fwidth(UV.x), 0.004);
		float et = max(fwidth(t), 0.004);
		float s0 = strands(UV.x, t, seed, soft);
		NORMAL = lean(NORMAL, (climb(UV.x, VERTEX, NORMAL) * (strands(UV.x + eu, t, seed, soft) - s0) / eu + climb(t, VERTEX, NORMAL) * (strands(UV.x, t + et, seed, soft) - s0) / et) * mix(1.0, 0.4, rub)
				- (climb(UV.x, VERTEX, NORMAL) * (bite(a + eu * TAU, t, seed) - b0) / eu + climb(t, VERTEX, NORMAL) * (bite(a, t + et, seed) - b0) / et) * 0.0022);
		// (a bump must not lean out of sight: it would catch the sky in dots along the outline)
		NORMAL = normalize(NORMAL + VIEW * max(0.12 - dot(NORMAL, VIEW), 0.0));
		float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c += vec3(0.17, 0.16, 0.16) * smoothstep(0.15, 0.9, rr.y) * rub * (1.0 - deep);
		c += vec3(0.09, 0.08, 0.07) * pow(1.0 - face, 3.0);
		ROUGHNESS = mix(0.62, 0.33, rub);
		SPECULAR = 0.45;
	} else if (pt < 2.5) {
		// iron: hammer marks, bright wear on the edges, rust where it is sheltered
		float v = UV.y;
		vec3 q = rp * 95.0;
		float dent = n3(q) * 0.65 + n3(q * 2.1) * 0.35;
		float grit = n3(rp * 500.0);
		float h0 = hammer(rp);
		NORMAL = lean(NORMAL, to_view * vec3(hammer(rp + vec3(0.0015, 0.0, 0.0)) - h0, hammer(rp + vec3(0.0, 0.0015, 0.0)) - h0, hammer(rp + vec3(0.0, 0.0, 0.0015)) - h0) / 0.0015);
		NORMAL = normalize(NORMAL + VIEW * max(0.15 - dot(NORMAL, VIEW), 0.0));
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c = metal(iron * 0.42, iron, vec3(0.72, 0.74, 0.78), rr);
		float rim = smoothstep(0.88, 1.0, abs(v - 0.5) * 2.0) * step(vc.r, 0.75);
		c = mix(c, vec3(0.66, 0.67, 0.7), 0.4 * rim * smoothstep(0.35, 0.7, dent));
		float rot = smoothstep(0.52, 0.72, n3(rp * 70.0 + 3.0) * 0.6 + n3(rp * 230.0) * 0.4 + 0.12 * smoothstep(0.8, 0.2, UV2.y));
		c = mix(c, rust * (0.6 + 0.7 * grit), rot * 0.72);
		METALLIC = 0.3 * (1.0 - rot);
		ROUGHNESS = mix(0.4, 0.75, rot);
	} else {
		c = mix(fiber * 0.45, light, 0.15 + 0.75 * UV.y * (0.5 + 0.5 * vc.r));
		ROUGHNESS = 0.65;
	}
	ALBEDO = lin(c);
	EMISSION = lin(c) * 0.06;
}
"""
