# A turning deck (Dec 26): the carousel's and the merry-go-round's `path` (rides.gd), as conveyor_belt.gd and big_wheel.gd are theirs. It says
# where whatever is on it is at any moment of the ride's own time: round the upright with the deck, and up and down with the figure it is on.
# Before, a thing that was knocked about on the deck stayed behind, a shoved one slid as if the deck stood still, and each PC had the deck
# where its own clock said: a demon who looked like it did none of that.
#
# Where: a place on the deck is `q`, in the ride's own space with the deck at angle 0 and every figure at rest. A resized ride is stretched as
# it always was, and carries along an oval: q is stretched after it has gone round. (The things on it aren't: they only turn.)
# What can be stood on is worked out from the very solids the ride is made of (`_floors`), so that a real thing, asked by its middle, and a
# player, who feels for a body under their feet, are on it at the same places, the rim, the sleighs and the roof as well.
extends RefCounted

const STAYS := 0.001         # m (conveyor_belt.gd)
const UNDER := 0.15          # m: so much lower than a floor somebody still counts as on it (the plinth beside the deck lies 0.2 m lower)
const OVER := 2.6            # ...and so much higher: a jump
const HANGS := 0.35          # m: how far out a body hangs over what carries it

var period := 10.0
var bob_period := 3.0
var bob := 0.0
var stretch := Vector3.ONE   # the piece's scale
var _spin: Node3D
var _figs: Array             # [node, its height at rest, phase]: rides.gd's
var _solids := []            # [part, its middle (x, z), how far it reaches from there, the planes it is bounded by ([]: it is a round one), its top then]
var _bodies: Array           # what is stood on, to be moved at once
var _deck: Array             # [from how far out, to how far out, how high]: the deck's floor, the same all the way round
var _reach := 0.0            # m from the middle to the outermost of them


# `solids`: [part, shape, where it is on the deck at angle 0 and at rest].
func _init(p: Dictionary, spin: Node3D, figs: Array, solids: Array, bodies: Array) -> void:
	period = p["period"]
	_deck = p["deck"]
	_bodies = bodies
	bob_period = p.get("bob_period", 3.0)
	bob = p.get("bob", 0.0)
	_spin = spin
	_figs = figs
	for s: Array in solids:
		_add(s[0], s[1], s[2])


# (a ride has its nodes from rides.gd: nothing to build again at another size)
func fit(scale: Vector3) -> bool:
	stretch = Vector3(_sound(scale.x), _sound(scale.y), _sound(scale.z))
	return false


static func _sound(s: float) -> float:
	return s if absf(s) > 0.0001 else 0.0001


# ---------------------------------------------------------------- where it stands

func angle(own: float) -> float:
	return TAU * fposmod(own, period) / period


func rise(part: int, own: float) -> float:
	return bob * sin(TAU * fposmod(own, bob_period) / bob_period + float(_figs[part][2])) if part >= 0 and part < _figs.size() else 0.0


func pose(own: float) -> void:
	_spin.rotation.y = angle(own)
	for i in _figs.size():
		(_figs[i][0] as Node3D).position.y = float(_figs[i][1]) + rise(i, own)
	if Engine.is_in_physics_frame() and _spin.is_inside_tree():
		for b: Node3D in _bodies:   # (or what is under a rider is where it was a step ago, till this step is over: big_wheel.gd)
			b.force_update_transform()


# From the ride's space (true metres) onto the deck, and back.
func _on_deck(p: Vector3, part: int, own: float) -> Vector3:
	var q := (p / stretch).rotated(Vector3.UP, -angle(own))
	q.y -= rise(part, own)
	return q


func _off_deck(q: Vector3, part: int, own: float) -> Vector3:
	q.y += rise(part, own)
	return q.rotated(Vector3.UP, angle(own)) * stretch


# ---------------------------------------------------------------- riding (rides.gd)

func carry(p: Vector3, part: int, o0: float, o1: float) -> Vector3:
	return _off_deck(_on_deck(p, part, o0), part, o1)


func turn(_p: Vector3, _part: int, o0: float, o1: float) -> float:
	return wrapf(angle(o1) - angle(o0), -PI, PI)


# The seat of what stands on it at the own time `own`, {} when it is on nothing of it. `low`: its lowest point, and how far off what it stands on
# that may be; `mid`: its middle, from its origin.
func seat(xf: Transform3D, low: float, own: float, mid := Vector3.ZERO, slack := 0.2) -> Dictionary:
	var at := xf * mid
	var on := _floor_near(Vector3(at.x, low, at.z), own, slack)
	if on.is_empty():
		return {}
	xf.origin.y += float(on[1]) - low   # (set down exactly: conveyor_belt.gd says why)
	return seat_here(xf, own, mid, on[0])


# `i`: the figure, -1 the deck and all that turns with it; `q`: where its middle is on that; `b`: how it is turned, less the deck's turn.
func seat_here(xf: Transform3D, own := 0.0, mid := Vector3.ZERO, part := -1) -> Dictionary:
	return {"i": part, "q": _on_deck(xf * mid, part, own), "b": Basis(Vector3.UP, -angle(own)) * xf.basis, "m": mid, "from": own}


func place(k: Dictionary, own: float) -> Transform3D:
	var b := Basis(Vector3.UP, angle(own)) * (k["b"] as Basis)
	return Transform3D(b, _off_deck(k["q"], k["i"], own) - b * (k["m"] as Vector3))


# (as conveyor_belt.gd's)
func stay(k: Dictionary, before: Dictionary) -> void:
	if before.has("q") and before["i"] == k["i"]:
		var a: Vector3 = k["q"]
		var b: Vector3 = before["q"]
		if Vector2(a.x - b.x, a.z - b.z).length() < STAYS:
			k["q"] = Vector3(b.x, a.y, b.z)


# Its seat goes on to the own time `own`. [a wall holds it: never; how far it was turned]
func step_on(k: Dictionary, own: float, _space: PhysicsDirectSpaceState3D, _world: Transform3D, _shape: Shape3D, _rel: Transform3D) -> Array:
	var by := wrapf(angle(own) - angle(k["from"]), -PI, PI)
	k["from"] = own
	return [false, by]


# What of it carries a body at p: a figure's number, -1 the deck; -2: nothing. (Up to a jump over it.)
func part_at(p: Vector3, own: float) -> int:
	var best := -2
	var top := -INF
	if in_reach(p, 0.0):
		for f: Array in _floors(p, own):
			if f[1] <= p.y + UNDER and f[1] > top:
				top = f[1]
				best = f[0]
	return best if p.y <= top + OVER else -2


# Could something that is there be on it at all? (conveyor_belt.gd)
func in_reach(p: Vector3, far: float) -> bool:
	return Vector2(p.x, p.z).length() <= _reach * maxf(absf(stretch.x), absf(stretch.z)) + far


# ...and exactly: what something stands on, whose lowest point is as high as p, under its middle.
func floor_at(p: Vector3, own: float, slack: float) -> int:
	var on := _floor_near(p, own, slack)
	return on[0] if not on.is_empty() else -2


# Somebody over the deck who has sunk into it within a hand's breadth is put back on it.
func lift(p: Vector3) -> Vector3:
	var out := Vector2(p.x / stretch.x, p.z / stretch.z).length()
	var top: float = _deck[2] * stretch.y
	if out >= _deck[0] and out <= _deck[1] and p.y < top and p.y >= top - 0.45:
		p.y = top
	return p


# How fast it may be taking along a body at p (m/s): only on it (and as far out as a body hangs over).
func speed_at(p: Vector3, _own: float) -> float:
	if not in_reach(p, HANGS) or p.y < -0.15 or p.y > _high * absf(stretch.y) + OVER:
		return 0.0
	var q := p / stretch
	return TAU / period * (Vector3(q.z, 0.0, -q.x) * stretch).length() + rise_at(p, _own)


func rise_at(p: Vector3, _own: float) -> float:
	return TAU / bob_period * bob * absf(stretch.y) if in_reach(p, HANGS) else 0.0


# ---------------------------------------------------------------- what can be stood on

var _high := 0.0             # the highest top of all


# (All of them upright, or cones: a straight line down meets the inside of each once.)
func _add(part: int, shape: Shape3D, at: Transform3D) -> void:
	var c := at.origin
	if shape is CylinderShape3D:
		var top: float = c.y + shape.height * 0.5
		_solids.append([part, Vector2(c.x, c.z), shape.radius, [], top])
		_reach = maxf(_reach, Vector2(c.x, c.z).length() + shape.radius)
		_high = maxf(_high, top)
		return
	var planes := []
	var far := 0.0
	if shape is BoxShape3D:
		var half: Vector3 = shape.size * 0.5
		for i in 3:
			for side: float in [1.0, -1.0]:
				var n: Vector3 = at.basis[i].normalized() * side
				planes.append(Plane(n, n.dot(c) + half[i]))
		far = Vector2(half.x, half.z).length()
		_high = maxf(_high, c.y + half.y)
	else:   # (carousel.gd says what its other shapes are bounded by)
		for p: Plane in shape.get_meta("planes", []):
			planes.append(Plane(p.normal, p.d + p.normal.dot(c)))
		for p: Vector3 in shape.points:
			far = maxf(far, Vector2(p.x, p.z).length())
			_high = maxf(_high, c.y + p.y)
	_solids.append([part, Vector2(c.x, c.z), far, planes, 0.0])
	_reach = maxf(_reach, Vector2(c.x, c.z).length() + far)


# How high its top is over that spot of the deck, at rest (-INF: it isn't there).
func _top(s: Array, x: float, z: float) -> float:
	var off := Vector2(x, z).distance_squared_to(s[1])
	if off > float(s[2]) * float(s[2]):
		return -INF
	if s[3].is_empty():
		return s[4]
	var top := INF
	for p: Plane in s[3]:
		var left := p.d - p.normal.x * x - p.normal.z * z
		if p.normal.y > 0.0001:
			top = minf(top, left / p.normal.y)
		elif p.normal.y > -0.0001 and left < 0.0:
			return -INF
	return top


# Everything of it that is over or under p (true metres): [[part, how high its top is], ...].
func _floors(p: Vector3, own: float) -> Array:
	var q := (p / stretch).rotated(Vector3.UP, -angle(own))
	var out := []
	for s: Array in _solids:
		var top := _top(s, q.x, q.z)
		if top > -INF:
			out.append([s[0], (top + rise(s[0], own)) * stretch.y])
	return out


func _floor_near(p: Vector3, own: float, slack: float) -> Array:
	var best := []
	if in_reach(p, 0.0):
		for f: Array in _floors(p, own):
			if absf(f[1] - p.y) <= slack and (best.is_empty() or absf(f[1] - p.y) < absf(best[1] - p.y)):
				best = f
	return best
