# Inside the demon school (demon_school.gd): the furniture's boxes to bump into (build) and its fine work (dress):
# desks and chairs (iron frames, the backrests strapped to the posts), the teachers' desks, the blackboards, the
# books, the posters, the clock, the lamps; downstairs a cauldron and the coat hooks, upstairs the practice
# angel, the pitchfork rack, the detention corner, a chair possessed and chained to the floor.
# Everything is closed: every rod has its ends, every box its six faces, every lathe its top (look from above).
# Places come from demon_school_plan.gd. What moves (the clock's hands, the apple's worm, the floating chair) is
# moved by the dressing's shader (demon_school_shaders.gd PARTS vertex()), never by a script.
# Dec 9 (Ted's Demon School notes): books bound (boards, round spine, headbands, a set-back leaf block); open books
# with curved pages and handwriting; the clock without its writing, its hands going slowly backwards; a framed
# slate with a chalk drawing; dip pens and a spilt ink pot; the dummy's stitches, pinned paper target and tied
# arms on the cloth; the lamps on real chains, caged; the pitchfork rack's notches; chalk drawn by hand.
extends RefCounted

const P = preload("res://scripts/demon_school_plan.gd")
const K = preload("res://scripts/demon_school_kit.gd")
const GLOBE := Vector3(5.55, 0.74, 2.15)   # (where the globe stands, on the bookcase)
# the extras (paper aeroplanes flying round upstairs, the chalk angel, the defaced bust): another hand's file
const EXTRAS := "res://scripts/demon_school_extras.gd"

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
		[LAMPS[2] - Vector3(0, 0.15, 0), Color(1.0, 0.7, 0.52), 1.5, 7.5], [LAMPS[3] - Vector3(0, 0.15, 0), Color(1.0, 0.7, 0.52), 1.5, 7.5],
		# a sickly green glow under the possessed chair, on its summoning circle
		[Vector3(P.FLOATING.x, P.FLOATING.y - 0.25, P.FLOATING.z), Color(0.45, 1.0, 0.5), 0.9, 2.6]]
const INK := Color(0.1, 0.07, 0.08)
const RED_INK := Color(0.62, 0.08, 0.06)
const PINE := Color(0.78, 0.62, 0.4)

# Papers to read close up and the books' spine titles (Ted, Dec 14: "something similar [to the angel school's
# writing] but for the Demon school"): notes.png, baked by tools/make_demon_school_textures.py (its NOTE_RECTS,
# SPINE_Y and SPINES are these, in pixels of the 2048 picture).
const NOTES := {"lesson": Rect2(0, 0, 512, 704), "detention": Rect2(512, 0, 512, 704), "lines": Rect2(1024, 0, 512, 704),
		"sums": Rect2(1536, 0, 512, 704), "spelling": Rect2(0, 704, 512, 704), "essay": Rect2(512, 704, 512, 704),
		"trip": Rect2(1024, 704, 512, 704), "passed": Rect2(1536, 704, 512, 352)}
const SPINE_Y := 1408
const SPINE_TITLES := 20   # 512 x 128 strips, four a row
const REGISTER := 19       # (the teachers' own book)


# ---------------------------------------------------------------- what you bump into

static func build(b, look: int, HB) -> void:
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
	# the extras' own (the bust's pedestal)
	if ResourceLoader.exists(EXTRAS):
		load(EXTRAS).build(b, look, HB)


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
	_note(k, wall_xf("back", 1.78, 1.56, 0.017), "trip", 0.21)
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
	# (the burning paper aeroplanes on wires are gone: they fly round the room now, in the extras)
	_poster(k, wall_xf("back", -4.6, P.F2 + 1.6, 0.015), "taunt", 0.42)
	_poster(k, wall_xf("back", 3.3, P.F2 + 1.75, 0.015), "scare", 0.6)
	_poster(k, wall_xf("front", -1.8, P.F2 + 1.6, 0.015), "wanted", 0.42)
	_poster(k, wall_xf("left", -0.6, P.F2 + 1.75, 0.015), "school", 0.6)
	_poster(k, wall_xf("front", 1.5, P.F2 + 1.7, 0.015), "hound", 0.6)
	_bin(k, Vector3(4.6, P.F2, 1.4), rng, true)
	_note(k, wall_xf("right", 2.95, P.F2 + 1.62, 0.017), "detention", 0.36)
	_note(k, wall_xf("right", 4.32, P.F2 + 1.36, 0.017), "lines", 0.21)
	# a note passed under the desks, dropped in the aisle
	K.card(K.s(k, "notes"), Transform3D(Basis(Vector3.UP, 0.45) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-0.45, P.F2 + 0.0025, 1.35)), 0.15, 0.103,
			Color.WHITE, _notes_uv(NOTES["passed"].position), _notes_uv(NOTES["passed"].end))
	for l in [2, 3]:
		_lamp(k, LAMPS[l], P.CEIL)
	# ---- the stair's handrail and the balustrade round the stairwell
	_stair_rail(k)
	# ---- the extras, drawn into the same buckets
	if ResourceLoader.exists(EXTRAS):
		load(EXTRAS).dress(k, look)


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
	_inkwell(k, _at(xf, Vector3(hw - 0.12, top, -hd + 0.065)))
	K.box(wood, _at(xf, Vector3(0, top - 0.19, 0.03)), Vector3(P.DESK_W - 0.14, 0.014, P.DESK_D - 0.12), tone * 0.9)
	K.box(wood, _at(xf, Vector3(0, top - 0.17, -hd + 0.045)), Vector3(P.DESK_W - 0.14, 0.24, 0.014), tone * 0.85)
	for sx: float in [-1.0, 1.0]:
		var x := sx * (hw - 0.06)
		var zd := hd - 0.06
		K.tube(iron, [xf * Vector3(x, 0.03, -zd), xf * Vector3(x, top - 0.04, -zd)], 0.014, IRON, 5, false)
		K.tube(iron, [xf * Vector3(x, 0.03, zd), xf * Vector3(x, top - 0.04, zd)], 0.014, IRON, 5, false)
		K.tube(iron, [xf * Vector3(x, 0.022, -zd - 0.05), xf * Vector3(x, 0.022, zd + 0.05)], 0.02, IRON, 5)
		K.tube(iron, [xf * Vector3(x, top - 0.055, -zd), xf * Vector3(x, top - 0.055, zd)], 0.011, IRON, 5, false)
		# a cast S-scroll between the legs
		var sc := []
		for j in 5:
			var t := j / 4.0
			sc.append(xf * Vector3(x, 0.12 + t * (top - 0.3), -zd + t * zd * 2.0 + sin(t * TAU) * 0.06))
		K.tube(iron, sc, 0.008, IRON, 3, false)
	K.tube(iron, [xf * Vector3(-hw + 0.06, 0.13, -hd + 0.06), xf * Vector3(hw - 0.06, 0.13, -hd + 0.06)], 0.011, IRON, 5, false)
	# gum under the top (a lot more of it upstairs)
	var gums := rng.randi_range(3, 5) if upstairs else rng.randi_range(0, 2)
	for g in gums:
		_gum(k, xf * Vector3(rng.randf_range(-hw + 0.1, hw - 0.1), top - 0.04, rng.randf_range(-hd + 0.08, hd - 0.05)), rng, true)
	# the chairs
	for c: Vector3 in P.CHAIR_AT:
		var lean := rng.randf_range(-0.12, 0.12)
		var off := Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.02, 0.06))
		_chair(k, Transform3D(xf.basis * Basis(Vector3.UP, lean), xf * (c + off)), rng, upstairs)
	# what's on the desk
	var what := (n * 3 + rng.randi_range(0, 2)) % 6
	if upstairs:   # (one of each upstairs, so the leaked pen, the apple and the slate are all there to be seen)
		what = [5, 4, 1, 3, 2, 0][n % 6]
	var on := func(x: float, z: float, yaw: float) -> Transform3D:
		return Transform3D(xf.basis * Basis(Vector3.UP, yaw), xf * Vector3(x, top, z))
	# (a closed book lies on its back board: its spine along the desk, toward the pupil)
	var lying := Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3.ZERO)
	match what:
		0: _open_book(k, on.call(-0.3, 0.05, rng.randf_range(-0.2, 0.2)), rng)
		1:
			_book(k, on.call(0.3, 0.02, 0.3) * Transform3D(lying.basis, Vector3(0, 0.017, 0)), 0.034, 0.24, 0.17, BOOKS[rng.randi() % BOOKS.size()], false,
					(n * 7 + (11 if upstairs else 1)) % SPINE_TITLES)
			if upstairs:
				_dip_pen(k, on.call(-0.2, 0.1, 1.2), rng)
			else:
				_pencil(k, on.call(-0.2, 0.1, 1.2), rng)
		2:
			_slate(k, on.call(-0.25, 0.04, 0.15), rng)
			_chalk_stick(k, on.call(0.05, 0.12, 0.6))
		3: _papers(k, on.call(0.2, 0.02, -0.1), rng, 3, "spelling" if upstairs else "essay")
		4:
			_apple(k, on.call(0.3, 0.12, 0.0), rng)
			_open_book(k, on.call(-0.25, 0.04, 0.1), rng)
		5:
			if upstairs:
				# an ink pot knocked over, its ink across the lid, the pen in it (Ted's 18378: a pen that has leaked)
				_spill(k, on.call(0.05, 0.02, rng.randf_range(-0.4, 0.4)), rng)
			else:
				_pencil(k, on.call(0.0, 0.08, 0.3), rng)


# The desk's inkwell, let into the top: a brass collar round a well of ink, its little lid flipped back on its hinge
# (Ted's 18378: the yellow ring was this collar; it is closed in the middle now, ink, not a hole).
static func _inkwell(k: Dictionary, xf: Transform3D) -> void:
	var ink := Color(0.03, 0.025, 0.04)
	K.lathe(K.s(k, "brass"), [Vector2(0.0222, 0.0), Vector2(0.023, 0.0035), Vector2(0.016, 0.0042)], xf, 11, BRASS, [], false)
	K.lathe(K.s(k, "gum"), [Vector2(0.016, 0.0042), Vector2(0.0, 0.0024)], xf, 11, ink, [], false)   # (the brass shader drew its ink as brass)
	var hinge := xf * Transform3D(Basis(), Vector3(0, 0.004, -0.022))
	var lid := hinge * Transform3D(Basis(Vector3.RIGHT, -PI * 0.6), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0.0, 0.021))
	K.lathe(K.s(k, "brass"), [Vector2(0.0, -0.0004), Vector2(0.02, 0.001), Vector2(0.0, 0.0024)], lid, 11, BRASS * 0.9)
	K.tube(K.s(k, "brass"), [hinge * Vector3(-0.006, 0, 0), hinge * Vector3(0.006, 0, 0)], 0.0022, BRASS * 0.8, 4)


static func _chair(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator, upstairs: bool, feet := false) -> void:
	var wood := K.s(k, "wood")
	var iron := K.s(k, "iron")
	var sy := P.SEAT
	var tone := OAK * rng.randf_range(0.85, 1.12)
	tone.a = 1.0
	K.bevel_box(wood, _at(xf, Vector3(0, sy - 0.012, -0.01)), Vector3(0.38, 0.024, 0.36), 0.006, tone)
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.165
		# one bent tube: the front leg, round the corner, back under the seat
		K.tube(iron, [xf * Vector3(x, 0.012, -0.16), xf * Vector3(x, sy - 0.04, -0.155), xf * Vector3(x, sy - 0.034, 0.163)], 0.011, IRON, 4, 1 if feet else false)
		# the back leg running on up into the backrest's post (its foot on the floor, its top capped)
		K.tube(iron, [xf * Vector3(x, 0.012, 0.16), xf * Vector3(x, sy - 0.03, 0.165), xf * Vector3(x, sy + 0.41, 0.205)], 0.011, IRON, 4, true if feet else 2)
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
	K.ball(K.s(k, "gum"), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at - Vector3(0, r.y * 0.6 if under else -r.y * 0.6, 0)), r, c, 2, 5,
			func(d: Vector3) -> float: return 1.0 + 0.25 * sin(d.x * 7.0 + sd) * sin(d.z * 6.0 + sd * 2.0))


# ---- strokes: chalk and ink drawn by hand as ribbons on whatever they're on, and a little hand of letters

# A place on a surface: p (metres, in the surface's own x/y) -> [where, its normal]. A flat one from xf (x right,
# y up, facing xf's +z), lifted off it by `off`.
static func flat_place(xf: Transform3D, off := 0.0006) -> Callable:
	return func(p: Vector2) -> Array:
		return [xf * Vector3(p.x, p.y, off), xf.basis.z.normalized()]


# The same lying face up on xf's floor (its y toward -z: the far side, as you'd read it from +z).
static func up_place(xf: Transform3D, h: float) -> Callable:
	return flat_place(xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, h, 0)), 0.0)


# One stroke: a polyline in the surface's x/y, cut fine enough to follow a curved surface. w: a width, or [start,
# end] tapering. Chalk drawn by hand is the "chalk" bucket with an alpha under 1 (how hard it was pressed).
static func stroke(st: SurfaceTool, place: Callable, pts: Array, w, col: Color, step := 0.01) -> void:
	var fine := []
	for i in pts.size():
		if i > 0:
			var a: Vector2 = pts[i - 1]
			var b: Vector2 = pts[i]
			var n := maxi(1, int(ceil(a.distance_to(b) / step)))
			for j in range(1, n):
				fine.append(a.lerp(b, float(j) / n))
		fine.append(pts[i])
	var ps := []
	var ns := []
	var ws := []
	for i in fine.size():
		var r: Array = place.call(fine[i])
		ps.append(r[0])
		ns.append(r[1])
		var t := float(i) / maxf(1.0, fine.size() - 1.0)
		ws.append(lerpf(float(w[0]), float(w[1]), t) if w is Array else float(w))
	K.strip(st, ps, ns, ws, col)


static func _ring2(c: Vector2, r: Vector2, a0: float, a1: float, n: int) -> Array:
	var out := []
	for j in n + 1:
		var a := lerpf(a0, a1, float(j) / n)
		out.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return out


# Hand-lettered glyphs in a box 0.6 wide, 1 tall (y up): a list of strokes each.
static func glyph(ch: String) -> Array:
	match ch:
		"0": return [_ring2(Vector2(0.3, 0.5), Vector2(0.26, 0.5), PI * 0.5, PI * 2.5, 14)]
		"1": return [[Vector2(0.12, 0.78), Vector2(0.34, 1.0), Vector2(0.34, 0.0)]]
		"2": return [[Vector2(0.04, 0.78), Vector2(0.16, 0.97), Vector2(0.36, 1.0), Vector2(0.54, 0.86), Vector2(0.52, 0.62), Vector2(0.04, 0.0), Vector2(0.6, 0.02)]]
		"3": return [[Vector2(0.06, 0.9), Vector2(0.28, 1.0), Vector2(0.5, 0.94), Vector2(0.54, 0.74), Vector2(0.28, 0.55), Vector2(0.52, 0.44), Vector2(0.56, 0.18), Vector2(0.34, 0.0), Vector2(0.04, 0.08)]]
		"4": return [[Vector2(0.44, 0.0), Vector2(0.44, 1.0), Vector2(0.02, 0.3), Vector2(0.6, 0.3)]]
		"5": return [[Vector2(0.54, 1.0), Vector2(0.1, 1.0), Vector2(0.06, 0.56), Vector2(0.34, 0.62), Vector2(0.54, 0.44), Vector2(0.54, 0.16), Vector2(0.34, 0.0), Vector2(0.04, 0.1)]]
		"6": return [[Vector2(0.5, 0.96), Vector2(0.3, 1.0), Vector2(0.1, 0.8), Vector2(0.04, 0.4), Vector2(0.1, 0.1), Vector2(0.3, 0.0), Vector2(0.5, 0.1),
				Vector2(0.56, 0.34), Vector2(0.42, 0.54), Vector2(0.2, 0.55), Vector2(0.06, 0.38)]]
		"7": return [[Vector2(0.02, 1.0), Vector2(0.6, 1.0), Vector2(0.2, 0.0)]]
		"8": return [_ring2(Vector2(0.3, 0.76), Vector2(0.21, 0.24), -PI * 0.5, PI * 1.5, 10), _ring2(Vector2(0.3, 0.27), Vector2(0.27, 0.27), PI * 0.5, PI * 2.5, 12)]
		"9": return [[Vector2(0.54, 0.62), Vector2(0.32, 0.46), Vector2(0.1, 0.54), Vector2(0.07, 0.8), Vector2(0.3, 1.0), Vector2(0.52, 0.9), Vector2(0.56, 0.6),
				Vector2(0.46, 0.2), Vector2(0.24, 0.0)]]
		"B": return [[Vector2(0.06, 0.0), Vector2(0.06, 1.0), Vector2(0.4, 1.0), Vector2(0.52, 0.86), Vector2(0.46, 0.6), Vector2(0.06, 0.53)],
				[Vector2(0.06, 0.53), Vector2(0.44, 0.5), Vector2(0.56, 0.3), Vector2(0.5, 0.08), Vector2(0.34, 0.0), Vector2(0.06, 0.0)]]
		"C": return [[Vector2(0.56, 0.86), Vector2(0.36, 1.0), Vector2(0.14, 0.9), Vector2(0.04, 0.5), Vector2(0.14, 0.1), Vector2(0.36, 0.0), Vector2(0.56, 0.14)]]
		"D": return [[Vector2(0.06, 0.0), Vector2(0.06, 1.0), Vector2(0.3, 1.0), Vector2(0.54, 0.78), Vector2(0.56, 0.24), Vector2(0.3, 0.0), Vector2(0.06, 0.0)]]
		"E": return [[Vector2(0.54, 1.0), Vector2(0.06, 1.0), Vector2(0.06, 0.0), Vector2(0.56, 0.0)], [Vector2(0.06, 0.52), Vector2(0.42, 0.52)]]
		"F": return [[Vector2(0.56, 1.0), Vector2(0.06, 1.0), Vector2(0.06, 0.0)], [Vector2(0.06, 0.52), Vector2(0.42, 0.52)]]
		"N": return [[Vector2(0.06, 0.0), Vector2(0.06, 1.0), Vector2(0.54, 0.0), Vector2(0.54, 1.0)]]
		"O": return [_ring2(Vector2(0.3, 0.5), Vector2(0.28, 0.5), PI * 0.5, PI * 2.5, 14)]
		"U": return [[Vector2(0.06, 1.0), Vector2(0.06, 0.26), Vector2(0.3, 0.0), Vector2(0.54, 0.26), Vector2(0.54, 1.0)]]
		"!": return [[Vector2(0.3, 1.0), Vector2(0.3, 0.3)], [Vector2(0.3, 0.1), Vector2(0.3, 0.0)]]
		"-": return [[Vector2(0.1, 0.5), Vector2(0.5, 0.5)]]
	return []


# Words in that hand: `at` the left of the baseline, size the letters' height; each letter tilted and lifted a
# little (by `seed`), as a hand does.
static func write(st: SurfaceTool, place: Callable, text: String, at: Vector2, size: float, w: float, col: Color, sd := 1) -> void:
	var x := at.x
	for i in text.length():
		var ch := text[i]
		var h := float(absi(hash(sd * 31 + i)) % 1000) / 1000.0
		var lift := (h - 0.5) * size * 0.1
		var tilt := (h - 0.5) * 0.16
		for s: Array in glyph(ch):
			var pts := []
			for p: Vector2 in s:
				var q := (p - Vector2(0.3, 0.0)).rotated(tilt) + Vector2(0.3, 0.0)
				pts.append(Vector2(x, at.y + lift) + q * size)
			stroke(st, place, pts, w, col, size * 0.45)
		x += size * (0.62 if ch != " " else 0.45) + size * 0.16


static func text_width(text: String, size: float) -> float:
	return text.length() * size * 0.78 - size * 0.16


# Lines of handwriting: words as short strokes with gaps, left to right from x0 to x1, lines down from y0 by dy.
static func scribble(st: SurfaceTool, place: Callable, x0: float, x1: float, y0: float, dy: float, lines: int, rng: RandomNumberGenerator, col: Color, w := 0.0022) -> void:
	for ln in lines:
		var y := y0 - ln * dy
		var x := x0 + (rng.randf_range(0.0, 0.02) if ln == 0 or rng.randf() < 0.15 else 0.0)
		var end := x1 - (rng.randf_range(0.0, (x1 - x0) * 0.6) if ln == lines - 1 else rng.randf_range(0.0, 0.012))
		while x < end - 0.006:
			var wl := minf(rng.randf_range(0.007, 0.03), end - x)
			var mid := Vector2(x + wl * 0.5, y + rng.randf_range(-0.0012, 0.0012))
			stroke(st, place, [Vector2(x, y + rng.randf_range(-0.001, 0.001)), mid, Vector2(x + wl, y + rng.randf_range(-0.001, 0.001))], w, col, 0.02)
			x += wl + rng.randf_range(0.004, 0.007)


# A doodle in a margin: kind 0 a grinning horned face, 1 a pitchfork, 2 a horned heart, 3 a little devil's tail.
static func doodle(st: SurfaceTool, place: Callable, c: Vector2, s: float, kind: int, col: Color, w := 0.0022) -> void:
	match kind:
		0:
			stroke(st, place, _ring2(c, Vector2(s, s * 0.95), 0.0, TAU, 14), w, col, s * 0.3)
			for sx: float in [-1.0, 1.0]:
				stroke(st, place, [c + Vector2(sx * s * 0.55, s * 0.78), c + Vector2(sx * s * 0.95, s * 1.55), c + Vector2(sx * s * 0.75, s * 0.9)], w, col)
				stroke(st, place, [c + Vector2(sx * s * 0.55, s * 0.42), c + Vector2(sx * s * 0.2, s * 0.24)], w * 1.3, col)
			stroke(st, place, _ring2(c + Vector2(0, -s * 0.05), Vector2(s * 0.6, s * 0.45), PI * 1.15, PI * 1.85, 8), w, col, s * 0.3)
			stroke(st, place, [c + Vector2(-s * 0.3, -s * 0.38), c + Vector2(-s * 0.2, -s * 0.26), c + Vector2(-s * 0.1, -s * 0.44)], w, col)
		1:
			stroke(st, place, [c + Vector2(0, -s * 1.5), c + Vector2(0, s * 0.5)], w, col)
			stroke(st, place, [c + Vector2(-s * 0.45, s * 1.3), c + Vector2(-s * 0.45, s * 0.6), c + Vector2(-s * 0.3, s * 0.45), c + Vector2(s * 0.3, s * 0.45),
					c + Vector2(s * 0.45, s * 0.6), c + Vector2(s * 0.45, s * 1.3)], w, col)
			stroke(st, place, [c + Vector2(0, s * 0.45), c + Vector2(0, s * 1.4)], w, col)
		2:
			stroke(st, place, [c + Vector2(0, -s), c + Vector2(-s * 0.9, s * 0.05), c + Vector2(-s * 0.75, s * 0.6), c + Vector2(-s * 0.3, s * 0.7), c + Vector2(0, s * 0.35),
					c + Vector2(s * 0.3, s * 0.7), c + Vector2(s * 0.75, s * 0.6), c + Vector2(s * 0.9, s * 0.05), c + Vector2(0, -s)], w, col)
			for sx: float in [-1.0, 1.0]:
				stroke(st, place, [c + Vector2(sx * s * 0.45, s * 0.66), c + Vector2(sx * s * 0.7, s * 1.2), c + Vector2(sx * s * 0.5, s * 0.85)], w, col)
		3:
			stroke(st, place, [c + Vector2(-s * 1.2, -s * 0.3), c + Vector2(-s * 0.6, s * 0.3), c + Vector2(0, -s * 0.2), c + Vector2(s * 0.6, s * 0.3)], w, col)
			stroke(st, place, [c + Vector2(s * 0.45, s * 0.1), c + Vector2(s * 0.95, s * 0.5), c + Vector2(s * 0.6, s * 0.6), c + Vector2(s * 0.45, s * 0.1)], w, col)


# ---- books, paper, the things on desks

# A closed book, bound: xf's x across the leaves (thickness t), y up the spine (height h), z its depth (spine at
# +z). Two boards a hair proud of the leaves all round (the squares), a round spine from board to board with raised
# bands, headbands peeking over the leaves at its head and foot, the leaf block set back between the boards.
# title: which of notes.png's spine titles it has (-1: none; only books thick enough to carry one: _book_title()).
static func _book(k: Dictionary, xf: Transform3D, t: float, h: float, d: float, col: Color, lite := false, title := -1) -> void:
	var cloth := K.s(k, "cloth")
	var bt := clampf(t * 0.1, 0.0022, 0.0035)
	var sr := t * 0.5
	var zb := d * 0.5 - sr * 0.7
	for sx: float in [-1.0, 1.0]:
		if lite:   # (on a shelf, between others: the covers' faces only)
			K.card(cloth, _at(xf, Vector3(sx * t * 0.5, 0, (zb - d * 0.5) * 0.5), Basis(Vector3.UP, sx * PI * 0.5)), zb + d * 0.5, h, col)
		else:
			K.box(cloth, _at(xf, Vector3(sx * (t * 0.5 - bt * 0.5), 0, (zb - d * 0.5) * 0.5)), Vector3(bt, h, zb + d * 0.5), col)
	# the spine: a round from board to board (its flat side inside the book)
	var segs := 3 if lite else 4
	var semi := PackedVector2Array()
	for j in segs + 1:
		var a := PI * j / segs
		semi.append(Vector2(-cos(a) * sr, -sin(a) * sr * 0.7))
	var sp := xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, zb))
	if title >= 0:
		_spine_title(k, semi, h, sp, col * 0.9, title)
	else:
		K.prism(cloth, semi, h, sp, col * 0.9)
	# raised bands across it (gilt on some books)
	var gilt := int(absf(col.r * 1000.0 + t * 7000.0)) % 3 == 0
	var band := PackedVector2Array()
	for j in segs + 1:
		var a := PI * j / segs
		band.append(Vector2(-cos(a) * (sr + 0.0012), -sin(a) * (sr * 0.7 + 0.0012)))
	for by: float in ([] if title >= 0 else ([-0.22, 0.22] if h > 0.2 and not lite else ([0.0] if gilt or not lite else []))):
		K.prism(K.s(k, "brass") if gilt else cloth, band, 0.005, sp * Transform3D(Basis(), Vector3(0, 0, by * h)), BRASS if gilt else col * 0.75)
	# the leaves, between the boards, their back in the spine
	var z0 := -d * 0.5 + 0.003
	K.pages(K.s(k, "pages"), _at(xf, Vector3(0, 0, (z0 + zb) * 0.5)), Vector3(t - 0.002 if lite else t - bt * 2.0 - 0.0008, h - (0.003 if lite else 0.006), zb - z0), PAPER, true)
	# headbands, red and gold, at the head and foot of the spine
	if lite:   # (on a shelf: only the spine and the edges show)
		return
	var hb := Color(0.6, 0.12, 0.08) if gilt else Color(0.75, 0.6, 0.25)
	for sy: float in [-1.0, 1.0]:
		K.tube(K.s(k, "paint"), [xf * Vector3(-(t * 0.5 - bt), sy * (h * 0.5 - 0.0034), zb - 0.0006), xf * Vector3(t * 0.5 - bt, sy * (h * 0.5 - 0.0034), zb - 0.0006)], 0.0019, hb, 4, false)


# A book's spine with its title: the round's caps at head and foot in its cloth (as K.prism draws them), the round
# itself in the "spines" bucket with the title strip's UV on it: along the spine from head to foot, across it from
# the reader's right to left (a title runs down a spine, its letters' tops to the right). The flat side inside the
# book isn't drawn (nobody sees it).
static func _spine_title(k: Dictionary, semi: PackedVector2Array, h: float, sp: Transform3D, col: Color, title: int) -> void:
	var cloth := K.s(k, "cloth")
	var st := K.s(k, "spines")
	var hz := h * 0.5
	var fz := (sp.basis * Vector3.BACK).normalized()
	var n := semi.size()
	for j in range(1, n - 1):
		for sz: float in [-1.0, 1.0]:
			var a := semi[0]
			var b := semi[j]
			var c := semi[j + 1]
			K.tri(cloth, sp * Vector3(a.x, a.y, sz * hz), sp * Vector3(b.x, b.y, sz * hz), sp * Vector3(c.x, c.y, sz * hz), fz * sz, col, a, b, c)
	var cell := Vector2((title % 4) * 512, SPINE_Y + int(title / 4.0) * 128) + Vector2(2, 2)
	var size := Vector2(508, 124)
	var cen := Vector2.ZERO
	for p in semi:
		cen += p
	cen /= n
	for j in n - 1:
		var a := semi[j]
		var b := semi[j + 1]
		var e := b - a
		var o2 := Vector2(e.y, -e.x)
		if o2.dot((a + b) * 0.5 - cen) < 0.0:
			o2 = -o2
		var on := (sp.basis * Vector3(o2.x, o2.y, 0)).normalized()
		var va := 1.0 - float(j) / (n - 1)
		var vb := 1.0 - float(j + 1) / (n - 1)
		K.quad(st, sp * Vector3(a.x, a.y, hz), sp * Vector3(b.x, b.y, hz), sp * Vector3(b.x, b.y, -hz), sp * Vector3(a.x, a.y, -hz), on, col,
				_notes_uv(cell + size * Vector2(0, va)), _notes_uv(cell + size * Vector2(0, vb)), _notes_uv(cell + size * Vector2(1, vb)), _notes_uv(cell + size * Vector2(1, va)))


# A paper from notes.png on a wall (xf from wall_xf, clear of the plaster as the posters are), w wide, pinned at its top corners.
static func _note(k: Dictionary, xf: Transform3D, name: String, w: float, pins := true) -> void:
	var r: Rect2 = NOTES[name]
	var h := w * r.size.y / r.size.x
	var pxf := Transform3D(xf.basis * Basis(Vector3.BACK, (hash(name) % 7 - 3) * 0.01), xf.origin)
	K.card(K.s(k, "notes"), pxf, w, h, Color.WHITE, _notes_uv(r.position), _notes_uv(r.end))
	if pins:
		for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1)]:
			var at := pxf * Vector3(c.x * (w * 0.5 - 0.015), c.y * (h * 0.5 - 0.015), 0.0)
			K.ball(K.s(k, "paint"), Transform3D(pxf.basis, at + pxf.basis.z * 0.003), Vector3(0.006, 0.006, 0.0035), Color(0.75, 0.1, 0.08), 2, 6)


static func _notes_uv(px: Vector2) -> Vector2:
	return px / 2048.0


# An open book lying on xf's floor, its spine along xf's z (the reader at +z): two boards and the spine's round
# under the gutter, each half's leaves curving up out of the gutter and easing down to the fore-edge (paper on top,
# the leaves' edges at the head, tail and fore-edge), handwriting on both pages, now and then a doodle in a margin,
# headbands at the gutter's ends and a ribbon marker hanging out.
static func _open_book(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator) -> void:
	var col: Color = BOOKS[rng.randi() % BOOKS.size()]
	var cloth := K.s(k, "cloth")
	var paper := K.s(k, "paper")
	var pages := K.s(k, "pages")
	var L := 0.232
	var wp := 0.152
	var th := rng.randf_range(0.006, 0.012)
	for sx: float in [-1.0, 1.0]:
		K.box(cloth, _at(xf, Vector3(sx * (wp * 0.5 + 0.0045), 0.0015, 0)), Vector3(wp + 0.007, 0.003, L + 0.008), col, 1.0, 0 if sx > 0.0 else 1)   # (the side in the spine isn't drawn)
	K.tube(cloth, [xf * Vector3(0, 0.0012, -L * 0.5 - 0.004), xf * Vector3(0, 0.0012, L * 0.5 + 0.004)], 0.004, col * 0.85, 8)
	var lz := L * 0.5 - 0.004
	var surf := func(x: float) -> float:   # the page's top, x out from the gutter
		var u := clampf(x / wp, 0.0, 1.0)
		var rise := sin(clampf(u / 0.22, 0.0, 1.0) * PI * 0.5)
		return 0.0055 + (th + 0.0025) * rise * (1.0 - 0.25 * u * u)
	var xs := [0.0, 0.006, 0.014, 0.024, 0.036, 0.055, 0.08, 0.105, 0.13, wp]
	for sx: float in [-1.0, 1.0]:
		var top := []
		var nrm := []
		for x: float in xs:
			top.append(Vector3(sx * x, surf.call(x), 0))
			var dydx: float = (surf.call(x + 0.001) - surf.call(x - 0.001)) / 0.002
			nrm.append((xf.basis * Vector3(-sx * dydx, 1.0, 0)).normalized())
		# the page's face
		for i in xs.size() - 1:
			var a: Vector3 = top[i]
			var b: Vector3 = top[i + 1]
			K.tri_n(paper, xf * (a + Vector3(0, 0, -lz)), xf * (b + Vector3(0, 0, -lz)), xf * (b + Vector3(0, 0, lz)), nrm[i], nrm[i + 1], nrm[i + 1], PAPER,
					Vector2(a.x, -lz), Vector2(b.x, -lz), Vector2(b.x, lz))
			K.tri_n(paper, xf * (a + Vector3(0, 0, -lz)), xf * (b + Vector3(0, 0, lz)), xf * (a + Vector3(0, 0, lz)), nrm[i], nrm[i + 1], nrm[i], PAPER,
					Vector2(a.x, -lz), Vector2(b.x, lz), Vector2(a.x, lz))
		# the leaves' edges: head and tail (a section of the block), and the fore-edge
		var sec := PackedVector2Array()
		sec.append(Vector2(0.0, 0.003))
		for p: Vector3 in top:
			sec.append(Vector2(absf(p.x), p.y))
		sec.append(Vector2(wp, 0.003))
		var idx := Geometry2D.triangulate_polygon(sec)
		for sz: float in [-1.0, 1.0]:
			for j in range(0, idx.size(), 3):
				var q := []
				for e in 3:
					var s2 := sec[idx[j + e]]
					q.append(Vector3(sx * s2.x, s2.y, sz * lz))
				K.tri(pages, xf * q[0], xf * q[1], xf * q[2], xf.basis * Vector3(0, 0, sz), PAPER, Vector2(0, q[0].y), Vector2(0, q[1].y), Vector2(0, q[2].y))
		var fy: float = surf.call(wp)
		K.quad(pages, xf * Vector3(sx * wp, 0.003, -lz), xf * Vector3(sx * wp, 0.003, lz), xf * Vector3(sx * wp, fy, lz), xf * Vector3(sx * wp, fy, -lz), xf.basis * Vector3(sx, 0, 0), PAPER,
				Vector2(0, 0.003), Vector2(0, 0.003), Vector2(0, fy), Vector2(0, fy))
		# ...and its underside on the board (the two halves meet at the gutter: one closed block)
		K.quad(pages, xf * Vector3(0, 0.003, -lz), xf * Vector3(sx * wp, 0.003, -lz), xf * Vector3(sx * wp, 0.003, lz), xf * Vector3(0, 0.003, lz), -xf.basis.y, PAPER,
				Vector2(0, 0.003), Vector2(0, 0.003), Vector2(0, 0.003), Vector2(0, 0.003))
		# handwriting along the page (lines across it, top of the page at -z), a doodle now and then
		var on_page := func(p: Vector2) -> Array:
			var x := absf(p.x)
			var dydx: float = (surf.call(x + 0.001) - surf.call(x - 0.001)) / 0.002
			return [xf * Vector3(p.x, surf.call(x) + 0.0005, -p.y), (xf.basis * Vector3(-signf(p.x) * dydx, 1.0, 0)).normalized()]
		var ink := K.s(k, "paint")
		var lines := rng.randi_range(5, 8)
		var x0 := 0.022 if sx > 0.0 else -wp + 0.014
		var x1 := wp - 0.014 if sx > 0.0 else -0.022
		var dood := rng.randf() < 0.45
		scribble(ink, on_page, x0, x1, lz - 0.026, 0.024, lines if not dood else mini(lines, 5), rng, INK)
		if dood:
			doodle(ink, on_page, Vector2((x0 + x1) * 0.5 + rng.randf_range(-0.02, 0.02), -lz + 0.055), 0.022, rng.randi() % 4, RED_INK if rng.randf() < 0.5 else INK)
	# headbands at the gutter's ends, and a ribbon marker out of the tail
	var hb := Color(0.6, 0.12, 0.08)
	for sz: float in [-1.0, 1.0]:
		K.tube(K.s(k, "paint"), [xf * Vector3(-0.007, 0.0058, sz * (lz + 0.001)), xf * Vector3(0.007, 0.0058, sz * (lz + 0.001))], 0.0022, hb, 5)
	var rx := 0.006 + rng.randf() * 0.01
	var rib := [Vector3(rx * 0.3, surf.call(rx * 0.3) + 0.0007, -lz + 0.03), Vector3(rx, surf.call(rx) + 0.0007, lz), Vector3(rx + 0.002, 0.0045, lz + 0.006),
			Vector3(rx + 0.004, 0.0035, lz + 0.03), Vector3(rx + 0.003, 0.0035, lz + 0.045)]
	var rp := []
	var rn := []
	for p: Vector3 in rib:
		rp.append(xf * p)
		rn.append(xf.basis.y)
	rn[2] = (xf.basis * Vector3(0, 1, 0.6)).normalized()
	K.strip(K.s(k, "cloth"), rp, rn, 0.006, Color(0.55, 0.06, 0.05))


# A pencil lying on the desk: painted hexagonal body, sharpened (bare wood cone, graphite point), a brass ferrule
# and a pink rubber worn down at the other end.
static func _pencil(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator) -> void:
	var c := [Color(0.85, 0.65, 0.12), Color(0.15, 0.15, 0.15), Color(0.7, 0.12, 0.08)][rng.randi() % 3] as Color
	var r := 0.0042
	var y := r * 0.87
	K.tube(K.s(k, "paint"), [xf * Vector3(-0.07, y, 0), xf * Vector3(0.05, y, 0)], r, c, 6, false)
	K.tube(K.s(k, "wood"), [xf * Vector3(0.05, y, 0), xf * Vector3(0.068, y, 0)], [r, 0.0013], Color(0.82, 0.66, 0.45), 6, 1)
	K.tube(K.s(k, "paint"), [xf * Vector3(0.068, y, 0), xf * Vector3(0.0745, y, 0)], [0.0013, 0.0002], Color(0.12, 0.12, 0.13), 6, false)
	K.tube(K.s(k, "brass"), [xf * Vector3(-0.082, y, 0), xf * Vector3(-0.068, y, 0)], 0.0045, BRASS, 8)
	K.tube(K.s(k, "paint"), [xf * Vector3(-0.091, y, 0), xf * Vector3(-0.0815, y, 0)], 0.004, Color(0.85, 0.45, 0.42), 8)


# A dip pen lying on the desk: a tapered black holder, a brass ferrule, a steel nib.
static func _dip_pen(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator, lift := 0.0, red := false) -> void:
	var y := 0.0045
	var holder := Color(0.08, 0.06, 0.06) if rng.randf() < 0.6 and not red else Color(0.55, 0.08, 0.06)
	K.tube(K.s(k, "paint"), [xf * Vector3(-0.095, 0.0034, 0), xf * Vector3(-0.02, y, 0), xf * Vector3(0.04, y + lift * 0.5, 0)], [0.0032, 0.0045, 0.0038], holder, 8)
	K.tube(K.s(k, "brass"), [xf * Vector3(0.039, y + lift * 0.5, 0), xf * Vector3(0.054, y + lift * 0.6, 0)], [0.0042, 0.0034], BRASS, 8)
	var nib := PackedVector2Array([Vector2(0.0, -0.0033), Vector2(0.012, -0.0028), Vector2(0.024, 0.0), Vector2(0.012, 0.0028), Vector2(0.0, 0.0033)])
	K.prism(K.s(k, "iron"), nib, 0.0007, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.BACK, 0.0), Vector3(0.052, y + lift * 0.6 - 0.002, 0)), Color(0.55, 0.55, 0.58))


# An ink pot knocked over on its side, its ink run out across the desk in a glossy pool, the pen dropped in it.
static func _spill(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator) -> void:
	var r := 0.024
	var pot := xf * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(-0.06, r, 0))   # (its mouth toward +x)
	var ink := Color(0.02, 0.025, 0.06)
	K.lathe(K.s(k, "gum"), [Vector2(0.0, 0.0), Vector2(r - 0.002, 0.0), Vector2(r, 0.004), Vector2(r, 0.03), Vector2(0.013, 0.038), Vector2(0.0095, 0.04),
			Vector2(0.0095, 0.048), Vector2(0.007, 0.048), Vector2(0.007, 0.043), Vector2(0.0, 0.043)], pot, 16, Color(0.08, 0.14, 0.12),
			[Color(0.08, 0.14, 0.12), Color(0.08, 0.14, 0.12), Color(0.08, 0.14, 0.12), Color(0.08, 0.14, 0.12), Color(0.08, 0.14, 0.12), Color(0.08, 0.14, 0.12), Color(0.08, 0.14, 0.12), ink, ink])
	# the pool: out of the mouth and spreading, a run toward the desk's front
	var pool := PackedVector2Array()
	for j in 16:
		var a := TAU * j / 16.0
		var rr := 0.045 + 0.012 * sin(a * 3.0 + 1.0) + rng.randf_range(-0.006, 0.006)
		pool.append(Vector2(cos(a) * rr * 1.4, sin(a) * rr))
	var flat_up := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
	K.flat(K.s(k, "gum"), xf * Transform3D(Basis(), Vector3(0.03, 0.0007, 0)) * flat_up, pool, ink)
	K.flat(K.s(k, "gum"), xf * Transform3D(Basis(), Vector3(-0.02, 0.0007, 0)) * flat_up, K.blob(rng, Vector2(0.03, 0.016), 10, 0.2), ink)
	for j in 3:
		var d := K.blob(rng, Vector2(0.006, 0.005), 7, 0.2)
		K.flat(K.s(k, "gum"), xf * Transform3D(Basis(), Vector3(0.095 + j * 0.016, 0.0007, rng.randf_range(-0.02, 0.02))) * flat_up, d, ink)
	_dip_pen(k, xf * Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.0, 0.0, 0.055)), rng, 0.0, true)


static func _chalk_stick(k: Dictionary, xf: Transform3D) -> void:
	K.tube(K.s(k, "chalk"), [xf * Vector3(-0.035, 0.0056, 0), xf * Vector3(0.035, 0.0056, 0)], 0.0055, CHALK, 8)


# Loose papers: n sheets, the top one written on (now and then a doodle in its margin, or a grade in red).
# sheet: the top one is a paper from notes.png to read (its scribble still drawn, into nothing: the same randoms).
static func _papers(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator, n: int, sheet := "") -> void:
	var pxf := xf
	for j in n:
		pxf = xf * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.25, 0.25)), Vector3(rng.randf_range(-0.03, 0.03), 0.0006 + j * 0.0014, rng.randf_range(-0.02, 0.02)))
		K.box(K.s(k, "paper"), pxf, Vector3(0.21, 0.0008, 0.29), PAPER * rng.randf_range(0.9, 1.05))
	var on := up_place(pxf, 0.0009)
	var ink := K.s(k, "paint") if sheet == "" else K.begin()
	if sheet != "":
		var r: Rect2 = NOTES[sheet]
		K.card(K.s(k, "notes"), pxf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.0008, 0)), 0.208, 0.288, Color.WHITE,
				_notes_uv(r.position), _notes_uv(r.end))
	var dood := rng.randi() % 4
	scribble(ink, on, -0.08, 0.085, 0.115, 0.024, 7 if dood < 2 else 9, rng, INK)
	if dood == 0:
		doodle(ink, on, Vector2(0.045, -0.1), 0.022, rng.randi() % 4, RED_INK)
	elif dood == 1:
		write(ink, on, "F-", Vector2(0.03, -0.12), 0.035, 0.003, RED_INK, rng.randi())
		stroke(ink, on, _ring2(Vector2(0.055, -0.1), Vector2(0.045, 0.032), 0.3, TAU + 0.6, 14), 0.0025, RED_INK)


# A school slate on the desk: a pale pine frame proud of the slate, a chalk drawing on it (a grinning devil, "BOO").
static func _slate(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator) -> void:
	var wood := K.s(k, "wood")
	var w := 0.3
	var d := 0.22
	var fw := 0.022
	var fh := 0.013
	for sx: float in [-1.0, 1.0]:
		K.bevel_box(wood, _at(xf, Vector3(sx * (w * 0.5 - fw * 0.5), fh * 0.5 + 0.0005, 0)), Vector3(fw, fh, d), 0.003, PINE)
	for sz: float in [-1.0, 1.0]:
		K.bevel_box(wood, _at(xf, Vector3(0, fh * 0.5 + 0.0002, sz * (d * 0.5 - fw * 0.5))), Vector3(w - fw * 2.0 - 0.0012, fh - 0.0012, fw), 0.003, PINE * 0.92)
	K.box(K.s(k, "paint"), _at(xf, Vector3(0, 0.004, 0)), Vector3(w - fw * 2.0 + 0.004, 0.006, d - fw * 2.0 + 0.004), SLATE)
	var on := up_place(xf, 0.0072)
	var chalk := K.s(k, "chalk")
	var c := CHALK
	c.a = 0.85
	doodle(chalk, on, Vector2(-0.055, 0.005), 0.038, 0, c, 0.0045)
	write(chalk, on, "BOO", Vector2(0.01, 0.01), 0.034, 0.004, c, 7 + rng.randi() % 5)
	stroke(chalk, on, [Vector2(0.012, -0.012), Vector2(0.06, -0.016), Vector2(0.1, -0.011)], 0.0035, c)


# A rotten apple, brown and a little slumped, a bite gone (the flesh gone brown), a stalk and a dead leaf, and a
# worm out of a hole in its side that wiggles now and then (the shader: mode 11, UV.x over 500).
static func _apple(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator) -> void:
	var r := Vector3(0.042, 0.038, 0.042)
	var c := _at(xf, Vector3(0, 0.036, 0))
	var bite := Vector3(0.85, 0.32, -0.3).normalized()
	var hole := Vector3(-0.35, 0.2, 0.92).normalized()
	var shape := func(d: Vector3) -> float:
		var s := 1.0 - 0.18 * smoothstep(0.72, 1.0, d.y) - 0.1 * smoothstep(0.75, 1.0, -d.y) + 0.025 * sin(atan2(d.z, d.x) * 5.0) * (1.0 - absf(d.y))
		var b := d.dot(bite)
		if b > 0.74:
			s = minf(s, 0.74 / b - (b - 0.74) * 0.25)
		return s
	var tint := func(d: Vector3) -> Color:
		var b := d.dot(bite)
		if b > 0.72:   # (the bite: pale flesh gone brown at its edge)
			return Color(0.88, 0.8, 0.55).lerp(Color(0.6, 0.4, 0.18), smoothstep(0.86, 0.74, b))
		# red, streaked toward yellow round the top, a soft brown bruise or two
		var streak := 0.5 + 0.5 * sin(atan2(d.z, d.x) * 9.0 + d.y * 3.0)
		var base := Color(0.62, 0.07, 0.05).lerp(Color(0.78, 0.42, 0.1), streak * 0.35 * smoothstep(-0.2, 0.9, d.y))
		var spot := maxf(d.dot(Vector3(-0.5, -0.3, -0.8).normalized()), d.dot(Vector3(0.2, -0.6, 0.77).normalized()) * 0.97)
		return base.lerp(Color(0.3, 0.13, 0.05), smoothstep(0.82, 0.92, spot))
	K.ball(K.s(k, "paint"), c, r, Color(0.62, 0.07, 0.05), 9, 14, shape, tint)
	K.tube(K.s(k, "wood"), [c * Vector3(0, 0.027, 0), c * Vector3(0.003, 0.042, 0.001), c * Vector3(0.009, 0.05, 0.003)], [0.0024, 0.002, 0.0016], Color(0.22, 0.15, 0.08), 5)
	var leaf := PackedVector2Array([Vector2(0, 0), Vector2(0.008, 0.006), Vector2(0.018, 0.007), Vector2(0.03, 0.0), Vector2(0.018, -0.006), Vector2(0.008, -0.005)])
	K.prism(K.s(k, "paint"), leaf, 0.0008, c * Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.FORWARD, -0.35), Vector3(0.004, 0.044, 0.001)), Color(0.32, 0.3, 0.1), Color(0.25, 0.2, 0.08))
	# the worm's hole, dark, and the worm: segmented, out of the hole and curling up to look round
	var sk: float = shape.call(hole)
	var hp := Vector3(hole.x * r.x, hole.y * r.y, hole.z * r.z) * sk
	var hn := Vector3(hole.x / r.x, hole.y / r.y, hole.z / r.z).normalized()
	K.disc(K.s(k, "paint"), K.facing(c * (hp + hn * 0.0005), c.basis * hn), 0.0065, 10, Color(0.08, 0.04, 0.02))
	var side := hn.cross(Vector3.UP).normalized()
	var path := [hp - hn * 0.006, hp + hn * 0.004, hp + hn * 0.011 + Vector3.UP * 0.006, hp + hn * 0.013 + Vector3.UP * 0.016 + side * 0.003,
			hp + hn * 0.01 + Vector3.UP * 0.024 + side * 0.008]
	var fine := []
	for i in path.size() - 1:
		for j in 3:
			fine.append((path[i] as Vector3).lerp(path[i + 1], j / 3.0))
	fine.append(path[path.size() - 1])
	var radii := []
	var length := 0.0
	for i in fine.size():
		var t := float(i) / (fine.size() - 1)
		radii.append(lerpf(0.0042, 0.0033, t) * (1.0 + 0.13 * sin(i * 2.4)))
		if i > 0:
			length += (fine[i] as Vector3).distance_to(fine[i - 1])
	var world := []
	for p: Vector3 in fine:
		world.append(c * p)
	var wd: Vector3 = (world[world.size() - 1] - world[1]).normalized()
	var ws := wd.cross(Vector3.UP)
	if ws.length() < 0.2:
		ws = xf.basis.x
	var heading := atan2(ws.z, ws.x)
	var worm := Color(0.86, 0.52, 0.5)
	K.uv_fn = func(_p: Vector3, uv: Vector2) -> Vector2: return Vector2(1000.0 + clampf(uv.y / length, 0.0, 1.0), heading)
	K.tube(K.s(k, "gum"), world, radii, worm, 6, 2)
	K.uv_fn = func(_p: Vector3, _uv: Vector2) -> Vector2: return Vector2(1001.0, heading)
	var tip: Vector3 = world[world.size() - 1]
	var tdir: Vector3 = (world[world.size() - 1] - world[world.size() - 2]).normalized()
	var tside := tdir.cross(Vector3.UP).normalized()
	for sx: float in [-1.0, 1.0]:
		K.ball(K.s(k, "gum"), Transform3D(Basis(), tip - tdir * 0.001 + tside * sx * 0.0016 + Vector3.UP * 0.0022), Vector3.ONE * 0.0011, Color(0.02, 0.02, 0.02), 2, 5)
	K.uv_fn = Callable()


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


# The clock: a wooden case, a plain old paper face hand-numbered to thirteen (the 13 in red), and hands that go
# slowly backwards (Ted: "can we just make it slowly going backwards, and remove the writing? The 13 is great"):
# the shader turns them (iron, UV.x over 500: their pivot), the second hand ticking back once a second.
static func _clock(k: Dictionary, xf: Transform3D) -> void:
	var r := 0.2
	K.lathe(K.s(k, "wood"), [Vector2(r + 0.035, 0.0), Vector2(r + 0.035, 0.035), Vector2(r + 0.012, 0.045), Vector2(r, 0.04), Vector2(r, 0.03)],
			xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 22, DARK_OAK)
	var face := _at(xf, Vector3(0, 0, 0.0312))
	K.disc(K.s(k, "paper"), face, r, 32, Color(0.9, 0.85, 0.72))
	var ink := K.s(k, "paint")
	var on := flat_place(face, 0.0006)
	for i in 13:
		var a := PI * 0.5 - TAU * i / 13.0
		var d := Vector2(cos(a), sin(a))
		stroke(ink, on, [d * 0.172, d * 0.192], 0.006 if i == 0 else 0.0042, RED_INK if i == 0 else INK)
		for j in range(1, 4):   # (the little marks between)
			var b := a - TAU / 13.0 * j / 4.0
			var e := Vector2(cos(b), sin(b))
			stroke(ink, on, [e * 0.183, e * 0.192], 0.0022, INK)
		var s := "13" if i == 0 else str(i)
		var size := 0.036 if i == 0 else 0.03
		var cen := d * (0.142 if i == 0 else 0.146)
		write(ink, on, s, cen - Vector2(text_width(s, size) * 0.5, size * 0.5), size, 0.0042 if i == 0 else 0.0034, RED_INK if i == 0 else INK, 700 + i)
	# the hands: spade-tipped (a devil's tail), at their places at time zero; the shader turns them about the pivot
	var pivot := xf.origin
	var iron := K.s(k, "iron")
	var hour := PackedVector2Array([Vector2(-0.006, -0.028), Vector2(0.006, -0.028), Vector2(0.0045, 0.07), Vector2(0.017, 0.074), Vector2(0.0, 0.104), Vector2(-0.017, 0.074), Vector2(-0.0045, 0.07)])
	var minute := PackedVector2Array([Vector2(-0.0045, -0.035), Vector2(0.0045, -0.035), Vector2(0.003, 0.13), Vector2(0.013, 0.134), Vector2(0.0, 0.16), Vector2(-0.013, 0.134), Vector2(-0.003, 0.13)])
	var second := PackedVector2Array([Vector2(-0.006, -0.05), Vector2(0.006, -0.05), Vector2(0.0012, -0.03), Vector2(0.001, 0.168), Vector2(-0.001, 0.168), Vector2(-0.0012, -0.03)])
	K.uv_fn = func(_p: Vector3, _uv: Vector2) -> Vector2: return Vector2(1000.0 + pivot.x, pivot.y)
	K.prism(iron, hour, 0.0025, _at(xf, Vector3(0, 0, 0.0345), Basis(Vector3.BACK, -0.45)), Color(IRON.r, IRON.g, IRON.b, 0.25))
	K.prism(iron, minute, 0.0022, _at(xf, Vector3(0, 0, 0.0378), Basis(Vector3.BACK, -2.0)), Color(IRON.r, IRON.g, IRON.b, 0.5))
	K.prism(iron, second, 0.0012, _at(xf, Vector3(0, 0, 0.0405), Basis(Vector3.BACK, -3.6)), Color(0.55, 0.08, 0.06, 0.75))
	K.uv_fn = Callable()
	K.cyl(K.s(k, "brass"), _at(xf, Vector3.ZERO, Basis(Vector3.RIGHT, PI * 0.5)), 0.008, 0.031, 0.0435, 10, BRASS)
	# a small pair of horns on the case's top
	for sx: float in [-1.0, 1.0]:
		K.tube(K.s(k, "bone"), [xf * Vector3(sx * 0.08, r + 0.02, 0.02), xf * Vector3(sx * 0.12, r + 0.08, 0.02), xf * Vector3(sx * 0.1, r + 0.12, 0.02)], [0.016, 0.01, 0.001], BONE, 6, false)   # (rooted in the case)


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
			K.ball(K.s(k, "paint"), Transform3D(pxf.basis, at + pxf.basis.z * 0.004), Vector3(0.007, 0.007, 0.004), Color(0.75, 0.1, 0.08), 2, 6)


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
			K.box(wood, _at(xf, Vector3(px, dy, -0.345)), Vector3(0.38, 0.18, 0.02), c * 1.05, 1.0, 5)   # (its back is in the pedestal)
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
		K.tube(K.s(k, "bone"), [cx * Vector3(lx, 1.31, 0.215), cx * Vector3(lx * 1.25, 1.42, 0.2), cx * Vector3(lx * 1.45, 1.47, 0.23), cx * Vector3(lx * 1.5, 1.43, 0.26)], [0.03, 0.022, 0.012, 0.001], BONE, 6, 1)
	K.bevel_box(wood, _at(cx, Vector3(0, 0.98, 0.218)), Vector3(0.4, 0.55, 0.03), 0.006, c * 1.05)
	# on top: the register, a bell, an inkwell and quill, a skull paperweight, papers to mark
	var top := func(x: float, z: float, yaw := 0.0) -> Transform3D:
		return Transform3D(xf.basis * Basis(Vector3.UP, yaw), xf * Vector3(x, ty, z))
	_book(k, top.call(-0.47, -0.12, 0.2) * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0, 0.02, 0)), 0.04, 0.3, 0.22, Color(0.1, 0.2, 0.13), false, REGISTER)
	_papers(k, top.call(0.15, 0.05, PI - 0.15), rng, 4, "lesson" if upstairs else "sums")   # (upright for the teacher, who marks them: Dec 27)
	_bell(k, top.call(0.55, -0.2))
	_skull(k, top.call(-0.55, 0.15, 0.6 if upstairs else -0.4))
	_ink_bottle(k, top.call(0.4, -0.25, 0.5), rng)
	if upstairs:
		# a jar of brimstone, glowing, its brass lid screwed down
		var jar: Transform3D = top.call(0.05, -0.22)
		K.lathe(K.s(k, "glass"), [Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.065, 0.12), Vector2(0.045, 0.15), Vector2(0.045, 0.168), Vector2(0.0, 0.168)], jar, 22, Color(0.6, 0.6, 0.5).srgb_to_linear())
		K.lathe(K.s(k, "brass"), [Vector2(0.0, 0.158), Vector2(0.049, 0.158), Vector2(0.05, 0.161), Vector2(0.05, 0.182), Vector2(0.046, 0.188), Vector2(0.0, 0.189)], jar, 22, BRASS)
		for j in 5:
			var DC: GDScript = load("res://scripts/display_curios.gd")   # (lumps, glowing through their cracks: Dec 23, they were flat yellow)
			DC.lava_globe(DC.tool(k), Transform3D(Basis(Vector3(0.6, 0.8, 0.0), j * 1.9).scaled(Vector3(1.0, 0.8, 1.0)), jar * Vector3(rng.randf_range(-0.025, 0.025), 0.025 + j * 0.018, rng.randf_range(-0.025, 0.025))), 0.025, 4, 7, 1.0)
		_open_book(k, top.call(-0.1, 0.12, PI * 0.5), rng)


# A desk bell: a black iron base, a brass dome, the plunger and its knob on top (closed all round: Ted looks down).
static func _bell(k: Dictionary, xf: Transform3D) -> void:
	K.lathe(K.s(k, "iron"), [Vector2(0.0, 0.0), Vector2(0.046, 0.0), Vector2(0.048, 0.006), Vector2(0.046, 0.012), Vector2(0.04, 0.014), Vector2(0.0, 0.014)], xf, 14, IRON * 1.2)
	K.lathe(K.s(k, "brass"), [Vector2(0.0, 0.0145), Vector2(0.041, 0.0145), Vector2(0.043, 0.019), Vector2(0.041, 0.03), Vector2(0.034, 0.042), Vector2(0.022, 0.052), Vector2(0.008, 0.057), Vector2(0.0, 0.058)], xf, 14, BRASS)
	K.tube(K.s(k, "brass"), [xf * Vector3(0, 0.055, 0), xf * Vector3(0, 0.07, 0)], 0.0028, BRASS, 6, false)
	K.ball(K.s(k, "brass"), _at(xf, Vector3(0, 0.073, 0)), Vector3(0.007, 0.005, 0.007), BRASS, 4, 8)


# An ink bottle: dark glass, square-shouldered, ink in its open neck, and a black quill standing in it.
static func _ink_bottle(k: Dictionary, xf: Transform3D, _rng: RandomNumberGenerator) -> void:
	var glass := Color(0.06, 0.09, 0.1)
	var ink := Color(0.02, 0.02, 0.04)
	K.lathe(K.s(k, "gum"), [Vector2(0.0, 0.0), Vector2(0.031, 0.0), Vector2(0.034, 0.004), Vector2(0.034, 0.044), Vector2(0.026, 0.055), Vector2(0.013, 0.059),
			Vector2(0.012, 0.07), Vector2(0.015, 0.072), Vector2(0.015, 0.076), Vector2(0.011, 0.076), Vector2(0.0105, 0.071), Vector2(0.0, 0.071)], xf, 16, glass,
			[glass, glass, glass, glass, glass, glass, glass, glass, glass, ink, ink])
	# the quill: its shaft out of the ink, leaning, the vanes either side of it
	var qx := xf * Transform3D(Basis(Vector3.BACK, -0.32) * Basis(Vector3.UP, 0.4), Vector3(0, 0.058, 0))
	K.tube(K.s(k, "bone"), [qx * Vector3(0, 0.0, 0), qx * Vector3(0, 0.07, 0), qx * Vector3(0.002, 0.24, 0)], [0.0022, 0.0018, 0.0005], Color(0.82, 0.78, 0.68), 5, 2)
	var left := PackedVector2Array([Vector2(0, 0.07), Vector2(-0.01, 0.095), Vector2(-0.016, 0.13), Vector2(-0.011, 0.142), Vector2(-0.017, 0.155), Vector2(-0.016, 0.19),
			Vector2(-0.01, 0.222), Vector2(0.0, 0.243)])
	var right := PackedVector2Array([Vector2(0, 0.07), Vector2(0.002, 0.243), Vector2(0.008, 0.215), Vector2(0.011, 0.18), Vector2(0.007, 0.168), Vector2(0.011, 0.15), Vector2(0.009, 0.11)])
	var vane := Color(0.1, 0.05, 0.06)
	K.prism(K.s(k, "paint"), left, 0.0012, qx * Transform3D(Basis(), Vector3(-0.0005, 0, 0)), vane, vane * 0.8)
	K.prism(K.s(k, "paint"), right, 0.0012, qx * Transform3D(Basis(), Vector3(0.0005, 0, 0)), vane * 1.4, vane)


# A horned skull on the teacher's desk (made again, Dec 23: it was a ball, a box and two dark spots).
static func _skull(k: Dictionary, xf: Transform3D) -> void:
	var DC: GDScript = load("res://scripts/display_curios.gd")
	DC.horned_skull(DC.tool(k), xf * Transform3D(Basis.from_scale(Vector3.ONE * 0.82), Vector3.ZERO))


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
	# books, shelf by shelf, upright, leaning, one lying flat; every one thick enough has a title, in turn
	var titled := 0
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
			var title := -1
			if t >= 0.031:
				title = titled % REGISTER   # (every title but the register, which is the teachers')
				titled += 1
			_book(k, xf, t, h, d, col, true, title)
			z += t + 0.002
	# on top: a globe of the underworld (finish2_b13.gd, at GLOBE) and a stack of books
	for j in 3:
		var t := 0.05
		_book(k, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)) * Basis(Vector3.FORWARD, PI * 0.5), Vector3(x0 + 0.17, y1 + t * 0.5 + j * t, z1 - 0.4)), t - 0.002, 0.24, 0.17, BOOKS[(j * 3 + 1) % BOOKS.size()],
				false, [12, 16, 4][j])


static func _cauldron(k: Dictionary, at: Vector3) -> void:
	var iron := K.s(k, "iron")
	var xf := Transform3D(Basis(), at + Vector3(0, 0.1, 0))
	var c := Color(0.12, 0.11, 0.11)
	# the pot, bottom to top: belly, the rim rolled over, and down the inside to under the brew (Ted: "the
	# Cauldron needs the inside rendered": the inside wall shows above the brew, sooted dark)
	K.lathe(iron, [Vector2(0.0, 0.0), Vector2(0.2, 0.01), Vector2(0.36, 0.12), Vector2(0.42, 0.3), Vector2(0.39, 0.48), Vector2(0.35, 0.53), Vector2(0.4, 0.56),
			Vector2(0.41, 0.6), Vector2(0.37, 0.605), Vector2(0.34, 0.54), Vector2(0.36, 0.44)], xf, 16, c,
			[c, c, c, c, c, c, c, c, Color(0.06, 0.05, 0.05), Color(0.06, 0.05, 0.05), Color(0.06, 0.05, 0.05)], false)   # (nothing under the brew)
	# the brew: a green surface a little under the rim, bubbles breaking in it, a scum ring round the wall
	var brew := 0.47
	K.lathe(K.s(k, "glow"), [Vector2(0.357, brew), Vector2(0.0, brew)], xf, 16, Color(0.35, 0.9, 0.2, 0.25))
	var scum := []
	for j in 17:
		var a := TAU * j / 16.0
		scum.append(xf * Vector3(cos(a) * 0.352, brew + 0.002, sin(a) * 0.352))
	K.tube(K.s(k, "glow"), scum, 0.006, Color(0.25, 0.6, 0.12, 0.08), 3, false)
	for j in 3:
		var a := TAU * j / 3.0 + 0.4
		K.tube(iron, [at + Vector3(cos(a) * 0.28, 0.16, sin(a) * 0.28), at + Vector3(cos(a) * 0.36, 0.06, sin(a) * 0.36), at + Vector3(cos(a) * 0.36, 0.0, sin(a) * 0.36)], [0.035, 0.03, 0.04], IRON, 6, 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for j in 5:
		var a := rng.randf() * TAU
		var r := rng.randf() * 0.27
		var br := rng.randf_range(0.015, 0.04)
		K.ball(K.s(k, "glow"), Transform3D(Basis(), xf * Vector3(cos(a) * r, brew - br * 0.35, sin(a) * r)), Vector3(br, br * 0.8, br), Color(0.45, 1.0, 0.3, 0.35), 3, 7)
	# the ladle, standing in the brew and leaning on the rim
	K.tube(iron, [xf * Vector3(0.05, brew - 0.05, 0.05), xf * Vector3(0.26, 0.64, 0.2), xf * Vector3(0.4, 0.92, 0.3)], 0.012, IRON * 1.3, 6, 2)
	# two lugs cast on the sides, a ring hanging from each
	for sx: float in [-1.0, 1.0]:
		var lug := xf * Vector3(sx * 0.392, 0.44, 0.0)
		K.ball(iron, Transform3D(Basis(), lug), Vector3(0.035, 0.03, 0.035), IRON, 3, 6)
		var ring := []
		for j in 11:
			var a := TAU * j / 10.0
			ring.append(lug + Vector3(sx * 0.037, -0.05 + sin(a) * 0.05, cos(a) * 0.05))
		K.tube(iron, ring, 0.009, IRON * 1.2, 4, false)


static func _hooks(k: Dictionary) -> void:
	var x0: float = P.HOOKS_X[0]
	var x1: float = P.HOOKS_X[1]
	var y := 1.32
	var rail := wall_xf("front", (x0 + x1) * 0.5, y, 0.0)
	K.bevel_box(K.s(k, "wood"), _at(rail, Vector3(0, 0, 0.04)), Vector3(x1 - x0, 0.1, 0.022), 0.004, DARK_OAK)
	var n := 5
	for j in n:
		var u := -0.5 * (x1 - x0) + (x1 - x0) * (j + 0.5) / n
		K.tube(K.s(k, "iron"), [rail * Vector3(u, 0.0, 0.05), rail * Vector3(u, -0.02, 0.1), rail * Vector3(u, 0.02, 0.13), rail * Vector3(u, 0.05, 0.125)], 0.007, IRON, 4, 2)
		if j == 0 or j == 3:
			_satchel(k, rail * Transform3D(Basis(Vector3.BACK, 0.05 * (j - 1.5)), Vector3(u, -0.18, 0.12)), j)
	# a scarf on the middle hook, red and black
	var sc := []
	for j in 9:
		var t := j / 8.0
		sc.append(rail * Vector3(-0.0 + sin(t * 3.0) * 0.03, -0.02 - t * 0.55 + (0.0 if j > 0 else 0.0), 0.12 + t * 0.03))
	K.tube(K.s(k, "cloth"), sc, 0.03, Color(0.5, 0.08, 0.06), 5)


static func _satchel(k: Dictionary, xf: Transform3D, j: int) -> void:
	var c := [Color(0.35, 0.12, 0.08), Color(0.15, 0.2, 0.12)][j % 2] as Color
	K.bevel_box(K.s(k, "cloth"), xf, Vector3(0.3, 0.26, 0.1), 0.03, c)
	K.bevel_box(K.s(k, "cloth"), _at(xf, Vector3(0, 0.05, 0.05)), Vector3(0.31, 0.17, 0.016), 0.006, c * 0.8)
	K.box(K.s(k, "brass"), _at(xf, Vector3(0, -0.02, 0.059)), Vector3(0.04, 0.03, 0.006), BRASS)
	K.tube(K.s(k, "cloth"), [xf * Vector3(-0.1, 0.12, 0.0), xf * Vector3(-0.04, 0.17, 0.0), xf * Vector3(0.04, 0.17, 0.0), xf * Vector3(0.1, 0.12, 0.0)], 0.012, c * 0.7, 5, false)
	for sx: float in [-1.0, 1.0]:
		K.tube(K.s(k, "bone"), [xf * Vector3(sx * 0.1, 0.12, 0.02), xf * Vector3(sx * 0.13, 0.18, 0.02), xf * Vector3(sx * 0.12, 0.22, 0.03)], [0.022, 0.012, 0.001], BONE, 5, 1)


static func _bin(k: Dictionary, at: Vector3, rng: RandomNumberGenerator, planes := false) -> void:
	var xf := Transform3D(Basis(), at)
	K.lathe(K.s(k, "iron"), [Vector2(0.0, 0.0), Vector2(0.14, 0.0), Vector2(0.17, 0.32), Vector2(0.175, 0.33), Vector2(0.162, 0.33), Vector2(0.132, 0.02), Vector2(0.0, 0.02)], xf, 14, Color(0.22, 0.2, 0.17))
	# crumpled paper in it, the top few over the rim (Ted's 15723: nothing loose on the floor any more)
	for j in 5:
		var p := at + Vector3(rng.randf_range(-0.06, 0.06), 0.08 + j * 0.06, rng.randf_range(-0.06, 0.06))
		_wad(K.s(k, "paper"), p, rng.randf_range(0.045, 0.06), rng)
	if planes:
		_aeroplane(k, at + Vector3(0.05, 0.38, 0.0), 0.8, 0.9, rng)


# A ball of crumpled paper: a rough faceted lump, every facet its own crease (flat-shaded), a scrap of writing showing.
static func _wad(st: SurfaceTool, at: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	var lat := 4
	var lon := 6
	var pts := []
	for i in lat + 1:
		var row := []
		var pole := 0.0
		for j in lon:
			var t := PI * i / lat
			var a := TAU * (j + 0.5 * (i % 2)) / lon
			var kk := rng.randf_range(0.72, 1.12)
			if i == 0 or i == lat:   # (a pole is ONE point: its first draw for all, the rest drawn all the same)
				pole = kk if j == 0 else pole
				kk = pole
			row.append(at + Vector3(cos(a) * sin(t), -cos(t), sin(a) * sin(t)) * r * kk)
		pts.append(row)
	var c := PAPER * rng.randf_range(0.9, 1.04)
	c.a = 1.0
	# (the rows next to the poles fan in to them: the first and last rows' triangles are the poles' caps)
	for i in lat:
		for j in lon:
			var j1 := (j + 1) % lon
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i + 1][j]
			var cc: Vector3 = pts[i + 1][j1]
			var d: Vector3 = pts[i][j1]
			if i > 0:
				K.tri(st, a, b, d, (a + b + d) / 3.0 - at, c * rng.randf_range(0.86, 1.0))
			if i < lat - 1:
				K.tri(st, b, cc, d, (b + cc + d) / 3.0 - at, c * rng.randf_range(0.86, 1.0))


# ---- the lamps: a caged milk-glass globe in a horned brass gallery, hung on a real chain from an iron ceiling rose
# (Ted's 17789: no floating parts, closed all round, attached all the way up)

static func _lamp(k: Dictionary, at: Vector3, ceil: float) -> void:
	var brass := K.s(k, "brass")
	var iron := K.s(k, "iron")
	var rose := Transform3D(Basis(), Vector3(at.x, ceil - 0.002, at.z))
	K.lathe(iron, [Vector2(0.0, -0.05), Vector2(0.018, -0.046), Vector2(0.07, -0.017), Vector2(0.092, -0.007), Vector2(0.095, 0.0)], rose, 12, IRON, [], false)   # (open against the ceiling)
	# the chain: from an eye in the rose down to the ring on the gallery's top
	var a0 := Vector3(at.x, ceil - 0.06, at.z)
	var a1 := at + Vector3(0, 0.255, 0)
	_chain(iron, a0, a1, 0.07, 0.0045, IRON)
	K.tube(iron, _loop(Vector3(at.x, ceil - 0.06, at.z), Vector3.RIGHT, Vector3.UP, 0.012, 0.012), 0.004, IRON, 3, false)
	K.tube(brass, _loop(at + Vector3(0, 0.245, 0), Vector3.FORWARD, Vector3.UP, 0.013, 0.013), 0.0045, BRASS, 3, false)
	# the gallery (bottom to top: its outside faces out), a knob on top holding the ring
	K.lathe(brass, [Vector2(0.06, 0.085), Vector2(0.096, 0.094), Vector2(0.102, 0.106), Vector2(0.074, 0.14), Vector2(0.034, 0.174), Vector2(0.0095, 0.1935)], Transform3D(Basis(), at), 18, BRASS, [], false)
	K.lathe(brass, [Vector2(0.0125, 0.188), Vector2(0.011, 0.222), Vector2(0.006, 0.232), Vector2(0.0, 0.234)], Transform3D(Basis(), at), 8, BRASS, [], false)
	# the globe, milk glass lit from inside (closed at the bottom now), the finial under it
	var globe := [Vector2(0.0, -0.215), Vector2(0.05, -0.205), Vector2(0.11, -0.16), Vector2(0.145, -0.09), Vector2(0.155, -0.03), Vector2(0.14, 0.03), Vector2(0.1, 0.07), Vector2(0.062, 0.088)]
	K.lathe(K.s(k, "lamp"), globe, Transform3D(Basis(), at), 20, Color(0.95, 0.85, 0.7, 0.75))
	K.lathe(brass, [Vector2(0.0, -0.252), Vector2(0.01, -0.246), Vector2(0.018, -0.228), Vector2(0.022, -0.211)], Transform3D(Basis(), at), 8, BRASS, [], false)
	# the cage: four iron claws from the gallery's rim down round the globe to the finial
	for j in 4:
		var a := TAU * j / 4.0 + PI * 0.25
		var d := Vector3(cos(a), 0, sin(a))
		var claw := [at + d * 0.094 + Vector3(0, 0.1, 0)]
		for g: Vector2 in [globe[6], globe[5], globe[4], globe[3], globe[2], globe[1]]:   # (every turn of it: it is round now, they sank in between)
			claw.append(at + d * (g.x + 0.007) + Vector3(0, g.y, 0))
		claw.append(at + d * 0.02 + Vector3(0, -0.226, 0))
		K.tube(iron, claw, [0.0045, 0.0043, 0.0042, 0.004, 0.0038, 0.0035, 0.0032, 0.003], IRON, 3, false)
	# little horns on the gallery
	for j in 4:
		var a := TAU * j / 4.0 + PI * 0.25
		var d := Vector3(cos(a), 0, sin(a))
		K.tube(K.s(k, "bone"), [at + d * 0.085 + Vector3(0, 0.112, 0), at + d * 0.125 + Vector3(0, 0.145, 0), at + d * 0.115 + Vector3(0, 0.185, 0)], [0.012, 0.007, 0.001], BONE, 5, false)   # (rooted in the brass)


# A closed loop round `c` in the plane of u and v: half-length along v hl, half-width along u hw (a link, an eye).
static func _loop(c: Vector3, u: Vector3, v: Vector3, hw: float, hl: float) -> Array:
	var pts := []
	var e := maxf(hl - hw, 0.0)
	for j in 5:
		var a := -PI * 0.5 + PI * j / 4.0
		pts.append(c + v * e + u * sin(a) * hw + v * cos(a) * hw)
	for j in (range(1, 4) if e < 0.000001 else range(5)):   # (a round ring: no point twice)
		var a: float = PI * 0.5 + PI * j / 4.0
		pts.append(c - v * e + u * sin(a) * hw + v * cos(a) * hw)
	pts.append(pts[0])
	return pts


# A chain from a to b: oval links of round wire, each turned a quarter to the last, each through the next.
static func _chain(st: SurfaceTool, a: Vector3, b: Vector3, pitch: float, wire: float, col: Color) -> void:
	var len := a.distance_to(b)
	var n := maxi(1, int(round(len / pitch)))
	var dir := (b - a) / len
	var s0 := dir.cross(Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT).normalized()
	var s1 := dir.cross(s0).normalized()
	var hw := wire * 2.4
	var hl := len / n * 0.5 + wire * 1.9
	for i in n:
		var c := a + dir * (len * (i + 0.5) / n)
		K.tube(st, _loop_lo(c, s0 if i % 2 == 0 else s1, dir, hw, hl), wire, col, 3, false)


# A cheaper oval for chain links: 3 points round each end.
static func _loop_lo(c: Vector3, u: Vector3, v: Vector3, hw: float, hl: float) -> Array:
	var pts := []
	var e := maxf(hl - hw, 0.0)
	for j in 3:
		var a := -PI * 0.5 + PI * j / 2.0
		pts.append(c + v * e + u * sin(a) * hw + v * cos(a) * hw)
	for j in (range(1, 2) if e < 0.000001 else range(3)):
		var a: float = PI * 0.5 + PI * j / 2.0
		pts.append(c - v * e + u * sin(a) * hw + v * cos(a) * hw)
	pts.append(pts[0])
	return pts


# ---- upstairs: the practice angel, the pitchfork rack, detention, the possessed chair

# Where a ray along z meets an egg (centre c, radii r, bump(dir) -> scale): its z, or NAN. From the front (-z) or back.
static func _egg_z(c: Vector3, r: Vector3, bump: Callable, x: float, y: float, front: bool) -> float:
	var inside := func(p: Vector3) -> bool:
		var e := Vector3((p.x - c.x) / r.x, (p.y - c.y) / r.y, (p.z - c.z) / r.z)
		var l := e.length()
		if l < 1e-6:
			return true
		return l < (float(bump.call(e / l)) if bump.is_valid() else 1.0)
	var lo := c.z + (-1.0 if front else 1.0) * r.z * 1.6
	var hi := c.z
	if not inside.call(Vector3(x, y, hi)):
		return NAN
	for i in 22:
		var m := (lo + hi) * 0.5
		if inside.call(Vector3(x, y, m)):
			hi = m
		else:
			lo = m
	return (lo + hi) * 0.5


# A place on an egg's front (or back) for stroke(): p is (x, y) in xf's space; `off` out along the surface's normal.
static func egg_place(xf: Transform3D, c: Vector3, r: Vector3, bump: Callable, front: bool, off: float) -> Callable:
	return func(p: Vector2) -> Array:
		var e := 0.004
		var z := _egg_z(c, r, bump, p.x, p.y, front)
		var tx := Vector3(2.0 * e, 0, _egg_z(c, r, bump, p.x + e, p.y, front) - _egg_z(c, r, bump, p.x - e, p.y, front))
		var ty := Vector3(0, 2.0 * e, _egg_z(c, r, bump, p.x, p.y + e, front) - _egg_z(c, r, bump, p.x, p.y - e, front))
		var n := tx.cross(ty).normalized()
		if (n.z > 0.0) == front:
			n = -n
		return [xf * (Vector3(p.x, p.y, z) + n * off), (xf.basis * n).normalized()]


# A sheet laid on any surface (a place): x0..x1 by y0..y1, nx by ny quads following it.
static func _sheet(st: SurfaceTool, place: Callable, x0: float, x1: float, y0: float, y1: float, nx: int, ny: int, col: Color) -> void:
	var g := []
	for j in ny + 1:
		var row := []
		for i in nx + 1:
			row.append(place.call(Vector2(lerpf(x0, x1, float(i) / nx), lerpf(y0, y1, float(j) / ny))))
		g.append(row)
	for j in ny:
		for i in nx:
			var a: Array = g[j][i]
			var b: Array = g[j][i + 1]
			var c: Array = g[j + 1][i + 1]
			var d: Array = g[j + 1][i]
			K.tri_n(st, a[0], b[0], c[0], a[1], b[1], c[1], col)
			K.tri_n(st, a[0], c[0], d[0], a[1], c[1], d[1], col)


# A sheet with a thickness: its face on `place`, its back on `under` (both following the surface), and a rim between
# them, so no edge of it is open to see behind (a sheet pinned a few mm off a body).
static func _thick_sheet(st: SurfaceTool, place: Callable, under: Callable, x0: float, x1: float, y0: float, y1: float, nx: int, ny: int, col: Color) -> void:
	_sheet(st, place, x0, x1, y0, y1, nx, ny, col)
	var g := []
	for j in ny + 1:
		var row := []
		for i in nx + 1:
			var q: Array = under.call(Vector2(lerpf(x0, x1, float(i) / nx), lerpf(y0, y1, float(j) / ny)))
			row.append([q[0], -(q[1] as Vector3)])
		g.append(row)
	for j in ny:
		for i in nx:
			var a: Array = g[j][i]
			var b: Array = g[j][i + 1]
			var c: Array = g[j + 1][i + 1]
			var d: Array = g[j + 1][i]
			K.tri_n(st, a[0], b[0], c[0], a[1], b[1], c[1], col * 0.9)
			K.tri_n(st, a[0], c[0], d[0], a[1], c[1], d[1], col * 0.9)
	# the rim: round the outline, face to back
	var mid: Vector3 = (place.call(Vector2((x0 + x1) * 0.5, (y0 + y1) * 0.5)) as Array)[0]
	var ring := []
	for i in nx:
		ring.append(Vector2(lerpf(x0, x1, float(i) / nx), y0))
	for j in ny:
		ring.append(Vector2(x1, lerpf(y0, y1, float(j) / ny)))
	for i in nx:
		ring.append(Vector2(lerpf(x1, x0, float(i) / nx), y1))
	for j in ny:
		ring.append(Vector2(x0, lerpf(y1, y0, float(j) / ny)))
	for e in ring.size():
		var p0: Vector2 = ring[e]
		var p1: Vector2 = ring[(e + 1) % ring.size()]
		var f0: Vector3 = (place.call(p0) as Array)[0]
		var f1: Vector3 = (place.call(p1) as Array)[0]
		var b0: Vector3 = (under.call(p0) as Array)[0]
		var b1: Vector3 = (under.call(p1) as Array)[0]
		var out := (f0 + f1) * 0.5 - mid
		K.quad(st, f0, f1, b1, b0, out, col * 0.8)


# A ring r0..r1 round c laid on a surface (a target's band).
static func _band(st: SurfaceTool, place: Callable, c: Vector2, r0: float, r1: float, n: int, col: Color) -> void:
	for j in n:
		var a0 := TAU * j / n
		var a1 := TAU * (j + 1) / n
		var p: Array = [place.call(c + Vector2(cos(a0), sin(a0)) * r0), place.call(c + Vector2(cos(a0), sin(a0)) * r1),
				place.call(c + Vector2(cos(a1), sin(a1)) * r1), place.call(c + Vector2(cos(a1), sin(a1)) * r0)]
		K.tri_n(st, p[0][0], p[1][0], p[2][0], p[0][1], p[1][1], p[2][1], col)
		if r0 > 0.0001:
			K.tri_n(st, p[0][0], p[2][0], p[3][0], p[0][1], p[2][1], p[3][1], col)


# The practice angel: a straw-stuffed sack on a post, its arms a stuffed bar tied off at the ends, a stitched-on
# face (X eyes, a sewn grin), a seam sewn down its front, a paper target pinned to its chest with a few holes in it,
# a tin halo on a wire and cardboard wings tied on behind. Everything on the cloth is ON the cloth (Ted's 17106).
static func _dummy(k: Dictionary, at: Vector3, rng: RandomNumberGenerator) -> void:
	var wood := K.s(k, "wood")
	var cloth := K.s(k, "cloth")
	var thread := K.s(k, "paint")
	var face := Basis(Vector3.UP, PI * 0.75)   # (it faces the room: its front, -z, toward -x, +z)
	var xf := Transform3D(face, at)
	K.box(wood, _at(xf, Vector3(0, 0.035, 0)), Vector3(0.7, 0.07, 0.1), OAK)
	K.box(wood, _at(xf, Vector3(0, 0.041, 0)), Vector3(0.1, 0.082, 0.7), OAK * 0.9)
	K.tube(wood, [xf * Vector3(0, 0.07, 0), xf * Vector3(0, 1.45, 0)], 0.04, OAK, 8)
	var sack := Color(0.6, 0.5, 0.33)
	var twine := Color(0.5, 0.4, 0.24)
	var bc := Vector3(0, 1.0, 0)
	var br := Vector3(0.21, 0.34, 0.15)
	var bump := func(d: Vector3) -> float: return 1.0 + 0.06 * sin(d.y * 11.0) + 0.04 * sin(d.x * 7.0 + d.z * 5.0)
	K.ball(cloth, _at(xf, bc), br, sack, 9, 14, bump)
	var hc := Vector3(0, 1.55, 0)
	var hr := Vector3(0.125, 0.13, 0.12)
	K.ball(cloth, _at(xf, hc), hr, sack * 1.05, 7, 12)
	# the neck, gathered and tied
	K.tube(cloth, [xf * Vector3(0, 1.31, 0), xf * Vector3(0, 1.38, 0), xf * Vector3(0, 1.45, 0)], [0.06, 0.045, 0.055], sack * 0.95, 10, false)
	K.tube(K.s(k, "paint"), _loop(xf * Vector3(0, 1.395, 0), xf.basis.x, xf.basis.z, 0.05, 0.05), 0.0055, twine, 3, false)
	# the arms: one stuffed bar through it, tied off near each end, the cloth puffed out past the tie
	K.tube(cloth, [xf * Vector3(-0.4, 1.2, 0), xf * Vector3(0.4, 1.2, 0)], 0.055, sack * 0.95, 10)
	for sx: float in [-1.0, 1.0]:
		K.tube(K.s(k, "paint"), _loop(xf * Vector3(sx * 0.37, 1.2, 0), xf.basis.y, xf.basis.z, 0.052, 0.052), 0.006, twine, 3, false)
		var puff := xf * Transform3D(Basis(Vector3.BACK, -sx * PI * 0.5), Vector3(sx * 0.38, 1.2, 0))
		K.lathe(cloth, [Vector2(0.0, 0.0), Vector2(0.05, 0.004), Vector2(0.066, 0.035), Vector2(0.062, 0.062), Vector2(0.036, 0.08), Vector2(0.0, 0.084)], puff, 10, sack * 0.92)
	# the seam down its front, sewn with cross stitches
	var front := egg_place(xf, bc, br, bump, true, 0.0012)
	var seam := []
	for j in 13:
		seam.append(Vector2(0.135 + sin(j * 0.7) * 0.004, 0.8 + j * 0.033))
	stroke(thread, front, seam, 0.0022, Color(0.22, 0.14, 0.09))
	for j in 13:
		var p: Vector2 = seam[j]
		stroke(thread, front, [p + Vector2(-0.013, -0.006), p + Vector2(0.013, 0.006)], 0.0028, Color(0.18, 0.11, 0.07), 0.008)
	# the target: a sheet of paper pinned on at its corners, red rings, three holes through it
	var tc := Vector2(-0.025, 1.0)
	_thick_sheet(K.s(k, "paper"), egg_place(xf, bc, br, bump, true, 0.0025), egg_place(xf, bc, br, bump, true, 0.0008), tc.x - 0.09, tc.x + 0.09, tc.y - 0.09, tc.y + 0.09, 6, 6, Color(0.9, 0.86, 0.76))
	var rings := egg_place(xf, bc, br, bump, true, 0.0042)
	for band: Array in [[0.058, 0.075], [0.022, 0.04], [0.0, 0.008]]:
		_band(thread, rings, tc, band[0], band[1], 16, Color(0.72, 0.1, 0.08))
	for h: Vector2 in [Vector2(-0.012, 0.03), Vector2(0.02, 0.012), Vector2(0.004, -0.03)]:
		_band(thread, egg_place(xf, bc, br, bump, true, 0.0052), tc + h, 0.0, 0.0055, 8, Color(0.06, 0.04, 0.03))
	var pins := egg_place(xf, bc, br, bump, true, 0.006)
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var pp: Array = pins.call(tc + c * 0.078)
		K.ball(K.s(k, "paint"), K.facing(pp[0], pp[1]), Vector3(0.0065, 0.0065, 0.004), Color(0.75, 0.1, 0.08), 2, 6)
	# the face, sewn on: X eyes and a stitched grin
	var on_head := egg_place(xf, hc, hr, Callable(), true, 0.0012)
	for sx: float in [-1.0, 1.0]:
		var e := Vector2(sx * 0.045, 1.585)
		stroke(thread, on_head, [e + Vector2(-0.018, 0.018), e + Vector2(0.018, -0.018)], 0.0055, Color(0.05, 0.04, 0.04), 0.006)
		stroke(thread, on_head, [e + Vector2(-0.018, -0.018), e + Vector2(0.018, 0.018)], 0.0055, Color(0.05, 0.04, 0.04), 0.006)
	var grin := []
	for j in 9:
		var t := j / 8.0
		grin.append(Vector2(-0.055 + t * 0.11, 1.512 - sin(t * PI) * 0.022 + t * 0.006))
	stroke(thread, on_head, grin, 0.0028, Color(0.05, 0.04, 0.04), 0.008)
	for j in range(1, 8):
		var p: Vector2 = grin[j]
		stroke(thread, on_head, [p + Vector2(0, 0.009), p + Vector2(0, -0.009)], 0.0032, Color(0.05, 0.04, 0.04), 0.006)
	# its halo (tin, on a wire out of the back of its head) and cardboard wings tied on behind
	var halo := []
	for j in 17:
		var a := TAU * j / 16.0
		halo.append(xf * Vector3(cos(a) * 0.12, 1.75 + sin(a) * 0.015, sin(a) * 0.12 + 0.02))
	K.tube(K.s(k, "brass"), halo, 0.011, BRASS, 5, false)
	K.tube(K.s(k, "iron"), [xf * Vector3(0, 1.62, 0.09), xf * Vector3(0, 1.7, 0.13), xf * Vector3(0, 1.765, 0.14)], 0.0028, IRON, 4)
	var wing := PackedVector2Array([Vector2(0, 0), Vector2(0.15, 0.12), Vector2(0.38, 0.2), Vector2(0.5, 0.18), Vector2(0.44, 0.08), Vector2(0.4, 0.0), Vector2(0.32, -0.06),
			Vector2(0.24, -0.1), Vector2(0.12, -0.14), Vector2(0.03, -0.12)])
	for sx: float in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for p in wing:
			pts.append(Vector2(p.x * sx, p.y))
		var zb := _egg_z(bc, br, bump, sx * 0.06, 1.12, false)
		var wx := xf * Transform3D(Basis(Vector3.UP, -sx * 0.35), Vector3(sx * 0.06, 1.12, zb - 0.004))
		K.prism(K.s(k, "paper"), pts, 0.006, wx, Color(0.82, 0.75, 0.6), Color(0.3, 0.22, 0.15))
		var burn := K.blob(rng, Vector2(0.07, 0.045), 9, 0.35)
		K.flat(K.s(k, "paint"), wx * Transform3D(Basis(), Vector3(sx * 0.32, 0.05, 0.0035)), burn, Color(0.08, 0.05, 0.03))
		# tied on: a loop of twine round the wing's root and the sack
		K.tube(K.s(k, "paint"), [wx * Vector3(sx * 0.03, 0.03, 0.006), wx * Vector3(sx * 0.03, 0.03, -0.012), wx * Vector3(sx * 0.03, -0.04, -0.012), wx * Vector3(sx * 0.03, -0.04, 0.006),
				wx * Vector3(sx * 0.03, 0.03, 0.006)], 0.003, twine, 4, false)


# A pitchfork, its butt at xf's origin, standing along xf's y, the tines in xf's x/y plane. The outer tines and the
# bar are one forged U, the middle tine rises out of the socket the shaft goes into: nothing loose (Ted's 19894).
static func _pitchfork(k: Dictionary, xf: Transform3D, rng: RandomNumberGenerator, bent := false) -> void:
	K.tube(K.s(k, "wood"), [xf * Vector3(0, 0, 0), xf * Vector3(0, 1.16, 0)], 0.018, OAK * rng.randf_range(0.85, 1.1), 6, false)   # (its butt is in the cup, its top in the socket)
	var iron := K.s(k, "iron")
	K.tube(iron, [xf * Vector3(0, 1.1, 0), xf * Vector3(0, 1.226, 0)], [0.021, 0.015], IRON, 6)
	var u := [Vector3(-0.1, 1.56, 0), Vector3(-0.098, 1.42, 0), Vector3(-0.09, 1.3, 0), Vector3(-0.066, 1.242, 0), Vector3(-0.032, 1.223, 0), Vector3(0, 1.219, 0),
			Vector3(0.032, 1.223, 0), Vector3(0.066, 1.242, 0), Vector3(0.09, 1.3, 0), Vector3(0.098, 1.42, 0), Vector3(0.1, 1.56, 0)]
	if bent:
		u[9] = Vector3(0.115, 1.4, 0.015)
		u[10] = Vector3(0.18, 1.47, 0.05)
	var pts := []
	for p: Vector3 in u:
		pts.append(xf * p)
	K.tube(iron, pts, [0.0012, 0.0068, 0.0088, 0.0098, 0.0105, 0.011, 0.0105, 0.0098, 0.0088, 0.0068, 0.0012], IRON, 5, false)
	K.tube(iron, [xf * Vector3(0, 1.2, 0), xf * Vector3(0, 1.4, 0), xf * Vector3(0, 1.58, 0)], [0.011, 0.0075, 0.0012], IRON, 5, false)


# The pitchfork rack on the back wall: two uprights, a foot board with an iron cup for each butt, and a rail at the
# top notched from the front, a shaft standing in each notch (they read as slots now, not caps: Ted's 19894).
static func _rack(k: Dictionary, rng: RandomNumberGenerator) -> void:
	var wood := K.s(k, "wood")
	var iron := K.s(k, "iron")
	var x0: float = P.RACK_X[0]
	var x1: float = P.RACK_X[1]
	var z := -P.IZ
	for x: float in [x0 + 0.035, x1 - 0.035]:
		K.ab(wood, Vector3(x - 0.035, P.F2, z + 0.03), Vector3(x + 0.035, P.F2 + 1.3, z + 0.07), DARK_OAK * 0.9)
	K.ab(wood, Vector3(x0 + 0.072, P.F2, z + 0.07), Vector3(x1 - 0.072, P.F2 + 0.05, z + 0.25), DARK_OAK)
	var ry := P.F2 + 1.02
	var slots := []
	for j in 5:
		slots.append(x0 + 0.2 + j * (x1 - x0 - 0.4) / 4.0)
	K.ab(wood, Vector3(x0 + 0.072, ry - 0.022, z + 0.07), Vector3(x1 - 0.072, ry + 0.022, z + 0.14), DARK_OAK)
	var edges := [x0 + 0.072]
	for x: float in slots:
		edges.append(x - 0.027)
		edges.append(x + 0.027)
	edges.append(x1 - 0.072)
	for j in range(0, edges.size(), 2):
		K.ab(wood, Vector3(edges[j], ry - 0.0215, z + 0.14), Vector3(edges[j + 1], ry + 0.0215, z + 0.25), DARK_OAK * 1.08)
	for j in 5:
		var x: float = slots[j]
		K.lathe(iron, [Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.033, 0.032), Vector2(0.027, 0.032), Vector2(0.025, 0.008), Vector2(0.0, 0.008)],
				Transform3D(Basis(), Vector3(x, P.F2 + 0.05, z + 0.17)), 8, IRON)
		if j == 3:   # (one is out)
			continue
		_pitchfork(k, Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.015, 0.015)), Vector3(x, P.F2 + 0.06, z + 0.17)), rng, j == 1)


# The detention corner: a stool with a dunce's cap on it (horns through it, a big D on its front), the lines
# poster, and the days marked off on the wall in chalk, by hand.
static func _detention(k: Dictionary, rng: RandomNumberGenerator) -> void:
	var at := P.DETENTION
	var wood := K.s(k, "wood")
	K.lathe(wood, [Vector2(0.0, 0.5), Vector2(0.17, 0.5), Vector2(0.18, 0.52), Vector2(0.17, 0.54), Vector2(0.0, 0.54)], Transform3D(Basis(), at), 16, OAK)
	for j in 3:
		var a := TAU * j / 3.0
		K.tube(wood, [at + Vector3(cos(a) * 0.098, 0.51, sin(a) * 0.098), at + Vector3(cos(a) * 0.17, 0.0, sin(a) * 0.17)], 0.018, OAK * 0.9, 6, 2)   # (up into the seat)
	var tilt := 0.06
	var cap := Transform3D(Basis(Vector3.BACK, tilt), at + Vector3(0.0, 0.54 + 0.13 * sin(tilt) - 0.001, 0))
	var cream := Color(0.86, 0.82, 0.7)
	K.lathe(K.s(k, "paper"), [Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.0, 0.5)], cap, 24, cream)
	for sx: float in [-1.0, 1.0]:
		K.tube(K.s(k, "paint"), [cap * Vector3(sx * 0.08, 0.12, 0), cap * Vector3(sx * 0.15, 0.2, 0), cap * Vector3(sx * 0.14, 0.28, 0)], [0.03, 0.018, 0.001], Color(0.6, 0.08, 0.06), 6, 1)
	# the D, on the side toward the room
	var to_room := (Vector3(0, 0, 0) - at)
	var phi0 := atan2((cap.basis.inverse() * to_room).z, (cap.basis.inverse() * to_room).x)
	var on_cap := func(p: Vector2) -> Array:
		var rr := 0.13 * (1.0 - p.y / 0.5)
		var ph := phi0 - p.x / maxf(rr, 0.01)
		var d := Vector3(cos(ph), 0, sin(ph))
		var n := (d * 0.5 + Vector3(0, 0.13, 0)).normalized()
		return [cap * (d * rr + Vector3(0, p.y, 0) + n * 0.0012), (cap.basis * n).normalized()]
	write(K.s(k, "paint"), on_cap, "D", Vector2(-0.026, 0.06), 0.085, 0.009, Color(0.12, 0.1, 0.1), 3)
	# the lines on a slate by the corner, and the days marked off on the wall
	_poster(k, wall_xf("right", 3.75, P.F2 + 1.35, 0.016), "lines", 0.5, false)
	var on_wall := flat_place(wall_xf("front", 5.05, P.F2 + 1.5, 0.012), 0.0)
	var hr := RandomNumberGenerator.new()
	hr.seed = 20041
	# (Ted, Dec 10, T9: a hidden 6 6 6: three groups, each five upright strokes with the one diagonal across them)
	var chalk := K.s(k, "chalk")
	var x := 0.0
	for g in 3:
		var n := 6
		var gx := x
		var bars := []
		for j in 5:
			var b := Vector2(x + hr.randf_range(-0.004, 0.004), -0.05 + hr.randf_range(-0.012, 0.01))
			var t := Vector2(x + hr.randf_range(-0.016, 0.016), 0.055 + hr.randf_range(-0.014, 0.012))
			var c := CHALK
			c.a = hr.randf_range(0.72, 0.92)
			stroke(chalk, on_wall, [b, b.lerp(t, 0.5) + Vector2(hr.randf_range(-0.004, 0.004), 0), t], [hr.randf_range(0.007, 0.009), hr.randf_range(0.004, 0.006)], c, 0.03)
			bars.append(b)
			x += hr.randf_range(0.02, 0.03)
		if n == 6:
			var c := CHALK
			c.a = hr.randf_range(0.7, 0.85)
			stroke(chalk, on_wall, [Vector2(gx - 0.018, hr.randf_range(-0.03, 0.0)), Vector2(x - 0.006 + hr.randf_range(0.0, 0.015), hr.randf_range(0.02, 0.045))],
					[0.008, 0.005], c, 0.03)
		x += hr.randf_range(0.05, 0.075)
	var _unused := rng


# The possessed chair, up in the air over a chalk summoning circle (a green light on it from demon_school.gd's
# lights), chained down to rings bolted into the floor; the shader bobs it (and stretches its chains).
static func _floating_chair(k: Dictionary, rng: RandomNumberGenerator) -> void:
	var xf := Transform3D(Basis(Vector3.UP, 0.8) * Basis(Vector3.BACK, 0.35) * Basis(Vector3.RIGHT, -0.2), P.FLOATING)
	_chair(k, xf, rng, true, true)   # (its feet in the air: capped)
	var iron := K.s(k, "iron")
	var mid := Vector3(P.FLOATING.x, P.F2, P.FLOATING.z)
	for c: Vector3 in [Vector3(-0.165, 0.06, -0.16), Vector3(0.165, 0.06, 0.16)]:
		var leg := xf * c
		var out := Vector3(leg.x - mid.x, 0, leg.z - mid.z).normalized()
		var bolt := Vector3(leg.x, P.F2, leg.z) + out * 0.28
		K.box(iron, Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), bolt + Vector3(0, 0.004, 0)), Vector3(0.07, 0.008, 0.05), IRON * 1.1)
		var ring_at := bolt + Vector3(0, 0.032, 0)
		K.tube(iron, _loop(ring_at, out, Vector3.UP, 0.022, 0.022), 0.005, IRON, 3, false)
		_chain(iron, ring_at + Vector3(0, 0.02, 0), leg, 0.1, 0.006, IRON)
		K.tube(iron, _loop(leg, xf.basis.x, xf.basis.z, 0.02, 0.02), 0.0045, IRON * 1.2, 3, false)
	# the circle: two rings and six marks between them, chalk drawn by hand
	var on_floor := up_place(Transform3D(Basis(), mid), 0.0015)
	var chalk := K.s(k, "chalk")
	var c := CHALK
	c.a = 0.82
	for rr: float in [0.62, 0.54]:
		var ring := _ring2(Vector2.ZERO, Vector2(rr, rr), 0.0, TAU + 0.08, 40)
		stroke(chalk, on_floor, ring, 0.011, c, 0.1)
	for j in 6:
		var a := TAU * j / 6.0 + 0.3
		var p := Vector2(cos(a), sin(a)) * 0.58
		var t := Vector2(-sin(a), cos(a))
		var o := Vector2(cos(a), sin(a))
		match j % 3:
			0:   # a pair of horns
				stroke(chalk, on_floor, [p - t * 0.018 - o * 0.012, p - t * 0.026 + o * 0.016, p - t * 0.008 + o * 0.002], 0.006, c, 0.01)
				stroke(chalk, on_floor, [p + t * 0.018 - o * 0.012, p + t * 0.026 + o * 0.016, p + t * 0.008 + o * 0.002], 0.006, c, 0.01)
			1:   # a flame
				stroke(chalk, on_floor, [p - o * 0.02 - t * 0.012, p - t * 0.014 + o * 0.004, p + o * 0.024, p + t * 0.014 + o * 0.004, p - o * 0.02 + t * 0.012, p - o * 0.02 - t * 0.012], 0.006, c, 0.01)
			2:   # a trident's head
				stroke(chalk, on_floor, [p - o * 0.022, p + o * 0.022], 0.006, c, 0.01)
				stroke(chalk, on_floor, [p + o * 0.022 - t * 0.016, p + o * 0.006 - t * 0.016, p + o * 0.006 + t * 0.016, p + o * 0.022 + t * 0.016], 0.006, c, 0.01)


# A paper aeroplane nose down in the bin, its tail alight.
static func _aeroplane(k: Dictionary, at: Vector3, yaw: float, roll: float, rng: RandomNumberGenerator) -> void:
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
	# (the charred edge: a scorch on both faces of the wing, inside its outline, closed round its edges: one face half
	# a mm up hung past the trailing edge, and the wing's own two faces in one place showed its back to anything near)
	var char_c := Color(0.08, 0.05, 0.04)
	for sx: float in [-1.0, 1.0]:
		var tip := Vector3(sx * 0.09, 0.014, 0.12)
		var wn := (xf.basis * (tip - Vector3(0, 0, -0.14)).cross(Vector3(0, 0, 0.25))).normalized()
		wn = wn if wn.dot(up) > 0.0 else -wn
		var on_wing := func(s: float, t: float) -> Vector3:
			return xf * (Vector3(0, 0, -0.14) + (tip - Vector3(0, 0, -0.14)) * s + Vector3(0, 0, 0.25) * t)
		var cw := [on_wing.call(0.889, 0.0516), on_wing.call(0.975, 0.015), on_wing.call(0.01, 0.98)]
		var mid: Vector3 = (cw[0] + cw[1] + cw[2]) / 3.0
		K.tri(K.s(k, "paint"), cw[0] + wn * 0.0008, cw[1] + wn * 0.0008, cw[2] + wn * 0.0008, wn, char_c)
		K.tri(K.s(k, "paint"), cw[0] - wn * 0.0008, cw[1] - wn * 0.0008, cw[2] - wn * 0.0008, -wn, char_c)
		for e in 3:
			var p0: Vector3 = cw[e]
			var p1: Vector3 = cw[(e + 1) % 3]
			K.quad(K.s(k, "paint"), p0 + wn * 0.0008, p1 + wn * 0.0008, p1 - wn * 0.0008, p0 - wn * 0.0008, (p0 + p1) * 0.5 - mid, char_c)
	K.tube(K.s(k, "glow"), [xf * Vector3(-0.088, 0.014, 0.118), xf * Vector3(0, 0.002, 0.112), xf * Vector3(0.088, 0.014, 0.118)], 0.0025, Color(1.0, 0.45, 0.1, 0.8), 4)
	var fc := xf * Vector3(0, 0.05, 0.12)
	# (the shared flame, flame_fx.gd: Dec 14; it turns to the camera in its shader, so it is written in place)
	load("res://scripts/flame_fx.gd").add(K.s(k, "flame"), fc - Vector3(0, 0.055, 0), 0.12, 0.022, {"seed": fposmod(yaw * 0.37, 1.0), "embers": 0.3})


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
		K.tube(iron, [Vector3(x, y0, z), Vector3(x, line.call(z) + 0.86, z)], 0.011, IRON, 4, false)
		i += 1
	# upstairs: rail posts and a rail along the stairwell's two open sides
	var y := P.F2
	var ux := P.UP_RAIL_X
	var zc := P.HOLE_Z1 + 0.05
	var runs := [[Vector3(ux, y, P.HOLE_Z0 + 0.03), Vector3(ux, y, zc)], [Vector3(ux, y, zc), Vector3(-P.IX + 0.04, y, zc)]]
	for r: Array in runs:
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		var ends: Variant = false if r == runs[0] else 2   # (only the last has an end that isn't in a post)
		K.tube(wood, [a + Vector3(0, 0.95, 0), b + Vector3(0, 0.95, 0)], 0.032, DARK_OAK, 8, ends)
		K.tube(iron, [a + Vector3(0, 0.12, 0), b + Vector3(0, 0.12, 0)], 0.012, IRON, 6, ends)
		var n := int(a.distance_to(b) / 0.15)
		for j in range(1, n):
			var p := a.lerp(b, float(j) / n)
			K.tube(iron, [p + Vector3(0, 0.0, 0), p + Vector3(0, 0.93, 0)], 0.01, IRON, 4, false)
	for p: Vector3 in [Vector3(ux, y, P.HOLE_Z0 + 0.03), Vector3(ux, y, zc)]:
		K.bevel_box(wood, Transform3D(Basis(), p + Vector3(0, 0.5, 0)), Vector3(0.09, 1.0, 0.09), 0.01, DARK_OAK)
