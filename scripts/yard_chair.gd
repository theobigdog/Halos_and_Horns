# The folding chair (yard_props.gd): a bent steel tube for the front legs and the back, a pressed steel seat, two rear legs and
# two short links. It folds as a real one does, a four-bar linkage: the seat turns on the front frame (A), the rear legs on the
# back of the seat (B), and each link holds a rear leg (C) to the frame just above the seat (D). Lift the seat and the legs
# come in by themselves. `u` is how open it is: 1 open, 0 folded, when it stands on its four feet as a narrow A.
# The lengths were searched for: folded, the feet have to be level, ~10 cm apart, and the chair leaning back a little.
# All our own shape. Metres. In the frame's own terms: s up along its tube from the front foot, r square to it, backward.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
# (read when first asked for, not before the menu: it only makes shapes. Dec 25)
static var MS: GDScript:
	get:
		if MS == null:
			MS = load("res://scripts/medieval_shapes.gd")
		return MS

const LEAN := 32.0                 # degrees the frame leans back, open
const PIVOT := 0.4325              # A over the feet's middles
const BACK := 0.0762               # B behind A...
const DROP := 0.0072               # ...and under it
const LINK_UP := 0.0791            # D above A, along the tube
const REAR_UP := 0.1059            # C above B
const REAR_LEAN := 11.75           # degrees the line from the rear foot to B leans, open
const REAR_TURN := -14.0           # ...and the line from B to C from that
const TURN := 113.16               # degrees the seat turns up to fold it

const TIP := 0.0175                # a rubber foot's radius...
const SOLE := 0.009                # ...and how round its edge is: it stands on that, however it leans
const TALL := 0.875                # the tube, foot to top
const R := 0.0115
const HALF := 0.2                  # its middle, from the chair's
const REAR := 0.2295               # the rear legs', outside it, so they pass each other
const LINK := (HALF + REAR) * 0.5  # the links, between the two
const SEAT := 0.1845               # the seat's half width, inside the frame
const FRONT_EDGE := 0.29           # the seat: from A forward, and back
const REAR_EDGE := -0.098
const TOP := 0.0125                # its top over A

const LOOKS := {"black": Color(0.035, 0.035, 0.04, 0.88), "white": Color(0.88, 0.88, 0.86, 0.84), "red": Color(0.7, 0.06, 0.06, 0.88), "blue": Color(0.08, 0.27, 0.56, 0.88)}
# where the middle of it is, from half way between its feet: open, folded (measured, so it stays over its own spot)
const MID := Vector2(-0.0144, 0.0)


# ---------------------------------------------------------------- how it folds

static func _meet(p: Vector2, r: float, q: Vector2, s: float, side: float) -> Vector2:   # (where two circles cross)
	var d := q - p
	var l := d.length()
	var a := (r * r - s * s + l * l) / (2.0 * l)
	var u := d / l
	return p + u * a + Vector2(-u.y, u.x) * sqrt(maxf(r * r - a * a, 0.0)) * side


static func _lay() -> Dictionary:
	var a := deg_to_rad(LEAN)
	var into := func(z: float, y: float) -> Vector2: return Vector2(-z * sin(a) + y * cos(a), -z * cos(a) - y * sin(a))
	var A := Vector2(PIVOT / cos(a), 0.0)
	var aw := Vector2(-PIVOT * tan(a), PIVOT)
	var bw := aw - Vector2(BACK, DROP)
	var b := deg_to_rad(REAR_LEAN)
	var c := deg_to_rad(REAR_LEAN + REAR_TURN)
	var B: Vector2 = into.call(bw.x, bw.y)
	var C: Vector2 = into.call(bw.x + REAR_UP * sin(c), bw.y + REAR_UP * cos(c))
	var foot: Vector2 = into.call(bw.x - bw.y * tan(b), 0.0)
	var D := A + Vector2(LINK_UP, 0)
	var side := 1.0 if _meet(B, REAR_UP, D, C.distance_to(D), 1.0).distance_to(C) < 1e-4 else -1.0
	return {"A": A, "B": B, "C": C, "D": D, "foot": foot, "link": C.distance_to(D), "side": side}


static var _laid := {}
# Where everything is at u, in the frame's terms: {"B", "C", "foot", "turn": how far the seat has turned}
static func at(u: float) -> Dictionary:
	if _laid.is_empty():
		_laid = _lay()
	var l := _laid
	var A: Vector2 = l["A"]
	var turn := deg_to_rad(TURN) * (1.0 - u)
	var B := A + ((l["B"] as Vector2) - A).rotated(turn)
	var C := _meet(B, REAR_UP, l["D"], l["link"], l["side"])
	var leg: float = (C - B).angle() - ((l["C"] as Vector2) - l["B"]).angle()
	return {"B": B, "C": C, "foot": B + ((l["foot"] as Vector2) - l["B"]).rotated(leg), "turn": turn, "leg": leg}


# How high the end of a leg is over the ground when the leg leans by `a`.
static func _stands(a: float) -> float:
	return SOLE + (TIP - SOLE) * absf(sin(a))


# {part: its place}: front +z, the ground at y = 0, half way between the feet at z = 0 (then moved on by MID).
static func places(u: float) -> Dictionary:
	var k := at(u)
	var l := _laid
	var foot: Vector2 = k["foot"]
	var way := _rear_way() + float(k["leg"])
	var level := atan2(foot.x, foot.y)
	var lean := level
	for i in 3:   # (both feet on the ground: they lean differently, so their ends are not quite level)
		lean = level - asin((_stands(lean + way) - _stands(lean)) / foot.length())
	var mid := foot.length() * cos(level - lean) * 0.5 - lerpf(MID.y, MID.x, u)
	# the frame's own node: y up its tube, z out of its front
	var frame := Transform3D(Basis(Vector3.RIGHT, -lean), Vector3(0, _stands(lean), mid))
	var put := func(p: Vector2, turned: float) -> Transform3D: return frame * Transform3D(Basis(Vector3.RIGHT, turned), Vector3(0, p.x, -p.y))
	return {
		"Frame": frame,
		# (open, the seat lies level: its own z is forward)
		"Seat": put.call(l["A"], deg_to_rad(LEAN) - float(k["turn"])),
		"Rear": put.call(foot, -way),
		"Link": put.call(l["D"], -((k["C"] as Vector2) - l["D"]).angle()),
	}


# Which way a rear leg points (from its foot, in the frame's terms, open): between B and C, that pass on either side of it.
static func _rear_way() -> float:
	var l := _laid
	var b: Vector2 = (l["B"] as Vector2) - l["foot"]
	var c: Vector2 = (l["C"] as Vector2) - l["foot"]
	return b.angle() + angle_difference(b.angle(), c.angle()) * c.length() / (b.length() + c.length())


# ---------------------------------------------------------------- its parts

static func build(k: Dictionary, look: String) -> void:
	var c: Color = LOOKS[look]
	for part: String in ["Frame", "Seat", "Rear", "Link"]:
		k["@" + part] = places(1.0)[part]
	var rubber := Color(0.05, 0.05, 0.055, 0.15) if look != "white" else Color(0.3, 0.31, 0.33, 0.15)
	_frame(k, c, rubber)
	_seat(k, c)
	_rear(k, c, rubber)
	var l := _laid
	var steel := c.lightened(0.05)
	for sx: float in [-1.0, 1.0]:   # the links: flat bars between the rear legs and the frame
		_bar(MS._s(k, "x_plastic", "Link"), sx * LINK, Vector2.ZERO, Vector2(l["link"], 0), 0.0085, 0.0042, steel)


# How high the tube is over the front foot, x from the middle, and its path: straight up, then over in a round arch.
static func _arch(t: float) -> Vector2:   # (t 0..1: from where it starts to bend to the middle of its top)
	var a := t * PI * 0.5
	return Vector2(HALF * pow(cos(a), SQUARE), lerpf(BEND, TALL, pow(sin(a), SQUARE)))
const BEND := 0.7
const SQUARE := 0.74   # (1 a true ellipse, less a flatter top and fuller shoulders)


static func _arch_y(x: float) -> float:
	var f := clampf(absf(x) / HALF, 0.0, 1.0)
	return lerpf(BEND, TALL, pow(sin(acos(pow(f, 1.0 / SQUARE))), SQUARE))


static func _frame(k: Dictionary, c: Color, rubber: Color) -> void:
	var st: SurfaceTool = MS._s(k, "x_plastic", "Frame")
	var pts := [Vector3(-HALF, 0.0, 0)]
	for i in 17:
		var p := _arch(i / 16.0)
		pts.append(Vector3(-p.x, p.y, 0))
	for i in range(15, -1, -1):
		var p := _arch(i / 16.0)
		pts.append(Vector3(p.x, p.y, 0))
	pts.append(Vector3(HALF, 0.0, 0))
	FK.sweep(st, pts, pts.map(func(_p) -> float: return R), c, 12, 0.1, Vector3.BACK)
	FK.sweep(st, [Vector3(-HALF, 0.19, 0), Vector3(HALF, 0.19, 0)], [0.0078, 0.0078], c, 10, 0.2, Vector3.BACK, false)
	for sx: float in [-1.0, 1.0]:
		_foot(k, "Frame", Vector3(sx * HALF, 0, 0), rubber)
		_rivet(k, "Frame", Vector3(sx * (HALF + R - 0.001), (_laid["A"] as Vector2).x, 0), sx, c)
		_rivet(k, "Frame", Vector3(sx * (LINK + 0.0018), (_laid["D"] as Vector2).x, 0), sx, c)
	# the back: a pressed panel that fills the arch, hollow toward its lower edge (which is rolled), flat where it meets the tube
	var cols := 20
	var rows := 7
	var low := func(x: float) -> float: return lerpf(0.7, 0.682, pow(absf(x) / HALF, 2.0))
	var hollow := func(x: float, up: float) -> float: return -0.017 * (1.0 - pow(x / HALF, 2.0)) * (1.0 - pow(up, 2.2))
	var skin := func(side: float) -> Callable:
		return func(i: int, j: int) -> Array:
			var x := -(HALF - 0.003) * cos(PI * j / cols)
			var y0: float = low.call(x)
			var y1 := _arch_y(x) - 0.003
			var up: float = [0.0, 0.05, 0.13, 0.3, 0.55, 0.8, 0.93, 1.0][i]
			var y := lerpf(y0, y1, up)
			var edge := minf(minf(y - y0, y1 - y), (HALF - absf(x)) * 0.8)
			var z: float = hollow.call(x, up) - 0.0035 * smoothstep(0.012, 0.024, edge)
			return [Vector3(x, y, z + side * 0.0013), c, Vector2(x, y)]
	MS._sheet(st, rows, cols, skin.call(1.0), Vector3.BACK, 0.3)
	MS._sheet(st, rows, cols, skin.call(-1.0), Vector3.FORWARD, 0.35)
	FK.grp(st, 0.35)   # (its edge, all round: one closed plate)
	var edge := []
	for j in cols:
		edge.append(Vector2i(0, j))
	for i in rows:
		edge.append(Vector2i(i, cols))
	for j in cols:
		edge.append(Vector2i(rows, cols - j))
	for i in rows:
		edge.append(Vector2i(rows - i, 0))
	var front: Callable = skin.call(1.0)
	var back: Callable = skin.call(-1.0)
	for q in edge.size():
		var e: Vector2i = edge[q]
		var f: Vector2i = edge[(q + 1) % edge.size()]
		var a: Array = front.call(e.x, e.y)
		var b: Array = front.call(f.x, f.y)
		FK.quad(st, a, b, back.call(f.x, f.y), back.call(e.x, e.y), ((b[0] as Vector3) - a[0]).cross(Vector3.BACK))
	var roll := []
	for j in cols + 1:
		var x := -(HALF - 0.003) * cos(PI * j / cols)
		roll.append(Vector3(x, float(low.call(x)) - 0.001, hollow.call(x, 0.0)))
	FK.sweep(st, roll, roll.map(func(_p) -> float: return 0.0036), c, 8, 0.4, Vector3.BACK)


# A loop round the seat, `inset` in from its edge, point `i` of LOOP (from above, turning from the front right): 7 round each
# corner, 3 along each side.
static func _loop(inset: float, i: int) -> Vector2:
	var q := (i / 10) % 4
	var k := i % 10
	if k > 6:
		return _corner(inset, q, 1.0).lerp(_corner(inset, (q + 1) % 4, 0.0), (k - 6) / 4.0)
	return _corner(inset, q, k / 6.0)
const LOOP := 40


static func _corner(inset: float, q: int, t: float) -> Vector2:
	var front := q < 2
	var r := maxf((0.062 if front else 0.026) - inset, 0.002)
	var c := Vector2((SEAT - inset - r) * (1.0 if q == 0 or q == 3 else -1.0), (FRONT_EDGE - inset - r) if front else (REAR_EDGE + inset + r))
	return c + Vector2.from_angle((q + t) * PI * 0.5) * r


static func _seat(k: Dictionary, c: Color) -> void:
	var st: SurfaceTool = MS._s(k, "x_plastic", "Seat")
	var mid := Vector2(0, (FRONT_EDGE + REAR_EDGE) * 0.5)
	var flat := 0.03   # (the rolled edge's width; inside it the seat is a shallow dish)
	var dish := func(q: Vector2) -> float:
		var x := q.x / (SEAT - flat)
		var z := (q.y - mid.y) / ((FRONT_EDGE - REAR_EDGE) * 0.5 - flat)
		return -0.001 - 0.007 * (1.0 - x * x) * (1.0 - z * z)
	# [how much of the loop (0 its middle), inset, height over the seat's top, dished?]
	var prof := [[0.0, flat, 0.0, true], [0.3, flat, 0.0, true], [0.55, flat, 0.0, true], [0.78, flat, 0.0, true], [1.0, flat, 0.0, true], [1.0, 0.016, 0.0], [1.0, 0.007, -0.0025], [1.0, 0.0015, -0.0085], [1.0, 0.0, -0.016],
			[1.0, 0.0, -0.0405], [1.0, 0.0015, -0.0425], [1.0, 0.004, -0.0425], [1.0, 0.0055, -0.0405], [1.0, 0.0055, -0.014], [1.0, 0.012, -0.0065], [1.0, flat, -0.004, true], [0.6, flat, -0.004, true], [0.0, flat, -0.004, true]]
	var spot := func(i: int, j: int) -> Array:
		var p: Array = prof[i]
		var q := mid + (_loop(p[1], j % LOOP) - mid) * float(p[0])
		return [Vector3(q.x, TOP + float(p[2]) + (float(dish.call(q)) if p.size() > 3 else 0.0), q.y), c, Vector2(q.x, q.y)]
	FK.grp(st, 0.5)
	for i in prof.size() - 1:
		for j in LOOP:
			var a: Array = spot.call(i, j)
			var b: Array = spot.call(i + 1, j)
			var d: Array = spot.call(i, j + 1)
			var e: Array = spot.call(i + 1, j + 1)
			# (outward: the loops go out, down and back in underneath)
			var way: Vector3 = ((e[0] as Vector3) - b[0] + d[0] - a[0]).cross((b[0] as Vector3) - a[0] + e[0] - d[0])
			if (a[0] as Vector3).distance_to(d[0]) > 1e-5:
				FK.tri(st, a, b, d, way)
			if (b[0] as Vector3).distance_to(e[0]) > 1e-5:
				FK.tri(st, d, b, e, way)
	for sx: float in [-1.0, 1.0]:   # the pin it turns on, across to the frame
		FK.sweep(st, [Vector3(sx * (SEAT - 0.007), 0, 0), Vector3(sx * (HALF - R + 0.003), 0, 0)], [0.0055, 0.0055], c, 8, 0.6, Vector3.UP)


static func _rear(k: Dictionary, c: Color, rubber: Color) -> void:
	var st: SurfaceTool = MS._s(k, "x_plastic", "Rear")
	var l := _laid
	var way := _rear_way()
	var into := func(p: Vector2) -> Vector2: return (p - (l["foot"] as Vector2)).rotated(-way)   # (along the leg, and behind it)
	var B: Vector2 = into.call(l["B"])
	var C: Vector2 = into.call(l["C"])
	var top := C.x + 0.03
	for sx: float in [-1.0, 1.0]:
		FK.sweep(st, [Vector3(sx * REAR, 0, 0), Vector3(sx * REAR, top - 0.006, 0), Vector3(sx * REAR, top - 0.001, 0), Vector3(sx * REAR, top + 0.003, 0)], [R, R, R * 0.8, R * 0.42], c, 12, 0.1, Vector3.BACK)
		_foot(k, "Rear", Vector3(sx * REAR, 0, 0), rubber)
		# an ear for each pin, on the leg's inner side: the seat's and the link's
		_bar(st, sx * (REAR - R + 0.0006), Vector2(B.x, 0), B, 0.0095, 0.003, c)
		_bar(st, sx * (REAR - R + 0.0006), Vector2(C.x, 0), C, 0.0085, 0.003, c)
		FK.sweep(st, [Vector3(sx * (SEAT - 0.007), B.x, -B.y), Vector3(sx * (REAR - R + 0.002), B.x, -B.y)], [0.0075, 0.0075], c, 8, 0.6, Vector3.UP)
		for y: float in [B.x, C.x]:
			_rivet(k, "Rear", Vector3(sx * (REAR + R - 0.001), y, 0), sx, c)
	FK.sweep(st, [Vector3(-REAR, 0.165, 0), Vector3(REAR, 0.165, 0)], [0.0078, 0.0078], c, 10, 0.2, Vector3.BACK, false)


# A flat bar with round ends, standing at x, from a to b (up, and backward).
static func _bar(st: SurfaceTool, x: float, a: Vector2, b: Vector2, r: float, thick: float, c: Color) -> void:
	var d := (b - a).normalized() if a.distance_to(b) > 1e-5 else Vector2(1, 0)
	var ring := []
	for i in 7:
		ring.append(b + d.rotated(-PI * 0.5 + PI * i / 6.0) * r)
	for i in 7:
		ring.append(a - d.rotated(-PI * 0.5 + PI * i / 6.0) * r)
	var mid := (a + b) * 0.5
	var put := func(p: Vector2, s: float) -> Array: return [Vector3(x + s * thick * 0.5, p.x, -p.y), c, p]
	for s: float in [-1.0, 1.0]:
		FK.grp(st, 0.5)
		for i in ring.size():
			FK.tri(st, put.call(mid, s), put.call(ring[i], s), put.call(ring[(i + 1) % ring.size()], s), Vector3(s, 0, 0))
	FK.grp(st, 0.5)
	for i in ring.size():
		var p: Vector2 = ring[i]
		var q: Vector2 = ring[(i + 1) % ring.size()]
		var o := (p + q) * 0.5 - mid
		FK.quad(st, put.call(p, -1.0), put.call(q, -1.0), put.call(q, 1.0), put.call(p, 1.0), Vector3(0, o.x, -o.y))


# A rubber foot: a boot over the tube's end, its sole round at the edge (_stands), the end of the leg in its middle.
static func _foot(k: Dictionary, part: String, p: Vector3, c: Color) -> void:
	var prof := [[0.0, -SOLE, c]]
	for i in 6:
		var a := PI * 0.5 * i / 5.0
		prof.append([TIP - SOLE + sin(a) * SOLE, -cos(a) * SOLE])
	prof.append_array([[TIP - 0.0003, 0.007], [TIP - 0.0026, 0.0115], [TIP - 0.003, 0.034], [TIP - 0.004, 0.0362], [R - 0.001, 0.0367]])
	MS._turn(MS._s(k, "x_plastic", part), Transform3D(Basis(), p), prof, 14)


static func _rivet(k: Dictionary, part: String, p: Vector3, sx: float, c: Color) -> void:
	MS._turn(MS._s(k, "x_steel", part), Transform3D(MS._to(Vector3(sx, 0, 0)), p), [[0.0058, 0.0, c.lerp(Color(0.6, 0.6, 0.62, 0.6), 0.35)], [0.0052, 0.0022], [0.003, 0.0034], [0.0, 0.0037]], 10)
