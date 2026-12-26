# The rooms of museum_pieces.gd (read its header): walls for seven kinds of room, the doorways, staff hatches and vents in them,
# ceilings, the dome of the great hall, columns. museum_stair.gd builds with the small parts at the end of this file.
#
# A wall is made at the size it is asked for: its bays, panels, stripes and stones keep theirs, there are only more of them, and what
# repeats is fitted so that two lengths side by side meet without a jump. Everything on it stands less than 6 cm proud.
# A room's ceiling hides the top of its walls (the map stands them HIDDEN higher than the room): cornices sit under that line. A wall
# lower than LOW has no ceiling on it (a panel standing free, a room set), and its cornice is its very top.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const W = preload("res://scripts/well_done_shapes.gd")
const MS = preload("res://scripts/museum_room_shaders.gd")

const ROOMS := ["Great hall: cream, blue and gold", "Paintings: green damask", "Modern art: white", "Arms: stone and oak", "Lost worlds: painted rock", "Everyday life and shop: striped paper", "Storeroom: limewashed brick"]
const CEILINGS := ["Great hall: plaster coffers", "Skylight panels", "Dark, with spotlights on rails"]
const COLUMNS := ["Under a balcony (4 m)", "Tall (8 m)"]
const HT := 0.075                       # half a wall facing's thickness
const DOOR_H := 2.5                     # how high a doorway is, if its wall lets it
const ARCH_H := 3.4                     # ...and one as wide as a hall
const DOOR_SIDE := 0.6                  # the wall left each side of it
const HATCH := Vector2(1.1, 1.4)        # both teams: an angel is 0.70 m wide, 1.05 crouched (1.31 at 1.25 x size)
const VENT := Vector2(0.55, 0.85)       # demons only: 0.46 m wide, 0.70 crouched
const DOME := Vector3(24.0, 5.2, 24.0)  # the dome with the square ceiling round it: its underside at 0
const DOME_R := 8.0                     # its round opening

const HIDDEN := [0.4, 0.22, 0.22, 0.35, 0.35, 0.35, 0.4]   # how much of a room's walls its ceiling hides: ceiling_up() + 0.1
const LOW := 3.6
const TWO := 6.2                        # a hall seen higher than this has two orders of pilasters, one over the other
const BELT := [3.64, 4.1]               # ...and between them a belt, where a balcony's floor (3.7 to 4.0) meets the wall
const PIL := 0.48                       # a pilaster's width
const PIL_END := 0.28                   # ...and that of the half one at each end of a wall: with its neighbor's, or a corner's, a whole one
const PROUD := 0.055                    # how far it stands out
const POST := Vector2(0.2, 0.09)        # an oak post in the arms' room
const BORDER := 0.42                    # the plain edge of a coffered ceiling: the wall's cornice sits under it
const BRASS_FRAME := 0.08
const STEEL_FRAME := 0.055

const CREAM := Color(0.83, 0.75, 0.61, 0.5)
const FIELD := Color(0.9, 0.83, 0.7, 0.5)
const WHITE := Color(0.93, 0.93, 0.915, 1.0)
const SAGE := Color(0.72, 0.74, 0.63, 0.5)
const BLUE := Color(0.075, 0.15, 0.36, 1.0)
const STONE := Color(0.55, 0.5, 0.45, 0.15)       # the skirting in the hall
const PALE := Color(0.87, 0.82, 0.74, 0.0)        # marble
const GILT := Color(0.93, 0.7, 0.32, 0.15)
const BRASS := Color(0.93, 0.74, 0.33, 0.2)
const CRIMSON := Color(0.52, 0.055, 0.075, 1.0)
const WALNUT := Color(0.33, 0.175, 0.11, 1.0)
const WALNUT_DARK := Color(0.245, 0.125, 0.08, 1.0)
const GREEN := Color(0.06, 0.2, 0.135, 1.0)
const ASHLAR := Color(0.56, 0.525, 0.475, 1.0)
const OAK := Color(0.63, 0.455, 0.27, 1.0)
const OAK_DARK := Color(0.49, 0.345, 0.2, 1.0)
const IRON := Color(0.14, 0.14, 0.145, 0.45)
const TEAL := Color(0.075, 0.215, 0.24, 0.5)
const SAND := Color(0.6, 0.46, 0.3, 1.0)
const CORAL := Color(0.8, 0.43, 0.33, 1.0)
const DADO := Color(0.9, 0.87, 0.8, 1.0)
const DOOR_BLUE := Color(0.09, 0.19, 0.42, 1.0)
const DARK := Color(0.1, 0.1, 0.115, 1.0)
const DUSK := Color(0.72, 0.82, 1.0, 0.62)


static func owns(b: String) -> bool:
	return MS.owns(b)


static func material(b: String) -> Material:
	return MS.material(b)


static func materials() -> Array:
	return MS.materials()


static func dress(mi: MeshInstance3D, b: String) -> void:
	MS.dress(mi, b)


# The hole in a wall w x h: what = "wall" (none), "opening", "hatch", "vent". x from its middle, y from the floor.
static func hole(w: float, h: float, what: String) -> Rect2:
	match what:
		"hatch": return Rect2(-HATCH.x * 0.5, 0.0, HATCH.x, HATCH.y)
		"vent": return Rect2(-VENT.x * 0.5, 0.0, VENT.x, VENT.y)
		"opening":
			var o := maxf(w - DOOR_SIDE * 2.0, 1.2)
			return Rect2(-o * 0.5, 0.0, o, minf(clampf(o * 0.7, DOOR_H, ARCH_H), h - 0.3))
	return Rect2()


# ---------------------------------------------------------------- where things go on a wall

# How high a wall h high is seen: a ceiling covers the rest.
static func seen_to(h: float, room: int) -> float:
	return h if h < LOW else h - float(HIDDEN[room])


static func _cornice(t: float, room: int) -> float:
	match room:
		0: return 0.42 if t > 4.0 else (0.24 if t >= 3.0 else 0.14)
		1: return 0.22 if t >= 3.0 else 0.13
		3: return 0.26 if t >= 3.0 else 0.14
		5: return 0.2 if t >= 3.0 else 0.13
		6: return 0.16
	return 0.15


# How wide the surround of a doorway may be.
static func _around(w: float, t: float, room: int, o: Rect2) -> float:
	return clampf(minf(t - _cornice(t, room) - o.end.y - 0.005, (w - o.size.x) * 0.5 - 0.01), 0.03, [0.19, 0.18, 0.024, 0.34, 0.15, 0.15, 0.2][room])


# How high the piece over a doorway is (0: no room for one, or not in this room).
static func _crown(w: float, t: float, room: int, o: Rect2) -> float:
	if room > 1:
		return 0.0
	var top: float = BELT[0] - 0.06 if room == 0 and t > TWO else t - _cornice(t, room) - 0.1
	var free: float = top - o.end.y - _around(w, t, room, o)
	return (0.46 if free > 0.5 else 0.0) if room == 0 else (0.22 if free > 0.3 else 0.0)


# What an opening takes of the wall with everything round it: no moulding, panel or post runs through it.
static func _busy(w: float, h: float, room: int, what: String) -> Rect2:
	var o := hole(w, h, what)
	match what:
		"opening":
			var t := seen_to(h, room)
			var a := _around(w, t, room, o)
			var side := minf(0.37, (w - o.size.x) * 0.5 - 0.02) if room == 3 else a   # (a doorway's stones)
			return Rect2(o.position.x - side, 0.0, o.size.x + side * 2.0, o.size.y + a + _crown(w, t, room, o))
		"hatch":
			var half := HATCH.x * 0.5 + BRASS_FRAME + _leaf(w) + 0.012
			return Rect2(-half, 0.0, half * 2.0, HATCH.y + BRASS_FRAME + 0.24)
		"vent":
			var half := VENT.x * 0.5 + STEEL_FRAME + 0.014
			return Rect2(-half, 0.0, half * 2.0, VENT.y * 2.0 + STEEL_FRAME * 2.0 + 0.06)
	return Rect2()


# A staff hatch's flap, folded back beside it: half as wide as the hatch, or what the wall has.
static func _leaf(w: float) -> float:
	return clampf(w * 0.5 - HATCH.x * 0.5 - BRASS_FRAME - 0.012, 0.0, HATCH.x * 0.5 - 0.005)


# The lines between a wall's bays, its two ends among them: a bay is 3 m or so, and one with an opening in it goes round that.
static func _bays(w: float, busy: Rect2) -> Array:
	var out := [-w * 0.5]
	if busy.size == Vector2.ZERO:
		var n := maxi(roundi(w / 3.0), 1)
		for i in n:
			out.append(-w * 0.5 + w * (i + 1.0) / n)
		return out
	var mid := minf(maxf(busy.size.x + 0.9, 3.0), w)
	var side := (w - mid) * 0.5
	if side < 1.4:
		return [-w * 0.5, w * 0.5]
	var m := maxi(roundi(side / 3.0), 1)
	for i in m:
		out.append(-w * 0.5 + side * (i + 1.0) / m)
	for i in m + 1:
		out.append(mid * 0.5 + side * float(i) / m)
	return out


# Do the hall's walls have a half pilaster at each end here?
static func _ends(w: float, busy: Rect2) -> bool:
	return w >= 0.9 and busy.size.x * 0.5 < w * 0.5 - PIL_END - 0.02


# The hall's pilasters: [[from, to, is its left side open to the wall, its right side], ...]
static func _pilasters(w: float, busy: Rect2) -> Array:
	var out := []
	var at := _bays(w, busy)
	if _ends(w, busy):
		out.append([-w * 0.5, -w * 0.5 + PIL_END, false, true])
		out.append([w * 0.5 - PIL_END, w * 0.5, true, false])
	for i in range(1, at.size() - 1):
		out.append([at[i] - PIL * 0.5, at[i] + PIL * 0.5, true, true])
	return out


static func wall_solids(w: float, h: float, room: int, what: String) -> Array:
	var out := []
	for r: Rect2 in _less(Rect2(-w * 0.5, 0.0, w, h), hole(w, h, what)):
		out.append(_solid(r.position.x, r.end.x, r.position.y, r.end.y, -HT, HT))
	var busy := _busy(w, h, room, what)
	var t := seen_to(h, room)
	if room == 0:
		for low: bool in ([true, false] if t > TWO else [true]):
			for p: Array in _pilasters(w, busy if low else Rect2()):
				out.append(_solid(p[0], p[1], 0.0 if low else float(BELT[1]), float(BELT[0]) if low and t > TWO else t, HT, HT + PROUD))
	elif room == 3:
		var at := _bays(w, busy)
		for i in range(1, at.size() - 1):
			out.append(_solid(at[i] - POST.x * 0.5, at[i] + POST.x * 0.5, 0.0, t, HT, HT + POST.y))
	return out


# ---------------------------------------------------------------- walls

static func wall(k: Dictionary, w: float, h: float, room: int, what: String) -> void:
	var o := hole(w, h, what)
	var t := seen_to(h, room)
	var busy := _busy(w, h, room, what)
	_shell(k, w, h, room, o)
	match room:
		0: _hall(k, w, h, t, o, busy)
		1: _paintings(k, w, h, t, o, busy)
		2: _modern(k, w, h, t, o, busy)
		3: _arms(k, w, h, t, o, busy)
		4: _lost(k, w, h, t, o, busy)
		5: _home(k, w, h, t, o, busy)
		_: W._store(k, w, h, o, busy)
	match what:
		"opening": _surround(k, w, t, room, o)
		"hatch": _hatch(k, w)
		"vent": _vent(k)


# Behind, on top and at the ends.
static func _shell(k: Dictionary, w: float, h: float, room: int, o: Rect2) -> void:
	var c: Color = [CREAM, WALNUT, WHITE, ASHLAR.darkened(0.1), TEAL, DADO, Color(0.66, 0.61, 0.53, 0.5)][room]
	var back := FK.s(k, "mr_back")
	for r: Rect2 in _less(Rect2(-w * 0.5, 0.0, w, h), o):
		_flat(back, [Vector3(r.position.x, r.position.y, -HT), Vector3(r.end.x, r.position.y, -HT), Vector3(r.end.x, r.end.y, -HT), Vector3(r.position.x, r.end.y, -HT)], CREAM, Vector3.FORWARD)
	var st := FK.s(k, "mr_plaster")
	var gap := GAP if room == 2 else Vector2.ZERO   # (the shadow gap at a white wall's foot shows at its ends)
	for sg: float in [-1.0, 1.0]:
		var x := sg * w * 0.5
		_flat(st, [Vector3(x, gap.x, -HT), Vector3(x, gap.x, HT), Vector3(x, h, HT), Vector3(x, h, -HT)], W.al(c, 0.5), Vector3(sg, 0, 0))
		if gap.x > 0.0:
			_flat(st, [Vector3(x, 0.0, -HT), Vector3(x, 0.0, HT - gap.y), Vector3(x, gap.x, HT - gap.y), Vector3(x, gap.x, -HT)], W.al(c, 0.5), Vector3(sg, 0, 0))
	_flat(st, [Vector3(-w * 0.5, h, -HT), Vector3(w * 0.5, h, -HT), Vector3(w * 0.5, h, HT), Vector3(-w * 0.5, h, HT)], W.al(c, 0.5), Vector3.UP)


# --- the great hall

# Cream plaster, blue pilasters with gilt feet and heads, a tall panel in every bay. A high one has two orders: over the belt a raised
# panel with an arched niche in it, and crimson swags from head to head.
static func _hall(k: Dictionary, w: float, h: float, t: float, o: Rect2, busy: Rect2) -> void:
	var g := FK.s(k, "mr_gilt")
	var lu := FK.s(k, "mr_lustro")
	var pl := FK.s(k, "mr_plaster")
	_face(pl, Rect2(-w * 0.5, 0.0, w, h), o, HT, CREAM)
	var ch := _cornice(t, 0)
	var sk := 0.28 if t > 3.4 else 0.2
	_mould(lu, w - (0.012 if _ends(w, busy) else 0.0), 0.0, [[0.04, 0.0], [0.04, sk * 0.72], [0.032, sk * 0.77, true], [0.028, sk * 0.86], [0.011, sk * 0.97], [0.0, sk]], STONE, busy)
	var two := t > TWO
	_order(k, w, sk, BELT[0] if two else t - ch, busy, true, not two and t > 5.0)
	if two:
		var b0: float = BELT[0]
		_mould(g, w, b0, [[0.0, 0.0], [0.05, 0.0], [0.064, 0.018], [0.064, 0.04], [0.05, 0.056], [0.012, 0.066, true], [0.0, 0.066]], GILT)
		_mould(lu, w, b0, [[0.0, 0.064], [0.012, 0.064], [0.012, 0.35], [0.0, 0.35]], BLUE)
		_mould(lu, w, b0, [[0.0, 0.35], [0.028, 0.35], [0.028, 0.43], [0.02, 0.45, true], [0.0, 0.46]], STONE)
		_order(k, w, BELT[1], t - ch, Rect2(), false, t - ch - float(BELT[1]) > 2.4)
	var up := 0.01 if h > t else 0.0   # (a little way into the ceiling)
	if ch > 0.4:
		_mould(lu, w, t - ch, [[0.0, 0.0], [0.014, 0.0], [0.014, 0.16], [0.0, 0.16]], BLUE)
		_mould(g, w, t - ch, [[0.0, -0.022], [0.02, -0.02], [0.032, -0.008], [0.032, 0.006], [0.02, 0.018], [0.0, 0.02]], GILT)
		_mould(pl, w, t - 0.27, [[0.0, 0.0], [0.03, 0.0], [0.036, 0.024], [0.054, 0.052], [0.078, 0.07], [0.078, 0.088, true], [0.132, 0.1, true], [0.132, 0.166, true], [0.146, 0.176], [0.164, 0.212], [0.17, 0.25, true], [0.17, 0.27 + up, true], [0.0, 0.27 + up, true]], CREAM.lightened(0.12))
		_mould(g, w, t - 0.19, [[0.07, -0.01], [0.086, -0.008], [0.092, 0.0], [0.086, 0.008], [0.07, 0.01]], GILT)
	else:
		var s := ch / 0.24
		_mould(pl, w, t - ch, [[0.0, 0.03 * s], [0.026, 0.03 * s], [0.034, 0.075 * s], [0.06, 0.12 * s, true], [0.1, 0.135 * s, true], [0.1, 0.2 * s, true], [0.115, 0.21 * s], [0.12, ch + up, true], [0.0, ch + up, true]], CREAM.lightened(0.12))
		_mould(g, w, t - ch, [[0.0, 0.0], [0.018, 0.002], [0.026, 0.012], [0.026, 0.02], [0.018, 0.03], [0.0, 0.031]], GILT)


# One order from y0 to y1: pilasters, and what is between them.
static func _order(k: Dictionary, w: float, y0: float, y1: float, busy: Rect2, low: bool, swags: bool) -> void:
	if y1 - y0 < 1.0:
		return
	for p: Array in _pilasters(w, busy):
		_pilaster(k, p[0], p[1], p[2], p[3], y0, y1, low)
	var g := FK.s(k, "mr_gilt")
	var pl := FK.s(k, "mr_plaster")
	var at := _bays(w, busy)
	var end := PIL_END if _ends(w, busy) else 0.0
	for i in at.size() - 1:
		var x0: float = at[i] + (end if i == 0 else PIL * 0.5)
		var x1: float = at[i + 1] - (end if i == at.size() - 2 else PIL * 0.5)
		if swags and x1 - x0 > 0.9:
			var n := maxi(roundi((x1 - x0) / 2.7), 1)
			for j in n:
				_swag(k, lerpf(x0, x1, float(j) / n) + 0.05, lerpf(x0, x1, (j + 1.0) / n) - 0.05, y1 - 0.12, minf(0.62, (y1 - y0) * 0.22))
		x0 += 0.15
		x1 -= 0.15
		var a := y0 + 0.2
		var b := y1 - 0.42
		if busy.size.x > 0.0 and x0 < busy.end.x and x1 > busy.position.x:
			a = maxf(a, busy.end.y + 0.16)
		if x1 - x0 < 0.4 or b - a < 0.45:
			continue
		var mid := Vector3((x0 + x1) * 0.5, (a + b) * 0.5, HT)
		if low:   # flat: paintings hang here
			F.mitred(g, x1 - x0, b - a, [[0.0, 0.0, 0.15], [0.006, 0.012, 0.1], [0.02, 0.016, 0.1], [0.032, 0.006, 0.15]], GILT, Transform3D(Basis(), mid))
			_flat(pl, _box4(x0 + 0.032, x1 - 0.032, a + 0.032, b - 0.032, HT + 0.006), FIELD, Vector3.BACK)
			continue
		F.mitred(pl, x1 - x0, b - a, [[0.0, 0.0, 0.5], [0.004, 0.02, 0.5], [0.02, 0.03, 0.5], [0.032, 0.03, 0.5, true]], CREAM.lightened(0.1), Transform3D(Basis(), mid))
		F.mitred(g, x1 - x0 - 0.044, b - a - 0.044, [[0.0, 0.03, 0.15], [0.004, 0.038, 0.1], [0.014, 0.038, 0.1], [0.018, 0.03, 0.15]], GILT, Transform3D(Basis(), mid))
		var r := Rect2(x0 + 0.032, a + 0.032, x1 - x0 - 0.064, b - a - 0.064)
		var half := minf(0.46, r.size.x * 0.26)
		if r.size.y < 1.5 or half < 0.2:
			_flat(pl, _box4(r.position.x, r.end.x, r.position.y, r.end.y, HT + 0.03), FIELD, Vector3.BACK)
		else:
			_niche(k, r, mid.x, half, r.position.y + 0.2, r.end.y - 0.18 - half)


# The raised field r of a panel with a niche in it: `half` wide each side of cx, its sill at y0, its arch springing at ys.
static func _niche(k: Dictionary, r: Rect2, cx: float, half: float, y0: float, ys: float) -> void:
	var pl := FK.s(k, "mr_plaster")
	var z := HT + 0.03
	var n := 16
	var arc := []
	for i in n + 1:
		arc.append(Vector2(cx - cos(PI * i / n) * half, ys + sin(PI * i / n) * half))
	arc[0] = Vector2(cx - half, ys)
	arc[n] = Vector2(cx + half, ys)
	_flat(pl, _box4(r.position.x, cx - half, r.position.y, r.end.y, z), FIELD, Vector3.BACK)
	_flat(pl, _box4(cx + half, r.end.x, r.position.y, r.end.y, z), FIELD, Vector3.BACK)
	_flat(pl, _box4(cx - half, cx + half, r.position.y, y0, z), FIELD, Vector3.BACK)
	for i in n:
		_flat(pl, [Vector3(arc[i].x, arc[i].y, z), Vector3(arc[i + 1].x, arc[i + 1].y, z), Vector3(arc[i + 1].x, r.end.y, z), Vector3(arc[i].x, r.end.y, z)], FIELD, Vector3.BACK)
	var path := [Vector2(cx - half, y0)] + arc + [Vector2(cx + half, y0)]
	var mid := Vector2(cx, (y0 + ys) * 0.5)
	var lu := FK.s(k, "mr_lustro")
	var deep := HT + 0.005
	FK.grp(pl, 0.3)
	for i in path.size():
		var a: Vector2 = path[i]
		var b: Vector2 = path[(i + 1) % path.size()]
		if i == path.size() - 1 or i == 0 or i == path.size() - 2:
			FK.grp(pl, 0.3)
		var into := Vector2(b.y - a.y, a.x - b.x)
		var q := []
		for e: Array in [[a, z], [b, z], [b, deep], [a, deep]]:
			q.append([Vector3(e[0].x, e[0].y, e[1]), W.al(CREAM.darkened(0.25), 0.5), Vector2(e[0].x + e[0].y, e[1])])
		FK.quad(pl, q[0], q[1], q[2], q[3], Vector3(into.x, into.y, 0.0))
	FK.grp(lu, 0.6)   # its ground: blue, darker up under the arch, where a niche has its shadow
	for i in path.size():
		var q := []
		for p: Vector2 in [mid, path[i], path[(i + 1) % path.size()]]:
			var dim := 1.0 - 0.5 * smoothstep(ys - half, ys + half, p.y) - (0.0 if p == mid else 0.1)
			q.append([Vector3(p.x, p.y, deep), Color(BLUE.r * dim, BLUE.g * dim, BLUE.b * dim, 1.0), p])
		FK.tri(lu, q[0], q[1], q[2], Vector3.BACK)
	# the gilt round it, mitred at the sill
	var g := FK.s(k, "mr_gilt")
	var prof := [[-0.003, -0.012], [0.0, 0.012], [0.012, 0.02], [0.034, 0.018], [0.046, 0.0]]
	for j in prof.size() - 1:
		if j < 2:
			FK.grp(g, 0.4)
		for i in path.size():
			if i == path.size() - 1 or i == 0 or i == path.size() - 2:
				FK.grp(g, 0.4)
			var q := []
			for e: Array in [[i, j], [(i + 1) % path.size(), j], [(i + 1) % path.size(), j + 1], [i, j + 1]]:
				var p := _off(path, e[0], cx, ys, prof[e[1]][0])
				q.append([Vector3(p.x, p.y, z + prof[e[1]][1]), GILT, p])
			var a: Vector2 = path[i]
			var b: Vector2 = path[(i + 1) % path.size()]
			var out := Vector2(a.y - b.y, b.x - a.x).normalized()
			var d := Vector2(prof[j + 1][0] - prof[j][0], prof[j + 1][1] - prof[j][1])
			FK.quad(g, q[0], q[1], q[2], q[3], Vector3(-out.x * d.y, -out.y * d.y, d.x))


# A corner of a niche's outline, moved out by n.
static func _off(path: Array, i: int, cx: float, ys: float, n: float) -> Vector2:
	var p: Vector2 = path[i]
	if i == 0:
		return p + Vector2(-n, -n)
	if i == path.size() - 1:
		return p + Vector2(n, -n)
	var d := (p - Vector2(cx, ys)).normalized()
	return p + d * n


# A flat pilaster on a wall. l, r: is that side one to be seen (a wall's end is not: its other half is the neighbor's).
static func _pilaster(k: Dictionary, x0: float, x1: float, l: bool, r: bool, y0: float, y1: float, low: bool) -> void:
	var lu := FK.s(k, "mr_lustro")
	var g := FK.s(k, "mr_gilt")
	var d := PROUD
	if low:
		_break(lu, x0, x1, l, r, d, 0.0, [[d + 0.016, 0.0], [d + 0.016, y0 - 0.012], [d + 0.006, y0 + 0.004, true], [0.0, y0 + 0.004, true]], STONE)
	var foot := 0.138
	var head := 0.3
	var a := y0 + foot - 0.01
	var b := y1 - head + 0.01
	var sd := fposmod(x0 * 0.37 + y0 * 0.21, 0.9)
	_flat(lu, _box4(x0, x1, a, b, HT + d), BLUE, Vector3.BACK, sd)
	for sg: float in [-1.0, 1.0]:
		var x := x0 if sg < 0.0 else x1
		var open := l if sg < 0.0 else r
		var lo := a if open else y0 + foot   # (at a wall's end the gilt has a flat end in the same plane)
		var hi := b if open else y1 - head
		_flat(lu, [Vector3(x, lo, HT), Vector3(x, lo, HT + d), Vector3(x, hi, HT + d), Vector3(x, hi, HT)], BLUE, Vector3(sg, 0, 0), sd)
	if x1 - x0 > 0.4 and b - a > 0.5:
		F.mitred(g, x1 - x0 - 0.13, b - a - 0.13, [[0.0, 0.0, 0.15], [0.004, 0.006, 0.1], [0.012, 0.006, 0.1], [0.016, 0.0, 0.15]], GILT, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, (a + b) * 0.5, HT + d)))
	elif l != r and b - a > 0.5:   # (half of one: the line goes on over the joint)
		var sg := 1.0 if l else -1.0
		var x := (x0 if l else x1) + sg * 0.065
		var end := x1 if l else x0
		_bar(g, Vector3(x + sg * 0.008, (a + b) * 0.5, HT + d), Vector3.BACK, Vector3.RIGHT, Vector3(0.016, b - a - 0.13, 0.012), GILT)
		for y: float in [a + 0.073, b - 0.073]:
			_bar(g, Vector3((x + sg * 0.016 + end) * 0.5, y, HT + d), Vector3.BACK, Vector3.UP, Vector3(0.016, absf(end - x) - 0.016, 0.0118), GILT)
	_break(g, x0, x1, l, r, d, y0, [[d, 0.0], [d + 0.026, 0.0], [d + 0.026, 0.055], [d + 0.018, 0.063, true], [d + 0.027, 0.08], [d + 0.018, 0.098], [d + 0.006, 0.106, true], [d + 0.006, 0.13], [d, 0.138]], GILT)
	_break(g, x0, x1, l, r, d, y1 - head, [[d, 0.0], [d + 0.014, 0.006], [d + 0.014, 0.024], [d + 0.003, 0.03, true], [d + 0.006, 0.11], [d + 0.018, 0.17], [d + 0.042, 0.215], [d + 0.052, 0.226, true], [d + 0.052, 0.28, true], [d + 0.044, 0.3, true], [d, 0.3, true]], GILT)
	var n := 3 if x1 - x0 > 0.4 else 2
	for i in n:   # leaves up the bell
		_leaf_up(g, Vector3(lerpf(x0, x1, (i + 0.5) / n), y1 - head + 0.028, HT + d + 0.002), (x1 - x0) / n * 0.94, 0.19, 0.042, W.al(GILT, 0.05))


# A leaf standing against a gilt bell, its tip curling out by `curl`: 14 triangles.
static func _leaf_up(st: SurfaceTool, at: Vector3, wide: float, high: float, curl: float, col: Color, turned := Basis()) -> void:
	FK.sheet(st, 4, 2, func(i: int, j: int) -> Array:
		var v := i / 4.0
		var half: float = wide * 0.5 * [0.62, 0.98, 0.9, 0.62, 0.0][i]
		var x := (j - 1.0) * half
		var z := curl * v * v * v + (0.013 * (1.0 - 0.4 * v) if j == 1 else -0.008)
		return [at + turned * Vector3(x, v * high, z), col, Vector2(x, v * high)], false, 0.5)


# A crimson swag hung from (x0, y) to (x1, y), its fold lines running with it, a gold fringe, a gilt boss and a tail at each end.
static func _swag(k: Dictionary, x0: float, x1: float, y: float, drop: float) -> void:
	var st := FK.s(k, "w_velvet")
	var fr := FK.s(k, "mr_fringe")
	var g := FK.s(k, "mr_gilt")
	var rows := 10
	var cols := 14
	var z := HT + 0.05
	var at := func(i: int, j: int) -> Vector3:
		var v := float(i) / rows
		var f := float(j) / cols
		var sag := 1.0 - pow(absf(f * 2.0 - 1.0), 2.1)
		var hang := lerpf(0.13 * sag, 0.07 + (drop - 0.07) * sag, pow(v, 0.85))
		var fold: float = [0.0, 1.0, 0.0, -1.0][i % 4]
		return Vector3(lerpf(x0, x1, f), y - hang, z + 0.012 + 0.05 * sag * sqrt(v) + 0.021 * fold * (0.35 + 0.65 * sag))
	var deep := W.al(CRIMSON, 1.0)
	FK.sheet(st, rows, cols, func(i: int, j: int) -> Array:
		var p: Vector3 = at.call(i, j)
		var dim: float = [0.92, 1.08, 0.92, 0.7][i % 4]
		return [p, Color(deep.r * dim, deep.g * dim, deep.b * dim, 1.0), Vector2(p.x, float(i) / rows * drop * 1.3)], true, 0.4)
	FK.sheet(fr, 1, cols, func(i: int, j: int) -> Array:
		var p: Vector3 = at.call(rows, j)
		return [p + Vector3(0, 0.008 - 0.09 * i, 0.003 + 0.004 * i), GILT, Vector2(p.x * 1.08, i)], true, 0.4)
	for sg: float in [-1.0, 1.0]:
		var x := (x0 if sg < 0.0 else x1) - sg * 0.02
		var long := drop * 1.15
		var tail := func(v: float, j: int) -> Vector3:   # three folds, longer on the outside
			var f := j / 6.0
			var low := long * (1.0 - 0.42 * f)
			return Vector3(x - sg * (0.005 + 0.17 * f * (0.45 + 0.55 * v)), y + 0.01 - low * v, z + 0.03 + (0.028 if j % 2 == 1 else 0.0) * (0.3 + 0.7 * v))
		FK.sheet(st, 2, 6, func(i: int, j: int) -> Array:
			var p: Vector3 = tail.call(i / 2.0, j)
			var dim := 1.1 if j % 2 == 1 else 0.72
			return [p, Color(deep.r * dim, deep.g * dim, deep.b * dim, 1.0), Vector2(p.x, p.y)], sg < 0.0, 0.7)
		FK.sheet(fr, 1, 6, func(i: int, j: int) -> Array:
			var p: Vector3 = tail.call(1.0, j)
			return [p + Vector3(0, 0.006 - 0.075 * i, 0.002), GILT, Vector2(j * 0.045, i)], sg < 0.0, 0.7)
		FK.into(g, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x - sg * 0.06, y - 0.01, HT)), func(s: SurfaceTool) -> void:
			FK.turn(s, [[0.05, 0.0, GILT], [0.05, 0.105], [0.058, 0.116], [0.042, 0.132], [0.02, 0.136, GILT, true], [0.0, 0.152]], 12))


# --- the paintings

# Green damask between a walnut dado and a brass rail to hang from, pale plaster over it.
static func _paintings(k: Dictionary, w: float, h: float, t: float, o: Rect2, busy: Rect2) -> void:
	var wd := FK.s(k, "mr_wood")
	var br := FK.s(k, "mr_brass")
	var pl := FK.s(k, "mr_plaster")
	var dado := minf(0.9, t * 0.4)
	var ch := _cornice(t, 1)
	var rail := t - (0.78 if t > 4.0 else ch + 0.16)
	var up := 0.01 if h > t else 0.0
	_face(wd, Rect2(-w * 0.5, 0.0, w, dado), o, HT, WALNUT_DARK)
	var n := maxi(roundi(w / 0.6), 1)
	_face(FK.s(k, "mr_damask"), Rect2(-w * 0.5, dado, w, rail - dado), o, HT, GREEN, Vector2(n * 0.6 / w, 1.0), Vector2(w * 0.5, 0.0))
	_face(pl, Rect2(-w * 0.5, rail, w, h - rail), o, HT, SAGE)
	_mould(wd, w, 0.0, [[0.03, 0.0], [0.03, 0.13], [0.024, 0.142, true], [0.012, 0.155], [0.0, 0.17]], WALNUT, busy)
	_mould(wd, w, dado, [[0.0, -0.075], [0.01, -0.072], [0.014, -0.05], [0.028, -0.022, true], [0.042, -0.014], [0.042, 0.012, true], [0.034, 0.022], [0.0, 0.026, true]], WALNUT, busy)
	_mould(br, w, dado - 0.1, [[0.0, -0.005], [0.006, -0.004], [0.006, 0.004], [0.0, 0.005]], BRASS, busy)
	_panels(k, "mr_wood", w, 1.0, 0.17 + 0.05, dado - 0.15, busy, WALNUT, WALNUT.lightened(0.05), 0.1)
	# the rail: a brass bar on brackets, a walnut fillet behind it
	_mould(wd, w, rail, [[0.0, -0.035], [0.014, -0.03], [0.014, 0.03, true], [0.0, 0.035, true]], WALNUT, busy)
	for s: Array in W._spans(w, rail - 0.05, rail + 0.05, busy):
		FK.sweep(br, [Vector3(float(s[0]) + 0.006, rail, HT + 0.04), Vector3(float(s[1]) - 0.006, rail, HT + 0.04)], [0.011, 0.011], W.al(BRASS, 0.1), 8)
		var m := maxi(roundi((float(s[1]) - s[0]) / 0.75), 1)
		for i in m:
			var x := lerpf(s[0], s[1], (i + 0.5) / m)
			F.board(br, Vector3(x, rail, HT + 0.028), Vector3(0.016, 0.034, 0.03), BRASS, 1, 0.003, 0.0)
	var q := ch / 0.22
	_mould(pl, w, t - ch, [[0.0, 0.0], [0.016, 0.0], [0.02, 0.04 * q], [0.044, 0.1 * q], [0.09, 0.135 * q], [0.09, 0.15 * q, true], [0.104, 0.158 * q, true], [0.104, ch + up, true], [0.0, ch + up, true]], SAGE.lightened(0.3))


# Panels between two heights, each `each` wide or so, a moulding round a field that stands a hair proud.
static func _panels(k: Dictionary, bucket: String, w: float, each: float, y0: float, y1: float, busy: Rect2, col: Color, field: Color, gap: float) -> void:
	var st := FK.s(k, bucket)
	if y1 - y0 < 0.2:
		return
	var n := maxi(roundi(w / each), 1)
	var a := w / n
	for i in n:
		var x := -w * 0.5 + a * (i + 0.5)
		if a - gap < 0.12 or (busy.size.x > 0.0 and x + (a - gap) * 0.5 > busy.position.x - 0.03 and x - (a - gap) * 0.5 < busy.end.x + 0.03 and y0 < busy.end.y):
			continue
		var xf := Transform3D(Basis(), Vector3(x, (y0 + y1) * 0.5, HT))
		var left := F.mitred(st, a - gap, y1 - y0, [[0.0, 0.0, 0.4], [0.006, 0.013, 0.5], [0.018, 0.013, 0.5], [0.034, 0.004, 0.5]], col, xf, 0.1 * i)
		_flat(st, _box4(x - left.x * 0.5, x + left.x * 0.5, xf.origin.y - left.y * 0.5, xf.origin.y + left.y * 0.5, HT + 0.004), W.al(field, 1.0), Vector3.BACK, fposmod(0.37 * i, 0.99), left.y > left.x)


# --- modern art

const GAP := Vector2(0.07, 0.03)        # the shadow gap at the foot of a white wall: how high, how deep

# A white wall. A dark gap at its foot, a line at its top.
static func _modern(k: Dictionary, w: float, h: float, t: float, o: Rect2, busy: Rect2) -> void:
	var pl := FK.s(k, "mr_plaster")
	_face(pl, Rect2(-w * 0.5, GAP.x, w, h - GAP.x), o, HT, WHITE)
	var foot := busy if busy.size.x > 0.0 else Rect2()
	for s: Array in W._spans(w, 0.0, GAP.x, o):
		var x0: float = s[0]
		var x1: float = s[1]
		_flat(pl, _box4(x0, x1, 0.0, GAP.x, HT - GAP.y), DARK, Vector3.BACK)
		_flat(pl, [Vector3(x0, GAP.x, HT - GAP.y), Vector3(x1, GAP.x, HT - GAP.y), Vector3(x1, GAP.x, HT), Vector3(x0, GAP.x, HT)], WHITE.darkened(0.3), Vector3.DOWN)
	_mould(FK.s(k, "mr_paint"), w, t - 0.12, [[0.0, -0.006], [0.004, -0.006], [0.004, 0.006, true], [0.0, 0.006, true]], DARK, foot)


# --- arms and armor

# Dressed stone over an oak dado, oak posts to a beam, a rail of iron pegs with nothing on them.
static func _arms(k: Dictionary, w: float, h: float, t: float, o: Rect2, busy: Rect2) -> void:
	var wd := FK.s(k, "mr_wood")
	var dado := minf(1.12, t * 0.42)
	var ch := _cornice(t, 3)
	var up := 0.01 if h > t else 0.0
	var n := maxi(roundi(w / 0.9), 1)
	_face(FK.s(k, "mr_stone"), Rect2(-w * 0.5, dado, w, h - dado), o, HT, ASHLAR, Vector2(n / w, 1.0 / 0.42), Vector2(w * 0.5, -dado))
	_face(wd, Rect2(-w * 0.5, 0.0, w, dado), o, HT, OAK_DARK)
	_mould(wd, w, 0.0, [[0.032, 0.0], [0.032, 0.15], [0.02, 0.165, true], [0.0, 0.17]], OAK_DARK, busy)
	_mould(wd, w, dado, [[0.0, -0.09], [0.014, -0.09], [0.014, -0.02], [0.034, -0.008, true], [0.044, 0.0], [0.044, 0.02, true], [0.0, 0.034, true]], OAK, busy)
	_panels(k, "mr_wood", w, 0.6, 0.17 + 0.06, dado - 0.14, busy, OAK, OAK.lightened(0.04), 0.09)
	var ir := FK.s(k, "mr_iron")
	var peg := 2.0
	if t - ch > peg + 0.3:
		_mould(wd, w, peg, [[0.0, -0.065], [0.022, -0.065], [0.03, -0.057, true], [0.03, 0.057, true], [0.022, 0.065, true], [0.0, 0.065, true]], OAK, busy)
	var at := _bays(w, busy)
	for i in range(1, at.size() - 1):
		var x: float = at[i]
		F.board(wd, Vector3(x, (t - ch) * 0.5 + 0.105, HT + POST.y * 0.5), Vector3(POST.x, t - ch - 0.27, POST.y), OAK, 1, 0.014, 0.012)
		F.board(FK.s(k, "mr_stone"), Vector3(x, 0.125, HT + 0.055), Vector3(POST.x + 0.05, 0.25, 0.11), W.al(ASHLAR, 0.3), 0, 0.01, 0.0)
		F.board(wd, Vector3(x, t - ch - 0.05, HT + 0.055), Vector3(POST.x + 0.1, 0.1, 0.11), OAK_DARK, 0, 0.012, 0.012)
	if t - ch > peg + 0.3:
		var m := maxi(roundi(w / 0.4), 1)
		for i in m:
			var x := -w * 0.5 + w * (i + 0.5) / m
			if busy.size.x > 0.0 and x > busy.position.x - 0.05 and x < busy.end.x + 0.05 and busy.end.y > peg - 0.1:
				continue
			if at.slice(1, -1).any(func(p: float) -> bool: return absf(p - x) < POST.x * 0.5 + 0.03):
				continue
			FK.sweep(ir, [Vector3(x, peg, HT + 0.024), Vector3(x, peg + 0.004, HT + 0.085), Vector3(x, peg + 0.045, HT + 0.108)], [0.011, 0.01, 0.007], IRON, 6)
	_mould(wd, w, t - ch, [[0.0, 0.0], [0.09, 0.0], [0.104, 0.014, true], [0.104, ch + up, true], [0.0, ch + up, true]], OAK_DARK)


# --- lost worlds

# Dark teal, and along its foot the ground cut open: one painting, all of it in the surface.
static func _lost(k: Dictionary, w: float, h: float, t: float, o: Rect2, busy: Rect2) -> void:
	_face(FK.s(k, "mr_mural"), Rect2(-w * 0.5, 0.0, w, h), o, HT, TEAL, Vector2.ONE, Vector2.ZERO, w)
	var up := 0.01 if h > t else 0.0
	var st := FK.s(k, "mr_paint")
	_mould(st, w, 0.0, [[0.024, 0.0], [0.024, 0.085], [0.014, 0.1, true], [0.0, 0.1, true]], Color(0.12, 0.095, 0.08, 1.0), busy)
	_mould(st, w, t - 0.15, [[0.0, 0.0], [0.022, 0.0], [0.022, 0.05, true], [0.05, 0.062, true], [0.05, 0.15 + up, true], [0.0, 0.15 + up, true]], W.al(TEAL.darkened(0.25), 1.0))
	_mould(st, w, t - 0.17, [[0.0, -0.006], [0.01, -0.005], [0.01, 0.005], [0.0, 0.006]], SAND)


# --- everyday life, and the shop

# Striped paper over a white dado, a small shelf along it.
static func _home(k: Dictionary, w: float, h: float, t: float, o: Rect2, busy: Rect2) -> void:
	var st := FK.s(k, "mr_paint")
	var dado := minf(0.96, t * 0.4)
	var ch := _cornice(t, 5)
	var up := 0.1 if h > t else 0.0   # (the shop's ceiling hides less than the other rooms')
	var n := maxi(roundi(w / 0.3), 1)
	_face(st, Rect2(-w * 0.5, 0.0, w, dado), o, HT, DADO)
	_face(FK.s(k, "mr_paper"), Rect2(-w * 0.5, dado, w, t - dado), o, HT, CORAL, Vector2(n / w, 1.0), Vector2(w * 0.5, 0.0))
	if h > t:
		_face(FK.s(k, "mr_plaster"), Rect2(-w * 0.5, t, w, h - t), o, HT, W.al(DADO, 0.5))
	_mould(st, w, 0.0, [[0.026, 0.0], [0.026, 0.15], [0.02, 0.162, true], [0.008, 0.18], [0.0, 0.19]], DADO, busy)
	_mould(st, w, dado, [[0.0, -0.06], [0.012, -0.06], [0.016, -0.035], [0.036, -0.012, true], [0.052, -0.012, true], [0.052, 0.01, true], [0.046, 0.016, true], [0.0, 0.016, true]], DADO, busy)
	_panels(k, "mr_paint", w, 0.5, 0.19 + 0.05, dado - 0.11, busy, DADO, DADO.lightened(0.15), 0.09)
	var q := ch / 0.2
	_mould(st, w, t - ch, [[0.0, 0.0], [0.014, 0.0], [0.014, 0.05 * q], [0.03, 0.07 * q, true], [0.052, 0.12 * q], [0.082, 0.15 * q], [0.082, ch + up, true], [0.0, ch + up, true]], DADO)


# ---------------------------------------------------------------- openings

# The inside of an opening's surround, from z back through the wall, 5 mm out of it to meet the one behind, and round the edge there.
static func _reveal(z: float, a: float) -> Array:
	return [[0.0, z, a], [0.0, -HT - 0.005, a, true], [-0.012, -HT - 0.005, a, true], [-0.012, -HT + 0.002, a, true]]


# Round a doorway, as its room would have it.
static func _surround(k: Dictionary, w: float, t: float, room: int, o: Rect2) -> void:
	var a := _around(w, t, room, o)
	var back := -HT - 0.005
	var crown := _crown(w, t, room, o)
	match room:
		0:
			W._frame(FK.s(k, "mr_lustro"), o, [[-a, HT, 0.0], [-a, HT + 0.042, 0.0], [-a + 0.012, HT + 0.05, 0.0], [-a + 0.045, HT + 0.05, 0.0], [-a + 0.05, HT + 0.032, 0.0, true], [-0.05, HT + 0.032, 0.0], [-0.045, HT + 0.044, 0.0, true], [-0.012, HT + 0.044, 0.0], [0.0, HT + 0.034, 0.0]] + _reveal(HT + 0.034, 0.0).slice(1), PALE)
			for n: float in [-a + 0.05, -0.05]:
				var sg := 1.0 if n < -0.06 else -1.0
				W._frame(FK.s(k, "mr_gilt"), o, [[n - 0.002 * sg, HT + 0.03, 0.15], [n + 0.002 * sg, HT + 0.046, 0.1], [n + 0.01 * sg, HT + 0.046, 0.1], [n + 0.015 * sg, HT + 0.03, 0.15]] if sg > 0.0 else [[n - 0.015, HT + 0.03, 0.15], [n - 0.01, HT + 0.046, 0.1], [n - 0.002, HT + 0.046, 0.1], [n + 0.002, HT + 0.03, 0.15]], GILT)
			if crown > 0.0:
				_overdoor(k, o.end.y + a, o.size.x * 0.5 + a)
		1:
			W._frame(FK.s(k, "mr_wood"), o, [[-a, HT, 1.0], [-a, HT + 0.045, 0.5], [-a + 0.01, HT + 0.052, 0.4], [-a + 0.035, HT + 0.052, 0.7], [-a + 0.045, HT + 0.032, 0.4, true], [-0.045, HT + 0.026, 1.0], [-0.036, HT + 0.042, 0.4, true], [-0.01, HT + 0.042, 0.6], [0.0, HT + 0.032, 0.3]] + _reveal(HT + 0.032, 1.0).slice(1), WALNUT)
			W._frame(FK.s(k, "mr_brass"), o, [[-0.056, HT + 0.022, 0.4], [-0.054, HT + 0.036, 0.6], [-0.048, HT + 0.038, 0.7], [-0.042, HT + 0.036, 0.6]], BRASS)
			if crown > 0.0:   # a walnut hood
				var half := o.size.x * 0.5 + a
				_break(FK.s(k, "mr_wood"), -half + 0.02, half - 0.02, true, true, 0.03, o.end.y + a, [[0.03, -0.003], [0.03, 0.09], [0.036, 0.1, true], [0.052, 0.13], [0.09, 0.15], [0.09, 0.165, true], [0.105, 0.172, true], [0.105, 0.205, true], [0.0, 0.215, true]], WALNUT)
				F.board(FK.s(k, "mr_brass"), Vector3(0.0, o.end.y + a + 0.045, HT + 0.032), Vector3(minf(o.size.x * 0.4, 0.8), 0.016, 0.01), BRASS, 0, 0.003, 0.0)
		2:
			W._frame(FK.s(k, "mr_paint"), o, [[-a, HT, 1.0], [-a, HT + 0.008, 1.0], [0.0, HT + 0.008, 1.0, true], [0.0, HT - 0.012, 1.0, true]], DARK)
			W._frame(FK.s(k, "mr_plaster"), o, _reveal(HT - 0.012, 1.0), WHITE)
		3:
			_quoins(k, w, t, o, back)
		4:
			W._frame(FK.s(k, "mr_paint"), o, [[-a, HT, 1.0], [-a, HT + 0.03, 0.8], [-a + 0.008, HT + 0.036, 0.8], [-0.03, HT + 0.036, 1.0, true], [-0.024, HT + 0.026, 0.9, true], [-0.006, HT + 0.026, 0.9], [0.0, HT + 0.02, 0.8]] + _reveal(HT + 0.02, 1.0).slice(1), SAND)
			W._frame(FK.s(k, "mr_paint"), o, [[-a + 0.03, HT + 0.035, 1.0], [-a + 0.032, HT + 0.0415, 1.0], [-a + 0.044, HT + 0.0415, 1.0], [-a + 0.046, HT + 0.035, 1.0]], Color(0.1, 0.24, 0.26, 1.0))
		5:
			W._frame(FK.s(k, "mr_paint"), o, [[-a, HT, 1.0], [-a, HT + 0.03, 0.8], [-a + 0.01, HT + 0.036, 0.8], [-a * 0.7, HT + 0.028, 1.0], [-a * 0.5, HT + 0.036, 1.0], [-a * 0.3, HT + 0.028, 1.0], [-0.01, HT + 0.036, 0.8], [0.0, HT + 0.03, 0.8]] + _reveal(HT + 0.03, 1.0).slice(1), DADO)
			if a > 0.12:   # a block with a flower on it in each upper corner
				for sg: float in [-1.0, 1.0]:
					var c := Vector3(sg * (o.size.x * 0.5 + a * 0.5), o.end.y + a * 0.5, HT)
					F.board(FK.s(k, "mr_paint"), c + Vector3(0, 0, 0.022), Vector3(a + 0.01, a + 0.01, 0.044), DADO, 0, 0.004, 0.0)
					_rosette(FK.s(k, "mr_paint"), Transform3D(Basis(), c + Vector3(0, 0, 0.044)), a * 0.4, DADO.lightened(0.2), 0.5)
		_:
			var wd := FK.s(k, "x_boards")
			for sg: float in [-1.0, 1.0]:
				F.board(wd, Vector3(sg * (o.size.x * 0.5 + 0.095), o.end.y * 0.5, 0.0175), Vector3(0.19, o.end.y, 0.205), W.al(W.TIMBER, 0.5), 1, 0.008, 0.014)
				F.board(FK.s(k, "x_iron"), Vector3(sg * (o.size.x * 0.5 + 0.095), o.end.y * 0.5, HT + 0.05), Vector3(0.2, 0.06, 0.012), W.IRON, 0, 0.003, 0.0)
			F.board(wd, Vector3(0.0, o.end.y + 0.1, 0.02), Vector3(o.size.x + 0.5, 0.2, 0.21), W.al(W.TIMBER_DARK, 0.5), 0, 0.009, 0.014)


# Over a doorway of the hall: a blue board in gilt with a star and two sprays of laurel, a shelf of marble on it.
static func _overdoor(k: Dictionary, y: float, half: float) -> void:
	var g := FK.s(k, "mr_gilt")
	_break(FK.s(k, "mr_lustro"), -half + 0.04, half - 0.04, true, true, 0.03, y, [[0.03, -0.004], [0.03, 0.3], [0.0, 0.3, true]], BLUE)
	_break(FK.s(k, "mr_lustro"), -half + 0.04, half - 0.04, true, true, 0.03, y + 0.3, [[0.03, -0.001], [0.05, 0.02], [0.07, 0.04], [0.1, 0.055], [0.1, 0.07, true], [0.116, 0.078, true], [0.116, 0.112, true], [0.0, 0.125, true]], PALE)
	F.mitred(g, half * 2.0 - 0.14, 0.25, [[0.0, 0.03, 0.15], [0.004, 0.038, 0.1], [0.012, 0.038, 0.1], [0.016, 0.03, 0.15]], GILT, Transform3D(Basis(), Vector3(0, y + 0.15, HT)))
	_star(g, Transform3D(Basis(), Vector3(0, y + 0.15, HT + 0.03)), 0.1, 0.024, GILT)
	for sg: float in [-1.0, 1.0]:
		_laurel(g, Vector3(sg * 0.15, y + 0.15, HT + 0.03), sg, minf(half - 0.42, 1.7), GILT)


# A spray of laurel lying flat on a face, from `at` out along x: pairs of leaves on a stem.
static func _laurel(st: SurfaceTool, at: Vector3, sg: float, long: float, col: Color) -> void:
	var k := 1.35 if long > 1.2 else 1.0
	var n := maxi(int(long / 0.085 / k), 2)
	FK.sweep(st, [at, at + Vector3(sg * long, 0, 0)], [0.0055, 0.003], col, 6)
	for i in n:
		var x := sg * long * (i + 0.4) / n
		for up: float in [-1.0, 1.0]:
			_leaf_flat(st, at + Vector3(x, 0, 0), Vector2(sg * 0.86, up * 0.5).normalized(), (0.088 - 0.03 * i / n) * k, 0.03 * k, 0.012, col)
	_leaf_flat(st, at + Vector3(sg * long * 0.97, 0, 0), Vector2(sg, 0), 0.07, 0.026, 0.012, col)


# A leaf lying on a face that looks along +z: a keel down its middle. 4 triangles.
static func _leaf_flat(st: SurfaceTool, at: Vector3, dir: Vector2, long: float, wide: float, high: float, col: Color) -> void:
	var d := Vector3(dir.x, dir.y, 0.0)
	var s := Vector3(-dir.y, dir.x, 0.0) * wide * 0.5
	var top := [at + d * long * 0.45 + Vector3(0, 0, high), col, Vector2(0, long * 0.45)]
	var rim := []
	for p: Vector3 in [at, at + d * long * 0.45 + s, at + d * long, at + d * long * 0.45 - s]:
		rim.append([p, col, Vector2(p.x, p.y)])
	for i in 4:
		FK.grp(st, 0.3)
		FK.tri(st, top, rim[i], rim[(i + 1) % 4], Vector3.BACK)


# A star of eight points, long ones and short ones, each cut to a ridge; a small one has four. Its middle at xf, facing xf's z. 16
# triangles, or 8.
static func _star(st: SurfaceTool, xf: Transform3D, r: float, high: float, col: Color, small := false) -> void:
	var top := [xf * Vector3(0, 0, high), col, Vector2.ZERO]
	var rim := []
	var n := 8 if small else 16
	for i in n:
		var rr: float = r * ([1.0, 0.3][i % 2] if small else [1.0, 0.27, 0.62, 0.27][i % 4])
		var p := Vector2(sin(TAU * i / n), cos(TAU * i / n)) * rr
		rim.append([xf * Vector3(p.x, p.y, 0.0), col, p])
	for i in n:
		FK.grp(st, 0.2)
		FK.tri(st, top, rim[i], rim[(i + 1) % n], xf.basis.z)


# A flower of eight petals round a boss, on a face that looks along xf's z. 108 triangles.
static func _rosette(st: SurfaceTool, xf: Transform3D, r: float, col: Color, k := 1.0) -> void:
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), sin(a), 0.0)
		var s := Vector3(-sin(a), cos(a), 0.0)
		var pt := func(out: float, side: float, z: float) -> Array:
			var p := d * r * out + s * r * side
			return [xf * (p + Vector3(0, 0, z * r * k)), col, Vector2(p.x, p.y)]
		for sg: float in [-1.0, 1.0]:
			FK.grp(st, 0.2)
			var e0: Array = pt.call(0.2, 0.08 * sg, 0.0)
			var e1: Array = pt.call(0.66, 0.255 * sg, 0.0)
			var e2: Array = pt.call(1.0, 0.0, 0.0)
			var m0: Array = pt.call(0.2, 0.0, 0.16)
			var m1: Array = pt.call(0.68, 0.0, 0.24)
			FK.quad(st, e0, e1, m1, m0, xf.basis.z)
			FK.tri(st, e1, e2, m1, xf.basis.z)
	FK.into(st, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), func(t: SurfaceTool) -> void:
		FK.turn(t, [[r * 0.3, 0.0, col], [r * 0.29, r * 0.22 * k], [r * 0.2, r * 0.36 * k], [0.0, r * 0.42 * k]], 12))


# Big stones up each side of a doorway, long and short by turns, and a flat arch of them over it.
static func _quoins(k: Dictionary, w: float, t: float, o: Rect2, back: float) -> void:
	var st := FK.s(k, "mr_stone")
	var c := W.al(ASHLAR.lightened(0.06), 0.3)
	var side := (w - o.size.x) * 0.5 - 0.02
	var n := maxi(roundi(o.size.y / 0.42), 2)
	var each := o.size.y / n
	var out := 0.03
	for sg: float in [-1.0, 1.0]:
		for i in n:
			var wide := minf(0.36 if i % 2 == 0 else 0.25, side)
			F.board(st, Vector3(sg * (o.size.x * 0.5 + wide * 0.5), each * (i + 0.5), (HT + out + back) * 0.5), Vector3(wide, each - 0.004, HT + out - back), c, 0, 0.009, 0.0, Basis(), fposmod(0.31 * i + 0.17 * sg, 0.99))
	var high := clampf(t - _cornice(t, 3) - o.end.y - 0.005, 0.03, 0.34)
	var over := minf(0.3, side)
	var long := o.size.x + over * 2.0
	var m := maxi(roundi(long / 0.44 * 0.5), 1) * 2 + 1
	for i in m:
		var key := 1.0 if i == m / 2 and high > 0.2 else 0.0
		F.board(st, Vector3(-long * 0.5 + long * (i + 0.5) / m, o.end.y + (high - 0.05 + 0.05 * key) * 0.5, (HT + out + 0.02 * key + back) * 0.5), Vector3(long / m - 0.004, high - 0.05 + 0.05 * key, HT + out + 0.02 * key - back), c, 1, 0.009, 0.0, Basis(), fposmod(0.23 * i, 0.99))


# A hatch for the staff, and for both teams: a brass frame, two blue flaps folded flat to the wall, brass where feet kick, STAFF over it.
static func _hatch(k: Dictionary, w: float) -> void:
	var br := FK.s(k, "mr_brass")
	var o := hole(w, 0.0, "hatch")
	var a := BRASS_FRAME
	W._frame(br, o, [[-a, HT, 0.4], [-a, HT + 0.044, 0.5], [-a + 0.008, HT + 0.052, 0.6], [-a + 0.022, HT + 0.052, 0.5], [-a + 0.03, HT + 0.044, 0.6, true], [-0.03, HT + 0.044, 0.45], [-0.022, HT + 0.052, 0.6, true], [-0.008, HT + 0.052, 0.5], [0.0, HT + 0.044, 0.6]] + _reveal(HT + 0.044, 0.4).slice(1), BRASS)
	F.board(br, Vector3(0.0, 0.0035, -0.004 + 0.022), Vector3(o.size.x, 0.007, HT * 2.0 + 0.052), W.al(BRASS, 0.1), 0, 0.002, 0.0)
	for y: float in [0.24, HATCH.y * 0.5, HATCH.y - 0.2]:   # screws
		for sg: float in [-1.0, 1.0]:
			F.screw(br, Vector3(sg * (o.size.x * 0.5 + a * 0.5), y, HT + 0.044), Vector3.BACK, 0.009, W.al(BRASS, 0.1), y * 9.0 + sg)
	var lw := _leaf(w)
	if lw > 0.12:
		var pt := FK.s(k, "mr_paint")
		var high := HATCH.y - 0.03
		var z0 := HT + 0.016
		for sg: float in [-1.0, 1.0]:
			var x := sg * (o.size.x * 0.5 + a + 0.006 + lw * 0.5)
			var mid := Vector3(x, 0.02 + high * 0.5, z0 + 0.014)
			F.board(pt, mid, Vector3(lw - 0.012, high, 0.028), DOOR_BLUE, 1, 0.003, 0.0)
			var face := z0 + 0.028
			# brass along its foot, a small one where hands push
			F.board(br, Vector3(x, 0.02 + 0.15, face + 0.0015), Vector3(lw - 0.05, 0.25, 0.005), W.al(BRASS, 0.1), 0, 0.0015, 0.0)
			F.board(br, Vector3(x + sg * (lw * 0.5 - 0.075), 0.98, face + 0.0015), Vector3(0.07, 0.2, 0.005), W.al(BRASS, 0.1), 1, 0.0015, 0.0)
			if lw > 0.3:
				F.mitred(pt, lw - 0.24, high - 0.6, [[0.0, 0.0, 0.6], [0.004, 0.006, 0.7], [0.016, 0.006, 0.7], [0.026, 0.0, 0.7]], DOOR_BLUE.lightened(0.08), Transform3D(Basis(), Vector3(x - sg * 0.045, 0.02 + 0.33 + (high - 0.6) * 0.5, face)))
			for y: float in [0.22, high - 0.18]:   # hinges
				FK.sweep(br, [Vector3(sg * (o.size.x * 0.5 + a + 0.004), y - 0.05, HT + 0.04), Vector3(sg * (o.size.x * 0.5 + a + 0.004), y + 0.05, HT + 0.04)], [0.009, 0.009], W.al(BRASS, 0.1), 8)
	var c := Vector3(0.0, o.end.y + a + 0.115, HT)
	F.board(br, c + Vector3(0, 0, 0.007), Vector3(0.5, 0.15, 0.014), W.al(BRASS, 0.1), 0, 0.004, 0.0)
	F.mitred(FK.s(k, "mr_paint"), 0.476, 0.126, [[0.0, 0.0138, 1.0], [0.0015, 0.0185, 1.0], [0.005, 0.0185, 1.0], [0.0065, 0.0138, 1.0]], DARK, Transform3D(Basis(), c))
	W.word(FK.s(k, "mr_paint"), "STAFF", Transform3D(Basis(), c), Vector3(0, 0, 0.0185), 0.074, DARK, 0.4)


# A vent, for demons only: a dark steel frame that has been hit by things, its slatted grille swung up over it. No brass.
static func _vent(k: Dictionary) -> void:
	var st := FK.s(k, "mr_iron")
	var o := hole(1.5, 0.0, "vent")
	var a := STEEL_FRAME
	var dark := Color(0.17, 0.18, 0.195, 0.3)
	var knock := func(p: Vector3) -> Vector3:   # dents
		return p + Vector3(sin(p.y * 13.0 + p.x * 5.0) * 0.0022, sin(p.x * 17.0 + 1.0) * 0.002, sin(p.y * 21.0 + p.x * 11.0) * 0.0028 + sin(p.y * 7.0 - p.x * 23.0) * 0.0018)
	var hx := o.size.x * 0.5
	# the frame, in lengths that may bend
	var sec := func(t: float, deep: float) -> Array: return [[-0.008, -t * 0.5, 0.4], [deep, -t * 0.5 + 0.004, 0.2, true], [deep + 0.004, -t * 0.5 + 0.008, 0.0], [deep + 0.004, t * 0.5 - 0.008, 0.35, true], [deep, t * 0.5 - 0.004, 0.0], [-0.008, t * 0.5, 0.4, true]]
	var up := Basis(Vector3.BACK, PI * 0.5)
	for sg: float in [-1.0, 1.0]:
		F.bent(st, sec.call(a, 0.03), 0.0, o.end.y + a, 7, func(p: Vector3) -> Vector3: return knock.call(Vector3(sg * (hx + a * 0.5), 0, HT) + up * p) if p.x > 0.001 else Vector3(sg * (hx + a * 0.5), 0, HT) + up * p, dark, 0.3 + sg * 0.1)
	F.bent(st, sec.call(a, 0.032), -hx - a - 0.004, hx + a + 0.004, 5, func(p: Vector3) -> Vector3: return knock.call(p + Vector3(0, o.end.y + a * 0.5, HT)), dark, 0.7)
	W._frame(st, o, [[-0.03, HT + 0.005, 0.4]] + _reveal(HT + 0.005, 0.4), dark.darkened(0.25))   # (and dark behind its bent posts)
	for e: Array in [[-1.0, 0.1], [1.0, 0.13], [-1.0, 0.5], [1.0, 0.47], [-1.0, o.end.y + a * 0.5], [1.0, o.end.y + a * 0.5]]:
		FK.into(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), knock.call(Vector3(e[0] * (hx + a * 0.5), e[1], HT + 0.032))), func(s: SurfaceTool) -> void:
			FK.turn(s, [[0.0115, 0.0, W.al(dark.lightened(0.12), 0.1)], [0.009, 0.0055], [0.0, 0.0075]], 8))
	# the grille, up over it on two hinges: a rim and nine slats
	var y0 := o.end.y + a + 0.03
	var gw := o.size.x + 0.02
	var gh := VENT.y - 0.03
	var z := HT + 0.012
	for sg: float in [-1.0, 1.0]:
		F.bent(st, sec.call(0.04, 0.026), y0, y0 + gh, 6, func(p: Vector3) -> Vector3: return knock.call(Vector3(sg * (gw * 0.5 - 0.02), 0, z) + up * p), dark, 0.2)
		F.bent(st, sec.call(0.04, 0.025), -gw * 0.5 + 0.036, gw * 0.5 - 0.036, 4, func(p: Vector3) -> Vector3: return knock.call(p + Vector3(0, y0 + gh * 0.5 + sg * (gh * 0.5 - 0.02), z)), dark, 0.4)
		FK.sweep(st, [Vector3(sg * 0.17 - 0.035, y0 - 0.012, HT + 0.03), Vector3(sg * 0.17 + 0.035, y0 - 0.012, HT + 0.03)], [0.012, 0.012], W.al(dark.lightened(0.1), 0.1), 8)
	for i in 9:
		var y := y0 + 0.07 + (gh - 0.14) * i / 8.0
		var tilt := 0.55 if i != 5 else 0.1   # (one has been stood on)
		var s := [[-0.026, -0.002, 0.3], [-0.026, 0.002, 0.3], [0.026, 0.002, 0.1, true], [0.026, -0.002, 0.1]]
		var turn := Basis(Vector3.RIGHT, tilt + PI * 0.5 - 0.95)
		F.bent(st, s, -gw * 0.5 + 0.03, gw * 0.5 - 0.03, 4 if i == 5 else 2, func(p: Vector3) -> Vector3:
			var sag := (0.012 * (1.0 - pow(p.x / (gw * 0.5), 2.0))) if i == 5 else 0.0
			return Vector3(p.x, y - sag, z + 0.014) + turn * Vector3(0.0, p.y, p.z), dark.darkened(0.12), 0.1 * i)
	_flat(st, _box4(-gw * 0.5 + 0.03, gw * 0.5 - 0.03, y0 + 0.03, y0 + gh - 0.03, HT + 0.006), Color(0.035, 0.037, 0.04, 0.6), Vector3.BACK)


# ---------------------------------------------------------------- ceilings (hung up from their origin, the underside)

# How far a ceiling's slab lies over its underside (its beams hang down to y 0).
static func ceiling_up(look: int) -> float:
	return [0.3, 0.12, 0.25][look]


# Where its lamps hang, from its middle; LAMP_DROP: how far under its underside. (Coffers: a lamp of opal glass in the middle of one,
# level with the ribs. A skylight: the glass itself is the lamp. Spotlights: their lenses.)
const LAMP_DROP := [0.0, 0.0, 0.25]

static func _border(w: float, d: float, look: int) -> float:
	return minf([BORDER, 0.3, 0.0][look], minf(w, d) * 0.14)


static func ceiling_lamps(w: float, d: float, look: int) -> Array:
	var out := []
	var nx := maxi(roundi(w / 6.0), 1)
	var nz := maxi(roundi(d / 6.0), 1)
	var b := _border(w, d, look)
	for i in nx:
		for j in nz:
			out.append(Vector2((w - b * 2.0) * ((i + 0.5) / nx - 0.5), (d - b * 2.0) * ((j + 0.5) / nz - 0.5)))
	return out


# How many coffers along a side `long`: an odd number to each lamp, so that one hangs in the middle of a coffer.
static func _coffers(long: float, lamps: int) -> int:
	var best := 1
	for o: int in [3, 5]:
		if absf(log(long / lamps / o / 1.9)) < absf(log(long / lamps / best / 1.9)):
			best = o
	return best * lamps


static func ceiling(k: Dictionary, w: float, d: float, look: int) -> void:
	var up := ceiling_up(look)
	var b := _border(w, d, look)
	var iw := w - b * 2.0
	var id := d - b * 2.0
	var lamps := ceiling_lamps(w, d, look)
	match look:
		0:
			var pl := FK.s(k, "mr_plaster")
			F.mitred(pl, w, d, [[0.0, 0.0, 0.5], [b, 0.0, 0.5]], COFFER, _down(Vector3.ZERO))
			var nx := _coffers(iw, maxi(roundi(w / 6.0), 1))
			var nz := _coffers(id, maxi(roundi(d / 6.0), 1))
			for i in nx:
				for j in nz:
					var c := Vector2(iw * ((i + 0.5) / nx - 0.5), id * ((j + 0.5) / nz - 0.5))
					var lamp := lamps.any(func(p: Vector2) -> bool: return p.distance_to(c) < 0.05)
					_coffer(k, Vector3(c.x, up, c.y), iw / nx, id / nz, "lamp" if lamp else "flower")
		1:
			var pt := FK.s(k, "mr_paint")
			var white := Color(0.88, 0.89, 0.9, 1.0)
			F.mitred(pt, w, d, [[0.0, 0.12, 1.0], [b, 0.12, 1.0], [b + 0.01, 0.11, 0.7, true], [b + 0.01, 0.012, 1.0, true]], white, _down(Vector3(0, up, 0)))
			var nx := maxi(roundi(iw / 1.5), 1)
			var nz := maxi(roundi(id / 0.75), 1)
			FK.grp(FK.s(k, "mr_frost"), 0.2)
			var q := []
			for p: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				q.append([Vector3((p.x - 0.5) * (iw - 0.01), up - 0.014, (p.y - 0.5) * (id - 0.01)), DUSK, p * Vector2(nx, nz)])
			FK.quad(FK.s(k, "mr_frost"), q[0], q[1], q[2], q[3], Vector3.DOWN)
			for i in range(1, nx):
				F.board(pt, Vector3(iw * (float(i) / nx - 0.5), 0.054, 0), Vector3(0.075, 0.108, id - 0.012), white, 2, 0.006, 0.0)
			for j in range(1, nz):
				F.board(pt, Vector3(0, 0.08, id * (float(j) / nz - 0.5)), Vector3(iw - 0.012, 0.055, 0.032), white, 0, 0.004, 0.0)
		2:
			var pl := FK.s(k, "mr_plaster")
			var black := Color(0.085, 0.085, 0.095, 1.0)
			_flat(pl, [Vector3(-w * 0.5, up, -d * 0.5), Vector3(w * 0.5, up, -d * 0.5), Vector3(w * 0.5, up, d * 0.5), Vector3(-w * 0.5, up, d * 0.5)], Color(0.115, 0.12, 0.14, 0.5), Vector3.DOWN)
			var pt := FK.s(k, "mr_paint")
			for z: float in _joists(d):
				F.board(pt, Vector3(0, 0.165, z), Vector3(w, 0.176, 0.1), Color(0.15, 0.15, 0.17, 1.0), 0, 0.008, 0.0)
			var ir := FK.s(k, "mr_brass")
			var seen := []
			for p: Vector2 in lamps:
				if not seen.any(func(x: float) -> bool: return absf(x - p.x) < 0.01):
					seen.append(p.x)
					F.board(pt, Vector3(p.x, 0.0565, 0), Vector3(0.036, 0.034, d - 0.3), black, 2, 0.003, 0.0)
					for z: float in _joists(d):
						F.board(pt, Vector3(p.x, 0.068, z), Vector3(0.07, 0.026, 0.06), black, 0, 0.003, 0.0)
				_spot(k, pt, ir, Vector3(p.x, 0.04, p.y), black)
	# the back of it, and its edges
	var top := FK.s(k, "mr_back")
	var ends := [Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)].map(func(p: Vector3) -> Vector3: return p * Vector3(w, 0, d))
	var y0 := up if look == 2 else 0.0
	_flat(top, ends.map(func(p: Vector3) -> Vector3: return p + Vector3(0, up + 0.2, 0)), CREAM.darkened(0.5), Vector3.UP)
	for i in 4:
		var a: Vector3 = ends[i]
		var e: Vector3 = ends[(i + 1) % 4]
		_flat(top, [a + Vector3(0, y0, 0), e + Vector3(0, y0, 0), e + Vector3(0, up + 0.2, 0), a + Vector3(0, up + 0.2, 0)], CREAM.darkened(0.5), [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][i])


const COFFER := Color(0.86, 0.79, 0.66, 0.5)
const RIB := 0.13                       # half the rib between two coffers

# One coffer with its share of the ribs round it, w x d, its ground at `at`: steps of plaster, a gilt bead, a blue ground, and in it a
# gilt flower, a star, a lamp or nothing.
static func _coffer(k: Dictionary, at: Vector3, w: float, d: float, what: String) -> void:
	var up := ceiling_up(0)
	var xf := _down(at)
	var left := F.mitred(FK.s(k, "mr_plaster"), w, d, [[0.0, up, 0.5], [RIB, up, 0.5], [RIB + 0.008, up - 0.008, 0.5, true], [RIB + 0.012, up - 0.07, 0.5], [RIB + 0.05, up - 0.074, 0.5, true], [RIB + 0.074, up - 0.115, 0.5, true], [RIB + 0.08, up - 0.15, 0.5], [RIB + 0.12, up - 0.154, 0.5, true], [RIB + 0.125, 0.016, 0.5, true]], COFFER, xf)
	if left.x < 0.05 or left.y < 0.05:
		return
	var in_ := F.mitred(FK.s(k, "mr_gilt"), left.x, left.y, [[0.0, 0.05, 0.15], [0.016, 0.042, 0.1], [0.032, 0.02, 0.1], [0.036, 0.0, 0.15]], GILT, xf)
	var bl := FK.s(k, "mr_lustro")
	_flat(bl, [Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)].map(func(p: Vector3) -> Vector3: return at + p * Vector3(in_.x + 0.002, 0, in_.y + 0.002)), BLUE.lightened(0.06), Vector3.DOWN, fposmod(at.x * 0.31 + at.z * 0.17, 0.99))
	var r := minf(in_.x, in_.y) * 0.5
	match what:
		"flower": _rosette(FK.s(k, "mr_gilt"), xf, minf(r * 0.62, 0.34), GILT, 0.75)
		"star": _star(FK.s(k, "mr_gilt"), xf, r * 0.7, 0.05, GILT)
		"lamp":
			var rr := minf(r * 0.8, 0.36)
			FK.into(FK.s(k, "mr_gilt"), xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), func(s: SurfaceTool) -> void:
				FK.turn(s, [[rr * 1.12, 0.0, GILT], [rr * 1.12, 0.05], [rr * 1.05, 0.068], [rr * 0.95, 0.068], [rr * 0.93, 0.05]], 32))
			FK.into(FK.s(k, "w_lit"), xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), func(s: SurfaceTool) -> void:
				FK.turn(s, [[rr * 0.96, 0.05, Color(1.0, 0.86, 0.64, 0.62)], [rr * 0.88, 0.11], [rr * 0.68, 0.165], [rr * 0.36, 0.197], [0.0, 0.207]], 32))
			FK.into(FK.s(k, "mr_gilt"), xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), func(s: SurfaceTool) -> void:
				FK.turn(s, [[0.05, 0.198, GILT], [0.045, 0.212], [0.02, 0.22], [0.022, 0.235], [0.012, 0.248], [0.0, 0.25]], 14))


# The beams of a dark ceiling: where they lie.
static func _joists(d: float) -> Array:
	var n := maxi(roundi(d / 2.0), 1)
	var out := []
	for i in n:
		out.append(-d * 0.5 + d * (i + 0.5) / n)
	return out


# A small spotlight under its rail, straight down: a neck, a black can with cooling ribs, a lens in it.
static func _spot(k: Dictionary, pt: SurfaceTool, _st: SurfaceTool, at: Vector3, black: Color) -> void:
	F.board(pt, at + Vector3(0, -0.012, 0), Vector3(0.05, 0.03, 0.12), black, 2, 0.004, 0.0)
	FK.into(pt, Transform3D(Basis(), at), func(s: SurfaceTool) -> void:
		var c := black.lightened(0.05)
		FK.turn(s, [[0.054, -0.262, c], [0.062, -0.29], [0.067, -0.29, c, true], [0.067, -0.17], [0.06, -0.165, c, true], [0.06, -0.158], [0.067, -0.153, c, true], [0.067, -0.144], [0.06, -0.139, c, true], [0.06, -0.132], [0.067, -0.127, c, true], [0.067, -0.11], [0.05, -0.095, c, true], [0.014, -0.09], [0.012, -0.02]], 20))
	FK.into(FK.s(k, "w_lit"), Transform3D(Basis(Vector3.RIGHT, PI), at + Vector3(0, -0.262, 0)), func(s: SurfaceTool) -> void:
		FK.disc(s, 0.056, 0.0, Color(1.0, 0.88, 0.68, 0.95), 20, true, 0.0, Callable(), 0.012))


static func ceiling_solids(w: float, d: float, look: int) -> Array:
	var up := ceiling_up(look)
	var hw := w * 0.5
	var hd := d * 0.5
	var out := [_solid(-hw, hw, up, up + 0.2, -hd, hd)]
	var b := _border(w, d, look)
	var iw := w - b * 2.0
	var id := d - b * 2.0
	if look < 2:
		out.append_array([_solid(-hw, -hw + b, 0.0, up, -hd, hd), _solid(hw - b, hw, 0.0, up, -hd, hd), _solid(-hw + b, hw - b, 0.0, up, -hd, -hd + b), _solid(-hw + b, hw - b, 0.0, up, hd - b, hd)])
	match look:
		0:
			var nx := _coffers(iw, maxi(roundi(w / 6.0), 1))
			var nz := _coffers(id, maxi(roundi(d / 6.0), 1))
			for i in nx + 1:
				var x := iw * (float(i) / nx - 0.5)
				out.append(_solid(maxf(x - RIB, -iw * 0.5), minf(x + RIB, iw * 0.5), 0.0, up, -id * 0.5, id * 0.5))
			for j in nz + 1:
				var z := id * (float(j) / nz - 0.5)
				out.append(_solid(-iw * 0.5, iw * 0.5, 0.0, up, maxf(z - RIB, -id * 0.5), minf(z + RIB, id * 0.5)))
		1:
			var nx := maxi(roundi(iw / 1.5), 1)
			for i in range(1, nx):
				var x := iw * (float(i) / nx - 0.5)
				out.append(_solid(x - 0.0375, x + 0.0375, 0.0, up, -id * 0.5, id * 0.5))
		2:
			for z: float in _joists(d):
				out.append(_solid(-hw, hw, 0.077, up, z - 0.05, z + 0.05))
	return out


# ---------------------------------------------------------------- the dome

const RING := 8.34                      # the outer edge of the gilt round the opening
const GLASS := Vector3(7.8, 3.56, 1.46) # the glass: how wide (radius), how high, from what height
const EYE := 0.95                       # the ring at its top
const ROUND := 128                      # sides of the big circles: at 8 m, 2.4 mm off the true curve
const CELLS := 10                       # coffers along a side, inside the border

static func dome(k: Dictionary) -> void:
	var pl := FK.s(k, "mr_plaster")
	var g := FK.s(k, "mr_gilt")
	var lu := FK.s(k, "mr_lustro")
	F.mitred(pl, DOME.x, DOME.z, [[0.0, 0.0, 0.5], [BORDER, 0.0, 0.5]], COFFER, _down(Vector3.ZERO))
	var cell := (DOME.x - BORDER * 2.0) / CELLS
	for c: Array in _dome_cells():
		match c[1]:
			"coffer": _coffer(k, Vector3(c[0].get_center().x, ceiling_up(0), c[0].get_center().y), cell, cell, "flower" if (int(c[2]) + int(c[3])) % 2 == 0 else "star")
			"flat":
				for poly: PackedVector2Array in c[4]:
					var tris := Geometry2D.triangulate_polygon(poly)
					FK.grp(pl, 0.3)
					for t in range(0, tris.size(), 3):
						var q := []
						for e in 3:
							var p: Vector2 = poly[tris[t + e]]
							q.append([Vector3(p.x, 0.0, p.y), COFFER, p])
						FK.tri(pl, q[0], q[1], q[2], Vector3.DOWN)
	for i in 4:   # between the opening and the border, at the middle of each side: a long blue panel, a star in it
		for sg: float in [-1.0, 1.0]:
			var b := Basis(Vector3.UP, PI * 0.5 * i)
			var xf := Transform3D(b, b * Vector3(sg * cell * 1.3, 0.0, 8.815)) * _down(Vector3.ZERO)
			var left := F.mitred(g, cell * 1.9, 0.7, [[0.0, 0.0, 0.15], [0.012, 0.022, 0.1], [0.034, 0.026, 0.1], [0.05, 0.004, 0.15]], GILT, xf)
			_flat(lu, _box4(-left.x * 0.5, left.x * 0.5, -left.y * 0.5, left.y * 0.5, 0.004).map(func(p: Vector3) -> Vector3: return xf * p), BLUE.lightened(0.06), Vector3.DOWN, 0.2 + 0.1 * i)
			_star(g, xf * Transform3D(Basis(), Vector3(0, 0, 0.004)), 0.25, 0.04, GILT)
			for s2: float in [-1.0, 1.0]:
				_star(g, xf * Transform3D(Basis(), Vector3(s2 * 1.35, 0, 0.004)), 0.13, 0.025, GILT)
	# the ring round the opening, the drum, the shelf the glass stands on: from the top down, so that they look inward
	_lathe(g, [[8.0, 0.2], [7.95, 0.18], [7.935, 0.145], [7.95, 0.11], [7.975, 0.095, true], [7.975, -0.02], [8.01, -0.05, true], [8.09, -0.055], [8.12, -0.03]], ROUND, W.al(GILT, 0.12))
	_lathe(pl, [[8.12, -0.03], [8.24, -0.03]], ROUND, COFFER.lightened(0.15))
	_lathe(g, [[8.24, -0.03], [8.26, -0.045], [8.305, -0.04], [RING, 0.0]], ROUND, W.al(GILT, 0.12))
	_lathe(lu, [[8.0, 1.22], [8.0, 0.2]], ROUND, BLUE)
	_lathe(g, [[GLASS.x + 0.02, 1.5], [7.75, 1.465], [7.73, 1.42], [7.75, 1.375], [7.84, 1.355, true], [7.84, 1.32], [7.91, 1.28, true], [8.0, 1.22]], ROUND, W.al(GILT, 0.12))
	var ribs := 16
	for i in ribs:   # on the drum: a gilt strip under every rib, and between them stars
		var b := Basis(Vector3.UP, -TAU * i / ribs)
		_bar(g, b * Vector3(7.965, 0.72, 0), b * Vector3(-1, 0, 0), b * Vector3(0, 0, 1), Vector3(0.13, 1.08, 0.05), GILT)
		for e: Array in [[0.5, 0.71, 0.24], [0.27, 0.88, 0.11], [0.73, 0.88, 0.11], [0.3, 0.46, 0.08], [0.7, 0.46, 0.08]]:
			var a := Basis(Vector3.UP, -TAU * (i + float(e[0])) / ribs)
			_star(g, Transform3D(Basis(a * Vector3(0, 0, 1), Vector3.UP, a * Vector3(-1, 0, 0)), a * Vector3(7.997, e[1], 0)), e[2], e[2] * 0.16, W.al(GILT, 0.05), float(e[2]) < 0.2)
	# the ribs and the rings between them
	var last := acos(EYE / GLASS.x)
	for i in ribs:
		_bar(g, Basis(Vector3.UP, -TAU * i / ribs) * Vector3(7.72, 1.4, 0), Basis(Vector3.UP, -TAU * i / ribs) * Vector3(-1, 0, 0), Basis(Vector3.UP, -TAU * i / ribs) * Vector3(0, 0, 1), Vector3(0.23, 0.2, 0.21), W.al(GILT, 0.12), true)   # its shoe
		_rib(g, TAU * i / ribs, 0.0, last, 26, 0.17, 0.075, 0.15, W.al(GILT, 0.2))
		_rib(g, TAU * (i + 0.5) / ribs, 0.0, _rings()[3], 14, 0.055, 0.045, 0.058, W.al(GILT, 0.3), true)
	for j in range(1, _rings().size()):
		var th: float = _rings()[j]
		var c := _on_glass(th)
		var n: int = maxi(ceili(PI / sqrt(0.005 / c.x) / 16.0), 2) * 16
		var out := Vector2(-cos(th) / GLASS.x, -sin(th) / GLASS.y).normalized()     # into the hall
		var along := Vector2(-out.y, out.x)
		_lathe(g, [[c.x - along.x * 0.035 - out.x * 0.02, c.y - along.y * 0.035 - out.y * 0.02], [c.x - along.x * 0.03 + out.x * 0.07, c.y - along.y * 0.03 + out.y * 0.07], [c.x + along.x * 0.03 + out.x * 0.07, c.y + along.y * 0.03 + out.y * 0.07, true], [c.x + along.x * 0.035 - out.x * 0.02, c.y + along.y * 0.035 - out.y * 0.02, true], [c.x - along.x * 0.035 - out.x * 0.02, c.y - along.y * 0.035 - out.y * 0.02, true]], n, W.al(GILT, 0.3))
	# the eye: a gilt ring and a rose of glass
	var e0 := _on_glass(last)
	_lathe(g, [[1.08, e0.y], [0.7, e0.y + 0.06], [0.7, e0.y - 0.06, true], [0.74, e0.y - 0.13, true], [0.86, e0.y - 0.16], [1.0, e0.y - 0.13], [1.06, e0.y - 0.04], [1.08, e0.y - 0.0]], 48, W.al(GILT, 0.1))
	var sky := FK.s(k, "mr_sky")
	FK.grp(sky)
	for i in 48:
		var q := []
		for a: float in [TAU * i / 48.0, TAU * (i + 1) / 48.0]:
			q.append([Vector3(cos(a) * 0.72, e0.y + 0.04, sin(a) * 0.72), Color(1, 1, 1, 1.0), Vector2(40.5, 0.02)])
		FK.tri(sky, [Vector3(0, e0.y + 0.09, 0), Color(1, 1, 1, 1.0), Vector2(40.5, 0.9)], q[0], q[1], Vector3.DOWN)
	for i in 8:
		var b := Basis(Vector3.UP, TAU * (i + 0.5) / 8.0)
		_bar(g, b * Vector3(0.4, e0.y + 0.05, 0), Vector3.DOWN, b * Vector3(0, 0, 1), Vector3(0.028, 0.64, 0.09), W.al(GILT, 0.2), true)
	_rosette(g, _down(Vector3(0, e0.y + 0.03, 0)), 0.2, W.al(GILT, 0.1))
	# the glass
	FK.grp(sky)
	var lon := 64
	var rows := []
	var rings := _rings() + [last]
	for j in rings.size() - 1:
		for s in 3:
			rows.append([lerpf(rings[j], rings[j + 1], s / 3.0), j, s / 3.0])
	for r in rows.size():
		var a: Array = rows[r]
		var top: float = rows[r + 1][0] if r + 1 < rows.size() else last
		var halves := 2 if int(a[1]) < 3 else 1
		for i in lon:
			var q := []
			for e: Array in [[a[0], i, a[2]], [top, i, float(a[2]) + 1.0 / 3.0], [top, i + 1, float(a[2]) + 1.0 / 3.0], [a[0], i + 1, a[2]]]:
				var p := _on_glass(e[0])
				var ang := TAU * (int(e[1]) % lon) / lon
				var pane := floorf(i * ribs * halves / float(lon) + 0.0001)
				q.append([Vector3(cos(ang) * p.x, p.y, sin(ang) * p.x), Color(1, 1, 1, 1.0), Vector2(pane + clampf(int(e[1]) * ribs * halves / float(lon) - pane, 0.0001, 0.9999), int(a[1]) + clampf(e[2], 0.0001, 0.9999))])
			var m: Vector3 = q[0][0] + q[2][0]
			FK.quad(sky, q[0], q[1], q[2], q[3], Vector3(-m.x, -1.0, -m.z))
	_dome_back(k)


# The glass seen from the side: a point of it at the angle th (0 at its foot), [out from the middle, up].
static func _on_glass(th: float) -> Vector2:
	return Vector2(cos(th) * GLASS.x, GLASS.z + sin(th) * GLASS.y)


# Where the rings between the ribs lie: angles for _on_glass, the first at its foot.
static func _rings() -> Array:
	return [0.0, 0.27, 0.5, 0.74, 0.98, 1.21]


# A gilt rib up the glass at the angle a, from th0 to th1: w0 wide at its foot, w1 at its top, deep0 into the hall. Closed behind, where it
# shows through the glass from outside. thin: a plain bar.
static func _rib(st: SurfaceTool, a: float, th0: float, th1: float, n: int, w0: float, w1: float, deep0: float, col: Color, thin := false) -> void:
	var side := Vector3(-sin(a), 0, cos(a))
	var line := []
	for i in n + 1:
		var v := float(i) / n
		var th := lerpf(th0, th1, v * (0.86 + 0.14 * v))   # (shorter steps at its foot, where it bends most)
		var p := _on_glass(th)
		var into := Vector2(-cos(th) / GLASS.x, -sin(th) / GLASS.y).normalized()
		var w := lerpf(w0, w1, v) * 0.5
		var deep := deep0 * (1.0 - 0.35 * v * v)
		var c := Vector3(cos(a) * p.x, p.y, sin(a) * p.x)
		var d := Vector3(cos(a) * into.x, into.y, sin(a) * into.x)
		var cut := [c - side * w - d * 0.02, c - side * w * 0.8 + d * deep, c + side * w * 0.8 + d * deep, c + side * w - d * 0.02] if thin \
				else [c - side * w - d * 0.02, c - side * w + d * deep * 0.72, c - side * w * 0.55 + d * deep, c + side * w * 0.55 + d * deep, c + side * w + d * deep * 0.72, c + side * w - d * 0.02]
		line.append([cut, d])
	var m: int = line[0][0].size()
	for f in m:
		FK.grp(st, 0.3)
		for i in n:
			var q := []
			for e: Array in [[i, f], [i + 1, f], [i + 1, f + 1], [i, f + 1]]:
				q.append([line[e[0]][0][e[1] % m], col, Vector2(e[0] * 0.3, e[1] * 0.05)])
			var d: Vector3 = line[i][1]
			var out: Vector3 = ([-side, d, side, -d] if thin else [-side, -side + d * 0.6, d, side + d * 0.6, side, -d])[f]
			FK.quad(st, q[0], q[1], q[2], q[3], out)


# The dome's square ceiling cut into cells: [[where, "coffer" / "flat" / "", column, row, what is left of it beside the ring], ...]
static func _dome_cells() -> Array:
	var out := []
	var cell := (DOME.x - BORDER * 2.0) / CELLS
	var ring := PackedVector2Array()
	for i in ROUND:
		ring.append(Vector2(cos(TAU * i / ROUND), sin(TAU * i / ROUND)) * RING)
	for i in CELLS:
		for j in CELLS:
			var r := Rect2(-DOME.x * 0.5 + BORDER + cell * i, -DOME.z * 0.5 + BORDER + cell * j, cell, cell)
			var near := Vector2(clampf(0.0, r.position.x, r.end.x), clampf(0.0, r.position.y, r.end.y))
			if near.length() >= RING:
				out.append([r, "coffer", i, j, []])
				continue
			var left := Geometry2D.clip_polygons(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), ring)
			if not left.is_empty():
				out.append([r, "flat", i, j, left])
	return out


# The dome from outside, for whoever builds in Creative: a slab with a round hole, the back of the drum. (The glass shows from both sides.)
static func _dome_back(k: Dictionary) -> void:
	var st := FK.s(k, "mr_back")
	var h := DOME.x * 0.5
	var c := CREAM.darkened(0.45)
	var y := 0.5
	var n := 64
	FK.grp(st, 0.3)
	for i in n:   # the slab's top: from the circle out to the square
		var q := []
		for a: float in [TAU * i / n, TAU * (i + 1) / n]:
			var d := Vector2(cos(a), sin(a))
			var e := d * h / maxf(absf(d.x), absf(d.y))
			q.append([[Vector3(d.x * 8.2, y, d.y * 8.2), c, d * 8.2], [Vector3(e.x, y, e.y), c, e]])
		FK.quad(st, q[0][0], q[0][1], q[1][1], q[1][0], Vector3.UP)
	for i in 4:
		var b := Basis(Vector3.UP, PI * 0.5 * i)
		_flat(st, [b * Vector3(-h, 0, h), b * Vector3(h, 0, h), b * Vector3(h, y, h), b * Vector3(-h, y, h)], c, b * Vector3.BACK)
	FK.into(st, Transform3D(), func(s: SurfaceTool) -> void:
		FK.turn(s, [[8.2, y, c], [8.2, 1.42], [8.12, 1.52, c, true], [GLASS.x + 0.02, 1.5, c, true]], n))


# What is solid of it: one shell of triangles, solid from both sides, that runs along everything drawn (the coffers with their steps
# made one), and over it a lid of boxes, in case somebody should ever get through.
static func dome_solids() -> Array:
	var f := PackedVector3Array()
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void: f.append_array([a, b, c, a, c, d])
	var h := DOME.x * 0.5
	var b := h - BORDER
	for i in 4:
		var t := Basis(Vector3.UP, PI * 0.5 * i)
		quad.call(t * Vector3(-h, 0, h), t * Vector3(h, 0, h), t * Vector3(b, 0, b), t * Vector3(-b, 0, b))
	var up := ceiling_up(0)
	for c: Array in _dome_cells():
		if c[1] == "flat":
			for poly: PackedVector2Array in c[4]:
				var tris := Geometry2D.triangulate_polygon(poly)
				for t in tris:
					f.append(Vector3(poly[t].x, 0, poly[t].y))
			continue
		var r: Rect2 = c[0]
		var o := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		var r1 := r.grow(-RIB - 0.01)
		var r2 := r.grow(-RIB - 0.12)
		var at := func(q: Rect2, e: int, y: float) -> Vector3:
			var p: Vector2 = [q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)][e % 4]
			return Vector3(p.x, y, p.y)
		for e in 4:
			quad.call(Vector3(o[e].x, 0, o[e].y), Vector3(o[(e + 1) % 4].x, 0, o[(e + 1) % 4].y), at.call(r1, e + 1, 0.0), at.call(r1, e, 0.0))
			quad.call(at.call(r1, e, 0.0), at.call(r1, e + 1, 0.0), at.call(r2, e + 1, 0.15), at.call(r2, e, 0.15))
			quad.call(at.call(r2, e, 0.15), at.call(r2, e + 1, 0.15), at.call(r2, e + 1, up), at.call(r2, e, up))
		quad.call(at.call(r2, 0, up), at.call(r2, 1, up), at.call(r2, 2, up), at.call(r2, 3, up))
	var line := [Vector2(RING + 0.04, 0.01), Vector2(8.24, -0.03), Vector2(8.05, -0.05), Vector2(7.96, 0.0), Vector2(7.96, 0.17), Vector2(8.0, 0.21), Vector2(8.0, 1.22), Vector2(7.74, 1.36), Vector2(7.74, 1.46), _on_glass(0.0)]
	var last := acos(EYE / GLASS.x)
	for i in range(1, 15):
		line.append(_on_glass(last * i / 14.0))
	line.append(Vector2(0.0, line[-1].y))
	for j in line.size() - 1:
		for i in 64:
			var a0 := TAU * i / 64.0
			var a1 := TAU * (i + 1) / 64.0
			var p: Vector2 = line[j]
			var q: Vector2 = line[j + 1]
			var m := [Vector3(cos(a0) * p.x, p.y, sin(a0) * p.x), Vector3(cos(a1) * p.x, p.y, sin(a1) * p.x), Vector3(cos(a1) * q.x, q.y, sin(a1) * q.x), Vector3(cos(a0) * q.x, q.y, sin(a0) * q.x)]
			f.append_array([m[0], m[1], m[2]])
			if q.x > 0.001:
				f.append_array([m[0], m[2], m[3]])
	for i in 16:   # the ribs, as far as they stand out
		var a := TAU * i / 16.0
		var side := Vector3(-sin(a), 0, cos(a))
		var cut := []
		for s in 11:
			var th := last * s / 10.0
			var p := _on_glass(th)
			var into := Vector2(-cos(th) / GLASS.x, -sin(th) / GLASS.y).normalized() * 0.13 * (1.0 - 0.35 * s * s / 100.0)
			var w := lerpf(0.075, 0.035, s / 10.0)
			var foot := Vector3(cos(a) * p.x, p.y, sin(a) * p.x)
			var edge := foot + Vector3(cos(a) * into.x, into.y, sin(a) * into.x)
			cut.append([foot - side * w, edge - side * w, edge + side * w, foot + side * w])
		for s in 10:
			for e in 3:
				quad.call(cut[s][e], cut[s][e + 1], cut[s + 1][e + 1], cut[s + 1][e])
	var shell := ConcavePolygonShape3D.new()
	shell.backface_collision = true
	shell.set_faces(f)
	var out := [[shell, Vector3.ZERO, false]]
	var r := DOME_R + 0.25
	out.append_array([_solid(-h, h, up + 0.05, 0.6, -h, -r), _solid(-h, h, up + 0.05, 0.6, r, h), _solid(-h, -r, up + 0.05, 0.6, -r, r), _solid(r, h, up + 0.05, 0.6, -r, r),
			_solid(-r - 0.3, r + 0.3, 0.6, 5.2, -r - 0.3, -r), _solid(-r - 0.3, r + 0.3, 0.6, 5.2, r, r + 0.3),
			_solid(-r - 0.3, -r, 0.6, 5.2, -r, r), _solid(r, r + 0.3, 0.6, 5.2, -r, r), _solid(-r - 0.3, r + 0.3, 5.1, 5.4, -r - 0.3, r + 0.3)])
	return out


# ---------------------------------------------------------------- columns

static func column_height(look: int) -> float:
	return [4.0, 8.0][look]


# Blue stucco on a gilt foot, a head of eight leaves. The one under a balcony ends 0.3 m short of its height, where the floor's
# underside is; a plain block goes on into the floor. The tall one goes through it, with a gilt collar over and under.
static func column(k: Dictionary, look: int) -> void:
	var lu := FK.s(k, "mr_pillar")
	var g := FK.s(k, "x_gilt")
	var top := 3.7 if look == 0 else 7.997
	F.board(lu, Vector3(0, 0.075, 0), Vector3(0.78, 0.15, 0.78), STONE, 0, 0.012, 0.0)
	F.board(lu, Vector3(0, 0.172, 0), Vector3(0.7, 0.05, 0.7), STONE.lightened(0.1), 0, 0.012, 0.0)
	var n := 28
	_lathe(g, [[0.33, 0.19], [0.35, 0.21], [0.354, 0.24], [0.342, 0.27], [0.3, 0.283, true], [0.288, 0.31], [0.296, 0.338], [0.318, 0.352, true], [0.316, 0.378], [0.282, 0.392, true], [0.268, 0.44], [0.25, 0.45, true]], n, GILT)
	var a := 0.44
	var b := top - 0.5
	var shaft := []
	for i in 5:   # (a hair fuller below the middle, as columns are)
		var v := i / 4.0
		shaft.append([0.252 + 0.006 * sin(v * PI) - 0.034 * v * v, lerpf(a, b, v)])
	_lathe(lu, shaft, n, BLUE)
	_lathe(g, [[0.214, b - 0.01], [0.238, b + 0.004], [0.238, b + 0.028], [0.214, b + 0.036, true], [0.212, b + 0.06]], n, GILT)
	if look == 1:
		for y: float in [3.6, 4.02]:
			_lathe(g, [[0.23, y], [0.272, y + 0.01], [0.27, y + 0.056], [0.23, y + 0.08, true]], n, GILT)
	# the head: a bell, two rows of leaves on it, a square on top
	var y0 := b + 0.05
	_lathe(g, [[0.21, y0], [0.214, y0 + 0.12], [0.236, y0 + 0.23], [0.31, y0 + 0.32], [0.3, y0 + 0.35, true]], n, W.al(GILT, 0.9))
	for row in 2:
		for i in 8:
			var t := Basis(Vector3.UP, TAU * (i + 0.5 * row) / 8.0)
			_leaf_round(g, t, y0 + 0.004, 0.214, [0.17, 0.155][row], [0.19, 0.325][row], [0.055, 0.12][row], W.al(GILT, 0.05))
	F.board(g, Vector3(0, top - 0.092, 0), Vector3(0.62, 0.036, 0.62), GILT, 0, 0.012, 0.0)
	F.board(lu, Vector3(0, top - 0.037, 0), Vector3(0.69, 0.074, 0.69), PALE, 0, 0.012, 0.0)
	for i in 4:
		var t := Basis(Vector3.UP, PI * 0.5 * i)
		_star(g, Transform3D(t, t * Vector3(0, top - 0.037, 0.345)), 0.034, 0.012, GILT)
	if look == 0:
		F.board(lu, Vector3(0, 3.846, 0), Vector3(0.46, 0.296, 0.46), PALE, 0, 0.006, 0.0)


# A leaf round a column's bell: a keel, its tip bent out and over; its back too, where it leaves the bell.
static func _leaf_round(st: SurfaceTool, turned: Basis, y: float, r: float, wide: float, high: float, curl: float, col: Color) -> void:
	for face: float in [1.0, -1.0]:
		var from := 0 if face > 0.0 else 2
		FK.sheet(st, 5 - from, 4, func(e: int, j: int) -> Array:
			var i := e + from
			var v := i / 5.0
			var f := j / 2.0 - 1.0
			var half: float = wide * 0.5 * [0.7, 0.98, 1.0, 0.86, 0.6, 0.0][i]
			var x := f * half
			var up := high * (v - 0.14 * pow(v, 5.0))
			var out := r + 0.006 + curl * pow(v, 2.6) + 0.02 * (1.0 - absf(f)) * (1.0 - 0.3 * v) - x * x * 0.9
			var rim := absf(f) > 0.9 or i == 5
			return [turned * Vector3(x, y + up, out - (0.0 if face > 0.0 or rim else 0.007)), col, Vector2(x, up)], face < 0.0, 0.4)


static func column_solids(look: int) -> Array:
	var top := 3.7 if look == 0 else 8.0
	var shaft := CylinderShape3D.new()
	shaft.radius = 0.255
	shaft.height = column_height(look)
	var foot := CylinderShape3D.new()
	foot.radius = 0.34
	foot.height = 0.4
	return [_solid(-0.39, 0.39, 0.0, 0.17, -0.39, 0.39), [foot, Vector3(0, 0.2, 0), false], [shaft, Vector3(0, column_height(look) * 0.5, 0), false], _solid(-0.33, 0.33, top - 0.24, top - 0.1, -0.31, 0.31), _solid(-0.345, 0.345, top - 0.11, top, -0.345, 0.345)]


# ---------------------------------------------------------------- small parts (museum_stair.gd uses them too)

# The turn that lays a face looking along +z on a ceiling: it looks down.
static func _down(at: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at)


static func _solid(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> Array:
	var b := BoxShape3D.new()
	b.size = Vector3(x1 - x0, y1 - y0, z1 - z0)
	return [b, Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5, false]


# The rectangle r less `cut`: up to four rectangles.
static func _less(r: Rect2, cut: Rect2) -> Array:
	return W._less(r, cut)


# The four corners of a rectangle that looks along +z.
static func _box4(x0: float, x1: float, y0: float, y1: float, z: float) -> Array:
	return [Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z)]


# A flat face with any number of corners (none turned in), looking along `out`; UV in meters. turned: the grain runs up it.
static func _flat(st: SurfaceTool, pts: Array, col: Color, out: Vector3, seed := 0.3, turned := false) -> void:
	FK.grp(st, seed)
	var q := []
	for p: Vector3 in pts:
		var uv := Vector2(p.x, p.y) if absf(out.z) > 0.7 else (Vector2(p.x, p.z) if absf(out.y) > 0.7 else Vector2(p.z, p.y))
		q.append([p, col, Vector2(uv.y, uv.x) if turned else uv])
	for i in range(1, q.size() - 1):
		FK.tri(st, q[0], q[i], q[i + 1], out)


# A flat stretch r of a wall at z, less `cut`. UV: (place + shift) * fit.
static func _face(st: SurfaceTool, r: Rect2, cut: Rect2, z: float, col: Color, fit := Vector2.ONE, shift := Vector2.ZERO, seed := 0.3) -> void:
	if r.size.y <= 0.001:
		return
	FK.grp(st, seed)
	for e: Rect2 in _less(r, cut):
		var q := []
		for p: Vector2 in [e.position, Vector2(e.end.x, e.position.y), e.end, Vector2(e.position.x, e.end.y)]:
			q.append([Vector3(p.x, p.y, z), col, (p + shift) * fit])
		FK.quad(st, q[0], q[1], q[2], q[3], Vector3.BACK)


# A moulding along a wall at height y, less what `cut` takes: prof [[out from the wall, up, new group?], ...], up its front, then back.
static func _mould(st: SurfaceTool, w: float, y: float, prof: Array, col: Color, cut := Rect2()) -> void:
	var lo := 1e9
	var hi := -1e9
	var all := []
	for p: Array in prof:
		lo = minf(lo, p[1])
		hi = maxf(hi, p[1])
		all.append([p[0], p[1], col.a, p.size() > 2 and p[2]])
	all[all.size() - 1][3] = true
	all.append([prof[0][0], prof[0][1], col.a, true])   # (closed behind: a wall's top shows in Creative)
	for s: Array in W._spans(w, y + lo, y + hi, cut):
		F.run(st, all, s[0], s[1], col, Transform3D(Basis(), Vector3(0, y, HT)))


# A moulding that goes round three sides of something standing `d` proud of a wall between x0 and x1: prof as _mould's, out from the wall.
# l, r: does it go round that side (else it is cut off flat there).
static func _break(st: SurfaceTool, x0: float, x1: float, l: bool, r: bool, d: float, y: float, prof: Array, col: Color) -> void:
	var at := func(i: int, side: int) -> Array:   # side 0 back left, 1 front left, 2 front right, 3 back right
		var o: float = prof[i][0]
		var x := (x0 - (o - d if l else 0.0)) if side < 2 else (x1 + (o - d if r else 0.0))
		return [Vector3(x, y + prof[i][1], HT + (0.0 if side == 0 or side == 3 else o)), col]
	for side in 3:
		if (side == 0 and not l) or (side == 2 and not r):
			continue
		var out: Vector3 = [Vector3.LEFT, Vector3.BACK, Vector3.RIGHT][side]
		FK.grp(st, 0.3)
		var along := 0.0
		for i in prof.size() - 1:
			if i > 0 and prof[i].size() > 2 and prof[i][2]:
				FK.grp(st, 0.3)
			var e := Vector2(prof[i + 1][0] - prof[i][0], prof[i + 1][1] - prof[i][1])
			var next := along + e.length()
			var q := [at.call(i, side), at.call(i, side + 1), at.call(i + 1, side + 1), at.call(i + 1, side)]
			for c in 4:
				q[c].append(Vector2(q[c][0].x if side == 1 else q[c][0].z, along if c < 2 else next))
			FK.quad(st, q[0], q[1], q[2], q[3], out * e.y + Vector3.UP * -e.x)
			along = next
	var poly := PackedVector2Array([Vector2(0.0, prof[0][1])])
	for p: Array in prof:
		if not poly[-1].is_equal_approx(Vector2(p[0], p[1])):
			poly.append(Vector2(p[0], p[1]))
	if poly[-1].x > 0.0001:
		poly.append(Vector2(0.0, poly[-1].y))
	if poly[-1].is_equal_approx(poly[0]):
		poly.remove_at(poly.size() - 1)
	var tris := Geometry2D.triangulate_polygon(poly)
	for sg: float in [-1.0, 1.0]:
		if (sg < 0.0 and l) or (sg > 0.0 and r):
			continue
		FK.grp(st, 0.3)
		for t in range(0, tris.size(), 3):
			var q := []
			for e in 3:
				var p := poly[tris[t + e]]
				q.append([Vector3(x0 if sg < 0.0 else x1, y + p.y, HT + p.x), col, p])
			FK.tri(st, q[0], q[1], q[2], Vector3(sg, 0, 0))


# Something round about the y axis: prof [[radius, height, new group?], ...]. Traced upward it looks outward; traced from
# the top down it looks inward and, going out, down. UV: meters round it (there and back again, so that no seam shows), meters along.
static func _lathe(st: SurfaceTool, prof: Array, n: int, col: Color) -> void:
	var along := 0.0
	var r0: float = prof[0][0]
	FK.grp(st, 0.37)
	for i in prof.size() - 1:
		if i > 0 and prof[i].size() > 2 and prof[i][2]:
			FK.grp(st, 0.37)
		var a: Array = prof[i]
		var b: Array = prof[i + 1]
		var d := Vector2(b[0] - a[0], b[1] - a[1])
		var next := along + d.length()
		var face := Vector2(d.y, -d.x)   # (going up: outward; going down: inward; going out: down)
		for j in n:
			var q := []
			for e: Array in [[a, j, along], [a, j + 1, along], [b, j + 1, next], [b, j, next]]:
				var ang := TAU * (int(e[1]) % n) / n
				q.append([Vector3(cos(ang) * e[0][0], e[0][1], sin(ang) * e[0][0]), col, Vector2(absf(float(e[1]) / n - 0.5) * TAU * r0, e[2])])
			var m := TAU * (j + 0.5) / n
			FK.quad(st, q[0], q[1], q[2], q[3], Vector3(cos(m) * face.x, face.y, sin(m) * face.x))
		along = next


# A bar lying on a face that looks along `out`, `side` across it: s = how wide (across), how long, how high. 10 triangles, and 2 for its back.
static func _bar(st: SurfaceTool, at: Vector3, out: Vector3, side: Vector3, s: Vector3, col: Color, back := false) -> void:
	var long := out.cross(side).normalized()
	var h := s * 0.5
	var p := func(a: float, b: float, c: float) -> Array: return [at + side * a * h.x + long * b * h.y + out * c * h.z, col, Vector2(b * h.y, a * h.x)]
	FK.grp(st, 0.2)
	FK.quad(st, p.call(-1, -1, 1), p.call(1, -1, 1), p.call(1, 1, 1), p.call(-1, 1, 1), out)
	if back:
		FK.grp(st, 0.2)
		FK.quad(st, p.call(-1, -1, -1), p.call(1, -1, -1), p.call(1, 1, -1), p.call(-1, 1, -1), -out)
	for sg: float in [-1.0, 1.0]:
		FK.grp(st, 0.2)
		FK.quad(st, p.call(sg, -1, -1), p.call(sg, 1, -1), p.call(sg, 1, 1), p.call(sg, -1, 1), side * sg)
		FK.grp(st, 0.2)
		FK.quad(st, p.call(-1, sg, -1), p.call(1, sg, -1), p.call(1, sg, 1), p.call(-1, sg, 1), long * sg)
