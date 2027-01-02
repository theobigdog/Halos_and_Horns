# A loose prop getting shoved: it slides, hops, wobbles, tips over (tall things),
# or rolls (round things), bumps off walls, and settles.
#
# This isn't the physics engine. It's a small, simple simulation that every computer
# runs from the same push, so everyone sees the same thing. Only the host decides
# pushes (blessing hits, melee, kicks, chain bumps), and when a prop comes to rest
# the host sends where it ended up, which fixes any tiny difference between screens.
#
# Demons disguised as props go by it too (Dec 22), so that what a shove does is never a clue about who is a demon: a
# practice bot has one of these on it like a prop (`disguise`), and a shoved player follows an unseen stand-in of the prop
# they look like, which one of these moves (`by_hand`: shoved.gd).
extends Node

const PropLib = preload("res://scripts/prop_library.gd")
const Facts = preload("res://scripts/menu_facts.gd")
const Effects = preload("res://scripts/effects.gd")
const Sfx = preload("res://scripts/sfx.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const Rides = preload("res://scripts/rides.gd")

# All first guesses, for the group to test.
const GRAVITY := 16.0
const FRICTION := 8.0           # m/s of sliding speed lost per second on the ground
const ROLL_FRICTION := 1.6      # round things roll on much further
const ROLL_DOWN := 0.7          # ...and a slope pulls them on with this share of its steepness (the rest goes into the turning). First guesses:
const ROLL_MOST := 7.0          # m/s a slope gets them to
const TRUNDLE := Vector2(0.5, 1.1)   # m/s something round that has gone over rolls off at: on the way it fell, and to one side
const LYING_FRICTION := 5.0     # tipped-over things scrape along
const WALL_BOUNCE := 0.35       # share of speed kept bouncing off a wall
const TIP_BASE := 3.0           # push speed (m/s) that tips a prop as wide as it is tall
const WOBBLE_SPRING := 70.0
const WOBBLE_DAMP := 7.0
const WOBBLE_MAX := 0.3         # radians
const ROCK_BACK := 3.0          # radians/s at most: how hard it rocks back off a wall it is pushed against (_rocks_clear)
const CHAIN_SPEED := 2.5        # sliding into another prop this fast shoves it too...
const CHAIN_SHARE := 0.6        # ...with this share of its own speed and weight
const MAX_TIME := 8.0           # give up and settle after this long, whatever happens

const Bounce = preload("res://scripts/bounce.gd")   # (Dec 29: what each kind of ball does, PropLib.TYPES "bouncy")
const Brush = preload("res://scripts/brush.gd")
const Settle = preload("res://scripts/prop_settle.gd")
const HoopPlay = preload("res://scripts/hoop_play.gd")   # (Dec 22: a ball goes through a basketball hoop)
const LookAlikes = preload("res://scripts/look_alikes.gd")   # (Dec 26: whoever is disguised as a prop stops it as that prop does)
const Beside = preload("res://scripts/prop_beside.gd")   # (Jan 1: what stands a little to one side of it, or where it falls over)
const SOLID := 1 | HoopPlay.NET_LAYER   # the world, and a volleyball net
var _ball: SphereShape3D
static var _thud: AudioStreamWAV

var main: Node                  # main.gd (decides chain bumps and sends the resting spot)
var prop: PhysicsBody3D         # (held_up.gd asks for somebody disguised as one, too)
var index := -1
var type_name := ""
var vel := Vector3.ZERO
var pos := Vector3.ZERO         # the prop's origin
var basis := Basis.IDENTITY
var ground_offset := 0.0        # how far the origin sits above the floor (more once tipped over)
var tipped := false
var _tip_dir := Vector3.ZERO    # which way it's falling over
var _tip_reach := 0.0           # how far from the middle the edge it falls over on is
var _tilt := 0.0
var _tilt_vel := 0.0
var held := false               # going over, it is held up by something loose just now
var _leant := 0.0               # s it has lain against something loose while going over (_held_by)
const LEAN_FOR := 0.5           # ...and if that doesn't give way within this long, there it leans (first guess)
var _pivot := Vector3.ZERO
var _wobble := 0.0
var _wobble_vel := 0.0
var _wobble_dir := Vector3.ZERO
var _rolling := Basis.IDENTITY  # round things: how the visual has turned while rolling
var _visual: Node3D
var _still := 0.0
var _life := 0.0
var _voice: AudioStreamPlayer3D
var _chained := {}              # props we already bumped this time (no ping-pong)
var disguise := false           # it isn't a loose prop but a demon who looks like one: nobody is told where it rests
var by_hand := false            # ...and whoever has it calls step() (shoved.gd), not the engine
var waits := false              # ...in step with a real one (sets_off_with_it)
var _as: CollisionObject3D      # ...or it only works out where that one would get to (tried)...
var _ahead := 0.0               # ...and is so many s ahead of the clock
var tell := Callable()          # ...or it goes along with somebody seen from outside, and says when it lands instead of making a noise (knock_heard.gd): tell.call(how loud, where dust rises from its middle; not loud: that is the dust)
var goes_by := -1.0             # ...and the belts go by this moment then (-1: none has it)
const THUD_FOR := 0.12          # s the thud of a prop of mass 1 lasts: a softer one on top of it isn't heard (by its steps, not by the player: every screen hears the same)
var _thud_for := 0.0
var _thud_loud := 0.0
var chain := Callable()         # ...and passes on a shove to a prop it slides into (chain.call(prop, push))
var gate := Callable()          # ...and what opens a gate it runs into, if that isn't for push_gate to say (gate.call(leaf, where): shove_seen.gd)
var resting := false            # come to rest since the last shove
var grounded := false           # standing on something after the last step
var _off := 0.0                 # m/s: how fast it slides off an edge that holds only its side (0: it isn't)
var _off_at := Vector3.INF
var _off_way := Vector3.ZERO
var _nowhere := 0.0
var _braced := false            # ...and something is in the way there: it stays, half over the edge
var rode := Vector3.ZERO        # how far a ride under it took it in the last step...
var rode_at := -1.0             # ...up to this moment of the host's clock (rides.gd; -1: not on its way yet)
# Its middle past an edge that its side still lies on (Dec 26). A lamp pushed off a belt lay level in the air with its foot on the rail,
# as the floor was looked for under its foot, and somebody disguised as one beside it on the ground, or the other way round.
# Now it goes on out, held up, till it is clear, and then falls: a real prop as a disguise, whose own body lies on that edge
# as well (shoved.gd). Only near a ride, and only off what is higher than EDGE_DROP: everything else is _rim's. (Dec 27: it went for the whole of every
# map with a ride on it, and lower edges were nobody's there: a chair shoved half over the shrine's upper step, 12.5 cm, went down into the side of that,
# and a demon who looked like it stayed up on it. On the rides themselves _rim leaves a lamp in the air, its foot on the deck.)
const EDGE_DROP := 0.15         # m further down than this under its middle: it is past an edge
const EDGE_NEAR := 1.5          # m from a ride: about as far as a long prop's end is from its middle, so it goes by one rule till it is clear of it
const EDGE_SPEED := 1.2         # m/s it goes on out at, at least...
const EDGE_TIME := 0.25         # ...till it is clear, or this much longer than that should take: then it goes down where it is (all first guesses)
var _edges := false             # it is near one in this step (asked as it goes: it may slide there, or away from there)
var _rides := []                # all there are: [path, from the world into its space], looked up when it is hit
var _edge_for := 0.0            # s it has been held up by its side
# Ground too steep for anybody to stand on (Dec 27). A real prop knocked onto it stopped there, on a bank of 54 degrees as well, and so did a player who
# looked like it, hanging; a decoy went on down to the bottom, 3 m further. Now it goes down, without friction, on whatever part of its foot touches the
# ground first (its middle would have it half inside), till all of that is over ground that holds it. All who look like it go along (shoved.gd).
const STANDS := Facts.STANDS     # degrees: the steepest ground that anything, and anybody, stays on (player.gd, minion.gd)
const TOO_STEEP := cos(deg_to_rad(STANDS)) + 0.001   # a normal that points up less than this (player.gd _in_the_way)
const CURB_MOST := 0.3           # m: what is steep, but no higher than this, it goes up over (_meets_a_curb)
const STEEP_HOP := 0.25          # share of its speed into it that it comes off it again with, when it comes down hard (as on a floor)
const STEEP_RISE := 0.05         # m a step it comes up at most, on top of what its way up it asks for: set down half in the ground, it doesn't jump out
var slopes := false              # what is right under its middle isn't level
var slides_on: PhysicsBody3D     # what it goes down on in this step (null: it doesn't)
var _fell_over := false          # it has just come down on its side: into some, perhaps
var _by_a_bank := false          # its side comes down on some, says _rim
var _slides := false             # it is on its way down, in the air for a moment or not
var _slid_to := Vector3.INF      # ...and hasn't got more than a few cm from here...
var _slid_for := 0.0             # ...for so many s: held in a groove, or by something that lies there
# Flopping over onto the way it would really rest (Ted, Nov 29: "if something looks like it would tip, or fall,
# or fall over, or fall over and roll away, IRL, I want it to do these things in the game too"): a prop placed
# leaning, or left leaning by something else, turns from _flop_from to _flop_to once it is on the ground.
var _flop := 0.0                # 0: not flopping; else how far through (up to 1)
var _flop_speed := 0.0
var _flop_from := Basis.IDENTITY
var _flop_to := Basis.IDENTITY
# A fall the host worked out (prop_settle.gd: the round's props settling), played as it comes: [[seconds, Transform3D], ...].
var _path := []
var _path_t := 0.0


# Get the knock state for a prop, starting it if needed.
# (as_disguise: `the_prop` is a practice bot disguised as one)
static func on(the_main: Node, the_prop: StaticBody3D, the_index: int, as_disguise := false) -> Node:
	var k := the_prop.get_node_or_null("Knock")
	if k:
		return k
	k = load("res://scripts/knock.gd").new()
	k.name = "Knock"
	k.main = the_main
	k.prop = the_prop
	k.index = the_index
	k.disguise = as_disguise
	the_prop.add_child(k)
	return k


func _type() -> String:
	return str(prop.get("prop_type")) if disguise and not prop.has_meta("prop_type") else str(prop.get_meta("prop_type", ""))


func _ready() -> void:
	set_physics_process(not by_hand)
	set_process(false)
	type_name = _type()
	pos = prop.global_position
	basis = prop.global_transform.basis.orthonormalized()
	# Already lying down (knocked over earlier, or we joined after it was)?
	tipped = PropLib.TYPES.get(type_name, {}).get("lying", false) or basis.y.dot(Vector3.UP) < 0.7
	# (a prop the map placed leaning has no resting pose on record: work out how its lowest point sits)
	ground_offset = prop.get_meta("ground_offset", PropLib.origin_height(type_name, basis))
	_visual = prop.get_child(0) as Node3D
	if _visual:
		# (how the look was built: one made smaller or bigger is a scaled node, and stays that size as it rolls. And how
		# far it has rolled already: shoved again, it goes on from there)
		if not _visual.has_meta("built"):
			_visual.set_meta("built", _visual.transform)
		elif _round() or _lying_roller():
			_rolling = (_visual.transform * (_visual.get_meta("built") as Transform3D).affine_inverse()).basis.orthonormalized()


# Something round lying on its side (a tipped-over barrel, keg, bin, candle...): it rolls across its length,
# and slides along it (Ted, Nov 27: "everything should roll, especially if it's already tipped over").
func _lying_roller() -> bool:
	return tipped and absf(basis.y.y) < 0.7 and not _round() and Settle.rolls(type_name)


func _brush_shape() -> Shape3D:
	if _ball == null:
		_ball = SphereShape3D.new()
		_ball.radius = maxf(_radius(), 0.05)
	return _ball


func _round() -> bool:
	return PropLib.TYPES.get(type_name, {}).get("round", false)


func _radius() -> float:
	return PropLib.half_width(type_name) if PropLib.TYPES.has(type_name) else 0.4


# A box goes over (or rocks) on one of its four bottom edges, never a corner: the way it was pushed, turned to
# the nearest side of the box, and how far that side is from the middle. Pushed at a slant, it used to tip about
# a slanted axis and end up balanced on a corner, floating (Ted, Nov 27: a stack of books). Round things go any way.
func _edge_toward(flat_dir: Vector3) -> Array:
	var d: Dictionary = PropLib.TYPES.get(type_name, {})
	if d.get("shape", "") != "box":
		return [flat_dir, _radius()]
	var size: Vector3 = d["size"]
	var best := flat_dir
	var reach := _radius()
	var best_dot := -2.0
	var up := 1   # (which of its own ways is up: one lying on its side, or standing on its end, has others: Dec 26)
	for i: int in [0, 2]:
		if absf(basis[i].y) > absf(basis[up].y) + 0.01:
			up = i
	for ax in [[basis.x, size.x], [basis.y, size.y], [basis.z, size.z]]:
		var v: Vector3 = ax[0]
		if v == basis[up]:
			continue
		v.y = 0.0
		if v.length() < 0.01:
			continue
		v = v.normalized()
		for s in [-1.0, 1.0]:
			if (v * s).dot(flat_dir) > best_dot:
				best_dot = (v * s).dot(flat_dir)
				best = v * s
				reach = float(ax[1]) * 0.5
	return [best, reach]


# Which way a shove along `dir` takes it over ([way, reach], _edge_toward), [] if it stays up: there is no room, or nothing to go over.
# Nothing is knocked onto its end (Dec 26: benches and bicycles stood on one end after a shove along their length; 397 of
# the 910 ways to shove a box did that): where that is how it would land, it falls to the side instead if that is lower than it
# stands, the way it was pushed a little toward, or else only rocks. (tipping.gd: a disguise that goes over by itself lies lower, too.)
func _goes_over(dir: Vector3) -> Array:
	var first := _edge_toward(dir)
	if _lies_low(first[0]):
		return first if _tip_clear(first) else []
	var across := Vector3.UP.cross(first[0])
	var side := _edge_toward(across if across.dot(dir) > -0.02 else -across)
	for e: Array in [side, _edge_toward(-(side[0] as Vector3))]:
		if _lies_low(e[0]) and _tip_clear(e):
			return e
	return []


# Gone over that way, does it lie no higher than it stands now, and not on an end?
func _lies_low(way: Vector3) -> bool:
	if not PropLib.TYPES.has(type_name):
		return true
	var b := Basis(Vector3.UP.cross(way).normalized(), PI * 0.5) * basis
	return PropLib.half_tall(type_name, b) <= PropLib.half_tall(type_name, basis) + 0.01 and not Settle.on_end(type_name, b)


# Shoved along `dir`, would one that stands like that fall some other way than it is pushed (_goes_over), or not at all?
static func goes_aside(type: String, stands: Basis, dir: Vector3) -> bool:
	var k: Node = load("res://scripts/knock.gd").new()
	k.type_name = type
	k.basis = stands
	var out: bool = not k._lies_low(k._edge_toward(dir)[0])
	k.free()
	return out


# The middle of what it stands on.
func _foot_middle() -> Vector3:
	var mid := pos + basis * Vector3(0.0, _height() * 0.5, 0.0)
	return Vector3(mid.x, pos.y - ground_offset, mid.z)


func _height() -> float:
	return PropLib.height(type_name) if PropLib.TYPES.has(type_name) else 1.0


# Falls as the host worked out (main._prop_fall_here), and lies there (leaning on a wall, say: meta "leans").
func follow(keys: Array, offset: float) -> void:
	if PropLib.is_fixed(type_name):
		set_physics_process(false)
		return
	_leaves()
	resting = false
	_path = keys
	_path_t = 0.0
	vel = Vector3.ZERO
	_tilt = 0.0
	_tilt_vel = 0.0
	_wobble = 0.0
	_wobble_vel = 0.0
	_flop = 0.0
	if by_hand and not _round():   # (the way somebody's look has rolled is in those keys already; a real one's is not)
		_rolling = Basis.IDENTITY
	var end: Transform3D = keys[-1][1]
	pos = end.origin
	basis = end.basis
	ground_offset = offset
	tipped = PropLib.TYPES.get(type_name, {}).get("lying", false) or basis.y.dot(Vector3.UP) < 0.7
	prop.set_meta("moved_to", pos)   # (where it ends up, for anyone joining while it falls)
	prop.set_meta("moved_basis", basis)
	prop.set_meta("ground_offset", ground_offset)
	if PropLib.at_rest(type_name, basis):
		prop.remove_meta("leans")
	else:
		prop.set_meta("leans", true)
	set_physics_process(not by_hand)


# It goes from where it lay: what lies on it may have nothing under it soon (held_up.gd).
func _leaves() -> void:
	if (resting or _life == 0.0) and _path.is_empty() and not disguise and not by_hand and main and main.get("held_up") != null:
		main.held_up.goes(prop)


# Where a fall it is following ends (null: it isn't following one).
func heading():
	return null if _path.is_empty() else Transform3D(basis, pos)


# A shove: `impulse` is a velocity change for a prop of mass 1 (heavier props move less).
func hit(impulse: Vector3) -> void:
	if PropLib.is_fixed(type_name):
		# Fixed in place (Creative): it never moves. (Dec 20, Ted: "once I bump into it, suddenly it becomes live... and
		# gravity pulls it down": the shove was refused, but this node's own _physics_process, which Godot starts by
		# itself, ran on and dropped it.)
		set_physics_process(false)
		return
	_rides = Rides.with_paths(prop.get_tree()).map(func(r) -> Array: return [r.path, r._frame.global_transform.affine_inverse()])
	_edge_for = 0.0
	if disguise:
		type_name = _type()   # (a practice bot's prop may be changed under it: the tests do)
	_leaves()
	if not by_hand and (resting or rode_at < 0.0):
		rode_at = Rides.host_now()
		var on := Rides.rides_now(prop.get_tree(), prop, rode_at)
		if not on.is_empty():   # (a belt has had it till now: on from where it is by now, not from where it came to rest)
			pos = on[0].origin
			basis = (on[0] as Transform3D).basis.orthonormalized()
		elif resting and prop.global_position.distance_to(pos) > 0.001:   # (put somewhere else since: on from there, and not from where it came to rest. Dec 26)
			pos = prop.global_position
			basis = prop.global_basis.orthonormalized()
			ground_offset = prop.get_meta("ground_offset", ground_offset)
	if resting:
		_thud_for = 0.0
	resting = false
	set_physics_process(not by_hand)
	if not _path.is_empty():   # (knocked while falling: on from where it is now)
		_path = []
		# (...and not as one that leans where that fall would have left it. Dec 27: two falls that end 3 degrees apart, one flat and one leaning, a real
		# barrel and a demon who looks like it: shoved on the way, the one slid on as it hung there, the other righted itself and rolled off, 2 m)
		prop.remove_meta("leans")
		var now := prop.global_transform.orthonormalized()
		pos = now.origin
		basis = now.basis
		ground_offset = Settle.offset_of(type_name, basis)
	var dv := impulse * GameRules.f("knock") / PropLib.shove_mass(type_name)
	if Bounce.bounces(type_name):
		dv = wild(type_name, dv, index)   # (Dec 21: the beach ball pops up and goes off to one side)
	vel += dv
	_still = 0.0
	_life = 0.0
	_braced = false
	_slides = false
	# (one leaning as prop_settle.gd left it, against a wall say, doesn't stand itself up: once it has slid off, the host
	# settles it again)
	if _flop <= 0.0 and _tilt <= 0.0 and PropLib.TYPES.has(type_name) and not PropLib.at_rest(type_name, basis) and not prop.has_meta("leans"):
		_flop_from = basis
		_flop_to = PropLib.rest_basis(type_name, basis)
		_flop = 0.0001
		_flop_speed = 0.6
	var flat := Vector3(dv.x, 0.0, dv.z)
	var speed := flat.length()
	var stands_on_end := tipped and Settle.on_end(type_name, basis)
	if speed < 0.05 or tipped and not stands_on_end or _round() or _tilt > 0.0 or _flop > 0.0:
		return
	# Tall, narrow things go over easily; squat, wide ones mostly wobble.
	var tip_speed := clampf(TIP_BASE * (_radius() * 2.0) / _height(), 0.9, 6.0) if not stands_on_end else 0.9
	# (Dec 20, Ted: the Odd Cadet synth by the music store's window "rolled through the wall, out the window": it
	# tipped over toward the wall a hand's width away, and the fall itself never looked at the wall. A prop with no
	# room to go over just rocks against what's in the way.)
	var over := _goes_over(flat / speed) if speed >= tip_speed else []
	if not over.is_empty():
		var edge := over
		_tip_dir = edge[0]
		_tip_reach = edge[1]
		_tilt_vel = 2.0 + (speed - tip_speed) * 0.7
		_wobble = 0.0
		_wobble_vel = 0.0
	else:
		var edge := _edge_toward(flat / speed)
		_wobble_dir = edge[0]
		_tip_reach = edge[1]
		_wobble_vel += speed / tip_speed * 5.0


# Somebody's stand-in that lay still has just been shoved: it sets off in the step in which a real prop's own would, whose node has come, or come to life
# again, at this very moment. Shoved by something else that goes, in the middle of a step, that is the next one. (Jan 2: they went a step ahead of it then.)
func sets_off_with_it() -> void:
	waits = true
	process_physics_priority = -1000   # (before whoever steps it)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if by_hand:
		waits = false
		set_physics_process(false)
		return
	if not is_instance_valid(prop) or not (disguise or prop.is_in_group("prop")):
		queue_free()   # possessed or gone: a demon has it now
		return
	step(delta)
	var us = main.get("player") if main else null
	if us is CharacterBody3D and us.has_method(&"passed_by"):
		us.passed_by(prop)   # (it doesn't push us, if we look like a prop: the real one wouldn't budge either)
		if is_instance_valid(us.get("minion")):
			us.minion.passed_by(prop)   # (nor our decoy)


func step(delta: float) -> void:
	_life += delta
	_thud_for -= delta
	if not _path.is_empty():
		_path_t += delta
		if _path_t < _path[-1][0]:
			prop.global_transform = Settle.pose_at(_path, _path_t)
			return
		_path = []
		prop.global_transform = Transform3D(basis, pos)
		rode_at = Rides.host_now() if not tell.is_valid() else goes_by
		_thump(0.5)
		_settle(false)
		return
	_ride()
	var ball := Bounce.bounces(type_name)
	var flat := Vector3(vel.x, 0.0, vel.z)
	var speed := flat.length()
	var mid := Vector3(0.0, _height() * 0.5, 0.0)
	var was := pos + basis * mid   # (a ball's middle, before it moves: for a basketball hoop)

	# Sideways: slide or roll, stopping at walls and other props.
	if speed > 0.001:
		# (slower through a bush, as a disguise shoved into one is: Dec 20)
		var move := flat * delta * (1.0 - Brush.loss_at(prop.get_world_3d().direct_space_state, _brush_shape(), Transform3D(Basis(), pos + basis * Vector3(0.0, _height() * 0.5, 0.0))))
		var probe_y := pos.y - ground_offset + minf(_height(), 0.6) * 0.5
		var from := Vector3(pos.x, probe_y, pos.z)
		var hit := _cast(from, from + move + flat / speed * _radius())
		if hit.is_empty():
			hit = Beside.meets(self, move, minf(_height(), 0.6) * 0.5)
		if hit.is_empty():
			# (Dec 20: one ray through its middle let a wide prop through a gap narrower than it is, and never
			# saw a wall it had started in. Its own box, from the ray's height up, has to fit through as well.)
			hit = _sweep(move)
		if hit.is_empty() and _tilt_vel > 0.0 and not _tip_clear([_tip_dir, _tip_reach], move, LIES) and _on_the_level():
			# (Jan 1 2027, Ted: a chair half in a wall, and a table. There was room to go over where it began to, and then it slid on while it fell,
			# till it lay in the wall. It goes no further than it can lie down. One in the air, thrown up onto a belt, or on a bank goes on as ever.)
			vel.x = 0.0
			vel.z = 0.0
			flat = Vector3.ZERO
		elif hit.is_empty():
			pos += move
			if ball:
				_keep_inside()
		else:
			var n: Vector3 = hit["normal"]
			n.y = 0.0
			n = n.normalized() if n.length() > 0.01 else -flat / speed
			var other: Object = hit["collider"]
			if (hit.has("looks") or other is StaticBody3D and other.is_in_group("prop")) and speed > CHAIN_SPEED:
				_shove_other(other, flat)
			elif other is StaticBody3D and other.is_in_group(&"push_leaf"):
				push_gate(other, speed)
			bounce_off(n)
			flat = Vector3(vel.x, 0.0, vel.z)
		var rolled := flat.length()   # (after any bounce off a wall)
		if _round() and rolled > 0.001:
			var axis := (basis.inverse() * Vector3.UP.cross(flat / rolled)).normalized()
			_rolling = Basis(axis, rolled * delta / _radius()) * _rolling
		elif _lying_roller() and rolled > 0.001:
			# turn about its own length (its local up) by how far it went across it
			var along := basis.y.normalized()
			var across := flat - along * flat.dot(along)
			var spin := signf(along.dot(Vector3.UP.cross(across))) * across.length() * delta / _radius()
			_rolling = Basis(Vector3.UP, spin) * _rolling

	# Up and down: fall onto whatever is below.
	_edges = not _rides.is_empty() and _near_a_ride()
	var under := _under()
	var floor_y: float = under["position"].y if not under.is_empty() else -50.0
	var bottom := pos.y - ground_offset
	var falls := vel.y
	vel.y -= GRAVITY * delta
	var goes := vel.y * delta   # (how far up or down it gets in this step)
	if ball:   # (to the hair, or each bounce would be a little higher or lower than the law says, as the steps fall: bounce.gd)
		vel.y = Bounce.falls(type_name, falls, delta)
		goes = _under_a_ceiling((falls + vel.y) * 0.5 * delta)
	var steep := _on_steep(under, bottom, bottom + goes)
	slopes = not under.is_empty() and floor_y > bottom - 0.6 and (under["normal"] as Vector3).y < 0.99
	# (its middle is past the edge of what it stands on, or comes down past one: Dec 26)
	var rim := []
	if steep.has("edge"):   # (over the top of a bank, its side still up there)
		rim = _rim(steep["y"], bottom + goes, floor_y, Vector3.ZERO, true)
		if rim.is_empty():
			rim = [steep["y"], Vector3.ZERO]
		steep = {}
	elif not steep.is_empty():
		pass
	elif _edges and floor_y < bottom - EDGE_DROP:
		if vel.y < 0.0 and _edge_holds(-goes, delta):
			vel.y = 0.0
			goes = 0.0
	elif floor_y < bottom - _ledge() and goes <= RIM_ON:   # (rising faster than that, it is over whatever it finds)
		rim = _rim(bottom, bottom + goes, floor_y)
		if _by_a_bank:
			steep = _on_steep(under, bottom, bottom + goes, true)
	elif vel.y <= 0.0 and (_meets_a_curb() or _fell_over):
		if not _fell_over:
			rim = _rim(bottom + minf(_height(), 0.6) * 0.5, bottom + _ledge(), floor_y, Vector3(vel.x, 0.0, vel.z))
		if rim.is_empty():
			steep = _on_steep(under, bottom, bottom + goes, true)
		_fell_over = false
	if not rim.is_empty():
		floor_y = rim[0]
	var was_at := bottom
	bottom += goes
	var on_ground := false
	if not steep.is_empty():
		bottom = minf(steep["y"], maxf(bottom, was_at + speed * delta * 2.0 + STEEP_RISE))
		on_ground = _down_it_goes(steep["normal"], delta)
	elif bottom <= floor_y or _keeps_to(floor_y, bottom, speed * delta) and rim.is_empty():
		bottom = floor_y
		if ball:
			on_ground = _bounces(falls, was_at - floor_y, under if rim.is_empty() else {})
		elif vel.y < -3.0:
			_thump(minf(-vel.y / 10.0, 1.0))
			vel.y = -vel.y * 0.25   # a little hop
		else:
			vel.y = 0.0
			on_ground = true
	pos.y = bottom + ground_offset
	grounded = on_ground
	if on_ground:
		_edge_for = 0.0
		_slides = _slides and _braced
	if HoopPlay.is_ball(type_name):
		var hoop := HoopPlay.along(prop.get_tree(), was, pos + basis * mid, vel, _radius(), delta)
		if not hoop.is_empty() and hoop["touched"]:
			pos = (hoop["c"] as Vector3) - basis * mid
			vel = hoop["v"]
			if hoop["hit"] > 1.0:
				_thump(minf(hoop["hit"] / 8.0, 1.0))

	# Friction while on the ground.
	if on_ground and speed > 0.0:
		var f := ROLL_FRICTION if _round() else (LYING_FRICTION if tipped else FRICTION)
		if _lying_roller():
			# rolling across its length, scraping along it
			var along := basis.y.normalized()
			var h_vel := Vector3(vel.x, 0.0, vel.z)
			var a_part := along * h_vel.dot(along)
			var c_part := h_vel - a_part
			a_part = a_part.move_toward(Vector3.ZERO, LYING_FRICTION * delta)
			c_part = c_part.move_toward(Vector3.ZERO, ROLL_FRICTION * delta)
			vel.x = a_part.x + c_part.x
			vel.z = a_part.z + c_part.z
			f = 0.0
		var slowed := maxf(speed - f * delta, 0.0)
		vel.x *= slowed / speed
		vel.z *= slowed / speed
	elif not on_ground and ball:   # (a beach ball slows in the air)
		var slower := 1.0 - float(Bounce.of(type_name)["air"]) * delta
		vel.x *= slower
		vel.z *= slower

	if on_ground and slopes and rim.is_empty() and steep.is_empty() and (_round() or _lying_roller()):
		vel += _downhill(under) * delta

	_slide_off(rim[1] if on_ground and not rim.is_empty() else Vector3.ZERO, delta)

	# Flopping onto the nearest face it can rest on, its lowest point kept on the floor all the way.
	if _flop > 0.0 and on_ground:
		var angle := maxf(_flop_from.y.angle_to(_flop_to.y) + _flop_from.x.angle_to(_flop_to.x) * 0.5, 0.25)
		_flop_speed += 16.0 * delta
		_flop = minf(_flop + _flop_speed * delta / angle, 1.0)
		basis = _flop_from.slerp(_flop_to, _flop).orthonormalized()
		if _flop >= 1.0:
			basis = _flop_to
			_flop = 0.0
			tipped = PropLib.TYPES.get(type_name, {}).get("lying", false) or basis.y.dot(Vector3.UP) < 0.7
			_thump(0.6)
			# ...and something round that went over trundles off the way it fell
			var lean := Vector3(_flop_from.y.x, 0.0, _flop_from.y.z)
			if lean.length() > 0.05 and (_lying_roller() or _round()):
				_trundle(lean.normalized())
		ground_offset = PropLib.origin_height(type_name, basis)
		pos.y = bottom + ground_offset

	# Tipping over: it falls faster the further it leans.
	if _tilt_vel > 0.0:
		_tilt_vel += 9.0 * sin(_tilt + 0.2) * delta
		if not on_ground or not _held_by(_tilt + _tilt_vel * delta, delta):   # (on its way down it turns on: it lies against something only once it stands on something)
			_tilt += _tilt_vel * delta
		vel.x *= 0.96
		vel.z *= 0.96
		if _tilt >= PI / 2.0 or _leant > LEAN_FOR:
			_finish_tipping(_leant <= LEAN_FOR)
	# Wobbling: a springy rock back and forth that dies away.
	if _wobble != 0.0 or _wobble_vel != 0.0:
		_wobble_vel += (-WOBBLE_SPRING * _wobble - WOBBLE_DAMP * _wobble_vel) * delta
		var next := clampf(_wobble + _wobble_vel * delta, -WOBBLE_MAX, WOBBLE_MAX)
		if _rocks_clear(next):
			_wobble = next
		else:   # (a wall is there: it stays on this side of it, and rocks back off it)
			if not _rocks_clear(_wobble):   # (it has slid nearer since)
				_wobble = 0.0
			_wobble_vel = -signf(next) * minf(absf(_wobble_vel) * WALL_BOUNCE, ROCK_BACK)
		if absf(_wobble) < 0.002 and absf(_wobble_vel) < 0.02:
			_wobble = 0.0
			_wobble_vel = 0.0

	_apply()

	# At rest?
	var moving := Vector2(vel.x, vel.z).length() > 0.05 or not on_ground or _tilt_vel > 0.0 or _wobble_vel != 0.0 or _flop > 0.0
	_still = 0.0 if moving else _still + delta
	if _still > 0.25 or _life > MAX_TIME and (on_ground or not ball or _life > MAX_TIME + 2.0):   # (a ball isn't left hanging in the air)
		_settle()


# On a belt, in a cabin of the big wheel, or on a turning deck: whatever else it does there, it is taken along as far as the walls let it, and
# turned with it (rides.gd carry_loose). So one that comes to rest there does it on the ride, and rides on without a jolt.
func _ride() -> void:
	var from := rode_at
	rode_at = Rides.host_now() + _ahead if not tell.is_valid() else goes_by
	rode = Vector3.ZERO
	if from < 0.0 or rode_at < 0.0:
		return
	var got := Rides.carry_loose(prop.get_tree(), type_name, Transform3D(basis, pos), pos.y - ground_offset, from, rode_at, prop.get_instance_id(), [prop, prop.get_parent(), _as])
	if got.is_empty():
		return
	var mid := Vector3(0.0, _height() * 0.5, 0.0)
	var was := pos + basis * mid
	pos = got["to"]
	if got["turn"] != 0.0:
		var b := Basis(Vector3.UP, got["turn"])
		basis = b * basis
		vel = b * vel
		_tip_dir = b * _tip_dir
		_wobble_dir = b * _wobble_dir
		_flop_from = b * _flop_from
		_flop_to = b * _flop_to
	rode = pos + basis * mid - was


# The bottom edge it's falling over on (it moves along with the prop if it slides).
func _update_pivot() -> void:
	_pivot = _foot_middle() + _tip_dir * (_tip_reach if _tip_reach > 0.0 else _radius())


# Going over by as much as `tilt`, does it come down against another loose prop, or somebody who looks like one (Jan 1: a locker fell right into the next
# one)? Then that gets a shove the way it fell, once, and it lies against it: till that has given way, or for good (LEAN_FOR). How it comes to lie there
# the host works out (meta "leans": _settle, held_up.gd, from_under.gd), a real one and a disguise alike.
func _held_by(tilt: float, delta: float) -> bool:
	_update_pivot()
	var up := Vector3(0.0, _height() * 0.5, 0.0)
	var stood := Transform3D(basis, pos + basis * up)
	var ways := [_tilt, tilt].map(func(a: float) -> Transform3D:
		var r := Basis(Vector3.UP.cross(_tip_dir).normalized(), a)
		return Transform3D(r * basis, _pivot + r * (stood.origin - _pivot)))
	var on := Beside.falls_on(self, stood, ways[0], ways[1])
	held = false
	if on.is_empty():
		_leant = 0.0
		return false
	var its: Transform3D = on[2]
	var high := minf(its.origin.y + PropLib.half_tall(on[1], its.basis) - _pivot.y, _height())
	var fast := maxf(high, 0.0) * _tilt_vel * cos(_tilt)   # (along the floor: lying down it only comes down on it)
	if fast > Beside.TILTS:
		_shove_other(on[0], _tip_dir * fast)
	_tilt_vel = minf(_tilt_vel, 0.5)
	var deep := Beside.into(type_name, ways[0], on) - Beside.LEANS
	if deep > 0.005:   # (that rocked or slid back at it meanwhile: it is pushed up again, not run into)
		_tilt = maxf(_tilt - minf(deep / maxf(high, 0.3), Beside.PUSHED_UP * delta), 0.05)
	held = true
	if not Beside.on_the_move(on[0]) or Beside.held(on[0]):   # (two that go over against each other hold each other up: neither waits for the other)
		_leant += delta
	return true


# (`flat`: all the way. Else it lies against something, and that is how it stays.)
func _finish_tipping(flat := true) -> void:
	# Bake the fall into the prop's resting pose: it now lies on its side.
	_update_pivot()
	var r := Basis(Vector3.UP.cross(_tip_dir).normalized(), PI / 2.0 if flat else _tilt)
	_leant = 0.0
	held = false
	if not flat:
		prop.set_meta("leans", true)
		vel.x = 0.0
		vel.z = 0.0
	pos = _pivot + r * (pos - _pivot)
	basis = r * basis
	ground_offset = pos.y - _pivot.y
	_tilt = 0.0
	_tilt_vel = 0.0
	_fell_over = true
	tipped = PropLib.TYPES.get(type_name, {}).get("lying", false) or basis.y.dot(Vector3.UP) < 0.7
	if flat and _lying_roller():
		_trundle(_tip_dir)
	_thump(0.8)
	var at := Vector3(pos.x, _pivot.y, pos.z)
	if tell.is_valid():
		tell.call(0.0, at - (pos + basis * Vector3(0.0, _height() * 0.5, 0.0)))
	elif main:
		_dust(main, at, type_name)
	elif by_hand and _as == null:   # (somebody's stand-in, on their own screen)
		dust(get_tree(), at, type_name)


# Rocking by `angle` (+: the way it was pushed), is it clear of the map's walls? (Dec 28: a picture shot off its nail is pushed at the wall right behind it.
# It had no room to go over that way, so it rocked instead, and leant up to half a meter into the wall on its way down. A real one and somebody who
# looks like it differed there, too: his body doesn't go into a wall.) What it stands on, or against a bank, is no wall.
func _rocks_clear(angle: float) -> bool:
	if absf(angle) < 0.002 or not prop.is_inside_tree():
		return true
	var xf := _rocked(angle)
	var q := _box_query(xf.basis, xf.origin + Vector3.UP * 0.015, 0.01, 0.0)
	var space := prop.get_world_3d().direct_space_state
	var skip: Array[RID] = [prop.get_rid()]
	for attempt in 6:
		q.exclude = skip
		var info := space.get_rest_info(q)
		if info.is_empty():
			return true
		if absf((info["normal"] as Vector3).y) < 0.5 and _map_piece(instance_from_id(info["collider_id"])):
			return false
		skip.append(info["rid"])
	return true


# On the bottom edge it leans toward.
func _rocked(angle: float) -> Transform3D:
	var lean := _wobble_dir if angle > 0.0 else -_wobble_dir
	var edge := _foot_middle() + lean * (_tip_reach if _tip_reach > 0.0 else _radius())
	var r := Basis(Vector3.UP.cross(lean).normalized(), absf(angle))
	return Transform3D(r, edge - r * edge) * Transform3D(basis, pos)


func _apply() -> void:
	var xf := Transform3D(basis, pos)
	if _tilt > 0.0:
		_update_pivot()
		var r := Basis(Vector3.UP.cross(_tip_dir).normalized(), _tilt)
		xf = Transform3D(r, _pivot - r * _pivot) * xf
	elif _wobble != 0.0:
		xf = _rocked(_wobble)
	prop.global_transform = xf
	if (_round() or _lying_roller()) and _visual:
		# Spin the look around its middle; the collision shape stays put.
		var c := Vector3(0.0, _height() / 2.0, 0.0)
		_visual.transform = Transform3D(_rolling, c - _rolling * c + basis.inverse() * Vector3.UP * _raised()) * (_visual.get_meta("built", Transform3D.IDENTITY) as Transform3D)


# Something round that has gone over trundles off.
func _trundle(way: Vector3) -> void:
	vel += way * TRUNDLE.x + Vector3.UP.cross(way) * TRUNDLE.y


# Something round that rolls down a slope stays on it, the ground going down under it by as much as it goes along. (It went down in hops, in the air three
# steps of four. What bounces has a way of its own: bounce.gd.)
func _keeps_to(floor_y: float, bottom: float, went: float) -> bool:
	return grounded and slopes and vel.y <= 0.0 and bottom - floor_y < went * 1.2 + 0.01 and not Bounce.bounces(type_name) and (_round() or _lying_roller())


# What a slope adds to the speed of something round on it, a second (Jan 1: a ball on a 30 degree bank crept to a stop as on a floor). The ground has to
# fall away on both sides of it: the flank of a cobble, or a curb beside it, is no slope.
func _downhill(under: Dictionary) -> Vector3:
	var at: Vector3 = under["position"]
	var r := maxf(_radius(), 0.15)
	var falls := Vector3.ZERO
	for i: int in [0, 2]:
		var way := Vector3.ZERO
		way[i] = r
		var sides := []
		for s: float in [-1.0, 1.0]:
			var from := at + way * s + Vector3.UP * (r * 1.2 + 0.1)
			var hit := _cast(from, from + Vector3.DOWN * (r * 2.4 + 0.2))
			sides.append((hit["position"].y - at.y) * s if not hit.is_empty() else 0.0)
		if sides[0] * sides[1] > 0.0:
			falls[i] = -signf(sides[0]) * minf(absf(sides[0]), absf(sides[1])) / r
	if _lying_roller():   # (across its length only)
		var along := Vector3(basis.y.x, 0.0, basis.y.z).normalized()
		falls -= along * falls.dot(along)
	var steep := falls.length()
	if steep < 0.01 or vel.dot(falls / steep) > ROLL_MOST:
		return Vector3.ZERO
	return falls / (1.0 + steep * steep) * GRAVITY * ROLL_DOWN


# How far the look of a ball is raised as it has rolled now, so that the lowest part of it is on the ground. (Jan 1: a pumpkin is wider than it is tall.
# Its middle stayed at one height, and it sank into the floor at every turn.) Halfway between an egg of its size, which knows nothing of stalks and twigs,
# and its baked shape, which has corners where it has none: measured against the looks of all of them, that is out by the least, 2 cm for a pumpkin.
func _raised() -> float:
	var half := PropLib.dims(type_name) * 0.5
	if not _round() or Bounce.bounces(type_name) or _rolling.is_equal_approx(Basis.IDENTITY) or half.y > half.x * 0.99 and half.y < half.x * 1.01:
		return 0.0
	var b := basis * _rolling
	var low := INF
	for p: Vector3 in Settle.kind(type_name)["points"]:
		low = minf(low, (b * (p - Vector3(0.0, half.y, 0.0))).y)
	return (((b.inverse() * Vector3.UP) * half).length() - low) * 0.5 - half.y


# Against something upright, facing us along `n`.
func bounce_off(n: Vector3) -> void:
	var flat := Vector3(vel.x, 0.0, vel.z)
	if flat.length() > 1.5:
		_thump(minf(flat.length() / 6.0, 1.0))
	flat = (flat - 2.0 * flat.dot(n) * n) * wall_bounce(type_name)
	vel.x = flat.x
	vel.z = flat.z


# How it looks now: the turn of the prop as drawn, and where its middle is (shoved.gd: a player disguised as it).
func shown() -> Transform3D:
	var xf := prop.global_transform
	var b := xf.basis
	var mid := xf * Vector3(0.0, _height() * 0.5, 0.0)
	if _round() or _lying_roller():
		b = b * _rolling
		mid.y += _raised()
	return Transform3D(b.orthonormalized(), mid)


# Its lowest point.
func foot() -> float:
	return pos.y - ground_offset if _path.is_empty() else prop.global_position.y - Settle.offset_of(type_name, prop.global_basis.orthonormalized())


func _settle(tell := true) -> void:
	set_physics_process(false)
	resting = true
	_wobble = 0.0
	_tilt = 0.0
	if _lying_roller() and not PropLib.TYPES[type_name]["shape"] == "box":   # (as far as it has rolled is how it lies: a demon who looks like it is turned so as a whole)
		basis = (basis * _rolling).orthonormalized()
		_rolling = Basis.IDENTITY
	_apply()
	var ends_in := _life > 0.0 and _as == null and Beside.in_one(self)   # (after a fall the host worked out as well: another may have come to lie there meanwhile)
	if ends_in:
		prop.set_meta("leans", "in")   # (it came to rest in something loose: out of there it has to go, main._settle_props)
	if by_hand:
		return
	# (on a belt or in a cabin it rides on from here. Then everybody is told, after a fall they could work out for themselves as well:
	# where it is hangs on when it came down)
	var rides := Rides.came_to_rest(prop.get_tree(), prop, prop.global_transform, rode_at)
	if not rides:
		prop.set_meta("moved_to", prop.global_position)
		prop.set_meta("moved_basis", prop.global_transform.basis)
	prop.set_meta("ground_offset", ground_offset)
	if main and main.get("held_up") != null and not rides:
		prop.set_meta("rests", prop.global_position if tell else null)   # (as far as this is concerned it stays there: held_up.gd)
		main.held_up.rests(prop)
	if main and main.is_authority() and (tell or rides) and not disguise:
		main.prop_rested(index, prop.global_transform, ground_offset, rode_at if rides else -1.0)
		if prop.has_meta("leans") and not rides and main.has_method("_settle_props"):
			if index < main.PLACED_PROPS.size() and not main.HeldUp.is_in(prop):
				main._settle_props(prop.global_position)   # (knocked off what it leant on: down it goes)
			else:
				main._settle_props(Vector3.INF, [index])
	elif ends_in and not rides and not disguise and index >= 0 and main and main.is_authority() and main.get("held_up") != null and main.held_up._once_more(prop.get_instance_id()):
		main._settle_props(Vector3.INF, [index])
	# Leave the node (and its sound) for a moment, then tidy up, unless it got
	# shoved again in the meantime.
	get_tree().create_timer(1.0).timeout.connect(func():
		if is_instance_valid(self) and not is_physics_processing():
			queue_free())


# Down it comes, or into something: heard from where it is, wherever it goes on to. (Dec 26: this node has no place of its own, so every
# thud came from the middle of the map.)
# For how long after a thud no quieter one of the same thing is heard.
static func thud_lasts(t: String) -> float:
	return THUD_FOR * sqrt(PropLib.mass(t))


func _thump(loudness: float) -> void:
	if _as != null or _thud_for > 0.0 and loudness <= _thud_loud:
		return
	_thud_for = thud_lasts(type_name)
	_thud_loud = loudness
	if tell.is_valid():
		tell.call(loudness, Vector3.ZERO)
	else:
		if _voice == null:
			_voice = thud_voice()
			add_child(_voice)
		_voice.global_position = prop.global_transform * Vector3(0.0, _height() * 0.5, 0.0)
		thud(_voice, type_name, loudness)
		set_process(true)


func _process(_delta: float) -> void:
	if _voice == null or not _voice.playing or not is_instance_valid(prop):
		set_process(false)
	else:
		_voice.global_position = prop.global_transform * Vector3(0.0, _height() * 0.5, 0.0)


# (Its prop isn't wanted any more, a stand-in: shoved.gd. It goes when its thud has died away, as a real one's does.)
func done_with() -> void:
	if _voice != null and _voice.playing:
		_voice.finished.connect(prop.queue_free)
	else:
		prop.queue_free()


# The thud and the dust themselves, the same for whoever looks like a prop on somebody else's screen (knock_heard.gd).
static func thud_voice() -> AudioStreamPlayer3D:
	if _thud == null:
		_thud = Sfx.voice([[120, 70, 0.07, 1.0, 0.0]], 0.35, 0.6, 0.02, 0.0)
	var v := AudioStreamPlayer3D.new()
	v.stream = _thud
	v.bus = Sfx.BUS
	v.unit_size = 5.0
	v.max_distance = 45.0
	return v


static func thud(voice: AudioStreamPlayer3D, type: String, loudness: float) -> void:
	voice.volume_db = linear_to_db(clampf(loudness, 0.1, 1.0))
	voice.pitch_scale = randf_range(0.85, 1.15) / sqrt(PropLib.mass(type))
	voice.play()


static func dust(tree: SceneTree, at: Vector3, type: String) -> void:
	var game := tree.get_first_node_in_group("main_game")
	if game != null:
		_dust(game, at, type)


static func _dust(game: Node, at: Vector3, type: String) -> void:
	Effects.dust(game.fx_parent(), at, (PropLib.height(type) if PropLib.TYPES.has(type) else 1.0) * 0.5, 10)


# For knock_heard.gd, which goes over a stretch more than once: just as it is now, and back to that; so far aside (in so many s); has nothing touched it yet?
func as_it_is() -> Dictionary:
	var out := {}
	for p: Dictionary in get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not p["type"] in [TYPE_OBJECT, TYPE_CALLABLE]:
			out[p["name"]] = get(p["name"])
	return out


func be_as(was: Dictionary) -> void:
	for p: String in was:
		set(p, was[p])
	if _path.is_empty():
		_apply()
	else:
		prop.global_transform = Settle.pose_at(_path, _path_t)


# (`gains`: it may be the faster for it as well)
func set_aside(by: Vector3, secs: float, gains := false) -> void:
	if not _path.is_empty() or by == Vector3.ZERO:
		return
	pos += by
	var into := -vel.dot(by.normalized())
	if gains:
		vel += by / secs
	elif into > 0.0:   # (something was in their way: it cost them that much of their speed)
		vel += by.normalized() * minf(into, by.length() / secs)
	_apply()


func fresh() -> bool:
	return _life == 0.0 and vel == Vector3.ZERO


# Is there something right under it, but not under its middle? (`but`: whose stand-in it is)
func half_held(but: CollisionObject3D) -> bool:
	if foot() - _floor_below() < LEDGE:
		return false
	var q := _box_query(basis, pos + Vector3.DOWN * LEDGE, 0.01, 0.0)
	q.exclude = [prop.get_rid(), but.get_rid()]
	return not prop.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# Into a gate that swings (swing_gate.gd): as hard as would shove a prop, and it opens. (The host's for a real prop, and for
# one that is somebody's disguise theirs, who tells the host: so a gate can't tell the two apart. Whoever only watches them asks for nothing:
# knock_heard.gd.)
func push_gate(leaf: Node, speed: float) -> void:
	if gate.is_valid():
		if speed > CHAIN_SPEED:
			gate.call(leaf, pos)
	elif _as == null and not tell.is_valid() and speed > CHAIN_SPEED and (by_hand or main and main.is_authority()):
		leaf.get_parent().leaned(pos, by_hand, by_hand and prop.get_parent().get("possessed_type") == null)


# A player who is one (shoved.gd) has just been stopped by something of the map's, and not always where the prop would be:
# their body is round, or meets the gate's post first. Which gate would the prop itself have run into, going on as step()
# takes it: the ray first, then its box? (null: none, or no longer fast enough to push it)
const SHORT := 0.5   # m: no further on than this
func would_push() -> Node:
	var at := pos
	var flat := Vector3(vel.x, 0.0, vel.z)
	var way := flat.normalized()
	var speed := flat.length()
	var gone := 0.0
	var dt := 1.0 / Engine.physics_ticks_per_second
	var found: Node = null
	while speed > CHAIN_SPEED and gone < SHORT:
		var move := way * speed * dt
		var from := Vector3(pos.x, pos.y - ground_offset + minf(_height(), 0.6) * 0.5, pos.z)
		var hit := _cast(from, from + move + way * _radius())
		if hit.is_empty():
			hit = _sweep(move)
		if not hit.is_empty():
			if (hit["collider"] as Node).is_in_group(&"push_leaf"):
				found = hit["collider"]
			break
		pos += move
		gone += speed * dt
		speed = (speed - (ROLL_FRICTION if _round() or _lying_roller() else (LYING_FRICTION if tipped else FRICTION)) * dt) * (0.96 if _tilt_vel > 0.0 else 1.0)
	pos = at
	return found


# (`other`: a prop, or somebody disguised as one, who goes by the same push)
func _shove_other(other: Node3D, flat: Vector3) -> void:
	if _chained.has(other) or not (chain.is_valid() or (main and main.is_authority())):
		return
	_chained[other] = true
	var push := flat * PropLib.mass(type_name) * CHAIN_SHARE
	var i: int = other.get_meta("prop_index", -1)
	if chain.is_valid():
		chain.call(other, push)
		return
	var net = main.get("net")
	if net != null:
		net.late_like(index)   # (the others see this one that much later: net_game.gd, "is seen to touch it")
	if i >= 0:
		main.knock_prop(i, push)
	elif main._loose_form(other) != "":
		main._shove_disguise(other, push)
	if net != null:
		net.late_like(-1)


# A ray against the world: map pieces, other props and whoever is disguised as one (look_alikes.gd), never this prop
# itself nor anybody in their own body. (A disguise on the move is a little further on on some screens than on others: where
# the prop comes to rest is the host's to say, as ever.)
func _cast(from: Vector3, to: Vector3) -> Dictionary:
	var hit := _cast_solid(from, to)
	var who := LookAlikes.ray(prop, from, to if hit.is_empty() else hit["position"], _as)
	return hit if who.is_empty() else who


func _cast_solid(from: Vector3, to: Vector3) -> Dictionary:
	var space := prop.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to, SOLID)
	var skip: Array[RID] = [prop.get_rid()]
	if _as != null:
		skip.append(_as.get_rid())
	for attempt in 6:
		q.exclude = skip
		var hit := space.intersect_ray(q)
		if hit.is_empty() or _in_way(hit["collider"]):
			return hit
		skip.append(hit["rid"])
	return {}


# Its collision box turned like `b` with its origin at `at`, shrunk by `margin` all round and, if `lift` > 0, with
# that much cut off the bottom (the face nearest the floor), for a query against the map.
func _box_query(b: Basis, at: Vector3, margin: float, lift: float) -> PhysicsShapeQueryParameters3D:
	var size := PropLib.dims(type_name) if PropLib.TYPES.has(type_name) else Vector3.ONE * 0.5
	var c := at + b * Vector3(0.0, size.y * 0.5, 0.0)
	size -= Vector3.ONE * margin * 2.0
	if lift > 0.0:
		var up := 1
		for i: int in [0, 2]:
			if absf(b[i].normalized().y) > absf(b[up].normalized().y):
				up = i
		lift = minf(lift, size[up] - 0.02)
		size[up] -= lift
		c += Vector3.UP * lift * 0.5
	var box := BoxShape3D.new()
	box.size = size.max(Vector3.ONE * 0.02)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.transform = Transform3D(b.orthonormalized(), c)
	q.collision_mask = SOLID
	return q


# This prop and whatever the query's box is already well into (to leave out of a sweep from here). The box is
# shrunk by OVERLAP_IN first: shapes count as touching a few cm short of it, and a wall we're merely close to
# must still stop us.
const OVERLAP_IN := 0.06
func _overlaps(q: PhysicsShapeQueryParameters3D) -> Array[RID]:
	var out: Array[RID] = [prop.get_rid()]
	# (...and always whoever this is the stand-in of. Dec 27: a lance is so flat that the shrunk box missed them, _edge_holds came down on their own body
	# instead of the belt's rail, and they fell where the real one slid on out over it, 57 cm away)
	for who: Node in [prop.get_parent(), _as]:
		if who is CollisionObject3D:
			out.append(who.get_rid())
	q.exclude = out
	for c: Dictionary in prop.get_world_3d().direct_space_state.intersect_shape(q, 16):
		out.append(c["rid"])
	return out


# Something solid of the map's (a wall, a floor, a structure): not a prop, a player or the like.
static func _map_piece(c: Object) -> bool:
	return _solid(c) and not (c as Node).is_in_group("prop")


# Sliding `move`: the first wall its box (from the side ray's height up, a hair narrower) would run into, as _cast
# reports one ({} if none). Only the map's pieces count (props still go by the ray, as they always have); a piece it
# is already well into where it stands (set a little into a wall) is left to the ray, so it can slide off it; one it
# only grazes, sliding along it, doesn't stop it.
func _sweep(move: Vector3) -> Dictionary:
	var lift := minf(_height(), 0.6) * 0.5
	var q := _box_query(basis, pos, 0.01, lift)
	var space := prop.get_world_3d().direct_space_state
	var skip := _overlaps(_box_query(basis, pos, 0.01 + OVERLAP_IN, lift))
	var was_in := skip.duplicate()
	var way := move.normalized()
	q.motion = move
	for attempt in 6:
		q.exclude = skip
		var r := space.cast_motion(q)
		# (where the cast stops it, or else where the move ends: a box that starts within a hair of a wall slips
		# past the cast, so what it's in at the end counts too)
		var at := q.transform
		q.transform.origin += move * (1.0 if r.is_empty() else float(r[1]))
		var info := space.get_rest_info(q)
		q.transform = at
		if info.is_empty():
			break
		var c := instance_from_id(info["collider_id"])
		if _map_piece(c) and _in_way(c) and (info["normal"] as Vector3).dot(way) < -0.2:
			return {"normal": info["normal"], "collider": c, "rid": info["rid"]}
		skip.append(info["rid"])
	var stuck := not was_in.is_empty()
	var into := _gets_into(move, lift, was_in, OVERLAP_IN)
	if into.is_empty() and stuck:   # (the ones it lies in already: a little deeper is the end of it, or every shove takes it further)
		into = _gets_into(move, lift, _overlaps(_box_query(basis, pos, 0.01 + DEEPEST, lift)), DEEPEST)
	return into


func _on_the_level() -> bool:
	var under := _under()
	return not under.is_empty() and absf(pos.y - ground_offset - (under["position"] as Vector3).y) < 0.1 and (under["normal"] as Vector3).y > 0.9


# One that fell over lies up to TIP_SLACK deep in a wall, and from in there the engine tells any way out: shoved again, such a chair slid on into the
# wall as if it only grazed it. No move may take it `deep` into a wall it wasn't that deep in before. (Jan 1 2027)
const DEEPEST := 0.08
func _gets_into(move: Vector3, lift: float, was_in: Array[RID], deep: float) -> Dictionary:
	var q := _box_query(basis, pos + move, 0.01 + deep, lift)
	var space := prop.get_world_3d().direct_space_state
	for attempt in 3:
		q.exclude = was_in
		var info := space.get_rest_info(q)
		if info.is_empty():
			return {}
		var c := instance_from_id(info["collider_id"])
		var n: Vector3 = info["normal"]
		if n.y >= 0.5 and _map_piece(c):   # (only its top reaches this high, a glass partition's low base: looked at from lower down that is a wall, a slope is not)
			var low := _box_query(basis, pos + move, 0.01 + deep, lift * 0.5)
			low.exclude = was_in
			var again := space.get_rest_info(low)
			if again.get("rid") == info["rid"]:
				n = again["normal"]
		if absf(n.y) < 0.5 and _map_piece(c) and _in_way(c):
			n.y = 0.0
			n = n.normalized()
			return {"normal": n if n.dot(move) < 0.0 else -move.normalized(), "collider": c, "rid": info["rid"]}
		was_in.append(info["rid"])
	return {}


# Is there room to go over on `edge` ([way, reach], _edge_toward)? Its box part way down and lying flat must be
# clear of the map's pieces (a wall a hand's width away stops it; other props don't, as before). A few cm of
# slack (TIP_SLACK) all round: the end of a lamp landing on the edge of a block still goes over.
# (`ahead`: ...if it were that much further on; `angles`: how far over it is looked at.)
const TIP_SLACK := 0.06
const TIPS: Array[float] = [PI * 0.125, PI * 0.25, PI * 0.5]   # (the first: a beam right before its face, which it is under again by half way: Dec 26)
const LIES: Array[float] = [PI * 0.5]
func _tip_clear(edge: Array, ahead := Vector3.ZERO, angles := TIPS) -> bool:
	if not prop.is_inside_tree():
		return true
	var dir: Vector3 = edge[0]
	var pivot := _foot_middle() + dir * float(edge[1]) + ahead
	var axis := Vector3.UP.cross(dir).normalized()
	if axis.length() < 0.5:
		return true
	var space := prop.get_world_3d().direct_space_state
	var up := Vector3.UP * (TIP_SLACK + 0.01)   # (clear of the floor it falls onto)
	var skip := _overlaps(_box_query(basis, pos + up, TIP_SLACK + OVERLAP_IN, 0.0))
	for ang: float in angles:
		var r := Basis(axis, ang)
		var q := _box_query(r * basis, pivot + r * (pos + ahead - pivot) + up, TIP_SLACK, 0.0)
		q.exclude = skip
		for c: Dictionary in space.intersect_shape(q, 8):
			if _map_piece(c["collider"]):
				return false
	return true


# A basketball hoop's ring and board are no wall or floor for a ball: it goes by their true lines (hoop_play.gd).
func _in_way(c: Object) -> bool:
	return _solid(c) and not (HoopPlay.is_ball(type_name) and (c as Node).name == &"Head" and (c as Node).get_parent().is_in_group(HoopPlay.GROUP))


# The map and props count; players, bots, minions and cherubs don't (those who look like a prop: _cast).
static func _solid(c: Object) -> bool:
	return c is StaticBody3D and not c is AnimatableBody3D and not c.has_method("take_hit")


# Dec 26: it went by the floor under its middle alone, so one pushed out over an edge went straight down, into the side of the step
# it had stood on (a chair in the shrine's plate), where a player disguised as one slides off clear of it (tipping.gd). Now any part
# of its foot that is over something holds it up, and one held on one side only slides off the other way.
const LEDGE := 0.06          # m its middle must have under it for that (less: cobbles, the lip of a slab; as tipping.gd UNEVEN_MOST)
const RIM_OUT := 0.01        # m past the edge its middle may be, and it stays
const RIM_STAIR := 0.3       # m: a step of the map's no deeper than this holds it as a stair does (tipping.gd STAIR), unless there is flat floor to go down to
const RIM_HAIR := 0.4        # ...or it only just touches the step, with less than this share of half its foot: then a stair to go down to will do
const RIM_FROM := 0.6        # m/s it starts to slide off at (as a disguise does by itself: tipping.gd OFF_FROM, OFF_MORE...)
const RIM_MORE := 8.0        # m/s2
const RIM_MOST := 2.0        # m/s (...and slower than its OFF_MOST: this one slides on a little where it lands)
const RIM_LEFT := 0.4        # m/s of that it has left once it is clear (it doesn't go on over the next edge)
const RIM_ON := 0.012       # m above where its foot is: it still stands on that
const RIM_STUCK := 0.25      # s of getting nowhere, and it stays there

func _ledge() -> float:
	return LEDGE * 0.4 if _round() else LEDGE


# What holds its side up, from where its foot is (`from`) down to where it would be next (`to`), with the floor `under` its middle:
# [how high that is, which way it slides off it (ZERO: it is held on both sides)], [] if nothing does. (`ahead`: only what is of the
# map's and in front of it, going that way. `bank`: what is under its middle is too steep to stand on, and no stair.)
func _rim(from: float, to: float, under: float, ahead := Vector3.ZERO, bank := false) -> Array:
	var foot := _foot_points()
	_by_a_bank = false
	if foot.is_empty():
		return []
	var mid := _foot_middle()
	if not _anything_at(foot, mid, from + 0.05, to - 0.01):
		return []
	var held := []
	var top := -INF
	var stair := false
	for f: Array in foot:
		if ahead != Vector3.ZERO and (f[0] as Vector3).dot(ahead) <= 0.0:
			continue
		# (each: where from its middle, and how far above the lowest point of the thing its underside is there)
		var at := Vector3(mid.x, float(f[1]), mid.z) + (f[0] as Vector3)
		var hit := _cast(at + Vector3.UP * (from + 0.05), at + Vector3.UP * (to - 0.01))
		if ahead == Vector3.ZERO and not hit.is_empty() and _steep(hit):
			_by_a_bank = true
			continue
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.6 or ahead != Vector3.ZERO and not _map_piece(hit["collider"]):
			continue
		var n: Vector3 = hit["normal"]
		var off: Vector3 = f[0]
		if absf(hit["position"].y + (n.x * off.x + n.z * off.z) / n.y - under) < LEDGE:
			continue   # (a slope, which goes on down to under its middle: no edge)
		var h: float = hit["position"].y - float(f[1])
		if h <= from + RIM_ON:
			held.append([f[0], h])
			if h > top:
				top = h
				stair = _map_piece(hit["collider"])
	if held.is_empty() or top - under < _ledge():
		return []
	var best := Vector3.ZERO
	var most := -RIM_OUT
	for i in 16:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16.0)
		var last := -INF
		for e: Array in held:
			if e[1] > top - 0.03:
				last = maxf(last, (e[0] as Vector3).dot(way))
		if last < most:
			most = last
			best = way
	if best != Vector3.ZERO and stair and not bank and top - under <= RIM_STAIR and not _round():   # (a ball rests on no edge)
		var reach := 0.0
		for f: Array in foot:
			reach = maxf(reach, (f[0] as Vector3).dot(best))
		var hair := reach + most < reach * RIM_HAIR
		for along: float in [-0.8, 0.0, 0.8]:   # (its foot, once it is clear of the step)
			var at := Vector3(mid.x, under, mid.z) + best * (reach + most + reach * along)
			var hit := _cast(at + Vector3.UP * (top - under + 0.05), at + Vector3.DOWN * RIM_STAIR)
			if hit.is_empty() or absf(hit["position"].y - under) > (RIM_STAIR if hair else LEDGE):
				return [top, Vector3.ZERO]
	return [top, best]


# Is there anything at all where _rim is about to look, point by point? One look, as most of the time it is in the air with nothing near
# (24 rays a step for a box and 84 for a ball, for each thing a blast sends flying: Dec 26).
func _anything_at(foot: Array, mid: Vector3, high: float, low: float) -> bool:
	var box := AABB(Vector3(mid.x, low, mid.z), Vector3.ZERO)
	for f: Array in foot:
		var at := Vector3(mid.x, float(f[1]), mid.z) + (f[0] as Vector3)
		box = box.expand(at + Vector3.UP * high).expand(at + Vector3.UP * low)
	box = box.grow(0.02)
	for e: Array in LookAlikes.all(prop.get_tree()):
		if e[2].origin.distance_to(e[2].origin.clamp(box.position, box.end)) <= e[3]:
			return true
	var shape := BoxShape3D.new()
	shape.size = box.size
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform.origin = box.get_center()
	q.collision_mask = SOLID
	q.exclude = [prop.get_rid()]
	return not prop.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# Has its side, on the move, come into a low step of the map's (one low enough to go over: _sweep)? Up on it it goes, as a player
# disguised as one does (shoved.gd _over_a_curb). (It went on along the floor till its middle was there, its side in the step, and
# often stopped so: Dec 26.)
func _meets_a_curb() -> bool:
	if Vector2(vel.x, vel.z).length() < 0.05:
		return false
	var q := _box_query(basis, pos, 0.01, _ledge())
	q.exclude = [prop.get_rid()]
	for c: Dictionary in prop.get_world_3d().direct_space_state.intersect_shape(q, 8):
		if _map_piece(c["collider"]):
			return true
	return false


# How high the floor is that it stands on now.
func floor_here() -> float:
	var steep := _on_steep(_under(), foot(), foot() - 0.02)
	if not steep.is_empty():
		return steep["y"]
	var under := _floor_below()
	var rim := _rim(foot(), foot() - (_radius() if _round() or _lying_roller() else 0.02), under) if under < foot() - _ledge() else []
	return under if rim.is_empty() else float(rim[0])


# Points of its underside: [[from its middle, how far above its lowest point], ...]. ([]: it stands or lies askew, and goes by its middle)
func _foot_points() -> Array:
	var up := 1
	for i: int in [0, 2]:
		if absf(basis[i].y) > absf(basis[up].y):
			up = i
	if absf(basis[up].y) < 0.97 or not PropLib.TYPES.has(type_name):
		return []
	var out := []
	var r := _radius()
	if _round() or up == 1 and PropLib.TYPES[type_name].get("shape", "") == "cylinder":
		# (a ball touches the edge somewhere up its side: rings close enough together that it can't drop far between two)
		var rings := [0.2, 0.4, 0.55, 0.7, 0.8, 0.9, 0.97] if _round() else [0.5, 0.97]
		var ways := 12 if _round() else 8
		for n in rings.size():
			var at: float = r * float(rings[n])
			var raised := r - sqrt(r * r - at * at) if _round() else 0.0
			for i in ways:
				out.append([Vector3(at, 0.0, 0.0).rotated(Vector3.UP, TAU * (i + 0.5 * float(n % 2)) / ways), raised])
		return out
	var half := PropLib.dims(type_name) * 0.5 * 0.97
	var a := (up + 1) % 3
	var b := (up + 2) % 3
	for u: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		for v: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			if u == 0.0 and v == 0.0:
				continue
			var at := basis[a] * u * half[a] + basis[b] * v * half[b]
			var raised := 0.0
			if _lying_roller():   # (its own length is its y)
				var across := (u if a != 1 else v) * r * 0.95
				raised = r - sqrt(r * r - across * across)
			out.append([Vector3(at.x, 0.0, at.z), raised])
	return out


# Its foot goes from `from` down to `to`: does it come down on ground too steep to stay on? {} if not, else how high its foot is there, what way that
# ground faces; or "edge": its side is still up on what holds it. `under`: what is under its middle. `beside`:
# and if that isn't steep, its side may have met what is.
func _on_steep(under: Dictionary, from: float, to: float, beside := false) -> Dictionary:
	slides_on = null
	if not _slides and not beside and (under.is_empty() or not _steep(under)):
		return {}
	var mid := _foot_middle()
	var up := clampf(PropLib.half_tall(type_name, basis) * 2.0, 0.1, 0.65) if PropLib.TYPES.has(type_name) else 0.4   # (as far as it may be in it)
	var best := {}
	var top := -INF
	for f: Array in [[Vector3.ZERO, 0.0]] + _foot_points():
		var at := Vector3(mid.x, float(f[1]), mid.z) + (f[0] as Vector3)
		var hit := _cast(at + Vector3.UP * (from + up), at + Vector3.UP * (minf(to, from) - 0.01))
		if hit.is_empty() or hit["position"].y - float(f[1]) <= top or not _steep(hit) and hit["position"].y - float(f[1]) > from + LEDGE:
			continue   # (the last: something beside it that it is a little way into)
		top = hit["position"].y - float(f[1])
		best = hit
	if not under.is_empty() and _steep(under) and under["position"].y > top and under["position"].y >= minf(to, from) - 0.01:   # (lying down, the very end of it)
		top = under["position"].y
		best = under
	if best.is_empty():
		return {}
	if not _steep(best):
		return {"y": top, "edge": true} if not under.is_empty() and _steep(under) and top > under["position"].y else {}
	if not _slides and beside:
		if not goes_on_up(best["position"], best["normal"]):
			return {}   # (the edge of a curb: _rim)
		if _no_room_beside(best, under):
			return {}
	elif not _slides:   # (the flank of a cobble or a bolt under its middle is no bank)
		var bank := Plane(under["normal"], under["position"])
		var here: Vector3 = bank.intersects_ray(mid + Vector3.UP * 50.0, Vector3.DOWN)
		var rise := 0.0
		for f: Array in _foot_points():
			var at: Vector3 = bank.intersects_ray(mid + (f[0] as Vector3) + Vector3.UP * 50.0, Vector3.DOWN)
			rise = maxf(rise, at.y - float(f[1]) - here.y)
		if top - here.y < rise * 0.5:
			return {}
	_slides = true
	slides_on = best["collider"]
	return {"y": top, "normal": best["normal"]}


# A ledge under its middle that holds it, and right behind that something steep (`bank`) that its side comes down on. Is the ledge too narrow for all of it to
# lie there clear of that? Then it comes down there all the same, a little into what is behind it, as beside a wall. (Dec 27: it slid off the slant behind a
# cornice, and that sent it over the edge.)
const LEDGE_ROOM := 0.2          # m beyond its middle that takes at least, slim as it may be: it comes off the slant with some speed
func _no_room_beside(bank: Dictionary, under: Dictionary) -> bool:
	if under.is_empty() or _steep(under):
		return false
	var n: Vector3 = bank["normal"]
	var way := Vector3(n.x, 0.0, n.z).normalized()
	var into: float = (bank["position"].y - under["position"].y) * n.y / sqrt(1.0 - n.y * n.y)   # (so far from the foot of that)
	var reach := 0.0
	for f: Array in _foot_points():
		reach = maxf(reach, (f[0] as Vector3).dot(way))
	if into < 0.0 or into > reach:
		return false   # (that ends higher up: no ledge of its own)
	var mid := _foot_middle()
	var out := Vector3(mid.x, under["position"].y, mid.z) + way * (into + maxf(reach, LEDGE_ROOM))
	var hit := _cast(out + Vector3.UP * 0.1, out + Vector3.DOWN * (_ledge() + 0.01))
	return hit.is_empty() or _steep(hit)


# Is that part of a bank, and not only a curb's edge?
func goes_on_up(at: Vector3, n: Vector3) -> bool:
	if n.y >= TOO_STEEP or n.y < 0.1:
		return false
	var on := at + Vector3.UP.cross(n).cross(n) * (-CURB_MOST / (1.0 - n.y * n.y))
	var hit := _cast(on + Vector3.UP * 0.1, on + Vector3.DOWN * 0.1)
	return not hit.is_empty() and _steep(hit)


static func _steep(hit: Dictionary) -> bool:
	return (hit["normal"] as Vector3).y < TOO_STEEP and _map_piece(hit["collider"])


# ...and down it goes there, which faces `n`. true: it can't get any further.
func _down_it_goes(n: Vector3, delta: float) -> bool:
	if not _braced:
		var into := -vel.dot(n)
		if into > 3.0 or into > Bounce.LEAST and Bounce.bounces(type_name):
			_thump(minf(into / 10.0, 1.0))
			vel += n * into * (1.0 + (float(Bounce.of(type_name)["keeps"]) if Bounce.bounces(type_name) else STEEP_HOP))
		elif into > 0.0:
			vel += n * into
		_slid_for += delta
		if pos.distance_to(_slid_to) > 0.03:
			_slid_to = pos
			_slid_for = 0.0
		_braced = _slid_for > RIM_STUCK
	if _braced:
		vel = Vector3.ZERO
	return _braced


# Off the edge it goes, `way` (ZERO: it stands all right).
func _slide_off(way: Vector3, delta: float) -> void:
	if way == Vector3.ZERO or _braced or _tilt_vel > 0.0:
		if _off > 0.0 and not _round():
			vel -= _off_way * maxf(minf(vel.dot(_off_way), _off) - RIM_LEFT, 0.0)
		_off = 0.0
		_nowhere = 0.0
		return
	if _off > 0.0:
		_nowhere = _nowhere + delta if (pos - _off_at).dot(way) < _off * delta * 0.25 else maxf(_nowhere - delta, 0.0)
	_off_at = pos
	_off_way = way
	if _nowhere > RIM_STUCK:
		_braced = true
		vel.x = 0.0
		vel.z = 0.0
		return
	var going := vel.dot(way)
	if going < -0.05:   # (shoved the other way, back onto it: that wears off first)
		_off = 0.0
		_nowhere = 0.0
		return
	_off = minf(maxf(_off, RIM_FROM) + RIM_MORE * delta, RIM_MOST)
	vel += way * maxf(_off - going, 0.0)


func _floor_below() -> float:
	var hit := _under()
	return hit["position"].y if not hit.is_empty() else -50.0


func _under() -> Dictionary:
	var top := Vector3(pos.x, pos.y - ground_offset + 0.4, pos.z)
	if _edges:   # (lying down its foot is at one end)
		var mid := pos + basis * Vector3(0.0, _height() * 0.5, 0.0)
		top.x = mid.x
		top.z = mid.z
	var hit := _cast(top, top + Vector3.DOWN * 30.0)
	if not hit.is_empty() and hit["position"].y > pos.y - ground_offset + Beside.OVER_US and Beside.goes_over(hit["collider"]):
		top.y = hit["position"].y - 0.01   # (that comes down on this one: nothing to climb onto. From inside it the ray doesn't meet it)
		return _cast(top, top + Vector3.DOWN * 30.0)
	return hit


# How and where would a prop of that kind come to lie, that stands like `at` (its middle) and gets that shove? Worked out here and now, on a
# stand-in, for the host to look before it shoves (main.gd _push_off). `who` gets it: not in its own way. [its middle, what it lies on, is that somebody's look].
const TRY_FOR := 200            # steps
static func tried(world: Node, who: CollisionObject3D, type: String, at: Transform3D, push: Vector3) -> Array:
	var body := StaticBody3D.new()
	body.collision_layer = 0
	body.set_meta("prop_type", type)
	body.add_child(Node3D.new())
	world.add_child(body)
	body.global_transform = Transform3D(at.basis, at * Vector3(0.0, -PropLib.height(type) * 0.5, 0.0))
	var k: Node = load("res://scripts/knock.gd").new()
	k.by_hand = true
	k.prop = body
	k._as = who
	k.rode_at = Rides.host_now()
	body.add_child(k)
	k.hit(push)
	for i in TRY_FOR:
		k._ahead += 1.0 / 60.0
		k.step(1.0 / 60.0)
		if k.resting:
			break
	var on: Dictionary = k._under()
	var out := [k.shown(), on.get("collider"), on.has("looks")]
	body.free()
	return out


func _near_a_ride() -> bool:
	var mid := pos + basis * Vector3(0.0, _height() * 0.5, 0.0)
	return _rides.any(func(r: Array) -> bool: return r[0].in_reach(r[1] * mid, EDGE_NEAR))


# Falling by `by` in this step, past an edge: does a side of it still lie on that? Then it goes on out. (Till the last cm of it is clear:
# a shoved player's own box is slimmer, player.gd SLIMMER, and they would come down sooner; so they go by this, held up or not.)
func _edge_holds(by: float, delta: float) -> bool:
	if _round() or _edge_for > PropLib.dims(type_name).length() * 0.5 / EDGE_SPEED + EDGE_TIME:
		return false
	var space := prop.get_world_3d().direct_space_state
	# (from a little higher up: over a rounded edge it has come down a few cm into it by now)
	var from := clampf(PropLib.half_tall(type_name, basis) * 2.0 - OVERLAP_IN * 2.0 - 0.04, 0.0, EDGE_DROP)
	var q := _box_query(basis, pos, 0.01, from)
	q.exclude = _overlaps(_box_query(basis, pos, 0.01 + OVERLAP_IN, from))
	q.motion = Vector3.DOWN * (from + 0.01 + by)
	var r := space.cast_motion(q)
	if r.is_empty() or r[1] >= 1.0:
		return false
	q.transform.origin += q.motion * r[1]
	var info := space.get_rest_info(q)
	if info.is_empty() or not _map_piece(instance_from_id(info["collider_id"])) or (info["normal"] as Vector3).y < 0.7:
		return false
	_edge_for += delta
	var flat := Vector3(vel.x, 0.0, vel.z)
	if flat.length() < EDGE_SPEED:
		var way := flat
		if flat.length() < 0.2:   # (it has stopped: away from what holds it, square to its side or along its length)
			way = pos + basis * Vector3(0.0, _height() * 0.5, 0.0) - (info["point"] as Vector3)
			way.y = 0.0
			way = _edge_toward(way)[0] if not tipped else Vector3(basis.y.x, 0.0, basis.y.z) * signf(basis.y.dot(way))
		way = way.normalized() * (EDGE_SPEED - flat.length()) * delta
		if _sweep(way).is_empty():
			pos += way
	return true


# ---------------------------------------------------------------- balls (Dec 21: the beach ball; Dec 29: all of them, each in its own way: bounce.gd)
# A shove pops it up off the floor (a light one goes off a little to one side of the push, too); it bounces on, lower each time, and then rolls. No
# random numbers: the turn comes from the shove itself and which prop it is, so every screen works out the same.

# It has come down on the floor, `down` m below where it was at the start of this step, when it went at `was`. true: there it stays.
func _bounces(was: float, down: float, on: Dictionary) -> bool:
	# (rolling down a slope it keeps to that: only what it comes down harder than that counts)
	var along := Bounce.along(vel, on["normal"]) if slopes and not on.is_empty() else 0.0
	var hits := Bounce.lands(type_name, was, down)
	var up := Bounce.up_again(type_name, hits + along)
	if up <= 0.0 or _life > MAX_TIME:
		vel.y = along
		return true
	_thump(minf(hits / 10.0, 1.0))
	var grip: float = Bounce.of(type_name)["grip"]
	vel = Vector3(vel.x * grip, along + up, vel.z * grip)
	return false


# On its way up it doesn't get through what is over it (Dec 29: under a table, a shelf, a low ceiling). How far it gets in this step.
func _under_a_ceiling(goes: float) -> float:
	if goes <= 0.0:
		return goes
	var top := pos.y - ground_offset + _height()
	var from := Vector3(pos.x, top - 0.05, pos.z)
	var hit := _cast(from, from + Vector3.UP * (goes + 0.05))
	if hit.is_empty() or (hit["position"] as Vector3).y < from.y + 0.001:
		return goes
	if vel.y > 1.5:
		_thump(minf(vel.y / 10.0, 1.0))
	vel.y = -vel.y * wall_bounce(type_name)
	return maxf((hit["position"] as Vector3).y - top - 0.002, 0.0)


# The share of its speed that it comes off a wall with.
static func wall_bounce(t: String) -> float:
	return float(Bounce.of(t)["wall"]) if Bounce.bounces(t) else WALL_BOUNCE


static func wild(t: String, dv: Vector3, salt: int) -> Vector3:
	var flat := Vector3(dv.x, 0.0, dv.z)
	if flat.length() < 0.05 or not Bounce.bounces(t):
		return dv
	var k := Bounce.of(t)
	if k["spread"] == 0.0:   # (one that can be aimed: into a hoop, say)
		flat = flat.limit_length(k["top"])
		return flat + Vector3.UP * maxf(dv.y, flat.length() * float(k["lift"]))
	var h := fposmod(dv.x * 3.731 + dv.z * 7.113 + dv.y * 1.37 + salt * 0.618, 1.0)
	flat = flat.rotated(Vector3.UP, (h * 2.0 - 1.0) * float(k["spread"])).limit_length(k["top"])
	return flat + Vector3.UP * (maxf(dv.y, 0.0) + flat.length() * float(k["lift"]) * (0.7 + 0.6 * fposmod(h * 7.0, 1.0)))


# Never out past the map's wall (its walls stand tall, but a ball bounced high comes down beyond nothing else).
func _keep_inside() -> void:
	var half = main.get("MAP_HALF") if main else null
	if half == null:
		return
	var edge = main.get("EDGE")
	if edge != null and edge.shaped():   # (map_edge.gd: a map that isn't square)
		var off := _radius() + 0.05
		if not edge.within(pos.x, pos.z, off):
			var way: Vector2 = edge.inward(pos.x, pos.z)
			var to: Vector2 = edge.pull_in(Vector2(pos.x, pos.z), off)
			pos.x = to.x
			pos.z = to.y
			var into := vel.x * way.x + vel.z * way.y
			if into < 0.0:
				vel.x -= way.x * into * (1.0 + wall_bounce(type_name))
				vel.z -= way.y * into * (1.0 + wall_bounce(type_name))
		return
	var lim := float(half) - _radius() - 0.05
	for a: int in [0, 2]:
		if absf(pos[a]) > lim:
			pos[a] = signf(pos[a]) * lim
			if signf(vel[a]) == signf(pos[a]):
				vel[a] = -vel[a] * wall_bounce(type_name)
