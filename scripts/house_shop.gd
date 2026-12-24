# The corner shop (hollow_buildings.gd kind "shop"), its detail pass (Ted, Dec 6, note 42: "full detail TLC... ceiling,
# roof, floor tiles..."). The same 10 x 8 m plan, the open front bay and the back door as before; the right-hand
# doorway is gone (his word). Outside: worn stucco on a brick base, a stepped false front over the cornice that carries
# the name board (the map's "sign": the white panel's words), a low corrugated-tin roof behind it (note 25), gutters and
# downpipes, the striped awning with a scalloped edge, a roll-down steel shutter over the bay (its drum, rails and
# floor locks inside), the back door propped wide open on a brick. Every window is glazed; the left and front ones stand
# wide open (an angel can climb out of either), the right one is shut.
# Inside, laid out to Ted's floor plan (Dec 7) and angelic (white, gold and sky blue; the demon store is the other
# kind; its default name "Manna from Heaven"): behind the clerk only high shelves, over head height (what a customer
# asks for); the checkout across the back with a register crowned by the chapel's relic between two feathered wings,
# its amount shown both ways in gilt-framed windows; a sagging gilt chain with a STAFF ONLY plaque from each end of the
# counter to the wall (looks only: you run straight through); the left wall's shelving from its window to the front,
# low under the window; low shelves facing the checkout; four tiered display stands in a block, spread out; low shelves
# under the right window, then produce bins with the dial scale in the last bin's place; mesh baskets either side of
# the bay (picked up going in, dropped going out); a winged halo on the back wall, haloes on the counter's panels, a
# painted sky with clouds and gilt rays on the ceiling, winged haloes on the name board outside; pictures by the doors
# and over the shelving; pendant lamps. Every shelf is its own to stand props on.
extends RefCounted

const K = preload("res://scripts/house_kit.gd")
const MS = preload("res://scripts/music_store.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")
const DD = preload("res://scripts/demon_den.gd")
const CD = preload("res://scripts/chapel_dress.gd")
const F2 = preload("res://scripts/finish2_b11.gd")   # (the display stands: Dec 24)
const MX = preload("res://scripts/merch_display.gd")   # (the haloes for sale behind the checkout, Ted, Dec 14)

const W := 10.0
const D := 8.0
const H := 4.3
const T := 0.25
const FLOOR := 0.15
const WALL := ["#7e8fb0", "#e9d3a0", "#d98a7a", "#8cc0a0"]
const AWN := ["#2f9a7e", "#c8443a", "#3a68b8", "#8a4fb0"]
const TILES := [["#ece8de", 0.16], ["#e8dfc8", 0.42], ["#eeeae2", 0.3], ["#e4e0d2", 0.2]]   # [colour, how dark the other tile is]
const CREAM := Color(0.95, 0.93, 0.87)
const SIGN_DEFAULT := "Manna from Heaven"
const SIGN_MAX := 24
const BAY := [-1.4, 5.2, 2.95]      # the open front: middle x, width, top
const BACK_DOOR := [2.8, 1.05, 2.65]
# [side, u, width, sill, head, 0 shut / 1 wide open / 2 ajar]
const WINDOWS := [["front", 3.4, 1.6, 0.9, 2.5, 1], ["left", 0.0, 1.4, 1.0, 2.5, 1], ["right", -1.8, 1.4, 0.9, 2.5, 0]]
const PITCH := 0.22
const EAVE := 0.19      # the roof's underside clears the walls' tops by this at the wall line
const IVORY := Color("#f2ede0")
const GOLD := Color("#c9a24a")
const SKY := Color("#d2e1ee")
static var _bead := Color("#d2e1ee")   # (the beadboard's colour for the room being built: _inside sets it)
const WALL_IN := 0.06            # fixtures stand this far in from a wall's inner face (clear of the linings)
# Behind the clerk only high shelves, hung over head height (Ted, Dec 7, note 13: "high-value items above the
# employee's head that would be requested by the customer"): x from, to, depth, the underside (an angel's head
# is at 1.85).
const HIGH_SHELF := [-4.68, 0.42, 0.34, 1.955]
const HIGH_BACK := -(D * 0.5 - T - 0.029)   # (hung, its back against the plaster: 2 mm proud of it)
const SIDE_SHELF := 0.4                   # the side walls' shelving depth
const CHECKOUT := [-3.3, 0.6, -2.75, -2.15]  # x0, x1, z0, z1 (the clerk stands behind it, at -z)
const COUNTER_TOP := 0.98
const REGISTER := Vector3(-2.75, 0.0, -2.45)
const CHAIN_Y := 0.86              # where the dissuasion chains hang from
const SHOWCASE := [-2.1, 1.7, -1.05, -0.67]  # the low shelves facing the checkout: x0, x1, z (its shelf side), z (its back)
# (spread out with the room the back corner's shelving gave back, note 13.4: a metre or more between everything)
const STANDS := [Vector2(-1.59, 0.73), Vector2(1.21, 0.73), Vector2(-1.59, 2.43), Vector2(1.21, 2.43)]   # 1, 2 / 3, 4
const SKY_ROSE := Vector3(-0.19, 0.0, 1.58)   # the painted sky on the ceiling, over the stands
const STAND := Vector2(1.2, 0.7)
const BINS := [-0.9, 2.45, 4]    # produce bins down the right wall: z from, to, how many
const SCALE_Z := 2.95            # the scale's table, in the last bin's place
const BASKETS := [Vector2(-4.38, 3.3), Vector2(1.78, 3.3)]   # either side of the bay


static func clean_sign(s: String) -> String:
	var out := ""
	for ch in s:
		var c := ch.unicode_at(0)
		if c >= 32 and c != 127 and not ch in ["\\", "{", "}", "|"]:
			out += ch
	return out.strip_edges().substr(0, SIGN_MAX)


static func ops(HB) -> Dictionary:
	var o := {
		"front": [HB._op(BAY[0], BAY[1], FLOOR, BAY[2], "wide")],
		"right": [],
		"left": [],
		"back": [HB._op(BACK_DOOR[0], BACK_DOOR[1], FLOOR, BACK_DOOR[2], "door")],
	}
	for w: Array in WINDOWS:
		o[w[0]].append(HB._op(w[1], w[2], w[3], w[4]))
	return o


static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var hw := W * 0.5
	var hd := D * 0.5
	var wall := Color(WALL[look])
	var awn := Color(AWN[look])
	var white := CREAM
	var op := ops(HB)
	var dd := back_door(look)
	b.shell(MS.PLASTERW, W, D, 0.0, H, K.holes(op), wall, white, null, true, T, true, MS.PAINT)
	b.shell(MS.BRICKW, W + 0.12, D + 0.12, 0.0, 0.6, K.bands(op, 0.0, [dd], 1, DK, 0), Color("#8a5a4a"), white, null, false, 0.24, false)
	b.shell(HB.STONE, W + 0.14, D + 0.14, 0.6, 0.68, K.bands(op, 0.36, [dd], 1, DK, 1), Color("#b4afa4"), white, null, false, 0.23, false)
	for w: Array in WINDOWS:
		K.window_collide(b, W, D, w)
	DK.collide(b, dd)
	# pilasters at the corners and either side of the bay, capped under the cornice
	for px: float in [-hw + 0.2, -4.35, 1.55, hw - 0.2]:
		var ptop := H - 0.42 if absf(px) > 4.5 else 3.24   # (the bay's two stop under the name board)
		b.ab(MS.PAINT, Vector3(px - 0.17, 0.69, hd + 0.005), Vector3(px + 0.17, ptop, hd + 0.09), white, false)
		b.ab(MS.PAINT, Vector3(px - 0.22, ptop, hd - 0.02), Vector3(px + 0.22, ptop + 0.1, hd + 0.16), white.darkened(0.06), false)
	# ---- the top: a pressed-tin ceiling (the slab you bump into), the cornice, a stepped false front at the street
	b.ab(K.PRESSED, Vector3(-hw + T, H - 0.25, -hd + T), Vector3(hw - T, H - 0.05, hd - T), Color("#e9e3d3"))
	b.shell(MS.PAINT, W + 0.3, D + 0.3, H - 0.3, H + 0.05, {}, white, white, null, false, T + 0.15, false)
	var top := H + 0.05
	var ridge := H + EAVE + hw * PITCH
	for st: Array in [[-hw, -3.4, top + 0.62], [-3.4, 3.4, top + 1.05], [3.4, hw, top + 0.62]]:
		b.ab(MS.PLASTERW, Vector3(st[0], top, hd - T), Vector3(st[1], st[2], hd), wall)
	b.ab(MS.PLASTERW, Vector3(-1.8, top + 1.05, hd - T), Vector3(1.8, ridge + 0.32, hd), wall)
	# copings on each step, a hair proud of the wall each way, and stepped down the ends
	for st: Array in [[-hw - 0.06, -3.4 + 0.03, top + 0.62], [-3.4 - 0.05, -1.8 + 0.02, top + 1.05], [-1.8 - 0.07, 1.8 + 0.07, ridge + 0.32],
			[1.8 - 0.02, 3.4 + 0.05, top + 1.05], [3.4 - 0.03, hw + 0.06, top + 0.62]]:
		b.ab(MS.PAINT, Vector3(st[0], st[2], hd - T - 0.06), Vector3(st[1], float(st[2]) + 0.09, hd + 0.07), white, false)
	# ---- the tin roof: ridge front to back, eaves over the side walls, tucked in behind the false front
	var th := 0.1
	var e_out := 0.35
	var ey := H + EAVE + th / cos(atan(PITCH)) - e_out * PITCH
	var zb0 := -hd - 0.3
	var zf0 := hd - T - 0.004
	for sx: float in [-1.0, 1.0]:
		var zb := zb0 - (0.012 if sx > 0.0 else 0.0)   # (the two slopes' ends a hair apart where they meet)
		var zf := zf0 - (0.01 if sx > 0.0 else 0.0)
		K.prism(b, K.TIN, [Vector3(sx * (hw + e_out), ey, zb), Vector3(sx * (hw + e_out), ey, zf), Vector3(0, ridge + th / cos(atan(PITCH)), zf), Vector3(0, ridge + th / cos(atan(PITCH)), zb)], th, Color("#b3b6b8"))
	# the back gable under it (a pentagon, so the roof meets it all along), and the side walls carried up to the roof
	K.prism(b, MS.PLASTERW, [Vector3(-hw, top, -hd + T), Vector3(hw, top, -hd + T), Vector3(hw, H + EAVE, -hd + T), Vector3(0, ridge, -hd + T), Vector3(-hw, H + EAVE, -hd + T)], T, wall, true, Vector3.BACK)
	for sx: float in [-1.0, 1.0]:
		b.ab(MS.PLASTERW, Vector3(minf(sx * hw, sx * (hw - T)), top, -hd + T + 0.001), Vector3(maxf(sx * hw, sx * (hw - T)), H + EAVE, hd - T), wall)
	# the name board on the false front: a moulded board, its white panel (the words are dress()'s)
	b.ab(HB.TIMBER, Vector3(-4.2, 3.4, hd), Vector3(4.2, 3.92, hd + 0.14), awn.darkened(0.35), false)
	b.ab(MS.PAINT, Vector3(-4.26, 3.36, hd + 0.01), Vector3(4.26, 3.42, hd + 0.17), awn.darkened(0.5), false)
	b.ab(MS.PAINT, Vector3(-4.26, 3.9, hd + 0.01), Vector3(4.26, 3.96, hd + 0.17), awn.darkened(0.5), false)
	b.ab(HB.TRIM, Vector3(-3.0, 3.54, hd + 0.1), Vector3(3.0, 3.78, hd + 0.17), white, false)
	# ---- the floor: glazed tiles, chequered; steps at the bay and the back door
	var tc: Array = TILES[look]
	b.ab(K.TILE, Vector3(-hw + T, 0.0, -hd + T), Vector3(hw - T, FLOOR, hd - T), Color(tc[0], tc[1]))
	HB._step(b, BAY[0], hd, 5.6, Color("#b7b2a8"))
	b.ab(HB.PAVED, Vector3(BACK_DOOR[0] - 1.1, 0.0, -hd - 0.6), Vector3(BACK_DOOR[0] + 1.1, 0.1, -hd), Color("#a9a49a"))
	# the awning's slope you land on (the cloth is dress()'s)
	var slope := Vector3(0, 2.7 - 3.3, 1.5)
	var nrm := Vector3.RIGHT.cross(slope.normalized())
	if nrm.y < 0.0:
		nrm = -nrm
	b.cbox(Vector3(-1.4, 3.0, hd + 0.75), Vector3(6.0, 0.06, slope.length()), Basis(Vector3.RIGHT, nrm, Vector3.RIGHT.cross(nrm)))
	_inside(b, HB, look, op)


static func _inside(b, HB, look: int, op: Dictionary) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var trim := CREAM
	# linings: plaster above beadboard, a dado rail, a skirting, a crown moulding (as the bakery's); each runs 2 mm into
	# the back door's casing or plinth block (Ted, Dec 7, note 5A)
	var dk := [back_door(look)]
	b.shell(HB.PLASTER, W - T * 2.0 + 0.012, D - T * 2.0 + 0.012, FLOOR + 0.01, H - 0.27, K.bands(op, 0.06, dk, -1, DK, 2), Color("#efe7d6"), trim, null, false, 0.012, false)
	b.shell(K.BEAD, W - T * 2.0 + 0.03, D - T * 2.0 + 0.03, FLOOR - 0.02, 1.05, K.bands(op, 0.1, dk, -1, DK, 3), Color(WALL[look]).lightened(0.25), trim, null, false, 0.036, false)
	b.shell(MS.PAINT, W - T * 2.0, D - T * 2.0, 1.05, 1.11, K.bands(op, 0.12, dk, -1, DK, 4, 0.14), trim, trim, null, false, 0.05, false)
	b.shell(MS.PAINT, W - T * 2.0 + 0.05, D - T * 2.0 + 0.05, FLOOR - 0.01, FLOOR + 0.15, K.bands(op, 0.14, dk, -1, DK, 5), Color(WALL[look]).darkened(0.35), trim, null, false, 0.065, false)
	b.shell(MS.PAINT, W - T * 2.0 + 0.04, D - T * 2.0 + 0.04, H - 0.42, H - 0.252, {}, trim, trim, null, false, 0.07, false)
	# every beadboard in the room one colour, the walls' (Ted, Dec 8: "could they all be the same color? I love the
	# greens!"): the shelving's backs were sky blue against the walls' look colour
	_bead = Color(WALL[look]).lightened(0.25)
	var hw2 := hw - T - WALL_IN   # (where a fixture's back stands)
	var hd2 := hd - T - WALL_IN
	# behind the clerk: only high shelves, hung on the back wall over head height (nothing a customer could reach)
	_shelving(b, true, HIGH_SHELF[0], HIGH_SHELF[1], HIGH_BACK, HIGH_BACK + HIGH_SHELF[2], 2.8, [2.0, 2.4], 5, false, HIGH_SHELF[3])
	# the left wall: low under the window, tall from there to the bay's corner (kept for the baskets); the tall unit
	# that backed into the corner by the register is gone (Ted, note 13.2)
	var lw: Array = WINDOWS[1]
	var wz0: float = lw[1] - lw[2] * 0.5 - 0.09
	var wz1: float = lw[1] + lw[2] * 0.5 + 0.09
	_shelving(b, false, wz0 + 0.02, wz1 - 0.02, -hw2, -hw2 + SIDE_SHELF, float(lw[3]) - 0.08, [0.42], 2)
	_shelving(b, false, wz1, 2.95, -hw2, -hw2 + SIDE_SHELF, 2.4, [0.32, 0.74, 1.16, 1.58, 2.0], 3)
	# the right wall: low shelves from the back corner under the shut window, then the produce bins and the scale
	var rw: Array = WINDOWS[2]
	_shelving(b, false, -hd2, float(rw[1]) + rw[2] * 0.5 + 0.12, hw2, hw2 - SIDE_SHELF, float(rw[3]) - 0.08, [0.42], 3)
	_bins(b, hw2)
	_scale_table(b, hw2)
	_checkout(b)
	# the low shelves facing the checkout (their back a cover to duck behind)
	_shelving(b, true, SHOWCASE[0], SHOWCASE[1], SHOWCASE[3], SHOWCASE[2], 1.3, [0.42, 0.86], 4, true)
	for c: Vector2 in STANDS:
		_stand(b, c)
	# the roll-down shutter's drum over the bay, inside (dress() draws its rails and bar)
	var bx0: float = BAY[0] - BAY[1] * 0.5
	var bx1: float = BAY[0] + BAY[1] * 0.5
	b.ab(HB.IRON, Vector3(bx0 - 0.12, BAY[2] + 0.02, hd - T - 0.34), Vector3(bx1 + 0.12, BAY[2] + 0.46, hd - T - 0.045), Color("#6d7174"))


# A run of shelving: along x (`along_x`) or z from a0 to a1, its back at `back` and its shelf side at `face` (either
# way), a top at `top`, shelves at `rows`, `bays` bays between painted uprights. A beadboard back in the walls' beadboard colour, ivory
# shelves with gilt lips, a plinth and a capping. `island`: it stands in the room (its back collides, as cover).
# `foot` over the floor: hung on the wall from there up (no plinth; its lowest row is its bottom board).
static func _shelving(b, along_x: bool, a0: float, a1: float, back: float, face: float, top: float, rows: Array, bays: int, island := false, foot := FLOOR) -> void:
	var dv := signf(face - back)
	var hung := foot > FLOOR + 0.01
	var at := func(u: float, y: float, v: float) -> Vector3:
		return Vector3(u, y, v) if along_x else Vector3(v, y, u)
	var bx := func(m: int, u0: float, u1: float, y0: float, y1: float, v0: float, v1: float, col: Color, collide := true) -> void:
		b.ab(m, at.call(u0, y0, back + dv * v0), at.call(u1, y1, back + dv * v1), col, collide)
	var dep := absf(face - back)
	# (every face kept 4 mm or more from any other facing the same way: the flicker check's 3 mm)
	bx.call(K.BEAD, a0 + 0.03, a1 - 0.03, foot if hung else FLOOR + 0.1, top - 0.01, 0.0, 0.02, _bead, island)
	if island:   # the back seen from the room: beadboard on that side too
		bx.call(K.BEAD, a0 + 0.03, a1 - 0.03, FLOOR + 0.1, top - 0.01, -0.006, 0.0, _bead.darkened(0.04), false)
	for i in bays + 1:
		var u := lerpf(a0, a1 - 0.05, float(i) / bays)
		bx.call(MS.PAINT_CLEAN, u, u + 0.05, foot - 0.014 if hung else FLOOR, top, 0.008, dep, IVORY.darkened(0.04))
	if not hung:
		bx.call(MS.PAINT_CLEAN, a0 + 0.05, a1 - 0.05, FLOOR, FLOOR + 0.1, 0.024, dep - 0.04, IVORY.darkened(0.25), false)
	for sy: float in rows:
		bx.call(MS.PAINT_CLEAN, a0 + 0.05, a1 - 0.05, sy - 0.035, sy, 0.024, dep - 0.03, IVORY)
		bx.call(MS.PAINT_CLEAN, a0 + 0.06, a1 - 0.06, sy - 0.045, sy + 0.012, dep - 0.034, dep - 0.02, GOLD, false)
	bx.call(MS.PAINT_CLEAN, a0 - 0.015, a1 + 0.015, top, top + 0.045, -0.018 if island else -0.01, dep + 0.02, IVORY.darkened(0.06))
	bx.call(MS.PAINT_CLEAN, a0 - 0.005, a1 + 0.005, top + 0.045, top + 0.056, dep - 0.03, dep + 0.008, GOLD, false)   # (a gilt front edge)
	if island:
		bx.call(MS.PAINT_CLEAN, a0 - 0.005, a1 + 0.005, top + 0.045, top + 0.056, -0.006, 0.026, GOLD, false)


# The checkout across the back: a panelled ivory front to the customers (+z) with gilt mouldings, open cubbies to the
# clerk, a plinth, a thick waxed top.
static func _checkout(b) -> void:
	var HB = load("res://scripts/hollow_buildings.gd")
	var c := CHECKOUT
	var x0: float = c[0]
	var x1: float = c[1]
	var z0: float = c[2]
	var z1: float = c[3]
	b.ab(K.BEAD, Vector3(x0 + 0.04, FLOOR + 0.1, z0 + 0.3), Vector3(x1 - 0.04, COUNTER_TOP - 0.06, z1 - 0.03), IVORY.darkened(0.02))
	b.ab(HB.TIMBER, Vector3(x0 + 0.06, FLOOR, z0 + 0.32), Vector3(x1 - 0.06, FLOOR + 0.1, z1 - 0.06), IVORY.darkened(0.3), false)
	# the clerk's side: ends, a middle shelf, dividers making cubbies (the back panel is the body's)
	for x: float in [x0 + 0.04, x1 - 0.08]:
		b.ab(MS.PAINT_CLEAN, Vector3(x, FLOOR, z0 + 0.03), Vector3(x + 0.04, COUNTER_TOP - 0.06, z0 + 0.3), IVORY.darkened(0.04))
	b.ab(MS.PAINT_CLEAN, Vector3(x0 + 0.08, FLOOR + 0.02, z0 + 0.05), Vector3(x1 - 0.08, FLOOR + 0.06, z0 + 0.3), IVORY.darkened(0.12))
	b.ab(MS.PAINT_CLEAN, Vector3(x0 + 0.08, 0.52, z0 + 0.05), Vector3(x1 - 0.08, 0.55, z0 + 0.3), IVORY.darkened(0.06))
	var n := 4
	for i in range(1, n):
		var x := lerpf(x0 + 0.06, x1 - 0.06, float(i) / n)
		b.ab(MS.PAINT_CLEAN, Vector3(x - 0.015, FLOOR + 0.06, z0 + 0.05), Vector3(x + 0.015, COUNTER_TOP - 0.06, z0 + 0.29), IVORY.darkened(0.08), false)
	# the customers' face: raised panels in gilt frames
	var pn := 4
	for i in pn:
		var pa := lerpf(x0 + 0.12, x1 - 0.12, float(i) / pn) + 0.04
		var pb := lerpf(x0 + 0.12, x1 - 0.12, float(i + 1) / pn) - 0.04
		b.ab(MS.PAINT_CLEAN, Vector3(pa, FLOOR + 0.2, z1 - 0.03), Vector3(pb, COUNTER_TOP - 0.18, z1 - 0.012), GOLD, false)
		b.ab(MS.PAINT_CLEAN, Vector3(pa + 0.03, FLOOR + 0.23, z1 - 0.025), Vector3(pb - 0.03, COUNTER_TOP - 0.21, z1 - 0.004), IVORY, false)
	b.ab(HB.TIMBER, Vector3(x0, COUNTER_TOP - 0.06, z0), Vector3(x1, COUNTER_TOP, z1 + 0.04), Color("#b8946a"))


# A tiered display stand: three white steps, each edged in gilt (every step a place for a prop). What you stand things on and
# bump into, and its plinth; the joinery is finish2_b11.gd's (_fine).
static func _tiers() -> Array:
	return [[STAND.x, STAND.y, 0.5], [STAND.x - 0.34, STAND.y - 0.24, 0.78], [STAND.x - 0.66, STAND.y - 0.46, 1.02]]


static func _stand(b, c: Vector2) -> void:
	var HB = load("res://scripts/hollow_buildings.gd")
	var y0 := FLOOR + 0.08
	b.ab(HB.TIMBER, Vector3(c.x - STAND.x * 0.5 + 0.05, FLOOR, c.y - STAND.y * 0.5 + 0.05), Vector3(c.x + STAND.x * 0.5 - 0.05, y0, c.y + STAND.y * 0.5 - 0.05), IVORY.darkened(0.3), false)
	for t: Array in _tiers():
		var hx: float = t[0] * 0.5
		var hz: float = t[1] * 0.5
		b.solid(Vector3(c.x - hx, y0, c.y - hz), Vector3(c.x + hx, t[2], c.y + hz))
		y0 = float(t[2]) - 0.02


static func _fine() -> Dictionary:
	var k := {}
	for i in STANDS.size():
		var c: Vector2 = STANDS[i]
		F2.tier_stand(k, Vector3(c.x, FLOOR, c.y), _tiers(), FLOOR + 0.08, IVORY, GOLD, 0.07 + 0.23 * i)
	return k


# Produce bins down the right wall: each a stand with two slatted crates, the back one higher, tipped to the room.
static func _bins(b, hw2: float) -> void:
	var HB = load("res://scripts/hollow_buildings.gd")
	var z0: float = BINS[0]
	var n: int = BINS[2]
	var bw := (float(BINS[1]) - z0) / n
	var frame := IVORY.darkened(0.1)
	for i in n:
		var za := z0 + i * bw + 0.03
		var zb := z0 + (i + 1) * bw - 0.03
		b.ab(MS.PAINT_CLEAN, Vector3(hw2 - 0.78, FLOOR, za), Vector3(hw2, 0.42, zb), frame)
		b.ab(MS.PAINT_CLEAN, Vector3(hw2 - 0.4, 0.42, za), Vector3(hw2, 0.68, zb), frame)
		_crate(b, Vector3(hw2 - 0.76, 0.42, za + 0.03), Vector3(hw2 - 0.42, 0.6, zb - 0.03), Color("#c49a62"))
		_crate(b, Vector3(hw2 - 0.38, 0.68, za + 0.03), Vector3(hw2 - 0.02, 0.86, zb - 0.03), Color("#b98f58"))
		b.ab(MS.PAINT_CLEAN, Vector3(hw2 - 0.79, 0.38, za - 0.004), Vector3(hw2 - 0.4, 0.405, zb + 0.004), GOLD, false)


# An open slatted crate from p0 to p1: four board sides, its floor a hand down from the rim (what you stand produce on).
static func _crate(b, p0: Vector3, p1: Vector3, col: Color) -> void:
	var HB = load("res://scripts/hollow_buildings.gd")
	var t := 0.022
	b.ab(HB.BOARDS, p0, Vector3(p1.x, p1.y - 0.11, p1.z), col.darkened(0.25))
	b.ab(HB.BOARDS, Vector3(p0.x, p1.y - 0.11, p0.z), Vector3(p0.x + t, p1.y, p1.z), col)
	b.ab(HB.BOARDS, Vector3(p1.x - t, p1.y - 0.11, p0.z), Vector3(p1.x, p1.y, p1.z), col)
	b.ab(HB.BOARDS, Vector3(p0.x + t, p1.y - 0.11, p0.z), Vector3(p1.x - t, p1.y - 0.02, p0.z + t), col.darkened(0.06))
	b.ab(HB.BOARDS, Vector3(p0.x + t, p1.y - 0.11, p1.z - t), Vector3(p1.x - t, p1.y - 0.02, p1.z), col.darkened(0.06))


# The scale's table, standing where the last bin would: a white top on turned-looking legs, a shelf under it.
static func _scale_table(b, hw2: float) -> void:
	var HB = load("res://scripts/hollow_buildings.gd")
	var z := SCALE_Z
	var x0 := hw2 - 0.6
	b.ab(HB.TIMBER, Vector3(x0, 0.82, z - 0.32), Vector3(hw2, 0.86, z + 0.32), IVORY)
	b.ab(MS.PAINT_CLEAN, Vector3(x0 - 0.006, 0.8, z - 0.326), Vector3(hw2 + 0.004, 0.83, z + 0.326), GOLD, false)
	for p: Vector2 in [Vector2(x0 + 0.05, z - 0.27), Vector2(x0 + 0.05, z + 0.27), Vector2(hw2 - 0.05, z - 0.27), Vector2(hw2 - 0.05, z + 0.27)]:
		b.ab(MS.PAINT_CLEAN, Vector3(p.x - 0.025, FLOOR, p.y - 0.025), Vector3(p.x + 0.025, 0.82, p.y + 0.025), IVORY.darkened(0.05))
	b.ab(MS.PAINT_CLEAN, Vector3(x0 + 0.03, 0.3, z - 0.29), Vector3(hw2 - 0.03, 0.33, z + 0.29), IVORY.darkened(0.08))


# ---------------------------------------------------------------- the fine work

static var _cache := {}
static var _stands: ArrayMesh = null
static var _signs := {}


static func dress(root: Node3D, look: int, sign = null) -> void:
	look = clampi(look, 0, 3)
	if not _cache.has(look):
		var k := {}
		var kd := {}   # (buckets drawn with the Den's kit, as the chapel's relic is: kept apart, its vertices carry UV)
		var frame := CREAM
		for w: Array in WINDOWS:
			K.window(k, W, D, w, frame, Vector2i(2, 4))
		_awning(k, look)
		_shutter(k)
		DK.draw(k, back_door(look))
		_register(k, kd)
		_scale(k)
		_bell(k)
		for bk: Vector2 in BASKETS:
			_baskets(k, look, Vector3(bk.x, FLOOR, bk.y))
		_chains(k, kd)
		_heaven(k, kd)
		_lamps(k)
		_outside(k, look)
		_outside_heaven(kd)
		# haloes for sale on velvet boards behind the checkout, under the high shelves between their brackets (Ted,
		# Dec 14): nine, from $777.77 down to $0.77
		MX.halos(kd, HIGH_BACK + 0.001, [Vector2(-2.6, -1.66), Vector2(-1.59, -0.65), Vector2(-0.58, 0.36)], 1.14, 1.7)
		var hw := W * 0.5
		var hd := D * 0.5
		# pictures: by the back door, by the bay, over the shelving and the bins
		K.hang(k, "shop", look, 0, Vector3(4.12, 1.95, -hd + T + 0.06), Vector3.BACK, 0.42, 0.62)
		K.hang(k, "shop", look, 1, Vector3(1.9, 1.95, hd - T - 0.06), Vector3.FORWARD, 0.46, 0.62)
		K.hang(k, "shop", look, 2, Vector3(-3.0, 3.27, -hd + T + 0.06), Vector3.BACK, 0.8, 0.55)
		K.hang(k, "shop", look, 3, Vector3(0.3, 3.27, -hd + T + 0.06), Vector3.BACK, 0.6, 0.6)
		K.hang(k, "shop", look, 4, Vector3(-hw + T + 0.06, 3.1, -2.2), Vector3.RIGHT, 0.9, 0.6)
		K.hang(k, "shop", look, 5, Vector3(-hw + T + 0.06, 3.1, 1.9), Vector3.RIGHT, 0.9, 0.6)
		K.hang(k, "shop_produce", 0, look, Vector3(hw - T - 0.06, 1.75, 0.75), Vector3.LEFT, 1.0, 0.65)
		var mesh := K.commit(k)
		var names: Array = kd.keys()
		names.sort()
		for m: String in names:
			var st: SurfaceTool = kd[m]
			st.index()
			st.generate_normals()
			st.commit(mesh)
			# ("ch_*": the chapel's own shader, so the relics' stars twinkle as the chapel's do)
			mesh.surface_set_material(mesh.get_surface_count() - 1, CD.material(m.substr(3), false) if m.begins_with("ch_") else (MX.material(m) if m.begins_with("mx_") else K.dmat(m)))
		_cache[look] = mesh
	if _stands == null:
		_stands = F2.mesh(_fine())
	F2.inside(root, _stands)
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[look]
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	var text := SIGN_DEFAULT if sign == null else clean_sign(str(sign))
	if text != "":
		var key := "%d|%s" % [look, text]
		if not _signs.has(key):
			if _signs.size() > 64:
				_signs.clear()
			var TF = load("res://scripts/town_fronts.gd")
			var k2 := {}
			var st := K.s(k2, "gloss")
			TF._text_flat(st, text, Vector3(0.0, 3.585, D * 0.5 + 0.181), 0.15, 5.6, Color(AWN[look]).darkened(0.45), 0.35)
			_signs[key] = K.commit(k2)
		var sm := MeshInstance3D.new()
		sm.name = "SignText"
		sm.mesh = _signs[key]
		sm.set_meta("no_collide", true)
		root.add_child(sm)
	K.light(root, Vector3(-0.3, 3.4, 1.5), Color(1.0, 0.92, 0.76), 0.7, 6.0)
	K.light(root, Vector3(-1.4, 3.0, -1.4), Color(1.0, 0.92, 0.76), 0.6, 6.0)


# The awning: striped cloth with a little sag, a scalloped valance, iron arms.
static func _awning(k: Dictionary, look: int) -> void:
	var st := K.s(k, "cloth")
	var hd := D * 0.5
	var hi := 3.3
	var lo := 2.7
	var out := 1.5
	var stripe := Color(AWN[look])
	var n := 16
	var x0 := -4.4
	var wd := 6.0 / n
	var at := func(x: float, f: float) -> Vector3:
		return Vector3(x, lerpf(hi, lo, f) - sin(f * PI) * 0.05, hd + 0.03 + out * f)
	for i in n:
		var col := stripe if i % 2 == 0 else CREAM
		var xa := x0 + i * wd
		var xb := xa + wd
		P.grp(st)
		for s in 4:
			CP._quad(st, at.call(xa, s / 4.0), at.call(xb, s / 4.0), at.call(xb, (s + 1) / 4.0), at.call(xa, (s + 1) / 4.0), col, Vector3.UP)
		var t0: Vector3 = at.call(xa, 1.0)
		var t1: Vector3 = at.call(xb, 1.0)
		var pts := []
		for s in 7:
			var u := s / 6.0
			pts.append(t0.lerp(t1, u) + Vector3(0, -0.16 - sin(u * PI) * 0.1, 0))
		for s in 6:
			CP._quad(st, t0.lerp(t1, s / 6.0), t0.lerp(t1, (s + 1) / 6.0), pts[s + 1], pts[s], col, Vector3.BACK)
	P.grp0(st)
	# the side cheeks: a triangle of cloth each end
	for x: float in [x0, x0 + 6.0]:
		var a: Vector3 = at.call(x, 0.0)
		var c: Vector3 = at.call(x, 1.0)
		CP._tri(st, a, c, Vector3(x, lo, hd + 0.03), stripe, Vector3.RIGHT)
	var iron := K.s(k, "iron")
	for x: float in [x0 + 0.05, -1.4, x0 + 5.95]:
		DK.tube(iron, [Vector3(x, 2.45, hd + 0.02), Vector3(x, 2.65, hd + out * 0.55), Vector3(x, lo - 0.03, hd + out - 0.02)], 0.016, Color(0.14, 0.14, 0.15), 6)
		P.hbox(iron, Vector3(x, 2.45, hd + 0.015), Vector3(0.08, 0.12, 0.02), Color(0.14, 0.14, 0.15))
	# the roller bar the cloth winds on, in its bracket under the board
	DK.tube(iron, [Vector3(x0, hi + 0.04, hd + 0.06), Vector3(x0 + 6.0, hi + 0.04, hd + 0.06)], 0.035, Color(0.3, 0.3, 0.31), 10)


# The roll-down shutter over the bay: rolled up into its drum (build()), its two guide channels down the jambs, the
# bottom bar just showing under the drum with its pull handles, padlock staples in the floor.
static func _shutter(k: Dictionary) -> void:
	var steel := K.s(k, "steel")
	var hd := D * 0.5
	var z := hd - T - 0.06
	var x0: float = BAY[0] - BAY[1] * 0.5
	var x1: float = BAY[0] + BAY[1] * 0.5
	var grey := Color(0.5, 0.52, 0.54)
	for x: float in [x0 - 0.03, x1 + 0.03]:
		P.hbox(steel, Vector3(x, (FLOOR + BAY[2]) * 0.5 + 0.02, z), Vector3(0.07, BAY[2] - FLOOR + 0.04, 0.07), grey)
		P.hbox(steel, Vector3(x, (FLOOR + BAY[2]) * 0.5 + 0.02, z - 0.04), Vector3(0.02, BAY[2] - FLOOR, 0.02), grey.darkened(0.4))
	# the lowest slats and the bottom bar, hanging just below the drum
	for i in 3:
		P.hbox(steel, Vector3((x0 + x1) * 0.5, BAY[2] - 0.02 - i * 0.07, z), Vector3(x1 - x0 + 0.05, 0.065, 0.02), grey.lightened(0.05 * (i % 2)))
	P.hbox(steel, Vector3((x0 + x1) * 0.5, BAY[2] - 0.24, z), Vector3(x1 - x0 + 0.04, 0.05, 0.05), grey.darkened(0.2))
	for x: float in [x0 + 1.2, x1 - 1.2]:
		DK.tube(steel, [Vector3(x - 0.08, BAY[2] - 0.27, z + 0.03), Vector3(x - 0.08, BAY[2] - 0.33, z + 0.05), Vector3(x + 0.08, BAY[2] - 0.33, z + 0.05), Vector3(x + 0.08, BAY[2] - 0.27, z + 0.03)], 0.008, Color(0.2, 0.2, 0.21), 6)
	# the drum's end plates and their bolts
	for x: float in [x0 - 0.13, x1 + 0.13]:
		P.hbox(steel, Vector3(x, BAY[2] + 0.24, hd - T - 0.19), Vector3(0.012, 0.46, 0.31), Color(0.38, 0.4, 0.42))
		for o: Vector2 in [Vector2(0.15, 0.1), Vector2(-0.15, 0.1), Vector2(0.15, -0.1), Vector2(-0.15, -0.1)]:
			P.hbox(steel, Vector3(x + signf(x) * 0.008, BAY[2] + 0.24 + o.y * 1.6, hd - T - 0.19 + o.x * 0.8), Vector3(0.01, 0.02, 0.02), Color(0.25, 0.25, 0.26))
	# floor staples for the padlocks
	for x: float in [x0 + 0.5, x1 - 0.5]:
		DK.tube(steel, [Vector3(x - 0.05, FLOOR, z), Vector3(x - 0.05, FLOOR + 0.06, z), Vector3(x + 0.05, FLOOR + 0.06, z), Vector3(x + 0.05, FLOOR, z)], 0.008, Color(0.25, 0.25, 0.26), 6)
		P.hbox(steel, Vector3(x, FLOOR + 0.002, z), Vector3(0.16, 0.006, 0.08), Color(0.3, 0.3, 0.31))


# The back door (DoorKit, the same in build() and dress()): a glazed-top door in a lined frame, a knob, three butts,
# opening into the shop and folded back against the back wall (clear of the shelving); plinth blocks outside take
# the brick footing and its stone band, inside the skirting.
static func back_door(look: int) -> Dictionary:
	var sp := DK.on_wall("back", W, D, BACK_DOOR[0], FLOOR, T)
	sp.merge({"side": "back", "u": BACK_DOOR[0], "w": BACK_DOOR[1], "h": float(BACK_DOOR[2]) - FLOOR, "z_in": -T * 0.5 - 0.026,
		"style": "glazed", "bars": Vector2i(2, 2), "hardware": "knob", "hinge": -1.0, "open": -1.0, "exterior": true,
		"col": Color(AWN[look]).darkened(0.3), "frame_col": CREAM, "casing_in": [0.085, 0.05], "plinth_in": [0.2, 0.055],
		"plinth_out": [0.56, 0.08], "clear": [0.05, 0.05]}, true)
	return DK.make(sp)

# The register (rebuilt from nothing, Ted, Dec 7: the old till's keys and windows faced the wrong ways). The clerk
# stands at -z, the customer at +z. White enamel and gilt:
#   - the cash drawer at the bottom, its front and pull to the clerk;
#   - the key bed over it, tipped up toward the clerk, rows of round keys standing square to it;
#   - the amount tower behind the keys, the amount in a gilt-framed window on each face (the customer's bigger):
#     ivory tiles with the figures on them, a gilt point, the cents in red (note 13.2: "pretty those up");
#   - on top, the chapel's relic, small (foot, knop, halo, sunburst, star), between two feathered wings (note 13.1);
#   - the crank on the clerk's right (-x), the key lock beside the drawer pull.
static func _register(k: Dictionary, kd: Dictionary) -> void:
	var gilt := K.s(k, "gilt")
	var gloss := K.s(k, "gloss")
	var at := Vector3(REGISTER.x, COUNTER_TOP + 0.004, REGISTER.z)
	var en := Color(0.95, 0.93, 0.88)
	var gc := Color(0.86, 0.68, 0.34)
	# the drawer box, a gilt band round its top, the drawer front and pull facing the clerk
	P.hbox(gloss, at + Vector3(0, 0.06, 0), Vector3(0.46, 0.12, 0.48), en)   # (crisp boxes: a soft_box here shaded to black in a wedge)
	P.hbox(gilt, at + Vector3(0, 0.121, 0), Vector3(0.468, 0.014, 0.488), gc)
	P.hbox(gloss, at + Vector3(0, 0.058, -0.241), Vector3(0.4, 0.08, 0.008), en.darkened(0.05))
	P.hbox(gilt, at + Vector3(0, 0.06, -0.248), Vector3(0.16, 0.02, 0.012), gc)
	P.lathe(gilt, [[0.0, 0.0, gc], [0.012, 0.0], [0.012, 0.01], [0.0, 0.012]], at + Vector3(0.15, 0.06, -0.245), 8)
	# the key bed, its top tipped up toward the clerk (its normal leans to -z)
	var tilt := deg_to_rad(24.0)
	var kb := Basis(Vector3.RIGHT, -tilt)
	var bed := at + Vector3(0, 0.17, -0.07)
	P.hbox(gloss, bed, Vector3(0.44, 0.12, 0.32), en.darkened(0.02), kb)
	P.hbox(gilt, bed + kb * Vector3(0, 0.061, 0), Vector3(0.448, 0.004, 0.328), gc.darkened(0.15), kb)
	for r in 4:
		for c in 5:
			var kp := bed + kb * Vector3(-0.16 + c * 0.08, 0.064, -0.115 + r * 0.075)
			var cap := Color(0.97, 0.96, 0.92) if r > 0 else Color(0.86, 0.72, 0.42)
			P.into(gloss, Transform3D(kb, kp), func(t: SurfaceTool) -> void:
				P.lathe(t, [[0.0, 0.0, cap.darkened(0.3)], [0.006, 0.0], [0.006, 0.012], [0.019, 0.014, cap], [0.019, 0.022], [0.0, 0.025]], Vector3.ZERO, 8))
	# the amount tower behind the keys, a window on each face
	var tw := at + Vector3(0, 0.34, 0.15)
	P.hbox(gloss, tw, Vector3(0.44, 0.26, 0.17), en)
	_amount(k, Vector3(tw.x, tw.y + 0.015, tw.z + 0.085), 1.0, 0.33, "7.77")
	_amount(k, Vector3(tw.x, tw.y + 0.015, tw.z - 0.085), -1.0, 0.25, "7.77")
	P.hbox(gilt, tw + Vector3(0, 0.137, 0), Vector3(0.45, 0.016, 0.18), gc)
	# the crest: the relic standing on the tower, a feathered wing either side of its halo
	var foot := tw + Vector3(0, 0.145, 0)
	var rs := 0.33
	_relic(kd, foot, rs, gc)
	var hc := foot + Vector3(0, 0.56 * rs, 0)
	for sx: float in [-1.0, 1.0]:
		_wing(DD._st(kd, "gilt"), hc + Vector3(sx * 0.052, -0.055, -0.004), sx, 0.2, Vector3.RIGHT, Vector3.UP, Vector3.BACK, gc, true, true)
	# the crank on the clerk's right (-x)
	var cr := at + Vector3(-0.24, 0.07, -0.02)
	DK.tube(gilt, [cr, cr + Vector3(-0.04, 0, 0), cr + Vector3(-0.04, 0.09, -0.05)], 0.008, gc.darkened(0.1), 6)
	P.lathe(gloss, [[0.0, 0.0, en], [0.013, 0.0], [0.013, 0.05], [0.0, 0.06]], cr + Vector3(-0.04, 0.09, -0.05), 8)


# An amount window on the register's tower, its face at `c` looking along f (+1 +z, -1 -z), `ww` wide: a gilt frame
# with beaded corners round a sky-blue enamel field, on it a gilt "$" and the figures on ivory tiles (dollars dark
# blue, a gilt point, the cents red), each tile with a line across its middle where the flag folds.
static func _amount(k: Dictionary, c: Vector3, f: float, ww: float, amount: String) -> void:
	var gilt := K.s(k, "gilt")
	var gloss := K.s(k, "gloss")
	var gc := Color(0.9, 0.72, 0.36)
	var hh := ww * 0.36
	var turn := Basis() if f > 0.0 else Basis(Vector3.UP, PI)
	var o := func(x: float, y: float, z: float) -> Vector3:
		return c + turn * Vector3(x, y, z)
	# the frame: a flat bevelled surround, then a fine raised bead inside it
	var fw := 0.014
	for e: Array in [[0.0, hh * 0.5 + fw * 0.5, ww + fw * 2.0, fw], [0.0, -hh * 0.5 - fw * 0.5, ww + fw * 2.0, fw], [-ww * 0.5 - fw * 0.5, 0.0, fw, hh], [ww * 0.5 + fw * 0.5, 0.0, fw, hh]]:
		P.hbox(gilt, o.call(e[0], e[1], 0.004), Vector3(e[2], e[3], 0.008), gc, turn)
	for e: Array in [[0.0, hh * 0.5 - 0.002, ww, 0.004], [0.0, -hh * 0.5 + 0.002, ww, 0.004], [-ww * 0.5 + 0.002, 0.0, 0.004, hh - 0.008], [ww * 0.5 - 0.002, 0.0, 0.004, hh - 0.008]]:
		P.hbox(gilt, o.call(e[0], e[1], 0.006), Vector3(e[2], e[3], 0.006), gc.lightened(0.15), turn)
	for sx: float in [-1.0, 1.0]:   # (a little gilt boss on each corner)
		for sy: float in [-1.0, 1.0]:
			P.into(gilt, Transform3D(turn * Basis(Vector3.RIGHT, PI * 0.5), o.call(sx * (ww * 0.5 + fw * 0.5), sy * (hh * 0.5 + fw * 0.5), 0.008)), func(t: SurfaceTool) -> void:
				P.lathe(t, [[0.0, 0.0, gc], [0.011, 0.0], [0.009, 0.004], [0.004, 0.007], [0.0, 0.008]], Vector3.ZERO, 8))
	P.hbox(gloss, o.call(0.0, 0.0, 0.002), Vector3(ww, hh, 0.004), Color("#2f5d8f"), turn)
	# the tiles: "$", then each figure (the point a gilt dot)
	var th := hh * 0.66
	var tw := th * 0.72
	var gap := tw * 0.14
	var cells := []
	cells.append("$")
	for ch in amount:
		cells.append(ch)
	var wide := 0.0
	for ch: String in cells:
		wide += (tw * 0.36 if ch == "." else (tw * 0.7 if ch == "$" else tw)) + gap
	wide -= gap
	var x := -wide * 0.5
	var cents := false
	var TF = load("res://scripts/town_fronts.gd")
	for ch: String in cells:
		var cw := tw * 0.36 if ch == "." else (tw * 0.7 if ch == "$" else tw)
		var mx := x + cw * 0.5
		if ch == ".":
			cents = true
			P.into(gilt, Transform3D(turn * Basis(Vector3.RIGHT, PI * 0.5), o.call(mx, -th * 0.36, 0.004)), func(t: SurfaceTool) -> void:
				P.lathe(t, [[0.0, 0.0, gc.lightened(0.1)], [cw * 0.32, 0.0], [cw * 0.3, 0.004], [0.0, 0.006]], Vector3.ZERO, 8))
		elif ch == "$":
			P.into(gilt, Transform3D(turn, o.call(0.0, 0.0, 0.0047)), func(t: SurfaceTool) -> void:
				TF._text_flat(t, "$", Vector3(mx, -th * 0.4, 0.0), th * 0.72, cw, gc.lightened(0.1)))
		else:
			P.hbox(gloss, o.call(mx, 0.0, 0.0055), Vector3(cw, th, 0.003), Color(0.98, 0.96, 0.9), turn)
			P.hbox(gloss, o.call(mx, 0.0, 0.0075), Vector3(cw * 0.94, 0.0012, 0.001), Color(0.78, 0.74, 0.66), turn)
			var ink := Color(0.72, 0.1, 0.1) if cents else Color(0.1, 0.16, 0.32)
			P.into(gloss, Transform3D(turn, o.call(0.0, 0.0, 0.0086)), func(t: SurfaceTool) -> void:
				TF._text_flat(t, ch, Vector3(mx, -th * 0.33, 0.0), th * 0.66, cw * 0.8, ink))
		x += cw + gap


# The chapel's relic (chapel_dress.gd `_relic`, the monstrance on its altar), `s` times its size, standing on `at`:
# a stepped foot, a turned stem with a jewelled knop, and on it a halo round a sunburst of long and short rays, four
# gems on the halo and a star of light in its middle.
static func _relic(kd: Dictionary, at: Vector3, s: float, gold: Color) -> void:
	var g := DD._st(kd, "gilt")
	var prof := [[0.0, 0.385], [0.014, 0.38], [0.012, 0.3, true], [0.03, 0.285, true], [0.04, 0.265], [0.03, 0.245, true], [0.013, 0.23], [0.011, 0.12], [0.02, 0.1, true], [0.03, 0.085],
			[0.05, 0.05], [0.085, 0.03], [0.1, 0.022, true], [0.1, 0.012], [0.112, 0.01, true], [0.112, 0.0]]
	var up := []
	for i in range(prof.size() - 1, -1, -1):
		var q: Array = prof[i].duplicate()
		q[0] = float(q[0]) * s
		q[1] = float(q[1]) * s
		up.append(q)
	DD._lathe(g, up, at, 14, gold)
	for j in 6:   # (jewels round the knop)
		var a := TAU * j / 6.0
		DD._blob(DD._st(kd, "gloss"), at + Vector3(cos(a) * 0.04, 0.265, sin(a) * 0.04) * s, Vector3.ONE * 0.009 * s, Color(0.85, 0.1, 0.15) if j % 2 == 0 else Color(0.15, 0.35, 0.95), {"lat": 3, "lon": 6})
	var c := at + Vector3(0, 0.56, 0) * s
	DD._ring(g, c, Vector3.RIGHT, Vector3.UP, 0.15 * s, 0.014 * s, gold, 24, 5)
	DD._ring(g, c, Vector3.RIGHT, Vector3.UP, 0.118 * s, 0.007 * s, gold.darkened(0.15), 20, 4)
	for j in 24:   # (the sunburst: long and short rays, flat, in the halo's plane)
		var a := TAU * j / 24.0
		var dir := Vector3(cos(a), sin(a), 0)
		var ln := (0.13 if j % 2 == 0 else 0.075) * s
		DD._point(g, c + dir * 0.16 * s, dir.cross(Vector3.BACK) * (0.017 if j % 2 == 0 else 0.012) * s, Vector3(0, 0, 0.007 * s), c + dir * (0.16 * s + ln), gold, 4, gold.lightened(0.2))
	for j in 4:
		var a := TAU * (j + 0.5) / 4.0
		for f: float in [1.0, -1.0]:
			DD._blob(DD._st(kd, "gloss"), c + Vector3(cos(a), sin(a), 0) * 0.15 * s + Vector3(0, 0, 0.013 * s * f), Vector3(0.013, 0.013, 0.008) * s, Color(0.15, 0.35, 0.95), {"lat": 3, "lon": 8})
	CD._starburst(DD._st(kd, "ch_star"), c, 0.1 * s, Color(1.0, 0.92, 0.7), Basis(Vector3.BACK, PI * 0.25), true)   # (twinkles as the chapel's: Ted, Dec 8)


# One gilt feather lying in the plane of u (root to tip) and v (across, toward its leading edge), its face toward n:
# a quill ridge down the middle, each vane thinning to its edge (the leading one narrower), a rounded tip, curling a
# little toward its trailing edge. `both`: faces both ways (else it lies on a wall, back toward -n).
static func _feather(st: SurfaceTool, root: Vector3, u: Vector3, v: Vector3, n: Vector3, ln: float, wd: float, th: float, col: Color, segs := 6, both := true) -> void:
	var rows := []
	for i in segs + 1:
		var t := 1.0 - pow(1.0 - float(i) / segs, 1.4)   # (rows closer together toward the rounded tip)
		var hw := 0.0 if i == segs else wd * 0.5 * minf(1.0, 0.3 + t * 2.6) * sqrt(maxf(0.0, 1.0 - pow((t - 0.42) / 0.58, 2.0)))
		var c := root + u * (ln * t) - v * (0.06 * ln * t * t)
		rows.append([c + v * (hw * 0.7), c, c - v * hw])
	var lift := [th * 0.12, th * 0.5, th * 0.12]
	var shade := [col.lightened(0.06), col.lightened(0.22), col.darkened(0.05)]
	var up := func(i: int, j: int) -> float:
		return th * 0.12 if i == segs else float(lift[j])
	var uv := Vector2(0, 0.6)
	for sd: float in ([1.0, -1.0] if both else [1.0]):
		DD._grp(st)   # (each face of a feather shades as one cast piece)
		for i in segs:
			for j in 2:
				var a: Vector3 = rows[i][j] + n * float(up.call(i, j)) * sd
				var b: Vector3 = rows[i + 1][j] + n * float(up.call(i + 1, j)) * sd
				var c2: Vector3 = rows[i + 1][j + 1] + n * float(up.call(i + 1, j + 1)) * sd
				var d: Vector3 = rows[i][j + 1] + n * float(up.call(i, j + 1)) * sd
				if i < segs - 1:   # (the last row meets in the tip: one triangle each side)
					DD._t(st, a, b, c2, shade[j], n * sd, uv, uv, uv, shade[j], shade[j + 1])
				DD._t(st, a, c2, d, shade[j], n * sd, uv, uv, uv, shade[j + 1], shade[j + 1])
	# the edges, round the outline (a feather laid on a wall shows none)
	if not both:
		return
	DD._flat(st)
	for j: int in [0, 2]:
		var away := v if j == 0 else -v
		for i in segs:
			var p0: Vector3 = rows[i][j]
			var p1: Vector3 = rows[i + 1][j]
			if p0.distance_to(p1) < 0.00001:
				continue
			DD._q(st, p0 + n * lift[j], p1 + n * lift[j], p1 - n * lift[j], p0 - n * lift[j], col.darkened(0.12), away + u * 0.2 * float(i) / segs)


# A feathered wing (Ted, note 13.1: the wings "more defined"): its shoulder at `at`, spreading toward ax * sx and up
# ay, faced toward az; `s` is its span. An arm along the leading edge; seven primaries fanned from the wrist, six
# secondaries hanging from the forearm, a row of greater coverts over their roots and small marginal coverts along
# the arm, each row a hair nearer the front. `fine` false: fewer feathers (seen from afar).
static func _wing(st: SurfaceTool, at: Vector3, sx: float, s: float, ax: Vector3, ay: Vector3, az: Vector3, col: Color, fine := true, both := true) -> void:
	var th := 0.022 * s
	var segs := 6 if fine else 4
	var p := func(x: float, y: float, layer: float) -> Vector3:
		return at + (ax * (sx * x) + ay * y) * s + az * (layer * th * 0.95 - (1.4 * th if both else -0.3 * th))
	var dir := func(deg: float) -> Vector3:
		var a := deg_to_rad(deg)
		return (ax * (sx * cos(a)) + ay * sin(a)).normalized()
	var put := func(root: Vector3, d: Vector3, ln: float, wd: float, c: Color, sg: int) -> void:
		var v := az.cross(d).normalized()
		if v.dot(ay) < 0.0:
			v = -v
		_feather(st, root, d, v, az, ln * s, wd * s, th, c, sg, both)
	var n1 := 7 if fine else 5
	for i in n1:   # primaries, the lowest first (the upper ones lie over them)
		var t := float(i) / (n1 - 1)
		var ln: float = [0.42, 0.47, 0.52, 0.56, 0.6, 0.62, 0.57][roundi(t * 6.0)]
		put.call(p.call(lerpf(0.4, 0.53, t), lerpf(0.35, 0.46, t), 0.0), dir.call(lerpf(-22.0, 50.0, t)), ln, 0.16, col.darkened(0.06 * (1.0 - t)), segs)
	var n2 := 6 if fine else 4
	for i in n2:   # secondaries, outermost first, so the inner ones overlap them
		var t := 1.0 - float(i) / (n2 - 1)
		put.call(p.call(lerpf(0.06, 0.38, t), lerpf(0.06, 0.34, t), 1.0), dir.call(lerpf(-64.0, -26.0, t)), lerpf(0.36, 0.43, t), 0.17, col.darkened(0.03), segs)
	var n3 := 6 if fine else 4
	for i in n3:   # greater coverts
		var t := float(i) / (n3 - 1)
		put.call(p.call(lerpf(0.07, 0.45, t), lerpf(0.13, 0.43, t), 2.0), dir.call(lerpf(-52.0, -12.0, t)), lerpf(0.2, 0.24, t), 0.14, col, maxi(3, segs - 2))
	if fine:
		for i in 5:   # marginal coverts along the arm
			var t := float(i) / 4.0
			put.call(p.call(lerpf(0.03, 0.42, t), lerpf(0.19, 0.48, t), 3.0), dir.call(lerpf(-38.0, 4.0, t)), 0.14, 0.11, col.lightened(0.05), 3)
	# the arm: a rounded leading edge from the shoulder to the wrist, under the small coverts
	var arm := [p.call(-0.02, 0.15, 1.6), p.call(0.18, 0.34, 1.6), p.call(0.4, 0.46, 1.6), p.call(0.56, 0.5, 1.3)]
	DD._sweep(st, arm, [0.06 * s, 0.05 * s, 0.04 * s, 0.018 * s], 6, col.lightened(0.04), {"squash": Vector2(1.0, 0.45), "side": ay})
	# the wing's body behind the feathers, so no light shows between them near the shoulder
	var body := [Vector2(0.0, 0.08), Vector2(0.2, 0.34), Vector2(0.48, 0.46), Vector2(0.74, 0.34), Vector2(0.62, 0.08), Vector2(0.34, -0.1), Vector2(0.1, -0.08)]
	var mid: Vector3 = p.call(0.36, 0.16, 0.5)
	DD._flat(st)
	for i in body.size():
		var a: Vector3 = p.call(body[i].x, body[i].y, 0.5)
		var b: Vector3 = p.call(body[(i + 1) % body.size()].x, body[(i + 1) % body.size()].y, 0.5)
		for sd: float in ([1.0, -1.0] if both else [1.0]):
			DD._t(st, mid, a, b, col.darkened(0.15), az * sd)


# A gilt service bell at the checkout's open end.
static func _bell(k: Dictionary) -> void:
	var at := Vector3(CHECKOUT[1] - 0.3, COUNTER_TOP + 0.004, (CHECKOUT[2] + CHECKOUT[3]) * 0.5 + 0.08)
	var gc := Color(0.86, 0.68, 0.34)
	P.lathe(K.s(k, "gloss"), [[0.0, 0.0, Color(0.95, 0.93, 0.88)], [0.06, 0.0], [0.06, 0.02], [0.0, 0.02]], at, 12)
	P.lathe(K.s(k, "gilt"), [[0.0, 0.02, gc], [0.05, 0.02], [0.048, 0.04], [0.035, 0.065], [0.012, 0.075], [0.008, 0.09], [0.012, 0.1], [0.0, 0.102]], at, 14)


# The dial scale on its table by the produce: a white enamel body, the round dial with its needle, the steel pan on top.
static func _scale(k: Dictionary) -> void:
	var gloss := K.s(k, "gloss")
	var steel := K.s(k, "steel")
	var at := Vector3(W * 0.5 - T - WALL_IN - 0.3, 0.864, SCALE_Z)
	var en := Color(0.94, 0.93, 0.88)
	P.sb(gloss, at + Vector3(0, 0.05, 0), Vector3(0.36, 0.1, 0.3), 0.02, en)
	P.sb(gloss, at + Vector3(0, 0.2, 0.0), Vector3(0.1, 0.22, 0.08), 0.02, en)
	var face := at + Vector3(0, 0.36, 0.0)
	var fb := Basis(Vector3.UP, -PI * 0.5)   # (the dial faces the shop: -x)
	P.into(gloss, Transform3D(fb * Basis(Vector3.RIGHT, PI * 0.5), face), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, -0.045, en], [0.115, -0.045], [0.138, -0.036], [0.148, -0.018], [0.15, 0.0], [0.15, 0.028]], Vector3.ZERO, 40)
		P.lathe(t, [[0.137, 0.0365, Color(0.98, 0.97, 0.93)], [0.0, 0.0365]], Vector3.ZERO, 40))
	P.into(steel, Transform3D(fb * Basis(Vector3.RIGHT, PI * 0.5), face), func(t: SurfaceTool) -> void:   # (a bright bezel round the dial)
		P.lathe(t, [[0.1505, 0.022, Color(0.74, 0.75, 0.77)], [0.1555, 0.027], [0.1555, 0.037], [0.149, 0.0425], [0.139, 0.042], [0.1355, 0.036]], Vector3.ZERO, 40))
	for i in 60:   # (the ticks, long at every fifth, and the tapered needle on its hub)
		var a := TAU * i / 60.0
		var ln := 0.022 if i % 5 == 0 else 0.009
		var wd := 0.0025 if i % 5 == 0 else 0.0011
		var d := Vector3(cos(a), sin(a), 0)
		var s := Vector3(-sin(a), cos(a), 0) * wd
		var o := Vector3(0, 0, 0.0375)
		CP._quad(gloss, face + fb * (d * 0.128 + s + o), face + fb * (d * 0.128 - s + o), face + fb * (d * (0.128 - ln) - s + o), face + fb * (d * (0.128 - ln) + s + o), Color(0.1, 0.1, 0.1), fb * Vector3.BACK)
	var nd := Vector3(0.68, 0.73, 0)
	var ns := Vector3(-nd.y, nd.x, 0)
	for e: float in [-1.0, 1.0]:
		CP._tri(gloss, face + fb * (nd * 0.118 + Vector3(0, 0, 0.0395)), face + fb * (nd * -0.034 + Vector3(0, 0, 0.0425)), face + fb * (nd * -0.03 + ns * 0.0055 * e + Vector3(0, 0, 0.0392)), Color(0.8, 0.1, 0.08), fb * (Vector3.BACK + ns * e))
	P.into(steel, Transform3D(fb * Basis(Vector3.RIGHT, PI * 0.5), face), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0125, 0.0366, Color(0.74, 0.75, 0.77)], [0.012, 0.044], [0.0075, 0.0475], [0.0, 0.0482]], Vector3.ZERO, 18))
	# the pan
	P.lathe(steel, [[0.0, 0.48, Color(0.75, 0.76, 0.78)], [0.12, 0.483], [0.185, 0.496], [0.216, 0.52], [0.234, 0.553], [0.2425, 0.558], [0.2435, 0.5645], [0.236, 0.567], [0.2275, 0.561], [0.209, 0.527], [0.18, 0.505], [0.12, 0.493], [0.0, 0.49]], at, 44, Vector2(1.0, 0.8))
	DK.tube(steel, [at + Vector3(0, 0.45, 0), at + Vector3(0, 0.495, 0)], 0.015, Color(0.6, 0.6, 0.62), 14)


# A stack of shopping baskets by the bay (one each side): tapered plastic baskets nested together, their sides a grid
# of big breathing holes you can see through (Ted, note 13.4), a solid band round the foot, a rolled rim, rounded
# corners; two wire handles each (folded down the outside, the top one's stood up). Nested, only the bottom basket's
# sides and the top one's show whole: the others show their rims and the tops of their bars.
static func _baskets(k: Dictionary, look: int, base: Vector3) -> void:
	var gloss := K.s(k, "gloss")
	var steel := K.s(k, "steel")
	var col: Color = [Color("#c8322c"), Color("#2c6fb8"), Color("#2f8a4a"), Color("#d8a020")][look]
	var bw := 0.44
	var bd := 0.32
	var bh := 0.22
	var taper := 0.035
	var step := 0.045
	for i in 6:
		var o := base + Vector3(0, i * step, 0)
		var c := col.darkened(0.05 * (i % 2))
		# a point on the basket's skin: x and z from -1 to 1 across it, f from its foot (0) to its rim (1)
		var at := func(x: float, z: float, f: float) -> Vector3:
			return o + Vector3(x * lerpf(bw * 0.5 - taper, bw * 0.5, f), f * bh, z * lerpf(bd * 0.5 - taper, bd * 0.5, f))
		var whole := i == 0 or i == 5
		for sd: Array in [[Vector3(0, 0, 1), 6], [Vector3(0, 0, -1), 6], [Vector3(1, 0, 0), 4], [Vector3(-1, 0, 0), 4]]:
			var n: Vector3 = sd[0]
			var cols: int = sd[1]
			var along_x := absf(n.z) > 0.5
			var pt := func(u: float, f: float) -> Vector3:   # (u across this side, -1 to 1)
				return at.call(u, n.z, f) if along_x else at.call(n.x, u, f)
			var e_up: Vector3 = pt.call(1.0, 1.0) - pt.call(1.0, 0.0)
			var e_x: Vector3 = pt.call(1.0, 0.0) - pt.call(-1.0, 0.0)
			var out := e_up.cross(e_x).normalized()
			if out.dot(n) < 0.0:
				out = -out
			# the rim, rolled, and a little lip under it
			_bar(gloss, pt.call(-1.0, 1.0), pt.call(1.0, 1.0), out, 0.016, 0.016, c.lightened(0.08))
			if not whole:
				for j in range(1, cols):   # (the tops of the bars, just over the basket below's rim)
					var u := lerpf(-1.0, 1.0, float(j) / cols)
					_bar(gloss, pt.call(u, 0.74), pt.call(u, 0.97), out, 0.012, 0.005, c)
				continue
			_bar(gloss, pt.call(-1.0, 0.11), pt.call(1.0, 0.11), out, bh * 0.22, 0.008, c)   # (the solid band round the foot)
			for f: float in [0.43, 0.68, 0.925]:
				_bar(gloss, pt.call(-1.0, f), pt.call(1.0, f), out, 0.013 if f < 0.9 else 0.018, 0.008, c)
			for j in range(1, cols):   # (the bars between the holes: a hair thinner than the rails, so never in their plane)
				var u := lerpf(-1.0, 1.0, float(j) / cols)
				_bar(gloss, pt.call(u, 0.0), pt.call(u, 0.97), out, 0.011, 0.005, c)
		# the corners, rounded posts; the floor
		if whole:
			for cx: float in [-1.0, 1.0]:
				for cz: float in [-1.0, 1.0]:
					DK.tube(gloss, [at.call(cx, cz, 0.0) + Vector3(-cx, 0, -cz) * 0.004, at.call(cx, cz, 1.0) + Vector3(-cx, 0, -cz) * 0.004], 0.011, c, 6)
		P.hbox(gloss, o + Vector3(0, 0.006, 0), Vector3(bw - taper * 2.0 - 0.01, 0.012, bd - taper * 2.0 - 0.01), c.darkened(0.12))
		# the handles: wire bows pivoting on the long sides
		for sz: float in [-1.0, 1.0]:
			var piv := o + Vector3(0, bh - 0.03, sz * bd * 0.5)
			var up := i == 5
			var pts := []
			for s in 11:
				var a := PI * s / 10.0
				var p := Vector3(-cos(a) * bw * 0.36, sin(a) * 0.17, 0.0)
				if not up:
					p = Vector3(p.x, -p.y * 0.92, sz * (0.012 + p.y * 0.12))   # (folded down the outside)
				else:
					p = Vector3(p.x, p.y, -sz * p.y * 0.25)
				pts.append(piv + p + Vector3(0, 0, sz * 0.014))
			P.tube(steel, pts, 0.004, Color(0.72, 0.73, 0.75), 4)


# A bar from a to b: `w` wide across, `t` thick along `out`.
static func _bar(st: SurfaceTool, a: Vector3, b: Vector3, out: Vector3, w: float, t: float, col: Color) -> void:
	var x := (b - a).normalized()
	var z := (out - x * out.dot(x)).normalized()
	P.hbox(st, (a + b) * 0.5, Vector3(a.distance_to(b), w, t), col, Basis(x, z.cross(x), z))


# ---------------------------------------------------------------- the dissuasion chains

# Two gilt chains that keep customers off the clerk's side (Ted, note 13.3): one from the counter's end by the register
# to the left wall, one from the counter's other end back to the back wall. They sag between gilt eyes on round
# roses, a sky-blue STAFF ONLY plaque hanging in the middle of each. Looks only: you run straight through them.
static func _chains(k: Dictionary, kd: Dictionary) -> void:
	var g := DD._st(kd, "gilt")
	var gc := Color(0.88, 0.7, 0.36)
	var hw := W * 0.5
	var hd := D * 0.5
	var wall_x := -(W - T * 2.0 + 0.03) * 0.5 + 0.056   # (the beadboard's face: a lining band is 2 cm thicker than asked)
	var wall_z := -(D - T * 2.0 + 0.03) * 0.5 + 0.056
	var zc := (CHECKOUT[2] + CHECKOUT[3]) * 0.5
	# [eye on one end, which way it faces, eye on the other, which way, sag, the plaque's turn about up]
	var runs := [[Vector3(CHECKOUT[0] + 0.04, CHAIN_Y, zc), Vector3.LEFT, Vector3(wall_x, CHAIN_Y, zc), Vector3.RIGHT, 0.13, 0.0],
			[Vector3(CHECKOUT[1] - 0.04, CHAIN_Y, CHECKOUT[2] + 0.07), Vector3.RIGHT, Vector3(CHECKOUT[1] + 0.002, CHAIN_Y, wall_z), Vector3.BACK, 0.1, PI * 0.5]]
	for r: Array in runs:
		var a: Vector3 = r[0]
		var b: Vector3 = r[2]
		var ea := _eye(g, a, r[1], gc)
		var eb := _eye(g, b, r[3], gc)
		var sag: float = r[4]
		_sag_chain(g, ea, eb, sag, gc)
		# the plaque, hung from the chain's low point by two rings
		var mid := ea.lerp(eb, 0.5) + Vector3.DOWN * sag
		var bp := Basis(Vector3.UP, float(r[5]))
		for sx: float in [-1.0, 1.0]:
			var hook := mid + bp * Vector3(sx * 0.07, -0.009, 0.0)
			DD._ring(g, hook, Vector3.UP, bp * Vector3.RIGHT, 0.011, 0.0028, gc, 8, 3)
		_plaque(k, mid + Vector3(0, -0.056, 0), bp)


# A gilt eye on a round rose, the rose on the surface at `at` facing `out`; returns where a chain hooks in.
static func _eye(st: SurfaceTool, at: Vector3, out: Vector3, gc: Color) -> Vector3:
	var bas := Basis(out.cross(Vector3.UP).normalized() if absf(out.y) < 0.9 else Vector3.RIGHT, out, Vector3.ZERO)
	bas.z = bas.x.cross(bas.y)
	DD._lathe(st, [[0.032, 0.0], [0.032, 0.004], [0.022, 0.009], [0.01, 0.013], [0.006, 0.02], [0.0, 0.022]], at, 14, gc, bas)
	var c := at + out * 0.034
	DD._ring(st, c, out, Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT, 0.012, 0.0038, gc.lightened(0.08), 10, 4)
	return c + out * 0.008


# A chain of gilt links from a to b, hanging `sag` at its middle (each link turned a quarter to the last).
static func _sag_chain(st: SurfaceTool, a: Vector3, b: Vector3, sag: float, gc: Color) -> void:
	var pt := func(t: float) -> Vector3:
		return a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
	var n := maxi(3, roundi(a.distance_to(b) * 1.06 / 0.052))
	var hor := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
	var side := hor.cross(Vector3.UP).normalized()
	for i in n:
		var p0: Vector3 = pt.call(float(i) / n)
		var p1: Vector3 = pt.call(float(i + 1) / n)
		var d := p1 - p0
		var stp := d.length()
		d /= stp
		DD._ring(st, (p0 + p1) * 0.5, d, side if i % 2 == 0 else d.cross(side).normalized(), stp * 0.3, 0.0042, gc, 6, 3, stp * 0.24)


# The STAFF ONLY plaque: sky-blue enamel in a gilt rim, the words in gilt on both faces; `bp` turns its face (+z) to
# the customers.
static func _plaque(k: Dictionary, c: Vector3, bp: Basis) -> void:
	var gilt := K.s(k, "gilt")
	var gc := Color(0.9, 0.72, 0.36)
	P.hbox(K.s(k, "gloss"), c, Vector3(0.24, 0.07, 0.006), Color("#2f5d8f"), bp)
	for e: Array in [[0.0, 0.039, 0.256, 0.008], [0.0, -0.039, 0.256, 0.008], [-0.124, 0.0, 0.008, 0.07], [0.124, 0.0, 0.008, 0.07]]:
		P.hbox(gilt, c + bp * Vector3(e[0], e[1], 0.0), Vector3(e[2], e[3], 0.009), gc, bp)
	var TF = load("res://scripts/town_fronts.gd")
	for f: float in [0.0, PI]:
		P.into(gilt, Transform3D(bp * Basis(Vector3.UP, f), c + bp * Basis(Vector3.UP, f) * Vector3(0, 0, 0.0045)), func(t: SurfaceTool) -> void:
			TF._text_flat(t, "STAFF ONLY", Vector3(0, -0.013, 0), 0.026, 0.2, gc.lightened(0.12)))


# ---------------------------------------------------------------- heaven, inside

# The heavenly touches (Ted, note 13.5: "more than just the relic on the cash register"): a winged halo on the back
# wall over the high shelves, a gilt halo with rays on each of the counter's panels, a painted sky on the ceiling
# over the stands (sky blue glowing paler to its middle, clouds, a gilt rim and rays, a star of light), and gilt
# brackets under the high shelves.
static func _heaven(k: Dictionary, kd: Dictionary) -> void:
	var g := DD._st(kd, "gilt")
	var gc := Color(0.88, 0.7, 0.36)
	var hd := D * 0.5
	var wall := -(D - T * 2.0 + 0.012) * 0.5 + 0.032   # (the plaster's face)
	# the winged halo on the back wall
	var c := Vector3(-1.35, 3.38, wall)
	DD._lathe(DD._st(kd, "gloss"), [[0.19, 0.0], [0.19, 0.012], [0.0, 0.014]], c, 28, Color("#8fb6dc"), Basis(Vector3.RIGHT, PI * 0.5))
	DD._ring(g, c + Vector3(0, 0, 0.03), Vector3.RIGHT, Vector3.UP, 0.2, 0.021, gc, 32, 6)
	DD._ring(g, c + Vector3(0, 0, 0.022), Vector3.RIGHT, Vector3.UP, 0.165, 0.008, gc.darkened(0.15), 28, 4)
	for j in 24:
		var a := TAU * (j + 0.5) / 24.0
		var dir := Vector3(cos(a), sin(a), 0)
		var ln := 0.15 if j % 2 == 0 else 0.085
		DD._point(g, c + dir * 0.225 + Vector3(0, 0, 0.004), dir.cross(Vector3.BACK) * (0.024 if j % 2 == 0 else 0.016), Vector3(0, 0, 0.006), c + dir * (0.225 + ln) + Vector3(0, 0, 0.004), gc, 4, gc.lightened(0.2))
	CD._starburst(DD._st(kd, "ch_star"), c + Vector3(0, 0, 0.03), 0.1, Color(1.0, 0.92, 0.7), Basis(Vector3.BACK, PI * 0.25), true)
	for sx: float in [-1.0, 1.0]:
		_wing(g, c + Vector3(sx * 0.2, -0.1, 0.0), sx, 0.6, Vector3.RIGHT, Vector3.UP, Vector3.BACK, gc, true, false)
	# a halo with rays on each of the counter's panels
	var x0: float = CHECKOUT[0]
	var x1: float = CHECKOUT[1]
	var z1: float = CHECKOUT[3]
	var py := (FLOOR + 0.23 + COUNTER_TOP - 0.21) * 0.5
	for i in 4:
		var pa := lerpf(x0 + 0.12, x1 - 0.12, float(i) / 4) + 0.04
		var pb := lerpf(x0 + 0.12, x1 - 0.12, float(i + 1) / 4) - 0.04
		var pc := Vector3((pa + pb) * 0.5, py, z1 - 0.004)
		DD._ring(g, pc + Vector3(0, 0, 0.007), Vector3.RIGHT, Vector3.UP, 0.075, 0.009, gc, 20, 4)
		for j in 12:
			var a := TAU * (j + 0.5) / 12.0
			var dir := Vector3(cos(a), sin(a), 0)
			DD._point(g, pc + dir * 0.096 + Vector3(0, 0, 0.002), dir.cross(Vector3.BACK) * 0.012, Vector3(0, 0, 0.003), pc + dir * (0.096 + (0.06 if j % 2 == 0 else 0.035)) + Vector3(0, 0, 0.002), gc, 4)
		DD._blob(g, pc + Vector3(0, 0, 0.004), Vector3(0.018, 0.018, 0.008), gc.lightened(0.1), {"lat": 3, "lon": 8})
	# the painted sky on the ceiling: three discs, deep sky to a pale middle, under a gilt rim
	var sc := Vector3(SKY_ROSE.x, H - 0.25, SKY_ROSE.z)
	var down := Basis(Vector3.RIGHT, PI)   # (its own up is the world's down: the lathe's top faces the floor)
	var sky := DD._st(kd, "paint")
	DD._lathe(sky, [[0.8, 0.0], [0.8, 0.012], [0.0, 0.012]], sc, 36, Color("#8db8e0"), down)
	DD._lathe(sky, [[0.56, 0.008], [0.56, 0.0155], [0.0, 0.0155]], sc, 32, Color("#b4d2ee"), down)
	DD._lathe(sky, [[0.3, 0.012], [0.3, 0.019], [0.0, 0.019]], sc, 24, Color("#e6eff6"), down)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1313
	for i in 6:   # clouds: each a few flattened puffs
		var a := TAU * (i + 0.3) / 6.0 + rng.randf_range(-0.2, 0.2)
		var rr := rng.randf_range(0.4, 0.6)
		var cc := sc + Vector3(cos(a) * rr, -0.016, sin(a) * rr)
		var along := Vector3(-sin(a), 0, cos(a))
		for p in 3:
			var o := along * (p - 1) * rng.randf_range(0.07, 0.1) + Vector3(cos(a), 0, sin(a)) * rng.randf_range(-0.03, 0.03)
			var sz := Vector3(rng.randf_range(0.11, 0.15), 0.02 if p != 1 else 0.028, rng.randf_range(0.065, 0.085))
			DD._blob(sky, cc + o, sz, Color(0.99, 0.99, 1.0) if p == 1 else Color(0.95, 0.96, 0.99), {"lat": 3, "lon": 9}, Basis(Vector3.UP, -a))
	DD._ring(g, sc + Vector3(0, -0.01, 0), Vector3.RIGHT, Vector3.BACK, 0.81, 0.016, gc, 40, 4)
	for j in 32:
		var a := TAU * (j + 0.5) / 32.0
		var dir := Vector3(cos(a), 0, sin(a))
		var ln := 0.36 if j % 2 == 0 else 0.2
		DD._point(g, sc + dir * 0.84 + Vector3(0, -0.003, 0), dir.cross(Vector3.UP) * (0.03 if j % 2 == 0 else 0.02), Vector3(0, 0.003, 0), sc + dir * (0.84 + ln) + Vector3(0, -0.003, 0), gc, 4, gc.lightened(0.2))
	# the star of light, hung under the sky on a gilt rod (Ted, Dec 8: it looked tiny against the big sun round it):
	# well over twice its old size, twinkling as the chapel's does
	var sy := -0.42
	DK.tube(g, [sc + Vector3(0, -0.015, 0), sc + Vector3(0, sy + 0.12, 0)], 0.009, gc, 6)
	DD._ring(g, sc + Vector3(0, -0.02, 0), Vector3.RIGHT, Vector3.BACK, 0.05, 0.012, gc, 16, 4)
	CD._starburst(DD._st(kd, "ch_star"), sc + Vector3(0, sy, 0), 0.26, Color(1.0, 0.93, 0.74), Basis(Vector3.UP, 0.3), true)
	# gilt brackets under the high shelves' uprights
	var bays := 5
	var foot: float = HIGH_SHELF[3] - 0.016
	var zw := HIGH_BACK + 0.004
	for i in bays + 1:
		var x := lerpf(HIGH_SHELF[0], float(HIGH_SHELF[1]) - 0.05, float(i) / bays) + 0.025
		var r := 0.2
		var pts := []
		var radii := []
		for s in 9:
			var a := lerpf(PI, PI * 0.5, s / 8.0)
			pts.append(Vector3(x, foot - r + sin(a) * r, zw + r + cos(a) * r))
			radii.append(lerpf(0.011, 0.008, s / 8.0))
		DD._sweep(g, pts, radii, 6, gc)
		DD._blob(g, pts[0] + Vector3(0, -0.012, 0.006), Vector3(0.016, 0.016, 0.016), gc.lightened(0.1), {"lat": 3, "lon": 8})
		DD._box(g, Vector3(x, foot - r * 0.5, zw + 0.004), Vector3(0.03, r + 0.02, 0.008), gc.darkened(0.08))


# ---------------------------------------------------------------- heaven, outside

# On the name board, either side of the words: a gilt halo round a star, between two feathered wings.
static func _outside_heaven(kd: Dictionary) -> void:
	var g := DD._st(kd, "gilt")
	var gc := Color(0.9, 0.73, 0.38)
	var z := D * 0.5 + 0.14
	for sx: float in [-1.0, 1.0]:
		var c := Vector3(sx * 3.6, 3.68, z)
		DD._ring(g, c + Vector3(0, 0, 0.018), Vector3.RIGHT, Vector3.UP, 0.075, 0.011, gc, 24, 5)
		CD._starburst(g, c + Vector3(0, 0, 0.012), 0.05, gc.lightened(0.15), Basis(Vector3.BACK, PI * 0.25))
		for wx: float in [-1.0, 1.0]:
			_wing(g, c + Vector3(wx * 0.085, -0.05, 0.0), wx, 0.25, Vector3.RIGHT, Vector3.UP, Vector3.BACK, gc, false, false)


# Pendant lamps: an ivory enamel shade on a cord, a gilt ring round its rim, a bulb under it.
static func _ring(c: Vector3, r: float) -> Array:
	var out := []
	for i in 21:
		var a := TAU * i / 20.0
		out.append(c + Vector3(cos(a) * r, 0, sin(a) * r))
	return out


static func _lamps(k: Dictionary) -> void:
	var gloss := K.s(k, "gloss")
	for at: Vector3 in [Vector3(STANDS[0].x, 3.45, SKY_ROSE.z), Vector3(STANDS[1].x, 3.45, SKY_ROSE.z), Vector3(-0.1, 3.45, -2.3), Vector3(3.2, 3.45, 0.8)]:
		DK.tube(K.s(k, "iron"), [at, Vector3(at.x, H - 0.25, at.z)], 0.006, Color(0.1, 0.1, 0.1), 5)
		K.shade(gloss, at, 0.04, 0.23, 0.26, Color(0.93, 0.9, 0.82), Color(0.99, 0.97, 0.92))
		P.tube(K.s(k, "gilt"), _ring(at + Vector3(0, -0.262, 0), 0.232), 0.008, GOLD, 5)
		P.blob(K.s(k, "bulb"), at + Vector3(0, -0.26, 0), Vector3(0.045, 0.06, 0.045), Color(1, 0.9, 0.7))


# Outside: gutters and downpipes, gooseneck lamps over the name board, a meter box, a lamp over the back door.
static func _outside(k: Dictionary, look: int) -> void:
	var steel := K.s(k, "steel")
	var hw := W * 0.5
	var hd := D * 0.5
	var ey := H + EAVE - 0.35 * PITCH - 0.06
	var gc := Color(0.55, 0.57, 0.58)
	for sx: float in [-1.0, 1.0]:
		var gx := sx * (hw + 0.42)
		P.into(steel, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(gx, ey, 0)), func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.0, -hd - 0.3, gc], [0.075, -hd - 0.3], [0.075, hd - T - 0.01], [0.0, hd - T - 0.01]], Vector3.ZERO, 10, Vector2(1.0, 1.0)))
		DK.tube(steel, [Vector3(gx, ey, -hd + 0.3), Vector3(gx, ey - 0.25, -hd + 0.3), Vector3(sx * (hw + 0.13), ey - 0.6, -hd + 0.3), Vector3(sx * (hw + 0.13), 0.25, -hd + 0.3), Vector3(sx * (hw + 0.3), 0.05, -hd + 0.3)], 0.045, gc, 10)
		for y: float in [1.0, 2.4, 3.6]:
			P.hbox(steel, Vector3(sx * (hw + 0.06), y, -hd + 0.3), Vector3(0.12, 0.04, 0.1), gc.darkened(0.3))
	# goosenecks over the board
	var iron := K.s(k, "iron")
	var gloss := K.s(k, "gloss")
	for x: float in [-3.0, 0.0, 3.0]:
		var base := Vector3(x, 4.17, hd + 0.17)
		P.hbox(iron, base, Vector3(0.1, 0.12, 0.02), Color(0.12, 0.2, 0.16))
		DK.tube(iron, [base, base + Vector3(0, 0.12, 0.1), base + Vector3(0, 0.08, 0.36), base + Vector3(0, -0.02, 0.44)], 0.014, Color(0.12, 0.2, 0.16), 6)
		P.into(gloss, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(28.0)), base + Vector3(0, -0.04, 0.46)), func(t: SurfaceTool) -> void:
			K.shade(t, Vector3.ZERO, 0.03, 0.14, 0.13, Color(0.12, 0.2, 0.16), Color(0.95, 0.94, 0.88)))
	# a meter box on the right wall
	P.hbox(gloss, Vector3(hw + 0.07, 1.5, 1.6), Vector3(0.12, 0.5, 0.36), Color(0.6, 0.62, 0.6))
	P.lathe(K.s(k, "glass"), [[0.0, 0.0, Color.WHITE], [0.08, 0.0], [0.08, 0.04], [0.0, 0.06]], Vector3(hw + 0.13, 1.55, 1.6), 12)
	DK.tube(steel, [Vector3(hw + 0.07, 1.25, 1.6), Vector3(hw + 0.1, 1.1, 1.6), Vector3(hw + 0.1, 0.0, 1.6)], 0.02, Color(0.3, 0.3, 0.3), 6)
	# a caged bulkhead lamp over the back door (Ted's note 20068: the old one read as a black box with a white circle)
	_bulkhead(k, Vector3(BACK_DOOR[0], 3.02, -hd - 0.002))


# A caged bulkhead lamp on the back wall, its back on the wall at `at`, looking out (-z): an oval cast-iron body with
# a moulded bezel and two fixing lugs, a white reflector, a warm bulb in a brass holder, a dome of ribbed glass
# (concentric ribs, frosted, "frost") and a cast cage over it (a spine and three bars, each end in the bezel), the
# conduit up the wall into the eaves' shadow. Built in its own frame: x along the wall, y out of it, z up.
static func _bulkhead(k: Dictionary, at: Vector3) -> void:
	var xf := Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), at)
	var ci := Color(0.13, 0.13, 0.14)
	var sq := Vector2(1.0, 0.72)   # (oval: 0.31 m across, 0.22 tall)
	var R := 0.155
	var gw := 0.046                # where the glass sits in the bezel
	var gr := 0.118
	var gh := 0.07                 # the dome's height off its seat
	P.into(K.s(k, "iron"), xf, func(t: SurfaceTool) -> void:
		# the body: back on the wall, a rounded side, the bezel stepping in, the reflector's face inside the glass
		P.lathe(t, [[0.0, 0.0, ci], [R, 0.0], [R + 0.006, 0.012], [R + 0.002, 0.03], [R - 0.008, 0.036, ci.lightened(0.06)],
				[R - 0.012, gw], [gr + 0.006, gw + 0.004], [gr, gw, Color(0.9, 0.88, 0.82)], [0.0, gw - 0.002]], Vector3.ZERO, 28, sq)
		# fixing lugs either side, a bolt in each
		for sx: float in [-1.0, 1.0]:
			P.hbox(t, Vector3(sx * (R + 0.03), 0.009, 0.0), Vector3(0.05, 0.018, 0.045), ci.darkened(0.05))
			P.lathe(t, [[0.0, 0.0, ci.lightened(0.08)], [0.011, 0.0], [0.011, 0.006], [0.0, 0.009]], Vector3(sx * (R + 0.036), 0.018, 0.0), 6)
		# the cage: a spine up the dome and three bars across it, a few mm off the glass, every end in the bezel
		var dome := func(u: float, v: float) -> float:   # (height of the cage line over the seat at (u, v))
			return gw + (gh + 0.009) * sqrt(maxf(0.0, 1.0 - pow(u / (gr + 0.004), 2.0) - pow(v / ((gr + 0.004) * sq.y), 2.0)))
		var lines := [[Vector2(0.0, -1.0), Vector2(0.0, 1.0)]]
		for v: float in [-0.5, 0.0, 0.5]:
			var ue := sqrt(1.0 - v * v)
			lines.append([Vector2(-ue, v), Vector2(ue, v)])
		for ln: Array in lines:
			var pts := []
			for i in 13:
				var q: Vector2 = (ln[0] as Vector2).lerp(ln[1], i / 12.0) * 0.95   # (short of the rim: it drops sheer there)
				var u := q.x * (gr + 0.004)
				var v := q.y * (gr + 0.004) * sq.y
				pts.append(Vector3(u, dome.call(u, v), v))
			# (each end runs on out into the bezel's lip)
			for e: int in [12, 0]:   # (the far end first: pushing the near one shifts the list)
				var p0: Vector3 = pts[e]
				var p1 := Vector3(p0.x * 1.12, gw + 0.002, p0.z * 1.12)
				if e == 0:
					pts.push_front(p1)
				else:
					pts.append(p1)
			DK.tube(t, pts, 0.0055, ci.lightened(0.04), 6)
		# the conduit out of the body's top, up the wall, turning into it under the eaves
		DK.tube(t, [Vector3(0.0, 0.016, R * sq.y - 0.01), Vector3(0.0, 0.016, R * sq.y + 0.06), Vector3(0.0, 0.016, 0.62), Vector3(0.0, -0.03, 0.66)], 0.011, ci, 8))
	# the bulb in its holder, standing out of the reflector
	P.into(K.s(k, "brass"), xf, func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, gw - 0.004, Color(0.75, 0.6, 0.32)], [0.017, gw - 0.004], [0.017, gw + 0.012], [0.012, gw + 0.016], [0.0, gw + 0.017]], Vector3.ZERO, 10))
	P.into(K.s(k, "bulb"), xf, func(t: SurfaceTool) -> void:
		P.blob(t, Vector3(0.0, gw + 0.012, 0.0), Vector3(0.03, 0.026, 0.03), Color(1.0, 0.9, 0.7)))
	# the ribbed glass: a half-oval dome in rings, every other ring standing proud (its own shading group: crisp ribs)
	var prof := []
	var n := 9
	for i in n + 1:
		var ph := PI * 0.5 * i / n
		var bump := 1.04 if i % 2 == 1 else 1.0
		var row := [gr * cos(ph) * (bump if i < n else 1.0), gw + gh * sin(ph) * (bump if i < n else 1.0)]
		if i < n:
			row.append(Color.WHITE if i % 2 == 0 else Color(0.97, 0.97, 0.97))
		prof.append(row)
	prof[n][0] = 0.0
	P.into(K.s(k, "frost"), xf, func(t: SurfaceTool) -> void:
		P.lathe(t, prof, Vector3.ZERO, 28, sq))


# Every window drawn open: [the middle of its clear opening on the sill, out] (building space), for the escape test.
static func open_windows(_look: int) -> Array:
	return K.open_list(W, D, WINDOWS)
