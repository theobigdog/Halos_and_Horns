# The shapes the beach bar is put together from (beach_bar.gd), on top of the resort hotel's (resort_hotel_shapes.gd): beams, roof tiles that
# follow a hipped roof, bottles, glasses, horns and haloes, lines of writing. One bag of triangles for all that is solid, one for glasses.
extends RefCounted

const S = preload("res://scripts/resort_hotel_shapes.gd")
const SH = preload("res://scripts/resort_hotel_shaders.gd")
const BS = preload("res://scripts/beach_bar_shaders.gd")
const LT = preload("res://scripts/resort_hotel_letters.gd")
const UP := Vector3.UP


class B extends S.K:
	var gl := SurfaceTool.new()

	# A number from 0 to 1 that belongs to n.
	static func h(n: float) -> float:
		return absf(fmod(sin(n * 12.9898 + 4.1) * 43758.5453, 1.0))

	func _init() -> void:
		super()
		gl.begin(Mesh.PRIMITIVE_TRIANGLES)

	# A timber from a to b, w wide and hi high, its long edges chamfered. `up`: which way its height goes.
	func beam(a: Vector3, b: Vector3, w: float, hi: float, col: Color, solid := true, up := Vector3.UP, ch := 0.014, ends := 3) -> void:
		var t := (b - a).normalized()
		var side := up.cross(t).normalized()
		var u := t.cross(side)
		var x := w * 0.5
		var y := hi * 0.5
		var prof := [Vector2(-x + ch, -y), Vector2(x - ch, -y), Vector2(x, -y + ch), Vector2(x, y - ch), Vector2(x - ch, y), Vector2(-x + ch, y), Vector2(-x, y - ch), Vector2(-x, -y + ch)]
		var l := a.distance_to(b)
		var off := absf(fmod(sin(((a + b) * 0.5).dot(Vector3(12.9898, 78.233, 37.719))) * 43758.5453, 1.0))
		var u0 := off * 30.0
		var v := off * 7.0
		for k in 8:
			var p: Vector2 = prof[k]
			var q: Vector2 = prof[(k + 1) % 8]
			var e := q - p
			var pa := side * p.x + u * p.y
			var qa := side * q.x + u * q.y
			grp(s)
			quad(s, a + pa, b + pa, b + qa, a + qa, col, side * e.y - u * e.x, Vector2(u0, v), Vector2(u0 + l, v), Vector2(u0 + l, v + e.length()), Vector2(u0, v + e.length()))
			v += e.length()
		for i in 2:
			if ends & (1 << i) == 0:
				continue
			grp(s)
			var c := a if i == 0 else b
			for k in range(1, 7):
				var tr := []
				for n: int in [0, k, k + 1]:
					tr.append(c + side * prof[n].x + u * prof[n].y)
				tri(s, tr[0], tr[1], tr[2], col.darkened(0.12), -t if i == 0 else t, Vector2(u0, v + prof[0].x), Vector2(u0 + prof[k].y * 0.2, v + prof[k].x), Vector2(u0 + prof[k + 1].y * 0.2, v + prof[k + 1].x))
		if solid:
			box_shape((a + b) * 0.5, Vector3(w, hi, l), Basis(side, u, t))

	# The curved bracket in the corner between a post and the beam on it: `at` is that corner, `out` the way along the beam, r its reach.
	func brace(at: Vector3, out: Vector3, r: float, thick: float, col: Color) -> void:
		var poly := PackedVector2Array([Vector2(-0.01, 0.01), Vector2(r, 0.01)])
		for i in 9:
			var a := PI * 0.5 * i / 8.0
			poly.append(Vector2(r - sin(a) * (r - 0.05), -r + cos(a) * (r - 0.05)))
		poly.append(Vector2(-0.01, -r))
		var xf := Transform3D(Basis(out, Vector3.UP, out.cross(Vector3.UP)), at)
		m(SH.WOOD)
		plate(poly, xf, -thick * 0.5, thick * 0.5, col, col.darkened(0.1))
		var p := []
		for v: Vector2 in [Vector2.ZERO, Vector2(r, 0.0), Vector2(r, -0.05), Vector2(0.05, -r), Vector2(0.0, -r)]:
			for z: float in [-thick * 0.5, thick * 0.5]:
				p.append(xf * Vector3(v.x, v.y, z))
		hull(p)

	# ------------------------------------------------------------ roof tiles

	# One side of a hipped roof laid with half-round tiles: `along` its eave and `out` of the house, half its eave's length, the house's half
	# depth on that side. top: the height the tiles lie on at the eave. Returns how many tiles.
	func tiled(along: Vector3, out: Vector3, half: float, deep: float, top: float, slope: float, col: Color, seed: float) -> int:
		var ln := sqrt(1.0 + slope * slope)
		var nrm := (out * slope + Vector3.UP).normalized()
		var at := func(u: float, d: float, lift: float) -> Vector3:
			return along * u + out * (deep - d) + Vector3.UP * (top + slope * d) + nrm * lift
		var rows := roundi(half * 2.0 / 0.255)
		var wide := half * 2.0 / rows
		var course := 0.425 / ln
		var made := 0
		m(SH.TERRA)
		for i in rows:
			var u := -half + (i + 0.5) * wide
			var reach := func(x: float) -> float: return clampf(half - absf(x), 0.0, deep)
			var d := -0.1 + 0.03 * (h(i * 3.1 + seed) - 0.5)
			var first := true
			while d < float(reach.call(u)) - 0.09:
				var r := h(i * 17.3 + d * 91.7 + seed)
				var tint := col.lightened(0.16 * r) if r > 0.45 else col.darkened(0.26 * (0.45 - r) / 0.45)
				if h(r * 77.0 + seed) > 0.9:
					tint = tint.lerp(Color("#e9a56a"), 0.45)
				var low := []
				var high := []
				var skew := 0.0085 * (h(r * 31.0) - 0.5)
				var n := 6 if first else 4      # (the eave is seen from close by)
				for k in n + 1:
					var a := PI * k / n
					var c := -cos(a)
					var b := sin(a)
					low.append(at.call(u + c * 0.098 + skew, d, b * 0.082 + (0.034 if k > 0 and k < n else 0.0)))
					var ut := u + c * 0.08
					high.append(at.call(ut, minf(d + course + 0.05, maxf(float(reach.call(ut)), d + 0.01)), b * 0.07))
				grp(s)
				for k in n:
					quad(s, low[k], low[k + 1], high[k + 1], high[k], tint, nrm + along * ((k + 0.5) / n - 0.5) * 2.8)
				grp(s)
				var under := tint.darkened(0.5 if first else 0.22)
				for k in range(1, n):
					tri(s, low[0], low[k], low[k + 1], under, out - Vector3.UP * 0.4)
				if first:      # (seen from below, past the eave's board)
					grp(s)
					quad(s, low[0], low[n], high[n], high[0], under, -nrm)
				if float(reach.call(u)) - d < 0.16:      # (a stub beside a hip: its upper end shows from uphill)
					grp(s)
					for k in range(1, n):
						tri(s, high[0], high[k], high[k + 1], under, Vector3.UP * 0.4 - out)
				first = false
				made += 1
				d += course
		return made

	# The bigger tiles along a hip or the ridge, from low to high; up is the way the roof looks there.
	func capped(from: Vector3, to: Vector3, up: Vector3, r: float, col: Color, seed: float, foot := true) -> void:
		var t := (to - from).normalized()
		var side := up.cross(t).normalized()
		var u := t.cross(side)
		var n := roundi(from.distance_to(to) / 0.4)
		var l := from.distance_to(to) / n
		m(SH.TERRA)
		# the mortar they lie in: without it you look under a cap and out through its other side
		var bed := col.darkened(0.4)
		var w := side * r * 0.66
		var a0 := from + t * (0.28 if foot else 0.02)      # (at an eave: behind the corner of its board)
		for sg: float in [-1.0, 1.0]:
			grp(s)
			quad(s, a0 + w * sg - u * 0.125, to + w * sg - u * 0.125, to + w * sg + u * 0.05, a0 + w * sg + u * 0.05, bed, side * sg)
		if foot:
			grp(s)
			quad(s, a0 - w - u * 0.125, a0 + w - u * 0.125, a0 + w + u * 0.05, a0 - w + u * 0.05, bed, -t)
		for i in n:
			var rr := h(i * 5.7 + seed)
			var tint := col.lightened(0.14 * rr) if rr > 0.4 else col.darkened(0.16 * rr)
			var a := from + t * (i * l - (0.05 if i == 0 else 0.0))
			var b := from + t * ((i + 1) * l + 0.04)
			var low := []
			var high := []
			for k in 7:
				var an := deg_to_rad(-12.0 + 204.0 * k / 6.0)
				var c := -cos(an)
				var sn := sin(an)
				low.append(a + side * c * r + u * (sn * r * 0.92 + 0.03))
				high.append(b + side * c * r * 0.86 + u * sn * r * 0.78)
			grp(s)
			for k in 6:
				quad(s, low[k], low[k + 1], high[k + 1], high[k], tint, side * -cos(deg_to_rad(-12.0 + 204.0 * (k + 0.5) / 6.0)) + u * sin(deg_to_rad(-12.0 + 204.0 * (k + 0.5) / 6.0)))
			grp(s)
			for k in range(1, 6):
				tri(s, low[0], low[k], low[k + 1], tint.darkened(0.45 if i == 0 else 0.2), -t)
			if i == 0 and foot:      # (its lowest end stands free over the eave)
				grp(s)
				quad(s, low[0], low[6], high[6], high[0], tint.darkened(0.45), -u)

	# ------------------------------------------------------------ bottles and glasses

	const BOTTLES := [
		[[0.036, 0.0, 0.0], [0.039, 0.008, 0.05], [0.039, 0.175, 1.0], [0.031, 0.2, 1.2], [0.0145, 0.222, 1.4], [0.0135, 0.285, 2.0]],
		[[0.041, 0.0, 0.0], [0.043, 0.008, 0.06], [0.043, 0.13, 1.0], [0.035, 0.165, 1.2], [0.018, 0.215, 1.5], [0.0135, 0.29, 2.0]],
		[[0.05, 0.0, 0.0], [0.054, 0.012, 0.1], [0.054, 0.11, 1.0], [0.044, 0.138, 1.2], [0.018, 0.156, 1.4], [0.015, 0.21, 2.0]],
		[[0.027, 0.0, 0.0], [0.029, 0.01, 0.04], [0.031, 0.235, 1.0], [0.022, 0.262, 1.3], [0.012, 0.28, 1.5], [0.0115, 0.325, 2.0]],
		[[0.032, 0.0, 0.0], [0.053, 0.026, 0.25], [0.058, 0.06, 0.6], [0.048, 0.1, 1.0], [0.017, 0.128, 1.4], [0.0135, 0.19, 2.0]],
		[[0.043, 0.0, 0.0], [0.046, 0.01, 0.06], [0.036, 0.075, 0.5], [0.045, 0.14, 1.0], [0.03, 0.172, 1.2], [0.0145, 0.24, 2.0]],
	]

	# kind: one of BOTTLES; label: BS.BOTTLE's; top: 0 cork, 1 cap, 2 horns, 3 a halo.
	func bottle(at: Vector3, kind: int, col: Color, label: int, top: int, cap: Color, big := 1.0) -> void:
		var prof: Array = BOTTLES[kind]
		var n := 9
		m(BS.BOTTLE, label)
		grp(s)
		var ring := func(i: int, j: int) -> Vector3:
			var a := TAU * j / n
			return at + Vector3(cos(a) * float(prof[i][0]), float(prof[i][1]), sin(a) * float(prof[i][0])) * big
		for i in prof.size() - 1:
			for j in n:
				var am := TAU * (j + 0.5) / n
				var u0 := float(j) / n
				var u1 := float(j + 1) / n
				quad(s, ring.call(i, j), ring.call(i, j + 1), ring.call(i + 1, j + 1), ring.call(i + 1, j), col, Vector3(cos(am), 0.0, sin(am)),
						Vector2(u0, prof[i][2]), Vector2(u1, prof[i][2]), Vector2(u1, prof[i + 1][2]), Vector2(u0, prof[i + 1][2]))
		var r: float = float(prof[-1][0]) * big
		var y := at + UP * float(prof[-1][1]) * big
		m(SH.WOOD if top == 0 else SH.PAINT if top == 2 else SH.GILT)
		lathe(s, [[r + 0.0035, -0.014 if top == 0 else -0.03, cap], [r + 0.004, 0.016 if top == 0 else 0.006], [0.0, 0.021 if top == 0 else 0.011]], n, y)
		if top == 2:
			for sg: float in [-1.0, 1.0]:
				taper([y + Vector3(sg * 0.006, 0.002, 0.0), y + Vector3(sg * 0.026, 0.016, 0.0), y + Vector3(sg * 0.028, 0.036, 0.0), y + Vector3(sg * 0.02, 0.05, 0.0)], [0.008, 0.007, 0.0045, 0.0], cap, 5)
		elif top == 3:
			torus(s, y + UP * 0.035, Vector3(0.15, 1.0, 0.1), 0.026, 0.0045, cap, 12, 4)

	# A stemmed glass, foot at `at`; way -1: hung upside down. kind 0 wine, 1 a wide coupe, 2 a cone.
	func stem(at: Vector3, kind: int, way: float, col: Color, big := 1.0) -> void:
		var out: Array = [[[0.038, 0.0], [0.036, 0.004], [0.005, 0.012], [0.004, 0.085], [0.024, 0.1], [0.04, 0.135], [0.033, 0.2]],
				[[0.038, 0.0], [0.036, 0.004], [0.005, 0.012], [0.004, 0.1], [0.032, 0.116], [0.053, 0.14], [0.055, 0.165]],
				[[0.038, 0.0], [0.036, 0.004], [0.005, 0.012], [0.004, 0.1], [0.03, 0.128], [0.058, 0.172]]][kind]
		var prof := [[0.0, 0.0, col]]
		for p: Array in out:
			prof.append([float(p[0]) * big, float(p[1]) * big])
		for i in range(out.size() - 1, out.size() - 3, -1):
			prof.append([(float(out[i][0]) - 0.0025) * big, (float(out[i][1]) + (0.0 if i == out.size() - 1 else 0.003)) * big])
		prof.append([0.0, (float(out[3][1]) + 0.012) * big])
		lathe(gl, prof, 8, at, Callable(), Basis() if way > 0.0 else Basis(Vector3.RIGHT, PI))

	# ------------------------------------------------------------ flowers

	# A box of geraniums `l` long, xf its bottom's middle at the back, z out.
	func planter(xf: Transform3D, l: float, box: Color, green: Color, blooms: Array, seed: float) -> void:
		m(SH.WOOD)
		board(s, xf * Vector3(0.0, 0.1, 0.1), Vector3(l, 0.2, 0.2), box, xf.basis, 0.015)
		board(s, xf * Vector3(0.0, 0.195, 0.1), Vector3(l + 0.04, 0.035, 0.24), box.lightened(0.12), xf.basis, 0.01)
		grp(s)
		var hl := l * 0.5 - 0.02
		quad(s, xf * Vector3(-hl, 0.218, 0.02), xf * Vector3(hl, 0.218, 0.02), xf * Vector3(hl, 0.218, 0.18), xf * Vector3(-hl, 0.218, 0.18), Color("#4b3326"), xf.basis.y)      # (earth)
		box_shape(xf * Vector3(0.0, 0.14, 0.1), Vector3(l, 0.28, 0.22), xf.basis)
		var n := roundi(l / 0.22)
		for i in n:
			var o := Vector3(((i + 0.5) / n - 0.5) * (l - 0.08), 0.2, 0.1 + 0.05 * (h(i + seed) - 0.5))
			m(SH.LEAF)
			for q in 7:
				var a := q * 2.4 + i * 1.7 + seed
				var up := 0.35 + 0.45 * h(q * 3.0 + i)
				var d := Vector3(cos(a), up, sin(a) * 0.85).normalized()
				var side := d.cross(Vector3.UP).normalized()
				var over := side.cross(d)
				var ln := 0.15 + 0.05 * h(q * 5.0 + i * 2.0)
				var root := o + Vector3(0.0, 0.01 * q, 0.0)
				var tip := root + d * ln - Vector3.UP * 0.02
				var wd := ln * 0.42
				var l1 := root + d * ln * 0.55 + side * wd + over * 0.03
				var r1 := root + d * ln * 0.55 - side * wd + over * 0.03
				var tint := green.lightened(0.22 * h(q + i * 9.0))
				for e: Vector3 in [l1, r1]:      # (folded down the middle; the same two faces again for its underside)
					grp(s)
					tri(s, xf * root, xf * e, xf * tip, tint, xf.basis * over)
					grp(s)
					tri(s, xf * root, xf * e, xf * tip, tint.darkened(0.3), xf.basis * -over)
			m(SH.PAINT)
			for q in 2:
				var c := o + Vector3((h(i * 4.0 + q) - 0.5) * 0.15, 0.13 + 0.05 * h(i * 6.0 + q * 3.0), (0.07 if q == 0 else -0.03) + 0.03 * h(i + q * 8.0))
				_bloom(xf * c, (xf.basis * Vector3(h(i + q * 2.0) - 0.5, 0.75, 0.55)).normalized(), 0.05 + 0.014 * h(i * 3.0 + q), blooms[int(h(i * 2.0 + q * 5.0 + seed) * 4.99)], i + q * 0.5)

	# Five petals round an eye, looking along `n`.
	func _bloom(c: Vector3, n: Vector3, r: float, col: Color, turn: float) -> void:
		var x := n.cross(Vector3.RIGHT if absf(n.x) < 0.8 else Vector3.UP).normalized()
		var y := n.cross(x)
		for i in 5:
			var a := TAU * i / 5.0 + turn
			var d := x * cos(a) + y * sin(a)
			var w := (y * cos(a) - x * sin(a)) * r * 0.62
			var tip := c + d * r * 1.1 + n * r * 0.12
			var l1 := c + d * r * 0.72 + w + n * r * 0.3
			var r1 := c + d * r * 0.72 - w + n * r * 0.3
			var tint := col.lightened(0.1 * (i % 2))
			for e: Array in [[l1, 1.0], [r1, 1.0]]:
				grp(s)
				tri(s, c, e[0], tip, tint, n)
				grp(s)
				tri(s, c, e[0], tip, tint.darkened(0.25), -n)
		var o := c + n * r * 0.42
		for i in 5:
			grp(s)
			var a := TAU * i / 5.0
			var b := TAU * (i + 1) / 5.0
			tri(s, o, c + (x * cos(a) + y * sin(a)) * r * 0.3 + n * r * 0.1, c + (x * cos(b) + y * sin(b)) * r * 0.3 + n * r * 0.1, Color("#f3b53a"), n)

	# ------------------------------------------------------------ heaven and hell

	func halo(c: Vector3, axis: Vector3, big: float, r: float, col: Color, nb := 22) -> void:
		m(SH.GILT)
		torus(s, c, axis, big, r, col, nb, 6)

	# A halo seen from the front, lying flat before a board: xf its middle, rx and ry its half width and height.
	func ring(xf: Transform3D, rx: float, ry: float, r: float, col: Color) -> void:
		m(SH.GILT)
		var p := []
		for i in 20:
			var a := TAU * i / 20.0
			p.append(xf * Vector3(cos(a) * rx, sin(a) * ry, 0.012 * -sin(a)))
		tube(s, p, r, col, 5, false, true)

	# A pair of horns, xf at the middle between their roots: x to the sides, y up. `size`: how high they stand.
	func horns(xf: Transform3D, size: float, col: Color, apart := 0.3, n := 8) -> void:
		m(SH.HORN)
		for sg: float in [-1.0, 1.0]:
			var path := []
			for e: Array in [[0.0, -0.04, 0.0], [0.26, 0.1, 0.03], [0.44, 0.34, 0.05], [0.44, 0.62, 0.05], [0.34, 0.84, 0.03], [0.2, 1.0, 0.0]]:
				path.append(xf * (Vector3(sg * (apart + float(e[0])), e[1], e[2]) * size))
			taper(path, [0.15 * size, 0.14 * size, 0.115 * size, 0.08 * size, 0.04 * size, 0.0], col, n)

	# ------------------------------------------------------------ writing

	static func wide(text: String, tall: float, r: float, gap: float) -> float:
		var w := -gap
		for ch in text:
			w += (0.42 if ch == " " else float(LT.W[ch]) + r * 2.0) + gap
		return w * tall / (1.0 + r * 2.0)

	# A line of paint or chalk: xf at its foot, align -1 left end, 0 middle, 1 right end.
	func say(text: String, xf: Transform3D, tall: float, col: Color, align := 0.0, r := 0.085, gap := 0.16) -> void:
		var w := wide(text, tall, r, gap)
		words(text, xf * Transform3D(Basis(), Vector3(-align * w * 0.5, 0.0, 0.0)), tall, r, 0.005, col, null, gap, false, 13.0)

	# A stroke of chalk between two points of xf's plane.
	func stroke(xf: Transform3D, a: Vector2, b: Vector2, w: float, col: Color) -> void:
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x) * w * 0.5
		plate(PackedVector2Array([a - n, a - d * w * 0.4, a + n, b + n * 0.8, b + d * w * 0.4, b - n * 0.8]), xf, 0.0, 0.005, col, col, false)
