# The angel school's inside, the fine work (classroom.gd is the building). Downstairs a classroom for reading,
# writing and sums; upstairs one for the angel lessons. Both kept spotless and bright: whiteboards with the day's
# lessons in the teachers' own hand (pictures written a letter at a time with a pen's wobble, not set in a font:
# assets/textures/angel_school/board_*.png), bulletin boards of hand-written postings, desks for two with their
# chairs (the backs carried on posts that run on down to be the back legs), books with their page blocks showing,
# fluorescent fittings with louvres, tubes and lampholders downstairs, halo-ring lamps upstairs. And what children
# leave behind: gum under the desks; upstairs paper aeroplanes with little feathered wings, stray feathers, the
# halo ring-toss game someone set up under the "NO halo tossing indoors!!" rule. In the hall: the balustrades, a
# banner and a framed picture of the chapel's relic, a request about flapping.
extends RefCounted

const C = preload("res://scripts/classroom.gd")
const O = preload("res://scripts/angel_school_outside.gd")
const K = preload("res://scripts/demon_den.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const XS = preload("res://scripts/angel_school_extras.gd")
const LT = preload("res://scripts/angel_school_lettering.gd")

const STEEL := Color(0.72, 0.74, 0.77)
const WHITE := Color(0.97, 0.965, 0.95)
const SEATS := [Color("#e8483c"), Color("#2f86d6"), Color("#f2b630"), Color("#3fae64"), Color("#9a5ad0"), Color("#f27a2c")]
const BOOKS := [Color("#c0392b"), Color("#2e6da4"), Color("#e2b33c"), Color("#3e8e5a"), Color("#8e5aa8"), Color("#e07b39"), Color("#2f8a8a"), Color("#d95f8a")]
const PENCILS := [Color("#f2c230"), Color("#d33"), Color("#36c"), Color("#2a2"), Color("#e90")]
const SHELF := [4.62, 5.72]    # the bookshelf downstairs, against the front wall (x)
const TABLE := Vector3(2.9, 0.0, 2.2)   # the reading table downstairs (y: the floor)
const HARP := Vector3(5.05, 0.0, 1.85)   # (moved back to make room for the harp seat in front of it: as_new)
const TOSS := Vector3(-1.75, 0.0, 3.0)  # the halo toss board, against the front wall upstairs
const UP_DESK_X := [0.0, 2.6]   # upstairs: fewer desks, room to fly about (downstairs: C.DESK_X)
const POUFS := [Vector3(2.3, 0.0, 2.55), Vector3(3.15, 0.0, 2.75), Vector3(2.75, 0.0, 1.95)]
# where each posting lies in postings.png (pixels: x, y, w, h)
const CARDS := {"spelling": [0, 0, 256, 384], "math": [256, 0, 256, 384], "star": [512, 0, 256, 192], "menu": [768, 0, 256, 384],
		"lost": [512, 192, 256, 192], "rules": [0, 384, 256, 384], "clouds": [256, 384, 512, 256], "polish": [768, 384, 256, 256],
		"harp": [256, 640, 256, 384], "flap": [0, 768, 256, 256], "note": [512, 640, 256, 192], "choir": [768, 640, 256, 192], "read": [512, 832, 512, 192]}
const CARD_M := 0.0012   # metres to a pixel
# the bookshelf's sets, a list a shelf (bottom first): [colour (BOOKS), how many, thickness, height, depth, lettering]
# (the lettering style: book()'s `style`; every spine's title is a Label3D up it: `titles`)
const SHELF_SETS := [
	[[1, 12, 0.045, 0.31, 0.24, 3], [0, 3, 0.06, 0.3, 0.25, 4], [3, 4, 0.045, 0.27, 0.22, 0]],
	[[5, 2, 0.055, 0.28, 0.23, 4], [4, 8, 0.035, 0.26, 0.21, 1], [2, 6, 0.04, 0.25, 0.2, 0], [6, 7, 0.035, 0.24, 0.2, 3]],
	[[0, 10, 0.03, 0.23, 0.19, 1], [7, 8, 0.032, 0.21, 0.18, 0], [1, 6, 0.04, 0.2, 0.2, 2]],
]
# Every title is a picture (Ted, Dec 14: the spines were "way too uniform. Some of it should be pretty"): each set in a
# face of its own (engraved capitals, a calligraphic hand, blackletter, copperplate, a storybook face...), baked by
# tools/make_angel_school_writing.py into spines.png; angel_school_lettering.gd (generated) says where each lies.
# Where a style's title runs up the spine (shares of the height) and in what: [from, to, ink (false: gilt)]
const SPINE_TEXT := {0: [0.14, 0.83, false], 1: [0.52, 0.84, true], 2: [0.47, 0.84, false], 3: [0.3, 0.93, false], 4: [0.13, 0.87, false]}
const GILT_INK := Color(1.0, 0.86, 0.5)
const DARK_INK := Color(0.16, 0.12, 0.1)
# the sheets on the pupils' desks (by floor and desk number): papers.png's [left page, right page]
const EXERCISES := {"0_1": ["sums_l", "sums_r"], "0_2": ["spell_l", "spell_r"], "0_5": ["grow_l", "grow_r"], "1_2": ["pen_l", "pen_r"], "1_3": ["fly_l", "fly_r"]}


static func _floors() -> Array:
	return [C.F1, C.F2]


static func _desk_x(fi: int) -> Array:
	return C.DESK_X if fi == 0 else UP_DESK_X


# What you bump into, inside (the drawn furniture is dress()'s; each box here stands where its piece does).
static func build(b, _look: int, _HB) -> void:
	for fi in 2:
		var f: float = _floors()[fi]
		for z: float in C.DESK_Z:
			for x: float in _desk_x(fi):
				b.cbox(Vector3(x, f + 0.715, z), Vector3(1.3, 0.04, 0.56))
				for sx: float in [-1.0, 1.0]:
					for sz: float in [-1.0, 1.0]:
						b.cbox(Vector3(x + sx * 0.6, f + 0.35, z + sz * 0.23), Vector3(0.04, 0.7, 0.04))
					b.cbox(Vector3(x + sx * 0.33, f + 0.235, z + 0.58), Vector3(0.42, 0.47, 0.4))
					b.cbox(Vector3(x + sx * 0.33, f + 0.66, z + 0.79), Vector3(0.42, 0.4, 0.05))
	var t := C.TEACHER + Vector3(0, C.F1, 0)
	b.cbox(t + Vector3(0, 0.39, 0), Vector3(1.6, 0.78, 0.8))
	b.cbox(t + Vector3(0, 0.25, -0.75), Vector3(0.5, 0.5, 0.46))
	b.cbox(Vector3((SHELF[0] + SHELF[1]) * 0.5, C.F1 + 0.65, C.FZ - C.T - 0.19), Vector3(SHELF[1] - SHELF[0], 1.3, 0.36))
	b.cbox(TABLE + Vector3(0, C.F1 + 0.36, 0), Vector3(1.1, 0.72, 1.1))
	# upstairs: the lectern, the harp, the toss board, the cloud poufs
	var l := C.TEACHER + Vector3(0, C.F2, 0)
	b.cbox(l + Vector3(0, 0.6, 0), Vector3(0.7, 1.2, 0.55))
	b.cbox(HARP + Vector3(0, C.F2 + 0.85, 0), Vector3(0.36, 1.7, 0.95))
	b.cbox(Vector3(5.05, C.F2 + 0.26, 2.6), Vector3(0.6, 0.52, 0.44))   # (the harp seat)
	b.cbox(TOSS + Vector3(0, C.F2 + 0.55, -0.06), Vector3(0.9, 1.1, 0.25))
	for p: Vector3 in POUFS:
		b.cbox(p + Vector3(0, C.F2 + 0.22, 0), Vector3(0.75, 0.44, 0.7))


static func dress(k: Dictionary, look: int) -> void:
	var gold: Color = C.gild(look)
	for fi in 2:
		var f: float = _floors()[fi]
		_whiteboard(k, f, fi, gold)
		_bulletin(k, f, fi)
		XS.clock(k, Vector3(C.PX + C.PT * 0.5, f + 2.55, -0.9), Vector3.RIGHT, gold)
		var n := 0
		for z: float in C.DESK_Z:
			for x: float in _desk_x(fi):
				_desk(k, Vector3(x, f, z), fi, n, look, gold)
				n += 1
	_alphabet(k)
	_teacher(k, gold)
	_bookshelf(k)
	_titles(k)
	_reading_table(k)
	_hooks(k)
	for x: float in [-0.6, 1.6, 3.8]:
		for z: float in [-2.6, 0.1]:
			_fluorescent(k, Vector3(x, C.SLAB - 0.04, z))
	# upstairs
	_sky(k)
	for z: float in [-2.2, 0.6]:
		_halo_lamp(k, Vector3(1.3, C.CEIL, z), 0.55, gold)
	_lectern(k, gold)
	_harp(k, gold)
	_toss(k, gold)
	_poufs(k)
	XS.harp_seat(k, Vector3(5.05, C.F2, 2.6), 0.0, gold)
	XS.fliers(k, look)
	_whimsy(k, gold)
	# the hall
	_balustrades(k, gold)
	_halo_lamp(k, Vector3(-5.0, C.CEIL, -0.9), 0.5, gold, 1.15)
	_halo_lamp(k, Vector3(-3.5, C.SLAB - 0.04, -3.4), 0.36, gold, 0.25)
	_banner(k, gold)
	_relic_frame(k, gold)
	_card(k, "flap", Vector3(C.PX - C.PT * 0.5 - 0.004, C.F1 + 1.55, -0.6), Vector3.LEFT, 0.0)


# ---------------------------------------------------------------- pictures on flat things

# A flat picture (a card from postings.png, by name) at c facing n, turned `tilt` in its plane; a pin at its top.
static func _card(k: Dictionary, name: String, c: Vector3, n: Vector3, tilt: float, pin := true) -> void:
	var r: Array = CARDS[name]
	var w := float(r[2]) * CARD_M
	var h := float(r[3]) * CARD_M
	var uv0 := Vector2(float(r[0]) / 1024.0, float(r[1]) / 1024.0)
	var uv1 := Vector2(float(r[0] + r[2]) / 1024.0, float(r[1] + r[3]) / 1024.0)
	_pic(K._st(k, "tex_postings"), c, n, w, h, uv0, uv1, tilt, 0.002)   # (a card 2 mm thick: its edge is closed)
	if pin:
		var side := Vector3.UP.cross(n).normalized()
		var top := c + (Vector3.UP.rotated(n, tilt)) * (h * 0.5 - 0.02) + n * 0.002
		K._blob(K._st(k, "gloss"), top, Vector3(0.008, 0.008, 0.008), [Color("#e33"), Color("#36c"), Color("#2a2"), Color("#e90")][name.length() % 4], {"lat": 3, "lon": 6})
		K._sweep(K._st(k, "steel"), [top, top - n * 0.004], [0.002, 0.002], 3, STEEL)
		side = side


# A rectangle of picture: c its middle, facing n, w x h, uv0 (top left) to uv1; turned `tilt` in its own plane.
static func _pic(st: SurfaceTool, c: Vector3, n: Vector3, w: float, h: float, uv0: Vector2, uv1: Vector2, tilt := 0.0, back := 0.0) -> void:
	var side := Vector3.UP.cross(n).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	var up := n.cross(side).normalized()
	side = side.rotated(n, tilt)
	up = up.rotated(n, tilt)
	# (seen from the front, `side` runs to the viewer's right: u runs with it)
	var a := c - side * w * 0.5 + up * h * 0.5
	var b := c + side * w * 0.5 + up * h * 0.5
	var cc := c + side * w * 0.5 - up * h * 0.5
	var d := c - side * w * 0.5 - up * h * 0.5
	K._flat(st)
	K._t(st, a, b, cc, Color.WHITE, n, uv0, Vector2(uv1.x, uv0.y), uv1)
	K._t(st, a, cc, d, Color.WHITE, n, uv0, uv1, Vector2(uv0.x, uv1.y))
	# `back` > 0: a card that thick, its back and its four edges drawn too (a lone sheet's open edge showed its
	# back to the test's rays; the back and edges take the card's corner colour)
	if back > 0.0:
		var o := -n * back
		K._q(st, a + o, b + o, cc + o, d + o, Color.WHITE, -n)
		for e: Array in [[a, b], [b, cc], [cc, d], [d, a]]:
			var p0: Vector3 = e[0]
			var p1: Vector3 = e[1]
			K._t(st, p0, p1, p1 + o, Color.WHITE, (p0 + p1) * 0.5 - c, uv0, uv0, uv0)
			K._t(st, p0, p1 + o, p0 + o, Color.WHITE, (p0 + p1) * 0.5 - c, uv0, uv0, uv0)


# ---------------------------------------------------------------- the whiteboards

# On the back wall: a white board in an aluminium frame, the day's lessons on it, a tray with markers and an eraser.
static func _whiteboard(k: Dictionary, f: float, fi: int, gold: Color) -> void:
	var x0: float = C.BOARD[0]
	var x1: float = C.BOARD[1]
	var y0: float = f + float(C.BOARD_Y[0])
	var y1: float = f + float(C.BOARD_Y[1])
	var zw := -C.D * 0.5 + C.T + 0.04   # (in front of the wainscot)
	var al := Color(0.8, 0.82, 0.85)
	var steel := K._st(k, "steel")
	O.bx(K._st(k, "paint"), Vector3(x0, y0, zw - 0.02), Vector3(x1, y1, zw), Color(0.9, 0.9, 0.9))
	_pic(K._st(k, "tex_board_ground" if fi == 0 else "tex_board_upper"), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, zw + 0.002), Vector3.BACK, x1 - x0, y1 - y0, Vector2(0, 0), Vector2(1, 1))
	# the frame: four extrusions with corner caps
	for e: Array in [[Vector3(x0 - 0.03, y1, zw - 0.02), Vector3(x1 + 0.03, y1 + 0.03, zw + 0.016)], [Vector3(x0 - 0.03, y0 - 0.03, zw - 0.02), Vector3(x1 + 0.03, y0, zw + 0.016)],
			[Vector3(x0 - 0.03, y0, zw - 0.02), Vector3(x0, y1, zw + 0.016)], [Vector3(x1, y0, zw - 0.02), Vector3(x1 + 0.03, y1, zw + 0.016)]]:
		O.bx(steel, e[0], e[1], al)
	for cx: float in [x0 - 0.015, x1 + 0.015]:
		for cy: float in [y0 - 0.015, y1 + 0.015]:
			O.bx(K._st(k, "gloss"), Vector3(cx - 0.022, cy - 0.022, zw - 0.018), Vector3(cx + 0.022, cy + 0.022, zw + 0.022), Color(0.25, 0.27, 0.3))
	# the tray along the foot
	var ty := y0 - 0.05
	O.bx(steel, Vector3(x0 + 0.1, ty - 0.012, zw - 0.02), Vector3(x1 - 0.1, ty, zw + 0.09), al)
	O.bx(steel, Vector3(x0 + 0.1, ty, zw + 0.078), Vector3(x1 - 0.1, ty + 0.025, zw + 0.09), al)
	for sx: float in [x0 + 0.1, x1 - 0.1]:
		O.bx(steel, Vector3(sx - 0.006, ty - 0.012, zw - 0.02), Vector3(sx + 0.006, ty + 0.03, zw + 0.092), al.darkened(0.1))
	# markers (capped, a colour band) and an eraser
	var gloss := K._st(k, "gloss")
	var marks := [Color("#1a1d24"), Color("#1f4fbf"), Color("#d12b2b"), Color("#1f8a3a")] if fi == 0 else [Color("#1f4fbf"), Color("#e07014"), Color("#7a3fb0"), Color("#d12b2b")]
	for i in marks.size():
		var mx := x0 + 0.5 + i * 0.16
		var a := Vector3(mx, ty + 0.012, zw + 0.035)
		var b := a + Vector3(0.13, 0, 0.006)
		K._sweep(gloss, [a, a.lerp(b, 0.62)], [0.009, 0.009], 6, Color(0.95, 0.95, 0.95))
		K._sweep(gloss, [a.lerp(b, 0.62), b], [0.01, 0.0095], 6, marks[i])
		K._sweep(gloss, [a - Vector3(0.006, 0, 0), a], [0.004, 0.006], 6, marks[i])
	var er := Vector3(x1 - 0.45, ty + 0.02, zw + 0.04)
	O.bx(K._st(k, "paint"), er + Vector3(-0.07, -0.008, -0.025), er + Vector3(0.07, 0.022, 0.025), Color("#3b4c8a") if fi == 0 else gold)
	O.bx(K._st(k, "cloth"), er + Vector3(-0.068, -0.02, -0.024), er + Vector3(0.068, -0.008, 0.024), Color(0.3, 0.3, 0.32))


# The alphabet over the board downstairs: 26 cards of bright paper (the font is all right there: Ted).
static func _alphabet(k: Dictionary) -> void:
	var st := K._st(k, "tex_alphabet")
	var zw := -C.D * 0.5 + C.T + 0.022
	for i in 26:
		var x := -2.2 + i * 0.3
		var u0 := float(i % 13) / 13.0
		var v0 := float(i / 13) * 0.5
		_pic(st, Vector3(x, C.F1 + 2.62, zw), Vector3.BACK, 0.27, 0.44, Vector2(u0, v0), Vector2(u0 + 1.0 / 13.0, v0 + 0.5), 0.02 * sin(i * 2.3))


# ---------------------------------------------------------------- the bulletin boards

# On the hall wall's classroom face: cork in an oak frame, a scalloped paper border, the postings pinned on it.
static func _bulletin(k: Dictionary, f: float, fi: int) -> void:
	var z0: float = C.BULLETIN[0]
	var z1: float = C.BULLETIN[1]
	var y0: float = f + float(C.BULLETIN_Y[0])
	var y1: float = f + float(C.BULLETIN_Y[1])
	var xw := C.PX + C.PT * 0.5   # (the wall's face)
	var n := Vector3.RIGHT
	var wood := K._st(k, "paint")
	O.bx(wood, Vector3(xw, y0 - 0.05, z0 - 0.05), Vector3(xw + 0.035, y1 + 0.05, z1 + 0.05), Color("#b88a57"))
	var cork := K._st(k, "cork")
	_quad_n(cork, Vector3(xw + 0.0362, y0, z0), Vector3(xw + 0.0362, y0, z1), Vector3(xw + 0.0362, y1, z1), Vector3(xw + 0.0362, y1, z0), Color("#c0935f"), n)
	# the border: scallops of paper all round
	var bc: Color = [Color("#ff6f91"), Color("#4fb3ff")][fi]
	var paper := K._st(k, "border")   # (crepe border paper: BORDER_SHADER; the colour's alpha says which way its ribs run)
	var xs := xw + 0.0372
	for e: Array in [[z0, y1 - 0.04, z1, y1 - 0.04], [z0, y0 + 0.04, z1, y0 + 0.04]]:
		var m := int((z1 - z0) / 0.1)
		for i in m:
			var za := lerpf(z0, z1, float(i) / m)
			var zb := lerpf(z0, z1, float(i + 1) / m)
			_scallop(paper, Vector3(xs, e[1], (za + zb) * 0.5), n, zb - za, 0.08, Color(bc, 1.0), e[1] > y0 + 0.5)
	for zz: float in [z0 + 0.04, z1 - 0.04]:
		var m := int((y1 - y0 - 0.16) / 0.1)
		for i in m:
			var ya := lerpf(y0 + 0.08, y1 - 0.08, float(i) / m)
			var yb := lerpf(y0 + 0.08, y1 - 0.08, float(i + 1) / m)
			_quad_n(paper, Vector3(xs, ya, zz - 0.04), Vector3(xs, ya, zz + 0.04), Vector3(xs, yb, zz + 0.04), Vector3(xs, yb, zz - 0.04), Color(bc.lightened(0.06 * (i % 2)), 0.5), n)
	var x := xw + 0.039
	if fi == 0:
		_card(k, "spelling", Vector3(x, y0 + 0.6, -1.95), n, 0.02)
		_card(k, "math", Vector3(x, y0 + 0.62, -1.56), n, -0.015)
		_card(k, "menu", Vector3(x, y0 + 0.6, -1.14), n, 0.01)
		_card(k, "star", Vector3(x, y0 + 0.86, -0.6), n, -0.03)
		_card(k, "read", Vector3(x, y0 + 0.34, -0.55), n, 0.012)
		_drawing(k, Vector3(x, y0 + 0.86, -0.2), n, 0, 0.03)
		_drawing(k, Vector3(x, y0 + 0.86, 0.22), n, 1, -0.02)
		_drawing(k, Vector3(x, y0 + 0.36, 0.05), n, 3, 0.025)
	else:
		_card(k, "rules", Vector3(x, y0 + 0.6, -1.95), n, -0.02)
		_card(k, "harp", Vector3(x, y0 + 0.6, -1.56), n, 0.015)
		_card(k, "clouds", Vector3(x, y0 + 0.84, -0.95), n, 0.01)
		_card(k, "lost", Vector3(x, y0 + 0.34, -1.12), n, -0.03)
		_card(k, "note", Vector3(x, y0 + 0.34, -0.72), n, 0.04)
		_card(k, "polish", Vector3(x, y0 + 0.82, -0.25), n, -0.02)
		_card(k, "choir", Vector3(x, y0 + 0.86, 0.24), n, 0.02)
		_drawing(k, Vector3(x, y0 + 0.36, 0.1), n, 2, -0.03)
		_drawing(k, Vector3(x, y0 + 0.36, -0.32), n, 4, 0.02)


# One scallop of border paper: a half disc on a strip, pointing up or down.
static func _scallop(st: SurfaceTool, c: Vector3, n: Vector3, w: float, h: float, col: Color, down: bool) -> void:
	var side := Vector3.BACK
	var dy := -1.0 if down else 1.0
	K._flat(st)
	var base := c - Vector3(0, dy * h * 0.5, 0)
	_quad_n(st, base - side * w * 0.5, base + side * w * 0.5, base + side * w * 0.5 + Vector3(0, dy * h * 0.45, 0), base - side * w * 0.5 + Vector3(0, dy * h * 0.45, 0), col, n)
	var m := base + Vector3(0, dy * h * 0.45, 0)
	for i in 4:
		var a0 := PI * i / 4.0
		var a1 := PI * (i + 1) / 4.0
		K._t(st, m, m + side * cos(a0) * w * 0.5 + Vector3(0, dy * sin(a0) * h * 0.55, 0), m + side * cos(a1) * w * 0.5 + Vector3(0, dy * sin(a1) * h * 0.55, 0), col, n)


static func _quad_n(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, n: Vector3) -> void:
	K._flat(st)
	K._q(st, a, b, c, d, col, n)


# A child's drawing in crayon (ART_SHADER: the design rides in the colour's red), pinned up.
static func _drawing(k: Dictionary, c: Vector3, n: Vector3, design: int, tilt: float) -> void:
	var st := K._st(k, "art")
	var side := Vector3.UP.cross(n).normalized().rotated(n, tilt)   # (the viewer's right)
	var up := Vector3.UP.rotated(n, tilt)
	var col := Color(float(design) / 8.0 + 0.01, 0, 0)
	var a := c - side * 0.15 + up * 0.115
	var b := c + side * 0.15 + up * 0.115
	var cc := c + side * 0.15 - up * 0.115
	var d := c - side * 0.15 - up * 0.115
	K._flat(st)
	K._t(st, a, b, cc, col, n, Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1))
	K._t(st, a, cc, d, col, n, Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1))
	K._blob(K._st(k, "gloss"), c + up * 0.095 + n * 0.002, Vector3(0.008, 0.008, 0.008), Color("#e33"), {"lat": 3, "lon": 6})


# ---------------------------------------------------------------- desks and chairs

# A desk for two: a rounded top on four steel legs, a tray under it; two chairs behind, each with its backrest
# carried on the two posts that are its back legs. Gum under the top (of course). Upstairs the tops are white
# with a gilt edge and each chair's post carries a little halo.
static func _desk(k: Dictionary, c: Vector3, fi: int, n: int, look: int, gold: Color) -> void:
	var gloss := K._st(k, "gloss")
	var steel := K._st(k, "steel")
	var top_c := Color("#d9b57f") if fi == 0 else Color("#f6f3ec")
	K._grp(gloss)
	P.sb(gloss, c + Vector3(0, 0.717, 0), Vector3(1.3, 0.034, 0.56), 0.012, top_c, Basis(), 1)
	if fi == 1:
		O.bx(K._st(k, "ch_gold"), c + Vector3(-0.64, 0.703, 0.274), c + Vector3(0.64, 0.722, 0.284), gold)
		# a gilt line inlaid round the top, a pen groove along the pupils' edge
		var g := K._st(k, "ch_gold")
		var ty := 0.7346
		K._flat(g)
		for e: Array in [[-0.6, -0.235, 0.6, -0.231], [-0.6, 0.231, 0.6, 0.235], [-0.6, -0.231, -0.596, 0.231], [0.596, -0.231, 0.6, 0.231]]:
			K._q(g, c + Vector3(e[0], ty, e[1]), c + Vector3(e[2], ty, e[1]), c + Vector3(e[2], ty, e[3]), c + Vector3(e[0], ty, e[3]), gold, Vector3.UP)
		K._flat(gloss)
		K._q(gloss, c + Vector3(-0.5, ty, 0.19), c + Vector3(0.5, ty, 0.19), c + Vector3(0.5, ty, 0.212), c + Vector3(-0.5, ty, 0.212), Color(0.86, 0.85, 0.82), Vector3.UP)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var lc := c + Vector3(sx * 0.6, 0, sz * 0.23)
			K._sweep(steel, [lc + Vector3(0, 0.0, 0), lc + Vector3(0, 0.7, 0)], [0.018, 0.018], 4, STEEL, {"hard": true, "side": Vector3(1, 0, 1), "open": true})
		K._sweep(steel, [c + Vector3(sx * 0.6, 0.12, -0.23), c + Vector3(sx * 0.6, 0.12, 0.23)], [0.012, 0.012], 4, STEEL, {"hard": true, "side": Vector3(1, 1, 0), "open": true})
	O.bx(steel, c + Vector3(-0.585, 0.56, -0.22), c + Vector3(0.585, 0.572, 0.17), STEEL.darkened(0.15))
	O.bx(steel, c + Vector3(-0.585, 0.572, -0.22), c + Vector3(0.585, 0.64, -0.208), STEEL.darkened(0.15))
	for sx: float in [-1.0, 1.0]:
		O.bx(steel, c + Vector3(sx * 0.585 - 0.006, 0.56, -0.22), c + Vector3(sx * 0.585 + 0.006, 0.7, 0.17), STEEL.darkened(0.1))
	# gum, under the top, out of sight of the teacher
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311 + n * 31 + fi * 977
	for i in 1:
		var gp := c + Vector3(rng.randf_range(-0.55, 0.55), 0.698, rng.randf_range(-0.05, 0.26))
		var gc: Color = [Color("#ff7eb6"), Color("#7ee0a8"), Color("#8ec8ff"), Color("#f6f1a0")][rng.randi() % 4]
		K._blob(K._st(k, "gloss"), gp, Vector3(rng.randf_range(0.012, 0.022), 0.007, rng.randf_range(0.012, 0.02)), gc, {"lat": 2, "lon": 5, "lump": 0.25, "seed": float(i)})
	for sx: float in [-1.0, 1.0]:
		_chair(k, c + Vector3(sx * 0.33, 0, 0.58), SEATS[(n * 2 + (0 if sx < 0.0 else 1) + look) % SEATS.size()], fi, gold)
	# what's on the desk
	var at := c + Vector3(0, 0.734, 0.02)
	var db := _desk_book(c, fi, n)
	if not db.is_empty():
		book(k, db[0], db[1], db[2], db[3], true, 0, fi == 1)
	match (n + fi * 3) % 4:
		0:
			pass
		1:
			_exercise(k, at + Vector3(0.33, 0, 0), -0.2, fi, "%d_%d" % [fi, n])
		2:
			_exercise(k, at + Vector3(-0.32, 0, 0), 0.15, fi, "%d_%d" % [fi, n])
		_:
			_pencil_case(k, at + Vector3(-0.3, 0.0, -0.08), BOOKS[(n + 5) % BOOKS.size()])


# The book lying on desk n of floor fi (c the desk's foot), if it has one: [at, size, colour, turn] for book().
static func _desk_book(c: Vector3, fi: int, n: int) -> Array:
	var at := c + Vector3(0, 0.734, 0.02)
	match (n + fi * 3) % 4:
		0: return [at + Vector3(-0.33, 0.0, 0.0), Vector3(0.22, 0.03, 0.29), BOOKS[n % BOOKS.size()], Basis(Vector3.UP, 0.3)]
		2: return [at + Vector3(0.3, 0.0, 0.0), Vector3(0.2, 0.025, 0.27), BOOKS[(n + 3) % BOOKS.size()], Basis(Vector3.UP, -0.4)]
	return []


# The pile of books on the teacher's desk, bottom first: [at, size, colour, turn] for book().
static func _pile() -> Array:
	var top := C.TEACHER + Vector3(0, C.F1, 0) + Vector3(0, 0.78, 0)
	var res := []
	var y := 0.0
	for i in 3:
		var sz := Vector3(0.22 - i * 0.015, 0.045 - i * 0.006, 0.3 - i * 0.02)
		res.append([top + Vector3(0.45, y, -0.05), sz, [Color("#7a2e2a"), Color("#28507a"), Color("#3b6e46")][i], Basis(Vector3.UP, 0.12 * (i - 1))])
		y += sz.y
	return res


static func _chair(k: Dictionary, c: Vector3, seat: Color, fi: int, gold: Color) -> void:
	var steel := K._st(k, "steel")
	var gloss := K._st(k, "gloss")
	var r := 0.011
	# front legs; back legs that run on up as the backrest's posts (one bent tube each side), a rail between
	for sx: float in [-1.0, 1.0]:
		var fx := c.x + sx * 0.17
		var sq := {"hard": true, "side": Vector3(1, 0, 1)}
		K._sweep(steel, [Vector3(fx, c.y, c.z - 0.16), Vector3(fx, c.y + 0.44, c.z - 0.16)], [r, r], 4, STEEL, {"hard": true, "side": Vector3(1, 0, 1), "open": true})
		K._sweep(steel, [Vector3(fx, c.y, c.z + 0.17), Vector3(fx, c.y + 0.43, c.z + 0.16), Vector3(fx, c.y + 0.88, c.z + 0.215)], [r, r, r], 4, STEEL, sq)
		K._sweep(steel, [Vector3(fx, c.y + 0.2, c.z - 0.16), Vector3(fx, c.y + 0.2, c.z + 0.17)], [0.008, 0.008], 4, STEEL, {"hard": true, "side": Vector3(1, 1, 0), "open": true})
	# the seat: a moulded shell on the frame
	K._grp(gloss)
	P.sb(gloss, c + Vector3(0, 0.449, 0.0), Vector3(0.4, 0.032, 0.38), 0.012, seat, Basis(), 1)
	# the backrest, leaning back with the posts and fixed to them (its back face touches both)
	var lean := atan2(0.055, 0.45)
	var bc := c + Vector3(0, 0.73, 0.192)
	K._grp(gloss)
	P.sb(gloss, bc, Vector3(0.4, 0.2, 0.026), 0.01, seat, Basis(Vector3.RIGHT, -lean), 1)
	if fi == 1:   # (an angel's chair: a little halo over the back on a gilt stalk)
		var tip := c + Vector3(0, 0.98, 0.225)
		K._sweep(K._st(k, "ch_gold"), [bc + Vector3(0, 0.1, 0.0), tip], [0.005, 0.005], 4, gold)
		K._ring(K._st(k, "ch_gilt"), tip + Vector3(0, 0.04, 0), Vector3.RIGHT, Vector3.BACK, 0.075, 0.009, gold, 8, 3)


# An exercise book lying open: two pages on a card cover, a pencil beside it. The pages are pictures (papers.png, Ted,
# Dec 14: "legible writing... the kids' work on the kids' desks"): ruled, written in a child's best hand (sums with
# the teacher's ticks and stars, spellings, "When I Grow Up", penmanship in copperplate, flying notes), `which` says
# whose (EXERCISES).
static func _exercise(k: Dictionary, at: Vector3, yaw: float, fi: int, which: String) -> void:
	var bas := Basis(Vector3.UP, yaw)
	# (Ted, Dec 10, T13: no gap down the middle) a card cover flat under both halves, the pages meeting in the fold and
	# rounding down into it
	var pw := 0.2
	var pages: Array = EXERCISES.get(which, ["sums_l", "sums_r"])
	_spread(k, at, bas, pw, 0.285, 0.0025, 0.0045, 0.02, 0.0, Color("#5a8fd8") if fi == 0 else Color("#e7c45a"), K._st(k, "tex_papers"), K._st(k, "paper"),
			Color.WHITE, Color(0.93, 0.93, 0.9), false, [paper_uv(pages[0]), paper_uv(pages[1])])
	pencil(k, at + bas * Vector3(0.11, 0.0042, 0.19), bas * Vector3(1.0, 0.0, -0.25).normalized(), 0.15, PENCILS[0], true)


# Where a sheet lies in papers.png, as a UV rectangle.
static func paper_uv(name: String) -> Rect2:
	var r: Rect2i = LT.PAPERS[name]
	var sz := Vector2(LT.PAPERS_SIZE)
	return Rect2(Vector2(r.position) / sz, Vector2(r.size) / sz)


# A sheet's picture lying flat: c its middle, `right` the reader's right along the sheet, `far` from its foot toward its
# head (both unit, level), w x h, the picture `name` from papers.png on it.
static func _sheet(k: Dictionary, c: Vector3, right: Vector3, far: Vector3, w: float, h: float, name: String) -> void:
	var st := K._st(k, "tex_papers")
	var r := paper_uv(name)
	var tl := c - right * w * 0.5 + far * h * 0.5
	var tr := c + right * w * 0.5 + far * h * 0.5
	var br := c + right * w * 0.5 - far * h * 0.5
	var bl := c - right * w * 0.5 - far * h * 0.5
	K._flat(st)
	K._t(st, tl, tr, br, Color.WHITE, Vector3.UP, r.position, r.position + Vector2(r.size.x, 0), r.end)
	K._t(st, tl, br, bl, Color.WHITE, Vector3.UP, r.position, r.end, r.position + Vector2(0, r.size.y))


# A pencil case on a desk (Ted, Dec 9: "make it look like something"): a soft zipped pouch, unzipped, coloured pencils
# fanned out of its open end, a wooden ruler and a rubber beside it.
static func _pencil_case(k: Dictionary, at: Vector3, col: Color) -> void:
	var g := K._st(k, "cloth")
	var bas := Basis(Vector3.UP, 0.2)
	var c := at + Vector3(0, 0.026, 0)
	K._grp(g)
	P.sb(g, c, Vector3(0.21, 0.05, 0.075), 0.022, col.lightened(0.15), bas, 2)
	# the zip along its top, open from the middle to the right-hand end, the puller there
	var zt := K._st(k, "gloss")
	K._sweep(zt, [c + bas * Vector3(-0.09, 0.026, 0.0), c + bas * Vector3(0.0, 0.0262, 0.0)], [0.0035, 0.0035], 4, Color(0.18, 0.18, 0.2), {"squash": Vector2(1.0, 0.4), "side": Vector3.UP})
	for s: float in [-1.0, 1.0]:
		K._sweep(zt, [c + bas * Vector3(0.0, 0.0262, 0.0), c + bas * Vector3(0.095, 0.022, s * 0.016)], [0.003, 0.003], 4, Color(0.18, 0.18, 0.2), {"squash": Vector2(1.0, 0.4), "side": Vector3.UP})
	K._box(K._st(k, "ch_gold"), c + bas * Vector3(0.0, 0.03, 0.0), Vector3(0.022, 0.004, 0.01), Color(0.86, 0.7, 0.36), bas)
	# coloured pencils fanned out of the open end, points out
	for i in 3:
		var d := bas * Vector3(1.0, 0.18, (i - 1) * 0.22).normalized()
		pencil(k, c + bas * Vector3(0.02, 0.004 + i * 0.004, (i - 1) * 0.012), d, 0.1, PENCILS[(i * 2 + 1) % PENCILS.size()], false)
	# the ruler and the rubber
	var rb := Basis(Vector3.UP, -0.1)
	var rc := at + Vector3(0.02, 0.0015, 0.085)
	K._box(K._st(k, "paint"), rc, Vector3(0.3, 0.003, 0.032), Color("#e6c98f"), rb)
	var ink := K._st(k, "gloss")
	K._flat(ink)
	for i in 15:
		var tx := -0.14 + i * 0.02
		var tl := 0.009 if i % 5 == 0 else 0.005
		K._q(ink, rc + rb * Vector3(tx - 0.0006, 0.0016, -0.016), rc + rb * Vector3(tx + 0.0006, 0.0016, -0.016), rc + rb * Vector3(tx + 0.0006, 0.0016, -0.016 + tl), rc + rb * Vector3(tx - 0.0006, 0.0016, -0.016 + tl), Color(0.15, 0.15, 0.18), Vector3.UP)
	K._grp(K._st(k, "gloss"))
	P.sb(K._st(k, "gloss"), at + Vector3(-0.15, 0.008, 0.06), Vector3(0.045, 0.016, 0.025), 0.004, Color("#f4a3b5"), Basis(Vector3.UP, 0.5), 1)


# A book: two cover boards and a spine round a page block that shows at the head, the tail and the fore-edge.
# at = the middle of its bottom; size = (width across the covers' face, thickness, depth from spine to fore-edge)
# for a book lying flat; `flat` false stands it up on its tail, spine toward +z of bas. The page block is drawn
# with PAGES (a leaf every millimetre or so: the vertex colour's alpha says which way the leaves are stacked).
# Lying, it is a bound book (Ted, Dec 9: "Book bindings, add please"): a rounded back with raised bands across it,
# a gilt fillet round the front board, `gilt` adds gilt corners. Standing, `style` says how its spine is lettered
# (0 gilt bands and a title, 1 a paper label, 2 a dark title piece with gilt letters, 3 a coloured band and a
# number), so a row of one set reads as a set.
static func book(k: Dictionary, at: Vector3, size: Vector3, col: Color, bas := Basis(), flat := false, style := 0, gilt := false) -> void:
	var cov := K._st(k, "paint")
	var pages := K._st(k, "pages")
	var w := size.x
	var t := size.y
	var d := size.z
	var bt := 0.0035
	var local := []
	var paper := Color(0.97, 0.95, 0.88, 1.0)
	var g := K._st(k, "ch_gold")
	var gc := Color(0.9, 0.75, 0.35)
	if flat:   # lying: covers top and bottom, spine at -x (rounded, inside the boards' edge)
		local = [[Vector3(0.002, bt * 0.5, 0), Vector3(w - 0.004, bt, d)], [Vector3(0.002, t - bt * 0.5, 0), Vector3(w - 0.004, bt, d)]]
		O._lbx(pages, at, bas, Vector3(-w * 0.5 + bt, bt, -d * 0.5 + 0.004), Vector3(w * 0.5 - 0.004, t - bt, d * 0.5 - 0.004), paper)
		var sx := -w * 0.5 + bt + 0.001
		var spine := [at + bas * Vector3(sx, t * 0.5, -d * 0.5), at + bas * Vector3(sx, t * 0.5, d * 0.5)]
		K._sweep(cov, spine, [t * 0.5, t * 0.5], 6, col, {"squash": Vector2(0.55, 1.0), "side": bas * Vector3.RIGHT})
		for i in 2:   # raised bands across the back
			var bz := (float(i) - 0.5) * d * 0.4
			K._sweep(cov, [at + bas * Vector3(sx, t * 0.5, bz - 0.004), at + bas * Vector3(sx, t * 0.5, bz + 0.004)], [t * 0.5 + 0.0018, t * 0.5 + 0.0018], 6, col.darkened(0.12), {"squash": Vector2(0.6, 1.0), "side": bas * Vector3.RIGHT, "open": true})
		# a gilt fillet round the front board, in from its edges
		var fy := t + 0.0006
		var fx0 := -w * 0.5 + 0.022
		var fx1 := w * 0.5 - 0.014
		var fz := d * 0.5 - 0.014
		K._flat(g)
		for e: Array in [[fx0, -fz, fx1, -fz + 0.003], [fx0, fz - 0.003, fx1, fz], [fx0, -fz, fx0 + 0.003, fz], [fx1 - 0.003, -fz, fx1, fz]]:
			K._q(g, at + bas * Vector3(e[0], fy, e[1]), at + bas * Vector3(e[2], fy, e[1]), at + bas * Vector3(e[2], fy, e[3]), at + bas * Vector3(e[0], fy, e[3]), gc, bas * Vector3.UP)
		if gilt:   # gilt corner pieces at the fore-edge
			for sz: float in [-1.0, 1.0]:
				var cx := w * 0.5 - 0.002
				var cz := sz * (d * 0.5)
				K._t(g, at + bas * Vector3(cx, fy, cz), at + bas * Vector3(cx - 0.035, fy, cz), at + bas * Vector3(cx, fy, cz - sz * 0.035), gc, bas * Vector3.UP)
	else:   # standing on a shelf (spine facing +z, head up): the binding as one block, the page block's head and
		# fore-edge showing between the boards (a fore-edge against the wall is never seen, so only the head)
		local = [[Vector3(0, d * 0.5, 0), Vector3(t, d, w)]]
		var hy := d + 0.0015
		K._flat(pages)
		paper.a = 0.5
		K._q(pages, at + bas * Vector3(-t * 0.5 + bt, hy, -w * 0.5 + 0.002), at + bas * Vector3(t * 0.5 - bt, hy, -w * 0.5 + 0.002), at + bas * Vector3(t * 0.5 - bt, hy, w * 0.5 - bt), at + bas * Vector3(-t * 0.5 + bt, hy, w * 0.5 - bt), paper, bas * Vector3.UP)
	for e: Array in local:
		K._box(cov, at + bas * (e[0] as Vector3), e[1], col, bas)
	if not flat:   # the lettering on the spine
		var sz := w * 0.5 + 0.0015
		var spine_q := func(st: SurfaceTool, x0: float, x1: float, y0: float, y1: float, c: Color, lift := 0.0) -> void:
			K._flat(st)
			K._q(st, at + bas * Vector3(t * x0, d * y0, sz + lift), at + bas * Vector3(t * x1, d * y0, sz + lift), at + bas * Vector3(t * x1, d * y1, sz + lift), at + bas * Vector3(t * x0, d * y1, sz + lift), c, bas * Vector3.BACK)
		# (Ted, Dec 10, T10: every book's spine carries real writing: the titles, and the volume numbers, are Label3D
		# lines laid over these, `titles`; what is drawn here is only what they sit on: SPINE_TEXT says where)
		match style:
			0:   # gilt bands at head and tail, the title between
				spine_q.call(g, -0.44, 0.44, 0.86, 0.89, gc)
				spine_q.call(g, -0.44, 0.44, 0.08, 0.11, gc)
			1:   # a paper label, the title on it in ink
				spine_q.call(K._st(k, "paint"), -0.4, 0.4, 0.5, 0.86, Color(0.96, 0.93, 0.84))
			2:   # a dark leather title piece, gilt letters on it
				spine_q.call(K._st(k, "paint"), -0.44, 0.44, 0.45, 0.86, col.darkened(0.5))
				spine_q.call(g, -0.44, 0.44, 0.13, 0.15, gc)
			4:   # gilt bands, the title between
				spine_q.call(g, -0.44, 0.44, 0.9, 0.93, gc)
				spine_q.call(g, -0.44, 0.44, 0.07, 0.1, gc)
			_:   # a band of colour near the foot with the volume's number in it, the title up the back
				spine_q.call(K._st(k, "paint"), -0.44, 0.44, 0.12, 0.26, Color(0.97, 0.94, 0.86))


# ---------------------------------------------------------------- downstairs: the teacher, the shelf, the table, hooks

static func _teacher(k: Dictionary, gold: Color) -> void:
	var c := C.TEACHER + Vector3(0, C.F1, 0)
	var wood := K._st(k, "paint")
	var body := Color("#a07a52")
	K._grp(K._st(k, "gloss"))
	P.sb(K._st(k, "gloss"), c + Vector3(0, 0.76, 0), Vector3(1.6, 0.04, 0.8), 0.012, Color("#b48a5c"), Basis(), 1)
	for sx: float in [-1.0, 1.0]:
		var x0 := -0.78 if sx < 0.0 else 0.36
		var x1 := -0.36 if sx < 0.0 else 0.78
		O.bx(wood, c + Vector3(x0, 0.0, -0.37), c + Vector3(x1, 0.74, 0.37), body)
		for i in 3:   # drawers, their fronts on the teacher's side, a brass pull each
			var y := 0.08 + i * 0.22
			O.bx(wood, c + Vector3(x0 + 0.02, y, -0.385), c + Vector3(x1 - 0.02, y + 0.2, -0.37), body.lightened(0.06))
			K._sweep(K._st(k, "ch_gold"), [c + Vector3((x0 + x1) * 0.5 - 0.05, y + 0.12, -0.39), c + Vector3((x0 + x1) * 0.5 - 0.05, y + 0.12, -0.41), c + Vector3((x0 + x1) * 0.5 + 0.05, y + 0.12, -0.41), c + Vector3((x0 + x1) * 0.5 + 0.05, y + 0.12, -0.39)], [0.006, 0.006, 0.006, 0.006], 5, gold)
	O.bx(wood, c + Vector3(-0.36, 0.25, 0.33), c + Vector3(0.36, 0.735, 0.36), body.darkened(0.06))
	# the chair: a padded seat and back on a swivel base
	var cc := c + Vector3(0, 0, -0.78)
	var gloss := K._st(k, "gloss")
	K._lathe(gloss, [[0.0, 0.08], [0.04, 0.08, true], [0.025, 0.1, true], [0.025, 0.42, true], [0.0, 0.42]], cc, 10, Color(0.2, 0.2, 0.22))
	for i in 5:
		var a := TAU * i / 5.0
		var d := Vector3(cos(a), 0, sin(a))
		K._sweep(gloss, [cc + Vector3(0, 0.08, 0), cc + d * 0.27 + Vector3(0, 0.05, 0)], [0.018, 0.014], 5, Color(0.2, 0.2, 0.22))
		K._blob(gloss, cc + d * 0.27 + Vector3(0, 0.022, 0), Vector3(0.025, 0.022, 0.02), Color(0.1, 0.1, 0.11), {"lat": 2, "lon": 5})
	var cl := K._st(k, "cloth")
	K._grp(cl)
	P.sb(cl, cc + Vector3(0, 0.46, 0), Vector3(0.48, 0.08, 0.46), 0.03, Color("#3c4a6c"), Basis(), 2)
	K._grp(cl)
	P.sb(cl, cc + Vector3(0, 0.82, -0.22), Vector3(0.44, 0.44, 0.07), 0.03, Color("#3c4a6c"), Basis(Vector3.RIGHT, 0.12), 2)
	K._sweep(gloss, [cc + Vector3(0, 0.46, -0.18), cc + Vector3(0, 0.5, -0.25), cc + Vector3(0, 0.62, -0.25)], [0.018, 0.018, 0.018], 5, Color(0.2, 0.2, 0.22))
	# on the desk: an apple, a pile of books, a pot of pencils, a stack of marking, a bell, a mug
	var top := c + Vector3(0, 0.78, 0)
	var ap := top + Vector3(-0.55, 0.0, 0.18)
	K._blob(gloss, ap + Vector3(0, 0.045, 0), Vector3(0.048, 0.044, 0.048), Color("#c8312a"), {"lat": 5, "lon": 8, "def": func(d: Vector3) -> float: return 1.0 - 0.18 * pow(maxf(d.y, 0.0), 6.0)})
	K._sweep(K._st(k, "paint"), [ap + Vector3(0, 0.08, 0), ap + Vector3(0.006, 0.11, 0)], [0.004, 0.003], 4, Color("#5a3a1e"))
	K._blob(gloss, ap + Vector3(0.018, 0.1, 0), Vector3(0.022, 0.005, 0.01), Color("#4c9a3c"), {"lat": 2, "lon": 6})
	for b: Array in _pile():
		book(k, b[0], b[1], b[2], b[3], true)
	var pot := top + Vector3(0.1, 0, -0.18)
	K._lathe(gloss, [[0.0, 0.0], [0.045, 0.0, true], [0.045, 0.11], [0.04, 0.11, true], [0.04, 0.01], [0.0, 0.01]], pot, 12, Color("#3a6ea5"))
	for i in 4:   # sharpened pencils, points up (Ted, Dec 9: "no tips")
		var a := TAU * i / 4.0 + 0.4
		var base := pot + Vector3(cos(a) * 0.018, 0.02, sin(a) * 0.018)
		pencil(k, base, Vector3(cos(a) * 0.03, 0.17, sin(a) * 0.03).normalized(), 0.15 + 0.012 * (i % 3), PENCILS[i], false)
	_marking(k, top + Vector3(-0.15, 0.0, -0.05))
	# a sticky note by the pencil pot, to herself
	var nb := Basis(Vector3.UP, -0.3)
	K._box(K._st(k, "paper"), top + Vector3(0.27, 0.0005, -0.27), Vector3(0.076, 0.001, 0.076), Color(1.0, 0.93, 0.55), nb)
	_sheet(k, top + Vector3(0.27, 0.0013, -0.27), nb * Vector3.LEFT, nb * Vector3.BACK, 0.076, 0.076, "sticky")
	K._lathe(K._st(k, "ch_gold"), [[0.0, 0.0], [0.06, 0.0, true], [0.05, 0.03], [0.03, 0.06], [0.012, 0.075], [0.012, 0.09], [0.0, 0.095]], top + Vector3(-0.6, 0, -0.2), 12, gold)
	_coffee(k, top + Vector3(0.62, 0, 0.22), gold)


# The teacher's cup of coffee (Ted, Dec 9: "could use a little sprucing up"): a white cup with gilt bands and two
# little gilt wings on a saucer, a spoon beside it, a heart in the crema.
static func _coffee(k: Dictionary, at: Vector3, gold: Color) -> void:
	var gloss := K._st(k, "gloss")
	var g := K._st(k, "ch_gold")
	var white := Color("#fbfaf6")
	K._lathe(gloss, [[0.0, 0.0], [0.06, 0.0, true], [0.074, 0.011], [0.078, 0.0155, true], [0.071, 0.0155, true], [0.05, 0.0075], [0.0, 0.0075]], at, 22, white)
	var cup := at + Vector3(0, 0.0075, 0)
	K._lathe(gloss, [[0.0, 0.0], [0.026, 0.0, true], [0.028, 0.008], [0.036, 0.022], [0.042, 0.062], [0.045, 0.08, true], [0.04, 0.08, true], [0.037, 0.064]], cup, 20, white)
	K._lathe(g, [[0.0452, 0.075], [0.0456, 0.0805]], cup, 20, gold)
	# the coffee: a ring of crema round a darker middle, a heart poured into it
	K._lathe(K._st(k, "paint"), [[0.037, 0.064], [0.026, 0.0642], [0.0, 0.0642]], cup, 20, Color("#6b4426"))
	var crema := Color("#d9b58a")
	for s: float in [-1.0, 1.0]:
		K._blob(K._st(k, "paint"), cup + Vector3(-0.004, 0.0646, s * 0.0065), Vector3(0.008, 0.0008, 0.008), crema, {"lat": 2, "lon": 10})
	K._flat(K._st(k, "paint"))
	K._t(K._st(k, "paint"), cup + Vector3(-0.009, 0.0649, -0.013), cup + Vector3(-0.009, 0.0649, 0.013), cup + Vector3(0.016, 0.0649, 0.0), crema, Vector3.UP)
	# the handle, gilt, and a little gilt wing either side
	K._sweep(g, [cup + Vector3(0.04, 0.062, 0), cup + Vector3(0.066, 0.064, 0), cup + Vector3(0.07, 0.03, 0), cup + Vector3(0.036, 0.02, 0)], [0.0065, 0.0065, 0.0065, 0.0065], 5, gold)
	for s: float in [-1.0, 1.0]:
		for j in 2:
			var dir := Vector3(-0.15 - 0.25 * j, 0.9 - 0.35 * j, s * 0.45).normalized()
			var root := cup + Vector3(0.0, 0.05, s * 0.041)
			var side := Vector3(0, 0, s).cross(dir).normalized()
			K._blob(g, root + dir * 0.018, Vector3(0.02 - j * 0.003, 0.006, 0.0015), gold, {"lat": 2, "lon": 5}, Basis(dir, side, dir.cross(side)))
	# the spoon on the saucer
	var sp := at + Vector3(-0.015, 0.017, 0.055)
	K._sweep(K._st(k, "steel"), [sp + Vector3(-0.045, 0.002, -0.006), sp + Vector3(0.03, 0.0, 0.01)], [0.003, 0.002], 4, STEEL, {"squash": Vector2(1.0, 0.4), "side": Vector3.FORWARD})
	K._blob(K._st(k, "steel"), sp + Vector3(0.045, 0.0, 0.013), Vector3(0.014, 0.004, 0.009), STEEL, {"lat": 2, "lon": 8}, Basis(Vector3.UP, -0.2))


# The stack of marking on the teacher's desk, squared up: the top sheet a pupil's "Three Kind Things", ticked in red,
# "Lovely!" ringed, a gold star stuck on it; beside it the teacher's own lesson notes, half written in her calligraphic
# hand, a pencil on them (pictures from papers.png: Ted, Dec 14, "legible writing to the notes on the teacher's desk").
# The teacher reads them from her chair (-z): her right is -x.
static func _marking(k: Dictionary, c: Vector3) -> void:
	for i in 6:
		K._box(K._st(k, "paper"), c + Vector3(0.002 * sin(i * 2.1), i * 0.004 + 0.0015, 0.002 * cos(i * 1.7)), Vector3(0.24, 0.003, 0.32), Color(0.98, 0.98, 0.96).darkened(0.02 * (i % 2)), Basis(Vector3.UP, 0.015 * sin(i * 2.1)))
	var bas := Basis(Vector3.UP, 0.015 * sin(5 * 2.1))
	var top := c + Vector3(0.002 * sin(5 * 2.1), 0.0236, 0.002 * cos(5 * 1.7))
	_sheet(k, top, bas * Vector3.LEFT, bas * Vector3.BACK, 0.24, 0.32, "mark_top")
	# a gold star sticker, by the "Lovely!"
	var st := top + Vector3(0, 0.0006, 0) + bas * Vector3(-0.092, 0, -0.04)
	var g := K._st(k, "ch_gold")
	K._flat(g)
	for i in 5:
		var a0 := TAU * i / 5.0
		var p0 := st + Vector3(cos(a0), 0, sin(a0)) * 0.014
		var pl := st + Vector3(cos(a0 - 0.63), 0, sin(a0 - 0.63)) * 0.006
		var pr := st + Vector3(cos(a0 + 0.63), 0, sin(a0 + 0.63)) * 0.006
		K._t(g, st, pl, p0, Color(0.95, 0.78, 0.3), Vector3.UP)
		K._t(g, st, p0, pr, Color(0.95, 0.78, 0.3), Vector3.UP)
	# the lesson notes beside, a pencil on them
	var c2 := c + Vector3(0.02, 0.0, 0.26)
	var b2s := Basis(Vector3.UP, 0.2)
	K._box(K._st(k, "paper"), c2 + Vector3(0, 0.0015, 0), Vector3(0.24, 0.003, 0.32), Color(0.98, 0.98, 0.96), b2s)
	_sheet(k, c2 + Vector3(0, 0.0036, 0), b2s * Vector3.LEFT, b2s * Vector3.BACK, 0.24, 0.32, "notes")
	pencil(k, c2 + Vector3(0, 0.008, 0) + b2s * Vector3(-0.07, 0, -0.1), (b2s * Vector3(1, 0, 0.35)).normalized(), 0.15, PENCILS[0], true)


# A sharpened pencil from `base` along `dir`: a painted hexagonal body, the bare wood cone, the lead's point; `ends`
# a brass ferrule and a pink rubber on the other end.
static func pencil(k: Dictionary, base: Vector3, dir: Vector3, ln: float, col: Color, ends: bool) -> void:
	var paint := K._st(k, "paint")
	var tip := base + dir * ln
	K._sweep(paint, [base, tip], [0.0045, 0.0045], 6, col, {"hard": true, "open": true})
	K._sweep(paint, [tip, tip + dir * 0.017], [0.0045, 0.0017], 6, Color("#e2c49a"), {"open": true})
	K._sweep(K._st(k, "gloss"), [tip + dir * 0.017, tip + dir * 0.0232], [0.0017, 0.0001], 6, Color("#2b2b30"), {"open": true})
	if ends:
		K._sweep(K._st(k, "ch_gold"), [base, base - dir * 0.011], [0.0047, 0.0047], 6, Color(0.82, 0.7, 0.42), {"open": true})
		K._sweep(K._st(k, "gloss"), [base - dir * 0.011, base - dir * 0.02], [0.0044, 0.0036], 6, Color("#f08aa0"), {"open": true})


# The bookshelf against the front wall, right of the window: three shelves of books, a globe and a plant on top.
static func _bookshelf(k: Dictionary) -> void:
	var paint := K._st(k, "paint")
	var x0: float = SHELF[0]
	var x1: float = SHELF[1]
	var z1 := C.FZ - C.T - 0.04
	var z0 := z1 - 0.34
	var f := C.F1
	var col := Color("#f3efe6")
	O.bx(paint, Vector3(x0, f, z0), Vector3(x0 + 0.025, f + 1.3, z1), col)
	O.bx(paint, Vector3(x1 - 0.025, f, z0), Vector3(x1, f + 1.3, z1), col)
	O.bx(paint, Vector3(x0 - 0.01, f + 1.3, z0 - 0.015), Vector3(x1 + 0.01, f + 1.33, z1), col.lightened(0.02))
	O.bx(paint, Vector3(x0 + 0.025, f, z0 + 0.02), Vector3(x1 - 0.025, f + 0.08, z0 + 0.04), col.darkened(0.08))
	O.bx(paint, Vector3(x0 + 0.025, f, z1 - 0.012), Vector3(x1 - 0.025, f + 1.3, z1), col.darkened(0.05))
	# kept as a library is (Ted, Dec 9: "make it look organized"): each shelf holds sets, every book of a set the same
	# colour, size and lettering, tallest set first, spines flush with the shelf's edge, a gilt bookend at the end
	var shelves := [f + 0.08, f + 0.48, f + 0.88]
	for si in shelves.size():
		var y: float = shelves[si]
		O.bx(paint, Vector3(x0 + 0.025, y - 0.022, z0), Vector3(x1 - 0.025, y, z1 - 0.012), col)
		var x := x0 + 0.03
		for s: Array in SHELF_SETS[si]:
			var c: Color = BOOKS[int(s[0])]
			var th: float = s[2]
			var hgt: float = s[3]
			var dp: float = s[4]
			for i in int(s[1]):
				book(k, Vector3(x + th * 0.5, y, z0 + 0.012 + dp * 0.5), Vector3(dp, th, hgt), c, Basis(Vector3.UP, PI), false, int(s[5]))
				x += th + 0.0025
			x += 0.004
		_bookend(k, Vector3(x + 0.004, y, z0 + 0.13))
	_globe(k, Vector3((x0 + x1) * 0.5 - 0.2, f + 1.33, (z0 + z1) * 0.5))
	_plant(k, Vector3(x1 - 0.18, f + 1.33, (z0 + z1) * 0.5))


# A gilt bookend at the end of a row: an upright plate with a little wing standing out of it, on a foot plate.
static func _bookend(k: Dictionary, at: Vector3) -> void:
	var g := K._st(k, "ch_gilt")
	var gc := Color(0.9, 0.74, 0.36)
	O.bx(g, at + Vector3(-0.004, 0.0, -0.08), at + Vector3(0.006, 0.17, 0.08), gc)
	O.bx(g, at + Vector3(0.006, 0.0, -0.08), at + Vector3(0.05, 0.006, 0.08), gc)
	K._ring(g, at + Vector3(0.012, 0.19, 0.0), Vector3.BACK, Vector3.UP, 0.035, 0.005, gc, 8, 3)
	for j in 2:   # a little wing of two feathers, off the upright, away from the books
		var a := 0.5 + 0.45 * j
		var dir := Vector3(0.12, cos(a), -sin(a)).normalized()
		K._blob(g, at + Vector3(0.012, 0.1, 0.01) + dir * 0.04, Vector3(0.042 - j * 0.006, 0.011, 0.004), gc, {"lat": 2, "lon": 6}, Basis(dir, Vector3(1, 0, 0).cross(dir).normalized(), Vector3(1, 0, 0)).orthonormalized())


# Every book's title (Ted, Dec 10, T10: "all the Angel School books should have writing on the bindings"; Dec 14:
# "way too uniform. Some of it should be pretty"): a picture of it from spines.png on a quad just off the spine, in
# the dressing ("tex_spines": the letters gilt, with a struck edge, or printed ink). On the shelf the titles read up the
# spine, every book of a set the same size of letter; the volume numbers stand upright in the style-3 bands. The books
# lying on desks carry theirs along the spine. (These were Label3Ds, a draw each: now one surface for all of them.)
static func _titles(k: Dictionary) -> void:
	var st := K._st(k, "tex_spines")
	K._flat(st)
	var z0 := C.FZ - C.T - 0.04 - 0.34
	var shelves := [C.F1 + 0.08, C.F1 + 0.48, C.F1 + 0.88]
	var bas := Basis(Vector3.UP, PI)
	for si in shelves.size():
		var x: float = SHELF[0] + 0.03
		for j in SHELF_SETS[si].size():
			var s: Array = SHELF_SETS[si][j]
			var n := int(s[1])
			var th: float = s[2]
			var hgt: float = s[3]
			var dp: float = s[4]
			var style := int(s[5])
			var zone: Array = SPINE_TEXT[style]
			var vols: Array = LT.SHELF[si][j]
			var ink := _ink(zone[2], BOOKS[int(s[0])])
			var mode := 1.0 if ink == GILT_INK else 0.0
			# (each as big as its spine allows: a long title goes on two lines in the picture)
			var along := hgt * (float(zone[1]) - float(zone[0])) * 0.92
			var across := th * (0.6 if style == 1 else 0.72)
			for i in n:
				var at := Vector3(x + th * 0.5, float(shelves[si]), z0 + 0.012 + dp * 0.5)
				var face := dp * 0.5 + 0.0022   # (just off the spine, its bands and labels)
				var ym := hgt * (float(zone[0]) + float(zone[1])) * 0.5
				var tr: Rect2i = vols[i][0]
				var lh := minf(across, along * float(tr.size.y) / float(tr.size.x))
				var ln := lh * float(tr.size.x) / float(tr.size.y)
				# reading up the spine: the letters' tops toward the book's -x (the reader's left)
				_glyphs(st, at, bas, Vector3(-lh * 0.5, ym - ln * 0.5, face), Vector3(0, ln, 0), Vector3(lh, 0, 0), tr, ink, mode)
				if vols[i][1] != null:   # the number in the band at the foot, upright, printed
					var nr: Rect2i = vols[i][1]
					var nh := minf(hgt * 0.14 * 0.62, th * 0.7 * float(nr.size.y) / float(nr.size.x))
					var nl := nh * float(nr.size.x) / float(nr.size.y)
					_glyphs(st, at, bas, Vector3(-nl * 0.5, hgt * 0.19 + nh * 0.5, face), Vector3(nl, 0, 0), Vector3(0, -nh, 0), nr, DARK_INK, 0.0)
				x += th + 0.0025
			x += 0.004
	# the books lying on desks and the teacher's pile: along the spine (the book's -x, rounded), between its bands
	var flat := []
	for fi in 2:
		var f: float = _floors()[fi]
		var n := 0
		for z: float in C.DESK_Z:
			for dx: float in _desk_x(fi):
				var db := _desk_book(Vector3(dx, f, z), fi, n)
				if not db.is_empty():
					db.append(LT.DESK[flat.size() % LT.DESK.size()])
					flat.append(db)
				n += 1
	var pile := _pile()
	for i in pile.size():
		var b: Array = pile[i]
		b.append(LT.PILE[i])
		flat.append(b)
	for b: Array in flat:
		var sz: Vector3 = b[1]
		var t := sz.y
		var r: Rect2i = b[4]
		var lh := minf(t * 0.46, sz.z * 0.3 * float(r.size.y) / float(r.size.x))
		var ln := lh * float(r.size.x) / float(r.size.y)
		var sx := -sz.x * 0.5 + 0.0035 + 0.001 - t * 0.5 * 0.55 - 0.0014
		var ink := _ink(false, b[2])
		# (read from the spine's side: along +z, the letters' tops up)
		_glyphs(st, b[0], b[3], Vector3(sx, t * 0.5 + lh * 0.5, -ln * 0.5), Vector3(0, 0, ln), Vector3(0, -lh, 0), r, ink, 1.0 if ink == GILT_INK else 0.0)


# One picture of lettering from spines.png: from the corner `o` (the letters' start, at their top: in `bas` about `at`)
# `run` along the line and `down` from their tops to their feet; the colour says the ink, its alpha 1 gilt, 0 ink.
static func _glyphs(st: SurfaceTool, at: Vector3, bas: Basis, o: Vector3, run: Vector3, down: Vector3, r: Rect2i, ink: Color, mode: float) -> void:
	var sz := Vector2(LT.SPINES_SIZE)
	var u0 := Vector2(r.position) / sz
	var u1 := Vector2(r.end) / sz
	var a := at + bas * o
	var b := at + bas * (o + run)
	var c := at + bas * (o + run + down)
	var d := at + bas * (o + down)
	var out := (bas * down).cross(bas * run).normalized()
	var col := Color(ink.r, ink.g, ink.b, mode)
	K._t(st, a, b, c, col, out, u0, Vector2(u1.x, u0.y), u1)
	K._t(st, a, c, d, col, out, u0, u1, Vector2(u0.x, u1.y))


# The letters' colour: ink on a paper label; else gilt, or dark where gilt would vanish on a bright cloth (yellow, pink, orange).
static func _ink(paper: bool, cloth: Color) -> Color:
	return DARK_INK if paper or cloth.v > 0.8 else GILT_INK


static func _globe(k: Dictionary, g: Vector3) -> void:
	var gloss := K._st(k, "gloss")
	K._lathe(gloss, [[0.0, 0.0], [0.11, 0.0, true], [0.1, 0.03], [0.03, 0.05], [0.02, 0.16], [0.0, 0.16]], g, 24, Color("#3b2a1e"))
	var ctr := g + Vector3(0, 0.37, 0)
	var tilt := Basis(Vector3.RIGHT, 0.41)
	var mer := []
	var rad := []
	for i in 13:
		var a := PI * (0.12 + 0.76 * i / 12.0) + PI * 0.5
		mer.append(ctr + tilt * Vector3(0, sin(a), cos(a)) * 0.215)
		rad.append(0.007)
	K._sweep(K._st(k, "ch_gold"), mer, rad, 5, Color(0.85, 0.66, 0.25))
	K._sweep(K._st(k, "ch_gold"), [g + Vector3(0, 0.15, 0), mer[mer.size() - 1]], [0.009, 0.009], 5, Color(0.85, 0.66, 0.25))
	K._blob(K._st(k, "globe"), ctr, Vector3(0.2, 0.2, 0.2), Color.WHITE, {"lat": 13, "lon": 24}, tilt)


static func _plant(k: Dictionary, pp: Vector3) -> void:
	var gloss := K._st(k, "gloss")
	K._lathe(gloss, [[0.0, 0.0], [0.09, 0.0, true], [0.12, 0.16], [0.13, 0.16, true], [0.13, 0.19], [0.11, 0.19, true], [0.11, 0.17]], pp, 14, Color("#b8623a"))
	# the potting soil (Ted, Dec 9: not the pot's glaze), heaped a little round the stems, a few pebbles on it
	K._lathe(K._st(k, "soil"), [[0.11, 0.17], [0.07, 0.178], [0.025, 0.184], [0.0, 0.185]], pp, 14, Color("#4a3322"))
	for i in 4:
		var a := 1.3 + i * 1.7
		K._blob(K._st(k, "gloss"), pp + Vector3(cos(a) * 0.075, 0.178, sin(a) * 0.075), Vector3(0.008, 0.005, 0.007), Color("#d8d0c2").darkened(0.1 * (i % 3)), {"lat": 2, "lon": 5})
	# the plant (Ted, Dec 10, T11: the leaves "just look like diamonds"): a peace lily's kind of leaf on each stalk, a
	# blade wide near its foot and drawn out to a point, folded a little along a paler midrib, arching over and
	# drooping at the tip; the stalks fan out over the shelf and never reach the walls (x 5.73, z 3.23) or the globe
	var rng := RandomNumberGenerator.new()
	rng.seed = 92
	var paint := K._st(k, "paint")
	var leaf := K._st(k, "cloth")   # (two-sided)
	var base := pp + Vector3(0, 0.17, 0)
	for i in 7:
		var a := TAU * i / 7.0 + rng.randf() * 0.4 + 0.3
		var d := Vector3(cos(a), 0.0, sin(a))
		# how far out this way before a wall or the globe (with a margin)
		var room := 0.34
		if d.x > 0.01:
			room = minf(room, (5.71 - base.x) / d.x)
		if d.x < -0.01:
			room = minf(room, (base.x - 5.2) / -d.x)
		if d.z > 0.01:
			room = minf(room, (3.21 - base.z) / d.z)
		var reach := clampf(room, 0.12, 0.34)
		var up := rng.randf_range(0.55, 1.1)
		var tip := base + d * reach * 0.3 + Vector3(0, 0.09 + up * 0.1, 0)
		var mid := base.lerp(tip, 0.5) + Vector3(0, 0.03, 0) - d * 0.01
		K._sweep(paint, [base, mid, tip], [0.005, 0.0042, 0.0034], 4, Color("#3f7d3a"), {"open": true})
		var col := Color("#3f8a3a").darkened(rng.randf() * 0.22)
		_leaf(leaf, tip, (tip - mid).normalized(), reach * 0.64, clampf(reach * 0.27, 0.04, 0.088), rng.randf_range(0.7, 1.1), col)


# A leaf on the end of a stalk: from `at`, setting off along the stalk (`dir0`), `ln` long and `wid` across at its
# widest (a third of the way up), arching over and drooping (`droop`) to a point; its two halves folded up a little
# along the midrib. Drawn once, two-sided (the cloth bucket), shaded smooth across.
static func _leaf(st: SurfaceTool, at: Vector3, dir0: Vector3, ln: float, wid: float, droop: float, col: Color) -> void:
	var hd := Vector3(dir0.x, 0.0, dir0.z).normalized()
	var side := hd.cross(Vector3.UP).normalized()
	var e0 := asin(clampf(dir0.y, -1.0, 1.0))
	var us := [0.0, 0.1, 0.24, 0.4, 0.57, 0.74, 0.89, 1.0]
	var mids := []
	var lefts := []
	var rights := []
	var ups := []
	var p := at
	for j in us.size():
		var u: float = us[j]
		if j > 0:
			var um := (u + float(us[j - 1])) * 0.5
			var e := lerpf(e0 + 0.1, -0.45 * droop, pow(um, 0.8))
			p += (hd * cos(e) + Vector3.UP * sin(e)) * (u - float(us[j - 1])) * ln
		var e1 := lerpf(e0 + 0.1, -0.45 * droop, pow(u, 0.8))
		var dir := hd * cos(e1) + Vector3.UP * sin(e1)
		var upb := side.cross(dir).normalized()
		var w := wid * 0.5 * pow(maxf(sin(PI * pow(u, 0.62)), 0.0), 0.85)
		mids.append(p)
		lefts.append(p + side * w + upb * w * 0.28)
		rights.append(p - side * w + upb * w * 0.28)
		ups.append(upb)
	var rib := col.lightened(0.28)
	var rim := col.darkened(0.1)
	K._grp(st)
	for j in us.size() - 1:
		var out: Vector3 = (ups[j] + ups[j + 1]).normalized()
		for e: Array in [lefts, rights]:
			if j < us.size() - 2:
				K._t(st, mids[j], mids[j + 1], e[j + 1], rib, out, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6), rib, rim)
			if j > 0:
				K._t(st, mids[j], e[j + 1], e[j], rib, out, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6), rim, rim)


# The round reading table and the atlas open on it.
static func _reading_table(k: Dictionary) -> void:
	var gloss := K._st(k, "gloss")
	var c := TABLE + Vector3(0, C.F1, 0)
	K._lathe(gloss, [[0.0, 0.0], [0.3, 0.0, true], [0.3, 0.03], [0.07, 0.06, true], [0.06, 0.66], [0.12, 0.68, true], [0.0, 0.68]], c, 14, Color("#8a6038"))
	K._lathe(gloss, [[0.0, 0.68], [0.55, 0.68, true], [0.56, 0.7], [0.55, 0.72, true], [0.0, 0.72]], c, 24, Color("#c49864"))
	var top := c + Vector3(0, 0.72, 0)
	var yaw := Basis(Vector3.UP, 0.5)
	# the atlas, open (Ted, Dec 10, T13: no gap between the halves): the case flat under both, the page blocks meeting
	# in the gutter with their maps curving down into it, headbands at the gutter's ends
	var paper := Color(0.96, 0.94, 0.87, 1.0)
	_spread(k, top, yaw, 0.375, 0.52, 0.006, 0.014, 0.07, 0.15, Color("#24456e"), K._st(k, "atlas"), K._st(k, "pages"), Color.WHITE, paper, true)
	for sz: float in [-1.0, 1.0]:
		K._sweep(K._st(k, "gloss"), [top + yaw * Vector3(-0.012, 0.0095, sz * 0.2615), top + yaw * Vector3(0.0, 0.0085, sz * 0.262), top + yaw * Vector3(0.012, 0.0095, sz * 0.2615)],
				[0.0028, 0.0028, 0.0028], 4, Color("#b8322a"))


# An open book lying flat: `at` the middle of its spine on what it lies on, `bas` turns it (x across the spread, z from
# the head to the tail). One case under both halves, `bt` thick, as an open book's boards and spine lie; on it two page
# blocks `pw` wide (gutter to fore-edge), `pd` deep and `th` thick that meet in the gutter: their tops dive down into it
# over `dip` (to a fifth of their thickness) and ease a little toward the fore-edge (`ease`). The tops go into `top`
# (with `atlas`, UV x is -1..1 across the spread and y -1..1 head to tail, as the atlas shader reads them), the head,
# tail and fore-edge into `edges` (alpha 1: the leaves lie flat). Returns the page top's height at a distance x out
# from the gutter (a Callable), for anything drawn on the pages.
static func _spread(k: Dictionary, at: Vector3, bas: Basis, pw: float, pd: float, bt: float, th: float, dip: float, ease: float, cover: Color,
		top: SurfaceTool, edges: SurfaceTool, top_col: Color, edge_col: Color, atlas := false, pics := []) -> Callable:
	var h := func(x: float) -> float:
		var u := clampf(x / dip, 0.0, 1.0)
		return bt + th * (0.2 + 0.8 * sin(u * PI * 0.5)) * (1.0 - ease * pow(x / pw, 2.0))
	K._box(K._st(k, "paint"), at + bas * Vector3(0, bt * 0.5, 0), Vector3(pw * 2.0 + 0.012, bt, pd + 0.014), cover, bas)
	var xs := [0.0, dip * 0.12, dip * 0.32, dip * 0.6, dip, pw] if dip > 0.04 else [0.0, dip * 0.3, dip * 0.65, dip, pw]
	if atlas:
		xs.insert(xs.size() - 1, (dip + pw) * 0.5)
	var hz := pd * 0.5
	var up := bas * Vector3.UP
	for s: float in [-1.0, 1.0]:
		K._grp(top)
		for i in (xs.size() - 1 if pics.is_empty() else 0):
			var xa: float = xs[i]
			var xb: float = xs[i + 1]
			var a := at + bas * Vector3(s * xa, h.call(xa), -hz)
			var b := at + bas * Vector3(s * xb, h.call(xb), -hz)
			var c := at + bas * Vector3(s * xb, h.call(xb), hz)
			var d := at + bas * Vector3(s * xa, h.call(xa), hz)
			var ua := Vector2(s * xa / pw, -1.0) if atlas else Vector2(0, 0.6)
			var ub := Vector2(s * xb / pw, -1.0) if atlas else Vector2(0, 0.6)
			K._t(top, a, b, c, top_col, up, ua, ub, ub + Vector2(0, 2) if atlas else ub)
			K._t(top, a, c, d, top_col, up, ua, ub + Vector2(0, 2) if atlas else ub, ua + Vector2(0, 2) if atlas else ua)
		if not pics.is_empty():   # (each page its own picture: [left, right] UV rectangles)
			_page_pic(top, at, bas, s, xs, h, pw, hz, pics[0 if s < 0.0 else 1])
		# the head and the tail: the block's section (the leaves' edges), and the fore-edge
		K._flat(edges)
		for sz: float in [-1.0, 1.0]:
			var sec := PackedVector2Array([Vector2(0.0, bt)])
			for x: float in xs:
				sec.append(Vector2(x, h.call(x)))
			sec.append(Vector2(pw, bt))
			var idx := Geometry2D.triangulate_polygon(sec)
			for j in range(0, idx.size(), 3):
				var q := []
				for e in 3:
					q.append(at + bas * Vector3(s * sec[idx[j + e]].x, sec[idx[j + e]].y, sz * hz))
				K._t(edges, q[0], q[1], q[2], edge_col, bas * Vector3(0, 0, sz))
		var hf: float = h.call(pw)
		K._q(edges, at + bas * Vector3(s * pw, bt, -hz), at + bas * Vector3(s * pw, bt, hz), at + bas * Vector3(s * pw, hf, hz), at + bas * Vector3(s * pw, hf, -hz), edge_col, bas * Vector3(s, 0, 0))
	return h


# One page's top as a picture (for _spread): the same strips as a plain page, the picture's left edge at the fore-edge
# of the left page and at the gutter of the right one, its top at the head (-z).
static func _page_pic(top: SurfaceTool, at: Vector3, bas: Basis, s: float, xs: Array, h: Callable, pw: float, hz: float, r: Rect2) -> void:
	var up := bas * Vector3.UP
	var u := func(x: float) -> float:
		return r.position.x + r.size.x * ((1.0 - x / pw) if s < 0.0 else x / pw)
	for i in xs.size() - 1:
		var xa: float = xs[i]
		var xb: float = xs[i + 1]
		var a := at + bas * Vector3(s * xa, h.call(xa), -hz)
		var b := at + bas * Vector3(s * xb, h.call(xb), -hz)
		var c := at + bas * Vector3(s * xb, h.call(xb), hz)
		var d := at + bas * Vector3(s * xa, h.call(xa), hz)
		var ua := Vector2(u.call(xa), r.position.y)
		var ub := Vector2(u.call(xb), r.position.y)
		var dv := Vector2(0, r.size.y)
		K._t(top, a, b, c, Color.WHITE, up, ua, ub, ub + dv)
		K._t(top, a, c, d, Color.WHITE, up, ua, ub + dv, ua + dv)


# Coat hooks on the front wall by the door, two backpacks and a raincoat on them.
static func _hooks(k: Dictionary) -> void:
	var paint := K._st(k, "paint")
	var z := C.FZ - C.T - 0.04
	O.bx(paint, Vector3(1.25, C.F1 + 1.32, z - 0.025), Vector3(2.65, C.F1 + 1.44, z), Color("#b88a57"))
	for i in 5:
		var x := 1.4 + i * 0.28
		var hb := Vector3(x, C.F1 + 1.38, z - 0.025)
		K._sweep(K._st(k, "ch_gold"), [hb, hb + Vector3(0, 0.01, -0.06), hb + Vector3(0, 0.06, -0.075)], [0.008, 0.008, 0.007], 5, Color(0.86, 0.7, 0.36))
	# what hangs on them (Ted, Dec 9: they must read as what they are): a school rucksack, a satchel, a raincoat
	_rucksack(k, Vector3(1.4, C.F1, z), Color("#d0453a"))
	_satchel(k, Vector3(1.96, C.F1, z), Color("#3a6fc4"))
	_raincoat(k, Vector3(2.52, C.F1, z), Color("#f2c21a"))


# A school rucksack hung by its grab loop (at = under its hook on the floor, z the wall's face): a soft body with a
# zip round the top, a zipped front pocket with a halo badge, a bottle in the side pocket, the shoulder straps.
static func _rucksack(k: Dictionary, at: Vector3, col: Color) -> void:
	var cloth := K._st(k, "cloth")
	var gloss := K._st(k, "gloss")
	var x := at.x
	var y := at.y
	var zc := at.z - 0.11
	var top := y + 1.265
	K._grp(cloth)
	P.sb(cloth, Vector3(x, y + 1.075, zc), Vector3(0.3, 0.38, 0.15), 0.065, col, Basis(), 1)
	# the grab loop over the hook
	K._sweep(cloth, [Vector3(x - 0.035, top - 0.01, zc + 0.01), Vector3(x - 0.014, y + 1.405, at.z - 0.07), Vector3(x + 0.014, y + 1.405, at.z - 0.07), Vector3(x + 0.035, top - 0.01, zc + 0.01)],
			[0.008, 0.008, 0.008, 0.008], 4, col.darkened(0.35), {"squash": Vector2(1.0, 0.35), "side": Vector3.BACK})
	# the main zip, over the top from side to side, two pullers at the top
	var zip := [Vector3(x - 0.088, y + 0.95, zc - 0.0765)]
	var zr := []
	for i in 9:
		var a := PI * i / 8.0
		zip.append(Vector3(x - cos(a) * 0.088, y + 1.08 + sin(a) * 0.115, zc - 0.0765))
	zip.append(Vector3(x + 0.088, y + 0.95, zc - 0.0765))
	for p: Vector3 in zip:
		zr.append(0.0045)
	K._sweep(gloss, zip, zr, 4, Color(0.15, 0.15, 0.17), {"open": true, "squash": Vector2(1.0, 0.5), "side": Vector3.FORWARD})
	for s: float in [-1.0, 1.0]:
		var zp: Vector3 = zip[5] + Vector3(s * 0.025, -0.022, -0.006)
		K._box(K._st(k, "ch_gold"), zp, Vector3(0.012, 0.035, 0.004), Color(0.86, 0.7, 0.36))
	# the front pocket and its zip, a halo badge pinned on it
	var pc := Vector3(x, y + 0.99, zc - 0.088)
	K._grp(cloth)
	P.sb(cloth, pc, Vector3(0.22, 0.17, 0.05), 0.022, col.darkened(0.12), Basis(), 1)
	K._sweep(gloss, [pc + Vector3(-0.09, 0.055, -0.026), pc + Vector3(0, 0.07, -0.026), pc + Vector3(0.09, 0.055, -0.026)], [0.0035, 0.0035, 0.0035], 4, Color(0.15, 0.15, 0.17), {"open": true})
	K._box(K._st(k, "ch_gold"), pc + Vector3(0.07, 0.04, -0.03), Vector3(0.01, 0.03, 0.004), Color(0.86, 0.7, 0.36))
	K._ring(K._st(k, "ch_gilt"), pc + Vector3(-0.045, -0.02, -0.027), Vector3.RIGHT, Vector3.UP, 0.02, 0.0045, Color(0.92, 0.76, 0.36), 8, 3)
	# a water bottle in the mesh pocket on its right side
	var bt := Vector3(x + 0.168, y + 0.9, zc)
	K._lathe(gloss, [[0.0, 0.0], [0.03, 0.0, true], [0.032, 0.02], [0.032, 0.17], [0.022, 0.2, true], [0.016, 0.205], [0.016, 0.228, true], [0.0, 0.228]], bt, 10, Color("#5fc3e8"))
	K._grp(cloth)
	P.sb(cloth, bt + Vector3(-0.006, 0.05, 0), Vector3(0.05, 0.1, 0.085), 0.02, col.darkened(0.3), Basis(), 1)
	# the shoulder straps, padded, from the top of the back down to the bottom corners
	for s: float in [-1.0, 1.0]:
		K._sweep(cloth, [Vector3(x + s * 0.06, top - 0.03, zc + 0.07), Vector3(x + s * 0.13, y + 1.12, zc + 0.05), Vector3(x + s * 0.155, y + 0.97, zc + 0.045), Vector3(x + s * 0.13, y + 0.9, zc + 0.06)],
				[0.012, 0.014, 0.012, 0.01], 4, col.darkened(0.4), {"squash": Vector2(1.0, 0.45), "side": Vector3.RIGHT})


# A satchel hung by its strap: a stiff body, the flap over its front fastened by two straps and buckles.
static func _satchel(k: Dictionary, at: Vector3, col: Color) -> void:
	var cloth := K._st(k, "cloth")
	var gold := Color(0.86, 0.7, 0.36)
	var x := at.x
	var y := at.y
	var zc := at.z - 0.085
	var leather := Color("#8a5a32")
	K._grp(cloth)
	P.sb(cloth, Vector3(x, y + 0.98, zc), Vector3(0.34, 0.26, 0.1), 0.03, col, Basis(), 1)
	# the flap: over the top and two thirds down the front
	K._grp(cloth)
	P.sb(cloth, Vector3(x, y + 1.025, zc - 0.056), Vector3(0.35, 0.19, 0.014), 0.006, col.darkened(0.18), Basis(), 1)
	K._grp(cloth)
	P.sb(cloth, Vector3(x, y + 1.112, zc - 0.005), Vector3(0.35, 0.014, 0.11), 0.006, col.darkened(0.18), Basis(), 1)
	for s: float in [-1.0, 1.0]:   # the straps and their buckles
		var bx := x + s * 0.09
		O.bx(K._st(k, "paint"), Vector3(bx - 0.014, y + 0.89, zc - 0.066), Vector3(bx + 0.014, y + 0.975, zc - 0.062), leather)
		O.bx(K._st(k, "paint"), Vector3(bx - 0.014, y + 0.95, zc - 0.068), Vector3(bx + 0.014, y + 1.02, zc - 0.064), leather.darkened(0.15))
		K._ring(K._st(k, "ch_gold"), Vector3(bx, y + 0.95, zc - 0.07), Vector3.RIGHT, Vector3.UP, 0.016, 0.003, gold, 8, 3, 0.004)
	# the strap, from the bag's ends up over the hook
	K._sweep(cloth, [Vector3(x - 0.17, y + 1.0, zc), Vector3(x - 0.13, y + 1.24, zc + 0.01), Vector3(x - 0.02, y + 1.405, at.z - 0.07), Vector3(x + 0.02, y + 1.405, at.z - 0.07), Vector3(x + 0.13, y + 1.24, zc + 0.01), Vector3(x + 0.17, y + 1.0, zc)],
			[0.016, 0.016, 0.016, 0.016, 0.016, 0.016], 4, leather, {"squash": Vector2(1.0, 0.2), "side": Vector3.BACK})


# A child's raincoat hung by its hood: the body falling from rounded shoulders to the hem, sleeves, toggles down
# the front, pocket flaps, the hood over the hook.
static func _raincoat(k: Dictionary, at: Vector3, col: Color) -> void:
	var cloth := K._st(k, "cloth")
	var x := at.x
	var y := at.y
	var zc := at.z - 0.095
	var sq := 0.32
	var prof := [[y + 0.6, 0.215], [y + 0.95, 0.175], [y + 1.17, 0.17], [y + 1.235, 0.12], [y + 1.27, 0.06]]
	var pts := []
	var rad := []
	for p: Array in prof:
		pts.append(Vector3(x, p[0], zc))
		rad.append(p[1])
	K._sweep(cloth, pts, rad, 12, col, {"squash": Vector2(1.0, sq), "side": Vector3.RIGHT})
	var front := func(yy: float, r: float) -> float:
		return zc - r * sq - 0.003
	# the sleeves, hanging at its sides, a cuff each
	for s: float in [-1.0, 1.0]:
		K._sweep(cloth, [Vector3(x + s * 0.15, y + 1.16, zc), Vector3(x + s * 0.2, y + 0.95, zc - 0.005), Vector3(x + s * 0.21, y + 0.74, zc - 0.01)], [0.048, 0.046, 0.043], 8, col.darkened(0.04))
		K._sweep(cloth, [Vector3(x + s * 0.21, y + 0.76, zc - 0.01), Vector3(x + s * 0.212, y + 0.72, zc - 0.01)], [0.046, 0.046], 8, col.darkened(0.15))
		# a pocket flap
		var py := y + 0.8
		var fz: float = front.call(py, 0.2)
		O.bx(cloth, Vector3(x + s * 0.06, py, fz - 0.006), Vector3(x + s * 0.15, py + 0.035, fz + 0.004), col.darkened(0.12))
	# the placket and its toggles
	for i in 4:
		var ty := y + 0.72 + i * 0.13
		var r: float = lerpf(0.215, 0.17, clampf((ty - y - 0.6) / 0.57, 0.0, 1.0))
		var fz: float = front.call(ty, r)
		K._box(K._st(k, "gloss"), Vector3(x, ty, fz - 0.004), Vector3(0.04, 0.012, 0.012), Color("#1f3a6b"))
		K._sweep(K._st(k, "gloss"), [Vector3(x - 0.03, ty, fz - 0.001), Vector3(x + 0.03, ty, fz - 0.001)], [0.0025, 0.0025], 3, Color(0.2, 0.2, 0.22), {"open": true})
	O.bx(cloth, Vector3(x - 0.012, y + 0.6, zc - 0.215 * sq - 0.002), Vector3(x + 0.012, y + 1.18, zc - 0.17 * sq + 0.004), col.darkened(0.08))
	# the hood, hung ON the hook (Ted, Dec 10, T12: the peg went through it): the hook goes in at its open side against
	# the rail and its crown lies over the hook's raised tip, so the hood falls from there to the collar in a soft
	# peak with the whole hook inside it (hook: from the rail at y 1.38, z - 0.025, out to its tip at y 1.44,
	# z - 0.1, 7-8 mm thick; the hood's section stays at least 3 mm outside that, measured on its flat facets)
	var hz := at.z - 0.085
	var hood := [[y + 1.25, 0.1], [y + 1.31, 0.106], [y + 1.36, 0.098], [y + 1.41, 0.075], [y + 1.45, 0.045], [y + 1.472, 0.018], [y + 1.478, 0.003]]
	var hp := []
	var hr := []
	for h: Array in hood:
		hp.append(Vector3(x, h[0], hz))
		hr.append(h[1])
	K._sweep(cloth, hp, hr, 8, col.darkened(0.06), {"squash": Vector2(1.0, 0.62), "side": Vector3.RIGHT})


# The downstairs lights (Ted, Dec 9: the fluorescent fittings should be "something more heavenly"): still two
# tubes, now a warm soft white, in a white enamel fitting hung on gilt rods from gilt roses; the reflectors either
# side flare out to gilt lips, the ends are gilt plates, and from each end a little gilt wing sweeps up and out, so
# every fitting flies.
static func _fluorescent(k: Dictionary, ceil: Vector3) -> void:
	var paint := K._st(k, "gloss")   # (white stove enamel)
	var g := K._st(k, "ch_gilt")
	var gold := Color(0.92, 0.76, 0.38)
	var body := Color(0.96, 0.96, 0.95)
	var y := ceil.y - 0.32
	var c := Vector3(ceil.x, y, ceil.z)
	var L := 1.24
	O.bx(paint, c + Vector3(-L * 0.5, 0.0, -0.1), c + Vector3(L * 0.5, 0.07, 0.1), body)
	for sz: float in [-1.0, 1.0]:   # the reflectors, leaning out, and their gilt lips
		var rb := Basis(Vector3.RIGHT, -sz * 0.5)
		var rc := c + Vector3(0, -0.028, sz * 0.112)
		K._box(K._st(k, "paint"), rc, Vector3(L - 0.03, 0.07, 0.008), Color(0.95, 0.95, 0.96), rb)
		K._box(g, rc + rb * Vector3(0, -0.037, 0), Vector3(L - 0.02, 0.008, 0.014), gold, rb)
	for sx: float in [-1.0, 1.0]:
		var ex := c.x + sx * (L * 0.5 + 0.006)
		O.bx(g, Vector3(ex - 0.008, y - 0.07, c.z - 0.135), Vector3(ex + 0.008, y + 0.082, c.z + 0.135), gold)
		# a little wing: three gilt feathers sweeping up and out from the end plate
		for j in 2:
			var dir := Vector3(sx * (0.75 - 0.2 * j), 0.45 + 0.3 * j, 0.0).normalized()
			var root := Vector3(ex + sx * 0.008, y + 0.03 - 0.02 * j, c.z)
			K._blob(g, root + dir * (0.105 - 0.02 * j), Vector3(0.115 - 0.025 * j, 0.03, 0.004), gold, {"lat": 2, "lon": 5}, Basis(dir, Vector3.BACK.cross(dir).normalized(), Vector3.BACK))
		# the rods and their roses
		var rx := c.x + sx * L * 0.33
		K._sweep(g, [Vector3(rx, y + 0.07, c.z), Vector3(rx, ceil.y - 0.012, c.z)], [0.005, 0.005], 5, gold, {"open": true})
		K._lathe(g, [[0.0, -0.012], [0.045, -0.012, true], [0.035, 0.0], [0.0, 0.0]], Vector3(rx, ceil.y, c.z), 6, gold)
	# two tubes, end plate to end plate
	for sz: float in [-1.0, 1.0]:
		var tz := c.z + sz * 0.05
		K._sweep(K._st(k, "tube"), [Vector3(c.x - L * 0.5 + 0.002, y - 0.02, tz), Vector3(c.x + L * 0.5 - 0.002, y - 0.02, tz)], [0.014, 0.014], 6, Color.WHITE, {"open": true})   # (its ends are in the end plates)


# ---------------------------------------------------------------- upstairs

# The angels' ceiling: a soft sky with clouds and a few gold stars (SKY_SHADER), over the classroom.
static func _sky(k: Dictionary) -> void:
	var st := K._st(k, "sky")
	var y := C.CEIL - 0.008
	var a := Vector3(C.PX + C.PT * 0.5 + 0.004, y, -C.D * 0.5 + C.T + 0.004)
	var b := Vector3(C.W * 0.5 - C.T - 0.004, y, C.FZ - C.T - 0.004)
	K._flat(st)
	K._q(st, a, Vector3(b.x, y, a.z), b, Vector3(a.x, y, b.z), Color.WHITE, Vector3.DOWN)
	# a cornice of gilt round the edge of the sky
	var g := K._st(k, "ch_gold")
	var gold := Color(0.9, 0.72, 0.32)
	O.bx(g, Vector3(a.x, y - 0.04, a.z), Vector3(b.x, y, a.z + 0.03), gold)
	O.bx(g, Vector3(a.x, y - 0.04, b.z - 0.03), Vector3(b.x, y, b.z), gold)
	O.bx(g, Vector3(a.x, y - 0.04, a.z + 0.03), Vector3(a.x + 0.03, y, b.z - 0.03), gold)
	O.bx(g, Vector3(b.x - 0.03, y - 0.04, a.z + 0.03), Vector3(b.x, y, b.z - 0.03), gold)


# A halo lamp hung from the ceiling at `ceil` on three fine wires: a gilt ring with a glowing ring inside it.
static func _halo_lamp(k: Dictionary, ceil: Vector3, r: float, gold: Color, drop := 0.55) -> void:
	var c := ceil - Vector3(0, drop, 0)
	K._ring(K._st(k, "ch_gilt"), c, Vector3.RIGHT, Vector3.BACK, r, 0.03, gold, 16, 4)
	K._ring(K._st(k, "halo_glow"), c + Vector3(0, -0.012, 0), Vector3.RIGHT, Vector3.BACK, r - 0.045, 0.02, Color.WHITE, 16, 3)
	K._lathe(K._st(k, "ch_gilt"), [[0.0, -0.03], [0.07, -0.03, true], [0.06, 0.0], [0.0, 0.0]], ceil, 12, gold)
	for i in 3:
		var a := TAU * i / 3.0 + 0.3
		K._sweep(K._st(k, "steel"), [ceil - Vector3(0, 0.03, 0), c + Vector3(cos(a) * r, 0.03, sin(a) * r)], [0.002, 0.002], 3, Color(0.75, 0.75, 0.78))
	XS.halo_star(k, c, r * 0.22, drop)


# The teacher's lectern upstairs: white and gold, a sloped desk with the big book of lessons open on it.
static func _lectern(k: Dictionary, gold: Color) -> void:
	var c := C.TEACHER + Vector3(0, C.F2, 0)
	var m := K._st(k, "marble")
	var stone := Color(0.97, 0.96, 0.94)
	O.bx(m, c + Vector3(-0.33, 0.0, -0.26), c + Vector3(0.33, 0.08, 0.26), stone)
	K._lathe(m, [[0.0, 0.08], [0.16, 0.08, true], [0.12, 0.14], [0.1, 0.2, true], [0.085, 0.95], [0.13, 1.0, true], [0.0, 1.0]], c, 16, stone)
	K._ring(K._st(k, "ch_gold"), c + Vector3(0, 0.5, 0), Vector3.RIGHT, Vector3.BACK, 0.095, 0.012, gold, 16, 4)
	# turned half round (Ted, Dec 10: "rotate the lectern/book 180 degrees"): read from -z, the lip on that side
	var tilt := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.35)
	var dc := c + Vector3(0, 1.08, 0)
	K._box(m, dc, Vector3(0.68, 0.05, 0.5), stone, tilt)
	K._box(K._st(k, "ch_gold"), dc + tilt * Vector3(0, 0.03, 0.245), Vector3(0.68, 0.04, 0.015), gold, tilt)
	# the book of lessons, open (as_new's illuminated holy book)
	XS.holy_book(k, dc + tilt * Vector3(0, 0.025, -0.01), PI, 0.35, gold)
	# a basket of lost halos beside it
	var bk := c + Vector3(-0.6, 0, 0.35)
	K._lathe(K._st(k, "cloth"), [[0.0, 0.01], [0.2, 0.01, true], [0.24, 0.26], [0.22, 0.26, true], [0.18, 0.03], [0.0, 0.03]], bk, 16, Color("#c89a5a"))
	for i in 5:
		var a := TAU * i / 5.0
		K._ring(K._st(k, "ch_gilt"), bk + Vector3(cos(a) * 0.08, 0.22 + 0.02 * (i % 2), sin(a) * 0.08), Vector3.RIGHT.rotated(Vector3.UP, a), Vector3.UP.rotated(Vector3.RIGHT, 0.3 * (i - 2)), 0.1, 0.012, gold, 12, 3)


# A floor harp in the front corner, a real triangle: the fluted column standing at one end of the base, the
# soundbox rising from the other end and leaning away, the swan neck joining their tops, strings hung straight
# down from the neck to the rib on the ivory soundboard. A little halo floats over the column's crown.
static func _harp(k: Dictionary, gold: Color) -> void:
	var c := HARP + Vector3(0, C.F2, 0)
	var g := K._st(k, "ch_gilt")
	P.sb(g, c + Vector3(0, 0.04, 0.02), Vector3(0.3, 0.08, 0.88), 0.02, gold.darkened(0.12))
	# the column
	var cb := c + Vector3(0, 0, -0.33)
	K._lathe(g, [[0.0, 0.08], [0.065, 0.08, true], [0.06, 0.13], [0.042, 0.19, true], [0.033, 1.42], [0.046, 1.47, true],
			[0.062, 1.54], [0.05, 1.6, true], [0.0, 1.6]], cb, 12, gold)
	K._blob(g, cb + Vector3(0, 1.64, 0), Vector3(0.04, 0.045, 0.04), gold, {"lat": 4, "lon": 8})
	K._ring(K._st(k, "halo_glow"), cb + Vector3(0, 1.77, 0), Vector3.RIGHT, Vector3.BACK, 0.07, 0.009, Color.WHITE, 16, 3)
	# the swan neck, column top to soundbox top, with a scroll at the far end
	var n0 := cb + Vector3(0, 1.56, 0.02)
	var n1 := c + Vector3(0, 1.42, 0.4)
	var neck_at := func(t: float) -> Vector3:
		return n0.lerp(n1, t) + Vector3(0, 0.08 * sin(t * PI) + 0.05 * sin(t * TAU), 0)
	var neck := []
	var nr := []
	for i in 13:
		neck.append(neck_at.call(i / 12.0))
		nr.append(0.042 - 0.008 * i / 12.0)
	K._sweep(g, neck, nr, 8, gold, {"squash": Vector2(0.55, 1.0), "side": Vector3.RIGHT})
	K._ring(g, n1 + Vector3(0, 0.03, 0.035), Vector3.BACK, Vector3.UP, 0.04, 0.013, gold, 12, 4)
	# the soundbox: a tapered gilt box, its face toward the strings an ivory soundboard with a gilt rib
	var r0 := c + Vector3(0, 0.04, -0.2)
	var r1 := c + Vector3(0, 1.36, 0.36)
	var dir := (r1 - r0).normalized()
	var nrm := Vector3(0, dir.z, -dir.y)   # (toward the column and the strings)
	var bas := Basis(Vector3.RIGHT, dir, -nrm)
	var w0 := 0.15
	var w1 := 0.06
	var d0 := 0.1
	var d1 := 0.045
	K._block(g, r0, Vector2(w0, d0), r1, Vector2(w1, d1), gold, bas)
	var face := func(t: float, off: float) -> Vector3:
		return r0.lerp(r1, t) + nrm * (lerpf(d0, d1, t) + off)
	var hw := func(t: float) -> float:
		return lerpf(w0, w1, t)
	var ivory := Color(0.96, 0.93, 0.85)
	var pa: Vector3 = face.call(0.04, 0.005)
	var pb: Vector3 = face.call(0.97, 0.005)
	K._q(K._st(k, "paint"), pa - Vector3.RIGHT * (hw.call(0.04) - 0.02), pa + Vector3.RIGHT * (hw.call(0.04) - 0.02),
			pb + Vector3.RIGHT * (hw.call(0.97) - 0.012), pb - Vector3.RIGHT * (hw.call(0.97) - 0.012), ivory, nrm)
	K._sweep(g, [face.call(0.05, 0.012), face.call(0.96, 0.012)], [0.011, 0.008], 5, gold, {"side": Vector3.RIGHT})
	for sx: float in [-1.0, 1.0]:   # gilt beading down the soundboard's edges
		K._sweep(g, [face.call(0.02, 0.0) + Vector3.RIGHT * sx * (hw.call(0.02) - 0.006), face.call(0.98, 0.0) + Vector3.RIGHT * sx * (hw.call(0.98) - 0.004)],
				[0.009, 0.007], 4, gold)
	# the strings, plumb from the neck to the rib; every seventh red, every seventh but three blue
	var rb0: Vector3 = face.call(0.05, 0.012)
	var rb1: Vector3 = face.call(0.96, 0.012)
	var steel := K._st(k, "steel")
	for i in 19:
		var z := lerpf(-0.25, 0.27, i / 18.0) + c.z
		var bot := rb0.lerp(rb1, clampf((z - rb0.z) / (rb1.z - rb0.z), 0.0, 1.0))
		var top: Vector3 = neck_at.call(clampf((z - n0.z) / (n1.z - n0.z), 0.0, 1.0)) - Vector3(0, 0.03, 0)
		bot.z = z
		top.z = z
		var sc := Color(0.97, 0.93, 0.8)
		if i % 7 == 0:
			sc = Color(0.85, 0.15, 0.15)
		elif i % 7 == 3:
			sc = Color(0.2, 0.3, 0.8)
		K._sweep(steel, [top, bot], [0.0028, 0.0028], 3, sc)


# The halo toss, set up against the front wall (under the rule on the board): a white board on two feet with five
# gilt pegs at angles, three halos ringed on, the rest on the floor round a gold tape line to throw from.
static func _toss(k: Dictionary, gold: Color) -> void:
	var c := TOSS + Vector3(0, C.F2, 0)
	var paint := K._st(k, "paint")
	var lean := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.18)   # (faces the line, leaning back)
	var bc := c + Vector3(0, 0.6, -0.08)
	K._box(paint, bc, Vector3(0.84, 0.95, 0.035), Color(0.97, 0.96, 0.93), lean)
	for e: Array in [[Vector3(0, 0.475, 0), Vector3(0.88, 0.04, 0.05)], [Vector3(0, -0.475, 0), Vector3(0.88, 0.04, 0.05)], [Vector3(-0.44, 0, 0), Vector3(0.04, 0.99, 0.05)], [Vector3(0.44, 0, 0), Vector3(0.04, 0.99, 0.05)]]:
		K._box(K._st(k, "ch_gold"), bc + lean * (e[0] as Vector3), e[1], gold, lean)
	for sx: float in [-1.0, 1.0]:   # its feet
		K._box(paint, c + Vector3(sx * 0.36, 0.03, -0.06), Vector3(0.06, 0.06, 0.32), Color(0.85, 0.84, 0.8))
	var n := lean * Vector3.BACK
	var pegs := [Vector2(-0.25, 0.25), Vector2(0.25, 0.25), Vector2(0, 0), Vector2(-0.25, -0.25), Vector2(0.25, -0.25)]
	# its face: white paint with faded gold smears where halos have struck and slid round the pegs, and a few small
	# dents (TOSS_SHADER; UV in metres from the board's middle, up the board). The red score dots are gone (Ted, Dec 9).
	var fs := K._st(k, "toss")
	var fz := 0.0186
	K._flat(fs)
	var fa := bc + lean * Vector3(-0.42, 0.475, fz)
	var fb := bc + lean * Vector3(0.42, 0.475, fz)
	var fc := bc + lean * Vector3(0.42, -0.475, fz)
	var fd := bc + lean * Vector3(-0.42, -0.475, fz)
	K._t(fs, fa, fb, fc, Color.WHITE, n, Vector2(-0.42, 0.475), Vector2(0.42, 0.475), Vector2(0.42, -0.475))
	K._t(fs, fa, fc, fd, Color.WHITE, n, Vector2(-0.42, 0.475), Vector2(0.42, -0.475), Vector2(-0.42, -0.475))
	for i in pegs.size():
		var pv: Vector2 = pegs[i]
		var base := bc + lean * Vector3(pv.x, pv.y, 0.018)
		var tip := base + (n * 0.16 + Vector3(0, 0.07, 0))
		K._sweep(K._st(k, "ch_gilt"), [base, tip], [0.012, 0.01], 6, gold)
		K._blob(K._st(k, "ch_gilt"), tip, Vector3(0.016, 0.016, 0.016), gold, {"lat": 3, "lon": 6})
		if i in [0, 2, 4]:   # a halo hanging on it
			var h := base.lerp(tip, 0.55) + Vector3(0, -0.06, 0)
			K._ring(K._st(k, "ch_gilt"), h, Vector3.RIGHT, (Vector3.UP * 0.9 + n * 0.3).normalized(), 0.1, 0.012, gold, 14, 3)
	# halos that missed, on the floor
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in 3:
		var p := c + Vector3(rng.randf_range(-0.6, 0.7), 0.014, rng.randf_range(-0.9, -0.3))
		var yaw := rng.randf() * TAU
		K._ring(K._st(k, "ch_gilt"), p, Vector3.RIGHT.rotated(Vector3.UP, yaw), Vector3.BACK.rotated(Vector3.UP, yaw), 0.1, 0.012, gold, 14, 3)
	# the line to throw from
	O.bx(K._st(k, "ch_gold"), c + Vector3(-0.6, 0.0, -1.45), c + Vector3(0.6, 0.003, -1.4), gold)


# Cloud poufs to sit on in the corner: soft white lumps piled into clouds.
static func _poufs(k: Dictionary) -> void:
	# (Ted, Dec 9: the lumps of white were anyone's guess) each one a plump cushion cut to a cloud's outline, five
	# round lobes, a soft domed top: one smooth piece, the creases between the lobes a little shaded (vertex colour)
	var st := K._st(k, "cloud")
	var prof := [[0.86, 0.0], [0.99, 0.08], [0.97, 0.24], [0.8, 0.35], [0.5, 0.4]]
	var n := 25
	for pi in POUFS.size():
		var c: Vector3 = POUFS[pi] + Vector3(0, C.F2, 0)
		var yaw := 0.7 + pi * 1.9
		var size := 0.36 - 0.03 * (pi % 2)
		var ring := func(s: float, y: float) -> Array:
			var out := []
			for j in n:
				var a := TAU * j / n
				var lobe := 0.5 + 0.5 * cos(a * 5.0)   # (five round lobes, soft folds between)
				var r := size * s * (0.76 + 0.24 * lobe)
				out.append([c + Vector3(cos(a + yaw) * r, y * (0.86 + 0.14 * lobe), sin(a + yaw) * r * 0.88), Color.WHITE.darkened(0.1 * (1.0 - lobe) * s)])
			return out
		var rings := []
		for p: Array in prof:
			rings.append(ring.call(p[0], p[1]))
		K._grp(st)
		for i in rings.size() - 1:
			for j in n:
				var j1 := (j + 1) % n
				var a: Array = rings[i][j]
				var b: Array = rings[i + 1][j]
				var cc: Array = rings[i + 1][j1]
				var d: Array = rings[i][j1]
				var mid := c + Vector3(0, (float(prof[i][1]) + float(prof[i + 1][1])) * 0.5 - 0.05, 0)
				var out: Vector3 = ((a[0] as Vector3) + (cc[0] as Vector3)) * 0.5 - mid
				K._t(st, a[0], b[0], cc[0], a[1], out, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6), b[1], cc[1])
				K._t(st, a[0], cc[0], d[0], a[1], out, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6), cc[1], d[1])
		var top := c + Vector3(0, 0.42, 0)
		var last: Array = rings[rings.size() - 1]
		for j in n:
			K._t(st, last[j][0], last[(j + 1) % n][0], top, last[j][1], Vector3.UP, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6), last[(j + 1) % n][1], Color.WHITE)


# Upstairs mischief: paper aeroplanes with little feathered wings (on desks, on the board's frame, stuck in the
# bulletin board, one on a lamp), feathers on the floor and the stairs.
static func _whimsy(k: Dictionary, gold: Color) -> void:
	var f := C.F2
	_plane(k, Vector3(2.9, f + 0.746, -1.65), 0.4, 0.0)
	_plane(k, Vector3(-0.3, f + 0.746, 0.55), -2.2, 0.0)
	_plane(k, Vector3(0.6, f + float(C.BOARD_Y[1]) + 0.04, -C.D * 0.5 + C.T + 0.11), 1.5, 0.0)
	_plane(k, Vector3(C.PX + C.PT * 0.5 + 0.12, f + 1.9, -0.45), PI * 0.5 + 0.2, -0.5)   # (nose in the cork)
	_plane(k, Vector3(1.5, C.CEIL - 0.55 + 0.035, 0.6 + 0.51), 2.6, 0.0)                  # (on a halo lamp's ring)
	_plane(k, Vector3(-0.55, C.F1 + 0.746, -1.8), -0.6, 0.0)                              # (one downstairs, too)
	var rng := RandomNumberGenerator.new()
	rng.seed = 512
	var spots := [Vector3(0.4, f, 1.6), Vector3(2.2, f, -0.6), Vector3(-1.2, f, -2.8), Vector3(4.6, f, -1.2), Vector3(-3.6, f, 1.2),
			Vector3(-5.0, C.F1 + (C.F2 - C.F1) / 16.0 * 9.0, -0.15), Vector3(-3.2, C.F1, -2.2), Vector3(1.1, f, 2.9)]
	for p: Vector3 in spots:
		_feather(k, p + Vector3(0, 0.004, 0), rng.randf() * TAU, rng.randf_range(0.1, 0.16))


# A paper aeroplane (a dart folded from a sheet: two wings and the keel) with a little feathered wing on each side.
static func _plane(k: Dictionary, at: Vector3, yaw: float, pitch: float) -> void:
	var bas := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var st := K._st(k, "paper")
	var nose := at + bas * Vector3(0, 0.012, -0.13)
	var tail := at + bas * Vector3(0, 0.012, 0.11)
	var keel := at + bas * Vector3(0, -0.012, 0.1)
	var col := Color(0.99, 0.99, 0.97)
	for s: float in [-1.0, 1.0]:
		var wt := at + bas * Vector3(s * 0.085, 0.022, 0.11)
		K._flat(st)
		K._t(st, nose, tail, wt, col, bas * Vector3(0, 1, 0))
		K._t(st, nose, wt, tail, col.darkened(0.06), bas * Vector3(0, -1, 0))
		K._t(st, nose, tail, keel, col.darkened(0.03), bas * Vector3(s, 0, 0))
		K._t(st, nose, keel, tail, col.darkened(0.05), bas * Vector3(-s, 0, 0))
		# the little feathered wing, standing up off the paper wing
		var root := at + bas * Vector3(s * 0.03, 0.02, 0.02)
		var dir := bas * Vector3(s, 0.7, 0.25).normalized()
		var ax := dir.cross(bas * Vector3.FORWARD).normalized()
		for j in 3:
			var d2 := dir.rotated(ax, (j - 1) * 0.35)
			K._blob(K._st(k, "cloth"), root + d2 * 0.035, Vector3(0.035, 0.012, 0.003) * (1.0 - j * 0.15), Color(1.0, 0.99, 0.96), {"lat": 2, "lon": 6}, Basis(d2, ax.cross(d2), ax))


# A feather lying on the floor: a quill and a soft vane either side of it.
static func _feather(k: Dictionary, at: Vector3, yaw: float, ln: float) -> void:
	var dir := Vector3(cos(yaw), 0, sin(yaw))
	var side := dir.cross(Vector3.UP)
	K._sweep(K._st(k, "paint"), [at - dir * ln * 0.5, at + dir * ln * 0.5], [0.0016, 0.0008], 3, Color(0.92, 0.9, 0.84))
	for s: float in [-1.0, 1.0]:
		var c := at + dir * ln * 0.08 + side * s * ln * 0.09
		K._blob(K._st(k, "cloth"), c, Vector3(ln * 0.42, 0.002, ln * 0.09), Color(1.0, 0.995, 0.97), {"lat": 2, "lon": 8}, Basis(dir, Vector3.UP, dir.cross(Vector3.UP)))


# ---------------------------------------------------------------- the hall

# Turned white balusters up the stair and along the gallery's edge over the stairwell, a gilt handrail on each run,
# a newel post at the stair's foot with a halo on it.
static func _balustrades(k: Dictionary, gold: Color) -> void:
	var m := K._st(k, "marble")
	var stone := Color(0.98, 0.975, 0.96)
	var rise := (C.F2 - C.F1) / (C.ST_N + 1)
	var x: float = float(C.ST_X[1]) - 0.07
	# a turned baluster 0.74 high: a square-ish foot, a swelling vase, a neck, a flat top under the rail
	var prof := [[0.036, 0.0, true], [0.036, 0.06], [0.026, 0.08, true], [0.05, 0.3], [0.022, 0.6], [0.034, 0.66, true], [0.034, 0.74, true], [0.0, 0.74]]   # (no disc at the foot, on the tread; one on top: it is wider than the rail over it)
	var rail_h := 0.9
	var rail_at := func(z: float) -> float:   # (the stair's handrail: rail_h over the line of the nosings)
		return C.F1 + rail_h + (C.ST_Z - z) / C.ST_RUN * rise
	# up the stair: one baluster a step, from the tread to the rail
	for i in range(2, C.ST_N + 1):   # (the first tread carries the newel)
		var z := C.ST_Z - C.ST_RUN * (i - 0.5)
		var y := C.F1 + rise * i
		var hgt: float = float(rail_at.call(z)) - 0.02 - y
		K._lathe(m, prof.map(func(q: Array) -> Array:
			var o := q.duplicate()
			o[1] = float(o[1]) * hgt / 0.74
			return o), Vector3(x, y, z), 6, stone)
	# the newels: one at the foot, one at the head where the gallery's balustrade begins (hanging down past the
	# gallery's edge in a turned drop)
	var nw := Vector3(C.NEWEL.x, C.F1 + rise, C.NEWEL.z)   # (on the first tread: classroom.gd)
	K._lathe(m, [[0.0, 0.0], [0.08, 0.0, true], [0.08, 0.12], [0.065, 0.16, true], [0.055, 0.8], [0.075, 0.86, true], [0.075, 0.98], [0.0, 1.02]], nw, 10, stone)
	K._ring(K._st(k, "ch_gilt"), nw + Vector3(0, 1.12, 0), Vector3.RIGHT, Vector3.UP, 0.09, 0.012, gold, 16, 4)
	var hz := C.ST_TOP + 0.1
	var hx: float = float(C.ST_X[1]) + 0.0
	var top := Vector3(hx, C.F2, hz)
	K._lathe(m, [[0.0, -0.42], [0.03, -0.38], [0.06, -0.3, true], [0.07, -0.22], [0.07, 0.0, true], [0.065, 0.02], [0.06, 0.85], [0.08, 0.9, true], [0.08, 1.0], [0.0, 1.04]], top, 10, stone)
	var gx: float = float(C.ST_X[1]) + 0.06
	var foot := Vector3(x, float(rail_at.call(nw.z)), nw.z)
	var head := Vector3(x, float(rail_at.call(hz + 0.06)), hz + 0.06)
	K._sweep(K._st(k, "ch_gilt"), [foot, head], [0.03, 0.03], 8, gold, {"squash": Vector2(1.0, 0.7)})
	# along the gallery, over the stairwell
	var z0 := hz + 0.3
	var z1 := C.FZ - C.T - 0.05
	var n := int((z1 - z0) / 0.36)
	for i in n + 1:
		var z := lerpf(z0, z1, float(i) / n)
		K._lathe(m, prof.map(func(q: Array) -> Array:
			var o := q.duplicate()
			o[1] = float(o[1]) * (rail_h - 0.02 - 0.05) / 0.74
			return o), Vector3(gx, C.F2 + 0.05, z), 6, stone)
	K._sweep(K._st(k, "ch_gilt"), [Vector3(gx, C.F2 + rail_h, hz + 0.06), Vector3(gx, C.F2 + rail_h, z1 + 0.04)], [0.03, 0.03], 8, gold, {"squash": Vector2(1.0, 0.7)})
	O.bx(m, Vector3(gx - 0.05, C.F2, hz + 0.07), Vector3(gx + 0.05, C.F2 + 0.05, z1 + 0.04), stone)


# A banner of blue silk on the stairwell's wall, the relic woven on it in gold, hung from a gilt rod.
static func _banner(k: Dictionary, gold: Color) -> void:
	var st := K._st(k, "banner")
	var x := -C.W * 0.5 + C.T + 0.04
	var zc := 2.05   # (between the window and the front wall)
	var w := 1.1
	var y1 := C.CEIL - 0.35
	var y0 := y1 - 2.3
	var n := Vector3.RIGHT
	# the cloth: a rectangle and a swallowtail (UV 0..1 across, 0..1 down)
	var pts := [[Vector3(x, y1, zc + w * 0.5), Vector2(0, 0)], [Vector3(x, y1, zc - w * 0.5), Vector2(1, 0)], [Vector3(x, y0, zc - w * 0.5), Vector2(1, 1)],
			[Vector3(x, y0 + 0.32, zc), Vector2(0.5, 1.0 - 0.32 / 2.3)], [Vector3(x, y0, zc + w * 0.5), Vector2(0, 1)]]
	K._flat(st)
	var mid: Vector3 = (pts[0][0] + pts[1][0]) * 0.5 + Vector3(0, -0.8, 0)
	var mid_uv := Vector2(0.5, 0.8 / 2.3)
	for i in pts.size():
		var a: Array = pts[i]
		var b: Array = pts[(i + 1) % pts.size()]
		K._t(st, mid, a[0], b[0], Color.WHITE, n, mid_uv, a[1], b[1])
	# a gold fringe along the tails' edges: small tassels
	for s: float in [-1.0, 1.0]:
		for j in 4:
			var t := (j + 0.5) / 4.0
			var p := Vector3(x + 0.004, y0 + 0.32 * t - 0.02, zc + s * w * 0.5 * (1.0 - t))
			K._sweep(K._st(k, "ch_gold"), [p, p - Vector3(0, 0.07, 0)], [0.008, 0.004], 4, gold)
	# the rod and its finials, on two brackets
	var rod_y := y1 + 0.02
	K._sweep(K._st(k, "ch_gilt"), [Vector3(x + 0.03, rod_y, zc - w * 0.5 - 0.12), Vector3(x + 0.03, rod_y, zc + w * 0.5 + 0.12)], [0.016, 0.016], 8, gold)
	for s: float in [-1.0, 1.0]:
		K._blob(K._st(k, "ch_gilt"), Vector3(x + 0.03, rod_y, zc + s * (w * 0.5 + 0.15)), Vector3(0.035, 0.035, 0.035), gold, {"lat": 4, "lon": 8})
		K._sweep(K._st(k, "ch_gold"), [Vector3(x - 0.04, rod_y, zc + s * (w * 0.5 + 0.02)), Vector3(x + 0.03, rod_y, zc + s * (w * 0.5 + 0.02))], [0.01, 0.01], 5, gold)


# On the hall wall upstairs, facing the gallery: the relic embroidered in gold on blue silk (the banner's own work),
# framed in gilt.
static func _relic_frame(k: Dictionary, gold: Color) -> void:
	var xw := C.PX - C.PT * 0.5
	var c := Vector3(xw, C.F2 + 1.62, -1.0)
	var g := K._st(k, "ch_gilt")
	var w := 0.62
	var h := 1.1
	var d := 0.05
	_pic(K._st(k, "banner"), c + Vector3(-0.006, 0, 0), Vector3.LEFT, w, h, Vector2(0.05, 0.0), Vector2(0.95, 0.78))
	for e: Array in [[Vector3(-d, h * 0.5, -w * 0.5 - 0.06), Vector3(0.004, h * 0.5 + 0.07, w * 0.5 + 0.06)], [Vector3(-d, -h * 0.5 - 0.07, -w * 0.5 - 0.06), Vector3(0.004, -h * 0.5, w * 0.5 + 0.06)],
			[Vector3(-d, -h * 0.5, -w * 0.5 - 0.06), Vector3(0.004, h * 0.5, -w * 0.5)], [Vector3(-d, -h * 0.5, w * 0.5), Vector3(0.004, h * 0.5, w * 0.5 + 0.06)]]:
		O.bx(g, c + e[0], c + e[1], gold)
	for e: Array in [[Vector3(-d - 0.012, h * 0.5 + 0.02, -w * 0.5 - 0.02), Vector3(-d, h * 0.5 + 0.035, w * 0.5 + 0.02)], [Vector3(-d - 0.012, -h * 0.5 - 0.035, -w * 0.5 - 0.02), Vector3(-d, -h * 0.5 - 0.02, w * 0.5 + 0.02)]]:
		O.bx(g, c + e[0], c + e[1], gold.lightened(0.1))   # (a bead along the top and bottom)
	K._blob(g, c + Vector3(-d - 0.01, h * 0.5 + 0.13, 0), Vector3(0.02, 0.06, 0.06), gold, {"lat": 3, "lon": 8})   # (a little shell on top)


# ---------------------------------------------------------------- shaders

const NOISE := """
float h3(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + ivec3(4096)) * uvec3(1597334673u, 3812015801u, 2798796415u);
	uint n = (q.x ^ q.y ^ q.z) * 1597334673u;
	return float(n >> 8u) / 16777215.0;
}
float vn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 lin(vec3 c) { return pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2)); }
"""

# Window and door glass: clear, a little blue-green at the edges of the light, the sky caught in it from outside.
const GLASS := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, diffuse_burley;
void fragment() {
	vec3 nn = normalize(NORMAL);
	vec3 vv = normalize(VIEW);
	float facing = abs(dot(nn, vv));
	float fres = pow(1.0 - facing, 3.0);
	vec3 rw = (INV_VIEW_MATRIX * vec4(reflect(-vv, FRONT_FACING ? nn : -nn), 0.0)).xyz;
	float sky = smoothstep(-0.2, 0.6, rw.y);
	ALBEDO = mix(vec3(0.6, 0.72, 0.74), vec3(0.75, 0.85, 0.95), sky);
	ALPHA = 0.12 + 0.5 * fres + 0.08 * sky;
	ROUGHNESS = 0.04;
	SPECULAR = 0.9;
	EMISSION = vec3(0.7, 0.8, 0.9) * sky * (0.05 + 0.25 * fres);
}
"""

# Polished marble (the columns, the cupola, the lectern, the balusters): the AI picture laid on each face by where
# it is, tinted by the colour; a glassy shine.
const MARBLE_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform bool detail = true;
uniform sampler2D tex_marble : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D h_marble : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = VERTEX; wn = NORMAL; }
void fragment() {
	vec3 n = abs(normalize(wn));
	n = pow(n, vec3(4.0));
	n /= (n.x + n.y + n.z);
	vec3 c = vec3(0.9);
	if (detail) {
		vec3 a = texture(tex_marble, wp.zy / 1.4).rgb;
		vec3 b = texture(tex_marble, wp.xy / 1.4 + 0.37).rgb;
		vec3 t = texture(tex_marble, wp.xz / 1.4 + 0.71).rgb;
		c = a * n.x + b * n.z + t * n.y;
		c = mix(c, vec3(1.0), 0.12);
	}
	ALBEDO = c * pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * 1.08;
	ROUGHNESS = 0.16;
	SPECULAR = 0.6;
}
"""

# The books' titles (spines.png: white letters on clear, mipmapped so small type stays whole): the vertex colour is
# the ink, its alpha 1 for gilt (metal with a struck edge: the letter's rim catches light on one side, falls into
# shade on the other, from the picture's own slope) or 0 for printing. Blended over the spine, a depth prepass so
# it sorts like the solid book under it.
const SPINE_SHADER := """
shader_type spatial;
render_mode diffuse_burley, depth_prepass_alpha;
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic;
void fragment() {
	float a = texture(pic, UV).a;
	vec2 d = max(fwidth(UV), vec2(1e-5)) * 0.75;
	float gx = texture(pic, UV + vec2(d.x, 0.0)).a - texture(pic, UV - vec2(d.x, 0.0)).a;
	float gy = texture(pic, UV + vec2(0.0, d.y)).a - texture(pic, UV - vec2(0.0, d.y)).a;
	vec3 c = COLOR.rgb;
	if (COLOR.a > 0.5) {
		float edge = clamp(0.5 + 0.9 * (gx - gy), 0.0, 1.0);
		c *= mix(0.7, 1.25, edge);
		METALLIC = 0.8;
		ROUGHNESS = 0.32;
		SPECULAR = 0.6;
		EMISSION = pow(COLOR.rgb, vec3(2.2)) * 0.1;
	} else {
		ROUGHNESS = 0.7;
		SPECULAR = 0.3;
	}
	ALBEDO = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2));
	ALPHA = a;
}
"""

# A picture: the boards (`ink`: white, glossy, perfectly clean, the writing laid on it from the picture's alpha) or
# a printed or written sheet (the picture as it is, matt paper).
const PICTURE := """
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic;
uniform bool ink = false;
void fragment() {
	vec4 t = texture(pic, UV);
	if (ink) {
		vec3 board = vec3(0.955, 0.96, 0.965);
		vec3 c = mix(board, t.rgb, t.a * 0.96);
		ALBEDO = pow(c, vec3(2.2));
		ROUGHNESS = mix(0.14, 0.35, t.a);
		SPECULAR = 0.55;
	} else {
		ALBEDO = pow(t.rgb, vec3(2.2));
		ROUGHNESS = 0.9;
		SPECULAR = 0.15;
	}
}
"""

const CORK_SHADER := "shader_type spatial;\nrender_mode diffuse_burley;\nvarying vec3 lp;\n" + NOISE + """
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 c = COLOR.rgb;
	// (cork granules: soft rounded flecks, not square pixels)
	float s = vn(lp * 420.0) * 0.65 + vn(lp * 170.0 + 3.1) * 0.35;
	float m = vn(lp * 30.0);
	c *= 0.86 + 0.22 * m;
	c = mix(c, c * 0.6, smoothstep(0.64, 0.74, s));
	c = mix(c, c * 1.2, smoothstep(0.36, 0.28, s));
	ALBEDO = lin(c);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
"""

# The children's drawings, in crayon on white paper (UV -1..1; the design is COLOR.r * 8): a house under a sun,
# a flower, a rainbow over hills, a cat, an angel with a halo.
const ART_SHADER := "shader_type spatial;\nrender_mode diffuse_burley;\n" + NOISE + """
float fill(float d, float px) { return 1.0 - smoothstep(-px, px, d); }
float sd_box(vec2 p, vec2 c, vec2 b) { vec2 d = abs(p - c) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
float sd_tri(vec2 p, vec2 a, vec2 b, vec2 c) {
	vec2 e0 = b - a, e1 = c - b, e2 = a - c;
	vec2 v0 = p - a, v1 = p - b, v2 = p - c;
	vec2 pq0 = v0 - e0 * clamp(dot(v0, e0) / dot(e0, e0), 0.0, 1.0);
	vec2 pq1 = v1 - e1 * clamp(dot(v1, e1) / dot(e1, e1), 0.0, 1.0);
	vec2 pq2 = v2 - e2 * clamp(dot(v2, e2) / dot(e2, e2), 0.0, 1.0);
	float s = sign(e0.x * e2.y - e0.y * e2.x);
	vec2 d = min(min(vec2(dot(pq0, pq0), s * (v0.x * e0.y - v0.y * e0.x)), vec2(dot(pq1, pq1), s * (v1.x * e1.y - v1.y * e1.x))), vec2(dot(pq2, pq2), s * (v2.x * e2.y - v2.y * e2.x)));
	return -sqrt(d.x) * sign(d.y);
}
void fragment() {
	vec2 p = UV * vec2(1.3, 1.0);
	int design = int(COLOR.r * 8.0 + 0.5);
	float px = fwidth(p.y) * 1.5;
	float strokes = 0.7 + 0.3 * vn(vec3(p.x * 40.0 + p.y * 40.0, p.y * 6.0, 1.0));
	vec3 col = vec3(0.98, 0.97, 0.93);
	float a = 0.0;
	if (design == 0) {
		a = fill(length(p - vec2(0.85, 0.6)) - 0.22, px); col = mix(col, vec3(0.98, 0.8, 0.15), a * strokes);
		a = fill(sd_box(p, vec2(-0.2, -0.35), vec2(0.45, 0.35)), px); col = mix(col, vec3(0.9, 0.3, 0.25), a * strokes);
		a = fill(sd_tri(p, vec2(-0.75, 0.0), vec2(0.35, 0.0), vec2(-0.2, 0.5)), px); col = mix(col, vec3(0.5, 0.3, 0.18), a * strokes);
		a = fill(sd_box(p, vec2(-0.2, -0.5), vec2(0.1, 0.2)), px); col = mix(col, vec3(0.35, 0.22, 0.12), a);
		a = fill(sd_box(p, vec2(0.95, -0.92), vec2(1.4, 0.1)), px); col = mix(col, vec3(0.3, 0.7, 0.25), a * strokes);
	} else if (design == 1) {
		for (int i = 0; i < 6; i++) {
			float t = float(i) * 1.047;
			a = fill(length(p - vec2(0.0, 0.25) - vec2(cos(t), sin(t)) * 0.24) - 0.17, px);
			col = mix(col, vec3(0.95, 0.45, 0.7), a * strokes);
		}
		a = fill(length(p - vec2(0.0, 0.25)) - 0.14, px); col = mix(col, vec3(0.98, 0.82, 0.2), a);
		a = fill(sd_box(p, vec2(0.0, -0.45), vec2(0.03, 0.45)), px); col = mix(col, vec3(0.25, 0.6, 0.2), a);
	} else if (design == 2) {
		float r = length(p - vec2(0.0, -0.9));
		vec3 bands[6] = vec3[](vec3(0.9, 0.2, 0.2), vec3(0.98, 0.55, 0.15), vec3(0.98, 0.85, 0.2), vec3(0.3, 0.7, 0.3), vec3(0.25, 0.5, 0.9), vec3(0.55, 0.35, 0.8));
		for (int i = 0; i < 6; i++) {
			float r0 = 1.2 - float(i) * 0.11;
			a = fill(abs(r - r0 + 0.055) - 0.05, px);
			col = mix(col, bands[i], a * strokes);
		}
		a = fill(length((p - vec2(-0.7, -1.1)) / vec2(1.0, 0.6)) * 0.6 - 0.35, px); col = mix(col, vec3(0.35, 0.7, 0.3), a * strokes);
		a = fill(length((p - vec2(0.7, -1.15)) / vec2(1.0, 0.6)) * 0.6 - 0.36, px); col = mix(col, vec3(0.28, 0.62, 0.26), a * strokes);
	} else if (design == 3) {
		a = fill(length((p - vec2(0.0, -0.35)) / vec2(1.0, 0.8)) * 0.8 - 0.42, px); col = mix(col, vec3(0.95, 0.6, 0.25), a * strokes);
		a = fill(length(p - vec2(0.0, 0.35)) - 0.3, px); col = mix(col, vec3(0.95, 0.6, 0.25), a * strokes);
		a = fill(sd_tri(p, vec2(-0.3, 0.45), vec2(-0.1, 0.6), vec2(-0.28, 0.82)), px); col = mix(col, vec3(0.95, 0.6, 0.25), a * strokes);
		a = fill(sd_tri(p, vec2(0.3, 0.45), vec2(0.28, 0.82), vec2(0.1, 0.6)), px); col = mix(col, vec3(0.95, 0.6, 0.25), a * strokes);
		a = fill(length(p - vec2(-0.11, 0.4)) - 0.04, px); col = mix(col, vec3(0.1), a);
		a = fill(length(p - vec2(0.11, 0.4)) - 0.04, px); col = mix(col, vec3(0.1), a);
	} else {
		// an angel: a triangle robe, a round head, wings, a yellow halo
		a = fill(length((p - vec2(-0.42, 0.05)) / vec2(1.0, 0.6)) - 0.33, px); col = mix(col, vec3(0.75, 0.85, 0.98), a * strokes);
		a = fill(length((p - vec2(0.42, 0.05)) / vec2(1.0, 0.6)) - 0.33, px); col = mix(col, vec3(0.75, 0.85, 0.98), a * strokes);
		a = fill(sd_tri(p, vec2(-0.32, -0.75), vec2(0.32, -0.75), vec2(0.0, 0.2)), px); col = mix(col, vec3(0.98, 0.98, 1.0) * 0.92, a * strokes);
		a = fill(length(p - vec2(0.0, 0.34)) - 0.16, px); col = mix(col, vec3(0.98, 0.82, 0.7), a * strokes);
		a = fill(abs(length((p - vec2(0.0, 0.62)) / vec2(1.0, 0.35)) - 0.2) - 0.035, px); col = mix(col, vec3(0.98, 0.8, 0.1), a);
	}
	float edge = max(abs(UV.x), abs(UV.y));
	col = mix(col, col * 0.85, smoothstep(0.93, 0.97, edge));
	ALBEDO = lin(col);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
"""

const ATLAS_SHADER := "shader_type spatial;\nrender_mode diffuse_burley;\n" + NOISE + """
void fragment() {
	vec2 p = UV;
	vec2 q = vec2(abs(p.x), p.y);
	float margin = step(q.x, 0.93) * step(0.06, q.x) * step(abs(q.y), 0.9);
	vec2 m = vec2(p.x * 1.5, p.y);
	float land = vn(vec3(m * 2.2, 1.0)) * 0.65 + vn(vec3(m * 6.0, 2.0)) * 0.25 + vn(vec3(m * 16.0, 3.0)) * 0.1;
	vec3 sea = mix(vec3(0.55, 0.75, 0.9), vec3(0.42, 0.64, 0.86), vn(vec3(m * 3.0, 5.0)));
	vec3 ground = mix(vec3(0.55, 0.75, 0.4), vec3(0.82, 0.72, 0.48), smoothstep(0.6, 0.75, land));
	vec3 c = mix(sea, ground, smoothstep(0.495, 0.505, land));
	c = mix(c, vec3(0.3, 0.42, 0.3), smoothstep(0.012, 0.0, abs(land - 0.5)) * 0.6);
	vec2 g = abs(fract(m * 4.0) - 0.5);
	c = mix(c, c * 0.8, smoothstep(0.02, 0.0, min(g.x, g.y)) * 0.6);
	c = mix(vec3(0.97, 0.95, 0.89), c, margin);
	c *= 0.75 + 0.25 * smoothstep(0.0, 0.2, q.x);
	ALBEDO = lin(c);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
"""

const GLOBE_SHADER := "shader_type spatial;\nrender_mode diffuse_burley;\nvarying vec3 dir;\n" + NOISE + """
void vertex() { dir = normalize(NORMAL); }
void fragment() {
	vec3 d = normalize(dir);
	float land = vn(d * 2.6 + 3.0) * 0.65 + vn(d * 7.0 + 9.0) * 0.25 + vn(d * 18.0) * 0.1;
	vec3 c = mix(vec3(0.3, 0.5, 0.78), mix(vec3(0.5, 0.72, 0.38), vec3(0.85, 0.74, 0.5), smoothstep(0.6, 0.72, land)), smoothstep(0.495, 0.505, land));
	float lat = asin(clamp(d.y, -1.0, 1.0));
	float lon = atan(d.z, d.x);
	float line = 1.0 - smoothstep(0.0, 0.025, min(abs(fract(lat / 0.2618 + 0.5) - 0.5), abs(fract(lon / 0.5236 + 0.5) - 0.5)));
	c = mix(c, c * 0.72, line * 0.7);
	ALBEDO = lin(c);
	ROUGHNESS = 0.3;
	SPECULAR = 0.5;
}
"""

# The angels' painted ceiling: a soft blue sky, cumulus drifting very slowly, a few gold stars that glint.
const SKY_SHADER := "shader_type spatial;\nrender_mode diffuse_burley, cull_disabled;\nvarying vec3 lp;\n" + NOISE + """
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 p = lp.xz;
	vec3 sky = mix(vec3(0.55, 0.76, 0.96), vec3(0.78, 0.89, 0.99), smoothstep(-4.5, 3.0, p.y + 0.4 * p.x));
	vec2 q = p * 0.45 + vec2(TIME * 0.004, 0.0);
	float cl = vn(vec3(q, 1.0)) * 0.55 + vn(vec3(q * 2.3, 2.0)) * 0.3 + vn(vec3(q * 5.1, 3.0)) * 0.15;
	float cloud = smoothstep(0.5, 0.68, cl);
	vec3 c = mix(sky, vec3(1.0, 0.995, 0.98), cloud);
	c = mix(c, c * vec3(0.9, 0.92, 0.97), smoothstep(0.62, 0.5, cl) * cloud * 0.6);
	// stars: a few small gold four-point stars in the clear sky
	vec2 cell = floor(p * 1.6);
	vec2 f = fract(p * 1.6) - 0.5;
	float has = step(0.8, h3(vec3(cell, 7.0)));
	vec2 off = vec2(h3(vec3(cell, 1.0)), h3(vec3(cell, 2.0))) * 0.5 - 0.25;
	vec2 sp = abs(f - off);
	float px = fwidth(p.x) * 1.6;
	float core = 1.0 - smoothstep(0.012, 0.012 + px, length(sp));
	float ray = (1.0 - smoothstep(0.0, 0.004 + px, min(sp.x, sp.y))) * (1.0 - smoothstep(0.03, 0.09, max(sp.x, sp.y)));
	float star = has * (1.0 - cloud) * max(core, ray);
	c = mix(c, vec3(1.0, 0.85, 0.4), star);
	ALBEDO = lin(c);
	EMISSION = lin(c) * 0.12 + vec3(1.0, 0.8, 0.35) * star * (0.6 + 0.4 * sin(TIME * 2.0 + cell.x * 3.0 + cell.y));
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
"""

# The banner: blue silk with a sheen, a gold border, and the chapel's relic woven in gold thread (the halo, its
# sunburst of long and short rays, the star in it, the stem and the foot). UV 0..1 across and down the cloth.
const BANNER_SHADER := "shader_type spatial;\nrender_mode diffuse_burley, cull_disabled;\n" + NOISE + """
float seg(vec2 p, vec2 a, vec2 b) { vec2 ba = b - a; return length(p - a - ba * clamp(dot(p - a, ba) / dot(ba, ba), 0.0, 1.0)); }
void fragment() {
	vec2 uv = UV;
	vec2 p = vec2((uv.x - 0.5) * 1.1, (0.38 - uv.y) * 2.3);   // metres from the halo's middle (up is +)
	float px = fwidth(p.y) * 1.2;
	vec3 silk = vec3(0.07, 0.13, 0.42) * (0.85 + 0.25 * vn(vec3(uv * vec2(3.0, 40.0), 1.0)));
	float damask = smoothstep(0.55, 0.6, vn(vec3(uv * vec2(8.0, 18.0), 4.0)));
	silk *= 1.0 + 0.12 * damask;
	float g = 0.0;
	// the border
	float bx = min(uv.x, 1.0 - uv.x) * 1.1;
	float by = uv.y * 2.3;
	g = max(g, 1.0 - smoothstep(0.0, px, abs(min(bx, by) - 0.06) - 0.012));
	g = max(g, 1.0 - smoothstep(0.0, px, abs(min(bx, by) - 0.1) - 0.004));
	// the halo and its rays
	float r = length(p);
	float ang = atan(p.y, p.x);
	g = max(g, 1.0 - smoothstep(0.0, px, abs(r - 0.25) - 0.018));
	g = max(g, 1.0 - smoothstep(0.0, px, abs(r - 0.2) - 0.007));
	float k = fract(ang * 24.0 / 6.28318 + 0.5);
	float longr = mod(floor(ang * 24.0 / 6.28318 + 0.5), 2.0);
	float len = mix(0.13, 0.22, longr);
	float ray = (1.0 - smoothstep(0.0, 0.08, abs(k - 0.5))) * step(0.27, r) * step(r, 0.27 + len * (1.0 - abs(k - 0.5) * 3.0));
	g = max(g, ray);
	// the star in the middle: eight points
	float st = 0.13 * (0.35 + 0.65 * pow(abs(cos(ang * 4.0)), 3.0));
	float star = 1.0 - smoothstep(st - px, st + px, r);
	// the stem, its knop, the foot
	float stem = 1.0 - smoothstep(0.0, px, seg(p, vec2(0.0, -0.27), vec2(0.0, -0.75)) - 0.025);
	stem = max(stem, 1.0 - smoothstep(0.0, px, length((p - vec2(0.0, -0.48)) / vec2(1.0, 0.7)) - 0.07));
	stem = max(stem, 1.0 - smoothstep(0.0, px, length((p - vec2(0.0, -0.8)) / vec2(2.6, 0.5)) - 0.1));
	g = max(g, stem);
	vec3 gold = vec3(0.92, 0.7, 0.26) * (0.75 + 0.4 * (0.5 + 0.5 * sin((uv.x + uv.y) * 600.0)));
	vec3 c = mix(silk, gold, g);
	c = mix(c, vec3(1.0, 0.96, 0.8), star);
	// gems at the halo's diagonals
	for (int i = 0; i < 4; i++) {
		float a = 0.7854 + float(i) * 1.5708;
		float gem = 1.0 - smoothstep(0.0, px, length(p - vec2(cos(a), sin(a)) * 0.25) - 0.03);
		c = mix(c, vec3(0.85, 0.12, 0.2), gem);
	}
	vec3 vv = normalize(VIEW);
	float sheen = pow(1.0 - abs(dot(normalize(NORMAL), vv)), 2.0);
	ALBEDO = lin(c) * (1.0 + sheen * 0.5);
	EMISSION = lin(gold) * g * 0.08 + vec3(1.0, 0.9, 0.6) * star * 0.35;
	ROUGHNESS = mix(0.6, 0.3, g);
	SPECULAR = 0.4;
}
"""

# The cloud poufs: soft, bright, a cool shade in their folds, the light coming through at the edges.
const CLOUD_SHADER := "shader_type spatial;\nrender_mode diffuse_burley;\nvarying vec3 lp;\n" + NOISE + """
void vertex() { lp = VERTEX; }
void fragment() {
	// (a soft velvet: one smooth piece, the creases between its lobes a cool shade from the vertex colour, a
	// silvery sheen at the edges, no lumps)
	float crease = 1.0 - COLOR.r;
	float n = vn(lp * 9.0);
	vec3 c = mix(vec3(1.0, 0.995, 0.985), vec3(0.8, 0.86, 0.97), clamp(crease * 7.0, 0.0, 1.0) * 0.8);
	c *= 0.97 + 0.03 * n;
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 3.0);
	ALBEDO = lin(c);
	ROUGHNESS = 0.95;
	SPECULAR = 0.05;
	BACKLIGHT = vec3(0.3);
	EMISSION = lin(c) * 0.05 + vec3(0.9, 0.93, 1.0) * rim * 0.08;
}
"""

# A book's page block: a leaf every millimetre or so, each a shade of its own, a darker gap between the sections
# sewn in; the colour's alpha says which way the leaves are stacked (1 up, 0.5 along x, 0 along z).
const PAGES_SHADER := "shader_type spatial;\nrender_mode diffuse_burley;\nvarying vec3 lp;\n" + NOISE + """
void vertex() { lp = VERTEX; }
void fragment() {
	float t = COLOR.a > 0.75 ? lp.y : (COLOR.a > 0.25 ? lp.x : lp.z);
	float s = t / 0.0012;
	float px = fwidth(s);
	float leaf = h3(vec3(floor(s), 3.0, 1.0));
	float f = fract(s);
	float line = 1.0 - smoothstep(0.0, max(px, 0.15), min(f, 1.0 - f));
	float fine = clamp(1.0 - px * 0.6, 0.0, 1.0);   // (too fine to see: fade to the average)
	float sect = smoothstep(0.9, 0.97, abs(fract(t / 0.02 + 0.13) - 0.5) * 2.0) * fine;
	vec3 c = COLOR.rgb * (0.9 + 0.1 * mix(0.5, leaf, fine));
	c *= 1.0 - 0.18 * line * fine - 0.12 * sect;
	c *= 0.95 + 0.05 * vn(lp * 90.0);
	ALBEDO = lin(c);
	ROUGHNESS = 0.92;
	SPECULAR = 0.12;
}
"""

# Potting soil: dark crumbly earth, lighter dry crumbs and grit on it.
const SOIL_SHADER := "shader_type spatial;\nrender_mode diffuse_burley;\nvarying vec3 lp;\n" + NOISE + """
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 c = COLOR.rgb;
	float big = vn(lp * 60.0);
	float crumb = vn(lp * 260.0);
	float grit = h3(floor(lp * 900.0));
	c *= 0.7 + 0.45 * big;
	c = mix(c, c * 1.55 + vec3(0.04, 0.03, 0.02), smoothstep(0.62, 0.75, crumb) * 0.7);
	c = mix(c, c * 0.5, smoothstep(0.35, 0.2, crumb) * 0.6);
	c = mix(c, vec3(0.62, 0.58, 0.5), step(0.985, grit) * 0.7);
	ALBEDO = lin(c);
	ROUGHNESS = 0.97;
	SPECULAR = 0.05;
}
"""

# Crepe border paper round the bulletin boards: fine ribs across the strip catching the light, the fibres of the
# paper, a soft sheen on the crests (the colour's alpha: 1 ribs along z, 0.5 along y).
const BORDER_SHADER := "shader_type spatial;\nrender_mode diffuse_burley;\nvarying vec3 lp;\n" + NOISE + """
void vertex() { lp = VERTEX; }
void fragment() {
	float t = COLOR.a > 0.75 ? lp.z : lp.y;
	float s = t / 0.0035 + 0.6 * vn(lp * 40.0);
	float px = fwidth(s);
	float rib = 0.5 + 0.5 * sin(s * 6.28318);
	float fine = clamp(1.0 - px * 0.7, 0.0, 1.0);
	float fib = vn(vec3(lp.yz * vec2(900.0, 120.0), 2.0)) * 0.6 + vn(vec3(lp.yz * vec2(120.0, 900.0), 5.0)) * 0.4;
	vec3 c = COLOR.rgb * (0.86 + 0.2 * mix(0.5, rib, fine)) * (0.93 + 0.12 * fib);
	ALBEDO = lin(c);
	ROUGHNESS = mix(0.75, 0.55, rib * fine);
	SPECULAR = 0.25;
}
"""

# The halo toss board's face (UV: metres from its middle, up the board): white paint, faded gold smears in arcs
# round the pegs where thrown halos struck and slid, a few streaks where they glanced off, and small dents.
const TOSS_SHADER := "shader_type spatial;\nrender_mode diffuse_burley;\n" + NOISE + """
float hh(float a, float b) { return h3(vec3(a, b, 17.0)); }
void fragment() {
	vec2 p = UV;
	vec3 c = vec3(0.965, 0.955, 0.93);
	vec2 pegs[5] = vec2[](vec2(-0.25, 0.25), vec2(0.25, 0.25), vec2(0.0, 0.0), vec2(-0.25, -0.25), vec2(0.25, -0.25));
	float smear = 0.0;
	for (int i = 0; i < 5; i++) {
		vec2 d = p - pegs[i];
		float r = length(d);
		float a = atan(d.y, d.x);
		for (int j = 0; j < 2; j++) {
			float fi = float(i);
			float fj = float(j);
			float a0 = hh(fi, fj) * 6.28318;
			float span = 0.5 + 1.1 * hh(fi + 5.0, fj);
			float da = abs(mod(a - a0 + 3.14159, 6.28318) - 3.14159);
			float along = smoothstep(span, span * 0.25, da);
			float rr = 0.08 + 0.035 * hh(fi + 9.0, fj);
			float band = exp(-pow((r - rr) / (0.006 + 0.004 * hh(fi + 3.0, fj)), 2.0));
			float streak = 0.55 + 0.45 * vn(vec3(a * 24.0, r * 150.0, fj + fi * 3.0));
			smear = max(smear, band * along * streak * (0.6 + 0.4 * hh(fi + 7.0, fj)));
		}
	}
	for (int i = 0; i < 4; i++) {   // glancing streaks
		float fi = float(i);
		vec2 o = vec2(hh(fi, 21.0), hh(fi, 22.0)) * vec2(0.7, 0.8) - vec2(0.35, 0.4);
		vec2 dir = normalize(vec2(hh(fi, 23.0) - 0.5, hh(fi, 24.0) - 0.5));
		vec2 q = p - o;
		float along = dot(q, dir);
		float across = dot(q, vec2(-dir.y, dir.x));
		float s = exp(-pow(across / 0.004, 2.0)) * smoothstep(0.07, 0.0, abs(along)) * (0.5 + 0.5 * vn(vec3(along * 300.0, fi, 2.0)));
		smear = max(smear, s * 0.8);
	}
	c = mix(c, vec3(0.86, 0.69, 0.33), clamp(smear, 0.0, 1.0) * 0.42);
	// dents: shallow round dimples, lit from above, with a fine dark rim
	float shade = 0.0;
	for (int i = 0; i < 11; i++) {
		float fi = float(i);
		vec2 dc = vec2(hh(fi, 1.0), hh(fi, 2.0)) * vec2(0.74, 0.84) - vec2(0.37, 0.42);
		float R = 0.006 + 0.01 * hh(fi, 3.0);
		vec2 d = p - dc;
		float q = dot(d, d) / (R * R);
		if (q < 1.0) {
			vec2 g = 4.0 * (1.0 - q) * d / (R * R) * 0.0012;
			shade += dot(g, vec2(0.0, 1.0)) * 0.9 - (1.0 - q) * 0.05;
		}
		shade -= exp(-pow((sqrt(q) - 1.0) / 0.12, 2.0)) * 0.05;
	}
	c *= clamp(1.0 + shade, 0.6, 1.2);
	ALBEDO = lin(c);
	ROUGHNESS = mix(0.4, 0.3, smear);
	METALLIC = smear * 0.35;
	SPECULAR = 0.45;
}
"""
