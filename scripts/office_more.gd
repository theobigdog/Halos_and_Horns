# More of office_pieces.gd (read its header): the air duct, the elevator nobody can call, the loudspeaker, the small things on desks and counters.
# Drawn with office_pen.gd, front +z, origin the bottom middle.
extends RefCounted

const Pen = preload("res://scripts/office_pen.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")
const Room = preload("res://scripts/office_room.gd")

const DUCTS := ["Closed", "Open below", "Open above"]
const SMALLS := ["Telephone", "Coffee mug", "Tray of papers", "Sign: back in 5 minutes", "Stack of form 1", "Three mugs", "Stamp and ink pad", "Rolled-up tickets"]
const DUCT := Vector3(3.0, 0.75, 0.74)      # 0.70 wide inside, its floor 3 cm up: demons only, crouching or as something
const LIFT := Vector3(3.0, 3.0, 0.3)
const SPEAKER := Vector3(0.44, 0.3, 0.2)
const SMALL := Vector3(0.4, 0.3, 0.3)
const HOLE := 0.62                          # how long a duct's opening is

const ZINC := Color(0.60, 0.625, 0.63, 1.0)
const DARK := Color(0.12, 0.115, 0.115, 1.0)
const CREAM := Color(0.86, 0.82, 0.71, 1.0)
const PAPER := Color(0.92, 0.90, 0.83, 1.0)
const INK := Color(0.16, 0.16, 0.18, 1.0)
const AMBER := Color(1.0, 0.62, 0.16, 1.0)
const RED := Color(0.80, 0.17, 0.10, 1.0)


static func _on(x: float, y: float, z: float) -> Callable:
	return Pen.flat(Transform3D(Basis(), Vector3(x, y, z)))


# A length of air duct along x, under a floor that is its lid (or its own, when it is open above and stands free): sheet steel, a flange every 1.5 m.
static func duct(k: Pen, w: float, look: int) -> void:
	var hx := w * 0.5
	var hz := DUCT.z * 0.5
	var h := DUCT.y
	var hole := [] if look != 1 else [[-HOLE * 0.5, HOLE * 0.5, -hz + 0.05, hz - 0.05]]
	k.level("of_wall", -hx, hx, -hz, hz, 0.0, ZINC, hole, -1.0)
	k.level("of_wall", -hx, hx, -hz + 0.02, hz - 0.02, 0.03, ZINC.darkened(0.25), hole)
	for r: Array in Pen.cut(-hx, hx, -hz, hz, hole):
		k.box(Vector3((r[0] + r[1]) * 0.5, 0.015, (r[2] + r[3]) * 0.5), Vector3(r[1] - r[0], 0.03, r[3] - r[2]))
	for sg: float in [-1.0, 1.0]:
		k.upright("of_wall", -hx, hx, 0.0, h, sg * hz, ZINC, [], sg)
		k.upright("of_wall", -hx, hx, 0.03, h, sg * (hz - 0.02), ZINC.darkened(0.25), [], -sg)
		k.box(Vector3(0, h * 0.5, sg * (hz - 0.01)), Vector3(w, h, 0.02))
		k.face("of_wall", Vector3(sg * hx, 0, -hz), Vector3(0, 0, hz * 2.0), Vector3(0, 0.03, 0), Vector3(sg, 0, 0), ZINC)
		for s: float in [-1.0, 1.0]:
			k.face("of_wall", Vector3(sg * hx, 0, s * (hz - 0.01) - 0.01), Vector3(0, 0, 0.02), Vector3(0, h, 0), Vector3(sg, 0, 0), ZINC)
	var n := maxi(roundi(w / 1.5), 1)
	for i in n + 1:                                                        # its flanges
		var x := clampf(-hx + w * i / n, -hx + 0.02, hx - 0.02)
		for sg: float in [-1.0, 1.0]:
			k.bar(Vector3(x, h * 0.5 - 0.012, sg * (hz + 0.012)), Vector3(0.04, h + 0.02, 0.024), ZINC.darkened(0.12), S.METAL, 0.003)
			for y: float in [0.12, 0.38, 0.64]:
				k.lathe(Vector3(x, y, sg * (hz + 0.024)), [[0.011, 0.0], [0.009, 0.007], [0.0, 0.008]], 6, ZINC.lightened(0.15), S.METAL, Basis(Vector3.RIGHT, sg * PI * 0.5))
		if hole.is_empty() or absf(x) > HOLE * 0.5 + 0.03:
			k.bar(Vector3(x, -0.012, 0), Vector3(0.04, 0.024, hz * 2.0 + 0.048), ZINC.darkened(0.12), S.METAL, 0.003)
	if look == 1:                                                          # a frame round the hole, its grille hanging from one side
		for sg: float in [-1.0, 1.0]:
			k.bar(Vector3(sg * (HOLE * 0.5 - 0.0), 0.012, 0), Vector3(0.03, 0.054, hz * 2.0 - 0.08), Room.ALU, S.METAL, 0.004)
			k.bar(Vector3(0, 0.012, sg * (hz - 0.05)), Vector3(HOLE - 0.03, 0.054, 0.03), Room.ALU, S.METAL, 0.004)
		var was := k.at
		k.at = was * Transform3D(Basis(Vector3.BACK, 0.12), Vector3(HOLE * 0.5 + 0.02, -0.33, 0))
		_grille(k, 0.56, 0.58)
		k.at = was


static func _grille(k: Pen, w: float, h: float) -> void:   # (stands in y and z, its middle at 0)
	for sg: float in [-1.0, 1.0]:
		k.bar(Vector3(0, 0, sg * (w * 0.5 - 0.015)), Vector3(0.014, h, 0.03), Room.ALU.darkened(0.12), S.GLOSS, 0.003)
		k.bar(Vector3(0, sg * (h * 0.5 - 0.015), 0), Vector3(0.014, 0.03, w - 0.06), Room.ALU.darkened(0.12), S.GLOSS, 0.003, 48)
	for i in 11:
		k.bar(Vector3(0, -h * 0.5 + 0.055 + (h - 0.11) * i / 10.0, 0), Vector3(0.003, 0.03, w - 0.06), Room.ALU.darkened(0.2), S.GLOSS, 0.0008, 48, Basis(Vector3.BACK, 0.6))


# The elevator everybody came by: shut but for a finger's width, on its way down. (Jan 1 2027, Ted: "it doesn't look real. Without the 666, I wouldn't ever
# know that's what it was": a flat board with two plates on it. Now the doors stand deep in a steel portal, apart a little over a dark shaft, and it has
# what every elevator has: a grooved sill, a dial over the doors, a plate with two buttons, a lit arrow.)
static func lift(k: Pen) -> void:
	var s := LIFT
	var back := -s.z * 0.5
	var z := s.z * 0.5                                                     # the portal's front
	var door := back + 0.09                                                # the doors' face, 21 cm further in
	var hw := 1.0
	var tall := 2.2
	var steel := Color(0.70, 0.725, 0.74, 0.5)                             # (0.5: big polished sheets, office_shaders.gd)
	var dull := steel.darkened(0.30)
	var stone := Color(0.30, 0.255, 0.225, 1.0)
	k.box(Vector3(0, s.y * 0.5, (back + door) * 0.5), Vector3(s.x, s.y, door - back))
	for sg: float in [-1.0, 1.0]:                                          # the wall round it: dark polished stone in four slabs
		k.box(Vector3(sg * (hw + 0.25), s.y * 0.5, 0), Vector3(0.5, s.y, s.z))
		for e: Array in [[0.0, 1.0], [1.0, 2.0], [2.0, s.y]]:
			k.bar(Vector3(sg * (hw + 0.335), (float(e[0]) + float(e[1])) * 0.5, -0.02), Vector3(0.33, float(e[1]) - float(e[0]) - 0.008, s.z - 0.04), stone, S.GLOSS, 0.006)
		# the portal's side: a broad steel face, its cheek going back to the doors, a thin lip round the front
		k.bar(Vector3(sg * (hw + 0.085), (tall + 0.16) * 0.5, 0), Vector3(0.17, tall + 0.16, s.z), steel, Pen.OS_.SHEET, 0.008)
		k.bar(Vector3(sg * (hw + 0.155), (tall + 0.17) * 0.5, z - 0.004), Vector3(0.022, tall + 0.17, 0.02), steel.lightened(0.2), Pen.OS_.SHEET, 0.003)
	k.box(Vector3(0, (tall + s.y) * 0.5, 0), Vector3(hw * 2.0, s.y - tall, s.z))
	k.bar(Vector3(0, (tall + 0.16 + s.y) * 0.5, -0.02), Vector3(hw * 2.0 + 0.33, s.y - tall - 0.168, s.z - 0.04), stone, S.GLOSS, 0.006)
	k.bar(Vector3(0, tall + 0.08, 0), Vector3(hw * 2.0, 0.16, s.z), steel, Pen.OS_.SHEET, 0.008)
	k.bar(Vector3(0, tall + 0.155, z - 0.004), Vector3(hw * 2.0 + 0.33, 0.022, 0.02), steel.lightened(0.2), Pen.OS_.SHEET, 0.003)
	# the shaft behind, and the doors before it: two leaves, each a field in a frame, a rubber edge where they meet
	k.bar(Vector3(0, tall * 0.5, back + 0.015), Vector3(hw * 2.0, tall, 0.03), Color(0.012, 0.011, 0.012, 1.0), S.GLOSS, 0.002)
	k.bar(Vector3(0, tall * 0.5, back + 0.034), Vector3(0.012, tall - 0.06, 0.006), Color(1.0, 0.36, 0.10, 0.5), S.GLOW, 0.001)      # (a light far down)
	var gap := 0.028
	for sg: float in [-1.0, 1.0]:
		var w := hw - gap
		var mid := sg * (gap + w * 0.5)
		k.bar(Vector3(mid, tall * 0.5 + 0.012, door - 0.022), Vector3(w, tall - 0.02, 0.03), steel.darkened(0.06), Pen.OS_.SHEET, 0.003)
		for e: Array in [[-0.5, 0.055], [0.5, 0.055]]:                       # stiles and rails, standing out 6 mm
			k.bar(Vector3(mid + float(e[0]) * (w - 0.11), tall * 0.5 + 0.012, door - 0.004), Vector3(0.11, tall - 0.02, 0.012), steel.lightened(0.10), Pen.OS_.SHEET, 0.003)
		for y: float in [0.09, 1.02, tall - 0.07]:
			k.bar(Vector3(mid, y, door - 0.004), Vector3(w - 0.22, 0.13, 0.012), steel.lightened(0.10), Pen.OS_.SHEET, 0.003)
		k.bar(Vector3(sg * (gap + 0.002), tall * 0.5 + 0.012, door - 0.010), Vector3(0.012, tall - 0.02, 0.030), DARK, S.GLOSS, 0.003)
		k.bar(Vector3(mid, 0.20, door + 0.0035), Vector3(w - 0.24, 0.07, 0.003), dull, S.METAL, 0.001)                                 # (where a thousand carts hit it)
	# the sill: aluminum with the doors' tracks in it
	k.bar(Vector3(0, 0.008, (door + z) * 0.5 + 0.01), Vector3(hw * 2.0, 0.016, z - door + 0.02), Room.ALU, S.METAL, 0.003)
	for i in 5:
		k.bar(Vector3(0, 0.0165, door + 0.035 + 0.034 * i), Vector3(hw * 2.0 - 0.02, 0.003, 0.010), DARK, S.GLOSS, 0.0008)
	# where it is: a dial that ran out of floors, its hand hard down on the last one, and the number
	k.bar(Vector3(0, tall + 0.08, z + 0.002), Vector3(0.56, 0.135, 0.014), DARK, S.GLOSS, 0.004)
	k.words("B 666", _on(-0.055, tall + 0.038, z + 0.0095), 0.085, AMBER, {"weight": 0.15, "gap": 0.26, "sub": S.GLOW})
	k.plate(PackedVector2Array([Vector2(-0.035, 0.03), Vector2(0.035, 0.03), Vector2(0.0, -0.035)]), 0.002, Transform3D(Basis(), Vector3(0.205, tall + 0.08, z + 0.0100)), AMBER, S.GLOW)
	var hub := Vector3(0, tall + 0.25, z - 0.038)
	for ring: Array in [[0.47, 0.0, Room.BRONZE.lightened(0.45), 0.012], [0.44, 0.012, CREAM, 0.004]]:
		var half := PackedVector2Array()
		for i in 25:
			half.append(Vector2.from_angle(PI * i / 24.0) * float(ring[0]))
		k.plate(half, ring[3], Transform3D(Basis(), hub + Vector3(0, 0, float(ring[1]) + 0.004)), ring[2], S.METAL if ring[1] == 0.0 else S.GLOSS)
	for i in 13:
		var a := PI * (i + 0.5) / 13.0
		var long := 0.075 if i % 3 == 0 else 0.045
		k.bar(hub + Vector3(cos(a), sin(a), 0) * (0.415 - long * 0.5) + Vector3(0, 0, 0.0195), Vector3(long, 0.011, 0.003), RED if i == 0 else INK, S.GLOSS, 0.0008, 0, Basis(Vector3.BACK, a))
	var hand := PI * 0.5 / 13.0
	k.bar(hub + Vector3(cos(hand), sin(hand), 0) * 0.16 + Vector3(0, 0, 0.026), Vector3(0.36, 0.016, 0.005), RED, S.GLOSS, 0.0015, 0, Basis(Vector3.BACK, hand))
	k.lathe(hub + Vector3(0, 0.012, 0.014), [[0.036, 0.0], [0.036, 0.012], [0.026, 0.020], [0.0, 0.021]], 20, Room.BRONZE.lightened(0.45), S.METAL, Basis(Vector3.RIGHT, PI * 0.5))
	# the buttons, at the right: up was never wired, down is lit
	var px := hw + 0.335
	var f := z - 0.040
	k.bar(Vector3(px, 1.14, f + 0.006), Vector3(0.17, 0.40, 0.014), steel, S.METAL, 0.005)
	for sg: float in [1.0, -1.0]:
		var at := Vector3(px, 1.14 + 0.085 * sg, f + 0.012)
		var lit := sg < 0.0
		k.lathe(at, [[0.052, 0.0], [0.052, 0.006], [0.043, 0.008]], 24, AMBER if lit else dull, S.GLOW if lit else S.METAL, Basis(Vector3.RIGHT, PI * 0.5))
		k.lathe(at, [[0.043, 0.0], [0.043, 0.012], [0.036, 0.016], [0.0, 0.016]], 24, CREAM if lit else CREAM.darkened(0.35), S.GLOSS, Basis(Vector3.RIGHT, PI * 0.5))
		k.plate(PackedVector2Array([Vector2(-0.018, -0.012 * sg), Vector2(0.018, -0.012 * sg), Vector2(0.0, 0.018 * sg)]) if lit else PackedVector2Array([Vector2(0.018, -0.012), Vector2(-0.018, -0.012), Vector2(0.0, 0.018)]), 0.001,
				Transform3D(Basis(), at + Vector3(0, 0, 0.0168)), RED if lit else INK, S.GLOSS)
	for sg: float in [-1.0, 1.0]:
		k.lathe(Vector3(px, 1.14 + 0.18 * sg, f + 0.012), [[0.007, 0.0], [0.006, 0.003], [0.0, 0.0035]], 8, dull, S.METAL, Basis(Vector3.RIGHT, PI * 0.5))
	# ...and at the left what it carries
	k.bar(Vector3(-px, 1.45, f + 0.004), Vector3(0.25, 0.20, 0.010), Room.BRONZE.lightened(0.45), S.METAL, 0.003)
	k.words("CAPACITY", _on(-px, 1.485, f + 0.0095), 0.030, INK, {"weight": 0.18, "gap": 0.24, "fit": 0.21})
	k.words("13 SOULS", _on(-px, 1.405, f + 0.0095), 0.038, INK, {"weight": 0.2, "gap": 0.24, "fit": 0.21})


# A loudspeaker on a wall, tipped down a little: everybody hears it, nobody understands why.
static func speaker(k: Pen) -> void:
	var s := SPEAKER
	k.bar(Vector3(0, s.y * 0.5, -s.z * 0.5 + 0.01), Vector3(0.12, 0.16, 0.02), DARK, S.METAL, 0.003)
	k.tube([Vector3(0, s.y * 0.5, -s.z * 0.5 + 0.02), Vector3(0, s.y * 0.5, -0.02)], 0.018, 10, DARK, S.METAL)
	var was := k.at
	k.at = was * Transform3D(Basis(Vector3.RIGHT, 0.20), Vector3(0, s.y * 0.5, 0.03))
	k.bar(Vector3.ZERO, Vector3(0.42, 0.25, 0.10), CREAM.darkened(0.06), S.GLOSS, 0.014)
	k.bar(Vector3(0, 0, 0.05), Vector3(0.37, 0.20, 0.006), DARK, S.GLOSS, 0.002)
	for i in 9:
		k.bar(Vector3(0, -0.088 + 0.022 * i, 0.056), Vector3(0.37, 0.009, 0.010), CREAM.darkened(0.16), S.GLOSS, 0.002)
	k.egg(Vector3(0.185, -0.108, 0.052), Vector3.ONE * 0.007, 5, 8, Color(1.0, 0.2, 0.1, 0.9), S.GLOW)
	k.at = was
	k.box(Vector3(0, s.y * 0.5, 0.01), Vector3(0.42, 0.28, 0.17))


# ---------------------------------------------------------------- small things that lie about (scenery: too small to be)

static func small(k: Pen, look: int) -> void:
	match look:
		0: _phone(k)
		1: _mug(k, Vector3.ZERO, 0.7, Color(0.82, 0.36, 0.12, 1.0))
		2:
			for sg: float in [-1.0, 1.0]:
				k.bar(Vector3(sg * 0.125, 0.045, 0), Vector3(0.008, 0.09, 0.32), DARK, S.GLOSS, 0.002)
			for y: float in [0.006, 0.062]:
				k.bar(Vector3(0, y, 0), Vector3(0.25, 0.006, 0.32), DARK, S.GLOSS, 0.002)
			for i in 9:
				k.bar(Vector3(0.004 * (Pen.h(i, 2) - 0.5), 0.0125 + 0.0042 * i + (0.022 if i > 5 else 0.0), 0.004), Vector3(0.21, 0.004, 0.297), PAPER.darkened(0.05 * (i % 3)), S.GLOSS, 0.001, 0, Basis(Vector3.UP, 0.07 * (Pen.h(i, 9) - 0.5)))
			k.box(Vector3(0, 0.045, 0), Vector3(0.26, 0.09, 0.32))
		3:   # a clock face made of card: back in five minutes, since whenever
			k.plate(PackedVector2Array([Vector2(-0.14, 0.0), Vector2(0.14, 0.0), Vector2(0.14, 0.20), Vector2(-0.14, 0.20)]), 0.004, Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0, 0.001, 0.03)), PAPER, S.GLOSS)
			k.plate(PackedVector2Array([Vector2(-0.14, 0.0), Vector2(0.14, 0.0), Vector2(0.14, 0.20), Vector2(-0.14, 0.20)]), 0.004, Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0, 0.001, -0.057)), PAPER.darkened(0.1), S.GLOSS)
			var b := Basis(Vector3.RIGHT, -0.22)
			k.words("BACK IN", Pen.flat(Transform3D(b, Vector3(0, 0.001, 0.03) + b * Vector3(0, 0.145, 0.0025))), 0.032, INK, {"weight": 0.18, "gap": 0.24})
			k.words("5 MINUTES", Pen.flat(Transform3D(b, Vector3(0, 0.001, 0.03) + b * Vector3(0, 0.075, 0.0025))), 0.038, RED, {"weight": 0.2, "gap": 0.24, "fit": 0.24})
			k.bar(Vector3(0, 0.001, 0.03) + b * Vector3(0, 0.04, 0.0025), Vector3(0.2, 0.004, 0.001), INK, S.GLOSS, 0.0003, 0, b)
		4:
			for i in 12:
				k.bar(Vector3(0.006 * (Pen.h(i, 2) - 0.5), 0.007 + 0.0128 * i, 0.006 * (Pen.h(i, 3) - 0.5)), Vector3(0.21, 0.0122, 0.297), PAPER.darkened(0.06 * (i % 3)), S.GLOSS, 0.001, 0, Basis(Vector3.UP, 0.16 * (Pen.h(i, 9) - 0.5)))
			var flat := Basis(Vector3.UP, 0.16 * (Pen.h(11, 9) - 0.5)) * Basis(Vector3.RIGHT, -PI * 0.5)
			k.words("FORM 1", Pen.flat(Transform3D(flat, Vector3(0, 0.1545, -0.08))), 0.03, INK, {"weight": 0.2, "gap": 0.24})
			k.box(Vector3(0, 0.077, 0), Vector3(0.21, 0.154, 0.297))
		5:
			_mug(k, Vector3(-0.09, 0, 0.03), 0.4, Color(0.80, 0.78, 0.70, 1.0))
			_mug(k, Vector3(0.05, 0, -0.05), 2.6, Color(0.20, 0.33, 0.36, 1.0))
			_mug(k, Vector3(0.10, 0, 0.08), 4.4, Color(0.82, 0.36, 0.12, 1.0))
		6:
			k.bar(Vector3(-0.07, 0.012, 0), Vector3(0.13, 0.024, 0.09), DARK, S.GLOSS, 0.004)
			k.bar(Vector3(-0.07, 0.025, 0), Vector3(0.11, 0.004, 0.07), Color(0.45, 0.10, 0.08, 1.0), S.ROUGH, 0.001)
			k.bar(Vector3(0.08, 0.012, 0), Vector3(0.07, 0.024, 0.045), DARK, S.GLOSS, 0.003)
			k.lathe(Vector3(0.08, 0.024, 0), [[0.010, 0.0], [0.009, 0.03], [0.017, 0.05], [0.019, 0.07], [0.012, 0.086], [0.0, 0.09]], 14, Color(0.46, 0.28, 0.15, 1.0), S.VARNISH)
		7:   # a roll of tickets that ran away over the floor
			k.lathe(Vector3(-0.12, 0.05, 0), [[0.016, -0.03], [0.05, -0.03], [0.05, 0.03], [0.016, 0.03], [0.016, -0.03]], 20, PAPER, S.GLOSS, Basis(Vector3.RIGHT, PI * 0.5))
			for i in 7:
				var x := -0.10 + 0.044 * i
				k.bar(Vector3(x, 0.0035 + 0.006 * absf(sin(i * 1.7)), 0.012 * sin(i * 0.8)), Vector3(0.045, 0.0012, 0.055), PAPER.darkened(0.05 * (i % 2)), S.GLOSS, 0.0003, 0, Basis(Vector3.UP, 0.1 * sin(i * 1.3)) * Basis(Vector3.BACK, 0.2 * sin(i * 2.1)))


static func _mug(k: Pen, c: Vector3, turn: float, col: Color) -> void:
	k.lathe(c, [[0.0, 0.0], [0.036, 0.0], [0.041, 0.006], [0.042, 0.09], [0.0395, 0.093], [0.037, 0.09], [0.036, 0.074], [0.0, 0.074, Color(0.17, 0.09, 0.05, 1.0)]], 20, col, S.GLOSS)
	var b := Basis(Vector3.UP, turn)
	k.tube([c + b * Vector3(0.040, 0.073, 0), c + b * Vector3(0.062, 0.071, 0), c + b * Vector3(0.069, 0.048, 0), c + b * Vector3(0.060, 0.026, 0), c + b * Vector3(0.040, 0.022, 0)], 0.0055, 7, col, S.GLOSS)
	k.cyl(c + Vector3(0, 0.046, 0), 0.042, 0.092)


# An old desk telephone, off the hook on purpose.
static func _phone(k: Pen) -> void:
	var body := Color(0.72, 0.67, 0.55, 1.0)
	k.plate(PackedVector2Array([Vector2(-0.10, 0.0), Vector2(0.10, 0.0), Vector2(0.10, 0.022), Vector2(-0.045, 0.085), Vector2(-0.10, 0.085)]), 0.20, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO), body, S.GLOSS)
	var tilt := Basis(Vector3.RIGHT, 0.41)
	for i in 12:
		k.bar(Vector3(0.03, 0.054, 0.028) + tilt * Vector3(-0.032 + 0.032 * (i % 3), 0.005, -0.045 + 0.030 * (i / 3)), Vector3(0.024, 0.010, 0.021), PAPER, S.GLOSS, 0.003, 0, tilt)
	for sg: float in [-1.0, 1.0]:
		k.bar(Vector3(sg * 0.065, 0.090, -0.074), Vector3(0.03, 0.018, 0.035), body.darkened(0.1), S.GLOSS, 0.003)
	# the receiver beside it, its cord
	var b := Basis(Vector3.UP, 0.5)
	var c := Vector3(-0.155, 0.0, 0.06)
	k.tube([c + b * Vector3(0, 0.030, -0.085), c + b * Vector3(0, 0.045, -0.05), c + b * Vector3(0, 0.047, 0.05), c + b * Vector3(0, 0.030, 0.085)], [0.012, 0.014, 0.014, 0.012], 8, body.darkened(0.08), S.GLOSS)
	for sg: float in [-1.0, 1.0]:
		k.lathe(c + b * Vector3(0, 0.0, sg * 0.085), [[0.0, 0.0], [0.026, 0.0], [0.029, 0.012], [0.022, 0.034], [0.0, 0.038]], 14, body.darkened(0.08), S.GLOSS)
	var pts := []
	for i in 41:
		var t := i / 40.0
		var mid := Vector3(-0.12, 0.012, -0.03).lerp(Vector3(-0.085, 0.016, -0.09), t) + Vector3(-0.03 * sin(PI * t), 0, 0)
		pts.append(mid + Vector3(cos(t * TAU * 9.0), sin(t * TAU * 9.0), 0) * 0.007)
	k.tube(pts, 0.0022, 4, body.darkened(0.25), S.GLOSS, 0)
	k.box(Vector3(0, 0.04, 0), Vector3(0.20, 0.08, 0.20))
