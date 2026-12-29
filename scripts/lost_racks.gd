# What stands in the barn of lost_pieces.gd (read its header): the big racks, the gallery's planks, rails, posts and stair, the
# claims counter, the hanging signs.
#
# A rack is made of bays about 2.1 m wide, shelf tops at 0.87, 2.4 and 4 m, and one can walk on all three. Under the lowest shelf there
# are 0.80 m: a demon fits, an angel doesn't. One bay has no lowest shelf: that is the way through for both teams. Some bays are closed
# by drawers, laced bundles or rolled carpets that belong to the rack; the open ones are for things that lie loose. A low board along
# the middle parts the two sides of the lowest shelf, and stops at 1.62 m, so one sees over it into the next street.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const W = preload("res://scripts/well_done_shapes.gd")
const Barn = preload("res://scripts/lost_barn.gd")

const RACK := Vector3(13.0, 4.0, 1.6)
const TOPS := [0.87, 2.4, 4.0]
const SHELF := 0.07
const BAY := 2.1
const MID := 1.62                 # the middle board's top
# One letter a bay, the lowest shelf then the middle one: . open, E the way through, d drawers, b bundles, r rolled carpets, t a trunk's
# worth of small drawers. Repeated or cut to the number of bays.
const FILLED := [["d.E.b.", ".r..d."], [".bE..d", "d...b."], ["..rE.d", ".b.d.r"], ["d...E.", "..b..."], ["d...E.", "..b..."]]
const RACKS := ["Drawers first", "Bundles first", "Carpets first", "Mostly open", "Mostly open, an old box on it"]
const BOXED := 4                  # the look with the box: one rack of the whole hall has it
const BOX := Vector3(0.62, 0.4, 0.43)
const COUNTER := Vector3(7.0, 1.3, 0.96)
const COUNTER_TOP := 1.1
const CRAWL := [-2.62, -2.0]      # the way under the counter, demons only
const CRAWL_H := 0.86
const BELL := Vector3(1.55, COUNTER_TOP, 0.1)
const STAIR := Vector3(1.5, 4.0, 5.4)
const STEPS := 20
const SIGN := Vector3(3.2, 2.0, 0.12)
const BOARD := 0.86
const SIGNS := ["Lost Sleep", "Lost Appetite", "Lost Youth", "Lost Battles", "Lost at Sea", "Lost Way", "Claims", "Sorting", "Lost Chord", "Lost Marbles", "Lost Keys", "Lost Temper", "Lost Socks"]
const PAINTS := [Color(0.2, 0.27, 0.5, 1.0), Color(0.78, 0.36, 0.13, 1.0), Color(0.86, 0.62, 0.12, 1.0), Color(0.5, 0.12, 0.12, 1.0), Color(0.1, 0.4, 0.5, 1.0), Color(0.16, 0.38, 0.22, 1.0),
	Color(0.13, 0.14, 0.16, 1.0), Color(0.12, 0.3, 0.27, 1.0), Color(0.4, 0.22, 0.42, 1.0), Color(0.2, 0.3, 0.42, 1.0), Color(0.36, 0.3, 0.2, 1.0), Color(0.62, 0.13, 0.1, 1.0), Color(0.32, 0.36, 0.42, 1.0)]

const HONEY := Barn.HONEY
const HONEY_DARK := Barn.HONEY_DARK
const LIME := Barn.LIME
const RED := Barn.RED
const BRASS := Color(0.93, 0.74, 0.33, 0.2)
const IRON := Color(0.15, 0.15, 0.16, 0.45)
const PAPER := Color(0.87, 0.78, 0.58, 1.0)
const CARD := Color(0.6, 0.48, 0.355, 1.0)


# ---------------------------------------------------------------- the rack

static func bays(w: float) -> int:
	return maxi(1, roundi((w - 0.12) / BAY))


static func filled(look: int, level: int, i: int) -> String:
	var row: String = FILLED[look % FILLED.size()][level]
	return row[i % row.length()]


static func rack(k: Dictionary, w: float, look: int) -> void:
	var tb := FK.s(k, "lf_timber")
	var n := bays(w)
	var bw := (w - 0.12) / n
	var hd := RACK.z * 0.5
	for i in n + 1:
		var x := -w * 0.5 + 0.06 + bw * i
		for sg: float in [-1.0, 1.0]:
			F.board(tb, Vector3(x, 1.965, sg * (hd - 0.06)), Vector3(0.12, 3.93, 0.12), HONEY, 1, 0.01, 0.014)
		for t: float in TOPS:   # what the shelves lie on
			F.board(tb, Vector3(x, t - SHELF - 0.06, 0), Vector3(0.07, 0.12, RACK.z - 0.24), HONEY_DARK, 2, 0.006, 0.0)
		if i == 0 or i == n:   # a cross at each end, over the heads
			for sg: float in [-1.0, 1.0]:
				Barn.beam(tb, Vector3(x + sg * 0.018, 2.44, -sg * (hd - 0.12)), Vector3(x + sg * 0.018, 3.78, sg * (hd - 0.12)), 0.03, 0.1, HONEY_DARK, 0.0)
	for lv in 3:
		var y: float = TOPS[lv] - SHELF * 0.5
		var runs := [[0, n]]
		if lv == 0:
			runs = []
			var a := 0
			for i in n + 1:
				if i == n or filled(look, 0, i) == "E":
					if i > a:
						runs.append([a, i])
					a = i + 1
		for r: Array in runs:
			for j in 5:
				var z := -hd + 0.155 + j * 0.3225
				var x0: float = -w * 0.5 + bw * r[0] + (0.0 if r[0] == 0 else 0.03)
				var x1: float = -w * 0.5 + 0.12 + bw * r[1] - (0.0 if r[1] == n else 0.03)
				var cut: float = -w * 0.5 + 0.06 + bw * (r[0] + 1 + (j * 2 + lv) % maxi(int(r[1]) - int(r[0]) - 1, 1)) if int(r[1]) - int(r[0]) > 1 else x1
				for q: Array in [[x0, cut], [cut, x1]]:
					if q[1] - q[0] > 0.1:
						F.board(tb, Vector3((q[0] + q[1]) * 0.5, y + 0.0015 * ((j * 7 + lv) % 3), z), Vector3(q[1] - q[0] - 0.004, SHELF, 0.314), HONEY.lerp(HONEY_DARK, 0.12 * ((j * 3 + lv) % 4)), 0, 0.008, 0.014 if j in [0, 4] else 0.0)
	for i in n:
		var x := -w * 0.5 + 0.06 + bw * (i + 0.5)
		for lv in 2:
			var what := filled(look, lv, i)
			var y0: float = TOPS[lv]
			var room := Vector3(bw - 0.12, TOPS[lv + 1] - SHELF - 0.12 - y0, RACK.z - 0.1)
			if what == "." and lv == 0:   # the low board between the two sides
				for j in 3:
					F.board(tb, Vector3(x, y0 + 0.125 + j * 0.25, 0), Vector3(bw - 0.07, 0.242, 0.03), HONEY_DARK, 0, 0.006, 0.0)
			elif what == "d":
				_drawers(k, Vector3(x, y0, 0), room, look * 7 + i * 3 + lv)
			elif what == "b":
				_bundles(k, Vector3(x, y0, 0), room, look * 5 + i * 2 + lv)
			elif what == "r":
				_rolls(k, Vector3(x, y0, 0), room, look * 3 + i + lv)
			if what != "E":
				for sg: float in [-1.0, 1.0]:   # claim tags, on the shelf's edge and nowhere else
					if (i * 3 + lv * 2 + look + int(sg)) % 4 != 0:
						_tag(k, Vector3(x + 0.55 * sin(i * 2.1 + lv + sg), y0 - 0.012, sg * (hd + 0.004)), sg, 0.12 * sin(i * 5.3 + lv * 1.7 + sg))
	if look == BOXED:
		_old_box(k, Transform3D(Basis(Vector3.UP, PI), box_at(w)))


# Where the old box stands: the middle shelf (an eye's height or a little more), the middle of its second bay, near the front, which is the rack's -z.
static func box_at(w: float) -> Vector3:
	var n := bays(w)
	var bw := (w - 0.12) / n
	return Vector3(-w * 0.5 + 0.06 + bw * (mini(1, n - 1) + 0.5), TOPS[1], -(RACK.z - BOX.z) * 0.5 + 0.045)


# A box of brown board in a frame of wood, with a lid and string round it, that nobody ever came for. It stands square to its shelf like all that
# belongs to a rack (loose things lie a little askew), and it is solid (rack_solids). `xf`: the middle of its foot, its label along +z.
static func _old_box(k: Dictionary, xf: Transform3D) -> void:
	var cd := FK.s(k, "lf_card")
	var tb := FK.s(k, "lf_timber")
	var ink := FK.s(k, "lf_lacquer_small")
	var b := xf.basis
	F.board(tb, xf * Vector3(0, 0.018, 0), Vector3(0.602, 0.036, 0.42), HONEY_DARK, 0, 0.005, 0.008, b)
	F.board(cd, xf * Vector3(0, 0.17, 0), Vector3(0.578, 0.28, 0.398), CARD, 1, 0.003, 0.0, b)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			F.board(tb, xf * Vector3(sx * 0.2785, 0.1705, sz * 0.1875), Vector3(0.036, 0.277, 0.036), HONEY_DARK, 1, 0.004, 0.007, b)
		F.board(tb, xf * Vector3(sx * 0.299, 0.215, 0), Vector3(0.022, 0.032, 0.17), HONEY, 2, 0.006, 0.0, b)   # (to lift it by)
		# the string, tight from the lid's rim to the foot
		var line := []
		for p: Vector2 in [Vector2(0.2095, 0.0), Vector2(0.2175, 0.306), Vector2(0.2175, 0.394), Vector2(0.209, 0.4035), Vector2(-0.209, 0.4035), Vector2(-0.2175, 0.394), Vector2(-0.2175, 0.306), Vector2(-0.2095, 0.0)]:
			line.append(xf * Vector3(sx * 0.2325, p.y, p.x))
		FK.sweep(FK.s(k, "lf_rope"), line, F._same(0.0042, line.size()), Color(0.8, 0.72, 0.55, 1.0), 5, 0.3, b.x, false)
	F.board(cd, xf * Vector3(0, 0.3525, 0), Vector3(0.62, 0.095, 0.43), CARD.lightened(0.08), 1, 0.005, 0.016, b)
	# its label, pasted on by hand
	var at := xf * Transform3D(Basis(Vector3.BACK, 0.012), Vector3(0, 0.1695, 0.2))
	F.board(cd, at.origin, Vector3(0.4, 0.222, 0.004), Color(0.94, 0.88, 0.73, 1.0), 1, 0.001, 0.014, at.basis)
	var z := 0.0032
	var black := Color(0.14, 0.12, 0.11, 1.0)
	W.word(ink, "LOST PROPERTY OFFICE", at, Vector3(0, 0.082, z), 0.0185, black, 0.34)
	Barn.face(ink, at, Rect2(-0.17, 0.0605, 0.34, 0.0028), z, black)
	W.word(ink, "BOX 27", at, Vector3(0, 0.0, z), 0.088, black, 0.35)
	W.word(ink, "One bell", at, Vector3(0, -0.081, z), 0.024, black, 0.34)


# A paper tag on a string, hanging down from `at` on a face looking along sg * z.
static func _tag(k: Dictionary, at: Vector3, sg: float, lean: float) -> void:
	var st := FK.s(k, "lf_lacquer_small")
	var xf := Transform3D(Basis(Vector3.UP, 0.0 if sg > 0.0 else PI) * Basis(Vector3.BACK, lean), at)
	var pts := [Vector2(-0.045, -0.24), Vector2(0.045, -0.24), Vector2(0.045, -0.09), Vector2(0.022, -0.062), Vector2(-0.022, -0.062), Vector2(-0.045, -0.09)]
	Barn.shape(st, xf, pts, 0.008, PAPER)
	pts.reverse()
	Barn.shape(st, xf * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), pts.map(func(p: Vector2) -> Vector2: return Vector2(-p.x, p.y)), -0.0077, PAPER.darkened(0.2))   # (its two sides lie together: no slit to look into)
	Barn.face(st, xf, Rect2(-0.0025, -0.075, 0.005, 0.075), 0.0095, Color(0.5, 0.36, 0.22, 1.0))
	Barn.face(st, xf * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), Rect2(-0.0025, -0.075, 0.005, 0.075), -0.0092, Color(0.5, 0.36, 0.22, 1.0))
	for i in 3:
		Barn.face(st, xf, Rect2(-0.03, -0.2 + i * 0.03, 0.06 - 0.018 * (i % 2), 0.006), 0.0092, Color(0.3, 0.26, 0.24, 1.0))


# A small block on a face, its middle and size: the front, its beveled rim and the four sides, 18 triangles (a board() has 44, half of them unseen).
static func _plate(st: SurfaceTool, mid: Vector3, size: Vector3, col: Color, bevel: float, bas: Basis, seed: float) -> void:
	var h := size * 0.5
	var ring := func(x: float, y: float, z: float) -> Array:
		return [Vector2(-x, -y), Vector2(x, -y), Vector2(x, y), Vector2(-x, y)].map(func(p: Vector2) -> Array: return [mid + bas * Vector3(p.x, p.y, z), col, p + Vector2(z, z)])
	var a: Array = ring.call(h.x - bevel, h.y - bevel, h.z)
	var b: Array = ring.call(h.x, h.y, h.z - bevel)
	var c: Array = ring.call(h.x, h.y, -h.z)
	FK.grp(st, fposmod(seed * 0.137, 1.0))
	FK.quad(st, a[0], a[1], a[2], a[3], bas.z)
	for i in 4:
		var n: Vector3 = bas * [Vector3.DOWN, Vector3.RIGHT, Vector3.UP, Vector3.LEFT][i]
		FK.grp(st, fposmod(seed * 0.137, 1.0))
		FK.quad(st, a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i], n + bas.z)
		FK.grp(st, fposmod(seed * 0.137, 1.0))
		FK.quad(st, b[i], b[(i + 1) % 4], c[(i + 1) % 4], c[i], n)


# A block of drawers that fills its bay, the same from both sides.
static func _drawers(k: Dictionary, at: Vector3, room: Vector3, seed: int) -> void:
	var tb := FK.s(k, "lf_timber")
	var pt := FK.s(k, "lf_lacquer")
	var h := room.y - 0.03
	var col: Color = [Color(0.27, 0.36, 0.31, 1.0), Color(0.36, 0.25, 0.17, 1.0), Color(0.25, 0.32, 0.42, 1.0)][seed % 3]
	F.board(tb, at + Vector3(0, h * 0.5, 0), Vector3(room.x, h, room.z - 0.06), HONEY_DARK, 1, 0.01, 0.0)
	var nx := 4
	var ny := 4
	for sg: float in [-1.0, 1.0]:
		var bas := Basis(Vector3.UP, 0.0 if sg > 0.0 else PI)
		for i in nx:
			for j in ny:
				var w := (room.x - 0.07) / nx
				var hh := (h - 0.07) / ny
				var out := 0.0 if (i * 5 + j * 3 + seed + int(sg)) % 11 != 0 else 0.06   # (one that was never shut)
				var c := Vector3(-room.x * 0.5 + 0.035 + w * (i + 0.5), 0.035 + hh * (j + 0.5), (room.z - 0.06) * 0.5 + 0.008 + out * 0.5)
				_plate(pt, at + bas * c, Vector3(w - 0.022, hh - 0.022, 0.026 + out), col.lightened(0.04 * ((i + j * 2) % 3)), 0.006, bas, seed + i * 7.0 + j * 3.0)
				var f := at + bas * (c + Vector3(0, -0.01, 0.013 + out * 0.5))
				_plate(FK.s(k, "lf_brass"), f + bas * Vector3(0, 0, 0.012), Vector3(0.1, 0.028, 0.024), BRASS, 0.009, bas, 1.0)
				Barn.face(FK.s(k, "lf_lacquer_small"), Transform3D(bas, f), Rect2(-0.045, 0.04, 0.09, 0.045), 0.0016, PAPER)


# Canvas bundles, corded both ways, filling a bay.
static func _bundles(k: Dictionary, at: Vector3, room: Vector3, seed: int) -> void:
	var cv := FK.s(k, "lf_canvas")
	var rp := FK.s(k, "lf_rope")
	var cols := [Color(0.72, 0.65, 0.5, 1.0), Color(0.5, 0.52, 0.42, 1.0), Color(0.62, 0.47, 0.34, 1.0), Color(0.46, 0.5, 0.56, 1.0)]
	for i in 3:
		var hh: float = [0.56, 0.62, 0.0][i]
		var c := Vector3((i - 0.5) * room.x * 0.5, hh * 0.5, 0)
		var s := Vector3(room.x * 0.5 - 0.03, hh, room.z - 0.12)
		if i == 2:
			s = Vector3(room.x * 0.72, 0.5, room.z - 0.24)
			c = Vector3(0.05 * sin(seed * 1.7), 0.56 + 0.29, 0.02)
		FK.chunk(cv, at + c, s, 0.13, cols[(seed + i) % 4], Basis(Vector3.UP, 0.02 * sin(seed + i * 2.0)), fposmod(seed * 0.37 + i * 0.21, 1.0), 3, 0.02)
		for q: Array in [[-0.27, true], [0.27, true], [0.0, false]]:   # cords
			var ring := []
			var off: float = q[0] * (s.x if q[1] else 1.0)
			var a := s.z * 0.5 if q[1] else s.x * 0.5
			var b := s.y * 0.5
			for t in 13:
				var ang := TAU * t / 12.0
				var e := Vector2(signf(cos(ang)) * pow(absf(cos(ang)), 0.32) * (a + 0.004), signf(sin(ang)) * pow(absf(sin(ang)), 0.32) * (b + 0.004))
				ring.append(at + c + (Vector3(off, e.y, e.x) if q[1] else Vector3(e.x, e.y, off)))
			FK.sweep(rp, ring, F._same(0.011, 13), Color(0.78, 0.68, 0.48, 1.0), 5, 0.3, Vector3.RIGHT if q[1] else Vector3.BACK, false)


# Rolled carpets, ends out.
static func _rolls(k: Dictionary, at: Vector3, room: Vector3, seed: int) -> void:
	var cv := FK.s(k, "lf_canvas")
	var cols := [Color(0.55, 0.16, 0.15, 1.0), Color(0.16, 0.27, 0.43, 1.0), Color(0.72, 0.55, 0.25, 1.0), Color(0.23, 0.38, 0.3, 1.0), Color(0.52, 0.34, 0.5, 1.0)]
	var r := room.x / 8.0 - 0.004
	for i in 7:
		var row := 0 if i < 4 else 1
		var x: float = -room.x * 0.5 + r + 0.004 + (r * 2.0 + 0.004) * (i if row == 0 else i - 4 + 0.5)
		var c := at + Vector3(x, r + row * r * 1.74, 0.03 * sin(seed + i * 1.9))
		var col: Color = cols[(seed + i * 2) % 5]
		var half := room.z * 0.5 - 0.06 - 0.05 * absf(sin(i * 2.3 + seed))
		FK.into(cv, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c), func(t: SurfaceTool) -> void:
			var end := [[0.0, 0.03, 0.55], [r * 0.34, 0.0, 0.3], [r * 0.62, 0.004, -0.18], [r * 0.66, 0.0, 0.35], [r * 0.94, 0.0, -0.1]]
			var shade := func(d: float) -> Color: return col.darkened(d) if d > 0.0 else col.lightened(-d)
			var prof := []
			for e: Array in end:
				prof.append([e[0], -half + float(e[1]), shade.call(e[2])])
			prof.append_array([[r, -half + 0.012, col], [r, -half * 0.62, col, true], [r, -half * 0.56, LIME.darkened(0.06)], [r, half * 0.56, LIME.darkened(0.06)], [r, half * 0.62, col], [r, half - 0.012, col, true]])
			end.reverse()
			for e: Array in end:
				prof.append([e[0], half - float(e[1]), shade.call(e[2])])
			FK.turn(t, prof, 14, fposmod(seed * 0.3 + i * 0.17, 1.0)))


static func rack_solids(w: float, look: int) -> Array:
	var out := []
	var n := bays(w)
	var bw := (w - 0.12) / n
	var hd := RACK.z * 0.5
	for i in n + 1:
		var x := -w * 0.5 + 0.06 + bw * i
		for sg: float in [-1.0, 1.0]:
			out.append(Barn._box(x - 0.06, x + 0.06, 0, 3.93, sg * hd, sg * (hd - 0.12)))
	for lv in 3:
		var t: float = TOPS[lv]
		var a := 0
		for i in n + 1:
			if i == n or (lv == 0 and filled(look, 0, i) == "E"):
				if i > a:
					out.append(Barn._box(-w * 0.5 + bw * a + (0.0 if a == 0 else 0.03), -w * 0.5 + 0.12 + bw * i - (0.0 if i == n else 0.03), t - SHELF, t, -hd, hd))
				a = i + 1
	for i in n:
		var x := -w * 0.5 + 0.06 + bw * (i + 0.5)
		for lv in 2:
			var what := filled(look, lv, i)
			var y0: float = TOPS[lv]
			var top: float = TOPS[lv + 1] - SHELF
			if what == "." and lv == 0:
				out.append(Barn._box(x - bw * 0.5, x + bw * 0.5, y0, MID, -0.02, 0.02))
			elif what == "d":
				out.append(Barn._box(x - bw * 0.5 + 0.06, x + bw * 0.5 - 0.06, y0, top, -hd + 0.06, hd - 0.06))
			elif what in ["b", "r"]:
				out.append(Barn._box(x - bw * 0.5 + 0.06, x + bw * 0.5 - 0.06, y0, y0 + (1.1 if what == "b" else 0.88), -hd + 0.09, hd - 0.09))
	if look == BOXED:
		var at := box_at(w)
		out.append(Barn._box(at.x - BOX.x * 0.5, at.x + BOX.x * 0.5, at.y, at.y + BOX.y, at.z - BOX.z * 0.5, at.z + BOX.z * 0.5))
	return out


# ---------------------------------------------------------------- the gallery

static func deck(k: Dictionary, w: float, d: float) -> void:   # planks along x, 0.3 m thick with its joists
	var tb := FK.s(k, "lf_timber")
	var pl := FK.s(k, "lf_roof")
	var c := func(x: float, z: float, y: float) -> Array: return [Vector3(x, y, z), Color(0.71, 0.55, 0.37, 1.0), Vector2(x + 30.0, z + 30.0)]
	var hx := w * 0.5
	var hz := d * 0.5
	FK.grp(pl, 0.3)
	FK.quad(pl, c.call(-hx, -hz, 0.3), c.call(hx, -hz, 0.3), c.call(hx, hz, 0.3), c.call(-hx, hz, 0.3), Vector3.UP)
	FK.grp(pl, 0.6)
	FK.quad(pl, c.call(-hx, -hz, 0.245), c.call(hx, -hz, 0.245), c.call(hx, hz, 0.245), c.call(-hx, hz, 0.245), Vector3.DOWN)
	for sg: float in [-1.0, 1.0]:
		F.board(tb, Vector3(0, 0.145, sg * (hz - 0.035)), Vector3(w, 0.29, 0.07), HONEY, 0, 0.01, 0.014)
		F.board(tb, Vector3(sg * (hx - 0.035), 0.145, 0), Vector3(0.07, 0.289, d - 0.14), HONEY, 2, 0.01, 0.014)
	var n := maxi(1, roundi(w / 0.95))
	for i in range(1, n):
		F.board(tb, Vector3(-hx + w * i / n, 0.135, 0), Vector3(0.09, 0.22, d - 0.14), HONEY_DARK, 2, 0.008, 0.0)


static func rail(k: Dictionary, w: float) -> void:
	var tb := FK.s(k, "lf_timber")
	var n := maxi(1, roundi(w / 1.6))
	for i in n + 1:
		F.board(tb, Vector3(clampf(-w * 0.5 + w * i / n, -w * 0.5 + 0.045, w * 0.5 - 0.045), 0.475, 0), Vector3(0.09, 0.95, 0.09), HONEY, 1, 0.01, 0.012)
	F.board(tb, Vector3(0, 0.975, 0), Vector3(w, 0.055, 0.13), HONEY, 0, 0.012, 0.014)
	for y: float in [0.13, 0.42, 0.7]:
		F.board(tb, Vector3(0, y, 0), Vector3(w - 0.02, 0.11 if y > 0.2 else 0.16, 0.035), LIME if y > 0.2 else HONEY_DARK, 0, 0.006, 0.0)


const POSTS := ["Plain", "With a lamp on its front"]

static func post(k: Dictionary, h: float, look := 0) -> void:
	var tb := FK.s(k, "lf_timber")
	F.board(tb, Vector3(0, h * 0.5 + 0.04, 0), Vector3(0.2, h - 0.08, 0.2), HONEY, 1, 0.014, 0.016)
	F.board(FK.s(k, "lf_floor"), Vector3(0, 0.06, 0), Vector3(0.32, 0.12, 0.32), Barn.CONCRETE.lightened(0.08), 0, 0.012, 0.0)
	for d: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		Barn.beam(tb, d * 0.08 + Vector3.UP * (h - 0.75), d * 0.72 + Vector3.UP * (h - 0.05), 0.1, 0.12, HONEY, 0.0)
	if look == 1:   # an old barn lamp: an iron arm, a green enamel dish, a warm bulb (its light is a lamp of the map's own)
		var ir := FK.s(k, "lf_iron")
		F.board(ir, Vector3(0, h - 0.82, 0.106), Vector3(0.09, 0.2, 0.012), Color(0.15, 0.15, 0.16, 0.45), 1, 0.003, 0.0)
		FK.sweep(ir, [Vector3(0, h - 0.82, 0.1), Vector3(0, h - 0.7, 0.24), Vector3(0, h - 0.68, 0.38), Vector3(0, h - 0.76, 0.45), Vector3(0, h - 0.86, 0.45)], [0.012, 0.012, 0.012, 0.012, 0.012], Color(0.15, 0.15, 0.16, 0.45), 6)
		var hang := Transform3D(Basis(), Vector3(0, h - 1.04, 0.45))
		FK.into(FK.s(k, "lf_lacquer"), hang, func(st: SurfaceTool) -> void:
			var green := Color(0.13, 0.3, 0.24, 1.0)
			var white := Color(0.93, 0.9, 0.82, 1.0)
			FK.turn(st, [[0.225, 0.0, green], [0.215, 0.012], [0.075, 0.085], [0.042, 0.1], [0.036, 0.185], [0.0, 0.195]], 20, 0.4)
			FK.turn(st, [[0.0, 0.08, white], [0.07, 0.078], [0.212, 0.008], [0.225, 0.0]], 20, 0.4))
		FK.into(FK.s(k, "lf_bulb"), hang, func(st: SurfaceTool) -> void:
			FK.turn(st, [[0.0, -0.04, Color(1.0, 0.82, 0.5, 1.0)], [0.032, -0.03], [0.047, 0.0], [0.036, 0.036], [0.02, 0.07]], 12, 0.2))


# One flight, 4 m up, climbing toward -z; boarded in below.
static func stair(k: Dictionary) -> void:
	var tb := FK.s(k, "lf_timber")
	var pt := FK.s(k, "lf_paint")
	var hw := STAIR.x * 0.5
	var hz := STAIR.z * 0.5
	var go := STAIR.z / STEPS
	var up := STAIR.y / STEPS
	for i in STEPS:
		var z := hz - go * i
		F.board(tb, Vector3(0, up * (i + 1) - 0.022, z - go * 0.5 + 0.012), Vector3(STAIR.x - 0.14, 0.044, go + 0.03), HONEY if i % 3 else HONEY.lerp(HONEY_DARK, 0.3), 0, 0.008, 0.012)
		Barn.face(tb, Transform3D(Basis(), Vector3(0, 0, z - 0.012)), Rect2(-hw + 0.07, up * i, STAIR.x - 0.14, up - 0.044), 0.0, HONEY_DARK)
	var slope := atan2(STAIR.y, STAIR.z)
	for sg: float in [-1.0, 1.0]:
		var side := Transform3D(Basis(Vector3.UP, sg * PI * 0.5), Vector3(sg * (hw - 0.07), 0, 0))
		var pts := [Vector2(sg * -hz, 0.0), Vector2(sg * hz, 0.0), Vector2(sg * hz, STAIR.y - 0.12)] if sg > 0.0 else [Vector2(-hz, 0.0), Vector2(hz, 0.0), Vector2(-hz, STAIR.y - 0.12)]
		Barn.shape(pt, side, pts, 0.0, RED, Vector2(8.0, 0.0), 0.2)
		var bas := Basis(Vector3.RIGHT, slope)
		F.board(tb, Vector3(sg * (hw - 0.035), STAIR.y * 0.5 - 0.02, 0) + bas * Vector3(0, -0.02, 0), Vector3(0.07, 0.3, Vector2(STAIR.y, STAIR.z).length() - 0.1), HONEY, 2, 0.01, 0.012, bas)
		F.board(tb, Vector3(sg * (hw - 0.035), STAIR.y * 0.5 + 0.93, 0), Vector3(0.09, 0.06, Vector2(STAIR.y, STAIR.z).length() - 0.16), HONEY, 2, 0.012, 0.014, bas)
		for i in 5:
			var t := (i + 0.12) / 4.24
			F.board(tb, Vector3(sg * (hw - 0.035), STAIR.y * t + 0.45, hz - STAIR.z * t), Vector3(0.062, 0.95, 0.07), HONEY, 1, 0.008, 0.0)   # (a hair thinner than the board they stand in)
	Barn.face(pt, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -hz + 0.02)), Rect2(-hw + 0.07, 0.0, STAIR.x - 0.14, STAIR.y - 0.03), 0.0, RED, Vector2(4.0, 0.0), 0.3)


static func stair_solids() -> Array:
	var hw := STAIR.x * 0.5
	var hz := STAIR.z * 0.5
	var out := [Barn._hull([Vector3(-hw, 0, hz + 0.18), Vector3(hw, 0, hz + 0.18), Vector3(-hw, 0, -hz), Vector3(hw, 0, -hz), Vector3(-hw, STAIR.y, -hz), Vector3(hw, STAIR.y, -hz)])]
	for sg: float in [-1.0, 1.0]:
		var pts := []
		for x: float in [sg * hw, sg * (hw - 0.07)]:
			pts.append_array([Vector3(x, 0, hz), Vector3(x, 0.95, hz), Vector3(x, STAIR.y - 0.3, -hz), Vector3(x, STAIR.y + 0.95, -hz)])
		out.append(Barn._hull(pts))
	return out


# ---------------------------------------------------------------- the claims counter

static func counter(k: Dictionary) -> void:
	var tb := FK.s(k, "lf_timber")
	var pt := FK.s(k, "lf_paint")
	var br := FK.s(k, "lf_brass")
	var hw := COUNTER.x * 0.5
	var hd := 0.42
	var body := COUNTER_TOP - 0.07
	for r: Array in [[-hw + 0.05, CRAWL[0]], [CRAWL[1], hw - 0.05]]:
		var w: float = r[1] - r[0]
		var mid: float = (r[0] + r[1]) * 0.5
		for sd: float in [0.0, PI]:
			var xf := Transform3D(Basis(Vector3.UP, sd), Vector3(mid, 0, 0))
			Barn.face(pt, xf, Rect2(-w * 0.5, 0, w, body), hd, RED if sd == 0.0 else HONEY_DARK.lightened(0.1), Vector2(6.0, 0.0), 0.3)
			var n := maxi(1, roundi(w / 1.1))
			for i in n + 1:
				var x := clampf(-w * 0.5 + w * i / n, -w * 0.5 + 0.05, w * 0.5 - 0.05)
				F.board(tb, xf * Vector3(x, body * 0.5, hd + 0.012), Vector3(0.1, body, 0.045), HONEY, 1, 0.008, 0.012, xf.basis)
			for y: float in [0.1, body - 0.08]:
				F.board(tb, xf * Vector3(0, y, hd + 0.008), Vector3(w - 0.006, 0.2 if y < 0.5 else 0.14, 0.034), HONEY, 0, 0.008, 0.012, xf.basis)
		for sg: float in [-1.0, 1.0]:
			Barn.face(pt, Transform3D(Basis(Vector3.UP, sg * PI * 0.5), Vector3(mid + sg * (w * 0.5 - 0.006), 0, 0)), Rect2(-hd, 0, hd * 2.0, body), 0.0, RED, Vector2(3.0, 0.0), 0.5)   # (behind the ends of the posts and rails)
	Barn.face(tb, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3((CRAWL[0] + CRAWL[1]) * 0.5, CRAWL_H + 0.004, 0)), Rect2((CRAWL[0] - CRAWL[1]) * 0.5, -hd, CRAWL[1] - CRAWL[0], hd * 2.0), 0.0, HONEY_DARK)
	for sg: float in [-1.0, 1.0]:
		F.board(tb, Vector3((CRAWL[0] + CRAWL[1]) * 0.5, (CRAWL_H + body) * 0.5, sg * (hd - 0.01)), Vector3(CRAWL[1] - CRAWL[0] + 0.01, body - CRAWL_H, 0.06), HONEY, 0, 0.006, 0.0)
	for i in 3:   # the top: three wide boards, dished by elbows
		F.board(tb, Vector3(0, COUNTER_TOP - 0.035, (i - 1) * 0.322), Vector3(COUNTER.x, 0.07, 0.316), HONEY.lerp(HONEY_DARK, 0.12 * i), 0, 0.014, 0.02)
	FK.sweep(br, [Vector3(CRAWL[1] + 0.2, 0.2, hd + 0.13), Vector3(hw - 0.15, 0.2, hd + 0.13)], [0.024, 0.024], BRASS, 12)   # the foot rail
	for x: float in [CRAWL[1] + 0.35, 0.7, hw - 0.3]:
		FK.sweep(br, [Vector3(x, 0.2, hd + 0.02), Vector3(x, 0.2, hd + 0.13)], [0.016, 0.016], BRASS, 8)
	# the card beside the bell
	var card := Transform3D(Basis(Vector3.UP, 0.18) * Basis(Vector3.RIGHT, -0.32), BELL + Vector3(0.42, 0.0, 0.05))
	F.board(FK.s(k, "lf_lacquer"), card * Vector3(0, 0.1, 0), Vector3(0.34, 0.2, 0.012), LIME, 0, 0.003, 0.0, card.basis)
	F.board(FK.s(k, "lf_lacquer"), card * Vector3(0, 0.08, -0.05), Vector3(0.05, 0.17, 0.008), LIME.darkened(0.2), 0, 0.002, 0.0, card.basis * Basis(Vector3.RIGHT, 0.6))
	W.word(FK.s(k, "lf_lacquer_small"), "RING FOR", card, Vector3(0, 0.138, 0.0066), 0.036, Color(0.13, 0.12, 0.12, 1.0), 0.28)
	W.word(FK.s(k, "lf_lacquer_small"), "SERVICE", card, Vector3(0, 0.068, 0.0066), 0.036, Color(0.62, 0.13, 0.1, 1.0), 0.28)
	# (the bell itself is a piece of its own that rings: power_triggers.gd "power_button_bell", stood at BELL)


static func counter_solids() -> Array:
	var hw := COUNTER.x * 0.5
	return [Barn._box(-hw, hw, CRAWL_H, COUNTER_TOP, -0.48, 0.48), Barn._box(-hw + 0.05, CRAWL[0], 0, CRAWL_H, -0.43, 0.43), Barn._box(CRAWL[1], hw - 0.05, 0, CRAWL_H, -0.43, 0.43)]


# ---------------------------------------------------------------- the hanging signs

static func sign_board(k: Dictionary, look: int, h: float) -> void:
	var tb := FK.s(k, "lf_timber")
	var pt := FK.s(k, "lf_lacquer")
	var w := SIGN.x
	var col: Color = PAINTS[look]
	for i in 3:
		F.board(pt, Vector3(0.006 * ((i * 2) % 3 - 1), BOARD * (i + 0.5) / 3.0, 0), Vector3(w - 0.1, BOARD / 3.0 - 0.004, 0.05), col.lightened(0.03 * i), 0, 0.007, 0.0)
	F.board(pt, Vector3(0, BOARD * 0.5, 0), Vector3(w - 0.14, BOARD - 0.03, 0.03), col.darkened(0.35), 0, 0.0, 0.0)   # (behind the joints between its boards)
	for sg: float in [-1.0, 1.0]:
		F.board(tb, Vector3(sg * (w * 0.5 - 0.05), BOARD * 0.5, 0), Vector3(0.1, BOARD + 0.06, 0.09), HONEY, 1, 0.01, 0.014)
		_chain(k, Vector3(sg * (w * 0.5 - 0.3), BOARD, 0), h - BOARD)
	for y: float in [0.0, BOARD]:
		F.board(tb, Vector3(0, y, 0), Vector3(w - 0.18, 0.07, 0.085), HONEY, 0, 0.01, 0.014)
	var small := FK.s(k, "lf_lacquer_small")
	for sd: float in [0.0, PI]:
		var xf := Transform3D(Basis(Vector3.UP, sd), Vector3.ZERO)
		var fr := Rect2(-w * 0.5 + 0.16, 0.09, w - 0.32, BOARD - 0.18)
		for r: Array in [[fr.position.y, 0.016, true], [fr.end.y - 0.016, 0.016, true]]:
			Barn.face(small, xf, Rect2(fr.position.x, r[0], fr.size.x, r[1]), 0.0264, Color(0.93, 0.76, 0.36, 1.0))
		for x: float in [fr.position.x, fr.end.x - 0.016]:
			Barn.face(small, xf, Rect2(x, fr.position.y + 0.016, 0.016, fr.size.y - 0.032), 0.0264, Color(0.93, 0.76, 0.36, 1.0))
		W.word(small, str(SIGNS[look]).to_upper(), xf, Vector3(0, BOARD * 0.5, 0.0268), 0.34, LIME, w - 0.62)


static func _chain(k: Dictionary, at: Vector3, h: float) -> void:
	var ir := FK.s(k, "lf_iron_small")
	var n := roundi(h / 0.115)
	var step := h / n
	for i in n:
		var c := at + Vector3(0, step * (i + 0.5), 0)
		var flat := i % 2 == 0
		var ring := []
		for t in 7:
			var a := TAU * t / 6.0 + PI / 6.0
			var e := Vector2(cos(a) * 0.026, sin(a) * (step * 0.5 + 0.012))
			ring.append(c + (Vector3(e.x, e.y, 0) if flat else Vector3(0, e.y, e.x)))
		FK.sweep(ir, ring, F._same(0.0075, 7), IRON, 4, 0.3, Vector3.BACK if flat else Vector3.RIGHT, false)
