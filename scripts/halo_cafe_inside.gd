# The halo café's inside (halo_cafe.gd is the building; its header says what it is). build() gives the fittings their
# boxes (collision and the flicker check see them), dress() their fine work. Plan (x right, +z to the street; walls'
# inner faces at x +-3.75, z +-4.25, fixtures' backs 3.5 cm off them):
#   back          the espresso bar across the room from the left wall: a panelled counter with a marble top and the
#                 big brass espresso machine on it, then the pastry case (a curved glass front, a deck and one glass
#                 shelf, open at the back for the staff: both bare), a way round its right end; behind it the kitchen
#                 corner from the bakery's kit along the back wall: the range under its hood, the three-bowl sink, the
#                 hand sink, a bare prep bench, the refrigerator on the right wall by the back door; two bare shelves on
#                 the left wall; the chalk menu over the sinks;
#   front         five café tables with two bistro chairs each (the bakery's), under cloud pendant lamps.
# Nothing loose is built in: the case, the shelves, the bench, the counter and the tables are for the map's own props.
extends RefCounted

const K = preload("res://scripts/house_kit.gd")
const MS = preload("res://scripts/music_store.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")
const F10 = preload("res://scripts/finish2_b10.gd")
const BK = preload("res://scripts/bakery_kitchen.gd")
const BG = preload("res://scripts/bakery_goods.gd")

const FLOOR := 0.15
const CEIL := 3.45
const WALL_X := 3.715    # where a fixture's back stands
const WALL_Z := 4.215
const CTR := [-3.715, -0.3, -1.9, -1.2]      # the counter: x from, to, z back, z front
const CTR_TOP := 1.0                          # its body's top (the marble on it to 1.05)
const CASE := [-0.3, 1.35, -1.9, -1.22]      # the pastry case: x from, to, z back, z front of its base
const CASE_LO := 0.8                          # its deck
const CASE_SHELF := 1.1
const CASE_HI := 1.415
const GLASS_Z := -1.24                        # its glass front's foot...
const ARC := [-1.505, 1.15, 0.265]            # ...going up to the curve: its centre z, y, its radius
const MACHINE := Vector3(-2.0, 1.05, -1.55)  # the espresso machine's foot (middle), facing the room
const RANGE_X := -3.05
const SINK_X := -1.35
const HAND_X := 0.3
const BENCH_X := 1.3
const FRIDGE_Z := -2.55
const BOARD := [-2.35, 0.85, 1.62, 2.95]      # the chalk menu: x from, to, y from, to
const SHELF_Y := [1.62, 2.08]                 # bare shelves on the left wall behind the counter
const SHELF_Z := [-3.1, -2.05]
# Café tables: [the table's foot, [[a chair's foot, which way it faces]]]
const TABLES := [
	[Vector3(-2.4, FLOOR, 3.2), [[Vector3(-2.4, FLOOR, 3.8), Vector3.FORWARD], [Vector3(-2.4, FLOOR, 2.6), Vector3.BACK]]],
	[Vector3(-2.4, FLOOR, 0.9), [[Vector3(-2.4, FLOOR, 1.5), Vector3.FORWARD], [Vector3(-2.4, FLOOR, 0.3), Vector3.BACK]]],
	[Vector3(-0.45, FLOOR, 2.4), [[Vector3(-1.05, FLOOR, 2.4), Vector3.RIGHT], [Vector3(0.15, FLOOR, 2.4), Vector3.LEFT]]],
	[Vector3(2.95, FLOOR, 2.5), [[Vector3(2.95, FLOOR, 3.1), Vector3.FORWARD], [Vector3(2.95, FLOOR, 1.9), Vector3.BACK]]],
	[Vector3(2.95, FLOOR, 0.3), [[Vector3(2.95, FLOOR, 0.9), Vector3.FORWARD], [Vector3(2.95, FLOOR, -0.3), Vector3.BACK]]],
]
const LAMP_Y := 2.5    # the clouds' undersides
const LAMPS := [Vector3(-2.4, 0, 3.2), Vector3(-2.4, 0, 0.9), Vector3(-0.45, 0, 2.4), Vector3(2.95, 0, 2.5), Vector3(2.95, 0, 0.3), Vector3(-0.95, 0, -1.55)]
const LIGHTS := [Vector3(-2.3, 2.15, 2.05), Vector3(2.9, 2.15, 1.4), Vector3(-0.9, 2.15, -0.8), Vector3(-0.8, 2.6, -3.2)]
const MENU_A := [["COFFEE", "HALO-LUJAH LATTE ..... 3", "CAPPUCCHERUB ......... 3", "AMEN-ERICANO ......... 2", "FLAT WHITE (VERY) .... 3", "HOLY WATER ...... FREE"],
		["BREWS", "HELLFIRE ESPRESSO .... 6", "BRIMSTONE MOCHA ...... 6", "SOUL-D BREW .......... 6", "LATTE REGRETS ........ 6", "DECAF ...... NOT HERE"]]
const MENU_B := [["TODAY", "PLEASE FOLD YOUR", "WINGS AT THE DOOR", "NO HARPS BEFORE 9", "REFILLS: ETERNAL"],
		["GOLDEN HOUR", "HALF-PRICE HALOS", "SUNSETS SERVED", "WARM ALL DAY", "TIPS GO TO HEAVEN"],
		["HOUSE RULES", "ALL SALES FINAL.", "LIKE, ETERNALLY.", "WI-FI: 666-666", "HALOS AT THE DOOR"],
		["CLOUD NINE", "SKY-HIGH FOAM", "DECAF IS A SIN", "(A SMALL ONE)", "NO HARPS BEFORE 9"]]


static func HC() -> GDScript:
	return load("res://scripts/halo_cafe.gd")


static func CS() -> GDScript:
	return load("res://scripts/computer_shop.gd")


# ---------------------------------------------------------------- the boxes

static func build(b, look: int, HB, c: Dictionary) -> void:
	var x0: float = CTR[0]
	var x1: float = CTR[1]
	var zb: float = CTR[2]
	var zf: float = CTR[3]
	# the counter: a recessed kick, the body, the marble top
	b.ab(MS.PAINT, Vector3(x0, FLOOR, zb), Vector3(x1, FLOOR + 0.1, zf - 0.06), Color(c["counter"]).darkened(0.35))
	b.ab(MS.PAINT_CLEAN, Vector3(x0, FLOOR + 0.1, zb + 0.03), Vector3(x1, CTR_TOP, zf), c["counter"])   # (the staff's side is dress()'s: Dec 23)
	b.solid(Vector3(x0, FLOOR + 0.1, zb), Vector3(x1, CTR_TOP, zb + 0.03))
	b.ab(c["top_m"], Vector3(x0, CTR_TOP, zb - 0.02), Vector3(x1, CTR_TOP + 0.05, zf + 0.04), c["top"])
	# the pastry case's base, its deck; its glass is dress()'s (boxes here: the front, the curve, the top, the ends,
	# the shelf; open at the back)
	var cx0: float = CASE[0]
	var cx1: float = CASE[1]
	b.ab(MS.PAINT, Vector3(cx0, FLOOR, CASE[2]), Vector3(cx1, FLOOR + 0.1, float(CASE[3]) - 0.06), Color(c["counter"]).darkened(0.35))
	b.ab(MS.PAINT_CLEAN, Vector3(cx0, FLOOR + 0.1, zb + 0.03), Vector3(cx1, CASE_LO - 0.02, CASE[3]), c["counter"])
	b.solid(Vector3(cx0, FLOOR + 0.1, zb), Vector3(cx1, CASE_LO - 0.02, zb + 0.03))
	b.ab(c["top_m"], Vector3(cx0, CASE_LO - 0.02, CASE[2]), Vector3(cx1, CASE_LO, float(CASE[3]) + 0.01), c["top"])
	b.solid(Vector3(cx0, CASE_LO, GLASS_Z - 0.01), Vector3(cx1, ARC[1], GLASS_Z + 0.01))
	var a0 := Vector3(0, ARC[1], GLASS_Z)
	var a1 := Vector3(0, CASE_HI, ARC[0])
	var dir := (a1 - a0).normalized()
	b.cbox(Vector3((cx0 + cx1) * 0.5, (a0.y + a1.y) * 0.5, (a0.z + a1.z) * 0.5), Vector3(cx1 - cx0, 0.02, a0.distance_to(a1)),
			Basis(Vector3.RIGHT, Vector3.RIGHT.cross(dir), dir).orthonormalized())
	b.solid(Vector3(cx0, CASE_HI - 0.01, CASE[2]), Vector3(cx1, CASE_HI + 0.01, ARC[0]))
	for x: float in [cx0, cx1 - 0.02]:
		b.solid(Vector3(x, CASE_LO, CASE[2]), Vector3(x + 0.02, CASE_HI, GLASS_Z))
	b.solid(Vector3(cx0 + 0.03, CASE_SHELF - 0.006, -1.86), Vector3(cx1 - 0.03, CASE_SHELF + 0.006, -1.29))
	# the espresso machine and its dome
	b.solid(MACHINE + Vector3(-0.58, 0.0, -0.3), MACHINE + Vector3(0.58, 0.55, 0.3))
	b.solid(MACHINE + Vector3(-0.23, 0.55, -0.15), MACHINE + Vector3(0.23, 0.98, 0.31))
	# the kitchen: the range and its backguard, the hood and its duct, the sinks, the bench, the refrigerator
	b.solid(Vector3(RANGE_X - 0.45, FLOOR, -WALL_Z), Vector3(RANGE_X + 0.45, FLOOR + 0.9, -WALL_Z + 0.8))
	b.solid(Vector3(RANGE_X - 0.45, FLOOR + 0.9, -WALL_Z), Vector3(RANGE_X + 0.45, FLOOR + 1.473, -WALL_Z + 0.26))
	var hood_y := FLOOR + 1.95
	b.solid(Vector3(RANGE_X - 0.6, hood_y, -WALL_Z), Vector3(RANGE_X + 0.6, hood_y + 0.48, -WALL_Z + 1.0))
	b.solid(Vector3(RANGE_X - 0.22, hood_y + 0.48, -WALL_Z + 0.02), Vector3(RANGE_X + 0.22, CEIL, -WALL_Z + 0.42))
	b.solid(Vector3(SINK_X - 0.9, FLOOR, -WALL_Z), Vector3(SINK_X + 0.9, FLOOR + 0.9, -WALL_Z + 0.66))
	b.solid(Vector3(HAND_X - 0.24, FLOOR + 0.66, -WALL_Z), Vector3(HAND_X + 0.24, FLOOR + 0.88, -WALL_Z + 0.4))
	b.solid(Vector3(BENCH_X - 0.55, FLOOR, -WALL_Z), Vector3(BENCH_X + 0.55, FLOOR + 0.9, -WALL_Z + 0.66))
	b.solid(Vector3(WALL_X - 0.78, FLOOR, FRIDGE_Z - 0.375), Vector3(WALL_X, FLOOR + 2.05, FRIDGE_Z + 0.375))
	for y: float in SHELF_Y:
		b.solid(Vector3(-WALL_X, y - 0.035, SHELF_Z[0]), Vector3(-WALL_X + 0.3, y, SHELF_Z[1]))
	b.solid(Vector3(BOARD[0] - 0.06, float(BOARD[2]) - 0.06, -WALL_Z), Vector3(BOARD[1] + 0.06, float(BOARD[3]) + 0.06, -WALL_Z + 0.04))
	# the tables and chairs (as the bakery's), the pendant clouds
	for t: Array in TABLES:
		b.cbox((t[0] as Vector3) + Vector3(0, 0.37, 0), Vector3(0.64, 0.74, 0.64))
		for ch: Array in t[1]:
			var at: Vector3 = ch[0]
			var f: Vector3 = ch[1]
			b.cbox(at + Vector3(0, 0.24, 0), Vector3(0.46, 0.48, 0.46))
			b.cbox(at - f * 0.2 + Vector3(0, 0.7, 0), Vector3(0.06, 0.44, 0.4) if absf(f.x) > 0.5 else Vector3(0.4, 0.44, 0.06))
	for l: Vector3 in LAMPS:
		b.solid(Vector3(l.x - 0.5, LAMP_Y, l.z - 0.32), Vector3(l.x + 0.5, LAMP_Y + 0.5, l.z + 0.32))


# ---------------------------------------------------------------- the fine work

static func dress(k: Dictionary, look: int, c: Dictionary) -> void:
	_counter(k, c)
	F10.staff_side(F10.bags(k), CTR[2], c)
	_case(k, c)
	_machine(k, c)
	_kitchen(k, c)
	_shelves(k, c)
	_board(k, look, c)
	for t: Array in TABLES:
		F10.table(F10.bags(k), Transform3D(Basis(), t[0]), c["brass"])
		for ch: Array in t[1]:
			F10.chair(F10.bags(k), BK.xf_at(ch[0], ch[1]), c["chair"], fposmod((ch[0] as Vector3).x * 0.37 + (ch[0] as Vector3).z * 0.73, 1.0))
	for l: Vector3 in LAMPS:
		_cloud(k, l, c)


# The counter's front: three raised panels, each in a bead, a halo on each (small horns in hell).
static func _counter(k: Dictionary, c: Dictionary) -> void:
	var gloss := K.s(k, "gloss")
	var zf: float = CTR[3]
	for p: Array in [[-3.6, -2.58], [-2.5, -1.48], [-1.4, -0.4]]:
		var px0: float = p[0]
		var px1: float = p[1]
		var mx := (px0 + px1) * 0.5
		var y0 := FLOOR + 0.2
		var y1 := 0.88
		# (half a centimeter in from the bead's outer edge: with their edges in one plane the two flickered)
		P.hbox(gloss, Vector3(mx, (y0 + y1) * 0.5, zf + 0.007), Vector3(px1 - px0 - 0.01, y1 - y0 - 0.01, 0.014), c["panel"])
		P.hbox(gloss, Vector3(mx, y1 - 0.0125, zf + 0.013), Vector3(px1 - px0, 0.025, 0.026), c["bead"])
		P.hbox(gloss, Vector3(mx, y0 + 0.0125, zf + 0.013), Vector3(px1 - px0, 0.025, 0.026), c["bead"])
		for x: float in [px0 + 0.0125, px1 - 0.0125]:
			P.hbox(gloss, Vector3(x, (y0 + y1) * 0.5, zf + 0.016), Vector3(0.025, y1 - y0 - 0.05, 0.032), c["bead"])
		var at := Vector3(mx, (y0 + y1) * 0.5, zf + 0.016)
		if c["hell"]:
			for sx: float in [-1.0, 1.0]:
				CS().horn(gloss, at + Vector3(sx * 0.06, 0.02, 0.0), Vector3(sx * 0.5, 1.0, 0.2), Vector3(-sx, 0.3, 0.0), 0.16, 0.025, Color("#d9cdb5"), Color("#2a1a16"))
		else:
			CS().torus(K.s(k, "gilt"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(0, 0.0, 0.006)), 0.12, 0.013, Color("#d8b65e"), 28, 6)


# The pastry case: the curved glass front, the flat top, the end panes, a brass frame, one glass shelf on brass posts,
# a light strip under the top's front edge. Open at the back (the staff side); nothing on the deck or the shelf.
static func _case(k: Dictionary, c: Dictionary) -> void:
	var x0: float = CASE[0] + 0.012
	var x1: float = CASE[1] - 0.012
	var zb: float = CASE[2] + 0.015
	var prof := [Vector2(GLASS_Z, CASE_LO + 0.005), Vector2(GLASS_Z, ARC[1])]
	for j in range(1, 9):
		var a := PI * 0.5 * j / 8.0
		prof.append(Vector2(float(ARC[0]) + cos(a) * float(ARC[2]), float(ARC[1]) + sin(a) * float(ARC[2])))
	# (clear show glass, the front bent in one piece: Dec 23)
	var DG: GDScript = load("res://scripts/display_goods.gd")
	var FK: GDScript = load("res://scripts/fine_kit.gd")
	var glass: SurfaceTool = FK.s(k, "show_glass")
	FK.sheet(glass, prof.size() - 1, 1, func(i: int, j: int) -> Array: return [Vector3(x0 if j == 0 else x1, prof[i].y, prof[i].x), Color.WHITE, Vector2(j, i)], true)
	DG.slab(k, Vector3((x0 + x1) * 0.5, CASE_HI, (float(ARC[0]) + zb) * 0.5), Vector3(x1 - x0, 0.0, float(ARC[0]) - zb))
	# the end panes (the profile closed back to the deck at the back)
	var end := [Vector2(zb, CASE_LO + 0.005)]
	end.append_array(prof)
	end.append(Vector2(zb, CASE_HI))
	for x: float in [x0, x1]:
		FK.grp(glass)
		for i in range(1, end.size() - 1):
			var q := []
			for p: Vector2 in [end[0], end[i], end[i + 1]]:
				q.append([Vector3(x, p.y, p.x), Color.WHITE, p])
			FK.tri(glass, q[0], q[1], q[2], Vector3.RIGHT)
	# the brass frame: round each end, along the front foot, the curve's top and the back of the top
	var brass := K.s(k, "brass")
	var bc := Color(0.86, 0.68, 0.3) if not c["hell"] else Color(0.2, 0.18, 0.17)
	for x: float in [x0, x1]:
		var pts := []
		for p: Vector2 in end:
			pts.append(Vector3(x, p.y, p.x))
		DK.tube(brass, pts, 0.011, bc, 6)
	for e: Array in [[CASE_LO + 0.006, GLASS_Z], [CASE_HI, ARC[0]], [CASE_HI, zb]]:
		DK.tube(brass, [Vector3(x0, e[0], e[1]), Vector3(x1, e[0], e[1])], 0.011, bc, 6)
	# the shelf on its posts
	DG.slab(k, Vector3((x0 + x1) * 0.5, CASE_SHELF, -1.575), Vector3(x1 - x0 - 0.04, 0.012, 0.57), true)
	for x: float in [x0 + 0.05, (x0 + x1) * 0.5, x1 - 0.05]:
		for z: float in [-1.83, -1.32]:
			DK.tube(brass, [Vector3(x, CASE_LO + 0.002, z), Vector3(x, CASE_SHELF - 0.006, z)], 0.007, bc, 6)
	# the light strip
	P.hbox(K.s(k, "hc_glow"), Vector3((x0 + x1) * 0.5, CASE_HI - 0.02, float(ARC[0]) - 0.035), Vector3(x1 - x0 - 0.06, 0.012, 0.025), c["strip"])


# The espresso machine (MACHINE its foot's middle). Whoever stands behind the counter works it (-z; it faced the customers until
# Dec 26: _works, turned round); the customers see its back, an enamel panel with a halo on it, and over it a brass dome with a
# finial, small wings and a halo floating over it (horns and bat wings in hell). Steam rises from both wands and the finial (hc_steam).
static func _machine(k: Dictionary, c: Dictionary) -> void:
	var o := MACHINE
	var hell: bool = c["hell"]
	var brass := K.s(k, "brass")
	var gloss := K.s(k, "gloss")
	var bcol: Color = c["brass"]
	var turned := Transform3D(Basis(Vector3.UP, PI), o)
	BK._place(k, turned, ["brass", "chrome", "gloss", "paint"] + ([] if hell else ["gilt"]), func(kk: Dictionary) -> void: _works(kk, c))
	for sx: float in [-1.0, 1.0]:
		_steam(k, turned * Vector3(sx * 0.54, 0.11, 0.26), 0.26, 0.6, c["steam"], 0.3 + sx * 0.2)
	# its back: the enamel panel in a brass bead
	P.hbox(gloss, o + Vector3(0, 0.36, 0.274), Vector3(0.88, 0.24, 0.012), c["enamel"])
	for sy: float in [-1.0, 1.0]:
		P.hbox(brass, o + Vector3(0, 0.36 + sy * 0.12, 0.277), Vector3(0.9, 0.014, 0.018), bcol)
		P.hbox(brass, o + Vector3(sy * 0.443, 0.36, 0.277), Vector3(0.014, 0.226, 0.018), bcol)
	_emblem(k, o + Vector3(0, 0.36, 0.284), 1.6, hell)
	# the dome, its finial, the halo (or horns) and wings
	var dome := o + Vector3(0, 0.55, 0.08)
	P.lathe(brass, [[0.0, 0.0, bcol], [0.22, 0.0], [0.22, 0.04], [0.2, 0.1], [0.15, 0.19], [0.08, 0.25], [0.04, 0.275], [0.035, 0.32],
			[0.055, 0.34], [0.06, 0.37], [0.045, 0.4], [0.0, 0.42]], dome, 24)
	var gold := Color("#d8b65e")
	if hell:
		for sx: float in [-1.0, 1.0]:
			CS().horn(gloss, dome + Vector3(sx * 0.13, 0.17, 0.0), Vector3(sx * 0.7, 1.0, 0.1), Vector3(-sx, 0.3, 0.0), 0.24, 0.032, Color("#d9cdb5"), Color("#2a1a16"))
			HC()._bat_wing(k, dome + Vector3(sx * 0.05, 0.15, 0.0), sx, 0.22)
	else:
		CS().torus(K.s(k, "gilt"), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(18.0)), dome + Vector3(0, 0.52, 0.0)), 0.11, 0.013, gold, 28, 6)
		for sx: float in [-1.0, 1.0]:
			HC()._wing(k, dome + Vector3(sx * 0.05, 0.14, 0.0), sx, 0.22, gold)
	_steam(k, dome + Vector3(0, 0.42, 0.0), 0.2, 0.5, c["steam"], 0.71)


# A halo (two horns in hell) standing out of a panel that faces +z.
static func _emblem(k: Dictionary, at: Vector3, s: float, hell: bool) -> void:
	if hell:
		for sx: float in [-1.0, 1.0]:
			CS().horn(K.s(k, "gloss"), at + Vector3(sx * 0.03 * s, 0.0, 0.0), Vector3(sx * 0.5, 1.0, 0.2), Vector3(-sx, 0.3, 0.0), 0.09 * s, 0.014 * s, Color("#d9cdb5"), Color("#2a1a16"))
	else:
		CS().torus(K.s(k, "gilt"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at), 0.05 * s, 0.008 * s, Color("#d8b65e"), 22, 6)


# The side of it that is worked at, facing +z, its foot's middle at the origin: a steel base with a drip tray and grate, a brass body on
# four feet, an enamel panel with two pressure gauges and a halo between them, three group heads with their portafilters, a steam wand each
# side with its valve, a bare cup tray on top inside a gallery rail.
static func _works(k: Dictionary, c: Dictionary) -> void:
	var o := Vector3.ZERO
	var hell: bool = c["hell"]
	var brass := K.s(k, "brass")
	var chrome := K.s(k, "chrome")
	var gloss := K.s(k, "gloss")
	var bcol: Color = c["brass"]
	var cc := Color(0.86, 0.87, 0.89) if not hell else Color(0.32, 0.3, 0.3)
	var fz := Basis(Vector3.RIGHT, PI * 0.5)   # (a lathe's up out of the front)
	# the base, the drip tray and its grate
	P.hbox(chrome, o + Vector3(0, 0.03, -0.02), Vector3(1.16, 0.06, 0.56), cc.darkened(0.1))
	P.hbox(chrome, o + Vector3(0, 0.065, 0.16), Vector3(1.0, 0.012, 0.2), Color(0.12, 0.12, 0.13))
	for i in 10:
		P.hbox(chrome, o + Vector3(-0.45 + i * 0.1, 0.076, 0.16), Vector3(0.022, 0.01, 0.19), cc)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			P.lathe(chrome, [[0.0, 0.06, cc], [0.032, 0.06], [0.024, 0.09], [0.024, 0.17], [0.0, 0.17]], o + Vector3(sx * 0.48, 0, -0.06 + sz * 0.15), 10)
	# the body and its panel
	P.sb(brass, o + Vector3(0, 0.35, -0.06), Vector3(1.1, 0.38, 0.42), 0.045, bcol)
	P.hbox(gloss, o + Vector3(0, 0.405, 0.152), Vector3(0.84, 0.17, 0.012), c["enamel"])
	for sx: float in [-1.0, 1.0]:
		var g := o + Vector3(sx * 0.27, 0.405, 0.158)
		P.into(chrome, Transform3D(fz, g), func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.05, 0.0, cc], [0.05, 0.022], [0.042, 0.027], [0.037, 0.019, Color(0.97, 0.96, 0.92)], [0.0, 0.019]], Vector3.ZERO, 20))
		P.hbox(K.s(k, "paint"), g + Vector3(sx * 0.006, 0.01, 0.021), Vector3(0.004, 0.032, 0.002), Color(0.75, 0.12, 0.1), Basis(Vector3.BACK, -sx * 0.5))
	_emblem(k, o + Vector3(0, 0.405, 0.16), 1.0, hell)
	# the group heads and portafilters
	for x: float in [-0.3, 0.0, 0.3]:
		P.into(chrome, Transform3D(fz, o + Vector3(x, 0.24, 0.14)), func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.0, 0.0, cc], [0.058, 0.0], [0.058, 0.07], [0.048, 0.09], [0.0, 0.09]], Vector3.ZERO, 16))
		P.lathe(chrome, [[0.0, 0.14, cc], [0.052, 0.14], [0.055, 0.15], [0.055, 0.186], [0.0, 0.186]], o + Vector3(x, 0, 0.2), 16)
		P.lathe(chrome, [[0.0, 0.104, cc], [0.03, 0.104], [0.045, 0.118], [0.05, 0.138], [0.0, 0.138]], o + Vector3(x, 0, 0.2), 16)
		DK.tube(chrome, [o + Vector3(x, 0.122, 0.245), o + Vector3(x, 0.112, 0.33)], 0.011, cc, 8)
		DK.tube(gloss, [o + Vector3(x, 0.112, 0.33), o + Vector3(x, 0.1, 0.45)], 0.017, Color(0.1, 0.08, 0.07), 10)
	# the steam wands and their valves
	for sx: float in [-1.0, 1.0]:
		P.into(chrome, Transform3D(fz, o + Vector3(sx * 0.49, 0.47, 0.145)), func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.0, 0.0, cc], [0.024, 0.0], [0.024, 0.03], [0.04, 0.04], [0.04, 0.07], [0.0, 0.075]], Vector3.ZERO, 14))
		DK.tube(chrome, [o + Vector3(sx * 0.49, 0.3, 0.13), o + Vector3(sx * 0.49, 0.3, 0.2), o + Vector3(sx * 0.52, 0.25, 0.24), o + Vector3(sx * 0.54, 0.16, 0.26),
				o + Vector3(sx * 0.54, 0.12, 0.26)], 0.008, cc, 8)
	# the cup tray on top (bare), its gallery rail
	P.hbox(chrome, o + Vector3(0, 0.545, -0.06), Vector3(1.0, 0.01, 0.36), cc)
	var rail := [o + Vector3(-0.5, 0.6, -0.24), o + Vector3(0.5, 0.6, -0.24), o + Vector3(0.5, 0.6, 0.12), o + Vector3(-0.5, 0.6, 0.12), o + Vector3(-0.5, 0.6, -0.24)]
	DK.tube(chrome, rail, 0.008, cc, 6)
	for i in 4:
		var p: Vector3 = rail[i]
		DK.tube(chrome, [p + Vector3(0, -0.052, 0), p], 0.008, cc, 6)


# Two crossed cards of steam (hc_steam), standing on `foot`, w wide and h tall.
static func _steam(k: Dictionary, foot: Vector3, w: float, h: float, tint: Color, phase: float) -> void:
	var st: SurfaceTool = CS().uv_st(k, "hc_steam")
	for ang: float in [0.6, 0.6 + PI * 0.5]:
		var ax := Vector3(cos(ang), 0.0, sin(ang)) * w * 0.5
		var n := Vector3(-sin(ang), 0.0, cos(ang))
		CS().uv_quad(st, foot - ax, foot + ax, foot + ax + Vector3.UP * h, foot - ax + Vector3.UP * h, n, Vector2(0, 0), Vector2(1, 1),
				Color(tint.r, tint.g, tint.b, phase))


# The kitchen corner, from the bakery's kit: the range under its hood, the three-bowl sink, the hand sink, a bare prep
# bench, the one-door refrigerator on the right wall.
static func _kitchen(k: Dictionary, _c: Dictionary) -> void:
	BK._place(k, BK.xf_at(Vector3(RANGE_X, FLOOR, -WALL_Z + 0.4), Vector3.BACK), ["steel", "iron", "chrome"], func(kk: Dictionary) -> void: BK.range_(kk))
	var hood_y := FLOOR + 1.95
	BK._place(k, BK.xf_at(Vector3(RANGE_X, hood_y, -WALL_Z + 0.5), Vector3.BACK), ["steel", "iron"], func(kk: Dictionary) -> void: BK.hood(kk, CEIL - hood_y - 0.48))
	BK._place(k, BK.xf_at(Vector3(SINK_X, FLOOR, -WALL_Z + 0.33), Vector3.BACK), ["polished"], func(kk: Dictionary) -> void: BK.sink(kk, 1.8))
	BK._place(k, BK.xf_at(Vector3(HAND_X, FLOOR, -WALL_Z + 0.012), Vector3.BACK), ["polished"], func(kk: Dictionary) -> void: BK.hand_sink(kk))
	BG.bench(K.s(k, "steel"), Vector3(BENCH_X, FLOOR, -WALL_Z + 0.33), Vector3(1.1, 0.9, 0.66))
	BK._place(k, BK.xf_at(Vector3(WALL_X - 0.42, FLOOR, FRIDGE_Z), Vector3.LEFT), ["steel", "iron", "chrome", "led_blue"], func(kk: Dictionary) -> void: BK.fridge(kk, 0.75, 1))


# Two bare shelves on the left wall behind the counter, on brackets.
static func _shelves(k: Dictionary, c: Dictionary) -> void:
	var wood := K.s(k, "paint")
	var br := K.s(k, "gilt") if not c["hell"] else K.s(k, "iron")
	var bc := Color("#d8b65e") if not c["hell"] else Color(0.14, 0.13, 0.12)
	var z0: float = SHELF_Z[0]
	var z1: float = SHELF_Z[1]
	for y: float in SHELF_Y:
		P.hbox(wood, Vector3(-WALL_X + 0.15, y - 0.0175, (z0 + z1) * 0.5), Vector3(0.3, 0.035, z1 - z0), c["shelf"])
		for z: float in [z0 + 0.18, z1 - 0.18]:
			P.hbox(br, Vector3(-WALL_X + 0.012, y - 0.11, z), Vector3(0.024, 0.15, 0.03), bc)
			P.hbox(br, Vector3(-WALL_X + 0.12, y - 0.047, z), Vector3(0.2, 0.024, 0.026), bc)


# The chalk menu over the sinks: a framed board, two columns with their titles, a chalk line between them.
static func _board(k: Dictionary, look: int, c: Dictionary) -> void:
	var paint := K.s(k, "paint")
	var x0: float = BOARD[0]
	var x1: float = BOARD[1]
	var y0: float = BOARD[2]
	var y1: float = BOARD[3]
	var z := -WALL_Z - 0.006
	P.hbox(paint, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z + 0.012), Vector3(x1 - x0, y1 - y0, 0.024), c["chalk_bg"])
	var fr: Color = c["chalk_frame"]
	var fm := K.s(k, "gilt") if look == 0 else K.s(k, "paint")
	P.hbox(fm, Vector3((x0 + x1) * 0.5, y1 + 0.025, z + 0.02), Vector3(x1 - x0 + 0.1, 0.05, 0.04), fr)
	P.hbox(fm, Vector3((x0 + x1) * 0.5, y0 - 0.025, z + 0.02), Vector3(x1 - x0 + 0.1, 0.05, 0.04), fr)
	for x: float in [x0 - 0.025, x1 + 0.025]:
		P.hbox(fm, Vector3(x, (y0 + y1) * 0.5, z + 0.023), Vector3(0.05, y1 - y0, 0.046), fr)
	var chalk: Color = c["chalk"]
	var title := Color("#f2d98a") if not c["hell"] else Color("#ff8a5a")
	var face := z + 0.0255
	var mid := (x0 + x1) * 0.5
	P.hbox(paint, Vector3(mid, (y0 + y1) * 0.5 - 0.04, face), Vector3(0.012, y1 - y0 - 0.3, 0.002), Color(chalk).darkened(0.2))
	var cols := [[MENU_A[1 if c["hell"] else 0], (x0 + mid) * 0.5], [MENU_B[look], (mid + x1) * 0.5]]
	for col: Array in cols:
		var lines: Array = col[0]
		var cx: float = col[1]
		CS().text(K.s(k, "gloss"), lines[0], Transform3D(Basis(), Vector3(cx, y1 - 0.2, face)), 0.11, 1.4, title)
		for i in range(1, lines.size()):
			CS().text(paint, lines[i], Transform3D(Basis(), Vector3(cx, y1 - 0.24 - i * 0.17, face)), 0.062, 1.42, chalk)


# A cloud pendant lamp (finish2_b10.gd: a heap of puffs, its underside glowing), a cord to a gilt rose on the ceiling.
static func _cloud(k: Dictionary, l: Vector3, c: Dictionary) -> void:
	var col: Color = c["cloud"]
	var into := F10.cloud_lamp(F10.bags(k), Vector3(l.x, LAMP_Y, l.z), LAMPS.find(l), Color(col.r, col.g, col.b, float(c["glow"]) / 4.0))
	var cord := Color(0.85, 0.82, 0.74) if not c["hell"] else Color(0.12, 0.1, 0.1)
	DK.tube(K.s(k, "paint"), [into, Vector3(l.x, CEIL - 0.02, l.z)], 0.006, cord, 6)
	P.lathe(K.s(k, "gilt") if not c["hell"] else K.s(k, "iron"), [[0.0, CEIL - 0.026, cord], [0.03, CEIL - 0.026], [0.07, CEIL - 0.01], [0.07, CEIL - 0.002], [0.0, CEIL - 0.002]],
			Vector3(l.x, 0, l.z), 16)
