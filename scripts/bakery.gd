# The bakery (Ted, Dec 3: "an enterable, largish bakery/pastry shop... the shop out front and the bakery in the
# back... display cases with goodies built into the structure... spacious, with cover obstacles... dessert pictures
# on the walls"). Dec 6, his note 41: "Quirky's Confections", fancy and spiffy top to bottom.
#
# A pastel-painted brick shop with a striped canvas awning over its doorstep, a granite footing, a cartouche
# sign with cupcakes on the parapet. Out front: a marble floor; a long glass case of little cakes in groups, each
# with its price card; a till with a cash register made like a layer cake; the back counter under a chalk menu;
# two shop-window displays sealed behind glass (a tower of cupcakes, a macaron tower and a donut stand); a cake
# under a dome on a plinth; a pillar; a window seat. Through a carved stone arch (and a glazed window beside it):
# the bakery, on quarry tiles, with a brick deck oven whose glass doors show bread baking, its peels on their
# rack, a speed rack of sheet pans, a proofing cabinet, a steel bench, a spiral mixer, wire shelving, flour bins.
# No loose food anywhere a player can reach: everything edible is behind glass (props are the map's to place).
# Cakie hides under this floor (cakie_spot(): main.gd puts a real one there, like a palm's coconuts).
# build() is what you bump into (HollowBuildings' Bld, the music store's materials); dress() is the fine work.
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const MS = preload("res://scripts/music_store.gd")
const BP = preload("res://scripts/bakery_props.gd")
const BG = preload("res://scripts/bakery_goods.gd")
const Graphics = preload("res://scripts/graphics.gd")
const K = preload("res://scripts/bakery_kitchen.gd")
const DK = preload("res://scripts/door_kit.gd")
const HK = preload("res://scripts/house_kit.gd")

const W := 13.0
const D := 12.0
const H := 4.2
const T := 0.25
const FLOOR := 0.15
const DOOR_X := 0.3
const WALL := ["#d79aa6", "#93c4b0", "#e3c98f", "#9fb6d8"]      # rose, mint, butter, powder blue (by look)
const STRIPE := ["#e37c95", "#4fa88d", "#e0a232", "#5a84c6"]
const CREAM := Color(0.96, 0.94, 0.89)
const CHOC := Color(0.3, 0.17, 0.1)
const SS_C := Color(0.8, 0.81, 0.83)       # brushed stainless (the kitchen's small steel)
const CHROME_C := Color(0.86, 0.87, 0.89)

# Where things stand (holder space: +z the street).
const CASE := [-6.2, -2.9, 1.6, 2.5]     # x0, x1, z0, z1 of the glass case
const CASE_LO := 0.72                    # the case's glass starts here...
const CASE_HI := 1.42                    # ...and its top is here
const CASE_SHELF := 1.08                 # its glass shelf
const ISLAND := Vector3(1.9, FLOOR, 3.0)  # the cake plinth in the shop (its middle, on the floor)
const ARCH := [0.5, 2.0, 2.95]           # the arch through to the bakery: middle x, width, top
const VIEW := [4.4, 2.0, 1.0, 2.3]       # the glazed window beside it: middle x, width, sill, head
const OVEN := [0.4, 4.6, -4.3, 2.3]      # x0, x1, front z, top
const MOUTHS := [1.5, 3.5]               # the oven's two mouths (middle x)
const MOUTH := [1.12, 0.74, 1.34]        # their width, bottom and top
const DISPLAYS := [[-6.0, -1.75], [2.35, 5.65]]   # the window displays (x), from the glass to the front wall
const SHOW_Y := 0.62                     # their boards' top
const SHOW_TOP := 2.5                    # and their ceiling (in line with the windows' transom bar)
const TRANSOM := 0.5                     # how far down from the front windows' heads their transom bar is
# Café tables in the shop (Quirky, Dec 7: the seating back): [the table's foot, [[a chair's foot, which way it faces]]]
const CAFE := [
	[Vector3(5.1, FLOOR, 1.75), [[Vector3(4.45, FLOOR, 1.75), Vector3.RIGHT]]],
	[Vector3(5.1, FLOOR, 4.05), [[Vector3(4.45, FLOOR, 4.05), Vector3.RIGHT]]],
	[Vector3(2.95, FLOOR, 1.0), [[Vector3(2.3, FLOOR, 1.0), Vector3.RIGHT], [Vector3(3.6, FLOOR, 1.0), Vector3.LEFT]]],
	# (where the shop's lone pillar stood: Ted, Dec 7, "get rid of the one that's there... room for one more table")
	[Vector3(3.6, FLOOR, 3.0), [[Vector3(3.6, FLOOR, 2.35), Vector3.BACK], [Vector3(3.6, FLOOR, 3.65), Vector3.FORWARD]]],
]
# The side windows' sashes (Quirky: "window panes, leaving some of these windows in the open position"): [wall (+1
# right, -1 left), middle along it (z), how far the lower sash is raised]. They fill the frames' clear opening.
# The kitchen's, over the sink, is pushed right up (Ted, Dec 7: a demon, crouched if need be, must fit out of it:
# test_props tries one).
const SASHES := [[1.0, 3.2, 0.0], [1.0, -3.2, 0.74], [-1.0, 4.0, 0.74]]   # (Ted, Dec 7: any window left open lets a demon out)
const SASH_FOOT := 1.034
const SASH_SIZE := 1.532
# The two doors (Ted, Dec 7, note 2: carpenter-correct, by DoorKit): the shop's glazed pair, opening in and propped
# back against the shop's walls, in the awning's colour; the back door a panelled one, opening out against the
# outside wall. Casings as wide as the windows' (0.15), the inside ones thicker (the wainscot ends in them).
static func doors(look: int) -> Array:
	look = clampi(look, 0, 3)
	var res := []
	for e: Array in [["front", DOOR_X, 1.9, 2.7], ["back", -4.0, 1.4, 2.35]]:
		var front: bool = e[0] == "front"
		var spec := DK.on_wall(e[0], W, D, e[1], FLOOR, T)
		spec.merge({"w": e[2], "h": e[3], "z_in": -T * 0.5 - 0.026, "z_out": T * 0.5, "exterior": true, "open": -1,
				"style": "glazed" if front else "panel", "leaves": 2 if front else 1, "swing": -1.0 if front else 1.0,
				"hinge": -1.0, "thick": 0.06 if front else 0.07, "panels": 4, "bars": Vector2i(1, 1),
				"casing_in": [0.15, 0.055], "casing_out": [0.15, 0.045], "frame_col": CREAM,
				"col": Color(STRIPE[look]).lightened(0.1) if front else Color(WALL[look]).darkened(0.35),
				"hardware": "lever" if front else "knob", "metal": DK.BRASS})
		var d := DK.make(spec)
		d["side"] = e[0]
		d["u"] = e[1]
		res.append(d)
	return res

const DRAINS := [Vector3(5.25, FLOOR, -3.15), Vector3(-1.95, FLOOR, -0.75), Vector3(2.55, FLOOR, -3.45)]
# how far the floor falls toward each drain reaches out from it: -x, +x, -z, +z (short of the sink's legs, the
# partition's cove and the oven's slab), and how far down its grate sits
const FALLS := [[0.75, 0.33, 0.75, 0.75], [0.75, 0.75, 0.75, 0.55], [0.75, 0.75, 0.6, 0.75]]
const DIP := 0.025
# the ingredient bins: [name, z, the label's type size], and the small tub on each one's back lid [name, its lid]
const BINS := [["FLOUR", -3.4, 64], ["SUGAR", -2.86, 64], ["CONFECTIONER'S
SUGAR", -2.32, 34]]
const TUBS := [["BAKING
POWDER", Color(0.95, 0.55, 0.2)], ["BAKING
SODA", Color(0.3, 0.55, 0.85)], ["YEAST", Color(0.95, 0.8, 0.25)]]


static func _ops(HB) -> Dictionary:
	return {
		"front": [HB._op(-3.7, 3.6, 0.75, 3.0, "win"), HB._op(DOOR_X, 1.9, FLOOR, 2.85, "door"), HB._op(4.0, 3.0, 0.75, 3.0, "win")],
		"right": [HB._op(3.2, 1.6, 1.0, 2.6, "win"), HB._op(-3.2, 1.6, 1.0, 2.6, "win")],
		"left": [HB._op(4.0, 1.6, 1.0, 2.6, "win")],
		"back": [HB._op(-4.0, 1.4, FLOOR, 2.5, "door")],
	}


static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var wall := Color(WALL[look])
	var trim := CREAM
	var hw := W * 0.5
	var hd := D * 0.5
	var ops := _ops(HB)
	var holes := {}
	for side: String in ops:
		holes[side] = (ops[side] as Array).map(func(o: Dictionary) -> Dictionary:
			var o2 := o.duplicate()
			o2["k"] = "hole"
			return o2)
	b.shell(MS.BRICK_CLEAN, W, D, 0.0, H, holes, wall, trim, null, true, T, true, HB.TRIM)
	# (Ted, Dec 6: the window and outer door frames "need texture like the other white structural pieces... and
	# better-pieced framing": a carpenter's frame in the painted woodwork, both faces)
	for side: String in ops:
		var axis := 0 if side in ["front", "back"] else 1
		var sg := 1.0 if side in ["front", "right"] else -1.0
		var c := sg * ((D if axis == 0 else W) * 0.5 - T * 0.5)
		for o: Dictionary in ops[side]:
			if o["k"] != "door":   # (the doors' frames are DoorKit's)
				_frame(b, axis, c, sg, T, o, trim)
	var dks := doors(look)
	for d: Dictionary in dks:
		DK.collide(b, d)
	# the two front windows are the shop windows: glazed (dress() draws the glass), a transom bar across each
	for o: Dictionary in ops["front"]:
		if o["k"] != "win":
			continue
		var u0: float = float(o["u"]) - float(o["w"]) * 0.5
		var u1: float = float(o["u"]) + float(o["w"]) * 0.5
		var zc := hd - T * 0.5
		var ty: float = float(o["t"]) - TRANSOM
		b.ab(MS.PAINT_CLEAN, Vector3(u0 + 0.02, ty - 0.03, zc - 0.035), Vector3(u1 - 0.02, ty + 0.03, zc + 0.035), trim, false, Vector3.ZERO)
		var n := 4
		for i in range(1, n):
			var x := lerpf(u0, u1, float(i) / n)
			b.ab(MS.PAINT_CLEAN, Vector3(x - 0.022, ty + 0.03, zc - 0.028), Vector3(x + 0.022, float(o["t"]) - 0.02, zc + 0.028), trim, false, Vector3.ZERO)
		b.cbox(Vector3(o["u"], (float(o["b"]) + float(o["t"])) * 0.5, zc), Vector3(o["w"], float(o["t"]) - float(o["b"]), 0.03))
	# the ceiling's slab, a cornice, and over it a mansard roof (dress() draws its slates, dormers, cupola: build()
	# has the moulded curb at the break, the chimney stack and what you stand on), a raised panel over the door to
	# carry the sign
	b.ab(MS.SCREED, Vector3(-hw + T, H - 0.25, -hd + T), Vector3(hw - T, H - 0.05, hd - T), Color("#a29f98"))
	b.shell(MS.PAINT_CLEAN, W + 0.3, D + 0.3, H - 0.3, H + 0.05, {}, trim, trim, null, false, T + 0.15, false)
	var tx := hw - ROOF_IN
	var tz := hd - ROOF_IN
	# (Dec 10, Ted: "the bakery and music store roofs are both the same": from above, both were one big flat deck of the
	# same cracked concrete, the mansard only a rim round it.) The whole roof is one solid now: the steep slates from
	# the eaves to the curb, the low hipped top from the curb to the ridge (convex all over, so one hull is exact).
	var hull := PackedVector3Array()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			hull.append(Vector3(sx * (hw + 0.02), ROOF_EAVE, sz * (hd + 0.02)))
			hull.append(Vector3(sx * tx, UP_FOOT, sz * tz))
		hull.append(Vector3(sx * RIDGE_HALF, RIDGE_Y, 0.0))
	var rsh := ConvexPolygonShape3D.new()
	rsh.points = hull
	b.shapes.append([rsh, Transform3D()])
	# the cupola on the ridge (its square base, the lantern and dome over it) and the oven's chimney stack, out of
	# the back slopes over the oven (pastel brick like the walls, a stone cap; dress() puts the pots on)
	b.cbox(Vector3(0, RIDGE_Y + (CUPOLA_CAP - 0.35) * 0.5, 0), Vector3(CUPOLA_BASE, CUPOLA_CAP + 0.35, CUPOLA_BASE))
	b.cbox(Vector3(0, RIDGE_Y + CUPOLA_CAP + 0.6, 0), Vector3(1.1, 1.2, 1.1))
	var ch: Array = CHIMNEY
	b.ab(MS.BRICK_CLEAN, Vector3(ch[0], H - 0.04, ch[2]), Vector3(ch[1], ch[4], ch[3]), wall)
	b.ab(MS.PAINT_CLEAN, Vector3(float(ch[0]) - 0.06, float(ch[4]) - 0.03, float(ch[2]) - 0.06), Vector3(float(ch[1]) + 0.06, float(ch[4]) + 0.09, float(ch[3]) + 0.06), trim)
	b.ab(MS.PAINT_CLEAN, Vector3(float(ch[0]) - 0.035, float(ch[4]) - 0.2, float(ch[2]) - 0.035), Vector3(float(ch[1]) + 0.035, float(ch[4]) - 0.13, float(ch[3]) + 0.035), trim, false)
	for e: Array in [[Vector3(-tx - 0.06, ROOF_CURB - 0.04, tz - 0.06), Vector3(tx + 0.06, ROOF_CURB + 0.08, tz + 0.06)],
			[Vector3(-tx - 0.06, ROOF_CURB - 0.04, -tz - 0.06), Vector3(tx + 0.06, ROOF_CURB + 0.08, -tz + 0.06)],
			[Vector3(-tx - 0.054, ROOF_CURB - 0.035, -tz + 0.05), Vector3(-tx + 0.054, ROOF_CURB + 0.075, tz - 0.05)],
			[Vector3(tx - 0.054, ROOF_CURB - 0.035, -tz + 0.05), Vector3(tx + 0.054, ROOF_CURB + 0.075, tz - 0.05)]]:   # (the sides' a hair inside the front's and back's, every face clear of theirs)
		b.ab(MS.PAINT_CLEAN, e[0], e[1], trim, false)
	for cx: float in DORMERS:
		b.cbox(Vector3(cx, ROOF_EAVE + 0.12 + 0.55, hd - 0.15), Vector3(DORMER_W + 0.1, 1.1, 0.45))
	b.ab(MS.BRICK_CLEAN, Vector3(DOOR_X - 2.3, H + 0.05, hd - T - 0.02), Vector3(DOOR_X + 2.3, H + 1.95, hd + 0.02), wall)
	b.ab(MS.PAINT_CLEAN, Vector3(DOOR_X - 2.39, H + 1.95, hd - T - 0.1), Vector3(DOOR_X + 2.39, H + 2.07, hd + 0.1), trim, false)
	for sx: float in [-1.0, 1.0]:
		b.ab(MS.PAINT_CLEAN, Vector3(DOOR_X + sx * 2.39, H + 0.06, hd - T - 0.06), Vector3(DOOR_X + sx * 2.22, H + 1.93, hd + 0.07), trim, false)
	# pilasters between the openings, capped
	for px: float in [-hw + 0.22, -1.6, 2.2, hw - 0.22]:
		b.ab(MS.PAINT_CLEAN, Vector3(px - 0.18, 0.62, hd + 0.005), Vector3(px + 0.18, H - 0.42, hd + 0.1), trim, false)
		b.ab(MS.PAINT_CLEAN, Vector3(px - 0.23, H - 0.42, hd), Vector3(px + 0.23, H - 0.32, hd + 0.16), trim.darkened(0.06), false)
	# floors: marble out front; quarry tiles in the bakery (dress() draws them: this is the floor to stand on)
	b.ab(HB.CHECKER, Vector3(-hw + T, 0.0, 0.0), Vector3(hw - T, FLOOR, hd - T), Color("#ece6da"))
	b.solid(Vector3(-hw + T, 0.0, -hd + T), Vector3(hw - T, FLOOR, 0.0))
	# outside: the doorstep (the granite footing round the walls is dress()'s). (Its owner, Dec 13: "remove the strip
	# of stone tiles that is right in front of Quirky's Confections. Leave the foundation and building unchanged": the
	# paved forecourt is gone, the map's own ground shows there.)
	HB._step(b, DOOR_X, hd, 2.4, Color("#cfc8bc"))
	# the awning: dress() draws the striped cloth; this is the slope you land on
	var out := 1.3
	var hi := 3.55
	var lo := 3.15
	var slope := Vector3(0, lo - hi, out)
	var nrm := Vector3.RIGHT.cross(slope.normalized())
	if nrm.y < 0.0:
		nrm = -nrm
	b.cbox(Vector3(0, (hi + lo) * 0.5 - 0.03, hd + out * 0.5), Vector3(W - 0.3, 0.05, slope.length()), Basis(Vector3.RIGHT, nrm, Vector3.RIGHT.cross(nrm)))
	# the partition between shop and bakery: a carved arch (cut in fine steps that never come inside the curve:
	# the stone lining covers them), and a glazed window where the plain doorway was (Ted, Dec 6)
	b.true_arch = true
	b.wall(HB.PLASTER, 0, 0.0, -hw + T, hw - T, FLOOR, H - 0.29, 0.2,
			[HB._op(ARCH[0], ARCH[1], FLOOR, ARCH[2], "arch"), HB._op(VIEW[0], VIEW[1], VIEW[2], VIEW[3], "hole")], Color("#f6efe6"), true)
	b.true_arch = false
	_arch(b, HB)
	_frame(b, 0, 0.0, 1.0, 0.2, HB._op(VIEW[0], VIEW[1], VIEW[2], VIEW[3], "win"), trim)
	b.ab(MS.PAINT_CLEAN, Vector3(VIEW[0] - 0.022, VIEW[2] + 0.03, -0.026), Vector3(VIEW[0] + 0.022, VIEW[3] - 0.03, 0.026), trim, false, Vector3.ZERO)
	b.cbox(Vector3(VIEW[0], (VIEW[2] + VIEW[3]) * 0.5, 0.0), Vector3(VIEW[1], VIEW[3] - VIEW[2], 0.03))
	_shop(b, HB, look)
	_back(b, HB)
	# the doors' leaves, propped open, and the windows' sashes (where they are, glass to bump into); the café tables
	for sa: Array in SASHES:
		var y0: float = SASH_FOOT + float(sa[2])
		var y1 := SASH_FOOT + SASH_SIZE
		b.cbox(Vector3(float(sa[0]) * (W * 0.5 - T * 0.5), (y0 + y1) * 0.5, float(sa[1])), Vector3(0.12, y1 - y0, SASH_SIZE))
	for t: Array in CAFE:
		b.cbox((t[0] as Vector3) + Vector3(0, 0.37, 0), Vector3(0.64, 0.74, 0.64))
		for c: Array in t[1]:
			var at: Vector3 = c[0]
			var f: Vector3 = c[1]
			b.cbox(at + Vector3(0, 0.24, 0), Vector3(0.46, 0.48, 0.46))
			b.cbox(at - f * 0.2 + Vector3(0, 0.7, 0), Vector3(0.06, 0.44, 0.4) if absf(f.x) > 0.5 else Vector3(0.4, 0.44, 0.06))
	# inside: kept plaster over a painted wainscot with a chair rail, a boarded ceiling, a beam across each room
	b.shell(HB.PLASTER, W - T * 2.0 + 0.012, D - T * 2.0 + 0.012, FLOOR + 0.01, H - 0.27, HK.bands(ops, 0.06, dks, -1, DK, 0), Color("#f8f0e8"), trim, null, false, 0.012, false)
	b.shell(HB.TIMBER, W - T * 2.0 + 0.03, D - T * 2.0 + 0.03, FLOOR - 0.02, 0.98, HK.bands(ops, 0.1, dks, -1, DK, 1), wall.lightened(0.42), trim, null, false, 0.036, false)
	b.shell(HB.TIMBER, W - T * 2.0 + 0.05, D - T * 2.0 + 0.05, 0.95, 1.006, HK.bands(ops, 0.36, dks, -1, DK, 2, 0.112), trim, trim, null, false, 0.06, false)   # (its top clear of the window stools', 1.016)
	b.ab(HB.PLANKS, Vector3(-hw + T + 0.05, H - 0.29, -hd + T + 0.05), Vector3(hw - T - 0.05, H - 0.255, hd - T - 0.05), Color("#e2cfae"), false)
	for z: float in [-3.0, 3.0]:
		b.ab(HB.TIMBER, Vector3(-hw + T, H - 0.47, z - 0.1), Vector3(hw - T, H - 0.3, z + 0.1), Color("#8a6444"), false)
		b.solid(Vector3(-hw + T, H - 0.47, z - 0.1), Vector3(hw - T, H - 0.3, z + 0.1))
		for sx: float in [-1.0, 1.0]:
			HB._knee(b, Vector3(sx * (hw - T), H - 0.474, z), Vector3(-sx, 0, 0), Color("#8f6a48"), Color("#d8d0c2"), 0.45, 0, HB.CARVED)


# A window's or door's woodwork, joined as a carpenter would (the music store's frames, for any wall): a lining
# through the wall, on each face two uprights, a head lying across both and a cap on it, a stool and an apron
# under a window. axis 0: the wall runs along x at z = c; sg: which way is "out" (+1: the face at c + th/2).
static func _frame(b, axis: int, c: float, sg: float, th: float, o: Dictionary, col: Color) -> void:
	var put := func(off0: float, off1: float, u0: float, u1: float, y0: float, y1: float, tone: Color) -> void:
		var p0 := c + sg * off0
		var p1 := c + sg * off1
		if axis == 0:
			b.ab(MS.PAINT_CLEAN, Vector3(u0, y0, p0), Vector3(u1, y1, p1), tone, false, Vector3.ZERO)
		else:
			b.ab(MS.PAINT_CLEAN, Vector3(p0, y0, u0), Vector3(p1, y1, u1), tone, false, Vector3.ZERO)
	var u0: float = float(o["u"]) - float(o["w"]) * 0.5
	var u1: float = float(o["u"]) + float(o["w"]) * 0.5
	var y0: float = o["b"]
	var y1: float = o["t"]
	var win: bool = o["k"] == "win"
	var lt := th * 0.5 + 0.012
	put.call(-lt, lt, u0 - 0.01, u1 + 0.01, y1 - 0.034, y1 + 0.01, col.darkened(0.06))
	var foot := y0 + (0.034 if win else -0.007)
	if not win:   # a worn stone threshold
		var d0 := c - sg * (th * 0.5 + 0.02)
		var d1 := c + sg * (th * 0.5 + 0.02)
		b.ab(MS.SCREED, Vector3(u0 + 0.006, y0 - 0.06, minf(d0, d1)) if axis == 0 else Vector3(minf(d0, d1), y0 - 0.06, u0 + 0.006),
				Vector3(u1 - 0.006, y0 + 0.011, maxf(d0, d1)) if axis == 0 else Vector3(maxf(d0, d1), y0 + 0.011, u1 - 0.006), Color("#a9a49b"), false, Vector3.ZERO)
	put.call(-lt, lt, u0 - 0.01, u0 + 0.034, foot, y1 - 0.034, col.darkened(0.06))
	put.call(-lt, lt, u1 - 0.034, u1 + 0.01, foot, y1 - 0.034, col.darkened(0.06))
	if win:
		put.call(-lt, lt, u0 - 0.01, u1 + 0.01, y0 - 0.01, foot, col.darkened(0.1))
	for f: float in [1.0, -1.0]:
		var a0 := f * th * 0.5 - f * 0.034
		var wide := 0.13
		var cf := u0 + 0.018
		var cg := u1 - 0.018
		var thick := 0.045 if f > 0.0 else 0.055
		put.call(a0, f * (th * 0.5 + thick), cf - wide, cf, y0 + 0.016 if win else y0, y1 - 0.018, col)
		put.call(a0, f * (th * 0.5 + thick), cg, cg + wide, y0 + 0.016 if win else y0, y1 - 0.018, col)
		put.call(a0, f * (th * 0.5 + thick + 0.014), cf - wide - 0.03, cg + wide + 0.03, y1 - 0.018, y1 + 0.13, col)
		put.call(a0, f * (th * 0.5 + thick + 0.034), cf - wide - 0.05, cg + wide + 0.05, y1 + 0.13, y1 + 0.165, col.lightened(0.06))   # its cap
		if win:
			put.call(a0, f * (th * 0.5 + thick + 0.08), cf - wide - 0.05, cg + wide + 0.05, y0 - 0.04, y0 + 0.016, col.lightened(0.06))
			put.call(a0, f * (th * 0.5 + thick + 0.0155), cf - wide, cg + wide, y0 - 0.15, y0 - 0.04, col.darkened(0.04))


# The arch through to the bakery (Ted, Dec 6: "jagged/boring: smooth + spruce up"): a smooth stone lining round
# the opening, and on each face a moulded architrave on plinth blocks, imposts at the springing, a keystone.
static func _arch(b, HB) -> void:
	var cx: float = ARCH[0]
	var r: float = float(ARCH[1]) * 0.5
	var spring: float = float(ARCH[2]) - r
	var stone := Color("#f6efe6")
	var segs := 28
	# the lining: a smooth soffit and the two jambs (faces only: their backs are in the wall)
	var rl := r - 0.02
	for i in segs:
		var a0 := PI * i / segs
		var a1 := PI * (i + 1) / segs
		var p0 := Vector3(cx + cos(a0) * rl, spring + sin(a0) * rl, 0.0)
		var p1 := Vector3(cx + cos(a1) * rl, spring + sin(a1) * rl, 0.0)
		var inn := -Vector3(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5), 0.0)
		b.quad(HB.TRIM, p0 + Vector3(0, 0, -0.12), p1 + Vector3(0, 0, -0.12), p1 + Vector3(0, 0, 0.12), p0 + Vector3(0, 0, 0.12), inn, stone)
	for sx: float in [-1.0, 1.0]:
		var x := cx + sx * rl
		b.quad(HB.TRIM, Vector3(x, FLOOR, -0.12), Vector3(x, spring, -0.12), Vector3(x, spring, 0.12), Vector3(x, FLOOR, 0.12), Vector3(-sx, 0, 0), stone)
	for f: float in [1.0, -1.0]:
		# the architrave: a broad band and a bead round its outer edge
		_band(b, HB.TRIM, cx, spring, r - 0.035, r + 0.13, f * 0.098, f * 0.145, 0.0, PI, segs, stone)
		_band(b, HB.TRIM, cx, spring, r + 0.1, r + 0.165, f * 0.12, f * 0.168, 0.012, PI - 0.012, segs, stone.darkened(0.04))
		for sx: float in [-1.0, 1.0]:
			var e0 := cx + sx * (r - 0.035)
			var e1 := cx + sx * (r + 0.13)
			b.ab(HB.TRIM, Vector3(minf(e0, e1), FLOOR + 0.24, f * 0.098), Vector3(maxf(e0, e1), spring - 0.02, f * 0.145), stone, false, Vector3.ZERO)
			var g0 := cx + sx * (r + 0.1)
			var g1 := cx + sx * (r + 0.165)
			b.ab(HB.TRIM, Vector3(minf(g0, g1), FLOOR + 0.25, f * 0.12), Vector3(maxf(g0, g1), spring - 0.03, f * 0.168), stone.darkened(0.04), false, Vector3.ZERO)
			# a plinth block at the foot, an impost at the springing
			var h0 := cx + sx * (r - 0.05)
			var h1 := cx + sx * (r + 0.19)
			b.ab(HB.TRIM, Vector3(minf(h0, h1), FLOOR + 0.005, f * 0.085), Vector3(maxf(h0, h1), FLOOR + 0.26, f * 0.185), stone.darkened(0.06), false, Vector3.ZERO)
			b.ab(HB.TRIM, Vector3(minf(h0, h1) - 0.01, spring - 0.05, f * 0.08), Vector3(maxf(h0, h1) + 0.01, spring + 0.045, f * 0.19), stone.darkened(0.03), false, Vector3.ZERO)
		# the keystone, standing proud
		_band(b, HB.TRIM, cx, spring, r - 0.05, r + 0.26, f * 0.09, f * 0.2, PI * 0.5 - 0.1, PI * 0.5 + 0.1, 2, stone.lightened(0.03))


# A curved band (part of a ring) standing in a wall along x: radii r0..r1 round (cx, spring), from z0 to z1, angles
# a0..a1 (0 = +x). Every face: front, back, inside, outside and its two ends.
static func _band(b, m: int, cx: float, spring: float, r0: float, r1: float, z0: float, z1: float, a0: float, a1: float, segs: int, col: Color) -> void:
	var za := minf(z0, z1)
	var zb := maxf(z0, z1)
	var pt := func(r: float, a: float, z: float) -> Vector3:
		return Vector3(cx + cos(a) * r, spring + sin(a) * r, z)
	for i in segs:
		var aa := lerpf(a0, a1, float(i) / segs)
		var ab := lerpf(a0, a1, float(i + 1) / segs)
		var am := (aa + ab) * 0.5
		var rad := Vector3(cos(am), sin(am), 0.0)
		b.quad(m, pt.call(r0, aa, zb), pt.call(r1, aa, zb), pt.call(r1, ab, zb), pt.call(r0, ab, zb), Vector3.BACK, col)
		b.quad(m, pt.call(r0, aa, za), pt.call(r1, aa, za), pt.call(r1, ab, za), pt.call(r0, ab, za), Vector3.FORWARD, col)
		b.quad(m, pt.call(r0, aa, za), pt.call(r0, ab, za), pt.call(r0, ab, zb), pt.call(r0, aa, zb), -rad, col)
		b.quad(m, pt.call(r1, aa, za), pt.call(r1, ab, za), pt.call(r1, ab, zb), pt.call(r1, aa, zb), rad, col)
	for e: Array in [[a0, -1.0], [a1, 1.0]]:
		var a: float = e[0]
		var tan := Vector3(-sin(a), cos(a), 0.0) * float(e[1])
		b.quad(m, pt.call(r0, a, za), pt.call(r1, a, za), pt.call(r1, a, zb), pt.call(r0, a, zb), tan, col)


# The shop: the glass case and the till beside it, the back counter, the window displays, the plinth, the pillar,
# the window seat. Counters are panelled painted joinery (TIMBER: painted, smooth, the grain faint).
static func _shop(b, HB, look: int) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var base := Color(WALL[look]).lightened(0.25)
	var panel := Color(WALL[look]).lightened(0.4)
	var marble := Color("#efebe5")
	var gold := Color("#c9a25a")
	# the glass case: a panelled base, a marble ledge, the glass (dress()), a brass-edged frame round the top
	b.ab(HB.TIMBER, Vector3(CASE[0], FLOOR, CASE[2]), Vector3(CASE[1], CASE_LO, CASE[3]), base)
	_panels(b, HB, 0, CASE[3], 1.0, CASE[0] + 0.12, CASE[1] - 0.06, FLOOR + 0.14, CASE_LO - 0.1, 4, panel)
	b.ab(HB.MARBLE, Vector3(CASE[0] + 0.01, CASE_LO, CASE[2] - 0.02), Vector3(CASE[1] + 0.02, CASE_LO + 0.04, CASE[3] + 0.03), marble, false)
	b.cbox(Vector3((CASE[0] + CASE[1]) * 0.5, (CASE_LO + CASE_HI) * 0.5 + 0.02, (CASE[2] + CASE[3]) * 0.5), Vector3(CASE[1] - CASE[0], CASE_HI - CASE_LO, CASE[3] - CASE[2]))
	# (the two long rails end inside the end cap, so no two faces share a plane)
	b.ab(HB.GOLD, Vector3(CASE[0] + 0.012, CASE_HI, CASE[3] - 0.03), Vector3(CASE[1] - 0.015, CASE_HI + 0.03, CASE[3]), gold, false)
	b.ab(HB.GOLD, Vector3(CASE[0] + 0.012, CASE_HI + 0.002, CASE[2]), Vector3(CASE[1] - 0.015, CASE_HI + 0.028, CASE[2] + 0.03), gold, false)
	b.ab(HB.GOLD, Vector3(CASE[1] - 0.03, CASE_LO + 0.04, CASE[2] + 0.034), Vector3(CASE[1], CASE_HI, CASE[3] - 0.034), gold, false)
	b.ab(HB.GOLD, Vector3(CASE[1] - 0.034, CASE_HI - 0.012, CASE[2] - 0.004), Vector3(CASE[1] + 0.004, CASE_HI + 0.034, CASE[3] + 0.004), gold.darkened(0.05), false)
	# the till counter beside it
	b.ab(HB.TIMBER, Vector3(CASE[1], FLOOR, CASE[2]), Vector3(-1.9, 0.98, CASE[3] - 0.05), base.darkened(0.06))
	_panels(b, HB, 0, CASE[3] - 0.05, 1.0, CASE[1] + 0.1, -2.0, FLOOR + 0.14, 0.86, 1, panel.darkened(0.04))
	b.ab(HB.MARBLE, Vector3(CASE[1] + 0.06, 0.98, CASE[2] - 0.03), Vector3(-1.87, 1.03, CASE[3] - 0.02), marble, false)
	# the back counter along the partition (a chalk menu over it, and one shelf of cake boxes: dress())
	b.ab(HB.TIMBER, Vector3(-hw + T, FLOOR, 0.1), Vector3(-0.95, 0.94, 0.72), base.darkened(0.03))
	_panels(b, HB, 0, 0.72, 1.0, -hw + T + 0.14, -1.06, FLOOR + 0.14, 0.82, 4, panel)
	b.ab(HB.MARBLE, Vector3(-hw + T + 0.02, 0.94, 0.11), Vector3(-0.92, 0.99, 0.76), marble, false)
	b.ab(HB.TIMBER, Vector3(-3.35, 1.72, 0.1), Vector3(-1.15, 1.76, 0.42), Color("#d9c2a2"), false)
	b.cbox(Vector3(-2.25, 1.74, 0.26), Vector3(2.2, 0.04, 0.32))
	# the window displays: raised boards behind the shop windows, sealed by a glazed screen on the shop side
	# (Ted, Dec 6: nothing edible a player can reach). The glass is dress()'s; these are its frame and boxes.
	for sh: Array in DISPLAYS:
		var x0: float = sh[0]
		var x1: float = sh[1]
		var zs := hd - T - 1.04
		b.ab(HB.PLANKS, Vector3(x0, FLOOR, zs + 0.04), Vector3(x1, SHOW_Y, hd - T), Color("#c79e78"))
		b.ab(HB.TIMBER, Vector3(x0 + 0.01, SHOW_Y - 0.09, zs), Vector3(x1 - 0.01, SHOW_Y + 0.008, zs + 0.06), Color("#8d6748"), false)
		# the screen's posts, head rail and the display's ceiling
		for px: float in [x0, (x0 + x1) * 0.5, x1]:
			b.ab(MS.PAINT_CLEAN, Vector3(px - 0.035, SHOW_Y + 0.008, zs + 0.005), Vector3(px + 0.035, SHOW_TOP, zs + 0.055), CREAM, false, Vector3.ZERO)
		b.ab(MS.PAINT_CLEAN, Vector3(x0 - 0.05, SHOW_TOP, zs - 0.005), Vector3(x1 + 0.05, SHOW_TOP + 0.12, zs + 0.065), CREAM, false, Vector3.ZERO)
		b.ab(MS.PAINT_CLEAN, Vector3(x0 - 0.035, SHOW_TOP + 0.02, zs + 0.065), Vector3(x1 + 0.035, SHOW_TOP + 0.05, hd - T - 0.06), CREAM.darkened(0.04), false, Vector3.ZERO)
		for px: float in [x0, x1]:   # the sides, glass in a frame from the screen to the wall
			b.ab(MS.PAINT_CLEAN, Vector3(px - 0.03, SHOW_TOP - 0.06, zs + 0.06), Vector3(px + 0.03, SHOW_TOP, hd - T - 0.06), CREAM, false, Vector3.ZERO)
		b.cbox(Vector3((x0 + x1) * 0.5, (SHOW_Y + SHOW_TOP) * 0.5 + 0.06, (zs + hd - T) * 0.5), Vector3(x1 - x0 + 0.1, SHOW_TOP + 0.12 - SHOW_Y, hd - T - zs))
	# the plinth with its cake under a dome (dress())
	var c := ISLAND
	b.ab(HB.TIMBER, Vector3(c.x - 0.55, FLOOR, c.z - 0.55), Vector3(c.x + 0.55, 0.86, c.z + 0.55), base)
	for f: float in [-1.0, 1.0]:
		_panels(b, HB, 0, c.z + f * 0.55, f, c.x - 0.43, c.x + 0.43, 0.34, 0.76, 1, panel)
		_panels(b, HB, 1, c.x + f * 0.55, f, c.z - 0.43, c.z + 0.43, 0.34, 0.76, 1, panel)
	b.ab(HB.MARBLE, Vector3(c.x - 0.6, 0.86, c.z - 0.6), Vector3(c.x + 0.6, 0.92, c.z + 0.6), marble, false)
	b.ab(HB.TIMBER, Vector3(c.x - 0.58, FLOOR - 0.02, c.z - 0.58), Vector3(c.x + 0.58, 0.28, c.z + 0.58), base.darkened(0.2), false)
	b.cbox(Vector3(c.x, 1.25, c.z), Vector3(0.7, 0.66, 0.7))
	# the window seat along the right wall: a box with a cushion
	b.ab(HB.TIMBER, Vector3(hw - T - 0.55, FLOOR, 1.0), Vector3(hw - T, 0.46, 4.8), base.darkened(0.1))
	b.ab(MS.VELVET, Vector3(hw - T - 0.53, 0.46, 1.03), Vector3(hw - T - 0.02, 0.56, 4.77), Color(STRIPE[look]).darkened(0.15), false)


# Raised panels on a counter's face: `n` of them between u0 and u1, y0 to y1; the face at c (axis 0: z = c, the
# face looking along `out`; axis 1: x = c).
static func _panels(b, HB, axis: int, c: float, out: float, u0: float, u1: float, y0: float, y1: float, n: int, col: Color) -> void:
	var gap := 0.08
	var w := (u1 - u0 - gap * (n - 1)) / n
	for i in n:
		var a := u0 + i * (w + gap)
		var d0 := c - out * 0.003
		var d1 := c + out * 0.014
		if axis == 0:
			b.ab(HB.TIMBER, Vector3(a, y0, minf(d0, d1)), Vector3(a + w, y1, maxf(d0, d1)), col, false, Vector3.ZERO)
		else:
			b.ab(HB.TIMBER, Vector3(minf(d0, d1), y0, a), Vector3(maxf(d0, d1), y1, a + w), col, false, Vector3.ZERO)


# The bakery: the deck oven (two mouths, its chambers are dress()'s) and its flue, the work island, the speed rack,
# the flour bins, and room to move between the new equipment (all of it dress()'s, with boxes to bump into here).
static func _back(b, HB) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var brick := Color("#a0543e")
	# the oven: a front wall with the two mouths cut in it, brick piers either side
	var mouths := []
	for mx: float in MOUTHS:
		mouths.append(HB._op(mx, MOUTH[0], MOUTH[1], MOUTH[2], "hole"))
	b.wall(MS.BRICK_CLEAN, 0, OVEN[2] - 0.15, 0.75, 4.25, FLOOR + 0.01, OVEN[3], 0.3, mouths, brick, false)
	for px: Array in [[OVEN[0], 0.75], [4.25, OVEN[1]]]:
		b.ab(MS.BRICK_CLEAN, Vector3(px[0], FLOOR, -hd + T), Vector3(px[1], OVEN[3] - 0.03, OVEN[2] + 0.03), brick.darkened(0.06), false)
	b.cbox(Vector3((OVEN[0] + OVEN[1]) * 0.5, (FLOOR + OVEN[3] + 0.1) * 0.5, (-hd + T + OVEN[2] + 0.1) * 0.5), Vector3(OVEN[1] - OVEN[0] + 0.1, OVEN[3] + 0.1 - FLOOR, OVEN[2] + 0.1 + hd - T))
	b.ab(MS.BRICK_CLEAN, Vector3(2.15, OVEN[3] + 0.1, -hd + T), Vector3(2.85, H - 0.29, -hd + T + 0.62), brick.darkened(0.1))
	# the work island: painted cupboards, a thick maple top
	b.ab(HB.TIMBER, Vector3(-2.4, FLOOR, -3.0), Vector3(1.2, 0.86, -1.8), Color("#ece5d8"))
	_panels(b, HB, 0, -1.8, 1.0, -2.3, 1.1, 0.26, 0.78, 4, Color("#f4efe6"))
	_panels(b, HB, 0, -3.0, -1.0, -2.3, 1.1, 0.26, 0.78, 4, Color("#f4efe6"))
	b.ab(HB.TIMBER, Vector3(-2.46, 0.86, -3.06), Vector3(1.26, 0.95, -1.74), Color("#d2aa78"), false)
	b.cbox(Vector3(-0.6, 0.9, -2.4), Vector3(3.72, 0.1, 1.32))
	# the kitchen's equipment (Quirky, Dec 7: bakery_kitchen.gd draws it, in dress()): boxes to bump into
	for e: Array in KIT:
		var c: Vector3 = e[0]
		var sz: Vector3 = e[1]
		b.cbox(c + Vector3(0, sz.y * 0.5, 0), sz)
	# two empty shelves on the right wall by the partition (for the map's own props)
	for y: float in SHELVES:
		b.cbox(Vector3(hw - T - 0.19, y - 0.02, -1.0), Vector3(0.36, 0.04, 1.0))


# The kitchen's pieces as boxes: [foot of the box's middle, size] (their looks are dress()'s, bakery_kitchen.gd).
const KIT := [
	[Vector3(-5.55, FLOOR, -5.32), Vector3(1.3, 2.05, 0.8)],     # the two-door refrigerator, back left
	[Vector3(-5.82, FLOOR, -0.51), Vector3(0.75, 2.05, 0.8)],    # the one-door refrigerator against the partition
	[Vector3(-2.65, FLOOR, -5.34), Vector3(0.88, 2.0, 0.76)],    # the proofing cabinet
	[Vector3(-1.25, FLOOR, -5.32), Vector3(0.9, 0.9, 0.8)],      # the range...
	[Vector3(-1.25, FLOOR + 0.9, -5.66), Vector3(0.9, 0.58, 0.12)],   # ...its backguard and shelf
	[Vector3(-1.25, FLOOR + 1.95, -5.22), Vector3(1.2, 0.48, 1.0)],   # the hood over it
	[Vector3(-0.17, FLOOR, -5.38), Vector3(0.84, 0.95, 0.68)],   # the steel prep table
	[Vector3(-4.93, FLOOR, -0.6), Vector3(0.84, 1.2, 0.88)],     # the spiral mixer, by the one-door refrigerator
	[Vector3(-6.04, FLOOR + 0.778, -3.4), Vector3(0.16, 0.14, 0.16)],   # the small tubs on the bins
	[Vector3(-6.04, FLOOR + 0.778, -2.86), Vector3(0.16, 0.14, 0.16)],
	[Vector3(-6.04, FLOOR + 0.778, -2.32), Vector3(0.16, 0.14, 0.16)],
	[Vector3(-5.86, FLOOR, -3.4), Vector3(0.72, 0.77, 0.44)],    # the three ingredient bins
	[Vector3(-5.86, FLOOR, -2.86), Vector3(0.72, 0.77, 0.44)],
	[Vector3(-5.86, FLOOR, -2.32), Vector3(0.72, 0.77, 0.44)],
	[Vector3(5.0, FLOOR, -5.39), Vector3(0.53, 1.78, 0.66)],     # two rolling racks by the oven
	[Vector3(5.72, FLOOR, -5.39), Vector3(0.53, 1.78, 0.66)],
	[Vector3(5.894, FLOOR, -3.2), Vector3(0.66, 0.88, 2.5)],     # the three-bowl sink under the window (its top 0.86: see _kit)
	[Vector3(-1.95, FLOOR + 0.62, -0.29), Vector3(0.44, 0.24, 0.38)],   # the hand sink on the partition
	[Vector3(-0.6, 1.73, -2.4), Vector3(2.6, 0.55, 0.46)],       # the pot rack and its pans, over the island
	[Vector3(1.95, 0.6, -0.19), Vector3(0.18, 0.56, 0.18)],      # the fire extinguisher on the partition
	[Vector3(2.78, 1.1, -0.17), Vector3(0.52, 0.16, 0.14)],      # the parchment roll
	[Vector3(2.67, 1.3, -0.16), Vector3(1.04, 0.55, 0.12)],      # the utensils on their rail, its board
]
const SHELVES := [1.55, 2.05]


# A Cakie lives under the bakery's floor, below the map, where only a demon looking down through the floor finds it
# (Ted, Dec 3). main.gd places it from this spot, in the building's own space.
static func cakie_spot() -> Vector3:
	return Vector3(-1.0, -0.55, -3.9)


# ---------------------------------------------------------------- the fine work

static var _cache := {}
static var _mats := {}


static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


# A bucket whose material reads UV (pictures): written straight into, never through P.into (which drops UV).
static func _t(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		k[m] = st
	return k[m]


static func _tt(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, col: Color, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var t := b
		b = c
		c = t
		var tu := ub
		ub = uc
		uc = tu
	for e: Array in [[a, ua], [b, ub], [c, uc]]:
		st.set_color(col)
		st.set_uv(e[1])
		st.add_vertex(e[0])


static func _tq(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, col: Color, out: Vector3) -> void:
	_tt(st, a, b, c, ua, ub, uc, col, out)
	_tt(st, a, c, d, ua, uc, ud, col, out)


# A picture on a flat rectangle: centre, right, up (half sizes in them), facing `n`, the atlas rect (pixels of 1024).
static func _pic(st: SurfaceTool, c: Vector3, right: Vector3, up: Vector3, n: Vector3, px: Rect2, col := Color.WHITE) -> void:
	var u0 := px.position.x / 1024.0
	var v0 := px.position.y / 1024.0
	var u1 := px.end.x / 1024.0
	var v1 := px.end.y / 1024.0
	_tq(st, c - right - up, c + right - up, c + right + up, c - right + up, Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0), Vector2(u0, v0), col, n)


static func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D


static func _mat(m: String) -> Material:
	if _mats.has(m):
		return _mats[m]
	var out: Material
	match m:
		"glass":
			var g := StandardMaterial3D.new()
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.albedo_color = Color(0.86, 0.95, 1.0, 0.12)
			g.roughness = 0.04
			g.metallic_specular = 0.9
			g.cull_mode = BaseMaterial3D.CULL_DISABLED
			g.shadow_to_opacity = false
			out = g
		"paint": out = RM._paint(Color.WHITE, 0.55, 0.0)
		"louvre":   # (the cupola's slats: one face each, drawn both sides)
			var lv: StandardMaterial3D = RM._paint(Color.WHITE, 0.55, 0.0).duplicate()
			lv.cull_mode = BaseMaterial3D.CULL_DISABLED
			out = lv
		"gloss": out = RM._paint(Color.WHITE, 0.25, 0.0)
		"plastic": out = RM._paint(Color.WHITE, 0.32, 0.0)
		"brass": out = RM._paint(Color.WHITE, 0.28, 0.55)
		"iron": out = RM._paint(Color.WHITE, 0.5, 0.45)
		"chrome": out = RM._paint(Color.WHITE, 0.18, 0.6)
		"steel", "polished":
			# brushed stainless, smooth (Ted, Dec 7: the shared "metal" read as cheap hammered zinc): a faint grain
			# drawn out up each face, no relief
			var bs := StandardMaterial3D.new()
			bs.vertex_color_use_as_albedo = true
			bs.vertex_color_is_srgb = true
			bs.metallic = 0.6
			bs.roughness = 0.27
			bs.metallic_specular = 0.55
			if m == "polished":   # (Ted, Dec 7: the sinks shinier, more like stainless steel: a finer polish)
				bs.metallic = 0.88
				bs.roughness = 0.11
				bs.metallic_specular = 0.75
			var grain := NoiseTexture2D.new()
			grain.width = 256
			grain.height = 256
			grain.seamless = true
			var fn := FastNoiseLite.new()
			fn.noise_type = FastNoiseLite.TYPE_VALUE_CUBIC
			fn.frequency = 0.08
			fn.fractal_octaves = 2
			fn.seed = 31
			grain.noise = fn
			var ramp := Gradient.new()
			ramp.set_color(0, Color(0.97, 0.97, 0.97))
			ramp.set_color(1, Color.WHITE)
			grain.color_ramp = ramp
			bs.albedo_texture = grain
			bs.uv1_triplanar = true
			bs.uv1_scale = Vector3(7.0, 0.25, 7.0) if m == "steel" else Vector3(14.0, 0.5, 14.0)
			bs.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			out = bs
		"bulb": out = RM._glow(Color(1.0, 0.86, 0.6), 2.0)
		"led_red": out = RM._glow(Color(1.0, 0.18, 0.12), 1.6)
		"led_green": out = RM._glow(Color(0.25, 1.0, 0.45), 1.4)
		"led_blue": out = RM._glow(Color(0.35, 0.8, 1.0), 1.4)
		"led_amber": out = RM._glow(Color(1.0, 0.62, 0.15), 1.8)
		"art":
			var sm := ShaderMaterial.new()
			sm.shader = Shader.new()
			sm.shader.code = ART
			out = sm
		"sign", "atlas":
			var s := StandardMaterial3D.new()
			s.albedo_texture = _tex("res://assets/textures/bakery/%s.png" % m)
			s.vertex_color_use_as_albedo = true
			s.vertex_color_is_srgb = true
			s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			s.roughness = 0.42 if m == "sign" else 0.7
			if m == "sign":
				s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				s.alpha_scissor_threshold = 0.5
			out = s
		"quarry", "slab", "granite", "chamber":
			var sm2 := ShaderMaterial.new()
			sm2.shader = _stone_shader()
			sm2.set_shader_parameter("mode", ["quarry", "slab", "granite", "chamber"].find(m))
			sm2.set_shader_parameter("detail", Graphics.quality > 0)
			var tx := {"quarry": "terracotta", "slab": "slab", "granite": "granite", "chamber": "terracotta"}
			sm2.set_shader_parameter("tex", _tex("res://assets/textures/bakery/%s.png" % tx[m]))
			out = sm2
		"cresting":
			var sm6 := ShaderMaterial.new()
			sm6.shader = Shader.new()
			sm6.shader.code = CRESTING
			out = sm6
		"scales":
			var sm4 := ShaderMaterial.new()
			sm4.shader = Shader.new()
			sm4.shader.code = SCALES
			out = sm4
		"apron":
			var sm5 := ShaderMaterial.new()
			sm5.shader = Shader.new()
			sm5.shader.code = load("res://scripts/finish_banners.gd").apron_code(APRON)
			sm5.set_shader_parameter("detail", Graphics.quality > 0)
			out = sm5
		"awning":
			var sm3 := ShaderMaterial.new()
			sm3.shader = Shader.new()
			sm3.shader.code = AWNING
			sm3.set_shader_parameter("weave", _tex("res://assets/textures/bakery/canvas.png"))
			out = sm3
		_:
			out = BP.material(m)   # (the goodies: food, china, steel... as the props have them)
	_mats[m] = out
	return out


static var _stone: Shader


static func _stone_shader() -> Shader:
	if _stone == null:
		_stone = Shader.new()
		_stone.code = STONE
	return _stone


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	if not _cache.has(look):
		var k := {}
		_awning(k, look)
		_sign(k, look)
		_mansard(k, look)
		_footing(k)
		_floor_tiles(k)
		_glazing(k)
		_case_goods(k)
		_window_goods(k, look)
		_plinth(k)
		_register(k)
		_back_wall(k, look)
		_oven(k)
		_peels(k)
		_kit(k)
		_wall_things(k)
		_doors(k, look)
		_sashes(k)
		_coves(k)
		_cafe(k)
		_pictures(k, look)
		_lamps(k)
		var mesh := ArrayMesh.new()
		var names: Array = k.keys()
		names.sort()
		for m: String in names:
			var st: SurfaceTool = k[m]
			st.index()
			st.generate_normals()
			st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, _mat(m))
			mesh.surface_set_name(mesh.get_surface_count() - 1, m)   # (so tests/test_faces.gd can say which bucket)
		_cache[look] = mesh
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[look]
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	for at: Vector3 in [Vector3(-2.6, 3.1, 3.0), Vector3(2.8, 3.1, 3.2), Vector3(-0.5, 3.1, -3.0)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.86, 0.66)
		l.light_energy = 0.75
		l.omni_range = 5.5
		l.light_specular = 0.0
		l.light_volumetric_fog_energy = 0.0
		l.position = at
		root.add_child(l)
	# (Ted, Dec 7: the sinks shinier) a reflection of the kitchen itself for its polished steel to show, caught once
	if Graphics.quality > 0:
		var rp := ReflectionProbe.new()
		rp.name = "KitchenReflection"
		rp.size = Vector3(W - T * 2.0, H - 0.3 - FLOOR, D * 0.5 - T)
		rp.position = Vector3(0, FLOOR + (H - 0.3 - FLOOR) * 0.5, -(D * 0.5 - T) * 0.5)
		rp.origin_offset = Vector3(0, -0.6, 0)
		rp.box_projection = true
		rp.interior = true
		rp.update_mode = ReflectionProbe.UPDATE_ONCE
		rp.max_distance = 14.0
		root.add_child(rp)
	var glow := OmniLight3D.new()   # (the oven's windows)
	glow.name = "OvenGlow"
	glow.light_color = Color(1.0, 0.55, 0.25)
	glow.light_energy = 0.45
	glow.omni_range = 2.6
	glow.light_specular = 0.0
	glow.light_volumetric_fog_energy = 0.0
	glow.position = Vector3((OVEN[0] + OVEN[1]) * 0.5, 1.0, OVEN[2] + 0.6)
	root.add_child(glow)
	_labels(root)


static func _f(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


# ---- outside

# A striped canvas awning (Ted, Dec 6: "a bit more texture"): woven canvas (AWNING), stitched seams between the
# stripes, a scalloped valance bound in braid, a roller bar along the wall and iron arms holding it out.
static func _awning(k: Dictionary, look: int) -> void:
	var st := _t(k, "awning")
	var hd := D * 0.5
	var hi := 3.55
	var lo := 3.15
	var out := 1.3
	var stripe := Color(STRIPE[look])
	var n := 31
	var x0 := -W * 0.5 + 0.15
	var wd := (W - 0.3) / n
	var slope := Vector2(out, hi - lo).length()
	var at := func(x: float, f: float) -> Vector3:   # (f: 0 at the wall, 1 at the edge; the cloth sags between the arms)
		var arm := 1.0 - absf(sin((x + W * 0.5) / (W - 0.3) * PI * 3.0))
		return Vector3(x, lerpf(hi, lo, f) - sin(f * PI) * (0.03 + 0.03 * arm), hd + 0.02 + out * f)
	for i in n:
		var col := stripe if i % 2 == 0 else CREAM
		col.a = float(i % 2)
		for sub in 2:
			var xa := x0 + i * wd + sub * wd * 0.5
			var xb := xa + wd * 0.5
			for s in 5:
				var f0 := s / 5.0
				var f1 := (s + 1) / 5.0
				_tq(st, at.call(xa, f0), at.call(xb, f0), at.call(xb, f1), at.call(xa, f1), Vector2(xa, f0 * slope), Vector2(xb, f0 * slope),
						Vector2(xb, f1 * slope), Vector2(xa, f1 * slope), col, Vector3.UP)
		# the valance: a scallop hanging from the front edge
		var top0: Vector3 = at.call(x0 + i * wd, 1.0)
		var top1: Vector3 = at.call(x0 + (i + 1) * wd, 1.0)
		var pts := []
		for s in 5:
			var u := s / 4.0
			pts.append(top0.lerp(top1, u) + Vector3(0, -0.15 - sin(u * PI) * 0.11, 0))
		for s in 4:
			var ua := x0 + i * wd + wd * s / 4.0
			var ub := x0 + i * wd + wd * (s + 1) / 4.0
			_tq(st, top0.lerp(top1, s / 4.0), top0.lerp(top1, (s + 1) / 4.0), pts[s + 1], pts[s], Vector2(ua, slope), Vector2(ub, slope),
					Vector2(ub, slope + (top1.y - (pts[s + 1] as Vector3).y)), Vector2(ua, slope + (top0.y - (pts[s] as Vector3).y)), col, Vector3.BACK)
		# a binding of braid along the scallop's edge, in the stripe's colour, deeper
		var bind := stripe.darkened(0.3)
		bind.a = 0.0
		for s in 4:
			var ua := x0 + i * wd + wd * s / 4.0
			var ub := x0 + i * wd + wd * (s + 1) / 4.0
			var p0: Vector3 = pts[s]
			var p1: Vector3 = pts[s + 1]
			_tq(st, p0, p1, p1 + Vector3(0, -0.028, 0), p0 + Vector3(0, -0.028, 0), Vector2(ua, 2.0), Vector2(ub, 2.0), Vector2(ub, 2.03), Vector2(ua, 2.03), bind, Vector3.BACK)
	# the roller bar at the wall, its end caps, and the iron arms
	var iron := _s(k, "iron")
	P.tube(iron, [Vector3(-W * 0.5 + 0.12, hi + 0.02, hd + 0.06), Vector3(W * 0.5 - 0.12, hi + 0.02, hd + 0.06)], 0.045, Color(0.85, 0.83, 0.78), 10)
	for sx: float in [-1.0, 1.0]:
		P.lathe(iron, [[0.0, 0.0, Color(0.2, 0.2, 0.21)], [0.06, 0.0], [0.06, 0.05], [0.0, 0.05]], Vector3(sx * (W * 0.5 - 0.12), hi - 0.04, hd + 0.06), 10)
	for x: float in [-6.0, -1.6, 2.2, 6.0]:
		P.tube(iron, [Vector3(x, 2.75, hd + 0.02), Vector3(x, 3.0, hd + out * 0.6), Vector3(x, lo - 0.04, hd + out - 0.02)], 0.02, Color(0.16, 0.16, 0.17), 6, 2)   # (its root in the rose)
		P.lathe(iron, [[0.0, 0.0, Color(0.16, 0.16, 0.17)], [0.05, 0.0], [0.05, 0.02], [0.0, 0.02]], Vector3(x, 2.72, hd + 0.01), 8)


# The sign's outline in metres round its middle (the same shape atlas.py drew sign.png with).
static func _sign_outline() -> Array:
	var pts := []
	var n := 64
	for i in n:
		var t := TAU * i / n
		var c := cos(t)
		var s := sin(t)
		var x := signf(c) * pow(absf(c), 0.4) * 1.95
		var y := signf(s) * pow(absf(s), 0.4) * 0.55
		if s > 0.0:
			y += 0.3 * s * pow(1.0 - pow(x / 1.95, 2.0), 2.0)
		pts.append(Vector2(x, y))
	return pts


# The sign (Ted, Dec 6: "Quirky's Confections", "much prettier", "more than one tiny cupcake"): a painted cartouche
# board (sign.png) in a gilded moulded rim, held off the parapet on iron stays, and five cupcakes on the cap.
static func _sign(k: Dictionary, look: int) -> void:
	var hd := D * 0.5
	var c := Vector3(DOOR_X, H + 1.05, hd + 0.08)
	var pts := _sign_outline()
	var face := _t(k, "sign")
	var gold := _s(k, "brass")
	var n := pts.size()
	var z1 := c.z + 0.07
	var z0 := c.z
	var uvf := func(p: Vector2) -> Vector2:
		return Vector2((p.x + 1.95) / 3.9, (0.86 - p.y) / 1.46)
	for i in n:
		var a: Vector2 = pts[i]
		var b2: Vector2 = pts[(i + 1) % n]
		_tt(face, Vector3(c.x, c.y + 0.1, z1), Vector3(c.x + a.x, c.y + a.y, z1), Vector3(c.x + b2.x, c.y + b2.y, z1), uvf.call(Vector2(0, 0.1)), uvf.call(a), uvf.call(b2), Color.WHITE, Vector3.BACK)
	# the rim: a gilded roll round the edge, the board's back and edge in dark paint
	var rim := []
	for p: Vector2 in pts:
		rim.append(Vector3(c.x + p.x * 1.004, c.y + p.y * 1.01, z1 - 0.005))
	rim.append(rim[0])
	P.tube(gold, rim, 0.024, Color(0.86, 0.68, 0.3), 5)
	var back := _s(k, "gloss")
	P.grp(back)
	for i in n:
		var a: Vector2 = pts[i]
		var b2: Vector2 = pts[(i + 1) % n]
		var mid := (a + b2) * 0.5
		CP._quad(back, Vector3(c.x + a.x, c.y + a.y, z0), Vector3(c.x + b2.x, c.y + b2.y, z0), Vector3(c.x + b2.x, c.y + b2.y, z1), Vector3(c.x + a.x, c.y + a.y, z1), Color(0.42, 0.2, 0.24), Vector3(mid.x, mid.y, 0))
		CP._tri(back, Vector3(c.x, c.y + 0.1, z0), Vector3(c.x + a.x, c.y + a.y, z0), Vector3(c.x + b2.x, c.y + b2.y, z0), Color(0.42, 0.2, 0.24), Vector3.FORWARD)
	P.grp0(back)
	var iron := _s(k, "iron")
	for sx: float in [-1.25, 1.25]:
		for y: float in [-0.35, 0.45]:
			P.tube(iron, [Vector3(c.x + sx, c.y + y, z0 + 0.005), Vector3(c.x + sx, c.y + y, hd - 0.02)], 0.014, Color(0.15, 0.15, 0.16), 6, 0)   # (board to wall)
	# three big cupcakes on the parapet's cap, the middle one biggest
	var food := _s(k, "food")
	var cap := H + 2.07
	var cups := [[0.0, 6.4, 0, 16], [-1.45, 4.6, 3, 12], [1.45, 4.6, 1, 12]]
	for cu: Array in cups:
		var x: float = cu[0]
		BG.cupcake(food, Transform3D(Basis(Vector3.UP, x * 0.7).scaled(Vector3.ONE * float(cu[1])), Vector3(DOOR_X + x, cap, hd - 0.12)), int(cu[2]), int(cu[3]), true)


# The roof (Ted, Dec 7: Quirky's and the music store's roofs "different from each other"): a mansard, its steep
# slopes hung with fish-scale slates in the look's own colour with a pastel band, hips capped in zinc, two
# round-headed dormers on the front slope over the shop windows, a moulded curb at the break and over it a low hipped
# top with a cupola and the oven's chimney (Dec 10: _top; build() has the solid to stand on). The sign's panel
# stands up in front.
const ROOF_EAVE := H + 0.05
const ROOF_CURB := H + 1.55
const ROOF_IN := 0.7             # the curb's inset from the walls' faces
const DORMERS := [-4.35, 4.75]   # (x: over the two shop windows)
const DORMER_W := 1.1
const SLATE := [Color(0.38, 0.25, 0.33), Color(0.16, 0.33, 0.34), Color(0.42, 0.36, 0.28), Color(0.2, 0.24, 0.37)]
# (Dec 10, Ted: the bakery's and the music store's roofs looked the same: seen from above both were a flat concrete
# deck.) Over the curb now a low hipped top in the same fish-scale slates, white iron cresting like a paper doily round
# the curb, a cupola on the ridge (a louvred lantern under a dome striped like the awning, a cherry on the top), and
# the oven's chimney out of the back slopes.
const UP_FOOT := ROOF_CURB + 0.077   # the hipped top's foot, on the curb's moulding
const UP_RISE := 1.8
const RIDGE_Y := UP_FOOT + UP_RISE
const RIDGE_HALF := (W - D) * 0.5    # (a hipped top on a 13 x 12 plan: a ridge 1 m long, under the cupola)
const CUPOLA_BASE := 1.4
const CUPOLA_CAP := 0.21     # the cupola base's top, over the ridge (the lantern stands on it)
const CHIMNEY := [2.15, 2.85, -5.68, -5.12, RIDGE_Y + 0.45]   # x0, x1, z0, z1, top (over the oven's middle)


# The front slope's z at a height (the dormers sit into it).
static func _front_slope_z(y: float) -> float:
	return D * 0.5 + 0.02 - (y - ROOF_EAVE) * (ROOF_IN + 0.02) / (ROOF_CURB - ROOF_EAVE)


static func _mansard(k: Dictionary, look: int) -> void:
	var sc := _t(k, "scales")
	var zinc := _s(k, "paint")
	var col: Color = SLATE[look]
	var fx := W * 0.5 + 0.02
	var fz := D * 0.5 + 0.02
	var tx := W * 0.5 - ROOF_IN
	var tz := D * 0.5 - ROOF_IN
	var foot := [Vector3(-fx, ROOF_EAVE, fz), Vector3(fx, ROOF_EAVE, fz), Vector3(fx, ROOF_EAVE, -fz), Vector3(-fx, ROOF_EAVE, -fz)]
	var top := [Vector3(-tx, ROOF_CURB, tz), Vector3(tx, ROOF_CURB, tz), Vector3(tx, ROOF_CURB, -tz), Vector3(-tx, ROOF_CURB, -tz)]
	for i in 4:
		var a: Vector3 = foot[i]
		var b: Vector3 = foot[(i + 1) % 4]
		var c: Vector3 = top[(i + 1) % 4]
		var d: Vector3 = top[i]
		var along := (b - a).normalized()
		var up := ((c + d) * 0.5 - (a + b) * 0.5)
		var out := along.cross(Vector3.UP).normalized()
		if out.dot((a + b) * 0.5) < 0.0:
			out = -out
		var nrm := up.normalized().cross(along).normalized()
		if nrm.dot(out) < 0.0:
			nrm = -nrm
		var upn := up.normalized()
		var uv := func(p: Vector3) -> Vector2: return Vector2((p - a).dot(along), (p - a).dot(upn))
		_tq(sc, a, b, c, d, uv.call(a), uv.call(b), uv.call(c), uv.call(d), col, nrm)
		# the hip from this corner: a zinc roll
		var h0: Vector3 = foot[i]
		var h1: Vector3 = top[i]
		var hd := (h1 - h0).normalized()
		var side := hd.cross(Vector3.UP).normalized()
		var hn := side.cross(hd).normalized()
		if hn.y < 0.0:
			hn = -hn
		_roll(zinc, h0, h1, hn, side)
	# the dormers
	var cream := CREAM
	var w := DORMER_W
	var ys := ROOF_EAVE + 0.12
	var yt := ys + 0.6
	var zf := D * 0.5 + 0.06
	var r0 := w * 0.5 - 0.1   # (the window's arch)
	var r1 := w * 0.5         # (the band round it)
	var rr := w * 0.5 + 0.05  # (the roof over it)
	var segs := 10
	var gl := _s(k, "glass")
	var dark := _s(k, "iron")
	var paint := _s(k, "paint")
	for cx: float in DORMERS:
		var c := Vector3(cx, yt, 0)
		var arc := func(r: float, a: float, z: float) -> Vector3: return Vector3(cx + cos(a) * r, yt + sin(a) * r, z)
		# cheeks back into the slope, pilasters at the front, the sill
		for sx: float in [-1.0, 1.0]:
			var x := cx + sx * (w * 0.5 - 0.002)
			P.grp(paint)
			CP._quad(paint, Vector3(x, ys, zf), Vector3(x, yt, zf), Vector3(x, yt, _front_slope_z(yt) - 0.03), Vector3(x, ys, _front_slope_z(ys) - 0.03), cream.darkened(0.04), Vector3(sx, 0, 0))
			P.hbox(paint, Vector3(cx + sx * (w * 0.5 - 0.044), (ys + yt) * 0.5, zf + 0.01), Vector3(0.112, yt - ys, 0.06), cream)
		P.grp0(paint)
		P.hbox(paint, Vector3(cx, ys - 0.03, (zf + 0.06 + _front_slope_z(ys) - 0.03) * 0.5), Vector3(w + 0.1, 0.06, zf + 0.06 - _front_slope_z(ys) + 0.03), cream.darkened(0.03))
		# the window: dark behind, glass, glazing bars (upright, across at the springing, two in the head)
		var wx := w * 0.5 - 0.1
		for e: Array in [[dark, zf - 0.09, Color(0.1, 0.09, 0.1)], [gl, zf - 0.005, Color.WHITE]]:
			var st: SurfaceTool = e[0]
			var z: float = e[1]
			CP._quad(st, Vector3(cx - wx, ys, z), Vector3(cx + wx, ys, z), Vector3(cx + wx, yt, z), Vector3(cx - wx, yt, z), e[2], Vector3.BACK)
			for i in segs:
				CP._tri(st, Vector3(cx, yt, z), arc.call(r0, PI * i / segs, z), arc.call(r0, PI * (i + 1) / segs, z), e[2], Vector3.BACK)
		P.hbox(paint, Vector3(cx, (ys + yt + r0) * 0.5, zf - 0.01), Vector3(0.03, yt + r0 - ys, 0.03), cream)
		P.hbox(paint, Vector3(cx, yt, zf - 0.01), Vector3(wx * 2.0, 0.03, 0.03), cream)
		for a: float in [PI * 0.25, PI * 0.75]:
			P.hbox(paint, (c + Vector3(cos(a), sin(a), 0) * r0 * 0.5) + Vector3(0, 0, zf - 0.01), Vector3(0.025, r0, 0.025), cream, Basis(Vector3.BACK, a - PI * 0.5))
		# the arched band round the window (its face and its soffit), a keystone. The soffit and the jambs under it
		# line the whole reveal back to the dark behind the glass (Ted, Dec 9: looking in at a slant, the slates
		# behind showed through the frame's inner side, where there was nothing between the glass and the dark)
		P.grp(paint)
		for i in segs:
			var a0 := PI * i / segs
			var a1 := PI * (i + 1) / segs
			var am := (a0 + a1) * 0.5
			CP._quad(paint, arc.call(r0, a0, zf + 0.04), arc.call(r1, a0, zf + 0.04), arc.call(r1, a1, zf + 0.04), arc.call(r0, a1, zf + 0.04), cream, Vector3.BACK)
			CP._quad(paint, arc.call(r0, a0, zf - 0.092), arc.call(r0, a1, zf - 0.092), arc.call(r0, a1, zf + 0.04), arc.call(r0, a0, zf + 0.04), cream.darkened(0.08), -Vector3(cos(am), sin(am), 0))
		P.grp0(paint)
		for sx: float in [-1.0, 1.0]:
			P.grp(paint)
			CP._quad(paint, Vector3(cx + sx * wx, ys, zf - 0.092), Vector3(cx + sx * wx, yt, zf - 0.092), Vector3(cx + sx * wx, yt, zf - 0.02), Vector3(cx + sx * wx, ys, zf - 0.02), cream.darkened(0.08), Vector3(-sx, 0, 0))
		P.grp0(paint)
		P.hbox(paint, Vector3(cx, yt + r1 - 0.03, zf + 0.05), Vector3(0.1, 0.16, 0.05), cream.lightened(0.03))
		# its barrel roof: slates round the outside, back into the slope; the front edge and soffit painted
		for i in segs:
			var a0 := PI * i / segs
			var a1 := PI * (i + 1) / segs
			var am := (a0 + a1) * 0.5
			var p0: Vector3 = arc.call(rr, a0, zf + 0.08)
			var p1: Vector3 = arc.call(rr, a1, zf + 0.08)
			var q0 := Vector3(p0.x, p0.y, _front_slope_z(p0.y) - 0.03)
			var q1 := Vector3(p1.x, p1.y, _front_slope_z(p1.y) - 0.03)
			_tq(sc, p0, p1, q1, q0, Vector2(rr * a0, 0.0), Vector2(rr * a1, 0.0), Vector2(rr * a1, p1.z - q1.z), Vector2(rr * a0, p0.z - q0.z), col, Vector3(cos(am), sin(am), 0))
		P.grp(paint)
		for i in segs:
			var a0 := PI * i / segs
			var a1 := PI * (i + 1) / segs
			var am := (a0 + a1) * 0.5
			CP._quad(paint, arc.call(r1, a0, zf + 0.08), arc.call(rr, a0, zf + 0.08), arc.call(rr, a1, zf + 0.08), arc.call(r1, a1, zf + 0.08), cream, Vector3.BACK)
			CP._quad(paint, arc.call(r1, a0, zf + 0.04), arc.call(r1, a1, zf + 0.04), arc.call(r1, a1, zf + 0.08), arc.call(r1, a0, zf + 0.08), cream.darkened(0.1), -Vector3(cos(am), sin(am), 0))
		for sx: float in [-1.0, 1.0]:   # (the roof's edges over the cheeks, underneath)
			var xa := cx + sx * r1
			var xb := cx + sx * rr
			CP._quad(paint, Vector3(xa, yt, zf + 0.08), Vector3(xb, yt, zf + 0.08), Vector3(xb, yt, _front_slope_z(yt) - 0.03), Vector3(xa, yt, _front_slope_z(yt) - 0.03), cream.darkened(0.1), Vector3.DOWN)
		P.grp0(paint)
	_top(k, look)


# The mansard's top (Dec 10): the low hipped slopes from the curb to the ridge (fish scales, their rows meeting at
# the hips: every slope runs 5.3 m), zinc rolls on the hips, cresting round the curb, the cupola, the chimney's pots.
static func _top(k: Dictionary, look: int) -> void:
	var sc := _t(k, "scales")
	var paint := _s(k, "paint")
	var col: Color = SLATE[look]
	col.a = 0.0   # (SCALES: a pastel band every 14th row up here, not every 7th: from above they read as stripes)
	var tx := W * 0.5 - ROOF_IN
	var tz := D * 0.5 - ROOF_IN
	var foot := [Vector3(-tx, UP_FOOT, tz), Vector3(tx, UP_FOOT, tz), Vector3(tx, UP_FOOT, -tz), Vector3(-tx, UP_FOOT, -tz)]
	var rid := [Vector3(-RIDGE_HALF, RIDGE_Y, 0), Vector3(RIDGE_HALF, RIDGE_Y, 0)]
	for i in 4:
		var a: Vector3 = foot[i]
		var b: Vector3 = foot[(i + 1) % 4]
		var along := (b - a).normalized()
		var r0: Vector3 = rid[0] if a.x < 0.0 else rid[1]   # (the ridge's end over each foot corner)
		var r1: Vector3 = rid[0] if b.x < 0.0 else rid[1]
		var mid := (a + b) * 0.5
		var upn := ((r0 + r1) * 0.5 - mid).normalized()
		var nrm := upn.cross(along).normalized()
		if nrm.y < 0.0:
			nrm = -nrm
		var uv := func(p: Vector3) -> Vector2: return Vector2((p - a).dot(along), (p - a).dot(upn))
		if r0.is_equal_approx(r1):   # (a hip end: a triangle)
			_tt(sc, a, b, r0, uv.call(a), uv.call(b), uv.call(r0), col, nrm)
		else:
			_tq(sc, a, b, r1, r0, uv.call(a), uv.call(b), uv.call(r1), uv.call(r0), col, nrm)
	# zinc rolls up the hips, into the cupola's base
	for i in 4:
		var h0: Vector3 = foot[i]
		var h1: Vector3 = rid[0] if h0.x < 0.0 else rid[1]
		var hd := (h1 - h0).normalized()
		var side := hd.cross(Vector3.UP).normalized()
		var hn := side.cross(hd).normalized()
		if hn.y < 0.0:
			hn = -hn
		_roll(paint, h0, h1, hn, side)
	_cresting(k, tx, tz)
	_cupola(k, look)
	# the chimney's two pots, terracotta, on its cap
	var ch: Array = CHIMNEY
	var cz := (float(ch[2]) + float(ch[3])) * 0.5
	for i in 2:
		var px := lerpf(float(ch[0]), float(ch[1]), 0.3 + 0.4 * i)
		P.lathe(paint, [[0.13, 0.0, Color(0.7, 0.36, 0.22)], [0.095, 0.3], [0.118, 0.335], [0.118, 0.37], [0.085, 0.37, Color(0.1, 0.08, 0.07)], [0.08, 0.26], [0.0, 0.26]],
				Vector3(px, float(ch[4]) + 0.09, cz), 8)


# A zinc roll up a hip from h0 to h1 (hn: out of the roof, side: across it): its top and two sides only, its ends in
# the curb and the cupola's base, its underside on the slates (3 faces: the bakery is at its triangle budget).
static func _roll(st: SurfaceTool, h0: Vector3, h1: Vector3, hn: Vector3, side: Vector3) -> void:
	var zc := Color(0.62, 0.64, 0.66)
	var w := side * 0.035
	var lo := -hn * 0.05   # (its sides go down into the slates: a hip falls away under a flat roll's edges)
	var hi := hn * 0.027
	P.grp(st)
	CP._quad(st, h0 - w + hi, h0 + w + hi, h1 + w + hi, h1 - w + hi, zc, hn)
	P.grp(st)
	CP._quad(st, h0 + w + lo, h1 + w + lo, h1 + w + hi, h0 + w + hi, zc.darkened(0.05), side)
	P.grp(st)
	CP._quad(st, h0 - w + lo, h1 - w + lo, h1 - w + hi, h0 - w + hi, zc.darkened(0.05), -side)
	P.grp(st)   # (its foot end closed)
	CP._quad(st, h0 - w + lo, h0 + w + lo, h0 + w + hi, h0 - w + hi, zc.darkened(0.08), (h0 - h1).normalized())
	P.grp0(st)


# White iron cresting along the curb, all round (one quad a side, both faces drawn: the "cresting" shader cuts the
# lace out of it, a rail, rings with a boss, spear-topped balusters), stopped either side of the chimney.
static func _cresting(k: Dictionary, tx: float, tz: float) -> void:
	var st := _t(k, "cresting")
	var hgt := 0.17
	var y0 := ROOF_CURB + 0.08
	var o := 0.03
	var col := Color(0.97, 0.95, 0.92)
	var runs := [[Vector3(-tx - o, y0, tz + o), Vector3(tx + o, y0, tz + o)],
			[Vector3(tx + o, y0, tz + o), Vector3(tx + o, y0, -tz - o)],
			[Vector3(-tx - o, y0, -tz - o), Vector3(-tx - o, y0, tz + o)],
			[Vector3(tx + o, y0, -tz - o), Vector3(float(CHIMNEY[1]) + 0.02, y0, -tz - o)],
			[Vector3(float(CHIMNEY[0]) - 0.02, y0, -tz - o), Vector3(-tx - o, y0, -tz - o)]]
	for r: Array in runs:
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		var cells := maxf(roundf(a.distance_to(b) / 0.2), 1.0)
		var up := Vector3(0, hgt, 0)
		var n := (b - a).cross(Vector3.UP).normalized()
		_tq(st, a, b, b + up, a + up, Vector2(0, 0), Vector2(cells, 0), Vector2(cells, hgt), Vector2(0, hgt), col, n)


# The cupola on the ridge: a square base with a moulded cap, a six-sided lantern of slender posts with louvres
# between them (a dark core behind), a band, and a bell dome in twelve gores of the awning's stripe and cream over a
# soffit, a gilt spire and a cherry on top (with its stem).
static func _cupola(k: Dictionary, look: int) -> void:
	var paint := _s(k, "paint")
	var gloss := _s(k, "gloss")
	var yb := RIDGE_Y
	var cream := CREAM
	var cb := CUPOLA_BASE
	# the base, hung with the roof's own slates (its foot below the slopes), a moulded cap
	var sc := _t(k, "scales")
	var scol: Color = SLATE[look]
	scol.a = 0.0
	var h := cb * 0.5
	var b0 := yb - 0.35
	var b1 := yb + CUPOLA_CAP - 0.06
	for f: Vector3 in [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]:
		var acr := Vector3.UP.cross(f)
		var c := f * h
		_tq(sc, c - acr * h + Vector3(0, b0, 0), c + acr * h + Vector3(0, b0, 0), c + acr * h + Vector3(0, b1, 0), c - acr * h + Vector3(0, b1, 0),
				Vector2(0, 0), Vector2(cb, 0), Vector2(cb, b1 - b0), Vector2(0, b1 - b0), scol, f)
	P.hbox(paint, Vector3(0, yb + CUPOLA_CAP - 0.03, 0), Vector3(cb + 0.1, 0.06, cb + 0.1), cream)
	var y0 := yb + CUPOLA_CAP
	var y1 := y0 + 0.72
	var R := 0.52
	for i in 6:
		var a := TAU * i / 6.0
		K._box_but(paint, Vector3(cos(a) * R, (y0 + y1) * 0.5, sin(a) * R), Vector3(0.07, y1 - y0, 0.07), cream, [Vector3.UP, Vector3.DOWN])
	# the dark core, and four louvres a bay tilted out and down (each a single slat face)
	var dark := Color(0.14, 0.12, 0.14)
	P.grp(paint)
	for i in 6:
		var a0 := TAU * i / 6.0
		var a1 := TAU * (i + 1) / 6.0
		var am := (a0 + a1) * 0.5
		var c0 := Vector3(cos(a0), 0, sin(a0)) * 0.4
		var c1 := Vector3(cos(a1), 0, sin(a1)) * 0.4
		CP._quad(paint, c0 + Vector3(0, y0, 0), c1 + Vector3(0, y0, 0), c1 + Vector3(0, y1, 0), c0 + Vector3(0, y1, 0), dark, Vector3(cos(am), 0, sin(am)))
	P.grp0(paint)
	var lv := _s(k, "louvre")
	for i in 6:
		var a0 := TAU * i / 6.0
		var a1 := TAU * (i + 1) / 6.0
		var am := (a0 + a1) * 0.5
		var outv := Vector3(cos(am), 0, sin(am))
		var along := Vector3(cos(a1) - cos(a0), 0, sin(a1) - sin(a0)).normalized()
		var half := R * sin(PI / 6.0) - 0.04
		var ap := R * cos(PI / 6.0)
		for j in 4:
			var yl := y0 + 0.08 + j * 0.16
			var lo := outv * (ap + 0.02) + Vector3(0, yl, 0)
			var hi := outv * (ap - 0.06) + Vector3(0, yl + 0.12, 0)
			P.grp(lv)
			CP._quad(lv, lo - along * half, lo + along * half, hi + along * half, hi - along * half, cream.darkened(0.06), (outv + Vector3.UP * 0.7).normalized())
	P.grp0(lv)
	# the band over the posts, the soffit under the dome's eave, the dome in its gores
	P.lathe(paint, [[0.0, y1 - 0.01, cream], [0.58, y1 - 0.01], [0.58, y1 + 0.08]], Vector3.ZERO, 12)   # (closed underneath: from between the slats you looked up into the band)
	var yd := y1 + 0.08
	var prof := [[0.74, 0.0], [0.66, 0.15], [0.53, 0.3], [0.37, 0.45], [0.22, 0.58], [0.1, 0.69], [0.04, 0.77]]
	var stripe := Color(STRIPE[look])
	P.grp(paint)
	for g in 12:
		var a0 := TAU * g / 12.0
		var a1 := TAU * (g + 1) / 12.0
		CP._tri(paint, Vector3(0, yd, 0), Vector3(cos(a0), 0, sin(a0)) * 0.74 + Vector3(0, yd, 0), Vector3(cos(a1), 0, sin(a1)) * 0.74 + Vector3(0, yd, 0), cream.darkened(0.12), Vector3.DOWN)
	P.grp(gloss)
	for g in 12:
		var a0 := TAU * g / 12.0
		var a1 := TAU * (g + 1) / 12.0
		var gc := stripe if g % 2 == 0 else cream
		for i in prof.size() - 1:
			var p0: Array = prof[i]
			var p1: Array = prof[i + 1]
			var q00 := Vector3(cos(a0) * float(p0[0]), yd + float(p0[1]), sin(a0) * float(p0[0]))
			var q10 := Vector3(cos(a1) * float(p0[0]), yd + float(p0[1]), sin(a1) * float(p0[0]))
			var q11 := Vector3(cos(a1) * float(p1[0]), yd + float(p1[1]), sin(a1) * float(p1[0]))
			var q01 := Vector3(cos(a0) * float(p1[0]), yd + float(p1[1]), sin(a0) * float(p1[0]))
			var am := (a0 + a1) * 0.5
			CP._quad(gloss, q00, q10, q11, q01, gc, Vector3(cos(am), 0.6, sin(am)))
	P.grp0(gloss)
	# the gilt spire, the cherry on it, its stem
	var ys := yd + 0.73   # (its foot 3 cm down in the dome's top: no gap under it)
	P.lathe(_s(k, "brass"), [[0.0, ys, BG.GOLD], [0.055, ys], [0.06, ys + 0.04], [0.03, ys + 0.1], [0.042, ys + 0.15], [0.012, ys + 0.24], [0.0, ys + 0.25]], Vector3.ZERO, 6)
	var cy := ys + 0.24 + 0.075
	P.lathe(gloss, [[0.0, cy - 0.08, Color(0.74, 0.04, 0.09)], [0.045, cy - 0.068], [0.075, cy - 0.032], [0.083, cy + 0.008], [0.068, cy + 0.048], [0.035, cy + 0.07], [0.0, cy + 0.058]], Vector3.ZERO, 8)
	BG._tube(paint, [Vector3(0, cy + 0.055, 0), Vector3(0.012, cy + 0.11, 0), Vector3(0.04, cy + 0.15, 0)], 0.006, Color(0.35, 0.22, 0.1), 4)


# The granite footing round the walls (Ted, Dec 6: the footing looked "old-res"): dressed blocks in two courses
# (STONE mode 2: the AI granite's grain in each block), a weathered top sloping back to the wall, cut at the doors.
static func _footing(k: Dictionary) -> void:
	var st := _s(k, "granite")
	var hw := W * 0.5
	var hd := D * 0.5
	var ht := 0.55
	var o := 0.07
	var col := Color(0.86, 0.85, 0.82)
	var runs := [
		[Vector3(-hw - o, 0, hd), Vector3(1, 0, 0), Vector3(0, 0, 1), [[0.0, -0.65 - 0.19 + hw + o], [1.25 + 0.19 + hw + o, W + 2.0 * o]]],
		[Vector3(hw + o, 0, -hd), Vector3(-1, 0, 0), Vector3(0, 0, -1), [[0.0, hw + o - (-3.3 + 0.19)], [hw + o - (-4.7 - 0.19), W + 2.0 * o]]],
		[Vector3(hw, 0, hd + o), Vector3(0, 0, -1), Vector3(1, 0, 0), [[0.0, D + 2.0 * o]]],
		[Vector3(-hw, 0, -hd - o), Vector3(0, 0, 1), Vector3(-1, 0, 0), [[0.0, D + 2.0 * o]]],
	]
	for r: Array in runs:
		var org: Vector3 = r[0]
		var along: Vector3 = r[1]
		var out: Vector3 = r[2]
		for seg: Array in r[3]:
			var a := org + along * float(seg[0])
			var b2 := org + along * float(seg[1])
			var f0 := a + out * o
			var f1 := b2 + out * o
			P.grp(st)
			CP._quad(st, f0, f1, f1 + Vector3(0, ht, 0), f0 + Vector3(0, ht, 0), col, out)   # the face
			P.grp(st)
			CP._quad(st, f0 + Vector3(0, ht, 0), f1 + Vector3(0, ht, 0), b2 + Vector3(0, ht + 0.05, 0), a + Vector3(0, ht + 0.05, 0), col.lightened(0.04), out + Vector3.UP * 1.4)
			for e: Array in [[a, f0, -along], [b2, f1, along]]:   # the cut ends
				P.grp(st)
				CP._quad(st, e[0], e[1], (e[1] as Vector3) + Vector3(0, ht, 0), (e[0] as Vector3) + Vector3(0, ht + 0.05, 0), col.darkened(0.04), e[2])
	P.grp0(st)


# Quarry tiles over the bakery's floor (Ted, Dec 6: the back room's floor tile in the new style).
static func _floor_tiles(k: Dictionary) -> void:
	var st := _s(k, "quarry")
	var hw := W * 0.5 - T
	var hd := D * 0.5 - T
	var y := FLOOR + 0.001
	var col := Color(0.78, 0.44, 0.33)
	# (Ted, Dec 7: the tiles fall a little toward each drain) a shallow four-way fall round each one, an upturned
	# pyramid from its rectangle (FALLS) down to the grate's frame, DIP below the floor; flat floor everywhere else
	var rects := []
	var xs := [-hw, hw]
	var zs := [-hd, 0.0]
	for d in DRAINS.size():
		var c: Vector3 = DRAINS[d]
		var f: Array = FALLS[d]
		var r := Rect2(c.x - float(f[0]), c.z - float(f[2]), float(f[0]) + float(f[1]), float(f[2]) + float(f[3]))
		rects.append(r)
		xs.append_array([r.position.x, r.end.x])
		zs.append_array([r.position.y, r.end.y])
	xs.sort()
	zs.sort()
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			var xa: float = xs[i]
			var xb: float = xs[i + 1]
			var za: float = zs[j]
			var zb: float = zs[j + 1]
			if xb - xa < 0.001 or zb - za < 0.001:
				continue
			var mid := Vector2((xa + xb) * 0.5, (za + zb) * 0.5)
			if rects.any(func(r: Rect2) -> bool: return r.has_point(mid)):
				continue
			CP._quad(st, Vector3(xa, y, za), Vector3(xb, y, za), Vector3(xb, y, zb), Vector3(xa, y, zb), col, Vector3.UP)
	var g := 0.14   # (the grate's frame, half its size)
	for d in DRAINS.size():
		var c: Vector3 = DRAINS[d]
		var r: Rect2 = rects[d]
		var o := [Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y)]
		var iy := y - DIP
		var n := [Vector3(c.x - g, iy, c.z - g), Vector3(c.x + g, iy, c.z - g), Vector3(c.x + g, iy, c.z + g), Vector3(c.x - g, iy, c.z + g)]
		for e in 4:
			var a: Vector3 = o[e]
			var b: Vector3 = o[(e + 1) % 4]
			var nrm := (b - a).cross(n[e] - a).normalized()
			if nrm.y < 0.0:
				nrm = -nrm
			CP._quad(st, a, b, n[(e + 1) % 4], n[e], col, nrm)


# Glass: the shop windows, the window through to the bakery, the window displays' screens and sides.
static func _glazing(k: Dictionary) -> void:
	var g := _s(k, "glass")
	var hd := D * 0.5
	var zc := hd - T * 0.5
	for o: Array in [[-3.7, 3.6], [4.0, 3.0]]:
		var u0: float = float(o[0]) - float(o[1]) * 0.5
		var u1: float = float(o[0]) + float(o[1]) * 0.5
		CP._quad(g, Vector3(u0, 0.75, zc), Vector3(u1, 0.75, zc), Vector3(u1, 3.0, zc), Vector3(u0, 3.0, zc), Color.WHITE, Vector3.BACK)
	var v0: float = VIEW[0] - VIEW[1] * 0.5
	var v1: float = VIEW[0] + VIEW[1] * 0.5
	CP._quad(g, Vector3(v0, VIEW[2], 0.0), Vector3(v1, VIEW[2], 0.0), Vector3(v1, VIEW[3], 0.0), Vector3(v0, VIEW[3], 0.0), Color.WHITE, Vector3.BACK)
	for sh: Array in DISPLAYS:
		var x0: float = sh[0]
		var x1: float = sh[1]
		var zs := hd - T - 1.04 + 0.03
		CP._quad(g, Vector3(x0, SHOW_Y, zs), Vector3(x1, SHOW_Y, zs), Vector3(x1, SHOW_TOP, zs), Vector3(x0, SHOW_TOP, zs), Color.WHITE, Vector3.BACK)
		for x: float in [x0, x1]:
			CP._quad(g, Vector3(x, SHOW_Y, zs), Vector3(x, SHOW_Y, hd - T), Vector3(x, SHOW_TOP, hd - T), Vector3(x, SHOW_TOP, zs), Color.WHITE, Vector3.RIGHT)


# The glass case (Ted, Dec 6: "display case items bigger, better res, several of each grouped with little sign +
# price"). Two decks of goods in ten groups, each on a doily on a china tray, a tent card in front of each.
static func _case_goods(k: Dictionary) -> void:
	var glass := _s(k, "glass")
	var x0: float = CASE[0] + 0.01
	var x1: float = CASE[1] - 0.03
	var z0: float = CASE[2] + 0.02
	var z1: float = CASE[3] - 0.03
	var y0 := CASE_LO + 0.04
	var y1 := CASE_HI
	CP._quad(glass, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Color.WHITE, Vector3.BACK)
	CP._quad(glass, Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Color.WHITE, Vector3.UP)
	CP._quad(glass, Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x1, y0, z1), Color.WHITE, Vector3.RIGHT)
	CP._quad(glass, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Color.WHITE, Vector3.FORWARD)   # (the staff's sliding doors)
	CP._quad(glass, Vector3(x0, CASE_SHELF, z0), Vector3(x0, CASE_SHELF, z1), Vector3(x1, CASE_SHELF, z1), Vector3(x1, CASE_SHELF, z0), Color.WHITE, Vector3.UP)
	var brass := _s(k, "brass")
	for x: float in [x0 + 0.03, x1 - 0.03]:   # the shelf's brass brackets
		for z: float in [z0 + 0.04, z1 - 0.04]:
			P.tube(brass, [Vector3(x, y0, z), Vector3(x, CASE_SHELF - 0.004, z)], 0.008, Color(0.86, 0.68, 0.3), 6, 2)   # (its foot on the case)
	P.tube(brass, [Vector3(x0 + 0.4, y0 + 0.03, z0 - 0.004), Vector3(x0 + 0.7, y0 + 0.03, z0 - 0.004)], 0.007, Color(0.86, 0.68, 0.3), 6)   # (a door pull)
	var food := _s(k, "food")
	var china := _s(k, "china")
	var cards := _t(k, "atlas")
	# [kind, width, card], the lower deck then the upper
	var decks := [
		[y0, [["cupcake", 0.62, 0], ["tart", 0.46, 1], ["eclair", 0.5, 2], ["slice", 0.56, 4], ["bar", 0.42, 9]]],
		[CASE_SHELF + 0.002, [["donut", 0.66, 5], ["croissant", 0.66, 6], ["roll", 0.5, 7], ["puff", 0.48, 8], ["macaron", 0.5, 3]]],
	]
	for dk: Array in decks:
		var y: float = dk[0]
		var groups: Array = dk[1]
		var total := 0.0
		for gr: Array in groups:
			total += float(gr[1])
		var gap := (x1 - x0 - 0.06 - total) / (groups.size() - 1)
		var x := x0 + 0.03
		for gr: Array in groups:
			var w: float = gr[1]
			var c := Vector3(x + w * 0.5, y, (z0 + z1) * 0.5 - 0.02)
			BG.tray(china, c, w - 0.04, z1 - z0 - 0.14)
			BG.group(food, String(gr[0]), c + Vector3(0, 0.012, 0), w - 0.1, z1 - z0 - 0.24, x)
			_card(cards, Vector3(c.x, y + 0.012, z1 - 0.05), int(gr[2]))
			x += w + gap


# A little tent card, its two faces leaning together; the front carries a price card from the atlas.
static func _card(st: SurfaceTool, at: Vector3, i: int) -> void:
	var w := 0.072
	var h := 0.054
	var lean := 0.2
	var top := at + Vector3(0, h * cos(lean), 0)
	var fr := Vector3(0, 0, h * sin(lean))
	var px := Rect2(512 + (i % 2) * 256, (i / 2) * 96, 256, 96)
	var n := Vector3(0, sin(lean), cos(lean))
	_pic(st, (at + fr + top) * 0.5, Vector3(w, 0, 0), (top - at - fr) * 0.5, n, px)
	var blank := Rect2(980, 990, 8, 8)
	_pic(st, (at - fr + top) * 0.5, Vector3(w, 0, 0), (top - at + fr) * 0.5, Vector3(0, sin(lean), -cos(lean)), blank)


# The shop windows: sealed displays. Left, a grand tower of cupcakes on a gilded stand between two cakes on
# stands; right, a macaron tower, a donut stand and a stack of the shop's cake boxes.
static func _window_goods(k: Dictionary, look: int) -> void:
	var hd := D * 0.5
	var food := _s(k, "food")
	var china := _s(k, "china")
	var brass := _s(k, "brass")
	var zc := hd - T - 0.48
	BG.cupcake_tower(food, china, brass, Vector3(-3.85, SHOW_Y, zc), look)
	for s: float in [-1.0, 1.0]:   # a cake on a stand either side of it
		BG.stand_cake(food, china, brass, Vector3(-3.85 + s * 1.25, SHOW_Y, zc + 0.05), 0 if s < 0.0 else 1)
	BG.macaron_tower(food, china, brass, Vector3(3.2, SHOW_Y, zc))
	BG.donut_stand(food, k, Vector3(4.45, SHOW_Y, zc + 0.05))
	for j in 2:   # a stack of the shop's cake boxes
		BG.cake_box(_s(k, "paint"), _t(k, "atlas"), Vector3(5.25 + j * 0.01, SHOW_Y + j * 0.13, zc + 0.05), 0.36 - j * 0.04, 0.13, Color(STRIPE[look]))


# The cake under the dome on the plinth: three tiers, piped borders, a strawberry on top.
static func _plinth(k: Dictionary) -> void:
	var c := ISLAND + Vector3(0, 0.92 - FLOOR, 0)
	var china := _s(k, "china")
	P.lathe(china, [[0.16, 0.0, Color(0.97, 0.97, 0.96)], [0.16, 0.015], [0.04, 0.03], [0.035, 0.1], [0.3, 0.11], [0.3, 0.125], [0.0, 0.125]], c, 22)
	var food := _s(k, "food")
	BG.tiered(food, Vector3(c.x, c.y + 0.125, c.z))
	var glass := _s(k, "glass")
	var prof := []
	for i in 8:
		var a := PI * 0.5 * i / 7.0
		prof.append([0.31 * cos(a), c.y + 0.125 + 0.5 * sin(a)])
	prof.append([0.0, c.y + 0.63])
	CP._lathe(glass, prof, 22, CP._flat(Color.WHITE), Vector3(c.x, 0, c.z))
	P.lathe(brass_or(k), [[0.0, 0.0, Color(0.86, 0.68, 0.3)], [0.03, 0.0], [0.035, 0.02], [0.02, 0.04], [0.025, 0.055], [0.0, 0.07]], Vector3(c.x, c.y + 0.62, c.z), 10)


static func brass_or(k: Dictionary) -> SurfaceTool:
	return _s(k, "brass")


# The cash register (Ted, Dec 6: "shaped like a fun bakery item but clearly a register"): an old brass-age till
# made as a layer cake. The cash drawer is the bottom layer of sponge (a chocolate-bar handle), the key deck a
# slope of pink fondant with macaron keys in three rows, the tall back carries the pop-up price flag and the
# name plate, a candy-cane crank on its side, a cherry on top, a roll of receipt paper.
static func _register(k: Dictionary) -> void:
	var c := Vector3((CASE[1] - 1.9) * 0.5 - 0.02, 1.03, (CASE[2] + CASE[3]) * 0.5 - 0.12)
	BG.register(_s(k, "food"), _t(k, "atlas"), _s(k, "paint"), c, Basis(Vector3.UP, 0.12))


# Over the back counter: the chalk menu in a wooden frame. Its shelf stays bare (Quirky, Dec 7: nothing built onto a
# shelf a player can reach; the map's props go there).
static func _back_wall(k: Dictionary, _look: int) -> void:
	var atlas := _t(k, "atlas")
	var wood := _s(k, "wood")
	var c := Vector3(-4.75, 2.05, 0.115)
	BG._box(wood, Transform3D.IDENTITY, c + Vector3(0, 0, 0.012), Vector3(1.86, 1.22, 0.04), Color(0.5, 0.32, 0.2), Color(0.55, 0.36, 0.22), true)
	_pic(atlas, c + Vector3(0, 0, 0.035), Vector3(0.83, 0, 0), Vector3(0, 0.55, 0), Vector3.BACK, Rect2(0, 0, 512, 512))
	BG._box(wood, Transform3D.IDENTITY, c + Vector3(0, -0.66, 0.05), Vector3(1.7, 0.03, 0.1), Color(0.5, 0.32, 0.2), Color(0.55, 0.36, 0.22), true)   # (its chalk ledge)


# The oven (Ted, Dec 6, his picture: the gold circles over the mouths and the dull windows; Quirky, Dec 7: the doors
# "don't connect in the right places and pieces float about", the readouts' white squares, the goods too small, the
# mouths' sides flickering). Round each mouth a cast-iron face plate, four bars meeting square; on it a steel deck
# door hinged along its foot, a big window in it between its rails, a brass bar handle on posts along its top rail.
# Over each door a round thermometer in a brass bezel and a steam valve. The chamber starts behind the front wall
# (its sides were in the mouths' own planes, which flickered brick through firebrick). Loaves and croissants baking,
# full size (sealed: the glass and the oven are one box to bump into). A soapstone hearth slab for its top, a stone
# plinth along its foot.
static func _oven(k: Dictionary) -> void:
	var iron := _s(k, "iron")
	var brass := _s(k, "brass")
	var glass := _s(k, "glass")
	var cham := _s(k, "chamber")
	var atlas := _t(k, "atlas")
	var warm := _s(k, "food_warm")
	var steel := _s(k, "steel")
	var z: float = OVEN[2]
	var zw := z - 0.3   # (the front wall's back face)
	var deep := 0.78
	var black := Color(0.13, 0.13, 0.14)
	var gold := Color(0.86, 0.68, 0.3)
	for i in MOUTHS.size():
		var cx: float = MOUTHS[i]
		var hw: float = MOUTH[0] * 0.5
		var yb: float = MOUTH[1]
		var yt: float = MOUTH[2]
		var zb := zw - deep
		# the chamber: firebrick all round, glowing from the hearth (its faces look in)
		var c0 := Vector3(cx - hw, yb, zb)
		var c1 := Vector3(cx + hw, yt, zw)
		P.grp(cham)
		CP._quad(cham, Vector3(c0.x, c0.y, c0.z), Vector3(c1.x, c0.y, c0.z), Vector3(c1.x, c1.y, c0.z), Vector3(c0.x, c1.y, c0.z), Color(1, 1, 1, 0.6), Vector3.BACK)
		P.grp(cham)
		CP._quad(cham, Vector3(c0.x, c0.y, c0.z), Vector3(c1.x, c0.y, c0.z), Vector3(c1.x, c0.y, c1.z), Vector3(c0.x, c0.y, c1.z), Color(1, 1, 1, 1.0), Vector3.UP)
		P.grp(cham)
		CP._quad(cham, Vector3(c0.x, c1.y, c0.z), Vector3(c1.x, c1.y, c0.z), Vector3(c1.x, c1.y, c1.z), Vector3(c0.x, c1.y, c1.z), Color(1, 1, 1, 0.3), Vector3.DOWN)
		for sx: float in [-1.0, 1.0]:
			var x := cx + sx * hw
			P.grp(cham)
			CP._quad(cham, Vector3(x, c0.y, c0.z), Vector3(x, c1.y, c0.z), Vector3(x, c1.y, c1.z), Vector3(x, c0.y, c1.z), Color(1, 1, 1, 0.5), Vector3(-sx, 0, 0))
		P.grp0(cham)
		# what is baking: two big scored loaves at the front, a tray of croissants behind them
		for j in 2:
			BG.loaf(warm, Transform3D(Basis(Vector3.UP, 0.15 * (j * 2 - 1) + i * 0.4), Vector3(cx - 0.26 + j * 0.52, yb + 0.002, zw - 0.2)), j + i * 3, 0.5)
		BG.sheet_pan(steel, Vector3(cx, yb + 0.002, zb + 0.22), Vector2(0.92, 0.36), 0.0)
		for j in 3:
			BG.croissant(warm, Transform3D(Basis(Vector3.UP, 0.3 * j - 0.3).scaled(Vector3.ONE * 1.7), Vector3(cx - 0.29 + j * 0.29, yb + 0.006, zb + 0.22)))
		# the face plate: four cast bars meeting square round the mouth, a rivet at each corner
		var m := 0.1
		var pz := z + 0.012
		for e: Array in [[Vector3(cx, yt + m * 0.5, pz), Vector3(MOUTH[0] + 2.0 * m, m, 0.024)], [Vector3(cx, yb - m * 0.5, pz), Vector3(MOUTH[0] + 2.0 * m, m, 0.024)],
				[Vector3(cx - hw - m * 0.5, (yb + yt) * 0.5, pz), Vector3(m, yt - yb, 0.024)], [Vector3(cx + hw + m * 0.5, (yb + yt) * 0.5, pz), Vector3(m, yt - yb, 0.024)]]:
			P.hbox(iron, e[0], e[1], black)
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				BG._egg(iron, Transform3D.IDENTITY, Vector3(cx + sx * (hw + m * 0.5), (yb + yt) * 0.5 + sy * ((yt - yb) * 0.5 + m * 0.5), pz + 0.012), Vector3(0.012, 0.012, 0.006), Color(0.2, 0.2, 0.21), 2, 8)
		# the door, lying on the plate: rails and stiles round its window, the glass in it, a bead round the glass
		var dw: float = MOUTH[0] + 0.08
		var dh := yt - yb + 0.08
		var dz := pz + 0.012 + 0.02
		var dy0 := yb - 0.04
		var top_r := 0.16
		var bot_r := 0.1
		var side_r := 0.1
		var wy0 := dy0 + bot_r
		var wy1 := dy0 + dh - top_r
		var wx := dw * 0.5 - side_r
		for e: Array in [[Vector3(cx, dy0 + dh - top_r * 0.5, dz), Vector3(dw, top_r, 0.04)], [Vector3(cx, dy0 + bot_r * 0.5, dz), Vector3(dw, bot_r, 0.04)],
				[Vector3(cx - wx - side_r * 0.5, (wy0 + wy1) * 0.5, dz), Vector3(side_r, wy1 - wy0, 0.04)], [Vector3(cx + wx + side_r * 0.5, (wy0 + wy1) * 0.5, dz), Vector3(side_r, wy1 - wy0, 0.04)]]:
			P.hbox(steel, e[0], e[1], Color(0.3, 0.31, 0.33))
		P.grp(glass)
		CP._quad(glass, Vector3(cx - wx, wy0, dz), Vector3(cx + wx, wy0, dz), Vector3(cx + wx, wy1, dz), Vector3(cx - wx, wy1, dz), Color.WHITE, Vector3.BACK)
		P.grp0(glass)
		# (a bead of four square bars: as one tube bent round the corners its ends folded into each other, Dec 9 sweep)
		for e: Array in [[Vector3(cx, wy0, dz + 0.02), Vector3(wx * 2.0 + 0.016, 0.016, 0.016)], [Vector3(cx, wy1, dz + 0.02), Vector3(wx * 2.0 + 0.016, 0.016, 0.016)],
				[Vector3(cx - wx, (wy0 + wy1) * 0.5, dz + 0.019), Vector3(0.016, wy1 - wy0 - 0.016, 0.014)], [Vector3(cx + wx, (wy0 + wy1) * 0.5, dz + 0.019), Vector3(0.016, wy1 - wy0 - 0.016, 0.014)]]:
			P.hbox(steel, e[0], e[1], Color(0.22, 0.23, 0.25))
		P.bar_handle(brass, Vector3(cx - 0.4, dy0 + dh - top_r * 0.5, dz + 0.02), Vector3(cx + 0.4, dy0 + dh - top_r * 0.5, dz + 0.02), Vector3.BACK, 0.06, 0.015, gold)
		# its hinges along the foot: two barrels on the plate's bottom bar
		for sx: float in [-0.38, 0.38]:
			P.into(iron, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(cx + sx, dy0 + 0.01, dz)), func(t: SurfaceTool) -> void:
				P.lathe(t, [[0.0, -0.07, black], [0.02, -0.07], [0.02, 0.07], [0.0, 0.07]], Vector3.ZERO, 10))
		# the thermometer: a brass bezel round a round dial (only the round face of the atlas's dial), a steam valve
		var dial := Vector3(cx, yt + m + 0.14, z + 0.01)
		P.into(brass, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), dial), func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.1, -0.03, gold], [0.105, -0.01], [0.1, 0.012], [0.085, 0.016], [0.085, 0.006]], Vector3.ZERO, 24))
		_disc(atlas, dial + Vector3(0, 0, 0.012), 0.085, Rect2(516, 484, 248, 248), 24)
		P.knob(brass, Vector3(cx + 0.3, yt + m + 0.14, z + 0.01), Vector3.BACK, 0.03, gold)
		P.tube(brass, [Vector3(cx + 0.3, yt + m + 0.14, z + 0.05), Vector3(cx + 0.3, yt + m + 0.05, z + 0.08)], 0.008, gold, 6, 2)   # (its root in the knob)
	# the maker's plate between the dials
	var py: float = MOUTH[2] + 0.1 + 0.14
	_pic(atlas, Vector3(2.5, py, z + 0.02), Vector3(0.24, 0, 0), Vector3(0, 0.115, 0), Vector3.BACK, Rect2(768, 612, 256, 122))
	BG._box(iron, Transform3D.IDENTITY, Vector3(2.5, py, z + 0.008), Vector3(0.52, 0.27, 0.02), Color(0.14, 0.14, 0.15), Color(0.16, 0.16, 0.17), true)
	# the hearth slab on top and the plinth along the foot (soapstone)
	var slab := _s(k, "slab")
	var sc := Color(0.62, 0.62, 0.63)
	P.hbox(slab, Vector3((OVEN[0] + OVEN[1]) * 0.5, OVEN[3] + 0.04, (-D * 0.5 + T + OVEN[2] + 0.1) * 0.5), Vector3(OVEN[1] - OVEN[0] + 0.14, 0.12, OVEN[2] + 0.1 + D * 0.5 - T), sc)
	P.hbox(slab, Vector3((OVEN[0] + OVEN[1]) * 0.5, OVEN[3] + 0.115, (-D * 0.5 + T + OVEN[2] + 0.06) * 0.5), Vector3(OVEN[1] - OVEN[0] + 0.06, 0.03, OVEN[2] + 0.06 + D * 0.5 - T), sc.lightened(0.05))
	P.hbox(slab, Vector3((OVEN[0] + OVEN[1]) * 0.5, (FLOOR + 0.5) * 0.5, OVEN[2] + 0.06), Vector3(OVEN[1] - OVEN[0] + 0.08, 0.5 - FLOOR, 0.12), sc)
	P.hbox(slab, Vector3((OVEN[0] + OVEN[1]) * 0.5, 0.515, OVEN[2] + 0.08), Vector3(OVEN[1] - OVEN[0] + 0.1, 0.03, 0.16), sc.lightened(0.05))
	for sx: float in [OVEN[0], OVEN[1]]:   # (and down the sides at the foot)
		P.hbox(slab, Vector3(sx, (FLOOR + 0.5) * 0.5, (-D * 0.5 + T + OVEN[2]) * 0.5), Vector3(0.1, 0.5 - FLOOR, OVEN[2] + D * 0.5 - T), sc)


# A round picture: the circle inscribed in an atlas rect on a disc of radius r round c, facing +z.
static func _disc(st: SurfaceTool, c: Vector3, r: float, px: Rect2, segs: int) -> void:
	var uc := (px.position + px.size * 0.5) / 1024.0
	var ur := px.size * 0.5 / 1024.0
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		_tt(st, c, c + Vector3(cos(a0), sin(a0), 0) * r, c + Vector3(cos(a1), sin(a1), 0) * r, uc, uc + Vector2(cos(a0) * ur.x, -sin(a0) * ur.y),
				uc + Vector2(cos(a1) * ur.x, -sin(a1) * ur.y), Color.WHITE, Vector3.BACK)


# The peels (Ted, Dec 6: the "broom-ish thing" by the ovens "needs a strong look"): a rack on the oven's side with
# a big wooden peel and a steel one hanging from it, each with a stout ash handle, a ferrule and rivets.
static func _peels(k: Dictionary) -> void:
	var wood := _s(k, "wood")
	var steel := _s(k, "steel")
	var x: float = OVEN[0] - 0.025
	BG._box(wood, Transform3D.IDENTITY, Vector3(x - 0.005, 2.02, -5.1), Vector3(0.03, 0.14, 1.15), Color(0.55, 0.36, 0.2), Color(0.6, 0.4, 0.22), true)
	for z: float in [-5.4, -4.82]:
		P.tube(wood, [Vector3(x - 0.02, 2.0, z), Vector3(x - 0.09, 2.03, z)], 0.014, Color(0.5, 0.32, 0.18), 8, 0)   # (its own darker end cap below)
		K.tube_caps(wood, [Vector3(x - 0.02, 2.0, z), Vector3(x - 0.09, 2.03, z)], 0.014, Color(0.45, 0.29, 0.16), 8, 2)   # (its end: open, Dec 9 sweep)
	BG.peel(wood, steel, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x - 0.06, 2.0, -5.4)), false)
	BG.peel(wood, steel, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x - 0.06, 2.0, -4.82)), true)


# The kitchen's equipment (Quirky, Dec 7; bakery_kitchen.gd), where KIT's boxes are: two refrigerators, the
# proofing cabinet, the range under its hood, a bare steel prep table, the spiral mixer by the one-door refrigerator,
# the ingredient bins with a small tub on each, two rolling racks of sheet pans by the oven, the three-bowl sink under
# the window, the hand sink, the pot rack over the island, floor drains, two bare shelves.
static func _kit(k: Dictionary) -> void:
	var hw := W * 0.5
	var steel := _s(k, "steel")
	var back := -D * 0.5 + T + 0.03
	K._place(k, K.xf_at(Vector3(-5.55, FLOOR, back + 0.4), Vector3.BACK), ["steel", "iron", "chrome", "led_blue"], func(kk: Dictionary) -> void: K.fridge(kk, 1.3, 2))
	K._place(k, K.xf_at(Vector3(-5.82, FLOOR, -0.51), Vector3.FORWARD), ["steel", "iron", "chrome", "led_blue"], func(kk: Dictionary) -> void: K.fridge(kk, 0.75, 1))
	K._place(k, K.xf_at(Vector3(-2.65, FLOOR, back + 0.38), Vector3.BACK), ["steel", "iron", "chrome", "glass", "food", "led_red", "led_green", "led_amber"], func(kk: Dictionary) -> void: K.proofer(kk))
	K._place(k, K.xf_at(Vector3(-1.25, FLOOR, back + 0.4), Vector3.BACK), ["steel", "iron", "chrome"], func(kk: Dictionary) -> void: K.range_(kk))
	var hood_y := FLOOR + 1.95
	K._place(k, K.xf_at(Vector3(-1.25, hood_y, back + 0.5), Vector3.BACK), ["steel", "iron"], func(kk: Dictionary) -> void: K.hood(kk, H - 0.29 - hood_y - 0.48))
	BG.bench(steel, Vector3(-0.17, FLOOR, -5.38), Vector3(0.84, 0.9, 0.68))
	# (Ted, Dec 7: the mixer next to the one-door refrigerator, across the kitchen from the two-door one)
	K._place(k, K.xf_at(Vector3(-4.93, FLOOR, -0.6 + 0.01), Vector3.FORWARD), ["steel", "enamel", "chrome"], func(kk: Dictionary) -> void: K.mixer(kk))
	for i in BINS.size():
		var bz: float = BINS[i][1]
		K._place(k, K.xf_at(Vector3(-5.86, FLOOR, bz), Vector3.RIGHT), ["paint", "glass"], func(kk: Dictionary) -> void: K.bin(kk))
		K._place(k, K.xf_at(Vector3(-6.04, FLOOR + 0.778, bz), Vector3.RIGHT), ["paint"], func(kk: Dictionary) -> void: K.tub(kk, TUBS[i][1]))
	for e: Array in [[5.0, [2, 6, 10, 15]], [5.72, [1, 4, 9, 13, 17]]]:
		K._place(k, K.xf_at(Vector3(float(e[0]), FLOOR, -5.39), Vector3.BACK), ["steel"], func(kk: Dictionary) -> void: K.rolling_rack(kk, e[1]))
	K._place(k, K.xf_at(Vector3(5.894, FLOOR, -3.2), Vector3.LEFT), ["polished"], func(kk: Dictionary) -> void: K.sink(kk, 2.5, 0.86))   # (Dec 16: 4 cm lower, so the bigger x1.1 demon still fits out of the window over it crouched)
	K._place(k, K.xf_at(Vector3(-1.95, FLOOR, -0.102), Vector3.FORWARD), ["polished"], func(kk: Dictionary) -> void: K.hand_sink(kk))
	K._place(k, Transform3D(Basis(), Vector3(-0.6, 2.25, -2.4)), ["steel"], func(kk: Dictionary) -> void: K.pot_rack(kk, 2.6, H - 0.29 - 2.25))
	for at: Vector3 in DRAINS:
		K._place(k, Transform3D(Basis(), at + Vector3(0, 0.001 - DIP, 0)), ["steel", "iron"], func(kk: Dictionary) -> void: K.drain(kk))
	# two bare shelves on the right wall by the partition, on brackets
	var wood := _s(k, "wood")
	for y: float in SHELVES:
		BG._box(wood, Transform3D.IDENTITY, Vector3(hw - T - 0.19, y - 0.02, -1.0), Vector3(0.36, 0.035, 1.0), Color(0.6, 0.4, 0.24), Color(0.64, 0.44, 0.26), true)
		for z: float in [-1.35, -0.65]:
			BG._box(_s(k, "chrome"), Transform3D.IDENTITY, Vector3(hw - T - 0.06, y - 0.1, z), Vector3(0.08, 0.14, 0.03), Color(0.75, 0.76, 0.78), Color(0.75, 0.76, 0.78), true)


# The kitchen's smaller fittings on its walls (Ted, Dec 7: the soap and towel dispensers' looks; detail on the
# blank wall to the left of the arch, seen from the kitchen; more kitchen detail): by the hand sink, the soap and
# towel dispensers with printed faces and a hand-washing sign; on the partition between the arch and the window, a
# fire extinguisher on its bracket under its sign, a rail of hanging utensils, a roll of baking parchment with its
# cutter, an order rail with tickets, a clock; on the left wall where the mixer stood, a peg rail with two aprons
# and the refrigerators' temperature log. The printed parts are the atlas's (tools/make_bakery_atlas_extras.py).
const ATLAS_SOAP := Rect2(0, 770, 150, 250)
const ATLAS_TOWEL := Rect2(160, 770, 230, 250)
const ATLAS_CLOCK := Rect2(400, 770, 250, 250)
const ATLAS_WASH := Rect2(288, 512, 192, 248)
const ATLAS_TICKET := Rect2(660, 770, 80, 120)
const ATLAS_TEMPS := Rect2(660, 892, 100, 130)
const ATLAS_FIRE := Rect2(770, 892, 120, 60)


static func _wall_things(k: Dictionary) -> void:
	var pl := _s(k, "plastic")
	var atlas := _t(k, "atlas")
	var steel := _s(k, "steel")
	var chrome := _s(k, "chrome")
	var white := Color(0.97, 0.97, 0.96)
	var zw := -0.1   # (the partition's kitchen face)
	var out := Vector3.FORWARD
	var right := Vector3.LEFT   # (seen from the kitchen, looking at the partition)
	# the soap dispenser beside the hand sink's spout: a moulded case, its face, the push plate, the nozzle
	var sx := -1.59
	var sy := 1.31
	P.sb(pl, Vector3(sx, sy, zw - 0.05), Vector3(0.126, 0.2, 0.1), 0.012, white, Basis(), 2)
	_pic(atlas, Vector3(sx, sy, zw - 0.1015), right * 0.051, Vector3.UP * 0.088, out, ATLAS_SOAP)
	P.sb(pl, Vector3(sx, 1.2565, zw - 0.108), Vector3(0.072, 0.045, 0.014), 0.005, Color(0.62, 0.64, 0.68), Basis(), 2)
	P.tube(chrome, [Vector3(sx, sy - 0.1, zw - 0.065), Vector3(sx, sy - 0.115, zw - 0.068)], 0.006, Color(0.7, 0.71, 0.73), 6, 2)   # (its root on the case's underside)
	# the towel dispenser the other side: its case, its face, the slot under it and a towel showing
	var tx := -2.45
	var ty := 1.45
	P.sb(pl, Vector3(tx, ty, zw - 0.07), Vector3(0.3, 0.33, 0.14), 0.015, white, Basis(), 2)
	_pic(atlas, Vector3(tx, ty, zw - 0.1415), right * 0.135, Vector3.UP * 0.15, out, ATLAS_TOWEL)
	P.hbox(pl, Vector3(tx, ty - 0.166, zw - 0.09), Vector3(0.22, 0.003, 0.03), Color(0.2, 0.2, 0.22))
	P.hbox(pl, Vector3(tx, ty - 0.2, zw - 0.103), Vector3(0.17, 0.07, 0.003), Color(0.98, 0.97, 0.93), Basis(Vector3.RIGHT, -0.18))
	# the hand-washing sign over the hand sink
	P.hbox(pl, Vector3(-1.95, 1.62, zw - 0.002), Vector3(0.206, 0.262, 0.004), white)
	_pic(atlas, Vector3(-1.95, 1.62, zw - 0.0045), right * 0.1, Vector3.UP * 0.129, out, ATLAS_WASH)
	# the fire extinguisher on its bracket, its sign over it
	var en := _s(k, "enamel")
	var ex := Vector3(1.95, 0.6, zw - 0.092)
	P.hbox(steel, Vector3(1.95, 1.0, zw - 0.005), Vector3(0.06, 0.14, 0.01), Color(0.3, 0.3, 0.32))
	P.tube(steel, [Vector3(1.95, 0.96, zw - 0.01), Vector3(1.95, 0.96, zw - 0.03), Vector3(1.95, 0.99, zw - 0.035)], 0.006, Color(0.3, 0.3, 0.32), 5, 2)   # (its root in the wall)
	P.lathe(en, [[0.0, 0.0, Color(0.72, 0.06, 0.06)], [0.07, 0.004], [0.077, 0.03], [0.077, 0.4], [0.068, 0.45], [0.03, 0.47], [0.0, 0.472]], ex, 14)
	P.lathe(chrome, [[0.0, 0.47, CHROME_C], [0.022, 0.47], [0.022, 0.53], [0.016, 0.55], [0.0, 0.55]], ex, 8)
	P.hbox(en, ex + Vector3(0, 0.565, 0.03), Vector3(0.025, 0.012, 0.12), Color(0.1, 0.1, 0.11), Basis(Vector3.RIGHT, -0.25))
	P.hbox(en, ex + Vector3(0, 0.535, 0.035), Vector3(0.022, 0.01, 0.1), Color(0.1, 0.1, 0.11))
	P.tube(_s(k, "rubber"), [ex + Vector3(0.02, 0.5, -0.01), ex + Vector3(0.09, 0.47, -0.02), ex + Vector3(0.095, 0.3, -0.01), ex + Vector3(0.078, 0.18, -0.03)], 0.009, Color(0.08, 0.08, 0.09), 6, 0)   # (capped below)
	K.tube_caps(_s(k, "rubber"), [ex + Vector3(0.02, 0.5, -0.01), ex + Vector3(0.09, 0.47, -0.02), ex + Vector3(0.095, 0.3, -0.01), ex + Vector3(0.078, 0.18, -0.03)], 0.009, Color(0.08, 0.08, 0.09), 6)
	# its instructions label, wrapped round the tank (Ted, Dec 9: a flat card stood off the tank's front), a line of
	# pictograms across it
	for e: Array in [[0.185, 0.238, Color(0.96, 0.94, 0.88)], [0.238, 0.256, Color(0.2, 0.2, 0.22)], [0.256, 0.315, Color(0.96, 0.94, 0.88)]]:
		P.grp(en)
		for i in 3:   # (on the tank's own facets, 1.5 mm proud of them: it has 14 sides, -z is the middle of one)
			var a0 := TAU * (i - 5) / 14.0
			var a1 := TAU * (i - 4) / 14.0
			var am := (a0 + a1) * 0.5
			var r := 0.0786
			CP._quad(en, ex + Vector3(cos(a0) * r, e[0], sin(a0) * r), ex + Vector3(cos(a1) * r, e[0], sin(a1) * r), ex + Vector3(cos(a1) * r, e[1], sin(a1) * r),
					ex + Vector3(cos(a0) * r, e[1], sin(a0) * r), e[2], Vector3(cos(am), 0, sin(am)))
	P.grp0(en)
	P.hbox(pl, Vector3(1.95, 1.4, zw - 0.002), Vector3(0.204, 0.104, 0.004), Color(0.75, 0.1, 0.12))
	_pic(atlas, Vector3(1.95, 1.4, zw - 0.0045), right * 0.1, Vector3.UP * 0.05, out, ATLAS_FIRE)
	# the utensil rail (Ted, Dec 9: the utensils went into the wall and were lost against its paint): a walnut board
	# on the wall, a rod held off it on two brackets, and on S-hooks a balloon whisk, a ladle, a turner, a bench
	# scraper, a sieve and a silicone spatula, steel heads against the dark wood, black and red handles against the
	# paint. Everything hangs clear of the board (the whisk's widest wires 1 cm off it).
	var wood := _s(k, "wood")
	var ry := 1.74
	var rz := zw - 0.075
	var x0 := 2.21
	var x1 := 3.13
	var walnut := Color(0.27, 0.16, 0.1)
	var grip := Color(0.09, 0.09, 0.1)
	P.hbox(wood, Vector3((x0 + x1) * 0.5, 1.575, zw - 0.0105), Vector3(x1 - x0 + 0.12, 0.54, 0.017), walnut)
	for x: float in [x0 + 0.02, x1 - 0.02]:
		P.hbox(steel, Vector3(x, ry, zw - 0.0475), Vector3(0.022, 0.04, 0.055), SS_C)
	BG._tube(steel, [Vector3(x0, ry, rz), Vector3(x1, ry, rz)], 0.008, SS_C, 8)
	var tools := [2.31, 2.46, 2.61, 2.76, 2.92, 3.05]
	for i in tools.size():
		var x: float = tools[i]
		# (Ted, Dec 10: hung things rest on what holds them) the hook's flat top lies on the rod (its 2.5 mm wire's
		# underside on the 8 mm rod's top), its tip curls down behind, and its leg drops clear in front of the rod
		var hk := [Vector3(x, ry - 0.0046, rz + 0.0108), Vector3(x, ry + 0.0105, rz + 0.0088), Vector3(x, ry + 0.0105, rz - 0.0088),
				Vector3(x, ry + 0.0017, rz - 0.0125), Vector3(x, ry - 0.045, rz)]
		P.tube(steel, hk, 0.0025, SS_C, 3, 1)   # (its leg ends in the handle)
		var top := Vector3(x, ry - 0.045, rz)
		match i:
			0:   # the whisk: a black handle, four loops of wire crossing at the bottom in a balloon
				BG._tube(pl, [top, top + Vector3(0, -0.13, 0)], 0.011, grip, 8)
				var foot := top + Vector3(0, -0.13, 0)
				for w in 4:
					var d := Vector3(cos(PI * w / 4.0), 0, sin(PI * w / 4.0))
					var wire := []
					for q in 11:
						var f := q / 5.0 if q <= 5 else (10 - q) / 5.0
						var sd := d if q <= 5 else -d
						wire.append(foot + Vector3(0, -f * 0.19, 0) + sd * (0.008 * (1.0 - f) + 0.037 * sin(PI * pow(f, 1.6))))
					P.tube(steel, wire, 0.0016, SS_C, 3, 0)   # (both ends in the handle's foot)
			1:   # the ladle: a long handle with a black grip, its bowl
				P.tube(steel, [top, top + Vector3(0, -0.24, 0.006)], 0.006, SS_C, 5, 1)   # (its foot in the bowl's rim)
				BG._tube(pl, [top + Vector3(0, -0.012, 0), top + Vector3(0, -0.1, 0.002)], 0.0085, grip, 6)
				P.lathe(steel, [[0.0, -0.045, SS_C], [0.03, -0.04], [0.045, -0.015], [0.047, 0.0], [0.04, 0.0], [0.0, -0.035]], top + Vector3(0, -0.24, -0.04), 10)
			2:   # the turner: a black handle, a slotted blade
				BG._tube(pl, [top, top + Vector3(0, -0.12, 0)], 0.01, grip, 6)
				P.tube(steel, [top + Vector3(0, -0.12, 0), top + Vector3(0, -0.17, 0)], 0.004, SS_C, 4, 0)   # (handle to blade)
				P.hbox(steel, top + Vector3(0, -0.22, -0.004), Vector3(0.075, 0.1, 0.003), SS_C)
				for slot: float in [-0.018, 0.0, 0.018]:   # (its slots)
					P.hbox(pl, top + Vector3(slot, -0.215, -0.0062), Vector3(0.006, 0.06, 0.001), grip)
			3:   # the bench scraper: a steel blade under a rolled beech grip
				BG._tube(wood, [top + Vector3(-0.07, -0.012, 0), top + Vector3(0.07, -0.012, 0)], 0.012, Color(0.8, 0.62, 0.4), 8)
				P.hbox(steel, top + Vector3(0, -0.07, 0), Vector3(0.15, 0.1, 0.002), SS_C)
			4:   # the sieve: a black handle down to its ring, the mesh bowl bulging out into the room
				BG._tube(pl, [top, top + Vector3(0, -0.105, 0)], 0.006, grip, 6)
				var sc := top + Vector3(0, -0.18, -0.004)
				var ring := []
				for q in 13:
					ring.append(sc + Vector3(cos(TAU * q / 12.0), sin(TAU * q / 12.0), 0) * 0.075)
				P.tube(steel, ring, 0.005, SS_C, 4)
				P.into(steel, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), sc), func(t: SurfaceTool) -> void:
					P.lathe(t, [[0.074, 0.0, Color(0.6, 0.61, 0.63)], [0.05, 0.022], [0.0, 0.032]], Vector3.ZERO, 12))
			5:   # the silicone spatula: a white handle, a red head
				BG._tube(pl, [top, top + Vector3(0, -0.2, 0)], 0.007, white, 6)
				P.sb(pl, top + Vector3(0, -0.24, 0), Vector3(0.05, 0.075, 0.008), 0.003, Color(0.85, 0.15, 0.2), Basis(), 2)
	# the parchment roll: two brackets, the roll, a cutter bar and a sheet pulled over it
	var py := 1.18
	for x: float in [2.53, 3.03]:
		P.hbox(steel, Vector3(x, py, zw - 0.065), Vector3(0.01, 0.12, 0.13), SS_C)
	P.tube(_s(k, "paint"), [Vector3(2.533, py, zw - 0.075), Vector3(3.027, py, zw - 0.075)], 0.052, Color(0.96, 0.94, 0.88), 14, 0)   # (into both brackets)
	P.hbox(steel, Vector3(2.78, py - 0.06, zw - 0.135), Vector3(0.5, 0.014, 0.022), SS_C)
	P.hbox(_s(k, "paint"), Vector3(2.78, py - 0.03, zw - 0.127), Vector3(0.46, 0.058, 0.002), Color(0.97, 0.95, 0.9), Basis(Vector3.RIGHT, 0.2))
	# the order rail and its tickets, the clock over everything
	P.hbox(chrome, Vector3(2.65, 2.12, zw - 0.0125), Vector3(1.0, 0.03, 0.025), CHROME_C)
	for i in 3:
		var at := Vector3(2.4 + i * 0.25, 2.045 - 0.004 * (i % 2), zw - 0.0255)
		_pic(atlas, at, (right.rotated(out, 0.03 * (i - 1))) * 0.04, Vector3.UP.rotated(out, 0.03 * (i - 1)) * 0.06, out,
				Rect2(ATLAS_TICKET.position + Vector2(80 * i, 0), ATLAS_TICKET.size))
	var cc := Vector3(2.65, 2.85, zw)
	P.into(_s(k, "paint"), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), cc), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.17, 0.0, Color(0.16, 0.16, 0.18)], [0.172, 0.03], [0.165, 0.045], [0.152, 0.04], [0.152, 0.014]], Vector3.ZERO, 20))
	_disc_on(atlas, cc + Vector3(0, 0, -0.014), 0.152, ATLAS_CLOCK, 24, right, Vector3.UP, out)
	# on the left wall where the mixer stood: a peg rail, two aprons on it, the temperature log on a clipboard. (Ted,
	# Dec 9: the aprons were flat boards and the pegs open tubes from the front.) Turned brass pegs; the aprons are
	# draped cloth (_apron): folds that deepen to the hem, a frilled hem, a sewn-on pocket, the neck strap over the
	# peg, the waist ties hanging, both dusted with flour (the "apron" shader) and a floury handprint each.
	var xw := -W * 0.5 + T + 0.026   # (the plaster's face: a looks-only shell is 2 cm thicker)
	P.hbox(wood, Vector3(xw + 0.011, 1.86, -4.25), Vector3(0.022, 0.07, 1.0), Color(0.86, 0.82, 0.74))
	for z: float in [-4.62, -4.25, -3.88]:
		P.into(_s(k, "brass"), Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(xw + 0.02, 1.86, z)), func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.0085, 0.0, Color(0.86, 0.68, 0.3)], [0.0072, 0.036], [0.0115, 0.05], [0.0105, 0.058], [0.0, 0.062]], Vector3.ZERO, 6))
	var ap := _t(k, "apron")
	var FinB = load("res://scripts/finish_banners.gd")
	FinB.apron(ap, Vector3(xw, 1.86, -4.62), Color(0.17, 0.23, 0.4), Color(0.93, 0.55, 0.66), 1, 1, 0.4)    # a baker's navy butcher stripe, pink frill
	FinB.apron(ap, Vector3(xw, 1.86, -3.88), Color(0.93, 0.55, 0.66), Color(0.97, 0.95, 0.9), 2, 2, 2.1)    # pink gingham, cream frill
	var cb := Vector3(xw + 0.006, 1.6, -4.25)
	P.hbox(wood, cb, Vector3(0.006, 0.31, 0.23), Color(0.55, 0.36, 0.2))
	P.hbox(chrome, cb + Vector3(0.006, 0.135, 0), Vector3(0.012, 0.03, 0.09), CHROME_C)
	_pic(atlas, cb + Vector3(0.0035, -0.01, 0), Vector3.FORWARD * 0.09, Vector3.UP * 0.117, Vector3.RIGHT, ATLAS_TEMPS)



# A baker's apron hung by its neck strap from a peg on the wall left of the kitchen (Ted, Dec 9: "ruffle them up a
# little, and give them a little more floury flavor. Bri would not stand for such basic aprons!"). peg: where the
# peg leaves the wall (the wall faces +x); col the cloth, trim the frill, pocket and ties; pattern 1 butcher stripe,
# 2 gingham (the "apron" shader); hand 1 or 2: which floury handprint; ph varies the folds. Cloth is one sheet
# (drawn both sides) with a turned hem along its edges. UV is the apron's own metres (across, down from the peg),
# UV2 (pattern, handprint), COLOR.a how much flour settled there.
const APRON_ROWS := [-0.07, -0.19, -0.3, -0.335, -0.37, -0.45, -0.53, -0.61, -0.69, -0.77, -0.85, -0.93]
const APRON_COLS := 8


static func _apron_half(yl: float) -> float:
	if yl > -0.3:
		return lerpf(0.06, 0.075, (-0.07 - yl) / 0.23)
	var s := clampf((-0.3 - yl) / 0.07, 0.0, 1.0)
	return lerpf(0.075, 0.163, s * s * (3.0 - 2.0 * s)) + 0.012 * clampf((-0.37 - yl) / 0.56, 0.0, 1.0)


# How far the cloth stands off the wall at (across, down): folds deepening from the waist to the hem, a bunch where
# the waist ties gather, soft drag lines in the bib from the strap.
static func _apron_out(xl: float, yl: float, ph: float) -> float:
	var t := clampf((-0.37 - yl) / 0.56, 0.0, 1.0)
	var b := clampf((yl + 0.37) / 0.3, 0.0, 1.0)
	var u := xl / 0.17
	var fold := 0.5 + 0.5 * sin(u * 6.3 + ph + t * 0.9)
	var bunch := exp(-pow((yl + 0.41) / 0.07, 2.0))
	var s := clampf((-0.66 - yl) / 0.18, 0.0, 1.0)
	var rail := 0.03 * s * s * (3.0 - 2.0 * s)   # (out over the chair rail, 3 cm proud of the plaster at 1.01 m, and the wainscot under it)
	var pocket := clampf((0.16 - absf(xl)) / 0.03, 0.0, 1.0) * clampf((-0.42 - yl) / 0.03, 0.0, 1.0) * clampf((yl + 0.72) / 0.03, 0.0, 1.0)   # (sewn flat under the pocket)
	return 0.005 + rail + (0.006 + 0.042 * t) * fold * (1.0 - b) * (1.0 - 0.8 * pocket) + 0.013 * bunch * (1.0 - absf(u) * 0.6) + 0.008 * b * (0.5 + 0.5 * sin(u * 6.5 + yl * 11.0 + ph))


static func _apron_at(peg: Vector3, xl: float, yl: float, ph: float, lift := 0.0) -> Vector3:
	var t := clampf((-0.37 - yl) / 0.56, 0.0, 1.0)
	var hem := 0.018 * t * t * sin(xl / 0.17 * 6.3 + ph + t * 0.9)   # (the hem rides up and down with the folds)
	return peg + Vector3(_apron_out(xl, yl, ph) + lift, yl + hem, xl)


static func _apron_v(st: SurfaceTool, p: Vector3, uv: Vector2, uv2: Vector2, col: Color) -> void:
	st.set_color(col)
	st.set_uv(uv)
	st.set_uv2(uv2)
	st.add_vertex(p)


# A quad (a, b, c, d round its edge) facing `out`, its corners' uv and flour.
static func _apron_q(st: SurfaceTool, v: Array, uv2: Vector2, out: Vector3) -> void:
	var a: Array = v[0]
	var b: Array = v[1]
	var c: Array = v[2]
	var d: Array = v[3]
	for tri: Array in [[a, b, c], [a, c, d]]:
		var p0: Array = tri[0]
		var p1: Array = tri[1]
		var p2: Array = tri[2]
		if ((p1[0] as Vector3) - (p0[0] as Vector3)).cross((p2[0] as Vector3) - (p0[0] as Vector3)).dot(out) > 0.0:
			var sw := p1
			p1 = p2
			p2 = sw
		for e: Array in [p0, p1, p2]:
			_apron_v(st, e[0], e[1], uv2, e[2])


static func _apron(st: SurfaceTool, peg: Vector3, col: Color, trim: Color, pattern: int, hand: int, ph: float) -> void:
	var uv2 := Vector2(pattern, hand)
	var plain := Vector2(0, 0)
	var flour := func(xl: float, yl: float) -> float:   # (most where she leans on the bench, on the folds' crests)
		return clampf(0.3 + 0.6 * exp(-pow((yl + 0.6) / 0.17, 2.0)) * (1.0 - 0.5 * absf(xl) / 0.17) + 0.15 * (_apron_out(xl, yl, ph) - 0.02) / 0.03, 0.15, 1.0)
	var vert := func(i: int, j: int) -> Array:
		var yl: float = APRON_ROWS[i]
		var xl := _apron_half(yl) * (2.0 * j / APRON_COLS - 1.0)
		return [_apron_at(peg, xl, yl, ph), Vector2(xl, -yl), _f(col, flour.call(xl, yl))]
	# the sheet
	st.set_smooth_group(0)
	for i in APRON_ROWS.size() - 1:
		for j in APRON_COLS:
			_apron_q(st, [vert.call(i, j), vert.call(i, j + 1), vert.call(i + 1, j + 1), vert.call(i + 1, j)], uv2, Vector3.RIGHT)
	# its turned hem down both sides and across the top: a 5 mm edge back toward the wall
	st.set_smooth_group(-1)
	var hem := func(v: Array) -> Array: return [(v[0] as Vector3) + Vector3(-0.005, 0, 0), v[1], v[2]]
	for sj: int in [0, APRON_COLS]:
		var side := Vector3(0, 0, -1.0 if sj == 0 else 1.0)
		for i in APRON_ROWS.size() - 1:
			var a: Array = vert.call(i, sj)
			var b: Array = vert.call(i + 1, sj)
			_apron_q(st, [a, b, hem.call(b), hem.call(a)], uv2, side)
	var t0: Array = vert.call(0, 0)
	var t1: Array = vert.call(0, APRON_COLS)
	_apron_q(st, [t0, t1, hem.call(t1), hem.call(t0)], uv2, Vector3.UP)
	# the frill under the hem: gathered into soft pleats, every other one standing out more toward its edge
	st.set_smooth_group(0)
	var yh: float = APRON_ROWS[APRON_ROWS.size() - 1]
	var n := 20
	var hw := _apron_half(yh)
	for q in n:
		var row := []
		for e: Array in [[q, 0.0], [q + 1, 0.0], [q + 1, 1.0], [q, 1.0]]:
			var xl := hw * (2.0 * float(e[0]) / n - 1.0) * (1.0 + 0.06 * float(e[1]))
			var p := _apron_at(peg, xl, yh, ph)
			var pleat := 0.012 * (0.5 + 0.5 * cos(float(e[0]) * PI)) * (0.3 + 0.7 * float(e[1]))
			p += Vector3(pleat, -0.07 * float(e[1]) - 0.004 * float(e[1]) * cos(float(e[0]) * PI), 0)
			row.append([p, Vector2(xl, -yh + 0.07 * float(e[1])), _f(trim, 0.45)])
		_apron_q(st, row, plain, Vector3.RIGHT)
	# the pocket, sewn on below the waist (its mouth gapes a little)
	var pv := func(xl: float, yl: float) -> Array:
		var gape := 0.005 if yl > -0.48 else 0.0
		return [_apron_at(peg, xl, yl, ph, 0.006 + gape), Vector2(xl, -yl), _f(trim, flour.call(xl, yl) * 0.7)]
	for i in 2:
		for j in 3:
			var xa := -0.1 + 0.2 * j / 3.0
			var xb := -0.1 + 0.2 * (j + 1) / 3.0
			var ya := -0.47 - 0.085 * i
			var yb := -0.47 - 0.085 * (i + 1)
			_apron_q(st, [pv.call(xa, ya), pv.call(xb, ya), pv.call(xb, yb), pv.call(xa, yb)], plain, Vector3.RIGHT)
	st.set_smooth_group(-1)
	for j in 3:   # (its mouth's hem)
		var xa := -0.1 + 0.2 * j / 3.0
		var xb := -0.1 + 0.2 * (j + 1) / 3.0
		var a: Array = pv.call(xa, -0.47)
		var b: Array = pv.call(xb, -0.47)
		_apron_q(st, [a, b, hem.call(b), hem.call(a)], plain, Vector3.UP)
	st.set_smooth_group(0)
	# the neck strap up from the bib's corners and over the peg; the waist ties hanging from the waist's corners
	var bw := _apron_half(-0.07)
	var strap := [_apron_at(peg, -bw + 0.01, -0.07, ph), peg + Vector3(0.027, -0.042, -0.036), peg + Vector3(0.037, 0.0, -0.015), peg + Vector3(0.044, 0.0115, 0.0),
			peg + Vector3(0.037, 0.0, 0.015), peg + Vector3(0.027, -0.042, 0.036), _apron_at(peg, bw - 0.01, -0.07, ph)]
	var up := [Vector3.RIGHT, Vector3.RIGHT, Vector3(1, 1, 0).normalized(), Vector3.UP, Vector3(1, 1, 0).normalized(), Vector3.RIGHT, Vector3.RIGHT]
	_ribbon(st, strap, up, 0.02, trim if pattern == 2 else col.darkened(0.04))
	var ww := _apron_half(-0.37)
	for s: float in [-1.0, 1.0]:
		var tie := []
		var nr := []
		for q in 6:
			var f := q / 5.0
			var xl := s * (ww + 0.012 - 0.03 * f + 0.012 * sin(f * 5.0 + ph * s))
			var yl := -0.37 - 0.43 * f
			tie.append(_apron_at(peg, xl, yl, ph, 0.006 + 0.004 * f))
			nr.append(Vector3(1, 0, s * 0.25 * sin(f * 4.0 + ph)).normalized())
		_ribbon(st, tie, nr, 0.026, trim)


# A ribbon of cloth along pts (its face toward nrm at each), w wide, both sides drawn by the apron shader.
static func _ribbon(st: SurfaceTool, pts: Array, nrm: Array, w: float, col: Color) -> void:
	var run := 0.0
	var rows := []
	for i in pts.size():
		var t: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var side := t.cross(nrm[i] as Vector3).normalized() * w * 0.5
		if i > 0:
			run += ((pts[i] as Vector3) - (pts[i - 1] as Vector3)).length()
		rows.append([(pts[i] as Vector3) - side, (pts[i] as Vector3) + side, run])
	for i in pts.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		var out: Vector3 = ((nrm[i] as Vector3) + (nrm[i + 1] as Vector3))
		_apron_q(st, [[a[0], Vector2(-w * 0.5, a[2]), _f(col, 0.3)], [a[1], Vector2(w * 0.5, a[2]), _f(col, 0.3)],
				[b[1], Vector2(w * 0.5, b[2]), _f(col, 0.3)], [b[0], Vector2(-w * 0.5, b[2]), _f(col, 0.3)]], Vector2.ZERO, out)


# A printed disc (from the atlas) on a wall: centre, radius, the picture's rect, its sides, the wall's right and up
# as seen facing it, which way it faces.
static func _disc_on(st: SurfaceTool, c: Vector3, r: float, px: Rect2, segs: int, right: Vector3, up: Vector3, n: Vector3) -> void:
	var uc := (px.position + px.size * 0.5) / 1024.0
	var ur := px.size * 0.5 / 1024.0
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		_tt(st, c, c + (right * cos(a0) + up * sin(a0)) * r, c + (right * cos(a1) + up * sin(a1)) * r, uc, uc + Vector2(cos(a0) * ur.x, -sin(a0) * ur.y),
				uc + Vector2(cos(a1) * ur.x, -sin(a1) * ur.y), Color.WHITE, n)


# The doors (DoorKit: frames, casings, hinges, leaves, handles), as build() bumps into them.
static func _doors(k: Dictionary, look: int) -> void:
	for d: Dictionary in doors(look):
		DK.draw(k, d)


# The side windows' sashes (SASHES): painted, two over two, the lower one up where the window is open.
static func _sashes(k: Dictionary) -> void:
	for sa: Array in SASHES:
		var sg: float = sa[0]
		K._place(k, K.xf_at(Vector3(sg * (W * 0.5 - T * 0.5), SASH_FOOT, float(sa[1])), Vector3(sg, 0, 0)), ["paint", "glass", "brass"], func(kk: Dictionary) -> void:
			K.sash(kk, SASH_SIZE, SASH_SIZE, float(sa[2]), CREAM))


# A coved skirting round both rooms (Quirky, Dec 7): glazed quarry tile in the kitchen, painted in the shop. Each
# run goes right up to the doors' casings, the arch's plinth blocks and the oven's piers, its end 2 mm inside them
# (Ted, Dec 7: it stopped short of the back door's frame, a gap of floor showing).
static func _coves(k: Dictionary) -> void:
	var x := W * 0.5 - T - 0.021   # (the wainscot's face)
	var z := D * 0.5 - T - 0.021
	var p := 0.105                  # (the partition's faces)
	var y := FLOOR
	var tile := _s(k, "gloss")
	var paint := _s(k, "paint")
	var qc := Color(0.74, 0.42, 0.32)
	for r: Array in [
			[tile, Vector3(-x, y, -z), Vector3(-4.81, y, -z), Vector3.BACK], [tile, Vector3(-3.19, y, -z), Vector3(OVEN[0] + 0.002, y, -z), Vector3.BACK],
			[tile, Vector3(OVEN[1] - 0.002, y, -z), Vector3(x, y, -z), Vector3.BACK],
			[tile, Vector3(-x, y, -z), Vector3(-x, y, -p), Vector3.RIGHT], [tile, Vector3(x, y, -z), Vector3(x, y, -p), Vector3.LEFT],
			[tile, Vector3(-x, y, -p), Vector3(-0.688, y, -p), Vector3.FORWARD], [tile, Vector3(1.688, y, -p), Vector3(x, y, -p), Vector3.FORWARD],
			[paint, Vector3(-x, y, z), Vector3(-0.76, y, z), Vector3.FORWARD], [paint, Vector3(1.36, y, z), Vector3(x, y, z), Vector3.FORWARD],
			[paint, Vector3(-x, y, p), Vector3(-x, y, z), Vector3.RIGHT], [paint, Vector3(x, y, p), Vector3(x, y, z), Vector3.LEFT],
			[paint, Vector3(-x, y, p), Vector3(-0.688, y, p), Vector3.BACK], [paint, Vector3(1.688, y, p), Vector3(x, y, p), Vector3.BACK]]:
		K.cove(r[0], r[1], r[2], r[3], qc if r[0] == tile else CREAM.darkened(0.03))


# Café tables and bistro chairs in the shop (CAFE).
static func _cafe(k: Dictionary) -> void:
	for t: Array in CAFE:
		K._place(k, Transform3D(Basis(), t[0]), ["iron", "china"], func(kk: Dictionary) -> void: K.table(kk))
		for c: Array in t[1]:
			K._place(k, K.xf_at(c[0], c[1]), ["iron", "wood"], func(kk: Dictionary) -> void: K.chair(kk, Color(0.8, 0.64, 0.42)))


# The ingredient bins' names, printed on their labels.
static func _labels(root: Node3D) -> void:
	var tags := []
	for bn: Array in BINS:
		tags.append([bn[0], int(bn[2]), Vector3(-5.86 + 0.366, FLOOR + 0.36, float(bn[1]))])
	for i in TUBS.size():
		tags.append([TUBS[i][0], 15, Vector3(-6.04 + 0.0755, FLOOR + 0.778 + 0.055, float(BINS[i][1]))])
	for tg: Array in tags:
		var l := Label3D.new()
		l.text = tg[0]
		l.font_size = tg[1]
		l.pixel_size = 0.0011
		l.modulate = Color(0.22, 0.27, 0.45)
		l.outline_size = 0
		l.shaded = true
		l.double_sided = false
		l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
		l.position = tg[2]
		l.rotation = Vector3(0, PI * 0.5, 0)
		root.add_child(l)


# Framed pictures of desserts (ART draws them; a picture's design is its vertex colour's red, times 8): six of the
# eight hang, a different six in a different order in each look, from a fixed-seed shuffle (Ted, Dec 7, note 14: the
# paintings repeated). Frames: brass, or painted in one of the shop's pastels.
const PICTURES := [
	[Vector3(6.21, 2.2, 1.4), Vector3.LEFT], [Vector3(6.21, 2.2, 4.95), Vector3.LEFT],
	[Vector3(-6.21, 2.3, 1.1), Vector3.RIGHT], [Vector3(-6.21, 2.3, 2.45), Vector3.RIGHT],
	[Vector3(2.7, 1.85, 0.13), Vector3.BACK], [Vector3(-3.6, 2.0, -0.13), Vector3.FORWARD],
]
const FRAMES := [Color(0.86, 0.7, 0.4), Color("#f2c9d2"), Color(0.86, 0.7, 0.4), Color("#bfe0cf"), Color("#f6efe0")]


static func _pictures(k: Dictionary, look: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5113 + look * 7919
	var designs := [0, 1, 2, 3, 4, 5, 6, 7]
	var frames := FRAMES.duplicate()
	for a: Array in [designs, frames]:
		for j in range(a.size() - 1, 0, -1):
			var r := rng.randi_range(0, j)
			var t = a[j]
			a[j] = a[r]
			a[r] = t
	var art := _s(k, "art")
	for i in PICTURES.size():
		var p: Array = PICTURES[i]
		var at: Vector3 = p[0]
		var n: Vector3 = p[1]
		var side := Vector3.UP.cross(n).normalized()
		var bas := Basis(side, Vector3.UP, n)
		var fc: Color = frames[i % frames.size()]
		var brass := fc == FRAMES[0]
		var frame := _s(k, "brass" if brass else "gloss")
		BG._box(frame, Transform3D.IDENTITY, at, Vector3(0.78, 0.98, 0.04), fc, fc, true, bas)
		for e: Array in [[Vector3(0, 0.45, 0), Vector3(0.78, 0.08, 0.016)], [Vector3(0, -0.45, 0), Vector3(0.78, 0.08, 0.016)], [Vector3(0.355, 0, 0), Vector3(0.07, 0.82, 0.016)], [Vector3(-0.355, 0, 0), Vector3(0.07, 0.82, 0.016)]]:
			var ec := Color(0.9, 0.74, 0.42) if brass else fc.lightened(0.08)
			BG._box(frame, Transform3D.IDENTITY, at + bas * ((e[0] as Vector3) + Vector3(0, 0, 0.026)), e[1], ec, ec, true, bas)
		var c := at + n * 0.022
		var hw := 0.32
		var hh := 0.42
		var col := Color(float(designs[i]) / 8.0 + 0.01, 0, 0)
		art.set_color(col)
		art.set_normal(n)
		for v: Array in [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]:   # (clockwise seen from the front)
			art.set_uv(Vector2(v[0], v[1]))
			art.add_vertex(c + side * hw * v[0] + Vector3.UP * hh * v[1])


# Pendant lamps: a fluted glass shade on a cord, a warm bulb.
static func _lamps(k: Dictionary) -> void:
	var paint := _s(k, "paint")
	var bulb := _s(k, "bulb")
	var brass := _s(k, "brass")
	for at: Vector3 in [Vector3(-4.3, 0, 2.1), Vector3(-1.2, 0, 4.0), Vector3(1.9, 0, 3.0), Vector3(4.6, 0, 4.0), Vector3(-3.6, 0, -2.4), Vector3(2.6, 0, -2.4)]:   # (the kitchen's first hangs clear of the pot rack)
		var top := H - 0.29
		var y := 2.75
		P.tube(paint, [Vector3(at.x, top, at.z), Vector3(at.x, y + 0.3, at.z)], 0.006, Color(0.12, 0.12, 0.12), 4, 0)   # (ceiling to shade)
		P.lathe(brass, [[0.0, top - 0.04, Color(0.86, 0.68, 0.3)], [0.05, top - 0.04], [0.05, top - 0.01]], Vector3(at.x, 0, at.z), 8)
		P.lathe(paint, [[0.0, y + 0.26, CREAM], [0.04, y + 0.25], [0.2, y + 0.005], [0.22, y], [0.2, y + 0.06], [0.05, y + 0.26], [0.0, y + 0.3]],
				Vector3(at.x, 0, at.z), 10)
		P.lathe(bulb, [[0.0, y - 0.02, Color.WHITE], [0.035, y - 0.01], [0.05, y + 0.03], [0.03, y + 0.09]], Vector3(at.x, 0, at.z), 8)   # (only its foot shows under the shade)


# The aprons' cloth (Ted, Dec 9: more "floury"): COLOR the cloth as seen (COLOR.a how much flour settled there), UV
# the apron's own metres (across, down), UV2.x its pattern (1 cream pinstripes, 2 white gingham checks), UV2.y which
# floury handprint (1, 2; 0 none). A fine weave, drifts of flour on lattice noise (whole-number hash), specks, and
# a handprint where she wiped her hand. Both sides drawn (one sheet of cloth).
const APRON := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform bool detail = true;
float hv(ivec2 p) {
	uint h = uint(p.x) * 374761393u + uint(p.y) * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	h = h ^ (h >> 16u);
	return float(h & 65535u) / 65535.0;
}
float vn(vec2 x) {
	ivec2 i = ivec2(floor(x));
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hv(i), hv(i + ivec2(1, 0)), f.x), mix(hv(i + ivec2(0, 1)), hv(i + ivec2(1, 1)), f.x), f.y);
}
float fbm(vec2 x) { return vn(x) * 0.55 + vn(x * 2.03 + 7.1) * 0.3 + vn(x * 4.1 + 3.7) * 0.15; }
float cap(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - r;
}
// a right hand, palm at the origin, fingers up (-y), in metres
float hand(vec2 p) {
	float d = (length(p / vec2(0.04, 0.046)) - 1.0) * 0.04;
	d = min(d, cap(p, vec2(-0.026, -0.03), vec2(-0.034, -0.085), 0.0085));
	d = min(d, cap(p, vec2(-0.009, -0.036), vec2(-0.011, -0.1), 0.009));
	d = min(d, cap(p, vec2(0.009, -0.036), vec2(0.012, -0.095), 0.0088));
	d = min(d, cap(p, vec2(0.026, -0.03), vec2(0.034, -0.075), 0.0078));
	d = min(d, cap(p, vec2(0.034, 0.01), vec2(0.068, -0.03), 0.0095));
	return d;
}
void fragment() {
	vec3 col = COLOR.rgb;
	vec2 p = UV;
	int kind = int(UV2.x + 0.5);
	float aa = max(fwidth(p.x), fwidth(p.y));
	if (kind == 1) {
		float s = abs(fract(p.x / 0.022) - 0.5) * 0.022;
		col = mix(vec3(0.95, 0.93, 0.88), col, mix(smoothstep(0.0011, 0.0011 + max(aa, 0.0008), s), 0.85, smoothstep(0.004, 0.009, aa)));
	} else if (kind == 2) {
		vec2 g = smoothstep(0.5 - aa / 0.03, 0.5 + aa / 0.03, abs(fract(p / 0.03) - 0.5) * 2.0);
		col = mix(col, vec3(0.98, 0.96, 0.95), mix((g.x + g.y) * 0.3, 0.3, smoothstep(0.006, 0.012, aa)));
	}
	if (detail) {
		float weave = vn(p * vec2(240.0, 70.0)) * 0.6 + vn(p * vec2(70.0, 240.0)) * 0.4;
		col *= mix(0.92 + 0.08 * weave, 0.96, smoothstep(0.002, 0.006, aa));
	}
	float w = COLOR.a;
	float n = fbm(p * 9.0 + UV2.x * 3.1);
	float dust = 0.08 * w + smoothstep(0.55 - 0.12 * w, 0.86 - 0.12 * w, n) * 0.6 * w * (0.6 + 0.4 * vn(p * 60.0));
	dust += smoothstep(0.66, 0.86, fbm(p * vec2(7.0, 26.0) + 11.0)) * 0.3 * w;   // (wiped-off streaks across)
	dust = min(dust, 0.55);
	if (detail) {
		dust += step(0.965, hv(ivec2(floor(p * 380.0)))) * 0.45 * w * (1.0 - smoothstep(0.001, 0.003, aa));
	}
	int hk = int(UV2.y + 0.5);
	if (hk > 0) {
		vec2 c0 = hk == 1 ? vec2(0.06, 0.8) : vec2(-0.065, 0.77);
		float an = hk == 1 ? 0.45 : -0.6;
		vec2 q = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * (p - c0);
		float d = hand(q);
		float print = (1.0 - smoothstep(-0.003, 0.003, d)) * (0.45 + 0.55 * vn(q * 140.0));
		dust = max(dust, print * 0.72);
	}
	col = mix(col, vec3(0.99, 0.98, 0.95), clamp(dust, 0.0, 0.8));
	ALBEDO = pow(col, vec3(2.2));
	ROUGHNESS = 0.93;
	SPECULAR = 0.2;
}
"""


# Stone and fired clay for the dressing, the AI-made textures laid out in real units (object space), so they line up
# with the building: 0 quarry tiles (the bakery's floor), 1 soapstone (the oven's slab and plinth), 2 granite
# (the footing: two courses of dressed blocks), 3 firebrick glowing (the oven's chambers; COLOR.a = how hot).
const STONE := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform bool detail = true;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 lp;
varying vec3 ln;
void vertex() { lp = VERTEX; ln = NORMAL; }
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec3 tri(vec3 p, vec3 n, float s) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z + 0.0001);
	return texture(tex, p.zy * s).rgb * w.x + texture(tex, p.xz * s + 0.37).rgb * w.y + texture(tex, p.xy * s + 0.71).rgb * w.z;
}
float lum(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }
void fragment() {
	vec3 col = COLOR.rgb;
	float rough = 0.85;
	float height = 0.0;
	vec3 emit = vec3(0.0);
	if (mode == 0) {
		// square quarry tiles, 0.3 m, in a straight grid with pale grout; each tile its own firing
		vec2 q = lp.xz / 0.3;
		vec2 id = floor(q);
		vec2 f = fract(q);
		float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * 0.3;
		float grout = 1.0 - smoothstep(0.003, 0.0055, e);
		vec2 off = vec2(h21(id), h21(id + 17.0));
		vec3 t = texture(tex, lp.xz / 0.9 + off).rgb;
		float l = lum(t);
		vec3 tile = col * (0.82 + 0.3 * h21(id + 5.0)) * mix(vec3(1.0), vec3(1.05, 0.95, 0.9), step(0.7, h21(id + 9.0)));
		tile *= 0.7 + 0.6 * l / max(lum(textureLod(tex, vec2(0.5), 10.0).rgb), 0.05);
		float edge = smoothstep(0.0055, 0.02, e);
		tile *= 0.9 + 0.1 * edge;
		col = mix(tile, vec3(0.66, 0.63, 0.58) * (0.85 + 0.2 * l), grout);
		height = l * 0.0015 * edge - grout * 0.003;
		rough = mix(0.72, 0.95, grout);
	} else if (mode == 1) {
		vec3 t = tri(lp, ln, 1.0 / 0.9);
		col *= t / 0.45;
		height = lum(t) * 0.002;
		rough = 0.55;
	} else if (mode == 2) {
		// two courses of dressed granite blocks along the wall, each block its own patch of the stone
		vec2 q = vec2(abs(ln.x) > abs(ln.z) ? lp.z : lp.x, lp.y);
		float row = floor(q.y / 0.275);
		vec2 b = vec2(q.x / 0.62 + 0.5 * mod(row, 2.0) + h21(vec2(row, 3.0)) * 0.3, q.y / 0.275);
		vec2 id = floor(b);
		vec2 f = fract(b);
		float e = min(min(f.x, 1.0 - f.x) * 0.62, min(f.y, 1.0 - f.y) * 0.275);
		if (ln.y > 0.3) { e = 1.0; }
		float joint = 1.0 - smoothstep(0.004, 0.008, e);
		vec3 t = tri(lp + vec3(h21(id), 0.0, h21(id + 3.0)) * 2.0, ln, 1.0 / 0.8);
		vec3 stone = col * t / 0.55 * (0.9 + 0.16 * h21(id + 7.0));
		stone *= 0.82 + 0.18 * smoothstep(0.008, 0.03, e);
		col = mix(stone, vec3(0.5, 0.49, 0.46), joint);
		height = lum(t) * 0.002 - joint * 0.004;
		rough = 0.8;
	} else {
		// firebrick, glowing: the hearth hottest, the bricks' joints darker
		vec2 q = vec2(abs(ln.x) > abs(ln.z) ? lp.z : lp.x, abs(ln.y) > 0.5 ? lp.z : lp.y);
		vec2 b = q / vec2(0.23, 0.075);
		b.x += 0.5 * mod(floor(b.y), 2.0);
		vec2 id = floor(b);
		vec2 f = fract(b);
		float e = min(min(f.x, 1.0 - f.x) * 0.23, min(f.y, 1.0 - f.y) * 0.075);
		float joint = 1.0 - smoothstep(0.003, 0.006, e);
		vec3 brick = vec3(0.62, 0.36, 0.22) * (0.8 + 0.3 * h21(id));
		col = mix(brick, vec3(0.25, 0.16, 0.12), joint);
		float heat = COLOR.a;
		emit = col * vec3(1.6, 0.75, 0.3) * (0.35 + 1.3 * heat) * (1.0 - 0.6 * joint);
		rough = 0.95;
	}
	if (!detail) { height = 0.0; }
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = emit;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	if (height != 0.0) {
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(height) * r1 + dFdy(height) * r2));
	}
}
"""

# The awning's canvas: the AI weave (a greyscale picture of canvas) under the stripe's own colour, a seam stitched
# where two stripes meet (UV.x in metres along the awning), a little weathering toward the edge, light through it
# from behind. COLOR.a 1 = a cream stripe (it lets more light through).
# Fish-scale slates (the mansard): UV in metres, u along the slope, v up it. Rows of round-bottomed slates, each
# row lapping the one below it and set half a slate over; the lower slate shadowed under the lip; every slate its
# own shade; one row in seven a pastel band. COLOR is the slate's colour.
const SCALES := """
shader_type spatial;
render_mode diffuse_burley;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void fragment() {
	vec2 p = UV / vec2(0.2, 0.13);
	float row = floor(p.y);
	float x = p.x + 0.5 * mod(row, 2.0);
	float fx = fract(x) - 0.5;
	float fy = fract(p.y);
	float lip = 0.62 - sqrt(max(0.25 - fx * fx, 0.0)) * 1.24;   // (the round bottom of this row's slate)
	float under = 0.0;
	if (fy < lip) {
		under = lip - fy;
		row -= 1.0;
		x = p.x + 0.5 * mod(row, 2.0);
		fx = fract(x) - 0.5;
		fy += 1.0;
	}
	vec2 id = vec2(floor(x), row);
	float v = h21(id + 3.7);
	vec3 col = COLOR.rgb * (0.86 + 0.24 * v);
	if (mod(row + 2.0, COLOR.a > 0.5 ? 7.0 : 14.0) < 1.0) {   // (alpha 0: the hipped top and the cupola, fewer bands)
		col = mix(COLOR.rgb, vec3(0.98, 0.9, 0.92), 0.62) * (0.92 + 0.12 * v);
	}
	float shade = 1.0 - 0.5 * (1.0 - smoothstep(0.0, 0.16, under)) * step(0.0001, under);
	float edge = smoothstep(0.0, 0.05, abs(fx) > 0.47 ? 0.0 : 0.05);
	col *= shade * mix(0.8, 1.0, edge);
	col *= 0.94 + 0.1 * smoothstep(0.0, 1.0, fy - lip);
	ALBEDO = col;
	ROUGHNESS = 0.55 + 0.25 * v;
	SPECULAR = 0.45;
}
"""


# The curb's iron cresting, cut out of a plain strip (UV.x: 20 cm cells along it, UV.y: metres up, 0 to 0.17): a
# bottom rail, a ring a cell with a boss in it and a little finial on top, tied by a bar to the spear-topped baluster
# at each cell's edge. Painted white; both faces drawn.
const CRESTING := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
void fragment() {
	float x = (fract(UV.x) - 0.5) * 0.2;
	float y = UV.y;
	float e = 0.1 - abs(x);
	float d = length(vec2(x, y - 0.07));
	bool keep = y < 0.016;
	keep = keep || (d > 0.038 && d < 0.05) || d < 0.014;
	keep = keep || (abs(y - 0.07) < 0.0045 && abs(x) > 0.048);
	keep = keep || (abs(x) < 0.0045 && y > 0.118 && y < 0.14) || length(vec2(x, y - 0.144)) < 0.01;
	keep = keep || (e < 0.0055 && y < 0.135) || length(vec2(e, y - 0.135)) < 0.012;
	keep = keep || (y > 0.143 && y < 0.17 && e < 0.011 * (1.0 - (y - 0.143) / 0.027));
	if (!keep) {
		discard;
	}
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.42;
	METALLIC = 0.25;
}
"""


const AWNING := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform sampler2D weave : filter_linear_mipmap_anisotropic, repeat_enable;
void fragment() {
	vec3 col = COLOR.rgb;
	float w = dot(texture(weave, UV * vec2(6.0, 6.0)).rgb, vec3(0.333));
	float w2 = dot(texture(weave, UV * vec2(1.3, 1.1) + 0.3).rgb, vec3(0.333));
	col *= 0.78 + 0.34 * w;
	col *= 0.94 + 0.1 * w2;
	float sw = 0.419355;   // ((13 - 0.3) / 31: a stripe's width)
	float s = fract((UV.x + 6.35) / sw);
	float seam = (1.0 - smoothstep(0.0, 0.012, s)) + smoothstep(0.988, 1.0, s);
	float stitch = step(0.5, fract(UV.y * 90.0)) * (1.0 - smoothstep(0.0, 0.004, abs(s - 0.024))) ;
	col *= 1.0 - 0.18 * seam;
	col = mix(col, col * 0.75, stitch * 0.6);
	col *= 1.0 - 0.08 * smoothstep(1.1, 1.6, UV.y);
	if (!FRONT_FACING) { col *= 0.85; }
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
	BACKLIGHT = ALBEDO * (0.35 + 0.25 * COLOR.a);
	float h = w * 0.0008;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
}
"""


# The pictures: UV -1..1 over the canvas, a mat round it, the design by COLOR.r * 8 (0 cupcake, 1 donut, 2 layer cake,
# 3 ice-cream cone, 4 macarons, 5 croissant, 6 strawberry tart, 7 pancakes). Flat, cheerful, original.
const ART := """
shader_type spatial;
render_mode diffuse_burley;
float sd_circle(vec2 p, vec2 c, float r) { return length(p - c) - r; }
float sd_box(vec2 p, vec2 c, vec2 b) { vec2 d = abs(p - c) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
float sd_ell(vec2 p, vec2 c, vec2 r) { return (length((p - c) / r) - 1.0) * min(r.x, r.y); }
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float fill(float d, float px) { return 1.0 - smoothstep(-px, px, d); }
vec3 lin(vec3 c) { return pow(c, vec3(2.2)); }
void fragment() {
	vec2 q = UV;
	vec2 p = q * vec2(0.76, 1.0);   // (the canvas is taller than wide: p is in canvas widths)
	int design = int(COLOR.r * 8.0 + 0.5);
	float px = fwidth(p.y) * 1.2;
	vec3 bgs[8] = vec3[](vec3(0.99, 0.86, 0.9), vec3(0.85, 0.94, 0.98), vec3(0.98, 0.94, 0.82), vec3(0.88, 0.96, 0.88), vec3(0.94, 0.89, 0.99), vec3(0.99, 0.91, 0.82), vec3(0.88, 0.93, 0.99), vec3(0.97, 0.9, 0.95));
	vec3 col = bgs[clamp(design, 0, 7)];
	// soft dots on the background
	vec2 g = fract(p * 5.0) - 0.5;
	col = mix(col, col * 1.06, fill(length(g) - 0.12, 0.02));
	vec3 ink = vec3(0.3, 0.17, 0.1);
	if (design == 0) {          // a cupcake
		float wrap = sd_box(p, vec2(0.0, -0.42), vec2(0.26 - (p.y + 0.42) * 0.25, 0.2));
		vec3 stripes = mix(vec3(0.4, 0.75, 0.85), vec3(0.98), step(0.5, fract(p.x * 8.0)));
		col = mix(col, stripes, fill(wrap, px));
		float fr = min(min(sd_ell(p, vec2(0.0, -0.16), vec2(0.34, 0.12)), sd_ell(p, vec2(0.0, 0.02), vec2(0.26, 0.11))), sd_ell(p, vec2(0.0, 0.17), vec2(0.16, 0.1)));
		col = mix(col, vec3(0.97, 0.62, 0.76), fill(fr, px));
		col = mix(col, vec3(0.99, 0.82, 0.88), fill(fr + 0.05, px) * step(0.0, p.y + p.x * 0.4 - 0.05) * 0.5);
		col = mix(col, vec3(0.82, 0.08, 0.14), fill(sd_circle(p, vec2(0.0, 0.33), 0.07), px));
		for (int i = 0; i < 9; i++) {
			vec2 c = vec2(h21(vec2(float(i), 1.0)) - 0.5, h21(vec2(float(i), 2.0)) * 0.4 - 0.2) * vec2(0.5, 1.0);
			col = mix(col, vec3(0.3, 0.7, 0.95) * (0.6 + 0.6 * h21(vec2(float(i), 3.0))), fill(sd_box(p, c, vec2(0.025, 0.008)), px) * fill(fr, px));
		}
	} else if (design == 1) {   // a donut
		float d = abs(length(p) - 0.27) - 0.17;
		col = mix(col, vec3(0.86, 0.6, 0.32), fill(d, px));
		float ice = abs(length(p) - 0.27) - 0.14 + 0.02 * sin(atan(p.y, p.x) * 9.0);
		col = mix(col, vec3(0.97, 0.6, 0.74), fill(ice, px));
		for (int i = 0; i < 22; i++) {
			float a = float(i) * 2.4;
			float r = 0.2 + 0.14 * h21(vec2(float(i), 5.0));
			vec2 c = vec2(cos(a), sin(a)) * r;
			vec3 sc = vec3(h21(vec2(float(i), 6.0)), h21(vec2(float(i), 7.0)), h21(vec2(float(i), 8.0))) * 0.6 + 0.4;
			col = mix(col, sc, fill(sd_box(p, c, vec2(0.025, 0.008)), px) * fill(ice, px));
		}
	} else if (design == 2) {   // a slice of layer cake
		vec2 r = p - vec2(-0.05, -0.2);
		float wedge = max(max(-r.y, r.y - 0.45), max(r.x - 0.32 + r.y * 0.0, -r.x - 0.3 + r.y * 0.9));
		float layer = fract((r.y) / 0.15);
		vec3 lay = mix(vec3(0.45, 0.26, 0.14), vec3(0.98, 0.93, 0.84), step(0.72, layer));
		col = mix(col, lay, fill(wedge, px));
		col = mix(col, vec3(0.98, 0.93, 0.84), fill(max(wedge, -(r.y - 0.4)), px));
		col = mix(col, vec3(0.82, 0.08, 0.14), fill(sd_circle(p, vec2(0.0, 0.33), 0.07), px));
		col = mix(col, vec3(0.97, 0.97, 0.98), fill(sd_ell(p, vec2(0.0, -0.24), vec2(0.42, 0.06)), px) * step(p.y, -0.22));
	} else if (design == 3) {   // an ice-cream cone
		vec2 r = p - vec2(0.0, -0.05);
		float cone = max(r.y, abs(r.x) - (r.y + 0.6) * 0.32);
		cone = max(cone, -r.y - 0.6);
		vec2 w = vec2(r.x + r.y, r.x - r.y) * 14.0;
		vec3 waf = vec3(0.86, 0.62, 0.32) * (0.85 + 0.15 * step(0.15, min(abs(fract(w.x) - 0.5), abs(fract(w.y) - 0.5))));
		col = mix(col, waf, fill(cone, px));
		col = mix(col, vec3(0.62, 0.88, 0.74), fill(sd_circle(p, vec2(0.0, 0.08), 0.21), px));
		col = mix(col, vec3(0.97, 0.62, 0.76), fill(sd_circle(p, vec2(0.0, 0.32), 0.18), px));
		col = mix(col, vec3(0.82, 0.08, 0.14), fill(sd_circle(p, vec2(0.04, 0.5), 0.05), px));
	} else if (design == 4) {   // a stack of macarons
		vec3 mc[4] = vec3[](vec3(0.97, 0.62, 0.76), vec3(0.62, 0.88, 0.74), vec3(0.8, 0.7, 0.95), vec3(0.98, 0.84, 0.35));
		for (int i = 0; i < 4; i++) {
			vec2 c = vec2(0.0, -0.42 + float(i) * 0.24);
			float shell = sd_ell(p, c, vec2(0.3, 0.1));
			col = mix(col, mc[i], fill(shell, px));
			col = mix(col, vec3(0.98, 0.95, 0.9), fill(sd_box(p, c, vec2(0.27, 0.018)), px));
		}
	} else if (design == 5) {   // a croissant
		for (int i = -3; i <= 3; i++) {
			float t = float(i) / 3.0;
			vec2 c = vec2(t * 0.34, -0.05 + (1.0 - t * t) * 0.1 - abs(t) * 0.08);
			float s = 0.16 - abs(t) * 0.07;
			col = mix(col, mix(vec3(0.86, 0.56, 0.24), vec3(0.95, 0.75, 0.42), 0.5 + 0.5 * cos(float(i) * 1.3)), fill(sd_ell(p, c, vec2(s * 0.7, s)), px));
		}
	} else if (design == 6) {   // a strawberry tart
		vec2 r = p - vec2(0.0, -0.08);
		col = mix(col, vec3(0.97, 0.97, 0.98), fill(sd_ell(r, vec2(0.0, -0.1), vec2(0.46, 0.14)), px));
		col = mix(col, vec3(0.8, 0.52, 0.24), fill(sd_ell(r, vec2(0.0, -0.06), vec2(0.4, 0.17)), px));
		float a = atan(r.y / 0.45, r.x / 0.95);
		col = mix(col, vec3(0.93, 0.7, 0.38), fill(sd_ell(r, vec2(0.0), vec2(0.4, 0.17)) - 0.012 * cos(a * 26.0), px));
		col = mix(col, vec3(0.99, 0.9, 0.6), fill(sd_ell(r, vec2(0.0), vec2(0.34, 0.135)), px));
		for (int i = 0; i < 14; i++) {
			float fi = float(i);
			float ring = i < 10 ? 1.0 : 0.45;
			float an = (i < 10 ? fi / 10.0 : (fi - 10.0) / 4.0 + 0.12) * 6.2832;
			vec2 c = vec2(cos(an) * 0.25, sin(an) * 0.085) * ring + vec2(0.0, 0.01);
			float b = sd_ell(r, c, vec2(0.05, 0.045));
			vec3 berry = mix(vec3(0.62, 0.04, 0.08), vec3(0.92, 0.14, 0.16), smoothstep(-0.04, 0.03, r.y - c.y));
			col = mix(col, berry, fill(b, px));
			col = mix(col, vec3(1.0, 0.8, 0.8), fill(sd_ell(r, c + vec2(-0.015, 0.015), vec2(0.012, 0.008)), px) * 0.8);
			col = mix(col, vec3(0.98, 0.85, 0.35), fill(length(fract((r - c) * 55.0) - 0.5) - 0.12, 0.08) * fill(b + 0.01, px) * 0.7);
		}
		col = mix(col, vec3(0.3, 0.62, 0.3), fill(sd_ell(r, vec2(0.04, 0.1), vec2(0.05, 0.022)), px));
	} else {                    // a stack of pancakes, butter and syrup
		col = mix(col, vec3(0.97, 0.97, 0.98), fill(sd_ell(p, vec2(0.0, -0.46), vec2(0.44, 0.08)), px));
		for (int i = 0; i < 5; i++) {
			vec2 c = vec2(0.01 * sin(float(i) * 2.0), -0.42 + float(i) * 0.085);
			col = mix(col, vec3(0.72, 0.44, 0.2), fill(sd_ell(p, c, vec2(0.34, 0.075)), px));
			col = mix(col, vec3(0.9, 0.66, 0.36), fill(sd_ell(p, c + vec2(0.0, 0.02), vec2(0.33, 0.06)), px));
		}
		vec2 tc = vec2(0.01 * sin(8.0), -0.42 + 4.0 * 0.085 + 0.02);
		float syrup = sd_ell(p, tc, vec2(0.27, 0.05));
		for (int i = 0; i < 5; i++) {
			float x = -0.22 + float(i) * 0.11;
			float ln = 0.06 + 0.14 * h21(vec2(float(i), 4.0));
			syrup = min(syrup, sd_box(p, vec2(x, tc.y - ln * 0.5), vec2(0.018, ln * 0.5)) - 0.004);
			syrup = min(syrup, sd_circle(p, vec2(x, tc.y - ln), 0.024));
		}
		col = mix(col, vec3(0.55, 0.25, 0.06), fill(syrup, px));
		col = mix(col, vec3(0.85, 0.55, 0.25), fill(syrup + 0.02, px) * step(0.0, p.x + p.y * 0.3 - tc.y * 0.3) * 0.35);
		col = mix(col, vec3(0.99, 0.92, 0.58), fill(sd_box(p, tc + vec2(0.02, 0.04), vec2(0.07, 0.035)) - 0.008, px));
		col = mix(col, vec3(1.0, 0.97, 0.78), fill(sd_box(p, tc + vec2(0.02, 0.065), vec2(0.06, 0.01)), px));
	}
	// the mat and a thin inner line
	float edge = max(abs(q.x), abs(q.y));
	col = mix(col, vec3(0.98, 0.96, 0.92), smoothstep(0.88 - px, 0.88 + px, edge));
	col = mix(col, ink * 2.0, (1.0 - smoothstep(0.004, 0.004 + px, abs(edge - 0.88))) * 0.6);
	ALBEDO = lin(col);
	ROUGHNESS = 0.7;
}
"""


# Every window drawn open: [the middle of its clear opening on the sill, out] (building space), for the escape test.
static func open_windows(_look: int) -> Array:
	var res := []
	for sa: Array in SASHES:
		if float(sa[2]) > 0.3:
			var stand := SASH_FOOT   # (on whatever stands under it if that is higher: the kitchen's is over the sink)
			for e: Array in KIT:
				var at: Vector3 = e[0]
				var sz: Vector3 = e[1]
				if absf(at.z - float(sa[1])) < sz.z * 0.5 and absf(at.x - float(sa[0]) * W * 0.5) < sz.x * 0.5 + 0.4:
					stand = maxf(stand, at.y + sz.y)
			res.append([Vector3(float(sa[0]) * (W * 0.5 - T * 0.5), stand, float(sa[1])), Vector3(float(sa[0]), 0, 0)])
	return res
