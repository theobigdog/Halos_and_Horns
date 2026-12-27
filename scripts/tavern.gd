# The walk-in Tavern (hollow_buildings.gd kind "tavern"; Ted, Dec 10: "we should be able to enter a Tavern... expand a
# little and make some rooms inside"). The village's "great tun" (refined_village_a.gd `_tavern`, the structure
# medieval/building_tavern_blue, left as it is) grown into a two-storey alehouse, 10 x 8 m, in the same dress: lime-washed
# daub in oak framing over a stone plinth, leaded lights, and the giant tun lying on oak saddles on the flat deck roof,
# its tap leaking a trickle of beer down to a puddle by the steps (RV._tun: the same tun, tap and leak as the village's).
#
#   ground floor  the taproom (bar counter with three hand pumps, kegs on a stillage behind it with their own little taps,
#                 a back shelf, tables and benches, a stone hearth on the right wall), the kitchen behind it (work table,
#                 stone sink under the open back window, bare shelves, a cellar trapdoor, a flour barrel), and the stair
#                 up the left wall (an invisible 39-degree ramp along its nosings, a slab guard: the angel school's
#                 choke-point lessons, CLAUDE.md Dec 9 evening)
#   upstairs      a landing hall off the stair and two small guest rooms through plank doors (a bed, a chest each)
#
# Walls are drawn by the village kit in dress() (outer framed faces, inner lime faces, reveals meeting 13 cm in) and
# collide as plain boxes from build(); floors, stair, ceilings and joists are the builder's (Bld). Doors are DoorKit's;
# open windows are HouseKit casements (open_windows() lists them for the escape test). Furniture: tavern_inside.gd.
extends RefCounted

const RV = preload("res://scripts/refined_village_a.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const K = preload("res://scripts/house_kit.gd")
const DK = preload("res://scripts/door_kit.gd")
const P = preload("res://scripts/kitchen_parts.gd")

const W := 10.0
const D := 8.0
const HW := 5.0
const HD := 4.0
const T := 0.25
const FY := 0.6          # the ground floor (on the stone plinth; three steps up to the door)
const CEIL1 := 3.44      # the joists' undersides
const F2 := 3.7          # the upstairs floor
const CEIL2 := 6.55      # the upstairs ceiling
const EAVE := 6.75       # the wall tops, under the deck
const DECK := 6.95       # the deck the tun lies on
# the stair up the left wall: x band, foot (the first tread's front edge), treads, run (14 rises: the last onto the landing)
const SX0 := -4.75
const SX1 := -3.6
const ST_Z := 1.85
const ST_N := 13
const ST_RUN := 0.27
const ST_TOP := -1.66    # ST_Z - ST_N * ST_RUN: the landing's edge
const HOLE_Z := 1.3      # the stairwell runs from ST_TOP to here (headroom over the stair's foot)
const P0_Z := -1.6       # the partition between the taproom and the kitchen (0.12 thick)
const P1_X := 0.6        # upstairs: the landing | the guest rooms
const P2_Z := 0.0        # between the two guest rooms
# the front door [u, opening width, height]; the guest rooms' doors in P1 at z = +-ROOM_DOOR_Z
const DOOR := [0.4, 1.6, 2.45]
const ROOM_DOOR_Z := 1.9
# [side, u, w, bottom, top, state]: 0 shut (leaded lights), 1 thrown open (a demon climbs out of every one)
const WINS := [
	["front", -2.7, 1.3, 1.55, 2.95, 1], ["front", 3.3, 1.2, 1.55, 2.95, 0], ["left", 2.9, 1.0, 1.55, 2.85, 0],
	["back", 1.9, 1.3, 1.55, 2.85, 1], ["back", -1.6, 1.0, 1.55, 2.85, 0], ["right", -2.7, 1.0, 1.55, 2.85, 0],
	["front", -2.2, 1.2, 4.55, 5.9, 1], ["front", 2.7, 1.2, 4.55, 5.9, 1], ["back", -2.2, 1.0, 4.55, 5.9, 0],
	["back", 2.7, 1.2, 4.55, 5.9, 0], ["right", -2.0, 1.2, 4.55, 5.9, 1], ["left", -2.7, 1.0, 4.55, 5.9, 0]]
# the hearth's chimney breast on the right wall (x0, x1, z0, z1) and the stack's top
const BREAST := [4.15, 4.75, 1.2, 2.8]
const STACK_TOP := 8.75
# the tun: middle, length, belly and head radii
const TUN_C := Vector3(0.0, DECK + 0.1 + 2.45, 0.35)
const TUN_L := 7.6
const TUN_RM := 2.45
const TUN_RE := 2.25
# outside: the casks stacked at the back (middles, x and y), the firewood (its outer corner, how long) and the open crate
const BACK_CASKS := [[-3.4, 0.54], [-2.32, 0.54], [-2.86, 1.46]]
const LOGS := Vector3(1.86, 0.0, HD + 0.6)
const LOGS_RUN := 1.25
const CRATE := Vector3(3.6, 0.0, HD + 0.7)
const CRATE_SIZE := Vector3(0.75, 0.6, 0.7)
const CRATE_YAW := 0.15

const LIME := [Color(0.88, 0.85, 0.78), Color(0.9, 0.81, 0.62), Color(0.9, 0.79, 0.75), Color(0.8, 0.84, 0.86)]
const DOOR_COL := ["#5a3a22", "#3f5a3a", "#6a2a22", "#2f4a62"]
const FRAME := Color("#4a3424")
const STONE := Color(0.58, 0.57, 0.53)


static func _rise() -> float:
	return (F2 - FY) / (ST_N + 1)


# ---------------------------------------------------------------- doors

static func door(look: int) -> Dictionary:
	var sp := DK.on_wall("front", W, D, DOOR[0], FY, T)
	sp.merge({"side": "front", "u": DOOR[0], "w": DOOR[1], "h": DOOR[2], "style": "plank", "leaves": 1, "hinge": 1.0,
		"swing": -1.0, "open": -1.0, "exterior": true, "frame": "heavy", "proud": 0.05, "clear": [0.05, 0.045],
		"hardware": "ring", "col": Color(DOOR_COL[look]), "frame_col": FRAME}, true)
	return DK.make(sp)


# A guest room's door in the landing's partition (i 0: the front room, 1: the back room), opening into the room and
# folded back against the partition away from the bed.
static func room_door(look: int, i: int) -> Dictionary:
	var z := ROOM_DOOR_Z if i == 0 else -ROOM_DOOR_Z
	return DK.make({"at": Vector3(P1_X, F2, z), "along": Vector3.BACK, "out": Vector3.LEFT, "wall": 0.12, "w": 1.0,
		"h": 2.3, "style": "plank", "frame": "lining", "hinge": 1.0 if i == 0 else -1.0, "swing": -1.0, "open": -1.0,
		"col": Color(DOOR_COL[look]).lightened(0.12), "frame_col": Color("#6b4c32"), "casing_in": [0.085, 0.03],
		"casing_out": [0.085, 0.03]})


# ---------------------------------------------------------------- build(): what you walk on and bump into

static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var dd := door(look)
	# the walls: boxes to bump into round every opening (drawn in dress())
	for side: String in ["front", "back", "left", "right"]:
		for fl in 2:
			var y0 := FY if fl == 0 else F2
			var y1 := F2 if fl == 0 else EAVE
			var ops := []
			for w: Array in WINS:
				if w[0] == side and float(w[3]) > y0 and float(w[3]) < y1:
					ops.append([float(w[1]), float(w[2]), float(w[3]), float(w[4])])
			if side == "front" and fl == 0:
				ops.append([float(DOOR[0]), float(DOOR[1]), FY, FY + float(DOOR[2])])
			_cwall(b, side, y0, y1, ops)
	for w: Array in WINS:
		if int(w[5]) == 0:
			K.shut_window(b, W, D, w, 0.13)
		else:
			K.window_collide(b, W, D, w)
	DK.collide(b, dd)
	for i in 2:
		DK.collide(b, room_door(look, i))
	# the plinth and the ground floor's flagstones
	b.cbox(Vector3(0, FY * 0.5, 0), Vector3(W + 0.1, FY, D + 0.1))
	b.ab(HB.PAVED, Vector3(-HW + T, FY - 0.12, -HD + T), Vector3(HW - T, FY, HD - T), Color("#9a948a"), false, Vector3(0, 0, 0))
	# the steps up to the door
	for i in 3:
		var z0 := HD + 0.05 + 0.3 * i
		b.ab(HB.PAVED, Vector3(DOOR[0] - 1.0, 0.0, z0), Vector3(DOOR[0] + 1.0, FY - 0.2 * i, z0 + 0.3), Color("#a39d92").darkened(0.04 * i))
	# upstairs: boards on joists (their undersides are the taproom's ceiling), a hole for the stair
	var oak := Color("#5e4330")
	for r: Array in [[SX0, -HD + T, HW - T, ST_TOP], [SX1, ST_TOP, HW - T, HOLE_Z], [SX0, HOLE_Z, HW - T, HD - T]]:
		b.ab(HB.PLANKS, Vector3(r[0], F2 - 0.06, r[1]), Vector3(r[2], F2, r[3]), Color("#8a6444"))
	var jy := Vector2(CEIL1, F2 - 0.06)
	for x: float in [-2.8, -2.05, -1.3, -0.55, 0.2, 0.95, 1.7, 2.45, 3.2, 3.95, 4.62]:
		HB._timber(b, Vector3(x - 0.07, jy.x, -HD + T), Vector3(x + 0.07, jy.y, HD - T), oak.lightened(0.03 * (int(x * 4.0) % 2)), true)
	# the stairwell's trimmers: one along its open side, one across each end, short joists beyond them
	HB._timber(b, Vector3(SX1 + 0.01, jy.x - 0.02, -HD + T), Vector3(SX1 + 0.16, jy.y - 0.005, HD - T), oak.darkened(0.08), true)
	HB._timber(b, Vector3(SX0, jy.x - 0.01, ST_TOP - 0.19), Vector3(SX1 + 0.012, jy.y, ST_TOP - 0.045), oak.darkened(0.04), true)   # (set back clear of the top nosing)
	HB._timber(b, Vector3(SX0, jy.x - 0.01, HOLE_Z), Vector3(SX1 + 0.012, jy.y, HOLE_Z + 0.15), oak.darkened(0.04), true)
	HB._timber(b, Vector3(-4.25, jy.x, -HD + T), Vector3(-4.11, jy.y - 0.005, ST_TOP - 0.15), oak, true)
	HB._timber(b, Vector3(-4.25, jy.x, HOLE_Z + 0.15), Vector3(-4.11, jy.y - 0.005, HD - T), oak, true)
	# the upstairs ceiling, two tie beams under it
	b.ab(HB.PLASTER, Vector3(-HW + T, CEIL2, -HD + T), Vector3(HW - T, EAVE, HD - T), Color("#ece4d2"))
	for x: float in [-1.8, 2.7]:
		HB._timber(b, Vector3(x - 0.11, CEIL2 - 0.24, -HD + T), Vector3(x + 0.11, CEIL2 - 0.004, HD - T), oak.darkened(0.05), true)
	# the deck over everything (drawn in dress()), the tun on it, its saddles
	b.cbox(Vector3(0, (EAVE + DECK) * 0.5, 0), Vector3(W + 0.3, DECK - EAVE, D + 0.3))
	var tun := PackedVector3Array()
	for j in 16:
		var a := TAU * j / 16.0
		for e: Array in [[-0.5, TUN_RE], [0.0, TUN_RM], [0.5, TUN_RE]]:
			tun.append(TUN_C + Vector3(cos(a) * float(e[1]), sin(a) * float(e[1]), TUN_L * float(e[0])))
	var ts := ConvexPolygonShape3D.new()
	ts.points = tun
	b.shapes.append([ts, Transform3D()])
	# the chimney breast (both floors) and the stack over the deck
	var bx0: float = BREAST[0]
	var bx1: float = BREAST[1]
	var bz0: float = BREAST[2]
	var bz1: float = BREAST[3]
	b.solid(Vector3(bx0, FY, bz0), Vector3(bx1, CEIL1, bz0 + 0.4))
	b.solid(Vector3(bx0, FY, bz1 - 0.4), Vector3(bx1, CEIL1, bz1))
	b.solid(Vector3(bx0, FY + 1.05, bz0), Vector3(bx1, CEIL1, bz1))
	b.solid(Vector3(bx1 - 0.3, FY, bz0), Vector3(bx1, FY + 1.05, bz1))
	b.solid(Vector3(bx0, F2, bz0), Vector3(bx1, CEIL2, bz1))
	b.solid(Vector3(bx0, DECK, bz0), Vector3(bx1, STACK_TOP, bz1))
	b.ab(HB.PAVED, Vector3(bx0 - 0.55, FY, bz0 - 0.1), Vector3(bx0 + 0.02, FY + 0.04, bz1 + 0.1), Color("#6e6860"))
	_partitions(b)
	_stair(b, HB)
	_outside_solids(b)
	load("res://scripts/tavern_inside.gd").collide(b)


# The casks, the logs and the crate outside, where _outside() draws them. They were only drawn: a demon sank into the
# rack and the crate by the steps (Dec 24).
static func _outside_solids(b) -> void:
	for e: Array in BACK_CASKS:
		_cask_solid(b, Vector3(e[0], e[1], -HD - 0.6), 0.98, 0.53, 0.47)
	_cask_solid(b, Vector3(4.3, F2 - 0.28, HD + 0.59), 0.48, 0.18, 0.15)   # (the sign over the front)
	b.solid(LOGS + Vector3(-0.03, 0.0, -0.47), LOGS + Vector3(LOGS_RUN + 0.03, 0.75, 0.01))
	# (the crate is open: a floor and four sides, so what's in it is really in it)
	var bas := Basis(Vector3.UP, CRATE_YAW)
	var h := CRATE_SIZE * 0.5
	b.cbox(CRATE + Vector3.UP * 0.025, Vector3(CRATE_SIZE.x, 0.05, CRATE_SIZE.z), bas)
	for sg: float in [-1.0, 1.0]:
		b.cbox(CRATE + bas * Vector3(0.0, h.y, sg * (h.z - 0.025)), Vector3(CRATE_SIZE.x, CRATE_SIZE.y, 0.05), bas)
		b.cbox(CRATE + bas * Vector3(sg * (h.x - 0.025), h.y, 0.0), Vector3(0.05, CRATE_SIZE.y, CRATE_SIZE.z), bas)


# A cask lying along z.
static func _cask_solid(b, c: Vector3, length: float, belly: float, end: float) -> void:
	var pts := PackedVector3Array()
	for j in 12:
		var a := TAU * j / 12.0
		for e: Array in [[-0.5, end], [0.0, belly], [0.5, end]]:
			pts.append(c + Vector3(cos(a) * float(e[1]), sin(a) * float(e[1]), length * float(e[0])))
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	b.shapes.append([sh, Transform3D()])


# A wall's boxes between y0 and y1 round its openings ([u, w, bottom, top]).
static func _cwall(b, side: String, y0: float, y1: float, ops: Array) -> void:
	var along_x := side == "front" or side == "back"
	var sg := 1.0 if side == "front" or side == "right" else -1.0
	var c := sg * ((HD if along_x else HW) - T * 0.5)
	var a0 := -HW if along_x else -HD + T
	var a1 := HW if along_x else HD - T
	ops.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var cur := a0
	for op: Array in ops:
		var u0: float = float(op[0]) - float(op[1]) * 0.5
		var u1: float = float(op[0]) + float(op[1]) * 0.5
		_cb(b, along_x, c, cur, u0, y0, y1)
		_cb(b, along_x, c, u0, u1, y0, float(op[2]))
		_cb(b, along_x, c, u0, u1, float(op[3]), y1)
		cur = u1
	_cb(b, along_x, c, cur, a1, y0, y1)


static func _cb(b, along_x: bool, c: float, u0: float, u1: float, y0: float, y1: float, th := T) -> void:
	if u1 - u0 < 0.001 or y1 - y0 < 0.001:
		return
	if along_x:
		b.cbox(Vector3((u0 + u1) * 0.5, (y0 + y1) * 0.5, c), Vector3(u1 - u0, y1 - y0, th))
	else:
		b.cbox(Vector3(c, (y0 + y1) * 0.5, (u0 + u1) * 0.5), Vector3(th, y1 - y0, u1 - u0))


# The partitions' boxes: the kitchen's (two wide openings, a head over each), upstairs the landing's (two doors) and
# the one between the guest rooms.
static func _partitions(b) -> void:
	_cb(b, true, P0_Z, -2.0, 3.15, FY, CEIL1, 0.12)
	_cb(b, true, P0_Z, SX1, -2.0, FY + 2.45, CEIL1, 0.12)
	_cb(b, true, P0_Z, 3.15, HW - T, FY + 2.45, CEIL1, 0.12)
	var cur := -HD + T
	for z: float in [-ROOM_DOOR_Z, ROOM_DOOR_Z]:
		_cb(b, false, P1_X, cur, z - 0.5, F2, CEIL2, 0.12)
		_cb(b, false, P1_X, z - 0.5, z + 0.5, F2 + 2.3, CEIL2, 0.12)
		cur = z + 0.5
	_cb(b, false, P1_X, cur, HD - T, F2, CEIL2, 0.12)
	_cb(b, true, P2_Z, P1_X + 0.06, HW - T, F2, CEIL2, 0.12)


# The stair: treads (solid to the floor), the smooth ramp you actually walk on, a slab guard on its open side, a round
# newel on the first tread, rails round the stairwell upstairs.
static func _stair(b, HB) -> void:
	var rise := _rise()
	b.stairs(HB.PLANKS, SX0, SX1, ST_Z, -1.0, FY, rise, ST_RUN, ST_N, Color("#8a6444"), Color("#5e4330"))
	# (Ted, Dec 9, the angel school: players stuck at a stair's foot and on its first steps. A body walks up a smooth
	# ramp along the line of the nosings, 39 degrees here, under the player's 50-degree floor limit.)
	var ramp := PackedVector3Array()
	for x: float in [SX0, SX1]:
		ramp.append_array([Vector3(x, FY, ST_Z + ST_RUN), Vector3(x, F2, ST_TOP), Vector3(x, FY, ST_TOP)])
	var rs := ConvexPolygonShape3D.new()
	rs.points = ramp
	rs.set_meta("ramp", true)   # (nobody sees it: a fire lies on the steps, fire_lay.gd)
	b.shapes.append([rs, Transform3D()])
	# the guard: a slanted slab with upright ends, its foot on the nosings' line, inside the stair's open edge
	var guard := PackedVector3Array()
	for z: float in [ST_Z - 0.03, ST_TOP + 0.02]:
		var yb := minf(nose(z), F2)
		for x: float in [SX1 - 0.12, SX1 - 0.02]:
			guard.append_array([Vector3(x, yb, z), Vector3(x, yb + 0.95, z)])
	var gs := ConvexPolygonShape3D.new()
	gs.points = guard
	b.shapes.append([gs, Transform3D()])
	var nc := CylinderShape3D.new()
	nc.radius = 0.075
	nc.height = 1.1
	b.shapes.append([nc, Transform3D(Basis(), newel() + Vector3(0, 0.55, 0))])
	# upstairs: rails along the stairwell's open side and across its front end
	var dark := Color("#5e4330")
	b.rail(Vector3(SX1 + 0.06, F2, ST_TOP + 0.3), Vector3(SX1 + 0.06, F2, HOLE_Z + 0.06), 1.0, dark)
	b.rail(Vector3(SX0 + 0.06, F2, HOLE_Z + 0.06), Vector3(SX1 + 0.06, F2, HOLE_Z + 0.06), 1.0, dark, true)


# The line of the stair's nosings at z.
static func nose(z: float) -> float:
	return FY + _rise() * (1.0 + (ST_Z - z) / ST_RUN)


# The newel's foot: on the first tread, at its open edge.
static func newel() -> Vector3:
	return Vector3(SX1 - 0.075, FY + _rise(), ST_Z - ST_RUN * 0.5)


# Every window drawn open: [the middle of its clear opening on the sill, out] (building space), for the escape test.
static func open_windows(_look: int) -> Array:
	return K.open_list(W, D, WINS)


# ---------------------------------------------------------------- dress(): the look

static var _cache := {}


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	if not _cache.has(look):
		var kv := {}
		var kh := {}
		var rng := RandomNumberGenerator.new()
		rng.seed = 1012
		_walls(kv, look)
		_outside(kv, look, rng)
		_deck(kv, rng)
		for w: Array in WINS:
			if int(w[5]) != 0:
				K.window(kh, W, D, w, FRAME, Vector2i(2, 3))
		DK.draw(kh, door(look))
		for i in 2:
			DK.draw(kh, room_door(look, i))
		load("res://scripts/tavern_inside.gd").dress(kv, kh, look)
		# (Ted, Dec 19: the stair "clips badly and flashes a ton while you move". Faces of the dressing lying in one plane
		# are moved apart as the village models' are: RV.unfight; the house-kit's windows and doors go in with it.)
		var fought := RV.unfight(RV._finish(kv) + [["house_kit", K.commit(kh)]], ["water", "glow", "beer", "gold", "flame"])
		var kit: Array = fought.pop_back()
		_cache[look] = [fought, kit[1]]
	var made: Array = _cache[look]
	for e: Array in made[0]:
		var mi := MeshInstance3D.new()
		mi.name = "Tavern" + str(e[0]).capitalize()
		mi.mesh = e[1]
		mi.material_override = RV._mat(e[0])
		mi.set_meta("no_collide", true)
		if e[0] in ["glass", "glow", "gold", "beer"]:
			mi.set_meta("no_grime", true)
		if e[0] == "beer":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if e[0] == "flame":   # (the hearth's fire and the door lantern's: the shared flame, Dec 14)
			mi.material_override = FlameFX.material("fire")
			FlameFX.dress(mi)
		root.add_child(mi)
	var dm := MeshInstance3D.new()
	dm.name = "Dressing"
	dm.mesh = made[1]
	dm.set_meta("no_collide", true)
	root.add_child(dm)
	load("res://scripts/finish2_b14.gd").tavern(root, look)   # (its walls, chimney, beds and stairs at close-up finish, Dec 24)
	root.add_child(load("res://scripts/holy_houses/lantern_kit.gd").node(Vector3(DOOR[0] + 1.3, FY + 2.73, HD + 0.028), Vector3.BACK, "village"))
	K.light(root, Vector3(-0.6, 3.0, 1.2), Color(1.0, 0.84, 0.6), 0.8, 7.5)
	K.light(root, Vector3(3.6, FY + 0.5, 2.0), Color(1.0, 0.55, 0.25), 0.9, 4.0)   # (the hearth's fire)
	K.light(root, Vector3(0.2, 3.0, -2.7), Color(1.0, 0.86, 0.66), 0.55, 5.0)
	K.light(root, Vector3(-1.9, 6.1, -0.2), Color(1.0, 0.85, 0.62), 0.55, 5.5)
	K.light(root, Vector3(2.7, 6.1, 1.9), Color(1.0, 0.85, 0.62), 0.5, 4.5)
	K.light(root, Vector3(2.7, 6.1, -1.9), Color(1.0, 0.85, 0.62), 0.5, 4.5)


# A wall side's frame for the village kit: [outer side (RV._side), its length, inner origin, inner along, inner length].
static func _frame(side: String, y0: float) -> Array:
	match side:
		"front": return [RV._side(Vector3(-HW, y0, HD), Vector3.RIGHT), W, Vector3(HW - T, y0, HD - T), Vector3.LEFT, W - 2.0 * T]
		"back": return [RV._side(Vector3(HW, y0, -HD), Vector3.LEFT), W, Vector3(-HW + T, y0, -HD + T), Vector3.RIGHT, W - 2.0 * T]
		"right": return [RV._side(Vector3(HW, y0, HD), Vector3.FORWARD), D, Vector3(HW - T, y0, -HD + T), Vector3.BACK, D - 2.0 * T]
	return [RV._side(Vector3(-HW, y0, -HD), Vector3.BACK), D, Vector3(-HW + T, y0, HD - T), Vector3.FORWARD, D - 2.0 * T]


# Where a world position along a side (x for front/back, z for the sides) is on its outer face, from the left end.
static func _lx(side: String, u: float) -> float:
	match side:
		"front": return u + HW
		"back": return HW - u
		"right": return HD - u
	return u + HD


# The walls, both storeys: oak-framed lime outside (the village tavern's own `_framed`), lime-washed plaster inside,
# leaded lights in the shut windows, stone sills under every window.
static func _walls(kv: Dictionary, look: int) -> void:
	var lime: Color = LIME[look]
	var seed := 0
	for side: String in ["front", "right", "back", "left"]:
		for fl in 2:
			var y0 := FY if fl == 0 else F2
			var y1 := F2 if fl == 0 else EAVE
			var f := _frame(side, y0)
			var sd: Array = f[0]
			var holes := []
			for w: Array in WINS:
				if w[0] != side or float(w[3]) <= y0 or float(w[3]) >= y1:
					continue
				var lx := _lx(side, float(w[1]))
				var hw := float(w[2]) * 0.5
				holes.append([lx - hw, lx + hw, float(w[3]) - y0, float(w[4]) - y0, 0, "glass" if int(w[5]) == 0 else "none"])
				RV._sill(RV._s(kv, "stone"), sd[0], sd[1], sd[2], [lx - hw, lx + hw, float(w[3]) - y0, float(w[4]) - y0], Color(STONE.r, STONE.g, STONE.b, RV.DRESSED))
			if side == "front" and fl == 0:
				var lx := _lx(side, float(DOOR[0]))
				holes.append([lx - float(DOOR[1]) * 0.5, lx + float(DOOR[1]) * 0.5, 0.0, float(DOOR[2]), 0, "none"])
			RV._framed(kv, sd, f[1], y1 - y0, holes, lime, 0.28, 0.5, 300 + seed, fl == 0)
			# (their inner side: finish2_b14.gd, Dec 24)
			seed += 1


# Outside: the stone plinth, the lantern by the door, the cask sign, casks against the back, logs and a crate by the steps.
static func _outside(kv: Dictionary, look: int, rng: RandomNumberGenerator) -> void:
	var st := RV._s(kv, "stone")
	var ash := Color(STONE.r, STONE.g, STONE.b, RV.ASHLAR)
	var dr := Color(0.62, 0.6, 0.56, RV.DRESSED)
	var X := HW + 0.05
	var Z := HD + 0.05
	for r: Array in [[-X, X, HD - T, Z], [-X, X, -Z, -HD + T], [-X, -HW + T, -HD + T, HD - T], [HW - T, X, -HD + T, HD - T]]:
		RV._prism(st, [Vector2(r[0], r[2]), Vector2(r[1], r[2]), Vector2(r[1], r[3]), Vector2(r[0], r[3])], 0.0, FY - 0.08, ash, false, false)
		RV._prism(st, [Vector2(r[0], r[2]), Vector2(r[1], r[2]), Vector2(r[1], r[3]), Vector2(r[0], r[3])], FY - 0.08, FY, dr, false)
	# (the lantern beside the door: dress() hangs it, the lantern the Heavenly and Hellish buildings share)
	var ir := RV._s(kv, "iron")
	# the sign: a little cask on an iron bracket off the front wall, between the storeys
	var bp := Vector3(4.3, F2 + 0.2, HD + 0.02)
	RV._rod(ir, bp, bp + Vector3(0, 0, 0.85), 0.025, RV.IRON, 6)
	RV._rod(ir, bp - Vector3(0, 0.45, 0), bp + Vector3(0, 0, 0.5), 0.02, RV.IRON, 6)
	for dz: float in [0.42, 0.72]:
		RV._rod(ir, bp + Vector3(0, 0, dz), bp + Vector3(0, -0.3, dz), 0.008, RV.IRON, 4)
	cask(kv, bp + Vector3(0, -0.48, 0.57), Vector3.BACK, 0.48, 0.18, 0.15, 24, Color(0.55, 0.4, 0.26), 66.0, [0.15, 0.85])
	# casks stacked against the back, firewood and a crate by the steps
	for e: Array in BACK_CASKS:
		cask(kv, Vector3(e[0], e[1], -HD - 0.6), Vector3.BACK, 0.98, 0.53, 0.47, 24, Color(0.47, 0.34, 0.23), 64.0 + float(e[0]))
	RV._crate(kv, CRATE, CRATE_SIZE, CRATE_YAW, 71.0)
	RV._firewood(kv, LOGS, Vector3.RIGHT, Vector3.FORWARD, LOGS_RUN, 0.46, 4, 7)


# The deck: boards over the wall tops, a rail round its edge (open where the tun's head stands), the saddles, the tun,
# its tap and leak (RV._tun), the chimney stack and its pots.
static func _deck(kv: Dictionary, rng: RandomNumberGenerator) -> void:
	var pl := RV._s(kv, "planks")
	var X := HW + 0.15
	var Z := HD + 0.15
	RV._prism(pl, [Vector2(-X, -Z), Vector2(X, -Z), Vector2(X, Z), Vector2(-X, Z)], EAVE, DECK, Color(0.4, 0.3, 0.21, 0.8))
	# the rail: posts and a top rail, along the edge
	var post := Color(0.4, 0.3, 0.21)
	var runs := [[Vector3(-X + 0.08, 0, -Z + 0.08), Vector3(X - 0.08, 0, -Z + 0.08)], [Vector3(X - 0.08, 0, -Z + 0.08), Vector3(X - 0.08, 0, Z - 0.08)],
			[Vector3(-X + 0.08, 0, Z - 0.08), Vector3(-X + 0.08, 0, -Z + 0.08)], [Vector3(X - 0.08, 0, Z - 0.08), Vector3(2.7, 0, Z - 0.08)],
			[Vector3(-2.7, 0, Z - 0.08), Vector3(-X + 0.08, 0, Z - 0.08)]]
	var j := 0
	var posts := {}
	for r: Array in runs:
		var a: Vector3 = r[0]
		var c: Vector3 = r[1]
		var n := maxi(1, int(round(a.distance_to(c) / 1.4)))
		var side := (c - a).normalized().cross(Vector3.UP)
		for i in n + 1:
			var pk := Vector2i(roundi(a.lerp(c, float(i) / n).x * 10.0), roundi(a.lerp(c, float(i) / n).z * 10.0))
			if posts.has(pk):
				continue   # (a corner post: one run has it already)
			posts[pk] = true
			var p := a.lerp(c, float(i) / n) + Vector3.UP * DECK
			RV._beam(kv, p, p + Vector3.UP * 0.95, 0.1, 0.1, side, post, 400.0 + j * 20 + i)
		RV._beam(kv, a + Vector3.UP * (DECK + 0.97 + 0.012 * (j % 2)) - (c - a).normalized() * 0.05, c + Vector3.UP * (DECK + 0.97 + 0.012 * (j % 2)) + (c - a).normalized() * 0.05, 0.12, 0.06, Vector3.UP, RV.OAK_D, 450.0 + j)
		RV._beam(kv, a + Vector3.UP * (DECK + 0.5 + 0.012 * (j % 2)), c + Vector3.UP * (DECK + 0.5 + 0.012 * (j % 2)), 0.08, 0.05, side, RV.OAK, 460.0 + j)
		j += 1
	# the saddles: two beams across the deck, a block each side of the tun's belly on each
	var TC := TUN_C
	for z: float in [TC.z - 2.6, TC.z + 2.6]:
		RV._beam(kv, Vector3(-3.0, DECK + 0.1, z), Vector3(3.0, DECK + 0.1, z), 0.28, 0.2, Vector3.UP, RV.OAK_D, z * 3.0)
		for sx: float in [-1.0, 1.0]:
			var x := TC.x + sx * 1.75
			var tz := (z - TC.z + TUN_L * 0.5) / TUN_L
			var r := TUN_RE + (TUN_RM - TUN_RE) * (1.0 - pow(2.0 * tz - 1.0, 2.0))
			var y1 := TC.y - sqrt(maxf(r * r - 1.75 * 1.75, 0.0)) + 0.1
			RV._prism(pl, [Vector2(x - 0.3, z - 0.14), Vector2(x + 0.3, z - 0.14), Vector2(x + 0.3, z + 0.14), Vector2(x - 0.3, z + 0.14)], DECK + 0.2, y1, Color(0.33, 0.25, 0.18, 0.8))
	RV._tun(kv, TC, TUN_L, TUN_RM, TUN_RE, rng, true)
	# the stack: rubble stone up from the deck, a dressed cap, two pots
	var st := RV._s(kv, "stone")
	var bx0: float = BREAST[0]
	var bx1: float = BREAST[1]
	var bz0: float = BREAST[2]
	var bz1: float = BREAST[3]
	RV._prism(st, [Vector2(bx0, bz0), Vector2(bx1, bz0), Vector2(bx1, bz1), Vector2(bx0, bz1)], DECK, STACK_TOP - 0.12, Color(0.55, 0.53, 0.5, RV.RUBBLE), false)
	RV._prism(st, [Vector2(bx0 - 0.06, bz0 - 0.06), Vector2(bx1 + 0.06, bz0 - 0.06), Vector2(bx1 + 0.06, bz1 + 0.06), Vector2(bx0 - 0.06, bz1 + 0.06)], STACK_TOP - 0.12, STACK_TOP, Color(0.62, 0.6, 0.56, RV.DRESSED))
	for i in 2:
		var at := Vector3((bx0 + bx1) * 0.5, STACK_TOP, lerpf(bz0, bz1, 0.3 + 0.4 * i))
		P.lathe(RV._s(kv, "planks"), [[0.0, 0.0, Color(0.62, 0.36, 0.24, 0.2)], [0.12, 0.0], [0.1, 0.3 + 0.08 * i], [0.13, 0.34 + 0.08 * i], [0.11, 0.38 + 0.08 * i], [0.0, 0.37 + 0.08 * i]], at, 12)


# A cask (RV._cask, closed): the village kit's staves have gaps between them, and through them the sky showed (test_faces
# counted every gap as a hole). Closed, the staves meet and the shell welds shut: give it 24 staves (the chime's corners).
static func cask(kv: Dictionary, c: Vector3, ax: Vector3, len: float, rm: float, re: float, staves: int, col: Color, seed: float, hoops := [0.08, 0.2, 0.8, 0.92]) -> void:
	RV._cask(kv, c, ax, len, rm, re, staves, col, seed, hoops, RV.IRON, true)

