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


# ...and exactly: does something whose lowest point is as high as p, under its middle, stand on it?
func floor_at(p: Vector3, _own: float, slack: float) -> int:
	return -1 if absf(p.y - top) <= slack and absf(along(p).y) <= HALF else -2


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

# per look: [panels, their frames, metal, its finish, feet and island, badge, badge's metal, wear]
const PALETTE := [
	[Color(0.24, 0.42, 0.58), Color(0.16, 0.27, 0.38), Color(0.95, 0.72, 0.14), G.PAINT, Color(0.22, 0.24, 0.27), Color(0.93, 0.91, 0.84), Color(0.95, 0.72, 0.14), 0.0],
	[Color(0.96, 0.94, 0.88), Color(0.8, 0.87, 0.95), Color(0.93, 0.76, 0.36), G.BRASS, Color(0.74, 0.8, 0.88), Color(0.45, 0.66, 0.92), Color(0.95, 0.8, 0.42), 0.0],
	[Color(0.36, 0.06, 0.05), Color(0.13, 0.1, 0.11), Color(0.62, 0.4, 0.22), G.BRASS, Color(0.15, 0.13, 0.14), Color(0.08, 0.06, 0.07), Color(0.95, 0.42, 0.12), 0.0],
	[Color(0.42, 0.55, 0.42), Color(0.34, 0.36, 0.3), Color(0.55, 0.53, 0.5), G.STEEL, Color(0.3, 0.29, 0.28), Color(0.78, 0.7, 0.45), Color(0.6, 0.55, 0.48), 0.7],
]
# the belt itself, per look: [plate, its worn edge, the line along either side, the emblem, light in the joints (0..1), gloss]
const BELT := [
	[Color(0.2, 0.205, 0.215), Color(0.34, 0.34, 0.35), Color(0.9, 0.68, 0.14), Color(0.9, 0.86, 0.74), 0.0, 0.1],
	[Color(0.72, 0.76, 0.83), Color(0.9, 0.9, 0.88), Color(0.88, 0.68, 0.26), Color(0.84, 0.62, 0.2), 0.0, 0.55],
	[Color(0.13, 0.115, 0.12), Color(0.27, 0.2, 0.18), Color(0.55, 0.1, 0.06), Color(0.72, 0.15, 0.07), 1.0, 0.35],
	[Color(0.27, 0.245, 0.22), Color(0.42, 0.36, 0.3), Color(0.62, 0.52, 0.26), Color(0.6, 0.54, 0.42), 0.0, 0.05],
]

static var _made := {}   # "look|run|bend|top" -> [the frame's mesh, the belt's]


# Puts it all under `root`. Gives back how worn its paint is (rides.gd recolor).
func build(look: int, root: Node3D, tint) -> float:
	_look = clampi(look, 0, LOOKS.size() - 1)
	var wear: float = PALETTE[_look][7]
	var key := "%d|%.2f|%.2f|%.2f" % [_look, run, bend, top]
	if not _made.has(key):
		if _made.size() > 24:   # (pulled about in Creative: don't keep every size it ever had)
			_made.clear()
		_made[key] = [_frame_mesh(), _belt_mesh()]
	var base := MeshInstance3D.new()
	base.name = "Base"
	base.mesh = _made[key][0]
	G.dress(base, base.mesh, tint, wear)
	root.add_child(base)
	var belt := MeshInstance3D.new()
	belt.name = "Plates"
	belt.mesh = _made[key][1]
	belt.set_meta("own_material", true)
	belt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_plates = _belt_material()
	belt.set_surface_override_material(0, _plates)
	root.add_child(belt)
	_solids(root)
	return wear


# Where to cut the loop between s0 and s1: the straights' ends, and every few degrees of a bend.
func _stations(s0: float, s1: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([s0])
	var turn_at := PI * bend / maxi(24, ceili(PI * (bend + EDGE) / 0.3))
	var marks := PackedFloat32Array()
	for lap in [0.0, loop()]:
		for end in [run, 2.0 * run + PI * bend]:
			for i in roundi(PI * bend / turn_at) + 1:
				marks.append(lap + end + i * turn_at)
	for m in marks:
		if m > s0 + 0.01 and m < s1 - 0.01:
			out.append(m)
	out.append(s1)
	return out


# A moulding along the belt from s0 to s1: `prof` its points [d, y], each side of it flat across, its outside on the left
# as you go through them (`other`: on the right).
func _sweep(g: G, prof: PackedVector2Array, s0: float, s1: float, other := false) -> void:
	var st := _stations(s0, s1)
	var v := 0.0
	for i in prof.size() - 1:
		var way := prof[i + 1] - prof[i]
		if way.length() < 0.0005:
			continue
		var n := Vector2(-way.y, way.x).normalized() * (-1.0 if other else 1.0)
		var v1 := v + way.length()
		for j in st.size() - 1:
			var a := st[j]
			var b := st[j + 1]
			var na := _stand(a).z * n.x + Vector3.UP * n.y
			var nb := _stand(b).z * n.x + Vector3.UP * n.y
			var p0 := at(a, prof[i].x, prof[i].y)
			var p1 := at(b, prof[i].x, prof[i].y)
			var p2 := at(b, prof[i + 1].x, prof[i + 1].y)
			var p3 := at(a, prof[i + 1].x, prof[i + 1].y)
			g.tri(p0, p1, p2, na, nb, nb, Vector2(v, a), Vector2(v, b), Vector2(v1, b))
			g.tri(p0, p2, p3, na, nb, na, Vector2(v, a), Vector2(v1, b), Vector2(v1, a))
		v = v1


# A block laid along the side: from s0 to s1, y0 to y1, standing out from d0 to d1 (its back isn't there).
func _slab(g: G, s0: float, s1: float, d0: float, d1: float, y0: float, y1: float) -> void:
	_sweep(g, PackedVector2Array([Vector2(d0, y1), Vector2(d1, y1), Vector2(d1, y0), Vector2(d0, y0)]), s0, s1, d1 < d0)
	for e: Array in [[s0, -1.0], [s1, 1.0]]:
		g.quad(at(e[0], d0, y0), at(e[0], d1, y0), at(e[0], d1, y1), at(e[0], d0, y1), _stand(e[0]).x * float(e[1]))


# A place on the side to put something flat against: x along the belt, y up, z out of the side.
func _on_side(s: float, d: float, y: float, inner: bool) -> Transform3D:
	var b := _stand(s)
	return Transform3D(b if not inner else b * Basis(Vector3.UP, PI), at(s, d, y))


func _frame_mesh() -> ArrayMesh:
	var pal: Array = PALETTE[_look]
	var g := G.new()
	var h := top
	var filled := (bend - EDGE) * 2.0 < ISLAND
	for inner in [false, true]:
		var q := -1.0 if inner else 1.0
		# the rail: a rolled lip that takes in the plates' edges
		g.paint(pal[2], pal[3])
		var rail := PackedVector2Array([Vector2(q * (HALF + 0.002), h - 0.055), Vector2(q * (HALF + 0.002), h - 0.016), Vector2(q * (HALF + 0.012), h - 0.007),
				Vector2(q * (EDGE - 0.014), h - 0.007), Vector2(q * EDGE, h - 0.02)])
		if inner and filled:
			_sweep(g, rail, 0.0, loop(), true)
			g.paint(pal[4], G.TREAD)   # the island: a floor of chequer plate
			_sweep(g, PackedVector2Array([Vector2(-EDGE, h - 0.02), Vector2(-EDGE - 0.004, h - 0.012), Vector2(-bend, h - 0.012)]), 0.0, loop(), true)
			g.paint(pal[2], pal[3])
			if bend - EDGE > 0.35:
				_slab_flat(g, -EDGE - 0.12, -EDGE - 0.15, h - 0.012, h - 0.008)
			continue
		rail.append_array([Vector2(q * EDGE, h - 0.08), Vector2(q * (EDGE - 0.012), h - 0.092), Vector2(q * (EDGE - 0.04), h - 0.092)])
		_sweep(g, rail, 0.0, loop(), inner)
		# the side, its foot
		g.paint(pal[0], G.PAINT, 1.0, 1.0)
		_sweep(g, PackedVector2Array([Vector2(q * (EDGE - 0.04), h - 0.092), Vector2(q * (EDGE - 0.04), 0.09)]), 0.0, loop(), inner)
		g.paint(pal[4], G.MATTE)
		_sweep(g, PackedVector2Array([Vector2(q * (EDGE - 0.04), 0.09), Vector2(q * (EDGE - 0.012), 0.082), Vector2(q * (EDGE - 0.012), 0.0)]), 0.0, loop(), inner)
		_panels(g, pal, inner)
	return g.commit()


# A flat strip lying on the island, all the way round.
func _slab_flat(g: G, d0: float, d1: float, y0: float, y1: float) -> void:
	_sweep(g, PackedVector2Array([Vector2(d0, y0), Vector2(d0, y1), Vector2(d1, y1), Vector2(d1, y0)]), 0.0, loop(), true)


# The side's panels: 1.15 m each, about (longer on a long loop, or it would cost too many triangles), a riveted rib between
# them, by turns a badge and arrows that say which way it goes.
func _panels(g: G, pal: Array, inner: bool) -> void:
	var q := -1.0 if inner else 1.0
	var face := q * (EDGE - 0.04)
	var y0 := 0.09
	var y1 := top - 0.092
	var tall := y1 - y0
	var pitch := maxf(1.15, loop() * (1.0 if (bend - EDGE) * 2.0 < ISLAND else 2.0) / 40.0)
	var spans := [[0.0, run, 1.0], [run, run + PI * bend, 0.0], [run + PI * bend, 2.0 * run + PI * bend, 1.0], [2.0 * run + PI * bend, loop(), 0.0]]
	var count := 0
	for sp: Array in spans:
		var stretch: float = 1.0 if sp[2] > 0.0 else (bend + face) / bend   # (metres on the face for one along the middle)
		var long: float = (float(sp[1]) - float(sp[0])) * stretch
		var n := maxi(1, roundi(long / pitch))
		var step: float = (float(sp[1]) - float(sp[0])) / n
		for i in n:
			var a: float = float(sp[0]) + step * i
			var w := 0.045 / stretch
			g.paint(pal[1], G.PAINT)
			_slab(g, a - w, a + w, face, face + q * 0.024, y0 + 0.002, y1 - 0.002)
			g.paint(pal[2], pal[3])
			for ry in [y0 + tall * 0.14, y1 - tall * 0.14]:
				_stud(g, _on_side(a, face + q * 0.024, ry, inner), 0.016)
			# a line framing the panel
			var m := 0.05
			var l := 0.014
			var s0 := a + w + m / stretch
			var s1 := a + step - w - m / stretch
			_slab(g, s0, s1, face, face + q * 0.007, y1 - m - l, y1 - m)
			_slab(g, s0, s1, face, face + q * 0.007, y0 + m, y0 + m + l)
			_slab(g, s0, s0 + l / stretch, face, face + q * 0.006, y0 + m + l, y1 - m - l)
			_slab(g, s1 - l / stretch, s1, face, face + q * 0.006, y0 + m + l, y1 - m - l)
			var mid := (s0 + s1) * 0.5
			var r := minf(0.125, tall * 0.32)
			if count % 2 == 0:
				_badge(g, pal, _on_side(mid, face, (y0 + y1) * 0.5, inner), r)
			else:
				_arrows(g, pal, mid, face, q, (y0 + y1) * 0.5, r * 0.8, stretch)
			count += 1


static func _stud(g: G, on: Transform3D, r: float) -> void:
	g.xf = on * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	g.lathe([Vector2(r, 0.0), Vector2(r * 0.8, r * 0.45), Vector2(0.0, r * 0.6)], 7)
	g.xf = Transform3D.IDENTITY


# Three chevrons pointing the way it runs, standing 6 mm out of the side.
func _arrows(g: G, _pal: Array, s: float, face: float, q: float, y: float, r: float, stretch: float) -> void:
	for i in 3:
		var c := s + (i - 1) * r * 1.35 / stretch
		for up in [1.0, -1.0]:
			var pts := [Vector2(c + r * 0.55 / stretch, 0.0), Vector2(c + r * 0.05 / stretch, 0.0), Vector2(c - r * 0.5 / stretch, r * up), Vector2(c, r * up)]
			var d1 := face + q * 0.006
			var n := _stand(c).z * q
			var top_pts := []
			var low_pts := []
			for p: Vector2 in pts:
				top_pts.append(at(p.x, d1, y + p.y))
				low_pts.append(at(p.x, face - q * 0.012, y + p.y))   # (on a bend the side curves away behind it)
			g.quad(top_pts[0], top_pts[1], top_pts[2], top_pts[3], n)
			var mid: Vector3 = (top_pts[0] + top_pts[1] + top_pts[2] + top_pts[3]) * 0.25
			for k in 4:
				if k == 0:
					continue   # (where the two halves meet)
				var a: Vector3 = top_pts[k]
				var b: Vector3 = top_pts[(k + 1) % 4]
				var out := (b - a).cross(n).normalized()
				if out.dot((a + b) * 0.5 - mid) < 0.0:
					out = -out
				g.quad(a, b, low_pts[(k + 1) % 4], low_pts[k], out)


# The works' own badge: a disc in a rim, a halo over a pair of horns.
static func _badge(g: G, pal: Array, on: Transform3D, r: float) -> void:
	var out := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	g.xf = on * out
	g.paint(pal[5], G.PAINT)
	g.lathe([Vector2(r, -0.012), Vector2(r, 0.006), Vector2(r * 0.94, 0.012), Vector2(0.0, 0.012)], 24)
	g.paint(pal[6], pal[3])
	g.torus(r * 0.97, r * 0.075, 0.011, 24, 5)
	g.xf = on
	for side in [1.0, -1.0]:
		var pts := []
		for i in 5:
			var t := i / 4.0
			pts.append(Vector3(side * r * (0.16 + 0.42 * sin(t * 2.0)), r * (-0.42 + 0.72 * t), 0.016 + 0.01 * sin(t * PI)))
		var radii := [r * 0.13, r * 0.12, r * 0.095, r * 0.06, r * 0.012]
		g.tube(G.spline(pts, 2), G.spline_radii(radii, 2), 6)
	g.xf = on * Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled_local(Vector3(1.0, 1.0, 0.42)), Vector3(0.0, r * 0.5, 0.02))
	g.torus(r * 0.36, r * 0.05, 0.0, 18, 5)
	g.xf = Transform3D.IDENTITY


# The plates: one flat strip, its edges tucked in under the rails. (All that is drawn on it: the shader below.)
func _belt_mesh() -> ArrayMesh:
	var g := G.new()
	_sweep(g, PackedVector2Array([Vector2(-HALF - 0.008, top - 0.035), Vector2(-HALF + 0.012, top - 0.004), Vector2(-HALF + 0.024, top),
			Vector2(HALF - 0.024, top), Vector2(HALF - 0.012, top - 0.004), Vector2(HALF + 0.008, top - 0.035)]), 0.0, loop())
	return g.commit()


# ---------------------------------------------------------------- the plates' shader
# Overlapping plates with bowed edges, like a baggage carousel's: each lies with its rear edge over the next one's front, a
# bevel and a shadow at the joint, scuffs of its own, an emblem on every fourth. `travel` (m) is this belt's own, written
# by pose(): so every belt has a material to itself, and no instance uniform. Where a pixel is on the loop is worked out
# here from where it is (as `along` does): by vertices it would bend at the triangles' seams.
const PLATE := 0.44      # m, about: the loop is cut into a whole number of them, a multiple of four

const SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float travel = 0.0;
uniform float run = 7.0;
uniform float bend = 1.5;
uniform float half_width = 0.7;
uniform float plates = 52.0;
uniform vec3 plate = vec3(0.2);
uniform vec3 edge = vec3(0.34);
uniform vec3 line = vec3(0.9, 0.68, 0.14);
uniform vec3 mark = vec3(0.9);
uniform float ember = 0.0;
uniform float gloss = 0.1;
uniform float wear = 0.0;

varying vec3 lp;

float hh(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float n2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1.0, 0.0)), f.x), mix(hh(i + vec2(0.0, 1.0)), hh(i + vec2(1.0, 1.0)), f.x), f.y);
}
vec3 lin(vec3 c) { return pow(clamp(c, 0.0, 1.0), vec3(2.2)); }

// metres along the middle line, and out from it
vec2 along(vec2 p) {
	float hr = run * 0.5;
	if (abs(p.x) <= hr) {
		return p.y >= 0.0 ? vec2(p.x + hr, p.y - bend) : vec2(run + PI * bend + hr - p.x, -p.y - bend);
	}
	float side = sign(p.x);
	vec2 c = vec2(abs(p.x) - hr, side * p.y);
	return vec2((side > 0.0 ? run : 2.0 * run + PI * bend) + atan(c.x, c.y) * bend, length(c) - bend);
}

// a halo over a pair of horns (metres, y toward the front): < 0 inside
float emblem(vec2 p) {
	float halo = abs(length((p - vec2(0.0, 0.075)) * vec2(1.0, 2.1)) - 0.085) - 0.016;
	vec2 q = vec2(abs(p.x), p.y);
	vec2 c = q - vec2(0.028, 0.012);
	float a = atan(c.y, c.x);
	float t = clamp((a + 1.75) / 2.35, 0.0, 1.0);
	float horn = max(abs(length(c) - 0.085) - 0.021 * (1.0 - t), step(t, 0.001) + step(0.999, t) - 0.5);
	return min(halo, horn);
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec2 sd = along(lp.xz);
	float len = (2.0 * run + 2.0 * PI * bend) / plates;
	float x = sd.y / half_width;
	// (a pixel's size on the belt, taken from where it is: s itself jumps where the loop closes)
	float px = max(length(dFdx(lp.xz)), length(dFdy(lp.xz))) + 0.0004;
	float bow = 0.085 * (1.0 - x * x);
	float u = (sd.x - travel - bow) / len;
	float id = mod(floor(u), plates);
	float f = fract(u) * len;          // m from this plate's rear edge
	float soft = smoothstep(0.03, 0.006, px);

	vec2 own = vec2(f + id * 7.31, sd.y + id * 3.17);
	float grain = n2(own * 130.0) * soft;
	float cloud = n2(own * 5.0) * 0.6 + n2(own * 13.0) * 0.4;
	float scuff = smoothstep(0.62, 0.86, n2(vec2(own.x * 6.0, own.y * 46.0))) * smoothstep(0.35, 0.7, cloud);

	vec3 c = plate * (0.9 + 0.12 * hh(vec2(id, 3.0)) + 0.16 * (cloud - 0.5));
	c = mix(c, edge, scuff * (0.3 + 0.35 * wear));
	// the line along either side, worn through here and there
	float side = smoothstep(px, -px, abs(abs(sd.y) - (half_width - 0.085)) - 0.014);
	c = mix(c, line, side * (1.0 - smoothstep(0.55 - 0.3 * wear, 0.8 - 0.3 * wear, n2(own * vec2(11.0, 40.0)))));
	// every fourth plate: the emblem
	if (mod(id, 4.0) < 0.5) {
		vec2 p = vec2(sd.y, f - len * 0.5 + 0.02);
		float k = smoothstep(px, -px, emblem(p));
		c = mix(c, mark, k * (0.86 - 0.8 * smoothstep(0.5 - 0.2 * wear, 0.75, n2(own * 24.0))));
	}
	// the joint: this plate's rear edge catches the light, the one before it lies in its shade
	float rim = smoothstep(0.02 + px, 0.004, f);
	float shade = smoothstep(0.045 + px, 0.0, len - f);
	float gap = smoothstep(0.006 + px, 0.001, len - f);
	c = mix(c, edge, rim * 0.75);
	c *= 1.0 - shade * 0.55;
	c = mix(c, c * 0.25, gap);
	c *= 1.0 - 0.35 * smoothstep(half_width - 0.035, half_width, abs(sd.y));

	{
		// a plate rises a little to its rear edge, and rolls over it (a slope in the way it runs, turned to the view's space)
		vec2 way = vec2(1.0, 0.0);
		if (abs(lp.x) <= run * 0.5) {
			way = vec2(sign(lp.z), 0.0);
		} else {
			float s = sign(lp.x);
			vec2 o = normalize(vec2(lp.x - s * run * 0.5, lp.z));
			way = vec2(o.y, -o.x);
		}
		float slope = (0.03 - 0.5 * smoothstep(0.016, 0.0, f) + (grain - 0.5) * 0.12) * soft;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(way.x, 0.0, way.y, 0.0)).xyz * slope);
	}
	ALBEDO = lin(c);
	ROUGHNESS = clamp(mix(0.86, 0.3, gloss) + (cloud - 0.5) * 0.22 + (grain - 0.5) * 0.1, 0.05, 1.0);
	SPECULAR = 0.4;
	float glow = ember * smoothstep(0.03 + px, 0.0, len - f) * (0.55 + 0.45 * n2(vec2(sd.y * 7.0, id * 5.0)));
	EMISSION = vec3(1.0, 0.22, 0.03) * glow * 0.9;
}
"""

static var _shader: Shader


func _belt_material() -> ShaderMaterial:
	if _shader == null:
		var sh := Shader.new()
		sh.code = SHADER
		_shader = sh
	var b: Array = BELT[_look]
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("run", run)
	m.set_shader_parameter("bend", bend)
	m.set_shader_parameter("half_width", HALF)
	m.set_shader_parameter("plates", float(maxi(8, roundi(loop() / PLATE / 4.0) * 4)))
	var names := ["plate", "edge", "line", "mark"]
	for i in 4:   # (as seen: the shader turns them linear)
		var c: Color = b[i]
		m.set_shader_parameter(names[i], Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("ember", b[4])
	m.set_shader_parameter("gloss", b[5])
	m.set_shader_parameter("wear", PALETTE[_look][7])
	return m
