# The funfair's stands (funfair_pieces.gd): food stalls, prize booths, the ticket kiosk, the bell and hammer game, the staff's wagon, the gate.
extends RefCounted

const Pen = preload("res://scripts/funfair_pen.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")

# stalls: [name, sign, line under it, color set, is it a prize booth, what the counter says]
const STALLS := [["Food: hell dogs", "HELL DOGS", "MOSTLY DOG", 0, false, "$6"], ["Food: deviled eggs", "DEVILED EGGS", "LAID IN ANGER", 1, false, "$66"], ["Food: burnt corn", "BURNT CORN", "ON PURPOSE", 3, false, "$6"],
	["Food: sin on a stick", "SIN ON A STICK", "STICK NOT INCLUDED", 2, false, "$666"], ["Prizes: so close", "SO CLOSE", "THREE THROWS $6", 0, true, "NO REFUNDS"], ["Prizes: everyone loses", "EVERYONE LOSES", "SIX THROWS $5", 1, true, "NO REFUNDS"],
	["Prizes: one more try", "ONE MORE TRY", "YOU ALMOST HAD IT", 2, true, "NO REFUNDS"]]
const COUNTER := 1.02     # heights to stand things on
const SHELF := [1.12, 1.76]
const BENCH := 0.92
const KIOSKS := ["Tickets: open", "Tickets: back in 5 minutes"]
const WAGONS := ["Red wagon", "Plum wagon", "Teal wagon"]
const GATES := ["No Refunds"]
const STRIKER_FOOT := 0.42       # the puck at rest, and the bell's height
const STRIKER_BELL := 4.55
const WHITE := Color(0.96, 0.94, 0.88)


# ---------------------------------------------------------------- a stall: front +z, 3.6 wide; the lane behind its counter is for demons

static func stall(k: Pen, look: int) -> void:
	var t: Array = STALLS[look]
	var c: Array = Pen.SETS[t[3]]
	var prize: bool = t[4]
	var hx := 1.68
	for x: float in [-hx, hx]:
		k.post(Vector3(x, 0, 1.12), 2.74, 0.12, c[0], c[2])
		k.post(Vector3(x, 0, -1.18), 2.74, 0.12, c[0], c[2])
	# counter: upright boards, a diamond on every second one, a varnished top
	k.planks(Vector3(0, 0, 1.10), Vector3.RIGHT, Vector3.BACK, -hx + 0.06, hx - 0.06, 0.0, COUNTER - 0.05, [c[0], c[1]], 0.27, 0.036)
	for i in 5:
		k.plate(PackedVector2Array([Vector2(0, 0.15), Vector2(0.10, 0), Vector2(0, -0.15), Vector2(-0.10, 0)]), 0.012, Transform3D(Basis(), Vector3(-1.2 + 0.6 * i, 0.30, 1.126)), c[2], S.GLOSS)
	k.board(Vector3(0, COUNTER - 0.025, 1.02), Vector3(hx * 2.0 - 0.10, 0.05, 0.50), Basis(), Color(0.50, 0.28, 0.15), S.VARNISH, 0.010)
	k.board(Vector3(0, COUNTER - 0.11, 0.90), Vector3(hx * 2.0 - 0.14, 0.12, 0.06), Basis(), Pen.PINE.darkened(0.2), S.WOOD, 0.004)
	k.box(Vector3(0, COUNTER - 0.05, 1.02), Vector3(hx * 2.0 - 0.10, 0.10, 0.50))
	k.plate(PackedVector2Array([Vector2(-0.62, -0.13), Vector2(0.62, -0.13), Vector2(0.62, 0.13), Vector2(-0.62, 0.13)]), 0.018, Transform3D(Basis(), Vector3(0, 0.66, 1.135)), Pen.INK, S.GLOSS)
	k.words(t[5], Pen.flat(Transform3D(Basis(), Vector3(0, 0.585, 1.146))), 0.15, Pen.GOLD, {"weight": 0.22, "gap": 0.26, "fit": 1.1})
	# the sides: low boards, and behind the counter a gap only a demon gets through (0.56 m)
	for sx: float in [-1.0, 1.0]:
		k.planks(Vector3(sx * hx, 0, 0), Vector3.BACK, Vector3(sx, 0, 0), -1.12, 0.14, 0.0, 1.04, [c[1], c[0]], 0.26, 0.034)
		k.board(Vector3(sx * hx, 1.06, -0.49), Vector3(0.10, 0.045, 1.34), Basis(), c[2], S.PAINT, 0.006)
		k.board(Vector3(sx * hx, 0.54, 0.155), Vector3(1.08, 0.05, 0.10), Basis(Vector3.BACK, PI * 0.5), Pen.INK, S.PAINT, 0.004)
	# the back, painted plain so that what stands before it shows
	var wall: Color = (c[0] as Color).lerp(Pen.INK, 0.35)
	k.planks(Vector3(0, 0, -1.18), Vector3.RIGHT, Vector3.BACK, -hx + 0.06, hx - 0.06, 0.0, 2.70, [wall, wall.lightened(0.05)], 0.30, 0.034)
	k.planks(Vector3(0, 0, -1.215), Vector3.RIGHT, Vector3.FORWARD, -hx + 0.06, hx - 0.06, 0.0, 2.70, [c[0], c[1]], 0.30, 0.030, false)
	if prize:
		for y: float in SHELF:
			k.board(Vector3(0, y - 0.018, -0.97), Vector3(hx * 2.0 - 0.16, 0.036, 0.38), Basis(), Pen.PINE, S.WOOD, 0.006)
			k.board(Vector3(0, y - 0.03, -0.775), Vector3(hx * 2.0 - 0.16, 0.075, 0.018), Basis(), c[2], S.GLOSS, 0.004)
			k.box(Vector3(0, y - 0.018, -0.97), Vector3(hx * 2.0 - 0.16, 0.036, 0.38))
			for x: float in [-1.1, 0.0, 1.1]:
				k.tube([Vector3(x, y - 0.04, -0.82), Vector3(x, y - 0.24, -1.15)], 0.012, 6, Pen.IRON, S.METAL)
		# painted straight on the boards, flat as paint is: stars and moons, nothing that could be a prize
		for i in 7:
			var at_ := Transform3D(Basis(), Vector3(-1.32 + 0.44 * i, 2.36 + 0.10 * (i % 2), -1.158))
			k.plate(Pen.star(5 if i % 2 == 0 else 8, 0.15, 0.065, 0.2 * i), 0.004, at_, [c[2], c[1]][i % 2], S.GLOSS)
	else:
		# a bench along the back with a hotplate let into it under a hood; the prices on two slates
		k.board(Vector3(0, BENCH - 0.025, -0.90), Vector3(hx * 2.0 - 0.14, 0.05, 0.52), Basis(), Pen.PINE.darkened(0.1), S.WOOD, 0.007)
		k.planks(Vector3(0, 0, -0.70), Vector3.RIGHT, Vector3.BACK, -hx + 0.08, hx - 0.08, 0.0, BENCH - 0.05, [c[1], c[0]], 0.27, 0.03, false)
		k.box(Vector3(0, BENCH * 0.5, -0.92), Vector3(hx * 2.0 - 0.14, BENCH, 0.48))
		k.board(Vector3(-1.02, BENCH + 0.004, -0.90), Vector3(0.80, 0.022, 0.42), Basis(), Pen.INK, S.METAL, 0.006)
		for i in 2:
			for r: float in [0.055, 0.095, 0.135]:
				k.ring(Vector3(-1.21 + 0.38 * i, BENCH + 0.018, -0.90), Basis(), r, 0.009, 20, 5, Pen.a(Color(1.0, 0.36, 0.12), 0.9), S.GLOW)
		k.lathe(Vector3(-1.02, 1.86, -0.93), [[0.0, 0.36], [0.17, 0.36], [0.56, 0.06], [0.56, 0.0], [0.60, 0.0], [0.60, 0.07], [0.20, 0.42], [0.13, 0.48], [0.13, 0.86], [0.0, 0.86]], 4, Color(0.62, 0.58, 0.55), S.METAL, Basis(Vector3.UP, PI * 0.25) * Basis.from_scale(Vector3(1, 1, 0.62)))
		k.box(Vector3(-1.02, 2.0, -0.93), Vector3(0.80, 0.30, 0.46))
		for e: Array in [[0.05, ["SMALL $6", "LARGE $6"]], [0.98, ["SEE IT $1", "EAT IT $66"]]]:
			var f := Transform3D(Basis(Vector3.BACK, 0.02), Vector3(e[0], 1.78, -1.14))
			k.board(f.origin, Vector3(0.80, 0.62, 0.030), f.basis, Pen.INK, S.ROUGH, 0.004)
			for b: Array in [[Vector3(0, 0.32, 0), Vector3(0.88, 0.05, 0.045)], [Vector3(0, -0.32, 0), Vector3(0.88, 0.05, 0.045)], [Vector3(-0.42, 0, 0), Vector3(0.05, 0.62, 0.045)], [Vector3(0.42, 0, 0), Vector3(0.05, 0.62, 0.045)]]:
				k.board(f * (b[0] as Vector3), b[1], f.basis, c[2], S.PAINT, 0.005)
			for i in 2:
				k.words(e[1][i], Pen.flat(f * Transform3D(Basis(), Vector3(0, 0.07 - 0.21 * i, 0.017))), 0.115, WHITE, {"weight": 0.17, "gap": 0.26, "bounce": 0.6, "fit": 0.68})
	k.canopy(Pen.rect(1.95, 1.52), 2.70, 3.72, 7, c, 0.32, 0.97, 7)
	k.finial(Vector3(0, 3.74, 0), 0.95, Pen.GOLD, c[0])
	k.sign(Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, 2.98, 1.60)), 3.1, 0.66, t[1], Pen.INK if t[3] != 3 else Pen.CRIMSON, Pen.GOLD, Pen.GOLD, true, t[2])


# ---------------------------------------------------------------- the ticket kiosk: eight sides, its window to +z, its door behind

const KA := 1.20         # its apothem

static func kiosk(k: Pen, look: int) -> void:
	var shut := look == 1
	var c: Array = Pen.SETS[3 if shut else 0]
	var w := 2.0 * KA * tan(PI / 8.0)
	for i in 8:
		var an := TAU * i / 8.0
		var out := Vector3(sin(an), 0, cos(an))
		var al := Vector3(cos(an), 0, -sin(an))
		var o := out * KA
		var hw := w * 0.5
		var cor := (o + al * hw)
		k.post(cor * 0.985, 2.70, 0.085, c[2] if i % 2 == 0 else c[0], Pen.INK)
		if i == 4 and not shut:   # the way in: open, with a painted lintel
			k.planks(o, al, out, -hw + 0.04, hw - 0.04, 2.08, 2.68, [c[1], c[0]], 0.23, 0.036)
			continue
		var b := Basis(al, out, al.cross(out))
		if i == 0:   # the window, 0.66 x 0.80 over a sill
			k.planks(o, al, out, -hw + 0.04, hw - 0.04, 0.0, 1.02, [c[0], c[1]], 0.23, 0.036)
			k.planks(o, al, out, -hw + 0.04, hw - 0.04, 1.86, 2.68, [c[0], c[1]], 0.23, 0.036)
			k.board(o + Vector3.UP * 1.045 + out * 0.09, Vector3(w - 0.02, 0.045, 0.34), Basis(al, Vector3.UP, al.cross(Vector3.UP)), Color(0.50, 0.28, 0.15), S.VARNISH, 0.008)
			k.box(o + Vector3.UP * 1.045 + out * 0.09, Vector3(w - 0.02, 0.05, 0.34), Basis(al, Vector3.UP, al.cross(Vector3.UP)))
			for sx: float in [-1.0, 1.0]:
				k.board(o + al * sx * (hw - 0.085) + Vector3.UP * 1.46, Vector3(0.80, 0.04, 0.075), Basis(Vector3.UP, out, Vector3.UP.cross(out)), c[2], S.PAINT, 0.004)
				k.box(o + al * sx * (hw - 0.07) + Vector3.UP * 1.46, Vector3(0.10, 0.80, 0.09), Basis(al, Vector3.UP, al.cross(Vector3.UP)))
			if shut:
				for r in 11:   # its shutter, down, and the board on it
					k.board(o + Vector3.UP * (1.105 + r * 0.073) + out * 0.004, Vector3(w - 0.20, 0.020, 0.076), Basis(al, 0.22) * b, Color(0.52, 0.50, 0.50).darkened(0.12 * Pen.h(r, 5)), S.METAL, 0.003)
				k.box(o + Vector3.UP * 1.46, Vector3(w, 0.86, 0.07), Basis(al, Vector3.UP, al.cross(Vector3.UP)))
				var f := Transform3D(Basis(Vector3.BACK, 0.05), o + Vector3.UP * 1.44 + out * 0.055)
				k.board(f.origin, Vector3(0.74, 0.44, 0.026), f.basis, WHITE, S.PAINT, 0.005)
				k.words("BACK IN", Pen.flat(f * Transform3D(Basis(), Vector3(0, 0.03, 0.0145))), 0.115, Pen.CRIMSON, {"weight": 0.22, "gap": 0.24, "bounce": 0.3, "fit": 0.62})
				k.words("5 MINUTES", Pen.flat(f * Transform3D(Basis(), Vector3(0, -0.145, 0.0145))), 0.115, Pen.INK, {"weight": 0.22, "gap": 0.24, "bounce": 0.3, "fit": 0.62})
				for sx: float in [-1.0, 1.0]:
					k.tube([f * Vector3(sx * 0.30, 0.21, 0.004), o + Vector3.UP * 1.90 + out * 0.05], 0.006, 5, Pen.HEMP, S.ROPE, 0)
			continue
		k.planks(o, al, out, -hw + 0.04, hw - 0.04, 0.0, 2.68, [c[0], c[1]] if i != 4 else [c[0].darkened(0.15)], 0.23, 0.036)
		if i == 4:   # shut: a door with a bar across it
			k.board(o + Vector3.UP * 1.30 + out * 0.045, Vector3(w - 0.12, 0.05, 0.14), b, Pen.IRON, S.METAL, 0.006)
			k.egg(o + al * 0.30 + Vector3.UP * 1.02 + out * 0.055, Vector3(0.04, 0.04, 0.04), 6, 9, Pen.GOLD, S.METAL)
		else:        # a framed star on each other side
			k.plate(Pen.star(4, 0.30, 0.12), 0.020, Transform3D(Basis(al, Vector3.UP, out), o + Vector3.UP * 1.80 + out * 0.030), c[2], S.GLOSS)
			k.plate(Pen.star(4, 0.16, 0.06), 0.030, Transform3D(Basis(al, Vector3.UP, out), o + Vector3.UP * 1.80 + out * 0.032), c[0], S.GLOSS)
		k.board(o + Vector3.UP * 1.04 + out * 0.03, Vector3(w - 0.06, 0.035, 0.07), b, c[2], S.PAINT, 0.005)
	var rim := []
	for q: Vector2 in Pen.ngon(8, KA + 0.20):
		rim.append(Vector3(q.x, 2.76, q.y))
	k.canopy(Pen.ngon(8, KA + 0.18), 2.72, 3.95, 2, c, 0.26, 0.96, 8)
	k.bulbs(rim, 0.20, Vector3.UP, 0.030, true, true)
	k.finial(Vector3(0, 3.97, 0), 1.05, Pen.GOLD, c[0] if not shut else Pen.CRIMSON)
	k.sign(Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, 2.42, KA + 0.30)), 1.60, 0.46, "TICKETS", Pen.INK, Pen.GOLD, Pen.GOLD, not shut)


# ---------------------------------------------------------------- bell and hammer: front +z

const MARKS := [["DUST", 0.10], ["SINNER", 0.27], ["IMP", 0.45], ["BRUTE", 0.63], ["SO CLOSE", 0.82]]

static func striker(k: Pen, look: int) -> void:
	var c: Array = Pen.SETS[look]
	# a low floor, the tower on it, the block one strikes
	for i in 6:
		k.board(Vector3(-0.625 + 0.25 * i, 0.075, 0.0), Vector3(1.86, 0.15, 0.245), Basis(Vector3.UP, PI * 0.5), c[i % 2], S.PAINT, 0.008)
	k.box(Vector3(0, 0.075, 0), Vector3(1.5, 0.15, 1.86))
	var high := STRIKER_BELL + 0.10
	var o := PackedVector2Array([Vector2(-0.44, 0.15), Vector2(0.44, 0.15), Vector2(0.33, high - 0.30), Vector2(0.20, high), Vector2(-0.20, high), Vector2(-0.33, high - 0.30)])
	k.plate(o, 0.12, Transform3D(Basis(), Vector3(0, 0, -0.55)), c[0], S.PAINT)
	k.hull([Vector3(-0.44, 0.15, -0.49), Vector3(0.44, 0.15, -0.49), Vector3(0.24, high, -0.49), Vector3(-0.24, high, -0.49), Vector3(-0.44, 0.15, -0.61), Vector3(0.44, 0.15, -0.61), Vector3(0.24, high, -0.61), Vector3(-0.24, high, -0.61)])
	for sx: float in [-1.0, 1.0]:   # stays behind
		k.board(Vector3(sx * 0.33, 1.15, -0.76), Vector3(2.15, 0.07, 0.07), Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, 0.17), Pen.PINE.darkened(0.15), S.WOOD, 0.005)
	var up := func(t: float) -> float: return lerpf(STRIKER_FOOT, STRIKER_BELL, t)
	var tones := [Color(0.32, 0.62, 0.50), Color(0.86, 0.80, 0.34), Pen.MARIGOLD, Color(0.90, 0.36, 0.16), c[1]]
	for i in 5:   # painted bands, hotter and hotter
		var y0: float = up.call(i / 5.0) + 0.02
		var y1: float = up.call((i + 1) / 5.0) - 0.02
		var wide := func(y: float) -> float: return lerpf(0.44, 0.33, (y - 0.15) / (high - 0.45)) - 0.055
		k.plate(PackedVector2Array([Vector2(-wide.call(y0), y0), Vector2(wide.call(y0), y0), Vector2(wide.call(y1), y1), Vector2(-wide.call(y1), y1)]), 0.010, Transform3D(Basis(), Vector3(0, 0, -0.487)), tones[i], S.GLOSS)
		k.words(MARKS[i][0], Pen.flat(Transform3D(Basis(), Vector3(0, up.call(MARKS[i][1] + 0.045), -0.481))), 0.15, Pen.INK, {"weight": 0.22, "gap": 0.24, "bounce": 0.4, "fit": wide.call(y1) * 1.72})
	for x: float in [-0.055, 0.055]:   # the rails the puck runs between
		k.tube([Vector3(x, STRIKER_FOOT - 0.12, -0.455), Vector3(x, STRIKER_BELL - 0.12, -0.455)], 0.012, 6, Color(0.80, 0.78, 0.74), S.METAL)
	k.lathe(Vector3(0, 0.15, 0.42), [[0.0, 0.0], [0.33, 0.0], [0.33, 0.07], [0.27, 0.10], [0.25, 0.30], [0.29, 0.33], [0.29, 0.40], [0.26, 0.43, Pen.INK], [0.0, 0.445, Pen.INK]], 24, c[2], S.PAINT)
	k.cyl(Vector3(0, 0.37, 0.42), 0.30, 0.44)
	k.board(Vector3(0, 0.185, -0.12), Vector3(0.16, 0.07, 0.86), Basis(), Pen.IRON, S.METAL, 0.008)
	# the bell under its little roof of horns
	var bell := Vector3(0, STRIKER_BELL + 0.22, -0.42)
	k.lathe(bell, [[0.20, -0.10], [0.205, -0.08], [0.165, -0.02], [0.135, 0.09], [0.075, 0.16], [0.0, 0.18]], 22, Pen.GOLD, S.METAL)
	k.lathe(bell, [[0.0, 0.14], [0.12, 0.08], [0.15, -0.02], [0.185, -0.08], [0.20, -0.10]], 22, Pen.GOLD.darkened(0.35), S.METAL)
	k.tube([bell + Vector3(0, 0.17, 0), bell + Vector3(0, 0.27, 0), bell + Vector3(0, 0.27, -0.14)], 0.018, 7, Pen.IRON, S.METAL)
	k.board(Vector3(0, high + 0.20, -0.56), Vector3(0.42, 0.07, 0.10), Basis(Vector3.BACK, PI * 0.5), c[0], S.PAINT, 0.006)
	k.finial(Vector3(0, high + 0.42, -0.56), 1.0, Pen.GOLD, c[0])
	k.bulbs([Vector3(-0.415, 0.55, -0.49), Vector3(-0.315, high - 0.32, -0.49), Vector3(-0.19, high - 0.04, -0.49)], 0.26, Vector3.BACK, 0.028)
	k.bulbs([Vector3(0.415, 0.55, -0.49), Vector3(0.315, high - 0.32, -0.49), Vector3(0.19, high - 0.04, -0.49)], 0.26, Vector3.BACK, 0.028)


static func puck(k: Pen) -> void:
	k.lathe(Vector3.ZERO, [[0.0, -0.055], [0.085, -0.055], [0.10, -0.03], [0.10, 0.03], [0.085, 0.055], [0.0, 0.055]], 16, Pen.CRIMSON, S.GLOSS, Basis.from_scale(Vector3(1, 1, 0.45)))
	for sx: float in [-1.0, 1.0]:
		k.horn(Vector3(sx * 0.055, 0.045, 0), Vector3(sx, 0, 0), 0.10, 0.018, Pen.GOLD, 6)


# ---------------------------------------------------------------- the staff's wagon: 2.3 x 4.4 m, its door to +z, a crawl under it 0.72 high

static func wagon(k: Pen, look: int) -> void:
	var c: Array = Pen.SETS[look]
	var hx := 1.02
	var z0 := -2.05
	var z1 := 1.55
	var low := 0.80
	var eave := 2.55
	k.board(Vector3(0, low - 0.04, (z0 + z1) * 0.5), Vector3(z1 - z0 + 0.10, 0.10, hx * 2.0 + 0.10), Basis(Vector3.UP, PI * 0.5), c[2].darkened(0.1), S.PAINT, 0.010)
	for x: float in [-0.55, 0.55]:
		k.board(Vector3(x, low - 0.14, (z0 + z1) * 0.5), Vector3(z1 - z0, 0.10, 0.10), Basis(Vector3.UP, PI * 0.5), Pen.PINE.darkened(0.35), S.WOOD, 0.006)
	var ends := [[Vector3(0, 0, z1), Vector3.RIGHT, Vector3.BACK, hx], [Vector3(0, 0, z0), Vector3.RIGHT, Vector3.FORWARD, hx], [Vector3(hx, 0, (z0 + z1) * 0.5), Vector3.BACK, Vector3.RIGHT, (z1 - z0) * 0.5], [Vector3(-hx, 0, (z0 + z1) * 0.5), Vector3.BACK, Vector3.LEFT, (z1 - z0) * 0.5]]
	for i in 4:
		var e: Array = ends[i]
		var b := Basis(e[1], e[2], (e[1] as Vector3).cross(e[2]))
		k.planks(e[0], e[1], e[2], -e[3], e[3], low + 0.01, eave, [c[0], c[0].darkened(0.10)], 0.20, 0.04, false)
		for y: float in [low + 0.07, 1.36, eave - 0.05]:
			k.board(e[0] + Vector3.UP * y + e[2] * 0.028, Vector3(e[3] * 2.0 + 0.06, 0.035, 0.075), b, c[2], S.PAINT, 0.006)
		for s: float in [-1.0, 1.0]:
			k.board(e[0] + e[1] * s * (e[3] - 0.02) + Vector3.UP * ((low + eave) * 0.5) + e[2] * 0.030, Vector3(eave - low, 0.036, 0.09), Basis(Vector3.UP, e[2], Vector3.UP.cross(e[2])), c[1], S.PAINT, 0.006)
		if i >= 1:   # windows with a lamp behind their curtains: two on each side, one behind
			for u: float in ([-0.92, 0.92] if i >= 2 else [0.0]):
				var m: Vector3 = e[0] + e[1] * u + Vector3.UP * 1.92 + e[2] * 0.03
				k.board(m, Vector3(0.52, 0.018, 0.68), b, Pen.a(Color(1.0, 0.66, 0.28), 1.0), S.GLOW, 0.001)
				for q: Array in [[0.0, 0.36, 0.66, 0.06, false], [0.0, -0.36, 0.72, 0.07, false], [-0.29, 0.0, 0.70, 0.06, true], [0.29, 0.0, 0.70, 0.06, true], [0.0, 0.0, 0.66, 0.028, true], [0.0, 0.06, 0.52, 0.028, false]]:
					var dir: Vector3 = Vector3.UP if q[4] else e[1]
					k.board(m + e[1] * float(q[0]) + Vector3.UP * float(q[1]) + e[2] * 0.018, Vector3(q[2], 0.034, q[3]), Basis(dir, e[2], dir.cross(e[2])), c[1], S.PAINT, 0.005)
				for s: float in [-1.0, 1.0]:   # shutters, open
					k.board(m + e[1] * s * 0.49 + e[2] * 0.012, Vector3(0.74, 0.030, 0.30), Basis(Vector3.UP, e[2], Vector3.UP.cross(e[2])), c[1], S.PAINT, 0.006)
					k.plate(PackedVector2Array([Vector2(0, 0.17), Vector2(0.07, 0), Vector2(0, -0.17), Vector2(-0.07, 0)]), 0.008, Transform3D(Basis(e[1], Vector3.UP, (e[1] as Vector3).cross(Vector3.UP)), m + e[1] * s * 0.49 + e[2] * 0.031), c[2], S.GLOSS)
	k.box(Vector3(0, (low - 0.09 + eave) * 0.5, (z0 + z1) * 0.5), Vector3(hx * 2.0 + 0.08, eave - low + 0.09, z1 - z0 + 0.08))
	# the door, shut; what it says; three steps up to it
	k.board(Vector3(0, 1.63, z1 + 0.030), Vector3(1.56, 0.04, 0.74), Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT), c[1], S.PAINT, 0.008)
	for y: float in [1.22, 1.98]:
		k.board(Vector3(0, y, z1 + 0.052), Vector3(0.52, 0.020, 0.52), Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), c[0], S.PAINT, 0.010)
	k.egg(Vector3(0.29, 1.58, z1 + 0.085), Vector3(0.035, 0.035, 0.035), 6, 9, Pen.GOLD, S.METAL)
	k.board(Vector3(0, 2.02, z1 + 0.070), Vector3(0.60, 0.012, 0.30), Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), WHITE, S.GLOSS, 0.003)
	k.words("STAFF", Pen.flat(Transform3D(Basis(), Vector3(0, 2.035, z1 + 0.077))), 0.10, Pen.CRIMSON, {"weight": 0.22, "gap": 0.24, "fit": 0.5})
	k.words("ONLY", Pen.flat(Transform3D(Basis(), Vector3(0, 1.905, z1 + 0.077))), 0.10, Pen.INK, {"weight": 0.22, "gap": 0.24, "fit": 0.5})
	for i in 3:
		var y := low * (i + 1) / 3.4
		var z := z1 + 0.66 - 0.23 * i
		k.board(Vector3(0, y - 0.02, z), Vector3(0.80, 0.04, 0.25), Basis(), Pen.PINE.darkened(0.1 * Pen.h(i, 2)), S.WOOD, 0.006)
		k.board(Vector3(0, y * 0.5 - 0.02, z + 0.10), Vector3(0.74, y - 0.045, 0.022), Basis(), c[i % 2], S.PAINT, 0.004)
		k.box(Vector3(0, y * 0.5, z), Vector3(0.80, y, 0.25))
	# four wheels, bigger behind, on their axles
	for e: Array in [[z1 - 0.55, 0.42], [z0 + 0.62, 0.50]]:
		k.tube([Vector3(-hx - 0.02, e[1], e[0]), Vector3(hx + 0.02, e[1], e[0])], 0.040, 8, Pen.IRON, S.METAL)
		k.board(Vector3(0, (low - 0.19 + e[1]) * 0.5 + 0.02, e[0]), Vector3(1.196, low - 0.19 - e[1] + 0.06, 0.12), Basis(), Pen.PINE.darkened(0.3), S.WOOD, 0.006)   # (2 mm behind the long beams' faces)
		for sx: float in [-1.0, 1.0]:
			var m := Vector3(sx * (hx + 0.015), e[1], e[0])
			var b := Pen.basis_y(Vector3.RIGHT)
			var pts := []
			for i in 24:
				var an := TAU * i / 24.0
				pts.append(m + Vector3(0, cos(an), sin(an)) * (e[1] - 0.045))
			k.tube(pts, 0.040, 8, c[1], S.PAINT, 0, true, Vector3.RIGHT)
			k.ring(m, b, e[1] - 0.010, 0.012, 28, 5, Pen.IRON, S.METAL)
			for i in 10:
				var d := Vector3(0, cos(TAU * i / 10.0), sin(TAU * i / 10.0))
				k.tube([m + d * 0.06, m + d * (float(e[1]) - 0.06)], 0.017, 6, c[2], S.PAINT, 0)
			k.lathe(m + Vector3(-0.06, 0, 0), [[0.0, 0.0], [0.075, 0.0], [0.085, 0.03], [0.085, 0.10], [0.05, 0.14], [0.0, 0.15]], 12, c[0], S.PAINT, Pen.basis_y(Vector3.RIGHT) if sx > 0 else Pen.basis_y(Vector3.RIGHT))
			k.box(m, Vector3(0.12, float(e[1]) * 2.0, float(e[1]) * 1.5))
			k.box(m, Vector3(0.12, float(e[1]) * 1.4, float(e[1]) * 1.95))
	# the roof, round like a barrel, tarred, its edge scalloped in gold; a stovepipe
	var arc := func(u: float, more: float) -> Vector2: return Vector2(sin(u) * (1.52 + more), eave - 0.98 + cos(u) * (1.52 + more))   # (u: -0.83..0.83)
	var over := 0.24
	for up_: float in [1.0, -1.0]:
		k.sheet(12, 6, func(i: int, j: int) -> Array:
			var u := -0.86 + 1.72 * i / 12.0
			var q: Vector2 = arc.call(u, 0.05 if up_ > 0 else 0.0)
			return [Vector3(q.x, q.y, lerpf(z0 - over, z1 + over + 0.28, j / 6.0)), Pen.a(c[0].lerp(Pen.INK, 0.62) if up_ > 0 else Pen.PINE, 1.0), Vector2(lerpf(0.0, 4.4, j / 6.0), u * 1.5)], Vector3(0, up_, 0), S.PAINT if up_ > 0 else S.WOOD)
	for z: float in [z0 - over, z1 + over + 0.28]:
		var pts := []
		for i in 15:
			var q: Vector2 = arc.call(-0.86 + 1.72 * i / 14.0, 0.025)
			pts.append(Vector3(q.x, q.y, z))
		k.tube(pts, 0.034, 8, c[2], S.PAINT)
		var o := PackedVector2Array()
		for i in 13:
			o.append(arc.call(-0.74 + 1.48 * i / 12.0, -0.02))
		for i in 13:
			o.append(Vector2(1.02 - 2.04 * i / 12.0, eave - 0.10 + (0.05 if i % 2 == 0 else 0.0)))
		if z < 0.0:
			k.plate(o, 0.03, Transform3D(Basis(), Vector3(0, 0, z0 - 0.02)), c[1], S.PAINT)
		else:
			k.plate(o, 0.03, Transform3D(Basis(), Vector3(0, 0, z1 + 0.02)), c[1], S.PAINT)
			k.plate(Pen.star(8, 0.20, 0.10), 0.02, Transform3D(Basis(), Vector3(0, eave + 0.22, z1 + 0.045)), c[2], S.GLOSS)
	for sx: float in [-1.0, 1.0]:
		var q: Vector2 = arc.call(0.86 * sx, 0.025)
		k.tube([Vector3(q.x, q.y, z0 - over), Vector3(q.x, q.y, z1 + over + 0.28)], 0.034, 8, c[2], S.PAINT)
	for i in 4:
		var pts := []
		for u: float in [-0.86 + 0.43 * i, -0.43 + 0.43 * i]:
			for more: float in [0.05, -0.05]:
				var q: Vector2 = arc.call(u, more)
				pts.append_array([Vector3(q.x, q.y, z0 - over), Vector3(q.x, q.y, z1 + over + 0.28)])
		k.hull(pts)
	k.lathe(Vector3(0.45, eave + 0.40, z0 + 0.6), [[0.09, 0.0], [0.09, 0.62], [0.13, 0.63], [0.13, 0.66], [0.0, 0.66]], 12, Pen.IRON, S.METAL)
	k.lathe(Vector3(0.45, eave + 1.10, z0 + 0.6), [[0.20, 0.0], [0.19, 0.02], [0.0, 0.14]], 12, Pen.IRON, S.METAL)
	k.lathe(Vector3(0.45, eave + 1.10, z0 + 0.6), [[0.0, 0.10], [0.18, 0.005], [0.20, 0.0]], 12, Pen.IRON.darkened(0.3), S.METAL)
	k.cyl(Vector3(0.45, eave + 0.80, z0 + 0.6), 0.11, 0.90)


# ---------------------------------------------------------------- the gate: two towers, NO REFUNDS over it on both sides, shut

static func gate(k: Pen) -> void:
	var c: Array = Pen.SETS[0]
	for sx: float in [-1.0, 1.0]:
		var o := Vector3(sx * 3.75, 0, 0)
		k.board(o + Vector3(0, 0.14, 0), Vector3(1.42, 0.28, 1.42), Basis(), Pen.INK, S.PAINT, 0.02)
		k.box(o + Vector3(0, 0.14, 0), Vector3(1.42, 0.28, 1.42))
		for e: Array in [[Vector3.RIGHT, Vector3.BACK], [Vector3.RIGHT, Vector3.FORWARD], [Vector3.BACK, Vector3.RIGHT], [Vector3.BACK, Vector3.LEFT]]:
			var al: Vector3 = e[0]
			var out: Vector3 = e[1]
			k.planks(o + out * 0.55, al, out, -0.54, 0.54, 0.28, 3.95, [c[0], c[1]], 0.27, 0.04, false)
			for y: float in [0.33, 1.45, 3.90]:
				k.board(o + out * 0.585 + Vector3.UP * y, Vector3(1.20, 0.045, 0.09), Basis(al, out, al.cross(out)), c[2], S.PAINT, 0.007)
			for s: float in [-1.0, 1.0]:
				k.board(o + out * 0.578 + al * s * 0.55 + Vector3.UP * 2.1, Vector3(3.6, 0.04, 0.09), Basis(Vector3.UP, out, Vector3.UP.cross(out)), Pen.INK, S.PAINT, 0.007)
			if absf(out.z) > 0.5:   # a framed star, and under it a word to the guests
				var f := Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), o + out * 0.585)
				k.plate(Pen.star(8, 0.42, 0.20), 0.03, f * Transform3D(Basis(), Vector3(0, 3.05, 0.012)), c[2], S.GLOSS)
				k.plate(Pen.star(8, 0.24, 0.11, PI / 8.0), 0.05, f * Transform3D(Basis(), Vector3(0, 3.05, 0.012)), c[0], S.GLOSS)
				k.board(f * Vector3(0, 2.05, 0.012), Vector3(0.94, 0.62, 0.03), f.basis, Pen.INK, S.GLOSS, 0.006)
				var say: Array = ["MIND", "THE GAP"] if sx * out.z < 0.0 else ["SMILE", "IT IS FREE"]
				k.words(say[0], Pen.flat(f * Transform3D(Basis(), Vector3(0, 2.09, 0.0285))), 0.17, Pen.GOLD, {"weight": 0.21, "gap": 0.25, "bounce": 0.3, "fit": 0.78})
				k.words(say[1], Pen.flat(f * Transform3D(Basis(), Vector3(0, 1.84, 0.0285))), 0.13, WHITE, {"weight": 0.2, "gap": 0.25, "bounce": 0.3, "fit": 0.78})
		k.box(o + Vector3(0, 2.1, 0), Vector3(1.17, 3.7, 1.17))
		k.canopy([Vector2(sx * 3.75 - 0.72, 0.72), Vector2(sx * 3.75 + 0.72, 0.72), Vector2(sx * 3.75 + 0.72, -0.72), Vector2(sx * 3.75 - 0.72, -0.72)], 4.02, 5.35, 4, c, 0.24, 0.95, 8)
		k.finial(o + Vector3(0, 5.36, 0), 1.25, Pen.GOLD, c[0])
	# the arch between them
	var R := 5.2
	var mid := Vector3(0, 4.55 - R, 0)      # (the foot of the letters runs 4.55 up in its middle)
	var place := func(u: float, r: float, z: float) -> Vector3: return mid + Vector3(sin(u / R) * r, cos(u / R) * r, z)
	var half := 3.45
	var o := PackedVector2Array()
	for i in 21:
		var q: Vector3 = place.call(-half + half * 2.0 * i / 20.0, R + 1.10, 0)
		o.append(Vector2(q.x, q.y))
	for i in 21:
		var q: Vector3 = place.call(half - half * 2.0 * i / 20.0, R - 0.22, 0)
		o.append(Vector2(q.x, q.y))
	k.plate(o, 0.16, Transform3D(), Pen.INK, S.GLOSS)
	for i in 6:
		var pts := []
		for u: float in [-half + half * i / 3.0, -half + half * (i + 1) / 3.0]:
			for r: float in [R - 0.22, R + 1.10]:
				pts.append_array([place.call(u, r, 0.08), place.call(u, r, -0.08)])
		k.hull(pts)
	for z: float in [1.0, -1.0]:
		for r: float in [R + 1.06, R - 0.18]:
			var line := []
			for i in 25:
				line.append(place.call(-half + 0.02 + (half * 2.0 - 0.04) * i / 24.0, r, z * 0.085))
			k.tube(line, 0.036, 7, c[2], S.METAL)
			k.bulbs(line.map(func(p: Vector3) -> Vector3: return p + Vector3(0, -0.10 if r > R else 0.09, 0)), 0.24, Vector3(0, 0, z), 0.036)
		# NO REFUNDS: raised letters with a row of bulbs down the middle of every stroke would be lost; the letters glow themselves
		var on := func(u: float, v: float, w: float) -> Array:
			return [place.call(u * z, R + v, z * (0.082 + w)), Vector3(0, 0, z)]
		k.words("NO REFUNDS", on, 0.72, Pen.a(Pen.BULB, 1.0), {"weight": 0.20, "gap": 0.26, "sub": S.GLOW, "raise": 0.045, "shadow": [Pen.CRIMSON, 0.035, -0.035], "fit": 5.7})
	k.finial(Vector3(0, 4.55 + 1.12, 0), 1.7, Pen.GOLD, c[0])
	# the gate itself, shut: two leaves of iron, a spike on every bar, a bar of wood across
	for sx: float in [-1.0, 1.0]:
		for i in 13:
			var x := sx * (0.10 + 3.0 * i / 12.0)
			var top := 2.35 + 0.65 * pow(i / 12.0, 1.6)
			k.tube([Vector3(x, 0.06, 0), Vector3(x, top, 0)], 0.017 if i % 12 else 0.030, 6, Pen.IRON, S.METAL, 0)
			k.lathe(Vector3(x, top, 0), [[0.017, 0.0], [0.040, 0.03], [0.036, 0.06], [0.0, 0.20]], 7, Pen.GOLD, S.METAL)
		for y: float in [0.14, 1.20, 2.20]:
			k.board(Vector3(sx * 1.60, y, 0), Vector3(3.06, 0.05, 0.030), Basis(), Pen.IRON, S.METAL, 0.006)
		k.ring(Vector3(sx * 1.60, 1.70, 0), Pen.basis_y(Vector3.BACK), 0.36, 0.022, 26, 7, Pen.GOLD, S.METAL)
		for s: float in [-1.0, 1.0]:
			k.horn(Vector3(sx * 1.60 + s * 0.10, 1.62, 0), Vector3(s, 0, 0), 0.30, 0.045, c[0], 8)
	k.box(Vector3(0, 1.45, 0), Vector3(6.4, 2.90, 0.10))
	k.board(Vector3(0, 1.02, 0.075), Vector3(1.7, 0.16, 0.07), Basis(Vector3.BACK, 0.04), Pen.PINE, S.WOOD, 0.010)
	k.board(Vector3(0, 1.02, -0.075), Vector3(1.7, 0.16, 0.07), Basis(Vector3.BACK, -0.04), Pen.PINE, S.WOOD, 0.010)
