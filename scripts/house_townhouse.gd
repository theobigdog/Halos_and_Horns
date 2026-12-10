# The townhouse (hollow_buildings.gd kind "townhouse"), its detail pass (Ted, Dec 6, note 44; roof, note 25).
# The same 8 x 7 m plan, two floors, front door, windows and stairs up the left wall as before. Outside: weathered
# brick (every brick its own), a stone plinth and string course, stone lintels with keystones, a doorcase with a hood
# on brackets, a glazed transom and the double doors open, a slate hip roof with lead-rolled hips, two chimney stacks
# with pots, gutters and downpipes, window boxes. Inside: wallpaper (damask below, stripes above), panelled wainscot,
# a dado rail and cornice downstairs, a fireplace on each floor in the chimney breast, an alcove cupboard, a closed-
# string stair with balusters and a newel, a partition upstairs (a back bedroom), plaster ceilings with roses.
# Windows are glazed casements; some stand wide open (an angel can climb out), some ajar, the rest shut.
extends RefCounted

const K = preload("res://scripts/house_kit.gd")
const MS = preload("res://scripts/music_store.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")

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
	for sx: float in [-1.0, 1.0]:
		var x0: float = sx * 3.2
		var x1: float = sx * 3.7
		b.ab(MS.BRICKW, Vector3(minf(x0, x1), H - 0.05, -2.75), Vector3(maxf(x0, x1), 8.55, -1.65), brick)
		b.ab(HB.DRESSED, Vector3(minf(x0, x1) - 0.06, 8.55, -2.81), Vector3(maxf(x0, x1) + 0.06, 8.65, -1.59), Color("#b3ada2"))
		b.ab(MS.BRICKW, Vector3(minf(x0, x1) + 0.04, 8.65, -2.71), Vector3(maxf(x0, x1) - 0.04, 8.8, -1.69), brick.darkened(0.05), false)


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
	b.stairs(HB.PLANKS, SX0, SX1, z0, -1.0, FLOOR, rise, RUN, STEPS, Color("#9a6a40"), Color("#6b4428"))
	var trim := Color(TRIM[look])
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
	# rails round the stairwell upstairs
	var dark := Color("#5e3e24")
	b.rail(Vector3(SX1 + 0.06, F2, ztop + 0.3), Vector3(SX1 + 0.06, F2, D * 0.5 - T - 0.06), 1.0, dark)
	b.rail(Vector3(SX0 + 0.06, F2, D * 0.5 - T - 0.06), Vector3(SX1 + 0.06, F2, D * 0.5 - T - 0.06), 1.0, dark, true)


static func _inside(b, look: int, HB, o1: Dictionary) -> void:
	var hw := W * 0.5
	var trim := Color(TRIM[look])
	var paper: Color = Color(PAPER[look][0])
	paper.a = 1.0
	var y1 := F2 - 0.25
	var dk := [door(look)]   # (every band runs 2 mm into the door's casing or plinth block: Ted, Dec 7, note 5A)
	b.shell(K.PAPER, W - T * 2.0 + 0.012, D - T * 2.0 + 0.012, FLOOR + 0.01, y1 - 0.01, K.bands(o1, 0.06, dk, -1, DK, 1), paper, trim, null, false, 0.012, false)
	b.shell(K.BEAD, W - T * 2.0 + 0.03, D - T * 2.0 + 0.03, FLOOR - 0.02, 0.95, K.bands(o1, 0.1, dk, -1, DK, 2), trim.darkened(0.06), trim, null, false, 0.036, false)
	b.shell(MS.PAINT, W - T * 2.0, D - T * 2.0, 0.95, 1.01, K.bands(o1, 0.12, dk, -1, DK, 3), trim, trim, null, false, 0.04, false)
	b.shell(MS.PAINT, W - T * 2.0 + 0.05, D - T * 2.0 + 0.05, FLOOR - 0.01, FLOOR + 0.18, K.bands(o1, 0.14, dk, -1, DK, 4), Color("#4a3426"), trim, null, false, 0.065, false)
	b.shell(MS.PAINT, W - T * 2.0 + 0.04, D - T * 2.0 + 0.04, y1 - 0.16, y1 - 0.004, {}, trim, trim, null, false, 0.07, false)
	_breast(b, HB, FLOOR, y1, Color("#d8d0c0"))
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


# The chimney breast on the right wall for one floor (y0 to y1): a fire opening facing the room, a stone surround and
# mantel shelf, a hearth.
static func _breast(b, HB, y0: float, y1: float, col: Color) -> void:
	var x0: float = BREAST[0]
	var x1: float = BREAST[1]
	var z0: float = BREAST[2]
	var z1: float = BREAST[3]
	var zo0 := -2.48
	var zo1 := -1.92
	var top := y0 + 0.9
	b.ab(HB.PLASTER, Vector3(x0, y0, z0), Vector3(x1, top, zo0), col)
	b.ab(HB.PLASTER, Vector3(x0, y0, zo1), Vector3(x1, top, z1), col)
	b.ab(HB.PLASTER, Vector3(x0, top, z0), Vector3(x1, y1 + 0.03, z1), col)
	b.ab(HB.STONE, Vector3(x0 + 0.28, y0, zo0), Vector3(x1, top, zo1), Color("#2a2420"))
	# the surround: two jambs, a frieze and a shelf (marble), a hearth stone
	var mc := Color("#e8e2d8")
	b.ab(HB.MARBLE, Vector3(x0 - 0.05, y0, zo0 - 0.2), Vector3(x0 + 0.002, top + 0.04, zo0 + 0.012), mc, false)
	b.ab(HB.MARBLE, Vector3(x0 - 0.05, y0, zo1 - 0.012), Vector3(x0 + 0.002, top + 0.04, zo1 + 0.2), mc, false)
	b.ab(HB.MARBLE, Vector3(x0 - 0.056, top - 0.012, zo0 - 0.212), Vector3(x0 + 0.012, top + 0.26, zo1 + 0.212), mc.darkened(0.03), false)
	HB._timber(b, Vector3(x0 - 0.16, top + 0.26, zo0 - 0.3), Vector3(x0 + 0.022, top + 0.32, zo1 + 0.3), mc.darkened(0.06), true)
	b.ab(HB.MARBLE, Vector3(x0 - 0.45, y0, zo0 - 0.3), Vector3(x0, y0 + 0.03, zo1 + 0.3), Color("#5a5450"))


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


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	if not _cache.has(look):
		var k := {}
		var trim := Color(TRIM[look])
		for w: Array in W1 + W2:
			K.window(k, W, D, w, trim, Vector2i(2, 3))
		_doors(k, look)
		DK.draw(k, door(look))
		DK.draw(k, part_door(look))
		_balusters(k, look)
		_outside(k, look)
		_grate(k, FLOOR)
		_grate(k, F2)
		var hw := W * 0.5
		var hd := D * 0.5
		# ceiling roses and pendants, pictures
		var gloss := K.s(k, "gloss")
		for at: Vector3 in [Vector3(0.6, F2 - 0.25, 0.4), Vector3(1.2, H - 0.25, 1.2), Vector3(1.2, H - 0.25, -2.2)]:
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
		_cache[look] = K.commit(k)
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[look]
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	K.light(root, Vector3(0.6, F2 - 0.6, 0.4), Color(1.0, 0.86, 0.66), 0.75, 7.0)
	K.light(root, Vector3(1.2, H - 0.6, 0.6), Color(1.0, 0.86, 0.66), 0.7, 7.0)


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
		"style": "panel", "panels": 6, "leaves": 2, "transom": TRANSOM - FLOOR, "open": -1.0, "exterior": true,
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


# A cast-iron grate and a brass fender in the fire opening of one floor.
static func _grate(k: Dictionary, y0: float) -> void:
	var iron := K.s(k, "iron")
	var ic := Color(0.08, 0.08, 0.09)
	var x0: float = BREAST[0]
	P.hbox(iron, Vector3(x0 + 0.27, y0 + 0.4, -2.2), Vector3(0.02, 0.8, 0.56), ic)
	P.hbox(iron, Vector3(x0 + 0.16, y0 + 0.2, -2.2), Vector3(0.2, 0.18, 0.4), ic.lightened(0.05))
	for i in 5:
		P.hbox(iron, Vector3(x0 + 0.06, y0 + 0.25, -2.36 + i * 0.08), Vector3(0.015, 0.2, 0.015), ic)
	P.hbox(K.s(k, "brass"), Vector3(x0 - 0.35, y0 + 0.09, -2.2), Vector3(0.025, 0.08, 1.0), Color(0.78, 0.6, 0.3))
	P.blob(K.s(k, "bulb"), Vector3(x0 + 0.16, y0 + 0.32, -2.2), Vector3(0.1, 0.05, 0.16), Color(1.0, 0.42, 0.12), 0.3)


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
	var pots := K.s(k, "paint")
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			var at := Vector3(sx * (3.45 + 0.0), 8.8, -2.55 + i * 0.36)
			P.lathe(pots, [[0.0, 0.0, Color("#a85a38")], [0.11, 0.0], [0.09, 0.36 + 0.06 * (i % 2)], [0.12, 0.4 + 0.06 * (i % 2)], [0.1, 0.44 + 0.06 * (i % 2)], [0.0, 0.43 + 0.06 * (i % 2)]], at, 12)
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
