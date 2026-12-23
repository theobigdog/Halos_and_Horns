extends RefCounted
# A round shield, a jousting lance and a crossbow, at the finish of the halos and horns (Dec 2026). armoury.gd's
# _compose() sends weapon_shield_round, weapon_lance and weapon_crossbow here; what they replaced is still there
# (g_shield_round, g_lance, g_crossbow). The painted boards and the cords are finish_banners.gd's.

const FinB = preload("res://scripts/finish_banners.gd")
const FK = preload("res://scripts/fine_kit.gd")
const TS = preload("res://scripts/tool_shapes.gd")

const IRON := FinB.IRON
const IRON_W := FinB.IRON_W
const GILT := FinB.GILT
const STEEL := Color(0.62, 0.64, 0.68, 0.0)
const BONE := Color(0.88, 0.82, 0.68, 0.0)
const HEMP := Color(0.76, 0.66, 0.46)


# ---------------------------------------------------------------- the round shield, lying face up

static func shield_round(k: Dictionary, xf: Transform3D, r := 0.42) -> void:
	FinB.ready()
	FK.place(k, xf, func(kk: Dictionary) -> void:
		var red := Color(0.66, 0.1, 0.08, 1.0)
		var cream := Color(0.88, 0.8, 0.62, 1.0)
		var dome := func(d: float) -> float: return 0.099 - 0.069 * pow(d / (r * 0.97), 2.1)
		var disc := func(rr: float) -> PackedVector2Array:
			var out := PackedVector2Array()
			for i in 48:
				out.append(Vector2.from_angle(TAU * i / 48.0) * rr)
			return out
		var edge: PackedVector2Array = disc.call(r * 0.965)
		var paint := [[edge, disc.call(r * 0.72), red], [disc.call(r * 0.72), disc.call(r * 0.585), cream], [disc.call(r * 0.585), null, red]]
		var cuts := [-1.0, -0.7, -0.42, -0.14, 0.15, 0.43, 0.69, 1.0]   # (seven boards, no two quite as wide)
		var bev := 0.007
		var tile := func(st: SurfaceTool, cell: PackedVector2Array, ring: Array, at: Callable, up: Vector3, col: Color) -> void:
			for q: PackedVector2Array in Geometry2D.intersect_polygons(cell, ring[0]):
				for p: PackedVector2Array in (Geometry2D.clip_polygons(q, ring[1]) if ring[1] != null else [q]):
					var tr := Geometry2D.triangulate_polygon(p)
					for i in range(0, tr.size(), 3):
						var c := []
						for j in 3:
							var v := p[tr[i + j]]
							c.append([at.call(v), col, v])
						if ((c[1][0] as Vector3) - c[0][0]).cross((c[2][0] as Vector3) - c[0][0]).length() > 1e-8:
							FK.tri(st, c[0], c[1], c[2], up)
		for b in 7:
			var x0: float = cuts[b] * r
			var x1: float = cuts[b + 1] * r
			var seed := FinB._h(b, 0.37)
			var tone := 0.9 + 0.14 * FinB._h(b, 0.2)
			var top := func(v: Vector2) -> Vector3:   # (its long edges rounded over into the seam)
				var d := minf(v.x - x0, x1 - v.x)
				return Vector3(v.x, float(dome.call(v.length())) - 0.0045 * pow(1.0 - clampf(d / bev, 0.0, 1.0), 1.6), v.y)
			var under := func(v: Vector2) -> Vector3:
				return Vector3(v.x, float(dome.call(v.length())) - 0.016 + 0.003 * (1.0 - clampf(minf(v.x - x0, x1 - v.x) / 0.004, 0.0, 1.0)), v.y)
			for ring: Array in paint:
				FK.grp(FK.s(kk, "x_boards"), seed)
				for col: Array in [[x0, x0 + bev, 0], [x0 + bev, (x0 + x1) * 0.5, 1], [(x0 + x1) * 0.5, x1 - bev, 1], [x1 - bev, x1, 0]]:
					var c: Color = ring[2]
					c = Color(c.r * tone, c.g * tone, c.b * tone, 1.0 if col[2] else 0.2)
					for z in 12:
						var z0 := lerpf(-r, r, z / 12.0)
						var z1 := lerpf(-r, r, (z + 1) / 12.0)
						tile.call(FK.s(kk, "x_boards"), PackedVector2Array([Vector2(col[0], z0), Vector2(col[1], z0), Vector2(col[1], z1), Vector2(col[0], z1)]), ring, top, Vector3.UP, c)
			FK.grp(FK.s(kk, "x_boards"), seed)
			for z in 6:
				var z0 := lerpf(-r, r, z / 6.0)
				var z1 := lerpf(-r, r, (z + 1) / 6.0)
				for col: Array in [[x0, x0 + 0.004, 0.45], [x0 + 0.004, x1 - 0.004, 1.0], [x1 - 0.004, x1, 0.45]]:   # (one skin: its seams are only pressed in, tests/test_faces.gd)
					tile.call(FK.s(kk, "x_boards"), PackedVector2Array([Vector2(col[0], z0), Vector2(col[1], z0), Vector2(col[1], z1), Vector2(col[0], z1)]), [edge, null], under, Vector3.DOWN, Color(0.45 * col[2], 0.3 * col[2], 0.17 * col[2], 0.5))
		# the rim: an iron hoop bent over the boards' ends, held by eight clips
		var ir := FK.s(kk, "x_iron")
		FK.turn(ir, FK.curve([[r * 0.92, 0.0265, IRON], [r * 0.93, 0.013], [r * 0.94, 0.003], [r * 0.968, 0.0, IRON], [r * 0.99, 0.004, IRON_W], [r, 0.016, IRON], [r * 0.997, 0.03, IRON_W], [r * 0.978, 0.0405], [r * 0.95, 0.0425, IRON], [r * 0.93, 0.0425, IRON_W, false, true], [r * 0.927, 0.034], [r * 0.915, 0.027]], 2), 48, 0.3,
				func(v: float, a: float) -> float: return 1.0 - 0.0035 * maxf(sin(a * 13.0 + 2.0 * sin(a * 3.0)), 0.0) * smoothstep(0.2, 0.4, v))
		for i in 8:
			var a := TAU * (i + 0.5) / 8.0
			var d := Vector3(cos(a), 0, sin(a))
			var sd := Vector3(-sin(a), 0, cos(a))
			var line := []
			for q: Array in [[0.8, 0.0045], [0.86, 0.005], [0.92, 0.0065]]:
				line.append(d * r * float(q[0]) + Vector3(0, float(dome.call(r * float(q[0]))) + float(q[1]), 0))
			line.append_array([d * r * 0.955 + Vector3(0, 0.0445, 0), d * r * 0.982 + Vector3(0, 0.041, 0)])
			FK.sweep(ir, line, [Vector2(0.013, 0.0035), Vector2(0.0125, 0.0035), Vector2(0.012, 0.0035), Vector2(0.012, 0.0035), Vector2(0.011, 0.0025)], IRON_W, 8, FinB._h(i), sd)
			TS._rivet(ir, d * r * 0.825 + Vector3(0, float(dome.call(r * 0.825)) + 0.0085, 0), Vector3(d.x * 0.25, 1, d.z * 0.25), 0.0075)
		# the boss: a flange nailed down over the hole, a bowl with a bead round its foot, a stud at its top
		FK.turn(ir, FK.curve([[0.0, 0.081, IRON], [r * 0.33, 0.081], [r * 0.335, 0.088], [r * 0.335, 0.0945, IRON_W, false, true], [r * 0.325, 0.0975, IRON_W, false, true], [r * 0.262, 0.1, IRON], [r * 0.252, 0.1045, IRON_W], [r * 0.24, 0.1065], [r * 0.228, 0.1035, IRON.darkened(0.2), false, true],
				[r * 0.21, 0.118, IRON], [r * 0.165, 0.1335, IRON_W], [r * 0.1, 0.1425], [r * 0.055, 0.1445, IRON, false, true], [r * 0.05, 0.1485, IRON_W], [r * 0.025, 0.151], [0.0, 0.152]], 2), 32, 0.6)
		for i in 6:
			var a := TAU * i / 6.0
			TS._rivet(ir, Vector3(cos(a) * r * 0.295, 0.0985, sin(a) * r * 0.295), Vector3.UP, 0.0075)
		# behind: a bar across the boards to hold it by, wound with leather, and two battens
		for sx: float in [-1.0, 1.0]:
			FK.chunk(FK.s(kk, "x_plank"), Vector3(0, 0.047, sx * r * 0.5), Vector3(r * 1.3, 0.016, 0.045), 0.005, Color(0.36, 0.23, 0.13), Basis(), 0.3 + sx * 0.1, 2)
		FK.sweep(FK.s(kk, "x_plank"), [Vector3(-r * 0.72, 0.035, 0), Vector3(-r * 0.3, 0.05, 0), Vector3(0, 0.05, 0), Vector3(r * 0.3, 0.05, 0), Vector3(r * 0.72, 0.035, 0)], [Vector2(0.02, 0.009), Vector2(0.018, 0.011), Vector2(0.014, 0.012), Vector2(0.018, 0.011), Vector2(0.02, 0.009)], Color(0.36, 0.23, 0.13), 10, 0.5, Vector3.BACK)
		_wound(FK.s(kk, "x_leather"), Vector3(-0.055, 0.05, 0), Vector3(0.055, 0.05, 0), func(_t: float) -> float: return 0.0155, 9, 0.0065, Color(0.3, 0.16, 0.09)))


# A strap w wide wound `turns` times round the line from a to b, radius.call(0..1) off it.
static func _wound(st: SurfaceTool, a: Vector3, b: Vector3, radius: Callable, turns: int, w: float, col: Color, t := 0.0022, steps := 12) -> void:
	var d := (b - a).normalized()
	var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := d.cross(x)
	var pts := []
	var n := turns * steps
	for i in n + 1:
		var u := float(i) / n
		var an := TAU * u * turns
		pts.append(a.lerp(b, u) + (x * cos(an) + y * sin(an)) * float(radius.call(u)))
	# (built ring by ring here: a sweep would turn about its own way as it winds)
	var rings := []
	var along := 0.0
	for i in n + 1:
		var u := float(i) / n
		var an := TAU * u * turns
		var o := x * cos(an) + y * sin(an)
		if i > 0:
			along += (pts[i] as Vector3).distance_to(pts[i - 1])
		var ring := []
		for e: Array in [[-1.0, -0.6], [-0.86, 0.7], [0.0, 1.0], [0.86, 0.7], [1.0, -0.6]]:
			ring.append([(pts[i] as Vector3) + d * w * float(e[0]) + o * t * float(e[1]), col if absf(e[0]) < 0.9 else col.darkened(0.35), Vector2(float(e[0]) * 0.5 + 0.5, along)])
		rings.append([ring, o])
	FK.grp(st, 0.3)
	for i in n:
		for j in 4:
			FK.quad(st, rings[i][0][j], rings[i + 1][0][j], rings[i + 1][0][j + 1], rings[i][0][j + 1], rings[i][1])


# ---------------------------------------------------------------- the jousting lance, standing on its butt

static func lance(k: Dictionary, xf: Transform3D, L := 3.15) -> void:
	FinB.ready()
	# (a hair round its own axis: with corners lying exactly in the axis' planes, test_faces' rays slip along the edges between)
	FK.place(k, xf * Transform3D(Basis(Vector3.UP, 0.05), Vector3.ZERO), func(kk: Dictionary) -> void:
		var red := Color(0.68, 0.09, 0.08, 1.0)
		var cream := Color(0.88, 0.82, 0.66, 1.0)
		var ash := Color(0.66, 0.5, 0.31, 0.5)
		var bw := FK.s(kk, "x_boards")
		var coin := FK.s(kk, "x_coin")
		var ir := FK.s(kk, "x_iron")
		# Fluted wood: eight hollows down it, the ribs one colour and the hollows the other; `twist` turns of them on the way.
		var fluted := func(prof: Array, rib: Color, hollow: Color, twist: float, deep: float, seed: float) -> void:
			var m := prof.size() - 1
			FinB._sheet(bw, m, 32, func(i: int, j: int) -> Array:
				var a := TAU * (j % 32) / 32.0
				var y: float = prof[i][1]
				var u := float(i) / m
				var turned := a + twist * TAU * u
				var g := cos(a * 8.0)   # (1 on a rib)
				var ends := smoothstep(0.0, 0.08, u) * smoothstep(1.0, 0.92, u)
				var rr: float = float(prof[i][0]) * (1.0 - deep * (0.5 - 0.5 * g) * ends)
				return [Vector3(cos(turned) * rr, y, sin(turned) * rr), rib if g > -0.1 else hollow, Vector2(a * 0.05 + seed, y)], func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z), seed)
		var taper := func(y: float) -> float: return lerpf(0.05, 0.0165, (y - 0.86) / (L - 0.98))
		# a carved ring of gilt, r thick at y
		var collar := func(y: float, r: float, h := 0.03) -> void:
			FK.turn(coin, FK.curve([[r * 0.78, y - h * 0.5, GILT], [r * 1.1, y - h * 0.5, GILT, false, true], [r * 1.16, y - h * 0.3], [r * 1.05, y - h * 0.18, GILT, false, true], [r * 1.24, y], [r * 1.05, y + h * 0.18, GILT, false, true], [r * 1.16, y + h * 0.3], [r * 1.1, y + h * 0.5, GILT, false, true], [r * 0.78, y + h * 0.5]], 1), 32, 0.3,
					func(v: float, a: float) -> float: return 1.0 + 0.035 * cos(a * 16.0) * exp(-pow((v - 0.5) / 0.12, 2.0)))
		# the butt: a gilt cap, a fluted swell, the hollow for the hand wound with leather
		FK.turn(coin, FK.curve([[0.0, 0.0, GILT], [0.02, 0.001], [0.033, 0.006], [0.037, 0.014, GILT, false, true], [0.034, 0.018, GILT, false, true], [0.0405, 0.025], [0.0415, 0.033], [0.037, 0.04, GILT, false, true], [0.03, 0.042]], 2), 24, 0.2)
		fluted.call(range(9).map(func(i: int) -> Array: return [lerpf(0.0375, 0.05, sin(i / 8.0 * PI * 0.5)), lerpf(0.038, 0.215, i / 8.0)]), red, cream, 0.0, 0.13, 0.1)
		collar.call(0.222, 0.045, 0.03)
		FK.turn(FK.s(kk, "x_plank"), FK.curve([[0.045, 0.234, FinB.OAK, false, true], [0.034, 0.262], [0.026, 0.3], [0.0235, 0.4], [0.026, 0.51], [0.032, 0.545], [0.033, 0.585], [0.031, 0.625]], 3), 20, 0.4)
		_wound(FK.s(kk, "x_leather"), Vector3(0, 0.3, 0), Vector3(0, 0.505, 0), func(u: float) -> float: return 0.0262 - 0.0018 * sin(u * PI), 15, 0.0074, Color(0.36, 0.18, 0.1))
		for y: float in [0.293, 0.512]:
			FinB.cord(FK.s(kk, "x_bullion"), range(14).map(func(i: int) -> Vector3: return Vector3(cos(TAU * i / 14.0) * 0.028, y, sin(TAU * i / 14.0) * 0.028)), 0.0045, FinB.GOLD, true, 5)
		# the vamplate: a flared steel guard, sixteen flutes beaten in it, its edge rolled over a wire, gilt; its inside dark
		var steel := FK.s(kk, "x_steel")
		var flute := func(v: float, a: float) -> float: return 1.0 - 0.055 * pow(0.5 + 0.5 * cos(a * 16.0), 2.0) * smoothstep(0.12, 0.3, v) * smoothstep(0.95, 0.7, v)
		FK.turn(steel, FK.curve([[0.151, 0.588, STEEL], [0.15, 0.6], [0.126, 0.63], [0.1, 0.68], [0.078, 0.745], [0.062, 0.81], [0.054, 0.85, STEEL, false, true], [0.0465, 0.8565]], 2), 64, 0.3, flute)
		FK.turn(steel, FK.curve([[0.028, 0.6, STEEL.darkened(0.35)], [0.05, 0.64], [0.09, 0.625], [0.125, 0.602], [0.149, 0.584]], 2), 28, 0.4)   # (its inside, seen from the hand)
		FK.turn(coin, range(7).map(func(i: int) -> Array: return [0.1525 + cos(-PI * 0.5 + TAU * i / 6.0) * 0.0065, 0.585 + sin(-PI * 0.5 + TAU * i / 6.0) * 0.0065, GILT]), 48, 0.3, func(v: float, a: float) -> float: return 1.0 + 0.012 * cos(a * 24.0 + v * TAU))
		for i in 8:
			var a := TAU * (i + 0.5) / 8.0
			TS._rivet(coin, Vector3(cos(a) * 0.0555, 0.835, sin(a) * 0.0555), Vector3(cos(a), 0.2, sin(a)), 0.0055, GILT)
		collar.call(0.872, 0.0505, 0.036)
		# the shaft: painted flutes between gilt rings, a stretch of them turned, the last of it bare ash
		var marks := [0.88, 1.42, 1.94, 2.42, L - 0.115]
		for q: Array in [[0, red, cream, 0.0], [1, cream, red, 0.5], [2, red, cream, 0.0]]:
			var y0: float = marks[q[0]]
			var y1: float = marks[q[0] + 1]
			var rows := 14 if q[3] > 0.0 else 7
			fluted.call(range(rows + 1).map(func(i: int) -> Array: return [taper.call(lerpf(y0, y1, float(i) / rows)), lerpf(y0, y1, float(i) / rows)]), q[1], q[2], q[3], 0.16, 0.2 + 0.2 * float(q[0]))
			collar.call(y1, taper.call(y1), 0.03 - 0.004 * float(q[0]))
		FK.turn(FK.s(kk, "x_plank"), [[taper.call(marks[3]), marks[3], ash], [taper.call(marks[4]), marks[4]]], 20, 0.7)
		# the coronel: an iron socket, pinned, and three blunt prongs
		var y := L - 0.13
		FK.turn(ir, FK.curve([[0.0165, y - 0.03, IRON], [0.0205, y - 0.028, IRON_W, false, true], [0.0215, y - 0.02], [0.02, y - 0.012, IRON, false, true], [0.021, y + 0.04], [0.028, y + 0.068, IRON_W], [0.0285, y + 0.08], [0.022, y + 0.09, IRON], [0.0, y + 0.093]], 3), 24, 0.4)
		for i in 3:
			var a := TAU * i / 3.0
			var d := Vector3(cos(a), 0, sin(a))
			FK.sweep(ir, [d * 0.017 + Vector3(0, y + 0.075, 0), d * 0.0225 + Vector3(0, y + 0.1, 0), d * 0.0255 + Vector3(0, y + 0.118, 0), d * 0.026 + Vector3(0, y + 0.1275, 0)], [0.0088, 0.0078, 0.0064, 0.0052], IRON_W, 8, 0.2 * i)
			TS._rivet(ir, Vector3(cos(a + 1.0) * 0.0205, y + 0.012, sin(a + 1.0) * 0.0205), Vector3(cos(a + 1.0), 0, sin(a + 1.0)), 0.0042))


# ---------------------------------------------------------------- the crossbow, spanned, pointing to -z

static func crossbow(k: Dictionary, xf: Transform3D) -> void:
	FinB.ready()
	FK.place(k, xf, func(kk: Dictionary) -> void:
		var walnut := Color(0.42, 0.25, 0.145, 0.5)
		var ir := FK.s(kk, "x_iron")
		var steel := FK.s(kk, "x_steel")
		var bone := FK.s(kk, "x_wax")
		# the stock: [z, half width, its underside, its top], square with its edges eased, shaped for the cheek and the hand
		var form := [[0.424, 0.017, 0.046, 0.112], [0.42, 0.024, 0.039, 0.121], [0.4, 0.028, 0.0355, 0.124], [0.34, 0.0275, 0.04, 0.1235], [0.27, 0.0245, 0.05, 0.1185], [0.2, 0.0215, 0.058, 0.114], [0.15, 0.0225, 0.06, 0.1145], [0.115, 0.0275, 0.056, 0.119], [0.09, 0.0285, 0.054, 0.12],
				[0.0, 0.0285, 0.056, 0.12], [-0.04, 0.026, 0.066, 0.12], [-0.08, 0.024, 0.074, 0.12], [-0.2, 0.0225, 0.077, 0.1195], [-0.34, 0.022, 0.079, 0.119], [-0.4, 0.0215, 0.08, 0.1185], [-0.409, 0.0175, 0.084, 0.1145]]
		var width := func(z: float) -> float:
			for i in form.size() - 1:
				if z <= form[i][0] and z >= form[i + 1][0]:
					return lerpf(form[i][1], form[i + 1][1], (form[i][0] - z) / (form[i][0] - form[i + 1][0]))
			return 0.022
		var wood := FK.s(kk, "x_boards")   # (its grain goes by the UVs, so along the stock; the kit's other woods run along x or y)
		var ring := func(q: Array) -> Array:
			var out := []
			var cy := (float(q[2]) + float(q[3])) * 0.5
			var hy := (float(q[3]) - float(q[2])) * 0.5
			var hx: float = q[1]
			var e := minf(0.0065, hx * 0.4)
			for c: Array in [[1, -1, 0], [1, 1, 0], [-1, 1, 0], [-1, -1, 0]]:
				for s in 3:
					var a := lerpf(0.0, PI * 0.5, s / 2.0)
					var turn := {Vector2i(1, -1): -PI * 0.5, Vector2i(1, 1): 0.0, Vector2i(-1, 1): PI * 0.5, Vector2i(-1, -1): PI}
					var an: float = float(turn[Vector2i(c[0], c[1])]) + a
					out.append(Vector3(float(c[0]) * (hx - e) + cos(an) * e, cy + float(c[1]) * (hy - e) + sin(an) * e, q[0]))
			return out
		var rings := form.map(ring)
		FinB._sheet(wood, form.size() - 1, 12, func(i: int, j: int) -> Array:
			var p: Vector3 = rings[i][j % 12]
			return [p, walnut, Vector2(j * 0.019, p.z)], func(p: Vector3) -> Vector3: return Vector3(p.x, p.y - 0.09, 0), 0.3)
		for e: Array in [[0, Vector3.BACK], [form.size() - 1, Vector3.FORWARD]]:
			FK.grp(wood, 0.5)
			for j in range(1, 11):
				FK.tri(wood, [rings[e[0]][0], walnut, Vector2(0, 0)], [rings[e[0]][j], walnut, Vector2(0.1, 0)], [rings[e[0]][j + 1], walnut, Vector2(0.1, 0.05)], e[1])
		# bone let into it: a butt plate, the bolt's track either side of its groove, lozenges down the sides
		FK.chunk(bone, Vector3(0, 0.08, 0.4235), Vector3(0.041, 0.07, 0.008), 0.0035, BONE, Basis(), 0.2, 2)
		for sx: float in [-1.0, 1.0]:
			FK.chunk(bone, Vector3(sx * 0.0125, 0.1205, -0.19), Vector3(0.0165, 0.0055, 0.43), 0.0022, BONE, Basis(), 0.4 + 0.1 * sx, 2)
			for q: Array in [[0.345, 0.026, 0.014], [0.303, 0.014, 0.0085], [-0.16, 0.024, 0.0105], [-0.21, 0.014, 0.007], [-0.255, 0.024, 0.0105]]:
				var z: float = q[0]
				var x: float = width.call(z)
				var y := 0.082 if z > 0.0 else 0.0985
				var at := func(dz: float, dy: float, out: float) -> Vector3: return Vector3(sx * (float(width.call(z + dz)) + out), y + dy, z + dz)
				var l: float = q[1]
				var h: float = q[2]
				var rim := [Vector2(l, 0), Vector2(0, h), Vector2(-l, 0), Vector2(0, -h)]
				FK.grp(bone, FinB._h(z * 10.0))
				for i in 4:
					var a: Vector2 = rim[i]
					var b: Vector2 = rim[(i + 1) % 4]
					FK.quad(bone, [at.call(a.x, a.y, -0.0008), BONE.darkened(0.4), a * 20.0], [at.call(b.x, b.y, -0.0008), BONE.darkened(0.4), b * 20.0], [at.call(b.x * 0.86, b.y * 0.86, 0.0012), BONE, b * 17.0], [at.call(a.x * 0.86, a.y * 0.86, 0.0012), BONE, a * 17.0], Vector3(sx, 0, 0))
				FK.quad(bone, [at.call(rim[0].x * 0.86, 0, 0.0012), BONE, Vector2(0.4, 0)], [at.call(0, rim[1].y * 0.86, 0.0012), BONE, Vector2(0, 0.2)], [at.call(rim[2].x * 0.86, 0, 0.0012), BONE, Vector2(-0.4, 0)], [at.call(0, rim[3].y * 0.86, 0.0012), BONE, Vector2(0, -0.2)], Vector3(sx, 0, 0))
			# the lock's plate: iron, shaped, four rivets and the nut's pin through it
			var plate := []
			for q: Array in [[0.112, 0.004], [0.1, 0.0155], [0.06, 0.02], [0.02, 0.0155], [-0.004, 0.0105], [-0.02, 0.004]]:
				plate.append(q)
			FinB._sheet(ir, plate.size() - 1, 4, func(i: int, j: int) -> Array:
				var v := j / 2.0 - 1.0
				var hv: float = plate[i][1]
				var lip := absf(v) > 0.9 or i == 0 or i == plate.size() - 1
				return [Vector3(sx * (float(width.call(plate[i][0])) + (-0.0012 if lip else 0.0034)), 0.093 + v * hv, plate[i][0]), IRON_W if lip else IRON, Vector2(float(plate[i][0]), v * hv)], Vector3(sx, 0, 0), 0.3)
			for q: Vector2 in [Vector2(0.094, 0.093), Vector2(0.0, 0.093), Vector2(0.03, 0.0815)]:
				TS._rivet(ir, Vector3(sx * 0.0318, q.y, q.x), Vector3(sx, 0, 0), 0.0036)
			TS._turn(steel, Vector3(sx * 0.031, 0.103, 0.058), Vector3(sx, 0, 0), [[0.0078, 0.0, STEEL], [0.0078, 0.002], [0.0062, 0.0036], [0.0035, 0.0036], [0.0, 0.0026]], 16)
		# the nut: a drum of bone in its slot, two claws holding the string, a gap between them for the bolt
		for sx: float in [-1.0, 1.0]:
			TS._turn(bone, Vector3(sx * 0.0042, 0.112, 0.06), Vector3(sx, 0, 0), [[0.0, 0.0, BONE], [0.0215, 0.0], [0.0225, 0.001], [0.0225, 0.0085], [0.0215, 0.0095], [0.0, 0.0095]], 24, 0.3, func(_v: float, a: float) -> float: return 1.0 - 0.34 * smoothstep(0.34, 0.2, absf(angle_difference(a, 2.25 if sx > 0.0 else 2.25))))
		# the tickler: a long iron lever under the stock, hinged on a lug, curled at its end
		FK.chunk(ir, Vector3(0, 0.053, 0.045), Vector3(0.017, 0.014, 0.036), 0.003, IRON, Basis(), 0.4, 2)
		FK.sweep(ir, [Vector3(0, 0.054, 0.04), Vector3(0, 0.042, 0.062), Vector3(0, 0.029, 0.1), Vector3(0, 0.0225, 0.16), Vector3(0, 0.0205, 0.24), Vector3(0, 0.0195, 0.31), Vector3(0, 0.0165, 0.342), Vector3(0, 0.0185, 0.356), Vector3(0, 0.0245, 0.358)],
				[Vector2(0.0062, 0.0062), Vector2(0.006, 0.006), Vector2(0.0058, 0.0052), Vector2(0.0062, 0.0042), Vector2(0.0072, 0.0034), Vector2(0.0068, 0.0034), Vector2(0.0056, 0.0034), Vector2(0.0046, 0.0032), Vector2(0.004, 0.003)], IRON, 10, 0.3)
		TS._turn(steel, Vector3(-0.0115, 0.05, 0.048), Vector3.RIGHT, [[0.0, 0.0, STEEL], [0.0042, 0.0015], [0.0042, 0.0215], [0.0, 0.023]], 12)
		# the bow: spring steel, deep at the middle, its tips drawn thin and turned back round the string's loops
		var pts := []
		var rad := []
		for i in 25:
			var a := lerpf(-1.0, 1.0, i / 24.0)
			var u := absf(a)
			pts.append(Vector3(a * 0.42, 0.1, -0.392 + 0.12 * a * a - 0.012 * smoothstep(0.86, 1.0, u)))
			rad.append(Vector2(lerpf(0.0175, 0.0075, pow(u, 1.2)), lerpf(0.0085, 0.0045, u)))
		FK.sweep(steel, pts, rad, STEEL, 12, 0.3, Vector3.UP)
		# lashed on: hemp crossed over the bow and through the stock, wound round itself at the waist
		var hemp := FK.s(kk, "x_bullion")
		for sx: float in [-1.0, 1.0]:
			for i in 4:
				var y := 0.0185 + 0.0
				var o := 0.03 + 0.0072 * i
				var z := -0.392 + 0.12 * pow(o / 0.42, 2.0)
				FinB.cord(hemp, [Vector3(sx * 0.0225, 0.1 + 0.0065 * (i - 1.5), -0.33 + 0.003 * i), Vector3(sx * o * 0.94, 0.1 + y * 0.85, z + 0.012), Vector3(sx * o, 0.1 + y + 0.002, z), Vector3(sx * o, 0.1 + y * 0.6, z - 0.0115), Vector3(sx * o, 0.1 - y * 0.6, z - 0.0115),
						Vector3(sx * o, 0.1 - y - 0.002, z), Vector3(sx * o * 0.94, 0.1 - y * 0.85, z + 0.012), Vector3(sx * 0.0225, 0.1 - 0.0065 * (i - 1.5), -0.326 + 0.003 * i)], 0.0038, HEMP.darkened(0.08 * (i % 2)), false, 5, 0.1 * i)
			FinB.cord(hemp, [Vector3(sx * 0.026, 0.119, -0.352), Vector3(sx * 0.04, 0.112, -0.36), Vector3(sx * 0.042, 0.1, -0.361), Vector3(sx * 0.04, 0.088, -0.36), Vector3(sx * 0.026, 0.081, -0.352)], 0.0044, HEMP, false, 5)
		for i in 5:
			var z := -0.337 + 0.0078 * i
			var w := 0.0245
			FinB.cord(hemp, [Vector3(w, 0.1, z), Vector3(w, 0.116, z), Vector3(w * 0.8, 0.1225, z), Vector3(0, 0.1235, z), Vector3(-w * 0.8, 0.1225, z), Vector3(-w, 0.116, z), Vector3(-w, 0.083, z), Vector3(-w * 0.8, 0.0765, z), Vector3(0, 0.0755, z), Vector3(w * 0.8, 0.0765, z), Vector3(w, 0.083, z)], 0.004, HEMP.darkened(0.1 * FinB._h(i)), true, 5, 0.2 * i)
		# the stirrup: a forged ring to put a foot in, flat where the foot goes
		var loop := []
		var lr := []
		for i in 17:
			var a := lerpf(-0.35, PI + 0.35, i / 16.0)
			loop.append(Vector3(cos(a) * 0.052, 0.1, -0.442 - sin(a) * 0.056))
			var u := absf(i - 8.0) / 8.0
			lr.append(Vector2(lerpf(0.0135, 0.0062, smoothstep(0.25, 0.7, u)), lerpf(0.0042, 0.0058, u)))
		FK.sweep(ir, loop, lr, IRON, 10, 0.4, Vector3.UP)
		for sx: float in [-1.0, 1.0]:
			FinB.cord(hemp, range(8).map(func(i: int) -> Vector3:
				var a := TAU * i / 8.0
				return Vector3(sx * 0.047 + cos(a) * 0.004, 0.1 + sin(a) * 0.0235, -0.41 + cos(a) * 0.03)), 0.0042, HEMP.darkened(0.12), true, 5)
		# the string: laid hemp, its loops round the tips, whipped where the claws hold it
		var hold := Vector3(0, 0.1265, 0.0435)
		for sx: float in [-1.0, 1.0]:
			var nock := Vector3(sx * 0.408, 0.1, -0.289)
			FinB.cord(hemp, [nock + Vector3(0, 0.002, 0.01), nock.lerp(Vector3(sx * 0.03, 0.1262, 0.0405), 0.5), Vector3(sx * 0.03, 0.1262, 0.0405), hold], 0.0032, BONE, false, 6)
			FinB.cord(hemp, range(10).map(func(i: int) -> Vector3: return nock + Vector3(sx * 0.003 * sin(TAU * i / 10.0), cos(TAU * i / 10.0) * 0.0115, sin(TAU * i / 10.0) * 0.0095)), 0.003, BONE, true, 5)
			var lash := [[0.0, 0.0, Color(0.5, 0.12, 0.09)], [0.0034, 0.0]]   # (nine turns of thread, one solid piece: loops this thin run into each other)
			for q in 9:
				lash.append_array([[0.0046, (q + 0.5) * 0.0054, Color(0.5, 0.12, 0.09)], [0.0034, (q + 1.0) * 0.0054, Color(0.3, 0.07, 0.06)]])
			lash.append([0.0, 0.0486])
			TS._turn(FK.s(kk, "x_leather"), Vector3(sx * 0.052, 0.1258, 0.0375), hold - Vector3(sx * 0.052, 0.1258, 0.0375), lash, 8)
		# the bolt: a stout ash shaft, two vanes of stiff leather, a square iron head
		var by := 0.1305
		var ash := Color(0.72, 0.56, 0.36, 0.5)
		var shaft := [[0.042, 0.0005], [0.0415, 0.0055], [0.0, 0.0066], [-0.2, 0.007], [-0.36, 0.0062]]
		FinB._sheet(wood, 4, 10, func(i: int, j: int) -> Array:
			var a := TAU * (j % 10) / 10.0
			return [Vector3(cos(a) * float(shaft[i][1]), by + sin(a) * float(shaft[i][1]), shaft[i][0]), ash, Vector2(1.7 + j * 0.0043, shaft[i][0])], func(p: Vector3) -> Vector3: return Vector3(p.x, p.y - by, 0), 0.6)
		for sx: float in [-1.0, 1.0]:
			var vane := [Vector2(0.03, 0.006), Vector2(0.026, 0.0175), Vector2(-0.012, 0.0185), Vector2(-0.062, 0.006)]
			for sy: float in [-1.0, 1.0]:
				FK.grp(FK.s(kk, "x_leather"), 0.3)
				FK.quad(FK.s(kk, "x_leather"), [Vector3(sx * vane[0].y, by + sy * 0.001, vane[0].x), Color(0.62, 0.13, 0.1), Vector2(0, 0)], [Vector3(sx * vane[1].y, by + sy * 0.0006, vane[1].x), Color(0.62, 0.13, 0.1), Vector2(0, 0.02)], [Vector3(sx * vane[2].y, by + sy * 0.0006, vane[2].x), Color(0.62, 0.13, 0.1), Vector2(0.04, 0.02)],
						[Vector3(sx * vane[3].y, by + sy * 0.001, vane[3].x), Color(0.62, 0.13, 0.1), Vector2(0.09, 0)], Vector3(0, sy, 0))
		FinB.cord(hemp, range(9).map(func(i: int) -> Vector3: return Vector3(cos(TAU * i * 0.5) * 0.0068, by + sin(TAU * i * 0.5) * 0.0068, -0.068)), 0.002, BONE, false, 4)
		FK.sweep(ir, [Vector3(0, by, -0.35), Vector3(0, by, -0.372), Vector3(0, by, -0.385), Vector3(0, by, -0.402), Vector3(0, by, -0.432), Vector3(0, by, -0.452)], [0.0078, 0.0076, 0.0064, 0.0118, 0.0075, 0.001], IRON_W, 4, 0.4))
