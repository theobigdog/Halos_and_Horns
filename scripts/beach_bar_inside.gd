# What stands and hangs in the beach bar (kind beach_bar, see beach_bar.gd): the counter (straight in front, turning back along the left side;
# you get behind it past either end), the cupboards and shelves of bottles behind, the drinks board, the score board, lamps, fan, glasses and
# bulbs. Bottles stand behind a brass rail and are part of the house. Left empty for a map's props: the counter's top, the top of the cupboards,
# the open shelves under both.
extends RefCounted

const S = preload("res://scripts/resort_hotel_shapes.gd")
const SH = preload("res://scripts/resort_hotel_shaders.gd")
const BS = preload("res://scripts/beach_bar_shaders.gd")
const G = preload("res://scripts/beach_bar_shapes.gd")
const UP := Vector3.UP
const F := 0.07

# the counter: from left to right, its front and back, its top; the short arm's inner side and end
const X0 := -2.43
const X1 := 2.2
const Z1 := 0.2
const Z0 := -0.4
const ARM := -1.88
const ARM_Z := -1.13
const H0 := 1.0
const H1 := 1.07


static func build(k, P: Dictionary, look: int) -> void:
	_counter(k, P)
	_under(k, P)
	_taps(k, P)
	_back_bar(k, P, look)
	_drinks(k, P)
	_score(k, P)
	_overhead(k, P)
	_bulbs(k, P)


# ---------------------------------------------------------------- the counter

# One side of the counter: xf at its foot's left end, x along it, z out. n raised panels between posts, a row of tiles over them.
static func _face(k, P: Dictionary, xf: Transform3D, l: float, n: int) -> void:
	var s: SurfaceTool = k.s
	var b := xf.basis
	var bar: Color = P["bar"]
	k.m(SH.WOOD)
	k.grp(s)
	k.quad(s, xf * Vector3(0.0, F - 0.01, 0.0), xf * Vector3(l, F - 0.01, 0.0), xf * Vector3(l, H0 + 0.01, 0.0), xf * Vector3(0.0, H0 + 0.01, 0.0), bar.darkened(0.2), b.z, Vector2.ZERO, Vector2(l, 0.0), Vector2(l, 0.95), Vector2(0.0, 0.95))
	k.beam(xf * Vector3(0.0, F + 0.065, 0.013), xf * Vector3(l, F + 0.065, 0.013), 0.05, 0.15, bar.darkened(0.12), false, UP, 0.014, 0)
	k.beam(xf * Vector3(0.0, 0.79, 0.01), xf * Vector3(l, 0.79, 0.01), 0.045, 0.045, bar.lightened(0.06), false, UP, 0.01, 0)
	k.beam(xf * Vector3(0.0, 0.972, 0.012), xf * Vector3(l, 0.972, 0.012), 0.06, 0.06, bar.lightened(0.06), false, UP, 0.014, 0)
	k.m(SH.MOSAIC, 1.0)
	k.grp(s)
	var e := 0.085      # (what the corner posts cover)
	var tiles := roundi((l - e * 2.0) / 0.147) * 0.15
	k.quad(s, xf * Vector3(e, 0.806, 0.012), xf * Vector3(l - e, 0.806, 0.012), xf * Vector3(l - e, 0.95, 0.012), xf * Vector3(e, 0.95, 0.012), Color.WHITE, b.z, Vector2.ZERO, Vector2(tiles, 0.0), Vector2(tiles, 0.15), Vector2(0.0, 0.15))
	var step := l / n
	for i in n + 1:
		if i == 0 or i == n:
			continue
		k.m(SH.WOOD)
		k.beam(xf * Vector3(step * i, F + 0.13, 0.008), xf * Vector3(step * i, 0.775, 0.008), 0.1, 0.05, bar, false, b.z, 0.012, 0)
	for i in n:
		var c := xf * Vector3(step * (i + 0.5), 0.488, 0.0)
		var w := step - 0.2
		k.m(SH.PAINT)
		k.cbox(s, c, Vector3(w, 0.5, 0.05), 0.022, P["panel"], b)
		k.cbox(s, c + b.z * 0.018, Vector3(w - 0.15, 0.35, 0.05), 0.02, (P["panel"] as Color).lightened(0.1), b)
		if n == 5 and i == 2:
			continue
		k.m(SH.GILT)
		var tip := c + b.z * 0.062
		var r := minf(0.15, (w - 0.15) * 0.33)
		var ring := [c + b * Vector3(-r, 0.0, 0.041), c + b * Vector3(0.0, 0.105, 0.041), c + b * Vector3(r, 0.0, 0.041), c + b * Vector3(0.0, -0.105, 0.041)]
		for q in 4:      # (a lozenge cut into it)
			k.grp(s)
			k.tri(s, ring[q], ring[(q + 1) % 4], tip, P["gold"], (ring[q] + ring[(q + 1) % 4]) * 0.5 - c + b.z * 0.2)


static func _counter(k, P: Dictionary) -> void:
	var s: SurfaceTool = k.s
	_face(k, P, Transform3D(Basis(), Vector3(X0, 0.0, Z1)), X1 - X0, 5)
	_face(k, P, Transform3D(Basis(UP, -PI * 0.5), Vector3(X0, 0.0, ARM_Z)), Z1 - ARM_Z, 2)
	_face(k, P, Transform3D(Basis(UP, PI * 0.5), Vector3(X1, 0.0, Z1)), Z1 - Z0, 1)
	_face(k, P, Transform3D(Basis(UP, PI), Vector3(ARM, 0.0, ARM_Z)), ARM - X0, 1)
	_face(k, P, Transform3D(Basis(UP, PI * 0.5), Vector3(ARM, 0.0, Z0)), Z0 - ARM_Z, 1)
	k.m(SH.WOOD)
	for at: Vector2 in [Vector2(X0 + 0.02, Z1 - 0.02), Vector2(X1 - 0.02, Z1 - 0.02), Vector2(X0 + 0.02, ARM_Z + 0.02), Vector2(ARM - 0.02, ARM_Z + 0.02), Vector2(X1 - 0.02, Z0 + 0.02)]:
		k.beam(Vector3(at.x, F - 0.01, at.y), Vector3(at.x, H0 + 0.01, at.y), 0.13, 0.13, (P["bar"] as Color).lightened(0.03), false, Vector3.BACK, 0.02, 0)
	k.beam(Vector3(ARM + 0.008, F - 0.01, Z0 - 0.004), Vector3(ARM + 0.008, H0 + 0.01, Z0 - 0.004), 0.085, 0.075, (P["bar"] as Color).lightened(0.03), false, Vector3.BACK, 0.014, 0)      # (the inner corner)
	# the top, thick and polished, its edges rounded
	k.m(BS.VARNISH)
	var yc := (H0 + H1) * 0.5
	k.beam(Vector3(X0 - 0.12, yc, (Z1 + Z0) * 0.5 + 0.035), Vector3(X1 + 0.09, yc, (Z1 + Z0) * 0.5 + 0.035), 0.79, H1 - H0, P["top"], true, UP, 0.02)
	k.beam(Vector3((X0 + ARM) * 0.5 - 0.03, yc, Z0 - 0.04), Vector3((X0 + ARM) * 0.5 - 0.03, yc, ARM_Z - 0.05), 0.724, H1 - H0, P["top"], true, UP, 0.02, 2)
	# what you bump into
	k.box_shape(Vector3((X0 + X1) * 0.5, 0.5, Z1 - 0.04), Vector3(X1 - X0 + 0.05, 1.0, 0.13))
	k.box_shape(Vector3((X0 + ARM) * 0.5, 0.5, (Z1 + ARM_Z) * 0.5), Vector3(ARM - X0 + 0.05, 1.0, Z1 - ARM_Z + 0.05))
	# the rail for your feet: along the front and round the left corner
	var y := 0.22
	var out := 0.13
	var path := [Vector3(X1 - 0.02, y, Z1 + out)]
	path.append(Vector3(X0 + 0.0, y, Z1 + out))
	for i in range(1, 4):
		var a := PI * 0.5 * i / 3.0
		path.append(Vector3(X0 - sin(a) * out, y, Z1 + cos(a) * out))
	path.append(Vector3(X0 - out, y, ARM_Z + 0.02))
	k.m(SH.GILT)
	k.tube(s, path, 0.021, P["gold"], 9)
	for e: Vector3 in [path[0], path[-1]]:
		k.blob(s, e, Vector3.ONE * 0.03, P["gold"], 4, 9)
	for i in 6:
		var x := lerpf(X1 - 0.1, X0 + 0.05, i / 5.0)
		k.bar(s, Vector3(x, y, Z1 + out), Vector3(x, y - 0.075, Z1 + 0.04), 0.012, P["gold"], 6, false)
	for z: float in [ARM_Z + 0.1, (Z1 + ARM_Z) * 0.5]:
		k.bar(s, Vector3(X0 - out, y, z), Vector3(X0 - 0.04, y - 0.075, z), 0.012, P["gold"], 6, false)
	k.box_shape(Vector3((X0 + X1) * 0.5, y, Z1 + out), Vector3(X1 - X0, 0.042, 0.042))
	k.box_shape(Vector3(X0 - out, y, (Z1 + ARM_Z) * 0.5), Vector3(0.042, 0.042, Z1 - ARM_Z))
	# the house crest on the middle panel: a halo over a pair of horns
	var c := Vector3((X0 + X1) * 0.5, 0.488, Z1 + 0.05)
	k.ring(Transform3D(Basis(), c + Vector3(0.0, 0.1, 0.006)), 0.085, 0.036, 0.009, P["gold"])
	k.m(SH.GILT)
	for sg: float in [-1.0, 1.0]:
		var p := []
		for q: Vector2 in [Vector2(0.012, -0.115), Vector2(0.075, -0.115), Vector2(0.135, -0.085), Vector2(0.17, -0.03), Vector2(0.172, 0.03), Vector2(0.15, 0.085)]:
			p.append(c + Vector3(q.x * sg, q.y, 0.0))
		k.taper(p, [0.03, 0.029, 0.025, 0.019, 0.011, 0.0], P["gold"], 7)
	k.blob(s, c + Vector3(0.0, -0.115, 0.0), Vector3(0.036, 0.042, 0.036), P["gold"], 5, 10)


# Behind and under it: five bays of shelves, one of them with doors.
static func _under(k, P: Dictionary) -> void:
	var s: SurfaceTool = k.s
	var wood: Color = (P["bar"] as Color).lightened(0.12)
	var x0 := ARM + 0.02
	var x1 := X1 - 0.06
	var back := Z1 - 0.1
	k.m(SH.WOOD)
	k.grp(s)
	k.quad(s, Vector3(x0, F, back), Vector3(x1, F, back), Vector3(x1, H0 + 0.01, back), Vector3(x0, H0 + 0.01, back), wood.darkened(0.25), Vector3.FORWARD, Vector2.ZERO, Vector2(x1 - x0, 0.0), Vector2(x1 - x0, 0.94), Vector2(0.0, 0.94))
	var n := 5
	var w := (x1 - x0) / n
	var mid := (back + Z0) * 0.5
	var deep := back - Z0
	k.beam(Vector3(x0, 0.135, mid), Vector3(x1, 0.135, mid), deep - 0.03, 0.04, wood, false, UP, 0.008, 0)
	k.box_shape(Vector3((x0 + x1) * 0.5, 0.11, mid), Vector3(x1 - x0, 0.09, deep - 0.03))
	k.beam(Vector3(x0, 0.09, Z0 + 0.06), Vector3(x1, 0.09, Z0 + 0.06), 0.03, 0.09, wood.darkened(0.45), false, UP, 0.005, 0)
	k.beam(Vector3(x0, H0 - 0.03, Z0 + 0.027), Vector3(x1, H0 - 0.03, Z0 + 0.027), 0.03, 0.065, wood.darkened(0.05), false, UP, 0.008, 0)
	for i in n + 1:
		k.beam(Vector3(x0 + w * i, 0.1, mid), Vector3(x0 + w * i, H0 + 0.005, mid), 0.04, deep - 0.008, wood.darkened(0.04), true, Vector3.BACK, 0.007, 0)
	k.box_shape(Vector3(x1 + 0.05, 0.5, mid), Vector3(0.12, 1.0, deep))
	for i in n:
		var a := x0 + w * i + 0.02
		var b := x0 + w * (i + 1) - 0.02
		var c := (a + b) * 0.5
		if i == 3:      # where the kegs are
			k.box_shape(Vector3(c, 0.57, mid), Vector3(w, 0.86, deep))
			for sg: float in [-1.0, 1.0]:
				var hw := (b - a) * 0.5 - 0.006
				var poly := PackedVector2Array([Vector2.ZERO, Vector2(hw - 0.004, 0.0), Vector2(hw - 0.004, 0.765), Vector2(0.0, 0.765)])
				k.m(SH.LOUVER)
				k._leaf(poly, Transform3D(Basis(UP, PI), Vector3(c if sg < 0.0 else c + hw, 0.165, Z0 + 0.052)), hw - 0.004, P["teal"])
				k.m(SH.GILT)
				k.blob(s, Vector3(c + sg * 0.035, 0.6, Z0 - 0.012), Vector3.ONE * 0.016, P["gold"], 4, 8)
			k.m(SH.WOOD)
		elif i != 1:
			k.beam(Vector3(a - 0.015, 0.56, mid + 0.015), Vector3(b + 0.015, 0.56, mid + 0.015), deep - 0.06, 0.028, wood.lightened(0.06), true, UP, 0.007, 0)
	# a striped towel over its rail, on the door side
	var tx := x0 + w * 1.5
	k.m(SH.GILT)
	k.bar(s, Vector3(tx - 0.33, H0 - 0.1, Z0 - 0.035), Vector3(tx + 0.33, H0 - 0.1, Z0 - 0.035), 0.009, P["gold"], 7)
	for sg: float in [-1.0, 1.0]:
		k.bar(s, Vector3(tx + 0.3 * sg, H0 - 0.1, Z0 - 0.035), Vector3(tx + 0.3 * sg, H0 - 0.055, Z0 + 0.01), 0.007, P["gold"], 5, false)
	k.m(SH.CLOTH)
	for i in 5:
		var c: Color = P["cream"] if i % 2 == 0 else P["coral"]
		var x := tx - 0.12 + i * 0.056
		for e: Array in [[-0.049, 0.3], [-0.021, 0.2]]:
			var hang: float = e[1]
			k.bx(Vector3(x, H0 - 0.0905 - hang * 0.5, Z0 + float(e[0])), Vector3(0.056, hang, 0.008), c)
		k.bx(Vector3(x, H0 - 0.086, Z0 - 0.035), Vector3(0.056, 0.009, 0.036), c)


# Two taps on a brass pillar: holy water and fire water.
static func _taps(k, P: Dictionary) -> void:
	var s: SurfaceTool = k.s
	var at := Vector3(0.95, H1, -0.12)
	var g: Color = P["gold"]
	k.m(SH.GILT)
	k.lathe(s, [[0.1, -0.005, g], [0.1, 0.012], [0.075, 0.025], [0.045, 0.04], [0.036, 0.075], [0.036, 0.2], [0.05, 0.225], [0.05, 0.24], [0.0, 0.242, null, true]], 12, at)
	k.bar(s, at + Vector3(-0.19, 0.27, 0.0), at + Vector3(0.19, 0.27, 0.0), 0.036, g, 12)
	for sg: float in [-1.0, 1.0]:
		var x := sg * 0.125
		k.m(SH.GILT)
		k.torus(s, at + Vector3(sg * 0.188, 0.27, 0.0), Vector3.RIGHT, 0.034, 0.008, g, 12, 5)
		k.taper([at + Vector3(x, 0.265, -0.02), at + Vector3(x, 0.265, -0.085), at + Vector3(x, 0.25, -0.115), at + Vector3(x, 0.2, -0.125)], [0.016, 0.015, 0.014, 0.012], g, 7)
		k.lathe(s, [[0.0, 0.29, g], [0.018, 0.29, null, true], [0.012, 0.325], [0.012, 0.345]], 8, at + Vector3(x, 0.0, -0.045))
		k.m(SH.PAINT)
		var col: Color = P["cream"] if sg < 0.0 else P["red"]
		k.lathe(s, [[0.012, 0.34, col], [0.018, 0.36], [0.024, 0.43], [0.02, 0.48], [0.0, 0.495]], 9, at + Vector3(x, 0.0, -0.045))
		var top := at + Vector3(x, 0.5, -0.045)
		if sg < 0.0:
			k.halo(top + UP * 0.025, Vector3(0.0, 1.0, 0.3), 0.036, 0.006, g, 16)
		else:
			k.horns(Transform3D(Basis(), top - UP * 0.012), 0.06, P["horn"], 0.28, 6)
	k.box_shape(at + Vector3(0.0, 0.24, -0.03), Vector3(0.4, 0.5, 0.14))
	k.m(SH.CHROME)
	var tray := at + Vector3(0.0, 0.008, -0.17)
	k.cbox(s, tray, Vector3(0.42, 0.022, 0.13), 0.006, Color("#dde2e6"))
	k.m(SH.HORN)
	for i in 7:
		k.bx(tray + Vector3((i - 3) * 0.055, 0.012, 0.0), Vector3(0.012, 0.009, 0.1), P["wire"])


# ---------------------------------------------------------------- behind the counter

const WX := 2.31
const NICHE := -2.76
const FRONT := -2.38
const SIDE_X := 1.588


static func _back_bar(k, P: Dictionary, look: int) -> void:
	var s: SurfaceTool = k.s
	var wood: Color = (P["bar"] as Color).lightened(0.06)
	var mid := (NICHE + FRONT) * 0.5
	var deep := FRONT - NICHE
	k.m(BS.VARNISH)
	k.beam(Vector3(-WX - 0.03, 0.995, mid + 0.03), Vector3(WX + 0.03, 0.995, mid + 0.03), deep + 0.07, 0.07, P["top"], true, UP, 0.018)
	k.m(SH.WOOD)
	k.grp(s)
	k.quad(s, Vector3(-WX, F, NICHE + 0.03), Vector3(WX, F, NICHE + 0.03), Vector3(WX, 0.97, NICHE + 0.03), Vector3(-WX, 0.97, NICHE + 0.03), wood.darkened(0.3), Vector3.BACK, Vector2.ZERO, Vector2(WX * 2.0, 0.0), Vector2(WX * 2.0, 0.9), Vector2(0.0, 0.9))
	k.beam(Vector3(-WX, 0.135, mid + 0.01), Vector3(WX, 0.135, mid + 0.01), deep - 0.03, 0.04, wood, false, UP, 0.008, 0)
	k.box_shape(Vector3(0.0, 0.11, mid), Vector3(WX * 2.0, 0.09, deep - 0.03))
	k.beam(Vector3(-WX, 0.09, FRONT - 0.05), Vector3(WX, 0.09, FRONT - 0.05), 0.03, 0.09, wood.darkened(0.45), false, UP, 0.005, 0)
	k.beam(Vector3(-WX, 0.94, FRONT - 0.02), Vector3(WX, 0.94, FRONT - 0.02), 0.035, 0.06, wood.lightened(0.05), false, UP, 0.008, 0)
	var n := 5
	var w := WX * 2.0 / n
	for i in n + 1:
		var x := clampf(-WX + w * i, -WX + 0.02, WX - 0.02)
		k.beam(Vector3(x, 0.06, mid + 0.012), Vector3(x, 0.965, mid + 0.012), 0.045, deep - 0.012, wood.lightened(0.03), true, Vector3.BACK, 0.008, 0)
	for sg: float in [-1.0, 1.0]:      # (closes the crack beside the post)
		k.grp(s)
		k.quad(s, Vector3(2.28 * sg, F, -2.738), Vector3(2.4 * sg, F, -2.738), Vector3(2.4 * sg, 0.98, -2.738), Vector3(2.28 * sg, 0.98, -2.738), wood.darkened(0.2), Vector3.BACK)
	for i in n:
		var c := -WX + w * (i + 0.5)
		if i % 2 == 1:
			k.box_shape(Vector3(c, 0.55, mid), Vector3(w, 0.86, deep))
			var hw := w * 0.5 - 0.026
			for sg: float in [-1.0, 1.0]:
				var poly := PackedVector2Array([Vector2.ZERO, Vector2(hw - 0.004, 0.0), Vector2(hw - 0.004, 0.745), Vector2(0.0, 0.745)])
				k.m(SH.LOUVER)
				k._leaf(poly, Transform3D(Basis(), Vector3(c + 0.002 if sg > 0.0 else c - hw + 0.002, 0.16, FRONT - 0.052)), hw - 0.004, P["teal"])
				k.m(SH.GILT)
				k.blob(s, Vector3(c + sg * 0.035, 0.58, FRONT + 0.012), Vector3.ONE * 0.016, P["gold"], 4, 8)
			k.m(SH.WOOD)
		elif i == 2:
			k.beam(Vector3(c - w * 0.5 + 0.01, 0.54, mid + 0.01), Vector3(c + w * 0.5 - 0.01, 0.54, mid + 0.01), deep - 0.04, 0.028, wood.lightened(0.1), true, UP, 0.007, 0)
	# shelves of bottles in the outer arches, a brass rail before each
	var cols: Array = P["bottles"]
	for sg: float in [-1.0, 1.0]:
		for row in 3:
			var y: float = [1.44, 1.8, 2.15][row]
			var hw: float = [0.598, 0.598, 0.56][row]
			var c := Vector3(SIDE_X * sg, y, -2.655)
			k.m(SH.WOOD)
			k.beam(c + Vector3(-hw, -0.018, 0.0), c + Vector3(hw, -0.018, 0.0), 0.2, 0.034, P["top"], true, UP, 0.009, 0)
			k.m(SH.GILT)
			var zr := 0.088
			k.bar(s, c + Vector3(-hw, 0.055, zr), c + Vector3(hw, 0.055, zr), 0.0055, P["gold"], 5, false)
			for i in 3:
				k.bar(s, c + Vector3((i - 1) * hw * 0.62, -0.005, zr), c + Vector3((i - 1) * hw * 0.62, 0.055, zr), 0.0045, P["gold"], 4, false)
			var many: int = [10, 10, 5][row]
			var span: float = [1.06, 1.06, 0.64][row]
			for i in many:
				var id := int(sg + 1.0) * 50 + row * 11 + i
				var a := G.B.h(id * 3.7)
				var b := G.B.h(id * 7.9 + 2.0)
				var kind := int(a * 5.99)
				var big := 1.0
				if row == 2:
					kind = [4, 2, 4, 2, 4][i]
					big = 0.78 if i in [0, 4] else 0.95
				var col: Color = cols[int(b * 9.99)]
				var top := 0 if G.B.h(id * 1.3) < 0.55 else 1
				# (heaven's own on the left, hell's on the right)
				if (i + row * 2) % 5 == 2:
					top = 3 if sg < 0.0 else 2
					col = cols[5] if sg < 0.0 else cols[3]
				var label := [1, 2, 3, 4, 1, 0][int(G.B.h(id * 5.1) * 5.99)] as int
				if top >= 2:
					label = 3 if top == 3 else 2
				var cap: Color = P["horn"] if top == 2 else P["gold"] if top != 0 else Color("#c99a62")
				var x := (float(i) / (many - 1) - 0.5) * span
				k.bottle(c + Vector3(x + (a - 0.5) * 0.012, 0.0, -0.012 + (b - 0.5) * 0.03), kind, col.lightened(0.08 * a), label, top, cap, big)


# The drinks board, in the middle arch.
static func _drinks(k, P: Dictionary) -> void:
	var s: SurfaceTool = k.s
	var at := Vector3(0.0, 0.0, -2.7)
	var xf := Transform3D(Basis(), at)
	var path := S.K.arch(0.6, 1.24, 1.98, 0.35, 14)
	var poly := PackedVector2Array()
	for e: Array in path:
		poly.append(e[0])
	k.m(BS.SLATE)
	k.plate(poly, xf, -0.02, 0.0, P["slate"], P["slate"], false, func(_a, _b): return false)
	k.m(SH.WOOD)
	k.frame(path, [[-0.012, -0.03], [-0.012, 0.02], [0.004, 0.032, true], [0.05, 0.028], [0.062, 0.0, true], [0.062, -0.06, true]], xf, P["post"])
	k.beam(at + Vector3(-0.66, 1.215, 0.0), at + Vector3(0.66, 1.215, 0.0), 0.12, 0.05, P["post"], false, UP, 0.01)
	k.box_shape(at + Vector3(0.0, 1.76, -0.01), Vector3(1.3, 1.14, 0.09))
	k.m(BS.CHALK)
	var ink: Color = P["chalk"]
	var on := func(x: float, y: float) -> Transform3D: return Transform3D(Basis(), at + Vector3(x, y, 0.003))
	k.say("SPIRITS", on.call(0.0, 2.055), 0.125, P["chalk2"], 0.0, 0.1)
	k.stroke(on.call(0.0, 2.02), Vector2(-0.33, 0.0), Vector2(0.33, 0.008), 0.012, ink)
	var y := 1.885
	for e: Array in [["HOLY WATER", "FREE", "chalk3"], ["HELLFIRE", "ONE SOUL", "chalk2"], ["LIMBO ON ICE", "PAY LATER", "chalk"]]:
		k.say(e[0], on.call(-0.545, y), 0.066, ink, -1.0, 0.095, 0.17)
		k.say(e[1], on.call(0.545, y - 0.004), 0.06, P[e[2]], 1.0, 0.095, 0.17)
		y -= 0.135
	k.stroke(on.call(0.0, 1.545), Vector2(-0.5, 0.0), Vector2(0.5, 0.006), 0.009, ink.darkened(0.25))
	k.say("HAPPY HOUR", on.call(0.0, 1.43), 0.078, P["chalk3"], 0.0, 0.1)
	k.say("NEVER ENDS", on.call(0.0, 1.31), 0.078, P["chalk3"], 0.0, 0.1)


# Over the counter, between the trusses: who pays. (The game's own quarrel: it is always one round short of settled.)
static func _score(k, P: Dictionary) -> void:
	var s: SurfaceTool = k.s
	var c := Vector3(0.0, 2.79, 0.42)
	var hx := 0.86
	var hy := 0.36
	k.m(BS.SLATE)
	for sg: float in [-1.0, 1.0]:
		k.grp(s)
		k.quad(s, c + Vector3(-hx, -hy, 0.018 * sg), c + Vector3(hx, -hy, 0.018 * sg), c + Vector3(hx, hy, 0.018 * sg), c + Vector3(-hx, hy, 0.018 * sg), P["slate"], Vector3(0.0, 0.0, sg))
	k.m(SH.WOOD)
	for sg: float in [-1.0, 1.0]:
		k.beam(c + Vector3(-hx - 0.1, hy * sg, 0.0), c + Vector3(hx + 0.1, hy * sg, 0.0), 0.07, 0.06, P["post"], false, UP, 0.012)
		k.beam(c + Vector3((hx + 0.005) * sg, -hy, 0.0), c + Vector3((hx + 0.005) * sg, hy, 0.0), 0.06, 0.062, P["post"], false, Vector3.BACK, 0.012, 0)
	k.box_shape(c, Vector3(hx * 2.0 + 0.09, hy * 2.0 + 0.06, 0.07))
	var ink: Color = P["chalk"]
	var on := func(x: float, y: float) -> Transform3D: return Transform3D(Basis(), c + Vector3(x, y, 0.021))
	k.m(BS.CHALK)
	k.say("LOSER BUYS", on.call(0.0, 0.17), 0.125, ink, 0.0, 0.1)
	k.say("THE NEXT ROUND", on.call(0.0, 0.015), 0.105, ink, 0.0, 0.1)
	k.stroke(on.call(0.0, 0.0), Vector2(0.0, -0.05), Vector2(0.004, -0.31), 0.009, ink.darkened(0.3))
	for e: Array in [[-0.5, 2, "chalk3"], [0.34, 3, "chalk2"]]:
		var x: float = e[0]
		for g in 2:
			var many: int = 4 if g == 0 else e[1]
			for i in many:
				var j := G.B.h(x * 7.0 + g * 5.0 + i) - 0.5
				k.stroke(on.call(x + g * 0.21 + i * 0.038, -0.18), Vector2(0.006 * j, -0.085), Vector2(0.012 * j + 0.004, 0.08), 0.011, P[e[2]])
			if many == 4:
				k.stroke(on.call(x + 0.057, -0.18), Vector2(-0.085, -0.06), Vector2(0.085, 0.055), 0.011, P[e[2]])
	k.ring(Transform3D(Basis(Vector3.BACK, 0.12), c + Vector3(-0.67, -0.175, 0.045)), 0.085, 0.038, 0.0105, P["gold"])
	k.horns(Transform3D(Basis(), c + Vector3(0.16, -0.225, 0.03)), 0.12, P["red"], 0.3, 7)
	# (what the staff read)
	var back := Transform3D(Basis(UP, PI), c - Vector3(0.0, 0.0, 0.021))
	k.m(BS.CHALK)
	k.say("LAST CALL", back * Transform3D(Basis(), Vector3(0.0, 0.05, 0.0)), 0.17, P["chalk2"], 0.0, 0.1)
	k.say("JUDGMENT DAY", back * Transform3D(Basis(), Vector3(0.0, -0.2, 0.0)), 0.15, ink, 0.0, 0.1)


# ---------------------------------------------------------------- overhead

static func _overhead(k, P: Dictionary) -> void:
	var s: SurfaceTool = k.s
	# lamps under the trusses
	for z: float in [BS.LAMPS[0].y, BS.LAMPS[1].y]:
		for sx: float in [-1.0, 1.0]:
			var at := Vector3(BS.LAMPS[0].x * sx, 0.0, z)
			k.m(SH.PAINT)
			k.lathe(s, [[0.205, 2.44, P["gold"]], [0.21, 2.452], [0.2, 2.465, P["shade"], true], [0.17, 2.53], [0.1, 2.6], [0.05, 2.635], [0.03, 2.75]], 16, at)
			k.lathe(s, [[0.0, 2.6, P["cream"]], [0.09, 2.59], [0.165, 2.52], [0.205, 2.44]], 16, at)
			k.m(BS.BULB)
			k.lathe(s, [[0.0, 2.375, P["bulb"]], [0.045, 2.388], [0.066, 2.43], [0.06, 2.475], [0.035, 2.53]], 9, at)
			k.cyl_shape(at + UP * 2.56, 0.19, 0.24)
	# the fan, as the hotel's lobby has one
	var f := Vector3(0.0, 0.0, 1.45)
	var y := 3.3
	k.m(SH.GILT)
	k.bar(s, f + UP * (y + 0.06), f + UP * 4.02, 0.018, P["gold"], 6)
	k.m(SH.WOOD)
	k.beam(Vector3(-0.36, 3.92, 1.45), Vector3(0.36, 3.92, 1.45), 0.09, 0.08, P["beam"], false, UP, 0.012)
	k.m(SH.GILT, SH.FAN)
	k.lathe(s, [[0.0, y - 0.07, P["gold"]], [0.09, y - 0.06], [0.13, y - 0.02], [0.13, y + 0.02], [0.07, y + 0.07], [0.0, y + 0.08]], 12, f)
	for i in 5:
		var b := Basis(UP, TAU * i / 5.0)
		k.m(SH.GILT, SH.FAN)
		k.bx(f + b * Vector3(0.18, 0.0, 0.0) + UP * y, Vector3(0.16, 0.016, 0.05), P["gold"], b)
		k.m(SH.WOOD, SH.FAN)
		k.board(s, f + b * Vector3(0.55, 0.0, 0.0) + UP * y, Vector3(0.64, 0.022, 0.17), (P["deck"] as Color).lightened(0.1), b * Basis(Vector3.RIGHT, 0.2), 0.008)
	# glasses, heads down, in two racks over the counter
	for e: Array in [[-1.75, 5], [1.62, 5]]:
		var n: int = e[1]
		var cx: float = e[0]
		var step := 0.175
		var hw := n * step * 0.5
		k.m(SH.WOOD)
		for i in n + 1:
			var x := cx - hw + step * i
			k.beam(Vector3(x, 2.636, -0.36), Vector3(x, 2.636, 0.1), 0.05, 0.024, P["post"], false, UP, 0.006)
		for z: float in [-0.33, 0.07]:
			k.beam(Vector3(cx - hw - 0.05, 2.667, z), Vector3(cx + hw + 0.05, 2.667, z), 0.05, 0.04, P["beam"], false, UP, 0.009)
		k.box_shape(Vector3(cx, 2.65, -0.13), Vector3(hw * 2.0 + 0.1, 0.06, 0.46))
		k.m(SH.HORN)
		for sg: float in [-1.0, 1.0]:
			for z: float in [-0.33, 0.07]:
				k.bar(s, Vector3(cx + sg * hw * 0.8, 2.68, z), Vector3(cx + sg * hw * 0.8, 2.8, clampf(z, -0.06, 0.06)), 0.007, P["wire"], 5, false)
		for i in n:
			var x := cx - hw + step * (i + 0.5)
			for j in 2:
				var kind: int = [0, 1, 0, 2, 0][i]
				k.stem(Vector3(x, 2.654, -0.235 + j * 0.21), kind, -1.0, P["glass"], 1.22)


# Bulbs on a wire from post to post, in front and along both sides.
static func _bulbs(k, P: Dictionary) -> void:
	var s: SurfaceTool = k.s
	var spans := []
	var z := 2.85 + 0.125
	for e: Array in [[-3.85, -1.6], [-1.6, 1.6], [1.6, 3.85]]:
		spans.append([Vector3(e[0], 2.66, z), Vector3(e[1], 2.66, z)])
	for sx: float in [-1.0, 1.0]:
		for e: Array in [[2.85, 0.0], [0.0, -2.85]]:
			spans.append([Vector3((3.85 + 0.125) * sx, 2.66, e[0]), Vector3((3.85 + 0.125) * sx, 2.66, e[1])])
	for sp: Array in spans:
		var a: Vector3 = sp[0]
		var b: Vector3 = sp[1]
		var l := a.distance_to(b)
		var sag := 0.05 * l
		var at := func(t: float) -> Vector3: return a.lerp(b, t) - UP * sag * 4.0 * t * (1.0 - t)
		var line := []
		for i in 6:
			line.append(at.call(i / 5.0))
		k.m(SH.HORN)
		k.tube(s, line, 0.006, P["wire"], 4, false)
		var n := roundi(l / 0.42)
		for i in n:
			var p: Vector3 = at.call((i + 0.5) / n)
			k.m(SH.HORN)
			k.lathe(s, [[0.013, -0.035, P["wire"]], [0.013, 0.004], [0.0, 0.01]], 5, p)
			k.m(BS.BULB)
			k.lathe(s, [[0.0, -0.105, P["bulb"]], [0.024, -0.09], [0.031, -0.068], [0.013, -0.03]], 6, p)
