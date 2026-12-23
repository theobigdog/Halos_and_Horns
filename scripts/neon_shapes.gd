# What the neon (neon_signs.gd) is drawn with: an alphabet of our own (capitals, and a joined-up script), the little pictures, and the pen
# that bends the tubes, cuts the sheet metal and screws in the bulbs.
# Everything is drawn flat: u to the right, v up, in metres; w is how far a thing stands off its board. The pen's frame `f` lays that
# flat drawing onto the piece, so a sign with two sides is the same drawing laid twice, never mirrored.
extends RefCounted

# Capitals one unit tall: [width, [stroke, ...]]; a stroke: [closed, how round its corners are, [[u, v, own roundness?], ...]]
const ABC := {
	"A": [0.68, [[false, 0.0, [[0, 0], [0.34, 1, 0.12], [0.68, 0]]], [false, 0.0, [[0.19, 0.3], [0.49, 0.3]]]]],
	"B": [0.6, [[true, 0.06, [[0, 0, 0.1], [0, 1, 0.1], [0.55, 1, 0.23], [0.55, 0.56, 0.2], [0.3, 0.535, 0.02], [0.6, 0.51, 0.22], [0.6, 0, 0.24]]]]],
	"C": [0.6, [[false, 0.3, [[0.6, 0.74], [0.6, 1], [0, 1], [0, 0], [0.6, 0], [0.6, 0.26]]]]],
	"D": [0.62, [[true, 0.0, [[0, 0, 0.08], [0, 1, 0.08], [0.62, 1, 0.42], [0.62, 0, 0.42]]]]],
	"E": [0.5, [[false, 0.12, [[0.5, 1], [0, 1], [0, 0], [0.5, 0]]], [false, 0.0, [[0.09, 0.52], [0.44, 0.52]]]]],
	"F": [0.5, [[false, 0.12, [[0.5, 1], [0, 1], [0, 0]]], [false, 0.0, [[0.09, 0.52], [0.42, 0.52]]]]],
	"G": [0.62, [[false, 0.3, [[0.6, 0.76], [0.6, 1], [0, 1], [0, 0], [0.62, 0], [0.62, 0.45, 0.04], [0.35, 0.45]]]]],
	"H": [0.58, [[false, 0.0, [[0, 0], [0, 1]]], [false, 0.0, [[0.09, 0.5], [0.49, 0.5]]], [false, 0.0, [[0.58, 1], [0.58, 0]]]]],
	"I": [0.04, [[false, 0.0, [[0.02, 0], [0.02, 1]]]]],
	"J": [0.5, [[false, 0.25, [[0.5, 1], [0.5, 0], [0, 0], [0, 0.26]]]]],
	"K": [0.58, [[false, 0.0, [[0, 0], [0, 1]]], [false, 0.07, [[0.56, 1], [0.09, 0.5], [0.58, 0]]]]],
	"L": [0.5, [[false, 0.12, [[0, 1], [0, 0], [0.5, 0]]]]],
	"M": [0.8, [[false, 0.08, [[0, 0], [0, 1], [0.4, 0.34], [0.8, 1], [0.8, 0]]]]],
	"N": [0.62, [[false, 0.07, [[0, 0], [0, 1], [0.62, 0], [0.62, 1]]]]],
	"O": [0.66, [[true, 0.33, [[0, 0], [0, 1], [0.66, 1], [0.66, 0]]]]],
	"P": [0.56, [[false, 0.1, [[0, 0], [0, 1], [0.56, 1, 0.27], [0.56, 0.44, 0.27], [0.09, 0.44]]]]],
	"Q": [0.66, [[true, 0.33, [[0, 0], [0, 1], [0.66, 1], [0.66, 0]]], [false, 0.0, [[0.4, 0.26], [0.7, -0.06]]]]],
	"R": [0.6, [[false, 0.1, [[0, 0], [0, 1], [0.56, 1, 0.26], [0.56, 0.47, 0.26], [0.09, 0.47]]], [false, 0.0, [[0.34, 0.39], [0.6, 0]]]]],
	"S": [0.58, [[false, 0.25, [[0.54, 0.77], [0.54, 1], [0, 1], [0, 0.52, 0.23], [0.58, 0.52, 0.23], [0.58, 0], [0, 0], [0, 0.23]]]]],
	"T": [0.62, [[false, 0.0, [[0, 1], [0.62, 1]]], [false, 0.0, [[0.31, 0.92], [0.31, 0]]]]],
	"U": [0.6, [[false, 0.3, [[0, 1], [0, 0], [0.6, 0], [0.6, 1]]]]],
	"V": [0.64, [[false, 0.1, [[0, 1], [0.32, 0], [0.64, 1]]]]],
	"W": [0.92, [[false, 0.07, [[0, 1], [0.23, 0], [0.46, 0.7], [0.69, 0], [0.92, 1]]]]],
	"X": [0.62, [[false, 0.09, [[0, 1], [0.27, 0.5], [0, 0]]], [false, 0.09, [[0.62, 1], [0.35, 0.5], [0.62, 0]]]]],
	"Y": [0.62, [[false, 0.09, [[0, 1], [0.31, 0.46], [0.62, 1]]], [false, 0.0, [[0.31, 0.38], [0.31, 0]]]]],
	"Z": [0.56, [[false, 0.06, [[0, 1], [0.56, 1], [0, 0], [0.56, 0]]]]],
	"&": [0.68, [[false, 0.16, [[0.68, 0], [0.13, 0.7, 0.1], [0.13, 1], [0.47, 1], [0.47, 0.66], [0, 0.42], [0, 0], [0.5, 0], [0.66, 0.42]]]]],
	"?": [0.5, [[false, 0.24, [[0, 0.76], [0, 1], [0.5, 1], [0.5, 0.55], [0.25, 0.5, 0.1], [0.25, 0.24]]], [true, 0.05, [[0.2, 0], [0.2, 0.1], [0.3, 0.1], [0.3, 0]]]]],
	"!": [0.1, [[false, 0.0, [[0.05, 1], [0.05, 0.26]]], [true, 0.05, [[0, 0], [0, 0.1], [0.1, 0.1], [0.1, 0]]]]],
	"'": [0.04, [[false, 0.0, [[0.02, 1.02], [0.02, 0.8]]]]],
	"-": [0.3, [[false, 0.0, [[0, 0.5], [0.3, 0.5]]]]],
	" ": [0.34, []]}

# The script, small letters half a unit tall, upright here (script() slants it): [advance, starts a tube of its own?, ends high?, points, more
# strokes]. One letter's points run on into the next one's, as a real script tube does.
const SCRIPT := {
	"a": [0.62, true, false, [[0.42, 0.40], [0.27, 0.50], [0.09, 0.34], [0.09, 0.09], [0.24, 0.0], [0.38, 0.16], [0.44, 0.47], [0.44, 0.14], [0.52, 0.0], [0.62, 0.07]], []],
	"e": [0.46, false, false, [[0.0, 0.05], [0.2, 0.17], [0.36, 0.34], [0.27, 0.5], [0.1, 0.38], [0.08, 0.14], [0.2, 0.0], [0.36, 0.02], [0.46, 0.09]], []],
	"g": [0.6, true, false, [[0.42, 0.40], [0.27, 0.50], [0.09, 0.34], [0.09, 0.09], [0.24, 0.0], [0.38, 0.16], [0.44, 0.47], [0.43, 0.0], [0.36, -0.32], [0.2, -0.4], [0.13, -0.26], [0.32, -0.07], [0.6, 0.09]], []],
	"h": [0.62, false, false, [[0.0, 0.05], [0.2, 0.42], [0.33, 0.84], [0.25, 1.0], [0.16, 0.84], [0.13, 0.4], [0.12, 0.0], [0.15, 0.16], [0.27, 0.43], [0.4, 0.46], [0.43, 0.3], [0.43, 0.1], [0.51, 0.0], [0.62, 0.07]], []],
	"i": [0.38, false, false, [[0.0, 0.05], [0.09, 0.28], [0.15, 0.5], [0.16, 0.14], [0.25, 0.0], [0.38, 0.07]], [[0.19, 0.7]]],
	"l": [0.36, false, false, [[0.0, 0.05], [0.2, 0.42], [0.33, 0.84], [0.25, 1.0], [0.15, 0.84], [0.14, 0.3], [0.21, 0.02], [0.36, 0.07]], []],
	"m": [0.94, false, false, [[0.0, 0.05], [0.07, 0.3], [0.14, 0.49], [0.17, 0.36], [0.16, 0.0], [0.2, 0.2], [0.31, 0.46], [0.42, 0.42], [0.43, 0.0], [0.47, 0.2], [0.58, 0.46], [0.7, 0.44], [0.73, 0.28], [0.73, 0.1], [0.82, 0.0], [0.94, 0.07]], []],
	"n": [0.66, false, false, [[0.0, 0.05], [0.07, 0.3], [0.14, 0.49], [0.17, 0.36], [0.16, 0.0], [0.2, 0.2], [0.31, 0.46], [0.43, 0.44], [0.46, 0.28], [0.46, 0.1], [0.54, 0.0], [0.66, 0.07]], []],
	"o": [0.62, true, true, [[0.3, 0.5], [0.1, 0.36], [0.08, 0.12], [0.23, 0.0], [0.41, 0.13], [0.41, 0.38], [0.28, 0.5], [0.3, 0.38], [0.46, 0.36], [0.62, 0.44]], []],
	"p": [0.6, false, false, [[0.0, 0.05], [0.09, 0.3], [0.16, 0.5], [0.15, 0.1], [0.12, -0.4], [0.17, 0.1], [0.24, 0.42], [0.39, 0.48], [0.47, 0.3], [0.4, 0.05], [0.24, 0.03]], []],
	"r": [0.5, false, false, [[0.0, 0.05], [0.08, 0.32], [0.13, 0.57], [0.19, 0.46], [0.32, 0.45], [0.33, 0.3], [0.32, 0.1], [0.4, 0.0], [0.5, 0.07]], []],
	"s": [0.42, false, false, [[0.0, 0.05], [0.13, 0.28], [0.24, 0.54], [0.28, 0.34], [0.35, 0.13], [0.24, 0.0], [0.09, 0.04]], []],
	"t": [0.42, false, false, [[0.0, 0.05], [0.11, 0.36], [0.19, 0.9], [0.17, 0.4], [0.18, 0.1], [0.28, 0.0], [0.42, 0.07]], [[0.02, 0.6, 0.38, 0.63]]],
	"w": [0.8, false, true, [[0.0, 0.05], [0.07, 0.3], [0.12, 0.5], [0.13, 0.13], [0.24, 0.0], [0.35, 0.14], [0.39, 0.46], [0.41, 0.13], [0.52, 0.0], [0.62, 0.14], [0.64, 0.48], [0.7, 0.39], [0.8, 0.44]], []],
	"y": [0.6, false, false, [[0.0, 0.05], [0.08, 0.3], [0.13, 0.5], [0.15, 0.15], [0.26, 0.02], [0.38, 0.16], [0.43, 0.5], [0.42, 0.0], [0.35, -0.32], [0.2, -0.4], [0.13, -0.26], [0.32, -0.07], [0.6, 0.09]], []],
	"H": [0.8, true, false, [[0.72, 0.98], [0.62, 0.78], [0.56, 0.4], [0.56, 0.1], [0.66, 0.0], [0.8, 0.07]], [[0.0, 0.84, 0.12, 0.98, 0.21, 0.8, 0.17, 0.3, 0.06, 0.02, -0.06, 0.08], [0.1, 0.47, 0.35, 0.44, 0.62, 0.54]]],
	"P": [0.62, true, false, [[0.12, -0.02], [0.19, 0.4], [0.24, 0.86]], [[-0.02, 0.76, 0.12, 0.96, 0.38, 1.02, 0.6, 0.84, 0.54, 0.58, 0.32, 0.47]]],
	"S": [0.56, true, false, [[0.56, 0.82], [0.42, 0.99], [0.2, 0.92], [0.18, 0.68], [0.4, 0.46], [0.46, 0.2], [0.28, 0.0], [0.04, 0.08], [0.02, 0.24]], []],
	" ": [0.3, true, false, [], []]}


# ---------------------------------------------------------------- lines on the flat

# Corners rounded: pts [[u, v, own radius?], ...]
static func fillet(pts: Array, closed := false, r0 := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n:
		var p := Vector2(pts[i][0], pts[i][1])
		if not closed and (i == 0 or i == n - 1):
			out.append(p)
			continue
		var r: float = pts[i][2] if pts[i].size() > 2 else r0
		var a := Vector2(pts[(i + n - 1) % n][0], pts[(i + n - 1) % n][1]) - p
		var b := Vector2(pts[(i + 1) % n][0], pts[(i + 1) % n][1]) - p
		var half := absf(a.angle_to(b)) * 0.5
		if r < 0.001 or half > PI * 0.5 - 0.02:
			out.append(p)
			continue
		var la := a.length() * (0.98 if not closed and i == 1 else 0.5)
		var lb := b.length() * (0.98 if not closed and i == n - 2 else 0.5)
		var t := minf(r / tan(half), minf(la, lb))
		r = t * tan(half)
		var c := p + (a.normalized() + b.normalized()).normalized() * r / sin(half)
		var s := p + a.normalized() * t - c
		var sweep := s.angle_to(p + b.normalized() * t - c)
		var m := maxi(1, ceili(absf(sweep) / 0.2))
		for j in m + 1:
			out.append(c + s.rotated(sweep * j / m))
	return clean(out, closed)


static func clean(pts: PackedVector2Array, closed := false) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		if out.is_empty() or out[-1].distance_to(p) > 0.0004:
			out.append(p)
	if closed and out.size() > 2 and out[0].distance_to(out[-1]) < 0.0004:
		out.remove_at(out.size() - 1)
	return out


static func arc(c: Vector2, r, a0: float, a1: float, tilt := 0.0, step := 0.16) -> PackedVector2Array:   # r a number or a Vector2 (an ellipse); degrees
	var rr: Vector2 = r if r is Vector2 else Vector2(r, r)
	var n := maxi(3, ceili(absf(deg_to_rad(a1 - a0)) / step))
	var whole := absf(a1 - a0) > 359.9
	var out := PackedVector2Array()
	for i in (n if whole else n + 1):
		var a := deg_to_rad(lerpf(a0, a1, float(i) / n))
		out.append(c + (Vector2(cos(a), sin(a)) * rr).rotated(deg_to_rad(tilt)))
	return out


# A smooth line through pts ([u, v], ...), its nearly straight steps left out.
static func spline(pts: Array, closed := false, steps := 5, bend := 0.27) -> PackedVector2Array:
	var p := PackedVector2Array()
	for q in pts:
		p.append(q if q is Vector2 else Vector2(q[0], q[1]))
	var n := p.size()
	var full := PackedVector2Array()
	for i in (n if closed else n - 1):
		var a := p[(i + n - 1) % n] if closed or i > 0 else p[0] * 2.0 - p[1]
		var b := p[i]
		var c := p[(i + 1) % n]
		var d := p[(i + 2) % n] if closed or i < n - 2 else p[n - 1] * 2.0 - p[n - 2]
		# (tangents no longer than the stretch itself, so short stretches beside long ones do not loop)
		var l := b.distance_to(c)
		var m0 := (c - a) * minf(0.5, l / maxf(a.distance_to(c), 0.0001))
		var m1 := (d - b) * minf(0.5, l / maxf(b.distance_to(d), 0.0001))
		for s in steps:
			var t := float(s) / steps
			var t2 := t * t
			var t3 := t2 * t
			full.append(b * (2 * t3 - 3 * t2 + 1) + m0 * (t3 - 2 * t2 + t) + c * (-2 * t3 + 3 * t2) + m1 * (t3 - t2))
	if not closed:
		full.append(p[n - 1])
	var out := PackedVector2Array([full[0]])
	var last := (full[1] - full[0]).angle()
	for i in range(1, full.size() - (0 if closed else 1)):
		var next := (full[(i + 1) % full.size()] - full[i]).angle()
		if absf(angle_difference(last, next)) > bend * 0.75:
			out.append(full[i])
			last = next
	if not closed:
		out.append(full[-1])
	return clean(out, closed)


static func bez(a: Vector2, b: Vector2, c: Vector2, n := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		out.append(a.lerp(b, t).lerp(b.lerp(c, t), t))
	return out


static func rrect(u0: float, v0: float, u1: float, v1: float, r: float) -> PackedVector2Array:
	return fillet([[u0, v0], [u0, v1], [u1, v1], [u1, v0]], true, r)


# Points that stand less than `off` from the straight line between their neighbors, left out.
static func thinned(p: PackedVector2Array, off: float, closed := false) -> PackedVector2Array:
	if p.size() < 4:
		return p
	if closed:
		var h := p.size() / 2
		var q := p.slice(h)
		q.append(p[0])
		var a := thinned(p.slice(0, h + 1), off)
		var b := thinned(q, off)
		a.append_array(b.slice(1, b.size() - 1))
		return a
	var out := PackedVector2Array([p[0]])
	var i := 0
	while i < p.size() - 1:   # (as far as one straight step will do)
		var j := i + 1
		while j + 1 < p.size():
			var ok := true
			var d := p[j + 1] - p[i]
			var l := d.length()
			if l < 0.0001:
				break
			for k in range(i + 1, j + 1):
				if absf(d.cross(p[k] - p[i])) / l > off:
					ok = false
					break
			if not ok or absf(angle_difference((p[i + 1] - p[i]).angle(), (p[j + 1] - p[j]).angle())) > 0.78:
				break
			j += 1
		out.append(p[j])
		i = j
	return out


static func moved(p: PackedVector2Array, t: Transform2D) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in p:
		out.append(t * q)
	return out


static func length(p: PackedVector2Array, closed := false) -> float:
	var l := 0.0
	for i in p.size() - 1:
		l += p[i].distance_to(p[i + 1])
	return l + (p[-1].distance_to(p[0]) if closed else 0.0)


# The stretch of a line between two lengths along it.
static func stretch(p: PackedVector2Array, a: float, b: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var l := 0.0
	for i in p.size() - 1:
		var d := p[i].distance_to(p[i + 1])
		if d < 0.00001:
			continue
		if out.is_empty() and l + d > a:
			out.append(p[i].lerp(p[i + 1], (a - l) / d))
		if l + d >= b:
			out.append(p[i].lerp(p[i + 1], (b - l) / d))
			return clean(out)
		if not out.is_empty():
			out.append(p[i + 1])
		l += d
	return clean(out)


static func point_at(p: PackedVector2Array, a: float) -> Array:   # [place, direction]
	for i in p.size() - 1:
		var d := p[i].distance_to(p[i + 1])
		if a <= d or i == p.size() - 2:
			return [p[i].lerp(p[i + 1], clampf(a / maxf(d, 0.00001), 0.0, 1.0)), (p[i + 1] - p[i]).normalized()]
		a -= d
	return [p[0], Vector2.RIGHT]


# A loop opened at its lowest point (where a bender doubles the tube back): a gap that long.
static func opened(p: PackedVector2Array, gap: float) -> PackedVector2Array:
	var lo := 0
	var n := p.size()
	for i in n:   # (the middle of the lowest side, not its corner)
		if p[i].y + p[(i + 1) % n].y < p[lo].y + p[(lo + 1) % n].y - 0.0001:
			lo = i
	var q := PackedVector2Array([p[lo].lerp(p[(lo + 1) % n], 0.5)])
	for i in n:
		q.append(p[(lo + 1 + i) % n])
	q.append(q[0])
	return stretch(q, gap * 0.5, length(q) - gap * 0.5)


# A word in capitals: [its width in letter heights, [[letter's points, closed], ...] with its foot on v = 0 and its left end on u = 0]
static func caps(text: String, gap := 0.2, wide := 1.0) -> Array:
	var u := 0.0
	var out := []
	for i in text.length():
		var g: Array = ABC[text[i]]
		for s: Array in g[1]:
			var pts := []
			for q: Array in s[2]:
				var e := [float(q[0]) * wide + u, float(q[1])]
				if q.size() > 2:
					e.append(q[2])
				pts.append(e)
			out.append([fillet(pts, s[0], s[1]), s[0]])
		u += float(g[0]) * wide + (gap if i < text.length() - 1 else 0.0)
	return [u, out]


# A word in script, likewise (small letters half a unit tall).
static func script(text: String, slant := 0.22) -> Array:
	var u := 0.0
	var out := []
	var run := []
	var extra := []
	var high := false
	for i in text.length():
		var g: Array = SCRIPT[text[i]]
		if g[1] and not run.is_empty():
			out.append([spline(run), false])
			run = []
		for j in g[3].size():
			if j == 0 and not run.is_empty():
				continue   # (the last letter's end is this one's beginning)
			if high and j == 1 and not run.is_empty():
				continue
			run.append([g[3][j][0] + u, g[3][j][1]])
		for e: Array in g[4]:
			if e.size() == 2:
				extra.append([arc(Vector2(e[0] + u, e[1]), 0.045, 0, 360, 0.0, 0.9), true])
			else:
				var p := []
				for j in e.size() / 2:
					p.append([e[j * 2] + u, e[j * 2 + 1]])
				extra.append([spline(p), false])
		if text[i] in ["p", "s", "P", "S"] and not run.is_empty():   # (these end their tube)
			out.append([spline(run), false])
			run = []
		high = g[2]
		u += g[0]
	if not run.is_empty():
		out.append([spline(run), false])
	out.append_array(extra)
	for s: Array in out:
		s[0] = moved(s[0], Transform2D(Vector2(1, 0), Vector2(slant, 1), Vector2.ZERO))
	return [u, out]


# ---------------------------------------------------------------- the pen

class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()

	func add(p: Vector3, nn: Vector3, col: Color, a: Vector2, b: Vector2) -> int:
		v.append(p)
		n.append(nn)
		c.append(col)
		uv.append(a)
		uv2.append(b)
		return v.size() - 1

	func quad(a: int, b: int, cc: int, d: int) -> void:   # clockwise, seen from in front
		ix.append_array([a, b, cc, a, cc, d])

	func arrays() -> Array:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_INDEX] = ix
		return arr


const STEADY := Vector4(0, 1, 0, 1)
const PAINT := 0.0
const STEEL := 1.0
const BLACKED := 2.0
const CLEAN := 3.0
const LETTER := 4.0
const SOOT := Color(0.035, 0.035, 0.045)
const POST := Color(0.62, 0.68, 0.68)
const SELF := preload("res://scripts/neon_shapes.gd")


class Pen:
	var f := Transform3D.IDENTITY          # the drawing's plane (its board's front face) in the piece
	var t := Transform2D.IDENTITY          # the picture being drawn, in the drawing
	var metal := Buf.new()
	var glass := Buf.new()
	var groups := []
	var r := 0.0105                        # the tubes' radius
	var up := 0.05                         # how far off the board they run
	var lift := 0.0                        # (and the one being drawn, more: tubes that cross)
	var sides := 6
	var fine := 0.21                       # how far a bend may stand off its true curve, in radii
	var cups := true                       # porcelain cups where tubes go in (without: a plain black boot, fewer triangles)
	var into := 1.0                        # which way the wall is in this drawing (the blade): +1 right, -1 left
	var shift := 0.0                       # the drawing's place in the light picture (a second side of its own)
	var coat := 0.004                      # how far off the board the next paint lies (more over a painted patch)
	var weight := 1.0                      # how much of the tubes' light the metal drawn now takes
	var trace := []                        # what the light picture is painted from: [line, closed, group, strength]
	var tracing := true
	var tag := ""                          # (tools only)

	func group(col: Color, anim := Vector4(0, 1, 0, 1)) -> int:
		for i in groups.size():
			if groups[i][0] == col and groups[i][1] == anim:
				return i
		assert(groups.size() < 12)
		groups.append([col, anim])
		return groups.size() - 1

	func at(p: Vector2, size := 1.0, turn := 0.0, flip := false) -> void:
		t = Transform2D(deg_to_rad(turn), p) * Transform2D(Vector2(-size if flip else size, 0), Vector2(0, size), Vector2.ZERO)

	func home() -> void:
		t = Transform2D.IDENTITY

	func put(u: Vector2, w: float) -> Vector3:
		return f * Vector3(u.x, u.y, w)

	func pic(u: Vector2) -> Vector2:
		return u + Vector2(shift, 0)

	# ---- glass

	# One tube along a line of the picture being drawn. closed: a loop (opened at its foot, as real ones are, unless it is tiny).
	func tube(line, g: int, closed := false, thick := 1.0) -> void:
		var p: PackedVector2Array = SELF.moved(line if line is PackedVector2Array else PackedVector2Array(line), t)
		if tracing:
			trace.append([p, closed, g, thick])
		run([[p, closed]], g, thick)

	# Several tubes in one circuit: joined to each other by blacked-out stretches behind, the first and last end in cups on the board.
	func run(strokes: Array, g: int, thick := 1.0) -> void:
		var rr := r * thick
		var bend := rr * 2.4
		var w := up + lift
		var from := Vector2.INF
		for s: Array in strokes:
			var p: PackedVector2Array = s[0]
			var l: float = SELF.length(p, s[1])
			if s[1] and l < bend * 14.0:   # (a little ring, held by one post)
				_glass_tube(_flat(SELF.thinned(p, rr * fine, true), w), rr, g, true)
				post(p[0], w - rr)
				continue
			if s[1]:
				p = SELF.opened(p, bend * 1.1)
				l = SELF.length(p)
			if l < bend * 2.6:   # (a short bar: straight ends)
				_glass_tube(_flat(p, w), rr, g, false)
				post(SELF.point_at(p, l * 0.5)[0], w - rr)
				continue
			var mid: PackedVector2Array = SELF.thinned(SELF.stretch(p, bend, l - bend), rr * fine)
			var a := p[0]
			var ta := (mid[0] - p[0]).normalized()
			var b := p[-1]
			var tb := (mid[-1] - p[-1]).normalized()
			var line := PackedVector3Array()
			for i in 2:
				var an := PI * 0.25 * i
				line.append(put(a + ta * bend * (1.0 - cos(an)), w - bend + bend * sin(an)))
			line.append_array(_flat(mid, w))
			for i in range(1, -1, -1):
				var an := PI * 0.25 * i
				line.append(put(b + tb * bend * (1.0 - cos(an)), w - bend + bend * sin(an)))
			sweep(glass, line, rr, sides, Color.WHITE, Vector2(g, 0), Vector2(rr, 0), false, false)
			var posts := roundi(l / (0.62 * r / 0.0105))   # (a short stroke is held by its ends)
			for i in posts:
				post(SELF.point_at(p, l * (i + 0.5) / posts)[0], w - rr)
			if from == Vector2.INF or from.distance_to(a) > 0.11 * r / 0.0105:
				if from != Vector2.INF:
					cup(from, w - bend, rr)
				cup(a, w - bend, rr)
			else:
				joint(from, a, w - bend, rr)
			from = b
		if from != Vector2.INF:
			cup(from, w - bend, rr)

	func _flat(p: PackedVector2Array, w: float) -> PackedVector3Array:
		var out := PackedVector3Array()
		for q in p:
			out.append(put(q, w))
		return out

	func _glass_tube(line: PackedVector3Array, rr: float, g: int, closed: bool) -> void:
		sweep(glass, line, rr, sides, Color.WHITE, Vector2(g, 0), Vector2(rr, 0), closed)

	# The doubled-back join between two tubes, painted black.
	func joint(a: Vector2, b: Vector2, w: float, rr: float) -> void:
		var low := minf(rr * 1.5 + 0.002, w * 0.6)
		var line := PackedVector3Array([put(a, w + rr * 0.5), put(a.lerp(b, 0.07), low), put(a.lerp(b, 0.93), low), put(b, w + rr * 0.5)])
		var uv := PackedVector2Array([pic(a), pic(a), pic(b), pic(b)])
		sweep(metal, line, rr * 1.14, 4, SOOT, uv, Vector2(0.3 * weight, BLACKED), false)

	# Where a tube goes into the board: its blacked-out end in a porcelain cup.
	func cup(p: Vector2, w: float, rr: float) -> void:
		if not cups:
			rod(p, 0.0, w + rr * 0.5, rr * 1.7, SOOT, BLACKED, 5, 0.3, rr * 1.14)
			return
		rod(p, 0.0, w + rr * 0.5, rr * 1.14, SOOT, BLACKED, 4, 0.3)
		rod(p, 0.0, minf(w * 0.55, 0.022), rr * 1.9, Color(0.70, 0.68, 0.62), CLEAN, 5, 0.6)

	func post(p: Vector2, w: float) -> void:
		rod(p, 0.0, w, 0.0034 * (r / 0.0105), POST, CLEAN, 3, 1.0)

	# ---- words: middle of the foot at `at`, h tall. o: script, gap, wide, paint (a color painted under the tubes), arc (radius the line bends on)
	func word(text: String, at: Vector2, h: float, g: int, o := {}) -> float:
		var q: Array = SELF.script(text) if o.get("script", false) else SELF.caps(text, o.get("gap", 0.22), o.get("wide", 1.0))
		var w: float = q[0] * h
		var strokes := []
		for s: Array in q[1]:
			var p := PackedVector2Array()
			for e: Vector2 in s[0]:
				var u := e * h - Vector2(w * 0.5, 0)
				if o.has("arc"):   # (bent on a circle: the middle stays where it is)
					var rad: float = o["arc"]
					var an := u.x / rad
					u = Vector2(sin(an) * (rad + u.y), cos(an) * (rad + u.y) - rad)
				p.append(at + u.rotated(deg_to_rad(o.get("turn", 0.0))))
			strokes.append([p, s[1]])
		if o.has("paint"):
			for i in strokes.size():
				ribbon(strokes[i][0], strokes[i][1], o.get("brush", 0.13) * h, o["paint"], coat + 0.0002 + 0.0003 * i)
		for s: Array in strokes:
			if tracing:
				trace.append([s[0], s[1], g, o.get("thick", 1.0)])
		run(strokes, g, o.get("thick", 1.0))
		return w

	# ---- metal

	# A sheet cut to an outline, `deep` thick behind its face, its edge folded round a bead of trim.
	func board(outline: PackedVector2Array, deep: float, col: Color, trim := Color(0, 0, 0, 0), bead := 0.011, back := true, w := 0.0) -> void:
		var p: PackedVector2Array = SELF.thinned(SELF.clean(SELF.moved(outline, t), true), r * 0.12, true)
		if not Geometry2D.is_polygon_clockwise(p):
			p.reverse()
		var n := p.size()
		# the face: worn along its edge
		var inner := PackedVector2Array()
		var tris := PackedInt32Array()
		for rim: float in [0.034, 0.02, 0.01]:
			inner = PackedVector2Array()
			for i in n:
				var d := ((p[(i + 1) % n] - p[i]).normalized() + (p[i] - p[(i + n - 1) % n]).normalized()).normalized()
				inner.append(p[i] + Vector2(d.y, -d.x) * rim * (r / 0.0105))
			tris = Geometry2D.triangulate_polygon(inner)
			for i in n:
				if (inner[(i + 1) % n] - inner[i]).dot(p[(i + 1) % n] - p[i]) <= 0.0:
					tris = PackedInt32Array()
					break
			if not tris.is_empty():
				break
		var nz := f.basis.z.normalized()
		var worn := Color(col, 1.0)
		var kept := Color(col, 0.0)
		var uv2 := Vector2(weight, PAINT)
		if tris.is_empty():
			tris = Geometry2D.triangulate_polygon(p)
			inner = p
		var base := metal.v.size()
		for q in inner:
			metal.add(put(q, w), nz, kept, pic(q), uv2)
		_tris(metal, tris, base, inner)
		if inner != p:
			for i in n:
				var j := (i + 1) % n
				var a := metal.add(put(p[i], w), nz, worn, pic(p[i]), uv2)
				metal.add(put(p[j], w), nz, worn, pic(p[j]), uv2)
				metal.add(put(inner[j], w), nz, kept, pic(inner[j]), uv2)
				metal.add(put(inner[i], w), nz, kept, pic(inner[i]), uv2)
				metal.quad(a, a + 1, a + 2, a + 3)
		if deep > 0.0:
			var side := Vector2(weight * 0.3, PAINT)
			for i in n:
				var j := (i + 1) % n
				var e := (p[j] - p[i]).normalized()
				var nn := (f.basis * Vector3(-e.y, e.x, 0)).normalized()
				var a := metal.add(put(p[i], w - deep), nn, worn, pic(p[i]), side)
				metal.add(put(p[j], w - deep), nn, worn, pic(p[j]), side)
				metal.add(put(p[j], w), nn, kept, pic(p[j]), side)
				metal.add(put(p[i], w), nn, kept, pic(p[i]), side)
				metal.quad(a, a + 1, a + 2, a + 3)
			if back:
				var b0 := metal.v.size()
				var bt := Geometry2D.triangulate_polygon(p)
				for q in p:
					metal.add(put(q, w - deep), -nz, worn, pic(q), Vector2(0, PAINT))
				for i in bt.size() / 3:
					var a := bt[i * 3]
					var b := bt[i * 3 + 1]
					var c := bt[i * 3 + 2]
					if (p[b] - p[a]).cross(p[c] - p[a]) > 0.0:
						metal.ix.append_array([b0 + a, b0 + b, b0 + c])
					else:
						metal.ix.append_array([b0 + a, b0 + c, b0 + b])
		if trim.a > 0.0 and bead > 0.0:
			var uv := PackedVector2Array()
			for q in p:
				uv.append(pic(q))
			sweep(metal, _flat(p, w), bead, 5, Color(trim, 0.45), uv, Vector2(weight * 0.7, PAINT), true)

	func _tris(b: Buf, tris: PackedInt32Array, base: int, p: PackedVector2Array) -> void:   # clockwise from in front
		for i in tris.size() / 3:
			var a := tris[i * 3]
			var bb := tris[i * 3 + 1]
			var c := tris[i * 3 + 2]
			if (p[bb] - p[a]).cross(p[c] - p[a]) > 0.0:
				b.ix.append_array([base + a, base + c, base + bb])
			else:
				b.ix.append_array([base + a, base + bb, base + c])

	# A painted shape on the board, w over it (4 mm a layer, so no two lie in one plane).
	func fill(outline, col: Color, w := -1.0, kind := 0.0, wear := 0.0) -> void:
		w = coat if w < 0.0 else w
		var p: PackedVector2Array = SELF.thinned(SELF.clean(SELF.moved(outline if outline is PackedVector2Array else PackedVector2Array(outline), t), true), r * 0.12, true)
		var tris := Geometry2D.triangulate_polygon(p)
		if tris.is_empty():
			push_warning("neon: a painted shape crosses itself (%s)" % tag)
			return
		var base := metal.v.size()
		var nz := f.basis.z.normalized()
		for q in p:
			metal.add(put(q, w), nz, Color(col, wear), pic(q), Vector2(weight, kind))
		_tris(metal, tris, base, p)

	# A painted line along a stroke, round at its ends (in drawing metres, no picture transform).
	func ribbon(line: PackedVector2Array, closed: bool, wide: float, col: Color, w: float) -> void:
		var p: PackedVector2Array = SELF.thinned(line, r * 0.15, closed)
		var from := 0
		var last := p.size() - 1
		for i in range(1, last):   # (where it doubles back, one stroke of the brush ends and the next begins)
			if absf((p[i] - p[i - 1]).angle_to(p[i + 1] - p[i])) > 1.0:
				_brush(p.slice(from, i + 1), false, wide, col, w)
				from = i
		if from > 0:
			var rest := p.slice(from)
			if closed:
				rest.append(p[0])
			_brush(rest, false, wide, col, w)
		else:
			_brush(p, closed, wide, col, w)

	func _brush(p: PackedVector2Array, closed: bool, wide: float, col: Color, w: float) -> void:
		var n := p.size()
		var nz := f.basis.z.normalized()
		var uv2 := Vector2(weight, LETTER)
		var h := wide * 0.5
		var first := -1
		var prev := -1
		for i in n:
			var d0 := (p[i] - p[(i + n - 1) % n]).normalized() if closed or i > 0 else (p[1] - p[0]).normalized()
			var d1 := (p[(i + 1) % n] - p[i]).normalized() if closed or i < n - 1 else d0
			var d := (d0 + d1).normalized()
			if d == Vector2.ZERO:
				d = d1
			var side := Vector2(-d.y, d.x) * h / maxf(0.6, d.dot(d1))
			var a := metal.add(put(p[i] + side, w), nz, col, pic(p[i] + side), uv2)
			metal.add(put(p[i] - side, w), nz, col, pic(p[i] - side), uv2)
			if first < 0:
				first = a
			else:
				metal.quad(prev, a, a + 1, prev + 1)
			prev = a
			if i == n - 1 and closed:
				metal.quad(a, first, first + 1, a + 1)
			if not closed and (i == 0 or i == n - 1):   # a round end
				var out := -d if i == 0 else d
				var c := metal.add(put(p[i], w), nz, col, pic(p[i]), uv2)
				var was := -1
				for j in 4:
					var q := p[i] + (out * h).rotated(PI * 0.5 - PI * j / 3.0)
					var e := metal.add(put(q, w), nz, col, pic(q), uv2)
					if was >= 0:
						metal.ix.append_array([c, was, e])
					was = e

	func paint_line(line, wide: float, col: Color, w := 0.004, closed := false) -> void:
		ribbon(SELF.moved(line if line is PackedVector2Array else PackedVector2Array(line), t), closed, wide, col, w)

	# A round rod standing on the board from w0 to w1, its top closed.
	func rod(p: Vector2, w0: float, w1: float, rr: float, col: Color, kind: float, n := 8, take := 0.5, r2 := -1.0) -> void:
		var top := rr if r2 < 0.0 else r2
		var uv := pic(p)
		var uv2 := Vector2(take * weight, kind)
		var base := metal.v.size()
		for i in n:
			var a := TAU * i / n
			var d := Vector2(cos(a), sin(a))
			var nn := (f.basis * Vector3(d.x, d.y, 0)).normalized()
			metal.add(put(p + d * rr, w0), nn, col, uv, uv2)
			metal.add(put(p + d * top, w1), nn, col, uv, uv2)
		for i in n:
			var j := (i + 1) % n
			metal.quad(base + i * 2, base + i * 2 + 1, base + j * 2 + 1, base + j * 2)
		var c := metal.add(put(p, w1), f.basis.z.normalized(), col, uv, uv2)
		for i in n:
			var a := TAU * i / n
			metal.add(put(p + Vector2(cos(a), sin(a)) * top, w1), f.basis.z.normalized(), col, uv, uv2)
		for i in n:
			metal.ix.append_array([c, c + 1 + (i + 1) % n, c + 1 + i])

	# A screw or rivet head.
	func rivet(p: Vector2, w := 0.0, rr := 0.007, col := Color(0.45, 0.44, 0.42), kind := 1.0) -> void:
		rod(p, w, w + rr * 0.55, rr, col, kind, 5, 0.8, rr * 0.6)

	# A bulb in its socket. phase: its place in the chase.
	func bulb(p: Vector2, w: float, g: int, phase: float, rr := 0.024, socket := Color(0.12, 0.11, 0.12)) -> void:
		rod(p, w, w + rr * 0.8, rr * 0.95, socket, CLEAN, 5, 0.8, rr * 0.72)
		var c := put(p, w + rr * 1.55)
		var b := glass.v.size()
		var x := f.basis.x.normalized()
		var y := f.basis.y.normalized()
		var z := f.basis.z.normalized()
		var uv := Vector2(g, phase)
		var uv2 := Vector2(rr, 1)
		for j in 3:
			var la := [-0.9, -0.1, 0.72][j] as float
			for i in 6:
				var a := TAU * (i + 0.5 * j) / 6.0
				var d := (x * cos(a) + y * sin(a)) * cos(la) + z * sin(la)
				glass.add(c + d * rr, d, Color.WHITE, uv, uv2)
		var top := glass.add(c + z * rr * 1.02, z, Color.WHITE, uv, uv2)
		for j in 2:
			for i in 6:
				var k := (i + 1) % 6
				glass.quad(b + j * 6 + i, b + (j + 1) * 6 + i, b + (j + 1) * 6 + k, b + j * 6 + k)
		for i in 6:
			glass.ix.append_array([b + 12 + i, top, b + 12 + (i + 1) % 6])
		if tracing:
			trace.append([PackedVector2Array([p, p + Vector2(0.03, 0)]), false, g, 1.6])

	# A dot of light: a bead of glass on a black stem (a die's pips).
	func bead(q: Vector2, size: float, g: int) -> void:
		var p := t * q
		var rr := size * t.get_scale().x
		var w := up + lift
		rod(p, 0.0, w - rr * 0.4, rr * 0.6, SOOT, BLACKED, 4, 0.3)
		var x := f.basis.x.normalized()
		var y := f.basis.y.normalized()
		var z := f.basis.z.normalized()
		var b := glass.v.size()
		for la: float in [-0.7, 0.35]:
			for i in 7:
				var a := TAU * i / 7.0
				var d := (x * cos(a) + y * sin(a)) * cos(la) + z * sin(la)
				glass.add(put(p, w) + d * rr, d, Color.WHITE, Vector2(g, 0), Vector2(rr, 1))
		var top := glass.add(put(p, w) + z * rr, z, Color.WHITE, Vector2(g, 0), Vector2(rr, 1))
		for i in 7:
			var k := (i + 1) % 7
			glass.quad(b + i, b + 7 + i, b + 7 + k, b + k)
			glass.ix.append_array([b + 7 + i, top, b + 7 + k])
		if tracing:
			trace.append([PackedVector2Array([p, p + Vector2(rr, 0)]), false, g, 1.6])

	# ---- in the piece's own space

	# A tube along any line. uv: one for all or one a point. Rings turn with the line; ends closed.
	static func sweep(b: Buf, line: PackedVector3Array, rr: float, n: int, col: Color, uv, uv2: Vector2, closed: bool, ends := true) -> void:
		var m := line.size()
		if m < 2:
			return
		var side := Vector3.ZERO
		var first := b.v.size()
		var was := Vector3.ZERO
		var each := uv is PackedVector2Array
		for i in m:
			var d0 := (line[i] - line[(i + m - 1) % m]).normalized() if closed or i > 0 else (line[1] - line[0]).normalized()
			var d1 := (line[(i + 1) % m] - line[i]).normalized() if closed or i < m - 1 else d0
			var d := (d0 + d1).normalized()
			if side == Vector3.ZERO:
				if closed:   # (a flat loop: its own plane's normal comes round true)
					side = Vector3.ZERO
					for j in m:
						side += (line[j] - line[0]).cross(line[(j + 1) % m] - line[0])
					side = side.normalized()
				else:
					side = d.cross(Vector3.UP if absf(d.y) < 0.8 else Vector3.RIGHT).normalized()
			else:
				side = (side - d * side.dot(d)).normalized()
			var up := side.cross(d).normalized()
			for j in n:
				var a := TAU * j / n
				var o := side * cos(a) + up * sin(a)
				b.add(line[i] + o * rr, o, col, uv[i] if each else uv, uv2)
			if i > 0:
				_ring(b, first + (i - 1) * n, first + i * n, n)
		if closed:
			_ring(b, first + (m - 1) * n, first, n)
		if closed or not ends:   # (a tube's ends go into their blacked-out bends)
			return
		for e in 2:
			var at := 0 if e == 0 else m - 1
			var o := (line[0] - line[1]).normalized() if e == 0 else (line[m - 1] - line[m - 2]).normalized()
			var c := b.add(line[at] + o * rr * 0.5, o, col, uv[at] if each else uv, uv2)
			for j in n:
				var p := first + at * n + j
				var q := first + at * n + (j + 1) % n
				b.ix.append_array([c, q, p] if e == 0 else [c, p, q])

	static func _ring(b: Buf, p: int, q: int, n: int) -> void:
		for j in n:
			var k := (j + 1) % n
			b.ix.append_array([p + j, p + k, q + k, p + j, q + k, q + j])

	# A box: xf its middle and turn, s its full size.
	func box(xf: Transform3D, s: Vector3, col: Color, kind := 1.0, take := 0.3, skip := []) -> void:
		var h := s * 0.5
		for k in 6:
			if k in skip:
				continue
			var ax := k / 2
			var sg := 1.0 if k % 2 == 0 else -1.0
			var n := Vector3.ZERO
			n[ax] = sg
			var a := Vector3.ZERO
			a[(ax + 1) % 3] = 1.0
			var c := n.cross(a)
			if kind == PAINT:
				col.a = 0.25   # (worn a little)
			var b0 := metal.v.size()
			for q: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
				var p: Vector3 = xf * ((n + a * q.x + c * q.y) * h)
				var lp := f.affine_inverse() * p
				metal.add(p, (xf.basis * n).normalized(), col, pic(Vector2(lp.x, lp.y)), Vector2(take * weight, kind))
			metal.quad(b0, b0 + 1, b0 + 2, b0 + 3)

	# A bar of box section between two points of the piece, `side` the way its width lies; its ends stay open: they end inside something.
	func bar(a: Vector3, b: Vector3, wide: float, thick: float, side: Vector3, col: Color, kind := 1.0, take := 0.3, ends := false) -> void:
		var y := (b - a).normalized()
		var x := (side - y * side.dot(y)).normalized()
		box(Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5), Vector3(wide, a.distance_to(b), thick), col, kind, take, [] if ends else [2, 3])

	func pipe(line: Array, rr: float, col: Color, kind := 1.0, take := 0.2, n := 8) -> void:
		var inv := f.affine_inverse()
		var uv := PackedVector2Array()
		for p: Vector3 in line:
			var q := inv * p
			uv.append(pic(Vector2(q.x, q.y)))
		sweep(metal, PackedVector3Array(line), rr, n, Color(col, 0.2), uv, Vector2(take * weight, kind), false)

	# ---- the tubes' light on the board: each group's own soft picture, 3 rows of 4 channels
	func light_picture(rect: Rect2, texel: float, near := 0.045, far := 0.13) -> ImageTexture:
		var wide := ceili(rect.size.x / texel)
		var high := ceili(rect.size.y / texel)
		var reach := ceili(far * 1.7 / texel)
		var kern := PackedFloat32Array()
		for y in range(-reach, reach + 1):
			for x in range(-reach, reach + 1):
				var d := Vector2(x, y).length() * texel
				kern.append(0.72 * exp(-d * d / (near * near)) + 0.28 * exp(-d * d / (far * far)))
		var sums := []
		for g in groups.size():
			var a := PackedFloat32Array()
			a.resize(wide * high)
			sums.append(a)
		var span := 2 * reach + 1
		for e: Array in trace:
			var p: PackedVector2Array = e[0]
			var a: PackedFloat32Array = sums[e[2]]
			var l: float = SELF.length(p, e[1])
			var q := p.duplicate()
			if e[1]:
				q.append(p[0])
			var n := maxi(1, roundi(l / (texel * 1.3)))
			var amount: float = e[3] * l / n / (near * 1.77)
			var seg := 0
			var gone := 0.0
			for i in n:
				var want := l * (i + 0.5) / n
				while seg < q.size() - 2 and gone + q[seg].distance_to(q[seg + 1]) < want:
					gone += q[seg].distance_to(q[seg + 1])
					seg += 1
				var at := q[seg].move_toward(q[seg + 1], want - gone) + Vector2(e[4] if e.size() > 4 else 0.0, 0)
				var cx := floori((at.x - rect.position.x) / texel)
				var cy := floori((at.y - rect.position.y) / texel)
				for y in range(maxi(0, cy - reach), mini(high, cy + reach + 1)):
					var row := y * wide
					var kr := (y - cy + reach) * span - cx + reach
					for x in range(maxi(0, cx - reach), mini(wide, cx + reach + 1)):
						a[row + x] += kern[kr + x] * amount
			sums[e[2]] = a
		var data := PackedByteArray()
		data.resize(wide * high * 3 * 4)
		for g in groups.size():
			var a: PackedFloat32Array = sums[g]
			var o := (g / 4) * wide * high * 4 + g % 4
			for i in a.size():
				if a[i] > 0.002:
					data[o + i * 4] = int(255.0 * (1.0 - exp(-a[i] * 1.1)))
		return ImageTexture.create_from_image(Image.create_from_data(wide, high * 3, false, Image.FORMAT_RGBA8, data))


# ---------------------------------------------------------------- the pictures (each about one unit across, its middle at 0, 0)

static func ring(p: Pen, c: Vector2, r: float, g: int, thick := 1.0, step := 0.35) -> void:
	p.tube(arc(c, r, 0, 360, 0.0, 0.7 if r < 0.12 else step), g, true, thick)


# A halo: a tilted flat ring.
static func halo(p: Pen, c: Vector2, r: float, g: int, tilt := 12.0, flat := 0.3) -> void:
	p.tube(arc(c, Vector2(r, r * flat), 0, 360, tilt, 0.32), g, true)


# One horn, its foot's middle at c, curving out to the right (side 1) or left (-1).
static func horn_line(c: Vector2, s: float, side: float, wide := 0.3) -> PackedVector2Array:
	var m := Vector2(side, 1.0) * s
	var out := bez(c + Vector2(wide * 0.5, 0) * m, c + Vector2(0.62, 0.3) * m, c + Vector2(0.36, 1.0) * m, 7)
	var inn := bez(c + Vector2(0.36, 1.0) * m, c + Vector2(0.3, 0.42) * m, c + Vector2(-wide * 0.5, 0.06) * m, 6)
	inn.remove_at(0)
	out.append_array(inn)
	return out


static func horns(p: Pen, c: Vector2, apart: float, s: float, g: int, paint := Color(0, 0, 0, 0), wide := 0.3) -> void:
	for side: float in [-1.0, 1.0]:
		var l := horn_line(c + Vector2(apart * 0.5 * side, 0), s, side, wide)
		if paint.a > 0.0:
			p.fill(l, paint)
		p.tube(l, g, true)


static func steam(p: Pen, c: Vector2, s: float, g: int, side: float) -> void:
	for i in 3:
		var u := (i - 1) * 0.2
		p.tube(spline([c + Vector2(u, 0) * s, c + Vector2(u + 0.07 * side, 0.12) * s, c + Vector2(u - 0.05 * side, 0.26) * s, c + Vector2(u + 0.03 * side, 0.4) * s]), g)


# A coffee cup on its saucer; paint: the cup's color on the board.
static func coffee(p: Pen, g: int, gsaucer: int, paint: Color) -> void:
	var body := fillet([[-0.34, 0.12, 0.03], [-0.27, -0.34, 0.17], [0.19, -0.34, 0.17], [0.26, 0.12, 0.03]], true)
	p.fill(body, paint)
	p.tube(body, g, true)
	p.tube(fillet([[0.30, 0.04], [0.49, 0.04, 0.09], [0.45, -0.23, 0.12], [0.24, -0.22]]), g)
	p.tube(fillet([[-0.46, -0.37], [-0.36, -0.46, 0.1], [0.28, -0.46, 0.1], [0.38, -0.37]]), gsaucer)


# A cocktail glass with an olive on a little pitchfork; bubbles rise in two steps.
static func cocktail(p: Pen, g: int, golive: int, gpick: int, ga: int, gb: int, paint: Color) -> void:
	p.fill(fillet([[-0.3, 0.34], [0.3, 0.34], [0, 0.02, 0.03]], true), paint)
	p.tube(fillet([[-0.38, 0.42, 0.03], [0.38, 0.42, 0.03], [0, -0.02, 0.05]], true), g, true)
	p.tube([Vector2(0, -0.08), Vector2(0, -0.42)], g)
	p.tube(fillet([[-0.24, -0.5], [0, -0.44, 0.3], [0.24, -0.5]]), g)
	p.lift = 0.022
	ring(p, Vector2(0.05, 0.25), 0.075, golive)
	var m := Transform2D(deg_to_rad(50.0), Vector2(0.105, 0.31))
	p.tube(moved(PackedVector2Array([Vector2(0, 0), Vector2(0.52, 0)]), m), gpick)
	p.tube(moved(fillet([[0.52, 0.12], [0.32, 0.12, 0.1], [0.32, -0.12, 0.1], [0.52, -0.12]]), m), gpick)
	p.lift = 0.0
	ring(p, Vector2(-0.12, 0.27), 0.032, ga, 0.8)
	ring(p, Vector2(-0.16, 0.55), 0.045, ga, 0.8)
	ring(p, Vector2(-0.19, 0.40), 0.035, gb, 0.8)
	ring(p, Vector2(-0.02, 0.64), 0.05, gb, 0.8)


# A washing machine's drum: what is in it turns in two steps.
static func drum(p: Pen, g: int, ginner: int, ga: int, gb: int, paint: Color) -> void:
	p.fill(arc(Vector2.ZERO, 0.38, 0, 360, 0.0, 0.3), paint)
	var keep := p.fine
	p.fine = 0.1   # (big rings show their corners first)
	ring(p, Vector2.ZERO, 0.49, g, 1.0, 0.24)
	ring(p, Vector2.ZERO, 0.38, ginner, 0.85, 0.24)
	p.fine = keep
	for k in 2:
		for i in 3:
			var a := i * 120.0 + k * 60.0
			var l := spline([Vector2(0.05, 0.02), Vector2(0.15, 0.09), Vector2(0.25, 0.05), Vector2(0.3, -0.08)])
			p.tube(moved(l, Transform2D(deg_to_rad(a), Vector2.ZERO)), ga if k == 0 else gb)


static func wing_line(side: float, lift := 0.0) -> PackedVector2Array:
	var pts := []
	for q: Array in [[0.0, 0.04, 0.05], [0.16, 0.36, 0.25], [0.56, 0.44, 0.3], [0.96, 0.52, 0.03], [0.68, 0.25, 0.04], [0.78, 0.18, 0.03], [0.48, 0.03, 0.04], [0.55, -0.05, 0.03], [0.22, -0.16, 0.16], [0.0, -0.08, 0.05]]:
		pts.append([q[0] * side, q[1] + lift * float(q[0]) * float(q[0]), q[2]])
	return fillet(pts, true)


# A wing: its outline and a line of feathers. c: where it grows from.
static func wing(p: Pen, c: Vector2, s: float, side: float, g: int, lift := 0.0, paint := Color(0, 0, 0, 0)) -> void:
	var m := Transform2D(Vector2(s, 0), Vector2(0, s), c)
	var o := moved(wing_line(side, lift), m)
	if paint.a > 0.0:
		p.fill(o, paint)
	p.tube(o, g, true)
	var pts := []
	for e: Array in [[0.14, 0.1], [0.24, 0.24], [0.44, 0.3], [0.62, 0.35]]:
		pts.append(Vector2(e[0] * side, e[1] + lift * float(e[0]) * float(e[0])))
	p.tube(moved(spline(pts), m), g, false, 0.85)


# A guitar standing on its end, one unit and a half tall.
static func guitar(p: Pen, g: int, gneck: int, gstring: int, paint: Color) -> void:
	var half := [[0.07, 0.08], [0.17, 0.05], [0.2, -0.06], [0.15, -0.17], [0.22, -0.28], [0.25, -0.42], [0.16, -0.56], [0.0, -0.6]]
	var pts := []
	for q: Array in half:
		pts.append(Vector2(q[0], q[1]))
	for i in range(half.size() - 2, -1, -1):
		pts.append(Vector2(-half[i][0], half[i][1]))
	var body := spline(pts, true)
	p.fill(body, paint)
	p.tube(body, g, true)
	p.tube(fillet([[-0.038, 0.12], [-0.038, 0.56]]), gneck)
	p.tube(fillet([[0.038, 0.56], [0.038, 0.12]]), gneck)
	p.tube(fillet([[-0.06, 0.61, 0.02], [-0.09, 0.83, 0.03], [0.09, 0.83, 0.03], [0.06, 0.61, 0.02]], true), gneck, true)
	for s in 2:
		for i in 2:
			p.tube([Vector2((0.15 if s else -0.15) - (0.0 if s else 0.0), 0.68 + 0.08 * i), Vector2(0.12 if s else -0.12, 0.68 + 0.08 * i)], gstring, false, 0.8)
	ring(p, Vector2(0, -0.14), 0.07, gstring)
	p.tube([Vector2(-0.1, -0.42), Vector2(0.1, -0.42)], gstring)


# An eye open, and the same eye winking (two groups).
static func eye(p: Pen, c: Vector2, s: float, gopen: int, gshut: int, giris: int) -> void:
	p.tube(moved(fillet([[-0.5, 0.0, 0.02], [0.0, 0.46, 0.45], [0.5, 0.0, 0.02], [0.0, -0.42, 0.45]], true), Transform2D(Vector2(s, 0), Vector2(0, s), c)), gopen, true)
	ring(p, c + Vector2(0.03, 0.02) * s, 0.13 * s, giris)
	if gshut >= 0:
		p.lift += 0.016
		p.tube(arc(c + Vector2(0, 0.12) * s, Vector2(0.48, 0.3) * s, 200, 340), gshut)
		for a: float in [-0.3, 0.0, 0.3]:
			p.tube([c + Vector2(a, -0.27 + absf(a) * 0.35) * s, c + Vector2(a * 1.35, -0.46 + absf(a) * 0.35) * s], gshut, false, 0.9)
		p.lift -= 0.016


# A round demon face, horned, one eye winking now and then: a grin with teeth.
static func imp(p: Pen, gface: int, ghorn: int, ggrin: int, geye: int, gopen: int, gshut: int, paint: Color) -> void:
	p.fill(arc(Vector2(0, -0.06), 0.4, 0, 360, 0.0, 0.3), paint)
	p.tube(arc(Vector2(0, -0.06), 0.42, 124, 416), gface)   # (open at the top, between the horns)
	horns(p, Vector2(0, 0.31), 0.46, 0.27, ghorn, Color(0, 0, 0, 0), 0.52)
	var grin := PackedVector2Array(arc(Vector2(0, 0.12), Vector2(0.33, 0.24), 200, 340))
	var low := arc(Vector2(0, 0.10), Vector2(0.33, 0.44), 338, 202)
	grin.append_array(low)
	p.tube(clean(grin, true), ggrin, true)
	for u: float in [-0.15, 0.0, 0.15]:
		p.tube([Vector2(u, -0.135 + absf(u) * 0.2), Vector2(u * 0.9, -0.315 + absf(u) * 0.3)], ggrin, false, 0.8)
	p.tube(arc(Vector2(-0.16, 0.09), Vector2(0.055, 0.085), 0, 360, 0.0, 0.6), geye, true)
	p.tube(arc(Vector2(0.16, 0.09), Vector2(0.055, 0.085), 0, 360, 0.0, 0.6), gopen, true)
	p.lift = 0.02
	p.tube(arc(Vector2(0.16, 0.05), Vector2(0.1, 0.07), 15, 165), gshut)
	p.lift = 0.0


# A pitchfork for an arrow, pointing right, `l` long; three chevrons run along it.
static func fork(p: Pen, l: float, s: float, g: int, run: Array) -> void:
	p.tube([Vector2(0, 0), Vector2(l, 0)], g)
	p.tube(fillet([[l + 0.30 * s, 0.2 * s], [l + 0.0, 0.2 * s, 0.13 * s], [l + 0.0, -0.2 * s, 0.13 * s], [l + 0.30 * s, -0.2 * s]]), g)
	p.tube(fillet([[l + 0.06 * s, 0.0], [l + 0.42 * s, 0.0]]), g)
	p.tube(fillet([[l + 0.33 * s, 0.09 * s], [l + 0.47 * s, 0.0, 0.02 * s], [l + 0.33 * s, -0.09 * s]]), g)
	p.lift += 0.02
	for i in run.size():
		var u := l * (i + 0.8) / (run.size() + 0.6)
		p.tube(fillet([[u - 0.10 * s, 0.17 * s], [u + 0.07 * s, 0, 0.02], [u - 0.10 * s, -0.17 * s]]), run[i])
	p.lift -= 0.02


# A computer with a face that winks.
static func computer(p: Pen, g: int, gface: int, gopen: int, gshut: int, gcursor: int, paint: Color) -> void:
	p.fill(rrect(-0.45, -0.2, 0.45, 0.42, 0.06), paint)
	p.tube(rrect(-0.52, -0.27, 0.52, 0.49, 0.1), g, true)
	p.tube(fillet([[-0.1, -0.32], [-0.13, -0.44, 0.03], [-0.3, -0.46, 0.02], [0.3, -0.46, 0.02], [0.13, -0.44, 0.03], [0.1, -0.32]]), g)
	p.tube(arc(Vector2(-0.2, 0.22), Vector2(0.05, 0.08), 0, 360, 0.0, 0.6), gface, true)
	p.tube(arc(Vector2(0.2, 0.22), Vector2(0.05, 0.08), 0, 360, 0.0, 0.6), gopen, true)
	p.lift = 0.02
	p.tube(arc(Vector2(0.2, 0.17), Vector2(0.1, 0.07), 15, 165), gshut)
	p.lift = 0.0
	p.tube(arc(Vector2(0, 0.12), Vector2(0.2, 0.18), 205, 335), gface)
	p.tube([Vector2(0.26, -0.13), Vector2(0.38, -0.13)], gcursor)


# A spanner, one unit long, lying along u.
static func spanner(p: Pen, g: int, paint: Color) -> void:
	var o := fillet([[-0.28, 0.06, 0.05], [0.26, 0.06, 0.05], [0.34, 0.15, 0.06], [0.5, 0.15, 0.04], [0.42, 0.045, 0.02], [0.42, -0.045, 0.02], [0.5, -0.15, 0.04], [0.34, -0.15, 0.06], [0.26, -0.06, 0.05], [-0.28, -0.06, 0.05], [-0.34, -0.12, 0.08], [-0.5, -0.12, 0.1], [-0.5, 0.12, 0.1], [-0.34, 0.12, 0.08]], true)
	p.fill(o, paint)
	p.tube(o, g, true)
	ring(p, Vector2(-0.41, 0), 0.045, g, 0.85)


static func bone(p: Pen, g: int, paint: Color) -> void:
	var o := spline([Vector2(-0.32, 0.06), Vector2(0, 0.05), Vector2(0.32, 0.06), Vector2(0.38, 0.17), Vector2(0.5, 0.16), Vector2(0.53, 0.05), Vector2(0.49, 0.0), Vector2(0.53, -0.05), Vector2(0.5, -0.16), Vector2(0.38, -0.17),
			Vector2(0.32, -0.06), Vector2(0, -0.05), Vector2(-0.32, -0.06), Vector2(-0.38, -0.17), Vector2(-0.5, -0.16), Vector2(-0.53, -0.05), Vector2(-0.49, 0.0), Vector2(-0.53, 0.05), Vector2(-0.5, 0.16), Vector2(-0.38, 0.17)], true)
	if paint.a > 0.0:
		p.fill(o, paint)
	p.tube(o, g, true)


static func cleaver(p: Pen, g: int, ghandle: int, paint: Color) -> void:
	var o := fillet([[-0.45, -0.2, 0.05], [-0.45, 0.17, 0.05], [0.12, 0.17, 0.04], [0.12, -0.2, 0.05]], true)
	if paint.a > 0.0:
		p.fill(o, paint)
	p.tube(o, g, true)
	p.tube(fillet([[0.18, 0.13, 0.03], [0.52, 0.13, 0.05], [0.52, 0.01, 0.05], [0.18, 0.01, 0.03]], true), ghandle, true)
	ring(p, Vector2(-0.34, 0.07), 0.035, g, 0.85)
	p.tube([Vector2(-0.38, -0.12), Vector2(0.05, -0.12)], g, false, 0.8)


# A die with little horns; its pips change between two throws (a, b: which of them each shows).
static func die(p: Pen, c: Vector2, s: float, turn: float, g: int, ghorn: int, ga: int, gb: int, a: int, b: int, paint: Color) -> void:
	var keep := p.t
	p.t = p.t * Transform2D(deg_to_rad(turn), Vector2(s, s), 0.0, c)
	p.fill(rrect(-0.4, -0.4, 0.4, 0.4, 0.12), paint)
	p.tube(rrect(-0.45, -0.45, 0.45, 0.45, 0.15), g, true)
	horns(p, Vector2(0, 0.5), 0.56, 0.3, ghorn, Color(0, 0, 0, 0), 0.5)
	var spots := {1: [[0, 0]], 2: [[-1, 1], [1, -1]], 3: [[-1, 1], [0, 0], [1, -1]], 4: [[-1, 1], [1, 1], [1, -1], [-1, -1]], 5: [[-1, 1], [1, 1], [0, 0], [1, -1], [-1, -1]], 6: [[-1, 1], [-1, 0], [-1, -1], [1, 1], [1, 0], [1, -1]]}
	for q: Array in spots[6] + [[0, 0]]:   # (a pip both throws show stays lit)
		var ina: bool = q in spots[a]
		var inb: bool = q in spots[b]
		if ina or inb:
			p.bead(Vector2(q[0], q[1]) * 0.22, 0.066, p.group(p.groups[ga][0]) if ina and inb else ga if ina else gb)
	p.t = keep


# A note with a flag.
static func note(p: Pen, g: int, paint: Color) -> void:
	var head := arc(Vector2(-0.1, -0.36), Vector2(0.17, 0.12), 0, 360, 22.0, 0.35)
	p.fill(head, paint)
	p.tube(head, g, true)
	p.tube(fillet([[0.09, -0.27], [0.09, 0.46, 0.03], [0.34, 0.28, 0.16], [0.24, 0.0]]), g)
