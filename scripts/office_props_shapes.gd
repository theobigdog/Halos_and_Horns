# The shapes of the office things you can be (office_props.gd). A file of its own, read when the first of them is built and not before the
# menu: the pen, the signs' letters and the shaders behind it come along with it (Dec 27).
extends RefCounted

const Pen = preload("res://scripts/office_pen.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")

const LID_HINGE := Vector3(0, 0.318, -0.2)

const ORANGE := Color(0.86, 0.385, 0.115, 1.0)
const STEEL := Color(0.62, 0.63, 0.625, 1.0)
const DARK := Color(0.115, 0.115, 0.12, 1.0)
const CLOTH := Color(0.20, 0.265, 0.29, 1.0)
const CREAM := Color(0.85, 0.82, 0.73, 1.0)
const CARD := Color(0.70, 0.545, 0.37, 1.0)
const PAPER := Color(0.93, 0.915, 0.86, 1.0)
const INK := Color(0.15, 0.15, 0.17, 1.0)


# [[part, mesh, its place], ...], where the body goes (on the ground, centered), size
static func build(id: String) -> Array:
	var parts := {"Body": Pen.new()}
	var at := {"Body": Vector3.ZERO}
	match id:
		"waiting_chair": _waiting_chair(parts["Body"])
		"office_chair":
			parts["Seat"] = Pen.new()
			_office_chair(parts["Body"], parts["Seat"])
		"file_box":
			parts["Lid"] = Pen.new()
			at["Lid"] = LID_HINGE
			_file_box(parts["Body"], parts["Lid"])
		"water_cooler":
			_water_cooler(parts["Body"])
			for i in 4:
				parts["Bubble%d" % i] = Pen.new()
				var r := 0.013 + 0.005 * Pen.h(i, 3)
				(parts["Bubble%d" % i] as Pen).egg(Vector3.ZERO, Vector3(r, r, r * 0.5), 5, 8, Color(0.87, 0.95, 1.0, 1.0), S.GLOSS)
		"office_plant":
			parts["Leaves"] = Pen.new()
			at["Leaves"] = Vector3(0, 0.30, 0)
			_office_plant(parts["Body"], parts["Leaves"])
		"snack_machine", "snack_machine_empty":
			var ps: Dictionary = load("res://scripts/snack_machine.gd").parts(id == "snack_machine")
			for n: String in ps:
				parts[n] = ps[n][0]
				at[n] = ps[n][1]
	var out := []
	var box := AABB()
	for part: String in parts:
		var mesh: ArrayMesh = (parts[part] as Pen).mesh()
		out.append([part, mesh, at.get(part, Vector3.ZERO)])
		if part.begins_with("Bubble"):
			continue
		var b := mesh.get_aabb()
		b.position += at.get(part, Vector3.ZERO)
		box = b if part == "Body" else box.merge(b)
	var glass: ArrayMesh = (parts["Body"] as Pen).meshes()[1]   # (a snack machine's window: a mesh of its own, as it is looked through)
	if glass != null:
		out.append(["Pane", glass, Vector3.ZERO])
	return [out, Vector3(-box.get_center().x, -box.position.y, -box.get_center().z), box.size]


# ---------------------------------------------------------------- shapes (front +z)

# A point at t (0..1) of a smooth line through `pts`.
static func _through(pts: Array, t: float) -> Vector3:
	var f := clampf(t, 0.0, 1.0) * (pts.size() - 1)
	var i := mini(int(f), pts.size() - 2)
	return (pts[i] as Vector3).cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], f - i)


# One bent shell of orange plastic on two loops of steel tube, the seat rubbed pale where everybody sat.
static func _waiting_chair(k: Pen) -> void:
	# (half its width, height, depth) from the front lip over the seat and up the back
	var line := [Vector3(0.225, 0.392, 0.262), Vector3(0.24, 0.432, 0.225), Vector3(0.25, 0.428, 0.10), Vector3(0.245, 0.413, -0.04), Vector3(0.232, 0.425, -0.135),
			Vector3(0.218, 0.485, -0.192), Vector3(0.222, 0.60, -0.222), Vector3(0.23, 0.71, -0.25), Vector3(0.225, 0.805, -0.282)]
	var rows := 18
	var cols := 8
	var spot := func(i: int, u: float, under: float) -> Array:
		var f := float(i) / rows
		var t := lerpf(f, 0.5 - 0.5 * cos(PI * f), 0.55)
		var c := _through(line, t)
		var d := (_through(line, t + 0.02) - _through(line, t - 0.02))
		var n := Vector3(0, -d.z, d.y).normalized()                      # toward whoever sits
		var e := absf(2.0 * t - 1.0)
		var w := c.x * pow(maxf(1.0 - pow(e, 9.0), 0.0), 1.0 / 5.0)       # (its corners are round)
		var dish := 0.030 * u * u * smoothstep(0.05, 0.3, t) + 0.022 * pow(absf(u), 3.0) * smoothstep(0.55, 0.8, t)
		var p := Vector3(u * w, c.y, c.z) + n * (dish - under)
		var worn := (1.0 - u * u) * exp(-pow((t - 0.30) / 0.13, 2.0)) + 0.5 * (1.0 - u * u) * exp(-pow((t - 0.78) / 0.09, 2.0))
		return [p, ORANGE.lerp(Color(0.93, 0.56, 0.30, 1.0), 0.55 * worn) if under == 0.0 else ORANGE.darkened(0.18), Vector2(u * w, t * 0.85)]
	for under: float in [0.0, 0.007]:
		k.sheet(rows, cols, func(i: int, j: int) -> Array: return spot.call(i, 2.0 * j / cols - 1.0, under), Vector3(0, 1, 1) * (1.0 if under == 0.0 else -1.0), S.GLOSS)
	var rim := []
	for i in range(1, rows):
		rim.append((spot.call(i, 1.0, 0.0035)[0] as Vector3))
	for j in range(1, 4):
		rim.append(((spot.call(rows - 1, 1.0 - 0.5 * j, 0.0035)[0] as Vector3) + Vector3(0, 0.004, -0.001)))
	for i in range(rows - 1, 0, -1):
		rim.append((spot.call(i, -1.0, 0.0035)[0] as Vector3))
	for j in range(1, 4):
		rim.append(((spot.call(1, -1.0 + 0.5 * j, 0.0035)[0] as Vector3) + Vector3(0, -0.003, 0.004)))
	k.tube(rim, 0.0062, 5, ORANGE.lightened(0.06), S.GLOSS, 0, true)
	for sg: float in [-1.0, 1.0]:
		var pts := [Vector3(sg * 0.235, 0.012, 0.235), Vector3(sg * 0.205, 0.34, 0.185), Vector3(sg * 0.200, 0.378, 0.170), Vector3(sg * 0.197, 0.394, 0.135),
				Vector3(sg * 0.195, 0.392, -0.075), Vector3(sg * 0.197, 0.380, -0.115), Vector3(sg * 0.201, 0.345, -0.137), Vector3(sg * 0.235, 0.012, -0.262)]
		k.tube(pts, 0.0115, 8, STEEL, S.METAL)
		for z: float in [0.235, -0.262]:
			k.lathe(Vector3(sg * 0.235, 0, z), [[0.0, 0.0], [0.016, 0.0], [0.018, 0.006], [0.0165, 0.034], [0.0, 0.036]], 10, DARK, S.GLOSS)
	for z: float in [0.13, -0.075]:
		k.tube([Vector3(-0.196, 0.392, z), Vector3(0.196, 0.392, z)], 0.0095, 8, STEEL, S.METAL, 0)
	for sx: float in [-1.0, 1.0]:                                        # four screws through the seat
		for z: float in [0.13, -0.075]:
			var y := 0.4265 if z > 0.0 else 0.4185
			k.lathe(Vector3(sx * 0.11, y, z), [[0.011, 0.0], [0.009, 0.004], [0.0, 0.005]], 8, STEEL, S.METAL)


# A soft block: half sizes `s`, round by `e` (2 an egg, large a box), turned by b.
static func _puff(k: Pen, c: Vector3, s: Vector3, col: Color, b := Basis(), e := 4.0, lat := 10, lon := 24) -> void:
	var id := Vector2(S.ROUGH, k.num())
	var p := 2.0 / e
	var last := []
	for i in lat + 1:
		var th := PI * i / lat
		var row := []
		for j in lon + 1:
			var a := TAU * j / lon
			var d := Vector3(cos(a) * sin(th), -cos(th), sin(a) * sin(th))
			var q := Vector3(signf(d.x) * pow(absf(cos(a)), p) * pow(sin(th), p), signf(d.y) * pow(absf(d.y), p), signf(d.z) * pow(absf(sin(a)), p) * pow(sin(th), p)) if i > 0 and i < lat else Vector3(0, signf(d.y), 0)
			var n := Vector3(signf(q.x) * pow(absf(q.x), e - 1.0) / s.x, signf(q.y) * pow(absf(q.y), e - 1.0) / s.y, signf(q.z) * pow(absf(q.z), e - 1.0) / s.z)
			row.append(k.solid.add(k.at * (c + b * (q * s)), (k.at.basis * b * n).normalized(), col, Vector2(a * 0.25, th * 0.2), id))
		if i > 0:
			for j in lon:
				k.solid.quad(last[j], row[j], row[j + 1], last[j + 1])
		last = row


static func _office_chair(k: Pen, seat: Pen) -> void:
	for i in 5:                                                          # the star, its casters
		var b := Basis(Vector3.UP, TAU * i / 5.0 + 0.3)
		k.tube([b * Vector3(0.025, 0.125, 0), b * Vector3(0.15, 0.112, 0), b * Vector3(0.285, 0.082, 0)], [Vector2(0.026, 0.022), Vector2(0.022, 0.018), Vector2(0.015, 0.012)], 8, DARK, S.GLOSS, 3, false, b.z)
		var w := b * Vector3(0.275, 0.030, 0)
		var turn := Basis(Vector3.UP, 1.9 * i)
		k.tube([w + Vector3(0, 0.06, 0), w + Vector3(0, 0.032, 0)], 0.009, 6, STEEL, S.METAL)
		for sg: float in [-1.0, 1.0]:
			k.lathe(w + turn * Vector3(sg * 0.007, 0, 0), [[0.0, 0.0], [0.030, 0.0], [0.030, 0.012], [0.024, 0.017], [0.0, 0.017]], 14, DARK.lightened(0.05), S.GLOSS, turn * Basis(Vector3.BACK, -sg * PI * 0.5))
		k.egg(w + Vector3(0, 0.026, 0), Vector3(0.020, 0.014, 0.020), 5, 10, DARK, S.GLOSS)
	k.lathe(Vector3.ZERO, [[0.0, 0.09], [0.042, 0.09], [0.045, 0.135], [0.034, 0.16], [0.030, 0.29], [0.026, 0.30], [0.0, 0.30]], 16, DARK, S.GLOSS)
	k.tube([Vector3(0, 0.29, 0), Vector3(0, 0.43, 0)], 0.016, 12, STEEL, S.METAL, 0)
	# what turns
	seat.bar(Vector3(0, 0.436, -0.01), Vector3(0.18, 0.026, 0.24), DARK, S.GLOSS, 0.006)
	seat.tube([Vector3(0.06, 0.432, 0.04), Vector3(0.24, 0.425, 0.05)], 0.006, 6, STEEL, S.METAL)
	seat.egg(Vector3(0.25, 0.425, 0.05), Vector3(0.022, 0.011, 0.013), 6, 10, DARK, S.GLOSS)
	seat.bar(Vector3(0, 0.455, 0.01), Vector3(0.42, 0.018, 0.40), DARK, S.GLOSS, 0.008)
	_puff(seat, Vector3(0, 0.498, 0.012), Vector3(0.250, 0.046, 0.240), CLOTH, Basis(), 4.5)
	var lean := Basis(Vector3.RIGHT, -0.13)
	_puff(seat, Vector3(0, 0.835, -0.232), Vector3(0.215, 0.215, 0.040), CLOTH, lean, 4.5)
	seat.board(Vector3(0, 0.835, -0.275), Vector3(0.36, 0.36, 0.014), lean, DARK, S.GLOSS, 0.006)
	seat.tube([Vector3(0, 0.44, -0.10), Vector3(0, 0.448, -0.22), Vector3(0, 0.48, -0.268), Vector3(0, 0.56, -0.272), Vector3(0, 0.80, -0.288)],
			[Vector2(0.032, 0.008), Vector2(0.032, 0.008), Vector2(0.032, 0.008), Vector2(0.030, 0.008), Vector2(0.028, 0.008)], 8, STEEL, S.METAL, 3, false, Vector3.RIGHT)
	for sg: float in [-1.0, 1.0]:
		seat.tube([Vector3(sg * 0.16, 0.452, 0.02), Vector3(sg * 0.275, 0.462, 0.02), Vector3(sg * 0.292, 0.485, 0.02), Vector3(sg * 0.292, 0.665, 0.0)], 0.0105, 8, DARK, S.GLOSS)
		_puff(seat, Vector3(sg * 0.288, 0.678, 0.0), Vector3(0.030, 0.017, 0.130), DARK.lightened(0.04), Basis(), 3.5, 6, 14)


# A carton with a lid, a hand hole in each end, a label that says what is in it: more of the same.
static func _file_box(k: Pen, lid: Pen) -> void:
	k.board(Vector3(0, 0.155, 0), Vector3(0.476, 0.31, 0.396), Basis(), CARD, S.GLOSS, 0.004)
	for i in 14:                                                         # the files, as one sees them when the lid goes up
		var c: Color = [CARD.lightened(0.25), PAPER, Color(0.62, 0.70, 0.62, 1.0), PAPER.darkened(0.1)][int(Pen.h(i, 5) * 4.0) % 4]
		k.board(Vector3(-0.205 + 0.0315 * i, 0.325 + 0.008 * Pen.h(i, 2), 0.004 * (i % 3)), Vector3(0.36, 0.05, 0.022), Basis(Vector3.UP, PI * 0.5), c, S.GLOSS, 0.002, 8)
	for sg: float in [-1.0, 1.0]:
		var o := PackedVector2Array()
		for i in 16:
			var a := TAU * i / 16.0
			o.append(Vector2((0.028 if cos(a) > 0.0 else -0.028) + cos(a) * 0.016, sin(a) * 0.016))
		k.plate(o, 0.002, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sg * 0.2385, 0.225, 0)), CARD.darkened(0.72), S.GLOSS)
		var z := Basis(Vector3.UP, 0.0 if sg > 0.0 else PI)
		k.board(z * Vector3(0, 0.13, 0.1985), Vector3(0.24, 0.13, 0.002), z, PAPER, S.GLOSS, 0.0006)
		k.words("FORM 1", Pen.flat(Transform3D(z, z * Vector3(0, 0.137, 0.2001))), 0.044, INK, {"weight": 0.18, "gap": 0.24})
		k.board(z * Vector3(0, 0.108, 0.2000), Vector3(0.19, 0.004, 0.0012), z, Color(0.75, 0.2, 0.12, 1.0), S.GLOSS, 0.0003)
	# the lid, from its hinge line
	var c := -LID_HINGE + Vector3(0, 0.365, 0)
	lid.board(c + Vector3(0, 0.022, 0), Vector3(0.50, 0.014, 0.42), Basis(), CARD.lightened(0.07), S.GLOSS, 0.004)
	for sg: float in [-1.0, 1.0]:
		lid.board(c + Vector3(0, -0.024, sg * 0.205), Vector3(0.50, 0.08, 0.010), Basis(), CARD.lightened(0.07), S.GLOSS, 0.003, 4)
		lid.board(c + Vector3(sg * 0.245, -0.024, 0), Vector3(0.010, 0.08, 0.40), Basis(), CARD.lightened(0.05), S.GLOSS, 0.003, 4)
	lid.board(c + Vector3(0, 0.0296, 0), Vector3(0.05, 0.0012, 0.42), Basis(), Color(0.80, 0.70, 0.50, 1.0), S.GLOSS, 0.0003)   # tape


# Two taps, both warm.
static func _water_cooler(k: Pen) -> void:
	var z := 0.17
	k.bar(Vector3(0, 0.02, 0), Vector3(0.30, 0.04, 0.30), DARK, S.GLOSS, 0.004)
	k.bar(Vector3(0, 0.33, 0), Vector3(0.34, 0.60, 0.34), CREAM, S.GLOSS, 0.014)
	k.bar(Vector3(0, 0.30, z), Vector3(0.26, 0.44, 0.012), CREAM.darkened(0.07), S.GLOSS, 0.005)
	k.bar(Vector3(0.09, 0.44, z + 0.010), Vector3(0.014, 0.08, 0.012), STEEL, S.METAL, 0.004)
	for sg: float in [-1.0, 1.0]:
		k.bar(Vector3(sg * 0.15, 0.77, 0), Vector3(0.04, 0.30, 0.34), CREAM, S.GLOSS, 0.010)
	k.bar(Vector3(0, 0.77, -0.055), Vector3(0.28, 0.30, 0.22), CREAM.darkened(0.16), S.GLOSS, 0.004)
	k.bar(Vector3(0, 0.935, 0), Vector3(0.34, 0.05, 0.34), CREAM, S.GLOSS, 0.014)
	k.bar(Vector3(0, 0.638, z - 0.015), Vector3(0.24, 0.016, 0.11), DARK, S.GLOSS, 0.004)
	for i in 7:
		k.bar(Vector3(-0.09 + 0.03 * i, 0.648, z - 0.015), Vector3(0.010, 0.006, 0.09), STEEL, S.METAL, 0.0015)
	for sg: float in [-1.0, 1.0]:
		var red := Color(0.80, 0.17, 0.10, 1.0)
		k.lathe(Vector3(sg * 0.06, 0.825, 0.055), [[0.018, 0.0], [0.018, 0.045], [0.014, 0.05], [0.0, 0.05]], 12, STEEL, S.METAL, Basis(Vector3.RIGHT, PI * 0.5))
		k.lathe(Vector3(sg * 0.06, 0.772, 0.092), [[0.0, 0.0], [0.009, 0.0], [0.011, 0.045], [0.0, 0.05]], 10, STEEL, S.METAL)
		k.bar(Vector3(sg * 0.06, 0.848, 0.10), Vector3(0.026, 0.012, 0.045), red, S.GLOSS, 0.004)
		k.words("WARM", Pen.flat(Transform3D(Basis(), Vector3(sg * 0.065, 0.925, z + 0.0012))), 0.022, red, {"weight": 0.2, "gap": 0.24})
	k.tube([Vector3(0.186, 0.56, 0.02), Vector3(0.186, 0.88, 0.02)], 0.030, 14, PAPER, S.GLOSS)   # the paper cups in their tube
	k.lathe(Vector3(0.186, 0.535, 0.02), [[0.0, 0.0], [0.022, 0.0], [0.028, 0.03]], 14, PAPER.darkened(0.07), S.GLOSS)
	var water := Color(0.42, 0.63, 0.76, 1.0)
	var clear := Color(0.72, 0.84, 0.89, 1.0)
	k.lathe(Vector3(0, 0.955, 0), [[0.045, 0.0, water], [0.045, 0.03, water], [0.115, 0.075, water], [0.138, 0.11, water], [0.142, 0.15, water], [0.136, 0.165, water], [0.142, 0.18, water],
			[0.142, 0.24, water], [0.136, 0.255, clear], [0.142, 0.27, clear], [0.142, 0.36, clear], [0.130, 0.405, clear], [0.10, 0.425, clear], [0.0, 0.415, clear]], 28, water, S.GLOSS)


static func _office_plant(k: Pen, l: Pen) -> void:
	k.lathe(Vector3.ZERO, [[0.0, 0.0], [0.135, 0.0], [0.17, 0.27], [0.182, 0.275], [0.182, 0.32], [0.165, 0.32], [0.158, 0.285], [0.0, 0.28]], 28, Color(0.79, 0.77, 0.70, 1.0), S.GLOSS)
	k.lathe(Vector3.ZERO, [[0.157, 0.29], [0.0, 0.302]], 18, Color(0.16, 0.115, 0.085, 1.0), S.ROUGH)
	k.lathe(Vector3.ZERO, [[0.1525, 0.13], [0.1605, 0.19]], 28, ORANGE, S.GLOSS)   # a band round the pot
	for i in 13:
		var f := i / 13.0
		var a := i * 2.39996
		leaf(l, Vector3.ZERO, a, 0.10 + 0.40 * (1.0 - f) + 0.05 * Pen.h(i, 2), 0.07 + 0.09 * f, 0.29 + 0.06 * Pen.h(i, 6), 0.075 + 0.014 * Pen.h(i, 8), 0.3 + 0.8 * f, Pen.h(i, 9))


# A stalk from `foot` toward `a` (a turn about y) up to `up`, `out` from the middle, and the broad leaf at its end; `shade` 0..1 how light it is.
static func leaf(k: Pen, foot: Vector3, a: float, up: float, out: float, long: float, wide: float, droop: float, shade: float) -> void:
	var dir := Vector3(cos(a), 0, sin(a))
	var side := Vector3(-dir.z, 0, dir.x)
	var p0 := foot + dir * long * 0.08
	var elbow := foot + Vector3(0, up, 0) + dir * out
	k.tube([p0, p0.lerp(elbow, 0.5) - dir * long * 0.04, elbow], [long * 0.030, long * 0.023, long * 0.015], 6, Color(0.30, 0.47, 0.17, 1.0), S.GLOSS, 0)
	var green := Color(0.17, 0.41, 0.12, 1.0).lerp(Color(0.40, 0.62, 0.20, 1.0), shade * 0.7)
	for face: float in [1.0, -1.0]:   # (its two sides meet all round the rim, or you look in between them)
		k.sheet(6, 4, func(r: int, c: int) -> Array:
			var t := r / 6.0
			var u := c / 2.0 - 1.0
			var wd := wide * sin(PI * pow(clampf(t * 0.97 + 0.03, 0.0, 1.0), 0.75)) * u
			var p := elbow + dir * long * (t * cos(droop * t)) + Vector3.UP * long * (0.42 * t - droop * 0.62 * t * t) + side * wd + Vector3.UP * (absf(u) * 0.055 * long * (1.0 - t) - 0.0012 * (1.0 - face) * (1.0 - absf(u)) * minf(minf(t, 1.0 - t) * 6.0, 1.0))
			return [p, (green if c != 2 else green.lightened(0.22)).darkened(0.0 if face > 0.0 else 0.12), Vector2(wd, t * long)],
			Vector3.UP * face, S.GLOSS)
