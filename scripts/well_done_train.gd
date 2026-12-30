# The Hot Line: the little train of the map Well Done (well_done_pieces.gd "wd_train"). It goes round and round the kitchen on the shelf high on
# the walls: a stove of an engine with horns, a scuttle of embers, and behind it whatever hell's kitchen has standing about: a stockpot,
# a tin of red chilies, a toast rack, a cheese, a bread bin with a tail and a lantern.
#
# Origin: the middle of the loop, y = 0 the top of what it lies on. Any size: the track is laid again (never stretched), INSET from the edge.
# Look 1 is for a shelf round a room, SHELF deep: it brings the shelf's rounded corners (an engine can't take a square one) with
# their brackets, and the brass rail along its edge.
#
# Scenery: nobody can be it, touch it or stand in its way (the shelf's solid slopes: well_done_pieces.gd). It goes by the clock all games share
# (rides.gd host_now), so everybody sees it in the same place and nothing is sent. No light of its own, no shadow.
# It rattles softly (Dec 29), out of the middle of the train and only for who is near: the same loop at the same place for everybody, whoever is about.
# And about once a lap it whistles, a real steam whistle, out of the engine: by the same clock, so everybody hears it at the same moment.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const BM = preload("res://scripts/butcher_meat.gd")
const W = preload("res://scripts/well_done_shapes.gd")

const UNIT := Vector3(6.0, 0.5, 6.0)       # at size 1
const SHELF := 0.28                        # how deep a wall's shelf is (well_done_shapes.gd _plate_rail)
const INSET := 0.135                       # the track's middle from the edge
const BEND := 0.6                          # its curves
const RAIL := 0.27                         # the brass rail from the edge
const HEAD := 0.058                        # the top of the rails
const GAUGE := 0.054                       # each rail from the middle
const SPEED := 0.85                        # m/s (a first guess: a lap of the kitchen takes 1 min 48 s)
const GROWN := 1.2                         # the cars are drawn at 1 and shown this big
const LOUD := -6.0                         # dB, its rattle, a quiet file (first guesses, these three: the shelf is 3.75 m up, nobody's ear gets nearer than 2.5)
const NEAR := 3.0                          # m: as loud as that so near...
const HEARD := 10.0                        # ...and no further than this
const WHISTLES := 100.0                    # s from one whistle to the next (a first guess): not quite a lap, so it is never twice at the same corner
const WHISTLE_LOUD := -9.0                 # dB
const WHISTLE_HEARD := 24.0                # m (a first guess): much further than the rattle, or hardly anybody would ever hear it
const TIE := 0.17                          # m from one tie to the next

const OX := Color(0.5, 0.07, 0.055, 1.0)
const BLACK := Color(0.085, 0.08, 0.082, 1.0)
const GLOW := Color(1.0, 0.5, 0.14, 0.75)
const BONE := Color(0.92, 0.86, 0.72)
const BUTCHER := Color(0.6, 0.38, 0.2)

# The cars, front to back: [who, half its length between the couplings, half its wheelbase], in meters as drawn.
const CARS := [["engine", 0.225, 0.06], ["scuttle", 0.13, 0.06], ["pot", 0.145, 0.075], ["chilies", 0.15, 0.08], ["toast", 0.145, 0.075], ["cheese", 0.145, 0.075], ["bin", 0.165, 0.085]]
const THROW := 0.011                       # how far the engine's rods go round


# ---------------------------------------------------------------- the line it runs on

# The loop for a room `w` by `d`: a rectangle with round corners, counted along its middle, seen from above against the clock.
class Line extends RefCounted:
	var half := Vector2.ONE       # from the middle to the straight's line
	var r := BEND
	var long := 1.0
	var _runs := []               # [length, where it starts, its way, turn (+-1 / r or 0)]

	func _init(w: float, d: float, inset := INSET, bend := BEND) -> void:
		r = bend
		half = Vector2(maxf(w * 0.5 - inset, bend + 0.05), maxf(d * 0.5 - inset, bend + 0.05))
		var at := Vector2(-(half.x - r), half.y)     # the front straight, going +x
		var way := Vector2(1, 0)
		long = 0.0
		for i in 4:
			var run := 2.0 * ((half.x if i % 2 == 0 else half.y) - r)
			_runs.append([run, at, way, 0.0])
			at += way * run
			_runs.append([PI * 0.5 * r, at, way, 1.0])
			var left := Vector2(way.y, -way.x)       # (z is down the page: left of +x is -z)
			at += (way + left) * r
			way = left
			long += run + PI * 0.5 * r

	# [where, its way] s meters along, `out` meters to the right of it.
	func at(s: float, out := 0.0) -> Array:
		s = fposmod(s, long)
		for e: Array in _runs:
			if s <= float(e[0]) or e == _runs[-1]:
				var way: Vector2 = e[2]
				var p: Vector2 = e[1]
				var left := Vector2(way.y, -way.x)
				if float(e[3]) > 0.0:
					var a := minf(s, float(e[0])) / r
					p += (way * sin(a) + left * (1.0 - cos(a))) * r
					way = way * cos(a) + left * sin(a)
					left = Vector2(way.y, -way.x)
				else:
					p += way * s
				p -= left * out
				return [Vector3(p.x, 0.0, p.y), Vector3(way.x, 0.0, way.y)]
			s -= float(e[0])
		return [Vector3.ZERO, Vector3.RIGHT]

	# Where it has to be cut to be drawn: the ends of the straights, and `n` steps round each corner.
	func cuts(n: int) -> Array:
		var out := []
		var s := 0.0
		for e: Array in _runs:
			var parts := n if float(e[3]) > 0.0 else maxi(ceili(float(e[0]) / 20.0), 1)
			for i in range(1, parts):
				out.append(s + float(e[0]) * i / parts)
			s += float(e[0])
			out.append(s)
		out.push_front(0.0)
		return out


# ---------------------------------------------------------------- the track

static func track(k: Dictionary, w: float, d: float, look: int) -> void:
	var l := Line.new(w, d)
	var cuts := l.cuts(9)
	var bed := FK.s(k, "x_stave")
	var pepper := FK.s(k, "x_corns")
	var steel := FK.s(k, "x_steel")
	# a butcher's block for a roadbed, its upper edges cut off, peppercorns for ballast
	_strip(bed, l, cuts, [Vector2(-0.098, 0.0), Vector2(-0.098, 0.026), Vector2(-0.092, 0.032), Vector2(-0.08, 0.032)], W.al(BUTCHER, 1.0))
	_strip(bed, l, cuts, [Vector2(0.08, 0.032), Vector2(0.092, 0.032), Vector2(0.098, 0.026), Vector2(0.098, 0.0)], W.al(BUTCHER, 1.0))
	_strip(pepper, l, cuts, [Vector2(-0.08, 0.032), Vector2(-0.07, 0.0385), Vector2(0.07, 0.0385), Vector2(0.08, 0.032)], Color(0.2, 0.17, 0.15))
	for sg: float in [-1.0, 1.0]:
		var x := sg * GAUGE
		_strip(steel, l, cuts, [Vector2(x - 0.0055, 0.04), Vector2(x - 0.0035, HEAD - 0.002), Vector2(x - 0.0035, HEAD), Vector2(x + 0.0035, HEAD), Vector2(x + 0.0035, HEAD - 0.002), Vector2(x + 0.0055, 0.04)], W.al(W.STEEL, 0.7))
	# the ties: long matches, red at both ends
	var wood := FK.s(k, "x_beam")
	var red := FK.s(k, "x_paint")
	var n := maxi(roundi(l.long / TIE), 8)
	for i in n:
		var e := l.at(l.long * (i + 0.5) / n)
		var way: Vector3 = e[1]
		var xf := Transform3D(Basis(way, Vector3.UP, way.cross(Vector3.UP)), e[0])
		var tint := 0.92 + 0.16 * fposmod(i * 0.618, 1.0)
		_stick(wood, xf, 0.0062, 0.0385, 0.0475, -0.062, 0.062, Color(0.83 * tint, 0.66 * tint, 0.42 * tint), false)
		for sg: float in [-1.0, 1.0]:
			_stick(red, xf, 0.0075, 0.0385, 0.049, sg * 0.067 - 0.0075, sg * 0.067 + 0.0075, Color(0.62, 0.09, 0.06, 0.4), true, sg)
	if look == 1:
		_corners(k, l, w, d)
		var rail := Line.new(w, d, RAIL, BEND - (RAIL - INSET))
		_gallery(k, rail)


# A band drawn along the line: prof [out, up], left to right as one looks along it.
static func _strip(st: SurfaceTool, l: Line, cuts: Array, prof: Array, col: Color) -> void:
	var across := 0.0
	for j in prof.size() - 1:
		var p: Vector2 = prof[j]
		var q: Vector2 = prof[j + 1]
		var wide := p.distance_to(q)
		for i in cuts.size() - 1:
			var a := l.at(float(cuts[i]) + 0.00001, p.x)
			var b := l.at(float(cuts[i + 1]) - 0.00001, p.x)
			var c := l.at(float(cuts[i + 1]) - 0.00001, q.x)
			var e := l.at(float(cuts[i]) + 0.00001, q.x)
			var way: Vector3 = (a[1] as Vector3) + (b[1] as Vector3)
			var right := way.normalized().cross(Vector3.UP)
			var out := right * (p.y - q.y) + Vector3.UP * (q.x - p.x)
			FK.grp(st, 0.31 + 0.09 * j)
			var u0 := fposmod(float(cuts[i]), 20.0)   # (over 50 m along is a board's sawn end to its shader)
			var u1 := u0 + float(cuts[i + 1]) - float(cuts[i])
			FK.quad(st, [(a[0] as Vector3) + Vector3.UP * p.y, col, Vector2(u0, across)], [(b[0] as Vector3) + Vector3.UP * p.y, col, Vector2(u1, across)],
					[(c[0] as Vector3) + Vector3.UP * q.y, col, Vector2(u1, across + wide)], [(e[0] as Vector3) + Vector3.UP * q.y, col, Vector2(u0, across + wide)], out)
		across += wide


# A tie or its head: top, two long sides, and (tip) its outer end. x along the line, z across it.
static func _stick(st: SurfaceTool, xf: Transform3D, hx: float, y0: float, y1: float, z0: float, z1: float, col: Color, tip: bool, sg := 1.0) -> void:
	FK.grp(st, fposmod(xf.origin.x * 3.1 + xf.origin.z * 5.7, 1.0))
	var v := func(x: float, y: float, z: float) -> Array:
		return [xf * Vector3(x, y, z), col, Vector2(z, x + y)]
	FK.quad(st, v.call(-hx, y1, z0), v.call(hx, y1, z0), v.call(hx, y1, z1), v.call(-hx, y1, z1), Vector3.UP)
	for s: float in [-1.0, 1.0]:
		FK.quad(st, v.call(s * hx, y0, z0), v.call(s * hx, y0, z1), v.call(s * hx, y1, z1), v.call(s * hx, y1, z0), xf.basis.x * s)
	if tip:
		var z := z1 if sg > 0.0 else z0
		FK.quad(st, v.call(-hx, y0, z), v.call(hx, y0, z), v.call(hx, y1, z), v.call(-hx, y1, z), xf.basis.z * sg)


# The shelf's rounded corners: what lies between its two front edges and the curve, 4 cm of steel as the shelf is, on a bracket.
static func _corners(k: Dictionary, l: Line, w: float, d: float) -> void:
	var st := FK.s(k, "x_steel")
	var col := W.al(W.STEEL, 0.2)
	var r := BEND - (SHELF - INSET)
	for c in 4:
		var sx := 1.0 if c in [0, 1] else -1.0
		var sz := 1.0 if c in [0, 3] else -1.0
		var in_x := w * 0.5 - SHELF
		var in_z := d * 0.5 - SHELF
		var v := func(x: float, y: float, z: float) -> Vector3:
			return Vector3(sx * x, y, sz * z)
		var mid := Vector2(in_x - r, in_z - r)
		var n := 9
		for i in n:
			var a0 := PI * 0.5 * i / n
			var a1 := PI * 0.5 * (i + 1) / n
			var p := mid + Vector2(cos(a0), sin(a0)) * r
			var q := mid + Vector2(cos(a1), sin(a1)) * r
			for y: float in [0.0, -0.04]:
				FK.grp(st, 0.4)
				FK.tri(st, [v.call(in_x, y, in_z), col, Vector2(in_x, in_z)], [v.call(p.x, y, p.y), col, p], [v.call(q.x, y, q.y), col, q], Vector3.UP if y == 0.0 else Vector3.DOWN)
			FK.quad(st, [v.call(p.x, 0.0, p.y), col, Vector2(r * a0, 0.0)], [v.call(q.x, 0.0, q.y), col, Vector2(r * a1, 0.0)], [v.call(q.x, -0.04, q.y), col, Vector2(r * a1, 0.04)], [v.call(p.x, -0.04, p.y), col, Vector2(r * a0, 0.04)],
					v.call(-cos((a0 + a1) * 0.5), 0.0, -sin((a0 + a1) * 0.5)))
		# the bracket, out of the corner
		var hx := w * 0.5
		var hz := d * 0.5
		var pts := []
		for e: Array in [[0.02, -0.34], [0.06, -0.22], [0.2, -0.1], [0.36, -0.047]]:
			pts.append(v.call(hx - float(e[0]), e[1], hz - float(e[0])))
		FK.sweep(st, pts, [0.013, 0.013, 0.013, 0.011], W.al(W.DARK_STEEL, 0.3), 8)


# The brass rail along the shelf's edge, on little posts.
static func _gallery(k: Dictionary, l: Line) -> void:
	var st := FK.s(k, "x_steel")
	var col := W.al(W.BRASS, 0.7)
	var pts := []
	for s: float in l.cuts(9):
		pts.append((l.at(s)[0] as Vector3) + Vector3(0, 0.072, 0))
	pts.append(pts[1])      # (once round and a step over itself: the joint is inside)
	pts.pop_back()
	var rad := []
	rad.resize(pts.size())
	rad.fill(0.008)
	FK.sweep(st, pts, rad, col, 6, 0.0, Vector3.UP, false)
	var n := maxi(roundi(l.long / 0.75), 4)
	for i in n:
		var p: Vector3 = l.at(l.long * (i + 0.5) / n)[0]
		FK.sweep(st, [p, p + Vector3(0, 0.07, 0)], [0.006, 0.006], W.al(W.BRASS, 0.6), 6, 0.0, Vector3.RIGHT, false)


# ---------------------------------------------------------------- the cars. +x is forward, y = 0 the top of the rails, z across.

static func car(k: Dictionary, what: String) -> void:
	match what:
		"engine": _engine(k)
		"rods": _rods(k)
		"scuttle": _scuttle(k)
		"pot": _pot(k)
		"chilies": _chilies(k)
		"toast": _toast(k)
		"cheese": _cheese(k)
		"bin": _bin(k)


# A pair of wheels: lids, so nobody sees that they don't turn, shut on the inside too (one looks at the far ones under and between the cars).
static func _wheels(k: Dictionary, x: float, r: float, col: Color) -> void:
	var st := FK.s(k, "x_steel")
	for sg: float in [-1.0, 1.0]:
		FK.into(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * sg), Vector3(x, r, sg * 0.0405)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.0, -0.002, W.al(W.DARK_STEEL, 0.4)], [r + 0.0035, -0.002, null, true], [r + 0.0035, 0.0, null, true], [r, 0.0005, W.al(W.STEEL, 0.7)], [r, 0.0095, null, true], [r * 0.8, 0.0105, col], [r * 0.3, 0.0095], [r * 0.22, 0.013, W.al(W.BRASS, 0.6)], [0.0, 0.0135]], 12))
	FK.sweep(st, [Vector3(x, r, -0.04), Vector3(x, r, 0.04)], [0.004, 0.004], W.al(W.DARK_STEEL, 0.3), 6, 0.0, Vector3.RIGHT, false)


# What every wagon stands on: a black frame, two pairs of wheels, a hook at each end.
static func _under(k: Dictionary, half: float, base: float, deck := true) -> void:
	F.board(FK.s(k, "x_lacquer"), Vector3(0, 0.036, 0), Vector3(half * 2.0 - 0.034, 0.012, 0.062), BLACK, 0, 0.002, 0.0)
	for sg: float in [-1.0, 1.0]:
		_wheels(k, sg * base, 0.0205, W.al(OX, 0.4))
		F.board(FK.s(k, "x_steel"), Vector3(sg * (half - 0.0105), 0.034, 0), Vector3(0.019, 0.005, 0.007), W.al(W.STEEL, 0.5), 0, 0.001, 0.0)
		F.board(FK.s(k, "x_lacquer"), Vector3(sg * (half - 0.021), 0.037, 0), Vector3(0.006, 0.018, 0.104), BLACK, 2, 0.002, 0.0)
	if deck:
		F.board(FK.s(k, "x_stave"), Vector3(0, 0.0465, 0), Vector3(half * 2.0 - 0.036, 0.009, 0.118), W.al(BUTCHER, 1.0), 0, 0.002, 0.004)


# Turned round x instead of y: the foot of the profile at the back.
static func _along(x: float, y: float) -> Transform3D:
	return Transform3D(Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)), Vector3(x, y, 0))


static func _engine(k: Dictionary) -> void:
	var st := FK.s(k, "x_steel")
	var la := FK.s(k, "x_lacquer")
	var en := FK.s(k, "x_ware_enamel")
	var cu := FK.s(k, "x_ware_metal")
	var lit := FK.s(k, "w_lit")
	F.board(la, Vector3(-0.005, 0.046, 0), Vector3(0.36, 0.014, 0.066), BLACK, 0, 0.002, 0.0)
	for x: float in [-0.06, 0.0, 0.06]:
		_wheels(k, x, 0.029, W.al(OX, 0.4))
	_wheels(k, 0.135, 0.0185, W.al(OX, 0.4))
	_wheels(k, -0.14, 0.0185, W.al(OX, 0.4))
	# the boiler: a copper stockpot on its side, brass hoops round it, its lid the front
	FK.into(cu, _along(-0.07, 0.112), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.05, -0.004, W.al(W.COPPER, 0.85)], [0.052, 0.004], [0.052, 0.2], [0.055, 0.203, null, true], [0.055, 0.208], [0.052, 0.211]], 24))
	for x: float in [-0.03, 0.03, 0.09]:
		FK.into(st, _along(x, 0.112), func(t: SurfaceTool) -> void: FK.turn(t, [[0.052, -0.005, W.al(W.BRASS, 0.7)], [0.0538, -0.004], [0.0538, 0.004], [0.052, 0.005]], 24))
	FK.into(cu, _along(0.141, 0.112), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.0505, 0.0, W.al(Color(0.3, 0.29, 0.3), 0.6)], [0.0545, 0.0, null, true], [0.0545, 0.004, null, true], [0.046, 0.011], [0.03, 0.018], [0.012, 0.021], [0.006, 0.022, W.al(W.BRASS, 1.0), true], [0.006, 0.029], [0.011, 0.032], [0.011, 0.037], [0.0, 0.04]], 24))
	for sg: float in [-1.0, 1.0]:   # the pot's handles, and the footboards with their edge
		FK.sweep(st, [Vector3(0.122, 0.126, sg * 0.05), Vector3(0.122, 0.13, sg * 0.066), Vector3(0.1, 0.13, sg * 0.071), Vector3(0.078, 0.13, sg * 0.066), Vector3(0.078, 0.126, sg * 0.05)], [0.004, 0.0035, 0.0035, 0.0035, 0.004], W.al(W.BRASS, 0.7), 7)
		F.board(st, Vector3(0.04, 0.0745, sg * 0.0575), Vector3(0.19, 0.004, 0.026), W.al(W.DARK_STEEL, 0.3), 0, 0.001, 0.0)
		F.board(la, Vector3(0.04, 0.0695, sg * 0.0695), Vector3(0.19, 0.01, 0.003), OX, 0, 0.001, 0.0)
		for x: float in [-0.03, 0.11]:
			F.board(la, Vector3(x, 0.062, sg * 0.05), Vector3(0.006, 0.022, 0.012), BLACK, 1, 0.001, 0.0)
		BM.horn(FK.s(k, "x_bone"), Vector3(0.128, 0.155, sg * 0.026), Vector3(0.15, 1.0, sg * 0.75), Vector3(0.35, 0.3, -sg * 1.1), 0.068, 0.0095, Color(0.2, 0.12, 0.09), BONE, 7, 8)
	# the lamp between the horns
	FK.into(st, _along(0.118, 0.1795), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0, 0.0, W.al(W.BRASS, 0.7)], [0.011, 0.003], [0.0155, 0.012], [0.0155, 0.022], [0.0135, 0.022, null, true], [0.0125, 0.018]], 14))
	FK.into(lit, _along(0.1365, 0.1795), func(t: SurfaceTool) -> void: FK.disc(t, 0.0126, 0.0, Color(1.0, 0.86, 0.55, 0.9), 14, true, 0.0, Callable(), 0.004))
	F.board(st, Vector3(0.128, 0.165, 0), Vector3(0.012, 0.008, 0.014), W.al(W.BRASS, 0.5), 1, 0.001, 0.0)
	# the stovepipe with its flared cap, embers down in it
	FK.into(FK.s(k, "x_iron"), Transform3D(Basis(), Vector3(0.072, 0.16, 0)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.021, 0.0, Color(0.14, 0.135, 0.135, 0.6)], [0.0165, 0.007], [0.0155, 0.05], [0.0175, 0.053, null, true], [0.0175, 0.058], [0.0155, 0.061, null, true], [0.026, 0.083], [0.0275, 0.087], [0.024, 0.088, null, true], [0.014, 0.066]], 16))
	FK.into(FK.s(k, "x_hot"), Transform3D(Basis(), Vector3(0.072, 0.2275, 0)), func(t: SurfaceTool) -> void: FK.disc(t, 0.0145, 0.0, Color(1, 1, 1, 0.8), 12))
	# a dish cover for a dome
	FK.into(cu, Transform3D(Basis(), Vector3(0.0, 0.158, 0)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.027, 0.0, W.al(Color(0.78, 0.79, 0.81), 1.0)], [0.029, 0.003], [0.0265, 0.007], [0.0245, 0.017], [0.017, 0.027], [0.004, 0.0315], [0.0035, 0.034, W.al(W.BRASS, 1.0), true], [0.0065, 0.037], [0.0065, 0.04], [0.0, 0.0425]], 18))
	# the cab: a stove, its oven door aglow on either side; lit windows over it, a black roof
	F.board(en, Vector3(-0.115, 0.0935, 0), Vector3(0.094, 0.081, 0.126), OX, 1, 0.004, 0.006)
	F.board(en, Vector3(-0.115, 0.163, 0), Vector3(0.088, 0.058, 0.118), OX, 1, 0.003, 0.006)
	F.board(st, Vector3(-0.115, 0.135, 0), Vector3(0.099, 0.005, 0.131), W.al(W.BRASS, 0.6), 0, 0.001, 0.0)
	for sg: float in [-1.0, 1.0]:
		var side := Basis() if sg > 0.0 else Basis(Vector3.UP, PI)
		F.board(la, Vector3(-0.115, 0.096, sg * 0.0635), Vector3(0.062, 0.05, 0.004), BLACK, 0, 0.0015, 0.0)
		FK.into(FK.s(k, "x_hot"), Transform3D(side, Vector3(-0.115, 0.093, sg * 0.0661)), func(t: SurfaceTool) -> void: _pane(t, 0.046, 0.028, Color(1, 1, 1, 0.85)))
		for i in 4:
			F.board(la, Vector3(-0.132 + 0.0113 * i, 0.093, sg * 0.067), Vector3(0.0032, 0.03, 0.003), BLACK, 1, 0.0008, 0.0)
		FK.sweep(st, [Vector3(-0.139, 0.114, sg * 0.0705), Vector3(-0.091, 0.114, sg * 0.0705)], [0.0022, 0.0022], W.al(W.BRASS, 0.7), 6)
		F.board(la, Vector3(-0.115, 0.165, sg * 0.0595), Vector3(0.054, 0.036, 0.003), BLACK, 0, 0.001, 0.0)
		FK.into(lit, Transform3D(side, Vector3(-0.115, 0.165, sg * 0.0615)), func(t: SurfaceTool) -> void: _pane(t, 0.045, 0.027, GLOW))
		F.board(la, Vector3(-0.115, 0.165, sg * 0.062), Vector3(0.0028, 0.03, 0.002), BLACK, 1, 0.0006, 0.0)
	_arched(la, -0.172, -0.054, 0.192, 0.072, 0.017, 0.006, BLACK)
	FK.into(st, Transform3D(Basis(), Vector3(-0.115, 0.214, 0)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.007, 0.0, W.al(W.BRASS, 0.7)], [0.005, 0.006], [0.0065, 0.011], [0.0, 0.016]], 10))
	# in front, a fork for whatever stands on the line
	F.board(la, Vector3(0.182, 0.036, 0), Vector3(0.01, 0.022, 0.11), OX, 2, 0.002, 0.0)
	F.board(la, Vector3(0.172, 0.043, 0), Vector3(0.02, 0.01, 0.05), BLACK, 0, 0.002, 0.0)
	for i in 5:
		var z := -0.044 + 0.022 * i
		var far := 0.232 - 0.24 * absf(z)
		FK.sweep(st, [Vector3(0.184, 0.034, z), Vector3(0.198, 0.02, z * 1.04), Vector3(lerpf(0.198, far, 0.6), 0.0105, z * 1.06), Vector3(far, 0.009, z * 1.06)], [0.0042, 0.0036, 0.003, 0.0012], W.al(W.STEEL, 0.8), 7)
	F.board(FK.s(k, "x_steel"), Vector3(-0.2, 0.034, 0), Vector3(0.05, 0.005, 0.007), W.al(W.STEEL, 0.5), 0, 0.001, 0.0)


# An upright pane facing +z, its middle at the origin.
static func _pane(st: SurfaceTool, w: float, h: float, col: Color) -> void:
	FK.grp(st, 0.2)
	var q := []
	for p: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		q.append([Vector3(p.x * w, p.y * h, 0), col, Vector2(p.x * w, p.y * h)])
	FK.quad(st, q[0], q[1], q[2], q[3], Vector3.BACK)


# A roof bowed across the car: from x0 to x1, `half` wide to either side, its eaves at y, `rise` high, `t` thick.
static func _arched(st: SurfaceTool, x0: float, x1: float, y: float, half: float, rise: float, t: float, col: Color) -> void:
	var n := 8
	FK.grp(st, 0.6)
	var at := func(i: int, up: float) -> Vector2:
		var a := -1.0 + 2.0 * i / n
		return Vector2(a * half, y + rise * (1.0 - a * a) + up)
	for i in n:
		var p: Vector2 = at.call(i, 0.0)
		var q: Vector2 = at.call(i + 1, 0.0)
		for up: float in [0.0, t]:
			var out := Vector3(0, q.x - p.x, p.y - q.y) * (1.0 if up > 0.0 else -1.0)
			FK.quad(st, [Vector3(x0, p.y + up, p.x), col, Vector2(x0, p.x)], [Vector3(x1, p.y + up, p.x), col, Vector2(x1, p.x)], [Vector3(x1, q.y + up, q.x), col, Vector2(x1, q.x)], [Vector3(x0, q.y + up, q.x), col, Vector2(x0, q.x)], out)
		for x: float in [x0, x1]:
			FK.quad(st, [Vector3(x, p.y, p.x), col, Vector2(p.x, 0)], [Vector3(x, q.y, q.x), col, Vector2(q.x, 0)], [Vector3(x, q.y + t, q.x), col, Vector2(q.x, t)], [Vector3(x, p.y + t, p.x), col, Vector2(p.x, t)], Vector3(signf(x - (x0 + x1) * 0.5), 0, 0))
	for sg: float in [-1.0, 1.0]:
		var z := sg * half
		FK.quad(st, [Vector3(x0, y, z), col, Vector2(x0, 0)], [Vector3(x1, y, z), col, Vector2(x1, 0)], [Vector3(x1, y + t, z), col, Vector2(x1, t)], [Vector3(x0, y + t, z), col, Vector2(x0, t)], Vector3(0, 0, sg))


# The engine's side rods: they go round with the wheels (Train._process).
static func _rods(k: Dictionary) -> void:
	var st := FK.s(k, "x_steel")
	for sg: float in [-1.0, 1.0]:
		F.board(st, Vector3(0, 0.029, sg * 0.0575), Vector3(0.136, 0.0075, 0.0035), W.al(W.STEEL, 0.9), 0, 0.001, 0.0)
		for x: float in [-0.06, 0.0, 0.06]:
			FK.into(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * sg), Vector3(x, 0.029, sg * 0.0555)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0062, 0.0, W.al(W.BRASS, 0.7)], [0.0062, 0.0055], [0.0, 0.0065]], 10))


# The tender: a coal scuttle of red enamel, heaped with embers, and the line's name on it.
static func _scuttle(k: Dictionary) -> void:
	_under(k, 0.13, 0.06, false)
	var en := FK.s(k, "x_ware_enamel")
	var st := FK.s(k, "x_steel")
	F.board(en, Vector3(0, 0.079, 0), Vector3(0.212, 0.074, 0.122), OX, 0, 0.004, 0.006)
	for sg: float in [-1.0, 1.0]:
		F.board(st, Vector3(0, 0.1185, sg * 0.0595), Vector3(0.218, 0.007, 0.008), W.al(W.BRASS, 0.6), 0, 0.002, 0.0)
		F.board(st, Vector3(sg * 0.1045, 0.1185, 0), Vector3(0.008, 0.0068, 0.111), W.al(W.BRASS, 0.6), 2, 0.002, 0.0)
		W.word(FK.s(k, "x_gilt"), "HOT LINE", Transform3D(Basis() if sg > 0.0 else Basis(Vector3.UP, PI), Vector3(0, 0.079, sg * 0.0615)), Vector3.ZERO, 0.026, W.GILT, 0.178)
	var hot := FK.s(k, "x_hot")
	var rng := RandomNumberGenerator.new()
	rng.seed = 666
	for i in 20:
		var x := -0.084 + 0.168 * fposmod(i * 0.382, 1.0)
		var z := -0.04 + 0.08 * fposmod(i * 0.618 + 0.3, 1.0)
		var up := 0.022 * (1.0 - pow(absf(x) / 0.1, 2.0)) * (1.0 - pow(absf(z) / 0.055, 2.0))
		FK.chunk(hot, Vector3(x, 0.117 + up, z), Vector3(rng.randf_range(0.022, 0.032), rng.randf_range(0.018, 0.026), rng.randf_range(0.02, 0.03)), 0.006, Color(1, 1, 1, rng.randf_range(0.25, 1.0)),
				Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)), rng.randf(), 2)


# A stockpot of copper with its lid on, chained down by the lid's knob to nothing at all.
static func _pot(k: Dictionary) -> void:
	_under(k, 0.145, 0.075)
	var cu := FK.s(k, "x_ware_metal")
	var st := FK.s(k, "x_steel")
	FK.into(cu, Transform3D(Basis(), Vector3(-0.008, 0.0515, 0)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.05, 0.0, W.al(W.COPPER, 0.85)], [0.0545, 0.004], [0.0555, 0.078], [0.058, 0.08, null, true], [0.058, 0.084], [0.0555, 0.086], [0.0, 0.0855, null, true]], 26))
	FK.into(cu, Transform3D(Basis(Vector3.BACK, 0.05), Vector3(-0.008, 0.139, 0)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.0, 0.0005, W.al(W.COPPER, 0.95)], [0.0555, 0.0, null, true], [0.057, 0.002], [0.055, 0.0045], [0.035, 0.012], [0.01, 0.0155], [0.005, 0.017, W.al(W.BRASS, 1.0), true], [0.005, 0.023], [0.01, 0.026], [0.01, 0.031], [0.0, 0.033]], 26))
	for sg: float in [-1.0, 1.0]:
		var x := -0.008 + sg * 0.054
		FK.sweep(st, [Vector3(x, 0.112, -0.018), Vector3(x + sg * 0.014, 0.115, -0.018), Vector3(x + sg * 0.019, 0.115, 0.0), Vector3(x + sg * 0.014, 0.115, 0.018), Vector3(x, 0.112, 0.018)], [0.004, 0.0035, 0.0035, 0.0035, 0.004], W.al(W.BRASS, 0.7), 7)
	# salt and pepper see it off
	for e: Array in [[0.112, -0.034, 0.92], [0.112, 0.034, 0.16]]:
		var c := Color(float(e[2]), float(e[2]) * 0.98, float(e[2]) * 0.94, 1.0)
		FK.into(FK.s(k, "x_ware_china"), Transform3D(Basis(), Vector3(e[0], 0.0512, e[1])), func(t: SurfaceTool) -> void: FK.turn(t, [[0.012, 0.0, c], [0.013, 0.003], [0.009, 0.028]], 12))
		FK.into(st, Transform3D(Basis(), Vector3(e[0], 0.0785, e[1])), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0095, 0.0, W.al(W.STEEL, 0.7)], [0.0095, 0.005], [0.006, 0.011], [0.0, 0.0125]], 12))


# A black roasting tin of red chilies.
static func _chilies(k: Dictionary) -> void:
	_under(k, 0.15, 0.08)
	var en := FK.s(k, "x_ware_enamel")
	for sg: float in [-1.0, 1.0]:
		F.board(en, Vector3(0, 0.0735, sg * 0.055), Vector3(0.246, 0.044, 0.005), Color(0.13, 0.125, 0.13, 1.0), 0, 0.0015, 0.004)
		F.board(en, Vector3(sg * 0.1205, 0.0735, 0), Vector3(0.005, 0.0438, 0.105), Color(0.13, 0.125, 0.13, 1.0), 2, 0.0015, 0.004)
	var ring := []
	for a: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		for j in 4:
			var t := PI * 0.5 * j / 3.0 + (0.0 if a == Vector2(1, 1) else PI * 0.5 if a == Vector2(-1, 1) else PI if a == Vector2(-1, -1) else PI * 1.5)
			ring.append(Vector3(a.x * 0.111 + cos(t) * 0.012, 0.0965, a.y * 0.046 + sin(t) * 0.012))
	ring.append(ring[0])
	var rad := []
	rad.resize(ring.size())
	rad.fill(0.0034)
	FK.sweep(FK.s(k, "x_steel"), ring, rad, W.al(W.STEEL, 0.4), 6, 0.0, Vector3.UP, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var red := FK.s(k, "x_moist")
	var green := FK.s(k, "x_moist")
	for i in 26:
		var x := -0.094 + 0.188 * fposmod(i * 0.382 + 0.1, 1.0)
		var z := -0.034 + 0.068 * fposmod(i * 0.618, 1.0)
		var y := 0.078 + 0.02 * (1.0 - pow(absf(x) / 0.12, 2.0)) * (1.0 - pow(absf(z) / 0.06, 2.0)) + (0.014 if i > 16 else 0.0)
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), rng.randf_range(-0.1, 0.25), sin(a))
		if absf(x + d.x * 0.03) > 0.108:
			d.x = -d.x
		if absf(z + d.z * 0.03) > 0.042:
			d.z *= 0.25
		var bend := d.cross(Vector3.UP).normalized() * rng.randf_range(-0.012, 0.012)
		var at := Vector3(x, y, z) - d * 0.024
		var c := Color(0.78, 0.07, 0.035).lerp(Color(0.9, 0.24, 0.05), rng.randf() * 0.5)
		FK.sweep(red, [at, at + d * 0.012 + bend * 0.7, at + d * 0.03 + bend, at + d * 0.05 + bend * 0.4], [0.0062, 0.0072, 0.0052, 0.0008], c, 7)
		FK.sweep(green, [at - d * 0.011 - bend * 0.3, at - d * 0.001], [0.0014, 0.0045], Color(0.24, 0.42, 0.12), 5)


# Six slices in a wire rack, one of them done the way the house likes it.
static func _toast(k: Dictionary) -> void:
	_under(k, 0.145, 0.075)
	var st := FK.s(k, "x_steel")
	for sg: float in [-1.0, 1.0]:
		FK.sweep(st, [Vector3(-0.112, 0.056, sg * 0.03), Vector3(0.112, 0.056, sg * 0.03)], [0.003, 0.003], W.al(W.BRASS, 0.7), 6)
	for i in 7:
		var x := -0.105 + 0.035 * i
		FK.sweep(st, [Vector3(x, 0.055, -0.032), Vector3(x, 0.1, -0.04), Vector3(x, 0.122, -0.026), Vector3(x, 0.128, 0.0), Vector3(x, 0.122, 0.026), Vector3(x, 0.1, 0.04), Vector3(x, 0.055, 0.032)],
				[0.0024, 0.0024, 0.0024, 0.0024, 0.0024, 0.0024, 0.0024], W.al(W.BRASS, 0.7), 6)
	FK.sweep(st, [Vector3(0, 0.126, -0.009), Vector3(0, 0.146, -0.012), Vector3(0, 0.152, 0.0), Vector3(0, 0.146, 0.012), Vector3(0, 0.126, 0.009)], [0.0026, 0.0026, 0.0026, 0.0026, 0.0026], W.al(W.BRASS, 0.7), 6)
	var bun := FK.s(k, "x_bun")
	for i in 6:
		var x := -0.0875 + 0.035 * i
		var burnt := i == 3
		var crust := Color(0.09, 0.06, 0.05, 1.0) if burnt else Color(0.5, 0.27, 0.11, 1.0)
		var crumb := Color(0.17, 0.11, 0.08, 0.0) if burnt else Color(0.86 - 0.05 * (i % 3), 0.62 - 0.07 * (i % 3), 0.33 - 0.05 * (i % 3), 0.0)
		var lean := Basis(Vector3.BACK, 0.07 * (1.0 if i % 2 == 0 else -1.0))
		var skin := func(p: Vector3) -> Color: return crumb if maxf(absf(p.y) / 0.034, absf(p.z) / 0.036) < 0.93 else crust
		FK.chunk(bun, Vector3(x, 0.0935, 0), Vector3(0.0125, 0.068, 0.072), 0.005, skin, lean, 0.13 * i, 2)


# A whole cheese with a slice gone, and the slice's knife left in it.
static func _cheese(k: Dictionary) -> void:
	_under(k, 0.145, 0.075)
	F.board(FK.s(k, "x_beam"), Vector3(0, 0.0552, 0), Vector3(0.156, 0.0085, 0.114), Color(0.5, 0.31, 0.17), 2, 0.002, 0.004)
	var ch := FK.s(k, "x_cheese")
	var y0 := 0.0597
	var h := 0.05
	var r := 0.051
	var n := 20
	var from := 0.35
	var to := TAU - 0.4
	var rind := Color(0.9, 0.6, 0.16, 0.0)
	var cut := Color(0.97, 0.79, 0.32, 1.0)
	var p := func(a: float, rr: float, y: float) -> Vector3: return Vector3(cos(a) * rr, y, sin(a) * rr)
	FK.grp(ch, 0.4)
	for i in n:
		var a := lerpf(from, to, float(i) / n)
		var b := lerpf(from, to, float(i + 1) / n)
		var out := Vector3(cos((a + b) * 0.5), 0, sin((a + b) * 0.5))
		for e: Array in [[r - 0.004, y0, r, y0 + 0.004], [r, y0 + 0.004, r, y0 + h - 0.005], [r, y0 + h - 0.005, r - 0.005, y0 + h]]:
			FK.quad(ch, [p.call(a, e[0], e[1]), rind, Vector2(a * r, e[1])], [p.call(b, e[0], e[1]), rind, Vector2(b * r, e[1])], [p.call(b, e[2], e[3]), rind, Vector2(b * r, e[3])], [p.call(a, e[2], e[3]), rind, Vector2(a * r, e[3])],
					out + Vector3.UP * (signf(float(e[1]) - y0 - 0.01) if e[0] != e[2] else 0.0))
	FK.grp(ch, 0.5)
	for i in n:
		var a := lerpf(from, to, float(i) / n)
		var b := lerpf(from, to, float(i + 1) / n)
		var t := y0 + h
		FK.tri(ch, [Vector3(0, t, 0), rind, Vector2.ZERO], [p.call(a, r - 0.005, t), rind, Vector2(cos(a), sin(a)) * r], [p.call(b, r - 0.005, t), rind, Vector2(cos(b), sin(b)) * r], Vector3.UP)
	for e: Array in [[from, -1.0], [to, 1.0]]:   # (the cut faces share every corner with the rind and the top: 1 mm short of them, one looked in past their edge)
		var a: float = e[0]
		var side := Vector3(-sin(a), 0, cos(a)) * float(e[1])
		var c := []
		for q: Array in [[0.0, 0.0], [r - 0.004, 0.0], [r, 0.004], [r, h - 0.005], [r - 0.005, h], [0.0, h]]:
			c.append([p.call(a, q[0], y0 + float(q[1])), cut, Vector2(q[0], q[1])])
		FK.grp(ch, 0.7 + 0.1 * float(e[1]))
		FK.quad(ch, c[0], c[1], c[2], c[3], side)
		FK.quad(ch, c[0], c[3], c[4], c[5], side)
	# the slice, lying in front, and a knife stuck in the top
	var sl := FK.s(k, "x_cheese")
	FK.chunk(sl, Vector3(0.062, y0 + 0.0055, 0.004), Vector3(0.024, 0.011, 0.034), 0.002, cut, Basis(Vector3.UP, 0.4), 0.3, 2)
	var kn := Transform3D(Basis(Vector3.BACK, 0.42), Vector3(-0.02, y0 + h - 0.012, 0))
	F.board(FK.s(k, "x_steel"), kn * Vector3(0, 0.02, 0), Vector3(0.011, 0.05, 0.0012), W.al(W.STEEL, 0.9), 1, 0.0004, 0.0, kn.basis)
	F.board(FK.s(k, "x_beam"), kn * Vector3(0, 0.062, 0), Vector3(0.0105, 0.036, 0.0075), Color(0.16, 0.09, 0.06), 1, 0.002, 0.0, kn.basis)


# Last: a bread bin for a caboose. Lit windows, a lookout on the roof, a red lantern, a tail.
static func _bin(k: Dictionary) -> void:
	_under(k, 0.165, 0.085)
	var en := FK.s(k, "x_ware_enamel")
	var la := FK.s(k, "x_lacquer")
	var st := FK.s(k, "x_steel")
	var lit := FK.s(k, "w_lit")
	F.board(en, Vector3(0.012, 0.087, 0), Vector3(0.216, 0.0715, 0.112), OX, 0, 0.004, 0.006)
	F.board(en, Vector3(0.012, 0.0655, 0), Vector3(0.219, 0.012, 0.1148), Color(0.13, 0.125, 0.13, 1.0), 0, 0.002, 0.004)
	_arched(la, -0.112, 0.136, 0.123, 0.066, 0.016, 0.0055, BLACK)
	F.board(en, Vector3(0.03, 0.1545, 0), Vector3(0.07, 0.034, 0.074), OX, 0, 0.003, 0.005)
	_arched(la, -0.013, 0.073, 0.171, 0.046, 0.01, 0.005, BLACK)
	for sg: float in [-1.0, 1.0]:
		var side := Basis() if sg > 0.0 else Basis(Vector3.UP, PI)
		for x: float in [-0.055, 0.012, 0.079]:
			F.board(la, Vector3(x, 0.0965, sg * 0.057), Vector3(0.04, 0.034, 0.003), BLACK, 0, 0.001, 0.0)
			FK.into(lit, Transform3D(side, Vector3(x, 0.0965, sg * 0.0588)), func(t: SurfaceTool) -> void: _pane(t, 0.032, 0.026, GLOW))
			F.board(la, Vector3(x, 0.0965, sg * 0.0593), Vector3(0.0024, 0.028, 0.0018), BLACK, 1, 0.0005, 0.0)
		F.board(la, Vector3(0.03, 0.1565, sg * 0.038), Vector3(0.048, 0.0175, 0.0024), BLACK, 0, 0.0008, 0.0)
		FK.into(lit, Transform3D(side, Vector3(0.03, 0.1565, sg * 0.0395)), func(t: SurfaceTool) -> void: _pane(t, 0.041, 0.0115, GLOW))
		# the rear platform's rail
		FK.sweep(st, [Vector3(-0.098, 0.09, sg * 0.05), Vector3(-0.136, 0.09, sg * 0.05), Vector3(-0.143, 0.088, sg * 0.046), Vector3(-0.144, 0.088, sg * 0.02)], [0.0023, 0.0023, 0.0023, 0.0023], W.al(W.BRASS, 0.7), 6)
		for z: float in [0.047, 0.021]:
			FK.sweep(st, [Vector3(-0.143, 0.05, sg * z), Vector3(-0.143, 0.088, sg * z)], [0.0019, 0.0019], W.al(W.BRASS, 0.7), 6)
	FK.into(st, Transform3D(Basis(), Vector3(-0.139, 0.051, -0.033)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0075, 0.0, W.al(W.BRASS, 0.6)], [0.0075, 0.004], [0.004, 0.006]], 10))
	FK.into(lit, Transform3D(Basis(), Vector3(-0.139, 0.0645, -0.033)), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(0.0066, 0.0085, 0.0066), Color(1.0, 0.13, 0.06, 0.9), 6, 10))
	FK.into(st, Transform3D(Basis(), Vector3(-0.139, 0.0715, -0.033)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0068, 0.0, W.al(W.BRASS, 0.6)], [0.004, 0.005], [0.0, 0.007]], 10))
	# the tail, over the rail, with a point to it
	var red := FK.s(k, "x_paint")
	var col := Color(0.6, 0.07, 0.05, 0.6)
	var tail := [Vector3(-0.094, 0.1, 0.0), Vector3(-0.112, 0.109, 0.002), Vector3(-0.132, 0.111, 0.008), Vector3(-0.15, 0.101, 0.014), Vector3(-0.159, 0.084, 0.012), Vector3(-0.166, 0.072, 0.004), Vector3(-0.178, 0.071, -0.004)]
	FK.sweep(red, tail, [0.0055, 0.0048, 0.0042, 0.0038, 0.0034, 0.003, 0.0026], col, 8)
	FK.sweep(red, [Vector3(-0.177, 0.071, -0.0035), Vector3(-0.18, 0.0712, -0.0045), Vector3(-0.194, 0.0745, -0.0095)], [Vector2(0.0026, 0.0026), Vector2(0.0115, 0.0036), Vector2(0.0006, 0.0006)], col, 8, 0.0, Vector3.UP)


# ---------------------------------------------------------------- on the move

class Train extends Node3D:
	const RD := "res://scripts/rides.gd"
	var line: Line
	var cars := []            # [node, how far its middle is behind the engine's, half its wheelbase]
	var rods: Node3D
	var voice: AudioStreamPlayer3D
	var whistle: AudioStreamPlayer3D
	var _blown := false       # (this time's whistle has begun)
	static var _rides: GDScript

	func _ready() -> void:
		var sfx: GDScript = load("res://scripts/sfx.gd")
		voice = AudioStreamPlayer3D.new()
		voice.name = "Rattle"
		sfx.put(voice, sfx.file("train_rattle"))
		voice.volume_db = LOUD
		voice.unit_size = NEAR
		voice.max_distance = HEARD
		add_child(voice)
		whistle = AudioStreamPlayer3D.new()
		whistle.name = "Whistle"
		sfx.put(whistle, sfx.file("train_whistle"))
		whistle.volume_db = WHISTLE_LOUD
		whistle.unit_size = NEAR
		whistle.max_distance = WHISTLE_HEARD
		add_child(whistle)
		if _rides == null:
			_rides = load(RD)
		voice.position = (cars[cars.size() / 2][0] as Node3D).position
		voice.play(fposmod(_rides.host_now(), voice.stream.get_length()))

	func _process(_delta: float) -> void:
		voice.stream_paused = not is_visible_in_tree()
		if is_visible_in_tree():
			if _rides == null:
				_rides = load(RD)
			go(_rides.host_now())
			blow(_rides.host_now())
		elif _blown:
			whistle.stop()
			_blown = false

	# How far into its whistle it is at the time t (seconds), or -1: every game works out the same.
	static func whistling(t: float, long: float) -> float:
		var x := fposmod(t, WHISTLES)
		return x if x < long else -1.0

	# (who comes in the middle of it hears the rest of it; a frame or two late, and it still begins at its beginning)
	func blow(t: float) -> void:
		var x := whistling(t, whistle.stream.get_length())
		if x >= 0.0 and not _blown:
			whistle.play(x if x > 0.15 else 0.0)
		_blown = x >= 0.0

	# Where it is at the time t: the whole of it follows from that.
	func go(t: float) -> void:
		var s := fposmod(t * SPEED, line.long)
		for c: Array in cars:
			var mid := s - float(c[1])
			var a: Vector3 = line.at(mid + float(c[2]))[0]
			var b: Vector3 = line.at(mid - float(c[2]))[0]
			var way := (a - b).normalized()
			(c[0] as Node3D).transform = Transform3D(Basis(way, Vector3.UP, way.cross(Vector3.UP)).scaled(Vector3.ONE * GROWN), (a + b) * 0.5 + Vector3(0, HEAD, 0))
		if voice != null:
			voice.position = (cars[cars.size() / 2][0] as Node3D).position
		if whistle != null:
			whistle.position = (cars[0][0] as Node3D).position
		if rods != null:
			var turn := fposmod(s / (0.029 * GROWN), TAU)
			rods.position = Vector3(cos(turn), -sin(turn), 0.0) * THROW


# The train on a track for a room w by d. made(what) -> [[bucket, mesh], ...]; dress(node, bucket) gives it its surface.
static func train(w: float, d: float, made: Callable, dress: Callable) -> Node3D:
	var t := Train.new()
	t.name = "Train"
	t.line = Line.new(w, d)
	var behind := 0.0
	for i in CARS.size():
		var e: Array = CARS[i]
		if i > 0:
			behind += (float(CARS[i - 1][1]) + float(e[1])) * GROWN
		var n := _body(e[0], made, dress)
		t.add_child(n)
		t.cars.append([n, behind, float(e[2]) * GROWN])
	t.rods = _body("rods", made, dress)
	(t.cars[0][0] as Node3D).add_child(t.rods)
	t.go(0.0)
	return t


static func _body(what: String, made: Callable, dress: Callable) -> Node3D:
	var n := Node3D.new()
	n.name = what.capitalize()
	for e: Array in made.call(what):
		var mi := MeshInstance3D.new()
		mi.name = str(e[0]).to_pascal_case()
		mi.mesh = e[1]
		mi.set_meta("no_collide", true)
		dress.call(mi, e[0])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	return n
