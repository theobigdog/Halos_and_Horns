# The angel school's outside, the fine work (classroom.gd is the building): the four Ionic columns, the pediment's
# relief (the chapel's relic, the halo with its sunburst and star, between two great carved wings), the name in
# gold on the frieze, the cupola with the school bell, the acroteria, the windows (frames, casements with their
# panes, some standing wide open on their hinges), the doors' marble surrounds (the doors themselves are DoorKit's),
# the foundation's big bevelled stones (an AI-made picture, assets/textures/angel_school/plinth.png, made on the 4090
# with SDXL like the street surfaces).
extends RefCounted

const C = preload("res://scripts/classroom.gd")
const K = preload("res://scripts/demon_den.gd")
const P = preload("res://scripts/kitchen_parts.gd")

const WHITE := Color(0.96, 0.955, 0.94)
const GOLD_DEEP := Color(0.8, 0.58, 0.2)


# What you bump into, outside: the doors' marble surrounds, the steps at the side and back doors (the doors are
# DoorKit's: classroom.gd collides them).
static func build(b, look: int, HB) -> void:
	var stone: Color = C.marble(look)
	for d: Dictionary in C.doors(look):
		if d["side"] != "hall":
			_surround(b, HB, d, stone, C.gild(look))
	# two steps up to the side and back doors (the floor inside is 0.3 up)
	var sd: Array = C.DOOR_SIDE
	var bd: Array = C.DOOR_BACK
	var hw := C.W * 0.5
	var hd := C.D * 0.5
	var sw := float(sd[1]) * 0.5 + 0.35
	b.ab(HB.PAVED, Vector3(hw, 0.0, float(sd[0]) - sw), Vector3(hw + 0.33, C.F1 - 0.1, float(sd[0]) + sw), stone.darkened(0.06))
	b.ab(HB.PAVED, Vector3(hw + 0.33, 0.0, float(sd[0]) - sw), Vector3(hw + 0.66, C.F1 - 0.2, float(sd[0]) + sw), stone.darkened(0.1))
	var bw := float(bd[1]) * 0.5 + 0.35
	b.ab(HB.PAVED, Vector3(float(bd[0]) - bw, 0.0, -hd - 0.33), Vector3(float(bd[0]) + bw, C.F1 - 0.1, -hd), stone.darkened(0.06))
	b.ab(HB.PAVED, Vector3(float(bd[0]) - bw, 0.0, -hd - 0.66), Vector3(float(bd[0]) + bw, C.F1 - 0.2, -hd - 0.33), stone.darkened(0.1))


# An outer door's marble surround (door space: x along the wall from the door's middle, y up from its foot, z out of
# the wall's outside face): plinth blocks at its feet, an eared architrave round the kit's jamb linings (their edges
# showing 12 mm), a frieze, a gilt fillet and a cornice over it. Looks-only boxes (so the flicker check sees them),
# each with a box to bump into.
static func _surround(b, HB, d: Dictionary, stone: Color, gold: Color) -> void:
	var DK = C.DK
	var w: float = d["w"]
	var h: float = d["h"]
	var jt: float = d["jamb"]
	var zo: float = d["z_out"]
	var xi: float = w * 0.5 - jt + DK.REVEAL
	var xo: float = xi + C.SURR
	var yb := 0.0 if d["side"] == "front" else -0.1   # (the portico's floor, or the top step)
	var pt := C.PB_TOP - C.F1
	var hy0: float = h - jt + DK.REVEAL
	var hy1: float = hy0 + C.SURR
	var lit := stone.lightened(0.2)
	var put := func(m: int, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col: Color, solid := true) -> void:
		var p0: Vector3 = DK._dp(d, Vector3(x0, y0, zo + z0))
		var p1: Vector3 = DK._dp(d, Vector3(x1, y1, zo + z1))
		b.ab(m, p0, p1, col, false)
		if solid:
			var q0: Vector3 = DK._dp(d, Vector3(x0, y0, zo))
			b.solid(q0.min(p1), q0.max(p1))
	# (each piece's back let a different depth into the wall: their backs would otherwise all lie in one plane)
	for sx: float in [-1.0, 1.0]:
		put.call(HB.CARVED, sx * (xi - 0.012), sx * (xo + 0.025), yb, pt, 0.0, C.PB_OUT, stone.lightened(0.12))
		put.call(HB.CARVED, sx * xi, sx * xo, pt, hy0, -0.008, C.SURR_OUT, lit)
	put.call(HB.CARVED, -(xo + 0.03), xo + 0.03, hy0, hy1, -0.016, C.SURR_OUT + 0.012, lit)
	put.call(HB.CARVED, -xo, xo, hy1, hy1 + 0.14, -0.024, 0.035, lit.lightened(0.1))
	put.call(HB.GOLD, -(xo + 0.05), xo + 0.05, hy1 + 0.14, hy1 + 0.165, -0.032, 0.09, gold)
	put.call(HB.CARVED, -(xo + 0.09), xo + 0.09, hy1 + 0.165, hy1 + 0.27, -0.04, 0.15, lit)
	put.call(HB.CARVED, -(xo + 0.11), xo + 0.11, hy1 + 0.27, hy1 + 0.3, -0.048, 0.17, lit.lightened(0.08))


# Where a door's surround ends along its wall (from the door's middle): the foundation course runs 2 mm into its
# plinth blocks (Ted, Dec 7, note 5A).
static func surround_end(d: Dictionary) -> float:
	return float(d["w"]) * 0.5 - float(d["jamb"]) + C.DK.REVEAL + C.SURR + 0.025 - 0.002


static func _st(k: Dictionary, m: String) -> SurfaceTool:
	return K._st(k, m)


# A box between two corners (flat faces, all six drawn).
static func bx(st: SurfaceTool, a: Vector3, b: Vector3, col: Color, bas := Basis()) -> void:
	var lo := a.min(b)
	var hi := a.max(b)
	K._box(st, bas * ((lo + hi) * 0.5), hi - lo, col, bas)


static func dress(k: Dictionary, look: int) -> void:
	var gold: Color = C.gild(look)
	var stone: Color = C.marble(look)
	for x: float in C.COLS:
		_column(k, Vector3(x, C.F1, C.PZ), gold, stone)
	_pediment(k, gold, stone)
	_name(k, gold)
	_cupola(k, gold, stone)
	_plinth(k, stone)
	for w: Array in C.WINDOWS:
		_window(k, w, gold)
	_fanlight(k, gold)


# ---------------------------------------------------------------- the columns

# An Ionic column standing at `foot`: a square plinth and an Attic base, a fluted shaft that swells a little and
# narrows toward the top, a necking, and the capital: an echinus under two cushions that roll up into the volutes
# (gilded) at front and back, and a thin abacus.
static func _column(k: Dictionary, foot: Vector3, gold: Color, stone: Color) -> void:
	var m := _st(k, "marble")
	var r := C.COL_R
	bx(m, foot + Vector3(-0.4, 0.0, -0.4), foot + Vector3(0.4, 0.12, 0.4), stone)
	K._lathe(m, [[0.37, 0.12, true], [0.37, 0.16], [0.35, 0.2], [0.32, 0.215, true], [0.3, 0.235], [0.33, 0.255, true], [0.34, 0.28], [0.32, 0.3], [0.0, 0.3]], foot, 12, stone)
	var top := C.CAP - foot.y - 0.42
	var pts := []
	var radii := []
	for i in 4:
		var t := i / 3.0
		pts.append(foot + Vector3(0, 0.3 + t * (top - 0.3), 0))
		radii.append(r * (1.0 + 0.025 * sin(t * PI * 0.9) - 0.13 * t))
	K._sweep(m, pts, radii, 32, stone, {"open": true, "sec": func(a: float, _u: float) -> float:
		return 1.0 - 0.06 * pow(absf(sin(a * 8.0)), 0.6)})   # (sixteen flutes, the arrises sharp)
	var ty := foot.y + top
	var rt: float = radii[3]
	K._lathe(m, [[rt, ty, true], [rt + 0.025, ty + 0.02], [rt + 0.02, ty + 0.05, true], [rt - 0.005, ty + 0.07], [rt + 0.06, ty + 0.16, true], [rt + 0.1, ty + 0.22]].map(func(q: Array) -> Array:
		var o := q.duplicate()
		o[1] = float(o[1]) - foot.y
		return o), foot, 12, stone)
	# the cushions, front to back on each side, waisted in the middle
	var cy := ty + 0.27
	for sx: float in [-1.0, 1.0]:
		var cp := []
		var cr := []
		for i in 5:
			var t := i / 4.0
			cp.append(Vector3(foot.x + sx * 0.25, cy, foot.z - 0.24 + 0.48 * t))
			cr.append(0.11 * (1.0 - 0.28 * sin(t * PI)))
		K._sweep(m, cp, cr, 8, stone, {"side": Vector3.UP})
		# the volutes, one on each face: a flat scroll rolling in from the cushion's top, tightening toward its middle
		for sz: float in [-1.0, 1.0]:
			var sp := []
			var sr := []
			var c0 := Vector3(foot.x + sx * 0.25, cy - 0.01, foot.z + sz * 0.245)
			for j in 11:
				var t := j / 10.0
				var a := PI * 0.5 + sx * (-t * TAU * 1.6)
				var rad := 0.11 * (1.0 - 0.72 * t)
				sp.append(c0 + Vector3(cos(a) * rad, sin(a) * rad, sz * 0.012 * t))
				sr.append(lerpf(0.02, 0.012, t))
			K._sweep(_st(k, "ch_gold"), sp, sr, 4, gold, {"side": Vector3.BACK})
	# the echinus between them, and the abacus on top
	K._lathe(m, [[rt + 0.02, cy - 0.12, true], [rt + 0.07, cy - 0.06], [rt + 0.08, cy - 0.02]].map(func(q: Array) -> Array:
		var o := q.duplicate()
		o[1] = float(o[1]) - foot.y
		return o), foot, 12, stone)
	bx(m, Vector3(foot.x - 0.39, cy + 0.1, foot.z - 0.34), Vector3(foot.x + 0.39, C.CAP, foot.z + 0.34), stone.lightened(0.1))
	bx(_st(k, "ch_gold"), Vector3(foot.x - 0.372, cy + 0.095, foot.z - 0.322), Vector3(foot.x + 0.372, cy + 0.112, foot.z + 0.322), gold)


# ---------------------------------------------------------------- the pediment

# In the tympanum: the chapel's relic as a gilded relief (its foot and knop, the halo, the sunburst of long and short
# rays, the gems, the star), with a great carved wing spreading either side of it along the slope.
static func _pediment(k: Dictionary, gold: Color, stone: Color) -> void:
	var face := C.D * 0.5 - 0.04   # (the tympanum's face)
	var s := 1.7
	var at := Vector3(0, C.WT + 0.1, face)
	relic(k, at, s, gold, Basis())
	# the wings: rows of long flat feathers, the outer ones following the roof's slope
	var st := _st(k, "ch_stone")
	for sx: float in [-1.0, 1.0]:
		var root := Vector3(sx * 0.62, C.WT + 0.95, face + 0.03)
		for row in 3:
			var n := 9 - row * 2
			for i in n:
				var t := float(i) / (n - 1)
				var reach := lerpf(1.25, 4.8, t) * (1.0 - row * 0.22)
				var ang := lerpf(0.5, 0.18, t) - row * 0.18   # (above level at the root, down the slope at the tip)
				var dir := Vector3(sx * cos(ang), sin(ang), 0)
				var c := root + dir * reach * 0.5 + Vector3(0, -row * 0.16, 0.012 * row)
				var len := reach * (0.62 if row == 0 else 0.52)
				var wid := 0.11 - row * 0.015
				var bas := Basis(dir, Vector3.BACK.cross(dir), Vector3.BACK)
				# (kept under the raking cornice: the slope's line, less a margin)
				var tip := c + dir * len * 0.5
				var lim := C.WT + (C.W * 0.5 - absf(tip.x)) * C.PITCH - 0.22
				if tip.y > lim:
					c.y -= tip.y - lim
				K._blob(st, c, Vector3(len * 0.5, wid, 0.035), WHITE.lerp(stone, 0.5), {"lat": 2, "lon": 6}, bas)
		# the wing's shoulder, a rounded boss where the feathers spring
		K._blob(st, root + Vector3(sx * 0.12, -0.05, 0.02), Vector3(0.3, 0.2, 0.05), WHITE.lerp(stone, 0.5), {"lat": 4, "lon": 10})
	# acroteria: a gilded urn at each corner and a halo with its star at the peak
	for sx: float in [-1.0, 1.0]:
		var u := Vector3(sx * (C.W * 0.5 - 0.15), C.WT + 0.28, C.D * 0.5 - 0.05)
		K._lathe(_st(k, "ch_gilt"), [[0.0, 0.0], [0.13, 0.0, true], [0.13, 0.04], [0.06, 0.08, true], [0.07, 0.12], [0.15, 0.24], [0.13, 0.36], [0.08, 0.4, true], [0.1, 0.43], [0.05, 0.47], [0.0, 0.55]], u, 12, gold)
	var pk := Vector3(0, C.RIDGE + 0.42, C.D * 0.5 - 0.05)
	K._lathe(_st(k, "ch_gilt"), [[0.0, -0.18], [0.12, -0.18, true], [0.05, -0.1], [0.025, 0.0], [0.0, 0.04]], pk, 12, gold)
	K._ring(_st(k, "ch_gilt"), pk + Vector3(0, 0.3, 0), Vector3.RIGHT, Vector3.UP, 0.24, 0.022, gold, 22, 4)
	ChapelDress()._starburst(_st(k, "ch_star"), pk + Vector3(0, 0.3, 0), 0.15, Color(1.0, 0.9, 0.62), Basis(Vector3.BACK, PI * 0.25), true)


static func ChapelDress():
	return load("res://scripts/chapel_dress.gd")


# The relic (chapel_dress.gd `_relic`, the monstrance on the chapel's altar) at `at`, `s` times its size, turned by
# bas: a stepped foot, a turned stem with a jewelled knop, a halo round a sunburst of rays and a star of light.
static func relic(k: Dictionary, at: Vector3, s: float, gold: Color, bas: Basis) -> void:
	var g := _st(k, "ch_gilt")
	var prof := [[0.0, 0.385], [0.014, 0.38], [0.012, 0.3, true], [0.03, 0.285, true], [0.04, 0.265], [0.03, 0.245, true], [0.013, 0.23], [0.011, 0.12], [0.02, 0.1, true], [0.03, 0.085],
			[0.05, 0.05], [0.085, 0.03], [0.1, 0.022, true], [0.1, 0.012], [0.112, 0.01, true], [0.112, 0.0]]
	var up := []
	for i in range(prof.size() - 1, -1, -1):
		var q: Array = prof[i].duplicate()
		q[0] = float(q[0]) * s
		q[1] = float(q[1]) * s
		up.append(q)
	K._lathe(g, up, at, 12, gold, bas)
	for j in 6:
		var a := TAU * j / 6.0
		K._blob(_st(k, "ch_gem"), at + bas * (Vector3(cos(a) * 0.04, 0.265, sin(a) * 0.04) * s), Vector3.ONE * 0.009 * s, Color(0.85, 0.1, 0.15) if j % 2 == 0 else Color(0.15, 0.35, 0.95), {"lat": 3, "lon": 6})
	var c := at + bas * (Vector3(0, 0.56, 0) * s)
	var ax := bas * Vector3.RIGHT
	var ay := bas * Vector3.UP
	var az := bas * Vector3.BACK
	K._ring(g, c, ax, ay, 0.15 * s, 0.013 * s, gold, 24, 4)
	K._ring(g, c, ax, ay, 0.118 * s, 0.006 * s, gold.darkened(0.15), 20, 3)
	for j in 24:
		var a := TAU * j / 24.0
		var dir := ax * cos(a) + ay * sin(a)
		var ln := (0.13 if j % 2 == 0 else 0.075) * s
		K._point(g, c + dir * 0.16 * s, dir.cross(az) * (0.017 if j % 2 == 0 else 0.012) * s, az * 0.006 * s, c + dir * (0.16 * s + ln), gold, 4, gold.lightened(0.2))
	for j in 4:
		var a := TAU * (j + 0.5) / 4.0
		K._blob(_st(k, "ch_gem"), c + (ax * cos(a) + ay * sin(a)) * 0.15 * s + az * 0.012 * s, Vector3(0.012, 0.012, 0.008) * s, Color(0.15, 0.35, 0.95), {"lat": 3, "lon": 8})
	ChapelDress()._starburst(_st(k, "ch_star"), c, 0.1 * s, Color(1.0, 0.9, 0.62), bas * Basis(Vector3.BACK, PI * 0.25), true)


# ---------------------------------------------------------------- the name

# On the frieze, in gilt capitals: the school's name, a halo at each end; on the architrave under it, smaller, when
# it was founded.
static func _name(k: Dictionary, gold: Color) -> void:
	var TF = load("res://scripts/town_fronts.gd")
	var g := _st(k, "ch_gilt")
	var z := C.PZ + 0.3 + 0.011
	TF._text_flat(g, "HALO HEIGHTS ACADEMY", Vector3(0, C.CAP + 0.47, z), 0.27, 8.2, gold, 0.0)
	TF._text_flat(g, "EST. IN THE BEGINNING", Vector3(0, C.CAP + 0.12, C.PZ + 0.35 + 0.011), 0.12, 3.4, gold.darkened(0.08), 0.0)
	for sx: float in [-1.0, 1.0]:
		var c := Vector3(sx * 4.85, C.CAP + 0.6, z + 0.01)
		K._ring(g, c, Vector3.RIGHT, Vector3.UP, 0.12, 0.018, gold, 16, 4)
		for j in 8:   # (little rays round it)
			var a := TAU * (j + 0.5) / 8.0
			var d := Vector3(cos(a), sin(a), 0)
			K._point(g, c + d * 0.15, d.cross(Vector3.BACK) * 0.014, Vector3(0, 0, 0.004), c + d * 0.21, gold, 3)


# Over the main door: the relic's sunburst again in gilt, half of it rising from the cornice of the door's surround.
static func _fanlight(k: Dictionary, gold: Color) -> void:
	var g := _st(k, "ch_gilt")
	var h := float(C.DOOR_MAIN[3]) - C.F1
	var c := Vector3(C.DOOR_MAIN[0], C.F1 + h - 0.05 + C.DK.REVEAL + C.SURR + 0.3 + 0.004, C.FZ + 0.08)
	K._lathe(g, [[0.0, 0.0], [0.24, 0.0, true], [0.24, 0.02], [0.0, 0.02]], c, 20, gold, Basis(Vector3.RIGHT, PI * 0.5))
	for j in 11:
		var a := PI * (j + 1) / 12.0
		var d := Vector3(cos(a), sin(a), 0)
		var ln := 0.34 if j % 2 == 0 else 0.22
		K._point(g, c + d * 0.25, d.cross(Vector3.BACK) * 0.03, Vector3(0, 0, 0.012), c + d * (0.25 + ln), gold, 4, gold.lightened(0.2))
	K._ring(g, c, Vector3.RIGHT, Vector3.UP, 0.25, 0.02, gold, 24, 5)
	ChapelDress()._starburst(_st(k, "ch_star"), c + Vector3(0, 0.05, 0.04), 0.09, Color(1.0, 0.9, 0.62), Basis(Vector3.BACK, PI * 0.25), true)


# ---------------------------------------------------------------- the cupola

# On the ridge: six slender columns on a moulded base round the school bell, under a gilded dome with a halo on
# its finial.
static func _cupola(k: Dictionary, gold: Color, stone: Color) -> void:
	var m := _st(k, "marble")
	var c := Vector3(0, C.RIDGE + 0.68, -0.4)
	K._lathe(m, [[0.8, 0.0, true], [0.8, 0.06], [0.74, 0.1], [0.0, 0.1]], c, 16, stone)   # (no disc under: it sits on its pedestal)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		var f := c + Vector3(cos(a) * 0.62, 0.1, sin(a) * 0.62)
		K._lathe(m, [[0.075, 0.0, true], [0.075, 0.05], [0.045, 0.1, true], [0.038, 0.95], [0.075, 1.04, true]], f, 8, stone)
	var e := c + Vector3(0, 1.14, 0)
	K._lathe(m, [[0.0, 0.0], [0.72, 0.0, true], [0.8, 0.05], [0.8, 0.16, true], [0.86, 0.2], [0.86, 0.25, true], [0.0, 0.25]], e, 16, stone.lightened(0.05))
	K._ring(_st(k, "ch_gold"), e + Vector3(0, 0.105, 0), Vector3.RIGHT, Vector3.BACK, 0.805, 0.014, gold, 20, 4)
	var dome := []
	for i in 7:
		var t := i / 6.0
		var a := t * PI * 0.5
		dome.append([0.74 * cos(a), 0.25 + 0.68 * sin(a)])
	dome.append([0.0, 0.25 + 0.68])
	K._lathe(_st(k, "ch_gilt"), dome, e, 16, gold)
	var fin := e + Vector3(0, 0.93, 0)
	K._lathe(_st(k, "ch_gilt"), [[0.0, 0.0], [0.09, 0.0, true], [0.03, 0.08], [0.06, 0.16], [0.07, 0.2], [0.05, 0.25], [0.015, 0.3], [0.015, 0.42], [0.0, 0.44]], fin, 12, gold)
	K._ring(_st(k, "ch_gilt"), fin + Vector3(0, 0.62, 0), Vector3.RIGHT, Vector3.BACK.rotated(Vector3.RIGHT, -0.25), 0.2, 0.022, gold, 20, 4)
	# the bell, hung from a bar across the top
	var bar_y := e.y - 0.06
	bx(_st(k, "steel"), Vector3(-0.62, bar_y - 0.04, c.z - 0.03), Vector3(0.62, bar_y, c.z + 0.03), Color(0.2, 0.2, 0.22))
	var bell := Vector3(0, bar_y - 0.52, c.z)
	K._lathe(_st(k, "ch_gilt"), [[0.0, 0.05], [0.19, 0.05, true], [0.22, 0.0], [0.24, 0.0, true], [0.2, 0.06], [0.15, 0.2], [0.13, 0.38], [0.11, 0.47], [0.06, 0.5, true], [0.0, 0.5]], bell, 14, gold.darkened(0.05))
	K._blob(_st(k, "steel"), bell + Vector3(0, 0.02, 0), Vector3(0.04, 0.04, 0.04), Color(0.25, 0.25, 0.27), {"lat": 3, "lon": 6})
	K._sweep(_st(k, "steel"), [bell + Vector3(0, 0.45, 0), bell + Vector3(0, 0.06, 0)], [0.01, 0.01], 5, Color(0.25, 0.25, 0.27))


# ---------------------------------------------------------------- the foundation

# Big bevelled stones round the foot of the walls, stopping at the doors, and down the podium's sides and front.
static func _plinth(k: Dictionary, stone: Color) -> void:
	var st := _st(k, "plinth")
	var hw := C.W * 0.5
	var hd := C.D * 0.5
	var col := stone
	var y1 := 0.64
	var o := 0.1
	# the back (cut at the back door)
	var ends := {}
	for d: Dictionary in C.doors(0):
		ends[d["side"]] = [float(d["u"]) - surround_end(d), float(d["u"]) + surround_end(d)]
	var b0: float = ends["back"][0]
	var b1: float = ends["back"][1]
	for seg: Array in [[-hw - o, b0], [b1, hw + o]]:
		bx(st, Vector3(seg[0], -0.01, -hd - o), Vector3(seg[1], y1, -hd + 0.02), col)
	# the right (cut at the side door), the left
	var s0: float = ends["right"][0]
	var s1: float = ends["right"][1]
	for seg: Array in [[-hd + 0.02, s0], [s1, C.FZ]]:
		bx(st, Vector3(hw - 0.02, -0.01, seg[0]), Vector3(hw + o, y1, seg[1]), col)
	bx(st, Vector3(-hw - o, -0.01, -hd + 0.02), Vector3(-hw + 0.02, y1, C.FZ), col)
	# the podium under the portico: its sides and front, a little proud of the marble floor's edge
	for sx: float in [-1.0, 1.0]:
		bx(st, Vector3(sx * hw - 0.02 * sx, -0.01, C.FZ), Vector3(sx * (hw + o), C.F1 - 0.006, hd + o), col)
	bx(st, Vector3(-hw + 0.01, C.F1 - 0.1, hd - 0.02), Vector3(hw - 0.01, C.F1 - 0.006, hd + 0.012), col)


# ---------------------------------------------------------------- windows

# A window's frame (in the opening, in the wall's middle), its transom light, and two casements of six panes each:
# shut, or standing wide open square to the wall (the open ones are big enough to climb through).
static func _window(k: Dictionary, w: Array, gold: Color) -> void:
	var at: Array = C._wall_at(w[0])
	var out := (Vector3.BACK if at[0] == 0 else Vector3.RIGHT) * float(at[4])
	var along := Vector3.RIGHT if at[0] == 0 else Vector3.BACK
	var y: Array = C.WIN1 if int(w[2]) == 1 else C.WIN2
	var u: float = w[1]
	var c0 := (Vector3(u, 0, at[1]) if at[0] == 0 else Vector3(at[1], 0, u))
	var bas := Basis(along, Vector3.UP, along.cross(Vector3.UP))   # (local x along the wall, z through it)
	var paint := _st(k, "paint")
	var glass := _st(k, "glass")
	var white := Color(0.97, 0.97, 0.95)
	var hw := C.WIN_W * 0.5 - 0.012   # (inside the stone frame's lip)
	var yb: float = float(y[0]) + 0.012
	var yt: float = float(y[1]) - 0.012
	var dep := 0.12
	var f := 0.065
	# the box frame and the transom bar
	_lbx(paint, c0, bas, Vector3(-hw, yb, -dep * 0.5), Vector3(-hw + f, yt, dep * 0.5), white)
	_lbx(paint, c0, bas, Vector3(hw - f, yb, -dep * 0.5), Vector3(hw, yt, dep * 0.5), white)
	_lbx(paint, c0, bas, Vector3(-hw + f, yt - f, -dep * 0.5), Vector3(hw - f, yt, dep * 0.5), white)
	_lbx(paint, c0, bas, Vector3(-hw + f, yb, -dep * 0.5 - 0.02), Vector3(hw - f, yb + 0.05, dep * 0.5 + 0.02), white.darkened(0.04))
	var tb := float(y[1]) - C.TRANSOM
	_lbx(paint, c0, bas, Vector3(-hw + f, tb - 0.03, -dep * 0.5), Vector3(hw - f, tb + 0.03, dep * 0.5), white)
	# the transom light: three panes
	for i in 2:
		var x := lerpf(-hw + f, hw - f, (i + 1) / 3.0)
		_lbx(paint, c0, bas, Vector3(x - 0.012, tb + 0.03, -0.015), Vector3(x + 0.012, yt - f, 0.015), white)
	_glass(glass, c0, bas, Vector3(-hw + f, tb + 0.03, 0.0), Vector3(hw - f, yt - f, 0.0), out)
	# the casements
	var lw := (hw - f) - 0.004
	var lh0 := yb + 0.05
	var lh1 := tb - 0.03
	for s: float in [-1.0, 1.0]:
		var pl := _place(w, s)
		_casement(paint, glass, pl[0], pl[1], lh0, lw, lh1 - lh0, s, white, gold, k)
		if w[3]:   # (its two hinges: their knuckles on the frame's outer corner, the leaves let in out of sight)
			var g := _st(k, "ch_gold")
			var pt := func(a: float, yy: float, o: float) -> Vector3: return c0 + along * s * a + Vector3.UP * yy + out * o
			var e := hw - f   # (the stile's inner face)
			for yy: float in [lh0 + 0.12, lh1 - 0.12]:
				K._sweep(g, [pt.call(e + 0.004, yy - 0.05, dep * 0.5 + 0.006), pt.call(e + 0.004, yy + 0.05, dep * 0.5 + 0.006)], [0.007, 0.007], 6, gold)


# Where a casement hangs: [its hinge foot, its basis] (x away from the hinge along -s, z through the leaf). Open ones
# are swung out square to the wall, their hinge edge against the frame's outer corner.
static func _place(w: Array, s: float) -> Array:
	var at: Array = C._wall_at(w[0])
	var out := (Vector3.BACK if at[0] == 0 else Vector3.RIGHT) * float(at[4])
	var along := Vector3.RIGHT if at[0] == 0 else Vector3.BACK
	var c0 := (Vector3(w[1], 0, at[1]) if at[0] == 0 else Vector3(at[1], 0, w[1]))
	var bas := Basis(along, Vector3.UP, along.cross(Vector3.UP))
	var hinge := Vector3(s * (C.WIN_W * 0.5 - 0.012 - 0.065), 0, 0.0)
	if not w[3]:
		return [c0 + bas * hinge, bas]
	return [c0 + bas * (hinge - Vector3(s * 0.023, 0, 0)) + out * 0.065, Basis(-out * s, Vector3.UP, (-out * s).cross(Vector3.UP))]


# An open window's casements as boxes to bump into: [hinge foot, basis, corner, corner] (the basis' own space).
static func casements(w: Array) -> Array:
	var y: Array = C.WIN1 if int(w[2]) == 1 else C.WIN2
	var hw := C.WIN_W * 0.5 - 0.012
	var lw := (hw - 0.065) - 0.004
	var lh0: float = float(y[0]) + 0.062
	var lh1: float = float(y[1]) - C.TRANSOM - 0.03
	var res := []
	for s: float in [-1.0, 1.0]:
		var pl := _place(w, s)
		res.append([pl[0], pl[1], Vector3(-lw if s > 0.0 else 0.0, lh0, -0.022), Vector3(0.0 if s > 0.0 else lw, lh1, 0.022)])
	return res


# A box in a window's own frame (x along the wall, y up, z through it).
static func _lbx(st: SurfaceTool, o: Vector3, bas: Basis, a: Vector3, b: Vector3, col: Color) -> void:
	var lo := a.min(b)
	var hi := a.max(b)
	K._box(st, o + bas * ((lo + hi) * 0.5), hi - lo, col, bas)


# A pane of glass from a to b (in the frame's own space, z = 0), both faces.
static func _glass(st: SurfaceTool, o: Vector3, bas: Basis, a: Vector3, b: Vector3, out: Vector3) -> void:
	var p := [o + bas * Vector3(a.x, a.y, 0), o + bas * Vector3(b.x, a.y, 0), o + bas * Vector3(b.x, b.y, 0), o + bas * Vector3(a.x, b.y, 0)]
	K._flat(st)
	K._q(st, p[0], p[1], p[2], p[3], Color(0.8, 0.9, 0.97, 0.3), out)


# One casement leaf hung at `o` (its hinge, at the foot of the opening's height 0) in basis lb: it runs from the
# hinge along -s * x... drawn as stiles, rails and glazing bars, a pane behind them and a gilt handle.
static func _casement(paint: SurfaceTool, glass: SurfaceTool, o: Vector3, lb: Basis, y0: float, lw: float, lh: float, s: float, white: Color, gold: Color, k: Dictionary) -> void:
	var x0 := -lw if s > 0.0 else 0.0
	var x1 := 0.0 if s > 0.0 else lw
	var y1: float = y0 + lh
	var t := 0.022
	var st := 0.05
	_lbx(paint, o, lb, Vector3(x0, y0, -t), Vector3(x0 + st, y1, t), white)
	_lbx(paint, o, lb, Vector3(x1 - st, y0, -t), Vector3(x1, y1, t), white)
	_lbx(paint, o, lb, Vector3(x0 + st, y1 - st, -t), Vector3(x1 - st, y1, t), white)
	_lbx(paint, o, lb, Vector3(x0 + st, y0, -t), Vector3(x1 - st, y0 + 0.075, t), white)
	var xm := (x0 + x1) * 0.5
	_lbx(paint, o, lb, Vector3(xm - 0.01, y0 + 0.075, -0.012), Vector3(xm + 0.01, y1 - st, 0.012), white)
	for j in 2:   # (the glazing bars across: one each, through the upright bar, a hair thinner than it)
		var yy := lerpf(y0 + 0.075, y1 - st, (j + 1) / 3.0)
		_lbx(paint, o, lb, Vector3(x0 + st, yy - 0.01, -0.011), Vector3(x1 - st, yy + 0.01, 0.011), white)
	_glass(glass, o, lb, Vector3(x0 + st, y0 + 0.075, 0), Vector3(x1 - st, y1 - st, 0), lb.z)
	# a gilt handle on the meeting stile, inside
	var hx := x0 + st * 0.5 if s > 0.0 else x1 - st * 0.5
	var hy := y0 + lh * 0.48
	var g := _st(k, "ch_gold")
	var p0 := o + lb * Vector3(hx, hy, 0.0)
	var inn := -lb.z.normalized()
	K._sweep(g, [p0 + inn * 0.02, p0 + inn * 0.045, p0 + inn * 0.05 + Vector3(0, -0.07, 0)], [0.008, 0.008, 0.007], 4, gold)


# ---------------------------------------------------------------- shaders

# The foundation stones: the AI picture laid on each face by where it is (a metre and a half to a copy), its own
# height for the bump; tinted toward the look's marble.
const PLINTH_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform bool detail = true;
uniform sampler2D tex_plinth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D h_plinth : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = VERTEX; wn = NORMAL; }
void fragment() {
	vec3 n = abs(normalize(wn));
	vec2 uv = n.x > 0.5 ? wp.zy : (n.z > 0.5 ? wp.xy : wp.xz);
	uv = vec2(uv.x, -uv.y) / 1.6 + vec2(0.0, 0.17);
	vec3 tint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vec3 c = vec3(0.6);
	float h = 0.5;
	if (detail) {
		c = texture(tex_plinth, uv).rgb;
		h = texture(h_plinth, uv).r;
	}
	// (the picture is a warm grey: lifted toward white, then the look's own marble)
	c = mix(c, vec3(1.0), 0.18) * tint * 1.25;
	ALBEDO = c;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
	if (detail) {
		float hh = h * 0.012;
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(hh) * r1 + dFdy(hh) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad);
		AO = 0.65 + 0.35 * smoothstep(0.1, 0.5, h);
	}
}
"""
