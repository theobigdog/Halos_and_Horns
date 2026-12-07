# Inside the demon school (demon_school.gd): the furniture's boxes to bump into (build) and its fine work (dress):
# desks and chairs (iron frames, the backrests strapped to the posts), the teachers' desks, the blackboards, the
# books, the posters, the clock, the lamps; downstairs a cauldron and the coat hooks, upstairs the practice
# angel, the pitchfork rack, the detention corner, paper aeroplanes alight on their wires, a chair possessed.
# Everything is closed: every rod has its ends, every box its six faces. Places come from demon_school_plan.gd.
extends RefCounted

const P = preload("res://scripts/demon_school_plan.gd")
const K = preload("res://scripts/demon_school_kit.gd")

const IRON := Color(0.17, 0.16, 0.16)
const BRASS := Color(0.8, 0.6, 0.3)
const OAK := Color(0.42, 0.28, 0.17)
const DARK_OAK := Color(0.3, 0.19, 0.12)
const PAPER := Color(0.88, 0.84, 0.72)
const CHALK := Color(0.93, 0.92, 0.88)
const SLATE := Color(0.13, 0.15, 0.14)
const BONE := Color(0.86, 0.8, 0.66)
const GUM := [Color(0.95, 0.45, 0.65), Color(0.45, 0.85, 0.4), Color(0.4, 0.6, 0.95), Color(0.7, 0.4, 0.9), Color(0.95, 0.85, 0.3)]
const BOOKS := [Color(0.45, 0.1, 0.08), Color(0.12, 0.22, 0.14), Color(0.16, 0.14, 0.3), Color(0.35, 0.25, 0.12), Color(0.08, 0.07, 0.07),
		Color(0.5, 0.3, 0.1), Color(0.3, 0.08, 0.25), Color(0.2, 0.3, 0.32)]

# The lights: [where, colour, energy, range] (two a storey, under the milk-glass lamps).
const LAMPS := [Vector3(-1.1, 2.6, -1.35), Vector3(2.4, 2.6, 2.0), Vector3(-1.0, P.F2 + 2.35, -1.2), Vector3(2.1, P.F2 + 2.35, 1.3)]
const LIGHTS := [[LAMPS[0] - Vector3(0, 0.15, 0), Color(1.0, 0.78, 0.58), 1.5, 7.5], [LAMPS[1] - Vector3(0, 0.15, 0), Color(1.0, 0.78, 0.58), 1.5, 7.5],
		[LAMPS[2] - Vector3(0, 0.15, 0), Color(1.0, 0.7, 0.52), 1.5, 7.5], [LAMPS[3] - Vector3(0, 0.15, 0), Color(1.0, 0.7, 0.52), 1.5, 7.5]]


# ---------------------------------------------------------------- what you bump into

static func build(b, _look: int, _HB) -> void:
	for at: Vector3 in P.DESKS_DOWN:
		_desk_boxes(b, P.desk_xf(at, false))
	for at: Vector3 in P.DESKS_UP:
		_desk_boxes(b, P.desk_xf(at, true))
	# the teachers' desks and chairs
	b.cbox(P.TEACHER_DOWN + Vector3(0, 0.39, 0), Vector3(1.5, 0.78, 0.75))
	b.cbox(P.TEACHER_DOWN + Vector3(0, 0.3, -0.72), Vector3(0.55, 0.6, 0.5))
	b.cbox(P.TEACHER_UP + Vector3(0, 0.39, 0), Vector3(0.75, 0.78, 1.5))
	b.cbox(P.TEACHER_UP + Vector3(0.72, 0.3, 0), Vector3(0.5, 0.6, 0.55))
	# the bookcase under the right wall's front window, the cauldron, the practice angel, the pitchfork rack, the
	# stool, the chair in the air
	b.cbox(Vector3(P.IX - 0.2, P.FLOOR + 0.295, (P.SHELF_DOWN[0] + P.SHELF_DOWN[1]) * 0.5), Vector3(0.36, 0.59, P.SHELF_DOWN[1] - P.SHELF_DOWN[0]))
	b.cbox(P.CAULDRON + Vector3(0, 0.36, 0), Vector3(0.84, 0.72, 0.84))
	b.cbox(P.DUMMY + Vector3(0, 0.85, 0), Vector3(0.55, 1.7, 0.55))
	b.cbox(Vector3((P.RACK_X[0] + P.RACK_X[1]) * 0.5, P.F2 + 0.85, -P.IZ + 0.17), Vector3(P.RACK_X[1] - P.RACK_X[0], 1.7, 0.26))
	b.cbox(P.DETENTION + Vector3(0, 0.27, 0), Vector3(0.38, 0.54, 0.38))
	b.cbox(P.FLOATING + Vector3(0, 0.35, 0), Vector3(0.5, 0.8, 0.5))


static func _desk_boxes(b, xf: Transform3D) -> void:
	b.cbox(xf * Vector3(0, P.DESK_TOP * 0.5, 0), Vector3(P.DESK_W, P.DESK_TOP, P.DESK_D), xf.basis)
	for c: Vector3 in P.CHAIR_AT:
		b.cbox(xf * (c + Vector3(0, P.SEAT * 0.5, 0)), Vector3(0.38, P.SEAT, 0.36), xf.basis)
		b.cbox(xf * (c + Vector3(0, P.SEAT + 0.22, 0.19)), Vector3(0.36, 0.44, 0.05), xf.basis)


# ---------------------------------------------------------------- the fine work

static func dress(k: Dictionary, look: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6606 + look
	# ---- the ground floor: ordinary lessons, with a twist
	var i := 0
	for at: Vector3 in P.DESKS_DOWN:
		_desk(k, P.desk_xf(at, false), rng, false, i)
		i += 1
	_blackboard(k, "board_down", Transform3D(Basis(), Vector3((P.BOARD_DOWN[0] + P.BOARD_DOWN[1]) * 0.5, (P.BOARD_DOWN[2] + P.BOARD_DOWN[3]) * 0.5, -P.IZ + 0.012)),
			P.BOARD_DOWN[1] - P.BOARD_DOWN[0], P.BOARD_DOWN[3] - P.BOARD_DOWN[2], rng)
	_alphabet(k)
	_clock(k, wall_xf("back", 2.05, 2.45, 0.016))
	_teacher_desk(k, Transform3D(Basis(), P.TEACHER_DOWN), rng, false)
	_bookcase(k, rng)
	_cauldron(k, P.CAULDRON)
	_hooks(k)
	_bin(k, Vector3(4.35, P.FLOOR, -3.85), rng)
	_poster(k, wall_xf("right", -1.92, 1.75, 0.015), "elements", 0.9)
	_poster(k, wall_xf("right", 1.1, 1.8, 0.015), "map", 0.9)
	_poster(k, wall_xf("front", -1.8, 1.8, 0.015), "stars", 0.78)
	_poster(k, wall_xf("front", 1.05, 2.15, 0.015), "fire", 0.3)
	_poster(k, wall_xf("front", 1.95, 2.15, 0.015), "report", 0.4)
	_poster(k, wall_xf("left", -1.6, 1.75, 0.015), "hound", 0.6)
	_poster(k, wall_xf("left", -4.2, 1.75, 0.015), "school", 0.6)
	_poster(k, wall_xf("front", -5.0, 1.75, 0.015), "family", 0.6)
	for l in 2:
		_lamp(k, LAMPS[l], P.F2 - P.SLAB)
	# ---- upstairs: Mischief 101
	i = 0
	for at: Vector3 in P.DESKS_UP:
		_desk(k, P.desk_xf(at, true), rng, true, i)
		i += 1
	_blackboard(k, "board_up", K.facing(Vector3(P.IX - 0.012, (P.BOARD_UP[2] + P.BOARD_UP[3]) * 0.5, (P.BOARD_UP[0] + P.BOARD_UP[1]) * 0.5), Vector3.LEFT),
			P.BOARD_UP[1] - P.BOARD_UP[0], P.BOARD_UP[3] - P.BOARD_UP[2], rng)
	_teacher_desk(k, Transform3D(Basis(Vector3.UP, -PI * 0.5), P.TEACHER_UP), rng, true)
	_dummy(k, P.DUMMY, rng)
	_rack(k, rng)
	_detention(k, rng)
	_floating_chair(k, rng)
	for pl: Array in [[Vector3(-2.9, P.F2 + 2.05, -1.0), 0.4, 0.15], [Vector3(-0.2, P.F2 + 2.45, 1.6), -1.2, -0.1], [Vector3(2.4, P.F2 + 1.95, -2.5), 2.3, 0.2],
			[Vector3(-0.9, P.F2 + 2.6, -3.3), 1.0, -0.2], [Vector3(1.4, P.F2 + 2.25, 3.4), -2.6, 0.1]]:
		_aeroplane(k, pl[0], pl[1], pl[2], rng)
	_poster(k, wall_xf("back", -4.6, P.F2 + 1.6, 0.015), "taunt", 0.42)
	_poster(k, wall_xf("back", 3.3, P.F2 + 1.75, 0.015), "scare", 0.6)
	_poster(k, wall_xf("front", -1.8, P.F2 + 1.6, 0.015), "wanted", 0.42)
	_poster(k, wall_xf("left", -0.6, P.F2 + 1.75, 0.015), "school", 0.6)
	_poster(k, wall_xf("front", 1.5, P.F2 + 1.7, 0.015), "hound", 0.6)
	_bin(k, Vector3(4.6, P.F2, 1.4), rng, true)
	for l in [2, 3]:
		_lamp(k, LAMPS[l], P.CEIL)
	# ---- the stair's handrail and the balustrade round the stairwell
	_stair_rail(k)


# Something hung on a wall: its middle u along the wall, y up, off in front of the wall's inside face; facing in.
static func wall_xf(side: String, u: float, y: float, off: float) -> Transform3D:
	match side:
		"back": return K.facing(Vector3(u, y, -P.IZ + off), Vector3.BACK)
		"front": return K.facing(Vector3(u, y, P.IZ - off), Vector3.FORWARD)
		"right": return K.facing(Vector3(P.IX - off, y, u), Vector3.LEFT)
	return K.facing(Vector3(-P.IX + off, y, u), Vector3.RIGHT)


static func _at(xf: Transform3D, p: Vector3, b := Basis()) -> Transform3D:
	return Transform3D(xf.basis * b, xf * p)


# ---- desks and chairs

static func _desk(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator, upstairs: bool, n: int) -> void:
	var wood := K.s(k, "wood")
	var iron := K.s(k, "iron")
	var top := P.DESK_TOP
	var hw := P.DESK_W * 0.5
	var hd := P.DESK_D * 0.5
	var tone := OAK * rng.randf_range(0.85, 1.15)
	tone.a = 1.0
	K.bevel_box(wood, _at(xf, Vector3(0, top - 0.02, 0)), Vector3(P.DESK_W, 0.04, P.DESK_D), 0.008, tone)
	# the lid's hinge line and the pen groove
	var flat_up := Basis(Vector3.RIGHT, -PI * 0.5)
	K.card(wood, _at(xf, Vector3(0, top + 0.0008, -hd + 0.12), flat_up), P.DESK_W - 0.04, 0.006, tone * 0.55)
	K.card(wood, _at(xf, Vector3(-0.15, top + 0.0008, -hd + 0.06), flat_up), 0.3, 0.018, tone * 0.6)
	K.lathe(K.s(k, "brass"), [Vector2(0.026, -0.012), Vector2(0.026, 0.005), Vector2(0.017, 0.005), Vector2(0.017, 0.002)], _at(xf, Vector3(hw - 0.12, top, -hd + 0.065)), 6, BRASS,
			[BRASS, BRASS, Color(0.03, 0.03, 0.05)])
	K.box(wood, _at(xf, Vector3(0, top - 0.19, 0.03)), Vector3(P.DESK_W - 0.14, 0.014, P.DESK_D - 0.12), tone * 0.9)
	K.box(wood, _at(xf, Vector3(0, top - 0.17, -hd + 0.045)), Vector3(P.DESK_W - 0.14, 0.24, 0.014), tone * 0.85)
	for sx: float in [-1.0, 1.0]:
		var x := sx * (hw - 0.06)
		var zd := hd - 0.06
		K.tube(iron, [xf * Vector3(x, 0.03, -zd), xf * Vector3(x, top - 0.04, -zd)], 0.014, IRON, 6, false)
		K.tube(iron, [xf * Vector3(x, 0.03, zd), xf * Vector3(x, top - 0.04, zd)], 0.014, IRON, 6, false)
		K.tube(iron, [xf * Vector3(x, 0.022, -zd - 0.05), xf * Vector3(x, 0.022, zd + 0.05)], 0.02, IRON, 6)
		K.tube(iron, [xf * Vector3(x, top - 0.055, -zd), xf * Vector3(x, top - 0.055, zd)], 0.011, IRON, 5, false)
		# a cast S-scroll between the legs
		var sc := []
		for j in 5:
			var t := j / 4.0
			sc.append(xf * Vector3(x, 0.12 + t * (top - 0.3), -zd + t * zd * 2.0 + sin(t * TAU) * 0.06))
		K.tube(iron, sc, 0.008, IRON, 4, false)
	K.tube(iron, [xf * Vector3(-hw + 0.06, 0.13, -hd + 0.06), xf * Vector3(hw - 0.06, 0.13, -hd + 0.06)], 0.011, IRON, 5, false)
	# gum under the top (a lot more of it upstairs)
	var gums := rng.randi_range(4, 7) if upstairs else rng.randi_range(0, 2)
	for g in gums:
		_gum(k, xf * Vector3(rng.randf_range(-hw + 0.1, hw - 0.1), top - 0.04, rng.randf_range(-hd + 0.08, hd - 0.05)), rng, true)
	# the chairs
	for c: Vector3 in P.CHAIR_AT:
		var lean := rng.randf_range(-0.12, 0.12)
		var off := Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.02, 0.06))
		_chair(k, Transform3D(xf.basis * Basis(Vector3.UP, lean), xf * (c + off)), rng, upstairs)
	# what's on the desk
	var what := (n * 3 + rng.randi_range(0, 2)) % 6
	var on := func(x: float, z: float, yaw: float) -> Transform3D:
		return Transform3D(xf.basis * Basis(Vector3.UP, yaw), xf * Vector3(x, top, z))
	match what:
		0: _open_book(k, on.call(-0.3, 0.05, rng.randf_range(-0.2, 0.2)), rng)
		1:
			_book(k, on.call(0.3, 0.02, 0.3) * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0, 0.017, 0)), 0.034, 0.24, 0.17, BOOKS[rng.randi() % BOOKS.size()])
			_pencil(k, on.call(-0.2, 0.1, 1.2), rng)
		2:
			_slate(k, on.call(-0.25, 0.04, 0.15), rng)
			_chalk_stick(k, on.call(0.05, 0.1, 0.6))
		3: _papers(k, on.call(0.2, 0.02, -0.1), rng, 3)
		4:
			_apple(k, on.call(0.42, -0.12, 0.0), rng)
			_open_book(k, on.call(-0.25, 0.04, 0.1), rng)
		5: _pencil(k, on.call(0.0, 0.08, 0.3), rng)
	if upstairs:
		# burns where hellfire was practised
		var burn := K.blob(rng, Vector2(0.1, 0.07), 11, 0.35)
		K.flat(K.s(k, "paint"), on.call(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.1, 0.1), rng.randf() * TAU) * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.0012, 0)), burn, Color(0.05, 0.035, 0.03))


static func _chair(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator, upstairs: bool) -> void:
	var wood := K.s(k, "wood")
	var iron := K.s(k, "iron")
	var sy := P.SEAT
	var tone := OAK * rng.randf_range(0.85, 1.12)
	tone.a = 1.0
	K.bevel_box(wood, _at(xf, Vector3(0, sy - 0.012, -0.01)), Vector3(0.38, 0.024, 0.36), 0.006, tone)
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.165
		# one bent tube: the front leg, round the corner, back under the seat
		K.tube(iron, [xf * Vector3(x, 0.012, -0.16), xf * Vector3(x, sy - 0.06, -0.16), xf * Vector3(x, sy - 0.034, -0.14), xf * Vector3(x, sy - 0.034, 0.163)], 0.011, IRON, 5, false)
		# the back leg running on up into the backrest's post (its foot on the floor, its top capped)
		K.tube(iron, [xf * Vector3(x, 0.012, 0.16), xf * Vector3(x, sy - 0.03, 0.165), xf * Vector3(x, sy + 0.41, 0.205)], 0.011, IRON, 5, 2)
	K.tube(iron, [xf * Vector3(-0.165, 0.13, -0.16), xf * Vector3(0.165, 0.13, -0.16)], 0.008, IRON, 4, false)
	K.tube(iron, [xf * Vector3(-0.165, 0.13, 0.161), xf * Vector3(0.165, 0.13, 0.161)], 0.008, IRON, 4, false)
	# the backrest, strapped to both posts (its straps wrap the post and are riveted through the board)
	var tilt := Basis(Vector3.RIGHT, 0.09)
	var bc := Vector3(0, sy + 0.3, 0.17)
	K.box(wood, _at(xf, bc, tilt), Vector3(0.37, 0.13, 0.018), tone)
	for sx: float in [-1.0, 1.0]:
		K.box(iron, _at(xf, bc + Vector3(sx * 0.165, 0, 0.012), tilt), Vector3(0.036, 0.05, 0.048), IRON * 1.2)
	if upstairs and rng.randf() < 0.5:
		_gum(k, xf * Vector3(rng.randf_range(-0.12, 0.12), sy - 0.024, rng.randf_range(-0.1, 0.1)), rng, true)


static func _gum(k: Dictionary, at: Vector3, rng: RandomNumberGenerator, under: bool) -> void:
	var c: Color = GUM[rng.randi() % GUM.size()] * rng.randf_range(0.8, 1.0)
	c.a = 1.0
	var r := Vector3(rng.randf_range(0.012, 0.022), rng.randf_range(0.006, 0.01), rng.randf_range(0.012, 0.02))
	var sd := rng.randf() * 10.0
	K.ball(K.s(k, "gum"), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at - Vector3(0, r.y * 0.6 if under else -r.y * 0.6, 0)), r, c, 2, 6,
			func(d: Vector3) -> float: return 1.0 + 0.25 * sin(d.x * 7.0 + sd) * sin(d.z * 6.0 + sd * 2.0))


# ---- books, paper, the things on desks

# A closed book: xf's x across the leaves (thickness t), y up the spine (height h), z its depth (spine at +z).
static func _book(k: Dictionary, xf: Transform3D, t: float, h: float, d: float, col: Color) -> void:
	# (the covers are one box; the leaves stand a hair out of it at the top, foot and fore-edge, between the boards)
	K.box(K.s(k, "cloth"), xf, Vector3(t, h, d), col)
	K.pages(K.s(k, "pages"), _at(xf, Vector3(0, 0, -0.004)), Vector3(t - 0.007, h + 0.0016, d - 0.006), PAPER, true)
	if int(absf(col.r * 1000.0 + t * 7000.0)) % 3 == 0:   # (a band of gilt across some spines)
		K.box(K.s(k, "brass"), _at(xf, Vector3(0, h * 0.3, d * 0.5)), Vector3(t + 0.001, 0.006, 0.002), BRASS)


# An open book lying on xf's floor, its spine along xf's z: the leaves fanned up from the spine, writing on them.
static func _open_book(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator) -> void:
	var col: Color = BOOKS[rng.randi() % BOOKS.size()]
	K.box(K.s(k, "cloth"), _at(xf, Vector3(0, 0.003, 0)), Vector3(0.34, 0.005, 0.24), col)
	for sx: float in [-1.0, 1.0]:
		var tilt := Basis(Vector3.BACK, -sx * 0.07)
		var pxf := _at(xf, Vector3(sx * 0.082, 0.016, 0), tilt)
		K.pages(K.s(k, "pages"), pxf * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO), Vector3(0.02, 0.155, 0.222), PAPER)
		var ink := K.s(k, "paint")
		for ln in 7:
			var w := rng.randf_range(0.06, 0.12)
			K.card(ink, pxf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-0.005 * sx + rng.randf_range(-0.01, 0.01), 0.0104, -0.08 + ln * 0.026)), w, 0.003, Color(0.12, 0.08, 0.1))
	K.tube(K.s(k, "pages"), [xf * Vector3(0, 0.012, -0.111), xf * Vector3(0, 0.012, 0.111)], 0.006, PAPER, 6)


static func _pencil(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator) -> void:
	var c := [Color(0.8, 0.15, 0.1), Color(0.15, 0.15, 0.15), Color(0.9, 0.7, 0.15)][rng.randi() % 3] as Color
	K.tube(K.s(k, "paint"), [xf * Vector3(-0.08, 0.004, 0), xf * Vector3(0.06, 0.004, 0)], 0.004, c, 6)
	K.tube(K.s(k, "wood"), [xf * Vector3(0.06, 0.004, 0), xf * Vector3(0.075, 0.004, 0)], [0.004, 0.0008], Color(0.75, 0.6, 0.4), 6)
	# chewed at the end into two little horns
	K.tube(K.s(k, "bone"), [xf * Vector3(-0.08, 0.006, 0.002), xf * Vector3(-0.095, 0.012, 0.006)], [0.0025, 0.0005], BONE, 4)
	K.tube(K.s(k, "bone"), [xf * Vector3(-0.08, 0.006, -0.002), xf * Vector3(-0.095, 0.012, -0.006)], [0.0025, 0.0005], BONE, 4)


static func _chalk_stick(k: Dictionary, xf: Transform3D) -> void:
	K.tube(K.s(k, "chalk"), [xf * Vector3(-0.035, 0.006, 0), xf * Vector3(0.035, 0.006, 0)], 0.0055, CHALK, 6)


static func _papers(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator, n: int) -> void:
	for j in n:
		var pxf := xf * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.25, 0.25)), Vector3(rng.randf_range(-0.03, 0.03), 0.0008 + j * 0.0012, rng.randf_range(-0.02, 0.02)))
		K.box(K.s(k, "paper"), pxf, Vector3(0.21, 0.0008, 0.29), PAPER * rng.randf_range(0.9, 1.05))
		for ln in 9:
			K.card(K.s(k, "paint"), pxf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(rng.randf_range(-0.02, 0.02), 0.0006, -0.11 + ln * 0.026)), rng.randf_range(0.08, 0.16), 0.0025, Color(0.15, 0.1, 0.12))


static func _slate(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator) -> void:
	K.box(K.s(k, "wood"), _at(xf, Vector3(0, 0.006, 0)), Vector3(0.3, 0.012, 0.22), OAK * 1.1)
	K.box(K.s(k, "paint"), _at(xf, Vector3(0, 0.0125, 0)), Vector3(0.26, 0.002, 0.18), SLATE)
	# chalk scrawl: a horned face and a few marks
	for j in 5:
		K.box(K.s(k, "chalk"), _at(xf, Vector3(rng.randf_range(-0.08, 0.08), 0.0138, rng.randf_range(-0.06, 0.06)), Basis(Vector3.UP, rng.randf() * PI)), Vector3(rng.randf_range(0.04, 0.09), 0.0006, 0.004), CHALK)


static func _apple(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator) -> void:
	# a rotten apple: brown and slumped, a bite gone, a worm looking out
	K.ball(K.s(k, "paint"), _at(xf, Vector3(0, 0.035, 0)), Vector3(0.04, 0.034, 0.04), Color(0.36, 0.2, 0.08), 6, 10,
			func(d: Vector3) -> float: return 1.0 - 0.25 * maxf(0.0, d.x * 0.9 + d.y * 0.4 - 0.5) + 0.04 * sin(d.z * 9.0))
	K.tube(K.s(k, "wood"), [xf * Vector3(0, 0.064, 0), xf * Vector3(0.006, 0.085, 0.004)], 0.0025, Color(0.2, 0.14, 0.08), 4)
	K.tube(K.s(k, "gum"), [xf * Vector3(0.03, 0.045, 0.0), xf * Vector3(0.045, 0.055, 0.004), xf * Vector3(0.05, 0.07, 0.0)], [0.004, 0.0035, 0.003], Color(0.85, 0.55, 0.5), 5)
	K.ball(K.s(k, "paint"), _at(xf, Vector3(0.0505, 0.072, 0.0015)), Vector3(0.0012, 0.0012, 0.0012), Color(0.02, 0.02, 0.02), 3, 4)


# ---- the blackboards

# xf: the board's middle on the wall's face (+z out of it), w x h the writing.
static func _blackboard(k: Dictionary, pic: String, xf: Transform3D, w: float, h: float, rng: RandomNumberGenerator) -> void:
	var wood := K.s(k, "wood")
	K.box(K.s(k, "paint"), _at(xf, Vector3(0, 0, 0.006)), Vector3(w + 0.02, h + 0.02, 0.012), SLATE * 0.8)
	K.card(K.s(k, pic), _at(xf, Vector3(0, 0, 0.0135)), w, h, SLATE)
	var f := 0.055
	K.box(wood, _at(xf, Vector3(0, h * 0.5 + f * 0.5, 0.016)), Vector3(w + f * 2.0, f, 0.032), DARK_OAK)
	K.box(wood, _at(xf, Vector3(0, -h * 0.5 - f * 0.5, 0.0165)), Vector3(w + f * 2.0 - 0.004, f, 0.031), DARK_OAK)
	for sx: float in [-1.0, 1.0]:
		K.box(wood, _at(xf, Vector3(sx * (w * 0.5 + f * 0.5), 0, 0.017)), Vector3(f, h - 0.002, 0.034), DARK_OAK)
	# the chalk ledge: chalk, stubs, a felt duster
	K.box(wood, _at(xf, Vector3(0, -h * 0.5 - f - 0.012, 0.05)), Vector3(w + f * 2.0 - 0.02, 0.024, 0.1), DARK_OAK * 1.1)
	K.box(wood, _at(xf, Vector3(0, -h * 0.5 - f + 0.004, 0.098)), Vector3(w + f * 2.0 - 0.02, 0.012, 0.012), DARK_OAK * 1.1)
	var ly := -h * 0.5 - f
	for j in 6:
		var x := rng.randf_range(-w * 0.45, w * 0.45)
		var len := rng.randf_range(0.02, 0.08)
		var yaw := rng.randf_range(-0.6, 0.6)
		var c := CHALK if j < 4 else [Color(0.95, 0.4, 0.35), Color(0.95, 0.85, 0.4)][j - 4] as Color
		var cx := _at(xf, Vector3(x, ly + 0.006, 0.055), Basis(Vector3.UP, yaw))
		K.tube(K.s(k, "chalk"), [cx * Vector3(-len * 0.5, 0, 0), cx * Vector3(len * 0.5, 0, 0)], 0.0055, c, 6)
	var dx := _at(xf, Vector3(w * 0.3, ly + 0.017, 0.05))
	K.bevel_box(wood, dx, Vector3(0.13, 0.022, 0.05), 0.004, Color(0.55, 0.4, 0.25))
	K.box(K.s(k, "cloth"), _at(dx, Vector3(0, -0.0145, 0)), Vector3(0.124, 0.008, 0.046), Color(0.3, 0.3, 0.32))
	# chalk dust along the ledge
	K.box(K.s(k, "chalk"), _at(xf, Vector3(0, ly + 0.0005, 0.05)), Vector3(w * 0.8, 0.0012, 0.07), CHALK * 0.9)


# The alphabet over the ground floor's board: a card a letter (the atlas's bottom rows).
static func _alphabet(k: Dictionary) -> void:
	var x0: float = P.BOARD_DOWN[0]
	var cw := (P.BOARD_DOWN[1] - P.BOARD_DOWN[0]) / 26.0
	for j in 26:
		var px := Vector2((j % 16) * 64, 896 + (j / 16) * 64)
		var xf := wall_xf("back", x0 + cw * (j + 0.5), 2.48, 0.0135 + (j % 2) * 0.002)
		var tilt := Basis(Vector3.BACK, sin(j * 2.3) * 0.05)
		K.card(K.s(k, "atlas"), Transform3D(xf.basis * tilt, xf.origin), cw - 0.008, cw - 0.008, Color.WHITE, px / 1024.0, (px + Vector2(64, 64)) / 1024.0)


# The clock: thirteen hours (the atlas has its face), a wooden case, hands at a quarter past thirteen.
static func _clock(k: Dictionary, xf: Transform3D) -> void:
	var r := 0.2
	K.lathe(K.s(k, "wood"), [Vector2(r + 0.035, 0.0), Vector2(r + 0.035, 0.035), Vector2(r + 0.012, 0.045), Vector2(r, 0.04)], xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 20, DARK_OAK)
	K.disc(K.s(k, "atlas"), _at(xf, Vector3(0, 0, 0.041)), r, 20, Color.WHITE, Vector2(128, 768) / 1024.0, 118.0 / 1024.0)
	var iron := K.s(k, "iron")
	for hand: Array in [[0.0, 0.11, 0.012], [PI * 0.5, 0.16, 0.007]]:
		var hx := _at(xf, Vector3(0, 0, 0.045), Basis(Vector3.BACK, -hand[0]))
		K.box(iron, _at(hx, Vector3(0, hand[1] * 0.5 - 0.02, 0)), Vector3(hand[2], hand[1], 0.003), IRON)
	K.cyl(K.s(k, "brass"), _at(xf, Vector3(0, 0, 0.041), Basis(Vector3.RIGHT, PI * 0.5)), 0.012, 0.0, 0.01, 8, BRASS)
	# a small pair of horns on the case's top
	for sx: float in [-1.0, 1.0]:
		K.tube(K.s(k, "bone"), [xf * Vector3(sx * 0.08, r + 0.02, 0.02), xf * Vector3(sx * 0.12, r + 0.08, 0.02), xf * Vector3(sx * 0.1, r + 0.12, 0.02)], [0.016, 0.01, 0.001], BONE, 6)


# A poster from the atlas: name -> its place in the atlas (px), w its width on the wall.
const RECTS := {"elements": Rect2(0, 0, 384, 256), "map": Rect2(384, 0, 384, 256), "taunt": Rect2(768, 0, 256, 384), "report": Rect2(0, 256, 256, 384),
		"hound": Rect2(256, 256, 256, 192), "school": Rect2(512, 256, 256, 192), "scare": Rect2(256, 448, 256, 192), "family": Rect2(512, 448, 256, 192),
		"wanted": Rect2(768, 384, 256, 384), "clock": Rect2(0, 640, 256, 256), "stars": Rect2(256, 640, 384, 256), "fire": Rect2(640, 640, 128, 256),
		"lines": Rect2(768, 768, 256, 128)}


static func _poster(k: Dictionary, xf: Transform3D, name: String, w: float, pins := true) -> void:
	var r: Rect2 = RECTS[name]
	var h := w * r.size.y / r.size.x
	var tilt := Basis(Vector3.BACK, (hash(name) % 7 - 3) * 0.008)
	var pxf := Transform3D(xf.basis * tilt, xf.origin)
	K.box(K.s(k, "paper"), pxf * Transform3D(Basis(), Vector3(0, 0, -0.0008)), Vector3(w, h, 0.0012), PAPER)
	K.card(K.s(k, "atlas"), pxf * Transform3D(Basis(), Vector3(0, 0, 0.0002)), w - 0.004, h - 0.004, Color.WHITE, r.position / 1024.0, r.end / 1024.0)
	if pins:
		for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1)]:
			var at := pxf * Vector3(c.x * (w * 0.5 - 0.02), c.y * (h * 0.5 - 0.02), 0.0)
			K.ball(K.s(k, "paint"), Transform3D(pxf.basis, at + pxf.basis.z * 0.004), Vector3(0.007, 0.007, 0.004), Color(0.75, 0.1, 0.08), 3, 6)


# ---- the teachers' desks

# xf: the desk's middle on the floor; the pupils' side is xf's +z, the teacher sits at -z.
static func _teacher_desk(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator, upstairs: bool) -> void:
	var wood := K.s(k, "wood")
	var brass := K.s(k, "brass")
	var c := DARK_OAK * 1.15
	c.a = 1.0
	var ty := 0.78
	K.bevel_box(wood, _at(xf, Vector3(0, ty - 0.02, 0)), Vector3(1.5, 0.04, 0.75), 0.01, c)
	K.box(K.s(k, "cloth"), _at(xf, Vector3(0, ty + 0.0012, -0.02)), Vector3(1.1, 0.002, 0.5), Color(0.25, 0.08, 0.08))
	for sx: float in [-1.0, 1.0]:
		var px := sx * 0.52
		K.box(wood, _at(xf, Vector3(px, (ty - 0.04) * 0.5 + 0.03, 0)), Vector3(0.42, ty - 0.1, 0.68), c * 0.92)
		K.box(wood, _at(xf, Vector3(px, 0.02, 0)), Vector3(0.44, 0.04, 0.7), c * 0.8)
		for dr in 3:
			var dy := 0.14 + dr * 0.2
			K.box(wood, _at(xf, Vector3(px, dy, -0.345)), Vector3(0.38, 0.18, 0.02), c * 1.05)
			K.lathe(brass, [Vector2(0.012, 0.0), Vector2(0.014, 0.01), Vector2(0.0, 0.016)], _at(xf, Vector3(px, dy, -0.355), Basis(Vector3.RIGHT, -PI * 0.5)), 6, BRASS)
	K.box(wood, _at(xf, Vector3(0, ty - 0.3, 0.3)), Vector3(0.62, 0.5, 0.02), c * 0.85)
	K.box(wood, _at(xf, Vector3(0, ty - 0.08, 0.0)), Vector3(0.62, 0.08, 0.66), c * 0.95)
	# the chair: high back, horned
	var cx := _at(xf, Vector3(0, 0, -0.72), Basis(Vector3.UP, PI + rng.randf_range(-0.2, 0.2)))
	K.bevel_box(wood, _at(cx, Vector3(0, 0.47, 0)), Vector3(0.5, 0.05, 0.46), 0.01, c)
	K.box(K.s(k, "cloth"), _at(cx, Vector3(0, 0.5, 0)), Vector3(0.42, 0.012, 0.38), Color(0.4, 0.07, 0.07))
	for lx: float in [-0.21, 0.21]:
		for lz: float in [-0.19, 0.19]:
			K.box(wood, _at(cx, Vector3(lx, 0.225, lz)), Vector3(0.045, 0.45, 0.045), c * 0.9)
	for lx: float in [-0.22, 0.22]:
		K.box(wood, _at(cx, Vector3(lx, 0.9, 0.215)), Vector3(0.05, 0.82, 0.05), c * 0.9)
		K.tube(K.s(k, "bone"), [cx * Vector3(lx, 1.31, 0.215), cx * Vector3(lx * 1.25, 1.42, 0.2), cx * Vector3(lx * 1.45, 1.47, 0.23), cx * Vector3(lx * 1.5, 1.43, 0.26)], [0.03, 0.022, 0.012, 0.001], BONE, 8)
	K.bevel_box(wood, _at(cx, Vector3(0, 0.98, 0.218)), Vector3(0.4, 0.55, 0.03), 0.006, c * 1.05)
	# on top: the register, a bell, an inkwell and quill, a skull paperweight, papers to mark
	var top := func(x: float, z: float, yaw := 0.0) -> Transform3D:
		return Transform3D(xf.basis * Basis(Vector3.UP, yaw), xf * Vector3(x, ty, z))
	_book(k, top.call(-0.4, -0.05, 0.2) * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0, 0.02, 0)), 0.04, 0.3, 0.22, Color(0.3, 0.06, 0.05))
	_papers(k, top.call(0.15, 0.05, -0.15), rng, 4)
	K.lathe(brass, [Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.052, 0.012), Vector2(0.035, 0.04), Vector2(0.03, 0.08), Vector2(0.012, 0.09), Vector2(0.008, 0.12), Vector2(0.016, 0.135), Vector2(0.0, 0.15)], top.call(0.55, -0.2), 12, BRASS)
	_skull(k, top.call(-0.55, 0.15, 0.6 if upstairs else -0.4))
	K.lathe(K.s(k, "paint"), [Vector2(0.0, 0.0), Vector2(0.035, 0.0), Vector2(0.035, 0.05), Vector2(0.015, 0.06), Vector2(0.015, 0.07), Vector2(0.0, 0.07)], top.call(0.4, -0.25), 10, Color(0.08, 0.1, 0.12))
	var qx: Transform3D = top.call(0.4, -0.25, 0.5)
	var quill := PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0.08), Vector2(0.016, 0.16), Vector2(0.006, 0.22), Vector2(-0.004, 0.2), Vector2(-0.008, 0.12), Vector2(-0.004, 0.05)])
	K.prism(K.s(k, "paint"), quill, 0.002, qx * Transform3D(Basis(Vector3.BACK, -0.4), Vector3(0, 0.07, 0)), Color(0.2, 0.05, 0.05))
	if upstairs:
		# a jar of brimstone, glowing
		K.lathe(K.s(k, "glass"), [Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.065, 0.12), Vector2(0.045, 0.15), Vector2(0.045, 0.17), Vector2(0.0, 0.17)], top.call(0.05, -0.22), 12, Color(0.6, 0.6, 0.5).srgb_to_linear())
		for j in 5:
			K.ball(K.s(k, "glow"), Transform3D(Basis(), (top.call(0.05, -0.22) as Transform3D) * Vector3(rng.randf_range(-0.03, 0.03), 0.025 + j * 0.018, rng.randf_range(-0.03, 0.03))), Vector3.ONE * 0.022, Color(1.0, 0.55, 0.1, 0.5), 3, 5)
		_open_book(k, top.call(-0.1, 0.12, PI * 0.5), rng)


static func _skull(k: Dictionary, xf: Transform3D) -> void:
	var bone := K.s(k, "bone")
	K.ball(bone, _at(xf, Vector3(0, 0.07, 0)), Vector3(0.06, 0.06, 0.07), BONE, 6, 10)
	K.box(bone, _at(xf, Vector3(0, 0.022, 0.045)), Vector3(0.06, 0.035, 0.04), BONE * 0.95)
	for sx: float in [-1.0, 1.0]:
		K.ball(K.s(k, "paint"), _at(xf, Vector3(sx * 0.024, 0.065, 0.06)), Vector3(0.016, 0.014, 0.01), Color(0.04, 0.03, 0.03), 3, 6)
		K.tube(bone, [xf * Vector3(sx * 0.04, 0.115, -0.01), xf * Vector3(sx * 0.07, 0.15, -0.02), xf * Vector3(sx * 0.07, 0.18, -0.04)], [0.014, 0.009, 0.001], BONE * 0.9, 6)
	K.ball(K.s(k, "paint"), _at(xf, Vector3(0, 0.045, 0.068)), Vector3(0.008, 0.01, 0.006), Color(0.04, 0.03, 0.03), 3, 5)
	for j in 5:
		K.box(bone, _at(xf, Vector3(-0.02 + j * 0.01, 0.006, 0.066)), Vector3(0.008, 0.01, 0.006), Color(0.9, 0.86, 0.72))


# ---- the bookcase, the cauldron, the coat hooks, the bins

static func _bookcase(k: Dictionary, rng: RandomNumberGenerator) -> void:
	var wood := K.s(k, "wood")
	var z0: float = P.SHELF_DOWN[0]
	var z1: float = P.SHELF_DOWN[1]
	var x1 := P.IX - 0.03
	var x0 := x1 - 0.34
	var y0 := P.FLOOR
	var y1 := P.FLOOR + 0.59
	var c := DARK_OAK * 1.1
	c.a = 1.0
	K.ab(wood, Vector3(x0, y1 - 0.025, z0), Vector3(x1, y1, z1), c)
	K.ab(wood, Vector3(x0 + 0.01, y0, z0 + 0.025), Vector3(x1, y0 + 0.06, z1 - 0.025), c * 0.8)
	K.ab(wood, Vector3(x0 + 0.01, y0 + 0.27, z0 + 0.025), Vector3(x1, y0 + 0.29, z1 - 0.025), c)
	K.ab(wood, Vector3(x1 - 0.012, y0 + 0.06, z0 + 0.025), Vector3(x1, y1 - 0.025, z1 - 0.025), c * 0.7)
	for z: float in [z0, (z0 + z1) * 0.5 - 0.0125, z1 - 0.025]:
		K.ab(wood, Vector3(x0, y0, z), Vector3(x1, y1 - 0.025, z + 0.025), c * 0.95)
	# books, shelf by shelf, upright, leaning, one lying flat
	for shelf: float in [y0 + 0.06, y0 + 0.29]:
		var z := z0 + 0.035
		var lean := 0.0
		while z < z1 - 0.08:
			if absf(z - (z0 + z1) * 0.5) < 0.03:
				z += 0.04
				continue
			if rng.randf() < 0.14:   # (a gap where books are out)
				z += rng.randf_range(0.06, 0.16)
				continue
			var t := rng.randf_range(0.025, 0.055)
			var h := rng.randf_range(0.16, 0.22)
			var d := rng.randf_range(0.15, 0.2)
			var col: Color = BOOKS[rng.randi() % BOOKS.size()] * rng.randf_range(0.8, 1.15)
			col.a = 1.0
			if rng.randf() < 0.08:
				lean = 0.3
				z += 0.04
			var xf := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(x1 - 0.015 - d * 0.5, shelf + h * 0.5, z + t * 0.5))
			if lean > 0.0:
				xf = Transform3D(Basis(Vector3.LEFT, -lean) * xf.basis, Vector3(xf.origin.x, shelf + h * 0.5 * cos(lean), z + t * 0.5 - h * 0.5 * sin(lean) + t * 0.3))
				lean = 0.0
			_book(k, xf, t, h, d, col)
			z += t + 0.002
	# on top: the lava globe and a stack of books
	var g := Vector3(x0 + 0.17, y1, z0 + 0.4)
	K.lathe(K.s(k, "brass"), [Vector2(0.0, 0.0), Vector2(0.08, 0.0), Vector2(0.08, 0.015), Vector2(0.03, 0.03), Vector2(0.015, 0.1), Vector2(0.0, 0.11)], Transform3D(Basis(), g), 12, BRASS)
	var gc := g + Vector3(0, 0.25, 0)
	var tilt := Basis(Vector3.BACK, 0.4)
	K.ball(K.s(k, "glow"), Transform3D(tilt, gc), Vector3.ONE * 0.13, Color(0.75, 0.22, 0.05, 0.12), 8, 14)
	var mer := []
	for j in 13:
		var a := PI * (0.15 + 1.7 * j / 12.0)
		mer.append(gc + tilt * Vector3(cos(a) * 0.15, sin(a) * 0.15, 0))
	K.tube(K.s(k, "brass"), mer, 0.006, BRASS, 5)
	K.tube(K.s(k, "brass"), [g + Vector3(0, 0.1, 0), gc + tilt * Vector3(0, -0.15, 0)], 0.007, BRASS, 5)
	for j in 3:
		var t := 0.05
		_book(k, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)) * Basis(Vector3.FORWARD, PI * 0.5), Vector3(x0 + 0.17, y1 + t * 0.5 + j * t, z1 - 0.4)), t - 0.002, 0.24, 0.17, BOOKS[(j * 3 + 1) % BOOKS.size()])


static func _cauldron(k: Dictionary, at: Vector3) -> void:
	var iron := K.s(k, "iron")
	var xf := Transform3D(Basis(), at + Vector3(0, 0.1, 0))
	K.lathe(iron, [Vector2(0.0, 0.0), Vector2(0.2, 0.01), Vector2(0.36, 0.12), Vector2(0.42, 0.3), Vector2(0.39, 0.48), Vector2(0.35, 0.53), Vector2(0.4, 0.56),
			Vector2(0.41, 0.6), Vector2(0.37, 0.6), Vector2(0.34, 0.54), Vector2(0.36, 0.44), Vector2(0.0, 0.44)], xf, 16, Color(0.12, 0.11, 0.11),
			[Color(0.12, 0.11, 0.11), Color(0.12, 0.11, 0.11), Color(0.12, 0.11, 0.11), Color(0.12, 0.11, 0.11), Color(0.12, 0.11, 0.11), Color(0.12, 0.11, 0.11),
			Color(0.12, 0.11, 0.11), Color(0.12, 0.11, 0.11), Color(0.12, 0.11, 0.11), Color(0.07, 0.06, 0.06), Color(0.2, 0.5, 0.12)])
	K.lathe(K.s(k, "glow"), [Vector2(0.355, 0.442), Vector2(0.0, 0.442)], xf, 16, Color(0.35, 0.9, 0.2, 0.25))
	for j in 3:
		var a := TAU * j / 3.0 + 0.4
		K.tube(iron, [at + Vector3(cos(a) * 0.28, 0.16, sin(a) * 0.28), at + Vector3(cos(a) * 0.36, 0.06, sin(a) * 0.36), at + Vector3(cos(a) * 0.36, 0.0, sin(a) * 0.36)], [0.035, 0.03, 0.04], IRON, 6)
	# bubbles in the brew, a ladle in it, two handles
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for j in 6:
		var a := rng.randf() * TAU
		var r := rng.randf() * 0.28
		K.ball(K.s(k, "glow"), Transform3D(Basis(), at + Vector3(cos(a) * r, 0.545, sin(a) * r)), Vector3.ONE * rng.randf_range(0.015, 0.04), Color(0.45, 1.0, 0.3, 0.35), 3, 6)
	K.tube(iron, [at + Vector3(0.05, 0.5, 0.05), at + Vector3(0.25, 0.75, 0.2), at + Vector3(0.38, 1.0, 0.3)], 0.012, IRON * 1.3, 6)
	K.ball(iron, Transform3D(Basis(), at + Vector3(0.0, 0.5, 0.0)), Vector3(0.07, 0.04, 0.07), IRON * 1.3, 4, 8)
	for sx: float in [-1.0, 1.0]:
		var hp := []
		for j in 9:
			var a := PI * j / 8.0
			hp.append(at + Vector3(sx * (0.42 + sin(a) * 0.08), 0.7 - cos(a) * 0.0 + sin(a) * 0.0 + 0.0, cos(a) * 0.1))
		K.tube(iron, hp, 0.012, IRON, 5, false)


static func _hooks(k: Dictionary) -> void:
	var x0: float = P.HOOKS_X[0]
	var x1: float = P.HOOKS_X[1]
	var y := 1.32
	var rail := wall_xf("front", (x0 + x1) * 0.5, y, 0.0)
	K.bevel_box(K.s(k, "wood"), _at(rail, Vector3(0, 0, 0.04)), Vector3(x1 - x0, 0.1, 0.022), 0.004, DARK_OAK)
	var n := 5
	for j in n:
		var u := -0.5 * (x1 - x0) + (x1 - x0) * (j + 0.5) / n
		K.tube(K.s(k, "iron"), [rail * Vector3(u, 0.0, 0.05), rail * Vector3(u, -0.02, 0.1), rail * Vector3(u, 0.02, 0.13), rail * Vector3(u, 0.05, 0.125)], 0.007, IRON, 5)
		if j == 0 or j == 3:
			_satchel(k, rail * Transform3D(Basis(Vector3.BACK, 0.05 * (j - 1.5)), Vector3(u, -0.18, 0.12)), j)
	# a scarf on the middle hook, red and black
	var sc := []
	for j in 9:
		var t := j / 8.0
		sc.append(rail * Vector3(-0.0 + sin(t * 3.0) * 0.03, -0.02 - t * 0.55 + (0.0 if j > 0 else 0.0), 0.12 + t * 0.03))
	K.tube(K.s(k, "cloth"), sc, 0.03, Color(0.5, 0.08, 0.06), 6)


static func _satchel(k: Dictionary, xf: Transform3D, j: int) -> void:
	var c := [Color(0.35, 0.12, 0.08), Color(0.15, 0.2, 0.12)][j % 2] as Color
	K.bevel_box(K.s(k, "cloth"), xf, Vector3(0.3, 0.26, 0.1), 0.03, c)
	K.bevel_box(K.s(k, "cloth"), _at(xf, Vector3(0, 0.05, 0.05)), Vector3(0.31, 0.17, 0.016), 0.006, c * 0.8)
	K.box(K.s(k, "brass"), _at(xf, Vector3(0, -0.02, 0.059)), Vector3(0.04, 0.03, 0.006), BRASS)
	K.tube(K.s(k, "cloth"), [xf * Vector3(-0.1, 0.12, 0.0), xf * Vector3(-0.04, 0.17, 0.0), xf * Vector3(0.04, 0.17, 0.0), xf * Vector3(0.1, 0.12, 0.0)], 0.012, c * 0.7, 5)
	for sx: float in [-1.0, 1.0]:
		K.tube(K.s(k, "bone"), [xf * Vector3(sx * 0.1, 0.12, 0.02), xf * Vector3(sx * 0.13, 0.18, 0.02), xf * Vector3(sx * 0.12, 0.22, 0.03)], [0.022, 0.012, 0.001], BONE, 6)


static func _bin(k: Dictionary, at: Vector3, rng: RandomNumberGenerator, planes := false) -> void:
	var xf := Transform3D(Basis(), at)
	K.lathe(K.s(k, "iron"), [Vector2(0.0, 0.0), Vector2(0.14, 0.0), Vector2(0.17, 0.32), Vector2(0.175, 0.33), Vector2(0.162, 0.33), Vector2(0.132, 0.02), Vector2(0.0, 0.02)], xf, 14, Color(0.22, 0.2, 0.17))
	for j in 7:
		var p := at + Vector3(rng.randf_range(-0.09, 0.09), 0.2 + j * 0.035, rng.randf_range(-0.09, 0.09))
		if j > 3:
			p = at + Vector3(rng.randf_range(-0.35, 0.35), 0.04, rng.randf_range(-0.35, 0.35))
			if Vector2(p.x - at.x, p.z - at.z).length() < 0.22:
				p += Vector3(0.25, 0, 0)
		var sd := rng.randf() * 10.0
		K.ball(K.s(k, "paper"), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p), Vector3.ONE * 0.045, PAPER * rng.randf_range(0.85, 1.0), 3, 6,
				func(d: Vector3) -> float: return 1.0 + 0.22 * sin(d.x * 9.0 + sd) * sin(d.y * 8.0 + sd * 1.7) * sin(d.z * 7.0 + sd * 0.3))
	if planes:
		_aeroplane(k, at + Vector3(0.05, 0.36, 0.0), 0.8, 0.9, rng, false)


# ---- the lamps: a milk-glass globe on a chain from a brass rose

static func _lamp(k: Dictionary, at: Vector3, ceil: float) -> void:
	var brass := K.s(k, "brass")
	var iron := K.s(k, "iron")
	K.lathe(brass, [Vector2(0.0, -0.03), Vector2(0.03, -0.028), Vector2(0.1, 0.0)], Transform3D(Basis(), Vector3(at.x, ceil - 0.004, at.z)), 10, BRASS)
	var top := ceil - 0.03
	var bot := at.y + 0.2
	var n := int((top - bot) / 0.05)
	for j in n:
		var y := top - (j + 0.5) * (top - bot) / n
		var b := Basis(Vector3.UP, PI * 0.5 * (j % 2))
		K.box(iron, Transform3D(b, Vector3(at.x, y, at.z)), Vector3(0.022, (top - bot) / n * 0.95, 0.006), IRON)
	K.lathe(brass, [Vector2(0.0, 0.2), Vector2(0.03, 0.16), Vector2(0.09, 0.11), Vector2(0.095, 0.1), Vector2(0.06, 0.1), Vector2(0.06, 0.09)], Transform3D(Basis(), at), 10, BRASS)
	K.lathe(K.s(k, "lamp"), [Vector2(0.06, 0.092), Vector2(0.13, 0.04), Vector2(0.155, -0.05), Vector2(0.14, -0.13), Vector2(0.09, -0.19), Vector2(0.0, -0.218)], Transform3D(Basis(), at), 14, Color(0.95, 0.85, 0.7, 1.0))
	K.lathe(brass, [Vector2(0.0, -0.212), Vector2(0.022, -0.212), Vector2(0.018, -0.24), Vector2(0.0, -0.27)], Transform3D(Basis(), at), 8, BRASS)
	# little horns on the gallery
	for j in 4:
		var a := TAU * j / 4.0 + PI * 0.25
		var d := Vector3(cos(a), 0, sin(a))
		K.tube(K.s(k, "bone"), [at + d * 0.085 + Vector3(0, 0.105, 0), at + d * 0.12 + Vector3(0, 0.14, 0), at + d * 0.11 + Vector3(0, 0.18, 0)], [0.012, 0.007, 0.001], BONE, 5, 1)


# ---- upstairs: the practice angel, the pitchfork rack, detention, aeroplanes, the possessed chair

static func _dummy(k: Dictionary, at: Vector3, rng: RandomNumberGenerator) -> void:
	var wood := K.s(k, "wood")
	var cloth := K.s(k, "cloth")
	var face := Basis(Vector3.UP, PI * 0.75)   # (it faces the room: toward -x, +z)
	var xf := Transform3D(face, at)
	K.box(wood, _at(xf, Vector3(0, 0.035, 0)), Vector3(0.7, 0.07, 0.1), OAK)
	K.box(wood, _at(xf, Vector3(0, 0.041, 0)), Vector3(0.1, 0.082, 0.7), OAK * 0.9)
	K.tube(wood, [xf * Vector3(0, 0.07, 0), xf * Vector3(0, 1.45, 0)], 0.04, OAK, 8)
	var sack := Color(0.6, 0.5, 0.33)
	K.ball(cloth, _at(xf, Vector3(0, 1.0, 0)), Vector3(0.21, 0.34, 0.15), sack, 7, 12,
			func(d: Vector3) -> float: return 1.0 + 0.06 * sin(d.y * 11.0) + 0.04 * sin(d.x * 7.0 + d.z * 5.0))
	K.tube(cloth, [xf * Vector3(-0.42, 1.2, 0), xf * Vector3(0.42, 1.2, 0)], 0.055, sack * 0.95, 8)
	K.tube(K.s(k, "iron"), [xf * Vector3(0, 1.22, -0.06), xf * Vector3(0, 1.22, 0.06)], 0.006, IRON, 4)
	for sx: float in [-1.0, 1.0]:
		for j in 4:
			var a := TAU * j / 4.0
			K.tube(K.s(k, "paint"), [xf * Vector3(sx * 0.46, 1.2 + cos(a) * 0.02, sin(a) * 0.02), xf * Vector3(sx * (0.56 + j * 0.01), 1.2 + cos(a) * 0.06, sin(a) * 0.06)], [0.006, 0.002], Color(0.85, 0.72, 0.35), 4)
	K.ball(cloth, _at(xf, Vector3(0, 1.55, 0)), Vector3(0.125, 0.13, 0.12), sack * 1.05, 6, 10)
	K.tube(K.s(k, "cloth"), [xf * Vector3(0, 1.4, 0), xf * Vector3(0, 1.44, 0)], [0.07, 0.06], Color(0.4, 0.3, 0.2), 8)
	# the face: X eyes and a wonky smile in chalk
	for sx: float in [-1.0, 1.0]:
		for r: float in [0.7, -0.7]:
			K.box(K.s(k, "chalk"), _at(xf, Vector3(sx * 0.045, 1.58, -0.113), Basis(Vector3.BACK, r)), Vector3(0.045, 0.008, 0.004), CHALK)
	var sm := []
	for j in 6:
		var t := j / 5.0
		sm.append(xf * Vector3(-0.05 + t * 0.1, 1.51 - sin(t * PI) * 0.02 + t * 0.008, -0.112 + sin(t * PI) * 0.004))
	K.tube(K.s(k, "chalk"), sm, 0.004, CHALK, 4)
	# its halo (tin, on a wire) and cardboard wings, scorched
	var halo := []
	for j in 17:
		var a := TAU * j / 16.0
		halo.append(xf * Vector3(cos(a) * 0.12, 1.75 + sin(a) * 0.015, sin(a) * 0.12 + 0.02))
	K.tube(K.s(k, "brass"), halo, 0.011, BRASS, 6, false)
	K.tube(K.s(k, "iron"), [xf * Vector3(0, 1.6, 0.11), xf * Vector3(0, 1.75, 0.13)], 0.003, IRON, 4)
	var wing := PackedVector2Array([Vector2(0, 0), Vector2(0.15, 0.12), Vector2(0.38, 0.2), Vector2(0.5, 0.18), Vector2(0.44, 0.08), Vector2(0.4, 0.0), Vector2(0.32, -0.06),
			Vector2(0.24, -0.1), Vector2(0.12, -0.14), Vector2(0.03, -0.12)])
	for sx: float in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for p in wing:
			pts.append(Vector2(p.x * sx, p.y))
		K.prism(K.s(k, "paper"), pts, 0.006, xf * Transform3D(Basis(Vector3.UP, sx * 0.35), Vector3(sx * 0.05, 1.12, 0.16)), Color(0.82, 0.75, 0.6), Color(0.3, 0.22, 0.15))
		var burn := K.blob(rng, Vector2(0.08, 0.05), 9, 0.4)
		var bx := xf * Transform3D(Basis(Vector3.UP, sx * 0.35), Vector3(sx * 0.05, 1.12, 0.16)) * Transform3D(Basis(), Vector3(sx * 0.32, 0.05, -0.0035))
		K.flat(K.s(k, "paint"), Transform3D(bx.basis * Basis(Vector3.UP, PI), bx.origin), burn, Color(0.08, 0.05, 0.03))
	# a target painted on its chest, burnt through in places, still smouldering
	var chest := xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.05, -0.158))
	K.disc(K.s(k, "paint"), chest, 0.11, 14, Color(0.85, 0.82, 0.75))
	K.disc(K.s(k, "paint"), chest * Transform3D(Basis(), Vector3(0, 0, 0.002)), 0.075, 14, Color(0.7, 0.1, 0.08))
	K.disc(K.s(k, "paint"), chest * Transform3D(Basis(), Vector3(0, 0, 0.004)), 0.04, 12, Color(0.85, 0.82, 0.75))
	K.disc(K.s(k, "paint"), chest * Transform3D(Basis(), Vector3(0, 0, 0.006)), 0.015, 8, Color(0.7, 0.1, 0.08))
	K.flat(K.s(k, "paint"), chest * Transform3D(Basis(), Vector3(0.06, -0.12, 0.012)), K.blob(rng, Vector2(0.05, 0.04), 9, 0.4), Color(0.05, 0.03, 0.02))
	K.flat(K.s(k, "glow"), chest * Transform3D(Basis(), Vector3(0.06, -0.12, 0.014)), K.blob(rng, Vector2(0.012, 0.01), 6, 0.3), Color(1.0, 0.4, 0.1, 0.6))
	# and a pitchfork stuck in it
	_pitchfork(k, xf * Transform3D(Basis(Vector3.RIGHT, -1.0) * Basis(Vector3.BACK, 0.3), Vector3(0.12, 0.95, -0.6)), rng)


# A pitchfork, its butt at xf's origin, standing along xf's y, the tines in xf's x/y plane.
static func _pitchfork(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator, bent := false) -> void:
	K.tube(K.s(k, "wood"), [xf * Vector3(0, 0, 0), xf * Vector3(0, 1.2, 0)], 0.018, OAK * rng.randf_range(0.85, 1.1), 7)
	var iron := K.s(k, "iron")
	K.tube(iron, [xf * Vector3(0, 1.17, 0), xf * Vector3(0, 1.27, 0)], [0.022, 0.016], IRON, 7)
	K.tube(iron, [xf * Vector3(-0.1, 1.26, 0), xf * Vector3(-0.06, 1.29, 0), xf * Vector3(0.06, 1.29, 0), xf * Vector3(0.1, 1.26, 0)], 0.012, IRON, 5)
	for j in 3:
		var x := -0.09 + j * 0.09
		var tip := Vector3(x * 1.1, 1.6, 0.0)
		if bent and j == 2:
			tip = Vector3(x + 0.12, 1.5, 0.05)
		var mid := Vector3(x, 1.43, 0)
		K.tube(iron, [xf * Vector3(x, 1.27 if j != 1 else 1.29, 0), xf * mid, xf * tip], [0.011, 0.008, 0.001], IRON, 5, false)


static func _rack(k: Dictionary, rng: RandomNumberGenerator) -> void:
	var wood := K.s(k, "wood")
	var x0: float = P.RACK_X[0]
	var x1: float = P.RACK_X[1]
	var z := -P.IZ
	for y: float in [P.F2 + 0.18, P.F2 + 1.15]:
		K.ab(wood, Vector3(x0, y - 0.04, z + 0.03), Vector3(x1, y + 0.04, z + 0.26), DARK_OAK)
	for x: float in [x0 + 0.03, x1 - 0.03]:
		K.ab(wood, Vector3(x - 0.035, P.F2, z + 0.03), Vector3(x + 0.035, P.F2 + 1.3, z + 0.06), DARK_OAK * 0.9)
	# five slots, four forks: one is out in the practice angel
	for j in 5:
		var x := x0 + 0.2 + j * (x1 - x0 - 0.4) / 4.0
		K.ab(K.s(k, "iron"), Vector3(x - 0.04, P.F2 + 1.19, z + 0.12), Vector3(x + 0.04, P.F2 + 1.2, z + 0.2), IRON)
		if j == 3:
			continue
		var tilt := rng.randf_range(-0.04, 0.04)
		_pitchfork(k, Transform3D(Basis(Vector3.BACK, tilt), Vector3(x, P.F2 + 0.14, z + 0.16)), rng, j == 1)


static func _detention(k: Dictionary, rng: RandomNumberGenerator) -> void:
	var at := P.DETENTION
	var wood := K.s(k, "wood")
	K.lathe(wood, [Vector2(0.0, 0.5), Vector2(0.17, 0.5), Vector2(0.18, 0.52), Vector2(0.17, 0.54), Vector2(0.0, 0.54)], Transform3D(Basis(), at), 16, OAK)
	for j in 3:
		var a := TAU * j / 3.0
		K.tube(wood, [at + Vector3(cos(a) * 0.1, 0.5, sin(a) * 0.1), at + Vector3(cos(a) * 0.17, 0.0, sin(a) * 0.17)], 0.018, OAK * 0.9, 6)
	# the dunce's cap, with horns, on the stool
	var cap := Transform3D(Basis(Vector3.BACK, 0.25), at + Vector3(0.02, 0.54, 0))
	K.lathe(K.s(k, "paper"), [Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.0, 0.5)], cap, 16, Color(0.86, 0.82, 0.7))
	for sx: float in [-1.0, 1.0]:
		K.tube(K.s(k, "paint"), [cap * Vector3(sx * 0.08, 0.12, 0), cap * Vector3(sx * 0.15, 0.2, 0), cap * Vector3(sx * 0.14, 0.28, 0)], [0.03, 0.018, 0.001], Color(0.6, 0.08, 0.06), 6)
	K.box(K.s(k, "paint"), cap * Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, 0.15, -0.105)), Vector3(0.06, 0.08, 0.002), Color(0.1, 0.1, 0.1))
	# the lines on a slate by the corner, and the days marked off on the wall in chalk
	_poster(k, wall_xf("right", 3.75, P.F2 + 1.35, 0.016), "lines", 0.5, false)
	var tx := wall_xf("front", 4.9, P.F2 + 1.5, 0.014)
	for g in 4:
		for j in 5:
			var x := g * 0.17 + j * 0.026
			var rot := 0.08 * sin(g * 3.0 + j)
			if j == 4:
				K.card(K.s(k, "chalk"), _at(tx, Vector3(g * 0.17 + 0.05, 0, 0.001), Basis(Vector3.BACK, -0.9)), 0.16, 0.007, CHALK)
			else:
				K.card(K.s(k, "chalk"), _at(tx, Vector3(x, 0, 0.0005 * (j % 2)), Basis(Vector3.BACK, rot)), 0.007, 0.11, CHALK)
	# a broken chair leg left in the corner
	K.tube(K.s(k, "iron"), [Vector3(P.IX - 0.15, P.F2 + 0.02, P.IZ - 0.35), Vector3(P.IX - 0.45, P.F2 + 0.02, P.IZ - 0.2)], 0.011, IRON, 6)
	var _unused := rng


static func _floating_chair(k: Dictionary, rng: RandomNumberGenerator) -> void:
	var xf := Transform3D(Basis(Vector3.UP, 0.8) * Basis(Vector3.BACK, 0.35) * Basis(Vector3.RIGHT, -0.2), P.FLOATING)
	_chair(k, xf, rng, true)
	# the possession: wisps of green glow round it, a ring of embers under it
	for j in 9:
		var a := TAU * j / 9.0
		var p := P.FLOATING + Vector3(cos(a) * 0.32, 0.25 + sin(a * 2.0) * 0.12, sin(a) * 0.32)
		K.ball(K.s(k, "glow"), Transform3D(Basis(), p), Vector3(0.025, 0.05, 0.025), Color(0.4, 1.0, 0.45, 0.3), 3, 5)
	var ring := []
	for j in 13:
		var a := TAU * j / 12.0
		ring.append(Vector3(P.FLOATING.x + cos(a) * 0.3, P.F2 + 0.004, P.FLOATING.z + sin(a) * 0.3))
	K.tube(K.s(k, "glow"), ring, 0.006, Color(0.4, 1.0, 0.45, 0.4), 4, false)


# A paper aeroplane caught mid-flight on a wire from the ceiling, its tail alight.
static func _aeroplane(k: Dictionary, at: Vector3, yaw: float, roll: float, rng: RandomNumberGenerator, wire := true) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, -0.12), at)
	var paper := K.s(k, "paper")
	var c := PAPER * rng.randf_range(0.92, 1.05)
	c.a = 1.0
	var nose := xf * Vector3(0, 0, -0.14)
	var tc := xf * Vector3(0, 0, 0.11)
	var keel := xf * Vector3(0, -0.04, 0.11)
	var up := xf.basis.y
	for sx: float in [-1.0, 1.0]:
		var tip := xf * Vector3(sx * 0.09, 0.014, 0.12)
		K.tri(paper, nose, tip, tc, up, c, Vector2(0, 0), Vector2(1, 0), Vector2(0, 1))
		K.tri(paper, nose, tip, tc, -up, c * 0.92, Vector2(0, 0), Vector2(1, 0), Vector2(0, 1))
	K.tri(paper, nose, tc, keel, xf.basis.x, c * 0.95)
	K.tri(paper, nose, tc, keel, -xf.basis.x, c * 0.95)
	# the burning tail: a charred edge, an ember line, two crossed flames
	for sx: float in [-1.0, 1.0]:
		K.tri(K.s(k, "paint"), xf * Vector3(sx * 0.08, 0.0145, 0.104), xf * Vector3(sx * 0.09, 0.0145, 0.12), xf * Vector3(0, 0.0015, 0.111), up, Color(0.08, 0.05, 0.04))
	K.tube(K.s(k, "glow"), [xf * Vector3(-0.088, 0.014, 0.118), xf * Vector3(0, 0.002, 0.112), xf * Vector3(0.088, 0.014, 0.118)], 0.0025, Color(1.0, 0.45, 0.1, 0.8), 4)
	var fc := xf * Vector3(0, 0.05, 0.12)
	for r: float in [0.0, PI * 0.5]:
		var fx := Transform3D(Basis(Vector3.UP, yaw + r), fc)
		K.card(K.s(k, "flame"), fx, 0.1, 0.13, Color.WHITE, Vector2(0, 0), Vector2(1, 1), true)
	if wire:
		K.tube(K.s(k, "iron"), [xf * Vector3(0, 0.005, -0.01), Vector3(at.x, P.CEIL - 0.003, at.z)], 0.0012, Color(0.5, 0.5, 0.5), 3)


# ---- the stair's handrail, its balusters, and the balustrade round the stairwell upstairs

static func _stair_rail(k: Dictionary) -> void:
	var wood := K.s(k, "wood")
	var iron := K.s(k, "iron")
	var x := P.RAIL_X
	var line := func(z: float) -> float:   # the line of the nosings
		return P.FLOOR + P.RISE + (P.Z0 - z) * P.RISE / P.RUN
	var z0 := P.Z0 - P.RUN * 0.5
	var z1 := P.HOLE_Z0 + 0.06
	# the newel at the foot, the rail, a baluster a tread
	K.bevel_box(wood, Transform3D(Basis(), Vector3(x, line.call(z0) + 0.4, z0)), Vector3(0.1, 1.0, 0.1), 0.012, DARK_OAK)
	K.lathe(wood, [Vector2(0.0, 0.0), Vector2(0.055, 0.0), Vector2(0.06, 0.04), Vector2(0.03, 0.08), Vector2(0.0, 0.1)], Transform3D(Basis(), Vector3(x, line.call(z0) + 0.9, z0)), 10, DARK_OAK)
	var rail := []
	for z: float in [z0, z1]:
		rail.append(Vector3(x, line.call(z) + 0.88, z))
	K.tube(wood, rail, 0.032, DARK_OAK, 8)
	var i := 1
	while i < P.STEPS - 1:
		var z := P.Z0 - P.RUN * (i - 0.5)
		var y0 := P.FLOOR + P.RISE * i
		K.tube(iron, [Vector3(x, y0, z), Vector3(x, line.call(z) + 0.86, z)], 0.011, IRON, 5, false)
		i += 1
	# upstairs: rail posts and a rail along the stairwell's two open sides
	var y := P.F2
	var ux := P.UP_RAIL_X
	var zc := P.HOLE_Z1 + 0.05
	var runs := [[Vector3(ux, y, P.HOLE_Z0 + 0.03), Vector3(ux, y, zc)], [Vector3(ux, y, zc), Vector3(-P.IX + 0.04, y, zc)]]
	for r: Array in runs:
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		K.tube(wood, [a + Vector3(0, 0.95, 0), b + Vector3(0, 0.95, 0)], 0.032, DARK_OAK, 8)
		K.tube(iron, [a + Vector3(0, 0.12, 0), b + Vector3(0, 0.12, 0)], 0.012, IRON, 6)
		var n := int(a.distance_to(b) / 0.15)
		for j in range(1, n):
			var p := a.lerp(b, float(j) / n)
			K.tube(iron, [p + Vector3(0, 0.0, 0), p + Vector3(0, 0.93, 0)], 0.01, IRON, 5, false)
	for p: Vector3 in [Vector3(ux, y, P.HOLE_Z0 + 0.03), Vector3(ux, y, zc)]:
		K.bevel_box(wood, Transform3D(Basis(), p + Vector3(0, 0.5, 0)), Vector3(0.09, 1.0, 0.09), 0.01, DARK_OAK)
