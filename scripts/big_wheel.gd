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
		if Engine.is_in_physics_frame() and _cabins[i].is_inside_tree():
			# (or the floor under a rider is where it was a step ago, till this step is over: 12 mm too high on the way down)
			_cabins[i].get_node("CabinBody").force_update_transform()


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


# Could something that is there be in a cabin at all? (conveyor_belt.gd)
func in_reach(p: Vector3, far: float) -> bool:
	return absf(p.z) <= ROOF.z * 0.5 + far and absf(p.x) <= radius + ROOF.x * 0.5 + far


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
# (its shapes and paint: big_wheel_model.gd)

static var Model: GDScript:   # (read with the first one that is built: rides.gd is read before the menu)
	get:
		if Model == null:
			Model = load("res://scripts/big_wheel_model.gd")
		return Model

static var _made := {}   # "look|radius" -> {the meshes} (kept on disk: map_cache.gd)


# Puts it all under `root`. Gives back how worn its paint is (rides.gd recolor).
func build(look: int, root: Node3D, tint) -> float:
	_look = clampi(look, 0, LOOKS.size() - 1)
	var wear: float = Model.WEAR[_look]
	var key := "%d|%.2f" % [_look, radius]
	if not _made.has(key):
		if _made.size() > 96:   # (pulled about in Creative: don't keep every size it ever had)
			_made.clear()
		var model: RefCounted = Model.new(self, _look)
		_made[key] = {"base": model.base_mesh(), "wheel": model.wheel_mesh(), "cabin": model.cabin_mesh(), "lamps": model.lamps()}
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
	_spin.add_child(_bulbs(made["lamps"]))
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


# Its lamps: [where, when it is lit, how big] each (big_wheel_model.gd `lamps`).
func _bulbs(spots: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Model.G.bulb_mesh(0.05)
	mm.instance_count = spots.size()
	var to: RefCounted = load("res://scripts/multi_fill.gd").of(mm)   # (all in one go: without a window the engine forgets places given one by one)
	for i in spots.size():
		to.set_instance_transform(i, Transform3D(Basis.IDENTITY if spots[i][0].z > 0.0 else Basis(Vector3.UP, PI), spots[i][0]))   # (z: out of the wheel)
		to.set_instance_custom_data(i, Color(spots[i][1], spots[i][2], 0, 0))
	to.done()
	var out := MultiMeshInstance3D.new()
	out.name = "Bulbs"
	out.multimesh = mm
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.set_meta("own_material", true)
	out.material_override = Model.G.bulb_paint("wheel", _look)
	return out
