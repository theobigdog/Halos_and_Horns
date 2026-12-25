# The cottage (hollow_buildings.gd kind "cottage"), reworked inside and out (Ted, Dec 6, note 43; roof, note 25).
# The same 7 x 6 m plan, front door and four windows as before. Outside: lime render over a fieldstone footing,
# timber corner posts, a thick thatched roof with half-hipped ends (a straw ridge pinned with hazel spars), a
# fieldstone chimney stack, board shutters folded back, a window box, a stable door standing open, a lantern.
# Inside: wide pine boards, beadboard to the dado, lime plaster above, the roof open to its rafters, purlins and two
# tie beams, an inglenook with a cast-iron stove, a built-in dresser (empty shelves: maps stock them), a window seat.
# Every window is glazed; the back and left casements stand wide open, the right one open square (a standing demon runs
# out of each: Ted, Dec 7, note 3), the front one (over the window box) shut. The front door is DoorKit's (door()).
# Loose straws stick out of the thatch here and there (straws(): Ted, Dec 7, note 4).
extends RefCounted

const K = preload("res://scripts/house_kit.gd")
const MS = preload("res://scripts/music_store.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")
const Fine = preload("res://scripts/finish2_b15.gd")

const W := 7.0
const D := 6.0
const H := 3.1
const T := 0.25
const FLOOR := 0.15
const WALL := ["#f1dfb0", "#a9c8dc", "#eeb5ae", "#b9d29a"]
const SHUT := ["#4f8f5a", "#c0463c", "#3f6fb0", "#e0b040"]
const STRAW := ["#b8975a", "#a99060", "#c2a265", "#9c8a58"]
const WOOD_DARK := Color("#5e3e24")
const CREAM := Color(0.95, 0.93, 0.87)
const DOOR := [-1.3, 1.7, 2.65]
# [side, u, width, bottom, top, state]: 0 shut, 1 wide open, 2 ajar
const WINDOWS := [["front", 1.6, 1.3, 1.0, 2.2, 0], ["back", 0.0, 1.4, 1.0, 2.2, 1], ["left", 0.0, 1.2, 1.0, 2.2, 1],
		["right", 0.3, 1.2, 1.0, 2.2, 2]]
const B9 = preload("res://scripts/finish2_b9.gd")   # (its plaster and the rail over it: Dec 24)
const B12 = preload("res://scripts/finish2_b12.gd")   # (the thatch: its slopes, shader, ridge coat and loose straws)
# the thatch: pitch, thickness, eave overhang, verge overhang, the half-hips' pitch, how far below the ridge they start
const PITCH := 0.9
const TH := 0.36
const OH := 0.5
const OHG := 0.3
const HIP := 1.6
const CLIP := 1.5
# the chimney breast in the back right corner (x0, x1, z0, z1) and its stack
const BREAST := [2.05, 3.245, -2.745, -1.95]
const STACK := [2.35, 3.1, -2.745, -2.1, 6.15]


static func roof() -> Dictionary:
	var hw := W * 0.5
	var hd := D * 0.5
	var tv := TH * sqrt(1.0 + PITCH * PITCH)
	var ridge := H + 0.06 + hd * PITCH + tv
	var yc := ridge - CLIP
	return {"tv": tv, "ridge": ridge, "eave": ridge - (hd + OH) * PITCH, "ze": hd + OH, "x": hw + OHG, "yc": yc,
		"zc": CLIP / PITCH, "xr": hw + OHG - CLIP / HIP}


static func ops(HB) -> Dictionary:
	var o := {"front": [HB._op(DOOR[0], DOOR[1], FLOOR, DOOR[2], "door")], "back": [], "left": [], "right": []}
	for w: Array in WINDOWS:
		o[w[0]].append(HB._op(w[1], w[2], w[3], w[4]))
	return o


static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var hw := W * 0.5
	var hd := D * 0.5
	var wall := Color(WALL[look])
	var wood := WOOD_DARK
	var stone := Color("#9d968a")
	var op := ops(HB)
	var dd := door(look)
	b.shell(K.RENDER, W, D, 0.0, H, K.holes(op), wall, wood, null, true, T, true, HB.TIMBER)
	b.shell(K.FIELD, W + 0.08, D + 0.08, 0.0, 0.55, K.bands(op, 0.0, [dd], 1, DK), stone, wood, null, false, 0.25, false)
	for w: Array in WINDOWS:
		K.window_collide(b, W, D, w)
	DK.collide(b, dd)
	# timber corner posts
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			HB._timber(b, Vector3(sx * hw - 0.17, 0.0, sz * hd - 0.17), Vector3(sx * hw + 0.17, H - 0.03, sz * hd + 0.17), wood, true)
	b.ab(K.LINO, Vector3(-hw + T, 0.0, -hd + T), Vector3(hw - T, FLOOR, hd - T), Color("#c89a62"))
	_roof(b, look, HB)
	_inside(b, look, HB, op)
	HB._step(b, DOOR[0], hd, 2.0, stone)
	# the window box under the front window (flora.window_box plants it: make() in hollow_buildings.gd)
	b.ab(HB.BOARDS, Vector3(1.6 - 0.75, 0.72, hd + 0.06), Vector3(1.6 + 0.75, 0.88, hd + 0.32), Color(SHUT[look]).darkened(0.1), false)


# A slope of thatch: what you bump into is the plain slab, what is drawn is soft at the edges (finish2_b12.gd).
static func _slope(b, pts: Array, col: Color, soft: Array, seed: int) -> void:
	B12.thatch_slope(b, K.THATCH, pts, TH, col, soft, seed)
	var nrm: Vector3 = ((pts[1] as Vector3) - pts[0]).cross((pts[2] as Vector3) - pts[0]).normalized()
	nrm *= signf(nrm.y)
	var sh := ConvexPolygonShape3D.new()
	sh.points = PackedVector3Array(pts + pts.map(func(p: Vector3) -> Vector3: return p - nrm * TH))
	b.shapes.append([sh, Transform3D()])


# The front door (DoorKit, the same in build() and dress()): a stable door of two ledged-and-braced leaves, each cut
# in two, hung on strap hinges and pintles in a heavy oak frame standing proud of the render and the linings, opening
# in and propped right back against the front wall.
static func door(look: int) -> Dictionary:
	var sp := DK.on_wall("front", W, D, DOOR[0], FLOOR, T)
	sp.merge({"side": "front", "u": DOOR[0], "w": DOOR[1], "h": float(DOOR[2]) - FLOOR, "z_in": -T * 0.5 - 0.026,
		"style": "plank", "leaves": 2, "split": 1.25, "open": 0.0 if K.shut_all else -1.0, "exterior": true, "frame": "heavy", "proud": 0.05,
		"clear": [0.05, 0.045], "col": Color(SHUT[look]).darkened(0.1), "frame_col": WOOD_DARK}, true)
	return DK.make(sp)


# The place s metres down a slope from the ridge's line, h over the thatch (sz 1 the front slope, -1 the back), and that
# slope's normal.
static func on_slope(s: float, x: float, sz: float, h: float) -> Vector3:
	var sl := sqrt(1.0 + PITCH * PITCH)
	return Vector3(x, float(roof()["ridge"]) - s * PITCH / sl, sz * s / sl) + slope_normal(sz) * h


static func slope_normal(sz: float) -> Vector3:
	return Vector3(0, 1, sz * PITCH) / sqrt(1.0 + PITCH * PITCH)


# Ted's errant straws (Dec 7, note 4): stems sticking out of the thatch, thick along the eaves and verges where it frays,
# a few all over the slopes; a fixed seed, so every cottage frays the same. (finish2_b12.gd draws the blades; the holy and
# hellish cottages call this with straw of their own.) coat: along the foot of the ridge's scalloped coat too.
static var _straws := {}
static func straws(base: Color, coat: bool) -> ArrayMesh:
	var key := "%s|%s" % [base.to_html(), coat]
	if _straws.has(key):
		return _straws[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 40417
	var r := roof()
	var R: float = r["ridge"]
	var E: float = r["eave"]
	var ze: float = r["ze"]
	var X: float = r["x"]
	var yc: float = r["yc"]
	var zc: float = r["zc"]
	var xr: float = r["xr"]
	var out := []
	var hl := sqrt(1.0 + HIP * HIP)
	# n: which way its surface looks, down: down that surface, flat: which way the blade's flat looks
	var blade := func(at: Vector3, n: Vector3, down: Vector3, side: Vector3, lift: float, len: float) -> void:
		var dir := (down + n * rng.randf_range(0.3, 1.0) * lift + side * rng.randf_range(-0.42, 0.42)).normalized()
		var col := base.lightened(rng.randf_range(0.0, 0.2)) if rng.randf() < 0.6 else base.darkened(rng.randf_range(0.05, 0.28))
		out.append([at - n * 0.012, dir, n, len * rng.randf_range(0.55, 1.2), rng.randf_range(0.0055, 0.0085), col])
	for sz: float in [-1.0, 1.0]:
		var n := slope_normal(sz)
		var down := Vector3(0, -PITCH, sz) / sqrt(1.0 + PITCH * PITCH)
		for i in 330:   # over the slope: lying nearly flat on it
			var az := sqrt(rng.randf_range(0.5, (ze - 0.1) * (ze - 0.1)))
			var y := R - az * PITCH
			var xm := X if y <= yc else lerpf(X, xr, (y - yc) / (R - yc))
			blade.call(Vector3(rng.randf_range(-xm + 0.12, xm - 0.12), y, sz * az), n, down, Vector3.RIGHT, 0.3, 0.12)
		for i in 520:   # the eave: out of the roll and out of the cut
			var x := lerpf(-X + 0.05, X - 0.05, (i + rng.randf()) / 520.0)
			var t := rng.randf()
			var at := Vector3(x, E, sz * ze) - n * (0.05 + 0.27 * t) - down * (0.045 - 0.02 * t)
			blade.call(at, (n * (1.0 - t) + down * 0.8).normalized(), (down * (1.0 - 0.6 * t) + Vector3.DOWN * (0.25 + 0.6 * t)).normalized(), Vector3.RIGHT, 0.22, 0.1)
		if coat:
			for i in 230:   # the foot of the ridge's coat
				var x := rng.randf_range(-xr + 0.05, xr - 0.05)
				blade.call(on_slope(rng.randf_range(0.97, 1.12), x, sz, 0.03), n, down, Vector3.RIGHT, 0.25, 0.09)
	for sx: float in [-1.0, 1.0]:
		var n := Vector3(sx * HIP, 1, 0) / hl
		var down := Vector3(sx, -HIP, 0) / hl
		for i in 60:
			var y := rng.randf_range(yc + 0.05, R - 0.25)
			var zm := zc * (R - y) / (R - yc) - 0.08
			blade.call(Vector3(sx * (X - (y - yc) / HIP), y, rng.randf_range(-zm, zm)), n, down, Vector3.BACK, 0.3, 0.11)
		for i in 170:   # the half-hip's own eave
			var z := lerpf(-zc, zc, (i + rng.randf()) / 170.0)
			var t := rng.randf()
			blade.call(Vector3(sx * X, yc, z) - n * (0.05 + 0.27 * t) - down * 0.04, (n * (1.0 - t) + down * 0.8).normalized(), (down * (1.0 - 0.6 * t) + Vector3.DOWN * (0.3 + 0.6 * t)).normalized(), Vector3.BACK, 0.22, 0.1)
		for sz: float in [-1.0, 1.0]:   # and the verges under it
			var ns := slope_normal(sz)
			var ds := Vector3(0, -PITCH, sz) / sqrt(1.0 + PITCH * PITCH)
			for i in 130:
				var az := lerpf(zc + 0.05, ze - 0.05, (i + rng.randf()) / 130.0)
				var t := rng.randf()
				var at := Vector3(sx * (X - 0.03), R - az * PITCH, sz * az) - ns * (0.05 + 0.27 * t)
				blade.call(at, (ns * (1.0 - t) + Vector3(sx, 0, 0)).normalized(), (ds + Vector3(sx * rng.randf_range(0.1, 0.8), -0.2, 0)).normalized(), Vector3.BACK, 0.25, 0.1)
	_straws[key] = B12.straws(out)
	return _straws[key]


# The thatch: two main slopes (hexagons, cut back at the ends for the half-hips), two half-hips, the straw ridge;
# gable walls up under it, the eave infill over the long walls, rafters, purlins, the ridge beam inside.
static func _roof(b, look: int, HB) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var r := roof()
	var straw := Color(STRAW[look])
	var R: float = r["ridge"]
	var E: float = r["eave"]
	var ze: float = r["ze"]
	var X: float = r["x"]
	var yc: float = r["yc"]
	var zc: float = r["zc"]
	var xr: float = r["xr"]
	for sz: float in [-1.0, 1.0]:
		_slope(b, [Vector3(-X, E, sz * ze), Vector3(X, E, sz * ze), Vector3(X, yc, sz * zc), Vector3(xr, R, 0.0),
				Vector3(-xr, R, 0.0), Vector3(-X, yc, sz * zc)], straw, [true, true, false, false, false, true], 1 if sz > 0.0 else 4)
	for sx: float in [-1.0, 1.0]:
		_slope(b, [Vector3(sx * X, yc, zc), Vector3(sx * X, yc, -zc), Vector3(sx * xr, R, 0.0)], straw.darkened(0.03), [true, false, false], 7 if sx > 0.0 else 9)
	# the ridge: a thick roll of straw along the top, its ends over the half-hips; below it on each slope a dressed coat cut in
	# scallops (the holy and hellish cottages lay their own: built with K.shut_all)
	var rl := xr + 0.12
	var roll := [Vector2(0.5, -0.47), Vector2(0.6, -0.36), Vector2(0.585, -0.2), Vector2(0.53, -0.05), Vector2(0.44, 0.08), Vector2(0.31, 0.18), Vector2(0.16, 0.235), Vector2(0.0, 0.25)]
	var rc := straw.lightened(0.08)
	for i in roll.size() - 1:
		for sz: float in [-1.0, 1.0]:
			var p: Vector2 = roll[i]
			var q: Vector2 = roll[i + 1]
			var nn := Vector3(0, p.x - q.x, sz * (q.y - p.y)).normalized()
			b.quad(K.THATCH, Vector3(-rl, R + p.y, sz * p.x), Vector3(rl, R + p.y, sz * p.x), Vector3(rl, R + q.y, sz * q.x), Vector3(-rl, R + q.y, sz * q.x), nn,
					Color(rc.darkened(0.2 if i == 0 else 0.0), B12.ENDS if i == 0 else B12.COMBED))
	var face: Array = roll.map(func(p: Vector2) -> Vector2: return Vector2(-p.x, p.y))
	face.reverse()
	face = roll + face.slice(1)
	for sx: float in [-1.0, 1.0]:
		b._face += 1
		b._in_quad = true
		for t: Array in B12.cut_up(PackedVector2Array(face)):
			b.tri(K.THATCH, Vector3(sx * rl, R + t[0].y, t[0].x), Vector3(sx * rl, R + t[1].y, t[1].x), Vector3(sx * rl, R + t[2].y, t[2].x), Vector3(sx, 0, 0), Color(rc, B12.ENDS))
		b._in_quad = false
	if not K.shut_all:
		B12.ridge_coat(b, K.THATCH, on_slope, slope_normal, xr - 0.04, straw.lightened(0.05))
	# gable walls up under the thatch (their tops buried in it), and the infill over the long walls
	var tvh := TH * sqrt(1.0 + HIP * HIP)
	var top := yc + (OHG + T) * HIP - tvh + 0.04   # (the hip's underside over the wall's inside face)
	var zi := (R - float(r["tv"]) + 0.06 - top) / PITCH
	var zg := hd
	var yg := R - float(r["tv"]) + 0.06 - zg * PITCH
	var wall := Color(WALL[look])
	for sx: float in [-1.0, 1.0]:
		K.prism(b, K.RENDER, [Vector3(sx * hw, H, -zg), Vector3(sx * hw, H, zg), Vector3(sx * hw, yg, zg), Vector3(sx * hw, top, zi),
				Vector3(sx * hw, top, -zi), Vector3(sx * hw, yg, -zg)], T, wall, true, Vector3.RIGHT * sx)
	for sz: float in [-1.0, 1.0]:
		var y_out := R - float(r["tv"]) + 0.05 - hd * PITCH
		var y_in := R - float(r["tv"]) + 0.05 - (hd - T) * PITCH
		K.prism(b, K.RENDER, [Vector3(-hw + T, H, sz * hd), Vector3(-hw + T, y_out, sz * hd), Vector3(-hw + T, y_in, sz * (hd - T)),
				Vector3(-hw + T, H, sz * (hd - T))], W - T * 2.0, wall, true, Vector3.LEFT)
	# inside: a wall plate along each long wall, rafters to the ridge beam, a purlin each side
	var wood := WOOD_DARK
	var tv: float = r["tv"]
	for sz: float in [-1.0, 1.0]:
		var zp: float = sz * (hd - T - 0.03)
		HB._timber(b, Vector3(-hw + T - 0.03, H - 0.2, zp - sz * 0.12), Vector3(hw - T + 0.03, H - 0.016, zp), wood, true)
	var sl := sqrt(1.0 + PITCH * PITCH)
	var n := 11
	for i in n:
		var x := lerpf(-xr + 0.2, xr - 0.2, i / float(n - 1))
		for sz: float in [-1.0, 1.0]:
			var nrm := Vector3(0, 1, sz * PITCH) / sl
			var z0: float = sz * (hd - T - 0.06)
			var a := Vector3(x, R - tv - absf(z0) * PITCH, z0) - nrm * 0.071
			var c := Vector3(x, R - tv, sz * 0.05) - nrm * 0.071
			HB._beam(b, a, c, wood.lightened(0.04 * (i % 2)), Vector2(0.09 if sz > 0.0 else 0.08, 0.13))   # (the pairs cross at the ridge: not one width)
	HB._timber(b, Vector3(-xr - 0.1, R - tv - 0.25, -0.07), Vector3(xr + 0.1, R - tv - 0.14, 0.07), wood.darkened(0.1), true)
	for sz: float in [-1.0, 1.0]:
		var zp := sz * 1.5
		var nrm := Vector3(0, 1, sz * PITCH) / sl
		var c := Vector3(0, R - tv - 1.5 * PITCH, zp) - nrm * (0.135 + 0.09)
		b.grain = Vector3.RIGHT
		b.box(HB.TIMBER, c, Vector3(hw * 2.0 - T * 2.0 + 0.1, 0.18, 0.15), wood.darkened(0.05), true, Basis(Vector3.RIGHT, sz * atan(PITCH)))
		b.grain = Vector3.ZERO
	# two tie beams across the room, on bolsters
	for x: float in [-1.75, 1.75]:
		HB._timber(b, Vector3(x - 0.1, H - 0.24, -hd + T), Vector3(x + 0.1, H - 0.03, hd - T), wood, true)
		for sz: float in [-1.0, 1.0]:
			HB._bolster(b, Vector3(x, H - 0.244, sz * (hd - T - 0.04)), Vector3(0, 0, -sz), wood)
	# the chimney: breast and inglenook inside, the stack out through the thatch, a cap
	var fs := Color("#a39a8c")
	var bx0: float = BREAST[0]
	var bx1: float = BREAST[1]
	var bz0: float = BREAST[2]
	var bz1: float = BREAST[3]
	if not K.shut_all:
		# (drawn stone by stone in finish2_b15.gd: here only what you bump into, and the stack from inside the thatch up)
		b.solid(Vector3(bx0, FLOOR, bz0), Vector3(2.3, 1.05, bz1))
		b.solid(Vector3(2.95, FLOOR, bz0), Vector3(bx1, 1.05, bz1))
		b.solid(Vector3(2.3, FLOOR, bz0), Vector3(2.95, 1.05, -2.42))
		b.solid(Vector3(bx0, 1.05, bz0), Vector3(bx1, 2.4, bz1))
		var s0 := R - tv + 0.2
		K.prism(b, K.FIELD, [Vector3(STACK[0], s0 + STACK[2] * PITCH, STACK[2]), Vector3(STACK[0], s0 + STACK[3] * PITCH, STACK[3]), Vector3(STACK[0], STACK[4], STACK[3]),
				Vector3(STACK[0], STACK[4], STACK[2])], STACK[1] - STACK[0], fs, false, Vector3.LEFT)
		b.solid(Vector3(STACK[0], 2.4, STACK[2]), Vector3(STACK[1], STACK[4], STACK[3]))
		b.ab(K.FIELD, Vector3(STACK[0] - 0.06, STACK[4], STACK[2] - 0.06), Vector3(STACK[1] + 0.06, STACK[4] + 0.1, STACK[3] + 0.06), fs.darkened(0.15))
		b.solid(Vector3(bx0 - 0.05, 1.05, bz1), Vector3(bx1 - 0.01, 1.27, bz1 + 0.12))
		b.solid(Vector3(bx0 - 0.05, FLOOR, bz1), Vector3(bx1, FLOOR + 0.04, bz1 + 0.55))
		return
	b.ab(K.FIELD, Vector3(bx0, FLOOR, bz0), Vector3(2.3, 1.05, bz1), fs)
	b.ab(K.FIELD, Vector3(2.95, FLOOR, bz0), Vector3(bx1, 1.05, bz1), fs)
	b.ab(K.FIELD, Vector3(2.3, FLOOR, bz0), Vector3(2.95, 1.05, -2.42), fs.darkened(0.3))
	b.ab(K.FIELD, Vector3(bx0, 1.05, bz0), Vector3(bx1, 2.4, bz1), fs)
	b.ab(K.FIELD, Vector3(STACK[0], 2.4, STACK[2]), Vector3(STACK[1], STACK[4], STACK[3]), fs)
	b.ab(K.FIELD, Vector3(STACK[0] - 0.06, STACK[4], STACK[2] - 0.06), Vector3(STACK[1] + 0.06, STACK[4] + 0.1, STACK[3] + 0.06), fs.darkened(0.15))
	HB._timber(b, Vector3(bx0 - 0.05, 1.05, bz1), Vector3(bx1 - 0.01, 1.27, bz1 + 0.12), wood.darkened(0.15), true)
	b.ab(HB.PAVED, Vector3(bx0 - 0.05, FLOOR, bz1), Vector3(bx1, FLOOR + 0.04, bz1 + 0.55), Color("#8f877c"))


static func _inside(b, look: int, HB, op: Dictionary) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var trim := CREAM
	var wall := Color(WALL[look])
	# linings: lime plaster, beadboard to the dado, a dado rail, a skirting; each runs 2 mm into the door's frame posts
	# (which stand 5 cm proud of the plaster, prouder than any of them: Ted, Dec 7, note 5A)
	var dk := [door(look)]
	b.shell(B9.WALL, W - T * 2.0 + 0.012, D - T * 2.0 + 0.012, FLOOR + 0.01, H - 0.01, K.bands(op, 0.06, dk, -1, DK, 1), Color("#f2ead8"), trim, null, false, 0.012, false)
	b.shell(K.BEAD, W - T * 2.0 + 0.03, D - T * 2.0 + 0.03, FLOOR - 0.02, 1.0, K.bands(op, 0.1, dk, -1, DK, 2), wall.lightened(0.3), trim, null, false, 0.036, false)
	b.shell(MS.PAINT, W - T * 2.0, D - T * 2.0, 1.0, 1.06, K.bands(op, 0.12, dk, -1, DK, 3, 0.14), Color(SHUT[look]).darkened(0.2), trim, null, false, 0.05, false)
	b.shell(MS.PAINT, W - T * 2.0 + 0.05, D - T * 2.0 + 0.05, FLOOR - 0.01, FLOOR + 0.13, K.bands(op, 0.14, dk, -1, DK, 4), WOOD_DARK, trim, null, false, 0.065, false)
	# the built-in dresser on the left wall: a cupboard base, a worktop, open shelves above (empty: maps stock them)
	var paint := Color(SHUT[look]).lightened(0.15)
	var x0 := -hw + T + 0.045
	var x1 := x0 + 0.48
	var z0 := 0.95
	var z1 := 2.35
	b.ab(K.BEAD, Vector3(x0, FLOOR, z0 + 0.03), Vector3(x1 - 0.03, 0.86, z1 - 0.03), paint)
	HB._timber(b, Vector3(x0 + 0.008, 0.86, z0 - 0.02), Vector3(x1 + 0.03, 0.92, z1 + 0.02), Color("#9a6a40"), true)
	b.ab(K.BEAD, Vector3(x0 - 0.008, 0.93, z0 + 0.04), Vector3(x0 + 0.02, 2.1, z1 - 0.04), paint.lightened(0.1), false)
	for z: float in [z0, z1 - 0.05]:
		b.ab_solid(MS.PAINT, Vector3(x0, 0.92, z), Vector3(x0 + 0.3, 2.16, z + 0.05), paint)
	for y: float in [1.3, 1.68, 2.06]:
		b.ab(MS.PAINT, Vector3(x0 + 0.026, y - 0.03, z0 + 0.05), Vector3(x0 + 0.29, y, z1 - 0.05), paint.darkened(0.05), false)
		b.solid(Vector3(x0, y - 0.03, z0 + 0.05), Vector3(x0 + 0.29, y, z1 - 0.05))
	b.ab(MS.PAINT, Vector3(x0 + 0.016, 2.16, z0 - 0.03), Vector3(x0 + 0.36, 2.24, z1 + 0.03), paint.darkened(0.1), false)
	# a window seat under the back window, a panelled box with a lid
	var sz0 := -hd + T + 0.045
	b.ab(K.BEAD, Vector3(-0.85, FLOOR, sz0), Vector3(0.85, 0.44, sz0 + 0.45), paint)
	HB._timber(b, Vector3(-0.9, 0.44, sz0), Vector3(0.9, 0.49, sz0 + 0.5), Color("#9a6a40"), true)


# ---------------------------------------------------------------- the fine work

static var _cache := {}


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	var ck := look + (10 if K.shut_all else 0)   # (a solid house's windows are shut)
	if not _cache.has(ck):
		var k := {}
		for w: Array in WINDOWS:
			K.window(k, W, D, w, CREAM, Vector2i(2, 3))
			_shutters_open(k, w, Color(SHUT[look]))
		DK.draw(k, door(look))
		_stove(k)
		_roof_bits(k, look)
		_outside(k, look)
		_lantern(k)
		var hw := W * 0.5
		var hd := D * 0.5
		# pictures: the cottage's own designs and frames, dealt by look (HouseKit.ART_POOLS)
		K.hang(k, "cottage", look, 0, Vector3(-1.9, 1.85, -hd + T + 0.05), Vector3.BACK, 0.5, 0.4)
		K.hang(k, "cottage", look, 1, Vector3(1.4, 1.8, -hd + T + 0.05), Vector3.BACK, 0.42, 0.55)
		K.hang(k, "cottage", look, 2, Vector3(hw - T - 0.05, 1.75, 1.9), Vector3.LEFT, 0.55, 0.42)
		# a peg rail on the right wall
		var pc := Color(SHUT[look]).darkened(0.2)
		P.hbox(K.s(k, "paint"), Vector3(hw - T - 0.05, 1.72, -1.2), Vector3(0.025, 0.09, 1.0), pc)
		for i in 4:
			DK.tube(K.s(k, "paint"), [Vector3(hw - T - 0.06, 1.72, -1.6 + i * 0.27), Vector3(hw - T - 0.14, 1.75, -1.6 + i * 0.27)], 0.013, pc.darkened(0.2), 6)
		_cache[ck] = K.commit(k)
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[ck]
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	B12.put(root, {"x_straw": straws(Color(STRAW[look]), not K.shut_all)}, "Loose_")
	if not K.shut_all:
		Fine.cottage(root, {"stove": STOVE, "breast": BREAST, "stack": STACK, "under": float(roof()["ridge"]) - float(roof()["tv"]), "pitch": PITCH})
	K.light(root, Vector3(0.0, 2.55, 0.2), Color(1.0, 0.84, 0.62), 0.75, 6.0)


# Board shutters folded back flat beside a window: upright boards on two ledges, a heart cut through each,
# strap hinges, a hook to hold it back.
static func _shutters_open(k: Dictionary, win: Array, col: Color) -> void:
	var f := K.wall_frame(win[0], W, D, win[1], win[3])
	var along: Vector3 = f[1]
	var out: Vector3 = f[2]
	var face: Vector3 = f[0] + out * (T * 0.5 + 0.065)
	var hh := float(win[4]) - float(win[3])
	var sw := float(win[2]) * 0.5
	var paint := K.s(k, "paint")
	var iron := K.s(k, "iron")
	var bas := Basis(along, Vector3.UP, out)
	for sg: float in [-1.0, 1.0]:
		var c := face + along * sg * (float(win[2]) * 0.5 + 0.16 + sw * 0.5) + Vector3.UP * (hh * 0.5 + 0.02)
		var n := 4
		for j in n:
			var bc := c + along * ((j - (n - 1) * 0.5) * sw / n)
			P.hbox(paint, bc, Vector3(sw / n - 0.006, hh - 0.04, 0.03), col.darkened(0.05 * (j % 2)).lightened(0.03 * (j % 3)), bas)
		for y: float in [-hh * 0.5 + 0.2, hh * 0.5 - 0.2]:
			P.hbox(paint, c + Vector3.UP * y - out * 0.0 + out * 0.026, Vector3(sw - 0.06, 0.09, 0.025), col.darkened(0.15), bas)
			P.hbox(iron, c + Vector3.UP * y + out * 0.044 - along * sg * sw * 0.2, Vector3(sw * 0.6, 0.03, 0.008), Color(0.12, 0.11, 0.1), bas)
		# the heart: two dark lobes and a point, as if cut through
		var hc := c + Vector3.UP * (hh * 0.17) + out * 0.019
		var dark := Color(0.08, 0.06, 0.05)
		P.hbox(paint, hc + along * 0.03 + Vector3.UP * 0.02, Vector3(0.06, 0.06, 0.004), dark, bas)
		P.hbox(paint, hc - along * 0.03 + Vector3.UP * 0.02, Vector3(0.06, 0.06, 0.004), dark, bas)
		P.hbox(paint, hc - Vector3.UP * 0.025, Vector3(0.05, 0.05, 0.004), dark, bas * Basis(Vector3.BACK, PI * 0.25))
		DK.tube(iron, [c + along * sg * sw * 0.5 + out * 0.02 - Vector3.UP * hh * 0.1, c + along * sg * (sw * 0.5 + 0.07) - Vector3.UP * hh * 0.1 - out * 0.05], 0.006, Color(0.12, 0.11, 0.1), 5)


# The cast-iron stove in the inglenook, its pipe up into the breast, a kettle shelf of stone.
const STOVE := Vector3(2.625, FLOOR, -2.1)


static func _stove(k: Dictionary) -> void:
	var c := STOVE
	if not K.shut_all:   # (finish2_b15.gd draws it)
		return
	var iron := K.s(k, "iron")
	var brass := K.s(k, "brass")
	var ic := Color(0.09, 0.09, 0.1)
	P.hbox(iron, c + Vector3(0, 0.36, 0), Vector3(0.52, 0.5, 0.42), ic)
	P.hbox(iron, c + Vector3(0, 0.64, 0), Vector3(0.58, 0.05, 0.48), ic.lightened(0.05))
	for sx: float in [-0.22, 0.22]:
		for sz: float in [-0.16, 0.16]:
			P.hbox(iron, c + Vector3(sx, 0.06, sz), Vector3(0.05, 0.12, 0.05), ic)
	P.hbox(iron, c + Vector3(0, 0.34, 0.215), Vector3(0.34, 0.28, 0.02), ic.lightened(0.08))
	P.hbox(K.s(k, "bulb"), c + Vector3(0, 0.33, 0.227), Vector3(0.22, 0.05, 0.004), Color(1.0, 0.45, 0.15))
	P.blob(brass, c + Vector3(0.14, 0.38, 0.235), Vector3(0.02, 0.02, 0.02), Color(0.8, 0.62, 0.3))
	DK.tube(iron, [c + Vector3(0, 0.66, -0.1), c + Vector3(0, 0.88, -0.1)], 0.07, ic, 10)


# The thatch's fine work: hazel spars pinning the ridge, a straw finial, chimney pots.
static func _roof_bits(k: Dictionary, look: int) -> void:
	var r := roof()
	var R: float = r["ridge"]
	var xr: float = r["xr"] + 0.12
	var hz := K.s(k, "paint")
	var hc := Color("#8a6a42")
	for sz: float in [-1.0, 1.0]:
		for y_z: Vector2 in [Vector2(R - 0.31, 0.597), Vector2(R + 0.02, 0.485)]:
			var z := sz * y_z.y + sz * 0.006
			DK.tube(hz, [Vector3(-xr + 0.05, y_z.x, z), Vector3(xr - 0.05, y_z.x, z)], 0.013, hc, 6)
		var n := int((xr * 2.0) / 0.32)
		for i in n:   # (bent hazel staples over the upper rod)
			var x := -xr + 0.2 + i * 0.32
			DK.tube(hz, [Vector3(x, R - 0.05, sz * 0.535), Vector3(x + 0.012, R + 0.02, sz * 0.512), Vector3(x + 0.02, R + 0.1, sz * 0.425)], 0.007, hc.darkened(0.15), 5)
		if K.shut_all:
			continue
		# the coat below: two rods along it, crossed spars between them
		var w := xr - 0.24
		for s: float in [0.66, 0.92]:
			DK.tube(hz, [on_slope(s, -w, sz, 0.047), on_slope(s, w, sz, 0.047)], 0.011, hc, 6)
		var m := 17
		for i in m:
			var xa := lerpf(-w + 0.05, w - 0.05, float(i) / m)
			var xb := lerpf(-w + 0.05, w - 0.05, float(i + 1) / m)
			DK.tube(hz, [on_slope(0.668, xa, sz, 0.046), on_slope(0.912, xb, sz, 0.043)], 0.0075, hc.darkened(0.1), 5)
			DK.tube(hz, [on_slope(0.668, xb, sz, 0.046), on_slope(0.79, (xa + xb) * 0.5, sz, 0.057), on_slope(0.912, xa, sz, 0.043)], 0.0075, hc.lightened(0.04), 5)
	# a pair of terracotta chimney pots
	var pots := K.s(k, "paint")
	for i in 2:
		var at := Vector3(lerpf(STACK[0], STACK[1], 0.3 + 0.4 * i), STACK[4] + 0.1, (STACK[2] + STACK[3]) * 0.5)
		P.lathe(pots, [[0.0, 0.0, Color("#b0603c")], [0.12, 0.0], [0.1, 0.32 + 0.08 * i], [0.13, 0.36 + 0.08 * i], [0.11, 0.4 + 0.08 * i], [0.0, 0.39 + 0.08 * i]], at, 12)


static func _outside(k: Dictionary, look: int) -> void:
	var hd := D * 0.5
	var iron := K.s(k, "iron")
	var ic := Color(0.12, 0.11, 0.1)
	# iron brackets under the window box
	for x: float in [1.05, 2.15]:
		DK.tube(iron, [Vector3(x, 0.55, hd + 0.04), Vector3(x, 0.71, hd + 0.04), Vector3(x, 0.71, hd + 0.3)], 0.012, ic, 5)
		DK.tube(iron, [Vector3(x, 0.58, hd + 0.04), Vector3(x, 0.7, hd + 0.24)], 0.009, ic, 5)
	# the lantern beside the door on a scrolled bracket
	var lc := Vector3(DOOR[0] - 1.25, 2.15, hd + 0.3)
	P.hbox(iron, Vector3(lc.x, lc.y + 0.32, hd + 0.03), Vector3(0.08, 0.16, 0.03), ic)
	DK.tube(iron, [Vector3(lc.x, lc.y + 0.36, hd + 0.04), Vector3(lc.x, lc.y + 0.36, lc.z), Vector3(lc.x, lc.y + 0.25, lc.z)], 0.012, ic, 5)
	DK.tube(iron, [Vector3(lc.x, lc.y + 0.24, hd + 0.04), Vector3(lc.x, lc.y + 0.32, lc.z - 0.12)], 0.008, ic, 5)
	_lamp_box(k, lc, ic)


static func _lamp_box(k: Dictionary, lc: Vector3, ic: Color) -> void:
	var iron := K.s(k, "iron")
	P.hbox(iron, lc + Vector3(0, 0.2, 0), Vector3(0.2, 0.03, 0.2), ic)
	P.lathe(iron, [[0.0, 0.215, ic], [0.13, 0.215], [0.0, 0.29]], lc, 4)
	P.hbox(iron, lc + Vector3(0, -0.06, 0), Vector3(0.16, 0.03, 0.16), ic)
	for cx: float in [-0.075, 0.075]:
		for cz: float in [-0.075, 0.075]:
			P.hbox(iron, lc + Vector3(cx, 0.07, cz), Vector3(0.015, 0.25, 0.015), ic)
	P.hbox(K.s(k, "glass"), lc + Vector3(0, 0.07, 0), Vector3(0.14, 0.24, 0.14), Color.WHITE)
	P.blob(K.s(k, "bulb"), lc + Vector3(0, 0.04, 0), Vector3(0.025, 0.045, 0.025), Color(1, 0.85, 0.55))


# A lantern hung from the middle of the room off a hook in a purlin's line: on the tie beam's chain.
static func _lantern(k: Dictionary) -> void:
	var ic := Color(0.1, 0.1, 0.1)
	var top := Vector3(1.75, H - 0.22, 0.6)
	DK.tube(K.s(k, "iron"), [top, top + Vector3(0, -0.45, 0)], 0.006, ic, 4)
	_lamp_box(k, top + Vector3(0, -0.75, 0), ic)


# Every window drawn open: [the middle of its clear opening on the sill, out] (building space), for the escape test.
static func open_windows(_look: int) -> Array:
	return K.open_list(W, D, WINDOWS)