# The hotel's own letters (resort_hotel_shapes.gd draws words with them): round-nibbed capitals, each a few strokes of a pen, so any word can be
# written fat or slim. Capitals are 1 high along the middle of the strokes.
extends RefCounted

static var _glyphs := {}

const W := {"A": 0.74, "B": 0.6, "C": 0.7, "D": 0.7, "E": 0.5, "F": 0.5, "G": 0.78, "H": 0.62, "I": 0.0, "K": 0.58, "L": 0.48, "N": 0.64, "O": 0.84, "P": 0.56, "R": 0.58, "S": 0.58,
		"T": 0.66, "U": 0.62, "V": 0.7, "Y": 0.68,
		"J": 0.46, "M": 0.8, "W": 0.96, "X": 0.62, "&": 0.76}   # (these for the beach bar)


static func _arc(c: Vector2, rx: float, ry: float, from: float, to: float, n: int) -> Array:
	var out := []
	for i in n + 1:
		var a := deg_to_rad(lerpf(from, to, float(i) / n))
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


# The strokes of a letter, capitals 1 high.
static func _strokes(ch: String) -> Array:
	var V := func(x: float, y: float) -> Vector2: return Vector2(x, y)
	match ch:
		"A": return [[V.call(0, 0), V.call(0.37, 1), V.call(0.74, 0)], [V.call(0.13, 0.33), V.call(0.61, 0.33)]]
		"B": return [[V.call(0, 0), V.call(0, 1), V.call(0.3, 1)] + _arc(Vector2(0.3, 0.77), 0.25, 0.23, 60, -90, 5) + [V.call(0, 0.54)], [V.call(0.3, 0.54)] + _arc(Vector2(0.32, 0.27), 0.28, 0.27, 60, -90, 5) + [V.call(0, 0)]]
		"C": return [_arc(Vector2(0.42, 0.5), 0.42, 0.5, 48, 312, 10)]
		"D": return [[V.call(0, 0), V.call(0, 1), V.call(0.24, 1)] + _arc(Vector2(0.24, 0.5), 0.46, 0.5, 70, -90, 8) + [V.call(0, 0)]]
		"E": return [[V.call(0.5, 1), V.call(0, 1), V.call(0, 0), V.call(0.5, 0)], [V.call(0, 0.52), V.call(0.42, 0.52)]]
		"F": return [[V.call(0.5, 1), V.call(0, 1), V.call(0, 0)], [V.call(0, 0.5), V.call(0.42, 0.5)]]
		"G": return [_arc(Vector2(0.42, 0.5), 0.42, 0.5, 48, 345, 11) + [V.call(0.78, 0.44), V.call(0.48, 0.44)]]
		"H": return [[V.call(0, 0), V.call(0, 1)], [V.call(0.62, 0), V.call(0.62, 1)], [V.call(0, 0.5), V.call(0.62, 0.5)]]
		"I": return [[V.call(0, 0), V.call(0, 1)]]
		"K": return [[V.call(0, 0), V.call(0, 1)], [V.call(0.55, 1), V.call(0, 0.42)], [V.call(0.2, 0.62), V.call(0.58, 0)]]
		"L": return [[V.call(0, 1), V.call(0, 0), V.call(0.48, 0)]]
		"N": return [[V.call(0, 0), V.call(0, 1), V.call(0.64, 0), V.call(0.64, 1)]]
		"O": return [_arc(Vector2(0.42, 0.5), 0.42, 0.5, 90, 270, 8), _arc(Vector2(0.42, 0.5), 0.42, 0.5, 270, 450, 8)]
		"P": return [[V.call(0, 0), V.call(0, 1), V.call(0.3, 1)] + _arc(Vector2(0.3, 0.73), 0.26, 0.27, 60, -90, 6) + [V.call(0, 0.46)]]
		"R": return [[V.call(0, 0), V.call(0, 1), V.call(0.3, 1)] + _arc(Vector2(0.3, 0.74), 0.26, 0.26, 60, -90, 6) + [V.call(0, 0.48)], [V.call(0.26, 0.48), V.call(0.58, 0)]]
		"S": return [_arc(Vector2(0.29, 0.755), 0.28, 0.245, 32, 270, 8) + _arc(Vector2(0.29, 0.26), 0.29, 0.26, 66, -148, 8)]
		"T": return [[V.call(0, 1), V.call(0.66, 1)], [V.call(0.33, 1), V.call(0.33, 0)]]
		"U": return [[V.call(0, 1), V.call(0, 0.31)] + _arc(Vector2(0.31, 0.31), 0.31, 0.31, 200, 340, 6) + [V.call(0.62, 0.31), V.call(0.62, 1)]]
		"V": return [[V.call(0, 1), V.call(0.35, 0), V.call(0.7, 1)]]
		"Y": return [[V.call(0, 1), V.call(0.34, 0.48), V.call(0.68, 1)], [V.call(0.34, 0.48), V.call(0.34, 0)]]
		"J": return [[V.call(0.46, 1), V.call(0.46, 0.27)] + _arc(Vector2(0.23, 0.27), 0.23, 0.27, -20, -155, 6)]
		"M": return [[V.call(0, 0), V.call(0.05, 1), V.call(0.4, 0.34), V.call(0.75, 1), V.call(0.8, 0)]]
		"W": return [[V.call(0, 1), V.call(0.25, 0), V.call(0.48, 0.76), V.call(0.71, 0), V.call(0.96, 1)]]
		"X": return [[V.call(0, 1), V.call(0.62, 0)], [V.call(0.62, 1), V.call(0, 0)]]
		"&": return [[V.call(0.76, 0), V.call(0.2, 0.62)] + _arc(Vector2(0.36, 0.79), 0.21, 0.21, 200, -35, 8) + [V.call(0.16, 0.44)] + _arc(Vector2(0.32, 0.26), 0.32, 0.26, 140, 330, 8) + [V.call(0.74, 0.46)]]
	return []


# A letter's outline for a pen of radius r: [shapes without holes, where it was cut in two to get rid of them].
static func glyph(ch: String, r: float, fine := 26.0) -> Array:
	var key := "%s%.3f %.0f" % [ch, r, fine]
	if _glyphs.has(key):
		return _glyphs[key]
	var big := fine   # (Clipper rounds corners by a fixed amount: the bigger it draws, the rounder they come out)
	var outer: Array = []
	var holes: Array = []
	for l: Array in _strokes(ch):
		var line := PackedVector2Array()
		for p: Vector2 in l:
			line.append(p * big)
		var pen := []
		var own := []
		for q: PackedVector2Array in Geometry2D.offset_polyline(line, r * big, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
			if Geometry2D.is_polygon_clockwise(q):
				own.append(q)
			else:
				pen.append(q)
		for q: PackedVector2Array in pen:
			var left := []
			for h: PackedVector2Array in holes:   # (a stroke across an earlier hole fills part of it)
				var hh := h.duplicate()
				hh.reverse()
				for w: PackedVector2Array in Geometry2D.clip_polygons(hh, q):
					w.reverse()
					left.append(w)
			holes = left
			var all := [q]
			for o: PackedVector2Array in outer:
				var got := []
				for a: PackedVector2Array in all:
					for w: PackedVector2Array in Geometry2D.merge_polygons(a, o):
						if Geometry2D.is_polygon_clockwise(w):
							holes.append(w)
						else:
							got.append(w)
				all = got
			outer = all
		holes.append_array(own)
	var out := []
	var cut := -99.0
	if holes.is_empty():
		out = outer
	else:
		var x := 0.0
		for h: PackedVector2Array in holes:
			var lo := INF
			var hi := -INF
			for p in h:
				lo = minf(lo, p.x)
				hi = maxf(hi, p.x)
			x += (lo + hi) * 0.5 / holes.size()
		cut = x / big
		for half: PackedVector2Array in [PackedVector2Array([Vector2(-99, -99), Vector2(x, -99), Vector2(x, 199), Vector2(-99, 199)]), PackedVector2Array([Vector2(x, -99), Vector2(199, -99), Vector2(199, 199), Vector2(x, 199)])]:
			for o: PackedVector2Array in outer:
				var bits := Geometry2D.intersect_polygons(o, half)
				for h: PackedVector2Array in holes:
					var hh := h.duplicate()
					hh.reverse()
					var next := []
					for b: PackedVector2Array in bits:
						next.append_array(Geometry2D.clip_polygons(b, hh))
					bits.assign(next)
				out.append_array(bits)
	var res := []
	for o: PackedVector2Array in out:
		var p := PackedVector2Array()
		for v in o:
			v /= big
			if p.is_empty() or p[-1].distance_to(v) > 0.004:
				p.append(v)
		if p.size() > 2 and p[0].distance_to(p[-1]) < 0.004:
			p.remove_at(p.size() - 1)
		res.append(p)
	_glyphs[key] = [res, cut]
	return _glyphs[key]

