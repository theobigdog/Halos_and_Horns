# The conveyor belt (Dec 25): a closed loop of overlapping plates that carries whatever is on it, two straights and two
# half circles, always level. rides.gd keeps its clock and moves what rides; this file says where a thing on it is
# (`place`, `carry`, `turn`), finds the walls it goes through (`way_ahead`), and builds it.
# Looks: Factory, Heavenly, Hellish, Rusty. "color" repaints the side panels.
#
# Where: `s` is metres along the belt's middle line, `d` metres outward from it. It runs anticlockwise seen from above:
# the front lane (+z) toward +x, round the right end, back along -z, round the left end. What stands on it keeps its s and
# d, and turns with the plates in the bends, as rigidly as they do (out at the rim it goes a little faster than SPEED).
# A resized belt has a longer or wider LOOP: the belt itself is always 1.4 m across (`fit`).
extends RefCounted

const G = preload("res://scripts/ride_geo.gd")

const LOOKS := ["Factory", "Heavenly", "Hellish", "Rusty"]
# (all of these first guesses)
const SPEED := 1.2       # m/s
const HALF := 0.7        # half the belt's width
const RAIL := 0.1        # the rail either side of it
const EDGE := HALF + RAIL
const TOP := 0.6         # its top: higher than a step (player.gd STEP_HEIGHT), so you jump on
const LIP := 0.01        # m the rails lie lower, so that whatever is pushed sideways slides off
const RUN := 7.0         # a straight
const BEND := 1.5        # the middle line's radius in the bends
const RUNS := [2.0, 40.0]
const BENDS := [1.0, 6.0]
const TOPS := [0.3, 1.0]
const ISLAND := 1.6      # m: a gap narrower than this between the lanes is filled in, like a baggage carousel's

var run := RUN
var bend := BEND
var top := TOP

var _plates: ShaderMaterial
var _look := 0


static func size() -> Vector3:
	return Vector3(RUN + 2.0 * (BEND + EDGE), TOP, 2.0 * (BEND + EDGE))


# The loop for a piece of this scale. True: it isn't what it was.
func fit(scale: Vector3) -> bool:
	var full := size() * scale.abs()
	var b := snappedf(clampf(full.z * 0.5 - EDGE, BENDS[0], BENDS[1]), 0.01)
	var r := snappedf(clampf(full.x - 2.0 * (b + EDGE), RUNS[0], RUNS[1]), 0.01)
	var t := snappedf(clampf(full.y, TOPS[0], TOPS[1]), 0.01)
	if b == bend and r == run and t == top:
		return false
	bend = b
	run = r
	top = t
	return true


# ---------------------------------------------------------------- where things are

func loop() -> float:
	return 2.0 * run + TAU * bend


# Which way a rider placed facing along the front lane faces at s (radians about the upright).
func yaw(s: float) -> float:
	s = fposmod(s, loop())
	if s <= run:
		return 0.0
	if s < run + PI * bend:
		return (s - run) / bend
	if s <= 2.0 * run + PI * bend:
		return PI
	return PI + (s - 2.0 * run - PI * bend) / bend


func at(s: float, d: float, y := 0.0) -> Vector3:
	s = fposmod(s, loop())
	if s <= run:
		return Vector3(s - run * 0.5, y, bend + d)
	var side := 1.0
	var phi := (s - run) / bend
	if s >= run + PI * bend:
		var back := s - run - PI * bend
		if back <= run:
			return Vector3(run * 0.5 - back, y, -bend - d)
		side = -1.0
		phi = (back - run) / bend
	return Vector3(side * (run * 0.5 + sin(phi) * (bend + d)), y, side * cos(phi) * (bend + d))


# [s, d] of a point (its height left out).
func along(p: Vector3) -> Vector2:
	if absf(p.x) <= run * 0.5:
		return Vector2(p.x + run * 0.5, p.z - bend) if p.z >= 0.0 else Vector2(run + PI * bend + run * 0.5 - p.x, -p.z - bend)
	var side := signf(p.x)
	var c := Vector2(absf(p.x) - run * 0.5, side * p.z)
	return Vector2((run if side > 0.0 else 2.0 * run + PI * bend) + fposmod(atan2(c.x, c.y), TAU) * bend, c.length() - bend)


func _stand(s: float) -> Basis:
	return Basis(Vector3.UP, yaw(s))


func outward(p: Vector3) -> Vector3:
	return _stand(along(p).x).z


# ---------------------------------------------------------------- riding (rides.gd)
# A rider's place, its seat: the point under (or in) its middle that it is carried and turned about is at `s` and `d`, `y` up, at
# the own time `from`; `b`: how it is turned, with the belt's own turn there taken off; `m`: its middle, from its origin; and
# `stop`: how many metres on it can get before a wall. Its middle, because that is what a disguise is turned about: a barrel lying
# on its side has its origin at one end, and would go into a bend half a metre sooner or later than a demon who looks like it.

func pose(own: float) -> void:
	if _plates != null:
		_plates.set_shader_parameter("travel", fposmod(SPEED * own, loop()))


func carry(p: Vector3, _part: int, o0: float, o1: float) -> Vector3:
	var a := along(p)
	return at(a.x + SPEED * (o1 - o0), a.y, p.y)


func turn(p: Vector3, _part: int, o0: float, o1: float) -> float:
	var s := along(p).x
	return wrapf(yaw(s + SPEED * (o1 - o0)) - yaw(s), -PI, PI)


# The seat of what stands on it at the own time `own`, {} when it isn't on the belt. `low`: its lowest point, and how far off the
# belt that may be. (Set down on it exactly: with a few cm of air under it, it would be let fall as the round starts, and stay behind.)
func seat(xf: Transform3D, low: float, own: float, mid := Vector3.ZERO, slack := 0.2) -> Dictionary:
	if absf(low - top) > slack or absf(along(xf * mid).y) > HALF:
		return {}
	xf.origin.y += top - low
	return seat_here(xf, own, mid)


func seat_here(xf: Transform3D, own := 0.0, mid := Vector3.ZERO, _part := -1) -> Dictionary:
	var at_mid := xf * mid
	var a := along(at_mid)
	return {"s": a.x, "d": a.y, "y": at_mid.y, "b": _stand(a.x).inverse() * xf.basis, "m": mid, "from": own, "stop": INF}


func place(k: Dictionary, own: float) -> Transform3D:
	return _place(k, minf(SPEED * (own - float(k["from"])), k["stop"]))


func _place(k: Dictionary, gone: float) -> Transform3D:
	var s: float = k["s"] + gone
	var b := _stand(s) * (k["b"] as Basis)
	return Transform3D(b, at(s, k["d"], k["y"]) - b * (k["m"] as Vector3))


# Waiting at a wall it doesn't fit through: for how long (s of the ride's time), or -1.
func held(k: Dictionary, own: float) -> float:
	var over: float = own - float(k["from"]) - float(k["stop"]) / SPEED
	return over if over >= 0.0 else -1.0


# A body that is carried a step at a time (rides.gd carry_body), and hasn't moved by itself since: on from exactly where the belt
# had it, not from where that came out in single precision. Once round, a disguise was 8 mm behind the goods beside it.
func stay(k: Dictionary, before: Dictionary) -> void:
	if before.has("s") and absf(wrapf(k["s"] - before["s"], -loop() * 0.5, loop() * 0.5)) < STAYS and absf(k["d"] - before["d"]) < STAYS:
		k["s"] = before["s"]
		k["d"] = before["d"]


# The seat goes on to the own time `own`, or as far as a body of that shape gets. [does a wall hold it, how far it was turned]
func step_on(k: Dictionary, own: float, space: PhysicsDirectSpaceState3D, world: Transform3D, shape: Shape3D, rel: Transform3D) -> Array:
	var go: float = SPEED * (own - float(k["from"]))
	var clear := INF
	if go > 0.0 and shape != null:
		var y: float = k["y"]
		if k["m"] == Vector3.ZERO and absf(y - top) < 0.1:
			k["y"] = top
		clear = way_ahead(space, world, k, shape, rel, go)
		k["y"] = y
	var s0: float = k["s"]
	k["s"] = fposmod(s0 + minf(go, clear), loop())
	k["from"] = own
	return [clear < go, wrapf(yaw(k["s"]) - yaw(s0), -PI, PI)]


# -1: the belt carries a body at p; -2: it doesn't. (Up to a jump's height over it: it comes down where it would have.)
func part_at(p: Vector3, _own: float) -> int:
	return -1 if absf(along(p).y) <= HALF and p.y > top - 0.4 and p.y < top + 2.6 else -2


# Could something that is there (its foot, whichever way it lies) be on the belt at all? Nearly everything on a map isn't: rides.gd looks no closer.
func in_reach(p: Vector3, far: float) -> bool:
	return absf(p.z) <= bend + HALF + far and absf(p.x) <= run * 0.5 + bend + HALF + far


# ...and exactly: does something whose lowest point is as high as p, under its middle, stand on it?
func floor_at(p: Vector3, _own: float, slack: float) -> int:
	return -1 if absf(p.y - top) <= slack and absf(along(p).y) <= HALF else -2


# ...or, that high under its middle, does it lie on one of the rails? Those stand still, but it isn't past them yet: it neither rides nor falls.
func rail_at(p: Vector3) -> bool:
	var d := absf(along(p).y)
	return d > HALF and d <= EDGE + 0.01 and absf(p.y - top) <= LIP + 0.03


# A body over the belt that has sunk into it a little is put back on it.
func lift(p: Vector3) -> Vector3:
	if p.y < top and p.y > top - 0.45 and absf(along(p).y) <= HALF:
		p.y = top
	return p


# How fast it may be taking along a body at p (m/s): only over the belt (and as far out as a body hangs over its edge).
func speed_at(p: Vector3, _own: float) -> float:
	var a := along(p)
	if absf(a.y) > HALF + 0.35 or p.y < top - 0.15 or p.y > top + 1.6:
		return 0.0
	var straight: bool = is_zero_approx(fposmod(yaw(a.x), PI))
	return SPEED if straight else SPEED * maxf(1.0, 1.0 + a.y / bend)


func rise_at(_p: Vector3, _own: float) -> float:
	return 0.0


# ---------------------------------------------------------------- the walls it goes through
# Once: a box as wide and high as anything on a belt goes round the loop, and notes where something that never moves is in its
# way (wider and higher ones for bigger bodies, when one comes along). So a body away from every wall costs nothing. Near one it is
# tried as it really is, at places FINE metres apart that are the belt's and not its own: a real prop, asked once for all the way
# round, and a disguise like it, asked a step at a time, are tried at the very same places and so stop at the same one.

const LOOK := 0.25            # m between two looks round the loop
const OUT := 0.7              # m: how far out from the middle line it looks goes in steps of this...
const HIGH := 1.5             # ...and how high over the belt
const FINE := 0.025           # m between two tries of a body (a corner that would only brush past another may be missed: by both alike)
const CLOSE := 0.0001         # m: as close as that it knows where the wall is
const GAP := 0.002            # m left before it (a player's body keeps 1 mm off a wall by itself: nearer, it would tremble there)
const CLEAR := 0.015          # m it is held over the belt for it (what it stands on is no wall)
const STAYS := 0.001          # m
var _walls := {}              # [steps out, steps up] -> [any walls?, for every LOOK metres: how many such cells on is the next, how many back the last]


# (the map has changed, or is new)
func forget_walls() -> void:
	_walls.clear()


# The same as the host's (net_game.gd _never_moves): people, props, doors and rides are no walls.
static func is_wall(c: Object) -> bool:
	if not c is StaticBody3D or c is AnimatableBody3D or c.has_method("take_hit"):
		return false
	var n := c as Node
	for i in 6:
		if n == null:
			break
		if n.is_in_group("prop") or n.is_in_group("door") or n.is_in_group("rides"):
			return false
		n = n.get_parent()
	return true


static func _in_wall(space: PhysicsDirectSpaceState3D, q: PhysicsShapeQueryParameters3D, skip: Array[RID]) -> bool:
	while true:
		q.exclude = skip
		var hits := space.intersect_shape(q, 16)
		for h in hits:
			if is_wall(h["collider"]):
				return true
			skip.append(h["rid"])
		if hits.size() < 16:
			return false
	return false


func _look_for_walls(space: PhysicsDirectSpaceState3D, world: Transform3D, out: float, up: float, skip: Array[RID]) -> Array:
	var key := Vector2i(maxi(2, ceili(out / OUT)), maxi(2, ceili(up / HIGH)))
	if _walls.has(key):
		return _walls[key]
	var wide := key.x * OUT
	var high := key.y * HIGH
	var box := BoxShape3D.new()
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = 1
	var n := ceili(loop() / LOOK)
	var there := PackedByteArray()
	there.resize(n)
	for i in n:
		var s := loop() * i / n
		# (out at the rim of a bend two looks are further apart)
		var long := LOOK * (1.0 if is_zero_approx(fposmod(yaw(s), PI)) else 1.0 + wide / bend) + 0.1
		box.size = Vector3(long, high, wide * 2.0)
		q.transform = world * Transform3D(_stand(s), at(s, 0.0, top + CLEAR + high * 0.5))
		there[i] = 1 if _in_wall(space, q, skip) else 0
	var on := PackedInt32Array()
	var back := PackedInt32Array()
	if there.has(1):
		on.resize(n)
		back.resize(n)
		var far := n
		for i in n * 2:
			far = 0 if there[i % n] else far + 1
			back[i % n] = far
		far = n
		for i in range(n * 2 - 1, -1, -1):
			far = 0 if there[i % n] else far + 1
			on[i % n] = far
	_walls[key] = [there.has(1), on, back]
	return _walls[key]


# How far on (m along the middle line) the body in the seat `k` can go before it would be in a wall. INF: it doesn't meet one
# within `most` metres (all the way round, when that isn't said). `shape`, `rel`: its shape, and where that is on it.
func way_ahead(space: PhysicsDirectSpaceState3D, world: Transform3D, k: Dictionary, shape: Shape3D, rel: Transform3D, most := INF) -> float:
	var half := _half(shape)
	var b := (k["b"] as Basis) * rel.basis
	var off := (k["b"] as Basis) * (rel.origin - (k["m"] as Vector3))
	var wide := Vector3(absf(b.x.x) * half.x + absf(b.y.x) * half.y + absf(b.z.x) * half.z, absf(b.x.y) * half.x + absf(b.y.y) * half.y + absf(b.z.y) * half.z,
			absf(b.x.z) * half.x + absf(b.y.z) * half.y + absf(b.z.z) * half.z)
	var reach := Vector2(off.x, off.z).length() + Vector2(wide.x, wide.z).length()
	var skip: Array[RID] = []
	var looked := _look_for_walls(space, world, absf(k["d"]) + reach, float(k["y"]) + off.y + wide.y + CLEAR - top, skip)
	if not looked[0]:
		return INF
	var on: PackedInt32Array = looked[1]
	var back: PackedInt32Array = looked[2]
	var cell := loop() / on.size()
	# (in a bend, what is nearer its middle than the line is further round)
	var near := mini(ceili(reach / maxf(1.0 - maxf(reach - float(k["d"]), 0.0) / bend, 0.25) / cell) + 2, on.size())
	var fine := loop() / ceili(loop() / FINE)
	var s0 := fposmod(k["s"], loop())
	var i := floori(s0 / fine) + 1
	var far := minf(most, loop())
	var was := 0.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	while was < far:
		var gone := i * fine - s0
		var c := int(fposmod(s0 + gone, loop()) / cell) % on.size()
		if on[c] > near and back[c] > near:   # (nothing near: on to where there may be)
			i += maxi(int((on[c] - near - 1) * cell / fine), 1)
			was = (i - 1) * fine - s0
			continue
		if _hits(space, world, k, gone, q, rel, skip):
			if was == 0.0 and _hits(space, world, k, CLOSE, q, rel, skip):
				return 0.0   # (at it already)
			while gone - was > CLOSE:
				var mid := (was + gone) * 0.5
				if _hits(space, world, k, mid, q, rel, skip):
					gone = mid
				else:
					was = mid
			return was if was < most else INF
		was = gone
		i += 1
	return INF


func _hits(space: PhysicsDirectSpaceState3D, world: Transform3D, k: Dictionary, gone: float, q: PhysicsShapeQueryParameters3D, rel: Transform3D, skip: Array[RID]) -> bool:
	q.transform = world * _place(k, gone + GAP).translated(Vector3.UP * CLEAR) * rel
	return _in_wall(space, q, skip)


# Could a body of this shape be here (`here`: its shape's own place), where the belt goes through a wall? Yes, wherever else it is.
# `slack`: m all round that may be in the wall all the same (where somebody says they are is never quite where they are here).
func fits(space: PhysicsDirectSpaceState3D, world: Transform3D, here: Transform3D, shape: Shape3D, slack: float) -> bool:
	var half := _half(shape)
	var tall := absf(here.basis.x.y) * half.x + absf(here.basis.y.y) * half.y + absf(here.basis.z.y) * half.z
	var a := along(here.origin)
	if absf(a.y) > HALF + 0.35 or here.origin.y - tall < top - 0.15 or here.origin.y - tall > top + 1.6:
		return true
	var skip: Array[RID] = []
	var looked := _look_for_walls(space, world, absf(a.y) + half.length(), here.origin.y + tall - top, skip)
	if not looked[0]:
		return true
	var on: PackedInt32Array = looked[1]
	var back: PackedInt32Array = looked[2]
	var c := int(fposmod(a.x, loop()) / loop() * on.size()) % on.size()
	var near := ceili(half.length() / LOOK) + 2
	if on[c] > near and back[c] > near:
		return true
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _slimmer(shape, slack)
	q.collision_mask = 1
	q.transform = world * here
	return not _in_wall(space, q, skip)


static func _slimmer(shape: Shape3D, by: float) -> Shape3D:
	var out := shape.duplicate() as Shape3D
	if out is BoxShape3D:
		var sz := (out as BoxShape3D).size
		(out as BoxShape3D).size = (sz - Vector3.ONE * by * 2.0).max(sz * 0.4)
	elif out is CylinderShape3D:
		var cyl := out as CylinderShape3D
		cyl.radius = maxf(cyl.radius - by, cyl.radius * 0.4)
		cyl.height = maxf(cyl.height - by * 2.0, cyl.height * 0.4)
	elif out is CapsuleShape3D:
		var cap := out as CapsuleShape3D
		var tall := cap.height - by * 2.0
		cap.radius = maxf(cap.radius - by, cap.radius * 0.4)
		cap.height = maxf(tall, cap.radius * 2.0)
	return out


# How far a shape reaches from its middle along each of its axes.
static func _half(shape: Shape3D) -> Vector3:
	if shape is BoxShape3D:
		return (shape as BoxShape3D).size * 0.5
	if shape is CylinderShape3D:
		return Vector3((shape as CylinderShape3D).radius, (shape as CylinderShape3D).height * 0.5, (shape as CylinderShape3D).radius)
	if shape is CapsuleShape3D:
		return Vector3((shape as CapsuleShape3D).radius, (shape as CapsuleShape3D).height * 0.5, (shape as CapsuleShape3D).radius)
	var box := shape.get_debug_mesh().get_aabb()
	return box.position.abs().max(box.end.abs())


# ---------------------------------------------------------------- solids
# Boxes, all with their tops at one height: a round or box-shaped body falls through the seams of anything cleverer
# (carousel.gd _disc). Two bodies: what carries, and the rails, sides and island, a finger lower, which don't.

func _solids(root: Node3D) -> void:
	var on := []
	var off := []
	var gap := bend - EDGE
	var filled := gap * 2.0 < ISLAND
	for lane in [1.0, -1.0]:
		on.append(_box(Vector3(0.0, 0.0, lane * bend), 0.0, Vector3(run, top, HALF * 2.0)))
		off.append(_box(Vector3(0.0, 0.0, lane * (bend + HALF + RAIL * 0.5)), 0.0, Vector3(run, top - LIP, RAIL)))
		if not filled:
			off.append(_box(Vector3(0.0, 0.0, lane * (bend - HALF - RAIL * 0.5)), 0.0, Vector3(run, top - LIP, RAIL)))
	if filled:
		off.append(_box(Vector3.ZERO, 0.0, Vector3(run, top - LIP, gap * 2.0 + RAIL * 2.0)))
	var n := maxi(12, ceili(PI * (bend + HALF) / 0.55))
	var wide := 2.0 * tan(PI / n * 0.5) * 1.02
	for end in [0.0, PI]:
		var c := at(run + (PI * bend + run if end > 0.0 else 0.0), -bend)
		for i in n:
			var b := Basis(Vector3.UP, end + PI * (i + 0.5) / n)
			on.append(_box(c + b.z * bend, b.get_euler().y, Vector3(wide * (bend + HALF), top, HALF * 2.0)))
			off.append(_box(c + b.z * (bend + HALF + RAIL * 0.5), b.get_euler().y, Vector3(wide * (bend + EDGE), top - LIP, RAIL)))
			if filled:
				off.append(_box(c + b.z * (gap + RAIL) * 0.5, b.get_euler().y, Vector3(wide * (gap + RAIL), top - LIP, gap + RAIL)))
			else:
				off.append(_box(c + b.z * (bend - HALF - RAIL * 0.5), b.get_euler().y, Vector3(wide * (bend - HALF), top - LIP, RAIL)))
	root.add_child(_body("Belt", on, -1))
	root.add_child(_body("Body", off, -2))


static func _box(foot: Vector3, turned: float, sz: Vector3) -> Array:
	var b := BoxShape3D.new()
	b.size = sz
	return [b, Transform3D(Basis(Vector3.UP, turned), foot + Vector3.UP * sz.y * 0.5)]


static func _body(nm: String, shapes: Array, carry_part: int) -> StaticBody3D:
	return load("res://scripts/rides.gd")._body(nm, shapes, carry_part)


# ---------------------------------------------------------------- the model
# (its shapes and paint: conveyor_model.gd)

static var Model: GDScript:   # (read with the first one that is built: rides.gd is read before the menu)
	get:
		if Model == null:
			Model = load("res://scripts/conveyor_model.gd")
		return Model

static var _made := {}   # (kept on disk: map_cache.gd) "look|run|bend|top" -> [the frame's mesh, the plates', what turns behind the openings (or null)]


# Puts it all under `root`. Gives back how worn its paint is (rides.gd recolor).
func build(look: int, root: Node3D, tint) -> float:
	_look = clampi(look, 0, LOOKS.size() - 1)
	var wear: float = Model.WEAR[_look]
	var model: RefCounted = Model.new(self, _look, HALF, EDGE, ISLAND)
	var key := "%d|%.2f|%.2f|%.2f" % [_look, run, bend, top]
	if not _made.has(key):
		if _made.size() > 96:   # (pulled about in Creative: don't keep every size it ever had)
			_made.clear()
		_made[key] = [model.frame_mesh(), model.plates_mesh(), model.works_mesh()]
	var base := MeshInstance3D.new()
	base.name = "Base"
	base.mesh = _made[key][0]
	G.dress(base, base.mesh, tint, wear)
	root.add_child(base)
	_plates = model.plates_material()
	for i in [1, 2]:   # (both by `pose`: the wheels turn as far as the plates go)
		if _made[key][i] == null:
			continue
		var moving := MeshInstance3D.new()
		moving.name = ["", "Plates", "Works"][i]
		moving.mesh = _made[key][i]
		moving.set_meta("own_material", true)
		moving.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		moving.set_surface_override_material(0, _plates)
		root.add_child(moving)
	_solids(root)
	return wear
