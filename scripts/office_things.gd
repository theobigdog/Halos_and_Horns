# The furniture and the signs of office_pieces.gd (read its header): the counter, the number board, the ticket machine, cubicle walls, desks, the
# file shelf, pigeonholes, the door that says EXIT, the snack machine, Complaints, the plant in its tub, the signs. Drawn with office_pen.gd,
# front +z, origin the bottom middle (a sign's: its middle, its back against the wall).
extends RefCounted

const Pen = preload("res://scripts/office_pen.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")
const Room = preload("res://scripts/office_room.gd")

const COUNTERS := ["Plain", "Window, closed (go right)", "Flap (both teams, crouching)", "Document slot (demons only)", "Window, closed (go left)"]
const CUBICLES := ["Cloth panel", "Cloth panel with papers pinned to it"]
const DESKS := ["Bare", "With a computer", "The manager's", "Low table with old magazines"]
const SIGNS := ["Poster: your wait is important to us", "Dull painting: a gray sea", "Hanging sign: waiting room", "Complaints", "Form 1", "Please remain seated", "Management", "Mail room", "Files", "Snacks", "Take a number",
		"Motto: patience", "Motto: teamwork", "Motto: progress", "Employee of the eon"]
const EXITS := ["Door frame"]

const COUNTER := Vector3(3.0, 2.7, 0.9)
const TOP := 1.1                          # the counter's top
const BOARD := Vector3(6.0, 1.3, 0.22)
const TICKET := Vector3(0.46, 1.5, 0.4)
const CUBICLE := Vector3(1.6, 1.5, 0.07)
const DESK := Vector3(1.6, 0.75, 0.75)
const SHELF := Vector3(3.0, 5.4, 0.62)
const PIGEON := Vector3(2.4, 2.1, 0.42)
const EXIT := Vector3(2.7, 2.95, 0.24)
const SNACK := Vector3(1.0, 1.95, 0.85)
const COMPLAINTS := Vector3(2.4, 2.4, 0.5)
const PLANT := Vector3(1.1, 2.0, 1.1)
const SIGN := Vector3(1.2, 0.8, 0.05)

const LAMINATE := Color(0.56, 0.40, 0.255, 1.0)
const CREAM := Color(0.86, 0.82, 0.71, 1.0)
const STEEL := Color(0.50, 0.53, 0.54, 1.0)
const DARK := Color(0.12, 0.115, 0.115, 1.0)
const AMBER := Color(1.0, 0.62, 0.16, 1.0)
const RED := Color(1.0, 0.24, 0.12, 1.0)
const CARD := Color(0.66, 0.50, 0.33, 1.0)
const PAPER := Color(0.92, 0.90, 0.83, 1.0)
const INK := Color(0.13, 0.14, 0.17, 1.0)


static func _solid(k: Pen, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	if x1 - x0 > 0.01 and y1 - y0 > 0.01:
		k.box(Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5, Vector3(x1 - x0, y1 - y0, z1 - z0))


static func _on(x: float, y: float, z: float) -> Callable:
	return Pen.flat(Transform3D(Basis(), Vector3(x, y, z)))


# ---------------------------------------------------------------- the counter

const DEEP := 0.45                        # half of it
const PANE_Z := 0.26

static func counter(k: Pen, w: float, look: int) -> void:
	var hx := w * 0.5
	var hole := Vector2.ZERO
	if look == 2:
		hole = Room.HATCH
	elif look == 3:
		hole = Room.VENT
	var body := [[-hx, hx]] if hole.x == 0.0 else [[-hx, -hole.x * 0.5 - 0.035], [hole.x * 0.5 + 0.035, hx]]
	for b: Array in body:
		var l: float = b[1] - b[0]
		var cx: float = (b[0] + b[1]) * 0.5
		k.bar(Vector3(cx, 0.05, 0), Vector3(l, 0.10, DEEP * 2.0 - 0.14), DARK, S.GLOSS, 0.003, 8)
		k.bar(Vector3(cx, 0.575, 0), Vector3(l, 0.95, DEEP * 2.0 - 0.04), LAMINATE.darkened(0.15), S.GLOSS, 0.003)
		var n := maxi(roundi(l / 0.95), 1)
		for i in n:   # veneered panels on the public's side, drawers and doors on the other
			var x: float = b[0] + l * (i + 0.5) / n
			k.board(Vector3(x, 0.55, DEEP - 0.014), Vector3(0.86, 0.022, l / n - 0.012), Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT), LAMINATE.lightened(0.05 * Pen.h(i, 3)), S.VARNISH, 0.004, 8)
			for j in 3:
				k.bar(Vector3(x, 0.27 + 0.29 * j, -DEEP + 0.014), Vector3(l / n - 0.014, 0.276, 0.022), CREAM.darkened(0.12), S.GLOSS, 0.004, 16)
				k.bar(Vector3(x, 0.33 + 0.29 * j, -DEEP - 0.004), Vector3(minf(0.16, l / n * 0.5), 0.018, 0.02), STEEL, S.METAL, 0.004)
		k.bar(Vector3(cx, 0.93, DEEP - 0.002), Vector3(l, 0.05, 0.012), Room.ORANGE, S.GLOSS, 0.002)
		_solid(k, b[0], b[1], 0.0, TOP, -DEEP, DEEP)
	# the top
	var tops := [[-hx, hx]] if look != 2 else body
	for b: Array in tops:
		k.bar(Vector3((b[0] + b[1]) * 0.5, TOP - 0.028, 0), Vector3(b[1] - b[0], 0.052, DEEP * 2.0 + 0.05), CREAM, S.GLOSS, 0.008)
		k.bar(Vector3((b[0] + b[1]) * 0.5, TOP - 0.028, DEEP + 0.029), Vector3(b[1] - b[0], 0.034, 0.008), Room.BROWN, S.GLOSS, 0.002)
	if look == 3:
		_solid(k, -hole.x * 0.5 - 0.035, hole.x * 0.5 + 0.035, hole.y, TOP, -DEEP, DEEP)
		for z: float in [DEEP - 0.01, -DEEP + 0.01]:
			for sg: float in [-1.0, 1.0]:
				k.bar(Vector3(sg * (hole.x * 0.5 + 0.018), hole.y * 0.5, z), Vector3(0.036, hole.y, 0.05), STEEL, S.METAL, 0.005, 8)
			k.bar(Vector3(0, hole.y + 0.018, z), Vector3(hole.x + 0.072, 0.036, 0.05), STEEL, S.METAL, 0.005)
		k.bar(Vector3(0, 0.955, DEEP - 0.012), Vector3(0.62, 0.135, 0.012), Color(0.20, 0.22, 0.24, 1.0), S.GLOSS, 0.004)
		k.words("DOCUMENTS", _on(0, 0.925, DEEP - 0.0055), 0.06, CREAM, {"weight": 0.17, "gap": 0.26, "fit": 0.54})
		for sg: float in [-1.0, 1.0]:   # its inside
			k.face("of_wall", Vector3(sg * (hole.x * 0.5 + 0.001), 0.0, -DEEP), Vector3(0, 0, DEEP * 2.0), Vector3(0, hole.y, 0), Vector3(-sg, 0, 0), Color(0.38, 0.35, 0.31, 0.0))
		k.level("of_wall", -hole.x * 0.5, hole.x * 0.5, -DEEP, DEEP, hole.y + 0.001, Color(0.38, 0.35, 0.31, 0.0), [], -1.0)
	var pane0 := TOP
	if look == 2:   # the flap: its leaf of the counter's top stands folded against one side, a header over the way through
		var o := [-hole.x * 0.5, hole.x * 0.5, 0.0, hole.y]
		for sg: float in [-1.0, 1.0]:
			k.bar(Vector3(sg * (hole.x * 0.5 + 0.02), (hole.y + 0.07) * 0.5, 0), Vector3(0.04, hole.y + 0.07, DEEP * 2.0 + 0.02), STEEL.darkened(0.2), S.GLOSS, 0.006, 8)
			_solid(k, minf(sg * (o[1] + 0.0), sg * (o[1] + 0.04)), maxf(sg * o[1], sg * (o[1] + 0.04)), 0.0, hole.y, -DEEP, DEEP)
		k.bar(Vector3(0, hole.y + 0.035, 0), Vector3(hole.x, 0.07, DEEP * 2.0 + 0.02), STEEL.darkened(0.2), S.GLOSS, 0.006, 3)
		_solid(k, -hole.x * 0.5 - 0.04, hole.x * 0.5 + 0.04, hole.y, hole.y + 0.07, -DEEP, DEEP)
		k.bar(Vector3(-hole.x * 0.5 - 0.075, TOP + 0.27, -0.12), Vector3(0.05, 0.5, 0.55), CREAM, S.GLOSS, 0.008)
		k.words("STAFF", _on(0, hole.y + 0.012, DEEP + 0.0115), 0.05, CREAM, {"weight": 0.17, "gap": 0.3})
	# the glass over it
	var top := COUNTER.y - 0.08
	var spans := [[-hx, hx, TOP]] if look != 2 else [[-hx, -hole.x * 0.5 - 0.04, TOP], [-hole.x * 0.5 - 0.04, hole.x * 0.5 + 0.04, hole.y + 0.07], [hole.x * 0.5 + 0.04, hx, TOP]]
	for b: Array in spans:
		var l: float = b[1] - b[0]
		var cx: float = (b[0] + b[1]) * 0.5
		var y0: float = b[2]
		var gap := 0.0
		if look in [1, 4]:
			gap = 0.12                                # (papers go under it; nothing else does)
			for sg: float in [-1.0, 1.0]:
				k.bar(Vector3(sg * 0.36, (y0 + top) * 0.5, PANE_Z), Vector3(0.03, top - y0, 0.04), STEEL, S.METAL, 0.004, 12)
			k.lathe(Vector3(0, 1.52, PANE_Z), [[0.0, -0.012], [0.09, -0.012], [0.09, -0.012], [0.10, 0.0], [0.09, 0.012], [0.09, 0.012], [0.0, 0.012]], 20, STEEL, S.METAL, Basis(Vector3.RIGHT, PI * 0.5))
			for i in 7:
				var d := Vector2.ZERO if i == 0 else Vector2.from_angle(TAU * i / 6.0) * 0.048
				k.lathe(Vector3(d.x, 1.52 + d.y, PANE_Z + 0.013), [[0.013, 0.0], [0.0, 0.0]], 8, DARK, S.GLOSS, Basis(Vector3.RIGHT, PI * 0.5))
		k.pane(Vector3(cx, (y0 + gap + top) * 0.5, PANE_Z), l - 0.02, top - y0 - gap, Basis(), Pen.h(int(l * 40.0), 5))
		k.pane_solid(Vector3(cx, (y0 + top) * 0.5, PANE_Z), Vector3(l, top - y0, 0.05))
	for sg: float in [-1.0, 1.0]:
		k.bar(Vector3(sg * (hx - 0.012), (TOP + top) * 0.5, PANE_Z), Vector3(0.024, top - TOP + 0.01, 0.05), Room.BRONZE, S.GLOSS, 0.004)
	k.bar(Vector3(0, COUNTER.y - 0.04, 0), Vector3(w, 0.08, DEEP * 2.0 + 0.02), Room.PUTTY, S.GLOSS, 0.006)
	_solid(k, -hx, hx, COUNTER.y - 0.08, COUNTER.y, -DEEP, DEEP)
	if look in [1, 4]:
		_window_things(k, look)


# What stands on a clerk's window: the sign that sends you to the next one, a pen on a chain, a tray for papers; behind it a stamp pad and forms.
static func _window_things(k: Pen, look: int) -> void:
	var was := k.at
	k.at = was * Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0.0, TOP + 0.002, 0.36))
	k.bar(Vector3(0, 0.085, 0), Vector3(0.46, 0.17, 0.008), Color(0.80, 0.33, 0.13, 1.0), S.GLOSS, 0.002)
	k.words("CLOSED", Pen.flat(Transform3D(Basis(), Vector3(0, 0.092, 0.0045))), 0.055, PAPER, {"weight": 0.2, "gap": 0.24})
	k.words("NEXT WINDOW >" if look == 1 else "< NEXT WINDOW", Pen.flat(Transform3D(Basis(), Vector3(0, 0.028, 0.0045))), 0.034, PAPER, {"weight": 0.17, "gap": 0.22, "fit": 0.40})
	k.at = was
	k.bar(Vector3(0.0, TOP + 0.008, 0.06), Vector3(0.5, 0.016, 0.34), STEEL, S.METAL, 0.005)
	for i in 5:
		k.bar(Vector3(-0.55 + 0.006 * i, TOP + 0.004 + 0.004 * i, -0.16), Vector3(0.21, 0.004, 0.297), PAPER.darkened(0.06 * (i % 2)), S.GLOSS, 0.001, 0, Basis(Vector3.UP, 0.09 * (Pen.h(i, 9) - 0.5)))
	k.lathe(Vector3(0.55, TOP, 0.37), [[0.0, 0.0], [0.035, 0.0], [0.035, 0.006], [0.012, 0.014], [0.008, 0.05]], 12, DARK, S.GLOSS)
	k.tube([Vector3(0.55, TOP + 0.05, 0.37), Vector3(0.56, TOP + 0.10, 0.375), Vector3(0.60, TOP + 0.19, 0.39)], 0.0055, 6, Color(0.10, 0.18, 0.42, 1.0), S.GLOSS)


# ---------------------------------------------------------------- the number board

static func board(k: Pen) -> void:
	var s := BOARD
	k.bar(Vector3(0, s.y * 0.5, 0), Vector3(s.x, s.y, s.z - 0.02), Color(0.16, 0.15, 0.145, 1.0), S.GLOSS, 0.02)
	var z := s.z * 0.5
	for sg: float in [-1.0, 1.0]:
		k.bar(Vector3(sg * (s.x * 0.5 - 0.03), s.y * 0.5, z - 0.01), Vector3(0.06, s.y, 0.03), Room.ALU, S.METAL, 0.006)
		k.bar(Vector3(0, s.y * 0.5 + sg * (s.y * 0.5 - 0.03), z - 0.01), Vector3(s.x - 0.12, 0.06, 0.03), Room.ALU, S.METAL, 0.006, 3)
	k.words("NOW SERVING", _on(-1.35, 0.80, z - 0.0085), 0.27, AMBER, {"weight": 0.15, "gap": 0.26, "sub": S.GLOW})
	k.words("LAST TICKET", _on(-2.02, 0.24, z - 0.0085), 0.15, CREAM, {"weight": 0.15, "gap": 0.26})
	# (its figures are live: office_numbers.gd)
	clock(k, Vector3(2.25, s.y * 0.5, z - 0.01), 0.46)
	k.box(Vector3(0, s.y * 0.5, 0), s)


# A plain office clock that stopped at a quarter past two.
static func clock(k: Pen, c: Vector3, r: float) -> void:
	var b := Basis(Vector3.RIGHT, PI * 0.5)
	k.lathe(c, [[r, 0.0], [r, 0.05], [r - 0.02, 0.062], [r - 0.045, 0.045], [r - 0.05, 0.03], [0.0, 0.03]], 40, Color(0.93, 0.92, 0.87, 1.0), S.GLOSS, b)
	for i in 60:
		var a := TAU * i / 60.0
		var big := i % 5 == 0
		var l := r * (0.13 if big else 0.05)
		k.face_two(c + Vector3(sin(a), cos(a), 0) * (r * 0.84 - l * 0.5) + Vector3(0, 0, 0.0325), r * (0.045 if big else 0.016), l, Basis(Vector3.FORWARD, a), INK)
	for e: Array in [[TAU * (2.25 / 12.0), 0.5, 0.05], [TAU * 0.25, 0.74, 0.035]]:
		k.bar(c + Vector3(sin(e[0]), cos(e[0]), 0) * r * (float(e[1]) * 0.5 - 0.06) + Vector3(0, 0, 0.037), Vector3(r * float(e[2]), r * (float(e[1]) + 0.12), 0.004), INK, S.GLOSS, 0.001, 0, Basis(Vector3.FORWARD, e[0]))
	k.lathe(c + Vector3(0, 0, 0.034), [[0.03 * r / 0.46, 0.0], [0.03 * r / 0.46, 0.012], [0.0, 0.014]], 12, INK, S.GLOSS, b)


# ---------------------------------------------------------------- the ticket machine

static func ticket(k: Pen) -> void:
	k.lathe(Vector3.ZERO, [[0.0, 0.0], [0.20, 0.0], [0.205, 0.012], [0.17, 0.03], [0.045, 0.05], [0.038, 0.09], [0.038, 0.86]], 28, STEEL, S.METAL)
	var red := Color(0.80, 0.17, 0.10, 1.0)
	# a drum of tickets on its side, a beak the paper comes out of
	var o := PackedVector2Array()
	for i in 21:
		var a := PI * 0.5 + TAU * 0.74 * i / 20.0
		o.append(Vector2(cos(a) * 0.185, 1.06 + sin(a) * 0.185))
	o.append_array([Vector2(0.185, 1.03), Vector2(0.245, 0.965), Vector2(0.245, 1.0), Vector2(0.20, 1.09), Vector2(0.12, 1.21)])
	var pts := PackedVector2Array()
	for p in o:
		pts.append(p)
	k.plate(pts, 0.15, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO), red, S.GLOSS)
	k.bar(Vector3(0, 0.90, 0.262), Vector3(0.09, 0.13, 0.002), PAPER, S.GLOSS, 0.0005, 0, Basis(Vector3.RIGHT, -0.12))
	for sg: float in [-1.0, 1.0]:
		k.lathe(Vector3(sg * 0.076, 1.06, 0), [[0.10, 0.0], [0.10, 0.004], [0.085, 0.008], [0.0, 0.008]], 24, CREAM, S.GLOSS, Basis(Vector3.BACK, -sg * PI * 0.5))
	k.bar(Vector3(0, 1.41, -0.02), Vector3(0.44, 0.17, 0.014), CREAM, S.GLOSS, 0.004)
	k.tube([Vector3(0, 1.2, -0.02), Vector3(0, 1.36, -0.02)], 0.012, 8, STEEL, S.METAL)
	k.printed("TAKE A", _on(0, 1.425, -0.0125), 0.052, red, {"weight": 0.17, "gap": 0.26})
	k.printed("NUMBER", _on(0, 1.349, -0.0125), 0.052, red, {"weight": 0.17, "gap": 0.26})
	k.cyl(Vector3(0, 0.45, 0), 0.06, 0.9)
	k.cyl(Vector3(0, 0.02, 0), 0.2, 0.04)
	k.box(Vector3(0, 1.06, 0.03), Vector3(0.16, 0.38, 0.42))
	k.box(Vector3(0, 1.41, -0.02), Vector3(0.44, 0.17, 0.03))


# ---------------------------------------------------------------- cubicles, desks

static func cubicle(k: Pen, w: float, look: int) -> void:
	var h := CUBICLE.y
	var hx := w * 0.5
	var cloth := Color(0.40, 0.47, 0.50, 0.5)
	for sg: float in [-1.0, 1.0]:
		k.bar(Vector3(sg * (hx - 0.02), h * 0.5, 0), Vector3(0.04, h, 0.07), Room.ALU, S.GLOSS, 0.008, 8)
		k.upright("of_cloth", -hx + 0.04, hx - 0.04, 0.12, h - 0.035, sg * 0.024, cloth, [], sg)
		k.bar(Vector3(sg * (hx - 0.05), 0.012, 0), Vector3(0.09, 0.024, 0.2), DARK, S.GLOSS, 0.006)
	k.bar(Vector3(0, h - 0.018, 0), Vector3(w - 0.08, 0.036, 0.07), Room.ALU, S.GLOSS, 0.01, 3)
	k.bar(Vector3(0, 0.07, 0), Vector3(w - 0.08, 0.10, 0.055), Room.ALU.darkened(0.25), S.GLOSS, 0.004, 3)
	if look == 1:
		for i in 7:
			var x := (Pen.h(i, 31) - 0.5) * (w - 0.4)
			var y := 0.62 + 0.72 * Pen.h(i, 47)
			var s := Vector2(0.21, 0.297) if i % 3 else Vector2(0.076, 0.076)
			var sg := 1.0 if i % 2 else -1.0
			var b := Basis(Vector3.UP, 0.0 if sg > 0.0 else PI) * Basis(Vector3.BACK, (Pen.h(i, 5) - 0.5) * 0.2)
			var at := Vector3(x, minf(y, h - 0.06 - s.y * 0.5), sg * (0.0275 + 0.0015 * i))
			k.face_two(at, s.x, s.y, b, [Color(0.95, 0.84, 0.36, 1.0), PAPER, PAPER.darkened(0.05)][i % 3])
			for j in (6 if i % 3 else 2):
				k.face_two(at + b * Vector3(-s.x * 0.08 * (j % 2), s.y * (0.36 - 0.115 * j), 0.0018), s.x * (0.72 - 0.16 * (j % 2)), s.y * 0.022, b, INK.lightened(0.35))
			k.egg(at + b * Vector3(0, s.y * 0.42, 0.006), Vector3.ONE * 0.007, 5, 7, Color(0.78, 0.18, 0.12, 1.0), S.GLOSS)
	k.box(Vector3(0, h * 0.5, 0), Vector3(w, h, 0.07))


static func desk(k: Pen, look: int) -> void:
	var s := DESK
	var hx := s.x * 0.5
	if look == 3:
		_low_table(k)
		return
	var wood := LAMINATE if look < 2 else Color(0.34, 0.17, 0.10, 1.0)
	k.board(Vector3(0, s.y - 0.018, 0), Vector3(s.x, 0.036, s.z), Basis(), wood.lightened(0.08), S.VARNISH, 0.008)
	# pedestal of drawers on the right, a panel on the left, a modesty panel at the back (-z is where one sits, +z the front)
	k.bar(Vector3(hx - 0.22, 0.37, 0), Vector3(0.40, 0.69, s.z - 0.1), STEEL.lightened(0.1) if look < 2 else wood, S.GLOSS, 0.008, 4)
	for j in 3:
		k.bar(Vector3(hx - 0.22, 0.17 + 0.225 * j, -s.z * 0.5 + 0.045), Vector3(0.37, 0.21, 0.02), STEEL.lightened(0.18) if look < 2 else wood.lightened(0.05), S.GLOSS, 0.004)
		k.bar(Vector3(hx - 0.22, 0.225 + 0.225 * j, -s.z * 0.5 + 0.028), Vector3(0.13, 0.016, 0.02), DARK, S.GLOSS, 0.004)
	k.bar(Vector3(-hx + 0.03, 0.357, 0), Vector3(0.04, 0.714, s.z - 0.1), STEEL if look < 2 else wood, S.GLOSS, 0.006, 4)
	k.bar(Vector3(-0.19, 0.47, s.z * 0.5 - 0.09), Vector3(s.x - 0.48, 0.48, 0.022), STEEL.lightened(0.06) if look < 2 else wood, S.GLOSS, 0.004)
	_solid(k, -hx, hx, s.y - 0.036, s.y, -s.z * 0.5, s.z * 0.5)
	_solid(k, hx - 0.42, hx - 0.02, 0.0, s.y - 0.036, -s.z * 0.5 + 0.03, s.z * 0.5 - 0.05)
	_solid(k, -hx + 0.01, -hx + 0.05, 0.0, s.y - 0.036, -s.z * 0.5 + 0.05, s.z * 0.5 - 0.05)
	_solid(k, -hx + 0.05, hx - 0.42, 0.23, s.y - 0.036, s.z * 0.5 - 0.11, s.z * 0.5 - 0.07)
	if look == 1:   # a computer from when they were beige
		var beige := Color(0.80, 0.755, 0.63, 1.0)
		var y := s.y
		k.lathe(Vector3(-0.2, y, 0.10), [[0.0, 0.0], [0.13, 0.0], [0.13, 0.015], [0.06, 0.03], [0.05, 0.06]], 20, beige.darkened(0.1), S.GLOSS)
		k.bar(Vector3(-0.2, y + 0.225, 0.02), Vector3(0.40, 0.345, 0.12), beige, S.GLOSS, 0.02)
		k.bar(Vector3(-0.2, y + 0.225, 0.16), Vector3(0.30, 0.26, 0.20), beige.darkened(0.06), S.GLOSS, 0.03)
		k.bar(Vector3(-0.2, y + 0.24, -0.041), Vector3(0.32, 0.25, 0.006), Color(0.05, 0.09, 0.07, 1.0), S.GLOSS, 0.003)
		for i in 5:
			k.face_two(Vector3(-0.2 + 0.03 * (i % 2) - 0.045, y + 0.32 - 0.034 * i, -0.0455), 0.20 - 0.06 * (i % 2), 0.011, Basis(), Color(0.30, 0.95, 0.42, 0.7), S.GLOW)
		k.bar(Vector3(-0.2, y + 0.014, -0.22), Vector3(0.44, 0.026, 0.15), beige, S.GLOSS, 0.008, 0, Basis(Vector3.RIGHT, 0.05))
		for r in 4:
			k.bar(Vector3(-0.2, y + 0.031 - 0.0016 * r, -0.17 - 0.032 * r), Vector3(0.40 - 0.02 * (r % 2), 0.010, 0.026), beige.lightened(0.25), S.GLOSS, 0.003)
		k.box(Vector3(-0.2, y + 0.2, 0.08), Vector3(0.40, 0.4, 0.34))
	elif look == 2:
		k.board(Vector3(0, s.y + 0.003, -0.08), Vector3(0.7, 0.006, 0.42), Basis(), Color(0.10, 0.24, 0.17, 1.0), S.GLOSS, 0.002)
		k.bar(Vector3(0.0, s.y + 0.05, 0.27), Vector3(0.34, 0.075, 0.05), Room.ALU, S.METAL, 0.008)
		k.printed("MANAGEMENT", _on(0, s.y + 0.030, 0.2955), 0.042, INK, {"weight": 0.16, "gap": 0.26, "fit": 0.31})


# The table in the middle of a waiting room: laminate on bent steel, and magazines everybody has read.
static func _low_table(k: Pen) -> void:
	var s := Vector3(DESK.x, 0.42, DESK.z)
	var hx := s.x * 0.5
	var hz := s.z * 0.5
	k.board(Vector3(0, s.y - 0.018, 0), Vector3(s.x, 0.036, s.z), Basis(), LAMINATE.lightened(0.06), S.VARNISH, 0.008)
	k.bar(Vector3(0, s.y - 0.018, hz), Vector3(s.x - 0.02, 0.03, 0.008), Room.ORANGE, S.GLOSS, 0.002)
	k.bar(Vector3(0, s.y - 0.018, -hz), Vector3(s.x - 0.02, 0.03, 0.008), Room.ORANGE, S.GLOSS, 0.002)
	for sg: float in [-1.0, 1.0]:
		var x := sg * (hx - 0.14)
		var z := hz - 0.07
		k.tube([Vector3(x, s.y - 0.045, -z + 0.03), Vector3(x + sg * 0.03, 0.04, -z), Vector3(x + sg * 0.035, 0.016, -z + 0.03), Vector3(x + sg * 0.035, 0.016, z - 0.03), Vector3(x + sg * 0.03, 0.04, z), Vector3(x, s.y - 0.045, z - 0.03)], 0.014, 8, STEEL.lightened(0.15), S.METAL)
		_solid(k, x - 0.05, x + 0.05, 0.0, s.y - 0.036, -z, z)
	var covers := [Color(0.62, 0.20, 0.13, 1.0), Color(0.18, 0.34, 0.40, 1.0), Color(0.80, 0.64, 0.28, 1.0), Color(0.42, 0.46, 0.30, 1.0), Color(0.86, 0.82, 0.74, 1.0)]
	var y := s.y
	for i in 5:   # (a fan of three, two by themselves)
		var c: Vector2 = [Vector2(-0.38, 0.02), Vector2(-0.33, 0.03), Vector2(-0.29, 0.01), Vector2(0.30, -0.14), Vector2(0.44, 0.16)][i]
		var up := 0.006 * (i if i < 3 else 0) + 0.003
		var b := Basis(Vector3.UP, [0.12, -0.16, -0.45, 1.25, 2.9][i])
		k.bar(Vector3(c.x, y + up, c.y), Vector3(0.21, 0.006, 0.28), covers[i], S.GLOSS, 0.001, 0, b)
		if i >= 2:   # a title and a picture nobody can make out
			k.bar(Vector3(c.x, y + up + 0.0034, c.y) + b * Vector3(0, 0, -0.10), Vector3(0.17, 0.001, 0.035), PAPER, S.GLOSS, 0.0003, 0, b)
			k.bar(Vector3(c.x, y + up + 0.0034, c.y) + b * Vector3(0, 0, 0.03), Vector3(0.15, 0.001, 0.14), covers[(i + 2) % 5].darkened(0.15), S.GLOSS, 0.0003, 0, b)
	_solid(k, -hx, hx, s.y - 0.036, s.y, -hz, hz)


# ---------------------------------------------------------------- shelves

# Files up to the ceiling: steel uprights, shelves 42 cm apart, boxes with labels; the lowest bay is deep and half empty.
static func shelf(k: Pen, w: float, h: float) -> void:
	var hx := w * 0.5
	var d := SHELF.z
	var bays := maxi(roundi(w / 1.0), 1)
	var col := Color(0.44, 0.47, 0.475, 1.0)
	for i in bays + 1:
		var x := -hx + 0.02 + (w - 0.04) * i / bays
		for sg: float in [-1.0, 1.0]:
			k.bar(Vector3(x, h * 0.5, sg * (d * 0.5 - 0.02)), Vector3(0.04, h, 0.04), col, S.GLOSS, 0.004, 8)
		_solid(k, x - 0.02, x + 0.02, 0.0, h, -d * 0.5, d * 0.5)
	var each := (w - 0.04) / bays
	var ys := [0.1]
	var y := 0.95
	while y < h - 0.05:
		ys.append(y)
		y += 0.42
	for n in ys.size():
		k.bar(Vector3(0, ys[n] - 0.014, 0), Vector3(w - 0.01, 0.028, d - 0.02), col.lightened(0.1), S.GLOSS, 0.004)
		_solid(k, -hx, hx, ys[n] - 0.028, ys[n], -d * 0.5, d * 0.5)
		if n == 0:
			continue
		for i in bays:
			var x0 := -hx + 0.02 + each * i + 0.03
			var fill := 0
			var x := x0
			while x < x0 + each - 0.20:
				var u := Pen.h(n * 31 + i * 7 + fill, 3)
				var box := u < 0.62
				var bw := 0.27 if box else 0.075
				fill += 1
				if x + bw > x0 + each - 0.05:
					break
				if u > 0.93:
					x += 0.14
					continue
				if box:
					var c := CARD.lerp(CREAM, 0.25 * Pen.h(fill, n)).darkened(0.12 * Pen.h(fill + n, i))
					var bh := 0.27 + 0.04 * Pen.h(fill, i + 3)
					var z := d * 0.5 - 0.20 - 0.05 * Pen.h(n + i, fill)
					k.bar(Vector3(x + bw * 0.5, ys[n] + bh * 0.5, z), Vector3(bw - 0.012, bh, 0.34), c, S.GLOSS, 0.005, 12)   # (its top is the lid's)
					k.bar(Vector3(x + bw * 0.5, ys[n] + bh - 0.03, z), Vector3(bw - 0.002, 0.06, 0.35), c.lightened(0.07), S.GLOSS, 0.005)
					k.face_two(Vector3(x + bw * 0.5, ys[n] + bh * 0.42, z + 0.1722), 0.12, 0.075, Basis(), PAPER)
					k.face_two(Vector3(x + bw * 0.5, ys[n] + bh * 0.46, z + 0.1737), 0.085, 0.008, Basis(), INK.lightened(0.3))
				else:
					var c: Color = [Color(0.17, 0.20, 0.24, 1.0), Color(0.50, 0.20, 0.13, 1.0), Color(0.24, 0.33, 0.29, 1.0)][fill % 3]
					k.bar(Vector3(x + bw * 0.5, ys[n] + 0.158, d * 0.5 - 0.17), Vector3(bw - 0.004, 0.316, 0.28), c, S.GLOSS, 0.005, 8)
					k.face_two(Vector3(x + bw * 0.5, ys[n] + 0.20, d * 0.5 - 0.0285), 0.045, 0.11, Basis(), PAPER)
				x += bw + 0.008
			_solid(k, x0 - 0.01, x0 + each - 0.05, ys[n], ys[n] + 0.3, -d * 0.5 + 0.02, d * 0.5 - 0.03)


# A wall of pigeonholes with letters nobody fetched.
static func pigeon(k: Pen) -> void:
	var s := PIGEON
	var wood := Color(0.60, 0.44, 0.28, 1.0)
	var nx := 8
	var ny := 6
	var foot := 0.42
	k.bar(Vector3(0, s.y * 0.5, -s.z * 0.5 + 0.01), Vector3(s.x, s.y, 0.02), wood.darkened(0.3), S.VARNISH, 0.003)
	k.bar(Vector3(0, foot * 0.5, 0.0), Vector3(s.x, foot, s.z - 0.02), wood.darkened(0.12), S.VARNISH, 0.006)
	for i in nx + 1:
		k.board(Vector3((float(i) / nx - 0.5) * (s.x - 0.024), (s.y + foot) * 0.5, 0.01), Vector3(s.y - foot, 0.02, s.z - 0.02), Basis(Vector3.BACK, PI * 0.5), wood, S.VARNISH, 0.003)
	for j in ny + 1:
		k.board(Vector3(0, foot + (s.y - foot - 0.024) * j / ny + 0.012, 0.012), Vector3(s.x, 0.022, s.z - 0.026), Basis(), wood.lightened(0.05), S.VARNISH, 0.003)
	for i in nx:
		for j in ny:
			var u := Pen.h(i * 13 + j, 7)
			var x := ((i + 0.5) / nx - 0.5) * (s.x - 0.024)
			var y := foot + (s.y - foot - 0.024) * j / ny + 0.024
			k.face_two(Vector3(x, y - 0.012, s.z * 0.5 + 0.0005), 0.07, 0.016, Basis(), PAPER)
			for q in int(u * 5.0):
				var c: Color = [PAPER, CREAM, Color(0.78, 0.62, 0.42, 1.0), Color(0.86, 0.66, 0.60, 1.0)][int(Pen.h(i + q, j) * 4.0) % 4]
				k.bar(Vector3(x + (Pen.h(q, i) - 0.5) * 0.04, y + 0.008 + 0.013 * q, 0.03 + 0.05 * Pen.h(j, q)), Vector3(0.21, 0.010, 0.27), c, S.GLOSS, 0.002, 0, Basis(Vector3.UP, (Pen.h(q, i + j) - 0.5) * 0.2))
	k.box(Vector3(0, s.y * 0.5, 0), s)


# ---------------------------------------------------------------- the way out

# A fire door's frame with both leaves folded back, a lit sign, and behind it nothing but a dark wall: the portal of the map stands in it.
static func exit(k: Pen) -> void:
	var s := EXIT
	var hw := 1.08
	var tall := 2.3
	var z0 := -s.z * 0.5
	var gray := Color(0.36, 0.40, 0.40, 1.0)
	k.upright("of_wall", -hw, hw, 0.0, tall, z0 + 0.012, Color(0.05, 0.05, 0.06, 1.0))
	k.upright("of_wall", -hw, hw, 0.0, tall, z0 + 0.002, Room.GRAY_LOW, [], -1.0)
	for sg: float in [-1.0, 1.0]:
		k.bar(Vector3(sg * (hw + 0.05), (tall + 0.1) * 0.5, 0), Vector3(0.10, tall + 0.1, s.z), Room.FRAME.darkened(0.25), S.GLOSS, 0.008, 8)
		_solid(k, minf(sg * hw, sg * (hw + 0.1)), maxf(sg * hw, sg * (hw + 0.1)), 0.0, tall + 0.1, z0, -z0)
	k.bar(Vector3(0, tall + 0.05, 0), Vector3(hw * 2.0, 0.10, s.z), Room.FRAME.darkened(0.25), S.GLOSS, 0.008, 3)
	_solid(k, -hw - 0.1, hw + 0.1, tall, tall + 0.1, z0, -z0)
	k.bar(Vector3(0, 0.006, 0.02), Vector3(hw * 2.0, 0.012, 0.2), Room.ALU, S.METAL, 0.004)
	# the sign
	var y := tall + 0.33
	k.bar(Vector3(0, y, 0.0), Vector3(0.96, 0.36, 0.15), Color(0.10, 0.12, 0.11, 1.0), S.GLOSS, 0.02)
	k.bar(Vector3(0, y, 0.073), Vector3(0.90, 0.30, 0.012), Color(0.07, 0.38, 0.20, 0.35), S.GLOW, 0.004)
	k.words("EXIT", _on(-0.0, y - 0.095, 0.0805), 0.19, Color(0.80, 1.0, 0.86, 1.0), {"weight": 0.17, "gap": 0.24, "sub": S.GLOW})
	k.box(Vector3(0, y, 0), Vector3(0.96, 0.36, 0.15))
	for sg: float in [-1.0, 1.0]:   # the leaves, folded back flat on the wall either side, with their push bars
		k.bar(Vector3(sg * (hw + 0.13 + 0.02), 1.13, z0 + 0.05), Vector3(0.05, 2.26, 0.05), gray, S.GLOSS, 0.006)
	k.box(Vector3(0, tall * 0.5, z0 + 0.006), Vector3(hw * 2.0, tall, 0.012))


# ---------------------------------------------------------------- the snack machine

static func snack(k: Pen) -> void:
	var s := SNACK
	var red := Color(0.70, 0.15, 0.10, 1.0)
	var hz := s.z * 0.5
	k.bar(Vector3(0, 0.05, 0), Vector3(s.x - 0.06, 0.10, s.z - 0.1), DARK, S.GLOSS, 0.004)
	for e: Array in [[-0.48, 0.04], [0.31, 0.38]]:
		k.bar(Vector3(e[0], 1.02, 0), Vector3(e[1], 1.84, s.z), red, S.GLOSS, 0.014)
	k.bar(Vector3(-0.17, 0.945, -hz + 0.02), Vector3(0.60, 1.69, 0.04), Color(0.86, 0.85, 0.80, 0.5), S.GLOW, 0.004)
	k.bar(Vector3(-0.17, 1.86, 0), Vector3(0.60, 0.16, s.z), red, S.GLOSS, 0.01)
	k.bar(Vector3(-0.17, 0.30, 0), Vector3(0.60, 0.40, s.z - 0.02), red.darkened(0.15), S.GLOSS, 0.01)
	k.bar(Vector3(-0.17, 0.30, hz - 0.006), Vector3(0.46, 0.17, 0.012), DARK, S.GLOSS, 0.004)
	k.words("SNACKS", _on(-0.17, 1.82, hz + 0.001), 0.085, CREAM, {"weight": 0.2, "gap": 0.24, "fit": 0.5})
	for j in 5:
		var y := 0.62 + 0.235 * j
		k.bar(Vector3(-0.17, y - 0.012, 0.0), Vector3(0.58, 0.018, s.z - 0.16), Color(0.72, 0.72, 0.70, 1.0), S.METAL, 0.003)
		for i in 4:
			var x := -0.385 + 0.143 * i
			var pts := []
			for q in 41:
				var a := TAU * q / 8.0
				pts.append(Vector3(x + cos(a) * 0.048, y + 0.052 + sin(a) * 0.048, 0.30 - 0.56 * q / 40.0))
			k.tube(pts, 0.003, 4, Color(0.75, 0.75, 0.74, 1.0), S.METAL, 0)
			k.face_two(Vector3(x, y - 0.012, hz - 0.075), 0.08, 0.022, Basis(), PAPER)
	# all sold out but one bag, which is stuck
	k.egg(Vector3(-0.17 + 0.071, 0.62 + 0.235 * 2 + 0.085, 0.29), Vector3(0.052, 0.082, 0.024), 8, 12, Color(0.93, 0.66, 0.16, 1.0), S.GLOSS, Basis(Vector3.RIGHT, 0.5))
	k.pane(Vector3(-0.17, 1.145, hz - 0.02), 0.60, 1.29, Basis(), 0.3)
	# keypad, coin slot, a note
	k.bar(Vector3(0.31, 1.32, hz + 0.004), Vector3(0.22, 0.34, 0.012), DARK, S.GLOSS, 0.004)
	for i in 12:
		k.bar(Vector3(0.25 + 0.06 * (i % 3), 1.40 - 0.05 * (i / 3), hz + 0.013), Vector3(0.044, 0.036, 0.010), Color(0.75, 0.75, 0.72, 1.0), S.GLOSS, 0.004)
	k.bar(Vector3(0.31, 1.06, hz + 0.004), Vector3(0.12, 0.06, 0.012), STEEL, S.METAL, 0.004)
	k.bar(Vector3(0.31, 1.06, hz + 0.0105), Vector3(0.006, 0.034, 0.002), DARK, S.GLOSS, 0.0005)
	k.face_two(Vector3(0.31, 1.60, hz + 0.0025), 0.2, 0.12, Basis(Vector3.BACK, 0.06), PAPER)
	k.words("SOLD", _on(0.31, 1.604, hz + 0.0045), 0.036, red, {"weight": 0.2})
	k.words("OUT", _on(0.31, 1.556, hz + 0.0045), 0.036, red, {"weight": 0.2})
	k.box(Vector3(0, s.y * 0.5, 0), s)


# ---------------------------------------------------------------- Complaints: a shutter that is down, a letter box, and what is under it

static func complaints(k: Pen) -> void:
	var s := COMPLAINTS
	var hx := s.x * 0.5
	k.bar(Vector3(0, 0.5, 0), Vector3(s.x, 1.0, s.z - 0.06), LAMINATE, S.VARNISH, 0.008)
	k.bar(Vector3(0, 1.02, 0), Vector3(s.x + 0.04, 0.05, s.z), CREAM, S.GLOSS, 0.008)
	for sg: float in [-1.0, 1.0]:
		k.bar(Vector3(sg * (hx - 0.04), 1.5625, 0), Vector3(0.08, 1.045, 0.2), STEEL, S.GLOSS, 0.008)
	k.bar(Vector3(0, 2.22, 0), Vector3(s.x, 0.30, 0.3), STEEL.darkened(0.1), S.GLOSS, 0.016)
	k.bar(Vector3(0, 1.57, 0.0), Vector3(s.x - 0.12, 1.06, 0.03), Room.ALU.darkened(0.3), S.GLOSS, 0.003)   # (behind the shutter's slats)
	for j in 17:
		k.strip([Vector2(1.047 + 0.061 * j, 0.02), Vector2(1.058 + 0.061 * j, 0.034), Vector2(1.094 + 0.061 * j, 0.034), Vector2(1.106 + 0.061 * j, 0.02)], -hx + 0.08, hx - 0.08, Room.ALU, S.METAL)
	k.words("COMPLAINTS", _on(0, 2.16, 0.151), 0.13, CREAM, {"weight": 0.17, "gap": 0.26})
	# the letter box, and the machine it ends in
	k.bar(Vector3(0.55, 0.90, s.z * 0.5 - 0.02), Vector3(0.42, 0.09, 0.03), Color(0.75, 0.58, 0.24, 1.0), S.METAL, 0.006)
	k.bar(Vector3(0.55, 0.90, s.z * 0.5 - 0.0045), Vector3(0.34, 0.03, 0.002), DARK, S.GLOSS, 0.0006)
	k.bar(Vector3(0.55, 0.62, s.z * 0.5 + 0.0), Vector3(0.44, 0.16, 0.10), DARK, S.GLOSS, 0.01)
	for i in 26:
		var x := 0.36 + 0.0152 * i
		var l := 0.16 + 0.30 * Pen.h(i, 5)
		var pts := [Vector3(x, 0.545, 0.30), Vector3(x + 0.01 * (Pen.h(i, 2) - 0.5), 0.545 - l * 0.5, 0.315 + 0.03 * Pen.h(i, 8)), Vector3(x + 0.03 * (Pen.h(i, 3) - 0.5), 0.545 - l, 0.30 + 0.04 * Pen.h(i, 6))]
		for q in 2:
			var a: Vector3 = pts[q]
			var b: Vector3 = pts[q + 1]
			k.face_two((a + b) * 0.5, 0.008, a.distance_to(b), Basis(Vector3.RIGHT, atan2(b.z - a.z, a.y - b.y)), PAPER.darkened(0.08 * (i % 3)))
	k.box(Vector3(0, 0.52, 0), Vector3(s.x, 1.04, s.z))
	k.box(Vector3(0, 1.7, 0), Vector3(s.x, 1.36, 0.1))


# ---------------------------------------------------------------- the plant in its tub

static func plant(k: Pen, tall := 2.0, leaves := 13) -> void:
	var tub := Color(0.66, 0.36, 0.16, 1.0)
	k.lathe(Vector3.ZERO, [[0.0, 0.0], [0.24, 0.0], [0.30, 0.42], [0.33, 0.46], [0.33, 0.52], [0.295, 0.52], [0.285, 0.44], [0.0, 0.43]], 28, tub, S.GLOSS)
	k.lathe(Vector3.ZERO, [[0.28, 0.445], [0.0, 0.47]], 20, Color(0.17, 0.12, 0.09, 1.0), S.ROUGH)
	for i in leaves:
		var a := i * 2.39996
		var f := float(i) / leaves
		var up := 0.62 + (tall - 0.95) * (1.0 - f) + 0.12 * Pen.h(i, 2)
		var out := 0.16 + 0.42 * f + 0.06 * Pen.h(i, 4)
		var dir := Vector3(cos(a), 0, sin(a))
		var foot := Vector3(0, 0.45, 0) + dir * 0.05
		var elbow := Vector3(0, up, 0) + dir * out * 0.45
		k.tube([foot, foot.lerp(elbow, 0.5) - dir * 0.02, elbow], [0.016, 0.012, 0.008], 6, Color(0.30, 0.47, 0.17, 1.0), S.GLOSS, 0)
		var long := 0.50 + 0.12 * Pen.h(i, 6)
		var wide := 0.125 + 0.03 * Pen.h(i, 8)
		var green := Color(0.20, 0.44, 0.13, 1.0).lerp(Color(0.40, 0.62, 0.20, 1.0), Pen.h(i, 9) * 0.7)
		var side := Vector3(-dir.z, 0, dir.x)
		var droop := 0.35 + 0.75 * f
		for face_up: float in [1.0, -1.0]:
			k.sheet(6, 4, func(r: int, c: int) -> Array:
				var t := r / 6.0
				var u := c / 2.0 - 1.0
				var wd := wide * sin(PI * pow(clampf(t * 0.97 + 0.03, 0.0, 1.0), 0.75)) * u
				var p := elbow + dir * long * (t * cos(droop * t)) + Vector3.UP * long * (0.42 * t - droop * 0.62 * t * t) + side * wd + Vector3.UP * absf(u) * 0.028 * (1.0 - t)
				return [p, (green if c != 2 else green.lightened(0.22)), Vector2(wd, t * long)],
				Vector3.UP * face_up, S.GLOSS)
	k.cyl(Vector3(0, 0.26, 0), 0.31, 0.52)
	k.cyl(Vector3(0, tall * 0.42, 0), 0.05, tall * 0.8)


# ---------------------------------------------------------------- signs (origin: the middle, the back at -z)

static func placard(k: Pen, look: int) -> void:
	var s := SIGN
	var z := s.z * 0.5
	match look:
		0:
			_poster(k, Vector2(0.86, 0.62), Color(0.23, 0.42, 0.46, 1.0))
			k.words("YOUR WAIT IS", _on(0, 0.11, z - 0.012), 0.075, PAPER, {"weight": 0.17, "gap": 0.24, "fit": 0.72})
			k.words("IMPORTANT", _on(0, -0.03, z - 0.012), 0.10, Color(0.98, 0.78, 0.30, 1.0), {"weight": 0.2, "gap": 0.22, "fit": 0.72})
			k.words("TO US", _on(0, -0.15, z - 0.012), 0.075, PAPER, {"weight": 0.17, "gap": 0.24})
		1:   # a gray sea under a gray sky, in a gold-colored frame: the same one everywhere
			for sg: float in [-1.0, 1.0]:
				k.bar(Vector3(sg * 0.57, 0, 0), Vector3(0.06, 0.8, s.z), Color(0.55, 0.42, 0.20, 1.0), S.GLOSS, 0.012)
				k.bar(Vector3(0, sg * 0.37, 0), Vector3(1.08, 0.06, s.z), Color(0.55, 0.42, 0.20, 1.0), S.GLOSS, 0.012, 3)
			var last := -0.34
			for e: Array in [[-0.21, Color(0.33, 0.37, 0.38, 1.0)], [-0.10, Color(0.40, 0.45, 0.455, 1.0)], [-0.02, Color(0.47, 0.515, 0.515, 1.0)], [0.06, Color(0.66, 0.655, 0.62, 1.0)], [0.20, Color(0.60, 0.605, 0.59, 1.0)], [0.34, Color(0.53, 0.545, 0.545, 1.0)]]:
				k.face_two(Vector3(0, (last + float(e[0])) * 0.5, 0.004), 1.08, float(e[0]) - last, Basis(), e[1])
				last = e[0]
			k.plate(PackedVector2Array([Vector2(-0.05, 0.0), Vector2(0.07, 0.0), Vector2(0.055, -0.018), Vector2(-0.035, -0.018)]), 0.002, Transform3D(Basis(), Vector3(0.22, -0.01, 0.0065)), Color(0.28, 0.25, 0.23, 1.0), S.GLOSS)
			k.plate(PackedVector2Array([Vector2(0.0, 0.005), Vector2(0.0, 0.085), Vector2(0.05, 0.01)]), 0.002, Transform3D(Basis(), Vector3(0.225, -0.01, 0.0065)), Color(0.72, 0.71, 0.68, 1.0), S.GLOSS)
		2: _plank(k, "WAITING ROOM", 1.16, Color(0.24, 0.23, 0.22, 1.0), PAPER, true)
		3: _plank(k, "COMPLAINTS", 1.0, Color(0.24, 0.23, 0.22, 1.0), PAPER, true)
		4:
			_poster(k, Vector2(0.62, 0.62), PAPER)
			k.words("FILL IN FORM 1", _on(0, 0.12, z - 0.012), 0.06, INK, {"weight": 0.17, "gap": 0.22, "fit": 0.5})
			k.words("TO GET", _on(0, 0.0, z - 0.012), 0.05, INK, {"weight": 0.17, "gap": 0.22})
			k.words("FORM 1", _on(0, -0.14, z - 0.012), 0.085, Color(0.75, 0.2, 0.1, 1.0), {"weight": 0.2, "gap": 0.22})
		5: _plank(k, "PLEASE REMAIN SEATED", 1.16, Color(0.66, 0.24, 0.10, 1.0), PAPER, false)
		6: _plank(k, "MANAGEMENT", 1.0, Color(0.24, 0.23, 0.22, 1.0), PAPER, false)
		7: _plank(k, "MAIL ROOM", 0.9, Color(0.24, 0.23, 0.22, 1.0), PAPER, false)
		8: _plank(k, "FILES", 0.62, Color(0.24, 0.23, 0.22, 1.0), PAPER, false)
		9: _plank(k, "SNACKS", 0.8, Color(0.24, 0.23, 0.22, 1.0), PAPER, true)
		10: _plank(k, "TAKE A NUMBER", 1.16, Color(0.66, 0.24, 0.10, 1.0), PAPER, true)
		11, 12, 13: _motto(k, look - 11)
		14: _employee(k)


# What management hangs up to cheer everybody on: a picture, one big word, and what it means here.
static func _motto(k: Pen, which: int) -> void:
	_poster(k, Vector2(1.12, 0.74), Color(0.085, 0.08, 0.085, 1.0))
	var sky := [Color(0.93, 0.55, 0.24, 1.0), Color(0.30, 0.47, 0.50, 1.0), Color(0.80, 0.76, 0.64, 1.0)][which] as Color
	for i in 6:   # (its sky, in six flat bands, darker upward)
		k.face_two(Vector3(0, -0.062 + 0.065 * i, 0.001), 0.94, 0.065, Basis(), sky.darkened(0.06 * i))
	var xf := func(x: float, y: float, turn := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.BACK, turn), Vector3(x, y, 0.004))
	match which:
		0:   # an hourglass whose sand has not started
			k.face_two(Vector3(0, -0.075, 0.002), 0.94, 0.04, Basis(), Color(0.30, 0.13, 0.08, 1.0))
			for sg: float in [-1.0, 1.0]:
				k.plate(PackedVector2Array([Vector2(-0.085, sg * 0.145), Vector2(0.085, sg * 0.145), Vector2(0.075, sg * 0.07), Vector2(0.008, 0.0), Vector2(-0.008, 0.0), Vector2(-0.075, sg * 0.07)]), 0.002, xf.call(0.0, 0.105), Color(0.86, 0.88, 0.84, 1.0), S.GLOSS)
				k.bar(Vector3(0, 0.105 + sg * 0.158, 0.006), Vector3(0.23, 0.026, 0.006), LAMINATE.darkened(0.35), S.GLOSS, 0.002)
				k.bar(Vector3(sg * 0.1, 0.105, 0.005), Vector3(0.012, 0.30, 0.004), LAMINATE.darkened(0.35), S.GLOSS, 0.001)
			k.plate(PackedVector2Array([Vector2(-0.076, 0.118), Vector2(0.076, 0.118), Vector2(0.070, 0.07), Vector2(0.006, 0.006), Vector2(-0.006, 0.006), Vector2(-0.070, 0.07)]), 0.002, xf.call(0.0, 0.105).translated_local(Vector3(0, 0, 0.0025)), Color(0.78, 0.36, 0.13, 1.0), S.GLOSS)
		1:   # four windows, and each points at the next
			for i in 4:
				var a := TAU * i / 4.0
				var c := Vector2(sin(a), cos(a)) * 0.125 * Vector2(1.7, 1.0) + Vector2(0, 0.105)
				k.plate(PackedVector2Array([Vector2(-0.055, 0.016), Vector2(0.015, 0.016), Vector2(0.015, 0.042), Vector2(0.065, 0.0), Vector2(0.015, -0.042), Vector2(0.015, -0.016), Vector2(-0.055, -0.016)]), 0.003, xf.call(c.x, c.y, -a), [PAPER, Color(0.93, 0.62, 0.22, 1.0)][i % 2], S.GLOSS)
		2:   # how it is going
			for e: Array in [[-0.40, 0.09, 0.008, 0.33], [0.0, -0.065, 0.80, 0.008]]:
				k.face_two(Vector3(e[0], e[1], 0.004), e[2], e[3], Basis(), INK)
			for i in 9:
				k.face_two(Vector3(-0.32 + 0.09 * i, -0.055, 0.004), 0.005, 0.02, Basis(), INK)
			k.face_two(Vector3(-0.02, 0.0, 0.005), 0.72, 0.014, Basis(), Color(0.78, 0.17, 0.09, 1.0))
			k.plate(PackedVector2Array([Vector2(0.0, 0.03), Vector2(0.05, 0.0), Vector2(0.0, -0.03)]), 0.002, xf.call(0.335, 0.0), Color(0.78, 0.17, 0.09, 1.0), S.GLOSS)
	k.words(["PATIENCE", "TEAMWORK", "PROGRESS"][which], _on(0, -0.232, 0.0), 0.095, PAPER, {"weight": 0.15, "gap": 0.40, "fit": 0.86})
	k.words(["YOU HAVE NO CHOICE", "ASK AT THE NEXT WINDOW", "IS BEING LOOKED INTO"][which], _on(0, -0.322, 0.0), 0.036, Color(0.93, 0.62, 0.22, 1.0), {"weight": 0.17, "gap": 0.34, "fit": 0.86})


# The employee of the eon. It has been the same one every time: hang up several.
static func _employee(k: Pen) -> void:
	var wood := Color(0.42, 0.25, 0.14, 1.0)
	for sg: float in [-1.0, 1.0]:
		k.bar(Vector3(sg * 0.255, 0, -0.004), Vector3(0.05, 0.74, 0.04), wood, S.GLOSS, 0.008)
		k.bar(Vector3(0, sg * 0.345, -0.004), Vector3(0.46, 0.05, 0.04), wood, S.GLOSS, 0.008, 3)
	k.face_two(Vector3(0, 0.08, -0.006), 0.46, 0.48, Basis(), Color(0.36, 0.45, 0.46, 1.0))
	k.face_two(Vector3(0, -0.24, -0.006), 0.46, 0.16, Basis(), wood.darkened(0.3))
	var at := func(z: float) -> Transform3D: return Transform3D(Basis(), Vector3(0, 0, z))
	var red := Color(0.70, 0.24, 0.16, 1.0)
	k.plate(PackedVector2Array([Vector2(-0.20, -0.16), Vector2(0.20, -0.16), Vector2(0.185, -0.06), Vector2(0.07, -0.01), Vector2(-0.07, -0.01), Vector2(-0.185, -0.06)]), 0.003, at.call(-0.003), Color(0.33, 0.34, 0.37, 1.0), S.GLOSS)          # his good suit
	k.plate(PackedVector2Array([Vector2(-0.055, -0.005), Vector2(0.055, -0.005), Vector2(0.0, -0.13)]), 0.003, at.call(-0.0005), PAPER, S.GLOSS)
	k.plate(PackedVector2Array([Vector2(-0.014, -0.02), Vector2(0.014, -0.02), Vector2(0.02, -0.11), Vector2(0.0, -0.135), Vector2(-0.02, -0.11)]), 0.003, at.call(0.002), Color(0.83, 0.40, 0.15, 1.0), S.GLOSS)
	k.lathe(Vector3(0, 0.085, 0.0), [[0.0, 0.0], [0.082, 0.0], [0.09, 0.004], [0.08, 0.010], [0.0, 0.014]], 28, red, S.GLOSS, Basis(Vector3.RIGHT, PI * 0.5))
	for sg: float in [-1.0, 1.0]:
		k.plate(PackedVector2Array([Vector2(sg * 0.075, 0.125), Vector2(sg * 0.035, 0.155), Vector2(sg * 0.075, 0.20), Vector2(sg * 0.125, 0.255), Vector2(sg * 0.118, 0.19)]), 0.003, at.call(0.002), PAPER.darkened(0.12), S.GLOSS)
		k.lathe(Vector3(sg * 0.034, 0.10, 0.013), [[0.0, 0.0], [0.016, 0.0], [0.014, 0.003], [0.0, 0.004]], 14, Color(0.97, 0.86, 0.42, 1.0), S.GLOSS, Basis(Vector3.RIGHT, PI * 0.5))
		k.bar(Vector3(sg * 0.034, 0.112, 0.017), Vector3(0.042, 0.013, 0.004), red.darkened(0.25), S.GLOSS, 0.001)      # (he has seen it all)
	k.bar(Vector3(0, 0.045, 0.013), Vector3(0.055, 0.006, 0.003), INK, S.GLOSS, 0.001)
	k.bar(Vector3(0, -0.245, -0.002), Vector3(0.40, 0.10, 0.012), Color(0.72, 0.56, 0.27, 1.0), S.METAL, 0.003)
	k.words("EMPLOYEE", _on(0, -0.236, 0.0045), 0.030, INK, {"weight": 0.17, "gap": 0.26, "fit": 0.34})
	k.words("OF THE EON", _on(0, -0.282, 0.0045), 0.030, INK, {"weight": 0.17, "gap": 0.26, "fit": 0.34})


static func _poster(k: Pen, s: Vector2, col: Color) -> void:
	k.bar(Vector3(0, 0, -0.012), Vector3(s.x, s.y, 0.022), col, S.GLOSS, 0.002)
	for sg: float in [-1.0, 1.0]:
		k.bar(Vector3(sg * (s.x * 0.5 + 0.006), 0, -0.006), Vector3(0.026, s.y + 0.038, 0.036), Room.ALU, S.METAL, 0.004)
		k.bar(Vector3(0, sg * (s.y * 0.5 + 0.006), -0.006), Vector3(s.x - 0.014, 0.026, 0.036), Room.ALU, S.METAL, 0.004, 3)


static func _plank(k: Pen, text: String, w: float, col: Color, ink: Color, hung: bool) -> void:
	k.bar(Vector3.ZERO, Vector3(w, 0.24, 0.036), col, S.GLOSS, 0.006)
	for sg: float in ([1.0, -1.0] if hung else [1.0]):
		var b := Basis(Vector3.UP, 0.0 if sg > 0.0 else PI)
		k.words(text, Pen.flat(Transform3D(b, b * Vector3(0, -0.052, 0.0185))), 0.105, ink, {"weight": 0.17, "gap": 0.24, "fit": w - 0.12})
	if hung:
		for sg: float in [-1.0, 1.0]:
			k.tube([Vector3(sg * w * 0.42, 0.12, 0), Vector3(sg * w * 0.42, 1.25, 0)], 0.004, 5, Color(0.3, 0.3, 0.3, 1.0), S.METAL, 0)
