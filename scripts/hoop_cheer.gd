# A basket (Dec 27): a basketball that drops through a hoop from above sets off the scoreboard's buzzer, and three little fireworks go up from
# the top of the pole (of the board, where it hangs on a wall).
#
# FAIR PLAY. It asks for a basketball, never for whose: a real one somebody knocked or threw in, a practice bot, a player and a minion who look like
# one are all judged by the same lines, where they are seen to be. The host alone says that it was one, one short word to everybody: which hoop,
# and how many this round. Nothing says of whom, the lights light up nothing, and they go straight up. A real ball is moved by every screen for
# itself and somebody disguised as one is drawn a moment late, so a screen that is told waits till it has seen a ball go through itself (or LATE at
# the most): it comes at the same moment of the fall for both. As with a knocked instrument (main.gd _jingle), nothing while the demons hide, and
# nothing for one that can't be seen.
extends Node

const HoopPlay = preload("res://scripts/hoop_play.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const MapFx = preload("res://scripts/map_fx.gd")
const Sfx = preload("res://scripts/sfx.gd")
const DoorLeaf = preload("res://scripts/door_leaf.gd")

# All first guesses.
const EVERY := 8.0            # s a hoop has nothing more to say after one
const LATE := 0.35            # s a screen waits to see it for itself
const SEEN := 0.6             # s ago is still this one
const JUMP := 3.0             # m in one step: it was put there, it didn't fall
const FROM_BELOW := 2.0       # s: come up through the ring, it doesn't count on its way back down
const RISE := 4.6             # m over the pole's top they burst...
const BIG := 0.3              # ...and how big (1: a rocket prop's own)
const ROCKETS := [[0.0, 0.0, 0], [0.34, -0.16, 1], [0.7, 0.16, 2]]   # [when (s), how far it leans (rad), which one]
const PATTERNS := [[0, 1, 4], [6, 0, 5], [1, 3, 0]]        # map_fx.gd's bursts (never 7 and 8: a halo and horns, each a side's own)
const COLORS := [["#ff8a24", "#fff1cf", "#ffb84d"], ["#fff1cf", "#ff8a24", "#ffffff"], ["#ffc53d", "#ff6a1a", "#fff1cf"]]
const RISING := 0.24          # the part of a burst's life its rocket goes up in (map_fx.gd)
const LIFE := 3.0             # s, all of it

var main: Node
var _hoops := []              # those with a ring
var _balls := []              # the real basketballs of this map
var _look_again := 0.0
var _was := {}                # ball -> its middle a step ago
var _up := {}                 # ball -> when it came up through a ring
var _went_in := {}            # hoop -> when this screen last saw a ball go in
var _rests := {}              # hoop -> till when it has nothing to say (host)
var _count := 0
var _clock := 0.0
var _told := []               # [[hoop, how many, since when], ...]: waiting for this screen to see it


static func is_one(type_name: String) -> bool:
	return type_name.get_slice("!", 0).get_slice("^", 0).get_slice("#", 0).get_slice("@", 0) == "sport_basketball"


# As a round begins. (A map without a hoop does without.)
static func watch(the_main: Node) -> void:
	var c: Node = load("res://scripts/hoop_cheer.gd").new()
	c.name = "HoopCheer"
	c.main = the_main
	the_main.fx_parent().add_child(c)


func _physics_process(delta: float) -> void:
	_clock += delta
	_look_again -= delta
	if _look_again <= 0.0:
		_look_again = 1.0
		_hoops = get_tree().get_nodes_in_group(HoopPlay.GROUP).filter(func(h: Node) -> bool: return (h.get_meta("hoop") as Dictionary).has("R"))
		_balls = main.props.filter(func(p) -> bool: return is_instance_valid(p) and is_one(str(p.get_meta("prop_type", "")))) if not _hoops.is_empty() else []
	if _hoops.is_empty():
		return
	var now := {}
	for b in _balls + _people():
		if not is_instance_valid(b) or not b.is_inside_tree() or b.has_meta("prop_index") and not b.is_in_group("prop"):
			continue
		var looks: Array = main._solid_of(b)
		if looks.size() < 3 or not is_one(looks[2]) or DoorLeaf.unseen(b):
			continue
		var id: int = b.get_instance_id()
		var at: Vector3 = (looks[1] as Transform3D).origin
		now[id] = at
		if _was.has(id) and _was[id] != at:
			_judge(id, _was[id], at)
	_was = now
	for t: Array in _told.duplicate():
		if _seen(t[0]) or _clock - float(t[2]) >= LATE:
			_told.erase(t)
			if is_instance_valid(t[0]):
				go(t[0], t[1], main.fx_parent())


# Everybody who could look like one, on this screen.
func _people() -> Array:
	var them: Array = main.net.remotes.values() if main.mode == "online" and main.net != null else main.demon_targets()
	var me = main.player
	return them + [me] + ([me.minion] if is_instance_valid(me) and is_instance_valid(me.minion) else [])


func _judge(id: int, from: Vector3, to: Vector3) -> void:
	if from.distance_to(to) > JUMP:
		return
	for h in _hoops:
		if not is_instance_valid(h) or not h.is_inside_tree():
			continue
		var way := through(h, from, to)
		if way > 0:
			_up[id] = _clock
		elif way < 0 and _clock - float(_up.get(id, -100.0)) > FROM_BELOW:
			_went_in[h] = _clock
			_say(h)


# Did what went from `from` to `to` go through this hoop's ring: -1 down, 1 up, 0 not.
static func through(h: Node3D, from: Vector3, to: Vector3) -> int:
	var spec: Dictionary = h.get_meta("hoop")
	var ring: Vector3 = spec["ring"]
	var inv := h.global_transform.affine_inverse()
	var a := inv * from - ring
	var b := inv * to - ring
	if (a.y > 0.0) == (b.y > 0.0):
		return 0
	var at := a.lerp(b, a.y / (a.y - b.y))
	return 0 if Vector2(at.x, at.z).length() > float(spec["R"]) else (-1 if a.y > 0.0 else 1)


# The host: that was one.
func _say(h: Node3D) -> void:
	if not main.is_authority() or not (main.state == main.State.HUNTING or main.state == main.State.HIDING and main._in_test_round()) or _clock < float(_rests.get(h, -1.0)):
		return
	_rests[h] = _clock + EVERY
	_count += 1
	main.broadcast_fx("hoop", [h.global_transform * (h.get_meta("hoop")["ring"] as Vector3), _count])


func _seen(h) -> bool:
	return is_instance_valid(h) and _clock - float(_went_in.get(h, -100.0)) <= SEEN


# Every screen: the host says there was one at the hoop whose ring is there.
func told(ring: Vector3, count: int) -> void:
	if not ring.is_finite() or not is_inside_tree():
		return
	var best: Node3D = null
	var least := 3.0
	for h in get_tree().get_nodes_in_group(HoopPlay.GROUP):
		var spec: Dictionary = h.get_meta("hoop")
		if spec.has("R") and h.is_inside_tree():
			var d: float = (h.global_transform * (spec["ring"] as Vector3)).distance_to(ring)
			if d < least:
				least = d
				best = h
	if best != null and _told.size() < 8:
		_told.append([best, count, _clock])


# ---------------------------------------------------------------- what is seen and heard

static func go(h: Node3D, count: int, parent: Node) -> Node3D:
	var spec: Dictionary = h.get_meta("hoop")
	var show := Node3D.new()
	show.name = "Basket"
	show.add_to_group("hoop_basket")
	parent.add_child(show)
	var turn := h.global_transform.basis.orthonormalized()
	show.global_transform = Transform3D(turn, h.global_transform * (spec["top"] as Vector3))
	_sound(show, Sfx.file("hoop_buzzer"), Vector3.ZERO, -3.0, 1.0)
	var free := _room_over(h, show.global_position)
	var rise := minf(RISE, free - 1.6)   # (under a roof they stay under it)
	var t := show.create_tween().set_parallel()
	for r: Array in ROCKETS:
		if rise > 0.4:
			t.tween_callback(_rocket.bind(show, rise * (1.0 - 0.12 * int(r[2])), float(r[1]) * minf(1.0, rise / RISE), int(r[2]), count)).set_delay(0.12 + float(r[0]))
	t.chain().tween_interval(LIFE + 1.2)
	t.chain().tween_callback(show.queue_free)
	return show


static func _rocket(show: Node3D, rise: float, lean: float, which: int, count: int) -> void:
	var big := BIG * clampf(rise / RISE, 0.35, 1.0)
	var n := posmod(count, PATTERNS.size())
	var b := MapFx.burst(show, show.global_position, PATTERNS[n][which], COLORS[(which + count) % COLORS.size()], big, 11.0 + float(posmod(count * 3 + which, 60)), LIFE, rise)
	b.basis = Basis(Vector3.BACK, lean).scaled(Vector3.ONE * big)
	var pitch: float = [1.0, 1.12, 0.93][which]
	_sound(show, Sfx.file("hoop_rocket"), Vector3.UP * rise * 0.4, -13.0, pitch * 1.05)
	var t := b.create_tween()
	t.tween_callback(_sound.bind(show, Sfx.file("hoop_pop"), Basis(Vector3.BACK, lean) * Vector3.UP * rise, -4.0, pitch * 1.2)).set_delay(LIFE * RISING)


static func _sound(show: Node3D, stream: AudioStream, at: Vector3, db: float, pitch: float) -> void:
	var a := AudioStreamPlayer3D.new()
	Sfx.put(a, stream)
	a.volume_db = db
	a.pitch_scale = pitch
	a.unit_size = 9.0
	a.max_distance = 60.0
	show.add_child(a)
	a.position = at
	a.play()


# How much air there is over the top of it.
static func _room_over(h: Node3D, top: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(top + Vector3.UP * 0.05, top + Vector3.UP * (RISE + 3.0), 1)
	var own: Array[RID] = []
	for c in h.find_children("*", "CollisionObject3D", true, false):
		own.append((c as CollisionObject3D).get_rid())
	q.exclude = own
	var hit := h.get_world_3d().direct_space_state.intersect_ray(q)
	return RISE + 3.0 if hit.is_empty() else (hit["position"] as Vector3).y - top.y
