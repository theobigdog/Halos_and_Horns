# A demon's Minion: a decoy. Made in the demon's own body it looks exactly like it;
# made while disguised it is some loose kind of prop from this map, picked at random
# (player.gd, main.random_map_prop_type), not the one its owner is. It moves by the same
# rules a player does: same speed for that form, same gravity and jump, it bumps
# into props and walls and can't fly or pass through anything.
#
# Only its owner runs this (the owner steers it); everyone else sees it the way
# they see any other player, through the host. Steering: while the owner holds
# the skill key, `target` follows the ground under their crosshair. Let go and
# it stops, then fidgets and wanders a little like a person waiting around.
extends CharacterBody3D

const PropLib = preload("res://scripts/prop_library.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Effects = preload("res://scripts/effects.gd")
const Skills = preload("res://scripts/skills.gd")

var form := ""                 # prop type, or "" for a demon body
var outfit := {}                 # its owner's demon outfit
var fall_gravity := 13.0
var jump_velocity := 5.6
var steering := false          # the owner is holding the key
var target := Vector3.ZERO     # where it's walking to
var life := Skills.minion_lifetime()
var on_hit: Callable           # practice / host-owned: an angel's hit landed on it
var on_pop: Callable           # practice: shows and sounds its end (online the host does, for everybody: net_game.gd _minion_gone)

const Rides = preload("res://scripts/rides.gd")
const Shoved = preload("res://scripts/shoved.gd")
const HoopPlay = preload("res://scripts/hoop_play.gd")
const CloudStep = preload("res://scripts/cloud_step.gd")
const Bounce = preload("res://scripts/bounce.gd")
const Player = preload("res://scripts/player.gd")   # (its numbers for a belt)
const Brush = preload("res://scripts/brush.gd")
const DeepWater = preload("res://scripts/water_deep.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const DoorLeaf = preload("res://scripts/door_leaf.gd")
const FromUnder = preload("res://scripts/from_under.gd")
const Unstick = preload("res://scripts/unstick.gd")
var _shape: CollisionShape3D
var _has_target := false
var _hop_timer := 3.0
var _fidget_timer := 1.5
var _stuck_time := 0.0
var _landed := false              # stood on something yet?
var _step_lift := 0.0             # how far below its spot it still shows after a step up (player.gd)
var _look: Node3D
var _look_built := Transform3D.IDENTITY


func _ready() -> void:
	add_to_group("snow_walker")
	collision_mask = 1 | 2      # the world, plus the invisible map walls
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(Shoved.Knock.STANDS)   # (as its owner: from 45 degrees on it slid down where they, and a real prop, stood. Dec 27)
	platform_floor_layers = 0   # (what goes along under us doesn't take us with it, as with its owner: player.gd. Stepping onto them as books, it was thrown ahead. Dec 27)
	platform_on_leave = PLATFORM_ON_LEAVE_DO_NOTHING
	var shape := CollisionShape3D.new()
	_shape = shape
	var h: float
	if form != "":
		shape.shape = PropLib.make_shape(form)
		h = PropLib.height(form)
		_look = PropLib.make_visual(form)
	else:
		shape.shape = Bodies.make_shape("demon")
		h = Bodies.height_for("demon")
		_look = Bodies.make("demon", outfit)   # (dressed like its owner: it's a decoy)
	_look_built = _look.transform
	add_child(_look)
	shape.position.y = h / 2.0
	add_child(shape)


func bounce(up_speed: float) -> bool:
	velocity.y = up_speed
	return true


# The owner pressed the Minion jump key (Left Alt): hop now, if it's standing on something.
func jump() -> bool:
	if not is_on_floor():
		return false
	_own_way()
	velocity.y = _hop_speed()
	_hop_timer = randf_range(2.5, 6.0)
	return true


# (out of water as its owner would: player.gd)
func _hop_speed() -> float:
	return DeepWater.leap(jump_velocity, minf(DeepWater.depth_at(get_tree(), global_position), DeepWater.floats_at(_tall())), fall_gravity)


func _tall() -> float:
	return PropLib.height(form) if form != "" else Bodies.height_for("demon")


func walk_to(point: Vector3) -> void:
	target = point
	_has_target = true
	_lands_there = false


# (zero: nowhere, or it is there)
func _to_go() -> Vector3:
	var to := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	return to if _has_target and to.length() > 0.5 else Vector3.ZERO


func stop() -> void:
	steering = false
	_has_target = false
	_fidget_timer = randf_range(0.6, 2.0)


# A blessing (or anything else that hurts) hit it. Whoever decides hits treats it
# like a demon in that form (same health); when that runs out, it pops.
func take_hit(damage: int, by: Node = null) -> bool:
	if on_hit.is_valid():
		return on_hit.call(by, damage)
	return false


func pop() -> void:
	if is_queued_for_deletion():
		return   # (once is enough: two hits in one moment)
	if on_pop.is_valid():
		on_pop.call(global_position)
	else:
		Effects.puff(get_parent(), global_position + Vector3.UP * 0.6, Color(0.35, 0.05, 0.08, 0.8), 1.6)
	queue_free()


func _physics_process(delta: float) -> void:
	var game := get_tree().get_first_node_in_group("main_game")
	var us = game.get("player") if game != null else null
	if us == null or us.get("minion") != self:
		us = null
	if us != null:
		us.full_size(true)   # (player.gd)
	_step(delta)
	if is_instance_valid(us):
		us.full_size(false)
		if _shove != null:
			us.passed_by(self)


func _step(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		pop()
		return
	if _step_lift < 0.0:
		_step_lift = minf(_step_lift + delta * 3.0, 0.0)   # (what shows of it catches up smoothly)
		_show()
	_ride_along()
	if not CloudStep.vents.is_empty() and is_on_floor() and CloudStep.takes("demon", form) and CloudStep.on_vent(global_position):
		bounce(CloudStep.VENT)   # (as the demon it looks like)
	if _shove == null and _lie_over(delta):
		var here := global_position
		velocity = Vector3.DOWN * 0.5   # (only to feel what is under us, as player.gd does hanging: else the engine takes us along with who we lay on)
		move_and_slide()
		global_position = here
		velocity = Vector3.ZERO
		_tip.forget()
		return
	if _shove != null and _to_go() != Vector3.ZERO:
		var going: Vector3 = _shove.speed()
		var by_itself := _by_itself
		_hopping = _shove.in_the_air()
		_own_way()
		if by_itself:   # (on with the speed the ball had: player.gd _stop_bouncing)
			velocity = going
	elif _shove == null and not _has_target and not _lands_there and not is_on_floor() and velocity.y < -Bounce.LEAST and Bounce.bounces(form) \
			and _ride_on.is_empty() and DeepWater.depth_at(get_tree(), global_position) <= 0.0:
		_walks = false
		_by_itself = true
		shove(Vector3.ZERO, true)   # (a ball: down it comes and bounces as the real one does, as its owner would. player.gd _bounces_off)
	if _shove != null:
		_shove_step(delta)
		return
	if not _went_through.is_empty() and _ride_on.is_empty():   # (on a belt goods go through each other: _ride_along sees to it)
		let_go_past(false)
	var on_floor := is_on_floor()
	var falls := velocity.y
	var ball := Bounce.bounces(form) and (falls <= 0.0 or _hopping)
	if not on_floor or _hopping and falls > 0.0:
		var g := fall_gravity * (1.5 if velocity.y < 0.0 else 1.0)
		velocity.y = velocity.y - g * delta if not ball else Bounce.falls(form, falls, delta)
	else:
		falls = 0.0

	var want := Vector3.ZERO
	if _has_target:
		want = _to_go().normalized() * Player.demon_walk(form)
		if want == Vector3.ZERO and not steering:
			_has_target = false     # arrived after a wander
			_lands_there = not on_floor and Bounce.bounces(form)   # (a ball, on a hop: down it comes and stays, or it would roll on a long way)
	elif not steering and not _tip.off and not _tip.busy():
		_idle(delta)
	_walks = want != Vector3.ZERO
	if _walks:
		_own_way()

	# Accelerate and stop like a player does (not an instant glide).
	var flat := Vector2(velocity.x, velocity.z)
	var goal := Vector2(want.x, want.z)
	var rate := (45.0 if goal != Vector2.ZERO else 35.0) if on_floor else 12.0 if goal != Vector2.ZERO else 0.0   # (in the air nothing slows it: player.gd)
	flat = flat.move_toward(goal, rate * delta)
	velocity.x = flat.x
	velocity.z = flat.y

	if flat.length() > 0.5:
		if _walks:   # (not as it slides off something: a box turned aside catches on the edge)
			var nose: float = PropLib.front(form) if form != "" and PropLib.goes_ahead(form) else 0.0   # (a duck goes beak first, as its owner does)
			_turn_to(lerp_angle(rotation.y, atan2(-flat.x, -flat.y) - nose, 10.0 * delta))
		# People hop now and then while running about, and when something's in the way.
		_hop_timer -= delta
		if on_floor and (_hop_timer <= 0.0 or (is_on_wall() and _stuck_time > 0.15)):
			velocity.y = _hop_speed()
			_hop_timer = randf_range(2.5, 6.0)
		_stuck_time = _stuck_time + delta if is_on_wall() else 0.0
	# (pushing through a bush, it's as slow as its owner would be)
	var brush: float = 1.0 - Brush.loss_at(get_world_3d().direct_space_state, _shape.shape, _shape.global_transform)
	velocity.x *= brush
	velocity.z *= brush
	if brush < 1.0 - Brush.THICK:
		velocity.y = maxf(velocity.y, -Brush.SINK)
	var wet := DeepWater.depth_at(get_tree(), global_position)
	if wet > 0.0:   # (...and wading)
		var slow := 1.0 - DeepWater.loss(wet, _tall())
		velocity.x *= slow
		velocity.z *= slow
		brush *= slow
		velocity.y = maxf(velocity.y, -DeepWater.SINK)
	var pushed := velocity
	var tips := _tip.push(rotation.y)
	var was_at := global_position
	velocity += tips
	var arc := (falls - velocity.y) * 0.5 if ball and falls > velocity.y else 0.0
	velocity.y += arc
	HoopPlay.let_in(self, form, _hoops)   # (a ball drops through a basketball hoop, as its owner would: player.gd. It stayed up on the ring)
	move_and_slide()
	if on_floor:
		Player.out_of_floor(self, was_at)
	if (on_floor or not _landed) and form != "" and _ride_on.is_empty() and Player.pressed_down(self, was_at):
		global_position.y = was_at.y   # (against a side of something, or where it was put: sideways only, as whoever sent it out. player.gd)
	_landed = _landed or is_on_floor()
	if not is_on_floor():
		velocity.y -= arc
		if ball and not on_floor and is_on_wall() and Bounce.hits_a_wall(pushed, velocity):
			_thud_of_ours(Vector2(pushed.x, pushed.z).length() / 6.0)
	elif not on_floor or pushed.y <= 0.0:
		_hopping = false
		if ball and not on_floor and wet <= 0.0:   # (up again: player.gd _hop)
			var along := Bounce.along(velocity, get_floor_normal())
			var hits := Bounce.lands(form, falls, was_at.y - global_position.y)
			var up := Bounce.up_again(form, hits + along)
			if up > 0.0:
				_thud_of_ours(hits / 10.0)
				if not _lands_there:
					_hopping = true
					velocity.y = along + up
		_lands_there = false
	# (left by a shove a little in the slant beside us: the engine works it out of there, and the real one stays. player.gd _stood_at)
	if _lies_at.distance_to(was_at) < Player.AT_REST and tips == Vector3.ZERO and pushed.y < 0.01 and Vector2(pushed.x, pushed.z).length() < 0.01 \
			and Vector2(velocity.x, velocity.z).length() < 0.01 and global_position.y > was_at.y - 0.01 and Shoved.by_a_bank(self):
		global_position = was_at
		velocity.y = maxf(velocity.y, -1.0)
	if tips != Vector3.ZERO:   # (that is not its own speed: player.gd)
		var own := pushed.slide(get_wall_normal()) if is_on_wall() and pushed.dot(get_wall_normal()) < 0.0 else pushed
		velocity.x = own.x
		velocity.z = own.z
	if not _hoops.is_empty():
		HoopPlay.moved(self, form, was_at, delta)
	if on_floor and is_on_wall() and Vector2(pushed.x, pushed.z).length() > 0.5:   # (up a step, or over something low, as its owner goes: Dec 27)
		_step_lift = maxf(_step_lift - Player.step_onto(self, pushed, delta), -Player.STEP_HEIGHT)
	velocity.x /= brush
	velocity.z /= brush
	_ride_check()
	if _walks:
		Player.push_gates(self, pushed, _bump_ready, true)
	Player.run_into(self, pushed, _bump_ready)
	_been_by()
	# Never stand on anyone's head: hop off sideways (same as players do).
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var other := col.get_collider()
		if other == null or col.get_normal().y < 0.6:
			continue
		var someone: bool = other is CharacterBody3D or other.get("eid") != null or other.is_in_group("demon")
		if someone and (str(other.get("form")) not in ["", "<null>"] or str(other.get("possessed_type")) not in ["", "<null>"]):
			someone = false   # a demon disguised as a prop is just a prop: fine to stand on
		if someone:
			var away := Vector3(global_position.x - other.global_position.x, 0.0, global_position.z - other.global_position.z)
			if away.length() < 0.05:
				away = Vector3.RIGHT
			away = away.normalized()
			velocity.x = away.x * 4.0
			velocity.z = away.z * 4.0
			global_position += away * 0.06
			break
	_tip_step(delta, global_position - was_at)


# ---------- its middle past the edge of what it stands on (Dec 27: it stayed up there) ----------
# Then it slides off as its owner would, by the same code (tipping.gd): walking, upright, as they with Shift held; standing about it goes over
# on the edge, and lies as it came down till it walks again. Nothing else rocks it. What a shove has put there, or a ride has, isn't touched.
const Tipping = preload("res://scripts/tipping.gd")
var _tip := Tipping.new()
var _lies_as_left := false
# (what tipping.gd asks of whoever it moves)
var _move_dir: Vector2:
	get: return Vector2.ONE if _walks else Vector2.ZERO
var _fit: Basis:
	get: return _shape.transform.basis
var shape_node: CollisionShape3D:
	get: return _shape
var _pinned_by: Dictionary:
	get: return _walks_by
var _hoops := []

func shown_yaw() -> float:
	return rotation.y

func is_dashing() -> bool:
	return false

func hull() -> PackedVector3Array:
	return Player.hull_of(form, _look, _look_built)

func _not_us() -> Array[RID]:
	return _not_in_way()


func _tip_step(delta: float, moved: Vector3) -> void:
	if form == "" or PropLib.is_fixed(form) or not _ride_on.is_empty() or DeepWater.depth_at(get_tree(), global_position) > _tall() * 0.5:
		_tip.forget()
		return
	_tip.jolts = false
	_tip.step(self, delta, _walks, _lies_as_left, _pose.basis)
	if _lies_as_left or _walks:
		return
	var b := _tip.pose() if _tip.busy() or _tip.just_fell else Player.goes_on(form, _pose.basis, moved, rotation.y, is_on_floor(), delta)
	if b == _pose.basis and _lift == 0.0 and b == Basis():
		return
	_lie_as(b, _tip.lifted(self, b, _tall(), _lift, delta))
	_box_follows()


# Our box lies the way we do once there is room for it to (player.gd _box_lies).
func _box_follows() -> void:
	var to := PropLib.lying(_pose.basis) if _pose.basis.y.y < 0.7 and not Tipping.is_round(form) else Basis()
	if to.is_equal_approx(_fit):
		return
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape.shape
	q.transform = global_transform * Transform3D(to, Vector3.UP * (PropLib.half_tall(form, to) + Player.FIT_LIFT))
	q.collision_mask = collision_mask
	q.exclude = _not_in_way()
	if not get_world_3d().direct_space_state.intersect_shape(q, 8).any(func(h: Dictionary) -> bool: return h["collider"] is PhysicsBody3D and not h["collider"] is CharacterBody3D):
		_shape.transform = Transform3D(to, Vector3.UP * PropLib.half_tall(form, to))


# ---------- on a belt, or in a cabin of the big wheel (Dec 26) ----------
# It goes there as its owner would (player.gd _ride_along to _ride_check): looking like a thing as the real one beside it does, through the
# goods it is among, and off by the same push at a hatch it is too big for (main.gd _push_off); in their body as they would themselves,
# and beside a wall it doesn't fit through it is slid off.
var path_t := 0.0                # the moment of the host's clock we were last taken to
var ride_at := -1.0              # ...while we do ride (-1: we don't): sent with where we are
var ride_held := 0.0             # s a wall has held us up by now
var _ride_on: Array = []         # [ride, part], on goods also [id, seat] (Rides.goods)
var _ride_seat := {}
var _ride_waits := false
var _ride_left := Vector3.ZERO   # where our last step left us
var _went_through := []          # what it took us through: that doesn't push us off, till we walk
var _slid_off: Node3D = null
var _walks := false


func _ride_along() -> void:
	var t := Rides.host_now()
	var on := _ride_on if not _ride_on.is_empty() and is_instance_valid(_ride_on[0]) else []
	if not on.is_empty():
		var put := global_position.distance_to(_ride_left)
		if put > Player.NUDGED:
			on = _ride_at(0.5)
		if put > Player.PUT_THERE:
			path_t = t
		elif _on_goods_as_one(on) and on[0].gone_from_under(on, global_position, path_t) and _ride_at(0.5).size() < 3:
			_ride_through(0, true)   # (it falls as a real one does: player.gd)
			shove(Vector3.ZERO, true)
	if on.is_empty() or _shove != null:   # (going with a shove, what we go with is taken along, and we with it: went_along)
		_ride_seat = {}
		_ride_waits = false
		ride_held = 0.0
		if _shove == null and not _went_through.is_empty():
			_let_go_through(true)
	else:
		_ride_path(on, t)
	if _slid_off != null:
		_off_its_rail(t - path_t)
	if _shove == null:
		path_t = t


func _ride_path(on: Array, t: float) -> void:
	var ride: Node3D = on[0]
	var solid := _solid()
	var got: Dictionary = ride.carry_on_goods(on, global_transform, solid[0], solid[1], path_t, t, _ride_seat) if on.size() > 2 \
			else ride.carry_body(global_transform, solid[0], solid[1], int(on[1]), path_t, t, _ride_seat)
	global_position = ride.lift_to_deck(got["to"]) if form != "" else got["to"]
	_ride_seat = got["seat"]
	_ride_waits = got.get("waits", got["held"])
	var its_floor: bool = ride.on_its_floor(global_position, t)
	if form == "":
		ride_held = ride_held + minf(t - path_t, 0.1) if got["held"] else 0.0
		if ride_held > Player.HELD_ON:
			_slid_off = ride
		return
	ride_held = ride.held_for(ride_held, got, solid, global_transform, path_t, t) if on.size() == 2 and its_floor else 0.0
	rotation.y += got["turn"]
	if not _walks:
		_ride_through(on[2] if on.size() > 2 else 0, on.size() == 2 and not its_floor)


# As a thing, nothing but a wall is in our way, nor pushes us aside.
func _ride_through(stands_on: int, off_them: bool) -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape.shape
	q.transform = _shape.global_transform.translated(Vector3.UP * 0.04)
	q.collision_mask = collision_mask
	q.exclude = _not_in_way()
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 16):
		var c = hit["collider"]
		if c is PhysicsBody3D and not Rides.ConveyorBelt.is_wall(c) and not Rides.holds_up(c) and c.get_instance_id() != stands_on:
			_go_through(c)
	if not off_them or not is_on_floor():
		return
	q.transform.origin.y -= 0.08
	q.exclude = _not_in_way()
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 16):
		if not Rides.goods(get_tree(), hit["collider"]).is_empty():
			_go_through(hit["collider"])


func _go_through(b: PhysicsBody3D) -> void:
	add_collision_exception_with(b)
	_went_through.append(b)


# (player.gd let_go_past)
func let_go_past(by_an_edge: bool) -> void:
	for b in Shoved.past(self, _shape, _went_through, by_an_edge):
		remove_collision_exception_with(b)
		_went_through.erase(b)


# `rides`: only what stands still of a ride (we are off it).
func _let_go_through(rides := false) -> void:
	for b in _went_through.duplicate():
		var n: Node = b if is_instance_valid(b) else null
		while rides and n != null and not n.is_in_group("rides"):
			n = n.get_parent()
		if n != null:
			remove_collision_exception_with(b)
		if n != null or not rides:
			_went_through.erase(b)


func _not_in_way() -> Array[RID]:
	var out: Array[RID] = [get_rid()]
	for b in _went_through:
		if is_instance_valid(b):
			out.append(b.get_rid())
	return out


# Over the rail of a belt and down beside it, in our owner's body.
func _off_its_rail(delta: float) -> void:
	var r := _slid_off
	if not is_instance_valid(r) or _walks or not is_on_floor() \
			or r.part_at(global_position, path_t) < -1 and r.to_edge(global_position) < -Bodies.solid("demon")[0].radius - 0.05 \
			or r.part_at(global_position, path_t) > -2 and ride_held <= Player.HELD_ON:
		_slid_off = null
		return
	move_and_collide(r.outward(global_position) * Rides.ConveyorBelt.SPEED * clampf(delta, 0.0, 0.1))


# After our move: what do we stand on now?
func _ride_check() -> void:
	var was := _ride_on
	_ride_on = []
	_ride_left = global_position
	ride_at = -1.0
	if Rides.with_paths(get_tree()).is_empty():
		return
	if is_on_floor():
		_ride_on = _ride_at(0.5)
		for i in get_slide_collision_count() if _ride_on.is_empty() and form == "" else 0:   # (half over its edge: a thing rides by its middle alone)
			if get_slide_collision(i).get_normal().y > 0.7 and _ride_on.is_empty():
				_ride_on = _ride_of(get_slide_collision(i).get_collider())
	elif not was.is_empty() and is_instance_valid(was[0]) and not (_shove != null and _shove.in_the_air()):
		if velocity.y <= 0.5:
			_ride_on = _ride_at(0.8)
		elif form == "" and ride_held <= 0.0:   # (a hop off it keeps its speed)
			var ahead: Vector3 = was[0].carry(global_position, int(was[1]), path_t, path_t + 0.1) - global_position
			velocity.x += ahead.x / 0.1
			velocity.z += ahead.z / 0.1
	if _ride_on.size() < 3 and velocity.y <= 0.5 and _on_goods_as_one(was) and not was[0].on_its_floor(global_position, path_t):
		_ride_on = was
	if not _ride_on.is_empty():
		ride_at = path_t


func _on_goods_as_one(on: Array) -> bool:
	return on.size() > 2 and is_instance_valid(on[0]) and form != "" and _shove == null and not PropLib.is_fixed(form) and not _walks


func _ride_at(down: float) -> Array:
	var from := global_position + Vector3.UP * 0.2
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * down)
	q.exclude = _not_in_way()
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var on := [] if hit.is_empty() else _ride_of(hit["collider"])
	return on[0].goods_under(global_position, path_t, on) if on.size() == 2 else on


func _ride_of(c: Object) -> Array:
	if not Rides.holds_up(c):
		return Rides.goods(get_tree(), c) if c is PhysicsBody3D else []
	var n: Node = c
	while n != null and not n.has_method("carry"):
		n = n.get_parent()
	return [] if n == null else [n, int((c as Node).get_meta("ride_carry"))]


# What we bump into things with, and where it is on us.
func _solid() -> Array:
	return Rides.box_of(form, PropLib.lying(_pose.basis)) if form != "" else [_shape.shape, _shape.transform]


# (character_rig.gd: our legs)
func ride_waits() -> bool:
	return _ride_waits


# To whoever stands on us (Rides.goods).
func ridden_as_goods() -> Array:
	if form == "" or ride_at < 0.0:
		return []
	var solid := _solid()
	var on := Rides.aboard(get_tree(), global_transform, solid[0], solid[1], ride_at)
	if on.is_empty():
		return []
	on[1]["from"] = on[0].own(on[2])
	return [on[0], on[0]._part_of(on[1]), get_instance_id(), on[1]]


# Shoved, we go just as the real thing does (shoved.gd), and lie as it comes to rest until we walk or hop.
signal bumped(thing: Node, push: Vector3)   # what we slid into (shoved.gd), or walked into (player.gd run_into): main.gd _on_minion_bumped
var _bump_ready := {}                       # thing -> time it can be walked into again
var _shove: RefCounted = null
var _by_itself := false          # ...or a ball come down by itself (player.gd "Being a ball")...
var _hopping := false            # ...and bouncing on as it walks
var _lands_there := false        # it is where it was sent, in mid-air: there it stays when it is down
var _thuds: AudioStreamPlayer3D
var _thud_till := 0.0       # s: so long no quieter one is heard...
var _thud_loud := 0.0       # ...than this
var _lies_at := Vector3.INF      # where it left us
var _pose := Transform3D.IDENTITY           # how we are drawn (player.gd prop_pose)...
var _lift := 0.0                            # ...and how far that is raised


func _thud_of_ours(loud: float) -> void:   # (player.gd)
	if _thuds == null:
		_thuds = Shoved.Knock.thud_voice()
		add_child(_thuds)
	var now := Time.get_ticks_msec() / 1000.0
	loud = minf(loud, 1.0)
	if now < _thud_till and loud <= _thud_loud:   # (knock.gd _thump)
		return
	_thud_till = now + Shoved.Knock.thud_lasts(form)
	_thud_loud = loud
	Shoved.Knock.thud(_thuds, form, loud)


func shove(impulse: Vector3, drops := false) -> void:
	if form == "" or PropLib.is_fixed(form):
		return
	if _walks:   # (on our own way we're only pushed off course: player.gd _carry_on)
		var dv := (impulse * GameRules.f("knock") / PropLib.shove_mass(form)).limit_length(Player.SHOVE_KEEP)
		velocity.x += dv.x
		velocity.z += dv.z
		return
	_under_us.forget()
	_tip.forget()
	if _shove == null:
		_slim = Shoved.slimmer(form, Player.SLIMMER)
		_full = false
		_shape.shape = _slim[0]
		_shape.position.y -= _slim[1]
		_shove = Shoved.new(self, form, rotation.y, _pose.basis, _lift, drops)
	_by_itself = _by_itself and impulse == Vector3.ZERO
	_shove.hit(impulse)


func goes_with_a_shove() -> bool:
	return _shove != null


# Where the prop we look like would be just now on its way (look_alikes.gd). null: we don't go with a shove.
func goes_at() -> Variant:
	return _shove.stands_at() if _shove != null else null


# Going with one we are slimmer (player.gd _slim), but not to whoever sent us out, in their step.
var _slim := []        # [our shape then, by how much]
var _slim_at := Transform3D()
var _full := false

func full_size(on: bool) -> void:
	if _shove == null and on or _slim.is_empty() or on == _full:
		return
	_full = on
	if on:
		var solid := solid_shape()
		_slim_at = _shape.transform
		_shape.shape = solid[0]
		_shape.global_transform = solid[1]
	else:
		_shape.shape = _slim[0]
		_shape.transform = _slim_at


# A loose prop on the move goes by our box as it would by the real one: it mustn't push us (player.gd passed_by). If it is what we lie on, we wait.
func passed_by(thing: PhysicsBody3D) -> void:
	if form == "" or global_position.distance_squared_to(thing.global_position) > 64.0 or not _meets(thing, Player.TOUCHING):
		return
	if _top_of(thing) < global_position.y + 0.1:   # (that one we stand on)
		if _walks or _shove != null or not is_on_floor() or not _ride_on.is_empty():
			return
		_under_us.goes(thing)
	if thing in _went_through or _walks_by.has(thing):
		return
	if _walks:   # (what we have shoved we walk on past, as whoever sent us out does. Dec 26: we stood behind it)
		add_collision_exception_with(thing)
		_walks_by[thing] = true
	else:
		_go_through(thing)


var _walks_by := {}

func _meets(thing: PhysicsBody3D, near: float) -> bool:
	var t := FromUnder.looks_like(thing)
	return t != "" and DoorLeaf._into(FromUnder.middle(thing, t), Vector3.ZERO, PropLib.dims(t) * 0.5, _shape.shape, _shape.global_transform) > -near


func _top_of(thing: Node3D) -> float:
	var mid := FromUnder.middle(thing, FromUnder.looks_like(thing))
	return mid.origin.y + PropLib.half_tall(FromUnder.looks_like(thing), mid.basis)


# Clear of it again: it is in our way as ever (player.gd _unpin).
func _been_by() -> void:
	for n in _walks_by.keys():
		if is_instance_valid(n):
			if FromUnder.looks_like(n) != "" and ((n.has_node("Knock") or Shoved.goes(n) or _top_of(n) > global_position.y + _tall() * 0.5) and _meets(n, Player.TOUCHING) or _meets(n, 0.0)):
				continue   # (somebody who has changed back stands in our way as they are)
			if not n in _went_through:
				remove_collision_exception_with(n)
		_walks_by.erase(n)


# What we lie on goes from under us: we stay till it is clear, as a real one does (from_under.gd, just as player.gd _lie_over). true: we wait.
var _under_us := FromUnder.new()

func _lie_over(delta: float) -> bool:
	if form == "" or PropLib.is_fixed(form) or _to_go() != Vector3.ZERO or not _under_us.held() and not _under_us.asked and (not is_on_floor() or not _ride_on.is_empty()):
		_under_us.forget()
		return false
	if _under_us.asked:
		return true
	for n: PhysicsBody3D in _under_us.look(self, form, solid_shape()[1], delta):
		if not n in _went_through:
			_go_through(n)
	var game := get_tree().get_first_node_in_group("main_game")
	if not _under_us.held() or game == null or game.get("held_up") == null:
		return false
	match _under_us.then(self, form, solid_shape()[1], game.held_up._under, delta):
		FromUnder.DROPS:
			shove(Vector3.ZERO, true)
			return false
		FromUnder.TIPS:
			_under_us.asked = true
			_tip_off(game)
	return true


func _tip_off(game: Node) -> void:
	var way: Dictionary = await game.fall_of(self, _under_us.going())
	if not _under_us.asked:
		return   # (it went off by itself meanwhile, or was shoved)
	var them := _under_us.all_of_them()
	_under_us.forget()
	if not way.is_empty():
		shove(Vector3.ZERO, true)
		if _shove != null:
			_shove.follow(way["keys"], way["offset"])
		return
	for n: Node in them:   # (we stand on it as ever)
		if n in _went_through:
			remove_collision_exception_with(n)
			_went_through.erase(n)


func went_along(by: Vector3, t: float) -> void:
	global_position += by
	path_t = t


func _shove_step(delta: float) -> void:
	_shove.step(delta, Vector3.ZERO)
	move_and_slide()
	_ride_check()
	_shove.after(delta)
	var look: Array = _shove.look()
	_lie_as(Basis(Vector3.UP, -rotation.y) * (look[0] as Basis), look[1])
	if _shove.over:
		_lies_as_left = true
		var rests: bool = _shove.rests()
		var knocked: bool = _shove.knocked
		_end_shove()
		if rests:
			_come_to_rest(knocked)


# (player.gd _come_to_rest)
func _come_to_rest(knocked: bool) -> void:
	var game := get_tree().get_first_node_in_group("main_game")
	if game == null or game.get("held_up") == null or not _ride_on.is_empty():
		return
	match _under_us.comes_to_rest(self, form, solid_shape()[1], knocked, game.held_up):
		FromUnder.DROPS:
			shove(Vector3.ZERO, true)
		FromUnder.TIPS:
			_tip_off(game)


func _end_shove() -> void:
	let_go_past(true)
	velocity = _shove.speed() if _shove.keep else Vector3.ZERO
	_lies_at = global_position if _shove.rests() else Vector3.INF
	_shove.end()
	_shove = null
	_slim = []
	_by_itself = false
	_shape.shape = PropLib.make_shape(form)
	_box_lies()


func _box_lies() -> void:
	var b := PropLib.lying(_pose.basis) if not PropLib.TYPES[form].get("round", false) else Basis()
	_shape.transform = Transform3D(b, Vector3.UP * PropLib.half_tall(form, b))


func _lie_as(turned: Basis, lift: float) -> void:
	turned = turned.orthonormalized()
	var mid := Vector3.UP * PropLib.height(form) * 0.5
	_lift = lift
	_pose = Transform3D(turned, mid - turned * mid + Vector3.UP * lift)
	_show()


func _show() -> void:
	_look.transform = Transform3D(Basis(), Vector3.UP * _step_lift) * _pose * _look_built


# We walk, or hop: up again, and things are in our way.
func _own_way() -> void:
	if _shove != null:
		_end_shove()
	_lies_as_left = false
	remove_meta("leans")
	if not _went_through.is_empty():
		_let_go_through()
	if _pose != Transform3D.IDENTITY:
		_lie_as(Basis(), 0.0)
		_box_lies()


func prop_pose() -> Transform3D:
	return _pose


# Our box as we are drawn (door_leaf.gd, main.gd _solid_of).
func solid_shape() -> Array:
	return PropLib.solid_shape(form, global_transform, _pose) if form != "" else [_shape.shape, _shape.global_transform]


# Waiting around: little turns, and every so often a few steps somewhere.
func _idle(delta: float) -> void:
	_fidget_timer -= delta
	if _fidget_timer > 0.0:
		return
	_fidget_timer = randf_range(1.2, 3.5)
	if randf() < 0.35:
		var a := randf() * TAU
		walk_to(global_position + Vector3(cos(a), 0.0, sin(a)) * randf_range(1.5, 3.5))
	else:
		var turn := randf_range(-1.2, 1.2)
		for part: float in [1.0, 0.5, -1.0, -0.5, 0.2, -0.2]:   # (as far round as there is room, or the other way)
			if _turn_to(rotation.y + turn * part):
				break


# No turn swings what we look like into anything, as with whoever sent us out (player.gd _turns_into, by its numbers): walls and loose things
# are measured apart, and what we touch or are in already is no leave to go in further. Before Dec 30 a bench beside a wall swung right into it
# as it fidgeted, and the engine freed it the shortest way: down through the floor. (Our owner's own body is as round as they come.)
func _turn_to(yaw: float) -> bool:
	if form != "" and absf(angle_difference(rotation.y, yaw)) > 0.0001 and not _has_room(yaw) and (_turns_deeper(yaw, true) or _turns_deeper(yaw, false)):
		return false
	rotation.y = yaw
	return true


func _turns_deeper(yaw: float, walls_only: bool) -> bool:
	for deep: float in Player.TURN_DEEP:
		if _has_room(rotation.y, deep, walls_only):
			return not _has_room(yaw, deep, walls_only)
	return false


# Would our box, turned like that right here, be clear of everything? `slim`: m all round that may be in something all the same.
func _has_room(yaw: float, slim := 0.0, walls_only := false) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape.shape if slim <= 0.0 else Unstick._slimmer(_shape.shape, slim)
	q.transform = Transform3D(Basis(Vector3.UP, yaw), global_position + Vector3.UP * Player.FIT_LIFT) * _shape.transform
	q.collision_mask = collision_mask
	q.exclude = _not_in_way()
	return not get_world_3d().direct_space_state.intersect_shape(q, 16).any(func(hit: Dictionary) -> bool:
		var c: Object = hit["collider"]
		return c is PhysicsBody3D and not c is CharacterBody3D and (not walls_only or Rides.ConveyorBelt.is_wall(c)))
