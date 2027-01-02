# What lies on a prop, or on somebody disguised as one, when that goes (Dec 26). A crate used to be left hanging in the air
# where the barrel under it had been knocked away; and one lying on a demon has to come down when they walk off, just as it
# does when the real barrel goes, no sooner and no later. So both are looked after here by one measure.
#
# Host / practice only. Ten times a second: whoever looks like a prop and has moved, and every prop somebody has knocked
# (knock.gd says so), "goes": whatever lay on it is watched till that is clear of it, or lies still again. Then, with nothing
# under it at all, down it comes, straight (knock.gd, let go rather than shoved: so does a practice bot, and a player hiding on
# top of it, or a decoy, does the same by themselves: from_under.gd). Where something still has an edge of it, or it only leant on what
# went, main._settle_props works out how it falls, and every screen plays that.
#
# Not on a belt, nor in a cabin of the big wheel: what rides there on other goods, or on somebody who looks like some, is looked after by the
# ride (rides.gd left_in_the_air, main._check_belts) till it has come off them. And who only rides hasn't moved.
extends Node

const PropLib = preload("res://scripts/prop_library.gd")
const LookAlikes = preload("res://scripts/look_alikes.gd")
static var DoorLeaf: GDScript:
	get:
		if DoorLeaf == null:
			DoorLeaf = load("res://scripts/door_leaf.gd")
		return DoorLeaf
static var Rides: GDScript:
	get:
		if Rides == null:
			Rides = load("res://scripts/rides.gd")
		return Rides

# All first guesses.
const EVERY := 6             # physics steps between looks
const MOVED := 0.02          # m, or MOVED_TURN radians: somebody has moved
const MOVED_TURN := 0.04
const ON := LookAlikes.ON    # m above it: whatever is met there lies on it
const SLIM := 0.02           # m: what only touches its side doesn't
const RIDES := 0.08          # m from where the belt has them by now: so much for the pictures between, who rides has moved
const STILL := 0.25          # s without moving: it lies still
const WAIT := 3.0            # s at most that a prop waits for what is going out from under it (one that rocks and stays takes 1.6)
const TAKEN := 1.5           # s at most till whoever took a prop over is seen lying there as it, and still...
const THERE := 0.5           # ...or has been this near (m) and is further off again: they moved off at once
const FALLS := 6.0           # s at most that something falls: what it fell onto may have gone meanwhile
const AGAIN := 4             # a prop is let down no more often than this...
const AGAIN_IN := 8.0        # ...in so many s (none should creep on for ever)

var main: Node
var _tick := 0
var _time := 0.0
var _watch := {}             # instance id -> [when something under it last went, since when it has had nothing under its middle (-1), who]
var _who := {}               # instance id -> [who, type, where its middle was, when it last moved, that moment of the rides' clock]
var _taken := []             # [[type, where its middle was, who took it, till when, how near they have been], ...]
var _gone := []              # [[where the middle of something was that went, when], ...]: the last FALLS s
var _often := {}             # instance id -> [how often it was let down, since when]


func _physics_process(delta: float) -> void:
	_time += delta
	_tick += 1
	if _tick % EVERY != 0:
		return
	if not _on():
		for all in [_watch, _who, _taken, _gone, _often]:
			all.clear()
		return
	_gone = _gone.filter(func(g: Array) -> bool: return _time - float(g[1]) < FALLS)
	_look_at_them()
	if not _watch.is_empty():
		_let_down()


func _on() -> bool:
	return main != null and main.round_root != null and main.is_authority() and main.state in [main.State.HIDING, main.State.HUNTING]


# A real prop is about to go from where it lies: knocked away, or falling as what held it up has gone.
func goes(prop: Node3D) -> void:
	if _on() and _type(prop) != "":
		_left(_type(prop), _middle(prop), prop)


# A prop (or a practice bot) has come to rest: what it fell onto, or leans on, may have gone meanwhile.
func rests(prop: Node3D) -> void:
	if not _on() or _type(prop) == "":
		return
	if prop.has_meta("leans") and not prop.has_meta("prop_index") and (prop.has_meta("rests") or is_in(prop) and _once_more(prop.get_instance_id())):
		_bot_tips(prop)   # (a practice bot, knocked off what it leant on: knock.gd _settle has the host see to a real one)
	var at := prop.global_position
	if not prop.has_meta("leans") or _gone.any(func(g: Array) -> bool: return at.distance_to(g[0]) < 3.0):
		_watch[prop.get_instance_id()] = [_time, -1.0, prop]


# Did it come to rest in something loose, and not only against it (knock.gd _settle)? Then it is moved out of there, as Creative's Drop does.
static func is_in(n: Node) -> bool:
	return str(n.get_meta("leans", "")) == "in"


# `user` takes this prop over: till they are seen as it, it still holds up what is on it.
func taken(prop: Node3D, user: Node3D) -> void:
	if not Rides.rides_now(main.get_tree(), prop, 0.0).is_empty():
		Rides.lent(main.get_tree(), prop, user, TAKEN)
		return
	var type := str(prop.get_meta("prop_type", ""))   # (a fixed one as well)
	if PropLib.TYPES.has(type):
		_taken.append([type, LookAlikes.middle(prop, type), user, _time + TAKEN, INF])


# Who holds things up as a prop does just now: [key, type, where that prop would be]. (Not on the move: nor does a real one.)
func standing() -> Array:
	var out := []
	for e: Array in LookAlikes.all(get_tree()):
		if is_instance_valid(e[0]) and not _moving(e[0].get_instance_id()):
			out.append(["who %d" % e[0].get_instance_id(), e[1], LookAlikes.stands(e)])
	for i in _taken.size():
		out.append(["taken %d" % i, _taken[i][0], LookAlikes.stands([null, _taken[i][0], _taken[i][1]])])
	return out


func _moving(id: int) -> bool:
	return _who.has(id) and _time - float(_who[id][3]) < STILL


# What it is: a loose prop's type, or a practice bot's, which knock.gd moves as well ("": neither).
static func _type(n: Node) -> String:
	var t := ""
	if n.is_in_group("prop"):
		t = str(n.get_meta("prop_type", ""))
	elif n.has_method("lie_still"):
		t = DoorLeaf.form_of(n)
	return t if PropLib.TYPES.has(t) and not PropLib.is_fixed(t) else ""


static func _middle(n: Node3D) -> Transform3D:
	return LookAlikes.middle(n, _type(n))


# Where would a belt or a cabin have who looked like that thing by now, if they did nothing? [their middle, how far off that is still nothing]
func _taken_along(type: String, mid: Transform3D, from: float, t: float) -> Array:
	var up := Vector3(0.0, PropLib.height(type) * 0.5, 0.0)
	var box: Array = Rides.box_of(type)
	var foot := Transform3D(mid.basis, mid * -up)
	var got: Dictionary = Rides.brought(main.get_tree(), foot, box[0], box[1], from, t)
	if got.is_empty():
		return [mid, MOVED]
	return [Transform3D(Basis(Vector3.UP, got["turn"]) * mid.basis, Vector3(got["to"]) + Basis(Vector3.UP, got["turn"]) * (mid.origin - foot.origin)), RIDES]


func _look_at_them() -> void:
	var here := {}
	var paths: bool = not Rides.with_paths(main.get_tree()).is_empty()
	var clock: float = Rides.host_now()
	for e: Array in LookAlikes.all(get_tree()):
		if not is_instance_valid(e[0]):
			continue
		var id: int = e[0].get_instance_id()
		here[id] = true
		var was: Array = _who.get(id, [])
		if was.is_empty() or was[1] != e[1]:
			if not was.is_empty():
				_left(was[1], was[2], e[0])
			_who[id] = [e[0], e[1], e[2], -INF, clock]
			continue
		var by_now := _taken_along(was[1], was[2], was[4], clock) if paths else [was[2], MOVED]
		var turned: float = (by_now[0] as Transform3D).basis.get_rotation_quaternion().angle_to((e[2] as Transform3D).basis.get_rotation_quaternion())
		if (by_now[0] as Transform3D).origin.distance_to(e[2].origin) > by_now[1] or turned > MOVED_TURN * by_now[1] / MOVED:
			_left(was[1], by_now[0], e[0])
			_who[id] = [e[0], e[1], e[2], _time, clock]
	for id: int in _who.keys():
		if not here.has(id):   # (caught, somebody else now, or invisible)
			_left(_who[id][1], _who[id][2], null)
			_who.erase(id)
	for t: Array in _taken.duplicate():
		# (Online they come gliding a moment later, and while they are on the move the solver doesn't count them: till they lie still
		# it is the prop itself that holds up what is on it. Dec 26: the crate on a barrel fell through whoever had taken that over.)
		var now: Array = LookAlikes.of(t[2]) if is_instance_valid(t[2]) else []
		var off: float = now[2].origin.distance_to(t[1].origin) if not now.is_empty() and now[1] == t[0] else INF
		var there: bool = off < MOVED * 2.0 and not _moving(t[2].get_instance_id())
		var gone: bool = float(t[4]) < THERE and off > float(t[4]) + MOVED * 2.0
		t[4] = minf(t[4], off)
		if there or gone or _time > float(t[3]):
			_taken.erase(t)
			_left(t[0], t[1], null)


# Whatever lay on (or leant on) a prop of this type there, and whatever lies on that, is watched from now on.
func _left(type: String, mid: Transform3D, by: Node) -> void:
	_gone.append([mid.origin, _time])
	var from := [[type, mid]]
	var skip := {}
	if by != null:
		skip[by] = true
	while not from.is_empty():
		var e: Array = from.pop_back()
		var low: float = (e[1] as Transform3D).origin.y - PropLib.half_tall(e[0], (e[1] as Transform3D).basis)
		for close: bool in [true, false]:
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = _shape(e[0], -SLIM if close else SLIM)
			q.transform = (e[1] as Transform3D).translated(Vector3.UP * (ON if close else 0.0))
			q.collision_mask = 1
			for hit in main.round_root.get_world_3d().direct_space_state.intersect_shape(q, 24):
				var on: Node = hit["collider"]
				var its := "" if skip.has(on) else _type(on)
				if its == "" or not (close or on.has_meta("leans")):
					continue
				var at := _middle(on)
				if at.origin.y - PropLib.half_tall(its, at.basis) < low + SLIM and not on.has_meta("leans"):
					continue   # (beside it)
				skip[on] = true
				var i := on.get_instance_id()
				_watch[i] = [_time, _watch[i][1] if _watch.has(i) else -1.0, on]
				on.remove_meta("rests")
				from.append([its, at])


static func _shape(type: String, more: float) -> Shape3D:
	var s := PropLib.make_shape(type)
	if s is BoxShape3D:
		s.size = (s.size + Vector3(more, 0.0, more) * 2.0).max(Vector3.ONE * 0.02)
	else:
		s.radius = maxf(s.radius + more, 0.01)
	return s


func _let_down() -> void:
	var fall := []
	var busy = null   # (what is on the move: looked up once, if it is wanted)
	for i: int in _watch.keys():
		var p = _watch[i][2]
		var type := _type(p) if is_instance_valid(p) and p.is_inside_tree() else ""
		if type == "":
			_watch.erase(i)   # (taken, caught or gone)
			continue
		if not Rides.rides_now(main.get_tree(), p, 0.0).is_empty():
			_watch.erase(i)   # (the ride looks after it)
			continue
		var k: Node = p.get_node_or_null("Knock")
		if k != null and k.is_physics_processing():
			if k.heading() == null:
				_watch.erase(i)   # (knocked about itself: it looks where it lands)
			continue
		if busy == null:
			busy = _on_the_move()
		var mid := _middle(p)
		var under := _under(p, type, mid)
		if under == HOLDS or under == SHELL:
			_watch[i][1] = -1.0
			if under == HOLDS and _time - float(_watch[i][0]) > STILL and not busy.any(func(e: Array) -> bool: return LookAlikes.under(type, mid, e)):
				_watch.erase(i)
				if p.has_meta("leans") and p.has_meta("prop_index") and _once_more(i):
					fall.append(int(p.get_meta("prop_index")))
			continue
		if _watch[i][1] < 0.0:
			_watch[i][1] = _time
		if _time - float(_watch[i][1]) < WAIT and busy.any(func(e: Array) -> bool: return e[0] != p and LookAlikes.under(type, mid, e)):
			continue   # (it is still going out from under it)
		_watch.erase(i)
		if not _once_more(i):
			continue
		if not p.has_meta("prop_index"):
			if _edge_on(p, type, mid):
				_bot_tips(p)
			else:
				main.Knock.on(main, p, -1, true).hit(Vector3.ZERO)
		elif main.stays_up(int(p.get_meta("prop_index"))):
			continue
		elif p.has_meta("leans") or _edge_on(p, type, mid):
			fall.append(int(p.get_meta("prop_index")))
		else:
			main.knock_prop(int(p.get_meta("prop_index")), Vector3.ZERO)
	if not fall.is_empty():
		main._settle_props(Vector3.INF, fall)


func _bot_tips(bot: Node3D) -> void:
	var way: Dictionary = await main.fall_of(bot)
	if is_instance_valid(bot) and not way.is_empty():
		main.Knock.on(main, bot, -1, true).follow(way["keys"], way["offset"])


func _once_more(i: int) -> bool:
	var n: Array = _often.get(i, [0, _time])
	if _time - float(n[1]) > AGAIN_IN:
		n = [0, _time]
	_often[i] = [n[0] + 1, n[1]]
	return n[0] < AGAIN


# What is under its middle: nothing, something that holds it, or the empty shell somebody left, which soon fades away.
enum {NOTHING, HOLDS, SHELL}

func _under(p: Node3D, type: String, mid: Transform3D) -> int:
	var foot := mid.origin.y - PropLib.half_tall(type, mid.basis)
	var from := Vector3(mid.origin.x, foot + 0.4, mid.origin.z)
	var k: Node = main.Knock.new()   # (its own rays: the same floor as when it is knocked)
	k.prop = p
	k.type_name = type
	var hit: Dictionary = k._cast(from, Vector3(from.x, foot - main.SETTLE_GAP, from.z))
	k.free()
	if hit.is_empty():
		for t: Array in _taken:
			if LookAlikes.under(type, mid, [null, t[0], t[1]]):
				return HOLDS
		return HOLDS if _on_a_rim(p, type, mid) else NOTHING
	var on: Node = hit["collider"]
	return SHELL if on.has_meta("prop_type") and not on.is_in_group("prop") else HOLDS


# Knocked about, it came to rest on an edge of the map's with nothing under its middle (a hair past it, lying across it, or something is in
# its way there: knock.gd _rim): it stays like that, as long as nothing it lies on goes (_left).
func _on_a_rim(p: Node3D, type: String, mid: Transform3D) -> bool:
	return p.has_meta("rests") and p.global_position.distance_to(p.get_meta("rests")) < MOVED and _edge_on(p, type, mid, true)


# Does anything still have an edge of it?
func _edge_on(p: Node3D, type: String, mid: Transform3D, of_the_map := false) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape(type, -SLIM)
	q.transform = mid.translated(Vector3.DOWN * ON)
	q.collision_mask = 1
	q.exclude = [p.get_rid()]
	if p.get_world_3d().direct_space_state.intersect_shape(q, 24).any(func(h: Dictionary) -> bool: return main.Knock._map_piece(h["collider"]) if of_the_map else main.Knock._solid(h["collider"])):
		return true
	return not of_the_map and LookAlikes.all(get_tree()).any(func(e: Array) -> bool: return is_instance_valid(e[0]) and e[0] != p and LookAlikes.under(type, mid, e))


# Everything prop-shaped that is on the move: [who, type, where its middle is].
func _on_the_move() -> Array:
	var out := []
	for p in main.props:
		if is_instance_valid(p) and p.is_in_group("prop"):
			var k: Node = p.get_node_or_null("Knock")
			if k != null and k.is_physics_processing() and k.heading() == null and _type(p) != "":
				out.append([p, _type(p), _middle(p)])
	for e: Array in LookAlikes.all(get_tree()):
		if is_instance_valid(e[0]) and _moving(e[0].get_instance_id()):
			out.append(e)
	return out
