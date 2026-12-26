# The big wheel (Dec 25): a fairground wheel that turns once a minute. Its cabins hang from pins on the rim, always upright,
# and each is a body that carries whoever stands in it, or on its roof (meta "ride_carry": the cabin's number). rides.gd
# keeps its clock and moves what rides; this file says where the cabins are (`pin`, `place`, `carry`) and builds it.
# Looks: Fairground, Heavenly, Hellish, Rusty. "color" repaints the cabins.
#
# It stands in the XY plane, its axle along z, and turns from the bottom toward +x. It hangs HIGH: a cabin at the bottom has its
# floor 2.6 m up, level with the boarding deck in front of it (stairs at its side), and the tallest angel there can be
# walks about under it. Hung low, a cabin coming down would press whoever stands there into the ground.
# A resized wheel is a bigger or smaller WHEEL (more or fewer cabins): cabins, deck and headroom stay as they are (`fit`).
extends RefCounted

const G = preload("res://scripts/ride_geo.gd")

const LOOKS := ["Fairground", "Heavenly", "Hellish", "Rusty"]
# (all of these first guesses)
const RADIUS := 6.8          # the pins' circle
const RADII := [4.5, 10.0]
const RIM_SPEED := 0.712     # m/s: a turn a minute at that size
const APART := 4.25          # m of rim to a cabin, about: neighbours can't touch (a cabin is 2.4 m high)
const FLOOR_Y := 2.6         # a cabin's floor at the bottom, and the deck
const HANG := 2.25           # a pin over its cabin's floor
const CABIN := Vector3(1.9, 0.12, 1.6)   # its floor
const HEAD := 2.0            # its roof's underside over its floor
const WALL := 0.85           # the walls at its two ends; the long sides are open
const ROOF := Vector3(2.0, 0.2, 1.64)
const RING_Z := 1.05
const RING := Vector2(0.24, 0.1)         # the rings: across, thick
const DECK := Rect2(-2.2, 0.86, 4.4, 2.54)   # (x, z)
const STAIR_Z := [2.2, 3.4]
const STEPS := 13
const TREAD := 0.28
const FOOT_X := 4.2
const FOOT_Z := 1.9
const TOP_Z := 1.5           # the legs, at the axle
const STAYS := 0.001         # m: somebody who moved less than that since the last step didn't move

var radius := RADIUS
var count := 10

var _look := 0
var _spin: Node3D
var _cabins: Array[Node3D] = []


static func size() -> Vector3:
	return Vector3((RADIUS + CABIN.x * 0.5 + 0.05) * 2.0, FLOOR_Y + HANG + RADIUS * 2.0 + RING.x * 0.5, (DECK.end.y + 0.06) * 2.0)


# The wheel for a piece of this scale (its breadth says how big). True: it isn't what it was.
func fit(scale: Vector3) -> bool:
	var r := snappedf(clampf(size().x * absf(scale.x) * 0.5 - CABIN.x * 0.5 - 0.05, RADII[0], RADII[1]), 0.05)
	if is_equal_approx(r, radius):
		return false
	radius = r
	count = floori(TAU * r / APART)
	return true


# ---------------------------------------------------------------- where things are

func axle() -> float:
	return FLOOR_Y + HANG + radius


func _turn(own: float) -> float:
	var period := TAU * radius / RIM_SPEED
	return TAU * fposmod(own, period) / period


func pin(i: int, own: float) -> Vector3:
	var a := TAU * i / count + _turn(own)
	return Vector3(sin(a) * radius, axle() - cos(a) * radius, 0.0)


# ---------------------------------------------------------------- riding (rides.gd)

func pose(own: float) -> void:
	if _spin != null:
		_spin.rotation.z = _turn(own)
	for i in _cabins.size():
		_cabins[i].position = pin(i, own)


func carry(p: Vector3, part: int, o0: float, o1: float) -> Vector3:
	return p if part < 0 or part >= count else p + pin(part, o1) - pin(part, o0)


func turn(_p: Vector3, _part: int, _o0: float, _o1: float) -> float:
	return 0.0   # (its cabins stay upright)


# What stands in a cabin (or on its roof, its beam, the top of an end wall) at the own time `own`: its seat (rides.gd _riders), {}
# when it's in none. `low`: its lowest point, and how far off the floor that may be; `mid`: its middle, from its origin.
func seat(xf: Transform3D, low: float, own: float, mid := Vector3.ZERO, slack := 0.2) -> Dictionary:
	var at_mid := xf * mid
	for i in count:
		var rel := at_mid - pin(i, own)
		var off := INF
		for y: float in _floors(rel):
			if absf(low - pin(i, own).y - y) < absf(off):
				off = low - pin(i, own).y - y
		if absf(off) <= slack:
			xf.origin.y -= off   # (set down exactly: rides.gd's belt says why)
			return seat_here(xf, own, mid, i)
	return {}


# The heights over its pin of what one can stand on in a cabin, there.
static func _floors(rel: Vector3) -> Array:
	var out := []
	var x := absf(rel.x)
	var z := absf(rel.z)
	if x <= CABIN.x * 0.5 and z <= CABIN.z * 0.5:
		out.append(-HANG)
		if x >= CABIN.x * 0.5 - 0.08:
			out.append(WALL - HANG)
	if x <= ROOF.x * 0.5 and z <= ROOF.z * 0.5:
		out.append(HEAD - HANG + ROOF.y)
		if x <= 0.1:
			out.append(0.07)
	return out


func seat_here(xf: Transform3D, own := 0.0, mid := Vector3.ZERO, part := 0) -> Dictionary:
	return {"i": part, "at": xf * mid - pin(part, own), "b": xf.basis, "m": mid, "from": own}


func place(k: Dictionary, own: float) -> Transform3D:
	return Transform3D(k["b"], pin(k["i"], own) + (k["at"] as Vector3) - (k["b"] as Basis) * (k["m"] as Vector3))


# (as conveyor_belt.gd's)
func stay(k: Dictionary, before: Dictionary) -> void:
	if before.get("i", -1) == k["i"]:
		var a: Vector3 = k["at"]
		var b: Vector3 = before["at"]
		if Vector2(a.x - b.x, a.z - b.z).length() < STAYS:
			k["at"] = Vector3(b.x, a.y, b.z)


# Its seat goes on to the own time `own`. [a wall holds it: never; how far it was turned: not at all]
func step_on(k: Dictionary, own: float, _space: PhysicsDirectSpaceState3D, _world: Transform3D, _shape: Shape3D, _rel: Transform3D) -> Array:
	k["from"] = own
	return [false, 0.0]


# The cabin that carries a body at p, -2: none.
func part_at(p: Vector3, own: float) -> int:
	for i in count:
		var rel := p - pin(i, own)
		if absf(rel.x) <= ROOF.x * 0.5 and absf(rel.z) <= ROOF.z * 0.5 and rel.y > -HANG - 0.3 and rel.y < 1.6:
			return i
	return -2


# ...and exactly: the one that something stands on, whose lowest point is as high as p, under its middle.
func floor_at(p: Vector3, own: float, slack: float) -> int:
	for i in count:
		var rel := p - pin(i, own)
		if _floors(rel).any(func(y: float) -> bool: return absf(rel.y - y) <= slack):
			return i
	return -2


func lift(p: Vector3) -> Vector3:
	return p


# How fast it may be taking along a body at p (m/s): only in and on the cabins (and as far out as a body hangs over).
func speed_at(p: Vector3, own: float) -> float:
	for i in count:
		var rel := p - pin(i, own)
		if absf(rel.x) <= ROOF.x * 0.5 + 0.35 and absf(rel.z) <= ROOF.z * 0.5 + 0.35 and rel.y > -HANG - 0.15 and rel.y < 1.6:
			return RIM_SPEED
	return 0.0


func rise_at(p: Vector3, own: float) -> float:
	return speed_at(p, own)


# ---------------------------------------------------------------- solids (all boxes, but the hub)

static func _box(c: Vector3, sz: Vector3, b := Basis.IDENTITY) -> Array:
	var bx := BoxShape3D.new()
	bx.size = sz
	return [bx, Transform3D(b, c)]


# A cabin, from its pin: what it is made of is also what you bump into.
static func _cabin_solids() -> Array:
	var out := [_box(Vector3(0, -HANG - CABIN.y * 0.5, 0), CABIN), _box(Vector3(0, HEAD - HANG + ROOF.y * 0.5, 0), ROOF),
			_box(Vector3(0, 0.01, 0), Vector3(0.2, 0.12, ROOF.z))]
	for x in [-1.0, 1.0]:
		out.append(_box(Vector3(x * (CABIN.x * 0.5 - 0.04), -HANG + WALL * 0.5, 0), Vector3(0.08, WALL, CABIN.z)))
		for z in [-1.0, 1.0]:
			out.append(_box(Vector3(x * (CABIN.x * 0.5 - 0.04), -HANG + HEAD * 0.5, z * (CABIN.z * 0.5 - 0.04)), Vector3(0.07, HEAD, 0.07)))
	return out


# What stands still: the rings too. They are the same all the way round, so they needn't turn, and nobody is carried by one.
func _solids() -> Array:
	var out := []
	var h := axle()
	var n := maxi(36, ceili(radius * 6.0))
	for z in [-RING_Z, RING_Z]:
		for i in n:
			var b := Basis(Vector3.BACK, TAU * (i + 0.5) / n)
			out.append(_box(Vector3(0, h, z) + b.x * radius, Vector3(RING.x, 2.0 * (radius + RING.x * 0.5) * tan(PI / n), RING.y), b))
	var hub := CylinderShape3D.new()
	hub.radius = 0.6
	hub.height = TOP_Z * 2.0 + 0.7
	out.append([hub, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, h, 0))])
	for l: Array in _beams():
		out.append(_box((l[0] + l[1]) * 0.5, Vector3(l[2], (l[1] - l[0] as Vector3).length(), l[2]), _along(l[1] - l[0])))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			out.append(_box(Vector3(x * FOOT_X, 0.11, z * FOOT_Z), Vector3(0.9, 0.22, 0.7)))
	# the deck, its posts and rails, the stairs
	out.append(_box(Vector3(0, FLOOR_Y - 0.09, DECK.get_center().y), Vector3(DECK.size.x, 0.18, DECK.size.y)))
	for p: Vector2 in _posts():
		out.append(_box(Vector3(p.x, (FLOOR_Y - 0.18) * 0.5, p.y), Vector3(0.14, FLOOR_Y - 0.18, 0.14)))
	for r: Array in _rails():
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		for y in [0.5, 0.97]:
			out.append(_box((a + b) * 0.5 + Vector3.UP * y, Vector3(0.06, 0.06, a.distance_to(b)), Basis.looking_at(b - a)))
		for e in [a, b]:
			out.append(_box(e + Vector3.UP * 0.5, Vector3(0.07, 1.0, 0.07)))
	for i in STEPS - 1:
		var s := _step(i)
		out.append(_box(Vector3(s.x, s.y - 0.12, (STAIR_Z[0] + STAIR_Z[1]) * 0.5), Vector3(TREAD + 0.04, 0.24, STAIR_Z[1] - STAIR_Z[0])))
	return out


# [from, to, thick]: the legs and what ties them, front and back.
func _beams() -> Array:
	var h := axle()
	var out := []
	for z in [-1.0, 1.0]:
		var head := Vector3(0, h, z * TOP_Z)
		for x in [-1.0, 1.0]:
			out.append([Vector3(x * FOOT_X, 0.2, z * FOOT_Z), head + Vector3(x * 0.12, -0.05, 0), 0.24])
		for up in [0.56, 0.78]:
			var a := Vector3(-FOOT_X, 0.2, z * FOOT_Z).lerp(head, up)
			out.append([a, a * Vector3(-1, 1, 1), 0.14])
	return out


static func _along(v: Vector3) -> Basis:
	var y := v.normalized()
	var z := Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT
	var x := y.cross(z).normalized()
	return Basis(x, y, x.cross(y))


# The deck's posts (x, z).
static func _posts() -> Array:
	var out := []
	for x in [DECK.position.x + 0.12, DECK.end.x - 0.12]:
		for z in [DECK.position.y + 0.12, DECK.end.y - 0.12]:
			out.append(Vector2(x, z))
	return out


# Its railings: [from, to] at their feet. None nearer than 0.65 m to the cabins, or one's end could pinch somebody against it.
static func _rails() -> Array:
	var x0 := DECK.position.x + 0.05
	var x1 := DECK.end.x - 0.05
	var z1 := DECK.end.y - 0.05
	var y := FLOOR_Y
	var out := [[Vector3(x0, y, z1), Vector3(0, y, z1)], [Vector3(0, y, z1), Vector3(x1, y, z1)], [Vector3(x1, y, z1), Vector3(x1, y, 1.5)],
			[Vector3(x0, y, 1.5), Vector3(x0, y, STAIR_Z[0] - 0.05)]]
	var a := _step(0)
	var b := _step(STEPS - 2)
	for z in [STAIR_Z[0] + 0.04, STAIR_Z[1] - 0.05]:
		out.append([Vector3(a.x, a.y, z), Vector3(b.x, b.y, z)])
	return out


# The top of a step's middle, 0 the highest (one down from the deck). The stairs go down toward -x, where the cabins come from.
static func _step(i: int) -> Vector3:
	return Vector3(DECK.position.x - TREAD * (i + 0.5), FLOOR_Y * (STEPS - 1 - i) / STEPS, 0.0)


# ---------------------------------------------------------------- the model

# per look: [cabins, their second color, trim, its finish, rings, legs, deck boards, lamps, medallion, wear]
const PALETTE := [
	[Color(0.82, 0.14, 0.13), Color(0.97, 0.92, 0.8), Color(0.95, 0.76, 0.34), G.BRASS, Color(0.14, 0.3, 0.55), Color(0.94, 0.92, 0.86), Color(0.52, 0.36, 0.22), Color(1.0, 0.82, 0.5), Color(0.14, 0.3, 0.55), 0.0],
	[Color(0.58, 0.78, 0.97), Color(0.99, 0.98, 0.95), Color(0.95, 0.8, 0.42), G.BRASS, Color(0.97, 0.95, 0.9), Color(0.93, 0.93, 0.95), Color(0.8, 0.76, 0.7), Color(1.0, 0.94, 0.72), Color(0.52, 0.74, 0.97), 0.0],
	[Color(0.5, 0.05, 0.05), Color(0.13, 0.1, 0.11), Color(0.7, 0.42, 0.2), G.BRASS, Color(0.16, 0.13, 0.14), Color(0.2, 0.16, 0.17), Color(0.2, 0.13, 0.11), Color(1.0, 0.36, 0.1), Color(0.34, 0.03, 0.03), 0.0],
	[Color(0.3, 0.52, 0.5), Color(0.82, 0.72, 0.48), Color(0.58, 0.54, 0.48), G.STEEL, Color(0.5, 0.4, 0.33), Color(0.58, 0.58, 0.54), Color(0.4, 0.34, 0.28), Color(1.0, 0.8, 0.5), Color(0.42, 0.3, 0.24), 0.75],
]

static var _made := {}   # "look|radius" -> {the meshes}


# Puts it all under `root`. Gives back how worn its paint is (rides.gd recolor).
func build(look: int, root: Node3D, tint) -> float:
	_look = clampi(look, 0, LOOKS.size() - 1)
	var pal: Array = PALETTE[_look]
	var wear: float = pal[9]
	var key := "%d|%.2f" % [_look, radius]
	if not _made.has(key):
		if _made.size() > 24:   # (pulled about in Creative: don't keep every size it ever had)
			_made.clear()
		_made[key] = {"base": _base_mesh(), "wheel": _wheel_mesh(), "cabin": _cabin_mesh(), "lamps": _lamps()}
	var made: Dictionary = _made[key]
	var base := MeshInstance3D.new()
	base.name = "Base"
	base.mesh = made["base"]
	G.dress(base, base.mesh, tint, wear)
	root.add_child(base)
	_spin = Node3D.new()
	_spin.name = "Spin"
	_spin.position.y = axle()
	root.add_child(_spin)
	var rim := MeshInstance3D.new()
	rim.name = "Rings"
	rim.mesh = made["wheel"]
	G.dress(rim, rim.mesh, tint, wear)
	_spin.add_child(rim)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = made["lamps"][0]
	var spots: Array = made["lamps"][1]
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i][0]))
		mm.set_instance_custom_data(i, Color(spots[i][1], 0, 0, 0))
	var lamps := MultiMeshInstance3D.new()
	lamps.name = "Bulbs"
	lamps.multimesh = mm
	lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	G.dress(lamps, mm.mesh, null, 0.0)
	_spin.add_child(lamps)
	_cabins.clear()
	for i in count:
		var c := Node3D.new()
		c.name = "Cabin%d" % i
		root.add_child(c)
		var mi := MeshInstance3D.new()
		mi.name = "Cabin"
		mi.mesh = made["cabin"]
		G.dress(mi, mi.mesh, tint, wear)
		c.add_child(mi)
		c.add_child(load("res://scripts/rides.gd")._body("CabinBody", _cabin_solids(), i))
		_cabins.append(c)
	root.add_child(load("res://scripts/rides.gd")._body("Body", _solids(), -2))
	return wear


# (a lathe's upright turned to point out of the wheel, toward +z, `at` its middle)
static func _facing(at: Vector3, back := false) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 if back else PI * 0.5), at)


static func _bar(g: G, a: Vector3, b: Vector3, r: float, sides: int) -> void:
	g.tube(PackedVector3Array([a, b]), [r], sides, false, false)


# A beam of square section with its long edges taken off, `thick` across, from a to b (closed at b: a stands on something).
static func _beam(g: G, a: Vector3, b: Vector3, thick: float) -> void:
	var f := _along(b - a)
	var h := thick * 0.5
	var e := thick * 0.16
	var pts := [Vector2(h, -h + e), Vector2(h, h - e), Vector2(h - e, h), Vector2(-h + e, h), Vector2(-h, h - e), Vector2(-h, -h + e), Vector2(-h + e, -h), Vector2(h - e, -h)]
	for i in 8:
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[(i + 1) % 8]
		var n := (f.x * (p.x + q.x) + f.z * (p.y + q.y)).normalized()
		g.quad(a + f.x * p.x + f.z * p.y, a + f.x * q.x + f.z * q.y, b + f.x * q.x + f.z * q.y, b + f.x * p.x + f.z * p.y, n)
		if i > 0 and i < 7:
			var o: Vector2 = pts[0]
			g.tri(b + f.x * o.x + f.z * o.y, b + f.x * p.x + f.z * p.y, b + f.x * q.x + f.z * q.y, f.y, f.y, f.y)


# ---- the wheel: two rings, their inner hoops and lacing, spokes, the hub (about the axle)

func _wheel_mesh() -> ArrayMesh:
	var pal: Array = PALETTE[_look]
	var g := G.new()
	var r1 := radius + RING.x * 0.5
	var r0 := radius - RING.x * 0.5
	var hoop := radius - 0.75
	var tie := radius - 2.4       # (nothing goes across between the rings any further out: the cabins swing through there)
	var segs := count * 9
	for z in [-RING_Z, RING_Z]:
		var out := signf(z)
		g.xf = _facing(Vector3(0, 0, z))
		g.paint(pal[4], G.PAINT)
		var t := RING.y * 0.5
		_hoop_side(g, r0, t, segs, false)
		_hoop_side(g, r1, t, segs, true)
		for up in [t, -t]:
			g.lathe([Vector2(r0, up), Vector2(r1, up)], segs, Vector3.ZERO, 0.0, TAU, Vector3.UP * signf(up))
		g.paint(pal[2], pal[3])
		for r in [r0 + 0.02, r1 - 0.02]:
			g.torus(r, 0.014, out * (t + 0.004), segs, 4)
		g.paint(pal[4], G.PAINT)
		g.torus(hoop, 0.032, 0.0, count * 6, 5)
		g.torus(tie, 0.026, 0.0, 40, 5)
		g.xf = Transform3D.IDENTITY
		# lacing between ring and hoop, a pin's two spokes, the pin's boss
		g.paint(pal[5], G.PAINT)
		for i in count * 6:
			var a := TAU * i / (count * 6)
			var b := TAU * (i + 1) / (count * 6)
			_bar(g, _on(r0 + 0.01 if i % 2 == 0 else hoop, a, z), _on(hoop if i % 2 == 0 else r0 + 0.01, b, z), 0.016, 4)
		for i in count:
			var a := TAU * i / count - PI * 0.5
			for side in [-1.0, 1.0]:
				_bar(g, _on(0.78, a + side * 0.24, z), _on(hoop, a + side * 0.035, z), 0.03, 5)
		g.paint(pal[2], pal[3])
		for i in count:
			var a := TAU * i / count - PI * 0.5
			g.xf = _facing(_on(radius, a, z), out < 0.0)
			g.lathe([Vector2(0.1, 0.04), Vector2(0.15, 0.04), Vector2(0.15, 0.07), Vector2(0.06, 0.09), Vector2(0.05, 0.13), Vector2(0.0, 0.14)], 14)
		g.xf = Transform3D.IDENTITY
	g.paint(pal[5], G.PAINT)
	for i in count:
		var a := TAU * (i + 0.5) / count - PI * 0.5
		_bar(g, _on(tie, a, -RING_Z), _on(tie, a, RING_Z), 0.026, 6)
	# the hub: a drum between two flanges
	g.xf = _facing(Vector3.ZERO)
	g.paint(pal[4], G.PAINT)
	g.lathe([Vector2(0.42, -1.0), Vector2(0.5, -0.8), Vector2(0.5, 0.8), Vector2(0.42, 1.0)], 24)
	g.paint(pal[2], pal[3])
	for y in [-0.5, 0.0, 0.5]:
		g.torus(0.5, 0.025, y, 24, 5)
	g.paint(pal[5], G.PAINT)
	for z in [-RING_Z, RING_Z]:
		for k in 2:
			var up := 0.06 if k == 0 else -0.06
			g.lathe([Vector2(0.0, z + up), Vector2(0.84, z + up)], 28, Vector3.ZERO, 0.0, TAU, Vector3.UP * up)
		g.lathe([Vector2(0.84, z - 0.06), Vector2(0.88, z - 0.03), Vector2(0.88, z + 0.03), Vector2(0.84, z + 0.06)], 28)
	g.paint(pal[2], pal[3])
	g.lathe([Vector2(0.14, -TOP_Z - 0.3), Vector2(0.14, TOP_Z + 0.3)], 14)   # the axle, through the legs' heads
	g.xf = Transform3D.IDENTITY
	return g.commit()


static func _on(r: float, a: float, z: float) -> Vector3:
	return Vector3(cos(a) * r, sin(a) * r, z)


# The band of a ring that looks outward (or inward: the lathe's own idea of outside is always outward).
static func _hoop_side(g: G, r: float, t: float, segs: int, outward: bool) -> void:
	for i in segs:
		var a := TAU * i / segs
		var b := TAU * (i + 1) / segs
		var na := Vector3(cos(a), 0.0, -sin(a)) * (1.0 if outward else -1.0)
		var nb := Vector3(cos(b), 0.0, -sin(b)) * (1.0 if outward else -1.0)
		var pa := Vector3(cos(a), 0.0, -sin(a)) * r
		var pb := Vector3(cos(b), 0.0, -sin(b)) * r
		var up := Vector3.UP * t
		g.tri(pa - up, pb - up, pb + up, na, nb, nb)
		g.tri(pa - up, pb + up, pa + up, na, nb, na)


# The face before the hub, seen from all over the map: a sunburst round a disc, with a halo over a pair of horns on it.
func _medallion(g: G, pal: Array, on: Transform3D) -> void:
	g.xf = on
	g.paint(pal[2], pal[3])
	for i in 24:
		var a := TAU * i / 24.0
		var long := 1.12 if i % 2 == 0 else 0.98
		var d := Vector3(cos(a), 0, -sin(a))
		var side := Vector3(sin(a), 0, cos(a)) * 0.075
		var tip := d * long + Vector3.UP * 0.03
		var crest := d * 0.6 + Vector3.UP * 0.075
		for s in [-1.0, 1.0]:
			var foot: Vector3 = d * 0.62 + side * s + Vector3.UP * 0.01
			g.tri(tip, foot, crest, (Vector3.UP + side * s * 9.0).normalized(), (Vector3.UP + side * s * 9.0).normalized(), (Vector3.UP + side * s * 9.0).normalized())
			g.tri(tip, foot, d * 0.6, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN)   # (its back)
	g.paint(pal[8], G.PAINT)
	g.lathe([Vector2(0.0, -0.02), Vector2(0.7, -0.02), Vector2(0.72, 0.0), Vector2(0.72, 0.07), Vector2(0.68, 0.1)], 32)
	g.lathe([Vector2(0.68, 0.1), Vector2(0.4, 0.125), Vector2(0.0, 0.14)], 32, Vector3.ZERO, 0.0, TAU, Vector3.UP)
	g.paint(pal[2], pal[3], 0.0, G.GILT_BEADS if pal[3] == G.BRASS else 1.0)
	g.torus(0.69, 0.035, 0.09, 32, 6)
	g.paint(pal[2], pal[3])
	for side in [1.0, -1.0]:
		var pts := []
		for i in 6:
			var t := i / 5.0
			pts.append(Vector3(side * (0.1 + 0.27 * sin(t * 2.15)), 0.17 + 0.03 * sin(t * PI), 0.3 - 0.52 * t))
		g.tube(G.spline(pts, 3), G.spline_radii([0.08, 0.078, 0.07, 0.055, 0.035, 0.005], 3), 8)
	g.xf = on * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.45)), Vector3(0.0, 0.0, -0.34))
	g.torus(0.24, 0.035, 0.19, 28, 6)
	g.xf = Transform3D.IDENTITY


# ---- a cabin (about its pin)

func _cabin_mesh() -> ArrayMesh:
	var pal: Array = PALETTE[_look]
	var g := G.new()
	var hx := CABIN.x * 0.5
	var hz := CABIN.z * 0.5
	var f := -HANG
	# the floor: chequer plate in a gilt edge, a shallow belly under it
	g.paint((pal[5] as Color).lerp(Color(0.3, 0.31, 0.33), 0.65), G.TREAD)
	_flat(g, hx - 0.03, hz - 0.03, f, true)
	g.paint(pal[2], pal[3])
	_rim(g, [Vector2(-0.03, f), Vector2(-0.008, f), Vector2(0.0, f - 0.01), Vector2(0.0, f - 0.05), Vector2(-0.012, f - 0.06)], hx, hz)
	g.paint(pal[0], G.PAINT, 1.0, 0.8)
	_rim(g, [Vector2(-0.012, f - 0.06), Vector2(-0.03, f - 0.1), Vector2(-0.12, f - CABIN.y)], hx, hz)
	_flat(g, hx - 0.12, hz - 0.12, f - CABIN.y, false)
	# the two ends: a wall with a rolled rail on top, panelled outside; and the four posts
	for x in [-1.0, 1.0]:
		var o := Vector3(x * (hx - 0.04), f + WALL * 0.5 - 0.02, 0)
		g.paint(pal[0], G.PAINT, 1.0, 1.0)
		g.box(Transform3D(Basis.IDENTITY, o), Vector3(0.068, WALL - 0.04, CABIN.z - 0.1))
		g.paint(pal[2], pal[3])
		g.tube(PackedVector3Array([Vector3(o.x, f + WALL - 0.03, -hz + 0.04), Vector3(o.x, f + WALL - 0.03, hz - 0.04)]), [0.042], 8)
		for z in [-1.0, 1.0]:
			g.paint(pal[2], G.TWIST if pal[3] == G.BRASS else pal[3])
			_bar(g, Vector3(o.x, f - 0.01, z * (hz - 0.04)), Vector3(o.x, f + HEAD + 0.02, z * (hz - 0.04)), 0.032, 8)
			g.paint(pal[1], G.PAINT)
			_raised(g, Vector3(x * (hx - 0.006), f + WALL * 0.5 - 0.02, z * 0.35), x, Vector2(0.58, WALL - 0.24), 0.02)
			g.paint(pal[0], G.PAINT, 1.0, 1.0)
			_raised(g, Vector3(x * (hx + 0.014), f + WALL * 0.5 - 0.02, z * 0.35), x, Vector2(0.44, WALL - 0.38), 0.014)
		# between the panels, a small halo and horns
		_crest(g, pal, Transform3D(Basis(Vector3.UP, PI * 0.5 * x), Vector3(x * (hx - 0.006), f + WALL * 0.52, 0)), 0.1)
	_canopy(g, pal, f + HEAD)
	# the hanger: a beam under the axle, the axle itself out to the rings
	g.paint(pal[2], pal[3])
	g.tube(PackedVector3Array([Vector3(0, 0, -RING_Z - 0.06), Vector3(0, 0, RING_Z + 0.06)]), [0.045], 10)
	return g.commit()


# A flat rectangle at height y, facing up or down.
static func _flat(g: G, hx: float, hz: float, y: float, up: bool) -> void:
	g.quad(Vector3(-hx, y, -hz), Vector3(hx, y, -hz), Vector3(hx, y, hz), Vector3(-hx, y, hz), Vector3.UP if up else Vector3.DOWN)


# A moulding round a rectangle: its points [outward from the edge, y], hard-edged, corners mitred.
static func _rim(g: G, prof: Array, hx: float, hz: float) -> void:
	for i in prof.size() - 1:
		var p: Vector2 = prof[i]
		var q: Vector2 = prof[i + 1]
		var way := q - p
		var n := Vector2(-way.y, way.x).normalized()
		for s in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var side := Vector2(-s.y, s.x)
			var pts := []
			for e: Array in [[p, -1.0], [p, 1.0], [q, 1.0], [q, -1.0]]:
				var c: Vector2 = s * (Vector2(hx, hz) + Vector2.ONE * (e[0] as Vector2).x) + side * (Vector2(hx, hz) + Vector2.ONE * (e[0] as Vector2).x) * float(e[1])
				pts.append(Vector3(c.x, (e[0] as Vector2).y, c.y))
			g.quad(pts[0], pts[1], pts[2], pts[3], Vector3(s.x * n.x, n.y, s.y * n.x).normalized())


# A panel standing out of a wall that faces +-x: a face and four bevels. `sz`: along z, up.
static func _raised(g: G, c: Vector3, x: float, sz: Vector2, deep: float) -> void:
	var a := []
	var b := []
	for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		a.append(c + Vector3(-x * 0.004, k.y * sz.y * 0.5, k.x * sz.x * 0.5))
		b.append(c + Vector3(x * deep, k.y * (sz.y * 0.5 - deep), k.x * (sz.x * 0.5 - deep)))
	g.quad(b[0], b[1], b[2], b[3], Vector3(x, 0, 0))
	for k in 4:
		var mid: Vector3 = (a[k] + a[(k + 1) % 4]) * 0.5 - c
		g.quad(a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k], (mid.normalized() + Vector3(x, 0, 0)).normalized())


# A halo over a pair of horns, flat against something (x across, y up, z out of it).
static func _crest(g: G, pal: Array, on: Transform3D, r: float) -> void:
	g.paint(pal[2], pal[3])
	g.xf = on
	for side in [1.0, -1.0]:
		var pts := []
		for i in 4:
			var t := i / 3.0
			pts.append(Vector3(side * r * (0.14 + 0.44 * sin(t * 2.1)), r * (-0.9 + 1.2 * t), 0.01 + 0.012 * sin(t * PI)))
		g.tube(PackedVector3Array(pts), [r * 0.16, r * 0.15, r * 0.1, r * 0.01], 5)
	g.xf = on * Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled_local(Vector3(1.0, 1.0, 0.45)), Vector3(0.0, r * 0.85, 0.014))
	g.torus(r * 0.5, r * 0.08, 0.0, 12, 3)
	g.xf = Transform3D.IDENTITY


# The roof: a low striped canopy, flat enough to stand on, its lit underside, a scalloped valance all round.
func _canopy(g: G, pal: Array, y: float) -> void:
	var hx := ROOF.x * 0.5
	var hz := ROOF.z * 0.5
	var top := y + ROOF.y
	g.paint(pal[1], G.LIT)
	_flat(g, hx - 0.02, hz - 0.02, y + 0.012, false)
	g.paint(pal[2], pal[3])
	_rim(g, [Vector2(-0.1, top), Vector2(-0.03, top - 0.012), Vector2(0.0, top - 0.04), Vector2(0.0, y + 0.03), Vector2(-0.02, y + 0.012)], hx, hz)
	var n := 8
	for i in n:   # stripes from end to end
		var x0 := lerpf(-hx + 0.1, hx - 0.1, float(i) / n)
		var x1 := lerpf(-hx + 0.1, hx - 0.1, float(i + 1) / n)
		if i % 2 == 0:
			g.paint(pal[0], G.PAINT, 1.0, 1.0)
		else:
			g.paint(pal[1], G.PAINT)
		g.quad(Vector3(x0, top, -hz + 0.1), Vector3(x1, top, -hz + 0.1), Vector3(x1, top, hz - 0.1), Vector3(x0, top, hz - 0.1), Vector3.UP)
	# the ridge that takes in the axle
	g.paint(pal[2], pal[3])
	g.box(Transform3D(Basis.IDENTITY, Vector3(0, top + 0.05, 0)), Vector3(0.17, 0.104, ROOF.z - 0.02))
	for s: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		var side := Vector3(s.z, 0, -s.x)
		var half := hx if s.x == 0.0 else hz
		var out := (hz if s.x == 0.0 else hx) + 0.006
		var m := 6 if s.x == 0.0 else 5
		for i in m:
			var w := half * 2.0 / m
			var c := s * out + side * (-half + w * (i + 0.5)) + Vector3.UP * (y + 0.062)
			if i % 2 == 0:
				g.paint(pal[0], G.PAINT, 1.0, 1.0)
			else:
				g.paint(pal[1], G.PAINT)
			var line := [Vector2(-w * 0.5, 0.0), Vector2(w * 0.5, 0.0), Vector2(w * 0.5, -0.05)]
			for k in 3:
				var a := PI * (k + 1) / 4.0
				line.append(Vector2(cos(a) * w * 0.5, -0.05 - sin(a) * 0.055))
			line.append(Vector2(-w * 0.5, -0.05))
			g.card(c, side, Vector3.UP, line, 0.01)


# ---- what stands still: the legs, their feet, the medallions, the deck and its stairs

func _base_mesh() -> ArrayMesh:
	var pal: Array = PALETTE[_look]
	var g := G.new()
	for l: Array in _beams():
		g.paint(pal[5], G.PAINT)
		_beam(g, l[0], l[1], l[2])
	for z in [-1.0, 1.0]:
		# the axle's bearing, and the feet
		g.paint(pal[4], G.PAINT)
		g.xf = _facing(Vector3(0, axle(), z * TOP_Z))
		g.lathe([Vector2(0.0, 0.17), Vector2(0.36, 0.17), Vector2(0.4, 0.14), Vector2(0.4, -0.14), Vector2(0.36, -0.17), Vector2(0.0, -0.17)], 24)
		g.xf = Transform3D.IDENTITY
		for x in [-1.0, 1.0]:
			g.paint(Color(0.62, 0.6, 0.57), G.STONE)
			_block(g, Vector3(x * FOOT_X, 0.0, z * FOOT_Z), Vector3(0.9, 0.22, 0.7))
			g.paint(pal[2], G.STEEL)
			_block(g, Vector3(x * FOOT_X, 0.219, z * FOOT_Z), Vector3(0.46, 0.03, 0.42))
	for back in [0.0, PI]:   # (on the legs, not the wheel: it stays upright)
		_medallion(g, pal, Transform3D(Basis(Vector3.UP, back), Vector3(0, axle(), 0)) * _facing(Vector3(0, 0, TOP_Z + 0.26)))
	_deck(g, pal)
	return g.commit()


# A block standing at `foot` with its upper edges taken off (no underside: it stands on something).
static func _block(g: G, foot: Vector3, sz: Vector3) -> void:
	var was := g.xf
	g.xf = was * Transform3D(Basis.IDENTITY, foot)
	var e := minf(0.02, sz.y * 0.3)
	_rim(g, [Vector2(-e, sz.y), Vector2(0.0, sz.y - e), Vector2(0.0, 0.0)], sz.x * 0.5, sz.z * 0.5)
	_flat(g, sz.x * 0.5 - e, sz.z * 0.5 - e, sz.y, true)
	g.xf = was


func _deck(g: G, pal: Array) -> void:
	var y := FLOOR_Y
	var mid := DECK.get_center().y
	# boards, over two beams and a skirt
	var n := 14
	for i in n:
		var w := DECK.size.y / n
		var c := Color(pal[6])
		var k := 0.88 + 0.24 * fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
		g.paint(Color(c.r * k, c.g * k, c.b * k), G.MATTE)
		g.box(Transform3D(Basis.IDENTITY, Vector3(0, y - 0.025, DECK.position.y + w * (i + 0.5))), Vector3(DECK.size.x, 0.05, w - 0.012))
	g.paint(pal[5], G.PAINT)
	for z in [DECK.position.y + 0.12, DECK.end.y - 0.12]:
		g.box(Transform3D(Basis.IDENTITY, Vector3(0, y - 0.117, z)), Vector3(DECK.size.x - 0.06, 0.126, 0.1))
	for x in [DECK.position.x + 0.12, 0.0, DECK.end.x - 0.12]:
		g.box(Transform3D(Basis.IDENTITY, Vector3(x, y - 0.115, mid)), Vector3(0.1, 0.122, DECK.size.y - 0.34))
	for p: Vector2 in _posts():
		_beam(g, Vector3(p.x, 0.0, p.y), Vector3(p.x, y - 0.16, p.y), 0.14)
	# braces under it, at the back
	for s in [-1.0, 1.0]:
		var z := DECK.end.y - 0.12
		_beam(g, Vector3(s * (DECK.end.x - 0.12), 1.75, z), Vector3(s * (DECK.end.x - 0.85), y - 0.14, z), 0.07)
	# railings
	for r: Array in _rails():
		_railing(g, pal, r[0], r[1])
	# the stairs: treads on two strings, open behind
	for i in STEPS - 1:
		var s := _step(i)
		g.paint(Color(pal[6]), G.MATTE)
		g.box(Transform3D(Basis.IDENTITY, Vector3(s.x + 0.01, s.y - 0.025, (STAIR_Z[0] + STAIR_Z[1]) * 0.5)), Vector3(TREAD + 0.03, 0.05, STAIR_Z[1] - STAIR_Z[0] - 0.1))
		g.paint(pal[2], pal[3])
		g.box(Transform3D(Basis.IDENTITY, Vector3(s.x - TREAD * 0.5 - 0.003, s.y - 0.024, (STAIR_Z[0] + STAIR_Z[1]) * 0.5)), Vector3(0.016, 0.054, STAIR_Z[1] - STAIR_Z[0] - 0.106))
	g.paint(pal[5], G.PAINT)
	var a := _step(0)
	var b := _step(STEPS - 2)
	var way := (b - a).normalized()
	for z in [STAIR_Z[0] + 0.03, STAIR_Z[1] - 0.03]:
		var from := Vector3(a.x, a.y - 0.08, z) - way * 0.2
		var to := Vector3(b.x, b.y - 0.08, z)
		g.box(Transform3D(_along(way), (from + to) * 0.5), Vector3(0.24, from.distance_to(to), 0.05))


# A railing between two posts: a round rail on top, one half way, uprights.
static func _railing(g: G, pal: Array, a: Vector3, b: Vector3) -> void:
	g.paint(pal[5], G.PAINT)
	for e in [a, b]:
		_beam(g, e - Vector3.UP * 0.02, e + Vector3.UP * 0.98, 0.06)
	g.paint(pal[2], pal[3])
	g.tube(PackedVector3Array([a + Vector3.UP, b + Vector3.UP]), [0.034], 8)
	for e in [a, b]:
		g.ellipsoid(e + Vector3.UP * 1.05, Vector3.ONE * 0.055, 5, 8)
	g.paint(pal[5], G.PAINT)
	_bar(g, a + Vector3.UP * 0.5, b + Vector3.UP * 0.5, 0.022, 6)
	_bar(g, a + Vector3.UP * 0.12, b + Vector3.UP * 0.12, 0.022, 6)


# ---- the lamps: round both rings and along the spokes, chasing (rides.gd clock). [their mesh, [[where, when], ...]]
func _lamps() -> Array:
	var g := G.new()
	g.paint(PALETTE[_look][7], G.BULB)
	g.ellipsoid(Vector3.ZERO, Vector3.ONE * 0.05, 3, 5)
	var spots := []
	for z in [-1.0, 1.0]:
		var n := count * 8
		for i in n:
			spots.append([_on(radius, TAU * (i + 0.5) / n - PI * 0.5, z * (RING_Z + RING.y * 0.5 + 0.03)), 4.0 * i / n])
		for i in count:
			for k in 5:
				var t := (k + 1.0) / 6.0
				spots.append([_on(lerpf(1.1, radius - 0.95, t), TAU * i / count - PI * 0.5, z * (RING_Z + 0.05)), t])
	return [g.commit(), spots]
