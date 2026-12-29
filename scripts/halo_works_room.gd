# The rooms of the map Halo Works (halo_works_pieces.gd, read its header): walls for seven kinds of room, with tall arched windows,
# doorways, hatches and belt openings, an arcade; ceilings on steel trusses or joists. halo_works_walk.gd builds with the small parts at the end.
#
# One builder for all rooms, driven by the table LOOK. A wall is made at the size it is asked for: windows, columns, bricks and tiles
# keep theirs, there are only more of them. Walls stand one on another: the press hall's are 0 to 4 m (doors; the catwalk covers the joint),
# 4 to 6.9 m, and windows over that. cap() says how high one is seen before its ceiling's beams begin, or that nothing lies on it.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const W = preload("res://scripts/well_done_shapes.gd")
const R = preload("res://scripts/museum_room.gd")
const RS = preload("res://scripts/halo_works_room_shaders.gd")

const ROOMS := ["Press hall", "Foundry", "Workshop: glazed tile", "Stores", "Packing", "Lockers", "Rejects"]
const CEILINGS := ["Steel trusses", "Boards on joists"]
const HT := 0.075                        # half a wall facing's thickness
const UP := [1.0, 0.3]                   # how far a ceiling's boards lie over its underside: its trusses or joists hang down to 0
const SLAB := 0.2
const DOOR_SIDE := 0.6                   # the wall left each side of a doorway
const DOOR_H := 2.6
const HATCH := Vector2(1.1, 1.4)         # both teams: an angel is 0.70 m wide, 1.05 crouched (1.31 at 1.25 x size)
const VENT := Vector2(0.55, 0.85)        # demons only: 0.46 m wide, 0.70 crouched
const BELT_Y := 0.6                      # a conveyor belt's top
const BELT_X := 1.0                      # its two lanes, from the middle of the piece
const BELT := Vector2(4.4, 2.1)          # one opening over both lanes: whoever rides there, out at the rail too, gets through upright (an angel is 0.7 x 1.7 m)
const BELT_LOW := Vector2(0.55, 0.9)     # demons and small goods
const BAY := 3.25                        # from column to column, from window to window
const SILL := 2.2                        # high enough to look at the sky, not at the ground
const COL := 0.36                        # a column's width
const PROUD := 0.055                     # how far one stands out
const ARC := 22                          # sides of a window's arch

const CREAM := Color(0.93, 0.87, 0.74, 0.5)
const STEEL := Color(0.36, 0.44, 0.52, 1.0)
const STEEL_DARK := Color(0.23, 0.285, 0.345, 1.0)
const GILT := Color(0.93, 0.7, 0.32, 0.15)
const STONE := Color(0.5, 0.47, 0.44, 0.5)
const BOARD := Color(0.87, 0.81, 0.69, 1.0)
# [skirting, dado: how high (0 none), its surface and color, the wall over it: surface and color, columns' color (alpha 0: none), girder's color]
const LOOK := [
	[STONE, 1.15, "hr_plaster", Color(0.45, 0.55, 0.64, 0.6), "hr_plaster", CREAM, STEEL, STEEL],
	[Color(0.27, 0.24, 0.23, 0.5), 0.0, "", Color(), "hr_brick", Color(0.35, 0.225, 0.17, 0.0), Color(0.24, 0.27, 0.31, 1.0), Color(0.24, 0.27, 0.31, 1.0)],
	[Color(0.36, 0.44, 0.5, 0.5), 2.1, "hr_tile", Color(0.86, 0.9, 0.87, 1.0), "hr_plaster", Color(0.95, 0.92, 0.84, 0.8), Color(0, 0, 0, 0), STEEL],
	[Color(0.35, 0.33, 0.31, 0.5), 0.0, "", Color(), "hr_brick", Color(0.5, 0.28, 0.2, 0.78), Color(0, 0, 0, 0), STEEL_DARK],
	[STONE, 1.15, "hr_plaster", Color(0.76, 0.6, 0.36, 0.6), "hr_plaster", CREAM, STEEL, STEEL],
	[Color(0.24, 0.31, 0.38, 0.5), 1.5, "hr_tile", Color(0.31, 0.46, 0.58, 1.0), "hr_plaster", Color(0.93, 0.88, 0.77, 0.7), Color(0, 0, 0, 0), STEEL],
	[Color(0.3, 0.27, 0.26, 0.5), 0.0, "", Color(), "hr_brick", Color(0.47, 0.3, 0.22, 0.13), Color(0, 0, 0, 0), Color(0.3, 0.29, 0.28, 1.0)],
]


static func owns(b: String) -> bool:
	return RS.owns(b)


static func material(b: String) -> Material:
	return RS.material(b)


static func materials() -> Array:
	return RS.materials()


static func dress(mi: MeshInstance3D, b: String) -> void:
	RS.dress(mi, b)


# ---------------------------------------------------------------- where things go

# Is this an upper stretch, with no floor of its own to stand on (no skirting, no dado)?
static func _upper(h: float, room: int, what: String) -> bool:
	return what == "arcade" or (room == 0 and (h < 3.6 or (what == "window" and h < 6.0)))


# How high the wall is seen under its ceiling's trusses or joists; h: nothing lies on it (another stretch may).
static func cap(h: float, room: int, what: String) -> float:
	if room == 0:
		return h - UP[0] - 0.1 if what == "window" else h
	if room == 4 and h < 4.05 and what != "arcade":
		return h
	return h if h < 3.6 and what != "arcade" else h - UP[1] - 0.1


# The openings of a wall w x h: [[left, right, foot, where its arch springs, how far the arch rises], ...], from left to right.
static func holes(w: float, h: float, room: int, what: String) -> Array:
	match what:
		"door":
			var o := maxf(w - DOOR_SIDE * 2.0, 1.2) * 0.5
			return [[-o, o, 0.0, minf(DOOR_H, h - 0.4), 0.0]]
		"hatch": return [[-HATCH.x * 0.5, HATCH.x * 0.5, 0.0, HATCH.y, 0.0]]
		"vent": return [[-VENT.x * 0.5, VENT.x * 0.5, 0.0, VENT.y, 0.0]]
		"belt", "belt_low":
			var b := BELT if what == "belt" else BELT_LOW
			var foot := BELT_Y - 0.004   # (the belt runs over the frame, not in one plane with it)
			if what == "belt":   # (Dec 28: it was a hole of 1.2 x 1.4 m over each lane, and whoever didn't stand in the very middle and crouch stuck there)
				return [[-b.x * 0.5, b.x * 0.5, BELT_Y - 0.1, BELT_Y + b.y, 0.0]]   # (its sill inside the belt, not across it)
			return [[-BELT_X - b.x * 0.5, -BELT_X + b.x * 0.5, foot, BELT_Y + b.y, 0.0], [BELT_X - b.x * 0.5, BELT_X + b.x * 0.5, foot, BELT_Y + b.y, 0.0]]
		"window", "arcade":
			var out := []
			var n := maxi(roundi(w / BAY), 1)
			var bay := w / n
			var half := clampf(bay * 0.5 - 0.5, 0.3, 1.25)
			for i in n:
				var x := -w * 0.5 + bay * (i + 0.5)
				if what == "arcade":
					out.append([x - half, x + half, 0.0, minf(1.72, h - 1.2), 0.48])
				else:
					var y0 := 0.42 if _upper(h, room, what) else SILL
					var top := cap(h, room, what) - 0.66
					out.append([x - half, x + half, y0, maxf(top - half, y0 + 0.3), minf(half, top - y0 - 0.3)])
			return out
	return []


# Where a wall's columns stand: [[from, to], ...], half ones at its ends, none before an opening.
static func _columns(w: float, h: float, room: int, what: String) -> Array:
	if float((LOOK[room][6] as Color).a) < 0.5 or w < 1.2:
		return []
	var out := []
	var hs := holes(w, h, room, what)
	var n := maxi(roundi(w / BAY), 1)
	for i in n + 1:
		var x := -w * 0.5 + w * i / n
		var a := maxf(x - COL * 0.5, -w * 0.5)
		var b := minf(x + COL * 0.5, w * 0.5)
		var pad := 0.24 if what == "door" else (0.7 if what == "hatch" else 0.14)
		if not hs.any(func(o: Array) -> bool: return b > o[0] - pad and a < o[1] + pad):
			out.append([a, b])
	return out


static func wall_solids(w: float, h: float, room: int, what: String) -> Array:
	var out := []
	var at := -w * 0.5
	for o: Array in holes(w, h, room, what):
		out.append(R._solid(at, o[0], 0.0, h, -HT, HT))
		if o[2] > 0.01:
			out.append(R._solid(o[0], o[1], 0.0, o[2], -HT, HT))
		var top: float = o[3] + o[4]
		out.append(R._solid(o[0], o[1], top, h, -HT, HT))
		if what == "window":   # (the glass; what the arch leaves of the square over it is behind it)
			var g := R._solid(o[0], o[1], o[2], top, -HT, 0.03)
			g[2] = true
			out.append(g)
		elif o[4] > 0.0:
			for e: Array in [[o[0], o[0] + 0.3], [o[1] - 0.3, o[1]]]:
				out.append(R._solid(e[0], e[1], o[3] + o[4] * 0.45, top, -HT, HT))
			if room == 0:
				for y: float in [0.15, 0.55, 1.05]:
					out.append(R._solid(o[0], o[1], y - 0.025, y + 0.025, -0.03, 0.03))
		at = o[1]
	out.append(R._solid(at, w * 0.5, 0.0, h, -HT, HT))
	for c: Array in _columns(w, h, room, what):
		out.append(R._solid(c[0], c[1], 0.0, cap(h, room, what), HT, HT + PROUD))
	return out


# ---------------------------------------------------------------- walls

static func wall(k: Dictionary, w: float, h: float, room: int, what: String) -> void:
	var l: Array = LOOK[room]
	var hs := holes(w, h, room, what)
	var t := cap(h, room, what)
	var upper := _upper(h, room, what)
	var hw := w * 0.5
	# behind (it keeps the sun out), on top, at the ends
	_pierced(FK.s(k, "hr_back"), -hw, hw, 0.0, h, hs, -HT, CREAM, false)
	var edge := FK.s(k, l[4])
	for sg: float in [-1.0, 1.0]:
		R._flat(edge, [Vector3(sg * hw, 0.0, -HT), Vector3(sg * hw, 0.0, HT), Vector3(sg * hw, h, HT), Vector3(sg * hw, h, -HT)], l[5], Vector3(sg, 0, 0))
	R._flat(edge, [Vector3(-hw, h, -HT), Vector3(hw, h, -HT), Vector3(hw, h, HT), Vector3(-hw, h, HT)], l[5], Vector3.UP)
	# its face: the dado, what is over it
	var dado: float = 0.0 if upper else l[1]
	if dado > 0.0:
		_pierced(FK.s(k, l[2]), -hw, hw, 0.0, dado, hs, HT, l[3])
	_pierced(FK.s(k, l[4]), -hw, hw, dado, h, hs, HT, l[5])
	var busy := _busy(w, h, room, what)
	if not upper:
		var in_col := 0.0 if _columns(w, h, room, what).is_empty() else 0.008   # (it ends inside the half columns at the wall's ends)
		R._mould(FK.s(k, "hr_plaster"), w - in_col, 0.0, [[0.022, 0.0], [0.022, 0.15], [0.012, 0.165, true], [0.0, 0.168]], l[0], busy if busy.position.y < 0.1 else Rect2())
	if dado > 0.0:
		var st := FK.s(k, "hr_steel" if l[2] == "hr_tile" else "hr_gilt")
		R._mould(st, w, dado, [[0.0, -0.022], [0.014, -0.02], [0.02, -0.01], [0.02, 0.01], [0.014, 0.02], [0.0, 0.022]], STEEL if l[2] == "hr_tile" else GILT, busy)
		if l[2] == "hr_tile":   # a row of blue tiles under it
			var row := FK.s(k, "hr_tile")
			for s: Array in W._spans(w, dado - 0.3, dado - 0.15, busy):
				R._flat(row, R._box4(s[0], s[1], dado - 0.3, dado - 0.15, HT + 0.004), STEEL if room == 2 else Color(0.89, 0.82, 0.68), Vector3.BACK)
	# the girder under the ceiling, or at the top of this stretch
	var top := t if t < h - 0.05 else h - 0.02
	_girder(k, w, top, l[7])
	for c: Array in _columns(w, h, room, what):
		_column(k, c[0], c[1], absf(c[0] + hw) > 0.001, absf(c[1] - hw) > 0.001, top - 0.34, upper, l[6], room == 0 and h > 8.0)
	match what:
		"door": _door(k, hs[0], room)
		"hatch": R._hatch(k, w)
		"vent": R._vent(k)
		"belt", "belt_low": _belt(k, hs, what == "belt")
		"window":
			for o: Array in hs:
				_window(k, o, room)
		"arcade":
			for o: Array in hs:
				_arch(k, o, room)


# What the openings take of the wall, all together, with their frames.
static func _busy(w: float, h: float, room: int, what: String) -> Rect2:
	var hs := holes(w, h, room, what)
	if hs.is_empty() or what == "window" or what == "arcade":
		return Rect2()
	var a: float = {"door": 0.16, "hatch": R.BRASS_FRAME + R._leaf(w) + 0.012, "vent": R.STEEL_FRAME + 0.014, "belt": 0.1, "belt_low": 0.07}[what]
	var x0: float = hs[0][0] - a
	var x1: float = hs[hs.size() - 1][1] + a
	var y0: float = hs[0][2] - (a if hs[0][2] > 0.01 else 0.0)
	return Rect2(x0, y0, x1 - x0, hs[0][3] + (VENT.y + 0.2 if what == "vent" else a + 0.24) - y0)


# A stretch of wall x0..x1, y0..y1 at z, less its openings with their arches. UV in meters.
static func _pierced(st: SurfaceTool, x0: float, x1: float, y0: float, y1: float, hs: Array, z: float, col: Color, front := true) -> void:
	FK.grp(st, 0.3)
	var out := Vector3.BACK if front else Vector3.FORWARD
	var put := func(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
		var q := []
		for p: Vector2 in [a, b, c, d]:
			q.append([Vector3(p.x, p.y, z), col, p])
		FK.quad(st, q[0], q[1], q[2], q[3], out)
	var rect := func(a: float, b: float, c: float, d: float) -> void:
		if b - a > 0.0005 and d - c > 0.0005:
			put.call(Vector2(a, c), Vector2(b, c), Vector2(b, d), Vector2(a, d))
	var at := x0
	for o: Array in hs:
		var top: float = o[3] + o[4]
		if o[2] >= y1 or top <= y0:   # (not in this band)
			continue
		rect.call(at, o[0], y0, y1)
		rect.call(o[0], o[1], y0, minf(o[2], y1))
		if o[4] <= 0.0 or y1 <= o[3]:
			rect.call(o[0], o[1], maxf(top, y0), y1)
		else:
			var arc := _arc(o)
			for i in arc.size() - 1:
				put.call(arc[i], arc[i + 1], Vector2(arc[i + 1].x, y1), Vector2(arc[i].x, y1))
		at = o[1]
	rect.call(at, x1, y0, y1)


# The points of an opening's arch from left to right.
static func _arc(o: Array) -> Array:
	var cx: float = (o[0] + o[1]) * 0.5
	var half: float = (o[1] - o[0]) * 0.5
	var out := []
	for i in ARC + 1:
		var a := PI * i / ARC
		out.append(Vector2(cx - cos(a) * half, o[3] + sin(a) * o[4]))
	out[0] = Vector2(o[0], o[3])
	out[ARC] = Vector2(o[1], o[3])
	return out


# Its whole outline from the left foot round to the right one.
static func _outline(o: Array) -> Array:
	return [Vector2(o[0], o[2])] + _arc(o) + [Vector2(o[1], o[2])]


# A section run round an opening's outline: prof [[how far out from its edge, z, alpha, new group?], ...], from the wall inward.
static func _round(st: SurfaceTool, path: Array, prof: Array, col: Color, seed := 0.3) -> void:
	var n := path.size()
	var outs := []
	for i in n:
		var a: Vector2 = path[maxi(i - 1, 0)]
		var b: Vector2 = path[i]
		var c: Vector2 = path[mini(i + 1, n - 1)]
		var d0 := (b - a).normalized() if i > 0 else (c - b).normalized()
		var d1 := (c - b).normalized() if i < n - 1 else d0
		var m := (d0 + d1).normalized()
		outs.append(Vector2(-m.y, m.x) / maxf(m.dot(d0), 0.5))
	for j in prof.size() - 1:
		if j == 0 or (prof[j].size() > 3 and prof[j][3]):
			FK.grp(st, seed)
		var along := 0.0
		var d := Vector2(prof[j + 1][0] - prof[j][0], prof[j + 1][1] - prof[j][1])
		for i in n - 1:
			var a: Vector2 = path[i]
			var b: Vector2 = path[i + 1]
			var next := along + a.distance_to(b)
			var q := []
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var p: Vector2 = path[e[0]] + outs[e[0]] * float(prof[e[1]][0])
				q.append([Vector3(p.x, p.y, prof[e[1]][1]), W.al(col, prof[e[1]][2]), Vector2(prof[e[1]][0], along if e[0] == i else next)])
			var t := (b - a).normalized()
			var o2 := Vector2(-t.y, t.x)
			FK.quad(st, q[0], q[1], q[2], q[3], Vector3(o2.x * d.y, o2.y * d.y, -d.x))
			along = next


# ---------------------------------------------------------------- what stands on a wall

# A flat strip of steel: from `a` it runs `long` along one way and `wide` across another; rivets down both its edges.
static func strip(st: SurfaceTool, a: Vector3, along: Vector3, long: float, across: Vector3, wide: float, out: Vector3, col: Color, rivets := true) -> void:
	FK.grp(st, wide if rivets else 0.0)
	var q := []
	for e: Vector2 in [Vector2(0, 0), Vector2(wide, 0), Vector2(wide, long), Vector2(0, long)]:
		q.append([a + across * e.x + along * e.y, col, e])
	FK.quad(st, q[0], q[1], q[2], q[3], out)


# A riveted girder along the wall, its upper flange at y1.
static func _girder(k: Dictionary, w: float, y1: float, col: Color) -> void:
	var st := FK.s(k, "hr_steel")
	var y0 := y1 - 0.34
	R._mould(st, w, y0, [[0.0, 0.0], [0.07, 0.0], [0.07, 0.024], [0.03, 0.026, true], [0.0, 0.026]], col.darkened(0.08))
	R._mould(st, w, y1 - 0.026, [[0.0, 0.0], [0.03, 0.0], [0.07, 0.002], [0.07, 0.026, true], [0.0, 0.026, true]], col.darkened(0.08))
	strip(st, Vector3(-w * 0.5, y0 + 0.026, HT + 0.03), Vector3.RIGHT, w, Vector3.UP, 0.288, Vector3.BACK, col)
	R._mould(FK.s(k, "hr_gilt"), w, y0 - 0.05, [[0.0, 0.0], [0.012, 0.002], [0.018, 0.012], [0.012, 0.022], [0.0, 0.024]], GILT)


# A flat steel column up to y1. l, r: is that side one to be seen (a wall's end is not: its other half is the neighbor's).
static func _column(k: Dictionary, x0: float, x1: float, l: bool, r: bool, y1: float, upper: bool, col: Color, tall: bool) -> void:
	var st := FK.s(k, "hr_steel")
	var g := FK.s(k, "hr_gilt")
	var z := HT + PROUD
	var long := y1
	var whole := x1 - x0 > COL * 0.9
	FK.grp(st, COL)   # (UV as if it were a whole one: half a column has one row of rivets)
	var u0 := 0.0 if l else COL * 0.5
	var q := []
	for e: Vector2 in [Vector2(0, 0), Vector2(x1 - x0, 0), Vector2(x1 - x0, long), Vector2(0, long)]:
		q.append([Vector3(x0 + e.x, e.y, z), col, Vector2(e.x + u0, e.y)])
	FK.quad(st, q[0], q[1], q[2], q[3], Vector3.BACK)
	for sg: float in [-1.0, 1.0]:
		if l if sg < 0.0 else r:
			var x := x0 if sg < 0.0 else x1
			R._flat(st, [Vector3(x, 0.0, HT), Vector3(x, 0.0, z), Vector3(x, long, z), Vector3(x, long, HT)], col.darkened(0.12), Vector3(sg, 0, 0), 0.0)
	if not upper:
		R._break(st, x0, x1, l, r, PROUD, 0.0, [[PROUD + 0.026, 0.0], [PROUD + 0.026, 0.2], [PROUD + 0.0, 0.225, true]], col.darkened(0.25))
	# gold: a foot, bands on the way up a tall one, a head; between them a second plate up its middle (between, not behind: at a wall's end
	# all of these are cut off in one plane)
	var bands := [[0.24 if upper else 0.26, 0.05]]
	if tall:
		bands.append_array([[4.25, 0.05], [(4.25 + y1) * 0.5, 0.05]])
	bands.append([y1 - 0.2, 0.06])
	var from := 0.0 if upper else 0.225
	for b: Array in bands + [[y1, 0.0]]:
		if b[0] - from > 0.01:
			R._break(st, x0 + (0.1 if l else 0.0), x1 - (0.1 if r else 0.0), l, r, PROUD + 0.012, 0.0, [[PROUD + 0.012, from], [PROUD + 0.012, b[0]]], col.lightened(0.05))
		from = b[0] + b[1]
	for b: Array in bands:
		R._break(g, x0, x1, l, r, PROUD, b[0], [[PROUD, 0.0], [PROUD + 0.02, 0.004], [PROUD + 0.026, 0.014], [PROUD + 0.026, b[1] - 0.014], [PROUD + 0.02, b[1] - 0.004], [PROUD, b[1]]], GILT)
	if whole:   # a knee under the girder
		F.board(st, Vector3((x0 + x1) * 0.5, y1 - 0.06, z + 0.006), Vector3(0.12, 0.12, 0.03), col.darkened(0.1), 1, 0.004, 0.0)


# Round a doorway: a riveted steel frame, its lintel deeper, a gold line on the inside.
static func _door(k: Dictionary, o: Array, room: int) -> void:
	var st := FK.s(k, "hr_steel")
	var col: Color = LOOK[room][7]
	var hole := Rect2(o[0], 0.0, o[1] - o[0], o[3])
	var a := 0.15
	var z := HT + 0.05
	W._frame(st, hole, [[-a, HT, 1.0], [-a, z, 1.0]], col.darkened(0.15), 0.0)
	for r: Rect2 in [Rect2(o[0] - a, 0.0, a, o[3]), Rect2(o[1], 0.0, a, o[3])]:
		strip(st, Vector3(r.position.x, 0.0, z), Vector3.UP, r.size.y, Vector3.RIGHT, a, Vector3.BACK, col)
	strip(st, Vector3(o[0] - a, o[3], z), Vector3.RIGHT, o[1] - o[0] + a * 2.0, Vector3.UP, a, Vector3.BACK, col)
	var inner := R._reveal(z, 1.0)
	for p: Array in inner:
		p[2] = 1.0
	W._frame(st, hole, inner, col.darkened(0.2), 0.0)
	W._frame(FK.s(k, "hr_gilt"), hole, [[-0.02, z - 0.002, 0.15], [-0.016, z + 0.008, 0.1], [-0.004, z + 0.008, 0.1], [0.002, z - 0.004, 0.15]], GILT)
	# buffers where the carts hit it
	for x: float in [o[0] - a * 0.5, o[1] + a * 0.5]:
		F.board(FK.s(k, "hr_paint"), Vector3(x, 0.32, z + 0.012), Vector3(0.09, 0.4, 0.026), Color(0.13, 0.13, 0.14, 1.0), 1, 0.008, 0.0)


# Round a belt's opening: gold where both teams fit, two small ones of dark steel where only a demon does; a short skirt of rubber at the top.
static func _belt(k: Dictionary, hs: Array, both: bool) -> void:
	var a := 0.09 if both else 0.055
	var st := FK.s(k, "hr_gilt" if both else "hr_steel")
	var col := R.BRASS if both else Color(0.17, 0.19, 0.22, 1.0)
	var al := 0.35 if both else 1.0
	for o: Array in hs:
		var w: float = o[1] - o[0]
		var h: float = o[3] - o[2]
		var xf := Transform3D(Basis(), Vector3((o[0] + o[1]) * 0.5, (o[2] + o[3]) * 0.5, 0.0))
		F.mitred(st, w + a * 2.0, h + a * 2.0, [[0.0, HT, al], [0.0, HT + 0.036, al], [0.008, HT + 0.044, al], [a - 0.008, HT + 0.044, al, true], [a, HT + 0.036, al], [a, -HT + 0.004, al, true], [a + 0.012, -HT + 0.004, al, true], [a + 0.012, -HT, al, true], [a, -HT, al, true]], col, xf)   # (a thin ridge where it meets the other half's, closed at the back)
		if both:
			for y: float in [-h * 0.5 - a * 0.5, h * 0.5 + a * 0.5]:
				for i in 9:
					var x := w * 0.115 * (i - 4)
					F.screw(st, xf * Vector3(x, y, HT + 0.044), Vector3.BACK, 0.011, W.al(R.BRASS, 0.1), x * 9.0 + y)
		var n := roundi(w / 0.09)
		for i in n:   # (strips of rubber, too short to touch anybody)
			var x: float = o[0] + 0.012 + (w - 0.024) * (i + 0.5) / n
			var long := 0.1 if not both else 0.24 + 0.012 * sin(i * 2.3)
			F.board(FK.s(k, "hr_paint"), Vector3(x, o[3] - 0.005 - long * 0.5, 0.004 * (i % 2)), Vector3((w - 0.024) / n - 0.004, long, 0.006), Color(0.12, 0.12, 0.13, 1.0), 1, 0.001, 0.0)


# An arched window: a ring of dressed stone with a gold line, a sill, a steel frame, thin bars, clear glass.
static func _window(k: Dictionary, o: Array, _room: int) -> void:
	var path := _outline(o)
	var pl := FK.s(k, "hr_plaster")
	var pale := Color(0.97, 0.92, 0.82, 0.8)
	_round(pl, path, [[0.15, HT, 0.8], [0.15, HT + 0.014, 0.8], [0.135, HT + 0.022, 0.8, true], [0.03, HT + 0.022, 0.8], [0.0, HT + 0.012, 0.8, true], [0.0, 0.012, 0.8, true]], pale)
	_round(FK.s(k, "hr_gilt"), path, [[0.112, HT + 0.021, 0.15], [0.106, HT + 0.026, 0.1], [0.09, HT + 0.026, 0.1], [0.084, HT + 0.021, 0.15]], GILT)
	_round(FK.s(k, "hr_back"), path, [[0.0, -0.012, 0.8], [0.0, -HT, 0.8]], pale)
	var w: float = o[1] - o[0]
	var cx: float = (o[0] + o[1]) * 0.5
	F.board(pl, Vector3(cx, o[2] - 0.045, HT * 0.5 + 0.01), Vector3(w + 0.36, 0.09, HT + 0.075), pale, 0, 0.008, 0.0)
	if o[4] > 0.6:   # its keystone
		F.board(FK.s(k, "hr_gilt"), Vector3(cx, o[3] + o[4] + 0.07, HT + 0.022), Vector3(0.13, 0.22, 0.05), GILT, 1, 0.008, 0.0)
	# the frame and the bars
	var st := FK.s(k, "hr_frame")
	var fr := 0.05
	_round(st, path, [[0.0, 0.03, 1.0], [-fr, 0.03, 1.0], [-fr, -0.03, 1.0, true], [0.0, -0.03, 1.0, true]], STEEL_DARK, 0.0)
	R._bar(st, Vector3(cx, o[2] + fr * 0.5, 0.0), Vector3.BACK, Vector3.UP, Vector3(fr, w - fr * 2.0, 0.06), STEEL_DARK, true)
	var nx := maxi(roundi(w / 0.56), 2)
	for i in range(1, nx):
		var x: float = o[0] + w * i / nx
		var e: float = (x - cx) / (w * 0.5)
		var y1: float = o[3] + o[4] * sqrt(1.0 - e * e) - fr * 0.7
		R._bar(st, Vector3(x, (o[2] + y1) * 0.5, 0.0), Vector3.BACK, Vector3.RIGHT, Vector3(0.026, y1 - o[2], 0.04), STEEL_DARK, true)
	var ny := maxi(roundi((o[3] - o[2]) / 0.72), 1)
	for i in range(1, ny + 1):
		var y: float = o[2] + (o[3] - o[2]) * i / ny
		R._bar(st, Vector3(cx, y, 0.0), Vector3.BACK, Vector3.UP, Vector3(0.026 if i < ny else 0.05, w - fr, 0.03), STEEL_DARK, true)
	# one pane, behind the bars, with a face for each side
	var gl := FK.s(k, "hr_glass")
	for sg: float in [1.0, -1.0]:
		FK.grp(gl)
		for i in range(1, path.size() - 1):
			var q := []
			for p: Vector2 in [path[0], path[i], path[i + 1]]:
				q.append([Vector3(p.x, p.y, 0.002 * sg), Color.WHITE, p])
			FK.tri(gl, q[0], q[1], q[2], Vector3(0, 0, sg))


# An open arch, down to its floor; on the press hall's side a rail across it that one can hop over.
static func _arch(k: Dictionary, o: Array, room: int) -> void:
	var path := _outline(o)
	_round(FK.s(k, "hr_plaster"), path, [[0.13, HT, 0.8], [0.13, HT + 0.016, 0.8], [0.12, HT + 0.022, 0.8, true], [0.0, HT + 0.022, 0.8], [0.0, -HT - 0.005, 0.8, true]], Color(0.97, 0.92, 0.82, 0.8))
	# (its crown goes behind the girder, whose face is at HT + 0.03: not in one plane with it)
	_round(FK.s(k, "hr_gilt"), path, [[0.09, HT + 0.021, 0.15], [0.084, HT + 0.026, 0.1], [0.068, HT + 0.026, 0.1], [0.062, HT + 0.021, 0.15]], GILT)
	if room == 0:
		rail(k, Vector3(o[0] - 0.01, 0.0, 0.0), Vector3(o[1] + 0.01, 0.0, 0.0), 0)


# ---------------------------------------------------------------- ceilings (hung up from their origin, the underside)

static func _bays(long: float, each: float) -> int:
	return maxi(roundi(long / each), 1)


# Where its lamps hang, from its middle: [x, z] each.
static func ceiling_lamps(w: float, d: float, look: int) -> Array:
	var out := []
	var nx := _bays(w, 8.0 if look == 0 else 7.5)
	var nz := _bays(d, 8.0 if look == 0 else 7.5)
	for i in nx:
		for j in nz:
			out.append(Vector2(w * ((i + 0.5) / nx - 0.5), d * ((j + 0.5) / nz - 0.5)))
	return out


const DROP := [0.9, 0.55]   # how far under the ceiling's underside a lamp's shade hangs

static func ceiling(k: Dictionary, w: float, d: float, look: int) -> void:
	var up: float = UP[look]
	var hw := w * 0.5
	var hd := d * 0.5
	var st := FK.s(k, "hr_frame")
	# boards, run along the trusses' or joists' way across
	R._flat(FK.s(k, "hr_board"), [Vector3(-hw, up, -hd), Vector3(hw, up, -hd), Vector3(hw, up, hd), Vector3(-hw, up, hd)], BOARD, Vector3.DOWN, 0.3, look == 0)
	var bk := FK.s(k, "hr_back")
	R._flat(bk, [Vector3(-hw, up + SLAB, -hd), Vector3(hw, up + SLAB, -hd), Vector3(hw, up + SLAB, hd), Vector3(-hw, up + SLAB, hd)], STONE, Vector3.UP)
	for sg: float in [-1.0, 1.0]:
		R._flat(bk, [Vector3(sg * hw, up, -hd), Vector3(sg * hw, up, hd), Vector3(sg * hw, up + SLAB, hd), Vector3(sg * hw, up + SLAB, -hd)], STONE, Vector3(sg, 0, 0))
		R._flat(bk, [Vector3(-hw, up, sg * hd), Vector3(hw, up, sg * hd), Vector3(hw, up + SLAB, sg * hd), Vector3(-hw, up + SLAB, sg * hd)], STONE, Vector3(0, 0, sg))
	if look == 0:
		var nz := _bays(d, BAY)
		for i in range(1, nz):
			_truss(k, w, -hd + d * i / nz)
		var nx := _bays(w, 2.6)
		for i in range(1, nx):   # purlins over them
			var x := -hw + w * i / nx
			R._bar(st, Vector3(x, 0.88, 0.0), Vector3.DOWN, Vector3.RIGHT, Vector3(0.1, d, 0.236), STEEL_DARK)
	else:
		for x: float in _joists(w):
			R._bar(st, Vector3(x, 0.012, 0.0), Vector3.DOWN, Vector3.RIGHT, Vector3(0.16, d, 0.024), STEEL, true)
			for sg: float in [-1.0, 1.0]:
				strip(st, Vector3(x + sg * 0.02, 0.024, -hd), Vector3.BACK, d, Vector3.UP, 0.276, Vector3(sg, 0, 0), STEEL)
	for p: Vector2 in ceiling_lamps(w, d, look):
		_lamp(k, Vector3(p.x, -float(DROP[look]), p.y), float(DROP[look]) + up)


static func _joists(w: float) -> Array:
	var n := _bays(w, 1.75)
	var out := []
	for i in range(1, n):
		out.append(-w * 0.5 + w * i / n)
	return out


# A truss across the hall at z: two chords, a W of struts between, plates with rivets where they meet.
static func _truss(k: Dictionary, w: float, z: float) -> void:
	var st := FK.s(k, "hr_frame")
	var hw := w * 0.5
	for sg: float in [-1.0, 1.0]:
		strip(st, Vector3(-hw, 0.0, z + sg * 0.08), Vector3.RIGHT, w, Vector3.UP, 0.16, Vector3(0, 0, sg), STEEL)
	R._flat(st, [Vector3(-hw, 0.0, z - 0.08), Vector3(hw, 0.0, z - 0.08), Vector3(hw, 0.0, z + 0.08), Vector3(-hw, 0.0, z + 0.08)], STEEL.darkened(0.1), Vector3.DOWN, 0.0)
	R._flat(st, [Vector3(-hw, 0.16, z - 0.08), Vector3(hw, 0.16, z - 0.08), Vector3(hw, 0.16, z + 0.08), Vector3(-hw, 0.16, z + 0.08)], STEEL, Vector3.UP, 0.0)
	R._bar(st, Vector3(0.0, 0.69, z), Vector3.DOWN, Vector3.BACK, Vector3(0.16, w, 0.14), STEEL)
	var n := _bays(w, 1.3)
	for i in n:
		var a := Vector3(-hw + w * i / n, 0.1 if i % 2 == 0 else 0.66, z)
		var b := Vector3(-hw + w * (i + 1) / n, 0.66 if i % 2 == 0 else 0.1, z)
		var dir := (b - a).normalized()
		var side := dir.cross(Vector3.BACK)
		R._bar(st, (a + b) * 0.5, Vector3.BACK, side, Vector3(0.07, a.distance_to(b), 0.06), STEEL, true)
	for i in range(0, n + 1, 2):
		var x := clampf(-hw + w * i / n, -hw + 0.21, hw - 0.21)
		for sg: float in [-1.0, 1.0]:
			strip(st, Vector3(x - 0.2, 0.03, z + sg * 0.086), Vector3.RIGHT, 0.4, Vector3.UP, 0.26, Vector3(0, 0, sg), STEEL.lightened(0.06))
			var y := 0.29
			R._flat(st, [Vector3(x - 0.2, y, z), Vector3(x + 0.2, y, z), Vector3(x + 0.2, y, z + sg * 0.086), Vector3(x - 0.2, y, z + sg * 0.086)], STEEL, Vector3.UP, 0.0)


# A factory lamp: a wide enamel shade on a rod, blue outside, white inside, a globe of opal glass in it. `at`: its lower rim.
static func _lamp(k: Dictionary, at: Vector3, rod: float) -> void:
	var pt := FK.s(k, "hr_paint")
	FK.into(pt, Transform3D(Basis(), at), func(s: SurfaceTool) -> void:
		var blue := W.al(STEEL_DARK, 1.0)
		var white := Color(0.97, 0.95, 0.9, 1.0)
		FK.turn(s, [[0.29, 0.0, blue], [0.27, 0.05], [0.19, 0.12], [0.09, 0.165], [0.055, 0.18, blue, true], [0.055, 0.26], [0.02, 0.275, blue, true], [0.02, rod]], 28)
		FK.turn(s, [[0.02, 0.155, white], [0.18, 0.105], [0.262, 0.04], [0.29, 0.0]], 28))
	FK.into(FK.s(k, "hr_gilt"), Transform3D(Basis(), at), func(s: SurfaceTool) -> void:
		FK.turn(s, [[0.285, -0.004, GILT], [0.296, -0.002], [0.296, 0.012], [0.285, 0.016]], 28))
	FK.into(FK.s(k, "hr_opal"), Transform3D(Basis(), at + Vector3(0, 0.085, 0)), func(s: SurfaceTool) -> void:
		FK.egg(s, Vector3(0.085, 0.085, 0.085), Color(1.0, 0.97, 0.88, 1.0), 8, 14))


static func ceiling_solids(w: float, d: float, look: int) -> Array:
	var up: float = UP[look]
	var hw := w * 0.5
	var hd := d * 0.5
	var out := [R._solid(-hw, hw, up, up + SLAB, -hd, hd)]
	if look == 0:
		var nz := _bays(d, BAY)
		for i in range(1, nz):
			var z := -hd + d * i / nz
			out.append(R._solid(-hw, hw, 0.0, up, z - 0.08, z + 0.08))
	else:
		for x: float in _joists(w):
			out.append(R._solid(x - 0.08, x + 0.08, 0.0, up, -hd, hd))
	return out


# ---------------------------------------------------------------- small parts (halo_works_walk.gd uses them too)

const RAIL_H := 1.05

# A railing between two points of a floor's edge: posts, two thin bars and a gold one on top. Never steeper than a stair.
# skip: 1 no post at a, 2 none at b, 3 neither.
static func rail(k: Dictionary, a: Vector3, b: Vector3, skip := 0, each := 1.4) -> void:
	var st := FK.s(k, "hr_frame")
	var g := FK.s(k, "hr_gilt")
	var flat := Vector3(b.x - a.x, 0.0, b.z - a.z).length()
	for e: Array in [[0.15, 0.014], [0.55, 0.014]]:
		FK.sweep(st, [a + Vector3(0, e[0], 0), b + Vector3(0, e[0], 0)], [e[1], e[1]], STEEL, 7, 0.0, Vector3.UP, false)
	var dir := (b - a).normalized() * 0.03
	FK.sweep(g, [a + Vector3(0, RAIL_H, 0) - dir * (0.0 if skip & 1 else 1.0), b + Vector3(0, RAIL_H, 0) + dir * (0.0 if skip & 2 else 1.0)], [0.026, 0.026], W.al(GILT, 0.25), 10, 0.3, Vector3.UP, true)
	var n := _bays(flat, each)
	for i in n + 1:
		if (i == 0 and skip & 1) or (i == n and skip & 2):
			continue
		var p := a.lerp(b, float(i) / n)
		var less := 0.003 if i == n else 0.0   # (where the next stretch begins its first post stands round this last one, not in one plane with it)
		R._bar(st, p + Vector3(0, RAIL_H * 0.5 - 0.005, 0), Vector3.BACK, Vector3.RIGHT, Vector3(0.036 - less * 2.0, RAIL_H - 0.02 - less * 2.0, 0.036 - less * 2.0), STEEL_DARK, true)
		F.board(st, p + Vector3(0, 0.006 - less * 0.5, 0), Vector3(0.1 - less * 2.0, 0.012 - less, 0.1 - less * 2.0), STEEL_DARK, 1, 0.002, 0.0)


# What of a railing is solid: three thin bars, so that a shot passes and a body doesn't.
static func rail_solids(a: Vector3, b: Vector3) -> Array:
	var out := []
	for y: float in [0.15, 0.55, RAIL_H]:
		var c := ConvexPolygonShape3D.new()
		var pts := PackedVector3Array()
		var side := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized().cross(Vector3.UP) * 0.025
		for p: Vector3 in [a, b]:
			for sg: float in [-1.0, 1.0]:
				for dy: float in [-0.025, 0.025]:
					pts.append(p + side * sg + Vector3(0, y + dy, 0))
		c.points = pts
		out.append([c, Vector3.ZERO, false])
	return out
