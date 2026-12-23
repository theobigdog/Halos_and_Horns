# Seashells and pearls: a ring of old twisted rope with a string of small pearls wound round it, carrying nine ribbed scallops in
# pink, cream and seafoam with pearly insides, three knobbed conches, a small starfish, barnacles, two sprigs of coral and loose
# pearls. In front sits a clam with a glowing pearl; it opens and shuts slowly.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_seashell"
const CROWN_LABEL := "Seashells and pearls"

const R := 0.157
const ROPE := 0.0088           # the rope's thickness (radius)
const TURNS := 14              # how often its strands go round it
# the scallops: [where round the ring (degrees, 90 the front), size, how far it leans outward, turned, tipped sideways, color (0 pink, 1 cream, 2 seafoam)]
const FANS := [[120.0, 0.052, 0.26, 0.1, -0.1, 0], [160.0, 0.059, 0.31, -0.05, 0.06, 2], [204.0, 0.048, 0.25, 0.12, -0.12, 1], [233.0, 0.057, 0.21, -0.1, 0.08, 0],
	[266.0, 0.064, 0.19, 0.0, 0.0, 2], [312.0, 0.057, 0.24, 0.08, 0.1, 1], [341.0, 0.050, 0.29, -0.12, -0.08, 0], [22.0, 0.061, 0.31, 0.05, -0.05, 1], [61.0, 0.051, 0.26, -0.1, 0.12, 2]]
# the conches: [where, size, how far its point rises, which way along the ring it lies, rolled]
const CONCHES := [[140.5, 1.3, 0.5, 1.0, 0.5], [184.0, 1.2, 0.7, -1.0, 0.3], [289.0, 1.34, 0.65, 1.0, 0.9]]
const CLAM := 90.0
const CLAM_L := 0.047

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("SeashellHalo", hull, 0.084, -0.17)
	C.put(h[1], "Shells", _mesh("shells"), C.mat("seashell", GAPE + MOVE + SHELLS, {"hinge": _hinge(), "sand": "#cfb68d", "tar": "#7c6040",
			"pink": "#e07f8d", "blush": "#f8d3c8", "amber": "#dd9c62", "cream": "#f6e4c4", "teal": "#57a898", "foam": "#d3ece0", "nacre": "#f1e9e4", "coral": "#dd4f5c",
			"star": "#e58045", "warm": "#ffe3b8"}, "diffuse_burley, cull_disabled")).extra_cull_margin = 0.03
	var glow: String = C.GLOW.replace("varying float bright;", "varying float bright;\n" + GAPE).replace("vc.g * (1.0", "vc.g * (0.05 + 0.95 * gape(TIME)) * (1.0")
	C.put(h[1], "Glow", _mesh("glow"), C.mat("seashell_glow", glow, {"tint": "#ffd59a", "core": "#fff4e2", "breathe": 0.1},
			"unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled")).extra_cull_margin = 0.06
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		if what == "glow":
			C.glow(b, _pearl_at() + C.radial(deg_to_rad(CLAM)) * 0.004, 0.052, 0.3, 0.75)
		else:
			_rope(b)
			for f: Array in FANS:
				_scallop(b, f)
			for i in CONCHES.size():
				_conch(b, i)
			_clam(b)
			_starfish(b)
			_coral(b, 1.5, 0.004, 1.12)
			_coral(b, 249.5, -0.007, 1.12)
			_barnacles(b)
			_pearls(b)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# ---- helpers ----

# A grid of rows with one winding, its front toward `out`. (C.cloth picks "mostly upward", which is no use for a shell on edge.)
static func _skin(b, rows: Array, uvs: Array, out: Vector3) -> void:
	var n: int = rows[0].size()
	var base: int = b.v.size()
	var sum := 0.0
	b.group()
	for i in rows.size():
		for j in n:
			b.add(rows[i][j], uvs[i][j])
			if i > 0 and j > 0:
				sum += ((rows[i][j] as Vector3) - rows[i - 1][j - 1]).cross((rows[i - 1][j] as Vector3) - rows[i][j - 1]).dot(out)
	for i in rows.size() - 1:
		for j in n - 1:
			var a := base + i * n + j
			b.idx.append_array([a, a + 1, a + n + 1, a, a + n + 1, a + n] if sum >= 0.0 else [a, a + n + 1, a + 1, a, a + n, a + n + 1])


# A small ball: `lat` rings between its poles.
static func _ball(b, c: Vector3, r: float, lat: int, lon: int) -> void:
	b.group()
	var base: int = b.v.size()
	for i in lat:
		var th := PI * (i + 1.0) / (lat + 1.0)
		for j in lon:
			var ph := TAU * (j + 0.5 * (i % 2)) / lon
			b.add(c + Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph)) * r)
	var top: int = b.add(c + Vector3(0, r, 0))
	var low: int = b.add(c - Vector3(0, r, 0))
	for j in lon:
		var j2 := (j + 1) % lon
		var last := base + (lat - 1) * lon
		b.tri(top, base + j, base + j2, (b.v[base + j] as Vector3) - c + Vector3(0, r, 0))
		b.tri(low, last + j, last + j2, (b.v[last + j] as Vector3) - c - Vector3(0, r, 0))
		for i in lat - 1:
			var p := base + i * lon
			var q := p + lon
			for t: Array in ([[p + j, p + j2, q + j], [p + j2, q + j2, q + j]] if i % 2 == 0 else [[p + j, p + j2, q + j2], [p + j, q + j2, q + j]]):
				b.tri(t[0], t[1], t[2], ((b.v[t[0]] as Vector3) + b.v[t[1]] + b.v[t[2]]) / 3.0 - c)


# ---- the rope (part 0): UV.x round one strand, UV.y along the ring ----

static func _rope(b) -> void:
	var segs := 92
	var rows := []
	var uvs := []
	var b0: int = b.v.size()
	for j in 10:
		var row := []
		var uvr := []
		for i in segs + 1:
			var a := TAU * i / segs
			var s := TAU * (float(i) * TURNS / segs - float(j) / 9.0)     # (this way round each square is cut across its short side)
			# (three strands: each has a groove and two points on its round side)
			var r := ROPE * (0.74 if j % 3 == 0 else 1.03) * (1.0 + 0.06 * (K.noise2(a * 9.0, j / 3) - 0.5))
			var c := C.radial(a) * R + Vector3(0, 0.0016 * sin(3.0 * a + 0.5) + 0.0009 * sin(7.0 * a), 0)
			row.append(c + C.radial(a) * cos(s) * r + Vector3(0, sin(s) * r, 0))
			uvr.append(Vector2(j / 3.0, float(i) / segs))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color.WHITE, 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - C.radial(atan2(p.z, p.x)) * R, false, uvs)


# ---- scallops (part 1; their ears part 1 too): UV.x across the ribs, UV.y from the hinge to the rim ----

static func _axes(deg: float, lean: float, turn: float, tip: float) -> Array:
	var a := deg_to_rad(deg)
	var o := C.radial(a)
	var t := C.around(a)
	var up := Vector3(0, 1, 0)
	var x := t * cos(turn) + o * sin(turn)
	var z := o * cos(turn) - t * sin(turn)
	var y := up * cos(lean) + z * sin(lean)
	z = z * cos(lean) - up * sin(lean)
	return [x * cos(tip) + y * sin(tip), y * cos(tip) - x * sin(tip), z]


static func _scallop(b, f: Array) -> void:
	var ax := _axes(f[0], f[2], f[3], f[4])
	var a := deg_to_rad(f[0])
	var l: float = f[1]
	var root := C.radial(a) * (R + 0.0035) + Vector3(0, 0.0035, 0)
	var id := K.hash1(float(f[0]) * 0.37)
	var ribs := 11
	var rows := []
	var uvs := []
	for u: float in [0.02, 0.2, 0.43, 0.68, 0.89, 1.0]:
		var row := []
		var uvr := []
		for j in ribs * 2 + 1:
			var v := float(j) / (ribs * 2)
			var x := v * 2.0 - 1.0
			var be := x * (0.8 + 0.3 * smoothstep(0.0, 0.55, u))
			var crest := 1.0 if j % 2 == 1 else -1.0
			var reach := l * u * (0.55 + 0.45 * cos(be) + 0.022 * crest * smoothstep(0.6, 1.0, u))
			var dome := 0.3 * l * pow(sin(PI * pow(u, 0.6) * 0.97), 0.85) * (1.0 - 0.55 * x * x)
			row.append(root + (ax[0] as Vector3) * sin(be) * reach + (ax[1] as Vector3) * cos(be) * reach + (ax[2] as Vector3) * (dome + crest * 0.013 * l * u))
			uvr.append(Vector2(v * ribs, u))
		rows.append(row)
		uvs.append(uvr)
	b.paint(Color(float(f[5]) / 4.0, id, 0), 1.0)
	_skin(b, rows, uvs, ax[2])
	# the two ears at its hinge
	b.paint(Color(float(f[5]) / 4.0, id, 1), 1.0)
	for sd: float in [1.0, -1.0]:
		var ear := []
		var euv := []
		for i in 3:
			var h := i / 2.0
			var row := []
			for j in 2:
				var x: float = [0.0, 0.3 - 0.1 * h][j]
				row.append(root + (ax[0] as Vector3) * sd * l * x + (ax[1] as Vector3) * l * (0.2 * h - 0.02) + (ax[2] as Vector3) * l * (0.05 + 0.03 * h - 0.05 * j))
			ear.append(row)
			euv.append([Vector2(0.0, h), Vector2(4.0, h)])
		_skin(b, ear, euv, ax[2])


# ---- conches (part 2; the mouth part 3): UV.x turns round it, UV.y down each whorl ----

static func _conch(b, i: int) -> void:
	var q: Array = CONCHES[i]
	var a := deg_to_rad(q[0])
	var o := C.radial(a)
	var t: Vector3 = C.around(a) * float(q[3])
	var up := Vector3(0, 1, 0)
	var k: float = q[1]
	# its axis from the point down to the spout, and which way its mouth looks
	var ax := (-t * cos(float(q[2])) - up * sin(float(q[2])) + o * 0.18).normalized()
	var ex := (o * cos(float(q[4])) + up * sin(float(q[4])))
	ex = (ex - ax * ex.dot(ax)).normalized()
	var ez := ax.cross(ex)
	var grow := 1.72
	var turns := 3.5
	var per := 12
	var apex := o * (R + 0.012) + up * (0.0125 + 0.006 * k) - ax * 0.034 * k
	var at := func(turn: float, out: float, down: float) -> Vector3:
		var g := TAU * (turn - turns) - 0.5
		var s := pow(grow, turn - turns) * k
		return apex + ax * 0.033 * down * s + (ex * cos(g) + ez * sin(g)) * 0.0145 * out * s
	# (each whorl's foot is the next one's shoulder line: the first numbers are the last ones over `grow`)
	var prof := [Vector2(0.78 / grow, 1.0 / grow), Vector2(0.9, 0.66), Vector2(1.0, 0.82), Vector2(0.78, 1.0)]
	var base_ := [Vector2(0.78, 1.0), Vector2(0.5, 1.22), Vector2(0.27, 1.48), Vector2(0.17, 1.74)]
	b.paint(Color(i / 4.0, K.hash1(i * 3.1), 0), 2.0)
	var n := int(turns * per)
	var mid := func(p: Vector3) -> Vector3: return p - apex - ax * (p - apex).dot(ax)
	for part in 2:
		var pts: Array = base_ if part else prof
		var from := n - per if part else 0
		var rows := []
		var uvs := []
		for s in range(from, n + 1):
			var row := []
			var uvr := []
			for j in pts.size():
				var p: Vector2 = pts[j]
				if j == 1 and part == 0:
					p.x += 0.1 if s % 2 == 0 else -0.03          # (knobs along the shoulder)
				row.append(at.call(float(s) / per, p.x, p.y))
				uvr.append(Vector2(float(s) / per, j / 3.0 + part))
			rows.append(row)
			uvs.append(uvr)
		b.group()
		b.grid(rows, func(p: Vector3) -> Vector3: return mid.call(p), false, uvs)
	# the lip turned out round the mouth, and the pink inside it
	var rim := []
	for p: Vector2 in [prof[0], prof[1], prof[2], prof[3], base_[1], base_[2], base_[3]]:
		rim.append(p)
	var lip := [[], [], [], []]
	var luv := [[], [], [], []]
	for j in rim.size():
		var p: Vector2 = rim[j]
		var f := float(j) / (rim.size() - 1)
		var fl := sin(PI * clampf(f * 0.9 + 0.08, 0.0, 1.0))
		lip[0].append(at.call(turns, p.x, p.y))
		lip[1].append(at.call(turns + 0.055, p.x * (1.0 + 0.3 * fl) + 0.05 * fl, p.y + 0.03 * fl))
		lip[2].append(at.call(turns + 0.045, p.x * (1.0 + 0.12 * fl), p.y))
		lip[3].append(at.call(turns + 0.02, 0.1 + 0.12 * (1.0 - f), lerpf(0.72, 1.7, f)))
		for r in 4:
			luv[r].append(Vector2([0.0, 0.3, 0.45, 1.0][r], f))
	b.paint(Color(i / 4.0, 0, 0), 3.0)
	var ahead: Vector3 = (at.call(turns + 0.05, 1.0, 1.0) as Vector3) - (at.call(turns, 1.0, 1.0) as Vector3)
	_skin(b, [lip[0], lip[1]], [luv[0], luv[1]], ex + ahead * 60.0)
	_skin(b, [lip[1], lip[2], lip[3]], [luv[1], luv[2], luv[3]], ahead)


# ---- the clam (part 4 its lower half, 5 the upper one, 6 the pearl) ----

static func _hinge() -> Vector3:
	return C.radial(deg_to_rad(CLAM)) * (R - 0.0165) + Vector3(0, 0.0215, 0)


static func _pearl_at() -> Vector3:
	return _hinge() + C.radial(deg_to_rad(CLAM)) * CLAM_L * 0.52 + Vector3(0, -0.0015, 0)


static func _clam(b) -> void:
	var o := C.radial(deg_to_rad(CLAM))
	var t := C.around(deg_to_rad(CLAM))
	var up := Vector3(0, 1, 0)
	var l := CLAM_L
	for top: float in [-1.0, 1.0]:
		# (the upper half is built shut, rim on rim; MOVE opens it)
		var tilt := -0.1
		var oo := o * cos(tilt) + up * sin(tilt)
		var uu := up * cos(tilt) - o * sin(tilt)
		var rows := []
		var uvs := []
		for u: float in [0.0, 0.14, 0.4, 0.7, 0.9, 1.0]:
			var row := []
			var uvr := []
			for j in 21:
				var x := j / 10.0 - 1.0
				var be := x * 1.36
				var fold := -cos(x * PI * 4.0)
				var reach := l * u * (1.0 - 0.1 * x * x + 0.05 * fold * u * u)
				var deep := 0.47 * l * pow(maxf(sin(PI * pow(u, 0.62)), 0.0), 0.8) * (1.0 - pow(absf(x), 2.6))
				var wave := l * 0.085 * fold * u * u * (1.0 - 0.5 * absf(x))
				row.append(_hinge() + t * (sin(be) * reach * 1.04 + x * l * 0.26 * (1.0 - u)) + oo * cos(be) * reach + uu * (top * (deep + 0.0004 * u) + wave))
				uvr.append(Vector2(j / 2.5 + 0.5, u))
			rows.append(row)
			uvs.append(uvr)
		b.paint(Color(0.0, 0.4, 0), 5.0 if top > 0.0 else 4.0)
		_skin(b, rows, uvs, uu * top)
	b.paint(Color(0.0, 0.2, 1.0), 6.0)
	_ball(b, _pearl_at(), 0.0102, 6, 12)


# ---- the small things ----

# A starfish holding on to the rope (part 7): UV its own disc.
static func _starfish(b) -> void:
	var a := deg_to_rad(41.5)
	var o := C.radial(a)
	var t := C.around(a)
	var up := Vector3(0, 1, 0)
	var z := (o * 0.9 + up * 0.45).normalized()
	var y := (up - z * up.dot(z)).normalized()
	var c := o * R + z * 0.0112
	var rows := []
	var uvs := []
	for r: float in [0.0, 0.3, 0.55, 0.8, 1.0]:
		var row := []
		var uvr := []
		for j in 21:
			var an := TAU * j / 20.0 + 0.35
			var arm := absf(fposmod(j / 4.0 + 0.5, 1.0) - 0.5) * 2.0         # 0 along an arm, 1 between two
			var reach: float = 0.0265 * r * [1.0, 0.68, 0.4][roundi(arm * 2.0)] * (1.0 + 0.08 * sin(floorf(j / 4.0) * 2.3))
			var p := Vector2(cos(an), sin(an)) * reach
			var bow := 0.006 * (1.0 - r * r) * (1.0 - 0.3 * arm) + 0.0012 * (1.0 - arm)
			row.append(c + t * p.x + y * p.y + z * (bow - 11.0 * p.y * p.y - 2.0 * p.x * p.x))
			uvr.append(Vector2(an, r))
		rows.append(row)
		uvs.append(uvr)
	b.paint(Color(0, 0.5, 0), 7.0)
	_skin(b, rows, uvs, z)


# A sprig of coral (part 8): UV2.x along each branch, the color's red how near the tips it is.
static func _coral(b, deg: float, out: float, k: float) -> void:
	var a := deg_to_rad(deg)
	var o := C.radial(a)
	var t := C.around(a)
	var up := Vector3(0, 1, 0)
	var from := o * (R + out) + up * 0.004
	# each branch: [its points (along the ring, up, outward, mm), radius at its foot and tip]
	for q: Array in [[[Vector3(0, 0, 0), Vector3(1, 14, 2), Vector3(-2, 28, 5), Vector3(1, 43, 8)], 3.4, 1.5], [[Vector3(1, 11, 2), Vector3(9, 19, 5), Vector3(13, 30, 9)], 2.6, 1.3],
			[[Vector3(-1, 20, 3), Vector3(-9, 27, 2), Vector3(-13, 38, 3)], 2.4, 1.3], [[Vector3(9, 19, 5), Vector3(17, 21, 9), Vector3(22, 27, 11)], 2.0, 1.2],
			[[Vector3(-1, 31, 5), Vector3(6, 37, 3), Vector3(9, 45, 2)], 2.0, 1.2], [[Vector3(-9, 27, 2), Vector3(-17, 28, 6), Vector3(-21, 33, 8)], 1.9, 1.1],
			[[Vector3(0, 6, 1), Vector3(-9, 12, 6), Vector3(-15, 21, 10)], 2.4, 1.3]]:
		var path := []
		for p: Vector3 in q[0]:
			path.append(from + (t * p.x + up * p.y + o * p.z) * 0.001 * k)
		b.paint(Color(clampf((float((q[0] as Array)[0].y)) / 45.0, 0, 1), clampf(float((q[0] as Array)[-1].y) / 45.0, 0, 1), 0), 8.0)
		var r0: float = q[1]
		var r1: float = q[2]
		C.stem(b, path, 4, 5, func(f: float) -> float: return (lerpf(r0, r1, f) * (1.0 if f < 0.9 else 1.12)) * 0.001 * k, b.cur_col, 8.0, Callable(), o)


# Barnacles in small colonies (part 9; UV.y 0 at the foot, 1 at the lip, 2 down in the hole).
static func _barnacles(b) -> void:
	for q: Array in [[76.0, 0.25, 3.4], [73.5, 0.75, 2.6], [78.0, -0.35, 2.3], [152.0, 0.1, 3.2], [149.0, -0.5, 2.5], [217.0, 0.5, 3.4], [220.0, 0.0, 2.6], [298.0, -0.1, 3.0],
			[326.0, 0.4, 3.5], [329.0, -0.2, 2.6], [323.5, -0.3, 2.2], [104.5, -0.1, 2.8]]:
		var a := deg_to_rad(q[0])
		var o := C.radial(a)
		var z := o * cos(float(q[1])) + Vector3(0, sin(float(q[1])), 0)
		var x := C.around(a)
		var y := z.cross(x)
		var c := o * R + z * ROPE * 0.86
		var r: float = float(q[2]) * 0.001
		var rows := []
		var uvs := []
		for s: Array in [[1.25, 0.0, 0.0], [0.72, 1.25, 1.0], [0.42, 1.15, 1.3], [0.22, 0.4, 2.0]]:
			var row := []
			var uvr := []
			for j in 8:
				var an := TAU * j / 7.0
				var w := 1.0 + 0.14 * sin(j % 7 * 2.4 + float(q[0]))
				row.append(c + (x * cos(an) + y * sin(an)) * r * float(s[0]) * w + z * r * float(s[1]))
				uvr.append(Vector2(j, s[2]))
			rows.append(row)
			uvs.append(uvr)
		b.paint(Color(0, K.hash1(q[0]), 0), 9.0)
		_skin(b, rows, uvs, z)


# Pearls (part 6): small ones on a string wound round the rope, big ones where they came to rest. Color: its tint, a number of
# its own.
static func _pearls(b) -> void:
	for i in 40:
		var a := TAU * (i + 0.5) / 40.0
		var g := a * -9.0 + 0.6
		b.paint(Color(0.12 * K.hash1(i * 1.9), K.hash1(i * 2.3), 0), 6.0)
		_ball(b, C.radial(a) * (R + cos(g) * 0.0108) + Vector3(0, sin(g) * 0.0108 + 0.0016 * sin(3.0 * a + 0.5), 0), 0.0031, 3, 6)
	# [where, outward, up, radius, tint (0 white, 0.5 rose, 1 sea gray)]
	for q: Array in [[107.0, 0.0105, 0.0105, 0.0078, 0.0], [100.5, 0.0145, -0.0035, 0.0052, 0.5], [73.0, 0.012, 0.0095, 0.0066, 0.45], [80.0, 0.0145, -0.002, 0.0046, 0.0], [49.0, 0.004, 0.0145, 0.0072, 0.0],
			[36.0, -0.004, 0.0135, 0.0058, 0.9], [8.5, 0.0125, 0.0085, 0.007, 0.0], [354.0, 0.0125, 0.008, 0.006, 0.5], [173.0, 0.0125, 0.0095, 0.007, 0.1], [194.5, 0.0115, 0.0095, 0.0062, 0.9],
			[218.5, 0.0095, 0.0125, 0.0074, 0.0], [249.0, 0.012, 0.009, 0.0068, 0.4], [280.0, 0.0125, 0.0085, 0.0074, 0.0], [299.0, 0.011, 0.0105, 0.0056, 0.5], [327.0, 0.0085, 0.013, 0.0075, 0.05],
			[131.0, 0.013, 0.007, 0.0056, 0.9]]:
		b.paint(Color(q[4], K.hash1(q[0]), 0), 6.0)
		_ball(b, C.radial(deg_to_rad(q[0])) * (R + float(q[1])) + Vector3(0, q[2], 0), q[3], 5, 9)


# ---------------- shaders ----------------

# How wide open the clam is, 0 to 1: open a while, then it shuts, slowly (every 15 seconds; that divides an hour, when TIME starts over).
const GAPE := """
float gape(float t) { return smoothstep(-0.85, 0.35, sin(t * TAU / 15.0 + 4.2)); }
"""

const MOVE := """
uniform vec3 hinge;
varying float ajar;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	ajar = gape(TIME);
	if (pt > 4.5 && pt < 5.5) {
		// (the hinge lies along the ring, and the clam looks straight ahead)
		float g = -(0.03 + 0.7 * ajar + 0.02 * sin(TIME * TAU / 6.0));
		mat2 m = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g)));
		VERTEX.yz = hinge.yz + m * (VERTEX.yz - hinge.yz);
		NORMAL.yz = m * NORMAL.yz;
	}
}
"""

const SHELLS := """
uniform vec3 sand; uniform vec3 tar; uniform vec3 pink; uniform vec3 blush; uniform vec3 amber; uniform vec3 cream; uniform vec3 teal; uniform vec3 foam;
uniform vec3 nacre; uniform vec3 coral; uniform vec3 star; uniform vec3 warm;
// which way s climbs over the surface, and how fast (s one of the mesh's own coordinates: smooth, no screen squares)
vec3 climb(vec3 vtx, vec3 nrm, float s) {
	vec3 dpx = dFdx(vtx);
	vec3 dpy = dFdy(vtx);
	vec3 r1 = cross(dpy, nrm);
	vec3 r2 = cross(nrm, dpx);
	float det = dot(dpx, r1);
	return abs(det) > 1e-14 ? (dFdx(s) * r1 + dFdy(s) * r2) / det : vec3(0.0);
}
// mother of pearl: rose, gold and green slide over it as the view turns
vec3 pearly(vec3 base, float face, float n) {
	float k = face * 2.1 + n * 0.9;
	vec3 hue = 0.5 + 0.5 * cos(TAU * (k + vec3(0.0, 0.36, 0.62)));
	return base * mix(vec3(1.0), 0.8 + 0.32 * hue, 0.5);
}
void fragment() {
	vec3 c;
	vec3 lit = vec3(0.05);
	vec3 n0 = normalize(NORMAL);
	float face = clamp(abs(dot(n0, VIEW)), 0.0, 1.0);
	float cloud = n3(rp * 60.0);
	float fine = n3(rp * 420.0);
	float px = length(fwidth(rp)) * 1000.0;                // (a pixel, in mm)
	float calm = clamp(1.6 - px * 1.1, 0.0, 1.0);
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	if (pt < 0.5) {
		// rope: three strands, each laid up of yarns, gray with salt, fuzzy
		float s = fract(UV.x);
		float y = UV.x * 5.0 - UV.y * 182.0;           // (yarns lie nearly along the rope)
		float yarn = sin(y * TAU);
		float far = clamp(1.4 - fwidth(y) * 1.8, 0.0, 1.0);
		c = mix(tar, sand, smoothstep(0.02, 0.36, min(s, 1.0 - s)));
		c *= mix(1.0, 0.86 + 0.2 * smoothstep(-0.9, 0.5, yarn), far) * (0.85 + 0.25 * cloud);
		c = mix(c, vec3(0.9, 0.87, 0.8), 0.35 * smoothstep(0.55, 0.8, n3(rp * 130.0)));
		c *= 0.9 + 0.2 * mix(0.5, fine, calm);
		NORMAL = normalize(n0 - climb(VERTEX, n0, y) * cos(y * TAU) * TAU * 0.0002 * far);
		ROUGHNESS = 0.9;
		SPECULAR = 0.2;
	} else if (pt < 1.5 || (pt > 3.5 && pt < 5.5)) {
		bool clam = pt > 3.5;
		int kind = int(vc.r * 4.0 + 0.5);
		vec3 deep = kind == 0 ? pink : (kind == 1 ? amber : teal);
		vec3 pale = kind == 0 ? blush : (kind == 1 ? cream : foam);
		if (clam) { deep = mix(pink, amber, 0.35); pale = mix(blush, cream, 0.5); }
		float u = clamp(UV.y, 0.0, 1.0);
		bool ear = vc.b > 0.5 && !clam;
		float s = UV.x;                                    // (whole numbers in the grooves)
		float rib = 0.5 - 0.5 * cos(s * TAU);
		float ribs = ear ? 0.0 : smoothstep(0.05, 0.3, u);
		vec3 across = climb(VERTEX, n0, s);
		vec3 along = climb(VERTEX, n0, u);
		// growth lines: they run round the fan, bending a little at every rib
		float g = u * u * 9.0 + 0.25 * (cloud - 0.5) + vc.g * 5.0 - 0.1 * rib;
		float band = n3(vec3(g * 0.85, vc.g * 30.0, 2.0)) * 0.75 + 0.25 * n3(vec3(g * 2.6, s * 0.35, vc.g * 9.0));
		float line = g * 5.0;
		float lf = clamp(1.4 - fwidth(line) * 1.7, 0.0, 1.0);
		if (FRONT_FACING) {
			// deep at the hinge, paling outward, with a few broad bands and thin dark rests between seasons
			c = mix(deep, pale, clamp(0.12 + 0.42 * u + 0.75 * (band - 0.42), 0.0, 0.85));
			c = mix(c, deep * 0.82, 0.5 * smoothstep(0.1, 0.0, abs(fract(g * 0.42 + 0.3) - 0.5)));
			c = mix(c * vec3(0.84, 0.79, 0.81), mix(c, pale, 0.2), smoothstep(0.05, 0.75, mix(0.7, rib, ribs)));
			c = mix(c, pale, 0.6 * smoothstep(0.955, 1.0, u));
			c *= mix(1.0, 0.92 + 0.1 * smoothstep(-0.6, 0.6, sin(line * TAU)), lf);
			c = mix(c, vec3(0.93, 0.92, 0.88), 0.32 * smoothstep(0.62, 0.8, n3(rp * 190.0)) * calm);
			NORMAL = normalize(n0 - across * sin(s * TAU) * PI * (clam ? 0.0008 : 0.001) * ribs * (0.4 + 0.6 * u)
					+ along * cos(line * TAU) * lf * 0.0022 * (0.3 + u));
			ROUGHNESS = 0.42;
			SPECULAR = 0.42;
			if (ear) { c *= 0.9; }
		} else {
			// the pearly inside: the ribs show only by the rim, which keeps the shell's color
			c = mix(nacre, pearly(nacre, face, cloud * 0.8 + u * 0.5), 0.72) * 0.86;
			c = mix(c, deep, 0.55 * smoothstep(0.62, 1.0, u + 0.12 * (cloud - 0.5)));
			c = mix(c, mix(deep, nacre, 0.3) * 0.8, 0.6 * smoothstep(0.5, 0.0, u));
			float in_ = ribs * smoothstep(0.3, 1.0, u);
			c *= 1.0 - 0.2 * in_ * rib;
			c = mix(c, pale, 0.7 * smoothstep(0.965, 1.0, u));
			NORMAL = normalize(n0 + across * sin(s * TAU) * PI * 0.0008 * in_);
			ROUGHNESS = 0.36;
			SPECULAR = 0.4;
			lit = vec3(0.05);
			if (clam) {
				// the pearl lights the hollow round it
				vec3 q = rp - hinge - vec3(0.0, -0.0015, 0.0245);
				float d = length(q * vec3(1.0, 0.8, 1.0));
				lit += lin(warm) * 0.5 * exp(-d * 62.0) * (0.35 + 0.65 * ajar);
				// (deeper in the hollow, with the pale line where the clam was fastened)
				c *= mix(0.5, 0.92, ajar) * mix(0.72, 1.0, smoothstep(0.1, 0.75, u));
				c = mix(c, mix(pink, nacre, 0.35), 0.4 * smoothstep(0.035, 0.0, abs(u - 0.7 + 0.02 * cos(s * TAU))));
			}
		}
		BACKLIGHT = lin(mix(c, deep, 0.4)) * 0.22;
	} else if (pt < 2.5) {
		// a conch: flamed with brown, fine cords winding round it, paler on its knobs
		float cord = UV.y * 6.0;
		float far = clamp(1.4 - fwidth(cord) * 1.8, 0.0, 1.0);
		float flame = n3(vec3(UV.x * 9.0 + 0.5 * sin(UV.y * 5.0), UV.y * 1.1, vc.r * 20.0));
		vec3 a = int(vc.r * 4.0 + 0.5) == 1 ? teal : (int(vc.r * 4.0 + 0.5) == 2 ? pink : amber);
		c = mix(cream, a, smoothstep(0.42, 0.68, flame) * 0.85);
		c = mix(c, mix(a, tar, 0.5), 0.5 * smoothstep(0.7, 0.82, flame));
		c = mix(c, mix(a, tar, 0.35), 0.5 * (smoothstep(0.1, 0.0, UV.y) + smoothstep(0.93, 1.0, UV.y) * step(UV.y, 1.01)));
		c *= mix(1.0, 0.93 + 0.1 * sin(cord * TAU), far);
		c *= 0.94 + 0.1 * cloud;
		NORMAL = normalize(n0 - climb(VERTEX, n0, cord) * cos(cord * TAU) * TAU * 0.00009 * far);
		ROUGHNESS = 0.42;
		SPECULAR = 0.42;
	} else if (pt < 3.5) {
		c = mix(cream, pink, smoothstep(0.1, 0.5, UV.x));
		c = mix(c, mix(pink, coral, 0.6) * 0.6, smoothstep(0.55, 1.0, UV.x));
		c = mix(c, pearly(c, face, cloud), 0.6);
		ROUGHNESS = 0.3;
		SPECULAR = 0.5;
	} else if (pt < 6.5) {
		// a pearl: a soft window of light, the color of its own skin deeper in, cooler at the edge
		bool magic = vc.b > 0.5;
		vec3 body = vc.r < 0.3 ? vec3(0.93, 0.9, 0.86) : (vc.r < 0.7 ? vec3(0.93, 0.79, 0.78) : vec3(0.66, 0.74, 0.76));
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, n0);
		c = pearly(body, face, vc.g + cloud * 0.25);
		c *= mix(0.6, 1.0, smoothstep(-0.7, 0.45, rr.y));
		c = mix(c, vec3(1.0, 0.99, 0.97), 0.75 * smoothstep(0.62, 0.86, rr.y));
		c = mix(c, vec3(0.72, 0.76, 0.86), 0.4 * pow(1.0 - face, 2.5));
		ROUGHNESS = 0.27;
		SPECULAR = 0.45;
		lit = vec3(0.1);
		if (magic) {
			c = mix(c, warm, 0.35);
			lit = lin(warm) * (0.35 + 0.35 * smoothstep(0.2, 0.9, face)) + 0.1;
		}
		c *= magic ? 0.8 : 0.9;
	} else if (pt < 7.5) {
		// the starfish: rows of pale knobs down the middle of its arms and along their sides
		float arm = (fract((UV.x - 0.35) / TAU * 5.0 + 0.5) - 0.5) * 2.0;
		float r = UV.y;
		c = mix(star, coral, 0.45 * smoothstep(0.35, 0.0, r) + 0.25 * cloud);
		vec2 q = vec2(arm * r * 5.2, r * 9.0);
		q.y += 0.5 * mod(floor(q.x + 0.5), 2.0);
		float far = clamp(1.5 - fwidth(q.y) * 1.7, 0.0, 1.0);
		float dot_ = smoothstep(0.36, 0.2, length(fract(q + 0.5) - 0.5)) * far;
		c = mix(c, cream, dot_ * 0.8);
		c *= 0.9 + 0.15 * mix(0.5, fine, calm);
		if (!FRONT_FACING) { c = mix(c, cream, 0.5) * 0.8; }
		NORMAL = relief(VERTEX, n0, dot_ * 0.0005 * calm);
		ROUGHNESS = 0.7;
	} else if (pt < 8.5) {
		// coral: paler toward its tips, pitted all over with tiny white polyps
		float tip = mix(vc.r, vc.g, UV2.x);
		c = mix(coral * 0.85, mix(coral, blush, 0.55), smoothstep(0.35, 1.0, tip));
		c = mix(c, cream, 0.55 * smoothstep(0.82, 1.0, UV2.x));
		float pit = n3(rp * 620.0);
		c = mix(c, blush, 0.6 * smoothstep(0.66, 0.78, pit) * calm);
		c *= 0.92 + 0.14 * cloud;
		NORMAL = relief(VERTEX, n0, pit * 0.0004 * calm);
		ROUGHNESS = 0.75;
	} else {
		// barnacles: chalky plates, a dark hole
		float plate = abs(fract(UV.x + 0.5) - 0.5);
		c = mix(vec3(0.66, 0.6, 0.55), vec3(0.82, 0.78, 0.71), smoothstep(0.0, 0.2, plate));
		c = mix(c, mix(c, pink, 0.35), 0.6 * smoothstep(0.7, 0.0, UV.y));
		c *= mix(1.0, 0.32, smoothstep(1.25, 1.9, UV.y));
		c *= 0.88 + 0.2 * mix(0.5, fine, calm);
		ROUGHNESS = 0.9;
	}
	ALBEDO = lin(c) * 0.86;
	EMISSION = lin(c) * lit;
}
"""
