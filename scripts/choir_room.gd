# The rooms of choir_pieces.gd: wall facings with their doorways, hatches and vents, ceilings, the painted dome, columns, the horseshoe
# balcony, the foyer's stair, the organ loft with its stair. Small parts and the pattern: museum_room.gd; surfaces: choir_shaders.gd.
#
# A tall room's wall is two bands, one over the other: the lower one ends in a belt (its top 0.3 m), where a balcony's floor meets it, the
# upper one in a cornice. What a ceiling covers of a wall is in HIDDEN.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const W = preload("res://scripts/well_done_shapes.gd")
const R = preload("res://scripts/museum_room.gd")
const MuseumStair = preload("res://scripts/museum_stair.gd")

const DOME := Vector3(36.0, 3.4, 18.0)      # the house's ceiling, its underside at 0, the dome in the middle of it
const BALCONY := Vector3(36.0, 1.5, 18.0)   # underside at 0, floor at 0.3, the box front up to 1.2
const STAIR := MuseumStair.STAIR
const LOFT := Vector3(8.0, 4.15, 8.6)       # floor at 3.2; the stair along z in front of it

const WALLS := ["House: ivory, gold and feathered velvet", "Foyer: peacock paint and ivory", "Backstage: painted brick", "Practice room: walnut and quilted felt",
	"Music library: walnut and feathers", "Tea room: striped paper", "Cellar: limewashed brick", "Painted boards", "House, upper wall", "Foyer, upper wall", "Backstage, upper wall"]
const LOOKS := {
	"choir_wall": WALLS, "choir_opening": WALLS, "choir_hatch": WALLS, "choir_vent": WALLS,
	"choir_ceiling": ["Ivory plaster with gilt roses", "Plain, with a gilt line"], "choir_stair": ["Rising to the left", "Rising to the right", "Four steps to a doorway, walnut", "Four steps to a doorway, white", "Steps under a star trap"], "choir_loft": ["West", "East"],
}
const HIDDEN := [0.0, 0.0, 0.55, 0.4, 0.4, 0.4, 0.0, 0.55, 0.4, 0.4, 0.35]
const ORDERS := [0, 1, 8, 9]                # the walls with pilasters
const BELT := 0.3
const HT := 0.075
const UP := 0.3                             # how far a ceiling's slab lies over its underside

const IVORY := Color(0.9, 0.85, 0.74, 0.5)
const PEACOCK := Color(0.035, 0.31, 0.375, 0.85)
const DEEP := Color(0.03, 0.19, 0.24, 1.0)
const PAINT := Color(0.075, 0.295, 0.36, 0.85)
const GREEN_STONE := Color(0.1, 0.17, 0.155, 0.5)
const MARBLE := Color(0.88, 0.85, 0.77, 0.0)
const WALNUT := Color(0.375, 0.247, 0.165, 1.0)
const WALNUT_DARK := Color(0.272, 0.172, 0.115, 1.0)
const HONEY := Color(0.7, 0.55, 0.34, 1.0)
const SAGE := Color(0.46, 0.56, 0.48, 0.9)
const CREAM := Color(0.86, 0.83, 0.72, 0.9)
const MILK := Color(0.93, 0.9, 0.83, 1.0)
const GRAY := Color(0.68, 0.655, 0.58, 0.9)
const DARK_PAINT := Color(0.07, 0.2, 0.225, 0.85)
const TIMBER := Color(0.42, 0.3, 0.19, 0.5)
const TIMBER_DARK := Color(0.29, 0.205, 0.135, 0.5)


static func has(kind: String) -> bool:
	return kind in ["choir_wall", "choir_opening", "choir_hatch", "choir_vent", "choir_ceiling", "choir_dome", "choir_column", "choir_balcony", "choir_stair", "choir_loft"]


static func build(k: Dictionary, kind: String, look: int, d: Vector3) -> void:
	match kind:
		"choir_ceiling": ceiling(k, d.x, d.z, look)
		"choir_dome": dome(k)
		"choir_column": column(k)
		"choir_balcony": balcony(k)
		"choir_stair":
			if look == 4:
				star_steps(k)
			elif look > 1:
				steps(k, look == 2)
			else:
				stair(k, look)
		"choir_loft": loft(k, look)
		_: wall(k, d.x, d.y, look, kind.trim_prefix("choir_"))


static func solids(kind: String, look: int, d: Vector3) -> Array:
	match kind:
		"choir_ceiling": return ceiling_solids(d.x, d.z)
		"choir_dome": return dome_solids()
		"choir_column": return column_solids()
		"choir_balcony": return balcony_solids()
		"choir_stair": return star_step_solids() if look == 4 else (step_solids() if look > 1 else MuseumStair.stair_solids(look))
		"choir_loft": return loft_solids(look)
	return wall_solids(d.x, d.y, look, kind.trim_prefix("choir_"))


# ---------------------------------------------------------------- walls: where things go

static func seen_to(h: float, room: int) -> float:
	return h if h < R.LOW else h - float(HIDDEN[room])


# How much of a wall's top its belt or cornice takes.
static func _top(t: float, room: int) -> float:
	match room:
		0, 1: return BELT
		8, 9: return 0.44 if t > 3.4 else 0.24
		2, 10: return 0.1
		3, 4: return 0.2
		5: return 0.2
	return 0.16


static func _around(w: float, t: float, room: int, o: Rect2) -> float:
	return clampf(minf(t - _top(t, room) - o.end.y - 0.005, (w - o.size.x) * 0.5 - 0.01), 0.03, 0.19 if room in ORDERS else (0.2 if room == 6 else 0.15))


static func _crown(w: float, t: float, room: int, o: Rect2) -> float:
	return 0.46 if room in ORDERS and t - _top(t, room) - 0.1 - o.end.y - _around(w, t, room, o) > 0.5 else 0.0


static func _busy(w: float, h: float, room: int, what: String) -> Rect2:
	if what != "opening":
		return R._busy(w, h, 0, what)
	var o := R.hole(w, h, what)
	var t := seen_to(h, room)
	var a := _around(w, t, room, o)
	return Rect2(o.position.x - a, 0.0, o.size.x + a * 2.0, o.size.y + a + _crown(w, t, room, o))


static func wall_solids(w: float, h: float, room: int, what: String) -> Array:
	var out := []
	for r: Rect2 in R._less(Rect2(-w * 0.5, 0.0, w, h), R.hole(w, h, what)):
		out.append(R._solid(r.position.x, r.end.x, r.position.y, r.end.y, -HT, HT))
	if room in ORDERS:
		var t := seen_to(h, room)
		for p: Array in R._pilasters(w, _busy(w, h, room, what)):
			out.append(R._solid(p[0], p[1], 0.0, t - _top(t, room) + 0.05, HT, HT + R.PROUD))
	return out


static func wall(k: Dictionary, w: float, h: float, room: int, what: String) -> void:
	var o := R.hole(w, h, what)
	var t := seen_to(h, room)
	var busy := _busy(w, h, room, what)
	_shell(k, w, h, room, o)
	match room:
		0, 1, 8, 9: _order(k, w, h, t, o, busy, room)
		2, 10: _backstage(k, w, h, t, o, busy, room == 2)
		3: _practice(k, w, h, t, o, busy)
		4: _library(k, w, h, t, o, busy)
		5: _tea(k, w, h, t, o, busy)
		6: W._store(k, w, h, o, busy)
		7: _boards(k, w, h, t, o, busy)
	match what:
		"opening": _surround(k, w, t, room, o)
		"hatch": R._hatch(k, w)
		"vent": R._vent(k)


# Behind, on top and at the ends.
static func _shell(k: Dictionary, w: float, h: float, room: int, o: Rect2) -> void:
	var c: Color = [IVORY, DEEP, GRAY, WALNUT, WALNUT, MILK, Color(0.66, 0.61, 0.53), SAGE, IVORY, DEEP, GRAY][room]
	var back := FK.s(k, "mr_back")
	for r: Rect2 in R._less(Rect2(-w * 0.5, 0.0, w, h), o):
		R._flat(back, [Vector3(r.position.x, r.position.y, -HT), Vector3(r.end.x, r.position.y, -HT), Vector3(r.end.x, r.end.y, -HT), Vector3(r.position.x, r.end.y, -HT)], IVORY, Vector3.FORWARD)
	var st := FK.s(k, "mr_plaster")
	for sg: float in [-1.0, 1.0]:
		var x := sg * w * 0.5
		R._flat(st, [Vector3(x, 0, -HT), Vector3(x, 0, HT), Vector3(x, h, HT), Vector3(x, h, -HT)], W.al(c, 0.5), Vector3(sg, 0, 0))
	R._flat(st, [Vector3(-w * 0.5, h, -HT), Vector3(w * 0.5, h, -HT), Vector3(w * 0.5, h, HT), Vector3(-w * 0.5, h, HT)], W.al(c, 0.5), Vector3.UP)


# --- the house and its foyer

# Pilasters every 3 m, between them a tall panel in gilt: feathered velvet in the house, paint in the foyer. The lower band has a dado and
# ends in a belt; the upper one has the house's sign, a halo between two wings, over every panel, and ends in a cornice.
static func _order(k: Dictionary, w: float, h: float, t: float, o: Rect2, busy: Rect2, room: int) -> void:
	var g := FK.s(k, "mr_gilt")
	var lu := FK.s(k, "mr_lustro")
	var pl := FK.s(k, "mr_plaster")
	var house := room in [0, 8]
	var low := room in [0, 1]
	var top := _top(t, room)
	var y1 := t - top
	var sk := 0.26
	if house:
		R._face(pl, Rect2(-w * 0.5, 0.0, w, h), o, HT, IVORY)
	else:
		R._face(lu, Rect2(-w * 0.5, 0.0, w, h), o, HT, PAINT)
	var ends: bool = R._ends(w, busy)
	R._mould(lu, w - (0.012 if ends else 0.0), 0.0, [[0.036, 0.0], [0.036, sk * 0.72], [0.028, sk * 0.78, true], [0.024, sk * 0.86], [0.01, sk * 0.97], [0.0, sk]], GREEN_STONE, busy)
	if y1 - sk > 1.0:
		for p: Array in R._pilasters(w, busy):
			_pilaster(k, p[0], p[1], p[2], p[3], sk, y1, house)
		var dado := 0.98
		if low and t > 2.4:
			if not house:   # marble under the rail
				R._face(lu, Rect2(-w * 0.5, sk, w, dado - sk), o, HT + 0.004, MARBLE)
			R._mould(g if house else lu, w, dado, [[0.0, -0.02], [0.012, -0.018], [0.024, -0.004, true], [0.03, 0.008], [0.024, 0.02], [0.0, 0.024, true]], R.GILT if house else MARBLE, busy)
		var at := R._bays(w, busy)
		var end: float = R.PIL_END if ends else 0.0
		for i in at.size() - 1:
			var x0: float = at[i] + (end if i == 0 else R.PIL * 0.5) + 0.13
			var x1: float = at[i + 1] - (end if i == at.size() - 2 else R.PIL * 0.5) - 0.13
			if x1 - x0 < 0.4:
				continue
			var a := dado + 0.14 if low and t > 2.4 else sk + 0.14
			var b := y1 - 0.4
			if busy.size.x > 0.0 and x0 < busy.end.x and x1 > busy.position.x:
				a = maxf(a, busy.end.y + 0.14)
			elif low and house and t > 2.4:
				_line(g, x0, x1, sk + 0.1, dado - 0.1, HT)
			if b - a < 0.4:
				continue
			if not low and b - a > 3.4:   # the house's sign over the panel
				var y := b - 0.62
				_line(g, x0, x1, y - 0.5, b, HT)
				emblem(k, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, y + 0.06, HT)), minf((x1 - x0) * 0.42, 0.85))
				b = y - 0.66
			var mid := Vector3((x0 + x1) * 0.5, (a + b) * 0.5, HT)
			F.mitred(g, x1 - x0, b - a, [[0.0, 0.0, 0.15], [0.005, 0.02, 0.1], [0.018, 0.026, 0.1], [0.03, 0.018, 0.15], [0.034, 0.018, 0.1, true], [0.046, 0.022, 0.1], [0.058, 0.004, 0.15]], R.GILT, Transform3D(Basis(), mid))
			var f := FK.s(k, "ch_train") if house else lu
			R._flat(f, R._box4(x0 + 0.058, x1 - 0.058, a + 0.058, b - 0.058, HT + 0.005), PEACOCK if house else PAINT.lightened(0.07), Vector3.BACK)
			if x1 - x0 > 0.8 and b - a > 0.8:
				for c: Vector2 in [Vector2(x0, a), Vector2(x1, a), Vector2(x1, b), Vector2(x0, b)]:   # a leaf in each corner
					var into := Vector2(signf(mid.x - c.x), signf(mid.y - c.y))
					FK.into(g, Transform3D(Basis(), Vector3(c.x + into.x * 0.06, c.y + into.y * 0.06, HT + 0.006)), func(s: SurfaceTool) -> void:
						R._leaf_flat(s, Vector3.ZERO, into.normalized(), 0.15, 0.055, 0.016, R.GILT)
						R._leaf_flat(s, Vector3.ZERO, Vector2(into.x, into.y * 0.16).normalized(), 0.13, 0.04, 0.013, R.GILT)
						R._leaf_flat(s, Vector3.ZERO, Vector2(into.x * 0.16, into.y).normalized(), 0.13, 0.04, 0.013, R.GILT))
	var up := 0.01 if h > t else 0.0   # (a little way into the ceiling)
	var stone := IVORY.lightened(0.15)
	if low:
		R._mould(g, w, y1, [[0.0, 0.0], [0.05, 0.0], [0.062, 0.016], [0.062, 0.036], [0.05, 0.05], [0.012, 0.058, true], [0.0, 0.058]], R.GILT)
		R._mould(lu, w, y1, [[0.0, 0.056], [0.012, 0.056], [0.012, 0.225], [0.0, 0.225]], DEEP)
		R._mould(pl, w, y1, [[0.0, 0.222], [0.03, 0.222], [0.052, 0.25], [0.064, 0.256, true], [0.064, 0.29, true], [0.0, 0.298, true]], stone)
	elif top > 0.3:
		R._mould(lu, w, y1, [[0.0, 0.0], [0.014, 0.0], [0.014, 0.18], [0.0, 0.18]], DEEP)
		R._mould(g, w, y1, [[0.0, -0.022], [0.02, -0.02], [0.032, -0.008], [0.032, 0.006], [0.02, 0.018], [0.0, 0.02]], R.GILT)
		R._mould(pl, w, t - 0.27, [[0.0, 0.0], [0.03, 0.0], [0.036, 0.024], [0.054, 0.052], [0.078, 0.07], [0.078, 0.088, true], [0.132, 0.1, true], [0.132, 0.166, true], [0.146, 0.176], [0.164, 0.212], [0.17, 0.25, true], [0.17, 0.27 + up, true], [0.0, 0.27 + up, true]], stone)
		R._mould(g, w, t - 0.19, [[0.07, -0.01], [0.086, -0.008], [0.092, 0.0], [0.086, 0.008], [0.07, 0.01]], R.GILT)
	else:
		R._mould(pl, w, t - top, [[0.0, 0.03], [0.026, 0.03], [0.034, 0.075], [0.06, 0.12, true], [0.1, 0.135, true], [0.1, 0.2, true], [0.12, top + up, true], [0.0, top + up, true]], stone)


# A thin gilt line round a rectangle of wall.
static func _line(g: SurfaceTool, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	F.mitred(g, x1 - x0, y1 - y0, [[0.0, 0.0, 0.15], [0.004, 0.008, 0.1], [0.014, 0.008, 0.1], [0.018, 0.0, 0.15]], R.GILT, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z)))


# The house's own sign: a halo between two wings. On a face that looks along xf's z; `r`: from the middle to a wing's tip.
static func emblem(k: Dictionary, xf: Transform3D, r: float) -> void:
	FK.into(FK.s(k, "mr_gilt"), xf, func(s: SurfaceTool) -> void: _emblem(s, r))


static func _emblem(s: SurfaceTool, r: float) -> void:
	for sg: float in [-1.0, 1.0]:
		for i in 6:   # long feathers, the lowest the longest but one
			var a := deg_to_rad(-14.0 + 15.0 * i)
			var from := Vector2(0.2 * r, -0.05 * r + 0.016 * r * i)
			R._leaf_flat(s, Vector3(from.x * sg, from.y, 0.002 * i), Vector2(cos(a) * sg, sin(a)), r * [0.7, 0.8, 0.8, 0.72, 0.6, 0.46][i], r * 0.13, 0.026 * r + 0.004, R.GILT)
		for i in 4:   # short ones over them
			var a := deg_to_rad(-6.0 + 20.0 * i)
			R._leaf_flat(s, Vector3(sg * 0.19 * r, -0.03 * r + 0.014 * r * i, 0.02 * r + 0.006), Vector2(cos(a) * sg, sin(a)), r * [0.4, 0.42, 0.38, 0.3][i], r * 0.12, 0.03 * r, W.al(R.GILT, 0.05))
	FK.into(s, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.012)), func(t: SurfaceTool) -> void:
		var q := 0.045 * r
		var m := 0.2 * r
		FK.turn(t, [[m + q, 0.0, R.GILT], [m + q * 0.6, q * 0.9], [m, q * 1.2], [m - q * 0.6, q * 0.9], [m - q, 0.0]], 24))
	R._star(s, Transform3D(Basis(), Vector3(0, 0, 0.004)), 0.13 * r, 0.03 * r, R.GILT, true)


# A flat pilaster, fluted in gilt, a gilt foot, a head of leaves. l, r: is that side one to be seen (a wall's end is not: its other half is
# the neighbor's).
static func _pilaster(k: Dictionary, x0: float, x1: float, l: bool, r: bool, y0: float, y1: float, house: bool) -> void:
	var lu := FK.s(k, "mr_lustro")
	var g := FK.s(k, "mr_gilt")
	var d := R.PROUD
	var col := Color(0.88, 0.83, 0.72, 0.1) if house else Color(0.9, 0.86, 0.77, 0.05)
	R._break(lu, x0, x1, l, r, d, 0.0, [[d + 0.016, 0.0], [d + 0.016, y0 - 0.012], [d + 0.006, y0 + 0.004, true], [0.0, y0 + 0.004, true]], GREEN_STONE)
	var a := y0 + 0.128
	var b := y1 - 0.29
	var sd := fposmod(x0 * 0.37 + y0 * 0.21, 0.9)
	R._flat(lu, R._box4(x0, x1, a, b, HT + d), col, Vector3.BACK, sd)
	for sg: float in [-1.0, 1.0]:
		var x := x0 if sg < 0.0 else x1
		var open := l if sg < 0.0 else r
		var lo := a if open else y0 + 0.138   # (at a wall's end the gilt has a flat end in the same plane)
		var hi := b if open else y1 - 0.3
		R._flat(lu, [Vector3(x, lo, HT), Vector3(x, lo, HT + d), Vector3(x, hi, HT + d), Vector3(x, hi, HT)], col, Vector3(sg, 0, 0), sd)
	# flutes: gilt reeds, the same distance apart over a joint between two walls
	var mid := (x0 + x1) * 0.5 if l == r else (x1 if l else x0)
	for i in 5:
		var x := mid + (i - 2) * 0.078
		if x > x0 + 0.02 and x < x1 - 0.02 and b - a > 0.5:
			R._bar(g, Vector3(x, (a + b) * 0.5, HT + d), Vector3.BACK, Vector3.RIGHT, Vector3(0.018, b - a - 0.14 - 0.05 * absi(i - 2), 0.012), R.GILT)
	R._break(g, x0, x1, l, r, d, y0, [[d, 0.0], [d + 0.026, 0.0], [d + 0.026, 0.055], [d + 0.018, 0.063, true], [d + 0.027, 0.08], [d + 0.018, 0.098], [d + 0.006, 0.106, true], [d + 0.006, 0.13], [d, 0.138]], R.GILT)
	R._break(g, x0, x1, l, r, d, y1 - 0.3, [[d, 0.0], [d + 0.014, 0.006], [d + 0.014, 0.024], [d + 0.003, 0.03, true], [d + 0.006, 0.11], [d + 0.018, 0.17], [d + 0.042, 0.215], [d + 0.052, 0.226, true], [d + 0.052, 0.28, true], [d + 0.044, 0.3, true], [d, 0.3, true]], R.GILT)
	var n := 3 if x1 - x0 > 0.4 else 2
	for i in n:   # feathers up the bell
		R._leaf_up(g, Vector3(lerpf(x0, x1, (i + 0.5) / n), y1 - 0.272, HT + d + 0.002), (x1 - x0) / n * 0.94, 0.19, 0.042, W.al(R.GILT, 0.05))


# --- behind the stage

# Brick under many coats of paint, dark up to the height of a cart, a black pipe along it.
static func _backstage(k: Dictionary, w: float, h: float, t: float, o: Rect2, busy: Rect2, low: bool) -> void:
	var br := FK.s(k, "ch_brick")
	var from := 0.0
	if low:
		R._face(br, Rect2(-w * 0.5, 0.0, w, minf(1.4, h)), o, HT, DARK_PAINT)
		R._face(br, Rect2(-w * 0.5, 1.4, w, minf(0.08, h - 1.4)), o, HT, Color(0.62, 0.47, 0.2, 0.9))
		from = 1.48
		R._mould(FK.s(k, "x_boards"), w, 0.0, [[0.026, 0.0], [0.026, 0.16], [0.018, 0.17, true], [0.0, 0.17]], TIMBER_DARK, busy)
	if h > from:
		R._face(br, Rect2(-w * 0.5, from, w, h - from), o, HT, GRAY)
	var y := 2.92 if low else t - 1.1
	if t - y > 0.22 and y > 0.5:
		var ir := FK.s(k, "x_iron")
		for s: Array in W._spans(w, y - 0.1, y + 0.1, busy):
			FK.sweep(ir, [Vector3(s[0], y, HT + 0.06), Vector3(s[1], y, HT + 0.06)], [0.028, 0.028], R.IRON, 8)
			var n := maxi(roundi((float(s[1]) - s[0]) / 1.5), 1)
			for i in n:
				var x := lerpf(s[0], s[1], (i + 0.5) / n)
				F.board(ir, Vector3(x, y, HT + 0.05), Vector3(0.035, 0.085, 0.1), R.IRON, 1, 0.004, 0.0)
	if h > t and t > 3.6:   # (what carries the ceiling)
		R._mould(FK.s(k, "x_boards"), w, t - 0.1, [[0.0, 0.0], [0.06, 0.0], [0.066, 0.008, true], [0.066, 0.12, true], [0.0, 0.12, true]], TIMBER_DARK)


# --- the practice rooms

# Walnut up to the hip, over it felt in diamonds, so that the neighbors needn't hear it. They do.
static func _practice(k: Dictionary, w: float, h: float, t: float, o: Rect2, busy: Rect2) -> void:
	var wd := FK.s(k, "mr_wood")
	var dado := minf(1.15, t * 0.42)
	var up := 0.01 if h > t else 0.0
	R._face(wd, Rect2(-w * 0.5, 0.0, w, dado), o, HT, WALNUT_DARK)
	R._face(FK.s(k, "ch_quilt"), Rect2(-w * 0.5, dado, w, h - dado), o, HT, HONEY, Vector2(maxi(roundi(w / 0.3), 1) * 0.3 / w, 1.0), Vector2(w * 0.5, 0.0))   # (whole diamonds, so that they run on)
	_walnut(k, w, 0.0, dado, 0.6, busy)
	R._mould(wd, w, t - 0.2, [[0.0, 0.0], [0.018, 0.0], [0.024, 0.05], [0.05, 0.11], [0.082, 0.14], [0.082, 0.16, true], [0.094, 0.168, true], [0.094, 0.2 + up, true], [0.0, 0.2 + up, true]], WALNUT)
	R._mould(FK.s(k, "mr_gilt"), w, t - 0.215, [[0.0, -0.008], [0.01, -0.006], [0.01, 0.006], [0.0, 0.008]], R.GILT)


# Panels in walnut from y0 to y1 between a foot and a rail.
static func _walnut(k: Dictionary, w: float, y0: float, y1: float, each: float, busy: Rect2) -> void:
	var wd := FK.s(k, "mr_wood")
	if y0 < 0.01:
		R._mould(wd, w, 0.0, [[0.03, 0.0], [0.03, 0.14], [0.024, 0.152, true], [0.012, 0.165], [0.0, 0.18]], WALNUT, busy)
	R._mould(wd, w, y1, [[0.0, -0.075], [0.01, -0.072], [0.014, -0.05], [0.028, -0.022, true], [0.042, -0.014], [0.042, 0.012, true], [0.034, 0.022], [0.0, 0.026, true]], WALNUT, busy)
	R._panels(k, "mr_wood", w, each, y0 + (0.23 if y0 < 0.01 else 0.09), y1 - 0.13, busy, WALNUT, WALNUT.lightened(0.05), 0.1)


# --- the music library

# Walnut in orders of panels, a rail at a doorway's head between them, over it a frieze of feathers in gold on green. The rails keep their
# distance from the ceiling: beside a doorway that stands higher (steps lead up to it) they run on.
static func _library(k: Dictionary, w: float, h: float, t: float, o: Rect2, busy: Rect2) -> void:
	var wd := FK.s(k, "mr_wood")
	var frieze := t - 0.8 if t > 2.9 else t - 0.2
	var tiers := [0.0, 0.95, t - 2.22, frieze] if t > 4.6 else ([0.0, t - 2.22, frieze] if t > 3.9 else [0.0, minf(0.95, t * 0.3), frieze])
	var up := 0.01 if h > t else 0.0
	R._face(wd, Rect2(-w * 0.5, 0.0, w, frieze), o, HT, WALNUT_DARK)
	R._face(FK.s(k, "ch_train"), Rect2(-w * 0.5, frieze, w, h - frieze), o, HT, W.al(PEACOCK, 1.0), Vector2(maxi(roundi(w / 0.44), 1) * 0.44 / w, 1.0), Vector2(w * 0.5, -frieze))
	for i in tiers.size() - 1:
		_walnut(k, w, tiers[i], tiers[i + 1], 1.0 if i == 1 else 0.75, busy)
	var g := FK.s(k, "mr_gilt")
	R._mould(g, w, frieze + 0.035, [[0.0, -0.008], [0.012, -0.007], [0.012, 0.007], [0.0, 0.008]], R.GILT, busy)
	R._mould(g, w, t - 0.215, [[0.0, -0.008], [0.012, -0.007], [0.012, 0.007], [0.0, 0.008]], R.GILT)
	R._mould(wd, w, t - 0.2, [[0.0, 0.0], [0.018, 0.0], [0.024, 0.05], [0.05, 0.11], [0.082, 0.14], [0.082, 0.16, true], [0.094, 0.168, true], [0.094, 0.2 + up, true], [0.0, 0.2 + up, true]], WALNUT)


# --- the tea room

static func _tea(k: Dictionary, w: float, h: float, t: float, o: Rect2, busy: Rect2) -> void:
	var st := FK.s(k, "mr_paint")
	var dado := t - 3.9 if t > 3.9 and t < 4.6 else minf(1.1, t * 0.4)   # (a doorway that stands higher: its rail runs on from its neighbors')
	var up := 0.01 if h > t else 0.0
	var n := maxi(roundi(w / 0.26), 1)   # (whole stripes)
	R._face(st, Rect2(-w * 0.5, 0.0, w, dado), o, HT, MILK)
	R._face(FK.s(k, "ch_stripe"), Rect2(-w * 0.5, dado, w, h - dado), o, HT, Color(0.2, 0.47, 0.46, 0.85), Vector2(n * 0.26 / w, 1.0), Vector2(w * 0.5, 0.0))
	R._mould(st, w, 0.0, [[0.026, 0.0], [0.026, 0.15], [0.02, 0.162, true], [0.008, 0.18], [0.0, 0.19]], MILK, busy)
	R._mould(st, w, dado, [[0.0, -0.06], [0.012, -0.06], [0.016, -0.035], [0.036, -0.012, true], [0.052, -0.012, true], [0.052, 0.01, true], [0.046, 0.016, true], [0.0, 0.016, true]], MILK, busy)
	if dado > 0.6:
		R._panels(k, "mr_paint", w, 0.42, 0.24, dado - 0.11, busy, MILK, MILK.lightened(0.15), 0.07)
	R._mould(st, w, t - 0.2, [[0.0, 0.0], [0.014, 0.0], [0.014, 0.05], [0.03, 0.07, true], [0.052, 0.12], [0.082, 0.15], [0.082, 0.2 + up, true], [0.0, 0.2 + up, true]], MILK)


# --- costumes, cloakroom, box office

# Boards painted long ago, sage below and cream over it, a rail of pegs between.
static func _boards(k: Dictionary, w: float, h: float, t: float, o: Rect2, busy: Rect2) -> void:
	var st := FK.s(k, "mr_paint")
	var up := 0.01 if h > t else 0.0
	var n := maxi(roundi(w / 0.115), 1)
	var c := W.al(SAGE.lightened(0.12), 0.9)
	var y := 1.78 if t > 2.38 else h
	R._face(FK.s(k, "ch_boards"), Rect2(-w * 0.5, 0.0, w, y), o, HT, SAGE, Vector2(n * 0.115 / w, 1.0), Vector2(w * 0.5, 0.0))
	R._mould(st, w, 0.0, [[0.026, 0.0], [0.026, 0.14], [0.018, 0.152, true], [0.0, 0.16]], c, busy)
	R._mould(st, w, t - 0.16, [[0.0, 0.0], [0.016, 0.0], [0.024, 0.05], [0.06, 0.1], [0.06, 0.16 + up, true], [0.0, 0.16 + up, true]], c)
	if y == h:
		return
	R._face(FK.s(k, "ch_boards"), Rect2(-w * 0.5, y, w, h - y), o, HT, CREAM, Vector2(n * 0.115 / w, 1.0), Vector2(w * 0.5, 0.0))
	R._mould(st, w, y, [[0.0, -0.05], [0.018, -0.05], [0.024, -0.044, true], [0.024, 0.044, true], [0.018, 0.05, true], [0.0, 0.05, true]], c, busy)
	var m := maxi(roundi(w / 0.45), 1)
	for i in m:
		var x := -w * 0.5 + w * (i + 0.5) / m
		if busy.size.x > 0.0 and x > busy.position.x - 0.05 and x < busy.end.x + 0.05 and busy.end.y > y - 0.1:
			continue
		FK.into(FK.s(k, "mr_brass"), Transform3D(Basis(Vector3.RIGHT, PI * 0.42), Vector3(x, y, HT + 0.022)), func(s: SurfaceTool) -> void:
			FK.turn(s, [[0.013, 0.0, R.BRASS], [0.009, 0.012], [0.008, 0.05], [0.016, 0.06], [0.015, 0.074], [0.0, 0.08]], 8))


# ---------------------------------------------------------------- round a doorway, as its room would have it

static func _surround(k: Dictionary, w: float, t: float, room: int, o: Rect2) -> void:
	var a := _around(w, t, room, o)
	if room in ORDERS:
		W._frame(FK.s(k, "mr_lustro"), o, [[-a, HT, 0.0], [-a, HT + 0.042, 0.0], [-a + 0.012, HT + 0.05, 0.0], [-a + 0.045, HT + 0.05, 0.0], [-a + 0.05, HT + 0.032, 0.0, true], [-0.05, HT + 0.032, 0.0], [-0.045, HT + 0.044, 0.0, true], [-0.012, HT + 0.044, 0.0], [0.0, HT + 0.034, 0.0]] + R._reveal(HT + 0.034, 0.0).slice(1), MARBLE)
		if a > 0.12:
			for n: float in [-a + 0.05, -0.065]:
				W._frame(FK.s(k, "mr_gilt"), o, [[n - 0.002, HT + 0.03, 0.15], [n + 0.002, HT + 0.046, 0.1], [n + 0.01, HT + 0.046, 0.1], [n + 0.015, HT + 0.03, 0.15]], R.GILT)
		if _crown(w, t, room, o) > 0.0:
			_overdoor(k, o.end.y + a, o.size.x * 0.5 + a)
		return
	match room:
		2, 10:
			var c := Color(0.09, 0.24, 0.25, 0.8)
			W._frame(FK.s(k, "mr_paint"), o, [[-a, HT, 1.0], [-a, HT + 0.03, 0.8], [-a + 0.008, HT + 0.036, 0.8], [-0.012, HT + 0.036, 1.0], [0.0, HT + 0.026, 0.6, true]] + R._reveal(HT + 0.026, 0.9).slice(1), c)
			for sg: float in [-1.0, 1.0]:   # steel where carts have hit it
				F.board(FK.s(k, "x_iron"), Vector3(sg * (o.size.x * 0.5 + 0.03), 0.55, HT + 0.038), Vector3(0.056, 1.1, 0.008), Color(0.4, 0.41, 0.4, 0.35), 1, 0.002, 0.0)
		3, 4:
			W._frame(FK.s(k, "mr_wood"), o, [[-a, HT, 1.0], [-a, HT + 0.045, 0.5], [-a + 0.01, HT + 0.052, 0.4], [-a + 0.035, HT + 0.052, 0.7], [-a + 0.045, HT + 0.032, 0.4, true], [-0.045, HT + 0.026, 1.0], [-0.036, HT + 0.042, 0.4, true], [-0.01, HT + 0.042, 0.6], [0.0, HT + 0.032, 0.3]] + R._reveal(HT + 0.032, 1.0).slice(1), WALNUT)
			W._frame(FK.s(k, "mr_gilt"), o, [[-0.056, HT + 0.022, 0.4], [-0.054, HT + 0.036, 0.6], [-0.048, HT + 0.038, 0.7], [-0.042, HT + 0.036, 0.6]], R.GILT)
		5:
			W._frame(FK.s(k, "mr_paint"), o, [[-a, HT, 1.0], [-a, HT + 0.03, 0.8], [-a + 0.01, HT + 0.036, 0.8], [-a * 0.7, HT + 0.028, 1.0], [-a * 0.5, HT + 0.036, 1.0], [-a * 0.3, HT + 0.028, 1.0], [-0.01, HT + 0.036, 0.8], [0.0, HT + 0.03, 0.8]] + R._reveal(HT + 0.03, 1.0).slice(1), MILK)
			if a > 0.12:   # a block with a star on it in each upper corner
				for sg: float in [-1.0, 1.0]:
					var c := Vector3(sg * (o.size.x * 0.5 + a * 0.5), o.end.y + a * 0.5, HT)
					F.board(FK.s(k, "mr_paint"), c + Vector3(0, 0, 0.022), Vector3(a + 0.01, a + 0.01, 0.044), MILK, 0, 0.004, 0.0)
					R._star(FK.s(k, "mr_gilt"), Transform3D(Basis(), c + Vector3(0, 0, 0.044)), a * 0.4, 0.012, R.GILT)
		7:
			W._frame(FK.s(k, "mr_paint"), o, [[-a, HT, 1.0], [-a, HT + 0.03, 0.8], [-a + 0.008, HT + 0.036, 0.8], [-0.03, HT + 0.036, 1.0], [-0.024, HT + 0.028, 0.9, true], [0.0, HT + 0.022, 0.8]] + R._reveal(HT + 0.022, 1.0).slice(1), SAGE.lightened(0.12))
		_:
			var wd := FK.s(k, "x_boards")
			for sg: float in [-1.0, 1.0]:
				F.board(wd, Vector3(sg * (o.size.x * 0.5 + 0.095), o.end.y * 0.5, 0.0175), Vector3(0.19, o.end.y, 0.205), W.al(W.TIMBER, 0.5), 1, 0.008, 0.014)
				F.board(FK.s(k, "x_iron"), Vector3(sg * (o.size.x * 0.5 + 0.095), o.end.y * 0.5, HT + 0.05), Vector3(0.2, 0.06, 0.012), W.IRON, 0, 0.003, 0.0)
			F.board(wd, Vector3(0.0, o.end.y + 0.1, 0.02), Vector3(o.size.x + 0.5, 0.2, 0.21), W.al(W.TIMBER_DARK, 0.5), 0, 0.009, 0.014)


# Over a doorway of the house: a green board in gilt with the house's sign on it and two sprays of laurel, a shelf of marble over that.
static func _overdoor(k: Dictionary, y: float, half: float) -> void:
	var g := FK.s(k, "mr_gilt")
	R._break(FK.s(k, "mr_lustro"), -half + 0.04, half - 0.04, true, true, 0.03, y, [[0.03, -0.004], [0.03, 0.3], [0.0, 0.3, true]], DEEP)
	R._break(FK.s(k, "mr_lustro"), -half + 0.04, half - 0.04, true, true, 0.03, y + 0.3, [[0.03, -0.001], [0.05, 0.02], [0.07, 0.04], [0.1, 0.055], [0.1, 0.07, true], [0.116, 0.078, true], [0.116, 0.112, true], [0.0, 0.125, true]], MARBLE)
	_line(g, -half + 0.07, half - 0.07, y + 0.025, y + 0.275, HT + 0.03)
	emblem(k, Transform3D(Basis(), Vector3(0, y + 0.145, HT + 0.03)), minf(0.34, half - 0.15))
	if half > 0.8:
		for sg: float in [-1.0, 1.0]:
			R._laurel(g, Vector3(sg * 0.42, y + 0.15, HT + 0.03), sg, minf(half - 0.62, 1.4), R.GILT)


# ---------------------------------------------------------------- ceilings (their origin is the middle of the underside)

static func ceiling_up() -> float:
	return UP


static func ceiling_lamps(w: float, d: float) -> Array:
	return R.ceiling_lamps(w, d, 0)


# A plaster border with a cornice's underside in it, a field a hand higher, in it a gilt line and round each lamp a rose. Look 1: no roses.
static func ceiling(k: Dictionary, w: float, d: float, look: int) -> void:
	var pl := FK.s(k, "mr_plaster")
	var g := FK.s(k, "mr_gilt")
	var b := minf(0.42, minf(w, d) * 0.14)
	var c := Color(0.89, 0.85, 0.76, 0.5)
	var left := F.mitred(pl, w, d, [[0.0, UP, 0.5], [b, UP, 0.5], [b + 0.01, UP - 0.012, 0.5, true], [b + 0.016, UP - 0.05, 0.5], [b + 0.05, UP - 0.09, 0.5], [b + 0.1, UP - 0.115, 0.5], [b + 0.11, UP - 0.13, 0.5, true], [b + 0.13, UP - 0.14, 0.5, true]], c, R._down(Vector3(0, UP, 0)))
	var y := 0.14
	R._flat(pl, [Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)].map(func(p: Vector3) -> Vector3: return Vector3(p.x * left.x, y, p.z * left.y)), c.lightened(0.1), Vector3.DOWN)
	F.mitred(g, w - b * 2.0 + 0.05, d - b * 2.0 + 0.05, [[0.0, 0.0, 0.15], [0.006, 0.01, 0.1], [0.018, 0.01, 0.1], [0.024, 0.0, 0.15]], R.GILT, R._down(Vector3.ZERO))
	F.mitred(g, left.x - 0.3, left.y - 0.3, [[0.0, 0.0, 0.15], [0.005, 0.009, 0.1], [0.02, 0.009, 0.1], [0.025, 0.0, 0.15]], R.GILT, R._down(Vector3(0, y, 0)))
	for p: Vector2 in ceiling_lamps(w, d):
		_rose(k, Vector3(p.x, y, p.y), 0.62 if look == 0 else 0.0)
	var top := FK.s(k, "mr_back")
	var ends := [Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)].map(func(p: Vector3) -> Vector3: return p * Vector3(w, 0, d))
	R._flat(top, ends.map(func(p: Vector3) -> Vector3: return p + Vector3(0, UP + 0.2, 0)), IVORY.darkened(0.5), Vector3.UP)
	for i in 4:
		var a: Vector3 = ends[i]
		var e: Vector3 = ends[(i + 1) % 4]
		R._flat(top, [a, e, e + Vector3(0, UP + 0.2, 0), a + Vector3(0, UP + 0.2, 0)], IVORY.darkened(0.5), [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][i])


# A lamp of opal glass on a ceiling, sixteen gilt feathers round it (r: how far they reach; 0: none).
static func _rose(k: Dictionary, at: Vector3, r: float) -> void:
	var g := FK.s(k, "mr_gilt")
	var flat := R._down(at)
	if r > 0.0:
		FK.into(g, flat, func(s: SurfaceTool) -> void:
			for i in 16:
				var a := TAU * i / 16.0
				R._leaf_flat(s, Vector3(cos(a), sin(a), 0) * 0.19, Vector2(cos(a), sin(a)), (r - 0.19) * (1.0 if i % 2 == 0 else 0.68), 0.11, 0.022, R.GILT))
	FK.into(g, flat * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), func(s: SurfaceTool) -> void:
		FK.turn(s, [[0.235, 0.0, R.GILT], [0.23, 0.03], [0.215, 0.045], [0.2, 0.045], [0.195, 0.03]], 24))
	FK.into(FK.s(k, "w_lit"), flat * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), func(s: SurfaceTool) -> void:
		FK.turn(s, [[0.2, 0.03, Color(1.0, 0.86, 0.64, 0.62)], [0.18, 0.08], [0.13, 0.12], [0.07, 0.14], [0.0, 0.146]], 24))


static func ceiling_solids(w: float, d: float) -> Array:
	var hw := w * 0.5
	var hd := d * 0.5
	var b := minf(0.42, minf(w, d) * 0.14)
	return [R._solid(-hw, hw, 0.14, UP + 0.2, -hd, hd), R._solid(-hw, -hw + b, 0.0, 0.14, -hd, hd), R._solid(hw - b, hw, 0.0, 0.14, -hd, hd),
			R._solid(-hw + b, hw - b, 0.0, 0.14, -hd, -hd + b), R._solid(-hw + b, hw - b, 0.0, 0.14, hd - b, hd)]


# ---------------------------------------------------------------- the painted dome

const OPEN := 6.5                           # the round opening
const RISE := 2.5                           # how high the dome goes over the ceiling
const SIDES := 96

# The shell at angle th from the rim (0) to the top (PI / 2): a flat dome.
static func _shell_at(th: float) -> Vector2:
	return Vector2((OPEN - 0.18) * cos(th), 0.35 + (RISE - 0.35) * sin(th))


static func _lathe_at(st: SurfaceTool, at: Vector3, prof: Array, n: int, col: Color) -> void:
	FK.into(st, Transform3D(Basis(), at), func(s: SurfaceTool) -> void: R._lathe(s, prof, n, col))


static func dome(k: Dictionary) -> void:
	var pl := FK.s(k, "mr_plaster")
	var g := FK.s(k, "mr_gilt")
	var c := Color(0.89, 0.85, 0.76, 0.5)
	var hx := DOME.x * 0.5
	var hz := DOME.z * 0.5
	# the flat ceiling: a ring out to a square, then the rest
	var q := 7.9
	FK.grp(pl, 0.3)
	for i in SIDES:
		var e := []
		for j: int in [i, i + 1]:
			var a := TAU * j / SIDES
			var dir := Vector2(cos(a), sin(a))
			e.append([dir * OPEN, dir * q / maxf(absf(dir.x), absf(dir.y))])
		var pts := []
		for p: Vector2 in [e[0][0], e[0][1], e[1][1], e[1][0]]:
			pts.append([Vector3(p.x, 0, p.y), c, p])
		FK.quad(pl, pts[0], pts[1], pts[2], pts[3], Vector3.DOWN)
	for r: Rect2 in [Rect2(-hx, -hz, hx - q, hz * 2.0), Rect2(q, -hz, hx - q, hz * 2.0), Rect2(-q, -hz, q * 2.0, hz - q), Rect2(-q, q, q * 2.0, hz - q)]:
		R._flat(pl, [Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0, r.position.y), Vector3(r.end.x, 0, r.end.y), Vector3(r.position.x, 0, r.end.y)], c, Vector3.DOWN)
	# the opening's edge: steps of plaster, gilt between them, a wreath of feathers
	R._lathe(pl, [[OPEN - 0.18, 0.35], [OPEN - 0.14, 0.2], [OPEN - 0.06, 0.12, true], [OPEN - 0.06, -0.08, true], [OPEN - 0.02, -0.1], [OPEN + 0.1, -0.09, true], [OPEN + 0.12, -0.05, true], [OPEN + 0.4, -0.05, true], [OPEN + 0.42, -0.085, true], [OPEN + 0.52, -0.075], [OPEN + 0.6, -0.05], [OPEN + 0.62, 0.0]], SIDES, c.lightened(0.12))
	R._lathe(g, [[OPEN + 0.62, 0.0], [OPEN + 0.64, -0.036], [OPEN + 0.69, -0.03], [OPEN + 0.7, 0.0]], SIDES, R.GILT)
	R._lathe(g, [[OPEN - 0.055, 0.0], [OPEN - 0.085, -0.02], [OPEN - 0.085, -0.095], [OPEN - 0.06, -0.125], [OPEN - 0.01, -0.125], [OPEN + 0.02, -0.095]], SIDES, R.GILT)
	FK.into(g, R._down(Vector3(0, -0.051, 0)), func(s: SurfaceTool) -> void:
		for i in 96:
			var a := TAU * (i + 0.5) / 96.0
			var on := Vector3(cos(a), sin(a), 0) * (OPEN + 0.26)
			var turn := Vector2(-sin(a), cos(a))
			for e: float in [-1.0, 1.0]:
				R._leaf_flat(s, on, (turn * 0.8 + Vector2(cos(a), sin(a)) * 0.45 * e).normalized(), 0.3, 0.095, 0.022, R.GILT))
	# the sky
	var sky := FK.s(k, "ch_sky")
	var rows := 14
	FK.grp(sky, 0.0)
	var along := [0.0]   # (how far each row is from the middle, over the curve: the picture isn't drawn out down the sides)
	for i in range(rows - 1, -1, -1):
		along.push_front(float(along[0]) + _shell_at(PI * 0.5 * i / rows).distance_to(_shell_at(PI * 0.5 * (i + 1) / rows)))
	for i in rows:
		var a0 := _shell_at(PI * 0.5 * i / rows)
		var a1 := _shell_at(PI * 0.5 * (i + 1) / rows)
		for j in SIDES:
			var pts := []
			for e: Array in [[a0, j, i], [a0, j + 1, i], [a1, j + 1, i + 1], [a1, j, i + 1]]:
				var a := TAU * (int(e[1]) % SIDES) / SIDES
				var p: Vector2 = e[0]
				pts.append([Vector3(cos(a) * p.x, p.y, sin(a) * p.x), Color(1, 1, 1, 0.8), Vector2(cos(a), sin(a)) * float(along[e[2]])])
			var m := TAU * (j + 0.5) / SIDES
			FK.tri(sky, pts[0], pts[1], pts[2], Vector3(-cos(m), -1.2, -sin(m)))
			if i < rows - 1:
				FK.tri(sky, pts[0], pts[2], pts[3], Vector3(-cos(m), -1.2, -sin(m)))
	# what the chandelier hangs from
	FK.into(g, R._down(Vector3(0, RISE + 0.004, 0)), func(s: SurfaceTool) -> void:
		for i in 24:
			var a := TAU * i / 24.0
			R._leaf_flat(s, Vector3(cos(a), sin(a), -0.02) * 0.2, Vector2(cos(a), sin(a)), 0.75 if i % 2 == 0 else 0.5, 0.13, 0.05, R.GILT))
	R._lathe(g, [[0.0, RISE - 0.28], [0.06, RISE - 0.26], [0.12, RISE - 0.16], [0.25, RISE - 0.1], [0.34, RISE - 0.07], [0.36, RISE]], 24, R.GILT)
	# the four corners round it, and a long field at either end
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			emblem(k, R._down(Vector3(sx * 6.55, 0, sz * 6.75)) * Transform3D(Basis(Vector3.BACK, sx * sz * -PI * 0.25 + (0.0 if sz < 0.0 else PI)), Vector3.ZERO), 1.15)
		var mid := Vector3(sx * 13.0, 0, 0)
		F.mitred(pl, 8.6, 16.2, [[0.0, 0.0, 0.5], [0.02, 0.05, 0.5], [0.1, 0.07, 0.5], [0.18, 0.05, 0.5], [0.2, 0.0, 0.5]], c.lightened(0.12), R._down(mid))
		F.mitred(g, 8.0, 15.6, [[0.0, 0.0, 0.15], [0.01, 0.016, 0.1], [0.035, 0.016, 0.1], [0.045, 0.0, 0.15]], R.GILT, R._down(mid))
		for z: float in [-5.2, 0.0, 5.2]:
			_medal(k, mid + Vector3(0, 0, z))
	# from above and at the sides (nobody gets there; a wall's top doesn't end in nothing)
	var top := FK.s(k, "mr_back")
	var ex := hx - 0.012   # (inside the walls' ends and backs: two faces in one plane flicker)
	var ez := hz - 0.012
	var ends := [Vector3(-ex, 0, -ez), Vector3(ex, 0, -ez), Vector3(ex, 0, ez), Vector3(-ex, 0, ez)]
	R._flat(top, ends.map(func(p: Vector3) -> Vector3: return p + Vector3(0, RISE + 0.6, 0)), IVORY.darkened(0.5), Vector3.UP)
	for i in 4:
		R._flat(top, [ends[i], ends[(i + 1) % 4], ends[(i + 1) % 4] + Vector3(0, RISE + 0.6, 0), ends[i] + Vector3(0, RISE + 0.6, 0)], IVORY.darkened(0.5), [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][i])


# A round medal of velvet on the ceiling, in it the house's sign, round it a gilt rope and rays.
static func _medal(k: Dictionary, at: Vector3) -> void:
	var g := FK.s(k, "mr_gilt")
	FK.into(FK.s(k, "ch_train"), Transform3D(Basis(), at + Vector3(0, -0.012, 0)), func(s: SurfaceTool) -> void:
		FK.disc(s, 1.5, 0.0, PEACOCK, 48, false))
	_lathe_at(g, at, [[1.47, -0.01], [1.49, -0.05], [1.56, -0.075], [1.63, -0.06], [1.66, 0.0]], 48, R.GILT)
	emblem(k, R._down(at + Vector3(0, -0.014, 0)), 1.2)
	FK.into(g, R._down(at), func(s: SurfaceTool) -> void:
		for i in 32:
			var a := TAU * i / 32.0
			R._leaf_flat(s, Vector3(cos(a), sin(a), 0) * 1.66, Vector2(cos(a), sin(a)), 0.5 if i % 2 == 0 else 0.3, 0.14, 0.02, R.GILT))


static func dome_solids() -> Array:
	var hx := DOME.x * 0.5
	var hz := DOME.z * 0.5
	var out := [R._solid(-hx, -7.9, 0.0, RISE + 0.6, -hz, hz), R._solid(7.9, hx, 0.0, RISE + 0.6, -hz, hz), R._solid(-7.9, 7.9, 0.0, RISE + 0.6, -hz, -7.9), R._solid(-7.9, 7.9, 0.0, RISE + 0.6, 7.9, hz)]
	var n := 24
	var rings := [Vector2(OPEN - 0.05, 0.0), _shell_at(0.0), _shell_at(PI * 0.17), _shell_at(PI * 0.33), Vector2(0.0, RISE)]
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var corner := func(p: Vector2, a: float) -> Vector3: return Vector3(cos(a) * p.x, p.y, sin(a) * p.x)
		var far := func(a: float, y: float) -> Vector3:
			var dir := Vector2(cos(a), sin(a)) * 7.9 / maxf(absf(cos(a)), absf(sin(a)))
			return Vector3(dir.x, y, dir.y)
		var c := ConvexPolygonShape3D.new()   # the ceiling round the opening
		c.points = PackedVector3Array([corner.call(rings[0], a0), corner.call(rings[0], a1), corner.call(rings[1], a0), corner.call(rings[1], a1), far.call(a0, 0.0), far.call(a1, 0.0), far.call(a0, 0.4), far.call(a1, 0.4)])
		out.append([c, Vector3.ZERO, false])
		for j in range(1, rings.size() - 1):   # the shell
			var pts := PackedVector3Array()
			for up: float in [0.0, 0.3]:
				for a: float in [a0, a1]:
					pts.append((corner.call(rings[j], a) as Vector3) + Vector3(0, up, 0))
					pts.append((corner.call(rings[j + 1], a) as Vector3) + Vector3(0, up, 0))
			var s := ConvexPolygonShape3D.new()
			s.points = pts
			out.append([s, Vector3.ZERO, false])
	return out


# ---------------------------------------------------------------- the column under a balcony

static func column(k: Dictionary) -> void:
	var lu := FK.s(k, "mr_pillar")
	var g := FK.s(k, "x_gilt")
	var top := 3.7
	var c := Color(0.89, 0.84, 0.74, 0.1)
	F.board(lu, Vector3(0, 0.07, 0), Vector3(0.6, 0.14, 0.6), GREEN_STONE, 0, 0.012, 0.0)
	R._lathe(lu, [[0.27, 0.14], [0.28, 0.17], [0.27, 0.2], [0.235, 0.215, true], [0.225, 0.8], [0.24, 0.82, true], [0.24, 0.86], [0.21, 0.875, true]], 24, DEEP)
	R._lathe(g, [[0.23, 0.205], [0.252, 0.212], [0.252, 0.232], [0.23, 0.24]], 24, R.GILT)
	R._lathe(g, [[0.222, 0.79], [0.25, 0.8], [0.262, 0.835], [0.25, 0.87], [0.19, 0.89, true], [0.186, 0.93]], 24, R.GILT)
	var b := top - 0.5
	FK.grp(lu, 0.4)   # a fluted shaft
	var n := 48
	var row := func(y: float, r: float) -> Array:
		var out := []
		for i in n + 1:
			var a := TAU * (i % n) / n
			var rr := r - (0.012 if i % 3 == 1 else 0.0)
			out.append([Vector3(cos(a) * rr, y, sin(a) * rr), c, Vector2(absf(float(i) / n - 0.5) * TAU * r, y)])
		return out
	var rows := []
	for i in 4:
		var v := i / 3.0
		rows.append(row.call(lerpf(0.9, b, v), 0.182 + 0.005 * sin(v * PI) - 0.026 * v * v))
	for i in 3:
		for j in n:
			var m := TAU * (j + 0.5) / n
			FK.quad(lu, rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j], Vector3(cos(m), 0, sin(m)))
	R._lathe(g, [[0.15, b - 0.012], [0.176, b + 0.002], [0.176, b + 0.024], [0.152, b + 0.032, true], [0.15, b + 0.06]], 24, R.GILT)
	var y0 := b + 0.045
	R._lathe(g, [[0.148, y0], [0.152, y0 + 0.12], [0.172, y0 + 0.23], [0.24, y0 + 0.32], [0.23, y0 + 0.35, true]], 24, W.al(R.GILT, 0.9))
	for ring in 2:
		for i in 8:
			_leaf_round(g, Basis(Vector3.UP, TAU * (i + 0.5 * ring) / 8.0), y0 + 0.004, 0.152, [0.125, 0.115][ring], [0.19, 0.325][ring], [0.05, 0.1][ring], W.al(R.GILT, 0.05))
	F.board(g, Vector3(0, top - 0.095, 0), Vector3(0.48, 0.036, 0.48), R.GILT, 0, 0.012, 0.0)
	F.board(lu, Vector3(0, top - 0.0385, 0), Vector3(0.55, 0.077, 0.55), MARBLE, 0, 0.012, 0.0)
	F.board(lu, Vector3(0, 3.846, 0), Vector3(0.36, 0.296, 0.36), MARBLE, 0, 0.006, 0.0)   # (goes on into the floor over it)


# museum_room.gd's leaf round a bell, for a slimmer one: rounder across, its back drawn all the way down.
static func _leaf_round(st: SurfaceTool, turned: Basis, y: float, r: float, wide: float, high: float, curl: float, col: Color) -> void:
	for face: float in [1.0, -1.0]:
		FK.sheet(st, 5, 4, func(i: int, j: int) -> Array:
			var v := i / 5.0
			var f := j / 2.0 - 1.0
			var x: float = f * wide * 0.5 * [0.7, 0.98, 1.0, 0.86, 0.6, 0.0][i]
			var up := high * (v - 0.14 * pow(v, 5.0))
			var out := r + 0.006 + curl * pow(v, 2.6) + 0.02 * (1.0 - absf(f)) * (1.0 - 0.3 * v) - x * x * 2.6
			if i == 0:   # (its foot in the bell)
				out = r - 0.012
			var rim := absf(f) > 0.9 or i in [0, 5]
			return [turned * Vector3(x, y + up, out - (0.0 if face > 0.0 or rim else 0.007)), col, Vector2(x, up)], face < 0.0, 0.4)


static func column_solids() -> Array:
	var shaft := CylinderShape3D.new()
	shaft.radius = 0.185
	shaft.height = 4.0
	var foot := CylinderShape3D.new()
	foot.radius = 0.25
	foot.height = 0.88
	return [R._solid(-0.3, 0.3, 0.0, 0.14, -0.3, 0.3), [foot, Vector3(0, 0.44, 0), false], [shaft, Vector3(0, 2.0, 0), false], R._solid(-0.27, 0.27, 3.58, 3.7, -0.27, 0.27)]


# ---------------------------------------------------------------- the balcony

# In its own coordinates (z -9 the stage, +9 the back wall): two arms 3 m deep, the back 3 m deep, between them corners whose front is a
# quarter circle round (+-11, 2). Its front line, from the west arm's end round to the east one's:
const ARM := 15.0
const BEND := Vector2(11.0, 2.0)
const ROUND := 4.0
const ARC := 14

# [[place (x, z), toward the house, how far along], ...]
static func front_line() -> Array:
	var out := []
	var add := func(p: Vector2, n: Vector2) -> void:
		out.append([p, n, 0.0 if out.is_empty() else float(out[-1][2]) + (out[-1][0] as Vector2).distance_to(p)])
	add.call(Vector2(-ARM, -9.0), Vector2(1, 0))
	for i in ARC + 1:
		var a := PI - PI * 0.5 * i / ARC
		var d := Vector2(cos(a), sin(a))
		add.call(Vector2(-BEND.x, BEND.y) + d * ROUND, -d)
	for i in ARC + 1:
		var a := PI * 0.5 - PI * 0.5 * i / ARC
		var d := Vector2(cos(a), sin(a))
		add.call(BEND + d * ROUND, -d)
	add.call(Vector2(ARM, -9.0), Vector2(-1, 0))
	return out


static func _along(line: Array, s: float) -> Array:
	for i in line.size() - 1:
		if s <= line[i + 1][2] or i == line.size() - 2:
			var f := (s - float(line[i][2])) / (float(line[i + 1][2]) - float(line[i][2]))
			return [(line[i][0] as Vector2).lerp(line[i + 1][0], f), (line[i][1] as Vector2).lerp(line[i + 1][1], f).normalized()]
	return []


# A section [[out toward the house, height, new group?], ...] all along the front, traced up its front, then back.
static func _along_front(st: SurfaceTool, line: Array, prof: Array, col: Color) -> void:
	var up := 0.0
	FK.grp(st, 0.3)
	for j in prof.size() - 1:
		if j > 0 and prof[j].size() > 2 and prof[j][2]:
			FK.grp(st, 0.3)
		var d := Vector2(prof[j + 1][0] - prof[j][0], prof[j + 1][1] - prof[j][1])
		for i in line.size() - 1:
			var q := []
			for e: Array in [[i, j, up], [i + 1, j, up], [i + 1, j + 1, up + d.length()], [i, j + 1, up + d.length()]]:
				var p: Vector2 = line[e[0]][0] + (line[e[0]][1] as Vector2) * float(prof[e[1]][0])
				q.append([Vector3(p.x, prof[e[1]][1], p.y), col, Vector2(line[e[0]][2], e[2])])
			var n: Vector2 = line[i][1] + line[i + 1][1]
			FK.quad(st, q[0], q[1], q[2], q[3], Vector3(n.x * 0.5 * d.y, -d.x, n.y * 0.5 * d.y))
		up += d.length()


# How far the box front swells toward the house at height y.
static func _swell(y: float) -> float:
	return 0.045 + 0.115 * sin(PI * pow(clampf((y - 0.3) / 0.72, 0.0, 1.0), 0.8))


# Ornament made flat (x along, y up, z out) and laid on the front at `s`, following its bend and its swell.
static func _on_front(st: SurfaceTool, line: Array, s: float, y: float, make: Callable) -> void:
	var tmp := FK.begin()
	make.call(tmp)
	var arr := tmp.commit_to_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var u: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var g: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	for i in v.size():
		var on := _along(line, s - v[i].x)   # (the front runs to the left of who looks at it)
		var h := y + v[i].y
		var p: Vector2 = on[0] + (on[1] as Vector2) * (_swell(h) + v[i].z)
		st.set_smooth_group(int(g[i].x))
		st.set_uv2(g[i])
		st.set_uv(u[i])
		st.set_color(c[i])
		st.add_vertex(Vector3(p.x, h, p.y))


static func balcony(k: Dictionary) -> void:
	var line := front_line()
	var pl := FK.s(k, "mr_plaster")
	var g := FK.s(k, "mr_gilt")
	var white := IVORY.lightened(0.12)
	# the front, from the underside up: an edge, a gilt bead, the swelling front, a rail of velvet
	_along_front(pl, line, [[0.0, 0.0], [0.05, 0.0], [0.06, 0.02], [0.05, 0.05, true], [0.09, 0.07, true], [0.09, 0.2, true], [0.06, 0.225], [0.045, 0.25]], white)
	_along_front(g, line, [[0.045, 0.248], [0.08, 0.252], [0.092, 0.274], [0.08, 0.296], [0.045, 0.3]], R.GILT)
	var body := []
	for i in 11:
		var y := 0.3 + 0.072 * i
		body.append([_swell(y), y])
	_along_front(pl, line, body, white)
	_along_front(g, line, [[0.045, 1.018], [0.085, 1.022], [0.1, 1.04], [0.085, 1.058], [0.045, 1.062]], R.GILT)
	_along_front(FK.s(k, "w_velvet"), line, [[0.045, 1.06], [0.11, 1.072], [0.14, 1.105], [0.135, 1.15], [0.1, 1.185], [0.03, 1.2], [-0.05, 1.195], [-0.1, 1.165], [-0.115, 1.12], [-0.1, 1.08], [-0.08, 1.07]], W.al(PEACOCK, 1.0))
	_along_front(FK.s(k, "mr_wood"), line, [[-0.08, 1.075], [-0.08, 0.42, true], [-0.1, 0.41, true], [-0.1, 0.3]], WALNUT)
	_along_front(g, line, [[0.09, 0.1], [0.097, 0.104], [0.097, 0.114], [0.09, 0.118]], R.GILT)
	for sg: float in [-1.0, 1.0]:   # (its two ends, in the wall beside the stage)
		R._flat(FK.s(k, "mr_back"), [Vector2(0.0, 0.6), Vector2(-0.1, 0.0), Vector2(0.05, 0.0), Vector2(0.09, 0.1), Vector2(0.05, 0.3), Vector2(0.14, 0.55), Vector2(0.12, 0.85), Vector2(0.045, 1.05), Vector2(0.12, 1.12), Vector2(0.03, 1.19), Vector2(-0.09, 1.12), Vector2(-0.075, 0.42), Vector2(-0.095, 0.4), Vector2(-0.1, 0.0)].map(func(p: Vector2) -> Vector3: return Vector3(sg * (ARM - p.x), p.y, -9.0)), IVORY, Vector3.FORWARD)
	# on it: the house's sign, a drop of leaves between each two
	var long: float = line[-1][2]
	var n := 38
	for i in n:
		_on_front(g, line, long * (i + 0.5) / n, 0.64, func(s: SurfaceTool) -> void: _emblem(s, 0.5))
		if i > 0:
			_on_front(g, line, long * i / n, 0.66, func(s: SurfaceTool) -> void:
				R._star(s, Transform3D(Basis(), Vector3(0, 0.24, 0.0)), 0.06, 0.016, R.GILT, true)
				for j in 4:
					for e: float in [-1.0, 1.0]:
						R._leaf_flat(s, Vector3(0, 0.15 - 0.105 * j, 0.0), Vector2(e * 0.62, -0.8), 0.14 - 0.018 * j, 0.045, 0.014, R.GILT)
				R._leaf_flat(s, Vector3(0, -0.25, 0.0), Vector2(0, -1), 0.09, 0.04, 0.014, R.GILT))
	# floor and underside: arms, back, corners
	var carpet := FK.s(k, "ch_carpet")
	var fl := Color(0.035, 0.24, 0.26, 0.55)
	for e: Array in [[carpet, 0.3, Vector3.UP, fl], [pl, 0.0, Vector3.DOWN, IVORY]]:
		FK.grp(e[0], 0.3)
		var flat := func(pts: Array) -> void:
			var q := []
			for p: Vector2 in pts:
				q.append([Vector3(p.x, e[1], p.y), e[3], p])
			FK.quad(e[0], q[0], q[1], q[2], q[3], e[2])
		for sg: float in [-1.0, 1.0]:
			flat.call([Vector2(sg * ARM, -9.0), Vector2(sg * 18.0, -9.0), Vector2(sg * 18.0, BEND.y), Vector2(sg * ARM, BEND.y)])
			for i in ARC:
				var pts := []
				for j: int in [i, i + 1]:
					var a := PI * 0.5 * j / ARC
					var d := Vector2(cos(a), sin(a))
					pts.append(d * ROUND)
					pts.append(d * 7.0 / maxf(d.x, d.y))
				flat.call([pts[0], pts[1], pts[3], pts[2]].map(func(p: Vector2) -> Vector2: return Vector2((BEND.x + p.x) * sg, BEND.y + p.y)))
		flat.call([Vector2(-BEND.x, BEND.y + ROUND), Vector2(BEND.x, BEND.y + ROUND), Vector2(BEND.x, 9.0), Vector2(-BEND.x, 9.0)])
	for sg: float in [-1.0, 1.0]:   # (its edges in the walls)
		R._flat(FK.s(k, "mr_back"), [Vector3(18.0 * sg, 0, -9), Vector3(18.0 * sg, 0, 9), Vector3(18.0 * sg, 0.3, 9), Vector3(18.0 * sg, 0.3, -9)], IVORY, Vector3(sg, 0, 0))
		R._flat(FK.s(k, "mr_back"), [Vector3(ARM * sg, 0, -9), Vector3(18.0 * sg, 0, -9), Vector3(18.0 * sg, 0.3, -9), Vector3(ARM * sg, 0.3, -9)], IVORY, Vector3.FORWARD)
	R._flat(FK.s(k, "mr_back"), [Vector3(-18, 0, 9), Vector3(18, 0, 9), Vector3(18, 0.3, 9), Vector3(-18, 0.3, 9)], IVORY, Vector3.BACK)
	# under it, a gilt frame in every bay and a lamp in every other one
	for e: Array in balcony_bays():
		var at := Vector3(e[0], 0.0, e[1])
		if e[2] > 0.0:
			F.mitred(g, e[2], e[3], [[0.0, 0.0, 0.15], [0.006, 0.012, 0.1], [0.026, 0.012, 0.1], [0.032, 0.0, 0.15]], R.GILT, R._down(at))
		_rose(k, at, 0.6)
	# low walls between the boxes on the arms
	var wd := FK.s(k, "mr_wood")
	for sg: float in [-1.0, 1.0]:
		for z: float in BOXES:
			F.board(wd, Vector3(sg * 15.89, 0.74, z), Vector3(1.6, 0.88, 0.06), WALNUT, 0, 0.004, 0.0)
			F.board(wd, Vector3(sg * 16.71, 0.79, z), Vector3(0.09, 0.98, 0.09), WALNUT, 1, 0.006, 0.0)
			FK.sweep(FK.s(k, "w_velvet"), [Vector3(sg * 15.1, 1.2, z), Vector3(sg * 16.7, 1.2, z)], [0.055, 0.055], W.al(PEACOCK, 1.0), 10)
			_lathe_at(g, Vector3(sg * 16.71, 1.28, z), [[0.03, 0.0], [0.02, 0.014], [0.042, 0.045], [0.036, 0.08], [0.0, 0.098]], 12, R.GILT)
			for f: float in [-1.0, 1.0]:
				R._flat(FK.s(k, "ch_plume"), [Vector3(sg * 15.3, 0.45, z + f * 0.0315), Vector3(sg * 16.5, 0.45, z + f * 0.0315), Vector3(sg * 16.5, 1.02, z + f * 0.0315), Vector3(sg * 15.3, 1.02, z + f * 0.0315)], PEACOCK, Vector3(0, 0, f))


const BOXES := [-5.8, -2.6, 0.6]

# Under the balcony: [x, z, a frame this wide and this deep (0: none), ...]
static func balcony_bays() -> Array:
	var out := []
	for sg: float in [-1.0, 1.0]:
		for i in 4:
			out.append([sg * 16.45, -9.0 + 11.0 * (i + 0.5) / 4.0, 2.5, 2.4])
		out.append([sg * 15.6, 6.6, 0.0, 0.0])
	for i in 7:
		out.append([-11.0 + 22.0 * (i + 0.5) / 7.0, 7.45, 2.7, 2.5])
	return out


# Where its columns stand: under the front, 0.45 m in from it.
static func balcony_columns() -> Array:
	var line := front_line()
	var out := []
	for s: float in [3.4, 7.6, 11.0 + PI, 17.283 + 4.4, 17.283 + 8.6]:
		for e: float in [s, float(line[-1][2]) - s]:
			var on := _along(line, e)
			out.append((on[0] as Vector2) - (on[1] as Vector2) * 0.45)
	return out


static func balcony_solids() -> Array:
	var out := [R._solid(-18.0, -ARM, 0.0, 0.3, -9.0, BEND.y), R._solid(ARM, 18.0, 0.0, 0.3, -9.0, BEND.y), R._solid(-BEND.x, BEND.x, 0.0, 0.3, BEND.y + ROUND, 9.0)]
	for sg: float in [-1.0, 1.0]:
		for i in ARC:   # the corners' floor
			var pts := PackedVector3Array()
			for j: int in [i, i + 1]:
				var a := PI * 0.5 * j / ARC
				var d := Vector2(cos(a), sin(a))
				for p: Vector2 in [d * ROUND, d * 7.0 / maxf(d.x, d.y)]:
					for y: float in [0.0, 0.3]:
						pts.append(Vector3((BEND.x + p.x) * sg, y, BEND.y + p.y))
			var c := ConvexPolygonShape3D.new()
			c.points = pts
			out.append([c, Vector3.ZERO, false])
		for z: float in BOXES:
			out.append(R._solid(minf(sg * 15.05, sg * 16.755), maxf(sg * 15.05, sg * 16.755), 0.3, 1.25, z - 0.045, z + 0.045))
	var line := front_line()
	for i in line.size() - 1:   # the front
		var pts := PackedVector3Array()
		for e: Array in [line[i], line[i + 1]]:
			for o: Array in [[-0.1, 0.0], [0.08, 0.0], [0.15, 0.55], [0.13, 1.15], [0.03, 1.2], [-0.1, 1.17]]:
				var p: Vector2 = e[0] + (e[1] as Vector2) * float(o[0])
				pts.append(Vector3(p.x, o[1], p.y))
		var c := ConvexPolygonShape3D.new()
		c.points = pts
		out.append([c, Vector3.ZERO, false])
	return out


# ---------------------------------------------------------------- the foyer's stair

# The museum's flight in this house's colors: walnut and green for blue, a green carpet for a red one.
static func stair(k: Dictionary, look: int) -> void:
	var from := {}
	MuseumStair.stair(from, look)
	var turn := [[R.CRIMSON, PEACOCK], [R.BLUE, DEEP], [R.CREAM, IVORY], [R.STONE, GREEN_STONE], [MuseumStair.TREAD, MARBLE], [MuseumStair.TREAD.darkened(0.06), MARBLE.darkened(0.06)]]
	for b: String in from:
		var arr: Array = (from[b] as SurfaceTool).commit_to_arrays()
		if arr[Mesh.ARRAY_VERTEX] == null:
			continue
		var st := FK.s(k, b)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var u: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var g: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
		var seen := {}
		for i in v.size():
			if not seen.has(c[i]):
				seen[c[i]] = c[i]
				for e: Array in turn:
					if absf(c[i].r - e[0].r) + absf(c[i].g - e[0].g) + absf(c[i].b - e[0].b) < 0.03:
						seen[c[i]] = W.al(e[1], c[i].a)
			st.set_smooth_group(int(g[i].x))
			st.set_uv2(g[i])
			st.set_uv(u[i])
			st.set_color(seen[c[i]])
			st.add_vertex(v[i])


# Four steps of 0.2 x 0.3 up to a doorway 0.8 m over the floor, 2.4 m wide, between two low walls that stand under its piece of wall (3.6 m).
# Its origin is the wall's face; the threshold goes on into the wall.
static func steps(k: Dictionary, walnut: bool) -> void:
	var st := FK.s(k, "mr_wood" if walnut else "mr_paint")
	var lu := FK.s(k, "mr_lustro")
	var g := FK.s(k, "mr_gilt")
	var c := WALNUT if walnut else MILK
	for i in 4:
		var z := 0.9 - 0.3 * i
		var y := 0.2 * (i + 1)
		var deep := 0.31 if i == 3 else 0.305
		F.board(lu, Vector3(0, y - 0.018, z + 0.0125 - deep * 0.5), Vector3(2.4, 0.036, deep + 0.025), MARBLE, 0, 0.006, 0.0, Basis(), 0.21 * i)
		R._flat(st, R._box4(-1.2, 1.2, y - 0.2, y - 0.03, z), c, Vector3.BACK, 0.17 * i)
		_line(g, -1.1, 1.1, y - 0.17, y - 0.065, z)
	var ba := FK.s(k, "mr_back")
	R._flat(ba, R._box4(-1.2, 1.2, 0.0, 0.79, -0.3), c, Vector3.FORWARD)
	for sg: float in [-1.0, 1.0]:
		R._flat(ba, [Vector3(sg * 1.2, 0, -0.3), Vector3(sg * 1.2, 0, 0.0), Vector3(sg * 1.2, 0.79, 0.0), Vector3(sg * 1.2, 0.79, -0.3)], c, Vector3(sg, 0, 0))
		F.board(st, Vector3(sg * 1.5, 0.43, 0.57), Vector3(0.6, 0.86, 1.14), c, 1, 0.006, 0.0)
		F.board(lu, Vector3(sg * 1.5, 0.06, 0.576), Vector3(0.624, 0.12, 1.152), GREEN_STONE, 0, 0.008, 0.0)
		F.board(lu, Vector3(sg * 1.5, 0.885, 0.585), Vector3(0.65, 0.05, 1.17), MARBLE, 2, 0.01, 0.0)
		for e: Array in [[Transform3D(Basis(), Vector3(sg * 1.5, 0.49, 1.14)), 0.42], [Transform3D(Basis(Vector3.UP, sg * PI * 0.5), Vector3(sg * 1.8, 0.49, 0.57)), 0.94]]:
			F.mitred(st, e[1], 0.56, [[0.0, 0.0, 1.0], [0.004, 0.014, 0.6], [0.016, 0.018, 0.6], [0.03, 0.01, 1.0], [0.036, 0.002, 0.6]], c.lightened(0.05), e[0])
			F.mitred(g, float(e[1]) - 0.1, 0.46, [[0.0, 0.0, 0.15], [0.004, 0.008, 0.1], [0.012, 0.008, 0.1], [0.016, 0.0, 0.15]], R.GILT, e[0])
			R._star(g, e[0], 0.09, 0.02, R.GILT, true)
		_lathe_at(g, Vector3(sg * 1.5, 0.91, 0.9), [[0.1, 0.0], [0.1, 0.02], [0.07, 0.03, true], [0.045, 0.05], [0.04, 0.07], [0.075, 0.1], [0.098, 0.14], [0.1, 0.17], [0.085, 0.21], [0.05, 0.24], [0.018, 0.25], [0.022, 0.265], [0.0, 0.285]], 20, R.GILT)


static func step_solids() -> Array:
	var c := ConvexPolygonShape3D.new()   # (one slope over the steps, from the floor a step before the first)
	var pts := PackedVector3Array()
	for x: float in [-1.2, 1.2]:
		for p: Vector2 in [Vector2(1.2, 0.0), Vector2(0.0, 0.8), Vector2(-0.31, 0.8), Vector2(-0.31, 0.0)]:
			pts.append(Vector3(x, p.y, p.x))
	c.points = pts
	var out := [[c, Vector3.ZERO, false]]
	for sg: float in [-1.0, 1.0]:
		out.append(R._solid(sg * 1.5 - 0.3, sg * 1.5 + 0.3, 0.0, 0.91, 0.0, 1.17))
		var ball := CylinderShape3D.new()
		ball.radius = 0.1
		ball.height = 0.27
		out.append([ball, Vector3(sg * 1.5, 1.045, 0.9), false])
	return out


# What a singer stands on to come up through the star, and lands on going down again: two steps and a platform of rough boards, a quilted
# mat on it. The platform's middle (the origin) is under the trap's, the steps come from +z. From the mat, 1.29 up, a jump reaches the stage.
const STAR_STEPS := [[-0.5, 0.5, 1.24], [0.5, 0.86, 0.86], [0.86, 1.22, 0.43]]   # [from z, to z, top]

static func star_steps(k: Dictionary) -> void:
	var wd := FK.s(k, "x_boards")
	var ir := FK.s(k, "x_iron")
	var g := FK.s(k, "mr_gilt")
	for i in 3:
		var e: Array = STAR_STEPS[i]
		var n := 5 if i == 0 else 2
		var a := (float(e[1]) - float(e[0])) / n
		for j in n:
			F.board(wd, Vector3(0, float(e[2]) - 0.02, float(e[0]) + a * (j + 0.5)), Vector3(1.08, 0.04, a - 0.004), W.al(TIMBER.lightened(0.06 * ((i + j) % 3)), 0.5), 0, 0.004, 0.01, Basis(), fposmod(0.37 * j + 0.2 * i, 0.99))
		var under: float = STAR_STEPS[i + 1][2] if i < 2 else 0.0
		var z := float(e[1]) - 0.02
		R._flat(wd, R._box4(-0.5, 0.5, maxf(under - 0.03, 0.0), float(e[2]) - 0.03, z), TIMBER_DARK, Vector3.BACK, 0.23 * i)
		if i > 0:
			F.board(ir, Vector3(0, float(e[2]) + 0.001, float(e[1]) - 0.03), Vector3(0.94, 0.006, 0.034), Color(0.45, 0.42, 0.36, 0.3), 0, 0.002, 0.0)
		for sg: float in [-1.0, 1.0]:
			var z0 := float(e[0]) + 0.02 if i == 0 else float(e[0]) - 0.02
			R._flat(wd, [Vector3(sg * 0.5, 0, z0), Vector3(sg * 0.5, 0, z), Vector3(sg * 0.5, float(e[2]) - 0.03, z), Vector3(sg * 0.5, float(e[2]) - 0.03, z0)], TIMBER_DARK, Vector3(sg, 0, 0), 0.31 * i)
	R._flat(wd, R._box4(-0.5, 0.5, 0.0, 1.21, -0.48), TIMBER_DARK, Vector3.FORWARD, 0.4)
	for sx: float in [-1.0, 1.0]:
		for z: float in [-0.455, 0.445]:
			F.board(wd, Vector3(sx * 0.5, 0.6, z), Vector3(0.075, 1.2, 0.075), TIMBER, 1, 0.006, 0.01)
		F.board(wd, Vector3(sx * 0.51, 1.15, -0.005), Vector3(0.05, 0.1, 0.82), TIMBER, 2, 0.005, 0.01)
		F.board(wd, Vector3(sx * 0.51, 0.09, -0.005), Vector3(0.05, 0.1, 0.82), TIMBER, 2, 0.005, 0.01)
		R._star(g, Transform3D(Basis(Vector3.UP, sx * PI * 0.5), Vector3(sx * 0.501, 0.62, -0.005)), 0.2, 0.03, R.GILT)
	for y: float in [0.09, 1.15]:
		F.board(wd, Vector3(0, y, -0.49), Vector3(0.92, 0.1, 0.05), TIMBER, 0, 0.005, 0.01)
	R._star(g, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.62, -0.481)), 0.2, 0.03, R.GILT)
	F.board(FK.s(k, "ch_quilt"), Vector3(0, 1.265, 0), Vector3(0.98, 0.05, 0.94), W.al(PEACOCK, 1.0), 0, 0.02, 0.0)


static func star_step_solids() -> Array:
	return STAR_STEPS.map(func(e: Array) -> Array: return R._solid(-0.52, 0.52, 0.0, float(e[2]) + (0.05 if e[2] > 1.0 else 0.0), e[0], e[1]))


# ---------------------------------------------------------------- the organ loft

# A floor on posts, 8 x 3.8 m, its top at 3.2, over the south end of a wing, and the stair up to it from the north. As if in the east wing
# (the stage to its left, -x); look 0 is its mirror image. Rough timber: nobody in the house sees it. Its inner corner toward the house is
# left out: the Great Organ's case stands there, and no post stands before the ways through it.
const LOFT_Z := 0.5                         # the floor's north edge; the stair ends there
const FLIGHT := Vector2(-2.7, -1.1)         # the stair, across
const DOCK := Vector2(0.45, 2.05)           # where the fly bridge meets the floor's inner edge
const CASE := Vector2(-1.645, 3.1)          # the organ's case: its side, its back

static func loft(k: Dictionary, look: int) -> void:
	var sg := -1.0 if look == 0 else 1.0
	var wd := FK.s(k, "x_boards")
	var ir := FK.s(k, "x_iron")
	var hx := LOFT.x * 0.5
	var hz := LOFT.z * 0.5
	var at := func(x: float, y: float, z: float) -> Vector3: return Vector3(x * sg, y, z)
	# floor: boards, a rim, joists and two beams under it
	var n := 20
	for i in n:
		var a := (hz - LOFT_Z) / n
		var z := LOFT_Z + a * (i + 0.5)
		var from := CASE.x if z > CASE.y else -hx
		F.board(wd, at.call((from + hx) * 0.5, 3.18, z), Vector3(hx - from, 0.04, a - 0.004), W.al(TIMBER.lightened(0.05 * (i % 3)), 0.5), 0, 0.003, 0.006, Basis(), fposmod(0.37 * i, 0.99))
	for i in 9:
		var x := -hx + 0.06 + (LOFT.x - 0.12) * i / 8.0
		var to := CASE.y if x < CASE.x else hz
		F.board(wd, at.call(x, 3.08, (LOFT_Z + to) * 0.5), Vector3(0.07, 0.158, to - LOFT_Z - 0.01), TIMBER_DARK, 2, 0.005, 0.01)
	for m: Array in BEAMS:
		var z: float = m[2]
		F.board(wd, at.call((float(m[0]) + float(m[1])) * 0.5, 2.89, z), Vector3(float(m[1]) - float(m[0]) - 0.01, 0.22, 0.16), TIMBER, 0, 0.01, 0.012)
		for x: float in m[3]:
			F.board(wd, at.call(x, 1.39, z), Vector3(0.18, 2.78, 0.18), TIMBER, 1, 0.012, 0.012)
			F.board(ir, at.call(x, 0.09, z), Vector3(0.21, 0.18, 0.21), R.IRON, 0, 0.006, 0.0)
			for e: float in [-1.0, 1.0]:   # braces
				if x + e * 0.5 > float(m[0]) and x + e * 0.5 < float(m[1]):
					F.board(wd, at.call(x + e * 0.29, 2.5, z), Vector3(0.09, 0.72, 0.09), TIMBER_DARK, 1, 0.008, 0.01, Basis(Vector3.BACK, -e * sg * PI * 0.25))
	# the stair: two strings, treads, risers, boards under it
	var x0 := FLIGHT.x
	var x1 := FLIGHT.y
	var slope := Basis(Vector3.RIGHT, -atan2(0.2, 0.3))
	for x: float in [x0 + 0.03, x1 - 0.03]:
		var pts := []
		for p: Vector2 in [Vector2(-hz - 0.0, 0.0), Vector2(-hz, 0.24), Vector2(LOFT_Z, 3.44), Vector2(LOFT_Z, 2.96), Vector2(-hz + 0.33, 0.0)]:
			pts.append(p)
		for f: float in [-0.03, 0.03]:
			R._flat(wd, pts.map(func(p: Vector2) -> Vector3: return at.call(x + f, p.y, p.x)), W.al(TIMBER_DARK, 0.5), Vector3(signf(f) * sg, 0, 0), 0.4)
		for i in 5:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[(i + 1) % 5]
			if i == 2 or i == 4:
				continue
			var o := Vector3(0, b.x - a.x, a.y - b.y)
			R._flat(wd, [at.call(x - 0.03, a.y, a.x), at.call(x + 0.03, a.y, a.x), at.call(x + 0.03, b.y, b.x), at.call(x - 0.03, b.y, b.x)], W.al(TIMBER_DARK, 0.3), o, 0.6)
	for i in 16:
		var z := -hz + 0.3 * i
		F.board(wd, at.call((x0 + x1) * 0.5, 0.2 * (i + 1) - 0.02, z + 0.14), Vector3(x1 - x0 - 0.124, 0.04, 0.33), W.al(TIMBER.lightened(0.06 * (i % 2)), 0.5), 0, 0.006, 0.01, Basis(), fposmod(0.41 * i, 0.99))
		R._flat(wd, [at.call(x0 + 0.06, 0.2 * i, z + 0.012), at.call(x1 - 0.06, 0.2 * i, z + 0.012), at.call(x1 - 0.06, 0.2 * i + 0.16, z + 0.012), at.call(x0 + 0.06, 0.2 * i + 0.16, z + 0.012)], TIMBER_DARK, Vector3.FORWARD, fposmod(0.23 * i, 0.99))
		if i > 0:
			F.board(ir, at.call((x0 + x1) * 0.5, 0.2 * (i + 1) + 0.002, z - 0.012), Vector3(x1 - x0 - 0.3, 0.006, 0.03), Color(0.45, 0.42, 0.36, 0.3), 0, 0.002, 0.0)
	R._flat(wd, [at.call(x0 + 0.06, 0.0, -hz + 0.33), at.call(x1 - 0.06, 0.0, -hz + 0.33), at.call(x1 - 0.06, 2.96, LOFT_Z), at.call(x0 + 0.06, 2.96, LOFT_Z)], TIMBER_DARK, Vector3(0, -1, 0.66), 0.5)
	# rails: up the stair, along the floor's north edge, down its inner side but for the bridge
	for x: float in [x0 + 0.03, x1 - 0.03]:
		for i in 5:
			var z := -hz + 0.12 + (LOFT_Z + hz - 0.17) * i / 4.0
			var y := (z + hz) * 2.0 / 3.0 + 0.2
			F.board(wd, at.call(x, y + 0.42, z), Vector3(0.07, 0.96, 0.07), TIMBER, 1, 0.006, 0.01)
		for up: float in [0.5, 0.9]:
			var a: Vector3 = at.call(x, 0.2 + up, -hz + 0.06)
			var b: Vector3 = at.call(x, 3.2 + 0.13 + up, LOFT_Z - 0.04)
			F.board(wd, (a + b) * 0.5, Vector3(0.05 if up < 0.9 else 0.09, 0.09 if up < 0.9 else 0.05, a.distance_to(b)), TIMBER.lightened(0.06), 2, 0.01, 0.01, slope)
	for r: Array in _loft_rails():
		var a := Vector2(r[0], r[1])
		var b := Vector2(r[2], r[3])
		var long := a.distance_to(b)
		var along := Vector3(1, 0, 0) if absf(b.x - a.x) > 0.01 else Vector3(0, 0, 1)
		var m := maxi(roundi(long / 1.1), 1)
		for i in m + 1:
			var p := a.lerp(b, float(i) / m)
			F.board(wd, at.call(p.x, 3.68, p.y), Vector3(0.08, 0.96, 0.08), TIMBER, 1, 0.006, 0.01)
		for y: float in [3.45, 3.75, 4.12]:
			var p := (a + b) * 0.5
			F.board(wd, at.call(p.x, y, p.y), Vector3(0.045, 0.09, 0.045) + along * (long + 0.04) if y < 4.0 else Vector3(0.1, 0.05, 0.1) + along * (long + 0.04), TIMBER.lightened(0.06), 0 if along.x > 0.5 else 2, 0.01, 0.01)


const BEAMS := [[-4.0, 4.0, 0.62, [-3.85, 0.4, 3.75]], [-4.0, -1.2, 2.98, [-2.85, -1.3]], [-1.645, 4.0, 3.95, [-1.3, 3.75]]]   # [from, to, z, its posts]

static func _loft_rails() -> Array:
	var hx := LOFT.x * 0.5
	return [[-hx + 0.06, LOFT_Z + 0.06, FLIGHT.x - 0.02, LOFT_Z + 0.06], [FLIGHT.y + 0.02, LOFT_Z + 0.06, hx - 0.16, LOFT_Z + 0.06], [-hx + 0.06, DOCK.y + 0.06, -hx + 0.06, CASE.y - 0.05]]


static func loft_solids(look: int) -> Array:
	var sg := -1.0 if look == 0 else 1.0
	var hx := LOFT.x * 0.5
	var hz := LOFT.z * 0.5
	var out := []
	var box := func(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
		out.append(R._solid(minf(x0 * sg, x1 * sg), maxf(x0 * sg, x1 * sg), y0, y1, z0, z1))
	box.call(-hx, hx, 2.98, 3.2, LOFT_Z, CASE.y)
	box.call(CASE.x, hx, 2.98, 3.2, CASE.y, hz)
	for m: Array in BEAMS:
		box.call(m[0], m[1], 2.78, 3.0, float(m[2]) - 0.08, float(m[2]) + 0.08)
		for x: float in m[3]:
			box.call(x - 0.095, x + 0.095, 0.0, 2.8, float(m[2]) - 0.095, float(m[2]) + 0.095)
	var slab := func(x0: float, x1: float, pts: Array) -> void:
		var all := PackedVector3Array()
		for x: float in [x0, x1]:
			for p: Vector2 in pts:
				all.append(Vector3(x * sg, p.y, p.x))
		var c := ConvexPolygonShape3D.new()
		c.points = all
		out.append([c, Vector3.ZERO, false])
	slab.call(FLIGHT.x, FLIGHT.y, [Vector2(-hz - 0.3, 0.0), Vector2(LOFT_Z, 3.2), Vector2(LOFT_Z, 2.96), Vector2(-hz + 0.33, 0.0)])
	for x: float in [FLIGHT.x, FLIGHT.y - 0.06]:
		slab.call(x, x + 0.06, [Vector2(-hz + 0.05, 0.2), Vector2(-hz + 0.05, 1.12), Vector2(LOFT_Z - 0.05, 4.16), Vector2(LOFT_Z - 0.05, 3.2)])
	for r: Array in _loft_rails():
		box.call(minf(r[0], r[2]) - 0.04, maxf(r[0], r[2]) + 0.04, 3.2, 4.145, minf(r[1], r[3]) - 0.04, maxf(r[1], r[3]) + 0.04)
	return out
