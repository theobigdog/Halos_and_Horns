# The demon store (Ted, Dec 6: "Make a demon store with a style to blend the styles of demon den and the walk-in
# structures"). A corner shop a demon would keep, "Sin & Sundries": the music store's size and its kind of
# storefront (pilasters, a fascia with the name, display windows either side of a wide door, a cornice) built in
# the Den's stuff (basalt brick, forged iron, bone, charred timber, embers). Its roof is its own: a mansard of
# banded fish-scale slates with two dormers that glare like eyes, iron cresting and a pair of horns on top. The
# awnings are bat wings. Inside, dark and lit by caged candles and a bubbling cauldron: a counter with a register,
# bare shelves (Ted, Dec 9, S1: the potions are props now, placed by the map), candles and skulls, bins of
# brimstone, a case of cursed trinkets, pitchforks on a rack, three paintings of its own (HouseKit.hang), horns for
# sale over the back shelves (merch_display.gd: velvet board, price tags on sixes). All of it
# is the building (static, not props); the floor is left wide for play. Round the back a downpipe comes down the
# wall and leaves it as a demon's tail, its spade tip the spout over a splash basin (Ted, Dec 9, S12).
#   build(b, look, HB)  what you bump into, drawn with HollowBuildings' Bld (the Den's and the music store's
#                       materials), so collision and the flicker check work as for every walk-in kind.
#   dress(root, look)   the fine work: one cached "Dressing" mesh per look (the Den's PARTS buckets, plus this
#                       file's own DS shader and glass), four OmniLights (no specular, no fog) and the
#                       cauldron's steam (a map_fx effect).
# The doors are DoorKit's (door_kit.gd): a glazed pair at the front, open in against the display floors, with
# this file's iron on their street faces, and a plank back door open flat. Two ways in besides the doors: the
# middle light of the left display window is broken right out (an angel fits: broken_glass.gd "both"), and the
# right-hand casement stands open.
# Colours in the shaders are written as seen and turned to linear at the end (CLAUDE.md). No instance uniforms.
extends RefCounted

const DD = preload("res://scripts/demon_den.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const MS = preload("res://scripts/music_store.gd")
const RM = preload("res://scripts/refined_models.gd")
const DenSkull = preload("res://scripts/den_skull.gd")
const BrokenGlass = preload("res://scripts/broken_glass.gd")
const Graphics = preload("res://scripts/graphics.gd")
const DK = preload("res://scripts/door_kit.gd")
const HK = preload("res://scripts/house_kit.gd")
const DSB = preload("res://scripts/demon_store_brew.gd")   # (the cauldron's paddle, swirl and bubbles, moved by their shaders)
const MX = preload("res://scripts/merch_display.gd")   # (the horns for sale over the back shelves, Ted, Dec 14)

const W := 11.0
const D := 9.0
const H := 4.6          # the walls' top (the cornice sits on it, the mansard on that)
const T := 0.25
const FLOOR := 0.15
const CEIL := 4.26      # the boarded ceiling's underside
const SHOW := 0.66      # the display windows' floors

# Openings. Front: [middle x, width, sill, top]; the sides' "u" runs along z.
const WIN_X := [-3.15, 3.15]
const WIN_W := 3.5
const WIN_B := 0.75
const WIN_T := 3.0
const DOOR_W := 2.0
const DOOR_T := 3.2      # (the opening; the leaves stop at TRANSOM, a fanlight over them)
const TRANSOM := 2.75
const CASE := [1.4, 1.1, 0.7, 2.85]      # the open casement in the right wall: z, width, sill, top
const LEFT := [2.35, 1.0, 1.25, 2.75]    # the leaded window in the left wall
const BACK := [-1.7, 1.7, 2.7]           # the back door: x, width, top
const BROKEN := 1                        # which light of the left display window is broken out

# The fascia, the shop cornice, the main cornice, the mansard (insets from the cornice's foot rectangle).
const FASCIA := [3.2, 3.92]
const CORNICE_TOP := 4.86
const MANSARD := [[0.0, 4.86], [0.1, 5.0], [0.2, 5.3], [0.62, 6.5]]   # [inset, y] up the steep slope
const CURB := 6.5
const DECK := [4.6, 7.6]         # the shallow top: hipped up to a short ridge (inset = the half depth)
const FOOT := Vector2(5.6, 4.6)  # the mansard's foot: half sizes
const DORMERS := [-2.55, 2.55]   # x of the two dormers in the front slope

# Where things stand (holder space, +z the street).
const BEAMS_Z := [-2.4, 0.0, 2.4]
const BEAM_Y := 3.92             # the beams' undersides
const COUNTER := [0.9, 4.2, -2.05, -1.45, 1.0]   # x0, x1, z0, z1, top (and a return back to the wall at x0)
const VITRINE := [-3.25, -1.6, -0.75, 0.15]
const BINS := [1.25, 3.15, 0.35, 1.0]
const CAULDRON := Vector3(-4.1, FLOOR, -3.15)
const LANTERNS := [Vector3(-2.6, 0.0, 0.0), Vector3(2.5, 0.0, -2.4), Vector3(1.4, 0.0, 2.4)]

const PAINT := ["#5c171c", "#20382a", "#3b1f4a", "#1c1a1f"]        # the woodwork: oxblood, bile, bruise, soot
const VELVET := ["#5a0e14", "#1a3a22", "#3a0f4a", "#4a120a"]
const LEATHER := ["#4a241f", "#3a3324", "#3f2436", "#5a2a14"]       # the bat-wing awnings
const SLATES := [["#2f2c31", "#6a2420"], ["#2c2f2b", "#4a5a2a"], ["#2b2934", "#4c2c64"], ["#302d2a", "#7a4418"]]
const STONE := Color("#5d5750")
const GILT := Color(0.86, 0.66, 0.26)
const IRON := DD.IRON
const IRON_PALE := DD.IRON_PALE
const HOT := Color(0.12, 0.1, 0.1, 0.3)    # iron glowing (the Den's PARTS: alpha under 1 = hot)
const BONE := DD.BONE
const WOOD := Color(0.24, 0.15, 0.09)

static var _cache := {}
static var _mats := {}


# ---------------------------------------------------------------- the shell

static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var wall := Color(DD.WALLS[look])
	var paint := Color(PAINT[look])
	var hw := W * 0.5
	var hd := D * 0.5
	var ops := {
		"front": [HB._op(WIN_X[0], WIN_W, WIN_B, WIN_T, "hole"), HB._op(0.0, DOOR_W, FLOOR, DOOR_T, "hole"), HB._op(WIN_X[1], WIN_W, WIN_B, WIN_T, "hole")],
		"right": [HB._op(CASE[0], CASE[1], CASE[2], CASE[3], "arch")],
		"left": [HB._op(LEFT[0], LEFT[1], LEFT[2], LEFT[3], "arch")],
		"back": [HB._op(BACK[0], BACK[1], FLOOR, BACK[2], "hole")],
	}
	# basalt walls, the side windows' arches cut as true round arches (Ted, Dec 9, S5: "some of the archways could be
	# smoothed"), framed in dressed stone by _side_frames (jambs standing on a sill that shows inside as well as out)
	b.true_arch = true
	b.wall(DD.BRICK, 0, hd - T * 0.5, -hw, hw, 0.0, H, T, ops["front"], wall, true)
	b.wall(DD.BRICK, 0, -hd + T * 0.5, -hw, hw, 0.0, H, T, ops["back"], wall, true)
	b.wall(DD.BRICK, 1, hw - T * 0.5, -hd + T, hd - T, 0.0, H, T, ops["right"], wall, true)
	b.wall(DD.BRICK, 1, -hw + T * 0.5, -hd + T, hd - T, 0.0, H, T, ops["left"], wall, true)
	b.true_arch = false
	_side_frames(b, hw - T * 0.5, 1.0, ops["right"])
	_side_frames(b, -hw + T * 0.5, -1.0, ops["left"])
	_shopfront(b, HB, paint)
	_back_door(b, HB, paint)
	# the doors are DoorKit's (Ted, Dec 7, note 2): frames, leaves, hinges and hardware in dress(), what you bump into here
	var doors := _doors(look)
	for dd: Dictionary in doors:
		DK.collide(b, dd)
	# the main cornice: three courses of dressed stone, each further out than the last
	b.shell(DD.TRIM, W + 0.12, D + 0.12, H - 0.15, H + 0.02, {}, STONE.darkened(0.1), STONE, null, false, T + 0.06, false)
	b.shell(DD.TRIM, W + 0.3, D + 0.3, H + 0.02, H + 0.17, {}, STONE, STONE, null, false, T + 0.16, false)
	b.shell(DD.TRIM, W + 0.46, D + 0.46, H + 0.17, CORNICE_TOP, {}, STONE.lightened(0.06), STONE, null, false, T + 0.25, false)
	# the floor is dress()'s (its own tiles); this is what you stand on
	b.solid(Vector3(-hw + T, 0.0, -hd + T), Vector3(hw - T, FLOOR, hd - T))
	# the front step runs right back to the threshold stone (Ted, Dec 9, S13: there was an ankle-breaking gap of grass
	# between them, the step starting 11 cm out from the wall; it runs in between the pilasters' feet now)
	b.ab(HB.PAVED, Vector3(-1.25, 0.0, hd + 0.03), Vector3(1.25, 0.1, hd + 0.69), Color("#6a645c"))
	# the display windows' floors: velvet over a timber nosing
	var vel := Color(VELVET[look])
	for side: float in [-1.0, 1.0]:
		var x0 := 1.1 if side > 0.0 else -hw + T
		var x1 := hw - T if side > 0.0 else -1.1
		b.ab(MS.VELVET, Vector3(x0, FLOOR, 3.22), Vector3(x1, SHOW, hd - T), vel)
		b.ab(HB.TIMBER, Vector3(x0 + 0.012 if side < 0.0 else x0 - 0.03, SHOW - 0.1, 3.18), Vector3(x1 + 0.03 if side < 0.0 else x1 - 0.012, SHOW + 0.009, 3.26), paint.darkened(0.35), false)
		b.ab(HB.TIMBER, Vector3(x1 - 0.025, SHOW - 0.1, 3.262) if side < 0.0 else Vector3(x0 - 0.035, SHOW - 0.1, 3.262), Vector3(x1 + 0.025, SHOW + 0.0085, hd - T - 0.01) if side < 0.0 else Vector3(x0 + 0.015, SHOW + 0.0085, hd - T - 0.01), paint.darkened(0.35), false)
	# inside: a painted wainscot with a rail, the basalt above it bare; a boarded ceiling
	# (at a door each runs 2 mm into its casing or frame, the rail a little less far than the wainscot: Ted, Dec 7, 5A)
	b.shell(MS.PAINT, W - T * 2.0 + 0.012, D - T * 2.0 + 0.012, FLOOR - 0.02, 1.1, HK.bands(ops, 0.1, doors, -1, DK, 1), paint.darkened(0.15), paint, null, false, 0.03, false)
	b.shell(HB.TIMBER, W - T * 2.0 + 0.04, D - T * 2.0 + 0.04, 1.06, 1.15, HK.bands(ops, 0.14, doors, -1, DK, 2, 0.14), paint.darkened(0.45), paint, null, false, 0.07, false)
	b.ab(HB.PLANKS, Vector3(-hw + T + 0.002, CEIL, -hd + T + 0.002), Vector3(hw - T - 0.002, CEIL + 0.035, hd - T - 0.002), Color("#3a2a22"), false)
	b.solid(Vector3(-hw + T, CEIL + 0.04, -hd + T), Vector3(hw - T, H, hd - T))
	for z: float in BEAMS_Z:   # (the beams are dress()'s: charred, on forged brackets)
		b.solid(Vector3(-hw + T, BEAM_Y, z - 0.11), Vector3(hw - T, CEIL, z + 0.11))
	_counter(b, HB, paint)
	_shelving(b, HB)
	_floor_pieces(b, HB, paint, vel)
	_roof_shapes(b)
	_tail_shapes(b)
	b.lo = b.lo.min(Vector3(-hw - 0.32, 0.0, -hd - 1.7))
	b.hi = b.hi.max(Vector3(hw + 0.32, 8.9, hd + 1.4))


# The storefront: a pilaster at each corner and either side of the door, a fascia carrying the name between the
# corner ones (on consoles), a cornice over it; the display windows' frames, three round-headed lights each
# (glazing bars, a broken one), sills, and the door's lining and fanlight.
static func _shopfront(b, HB, paint: Color) -> void:
	var hd := D * 0.5
	var z0 := hd
	var dark := paint.darkened(0.3)
	# pilasters: a shaft with a sunk panel, a cap; the corner ones run up beside the fascia to its consoles
	for px: Array in [[-5.52, -4.98, true], [-1.45, -0.95, false], [0.95, 1.45, false], [4.98, 5.52, true]]:
		var x0: float = px[0]
		var x1: float = px[1]
		var top: float = FASCIA[0] - 0.1 if not px[2] else FASCIA[1] - 0.012
		b.ab(MS.PAINT, Vector3(x0, 0.66, z0), Vector3(x1, top, z0 + 0.1), paint, false)
		b.ab(MS.PAINT, Vector3(x0 + 0.09, 0.9, z0 + 0.1), Vector3(x1 - 0.09, top - 0.3, z0 + 0.118), dark, false)
		if not px[2]:
			b.ab(MS.PAINT, Vector3(x0 - 0.035, top - 0.012, z0 + 0.02), Vector3(x1 + 0.035, top + 0.08, z0 + 0.15), paint.lightened(0.06), false)
		b.solid(Vector3(x0, 0.66, z0), Vector3(x1, top, z0 + 0.1))
	# the fascia and the cornice over the shopfront (its top is a lead flat the spikes stand on)
	b.ab(MS.PAINT, Vector3(-4.98, FASCIA[0], z0 - 0.02), Vector3(4.98, FASCIA[1], z0 + 0.085), dark, false)
	b.ab(MS.PAINT, Vector3(-4.97, FASCIA[0] - 0.05, z0 + 0.01), Vector3(4.97, FASCIA[0] + 0.02, z0 + 0.12), paint, false)
	b.ab(MS.PAINT, Vector3(-5.62, FASCIA[1], z0 - 0.01), Vector3(5.62, FASCIA[1] + 0.09, z0 + 0.2), paint, false)
	b.ab(MS.PAINT, Vector3(-5.68, FASCIA[1] + 0.09, z0 - 0.015), Vector3(5.68, FASCIA[1] + 0.2, z0 + 0.3), paint.lightened(0.05), false)
	b.ab(HB.IRON, Vector3(-5.72, FASCIA[1] + 0.2, z0 - 0.02), Vector3(5.72, FASCIA[1] + 0.235, z0 + 0.34), Color(0.18, 0.18, 0.2), false)
	b.solid(Vector3(-5.68, FASCIA[0] - 0.05, z0), Vector3(5.68, FASCIA[1] + 0.235, z0 + 0.32))
	# the display windows
	for wx: float in WIN_X:
		var x0: float = wx - WIN_W * 0.5
		var x1: float = wx + WIN_W * 0.5
		# lining through the wall, a stone sill outside, a board inside
		b.ab(MS.PAINT, Vector3(x0, WIN_B, hd - T), Vector3(x0 + 0.035, WIN_T + 0.015, hd), paint, false)
		b.ab(MS.PAINT, Vector3(x1 - 0.035, WIN_B, hd - T), Vector3(x1, WIN_T + 0.015, hd), paint, false)
		b.ab(MS.PAINT, Vector3(x0 + 0.02, WIN_T - 0.035, hd - T - 0.008), Vector3(x1 - 0.02, WIN_T + 0.03, hd + 0.008), paint, false)
		b.ab(DD.TRIM, Vector3(x0 - 0.06, 0.62, hd - 0.13), Vector3(x1 + 0.06, WIN_B + 0.012, hd + 0.16), STONE.lightened(0.04), false)
		b.ab(MS.PAINT, Vector3(x0 - 0.02, WIN_B - 0.04, hd - T - 0.06), Vector3(x1 + 0.02, WIN_B + 0.03, hd - 0.13), paint.darkened(0.2), false)
		# the glazing frame in the wall's middle: rails, outer stiles, two mullions; the round heads between them
		var zm := hd - T * 0.5
		var zf := zm + 0.055
		var zb := zm - 0.055
		b.ab(MS.PAINT, Vector3(x0 + 0.045, WIN_B + 0.02, zb + 0.006), Vector3(x1 - 0.045, WIN_B + 0.07, zf - 0.006), paint, false)
		b.ab(MS.PAINT, Vector3(x0 + 0.045, WIN_T - 0.105, zb + 0.006), Vector3(x1 - 0.045, WIN_T - 0.043, zf - 0.006), paint, false)
		var lights := _lights(wx)
		for i in lights.size():
			var l: Array = lights[i]
			var lx0: float = l[0]
			var lx1: float = l[1]
			if i == 0:
				b.ab(MS.PAINT, Vector3(x0 + 0.035, WIN_B + 0.012, zb), Vector3(lx0, WIN_T - 0.035, zf), paint, false)
			if i < lights.size() - 1:
				b.ab(MS.PAINT, Vector3(lx1, WIN_B + 0.07, zb - 0.01), Vector3(float(lights[i + 1][0]), WIN_T - 0.105, zf + 0.01), paint, false)
				b.solid(Vector3(lx1, WIN_B, zb), Vector3(float(lights[i + 1][0]), WIN_T, zf))
			else:
				b.ab(MS.PAINT, Vector3(lx1, WIN_B + 0.012, zb), Vector3(x1 - 0.035, WIN_T - 0.035, zf), paint, false)
			_spandrels(b, lx0, lx1, WIN_T - 0.105, zb + 0.012, zf - 0.012, paint)
			var broken := wx < 0.0 and i == BROKEN
			if not broken:   # (the glass is dress()'s; this is what stops you)
				b.cbox(Vector3((lx0 + lx1) * 0.5, (WIN_B + WIN_T) * 0.5, zm), Vector3(lx1 - lx0, WIN_T - WIN_B, 0.05))
		b.solid(Vector3(x0, WIN_B, zb), Vector3(x0 + 0.1, WIN_T, zf))
		b.solid(Vector3(x1 - 0.1, WIN_B, zb), Vector3(x1, WIN_T, zf))
		b.solid(Vector3(x0, WIN_T - 0.14, zb), Vector3(x1, WIN_T, zf))
		# a moulded hood over the window
		b.ab(MS.PAINT, Vector3(x0 - 0.1, WIN_T, hd - 0.01), Vector3(x1 + 0.1, WIN_T + 0.07, hd + 0.08), paint.lightened(0.05), false)
	# the door: a stone threshold the frame stands on (the frame, transom, fanlight and leaves are DoorKit's: _doors())
	var dx := DOOR_W * 0.5
	b.ab(DD.TRIM, Vector3(-dx - 0.03, FLOOR - 0.06, hd - T - 0.02), Vector3(dx + 0.03, FLOOR + 0.008, hd + 0.03), STONE.lightened(0.08), false)


# The side windows' dressed-stone frames (Ted, Dec 9, S5): a sill that runs out past the jambs by the same 3 cm at
# each end and stands proud inside too (the wainscot had swallowed the old one indoors), the jambs standing on it,
# and a ring of wedge-shaped arch stones (true voussoirs: their faces are the curve, no corners poking into the
# opening) whose first and last stones sit flat on the jambs. c = the wall's middle, out = which way is outside.
static func _side_frames(b, c: float, out: float, ops: Array) -> void:
	var fw := 0.14
	var lip := 0.012
	var dep := T + 0.1
	for op: Dictionary in ops:
		var u: float = op["u"]
		var r: float = float(op["w"]) * 0.5
		var u0 := u - r
		var u1 := u + r
		var bb: float = op["b"]
		var spring: float = float(op["t"]) - r
		var col := STONE
		# the sill: 10 cm out past the wall's face outside, 8.5 cm in past it inside
		var xo := c + out * (T * 0.5 + 0.1)
		var xi := c - out * (T * 0.5 + 0.085)
		b.ab(DD.TRIM, Vector3(minf(xo, xi), bb - 0.1, u0 - fw - 0.03), Vector3(maxf(xo, xi), bb + 0.012, u1 + fw + 0.03), col.lightened(0.04), false)
		# the jambs, up to the springing
		b.wl(DD.TRIM, 1, c, u0 - fw, u0 + lip, bb, spring, dep, col, false)
		b.wl(DD.TRIM, 1, c, u1 - lip, u1 + fw, bb, spring, dep, col, false)
		# the arch: wedge stones, alternate ones standing 1 cm further out (no two touching faces in one plane)
		var n := maxi(9, roundi(PI * r / 0.11))
		var ri := r - lip
		var ro := r + fw
		for i in n:
			var a0 := PI * i / n
			var a1 := PI * (i + 1) / n
			var hz := dep * 0.5 + 0.01 * (1 + i % 2)
			var P := func(a: float, rad: float, s: float) -> Vector3: return Vector3(c + s * hz, spring + sin(a) * rad, u + cos(a) * rad)
			var am := (a0 + a1) * 0.5
			var radial := Vector3(0, sin(am), cos(am))
			for s: float in [-1.0, 1.0]:
				b.quad(DD.TRIM, P.call(a0, ri, s), P.call(a0, ro, s), P.call(a1, ro, s), P.call(a1, ri, s), Vector3(s, 0, 0), col)
			b.quad(DD.TRIM, P.call(a0, ri, -1.0), P.call(a1, ri, -1.0), P.call(a1, ri, 1.0), P.call(a0, ri, 1.0), -radial, col)
			b.quad(DD.TRIM, P.call(a0, ro, -1.0), P.call(a1, ro, -1.0), P.call(a1, ro, 1.0), P.call(a0, ro, 1.0), radial, col)
			b.quad(DD.TRIM, P.call(a0, ri, -1.0), P.call(a0, ro, -1.0), P.call(a0, ro, 1.0), P.call(a0, ri, 1.0), Vector3(0, -cos(a0), sin(a0)), col)
			b.quad(DD.TRIM, P.call(a1, ri, -1.0), P.call(a1, ro, -1.0), P.call(a1, ro, 1.0), P.call(a1, ri, 1.0), Vector3(0, cos(a1), -sin(a1)), col)


# The three lights of a display window: [x0, x1] each (clear glass between the stiles and mullions).
static func _lights(wx: float) -> Array:
	var x0: float = wx - WIN_W * 0.5 + 0.035 + 0.05
	var x1: float = wx + WIN_W * 0.5 - 0.035 - 0.05
	var mull := 0.1
	var lw := (x1 - x0 - 2.0 * mull) / 3.0
	var out := []
	for i in 3:
		var a := x0 + i * (lw + mull)
		out.append([a, a + lw])
	return out


# The boards that fill a light's top corners round its semicircular head, front and back, and the curved
# underside of the arch between them.
static func _spandrels(b, x0: float, x1: float, top: float, zb: float, zf: float, col: Color) -> void:
	var r := (x1 - x0) * 0.5
	var cx := (x0 + x1) * 0.5
	var spring := top - r
	var n := 9
	for side: float in [-1.0, 1.0]:
		var corner := Vector2(x0 if side < 0.0 else x1, top)
		var arc := []
		for i in n + 1:
			var a := PI * 0.5 + side * -1.0 * (PI * 0.5) * (1.0 - float(i) / n) if side > 0.0 else PI - (PI * 0.5) * float(i) / n
			arc.append(Vector2(cx + r * cos(a), spring + r * sin(a)))
		var pts := [Vector2(corner.x, spring)] + arc
		for f: Array in [[zf, Vector3.BACK], [zb, Vector3.FORWARD]]:
			var z: float = f[0]
			for i in pts.size() - 1:
				var p0: Vector2 = pts[i]
				var p1: Vector2 = pts[i + 1]
				b.tri(MS.PAINT, Vector3(corner.x, corner.y, z), Vector3(p0.x, p0.y, z), Vector3(p1.x, p1.y, z), f[1], col)
		for i in arc.size() - 1:
			var p0: Vector2 = arc[i]
			var p1: Vector2 = arc[i + 1]
			var mid := (p0 + p1) * 0.5
			var nrm := Vector3(cx - mid.x, spring - mid.y, 0.0).normalized()
			b.quad(MS.PAINT, Vector3(p0.x, p0.y, zb), Vector3(p1.x, p1.y, zb), Vector3(p1.x, p1.y, zf), Vector3(p0.x, p0.y, zf), nrm, col)


# The back door: a stone threshold under its heavy frame (which stands proud of both faces, so the threshold runs out
# under it each side), the back step. The frame and the leaf are DoorKit's (_doors()).
static func _back_door(b, HB, paint: Color) -> void:
	var hd := D * 0.5
	var x0: float = BACK[0] - BACK[1] * 0.5
	var x1: float = BACK[0] + BACK[1] * 0.5
	b.ab(DD.TRIM, Vector3(x0 - 0.03, FLOOR - 0.06, -hd - 0.1), Vector3(x1 + 0.03, FLOOR + 0.008, -hd + T + 0.1), STONE.lightened(0.08), false)
	HB._step(b, BACK[0], -hd, 0.0, STONE)   # (nothing: a zero-wide step; the back step is below)
	b.ab(HB.PAVED, Vector3(x0 - 0.2, 0.0, -hd - 0.55), Vector3(x1 + 0.2, 0.1, -hd), Color("#6a645c"))


# The two doors (Ted, Dec 7, note 2: hinges where hinges go, leaves that fit their frames): DoorKit specs, the same
# in build() and dress(). The shop door is a glazed pair under the fanlight, hung on iron straps, swung in as far as
# the display floors' ends let them; the pilasters outside are its casing, inside a deep moulded one takes the
# wainscot and its rail. The back door is ledged and braced boards in a heavy frame (proud of the foundation outside
# and the rail inside), propped right back against the inside of the back wall.
static func _doors(look: int) -> Array:
	var paint := Color(PAINT[look]).srgb_to_linear()   # (the paint shader takes linear colours, as Bld writes them)
	var mats := {"leaf": "ds_dpaint", "frame": "ds_dpaint", "iron": "ds_kiron", "brass": "ds_kiron", "glass": "ds_kglass"}
	var zi := -T * 0.5
	var front := DK.on_wall("front", W, D, 0.0, FLOOR, T)
	front.merge({"side": "front", "u": 0.0, "w": DOOR_W, "h": DOOR_T - FLOOR, "style": "glazed", "leaves": 2, "swing": -1.0,
		"open": -1.0, "transom": TRANSOM - FLOOR, "exterior": true, "sill": false, "casing_in": [0.075, 0.08], "casing_out": [],
		"hinges": "strap", "hardware": "ring", "metal": IRON, "bars": Vector2i(1, 1), "col": paint.darkened(0.2), "frame_col": paint,
		"casing_col": paint.lightened(0.04), "mats": mats,
		"avoid": [[1.06, 5.3, zi - 1.2, zi], [-5.3, -1.06, zi - 1.2, zi]]}, true)   # (the display floors' ends)
	var back := DK.on_wall("back", W, D, BACK[0], FLOOR, T)
	back.merge({"side": "back", "u": BACK[0], "w": BACK[1], "h": float(BACK[2]) - FLOOR, "style": "plank", "leaves": 1, "hinge": 1.0,
		"swing": -1.0, "open": -1.0, "exterior": true, "sill": false, "frame": "heavy", "proud": 0.085, "clear": [0.08, 0.08],
		"metal": IRON, "col": paint.darkened(0.35), "frame_col": paint.darkened(0.45), "mats": mats}, true)
	return [DK.make(front), DK.make(back)]


# The counter: an L of panelled oxblood boards with an obsidian top (dress), a plinth, the return back to the wall.
static func _counter(b, HB, paint: Color) -> void:
	var c: Array = COUNTER
	var x0: float = c[0]
	var x1: float = c[1]
	var z0: float = c[2]
	var z1: float = c[3]
	var top: float = c[4]
	var back := -D * 0.5 + T
	b.ab(MS.PAINT, Vector3(x0, FLOOR, z0), Vector3(x1, top, z1), paint)
	b.ab(MS.PAINT, Vector3(x0, FLOOR, back), Vector3(x0 + 0.6, top, z0), paint)
	b.solid(Vector3(x0 - 0.03, top, back), Vector3(x1 + 0.03, top + 0.06, z1 + 0.04))
	var dark := paint.darkened(0.4)
	# plinth, raised panels and their mouldings on the front and the return's side
	b.ab(HB.TIMBER, Vector3(x0 - 0.02, FLOOR, z1 - 0.06), Vector3(x1 + 0.02, FLOOR + 0.12, z1 + 0.02), dark, false)
	b.ab(HB.TIMBER, Vector3(x0 - 0.012, FLOOR, back + 0.01), Vector3(x0 + 0.03, FLOOR + 0.12, z1 - 0.06 - 0.008), dark, false)
	var n := 5
	var pw := (x1 - x0 - 0.12) / n
	for i in n:
		var a := x0 + 0.06 + i * pw + 0.05
		b.ab(MS.PAINT, Vector3(a, 0.36, z1), Vector3(a + pw - 0.1, top - 0.16, z1 + 0.025), paint.lightened(0.07), false)
		b.ab(MS.PAINT, Vector3(a + 0.05, 0.42, z1 + 0.025), Vector3(a + pw - 0.15, top - 0.22, z1 + 0.04), paint.darkened(0.12), false)
	for i in 3:
		var zz0 := back + 0.08 + i * ((z0 - back - 0.1) / 3.0)
		var zz1 := zz0 + (z0 - back - 0.1) / 3.0 - 0.1
		b.ab(MS.PAINT, Vector3(x0 - 0.025, 0.36, zz0), Vector3(x0, top - 0.16, zz1), paint.lightened(0.07), false)
	# behind it, against the back wall: shelves to the ceiling's height of a man and more
	var sx0 := x0 + 0.65
	var sx1 := W * 0.5 - T
	for y: float in [0.62, 1.22, 1.82, 2.42, 3.02]:
		b.ab(HB.TIMBER, Vector3(sx0 + 0.015, y - 0.045, back + 0.02), Vector3(sx1 - 0.015, y, back + 0.42), WOOD, false)
		b.solid(Vector3(sx0, y - 0.045, back), Vector3(sx1, y, back + 0.42))
	for x: float in [sx0, sx0 + 1.35, sx0 + 2.7, sx1 - 0.08]:
		b.ab(HB.TIMBER, Vector3(x, FLOOR, back + 0.01), Vector3(x + 0.06, 3.1, back + 0.43), WOOD.darkened(0.2), false)
		b.solid(Vector3(x, FLOOR, back), Vector3(x + 0.06, 3.1, back + 0.43))


# The potion shelves on the left wall, the pitchfork rack and polish shelf on the right.
static func _shelving(b, HB) -> void:
	var lx := -W * 0.5 + T
	var z0 := -2.7
	var z1 := 1.3
	for y: float in [0.5, 1.05, 1.6, 2.15, 2.7]:
		b.ab(HB.TIMBER, Vector3(lx + 0.02, y - 0.04, z0 + 0.015), Vector3(lx + 0.42, y, z1 - 0.015), WOOD, false)
		b.solid(Vector3(lx, y - 0.04, z0), Vector3(lx + 0.42, y, z1))
	for i in 5:
		var z := lerpf(z0, z1 - 0.06, i / 4.0)
		b.ab(HB.TIMBER, Vector3(lx + 0.01, FLOOR, z), Vector3(lx + 0.44, 2.95, z + 0.06), WOOD.darkened(0.2), false)
		b.solid(Vector3(lx, FLOOR, z), Vector3(lx + 0.44, 2.95, z + 0.06))
	b.ab(HB.TIMBER, Vector3(lx + 0.03, 2.96, z0 - 0.04), Vector3(lx + 0.48, 3.03, z1 + 0.04), WOOD.darkened(0.1), false)
	b.solid(Vector3(lx, 2.95, z0 - 0.04), Vector3(lx + 0.48, 3.03, z1 + 0.04))
	# the right wall: two rails the pitchforks lean in, a shelf of polish between
	var rx := W * 0.5 - T
	for y: float in [0.42, 1.95]:
		b.ab(HB.TIMBER, Vector3(rx - 0.1, y, -1.5), Vector3(rx - 0.01, y + 0.08, 0.35), WOOD.darkened(0.1), false)
	b.ab(HB.TIMBER, Vector3(rx - 0.3, 1.2, -1.48), Vector3(rx - 0.02, 1.24, 0.33), WOOD, false)
	b.solid(Vector3(rx - 0.3, FLOOR, -1.5), Vector3(rx, 2.3, 0.35))


# On the floor: the trinket case, the brimstone bins, the cauldron; what is in the
# display windows; the side windows' glass and the casement's leaves.
static func _floor_pieces(b, HB, paint: Color, vel: Color) -> void:
	var v: Array = VITRINE
	b.ab(MS.PAINT, Vector3(v[0], FLOOR, v[2]), Vector3(v[1], 0.62, v[3]), paint)
	b.ab(HB.TIMBER, Vector3(float(v[0]) - 0.02, FLOOR, float(v[2]) - 0.02), Vector3(float(v[1]) + 0.02, FLOOR + 0.1, float(v[3]) + 0.02), paint.darkened(0.4), false)
	b.ab(MS.VELVET, Vector3(float(v[0]) + 0.03, 0.62, float(v[2]) + 0.03), Vector3(float(v[1]) - 0.03, 0.645, float(v[3]) - 0.03), vel, false)
	b.solid(Vector3(v[0], 0.62, v[2]), Vector3(v[1], 1.05, v[3]))
	var bn: Array = BINS
	b.ab(HB.BOARDS, Vector3(bn[0], FLOOR, bn[2]), Vector3(bn[1], 0.68, bn[3]), WOOD.lightened(0.08))
	b.solid(Vector3(bn[0], 0.68, bn[2]), Vector3(bn[1], 0.86, bn[3]))
	b.cbox(CAULDRON + Vector3(0, 0.55, 0), Vector3(1.05, 1.1, 1.05), Basis(Vector3.UP, 0.4))
	# a tiered stand in the right display window
	b.ab(MS.VELVET, Vector3(2.55, SHOW, 3.6), Vector3(3.75, SHOW + 0.32, 4.15), vel.darkened(0.15))
	b.ab(MS.VELVET, Vector3(2.8, SHOW + 0.32, 3.75), Vector3(3.5, SHOW + 0.62, 4.15), vel.darkened(0.25))
	# the leaded window on the left (glass in dress()); the casement's two leaves stand open outside
	var lz: float = LEFT[0]
	b.cbox(Vector3(-W * 0.5 + T * 0.5, (float(LEFT[2]) + float(LEFT[3])) * 0.5, lz), Vector3(0.05, float(LEFT[3]) - float(LEFT[2]), LEFT[1]))
	for sz: float in [-1.0, 1.0]:   # (where dress() draws them: _case_leaf)
		var cl := _case_leaf(sz)
		var dir: Vector3 = cl[1]
		var lw: float = cl[2]
		b.cbox((cl[0] as Vector3) + dir * lw * 0.5 + Vector3(0, (float(cl[3]) + float(cl[4])) * 0.5, 0), Vector3(lw, float(cl[4]) - float(cl[3]), 0.04), DK._proper(Basis(dir, Vector3.UP, dir.cross(Vector3.UP))))
	# the awnings, for whatever lands on them
	for wx: float in WIN_X:
		b.cbox(Vector3(wx, 2.98, D * 0.5 + 0.62), Vector3(WIN_W, 0.05, 1.18), Basis(Vector3.RIGHT, 0.32))


# The mansard and the dormers as shapes to stand against (dress() draws them).
static func _roof_shapes(b) -> void:
	var pts := PackedVector3Array()
	for q: Array in [[0.0, CORNICE_TOP], [MANSARD[MANSARD.size() - 1][0], CURB], [DECK[0], DECK[1]]]:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				pts.append(Vector3(sx * (FOOT.x - float(q[0])), q[1], sz * (FOOT.y - float(q[0]))))
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	b.shapes.append([sh, Transform3D()])
	for dx: float in DORMERS:
		b.cbox(Vector3(dx, 5.75, FOOT.y - 0.35), Vector3(1.3, 1.6, 0.8))


# ---------------------------------------------------------------- the fine work

static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	var low := Graphics.quality <= 0
	var key := "%d_%d" % [look, int(low)]
	if not _cache.has(key):
		_cache[key] = _dressing(look, low)
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[key]
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	var lamps := [[LANTERNS[0] + Vector3(0, BEAM_Y - 1.05, 0), Color(1.0, 0.62, 0.36), 1.85, 7.5],
			[LANTERNS[1] + Vector3(0, BEAM_Y - 1.05, 0), Color(1.0, 0.58, 0.32), 1.7, 7.0],
			[LANTERNS[2] + Vector3(0, BEAM_Y - 1.05, 0), Color(1.0, 0.54, 0.3), 1.7, 7.0],
			[CAULDRON + Vector3(-0.3, 1.35, -0.25), Color(0.45, 1.0, 0.3), 0.85, 3.6]]
	for i in lamps.size():
		var e: Array = lamps[i]
		var l := OmniLight3D.new()
		l.name = "Cauldron" if i == 3 else "Lantern%d" % i
		l.light_color = e[1]
		l.light_energy = e[2]
		l.omni_range = e[3]
		l.light_specular = 0.0
		l.light_volumetric_fog_energy = 0.0
		l.position = e[0]
		root.add_child(l)
	var fx = load("res://scripts/map_fx.gd")   # (loaded here, as the Den does: no circle of preloads)
	var steam: Node3D = fx.make({"kind": "smoke", "scale": 0.3, "amount": 0.35, "color": "#3c8a2a", "color2": "#1f4a16", "color3": "#2a5a20"})
	steam.name = "Steam"
	steam.position = CAULDRON + Vector3(0, 1.0, 0)
	steam.scale = Vector3(0.5, 0.55, 0.5)
	root.add_child(steam)


static func _dressing(look: int, low: bool) -> ArrayMesh:
	var k := {}
	_foundation(k)
	_floor(k, look)
	_mansard(k, look)
	_dormers(k, look)
	_cresting(k)
	_horns(k)
	_sign(k)
	_awnings(k, look)
	_door_work(k, look)
	_door_head(k)
	_wall_irons(k, look)
	_glass(k)
	_casement(k)
	_wall_lamps(k)
	_beams(k)
	_counter_top(k)
	_register(k)
	_potions(k)
	_back_shelf(k)
	# horns for sale on a velvet board over the back shelves, eight pairs from $666.66 down to $0.66 (Ted, Dec 14)
	MX.horns(k, -D * 0.5 + T, float(COUNTER[0]) + 0.72, W * 0.5 - T - 0.07, 3.18, 4.14, Color(VELVET[look]).darkened(0.5))
	_rack(k)
	_bins(k)
	_vitrine(k)
	_tail(k, look)
	_cauldron(k)
	_window_goods(k, look)
	var mesh := ArrayMesh.new()
	var names: Array = k.keys()
	names.sort()
	for m: String in names:
		var st: SurfaceTool = k[m]
		st.index()
		st.generate_normals()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _material(m, low))
		mesh.surface_set_name(mesh.get_surface_count() - 1, m)
	# the paintings: HouseKit's frames and ART, so their buckets keep HouseKit's materials
	var pk := {}
	_pictures(pk, look)
	var pnames: Array = pk.keys()
	pnames.sort()
	for m: String in pnames:
		var pst: SurfaceTool = pk[m]
		pst.index()
		pst.generate_normals()
		pst.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, HK.dmat(m))
		mesh.surface_set_name(mesh.get_surface_count() - 1, "pic_" + m)
	return mesh


# Three paintings a demon would hang (Ted, Dec 7, note 14: every kind of building has its own): over the cauldron,
# on the right wall behind the counter, on the right wall by the front display window. No beads in the frames: this
# building is within a few hundred triangles of its budget.
static func _pictures(pk: Dictionary, look: int) -> void:
	HK.hang(pk, "demon_store", look, 0, Vector3(-W * 0.5 + T + 0.05, 2.2, -3.55), Vector3.RIGHT, 0.5, 0.65, false)
	HK.hang(pk, "demon_store", look, 1, Vector3(W * 0.5 - T - 0.05, 2.1, 3.05), Vector3.LEFT, 0.62, 0.78, false)
	HK.hang(pk, "demon_store", look, 2, Vector3(W * 0.5 - T - 0.05, 2.15, -3.1), Vector3.LEFT, 0.55, 0.7, false)


static func _st(k: Dictionary, m: String) -> SurfaceTool:
	return DD._st(k, m)


# ---------------------------------------------------------------- materials

# This file's own surfaces (bucket "ds_<mode>"): the foundation's and floor's AI-made stone, the mansard's
# slates, potions, brimstone, gilt, the lamps' glass and the dormers' eyes. Everything else is the Den's PARTS
# (by bucket name), the music store's gold, or plain paint.
const MODES := {"ds_found": 0, "ds_floor": 1, "ds_slate": 2, "ds_potion": 3, "ds_sulfur": 4, "ds_gilt": 5, "ds_lamp": 6, "ds_eye": 7, "ds_obsidian": 8, "ds_ash": 9}

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform bool detail = true;
uniform sampler2D found_c : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D found_h : filter_linear_mipmap, repeat_enable;
uniform sampler2D floor_c : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D floor_h : filter_linear_mipmap, repeat_enable;
uniform bool has_tex = false;
varying vec3 lp;
varying float ny;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
// cells of a jittered 3D lattice (crystals, grains): the distances to the nearest two points, and the nearest's cell
vec2 vor(vec3 p, out vec3 cid) {
	vec3 pi = floor(p);
	vec3 pf = fract(p);
	float f1 = 9.0;
	float f2 = 9.0;
	cid = pi;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec3 o = vec3(float(x), float(y), float(z));
				vec3 c = o + vec3(h3(pi + o), h3(pi + o + 17.0), h3(pi + o + 31.0)) - pf;
				float d = dot(c, c);
				if (d < f1) { f2 = f1; f1 = d; cid = pi + o; } else if (d < f2) { f2 = d; }
			}
		}
	}
	return vec2(sqrt(f1), sqrt(f2));
}
// a fake room to see in polished things (indoors a mirror has nothing to show: the chapel's gilt does this too)
vec3 room(vec3 r) {
	float up = r.y;
	vec3 c = mix(vec3(0.05, 0.03, 0.03), vec3(0.9, 0.55, 0.3), smoothstep(0.1, 0.8, up) * 0.6);
	c += vec3(1.0, 0.7, 0.4) * pow(max(0.0, dot(normalize(r), normalize(vec3(0.3, 0.8, 0.5)))), 24.0) * 1.5;
	c += vec3(0.8, 0.3, 0.1) * pow(max(0.0, dot(normalize(r), normalize(vec3(-0.6, 0.3, -0.4)))), 10.0) * 0.5;
	return c;
}
// which slates are fish scales in the other colour: every third band of four courses on the steep slope, one band
// in six on the shallow top (it would be all stripes)
float _band(float row, float h) {
	float b = row * h < 1.75 ? mod(floor(row / 4.0), 3.0) : mod(floor(row / 4.0), 6.0);
	return b == 1.0 ? 1.0 : 0.0;
}
void vertex() { lp = VERTEX; ny = NORMAL.y; }
void fragment() {
	vec3 col = COLOR.rgb;
	float a = COLOR.a;
	vec3 emit = vec3(0.0);
	float rough = 0.85;
	float metal = 0.0;
	float spec = 0.4;
	float height = 0.0;
	vec2 uv = UV;
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	if (mode == 0) {
		// the foundation: rough-hewn basalt blocks (an AI-made picture, 1.6 m a copy), sooty at the foot
		vec3 t = has_tex ? texture(found_c, uv / 1.6).rgb : vec3(0.3);
		float hh = has_tex ? texture(found_h, uv / 1.6).r : 0.5;
		col = t * col * 2.2;
		col *= 1.0 - 0.35 * smoothstep(0.25, 0.0, lp.y) * (0.6 + 0.4 * vn(uv * 3.0));
		col = mix(col, col * vec3(0.55, 0.6, 0.5), smoothstep(0.62, 0.85, vn(uv * 0.9 + 4.0)) * 0.4);
		rough = 0.9;
		height = hh * 0.02;
	} else if (mode == 1) {
		// the floor: 40 cm quarry tiles, near-black and a dull dark red (the look's colour), set in grey grout;
		// worn toward brown where feet go, scuffed, the odd tile darker or lighter
		vec2 q = uv / 0.4;
		vec2 id = floor(q);
		vec2 f = fract(q);
		float chk = mod(id.x + id.y, 2.0);
		vec3 t = has_tex ? texture(floor_c, uv / 2.4).rgb : vec3(0.5);
		float hh = has_tex ? texture(floor_h, uv / 2.4).r : 0.5;
		vec3 tone = mix(vec3(0.095, 0.088, 0.09), col * 0.82, chk) * (0.82 + 0.3 * h21(id + 3.0));
		float worn = smoothstep(0.3, 0.8, vn(uv * 0.55 + 2.0));
		tone = mix(tone, vec3(0.11, 0.09, 0.08), worn * 0.45);
		col = tone * (0.5 + 1.1 * t);
		vec2 g = min(f, 1.0 - f) * 0.4;
		float e = min(g.x, g.y);
		float joint = 1.0 - smoothstep(0.004, 0.0075, e + (vn(uv * 40.0) - 0.5) * 0.0015);
		col *= 1.0 - 0.2 * (1.0 - smoothstep(0.006, 0.03, e)) * (1.0 - joint);
		col = mix(col, vec3(0.12, 0.105, 0.095) * (0.7 + 0.5 * vn(uv * 25.0)), joint);
		// scuffs: short straight strokes, one at most in each half-metre square; dark heel marks and pale scratches
		for (int s = 0; s < 2; s++) {
			float cell = s == 0 ? 0.5 : 0.31;
			vec2 sc = floor(uv / cell) + float(s) * 17.0;
			vec2 sf = fract(uv / cell) - 0.5;
			float ang = h21(sc + 11.0) * 6.2832;
			vec2 dir = vec2(cos(ang), sin(ang));
			float along = dot(sf, dir);
			float across = dot(sf, vec2(-dir.y, dir.x)) + 0.25 * along * along;
			float len = 0.12 + 0.2 * h21(sc + 2.0);
			float mark = (1.0 - smoothstep(len * 0.6, len, abs(along))) * (1.0 - smoothstep(0.004, s == 0 ? 0.03 : 0.008, abs(across))) * step(0.5, h21(sc + 5.0)) * (1.0 - joint);
			col = s == 0 ? col * (1.0 - 0.4 * mark) : mix(col, col * 1.6 + 0.03, mark * 0.6);
		}
		rough = mix(0.62, 0.9, hh) - 0.08 * worn;
		spec = 0.4;
		height = hh * 0.004 - joint * 0.003;
	} else if (mode == 2) {
		// slates: bands of square-cut and fish-scale courses in two colours (uv.x across, uv.y up the slope,
		// metres); the odd one cracked, darker or slipped; moss-less (nothing grows on this roof)
		vec2 cs = vec2(0.22, 0.13);
		float row = floor(uv.y / cs.y);
		float fy = fract(uv.y / cs.y);
		// the course above hangs over this one's top: square-cut, a straight edge; fish scales, a round one
		float rowa = row + 1.0;
		float banda = _band(rowa, cs.y);
		float qa = uv.x / cs.x + 0.5 * mod(rowa, 2.0);
		float rxa = (fract(qa) - 0.5) * 2.0;
		float dip = banda == 1.0 ? 0.6 * sqrt(max(0.0, 1.0 - rxa * rxa)) : 0.0;
		float bnd = 1.0 - dip;
		vec2 id;
		float band;
		float edge;
		float lift;
		if (fy > bnd) {
			// on the rounded foot of a fish scale from the course above
			id = vec2(floor(qa), rowa);
			band = banda;
			edge = smoothstep(0.0, 0.05, 1.0 - abs(rxa)) ;
			lift = 0.15 + (fy - bnd) * 0.5;
		} else {
			float qx = uv.x / cs.x + 0.5 * mod(row, 2.0);
			id = vec2(floor(qx), row);
			band = _band(row, cs.y);
			float d = bnd - fy;
			edge = smoothstep(0.0, 0.12, d) * smoothstep(0.0, 0.05, 0.5 - abs(fract(qx) - 0.5));
			lift = fy * 0.8;
		}
		vec3 base = band == 1.0 ? COLOR.rgb : vec3(UV2.x, UV2.y, a);
		float hs = h21(id);
		vec3 sc = base * (0.7 + 0.45 * hs) * (0.85 + 0.3 * vn(uv * 9.0));
		vec2 f = vec2(0.5, lift);
		float shade = mix(0.42, 1.0, edge);
		sc *= shade * (0.85 + 0.2 * (1.0 - lift));
		float crack = (1.0 - smoothstep(0.0, 0.03, abs(vn(uv * 12.0 + hs * 9.0) - 0.5))) * step(0.9, h21(id + 4.0));
		sc *= 1.0 - 0.6 * crack;
		sc = mix(sc, sc * 0.45, step(0.94, h21(id + 7.0)));
		col = sc;
		rough = 0.55 + 0.25 * vn(uv * 5.0);
		spec = 0.45;
		height = edge * 0.006 * (0.6 + 0.4 * f.y) - crack * 0.003;
	} else if (mode == 3) {
		// potions: alpha 1 the liquid (glowing a little, a meniscus line), 0.5 the bottle's empty glass
		vec3 refl = room(rv);
		if (a > 0.75) {
			float swirl = vn(vec2(lp.x * 11.0 + lp.z * 11.0, lp.y * 14.0 - TIME * 0.3));
			col = COLOR.rgb * (0.55 + 0.6 * swirl);
			emit = COLOR.rgb * (0.35 + 0.25 * swirl) * (0.85 + 0.15 * sin(TIME * 1.7 + lp.x * 20.0));
			col += refl * fres * 0.5;
		} else {
			col = COLOR.rgb * 0.18 + refl * (0.06 + 0.5 * fres);
		}
		rough = 0.06;
		spec = 0.8;
	} else if (mode == 4) {
		// brimstone (Ted, Dec 9, S4: "a little more texture to the chunks and the 'powder'"). Alpha 1: a lump of
		// sulphur, flat facets (the mesh is flat-shaded) crusted with little crystals: each a cell of a jittered
		// lattice with its own tone and its own tilt (so they catch the light one by one), dark seams between them,
		// pits and cavities, ochre staining, a greenish one here and there, a faint glow where light grazes an edge.
		// Alpha under 1: the crushed bed under the lumps, grains you can count (each a few mm, its own shade, dark
		// between them, domed), crumbs of crystal glinting in it, clots, damp darker patches.
		vec3 cid;
		if (a > 0.9) {
			vec2 v = vor(lp * 42.0, cid);
			float seam = 1.0 - smoothstep(0.0, 0.05, v.y - v.x);
			float tone = h3(cid + 5.0);
			float pit = smoothstep(0.64, 0.8, n3(lp * 24.0 + 9.0));
			float stain = smoothstep(0.45, 0.8, n3(lp * 14.0 + 3.0));
			vec3 sdir = normalize(vec3(h3(cid + 41.0), h3(cid + 43.0), h3(cid + 47.0)) - 0.5);
			float stri = 0.5 + 0.5 * sin(dot(lp, sdir) * 520.0);
			col = COLOR.rgb * (0.84 + 0.22 * tone) * (0.95 + 0.07 * stri);
			col = mix(col, vec3(0.62, 0.42, 0.1), stain * 0.5);
			col = mix(col, vec3(0.72, 0.8, 0.22), step(0.88, h3(cid + 2.0)) * 0.3);
			col *= 1.0 - 0.06 * seam;   // (a strong line between the cells read as crazy paving, not crystal)
			col = mix(col, vec3(0.3, 0.19, 0.04), pit * 0.75);
			if (detail) {
				vec3 tilt = (vec3(h3(cid + 11.0), h3(cid + 23.0), h3(cid + 37.0)) - 0.5) * 0.8;
				NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(tilt, 0.0)).xyz * (1.0 - pit));
			}
			col += vec3(1.0, 0.95, 0.6) * fres * 0.3;
			emit = COLOR.rgb * vec3(1.0, 0.85, 0.35) * (0.05 + 0.12 * fres) * (1.0 - pit) * (0.85 + 0.15 * sin(TIME * 0.9 + lp.x * 9.0));
			rough = 0.22 + 0.3 * stain + 0.45 * pit;
			spec = 0.6;
			height = stri * 0.0003 - pit * 0.0025;
		} else {
			vec2 v = vor(lp * 170.0, cid);
			float gap = 1.0 - smoothstep(0.0, 0.2, v.y - v.x);
			float tone = h3(cid + 3.0);
			float clod = n3(lp * 16.0);
			float damp = smoothstep(0.6, 0.85, n3(lp * 6.0 + 2.0));
			col = COLOR.rgb * (0.62 + 0.6 * tone) * (0.8 + 0.35 * clod);
			col = mix(col, vec3(0.36, 0.25, 0.07), smoothstep(0.55, 0.8, n3(lp * 21.0 + 5.0)) * 0.5);
			col *= 1.0 - 0.6 * gap;
			col *= 1.0 - 0.3 * damp;
			float crumb = step(0.92, h3(cid + 8.0)) * (1.0 - gap);
			col = mix(col, vec3(0.98, 0.92, 0.48), crumb * 0.85);
			emit = vec3(1.0, 0.85, 0.3) * crumb * (0.04 + 0.2 * fres);
			rough = mix(0.92 - 0.2 * damp, 0.3, crumb);
			spec = mix(0.3, 0.7, crumb);
			height = max(0.0, 0.55 - v.x) * 0.004 - gap * 0.001 + clod * 0.003;
		}
	} else if (mode == 5) {
		// gilt: gold leaf, rubbed through to the red bole on the high spots
		vec3 g = COLOR.rgb;
		vec3 refl = room(rv);
		float rub = smoothstep(0.62, 0.8, n3(lp * 23.0));
		col = g * (0.35 + 0.9 * refl * 0.7) + g * fres * 0.6;
		col = mix(col, vec3(0.32, 0.1, 0.06), rub * 0.6);
		metal = 0.55 * (1.0 - rub);
		rough = mix(0.28, 0.7, rub);
		emit = g * refl * 0.08 * (1.0 - rub);
		spec = 0.6;
	} else if (mode == 6) {
		// lamp glass: thick amber-red, a candle behind it; lead lines
		vec3 p = lp * 18.0;
		float l1 = abs(fract(p.x + p.y) - 0.5);
		float l2 = abs(fract(p.z - p.y) - 0.5);
		float lead = 1.0 - smoothstep(0.03, 0.08, min(l1, l2));
		float flick = 0.8 + 0.12 * sin(TIME * 7.3 + lp.x * 31.0) + 0.08 * sin(TIME * 13.1 + lp.z * 17.0);
		col = mix(COLOR.rgb * 0.5, vec3(0.03), lead);
		emit = COLOR.rgb * (1.0 - lead) * 1.6 * flick * (0.7 + 0.3 * n3(lp * 25.0));
		rough = 0.2;
	} else if (mode == 8) {
		// the counter's top: polished obsidian, near black, the shop's lamps in it; three glowing veins run through
		// the stone (drawn as joined straight runs in metres on the top, so they are where they were put)
		vec3 refl = room(rv);
		col = vec3(0.022, 0.018, 0.024) * (0.85 + 0.3 * vn(lp.xz * 2.5)) + refl * (0.05 + 0.55 * fres);
		float d = 1.0;
		vec2 p = lp.xz;
		vec2 V[12] = vec2[](vec2(0.95, -1.55), vec2(1.6, -1.72), vec2(2.35, -1.66), vec2(3.05, -1.9),
				vec2(3.7, -1.84), vec2(4.18, -2.0), vec2(2.35, -1.66), vec2(2.6, -1.5),
				vec2(1.12, -4.2), vec2(1.3, -3.4), vec2(1.18, -2.7), vec2(1.4, -2.08));
		for (int i = 0; i < 11; i++) {
			if (i == 5 || i == 7) continue;
			vec2 a0 = V[i];
			vec2 b0 = V[i + 1];
			vec2 ab = b0 - a0;
			float h = clamp(dot(p - a0, ab) / dot(ab, ab), 0.0, 1.0);
			float w = (i == 6) ? 0.6 : 1.0;
			d = min(d, length(p - a0 - ab * h) / w);
		}
		float top = smoothstep(0.7, 0.9, ny);
		float core = (1.0 - smoothstep(0.0015, 0.0045, d)) * top;
		float halo = exp(-d * 90.0) * top;
		float pulse = 0.8 + 0.2 * sin(TIME * 0.7 + lp.x * 1.5);
		col = mix(col, vec3(0.35, 0.06, 0.01), halo * 0.5);
		emit = (vec3(1.0, 0.42, 0.08) * core * 1.4 + vec3(0.9, 0.15, 0.02) * halo * 0.35) * pulse;
		rough = 0.06;
		spec = 0.75;
	} else if (mode == 9) {
		// an ash handle (Ted, Dec 9, S2: "give the handles a little grain"): UV.x runs along it in metres, UV.y counts
		// round its faces. Straight grain: fine dark late-wood lines that wander a little along its length, flecks,
		// the odd pin knot, darker with handling, a satin finish
		vec2 w = uv;
		float wav = (vn(vec2(w.x * 1.3, 3.0)) - 0.5) * 1.4 + 0.18 * sin(w.y * 1.5708 + w.x * 2.7);
		// (about one and a quarter lines a face: finer than that and they alias into a braid at a few metres)
		float ring = 0.5 + 0.5 * sin((w.y * 1.25 + wav) * 6.2832);
		float late = smoothstep(0.55, 0.95, ring) * (1.0 - smoothstep(0.25, 0.7, fwidth(w.y * 1.25)));
		float fleck = vn(vec2(w.x * 55.0, w.y * 6.0));
		col = COLOR.rgb * (0.88 + 0.22 * fleck) * (1.0 - 0.38 * late);
		col *= 0.9 + 0.2 * vn(vec2(w.x * 2.2, w.y * 0.5 + 9.0));
		vec2 kc = vec2(w.x / 0.33, w.y / 4.0);
		vec2 kf = fract(kc) - 0.5;
		float knot = step(0.72, h21(floor(kc) + 7.0)) * (1.0 - smoothstep(0.05, 0.13, length(kf * vec2(1.0, 2.2))));
		col = mix(col, COLOR.rgb * 0.3, knot);
		rough = 0.55 + 0.15 * late;
		spec = 0.45;
		height = -late * 0.0009 + fleck * 0.0003 - knot * 0.001;
	} else {
		// a dormer's eye: an ember iris round a slit pupil, veined, darker at its rim, glowing; the white of it
		// bloodshot red, and a lid's shadow across the top
		vec2 e = uv;   // (-1..1 across and up the window)
		float r = length(e * vec2(1.0, 0.85));
		float pw = 0.2 * (1.0 - e.y * e.y * 0.9);
		float pupil = 1.0 - smoothstep(pw - 0.04, pw, abs(e.x));
		float ang = atan(e.y, e.x);
		float vein = (1.0 - smoothstep(0.0, 0.05, abs(vn(vec2(ang * 4.0, r * 5.0)) - 0.5))) * smoothstep(0.25, 0.75, r);
		float fib = 0.5 + 0.5 * sin(ang * 40.0 + vn(vec2(ang * 9.0, r * 3.0)) * 6.0);
		vec3 iris = mix(vec3(1.0, 0.85, 0.25), vec3(1.0, 0.3, 0.03), smoothstep(0.05, 0.6, r));
		iris *= 0.75 + 0.25 * fib;
		iris = mix(iris, vec3(0.35, 0.02, 0.0), smoothstep(0.62, 0.8, r));
		iris = mix(iris, vec3(0.25, 0.0, 0.0), vein * 0.7);
		float lid = smoothstep(0.55, 0.95, e.y);
		float pulse = 0.85 + 0.15 * sin(TIME * 0.8);
		col = mix(iris * 0.35, vec3(0.01), max(pupil, lid * 0.8));
		emit = iris * (1.0 - pupil) * (1.0 - lid * 0.85) * 1.4 * pulse;
		emit += vec3(0.6, 0.05, 0.0) * pupil * 0.08;
		rough = 0.12;
		spec = 0.8;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	METALLIC = metal;
	SPECULAR = spec;
	if (detail && height != 0.0) {
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad);
	}
}
"""

# Window glass: thin, smoky, grimed at the edges and streaked; alpha under 0.5 in the colour = leaded diamonds.
# The sign's letters, molten: white-hot down their faces, orange, cooling to a deep red at their edges, the heat
# crawling up them, a dark crust drifting over it. Shaded as the Den's hot iron is (not the Den's shader: its glow is
# the plain orange Ted wanted "more fiery").
const FIRE := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	lp = VERTEX;
}
void fragment() {
	float face = clamp(normalize(NORMAL).z, 0.0, 1.0);
	float t = TIME;
	float flick = n3(vec3(lp.x * 6.0, lp.y * 5.0 - t * 2.2, t * 0.7));
	float crawl = n3(vec3(lp.x * 14.0, lp.y * 12.0 - t * 3.5, 3.0));
	float heat = clamp(0.18 + 0.62 * pow(face, 1.4) * (0.7 + 0.5 * flick) + 0.35 * (crawl - 0.5), 0.0, 1.0);
	vec3 c = mix(vec3(0.4, 0.02, 0.0), vec3(1.0, 0.16, 0.0), smoothstep(0.1, 0.45, heat));
	c = mix(c, vec3(1.0, 0.55, 0.08), smoothstep(0.45, 0.75, heat));
	c = mix(c, vec3(1.0, 0.9, 0.55), smoothstep(0.86, 1.0, heat));
	float crust = smoothstep(0.64, 0.74, n3(vec3(lp.x * 24.0, lp.y * 24.0 + t * 0.15, 7.0))) * (1.0 - face * 0.5);
	ALBEDO = vec3(0.06, 0.03, 0.02);
	ROUGHNESS = 0.55;
	SPECULAR = 0.3;
	EMISSION = c * (1.7 + 0.6 * flick) * (1.0 - crust * 0.85);
}
"""

# The flames off the letters: tongues of fire on flat quads (UV y up the flame), added to what is behind them, swaying
# and licking upward, yellow at their roots and red at their tips. No particles.
const FLAME := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
varying float ph;
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	ph = COLOR.r * 37.0;
	float sway = sin(TIME * 2.7 + ph) * 0.6 + sin(TIME * 4.3 + ph * 1.9) * 0.4;
	VERTEX.x += sway * 0.035 * UV.y * UV.y;
	VERTEX.y += (0.5 + 0.5 * sin(TIME * 3.4 + ph * 1.3)) * 0.06 * UV.y;
}
void fragment() {
	vec2 uv = UV;
	float t = TIME + ph;
	float n1 = n3(vec3(uv.x * 3.0, uv.y * 2.4 - t * 2.1, ph));
	float n2 = n3(vec3(uv.x * 8.0, uv.y * 6.0 - t * 3.6, ph + 5.0));
	float x = uv.x - 0.5 + (n1 - 0.5) * 0.5 * uv.y;
	float width = 0.5 * (1.0 - pow(uv.y, 1.3) * 0.9);
	float body = 1.0 - smoothstep(0.55, 1.0, abs(x) / max(width, 0.02) + (n2 - 0.5) * 0.6);
	float top = 1.0 - smoothstep(0.3, 1.0, uv.y + (n1 - 0.5) * 0.5 + (n2 - 0.5) * 0.25);
	float root = smoothstep(0.0, 0.3, uv.y);
	float a = body * top * root;
	float core = a * (1.0 - uv.y) * (1.0 - smoothstep(0.0, 0.6, abs(x) / max(width, 0.02)));
	vec3 col = mix(vec3(0.75, 0.06, 0.0), vec3(1.0, 0.42, 0.04), smoothstep(0.15, 0.6, a));
	col = mix(col, vec3(1.0, 0.85, 0.45), smoothstep(0.35, 0.8, core));
	ALBEDO = col * a * 1.3;
}
"""

const GLASS := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, diffuse_burley;
varying vec3 lp;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 q = vec2(lp.x + lp.z, lp.y);
	float grime = smoothstep(0.45, 0.85, vn(q * 3.0) * 0.6 + vn(q * 11.0) * 0.4);
	float streak = smoothstep(0.6, 0.9, vn(vec2(q.x * 14.0, q.y * 0.8)));
	vec3 col = COLOR.rgb;
	float alpha = 0.07 + 0.2 * grime + 0.08 * streak;
	if (COLOR.a < 0.5) {
		vec2 d = vec2(q.x / 0.1 + q.y / 0.16, q.x / 0.1 - q.y / 0.16);
		vec2 f = abs(fract(d) - 0.5);
		float lead = 1.0 - smoothstep(0.03, 0.07, min(f.x, f.y));
		col = mix(col, vec3(0.03, 0.03, 0.035), lead);
		alpha = mix(alpha + 0.15, 0.97, lead);
	}
	if (COLOR.a >= 0.5 && COLOR.a < 0.95) {
		alpha = alpha * 2.2 + 0.12;   // (the broken pane's shards: thicker-looking, their edges catch the light)
	}
	col *= 1.0 - 0.4 * grime;
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ALPHA = clamp(alpha + fres * 0.35, 0.0, 1.0);
	ROUGHNESS = 0.08 + 0.5 * grime;
	SPECULAR = 0.7;
}
"""


static func _material(m: String, low: bool) -> Material:
	var key := "%s_%d" % [m, int(low)]
	if _mats.has(key):
		return _mats[key]
	var mat: Material
	if MODES.has(m):
		if not _mats.has("sh"):
			var sh := Shader.new()
			sh.code = SHADER
			_mats["sh"] = sh
		var sm := ShaderMaterial.new()
		sm.shader = _mats["sh"]
		sm.set_shader_parameter("mode", MODES[m])
		sm.set_shader_parameter("detail", not low)
		if not low and (m == "ds_found" or m == "ds_floor"):
			var dir := "res://assets/textures/demon_store/"
			var tex := "foundation" if m == "ds_found" else "floor"
			if ResourceLoader.exists(dir + tex + ".png"):
				var pre := "found" if m == "ds_found" else "floor"
				sm.set_shader_parameter(pre + "_c", load(dir + tex + ".png"))
				sm.set_shader_parameter(pre + "_h", load(dir + tex + "_h.png"))
				sm.set_shader_parameter("has_tex", true)
		mat = sm
	elif m == "ds_fire" or m == "ds_flame":
		var sh := Shader.new()
		sh.code = FIRE if m == "ds_fire" else FLAME
		var sm := ShaderMaterial.new()
		sm.shader = sh
		mat = sm
	elif m == "ds_glass":
		var sh := Shader.new()
		sh.code = GLASS
		var sm := ShaderMaterial.new()
		sm.shader = sh
		mat = sm
	elif m == "ds_kglass":   # (DoorKit's glass: white in the mesh, the shop's smoky red here)
		var sh := Shader.new()
		sh.code = GLASS.replace("vec3 col = COLOR.rgb;", "vec3 col = vec3(0.24, 0.08, 0.055);")
		var sm := ShaderMaterial.new()
		sm.shader = sh
		mat = sm
	elif m in DSB.BUCKETS:
		mat = DSB.material(m, low, CAULDRON)
	elif m == "ds_dpaint":
		mat = MS.door_paint(low)
	elif m == "ds_kiron":
		mat = DD.part_material("iron", low)
	elif m == "gold":
		mat = MS._mat("gold")
	elif m == "paint":
		mat = RM._paint(Color.WHITE, 0.6, 0.0)
	elif m.begins_with("mx_"):
		mat = MX.material(m, low)
	elif m == "gloss":
		mat = RM._paint(Color.WHITE, 0.25, 0.0)
	else:
		mat = DD.part_material(m, low)
	_mats[key] = mat
	return mat


# ---------------------------------------------------------------- kit

# A lathe with a colour at every point of its profile: [[radius, height, colour], ...] (bottom to top faces out).
static func _lathe_c(st: SurfaceTool, prof: Array, at: Vector3, n: int, bas := Basis()) -> void:
	DD._grp(st)
	var x := bas.x.normalized()
	var y := bas.y.normalized()
	var z := bas.z.normalized()
	for i in prof.size() - 1:
		var p0: Array = prof[i]
		var p1: Array = prof[i + 1]
		var r0: float = p0[0]
		var r1: float = p1[0]
		var c0: Color = p0[2]
		var c1: Color = p1[2]
		for j in n:
			var a0 := TAU * j / n
			var a1 := TAU * (j + 1) / n
			var d0 := x * cos(a0) + z * sin(a0)
			var d1 := x * cos(a1) + z * sin(a1)
			var v00 := at + d0 * r0 + y * float(p0[1])
			var v01 := at + d1 * r0 + y * float(p0[1])
			var v10 := at + d0 * r1 + y * float(p1[1])
			var v11 := at + d1 * r1 + y * float(p1[1])
			var out := (d0 + d1) * (float(p1[1]) - float(p0[1])) - y * (r1 - r0) * 2.0
			if out.length() < 0.00001:
				continue
			# (a profile closing onto the axis ends in a fan of single triangles: the old code drew the degenerate half
			# of that ring, so a disc traced inward, the cauldron's brew, had a hole in its middle: Ted, Dec 9, S8)
			if r0 > 0.00001 and r1 > 0.00001:
				DD._t(st, v00, v10, v11, c0, out, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6), c1, c1)
				DD._t(st, v00, v11, v01, c0, out, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6), c1, c0)
			elif r0 > 0.00001:
				DD._t(st, v00, v10, v01, c0, out, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6), c1, c0)
			elif r1 > 0.00001:
				DD._t(st, v00, v10, v11, c0, out, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6), c1, c1)


# A flat polygon (2D points in the plane of u and v round c), facing `out`, fanned from its first point (convex).
static func _poly(st: SurfaceTool, c: Vector3, u: Vector3, v: Vector3, pts: Array, col: Color, out: Vector3, uv_scale := 0.0) -> void:
	var p := []
	for q: Vector2 in pts:
		p.append(c + u * q.x + v * q.y)
	for i in range(1, p.size() - 1):
		if uv_scale > 0.0:
			DD._t(st, p[0], p[i], p[i + 1], col, out, pts[0] * uv_scale, pts[i] * uv_scale, pts[i + 1] * uv_scale)
		else:
			DD._t(st, p[0], p[i], p[i + 1], col, out)


# A quad with its own UVs (metres) for this file's textured surfaces.
static func _quv(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, col: Color, out: Vector3) -> void:
	DD._t(st, a, b, c, col, out, ua, ub, uc)
	DD._t(st, a, c, d, col, out, ua, uc, ud)


# A candle with its flame (the Den's: wax in "leather", the wick in "soot", the flame PARTS mode 14).
static func _candle(k: Dictionary, at: Vector3, h: float, r := 0.022, wax := Color(0.06, 0.05, 0.055)) -> void:
	DD._lathe(_st(k, "leather"), [[r * 1.1, 0.0], [r, 0.01], [r * 0.95, h], [r * 0.5, h + 0.004], [0.0, h - 0.003]], at, 7, wax)
	DD._sweep(_st(k, "soot"), [at + Vector3(0, h - 0.006, 0), at + Vector3(0, h + 0.012, 0)], [0.0025, 0.002], 4, IRON)
	var ph := fposmod(at.x * 1.37 + at.z * 2.1, 1.0)
	FlameFX.add(_st(k, "flame"), at + Vector3(0, h + 0.001, 0), 0.074, 0.01, {"seed": ph})   # (the shared flame: Dec 14)


# ---------------------------------------------------------------- outside

# The foundation: rough basalt blocks (an AI-made picture) a little proud of the walls, its top weathered back to
# them; the pilasters' feet stand further out. Cut for the two doors.
static func _foundation(k: Dictionary) -> void:
	var st := _st(k, "ds_found")
	var hw := W * 0.5
	var hd := D * 0.5
	var out := 0.08
	var top := 0.62
	var col := Color(0.42, 0.4, 0.42)
	# (it stops at the doors 2 mm inside the pilasters' feet / the back door's frame: DoorKit.cut)
	var doors := _doors(0)
	var dx: float = DK.cut(doors[0], 1)[0]
	var bx0: float = BACK[0] - float(DK.cut(doors[1], 1)[0])
	var bx1: float = BACK[0] + float(DK.cut(doors[1], 1)[0])
	# [start, end] along each face, the face's outward direction and its distance
	var runs := [
		[Vector3.BACK, hd, [[-hw - out, -dx], [dx, hw + out]], Vector3.RIGHT],
		[Vector3.FORWARD, hd, [[-hw - out, bx0], [bx1, hw + out]], Vector3.RIGHT],
		[Vector3.RIGHT, hw, [[-hd - out, hd + out]], Vector3.BACK],
		[Vector3.LEFT, hw, [[-hd - out, hd + out]], Vector3.BACK],
	]
	for r: Array in runs:
		var n: Vector3 = r[0]
		var dist: float = r[1]
		var along: Vector3 = r[3]
		for seg: Array in r[2]:
			var a0: float = seg[0]
			var a1: float = seg[1]
			var f := n * (dist + out)
			var w := n * dist
			var p := func(a: float, y: float, face: Vector3) -> Vector3: return face + along * a + Vector3(0, y, 0)
			# the face, the weathering, the top back to the wall
			var u0 := a0 + (n.x + n.z) * 3.0
			var u1 := a1 + (n.x + n.z) * 3.0
			_quv(st, p.call(a0, 0.0, f), p.call(a1, 0.0, f), p.call(a1, top - 0.05, f), p.call(a0, top - 0.05, f), Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, top - 0.05), Vector2(u0, top - 0.05), col, n)
			var fi := n * (dist + out * 0.35)
			_quv(st, p.call(a0, top - 0.05, f), p.call(a1, top - 0.05, f), p.call(a1, top, fi), p.call(a0, top, fi), Vector2(u0, top - 0.05), Vector2(u1, top - 0.05), Vector2(u1, top + 0.01), Vector2(u0, top + 0.01), col.darkened(0.05), n + Vector3.UP)
			_quv(st, p.call(a0, top, fi), p.call(a1, top, fi), p.call(a1, top, w), p.call(a0, top, w), Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 0.05), Vector2(u0, 0.05), col.darkened(0.08), Vector3.UP)
			# (and closed behind, against the wall, and underneath: past the corners and under the doors' cuts its
			# inside showed, Dec 9 sweep)
			var lim := hw if absf(n.z) > 0.5 else hd   # (the back stops at the building's corner, not out in the corner block)
			var b0 := clampf(a0, -lim, lim)
			var b1 := clampf(a1, -lim, lim)
			_quv(st, p.call(b0, 0.0, w), p.call(b1, 0.0, w), p.call(b1, top, w), p.call(b0, top, w), Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, top), Vector2(u0, top), col.darkened(0.2), -n)
			_quv(st, p.call(a0, 0.0, f), p.call(a1, 0.0, f), p.call(a1, 0.0, w), p.call(a0, 0.0, w), Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 0.05), Vector2(u0, 0.05), col.darkened(0.2), Vector3.DOWN)
			# an end where it stops at a door (corners close on their own)
			for e: Array in [[a0, -1.0], [a1, 1.0]]:
				var ea: float = e[0]
				if absf(absf(ea) - (hw + out)) < 0.01 or absf(absf(ea) - (hd + out)) < 0.01:
					continue
				_poly(st, Vector3.ZERO, Vector3.ONE, Vector3.ONE, [], col, Vector3.ZERO)
				var q0: Vector3 = p.call(ea, 0.0, w)
				var q1: Vector3 = p.call(ea, 0.0, f)
				var q2: Vector3 = p.call(ea, top - 0.05, f)
				var q3: Vector3 = p.call(ea, top, fi)
				var q4: Vector3 = p.call(ea, top, w)
				var eo: Vector3 = along * float(e[1])
				DD._t(st, q0, q1, q2, col.darkened(0.1), eo, Vector2(0, 0), Vector2(out, 0), Vector2(out, top))
				DD._t(st, q0, q2, q3, col.darkened(0.1), eo, Vector2(0, 0), Vector2(out, top), Vector2(out * 0.35, top))
				DD._t(st, q0, q3, q4, col.darkened(0.1), eo, Vector2(0, 0), Vector2(out * 0.35, top), Vector2(0, top))
	# the pilasters' feet
	for px: Array in [[-5.55, -4.95], [-1.47, -0.96], [0.96, 1.47], [4.95, 5.55]]:
		var x0: float = px[0]
		var x1: float = px[1]
		var z0 := hd + out - 0.02
		var z1 := hd + 0.17
		var y1 := 0.68
		var c := Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5)
		var s := Vector3(x1 - x0, y1, z1 - z0)
		for fq: Array in [[Vector3.BACK, Vector3.RIGHT], [Vector3.FORWARD, Vector3.RIGHT], [Vector3.LEFT, Vector3.BACK], [Vector3.RIGHT, Vector3.BACK], [Vector3.UP, Vector3.RIGHT]]:
			var n: Vector3 = fq[0]
			var u: Vector3 = fq[1]
			var v := n.cross(u) * -1.0
			var fc := c + Vector3(0, y1 * 0.5, 0) + n * (s.dot(n.abs()) * 0.5)
			var hu := s.dot(u.abs()) * 0.5
			var hv := s.dot(v.abs()) * 0.5
			var o := Vector2(fc.x + fc.z, fc.y)
			_quv(st, fc - u * hu - v * hv, fc + u * hu - v * hv, fc + u * hu + v * hv, fc - u * hu + v * hv,
					o + Vector2(-hu, -hv), o + Vector2(hu, -hv), o + Vector2(hu, hv), o + Vector2(-hu, hv), col.lightened(0.04), n)


# The shop's floor: big tiles, black and the look's colour.
static func _floor(k: Dictionary, look: int) -> void:
	var st := _st(k, "ds_floor")
	var x := W * 0.5 - T
	var z := D * 0.5 - T
	var tone: Color = [Color(0.22, 0.045, 0.04), Color(0.09, 0.14, 0.075), Color(0.14, 0.06, 0.17), Color(0.21, 0.1, 0.04)][look]
	_quv(st, Vector3(-x, FLOOR, -z), Vector3(x, FLOOR, -z), Vector3(x, FLOOR, z), Vector3(-x, FLOOR, z), Vector2(-x, -z), Vector2(x, -z), Vector2(x, z), Vector2(-x, z), tone, Vector3.UP)


# The mansard: a steep slope that kicks out at its foot, a moulded curb, a shallow top. Slates in bands
# (UV: across in metres, UV.y up the slope in metres from the foot; UV2 and alpha carry the second colour).
static func _mansard(k: Dictionary, look: int) -> void:
	var st := _st(k, "ds_slate")
	var c1 := Color(SLATES[look][0])
	var c2 := Color(SLATES[look][1])
	var prof := MANSARD.duplicate()
	prof.append([DECK[0], DECK[1]])
	var dist := [0.0]
	for i in range(1, prof.size()):
		dist.append(float(dist[i - 1]) + Vector2(float(prof[i][0]) - float(prof[i - 1][0]), float(prof[i][1]) - float(prof[i - 1][1])).length())
	# the slate faces (the curb's moulding covers the change of slope at CURB)
	for side in 4:
		var n := [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][side] as Vector3
		var along := n.cross(Vector3.UP) * -1.0
		for i in prof.size() - 1:
			var p0: Array = prof[i]
			var p1: Array = prof[i + 1]
			var hx0 := (FOOT.x if absf(n.z) > 0.5 else FOOT.y) - float(p0[0])
			var hx1 := (FOOT.x if absf(n.z) > 0.5 else FOOT.y) - float(p1[0])
			var d0 := (FOOT.y if absf(n.z) > 0.5 else FOOT.x) - float(p0[0])
			var d1 := (FOOT.y if absf(n.z) > 0.5 else FOOT.x) - float(p1[0])
			var a := n * d0 - along * hx0 + Vector3(0, p0[1], 0)
			var b := n * d0 + along * hx0 + Vector3(0, p0[1], 0)
			var c := n * d1 + along * hx1 + Vector3(0, p1[1], 0)
			var d := n * d1 - along * hx1 + Vector3(0, p1[1], 0)
			var out := (b - a).cross(d - a).normalized()
			if out.dot(n) < 0.0:
				out = -out
			_slate_quad(st, a, b, c, d, Vector2(-hx0, dist[i]), Vector2(hx0, dist[i]), Vector2(hx1, dist[i + 1]), Vector2(-hx1, dist[i + 1]), c1, c2, out)
	# the ridge: a lead roll, an iron finial at each end, short spikes between
	var lead := _st(k, "iron")
	var rx: float = FOOT.x - float(DECK[0])
	DD._sweep(lead, [Vector3(-rx - 0.04, DECK[1] + 0.03, 0), Vector3(rx + 0.04, DECK[1] + 0.03, 0)], [0.05, 0.05], 6, Color(0.17, 0.17, 0.19))
	for sx: float in [-1.0, 1.0]:
		var base := Vector3(sx * rx, DECK[1] + 0.06, 0)
		DD._lathe(lead, [[0.0, -0.04], [0.12, -0.04], [0.11, 0.04], [0.05, 0.08], [0.04, 0.4], [0.08, 0.45], [0.03, 0.5]], base, 8, IRON)
		DD._iron_spike(lead, base + Vector3(0, 0.48, 0), 0.75, Basis(), 3.3 + sx, 0.045)
	for i in 5:
		var p := Vector3(lerpf(-rx, rx, (i + 1) / 6.0), DECK[1] + 0.07, 0)
		DD._point(lead, p, Vector3(0.03, 0, 0), Vector3(0, 0, 0.03), p + Vector3(0, 0.3 if i % 2 == 0 else 0.2, 0), IRON_PALE, 4)
	# hip rolls (lead over the four hips), and the curb: a moulded band all round
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var pts := []
			for p: Array in MANSARD:
				pts.append(Vector3(sx * (FOOT.x - float(p[0])), float(p[1]) + 0.025, sz * (FOOT.y - float(p[0]))))
			DD._sweep(lead, pts, [0.035, 0.035, 0.035, 0.035], 5, Color(0.17, 0.17, 0.19))
			DD._sweep(lead, [Vector3(sx * (FOOT.x - 0.62), CURB + 0.06, sz * (FOOT.y - 0.62)), Vector3(sx * (FOOT.x - float(DECK[0])), DECK[1] + 0.02, sz * (FOOT.y - float(DECK[0])))], [0.03, 0.03], 5, Color(0.17, 0.17, 0.19))
	var ins: float = MANSARD[MANSARD.size() - 1][0]
	for band: Array in [[ins - 0.06, CURB - 0.06, CURB, Color(0.2, 0.19, 0.2)], [ins - 0.1, CURB, CURB + 0.08, Color(0.25, 0.24, 0.25)]]:
		var hx: float = FOOT.x - float(band[0])
		var hz: float = FOOT.y - float(band[0])
		_ring_band(lead, hx, hz, band[1], band[2], band[3])


static func _slate_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, c1: Color, c2: Color, out: Vector3) -> void:
	# (the second colour rides in UV2 and alpha; the first in the colour)
	var col := Color(c2.r, c2.g, c2.b, c1.b)
	var uv2 := Vector2(c1.r, c1.g)
	for tri: Array in [[a, b, c, ua, ub, uc], [a, c, d, ua, uc, ud]]:
		var p0: Vector3 = tri[0]
		var p1: Vector3 = tri[1]
		var p2: Vector3 = tri[2]
		var q0: Vector2 = tri[3]
		var q1: Vector2 = tri[4]
		var q2: Vector2 = tri[5]
		if (p1 - p0).cross(p2 - p0).dot(out) > 0.0:
			var tp := p1
			p1 = p2
			p2 = tp
			var tq := q1
			q1 = q2
			q2 = tq
		for e: Array in [[p0, q0], [p1, q1], [p2, q2]]:
			st.set_color(col)
			st.set_uv(e[1])
			st.set_uv2(uv2)
			st.add_vertex(e[0])


# A band round a rectangle (half sizes hx, hz) from y0 to y1: its four outer faces, top and bottom.
static func _ring_band(st: SurfaceTool, hx: float, hz: float, y0: float, y1: float, col: Color, th := 0.12) -> void:
	DD._flat(st)
	for side in 4:
		var n := [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][side] as Vector3
		var along := n.cross(Vector3.UP) * -1.0
		var hl := hx if absf(n.z) > 0.5 else hz
		var dd := hz if absf(n.z) > 0.5 else hx
		var a := n * dd - along * hl
		var b := n * dd + along * hl
		var ai := n * (dd - th) - along * (hl - th)
		var bi := n * (dd - th) + along * (hl - th)
		DD._q(st, a + Vector3(0, y0, 0), b + Vector3(0, y0, 0), b + Vector3(0, y1, 0), a + Vector3(0, y1, 0), col, n)
		DD._q(st, a + Vector3(0, y1, 0), b + Vector3(0, y1, 0), bi + Vector3(0, y1, 0), ai + Vector3(0, y1, 0), col.lightened(0.05), Vector3.UP)
		DD._q(st, a + Vector3(0, y0, 0), b + Vector3(0, y0, 0), bi + Vector3(0, y0, 0), ai + Vector3(0, y0, 0), col.darkened(0.2), Vector3.DOWN)


# The mansard's y (and how far in it is) at height y on its steep slope.
static func _inset_at(y: float) -> float:
	for i in MANSARD.size() - 1:
		var a: Array = MANSARD[i]
		var b: Array = MANSARD[i + 1]
		if y <= float(b[1]):
			return lerpf(a[0], b[0], clampf((y - float(a[1])) / (float(b[1]) - float(a[1])), 0.0, 1.0))
	return MANSARD[MANSARD.size() - 1][0]


# Two dormers in the front slope: slate-hung cheeks, a pointed hood with a horn curling from each eave, and in
# each a round-headed window that is an eye (a slit pupil in an ember iris: they look down the street).
static func _dormers(k: Dictionary, look: int) -> void:
	var sl := _st(k, "ds_slate")
	var c1 := Color(SLATES[look][0])
	var c2 := Color(SLATES[look][1])
	var paint := _st(k, "paint")
	var pc := Color(PAINT[look]).darkened(0.1)
	var eye := _st(k, "ds_eye")
	var iron := _st(k, "iron")
	var hw := 0.6
	var zf := FOOT.y + 0.02
	var y0 := 5.02
	var ye := 6.22
	var apex := 6.95
	var zb := 1.9   # (the hood runs back until the upper slope has swallowed its ridge)
	for cx: float in DORMERS:
		# cheeks (each side, from the front back into the slope), slated
		for sx: float in [-1.0, 1.0]:
			var x := cx + sx * hw
			var ztop := FOOT.y - _inset_at(ye)
			_slate_tri(sl, Vector3(x, y0, zf), Vector3(x, ye, zf), Vector3(x, ye, ztop - 0.05), c1, c2, Vector3(sx, 0, 0))
			_slate_tri(sl, Vector3(x, y0, zf), Vector3(x, ye, ztop - 0.05), Vector3(x, y0, FOOT.y - _inset_at(y0) - 0.02), c1, c2, Vector3(sx, 0, 0))
		# the front: a painted frame round the window, slates above it under the hood
		var wy0 := y0 + 0.12
		var wy1 := ye - 0.02
		var r := hw - 0.14
		DD._box(paint, Vector3(cx, (y0 + wy1) * 0.5 + 0.02, zf - 0.03), Vector3(hw * 2.0 + 0.02, wy1 - y0 + 0.06, 0.1), pc)
		DD._box(paint, Vector3(cx, y0 + 0.04, zf + 0.05), Vector3(hw * 2.0 + 0.16, 0.08, 0.16), pc.lightened(0.08))
		# the eye: a round pane (Ted, Dec 9, S9: round, not a round-headed window), UV -1..1 across and up
		var n := 28
		var rr := r - 0.02
		var mid := Vector3(cx, (wy0 + wy1) * 0.5 - 0.02, zf + 0.025)
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var p := mid + Vector3(cos(a0), sin(a0), 0) * rr
			var q := mid + Vector3(cos(a1), sin(a1), 0) * rr
			DD._t(eye, mid, p, q, Color.WHITE, Vector3.BACK, Vector2.ZERO, Vector2(cos(a0), sin(a0)), Vector2(cos(a1), sin(a1)))
		# its frame: a round painted surround the pane sits back in, an iron ring round it (the hood's shadow does the
		# brow; the shader its lid)
		DD._lathe(paint, [[rr + 0.11, 0.0], [rr + 0.11, 0.03], [rr + 0.005, 0.03], [rr + 0.005, 0.0]], mid + Vector3(0, 0, -0.005), n, pc.lightened(0.05), Basis(Vector3.RIGHT, PI * 0.5))
		DD._ring(iron, mid + Vector3(0, 0, 0.028), Vector3.RIGHT, Vector3.UP, rr + 0.03, 0.022, IRON, n, 4)
		# slates on the front above the frame, up into the hood's gable
		_slate_tri(sl, Vector3(cx - hw, ye, zf), Vector3(cx + hw, ye, zf), Vector3(cx, apex - 0.05, zf), c1, c2, Vector3.BACK)
		# the hood: two slated planes from the eaves to the apex, back into the roof, with a lead ridge
		for sx: float in [-1.0, 1.0]:
			var e0 := Vector3(cx + sx * (hw + 0.14), ye - 0.1, zf + 0.22)
			var a0 := Vector3(cx, apex + 0.02, zf + 0.22)
			var e1 := Vector3(cx + sx * (hw + 0.14), ye - 0.1, zb)
			var a1 := Vector3(cx, apex + 0.02, zb)
			var out := (a0 - e0).cross(Vector3.FORWARD) * sx
			if out.y < 0.0:
				out = -out
			_slate_quad(sl, e0, a0, a1, e1, Vector2(0, 0), Vector2(0, e0.distance_to(a0)), Vector2(zf - zb, e0.distance_to(a0)), Vector2(zf - zb, 0), c1, c2, out)
			# underneath (dark boards) and the barge board along its front edge
			DD._q(_st(k, "wood"), e0 + Vector3(0, -0.04, 0), a0 + Vector3(0, -0.04, 0), a1 + Vector3(0, -0.04, 0), e1 + Vector3(0, -0.04, 0), Color(0.12, 0.08, 0.06), -out)
			# the 4 cm between them closed along the eave and up the front (from the street the slates' undersides
			# showed through there: Dec 9 sweep)
			var dn := Vector3(0, -0.04, 0)
			DD._q(_st(k, "wood"), e0, e1, e1 + dn, e0 + dn, Color(0.12, 0.08, 0.06), Vector3(sx, 0, 0))
			DD._q(_st(k, "wood"), e0, a0, a0 + dn, e0 + dn, Color(0.12, 0.08, 0.06), Vector3.BACK)
			DD._block(_st(k, "wood"), e0 + Vector3(0, -0.06, 0.02), Vector2(0.04, 0.03), a0 + Vector3(0, -0.06, 0.02), Vector2(0.04, 0.03), pc, Basis(Vector3.RIGHT, (a0 - e0).normalized(), Vector3.RIGHT.cross((a0 - e0).normalized())), true)
			# a horn curling out and up from the eave
			var root := e0 + Vector3(sx * 0.02, 0.0, -0.06)
			var hp := []
			var hr := []
			for j in 11:
				var u := j / 10.0
				var ang := u * 2.6
				hp.append(root + Vector3(sx * (0.06 + 0.3 * sin(ang * 0.9)), 0.42 * sin(ang * 0.55) - 0.12 * u * u, 0.18 * (1.0 - cos(ang)) * 0.6))
				hr.append(maxf(0.065 * pow(1.0 - u, 0.9), 0.004))
			DD._sweep(_st(k, "horn"), hp, hr, 8, BONE.darkened(0.1), {"side": Vector3.UP})
		DD._sweep(iron, [Vector3(cx, apex + 0.07, zf + 0.25), Vector3(cx, apex + 0.07, zb)], [0.035, 0.035], 4, IRON_PALE, {"hard": true})
		DD._iron_spike(iron, Vector3(cx, apex + 0.08, zf + 0.2), 0.55, Basis(), cx, 0.045)


static func _slate_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, c1: Color, c2: Color, out: Vector3) -> void:
	var ax := out.cross(Vector3.UP).normalized() if absf(out.y) < 0.9 else Vector3.RIGHT
	var f := func(p: Vector3) -> Vector2: return Vector2(p.dot(ax), p.y)
	var col := Color(c2.r, c2.g, c2.b, c1.b)
	var uv2 := Vector2(c1.r, c1.g)
	var p := [a, b, c]
	if (b - a).cross(c - a).dot(out) > 0.0:
		p = [a, c, b]
	for v: Vector3 in p:
		st.set_color(col)
		st.set_uv(f.call(v))
		st.set_uv2(uv2)
		st.add_vertex(v)


# Iron cresting on the curb: a rail on posts, a spike every half metre (long and short in turn), a bigger finial
# at each corner.
static func _cresting(k: Dictionary) -> void:
	var st := _st(k, "iron")
	var ins: float = MANSARD[MANSARD.size() - 1][0] + 0.06
	var hx: float = FOOT.x - ins
	var hz: float = FOOT.y - ins
	var y := CURB + 0.08
	var corners := [Vector3(-hx, y, hz), Vector3(hx, y, hz), Vector3(hx, y, -hz), Vector3(-hx, y, -hz)]
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		DD._sweep(st, [a + Vector3(0, 0.22, 0), b + Vector3(0, 0.22, 0)], [0.016, 0.016], 4, IRON, {"hard": true})
		DD._sweep(st, [a + Vector3(0, 0.04, 0), b + Vector3(0, 0.04, 0)], [0.018, 0.018], 4, IRON, {"hard": true})
		var ln := a.distance_to(b)
		var cnt := int(ln / 0.5)
		for j in range(1, cnt):
			var p := a.lerp(b, float(j) / cnt)
			var tall := 0.42 if j % 2 == 0 else 0.27
			DD._sweep(st, [p, p + Vector3(0, tall - 0.06, 0)], [0.012, 0.012], 4, IRON, {"hard": true})
			var tip := p + Vector3(0, tall + 0.1, 0)
			DD._point(st, p + Vector3(0, tall - 0.07, 0), Vector3(0.035, 0, 0), Vector3(0, 0, 0.035), tip, IRON_PALE, 4)
			if j % 2 == 0:   # (barbed: two hooks back down off the long ones)
				var side := (b - a).normalized()
				for s: float in [-1.0, 1.0]:
					DD._point(st, p + Vector3(0, tall - 0.04, 0), Vector3(0, 0.02, 0), side.cross(Vector3.UP) * 0.012, p + Vector3(0, tall - 0.12, 0) + side * s * 0.07, IRON_PALE, 3)
		DD._iron_spike(st, a, 0.75, Basis(), float(i) * 1.7, 0.05)


# A pair of great horns on the deck, facing the street, between them a forged finial.
static func _horns(k: Dictionary) -> void:
	var st := _st(k, "horn")
	var z := 2.7
	var top := CURB + (DECK[1] - CURB) * (FOOT.y - float(MANSARD[MANSARD.size() - 1][0]) - z) / (FOOT.y - float(MANSARD[MANSARD.size() - 1][0]))
	for sx: float in [-1.0, 1.0]:
		# out, up and forward, the tips turned in: a bezier
		var root := Vector3(sx * 1.15, top - 0.12, z)
		var c1 := root + Vector3(sx * 0.55, 0.5, 0.1)
		var c2 := root + Vector3(sx * 1.1, 1.05, 0.3)
		var tip := root + Vector3(sx * 0.6, 1.6, 0.65)
		var pts := []
		var radii := []
		for j in 15:
			var u := j / 14.0
			var v := 1.0 - u
			pts.append(root * v * v * v + c1 * 3.0 * v * v * u + c2 * 3.0 * v * u * u + tip * u * u * u)
			radii.append(maxf(0.2 * pow(1.0 - u, 0.85), 0.006))
		DD._sweep(st, pts, radii, 10, BONE.darkened(0.15), {"side": Vector3.UP})
		# an iron collar where it comes through the slates
		var d0: Vector3 = ((pts[2] as Vector3) - (pts[1] as Vector3)).normalized()
		var a := d0.cross(Vector3.UP).normalized()
		var ring_at: Vector3 = (pts[1] as Vector3).lerp(pts[2], 0.6)
		var rr: float = lerpf(radii[1], radii[2], 0.6) + 0.02
		DD._ring(_st(k, "iron"), ring_at, a, d0.cross(a), rr, 0.03, IRON, 12, 4)


# The name, "SIN & SUNDRIES", in forged iron letters still glowing from the fire, on pins off the fascia; a gilt
# bead round the fascia.
const GLYPHS := {
	"S": [0.6, [[[0.55, 0.84], [0.42, 0.98], [0.18, 0.97], [0.05, 0.8], [0.12, 0.62], [0.32, 0.5], [0.5, 0.38], [0.56, 0.18], [0.44, 0.03], [0.2, 0.0], [0.03, 0.14]]]],
	"I": [0.26, [[[0.13, 0.0], [0.13, 1.0]], [[0.0, 0.97], [0.26, 1.04]], [[0.0, -0.03], [0.26, 0.04]]]],
	"N": [0.7, [[[0.07, -0.02], [0.07, 1.0]], [[0.04, 1.02], [0.36, 0.5], [0.66, -0.02]], [[0.64, 0.0], [0.64, 1.04]]]],
	"&": [0.74, [[[0.72, 0.0], [0.48, 0.25], [0.28, 0.52], [0.22, 0.78], [0.32, 0.97], [0.47, 0.94], [0.5, 0.78], [0.4, 0.62], [0.16, 0.44], [0.05, 0.22], [0.16, 0.04], [0.36, 0.0], [0.56, 0.12], [0.7, 0.36]]]],
	"U": [0.66, [[[0.06, 1.03], [0.07, 0.3], [0.16, 0.06], [0.33, 0.0], [0.5, 0.06], [0.59, 0.3], [0.6, 1.03]], [[0.6, 0.12], [0.68, -0.03]]]],
	"D": [0.66, [[[0.08, -0.02], [0.08, 1.02]], [[0.06, 1.0], [0.36, 0.98], [0.56, 0.8], [0.62, 0.5], [0.56, 0.2], [0.36, 0.02], [0.06, 0.0]]]],
	"R": [0.64, [[[0.08, -0.03], [0.08, 1.02]], [[0.06, 1.0], [0.38, 0.98], [0.55, 0.86], [0.55, 0.64], [0.38, 0.52], [0.08, 0.5]], [[0.3, 0.5], [0.48, 0.24], [0.66, -0.03]]]],
	"E": [0.56, [[[0.08, -0.02], [0.08, 1.02]], [[0.06, 1.0], [0.5, 1.0], [0.56, 0.9]], [[0.08, 0.52], [0.38, 0.52]], [[0.06, 0.0], [0.5, 0.0], [0.58, 0.1]]]],
	" ": [0.36, []],
}


static func _sign(k: Dictionary) -> void:
	var st := _st(k, "iron")
	var fire := _st(k, "ds_fire")   # (Ted, Dec 7: "add some fire or change it to a more fiery color": molten, and burning)
	var flames := _st(k, "ds_flame")
	var frng := RandomNumberGenerator.new()
	frng.seed = 6617
	var tongue := 0   # (each tongue a few mm behind its neighbours: none share a plane)
	var txt := "SIN & SUNDRIES"
	var h := 0.46
	var gap := 0.13
	var total := 0.0
	for ch in txt:
		total += float(GLYPHS[ch][0]) + gap
	total -= gap
	var x := -total * h * 0.5
	var base := Vector3(0, (FASCIA[0] + FASCIA[1]) * 0.5 - h * 0.5, D * 0.5 + 0.145)
	for ch in txt:
		var g: Array = GLYPHS[ch]
		var lines := []   # (the letter's strokes as drawn, glyph units: where its top edge is)
		for stroke: Array in g[1]:
			var raw := []
			for p: Array in stroke:
				raw.append(Vector2(p[0], p[1]))
			var pts := []
			if raw.size() == 2:
				for j in 5:
					pts.append((raw[0] as Vector2).lerp(raw[1], j / 4.0))
			else:
				for i in raw.size() - 1:
					var a: Vector2 = raw[maxi(i - 1, 0)]
					var b2: Vector2 = raw[i]
					var c: Vector2 = raw[i + 1]
					var d: Vector2 = raw[mini(i + 2, raw.size() - 1)]
					for j in 2:
						pts.append(b2.cubic_interpolate(c, a, d, j / 2.0))
				pts.append(raw[raw.size() - 1])
			lines.append(pts)
			var p3 := []
			var rr := []
			for j in pts.size():
				var q: Vector2 = pts[j]
				var u := float(j) / (pts.size() - 1)
				p3.append(base + Vector3(x + q.x * h, q.y * h, 0.0))
				# (a broad nib held at an angle: thick down the stems, thin across; drawn out to thorns at both ends)
				var dq: Vector2 = (pts[mini(j + 1, pts.size() - 1)] as Vector2) - (pts[maxi(j - 1, 0)] as Vector2)
				var nib := 0.3 + 0.7 * absf(sin(atan2(dq.y, dq.x) + 0.6))
				rr.append(h * 0.08 * nib * (0.3 + 0.7 * sin(PI * clampf(u * 1.12 - 0.06, 0.0, 1.0))))
			DD._sweep(fire, p3, rr, 4, HOT, {"hard": true, "side": Vector3.BACK, "squash": Vector2(1.0, 0.55)})
			var mid: Vector3 = p3[p3.size() / 2]
			DD._sweep(st, [mid + Vector3(0, 0, -0.04), mid], [0.006, 0.006], 4, IRON)
		# flames licking up off the letter's top edge (Ted, Dec 9, S11: "the fires only occur where the actual letters
		# are... follow along the top line/curve"): every 6 cm across it, rooted just under the topmost stroke there
		# (its crossbar, the crown of its curve, a diagonal's edge), none where there is no letter; each its own time
		var gw := float(g[0]) * h
		if gw > 0.0 and ch != " ":
			var nt := maxi(2, int(round(gw / 0.06)))
			for i in nt:
				var gx := (float(i) + 0.5) / nt * float(g[0]) + frng.randf_range(-0.008, 0.008)
				var top := _top_at(lines, gx)
				if top < 0.6:   # (only along the letters' upper edge: not in the bowl of a U, down an N's diagonal, on an &'s tail)
					continue
				var fw := frng.randf_range(0.07, 0.1)
				var fh := frng.randf_range(0.13, 0.21) * (0.75 + 0.25 * top)
				# (the lowest third of a tongue is faded in by the shader: that much of it goes behind the stroke)
				_flame(flames, base + Vector3(x + gx * h, top * h - fh * 0.24, -0.005 - 0.004 * (tongue % 3)), fw, fh, frng.randf())
				tongue += 1
		x += (float(g[0]) + gap) * h
	# the gilt bead round the fascia, and a gilt spike-ended bar under the name
	var gilt := _st(k, "ds_gilt")
	var z := D * 0.5 + 0.108
	var y0: float = FASCIA[0] + 0.05
	var y1: float = FASCIA[1] - 0.04
	# (four square bars meeting at the corners: swept round as one loop, its corners folded over, Dec 9 sweep)
	DD._box(gilt, Vector3(0.0, y0, z), Vector3(9.82, 0.02, 0.02), GILT)
	DD._box(gilt, Vector3(0.0, y1, z), Vector3(9.82, 0.02, 0.02), GILT)
	for sx: float in [-1.0, 1.0]:
		DD._box(gilt, Vector3(sx * 4.9, (y0 + y1) * 0.5, z - 0.001), Vector3(0.02, y1 - y0 - 0.02, 0.018), GILT)
	for sx: float in [-1.0, 1.0]:
		var e := Vector3(sx * (total * h * 0.5 + 0.28), (FASCIA[0] + FASCIA[1]) * 0.5, z + 0.01)
		DD._point(gilt, e, Vector3(0, 0.07, 0), Vector3(0, 0, 0.015), e + Vector3(sx * 0.32, 0, 0), GILT, 4)
		DD._point(gilt, e, Vector3(0, 0.07, 0), Vector3(0, 0, 0.015), e - Vector3(sx * 0.12, 0, 0), GILT, 4)


# The highest point of a letter's strokes at gx (glyph units), or -10 if no stroke passes there (a stroke counts
# a little past its ends: it has thickness).
static func _top_at(lines: Array, gx: float) -> float:
	var best := -10.0
	for pts: Array in lines:
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			if gx < minf(a.x, b.x) - 0.03 or gx > maxf(a.x, b.x) + 0.03:
				continue
			var y := maxf(a.y, b.y) if absf(b.x - a.x) < 0.0001 else lerpf(a.y, b.y, clampf((gx - a.x) / (b.x - a.x), 0.0, 1.0))
			best = maxf(best, y)
	return best


# One flame tongue: a quad standing in the sign's plane facing the street (FLAME draws the fire on it; the colour's
# red is its own time, so no two tongues flicker together).
static func _flame(st: SurfaceTool, at: Vector3, w: float, ht: float, phase: float) -> void:
	var c := Color(phase, 0.0, 0.0, 1.0)
	var a := at + Vector3(-w * 0.5, 0, 0)
	var b := at + Vector3(w * 0.5, 0, 0)
	var vs := [a, b, b + Vector3(0, ht, 0), a + Vector3(0, ht, 0)]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for j: int in [0, 1, 2, 0, 2, 3]:
		st.set_color(c)
		st.set_normal(Vector3.BACK)
		st.set_uv(uvs[j])
		st.add_vertex(vs[j])


# The awnings are bat wings: five finger bones fanning out from a knuckle under the fascia, a leathery membrane
# between them, scalloped where it hangs between the tips, a claw on the thumb.
static func _awnings(k: Dictionary, look: int) -> void:
	var bone := _st(k, "bone")
	var skin := _st(k, "leather")
	var lc := Color(LEATHER[look])
	var zw := D * 0.5 + 0.12
	for cx: float in WIN_X:
		var knuckle := Vector3(cx, FASCIA[0] - 0.08, zw + 0.06)
		var fingers := []
		for i in 5:
			var f := (i - 2) / 2.0
			var tip := Vector3(cx + f * 1.86, 2.78 + 0.12 * f * f, zw + 1.12 - 0.36 * f * f)
			var start := knuckle + Vector3(f * 0.22, 0.0, 0.0)
			var pts := []
			for j in 7:
				var u := j / 6.0
				var p := start.lerp(tip, u) + Vector3(0, 0.14 * sin(PI * u * 0.9), 0)
				pts.append(p)
			fingers.append(pts)
			var radii := []
			for j in 7:
				radii.append(0.034 - 0.022 * j / 6.0 + (0.008 if j == 3 else 0.0))
			DD._sweep(bone, pts, radii, 5, BONE.darkened(0.12))
			DD._blob(bone, pts[3], Vector3.ONE * 0.026, BONE.darkened(0.1), {"lat": 3, "lon": 5})
			var dir: Vector3 = (pts[6] - pts[5]).normalized()
			DD._fang(_st(k, "tooth"), pts[6], dir, Vector3.DOWN, 0.1, 0.012, Color(0.2, 0.17, 0.14), false, 3, 4)
		DD._blob(bone, knuckle, Vector3(0.12, 0.08, 0.07), BONE.darkened(0.15), {"lat": 5, "lon": 8, "lump": 0.15, "seed": cx})
		# the membrane, both faces
		var rows := 4
		var cols := 4
		for i in 4:
			var A: Array = fingers[i]
			var B: Array = fingers[i + 1]
			var grid := []
			for r in rows + 1:
				var t := float(r) / rows
				var ta := t * 6.0
				var ia := mini(int(ta), 5)
				var pa: Vector3 = (A[ia] as Vector3).lerp(A[ia + 1], ta - ia)
				var pb: Vector3 = (B[ia] as Vector3).lerp(B[ia + 1], ta - ia)
				var row := []
				for c in cols + 1:
					var s := float(c) / cols
					var p := pa.lerp(pb, s)
					var scallop := sin(PI * s) * pow(t, 3.0)
					p = p.lerp(knuckle, 0.28 * scallop) + Vector3(0, -0.05 * sin(PI * s) * sin(PI * t), 0)
					row.append(p)
				grid.append(row)
			# (each face moved off the middle along its corner's own normal, shared by the quads round it: moved
			# along each quad's own, neighbours parted in slits you could see through, Dec 9 sweep)
			var ups := []
			for r in rows + 1:
				var urow := []
				for c in cols + 1:
					urow.append(Vector3.ZERO)
				ups.append(urow)
			for r in rows:
				for c in cols:
					var qn: Vector3 = ((grid[r][c + 1] as Vector3) - grid[r][c]).cross((grid[r + 1][c] as Vector3) - grid[r][c]).normalized()
					if qn.y < 0.0:
						qn = -qn
					for e: Vector2i in [Vector2i(r, c), Vector2i(r, c + 1), Vector2i(r + 1, c + 1), Vector2i(r + 1, c)]:
						ups[e.x][e.y] += qn
			DD._grp(skin)
			for r in rows:
				for c in cols:
					var a: Vector3 = grid[r][c]
					var b: Vector3 = grid[r][c + 1]
					var cc: Vector3 = grid[r + 1][c + 1]
					var d: Vector3 = grid[r + 1][c]
					var ua: Vector3 = (ups[r][c] as Vector3).normalized() * 0.003
					var ub: Vector3 = (ups[r][c + 1] as Vector3).normalized() * 0.003
					var uc: Vector3 = (ups[r + 1][c + 1] as Vector3).normalized() * 0.003
					var ud: Vector3 = (ups[r + 1][c] as Vector3).normalized() * 0.003
					var up := (ua + ub + uc + ud).normalized()
					DD._q(skin, a + ua, b + ub, cc + uc, d + ud, lc, up)
					DD._q(skin, a - ua, b - ub, cc - uc, d - ud, lc.darkened(0.25), -up)
					if r == 0:   # (its edge by the knuckle, where no bone covers the 6 mm between the faces)
						DD._q(skin, a + ua, b + ub, b - ub, a - ua, lc.darkened(0.2), a - d)
			# its hem: a thin rolled edge (no knife-edge showing from below)
			var hem := []
			for c in cols + 1:
				hem.append(grid[rows][c])
			DD._sweep(skin, hem, hem.map(func(_p): return 0.006), 4, lc.darkened(0.2), {"open": true})


# The doors (DoorKit draws frames, leaves, hinges and handles: _doors()), and what this shop adds to the front pair:
# iron spear bars over each glass light on the street face, a fanged knocker on each, a skull wedged under the left
# leaf's free end, a hook back to the right-hand display floor's end.
static func _door_work(k: Dictionary, look: int) -> void:
	var doors := _doors(look)
	# (Ted, Dec 10, T3: "This vertical yellow/golden rectangle on the demon corner shop door can go": the shop pair's
	# flush bolt plates, the only brass DoorKit draws on a ring-handled pair. Drawn into a bucket of their own here and
	# thrown away; the standing leaf's edge is whole under them.)
	(doors[0] as Dictionary)["mats"] = ((doors[0] as Dictionary)["mats"] as Dictionary).duplicate()
	doors[0]["mats"]["brass"] = "ds_no_brass"
	for dd: Dictionary in doors:
		DK.draw(k, dd)
	k.erase("ds_no_brass")
	var d: Dictionary = doors[0]
	var iron := _st(k, "iron")
	var A0: float = d["A0"]
	var A1: float = d["A1"]
	var RS: float = d["RS"]
	var RB: float = d["RB"]
	var lh: float = d["lh"]
	var sw := 0.11   # (DoorKit's glazed stiles and rails)
	var g0 := float(d["knob_h"]) - float(d["bottom"]) - 0.05 + 0.08
	var g1 := lh - 0.1
	for lf: Dictionary in d["L"]:
		var at := func(a: float, y: float, r: float) -> Vector3: return DK._lp(lf, a, y, r)
		var ad: Vector3 = lf["ad"]
		var rd: Vector3 = lf["rd"]
		var ro := RB - 0.012   # (the bars' middles, off the street face)
		# two flat ties across the stiles, the bars riveted to them, each ending in a spear point
		for ty: float in [g0 + 0.07, g0 + (g1 - g0) * 0.62]:
			DD._box(iron, at.call((A0 + A1) * 0.5, ty, RB - 0.004), Vector3(A1 - A0 - 0.1, 0.04, 0.008), IRON, DK._proper(Basis(ad, Vector3.UP, rd)))
		for i in 5:
			var a := lerpf(A0 + sw, A1 - sw, (i + 1) / 6.0)
			DD._sweep(iron, [at.call(a, g0 + 0.02, ro), at.call(a, g1 - 0.1, ro)], [0.008, 0.008], 4, IRON, {"hard": true})
			DD._point(iron, at.call(a, g1 - 0.1, ro), ad * 0.017, rd * 0.007, at.call(a, g1 - 0.03, ro), IRON_PALE, 4)
		# the knocker on the street face: a fanged iron mouth with a ring through it
		var kc: Vector3 = at.call(A1 - 0.24, 1.42, RB - 0.012)
		DD._blob(iron, kc, Vector3(0.065, 0.055, 0.022), IRON, {"lat": 4, "lon": 8}, DK._proper(Basis(ad, Vector3.UP, -rd)))
		for f2: float in [-1.0, 1.0]:
			DD._fang(_st(k, "tooth"), kc + ad * f2 * 0.024 + Vector3(0, -0.02, 0) - rd * 0.018, Vector3.DOWN, -rd, 0.045, 0.008, BONE, false, 4, 5)
		DD._ring(iron, kc + Vector3(0, -0.075, 0) - rd * 0.026, ad, Vector3.UP, 0.055, 0.008, IRON_PALE, 8, 3)
		if float(lf["hs"]) < 0.0:
			# a skull wedged under its free end, on the street side of it
			var sk := Transform3D(Basis(Vector3.UP, -PI * 0.5 + 0.3), at.call(A1 - 0.12, 0.0, RB - 0.13))
			sk.origin.y = FLOOR - DenSkull.on_surface(Vector3.DOWN, 2).y * 0.9
			DenSkull.skull(k, Transform3D(sk.basis.scaled(Vector3.ONE * 0.9), sk.origin), 1.0, 2)
		else:
			# a hook and eye from the swing face back to the display floor's end
			var e0: Vector3 = at.call(A1 - 0.06, 0.3, RS)
			var e1 := Vector3(1.1, e0.y, e0.z)
			DD._sweep(iron, [e0, e0.lerp(e1, 0.5) + Vector3(0, 0.02, 0), e1], [0.006, 0.006, 0.006], 4, IRON_PALE, {"open": true})
			DD._ring(iron, e1, Vector3(0, 0, 1), Vector3.UP, 0.015, 0.004, IRON, 6, 3)


# Iron on the plain walls: forged anchor plates where the beams' tie rods come through (a cross of spikes round
# a boss), and a downpipe at each back corner from a hopper under the cornice.
static func _wall_irons(k: Dictionary, look: int) -> void:
	var iron := _st(k, "iron")
	var paint := _st(k, "paint")
	var pc := Color(PAINT[look]).darkened(0.1)
	var hw := W * 0.5
	var hd := D * 0.5
	for sx: float in [-1.0, 1.0]:
		for z: float in BEAMS_Z:
			var c := Vector3(sx * (hw + 0.012), BEAM_Y + 0.17, z)
			var n := Vector3(sx, 0, 0)
			DD._blob(iron, c + n * 0.02, Vector3(0.03, 0.06, 0.06), IRON_PALE, {"lat": 3, "lon": 6})
			for d: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
				var ln := 0.4 if d.y != 0.0 else 0.28
				DD._point(iron, c, d.cross(n) * 0.055, n * 0.014, c + d * ln, IRON_PALE, 4)
	for sx: float in [-1.0, 1.0]:
		var top := Vector3(sx * (hw - 0.14), H - 0.32, -hd - 0.14)
		_hopper(k, top, 1.0, pc)
		var pts := [top + Vector3(0, -0.12, 0), top + Vector3(0, -2.0, 0), Vector3(top.x, 0.32, top.z), Vector3(top.x, 0.12, top.z - 0.14)]
		DD._sweep(paint, pts, [0.045, 0.045, 0.045, 0.05], 10, pc)
		# the shoe's mouth: dark inside its end (the sweep's cap is the shoe's own paint)
		var sd: Vector3 = (pts[3] - pts[2]).normalized()
		DD._lathe(_st(k, "soot"), [[0.038, 0.0], [0.0, 0.0]], pts[3] + sd * 0.0015, 10, IRON, Basis(sd.cross(Vector3.UP).normalized(), sd, sd.cross(sd.cross(Vector3.UP)).normalized()))
		for y: float in [1.0, 2.2, 3.4]:
			DD._ring(iron, Vector3(top.x, y, top.z), Vector3.RIGHT, Vector3.BACK, 0.05, 0.012, IRON_PALE, 8, 3)


# A rainwater hopper under the cornice (Ted, Dec 9, S10: seen from above, the old one was an open black hexagon): a
# round head with a rolled lip, painted inside as well as out, funnelling down to a dark throat; a lead outlet comes
# down into it from under the cornice. `top` is where the pipe below it hangs from, s its size.
static func _hopper(k: Dictionary, top: Vector3, s: float, pc: Color) -> void:
	var paint := _st(k, "paint")
	var p := func(r: float, y: float) -> Array: return [r * s, y * s]
	DD._lathe(paint, [p.call(0.05, -0.12), p.call(0.06, -0.08), p.call(0.13, 0.07), p.call(0.14, 0.1), p.call(0.145, 0.112), p.call(0.135, 0.122), p.call(0.122, 0.104), p.call(0.054, -0.03)], top, 16, pc)
	DD._lathe(_st(k, "soot"), [p.call(0.056, -0.03), p.call(0.0, -0.03)], top, 16, IRON)
	DD._block(_st(k, "iron"), Vector3(top.x, top.y + 0.03, -D * 0.5 - 0.1), Vector2(0.045, 0.035), Vector3(top.x, H + 0.04, -D * 0.5 - 0.1), Vector2(0.045, 0.035), Color(0.17, 0.17, 0.19), Basis(), false)


# The demon's tail out the back (Ted, Dec 9, S12: "a little 'demon tail' sticking out the back... functional/
# structural as well?"): the rainwater downpipe from the back cornice. It comes down the wall on iron brackets like
# any other, then at knee height it curls along the wall (down, up and over, Dec 10 c), ridged with iron vertebrae
# and a row of spines along its back, tapering, and its spade tip is the spout, turned out from the wall: it pours
# into a stone splash basin, so the water runs off away from the foundation.
const TAIL_X := 1.4

# The tail's middle line from the hopper down (building space) and its radius at each point.
static func _tail_curve() -> Array:
	var x := TAIL_X
	var z0 := -D * 0.5 - 0.16
	# (Ted, Dec 10 c: it stuck out "a small amount of foot print": so at knee height it stays flat on the wall, swings
	# down and sideways, curls back up, over and down again, and only the last hand's breadth turns out from the wall
	# so the spade still points out over a basin close in. The curl is a trap, not a hill: the head of water above
	# it still pushes it through.)
	var ctrl := [Vector3(x, H - 0.44, z0), Vector3(x, 3.1, z0), Vector3(x, 2.0, z0), Vector3(x, 1.25, z0),
		Vector3(x, 0.92, z0), Vector3(x + 0.1, 0.62, z0), Vector3(x + 0.32, 0.52, z0), Vector3(x + 0.52, 0.64, z0),
		Vector3(x + 0.6, 0.86, z0), Vector3(x + 0.72, 0.95, z0), Vector3(x + 0.85, 0.87, z0),
		Vector3(x + 0.9, 0.69, z0 - 0.06), Vector3(x + 0.9, 0.52, z0 - 0.16)]
	var pts := []
	for i in ctrl.size() - 1:
		var a: Vector3 = ctrl[maxi(i - 1, 0)]
		var b: Vector3 = ctrl[i]
		var c: Vector3 = ctrl[i + 1]
		var d: Vector3 = ctrl[mini(i + 2, ctrl.size() - 1)]
		var sub := 1 if i < 2 else 4   # (straight down the wall: no need of rings)
		for j in sub:
			pts.append(b.cubic_interpolate(c, a, d, float(j) / sub))
	pts.append(ctrl[ctrl.size() - 1])
	var total := 0.0
	var at := [0.0]
	for i in range(1, pts.size()):
		total += (pts[i] as Vector3).distance_to(pts[i - 1])
		at.append(total)
	var radii := []
	for i in pts.size():
		var u: float = float(at[i]) / total
		radii.append(0.058 + 0.022 * smoothstep(0.64, 0.74, u) - 0.05 * smoothstep(0.76, 1.0, u))   # (swells as it leaves the wall)
	return [pts, radii, at, total]


# What you bump into round the back: the tail's run out from the wall and the basin under its tip.
static func _tail_shapes(b) -> void:
	var tc := _tail_curve()
	var pts: Array = tc[0]
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for p: Vector3 in pts:
		if p.y < 1.05:
			lo = lo.min(p - Vector3.ONE * 0.06)
			hi = hi.max(p + Vector3.ONE * 0.06)
	b.cbox((lo + hi) * 0.5, hi - lo)
	var bc := _tail_basin()
	b.cbox(bc + Vector3(0, 0.075, 0), Vector3(0.64, 0.15, 0.64))


# Where the splash basin stands: under the spade's point.
static func _tail_basin() -> Vector3:
	var tc := _tail_curve()
	var pts: Array = tc[0]
	var e: Vector3 = pts[pts.size() - 1]
	var t: Vector3 = (e - (pts[pts.size() - 2] as Vector3)).normalized()
	var tip := e + t * 0.3
	return Vector3(tip.x, 0.0, tip.z)


static func _tail(k: Dictionary, look: int) -> void:
	var paint := _st(k, "paint")
	var iron := _st(k, "iron")
	var pc := Color(PAINT[look]).darkened(0.05)
	var tc := _tail_curve()
	var pts: Array = tc[0]
	var radii: Array = tc[1]
	var at: Array = tc[2]
	var total: float = tc[3]
	_hopper(k, pts[0] + Vector3(0, 0.12, 0), 1.15, pc)
	DD._sweep(paint, pts, radii, 10, pc, {"col": func(u: float) -> Color: return pc.lerp(Color(0.36, 0.03, 0.03), smoothstep(0.6, 0.75, u)).darkened(0.25 * smoothstep(0.8, 1.0, u)), "side": Vector3.BACK})
	var tan := func(i: int) -> Vector3: return ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
	var pos_at := func(s: float) -> Array:   # [point, tangent, radius] at distance s along it
		for i in range(1, pts.size()):
			if float(at[i]) >= s or i == pts.size() - 1:
				var f := clampf((s - float(at[i - 1])) / maxf(float(at[i]) - float(at[i - 1]), 0.0001), 0.0, 1.0)
				return [(pts[i - 1] as Vector3).lerp(pts[i], f), (tan.call(i - 1) as Vector3).lerp(tan.call(i), f).normalized(), lerpf(radii[i - 1], radii[i], f)]
		return [pts[0], Vector3.DOWN, radii[0]]
	# brackets holding it to the wall while it is a pipe
	for y: float in [1.55, 2.65, 3.7]:
		var c := Vector3(TAIL_X, y, (pts[0] as Vector3).z)
		DD._ring(iron, c, Vector3.RIGHT, Vector3.BACK, 0.066, 0.011, IRON_PALE, 10, 3)
		DD._box(iron, c + Vector3(0, 0, 0.1), Vector3(0.03, 0.04, 0.1), IRON)
		DD._box(iron, Vector3(TAIL_X, y, -D * 0.5 - 0.009), Vector3(0.1, 0.13, 0.018), IRON_PALE)
	# and one strap round the bottom of its curl, holding it to the wall
	var lo := 0
	for i in pts.size():
		if (pts[i] as Vector3).x < TAIL_X + 0.45 and (pts[i] as Vector3).y < (pts[lo] as Vector3).y:
			lo = i
	var lc: Vector3 = pts[lo]
	DD._ring(iron, lc, Vector3.UP, Vector3.BACK, float(radii[lo]) + 0.008, 0.011, IRON_PALE, 10, 3)
	DD._box(iron, Vector3(lc.x, lc.y, (lc.z - D * 0.5) * 0.5), Vector3(0.04, 0.03, absf(lc.z + D * 0.5) - 0.02), IRON)
	DD._box(iron, Vector3(lc.x, lc.y, -D * 0.5 - 0.009), Vector3(0.13, 0.1, 0.018), IRON_PALE)
	# its back: a spine every 26 cm, raked toward the tip; once it leaves the wall an iron vertebra between each
	var s := 0.18
	var n := 0
	while s < total - 0.12:
		var e: Array = pos_at.call(s)
		var p: Vector3 = e[0]
		var t: Vector3 = e[1]
		var r: float = e[2]
		var dorsal := Vector3(0, 0.7, -1.0)
		dorsal = (dorsal - t * dorsal.dot(t)).normalized()
		var side := t.cross(dorsal).normalized()
		var ln := 0.055 + (0.025 if n % 2 == 0 else 0.0)
		DD._point(iron, p + dorsal * r * 0.75, t * 0.028, side * 0.012, p + dorsal * (r + ln) + t * 0.035, IRON_PALE, 4)
		if p.y < 1.0:
			DD._ring(iron, p - t * 0.13, side, dorsal, r + 0.004, 0.009, IRON, 10, 3)
		s += 0.26
		n += 1
	# the spade: a flat, faceted arrowhead on the tip, barbed back at the neck; a dark slot underneath where the
	# water comes out
	var e2: Vector3 = pts[pts.size() - 1]
	var t2: Vector3 = tan.call(pts.size() - 1)
	var sd := t2.cross(Vector3.UP).normalized()
	var nn := sd.cross(t2).normalized()
	var outline := [Vector2(-0.01, 0.0), Vector2(-0.005, 0.03), Vector2(-0.035, 0.075), Vector2(-0.012, 0.112), Vector2(0.04, 0.118), Vector2(0.1, 0.085), Vector2(0.165, 0.04), Vector2(0.22, 0.0)]
	var ring := []
	for q: Vector2 in outline:
		ring.append(e2 + (t2 * q.x + sd * q.y) * 1.5)
	for i in range(outline.size() - 2, 0, -1):
		var q: Vector2 = outline[i]
		ring.append(e2 + (t2 * q.x - sd * q.y) * 1.5)
	var mid := e2 + t2 * 0.1
	DD._flat(paint)
	var spade := pc.darkened(0.3)
	for side2: float in [-1.0, 1.0]:
		var apex := mid + nn * side2 * 0.034
		for i in ring.size():
			var a: Vector3 = ring[i]
			var b: Vector3 = ring[(i + 1) % ring.size()]
			DD._t(paint, apex, a, b, spade.lightened(0.04 * side2), ((a + b) * 0.5 - mid).normalized() * 0.4 + nn * side2)
	DD._lathe(_st(k, "soot"), [[0.022, 0.0], [0.0, 0.0]], e2 + t2 * 0.06 - nn * 0.0228, 8, IRON, Basis(sd, -nn, t2))
	# the splash basin: a dressed-stone bowl with rainwater standing in it
	var bc := _tail_basin()
	DD._lathe(_st(k, "stone"), [[0.3, 0.0], [0.32, 0.03], [0.31, 0.12], [0.285, 0.15], [0.255, 0.145], [0.235, 0.085], [0.0, 0.07]], bc, 20, STONE.darkened(0.15))
	DD._lathe(_st(k, "wet"), [[0.245, 0.11], [0.0, 0.11]], bc, 20, Color(0.12, 0.14, 0.15))


# Over the doorway: a row of fangs hanging from the head (the Den's maw, a shop's worth of it), and the fanlight:
# glass behind an iron sunburst of spikes.
static func _door_head(k: Dictionary) -> void:
	var hd := D * 0.5
	var tooth := _st(k, "tooth")
	var lens := [0.16, 0.24, 0.13, 0.3, 0.14, 0.22, 0.12]
	for i in lens.size():
		var x := lerpf(-0.84, 0.84, i / 6.0)
		DD._fang(tooth, Vector3(x, DOOR_T - 0.035, hd + 0.03), Vector3(0, -1, 0.08), Vector3(0, 0, 1) * 0.3, lens[i], 0.028 + 0.01 * float(lens[i]) / 0.3, BONE.lightened(0.05), i == 4, 6, 6)
	# a ridge of iron the fangs grow from, along the head
	DD._block(_st(k, "iron"), Vector3(-0.96, DOOR_T - 0.05, hd + 0.03), Vector2(0.04, 0.06), Vector3(0.96, DOOR_T - 0.05, hd + 0.03), Vector2(0.04, 0.06), IRON, Basis(Vector3.UP, Vector3.RIGHT, Vector3.BACK), true)
	var zm := hd - T * 0.5   # (the fanlight's glass is DoorKit's, in the wall's middle; the sunburst stands before it)
	var dx := DOOR_W * 0.5 - 0.05
	var iron := _st(k, "iron")
	var hub := Vector3(0, TRANSOM + 0.07, zm + 0.03)
	DD._lathe(iron, [[0.09, 0.0], [0.09, 0.02], [0.0, 0.025]], hub, 10, IRON, Basis(Vector3.RIGHT, PI * 0.5))
	for i in 9:
		var a := PI * (i + 0.5) / 9.0
		var dir := Vector3(cos(a), sin(a), 0)
		var ln := (0.36 if i % 2 == 0 else 0.25) / maxf(absf(sin(a)), 0.25)
		ln = minf(ln, 0.95)
		var tip := hub + dir * minf(ln, (DOOR_T - 0.06 - hub.y) / maxf(sin(a), 0.01))
		tip.x = clampf(tip.x, -dx + 0.03, dx - 0.03)
		DD._point(iron, hub + dir * 0.08, dir.cross(Vector3.BACK) * 0.025, Vector3(0, 0, 0.01), tip, IRON_PALE, 4)


# The windows' glass: each display window's lights (the broken one keeps a pane with a hole knocked through it,
# broken_glass.gd "both"), glazing bars at the springing, the leaded window on the left, the fanlight is
# _door_head's.
class _GlassShim:
	var st: SurfaceTool
	func tri(_m: int, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color, _bas := Basis()) -> void:
		DD._t(st, a, b, c, col, n)
	func cbox(_c: Vector3, _s: Vector3, _bas := Basis()) -> void:
		pass


static func _glass(k: Dictionary) -> void:
	var gl := _st(k, "ds_glass")
	var paint := _st(k, "paint")
	var hd := D * 0.5
	var zm := hd - T * 0.5
	var smoke := Color(0.2, 0.12, 0.1, 1.0)
	for wx: float in WIN_X:
		var lights := _lights(wx)
		for i in lights.size():
			var l: Array = lights[i]
			var x0: float = l[0]
			var x1: float = l[1]
			var r := (x1 - x0) * 0.5
			var cx := (x0 + x1) * 0.5
			var top := WIN_T - 0.105
			var spring := top - r
			var b0 := WIN_B + 0.07
			if wx < 0.0 and i == BROKEN:
				var shim := _GlassShim.new()
				shim.st = gl
				BrokenGlass.pane(shim, 0, zm, {"u": cx, "w": x1 - x0, "b": b0, "t": top}, 0,
						func(g: RandomNumberGenerator) -> Color: return Color(Color(0.62, 0.58, 0.55).darkened(g.randf() * 0.35), 0.6), {"seed": 66, "both": true, "cx": 0.0, "top": 2.07})
				# the glazing bar snapped: a stub left at each side
				for s: float in [-1.0, 1.0]:
					DD._box(_st(k, "wood"), Vector3(cx + s * (r - 0.06), spring, zm), Vector3(0.12, 0.05, 0.05), Color(PAINT[0]).darkened(0.2), Basis(Vector3.BACK, s * 0.25))
				continue
			var pts := [Vector2(x0, b0), Vector2(x1, b0)]
			for j in 13:
				var a := PI * j / 12.0
				pts.append(Vector2(cx + r * cos(a), spring + r * sin(a)))
			for j in range(1, pts.size() - 1):
				var p0: Vector2 = pts[0]
				var p1: Vector2 = pts[j]
				var p2: Vector2 = pts[j + 1]
				DD._t(gl, Vector3(p0.x, p0.y, zm), Vector3(p1.x, p1.y, zm), Vector3(p2.x, p2.y, zm), smoke, Vector3.BACK)
			# a glazing bar across at the springing, both sides of the glass
			DD._box(paint, Vector3(cx, spring, zm), Vector3(x1 - x0 + 0.01, 0.045, 0.05), Color(PAINT[0]))
	# the left wall's leaded window (diamond quarries: alpha under 0.5) and its saddle bars
	var lx := -W * 0.5 + T * 0.5
	var lz: float = LEFT[0]
	var r2: float = float(LEFT[1]) * 0.5
	var sp: float = float(LEFT[3]) - r2
	var pts2 := [Vector2(lz - r2, LEFT[2]), Vector2(lz + r2, LEFT[2])]
	for j in 13:
		var a := PI * j / 12.0
		pts2.append(Vector2(lz + r2 * cos(a), sp + r2 * sin(a)))
	for j in range(1, pts2.size() - 1):
		var p0: Vector2 = pts2[0]
		var p1: Vector2 = pts2[j]
		var p2: Vector2 = pts2[j + 1]
		DD._t(gl, Vector3(lx, p0.y, p0.x), Vector3(lx, p1.y, p1.x), Vector3(lx, p2.y, p2.x), Color(0.35, 0.16, 0.1, 0.2), Vector3.RIGHT)
	for y: float in [1.65, 2.1]:
		DD._sweep(_st(k, "iron"), [Vector3(lx, y, lz - r2 - 0.03), Vector3(lx, y, lz + r2 + 0.03)], [0.012, 0.012], 4, IRON, {"hard": true})


# The open casement (Ted, Dec 7, note 3): [the middle of the clear opening on its stone sill, out], building space.
# Both leaves stand swung out, so the whole arch is clear: a crouched demon gets out, a crouched angel too.
static func open_windows(_look: int) -> Array:
	return [[Vector3(W * 0.5 - T * 0.5, float(CASE[2]) + 0.012, CASE[0]), Vector3.RIGHT]]


# One casement leaf as it stands open (sz -1 the back one, +1 the front): [hinge (y 0), across from the hinge, width,
# foot, top]. build()'s box and dress()'s iron are both from this.
static func _case_leaf(sz: float) -> Array:
	var hw2: float = float(CASE[1]) * 0.5
	var ang := 1.15   # (swung out a little past square, toward the wall's plane)
	return [Vector3(W * 0.5 + 0.06, 0, float(CASE[0]) + sz * (hw2 - 0.02)), Vector3(sin(ang), 0, sz * cos(ang)).normalized(), hw2 - 0.03,
		float(CASE[2]) + 0.02, float(CASE[3]) - 0.02]


# The right-hand casement, both iron leaves thrown open against the wall outside (leaded glass in them).
static func _casement(k: Dictionary) -> void:
	var iron := _st(k, "iron")
	var gl := _st(k, "ds_glass")
	var z0: float = CASE[0]
	var hw2: float = float(CASE[1]) * 0.5
	var y0: float = float(CASE[2]) + 0.02
	var top: float = float(CASE[3]) - 0.02
	var x := W * 0.5 + 0.06
	for sz: float in [-1.0, 1.0]:
		var cl := _case_leaf(sz)
		var hinge: Vector3 = cl[0]
		var dir: Vector3 = cl[1]
		var lw: float = cl[2]
		var r := hw2
		var spring := top - r
		# its outline in the leaf's own across/up: from the hinge across to the meeting stile, up, the quarter arc
		var out := []
		out.append(Vector2(0.0, y0))
		out.append(Vector2(lw, y0))
		out.append(Vector2(lw, spring))
		for j in 7:
			var a := PI * 0.5 * j / 6.0
			out.append(Vector2(lw - r * sin(a) + (r - lw) * 0.0, spring + r * cos(a) * 0.0 + r * sin(PI * 0.5 - a)))
		out.append(Vector2(0.0, spring))
		var world := []
		for q: Vector2 in out:
			world.append(hinge + dir * q.x + Vector3(0, q.y, 0))
		world.append(world[0])
		var rad := []
		for i in world.size():
			rad.append(0.018)
		DD._sweep(iron, world, rad, 4, IRON, {"hard": true})
		var nrm := dir.cross(Vector3.UP)
		for j in range(1, world.size() - 2):
			DD._t(gl, world[0], world[j], world[j + 1], Color(0.3, 0.14, 0.1, 0.2), nrm)
		DD._sweep(iron, [hinge + Vector3(0, 1.4, 0), hinge + dir * lw + Vector3(0, 1.4, 0)], [0.01, 0.01], 4, IRON, {"hard": true})
		for hy: float in [y0 + 0.2, spring - 0.1]:
			DD._sweep(iron, [hinge + Vector3(-0.07, hy, 0), hinge + Vector3(0, hy, 0)], [0.014, 0.014], 4, IRON_PALE)
		# its stay: a hooked bar down to an eye in the wall
		var st0: Vector3 = hinge + dir * lw * 0.85 + Vector3(0, y0 + 0.05, 0)
		DD._sweep(iron, [st0, Vector3(x - 0.02, y0 - 0.12, z0 + sz * (hw2 + 0.45))], [0.008, 0.008], 4, IRON_PALE)


# A lantern either side of the door on the pilasters: a scrolled bracket, a cage of amber glass, a spike on top.
static func _wall_lamps(k: Dictionary) -> void:
	var iron := _st(k, "iron")
	for sx: float in [-1.0, 1.0]:
		var wall := Vector3(sx * 1.2, 2.35, D * 0.5 + 0.1)
		DD._box(iron, wall + Vector3(0, 0.0, 0.01), Vector3(0.12, 0.3, 0.02), IRON)
		var arm := [wall + Vector3(0, 0.08, 0.01), wall + Vector3(0, 0.16, 0.15), wall + Vector3(0, 0.12, 0.3), wall + Vector3(0, 0.05, 0.34)]
		DD._sweep(iron, arm, [0.016, 0.016, 0.014, 0.012], 4, IRON, {"hard": true, "twist": 2.0})
		DD._sweep(iron, [wall + Vector3(0, -0.12, 0.01), wall + Vector3(0, -0.02, 0.18), wall + Vector3(0, 0.1, 0.28)], [0.01, 0.01, 0.01], 4, IRON)
		_lantern(k, wall + Vector3(0, 0.03, 0.34), 0.85)


# A caged lantern hanging from `top` (its ring), `s` its size: amber glass, a candle in it, a spiked cap.
static func _lantern(k: Dictionary, top: Vector3, s: float) -> void:
	var iron := _st(k, "iron")
	var lamp := _st(k, "ds_lamp")
	var c := top + Vector3(0, -0.24 * s, 0)
	var hw2 := 0.1 * s
	var hh := 0.13 * s
	DD._ring(iron, top, Vector3.UP, Vector3.RIGHT, 0.03 * s, 0.007, IRON, 8, 4)
	DD._lathe(iron, [[hw2 * 1.5, hh], [hw2 * 1.3, hh + 0.03 * s], [0.02 * s, hh + 0.1 * s], [0.0, hh + 0.105 * s]], c, 4, IRON, Basis(Vector3.UP, PI * 0.25))
	DD._lathe(iron, [[0.0, -hh - 0.04 * s], [hw2 * 1.45, -hh - 0.02 * s], [hw2 * 1.5, -hh]], c, 4, IRON, Basis(Vector3.UP, PI * 0.25))   # (its square wider than the glass: at 1.3 its sides stood inside the panes and the lamp was open underneath, Dec 9 sweep)
	for i in 4:
		var a := TAU * i / 4.0
		var n := Vector3(cos(a), 0, sin(a))
		var t := n.cross(Vector3.UP)
		var f := c + n * hw2
		DD._q(lamp, f - t * hw2 + Vector3(0, -hh, 0), f + t * hw2 + Vector3(0, -hh, 0), f + t * hw2 + Vector3(0, hh, 0), f - t * hw2 + Vector3(0, hh, 0), Color(1.0, 0.5, 0.15), n)
		var corner := c + (n + t) * hw2
		DD._sweep(iron, [corner + Vector3(0, -hh - 0.02 * s, 0), corner + Vector3(0, hh + 0.01, 0)], [0.008, 0.008], 4, IRON, {"hard": true})
		DD._sweep(iron, [f + n * 0.006 + Vector3(0, -hh, 0), f + n * 0.006 + Vector3(0, hh, 0)], [0.004, 0.004], 3, IRON, {"hard": true})
	DD._point(iron, c + Vector3(0, -hh - 0.04 * s, 0), Vector3(0.015, 0, 0), Vector3(0, 0, 0.015), c + Vector3(0, -hh - 0.16 * s, 0), IRON_PALE, 4)


# ---------------------------------------------------------------- inside

# Charred beams across the room on forged brackets; lanterns on chains from them; a hook or two.
static func _beams(k: Dictionary) -> void:
	var wood := _st(k, "wood")
	var iron := _st(k, "iron")
	var x0 := -(W * 0.5 - T) - 0.02
	var x1 := W * 0.5 - T + 0.02
	var col := Color(0.2, 0.13, 0.08)
	for bi in BEAMS_Z.size():
		var z: float = BEAMS_Z[bi]
		var n := 6
		for i in n:
			var a := lerpf(x0, x1, float(i) / n)
			var b := lerpf(x0, x1, float(i + 1) / n)
			var ya := BEAM_Y + 0.17 + 0.01 * sin(i * 2.7 + bi)
			var yb := BEAM_Y + 0.17 + 0.01 * sin((i + 1) * 2.7 + bi)
			DD._block(wood, Vector3(a, ya, z), Vector2(0.17, 0.11), Vector3(b, yb, z), Vector2(0.17, 0.11), col, Basis(Vector3.UP, Vector3.RIGHT, Vector3.BACK), i == 0 or i == n - 1, bi * 9.0 + a)
		for sx: float in [-1.0, 1.0]:
			var wx := sx * (W * 0.5 - T)
			var inn := Vector3(-sx, 0, 0)
			var at := Vector3(wx, BEAM_Y - 0.01, z) + inn * 0.012
			DD._block(iron, at + Vector3(0, -0.6, 0), Vector2(0.012, 0.05), at, Vector2(0.012, 0.05), IRON, Basis(), true)
			DD._box(iron, at + inn * 0.28 + Vector3(0, -0.012, 0), Vector3(0.56, 0.024, 0.1), IRON, Basis())
			var sp := []
			for j in 5:
				var u := j / 4.0
				var bow := 0.08 * sin(u * PI)
				sp.append((at + Vector3(0, -0.56, 0)).lerp(at + inn * 0.52 + Vector3(0, -0.03, 0), u) - inn * bow * 0.5 + Vector3(0, -bow, 0))
			DD._sweep(iron, sp, [0.018, 0.018, 0.018, 0.018, 0.018], 4, IRON_PALE, {"hard": true, "twist": 2.4 * sx})
			DD._iron_spike(iron, at + inn * 0.06 + Vector3(0, -0.62, 0), 0.16, Basis(Vector3.BACK, -sx * 2.6), bi + sx, 0.02)
		# iron bands round each beam
		for bx: float in [-3.6, -1.2, 1.2, 3.6]:
			DD._box(iron, Vector3(bx, BEAM_Y + 0.17, z), Vector3(0.07, 0.36, 0.25), IRON)
	for e: Vector3 in LANTERNS:
		var top := Vector3(e.x, BEAM_Y - 0.01, e.z)
		DD._ring(iron, top, Vector3.UP, Vector3.BACK, 0.035, 0.01, IRON, 8, 4)
		DD._chain(iron, top + Vector3(0, -0.03, 0), top + Vector3(0, -0.72, 0), IRON, 0.14, 0.01)
		_lantern(k, top + Vector3(0, -0.75, 0), 1.25)
	# meat hooks with nothing on them (yet), and a string of drying bat wings
	for hk: Array in [[-1.0, 0], [-3.8, 2]]:
		var top := Vector3(hk[0], BEAM_Y - 0.01, BEAMS_Z[hk[1]])
		DD._chain(iron, top, top + Vector3(0, -0.4, 0), IRON, 0.1, 0.01)
		DD._hook(iron, top + Vector3(0, -0.4, 0), float(hk[0]))


# The counter's top: a slab of obsidian with an iron edge and spiked corner caps; a ledger, a bell, a candle.
static func _counter_top(k: Dictionary) -> void:
	var obs := _st(k, "ds_obsidian")
	var iron := _st(k, "iron")
	var c: Array = COUNTER
	var x0: float = float(c[0]) - 0.03
	var x1: float = float(c[1]) + 0.03
	var z0: float = -D * 0.5 + T + 0.005
	var z1: float = float(c[3]) + 0.04
	var zr: float = float(c[2])
	var top: float = c[4]
	var o := DD.OBSIDIAN
	DD._box(obs, Vector3((x0 + x1) * 0.5, top + 0.03, (zr + z1) * 0.5 - 0.0), Vector3(x1 - x0, 0.06, z1 - zr + 0.0), o)
	DD._box(obs, Vector3(x0 + 0.33, top + 0.03, (z0 + zr) * 0.5 - 0.005), Vector3(0.66, 0.0598, zr - z0 - 0.01), o)
	DD._box(iron, Vector3((x0 + x1) * 0.5, top + 0.03, z1 + 0.006), Vector3(x1 - x0 + 0.02, 0.07, 0.012), IRON)
	for p: Vector3 in [Vector3(x1, top + 0.06, z1), Vector3(x0, top + 0.06, z1)]:
		DD._box(iron, p + Vector3(0, -0.03, -0.03), Vector3(0.08, 0.075, 0.08), IRON_PALE)
		DD._point(iron, p + Vector3(0, 0.005, -0.03), Vector3(0.03, 0, 0), Vector3(0, 0, 0.03), p + Vector3(0, 0.12, -0.03), IRON_PALE, 4)
	# a ledger, open, a black candle in a stick, a bell to ring
	var y := top + 0.06
	_ledger(k, Vector3(3.6, y, -1.8), Basis(Vector3.UP, PI + 0.15))
	var cs := Vector3(1.25, y, -1.7)
	DD._lathe(iron, [[0.07, 0.0], [0.07, 0.01], [0.02, 0.03], [0.015, 0.1], [0.035, 0.11], [0.03, 0.12]], cs, 8, IRON)
	_candle(k, cs + Vector3(0, 0.12, 0), 0.16)
	var bell := Vector3(4.0, y, -1.62)
	DD._lathe(_st(k, "ds_gilt"), [[0.05, 0.0], [0.05, 0.008], [0.042, 0.02], [0.03, 0.05], [0.012, 0.075], [0.0, 0.08]], bell, 10, GILT)   # (10 sides: 2.4 mm off round, the model standard's 2.5)
	DD._lathe(iron, [[0.055, -0.004], [0.055, 0.0]], bell, 10, IRON)
	# its plunger (Ted, Dec 10, T5: "some sort of button on top to ring it"): an iron stem up out of the crown, a bone
	# button on it, as a desk bell's
	DD._lathe(iron, [[0.0055, 0.066], [0.0055, 0.1]], bell, 6, IRON_PALE)
	DD._lathe(_st(k, "bone"), [[0.0055, 0.1], [0.016, 0.1015], [0.0175, 0.108], [0.0135, 0.1145], [0.0, 0.1165]], bell, 10, BONE)


# The shop's ledger, lying open (Ted, Dec 9, S6: "completely missing the binding... Let's add a binding and
# something written there"): leather boards, a rounded spine with headbands at its ends, two fat blocks of pages
# that dip into the gutter and show their edges, a ribbon, and rows of entries in a crabbed hand (an invented
# scrawl: looped strokes, no real letters), headings and sums in red; a quill in an inkwell beside it.
# `c` is the middle of the spine on the counter, `bas` turns it (local x across the spread, z up the page).
static func _ledger(k: Dictionary, c: Vector3, bas: Basis) -> void:
	var lea := _st(k, "leather")
	var paper := _st(k, "paint")
	var cover := Color(0.25, 0.06, 0.05)
	var page := Color(0.78, 0.72, 0.58)
	var ink := Color(0.07, 0.04, 0.045)
	var red := Color(0.4, 0.04, 0.03)
	var pw := 0.23    # a page's width
	var ph := 0.32    # its height
	var g := 0.012    # the gutter's half width
	var L := func(p: Vector3) -> Vector3: return c + bas * p
	var ytop := func(t: float) -> float: return 0.008 + 0.02 * smoothstep(0.0, 0.3, t) - 0.004 * t * t   # the pages' top, gutter (0) to fore-edge (1)
	# the boards
	for s: float in [-1.0, 1.0]:
		var x0 := s * (g + 0.004)
		var x1 := s * (g + pw + 0.012)
		DD._box(lea, L.call(Vector3((x0 + x1) * 0.5, 0.004, 0.0)), Vector3(absf(x1 - x0), 0.008, ph + 0.024), cover, bas)
	# the spine, bowed under the gutter, and its headbands
	var sp := 10
	DD._grp(lea)
	for i in sp:
		var a0 := PI + PI * i / sp
		var a1 := PI + PI * (i + 1) / sp
		var r := g + 0.008
		var p0 := Vector3(cos(a0) * r, 0.02 + sin(a0) * r * 0.7, 0.0)
		var p1 := Vector3(cos(a1) * r, 0.02 + sin(a1) * r * 0.7, 0.0)
		var hz := ph * 0.5 + 0.012
		DD._q(lea, L.call(p0 + Vector3(0, 0, -hz)), L.call(p1 + Vector3(0, 0, -hz)), L.call(p1 + Vector3(0, 0, hz)), L.call(p0 + Vector3(0, 0, hz)), cover.darkened(0.1), bas * ((p0 + p1) * 0.5 - Vector3(0, 0.02, 0)))
		for e: float in [-1.0, 1.0]:
			DD._t(lea, L.call(Vector3(0, 0.02, e * hz)), L.call(p0 + Vector3(0, 0, e * hz)), L.call(p1 + Vector3(0, 0, e * hz)), cover.darkened(0.2), bas * Vector3(0, 0, e))
	var rs := g + 0.008   # (its top, closed: down the gutter you looked into the hollow spine, Dec 9 sweep)
	DD._q(lea, L.call(Vector3(-rs, 0.02, -(ph * 0.5 + 0.012))), L.call(Vector3(rs, 0.02, -(ph * 0.5 + 0.012))), L.call(Vector3(rs, 0.02, ph * 0.5 + 0.012)), L.call(Vector3(-rs, 0.02, ph * 0.5 + 0.012)), cover.darkened(0.3), bas * Vector3.UP)
	for e: float in [-1.0, 1.0]:
		DD._sweep(_st(k, "gloss"), [L.call(Vector3(-g, 0.016, e * (ph * 0.5 + 0.002))), L.call(Vector3(0, 0.012, e * (ph * 0.5 + 0.003))), L.call(Vector3(g, 0.016, e * (ph * 0.5 + 0.002)))], [0.003, 0.003, 0.003], 4, Color(0.55, 0.08, 0.05))
	# the page blocks: the top dipping into the gutter, the head, tail and fore-edge showing the leaves
	var n := 8
	for s: float in [-1.0, 1.0]:
		var xs := func(t: float) -> float: return s * (g * 0.5 + pw * t)
		DD._grp(paper)
		for i in n:
			var t0 := float(i) / n
			var t1 := float(i + 1) / n
			var a := Vector3(xs.call(t0), ytop.call(t0), -ph * 0.5)
			var b := Vector3(xs.call(t1), ytop.call(t1), -ph * 0.5)
			DD._q(paper, L.call(a), L.call(b), L.call(b + Vector3(0, 0, ph)), L.call(a + Vector3(0, 0, ph)), page, bas * Vector3.UP)
		DD._flat(paper)
		for e: float in [-1.0, 1.0]:
			for i in n:
				var t0 := float(i) / n
				var t1 := float(i + 1) / n
				var z := e * ph * 0.5
				DD._q(paper, L.call(Vector3(xs.call(t0), 0.008, z)), L.call(Vector3(xs.call(t1), 0.008, z)), L.call(Vector3(xs.call(t1), ytop.call(t1), z)), L.call(Vector3(xs.call(t0), ytop.call(t0), z)), page.darkened(0.12), bas * Vector3(0, 0, e))
		DD._q(paper, L.call(Vector3(xs.call(1.0), 0.008, -ph * 0.5)), L.call(Vector3(xs.call(1.0), 0.008, ph * 0.5)), L.call(Vector3(xs.call(1.0), ytop.call(1.0), ph * 0.5)), L.call(Vector3(xs.call(1.0), ytop.call(1.0), -ph * 0.5)), page.darkened(0.12), bas * Vector3(s, 0, 0))
		# the writing: a red heading, then rows of entries, each a few looped words and a sum in red at the right
		# (a red rule down the page before the sums)
		var rng := RandomNumberGenerator.new()
		rng.seed = 6660 + int(s > 0.0)
		var on := func(t: float, z: float) -> Vector3: return Vector3(xs.call(t), ytop.call(t) + 0.0012, z)
		_scrawl(paper, L, on, 0.3, 0.7, ph * 0.5 - 0.02, red, rng)
		_ink_line(paper, L, on, [0.12, 0.0, 0.92, 0.0], ph * 0.5 - 0.031, red, 0.0007)
		var rule := 0.78
		_ink_line(paper, L, on, [rule, 0.0, rule, 0.0], 0.0, red, 0.0006, ph * 0.5 - 0.035, -ph * 0.5 + 0.02)
		var z := ph * 0.5 - 0.05
		while z > -ph * 0.5 + 0.025:
			var t := 0.14 + rng.randf() * 0.04
			var stop := rule - 0.04 - rng.randf() * 0.25
			while t < stop:
				var wl := rng.randf_range(0.06, 0.16)
				_scrawl(paper, L, on, t, minf(t + wl, stop), z, ink, rng)
				t += wl + rng.randf_range(0.025, 0.05)
			_scrawl(paper, L, on, rule + 0.03, rule + 0.03 + rng.randf_range(0.06, 0.12), z, red, rng)
			z -= 0.021
	# a ribbon from the head of the gutter down across the right-hand page and over its tail
	var rib := []
	for i in 6:
		var u := i / 5.0
		rib.append(L.call(Vector3(g * 0.5 + 0.03 * u * u, 0.02 + 0.012 * sin(u * PI * 0.5) * (1.0 - u), lerpf(ph * 0.5 - 0.01, -ph * 0.5 - 0.03, u)) + Vector3(0, 0, 0)))
	rib[5] = Vector3((rib[5] as Vector3).x, c.y + 0.002, (rib[5] as Vector3).z)
	DD._sweep(_st(k, "gloss"), rib, [0.006, 0.006, 0.006, 0.006, 0.006, 0.006], 4, Color(0.6, 0.06, 0.05), {"squash": Vector2(1.0, 0.15), "side": bas.x})
	# the inkwell and a black quill standing in it
	var iw: Vector3 = L.call(Vector3(-(g + pw + 0.08), 0.0, ph * 0.3))
	DD._lathe(_st(k, "obsidian"), [[0.0, 0.0], [0.032, 0.0], [0.034, 0.03], [0.02, 0.045], [0.014, 0.05], [0.012, 0.04], [0.0, 0.038]], iw, 10, DD.OBSIDIAN)
	var qd := (bas * Vector3(0.25, 1.0, -0.2)).normalized()
	var quill := []
	var qr := []
	for i in 7:
		var u := i / 6.0
		quill.append(iw + Vector3(0, 0.03, 0) + qd * 0.24 * u + bas * Vector3(0.0, 0.0, 0.012 * sin(u * PI)))
		qr.append([0.002, 0.004, 0.011, 0.016, 0.014, 0.009, 0.001][i])
	DD._sweep(_st(k, "leather"), quill, qr, 4, Color(0.05, 0.045, 0.06), {"squash": Vector2(1.0, 0.12), "side": bas.x})


# One straight inked line on the pages: [t0, dz0, t1, dz1] across (0..1 of the page) at height z, or with z0/z1 a
# line down the page at t0.
static func _ink_line(st: SurfaceTool, L: Callable, on: Callable, e: Array, z: float, col: Color, w: float, z0 := INF, z1 := INF) -> void:
	var a: Vector3
	var b: Vector3
	if z0 < INF:
		a = on.call(e[0], z0)
		b = on.call(e[0], z1)
	else:
		a = on.call(e[0], z + float(e[1]))
		b = on.call(e[2], z + float(e[3]))
	var d := (b - a).normalized()
	var acr := d.cross(Vector3.UP).normalized() * w
	DD._q(st, L.call(a - acr), L.call(b - acr), L.call(b + acr), L.call(a + acr), col, L.call(Vector3.UP) - L.call(Vector3.ZERO))


# A word in an invented hand: a pen line running along at height z from t0 to t1, looping up and down (tall loops,
# low humps and dips at random), drawn as a thin ribbon on the page.
static func _scrawl(st: SurfaceTool, L: Callable, on: Callable, t0: float, t1: float, z: float, col: Color, rng: RandomNumberGenerator) -> void:
	var pts := []
	var t := t0
	var ph := rng.randf() * TAU
	while t <= t1:
		var amp := 0.0022 + 0.0018 * rng.randf() + (0.003 if rng.randf() < 0.12 else 0.0)
		pts.append(on.call(t, z + amp * sin(ph)))
		ph += rng.randf_range(1.6, 2.6)
		t += 0.016
	if pts.size() < 2:
		return
	var up: Vector3 = L.call(Vector3.UP) - L.call(Vector3.ZERO)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var acr := (b - a).normalized().cross(Vector3.UP) * 0.0006
		DD._q(st, L.call(a - acr), L.call(b - acr), L.call(b + acr), L.call(a + acr), col, up)


# A figure 6 in red-hot iron (the Den's iron, its colour's alpha under 1 = glowing), 5 cm tall, in the register's
# own space through `at`: middle (cx, cy), standing at z, m = -1 drawn mirrored (seen from the other side).
const SIX := [Vector2(0.78, 0.95), Vector2(0.55, 1.0), Vector2(0.3, 0.9), Vector2(0.12, 0.65), Vector2(0.08, 0.35), Vector2(0.18, 0.08),
	Vector2(0.45, 0.0), Vector2(0.75, 0.08), Vector2(0.88, 0.3), Vector2(0.78, 0.52), Vector2(0.5, 0.58), Vector2(0.22, 0.48), Vector2(0.1, 0.32)]

static func _six(st: SurfaceTool, at: Callable, cx: float, cy: float, z: float, m: float) -> void:
	var pts := []
	var rr := []
	for q: Vector2 in SIX:
		pts.append(at.call(Vector3(cx + (q.x - 0.5) * 0.032 * m, cy + (q.y - 0.5) * 0.05, z)))
		rr.append(0.0035)
	DD._sweep(st, pts, rr, 4, HOT, {"hard": true})


# A dollar sign to go with them, 2.4 cm wide: an S, a stroke down through it.
const DOLLAR := [Vector2(0.88, 0.82), Vector2(0.62, 0.96), Vector2(0.32, 0.93), Vector2(0.12, 0.76), Vector2(0.24, 0.56), Vector2(0.5, 0.49),
	Vector2(0.78, 0.4), Vector2(0.9, 0.2), Vector2(0.7, 0.05), Vector2(0.38, 0.03), Vector2(0.1, 0.17)]

static func _dollar(st: SurfaceTool, at: Callable, cx: float, cy: float, z: float, m: float) -> void:
	var pts := []
	var rr := []
	for q: Vector2 in DOLLAR:
		pts.append(at.call(Vector3(cx + (q.x - 0.5) * 0.024 * m, cy + (q.y - 0.5) * 0.046, z)))
		rr.append(0.0032)
	DD._sweep(st, pts, rr, 4, HOT, {"hard": true})
	DD._sweep(st, [at.call(Vector3(cx, cy - 0.03, z)), at.call(Vector3(cx, cy + 0.03, z))], [0.0026, 0.0026], 4, HOT, {"hard": true})


# The register: a cast-iron till on clawed feet, bone keys in rows, a drawer, a crank with a skull knob, the
# amount window under a little arch with horns.
static func _register(k: Dictionary) -> void:
	var iron := _st(k, "iron")
	var gilt := _st(k, "ds_gilt")
	var bone := _st(k, "bone")
	var y := float(COUNTER[4]) + 0.06
	var c := Vector3(2.55, y, -1.78)
	var face := Basis(Vector3.UP, PI + 0.12)   # (Ted, Dec 9, S6: keys, drawer and crank face the clerk behind the counter)
	var at := func(p: Vector3) -> Vector3: return c + face * p
	for f: Vector3 in [Vector3(-0.2, 0, -0.12), Vector3(0.2, 0, -0.12), Vector3(-0.2, 0, 0.12), Vector3(0.2, 0, 0.12)]:
		DD._blob(iron, at.call(f + Vector3(0, 0.02, 0)), Vector3(0.025, 0.022, 0.025), IRON, {"lat": 3, "lon": 6})
	# the drawer box, the sloped key bed, the tall back with the window
	DD._block(iron, at.call(Vector3(0, 0.035, 0)), Vector2(0.24, 0.17), at.call(Vector3(0, 0.13, 0)), Vector2(0.24, 0.17), IRON, face)
	DD._box(gilt, at.call(Vector3(0, 0.085, 0.172)), Vector3(0.36, 0.06, 0.01), GILT, face)
	DD._box(iron, at.call(Vector3(0, 0.085, 0.179)), Vector3(0.06, 0.016, 0.012), IRON_PALE, face)
	DD._block(iron, at.call(Vector3(0, 0.13, -0.02)), Vector2(0.23, 0.15), at.call(Vector3(0, 0.2, -0.09)), Vector2(0.23, 0.08), IRON.lightened(0.04), face)
	DD._block(iron, at.call(Vector3(0, 0.2, -0.12)), Vector2(0.22, 0.05), at.call(Vector3(0, 0.42, -0.12)), Vector2(0.2, 0.045), IRON, face)
	# the keys: three rows of five bone caps, standing square on the sloped key bed and leaning with it toward the clerk
	# (Ted, Dec 13: "The keys of the register ... are facing the wrong direction": they leaned back toward the customer's
	# window, against the bed's slope). The bed's face runs from (z 0.13, y 0.13) up to (z -0.01, y 0.2): 26.6 degrees.
	var slope := Basis(Vector3.RIGHT, atan(0.5))
	for row in 3:
		for col in 5:
			var kz := 0.1 - row * 0.045
			var p: Vector3 = at.call(Vector3(-0.16 + col * 0.08, 0.13 + (0.13 - kz) * 0.5 - 0.001, kz))
			DD._lathe(bone, [[0.0, 0.0], [0.018, 0.0], [0.019, 0.012], [0.0, 0.016]], p, 7, BONE.lightened(0.05), face * slope)
	# the windows: the clerk's under a gilt arch, and one on the back for the customer; both show the same sum,
	# $6.66, in red-hot iron figures (Ted, Dec 9, S6: "something fun with 666")
	for side: float in [1.0, -1.0]:
		var zc := -0.068 if side > 0.0 else -0.172
		var wc: Vector3 = at.call(Vector3(0, 0.33, zc))
		DD._box(_st(k, "paint"), wc, Vector3(0.2, 0.07, 0.006), Color(0.07, 0.05, 0.05), face)
		# "$6.66" (Ted, Dec 10, T7: "needs a decimal place added"): a dollar sign, a six, the point, two sixes
		var gz := zc + side * 0.006
		_dollar(iron, at, -0.072 * side, 0.33, gz, side)
		for gx: float in [-0.028, 0.024, 0.066]:
			_six(iron, at, gx * side, 0.33, gz, side)
		DD._blob(iron, at.call(Vector3(-0.002 * side, 0.33 - 0.021, gz)), Vector3.ONE * 0.0042, HOT, {"lat": 3, "lon": 6})
		DD._sweep(gilt, [wc + face * Vector3(-0.12, -0.05, 0.01 * side), wc + face * Vector3(-0.12, 0.04, 0.01 * side), wc + face * Vector3(0, 0.09, 0.01 * side), wc + face * Vector3(0.12, 0.04, 0.01 * side), wc + face * Vector3(0.12, -0.05, 0.01 * side)], [0.008, 0.008, 0.008, 0.008, 0.008], 4, GILT)
	for sx: float in [-1.0, 1.0]:
		var root: Vector3 = at.call(Vector3(sx * 0.17, 0.42, -0.12))
		var hp := []
		var hr := []
		for j in 6:
			var u := j / 5.0
			hp.append(root + face * Vector3(sx * 0.07 * sin(u * 2.0), 0.12 * u, -0.03 * u))
			hr.append(maxf(0.025 * (1.0 - u), 0.002))
		DD._sweep(_st(k, "horn"), hp, hr, 6, BONE.darkened(0.2))
	# the crank on its right side, a skull for a knob
	var hub: Vector3 = at.call(Vector3(0.245, 0.17, -0.02))
	DD._lathe(iron, [[0.035, 0.0], [0.035, 0.02], [0.0, 0.025]], hub, 8, IRON, face * Basis(Vector3.BACK, -PI * 0.5))
	var arm_end: Vector3 = hub + face * Vector3(0.03, -0.12, 0.05)
	DD._sweep(iron, [hub + face * Vector3(0.02, 0, 0), hub + face * Vector3(0.03, -0.06, 0.02), arm_end], [0.008, 0.008, 0.008], 4, IRON)
	DD._blob(bone, arm_end + face * Vector3(0.02, 0, 0), Vector3(0.022, 0.026, 0.022), BONE, {"lat": 4, "lon": 6, "lump": 0.2, "seed": 4.0})


# The left wall's shelves (Ted, Dec 9, S1: "remove all vials and bottles from the shelves in here", they are props
# now, placed by the map; "The candles and skulls are fine to keep"): bare boards, a few candles and the skull.
static func _potions(k: Dictionary) -> void:
	var lx := -W * 0.5 + T
	_candles(k, Vector3(lx + 0.22, 1.05, -2.3), 3)
	_candle(k, Vector3(lx + 0.2, 1.6, 0.85), 0.15, 0.03, Color(0.8, 0.74, 0.6))
	_candles(k, Vector3(lx + 0.22, 2.15, -0.9), 4)
	DenSkull.skull(k, Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.3).scaled(Vector3.ONE * 0.9), Vector3(lx + 0.22, 2.7 - DenSkull.on_surface(Vector3.DOWN, 2).y * 0.9, -0.35)), 1.0, 2)
	_candle(k, Vector3(lx + 0.2, 2.7, 0.05), 0.2, 0.035)


# Behind the counter: the shelves are bare for the map's props too, but for a skull and candles (the horns for sale
# hang on the wall over them: merch_display.gd).
static func _back_shelf(k: Dictionary) -> void:
	var z := -D * 0.5 + T + 0.2
	var x0 := float(COUNTER[0]) + 0.75
	DenSkull.skull(k, Transform3D(Basis(Vector3.UP, 0.25).scaled(Vector3.ONE * 0.9), Vector3(x0 + 2.9, 0.62 - DenSkull.on_surface(Vector3.DOWN, 3).y * 0.9, z)), 1.0, 3)
	_candle(k, Vector3(x0 + 1.85, 3.02, z), 0.22, 0.035)
	_candles(k, Vector3(x0 + 0.35, 1.22, z), 0)
	# (each in the middle of a bay, clear of the uprights at x0 - 0.1, + 1.25, + 2.6: Ted, Dec 10, T4, "nothing pierces
	# anything"; two of these clusters stood in an upright)
	_candles(k, Vector3(x0 + 2.0, 1.82, z), 1)
	_candles(k, Vector3(x0 + 0.6, 2.42, z), 2)
	# (the three trophy plaques that hung over the shelves gave way to the horns for sale: merch_display.gd, Dec 14)


# A cluster of pillar candles (Ted, Dec 9, S2: the flat polish tins that stood here "look like petri dishes"): three
# or four of different heights and waxes fused in one spill of wax, runs down their sides, all lit. `variant` picks
# the heights and colours.
const WAXES := [Color(0.06, 0.05, 0.055), Color(0.8, 0.74, 0.6), Color(0.42, 0.04, 0.04)]

static func _candles(k: Dictionary, at: Vector3, variant: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4411 + variant * 31
	var n := 3 + variant % 2
	var main: Color = WAXES[variant % 3]
	var lea := _st(k, "leather")
	DD._blob(lea, at + Vector3(0, 0.004, 0), Vector3(0.1, 0.008, 0.075), main.lightened(0.05), {"lat": 3, "lon": 10, "lump": 0.25, "seed": float(variant)})
	for i in n:
		var a := TAU * i / n + rng.randf() * 0.6
		var d := 0.0 if i == 0 else rng.randf_range(0.05, 0.065)
		var p := at + Vector3(cos(a) * d, 0.0, sin(a) * d * 0.8)
		var r := rng.randf_range(0.026, 0.036) if i > 0 else 0.042
		var h := rng.randf_range(0.09, 0.17) if i > 0 else rng.randf_range(0.2, 0.26)
		var wax: Color = main if rng.randf() < 0.7 else WAXES[(variant + i) % 3]
		_candle(k, p, h, r, wax)
		# runs of wax down its side from the lip
		for j in 2:
			var ra := rng.randf() * TAU
			var dir := Vector3(cos(ra), 0, sin(ra))
			var ln := rng.randf_range(0.25, 0.6) * h
			DD._blob(lea, p + dir * r * 0.92 + Vector3(0, h - ln * 0.5, 0), Vector3(r * 0.22, ln * 0.5, r * 0.22), wax.lightened(0.04), {"lat": 3, "lon": 5})


# The right wall: pitchforks standing in the rails, heads up, candles on the shelf between.
static func _rack(k: Dictionary) -> void:
	var rx := W * 0.5 - T
	var rng := RandomNumberGenerator.new()
	rng.seed = 818
	for i in 5:
		var z := -1.32 + i * 0.4
		var foot := Vector3(rx - 0.16, FLOOR, z)
		var lean := Basis(Vector3.BACK, 0.05) * Basis(Vector3.RIGHT, rng.randf_range(-0.03, 0.03))
		_pitchfork(k, foot, lean, 1.95 + 0.1 * (i % 2), i)
		# the shelf is the rack's board: each shaft goes down through a hole in it, an iron collar round the hole
		var up := lean.y.normalized()
		var through := foot + up * ((1.24 - FLOOR) / up.y)
		DD._ring(_st(k, "iron"), through + Vector3(0, 0.005, 0), Vector3.RIGHT, Vector3.BACK, 0.027, 0.005, IRON_PALE, 10, 3)
	# each cluster in the middle of a gap between two forks (Ted, Dec 10, T4: the middle one stood right on the middle
	# fork, its shaft through a lit red candle): the gaps' middles are -1.12, -0.72, -0.32, 0.08; a cluster reaches
	# ~0.09 m each way and a shaft leans ~0.035 m, so ~0.06 m is left either side
	for i in 3:
		_candles(k, Vector3(rx - 0.15, 1.24, [-1.12, -0.32, 0.08][i]), i + 1)


# A pitchfork from its butt at `foot`, along bas.y: an ash shaft with its grain (Ted, Dec 9, S2), a forged socket,
# three or four barbed tines; on some forks a tine bent out of true, on some a tine stained dark with something
# dried on it (style 0..4).
static func _pitchfork(k: Dictionary, foot: Vector3, bas: Basis, ln: float, style: int) -> void:
	var up := bas.y.normalized()
	var side := bas.z.normalized()
	var ash := Color(0.5, 0.35, 0.21).darkened(0.07 * style)
	DD._sweep(_st(k, "ds_ash"), [foot, foot + up * ((ln - 0.3) * 0.5), foot + up * (ln - 0.3)], [0.016, 0.0165, 0.017], 8, ash, {"wood": 1.7 * style})
	var iron := _st(k, "iron")
	var s0 := foot + up * (ln - 0.32)
	DD._sweep(iron, [s0, s0 + up * 0.1, s0 + up * 0.13], [0.02, 0.022, 0.016], 8, IRON)
	var head := s0 + up * 0.13
	var tines := 3 if style % 2 == 0 else 4
	var spread := 0.09 if tines == 3 else 0.13
	DD._sweep(iron, [head - side * spread, head + side * spread], [0.012, 0.012], 4, IRON, {"hard": true})
	var bent := (style * 2 + 1) % tines if style in [1, 3, 4] else -1
	var stained := (style + 2) % tines if style in [0, 2, 3] else -1
	for t in tines:
		var o := lerpf(-spread, spread, float(t) / (tines - 1))
		var pts := []
		var rr := []
		for j in 5:
			var u := j / 4.0
			var p := head + side * (o * (1.0 + 0.15 * u)) + up * (0.32 * u) + bas.x * 0.02 * sin(u * PI)
			if t == bent:   # (knocked out of true: bent back and to one side over its last half)
				var b := maxf(0.0, u - 0.4) / 0.6
				p += (bas.x * 0.07 + side * signf(o + 0.001) * 0.035) * b * b - up * 0.02 * b * b
			pts.append(p)
			rr.append(maxf(0.01 * (1.0 - u * 0.85), 0.002))
		var o2 := {"hard": true, "twist": 2.0 if style == 4 else 0.0}
		var base_col: Color = IRON_PALE if style == 3 else IRON
		if t == stained:   # (dried blood from the points down, patchy)
			o2["col"] = func(u: float) -> Color: return base_col.lerp(Color(0.24, 0.035, 0.02), smoothstep(0.3, 0.75, u) * (0.75 + 0.25 * sin(u * 23.0)))
		DD._sweep(iron, pts, rr, 4, base_col, o2)
		var tip: Vector3 = pts[4]
		var td: Vector3 = (tip - (pts[3] as Vector3)).normalized()
		# the barb: its foot square to the way it points (laid along the tine, its point lay in its own foot's plane and
		# the cone turned inside out: Dec 9 sweep)
		var bb := tip - td * 0.05
		var bt := tip - td * 0.06 - side * signf(o + 0.001) * 0.03
		var bd := (bt - bb).normalized()
		var bu := bd.cross(bas.x).normalized()
		var bv := bd.cross(bu).normalized()
		DD._point(iron, bb + bd * 0.004, bu * 0.008, bv * 0.006, bt, IRON_PALE, 3, Color(0.24, 0.035, 0.02) if t == stained else Color(-1, 0, 0))


# Bins of brimstone: heaped yellow lumps over each bin's rim, a scoop, iron corners.
static func _bins(k: Dictionary) -> void:
	var sul := _st(k, "ds_sulfur")
	var iron := _st(k, "iron")
	var b: Array = BINS
	var x0: float = b[0]
	var x1: float = b[1]
	var z0: float = b[2]
	var z1: float = b[3]
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var n := 3
	var bw := (x1 - x0) / n
	for i in n:
		var cx := x0 + bw * (i + 0.5)
		var cz := (z0 + z1) * 0.5
		# the heap: a mound of crushed grit, lumpy (a jittered grid, not a smooth lathe: Ted, Dec 9, S4), crumbs of
		# crystal lying on its slopes, and on it lumps of crystal, each one separate, more toward the top
		var ex := (bw - 0.04) * 0.5 - 0.028
		var ez := (z1 - z0 - 0.04) * 0.5 - 0.028
		var hr := RandomNumberGenerator.new()
		hr.seed = 77 + i
		var rings := 5
		var segs := 18
		var grid := []
		for ri in rings:
			var t := float(ri) / rings
			var row := []
			for si in segs:
				var a := TAU * si / segs
				var j := 0.0 if ri == 0 else hr.randf_range(-0.014, 0.014)
				var rf := (1.0 - t) * (1.0 + (0.0 if ri == 0 else hr.randf_range(-0.06, 0.06)))
				row.append([Vector3(cx + cos(a) * ex * rf, 0.68 + 0.13 * sin(t * PI * 0.5) + j, cz + sin(a) * ez * rf), Color(0.46, 0.37, 0.12, 0.5).darkened(hr.randf() * 0.15)])
			grid.append(row)
		var apex := Vector3(cx, 0.81 + hr.randf_range(-0.01, 0.01), cz)
		DD._grp(sul)
		for ri in rings:
			for si in segs:
				var a0: Array = grid[ri][si]
				var a1: Array = grid[ri][(si + 1) % segs]
				if ri == rings - 1:
					DD._t(sul, a0[0], a1[0], apex, a0[1], Vector3.UP, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6), a1[1], a0[1])
					continue
				var b0: Array = grid[ri + 1][si]
				var b1: Array = grid[ri + 1][(si + 1) % segs]
				DD._t(sul, a0[0], a1[0], b1[0], a0[1], Vector3.UP, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6), a1[1], b1[1])
				DD._t(sul, a0[0], b1[0], b0[0], a0[1], Vector3.UP, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6), b1[1], b0[1])
		for ci in 14:
			var a := hr.randf() * TAU
			var t := hr.randf_range(0.08, 0.55)
			var cr := hr.randf_range(0.012, 0.022)
			var cp := Vector3(cx + cos(a) * ex * (1.0 - t), 0.68 + 0.13 * sin(t * PI * 0.5) + cr * 0.15, cz + sin(a) * ez * (1.0 - t))
			_crystal(sul, cp, cr, hr, Color(0.95, 0.88, 0.45).darkened(hr.randf() * 0.25))
		var placed := []
		var tries := 0
		while placed.size() < 15 and tries < 200:
			tries += 1
			var a := rng.randf() * TAU
			var d := pow(rng.randf(), 0.8) * 0.22
			var p := Vector3(cx + cos(a) * d * (bw / 0.65), 0.0, cz + sin(a) * d)
			var rr := rng.randf_range(0.045, 0.085) * (1.15 - d * 1.3)
			var clash := false
			for q: Array in placed:
				if Vector2(p.x - (q[0] as Vector3).x, p.z - (q[0] as Vector3).z).length() < (rr + float(q[1])) * 0.7:
					clash = true
					break
			if clash:
				continue
			p.y = 0.68 + 0.13 * cos(clampf(d / 0.25, 0.0, 1.0) * PI * 0.5) + rr * 0.3
			placed.append([p, rr])
			var tint := Color(0.98, 0.95, 0.55).lerp(Color(0.9, 0.78, 0.3), rng.randf() * 0.6)
			_crystal(sul, p, rr, rng, tint)
		if i > 0:   # (the dividing board's iron cap)
			DD._box(iron, Vector3(x0 + bw * i, 0.69, cz), Vector3(0.03, 0.02, z1 - z0), IRON)
	for p: Vector3 in [Vector3(x0, 0.0, z0), Vector3(x1, 0.0, z0), Vector3(x0, 0.0, z1), Vector3(x1, 0.0, z1)]:
		var sx := -1.0 if p.x < (x0 + x1) * 0.5 else 1.0
		var sz := -1.0 if p.z < (z0 + z1) * 0.5 else 1.0
		DD._box(iron, Vector3(p.x - sx * 0.025, 0.42, p.z - sz * 0.025), Vector3(0.06, 0.55, 0.06), IRON)
		DD._point(iron, Vector3(p.x - sx * 0.025, 0.69, p.z - sz * 0.025), Vector3(0.025, 0, 0), Vector3(0, 0, 0.025), Vector3(p.x - sx * 0.025, 0.8, p.z - sz * 0.025), IRON_PALE, 4)
	# a scoop stuck in the last heap
	var sc := Vector3(x1 - bw * 0.5 + 0.1, 0.86, (z0 + z1) * 0.5 + 0.05)
	DD._sweep(iron, [sc + Vector3(-0.02, -0.06, 0.0), sc + Vector3(0.08, 0.12, 0.05)], [0.012, 0.01], 5, IRON)
	DD._lathe(iron, [[0.0, -0.03], [0.055, -0.025], [0.06, 0.03], [0.054, 0.03], [0.049, -0.02], [0.0, -0.024]], sc + Vector3(-0.04, -0.07, -0.02), 8, IRON_PALE, Basis(Vector3.BACK, 0.7))


# A lump of sulphur: an irregular, flat-faceted chunk (a jittered ring of 4-6 corners round a short tilted axis,
# a point or a blunt cap at each end), lying at a random turn.
static func _crystal(st: SurfaceTool, at: Vector3, r: float, rng: RandomNumberGenerator, col: Color) -> void:
	DD._flat(st)
	var n := rng.randi_range(4, 5)
	var bas := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.9, 0.9)) * Basis(Vector3.BACK, rng.randf_range(-0.6, 0.6))
	var top := at + bas * Vector3(rng.randf_range(-0.2, 0.2) * r, r * rng.randf_range(0.8, 1.3), 0.0)
	var bot := at + bas * Vector3(0.0, -r * rng.randf_range(0.6, 0.9), rng.randf_range(-0.2, 0.2) * r)
	var hi := []
	var lo := []
	var a0 := rng.randf() * TAU
	for i in n:
		var a := a0 + TAU * (i + rng.randf_range(-0.2, 0.2)) / n
		var rad := r * rng.randf_range(0.65, 1.0)
		var sq := rng.randf_range(0.7, 1.0)
		hi.append(at + bas * Vector3(cos(a) * rad, r * rng.randf_range(0.15, 0.4), sin(a) * rad * sq))
		lo.append(at + bas * Vector3(cos(a) * rad * 0.9, -r * rng.randf_range(0.1, 0.3), sin(a) * rad * 0.9 * sq))
	var cs: Array[Color] = []
	for i in 3:
		cs.append(col.darkened(rng.randf() * 0.25))
	for i in n:
		var j := (i + 1) % n
		var h0: Vector3 = hi[i]
		var h1: Vector3 = hi[j]
		var l0: Vector3 = lo[i]
		var l1: Vector3 = lo[j]
		var c := cs[i % 3]
		DD._t(st, top, h0, h1, c, ((top + h0 + h1) / 3.0 - at).normalized())
		DD._t(st, h0, l0, l1, c.darkened(0.06), ((h0 + l0 + l1) / 3.0 - at).normalized())
		DD._t(st, h0, l1, h1, c.darkened(0.03), ((h0 + l1 + h1) / 3.0 - at).normalized())
		DD._t(st, bot, l1, l0, c.darkened(0.15), ((bot + l0 + l1) / 3.0 - at).normalized())
	DD._grp(st)

# The case of cursed trinkets: a glass box on a gilt frame over the velvet: small skulls, rings, amulets, a
# bone dagger, a pair of dice, a heart in a little cage.
static func _vitrine(k: Dictionary) -> void:
	var v: Array = VITRINE
	var x0: float = v[0]
	var x1: float = v[1]
	var z0: float = v[2]
	var z1: float = v[3]
	var y0 := 0.645
	var y1 := 1.04
	var gl := _st(k, "ds_glass")
	var gilt := _st(k, "ds_gilt")
	var g := Color(0.3, 0.2, 0.18, 1.0)
	var c := [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)]
	for i in 4:
		var a: Vector3 = c[i]
		var b: Vector3 = c[(i + 1) % 4]
		var n := ((a + b) * 0.5 - Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5)).normalized()
		DD._q(gl, a + Vector3(0, y0, 0), b + Vector3(0, y0, 0), b + Vector3(0, y1, 0), a + Vector3(0, y1, 0), g, n)
		DD._sweep(gilt, [a + Vector3(0, y1, 0), b + Vector3(0, y1, 0)], [0.014, 0.014], 4, GILT, {"hard": true})
		DD._sweep(gilt, [a + Vector3(0, y0 + 0.005, 0), b + Vector3(0, y0 + 0.005, 0)], [0.012, 0.012], 4, GILT, {"hard": true})
		DD._sweep(gilt, [a + Vector3(0, y0, 0), a + Vector3(0, y1, 0)], [0.014, 0.014], 4, GILT, {"hard": true})
		DD._lathe(gilt, [[0.025, y1], [0.02, y1 + 0.03], [0.0, y1 + 0.07]], a, 6, GILT)
	DD._q(gl, c[0] + Vector3(0, y1, 0), c[1] + Vector3(0, y1, 0), c[2] + Vector3(0, y1, 0), c[3] + Vector3(0, y1, 0), g, Vector3.UP)
	# what is in it (Ted, Dec 10, T6: "increase the size of the items in this display case", and the dagger's point
	# came out through the glass at the right): everything about twice as big as it was, the rings more, laid out again
	# so each piece stays at least 6 cm inside the glass (the case is 1.65 x 0.9 m inside; front is +z): along the back a
	# skull, three rings and the caged heart; along the front the dice, the two amulets and the dagger
	var bed := y0
	var S := 1.9
	var R := 2.4   # (the rings)
	DenSkull.skull(k, Transform3D(Basis(Vector3.UP, 0.3).scaled(Vector3.ONE * 0.95), Vector3(-2.93, bed - DenSkull.on_surface(Vector3.DOWN, 0).y * 0.95, -0.43)), 1.0, 0)
	var iron := _st(k, "iron")
	for e: Array in [[-2.6, -0.56, GILT], [-2.44, -0.4, Color(0.75, 0.75, 0.78)], [-2.27, -0.58, GILT]]:
		DD._ring(gilt if e[2] == GILT else iron, Vector3(e[0], bed + 0.008 * R, e[1]), Vector3.RIGHT, Vector3.BACK, 0.022 * R, 0.006 * R, e[2], 12, 4)
		DD._blob(_st(k, "obsidian"), Vector3(float(e[0]) + 0.022 * R, bed + 0.016 * R, e[1]), Vector3.ONE * 0.011 * R, DD.OBSIDIAN, {"lat": 3, "lon": 6})
	for e: Array in [[-2.7, -0.03, Color(0.8, 0.05, 0.05)], [-2.34, -0.01, Color(0.2, 0.7, 0.2)]]:
		var p := Vector3(e[0], bed + 0.006, e[1])
		DD._lathe(gilt, [[0.045 * S, 0.0], [0.045 * S, 0.008 * S], [0.0, 0.01 * S]], p, 14, GILT)
		DD._blob(_st(k, "ds_potion"), p + Vector3(0, 0.012 * S, 0), Vector3(0.018, 0.01, 0.018) * S, Color(e[2].r, e[2].g, e[2].b, 1.0), {"lat": 3, "lon": 8})
		var loop := []
		var lr := []
		for j in 13:
			var a := TAU * j / 12.0
			loop.append(p + Vector3(0.045 * sin(a), 0.003, -0.1 + 0.055 * cos(a) + 0.03 * cos(a) * cos(a)) * S)
			lr.append(0.0025 * S)
		DD._sweep(gilt, loop, lr, 3, GILT)
	# a bone dagger, its point toward the middle of the case
	var dg := Vector3(-2.2, bed + 0.012 * S, 0.0)
	var dd := Vector3(1.0, 0.0, -0.45).normalized()
	var dn := Vector3(-dd.z, 0.0, dd.x)
	DD._sweep(_st(k, "bone"), [dg, dg + dd * 0.1 * S], [0.012 * S, 0.014 * S], 6, BONE)
	DD._point(_st(k, "bone"), dg + dd * 0.1 * S, Vector3(0, 0.008 * S, 0), dn * 0.022 * S, dg + dd * 0.29 * S, BONE.lightened(0.1), 4)
	# a pair of bone dice, black pips on every face you can see (Ted, Dec 10 c: "What are the white cubes...?": they
	# were plain cubes); opposite faces add to seven. [where, top, +x, +z]
	var pips := {1: [Vector2.ZERO], 2: [Vector2(-1, -1), Vector2(1, 1)], 3: [Vector2(-1, -1), Vector2.ZERO, Vector2(1, 1)],
		4: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]}
	pips[5] = pips[4] + [Vector2.ZERO]
	pips[6] = pips[4] + [Vector2(-1, 0), Vector2(1, 0)]
	var soot := _st(k, "soot")
	for e: Array in [[Vector3(-3.06, 0, -0.06), 5, 3, 1], [Vector3(-2.95, 0, 0.04), 6, 2, 4]]:
		var dc: Vector3 = e[0]
		var rb := Basis(Vector3.UP, dc.x * 7.0)
		var h := 0.016 * S
		var mid := Vector3(dc.x, bed + h, dc.z)
		DD._box(_st(k, "bone"), mid, Vector3.ONE * 2.0 * h, BONE.lightened(0.15), rb)
		for f: Array in [[Vector3.UP, e[1]], [Vector3.RIGHT, e[2]], [Vector3.LEFT, 7 - int(e[2])], [Vector3.BACK, e[3]], [Vector3.FORWARD, 7 - int(e[3])]]:
			var n: Vector3 = rb * (f[0] as Vector3)
			var ta: Vector3 = rb * (Vector3.RIGHT if absf((f[0] as Vector3).x) < 0.5 else Vector3.BACK)
			var tb := n.cross(ta)
			for q: Vector2 in pips[f[1]]:
				DD._lathe(soot, [[0.0062, 0.0], [0.0, 0.0]], mid + n * (h + 0.0008) + (ta * q.x + tb * q.y) * h * 0.52, 8, Color(0.04, 0.02, 0.02), Basis(ta, n, ta.cross(n)))
	# a heart in a little iron cage
	var hc := Vector3(-1.94, bed, -0.43)
	DD._blob(_st(k, "gum"), hc + Vector3(0, 0.06, 0) * S, Vector3(0.04, 0.05, 0.035) * S, Color(0.45, 0.06, 0.07), {"lat": 5, "lon": 8, "lump": 0.12, "seed": 2.0})
	for i in 6:
		var a := TAU * i / 6.0
		DD._sweep(iron, [hc + Vector3(cos(a) * 0.06, 0, sin(a) * 0.06) * S, hc + Vector3(cos(a) * 0.065, 0.07, sin(a) * 0.065) * S, hc + Vector3(0, 0.14, 0) * S], [0.004 * S, 0.004 * S, 0.004 * S], 3, IRON)
	DD._ring(iron, hc + Vector3(0, 0.003, 0) * S, Vector3.RIGHT, Vector3.BACK, 0.062 * S, 0.005 * S, IRON, 16, 3)



# The cauldron: on three clawed legs over a bed of coals, a rolled lip, a green brew a bone paddle stirs round, bubbles
# coming up in it and popping (demon_store_brew.gd).
static func _cauldron(k: Dictionary) -> void:
	var at := CAULDRON
	var iron := _st(k, "iron")
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		var dir := Vector3(cos(a), 0, sin(a))
		DD._sweep(iron, [at + dir * 0.48 + Vector3(0, 0.03, 0), at + dir * 0.44 + Vector3(0, 0.2, 0), at + dir * 0.4 + Vector3(0, 0.45, 0)], [0.04, 0.035, 0.035], 5, IRON, {"hard": true, "twist": 1.5})
		for t in 3:
			var td := dir.rotated(Vector3.UP, (t - 1) * 0.55)
			DD._point(iron, at + dir * 0.48 + Vector3(0, 0.03, 0), Vector3(0, 0.03, 0), td.cross(Vector3.UP) * 0.025, at + dir * 0.48 + td * 0.13, IRON_PALE, 4)
	# the pot: outside up from the base, over the lip, down inside to just under the brew (whose edge ends in the iron)
	DD._lathe(iron, [[0.0, 0.3], [0.2, 0.3], [0.38, 0.4], [0.47, 0.6], [0.47, 0.8], [0.42, 0.98], [0.42, 1.0, true], [0.47, 1.02], [0.47, 1.05], [0.44, 1.06], [0.4, 1.02], [0.41, 0.9]], at, 24, IRON)
	# the brew, its froth, the bone paddle stirring it round and the bubbles that come up and pop (Ted, Dec 10, T21):
	# demon_store_brew.gd, all moved by their shaders
	DSB.build(k, at)
	# ears and a bail handle
	for s: float in [-1.0, 1.0]:
		DD._ring(iron, at + Vector3(s * 0.5, 0.92, 0), Vector3(0, 1, 0), Vector3(0, 0, 1), 0.05, 0.012, IRON, 8, 4)
	# coals under it on a stone hearth
	DD._lathe(_st(k, "stone"), [[0.52, 0.0], [0.55, 0.02], [0.52, 0.07], [0.0, 0.075]], at, 14, DD.BASALT)
	DD._coals(k, at + Vector3(0, 0.08, 0), 0.32, 12, 2.0)


# What stands in the display windows (kept to the sides of the broken light, so the way in stays clear): a
# stack of skulls and candles on the left, candles on the tiered stand on the right.
static func _window_goods(k: Dictionary, look: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 990 + look
	# left: a pyramid of skulls in the left-hand light's corner
	var base := Vector3(-4.55, SHOW, 3.75)
	var sy := -DenSkull.on_surface(Vector3.DOWN, 2).y * 0.85
	for e: Array in [[Vector3(-0.1, 0, 0), 2], [Vector3(0.12, 0, -0.06), 3]]:
		var p: Vector3 = base + e[0] + Vector3(0, sy, 0)
		DenSkull.skull(k, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * 0.85), p), 1.0, e[1])
	_candle(k, base + Vector3(0.38, 0, 0.1), 0.22, 0.03)
	_candle(k, base + Vector3(-0.32, 0, 0.12), 0.14, 0.03)
	# right: the tiered stand is bare for the map's potion props (Ted, Dec 9, S1; the two crossed pitchforks that
	# stood in the left window went with the barrel, S3); a cluster of candles on its top step
	_candles(k, Vector3(3.15, SHOW + 0.62, 3.95), 2)
	_candle(k, Vector3(4.35, SHOW, 3.8), 0.26, 0.032)
	_candle(k, Vector3(4.55, SHOW, 3.65), 0.16, 0.03)
	_candle(k, Vector3(2.4, SHOW, 3.85), 0.2, 0.03)
