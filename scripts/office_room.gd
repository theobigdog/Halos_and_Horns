# The rooms of office_pieces.gd (read its header): wall facings and what is cut into them, windows, glass between rooms, floors, the hung
# ceiling and its lamps, a stair, the floor of an upper storey. Each draws itself at its true size with office_pen.gd and says what is solid of it.
extends RefCounted

const Pen = preload("res://scripts/office_pen.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")

const HT := 0.075                        # half a wall facing's thickness
const DOOR_H := 2.4
const DOOR_SIDE := 0.3                   # the wall left each side of a doorway
const HATCH := Vector2(1.1, 1.4)         # both teams, an angel crouching
const VENT := Vector2(0.55, 0.85)        # demons only
const WALLS := ["Putty", "Waiting room: a stripe and a bumper", "Back office gray", "Tiled", "Putty, over something (no skirting)", "Gray, over something (no skirting)"]
const FLOORS := ["Waiting room carpet", "Vinyl, buff", "Back office carpet", "Vinyl, mint", "Vinyl runner with metal edges"]
const CEILINGS := ["Hung tiles, lamps let into them", "Hung tiles, lamps on wires"]
const GLASSES := ["Glass wall, putty frame", "Glass wall, bronze frame", "Railing (1.1 m)"]
const STAIRS := ["Rail on the left", "Rail on the right"]
const STAIR := Vector3(1.5, 3.2, 7.25)
const RUN := 5.6                         # ...of which steps
const STEPS := 16
const DECK := 0.15

const PUTTY := Color(0.80, 0.755, 0.655, 0.4)
const PUTTY_LOW := Color(0.685, 0.635, 0.535, 0.2)
const GRAY := Color(0.66, 0.685, 0.68, 0.4)
const GRAY_LOW := Color(0.47, 0.515, 0.525, 0.2)
const ORANGE := Color(0.83, 0.40, 0.15, 0.5)
const BROWN := Color(0.40, 0.255, 0.17, 0.5)
const MINT := Color(0.755, 0.83, 0.765, 0.5)
const GREEN := Color(0.20, 0.36, 0.30, 1.0)
const RUBBER := Color(0.17, 0.155, 0.145, 1.0)
const FRAME := Color(0.46, 0.42, 0.355, 1.0)
const BRONZE := Color(0.235, 0.20, 0.17, 1.0)
const ALU := Color(0.66, 0.665, 0.65, 1.0)
const CEIL := Color(0.83, 0.82, 0.77, 0.3)
const TUBE := Color(0.95, 0.98, 0.88, 1.0)

# [from, to (0: the top), surface, color], from the floor up
static func _bands(look: int) -> Array:
	match look:
		1: return [[0.0, 0.94, "of_wall", PUTTY_LOW], [0.94, 1.02, "of_wall", BROWN], [1.02, 1.10, "of_wall", PUTTY], [1.10, 1.30, "of_wall", ORANGE], [1.30, 0.0, "of_wall", PUTTY]]
		2: return [[0.0, 1.2, "of_wall", GRAY_LOW], [1.2, 0.0, "of_wall", GRAY]]
		3: return [[0.0, 1.35, "of_tile", MINT], [1.35, 1.5, "of_tile", GREEN], [1.5, 0.0, "of_wall", Color(0.80, 0.81, 0.745, 0.5)]]
		4: return [[0.0, 0.0, "of_wall", PUTTY]]
		5: return [[0.0, 0.0, "of_wall", GRAY]]
	return [[0.0, 1.1, "of_wall", PUTTY_LOW], [1.1, 0.0, "of_wall", PUTTY]]


# What is open in a wall w x h: [x0, x1, y0, y1]
static func holes(w: float, h: float, what: String) -> Array:
	match what:
		"opening":
			var hw := maxf(w * 0.5 - DOOR_SIDE, 0.2)
			return [[-hw, hw, -0.01, minf(DOOR_H if w < 3.5 else 3.2, h - 0.2)]]   # (a wide one is taller: from the entrance one sees the number board through it)
		"hatch": return [[-HATCH.x * 0.5, HATCH.x * 0.5, -0.01, HATCH.y]]
		"vent": return [[-VENT.x * 0.5, VENT.x * 0.5, -0.01, VENT.y]]
		"window":
			var n := panes(w)
			var each := (w - 0.36) / n
			var out := []
			for i in n:
				var x := -w * 0.5 + 0.18 + each * (i + 0.5)
				out.append([x - each * 0.5 + 0.06, x + each * 0.5 - 0.06, SILL, maxf(h - HEAD, SILL + 0.4)])
			return out
	return []


const SILL := 0.86
const HEAD := 0.62

static func panes(w: float) -> int:
	return maxi(roundi((w - 0.36) / 2.2), 1)


static func wall(k: Pen, w: float, h: float, look: int, what: String) -> void:
	var hx := w * 0.5
	var open := holes(w, h, what)
	var wide := open.map(func(o: Array) -> Array: return [o[0] - 0.04, o[1] + 0.04, o[2] if what != "window" else o[2] - 0.04, o[3] + 0.04])
	for e: Array in _bands(look):
		var top: float = h if e[1] == 0.0 else minf(e[1], h)
		if top > e[0]:
			k.upright(e[2], -hx, hx, e[0], top, HT, e[3], wide)
	k.level("of_wall", -hx, hx, -HT, HT, h, Color(GRAY_LOW, 1.0))
	k.upright("of_wall", -hx, hx, 0.0, h, -HT, Color(GRAY_LOW, 1.0), wide, -1.0)   # (its back, for the light: a facing at the edge of a building has the sun behind it)
	for sg: float in [-1.0, 1.0]:
		k.face("of_wall", Vector3(sg * hx, 0, -HT), Vector3(0, 0, HT * 2.0), Vector3(0, h, 0), Vector3(sg, 0, 0), _bands(look)[-1][3])
	if look < 4:
		var foot: Array = Pen._spans(-hx, hx, 0.05, wide)
		for s: Array in foot:
			k.strip([Vector2(0.0, HT + 0.016), Vector2(0.012, HT + 0.009), Vector2(0.10, HT + 0.007), Vector2(0.105, HT)], s[0], s[1], RUBBER, S.GLOSS)
		if look == 1:   # the bumper: it takes the chairs' backs
			for s: Array in Pen._spans(-hx, hx, 0.8, wide):
				k.strip([Vector2(0.72, HT), Vector2(0.725, HT + 0.02), Vector2(0.745, HT + 0.027), Vector2(0.825, HT + 0.027), Vector2(0.845, HT + 0.02), Vector2(0.85, HT)], s[0], s[1], BROWN.lightened(0.08), S.GLOSS)
				k.strip([Vector2(0.775, HT + 0.0275), Vector2(0.776, HT + 0.030), Vector2(0.794, HT + 0.030), Vector2(0.795, HT + 0.0275)], s[0], s[1], RUBBER, S.GLOSS)
	if look in [3]:
		for s: Array in Pen._spans(-hx, hx, 1.5, wide):
			k.strip([Vector2(1.494, HT), Vector2(1.496, HT + 0.008), Vector2(1.512, HT + 0.008), Vector2(1.514, HT)], s[0], s[1], ALU, S.METAL)
	match what:
		"opening": _frame(k, open[0], FRAME if look != 2 else GRAY_LOW.darkened(0.25))
		"hatch": _hatch(k, open[0], look)
		"vent": _vent(k, open[0])
		"window": _windows(k, w, h, open)


# A pressed steel frame round an opening to the floor: jambs and head, 8 cm wide on the wall, through its whole depth.
static func _frame(k: Pen, o: Array, col: Color, wide := 0.08, proud := 0.022) -> void:
	var z0 := -HT - 0.006
	var z1 := HT + proud
	var mid := (z0 + z1) * 0.5
	for sg: float in [-1.0, 1.0]:
		k.bar(Vector3((o[1] + wide * 0.5) * sg, (o[3] + wide) * 0.5, mid), Vector3(wide, o[3] + wide, z1 - z0), Color(col, 1.0), S.GLOSS, 0.006, 8)
	k.bar(Vector3(0, o[3] + wide * 0.5, mid), Vector3(o[1] * 2.0, wide, z1 - z0), Color(col, 1.0), S.GLOSS, 0.006, 3)


# Staff hatch: a steel frame, its roller shutter pushed all the way up into a box over it.
static func _hatch(k: Pen, o: Array, look: int) -> void:
	_frame(k, o, FRAME.darkened(0.2), 0.07, 0.03)
	k.bar(Vector3(0, o[3] + 0.17, HT + 0.055), Vector3(1.32, 0.2, 0.11), FRAME, S.GLOSS, 0.012, 32)
	k.bar(Vector3(0, o[3] + 0.045, HT + 0.045), Vector3(1.06, 0.05, 0.03), ALU, S.METAL, 0.004)
	k.words("STAFF", Pen.flat(Transform3D(Basis(), Vector3(0, o[3] + 0.125, HT + 0.1112))), 0.085, Color(0.93, 0.9, 0.8), {"weight": 0.16, "gap": 0.28})


# A return-air vent somebody took the grille off: it hangs from one screw beside the hole.
static func _vent(k: Pen, o: Array) -> void:
	_frame(k, o, ALU.darkened(0.12), 0.045, 0.012)
	var b := Basis(Vector3.BACK, 0.16)
	var c := Vector3(o[1] + 0.12, 0.62, HT + 0.03)
	var was := k.at
	k.at = was * Transform3D(b, c)
	for sg: float in [-1.0, 1.0]:
		k.bar(Vector3(sg * 0.145, 0, 0), Vector3(0.03, 0.62, 0.014), ALU.darkened(0.12), S.GLOSS, 0.003)
		k.bar(Vector3(0, sg * 0.295, 0), Vector3(0.262, 0.03, 0.014), ALU.darkened(0.12), S.GLOSS, 0.003)
	for i in 13:
		k.bar(Vector3(0, -0.255 + 0.0425 * i, 0), Vector3(0.262, 0.03, 0.003), ALU.darkened(0.2), S.GLOSS, 0.0008, 3, Basis(Vector3.RIGHT, 0.6))
	k.at = was


# Aluminum windows with a sill, and blinds that hang as somebody left them years ago.
static func _windows(k: Pen, w: float, h: float, open: Array) -> void:
	var dark := BRONZE.lightened(0.05)
	for i in open.size():
		var o: Array = open[i]
		var cx: float = (o[0] + o[1]) * 0.5
		var wide: float = o[1] - o[0]
		var tall: float = o[3] - o[2]
		for sg: float in [-1.0, 1.0]:
			k.bar(Vector3(cx + sg * (wide * 0.5 + 0.005), (o[2] + o[3]) * 0.5, -0.005), Vector3(0.09, tall + 0.1, 0.17), dark, S.GLOSS, 0.006)
			k.bar(Vector3(cx, (o[2] + o[3]) * 0.5 + sg * (tall * 0.5 + 0.005), -0.005), Vector3(wide - 0.08, 0.09, 0.17), dark, S.GLOSS, 0.006, 3)
		k.pane(Vector3(cx, (o[2] + o[3]) * 0.5, -0.03), wide - 0.07, tall - 0.07, Basis(), Pen.h(i, 3), Color(1.0, 0.72, 0.42))
		# the blind: a head rail, slats down to where it stuck
		var u := Pen.h(i + int(w * 7.0), 11)
		var drop := tall * (0.10 + 0.34 * u)
		var tilt := 0.35 + 0.8 * Pen.h(i, 23)
		var slat := Color(0.86, 0.83, 0.74, 1.0)
		k.bar(Vector3(cx, o[3] - 0.065, 0.045), Vector3(wide - 0.10, 0.04, 0.05), slat.darkened(0.12), S.GLOSS, 0.004)
		var n := int(drop / 0.042)
		var hang := (Pen.h(i, 5) - 0.5) * 0.05 * (1.0 if i % 3 == 1 else 0.0)   # (one in three hangs crooked)
		for j in n:
			var y: float = o[3] - 0.105 - 0.042 * j
			var b := Basis(Vector3.BACK, hang * j / float(n)) * Basis(Vector3.RIGHT, tilt)
			k.face_two(Vector3(cx, y, 0.045), wide - 0.11, 0.044, b, slat.darkened(0.07 * Pen.h(j, i)))
		k.bar(Vector3(cx, o[3] - 0.105 - 0.042 * n, 0.045), Vector3(wide - 0.11, 0.022, 0.034), slat.darkened(0.12), S.GLOSS, 0.004, 0, Basis(Vector3.BACK, hang))
		k.tube([Vector3(o[0] + 0.12, o[3] - 0.08, 0.076), Vector3(o[0] + 0.12, o[3] - 0.08 - drop - 0.3, 0.08)], 0.0035, 5, slat.darkened(0.2), S.GLOSS)
	k.bar(Vector3(0, SILL - 0.055, HT + 0.03), Vector3(w - 0.24, 0.03, 0.10), PUTTY.lightened(0.1), S.GLOSS, 0.007)


static func wall_solids(k: Pen, w: float, h: float, what: String) -> void:
	var open := holes(w, h, what)
	for r: Array in Pen.cut(-w * 0.5, w * 0.5, 0.0, h, open):
		if what == "window" and r[3] - r[2] < h and r[1] - r[0] < 0.3:   # (the posts between panes go with the glass's height)
			pass
		k.box(Vector3((r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5, 0), Vector3(r[1] - r[0], r[3] - r[2], HT * 2.0))
	if what == "window":
		for o: Array in open:
			k.pane_solid(Vector3((o[0] + o[1]) * 0.5, (o[2] + o[3]) * 0.5, 0), Vector3(o[1] - o[0], o[3] - o[2], HT * 2.0))


# ---------------------------------------------------------------- glass between rooms, railings

static func glass(k: Pen, w: float, h: float, look: int) -> void:
	var hx := w * 0.5
	var col: Color = [FRAME, BRONZE, BRONZE][look]
	if look == 2:
		var n := maxi(roundi(w / 1.2), 1)
		for i in n + 1:
			var x := -hx + 0.03 + (w - 0.06) * i / n
			k.bar(Vector3(x, h * 0.5, 0), Vector3(0.045, h - 0.04, 0.045), col, S.GLOSS, 0.006, 8)
			if i < n:
				var each := (w - 0.06) / n
				k.pane(Vector3(x + each * 0.5, h * 0.5 + 0.01, 0), each - 0.09, h - 0.24, Basis(), Pen.h(i, 2))
		k.tube([Vector3(-hx, h - 0.03, 0), Vector3(hx, h - 0.03, 0)], 0.028, 10, ORANGE, S.GLOSS)
		k.pane_solid(Vector3(0, h * 0.5, 0), Vector3(w, h, 0.07))
		return
	var foot := 0.34 if look == 0 else 0.1
	k.bar(Vector3(0, foot * 0.5, 0), Vector3(w, foot, 0.08), col.lightened(0.12) if look == 0 else col, S.GLOSS, 0.006, 8)
	k.bar(Vector3(0, foot + 0.02, 0), Vector3(w, 0.04, 0.11), col, S.GLOSS, 0.008)
	k.bar(Vector3(0, h - 0.04, 0), Vector3(w, 0.08, 0.11), col, S.GLOSS, 0.008)
	var n := maxi(roundi((w - 0.08) / 1.5), 1)
	var each := (w - 0.08) / n
	for i in n + 1:
		k.bar(Vector3(-hx + 0.04 + each * i, (foot + 0.04 + h - 0.08) * 0.5, 0), Vector3(0.07, h - 0.11 - foot, 0.10), col, S.GLOSS, 0.007)
	for i in n:
		var x := -hx + 0.04 + each * (i + 0.5)
		k.pane(Vector3(x, (foot + 0.04 + h - 0.08) * 0.5, 0), each - 0.06, h - 0.12 - foot, Basis(), Pen.h(i, 2))
		for y: float in [1.42, 1.50]:   # (two lines stuck on at eye height, so nobody walks into it)
			k.face_two(Vector3(x, y, 0), each - 0.07, 0.03, Basis(), Color(0.86, 0.84, 0.78, 1.0), S.GLOSS, 0.0006)   # (off the pane, or they fight)
	k.box(Vector3(0, (foot + 0.04) * 0.5, 0), Vector3(w, foot + 0.04, 0.1))
	k.box(Vector3(0, h - 0.04, 0), Vector3(w, 0.08, 0.1))
	k.pane_solid(Vector3(0, (foot + 0.04 + h - 0.08) * 0.5, 0), Vector3(w, h - 0.12 - foot, 0.08))


# ---------------------------------------------------------------- floors

const FLOOR_UP := 0.02

static func floor_of(k: Pen, w: float, d: float, look: int) -> void:
	var up := FLOOR_UP if look != 4 else FLOOR_UP + 0.004
	var e: Array = [["of_carpet", Color(0.47, 0.455, 0.425, 0.15)], ["of_vinyl", Color(0.73, 0.675, 0.56, 0.5)], ["of_carpet", Color(0.345, 0.385, 0.41, 0.3)],
			["of_vinyl", Color(0.76, 0.80, 0.735, 0.9)], ["of_vinyl", Color(0.735, 0.665, 0.545, 0.35)]][look]
	k.level(e[0], -w * 0.5, w * 0.5, -d * 0.5, d * 0.5, up, e[1])
	if look == 4:
		for sg: float in [-1.0, 1.0]:
			k.strip([Vector2(0.018, 0.02), Vector2(up + 0.004, 0.012), Vector2(up + 0.004, -0.012), Vector2(0.018, -0.02)], -d * 0.5, d * 0.5, ALU, S.METAL, Basis(Vector3.UP, PI * 0.5), Vector3(sg * w * 0.5, 0, 0))
	else:
		k.box(Vector3(0, up - 0.06, 0), Vector3(w, 0.12, d))


# ---------------------------------------------------------------- the hung ceiling (origin: the middle of its underside; it goes up from there)

# Where its lamps are: [Vector2(x, z), how far under the ceiling, burning]. One in thirteen gave up.
static func lamps(w: float, d: float, look: int) -> Array:
	var each := 3.6 if look == 0 else 4.4
	var nx := maxi(roundi(w / each), 1)
	var nz := maxi(roundi(d / each), 1)
	var out := []
	for i in nx:
		for j in nz:
			var x := snappedf(w * ((i + 0.5) / nx - 0.5), 0.6)                       # (over whole tiles: 1.2 x 0.6)
			var z := snappedf(d * ((j + 0.5) / nz - 0.5) - 0.3, 0.6) + 0.3
			out.append([Vector2(x, z), 0.0 if look == 0 else 1.25, not (i * 5 + j * 3 + nx) % 13 == 7])
	return out


static func ceiling(k: Pen, w: float, d: float, look: int) -> void:
	var list := lamps(w, d, look)
	var gone := []
	if look == 0:
		gone = list.map(func(l: Array) -> Array: return [l[0].x - 0.588, l[0].x + 0.588, l[0].y - 0.288, l[0].y + 0.288])
	k.level("of_ceil", -w * 0.5, w * 0.5, -d * 0.5, d * 0.5, 0.0, CEIL, gone, -1.0)
	k.level("of_wall", -w * 0.5, w * 0.5, -d * 0.5, d * 0.5, 0.16, GRAY_LOW)   # (its back: no sun comes in from above)
	for sg: float in [-1.0, 1.0]:                                               # the angle it lies on, along the walls
		k.strip([Vector2(-0.004, 0.03), Vector2(-0.004, 0.0)], -w * 0.5, w * 0.5, ALU.lightened(0.3), S.GLOSS, Basis(Vector3.UP, 0.0 if sg < 0.0 else PI), Vector3(0, 0, sg * d * 0.5))
	var up := 0.2 if w < 2.5 else 0.16   # (its sides; a lamp by itself is hung under something)
	for sg: float in [-1.0, 1.0]:
		k.face("of_wall", Vector3(-w * 0.5, 0, sg * d * 0.5), Vector3(w, 0, 0), Vector3(0, up, 0), Vector3(0, 0, sg), GRAY)
		k.face("of_wall", Vector3(sg * w * 0.5, 0, -d * 0.5), Vector3(0, 0, d), Vector3(0, up, 0), Vector3(sg, 0, 0), GRAY)
	for i in list.size():
		var l: Array = list[i]
		var c := Vector3(l[0].x, 0, l[0].y)
		if look == 0:
			_troffer(k, c, l[2], i)
		else:
			_batten(k, c + Vector3(0, -float(l[1]), 0), float(l[1]), l[2])


# A lamp let into the tiles: a white tray, two tubes, a rack of thin blades across it.
static func _troffer(k: Pen, c: Vector3, on: bool, i: int) -> void:
	var white := Color(0.86, 0.87, 0.83, 1.0)
	var lit := Color(TUBE.r, TUBE.g, TUBE.b, 1.0) if on else Color(0.45, 0.45, 0.42, 0.0)
	var tray := Color(0.93, 0.95, 0.88, 0.75) if on else Color(0.5, 0.5, 0.47, 0.0)
	var was := k.at
	k.at = was * Transform3D(Basis(), c)
	var id := Vector2(S.GLOW, 0.5)
	# the tray's roof and its four sloping sides
	var lo := Vector2(0.588, 0.288)
	var hi := Vector2(0.55, 0.22)
	var quad := func(a: Vector3, b: Vector3, d: Vector3, e: Vector3, n: Vector3) -> void:
		var ids := []
		for p: Vector3 in [a, b, d, e]:
			ids.append(k.solid.add(k.at * p, (k.at.basis * n).normalized(), tray, Vector2(p.x, p.z), id))
		k.solid.quad(ids[0], ids[1], ids[2], ids[3])
	quad.call(Vector3(-hi.x, 0.09, -hi.y), Vector3(hi.x, 0.09, -hi.y), Vector3(hi.x, 0.09, hi.y), Vector3(-hi.x, 0.09, hi.y), Vector3.DOWN)
	for sg: float in [-1.0, 1.0]:
		quad.call(Vector3(-lo.x, 0.0, sg * lo.y), Vector3(lo.x, 0.0, sg * lo.y), Vector3(hi.x, 0.09, sg * hi.y), Vector3(-hi.x, 0.09, sg * hi.y), Vector3(0, -0.4, -sg))
		quad.call(Vector3(sg * lo.x, 0.0, -lo.y), Vector3(sg * lo.x, 0.0, lo.y), Vector3(sg * hi.x, 0.09, hi.y), Vector3(sg * hi.x, 0.09, -hi.y), Vector3(-sg, -0.4, 0))
		k.tube([Vector3(-0.53, 0.05, sg * 0.105), Vector3(0.53, 0.05, sg * 0.105)], 0.018, 8, lit if on or sg > 0 else Color(0.3, 0.28, 0.27, 0.0), S.GLOW, 0)
		k.bar(Vector3(0, -0.002, sg * 0.28), Vector3(1.176, 0.012, 0.018), white, S.GLOSS, 0.002, 4)
		k.bar(Vector3(sg * 0.58, -0.002, 0), Vector3(0.018, 0.012, 0.542), white, S.GLOSS, 0.002, 4)
	for j in 11:
		k.face_two(Vector3(-0.5 + 0.1 * j, 0.012, 0), 0.54, 0.028, Basis(Vector3.UP, PI * 0.5), Color(0.90, 0.92, 0.86, 1.0))
	k.at = was


# A long lamp hung on two wires: a white spine, two tubes, light all round.
static func _batten(k: Pen, c: Vector3, up: float, on: bool) -> void:
	var white := Color(0.84, 0.85, 0.81, 1.0)
	var lit := TUBE if on else Color(0.45, 0.45, 0.42, 0.0)
	var was := k.at
	k.at = was * Transform3D(Basis(), c)
	k.bar(Vector3(0, 0.05, 0), Vector3(1.6, 0.05, 0.07), white, S.GLOSS, 0.008)
	k.plate(PackedVector2Array([Vector2(-0.15, 0.022), Vector2(-0.035, 0.07), Vector2(0.035, 0.07), Vector2(0.15, 0.022), Vector2(0.15, 0.014), Vector2(0.03, 0.058), Vector2(-0.03, 0.058), Vector2(-0.15, 0.014)]),
			1.56, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO), white.darkened(0.04), S.GLOSS)
	for sg: float in [-1.0, 1.0]:
		k.tube([Vector3(-0.74, 0.012, sg * 0.06), Vector3(0.74, 0.012, sg * 0.06)], 0.018, 8, lit, S.GLOW, 0)
		k.bar(Vector3(sg * 0.76, 0.014, 0), Vector3(0.04, 0.05, 0.19), white, S.GLOSS, 0.006)
		k.tube([Vector3(sg * 0.6, 0.07, 0), Vector3(sg * 0.6, up, 0)], 0.003, 4, Color(0.25, 0.25, 0.25, 1.0), S.METAL, 0)
	k.at = was


static func ceiling_solids(k: Pen, w: float, d: float) -> void:
	k.box(Vector3(0, 0.1, 0), Vector3(w, 0.2, d))


# ---------------------------------------------------------------- up to Management

# A steel stair up toward +z, its foot at -z, a landing at its top. The side without a rail goes against a wall.
static func stair(k: Pen, look: int) -> void:
	var hx := STAIR.x * 0.5
	var z0 := -STAIR.z * 0.5
	var rise := STAIR.y / STEPS
	var go := RUN / STEPS
	var side := -1.0 if look == 0 else 1.0
	var steel := Color(0.34, 0.355, 0.36, 1.0)
	for i in STEPS:
		var y := rise * (i + 1)
		var z := z0 + go * i
		if i < STEPS - 1:
			k.level("of_vinyl", -hx + 0.05, hx - 0.05, z + 0.02, z + go + 0.03, y, Color(0.42, 0.44, 0.44, 0.0))
		k.upright("of_wall", -hx + 0.05, hx - 0.05, y - rise, y - 0.02, z + 0.03, Color(0.50, 0.52, 0.52, 0.0), [], -1.0)
		k.bar(Vector3(0, y - 0.014, z + 0.015), Vector3(STAIR.x - 0.1, 0.03, 0.05), Color(0.82, 0.62, 0.16, 1.0) if i in [0, STEPS - 1] else ALU.darkened(0.25), S.GLOSS, 0.005)
	k.level("of_carpet", -hx, hx, z0 + RUN - go + 0.02, -z0, STAIR.y, Color(0.345, 0.385, 0.41, 0.3))
	var low := -0.26
	for sg: float in [-1.0, 1.0]:   # the strings, and the landing's edge
		var pts := PackedVector2Array([Vector2(z0 - 0.02, 0.0), Vector2(z0 - 0.02, 0.25), Vector2(z0 + RUN - go, STAIR.y + 0.03), Vector2(-z0, STAIR.y + 0.03), Vector2(-z0, STAIR.y - 0.18), Vector2(z0 + RUN + 0.1, STAIR.y - 0.18), Vector2(z0 + 0.42, 0.0)])
		for i in pts.size():
			pts[i].x = -pts[i].x
		k.plate(pts, 0.05, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sg * (hx - 0.025), 0, 0)), steel, S.GLOSS)
	# the underside, for whoever hides below
	var slope := Vector3(0, STAIR.y, RUN - go) * 0.95
	k.face("of_wall", Vector3(-hx + 0.05, low + 0.2, z0 + 0.3), Vector3(STAIR.x - 0.1, 0, 0), slope, Vector3(0, -RUN, STAIR.y).normalized(), Color(0.42, 0.44, 0.44, 0.3))
	k.upright("of_wall", -hx + 0.05, hx - 0.05, low + 0.2 + slope.y, STAIR.y - 0.15, z0 + 0.3 + slope.z, Color(0.42, 0.44, 0.44, 0.3))   # (from there up to the landing's own)
	k.upright("of_wall", -hx + 0.05, hx - 0.05, STAIR.y - 0.15, STAIR.y, -z0, Color(0.42, 0.44, 0.44, 0.3))   # (between the strings' ends)
	k.level("of_wall", -hx + 0.05, hx - 0.05, z0 + 0.3 + slope.z, -z0, STAIR.y - 0.15, Color(0.42, 0.44, 0.44, 0.3), [], -1.0)
	# the rail
	var top := func(z: float) -> float: return minf(0.1 + (z - z0) * STAIR.y / (RUN - go), STAIR.y)
	var x := side * (hx - 0.025)
	for z: float in [z0 + 0.12, z0 + 1.5, z0 + 2.9, z0 + 4.2, z0 + RUN - 0.2, -z0 - 0.04]:
		var y: float = top.call(z)
		k.tube([Vector3(x, y, z), Vector3(x, y + 1.0, z)], 0.02, 8, steel, S.GLOSS, 2)
	for up: float in [0.35, 0.67, 1.0]:
		var pts := [Vector3(x, top.call(z0 + 0.12) + up, z0 + 0.12), Vector3(x, STAIR.y + up, z0 + RUN - go), Vector3(x, STAIR.y + up, -z0 - 0.04)]
		if up == 1.0:
			pts.push_front(Vector3(x, top.call(z0) + up - 0.08, z0 - 0.02))
		k.tube(pts, 0.026 if up == 1.0 else 0.011, 10 if up == 1.0 else 6, ORANGE if up == 1.0 else steel, S.GLOSS)


static func stair_solids(k: Pen, look: int) -> void:
	var hx := STAIR.x * 0.5
	var z0 := -STAIR.z * 0.5
	var slab := func(pts: Array, x0: float, x1: float) -> void:
		var all := []
		for x: float in [x0, x1]:
			for p: Vector2 in pts:
				all.append(Vector3(x, p.y, p.x))
		k.hull(all)
	var end := z0 + RUN - RUN / STEPS
	slab.call([Vector2(z0 - 0.35, 0.0), Vector2(z0 + 0.3, 0.0), Vector2(end, STAIR.y), Vector2(end + 0.25, STAIR.y - 0.15)], -hx, hx)   # (one slope over the steps, smooth to walk)
	slab.call([Vector2(end, STAIR.y), Vector2(-z0, STAIR.y), Vector2(-z0, STAIR.y - 0.15), Vector2(end, STAIR.y - 0.15)], -hx, hx)
	var x := (hx - 0.025) * (-1.0 if look == 0 else 1.0)
	slab.call([Vector2(z0, 0.1), Vector2(z0, 1.0), Vector2(end, STAIR.y + 1.03), Vector2(end, STAIR.y)], x - 0.025, x + 0.025)
	slab.call([Vector2(end, STAIR.y), Vector2(end, STAIR.y + 1.03), Vector2(-z0, STAIR.y + 1.03), Vector2(-z0, STAIR.y)], x - 0.025, x + 0.025)


# An upper storey's floor: carpet above, painted slab with a steel edge below. Origin: the middle of its underside.
static func deck(k: Pen, w: float, d: float) -> void:
	k.level("of_carpet", -w * 0.5, w * 0.5, -d * 0.5, d * 0.5, DECK, Color(0.40, 0.33, 0.30, 0.6))
	k.level("of_ceil", -w * 0.5, w * 0.5, -d * 0.5, d * 0.5, 0.0, CEIL, [], -1.0)
	for sg: float in [-1.0, 1.0]:
		k.face("of_wall", Vector3(-w * 0.5, 0, sg * d * 0.5), Vector3(w, 0, 0), Vector3(0, DECK, 0), Vector3(0, 0, sg), GRAY_LOW)
		k.face("of_wall", Vector3(sg * w * 0.5, 0, -d * 0.5), Vector3(0, 0, d), Vector3(0, DECK, 0), Vector3(sg, 0, 0), GRAY_LOW)
	k.box(Vector3(0, DECK * 0.5, 0), Vector3(w, DECK, d))
