# The townhouse (hollow_buildings.gd kind "townhouse"), its detail pass (Ted, Dec 6, note 44; roof, note 25).
# The same 8 x 7 m plan, two floors, front door, windows and stairs up the left wall as before. Outside: weathered
# brick (every brick its own), a stone plinth and string course, stone lintels with keystones, a doorcase with a hood
# on brackets, a glazed transom and the double doors open, a slate hip roof with lead-rolled hips, two chimney stacks
# with pots, gutters and downpipes, window boxes. Inside: wallpaper (damask below, stripes above), panelled wainscot,
# a dado rail and cornice downstairs, a fireplace on each floor in the right-hand chimney breast and one downstairs on
# the left (Ted, Dec 13: each stack has a fire under it), coal fires with a dull glow, an alcove cupboard, a closed-
# string stair with balusters and a newel, a partition upstairs (a back bedroom), plaster ceilings with roses.
# Windows are glazed casements; some stand wide open (an angel can climb out), some ajar, the rest shut.
extends RefCounted

const K = preload("res://scripts/house_kit.gd")
const MS = preload("res://scripts/music_store.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")
const Fine = preload("res://scripts/finish2_b15.gd")

const W := 8.0
const D := 7.0
const H := 6.7
const F2 := 3.45
const T := 0.25
const FLOOR := 0.15
const WALL := ["#b4503e", "#c98a52", "#7b8aa2", "#5e9690"]
const TRIM := ["#ece6da", "#f3ead6", "#e9e4dc", "#f1e8cf"]
const DOOR_COL := ["#2f5f8e", "#6b2f26", "#b8902f", "#7a345e"]
const SLATES := ["#4a4f5a", "#55524e", "#3f4650", "#4e4a52"]
const PAPER := [["#c9b48a", "#9fb08c"], ["#b8c4cc", "#d8b8a4"], ["#d4c29a", "#a8b4c8"], ["#c4a8a0", "#b8c8a8"]]   # [downstairs, upstairs]
const DOOR := [2.0, 1.7, 2.75]
const TRANSOM := 2.3
const W1 := [["front", -0.6, 1.2, 1.0, 2.45, 0], ["front", -2.6, 1.2, 1.0, 2.45, 2], ["back", 1.5, 1.2, 1.0, 2.45, 1], ["right", 0.0, 1.2, 1.0, 2.45, 0]]
const W2 := [["front", -2.4, 1.2, 4.3, 5.8, 0], ["front", 0.0, 1.2, 4.3, 5.8, 1], ["front", 2.4, 1.2, 4.3, 5.8, 0], ["back", -1.8, 1.2, 4.3, 5.8, 0],
		["back", 1.8, 1.2, 4.3, 5.8, 2], ["left", 0.0, 1.2, 4.3, 5.8, 1], ["right", 0.0, 1.2, 4.3, 5.8, 0]]
const PITCH := 0.75
const RTH := 0.12
const ROH := 0.45
# the stair: x band, foot, steps
const SX0 := -3.75
const SX1 := -2.4
const STEPS := 14
const RUN := 0.28
const PART_Z := -1.0      # the partition upstairs
const PART_DOOR := [1.075, 0.95]
const BREAST := [3.3, 3.745, -2.85, -1.55]   # the chimney breast on the right wall: x0, x1, z0, z1
const BREAST_L := [-3.3, -3.745, -3.0, -1.85]  # the left one (downstairs only; a flue chase upstairs), room face first
const FIRE_Z := [-2.2, -2.425]                 # the middles of the right and left fire openings
const ROSES := [Vector3(0.6, F2 - 0.25, 0.4), Vector3(1.2, H - 0.25, 1.2), Vector3(1.2, H - 0.25, -2.2)]   # (where the lamps hang)


static func roof() -> Dictionary:
	var tv := RTH * sqrt(1.0 + PITCH * PITCH)
	var ridge := H + 0.03 + D * 0.5 * PITCH + tv
	var X := W * 0.5 + ROH
	var Z := D * 0.5 + ROH
	return {"tv": tv, "ridge": ridge, "eave": ridge - Z * PITCH, "x": X, "z": Z, "xr": X - Z}


static func ops(HB, wins: Array, door: bool) -> Dictionary:
	var o := {"front": [], "back": [], "left": [], "right": []}
	if door:
		o["front"].append(HB._op(DOOR[0], DOOR[1], FLOOR, DOOR[2], "door"))
	for w: Array in wins:
		o[w[0]].append(HB._op(w[1], w[2], w[3], w[4]))
	return o


static func _stair() -> Dictionary:
	var z0 := D * 0.5 - T - 1.1
	var rise := (F2 - FLOOR) / STEPS
	return {"z0": z0, "rise": rise, "ztop": z0 - RUN * STEPS}


static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var hw := W * 0.5
	var hd := D * 0.5
	var wall := Color(WALL[look])
	var trim := Color(TRIM[look])
	var stone := Color("#b3ada2")
	var o1 := ops(HB, W1, true)
	var o2 := ops(HB, W2, false)
	var dd := door(look)
	b.shell(MS.BRICKW, W, D, 0.0, F2, K.holes(o1), wall, trim, null, true, T, true, HB.TRIM)
	b.shell(MS.BRICKW, W, D, F2, H, o2, wall, trim, null, true, T, true, HB.TRIM)
	b.shell(HB.DRESSED, W + 0.1, D + 0.1, 0.0, 0.45, K.bands(o1, 0.0, [dd], 1, DK), stone, trim, null, false, 0.24, false)
	b.shell(HB.DRESSED, W + 0.16, D + 0.16, F2 - 0.3, F2, {}, stone, trim, null, false, 0.26, false)
	b.shell(HB.TRIM, W + 0.3, D + 0.3, H - 0.3, H + 0.05, {}, trim, trim, null, false, 0.3, false)
	for w: Array in W1 + W2:
		K.window_collide(b, W, D, w)
		_lintel(b, HB, w, stone)
	# the ceiling under the roof, the roof, the stacks
	b.ab(HB.PLASTER, Vector3(-hw + T, H - 0.25, -hd + T), Vector3(hw - T, H - 0.05, hd - T), Color("#f2ede2"))
	_roof(b, look, HB)
	# floors: boards on the ground; upstairs boards over a plaster ceiling, a hole for the stair
	b.ab(K.LINO, Vector3(-hw + T, 0.0, -hd + T), Vector3(hw - T, FLOOR, hd - T), Color("#b07c4c"))
	var s := _stair()
	var ztop: float = s["ztop"]
	for r: Array in [[SX1, -hd + T, hw - T, hd - T], [SX0, -hd + T, SX1, ztop]]:
		b.ab(HB.PLASTER, Vector3(r[0], F2 - 0.25, r[1]), Vector3(r[2], F2 - 0.03, r[3]), Color("#f2ede2"))
		b.ab(K.LINO, Vector3(r[0], F2 - 0.03, r[1]), Vector3(r[2], F2, r[3]), Color("#a8764a"))
	_stairs(b, look, HB)
	_inside(b, look, HB, o1)
	_upstairs(b, look, HB)
	_front(b, look, HB)
	DK.collide(b, dd)
	DK.collide(b, part_door(look))


# A stone lintel with a keystone over a window (on the outside face).
static func _lintel(b, HB, win: Array, col: Color) -> void:
	var f := K.wall_frame(win[0], W, D, win[1], 0.0)
	var o: Vector3 = f[0]
	var along: Vector3 = f[1]
	var out: Vector3 = f[2]
	var t: float = win[4]
	var hw2 := float(win[2]) * 0.5
	var a: Vector3 = o + along * (-hw2 - 0.22) + Vector3.UP * (t + 0.15) + out * (T * 0.5 - 0.05)
	var c: Vector3 = o + along * (hw2 + 0.22) + Vector3.UP * (t + 0.38) + out * (T * 0.5 + 0.03)
	b.ab(HB.DRESSED, a, c, col, false)
	a = o + along * -0.09 + Vector3.UP * (t + 0.16) + out * (T * 0.5 - 0.07)
	c = o + along * 0.09 + Vector3.UP * (t + 0.44) + out * (T * 0.5 + 0.05)
	b.ab(HB.DRESSED, a, c, col.lightened(0.06), false)


static func _roof(b, look: int, HB) -> void:
	var r := roof()
	var R: float = r["ridge"]
	var E: float = r["eave"]
	var X: float = r["x"]
	var Z: float = r["z"]
	var xr: float = r["xr"]
	var sl := Color(SLATES[look])
	for sz: float in [-1.0, 1.0]:
		K.prism(b, K.SLATE, [Vector3(-X, E, sz * Z), Vector3(X, E, sz * Z), Vector3(xr, R, 0.0), Vector3(-xr, R, 0.0)], RTH, sl)
	for sx: float in [-1.0, 1.0]:
		K.prism(b, K.SLATE, [Vector3(sx * X, E, Z), Vector3(sx * X, E, -Z), Vector3(sx * xr, R, 0.0)], RTH, sl.darkened(0.02))
	# lead rolls over the hips and the ridge
	var lead := Color("#5d6166")
	var top := RTH * 0.0 + 0.035
	_roll(b, Vector3(-xr, R + top, 0), Vector3(xr, R + top, 0), lead)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_roll(b, Vector3(sx * xr, R + top, 0), Vector3(sx * X, E + top, sz * Z), lead)
	# the two stacks, out through the hips' ends (the right one carries the breast's flues)
	var brick := Color(WALL[look]).darkened(0.08)
	# (the left one over the left breast, 22 cm further back than the right)
	for sx: float in [-1.0, 1.0]:
		var x0: float = sx * 3.2
		var x1: float = sx * 3.7
		var z0 := _stack_z(sx)
		b.ab(MS.BRICKW, Vector3(minf(x0, x1), H - 0.05, z0), Vector3(maxf(x0, x1), 8.55, z0 + 1.1), brick)
		b.ab(HB.DRESSED, Vector3(minf(x0, x1) - 0.06, 8.55, z0 - 0.06), Vector3(maxf(x0, x1) + 0.06, 8.65, z0 + 1.16), Color("#b3ada2"))
		b.ab(MS.BRICKW, Vector3(minf(x0, x1) + 0.04, 8.65, z0 + 0.04), Vector3(maxf(x0, x1) - 0.04, 8.8, z0 + 1.06), brick.darkened(0.05), false)


static func _stack_z(sx: float) -> float:
	return -2.75 if sx > 0.0 else -2.97


static func _roll(b, a: Vector3, c: Vector3, col: Color) -> void:
	var dir := (c - a).normalized()
	var x := Vector3.UP.cross(dir).normalized()
	var bas := Basis(x, dir.cross(x), dir)
	b.box(K.TIN, (a + c) * 0.5, Vector3(0.11, 0.07, a.distance_to(c) + 0.06), col, false, bas)


# The stair up the left wall: treads (Bld.stairs), a closed string on the open side, the space under it panelled,
# a sloped rail to bump into (the balusters and handrail are dress()'s).
static func _stairs(b, look: int, HB) -> void:
	var s := _stair()
	var z0: float = s["z0"]
	var rise: float = s["rise"]
	var ztop: float = s["ztop"]
	var trim := Color(TRIM[look])
	if K.shut_all:
		b.stairs(HB.PLANKS, SX0, SX1, z0, -1.0, FLOOR, rise, RUN, STEPS, Color("#9a6a40"), Color("#6b4428"))
	else:   # (drawn in finish2_b15.gd: here only what you walk on and bump into)
		for i in STEPS:
			b.solid(Vector3(SX0, FLOOR, z0 - RUN * i), Vector3(SX1, FLOOR + rise * (i + 1), z0 - RUN * (i + 1)))
	if K.shut_all:
		# the panel under the stair (its face just proud of the treads' ends)
		K.prism(b, K.BEAD, [Vector3(SX1 + 0.045, FLOOR, z0), Vector3(SX1 + 0.045, FLOOR, ztop), Vector3(SX1 + 0.045, FLOOR + rise * (STEPS - 1), ztop)], 0.02, trim.darkened(0.08), false, Vector3.RIGHT)
		# the string: a board up the open side along the treads' noses
		var a := Vector3(SX1 + 0.036, FLOOR + 0.12, z0 + 0.1)
		var c := Vector3(SX1 + 0.036, F2 + 0.12, ztop + 0.1)
		var dir := (c - a).normalized()
		var up := dir.cross(Vector3.RIGHT).normalized() * -1.0
		var bas := Basis(Vector3.RIGHT, up, -dir)
		b.box(MS.PAINT, (a + c) * 0.5, Vector3(0.045, 0.32, a.distance_to(c)), trim, false, bas)
	# the handrail to bump into, sloped with the stair
	var ra := Vector3(SX1 + 0.04, FLOOR + 0.5, z0)
	var rc := Vector3(SX1 + 0.04, F2 + 0.5, ztop)
	var rd := (rc - ra).normalized()
	var rb := Basis(Vector3.RIGHT, rd.cross(Vector3.RIGHT).normalized() * -1.0, -rd)
	b.cbox((ra + rc) * 0.5 + Vector3.UP * 0.25, Vector3(0.08, 0.9, ra.distance_to(rc)), rb)
	# the rail along the stairwell's open side upstairs (Ted, Dec 13: a second run along the front wall stood over the
	# well itself, posts ending in mid-air, guarding nothing but the wall: gone)
	var dark := Color("#5e3e24")
	var e0 := Vector3(SX1 + 0.06, F2, ztop + 0.3)
	var e1 := Vector3(SX1 + 0.06, F2, D * 0.5 - T - 0.06)
	if K.shut_all:
		b.rail(e0, e1, 1.0, dark)
	else:
		b.cbox((e0 + e1) * 0.5 + Vector3(0, 0.5, 0), (e1 - e0) + Vector3(0.12, 1.04, 0.12))   # (what Bld.rail is to bump into)


static func _inside(b, look: int, HB, o1: Dictionary) -> void:
	var hw := W * 0.5
	var trim := Color(TRIM[look])
	var paper: Color = Color(PAPER[look][0])
	paper.a = 1.0
	var y1 := F2 - 0.25
	var dk := [door(look)]   # (every band runs 2 mm into the door's casing or plinth block: Ted, Dec 7, note 5A)
	b.shell(K.PAPER, W - T * 2.0 + 0.012, D - T * 2.0 + 0.012, FLOOR + 0.01, y1 - 0.01, K.bands(o1, 0.06, dk, -1, DK, 1), paper, trim, null, false, 0.012, false)
	b.shell(K.BEAD, W - T * 2.0 + 0.03, D - T * 2.0 + 0.03, FLOOR - 0.02, 0.95, K.bands(o1, 0.1, dk, -1, DK, 2), trim.darkened(0.06), trim, null, false, 0.036, false)
	b.shell(MS.PAINT, W - T * 2.0, D - T * 2.0, 0.95, 1.006, K.bands(o1, 0.12, dk, -1, DK, 3, 0.14, 0.95), trim, trim, null, false, 0.04, false)   # (its top clear of the window stools', 1.016)
	b.shell(MS.PAINT, W - T * 2.0 + 0.05, D - T * 2.0 + 0.05, FLOOR - 0.01, FLOOR + 0.18, K.bands(o1, 0.14, dk, -1, DK, 4), Color("#4a3426"), trim, null, false, 0.065, false)
	b.shell(MS.PAINT, W - T * 2.0 + 0.04, D - T * 2.0 + 0.04, y1 - 0.16, y1 - 0.004, {}, trim, trim, null, false, 0.07, false)
	_breast(b, HB, FLOOR, y1, Color("#d8d0c0"))
	_breast(b, HB, FLOOR, y1, Color("#d8d0c0"), BREAST_L, FIRE_Z[1])
	# an alcove cupboard beside the breast: doors below, open shelves above (empty: maps stock them)
	var ax0 := hw - T - 0.43
	var ax1 := hw - T - 0.045
	var az0: float = BREAST[3] + 0.04
	var az1 := -0.82
	b.ab(K.BEAD, Vector3(ax0, FLOOR, az0), Vector3(ax1, 0.9, az1), trim.darkened(0.04))
	HB._timber(b, Vector3(ax0 - 0.03, 0.9, az0 - 0.01), Vector3(ax1 - 0.012, 0.96, az1 + 0.03), Color("#8a5e3a"), true)
	for z: Array in [[az0, az0 + 0.03], [az1 - 0.03, az1]]:
		b.ab_solid(MS.PAINT, Vector3(ax0 + 0.03, 0.96, z[0]), Vector3(ax1 - 0.02, 2.45, z[1]), trim.darkened(0.05))
	for y: float in [1.35, 1.75, 2.15]:
		b.ab(MS.PAINT, Vector3(ax0 + 0.05, y - 0.03, az0 + 0.034), Vector3(ax1 - 0.014, y, az1 - 0.034), trim, false)
		b.solid(Vector3(ax0 + 0.05, y - 0.03, az0 + 0.03), Vector3(ax1 - 0.01, y, az1 - 0.03))
	b.ab(MS.PAINT, Vector3(ax0, 2.45, az0 - 0.02), Vector3(ax1 - 0.006, 2.53, az1 + 0.02), trim.darkened(0.08), false)


static func _upstairs(b, look: int, HB) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var trim := Color(TRIM[look])
	var paper: Color = Color(PAPER[look][1])
	paper.a = 0.3
	var o2 := ops(HB, W2, false)
	var y0 := F2 - 0.26
	var y1 := H - 0.25
	b.shell(K.PAPER, W - T * 2.0 + 0.024, D - T * 2.0 + 0.024, y0, y1 - 0.01, MS._wider(o2, 0.06), paper, trim, null, false, 0.03, false)
	b.shell(MS.PAINT, W - T * 2.0 + 0.04, D - T * 2.0 + 0.04, y1 - 0.14, y1 - 0.004, {}, trim, trim, null, false, 0.07, false)
	# skirtings, round the floor (not over the stairwell)
	var s := _stair()
	var ztop: float = s["ztop"]
	var sk := Color("#4a3426")
	var e := hw - T - 0.07
	var f := hd - T - 0.07
	# (each a touch higher or lower than the next, and set in or out a little: the ends overlap at the corners)
	for seg: Array in [[Vector3(SX1 + 0.03, F2 - 0.01, f), Vector3(hw - T - 0.012, F2 + 0.16, hd - T)],
			[Vector3(e, F2 - 0.016, -hd + T), Vector3(hw - T, F2 + 0.166, hd - T - 0.07)],
			[Vector3(-hw + T, F2 - 0.01, -hd + T - 0.006), Vector3(hw - T - 0.07, F2 + 0.16, -f)],
			[Vector3(-hw + T - 0.006, F2 - 0.016, -hd + T + 0.07), Vector3(-e, F2 + 0.166, ztop)]]:
		b.ab(MS.PAINT, seg[0], seg[1], sk, false)
	_breast(b, HB, F2, y1, Color("#d8d0c0"))
	# the left stack's flue on its way up from the parlour fire: a plain plastered chase, shallow (the stair comes up
	# beside it)
	b.ab(HB.PLASTER, Vector3(-hw + T + 0.005, F2, float(BREAST_L[2])), Vector3(-hw + T + 0.3, y1 + 0.03, float(BREAST_L[3])), Color("#d8d0c0"))
	# the partition: a stud wall with a doorway, papered both sides, a door frame
	var pz0 := PART_Z - 0.06
	var pz1 := PART_Z + 0.06
	var px0 := SX1 + 0.15
	var px1 := hw - T - 0.028
	var dx0: float = PART_DOOR[0] - PART_DOOR[1] * 0.5
	var dx1: float = PART_DOOR[0] + PART_DOOR[1] * 0.5
	var pc := paper.darkened(0.04)
	pc.a = 0.3
	b.ab(K.PAPER, Vector3(px0, F2, pz0), Vector3(dx0, y1 + 0.02, pz1), pc)
	b.ab(K.PAPER, Vector3(dx1, F2, pz0), Vector3(px1, y1 + 0.02, pz1), pc)
	b.ab(K.PAPER, Vector3(dx0, F2 + 2.1, pz0 + 0.005), Vector3(dx1, y1 + 0.02, pz1 - 0.005), pc)
	# its door is DoorKit's (part_door()); the skirtings run 2 mm into the door's casings (Ted, Dec 7, note 5A)
	var ch: float = DK.cut(part_door(look), -1)[0]
	b.ab(MS.PAINT, Vector3(px0 - 0.03, F2 - 0.01, pz0 - 0.03), Vector3(float(PART_DOOR[0]) - ch, F2 + 0.15, pz1 + 0.03), sk, false)
	b.ab(MS.PAINT, Vector3(float(PART_DOOR[0]) + ch, F2 - 0.01, pz0 - 0.03), Vector3(px1, F2 + 0.15, pz1 + 0.03), sk, false)


# A chimney breast for one floor (y0 to y1), the right wall's unless `br` says (BREAST_L): a fire opening facing the
# room at zc, a stone surround and mantel shelf, a hearth.
static func _breast(b, HB, y0: float, y1: float, col: Color, br: Array = BREAST, zc := -2.2) -> void:
	var x0: float = br[0]   # its face to the room
	var x1: float = br[1]   # the wall behind it
	var z0: float = br[2]
	var z1: float = br[3]
	var s := signf(x1 - x0)   # (from the room into the breast)
	var zo0 := zc - 0.28
	var zo1 := zc + 0.28
	var top := y0 + 0.9
	if not K.shut_all:
		# (the brick, the marble and the hearth are finish2_b15.gd's: the plaster is drawn up to behind them, and is as solid as it was)
		b.ab(HB.PLASTER, Vector3(x0, y0, z0), Vector3(x1, top, zo0 - 0.02), col, false, Vector3.ZERO)
		b.ab(HB.PLASTER, Vector3(x0, y0, zo1 + 0.02), Vector3(x1, top, z1), col, false, Vector3.ZERO)
		b.ab(HB.PLASTER, Vector3(x0, top, z0), Vector3(x1, y1 + 0.03, z1), col, false, Vector3.ZERO)
		b.solid(Vector3(x0, y0, z0), Vector3(x1, top, zo0))
		b.solid(Vector3(x0, y0, zo1), Vector3(x1, top, z1))
		b.solid(Vector3(x0, top, z0), Vector3(x1, y1 + 0.03, z1))
		b.solid(Vector3(x0 + s * 0.28, y0, zo0), Vector3(x1, top, zo1))
		b.solid(Vector3(minf(x0 - s * 0.16, x0 + s * 0.022), top + 0.26, zo0 - 0.3), Vector3(maxf(x0 - s * 0.16, x0 + s * 0.022), top + 0.32, zo1 + 0.3))
		b.solid(Vector3(x0 - s * 0.45, y0, zo0 - 0.3), Vector3(x0, y0 + 0.03, zo1 + 0.3))
		return
	b.ab(HB.PLASTER, Vector3(x0, y0, z0), Vector3(x1, top, zo0), col)
	b.ab(HB.PLASTER, Vector3(x0, y0, zo1), Vector3(x1, top, z1), col)
	b.ab(HB.PLASTER, Vector3(x0, top, z0), Vector3(x1, y1 + 0.03, z1), col)
	b.ab(HB.STONE, Vector3(x0 + s * 0.28, y0, zo0), Vector3(x1, top, zo1), Color("#2a2420"))
	# the surround: two jambs, a frieze and a shelf (marble), a hearth stone
	var mc := Color("#e8e2d8")
	b.ab(HB.MARBLE, Vector3(x0 - s * 0.05, y0, zo0 - 0.2), Vector3(x0 + s * 0.002, top + 0.04, zo0 + 0.012), mc, false)
	b.ab(HB.MARBLE, Vector3(x0 - s * 0.05, y0, zo1 - 0.012), Vector3(x0 + s * 0.002, top + 0.04, zo1 + 0.2), mc, false)
	b.ab(HB.MARBLE, Vector3(x0 - s * 0.056, top - 0.012, zo0 - 0.212), Vector3(x0 + s * 0.012, top + 0.26, zo1 + 0.212), mc.darkened(0.03), false)
	var ta := Vector3(x0 - s * 0.16, top + 0.26, zo0 - 0.3)
	var tb := Vector3(x0 + s * 0.022, top + 0.32, zo1 + 0.3)
	HB._timber(b, ta.min(tb), ta.max(tb), mc.darkened(0.06), true)
	b.ab(HB.MARBLE, Vector3(x0 - s * 0.45, y0, zo0 - 0.3), Vector3(x0, y0 + 0.03, zo1 + 0.3), Color("#5a5450"))


# The street front: the doorcase (pilasters, a hood on two brackets), the transom, the double doors' bump boxes, steps,
# window boxes upstairs.
static func _front(b, look: int, HB) -> void:
	var hd := D * 0.5
	var trim := Color(TRIM[look])
	var dc := Color(DOOR_COL[look])
	var x0: float = DOOR[0] - DOOR[1] * 0.5
	var x1: float = DOOR[0] + DOOR[1] * 0.5
	for x: Array in [[x0 - 0.38, x0 - 0.18], [x1 + 0.18, x1 + 0.38]]:
		b.ab(HB.TRIM, Vector3(x[0], 0.12, hd - 0.02), Vector3(x[1], 2.95, hd + 0.1), trim, false)
		b.ab(HB.TRIM, Vector3(float(x[0]) - 0.03, 0.1, hd - 0.03), Vector3(float(x[1]) + 0.03, 0.4, hd + 0.13), trim.darkened(0.05), false)
	b.ab(HB.TRIM, Vector3(x0 - 0.5, 2.95, hd - 0.02), Vector3(x1 + 0.5, 3.16, hd + 0.5), trim)
	b.ab(HB.TRIM, Vector3(x0 - 0.56, 3.16, hd - 0.02), Vector3(x1 + 0.56, 3.24, hd + 0.56), trim.darkened(0.04), false)
	b.solid(Vector3(x0 - 0.56, 3.16, hd), Vector3(x1 + 0.56, 3.24, hd + 0.56))
	# (the doors, their frame, transom and casings are DoorKit's: door(), collided in build(), drawn in dress())
	# two steps up to the door
	b.ab(HB.PAVED, Vector3(x0 - 0.45, 0.0, hd), Vector3(x1 + 0.45, 0.1, hd + 0.75), Color("#a7a49e"))
	b.ab(HB.PAVED, Vector3(x0 - 0.3, 0.1, hd), Vector3(x1 + 0.3, 0.15, hd + 0.4), Color("#b0ada6"))
	# window boxes upstairs, on the stone sills' brackets
	for u: float in [-2.4, 2.4]:
		b.ab(HB.BOARDS, Vector3(u - 0.7, F2 + 0.55, hd + 0.1), Vector3(u + 0.7, F2 + 0.71, hd + 0.34), dc, false)


# ---------------------------------------------------------------- the fine work

static var _cache := {}
static var _fires_mesh: ArrayMesh = null
static var _fires_mat: ShaderMaterial = null


# The three fires' coals and logs (the same for every look; their grates are in the dressing).
static func _fire_mesh() -> ArrayMesh:
	if _fires_mesh == null:
		var st := P.begin()
		_grate({}, st, FLOOR, 1.0, FIRE_Z[0])
		_grate({}, st, F2, 1.0, FIRE_Z[0])
		_grate({}, st, FLOOR, -1.0, FIRE_Z[1])
		_fires_mesh = CP._end(st, true)
	return _fires_mesh


static func _fire_mat() -> ShaderMaterial:
	if _fires_mat == null:
		var sh := Shader.new()
		sh.code = FIRE_SHADER
		_fires_mat = ShaderMaterial.new()
		_fires_mat.shader = sh
	return _fires_mat


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	var ck := look + (10 if K.shut_all else 0)   # (a solid house's windows are shut)
	if not _cache.has(ck):
		var k := {}
		var trim := Color(TRIM[look])
		for w: Array in W1 + W2:
			K.window(k, W, D, w, trim, Vector2i(2, 3))
		_doors(k, look)
		DK.draw(k, door(look))
		DK.draw(k, part_door(look))
		_outside(k, look)
		if K.shut_all:   # (else finish2_b15.gd's)
			_balusters(k, look)
			_grate(k, null, FLOOR, 1.0, FIRE_Z[0])
			_grate(k, null, F2, 1.0, FIRE_Z[0])
			_grate(k, null, FLOOR, -1.0, FIRE_Z[1])
		var hw := W * 0.5
		var hd := D * 0.5
		# ceiling roses and pendants, pictures
		var gloss := K.s(k, "gloss")
		for at: Vector3 in ROSES:
			if K.shut_all:
				P.lathe(K.s(k, "paint"), [[0.0, -0.03, trim], [0.2, -0.012], [0.26, 0.0], [0.0, 0.0]], at, 18)
			DK.tube(K.s(k, "iron"), [at, at + Vector3(0, -0.55, 0)], 0.006, Color(0.1, 0.1, 0.1), 4)
			K.shade(gloss, at + Vector3(0, -0.55, 0), 0.03, 0.17, 0.2, Color("#e8dcc0"), Color(0.97, 0.95, 0.9))
			P.blob(K.s(k, "bulb"), at + Vector3(0, -0.74, 0), Vector3(0.04, 0.05, 0.04), Color(1, 0.9, 0.7))
		# (the townhouse's own designs and frames, dealt by look: HouseKit.ART_POOLS)
		K.hang(k, "townhouse", look, 0, Vector3(-1.4, 1.75, -hd + T + 0.05), Vector3.BACK, 0.7, 0.5)
		K.hang(k, "townhouse", look, 1, Vector3(-1.6, 1.75, hd - T - 0.05), Vector3.FORWARD, 0.5, 0.6)
		K.hang(k, "townhouse", look, 2, Vector3(BREAST[0] - 0.05, 1.95, -2.2), Vector3.LEFT, 0.55, 0.45)
		K.hang(k, "townhouse", look, 3, Vector3(BREAST[0] - 0.05, F2 + 1.95, -2.2), Vector3.LEFT, 0.5, 0.4)
		K.hang(k, "townhouse", look, 4, Vector3(-0.8, F2 + 1.7, PART_Z + 0.08), Vector3.BACK, 0.6, 0.45)
		K.hang(k, "townhouse", look, 5, Vector3(-1.2, F2 + 1.8, hd - T - 0.06), Vector3.FORWARD, 0.45, 0.55)
		_cache[ck] = K.commit(k)
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[ck]
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	if not K.shut_all:
		var s := _stair()
		Fine.townhouse(root, look, {"paint": Color(TRIM[look]), "face": BREAST[0], "roses": ROSES,
			"fires": [[1.0, FLOOR, FIRE_Z[0]], [1.0, F2, FIRE_Z[0]], [-1.0, FLOOR, FIRE_Z[1]]],
			"stair": {"x0": SX0, "x1": SX1, "z0": s["z0"], "rise": s["rise"], "run": RUN, "n": STEPS, "floor": FLOOR, "up": F2, "under": F2 - 0.25, "rail_end": D * 0.5 - T - 0.06}})
	K.light(root, Vector3(0.6, F2 - 0.6, 0.4), Color(1.0, 0.86, 0.66), 0.75, 7.0)
	K.light(root, Vector3(1.2, H - 0.6, 0.6), Color(1.0, 0.86, 0.66), 0.7, 7.0)
	# the three fires: their coals and logs in their own glowing material, a small warm light in each opening (steady)
	var fires := MeshInstance3D.new()
	fires.name = "Fires"
	fires.mesh = _fire_mesh()
	fires.material_override = _fire_mat()
	fires.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fires.set_meta("no_collide", true)
	root.add_child(fires)
	for e: Array in [[1.0, FLOOR, FIRE_Z[0]], [1.0, F2, FIRE_Z[0]], [-1.0, FLOOR, FIRE_Z[1]]]:
		var sx: float = e[0]
		K.light(root, Vector3(sx * (BREAST[0] + 0.18), float(e[1]) + 0.3, float(e[2])), Color(1.0, 0.55, 0.25), 0.24, 2.4)


# The front doors' extras (the doors, frame and transom light are DoorKit's): the transom's sunburst bars in front of
# the glass, the knocker and the number plate on the doorcase.
static func _doors(k: Dictionary, look: int) -> void:
	var hd := D * 0.5
	var brass := K.s(k, "brass")
	var bc := Color(0.82, 0.64, 0.3)
	var tc := Color(TRIM[look])
	var zb := hd - T * 0.5 + 0.03
	var y0 := TRANSOM + 0.07
	var hub := Vector3(DOOR[0], y0, zb)
	var arc := []
	for i in 9:
		var ang := PI * i / 8.0
		arc.append(hub + Vector3(cos(ang) * 0.13, sin(ang) * 0.1, 0))
	DK.tube(K.s(k, "paint"), arc, 0.01, tc, 5)
	for i in 7:
		var ang := PI * (i + 1) / 8.0
		DK.tube(K.s(k, "paint"), [hub + Vector3(cos(ang) * 0.13, sin(ang) * 0.1, 0), hub + Vector3(cos(ang) * 0.76, sin(ang) * 0.3, 0)], 0.008, tc, 4)
	var px: float = DOOR[0] + DOOR[1] * 0.5 + 0.26
	P.hbox(brass, Vector3(px, 1.6, hd + 0.11), Vector3(0.12, 0.16, 0.012), bc)
	P.hbox(K.s(k, "gloss"), Vector3(px, 1.6, hd + 0.118), Vector3(0.07, 0.1, 0.006), Color(0.1, 0.1, 0.12))


# The front door: a pair of six-panel leaves under a transom light, knobs, three butts a leaf, folded right back
# into the hall; a wide flat architrave outside between the doorcase's pilasters, plinth blocks inside.
static func door(look: int) -> Dictionary:
	var sp := DK.on_wall("front", W, D, DOOR[0], FLOOR, T)
	sp.merge({"side": "front", "u": DOOR[0], "w": DOOR[1], "h": float(DOOR[2]) - FLOOR, "z_in": -T * 0.5 - 0.026,
		"style": "panel", "panels": 6, "leaves": 2, "transom": TRANSOM - FLOOR, "open": 0.0 if K.shut_all else -1.0, "exterior": true,
		"hardware": "knob", "col": Color(DOOR_COL[look]), "frame_col": Color(TRIM[look]), "casing_in": [0.085, 0.045],
		"plinth_in": [0.2, 0.05], "casing_out": [0.22, 0.03], "plinth_out": [0.32, 0.06], "clear": [0.05, 0.05],
		"mats": {"leaf": "gloss"}}, true)
	return DK.make(sp)


# The door in the partition upstairs: a four-panel door with a lever, opening into the back room and folded back.
static func part_door(look: int) -> Dictionary:
	var trim := Color(TRIM[look])
	return DK.make({"at": Vector3(PART_DOOR[0], F2, PART_Z), "along": Vector3.RIGHT, "out": Vector3.BACK,
		"w": PART_DOOR[1], "h": 2.1, "wall": 0.124, "z_in": -0.063, "z_out": 0.063, "style": "panel", "hinge": -1.0,
		"swing": -1.0, "open": -1.0, "hardware": "lever", "col": trim.darkened(0.06), "frame_col": trim,
		"casing_in": [0.085, 0.04], "casing_out": [0.085, 0.04], "clear": [0.035, 0.035]})

# Balusters on the stair's string, a handrail on them, a turned newel at the foot.
static func _balusters(k: Dictionary, look: int) -> void:
	var s := _stair()
	var z0: float = s["z0"]
	var rise: float = s["rise"]
	var paint := K.s(k, "paint")
	var wood := Color("#6b4428")
	var tc := Color(TRIM[look])
	var x := SX1 + 0.036
	for i in STEPS:
		for j in 2:
			var z := z0 - RUN * i - RUN * (0.25 + 0.5 * j)
			var y0 := FLOOR + rise * (i + 1)
			var yt := lerpf(FLOOR + 0.9 + rise * 0.5, F2 + 0.9, (z0 - z) / (RUN * STEPS))
			P.hbox(paint, Vector3(x, (y0 + yt) * 0.5, z), Vector3(0.03, yt - y0, 0.03), tc)
	var a := Vector3(x, FLOOR + 0.9 + rise * 0.5, z0)
	var c := Vector3(x, F2 + 0.9, z0 - RUN * STEPS)
	DK.tube(paint, [a + Vector3(0, 0.03, 0.15), c + Vector3(0, 0.03, 0)], 0.035, wood, 8)
	# the newel
	var nz := z0 + 0.12
	P.hbox(paint, Vector3(x, FLOOR + 0.55, nz), Vector3(0.12, 0.9, 0.12), wood)
	P.lathe(paint, [[0.0, 0.0, wood], [0.08, 0.0], [0.09, 0.05], [0.05, 0.12], [0.075, 0.18], [0.0, 0.22]], Vector3(x, FLOOR + 1.0, nz), 12)


# A coal fire in a cast-iron basket grate, in the fire opening of one floor (side +1: the right wall's breast, facing
# -x; -1 the left one, facing +x; zc its middle). Ted, Dec 13: the glow was one flat blob. Now: the basket's bars and
# fret, a bed of coals heaped in it, two short split logs laid across it, charred; the glow is in the coals and the
# logs' undersides only (FIRE_SHADER: vertex alpha = how hot), dim and warm, breathing slowly (no flicker faster
# than ~0.3 Hz, never near the glow threshold). The brass fender on the hearth.
static func _grate(k: Dictionary, fire: SurfaceTool, y0: float, side: float, zc: float) -> void:   # (fire null: the iron only)
	var iron := K.s(k, "iron")
	var ic := Color(0.08, 0.08, 0.09)
	var xf: float = BREAST[0] if side > 0.0 else -BREAST[0]   # the breast's face to the room
	var sx := side
	# the fireback (a cast plate at the back of the opening) and the basket: a front of bars, sides, a bottom grid
	P.hbox(iron, Vector3(xf + sx * 0.27, y0 + 0.4, zc), Vector3(0.02, 0.8, 0.54), ic)
	var bx := xf + sx * 0.15   # the basket's middle (in x)
	P.hbox(iron, Vector3(bx, y0 + 0.13, zc), Vector3(0.2, 0.025, 0.42), ic.lightened(0.04))   # its bottom
	for e: float in [-1.0, 1.0]:
		P.hbox(iron, Vector3(bx, y0 + 0.21, zc + e * 0.2), Vector3(0.2, 0.18, 0.02), ic)   # its cheeks
		P.hbox(iron, Vector3(xf + sx * 0.06, y0 + 0.065, zc + e * 0.18), Vector3(0.03, 0.13, 0.03), ic)   # front feet
	for i in 6:
		P.hbox(iron, Vector3(xf + sx * 0.055, y0 + 0.22, zc - 0.175 + i * 0.07), Vector3(0.016, 0.2, 0.016), ic)
	P.hbox(iron, Vector3(xf + sx * 0.055, y0 + 0.315, zc), Vector3(0.022, 0.022, 0.4), ic)
	P.hbox(iron, Vector3(xf + sx * 0.055, y0 + 0.135, zc), Vector3(0.022, 0.022, 0.4), ic)
	P.hbox(K.s(k, "brass"), Vector3(xf - sx * 0.35, y0 + 0.09, zc), Vector3(0.025, 0.08, 1.0), Color(0.78, 0.6, 0.3))
	if fire == null:
		return
	# the coals: a heap in the basket, lumps rough and black with a dull red heat in the lower ones
	var rng := RandomNumberGenerator.new()
	rng.seed = 4471 + int(y0 * 10.0) + int(side * 3.0)
	for i in 34:
		var u := rng.randf_range(-0.07, 0.07)
		var w := rng.randf_range(-0.17, 0.17)
		var heap := 1.0 - pow(absf(w) / 0.19, 2.0) * 0.6
		var y := y0 + 0.155 + rng.randf() * 0.1 * heap
		var r := rng.randf_range(0.022, 0.04)
		var hot := clampf(1.0 - (y - y0 - 0.15) / 0.1, 0.0, 1.0) * rng.randf_range(0.35, 1.0)
		if rng.randf() < 0.3:
			hot *= 0.15   # (some gone black)
		_lump(fire, Vector3(bx + u, y, zc + w), r, hot, rng)
	# two split logs laid across on the coals, a third against the back
	var logs := [[Vector3(bx - sx * 0.02, y0 + 0.27, zc - 0.13), Vector3(bx + sx * 0.03, y0 + 0.25, zc + 0.15), 0.042],
		[Vector3(bx + sx * 0.05, y0 + 0.26, zc + 0.12), Vector3(bx - sx * 0.04, y0 + 0.3, zc - 0.1), 0.036],
		[Vector3(bx + sx * 0.09, y0 + 0.2, zc - 0.17), Vector3(bx + sx * 0.1, y0 + 0.36, zc + 0.05), 0.032]]
	for lg: Array in logs:
		_log(fire, lg[0], lg[1], lg[2], rng)


# A coal: an irregular octahedron, black, its heat in the vertex alpha (its underside hotter).
static func _lump(st: SurfaceTool, c: Vector3, r: float, hot: float, rng: RandomNumberGenerator) -> void:
	# a rounded lump: a ring of six round its middle, a crown and a foot, shaded smooth; the heat (vertex alpha) is
	# greatest underneath and fades up its sides, so the glow shows in the cracks between lumps, not on their tops
	var base := Color(0.07, 0.065, 0.06)
	var a0 := rng.randf() * TAU
	var ring := []
	for i in 6:
		var a := a0 + TAU * i / 6.0
		var rr := r * rng.randf_range(0.8, 1.1)
		ring.append(c + Vector3(cos(a) * rr, rng.randf_range(-0.12, 0.12) * r, sin(a) * rr))
	var top := c + Vector3(rng.randf_range(-0.2, 0.2) * r, r * rng.randf_range(0.45, 0.65), rng.randf_range(-0.2, 0.2) * r)
	var foot := c + Vector3(0, -r * 0.45, 0)
	var ct := Color(base.r, base.g, base.b, clampf(hot * 0.35, 0.0, 1.0))
	var cm := Color(base.r, base.g, base.b, clampf(hot * 0.75, 0.0, 1.0))
	var cb := Color(base.r, base.g, base.b, clampf(hot, 0.0, 1.0))
	P.grp(st)
	for i in 6:
		var p: Vector3 = ring[i]
		var q: Vector3 = ring[(i + 1) % 6]
		for tri: Array in [[top, p, q, ct], [foot, q, p, cb]]:
			var v0: Vector3 = tri[0]
			var v1: Vector3 = tri[1]
			var v2: Vector3 = tri[2]
			if (v1 - v0).cross(v2 - v0).dot((v0 + v1 + v2) / 3.0 - c) > 0.0:   # (clockwise from outside is the front)
				var t := v1
				v1 = v2
				v2 = t
			for v: Vector3 in [v0, v1, v2]:
				st.set_color(tri[3] if v == v0 else cm)
				st.add_vertex(v)
	P.grp0(st)


# A short split log: an eight-sided billet, charred black, glowing along its underside where it lies on the coals.
static func _log(st: SurfaceTool, a: Vector3, b: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	var ax := (b - a).normalized()
	var s := ax.cross(Vector3.UP).normalized()
	var u := s.cross(ax).normalized()
	var n := 8
	var ring := func(o: Vector3, j: int, k: float) -> Vector3:
		var t := TAU * j / n
		return o + (s * cos(t) + u * sin(t)) * r * k
	var ks := []
	for j in n:
		ks.append(rng.randf_range(0.85, 1.1))
	P.grp0(st)
	for j in n:
		var t := TAU * (j + 0.5) / n
		var down := -sin(t)   # 1 underneath
		var a0: Vector3 = ring.call(a, j, ks[j])
		var a1: Vector3 = ring.call(a, (j + 1) % n, ks[(j + 1) % n])
		var b0: Vector3 = ring.call(b, j, ks[j])
		var b1: Vector3 = ring.call(b, (j + 1) % n, ks[(j + 1) % n])
		var heat := clampf(down * 0.9 - 0.1, 0.0, 0.8) * rng.randf_range(0.6, 1.0)
		var col := Color(0.09, 0.075, 0.06, heat)
		CP._quad(st, a0, a1, b1, b0, col, s * cos(t) + u * sin(t))
	# the ends: split, the inside of the wood showing a little, the rim hot
	for e: Array in [[a, -ax], [b, ax]]:
		var o: Vector3 = e[0]
		var out: Vector3 = e[1]
		P.grp(st)
		for j in n:
			CP._tri(st, o, ring.call(o, j, ks[j]), ring.call(o, (j + 1) % n, ks[(j + 1) % n]), Color(0.2, 0.15, 0.1, 0.25), out)
	P.grp0(st)


# The fire's surface: vertex colour = its colour cold (as seen), vertex alpha = how hot. Heat glows a dull orange-red
# from inside, breathing slowly and unevenly across the bed (one slow wave, ~0.25 Hz, and a slower drift); at its
# brightest well under the glow threshold. Opaque, so fog is fine.
const FIRE_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 wp;
float h31(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
void vertex() {
	wp = VERTEX;
}
void fragment() {
	vec3 col = pow(COLOR.rgb, vec3(2.2));
	float hot = COLOR.a;
	float cell = h31(floor(wp * 18.0));
	float breathe = 0.82 + 0.1 * sin(TIME * 1.6 + cell * 6.283) + 0.08 * sin(TIME * 0.55 + wp.z * 9.0);
	float g = hot * mix(0.65, 1.0, cell) * breathe;
	vec3 ember = mix(vec3(0.55, 0.06, 0.01), vec3(0.95, 0.32, 0.05), smoothstep(0.35, 0.95, g));
	ALBEDO = col * (1.0 - 0.6 * hot);
	EMISSION = ember * g * 0.9;   // (at most ~0.86: under the glow threshold)
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
"""


# Gutters on all four eaves, downpipes at the front corners, chimney pots, window-box brackets, a boot scraper.
static func _outside(k: Dictionary, look: int) -> void:
	var r := roof()
	var steel := K.s(k, "steel")
	var gc := Color(0.2, 0.21, 0.22)
	var X: float = r["x"]
	var Z: float = r["z"]
	var ey: float = r["eave"] - 0.06
	for sz: float in [-1.0, 1.0]:
		DK.tube(steel, [Vector3(-X - 0.05, ey, sz * (Z + 0.07)), Vector3(X + 0.05, ey, sz * (Z + 0.07))], 0.07, gc, 8)
	for sx: float in [-1.0, 1.0]:
		DK.tube(steel, [Vector3(sx * (X + 0.07), ey, -Z - 0.05), Vector3(sx * (X + 0.07), ey, Z + 0.05)], 0.07, gc, 8)
		var px: float = sx * (W * 0.5 - 0.35)
		DK.tube(steel, [Vector3(sx * (X + 0.02), ey - 0.05, Z + 0.07), Vector3(px, ey - 0.4, D * 0.5 + 0.1), Vector3(px, 0.1, D * 0.5 + 0.1), Vector3(px, 0.03, D * 0.5 + 0.3)], 0.045, gc, 8)
		for y: float in [1.2, 2.8, 4.4, 5.8]:
			P.hbox(steel, Vector3(px, y, D * 0.5 + 0.05), Vector3(0.1, 0.04, 0.1), gc)
	# chimney pots: unglazed terracotta, a foot, a flared rim and an open sooty mouth (as Home A and B's)
	var pots := K.s(k, "paint")
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			var h := 0.46 + 0.06 * (i % 2)
			var clay := Color(0.5, 0.37, 0.3).darkened(0.04 * i)
			var soot := Color(0.12, 0.1, 0.09)
			P.lathe(pots, [[0.13, 0.0, clay.darkened(0.12)], [0.12, 0.05, clay], [0.1, h - 0.08], [0.12, h - 0.04], [0.12, h, clay.darkened(0.3)],
					[0.08, h, soot], [0.07, h - 0.2], [0.0, h - 0.2]], Vector3(sx * 3.45, 8.8, _stack_z(sx) + 0.2 + i * 0.35), 12)
	var iron := K.s(k, "iron")
	var ic := Color(0.1, 0.1, 0.1)
	for u: float in [-2.4, 2.4]:
		for dx: float in [-0.5, 0.5]:
			DK.tube(iron, [Vector3(u + dx, F2 + 0.35, D * 0.5 + 0.01), Vector3(u + dx, F2 + 0.54, D * 0.5 + 0.01), Vector3(u + dx, F2 + 0.54, D * 0.5 + 0.3)], 0.012, ic, 5)
	# the hood's two brackets (scrolled consoles)
	for x: float in [DOOR[0] - DOOR[1] * 0.5 - 0.26, DOOR[0] + DOOR[1] * 0.5 + 0.26]:
		var tc := Color(TRIM[look]).darkened(0.05)
		P.hbox(K.s(k, "paint"), Vector3(x, 2.78, D * 0.5 + 0.2), Vector3(0.12, 0.34, 0.2), tc)
		P.hbox(K.s(k, "paint"), Vector3(x, 2.9, D * 0.5 + 0.38), Vector3(0.12, 0.1, 0.16), tc)
	# a boot scraper by the steps
	var sx := DOOR[0] - DOOR[1] * 0.5 - 0.7
	P.hbox(iron, Vector3(sx, 0.12, D * 0.5 + 0.3), Vector3(0.3, 0.02, 0.012), ic)
	for e: float in [-0.15, 0.15]:
		P.hbox(iron, Vector3(sx + e, 0.08, D * 0.5 + 0.3), Vector3(0.015, 0.16, 0.015), ic)


# Every window drawn open: [the middle of its clear opening on the sill, out] (building space), for the escape test.
static func open_windows(_look: int) -> Array:
	return K.open_list(W, D, W1 + W2)
