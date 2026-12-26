# The walk-in log cabin (hollow_buildings.gd kind "log_lodge"; for the map Snowed In). A trapper's cabin of round peeled
# logs, 8.7 x 6.7 m, one and a half stories: the logs notched over each other at the corners with their ends running past,
# pale chinking between them, a steep shingle roof with deep eaves on log purlins, a fieldstone chimney up the left end, a
# porch across the front (log posts and rails, a bench, firewood) and a woodshed roof on the right end.
#
#   inside    one room open to the rafters by the hearth, a stair along the back to a loft over the right half
#             (log_lodge_inside.gd draws and collides all of it)
#   ways out  the front door and the back door, two open windows downstairs, and the loft's window onto the woodshed roof
#
# HOW THE LOGS LIE. A course is PITCH high. The front and back logs start at Y0, the side logs half a course lower, so they
# lap at the corners as saddle-notched logs do. Openings start and end on the line between two logs of their wall
# (front and back: 0.365 + 0.29 k, sides: 0.51 + 0.29 k), the plank lining 5 cm inside that.
#   The logs and the chinking are one mesh with one material: log_cabin.gd's wood (its colors, finish_switches.gd's shader),
#   told where each corner is in its own log instead of in the model: UV and UV2.x the log's space (radius scaled to 0.15),
#   UV2.y the log's number, TANGENT its axis, COLOR.r its surface (0 side, 1 sawn end), COLOR.b 1 for chinking.
# Walls collide as flat boxes. Squared timber, boards, shingles and stone cores are the builder's (Bld); stones, windows,
# doors and cloth are drawn in dress(). Looks: honey pine, dark spruce, weathered gray, charred with embers for chinking.
extends RefCounted

const K = preload("res://scripts/house_kit.gd")
const DK = preload("res://scripts/door_kit.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const FK = preload("res://scripts/fine_kit.gd")
const LogCabin = preload("res://scripts/log_cabin.gd")
const Finish = preload("res://scripts/finish_switches.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")

const CX := 4.2          # the side walls' middle lines
const CZ := 3.2          # the front and back walls'
const R := 0.15
const PITCH := 0.29
const Y0 := 0.51         # the lowest front log's axis
const COURSES := 12
const TAIL := 0.35       # how far a log runs past the corner
const FY := 0.45         # the floor, and the porch's deck
const F2 := 3.15         # the loft's floor
const LOFT_X := 0.5      # the loft's edge (it runs from here to the right end)
const RU := 7.05         # the roof's underside at the ridge; it falls 1 m a metre
const RTH := 0.2
const RX := 4.95         # the verges
# the wall sizes HouseKit's window helpers want (their wall is 0.25 thick about the same middle line)
const KW := CX * 2.0 + 0.25
const KD := CZ * 2.0 + 0.25
# doors [side, middle, opening width, its top]
const DOOR := ["front", 0.5, 1.45, 2.7]
const BACK_DOOR := ["back", 1.55, 1.3, 2.7]
# [side, u, w, bottom, top, state]: 0 shut and lit, 1 thrown open
const WINS := [["front", -2.35, 1.3, 1.285, 2.635, 0], ["front", 2.95, 1.2, 1.285, 2.635, 1], ["back", -2.7, 1.15, 1.285, 2.635, 1],
		["back", 3.3, 0.9, 1.285, 2.345, 0], ["left", -2.15, 0.9, 1.43, 2.49, 0], ["left", 2.15, 0.9, 1.43, 2.49, 0],
		["right", 1.7, 1.0, 1.43, 2.49, 0], ["right", 0.0, 1.25, 3.46, 4.81, 1]]
# the chimney's three stages: x from, x to, half width, y from, y to
const CHIMNEY := [[-5.15, -3.7, 1.1, 0.0, 1.96], [-5.1, -3.85, 0.75, 1.96, 4.28], [-5.05, -4.15, 0.55, 4.28, 7.95]]
const FIREBOX := [0.52, 1.36, -4.5]   # half width, top, back
# the porch roof's underside: at the wall's middle line, its fall a metre; its thickness; how far out it and the deck run
const PU := 3.42
const PS := 0.32
const PTH := 0.14
const PZ := 5.6
const DECK_Z := 5.38
const BEAM_Z := 5.12
const POSTS := [-4.2, -0.92, 1.92, 4.2]
# the woodshed roof's top: at the wall, its fall a metre; its thickness, outer edge, ends
const SU := 3.3
const SS := 0.42
const STH := 0.1
const SX := 5.7
const SZ := [-2.85, 0.85]
const SPOST := 5.42

const WOOD := [0, 5, 4, 7]                 # (log_cabin.gd WOODS)
const BARK := [0.1, 0.0, 0.1, 0.0]
const CHINK := ["#e4d9c2", "#cfc5b2", "#d6d4cc", "#2a201c"]
const ROOF := ["#7c6248", "#54453b", "#6a6761", "#2d2624"]
const TIMBER := ["#a87a4c", "#5f3f28", "#8a8478", "#2e2622"]
const BOARDS := ["#a0754a", "#6d4a33", "#857d70", "#43332b"]
const DOORS := ["#3d6a45", "#9c3029", "#38608a", "#54160f"]
const FRAMES := ["#3d6a45", "#e4dac4", "#46698c", "#241c1a"]
const MORTAR := ["#b3a994", "#a39a8a", "#aaa89f", "#1f1a19"]
const STONES := [["#a89c88", "#8f867a", "#b8a78c", "#7d7a74", "#9c8a74"], ["#8f8a82", "#77746f", "#9d9484", "#6a6a6c", "#87796a"],
		["#a5a49e", "#8c8d8c", "#b3aea2", "#7a7d80", "#97938a"], ["#4a4442", "#3a3536", "#57504c", "#302c2e", "#4c3f3b"]]


static func under(z: float) -> float:
	return RU - absf(z)


static func porch_under(z: float) -> float:
	return PU - PS * (z - CZ)


static func shed_top(x: float) -> float:
	return SU - SS * (x - CX)


# ---------------------------------------------------------------- walls: where things are

# A spot on a wall: u along it, y up, d out from its middle line.
static func at(side: String, u: float, y: float, d: float) -> Vector3:
	match side:
		"front": return Vector3(u, y, CZ + d)
		"back": return Vector3(u, y, -CZ - d)
		"right": return Vector3(CX + d, y, u)
	return Vector3(-CX - d, y, u)


# The holes in a wall's logs: [u from, u to, y from, y to].
static func holes(side: String) -> Array:
	var out := []
	for d: Array in [DOOR, BACK_DOOR]:
		if d[0] == side:
			out.append([float(d[1]) - float(d[2]) * 0.5, float(d[1]) + float(d[2]) * 0.5, 0.0, float(d[3])])
	for w: Array in WINS:
		if w[0] == side:
			var h := float(w[2]) * 0.5 + 0.05
			out.append([float(w[1]) - h, float(w[1]) + h, float(w[3]) - 0.05, float(w[4]) + 0.05])
	if side == "left":
		for c: Array in CHIMNEY:
			out.append([-float(c[2]) + 0.1, float(c[2]) - 0.1, float(c[3]), float(c[4])])
	return out


# A run from a to b with the holes that cross the band y0..y1 cut out: [[from, to], ...].
static func runs(a: float, b: float, y0: float, y1: float, hs: Array) -> Array:
	var out := [[a, b]]
	for h: Array in hs:
		if minf(y1, h[3]) - maxf(y0, h[2]) < 0.03:
			continue
		var next := []
		for r: Array in out:
			if h[1] <= r[0] or h[0] >= r[1]:
				next.append(r)
				continue
			if h[0] - r[0] > 0.02:
				next.append([r[0], h[0]])
			if r[1] - h[1] > 0.02:
				next.append([h[1], r[1]])
		out = next
	return out


# A wall's logs, from the ground up: [y of the axis, half its length].
static func courses(side: String) -> Array:
	var out := []
	if side in ["front", "back"]:
		for i in COURSES:
			out.append([Y0 + PITCH * i, CX + TAIL if i < COURSES - 1 else RX - 0.06])   # (the top one carries the verges)
	else:
		for i in 22:
			var y := Y0 - PITCH * 0.5 + PITCH * i
			out.append([y, minf(CZ + TAIL, RU - y)])
	return out


# The round poles that are not walls, drawn and solid alike: [from, to, radius].
static func poles() -> Array:
	var out := [[Vector3(-3.95, RU - 0.19, 0), Vector3(RX - 0.06, RU - 0.19, 0), 0.15]]
	for s: float in [-1.0, 1.0]:
		var y := under(1.62) - 0.13 * sqrt(2.0)
		out.append([Vector3(-RX + 0.06, y, 1.62 * s), Vector3(RX - 0.06, y, 1.62 * s), 0.15])
	out.append([Vector3(-1.7, Y0 + PITCH * 11, -CZ), Vector3(-1.7, Y0 + PITCH * 11, CZ), 0.13])
	# the porch: posts, the beam on them, braces, rafters, rails
	var yb := porch_under(BEAM_Z) - 0.115
	out.append([Vector3(-4.68, yb, BEAM_Z), Vector3(4.68, yb, BEAM_Z), 0.13])
	for x: float in POSTS:
		out.append([Vector3(x, FY, BEAM_Z), Vector3(x, yb - 0.09, BEAM_Z), 0.11])
	for i in 9:
		var x := -4.4 + 1.1 * i
		out.append([Vector3(x, porch_under(CZ) - 0.05, CZ), Vector3(x, porch_under(PZ - 0.12) - 0.05, PZ - 0.12), 0.06])
	for e: Array in [[POSTS[0], POSTS[1]], [POSTS[2], POSTS[3]]]:
		for y: float in [0.42, 0.86]:
			out.append([Vector3(e[0], FY + y, BEAM_Z), Vector3(e[1], FY + y, BEAM_Z), 0.05])
	for x: float in [POSTS[0], POSTS[3]]:
		for y: float in [0.47, 0.91]:
			out.append([Vector3(x, FY + y, CZ), Vector3(x, FY + y, BEAM_Z), 0.05])
	# the woodshed roof: two posts, a beam, three rafters
	var ys := shed_top(SPOST) - STH * 1.09 - 0.065
	out.append([Vector3(SPOST, ys, SZ[0] + 0.05), Vector3(SPOST, ys, SZ[1] - 0.05), 0.08])
	for z: float in [SZ[0] + 0.25, SZ[1] - 0.25]:
		out.append([Vector3(SPOST, 0.0, z), Vector3(SPOST, ys - 0.05, z), 0.08])
	return out


# Short braces from the porch posts up to the beam: looks only (a hand's breadth under the beam, out of the way).
static func braces() -> Array:
	var out := []
	var yb := porch_under(BEAM_Z) - 0.13
	for x: float in POSTS:
		for s: float in [-1.0, 1.0]:
			if absf(x + s * 0.5) < 4.5:
				out.append([Vector3(x + s * 0.06, yb - 0.5, BEAM_Z), Vector3(x + s * 0.53, yb - 0.01, BEAM_Z), 0.045])
	return out


# ---------------------------------------------------------------- doors

static func door(look: int, which: int) -> Dictionary:
	var d: Array = DOOR if which == 0 else BACK_DOOR
	var sp := DK.on_wall(d[0], KW, KD, d[1], FY)
	sp.merge({"w": d[2], "h": float(d[3]) - FY, "z_in": -0.16, "z_out": 0.16, "style": "plank", "leaves": 1, "hinge": -1.0 if which == 0 else 1.0,
		"swing": -1.0, "open": 0.0 if K.shut_all else 104.0 if which == 0 else 90.0, "exterior": true, "frame": "heavy", "proud": 0.035, "clear": [0.05, 0.045],
		"hardware": "ring", "col": Color(DOORS[look]), "frame_col": Color(TIMBER[look]).darkened(0.15)}, true)
	return DK.make(sp)


# Every window drawn open: [the middle of its clear opening on the sill, out] (building space), for the escape test.
static func open_windows(_look: int) -> Array:
	return K.open_list(KW, KD, WINS)


# ---------------------------------------------------------------- build(): what you walk on and bump into

static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var tim := Color(TIMBER[look])
	for side: String in ["front", "back", "left", "right"]:
		_solid_wall(b, side)
	for sx: float in [-1.0, 1.0]:   # (the logs' ends past the corners)
		for sz: float in [-1.0, 1.0]:
			b.cbox(Vector3(sx * (CX + 0.25), 2.05, sz * CZ), Vector3(0.2, 3.6, 0.28))
			b.cbox(Vector3(sx * CX, 2.05, sz * (CZ + 0.25)), Vector3(0.28, 3.6, 0.2))
	for w: Array in WINS:
		_lining(b, HB, w, tim)
		K.window_collide(b, KW, KD, w)
	for i in 2:
		DK.collide(b, door(look, i))
	for p: Array in poles():
		solid_pole(b, p[0], p[1], p[2])
	_floors(b, look, HB)
	_roofs(b, look, HB)
	_chimney(b, look, HB)
	load("res://scripts/log_lodge_inside.gd").build(b, look, HB)


static func solid_pole(b, a: Vector3, c: Vector3, r: float) -> void:
	var dir := (c - a).normalized()
	var x := Vector3.UP.cross(dir) if absf(dir.y) < 0.9 else Vector3.RIGHT
	x = x.normalized()
	b.cbox((a + c) * 0.5, Vector3(r * 1.8, r * 1.8, a.distance_to(c)), Basis(x, dir.cross(x), dir))


static func _solid_wall(b, side: String) -> void:
	var along := side in ["front", "back"]
	var half := CX + R if along else CZ - R
	var top := Y0 + PITCH * (COURSES - 1) + R
	var hs := holes(side)
	# full-height strips between the holes, and what is over and under each
	var cuts := [-half, half]
	for h: Array in hs:
		for e: float in [h[0], h[1]]:
			if not cuts.has(e):
				cuts.append(e)
	cuts.sort()
	for i in cuts.size() - 1:
		var u0: float = cuts[i]
		var u1: float = cuts[i + 1]
		var mid := (u0 + u1) * 0.5
		var gaps := []
		for h: Array in hs:
			if mid > h[0] and mid < h[1]:
				gaps.append([h[2], h[3]])
		gaps.sort_custom(func(p, q): return p[0] < q[0])
		gaps.append([99.0, 99.0])
		var y := 0.2
		for g: Array in gaps:
			var y1: float = minf(g[0], top)
			if y1 - y > 0.01:
				b.solid(at(side, u0, y, -R), at(side, u1, y1, R))
			if not along and g[0] > top:   # (the gable over it, up to the roof)
				var lo := maxf(y, top)
				var pts := PackedVector3Array()
				var us := [u0, u1] if u0 * u1 >= 0.0 else [u0, 0.0, u1]
				for u: float in us:
					for d: float in [-R, R]:
						pts.append(at(side, u, lo, d))
						pts.append(at(side, u, maxf(under(u) + 0.05, lo + 0.01), d))
				var sh := ConvexPolygonShape3D.new()
				sh.points = pts
				b.shapes.append([sh, Transform3D()])
			y = maxf(y, g[1])


# A window's plank lining through the logs, and the flat casing round it on both faces.
static func _lining(b, HB, w: Array, col: Color) -> void:
	var side: String = w[0]
	var u0 := float(w[1]) - float(w[2]) * 0.5
	var u1 := float(w[1]) + float(w[2]) * 0.5
	var y0: float = w[3]
	var y1: float = w[4]
	for e: Array in [[u0 - 0.05, u0, y0 - 0.05, y1 + 0.05, 0.17], [u1, u1 + 0.05, y0 - 0.05, y1 + 0.05, 0.17], [u0, u1, y1, y1 + 0.044, 0.164], [u0, u1, y0 - 0.044, y0, 0.164]]:
		b.ab_solid(HB.TIMBER, at(side, e[0], e[2], -e[4]), at(side, e[1], e[3], e[4]), col)
	for s: float in [-1.0, 1.0]:
		for e: Array in [[u0 - 0.14, u0 - 0.014, y0 - 0.06, y1 + 0.03, 0.188, 0.115], [u1 + 0.014, u1 + 0.14, y0 - 0.06, y1 + 0.03, 0.188, 0.115],
				[u0 - 0.17, u1 + 0.17, y1 + 0.016, y1 + 0.15, 0.2, 0.104], [u0 - 0.17, u1 + 0.17, y0 - 0.12, y0 - 0.016, 0.24 if s > 0.0 else 0.206, 0.094]]:
			b.ab(HB.TIMBER, at(side, e[0], e[2], float(e[5]) * s), at(side, e[1], e[3], float(e[4]) * s), col.darkened(0.1), false)


static func _floors(b, look: int, HB) -> void:
	var boards := Color(BOARDS[look])
	var mortar := Color(MORTAR[look])
	b.ab(HB.PLANKS, Vector3(-CX, FY - 0.12, -CZ), Vector3(CX, FY, CZ), boards)
	b.ab(HB.PLASTER, Vector3(-CX - 0.18, 0.0, -CZ - 0.18), Vector3(CX + 0.18, 0.352, CZ + 0.18), mortar)
	# the porch: a stone base, boards on it, two stone steps; two at the back door
	b.ab(HB.PLASTER, Vector3(-4.4, 0.0, CZ + 0.1), Vector3(4.4, FY - 0.055, DECK_Z - 0.1), mortar.darkened(0.04))
	b.ab(HB.PLANKS, Vector3(-4.5, FY - 0.06, CZ), Vector3(4.5, FY - 0.0005, DECK_Z), boards.darkened(0.12))
	var st := Color(STONES[look][0]).lightened(0.08) if look != 3 else Color(STONES[look][0]).darkened(0.3)
	for i in 2:
		b.ab(HB.PAVED, Vector3(DOOR[1] - 1.0 + 0.04 * i, 0.0, DECK_Z - 0.06 + 0.36 * i), Vector3(DOOR[1] + 1.0 + 0.06 * i, 0.3 - 0.15 * i, DECK_Z + 0.36 + 0.36 * i), st.darkened(0.04 * i))
		b.ab(HB.PAVED, Vector3(BACK_DOOR[1] - 0.85 - 0.05 * i, 0.0, -CZ - 0.56 - 0.34 * i), Vector3(BACK_DOOR[1] + 0.85 + 0.03 * i, 0.31 - 0.15 * i, -CZ - 0.17 - 0.36 * i), st.darkened(0.04 * i))


static func _roofs(b, look: int, HB) -> void:
	var sh := Color(ROOF[look])
	var top := RU + RTH * sqrt(2.0)
	var tim := Color(TIMBER[look]).darkened(0.12)
	var edge := {1.0: 3.85, -1.0: 4.08}
	for s: float in [1.0, -1.0]:
		var x := RX if s > 0.0 else RX - 0.012   # (the two slabs cross under the ridge: never in one plane)
		var ze: float = edge[s]
		K.prism(b, K.SHAKES, [Vector3(-x, top - ze, s * ze), Vector3(x, top - ze, s * ze), Vector3(x, top - 0.012, s * 0.012), Vector3(-x, top - 0.012, s * 0.012)], RTH, sh)   # (short of the ridge: at 45 degrees one's end is in the other's plane)
		# the bargeboards up the verges
		var bas := Basis(Vector3.RIGHT, s * PI * 0.25)   # (z runs down the slope)
		var len := ze * sqrt(2.0) - 0.1
		for sx: float in [-1.0, 1.0]:
			var from := 0.62 if sx < 0.0 else 0.0   # (the stack stands in the left one's way)
			var c := Vector3(sx * (RX + 0.012 + 0.006 * s), 0, 0) + bas * Vector3(0, 0, s * (from * sqrt(2.0) + (len - from * sqrt(2.0)) * 0.5 + 0.1)) + Vector3(0, top, 0) - bas.y * (0.11 + 0.003 * s)
			b.box(HB.TIMBER, c, Vector3(0.04, 0.2, len - from * sqrt(2.0)), tim, false, bas)
		b.box(HB.TIMBER, Vector3(0, top - ze, s * ze) - bas.y * 0.112 + bas.z * s * 0.012, Vector3(RX * 2.0 + 0.02, 0.208, 0.034), tim.lightened(0.02), false, bas)   # (the eave's)
		# the ridge boards
		b.box(K.SHAKES, Vector3(0, top + 0.028 - 0.11 + 0.012 * (s + 1.0), (0.11 + 0.006 * s) * s), Vector3(RX * 2.0 + 0.08 + 0.02 * s, 0.04, 0.3), sh.darkened(0.15), false, bas)
	var crest := ConvexPolygonShape3D.new()
	var cp := PackedVector3Array()
	for x: float in [-RX - 0.04, RX + 0.04]:
		cp.append_array([Vector3(x, top + 0.075, 0), Vector3(x, top - 0.14, 0.235), Vector3(x, top - 0.14, -0.235), Vector3(x, top - 0.28, 0.2), Vector3(x, top - 0.28, -0.2)])
	crest.points = cp
	b.shapes.append([crest, Transform3D()])
	# the porch's, its top edge in the wall and under the main eave
	var pt := PTH * sqrt(1.0 + PS * PS)
	K.prism(b, K.SHAKES, [Vector3(-4.78, porch_under(CZ - 0.04) + pt, CZ - 0.04), Vector3(4.78, porch_under(CZ - 0.04) + pt, CZ - 0.04),
			Vector3(4.78, porch_under(PZ) + pt, PZ), Vector3(-4.78, porch_under(PZ) + pt, PZ)], PTH, sh.lightened(0.02))
	var pb := Basis(Vector3.RIGHT, atan(PS))   # (z runs down it)
	var pl := (PZ - CZ + 0.04) * sqrt(1.0 + PS * PS)
	var pe := Vector3(0, porch_under(PZ) + pt, PZ) - pb.y * (PTH * 0.5 + 0.012)
	b.box(HB.TIMBER, pe + pb.z * 0.013, Vector3(9.62, PTH + 0.008, 0.034), tim, false, pb)
	for sx: float in [-1.0, 1.0]:
		b.box(HB.TIMBER, pe + Vector3(sx * 4.793, 0, 0) - pb.z * (pl * 0.5 + 0.006) - pb.y * 0.004, Vector3(0.034, PTH + 0.008, pl), tim.lightened(0.02), false, pb)
	# the woodshed's
	K.prism(b, K.SHAKES, [Vector3(CX - 0.02, shed_top(CX - 0.02), SZ[0]), Vector3(CX - 0.02, shed_top(CX - 0.02), SZ[1]),
			Vector3(SX, shed_top(SX), SZ[1]), Vector3(SX, shed_top(SX), SZ[0])], STH, sh.lightened(0.03))
	var sb := Basis(Vector3.BACK, -atan(SS))   # (x runs down it)
	var sl := (SX - CX - 0.17) * sqrt(1.0 + SS * SS)
	var zm: float = (SZ[0] + SZ[1]) * 0.5
	var se := Vector3(SX, shed_top(SX), 0) - sb.y * (STH * 0.5 + 0.012)
	b.box(HB.TIMBER, se + sb.x * 0.013 + Vector3(0, 0, zm), Vector3(0.034, STH + 0.008, SZ[1] - SZ[0] + 0.06), tim, false, sb)
	for i in 2:
		b.box(HB.TIMBER, se + Vector3(0, 0, float(SZ[i]) + (-0.013 if i == 0 else 0.013)) - sb.x * (sl * 0.5 + 0.006) - sb.y * 0.004, Vector3(sl, STH + 0.008, 0.034), tim.lightened(0.02), false, sb)


# The chimney's mortar cores (the stones are laid on them in dress()), its ledges, crown and flue.
static func _chimney(b, look: int, HB) -> void:
	var m := Color(MORTAR[look])
	var c0: Array = CHIMNEY[0]
	var fw: float = FIREBOX[0]
	var ft: float = FIREBOX[1]
	var fb: float = FIREBOX[2]
	for s: float in [-1.0, 1.0]:
		b.ab(HB.PLASTER, Vector3(c0[0], 0, s * fw), Vector3(c0[1], c0[4], s * float(c0[2])), m)
	b.ab(HB.PLASTER, Vector3(c0[0], 0.0, -fw), Vector3(fb, c0[4], fw), m)
	b.ab(HB.PLASTER, Vector3(fb, ft, -fw), Vector3(c0[1], c0[4], fw), m)
	for i in [1, 2]:
		var c: Array = CHIMNEY[i]
		b.ab(HB.PLASTER, Vector3(c[0], float(c[3]) - 0.03, -c[2]), Vector3(c[1], c[4], c[2]), m)
	# soot in the firebox: a lining a finger proud of the core
	var soot := Color("#1d1916") if look != 3 else Color("#120d0c")
	b.ab(HB.PLASTER, Vector3(fb - 0.05, FY - 0.03, -fw - 0.043), Vector3(fb + 0.015, ft + 0.043, fw + 0.043), soot, false)
	for s: float in [-1.0, 1.0]:
		b.ab(HB.PLASTER, Vector3(fb + 0.02, FY - 0.02, s * (fw - 0.012)), Vector3(float(c0[1]) - 0.09, ft + 0.04, s * (fw + 0.05)), soot.lightened(0.03), false)
	b.ab(HB.PLASTER, Vector3(fb + 0.028, ft - 0.012, -fw - 0.03), Vector3(float(c0[1]) - 0.1, ft + 0.05, fw + 0.03), soot, false)
	# ledge stones over the first two stages' shoulders (inside, the mantel lies on the first's), the crown, the dark flue
	var cap := Color(STONES[look][0]).darkened(0.35 if look == 3 else 0.0)
	for i in 2:
		var lo: Array = CHIMNEY[i]
		var hi: Array = CHIMNEY[i + 1]
		for s: float in [-1.0, 1.0]:
			b.ab(HB.PAVED, Vector3(float(lo[0]) - 0.045, float(lo[4]) - 0.002, s * (float(hi[2]) - 0.02)), Vector3(-CX - 0.05, float(lo[4]) + 0.06, s * (float(lo[2]) + 0.045)), cap.darkened(0.05))
	var t: Array = CHIMNEY[2]
	b.ab(HB.PAVED, Vector3(float(t[0]) - 0.09, t[4], -float(t[2]) - 0.09), Vector3(float(t[1]) + 0.09, float(t[4]) + 0.12, float(t[2]) + 0.09), cap)
	b.ab(HB.PLASTER, Vector3(float(t[0]) + 0.2, float(t[4]) + 0.1, -0.3), Vector3(float(t[1]) - 0.2, float(t[4]) + 0.13, 0.3), Color("#0f0d0c"), false)
	b.ab(HB.PAVED, Vector3(float(c0[1]) - 0.02, FY - 0.03, -1.25), Vector3(-2.95, FY + 0.05, 1.25), cap.darkened(0.12))   # (the hearthstone)
	b.ab(HB.PAVED, Vector3(fb - 0.03, FY - 0.03, -fw - 0.03), Vector3(float(c0[1]) - 0.02, FY + 0.045, fw + 0.03), soot.lightened(0.06))


# ---------------------------------------------------------------- dress(): the look

static var _cache := {}   # (meshes only: map_cache.gd keeps no materials)


static func _part_material(part: String, look: int) -> Material:
	match part:
		"Logs": return log_material(look)
		"Stones": return FK.material("x_stone")
		"Cloth": return FK.material("x_cloth")
		"Panes": return pane_material(look == 3)
		"Embers": return load("res://scripts/refined_village_a.gd")._mat("glow")
	return FlameFX.material("hell" if look == 3 else "fire")


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	var ck := look + (10 if K.shut_all else 0)   # (a solid house's windows are shut)
	if not _cache.has(ck):
		var k := {}
		var logs := begin_logs()
		var stones := FK.begin()
		var panes := SurfaceTool.new()
		panes.begin(Mesh.PRIMITIVE_TRIANGLES)
		var flames := FlameFX.begin()
		_walls(logs)
		var n := 500
		for p: Array in poles() + braces():
			n += 1
			round_log(logs, p[0], p[1], p[2], n, 12 if float(p[2]) > 0.1 else 8)
		_firewood(logs)
		_stonework(stones, look)
		for w: Array in WINS:
			K.window(k, KW, KD, w, Color(FRAMES[look]), Vector2i(2, 3))
			if int(w[5]) == 0 or K.shut_all:
				_pane(panes, w)
		for i in 2:
			DK.draw(k, door(look, i))
		var cloth := FK.begin()
		var embers := P.begin()
		load("res://scripts/log_lodge_inside.gd").dress(k, logs, stones, cloth, flames, embers, look)
		logs.index()
		_cache[ck] = [["Logs", logs.commit()], ["Stones", CP._end(stones, true)], ["Cloth", CP._end(cloth, true)], ["Dressing", K.commit(k)],
				["Panes", panes.commit()], ["Embers", CP._end(embers, true)], ["Fire", flames.commit()]]
	for e: Array in _cache[ck]:
		var mi := MeshInstance3D.new()
		mi.name = e[0]
		mi.mesh = e[1]
		if e[0] != "Dressing":
			mi.material_override = _part_material(e[0], look)
		mi.set_meta("no_collide", true)
		if e[0] == "Panes":
			mi.set_meta("no_grime", true)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if e[0] == "Fire":
			FlameFX.dress(mi)
		root.add_child(mi)
	root.add_child(load("res://scripts/holy_houses/lantern_kit.gd").node(Vector3(1.66, 2.62, CZ + 0.146), Vector3.BACK, "hell" if look == 3 else "village"))
	var warm := Color(1.0, 0.8, 0.55) if look != 3 else Color(1.0, 0.55, 0.32)
	var fire := Color(1.0, 0.52, 0.22) if look != 3 else Color(1.0, 0.3, 0.12)
	K.light(root, Vector3(-3.35, FY + 0.65, 0), fire, 1.1, 5.0)      # (the fire)
	K.light(root, Vector3(-1.0, 3.0, 0.9), warm, 0.75, 6.5)
	K.light(root, Vector3(2.4, 2.6, 0.0), warm, 0.7, 5.0)            # (under the loft)
	K.light(root, Vector3(2.4, 4.75, 0.0), warm, 0.65, 4.5)          # (the loft)
	K.light(root, Vector3(1.66, 2.3, CZ + 0.75), warm, 0.8, 4.5)     # (the porch lantern)


# ---------------------------------------------------------------- the logs

static func begin_logs() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


# A triangle the way its corners' normals face. A corner: [place, normal, part, the log's space].
static func _tri(st: SurfaceTool, ax: Vector3, id: float, a: Array, b: Array, c: Array, chink := 0.0) -> void:
	var cr: Vector3 = ((b[0] as Vector3) - a[0]).cross((c[0] as Vector3) - a[0])
	if cr.length_squared() < 1e-14:
		return
	if cr.dot((a[1] as Vector3) + b[1] + c[1]) > 0.0:
		var t := b
		b = c
		c = t
	for v: Array in [a, b, c]:
		var o: Vector3 = v[3]
		st.set_color(Color(v[2], 0.0, chink))
		st.set_normal(v[1])
		st.set_tangent(Plane(ax, 1.0))
		st.set_uv(Vector2(o.x, o.y))
		st.set_uv2(Vector2(o.z, id))
		st.add_vertex(v[0])


# A round log from a to b. ends: bit 1 the end at a is sawn and seen, 2 the one at b (others are flat and hidden).
# from: where along its own length it starts (two pieces of one log, either side of a window, share their grain).
static func round_log(st: SurfaceTool, a: Vector3, b: Vector3, r: float, id: int, n := 14, ends := 3, from := 0.0, r1 := -1.0, back := true) -> void:
	var ax := (b - a).normalized()
	var ref := Vector3.UP if absf(ax.y) < 0.9 else Vector3.BACK
	var ay := (ref - ax * ref.dot(ax)).normalized()
	var az := ax.cross(ay)
	var len := a.distance_to(b)
	if r1 < 0.0:
		r1 = r
	var bev := minf(0.014, r * 0.16)
	var rows := []   # [along, radius, normal's lean along the axis]
	if ends & 1:
		rows.append([0.0, r - bev, -1.0])
		rows.append([bev, r, 0.0])
	else:
		rows.append([0.0, r, 0.0])
	if ends & 2:
		rows.append([len - bev, r1, 0.0])
		rows.append([len, r1 - bev, 1.0])
	else:
		rows.append([len, r1, 0.0])
	var ring := []
	for row: Array in rows:
		var l := []
		for j in n + 1:
			var t := TAU * (float(j % n) + 0.5) / n
			var out := ay * cos(t) + az * sin(t)
			var rr: float = row[1]
			var k := R * rr / lerpf(r, r1, float(row[0]) / len)
			l.append([a + ax * float(row[0]) + out * rr, (out + ax * float(row[2])).normalized(), 0.0, Vector3(from + float(row[0]), R + k * cos(t), k * sin(t))])
		ring.append(l)
	for i in ring.size() - 1:
		for j in n:
			_tri(st, ax, id, ring[i][j], ring[i][j + 1], ring[i + 1][j + 1])
			_tri(st, ax, id, ring[i][j], ring[i + 1][j + 1], ring[i + 1][j])
	for e in 2:
		if e == 0 and not back:
			continue
		var l: Array = ring[0 if e == 0 else ring.size() - 1]
		var nn := ax * (-1.0 if e == 0 else 1.0)
		var f := []
		for j in n:
			f.append([l[j][0], nn, 1.0, l[j][3]])
		for j in range(1, n - 1):
			_tri(st, ax, id, f[0], f[j], f[j + 1])


# A flat strip of chinking between corners p (four, in order round it), facing out.
static func _chink(st: SurfaceTool, p: Array, out: Vector3) -> void:
	var ax := Vector3.UP.cross(out).normalized()
	var v := []
	for q: Vector3 in p:
		v.append([q, out, 0.0, Vector3(q.dot(ax), q.y, 0.0)])
	_tri(st, ax, 0, v[0], v[1], v[2], 1.0)
	_tri(st, ax, 0, v[0], v[2], v[3], 1.0)


static func _walls(st: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2312
	var id := 0
	for side: String in ["front", "back", "left", "right"]:
		var hs := holes(side)
		var cs := courses(side)
		var gable := side in ["left", "right"]
		var out: Vector3 = at(side, 0, 0, 1) - at(side, 0, 0, 0)
		for i in cs.size():
			id += 1
			var y: float = cs[i][0]
			var half: float = cs[i][1]
			var ra := R + rng.randf_range(-0.004, 0.006)
			var rb := R + rng.randf_range(-0.004, 0.006)
			var la := half + (rng.randf_range(-0.05, 0.03) if y < 3.4 else 0.0)
			var lb := half + (rng.randf_range(-0.05, 0.03) if y < 3.4 else 0.0)
			for r: Array in runs(-la, lb, y - PITCH * 0.5, y + PITCH * 0.5, hs):
				var ends := (1 if r[0] == -la else 0) | (2 if r[1] == lb else 0)
				var t0: float = (float(r[0]) + la) / (la + lb)
				var t1: float = (float(r[1]) + la) / (la + lb)
				round_log(st, at(side, r[0], y, 0), at(side, r[1], y, 0), lerpf(ra, rb, t0), id, 14, ends, float(r[0]) + la, lerpf(ra, rb, t1))
			# the chinking over it
			var next: float = cs[i + 1][1] if i + 1 < cs.size() else 0.0
			var yv := y + PITCH * 0.5
			for d: float in [-0.095, 0.095]:
				var f := out * signf(d)
				if i + 1 < cs.size():
					var reach := minf(minf(half, next), CX if not gable else CZ)
					for e: Array in [[yv - 0.07, yv], [yv, yv + 0.07]]:   # (in halves: an opening's edge is on the line)
						for r: Array in runs(-reach, reach, e[0], e[1], hs):
							_chink(st, [at(side, r[0], e[0], d), at(side, r[1], e[0], d), at(side, r[1], e[1], d), at(side, r[0], e[1], d)], f)
				if gable and half < CZ + TAIL or gable and next < CZ:   # (up to the roof, past the next log's end)
					for s: float in [-1.0, 1.0]:
						var a := maxf(next - 0.08, 0.0)
						var c := minf(half + 0.1, CZ + 0.05)
						for r: Array in runs(minf(a * s, c * s), maxf(a * s, c * s), y, y + 0.2, hs):
							_chink(st, [at(side, r[0], y - 0.05, d), at(side, r[1], y - 0.05, d), at(side, r[1], maxf(under(r[1]) + 0.07, y - 0.05), d), at(side, r[0], maxf(under(r[0]) + 0.07, y - 0.05), d)], f)


# Split and round firewood, its sawn ends out: on the porch by the right window, and under the woodshed roof.
const STACKS := [[Vector3(3.36, FY, 3.86), Vector3.RIGHT, Vector3.FORWARD, 0.86, 0.46, 5], [Vector3(4.96, 0.0, 0.42), Vector3.FORWARD, Vector3.LEFT, 2.9, 0.56, 8]]
const STICK := 0.145


static func _firewood(st: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var id := 900
	for s: Array in STACKS:
		var u: Vector3 = s[1]
		var d: Vector3 = s[2]
		var n := int(float(s[3]) / STICK)
		for row in int(s[5]):
			for i in n - row % 2:
				id += 1
				var r := STICK * rng.randf_range(0.47, 0.53)
				var c: Vector3 = (s[0] as Vector3) + u * (STICK * (i + 0.5 + 0.5 * (row % 2))) + Vector3.UP * (STICK * 0.5 + row * STICK * 0.88)
				round_log(st, c + d * float(s[4]), c - d * rng.randf_range(0.0, 0.05), r, id, 7, 0, rng.randf() * 3.0, r, false)


# ---------------------------------------------------------------- the stones

# Fieldstones laid in rough courses over a flat face: o its lower left corner, u along, v up, w by h; hole [u0, u1, v0, v1]
# is left bare; over: how far the end stones reach past the face's sides (round a corner).
static func stones(st: SurfaceTool, o: Vector3, u: Vector3, v: Vector3, w: float, h: float, look: int, sd: int, hole := [], over := 0.03) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9100 + sd
	var n := u.cross(v).normalized()
	var y := 0.0
	while y < h - 0.02:
		var ch := rng.randf_range(0.17, 0.27)
		if h - y - ch < 0.12:
			ch = h - y
		var x := -over
		while x < w + over - 0.02:
			var cw := rng.randf_range(0.2, 0.46)
			if w + over - x - cw < 0.15:
				cw = w + over - x
			var x0 := x
			var x1 := x + cw
			x += cw
			if not hole.is_empty() and y + ch > float(hole[2]) + 0.03 and y < float(hole[3]) - 0.03 and x1 > float(hole[0]) and x0 < float(hole[1]):
				if x0 < float(hole[0]) - 0.07:
					x1 = hole[0]
				elif x1 > float(hole[1]) + 0.07:
					x0 = hole[1]
				else:
					continue
			var pal: Array = STONES[look]
			_stone(st, o + u * ((x0 + x1) * 0.5) + v * (y + ch * 0.5), u, v, n, x1 - x0, ch, Color(pal[rng.randi() % pal.size()]).darkened(rng.randf_range(0.0, 0.12)), rng, x0 < 0.0 or x1 > w)
		y += ch


# One stone: eight uneven corners, a rounded shoulder, a low crown. (back: one that reaches past a corner shows its back there, so it has one.)
static func _stone(st: SurfaceTool, c: Vector3, u: Vector3, v: Vector3, n: Vector3, w: float, h: float, col: Color, rng: RandomNumberGenerator, back := false) -> void:
	FK.grp(st, rng.randf())
	st.set_uv(Vector2(0.0, 1.0))
	var a := w * 0.5 - 0.003
	var b := h * 0.5 - 0.003
	var cu := minf(a, b) * rng.randf_range(0.16, 0.42)
	var d := rng.randf_range(0.028, 0.05)
	var pts := [Vector2(-a, -b + cu), Vector2(-a + cu, -b), Vector2(a - cu, -b), Vector2(a, -b + cu), Vector2(a, b - cu), Vector2(a - cu, b), Vector2(-a + cu, b), Vector2(-a, b - cu)]
	var lo := []
	var hi := []
	for p: Vector2 in pts:
		p += Vector2(rng.randf_range(-0.008, 0.002) * signf(p.x), rng.randf_range(-0.008, 0.002) * signf(p.y))
		var q := p * (1.0 - minf(0.026 / minf(a, b), 0.35))
		lo.append(c + u * p.x + v * p.y - n * 0.012)
		hi.append(c + u * q.x + v * q.y + n * d * rng.randf_range(0.82, 1.0))
	var top := c + n * d * 1.12 + u * rng.randf_range(-0.2, 0.2) * a
	for i in 8:
		var j := (i + 1) % 8
		CP._quad(st, lo[i], lo[j], hi[j], hi[i], col, ((lo[i] as Vector3) + lo[j]) * 0.5 - c + n * 0.03)
		CP._tri(st, hi[i], hi[j], top, col, n)
		if back and i > 0 and i < 7:
			CP._tri(st, lo[0], lo[i], lo[j], col.darkened(0.15), -n)


static func _stonework(st: SurfaceTool, look: int) -> void:
	var X := Vector3.RIGHT
	var Y := Vector3.UP
	var Z := Vector3.BACK
	# the chimney: outside, inside, and its two sides (outside and inside the wall)
	for i in 3:
		var c: Array = CHIMNEY[i]
		var hw: float = c[2]
		var h := float(c[4]) - float(c[3])
		var y: float = c[3]
		stones(st, Vector3(c[0], y, -hw), Z, Y, hw * 2.0, h, look, 10 + i)
		if i < 2:
			var o := FY if i == 0 else y
			stones(st, Vector3(c[1], o, hw), -Z, Y, hw * 2.0, y + h - o if i == 0 else h, look, 20 + i, [hw - FIREBOX[0], hw + FIREBOX[0], 0.0, FIREBOX[1] - FY] if i == 0 else [])
		else:
			stones(st, Vector3(c[1], y, hw), -Z, Y, hw * 2.0, h, look, 22)
		for s: float in [-1.0, 1.0]:
			var spans := [[float(c[0]), -CX - 0.08], [-CX + 0.08, float(c[1])]] if i < 2 else [[float(c[0]), float(c[1])]]
			for e in spans.size():
				var sp: Array = spans[e]
				var o := maxf(y, FY if e == 1 else 0.0)
				var wide: float = sp[1] - sp[0]
				if s > 0.0:
					stones(st, Vector3(sp[0], o, hw), X, Y, wide, y + h - o, look, 40 + i * 4 + e, [], 0.02)
				else:
					stones(st, Vector3(sp[1], o, -hw), -X, Y, wide, y + h - o, look, 60 + i * 4 + e, [], 0.02)
	# the foot of the walls, and the porch's base
	var ex := CX + 0.18
	var ez := CZ + 0.18
	stones(st, Vector3(ex, 0, -ez), -X, Y, ex * 2.0, 0.345, look, 80, [ex - BACK_DOOR[1] - 0.8, ex - BACK_DOOR[1] + 0.8, 0.0, 1.0])
	stones(st, Vector3(ex, 0, ez), -Z, Y, ez * 2.0, 0.345, look, 81)
	stones(st, Vector3(-ex, 0, -ez), Z, Y, ez - 1.12, 0.345, look, 82)
	stones(st, Vector3(-ex, 0, 1.12), Z, Y, ez - 1.12, 0.345, look, 83)
	var pz := DECK_Z - 0.1
	stones(st, Vector3(-4.4, 0, pz), X, Y, 8.8, FY - 0.065, look, 84, [4.4 + DOOR[1] - 0.94, 4.4 + DOOR[1] + 0.94, 0.0, 1.0])
	stones(st, Vector3(4.4, 0, pz), -Z, Y, pz - ez, FY - 0.065, look, 85)
	stones(st, Vector3(-4.4, 0, ez), Z, Y, pz - ez, FY - 0.065, look, 86)


# ---------------------------------------------------------------- lit windows

# Behind a shut window's glass, seen from outside only: curtains and the room's light.
static func _pane(st: SurfaceTool, w: Array) -> void:
	var hw := float(w[2]) * 0.5 - 0.05
	var c := [[-hw, w[3]], [hw, w[3]], [hw, w[4]], [-hw, w[4]]]
	var out: Vector3 = at(w[0], 0, 0, 1) - at(w[0], 0, 0, 0)
	var flip := 1.0 if w[0] in ["front", "left"] else -1.0
	var v := []
	for i in 4:
		v.append([at(w[0], float(w[1]) + float(c[i][0]), c[i][1], 0.04), Vector2(0.5 + 0.5 * flip * float(c[i][0]) / hw, 0.0 if i < 2 else 1.0)])
	for t: Array in [[0, 1, 2], [0, 2, 3]]:
		var tri := [v[t[0]], v[t[1]], v[t[2]]]
		if ((tri[1][0] as Vector3) - tri[0][0]).cross((tri[2][0] as Vector3) - tri[0][0]).dot(out) > 0.0:
			tri = [tri[0], tri[2], tri[1]]
		for q: Array in tri:
			st.set_color(Color(fposmod(float(w[1]) * 0.37 + 0.2, 1.0), 0, 0))
			st.set_normal(out)
			st.set_uv(q[1])
			st.add_vertex(q[0])


static var _pane_mats := {}


# Its own materials (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	return [log_material(0), pane_material(false)]


static func pane_material(hell: bool) -> ShaderMaterial:
	if not _pane_mats.has(hell):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://scripts/shader_ahead.gd").of(PANE)
		sm.set_shader_parameter("light", Vector3(1.0, 0.34, 0.1) if hell else Vector3(1.0, 0.66, 0.3))
		sm.set_shader_parameter("cloth", Vector3(0.45, 0.08, 0.05) if hell else Vector3(0.78, 0.3, 0.16))
		_pane_mats[hell] = sm
	return _pane_mats[hell]


const PANE := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never;
uniform vec3 light = vec3(1.0, 0.66, 0.3);
uniform vec3 cloth = vec3(0.78, 0.3, 0.16);
void fragment() {
	if (!FRONT_FACING) { discard; }
	vec2 p = UV;
	float side = abs(p.x - 0.5) * 2.0;
	// two curtains tied back at a third of the height, a short valance over them
	float open = mix(0.86, 0.5, smoothstep(0.1, 0.36, p.y));
	open = mix(open, 0.1, smoothstep(0.36, 1.0, p.y) * smoothstep(0.36, 1.0, p.y));
	float cur = smoothstep(open - 0.015, open + 0.015, side);
	float val = smoothstep(0.86, 0.868, p.y + 0.012 * sin(p.x * 60.0));
	cur = max(cur, val);
	float fold = 0.72 + 0.28 * sin((side - open * 0.6) * 46.0 + p.y * 3.0 + COLOR.r * 6.0);
	float glow = exp(-dot((p - vec2(0.5 + 0.2 * (COLOR.r - 0.5), 0.42)) * vec2(1.5, 1.9), (p - vec2(0.5, 0.42)) * vec2(1.5, 1.9)));
	vec3 room = light * (0.35 + 0.95 * glow);
	vec3 drape = light * cloth * fold * (0.55 + 0.6 * glow);
	ALBEDO = vec3(0.02);
	EMISSION = mix(room, drape, cur) * 1.25;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = mix(0.72, 0.96, cur);
}
"""


# ---------------------------------------------------------------- the logs' material

static var _log_mats := {}
static var _log_shader: Shader


static func log_material(look: int) -> ShaderMaterial:
	if _log_mats.has(look):
		return _log_mats[look]
	if _log_shader == null:
		var c := Finish.log_shader()
		c = c.replace("obj = VERTEX;", VERTEX).replace("onr = NORMAL;", "").replace("wpos = MODEL_MATRIX[3].xyz;", "")
		c = c.replace("varying flat vec3 wpos;", "varying flat vec3 wpos;\nvarying flat vec3 ax;\nvarying flat vec3 ay;\nvarying float chk;\nuniform vec3 chink_col = vec3(0.86, 0.82, 0.74);\nuniform float ember = 0.0;")
		c = c.replace("	if (part > 0.25) {", "	vec3 emit = vec3(0.0);\n	if (chk > 0.5) {" + CHINKING + "	} else if (part > 0.25) {")
		c = c.replace("MODEL_NORMAL_MATRIX * normalize(n - slope)", "MODEL_NORMAL_MATRIX * (mat3(ax, ay, cross(ax, ay)) * normalize(n - slope))")
		c = c.replace("	SPECULAR = spec;", "	SPECULAR = spec;\n	EMISSION = emit;")
		_log_shader = load("res://scripts/shader_ahead.gd").of(c)
	var w: int = WOOD[look]
	var sm := LogCabin.material(w).duplicate() as ShaderMaterial
	sm.shader = _log_shader
	for p: String in ["side_col", "cut_col", "ring_col", "heart_col", "knot_col", "heart_amt", "rings", "bark", "weather", "rough_side", "rough_cut"]:
		sm.set_shader_parameter(p, LogCabin.material(w).get_shader_parameter(p))
	sm.set_shader_parameter("left", BARK[look])
	var cc := Color(CHINK[look])
	sm.set_shader_parameter("chink_col", Vector3(cc.r, cc.g, cc.b))
	sm.set_shader_parameter("ember", 1.0 if look == 3 else 0.0)
	_log_mats[look] = sm
	return sm


const VERTEX := """obj = vec3(UV.x, UV.y, UV2.x);
	wpos = vec3(UV2.y, 0.0, 0.0);
	chk = COLOR.b;
	ax = normalize(TANGENT);
	vec3 rf = abs(ax.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0);
	ay = normalize(rf - ax * dot(rf, ax));
	onr = vec3(dot(NORMAL, ax), dot(NORMAL, ay), dot(NORMAL, cross(ax, ay)));"""

# Lime mortar troweled between the logs: a little uneven, hairline cracks. Embers: a crust of ash, broken over a slow glow.
const CHINKING := """
		vec3 q = vec3(obj.x, obj.y, wpos.x);
		float lump = n3(q * vec3(5.0, 26.0, 1.0));
		float gr = n3(q * 160.0) * seen(160.0, w) + 0.5 * (1.0 - seen(160.0, w));
		vec2 cc = vec2(floor(q.x / 0.6), floor(q.y / 0.145 + 0.5));
		float cx = (cc.x + 0.15 + 0.7 * ih(cc + 3.0)) * 0.6 + 0.02 * (n3(vec3(q.y * 34.0, cc)) - 0.5);
		float ck = (1.0 - smoothstep(0.0012, 0.0032, abs(q.x - cx))) * step(0.45, ih(cc + 9.0));
		col = chink_col * (0.84 + 0.18 * lump + 0.1 * (gr - 0.5));
		col *= 1.0 - 0.45 * ck * seen(70.0, w);
		slope.y += (n3(q * vec3(9.0, 60.0, 1.0)) - 0.5) * 0.5 * seen(60.0, w);
		slope.x += (n3(q * vec3(24.0, 30.0, 1.0) + 5.0) - 0.5) * 0.4 * seen(30.0, w);
		if (ember > 0.5) {
			float hot = n3(q * vec3(7.0, 22.0, 1.0) + 3.0) * 0.6 + n3(q * vec3(23.0, 60.0, 1.0)) * 0.4;
			float breathe = 0.82 + 0.18 * sin(TIME * 0.9 + 9.0 * n3(vec3(q.x * 0.8, q.y * 0.8, 2.0)));
			float crust = smoothstep(0.42, 0.54, hot);
			vec3 fire = mix(vec3(0.75, 0.07, 0.01), vec3(1.0, 0.45, 0.1), smoothstep(0.42, 0.2, hot));
			emit = fire * (1.0 - crust) * breathe * 1.25;
			col = mix(vec3(0.12, 0.03, 0.01), vec3(0.2, 0.18, 0.17) * (0.6 + 0.6 * gr), crust);
		}
		rough = 0.95;
		spec = 0.12;
"""
