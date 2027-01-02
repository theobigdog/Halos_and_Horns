# A player hiding as a prop gets shoved, and goes exactly as that prop would.
#
# Dec 22: they used to be pulled to a spot worked out from the push: a crate hopped 0.4 m in one step where a real one
# slides for half a second, an oven didn't move at all, a stack of books went half as far again. Running into things was a
# way to find demons. So the real prop's own code moves them now (knock.gd): it runs on a stand-in of the prop that nobody
# sees or touches, stepped along with the player (player.gd _physics_step), and the player follows it: its middle, how it
# leans, rocks, goes over or rolls. Everyone else gets that as they get any other move of theirs.
#
# The player is still a body, and can't be put through a wall or a floor: where the stand-in gets somewhere they can't
# (over an edge that still holds their side up), they go as far as they can and it comes back to them. Props and people
# the stand-in slides past, as a real one does, don't stop them either.
extends RefCounted

const Knock = preload("res://scripts/knock.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const LookAlikes = preload("res://scripts/look_alikes.gd")
const DoorLeaf = preload("res://scripts/door_leaf.gd")
const Unstick = preload("res://scripts/unstick.gd")

# All first guesses.
const FASTEST := 40.0        # m/s it may move us at (books shoved at a sprint: 14, an apple: 33)
const FALL := 14.0           # ...and down
const RISE_MAX := 0.6        # m our foot may stand above its (on a slope our near side holds us up; it goes by its middle)
const UPRIGHT := 0.17        # a normal that points up no more than this: a wall, and no bank (80 degrees)
const CURB := 0.3            # m: as high a one as it goes over (knock.gd looks for walls from there up)
const EDGE_SPEED := 1.2      # m/s: it has gone over an edge that still holds us up: on outward at least this fast...
const STRAY := 0.3           # m: this far off a fall that was worked out for it, we carry on by ourselves
const EDGE_TIME := 0.25      # ...till we're clear of it, or this much longer than that should take
const PAST := 0.04           # m: this far from what it took us through we are past it...
const ON_TOP := 0.03         # ...and with our foot no further below its top than this we are on it
const IN_US := 0.01          # m deep in us as it comes to rest: that would push us off (or up: Dec 30)
const ON_US := 0.02          # m: raised by this we still meet who stands on us, and no longer what we stand on

var over := false            # it has come to rest, or something else has taken us somewhere...
var keep := false            # ...or it can't go on, and we keep the speed it had
var knocked := true          # (or it goes down the way that was worked out for it: follow)

var _p: CharacterBody3D
var _k: Node
var _prop: StaticBody3D
var _snap := 0.0             # how far down our body sticks to the ground by itself
var _at := Vector3.ZERO      # where the last step left us
var _rise := 0.0
var _held := 0.0
var _way := Vector3.ZERO
var _going := Vector3.ZERO   # the way we were sent in this step
var _on_us := []             # props and people that touch us as we set out, for this one move (_not_held)
var _banks := []             # what of the map's we have met that is too steep to stand on: that is for it to go by, not for us (knock.gd _on_steep)


# Its own box, slimmer (player.gd SLIMMER): what the body of whoever goes with a shove is like meanwhile. [the shape, by how much].
static func slimmer(type_name: String, by: float) -> Array:
	var shape := PropLib.make_shape(type_name)
	var least := PropLib.dims(type_name)
	by = minf(by, minf(least.x, minf(least.y, least.z)) * 0.3)
	if shape is BoxShape3D:
		(shape as BoxShape3D).size -= Vector3.ONE * by * 2.0
	else:
		(shape as CylinderShape3D).radius -= by
		(shape as CylinderShape3D).height -= by * 2.0
	return [shape, by]


# `lean`: how the look is turned, about its middle, on top of the way the prop faces; `lift`: how far the look is raised. `drops`: what we stood
# on has just gone from under us.
func _init(player: CharacterBody3D, type_name: String, yaw: float, lean: Basis, lift: float, drops := false) -> void:
	_p = player
	_snap = _p.floor_snap_length
	_k = stand_in(_p, type_name, _p.global_position, yaw, lean, lift)
	_prop = _k.prop
	_lean_on(_p, _prop)
	_k.vel = _p.velocity
	_k.rode_at = _p.path_t
	_k.chain = func(other: Node, push: Vector3) -> void: _p.bumped.emit(other, push)
	_at = _p.global_position
	if drops:
		_p.floor_snap_length = 0.0   # (off something low we'd be down at once)
	elif _p.is_on_floor():
		_rise = risen(_k, _at.y)


# The prop that somebody looks like whose foot is at `at`, for its own code to move.
static func stand_in(who: Node3D, type_name: String, at: Vector3, yaw: float, lean: Basis, lift: float) -> Node:
	var facing := Basis(Vector3.UP, yaw)
	var round_one: bool = PropLib.TYPES.get(type_name, {}).get("round", false)
	var b := facing if round_one else (facing * lean).orthonormalized()   # (a round one stands, and its look turns: knock.gd)
	var turned := lean.orthonormalized() if round_one else Basis()
	if not round_one and absf(lean.y.y) < 0.1 and PropLib.TYPES.get(type_name, {}).get("shape", "") == "box" and Knock.Settle.rolls(type_name):
		var flat := PropLib.lying(lean)   # (a box that looks round lies flat as well: only its look has rolled)
		b = (facing * flat).orthonormalized()
		turned = flat.inverse() * lean.orthonormalized()
	var mid := b * Vector3(0.0, PropLib.height(type_name) * 0.5, 0.0)
	var stands := PropLib.origin_height(type_name, b) if round_one or not turned.is_equal_approx(Basis()) else lift + PropLib.height(type_name) * 0.5 - mid.y   # (its foot where ours is, looking just as we do now)
	var body := StaticBody3D.new()
	body.name = "ShovedAs"
	body.collision_layer = 0
	body.collision_mask = 0
	body.top_level = true
	body.set_meta("prop_type", type_name)
	body.set_meta("ground_offset", stands)
	var look := Node3D.new()
	look.set_meta("built", Transform3D.IDENTITY)
	look.transform = Transform3D(turned, Vector3.ZERO)
	body.add_child(look)
	who.add_child(body)
	body.global_transform = Transform3D(b, at + Vector3(-mid.x, stands, -mid.z))
	var k := Knock.new()
	k.name = "Knock"
	k.by_hand = true
	k.prop = body
	body.add_child(k)
	return k


# Their foot is at `y`: standing on a slope, or half over an edge, the ground under its middle is what it slides on (or the edge that holds its
# side). Down there it goes, by as much as this says.
static func risen(k: Node, y: float) -> float:
	var up: float = y - k.floor_here()
	if up <= 0.0 or up >= RISE_MAX:
		return 0.0
	k.pos.y -= up
	return up


# Left leaning by a fall that was worked out for it (knock.gd follow), it doesn't stand itself up when it is shoved again. We remember that as the real
# one does, till we move by ourselves. (Dec 27: a barrel that lay across another slid on it; a demon who looked like it straightened up and rolled off.)
static func _lean_on(from: Node, to: Node) -> void:
	if from.has_meta("leans"):
		to.set_meta("leans", from.get_meta("leans"))
		if from is Node3D and from.is_inside_tree():
			to.set_meta("leans_at", from.global_transform)   # (to the hair: main.fall_of)
	else:
		to.remove_meta("leans")


func hit(impulse: Vector3) -> void:
	over = false
	knocked = true
	var lay: bool = (_k._life == 0.0 or _k.resting) and impulse != Vector3.ZERO and _p.velocity.length() < 0.5   # (who is on the way already doesn't stop for it)
	_k.hit(impulse)
	if lay:
		_k.sets_off_with_it()


# In the air? (Then no belt and no cabin takes it along, nor us.)
func in_the_air() -> bool:
	return not _k.grounded


# Down the way prop_settle.gd worked out for it: [[seconds, Transform3D], ...].
func follow(keys: Array, offset: float) -> void:
	over = false
	knocked = false
	_k.follow(keys, offset)
	_k.grounded = false


# Has it come to rest by itself?
func rests() -> bool:
	return _k.resting


# ...where something too steep to stand on is at its side? It may lie a little in that, and then we lie there too.
func rests_by_a_bank() -> bool:
	return _k.resting and not _banks.is_empty()


# Did something of the map's that is too steep to stand on stop `p`, or push it, in its last move?
static func by_a_bank(p: CharacterBody3D) -> bool:
	for i in p.get_slide_collision_count():
		var c := p.get_slide_collision(i)
		if c.get_normal().y > UPRIGHT and c.get_normal().y < Knock.TOO_STEEP and Knock._map_piece(c.get_collider()):
			return true
	return false


# Is that one on the move just now, a real prop by its knock or somebody who looks like one with a shove?
static func goes(n: Node) -> bool:
	var k: Node = n.get_node_or_null("Knock")
	return k != null and k.is_physics_processing() or n.has_method("goes_with_a_shove") and n.goes_with_a_shove()


# Where the real one stood as this step began (look_alikes.gd).
func stands_at() -> Transform3D:
	return LookAlikes.as_step_began(_prop).translated(Vector3.UP * _rise)


# How fast it's going now (what we keep if we carry on by ourselves).
func speed() -> Vector3:
	return _k.vel


# Before our move: on it goes, and we after it. `ride`: how far anything but what it stands on took us since the last step.
func step(delta: float, ride: Vector3) -> void:
	_k.pos += ride
	if _p.global_position.distance_to(_at + ride) > 0.05:
		over = true   # (put somewhere else meanwhile: a portal, the host)
		_p.velocity = Vector3.ZERO
		return
	if _k.waits:
		_p.velocity = Vector3.ZERO
		return
	_k.step(delta)
	_go_by(_k.slides_on)
	_p.went_along(_k.rode, _k.rode_at)   # (a belt under it, or a cabin's floor: we go where it goes)
	_not_held()
	var to: Vector3 = _k.shown().origin
	var here := _p.global_position
	var v := (Vector3(to.x - here.x, 0.0, to.z - here.z) / delta).limit_length(FASTEST)
	var foot: float = _k.foot()
	if not _k.grounded:
		v.y = maxf((foot + _rise - here.y) / delta, -FALL)
	elif foot > here.y + 0.02:
		v.y = minf((foot - here.y) / delta, FALL)   # (up onto something under its middle)
	elif not _p.is_on_floor():
		v.y = maxf((foot - here.y) / delta, minf(_p.velocity.y, 0.0) - Knock.GRAVITY * delta)
	_p.velocity = v
	_going = Vector3(v.x, 0.0, v.z)
	if _k.grounded:
		_over_a_curb(Vector3(v.x, 0.0, v.z) * delta)
	# (in the air as well: off a ledge, and thrown back by something before it is far down, it is up there again once its middle is. Dec 27: our side
	# met the ledge first, and we fell where the real one lay on it, up to 1.7 m away)
	elif _k.vel.y < 0.0 and _k.heading() == null and _over_a_curb(Vector3(v.x, 0.0, v.z) * delta):
		_p.velocity.y = 0.0   # (onto it first, or we would be down beside it again)


# Whoever stands on a real prop, or in it, doesn't hold it: it slides out from under them. Us they did. Our body is slimmer than the prop as we go, so
# who has just stepped up on us comes down onto that, and within the engine's margin of it (a mm, by chance of the height they came at) they and the
# floor had us between them: not one move got through, till they walked off. (Dec 30: a decoy walked over a demon who looked like books, and they stayed
# where real ones slide 3.4 m. Nearly every prop low enough to be stepped onto did that.) So nothing loose that touches us is there for this one move of
# ours, only for its own: who stands on us still does. What we stand on is not meant.
func _not_held() -> void:
	_hold_again()
	for b in _loose_in(_p.shape_node.shape, ON_US):
		_p.add_collision_exception_with(b)
		_on_us.append(b)


func _loose_in(shape: Shape3D, up: float) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = _p.shape_node.global_transform.translated(Vector3.UP * up)
	q.collision_mask = _p.collision_mask
	q.exclude = _p._not_in_way()
	return _p.get_world_3d().direct_space_state.intersect_shape(q, 16).map(func(hit: Dictionary) -> Object: return hit["collider"]).filter(
			func(b: Object) -> bool: return b is PhysicsBody3D and _is_loose(b) and not _is_under(b) and not b in _p.get_collision_exceptions())


# (what lies askew may reach up into us, and hold us up all the same: then the middle of it is further down than our foot)
func _is_under(b: PhysicsBody3D) -> bool:
	var type: String = str(b.get_meta("prop_type")) if b.has_meta("prop_type") else DoorLeaf.form_of(b)
	return PropLib.TYPES.has(type) and LookAlikes.middle(b, type).origin.y < _p.global_position.y


# A prop, or anybody at all: no part of the map, and of nothing that moves there.
static func _is_loose(b: PhysicsBody3D) -> bool:
	return b is CharacterBody3D or b.is_in_group("prop") or b.has_method("take_hit")


func _hold_again() -> void:
	for b in _on_us:
		if is_instance_valid(b):
			_p.remove_collision_exception_with(b)
	_on_us.clear()


# A bank too steep to stand on: our own body has another shape than the prop, and it would push us off our way, and that after us.
func _go_by(bank: PhysicsBody3D) -> void:
	if bank != null and not bank in _banks:
		_p.add_collision_exception_with(bank)
		_banks.append(bank)


# A curb, or a seam between two floors: the prop is up on it when its middle gets there, but our side would stop at it.
func _over_a_curb(move: Vector3) -> bool:
	var from := _p.global_transform
	var hit := KinematicCollision3D.new()
	if move.length() < 0.0005 or not _p.test_move(from, move, hit) or not Knock._map_piece(hit.get_collider()):
		return false
	if _k.goes_on_up(hit.get_position(), hit.get_normal()):
		_go_by(hit.get_collider())   # (no curb: a bank)
		return false
	for lift: float in [0.03, 0.12, CURB]:
		var up := from.translated(Vector3.UP * lift)
		if not _p.test_move(from, Vector3.UP * lift) and not _p.test_move(up, move):
			if _p.test_move(up.translated(move), Vector3.DOWN * lift, hit):
				lift += hit.get_travel().y
			_p.global_position.y += lift + 0.001
			return true
	return false


# After our move: what stopped us, and what holds us up.
func after(delta: float) -> void:
	# (over a low edge, the engine's snap had us on the floor below for a step while it only began to fall, or was still held by the last of its side,
	# which our slimmer box is past already. Dec 27)
	var dip: float = _k.foot() - _p.global_position.y
	if _k.heading() == null and dip > 0.005 and dip <= _p.floor_snap_length + 0.02 and not _p.test_move(_p.global_transform, Vector3.UP * dip):
		_p.global_position.y += dip
	var here := _p.global_position
	_at = here
	var wall := Vector3.ZERO
	var met := false
	var slope: bool = _k.slopes
	for i in _p.get_slide_collision_count():
		var c := _p.get_slide_collision(i)
		var n := c.get_normal()
		var other := c.get_collider()
		if n.y > UPRIGHT and n.y < Knock.TOO_STEEP and Knock._map_piece(other):
			_go_by(other)
			met = true
			continue
		slope = slope or n.y > 0.5 and n.y < 0.99 and Knock._map_piece(other)
		if absf(n.y) > 0.5 and (_k.heading() == null or not (other.has_meta("prop_type") or Knock.LookAlikes.DoorLeaf.form_of(other) != "")):
			continue   # (it holds us up; but on a way that was worked out for it we go over the edge of what still had one of us, as it does)
		if Knock._map_piece(other):
			# (coming down over the lip of a belt's rail our heel scrapes along it: that is behind us, and stops nobody)
			if not _k._edges or n.dot(_going) < 0.0:
				wall += Vector3(n.x, 0.0, n.z)
		elif other is PhysicsBody3D and not other in _p._went_through:
			met = true
			_p.add_collision_exception_with(other)
			_p._went_through.append(other)   # (it mustn't push us off where we lie: let go of once we are past it)
	if wall != Vector3.ZERO:
		var gate: Node = _k.would_push()   # (a gate that swings: swing_gate.gd)
		if gate != null:
			_k.push_gate(gate, INF)
	var to: Vector3 = _k.shown().origin
	var off := Vector3(here.x - to.x, 0.0, here.z - to.z)
	if _k.heading() != null:
		over = over or off.length() > STRAY   # (its way is worked out already: something of the map's keeps us from it)
	# (...but costs our body a few cm in that step, which the prop doesn't lose: no wall, so we catch up)
	# (...and what slopes under us holds us by our side: that puts us a little aside, and not the prop, which goes by its middle. Dec 27)
	elif not met and off.length() > (RISE_MAX if slope and wall == Vector3.ZERO else 0.1 if _k._edges and wall == Vector3.ZERO else 0.004):
		_k.pos += off
		if wall.length() > 0.01 and _k.vel.dot(wall) < 0.0:
			_k.bounce_off(wall.normalized())   # (we're a little wider than it, some of us: it hadn't got there yet)
	var flat := Vector3(_k.vel.x, 0.0, _k.vel.z)
	if flat.length() > 0.2:
		_way = flat.normalized()
	if _k.grounded or _k.slopes:   # (down a slope it goes in small hops, our side on it all the way)
		_held = 0.0
		_rise = clampf(here.y - _k.foot(), 0.0, RISE_MAX) if _p.is_on_floor() else 0.0
	elif _p.is_on_floor() and here.y > _k.foot() + _rise + 0.05:
		if flat.length() < EDGE_SPEED:
			_k.vel.x = _way.x * EDGE_SPEED
			_k.vel.z = _way.z * EDGE_SPEED
		_held += delta
		if _held > PropLib.dims(_k.type_name).length() * 0.5 / EDGE_SPEED + EDGE_TIME:
			over = true   # (a gap in the floor, too narrow for us)
			keep = true
	else:
		_rise = move_toward(_rise, 0.0, delta)
	if _k.resting:
		over = true
	_hold_again()
	_p.let_go_past(_k.grounded and _k.heading() == null)


# Props (and whoever looks like one) that somebody was taken through are out of their way only as long as they are in them. Past one, or on top
# of it, it stands there for them again as it does for the real prop. (Dec 27: they stayed out of the way till one moved, so a crate that
# slid by another, tipped over and came to lie on it sank into it as soon as the shove was spent, if it was a demon.)
# Which of `went` are those? `by_an_edge`: it holds us up though our middle is beside it. (Whoever can't be seen holds nobody up.)
static func past(p: CharacterBody3D, shape: CollisionShape3D, went: Array, by_an_edge: bool) -> Array:
	var out := []
	var mid := BoxShape3D.new()
	mid.size = Vector3(0.02, 0.1, 0.02)
	for b in went:
		var type := ""
		if is_instance_valid(b) and b.is_inside_tree():
			type = str(b.get_meta("prop_type")) if b.has_meta("prop_type") else DoorLeaf.form_of(b)
		if not PropLib.TYPES.has(type):
			continue   # (part of a ride, or somebody as they are)
		var its: Transform3D = b.solid_shape()[1] if b.has_method("solid_shape") else LookAlikes.middle(b, type)
		var half := PropLib.dims(type) * 0.5
		if DoorLeaf._into(its, Vector3.ZERO, half, shape.shape, shape.global_transform) <= -PAST:
			out.append(b)
		elif not DoorLeaf.unseen(b) and p.global_position.y >= its.origin.y + PropLib.half_tall(type, its.basis) - ON_TOP \
				and (by_an_edge or DoorLeaf._into(its, Vector3.ZERO, half, mid, Transform3D(Basis(), p.global_position + Vector3.DOWN * 0.05)) > 0.0):
			out.append(b)
	return out


# How we look: [the turn about our middle, in the world; how far the look is raised for it].
func look() -> Array:
	var xf: Transform3D = _k.shown()
	return [xf.basis, xf.origin.y - _k.foot() - PropLib.height(_k.type_name) * 0.5]


func end() -> void:
	_hold_again()
	if _p.is_inside_tree():
		for b in _loose_in(Unstick._slimmer(_p.shape_node.shape, IN_US), 0.0):   # (who still stands in us: as with what we were taken through, after())
			_p.add_collision_exception_with(b)
			_p._went_through.append(b)
	_p.floor_snap_length = _snap
	for b in _banks:
		if is_instance_valid(b) and not ("_stone" in _p and b in _p._stone):   # (player.gd _find_stone)
			_p.remove_collision_exception_with(b)
	_banks.clear()
	if is_instance_valid(_prop):
		_lean_on(_prop, _p)
		_k.done_with()
	_prop = null
	_k = null
