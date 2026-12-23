# Dark spires: a cluster of gothic towers in place of each horn, standing on a crag of black rock whose claws grip the head.
# One tall tower with buttresses, battlements and pinnacles, three smaller ones round it, a bridge between two of them; steep
# slate roofs with gold finials, pointed windows with firelight behind them. The two sides are not the same castle.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_spire"
const CROWN_LABEL := "Dark spires"

const DIR := Vector3(0.52, 0.85, 0.03)
# the towers of each side: [x (outward), z (front), radius, top of the wall, tip of the roof, sides, battlements?]
const LEFT := [[0.012, -0.006, 0.0225, 0.14, 0.285, 8, true], [0.058, -0.006, 0.0145, 0.106, 0.2, 8, false], [-0.0225, -0.01, 0.0137, 0.083, 0.163, 6, false], [0.006, 0.0305, 0.016, 0.054, 0.124, 8, true]]
const RIGHT := [[0.013, -0.005, 0.0225, 0.13, 0.265, 8, true], [0.058, -0.004, 0.0148, 0.076, 0.156, 6, false], [-0.0215, -0.013, 0.0137, 0.115, 0.208, 8, false], [0.011, 0.031, 0.0156, 0.064, 0.138, 8, true]]
const STONE := 0.0
const SLATE := 1.0
const GLASS := 2.0
const TRIM := 3.0
const GOLD := 4.0
const ROCK := 5.0

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "SpireHorns"
	var mat: ShaderMaterial = C.mat("spire", SHADER, {"stone": "#48464f", "pale": "#958f97", "mortar": "#25232a", "slate": "#2f3547", "slate_dark": "#141620", "rock": "#1c1b21",
			"rock_edge": "#625f6b", "fire": "#ff6a10", "warm": "#ffb84a"}, "diffuse_burley, cull_disabled")
	for side: float in [1.0, -1.0]:
		var mi: MeshInstance3D = C.put(n, "HornL" if side > 0.0 else "HornR", _castle(side, _grips(hull, side)), mat)
		mi.position = C.root(hull, DIR, side, 0.0)
		mi.scale = Vector3.ONE * C.head(hull)["k"] * C.HORNS
	return n


# ---- the rock ----

# How high the usual head stands at x, z from the root (a horn's own measures).
static func _dome(x: float, z: float) -> float:
	return -7.0 * (pow(x + 0.048, 2.0) - 0.0023) - 4.5 * (pow(z + 0.03, 2.0) - 0.0009)


# The claws' paths, laid along this head's own surface (kept near the usual dome, so a hair bun doesn't throw them about).
static func _grips(hull: PackedVector3Array, side: float) -> Array:
	var h: Dictionary = C.head(hull)
	var u: float = h["k"] * C.HORNS
	var root: Vector3 = C.root(hull, DIR, side, 0.0)
	var out := []
	for g: Array in [[72.0, 0.03, 0.074], [118.0, 0.026, 0.062], [22.0, 0.026, 0.052], [-38.0, 0.028, 0.066], [-88.0, 0.03, 0.076], [-132.0, 0.022, 0.054]]:
		var pts := []
		for i in 4:
			var a := deg_to_rad(float(g[0]) + i * 5.0 * (1.0 if side > 0.0 else -1.0))
			var d := lerpf(g[1], g[2], i / 3.0)
			var x := 0.01 + cos(a) * d * 0.86
			var z := sin(a) * d
			var p := Vector3(x * side, _dome(x, z), z)
			if not hull.is_empty():
				var on: Vector3 = (C.root(hull, (root + p * u - (h["centre"] as Vector3)).normalized(), 1.0, 0.0) - root) / u
				p = p.lerp(on, clampf(0.014 / maxf(p.distance_to(on), 0.0001), 0.0, 1.0))
			var n := Vector3(14.0 * (x + 0.048) * side, 1.0, 9.0 * (z + 0.03)).normalized()
			pts.append(p + n * [0.006, 0.0035, 0.001, -0.005][i])
		out.append(pts)
	return out


# A lump of rock in flat faces: rows of points joined, every triangle by itself (UV: the corners, so the shader finds the edges).
static func _facets(b, rows: Array, mid: Callable) -> void:
	var n: int = rows[0].size()
	b.paint(Color(0, 0, 0), ROCK)
	for i in rows.size() - 1:
		for j in n:
			var q := [rows[i][j], rows[i][(j + 1) % n], rows[i + 1][(j + 1) % n], rows[i + 1][j]]
			for t: Array in ([[0, 1, 2], [0, 2, 3]] if (i + j) % 2 == 0 else [[0, 1, 3], [1, 2, 3]]):
				var a: Vector3 = q[t[0]]
				var c: Vector3 = q[t[1]]
				var d: Vector3 = q[t[2]]
				if (c - a).cross(d - a).length_squared() < 1e-15:
					continue
				b.group()
				var v := [b.add(a, Vector2(1, 0)), b.add(c, Vector2(0, 1)), b.add(d, Vector2(0, 0))]
				b.tri(v[0], v[1], v[2], (a + c + d) / 3.0 - (mid.call(i) as Vector3))


static func _rock(b, side: float, grips: Array) -> void:
	var c := Vector3(0.016 * side, -0.004, 0.003)
	var rows := []
	# (height and width of each row: flat on top where the towers stand, a cliff, then drawn in toward the head)
	var shape := [[-0.062, 0.0], [-0.056, 0.34], [-0.043, 0.6], [-0.028, 0.82], [-0.013, 0.97], [0.0, 1.0], [0.0085, 0.93], [0.0145, 0.72], [0.0185, 0.4], [0.0195, 0.0]]
	for i in shape.size():
		var row := []
		for j in 15:
			var a := TAU * (j + 0.5 * (i % 2)) / 15.0
			var out := (0.057 if cos(a) * side > 0.0 else 0.043) * absf(cos(a)) + 0.0455 * absf(sin(a))
			var rag := 1.0 + 0.2 * (K.hash1(i * 3.1 + j * 7.7 + side) - 0.5) + 0.06 * sin(a * 3.0 + side)
			var end := 0.0 if i == 0 or i == shape.size() - 1 else 1.0
			row.append(c + Vector3(cos(a) * out * float(shape[i][1]) * rag, float(shape[i][0]) + 0.0075 * end * (K.hash1(i * 5.3 + j * 2.9 + side) - 0.5), sin(a) * out * float(shape[i][1]) * rag))
		rows.append(row)
	_facets(b, rows, func(_i: int) -> Vector3: return c + Vector3(0, -0.012, 0))
	for g in grips.size():
		var path: Array = K.spline(grips[g], 6)
		var fr: Array = K.frames(path, Vector3.UP)
		var rings := []
		for i in path.size():
			var t := i / 6.0
			var ring := []
			for j in 6:
				var a := TAU * (j + 0.5 * (i % 2)) / 6.0
				var r := (0.0125 * pow(1.0 - t, 0.75) + 0.0012) * lerpf(0.78, 1.25, K.hash1(g * 11.0 + i * 3.7 + j * 1.9 + side))
				ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a) * 0.85) * r)
			rings.append(ring)
		_facets(b, rings, func(i: int) -> Vector3: return ((path[i] as Vector3) + path[mini(i + 1, 6)]) * 0.5)


# ---- masonry ----

# A many-sided tower or roof round the upright at `c`: levels [height, radius] from the bottom up. Each side is flat, its UV
# in lengths (across from its middle, up along it) and UV2.x half its width. soft: the levels run into each other (a roof).
static func _prism(b, c: Vector3, sides: int, levels: Array, part: float, id: float, soft := false) -> void:
	for k in sides:
		var a := TAU * k / sides
		var a0 := a - PI / sides
		var a1 := a + PI / sides
		var run := 0.0
		b.group()
		b.paint(Color(K.hash1(id * 7.3 + k * 3.1), 0, 0), part)
		for i in levels.size() - 1:
			var lo: Array = levels[i]
			var hi: Array = levels[i + 1]
			if not soft:
				b.group()
			var step := Vector2(float(hi[1]) - float(lo[1]), float(hi[0]) - float(lo[0]))
			var w0 := float(lo[1]) * sin(PI / sides)
			var w1 := float(hi[1]) * sin(PI / sides)
			var v0 := run if soft else float(lo[0])
			run += step.length()
			var v1 := run if soft else float(hi[0])
			var up := Vector3(0, 1, 0)
			var v := [b.add(c + C.radial(a0) * float(lo[1]) + up * float(lo[0]), Vector2(-w0, v0), Vector2(w0, 0)), b.add(c + C.radial(a1) * float(lo[1]) + up * float(lo[0]), Vector2(w0, v0), Vector2(w0, 0)),
					b.add(c + C.radial(a1) * float(hi[1]) + up * float(hi[0]), Vector2(w1, v1), Vector2(w1, 0)), b.add(c + C.radial(a0) * float(hi[1]) + up * float(hi[0]), Vector2(-w1, v1), Vector2(w1, 0))]
			var out := C.radial(a) * step.y - up * step.x
			b.tri(v[0], v[1], v[2], out)
			b.tri(v[0], v[2], v[3], out)


# A block standing out of a wall: `c` the middle of its foot, `out` its front, w half across, d half deep; its top slopes
# down to the front by `slope`. No foot and no back.
static func _block(b, c: Vector3, out: Vector3, w: float, d: float, h: float, slope: float, part := STONE) -> void:
	var s := Vector3.UP.cross(out).normalized()
	var at := func(x: float, z: float, y: float) -> Vector3: return c + s * x * w + out * z * d + Vector3(0, y, 0)
	var top := h - slope
	for f: Array in [
			[[-1, 1, 0.0], [1, 1, 0.0], [1, 1, top], [-1, 1, top], out, w], [[1, 1, 0.0], [1, -1, 0.0], [1, -1, h], [1, 1, top], s, d], [[-1, -1, 0.0], [-1, 1, 0.0], [-1, 1, top], [-1, -1, h], -s, d],
			[[-1, 1, top], [1, 1, top], [1, -1, h], [-1, -1, h], out * slope + Vector3.UP * d * 2.0, w]]:
		b.group()
		b.paint(Color(K.hash1(c.x * 911.0 + c.y * 517.0 + float(f[5]) * 99.0), 0, 0), part)
		var v := []
		for i in 4:
			var q: Array = f[i]
			var p: Vector3 = at.call(q[0], q[1], q[2])
			v.append(b.add(p, Vector2(float(f[5]) * (-1.0 if i == 0 or i == 3 else 1.0), p.y), Vector2(f[5], 0)))
		b.tri(v[0], v[1], v[2], f[4])
		b.tri(v[0], v[2], v[3], f[4])


# A pointed window on a wall: `p` the middle of its sill, w half across, h to its point. A raised stone frame, and the glass
# lying back inside it. UV of the glass: across -1..1, up 0..1; color: r its own number, g how bright, b whether it flickers.
static func _window(b, p: Vector3, out: Vector3, w: float, h: float, id: float) -> void:
	var s := Vector3.UP.cross(out).normalized()
	var line := [Vector2(-1, 0), Vector2(1, 0)]
	var spring := 1.0 - 1.55 * w / h
	for i in 5:
		var a := i / 4.0
		# two arcs, each struck from the other side
		var x := 1.0 - a * 2.0
		line.append(Vector2(x, spring + (1.0 - spring) * sqrt(maxf(1.0 - pow((1.0 + absf(x)) * 0.5, 2.0), 0.0)) / 0.866))
	var at := func(q: Vector2, grow: float, off: float) -> Vector3:
		var o := q - Vector2(0, 0.45)
		return p + s * (q.x * w + signf(q.x) * grow * (1.0 if absf(q.x) > 0.2 else 0.0)) + Vector3(0, q.y * h + grow * (1.3 if o.y > 0.35 else (-1.0 if q.y < 0.01 else 0.3)), 0) + out * off
	var r := K.hash1(id * 3.77 + 0.5)
	b.group()
	var fire := Color(r, 0.0 if r < 0.2 else lerpf(0.75, 1.0, K.hash1(id * 1.9)), 1.0 if K.hash1(id * 5.3) > 0.6 else 0.0)
	b.paint(fire, GLASS)
	var mid: int = b.add(p + Vector3(0, h * 0.42, 0) + out * 0.0005, Vector2(0, 0.42))
	var ring := []
	for q: Vector2 in line:
		ring.append(b.add(at.call(q, 0.0, 0.0005), q))
	for i in line.size():
		b.tri(mid, ring[i], ring[(i + 1) % line.size()], out)
	b.paint(fire, TRIM)
	for lay: Array in [[0.0, 0.0003, 0.0014, 0.0022, 0.0], [0.0014, 0.0022, 0.0019, -0.0004, 1.0]]:
		b.group()
		var e := []
		for q: Vector2 in line:
			e.append([b.add(at.call(q, lay[0], lay[1]), Vector2(lay[4], 0), Vector2(1, 0)), b.add(at.call(q, lay[2], lay[3]), Vector2(1, 0), Vector2(1, 0))])
		for i in line.size():
			var j := (i + 1) % line.size()
			var away: Vector3 = ((b.v[e[i][0]] as Vector3) + b.v[e[j][0]]) * 0.5 - (p + Vector3(0, h * 0.42, 0))
			var o: Vector3 = out if float(lay[4]) == 0.0 else (away - out * away.dot(out)) * float(lay[4])
			b.tri(e[i][0], e[j][0], e[j][1], o)
			b.tri(e[i][0], e[j][1], e[i][1], o)


static func _finial(b, p: Vector3, k: float) -> void:
	var rad := [[0.0, 0.0016], [0.12, 0.0016], [0.2, 0.0032], [0.3, 0.0034], [0.42, 0.0014], [0.52, 0.0011], [0.6, 0.0021], [0.68, 0.0019], [0.76, 0.0008], [1.0, 0.0001]]
	C.stem(b, [p, p + Vector3(0, 0.0065, 0) * k, p + Vector3(0, 0.013, 0) * k, p + Vector3(0, 0.0195, 0) * k], 10, 5, func(t: float) -> float: return K.curve(rad, t) * k, Color(0, 0, 0), GOLD)


# A steep roof from `y0` to `y1`, its foot turned out a little over the wall.
static func _roof(b, c: Vector3, sides: int, r: float, y0: float, y1: float, id: float, eave: float) -> void:
	var levels := [[y0 - 0.0012, r * eave * 0.9]]
	for i in 8:
		var t := i / 7.0
		levels.append([lerpf(y0, y1, pow(t, 1.12)), r * (eave * (1.0 - t) + 0.16 * pow(1.0 - t, 7.0)) + 0.0009])
	_prism(b, c, sides, levels, SLATE, id, true)
	_finial(b, c + Vector3(0, y1 - 0.003, 0), clampf(r / 0.017, 0.72, 1.12))


static func _tower(b, t: Array, side: float, id: float) -> void:
	var c := Vector3(float(t[0]) * side, 0, t[1])
	var r: float = t[2]
	var top: float = t[3]
	var n: int = t[5]
	var flat := cos(PI / n)       # (from the middle to a side, as a share of the radius)
	var big := r > 0.018
	var foot := -0.006
	var levels := [[foot, r * 1.2], [0.022, r * 1.17], [0.0265, r]]
	# string courses: one low, one under the top
	for y: float in ([0.066, 0.092] if big else [lerpf(0.03, top, 0.42)]):
		levels.append_array([[y, r], [y + 0.0012, r * 1.02 + 0.0013], [y + 0.0032, r * 1.02 + 0.0013], [y + 0.0052, r]])
	if t[6]:
		levels.append_array([[top - 0.013, r], [top - 0.0065, r * 1.17], [top, r * 1.17], [top, r * 1.02], [top - 0.004, r * 1.02]])
	else:
		levels.append_array([[top - 0.005, r], [top - 0.001, r * 1.1], [top + 0.001, r * 1.1]])
	_prism(b, c, n, levels, STONE, id)
	if t[6]:
		for k in n:
			_block(b, c + C.radial(TAU * k / n) * r * (1.17 * flat - 0.062) + Vector3(0, top - 0.0002, 0), C.radial(TAU * k / n), r * 0.21, r * 0.055, 0.0062, 0.0014)
			_block(b, c + C.radial(TAU * k / n) * r * (1.17 * flat - 0.184) + Vector3(0, top - 0.0002, 0), -C.radial(TAU * k / n), r * 0.21, r * 0.055, 0.0062, 0.0)
	_roof(b, c, n, r * (0.93 if t[6] else 1.0), top - (0.002 if t[6] else 0.0), t[4], id + 20.0, 1.0 if t[6] else 1.12)
	# windows
	for k in n:
		var o := C.radial(TAU * k / n)
		var wall := c + o * r * flat
		var w := r * sin(PI / n)
		if big:
			_window(b, wall + Vector3(0, 0.0985, 0), o, w * 0.5, 0.0215, id * 10.0 + k)
			if k % 2 == 0:
				_window(b, wall + Vector3(0, 0.0735, 0), o, w * 0.36, 0.0125, id * 10.0 + k + 40.0)
				_window(b, wall + Vector3(0, 0.034, 0), o, w * 0.56, 0.026, id * 10.0 + k + 60.0)
		elif k % 2 == (0 if n == 8 else 1) or n == 6:
			var mid := lerpf(0.03, top, 0.42)
			_window(b, wall + Vector3(0, mid + 0.0085, 0), o, w * 0.5, minf((top - mid) * 0.5, 0.021), id * 10.0 + k)
			if mid > 0.052 and k % 4 != 1:
				_window(b, wall + Vector3(0, mid - 0.0175, 0), o, w * 0.38, 0.012, id * 10.0 + k + 40.0)
	if not big:
		return
	# the tall one's buttresses, stepping in as they climb, each with a pinnacle
	for k in 4:
		var o := C.radial(TAU * (k + 0.5) / 4.0)
		var at := c + o * r * flat
		_block(b, at + o * 0.0035 + Vector3(0, foot, 0), o, 0.0041, 0.0055, 0.056, 0.006)
		_block(b, at + o * 0.0018 + Vector3(0, 0.046, 0), o, 0.0034, 0.0042, 0.04, 0.005)
		_prism(b, at + o * 0.0018, 4, [[0.082, 0.0037], [0.09, 0.0037], [0.0905, 0.0046], [0.092, 0.0046], [0.112, 0.0003]], TRIM, id + k)
		# corner turrets on the battlements
		var q := c + o * r * 1.17 * 0.98
		_prism(b, q, 6, [[top - 0.012, 0.001], [top - 0.005, 0.0042], [top + 0.011, 0.0042], [top + 0.012, 0.0052], [top + 0.0135, 0.0052]], TRIM, id + k + 5.0)
		_prism(b, q, 6, [[top + 0.0133, 0.0056], [top + 0.018, 0.0036], [top + 0.034, 0.0003]], SLATE, id + k + 9.0, true)
	# dormers in its roof
	for k: float in [0.5, 1.5]:
		var o := C.radial(PI * k)
		var y := top + (float(t[4]) - top) * 0.2
		var p := c + o * r * 0.6 + Vector3(0, y, 0)
		_block(b, p, o, 0.0036, 0.0048, 0.0085, 0.0)
		_window(b, p + o * 0.0048 + Vector3(0, 0.0008, 0), o, 0.0018, 0.0074, id * 10.0 + k * 2.0 + 80.0)
		var s := Vector3.UP.cross(o)
		for sg: float in [1.0, -1.0]:
			b.group()
			b.paint(Color(0.4, 0, 0), SLATE)
			var v := []
			for e: Array in [[1.0, 0.0072, 0.0072], [1.0, -0.006, 0.0072], [0.0, -0.006, 0.0145], [0.0, 0.0072, 0.0145]]:
				v.append(b.add(p + s * sg * 0.0047 * float(e[0]) + o * float(e[1]) + Vector3(0, e[2], 0), Vector2(e[1], (1.0 - float(e[0])) * 0.0085), Vector2(0.02, 0)))
			var out := s * sg + Vector3(0, 0.6, 0)
			b.tri(v[0], v[1], v[2], out)
			b.tri(v[0], v[2], v[3], out)
		b.group()
		b.paint(Color(0.4, 0, 0), TRIM)
		b.tri(b.add(p + s * 0.004 + o * 0.0053 + Vector3(0, 0.0072, 0)), b.add(p - s * 0.004 + o * 0.0053 + Vector3(0, 0.0072, 0)), b.add(p + o * 0.0053 + Vector3(0, 0.0138, 0)), o)


# A bridge on one arch, from tower to tower (x0..x1 at y), with a low wall each side.
static func _bridge(b, x0: float, x1: float, y: float, z: float, side: float) -> void:
	var n := 7
	for f in 6:
		b.group()
		b.paint(Color(0.3 + f * 0.1, 0, 0), STONE)
		var last := []
		for i in n + 1:
			var t := float(i) / n
			var x := lerpf(x0, x1, t) * side
			var under := y - 0.016 + 0.0125 * sqrt(maxf(1.0 - pow(absf(t * 2.0 - 1.0), 2.2), 0.0))
			var row: Array = [
				[Vector3(x, under, z + 0.0052), Vector3(x, y + 0.0035, z + 0.0052)], [Vector3(x, under, z - 0.0052), Vector3(x, y + 0.0035, z - 0.0052)],
				[Vector3(x, under, z - 0.0052), Vector3(x, under, z + 0.0052)], [Vector3(x, y, z - 0.004), Vector3(x, y, z + 0.004)],
				[Vector3(x, y + 0.0035, z + 0.0036), Vector3(x, y + 0.0035, z + 0.0052)], [Vector3(x, y + 0.0035, z - 0.0052), Vector3(x, y + 0.0035, z - 0.0036)]][f]
			var now := [b.add(row[0], Vector2(x, (row[0] as Vector3).y if f < 2 else 0.0), Vector2(1, 0)), b.add(row[1], Vector2(x, (row[1] as Vector3).y if f < 2 else 0.004), Vector2(1, 0))]
			if i > 0:
				var out: Vector3 = [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(0, -1, 0), Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(0, 1, 0)][f]
				b.tri(last[0], now[0], now[1], out)
				b.tri(last[0], now[1], last[1], out)
			last = now


static func _castle(side: float, grips: Array) -> ArrayMesh:
	var key := "%s %s" % [side, grips]
	if _cache.has(key):
		return _cache[key]
	var b = C.bag()
	_rock(b, side, grips)
	var towers: Array = LEFT if side > 0.0 else RIGHT
	for i in towers.size():
		_tower(b, towers[i], side, i + 1.0 + (0.0 if side > 0.0 else 50.0))
	var m: Array = towers[0]
	var o: Array = towers[1]
	_bridge(b, float(m[0]) + float(m[2]) * 0.88, float(o[0]) - float(o[2]) * 0.8, 0.07 if side > 0.0 else 0.06, -0.005, side)
	_cache[key] = b.commit_rigid()
	return _cache[key]


const SHADER := """
uniform vec3 stone; uniform vec3 pale; uniform vec3 mortar; uniform vec3 slate; uniform vec3 slate_dark; uniform vec3 rock; uniform vec3 rock_edge; uniform vec3 fire; uniform vec3 warm;
// a fire behind a window: some hold still, some sink and rise again over many seconds
float burning(vec3 who) {
	float a = who.r * TAU;
	return 1.0 - who.b * (0.42 - 0.42 * sin(TIME * 0.7 + a) * (0.75 + 0.25 * sin(TIME * 0.43 + a * 2.0)));
}
void fragment() {
	vec3 c;
	vec3 lit = vec3(0.0);
	float glow = 0.07;
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
	float n = n3(rp * 95.0) * 0.6 + n3(rp * 260.0) * 0.4;
	float grit = n3(rp * 700.0);
	if (pt < 0.5) {
		// courses of cut stone, longer and shorter ones at the corners
		float row = UV.y / 0.0066;
		float ry = floor(row);
		float edge = UV2.x - abs(UV.x);
		float x = UV.x / 0.0122 + 0.5 * mod(ry, 2.0) + 0.37 * rnd(ivec3(int(ry) + 60, 4, 1));
		float near = clamp(1.4 - fwidth(row) * 3.4, 0.0, 1.0);
		float quoin = UV2.x > 0.0045 ? step(edge, 0.0029 + 0.0016 * mod(ry, 2.0)) : 0.0;
		float qline = UV2.x > 0.0045 ? smoothstep(0.0003, 0.0007, abs(edge - 0.0029 - 0.0016 * mod(ry, 2.0))) : 1.0;
		float bx = quoin > 0.5 ? 0.5 : fract(x);
		float joint = min(smoothstep(0.02, 0.14, min(fract(row), 1.0 - fract(row))), smoothstep(0.012, 0.075, min(bx, 1.0 - bx)));
		joint = min(joint, qline);
		float tone = rnd(ivec3(int(floor(x)) + 40 + int(quoin) * 90, int(ry) + 60, int(vc.r * 200.0)));
		c = mix(stone * 0.74, stone * 1.12, mix(0.5, tone, near * 0.9));
		c = mix(c, pale, quoin * 0.22 + 0.5 * smoothstep(0.0014, 0.0003, edge + (n - 0.5) * 0.0012));
		c *= 0.78 + 0.4 * n;
		c *= 0.92 + 0.16 * grit;
		// soot and rain down the wall, pale dust on what faces up
		float run = n3(vec3(rp.x * 260.0, rp.y * 16.0, rp.z * 260.0));
		c *= 1.0 - 0.28 * smoothstep(0.52, 0.8, run);
		c = mix(c, mortar, (1.0 - joint) * 0.6 * near);
		NORMAL = relief(VERTEX, NORMAL, (joint * 0.0007 + tone * 0.0003) * near + n * 0.0006);
	} else if (pt < 1.5) {
		// rows of slates, each lapping the row below, some chipped
		float row = UV.y / 0.0062;
		float ry = floor(row);
		float x = UV.x / 0.0056 + 0.5 * mod(ry, 2.0) + vc.r * 7.0;
		float near = clamp(1.4 - fwidth(row) * 3.4, 0.0, 1.0);
		float tone = rnd(ivec3(int(floor(x)) + 80, int(ry), int(vc.r * 200.0)));
		float f = fract(row) - 0.12 * tone;
		float gap = smoothstep(0.03, 0.12, min(fract(x), 1.0 - fract(x)));
		float lap = smoothstep(0.0, 0.2, f);
		c = mix(slate_dark, slate, 0.35 + 0.85 * mix(0.5, tone, near));
		c = mix(c, vec3(0.34, 0.3, 0.37), 0.22 * smoothstep(0.75, 0.95, tone));
		c *= 0.75 + 0.45 * n;
		c *= mix(1.0, (0.45 + 0.55 * lap) * (0.7 + 0.3 * gap) * (1.22 - 0.35 * fract(row)), near);
		// the ridges are capped with lead
		float edge = UV2.x - abs(UV.x);
		float cap = smoothstep(0.0011, 0.0007, edge);
		c = mix(c, pale * (0.42 + 0.3 * n), cap * 0.6);
		NORMAL = relief(VERTEX, NORMAL, ((1.0 - fract(row)) * lap * 0.0006 + gap * 0.0002) * near * (1.0 - cap) + cap * 0.0006);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c += vec3(0.07, 0.085, 0.13) * smoothstep(0.3, 0.9, rr.y);
		ROUGHNESS = 0.45;
		SPECULAR = 0.45;
	} else if (pt < 2.5) {
		// glass: two lights and a little eye above them, small leaded panes, a fire somewhere behind
		vec2 g = UV;
		float near = clamp(1.6 - fwidth(g.x) * 4.0, 0.0, 1.0);
		float bar = smoothstep(0.13, 0.08, abs(g.x)) * smoothstep(0.7, 0.66, g.y);
		vec2 half_ = vec2(abs(g.x) - 0.5, max(g.y - 0.5, 0.0) * 3.4);
		float light_ = smoothstep(0.56, 0.48, length(half_));
		float eye = smoothstep(0.3, 0.23, length(vec2(g.x, (g.y - 0.79) * 3.4)));
		float open_ = max(light_ * step(g.y, 0.72), eye) * (1.0 - bar);
		vec2 lead = abs(fract(vec2(g.x * 2.2 + g.y * 5.0, g.x * 2.2 - g.y * 5.0)) - 0.5);
		open_ *= 0.72 + 0.28 * smoothstep(0.44, 0.38, max(lead.x, lead.y));
		open_ = mix(0.62, open_, near);
		float burn = burning(vc);
		float deep = 1.0 - smoothstep(0.0, 1.0, length(vec2(g.x * 0.6, g.y - 0.25)));
		vec3 w = mix(fire, warm, 0.25 + 0.75 * deep);
		c = mix(vec3(0.05, 0.05, 0.075), w * 0.5, vc.g * open_);
		if (vc.g < 0.1) {
			vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
			c = mix(vec3(0.03, 0.03, 0.04), vec3(0.14, 0.17, 0.26) + 0.2 * smoothstep(0.2, 0.9, rr.y), open_);
		}
		lit = w * vc.g * open_ * burn * (0.8 + 0.3 * deep);
		ROUGHNESS = 0.2;
	} else if (pt < 3.5) {
		// carved trim
		c = mix(stone, pale, 0.35 + 0.35 * n) * (0.8 + 0.25 * grit);
		NORMAL = relief(VERTEX, NORMAL, n * 0.0005);
		// (a window's frame: the fire shines on its inner slope)
		lit = mix(fire, warm, 0.45) * vc.g * burning(vc) * 0.42 * smoothstep(1.0, 0.1, UV.x);
	} else if (pt < 4.5) {
		vec3 g = gilt(mirror(INV_VIEW_MATRIX, VIEW, NORMAL));
		c = g;
		METALLIC = 0.35;
		ROUGHNESS = 0.28;
		glow = 0.14;
	} else {
		// black rock: broken faces, their edges rubbed pale
		float e = min(min(UV.x, UV.y), 1.0 - UV.x - UV.y);
		float crack = n3(rp * vec3(70.0, 120.0, 70.0));
		c = rock * (0.7 + 0.75 * n);
		c = mix(c, rock_edge, 0.4 * smoothstep(0.05, 0.0, e) * smoothstep(0.42, 0.7, n) + 0.22 * smoothstep(0.6, 0.85, crack));
		c *= 0.85 + 0.3 * grit;
		NORMAL = relief(VERTEX, NORMAL, n * 0.0032 + crack * 0.003);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c += vec3(0.07, 0.07, 0.1) * smoothstep(0.45, 0.95, rr.y);
		ROUGHNESS = 0.5;
		SPECULAR = 0.45;
	}
	ALBEDO = lin(c);
	EMISSION = lin(c) * glow + lin(lit) * 1.8;
}
"""
