# The demon school (Ted, Dec 6, notes 17-20 and 22-29): the classroom's footprint, two storeys of worn dark brick
# under a hipped slate roof with a little belfry, on a foundation of big rough blocks (the AI-made stone). Every
# window is shut for good (grimy glass behind bars, or boarded over) bar three open: two broken right out and one
# with its boards torn off (Ted, Dec 9, note 19662), each big enough for an angel as well as a demon: one beside the
# ground floor's desks, one upstairs at the front, one upstairs at the back by the practice angel.
#   Ground floor: ordinary lessons, with a twist (the blackboard's sums, the posters, the clock).
#   Upstairs, up a stair along the left wall: Mischief 101 (taunting, hellfire aim, possession, a practice angel,
#   a pitchfork rack, the detention corner, paper aeroplanes on fire).
# build() is HollowBuildings' Bld boxes (what you bump into, the flicker check); dress() the fine work: one cached
# "Dressing" mesh per look (demon_school_room.gd inside, demon_school_out.gd outside) and a few lights.
# Where things stand is in demon_school_plan.gd. Surfaces: demon_school_shaders.gd (Bld materials 600 and up).
extends RefCounted

const P = preload("res://scripts/demon_school_plan.gd")
const S = preload("res://scripts/demon_school_shaders.gd")
const ROOM = preload("res://scripts/demon_school_room.gd")
const OUT = preload("res://scripts/demon_school_out.gd")
const EXTRAS = preload("res://scripts/demon_school_extras.gd")
const SWARM = preload("res://scripts/demon_school_swarm.gd")
const Graphics = preload("res://scripts/graphics.gd")
const B13 = preload("res://scripts/finish2_b13.gd")

# The builder's materials (HollowBuildings._mat hands 600 and up to material() below).
enum { BRICK = 600, FOUND = 601, ROOF = 602, PLASTER = 603, BOARDS = 604, TRIM = 605, GLASS = 606, STONE = 607, STAIR = 608, PANEL = 609 }

# Four looks: the brick (darker and dirtier than the classroom's), the paint on its woodwork, the rooms' walls,
# the slates.
const BRICKS := ["#5e2a22", "#664a33", "#4a4645", "#523040"]
const PAINT := ["#3b5228", "#5e1a1a", "#8e4419", "#432a55"]       # bile, oxblood, rust, bruise
const WALLS := ["#7c8a5a", "#9c8452", "#6f7b80", "#8a6c74"]       # the plaster: old school green, mustard, grey, mauve
const UPWALLS := ["#9a6f5e", "#8a8a5a", "#8a6f86", "#7a8f78"]     # upstairs (a shade wickeder)
const SLATES := ["#3b3842", "#4a3c36", "#30343a", "#3e3249"]
const STONE_COL := Color("#7a746b")
const FOUND_COL := Color("#8c877e")
const OAK := Color("#5e3f28")
const PANEL_COL := Color("#4c2e1e")


static func look_paint(look: int) -> Color:
	return Color(PAINT[clampi(look, 0, 3)])


# ---------------------------------------------------------------- what you bump into

# A wall's place: [axis, c (its middle), a0, a1, out (+1 / -1)]
static func wall_at(side: String) -> Array:
	match side:
		"front": return [0, P.HD - P.T * 0.5, -P.HW, P.HW, 1.0]
		"back": return [0, -P.HD + P.T * 0.5, -P.HW, P.HW, -1.0]
		"right": return [1, P.HW - P.T * 0.5, -P.HD + P.T, P.HD - P.T, 1.0]
	return [1, -P.HW + P.T * 0.5, -P.HD + P.T, P.HD - P.T, -1.0]


# The openings of one side on one storey (fl 1 or 2), as HollowBuildings._op dictionaries. A door is cut right to
# the ground (its threshold is a stone of its own).
static func ops_of(HB, side: String, fl: int) -> Array:
	var out := []
	for o: Array in P.OPENINGS[side]:
		var up := float(o[2]) >= P.F2
		if up != (fl == 2):
			continue
		var k: String = o[4]
		out.append(HB._op(float(o[0]), float(o[1]), 0.0 if k == "door" else float(o[2]), float(o[3]), "door" if k == "door" else "win"))
	return out


static func kind_of(side: String, u: float, b: float) -> String:
	for o: Array in P.OPENINGS[side]:
		if absf(float(o[0]) - u) < 0.01 and (float(o[2]) >= P.F2) == (b >= P.F2):
			return o[4]
	return "glass"


# Openings cut wider for the linings. A door's is cut where DoorKit says (cuts: side -> [u, half width, top], from
# OUT.door_cuts): the wainscot runs 2 mm in under its casing or into its frame (Ted, Dec 7, 5A), the plaster behind
# it `tuck` further (their two ends in one plane would flicker).
static func _wider(ops: Array, by: float, cut = null, tuck := 0.0) -> Array:
	var res := []
	for o: Dictionary in ops:
		var o2 := o.duplicate()
		o2["w"] += by
		o2["t"] += by * 0.5
		if o2["k"] == "door":
			o2["k"] = "hole"
			o2["b"] = -1.0
			if cut != null:
				o2["u"] = cut[0]
				o2["w"] = (float(cut[1]) - tuck) * 2.0
				o2["t"] = float(cut[2]) - tuck
		else:
			o2["b"] -= by * 0.5
		res.append(o2)
	return res


static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var brick := Color(BRICKS[look])
	var paint := look_paint(look)
	# ---- the walls: worn brick, a storey at a time
	for side: String in ["front", "back", "right", "left"]:
		var at := wall_at(side)
		for fl in [1, 2]:
			var ops := ops_of(HB, side, fl)
			b.wall(BRICK, at[0], at[1], at[2], at[3], 0.0 if fl == 1 else P.F2, P.F2 if fl == 1 else P.H, P.T, ops, brick)
			for op: Dictionary in ops:
				_surround(b, at, op, kind_of(side, op["u"], op["b"] if op["k"] != "door" else P.FLOOR))
	# the foundation: big rough blocks round the foot, cut for the doors (looks only, as far out as the stone goes:
	# it has its own boxes to bump into)
	var plinth := {}
	for side: String in ["front", "back"]:
		plinth[side] = []
		for op: Dictionary in ops_of(HB, side, 1):
			if op["k"] == "door":
				plinth[side].append(HB._op(op["u"], op["w"] + 0.3, -1.0, op["t"], "hole"))
	b.shell(FOUND, P.W + 0.16, P.D + 0.16, 0.0, 0.6, plinth, FOUND_COL, FOUND_COL, null, true, 0.21, false)
	# thresholds and doorsteps
	for side: String in ["front", "back"]:
		var at := wall_at(side)
		for op: Dictionary in ops_of(HB, side, 1):
			if op["k"] != "door":
				continue
			var u0: float = op["u"] - op["w"] * 0.5
			var u1: float = op["u"] + op["w"] * 0.5
			var zo: float = at[1] + at[4] * P.T * 0.5
			var zi: float = at[1] - at[4] * P.T * 0.5
			b.ab(STONE, Vector3(u0, 0.0, minf(zo, zi)), Vector3(u1, P.FLOOR, maxf(zo, zi)), STONE_COL.darkened(0.1))
			var s0 := zo
			var s1: float = zo + at[4] * 0.5
			b.ab(STONE, Vector3(u0 - 0.13, 0.0, minf(s0, s1)), Vector3(u1 + 0.13, 0.1, maxf(s0, s1)), STONE_COL.darkened(0.18))
	# a stone band between the storeys and a cornice under the eaves (the sides' run into the front's and back's)
	_bands(b, 3.45, 3.7, 0.1, 0.012)
	_bands(b, 6.55, 6.8, 0.15, 0.014)
	# ---- the roof: hipped, slates, the eaves well out
	_roof(b, Color(SLATES[look]))
	# the chimney (a little out of true) and the belfry's base on the ridge
	var lean := Basis(Vector3.BACK, 0.035) * Basis(Vector3.RIGHT, -0.02)
	b.box(BRICK, OUT.CHIMNEY + Vector3(0, 1.72, 0), Vector3(0.72, 3.44, 0.92), brick.darkened(0.08), true, lean)
	b.box(STONE, OUT.CHIMNEY + Vector3(0, 1.72, 0) + lean * Vector3(0, 1.78, 0), Vector3(0.9, 0.12, 1.1), STONE_COL, false, lean)
	b.box(TRIM, Vector3(0, OUT.BELFRY_Y - 0.65, 0), Vector3(1.4, 1.3, 1.4), paint.darkened(0.25), true)
	# ---- the glass in the shut windows (what you bump into; the boarded ones are boxes of their own)
	for side: String in ["front", "back", "right", "left"]:
		var at := wall_at(side)
		for o: Array in P.OPENINGS[side]:
			var k: String = o[4]
			if k == "door" or k == "broken" or k == "pried":
				continue
			var u: float = o[0]
			var hw: float = float(o[1]) * 0.5 - 0.003
			var y0: float = float(o[2]) + 0.014
			var y1: float = float(o[3]) - 0.003
			var c: float = at[1] + at[4] * (0.03 if k == "glass" else 0.1)
			if k == "glass":
				if at[0] == 0:
					b.ab(GLASS, Vector3(u - hw, y0, c - 0.008), Vector3(u + hw, y1, c + 0.008), Color(0.55, 0.6, 0.5))
				else:
					b.ab(GLASS, Vector3(c - 0.008, y0, u - hw), Vector3(c + 0.008, y1, u + hw), Color(0.55, 0.6, 0.5))
			elif at[0] == 0:
				b.solid(Vector3(u - hw, y0, c - 0.03), Vector3(u + hw, y1, c + 0.03))
			else:
				b.solid(Vector3(c - 0.03, y0, u - hw), Vector3(c + 0.03, y1, u + hw))
	# ---- the floors and ceilings
	var boards := Color("#6a4a30")
	b.ab(BOARDS, Vector3(-P.IX, 0.0, -P.IZ), Vector3(P.IX, P.FLOOR, P.IZ), boards)
	var s0 := P.F2 - P.SLAB
	b.ab(BOARDS, Vector3(P.HOLE_X, s0, -P.IZ), Vector3(P.IX, P.F2, P.IZ), boards.lightened(0.04))
	b.ab(BOARDS, Vector3(-P.IX, s0, -P.IZ), Vector3(P.HOLE_X, P.F2, P.HOLE_Z0), boards.lightened(0.04))
	b.ab(BOARDS, Vector3(-P.IX, s0, P.HOLE_Z1), Vector3(P.HOLE_X, P.F2, P.IZ), boards.lightened(0.04))
	b.ab(BOARDS, Vector3(-P.IX, P.CEIL, -P.IZ), Vector3(P.IX, P.CEIL + 0.2, P.IZ), boards)
	# the ground floor's beams (the middle one ends on a trimmer along the stairwell), and two tie beams upstairs
	var timber := Color("#3e2a1c")
	for z: float in P.BEAMS_Z:
		var x0 := P.HOLE_X + 0.15 if z > P.HOLE_Z0 and z < P.HOLE_Z1 else -P.IX
		b.ab_solid(HB.TIMBER, Vector3(x0, P.BEAM_Y, z - 0.11), Vector3(P.IX, s0 + 0.02, z + 0.11), timber)
	b.ab_solid(HB.TIMBER, Vector3(P.HOLE_X - 0.02, P.BEAM_Y + 0.02, P.HOLE_Z0 - 0.2), Vector3(P.HOLE_X + 0.18, s0, P.HOLE_Z1 + 0.2), timber)
	for z: float in [-2.3, 2.3]:
		b.ab_solid(HB.TIMBER, Vector3(-P.IX, P.CEIL - 0.24, z - 0.1), Vector3(P.IX, P.CEIL + 0.02, z + 0.1), timber)
	# ---- the stairs: oak treads, oxblood risers, solid to the floor; a ramp under them to walk on
	for i in range(1, P.STEPS):
		var za := P.Z0 - P.RUN * (i - 1)
		var zb := P.Z0 - P.RUN * i
		var top := P.FLOOR + P.RISE * i
		b.ab(STAIR, Vector3(P.SX0, P.FLOOR, zb), Vector3(P.SX1, top, za), OAK)
		b.ab(HB.TIMBER, Vector3(P.SX0 + 0.01, top - 0.035, za - 0.05), Vector3(P.SX1 + 0.02, top + 0.012, za + 0.025), OAK.lightened(0.08), false)
	var ramp := ConvexPolygonShape3D.new()
	var zf := P.Z0 + P.RUN
	var pts := PackedVector3Array()
	for x: float in [P.SX0, P.SX1]:
		pts.append_array([Vector3(x, P.FLOOR, zf), Vector3(x, P.F2, P.HOLE_Z0), Vector3(x, P.FLOOR, P.HOLE_Z0)])
	ramp.points = pts
	ramp.set_meta("ramp", true)   # (nobody sees it: a fire lies on the steps, fire_lay.gd)
	b.shapes.append([ramp, Transform3D()])
	# the handrail up the open side (from the second step) and the balustrade round the stairwell upstairs
	var foot := Vector3(P.RAIL_X, P.FLOOR + P.RISE * 2.0, P.Z0 - P.RUN)
	var head := Vector3(P.RAIL_X, P.F2, P.HOLE_Z0)
	var sl := head - foot
	b.cbox((foot + head) * 0.5 + Vector3(0, 0.5, 0), Vector3(0.1, 1.0, sl.length()), Basis(Vector3.RIGHT, atan2(sl.y, -sl.z)))
	b.cbox(Vector3(P.UP_RAIL_X, P.F2 + 0.5, (P.HOLE_Z0 + P.HOLE_Z1 + 0.1) * 0.5), Vector3(0.12, 1.0, P.HOLE_Z1 + 0.1 - P.HOLE_Z0))
	b.cbox(Vector3((-P.IX + P.UP_RAIL_X) * 0.5, P.F2 + 0.5, P.HOLE_Z1 + 0.05), Vector3(P.UP_RAIL_X + P.IX, 1.0, 0.12))
	# ---- inside the outer walls: plaster over a wainscot, a storey at a time
	var wall_col := Color(WALLS[look])
	var up_col := Color(UPWALLS[look])
	var cuts := OUT.door_cuts(look)
	for side: String in ["front", "back", "right", "left"]:
		for fl in [1, 2]:
			var ops := ops_of(HB, side, fl)
			var y0 := P.FLOOR if fl == 1 else P.F2
			var y1 := s0 if fl == 1 else P.CEIL
			_lining(b, side, y0 + 0.01, y1 - 0.01, 0.012, 0.006, _wider(ops, 0.06, cuts.get(side), 0.012), PLASTER, wall_col if fl == 1 else up_col)
			_lining(b, side, y0 - 0.02, y0 + (0.95 if fl == 1 else 0.9), 0.036, 0.014, _wider(ops, 0.1, cuts.get(side)), PANEL, PANEL_COL)
	# (the left wall between the storeys, over the stair: plaster, a few mm in front of the linings it overlaps)
	b.ab(PLASTER, Vector3(-P.IX - 0.002, s0 - 0.06, P.HOLE_Z0 + 0.01), Vector3(-P.IX + 0.016, P.F2 + 0.03, P.HOLE_Z1 - 0.01), wall_col, false)
	# ---- the furniture you bump into (its fine work is dress()'s)
	ROOM.build(b, look, HB)
	OUT.build(b, look, HB)


# Stone round an opening: a lintel with a keystone, a sill under a window, and dressed jamb stones by a door.
static func _surround(b, at: Array, op: Dictionary, kind: String) -> void:
	var axis: int = at[0]
	var c: float = at[1]
	var out: float = at[4]
	var u: float = op["u"]
	var u0: float = u - op["w"] * 0.5
	var u1: float = u + op["w"] * 0.5
	var t: float = op["t"]
	var col := STONE_COL
	var put := func(m: int, ua: float, ub: float, ya: float, yb: float, da: float, db: float, cc: Color, grow := true) -> void:
		# da..db: how far out of the wall's middle (toward the street) the piece's two faces stand
		var p0: Vector3
		var p1: Vector3
		var ca := c + out * da
		var cb := c + out * db
		if axis == 0:
			p0 = Vector3(ua, ya, minf(ca, cb))
			p1 = Vector3(ub, yb, maxf(ca, cb))
		else:
			p0 = Vector3(minf(ca, cb), ya, ua)
			p1 = Vector3(maxf(ca, cb), yb, ub)
		if grow:
			b.ab(m, p0, p1, cc, false)
		else:
			b.box(m, (p0 + p1) * 0.5, p1 - p0, cc, false)
	put.call(STONE, u0 - 0.15, u1 + 0.15, t - 0.012, t + 0.22, -0.095, 0.16, col)
	put.call(STONE, u - 0.11, u + 0.11, t - 0.03, t + 0.28, -0.06, 0.19, col.lightened(0.06))
	if kind == "door":
		# jamb stones, long and short in turn, each its own depth (none shares a face's plane with the next); the
		# two at the foot stand proud of the foundation, whose blocks run on into them (Ted, Dec 7, 5A: no gap)
		var y := 0.0
		var i := 0
		while y < t - 0.05:
			var h := minf(0.32, t - 0.012 - y)
			var wdt := 0.34 if i % 2 == 0 else 0.22
			var d := (0.16 if i % 2 == 0 else 0.15) + (0.085 if i < 2 else 0.0)
			for sg: float in [-1.0, 1.0]:
				var e := u0 - 0.02 if sg < 0.0 else u1 + 0.02
				put.call(STONE, minf(e, e + sg * wdt), maxf(e, e + sg * wdt), y, y + h, 0.08, d, col.darkened(0.04 * (i % 3)), false)
			y += h
			i += 1
	else:
		put.call(STONE, u0 - 0.1, u1 + 0.1, op["b"] - 0.09, op["b"] + 0.012, -0.105, 0.19, col.darkened(0.05))


# A band of dressed stone round the outside at y0..y1, standing `out` proud (the side walls' a touch slimmer,
# running into the front's and back's).
static func _bands(b, y0: float, y1: float, out: float, slim: float) -> void:
	for sz: float in [-1.0, 1.0]:
		b.ab(STONE, Vector3(-P.HW - out, y0, minf(sz * (P.HD - 0.05), sz * (P.HD + out))), Vector3(P.HW + out, y1, maxf(sz * (P.HD - 0.05), sz * (P.HD + out))), STONE_COL, false)
	for sx: float in [-1.0, 1.0]:
		var o2 := out - slim
		b.ab(STONE, Vector3(minf(sx * (P.HW - 0.05), sx * (P.HW + o2)), y0 + slim, -P.HD - 0.02), Vector3(maxf(sx * (P.HW - 0.05), sx * (P.HW + o2)), y1 - slim, P.HD + 0.02), STONE_COL, false)


# The hipped roof: four slopes of slates (a top, an underside, the fascia round the eaves), each a solid.
static func _roof(b, col: Color) -> void:
	var xo := P.HW + P.OH
	var zo := P.HD + P.OH
	var ye := P.H - P.OH * P.PITCH
	var yr := P.H + P.HD * P.PITCH
	var rx := P.HW - P.HD
	var up := Vector3.UP * P.RT
	var e := [Vector3(-xo, ye, zo), Vector3(xo, ye, zo), Vector3(xo, ye, -zo), Vector3(-xo, ye, -zo)]
	var r0 := Vector3(-rx, yr, 0)
	var r1 := Vector3(rx, yr, 0)
	var slopes := [[[e[0], e[1], r1, r0], Vector3(0, 1, P.PITCH)], [[e[2], e[3], r0, r1], Vector3(0, 1, -P.PITCH)],
			[[e[1], e[2], r1], Vector3(P.PITCH, 1, 0)], [[e[3], e[0], r0], Vector3(-P.PITCH, 1, 0)]]
	for s: Array in slopes:
		var poly: Array = s[0]
		var n: Vector3 = (s[1] as Vector3).normalized()
		if poly.size() == 4:
			b.quad(ROOF, poly[0] + up, poly[1] + up, poly[2] + up, poly[3] + up, n, col)
			b.quad(ROOF, poly[0], poly[1], poly[2], poly[3], -n, col)
		else:
			b.tri(ROOF, poly[0] + up, poly[1] + up, poly[2] + up, n, col)
			b.tri(ROOF, poly[0], poly[1], poly[2], -n, col)
		var a: Vector3 = poly[0]
		var c: Vector3 = poly[1]
		b.quad(ROOF, a, c, c + up, a + up, Vector3(n.x, 0, n.z).normalized(), col)
		var sh := ConvexPolygonShape3D.new()
		var pts := PackedVector3Array()
		for p: Vector3 in poly:
			pts.append(p)
			pts.append(p + up)
		sh.points = pts
		b.shapes.append([sh, Transform3D()])


# A lining on the inside face of an outer wall, cut round its openings. back: how far into the wall its back
# face goes (different linings different, so their backs never share a plane).
static func _lining(b, side: String, y0: float, y1: float, th: float, back: float, ops: Array, m: int, col: Color) -> void:
	var at := wall_at(side)
	var inner: float = float(at[1]) - float(at[4]) * P.T * 0.5
	var c := inner - float(at[4]) * (th * 0.5 - back)
	var a0: float
	var a1: float
	if at[0] == 0:
		var e := 0.006 if th < 0.02 else 0.014   # (the wainscot's ends and the plaster's in different planes)
		a0 = -P.IX + e
		a1 = P.IX - e
	else:   # (the side linings stop short of the front's and back's, which run into the corners)
		a0 = -P.IZ + th + 0.008
		a1 = P.IZ - th - 0.008
	b.wall(m, at[0], c, a0, a1, y0, y1, th, ops, col, false)


# ---------------------------------------------------------------- materials

static var _mats := {}
static var _cache := {}


# The builder's surfaces (Bld materials 600 and up).
static func material(m: int, low: bool) -> ShaderMaterial:
	var key := "b%d_%d" % [m, int(low)]
	if _mats.has(key):
		return _mats[key]
	var sm := ShaderMaterial.new()
	if m == GLASS:
		sm.shader = _shader("glass", S.GLASS)
	else:
		sm.shader = _shader("shell", S.SHELL)
		sm.set_shader_parameter("mode", m - BRICK)
		if m == FOUND:
			sm.set_shader_parameter("found_c", load("res://assets/textures/demon_school/found.png"))
			sm.set_shader_parameter("found_n", load("res://assets/textures/demon_school/found_n.png"))
	sm.set_shader_parameter("detail", not low)
	_mats[key] = sm
	return sm


static func _shader(key: String, code: String) -> Shader:
	if not _mats.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_mats[key] = sh
	return _mats[key]


# The dressing's buckets: name -> PARTS mode (and a picture for some).
const PARTS := {"paint": 0, "wood": 1, "iron": 2, "brass": 3, "paper": 4, "pages": 5, "cloth": 6, "board_down": 7, "board_up": 7,
		"atlas": 8, "sign": 15, "glow": 9, "flame": 10, "gum": 11, "bone": 12, "chalk": 13, "lamp": 14,
		"notes": 8, "spines": 16, "dk_paint": 0, "dk_wood": 1, "dk_iron": 2, "dk_brass": 3}
const PICTURES := {"board_down": "board_down", "board_up": "board_up", "atlas": "atlas", "sign": "sign", "notes": "notes",
		"spines": "notes"}


static func part(name: String, low: bool) -> Material:
	if name.begins_with("xs_"):
		return EXTRAS.material(name, low)   # the flying aeroplanes, their smoke, the chalk outline (demon_school_extras.gd)
	if name == "curios":   # (the skull on the teacher's desk: display_curios.gd, Dec 23)
		return load("res://scripts/display_curios.gd").material()
	if name == "flame":   # (the shared flame, flame_fx.gd: Dec 14; PARTS mode 10's cards were hard-edged and fast)
		return load("res://scripts/flame_fx.gd").material("hell")
	var key := "p%s_%d" % [name, int(low)]
	if _mats.has(key):
		return _mats[key]
	var sm := ShaderMaterial.new()
	if name == "glass":
		sm.shader = _shader("glass", S.GLASS)
	else:
		sm.shader = _shader("parts", S.PARTS)
		sm.set_shader_parameter("mode", PARTS.get(name, 0))
		if PICTURES.has(name):
			sm.set_shader_parameter("tex", load("res://assets/textures/demon_school/%s.png" % PICTURES[name]))
	sm.set_shader_parameter("detail", not low)
	_mats[key] = sm
	return sm


# ---------------------------------------------------------------- the fine work

static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	var low := Graphics.quality <= 0
	# (until HollowBuildings hands materials 600 and up to material(), they arrive as the music store's: put ours on)
	var shell := root.get_node_or_null("Mesh") as MeshInstance3D
	if shell != null and shell.mesh != null:
		for i in shell.mesh.get_surface_count():
			var sm := shell.mesh.surface_get_material(i) as ShaderMaterial
			if sm != null and sm.shader != null and not sm.shader.code.contains("found_c"):
				var mode = sm.get_shader_parameter("mode")
				if mode is int and mode >= BRICK - 300 and mode <= PANEL - 300:
					shell.set_surface_override_material(i, material(mode + 300, low))
	var key := "%d_%d" % [look, int(low)]
	if not _cache.has(key):
		var k := {}
		OUT.dress(k, look)
		ROOM.dress(k, look)
		var mesh := ArrayMesh.new()
		var names: Array = k.keys()
		names.sort()
		var whole := []   # (what the shaders move, see-through glass, and paper thinner than the gap settle() looks for)
		for m: String in names:
			var st: SurfaceTool = k[m]
			if m.begins_with("dk_"):
				_commit_kit(st, mesh)
			else:
				st.index()
				if m == "curios":
					st.generate_normals()
				st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, part(m, low))
			if m.begins_with("xs_") or m in ["flame", "paper", "pages", "glass", "notes", "curios"]:
				whole.append(mesh.get_surface_count() - 1)
		B13.join(mesh, B13.made("globe", B13.globe.bind(ROOM.GLOBE)))
		mesh = B13.settle(mesh, [[P.FLOOR, -P.IX, P.IX, -P.IZ, P.IZ], [P.F2, P.HOLE_X, P.IX, -P.IZ, P.IZ], [P.F2, -P.IX, P.HOLE_X, -P.IZ, P.HOLE_Z0]], whole)
		_cache[key] = mesh
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[key]
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	# the lights: two a storey, warm and a little red (no glints, no haze), and the lantern by the door
	for l: Array in ROOM.LIGHTS + OUT.LIGHTS:
		var o := OmniLight3D.new()
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = l[3]
		o.light_specular = 0.0
		o.light_volumetric_fog_energy = 0.0
		o.position = l[0]
		root.add_child(o)
	# the aeroplanes upstairs mob an angel (on that angel's own screen only: demon_school_swarm.gd)
	root.add_child(SWARM.new())


# The doors' buckets (DoorKit draws with smoothing groups and no normals or UV): normals from the groups, and a UV
# per flat face in metres along its longer side, so the wood shader's grain runs along every board, stile and rail.
static func _commit_kit(st: SurfaceTool, mesh: ArrayMesh) -> void:
	st.generate_normals()
	var a := st.commit_to_arrays()
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if vs.is_empty():
		return
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var gs = a[Mesh.ARRAY_TEX_UV2]
	var groups := {}
	for i in vs.size():
		var g := int((gs as PackedVector2Array)[i].x) if gs != null else 0
		if not groups.has(g):
			groups[g] = []
		(groups[g] as Array).append(i)
	var uv := PackedVector2Array()
	uv.resize(vs.size())
	for g in groups:
		var ids: Array = groups[g]
		var p0 := vs[ids[0]]
		var n := ns[ids[0]].normalized()
		# a side: from the first corner to the nearest other corner (a rectangle's diagonal is always the longer)
		var e1 := Vector3.ZERO
		var best := INF
		for i in ids:
			var dd := vs[i].distance_to(p0)
			if dd > 0.0005 and dd < best:
				best = dd
				e1 = vs[i] - p0
		if e1 == Vector3.ZERO or absf(e1.normalized().dot(n)) > 0.9:
			e1 = n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT)
		e1 = (e1 - n * e1.dot(n)).normalized()
		var e2 := n.cross(e1).normalized()
		var r1 := Vector2(INF, -INF)
		var r2 := Vector2(INF, -INF)
		for i in ids:
			var q1 := vs[i].dot(e1)
			var q2 := vs[i].dot(e2)
			r1 = Vector2(minf(r1.x, q1), maxf(r1.y, q1))
			r2 = Vector2(minf(r2.x, q2), maxf(r2.y, q2))
		if r2.y - r2.x > r1.y - r1.x:
			var t := e1
			e1 = e2
			e2 = t
		for i in ids:
			uv[i] = Vector2(vs[i].dot(e1), vs[i].dot(e2))
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = null
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)


# Every window drawn open (the two broken right out, the pried one): [the middle of the clear opening on its sill (the sash's
# bottom rail, which has a box to stand on), out] in building space (Ted, Dec 7, note 3; tests/test_props.gd).
static func open_windows(_look: int) -> Array:
	var res := []
	for side: String in ["front", "back", "right", "left"]:
		var at := OUT.wall_at(side)
		for o: Array in P.OPENINGS[side]:
			if o[4] == "broken" or o[4] == "pried":
				res.append([OUT.wp(at, o[0], float(o[2]) + 0.014 + 0.09, 0.03), OUT.wnorm(at)])
	return res


# A bucket of the dressing (made on first use).
static func s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		k[m] = st
	return k[m]
