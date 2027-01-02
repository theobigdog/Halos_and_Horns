# What somebody who looks like a prop lies on goes from under them: knocked away, or it was somebody else who looks like one and moves off.
# A real prop stays where it is till that is clear of it, and then comes straight down, or tips off what still has an edge of it
# (held_up.gd). So do they, by themselves, on their own screen: a player (player.gd _lie_over) and a decoy (minion.gd) by this one measure.
# (Dec 26: a knocked prop alone counted, so who lay on somebody walking off was carried up and tipped over on his side.)
extends RefCounted

const PropLib = preload("res://scripts/prop_library.gd")
const LookAlikes = preload("res://scripts/look_alikes.gd")
static var DoorLeaf: GDScript:
	get:
		if DoorLeaf == null:
			DoorLeaf = load("res://scripts/door_leaf.gd")
		return DoorLeaf
const HeldUp = preload("res://scripts/held_up.gd")

const STIRS := 0.002         # m, or STIRS_TURN radians: it has moved, so from now on it doesn't push us (first guesses)
const STIRS_TURN := 0.004

enum {WAITS, DROPS, TIPS, HOLDS}

var asked := false           # held_up.gd's solver is at it: which way do we tip off?
var stays := false           # with nothing under our middle, as the real one does there: till what we lie on goes
var _lies := {}              # instance id -> [type, where its middle was]: who we lie on that looks like a prop
var _goes := {}              # instance id -> [what is on its way out from under us, s since it last moved]
var _bare := 0.0             # s with nothing under our middle
var _often := []             # when we last went on from where we had come to rest (physics steps)


func held() -> bool:
	return not _goes.is_empty()


func forget() -> void:
	asked = false
	stays = false
	_lies.clear()
	_goes.clear()
	_bare = 0.0


# A loose prop under us is being knocked away (knock.gd says so, every step of it).
func goes(it: Node3D) -> void:
	_goes[it.get_instance_id()] = [it, 0.0]


# We have come to rest after a shove (`knocked`), or a fall that was worked out for us. A real prop with nothing under its middle is looked at once more then
# (held_up.gd rests, _let_down): knocked onto an edge of the map's it stays (WAITS), off the corner of anything else it tips. (Dec 27: a crate that
# had tipped over onto another, its middle past it, went on down a moment later; a demon who looked like it stayed up there, balanced.)
func comes_to_rest(body: Node3D, type: String, mid: Transform3D, knocked: bool, held_up: Node) -> int:
	forget()
	if body.has_meta("leans") and not DoorLeaf.unseen(body):   # (knocked off what it leant on: knock.gd _settle)
		var at_once := Engine.get_physics_frames()
		if knocked or HeldUp.is_in(body) and _often.filter(func(at: int) -> bool: return at_once - at < HeldUp.AGAIN_IN * Engine.physics_ticks_per_second).size() < HeldUp.AGAIN:
			if not knocked:
				_often.append(at_once)
			asked = true
			return TIPS
	if DoorLeaf.unseen(body) or held_up._under(body, type, mid) != HeldUp.NOTHING:
		return HOLDS
	var now := Engine.get_physics_frames()
	_often = _often.filter(func(at: int) -> bool: return now - at < HeldUp.AGAIN_IN * Engine.physics_ticks_per_second)
	if knocked and held_up._edge_on(body, type, mid, true) or _often.size() >= HeldUp.AGAIN:
		return WAITS
	_often.append(now)
	asked = held_up._edge_on(body, type, mid)
	return TIPS if asked else DROPS


# Before each step of ours: which of those we lie on have moved since the last one?
func look(body: Node3D, type: String, mid: Transform3D, delta: float) -> Array:
	var them := {}
	var stirred := []
	for g: Array in _goes.values():
		g[1] += delta
	for e: Array in LookAlikes.all(body.get_tree()):
		if not is_instance_valid(e[0]) or e[0] == body or e[0].is_ancestor_of(body):
			continue
		var id: int = e[0].get_instance_id()
		var was: Array = _lies.get(id, [])
		if not was.is_empty():
			var at: Transform3D = was[1]
			if was[0] != e[1] or at.origin.distance_to(e[2].origin) > STIRS or at.basis.get_rotation_quaternion().angle_to((e[2] as Transform3D).basis.get_rotation_quaternion()) > STIRS_TURN:
				_goes[id] = [e[0], 0.0]
				stirred.append(e[0])
				was = [e[1], e[2]]
		if _goes.has(id) or _lower(type, mid, e) and LookAlikes.under(type, mid, e):
			them[id] = was if not was.is_empty() else [e[1], e[2]]
	# (invisible, or not a prop any more: a real one comes down then, whoever's body still stands there on this screen. held_up.gd _look_at_them)
	for id: int in _lies:
		var it := instance_from_id(id) as Node3D
		if not them.has(id) and it != null and it.is_inside_tree() and LookAlikes.of(it).is_empty():
			_goes[id] = [it, 0.0]
			stirred.append(it)
	_lies = them
	return stirred


static func _lower(type: String, mid: Transform3D, e: Array) -> bool:
	return (e[2] as Transform3D).origin.y - PropLib.half_tall(e[1], (e[2] as Transform3D).basis) < mid.origin.y - PropLib.half_tall(type, mid.basis) - 0.02


# And now? `under`: held_up.gd, what is under our middle.
func then(body: CharacterBody3D, type: String, mid: Transform3D, under: Callable, delta: float) -> int:
	var there := false
	var going := false
	for id: int in _goes.keys():
		var it = _goes[id][0]
		var its := looks_like(it) if is_instance_valid(it) and it.is_inside_tree() else ""
		if its == "" or DoorLeaf.unseen(it):
			_goes.erase(id)
		elif LookAlikes.under(type, mid, [it, its, middle(it, its)]):
			there = true
			var k: Node = it.get_node_or_null("Knock")
			going = going or (k.is_physics_processing() if k != null else _goes[id][1] < HeldUp.STILL)
	if going:
		_bare = 0.0 if under.call(body, type, mid) != HeldUp.NOTHING else _bare + delta
		if _bare < HeldUp.WAIT:
			return WAITS
	return TIPS if there or body.test_move(body.global_transform, Vector3.DOWN * LookAlikes.ON) else DROPS


# Who of them is still on the move.
func going() -> Array:
	return _goes.values().filter(func(g: Array) -> bool: return is_instance_valid(g[0]) and g[1] < HeldUp.STILL).map(func(g: Array) -> Node: return g[0])


# Everything that was on its way: whoever holds us was let go of so that they wouldn't push us.
func all_of_them() -> Array:
	return _goes.values().map(func(g: Array) -> Variant: return g[0]).filter(func(n) -> bool: return is_instance_valid(n))


static func looks_like(thing: Node) -> String:
	var t: String = str(thing.get_meta("prop_type")) if thing.has_meta("prop_type") else DoorLeaf.form_of(thing)
	return t if PropLib.TYPES.has(t) else ""


static func middle(n: Node3D, type: String) -> Transform3D:
	return n.solid_shape()[1] if n.has_method("solid_shape") else LookAlikes.middle(n, type)
