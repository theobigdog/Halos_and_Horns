# The pawn shop's inside (pawn_shop.gd is the building; its header says what the shop is). build() gives the fixtures
# their boxes (collision and the flicker check see them), dress() their fine work: glass, bars, pegboard holes,
# lettering, lamps. Plan (x right, +z to the street; the linings' faces at x +-4.724, z +-3.724):
#   back left   the cashier's cage: a counter across with bars over it to the ceiling, a teller window with an arched
#               frame and a deal tray let through under the bars, a barred side screen and an open way in at its
#               right-hand end (no door: nothing looks usable unless it works);
#   back right  the back room behind two partitions, through a real panel door propped open, lit red (heaven: gold
#               or sky blue), with bare shelves; a caged red bulb and a sign over its door;
#   middle      two glass display counters either side of the way to the back (EMPTY: pawn goods are the map's props);
#   right wall  a third glass counter, two bare shelves over it and a "WE BUY" board;
#   left wall   a bare pegboard; back wall a bare pegboard under the "NO REFUNDS. EVER." board;
#   front left  a small neon in the window facing the street ("OPEN ETERNALLY").
# Shelves, counters and pegboards stay bare (Ted's Market rule: maps place the possessable props).
extends RefCounted

const K = preload("res://scripts/house_kit.gd")
const MS = preload("res://scripts/music_store.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")
const F2 = preload("res://scripts/finish2_b11.gd")   # (the claim board, the strip lights, the window sign: Dec 24)

const FLOOR := 0.15
const CEIL := 3.95
const WALL_X := 4.724    # the linings' finished faces
const WALL_Z := 3.724
const BACK := 3.712      # where a fixture's back stands against the back lining (1.2 cm off it)
const SIDE := 4.712      # ...and against a side lining
# the cage
const CAGE_X := -2.1     # the counter's right-hand end (the way in is from here to SIDE_X)
const SIDE_X := -1.15    # the barred side screen
const BARS_Z := -2.35    # the bars' plane over the counter
const COUNTER := [-2.65, -2.1, 1.0]   # z back, z front, the body's top (the top is 5 cm over it)
const TELLER := [-3.65, -3.05, 1.4]   # the teller window: x from, to, where its arch springs (radius half its width)
const RAILS_Y := [1.1, 2.3]           # the cage's rails (and one under the ceiling)
# the glass counters: [x0, x1, z0, z1, the staff's side (-1: -z, 0: none)]
const CASES := [[-3.7, -0.9, -0.35, 0.3, -1], [0.9, 2.9, -0.35, 0.3, -1], [3.98, 4.71, -0.75, 2.25, 0]]
const BASE_TOP := 0.47
const CASE_TOP := 1.0
# the back room
const PART_Z := -1.5     # the front partition's middle
const PART_X := 1.6      # the side partition's middle
const PART_T := 0.12
const BR_DOOR := [3.1, 0.9, 2.35]   # x, width, head
const SHELF_Y := [0.9, 1.5, 2.1]

const NO_REFUNDS := [["NO REFUNDS.", "EVER."], ["NO REFUNDS.", "EVER. (YOU'RE FORGIVEN)"], ["NO REFUNDS.", "EVER."], ["NO REFUNDS.", "EVER. (YOU'RE FORGIVEN)"]]
const CAGE_SIGN := ["CASH FOR SOULS", "BLESSINGS BOUGHT & SOLD", "CASH FOR SOULS", "BLESSINGS BOUGHT & SOLD"]
const BACK_SIGN := ["BACK ROOM", "THE VAULT", "BACK ROOM", "THE VAULT"]
const WE_BUY := ["WE BUY: GOLD  -  GUITARS  -  SOULS", "WE BUY: GOLD  -  HARPS  -  HALOS", "WE BUY: GOLD  -  GUITARS  -  SOULS", "WE BUY: GOLD  -  HARPS  -  HALOS"]
const CLAIM_SIGN := ["UNCLAIMED SOULS", "UNCLAIMED HALOS", "UNCLAIMED SOULS", "UNCLAIMED HALOS"]
const OPEN_SIGN := ["OPEN ETERNALLY", "OPEN FOREVER", "OPEN ETERNALLY", "OPEN FOREVER"]


static func back_door(look: int) -> Dictionary:
	var PS = load("res://scripts/pawn_shop.gd")
	var c: Dictionary = PS.pal(look, load("res://scripts/hollow_buildings.gd"))
	return DK.make({"at": Vector3(BR_DOOR[0], FLOOR, PART_Z), "along": Vector3.RIGHT, "out": Vector3.BACK, "wall": PART_T,
		"side": "part", "u": BR_DOOR[0], "w": BR_DOOR[1], "h": float(BR_DOOR[2]) - FLOOR, "style": "panel", "panels": 4, "leaves": 1,
		"hinge": 1.0, "swing": -1.0, "open": -1.0, "col": c["door"], "frame_col": c["frame"], "casing_col": c["frame"],
		"metal": c["metal"], "casing_in": [0.07, 0.025], "casing_out": [0.07, 0.025], "clear": [0.03, 0.03]})


static func build(b, look: int, HB) -> void:
	var PS = load("res://scripts/pawn_shop.gd")
	var c: Dictionary = PS.pal(look, HB)
	var fix: Color = c["fix"]
	var metal_col: Color = c["bars"]
	# ---- the cage's counter: body, kick, top
	var x0 := -SIDE
	b.ab(MS.PAINT_CLEAN, Vector3(x0, FLOOR + 0.1, COUNTER[0]), Vector3(CAGE_X, COUNTER[2], COUNTER[1]), fix)
	b.ab(MS.PAINT_CLEAN, Vector3(x0 + 0.01, FLOOR, COUNTER[0] + 0.05), Vector3(CAGE_X - 0.05, FLOOR + 0.1, COUNTER[1] - 0.05), Color(fix).darkened(0.35), false)
	b.ab(c["top_m"], Vector3(x0, COUNTER[2], COUNTER[0] - 0.04), Vector3(CAGE_X + 0.02, COUNTER[2] + 0.05, COUNTER[1] + 0.09), c["top"])
	# ---- the cage's frame: posts floor to ceiling, rails between (thinner, so every end is inside a post; the side's
	# rails 3 cm higher than the front's), then the bars' boxes to bump into (the teller window left open)
	var posts := [Vector2(-4.69, BARS_Z), Vector2(CAGE_X, BARS_Z), Vector2(SIDE_X, BARS_Z), Vector2(SIDE_X, -3.69)]
	for p: Vector2 in posts:
		b.ab(HB.IRON, Vector3(p.x - 0.03, FLOOR - 0.02, p.y - 0.03), Vector3(p.x + 0.03, CEIL + 0.01, p.y + 0.03), metal_col)
	var fr := func(xa: float, xb: float, y: float) -> void:
		b.ab(HB.IRON, Vector3(xa, y - 0.02, BARS_Z - 0.02), Vector3(xb, y + 0.02, BARS_Z + 0.02), metal_col)
	fr.call(-4.67, TELLER[0] - 0.02, RAILS_Y[0])
	fr.call(TELLER[1] + 0.02, CAGE_X - 0.02, RAILS_Y[0])
	fr.call(-4.67, SIDE_X - 0.02, RAILS_Y[1])
	fr.call(-4.67, SIDE_X - 0.02, CEIL - 0.06)
	for y: float in [0.17, RAILS_Y[0] + 0.03, RAILS_Y[1] + 0.03, CEIL - 0.03]:
		b.ab(HB.IRON, Vector3(SIDE_X - 0.02, y - 0.02, -3.67), Vector3(SIDE_X + 0.02, y + 0.02, BARS_Z - 0.02), metal_col)
	var top_y: float = TELLER[2] + (TELLER[1] - TELLER[0]) * 0.5
	b.cbox(Vector3((-4.69 + TELLER[0]) * 0.5, (RAILS_Y[0] + CEIL) * 0.5, BARS_Z), Vector3(TELLER[0] + 4.69, CEIL - RAILS_Y[0], 0.03))
	b.cbox(Vector3((TELLER[1] + CAGE_X) * 0.5, (RAILS_Y[0] + CEIL) * 0.5, BARS_Z), Vector3(CAGE_X - TELLER[1], CEIL - RAILS_Y[0], 0.03))
	b.cbox(Vector3((TELLER[0] + TELLER[1]) * 0.5, (top_y + CEIL) * 0.5, BARS_Z), Vector3(TELLER[1] - TELLER[0], CEIL - top_y, 0.03))
	b.cbox(Vector3((CAGE_X + SIDE_X) * 0.5, (RAILS_Y[1] + CEIL) * 0.5, BARS_Z), Vector3(SIDE_X - CAGE_X, CEIL - RAILS_Y[1], 0.03))
	b.cbox(Vector3(SIDE_X, (FLOOR + CEIL) * 0.5, (-3.69 + BARS_Z) * 0.5), Vector3(0.03, CEIL - FLOOR, BARS_Z + 3.69))
	# ---- the glass counters: a base cabinet (its kick set back), the glass part a box to bump into (dress() glazes it)
	for cs: Array in CASES:
		b.ab(MS.PAINT_CLEAN, Vector3(cs[0], FLOOR + 0.08, cs[2]), Vector3(cs[1], BASE_TOP, cs[3]), fix)
		b.ab(MS.PAINT_CLEAN, Vector3(float(cs[0]) + 0.05, FLOOR, float(cs[2]) + 0.05), Vector3(float(cs[1]) - 0.05, FLOOR + 0.08, float(cs[3]) - 0.05), Color(fix).darkened(0.35), false)
		b.solid(Vector3(cs[0], BASE_TOP, cs[2]), Vector3(cs[1], CASE_TOP, cs[3]))
	# ---- the right wall: two bare shelves on standards over the third counter, and the WE BUY board over them
	for z: float in [-0.62, 2.12]:
		b.ab(HB.IRON, Vector3(SIDE - 0.025, 1.2, z - 0.015), Vector3(SIDE, 2.3, z + 0.015), Color(0.2, 0.2, 0.21))
	for y: float in [1.55, 2.05]:
		b.ab(HB.TIMBER, Vector3(SIDE - 0.32, y - 0.03, -0.68), Vector3(SIDE - 0.03, y, 2.18), c["top"])
	b.ab(MS.PAINT_CLEAN, Vector3(SIDE - 0.02, 2.42, -0.6), Vector3(SIDE, 2.95, 2.1), c["board"], false)
	# ---- the pegboards: left wall, and the back wall under the NO REFUNDS board
	b.ab(MS.PAINT_CLEAN, Vector3(-SIDE, 0.95, -1.95), Vector3(-SIDE + 0.02, 2.45, 0.35), _peg_col(look), false)
	b.solid(Vector3(-SIDE, 0.95, -1.95), Vector3(-SIDE + 0.02, 2.45, 0.35))
	b.ab(MS.PAINT_CLEAN, Vector3(-0.9, 0.95, -BACK), Vector3(1.35, 2.45, -BACK + 0.02), _peg_col(look), false)
	b.solid(Vector3(-0.9, 0.95, -BACK), Vector3(1.35, 2.45, -BACK + 0.02))
	b.ab(MS.PAINT_CLEAN, Vector3(-0.75, 2.62, -BACK), Vector3(1.2, 3.32, -BACK + 0.025), c["board"], false)
	# ---- the back room: two partitions (the front one's door is DoorKit's), bare shelves on the back wall
	var bd := back_door(look)
	b.wall(c["in_m"], 0, PART_Z, PART_X, 4.737, FLOOR - 0.01, CEIL + 0.03, PART_T,
			[HB._op(BR_DOOR[0], BR_DOOR[1], FLOOR - 0.01, BR_DOOR[2], "hole")], c["inner"])
	b.wall(c["in_m"], 1, PART_X, -3.77, PART_Z, FLOOR - 0.02, CEIL + 0.04, PART_T, [], c["inner"])
	# (a baseboard and a cornice on both, as on the shop's own walls: Dec 24)
	var xa := PART_X - PART_T * 0.5
	var xb := PART_X + PART_T * 0.5
	var za := PART_Z + PART_T * 0.5
	var zb := PART_Z - PART_T * 0.5
	var door := [float(BR_DOOR[0]) - float(BR_DOOR[1]) * 0.5 - 0.095, float(BR_DOOR[0]) + float(BR_DOOR[1]) * 0.5 + 0.095]   # (2 mm into its casing)
	for e: Array in [[FLOOR - 0.01, FLOOR + 0.12, 0.028], [CEIL - 0.12, CEIL - 0.01, 0.022]]:
		var low := float(e[0]) < 1.0
		var o: float = e[2]
		# (4 mm between the walls' own, the side's and the front's, up, down and round the corner: no two faces in one plane)
		var d := -0.004 if low else 0.004
		var y0 := float(e[0]) + (-0.01 if low else d)   # (below the partitions' own feet)
		var y1 := float(e[1]) + d
		b.ab(MS.PAINT, Vector3(xa - o, y0, -3.7), Vector3(xa + 0.02, y1, za - 0.02), c["skirt"], false)
		b.ab(MS.PAINT, Vector3(xb - 0.02, y0, -3.7), Vector3(xb + o, y1, zb + 0.02), c["skirt"], false)
		for r: Array in ([[xa - o - 0.004, door[0]], [door[1], 4.71]] if low else [[xa - o - 0.004, 4.71]]):
			b.ab(MS.PAINT, Vector3(r[0], y0 + d, za - 0.02), Vector3(r[1], y1 + d, za + o), c["skirt"], false)
		for r: Array in ([[xb + o, door[0]], [door[1], 4.71]] if low else [[xb + o, 4.71]]):
			b.ab(MS.PAINT, Vector3(r[0], y0 + d, zb - o), Vector3(r[1], y1 + d, zb + 0.016), c["skirt"], false)
	# (a corner board over the seam where the two meet)
	b.ab(MS.PAINT, Vector3(xa - 0.009, FLOOR + 0.1, za - 0.075), Vector3(xa + 0.075, CEIL - 0.1, za + 0.009), c["skirt"], false)
	DK.collide(b, bd)
	for x: float in [1.74, 4.62]:
		b.ab(HB.TIMBER, Vector3(x - 0.02, FLOOR, -BACK), Vector3(x + 0.02, 2.25, -3.35), c["top"])
	for y: float in SHELF_Y:
		b.ab(HB.TIMBER, Vector3(1.76, y - 0.03, -BACK + 0.01), Vector3(4.6, y, -3.37), c["top"])


static func _peg_col(look: int) -> Color:
	return [Color("#8a6a4a"), Color("#f2efe6"), Color("#6a4a3a"), Color("#e8eef4")][look]


# ---------------------------------------------------------------- the fine work

# (fine: finish2_b11.gd's own buckets)
static func dress(k: Dictionary, look: int, c: Dictionary, fine: Dictionary) -> void:
	var PS = load("res://scripts/pawn_shop.gd")
	DK.draw(k, back_door(look))
	_cage(k, look, c, PS)
	for cs: Array in CASES:
		_glass_case(k, c, cs)
	_pegboards(k, look)
	_signs(k, look, c, PS)
	_lamps(k, look, c, fine)
	_back_room(k, look, c)
	_open_sign(k, look, c, PS, fine)
	# the claim board on the back room's side, level with the pegboard beside it
	var say := func(txt: String, xf: Transform3D, h: float, fit: float, col: Color) -> void: PS.text(K.s(k, "gloss"), txt, xf, h, fit, col)
	F2.claim_board(fine, Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(PART_X - PART_T * 0.5, 1.7, -2.55)), 1.72, 1.5, CLAIM_SIGN[look], c, _peg_col(look).darkened(0.12), say)


# The cage: round bars between the rails (stopping under the teller window's arch), the arch's frame, the deal tray
# let through under the bars, the name plate over the window.
static func _cage(k: Dictionary, look: int, c: Dictionary, PS) -> void:
	var bm := K.s(k, c["bars_m"])
	var bc: Color = c["bars"]
	var r := 0.011
	var rr: float = (TELLER[1] - TELLER[0]) * 0.5
	var mid: float = (TELLER[0] + TELLER[1]) * 0.5
	var x := -4.6
	while x < CAGE_X - 0.05:
		var y0: float = RAILS_Y[0]
		if x > TELLER[0] and x < TELLER[1]:
			y0 = TELLER[2] + sqrt(maxf(rr * rr - pow(x - mid, 2.0), 0.0)) + 0.01
		DK.tube(bm, [Vector3(x, y0, BARS_Z), Vector3(x, CEIL - 0.04, BARS_Z)], r, bc, 6)
		x += 0.11
	x = CAGE_X + 0.1
	while x < SIDE_X - 0.05:
		DK.tube(bm, [Vector3(x, RAILS_Y[1], BARS_Z), Vector3(x, CEIL - 0.04, BARS_Z)], r, bc, 6)
		x += 0.11
	var z := -3.6
	while z < BARS_Z - 0.05:
		DK.tube(bm, [Vector3(SIDE_X, 0.17, z), Vector3(SIDE_X, CEIL - 0.03, z)], r, bc, 6)
		z += 0.11
	# the teller window's frame: up the sides, round the arch
	var path := [Vector3(TELLER[0], RAILS_Y[0], BARS_Z), Vector3(TELLER[0], TELLER[2], BARS_Z)]
	for i in range(1, 12):
		var a := PI - PI * i / 12.0
		path.append(Vector3(mid + cos(a) * rr, TELLER[2] + sin(a) * rr, BARS_Z))
	path.append(Vector3(TELLER[1], TELLER[2], BARS_Z))
	path.append(Vector3(TELLER[1], RAILS_Y[0], BARS_Z))
	DK.tube(K.s(k, "brass" if not PS.holy(look) else "gilt"), path, 0.022, Color(0.7, 0.55, 0.3) if not PS.holy(look) else Color("#d8b65e"), 8)
	# the deal tray: a shallow steel dish across the counter top, under the bars
	var steel := K.s(k, "steel")
	var tc := Vector3(mid, COUNTER[2] + 0.05, BARS_Z)
	var sc := Color(0.62, 0.64, 0.66)
	P.hbox(steel, tc + Vector3(0, 0.004, 0), Vector3(0.44, 0.008, 0.36), sc)
	for sx: float in [-1.0, 1.0]:
		P.hbox(steel, tc + Vector3(sx * 0.215, 0.018, 0), Vector3(0.01, 0.028, 0.36), sc)
	for sz: float in [-1.0, 1.0]:
		P.hbox(steel, tc + Vector3(0, 0.018, sz * 0.175), Vector3(0.42, 0.028, 0.01), sc)
	# the plate on the bars over the window
	var pc := Vector3(-3.35, 2.62, BARS_Z + 0.02)
	P.hbox(K.s(k, "paint"), pc, Vector3(1.9, 0.36, 0.01), c["board"])
	P.hbox(bm, pc + Vector3(0, 0, -0.003), Vector3(1.96, 0.42, 0.012), bc)
	PS.text(K.s(k, "gloss"), CAGE_SIGN[look], Transform3D(Basis(), pc + Vector3(0, -0.07, 0.0065)), 0.15, 1.75, c["ink"])


# A glass counter: corner posts and rails, glass round its sides and over its top, a glass shelf in it, felt on its
# deck, a trim strip along the base's top edge, and sliding glass doors on the staff's side.
static func _glass_case(k: Dictionary, c: Dictionary, cs: Array) -> void:
	var x0: float = cs[0]
	var x1: float = cs[1]
	var z0: float = cs[2]
	var z1: float = cs[3]
	var y0 := BASE_TOP
	var y1 := CASE_TOP
	var mm := K.s(k, c["bars_m"])
	var mc: Color = c["bars"]
	var DG: GDScript = load("res://scripts/display_goods.gd")   # (clear glass: Dec 23)
	var xm := (x0 + x1) * 0.5
	var zm := (z0 + z1) * 0.5
	var hy := (y0 + y1) * 0.5
	for px: float in [x0 + 0.013, x1 - 0.013]:
		for pz: float in [z0 + 0.013, z1 - 0.013]:
			P.hbox(mm, Vector3(px, hy, pz), Vector3(0.026, y1 - y0, 0.026), mc)
	for y: float in [y0 + 0.012, y1 - 0.012]:
		for pz: float in [z0 + 0.013, z1 - 0.013]:
			P.hbox(mm, Vector3(xm, y, pz), Vector3(x1 - x0 - 0.008, 0.022, 0.022), mc)
		for px: float in [x0 + 0.013, x1 - 0.013]:
			P.hbox(mm, Vector3(px, y, zm), Vector3(0.022, 0.022, z1 - z0 - 0.008), mc)
	# the glass: top, ends, the customers' side, the staff's side as two sliding panes (or plain)
	DG.slab(k, Vector3(xm, y1 - 0.012, zm), Vector3(x1 - x0 - 0.04, 0.008, z1 - z0 - 0.04))
	for px: float in [x0 + 0.013, x1 - 0.013]:
		DG.slab(k, Vector3(px, hy, zm), Vector3(0.006, y1 - y0 - 0.046, z1 - z0 - 0.04))
	DG.slab(k, Vector3(xm, hy, z1 - 0.013), Vector3(x1 - x0 - 0.04, y1 - y0 - 0.046, 0.006))
	if int(cs[4]) == 0:
		DG.slab(k, Vector3(xm, hy, z0 + 0.013), Vector3(x1 - x0 - 0.04, y1 - y0 - 0.046, 0.006))
	else:
		var w := (x1 - x0 - 0.04) * 0.5 + 0.04
		for i in 2:
			var cx := x0 + 0.02 + w * 0.5 if i == 0 else x1 - 0.02 - w * 0.5
			var pz := z0 + 0.008 + 0.01 * i
			DG.slab(k, Vector3(cx, hy, pz), Vector3(w, y1 - y0 - 0.05, 0.005))
			P.hbox(K.s(k, "steel"), Vector3(cx + (0.4 if i == 0 else -0.4) * w, hy, pz - 0.006), Vector3(0.012, 0.07, 0.006), Color(0.6, 0.62, 0.64))
	# the glass shelf on four small brackets, the felt deck, the trim strip
	var sy := 0.745
	DG.slab(k, Vector3(xm, sy, zm), Vector3(x1 - x0 - 0.1, 0.008, z1 - z0 - 0.12), true)
	for px: float in [x0 + 0.035, x1 - 0.035]:
		for pz: float in [zm - (z1 - z0) * 0.3, zm + (z1 - z0) * 0.3]:
			P.hbox(mm, Vector3(px, sy - 0.012, pz), Vector3(0.02, 0.016, 0.03), mc)
	P.hbox(K.s(k, "cloth"), Vector3(xm, y0 + 0.004, zm), Vector3(x1 - x0 - 0.05, 0.006, z1 - z0 - 0.05), c["felt"])
	P.hbox(mm, Vector3(xm, y0 - 0.014, z1 + 0.004), Vector3(x1 - x0 - 0.01, 0.02, 0.008), mc)


# Pegboard holes: dark dots a hair proud of each board's face (bare: hooks are props).
static func _pegboards(k: Dictionary, look: int) -> void:
	var dots := K.s(k, "paint")
	var hole := _peg_col(look).darkened(0.65)
	var fx := -SIDE + 0.0255
	var z := -1.85
	while z < 0.3:
		var y := 1.05
		while y < 2.4:
			CP._quad(dots, Vector3(fx, y - 0.007, z - 0.007), Vector3(fx, y - 0.007, z + 0.007), Vector3(fx, y + 0.007, z + 0.007), Vector3(fx, y + 0.007, z - 0.007), hole, Vector3.RIGHT)
			y += 0.1
		z += 0.1
	var fz := -BACK + 0.0255
	var x := -0.8
	while x < 1.3:
		var y := 1.05
		while y < 2.4:
			CP._quad(dots, Vector3(x - 0.007, y - 0.007, fz), Vector3(x + 0.007, y - 0.007, fz), Vector3(x + 0.007, y + 0.007, fz), Vector3(x - 0.007, y + 0.007, fz), hole, Vector3.BACK)
			y += 0.1
		x += 0.1
	# a frame round each board
	var fc := _peg_col(look).darkened(0.3)
	var paint := K.s(k, "paint")
	for e: Array in [[Vector3(-SIDE + 0.012, 0.95, -0.8), Vector3(0.03, 0.03, 2.34)], [Vector3(-SIDE + 0.012, 2.45, -0.8), Vector3(0.03, 0.03, 2.34)],
			[Vector3(-SIDE + 0.012, 1.7, -1.95), Vector3(0.032, 1.54, 0.03)], [Vector3(-SIDE + 0.012, 1.7, 0.35), Vector3(0.032, 1.54, 0.03)]]:
		P.hbox(paint, e[0], e[1], fc)
	for e: Array in [[Vector3(0.225, 0.95, -BACK + 0.012), Vector3(2.29, 0.03, 0.03)], [Vector3(0.225, 2.45, -BACK + 0.012), Vector3(2.29, 0.03, 0.03)],
			[Vector3(-0.9, 1.7, -BACK + 0.012), Vector3(0.03, 1.54, 0.032)], [Vector3(1.35, 1.7, -BACK + 0.012), Vector3(0.03, 1.54, 0.032)]]:
		P.hbox(paint, e[0], e[1], fc)


# The NO REFUNDS board, the WE BUY board, the back room's sign; the shelves' brackets.
static func _signs(k: Dictionary, look: int, c: Dictionary, PS) -> void:
	var ink: Color = c["ink"]
	var st := K.s(k, "gloss")
	var lines: Array = NO_REFUNDS[look]
	PS.text(st, lines[0], Transform3D(Basis(), Vector3(0.225, 3.05, -BACK + 0.031)), 0.2, 1.75, ink)
	PS.text(st, lines[1], Transform3D(Basis(), Vector3(0.225, 2.72, -BACK + 0.031)), 0.24 if lines[1] == "EVER." else 0.13, 1.75, ink)
	# a border on the board
	var paint := K.s(k, "paint")
	for e: Array in [[Vector3(0.225, 2.6, -BACK + 0.014), Vector3(1.99, 0.04, 0.038)], [Vector3(0.225, 3.34, -BACK + 0.014), Vector3(1.99, 0.04, 0.038)],
			[Vector3(-0.77, 2.97, -BACK + 0.014), Vector3(0.04, 0.78, 0.04)], [Vector3(1.22, 2.97, -BACK + 0.014), Vector3(0.04, 0.78, 0.04)]]:
		P.hbox(paint, e[0], e[1], c["edge"])
	# WE BUY on the right wall (facing -x)
	var left := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)
	PS.text(st, WE_BUY[look], Transform3D(left, Vector3(SIDE - 0.026, 2.62, 0.75)), 0.15, 2.5, ink)
	# the shelves' brackets
	var iron := K.s(k, "iron")
	for z: float in [-0.62, 2.12]:
		for y: float in [1.55, 2.05]:
			P.hbox(iron, Vector3(SIDE - 0.16, y - 0.06, z), Vector3(0.24, 0.07, 0.012), Color(0.2, 0.2, 0.21))
	# the back room's sign over its door, on the partition's shop face
	var sc := Vector3(BR_DOOR[0], 2.62, PART_Z + PART_T * 0.5 + 0.009)
	P.hbox(paint, sc, Vector3(0.78, 0.2, 0.014), c["board"])
	PS.text(st, BACK_SIGN[look], Transform3D(Basis(), sc + Vector3(0, -0.045, 0.0085)), 0.1, 0.7, ink)


# Strip lights under the ceiling: their tubes glow steadily (pw_neon, as seen at most 0.86).
static func _lamps(k: Dictionary, look: int, c: Dictionary, fine: Dictionary) -> void:
	var glow: Color = [Color(1.0, 0.9, 0.78, 1.0), Color(1.0, 0.98, 0.92, 1.0), Color(1.0, 0.88, 0.74, 1.0), Color(0.94, 0.97, 1.0, 1.0)][look]
	var hc: Color = Color(c["bars"]).lerp(Color(0.85, 0.85, 0.85), 0.3)
	for at: Vector3 in [Vector3(-2.3, 0, 1.4), Vector3(1.4, 0, 1.4), Vector3(-0.1, 0, -1.0), Vector3(-2.9, 0, -2.95)]:
		F2.strip_light(fine, K.s(k, "pw_neon"), Vector3(at.x, CEIL, at.z), 1.24, 0.2, glow, hc)


# The back room's light: a bare bulb in a wire cage over the door (shop side) and one hanging inside (steady).
static func _back_room(k: Dictionary, look: int, c: Dictionary) -> void:
	var bl: Color = c["back_light"]
	var bulb := Color(bl, 1.0)
	var iron := K.s(k, "iron")
	var ic := Color(0.15, 0.14, 0.14)
	for at: Vector3 in [Vector3(BR_DOOR[0], 2.98, PART_Z + PART_T * 0.5 + 0.13), Vector3(3.2, 2.9, -2.7)]:
		P.blob(K.s(k, "pw_neon"), at - Vector3.UP * 0.06, Vector3(0.05, 0.06, 0.05), bulb, 0.0, 0.0, bulb, 6)
		P.lathe(iron, [[0.0, 0.08, ic], [0.035, 0.08], [0.035, 0.11], [0.0, 0.11]], at - Vector3.UP * 0.02, 10)
		for i in 6:
			var a := TAU * i / 6.0
			var o := Vector3(cos(a), 0, sin(a))
			DK.tube(iron, [at + Vector3.UP * 0.06 + o * 0.03, at + o * 0.085, at - Vector3.UP * 0.07 + o * 0.075, at - Vector3.UP * 0.11], 0.004, ic, 4, false, false)
	# the shop-side bulb's arm back to the partition; the inside one's flex to the ceiling
	var a0 := Vector3(BR_DOOR[0], 3.07, PART_Z + PART_T * 0.5 + 0.13)
	DK.tube(iron, [a0, a0 + Vector3(0, 0.06, 0), Vector3(BR_DOOR[0], 3.13, PART_Z + PART_T * 0.5 + 0.005)], 0.009, ic, 6)
	DK.tube(iron, [Vector3(3.2, 2.99, -2.7), Vector3(3.2, CEIL + 0.005, -2.7)], 0.006, ic, 5)


# The small neon in the left shop window, hung on two chains facing the street.
static func _open_sign(k: Dictionary, look: int, c: Dictionary, _PS, fine: Dictionary) -> void:
	var at := Vector3(-3.3, 1.95, 3.62)
	var neon := K.s(k, "pw_neon")
	var TF = load("res://scripts/town_fronts.gd")
	F2.open_sign(fine, at, 1.05, 0.3, c["backer"], 0.4, CEIL, [Vector2(-0.44, -0.12), Vector2(0.44, -0.12), Vector2(-0.46, 0.09), Vector2(0.46, 0.09)])
	TF._text_flat(neon, OPEN_SIGN[look], at + Vector3(0, -0.055, 0.012), 0.11, 0.9, Color(c["neon2"], 0.3))
	var loop := []
	for p: Vector2 in [Vector2(-0.49, -0.12), Vector2(0.49, -0.12), Vector2(0.49, 0.12), Vector2(-0.49, 0.12), Vector2(-0.49, -0.12)]:
		loop.append(at + Vector3(p.x, p.y, 0.02))
	for i in 4:   # (four straight tubes, capped: one tube round square corners pinches inside out)
		DK.tube(neon, [loop[i], loop[i + 1]], 0.006, Color(c["neon"], 1.0), 5)
	for sx: float in [-1.0, 1.0]:
		DK.tube(K.s(k, "steel"), [at + Vector3(sx * 0.4, 0.15, 0), Vector3(at.x + sx * 0.4, CEIL + 0.005, at.z)], 0.004, Color(0.6, 0.62, 0.64), 4)
