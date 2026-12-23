# The shapes of the winter pieces (winter_pieces.gd: the tree, strings of lights) and props (winter_props.gd: presents, a sled).
# Materials: winter_shaders.gd, and fine_kit.gd's wood, iron, steel and rope.
extends RefCounted

const Mats = preload("res://scripts/winter_shaders.gd")
const FL = preload("res://scripts/finish_land.gd")
const Timber = preload("res://scripts/refined_timber.gd")


# Triangles with their own normals (no smoothing by guesswork): corners as arrays, meshed once.
class Bag:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var w := PackedVector2Array()

	# A corner is [place, normal, color, uv, uv2]. Faces the way its normals point.
	func tri(a: Array, b: Array, d: Array) -> void:
		if ((b[0] as Vector3) - a[0]).cross((d[0] as Vector3) - a[0]).dot((a[1] as Vector3) + b[1] + d[1]) > 0.0:
			var t := b
			b = d
			d = t
		for q: Array in [a, b, d]:
			v.append(q[0]); n.append(q[1]); c.append(q[2]); u.append(q[3]); w.append(q[4])

	func quad(a: Array, b: Array, d: Array, e: Array) -> void:
		if not (a[0] as Vector3).is_equal_approx(b[0]) and not (b[0] as Vector3).is_equal_approx(d[0]):
			tri(a, b, d)
		if not (d[0] as Vector3).is_equal_approx(e[0]) and not (a[0] as Vector3).is_equal_approx(e[0]):
			tri(a, d, e)

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = u
		arr[Mesh.ARRAY_TEX_UV2] = w
		var st := SurfaceTool.new()
		st.create_from_arrays(arr)
		st.index()
		return st.commit()


# Our own throw of the dice: the same on every screen, and it leaves the game's alone.
class Dice:
	var s := 1

	func _init(seed: int) -> void:
		s = (seed * 7919 + 104729) & 0x7fffffff

	func f() -> float:
		s = (s * 1103515245 + 12345) & 0x7fffffff
		return float((s >> 8) & 0xffff) / 65536.0

	func r(a: float, b: float) -> float:
		return lerpf(a, b, f())


# ---------------------------------------------------------------- strings of lights

const WIRE := Color(0.075, 0.1, 0.075)
const SOCKET := Color(0.06, 0.085, 0.06)
# (as winter_pieces.gd LOOKS of light_string)
const BULBS := [
	[Color(1.0, 0.1, 0.07), Color(1.0, 0.64, 0.08), Color(0.1, 0.86, 0.2), Color(0.12, 0.34, 1.0), Color(0.86, 0.16, 0.95)],
	[Color(1.0, 0.7, 0.32)],
	[Color(1.0, 0.09, 0.06), Color(0.08, 0.82, 0.16)],
	[Color(1.0, 0.36, 0.05), Color(0.95, 0.12, 0.03), Color(1.0, 0.52, 0.1)],
]
# a C9 bulb, foot to tip: [radius, how far down]; 3.5 cm wide, 6 cm long
const C9 := [[0.0088, 0.018], [0.0172, 0.034], [0.0152, 0.054], [0.0066, 0.073], [0.0, 0.0795]]
const C9_SMALL := [[0.0088, 0.018], [0.0172, 0.038], [0.0105, 0.066], [0.0, 0.0795]]   # (fewer corners, for the tree's)


# One bulb in its socket, hanging along `down` from the wire at `at`; k its size.
static func _bulb(b: Bag, at: Vector3, down: Vector3, k: float, col: Color, beat: float, coal: bool, turn: float, small := false) -> void:
	var x := down.cross(Vector3.FORWARD if absf(down.z) < 0.8 else Vector3.RIGHT).normalized().rotated(down, turn)
	var z := x.cross(down)
	var sock := Color(0.1, 0.085, 0.08) if coal else SOCKET
	var w := Vector2(beat, 0.0)
	var ring := func(r: float, y: float, n: int, dr: float, dy: float, part: float, uy: float, c: Color, w2: Vector2) -> Array:
		var out := []   # (dr, dy: the way the side faces, out and down)
		for j in n + 1:
			var a := TAU * (j % n) / n
			var o := x * cos(a) + z * sin(a)
			out.append([at + (o * r + down * y) * k, (o * dr + down * dy).normalized(), c, Vector2(part, uy), w2])
		return out
	var s0: Array = ring.call(0.0, -0.0075, 5, 0.0, -1.0, 1.0, 0.0, sock, w)
	var s1: Array = ring.call(0.0092, -0.0005, 5, 1.0, -0.6, 1.0, 0.2, sock, w)
	var s2: Array = ring.call(0.0108, 0.021, 5, 1.0, 0.25, 1.0, 1.0, sock, w)
	var s3: Array = ring.call(0.0072, 0.0225, 5, 0.0, 1.0, 1.0, 1.0, sock.darkened(0.4), w)
	for j in 5:
		b.tri(s0[j], s1[j], s1[j + 1])
		b.quad(s1[j], s2[j], s2[j + 1], s1[j + 1])
		if not small:
			b.quad(s2[j], s3[j], s3[j + 1], s2[j + 1])
	var w3 := Vector2(beat, 1.0 if coal else 0.0)
	var glass := C9_SMALL if small else C9
	var sides := 5 if small else 6
	var rings := []
	for i in glass.size():
		var p0: Array = glass[maxi(i - 1, 0)]
		var p1: Array = glass[mini(i + 1, glass.size() - 1)]
		var dy: float = p1[1] - p0[1]
		var dr: float = p0[0] - p1[0]
		if i == glass.size() - 1:
			dy = 0.0
			dr = 1.0
		rings.append(ring.call(glass[i][0], glass[i][1], sides, dy, dr, 2.0, float(i) / (glass.size() - 1), col, w3))
	for i in rings.size() - 1:
		for j in sides:
			b.quad(rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1])


# A wire along pts: a thin square tube, its ends closed.
static func _wire(b: Bag, pts: PackedVector3Array, r: float, col: Color) -> void:
	var rings := []
	var side := Vector3.ZERO
	for i in pts.size():
		var t: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT)
		side = (side - t * side.dot(t)).normalized()
		var up := t.cross(side)
		var ring := []
		for j in 5:
			var a := TAU * (j % 4) / 4.0 + PI * 0.25
			var o := side * cos(a) + up * sin(a)
			ring.append([pts[i] + o * r, o, col, Vector2.ZERO, Vector2.ZERO])
		rings.append(ring)
	for i in rings.size() - 1:
		for j in 4:
			b.quad(rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1])
	for e: int in [0, rings.size() - 1]:
		var t: Vector3 = (pts[0] - pts[1] if e == 0 else pts[-1] - pts[-2]).normalized()
		var q := []
		for j in 4:
			q.append([rings[e][j][0], t, col, Vector2.ZERO, Vector2.ZERO])
		b.quad(q[0], q[1], q[2], q[3])


# Wire, sockets and bulbs along `points`, the wire hanging `sag` lower in the middle of each stretch. `cols` in turn.
# ends: a clip at both ends. down: Callable(place) -> which way a bulb hangs (else straight down). small: bulbs of fewer corners.
static func lights(b: Bag, points: PackedVector3Array, cols: Array, spacing: float, sag: float, seed: int, k := 1.0, coal := false, ends := true, down := Callable(), small := false) -> void:
	if points.size() < 2:
		return
	var d := Dice.new(seed)
	var wire := Color(0.09, 0.075, 0.07) if coal else WIRE
	var path := PackedVector3Array()
	for i in points.size() - 1:
		var p := points[i]
		var q := points[i + 1]
		var n := maxi(1, int(ceil(p.distance_to(q) / (0.16 if sag > 0.0 else 1000.0))))
		for j in n:
			var t := float(j) / n
			path.append(p.lerp(q, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
	path.append(points[-1])
	_wire(b, path, 0.0036 * maxf(k, 0.8), wire)
	if ends:
		for e: int in [0, path.size() - 1]:   # (a small dark clip where it is hung)
			var clip := PackedVector3Array([path[e] + Vector3(0, 0.0, -0.013), path[e] + Vector3(0, 0.0, 0.013)])
			_wire(b, clip, 0.0085, wire.darkened(0.3))
	var total := 0.0
	for i in path.size() - 1:
		total += path[i].distance_to(path[i + 1])
	var count := maxi(1, int(round(total / spacing)))
	var step := total / count
	var at := step * 0.5
	var seg := 0
	var done := 0.0
	for i in count:
		while seg < path.size() - 2 and done + path[seg].distance_to(path[seg + 1]) < at:
			done += path[seg].distance_to(path[seg + 1])
			seg += 1
		var p := path[seg].lerp(path[seg + 1], clampf((at - done) / maxf(path[seg].distance_to(path[seg + 1]), 0.0001), 0.0, 1.0))
		var way := (down.call(p) as Vector3) if down.is_valid() else Vector3.DOWN
		way = (way + Vector3(d.r(-0.16, 0.16), 0.0, d.r(-0.16, 0.16))).normalized()   # (no two hang quite alike)
		_bulb(b, p, way, k, cols[i % cols.size()], d.f(), coal, d.f() * TAU, small)
		at += step


# ---------------------------------------------------------------- shapes with their own normals

const NO_TAPE := Vector2(9, 9)


# A smooth skin over a grid of corners [place, color, uv, uv2] (rows of the same length); `flip` turns it over; wrap: its last
# column is its first again (a tube). Normals come from the neighbors, so a crease needs two skins.
static func skin(b: Bag, g: Array, flip := false, wrap := false) -> void:
	var m := g.size()
	var n: int = g[0].size()
	var nor := []
	for i in m:
		var row := []
		for j in n:
			var i0 := maxi(i - 1, 0)
			var i1 := mini(i + 1, m - 1)
			var j0 := j - 1 if j > 0 else (n - 2 if wrap else 0)
			var j1 := j + 1 if j < n - 1 else (1 if wrap else n - 1)
			var du: Vector3 = (g[i1][j][0] as Vector3) - g[i0][j][0]
			var dv: Vector3 = (g[i][j1][0] as Vector3) - g[i][j0][0]
			if dv.length_squared() < 1e-12:   # (a row drawn together to a point: its neighbor's way round)
				var k := i1 if i == 0 else i0
				dv = (g[k][j1][0] as Vector3) - g[k][j0][0]
				if wrap and i in [0, m - 1]:   # the pole of a round thing: straight out along it
					var o: Vector3 = g[k][0][0]
					var c := Vector3.ZERO
					for q in n - 1:
						c += g[k][q][0]
					var out: Vector3 = (g[i][0][0] as Vector3) - c / (n - 1)
					if out.length_squared() > 1e-12:
						row.append(out.normalized())
						continue
			var nn := dv.cross(du).normalized()
			row.append(-nn if flip else nn)
		nor.append(row)
	for i in m - 1:
		for j in n - 1:
			var q := []
			for e: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var c: Array = g[e.x][e.y]
				q.append([c[0], nor[e.x][e.y], c[1], c[2], c[3]])
			b.quad(q[0], q[1], q[2], q[3])


# Turned round the y axis of xf: prof [[radius, height], ...] going up the outside. One smooth skin: call again for a sharp edge.
static func turn(b: Bag, xf: Transform3D, prof: Array, n: int, col: Color, uv2 := NO_TAPE, uvs := Vector2(1, 1)) -> void:
	var g := []
	var v := 0.0
	for i in prof.size():
		if i > 0:
			v += Vector2(prof[i][0], prof[i][1]).distance_to(Vector2(prof[i - 1][0], prof[i - 1][1]))
		var row := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			row.append([xf * Vector3(cos(a) * prof[i][0], prof[i][1], -sin(a) * prof[i][0]), col, Vector2(float(j) / n * uvs.x, v * uvs.y), uv2])
		g.append(row)
	skin(b, g, false, true)


# An egg of half sizes r. UV x round, y foot to top.
static func egg(b: Bag, xf: Transform3D, r: Vector3, lat: int, lon: int, col: Color, uv2 := NO_TAPE) -> void:
	var g := []
	for i in lat + 1:
		var th := PI * i / lat
		var row := []
		for j in lon + 1:
			var a := TAU * (j % lon) / lon
			row.append([xf * (Vector3(cos(a) * sin(th), -cos(th), -sin(a) * sin(th)) * r), col, Vector2(float(j) / lon, float(i) / lat), uv2])
		g.append(row)
	skin(b, g, false, true)


# A round tube along pts; radii one number or one each (0 at an end: a point). An open end is closed flat. UV x round, y metres.
static func tube(b: Bag, pts: Array, radii, col: Color, n := 6, uv2 := NO_TAPE, loop := false) -> void:
	var m := pts.size()
	var g := []
	var side := Vector3.ZERO
	var run := 0.0
	for i in m:
		var t: Vector3 = ((pts[(i + 1) % m] if loop else pts[mini(i + 1, m - 1)]) as Vector3) - (pts[(i - 1 + m) % m] if loop else pts[maxi(i - 1, 0)])
		t = t.normalized()
		if side == Vector3.ZERO:
			side = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT)
		side = (side - t * side.dot(t)).normalized()
		var up := t.cross(side)
		var r: float = radii[i] if radii is Array else radii
		if i > 0:
			run += (pts[i] as Vector3).distance_to(pts[i - 1])
		var row := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			row.append([(pts[i] as Vector3) + (side * cos(a) + up * sin(a)) * r, col, Vector2(float(j) / n, run), uv2])
		g.append(row)
	if loop:   # (the frame comes round turned a little: joined to the corner nearest)
		var row := []
		var best := 0
		for j in n:
			if (g[0][j][0] as Vector3).distance_to(g[m - 1][0][0]) < (g[0][best][0] as Vector3).distance_to(g[m - 1][0][0]):
				best = j
		run += (pts[0] as Vector3).distance_to(pts[m - 1])
		for j in n + 1:
			row.append([g[0][(j + best) % n][0], col, Vector2(float(j) / n, run), uv2])
		g.append(row)
	skin(b, g, false, true)
	if loop:
		return
	for e: int in [0, m - 1]:
		if (radii[e] if radii is Array else radii) < 0.0005:
			continue
		var t: Vector3 = ((pts[0] as Vector3) - pts[1] if e == 0 else (pts[m - 1] as Vector3) - pts[m - 2]).normalized()
		for j in range(1, n - 1):
			b.tri([g[e][0][0], t, col, Vector2.ZERO, uv2], [g[e][j][0], t, col, Vector2.ZERO, uv2], [g[e][j + 1][0], t, col, Vector2.ZERO, uv2])


# A box with rolled edges, flat faces: full size s, its middle at xf. uv in metres.
static func rbox(b: Bag, xf: Transform3D, s: Vector3, r: float, col: Color, uv2 := NO_TAPE, steps := 1, skip := -1) -> void:
	var h := s * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.95)
	for f in 6:
		if f == skip:   # (0 +x, 1 -x, 2 +y, 3 -y, 4 +z, 5 -z)
			continue
		var ax := f / 2
		var ui := (ax + 1) % 3
		var wi := (ax + 2) % 3
		var cuts := func(half: float) -> Array:
			var q := []
			for i in range(steps, 0, -1):
				q.append(-(half - r) - r * tan(PI * 0.25 * i / steps))
			q.append_array([-(half - r), half - r])
			for i in range(1, steps + 1):
				q.append(half - r + r * tan(PI * 0.25 * i / steps))
			return q
		var cu: Array = cuts.call(h[ui])
		var cw: Array = cuts.call(h[wi])
		var pt := func(a: float, c: float) -> Array:
			var p := Vector3.ZERO
			p[ax] = h[ax] * (1.0 if f % 2 == 0 else -1.0)
			p[ui] = a
			p[wi] = c
			var core := p.clamp(-h + Vector3.ONE * r, h - Vector3.ONE * r)
			var d := (p - core).normalized()
			return [xf * (core + d * r), (xf.basis * d).normalized(), col, Vector2(a, c), uv2]
		for i in cu.size() - 1:
			for j in cw.size() - 1:
				b.quad(pt.call(cu[i], cw[j]), pt.call(cu[i + 1], cw[j]), pt.call(cu[i + 1], cw[j + 1]), pt.call(cu[i], cw[j + 1]))


# A bar of rectangular section (tall: across the bend, in the plane whose normal is `side`; wide: along side) swept along pts.
static func bar(b: Bag, pts: Array, side: Vector3, tall: Array, wide: Array, off: float, col: Color, uv2 := Vector2.ZERO) -> void:
	var m := pts.size()
	var ring := []
	for i in m:
		var t: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		var up: Vector3 = side.cross(t).normalized()
		var c: Vector3 = (pts[i] as Vector3) + up * off
		var hh: float = float(tall[i]) * 0.5
		var hw: float = float(wide[i]) * 0.5
		var e := minf(minf(hh, hw) * 0.35, 0.004)
		var q := []   # eight corners round: the edges are broken off
		for k: Array in [[1, 1, 0], [1, 1, 1], [-1, 1, 1], [-1, 1, 0], [-1, -1, 0], [-1, -1, 1], [1, -1, 1], [1, -1, 0]]:
			var x: float = k[0] * (hw - (0.0 if k[2] == 0 else e))
			var y: float = k[1] * (hh - (e if k[2] == 0 else 0.0))
			q.append(c + side * x + up * y)
		ring.append([q, up, t])
	var run := 0.0
	for i in m - 1:
		var step := (pts[i] as Vector3).distance_to(pts[i + 1])
		for k in 8:
			var kk := (k + 1) % 8
			var nn := func(r: Array) -> Vector3: return [r[1] + side, r[1], r[1] - side, -side, -r[1] - side, -r[1], side - r[1], side][k].normalized()
			var n0: Vector3 = nn.call(ring[i])
			var n1: Vector3 = nn.call(ring[i + 1])
			b.quad([ring[i][0][k], n0, col, Vector2(run, k * 0.01), uv2], [ring[i][0][kk], n0, col, Vector2(run, k * 0.01 + 0.01), uv2],
					[ring[i + 1][0][kk], n1, col, Vector2(run + step, k * 0.01 + 0.01), uv2], [ring[i + 1][0][k], n1, col, Vector2(run + step, k * 0.01), uv2])
		run += step
	for e: int in [0, m - 1]:
		var n: Vector3 = -ring[e][2] if e == 0 else ring[e][2]
		for k in range(1, 7):
			b.tri([ring[e][0][0], n, col, Vector2.ZERO, uv2], [ring[e][0][k], n, col, Vector2.ZERO, uv2], [ring[e][0][k + 1], n, col, Vector2.ZERO, uv2])


# Points along a smooth curve through pts, n steps a stretch.
static func smooth(pts: Array, n := 4) -> Array:
	var out := []
	var m := pts.size()
	for i in m - 1:
		var p0: Vector3 = pts[i - 1] if i > 0 else (pts[0] as Vector3) * 2.0 - pts[1]
		var p3: Vector3 = pts[i + 2] if i < m - 2 else (pts[m - 1] as Vector3) * 2.0 - pts[m - 2]
		for j in n:
			out.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], p0, p3, float(j) / n))
	out.append(pts[m - 1])
	return out


# ---------------------------------------------------------------- ribbon

# A length of ribbon in the air: both its faces, its edges and its ends. pts its middle, sides which way its width runs, hws half its
# width, cups how much it is folded along its middle, th how thick; notch0 / notch1: a V cut that deep into an end.
static func band(b: Bag, pts: Array, sides: Array, hws: Array, cups: Array, th: float, col: Color, seed := 0.0, notch0 := 0.0, notch1 := 0.0, plain := false) -> void:
	var m := pts.size()
	var S := [-1.0, 0.0, 1.0] if plain else [-1.0, -0.5, 0.0, 0.5, 1.0]
	var e := S.size() - 1
	var g := []
	var run := 0.0
	for i in m:
		var t: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		var sd: Vector3 = sides[i]
		sd = (sd - t * sd.dot(t)).normalized()
		var up := t.cross(sd)
		if i > 0:
			run += (pts[i] as Vector3).distance_to(pts[i - 1])
		var hw: float = hws[i]
		var row := []
		for s: float in S:
			var cut := 0.0
			if i == 0:
				cut = notch0 * (1.0 - absf(s))
			elif i >= m - 2:   # (cut deeper than its last stretch is long: the row before gives way too)
				cut = -notch1 * (1.0 - absf(s)) * (1.0 if i == m - 1 else 0.5)
			row.append([(pts[i] as Vector3) + sd * s * hw + up * float(cups[i]) * hw * (s * s - 0.4) + t * cut, col, Vector2(s, run + cut), Vector2(hw, seed)])
		g.append(row)
	# its two faces, half its thickness either way
	var nor := []
	for i in m:
		var row := []
		for j in e + 1:
			var du: Vector3 = (g[mini(i + 1, m - 1)][j][0] as Vector3) - g[maxi(i - 1, 0)][j][0]
			var dv: Vector3 = (g[i][mini(j + 1, e)][0] as Vector3) - g[i][maxi(j - 1, 0)][0]
			row.append(du.cross(dv).normalized())
		nor.append(row)
	var at := func(i: int, j: int, sg: float, n: Vector3) -> Array:
		var c: Array = g[i][j]
		return [(c[0] as Vector3) + (nor[i][j] as Vector3) * th * 0.5 * sg, n, c[1], c[2], c[3]]
	for i in m - 1:
		for j in e:
			for sg: float in [1.0, -1.0]:
				b.quad(at.call(i, j, sg, nor[i][j] * sg), at.call(i + 1, j, sg, nor[i + 1][j] * sg), at.call(i + 1, j + 1, sg, nor[i + 1][j + 1] * sg), at.call(i, j + 1, sg, nor[i][j + 1] * sg))
		for j: int in [0, e]:
			var o: Vector3 = ((g[i][j][0] as Vector3) - g[i][e / 2][0]).normalized()
			b.quad(at.call(i, j, 1.0, o), at.call(i + 1, j, 1.0, o), at.call(i + 1, j, -1.0, o), at.call(i, j, -1.0, o))
	for i: int in [0, m - 1]:
		var t: Vector3 = ((pts[0] as Vector3) - pts[1] if i == 0 else (pts[m - 1] as Vector3) - pts[m - 2]).normalized()
		for j in e:
			b.quad(at.call(i, j, 1.0, t), at.call(i, j + 1, 1.0, t), at.call(i, j + 1, -1.0, t), at.call(i, j, -1.0, t))


# One loop of a bow (rest: the height of what it lies on): out from `at` toward azimuth az, lifted by el, l long and h deep, the ribbon w wide, pinched where it starts.
static func loop(b: Bag, at: Vector3, az: float, el: float, l: float, h: float, w: float, col: Color, roll := 0.0, segs := 13, droop := 0.0, th := 0.0028, rest := -9.0) -> void:
	var o := Vector3(cos(az), 0, sin(az))
	var e := o * cos(el) + Vector3.UP * sin(el)
	var u := Vector3.UP * cos(el) - o * sin(el)
	var sd := o.cross(Vector3.UP).rotated(e, roll)
	u = u.rotated(e, roll)
	var pts := []
	var sides := []
	var hws := []
	var cups := []
	for i in segs + 1:
		var t := float(i) / segs
		var x := pow(sin(PI * t), 0.85)
		var q := at + e * l * x - u * h * 0.5 * sin(TAU * t) + Vector3.DOWN * droop * x * x
		q.y = maxf(q.y, rest + 0.0115)
		pts.append(q)
		sides.append(sd)
		var full := smoothstep(0.0, 0.62, sin(PI * t))
		hws.append(w * 0.5 * lerpf(0.36, 1.0, full))
		cups.append(lerpf(0.95, 0.05, full) * (1.0 if t < 0.5 else -1.0))
	band(b, pts, sides, hws, cups, th, col, az)


# A cut tail lying along pts (already on whatever it lies on), pinched at the knot, its end cut in a V.
static func tail(b: Bag, pts: Array, up: Callable, w: float, col: Color, th := 0.0028) -> void:
	var sides := []
	var hws := []
	var cups := []
	for i in pts.size():
		var t: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		sides.append((up.call(i) as Vector3).cross(t).normalized())
		var f := smoothstep(0.0, 0.35, float(i) / (pts.size() - 1))
		hws.append(w * 0.5 * lerpf(0.4, 1.0, f))
		cups.append(lerpf(0.5, 0.03, f))
	band(b, pts, sides, hws, cups, th, col, 0.5, 0.0, w * 0.42)


# Ribbon drawn tight over something: path [[place on the surface, normal, lift off it, how deep its edges go (7.5 mm)], ...], `side` its width's way. Its underside is
# never seen; its edges go down into what it lies on.
static func strap(b: Bag, path: Array, side: Vector3, w: float, t: float, col: Color) -> void:
	var hw := w * 0.5
	var sec := [[-1.0, -1.0, 0.0], [-1.0, 0.72, 0.0], [-0.93, 1.0, 1.0], [0.0, 1.12, 1.0], [0.93, 1.0, 1.0], [1.0, 0.72, 0.0], [1.0, -1.0, 0.0]]
	var run := 0.0
	var prev := []
	for i in path.size():
		var p: Vector3 = path[i][0]
		var n: Vector3 = path[i][1]
		if i > 0:
			run += p.distance_to(path[i - 1][0])
		var row := []
		for k in sec.size():
			var s: float = sec[k][0]
			var y: float = -(float(path[i][3]) if path[i].size() > 3 else 0.0075) if sec[k][1] < 0.0 else float(path[i][2]) + t * float(sec[k][1])
			var place := p + side * s * hw + n * y
			var nn := n if sec[k][2] > 0.5 else (side * signf(s))
			row.append([place, (n + side * s * 0.25).normalized() if sec[k][2] > 0.5 else nn, col, Vector2(s, run), Vector2(hw, 0.3)])
		if i > 0:
			for k in sec.size() - 1:
				b.quad(prev[k], row[k], row[k + 1], prev[k + 1])
		prev = row


# The way a strap goes over a box: up one side, over the top and down the other, tucked in under its foot. e: the level way it runs,
# l half the box that way, y0..y1 its foot and top, r its edges' roll; over: how much it lifts to pass another strap there (half as wide as hw).
static func over_box(e: Vector3, l: float, y0: float, y1: float, r: float, over := 0.0, hw := 0.03) -> Array:
	var out := []
	for sg: float in [-1.0, 1.0]:
		var part := []
		for a: float in [-1.2, -0.6, 0.0]:   # out from under
			var n := e * sg * cos(a) + Vector3.UP * sin(a)
			part.append([e * sg * (l - r) + Vector3.UP * (y0 + r) + n * r, n, -0.0035 * absf(a) / 0.6])
		for k in 4:
			var a := PI * 0.5 * k / 3.0
			var n := e * sg * cos(a) + Vector3.UP * sin(a)
			part.append([e * sg * (l - r) + Vector3.UP * (y1 - r) + n * r, n, 0.0])
		if over > 0.0:
			part.append([e * sg * (hw + 0.03) + Vector3.UP * y1, Vector3.UP, 0.0])
			part.append([e * sg * (hw + 0.004) + Vector3.UP * y1, Vector3.UP, over])
		if sg > 0.0:
			part.reverse()
		out.append_array(part)
	return out


# ---------------------------------------------------------------- presents

# A box in wrapping paper, a / h / d half its sizes: the paper goes round the x axis, its overlap taped down the back (-z), and is
# folded shut at both x ends: sides tucked in, a flap down from the top, one up from the foot, taped. xf places it; swap turns the print.
static func wrapped(b: Bag, xf: Transform3D, a: float, h: float, d: float, kind: String, seam: float, swap := false) -> void:
	const R := 0.0065
	const LAP := 0.0045
	var corner := func(p: Vector3, n: Vector3, uv: Vector2, shade: float, tape := NO_TAPE) -> Array:
		return [xf * p, (xf.basis * n).normalized(), Mats.ink(kind, Color(shade, shade, shade)), Vector2(-uv.y, uv.x) if swap else uv, tape]
	# round it: [y, z, ny, nz, shade, recess], from the lap's under side, down the back, along the foot, up the front, over the top and down to the lap
	var ring := [[seam, -d + LAP, 0.0, -1.0, 0.55, LAP], [seam - 0.022, -d + LAP, 0.0, -1.0, 1.0, LAP], [seam - 0.06, -d, 0.0, -1.0, 1.0, 0.0]]
	for c: Array in [[-1, -1, PI, PI * 1.5], [-1, 1, PI * 1.5, TAU], [1, 1, 0.0, PI * 0.5], [1, -1, PI * 0.5, PI]]:   # (angle: 0 is +z, a quarter turn +y)
		for k in 4:
			var t := lerpf(c[2], c[3], k / 3.0)
			ring.append([float(c[0]) * (h - R) + sin(t) * R, float(c[1]) * (d - R) + cos(t) * R, sin(t), cos(t), 1.0, 0.0])
	ring.append([seam, -d, 0.0, -1.0, 1.0, 0.0])
	var run := [0.0]
	for i in range(1, ring.size()):
		run.append(float(run[i - 1]) + Vector2(ring[i][0], ring[i][1]).distance_to(Vector2(ring[i - 1][0], ring[i - 1][1])))
	var last := ring.size() - 1
	var cols := [-a + R, 0.0, a - R]
	for i in last:
		var p: Array = ring[i]
		var q: Array = ring[i + 1]
		for j in 2:
			var xc: float = (float(cols[j]) + float(cols[j + 1])) * 0.5 + (0.05 if j == 0 else -0.03) * a
			var lap: bool = i in [0, 1, last - 1]
			var cc := func(r: Array, x: float, v: float) -> Array:
				return corner.call(Vector3(x, r[0], r[1]), Vector3(0, r[2], r[3]), Vector2(x, v), r[4], Vector2((x - xc) / 0.036, (float(r[0]) - seam) / 0.021) if lap else NO_TAPE)
			b.quad(cc.call(p, cols[j], run[i]), cc.call(p, cols[j + 1], run[i]), cc.call(q, cols[j + 1], run[i + 1]), cc.call(q, cols[j], run[i + 1]))
	for j in 2:   # the lap's edge
		var n := Vector3.DOWN
		var x0: float = cols[j]
		var x1: float = cols[j + 1]
		b.quad(corner.call(Vector3(x0, seam, -d), n, Vector2(x0, 0), 0.8), corner.call(Vector3(x1, seam, -d), n, Vector2(x1, 0), 0.8),
				corner.call(Vector3(x1, seam, -d + LAP), n, Vector2(x1, 0.004), 0.5), corner.call(Vector3(x0, seam, -d + LAP), n, Vector2(x0, 0.004), 0.5))
	# the ends
	var dd := d - R
	var hh := h - R
	var v_front: float = run[10] - (-hh) # (v where the front's flat starts, less its height)
	var v_back: float = run[3] + (-hh)
	var v_foot: float = run[6] + dd
	var v_top: float = run[14] + dd
	for sx: float in [-1.0, 1.0]:
		var ex := sx * (a - R)
		for i in last:   # rolled over the edge
			var rr := func(r: Array, v: float, k: int) -> Array:
				var t := PI * 0.5 * k / 3.0
				var n := Vector3(sx * sin(t), float(r[2]) * cos(t), float(r[3]) * cos(t))
				var core := Vector3(ex, float(r[0]) - float(r[2]) * R, float(r[1]) - float(r[3]) * R - float(r[5]) * sin(t))
				return corner.call(core + n * R, n, Vector2(ex + sx * R * t, v), r[4])
			for k in 3:
				b.quad(rr.call(ring[i], run[i], k), rr.call(ring[i], run[i], k + 1), rr.call(ring[i + 1], run[i + 1], k + 1), rr.call(ring[i + 1], run[i + 1], k))
		# folded shut: flaps lie on planes hinged at their own edges, each over the next, so no two share one
		var wide := dd > hh * 1.03   # (a broad end: the flaps overlap; a square or tall one: all four meet in the middle)
		var yb := minf(hh * 0.14, dd - hh * 1.02) if wide else 0.0   # where the lower flap ends
		var deep := 0.011
		var tuck := minf(hh, dd)
		var wb := dd - (yb + hh) if wide else 0.0
		var tape_at := [0.0] if wb < 0.12 else [-wb * 0.55, wb * 0.55]
		var tape := func(z: float, y: float, sz: float) -> Vector2:
			return Vector2((z - float(tape_at[0] if tape_at.size() == 1 or sz < 0.0 else tape_at[1])) / 0.046, (y - yb) / 0.021)
		var low := func(z: float, y: float, s: float, sz: float) -> Array:
			return corner.call(Vector3(sx * a, y, z), Vector3(sx, 0, 0), Vector2(sx * (a + y + hh), v_foot + z), s, tape.call(z, y, sz))
		var hi_in := func(y: float) -> float: return 0.0052 * (hh - y) / (hh - minf(yb, 0.0))
		var high := func(z: float, y: float, s: float, sz: float) -> Array:
			return corner.call(Vector3(sx * (a - float(hi_in.call(y))), y, z), Vector3(sx, -0.02, 0), Vector2(sx * (a + hh - y), v_top - z), s, tape.call(z, y, sz))
		var tk := func(z: float, y: float, s: float) -> Array:
			var dz := dd - absf(z)
			return corner.call(Vector3(sx * (a - deep * dz / tuck), y, z), Vector3(sx, 0, 0.05 * signf(z)), Vector2(sx * (a + dz), v_front + y if z > 0.0 else v_back - y), s)
		# the lower flap: its middle strip by the tape, then the rest
		var ym := maxf(yb - 0.05, -hh + 0.01)
		var half := func(y: float) -> float: return dd - (y + hh) if wide else -dd * y / hh
		for sz: float in [-1.0, 1.0]:
			var zm := sz * float(half.call(ym))
			b.quad(low.call(0.0, -hh, 1.0, sz), low.call(sz * dd, -hh, 1.0, sz), low.call(zm, ym, 1.0, sz), low.call(0.0, ym, 1.0, sz))
			b.quad(low.call(0.0, ym, 1.0, sz), low.call(zm, ym, 1.0, sz), low.call(sz * wb, yb, 1.06, sz), low.call(0.0, yb, 1.06, sz))
		# the upper flap, darker along the lower one's edge
		var zc := dd - hh if wide else 0.0
		const SH := 0.03
		if wide:
			for sz: float in [-1.0, 1.0]:
				var hq := func(z: float, y: float, s: float) -> Array: return high.call(z, y, s, sz)
				b.quad(hq.call(sz * zc, 0.0, 0.6), hq.call(sz * wb, yb, 0.6), hq.call(sz * wb, yb + SH, 1.0), hq.call(sz * (zc + SH), SH, 1.0))
				b.quad(hq.call(sz * wb, yb, 0.6), hq.call(0.0, yb, 0.6), hq.call(0.0, yb + SH, 1.0), hq.call(sz * wb, yb + SH, 1.0))
				b.tri(hq.call(sz * dd, hh, 1.0), hq.call(sz * (zc + SH), SH, 1.0), hq.call(sz * wb, yb + SH, 1.0))
				b.quad(hq.call(sz * dd, hh, 1.0), hq.call(sz * wb, yb + SH, 1.0), hq.call(0.0, yb + SH, 1.0), hq.call(0.0, hh, 1.0))
				# the lower flap's edge over it
				for e: Array in [[Vector2(sz * zc, 0.0), Vector2(sz * wb, yb), Vector3(0, 0.7, sz * 0.7)], [Vector2(sz * wb, yb), Vector2(0.0, yb), Vector3.UP]]:
					var q := []
					for z: Vector2 in [e[0], e[1]]:
						q.append([z, float(hi_in.call(z.y))])
					b.quad(corner.call(Vector3(sx * a, q[0][0].y, q[0][0].x), e[2], Vector2.ZERO, 0.9), corner.call(Vector3(sx * a, q[1][0].y, q[1][0].x), e[2], Vector2(0.03, 0), 0.9),
							corner.call(Vector3(sx * (a - q[1][1]), q[1][0].y, q[1][0].x), e[2], Vector2(0.03, 0.005), 0.55), corner.call(Vector3(sx * (a - q[0][1]), q[0][0].y, q[0][0].x), e[2], Vector2(0, 0.005), 0.55))
		else:
			for sz: float in [-1.0, 1.0]:
				b.tri(high.call(sz * dd, hh, 1.0, sz), high.call(0.0, 0.0, 1.0, sz), high.call(0.0, hh, 1.0, sz))
		# the tucked sides, dark in the creases, and the flaps' edges standing over them
		for sz: float in [-1.0, 1.0]:
			var tip := Vector2(sz * zc, 0.0)
			var top := Vector2(sz * dd, hh)
			var bot := Vector2(sz * dd, -hh)
			var t2 := Vector2(sz * (zc + SH * 1.6), 0.0)
			var p2 := Vector2(sz * dd, hh - SH * 1.6)
			var b2 := Vector2(sz * dd, -hh + SH * 1.6)
			var k := func(v: Vector2, s: float) -> Array: return tk.call(v.x, v.y, s)
			b.quad(k.call(tip, 0.5), k.call(top, 0.7), k.call(p2, 1.0), k.call(t2, 1.0))
			b.quad(k.call(tip, 0.5), k.call(bot, 0.7), k.call(b2, 1.0), k.call(t2, 1.0))
			b.tri(k.call(t2, 1.0), k.call(p2, 1.0), k.call(b2, 1.0))
			var in_tip := deep * (dd - zc) / tuck
			var n_up := Vector3(0, -0.7, sz * 0.7)
			var n_lo := Vector3(0, 0.7, sz * 0.7)
			b.tri(corner.call(Vector3(sx * a, hh, sz * dd), n_up, Vector2.ZERO, 0.9), corner.call(Vector3(sx * (a - float(hi_in.call(0.0))), 0.0, sz * zc), n_up, Vector2(0.1, 0), 0.8), corner.call(Vector3(sx * (a - in_tip), 0.0, sz * zc), n_up, Vector2(0.1, 0.005), 0.5))
			b.tri(corner.call(Vector3(sx * a, -hh, sz * dd), n_lo, Vector2.ZERO, 0.9), corner.call(Vector3(sx * a, 0.0, sz * zc), n_lo, Vector2(0.1, 0), 0.8), corner.call(Vector3(sx * (a - in_tip), 0.0, sz * zc), n_lo, Vector2(0.1, 0.005), 0.5))


# A knot: a short, plump fold of ribbon round the pinch of loops that run out along az.
static func knot(b: Bag, at: Vector3, az: float, r: Vector3, col: Color) -> void:
	var g := []
	const N := 12
	for i in 7:   # across the knot, its edges drawn in
		var s := i / 3.0 - 1.0
		var k := sqrt(maxf(1.0 - pow(absf(s), 3.5), 0.0))
		var row := []
		for j in N + 1:
			var a := TAU * (j % N) / N
			var pinch := 1.0 - 0.12 * cos(s * 7.0) * maxf(sin(a), 0.0)
			row.append([at + (Vector3(cos(a) * r.x * k * pinch, sin(a) * r.y * k * pinch, s * r.z)).rotated(Vector3.UP, PI * 0.5 - az), col, Vector2(s, TAU * r.x * j / N), Vector2(r.z, 0.7)])
		g.append(row)
	skin(b, g, false, true)


# Down from the knot and out over a flat top at height y: a tail's middle line, rippling. n ripples of height amp.
static func on_top(at: Vector3, y: float, az: float, l: float, n: float, amp: float, bend := 0.0) -> Array:
	var out := []
	var p := Vector3(at.x, 0, at.z)
	var steps := 12
	for i in steps + 1:
		var f := float(i) / steps
		var a := az + bend * f
		if i > 0:
			p += Vector3(cos(a), 0, sin(a)) * l / steps
		var h := y + 0.008 + amp * (0.5 - 0.5 * cos(TAU * n * maxf(f - 0.16, 0.0) / 0.84))
		out.append(Vector3(p.x, lerpf(at.y, h, smoothstep(0.0, 0.2, f)), p.z))
	return out


# A gift tag on a cord from the knot: a card, corners cut at the cord's end, lying on the top at height y. az which way it lies.
static func tag(b: Bag, from: Vector3, at: Vector3, yaw: float, tilt: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt), at)
	var hx := 0.052
	var hz := 0.029
	var col := Mats.ink("card", Color(0.95, 0.9, 0.79))
	var uv2 := Vector2(hx, hz)
	var out := [Vector2(-hx + 0.014, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx + 0.014, hz), Vector2(-hx, hz - 0.014), Vector2(-hx, -hz + 0.014)]
	for sg: float in [1.0, -1.0]:
		var n := (xf.basis * Vector3(0, sg, 0)).normalized()
		for k in range(1, out.size() - 1):
			var q := []
			for v: Vector2 in [out[0], out[k], out[k + 1]]:
				q.append([xf * Vector3(v.x, 0.0014 * sg, v.y), n, col, Vector2(v.x / hx, v.y / hz), uv2])
			b.tri(q[0], q[1], q[2])
	for k in out.size():
		var v0: Vector2 = out[k]
		var v1: Vector2 = out[(k + 1) % out.size()]
		var n2 := Vector2(v1.y - v0.y, v0.x - v1.x).normalized()
		var n := (xf.basis * Vector3(n2.x, 0, n2.y)).normalized()
		if n2.dot(v0 + v1) < 0.0:
			n = -n
		b.quad([xf * Vector3(v0.x, 0.0014, v0.y), n, col, Vector2(0.5, 0.5), uv2], [xf * Vector3(v1.x, 0.0014, v1.y), n, col, Vector2(0.5, 0.5), uv2],
				[xf * Vector3(v1.x, -0.0014, v1.y), n, col, Vector2(0.5, 0.5), uv2], [xf * Vector3(v0.x, -0.0014, v0.y), n, col, Vector2(0.5, 0.5), uv2])
	var brass := Mats.ink("metal", Color(0.86, 0.68, 0.32))
	var hole := xf * Vector3(-hx + 0.011, 0.0, 0.0)
	turn(b, Transform3D(xf.basis, hole), [[0.0055, 0.001], [0.005, 0.0024], [0.0028, 0.0026], [0.0024, 0.0012]], 10, brass)
	var cord := Mats.ink("cord", Color(0.78, 0.62, 0.36))
	var up := xf.basis.y.normalized()
	tube(b, smooth([from, from.lerp(hole, 0.35) + Vector3.UP * 0.012, from.lerp(hole, 0.8) + Vector3.UP * 0.006, hole + up * 0.0045, hole + up * 0.001], 3), 0.0015, cord, 5)


# id (winter_props.gd) -> all of it in one Bag, for the "trim" material.
static func present(id: String) -> Bag:
	var b := Bag.new()
	var up := func(_i: int) -> Vector3: return Vector3.UP
	const T := 0.0045
	match id:
		"winter_present_box":   # red with gold halos and horns, gold satin, a full double bow
			var gold := Mats.ink("satin", Color(0.9, 0.62, 0.17))
			wrapped(b, Transform3D(Basis(), Vector3(0, 0.25, 0)), 0.3045, 0.25, 0.3045, "red", 0.045)
			strap(b, over_box(Vector3.BACK, 0.3045, 0.0, 0.5, 0.0065), Vector3.RIGHT, 0.056, T, gold)
			strap(b, over_box(Vector3.RIGHT, 0.3045, 0.0, 0.5, 0.0065, T, 0.028), Vector3.FORWARD, 0.056, T, gold)
			var c := Vector3(0, 0.529, 0)
			tail(b, on_top(c, 0.5, 0.62, 0.262, 1.5, 0.017, 0.25), up, 0.056, gold)
			tail(b, on_top(c, 0.5, 0.62 + PI, 0.27, 1.5, 0.014, -0.2), up, 0.056, gold)
			loop(b, c, -0.42, 0.22, 0.215, 0.11, 0.062, gold, 0.1, 15, 0.022, 0.0028, 0.5)
			loop(b, c, -0.36 + PI, 0.26, 0.205, 0.105, 0.062, gold, -0.08, 15, 0.022, 0.0028, 0.5)
			loop(b, c, 0.95, 0.78, 0.152, 0.09, 0.055, gold, 0.12, 12)
			loop(b, c, 0.86 + PI, 0.84, 0.148, 0.09, 0.055, gold, -0.1, 12)
			knot(b, c + Vector3(0, 0.006, 0), -0.4, Vector3(0.027, 0.026, 0.031), gold)
		"winter_present_tall":   # green with cream stripes and wings, crimson satin, a florist's bow of many loops
			var red := Mats.ink("satin", Color(0.72, 0.05, 0.09))
			var xf := Transform3D(Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK), Vector3(0, 0.4, 0))
			wrapped(b, xf, 0.4, 0.2145, 0.2145, "green", 0.06, true)
			strap(b, over_box(Vector3.BACK, 0.2145, 0.0, 0.8, 0.0065), Vector3.RIGHT, 0.044, T, red)
			strap(b, over_box(Vector3.RIGHT, 0.2145, 0.0, 0.8, 0.0065, T, 0.022), Vector3.FORWARD, 0.044, T, red)
			var c := Vector3(0, 0.822, 0)
			tail(b, on_top(c, 0.8, 0.75, 0.2, 1.0, 0.012, 0.3), up, 0.044, red)
			tail(b, on_top(c, 0.8, 0.8 + PI, 0.21, 1.0, 0.012, 0.3), up, 0.044, red)
			for i in 7:
				loop(b, c, TAU * i / 7.0 + 0.2, [0.16, 0.36, 0.22, 0.42, 0.18, 0.38, 0.27][i], 0.142, 0.062, 0.045, red, 0.12 * sin(i * 4.0), 9, 0.0, 0.0028, 0.8)
			for i in 5:
				loop(b, c + Vector3(0, 0.008, 0), TAU * i / 5.0 + 0.55, [0.66, 0.86, 0.72, 0.92, 0.78][i], 0.118, 0.058, 0.045, red, 0.1 * sin(i * 3.0), 9)
			for i in 3:
				loop(b, c + Vector3(0, 0.012, 0), TAU * i / 3.0 + 0.1, 1.2, 0.108, 0.05, 0.042, red, 0.0, 8)
		"winter_present_flat":   # blue with snowflakes, white grosgrain off its middle, a plain bow with long tails, a tag
			var white := Mats.ink("grosgrain", Color(0.94, 0.93, 0.9))
			wrapped(b, Transform3D(Basis(), Vector3(0, 0.12, 0)), 0.4445, 0.12, 0.3145, "blue", 0.02)
			var o := Vector3(-0.15, 0, 0)
			strap(b, over_box(Vector3.BACK, 0.3145, 0.0, 0.24, 0.0065).map(func(p: Array) -> Array: return [p[0] + o, p[1], p[2]]), Vector3.RIGHT, 0.05, T, white)
			var long := over_box(Vector3.RIGHT, 0.4445, 0.0, 0.24, 0.0065)
			for i: int in [0, 1]:   # (it passes over the other one)
				var x: float = [-0.029, 0.029][i]
				for q: Array in ([[x - 0.026, 0.0], [x, T]] if i == 0 else [[x, T], [x + 0.026, 0.0]]):
					long.insert(long.size() / 2 + (0 if i == 0 else 0), [Vector3(o.x + q[0], 0.24, 0), Vector3.UP, q[1]])
			long.sort_custom(func(p: Array, q: Array) -> bool: return _along(p) < _along(q))
			strap(b, long, Vector3.FORWARD, 0.05, T, white)
			var c := o + Vector3(0, 0.267, 0)
			tail(b, on_top(c, 0.24, -0.62, 0.3, 2.0, 0.013, 0.5), up, 0.05, white)
			tail(b, on_top(c, 0.24, 1.02, 0.29, 2.0, 0.012, -0.3), up, 0.05, white)
			loop(b, c, 0.3 + PI * 0.5, 0.34, 0.185, 0.092, 0.054, white, 0.1, 15, 0.012, 0.0028, 0.24)
			loop(b, c, 0.2 - PI * 0.5, 0.38, 0.18, 0.09, 0.054, white, -0.12, 15, 0.012, 0.0028, 0.24)
			knot(b, c + Vector3(0, 0.004, 0), 0.25 + PI * 0.5, Vector3(0.024, 0.022, 0.027), white)
			tag(b, c + Vector3(0.02, 0.004, 0.0), Vector3(0.13, 0.2505, 0.02), -0.35, 0.035)
		"winter_present_round":
			_hatbox(b, T)
	return b


# (how far along a strap over the x axis a corner lies: for sorting)
static func _along(p: Array) -> float:
	var v: Vector3 = p[0]
	return v.x + signf(v.x) * (0.24 - v.y) * (1.0 if absf(v.x) > 0.43 else 0.0)


# The hatbox: striped sides, a plum lid whose paper is pleated over its rim under a disc, a gold cord round it, cream satin over all.
static func _hatbox(b: Bag, t: float) -> void:
	const R := 0.284
	const L := 0.3045
	const LOW := 0.268
	const TOP := 0.384
	const PLUM := Color(0.42, 0.08, 0.315)
	var paper := Mats.ink("stripes")
	var lid := Mats.ink("lid")
	var gold := Mats.ink("metal", Color(0.9, 0.68, 0.28))
	var cream := Mats.ink("satin", Color(0.95, 0.87, 0.72))
	turn(b, Transform3D(), [[R - 0.006, 0.0], [R - 0.0018, 0.0018], [R, 0.006], [R, LOW + 0.01]], 48, paper, NO_TAPE, Vector2(44 * 0.0414, 1.0))
	turn(b, Transform3D(), [[0.0, 0.0], [R - 0.006, 0.0]].map(func(p: Array) -> Array: return [p[0], p[1]]), 48, Mats.ink("lid", Color(0.6, 0.6, 0.6)))
	# the lid: under its lip, its side, its rolled edge
	turn(b, Transform3D(), [[R - 0.004, LOW], [L, LOW]], 48, Mats.ink("lid", Color(0.45, 0.45, 0.45)))
	turn(b, Transform3D(), [[L, LOW], [L, TOP - 0.008], [L - 0.0024, TOP - 0.0024], [L - 0.008, TOP]], 48, lid, NO_TAPE, Vector2(TAU * L, 1.0))
	tube(b, _circle(L + 0.0005, LOW + 0.005, 48), 0.0042, gold, 6, NO_TAPE, true)
	# pleats, each lying over the next
	const N := 48
	for i in N:
		var a0 := TAU * i / N
		var a1 := TAU * (i + 1) / N
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var ro := L - 0.008
		var ri := 0.2
		var o0 := d0 * ro + Vector3.UP * TOP
		var o1 := d1 * ro + Vector3.UP * TOP
		var i0 := d0 * ri + Vector3.UP * (TOP + 0.0004)
		var i1 := d1 * ri + Vector3.UP * (TOP + 0.0052)
		var n := (o1 - o0).cross(i0 - o0).normalized()
		n = n if n.y > 0.0 else -n
		n = (n + (d1 - d0) * -1.6).normalized()
		var c := func(p: Vector3, s: float) -> Array: return [p, n, Mats.ink("plain", PLUM * s), Vector2(p.x, p.z), NO_TAPE]
		b.quad(c.call(o0, 0.9), c.call(o1, 1.06), c.call(i1, 1.1), c.call(i0, 0.74))
		var side := (d1 - d0).normalized()
		var w := func(p: Vector3) -> Array: return [p, side, Mats.ink("plain", PLUM * 0.6), Vector2(p.x, p.z), NO_TAPE]
		b.tri(w.call(o1), w.call(i1), w.call(d1 * ri + Vector3.UP * (TOP + 0.0004)))
	var plate := TOP + 0.0075
	turn(b, Transform3D(), [[0.212, TOP - 0.001], [0.212, plate - 0.0012], [0.2108, plate]], 40, lid, NO_TAPE, Vector2(TAU * 0.212, 1.0))
	for j in 40:
		var c := func(a: float, r: float) -> Array: return [Vector3(cos(a) * r, plate, sin(a) * r), Vector3.UP, lid, Vector2(cos(a) * r, sin(a) * r), NO_TAPE]
		b.tri(c.call(0.0, 0.0), c.call(TAU * j / 40.0, 0.2108), c.call(TAU * (j + 1) / 40.0, 0.2108))
	tube(b, _circle(0.2125, plate - 0.0005, 40), 0.0028, gold, 5, NO_TAPE, true)
	# two ribbons over it
	for k in 2:
		var az := 0.5 + PI * 0.5 * k
		var e := Vector3(cos(az), 0, sin(az))
		var path := []
		for sg: float in [-1.0, 1.0]:
			var o := e * sg
			var part := []
			for a: float in [-1.2, -0.6, 0.0]:
				var n := o * cos(a) + Vector3.UP * sin(a)
				part.append([o * (R - 0.0065) + Vector3.UP * 0.0065 + n * 0.0065, n, -0.0035 * absf(a) / 0.6])
			part.append([o * R + Vector3.UP * (LOW - 0.03), o, 0.0])
			part.append([o * L + Vector3.UP * (LOW - 0.001), o, 0.0042, 0.024])
			part.append([o * L + Vector3.UP * (LOW + 0.009), o, 0.0042, 0.012])
			part.append([o * L + Vector3.UP * (LOW + 0.03), o, 0.0])
			for q in 4:
				var a := PI * 0.5 * q / 3.0
				var n := o * cos(a) + Vector3.UP * sin(a)
				part.append([o * (L - 0.008) + Vector3.UP * (TOP - 0.008) + n * 0.008, n, 0.0])
			part.append([o * 0.23 + Vector3.UP * (TOP + 0.003), Vector3.UP, 0.0015])
			part.append([o * 0.212 + Vector3.UP * plate, Vector3.UP, 0.0022])
			part.append([o * 0.19 + Vector3.UP * plate, Vector3.UP, 0.0])
			if k == 1:
				part.append([o * 0.055 + Vector3.UP * plate, Vector3.UP, 0.0])
				part.append([o * 0.03 + Vector3.UP * plate, Vector3.UP, t])
			if sg > 0.0:
				part.reverse()
			path.append_array(part)
		strap(b, path, e.cross(Vector3.UP), 0.052, t, cream)
	# a broad bow lying low, its tails over the rim
	var c := Vector3(0, plate + 0.026, 0)
	for q: Array in [[-0.35, 1.0], [-0.35 + PI * 0.93, -1.0]]:
		var az: float = q[0]
		var o := Vector3(cos(az), 0, sin(az))
		var pts := [c, c + o * 0.045 + Vector3.DOWN * 0.012, o * 0.1 + Vector3.UP * (plate + 0.013), o * 0.165 + Vector3.UP * (plate + 0.0085), o * 0.225 + Vector3.UP * (plate + 0.013),
				o * 0.28 + Vector3.UP * (TOP + 0.009), o * (L + 0.005) + Vector3.UP * (TOP - 0.006), o * (L + 0.0095) + Vector3.UP * (TOP - 0.045), o * (L + 0.0045) + Vector3.UP * (TOP - 0.085)]
		pts = smooth(pts, 2)
		var ups := []
		for i in pts.size():
			ups.append(Vector3.UP.lerp(o, smoothstep(9.0, 14.0, float(i))).normalized())
		tail(b, pts, func(i: int) -> Vector3: return ups[i], 0.056, cream)
	loop(b, c, 0.42, 0.16, 0.2, 0.098, 0.064, cream, 0.1, 15, 0.012, 0.0028, plate)
	loop(b, c, 0.42 + PI, 0.18, 0.205, 0.1, 0.064, cream, -0.1, 15, 0.012, 0.0028, plate)
	loop(b, c + Vector3(0, 0.006, 0), 0.42 + 0.75, 0.38, 0.14, 0.074, 0.056, cream, 0.1, 12)
	loop(b, c + Vector3(0, 0.006, 0), 0.42 + 0.7 + PI, 0.41, 0.142, 0.074, 0.056, cream, -0.1, 12)
	knot(b, c + Vector3(0, 0.006, 0), 0.42, Vector3(0.027, 0.026, 0.031), cream)


static func _circle(r: float, y: float, n: int) -> Array:
	var out := []
	for i in n:
		out.append(Vector3(cos(TAU * i / n) * r, y, sin(TAU * i / n) * r))
	return out


# ---------------------------------------------------------------- the sled

# {fine_kit.gd bucket: Bag}. Its front is +z: two ash runners bent up in front and shod with steel, posts, crossbars, five slats, a bar
# to steer by on its bolt, a rope from end to end of it.
static func sled() -> Dictionary:
	var k := {}
	for n in ["x_beam", "x_plank", "x_wood", "x_steel", "x_rope"]:
		k[n] = Bag.new()
	const ASH := Color(0.8, 0.6, 0.37)
	const RED := Color(0.62, 0.1, 0.075)
	const STEEL := Color(0.74, 0.76, 0.79, 0.35)
	var up := Vector3.UP
	var X := Vector3.RIGHT
	# runners
	var line := smooth([Vector3(0, 0.05, -0.675), Vector3(0, 0.0385, -0.6), Vector3(0, 0.035, -0.3), Vector3(0, 0.035, 0.05), Vector3(0, 0.0375, 0.27), Vector3(0, 0.052, 0.41), Vector3(0, 0.092, 0.515),
			Vector3(0, 0.16, 0.592), Vector3(0, 0.248, 0.632), Vector3(0, 0.335, 0.642), Vector3(0, 0.405, 0.632), Vector3(0, 0.448, 0.6)], 3)
	for sx: float in [-1.0, 1.0]:
		var pts := line.map(func(p: Vector3) -> Vector3: return p + X * sx * 0.232)
		var tall := []
		var wide := []
		for i in pts.size():
			var f := float(i) / (pts.size() - 1)
			tall.append(lerpf(0.056, 0.03, smoothstep(0.55, 1.0, f)))
			wide.append(lerpf(0.026, 0.02, smoothstep(0.6, 1.0, f)))
		bar(k["x_beam"], pts, X, tall, wide, 0.0, RED, Vector2(0, 0.2 + 0.1 * sx))
		var shoe := []   # (just under the wood and up its bend, its upper side buried)
		var st := []
		var sw := []
		for i in pts.size() - 2:
			var t: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
			shoe.append((pts[i] as Vector3) + X.cross(t).normalized() * (float(tall[i]) * 0.5 + 0.001))
			st.append(0.0075)
			sw.append(minf(0.021, float(wide[i]) - 0.004))
		shoe[0] = (shoe[0] as Vector3) + Vector3(0, 0, -0.0045)
		bar(k["x_steel"], shoe, X, st, sw, 0.0, STEEL, Vector2(0, 0.4))
		# posts and their stays
		for z: float in [-0.46, -0.06, 0.31]:
			rbox(k["x_wood"], Transform3D(Basis(), Vector3(sx * 0.232, 0.139, z)), Vector3(0.036, 0.168, 0.044), 0.004, ASH.darkened(0.08), Vector2(0, z + sx))
			for d: float in [-1.0, 1.0]:
				if z > 0.2 and d > 0.0:
					continue
				tube(k["x_steel"], [Vector3(sx * 0.228, 0.06, z + d * 0.115), Vector3(sx * 0.222, 0.218, z + d * 0.012)], 0.0045, STEEL.darkened(0.25), 6, Vector2(0, 0.6))
		# from the front crossbar up to the bend
		tube(k["x_steel"], smooth([Vector3(sx * 0.206, 0.228, 0.3), Vector3(sx * 0.21, 0.236, 0.42), Vector3(sx * 0.222, 0.275, 0.56), Vector3(sx * 0.23, 0.31, 0.64)], 3), 0.0055, STEEL.darkened(0.2), 6, Vector2(0, 0.7))
	for z: float in [-0.46, -0.06, 0.31]:
		rbox(k["x_plank"], Transform3D(Basis(), Vector3(0, 0.2285, z)), Vector3(0.52, 0.033, 0.05), 0.004, ASH.darkened(0.12), Vector2(0, z * 3.0))
	# between the runners' tips
	tube(k["x_plank"], [Vector3(-0.232, 0.418, 0.626), Vector3(0.232, 0.418, 0.626)], 0.0115, ASH, 10, Vector2(0, 0.31))
	# the deck: five slats, the middle one red and longer, to carry the bar you steer by
	for i in 5:
		var x := (i - 2) * 0.1015
		var mid := i == 2
		var z1: float = 0.535 if mid else [0.385, 0.4, 0.0, 0.4, 0.385][i]
		var z0: float = [-0.655, -0.672, -0.68, -0.672, -0.655][i]
		_plank(k["x_beam"], Vector2(x, (z0 + z1) * 0.5), Vector2(0.088, z1 - z0), 0.2415, 0.2585, 0.026, RED if mid else ASH.lightened([0.0, 0.1, 0.0, 0.03, 0.12][i]), Vector2(0, 0.13 + i * 0.19))
		for z: float in [-0.46, -0.06, 0.31]:
			for dx: float in ([-0.024, 0.024] if i in [0, 4] else [0.0]):
				turn(k["x_steel"], Transform3D(Basis(), Vector3(x + dx, 0.2575, z)), [[0.0068, 0.0], [0.0058, 0.0022], [0.0, 0.0032]], 8, STEEL, Vector2(0, 0.2))
	# the bar, bowed forward a little, turned a touch as somebody left it
	var ax := Vector3(0, 0.2285, 0.475)
	var turned := Basis(up, 0.07)
	var pts2 := []
	for i in 9:
		var f := i / 4.0 - 1.0
		pts2.append(ax + turned * Vector3(f * 0.309, 0, -0.03 * f * f))
	var th := [0.022, 0.026, 0.028, 0.03, 0.03, 0.03, 0.028, 0.026, 0.022]
	bar(k["x_plank"], pts2, up, th.map(func(v: float) -> float: return v * 1.5), th, 0.0, RED, Vector2(0, 0.77))
	turn(k["x_steel"], Transform3D(Basis(), Vector3(0, 0.2575, 0.475)), [[0.017, 0.0], [0.017, 0.0022], [0.0165, 0.0028], [0.0105, 0.003]], 14, STEEL, Vector2(0, 0.5))
	turn(k["x_steel"], Transform3D(Basis(), Vector3(0, 0.26, 0.475)), [[0.0102, 0.0], [0.0098, 0.005], [0.006, 0.0075], [0.0, 0.0082]], 10, STEEL.lightened(0.1), Vector2(0, 0.55))
	# the rope: through a hole near each end of the bar, a knot under it, thrown back over the deck
	var hemp := Color(0.72, 0.58, 0.38, 0.13)
	var ends := []
	for sx: float in [-1.0, 1.0]:
		ends.append(ax + turned * Vector3(sx * 0.283, 0, -0.025))
	var l: Vector3 = ends[0]
	var r: Vector3 = ends[1]
	var deck := 0.2585 + 0.0062
	var way := [l + Vector3(0, -0.03, 0), l, l + Vector3(0.002, 0.032, -0.004), l + Vector3(0.03, 0.046, -0.05), Vector3(-0.214, deck + 0.004, 0.3), Vector3(-0.17, deck, 0.17), Vector3(-0.13, deck, 0.02),
			Vector3(-0.145, deck, -0.16), Vector3(-0.09, deck, -0.31), Vector3(0.03, deck, -0.35), Vector3(0.115, deck, -0.25), Vector3(0.1, deck, -0.08), Vector3(0.15, deck, 0.1), Vector3(0.205, deck, 0.24),
			Vector3(0.226, deck + 0.006, 0.335), r + Vector3(-0.022, 0.043, -0.045), r + Vector3(-0.002, 0.03, -0.004), r, r + Vector3(0, -0.03, 0)]
	tube(k["x_rope"], smooth(way, 4), 0.0066, hemp, 7, Vector2(0, 0.3))
	for e: Vector3 in ends:
		egg(k["x_rope"], Transform3D(Basis(Vector3.RIGHT, 0.4), e + Vector3(0, -0.032, 0)), Vector3(0.014, 0.012, 0.014), 6, 9, hemp, Vector2(0, 0.8))
	return k


# A board lying flat, its corners rounded by r and its upper edge broken: c its middle and s its size (x, z), y0..y1.
static func _plank(b: Bag, c: Vector2, s: Vector2, y0: float, y1: float, r: float, col: Color, uv2: Vector2) -> void:
	var rim := []   # [place, outward]
	for q: Array in [[1, 1, 0.0], [-1, 1, PI * 0.5], [-1, -1, PI], [1, -1, PI * 1.5]]:
		for i in 5:
			var a: float = q[2] + PI * 0.5 * i / 4.0
			var o := Vector2(cos(a), sin(a))
			rim.append([c + Vector2(q[0] * (s.x * 0.5 - r), q[1] * (s.y * 0.5 - r)) + o * r, o])
	const E := 0.0022
	var n := rim.size()
	for i in n:
		var p: Array = rim[i]
		var q: Array = rim[(i + 1) % n]
		var at := func(e: Array, y: float, inset: float, nn: Vector3) -> Array:
			var v: Vector2 = e[0] - e[1] * inset
			return [Vector3(v.x, y, v.y), nn.normalized(), col, v, uv2]
		var o0 := Vector3(p[1].x, 0, p[1].y)
		var o1 := Vector3(q[1].x, 0, q[1].y)
		b.quad(at.call(p, y0, 0.0, o0), at.call(q, y0, 0.0, o1), at.call(q, y1 - E, 0.0, o1), at.call(p, y1 - E, 0.0, o0))
		b.quad(at.call(p, y1 - E, 0.0, o0 + Vector3.UP), at.call(q, y1 - E, 0.0, o1 + Vector3.UP), at.call(q, y1, E, o1 + Vector3.UP), at.call(p, y1, E, o0 + Vector3.UP))
		if i > 0 and i < n - 1:
			for sg: float in [1.0, -1.0]:
				var y := y1 if sg > 0.0 else y0
				var ins := E if sg > 0.0 else 0.0
				b.tri(at.call(rim[0], y, ins, Vector3.UP * sg), at.call(p, y, ins, Vector3.UP * sg), at.call(q, y, ins, Vector3.UP * sg))


# ---------------------------------------------------------------- the tree

const TREE := [
	{"needles": [Color(0.12, 0.35, 0.17), Color(0.165, 0.42, 0.19), Color(0.1, 0.3, 0.17)], "snow": 0.66, "stave": Color(0.56, 0.38, 0.23),
		"balls": [Color(0.78, 0.035, 0.05), Color(0.96, 0.71, 0.27), Color(0.78, 0.035, 0.05), Color(0.52, 0.015, 0.05), Color(0.96, 0.71, 0.27), Color(0.93, 0.85, 0.72)],
		"ribbon": Color(0.93, 0.64, 0.17), "metal": Color(0.96, 0.7, 0.28), "bulbs": [Color(1.0, 0.7, 0.32)], "halo": Color(1.0, 0.76, 0.34)},
	{"needles": [Color(0.2, 0.41, 0.42), Color(0.26, 0.47, 0.47), Color(0.16, 0.35, 0.39)], "snow": 0.74, "stave": Color(0.5, 0.44, 0.38),
		"balls": [Color(0.8, 0.84, 0.9), Color(0.06, 0.19, 0.66), Color(0.5, 0.73, 0.95), Color(0.8, 0.84, 0.9), Color(0.03, 0.09, 0.36), Color(0.06, 0.19, 0.66)],
		"ribbon": Color(0.7, 0.8, 0.95), "metal": Color(0.86, 0.89, 0.95), "bulbs": [Color(0.78, 0.89, 1.0), Color(0.78, 0.89, 1.0), Color(0.16, 0.4, 1.0)], "halo": Color(1.0, 0.86, 0.58)},
	{"needles": [Color(0.15, 0.122, 0.112), Color(0.185, 0.145, 0.125), Color(0.115, 0.096, 0.09)], "snow": 0.3, "stave": Color(0.25, 0.19, 0.155),
		"balls": [Color(0.2, 0.19, 0.19), Color(0.62, 0.03, 0.02), Color(0.2, 0.19, 0.19), Color(0.16, 0.15, 0.155)],
		"ribbon": null, "metal": Color(0.3, 0.28, 0.28), "bulbs": [Color(1.0, 0.36, 0.05), Color(0.95, 0.12, 0.03), Color(1.0, 0.52, 0.1)], "halo": Color(1.0, 0.4, 0.07)},
]
const LOW_BOUGH := 1.52      # where the lowest boughs leave the trunk
const HIGH_BOUGH := 5.66
const SKIRT := 1.93          # how far the lowest reach


# look (winter_pieces.gd LOOKS) -> {"needles": mesh, "trim": Bag, "lights": Bag, "glow": Bag, "timber": mesh, "x_wood": Bag, "x_iron": Bag}
static func tree(look: int) -> Dictionary:
	var p: Dictionary = TREE[look]
	var d := Dice.new(41)   # (the same tree in every dress)
	var hell := look == 2
	var fir := FL.Bag.new()
	var trim := Bag.new()
	var snow := Bag.new()
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	Timber.trunk(wood, [Vector3(0, 0.4, 0), Vector3(0, 1.4, 0), Vector3(0.012, 3.4, 0.01), Vector3(0, 5.95, 0)], [0.155, 0.135, 0.09, 0.016], Color(0.3, 0.24, 0.2) if hell else Color(0.44, 0.34, 0.27), 7.0, 11)
	# boughs, level on level
	const LEVELS := 17
	var spots := []     # places to hang things: [place, outward, level 0..1]
	var rim := []       # [height, reach] of each level's tips
	var turn_at := 0.7
	for t in LEVELS:
		var f := float(t) / (LEVELS - 1)
		var y := lerpf(LOW_BOUGH, HIGH_BOUGH, pow(f, 0.92))
		var reach := lerpf(SKIRT, 0.33, pow(f, 0.94))
		var n := int(round(lerpf(13.0, 6.0, f)))
		turn_at += 2.4
		var tips := Vector2.ZERO
		for i in n:
			var a := turn_at + TAU * (i + d.r(-0.2, 0.2)) / n
			var out := Vector3(cos(a), 0, sin(a))
			var l := reach * d.r(0.87, 1.04)
			var tone := d.r(0.84, 1.14) * lerpf(0.92, 1.08, f)
			var c: Color = p["needles"][int(d.f() * 2.99)]
			var rise := lerpf(0.1, 1.15, pow(f, 1.7)) + d.r(-0.12, 0.1)
			var bough := _bough(fir, Vector3(0, y + d.r(-0.09, 0.09), 0) + out * 0.03, out, l, minf(l * lerpf(0.64, 1.05, f), 1.12), rise, Color(c.r * tone, c.g * tone, c.b * tone), d)
			if d.f() < float(p["snow"]):
				_snow_pad(snow, bough, l, d, hell)
			var tp: Vector3 = bough.call(0.93, 0.0)
			spots.append([tp, out, f])
			if l > 0.9:
				spots.append([bough.call(0.62, 0.62 if d.f() > 0.5 else -0.62), out, f])
			tips += Vector2(tp.y, Vector2(tp.x, tp.z).length())
		rim.append(tips / n)
	for i in 3:   # to the very tip
		var a := PI * i / 3.0 + 0.4
		var o := Vector3(cos(a), 0, sin(a))
		FL._stand_card(fir, "leader", Vector3(0, 5.42, 0), o, Vector3.UP, 0.36, 0.76, p["needles"][1], 1.0, (Vector3.UP * 0.6 + Vector3(-o.z, 0, o.x)).normalized(), 0.3, 0.0, 0.0)
	for i in 10:   # short ones close about it
		var a := TAU * i / 5.0 + 0.3 + (0.63 if i > 4 else 0.0)
		var o := Vector3(cos(a), 0, sin(a))
		var way := (Vector3.UP * (0.9 if i > 4 else 0.45) + o).normalized()
		FL._stand_card(fir, "leader", Vector3(0, 5.8 if i > 4 else 5.66, 0), Vector3(-o.z, 0, o.x), way, 0.17, 0.25 if i > 4 else 0.31, p["needles"][i % 3], 1.0, (Vector3.UP + o * 0.4).normalized(), 0.3, 0.2, 0.1)
	# the dark inside it
	var dark := Mats.ink("shade", (p["needles"][2] as Color).darkened(0.3 if not hell else 0.5))
	for t in 6:
		var f := t / 6.0
		var y0 := lerpf(LOW_BOUGH - 0.02, 5.0, f)
		var y1 := lerpf(2.7, 5.85, t / 5.0)
		var r := lerpf(SKIRT, 0.42, pow(f, 0.9)) * 0.42
		turn(trim, Transform3D(), [[r * 0.2, y0 + r * 0.25], [r, y0]], 9, dark)
		turn(trim, Transform3D(), [[r, y0], [r * 0.55, lerpf(y0, y1, 0.45)], [0.02, y1]], 9, dark)
	var lights_bag := Bag.new()
	_dress(trim, lights_bag, p, spots, rim, hell)
	var out := {"needles": fir.mesh(), "trim": trim, "snow": snow, "lights": lights_bag, "timber": wood.commit()}
	_topper(trim, p, look)
	var g := Bag.new()
	for q: Array in [[0, 1, 2], [0, 2, 3]]:
		var v := []
		for i: int in q:
			var u: Vector2 = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)][i]
			v.append([Vector3((u.x - 0.5) * 0.3, 6.42 + (u.y - 0.5) * 0.3, 0), Vector3.BACK, p["halo"], u, Vector2(6.42, 0.78)])
		g.tri(v[0], v[1], v[2])
	out["glow"] = g
	_tub(out, trim, p, hell)
	return out


# One bough: a bent, drooping spray of twigs, a darker one hanging under it, a sprig at its tip. Gives back where its surface is:
# Callable(f out along it 0..1, s across it -1..1) -> place.
static func _bough(b: FL.Bag, at: Vector3, dir: Vector3, l: float, wide: float, rise: float, col: Color, d: Dice) -> Callable:
	var side := Vector3(-dir.z, 0, dir.x)
	var rect: Rect2 = FL.CARDS["bough_a" if d.f() < 0.55 else "bough_b"]
	var roll := d.r(-0.16, 0.16)
	var bend := d.r(-0.09, 0.09)
	var wave := d.f() * TAU
	var s2 := side.rotated(dir, roll)
	var w := wide * 0.5
	var place := func(f: float, s: float) -> Vector3:
		# out of the trunk, down under its own weight, its tip lifting again; its sides hang
		var y := rise * f - (0.78 + rise * 0.35) * f * f + 0.42 * f * f * f
		return at + dir * l * f * 0.97 + side * bend * l * f * f + Vector3.UP * l * y * 0.62 \
				+ s2 * s * w * 0.95 + Vector3.DOWN * w * ((0.3 + 0.28 * f) * pow(absf(s), 1.5) + 0.06 * sin(f * 8.0 + wave + s * 2.0) * absf(s))
	var beat := d.f()
	var segs := 4 if l > 0.75 else 3
	var rows := []
	for i in segs + 1:
		var f := float(i) / segs
		var open := lerpf(0.3, 1.0, smoothstep(0.1, 0.75, f))
		var nn := (Vector3.UP * 0.8 + dir * (0.2 + 0.5 * f)).normalized()
		var row := []
		for s: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			row.append([place.call(f, s), (nn + s2 * s * 0.62).normalized(), Color(col.r, col.g, col.b, open), 0.5 + 0.5 * s, f, f])
		rows.append(row)
	FL._sheet(b, rows, rect, beat)
	var under := []
	for i in 4:
		var f := i / 3.0
		var row := []
		for s: float in [-1.0, 0.0, 1.0]:
			var q: Vector3 = place.call(f * 0.9 + 0.03, s * 0.66)
			q += Vector3.DOWN * (0.035 + 0.05 * f + w * 0.42 * absf(s))
			row.append([q, (dir * 0.6 + s2 * s * 0.7 + Vector3.UP * 0.12).normalized(), Color(col.r * 0.78, col.g * 0.78, col.b * 0.8, lerpf(0.35, 0.9, smoothstep(0.1, 0.8, f))), 0.5 + 0.5 * s, f, f])
		under.append(row)
	FL._sheet(b, under, FL.CARDS["bough_b"], beat)
	var foot: Vector3 = place.call(0.74, 0.0)
	var on: Vector3 = ((place.call(1.0, 0.0) as Vector3) - foot).normalized()
	var ln := 0.16 + l * 0.17
	FL._stand_card(b, "leader", foot, (Vector3.UP * 0.94 + side * 0.34 * signf(roll)).normalized(), (on + Vector3.DOWN * 0.1).normalized(), ln * 0.62, ln * 1.18, col, 1.0, (dir * 0.5 + side * 0.4 * signf(roll) + Vector3.UP * 0.5).normalized(), beat, 1.0, 0.0)
	return place


# Snow lying along a bough in one lump or two, their edges uneven and sunk into the needles all round.
static func _snow_pad(b: Bag, bough: Callable, l: float, d: Dice, thin: bool) -> void:
	var cut := d.r(0.44, 0.6)
	var parts := [[d.r(0.14, 0.24), cut], [cut + d.r(0.0, 0.07), d.r(0.8, 0.95)]] if l > 0.85 else [[d.r(0.2, 0.3), d.r(0.72, 0.9)]]
	if thin:
		parts = [parts[int(d.f() * 1.99) % parts.size()]]
	var col := Color(0.8, 0.78, 0.78) if thin else Color(1, 1, 1)
	for part: Array in parts:
		var fat := (d.r(0.034, 0.058) + 0.014 * l) * (0.6 if thin else 1.0)
		var half := d.r(0.3, 0.5) * (0.55 if thin else 1.0)
		var lean := d.r(-0.24, 0.24)
		var m := 4
		var g := []
		for i in m + 1:
			var u := float(i) / m
			var f := lerpf(part[0], part[1], u)
			var full := pow(maxf(sin(PI * u), 0.0), 0.5)
			var hl := half * full * d.r(0.7, 1.25)
			var hr := half * full * d.r(0.7, 1.25)
			var up := fat * full * d.r(0.75, 1.2)
			var row := []
			for s: float in [-1.0, -0.62, 0.0, 0.62, 1.0]:
				var q: Vector3 = bough.call(f + (d.r(-0.014, 0.014) if full > 0.1 else 0.0), lean + s * (hl if s < 0.0 else hr))
				row.append([q + Vector3.UP * (up * pow(maxf(1.0 - s * s, 0.0), 0.45) * d.r(0.93, 1.07) - 0.012 * absf(s) + 0.004), col, Vector2(s, u * 2.0 - 1.0), Vector2.ZERO])
			g.append(row)
		skin(b, g)
		var low := []   # (its underside, for whoever looks up)
		for row: Array in g:
			low.append([row[0], row[4]])
		skin(b, low, true)


# How far out the tree's edge is at height y.
static func _edge(rim: Array, y: float) -> float:
	if y <= rim[0].x:
		return rim[0].y
	for i in rim.size() - 1:
		if y <= rim[i + 1].x:
			return lerpf(rim[i].y, rim[i + 1].y, (y - rim[i].x) / maxf(rim[i + 1].x - rim[i].x, 0.001))
	return rim[-1].y * 0.8


# A way wound round the tree from y0 up to y1, about every `step` metres: hung in swags `span` long that drop `sag`; how near the edge.
static func _wind(rim: Array, y0: float, y1: float, turns: float, a0: float, step: float, span: float, sag: float, near: float) -> Array:
	var out := []
	var a := 0.0
	var run := 0.0
	var way := signf(turns)
	while a < TAU * absf(turns):
		var u := a / (TAU * absf(turns))
		var y := lerpf(y0, y1, 1.0 - pow(1.0 - u, 1.15))
		var r := _edge(rim, y) * near
		var c := sin(PI * run / span)
		var w := (sqrt(c * c + 0.09) - 0.3) / 0.744   # (rounded where it is caught up)
		r *= 0.965 + 0.045 * w
		out.append(Vector3(cos(a0 + a * way) * r, y - sag * w * clampf(r, 0.35, 1.0), sin(a0 + a * way) * r))
		a += step / maxf(r, 0.2)
		run += step
	return out


# Everything that hangs on it: the wound string of bulbs, the ribbon (or the chain), balls and the odd halo and horns.
static func _dress(trim: Bag, lamps: Bag, p: Dictionary, spots: Array, rim: Array, hell: bool) -> void:
	var d := Dice.new(77)
	var path := _wind(rim, 1.36, 5.55, 6.0, 0.4, 0.23, 0.69, 0.07, 0.985)
	var from := func(q: Vector3) -> Vector3: return (Vector3(q.x, 0, q.z).normalized() * 0.75 + Vector3.DOWN * 0.8).normalized()
	lights(lamps, PackedVector3Array(path), p["bulbs"], 0.27, 0.0, 5, 1.0, hell, false, from, true)
	if hell:
		_chain(trim, _wind(rim, 1.6, 5.2, -3.6, 2.0, 0.15, 1.05, 0.17, 0.97), Mats.ink("iron", Color(0.23, 0.215, 0.215)))
	else:
		var way := _wind(rim, 1.52, 5.45, -4.4, 1.1, 0.115, 1.035, 0.17, 0.955)
		for i in 4:   # (its ends go in among the boughs)
			for e: int in [i, way.size() - 1 - i]:
				way[e] = (way[e] as Vector3) - Vector3(way[e].x, 0, way[e].z) * 0.09 * (4 - i)
		var sides := []
		var hws := []
		var cups := []
		for i in way.size():
			var q: Vector3 = way[i]
			var o := Vector3(q.x, 0, q.z).normalized()
			var t: Vector3 = ((way[mini(i + 1, way.size() - 1)] as Vector3) - way[maxi(i - 1, 0)]).normalized()
			sides.append((Vector3.UP - o * 0.45).normalized().rotated(t, 0.45 * sin(i * 0.349 + 0.6)))   # (a half turn or so every swag)
			hws.append(lerpf(0.045, 0.028, float(i) / way.size()))
			cups.append(0.22)
		band(trim, way, sides, hws, cups, 0.003, Mats.ink("satin", p["ribbon"]), 0.2, 0.0, 0.0, true)
	# balls, wherever there is room
	var metal := Mats.ink("metal", p["metal"])
	var hung := []
	var k := 0
	var order := range(spots.size())
	for i in range(order.size() - 1, 0, -1):
		var j := int(d.f() * (i + 1))
		var t: int = order[i]
		order[i] = order[j]
		order[j] = t
	for i: int in order:
		var at: Vector3 = spots[i][0]
		var f: float = spots[i][2]
		if hung.size() >= 46 or at.y > 5.45:
			continue
		var gap := lerpf(0.6, 0.36, f)
		if hung.any(func(q: Vector3) -> bool: return q.distance_to(at) < gap):
			continue
		hung.append(at)
		var r := lerpf(0.09, 0.058, f) * d.r(0.86, 1.12)
		var drop := 0.045
		var top := at + Vector3.DOWN * drop
		var mid := top + Vector3.DOWN * (0.012 + r)
		tube(trim, [at + Vector3.UP * 0.012, top + Vector3.DOWN * 0.004], 0.0022, metal, 3)
		var yaw := Basis(Vector3.UP, atan2(at.x, at.z))
		var xf := Transform3D(yaw, mid)
		var c: Color = p["balls"][k % (p["balls"] as Array).size()]
		var iron := hell and c.r < 0.3
		egg(trim, xf, Vector3(r, r, r), 7, 9, Mats.ink("iron" if iron else "glass", c), Vector2(d.f(), 1.0 if iron else [0.1, 0.8, 0.5, 0.2, 0.1][k % 5]))
		turn(trim, Transform3D(yaw, mid + Vector3.UP * (r - 0.005)), [[0.017, 0.0], [0.0165, 0.012], [0.0, 0.017]], 7, metal)
		if k % 4 == 1:   # horns
			for sx: float in [-1.0, 1.0]:
				var h := []
				for q: Vector2 in [Vector2(0.5, 0.78), Vector2(0.86, 0.98), Vector2(1.03, 1.28), Vector2(0.96, 1.62)]:
					h.append(xf * (Vector3(q.x * sx, q.y, 0) * r))
				tube(trim, smooth(h, 2), [r * 0.2, r * 0.19, r * 0.17, r * 0.145, r * 0.115, r * 0.07, 0.0], metal, 5)
		elif k % 4 == 3:   # a halo on two pins
			var hb := yaw * Basis(Vector3.RIGHT, 0.3)
			var ho := mid + Vector3.UP * (r + 0.022)
			var ring := []
			for j in 14:
				ring.append(ho + hb * Vector3(cos(TAU * j / 14.0), 0, sin(TAU * j / 14.0)) * r * 0.82)
			tube(trim, ring, 0.0065, Mats.ink("halo", p["halo"]), 5, NO_TAPE, true)
			tube(trim, [ho + hb * Vector3(-r * 0.82, 0, 0), ho + hb * Vector3(r * 0.82, 0, 0)], 0.0025, metal, 3)
		k += 1


# A chain along pts (one link a point), every other link turned.
static func _chain(b: Bag, pts: Array, col: Color) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var t := (pts[i + 1] as Vector3) - a
		var l := t.length()
		t /= l
		var o := Vector3(a.x, 0, a.z).normalized()
		var s := t.cross(o).normalized()
		if i % 2 == 1:
			s = t.cross(s).normalized()
		var ring := []
		for q: Vector2 in [Vector2(0.72, 0.0), Vector2(0.45, 0.4), Vector2(-0.45, 0.4), Vector2(-0.72, 0.0), Vector2(-0.45, -0.4), Vector2(0.45, -0.4)]:
			ring.append(a + t * l * (0.5 + q.x) + s * q.y * 0.085)
		tube(b, ring, 0.0125, col, 4, Vector2(0.1, 0.0), true)


# Its head: a halo leaning back a little, held between two wings (between two horns on the hellish one).
static func _topper(b: Bag, p: Dictionary, look: int) -> void:
	var metal := Mats.ink("iron", Color(0.21, 0.195, 0.2)) if look == 2 else Mats.ink("metal", p["metal"])
	turn(b, Transform3D(), [[0.05, 5.93], [0.041, 6.0], [0.03, 6.04]], 12, metal, Vector2(0.4, 0.0))
	turn(b, Transform3D(), [[0.03, 6.04], [0.052, 6.055], [0.056, 6.075], [0.046, 6.1], [0.022, 6.115], [0.02, 6.13], [0.034, 6.15], [0.036, 6.17], [0.02, 6.193], [0.0, 6.2]], 14, metal, Vector2(0.4, 0.0))
	var at := Vector3(0, 6.42, 0)
	var lean := Basis(Vector3.RIGHT, -0.24)   # (its near side up: from the ground in front you look into it, and it still shows from behind)
	var ring := []
	for j in 30:
		ring.append(at + lean * Vector3(cos(TAU * j / 30.0), 0, sin(TAU * j / 30.0)) * 0.2)
	tube(b, ring, 0.021, Mats.ink("halo", p["halo"]), 9, NO_TAPE, true)
	for sx: float in [-1.0, 1.0]:
		if look == 2:
			var h := []
			for q: Vector2 in [Vector2(0.01, 6.16), Vector2(0.1, 6.158), Vector2(0.19, 6.21), Vector2(0.236, 6.32), Vector2(0.232, 6.45), Vector2(0.18, 6.6)]:
				h.append(Vector3(q.x * sx, q.y, 0))
			h = smooth(h, 3)
			var radii := []
			for i in h.size():
				var u := float(i) / (h.size() - 1)
				radii.append(0.036 * (1.0 - pow(u, 1.8)) * (1.0 + 0.09 * cos(i * PI)))
			tube(b, h, radii, metal, 9, Vector2(0.3, 1.0))
		else:
			# a raised wing: its arm arches out and up to the halo, feathers sweep off the outer side of it
			var arm := []
			for q: Vector2 in [Vector2(0.0, 6.165), Vector2(0.075, 6.19), Vector2(0.15, 6.25), Vector2(0.2, 6.34), Vector2(0.214, 6.44)]:
				arm.append(Vector3(q.x * sx, q.y, 0))
			tube(b, smooth(arm, 3), [0.027, 0.027, 0.026, 0.025, 0.024, 0.023, 0.022, 0.021, 0.02, 0.018, 0.016, 0.013, 0.007], metal, 7)
			for i in 6:
				var from: Vector2 = [Vector2(0.207, 6.4), Vector2(0.203, 6.365), Vector2(0.185, 6.315), Vector2(0.155, 6.265), Vector2(0.115, 6.225), Vector2(0.07, 6.195)][i]
				var a: float = [1.24, 0.9, 0.58, 0.26, -0.06, -0.38][i]
				var l: float = [0.19, 0.19, 0.18, 0.165, 0.145, 0.12][i]
				var way := Vector3(cos(a) * sx, sin(a), 0)
				var bas := Basis(way.cross(Vector3.BACK), way, Vector3.BACK)
				egg(b, Transform3D(bas, Vector3(sx * from.x, from.y, 0.012 - 0.0055 * i) + way * l * 0.46), Vector3(0.0255 - 0.001 * i, l * 0.54, 0.0085), 6, 8, metal)


# What it stands in: half a cask, two iron hoops, snow on the earth in it.
static func _tub(out: Dictionary, trim: Bag, p: Dictionary, hell: bool) -> void:
	var wood := Bag.new()
	var iron := Bag.new()
	var d := Dice.new(9)
	const N := 18
	const PROF := [[0.448, 0.0], [0.487, 0.17], [0.507, 0.34], [0.51, 0.5]]
	for j in N:
		var tone := d.r(0.84, 1.13)
		var c: Color = (p["stave"] as Color) * tone
		c.a = 1.0
		var sd := Vector2(0, d.f())
		var g := []
		for q: Array in PROF:
			var row := []
			for e: Vector2 in [Vector2(0.0, 0.011), Vector2(0.07, 0.0), Vector2(0.5, 0.0), Vector2(0.93, 0.0), Vector2(1.0, 0.011)]:
				var a := TAU * (j + e.x) / N
				row.append([Vector3(cos(a) * (q[0] - e.y), q[1], -sin(a) * (q[0] - e.y)), c, Vector2(e.x, q[1]), sd])
			g.append(row)
		skin(wood, g)
		var a0 := TAU * j / N
		var a1 := TAU * (j + 1) / N
		var r := func(a: float, rr: float, y: float, n: Vector3) -> Array: return [Vector3(cos(a) * rr, y, -sin(a) * rr), n, c.lightened(0.06), Vector2(rr, a), sd]
		var am := (a0 + a1) * 0.5
		_stave_top(wood, r, a0, am, a1)
	for h: Array in [[0.105, 0.4735], [0.4, 0.509]]:
		var y: float = h[0]
		var r: float = h[1]
		turn(iron, Transform3D(), [[r - 0.01, y - 0.024], [r + 0.007, y - 0.022], [r + 0.0095, y + 0.02], [r - 0.008, y + 0.0245]], 40, Color(0.2, 0.19, 0.19, 1.0), Vector2(0, 0.3))
	turn(trim, Transform3D(), [[0.49, 0.452], [0.4, 0.472], [0.26, 0.488], [0.1, 0.52]], 20, Mats.ink("snow", Color(0.8, 0.78, 0.78) if hell else Color(0.97, 0.97, 0.98)))
	out["x_wood"] = wood
	out["x_iron"] = iron


# (the top of one stave, and its inner face down to the snow)
static func _stave_top(b: Bag, r: Callable, a0: float, am: float, a1: float) -> void:
	for q: Vector2 in [Vector2(a0, am), Vector2(am, a1)]:
		var in0 := Vector3(-cos(q.x), 0, sin(q.x))
		var in1 := Vector3(-cos(q.y), 0, sin(q.y))
		var e0 := 0.499 if q.x == a0 else 0.51
		var e1 := 0.499 if q.y == a1 else 0.51
		b.quad(r.call(q.x, e0, 0.5, Vector3.UP), r.call(q.y, e1, 0.5, Vector3.UP), r.call(q.y, 0.472, 0.5, Vector3.UP), r.call(q.x, 0.472, 0.5, Vector3.UP))
		b.quad(r.call(q.x, 0.472, 0.5, in0), r.call(q.y, 0.472, 0.5, in1), r.call(q.y, 0.472, 0.43, in1), r.call(q.x, 0.472, 0.43, in0))
