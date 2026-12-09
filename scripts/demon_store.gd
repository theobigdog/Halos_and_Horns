# The demon store (Ted, Dec 6: "Make a demon store with a style to blend the styles of demon den and the walk-in
# structures"). A corner shop a demon would keep, "Sin & Sundries": the music store's size and its kind of
# storefront (pilasters, a fascia with the name, display windows either side of a wide door, a cornice) built in
# the Den's stuff (basalt brick, forged iron, bone, charred timber, embers). Its roof is its own: a mansard of
# banded fish-scale slates with two dormers that glare like eyes, iron cresting and a pair of horns on top. The
# awnings are bat wings. Inside, dark and lit by caged candles and a bubbling cauldron: a counter with a register,
# shelves of potions, jars and horn polish, bins of brimstone, a case of cursed trinkets, pitchforks in a barrel
# and on a rack, three paintings of its own (HouseKit.hang). All of it is the building (static, not props); the floor
# is left wide for play.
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
const MS = preload("res://scripts/music_store.gd")
const RM = preload("res://scripts/refined_models.gd")
const DenSkull = preload("res://scripts/den_skull.gd")
const BrokenGlass = preload("res://scripts/broken_glass.gd")
const Graphics = preload("res://scripts/graphics.gd")
const DK = preload("res://scripts/door_kit.gd")
const HK = preload("res://scripts/house_kit.gd")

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
const BARREL := Vector3(-1.66, FLOOR, 2.72)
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
	# basalt walls, the side windows framed in dressed stone (Bld.frames: jambs, arch stones, a sill)
	b.shell(DD.BRICK, W, D, 0.0, H, ops, wall, STONE, null, true, T, true, DD.TRIM)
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
	HB._step(b, 0.0, hd + 0.14, 2.5, Color("#6a645c"))
	b.solid(Vector3(-1.25, 0.0, hd), Vector3(1.25, 0.1, hd + 0.14))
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
	b.shell(HB.TIMBER, W - T * 2.0 + 0.04, D - T * 2.0 + 0.04, 1.06, 1.15, HK.bands(ops, 0.14, doors, -1, DK, 2), paint.darkened(0.45), paint, null, false, 0.07, false)
	b.ab(HB.PLANKS, Vector3(-hw + T + 0.002, CEIL, -hd + T + 0.002), Vector3(hw - T - 0.002, CEIL + 0.035, hd - T - 0.002), Color("#3a2a22"), false)
	b.solid(Vector3(-hw + T, CEIL + 0.04, -hd + T), Vector3(hw - T, H, hd - T))
	for z: float in BEAMS_Z:   # (the beams are dress()'s: charred, on forged brackets)
		b.solid(Vector3(-hw + T, BEAM_Y, z - 0.11), Vector3(hw - T, CEIL, z + 0.11))
	_counter(b, HB, paint)
	_shelving(b, HB)
	_floor_pieces(b, HB, paint, vel)
	_roof_shapes(b)
	b.lo = b.lo.min(Vector3(-hw - 0.32, 0.0, -hd - 0.32))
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


# On the floor: the trinket case, the brimstone bins, the pitchfork barrel, the cauldron; what is in the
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
	b.cbox(BARREL + Vector3(0, 0.45, 0), Vector3(0.58, 0.9, 0.58))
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
	_rack(k)
	_bins(k)
	_vitrine(k)
	_barrel(k)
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
const MODES := {"ds_found": 0, "ds_floor": 1, "ds_slate": 2, "ds_potion": 3, "ds_sulfur": 4, "ds_gilt": 5, "ds_lamp": 6, "ds_eye": 7, "ds_obsidian": 8}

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
		// brimstone. Alpha 1: a lump of sulphur crystal, flat facets (the mesh is flat-shaded), pale lemon with
		// ochre staining and a faint glow from inside where light catches an edge. Alpha under 1: the crushed bed
		// under the lumps, coarse grit, darker.
		float c1 = n3(lp * 60.0);
		if (a > 0.9) {
			float stain = smoothstep(0.45, 0.8, n3(lp * 14.0 + 3.0));
			col = COLOR.rgb * (0.85 + 0.25 * c1);
			col = mix(col, vec3(0.62, 0.42, 0.1), stain * 0.55);
			col += vec3(1.0, 0.95, 0.6) * fres * 0.35;
			emit = COLOR.rgb * vec3(1.0, 0.85, 0.35) * (0.06 + 0.12 * fres) * (0.85 + 0.15 * sin(TIME * 0.9 + lp.x * 9.0));
			rough = 0.32 + 0.25 * stain;
			spec = 0.55;
			height = c1 * 0.0015;
		} else {
			float grain = n3(lp * 70.0);
			col = COLOR.rgb * (0.75 + 0.35 * grain) * (0.85 + 0.25 * n3(lp * 9.0));
			col = mix(col, vec3(0.36, 0.25, 0.07), smoothstep(0.55, 0.8, n3(lp * 21.0 + 5.0)) * 0.5);
			rough = 0.9;
			height = grain * 0.003;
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
	elif m == "ds_dpaint":
		mat = MS.door_paint(low)
	elif m == "ds_kiron":
		mat = DD.part_material("iron", low)
	elif m == "gold":
		mat = MS._mat("gold")
	elif m == "paint":
		mat = RM._paint(Color.WHITE, 0.6, 0.0)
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
			if r0 > 0.00001:
				DD._t(st, v00, v10, v11, c0, out, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6), c1, c1)
			if r1 > 0.00001:
				DD._t(st, v00, v11, v01, c0, out, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6), c1, c0)
			elif r0 > 0.00001:
				pass
			if r0 <= 0.00001:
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
	var fl := []
	for fy: float in [0.0, 0.01, 0.022, 0.037, 0.052, 0.07]:
		fl.append(at + Vector3(0, h + 0.003 + fy, 0))
	DD._sweep(_st(k, "flame"), fl, [0.0025, 0.008, 0.01, 0.0085, 0.005, 0.0005], 6, IRON, {"open": true,
			"col": func(u: float) -> Color: return Color(ph, 0, 0, u)})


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
		for fq: Array in [[Vector3.BACK, Vector3.RIGHT], [Vector3.LEFT, Vector3.BACK], [Vector3.RIGHT, Vector3.BACK], [Vector3.UP, Vector3.RIGHT]]:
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
		DD._lathe(lead, [[0.12, -0.04], [0.11, 0.04], [0.05, 0.08], [0.04, 0.4], [0.08, 0.45], [0.03, 0.5]], base, 8, IRON)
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
		var spring := wy1 - r
		DD._box(paint, Vector3(cx, (y0 + wy1) * 0.5 + 0.02, zf - 0.03), Vector3(hw * 2.0 + 0.02, wy1 - y0 + 0.06, 0.1), pc)
		DD._box(paint, Vector3(cx, y0 + 0.04, zf + 0.05), Vector3(hw * 2.0 + 0.16, 0.08, 0.16), pc.lightened(0.08))
		# the eye: a round-headed pane, UV -1..1 across and up
		var pts := []
		var uvs := []
		var n := 14
		pts.append(Vector3(cx - r, wy0, zf + 0.025))
		pts.append(Vector3(cx + r, wy0, zf + 0.025))
		for i in n + 1:
			var a := PI * i / n
			pts.append(Vector3(cx + r * cos(a), spring + r * sin(a), zf + 0.025))
		var mid := Vector3(cx, (wy0 + wy1) * 0.5, zf + 0.025)
		var half := Vector2(r, (wy1 - wy0) * 0.5)
		for i in pts.size():
			var p: Vector3 = pts[i]
			var q: Vector3 = pts[(i + 1) % pts.size()]
			DD._t(eye, mid, p, q, Color.WHITE, Vector3.BACK, Vector2.ZERO, Vector2((p.x - mid.x) / half.x, (p.y - mid.y) / half.y), Vector2((q.x - mid.x) / half.x, (q.y - mid.y) / half.y))
		# its frame: an iron ring round the head, a sill, lids (the hood's shadow does the brow)
		var arc := []
		for i in n + 1:
			var a := PI * i / n
			arc.append(Vector3(cx + (r + 0.03) * cos(a), spring + (r + 0.03) * sin(a), zf + 0.04))
		DD._sweep(iron, [Vector3(cx + r + 0.03, wy0, zf + 0.04)] + arc + [Vector3(cx - r - 0.03, wy0, zf + 0.04)], [0.03, 0.03, 0.03, 0.03, 0.03, 0.03, 0.03, 0.03, 0.03, 0.03, 0.03, 0.03, 0.03, 0.03, 0.03, 0.03, 0.03], 4, IRON, {"hard": true})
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
		# flames licking up off the letter: a few tongues across its width, rooted in its middle, each to its own time
		var gw := float(g[0]) * h
		if gw > 0.0 and ch != " ":
			var nt := maxi(2, int(ceil(gw / 0.1)))
			for i in nt:
				var cx := x + gw * (i + 0.5) / nt + frng.randf_range(-0.02, 0.02)
				var fw := frng.randf_range(0.11, 0.17)
				var fh := frng.randf_range(0.22, 0.36)
				_flame(flames, base + Vector3(cx, h * 0.62, -0.005 - 0.004 * (tongue % 3)), fw, fh, frng.randf())
				tongue += 1
		x += (float(g[0]) + gap) * h
	# the gilt bead round the fascia, and a gilt spike-ended bar under the name
	var gilt := _st(k, "ds_gilt")
	var z := D * 0.5 + 0.108
	var y0: float = FASCIA[0] + 0.05
	var y1: float = FASCIA[1] - 0.04
	DD._sweep(gilt, [Vector3(-4.9, y0, z), Vector3(4.9, y0, z), Vector3(4.9, y1, z), Vector3(-4.9, y1, z), Vector3(-4.9, y0, z)], [0.014, 0.014, 0.014, 0.014, 0.014], 4, GILT, {"hard": true})
	for sx: float in [-1.0, 1.0]:
		var e := Vector3(sx * (total * h * 0.5 + 0.28), (FASCIA[0] + FASCIA[1]) * 0.5, z + 0.01)
		DD._point(gilt, e, Vector3(0, 0.07, 0), Vector3(0, 0, 0.015), e + Vector3(sx * 0.32, 0, 0), GILT, 4)
		DD._point(gilt, e, Vector3(0, 0.07, 0), Vector3(0, 0, 0.015), e - Vector3(sx * 0.12, 0, 0), GILT, 4)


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
			DD._grp(skin)
			for r in rows:
				for c in cols:
					var a: Vector3 = grid[r][c]
					var b: Vector3 = grid[r][c + 1]
					var cc: Vector3 = grid[r + 1][c + 1]
					var d: Vector3 = grid[r + 1][c]
					var up := (b - a).cross(d - a).normalized()
					if up.y < 0.0:
						up = -up
					DD._q(skin, a + up * 0.003, b + up * 0.003, cc + up * 0.003, d + up * 0.003, lc, up)
					DD._q(skin, a - up * 0.003, b - up * 0.003, cc - up * 0.003, d - up * 0.003, lc.darkened(0.25), -up)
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
	for dd: Dictionary in doors:
		DK.draw(k, dd)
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
		DD._lathe(paint, [[0.05, -0.12], [0.06, -0.08], [0.13, 0.08], [0.13, 0.1]], top, 6, pc)
		DD._lathe(_st(k, "soot"), [[0.12, 0.1], [0.0, 0.05]], top, 6, IRON)
		var pts := [top + Vector3(0, -0.12, 0), top + Vector3(0, -2.0, 0), Vector3(top.x, 0.32, top.z), Vector3(top.x, 0.12, top.z - 0.14)]
		DD._sweep(paint, pts, [0.045, 0.045, 0.045, 0.05], 6, pc)
		for y: float in [1.0, 2.2, 3.4]:
			DD._ring(iron, Vector3(top.x, y, top.z), Vector3.RIGHT, Vector3.BACK, 0.05, 0.012, IRON_PALE, 8, 3)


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
	DD._lathe(iron, [[0.0, -hh - 0.04 * s], [hw2 * 1.25, -hh - 0.02 * s], [hw2 * 1.3, -hh]], c, 4, IRON, Basis(Vector3.UP, PI * 0.25))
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
	var led := Vector3(3.6, y, -1.8)
	DD._box(_st(k, "leather"), led + Vector3(0, 0.012, 0), Vector3(0.44, 0.024, 0.3), Color(0.25, 0.06, 0.05), Basis(Vector3.UP, 0.15))
	for s: float in [-1.0, 1.0]:
		DD._box(_st(k, "paint"), led + Vector3(s * 0.105, 0.03, 0).rotated(Vector3.UP, 0.15), Vector3(0.2, 0.014, 0.28), Color(0.78, 0.72, 0.58), Basis(Vector3.UP, 0.15) * Basis(Vector3.BACK, -s * 0.06))
	var cs := Vector3(1.25, y, -1.7)
	DD._lathe(iron, [[0.07, 0.0], [0.07, 0.01], [0.02, 0.03], [0.015, 0.1], [0.035, 0.11], [0.03, 0.12]], cs, 8, IRON)
	_candle(k, cs + Vector3(0, 0.12, 0), 0.16)
	var bell := Vector3(4.0, y, -1.62)
	DD._lathe(_st(k, "ds_gilt"), [[0.05, 0.0], [0.05, 0.008], [0.042, 0.02], [0.03, 0.05], [0.012, 0.075], [0.0, 0.08]], bell, 10, GILT)   # (10 sides: 2.4 mm off round, the model standard's 2.5)
	DD._lathe(iron, [[0.055, -0.004], [0.055, 0.0]], bell, 10, IRON)


# The register: a cast-iron till on clawed feet, bone keys in rows, a drawer, a crank with a skull knob, the
# amount window under a little arch with horns.
static func _register(k: Dictionary) -> void:
	var iron := _st(k, "iron")
	var gilt := _st(k, "ds_gilt")
	var bone := _st(k, "bone")
	var y := float(COUNTER[4]) + 0.06
	var c := Vector3(2.55, y, -1.78)
	var face := Basis(Vector3.UP, 0.12)
	var at := func(p: Vector3) -> Vector3: return c + face * p
	for f: Vector3 in [Vector3(-0.2, 0, -0.12), Vector3(0.2, 0, -0.12), Vector3(-0.2, 0, 0.12), Vector3(0.2, 0, 0.12)]:
		DD._blob(iron, at.call(f + Vector3(0, 0.02, 0)), Vector3(0.025, 0.022, 0.025), IRON, {"lat": 3, "lon": 6})
	# the drawer box, the sloped key bed, the tall back with the window
	DD._block(iron, at.call(Vector3(0, 0.035, 0)), Vector2(0.24, 0.17), at.call(Vector3(0, 0.13, 0)), Vector2(0.24, 0.17), IRON, face)
	DD._box(gilt, at.call(Vector3(0, 0.085, 0.172)), Vector3(0.36, 0.06, 0.01), GILT, face)
	DD._box(iron, at.call(Vector3(0, 0.085, 0.179)), Vector3(0.06, 0.016, 0.012), IRON_PALE, face)
	DD._block(iron, at.call(Vector3(0, 0.13, -0.02)), Vector2(0.23, 0.15), at.call(Vector3(0, 0.2, -0.09)), Vector2(0.23, 0.08), IRON.lightened(0.04), face)
	DD._block(iron, at.call(Vector3(0, 0.2, -0.12)), Vector2(0.22, 0.05), at.call(Vector3(0, 0.42, -0.12)), Vector2(0.2, 0.045), IRON, face)
	# the keys: three rows of five on stems, bone caps
	var slope := Basis(Vector3.RIGHT, -0.55)
	for row in 3:
		for col in 5:
			var p: Vector3 = at.call(Vector3(-0.16 + col * 0.08, 0.15 + row * 0.022, 0.08 - row * 0.05))
			DD._lathe(bone, [[0.018, 0.0], [0.019, 0.012], [0.0, 0.016]], p + Vector3(0, 0.012, 0), 7, BONE.lightened(0.05), face * slope)
	# the window: an arch of gilt, three numbers showing (dark cards with bone figures), horns either side
	var wc: Vector3 = at.call(Vector3(0, 0.33, -0.068))
	DD._box(_st(k, "paint"), wc, Vector3(0.2, 0.07, 0.006), Color(0.07, 0.05, 0.05), face)
	for i in 3:
		DD._box(_st(k, "paint"), wc + face * Vector3(-0.06 + i * 0.06, 0.0, 0.004), Vector3(0.012, 0.045, 0.004), Color(0.85, 0.8, 0.65), face)
	DD._sweep(gilt, [wc + face * Vector3(-0.12, -0.05, 0.01), wc + face * Vector3(-0.12, 0.04, 0.01), wc + face * Vector3(0, 0.09, 0.01), wc + face * Vector3(0.12, 0.04, 0.01), wc + face * Vector3(0.12, -0.05, 0.01)], [0.008, 0.008, 0.008, 0.008, 0.008], 4, GILT)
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


# Potions on the left wall's shelves: flasks round and tall, square bottles, vials, each a glowing brew under
# a cork or a wax seal, some with a paper label; now and then a skull or a candle between. The top shelf has the
# big ones.
static func _potions(k: Dictionary) -> void:
	var pot := _st(k, "ds_potion")
	var rng := RandomNumberGenerator.new()
	rng.seed = 6061
	var lx := -W * 0.5 + T
	# the bottom shelf: specimen jars, big ones
	for i in 5:
		_jar(k, Vector3(lx + 0.22, 0.5, -2.35 + i * 0.8), rng, 1.45, 0.0)
	var shelves := [1.05, 1.6, 2.15]
	for si in shelves.size():
		var y: float = shelves[si]
		var z := -2.6 + rng.randf() * 0.05
		while z < 1.15:
			var bay := fposmod(z + 2.7, 1.0)
			if bay < 0.09:
				z += 0.07
				continue
			var kind := rng.randi() % 5
			var s := rng.randf_range(0.95, 1.3)
			var wdt: float = [0.13, 0.09, 0.15, 0.05, 0.16][kind] * s
			var at := Vector3(lx + 0.22 + rng.randf_range(-0.07, 0.07), y, z + wdt * 0.5)
			var r := rng.randf()
			if r < 0.08:
				_candle(k, at, rng.randf_range(0.08, 0.18), 0.02)
				z += 0.1
				continue
			_bottle(k, pot, at, kind, s, BREWS[rng.randi() % BREWS.size()], rng)
			z += wdt + rng.randf_range(0.2, 0.36)
	# the top shelf: three big flasks, a skull between them, a fat candle
	for e: Array in [[-2.3, 0, 2.0], [-1.2, 1, 1.9], [0.55, 4, 2.0]]:
		_bottle(k, pot, Vector3(lx + 0.22, 2.7, e[0]), e[1], e[2], BREWS[rng.randi() % BREWS.size()], rng)
	DenSkull.skull(k, Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.3).scaled(Vector3.ONE * 0.9), Vector3(lx + 0.22, 2.7 - DenSkull.on_surface(Vector3.DOWN, 2).y * 0.9, -0.35)), 1.0, 2)
	_candle(k, Vector3(lx + 0.2, 2.7, 0.05), 0.2, 0.035)


const BREWS := [Color(0.85, 0.08, 0.05), Color(0.3, 0.95, 0.15), Color(0.6, 0.15, 0.95), Color(1.0, 0.5, 0.06), Color(0.1, 0.6, 0.85), Color(0.95, 0.85, 0.2)]


# One bottle (the Den's kit, this file's potion shader): kind 0 round flask, 1 tall bottle, 2 square, 3 vial,
# 4 squat jar with a wide neck.
static func _bottle(k: Dictionary, pot: SurfaceTool, at: Vector3, kind: int, s: float, brew: Color, rng: RandomNumberGenerator) -> void:
	var glass := Color(brew.r * 0.5 + 0.05, brew.g * 0.5 + 0.05, brew.b * 0.5 + 0.05, 0.5)
	var liquid := Color(brew.r, brew.g, brew.b, 1.0)
	var fill := rng.randf_range(0.4, 0.9)
	var prof: Array
	var sides := 6
	match kind:
		0:
			var r := 0.065 * s
			prof = [[0.0, 0.0], [r * 0.7, 0.0], [r, r * 0.6], [r * 0.8, r * 1.6], [r * 0.28, r * 2.0], [r * 0.25, r * 2.6]]
		1:
			var r := 0.045 * s
			prof = [[0.0, 0.0], [r, 0.0], [r, r * 4.0], [r * 0.32, r * 4.9], [r * 0.3, r * 6.0]]
		2:
			var r := 0.075 * s
			prof = [[0.0, 0.0], [r, 0.0], [r, 0.16 * s], [r * 0.3, 0.2 * s], [r * 0.28, 0.24 * s]]
			sides = 4
		3:
			var r := 0.022 * s
			prof = [[0.0, 0.0], [r, 0.0], [r, 0.12 * s], [r * 0.7, 0.14 * s]]
			sides = 5
		_:
			var r := 0.08 * s
			prof = [[0.0, 0.0], [r, 0.0], [r, 0.12 * s], [r * 0.7, 0.16 * s]]
	var hmax: float = prof[prof.size() - 1][1]
	var neck := hmax
	# split the profile at the brew's level: liquid below, empty glass above (the line crisp)
	var level := hmax * fill * 0.8
	var out := []
	for i in prof.size():
		var p: Array = prof[i]
		if i > 0:
			var q: Array = prof[i - 1]
			if float(q[1]) < level and float(p[1]) >= level:
				var t := (level - float(q[1])) / maxf(float(p[1]) - float(q[1]), 0.0001)
				var rl := lerpf(q[0], p[0], t)
				out.append([rl, level, liquid])
				out.append([rl, level + 0.001, glass])
		out.append([p[0], p[1], liquid if float(p[1]) < level else glass])
	var bas := Basis(Vector3.UP, PI * 0.25) if sides == 4 else Basis(Vector3.UP, rng.randf() * TAU)
	_lathe_c(pot, out, at, sides, bas)
	# a stopper: cork, or red wax (either closes the neck)
	var top_r: float = prof[prof.size() - 1][0]
	if rng.randf() < 0.6:
		DD._lathe(_st(k, "leather"), [[top_r * 0.9, neck - 0.012], [top_r * 1.08, neck + 0.02 * s], [0.0, neck + 0.022 * s]], at, 5, Color(0.55, 0.4, 0.25))
	else:
		DD._lathe(_st(k, "gloss"), [[top_r * 1.2, neck - 0.01], [top_r * 1.15, neck + 0.012], [0.0, neck + 0.016]], at, 6, Color(0.45, 0.03, 0.03))
	# a paper label round the belly on some (a band: the bottle's own sides, a hair out)
	if kind != 3 and rng.randf() < 0.4:
		var lr: float = prof[2][0]
		var ly: float = minf(float(prof[2][1]) * 0.5, hmax * 0.35)
		DD._lathe(_st(k, "paint"), [[lr * 1.03 + 0.001, ly - 0.025 * s], [lr * 1.03 + 0.001, ly + 0.025 * s]], at, sides, Color(0.75, 0.68, 0.5).darkened(rng.randf() * 0.3), bas)


# Behind the counter: specimen jars (an eye or two in each), more potions, candles, a skull, horn polish; big
# jars on the bottom shelf; and up on the wall over the shelves, horns for sale on plaques.
static func _back_shelf(k: Dictionary) -> void:
	var pot := _st(k, "ds_potion")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7171
	var z := -D * 0.5 + T + 0.2
	var x0 := float(COUNTER[0]) + 0.75
	var x1 := W * 0.5 - T - 0.1
	for i in 3:
		_jar(k, Vector3(x0 + 0.35 + i * 0.85, 0.62, z), rng, 1.6)
	DenSkull.skull(k, Transform3D(Basis(Vector3.UP, 0.25).scaled(Vector3.ONE * 0.9), Vector3(x0 + 2.9, 0.62 - DenSkull.on_surface(Vector3.DOWN, 3).y * 0.9, z)), 1.0, 3)
	for e: Array in [[0.3, 0, 1.9], [1.3, 1, 2.0], [2.45, 4, 1.8]]:
		_bottle(k, pot, Vector3(x0 + float(e[0]), 3.02, z), e[1], e[2], BREWS[rng.randi() % 3], rng)
	_candle(k, Vector3(x0 + 1.85, 3.02, z), 0.22, 0.035)
	for y: float in [1.22, 1.82, 2.42]:
		var x := x0 + rng.randf() * 0.1
		while x < x1 - 0.15:
			var r := rng.randf()
			if r < 0.3:
				_jar(k, Vector3(x + 0.08, y, z), rng)
				x += 0.16
			elif r < 0.66:
				var kind := rng.randi() % 5
				_bottle(k, pot, Vector3(x + 0.07, y, z + rng.randf_range(-0.05, 0.05)), kind, rng.randf_range(1.0, 1.3), BREWS[rng.randi() % 3], rng)
				x += 0.15
			elif r < 0.8:
				_tins(k, Vector3(x + 0.07, y, z), rng)
				x += 0.15
			elif r < 0.86:
				_candle(k, Vector3(x + 0.04, y, z), rng.randf_range(0.1, 0.2), 0.022)
				x += 0.08
			else:
				x += 0.12   # (a gap: something sold)
			x += rng.randf_range(0.26, 0.4)
	# horns on plaques over the shelves
	for i in 3:
		var c := Vector3(x0 + 0.4 + i * 1.25, 3.55, -D * 0.5 + T + 0.03)
		DD._block(_st(k, "wood"), c + Vector3(0, -0.12, 0), Vector2(0.18, 0.02), c + Vector3(0, 0.12, 0), Vector2(0.14, 0.02), Color(0.2, 0.12, 0.08, 0.0), Basis(), true, 3.0)
		for sx: float in [-1.0, 1.0]:
			var hp := []
			var hr := []
			for j in 7:
				var u := j / 6.0
				var curl: float = [1.0, 2.2, 3.0][i]
				hp.append(c + Vector3(sx * (0.06 + 0.25 * sin(u * curl * 0.8)), 0.3 * sin(u * 1.6) * (1.0 if i != 1 else 0.6) - 0.08 * u, 0.04 + 0.12 * (1.0 - cos(u * curl)) * 0.5))
				hr.append(maxf(0.05 * pow(1.0 - u, 0.9), 0.003))
			DD._sweep(_st(k, "horn"), hp, hr, 5, [BONE.darkened(0.15), Color(0.2, 0.17, 0.15), Color(0.5, 0.32, 0.2)][i])


# A specimen jar: a squat glass of murky brew with an eye or two floating in it, an iron lid.
static func _jar(k: Dictionary, at: Vector3, rng: RandomNumberGenerator, s := 1.0, face := PI * 0.5) -> void:
	var pot := _st(k, "ds_potion")
	var r := 0.07 * s
	var h := 0.2 * s
	var murk: Color = [Color(0.5, 0.55, 0.2, 1.0), Color(0.55, 0.2, 0.15, 1.0), Color(0.3, 0.4, 0.45, 1.0)][rng.randi() % 3]
	var glass := Color(murk.r * 0.4, murk.g * 0.4, murk.b * 0.4, 0.5)
	_lathe_c(pot, [[0.0, 0.0, murk], [r, 0.0, murk], [r, h * 0.75, murk], [r, h * 0.755, glass], [r * 0.85, h, glass]], at, 7)
	DD._lathe(_st(k, "iron"), [[r * 0.9, h - 0.005], [r * 0.95, h + 0.025 * s], [0.0, h + 0.03 * s]], at, 7, IRON)
	# eyes pressed to the glass (an iris and a pupil on a ball), looking out
	for i in (rng.randi_range(1, 2) if s > 1.2 else 1):   # (the small jars: one eye)
		var a := rng.randf_range(-0.5, 0.5) + face
		var out := Vector3(cos(a), 0, sin(a))
		var p := at + out * (r - 0.012 * s) + Vector3(0, (0.05 + i * 0.05) * s, 0)   # (pressed to the glass: the brew is murk)
		var eb := Basis(out.cross(Vector3.UP).normalized(), Vector3.UP, out)
		DD._blob(_st(k, "gloss"), p, Vector3.ONE * 0.028 * s, Color(0.92, 0.88, 0.8), {"lat": 3, "lon": 6})
		DD._blob(_st(k, "gloss"), p + out * 0.023 * s, Vector3(0.016, 0.016, 0.007) * s, [Color(0.7, 0.05, 0.02), Color(0.9, 0.7, 0.1), Color(0.2, 0.5, 0.2)][rng.randi() % 3], {"lat": 2, "lon": 6}, eb)
		DD._blob(_st(k, "gloss"), p + out * 0.029 * s, Vector3(0.004, 0.012, 0.003) * s, Color(0.02, 0.02, 0.02), {"lat": 2, "lon": 4}, eb)


# A stack of horn polish: flat round tins, a gilt band round the lid, a horn printed on top.
static func _tins(k: Dictionary, at: Vector3, rng: RandomNumberGenerator) -> void:
	var gloss := _st(k, "gloss")
	var cols := [Color(0.55, 0.05, 0.05), Color(0.08, 0.08, 0.1), Color(0.75, 0.55, 0.1)]
	var n := rng.randi_range(1, 3)
	var y := 0.0
	for i in n:
		var c: Color = cols[(i + rng.randi()) % 3]
		var p := at + Vector3(rng.randf_range(-0.01, 0.01), y, rng.randf_range(-0.01, 0.01))
		DD._lathe(gloss, [[0.07, 0.0], [0.07, 0.035], [0.0, 0.036]], p, 8, c)
		DD._lathe(_st(k, "ds_gilt"), [[0.0715, 0.024], [0.0715, 0.033]], p, 8, GILT)
		DD._sweep(gloss, [p + Vector3(-0.03, 0.0368, 0.01), p + Vector3(0.0, 0.0368, -0.02), p + Vector3(0.03, 0.0368, -0.005)], [0.008, 0.007, 0.002], 3, c.lightened(0.35), {"squash": Vector2(1.0, 0.1)})
		y += 0.036


# The right wall: pitchforks standing in the rails, heads up, a row of polish tins on the shelf between.
static func _rack(k: Dictionary) -> void:
	var rx := W * 0.5 - T
	var rng := RandomNumberGenerator.new()
	rng.seed = 818
	for i in 5:
		var z := -1.32 + i * 0.4
		var foot := Vector3(rx - 0.16, FLOOR, z)
		var lean := Basis(Vector3.BACK, 0.05) * Basis(Vector3.RIGHT, rng.randf_range(-0.03, 0.03))
		_pitchfork(k, foot, lean, 1.95 + 0.1 * (i % 2), i)
	for i in 6:
		_tins(k, Vector3(rx - 0.15, 1.24, -1.35 + i * 0.3), rng)


# A pitchfork from its butt at `foot`, along bas.y: an ash shaft, a forged socket, three barbed tines
# (style 0..4: some with a fourth, some twisted).
static func _pitchfork(k: Dictionary, foot: Vector3, bas: Basis, ln: float, style: int) -> void:
	var up := bas.y.normalized()
	var side := bas.z.normalized()
	DD._sweep(_st(k, "paint"), [foot, foot + up * (ln - 0.3)], [0.016, 0.017], 6, Color(0.36, 0.24, 0.14).darkened(0.08 * style))
	var iron := _st(k, "iron")
	var s0 := foot + up * (ln - 0.32)
	DD._sweep(iron, [s0, s0 + up * 0.1, s0 + up * 0.13], [0.02, 0.022, 0.016], 6, IRON)
	var head := s0 + up * 0.13
	var tines := 3 if style % 2 == 0 else 4
	var spread := 0.09 if tines == 3 else 0.13
	DD._sweep(iron, [head - side * spread, head + side * spread], [0.012, 0.012], 4, IRON, {"hard": true})
	for t in tines:
		var o := lerpf(-spread, spread, float(t) / (tines - 1))
		var pts := []
		var rr := []
		for j in 4:
			var u := j / 3.0
			pts.append(head + side * (o * (1.0 + 0.15 * u)) + up * (0.32 * u) + bas.x * 0.02 * sin(u * PI))
			rr.append(maxf(0.01 * (1.0 - u * 0.85), 0.002))
		DD._sweep(iron, pts, rr, 4, IRON_PALE if style == 3 else IRON, {"hard": true, "twist": 2.0 if style == 4 else 0.0})
		var tip: Vector3 = pts[3]
		DD._point(iron, tip - up * 0.05, up * 0.008, side * 0.006, tip - up * 0.06 - side * signf(o + 0.001) * 0.03, IRON_PALE, 3)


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
		# the heap: a mound of crushed grit, and on it lumps of crystal, each one separate, more toward the top
		var mound := []
		for j in 6:
			var u := j / 5.0
			mound.append([lerpf(minf(bw, z1 - z0) * 0.5 - 0.03, 0.0, u), 0.68 + 0.13 * sin(u * PI * 0.5)])
		var prof := []
		for p: Array in mound:
			prof.append([p[0], p[1]])
		DD._lathe(sul, prof, Vector3(cx, 0.0, cz), 10, Color(0.46, 0.37, 0.12, 0.5), Basis().scaled(Vector3((bw - 0.04) / minf(bw, z1 - z0), 1.0, (z1 - z0 - 0.04) / minf(bw, z1 - z0))))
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
	DD._lathe(iron, [[0.0, -0.03], [0.055, -0.025], [0.06, 0.03]], sc + Vector3(-0.04, -0.07, -0.02), 8, IRON_PALE, Basis(Vector3.BACK, 0.7))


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
	# what is in it
	var bed := y0
	for e: Array in [[Vector3(-2.95, 0, -0.45), 0.3]]:
		var p: Vector3 = e[0]
		DenSkull.skull(k, Transform3D(Basis(Vector3.UP, e[1]).scaled(Vector3.ONE * 0.5), Vector3(p.x, bed - DenSkull.on_surface(Vector3.DOWN, 0).y * 0.5, p.z)), 1.0, 0)
	var iron := _st(k, "iron")
	for e: Array in [[-2.6, -0.5, GILT], [-2.45, -0.38, Color(0.75, 0.75, 0.78)], [-2.25, -0.52, GILT]]:
		DD._ring(gilt if e[2] == GILT else iron, Vector3(e[0], bed + 0.008, e[1]), Vector3.RIGHT, Vector3.BACK, 0.022, 0.006, e[2], 10, 4)
		DD._blob(_st(k, "obsidian"), Vector3(float(e[0]) + 0.022, bed + 0.016, e[1]), Vector3.ONE * 0.011, DD.OBSIDIAN, {"lat": 3, "lon": 5})
	for e: Array in [[-2.7, -0.05, Color(0.8, 0.05, 0.05)], [-2.25, 0.0, Color(0.2, 0.7, 0.2)]]:
		var p := Vector3(e[0], bed + 0.006, e[1])
		DD._lathe(gilt, [[0.045, 0.0], [0.045, 0.008], [0.0, 0.01]], p, 10, GILT)
		DD._blob(_st(k, "ds_potion"), p + Vector3(0, 0.012, 0), Vector3(0.018, 0.01, 0.018), Color(e[2].r, e[2].g, e[2].b, 1.0), {"lat": 3, "lon": 6})
		var loop := []
		var lr := []
		for j in 11:
			var a := TAU * j / 10.0
			loop.append(p + Vector3(0.045 * sin(a), 0.003, -0.1 + 0.055 * cos(a) + 0.03 * cos(a) * cos(a)))
			lr.append(0.0025)
		DD._sweep(gilt, loop, lr, 3, GILT)
	# a bone dagger
	var dg := Vector3(-1.85, bed + 0.012, -0.5)
	DD._sweep(_st(k, "bone"), [dg, dg + Vector3(0.1, 0, 0.02)], [0.012, 0.014], 6, BONE)
	DD._point(_st(k, "bone"), dg + Vector3(0.1, 0, 0.02), Vector3(0, 0.008, 0), Vector3(0.0, 0, 0.022), dg + Vector3(0.3, 0, 0.07), BONE.lightened(0.1), 4)
	# dice
	for e: Vector3 in [Vector3(-3.05, 0, -0.08), Vector3(-2.98, 0, 0.0)]:
		DD._box(_st(k, "bone"), Vector3(e.x, bed + 0.016, e.z), Vector3(0.032, 0.032, 0.032), BONE.lightened(0.15), Basis(Vector3.UP, e.x * 7.0))
	# a heart in a little iron cage
	var hc := Vector3(-2.0, bed, -0.42)
	DD._blob(_st(k, "gum"), hc + Vector3(0, 0.06, 0), Vector3(0.04, 0.05, 0.035), Color(0.45, 0.06, 0.07), {"lat": 5, "lon": 8, "lump": 0.12, "seed": 2.0})
	for i in 6:
		var a := TAU * i / 6.0
		DD._sweep(iron, [hc + Vector3(cos(a) * 0.06, 0, sin(a) * 0.06), hc + Vector3(cos(a) * 0.065, 0.07, sin(a) * 0.065), hc + Vector3(0, 0.14, 0)], [0.004, 0.004, 0.004], 3, IRON)
	DD._ring(iron, hc + Vector3(0, 0.003, 0), Vector3.RIGHT, Vector3.BACK, 0.062, 0.005, IRON, 10, 3)


# The barrel of pitchforks by the door.
static func _barrel(k: Dictionary) -> void:
	var at := BARREL
	var wood := Color(0.36, 0.24, 0.14, 0.0)
	var prof := [[0.22, 0.0], [0.25, 0.15], [0.27, 0.42], [0.25, 0.7], [0.22, 0.82], [0.2, 0.82], [0.18, 0.7]]
	DD._lathe(_st(k, "wood"), prof, at, 16, wood)
	DD._lathe(_st(k, "soot"), [[0.18, 0.7], [0.0, 0.68]], at, 12, IRON)
	for y: float in [0.1, 0.25, 0.6, 0.75]:
		var r := lerpf(0.235, 0.27, sin(clampf(y / 0.82, 0.0, 1.0) * PI))
		DD._lathe(_st(k, "iron"), [[r + 0.006, y - 0.025], [r + 0.008, y], [r + 0.006, y + 0.025]], at, 16, IRON)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var foot := at + Vector3(cos(a) * 0.09, 0.69, sin(a) * 0.09)
		var lean := Basis(Vector3(sin(a), 0, -cos(a)), 0.12 + 0.04 * i)
		_pitchfork(k, foot, lean, 1.3 + 0.1 * (i % 3), i + 1)


# The cauldron: on three clawed legs over a bed of coals, a rolled lip, a green brew bubbling, a bone paddle.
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
	# the pot: outside up from the base, over the lip, down inside to the brew
	DD._lathe(iron, [[0.0, 0.3], [0.2, 0.3], [0.38, 0.4], [0.47, 0.6], [0.47, 0.8], [0.42, 0.98], [0.42, 1.0, true], [0.47, 1.02], [0.47, 1.05], [0.44, 1.06], [0.4, 1.02], [0.41, 0.95]], at, 16, IRON)
	var brew := Color(0.3, 0.95, 0.2, 1.0)
	var pot := _st(k, "ds_potion")
	_lathe_c(pot, [[0.42, 0.93, brew], [0.2, 0.94, brew], [0.0, 0.945, brew]], at, 20)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in 9:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * 0.33
		var r := rng.randf_range(0.015, 0.05)
		DD._blob(pot, at + Vector3(cos(a) * d, 0.94 + r * 0.2, sin(a) * d), Vector3(r, r * 0.6, r), brew.lightened(0.2), {"lat": 3, "lon": 6})
	# ears and a bail handle
	for s: float in [-1.0, 1.0]:
		DD._ring(iron, at + Vector3(s * 0.5, 0.92, 0), Vector3(0, 1, 0), Vector3(0, 0, 1), 0.05, 0.012, IRON, 8, 4)
	# coals under it on a stone hearth
	DD._lathe(_st(k, "stone"), [[0.52, 0.0], [0.55, 0.02], [0.52, 0.07], [0.0, 0.075]], at, 14, DD.BASALT)
	DD._coals(k, at + Vector3(0, 0.08, 0), 0.32, 12, 2.0)
	# a paddle of bone in the brew
	DD._sweep(_st(k, "bone"), [at + Vector3(0.05, 0.85, 0.1), at + Vector3(0.28, 1.55, 0.3)], [0.022, 0.018], 6, BONE)
	DD._blob(_st(k, "bone"), at + Vector3(0.29, 1.57, 0.31), Vector3.ONE * 0.032, BONE, {"lat": 4, "lon": 6})


# What stands in the display windows (kept to the sides of the broken light, so the way in stays clear): a
# stack of skulls and two crossed pitchforks on the left, potions on the tiered stand on the right; candles.
static func _window_goods(k: Dictionary, look: int) -> void:
	var pot := _st(k, "ds_potion")
	var rng := RandomNumberGenerator.new()
	rng.seed = 990 + look
	# left: a pyramid of skulls in the left-hand light's corner, forks crossed at the right-hand one
	var base := Vector3(-4.55, SHOW, 3.75)
	var sy := -DenSkull.on_surface(Vector3.DOWN, 2).y * 0.85
	for e: Array in [[Vector3(-0.1, 0, 0), 2], [Vector3(0.12, 0, -0.06), 3]]:
		var p: Vector3 = base + e[0] + Vector3(0, sy, 0)
		DenSkull.skull(k, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * 0.85), p), 1.0, e[1])
	_candle(k, base + Vector3(0.38, 0, 0.1), 0.22, 0.03)
	_candle(k, base + Vector3(-0.32, 0, 0.12), 0.14, 0.03)
	for s: float in [-1.0, 1.0]:
		_pitchfork(k, Vector3(-1.9 + s * 0.2, SHOW, 3.85), Basis(Vector3.BACK, -s * 0.25), 1.6, 2 + int(s > 0.0))
	# right: potions on the steps, a big flask on top, candles
	for i in 5:
		_bottle(k, pot, Vector3(2.68 + i * 0.24, SHOW + 0.32, 3.68), i % 5, 1.1, [Color(0.85, 0.08, 0.05), Color(0.3, 0.95, 0.15), Color(0.6, 0.15, 0.95)][i % 3], rng)
	_bottle(k, pot, Vector3(3.15, SHOW + 0.62, 3.95), 0, 2.2, Color(0.9, 0.1, 0.05), rng)
	for i in 4:
		_bottle(k, pot, Vector3(1.55 + i * 0.22, SHOW, 3.6 + 0.12 * (i % 2)), (i + 2) % 5, 1.0, [Color(1.0, 0.5, 0.06), Color(0.1, 0.6, 0.85)][i % 2], rng)
	_candle(k, Vector3(4.35, SHOW, 3.8), 0.26, 0.032)
	_candle(k, Vector3(4.55, SHOW, 3.65), 0.16, 0.03)
	_candle(k, Vector3(2.4, SHOW, 3.85), 0.2, 0.03)
