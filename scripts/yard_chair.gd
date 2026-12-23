# The folding chair (yard_props.gd): a bent steel tube for the front legs and the back, a pressed steel seat, two rear legs and
# two short links. It folds as a real one does, a four-bar linkage: the seat turns on the front frame (A), the rear legs on the
# back of the seat (B), and each link holds a rear leg (C) to the frame just above the seat (D). Lift the seat and the legs
# come in by themselves. `u` is how open it is: 1 open, 0 folded, when it stands on its four feet as a narrow A.
# The lengths were searched for: folded, the feet have to be level, ~10 cm apart, and the chair leaning back a little.
# All our own shape. Metres. In the frame's own terms: s up along its tube from the front foot, r square to it, backward.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const MS = preload("res://scripts/medieval_shapes.gd")

const SC := 0.93
const LEAN := 27.0                 # degrees the frame leans back, open
const PIVOT := 0.465 * SC          # A over the feet's middles
const BACK := 0.075 * SC           # B behind A...
const DROP := 0.02 * SC            # ...and under it
const LINK_UP := 0.076 * SC        # D above A, along the tube
const REAR_UP := 0.0923 * SC       # C above B
const REAR_LEAN := 6.98            # degrees the line from the rear foot to B leans, open
const REAR_TURN := -20.0           # ...and the line from B to C from that
const TURN := 107.28               # degrees the seat turns up to fold it

const TIP := 0.0165                # a rubber foot's radius: it stands on the round of it, however it leans
const TALL := 0.835                # the tube, foot to top
const HALF := 0.226                # its middle, from the chair's
const REAR := 0.195                # the rear legs', inside it
const SEAT := 0.177                # the seat's half width, inside them
const R := 0.0115
const FRONT_EDGE := 0.29           # the seat: from A forward, and back
const REAR_EDGE := -0.098
const TOP := 0.0125                # its top over A

const LOOKS := {"black": Color(0.035, 0.035, 0.04, 0.75), "white": Color(0.88, 0.88, 0.86, 0.65), "red": Color(0.7, 0.06, 0.06, 0.7), "blue": Color(0.08, 0.27, 0.56, 0.7)}
# where the middle of it is, from half way between its feet: open, folded (measured, so it stays over its own spot)
const MID := Vector2(0.0, 0.0)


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


# {part: its place}: front +z, the ground at y = 0, half way between the feet at z = 0 (then moved on by MID).
static func places(u: float) -> Dictionary:
	var k := at(u)
	var l := _laid
	var foot: Vector2 = k["foot"]
	var lean := atan2(foot.x, foot.y)   # (both feet on the ground)
	var mid := foot.length() * 0.5 - lerpf(MID.y, MID.x, u)
	# the frame's own node: y up its tube, z out of its front
	var frame := Transform3D(Basis(Vector3.RIGHT, -lean), Vector3(0, TIP, mid))
	var put := func(p: Vector2, turned: float) -> Transform3D: return frame * Transform3D(Basis(Vector3.RIGHT, turned), Vector3(0, p.x, -p.y))
	return {
		"Frame": frame,
		# (open, the seat lies level: its own z is forward)
		"Seat": put.call(l["A"], deg_to_rad(LEAN) - float(k["turn"])),
		"Rear": put.call(foot, -(_rear_way() + float(k["leg"]))),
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
		_bar(MS._s(k, "x_enamel", "Link"), sx * (HALF + REAR) * 0.5, Vector2.ZERO, Vector2(l["link"], 0), 0.0085, 0.0042, steel)


# How high the tube is over the front foot, x from the middle, and its path: straight up, then over in a round arch.
static func _arch(t: float) -> Vector2:   # (t 0..1: from where it starts to bend to the middle of its top)
	var a := t * PI * 0.5
	return Vector2(HALF * pow(cos(a), 0.82), lerpf(BEND, TALL, pow(sin(a), 0.82)))
const BEND := 0.655


static func _arch_y(x: float) -> float:
	var f := clampf(absf(x) / HALF, 0.0, 1.0)
	return lerpf(BEND, TALL, pow(sin(acos(pow(f, 1.0 / 0.82))), 0.82))


static func _frame(k: Dictionary, c: Color, rubber: Color) -> void:
	var st := MS._s(k, "x_enamel", "Frame")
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
		for y: float in [(_laid["A"] as Vector2).x, (_laid["D"] as Vector2).x]:
			_rivet(k, "Frame", Vector3(sx * (HALF + R - 0.001), y, 0), sx, c)
	# the back: a pressed panel that fills the arch, a little hollow, its lower edge rolled
	var cols := 20
	var rows := 7
	var low := func(x: float) -> float: return lerpf(0.612, 0.588, pow(absf(x) / HALF, 2.0))
	var skin := func(side: float) -> Callable:
		return func(i: int, j: int) -> Array:
			var x := -(HALF - 0.003) * cos(PI * j / cols)
			var y0: float = low.call(x)
			var y1 := _arch_y(x) - 0.003
			var y := lerpf(y0, y1, [0.0, 0.05, 0.13, 0.3, 0.55, 0.8, 0.93, 1.0][i])
			var edge := minf(minf(y - y0, y1 - y), (HALF - absf(x)) * 0.8)
			var z := -0.017 * (1.0 - pow(x / HALF, 2.0)) - 0.0035 * smoothstep(0.012, 0.024, edge)
			return [Vector3(x, y, z + side * 0.0013), c, Vector2(x, y)]
	MS._sheet(st, rows, cols, skin.call(1.0), Vector3.BACK, 0.3)
	MS._sheet(st, rows, cols, skin.call(-1.0), Vector3.FORWARD, 0.35)
	var roll := []
	for j in cols + 1:
		var x := -(HALF - 0.003) * cos(PI * j / cols)
		roll.append(Vector3(x, float(low.call(x)) - 0.001, -0.017 * (1.0 - pow(x / HALF, 2.0))))
	FK.sweep(st, roll, roll.map(func(_p) -> float: return 0.0036), c, 8, 0.4, Vector3.BACK)


# A loop round the seat, `inset` in from its edge, `n` points (from above, turning from the front right).
static func _loop(inset: float, n: int, i: int) -> Vector2:
	var x1 := SEAT - inset
	var z1 := FRONT_EDGE - inset
	var z0 := REAR_EDGE + inset
	var per := n / 4
	var q := (i / per) % 4
	var a := PI * 0.5 * (i % per) / (per - 1)
	var front := q == 0 or q == 1
	var r := maxf((0.062 if front else 0.026) - inset, 0.002)
	var c := Vector2((x1 - r) * (1.0 if q == 0 or q == 3 else -1.0), (z1 - r) if front else (z0 + r))
	return c + Vector2.from_angle(a + q * PI * 0.5) * r


static func _seat(k: Dictionary, c: Color) -> void:
	var st := MS._s(k, "x_enamel", "Seat")
	var n := 32
	# [how much of the loop (0 its middle), inset, height over A, a new smooth group?]
	var prof := [[0.0, 0.03, -0.0075], [0.45, 0.03, -0.0068], [0.8, 0.03, -0.004], [1.0, 0.03, -0.001], [1.0, 0.016, 0.0], [1.0, 0.007, -0.0025], [1.0, 0.0015, -0.0085], [1.0, 0.0, -0.016],
			[1.0, 0.0, -0.0405], [1.0, 0.0015, -0.0425], [1.0, 0.004, -0.0425], [1.0, 0.0055, -0.0405], [1.0, 0.0055, -0.014], [1.0, 0.012, -0.0065], [0.8, 0.03, -0.0075], [0.0, 0.03, -0.0105]]
	var mid := Vector2(0, (FRONT_EDGE + REAR_EDGE) * 0.5)
	var spot := func(i: int, j: int) -> Array:
		var p: Array = prof[i]
		var q := mid + (_loop(p[1], n, j % n) - mid) * float(p[0])
		return [Vector3(q.x, TOP + float(p[2]), q.y), c, Vector2(q.x, q.y)]
	FK.grp(st, 0.5)
	for i in prof.size() - 1:
		for j in n:
			var a: Array = spot.call(i, j)
			var b: Array = spot.call(i + 1, j)
			var d: Array = spot.call(i, j + 1)
			var e: Array = spot.call(i + 1, j + 1)
			# (outward: the loops go out, down and back in underneath)
			var way := ((b[0] as Vector3) - a[0] + e[0] - d[0]).cross((e[0] as Vector3) - b[0] + d[0] - a[0])
			if (a[0] as Vector3).distance_to(d[0]) > 1e-5:
				FK.tri(st, a, b, d, way)
			if (b[0] as Vector3).distance_to(e[0]) > 1e-5:
				FK.tri(st, d, b, e, way)
	for sx: float in [-1.0, 1.0]:   # the pin it turns on, across to the frame
		FK.sweep(st, [Vector3(sx * (SEAT - 0.003), 0, 0), Vector3(sx * (HALF - R + 0.003), 0, 0)], [0.0055, 0.0055], c, 8, 0.6, Vector3.UP)


static func _rear(k: Dictionary, c: Color, rubber: Color) -> void:
	var st := MS._s(k, "x_enamel", "Rear")
	var l := _laid
	var way := _rear_way()
	var into := func(p: Vector2) -> Vector2: return (p - (l["foot"] as Vector2)).rotated(-way)   # (along the leg, and behind it)
	var B: Vector2 = into.call(l["B"])
	var C: Vector2 = into.call(l["C"])
	var top := C.x + 0.017
	for sx: float in [-1.0, 1.0]:
		FK.sweep(st, [Vector3(sx * REAR, 0, 0), Vector3(sx * REAR, top - 0.006, 0), Vector3(sx * REAR, top - 0.001, 0), Vector3(sx * REAR, top + 0.003, 0)], [R, R, R * 0.8, R * 0.42], c, 12, 0.1, Vector3.BACK)
		_foot(k, "Rear", Vector3(sx * REAR, 0, 0), rubber)
		# an ear for each pin: the seat's inside the leg, the link's outside
		_bar(st, sx * (REAR - R - 0.0012), Vector2(B.x, 0), B, 0.0095, 0.003, c)
		_bar(st, sx * (REAR + R + 0.0006), Vector2(C.x, 0), C, 0.0085, 0.003, c)
		FK.sweep(st, [Vector3(sx * (SEAT - 0.003), B.x, -B.y), Vector3(sx * (REAR - R + 0.002), B.x, -B.y)], [0.005, 0.005], c, 8, 0.6, Vector3.UP)
		_rivet(k, "Rear", Vector3(sx * ((HALF + REAR) * 0.5 + 0.0015), C.x, -C.y), sx, c)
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


# A rubber foot: a cap over the tube's end, round underneath, its middle where the tube starts.
static func _foot(k: Dictionary, part: String, p: Vector3, c: Color) -> void:
	var prof := [[0.0, -TIP, c]]
	for i in range(1, 6):
		var a := PI * 0.5 * i / 5.0
		prof.append([sin(a) * TIP, -cos(a) * TIP])
	prof.append_array([[TIP, 0.004], [TIP - 0.001, 0.034], [TIP - 0.0025, 0.0365], [R - 0.001, 0.037]])
	MS._turn(MS._s(k, "x_plastic", part), Transform3D(Basis(), p), prof, 14)


static func _rivet(k: Dictionary, part: String, p: Vector3, sx: float, c: Color) -> void:
	MS._turn(MS._s(k, "x_steel", part), Transform3D(MS._to(Vector3(sx, 0, 0)), p), [[0.0058, 0.0, c.lerp(Color(0.6, 0.6, 0.62, 0.6), 0.35)], [0.0052, 0.0022], [0.003, 0.0034], [0.0, 0.0037]], 10)
