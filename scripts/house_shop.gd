# The corner shop (hollow_buildings.gd kind "shop"), its detail pass (Ted, Dec 6, note 42: "full detail TLC... ceiling,
# roof, floor tiles..."). The same 10 x 8 m plan, the open front bay and the back door as before; the right-hand
# doorway is gone (his word). Outside: worn stucco on a brick base, a stepped false front over the cornice that carries
# the name board (the map's "sign": the white panel's words), a low corrugated-tin roof behind it (note 25), gutters and
# downpipes, the striped awning with a scalloped edge, a roll-down steel shutter over the bay (its drum, rails and
# floor locks inside), the back door propped wide open on a brick. Every window is glazed; the left and front ones stand
# wide open (an angel can climb out of either), the right one is shut.
# Inside, laid out to Ted's floor plan (Dec 7) and a little angelic (white, gold and sky blue; the demon store is the
# other kind): tall shelves behind the clerk and down the whole left wall with low ones under its window; the checkout
# across the back with a new register (keys and drawer to the clerk, the amount shown both ways); low shelves facing the
# checkout; four tiered display stands in a block; low shelves under the right window, then produce bins with the dial
# scale in the last bin's place; baskets either side of the bay (picked up going in, dropped going out); pictures by
# the doors and over the shelving; pendant lamps. Every shelf is its own to stand props on.
extends RefCounted

const K = preload("res://scripts/house_kit.gd")
const MS = preload("res://scripts/music_store.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")

const W := 10.0
const D := 8.0
const H := 4.3
const T := 0.25
const FLOOR := 0.15
const WALL := ["#7e8fb0", "#e9d3a0", "#d98a7a", "#8cc0a0"]
const AWN := ["#2f9a7e", "#c8443a", "#3a68b8", "#8a4fb0"]
const TILES := [["#ece8de", 0.16], ["#e8dfc8", 0.42], ["#eeeae2", 0.3], ["#e4e0d2", 0.2]]   # [colour, how dark the other tile is]
const CREAM := Color(0.95, 0.93, 0.87)
const SIGN_DEFAULT := "Corner Shop"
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
const WALL_IN := 0.06            # fixtures stand this far in from a wall's inner face (clear of the linings)
const BACK_SHELF := [-4.24, 1.0, 0.34]    # tall shelving behind the clerk: x from, to, depth
const SIDE_SHELF := 0.4                   # the side walls' shelving depth
const CHECKOUT := [-3.3, 0.6, -2.4, -1.8]  # x0, x1, z0, z1 (the clerk stands behind it, at -z)
const COUNTER_TOP := 0.98
const REGISTER := Vector3(-2.75, 0.0, -2.1)
const SHOWCASE := [-2.2, 1.6, -0.8, -0.42]  # the low shelves facing the checkout: x0, x1, z (its shelf side), z (its back)
const STANDS := [Vector2(-1.55, 0.7), Vector2(0.95, 0.7), Vector2(-1.55, 2.25), Vector2(0.95, 2.25)]   # 1, 2 / 3, 4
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
	b.shell(MS.PAINT, W - T * 2.0, D - T * 2.0, 1.05, 1.11, K.bands(op, 0.12, dk, -1, DK, 4), trim, trim, null, false, 0.05, false)
	b.shell(MS.PAINT, W - T * 2.0 + 0.05, D - T * 2.0 + 0.05, FLOOR - 0.01, FLOOR + 0.15, K.bands(op, 0.14, dk, -1, DK, 5), Color(WALL[look]).darkened(0.35), trim, null, false, 0.065, false)
	b.shell(MS.PAINT, W - T * 2.0 + 0.04, D - T * 2.0 + 0.04, H - 0.42, H - 0.252, {}, trim, trim, null, false, 0.07, false)
	var hw2 := hw - T - WALL_IN   # (where a fixture's back stands)
	var hd2 := hd - T - WALL_IN
	# tall shelving behind the clerk: just shelves, shallow
	_shelving(b, true, BACK_SHELF[0], BACK_SHELF[1], -hd2, -hd2 + BACK_SHELF[2], 2.36, [0.3, 0.72, 1.14, 1.56, 1.98], 4)
	# the left wall, all of it: tall either side of the window, low under it, the bay's corner kept for the baskets
	var lw: Array = WINDOWS[1]
	var wz0: float = lw[1] - lw[2] * 0.5 - 0.09
	var wz1: float = lw[1] + lw[2] * 0.5 + 0.09
	_shelving(b, false, -hd2, wz0, -hw2, -hw2 + SIDE_SHELF, 2.4, [0.32, 0.74, 1.16, 1.58, 2.0], 3)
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
# way), a top at `top`, shelves at `rows`, `bays` bays between painted uprights. A beadboard back in sky blue, ivory
# shelves with gilt lips, a plinth and a capping. `free`: it stands in the room (its back collides, as cover).
static func _shelving(b, along_x: bool, a0: float, a1: float, back: float, face: float, top: float, rows: Array, bays: int, island := false) -> void:
	var HB = load("res://scripts/hollow_buildings.gd")
	var dv := signf(face - back)
	var at := func(u: float, y: float, v: float) -> Vector3:
		return Vector3(u, y, v) if along_x else Vector3(v, y, u)
	var bx := func(m: int, u0: float, u1: float, y0: float, y1: float, v0: float, v1: float, col: Color, collide := true) -> void:
		b.ab(m, at.call(u0, y0, back + dv * v0), at.call(u1, y1, back + dv * v1), col, collide)
	var dep := absf(face - back)
	# (every face kept 4 mm or more from any other facing the same way: the flicker check's 3 mm)
	bx.call(K.BEAD, a0 + 0.03, a1 - 0.03, FLOOR + 0.1, top - 0.01, 0.0, 0.02, SKY, island)
	if island:   # the back seen from the room: beadboard on that side too
		bx.call(K.BEAD, a0 + 0.03, a1 - 0.03, FLOOR + 0.1, top - 0.01, -0.006, 0.0, SKY.darkened(0.04), false)
	for i in bays + 1:
		var u := lerpf(a0, a1 - 0.05, float(i) / bays)
		bx.call(MS.PAINT_CLEAN, u, u + 0.05, FLOOR, top, 0.008, dep, IVORY.darkened(0.04))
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


# A tiered display stand: three white steps, each edged in gilt (every step a place for a prop).
static func _stand(b, c: Vector2) -> void:
	var HB = load("res://scripts/hollow_buildings.gd")
	var tiers := [[STAND.x, STAND.y, 0.5], [STAND.x - 0.34, STAND.y - 0.24, 0.78], [STAND.x - 0.66, STAND.y - 0.46, 1.02]]
	var y0 := FLOOR + 0.08
	b.ab(HB.TIMBER, Vector3(c.x - STAND.x * 0.5 + 0.05, FLOOR, c.y - STAND.y * 0.5 + 0.05), Vector3(c.x + STAND.x * 0.5 - 0.05, y0, c.y + STAND.y * 0.5 - 0.05), IVORY.darkened(0.3), false)
	for t: Array in tiers:
		var hx: float = t[0] * 0.5
		var hz: float = t[1] * 0.5
		var top: float = t[2]
		b.ab(MS.PAINT_CLEAN, Vector3(c.x - hx, y0, c.y - hz), Vector3(c.x + hx, top, c.y + hz), IVORY)
		b.ab(MS.PAINT_CLEAN, Vector3(c.x - hx - 0.008, top - 0.032, c.y - hz - 0.008), Vector3(c.x + hx + 0.008, top - 0.008, c.y + hz + 0.008), GOLD, false)
		y0 = top - 0.02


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
static var _signs := {}


static func dress(root: Node3D, look: int, sign = null) -> void:
	look = clampi(look, 0, 3)
	if not _cache.has(look):
		var k := {}
		var frame := CREAM
		for w: Array in WINDOWS:
			K.window(k, W, D, w, frame, Vector2i(2, 4))
		_awning(k, look)
		_shutter(k)
		DK.draw(k, back_door(look))
		_register(k)
		_scale(k)
		_bell(k)
		for bk: Vector2 in BASKETS:
			_baskets(k, look, Vector3(bk.x, FLOOR, bk.y))
		_lamps(k)
		_outside(k, look)
		var hw := W * 0.5
		var hd := D * 0.5
		var gilt := GOLD.lightened(0.1)
		# pictures: by the back door, by the bay, over the shelving and the bins
		K.picture(k, Vector3(4.12, 1.95, -hd + T + 0.06), Vector3.BACK, 0.42, 0.62, 4, gilt)
		K.picture(k, Vector3(1.9, 1.95, hd - T - 0.06), Vector3.FORWARD, 0.46, 0.62, 0, gilt)
		K.picture(k, Vector3(-3.0, 3.15, -hd + T + 0.06), Vector3.BACK, 0.8, 0.55, 7, gilt)
		K.picture(k, Vector3(0.3, 3.15, -hd + T + 0.06), Vector3.BACK, 0.6, 0.6, 2, gilt)
		K.picture(k, Vector3(-hw + T + 0.06, 3.1, -2.2), Vector3.RIGHT, 0.9, 0.6, 3, gilt)
		K.picture(k, Vector3(-hw + T + 0.06, 3.1, 1.9), Vector3.RIGHT, 0.9, 0.6, 5, gilt)
		K.picture(k, Vector3(hw - T - 0.06, 1.75, 0.75), Vector3.LEFT, 1.0, 0.65, 6, gilt)
		_cache[look] = K.commit(k)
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
		P.tube(iron, [Vector3(x, 2.45, hd + 0.02), Vector3(x, 2.65, hd + out * 0.55), Vector3(x, lo - 0.03, hd + out - 0.02)], 0.016, Color(0.14, 0.14, 0.15), 6)
		P.hbox(iron, Vector3(x, 2.45, hd + 0.015), Vector3(0.08, 0.12, 0.02), Color(0.14, 0.14, 0.15))
	# the roller bar the cloth winds on, in its bracket under the board
	P.tube(iron, [Vector3(x0, hi + 0.04, hd + 0.06), Vector3(x0 + 6.0, hi + 0.04, hd + 0.06)], 0.035, Color(0.3, 0.3, 0.31), 10)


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
		P.tube(steel, [Vector3(x - 0.08, BAY[2] - 0.27, z + 0.03), Vector3(x - 0.08, BAY[2] - 0.33, z + 0.05), Vector3(x + 0.08, BAY[2] - 0.33, z + 0.05), Vector3(x + 0.08, BAY[2] - 0.27, z + 0.03)], 0.008, Color(0.2, 0.2, 0.21), 6)
	# the drum's end plates and their bolts
	for x: float in [x0 - 0.13, x1 + 0.13]:
		P.hbox(steel, Vector3(x, BAY[2] + 0.24, hd - T - 0.19), Vector3(0.012, 0.46, 0.31), Color(0.38, 0.4, 0.42))
		for o: Vector2 in [Vector2(0.15, 0.1), Vector2(-0.15, 0.1), Vector2(0.15, -0.1), Vector2(-0.15, -0.1)]:
			P.hbox(steel, Vector3(x + signf(x) * 0.008, BAY[2] + 0.24 + o.y * 1.6, hd - T - 0.19 + o.x * 0.8), Vector3(0.01, 0.02, 0.02), Color(0.25, 0.25, 0.26))
	# floor staples for the padlocks
	for x: float in [x0 + 0.5, x1 - 0.5]:
		P.tube(steel, [Vector3(x - 0.05, FLOOR, z), Vector3(x - 0.05, FLOOR + 0.06, z), Vector3(x + 0.05, FLOOR + 0.06, z), Vector3(x + 0.05, FLOOR, z)], 0.008, Color(0.25, 0.25, 0.26), 6)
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
# stands at -z, the customer at +z. White enamel and gilt, a little angelic:
#   - the cash drawer at the bottom, its front and pull to the clerk;
#   - the key bed over it, tipped up toward the clerk, rows of round keys standing square to it;
#   - the amount tower behind the keys, its tally flags showing in a window on each face (the customer's bigger);
#   - a gilt halo with two small wings on top;
#   - the crank on the clerk's right (-x), the key lock beside the drawer pull.
static func _register(k: Dictionary) -> void:
	var gilt := K.s(k, "gilt")
	var gloss := K.s(k, "gloss")
	var at := Vector3(REGISTER.x, COUNTER_TOP + 0.004, REGISTER.z)
	var en := Color(0.95, 0.93, 0.88)
	var gc := Color(0.86, 0.68, 0.34)
	# the drawer box, a gilt band round its top, the drawer front and pull facing the clerk
	P.sb(gloss, at + Vector3(0, 0.06, 0), Vector3(0.46, 0.12, 0.48), 0.012, en)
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
	# the amount tower behind the keys, a window of flags on each face
	var tw := at + Vector3(0, 0.34, 0.15)
	P.sb(gloss, tw, Vector3(0.44, 0.26, 0.17), 0.01, en)
	for f: float in [1.0, -1.0]:   # (+z the customer's, -z the clerk's)
		var wz := tw.z + f * 0.087
		var ww := 0.32 if f > 0.0 else 0.22
		P.hbox(gilt, Vector3(tw.x, tw.y + 0.02, wz), Vector3(ww + 0.03, 0.12, 0.004), gc)
		P.hbox(gloss, Vector3(tw.x, tw.y + 0.02, wz + f * 0.003), Vector3(ww, 0.09, 0.003), Color(0.1, 0.1, 0.12))
		for i in 3:
			var fx := tw.x + (i - 1) * ww * 0.3
			P.hbox(gloss, Vector3(fx, tw.y + 0.02, wz + f * 0.006), Vector3(ww * 0.22, 0.062, 0.003), Color(0.97, 0.96, 0.92))
			P.hbox(gloss, Vector3(fx, tw.y + 0.02, wz + f * 0.0085), Vector3(ww * 0.05, 0.038, 0.002), Color(0.15, 0.15, 0.18))
	P.hbox(gilt, tw + Vector3(0, 0.137, 0), Vector3(0.45, 0.016, 0.18), gc)
	# the crest: a gilt halo standing on a little plinth, a wing either side
	var crest := tw + Vector3(0, 0.15, 0)
	P.hbox(gilt, crest + Vector3(0, 0.02, 0), Vector3(0.1, 0.04, 0.05), gc)
	var hc := crest + Vector3(0, 0.12, 0)
	var ring := []
	for i in 17:
		var a := TAU * i / 16.0
		ring.append(hc + Vector3(cos(a) * 0.065, sin(a) * 0.065, 0))
	P.tube(gilt, ring, 0.009, gc.lightened(0.1), 6)
	for sx: float in [-1.0, 1.0]:
		for f in 3:
			var ang := deg_to_rad(10.0 + f * 22.0)
			var ln := 0.13 - f * 0.025
			var root := crest + Vector3(sx * 0.05, 0.05, 0)
			var mid := root + Vector3(sx * cos(ang), sin(ang), 0) * ln * 0.5
			P.hbox(gilt, mid, Vector3(ln, 0.026, 0.008), gc, Basis(Vector3.BACK, sx * ang))
	# the crank on the clerk's right (-x)
	var cr := at + Vector3(-0.24, 0.07, -0.02)
	P.tube(gilt, [cr, cr + Vector3(-0.04, 0, 0), cr + Vector3(-0.04, 0.09, -0.05)], 0.008, gc.darkened(0.1), 6)
	P.lathe(gloss, [[0.0, 0.0, en], [0.013, 0.0], [0.013, 0.05], [0.0, 0.06]], cr + Vector3(-0.04, 0.09, -0.05), 8)


# A gilt service bell at the checkout's open end.
static func _bell(k: Dictionary) -> void:
	var at := Vector3(CHECKOUT[1] - 0.3, COUNTER_TOP + 0.004, -2.0)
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
		P.lathe(t, [[0.0, -0.04, en], [0.14, -0.04], [0.15, -0.02], [0.15, 0.03], [0.13, 0.04, Color(0.98, 0.97, 0.93)], [0.0, 0.04]], Vector3.ZERO, 24))
	for i in 12:   # (the ticks and the needle, on the face)
		var a := TAU * i / 12.0
		P.hbox(gloss, face + fb * Vector3(cos(a) * 0.11, sin(a) * 0.11, 0.042), Vector3(0.006, 0.02, 0.003), Color(0.1, 0.1, 0.1), fb * Basis(Vector3.BACK, a + PI * 0.5))
	P.hbox(gloss, face + fb * Vector3(0.03, 0.03, 0.046), Vector3(0.006, 0.1, 0.003), Color(0.8, 0.1, 0.08), fb * Basis(Vector3.BACK, -0.75))
	# the pan
	P.lathe(steel, [[0.0, 0.48, Color(0.75, 0.76, 0.78)], [0.2, 0.5], [0.24, 0.56], [0.23, 0.565], [0.19, 0.51], [0.0, 0.495]], at, 24, Vector2(1.0, 0.8))
	P.tube(steel, [at + Vector3(0, 0.45, 0), at + Vector3(0, 0.495, 0)], 0.015, Color(0.6, 0.6, 0.62), 8)


# A stack of shopping baskets by the bay (one each side): tapered plastic baskets nested together, two wire handles each (folded flat
# down the sides, the top one's stood up).
static func _baskets(k: Dictionary, look: int, base: Vector3) -> void:
	var gloss := K.s(k, "gloss")
	var steel := K.s(k, "steel")
	var col: Color = [Color("#c8322c"), Color("#2c6fb8"), Color("#2f8a4a"), Color("#d8a020")][look]
	var bw := 0.44
	var bd := 0.32
	var bh := 0.22
	for i in 6:
		var o := base + Vector3(0, i * 0.045, 0)
		var top := bh + i * 0.045
		var taper := 0.03
		# four sides (each its own thin board, leaning out) and a floor
		for sd: Array in [[Vector3(0, 0, 1), bw], [Vector3(0, 0, -1), bw], [Vector3(1, 0, 0), bd], [Vector3(-1, 0, 0), bd]]:
			var n: Vector3 = sd[0]
			var half: float = (bd if absf(n.z) > 0.5 else bw) * 0.5
			var lean := atan2(taper, bh)
			var c := o + n * (half - taper * 0.5) + Vector3.UP * bh * 0.5
			var ax := Vector3.UP.cross(n).normalized()
			P.hbox(gloss, c, Vector3(float(sd[1]) - 0.01, bh, 0.008), col.darkened(0.04 * (i % 2)), Basis(ax, Vector3.UP, n) * Basis(Vector3.RIGHT, lean))
			# the rim, rolled
			P.hbox(gloss, o + n * half + Vector3.UP * (bh - 0.008), Vector3(float(sd[1]) + 0.01, 0.018, 0.018), col.lightened(0.08), Basis(ax, Vector3.UP, n))
		P.hbox(gloss, o + Vector3(0, 0.006, 0), Vector3(bw - 0.06, 0.012, bd - 0.06), col.darkened(0.1))
		# the handles: wire bows pivoting on the long sides
		for sz: float in [-1.0, 1.0]:
			var piv := o + Vector3(0, bh - 0.03, sz * bd * 0.5)
			var up := i == 5
			var pts := []
			for s in 9:
				var a := PI * s / 8.0
				var p := Vector3(-cos(a) * bw * 0.36, sin(a) * 0.17, 0.0)
				if not up:
					p = Vector3(p.x, -p.y * 0.92, sz * (0.012 + p.y * 0.12))   # (folded down the outside)
				else:
					p = Vector3(p.x, p.y, -sz * p.y * 0.25)
				pts.append(piv + p + Vector3(0, 0, sz * 0.012))
			P.tube(steel, pts, 0.004, Color(0.72, 0.73, 0.75), 5)


# Pendant lamps: an ivory enamel shade on a cord, a gilt ring round its rim, a bulb under it.
static func _ring(c: Vector3, r: float) -> Array:
	var out := []
	for i in 21:
		var a := TAU * i / 20.0
		out.append(c + Vector3(cos(a) * r, 0, sin(a) * r))
	return out


static func _lamps(k: Dictionary) -> void:
	var gloss := K.s(k, "gloss")
	for at: Vector3 in [Vector3(-1.55, 3.45, 1.5), Vector3(0.95, 3.45, 1.5), Vector3(-1.4, 3.45, -2.0), Vector3(3.2, 3.45, 0.8)]:
		P.tube(K.s(k, "iron"), [at, Vector3(at.x, H - 0.25, at.z)], 0.006, Color(0.1, 0.1, 0.1), 5)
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
		P.tube(steel, [Vector3(gx, ey, -hd + 0.3), Vector3(gx, ey - 0.25, -hd + 0.3), Vector3(sx * (hw + 0.13), ey - 0.6, -hd + 0.3), Vector3(sx * (hw + 0.13), 0.25, -hd + 0.3), Vector3(sx * (hw + 0.3), 0.05, -hd + 0.3)], 0.045, gc, 10)
		for y: float in [1.0, 2.4, 3.6]:
			P.hbox(steel, Vector3(sx * (hw + 0.06), y, -hd + 0.3), Vector3(0.12, 0.04, 0.1), gc.darkened(0.3))
	# goosenecks over the board
	var iron := K.s(k, "iron")
	var gloss := K.s(k, "gloss")
	for x: float in [-3.0, 0.0, 3.0]:
		var base := Vector3(x, 4.17, hd + 0.17)
		P.hbox(iron, base, Vector3(0.1, 0.12, 0.02), Color(0.12, 0.2, 0.16))
		P.tube(iron, [base, base + Vector3(0, 0.12, 0.1), base + Vector3(0, 0.08, 0.36), base + Vector3(0, -0.02, 0.44)], 0.014, Color(0.12, 0.2, 0.16), 6)
		P.into(gloss, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(28.0)), base + Vector3(0, -0.04, 0.46)), func(t: SurfaceTool) -> void:
			K.shade(t, Vector3.ZERO, 0.03, 0.14, 0.13, Color(0.12, 0.2, 0.16), Color(0.95, 0.94, 0.88)))
	# a meter box on the right wall
	P.hbox(gloss, Vector3(hw + 0.07, 1.5, 1.6), Vector3(0.12, 0.5, 0.36), Color(0.6, 0.62, 0.6))
	P.lathe(K.s(k, "glass"), [[0.0, 0.0, Color.WHITE], [0.08, 0.0], [0.08, 0.04], [0.0, 0.06]], Vector3(hw + 0.13, 1.55, 1.6), 12)
	P.tube(steel, [Vector3(hw + 0.07, 1.25, 1.6), Vector3(hw + 0.1, 1.1, 1.6), Vector3(hw + 0.1, 0.0, 1.6)], 0.02, Color(0.3, 0.3, 0.3), 6)
	# a caged bulkhead lamp over the back door
	var lc := Vector3(BACK_DOOR[0], 3.0, -hd - 0.08)
	P.hbox(iron, lc, Vector3(0.16, 0.22, 0.08), Color(0.15, 0.15, 0.16))
	P.blob(K.s(k, "bulb"), lc + Vector3(0, -0.06, -0.06), Vector3(0.05, 0.05, 0.04), Color(1, 0.9, 0.7))


# Every window drawn open: [the middle of its clear opening on the sill, out] (building space), for the escape test.
static func open_windows(_look: int) -> Array:
	return K.open_list(W, D, WINDOWS)
