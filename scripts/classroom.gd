# The classroom (Ted, Dec 3: "an enterable classroom, not a full school... desks, blackboards, bulletin boards with
# simple math and spelling, an atlas, appropriate props, nothing too small, room to maneuver"). One room in a little
# brick schoolhouse with a flat roof. Inside: nine double desks with their chairs in three rows, wide aisles between;
# the teacher's desk; two blackboards on the back wall (sums on one, spelling on the other); an alphabet strip over
# them; two bulletin boards on the right wall (spelling words, math facts) with the children's drawings pinned over
# them and a clock between; a low bookshelf under the left windows with a globe on it; a round reading table by the
# front window with a big atlas open on it; coat hooks with backpacks by the door. build() is what you bump into
# (HollowBuildings' Bld, the music store's materials); dress() is the fine work.
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const MS = preload("res://scripts/music_store.gd")

const W := 12.0
const D := 10.0
const H := 3.6
const T := 0.25
const FLOOR := 0.12
const BRICK := ["#b4533c", "#c48d5c", "#8f8c87", "#9c5a44"]     # red, tan, grey, dark (by look)
const WAINSCOT := ["#9cc4a6", "#e7d38c", "#a8c1df", "#e6ab95"]  # mint, butter, blue, peach
const CREAM := Color(0.95, 0.93, 0.87)
const WOOD := Color("#a77a4e")
const STEEL := Color(0.36, 0.37, 0.4)

# Where things stand (holder space: +z the street).
const DOOR := [-4.4, 1.2, 2.4]           # the front door: middle x, width, top
const SIDE_DOOR := [-3.6, 1.2, 2.4]      # the door in the right wall: middle z, width, top
const BOARD := [-4.6, 0.6, 0.9, 2.2]     # the big blackboard: x0, x1, y0, y1 (back wall)
const BOARD2 := [1.3, 3.9, 1.0, 2.1]     # the spelling board beside it
const ROWS := [-1.4, 0.6, 2.6]           # the desks' middles (z)...
const COLS := [-3.6, -0.6, 2.4]          # ...and (x)
const TEACHER := Vector3(2.6, FLOOR, -3.1)
const TABLE := Vector3(4.6, FLOOR, 3.5)  # the round reading table
const SHELF := [-3.9, 2.9]               # the bookshelf under the left windows (z)
const PINS := [[-2.5, -0.4], [0.3, 2.4]] # the bulletin boards on the right wall (z)
const PIN_Y := [1.0, 2.2]
const SEATS := [Color("#d6483c"), Color("#3f77c4"), Color("#e8b93a"), Color("#4f9e5c")]


static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var brick := Color(BRICK[look])
	var trim := CREAM
	var hw := W * 0.5
	var hd := D * 0.5
	var ops := {
		"front": [HB._op(DOOR[0], DOOR[1], FLOOR, DOOR[2], "door"), HB._op(-0.6, 2.2, 1.0, 2.6, "win"), HB._op(3.0, 2.2, 1.0, 2.6, "win")],
		"left": [HB._op(-2.8, 1.6, 0.95, 2.7, "win"), HB._op(0.0, 1.6, 0.95, 2.7, "win"), HB._op(2.8, 1.6, 0.95, 2.7, "win")],
		"right": [HB._op(SIDE_DOOR[0], SIDE_DOOR[1], FLOOR, SIDE_DOOR[2], "door")],
	}
	b.shell(MS.BRICKW, W, D, 0.0, H, ops, brick, trim, null, true, T, true, HB.TRIM)
	b.shell(HB.STONE, W + 0.12, D + 0.12, 0.0, 0.55, ops, Color("#a8a39a"), trim, null, false, T + 0.02, false)
	# flat roof, a cornice, a low parapet with a coping
	b.ab(MS.SCREED, Vector3(-hw + T, H - 0.25, -hd + T), Vector3(hw - T, H - 0.05, hd - T), Color("#a29f98"))
	b.shell(MS.PAINT, W + 0.3, D + 0.3, H - 0.3, H + 0.05, {}, trim, trim, null, false, T + 0.15, false)
	b.shell(MS.BRICKW, W, D, H + 0.05, H + 0.5, {}, brick, trim)
	b.shell(MS.PAINT, W + 0.12, D + 0.12, H + 0.5, H + 0.62, {}, trim, trim, null, false, T + 0.12, false)
	HB._step(b, DOOR[0], hd, 1.8, Color("#b7b2a8"))
	# a wooden floor; plaster over a painted wainscot; a plain ceiling
	b.ab(HB.PLANKS, Vector3(-hw + T, 0.0, -hd + T), Vector3(hw - T, FLOOR, hd - T), Color("#c39a6b"))
	# (the builder's own plaster and plain paint: the music store's are worn on purpose, and this room is kept nice)
	b.shell(HB.PLASTER, W - T * 2.0 + 0.012, D - T * 2.0 + 0.012, FLOOR + 0.01, H - 0.27, MS._wider(ops, 0.06), Color("#f3efe6"), trim, null, false, 0.012, false)
	b.shell(HB.TRIM, W - T * 2.0 + 0.03, D - T * 2.0 + 0.03, FLOOR - 0.02, 0.98, MS._wider(ops, 0.1), Color(WAINSCOT[look]), trim, null, false, 0.036, false)
	b.ab(HB.PLASTER, Vector3(-hw + T + 0.05, H - 0.29, -hd + T + 0.05), Vector3(hw - T - 0.05, H - 0.255, hd - T - 0.05), Color("#f6f3ec"), false)
	# the desks, each with two chairs behind it (the chair colours go round the four)
	var n := 0
	for z: float in ROWS:
		for x: float in COLS:
			_desk(b, HB, Vector3(x, FLOOR, z), SEATS[(n + look) % SEATS.size()])
			n += 1
	_teacher(b, HB)
	_boards(b, HB)
	_shelf(b, HB)
	# the bulletin boards' frames (the cork and what's pinned on it are dress()'s)
	var xi := hw - T
	for pz: Array in PINS:
		b.ab(MS.PAINT, Vector3(xi - 0.036, PIN_Y[0] - 0.05, float(pz[0]) - 0.05), Vector3(xi - 0.009, PIN_Y[1] + 0.05, float(pz[1]) + 0.05), WOOD.lightened(0.1), false)
	# the reading table (dress() draws it)
	b.cbox(Vector3(TABLE.x, FLOOR + 0.37, TABLE.z), Vector3(1.1, 0.74, 1.1))


# A double desk: a wooden top on a steel frame with a shelf under it, two chairs behind.
static func _desk(b, HB, c: Vector3, seat: Color) -> void:
	b.ab(HB.TIMBER, c + Vector3(-0.65, 0.7, -0.28), c + Vector3(0.65, 0.74, 0.28), Color("#d9b57f"))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var lc := c + Vector3(sx * 0.6, 0, sz * 0.23)
			b.ab(HB.IRON, lc + Vector3(-0.02, 0, -0.02), lc + Vector3(0.02, 0.7, 0.02), STEEL, false)
	b.ab(HB.IRON, c + Vector3(-0.59, 0.55, -0.195), c + Vector3(0.59, 0.57, 0.195), STEEL.darkened(0.25), false)
	for sx: float in [-1.0, 1.0]:
		var cc := c + Vector3(sx * 0.33, 0, 0.56)
		b.ab(MS.PAINT, cc + Vector3(-0.2, 0.4, -0.19), cc + Vector3(0.2, 0.44, 0.19), seat)
		b.ab(MS.PAINT, cc + Vector3(-0.2, 0.6, 0.2), cc + Vector3(0.2, 0.86, 0.23), seat)
		for lx: float in [-0.16, 0.16]:
			for lz: float in [-0.15, 0.15]:
				b.ab(HB.IRON, cc + Vector3(lx - 0.015, 0, lz - 0.015), cc + Vector3(lx + 0.015, 0.4, lz + 0.015), STEEL, false)
			b.ab(HB.IRON, cc + Vector3(lx - 0.012, 0.44, 0.236), cc + Vector3(lx + 0.012, 0.84, 0.256), STEEL, false)


# The teacher's desk (two pedestals of drawers, a panel at the front) and chair.
static func _teacher(b, HB) -> void:
	var c := TEACHER
	var body := Color("#8a6a4c")
	b.ab(HB.TIMBER, c + Vector3(-0.8, 0.74, -0.4), c + Vector3(0.8, 0.78, 0.4), Color("#9c7650"))
	for sx: float in [-1.0, 1.0]:
		b.ab(MS.PAINT, c + Vector3(-0.78 if sx < 0.0 else 0.38, 0, -0.37), c + Vector3(-0.38 if sx < 0.0 else 0.78, 0.74, 0.37), body)
	b.ab(MS.PAINT, c + Vector3(-0.375, 0.25, 0.33), c + Vector3(0.375, 0.735, 0.36), body.darkened(0.08))
	var cc := c + Vector3(0, 0, -0.78)
	b.ab(MS.PAINT, cc + Vector3(-0.25, 0.44, -0.22), cc + Vector3(0.25, 0.49, 0.22), Color("#3c4a5c"))
	b.ab(MS.PAINT, cc + Vector3(-0.25, 0.62, -0.27), cc + Vector3(0.25, 1.02, -0.23), Color("#3c4a5c"))
	for lx: float in [-0.21, 0.21]:
		for lz: float in [-0.18, 0.18]:
			b.ab(HB.IRON, cc + Vector3(lx - 0.016, 0, lz - 0.016), cc + Vector3(lx + 0.016, 0.44, lz + 0.016), STEEL, false)
		b.ab(HB.IRON, cc + Vector3(lx - 0.014, 0.49, -0.26), cc + Vector3(lx + 0.014, 0.98, -0.24), STEEL, false)


# The blackboards' wooden frames and chalk trays (the slate and the chalk are dress()'s).
static func _boards(b, HB) -> void:
	var zb := -D * 0.5 + T
	for bd: Array in [BOARD, BOARD2]:
		var x0: float = bd[0]
		var x1: float = bd[1]
		var y0: float = bd[2]
		var y1: float = bd[3]
		b.ab(HB.TIMBER, Vector3(x0 - 0.07, y0 - 0.07, zb + 0.012), Vector3(x1 + 0.07, y1 + 0.07, zb + 0.045), WOOD, false)
		b.ab(HB.TIMBER, Vector3(x0 - 0.02, y0 - 0.11, zb + 0.02), Vector3(x1 + 0.02, y0 - 0.075, zb + 0.13), WOOD.darkened(0.15), false)


# A low open bookshelf along the left wall, under the windows.
static func _shelf(b, HB) -> void:
	# (the faces are kept 6 mm or more out of each other's planes and the wainscot's: the flicker check)
	var x0 := -W * 0.5 + T + 0.035
	var x1 := x0 + 0.36
	var z0: float = SHELF[0]
	var z1: float = SHELF[1]
	var col := Color("#e9e2d2")
	b.ab(MS.PAINT, Vector3(x0, FLOOR - 0.012, z0 + 0.006), Vector3(x0 + 0.02, 0.84, z1 - 0.006), col.darkened(0.06), false)
	b.ab(MS.PAINT, Vector3(x0 + 0.02, FLOOR, z0 + 0.02), Vector3(x1 - 0.015, 0.2, z1 - 0.02), col.darkened(0.15), false)
	b.ab(MS.PAINT, Vector3(x0 + 0.032, 0.5, z0 + 0.02), Vector3(x1 - 0.008, 0.52, z1 - 0.02), col, false)
	b.ab(HB.TIMBER, Vector3(x0 + 0.008, 0.845, z0 - 0.02), Vector3(x1 + 0.03, 0.88, z1 + 0.02), WOOD, false)
	for z: float in [z0 + 0.01, -1.6, 0.6, z1 - 0.01]:
		b.ab(MS.PAINT, Vector3(x0 + 0.026, FLOOR - 0.006, z - 0.01), Vector3(x1 + 0.01, 0.84, z + 0.01), col, false)
	b.cbox(Vector3((x0 + x1) * 0.5 + 0.005, (FLOOR + 0.88) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0 + 0.03, 0.88 - FLOOR, z1 - z0 + 0.04))


# ---------------------------------------------------------------- the fine work

static var _cache := {}


static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


static func _shader(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var sm := ShaderMaterial.new()
	sm.shader = sh
	return sm


static func _mat(m: String) -> Material:
	match m:
		"paint": return RM._paint(Color.WHITE, 0.6, 0.0)
		"gloss": return RM._paint(Color.WHITE, 0.25, 0.0)
		"iron": return RM._paint(Color.WHITE, 0.45, 0.4)
		"paper": return RM._paint(Color.WHITE, 0.92, 0.0)
		"bulb": return RM._glow(Color(0.96, 0.98, 1.0), 1.5)
		"cloth":
			var c := RM._paint(Color.WHITE, 0.88, 0.0)
			c.cull_mode = BaseMaterial3D.CULL_DISABLED
			return c
		"board": return _shader(BOARD_SHADER)
		"chalk": return _shader(CHALK_SHADER)
		"cork": return _shader(CORK_SHADER)
		"art": return _shader(ART_SHADER)
		"atlas": return _shader(ATLAS_SHADER)
		"globe": return _shader(GLOBE_SHADER)
	return RM._paint(Color.WHITE, 0.5, 0.0)


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	if not _cache.has(look):
		var k := {}
		_sign(k)
		_slates(k)
		_alphabet(k)
		_bulletins(k)
		_clock(k)
		_desk_things(k)
		_teacher_things(k)
		_books(k)
		_globe_and_plant(k)
		_reading_table(k)
		_hooks(k)
		_lights(k)
		var mesh := ArrayMesh.new()
		var names: Array = k.keys()
		names.sort()
		for m: String in names:
			var st: SurfaceTool = k[m]
			st.index()
			st.generate_normals()
			st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, _mat(m))
		_cache[look] = mesh
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[look]
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	for at: Vector3 in [Vector3(-3.0, 3.0, 0.0), Vector3(1.5, 3.0, -2.0), Vector3(1.5, 3.0, 2.2)]:
		var l := OmniLight3D.new()
		l.light_color = Color(0.98, 0.97, 0.92)
		l.light_energy = 0.7
		l.omni_range = 6.0
		l.light_specular = 0.0
		l.light_volumetric_fog_energy = 0.0
		l.position = at
		root.add_child(l)


# Lettering on a wall: `wall` turns +z (the way _text_flat faces) to face out of that wall; `at` is the middle of
# the line's baseline in the building's space.
static func _text(st: SurfaceTool, txt: String, at: Vector3, yaw: float, h: float, fit: float, col: Color, bold := 0.0) -> void:
	var TF = load("res://scripts/town_fronts.gd")
	P.into(st, Transform3D(Basis(Vector3.UP, yaw), at), func(u: SurfaceTool) -> void:
		TF._text_flat(u, txt, Vector3.ZERO, h, fit, col, bold))


# A flat rectangle facing `n` (clockwise seen from the front), UV -1..1 across it.
static func _card(st: SurfaceTool, c: Vector3, n: Vector3, w: float, h: float, col: Color) -> void:
	var side := Vector3.UP.cross(n).normalized()
	st.set_color(col)
	st.set_normal(n)
	for v: Array in [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]:
		st.set_uv(Vector2(v[0], -v[1]))
		st.add_vertex(c + side * w * 0.5 * v[0] + Vector3.UP * h * 0.5 * v[1])


# The right wall's inside: local x runs along the wall (+z), local z out into the room.
static func _rw(u: float, y: float, out: float) -> Vector3:
	return Vector3(W * 0.5 - T - out, y, u)


# ---- outside

static func _sign(k: Dictionary) -> void:
	var paint := _s(k, "paint")
	var hd := D * 0.5
	var c := Vector3(DOOR[0], 2.95, hd + 0.035)
	P.sb(paint, c, Vector3(1.6, 0.46, 0.05), 0.015, CREAM, Basis(), 1)
	P.sb(paint, c + Vector3(0, 0, -0.008), Vector3(1.7, 0.56, 0.04), 0.015, Color("#2f5a48"), Basis(), 1)
	_text(_s(k, "gloss"), "Room 7", Vector3(c.x - 0.12, c.y - 0.1, c.z + 0.026), 0.0, 0.22, 1.1, Color("#2f5a48"), 0.4)
	var gloss := _s(k, "gloss")   # an apple for the teacher
	var ap := c + Vector3(0.56, -0.1, 0.03)
	P.blob(gloss, ap, Vector3(0.085, 0.08, 0.04), Color("#c8312a"), 0.05, 0.0, Color(-1, 0, 0), 5)
	P.tube(gloss, [ap + Vector3(0, 0.15, 0.03), ap + Vector3(0.01, 0.2, 0.03)], 0.008, Color("#5a3a1e"), 4)
	P.blob(gloss, ap + Vector3(0.03, 0.165, 0.025), Vector3(0.035, 0.012, 0.012), Color("#4c9a3c"), 0.0, 0.0, Color(-1, 0, 0), 3)


# ---- the blackboards: slate, chalk, chalk on the trays, a felt eraser

static func _slates(k: Dictionary) -> void:
	var slate := _s(k, "board")
	var chalk := _s(k, "chalk")
	var zb := -D * 0.5 + T + 0.054
	for bd: Array in [BOARD, BOARD2]:
		_card(slate, Vector3((bd[0] + bd[1]) * 0.5, (bd[2] + bd[3]) * 0.5, zb), Vector3.BACK, bd[1] - bd[0], bd[3] - bd[2], Color("#2d4a3b"))
	var cz := zb + 0.002
	var ink := Color(0.93, 0.93, 0.9)
	_text(chalk, "Math Time!", Vector3(-2.0, 1.96, cz), 0.0, 0.15, 2.4, ink, 0.25)
	var left := ["2 + 3 = 5", "7 - 4 = 3", "6 + 6 = 12", "10 - 1 = ?"]
	var right := ["3 x 4 = 12", "5 + 5 = 10", "8 - 2 = 6", "9 + 3 = ?"]
	for i in 4:
		var y := 1.68 - i * 0.2
		_text(chalk, left[i], Vector3(-3.35, y, cz), 0.0, 0.11, 1.9, ink)
		_text(chalk, right[i], Vector3(-0.85, y, cz), 0.0, 0.11, 1.9, ink)
	_text(chalk, "Spelling", Vector3(2.6, 1.84, cz), 0.0, 0.14, 2.2, Color(0.98, 0.9, 0.55), 0.25)
	var words := ["cat   hat   bat", "sun   fun   run", "tree   bee   see"]
	for i in 3:
		_text(chalk, words[i], Vector3(2.6, 1.6 - i * 0.19, cz), 0.0, 0.11, 2.3, ink)
	# a chalk underline under each heading
	CP._quad(chalk, Vector3(-2.75, 1.92, cz), Vector3(-1.25, 1.92, cz), Vector3(-1.25, 1.906, cz), Vector3(-2.75, 1.906, cz), ink, Vector3.BACK)
	CP._quad(chalk, Vector3(2.05, 1.8, cz), Vector3(3.15, 1.8, cz), Vector3(3.15, 1.786, cz), Vector3(2.05, 1.786, cz), Color(0.98, 0.9, 0.55), Vector3.BACK)
	# chalk and erasers on the trays
	var paint := _s(k, "paint")
	var tz := -D * 0.5 + T + 0.08
	for bd: Array in [BOARD, BOARD2]:
		var ty: float = bd[2] - 0.075
		var x1: float = bd[1]
		P.sb(paint, Vector3(x1 - 0.35, ty + 0.03, tz), Vector3(0.16, 0.035, 0.06), 0.008, Color("#7a5232"), Basis(), 1)
		P.sb(paint, Vector3(x1 - 0.35, ty + 0.008, tz), Vector3(0.155, 0.016, 0.055), 0.006, Color("#5a5a60"), Basis(), 1)
		for i in 3:
			var cx: float = float(bd[0]) + 0.4 + i * 0.12
			var cc: Color = [Color(0.96, 0.96, 0.94), Color(0.98, 0.86, 0.4), Color(0.96, 0.62, 0.7)][i]
			P.tube(paint, [Vector3(cx, ty + 0.01, tz - 0.02), Vector3(cx + 0.08, ty + 0.01, tz + 0.01)], 0.009, cc, 6)


# The alphabet over the blackboards: a card a letter, capitals and small letters.
static func _alphabet(k: Dictionary) -> void:
	var paper := _s(k, "paper")
	var ink := _s(k, "gloss")
	var zb := -D * 0.5 + T + 0.033
	var cols := [Color("#f6c6cf"), Color("#c9e3f4"), Color("#fbe6a6"), Color("#cfe9c6"), Color("#e2d3f2")]
	var letters := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	for i in 26:
		var x := -5.2 + i * 0.416
		_card(paper, Vector3(x, 2.6, zb), Vector3.BACK, 0.36, 0.34, cols[i % cols.size()])
		var L := letters.substr(i, 1)
		_text(ink, L + L.to_lower(), Vector3(x, 2.5, zb + 0.002), 0.0, 0.17, 0.32, Color("#2b3a55"), 0.2)


# The bulletin boards: cork in a frame, a paper border, a heading, cards pinned on, drawings pinned over them.
static func _bulletins(k: Dictionary) -> void:
	var cork := _s(k, "cork")
	var paper := _s(k, "paper")
	var ink := _s(k, "gloss")
	var yaw := -PI * 0.5   # (+z turned to face -x: out of the right wall)
	var n := Vector3.LEFT
	var lists := [["Spelling Words", Color("#f3a5b5"), ["apple", "house", "friend", "school", "happy", "garden"]],
			["Math Facts", Color("#a9d4f0"), ["1 + 1 = 2", "2 + 2 = 4", "3 + 3 = 6", "4 + 4 = 8", "5 + 5 = 10", "6 + 6 = 12"]]]
	var y0: float = PIN_Y[0]
	var y1: float = PIN_Y[1]
	for bi in 2:
		var u0: float = PINS[bi][0]
		var u1: float = PINS[bi][1]
		var um := (u0 + u1) * 0.5
		var wd := u1 - u0
		var lst: Array = lists[bi]
		_card(cork, _rw(um, (y0 + y1) * 0.5, 0.058), n, wd, y1 - y0, Color("#b98d5c"))
		# the border: four strips of coloured paper
		var bc: Color = lst[1]
		_card(paper, _rw(um, y1 - 0.04, 0.06), n, wd, 0.08, bc)
		_card(paper, _rw(um, y0 + 0.04, 0.06), n, wd, 0.08, bc)
		_card(paper, _rw(u0 + 0.04, (y0 + y1) * 0.5, 0.0605), n, 0.08, y1 - y0 - 0.16, bc)
		_card(paper, _rw(u1 - 0.04, (y0 + y1) * 0.5, 0.0605), n, 0.08, y1 - y0 - 0.16, bc)
		# the heading on a strip of paper
		_card(paper, _rw(um, y1 - 0.2, 0.062), n, wd * 0.7, 0.17, Color(0.99, 0.98, 0.94))
		_text(ink, lst[0], _rw(um, y1 - 0.25, 0.064), yaw, 0.1, wd * 0.62, Color("#2b3a55"), 0.3)
		# six cards, two columns, each with a pin
		var words: Array = lst[2]
		for i in 6:
			var u := um + (-0.48 if i % 2 == 0 else 0.48) * wd * 0.5
			var y := y1 - 0.47 - int(i / 2) * 0.24
			var tilt := (0.03 if i % 3 == 0 else -0.025)
			var cc := _rw(u, y, 0.063)
			P.into(paper, Transform3D(Basis(Vector3.LEFT, tilt), Vector3.ZERO), func(t: SurfaceTool) -> void:
				_card(t, cc, n, wd * 0.42, 0.2, Color(1, 1, 1)))
			_text(ink, words[i], _rw(u, y - 0.035, 0.065), yaw, 0.075, wd * 0.36, Color("#3a3a3a") if bi == 0 else Color("#1f4f8a"))
			P.blob(ink, _rw(u, y + 0.07, 0.066), Vector3(0.012, 0.012, 0.012), [Color("#d33"), Color("#36c"), Color("#2a2"), Color("#e90")][i % 4], 0.0, 0.0, Color(-1, 0, 0), 3)
		# two drawings pinned up over each board
		var art := _s(k, "art")
		for j in 2:
			var u := u0 + wd * (0.27 + 0.46 * j)
			var design := bi * 2 + j
			var c := _rw(u, 2.5, 0.033)
			art.set_color(Color(float(design) / 8.0 + 0.01, 0, 0))
			art.set_normal(n)
			for v: Array in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
				art.set_uv(Vector2(v[0], v[1]))
				art.add_vertex(c + Vector3(0, 0, -0.22 * v[0]) + Vector3.UP * 0.17 * v[1])
			P.blob(ink, c + Vector3(-0.004, 0.13, 0), Vector3(0.012, 0.012, 0.012), Color("#e33"), 0.0, 0.0, Color(-1, 0, 0), 3)


# A school clock on the right wall between the boards.
static func _clock(k: Dictionary) -> void:
	var paint := _s(k, "paint")
	var gloss := _s(k, "gloss")
	var c := _rw((PINS[0][1] + PINS[1][0]) * 0.5, 2.68, 0.0)
	var xf := Transform3D(Basis(Vector3.BACK, PI * 0.5), c)   # (lathe up = out of the wall, -x)
	P.into(gloss, xf, func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, 0.0, Color(0.12, 0.12, 0.14)], [0.2, 0.0], [0.205, 0.04], [0.19, 0.05], [0.18, 0.035, Color(0.98, 0.98, 0.96)], [0.0, 0.035]], Vector3.ZERO, 28))
	for i in 12:
		var a := TAU * i / 12.0
		var p := c + Vector3(-0.037, cos(a) * 0.15, sin(a) * 0.15)
		P.hbox(paint, p, Vector3(0.004, 0.035 if i % 3 == 0 else 0.022, 0.012), Color(0.1, 0.1, 0.12), Basis(Vector3.RIGHT, -a))
	for hand: Array in [[2.2, 0.1, 0.014], [0.6, 0.15, 0.009]]:   # (ten past two)
		var a: float = hand[0]
		var dir := Vector3(0, cos(a), sin(a))
		P.hbox(paint, c + Vector3(-0.042, 0, 0) + dir * float(hand[1]) * 0.42, Vector3(0.004, float(hand[1]), float(hand[2])), Color(0.08, 0.08, 0.1), Basis(Vector3.RIGHT, -a))
	P.blob(paint, c + Vector3(-0.048, -0.012, 0), Vector3(0.012, 0.012, 0.012), Color(0.8, 0.15, 0.12), 0.0, 0.0, Color(-1, 0, 0), 3)


# ---- desks and what's on them

static func _desk_things(k: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()   # (its own: the global one shifts seeded test layouts)
	rng.seed = 7311
	var paint := _s(k, "paint")
	var paper := _s(k, "paper")
	var book_cols := [Color("#c0392b"), Color("#2e6da4"), Color("#e2b33c"), Color("#3e8e5a"), Color("#8e5aa8"), Color("#e07b39")]
	for z: float in ROWS:
		for x: float in COLS:
			var top := FLOOR + 0.74
			for sx: float in [-1.0, 1.0]:
				var at := Vector3(x + sx * 0.33, top, z + 0.02)
				match rng.randi() % 4:
					0:   # a closed book
						var yaw := rng.randf_range(-0.4, 0.4)
						P.sb(paint, at + Vector3(0, 0.02, 0), Vector3(0.22, 0.035, 0.3), 0.006, book_cols[rng.randi() % book_cols.size()], Basis(Vector3.UP, yaw), 1)
						P.hbox(paper, at + Vector3(0.006, 0.02, 0), Vector3(0.2, 0.026, 0.285), Color(0.97, 0.95, 0.88), Basis(Vector3.UP, yaw))
					1:   # an open exercise book and a pencil
						var yaw := rng.randf_range(-0.25, 0.25)
						for s: float in [-1.0, 1.0]:
							P.hbox(paper, at + Vector3(s * 0.105, 0.004, 0).rotated(Vector3.UP, yaw), Vector3(0.2, 0.006, 0.28), Color(0.98, 0.98, 0.95), Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, s * 0.04))
						var pa := at + Vector3(0.12, 0.012, 0.18)
						P.tube(paint, [pa, pa + Vector3(0.17, 0, -0.05)], 0.006, Color("#f2c230"), 6)
						P.tube(paint, [pa + Vector3(0.17, 0, -0.05), pa + Vector3(0.195, 0, -0.057)], 0.003, Color("#d9b58a"), 6)
					2:   # a pencil case
						P.sb(paint, at + Vector3(0, 0.03, -0.05), Vector3(0.22, 0.05, 0.08), 0.02, book_cols[rng.randi() % book_cols.size()].lightened(0.2), Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)), 2)
					_:
						pass


static func _teacher_things(k: Dictionary) -> void:
	var c := TEACHER + Vector3(0, 0.78, 0)
	var paint := _s(k, "paint")
	var gloss := _s(k, "gloss")
	var paper := _s(k, "paper")
	# an apple
	var ap := c + Vector3(-0.55, 0.0, 0.18)
	P.blob(gloss, ap, Vector3(0.05, 0.045, 0.05), Color("#c8312a"), 0.06, 0.4, Color(-1, 0, 0), 6)
	P.tube(gloss, [ap + Vector3(0, 0.085, 0), ap + Vector3(0.008, 0.11, 0)], 0.005, Color("#5a3a1e"), 4)
	P.blob(gloss, ap + Vector3(0.018, 0.095, 0), Vector3(0.022, 0.006, 0.01), Color("#4c9a3c"), 0.0, 0.0, Color(-1, 0, 0), 3)
	# a pile of books
	var y := 0.0
	for i in 3:
		var col: Color = [Color("#7a2e2a"), Color("#28507a"), Color("#3b6e46")][i]
		var sz := Vector3(0.3 - i * 0.02, 0.05, 0.22 - i * 0.01)
		P.sb(paint, c + Vector3(0.45, y + sz.y * 0.5, -0.05), sz, 0.006, col, Basis(Vector3.UP, 0.15 * (i - 1)), 1)
		y += sz.y
	# a pencil pot with pencils, a stack of papers, a little bell
	P.lathe(gloss, [[0.0, 0.0, Color("#3a6ea5")], [0.045, 0.0], [0.045, 0.11], [0.04, 0.11], [0.04, 0.01], [0.0, 0.01]], c + Vector3(0.1, 0, -0.18), 12)
	for i in 4:
		var a := TAU * i / 4.0
		var base := c + Vector3(0.1 + cos(a) * 0.018, 0.02, -0.18 + sin(a) * 0.018)
		P.tube(paint, [base, base + Vector3(cos(a) * 0.03, 0.17, sin(a) * 0.03)], 0.006, [Color("#f2c230"), Color("#d33"), Color("#36c"), Color("#2a2")][i], 6)
	P.hbox(paper, c + Vector3(-0.15, 0.015, -0.05), Vector3(0.24, 0.03, 0.32), Color(0.98, 0.98, 0.95))
	P.lathe(gloss, [[0.0, 0.0, Color("#c9a23a")], [0.06, 0.0], [0.05, 0.03], [0.03, 0.06], [0.01, 0.075], [0.012, 0.09], [0.0, 0.095]], c + Vector3(-0.6, 0, -0.2), 14)
	# drawer pulls on the teacher's side
	for sx: float in [-0.58, 0.58]:
		for dy: float in [0.2, 0.42, 0.62]:
			P.hbox(gloss, TEACHER + Vector3(sx, dy, -0.385), Vector3(0.1, 0.018, 0.018), Color("#c9a23a"))


# ---- the bookshelf's books, the globe, a plant

static func _books(k: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4410
	var paint := _s(k, "paint")
	var x0 := -W * 0.5 + T + 0.075
	var cols := [Color("#a83232"), Color("#2b5d8c"), Color("#d8a63a"), Color("#3a7d4f"), Color("#6c4a8c"), Color("#d26a32"), Color("#2f8a8a"), Color("#e8e0cc")]
	var bays := [[SHELF[0] + 0.03, -1.62], [-1.58, 0.58], [0.62, SHELF[1] - 0.03]]
	for y: float in [0.2, 0.52]:
		for bay: Array in bays:
			var z: float = bay[0] + 0.02
			var full := rng.randf_range(0.55, 0.9)
			var stop: float = lerpf(bay[0], bay[1], full)
			while z < stop:
				var th := rng.randf_range(0.03, 0.06)
				var hgt := rng.randf_range(0.17, 0.26)
				var dp := rng.randf_range(0.2, 0.26)
				P.hbox(paint, Vector3(x0 + dp * 0.5, y + hgt * 0.5, z + th * 0.5), Vector3(dp, hgt, th), cols[rng.randi() % cols.size()])
				z += th + 0.004
			# the last one leans on its neighbour
			var lean := 0.25
			P.hbox(paint, Vector3(x0 + 0.11, y + 0.11 * cos(lean), z + 0.02 + 0.11 * sin(lean)), Vector3(0.22, 0.22, 0.035), cols[rng.randi() % cols.size()], Basis(Vector3.RIGHT, lean))


static func _globe_and_plant(k: Dictionary) -> void:
	var gloss := _s(k, "gloss")
	var top := 0.88
	var x := -W * 0.5 + T + 0.225
	# the globe: a stand, a tilted brass meridian, the world
	var g := Vector3(x, top, -2.0)
	P.lathe(gloss, [[0.0, 0.0, Color("#3b2a1e")], [0.11, 0.0], [0.1, 0.03], [0.03, 0.05], [0.02, 0.16], [0.0, 0.16]], g, 16)
	var ctr := g + Vector3(0, 0.36, 0)
	var tilt := Basis(Vector3.RIGHT, 0.41)
	var mer := []
	for i in 19:
		var a := PI * (0.1 + 0.8 * i / 18.0) + PI * 0.5
		mer.append(ctr + tilt * Vector3(0, sin(a), cos(a)) * 0.215)
	P.tube(gloss, mer, 0.007, Color("#c9a23a"), 5)
	P.tube(gloss, [g + Vector3(0, 0.15, 0), mer[mer.size() - 1]], 0.009, Color("#c9a23a"), 5)
	var globe := _s(k, "globe")
	P.into(globe, Transform3D(tilt, ctr), func(t: SurfaceTool) -> void:
		P.blob(t, Vector3(0, -0.2, 0), Vector3(0.2, 0.2, 0.2), Color.WHITE, 0.0, 0.0, Color(-1, 0, 0), 12))
	# a plant in a terracotta pot
	var pp := Vector3(x, top, 1.6)
	P.lathe(gloss, [[0.0, 0.0, Color("#b8623a")], [0.1, 0.0], [0.13, 0.17], [0.14, 0.17], [0.14, 0.2], [0.12, 0.2], [0.12, 0.18, Color("#4a3320")], [0.0, 0.18]], pp, 16)
	var rng := RandomNumberGenerator.new()
	rng.seed = 92
	var paint := _s(k, "paint")
	for i in 14:
		var a := TAU * i / 14.0 + rng.randf() * 0.3
		var up := rng.randf_range(0.5, 1.1)
		var base := pp + Vector3(0, 0.18, 0)
		var tip := base + Vector3(cos(a) * 0.2, 0.16 + up * 0.18, sin(a) * 0.2)
		P.tube(paint, [base, base.lerp(tip, 0.5) + Vector3(0, 0.05, 0), tip], 0.006, Color("#3f7d3a"), 4)
		var dir := (tip - base).normalized()
		var dx := dir.cross(Vector3.UP).normalized()
		P.into(paint, Transform3D(Basis(dx, dir, dx.cross(dir)), tip), func(t: SurfaceTool) -> void:
			P.blob(t, Vector3(0, -0.02, 0), Vector3(0.04, 0.08, 0.012), Color("#4f9a45").darkened(rng.randf() * 0.25), 0.0, 0.0, Color(-1, 0, 0), 3))


# ---- the reading table and the atlas

static func _reading_table(k: Dictionary) -> void:
	var gloss := _s(k, "gloss")
	var c := TABLE
	P.lathe(gloss, [[0.0, 0.0, Color("#6b4a30")], [0.3, 0.0], [0.3, 0.03], [0.07, 0.06], [0.06, 0.66], [0.12, 0.68], [0.0, 0.68]], c, 20)
	P.lathe(gloss, [[0.0, 0.68, Color("#a77a4e")], [0.55, 0.68], [0.56, 0.7, Color("#a57a4e")], [0.55, 0.72, Color("#a87b4f")], [0.0, 0.72]], c, 36)
	# the atlas: hard covers, and the two pages open on a map of a world, a little V at the spine
	var top := c + Vector3(0, 0.72, 0)
	var yaw := Basis(Vector3.UP, 0.5)
	var paint := _s(k, "paint")
	P.into(paint, Transform3D(yaw, top), func(t: SurfaceTool) -> void:
		for s: float in [-1.0, 1.0]:
			P.hbox(t, Vector3(s * 0.2, 0.006 + 0.008 * (1.0 if s > 0.0 else 0.6), 0), Vector3(0.4, 0.012, 0.56), Color("#24456e"), Basis(Vector3.BACK, s * 0.05)))
	var atlas := _s(k, "atlas")
	var pxf := Transform3D(yaw, top + Vector3(0, 0.02, 0))   # (written straight in: P.into drops UV, which the map needs)
	if true:
		var t := atlas
		for s: float in [-1.0, 1.0]:
			var x0 := 0.0
			var x1 := s * 0.37
			var y0 := 0.0
			var y1 := 0.018
			var a := Vector3(x0, y0, -0.26)
			var b := Vector3(x1, y1, -0.26)
			var cc := Vector3(x1, y1, 0.26)
			var d := Vector3(x0, y0, 0.26)
			# (UV: x -1..1 across both pages, the spine at 0; y -1..1 top to bottom)
			for v: Array in [[a, Vector2(0, -1)], [b, Vector2(s, -1)], [cc, Vector2(s, 1)], [a, Vector2(0, -1)], [cc, Vector2(s, 1)], [d, Vector2(0, 1)]] if s > 0.0 else [[a, Vector2(0, -1)], [cc, Vector2(s, 1)], [b, Vector2(s, -1)], [a, Vector2(0, -1)], [d, Vector2(0, 1)], [cc, Vector2(s, 1)]]:
				t.set_color(Color.WHITE)
				t.set_normal(yaw * Vector3.UP)
				t.set_uv(v[1])
				t.add_vertex(pxf * (v[0] as Vector3))


# ---- the coat hooks by the door

static func _hooks(k: Dictionary) -> void:
	var paint := _s(k, "paint")
	var iron := _s(k, "iron")
	var cloth := _s(k, "cloth")
	var z := D * 0.5 - T
	P.sb(paint, Vector3(-2.7, 1.55, z - 0.04), Vector3(1.5, 0.12, 0.024), 0.006, WOOD.lightened(0.1), Basis(), 1)
	var bags := {0: Color("#d0453a"), 2: Color("#3a6fc4"), 4: Color("#e6b833")}
	for i in 5:
		var x := -3.3 + i * 0.3
		P.tube(iron, [Vector3(x, 1.55, z - 0.05), Vector3(x, 1.56, z - 0.1), Vector3(x, 1.6, z - 0.12)], 0.008, Color(0.6, 0.6, 0.62), 5)
		if bags.has(i):
			var col: Color = bags[i]
			if i == 4:   # a raincoat
				P.blob(cloth, Vector3(x, 0.95, z - 0.1), Vector3(0.2, 0.32, 0.07), col, 0.08, 1.0, Color(-1, 0, 0), 6)
				P.blob(cloth, Vector3(x, 1.4, z - 0.09), Vector3(0.09, 0.07, 0.06), col.darkened(0.1), 0.0, 0.0, Color(-1, 0, 0), 4)
			else:   # a backpack: the bag, a front pocket, straps up to the hook
				var bc := Vector3(x, 1.05, z - 0.12)
				P.sb(cloth, bc + Vector3(0, 0.18, 0), Vector3(0.3, 0.36, 0.15), 0.06, col, Basis(), 2)
				P.sb(cloth, bc + Vector3(0, 0.1, -0.08), Vector3(0.22, 0.15, 0.05), 0.03, col.darkened(0.15), Basis(), 2)
				for s: float in [-1.0, 1.0]:
					P.tube(cloth, [bc + Vector3(s * 0.08, 0.36, 0.0), Vector3(x + s * 0.02, 1.6, z - 0.1)], 0.012, col.darkened(0.3), 4)


# ---- the strip lights

static func _lights(k: Dictionary) -> void:
	var paint := _s(k, "paint")
	var bulb := _s(k, "bulb")
	var y := H - 0.29
	for x: float in [-3.0, 0.0, 3.0]:
		for z: float in [-1.6, 1.8]:
			P.sb(paint, Vector3(x, y - 0.04, z), Vector3(1.3, 0.07, 0.32), 0.01, Color(0.93, 0.93, 0.92), Basis(), 1)
			P.hbox(bulb, Vector3(x, y - 0.078, z), Vector3(1.2, 0.006, 0.24), Color.WHITE)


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

# Slate: dark green, with the grey haze of old chalk wiped round in arcs.
const BOARD_SHADER := "shader_type spatial;\nrender_mode diffuse_burley;\nvarying vec3 lp;\n" + NOISE + """
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 c = COLOR.rgb;
	vec2 p = lp.xy;
	float grain = vn(vec3(p * 60.0, 0.0));
	float haze = vn(vec3(p.x * 1.4 + sin(p.y * 3.0) * 0.3, p.y * 2.6, 2.0)) * 0.7 + vn(vec3(p * 5.0, 4.0)) * 0.3;
	c *= 0.92 + 0.12 * grain;
	c = mix(c, vec3(0.42, 0.5, 0.46), smoothstep(0.5, 0.85, haze) * 0.35);
	ALBEDO = lin(c);
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
}
"""

# Chalk: the line's colour broken up by the slate's tooth.
const CHALK_SHADER := "shader_type spatial;\nrender_mode diffuse_burley;\nvarying vec3 lp;\n" + NOISE + """
void vertex() { lp = VERTEX; }
void fragment() {
	float tooth = h3(lp * 900.0) * 0.6 + vn(lp * 120.0) * 0.4;
	vec3 c = COLOR.rgb * (0.72 + 0.32 * tooth);
	ALBEDO = lin(c);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
"""

# Cork: warm brown, speckled light and dark.
const CORK_SHADER := "shader_type spatial;\nrender_mode diffuse_burley;\nvarying vec3 lp;\n" + NOISE + """
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 c = COLOR.rgb;
	float s = h3(lp * 260.0);
	float m = vn(lp * 30.0);
	c *= 0.86 + 0.22 * m;
	c = mix(c, c * 0.55, step(0.86, s));
	c = mix(c, c * 1.25, step(s, 0.08));
	ALBEDO = lin(c);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
"""

# The children's drawings, in crayon on white paper (UV -1..1; the design is COLOR.r * 8): a house under a sun,
# a flower, a rainbow over hills, a cat.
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
	// crayon: colour laid in diagonal strokes, paper showing through
	float strokes = 0.7 + 0.3 * vn(vec3(p.x * 40.0 + p.y * 40.0, p.y * 6.0, 1.0));
	vec3 col = vec3(0.98, 0.97, 0.93);
	vec3 ink = vec3(0.0);
	float a = 0.0;
	if (design == 0) {          // a house under a sun
		a = fill(length(p - vec2(0.85, 0.6)) - 0.22, px); ink = vec3(0.98, 0.8, 0.15); col = mix(col, ink, a * strokes);
		a = fill(sd_box(p, vec2(-0.2, -0.35), vec2(0.45, 0.35)), px); col = mix(col, vec3(0.9, 0.3, 0.25), a * strokes);
		a = fill(sd_tri(p, vec2(-0.75, 0.0), vec2(0.35, 0.0), vec2(-0.2, 0.5)), px); col = mix(col, vec3(0.5, 0.3, 0.18), a * strokes);
		a = fill(sd_box(p, vec2(-0.2, -0.5), vec2(0.1, 0.2)), px); col = mix(col, vec3(0.35, 0.22, 0.12), a);
		a = fill(sd_box(p, vec2(0.95, -0.92), vec2(1.4, 0.1)), px); col = mix(col, vec3(0.3, 0.7, 0.25), a * strokes);
	} else if (design == 1) {   // a flower
		for (int i = 0; i < 6; i++) {
			float t = float(i) * 1.047;
			a = fill(length(p - vec2(0.0, 0.25) - vec2(cos(t), sin(t)) * 0.24) - 0.17, px);
			col = mix(col, vec3(0.95, 0.45, 0.7), a * strokes);
		}
		a = fill(length(p - vec2(0.0, 0.25)) - 0.14, px); col = mix(col, vec3(0.98, 0.82, 0.2), a);
		a = fill(sd_box(p, vec2(0.0, -0.45), vec2(0.03, 0.45)), px); col = mix(col, vec3(0.25, 0.6, 0.2), a);
		a = fill(length((p - vec2(0.18, -0.45)) / vec2(1.0, 0.45)) * 0.45 - 0.08, px); col = mix(col, vec3(0.3, 0.65, 0.22), a * strokes);
	} else if (design == 2) {   // a rainbow over hills
		float r = length(p - vec2(0.0, -0.9));
		vec3 bands[6] = vec3[](vec3(0.9, 0.2, 0.2), vec3(0.98, 0.55, 0.15), vec3(0.98, 0.85, 0.2), vec3(0.3, 0.7, 0.3), vec3(0.25, 0.5, 0.9), vec3(0.55, 0.35, 0.8));
		for (int i = 0; i < 6; i++) {
			float r0 = 1.2 - float(i) * 0.11;
			a = fill(abs(r - r0 + 0.055) - 0.05, px);
			col = mix(col, bands[i], a * strokes);
		}
		a = fill(length((p - vec2(-0.7, -1.1)) / vec2(1.0, 0.6)) * 0.6 - 0.35, px); col = mix(col, vec3(0.35, 0.7, 0.3), a * strokes);
		a = fill(length((p - vec2(0.7, -1.15)) / vec2(1.0, 0.6)) * 0.6 - 0.36, px); col = mix(col, vec3(0.28, 0.62, 0.26), a * strokes);
	} else {                    // a cat
		a = fill(length((p - vec2(0.0, -0.35)) / vec2(1.0, 0.8)) * 0.8 - 0.42, px); col = mix(col, vec3(0.95, 0.6, 0.25), a * strokes);
		a = fill(length(p - vec2(0.0, 0.35)) - 0.3, px); col = mix(col, vec3(0.95, 0.6, 0.25), a * strokes);
		a = fill(sd_tri(p, vec2(-0.3, 0.45), vec2(-0.1, 0.6), vec2(-0.28, 0.82)), px); col = mix(col, vec3(0.95, 0.6, 0.25), a * strokes);
		a = fill(sd_tri(p, vec2(0.3, 0.45), vec2(0.28, 0.82), vec2(0.1, 0.6)), px); col = mix(col, vec3(0.95, 0.6, 0.25), a * strokes);
		a = fill(length(p - vec2(-0.11, 0.4)) - 0.04, px); col = mix(col, vec3(0.1), a);
		a = fill(length(p - vec2(0.11, 0.4)) - 0.04, px); col = mix(col, vec3(0.1), a);
		a = fill(abs(length(p - vec2(0.55, -0.3)) - 0.3) - 0.04, px) * step(p.x, 0.85) * step(-0.3, p.y); col = mix(col, vec3(0.9, 0.55, 0.22), a);
	}
	// a pencil border, a little wobbly
	float edge = max(abs(UV.x), abs(UV.y));
	col = mix(col, col * 0.85, smoothstep(0.93, 0.97, edge));
	ALBEDO = lin(col);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
"""

# The atlas: two pages (UV.x -1..1, the spine at 0), each a map of an invented world: blue sea, green and tan land,
# a grid of lines, a white margin, shading into the spine.
const ATLAS_SHADER := "shader_type spatial;\nrender_mode diffuse_burley;\n" + NOISE + """
void fragment() {
	vec2 p = UV;
	float page = sign(p.x);
	vec2 q = vec2(abs(p.x), p.y);
	float margin = step(q.x, 0.93) * step(0.06, q.x) * step(abs(q.y), 0.9);
	vec2 m = vec2(p.x * 1.5, p.y);
	float land = vn(vec3(m * 2.2, 1.0)) * 0.65 + vn(vec3(m * 6.0, 2.0)) * 0.25 + vn(vec3(m * 16.0, 3.0)) * 0.1;
	vec3 sea = mix(vec3(0.55, 0.75, 0.9), vec3(0.42, 0.64, 0.86), vn(vec3(m * 3.0, 5.0)));
	vec3 ground = mix(vec3(0.55, 0.75, 0.4), vec3(0.82, 0.72, 0.48), smoothstep(0.6, 0.75, land));
	vec3 c = mix(sea, ground, smoothstep(0.495, 0.505, land));
	c = mix(c, vec3(0.3, 0.42, 0.3), smoothstep(0.012, 0.0, abs(land - 0.5)) * 0.6);   // (coastlines)
	vec2 g = abs(fract(m * 4.0) - 0.5);
	c = mix(c, c * 0.8, smoothstep(0.02, 0.0, min(g.x, g.y)) * 0.6);
	c = mix(vec3(0.97, 0.95, 0.89), c, margin);
	c *= 0.75 + 0.25 * smoothstep(0.0, 0.2, q.x);   // (shade into the spine)
	ALBEDO = lin(c);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
"""

# The globe: seas and continents of an invented world, a grid of latitude and longitude. The sphere's own normal is
# its direction from the middle.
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
