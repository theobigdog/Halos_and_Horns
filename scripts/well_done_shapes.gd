# The shapes of well_done_pieces.gd (read its header). Each build fills a Dictionary of buckets (fine_kit.gd: "x_..." its own
# substances, "w_..." those of well_done_shaders.gd) at the true size it is asked for: a wall 12 m long has the same tiles, panels and
# posts as one of 3 m, only more of them.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")

const HT := 0.075                       # half a wall facing's thickness
const DOOR_H := 2.4                     # how high a doorway is, if its wall lets it
const ARCH_H := 3.4                     # ...and an arch as wide as a hall
const PLATE_RAIL := 3.75                 # a tall kitchen wall's shelf
const DOOR_SIDE := 0.6                  # the wall left each side of it
const HATCH := Vector2(1.2, 0.82)       # a hatch: a demon runs through; an angel never fits, even crouched (1.05)

const COPPER := Color(0.86, 0.47, 0.27)
const BRASS := Color(0.84, 0.62, 0.28)
const STEEL := Color(0.74, 0.75, 0.77, 0.0)
const DARK_STEEL := Color(0.4, 0.4, 0.42, 0.1)
const IRON := Color(0.13, 0.125, 0.125, 1.0)
const BLACK := Color(0.075, 0.07, 0.072, 1.0)      # enamel
const OX := Color(0.42, 0.065, 0.06, 1.0)
const RELEASE := Color(0.12, 0.62, 0.24, 1.0)     # the knob that lets one out of the cold store
const TILE := Color(0.63, 0.6, 0.57)
const PLASTER := Color(0.5, 0.44, 0.4, 0.88)
const WALNUT := Color(0.33, 0.165, 0.1)
const WALNUT_DARK := Color(0.23, 0.11, 0.07)
const DAMASK := Color(0.41, 0.07, 0.08, 0.85)
const GILT := Color(0.93, 0.7, 0.32, 0.15)
const PANEL := Color(0.82, 0.88, 0.92)
const LIME := Color(0.72, 0.66, 0.57, 0.85)
const TIMBER := Color(0.5, 0.33, 0.2)
const TIMBER_DARK := Color(0.36, 0.23, 0.14)


static func al(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


# ---------------------------------------------------------------- a wall's face, less its opening

# The box x0..x1, y0..y1 less the rectangle `hole` (no size: nothing cut): up to four rectangles.
static func _less(r: Rect2, hole: Rect2) -> Array:
	var h := r.intersection(hole) if hole.size != Vector2.ZERO else Rect2()
	if h.size.x <= 0.0001 or h.size.y <= 0.0001:
		return [r]
	var out := []
	if h.position.x - r.position.x > 0.0005:
		out.append(Rect2(r.position.x, r.position.y, h.position.x - r.position.x, r.size.y))
	if r.end.x - h.end.x > 0.0005:
		out.append(Rect2(h.end.x, r.position.y, r.end.x - h.end.x, r.size.y))
	if h.position.y - r.position.y > 0.0005:
		out.append(Rect2(h.position.x, r.position.y, h.size.x, h.position.y - r.position.y))
	if r.end.y - h.end.y > 0.0005:
		out.append(Rect2(h.position.x, h.end.y, h.size.x, r.end.y - h.end.y))
	return out


# A flat band of the wall, facing +z at z. c0, c1: its color low and high (a gradient, for frost). k: the pattern's scale.
static func _band(st: SurfaceTool, w: float, y0: float, y1: float, z: float, c0: Color, hole: Rect2, k := 1.0, c1 := Color(-1, 0, 0), back := false) -> void:
	if c1.r < 0.0:
		c1 = c0
	FK.grp(st, 0.3)
	for r: Rect2 in _less(Rect2(-w * 0.5, y0, w, y1 - y0), hole):
		var q := []
		for p: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			q.append([Vector3(p.x, p.y, z), c0.lerp(c1, (p.y - y0) / maxf(y1 - y0, 0.001)), p * k])
		FK.quad(st, q[0], q[1], q[2], q[3], Vector3.FORWARD if back else Vector3.BACK)


# The stretches of a wall w long at heights y0..y1 that `hole` leaves.
static func _spans(w: float, y0: float, y1: float, hole: Rect2) -> Array:
	if hole.size == Vector2.ZERO or y1 <= hole.position.y or y0 >= hole.end.y:
		return [[-w * 0.5, w * 0.5]]
	var out := []
	if hole.position.x + w * 0.5 > 0.02:
		out.append([-w * 0.5, hole.position.x])
	if w * 0.5 - hole.end.x > 0.02:
		out.append([hole.end.x, w * 0.5])
	return out


# A moulding along the wall at height y: prof as F.run's, heights from y, z from the wall's face.
static func _mould(st: SurfaceTool, w: float, y: float, prof: Array, col: Color, hole: Rect2, seed := 0.0) -> void:
	var lo := 1e9
	var hi := -1e9
	for p: Array in prof:
		lo = minf(lo, p[1])
		hi = maxf(hi, p[1])
	var all := prof + [[prof[0][0], prof[0][1], prof[0][2] if prof[0].size() > 2 else 1.0, true]]   # (closed behind: a wall's top shows in Creative)
	all[prof.size() - 1] = [prof[-1][0], prof[-1][1], prof[-1][2] if prof[-1].size() > 2 else 1.0, true]
	for s: Array in _spans(w, y + lo, y + hi, hole):
		F.run(st, all, s[0], s[1], col, Transform3D(Basis(), Vector3(0, y, HT)), true, seed)


# Behind, on top and at the ends: plain plaster (a cold store's ends: steel).
static func _rest(k: Dictionary, w: float, h: float, hole: Rect2, steel := false) -> void:
	var st := FK.s(k, "x_room")
	_band(st, w, 0.0, h, -HT, PLASTER, hole, 1.0, Color(-1, 0, 0), true)
	var ends := FK.s(k, "x_steel") if steel else st
	for sg: float in [-1.0, 1.0]:
		FK.grp(ends)
		var q := []
		for e: Array in [[-HT, 0.0], [HT, 0.0], [HT, h], [-HT, h]]:
			q.append([Vector3(sg * w * 0.5, e[1], e[0]), al(STEEL, 0.05) if steel else PLASTER, Vector2(e[0], e[1])])
		FK.quad(ends, q[0], q[1], q[2], q[3], Vector3(sg, 0, 0))
	FK.grp(st)
	var t := []
	for e: Array in [[-0.5, -HT], [0.5, -HT], [0.5, HT], [-0.5, HT]]:
		t.append([Vector3(e[0] * w, h, e[1]), PLASTER, Vector2(e[0] * w, 2.0 + e[1])])
	FK.quad(st, t[0], t[1], t[2], t[3], Vector3.UP)


# A frame round an opening: prof [[n: out from its edge (negative) or 0 on it, z, alpha, new group?], ...] from the wall's face over to
# the reveal, mitred at the corners. Three sides, down to the floor.
static func _frame(st: SurfaceTool, hole: Rect2, prof: Array, col: Color, seed := 0.2) -> void:
	for side in 3:
		FK.grp(st, seed + 0.2 * side)
		var along := 0.0
		for i in prof.size() - 1:
			if i > 0 and prof[i].size() > 3:
				FK.grp(st, seed + 0.2 * side)
			var d := Vector2(prof[i + 1][0] - prof[i][0], prof[i + 1][1] - prof[i][1])
			var q := []
			for e: Array in [[i, 0], [i, 1], [i + 1, 1], [i + 1, 0]]:
				var n: float = prof[e[0]][0]
				var c := [Vector2(hole.position.x + n, 0.0), Vector2(hole.position.x + n, hole.end.y - n), Vector2(hole.end.x - n, hole.end.y - n), Vector2(hole.end.x - n, 0.0)]
				var p: Vector2 = c[side + e[1]]
				q.append([Vector3(p.x, p.y, prof[e[0]][1]), al(col, prof[e[0]][2]), Vector2(p.x if side == 1 else p.y, along if e[0] == i else along + d.length())])
			var into: Vector3 = [Vector3.RIGHT, Vector3.DOWN, Vector3.LEFT][side]
			FK.quad(st, q[0], q[1], q[2], q[3], into * -d.y + Vector3.BACK * d.x)
			along += d.length()


# The middle lines of a wall's bays: posts between them every 3 m or so, none at the ends.
static func _posts(w: float) -> Array:
	var n := maxi(roundi(w / 3.0), 1)
	var out := []
	for i in range(1, n):
		out.append(-w * 0.5 + w * i / n)
	return out


static func _clear_of(x: float, half: float, hole: Rect2, frame: float) -> bool:
	return hole.size == Vector2.ZERO or x + half < hole.position.x - frame or x - half > hole.end.x + frame


# ---------------------------------------------------------------- the four rooms

static func wall(k: Dictionary, w: float, h: float, look: int, hole := Rect2()) -> void:
	_rest(k, w, h, hole, look == 2)
	var fr: float = [0.13, 0.21, 0.15, 0.2][look] if hole.size != Vector2.ZERO else 0.0
	var out := Rect2(hole.position.x - fr, hole.position.y, hole.size.x + fr * 2.0, hole.size.y + fr) if fr > 0.0 else Rect2()
	match look:
		0: _kitchen(k, w, h, hole, out)
		1: _dining(k, w, h, hole, out)
		2: _cold(k, w, h, hole, out)
		_: _store(k, w, h, hole, out)


# Gray glazed tile with an oxblood band, a coved foot, a copper rail over it, plaster above, a pipe under the ceiling.
static func _kitchen(k: Dictionary, w: float, h: float, hole: Rect2, out: Rect2) -> void:
	var st := FK.s(k, "x_room")
	var row := 0.108
	var rows := clampi(roundi((minf(h - 0.35, 2.5) - 0.12) / row), 4, 21)
	var top := 0.12 + row * rows
	var b0 := 0.12 + row * (rows - 6)
	_band(st, w, 0.0, 0.12, HT, al(OX.darkened(0.3), 0.75), hole)
	_band(st, w, 0.12, b0, HT, al(TILE, 1.0), hole)
	_band(st, w, b0, b0 + row * 2.0, HT, al(Color(0.4, 0.085, 0.07), 1.0), hole)
	_band(st, w, b0 + row * 2.0, top, HT, al(TILE, 1.0), hole)
	_band(st, w, top, h, HT, PLASTER, hole)
	_mould(st, w, 0.0, [[0.034, 0.0, 0.75], [0.03, 0.03, 0.75], [0.018, 0.085, 0.75], [0.012, 0.118, 0.75], [0.0, 0.125, 0.75]], al(OX.darkened(0.25), 0.75), out)
	var cu := FK.s(k, "x_steel")
	_mould(cu, w, top, [[0.0, -0.022, 0.5], [0.014, -0.022, 0.5], [0.024, -0.012, 0.7], [0.026, 0.0, 0.8], [0.024, 0.012, 0.7], [0.014, 0.022, 0.5], [0.0, 0.022, 0.5]], COPPER, out)
	_mould(st, w, b0 - 0.006, [[0.0, -0.008, 0.75], [0.009, -0.006, 0.75], [0.009, 0.006, 0.75], [0.0, 0.008, 0.75]], al(Color(0.1, 0.09, 0.09), 0.75), out)
	_mould(st, w, b0 + row * 2.0 + 0.006, [[0.0, -0.008, 0.75], [0.009, -0.006, 0.75], [0.009, 0.006, 0.75], [0.0, 0.008, 0.75]], al(Color(0.1, 0.09, 0.09), 0.75), out)
	for x: float in _posts(w):   # a tiled pier between two bays, a copper guard down each edge
		if not _clear_of(x, 0.17, hole, 0.14):
			continue
		var y1 := h
		FK.grp(st, 0.5)
		for f: Array in [[-0.15, 0.15, HT + 0.045, 0]]:
			for part: Array in [[0.0, top, al(Color(0.46, 0.43, 0.41), 1.0)], [top, y1, al(PLASTER, 0.88)]]:
				FK.grp(st, 0.5)
				var q := []
				for p: Vector2 in [Vector2(f[0], part[0]), Vector2(f[1], part[0]), Vector2(f[1], part[1]), Vector2(f[0], part[1])]:
					q.append([Vector3(x + p.x, p.y, f[2]), part[2], Vector2(p.x + 0.0937, p.y)])
				FK.quad(st, q[0], q[1], q[2], q[3], Vector3.BACK)
				for sg: float in [-1.0, 1.0]:
					FK.grp(st, 0.5)
					var e := []
					for p: Vector2 in [Vector2(HT, part[0]), Vector2(HT + 0.045, part[0]), Vector2(HT + 0.045, part[1]), Vector2(HT, part[1])]:
						e.append([Vector3(x + sg * 0.15, p.y, p.x), part[2], Vector2(p.x, p.y)])
					FK.quad(st, e[0], e[1], e[2], e[3], Vector3(sg, 0, 0))
		for sg: float in [-1.0, 1.0]:
			F.board(cu, Vector3(x + sg * 0.142, top * 0.5 + 0.05, HT + 0.036), Vector3(0.028, top - 0.1, 0.028), al(COPPER, 0.5), 1, 0.004, 0.0)
	if h > PLATE_RAIL + 0.9:
		_plate_rail(k, w)
	# the gas pipe along the top, on its clips
	var py := h - 0.2
	if h > 3.0:
		FK.sweep(cu, [Vector3(-w * 0.5, py, HT + 0.06), Vector3(w * 0.5, py, HT + 0.06)], [0.032, 0.032], al(COPPER, 0.45), 10, 0.0, Vector3.UP, false)
		var n := maxi(roundi(w / 1.5), 1)
		for i in n:
			var x := -w * 0.5 + w * (i + 0.5) / n
			F.board(cu, Vector3(x, py, HT + 0.048), Vector3(0.03, 0.09, 0.092), al(BRASS, 0.4), 1, 0.004, 0.0)


# High on a tall kitchen wall: a shelf on brackets, and on it the domed covers and the big dishes that only come out for a feast.
static func _plate_rail(k: Dictionary, w: float) -> void:
	var s := FK.s(k, "x_steel")
	F.board(s, Vector3(0, PLATE_RAIL - 0.02, HT + 0.14), Vector3(w - 0.02, 0.04, 0.28), al(STEEL, 0.2), 0, 0.006, 0.0)
	FK.sweep(s, [Vector3(-w * 0.5 + 0.02, PLATE_RAIL + 0.07, HT + 0.27), Vector3(w * 0.5 - 0.02, PLATE_RAIL + 0.07, HT + 0.27)], [0.009, 0.009], al(BRASS, 0.7), 6)
	var n := maxi(roundi(w / 1.5), 1)
	for i in n:
		var x := -w * 0.5 + w * (i + 0.5) / n
		FK.sweep(s, [Vector3(x, PLATE_RAIL - 0.3, HT + 0.012), Vector3(x, PLATE_RAIL - 0.2, HT + 0.06), Vector3(x, PLATE_RAIL - 0.09, HT + 0.17), Vector3(x, PLATE_RAIL - 0.045, HT + 0.26)], [0.012, 0.012, 0.012, 0.012], al(DARK_STEEL, 0.3), 6)
		F.board(s, Vector3(x, PLATE_RAIL - 0.17, HT + 0.006), Vector3(0.05, 0.3, 0.012), al(DARK_STEEL, 0.3), 1, 0.003, 0.0)
		FK.sweep(s, [Vector3(x, PLATE_RAIL, HT + 0.27), Vector3(x, PLATE_RAIL + 0.07, HT + 0.27)], [0.007, 0.007], al(BRASS, 0.6), 6)
	var m := int(w / 0.62)
	for i in m:
		var what := (i * 5 + int(w * 2.0)) % 7
		if what == 6:
			continue
		var at := Vector3(-w * 0.5 + w * (i + 0.5) / m, PLATE_RAIL, HT + 0.14)
		if what in [0, 2, 3, 5]:   # a cover: a dome, a rolled rim, a knob
			var r: float = [0.125, 0.0, 0.11, 0.128, 0.0, 0.118][what]
			var c := al(COPPER, 0.75) if what != 3 else al(STEEL, 0.4)
			FK.into(s, Transform3D(Basis(), at), func(t: SurfaceTool) -> void: FK.turn(t, [[r, 0.0, c], [r + 0.008, 0.008], [r, 0.016], [r * 0.96, 0.05], [r * 0.82, 0.095], [r * 0.55, 0.13], [r * 0.2, 0.147], [0.014, 0.15, al(BRASS, 0.7), true], [0.01, 0.165], [0.021, 0.178], [0.018, 0.194], [0.0, 0.2]], 22))
		else:                      # a dish stood on its edge against the wall
			var r2 := 0.19 if what == 1 else 0.165
			FK.into(FK.s(k, "x_glaze"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.2), at + Vector3(0, r2, -0.03)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0, 0.0, Color(0.9, 0.86, 0.78, 0.9)], [r2 * 0.6, 0.0], [r2 * 0.68, 0.012, Color(0.5, 0.09, 0.08, 0.9)], [r2 * 0.74, 0.016, Color(0.9, 0.86, 0.78, 0.9)], [r2, 0.026], [r2, 0.018], [r2 * 0.6, -0.012], [0.0, -0.012]], 24))


# Walnut to the chair rail, crimson damask over it, a gilt picture rail, a dark frieze and a cornice; fluted pilasters.
static func _dining(k: Dictionary, w: float, h: float, hole: Rect2, out: Rect2) -> void:
	var wd := FK.s(k, "x_stave")
	var g := FK.s(k, "x_gilt")
	var rail := 1.06
	var top := h - 0.16 if h < 3.6 else h - 0.62
	_band(wd, w, 0.0, rail, HT, al(WALNUT_DARK, 1.0), hole)
	_band(FK.s(k, "x_damask"), w, rail, top, HT, DAMASK, hole, 0.52)
	_band(FK.s(k, "x_lacquer"), w, top, h, HT, al(Color(0.17, 0.05, 0.055), 1.0), hole)
	# the skirting, the rails of the paneling
	_mould(wd, w, 0.0, [[0.03, 0.0, 1.0], [0.03, 0.15, 1.0], [0.026, 0.165, 0.3, true], [0.014, 0.18, 0.6], [0.01, 0.2, 0.4], [0.0, 0.2, 1.0]], WALNUT, out)
	_mould(wd, w, rail, [[0.0, -0.1, 1.0], [0.012, -0.1, 0.5], [0.012, -0.045, 1.0], [0.02, -0.04, 0.4, true], [0.034, -0.012, 0.6], [0.048, 0.0, 0.3], [0.048, 0.022, 0.6], [0.04, 0.03, 0.3], [0.0, 0.03, 1.0, true]], WALNUT, out)
	_mould(g, w, rail - 0.052, [[0.0, -0.008], [0.016, -0.006], [0.018, 0.0], [0.016, 0.006], [0.0, 0.008]], GILT, out)
	var n := maxi(roundi(w / 0.75), 1)
	var each := w / n
	for i in n + 1:   # stiles
		var x := -w * 0.5 + each * i
		if _clear_of(x, 0.05, hole, 0.19) and i > 0 and i < n:
			F.board(wd, Vector3(x, 0.58, HT + 0.006), Vector3(0.1, 0.76, 0.012), al(WALNUT, 1.0), 1, 0.002, 0.0)
	for i in n:       # raised panels
		var x := -w * 0.5 + each * (i + 0.5)
		if not _clear_of(x, each * 0.5 - 0.06, hole, 0.18):
			continue
		var xf := Transform3D(Basis(), Vector3(x, 0.58, HT))
		var left := F.mitred(wd, each - 0.14, 0.7, [[0.0, 0.002, 0.5], [0.012, 0.016, 0.6], [0.022, 0.004, 0.4], [0.03, 0.003, 0.7, true], [0.075, 0.014, 0.4]], al(WALNUT, 1.0), xf, 0.1 * i)
		if left.x > 0.02:
			FK.grp(wd, fposmod(0.37 * i, 1.0))
			var q := []
			for p: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
				q.append([xf * Vector3(p.x * left.x, p.y * left.y, 0.014), al(WALNUT.lightened(0.04), 1.0), Vector2(p.y * left.y, p.x * left.x)])
			FK.quad(wd, q[0], q[1], q[2], q[3], Vector3.BACK)
	# picture rail, frieze, cornice
	if h >= 3.6:
		_mould(g, w, top, [[0.0, -0.03], [0.02, -0.026], [0.03, -0.012], [0.03, 0.006], [0.018, 0.02], [0.018, 0.03], [0.0, 0.03]], GILT, out)
	_mould(wd, w, h - 0.17, [[0.0, 0.0, 1.0], [0.02, 0.0, 0.6], [0.026, 0.035, 0.5], [0.05, 0.075, 0.8, true], [0.095, 0.115, 0.6], [0.11, 0.125, 0.4], [0.11, 0.165, 0.8, true], [0.0, 0.168, 1.0]], WALNUT, out)
	_mould(g, w, h - 0.105, [[0.044, -0.009], [0.062, -0.008], [0.066, 0.0], [0.062, 0.008], [0.05, 0.01]], GILT, out)
	for x: float in _posts(w):
		if not _clear_of(x, 0.17, hole, 0.22):
			continue
		var y1 := top - 0.05
		var hh := y1 - rail - 0.03
		F.board(wd, Vector3(x, 0.115, HT + 0.03), Vector3(0.36, 0.23, 0.06), al(WALNUT, 1.0), 0, 0.006, 0.012)
		F.board(wd, Vector3(x, 0.61, HT + 0.022), Vector3(0.3, 0.76, 0.044), al(WALNUT, 1.0), 1, 0.004, 0.012)
		F.board(wd, Vector3(x, rail - 0.02, HT + 0.032), Vector3(0.36, 0.1, 0.064), al(WALNUT, 1.0), 0, 0.006, 0.012)
		F.board(wd, Vector3(x, rail + 0.03 + hh * 0.5, HT + 0.012), Vector3(0.27, hh, 0.024), al(WALNUT_DARK, 1.0), 1, 0.003, 0.0)
		for i in 4:
			F.board(wd, Vector3(x - 0.099 + 0.066 * i, rail + 0.03 + hh * 0.5, HT + 0.029), Vector3(0.042, hh - 0.16, 0.012), al(WALNUT, 1.0), 1, 0.005, 0.0)
		for e: Array in [[0.0, 0.31, 0.035, 0.05], [0.04, 0.34, 0.05, 0.062], [0.085, 0.38, 0.03, 0.075]]:
			F.board(g, Vector3(x, y1 - 0.09 + float(e[0]), HT + float(e[3]) * 0.5), Vector3(e[1], e[2], e[3]), al(GILT, 0.15), 0, 0.006, 0.0)
		F.board(g, Vector3(x, rail + 0.05, HT + 0.022), Vector3(0.3, 0.03, 0.044), al(GILT, 0.15), 0, 0.006, 0.0)


# A cold store's: insulated panels 1.2 m wide with frost growing from the floor and the ceiling, steel over the joints and at the foot.
static func _cold(k: Dictionary, w: float, h: float, hole: Rect2, out: Rect2) -> void:
	var fr := FK.s(k, "w_frost")
	var s := FK.s(k, "x_steel")
	var ys := [0.3, minf(0.95, h * 0.35), maxf(h - 0.9, h * 0.5), h]
	var a := [0.85, 0.32, 0.28, 0.95]
	_band(s, w, 0.0, 0.3, HT, al(STEEL, 0.05), hole)
	for i in 3:
		_band(fr, w, ys[i], ys[i + 1], HT, al(PANEL, a[i]), hole, 1.0, al(PANEL, a[i + 1]))
	_mould(s, w, 0.3, [[0.0, -0.02, 0.2], [0.012, -0.018, 0.2], [0.012, 0.0, 0.2], [0.0, 0.008, 0.2]], STEEL, out)
	_mould(s, w, h - 0.05, [[0.0, -0.06, 0.1], [0.02, -0.045, 0.1], [0.05, 0.0, 0.1], [0.06, 0.05, 0.1]], STEEL, out)
	var n := maxi(roundi(w / 1.2), 1)
	for i in range(1, n):
		var x := -w * 0.5 + w * i / n
		if _clear_of(x, 0.03, hole, 0.16):
			F.board(s, Vector3(x, 0.32 + (h - 0.42) * 0.5, HT + 0.004), Vector3(0.046, h - 0.44, 0.014), al(STEEL, 0.1), 1, 0.004, 0.0)
	for sg: float in [-1.0, 1.0]:   # two rails of steel tube to bump the trolleys off
		for s0: Array in _spans(w, 0.62, 0.72, out):
			var y := 0.67 + sg * 0.14
			FK.sweep(s, [Vector3(s0[0] + 0.03, y, HT + 0.05), Vector3(s0[1] - 0.03, y, HT + 0.05)], [0.019, 0.019], al(STEEL, 0.4), 8, 0.0, Vector3.UP, true)
			var m := maxi(roundi((float(s0[1]) - s0[0]) / 1.2), 1)
			for i in m:
				var x: float = lerpf(s0[0], s0[1], (i + 0.5) / m)
				FK.sweep(s, [Vector3(x, y, HT), Vector3(x, y, HT + 0.05)], [0.011, 0.011], al(STEEL, 0.3), 6)


# Limewashed brick on a timber skirting, a post every bay, a rail to hang things from, a plate under the joists.
static func _store(k: Dictionary, w: float, h: float, hole: Rect2, out: Rect2) -> void:
	var br := FK.s(k, "w_brick")
	_band(br, w, 0.0, minf(1.3, h), HT, al(LIME, 0.45), hole, 1.0, al(LIME, 0.8))
	if h > 1.3:
		_band(br, w, 1.3, h, HT, al(LIME, 0.8), hole, 1.0, al(LIME, 0.95))
	var wd := FK.s(k, "x_boards")
	_mould(wd, w, 0.0, [[0.028, 0.0, 0.5], [0.028, 0.16, 0.5], [0.02, 0.17, 0.2, true], [0.0, 0.17, 0.5]], TIMBER_DARK, out)
	_mould(wd, w, h - 0.16, [[0.0, 0.0, 0.5], [0.05, 0.0, 0.3], [0.055, 0.006, 0.2, true], [0.055, 0.16, 0.5]], TIMBER_DARK, out)
	for x: float in _posts(w):
		if not _clear_of(x, 0.1, hole, 0.21):
			continue
		F.board(wd, Vector3(x, (h - 0.16) * 0.5, HT + 0.03), Vector3(0.17, h - 0.17, 0.06), al(TIMBER, 0.5), 1, 0.007, 0.012)
		F.board(FK.s(k, "x_iron"), Vector3(x, 0.24, HT + 0.032), Vector3(0.18, 0.05, 0.068), IRON, 0, 0.003, 0.0)


# ---------------------------------------------------------------- openings

static func hole(w: float, h: float, hatch: bool) -> Rect2:
	if hatch:
		return Rect2(-HATCH.x * 0.5, 0.0, HATCH.x, HATCH.y)
	var o := maxf(w - DOOR_SIDE * 2.0, 1.2)
	return Rect2(-o * 0.5, 0.0, o, minf(clampf(o * 0.7, DOOR_H, ARCH_H), h - 0.3))   # (a wide one is taller)


const WALK_IN := 8                      # an opening's look: the kitchen's doorway with the cold store's door on it
const WALK_IN_BACK := 9                 # and that door hinged on the other side and folded back on the wall, where it would stand in the way

static func is_hatch(look: int) -> bool:
	return look >= 4 and look < WALK_IN


static func opening(k: Dictionary, w: float, h: float, look: int) -> void:
	var hatch := is_hatch(look)
	var room := 0 if look >= WALK_IN else look % 4
	var o := hole(w, h, hatch)
	wall(k, w, h, room, o)
	var back := -HT - 0.005
	match room:
		0:
			_frame(FK.s(k, "x_steel"), o, [[-0.13, HT, 0.1], [-0.13, HT + 0.022, 0.2], [-0.126, HT + 0.026, 0.3], [-0.02, HT + 0.026, 0.1, true], [-0.008, HT + 0.022, 0.4], [0.0, HT + 0.01, 0.4], [0.0, back, 0.1, true]], STEEL)
			if look >= WALK_IN:
				_cold_door(k, o, look == WALK_IN_BACK)
			elif not hatch:   # rubber where the trolleys hit
				for sg: float in [-1.0, 1.0]:
					F.board(FK.s(k, "x_lacquer"), Vector3(sg * (o.size.x * 0.5 + 0.065), 0.42, HT + 0.032), Vector3(0.1, 0.5, 0.02), BLACK, 1, 0.006, 0.0)
		1:
			_frame(FK.s(k, "x_stave"), o, [[-0.2, HT, 1.0], [-0.2, HT + 0.05, 0.4], [-0.19, HT + 0.058, 0.2], [-0.16, HT + 0.058, 0.8], [-0.15, HT + 0.04, 0.3, true], [-0.06, HT + 0.032, 1.0], [-0.05, HT + 0.044, 0.3, true], [-0.012, HT + 0.044, 0.6], [0.0, HT + 0.034, 0.2], [0.0, back, 1.0, true]], WALNUT)
			_frame(FK.s(k, "x_gilt"), o, [[-0.066, HT + 0.03, 0.15], [-0.064, HT + 0.05, 0.1], [-0.056, HT + 0.054, 0.0], [-0.048, HT + 0.05, 0.1], [-0.046, HT + 0.04, 0.15]], GILT)
			if not hatch and h - o.end.y > 0.5:   # a board over it, and a gilt fan
				var y := o.end.y + 0.2
				var half := o.size.x * 0.5 + 0.2
				F.run(FK.s(k, "x_stave"), [[0.0, 0.0, 1.0], [0.05, 0.0, 0.6], [0.055, 0.02, 0.4], [0.055, 0.1, 1.0, true], [0.075, 0.115, 0.4], [0.12, 0.15, 0.5], [0.13, 0.155, 0.3], [0.13, 0.19, 0.7, true], [0.0, 0.2, 1.0, true]], -half - 0.04, half + 0.04, WALNUT, Transform3D(Basis(), Vector3(0, y, HT)))
				var gst := FK.s(k, "x_gilt")
				F.board(gst, Vector3(0.0, y + 0.06, HT + 0.06), Vector3(minf(o.size.x * 0.5, 0.9), 0.022, 0.016), al(GILT, 0.1), 0, 0.005, 0.0)
				for i in 7:
					var a := PI * (0.14 + 0.72 * i / 6.0)
					var d := Vector3(cos(a), sin(a), 0.0)
					FK.sweep(gst, [Vector3(0, y + 0.19, HT + 0.05) + d * 0.03, Vector3(0, y + 0.19, HT + 0.062) + d * 0.11, Vector3(0, y + 0.19, HT + 0.05) + d * 0.2], [Vector2(0.008, 0.008), Vector2(0.026, 0.016), Vector2(0.006, 0.006)], al(GILT, 0.12), 8, 0.0, Vector3(-d.y, d.x, 0.0))
		2:
			_frame(FK.s(k, "x_steel"), o, [[-0.15, HT, 0.1], [-0.15, HT + 0.04, 0.2], [-0.145, HT + 0.045, 0.3], [-0.012, HT + 0.045, 0.1, true], [0.0, HT + 0.033, 0.3], [0.0, back, 0.1, true]], STEEL)
		_:
			var wd := FK.s(k, "x_boards")
			for sg: float in [-1.0, 1.0]:
				F.board(wd, Vector3(sg * (o.size.x * 0.5 + 0.095), (o.end.y) * 0.5, 0.0175), Vector3(0.19, o.end.y, 0.205), al(TIMBER, 0.5), 1, 0.008, 0.014)
			F.board(wd, Vector3(0.0, o.end.y + 0.1, 0.02), Vector3(o.size.x + 0.5, 0.2, 0.21), al(TIMBER_DARK, 0.5), 0, 0.009, 0.014)
			var ir := FK.s(k, "x_iron")
			for sg: float in [-1.0, 1.0]:   # an iron strap at each corner
				F.board(ir, Vector3(sg * (o.size.x * 0.5 + 0.095), o.end.y + 0.02, HT + 0.055), Vector3(0.06, 0.34, 0.012), IRON, 1, 0.003, 0.0)
				for y: float in [-0.12, -0.05, 0.08, 0.15]:
					F.board(ir, Vector3(sg * (o.size.x * 0.5 + 0.095), o.end.y + 0.02 + y, HT + 0.064), Vector3(0.02, 0.02, 0.01), al(IRON, 0.3), 0, 0.004, 0.0)
	if hatch:
		_slide(k, room, o)


# A hatch's slide, run up in its two guides, a pull at its foot.
static func _slide(k: Dictionary, room: int, o: Rect2) -> void:
	var b: String = ["x_steel", "x_stave", "x_steel", "x_boards"][room]
	var c: Color = [STEEL, WALNUT, STEEL, TIMBER][room]
	var a: float = [0.1, 1.0, 0.1, 0.5][room]
	var rub: float = [0.0, 0.012, 0.0, 0.012][room]
	var st := FK.s(k, b)
	var out: float = [0.026, 0.058, 0.045, 0.05][room]
	var y0: float = o.end.y + 0.03
	var tall := 0.8
	for sg: float in [-1.0, 1.0]:
		F.board(FK.s(k, "x_steel"), Vector3(sg * (o.size.x * 0.5 + 0.012), y0 + 0.46, HT + out + 0.02), Vector3(0.05, 0.98, 0.04), al(DARK_STEEL, 0.1), 1, 0.004, 0.0)
	var mid := Vector3(0.0, y0 + 0.02 + tall * 0.5, HT + out + 0.018)
	if room % 2 == 0:
		F.board(st, mid, Vector3(o.size.x - 0.03, tall, 0.016), al(c, a), 0, 0.003, rub)
		for y: float in [-0.2, 0.0, 0.2]:   # pressed ribs
			F.board(st, mid + Vector3(0, y, 0.008), Vector3(o.size.x - 0.2, 0.05, 0.012), al(c, a + 0.15), 0, 0.005, 0.0)
	else:
		var n := 5
		for i in n:
			F.board(st, mid + Vector3((i - (n - 1) * 0.5) * (o.size.x - 0.03) / n, 0, 0), Vector3((o.size.x - 0.03) / n - 0.004, tall, 0.02), al(c.lightened(0.05 * (i % 3)), a), 1, 0.003, rub, Basis(), 0.17 * i)
		for y: float in [-0.28, 0.28]:
			F.board(st, mid + Vector3(0, y, 0.016), Vector3(o.size.x - 0.05, 0.07, 0.014), al(c.darkened(0.2), a), 0, 0.003, rub)
	var br := FK.s(k, "x_steel")
	var hy := mid.y - tall * 0.5 + 0.06
	FK.sweep(br, [Vector3(-0.11, hy, mid.z + 0.008), Vector3(-0.1, hy, mid.z + 0.045), Vector3(0.1, hy, mid.z + 0.045), Vector3(0.11, hy, mid.z + 0.008)], [0.009, 0.01, 0.01, 0.009], al(BRASS, 0.7), 8)


# The walk-in's door, on the kitchen's side of the wall, for a cold store's door opens outward: nobody is shut in by what they stacked
# behind it. Its leaves (two over a wide opening), each [its pin, which way it runs from there, from, to, how high]. A leaf lies along
# x from its pin, its outside on z = 0 and the seal behind; shut it laps the frame all round, open it stands clear of the way.
# Folded back it lies along the wall, its inside to the room.
const LEAF := 0.11
const PIN := 0.145                      # the pin beside the opening
const LAP := 0.1                        # how far a shut leaf lies over the frame

static func cold_leaves(o: Rect2, back := false) -> Array:
	var wide := o.size.x > 2.4
	var out := []
	for s: float in ([1.0, -1.0] if wide else ([-1.0] if back else [1.0])):
		var pin := Transform3D(Basis(Vector3.UP, deg_to_rad((-180.0 if back else -90.0) * s)), Vector3(-s * (o.size.x * 0.5 + PIN), 0.025, HT + 0.165))
		out.append([pin, s, PIN - LAP, o.size.x * 0.5 + PIN - 0.004 if wide else o.size.x + PIN + LAP, o.end.y + 0.05])
	return out


static func _cold_door(k: Dictionary, o: Rect2, back: bool) -> void:
	var s := FK.s(k, "x_steel")
	var rubber := FK.s(k, "x_lacquer")
	for e: Array in cold_leaves(o, back):
		var at: Transform3D = e[0]
		var sg: float = e[1]
		var h: float = e[4]
		var b := at.basis
		var w: float = float(e[3]) - float(e[2])
		var mx: float = sg * (float(e[2]) + float(e[3])) * 0.5
		var edge: float = sg * float(e[3])                 # where it latches
		FK.casing(s, at * Vector3(mx, h * 0.5, -LEAF * 0.5), Vector3(w, h, LEAF), 0.018, al(STEEL, 0.12), b)
		# inside: a pan of steel, and round it the seal that closes on the frame
		F.board(s, at * Vector3(mx, h * 0.5, -LEAF - 0.002), Vector3(w - 0.15, h - 0.15, 0.016), al(STEEL, 0.18), 1, 0.004, 0.0, b)
		for x: float in [-1.0, 1.0]:
			F.board(rubber, at * Vector3(mx + x * (w * 0.5 - 0.045), h * 0.5, -LEAF - 0.008), Vector3(0.05, h - 0.04, 0.034), BLACK, 1, 0.01, 0.0, b)
		for y: float in [0.045, h - 0.045]:
			F.board(rubber, at * Vector3(mx, y, -LEAF - 0.008), Vector3(w - 0.142, 0.05, 0.032), BLACK, 0, 0.01, 0.0, b)
		# a kick plate on both faces
		F.board(s, at * Vector3(mx, 0.36, 0.003), Vector3(w - 0.08, 0.52, 0.012), al(DARK_STEEL, 0.1), 0, 0.003, 0.0, b)
		F.board(s, at * Vector3(mx, 0.36, -LEAF - 0.012), Vector3(w - 0.24, 0.46, 0.01), al(DARK_STEEL, 0.1), 0, 0.003, 0.0, b)
		for y: float in [0.42, h - 0.42]:   # hinges: a strap over the leaf, a knuckle, a block on the wall
			F.board(s, at * Vector3(sg * 0.21, y, 0.011), Vector3(0.36, 0.1, 0.026), al(STEEL, 0.5), 0, 0.008, 0.0, b)
			FK.sweep(s, [at * Vector3(0, y - 0.09, 0), at * Vector3(0, y + 0.09, 0)], [0.028, 0.028], al(STEEL, 0.5), 12)
			F.board(s, Vector3(at.origin.x - sg * 0.01, at.origin.y + y, HT + 0.07), Vector3(0.05, 0.13, 0.15), al(STEEL, 0.4), 1, 0.006, 0.0)
		# the latch: a pull outside, and inside the knob to push for anyone shut in, bright enough to find in the dark
		var lx := edge - sg * 0.14
		F.board(s, at * Vector3(lx, 1.1, 0.011), Vector3(0.1, 0.34, 0.03), al(STEEL, 0.5), 1, 0.01, 0.0, b)
		FK.sweep(s, [at * Vector3(lx, 1.2, 0.02), at * Vector3(lx - sg * 0.02, 1.18, 0.085), at * Vector3(lx - sg * 0.27, 1.08, 0.095)], [0.018, 0.018, 0.021], al(STEEL, 0.7), 10)
		F.board(s, at * Vector3(lx - sg * 0.02, 1.1, -LEAF - 0.014), Vector3(0.13, 0.2, 0.014), al(STEEL, 0.5), 1, 0.005, 0.0, b)
		FK.sweep(s, [at * Vector3(lx - sg * 0.02, 1.1, -LEAF - 0.018), at * Vector3(lx - sg * 0.02, 1.1, -LEAF - 0.065)], [0.014, 0.014], al(STEEL, 0.7), 10)
		FK.sweep(rubber, [at * Vector3(lx - sg * 0.02, 1.1, -LEAF - 0.06), at * Vector3(lx - sg * 0.02, 1.1, -LEAF - 0.085)], [0.042, 0.042], RELEASE, 16)
	if o.size.x <= 2.4:   # what the latch bites on, beside the frame
		F.board(s, Vector3((o.size.x * 0.5 + 0.16) * (-1.0 if back else 1.0), 1.125, HT + 0.06), Vector3(0.05, 0.2, 0.13), al(STEEL, 0.5), 1, 0.008, 0.0)


# ---------------------------------------------------------------- ceilings (hung up from their origin, the underside)

static func ceiling(k: Dictionary, w: float, d: float, look: int) -> void:
	var up: float = ceiling_up(look)
	var b: String = ["w_tin", "x_lacquer", "w_frost", "x_boards"][look]
	var c: Color = [al(COPPER.darkened(0.1), 0.75), al(Color(0.2, 0.045, 0.05), 1.0), al(PANEL, 0.6), al(TIMBER, 0.5)][look]
	var st := FK.s(k, b)
	if look == 3:   # boards on joists
		var n := maxi(roundi(w / 0.3), 1)
		for i in n:
			var x := -w * 0.5 + w * (i + 0.5) / n
			_under(st, x - w / n * 0.5 + 0.003, x + w / n * 0.5 - 0.003, -d * 0.5 + 0.003, d * 0.5 - 0.003, up, al(TIMBER.lerp(TIMBER_DARK, fposmod(i * 0.37, 1.0)), 0.5), 0.13 * i, true)
		_under(FK.s(k, "x_lacquer"), -w * 0.5, w * 0.5, -d * 0.5, d * 0.5, up + 0.006, BLACK, 0.0)
		var m := maxi(roundi(d / 0.9), 1)
		for i in m:
			var z := -d * 0.5 + d * (i + 0.5) / m
			F.board(st, Vector3(0, up - 0.097, z), Vector3(w, 0.206, 0.09), al(TIMBER_DARK, 0.5), 0, 0.006, 0.012)
	else:
		_under(st, -w * 0.5, w * 0.5, -d * 0.5, d * 0.5, up, c, 0.3)
	match look:
		0:
			var s := FK.s(k, "x_steel")
			var lip := [[-0.04, 0.0, 0.4], [-0.034, -0.02, 0.6], [0.0, -0.028, 0.7], [0.034, -0.02, 0.6], [0.04, 0.0, 0.4]]
			for e: Array in [[w, d, Basis()], [d, w, Basis(Vector3.UP, PI * 0.5)]]:
				var n := maxi(roundi(float(e[1]) / 3.0), 1)
				for i in range(1, n):
					F.run(s, lip, -e[0] * 0.5, e[0] * 0.5, COPPER.lightened(0.05), Transform3D(e[2], e[2] * Vector3(0, up + 0.0004 * (1.0 if e[2] == Basis() else 2.0), -float(e[1]) * 0.5 + float(e[1]) * i / n)), false)
		1:
			var wd := FK.s(k, "x_stave")
			var g := FK.s(k, "x_gilt")
			var nx := maxi(roundi(w / 3.0), 1)
			var nz := maxi(roundi(d / 3.0), 1)
			for i in nx + 1:
				F.board(wd, Vector3(-w * 0.5 + w * i / nx, up - 0.127, 0), Vector3(0.24, 0.266, d), al(WALNUT, 1.0), 2, 0.01, 0.014)
			for j in nz + 1:
				for i in nx:
					F.board(wd, Vector3(-w * 0.5 + w * (i + 0.5) / nx, up - 0.117, -d * 0.5 + d * j / nz), Vector3(w / nx - 0.24, 0.244, 0.22), al(WALNUT, 1.0), 0, 0.008, 0.014)
			for i in nx:
				for j in nz:
					var c0 := Vector3(-w * 0.5 + w * (i + 0.5) / nx, up, -d * 0.5 + d * (j + 0.5) / nz)
					var down := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c0)
					var in_ := F.mitred(g, w / nx - 0.24, d / nz - 0.22, [[0.0, 0.05, 0.15], [0.016, 0.046, 0.1], [0.034, 0.02, 0.1], [0.04, 0.001, 0.15]], GILT, down)
					F.mitred(wd, in_.x - 0.4, in_.y - 0.4, [[0.0, 0.001, 0.6], [0.012, 0.018, 0.5], [0.05, 0.018, 0.8, true], [0.062, 0.001, 0.5]], al(WALNUT, 1.0), down)
					FK.into(g, Transform3D(Basis(Vector3.RIGHT, PI), c0), func(t: SurfaceTool) -> void:
						FK.turn(t, [[0.0, 0.075, GILT], [0.03, 0.07], [0.045, 0.05], [0.05, 0.03, GILT, true], [0.12, 0.034], [0.17, 0.02], [0.175, 0.001]], 24, 0.0, func(v: float, a: float) -> float: return 1.0 + (0.12 * cos(a * 8.0) if v > 0.5 else 0.0)))
		2:
			var s := FK.s(k, "x_steel")
			var n := maxi(roundi(w / 1.2), 1)
			for i in range(1, n):
				F.board(s, Vector3(-w * 0.5 + w * i / n, up - 0.002, 0), Vector3(0.046, 0.014, d), al(STEEL, 0.1), 2, 0.004, 0.0)
	for p: Vector2 in ceiling_lamps(w, d, look):
		_ceiling_lamp(k, Vector3(p.x, up, p.y), look)
	# the back of it
	slab_back(FK.s(k, "x_lacquer"), w, d, up, up + 0.22, al(Color(0.12, 0.11, 0.11), 1.0), true, 0.006 if look == 3 else 0.0)


# The edges of a ceiling's slab w x d from y0 up to y1, and its top (museum_room.gd's too). Its underside goes to the very line where the
# walls under it end, so that no eye gets past it; its edges draw in from there at once, or they would lie in one plane with the walls' ends.
# lip: boards with gaps between them, 3 mm short of the line all round, under a sheet that much higher: out to the line first, then in.
const SLAB_IN := 0.01

static func slab_back(st: SurfaceTool, w: float, d: float, y0: float, y1: float, c: Color, top := true, lip := 0.0) -> void:
	var at := [Vector2(y0 + lip, 0.0), Vector2(y0 + lip + 0.02, SLAB_IN), Vector2(y1, SLAB_IN)]   # [how high, how far in]
	if lip > 0.0:
		at.push_front(Vector2(y0, 0.003))
	var rings := []
	for e: Vector2 in at:
		var hx := w * 0.5 - e.y
		var hz := d * 0.5 - e.y
		rings.append([Vector3(-hx, e.x, -hz), Vector3(hx, e.x, -hz), Vector3(hx, e.x, hz), Vector3(-hx, e.x, hz)])
	for i in 4:
		for j in rings.size() - 1:
			FK.grp(st, 0.3)
			var q := []
			for p: Vector3 in [rings[j][i], rings[j][(i + 1) % 4], rings[j + 1][(i + 1) % 4], rings[j + 1][i]]:
				q.append([p, c, Vector2(p.x + p.z, p.y)])
			FK.quad(st, q[0], q[1], q[2], q[3], [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][i])
	if top:
		FK.grp(st, 0.3)
		var q := []
		for p: Vector3 in rings[-1]:
			q.append([p, c, Vector2(p.x, p.z)])
		FK.quad(st, q[0], q[1], q[2], q[3], Vector3.UP)


# Where a ceiling's own lamps hang (x, z), and how far under its sheet they shine from.
const LAMP_EVERY := [7.0, 0.0, 5.0, 6.0]
const LAMP_DROP := [1.05, 0.0, 0.05, 0.5]

static func ceiling_lamps(w: float, d: float, look: int) -> Array:
	var each: float = LAMP_EVERY[look]
	if each <= 0.0 or minf(w, d) < 4.0:
		return []
	var out := []
	var nx := maxi(roundi(w / each), 1)
	var nz := maxi(roundi(d / each), 1)
	for i in nx:
		for j in nz:
			out.append(Vector2(-w * 0.5 + w * (i + 0.5) / nx, -d * 0.5 + d * (j + 0.5) / nz))
	return out


static func _ceiling_lamp(k: Dictionary, at: Vector3, look: int) -> void:
	var s := FK.s(k, "x_steel")
	var lit := FK.s(k, "w_lit")
	match look:
		0:   # a copper dome on a rod
			FK.sweep(s, [at, at + Vector3(0, -0.72, 0)], [0.014, 0.014], al(BRASS, 0.6), 8)
			FK.into(s, Transform3D(Basis(), at), func(t: SurfaceTool) -> void: FK.turn(t, [[0.09, -0.05, al(BRASS, 0.6)], [0.075, -0.012], [0.05, 0.0]], 16))
			FK.into(s, Transform3D(Basis(), at + Vector3(0, -1.1, 0)), func(t: SurfaceTool) -> void:
				FK.turn(t, [[0.39, 0.0, al(COPPER, 0.7)], [0.405, 0.006], [0.405, 0.024], [0.385, 0.05], [0.33, 0.13], [0.24, 0.21], [0.13, 0.27], [0.07, 0.3, al(BRASS, 0.7), true], [0.06, 0.36], [0.03, 0.4], [0.0, 0.4]], 32)
				FK.turn(t, [[0.0, 0.255, al(Color(0.95, 0.8, 0.6), 0.2)], [0.13, 0.245], [0.23, 0.195], [0.32, 0.115], [0.39, 0.0]], 32))
			FK.into(lit, Transform3D(Basis(), at + Vector3(0, -1.0, 0)), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(0.09, 0.11, 0.09), Color(1.0, 0.76, 0.46, 1.0), 8, 14))
		2:   # a long flat light behind a wire guard
			F.board(s, at + Vector3(0, -0.02, 0), Vector3(1.5, 0.04, 0.3), al(STEEL, 0.1), 0, 0.01, 0.0)
			F.board(lit, at + Vector3(0, -0.055, 0), Vector3(1.38, 0.035, 0.2), Color(0.72, 0.9, 1.0, 1.0), 0, 0.012, 0.0)
			for i in 7:
				var x := -0.66 + 0.22 * i
				FK.sweep(s, [at + Vector3(x, -0.03, -0.14), at + Vector3(x, -0.095, -0.1), at + Vector3(x, -0.095, 0.1), at + Vector3(x, -0.03, 0.14)], [0.006, 0.006, 0.006, 0.006], al(STEEL, 0.4), 6)
		3:   # a bulb in a cage, on a cord
			FK.sweep(FK.s(k, "x_lacquer"), [at, at + Vector3(0, -0.34, 0)], [0.009, 0.009], BLACK, 6)
			FK.into(s, Transform3D(Basis(), at + Vector3(0, -0.42, 0)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.062, -0.01, al(BRASS, 0.5)], [0.062, 0.03], [0.036, 0.055], [0.034, 0.1], [0.0, 0.1]], 16))
			FK.into(lit, Transform3D(Basis(), at + Vector3(0, -0.5, 0)), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(0.055, 0.075, 0.055), Color(1.0, 0.72, 0.4, 1.0), 8, 12))
			for i in 6:
				var d := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
				FK.sweep(s, [at + d * 0.06 + Vector3(0, -0.42, 0), at + d * 0.095 + Vector3(0, -0.5, 0), at + d * 0.07 + Vector3(0, -0.6, 0), at + Vector3(0, -0.625, 0)], [0.005, 0.005, 0.005, 0.005], al(DARK_STEEL, 0.4), 6)


# How far over its origin a ceiling's sheet is: beams hang down to the origin, so what stands under it is told the true height.
static func ceiling_up(look: int) -> float:
	return [0.03, 0.26, 0.01, 0.2][look]


static func _under(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, y: float, c: Color, seed: float, along_z := false) -> void:
	FK.grp(st, fposmod(seed, 1.0))
	var q := []
	for p: Vector2 in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]:
		q.append([Vector3(p.x, y, p.y), c, Vector2(p.x, p.y)])
	FK.quad(st, q[0], q[1], q[2], q[3], Vector3.DOWN)


# ---------------------------------------------------------------- a storage rack

const RACK_STEP := 0.8

# The tops of its shelves, bottom first.
static func rack_tops(h: float) -> Array:
	var n := maxi(floori((h - 0.24) / RACK_STEP), 1)
	var out := []
	for i in n + 1:
		out.append(0.24 + (h - 0.24) * i / n)
	return out


static func rack(k: Dictionary, w: float, h: float, d: float, look: int) -> void:
	var bays := maxi(roundi(w / 1.5), 1)
	var tops := rack_tops(h)
	var timber := look == 0
	var st := FK.s(k, "x_boards" if timber else "x_steel")
	for i in bays + 1:
		var x := -w * 0.5 + 0.045 + (w - 0.09) * i / bays
		for sg: float in [-1.0, 1.0]:
			if timber:
				F.board(st, Vector3(x, (h + 0.05) * 0.5, sg * (d * 0.5 - 0.045)), Vector3(0.09, h + 0.05, 0.09), al(TIMBER, 0.5), 1, 0.006, 0.014)
			else:
				FK.sweep(st, [Vector3(x, 0.03, sg * (d * 0.5 - 0.04)), Vector3(x, h + 0.06, sg * (d * 0.5 - 0.04))], [0.021, 0.021], al(STEEL, 0.4), 10)
				F.board(FK.s(k, "x_lacquer"), Vector3(x, 0.016, sg * (d * 0.5 - 0.04)), Vector3(0.075, 0.032, 0.075), BLACK, 0, 0.006, 0.0)
	for j in tops.size():
		var y: float = tops[j]
		if timber:
			var n := maxi(roundi(d / 0.17), 2)
			for i in n:
				F.board(st, Vector3(0, y - 0.02, -d * 0.5 + d * (i + 0.5) / n), Vector3(w - 0.004, 0.04, d / n - 0.006), al(TIMBER.lerp(TIMBER_DARK, fposmod(i * 0.61 + j * 0.37, 1.0) * 0.6), 0.5), 0, 0.004, 0.012, Basis(), fposmod(i * 0.31 + j * 0.17, 1.0))
			for i in bays + 1:
				F.board(st, Vector3(-w * 0.5 + 0.045 + (w - 0.09) * i / bays, y - 0.075, 0), Vector3(0.055, 0.07, d - 0.19), al(TIMBER_DARK, 0.5), 2, 0.005, 0.01)
		else:
			F.board(st, Vector3(0, y - 0.012, 0), Vector3(w - 0.004, 0.024, d - 0.03), al(STEEL, 0.12), 0, 0.006, 0.0)
			for sg: float in [-1.0, 1.0]:   # a rolled lip, front and back
				FK.sweep(st, [Vector3(-w * 0.5 + 0.004, y - 0.028, sg * (d * 0.5 - 0.016)), Vector3(w * 0.5 - 0.004, y - 0.028, sg * (d * 0.5 - 0.016))], [0.014, 0.014], al(STEEL, 0.4), 8)
			if look == 2:
				var fr := FK.s(k, "w_frost")
				FK.grp(fr, 0.1 * j)
				var q := []
				for e: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
					q.append([Vector3(e.x * (w - 0.03), y + 0.004, e.y * (d - 0.05)), al(PANEL, 0.7), e * Vector2(w, d) + Vector2(0, j * 1.7)])
				FK.quad(fr, q[0], q[1], q[2], q[3], Vector3.UP)
	# the ends braced, and a cross in the back of every other bay
	var b2 := FK.s(k, "x_boards") if timber else FK.s(k, "x_steel")
	var c2 := al(TIMBER_DARK, 0.5) if timber else al(STEEL, 0.3)
	for sg: float in [-1.0, 1.0]:
		for j in tops.size() - 1:
			var y0: float = tops[j] + 0.02
			var y1: float = tops[j + 1] - 0.1
			var a := Vector3(sg * (w * 0.5 - 0.045), y0, -d * 0.5 + 0.09)
			var b := Vector3(sg * (w * 0.5 - 0.045), y1, d * 0.5 - 0.09)
			if j % 2 == 1:
				var t := a.z
				a.z = b.z
				b.z = t
			FK.sweep(b2, [a, b], [Vector2(0.012, 0.028), Vector2(0.012, 0.028)] if timber else [0.009, 0.009], c2, 6)


# ---------------------------------------------------------------- the oven you run through

const OVEN := Vector3(3.0, 3.3, 3.0)
const OVEN_IN := Vector2(2.1, 2.25)     # its mouth
const OVEN_TOP := 3.0                   # its flat top, to stand on

static func oven(k: Dictionary, look: int) -> void:
	var heat: float = [0.8, 0.8, 0.28][look]
	var hx := OVEN.x * 0.5
	var hz := OVEN.z * 0.5
	var mx := OVEN_IN.x * 0.5
	var my := OVEN_IN.y
	var en := FK.s(k, "x_enamel")
	var br := FK.s(k, "x_steel")
	var fi := FK.s(k, "w_fire")
	var iron := FK.s(k, "x_iron")
	# inside: brick that glows, hottest low down
	for sg: float in [-1.0, 1.0]:
		for part: Array in [[0.0, 1.1, 1.0, 0.75], [1.1, my, 0.75, 0.5]]:
			FK.grp(fi, 0.2)
			var q := []
			for p: Vector2 in [Vector2(-hz + 0.12, part[0]), Vector2(hz - 0.12, part[0]), Vector2(hz - 0.12, part[1]), Vector2(-hz + 0.12, part[1])]:
				q.append([Vector3(sg * mx, p.y, p.x), Color(1, 1, 1, heat * (part[2] if p.y == part[0] else part[3])), Vector2(p.x, p.y)])
			FK.quad(fi, q[0], q[1], q[2], q[3], Vector3(-sg, 0, 0))
	_under(fi, -mx, mx, -hz + 0.12, hz - 0.12, my, Color(1, 1, 1, heat * 0.7), 0.4)
	# the floor: a bed of heat with iron bars over it, flush with the kitchen's
	FK.grp(fi, 0.6)
	var fq := []
	for p: Vector2 in [Vector2(-mx, -hz + 0.1), Vector2(mx, -hz + 0.1), Vector2(mx, hz - 0.1), Vector2(-mx, hz - 0.1)]:
		fq.append([Vector3(p.x, 0.006, p.y), Color(1, 1, 1, heat * 1.05), p])
	FK.quad(fi, fq[0], fq[1], fq[2], fq[3], Vector3.UP)
	for i in 15:
		F.board(iron, Vector3(0, 0.022, -hz + 0.2 + (hz * 2.0 - 0.4) * i / 14.0), Vector3(mx * 2.0, 0.02, 0.085), al(IRON.lightened(0.05), 0.4), 0, 0.004, 0.0)
	for sg: float in [-1.0, 1.0]:
		F.board(iron, Vector3(sg * (mx - 0.06), 0.019, 0), Vector3(0.1, 0.03, hz * 2.0 - 0.22), IRON, 2, 0.004, 0.0)
	# the elements: a glowing rod folded up each side wall, on china buttons, and one under the roof
	var hot := FK.s(k, "x_hot")
	var hc := Color(1, 1, 1, [0.95, 0.95, 0.3][look])
	for sg: float in [-1.0, 1.0]:
		var pts := []
		var n := 7
		for i in n:
			var z := -hz + 0.42 + (hz * 2.0 - 0.84) * i / (n - 1.0)
			var lo := Vector3(sg * (mx - 0.045), 0.42, z)
			var hi := Vector3(sg * (mx - 0.045), 1.75, z)
			var bend := (hz * 2.0 - 0.84) / (n - 1.0) * 0.5
			var up: Vector3 = Vector3.UP * (1.0 if i % 2 == 0 else -1.0)
			var foot: Vector3 = lo if i % 2 == 0 else hi
			var head: Vector3 = hi if i % 2 == 0 else lo
			pts.append_array([foot + up * (0.02 if i == 0 else bend), head - up * (0.02 if i == n - 1 else bend)])
			if i < n - 1:
				for j in 7:
					var a := PI * (j + 1.0) / 8.0
					pts.append(head - up * bend + up * sin(a) * bend + Vector3(0, 0, bend * (1.0 - cos(a))))
		var r := []
		for p in pts:
			r.append(0.021)
		FK.sweep(hot, pts, r, hc, 8, 0.2, Vector3.FORWARD)
		for i in 4:
			F.board(FK.s(k, "x_lacquer"), Vector3(sg * (mx - 0.02), 1.1, -hz + 0.42 + (hz * 2.0 - 0.84) * (i * 2) / 6.0), Vector3(0.05, 0.06, 0.075), Color(0.8, 0.76, 0.68, 0.8), 1, 0.012, 0.0)
	for i in 4:
		var x := -mx + 0.3 + (mx * 2.0 - 0.6) * i / 3.0
		FK.sweep(hot, [Vector3(x, my - 0.06, -hz + 0.35), Vector3(x, my - 0.06, hz - 0.35)], [0.021, 0.021], hc, 8, 0.3)
	for z: float in [-0.8, 0.0, 0.8]:
		F.board(iron, Vector3(0, my - 0.028, z), Vector3(mx * 2.0 - 0.2, 0.05, 0.05), IRON, 0, 0.004, 0.0)
	if look == 1:   # the runners for the trays, bread on them
		for sg: float in [-1.0, 1.0]:
			for y: float in [0.5, 1.0, 1.5]:
				F.board(iron, Vector3(sg * (mx - 0.13), y, 0), Vector3(0.24, 0.022, hz * 2.0 - 0.5), al(IRON, 0.4), 2, 0.004, 0.0)
				for i in 5:
					var c := Vector3(sg * (mx - 0.13), y + 0.055, -1.0 + 0.5 * i)
					FK.into(FK.s(k, "x_bun"), Transform3D(Basis(Vector3.UP, 0.1 * (i % 3 - 1)), c), func(t: SurfaceTool) -> void:
						FK.egg(t, Vector3(0.09, 0.062, 0.17), Color(0.85, 0.52, 0.22), 8, 14, 0.17 * i))
	# both fronts
	for sg: float in [-1.0, 1.0]:
		FK.place(k, Transform3D(Basis() if sg > 0.0 else Basis(Vector3.UP, PI), Vector3.ZERO), func(kk: Dictionary) -> void: _oven_front(kk, look, hx, hz, mx, my))
	# the top: a steel deck, its edge turned up a little
	FK.grp(br, 0.2)
	var tq := []
	for p: Vector2 in [Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)]:
		tq.append([Vector3(p.x, OVEN_TOP, p.y), al(DARK_STEEL.lightened(0.15), 0.05), p])
	FK.quad(br, tq[0], tq[1], tq[2], tq[3], Vector3.UP)
	# its sides (a row's end)
	for sg: float in [-1.0, 1.0]:
		FK.grp(en, 0.3)
		var q := []
		for p: Vector2 in [Vector2(-hz, 0), Vector2(hz, 0), Vector2(hz, OVEN_TOP), Vector2(-hz, OVEN_TOP)]:
			q.append([Vector3(sg * hx, p.y, p.x), al(BLACK, 0.8), p])
		FK.quad(en, q[0], q[1], q[2], q[3], Vector3(sg, 0, 0))
	# a flue out of the middle, capped
	FK.into(br, Transform3D(Basis(), Vector3(0, OVEN_TOP, 0)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.2, 0.0, al(COPPER, 0.5)], [0.2, 0.02], [0.15, 0.04, al(COPPER, 0.5), true], [0.13, 0.05], [0.13, 0.24], [0.15, 0.25, al(COPPER, 0.6), true], [0.15, 0.275], [0.02, 0.3], [0.0, 0.3]], 24))


# A front, facing +z: enameled iron round the mouth, brass, the door swung up over it like an awning, gauges and knobs.
static func _oven_front(k: Dictionary, look: int, hx: float, hz: float, mx: float, my: float) -> void:
	var en := FK.s(k, "x_enamel")
	var br := FK.s(k, "x_steel")
	var mouth := Rect2(-mx, 0.0, mx * 2.0, my)
	FK.grp(en, 0.1)
	for r: Rect2 in _less(Rect2(-hx, 0.0, hx * 2.0, OVEN_TOP), mouth):
		var q := []
		for p: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			q.append([Vector3(p.x, p.y, hz), al(BLACK, 0.9), p])
		FK.quad(en, q[0], q[1], q[2], q[3], Vector3.BACK)
	_frame(br, mouth, [[-0.09, hz, 0.4], [-0.09, hz + 0.03, 0.5], [-0.08, hz + 0.045, 0.7], [-0.03, hz + 0.045, 0.6], [-0.012, hz + 0.036, 0.7], [0.0, hz + 0.02, 0.6], [0.0, hz - 0.12, 0.4, true]], BRASS)
	# the piers: an oxblood panel each, framed in brass, and the foot
	for sg: float in [-1.0, 1.0]:
		var x := sg * (hx - 0.18)
		var xf := Transform3D(Basis(), Vector3(x, 1.12, hz))
		F.mitred(br, 0.3, 1.5, [[0.0, 0.001, 0.5], [0.004, 0.014, 0.6], [0.018, 0.014, 0.5], [0.024, 0.001, 0.5]], BRASS, xf)
		F.board(en, Vector3(x, 1.12, hz + 0.004), Vector3(0.25, 1.45, 0.008), al(OX, 1.0), 1, 0.002, 0.0)
		F.board(en, Vector3(x, 0.12, hz + 0.03), Vector3(0.35, 0.24, 0.06), al(BLACK.lightened(0.04), 0.8), 0, 0.01, 0.0)
	# knobs up the right pier, a gauge on the left
	for i in 3:
		FK.dial(FK.s(k, "x_plastic"), Vector3(hx - 0.18, 0.75 + 0.3 * i, hz + 0.008), Vector3.BACK, 0.055, Color(0.1, 0.1, 0.1))
	_gauge(k, Vector3(-hx + 0.18, 1.35, hz + 0.008), 0.1, [1.9, 1.9, 0.9][look])
	# the board over the mouth: a brass name plate, a lamp each side
	F.run(br, [[0.0, 0.0, 0.5], [0.05, 0.004, 0.6], [0.06, 0.02, 0.7], [0.05, 0.036, 0.6], [0.0, 0.04, 0.5]], -hx, hx, BRASS, Transform3D(Basis(), Vector3(0, OVEN_TOP - 0.05, hz)), true)
	for sg: float in [-1.0, 1.0]:
		FK.into(FK.s(k, "w_lit"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sg * (hx - 0.18), 2.6, hz)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.05, 0.0, Color(1.0, 0.5, 0.18, [1.0, 1.0, 0.25][look])], [0.048, 0.03], [0.035, 0.052], [0.0, 0.062]], 16))
		FK.into(br, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sg * (hx - 0.18), 2.6, hz)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.085, 0.0, al(BRASS, 0.5)], [0.085, 0.014], [0.07, 0.024], [0.054, 0.024], [0.05, 0.014]], 20))
	# the door, up out of the way: hinged at the top of the mouth, a window in it, a long rail for a handle
	var dw := mx * 2.0 + 0.06
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(-72.0))
	var at := Transform3D(tilt, Vector3(0, my + 0.13, hz + 0.06))
	var dh := 0.62
	FK.casing(en, at * Vector3(0, dh * 0.5, 0.0), Vector3(dw, dh, 0.09), 0.018, al(OX, 0.9), tilt)
	F.board(br, at * Vector3(0, dh * 0.5, 0.047), Vector3(dw - 0.1, dh - 0.12, 0.012), al(BRASS, 0.5), 0, 0.004, 0.0, tilt)
	F.board(en, at * Vector3(0, dh * 0.5, 0.055), Vector3(dw - 0.16, dh - 0.18, 0.01), al(BLACK, 1.0), 0, 0.003, 0.0, tilt)
	for i in 3:   # three panes, warm from inside
		F.board(FK.s(k, "w_lit"), at * Vector3((i - 1) * (dw - 0.3) / 3.0, dh * 0.5, 0.061), Vector3((dw - 0.3) / 3.0 - 0.06, dh - 0.27, 0.008), Color(1.0, 0.36, 0.1, [0.5, 0.5, 0.12][look]), 0, 0.003, 0.0, tilt)
	FK.sweep(br, [at * Vector3(-dw * 0.42, dh - 0.03, 0.13), at * Vector3(dw * 0.42, dh - 0.03, 0.13)], [0.021, 0.021], al(BRASS, 0.8), 12)
	for x: float in [-0.36, 0.0, 0.36]:
		FK.sweep(br, [at * Vector3(x * dw, dh - 0.03, 0.04), at * Vector3(x * dw, dh - 0.03, 0.13)], [0.014, 0.014], al(BRASS, 0.7), 8)
	for sg: float in [-1.0, 1.0]:   # hinges, and a stay each side
		FK.sweep(br, [Vector3(sg * (mx - 0.1) - 0.09, my + 0.12, hz + 0.05), Vector3(sg * (mx - 0.1) + 0.09, my + 0.12, hz + 0.05)], [0.03, 0.03], al(DARK_STEEL, 0.3), 12)
		FK.sweep(br, [Vector3(sg * (mx + 0.05), my + 0.62, hz + 0.02), at * Vector3(sg * (mx + 0.05), dh * 0.8, 0.0)], [0.012, 0.012], al(STEEL, 0.5), 8)


# A dial gauge on a wall facing +z, its needle turned `to`.
static func _gauge(k: Dictionary, at: Vector3, r: float, to: float) -> void:
	FK.into(FK.s(k, "x_steel"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at), func(t: SurfaceTool) -> void:
		FK.turn(t, [[r * 1.12, 0.0, al(BRASS, 0.6)], [r * 1.12, 0.02], [r * 1.04, 0.034], [r * 0.95, 0.034], [r * 0.93, 0.018]], 28))
	var face := FK.s(k, "x_lacquer")
	FK.into(face, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at), func(t: SurfaceTool) -> void: FK.disc(t, r * 0.95, 0.016, Color(0.9, 0.87, 0.78, 0.9), 28))
	var ink := FK.s(k, "x_plastic")
	for i in 9:
		var a := -2.2 + 4.4 * i / 8.0
		var d := Vector3(sin(a), cos(a), 0.0)
		F.board(ink, at + d * r * 0.78 + Vector3(0, 0, 0.0175), Vector3(r * 0.05, r * (0.24 if i % 2 == 0 else 0.14), 0.002), Color(0.6, 0.05, 0.04) if i > 5 else Color(0.08, 0.07, 0.07), 1, 0.0005, 0.0, Basis(Vector3.BACK, -a))
	var n := Basis(Vector3.BACK, -to)
	F.board(ink, at + n * Vector3(0, r * 0.28, 0.021), Vector3(r * 0.06, r * 0.86, 0.003), Color(0.5, 0.04, 0.03), 1, 0.0008, 0.0, n)
	FK.into(FK.s(k, "x_steel"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at), func(t: SurfaceTool) -> void: FK.turn(t, [[r * 0.12, 0.02, al(BRASS, 0.7)], [r * 0.1, 0.03], [0.0, 0.032]], 14))


# ---------------------------------------------------------------- the great range and its hood

const RANGE := Vector3(9.4, 5.42, 2.8)
const RANGE_BODY := Vector3(9.0, 0.92, 2.1)
const HOOD_LOW := 2.42
# The hood's outline: [half length, half depth, height] up from its lip.
const HOOD := [[4.7, 1.4, 2.42], [4.7, 1.4, 2.72], [4.5, 1.25, 2.78], [3.7, 0.98, 3.05], [2.85, 0.76, 3.4], [2.15, 0.6, 3.8], [1.75, 0.52, 4.3], [1.65, 0.5, 5.42]]


static func burners() -> Array:   # where its burners' middles are, on the top
	var out := []
	for i in 8:
		for z: float in [-0.52, 0.52]:
			out.append(Vector3(-3.85 + 1.1 * i, RANGE_BODY.y, z))
	return out


static func great_range(k: Dictionary) -> void:
	var en := FK.s(k, "x_enamel")
	var s := FK.s(k, "x_steel")
	var ir := FK.s(k, "x_iron")
	var hx := RANGE_BODY.x * 0.5
	var hz := RANGE_BODY.z * 0.5
	var y := RANGE_BODY.y
	F.board(FK.s(k, "x_lacquer"), Vector3(0, 0.05, 0), Vector3(hx * 2.0 - 0.16, 0.1, hz * 2.0 - 0.16), BLACK, 0, 0.004, 0.0)
	FK.casing(en, Vector3(0, 0.1 + (y - 0.16) * 0.5, 0), Vector3(hx * 2.0, y - 0.16, hz * 2.0), 0.02, al(BLACK, 0.9))
	FK.casing(s, Vector3(0, y - 0.03, 0), Vector3(hx * 2.0 + 0.1, 0.06, hz * 2.0 + 0.1), 0.024, al(STEEL, 0.15))
	for sg: float in [-1.0, 1.0]:
		FK.place(k, Transform3D(Basis() if sg > 0.0 else Basis(Vector3.UP, PI), Vector3.ZERO), func(kk: Dictionary) -> void: _range_front(kk, hx, hz, y))
		FK.place(k, Transform3D(Basis(Vector3.UP, sg * PI * 0.5), Vector3(sg * hx, 0, 0)), func(kk: Dictionary) -> void:   # its ends: a panel, a rail with a cloth
			F.board(FK.s(kk, "x_enamel"), Vector3(0, 0.46, 0.006), Vector3(1.7, 0.56, 0.012), al(OX, 1.0), 0, 0.004, 0.0)
			F.mitred(FK.s(kk, "x_steel"), 1.78, 0.64, [[0.0, 0.002, 0.5], [0.006, 0.02, 0.6], [0.028, 0.02, 0.5], [0.036, 0.004, 0.5]], BRASS, Transform3D(Basis(), Vector3(0, 0.46, 0)))
			_rail(kk, -0.85, 0.85, 0.82, 0.1)
			F.cloth(kk, Transform3D(Basis(), Vector3(0.35, 0.0, 0.1)), 0.42, [Vector2(-0.024, 0.52), Vector2(-0.024, 0.7), Vector2(-0.022, 0.82), Vector2(0.0, 0.843), Vector2(0.024, 0.82), Vector2(0.026, 0.6), Vector2(0.026, 0.42)], 0.82, Color(0.6, 0.1, 0.09)))
	# the burners: a round well in the steel, a crown of small flames gone to a glow, iron bars across
	for b: Vector3 in burners():
		var lit := (roundi(b.x * 10.0) + (3 if b.z > 0.0 else 0)) % 4 != 0
		FK.into(ir, Transform3D(Basis(), b), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.4, 0.001, al(IRON, 0.8)], [0.4, 0.014], [0.385, 0.022], [0.36, 0.018, al(IRON, 0.9), true], [0.2, 0.006], [0.16, 0.004]], 22)
			FK.turn(t, [[0.16, 0.004, al(IRON, 0.7)], [0.15, 0.026], [0.1, 0.034, al(IRON, 0.5), true], [0.0, 0.036]], 20))
		if lit:
			FK.into(FK.s(k, "x_hot"), Transform3D(Basis(), b), func(t: SurfaceTool) -> void:
				FK.turn(t, [[0.215, 0.012, Color(1, 1, 1, 0.8)], [0.2, 0.03, Color(1, 1, 1, 1.0)], [0.165, 0.03, Color(1, 1, 1, 1.0)], [0.158, 0.012, Color(1, 1, 1, 0.8)]], 24, 0.4))
		for i in 4:
			var bb := Basis(Vector3.UP, PI * 0.25 + PI * 0.5 * i)
			F.board(ir, b + bb * Vector3(0.29, 0.034, 0), Vector3(0.3, 0.032, 0.03), al(IRON, 0.35), 0, 0.005, 0.0, bb)
	for x: float in [-3.3, -1.1, 1.1, 3.3]:   # a flat iron strip between the fours
		F.board(ir, Vector3(x + 0.0, y + 0.006, 0), Vector3(0.13, 0.014, hz * 2.0 - 0.1), al(IRON, 0.6), 2, 0.004, 0.0)
	_hood(k)


# One long side: four ovens with a lit window each, two drawers over the feet, a row of knobs, a brass rail from end to end.
static func _range_front(k: Dictionary, hx: float, hz: float, y: float) -> void:
	var en := FK.s(k, "x_enamel")
	var s := FK.s(k, "x_steel")
	var each := hx * 2.0 / 4.0
	F.board(s, Vector3(0, 0.76, hz + 0.004), Vector3(hx * 2.0 - 0.06, 0.16, 0.012), al(STEEL, 0.2), 0, 0.003, 0.0)
	for i in 4:
		var x := -hx + each * (i + 0.5)
		F.board(en, Vector3(x, 0.4, hz + 0.02), Vector3(each - 0.2, 0.5, 0.04), al(OX, 1.0), 0, 0.012, 0.0)
		F.mitred(s, each - 0.56, 0.3, [[0.0, 0.0, 0.5], [0.004, 0.014, 0.6], [0.022, 0.014, 0.6], [0.03, 0.002, 0.5]], BRASS, Transform3D(Basis(), Vector3(x, 0.375, hz + 0.04)))
		F.board(FK.s(k, "w_lit"), Vector3(x, 0.375, hz + 0.042), Vector3(each - 0.62, 0.24, 0.005), Color(1.0, 0.34, 0.09, 0.62 if i != 1 else 0.3), 0, 0.001, 0.0)
		for q: float in [-0.25, 0.25]:   # the bars you see through the glass
			F.board(FK.s(k, "x_iron"), Vector3(x, 0.375 + q * 0.32, hz + 0.0462), Vector3(each - 0.64, 0.012, 0.003), IRON, 0, 0.0008, 0.0)
		FK.sweep(s, [Vector3(x - each * 0.36, 0.6, hz + 0.085), Vector3(x + each * 0.36, 0.6, hz + 0.085)], [0.014, 0.014], al(BRASS, 0.8), 7)
		for sg: float in [-1.0, 1.0]:
			FK.sweep(s, [Vector3(x + sg * each * 0.32, 0.6, hz + 0.04), Vector3(x + sg * each * 0.32, 0.6, hz + 0.08)], [0.011, 0.01], al(BRASS, 0.7), 5)
		for sg: float in [-1.0, 1.0]:
			F.board(s, Vector3(x + sg * (each * 0.5 - 0.17), 0.4, hz + 0.045), Vector3(0.045, 0.1, 0.02), al(BRASS, 0.6), 1, 0.004, 0.0)
		for j in 4:   # (its knobs, plainer than fine_kit.gd's: there are 32)
			var kc := Color(0.45, 0.05, 0.045) if j % 2 == 0 else Color(0.1, 0.1, 0.1)
			FK.into(FK.s(k, "x_plastic"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x + (j - 1.5) * 0.36, 0.77, hz + 0.01)), func(t: SurfaceTool) -> void:
				FK.turn(t, [[0.042, 0.0, Color(0.8, 0.81, 0.83)], [0.034, 0.008, kc, true], [0.031, 0.032], [0.024, 0.038], [0.0, 0.038]], 12))
			F.board(FK.s(k, "x_steel"), Vector3(x + (j - 1.5) * 0.36, 0.785, hz + 0.0485), Vector3(0.006, 0.026, 0.003), al(STEEL, 0.6), 1, 0.0008, 0.0)
	_rail(k, -hx + 0.03, hx - 0.03, y - 0.03, hz + 0.13, hz + 0.04)
	for e: Array in [[-1.6, Color(0.6, 0.1, 0.09)], [2.75, Color(0.2, 0.22, 0.26)]]:   # two cloths over it
		F.cloth(k, Transform3D(Basis(), Vector3(e[0], 0.0, hz + 0.13)), 0.4, [Vector2(-0.026, 0.62), Vector2(-0.026, 0.8), Vector2(-0.022, 0.895), Vector2(0.0, 0.914), Vector2(0.024, 0.89), Vector2(0.028, 0.7), Vector2(0.028, 0.46)], 0.89, e[1])


# A brass rail along x at height y, z out from the wall's face at `from`.
static func _rail(k: Dictionary, x0: float, x1: float, y: float, z: float, from := 0.0) -> void:
	var s := FK.s(k, "x_steel")
	FK.sweep(s, [Vector3(x0, y, z), Vector3(x1, y, z)], [0.019, 0.019], al(BRASS, 0.85), 10)
	var n := maxi(roundi((x1 - x0) / 1.5), 1)
	for i in n + 1:
		var x := lerpf(x0 + 0.06, x1 - 0.06, float(i) / n)
		FK.sweep(s, [Vector3(x, y, from), Vector3(x, y, z)], [0.013, 0.013], al(BRASS, 0.7), 8)
		FK.into(s, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y, from)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.034, 0.0, al(BRASS, 0.6)], [0.03, 0.01], [0.014, 0.014]], 12))


# The hood: beaten copper swept up into its duct, strapped and riveted in brass, lamps and filters under it, pans round its lip.
static func _hood(k: Dictionary) -> void:
	var s := FK.s(k, "x_steel")
	var tin := al(COPPER, 0.42)
	var rings := []
	for i in HOOD.size():
		var h: Array = HOOD[i]
		var ring := [h[0], h[1], -h[1], h[2], tin]
		if i == 1 or i == 2:
			ring.append(true)
		rings.append(ring)
	# (four sides, each cut across so that the sheet's joints show)
	for side in 4:
		for i in rings.size() - 1:
			var a: Array = rings[i]
			var b: Array = rings[i + 1]
			var cuts := 6 if side % 2 == 0 and i > 1 else 1
			for c in cuts:
				FK.grp(s, fposmod(0.21 * side + 0.137 * c + 0.31 * i, 1.0) if i < 2 else fposmod(0.21 * side + 0.137 * c, 1.0))
				var q := []
				for e: Array in [[a, float(c) / cuts], [a, float(c + 1) / cuts], [b, float(c + 1) / cuts], [b, float(c) / cuts]]:
					var r: Array = e[0]
					var p := [Vector3(lerpf(-r[0], r[0], e[1]), r[3], r[1]), Vector3(r[0], r[3], lerpf(r[1], r[2], e[1])), Vector3(lerpf(r[0], -r[0], e[1]), r[3], r[2]), Vector3(-r[0], r[3], lerpf(r[2], r[1], e[1]))][side] as Vector3
					var shade: float = 0.82 + 0.26 * fposmod(sin(c * 12.9 + side * 78.2) * 43.7, 1.0) if i > 1 else 1.0
					q.append([p, Color(tin.r * shade, tin.g * shade, tin.b * shade, tin.a), Vector2(p.z if side % 2 else p.x, p.y * 1.3)])
				var away: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][side]
				var up: Vector3 = (q[3][0] as Vector3) - q[0][0]
				FK.quad(s, q[0], q[1], q[2], q[3], away * maxf(up.y, 0.01) - Vector3.UP * up.dot(away))
	var last: Array = HOOD[-1]
	var cap := []
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		cap.append([Vector3(e.x * last[0], last[2], e.y * last[1]), al(DARK_STEEL, 0.1), e])
	FK.grp(s)
	FK.quad(s, cap[0], cap[1], cap[2], cap[3], Vector3.UP)
	# the lip: a brass tube under, a brass band with rivets over
	for z: float in [-1.0, 1.0]:
		FK.sweep(s, [Vector3(-4.72, HOOD_LOW, z * 1.42), Vector3(4.72, HOOD_LOW, z * 1.42)], [0.034, 0.034], al(BRASS, 0.7), 10)
		F.board(s, Vector3(0, 2.7, z * 1.405), Vector3(9.44, 0.07, 0.022), al(BRASS, 0.5), 0, 0.006, 0.0)
		for i in 18:
			_rivet(s, Vector3(-4.6 + 9.2 * i / 17.0, 2.7, z * 1.416), Vector3(0, 0, z), 0.015)
	for x: float in [-1.0, 1.0]:
		FK.sweep(s, [Vector3(x * 4.72, HOOD_LOW, -1.42), Vector3(x * 4.72, HOOD_LOW, 1.42)], [0.034, 0.034], al(BRASS, 0.7), 10)
		F.board(s, Vector3(x * 4.705, 2.7, 0), Vector3(0.022, 0.07, 2.8), al(BRASS, 0.5), 2, 0.006, 0.0)
	# straps up the corners and up each joint
	for sz: float in [-1.0, 1.0]:
		for c in 7:
			var f := -1.0 + c / 3.0
			var pts := []
			for i in range(2, HOOD.size()):
				var h: Array = HOOD[i]
				pts.append(Vector3(f * h[0], h[2], sz * (h[1] + 0.003)))
			var edge := c == 0 or c == 6
			for i in pts.size() - 1:
				var a: Vector3 = pts[i]
				var b: Vector3 = pts[i + 1]
				var d := (b - a).normalized()
				var out := (Vector3(0, 0, sz) - d * d.z * sz).normalized()
				var side := d.cross(out).normalized()
				F.board(s, (a + b) * 0.5 + out * 0.004, Vector3(0.075 if edge else 0.05, (b - a).length() + 0.015, 0.014), al(BRASS, 0.5), 1, 0.004, 0.0, Basis(side, d, out) if side.cross(d).dot(out) > 0.0 else Basis(-side, d, out))
				_rivet(s, a.lerp(b, 0.5) + out * 0.011, out, 0.012)
	# the badge: a flame in brass on a black plate, front and back
	for sz: float in [-1.0, 1.0]:
		var d := (Vector3(0, HOOD[4][2], HOOD[4][1]) - Vector3(0, HOOD[3][2], HOOD[3][1])).normalized()
		var tilt := Basis(Vector3.RIGHT, -atan2(-d.z, d.y))
		var at := Transform3D(tilt, Vector3(0, 3.22, 0.87 + 0.035))
		if sz < 0.0:
			at = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * at
		FK.into(FK.s(k, "x_enamel"), at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), func(t: SurfaceTool) -> void: FK.turn(t, [[0.26, -0.03, BLACK], [0.26, 0.02], [0.245, 0.03], [0.0, 0.03]], 32))
		FK.into(s, at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), func(t: SurfaceTool) -> void: FK.turn(t, [[0.285, -0.03, al(BRASS, 0.6)], [0.285, 0.025], [0.275, 0.04], [0.255, 0.04], [0.247, 0.028]], 32))
		for e: Array in [[0.0, 0.2, 0.05], [-0.09, 0.13, 0.036], [0.09, 0.14, 0.036]]:
			FK.sweep(s, [at * Vector3(e[0] * 0.6, -0.13, 0.03), at * Vector3(e[0] * 1.5, -0.13 + e[1] * 0.45, 0.034), at * Vector3(e[0] * 1.1, -0.13 + e[1] * 1.0, 0.034), at * Vector3(e[0] * 1.35, -0.13 + e[1] * 1.5, 0.03)], [Vector2(0.012, 0.01), Vector2(e[2], 0.018), Vector2(e[2] * 0.55, 0.014), Vector2(0.004, 0.006)], al(BRASS, 0.8), 10, 0.0, at.basis.x)
	# under it: filters in two rows, a lamp between every other pair
	var y := HOOD_LOW + 0.03
	_under(FK.s(k, "x_lacquer"), -4.7, 4.7, -1.4, 1.4, y + 0.13, al(Color(0.1, 0.095, 0.09), 0.9), 0.2)
	for i in 4:   # the inside of its lip
		var c4 := [Vector3(-4.69, 0, -1.39), Vector3(4.69, 0, -1.39), Vector3(4.69, 0, 1.39), Vector3(-4.69, 0, 1.39)]
		var lip := []
		for e: Array in [[i, HOOD_LOW], [(i + 1) % 4, HOOD_LOW], [(i + 1) % 4, y + 0.13], [i, y + 0.13]]:
			var p: Vector3 = c4[e[0]] + Vector3(0, e[1], 0)
			lip.append([p, al(COPPER.darkened(0.4), 0.3), Vector2(p.x + p.z, p.y)])
		FK.grp(s)
		FK.quad(s, lip[0], lip[1], lip[2], lip[3], [Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT][i])
	for i in 8:
		for z: float in [-0.62, 0.62]:
			var c := Vector3(-3.95 + 1.13 * i, y + 0.07, z)
			var tl := Basis(Vector3.RIGHT, 0.2 * signf(z))
			F.board(s, c, Vector3(1.05, 0.03, 0.92), al(DARK_STEEL, 0.1), 0, 0.006, 0.0, tl)
			for j in 4:
				F.board(s, c + tl * Vector3(-0.39 + 0.26 * j, -0.022, 0), Vector3(0.1, 0.02, 0.8), al(DARK_STEEL.lightened(0.15), 0.3), 2, 0.004, 0.0, tl)
	for x: float in range_lamps():
		FK.into(FK.s(k, "w_lit"), Transform3D(Basis(Vector3.RIGHT, PI), Vector3(x, y + 0.08, 0)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.11, 0.0, Color(1.0, 0.74, 0.42, 1.0)], [0.105, 0.05], [0.07, 0.085], [0.0, 0.1]], 18))
		FK.into(s, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(x, y + 0.1, 0)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.17, 0.0, al(BRASS, 0.5)], [0.165, 0.03], [0.13, 0.042], [0.112, 0.03]], 20))
	# a rail inside the lip, pans on hooks along it
	for sz: float in [-1.0, 1.0]:
		FK.sweep(s, [Vector3(-4.3, HOOD_LOW - 0.03, sz * 1.1), Vector3(4.3, HOOD_LOW - 0.03, sz * 1.1)], [0.016, 0.016], al(BRASS, 0.7), 8)
		for i in 5:
			FK.sweep(s, [Vector3(-4.2 + 2.1 * i, HOOD_LOW - 0.03, sz * 1.1), Vector3(-4.2 + 2.1 * i, HOOD_LOW + 0.14, sz * 1.1)], [0.012, 0.012], al(BRASS, 0.6), 6)
		for i in 8:
			var x := -3.75 + 1.05 * i + 0.1 * sz
			var r: float = [0.15, 0.11, 0.17, 0.13, 0.1, 0.16, 0.12, 0.14, 0.11][(i + (3 if sz > 0.0 else 0)) % 9]
			_hung_pan(k, Vector3(x, HOOD_LOW - 0.045, sz * 1.1), r, 0.12 * ((i * 5 + 2) % 7 - 3))


static func range_lamps() -> Array:
	return [-3.4, -1.13, 1.13, 3.4]


static func _rivet(st: SurfaceTool, at: Vector3, out: Vector3, r: float) -> void:
	FK.into(st, Transform3D(F._aim(out), at), func(t: SurfaceTool) -> void: FK.turn(t, [[r, 0.0, al(BRASS, 0.7)], [r * 0.75, r * 0.6], [0.0, r * 0.8]], 6))


# A copper pan hung by its handle from a hook at `at`, turned about it.
static func _hung_pan(k: Dictionary, at: Vector3, r: float, turn_: float) -> void:
	var s := FK.s(k, "x_steel")
	var b := Basis(Vector3.UP, turn_)
	FK.sweep(FK.s(k, "x_iron"), [at + Vector3(0, 0.032, 0), at + b * Vector3(0.012, 0.012, 0.012), at + b * Vector3(0.0, -0.05, 0.006), at + b * Vector3(-0.014, -0.062, 0.0)], [0.005, 0.005, 0.005, 0.004], IRON, 6)
	var long := 0.17 + r * 0.7
	FK.sweep(FK.s(k, "x_iron"), [at + b * Vector3(0, -0.05, 0.004), at + b * Vector3(0, -0.05 - long * 0.6, 0.006), at + b * Vector3(0, -0.05 - long, 0.018)], [Vector2(0.012, 0.005), Vector2(0.01, 0.006), Vector2(0.015, 0.005)], al(IRON, 0.6), 8, 0.0, b.x)
	var c := at + b * Vector3(0, -0.05 - long - r, 0.0)
	FK.into(s, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), c), func(t: SurfaceTool) -> void:
		var deep := r * 0.5
		FK.turn(t, [[0.0, -deep * 0.3, al(COPPER, 0.6)], [r * 0.8, -deep * 0.3], [r * 0.9, -deep * 0.2], [r * 0.99, deep * 0.6], [r * 1.02, deep * 0.62, al(COPPER, 0.8), true], [r, deep * 0.66], [r * 0.97, deep * 0.6, al(STEEL, 0.3), true], [r * 0.87, -deep * 0.17], [r * 0.78, -deep * 0.25], [0.0, -deep * 0.25]], 18))


# ---------------------------------------------------------------- signs you read (the neon is in well_done_pieces.gd)

static var _lines := {}

# The triangles of a word in the font's own units, and their box.
static func _word(txt: String, font: String) -> Array:
	var key := font + txt
	if not _lines.has(key):
		var tm := TextMesh.new()
		tm.text = txt
		tm.depth = 0.0
		tm.font_size = 64
		tm.curve_step = 6.0
		tm.font = load("res://assets/fonts/" + font)
		var arr := tm.get_mesh_arrays()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var out := PackedVector2Array()
		var box := Rect2(v[order[0]].x, v[order[0]].y, 0.0, 0.0)
		for i in order:
			out.append(Vector2(v[i].x, v[i].y))
			box = box.expand(out[out.size() - 1])
		_lines[key] = [box, out]
	return _lines[key]


# A word flat on a face, its middle at `at` (xf's own plane), its capitals h high (or narrower, to fit `wide`).
static func word(st: SurfaceTool, txt: String, xf: Transform3D, at: Vector3, h: float, col: Color, wide := 0.0, font := "Inter-SemiBold.otf") -> void:
	var w: Array = _word(txt, font)
	var cap: Rect2 = _word("H", font)[0]
	var box: Rect2 = w[0]
	var k := h / cap.size.y
	if wide > 0.0:
		k = minf(k, wide / box.size.x)
	var pts: PackedVector2Array = w[1]
	FK.grp(st)
	var mid := Vector2(box.get_center().x, cap.get_center().y)
	for i in range(0, pts.size(), 3):
		var q := []
		for j in 3:
			var p := (pts[i + j] - mid) * k
			q.append([xf * (at + Vector3(p.x, p.y, 0)), col, p])
		FK.tri(st, q[0], q[1], q[2], xf.basis.z)


# Tonight's card, in chalk, on a slate in an oak frame. 1.3 x 1.9.
static func specials(k: Dictionary) -> void:
	var wd := FK.s(k, "x_stave")
	var xf := Transform3D(Basis(), Vector3(0, 0.95, 0.0))
	F.board(FK.s(k, "x_boards"), xf * Vector3(0, 0, 0.012), Vector3(1.24, 1.84, 0.022), al(TIMBER_DARK, 0.5), 1, 0.002, 0.0)
	F.mitred(wd, 1.3, 1.9, [[0.0, 0.0, 1.0], [0.0, 0.05, 0.4], [0.008, 0.058, 0.3], [0.05, 0.058, 1.0, true], [0.062, 0.05, 0.3], [0.066, 0.034, 0.5], [0.08, 0.03, 0.4, true], [0.086, 0.026, 0.4, true], [0.086, 0.004, 1.0, true], [0.0, 0.004, 1.0]], al(WALNUT, 1.0), xf)
	FK.grp(FK.s(k, "w_slate"))
	var q := []
	for p: Vector2 in [Vector2(-0.565, -0.865), Vector2(0.565, -0.865), Vector2(0.565, 0.865), Vector2(-0.565, 0.865)]:
		q.append([xf * Vector3(p.x, p.y, 0.026), Color(0.14, 0.15, 0.15), p])
	FK.quad(FK.s(k, "w_slate"), q[0], q[1], q[2], q[3], Vector3.BACK)
	var ch := FK.s(k, "x_lacquer")
	var white := Color(0.93, 0.92, 0.88)
	var red := Color(0.95, 0.45, 0.36)
	var gold := Color(0.96, 0.8, 0.42)
	var z := 0.0275
	word(ch, "Tonight", xf, Vector3(0, 0.68, z), 0.16, gold, 0.9, "NewRocker-Regular.ttf")
	var y := 0.46
	for e: Array in [["Soup of the damp", "4"], ["Burnt offerings", "9"], ["Ham on fire", "12"], ["Stew, Tuesday's", "6"], ["Cold shoulder", "8"], ["Just desserts", "6"]]:
		word(ch, e[0], xf, Vector3(-0.1, y, z), 0.062, white, 0.78)
		word(ch, e[1], xf, Vector3(0.46, y, z), 0.062, gold, 0.12)
		y -= 0.155
	F.board(ch, xf * Vector3(0, 0.555, z), Vector3(0.92, 0.008, 0.001), white, 0, 0.0002, 0.0)
	F.board(ch, xf * Vector3(0, -0.45, z), Vector3(0.92, 0.008, 0.001), white, 0, 0.0002, 0.0)
	word(ch, "All of it", xf, Vector3(0, -0.56, z), 0.07, red, 0.9)
	word(ch, "WELL DONE", xf, Vector3(0, -0.72, z), 0.12, red, 0.96)
	# a ledge with a stub of chalk and the rag
	F.board(wd, xf * Vector3(0, -0.93, 0.075), Vector3(1.0, 0.026, 0.09), al(WALNUT, 1.0), 0, 0.005, 0.01)
	FK.sweep(FK.s(k, "x_lacquer"), [xf * Vector3(0.2, -0.909, 0.08), xf * Vector3(0.27, -0.909, 0.092)], [0.008, 0.008], Color(0.93, 0.92, 0.9, 0.5), 8)


# An enamel plate: two lines on it, screwed to the wall. 1.4 x 0.55.
static func plate(k: Dictionary, look: int) -> void:
	var c: Array = [["WALK-IN", "Shut your mouth, not the door", Color(0.1, 0.24, 0.42), Color(0.92, 0.94, 0.95)], ["ORDER UP", "Hot plates. Cold stares.", Color(0.43, 0.07, 0.06), Color(0.96, 0.9, 0.76)]][look - 2]
	var en := FK.s(k, "x_enamel")
	var at := Vector3(0, 0.275, 0)
	F.board(en, at + Vector3(0, 0, 0.014), Vector3(1.4, 0.55, 0.028), al(c[2], 1.0), 0, 0.01, 0.0)
	F.mitred(en, 1.34, 0.49, [[0.0, 0.028, 1.0], [0.0025, 0.0305, 1.0], [0.0125, 0.0305, 1.0], [0.015, 0.028, 1.0]], al(c[3], 1.0), Transform3D(Basis(), at))
	var pl := FK.s(k, "x_lacquer")
	word(pl, c[0], Transform3D(Basis(), at), Vector3(0, 0.07, 0.0292), 0.17, al(c[3], 1.0), 1.14)
	word(pl, c[1], Transform3D(Basis(), at), Vector3(0, -0.145, 0.0292), 0.062, al(c[3], 1.0), 1.14, "Inter-Regular.otf")
	for p: Vector2 in [Vector2(-0.63, -0.21), Vector2(0.63, -0.21), Vector2(-0.63, 0.21), Vector2(0.63, 0.21)]:
		_rivet(FK.s(k, "x_steel"), at + Vector3(p.x, p.y, 0.028), Vector3.BACK, 0.014)


# ---------------------------------------------------------------- the stage

const STAGE := Vector3(6.0, 3.5, 3.4)
const STAGE_H := 0.42

# How far forward its edge is at x: straight sides, the front a shallow curve.
static func stage_front(x: float) -> float:
	return 1.2 + 0.5 * (1.0 - pow(x / 3.0, 2.0))


static func stage(k: Dictionary, look: int) -> void:
	var velvet: Color = [Color(0.62, 0.05, 0.08), Color(0.3, 0.1, 0.42)][look]
	var wd := FK.s(k, "x_stave")
	var g := FK.s(k, "x_gilt")
	var n := 18
	# the boards, front to back, the last cut to the curve
	var each := 6.0 / 30.0
	for i in 30:
		var x := -3.0 + each * (i + 0.5)
		var z1 := minf(stage_front(x - each * 0.5), stage_front(x + each * 0.5)) - 0.012
		F.board(wd, Vector3(x, STAGE_H - 0.02, (-1.7 + z1) * 0.5), Vector3(each - 0.004, 0.04, z1 + 1.7), al([Color(0.5, 0.29, 0.18), Color(0.44, 0.25, 0.155), Color(0.56, 0.34, 0.21), Color(0.47, 0.27, 0.165)][(i * 7) % 4], 1.0), 2, 0.003, 0.012, Basis(), fposmod(i * 0.37, 1.0))
	# its front: a paneled riser with a gilt line, and the nosing over it
	for e: Array in [[wd, [[0.0, 0.0, 1.0], [0.0, 0.05, 1.0], [-0.012, 0.06, 0.4, true], [-0.012, STAGE_H - 0.075, 1.0], [0.0, STAGE_H - 0.07, 0.4, true], [0.026, STAGE_H - 0.045, 0.4], [0.03, STAGE_H - 0.014, 0.4], [0.02, STAGE_H + 0.001, 0.5], [-0.03, STAGE_H + 0.002, 1.0]], WALNUT], [g, [[-0.013, 0.2, 0.1], [0.004, 0.206, 0.1], [0.006, 0.215, 0.05], [0.004, 0.224, 0.1], [-0.013, 0.23, 0.1]], GILT]]:
		var st: SurfaceTool = e[0]
		var prof: Array = e[1]
		var along := 0.0
		for i in prof.size() - 1:
			if i == 0 or prof[i].size() > 3:
				FK.grp(st, 0.3)
			var a: Array = prof[i]
			var b: Array = prof[i + 1]
			var next := along + Vector2(a[0], a[1]).distance_to(Vector2(b[0], b[1]))
			for j in n:
				var q := []
				for f: Array in [[a, j, along], [a, j + 1, along], [b, j + 1, next], [b, j, next]]:
					var x: float = -3.0 + 6.0 * float(f[1]) / n
					q.append([Vector3(x, f[0][1], stage_front(x) + f[0][0]), al(e[2], f[0][2]), Vector2(x, f[2])])
				FK.quad(st, q[0], q[1], q[2], q[3], Vector3(0.0, -(float(b[0]) - a[0]), float(b[1]) - a[1]))
			along = next
	for sg: float in [-1.0, 1.0]:
		F.board(wd, Vector3(sg * 2.985, STAGE_H * 0.5 - 0.02, -0.25), Vector3(0.03, STAGE_H - 0.04, 2.88), al(WALNUT, 1.0), 2, 0.003, 0.0)
	# footlights: a brass shell and a warm bulb behind each
	for x: float in footlights():
		var z := stage_front(x) - 0.14
		FK.into(FK.s(k, "x_steel"), Transform3D(Basis(Vector3.UP, 0.0), Vector3(x, STAGE_H, z + 0.045)), func(t: SurfaceTool) -> void:
			FK.sheet(t, 6, 10, func(i: int, j: int) -> Array:
				var a := lerpf(-1.25, 1.25, j / 10.0)
				var v := i / 6.0
				var r := 0.1 * (0.5 + 0.5 * sin(v * PI * 0.5)) * (1.0 + 0.05 * absf(cos(a * 7.0)))
				return [Vector3(sin(a) * r, v * 0.13, cos(a) * r * 0.6 - v * v * 0.05), al(BRASS, 0.6), Vector2(a * 0.1, v * 0.13)])
			FK.sheet(t, 6, 10, func(i: int, j: int) -> Array:
				var a := lerpf(-1.25, 1.25, j / 10.0)
				var v := i / 6.0
				var r := 0.096 * (0.5 + 0.5 * sin(v * PI * 0.5)) * (1.0 + 0.05 * absf(cos(a * 7.0)))
				return [Vector3(sin(a) * r, v * 0.13, cos(a) * r * 0.6 - v * v * 0.05 - 0.004), al(BRASS, 0.8), Vector2(a * 0.1, v * 0.13)], true)
			var rim := []   # (up one end, along the top, down the other: the shell's thickness)
			for i in 7:
				rim.append([i / 6.0, -1.25])
			for j in range(1, 11):
				rim.append([1.0, lerpf(-1.25, 1.25, j / 10.0)])
			for i in range(5, -1, -1):
				rim.append([i / 6.0, 1.25])
			for i in rim.size() - 1:
				var e := []
				for m: Array in [[rim[i], 0.1, 0.0], [rim[i + 1], 0.1, 0.0], [rim[i + 1], 0.096, 0.004], [rim[i], 0.096, 0.004]]:
					var v: float = m[0][0]
					var a: float = m[0][1]
					var r: float = float(m[1]) * (0.5 + 0.5 * sin(v * PI * 0.5)) * (1.0 + 0.05 * absf(cos(a * 7.0)))
					e.append([Vector3(sin(a) * r, v * 0.13, cos(a) * r * 0.6 - v * v * 0.05 - float(m[2])), al(BRASS, 0.8), Vector2(a * 0.1, v * 0.13)])
				FK.quad(t, e[0], e[1], e[2], e[3], Vector3.LEFT if i < 6 else Vector3.UP if i < 16 else Vector3.RIGHT))
		FK.into(FK.s(k, "w_lit"), Transform3D(Basis(), Vector3(x, STAGE_H + 0.055, z + 0.03)), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(0.034, 0.05, 0.034), Color(1.0, 0.72, 0.38, 1.0), 6, 10))
	# the frame over it: two gilt posts and a beam
	for sg: float in [-1.0, 1.0]:
		F.board(wd, Vector3(sg * 2.86, STAGE_H + 1.42, -1.2), Vector3(0.22, 2.84, 0.24), al(WALNUT, 1.0), 1, 0.01, 0.014)
		for e: Array in [[0.06, 0.3, 0.12], [0.16, 0.26, 0.05], [2.72, 0.27, 0.05], [2.79, 0.31, 0.07]]:
			F.board(g, Vector3(sg * 2.86, STAGE_H + float(e[0]), -1.2), Vector3(e[1], e[2], float(e[1]) + 0.02), al(GILT, 0.15), 0, 0.01, 0.0)
		F.board(g, Vector3(sg * 2.86, STAGE_H + 1.45, -1.078), Vector3(0.06, 2.4, 0.012), al(GILT, 0.1), 1, 0.005, 0.0)
	F.run(wd, [[0.0, 0.0, 1.0], [0.03, 0.0, 0.4], [0.03, 0.15, 1.0, true], [0.05, 0.17, 0.4], [0.075, 0.2, 0.5], [0.08, 0.23, 0.4, true], [-0.26, 0.24, 1.0], [-0.26, 0.0, 1.0, true], [0.0, 0.0, 1.0, true]], -3.0, 3.0, WALNUT, Transform3D(Basis(), Vector3(0, STAGE_H + 2.84, -1.09)))
	F.board(g, Vector3(0, STAGE_H + 2.92, -1.055), Vector3(5.6, 0.04, 0.016), al(GILT, 0.1), 0, 0.006, 0.0)
	# velvet: the back, a drape gathered at each side, a swagged valance
	var ve := FK.s(k, "w_velvet")
	_drape(ve, -2.76, 2.76, -1.6, 0.0, STAGE_H + 0.02, STAGE_H + 2.86, 34, 0.05, velvet.darkened(0.25), 0.0)
	for sg: float in [-1.0, 1.0]:
		_drape(ve, sg * 2.74, sg * 1.75, -1.24, 0.0, STAGE_H + 0.02, STAGE_H + 2.86, 9, 0.055, velvet, 0.42)
		# the cord that holds it, and its tassel
		FK.sweep(FK.s(k, "x_bullion"), [Vector3(sg * 2.74, STAGE_H + 1.18, -1.13), Vector3(sg * 2.6, STAGE_H + 1.1, -1.08), Vector3(sg * 2.42, STAGE_H + 1.08, -1.09), Vector3(sg * 2.36, STAGE_H + 1.12, -1.2)], [0.022, 0.024, 0.024, 0.02], Color(0.86, 0.62, 0.26), 8)
		FK.into(FK.s(k, "x_bullion"), Transform3D(Basis(), Vector3(sg * 2.58, STAGE_H + 0.78, -1.06)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0, 0.0, Color(0.8, 0.56, 0.22)], [0.045, 0.0], [0.034, 0.17], [0.03, 0.2], [0.04, 0.23], [0.03, 0.27], [0.01, 0.3], [0.0, 0.3]], 12))
	for i in 3:
		var x0 := -2.74 + 5.48 * i / 3.0
		_swag(ve, x0, x0 + 5.48 / 3.0, -1.09, STAGE_H + 2.83, 0.62, velvet)
	F.board(FK.s(k, "x_galloon"), Vector3(0, STAGE_H + 2.8, -1.075), Vector3(5.46, 0.05, 0.004), Color(0.86, 0.64, 0.28), 0, 0.001, 0.0)


static func footlights() -> Array:
	return [-2.2, -1.1, 0.0, 1.1, 2.2]


# A curtain between x0 and x1, from y1 down to y0, in `n` folds `deep` deep. tied: how far its middle is drawn over to x0.
static func _drape(st: SurfaceTool, x0: float, x1: float, z: float, seed: float, y0: float, y1: float, n: int, deep: float, col: Color, tied: float) -> void:
	var rows := 14 if tied > 0.0 else 3
	var cols := n * 6
	FK.sheet(st, rows, cols, func(i: int, j: int) -> Array:
		var v := float(i) / rows          # 0 the top
		var f := float(j) / cols
		var pull := 0.0
		if tied > 0.0:
			pull = tied * exp(-pow((v - 0.6) / 0.24, 2.0))
		var x := lerpf(x0, x1, f * (1.0 - pull * 1.3))
		var a := f * n * TAU
		var fold := (sin(a + 0.5 * sin(a * 0.5 + 1.0)) * 0.5 + 0.18 * sin(a * 2.0 + v * 2.0)) * deep * (0.75 + 0.5 * v)
		var y := lerpf(y1, y0, v)
		return [Vector3(x, y, z + fold + pull * 0.12), al(col, 1.0), Vector2(f * absf(x1 - x0) * 1.6, y)], x1 < x0, seed)


# A swag of the valance: cloth hung in a curve from two points.
static func _swag(st: SurfaceTool, x0: float, x1: float, z: float, y: float, drop: float, col: Color) -> void:
	FK.sheet(st, 14, 18, func(i: int, j: int) -> Array:
		var v := i / 14.0
		var f := j / 18.0
		var sag := 1.0 - pow(absf(f * 2.0 - 1.0), 2.2)
		var hang := v * (0.16 + (drop - 0.16) * sag)
		var fold := sin(v * PI * 5.0) * 0.028 * sag + 0.05 * v * sag
		return [Vector3(lerpf(x0, x1, f), y - hang, z + 0.03 + fold), al(col, 1.0), Vector2(f, v * drop)], false, 0.4)
