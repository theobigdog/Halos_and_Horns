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

func pose(own: float) -> void:
	if _plates != null:
		_plates.set_shader_parameter("travel", fposmod(SPEED * own, loop()))


func carry(p: Vector3, _part: int, o0: float, o1: float) -> Vector3:
	var a := along(p)
	return at(a.x + SPEED * (o1 - o0), a.y, p.y)


func turn(p: Vector3, _part: int, o0: float, o1: float) -> float:
	var s := along(p).x
	return wrapf(yaw(s + SPEED * (o1 - o0)) - yaw(s), -PI, PI)


# What stands on it at own time 0: its place (rides.gd _riders), {} when it isn't on the belt. `low`: its lowest point.
# (Set down on the belt exactly: with a few cm of air under it, it would be let fall as the round starts, and stay behind.)
func seat(xf: Transform3D, low: float, _own: float) -> Dictionary:
	if absf(low - top) > 0.2 or absf(along(xf.origin).y) > HALF:
		return {}
	xf.origin.y += top - low
	return seat_here(xf)


func seat_here(xf: Transform3D) -> Dictionary:
	var a := along(xf.origin)
	return {"s": a.x, "d": a.y, "y": xf.origin.y, "b": _stand(a.x).inverse() * xf.basis, "stop": INF}


func place(k: Dictionary, own: float) -> Transform3D:
	return _place(k, minf(SPEED * own, k["stop"]))


func _place(k: Dictionary, gone: float) -> Transform3D:
	var s: float = k["s"] + gone
	return Transform3D(_stand(s) * (k["b"] as Basis), at(s, k["d"], k["y"]))


# Waiting at a wall it doesn't fit through: for how long (s of the ride's time), or -1.
func held(k: Dictionary, own: float) -> float:
	return maxf(own - float(k["stop"]) / SPEED, -1.0) if own * SPEED >= float(k["stop"]) else -1.0


# -1: the belt carries a body at p; -2: it doesn't. (Up to a jump's height over it: it comes down where it would have.)
func part_at(p: Vector3, _own: float) -> int:
	return -1 if absf(along(p).y) <= HALF and p.y > top - 0.4 and p.y < top + 2.6 else -2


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
# Once: a box as wide and high as anything on a belt goes round the loop, and `walls` notes where something that never moves
# is in its way. Then each body of a new shape or place is tried there, as it really is: how far can it go?

const LOOK := 0.25            # m between two looks round the loop
const PROBE := Vector3(0.35, 3.0, 2.8)   # (along, up, across)
const FINE := 0.05            # m between two tries of a body
const CLEAR := 0.015          # m it is held over the belt for it (what it stands on is no wall)
var walls: Array = []         # for every LOOK metres: is there one?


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


func _look_for_walls(space: PhysicsDirectSpaceState3D, world: Transform3D, skip: Array[RID]) -> void:
	var box := BoxShape3D.new()
	box.size = PROBE
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = 1
	var n := ceili(loop() / LOOK)
	for i in n:
		var s := loop() * i / n
		q.transform = world * Transform3D(_stand(s), at(s, 0.0, top + CLEAR + PROBE.y * 0.5))
		walls.append(_in_wall(space, q, skip))


# How far (m along the middle line) the body whose place is `k` (seat, seat_here) can go; INF: all the way round.
# `shape`, `rel`: its shape, and where that is on it.
func way_ahead(space: PhysicsDirectSpaceState3D, world: Transform3D, k: Dictionary, shape: Shape3D, rel: Transform3D) -> float:
	var skip: Array[RID] = []
	if walls.is_empty():
		_look_for_walls(space, world, skip)
	if not true in walls:
		return INF
	var near := ceili((_reach(shape) + Vector2(rel.origin.x, rel.origin.z).length() + PROBE.x) / LOOK)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	var was := 0.0
	for i in ceili(loop() / FINE) + 1:
		var gone := i * FINE
		var cell := int(fposmod(float(k["s"]) + gone, loop()) / loop() * walls.size())
		var there := false
		for j in range(-near, near + 1):
			there = there or walls[posmod(cell + j, walls.size())]
		if not there:
			was = gone
			continue
		if _hits(space, world, k, gone, q, rel, skip):
			for halving in 5:   # (to 2 mm)
				var mid := (was + gone) * 0.5
				if _hits(space, world, k, mid, q, rel, skip):
					gone = mid
				else:
					was = mid
			return was
		was = gone
	return INF


func _hits(space: PhysicsDirectSpaceState3D, world: Transform3D, k: Dictionary, gone: float, q: PhysicsShapeQueryParameters3D, rel: Transform3D, skip: Array[RID]) -> bool:
	q.transform = world * _place(k, gone).translated(Vector3.UP * CLEAR) * rel
	return _in_wall(space, q, skip)


static func _reach(shape: Shape3D) -> float:
	if shape is BoxShape3D:
		return (shape as BoxShape3D).size.length() * 0.5
	if shape is CylinderShape3D:
		return Vector2((shape as CylinderShape3D).radius, (shape as CylinderShape3D).height * 0.5).length()
	if shape is CapsuleShape3D:
		return (shape as CapsuleShape3D).height * 0.5
	return shape.get_debug_mesh().get_aabb().size.length()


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

const Model = preload("res://scripts/conveyor_model.gd")

static var _made := {}   # "look|run|bend|top" -> [the frame's mesh, the plates', what turns behind the openings (or null)]


# Puts it all under `root`. Gives back how worn its paint is (rides.gd recolor).
func build(look: int, root: Node3D, tint) -> float:
	_look = clampi(look, 0, LOOKS.size() - 1)
	var wear: float = Model.WEAR[_look]
	var model := Model.new(self, _look, HALF, EDGE, ISLAND)
	var key := "%d|%.2f|%.2f|%.2f" % [_look, run, bend, top]
	if not _made.has(key):
		if _made.size() > 24:   # (pulled about in Creative: don't keep every size it ever had)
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
