# The corner shop (hollow_buildings.gd kind "shop"), its detail pass (Ted, Dec 6, note 42: "full detail TLC... ceiling,
# roof, floor tiles..."). The same 10 x 8 m plan, the open front bay and the back door as before; the right-hand
# doorway is gone (his word). Outside: worn stucco on a brick base, a stepped false front over the cornice that carries
# the name board (the map's "sign": the white panel's words), a low corrugated-tin roof behind it (note 25), gutters and
# downpipes, the striped awning with a scalloped edge, a roll-down steel shutter over the bay (its drum, rails and
# floor locks inside), the back door propped wide open on a brick. Inside: chequered tiles, beadboard to the dado,
# a pressed-tin ceiling, the counter with a brass till and a dial scale, wall shelving and a double-sided gondola
# (shelves for the map's props), a stack of shopping baskets, pictures and posters, pendant lamps. Every window is
# glazed; the left and front ones stand wide open (an angel can climb out of either), the right one is shut.
extends RefCounted

const K = preload("res://scripts/house_kit.gd")
const MS = preload("res://scripts/music_store.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")

const W := 10.0
const D := 8.0
const H := 4.3
const T := 0.25
const FLOOR := 0.15
const WALL := ["#7e8fb0", "#e9d3a0", "#d98a7a", "#8cc0a0"]
const AWN := ["#2f9a7e", "#c8443a", "#3a68b8", "#8a4fb0"]
const TILES := [["#ece8de", 0.16], ["#e8dfc8", 0.42], ["#eeeae2", 0.3], ["#e4e0d2", 0.2]]   # [colour, how dark the other tile is]
const CREAM := Color(0.95, 0.93, 0.87)
const SIGN_DEFAULT := "Corner Shop"
const SIGN_MAX := 24
const BAY := [-1.4, 5.2, 2.95]      # the open front: middle x, width, top
const BACK_DOOR := [2.8, 1.7, 2.65]
# [side, u, width, sill, head, 0 shut / 1 wide open / 2 ajar]
const WINDOWS := [["front", 3.4, 1.6, 0.9, 2.5, 1], ["left", 0.0, 1.4, 1.0, 2.5, 1], ["right", -1.8, 1.4, 0.9, 2.5, 0]]
const PITCH := 0.22
const EAVE := 0.19      # the roof's underside clears the walls' tops by this at the wall line
const SHELF := [-4.6, 0.4]       # the wall shelving along the back: x from, to
const GONDOLA := [-2.3, -0.5, 0.55, 1.15]   # x0, x1, z0, z1
const COUNTER_TOP := 1.18


static func clean_sign(s: String) -> String:
	var out := ""
	for ch in s:
		var c := ch.unicode_at(0)
		if c >= 32 and c != 127 and not ch in ["\\", "{", "}", "|"]:
			out += ch
	return out.strip_edges().substr(0, SIGN_MAX)


static func ops(HB) -> Dictionary:
	var o := {
		"front": [HB._op(BAY[0], BAY[1], FLOOR, BAY[2], "wide")],
		"right": [],
		"left": [],
		"back": [HB._op(BACK_DOOR[0], BACK_DOOR[1], FLOOR, BACK_DOOR[2], "door")],
	}
	for w: Array in WINDOWS:
		o[w[0]].append(HB._op(w[1], w[2], w[3], w[4]))
	return o


static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var hw := W * 0.5
	var hd := D * 0.5
	var wall := Color(WALL[look])
	var awn := Color(AWN[look])
	var white := CREAM
	var op := ops(HB)
	b.shell(MS.PLASTERW, W, D, 0.0, H, op, wall, white, null, true, T, true, MS.PAINT)
	b.shell(MS.BRICKW, W + 0.1, D + 0.1, 0.0, 0.6, op, Color("#8a5a4a"), white, null, false, 0.24, false)
	b.shell(HB.STONE, W + 0.14, D + 0.14, 0.6, 0.68, MS._wider(op, 0.36), Color("#b4afa4"), white, null, false, 0.23, false)
	for w: Array in WINDOWS:
		if w[5] == 0:
			K.shut_window(b, W, D, w)
	# pilasters at the corners and either side of the bay, capped under the cornice
	for px: float in [-hw + 0.2, -4.35, 1.55, hw - 0.2]:
		var ptop := H - 0.42 if absf(px) > 4.5 else 3.24   # (the bay's two stop under the name board)
		b.ab(MS.PAINT, Vector3(px - 0.17, 0.69, hd + 0.005), Vector3(px + 0.17, ptop, hd + 0.09), white, false)
		b.ab(MS.PAINT, Vector3(px - 0.22, ptop, hd - 0.02), Vector3(px + 0.22, ptop + 0.1, hd + 0.16), white.darkened(0.06), false)
	# ---- the top: a pressed-tin ceiling (the slab you bump into), the cornice, a stepped false front at the street
	b.ab(K.PRESSED, Vector3(-hw + T, H - 0.25, -hd + T), Vector3(hw - T, H - 0.05, hd - T), Color("#e9e3d3"))
	b.shell(MS.PAINT, W + 0.3, D + 0.3, H - 0.3, H + 0.05, {}, white, white, null, false, T + 0.15, false)
	var top := H + 0.05
	var ridge := H + EAVE + hw * PITCH
	for st: Array in [[-hw, -3.4, top + 0.62], [-3.4, 3.4, top + 1.05], [3.4, hw, top + 0.62]]:
		b.ab(MS.PLASTERW, Vector3(st[0], top, hd - T), Vector3(st[1], st[2], hd), wall)
	b.ab(MS.PLASTERW, Vector3(-1.8, top + 1.05, hd - T), Vector3(1.8, ridge + 0.32, hd), wall)
	# copings on each step, a hair proud of the wall each way, and stepped down the ends
	for st: Array in [[-hw - 0.06, -3.4 + 0.03, top + 0.62], [-3.4 - 0.05, -1.8 + 0.02, top + 1.05], [-1.8 - 0.07, 1.8 + 0.07, ridge + 0.32],
			[1.8 - 0.02, 3.4 + 0.05, top + 1.05], [3.4 - 0.03, hw + 0.06, top + 0.62]]:
		b.ab(MS.PAINT, Vector3(st[0], st[2], hd - T - 0.06), Vector3(st[1], float(st[2]) + 0.09, hd + 0.07), white, false)
	# ---- the tin roof: ridge front to back, eaves over the side walls, tucked in behind the false front
	var th := 0.1
	var e_out := 0.35
	var ey := H + EAVE + th / cos(atan(PITCH)) - e_out * PITCH
	var zb0 := -hd - 0.3
	var zf0 := hd - T - 0.004
	for sx: float in [-1.0, 1.0]:
		var zb := zb0 - (0.012 if sx > 0.0 else 0.0)   # (the two slopes' ends a hair apart where they meet)
		var zf := zf0 - (0.01 if sx > 0.0 else 0.0)
		K.prism(b, K.TIN, [Vector3(sx * (hw + e_out), ey, zb), Vector3(sx * (hw + e_out), ey, zf), Vector3(0, ridge + th / cos(atan(PITCH)), zf), Vector3(0, ridge + th / cos(atan(PITCH)), zb)], th, Color("#b3b6b8"))
	# the back gable under it (a pentagon, so the roof meets it all along), and the side walls carried up to the roof
	K.prism(b, MS.PLASTERW, [Vector3(-hw, top, -hd + T), Vector3(hw, top, -hd + T), Vector3(hw, H + EAVE, -hd + T), Vector3(0, ridge, -hd + T), Vector3(-hw, H + EAVE, -hd + T)], T, wall, true, Vector3.BACK)
	for sx: float in [-1.0, 1.0]:
		b.ab(MS.PLASTERW, Vector3(minf(sx * hw, sx * (hw - T)), top, -hd + T + 0.001), Vector3(maxf(sx * hw, sx * (hw - T)), H + EAVE, hd - T), wall)
	# the name board on the false front: a moulded board, its white panel (the words are dress()'s)
	b.ab(HB.TIMBER, Vector3(-4.2, 3.4, hd), Vector3(4.2, 3.92, hd + 0.14), awn.darkened(0.35), false)
	b.ab(MS.PAINT, Vector3(-4.26, 3.36, hd + 0.01), Vector3(4.26, 3.42, hd + 0.17), awn.darkened(0.5), false)
	b.ab(MS.PAINT, Vector3(-4.26, 3.9, hd + 0.01), Vector3(4.26, 3.96, hd + 0.17), awn.darkened(0.5), false)
	b.ab(HB.TRIM, Vector3(-3.0, 3.54, hd + 0.1), Vector3(3.0, 3.78, hd + 0.17), white, false)
	# ---- the floor: glazed tiles, chequered; steps at the bay and the back door
	var tc: Array = TILES[look]
	b.ab(K.TILE, Vector3(-hw + T, 0.0, -hd + T), Vector3(hw - T, FLOOR, hd - T), Color(tc[0], tc[1]))
	HB._step(b, BAY[0], hd, 5.6, Color("#b7b2a8"))
	b.ab(HB.PAVED, Vector3(BACK_DOOR[0] - 1.1, 0.0, -hd - 0.6), Vector3(BACK_DOOR[0] + 1.1, 0.1, -hd), Color("#a9a49a"))
	# the awning's slope you land on (the cloth is dress()'s)
	var slope := Vector3(0, 2.7 - 3.3, 1.5)
	var nrm := Vector3.RIGHT.cross(slope.normalized())
	if nrm.y < 0.0:
		nrm = -nrm
	b.cbox(Vector3(-1.4, 3.0, hd + 0.75), Vector3(6.0, 0.06, slope.length()), Basis(Vector3.RIGHT, nrm, Vector3.RIGHT.cross(nrm)))
	_inside(b, HB, look, op)
	# the back door, propped wide open outside on a brick (dress() draws it; this is what you bump into)
	var hx: float = BACK_DOOR[0] - BACK_DOOR[1] * 0.5 + 0.03
	var dbas := Basis(Vector3.UP, deg_to_rad(-12.0))
	b.cbox(Vector3(hx, FLOOR, -hd) + dbas * Vector3(-0.8, 1.1, -0.1), Vector3(1.62, 2.2, 0.05), dbas)


static func _inside(b, HB, look: int, op: Dictionary) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var trim := CREAM
	# linings: plaster above beadboard, a dado rail, a skirting, a crown moulding (as the bakery's)
	b.shell(HB.PLASTER, W - T * 2.0 + 0.012, D - T * 2.0 + 0.012, FLOOR + 0.01, H - 0.27, MS._wider(op, 0.06), Color("#efe7d6"), trim, null, false, 0.012, false)
	b.shell(K.BEAD, W - T * 2.0 + 0.03, D - T * 2.0 + 0.03, FLOOR - 0.02, 1.05, MS._wider(op, 0.1), Color(WALL[look]).lightened(0.25), trim, null, false, 0.036, false)
	b.shell(MS.PAINT, W - T * 2.0, D - T * 2.0, 1.05, 1.11, MS._wider(op, 0.12), trim, trim, null, false, 0.05, false)
	b.shell(MS.PAINT, W - T * 2.0 + 0.05, D - T * 2.0 + 0.05, FLOOR - 0.01, FLOOR + 0.15, MS._wider(op, 0.14), Color(WALL[look]).darkened(0.35), trim, null, false, 0.065, false)
	b.shell(MS.PAINT, W - T * 2.0 + 0.04, D - T * 2.0 + 0.04, H - 0.42, H - 0.252, {}, trim, trim, null, false, 0.07, false)
	# the counter: beadboard sides, a plinth, a thick top (L-shaped; the till and the scale on it are dress()'s)
	var wood := Color("#8a5e3a")
	var body := Color(WALL[look]).darkened(0.25)
	b.ab(K.BEAD, Vector3(-3.6, FLOOR + 0.1, -0.9), Vector3(0.6, COUNTER_TOP - 0.06, -0.3), body)
	b.ab(K.BEAD, Vector3(0.6, FLOOR + 0.1, -0.9), Vector3(1.2, COUNTER_TOP - 0.06, 1.6), body)
	b.ab(HB.TIMBER, Vector3(-3.58, FLOOR, -0.88), Vector3(1.17, FLOOR + 0.1, -0.33), wood.darkened(0.4), false)
	b.ab(HB.TIMBER, Vector3(0.62, FLOOR, -0.318), Vector3(1.17, FLOOR + 0.1, 1.57), wood.darkened(0.4), false)
	b.ab(HB.TIMBER, Vector3(-3.7, COUNTER_TOP - 0.06, -0.98), Vector3(1.3, COUNTER_TOP, -0.22), wood, false)
	b.ab(HB.TIMBER, Vector3(0.58, COUNTER_TOP - 0.06, -0.208), Vector3(1.3, COUNTER_TOP, 1.7), wood.darkened(0.04), false)
	b.solid(Vector3(-3.7, COUNTER_TOP - 0.06, -0.98), Vector3(1.3, COUNTER_TOP, -0.22))
	b.solid(Vector3(0.58, COUNTER_TOP - 0.06, -0.22), Vector3(1.3, COUNTER_TOP, 1.7))
	# the wall shelving: uprights, five shelves with lips (each one its own to stand props on), a beadboard back,
	# a cornice on top
	var sz0 := -hd + T + 0.042
	var sz1 := sz0 + 0.45
	var dark := Color("#5e4028")
	b.ab(K.BEAD, Vector3(SHELF[0] + 0.02, FLOOR + 0.17, sz0), Vector3(SHELF[1] - 0.02, 2.4, sz0 + 0.02), Color("#d9cdb4"), false)
	for x: float in [SHELF[0], -2.95, -1.3, SHELF[1] - 0.06]:
		b.ab_solid(HB.TIMBER, Vector3(x, FLOOR, sz0 + 0.024), Vector3(x + 0.06, 2.42, sz1), dark)
	for sy: float in [0.3, 0.8, 1.3, 1.8, 2.3]:
		b.ab(HB.TIMBER, Vector3(SHELF[0] + 0.07, sy - 0.04, sz0 + 0.032), Vector3(SHELF[1] - 0.07, sy, sz1 - 0.01), Color("#a27a52"), false)
		b.ab(HB.TIMBER, Vector3(SHELF[0] + 0.07, sy - 0.05, sz1 - 0.01), Vector3(SHELF[1] - 0.07, sy + 0.025, sz1 + 0.012), dark.lightened(0.1), false)
		b.solid(Vector3(SHELF[0], sy - 0.04, sz0), Vector3(SHELF[1], sy, sz1))
	b.ab(HB.TIMBER, Vector3(SHELF[0] - 0.04, 2.42, sz0 + 0.02), Vector3(SHELF[1] + 0.04, 2.52, sz1 + 0.05), dark, false)
	# the gondola: a double-sided island of three shelves, a solid spine (a cover to hide behind)
	var g := GONDOLA
	var gm: float = (g[2] + g[3]) * 0.5
	b.ab(K.BEAD, Vector3(g[0] + 0.05, FLOOR, gm - 0.04), Vector3(g[1] - 0.05, 1.42, gm + 0.04), Color("#d9cdb4"))
	for x: float in [g[0], g[1] - 0.05]:
		b.ab_solid(MS.PAINT, Vector3(x, FLOOR, g[2]), Vector3(x + 0.05, 1.46, g[3]), Color(AWN[look]).darkened(0.2))
	for sy: float in [0.3, 0.78, 1.26]:
		for sz: float in [-1.0, 1.0]:
			var z0 := gm + sz * 0.045
			var z1 := gm + sz * 0.3
			b.ab(HB.TIMBER, Vector3(g[0] + 0.06, sy - 0.035, minf(z0, z1)), Vector3(g[1] - 0.06, sy, maxf(z0, z1)), Color("#a27a52"), false)
			b.solid(Vector3(g[0] + 0.05, sy - 0.035, minf(z0, z1)), Vector3(g[1] - 0.05, sy, maxf(z0, z1)))
	# produce bins by the front: three slatted crates on a stepped stand, tipped toward the street
	for i in 3:
		var x := -4.35 + i * 0.78
		b.ab(HB.TIMBER, Vector3(x - 0.36, FLOOR, 1.3), Vector3(x + 0.36, 0.42, 2.0), dark.lightened(0.15))
		b.ab(HB.BOARDS, Vector3(x - 0.34, 0.42, 1.34), Vector3(x + 0.34, 0.62, 1.96), Color("#b08a5a"))
	# the roll-down shutter's drum over the bay, inside (dress() draws its rails and bar)
	var bx0: float = BAY[0] - BAY[1] * 0.5
	var bx1: float = BAY[0] + BAY[1] * 0.5
	b.ab(HB.IRON, Vector3(bx0 - 0.12, BAY[2] + 0.02, hd - T - 0.34), Vector3(bx1 + 0.12, BAY[2] + 0.46, hd - T - 0.045), Color("#6d7174"))


# ---------------------------------------------------------------- the fine work

static var _cache := {}
static var _signs := {}


static func dress(root: Node3D, look: int, sign = null) -> void:
	look = clampi(look, 0, 3)
	if not _cache.has(look):
		var k := {}
		var frame := CREAM
		for w: Array in WINDOWS:
			K.window(k, W, D, w, frame, Vector2i(2, 4))
		_awning(k, look)
		_shutter(k)
		_back_door(k, look)
		_till(k)
		_scale(k)
		_baskets(k, look)
		_lamps(k)
		_outside(k, look)
		var hw := W * 0.5
		var hd := D * 0.5
		K.picture(k, Vector3(-hw + T + 0.06, 2.05, -2.3), Vector3.RIGHT, 0.7, 0.9, 2, Color("#3a2a1c"))
		K.picture(k, Vector3(-hw + T + 0.06, 2.0, 2.2), Vector3.RIGHT, 0.9, 0.65, 0, Color("#c7a053"))
		K.picture(k, Vector3(hw - T - 0.06, 2.0, 1.1), Vector3.LEFT, 1.0, 0.7, 5, Color("#3a2a1c"))
		K.picture(k, Vector3(hw - T - 0.06, 2.1, 2.85), Vector3.LEFT, 0.45, 0.6, 6, Color("#7a5230"))
		K.picture(k, Vector3(-3.3, 3.15, -hd + T + 0.06), Vector3.BACK, 0.8, 0.55, 1, Color("#c7a053"))
		K.picture(k, Vector3(-1.2, 3.15, -hd + T + 0.06), Vector3.BACK, 0.6, 0.6, 7, Color("#3a2a1c"))
		K.picture(k, Vector3(4.3, 2.0, -hd + T + 0.06), Vector3.BACK, 0.48, 0.7, 4, Color("#7a5230"))
		_cache[look] = K.commit(k)
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[look]
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	var text := SIGN_DEFAULT if sign == null else clean_sign(str(sign))
	if text != "":
		var key := "%d|%s" % [look, text]
		if not _signs.has(key):
			if _signs.size() > 64:
				_signs.clear()
			var TF = load("res://scripts/town_fronts.gd")
			var k2 := {}
			var st := K.s(k2, "gloss")
			TF._text_flat(st, text, Vector3(0.0, 3.585, D * 0.5 + 0.181), 0.15, 5.6, Color(AWN[look]).darkened(0.45), 0.35)
			_signs[key] = K.commit(k2)
		var sm := MeshInstance3D.new()
		sm.name = "SignText"
		sm.mesh = _signs[key]
		sm.set_meta("no_collide", true)
		root.add_child(sm)
	K.light(root, Vector3(-1.8, 3.5, 1.4), Color(1.0, 0.9, 0.72), 0.7, 6.0)
	K.light(root, Vector3(2.4, 3.5, -1.6), Color(1.0, 0.9, 0.72), 0.6, 6.0)


# The awning: striped cloth with a little sag, a scalloped valance, iron arms.
static func _awning(k: Dictionary, look: int) -> void:
	var st := K.s(k, "cloth")
	var hd := D * 0.5
	var hi := 3.3
	var lo := 2.7
	var out := 1.5
	var stripe := Color(AWN[look])
	var n := 16
	var x0 := -4.4
	var wd := 6.0 / n
	var at := func(x: float, f: float) -> Vector3:
		return Vector3(x, lerpf(hi, lo, f) - sin(f * PI) * 0.05, hd + 0.03 + out * f)
	for i in n:
		var col := stripe if i % 2 == 0 else CREAM
		var xa := x0 + i * wd
		var xb := xa + wd
		P.grp(st)
		for s in 4:
			CP._quad(st, at.call(xa, s / 4.0), at.call(xb, s / 4.0), at.call(xb, (s + 1) / 4.0), at.call(xa, (s + 1) / 4.0), col, Vector3.UP)
		var t0: Vector3 = at.call(xa, 1.0)
		var t1: Vector3 = at.call(xb, 1.0)
		var pts := []
		for s in 7:
			var u := s / 6.0
			pts.append(t0.lerp(t1, u) + Vector3(0, -0.16 - sin(u * PI) * 0.1, 0))
		for s in 6:
			CP._quad(st, t0.lerp(t1, s / 6.0), t0.lerp(t1, (s + 1) / 6.0), pts[s + 1], pts[s], col, Vector3.BACK)
	P.grp0(st)
	# the side cheeks: a triangle of cloth each end
	for x: float in [x0, x0 + 6.0]:
		var a: Vector3 = at.call(x, 0.0)
		var c: Vector3 = at.call(x, 1.0)
		CP._tri(st, a, c, Vector3(x, lo, hd + 0.03), stripe, Vector3.RIGHT)
	var iron := K.s(k, "iron")
	for x: float in [x0 + 0.05, -1.4, x0 + 5.95]:
		P.tube(iron, [Vector3(x, 2.45, hd + 0.02), Vector3(x, 2.65, hd + out * 0.55), Vector3(x, lo - 0.03, hd + out - 0.02)], 0.016, Color(0.14, 0.14, 0.15), 6)
		P.hbox(iron, Vector3(x, 2.45, hd + 0.015), Vector3(0.08, 0.12, 0.02), Color(0.14, 0.14, 0.15))
	# the roller bar the cloth winds on, in its bracket under the board
	P.tube(iron, [Vector3(x0, hi + 0.04, hd + 0.06), Vector3(x0 + 6.0, hi + 0.04, hd + 0.06)], 0.035, Color(0.3, 0.3, 0.31), 10)


# The roll-down shutter over the bay: rolled up into its drum (build()), its two guide channels down the jambs, the
# bottom bar just showing under the drum with its pull handles, padlock staples in the floor, the hook pole.
static func _shutter(k: Dictionary) -> void:
	var steel := K.s(k, "steel")
	var hd := D * 0.5
	var z := hd - T - 0.06
	var x0: float = BAY[0] - BAY[1] * 0.5
	var x1: float = BAY[0] + BAY[1] * 0.5
	var grey := Color(0.5, 0.52, 0.54)
	for x: float in [x0 - 0.03, x1 + 0.03]:
		P.hbox(steel, Vector3(x, (FLOOR + BAY[2]) * 0.5 + 0.02, z), Vector3(0.07, BAY[2] - FLOOR + 0.04, 0.07), grey)
		P.hbox(steel, Vector3(x, (FLOOR + BAY[2]) * 0.5 + 0.02, z - 0.04), Vector3(0.02, BAY[2] - FLOOR, 0.02), grey.darkened(0.4))
	# the lowest slats and the bottom bar, hanging just below the drum
	for i in 3:
		P.hbox(steel, Vector3((x0 + x1) * 0.5, BAY[2] - 0.02 - i * 0.07, z), Vector3(x1 - x0 + 0.05, 0.065, 0.02), grey.lightened(0.05 * (i % 2)))
	P.hbox(steel, Vector3((x0 + x1) * 0.5, BAY[2] - 0.24, z), Vector3(x1 - x0 + 0.04, 0.05, 0.05), grey.darkened(0.2))
	for x: float in [x0 + 1.2, x1 - 1.2]:
		P.tube(steel, [Vector3(x - 0.08, BAY[2] - 0.27, z + 0.03), Vector3(x - 0.08, BAY[2] - 0.33, z + 0.05), Vector3(x + 0.08, BAY[2] - 0.33, z + 0.05), Vector3(x + 0.08, BAY[2] - 0.27, z + 0.03)], 0.008, Color(0.2, 0.2, 0.21), 6)
	# the drum's end plates and their bolts
	for x: float in [x0 - 0.13, x1 + 0.13]:
		P.hbox(steel, Vector3(x, BAY[2] + 0.24, hd - T - 0.19), Vector3(0.012, 0.46, 0.31), Color(0.38, 0.4, 0.42))
		for o: Vector2 in [Vector2(0.15, 0.1), Vector2(-0.15, 0.1), Vector2(0.15, -0.1), Vector2(-0.15, -0.1)]:
			P.hbox(steel, Vector3(x + signf(x) * 0.008, BAY[2] + 0.24 + o.y * 1.6, hd - T - 0.19 + o.x * 0.8), Vector3(0.01, 0.02, 0.02), Color(0.25, 0.25, 0.26))
	# floor staples for the padlocks
	for x: float in [x0 + 0.5, x1 - 0.5]:
		P.tube(steel, [Vector3(x - 0.05, FLOOR, z), Vector3(x - 0.05, FLOOR + 0.06, z), Vector3(x + 0.05, FLOOR + 0.06, z), Vector3(x + 0.05, FLOOR, z)], 0.008, Color(0.25, 0.25, 0.26), 6)
		P.hbox(steel, Vector3(x, FLOOR + 0.002, z), Vector3(0.16, 0.006, 0.08), Color(0.3, 0.3, 0.31))
	# the hook pole, leaning in the corner by the bay
	var foot := Vector3(x0 - 0.35, FLOOR + 0.01, hd - T - 0.5)
	var tip := Vector3(x0 - 0.12, 2.1, hd - T - 0.12)
	P.tube(K.s(k, "paint"), [foot, tip], 0.014, Color(0.45, 0.3, 0.18), 6)
	P.tube(steel, [tip, tip + Vector3(0, 0.12, 0), tip + Vector3(0.05, 0.16, 0.0), tip + Vector3(0.08, 0.1, 0.0)], 0.006, Color(0.2, 0.2, 0.21), 6)


# The back door: a four-panel door with a glazed top, swung right round outside and held there on a brick.
static func _back_door(k: Dictionary, look: int) -> void:
	var hd := D * 0.5
	var hx: float = BACK_DOOR[0] - BACK_DOOR[1] * 0.5 + 0.03
	var bas := Basis(Vector3.UP, deg_to_rad(-12.0))
	var o := Vector3(hx, FLOOR + 0.01, -hd)
	var paint := K.s(k, "paint")
	var col := Color(AWN[look]).darkened(0.3)
	var lw := 1.62
	var lh := 2.46
	var c := func(x: float, y: float, z: float) -> Vector3:
		return o + bas * Vector3(-x, y, -0.1 + z)
	P.hbox(paint, c.call(lw * 0.5, lh * 0.5, 0.0), Vector3(lw, lh, 0.045), col, bas)
	# raised panels both faces, the glazing up top
	for fz: float in [-1.0, 1.0]:
		for p: Array in [[0.4, 0.42, 0.55, 0.62], [1.2, 0.42, 0.55, 0.62], [0.4, 1.15, 0.55, 0.6], [1.2, 1.15, 0.55, 0.6]]:
			P.hbox(paint, c.call(p[0], p[1], fz * 0.026), Vector3(p[2], p[3], 0.012), col.lightened(0.06), bas)
		P.hbox(paint, c.call(lw * 0.5, 1.95, fz * 0.026), Vector3(lw - 0.2, 0.06, 0.014), col.darkened(0.1), bas)
	# the glazed top: dark panes both faces, glazing bars over them
	var gloss := K.s(k, "gloss")
	for fz: float in [-1.0, 1.0]:
		P.hbox(gloss, c.call(lw * 0.5, 2.0, fz * 0.025), Vector3(1.3, 0.62, 0.008), Color(0.2, 0.26, 0.3), bas)
		for i in range(1, 4):
			P.hbox(paint, c.call(lw * 0.5 - 0.65 + 1.3 * i / 4.0, 2.0, fz * 0.031), Vector3(0.025, 0.62, 0.012), col, bas)
	var brass := K.s(k, "brass")
	P.lathe(brass, [[0.0, 0.0, Color(0.78, 0.62, 0.3)], [0.03, 0.0], [0.03, 0.02], [0.018, 0.05], [0.0, 0.06]], c.call(lw - 0.1, 1.0, 0.03), 10)
	for y: float in [0.3, 1.2, 2.2]:
		P.hbox(K.s(k, "iron"), Vector3(hx + 0.0, FLOOR + y, -hd - 0.03), Vector3(0.05, 0.1, 0.06), Color(0.15, 0.15, 0.16))
	# the brick that holds it, and the door's frame lining inside is the wall's own trim
	var tipx: Vector3 = c.call(lw + 0.13, 0.0, -0.02)
	P.hbox(K.s(k, "paint"), Vector3(tipx.x, 0.035 + 0.0, tipx.z), Vector3(0.22, 0.07, 0.11), Color(0.6, 0.3, 0.22), Basis(Vector3.UP, 0.3))


# The till: a brass cash register, its keys facing the clerk (-z), the tally flags and the drawer.
static func _till(k: Dictionary) -> void:
	var brass := K.s(k, "gilt")
	var gloss := K.s(k, "gloss")
	var at := Vector3(-0.6, COUNTER_TOP + 0.004, -0.6)
	var bc := Color(0.82, 0.64, 0.32)
	P.hbox(brass, at + Vector3(0, 0.06, 0), Vector3(0.46, 0.12, 0.5), bc)                 # the drawer box
	P.hbox(gloss, at + Vector3(0, 0.06, -0.252), Vector3(0.3, 0.05, 0.006), Color(0.12, 0.1, 0.08))  # its pull
	var kb := Basis(Vector3.RIGHT, deg_to_rad(28.0))
	P.hbox(brass, at + Vector3(0, 0.19, -0.05), Vector3(0.44, 0.16, 0.38), bc.darkened(0.08), kb)
	for r in 4:
		for c in 6:
			var kp := at + Vector3(-0.17 + c * 0.068, 0.19, -0.05) + kb * Vector3(0, 0.085, -0.13 + r * 0.085)
			P.lathe(gloss, [[0.0, 0.0, Color(0.95, 0.93, 0.86) if r > 0 else Color(0.85, 0.2, 0.15)], [0.02, 0.0], [0.02, 0.012], [0.0, 0.014]], kp, 8)
			P.tube(brass, [kp - kb.y * 0.04, kp], 0.004, bc.darkened(0.3), 4)
	# the tower with its window of tally flags, a scrolled crest
	P.hbox(brass, at + Vector3(0, 0.36, 0.15), Vector3(0.44, 0.22, 0.18), bc)
	P.hbox(gloss, at + Vector3(0, 0.37, 0.242), Vector3(0.34, 0.1, 0.004), Color(0.1, 0.1, 0.1))
	for i in 3:
		P.hbox(gloss, at + Vector3(-0.1 + i * 0.1, 0.37, 0.246), Vector3(0.07, 0.06, 0.003), Color(0.96, 0.95, 0.9))
	P.lathe(brass, [[0.0, 0.0, bc], [0.2, 0.0], [0.2, 0.03], [0.12, 0.08], [0.0, 0.1]], at + Vector3(0, 0.47, 0.15), 16, Vector2(1.0, 0.4))
	# the crank on its side
	P.tube(brass, [at + Vector3(0.23, 0.1, 0.05), at + Vector3(0.29, 0.1, 0.05), at + Vector3(0.29, 0.2, 0.08)], 0.01, bc.darkened(0.1), 6)
	P.lathe(gloss, [[0.0, 0.0, Color(0.15, 0.1, 0.06)], [0.015, 0.0], [0.015, 0.06], [0.0, 0.07]], at + Vector3(0.29, 0.2, 0.08), 8)


# A dial scale on the counter's end: a white enamel body, the round dial with its needle, the steel pan on top.
static func _scale(k: Dictionary) -> void:
	var gloss := K.s(k, "gloss")
	var steel := K.s(k, "steel")
	var at := Vector3(0.9, COUNTER_TOP + 0.004, 1.25)
	var en := Color(0.94, 0.93, 0.88)
	P.sb(gloss, at + Vector3(0, 0.05, 0), Vector3(0.36, 0.1, 0.3), 0.02, en)
	P.sb(gloss, at + Vector3(0, 0.2, 0.0), Vector3(0.1, 0.22, 0.08), 0.02, en)
	var face := at + Vector3(0, 0.36, 0.0)
	var fb := Basis(Vector3.UP, PI * 0.5)   # (the dial faces the shop: +x)
	P.into(gloss, Transform3D(fb * Basis(Vector3.RIGHT, PI * 0.5), face), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, -0.04, en], [0.14, -0.04], [0.15, -0.02], [0.15, 0.03], [0.13, 0.04, Color(0.98, 0.97, 0.93)], [0.0, 0.04]], Vector3.ZERO, 24))
	for i in 12:   # (the ticks and the needle, on the face)
		var a := TAU * i / 12.0
		P.hbox(gloss, face + fb * Vector3(cos(a) * 0.11, sin(a) * 0.11, 0.042), Vector3(0.006, 0.02, 0.003), Color(0.1, 0.1, 0.1), fb * Basis(Vector3.BACK, a + PI * 0.5))
	P.hbox(gloss, face + fb * Vector3(0.03, 0.03, 0.046), Vector3(0.006, 0.1, 0.003), Color(0.8, 0.1, 0.08), fb * Basis(Vector3.BACK, -0.75))
	# the pan
	P.lathe(steel, [[0.0, 0.48, Color(0.75, 0.76, 0.78)], [0.2, 0.5], [0.24, 0.56], [0.23, 0.565], [0.19, 0.51], [0.0, 0.495]], at, 24, Vector2(1.0, 0.8))
	P.tube(steel, [at + Vector3(0, 0.45, 0), at + Vector3(0, 0.495, 0)], 0.015, Color(0.6, 0.6, 0.62), 8)


# A stack of shopping baskets by the door: tapered plastic baskets nested together, two wire handles each (folded flat
# down the sides, the top one's stood up).
static func _baskets(k: Dictionary, look: int) -> void:
	var gloss := K.s(k, "gloss")
	var steel := K.s(k, "steel")
	var col: Color = [Color("#c8322c"), Color("#2c6fb8"), Color("#2f8a4a"), Color("#d8a020")][look]
	var base := Vector3(-4.32, FLOOR, 2.75)
	var bw := 0.44
	var bd := 0.32
	var bh := 0.22
	for i in 6:
		var o := base + Vector3(0, i * 0.045, 0)
		var top := bh + i * 0.045
		var taper := 0.03
		# four sides (each its own thin board, leaning out) and a floor
		for sd: Array in [[Vector3(0, 0, 1), bw], [Vector3(0, 0, -1), bw], [Vector3(1, 0, 0), bd], [Vector3(-1, 0, 0), bd]]:
			var n: Vector3 = sd[0]
			var half: float = (bd if absf(n.z) > 0.5 else bw) * 0.5
			var lean := atan2(taper, bh)
			var c := o + n * (half - taper * 0.5) + Vector3.UP * bh * 0.5
			var ax := Vector3.UP.cross(n).normalized()
			P.hbox(gloss, c, Vector3(float(sd[1]) - 0.01, bh, 0.008), col.darkened(0.04 * (i % 2)), Basis(ax, Vector3.UP, n) * Basis(Vector3.RIGHT, lean))
			# the rim, rolled
			P.hbox(gloss, o + n * half + Vector3.UP * (bh - 0.008), Vector3(float(sd[1]) + 0.01, 0.018, 0.018), col.lightened(0.08), Basis(ax, Vector3.UP, n))
		P.hbox(gloss, o + Vector3(0, 0.006, 0), Vector3(bw - 0.06, 0.012, bd - 0.06), col.darkened(0.1))
		# the handles: wire bows pivoting on the long sides
		for sz: float in [-1.0, 1.0]:
			var piv := o + Vector3(0, bh - 0.03, sz * bd * 0.5)
			var up := i == 5
			var pts := []
			for s in 9:
				var a := PI * s / 8.0
				var p := Vector3(-cos(a) * bw * 0.36, sin(a) * 0.17, 0.0)
				if not up:
					p = Vector3(p.x, -p.y * 0.92, sz * (0.012 + p.y * 0.12))   # (folded down the outside)
				else:
					p = Vector3(p.x, p.y, -sz * p.y * 0.25)
				pts.append(piv + p + Vector3(0, 0, sz * 0.012))
			P.tube(steel, pts, 0.004, Color(0.72, 0.73, 0.75), 5)


# Pendant lamps: an enamel shade on a cord, a bulb under it.
static func _lamps(k: Dictionary) -> void:
	var gloss := K.s(k, "gloss")
	for at: Vector3 in [Vector3(-1.8, 3.5, 1.4), Vector3(2.4, 3.5, 1.4), Vector3(-1.6, 3.5, -2.0), Vector3(2.4, 3.5, -1.6)]:
		P.tube(K.s(k, "iron"), [at, Vector3(at.x, H - 0.25, at.z)], 0.006, Color(0.1, 0.1, 0.1), 5)
		K.shade(gloss, at, 0.04, 0.23, 0.26, Color(0.15, 0.35, 0.3), Color(0.96, 0.95, 0.9))
		P.blob(K.s(k, "bulb"), at + Vector3(0, -0.26, 0), Vector3(0.045, 0.06, 0.045), Color(1, 0.9, 0.7))


# Outside: gutters and downpipes, gooseneck lamps over the name board, a meter box, a lamp over the back door.
static func _outside(k: Dictionary, look: int) -> void:
	var steel := K.s(k, "steel")
	var hw := W * 0.5
	var hd := D * 0.5
	var ey := H + EAVE - 0.35 * PITCH - 0.06
	var gc := Color(0.55, 0.57, 0.58)
	for sx: float in [-1.0, 1.0]:
		var gx := sx * (hw + 0.42)
		P.into(steel, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(gx, ey, 0)), func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.0, -hd - 0.3, gc], [0.075, -hd - 0.3], [0.075, hd - T - 0.01], [0.0, hd - T - 0.01]], Vector3.ZERO, 10, Vector2(1.0, 1.0)))
		P.tube(steel, [Vector3(gx, ey, -hd + 0.3), Vector3(gx, ey - 0.25, -hd + 0.3), Vector3(sx * (hw + 0.13), ey - 0.6, -hd + 0.3), Vector3(sx * (hw + 0.13), 0.25, -hd + 0.3), Vector3(sx * (hw + 0.3), 0.05, -hd + 0.3)], 0.045, gc, 10)
		for y: float in [1.0, 2.4, 3.6]:
			P.hbox(steel, Vector3(sx * (hw + 0.06), y, -hd + 0.3), Vector3(0.12, 0.04, 0.1), gc.darkened(0.3))
	# goosenecks over the board
	var iron := K.s(k, "iron")
	var gloss := K.s(k, "gloss")
	for x: float in [-3.0, 0.0, 3.0]:
		var base := Vector3(x, 4.17, hd + 0.17)
		P.hbox(iron, base, Vector3(0.1, 0.12, 0.02), Color(0.12, 0.2, 0.16))
		P.tube(iron, [base, base + Vector3(0, 0.12, 0.1), base + Vector3(0, 0.08, 0.36), base + Vector3(0, -0.02, 0.44)], 0.014, Color(0.12, 0.2, 0.16), 6)
		P.into(gloss, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(28.0)), base + Vector3(0, -0.04, 0.46)), func(t: SurfaceTool) -> void:
			K.shade(t, Vector3.ZERO, 0.03, 0.14, 0.13, Color(0.12, 0.2, 0.16), Color(0.95, 0.94, 0.88)))
	# a meter box on the right wall
	P.hbox(gloss, Vector3(hw + 0.07, 1.5, 1.6), Vector3(0.12, 0.5, 0.36), Color(0.6, 0.62, 0.6))
	P.lathe(K.s(k, "glass"), [[0.0, 0.0, Color.WHITE], [0.08, 0.0], [0.08, 0.04], [0.0, 0.06]], Vector3(hw + 0.13, 1.55, 1.6), 12)
	P.tube(steel, [Vector3(hw + 0.07, 1.25, 1.6), Vector3(hw + 0.1, 1.1, 1.6), Vector3(hw + 0.1, 0.0, 1.6)], 0.02, Color(0.3, 0.3, 0.3), 6)
	# a caged bulkhead lamp over the back door
	var lc := Vector3(BACK_DOOR[0], 3.0, -hd - 0.08)
	P.hbox(iron, lc, Vector3(0.16, 0.22, 0.08), Color(0.15, 0.15, 0.16))
	P.blob(K.s(k, "bulb"), lc + Vector3(0, -0.06, -0.06), Vector3(0.05, 0.05, 0.04), Color(1, 0.9, 0.7))
