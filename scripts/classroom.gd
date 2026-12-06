# The angel school, "Halo Heights Academy" (walk-in kind "classroom"; Ted, Dec 3: an enterable classroom; Dec 6:
# "two-story ANGEL school, same footprint... heavenly look, white marble... a sign with a clever name... images of
# the chapel relic"). A little white temple of learning on the classroom's old 12 x 10 m: a portico of four giant
# Ionic columns under a pediment carved with the chapel's relic (the halo, its sunburst and its star), the name in
# gold on the frieze, a pale tiled roof of its own with a cupola and the school bell on the ridge, a foundation of
# big bevelled stones (an AI-made picture: angel_school_outside.gd). Inside, a hall on the left with marble stairs
# up to a gallery and a landing; on the right a classroom on each floor: downstairs reading, writing and sums,
# upstairs the angel lessons (halos, harps, flight, clouds), each with a whiteboard written by hand
# (angel_school_inside.gd). Windows have panes; some stand open wide enough to climb through, the doors are
# propped open. build() is what you bump into (HollowBuildings' Bld, so the flicker check sees it); dress() is the
# fine work, one cached "Dressing" mesh per look plus a few lights.
extends RefCounted

const OUT = preload("res://scripts/angel_school_outside.gd")
const INS = preload("res://scripts/angel_school_inside.gd")
const K = preload("res://scripts/demon_den.gd")
const RM = preload("res://scripts/refined_models.gd")
const ChapelDress = preload("res://scripts/chapel_dress.gd")
const Graphics = preload("res://scripts/graphics.gd")

const W := 12.0
const D := 10.0
const T := 0.25
const F1 := 0.3          # the ground floor's top (the building stands on a low podium)
const SLAB := 3.45       # the underside of the upper floor
const F2 := 3.7          # the upper floor's top
const CEIL := 6.75       # the upper rooms' ceiling
const WT := 7.2          # the walls' top (the eaves)
const PITCH := 0.33      # the roof: low, as a temple's
const RIDGE := 9.18      # WT + W / 2 * PITCH
const FZ := 3.5          # the front wall's outer face (the portico is in front of it)
const PZ := 4.62         # the columns' line
const COLS := [-5.35, -1.8, 1.8, 5.35]
const COL_R := 0.3       # a column shaft's radius at its foot
const CAP := 6.1         # the columns' tops (the architrave's underside)
const PX := -2.6         # the wall between the hall and the classrooms (its middle)
const PT := 0.16
# the stairs, along the left wall, climbing toward the back
const ST_X := [-5.75, -4.4]
const ST_Z := 2.15       # the first step's front edge
const ST_N := 15         # steps (the 16th rise is onto the landing)
const ST_RUN := 0.28
const ST_TOP := -2.05    # ST_Z - ST_N * ST_RUN: the landing's edge
# openings: [middle, width, bottom, top, kind, open?]
const DOOR_HALL := [-4.0, 1.6, F1, 2.9]
const DOOR_MAIN := [0.0, 2.0, F1, 3.0]
const DOOR_SIDE := [-3.4, 1.6, F1, 2.9]   # the right wall (u = z)
const DOOR_BACK := [-3.5, 1.6, F1, 2.9]
const PDOORS := [1.6, -3.4]               # the doorways through the hall wall (z), both floors
const PDOOR_W := 1.6
const PDOOR_T := 2.75                     # their tops above each floor
const WIN_W := 1.5
const WIN1 := [1.15, 3.0]                 # ground floor windows' bottom and top
const WIN2 := [4.55, 6.4]
const TRANSOM := 0.42                     # the fixed light over the casements
# every window: [side, u, floor, open]
const WINDOWS := [
	["front", 3.6, 1, true], ["front", -3.75, 2, false], ["front", 0.0, 2, true], ["front", 3.6, 2, false],
	["right", 1.8, 1, true], ["right", -0.8, 1, false], ["right", 1.8, 2, false], ["right", -0.8, 2, true], ["right", -3.4, 2, false],
	["left", -3.4, 1, true], ["left", 0.4, 2, false], ["left", -3.4, 2, true],
	["back", -4.2, 2, false],
]
# the classrooms (both floors): x from the hall wall to the right wall
const ROOM_X := [-2.52, 5.75]
const BOARD := [-0.2, 2.8]                # the whiteboards on the back wall (x)
const BOARD_Y := [0.85, 2.05]             # above each floor
const DESK_X := [-0.9, 1.5, 3.9]
const DESK_Z := [-1.7, 0.6]
const TEACHER := Vector3(3.9, 0.0, -3.45) # (y: add the floor)
const BULLETIN := [-2.3, 0.5]             # on the hall wall's classroom face (z), both floors
const BULLETIN_Y := [0.95, 2.15]

# by look: the marble, the gilding (silver on look 2), the roof's tiles, the downstairs wainscot, the upstairs walls
const MARBLE := ["#f4f2ed", "#f2ead9", "#e8ebef", "#f4e8e4"]
const GILD := ["#e8b94a", "#dca543", "#cfd4dc", "#e6ad8e"]
const ROOF := ["#8eb1da", "#d3be86", "#71849f", "#a99ccf"]
const WAINSCOT := ["#a3dcc4", "#f4dd86", "#aecbf0", "#f6bfae"]
const SKYWALL := ["#e1eefa", "#f7f0de", "#e6eaf3", "#f6e6f0"]
const PLASTER := Color("#f7f4ee")


static func gild(look: int) -> Color:
	return Color(GILD[clampi(look, 0, 3)])


static func marble(look: int) -> Color:
	return Color(MARBLE[clampi(look, 0, 3)])


# The openings of one wall on one floor, as HollowBuildings' _op dictionaries.
static func _ops(HB, side: String, floor_n: int) -> Array:
	var out := []
	for w: Array in WINDOWS:
		if w[0] == side and int(w[2]) == floor_n:
			var y: Array = WIN1 if floor_n == 1 else WIN2
			out.append(HB._op(w[1], WIN_W, y[0], y[1], "win"))
	if floor_n == 1:
		match side:
			"front":
				out.append(HB._op(DOOR_HALL[0], DOOR_HALL[1], DOOR_HALL[2], DOOR_HALL[3], "door"))
				out.append(HB._op(DOOR_MAIN[0], DOOR_MAIN[1], DOOR_MAIN[2], DOOR_MAIN[3], "door"))
			"right":
				out.append(HB._op(DOOR_SIDE[0], DOOR_SIDE[1], DOOR_SIDE[2], DOOR_SIDE[3], "door"))
			"back":
				out.append(HB._op(DOOR_BACK[0], DOOR_BACK[1], DOOR_BACK[2], DOOR_BACK[3], "door"))
	return out


# Openings a little wider (for the linings: each is cut back further than the one before, no edges in one plane).
static func _wider(ops: Array, by: float) -> Array:
	return ops.map(func(o: Dictionary) -> Dictionary:
		var o2 := o.duplicate()
		o2["w"] = o2["w"] + by * 2.0
		o2["t"] = o2["t"] + by
		if o2["k"] != "door":
			o2["b"] = o2["b"] - by
		return o2)


# A wall's place: [axis, c (its middle line), a0, a1, sign of its outside].
static func _wall_at(side: String) -> Array:
	match side:
		"front": return [0, FZ - T * 0.5, -W * 0.5, W * 0.5, 1.0]
		"back": return [0, -D * 0.5 + T * 0.5, -W * 0.5, W * 0.5, -1.0]
		"right": return [1, W * 0.5 - T * 0.5, -D * 0.5 + T, FZ - T, 1.0]
	return [1, -W * 0.5 + T * 0.5, -D * 0.5 + T, FZ - T, -1.0]


static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var stone := marble(look)
	var gold := gild(look)
	var hw := W * 0.5
	var hd := D * 0.5
	var zi := FZ - T   # the front wall's inside face
	# ---- the walls: white dressed stone, a storey at a time (a wall's openings can't be stacked)
	for side: String in ["front", "back", "right", "left"]:
		var at := _wall_at(side)
		for fl in [1, 2]:
			var ops := _ops(HB, side, fl)
			var y0 := 0.0 if fl == 1 else F2
			var y1 := F2 if fl == 1 else WT
			b.wall(HB.DRESSED, at[0], at[1], at[2], at[3], y0, y1, T, ops, stone)
			b.frames(at[0], at[1], at[4], T, ops, stone.lightened(0.25), null, HB.CARVED)
	# glass in the shut windows, the transom lights over the open ones (what you bump into)
	for w: Array in WINDOWS:
		var at := _wall_at(w[0])
		var y: Array = WIN1 if int(w[2]) == 1 else WIN2
		var y0: float = float(y[1]) - TRANSOM if w[3] else float(y[0])
		var c := float(at[1])
		var u := float(w[1])
		if at[0] == 0:
			b.solid(Vector3(u - WIN_W * 0.5, y0, c - 0.04), Vector3(u + WIN_W * 0.5, y[1], c + 0.04))
		else:
			b.solid(Vector3(c - 0.04, y0, u - WIN_W * 0.5), Vector3(c + 0.04, y[1], u + WIN_W * 0.5))
	# a string course between the storeys and a cornice under the eaves, round the sides and back
	for side: String in ["back", "right", "left"]:
		_band(b, HB, side, F2 - 0.16, F2 + 0.06, 0.07, stone.lightened(0.3))
		_band(b, HB, side, WT - 0.34, WT + 0.06, 0.15, stone.lightened(0.3))
		_band(b, HB, side, WT - 0.4, WT - 0.36, 0.1, gold, HB.GOLD)
	# pilasters at the corners and down the sides, in step with the columns
	for sx: float in [-1.0, 1.0]:
		# (the corner one reaches round the back corner; the back's own stops short of it: no two tops in one plane)
		for zz: Array in [[-hd - 0.075, -hd + 0.6], [-2.4, -1.8], [FZ - 0.66, FZ]]:
			var x0 := sx * hw
			b.ab(HB.DRESSED, Vector3(x0 - 0.05 * sx, 0.64, zz[0]), Vector3(x0 + 0.075 * sx, WT - 0.38, zz[1]), stone.lightened(0.12), false)
		b.ab(HB.DRESSED, Vector3(sx * (hw - 0.66), 0.64, -hd - 0.075), Vector3(sx * (hw - 0.06), WT - 0.38, -hd + 0.05), stone.lightened(0.12), false)
	for x: float in COLS:   # (the antae: pilasters on the front wall behind each column)
		b.ab(HB.DRESSED, Vector3(x - 0.34, F1, FZ - 0.05), Vector3(x + 0.34, CAP, FZ + 0.07), stone.lightened(0.12), false)
	# ---- the podium and the portico: a marble floor, two steps the width of the front
	b.ab(HB.CHECKER, Vector3(-hw, 0.0, FZ), Vector3(hw, F1, hd), stone)
	b.ab(HB.PAVED, Vector3(-hw, 0.0, hd), Vector3(hw, F1 - 0.1, hd + 0.33), stone.darkened(0.06))
	b.ab(HB.PAVED, Vector3(-hw, 0.0, hd + 0.33), Vector3(hw, F1 - 0.2, hd + 0.66), stone.darkened(0.1))
	for x: float in COLS:   # the columns (drawn in dress(): what you bump into)
		b.cbox(Vector3(x, (F1 + CAP) * 0.5, PZ), Vector3(0.6, CAP - F1, 0.6))
	# the entablature: architrave, frieze (the name goes on it), cornice; round the portico's sides to the wall
	var ent := stone.lightened(0.2)
	b.ab(HB.CARVED, Vector3(-hw, CAP, PZ - 0.35), Vector3(hw, CAP + 0.35, PZ + 0.35), ent)
	b.ab(HB.CARVED, Vector3(-hw, CAP + 0.35, PZ - 0.3), Vector3(hw, CAP + 0.85, PZ + 0.3), ent.darkened(0.03))
	for sx: float in [-1.0, 1.0]:
		var xa := sx * (hw - 0.65)
		var xb := sx * (hw - 0.05)
		b.ab(HB.CARVED, Vector3(minf(xa, xb), CAP, FZ), Vector3(maxf(xa, xb), CAP + 0.35, PZ - 0.35), ent)
		b.ab(HB.CARVED, Vector3(minf(sx * (hw - 1.0), sx * hw), CAP + 0.35, FZ), Vector3(maxf(sx * (hw - 1.0), sx * hw), CAP + 0.85, PZ - 0.3), ent.darkened(0.03))
	b.ab(HB.PLASTER, Vector3(-hw + 1.0, CAP + 0.35, FZ), Vector3(hw - 1.0, CAP + 0.85, PZ - 0.3), stone.lightened(0.3))   # (the portico's ceiling, up between the beams)
	b.ab(HB.CARVED, Vector3(-hw - 0.08, CAP + 0.85, PZ - 0.42), Vector3(hw + 0.08, WT, hd + 0.08), ent.lightened(0.1))
	b.ab(HB.GOLD, Vector3(-hw - 0.02, CAP + 0.83, PZ + 0.29), Vector3(hw + 0.02, CAP + 0.87, PZ + 0.33), gold, false)
	b.ab(HB.GOLD, Vector3(-hw - 0.02, CAP + 0.33, PZ + 0.34), Vector3(hw + 0.02, CAP + 0.37, PZ + 0.38), gold, false)
	# ---- the roof: pale glazed tiles at a temple's low pitch, the ridge front to back; the pediment and the back gable
	var roof := Color(ROOF[look])
	b.gable_roof(HB.ROOF, W, D, WT, PITCH, 0.18, 0.2, roof, gold.darkened(0.1), true)
	b.gable(HB.DRESSED, true, hd - 0.16, hd - 0.04, hw, WT, RIDGE, stone)
	b.gable(HB.DRESSED, true, -hd, -hd + T, hw, WT, RIDGE, stone)
	for sx: float in [-1.0, 1.0]:   # the raking cornices up the pediment's sides
		var e := Vector3(sx * (hw + 0.1), WT + 0.06, 0.0)
		var r := Vector3(0.0, RIDGE + 0.1, 0.0)
		var dir := (r - e).normalized()
		var nrm := Vector3(dir.y * sx, absf(dir.x), 0.0).normalized()
		var bas := Basis(dir, nrm, dir.cross(nrm))
		var ln := e.distance_to(r) - 0.03   # (its end clear of the roof's ridge plane; the two sides a little different in depth)
		var mid := e + dir * ln * 0.5 - nrm * 0.11
		var dz := 0.3 if sx > 0.0 else 0.31
		b.box(HB.CARVED, Vector3(mid.x, mid.y, hd - 0.02), Vector3(ln, 0.24, dz), ent.lightened(0.1), false, bas)
		b.box(HB.GOLD, Vector3(mid.x, mid.y, hd - 0.02) - nrm * 0.135, Vector3(ln - 0.3, 0.035, dz - 0.06), gold, false, bas)
	# the cupola's base on the ridge (the cupola itself is dress()'s)
	b.ab(HB.DRESSED, Vector3(-0.85, RIDGE - 0.6, -1.25), Vector3(0.85, RIDGE + 0.55, 0.45), stone)
	b.ab(HB.CARVED, Vector3(-0.95, RIDGE + 0.55, -1.35), Vector3(0.95, RIDGE + 0.68, 0.55), ent, false)
	# ---- the floors
	b.ab(HB.CHECKER, Vector3(-hw + T, 0.0, -hd + T), Vector3(PX, F1, zi), stone)        # the hall
	b.ab(HB.PLANKS, Vector3(PX, 0.0, -hd + T), Vector3(hw - T, F1, zi), Color("#e2cfae"))   # the classroom
	b.ab(HB.CHECKER, Vector3(ST_X[1], SLAB, -hd + T), Vector3(PX, F2, zi), stone)        # the gallery
	b.ab(HB.CHECKER, Vector3(-hw + T, SLAB, -hd + T), Vector3(ST_X[1], F2, ST_TOP), stone)   # the landing
	b.ab(HB.PLANKS, Vector3(PX, SLAB, -hd + T), Vector3(hw - T, F2, zi), Color("#efe2c8"))  # the angels' classroom
	b.ab(HB.PLASTER, Vector3(-hw + T, CEIL, -hd + T), Vector3(hw - T, CEIL + 0.15, zi), PLASTER)   # the ceiling upstairs
	# the ceilings downstairs (looks only: under the floors above)
	b.ab(HB.PLASTER, Vector3(ST_X[1] + 0.01, SLAB - 0.04, -hd + T + 0.02), Vector3(hw - T - 0.02, SLAB - 0.012, zi - 0.02), PLASTER, false)
	b.ab(HB.PLASTER, Vector3(-hw + T + 0.02, SLAB - 0.04, -hd + T + 0.02), Vector3(ST_X[1] - 0.01, SLAB - 0.012, ST_TOP - 0.01), PLASTER, false)
	# ---- the stairs: marble, a brass nosing on every tread, solid down to the floor
	var rise := (F2 - F1) / (ST_N + 1)
	for i in range(1, ST_N + 1):
		var za := ST_Z - ST_RUN * (i - 1)
		var zb := ST_Z - ST_RUN * i
		var top := F1 + rise * i
		b.ab(HB.MARBLE, Vector3(ST_X[0], F1, zb), Vector3(ST_X[1], top, za), stone.lightened(0.15))
		b.ab(HB.GOLD, Vector3(ST_X[0] + 0.01, top - 0.025, za - 0.05), Vector3(ST_X[1] - 0.018, top + 0.006, za + 0.012), gold, false)
	# the stair's side toward the hall, a marble string (looks only) under the balustrade
	b.ab(HB.CARVED, Vector3(ST_X[1] - 0.004, F1, ST_TOP), Vector3(ST_X[1] + 0.05, F1 + 0.14, ST_Z), stone.lightened(0.2), false)
	# the balustrades: up the stair (sloped rail), along the gallery's edge over the stairwell (dress() draws them)
	var foot := Vector3(ST_X[1] - 0.06, F1 + rise, ST_Z - 0.14)
	var head := Vector3(ST_X[1] - 0.06, F2 - rise * 0.5, ST_TOP + 0.14)
	var sl := (head - foot)
	b.cbox((foot + head) * 0.5 + Vector3(0, 0.5, 0), Vector3(0.1, 1.0, sl.length()), Basis(Vector3.RIGHT, atan2(sl.y, -sl.z)))
	b.cbox(Vector3(ST_X[1] + 0.06, F2 + 0.5, (ST_TOP + 0.3 + zi) * 0.5), Vector3(0.12, 1.0, zi - ST_TOP - 0.3))
	b.cbox(Vector3(ST_X[1] - 0.07, F1 + 0.55, ST_Z + 0.12), Vector3(0.2, 1.1, 0.2))   # (the newel post)
	# ---- the hall wall, both floors: plaster, two doorways each, their cases in marble
	for fl in [1, 2]:
		var y0 := F1 if fl == 1 else F2
		var y1 := SLAB if fl == 1 else CEIL
		var pops := []
		for z: float in PDOORS:
			pops.append(HB._op(z, PDOOR_W, y0, y0 + PDOOR_T, "door"))
		b.wall(HB.PLASTER, 1, PX, -hd + T, zi, y0, y1, PT, pops, PLASTER if fl == 1 else Color(SKYWALL[look]))
		b.frames(1, PX, 1.0, PT, pops, Color(0.97, 0.965, 0.95), null, HB.TRIM)   # (painted door cases: clean and bright)
	# ---- inside the outer walls: plaster over a painted wainscot, a floor at a time
	var ws := Color(WAINSCOT[look])
	var sky := Color(SKYWALL[look])
	for side: String in ["front", "back", "right", "left"]:
		for fl in [1, 2]:
			var y0 := F1 if fl == 1 else F2
			var y1 := SLAB - 0.04 if fl == 1 else CEIL
			var ops := _ops(HB, side, fl)
			_lining(b, HB, side, y0 + 0.01, y1 - 0.01, 0.012, 0.006, _wider(ops, 0.06), HB.PLASTER, PLASTER if fl == 1 else sky)
			_lining(b, HB, side, y0 - 0.02, y0 + 0.9, 0.036, 0.002, _wider(ops, 0.09), HB.TRIM, ws if fl == 1 else Color.WHITE.lerp(gold, 0.15))
	for fl in [1, 2]:   # the wainscot on both faces of the hall wall
		var y0 := F1 if fl == 1 else F2
		var pops := []
		for z: float in PDOORS:
			pops.append(HB._op(z, PDOOR_W + 0.2, y0 - 1.0, y0 + PDOOR_T + 0.1, "door"))
		for sx: float in [-1.0, 1.0]:
			b.wall(HB.TRIM, 1, PX + sx * (PT * 0.5 + 0.018), -hd + T + 0.05, zi - 0.05, y0 - 0.02, y0 + 0.9, 0.036, pops, ws if fl == 1 else Color.WHITE.lerp(gold, 0.15), false)
	# the stairwell between the floors' linings: plaster on the left and front walls, a marble fascia on the floor's edge
	# (each stands a few mm in front of the linings it overlaps)
	b.ab(HB.PLASTER, Vector3(-hw + T + 0.016, SLAB - 0.05, ST_TOP), Vector3(-hw + T + 0.022, F2 + 0.02, zi - 0.03), PLASTER, false)
	b.ab(HB.PLASTER, Vector3(-hw + T + 0.03, SLAB - 0.05, zi - 0.018), Vector3(ST_X[1] - 0.02, F2 + 0.02, zi - 0.002), PLASTER, false)
	b.ab(HB.CARVED, Vector3(ST_X[1] - 0.035, SLAB - 0.06, ST_TOP + 0.01), Vector3(ST_X[1] - 0.012, F2 + 0.02, zi - 0.03), stone.lightened(0.25), false)
	# ---- the furniture you bump into (each piece's fine work is dress()'s)
	INS.build(b, look, HB)
	OUT.build(b, look, HB)


# A band round the outside of one wall (side, back): from y0 to y1, standing `out` proud.
static func _band(b, HB, side: String, y0: float, y1: float, out: float, col: Color, mat := -1) -> void:
	var m: int = HB.CARVED if mat < 0 else mat
	var hw := W * 0.5
	var hd := D * 0.5
	match side:
		"back": b.ab(m, Vector3(-hw - out, y0, -hd - out), Vector3(hw + out, y1, -hd + 0.06), col, false)
		"right": b.ab(m, Vector3(hw - 0.06, y0, -hd + 0.075), Vector3(hw + out - 0.003, y1, PZ - 0.38), col, false)
		"left": b.ab(m, Vector3(-hw - out + 0.003, y0, -hd + 0.075), Vector3(-hw + 0.06, y1, PZ - 0.38), col, false)


# A lining on the inside face of an outer wall, cut round its openings, let `embed` into the wall (each lining a
# different depth, so no two backs lie in one plane).
static func _lining(b, HB, side: String, y0: float, y1: float, th: float, embed: float, ops: Array, m: int, col: Color) -> void:
	var at := _wall_at(side)
	var inner: float = float(at[1]) - float(at[4]) * T * 0.5   # the wall's inside face
	var c := inner - float(at[4]) * (th * 0.5 - embed)
	var a0: float = at[2]
	var a1: float = at[3]
	if at[0] == 0:
		a0 = -W * 0.5 + T + 0.004 + embed   # (the two linings' ends a few mm apart)
		a1 = W * 0.5 - T - 0.004 - embed
	else:   # (the side linings stop short of the front's and back's, which run into the corners)
		a0 = -D * 0.5 + T + th + 0.008
		a1 = FZ - T - th - 0.008
	b.wall(m, at[0], c, a0, a1, y0, y1, th, ops, col, false)


# ---------------------------------------------------------------- the fine work

static var _cache := {}
static var _mats := {}


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	var low := Graphics.quality <= 0
	var key := "%d_%d" % [look, int(low)]
	if not _cache.has(key):
		var k := {}
		OUT.dress(k, look)
		INS.dress(k, look)
		var mesh := ArrayMesh.new()
		var names: Array = k.keys()
		names.sort()
		for m: String in names:
			var st: SurfaceTool = k[m]
			st.index()
			st.generate_normals()
			st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, material(m, low))
		_cache[key] = mesh
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[key]
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	# a few lights: the two classrooms, the hall, the stars in the relic up on the pediment (no glints, no haze)
	for l: Array in [[Vector3(1.6, F1 + 2.0, -1.2), Color(0.98, 0.98, 1.0), 0.6, 6.5], [Vector3(1.6, F2 + 2.0, -1.0), Color(1.0, 0.96, 0.86), 0.65, 6.5],
			[Vector3(-3.5, F2 + 2.0, 0.6), Color(1.0, 0.95, 0.84), 0.6, 6.0], [Vector3(0.0, WT + 0.95, D * 0.5 + 0.4), Color(1.0, 0.92, 0.7), 0.35, 2.6]]:
		var o := OmniLight3D.new()
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = l[3]
		o.light_specular = 0.0
		o.light_volumetric_fog_energy = 0.0
		o.position = l[0]
		root.add_child(o)


static func _shader(code: String, key: String) -> ShaderMaterial:
	if not _mats.has(key):
		var sh := Shader.new()
		sh.code = code
		var sm := ShaderMaterial.new()
		sm.shader = sh
		_mats[key] = sm
	return _mats[key]


# The dressing's buckets: "ch_*" are the chapel's own (its gold, gems and stars); "tex_*" are pictures.
static func material(m: String, low: bool) -> Material:
	if m.begins_with("ch_"):
		return ChapelDress.material(m.substr(3), low)
	match m:
		"paint": return RM._paint(Color.WHITE, 0.6, 0.0)
		"gloss": return RM._paint(Color.WHITE, 0.25, 0.0)
		"metal": return RM._paint(Color.WHITE, 0.32, 0.75)
		"steel": return RM._paint(Color.WHITE, 0.4, 0.55)
		"paper": return RM._paint(Color.WHITE, 0.92, 0.0)
		"cloth":
			var c := RM._paint(Color.WHITE, 0.9, 0.0)
			c.cull_mode = BaseMaterial3D.CULL_DISABLED
			return c
		"tube": return RM._glow(Color(0.97, 0.99, 1.0), 2.4)
		"halo_glow": return RM._glow(Color(1.0, 0.9, 0.62), 2.2)
		"glass": return _shader(INS.GLASS, "glass")
		"marble": return _tex_mat(INS.MARBLE_SHADER, "marble", ["marble"], low)
		"plinth": return _tex_mat(OUT.PLINTH_SHADER, "plinth", ["plinth"], low)
		"tex_board_ground", "tex_board_upper", "tex_postings", "tex_alphabet":
			var sm := _shader(INS.PICTURE, m)
			sm.set_shader_parameter("pic", load("res://assets/textures/angel_school/%s.png" % m.substr(4)))
			sm.set_shader_parameter("ink", m.begins_with("tex_board"))
			return sm
		"cork": return _shader(INS.CORK_SHADER, "cork")
		"art": return _shader(INS.ART_SHADER, "art")
		"atlas": return _shader(INS.ATLAS_SHADER, "atlas")
		"globe": return _shader(INS.GLOBE_SHADER, "globe")
		"sky": return _shader(INS.SKY_SHADER, "sky")
		"banner": return _shader(INS.BANNER_SHADER, "banner")
		"cloud": return _shader(INS.CLOUD_SHADER, "cloud")
	return RM._paint(Color.WHITE, 0.5, 0.0)


# A shader with pictures: `names` under res://assets/textures/angel_school/ (each with its _h height) as tex_<n>
# and h_<n>; on Low the pictures are left out and the shader's `detail` is off.
static func _tex_mat(code: String, key: String, names: Array, low: bool) -> ShaderMaterial:
	var k := "%s_%d" % [key, int(low)]
	if not _mats.has(k):
		var sh := Shader.new()
		sh.code = code
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("detail", not low)
		for n: String in names:
			sm.set_shader_parameter("tex_" + n, load("res://assets/textures/angel_school/%s.png" % n))
			sm.set_shader_parameter("h_" + n, load("res://assets/textures/angel_school/%s_h.png" % n))
		_mats[k] = sm
	return _mats[k]
