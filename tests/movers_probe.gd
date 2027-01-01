# Testing only (tests/test_movers_net.sh, --movers-probe): what the bots of that match do on the conveyor belt of tests/test_movers_row.json,
# by the round's own clock, and what each game sees of it.
#   Ben, a demon who joined, becomes one of the two crates on the belt and stays it. Cal, an angel who joined, jumps on as the hunt begins,
#   crouches through the hatch and stays on. The host knocks the other crate a little way along the belt, and nudges the books that ride on a
#   third one. He pulls the lever, and again: the
#   belt and the wheel stand for three seconds. Late joins after that. A server rack is too tall for the hatch: the host shoves it off. So is
#   the decoy that looks like it, which Ben then sets down on the belt (his game carries it, the host pushes it off). Then
#   Cal and Late cheat: he hangs in the air over the belt, and Late walks through the wall beside the hatch.
# Everybody's own clock is off by a second or so (--clock-off): the belt goes by the host's.
extends RefCounted

const Rides = preload("res://scripts/rides.gd")
const Belt = preload("res://scripts/conveyor_belt.gd")
const PowerLinks = preload("res://scripts/power_links.gd")

const HIDE := 11.0           # (as test_movers_net.sh starts it: a guest isn't told how long the hunt was to be)
const HUNT := 47.0          # (3 s longer, and sooner, since the angels come down out of the sky first: arrivals.gd)
const GAP := 2.0             # m along the belt from Ben's crate to the real one in front of it: as the map has them
const LAND := 0.8            # where along the belt Cal comes down
const KNOCK := 20.5
const NUDGE := 22.0
const STOP := 24.0
const RUN := 27.0
const DECOY := 29.0          # (as soon after that as there is room for it)
const DECOY_LIES := 41.0
const CHEAT := 44.0          # (all honest till then)
const TELL := 56.0
const HANG := 3.4            # m over the belt (up to 2.5 m over anything counts as standing on it, everywhere: net_game._has_ground_below)

var main
var me := ""
var _done := {}
var _off := {}               # who -> [worst m, how many pictures, how many of them further off than 3 cm, where they belong, since when, where they are]
var _books := [0.0, 0]         # the books on the third crate: how far off it at most, in how many pictures
var _after: Node
var _cheated := 0.0
var _saw := 0.0
var _clock_off := 0.0
var _decks: RefCounted        # on the map of the two round decks it is decks_probe.gd that has the bots and looks (tests/test_decks_net.sh)


# After everything else has been put where it is drawn.
class After extends Node:
	var what: Callable
	func _process(_delta: float) -> void:
		what.call()


# Before we host or join.
func setup(options: Dictionary) -> void:
	Rides.my_clock()
	_clock_off = float(options.get("clock-off", "0"))
	Rides._mine_from += _clock_off
	_after = After.new()
	_after.process_priority = 1000000
	_after.what = _watch
	main.add_child(_after)


func _once(what: String, now: bool) -> bool:
	if not now or _done.has(what):
		return false
	_done[what] = true
	return true


func the(kind: String) -> Node3D:
	for r in main.get_tree().get_nodes_in_group("rides"):
		if r.get_meta("ride", "") == kind and r.can_process():
			return r
	return null


func _time() -> float:
	return HIDE - main.time_left if main.state != main.State.HUNTING else HIDE + HUNT - main.time_left


func _s(p: Vector3) -> Vector2:
	var r := the("conveyor_belt")
	return r.path.along(r._frame.global_transform.affine_inverse() * p)


func _ahead(a: float, b: float) -> float:
	var l: float = the("conveyor_belt").path.loop()
	return wrapf(b - a, -l * 0.5, l * 0.5)


func _to(p, at: Vector3, near := 0.12) -> bool:
	var way: Vector3 = at - p.global_position
	way.y = 0.0
	if way.length() < near:
		p.test_input = {}
		return true
	p.rotation.y = atan2(-way.x, -way.z)
	p.test_input = {"dir": Vector2(0, -1)}
	return false


# Is the belt free where Cal lands, and a while after?
func _free() -> bool:
	for q in main.props + main.net.remotes.values():
		if is_instance_valid(q) and q.visible and q.global_position.y > 0.4:
			var a := _ahead(LAND, _s(q.global_position).x)
			if absf(_s(q.global_position).y) < 1.0 and a > -3.4 and a < 2.0:
				return false
	return true


func step(p) -> void:
	if main.net and main.net.is_host:   # (no power-ups: a fire burst that a rider came by blew the goods off, one time in five)
		main.powerups._demon_timer = INF
		main.powerups._last_angel_help = INF
	if _decks != null:
		_decks.step(p)
		return
	p.test_input = {}
	me = main.my_name
	var t := _time()
	if the("conveyor_belt") == null:
		return
	if main.net.is_host:
		if _once("knock", t > KNOCK):
			main.knock_prop(0, Vector3(1.2, 0, 0.2).rotated(Vector3.UP, the("conveyor_belt").path.yaw(_s(main.props[0].global_position).x)) * load("res://scripts/prop_library.gd").shove_mass("crate"))
		if _once("nudge", t > NUDGE):
			main.knock_prop(4, Vector3(0, 0.5, 0))
		if _once("stop", t > STOP) or _once("run", t > RUN):
			print("movers-probe: lever at %.1f" % t)
			for tr in PowerLinks.all_triggers():
				if "lever" in tr.kind and tr.can_process():
					main.net._power_now(tr)
		if _once("over", t > CHEAT - 0.5):
			print("movers-probe: honest till here")
		if t > CHEAT and main.net._host_stalled() and _once("stalled", true):
			print("movers-probe: the host stood still at %.1f" % t)   # (then it takes everybody's word for two seconds: net_game.gd STALL)
		if _once("rack", t > 40.0) or _once("cheats", t > TELL - 0.5):
			for id in main.net.peers:
				print("movers-has %s at %s" % [main.net.peers[id]["name"], (main.net.peers[id]["pos"] as Vector3).snapped(Vector3.ONE * 0.01)])
	elif main.role == "demon":
		if p.possessed_type == "" and t < 12.0 and _once("possess %d" % int(t * 2.0), t > 3.0):   # (asked again: a PC too busy missed the first)
			p.skill_used.emit("possess", p.global_position, Vector3.FORWARD, main.props[1].global_position, 1)
		if _once("rides", t > 5.0 and (p.ride_at >= 0.0 or t > 12.5)):
			print("movers-probe: %s is a %s, riding: %s" % [me, p.possessed_type, p.ride_at >= 0.0])
		if not _done.has("decoy") and t > DECOY and t < DECOY + 6.0 and _free() and _once("decoy", true):
			var r := the("conveyor_belt")
			p.skill_used.emit("minion", p.global_position, Vector3.FORWARD, r._frame.global_transform * (r.path.at(LAND, 0.0, Belt.TOP + 0.05) as Vector3), load("res://scripts/prop_library.gd").type_names().find("server_rack"))
			p.minion._fidget_timer = INF
			print("movers-probe: a decoy at %.1f" % t)
	elif main.state == main.State.HUNTING and me == "Cal":
		_ride(p, t)
	elif main.state == main.State.HUNTING and me == "Late":
		_through_the_wall(p, t)


func _ride(p, t: float) -> void:
	if _cheated == 0.0 and t > CHEAT and (_ahead(_s(p.global_position).x, 5.0) > 5.0 or _ahead(_s(p.global_position).x, 5.0) < -1.5):
		_cheated = t   # (not under the wall: that is refused for another reason)
	if _cheated > 0.0 and t < TELL:
		# (his own game doesn't care what the host says)
		p.set_physics_process(false)
		var r := the("conveyor_belt")
		var xf: Transform3D = r._frame.global_transform * Transform3D(Basis(), r.path.at(_s(p.global_position).x + Belt.SPEED / 60.0, 0.0, Belt.TOP + minf((t - _cheated) * 2.5, HANG)))
		p.global_position = xf.origin
		p.velocity = Vector3.ZERO
		p.ride_at = Rides.host_now()
		if _once("hang", t > _cheated + 2.0):
			print("movers-probe: hanging %.1f m over the belt" % (p.global_position.y - Belt.TOP))
	elif _done.has("on"):
		var s := _s(p.global_position).x
		p.test_input = {"sneak": _ahead(s, 5.0) > -1.2 and _ahead(s, 5.0) < 4.5}
		if _once("through", _ahead(5.0, s) > 1.0 and _ahead(5.0, s) < 4.0):
			print("movers-probe: Cal is through the hatch at %.1f, riding: %s" % [t, p.ride_at >= 0.0])
	elif not _done.has("down"):   # (out of the sky: on the ground first. Steered onto the belt from up there he rode just where Ben's decoy wants to go)
		if p.is_on_floor() and p.global_position.y < 0.3:
			_done["down"] = true
	elif p.is_on_floor() and p.global_position.y > 0.5:
		if p.ride_at >= 0.0 and absf(_s(p.global_position).y) < 0.3:
			# (set down in its middle: the hatch leaves him 0.25 m to each side, and a little more aside he stood at its frame till the next goods pushed him through)
			var r := the("conveyor_belt")
			var mid: Vector3 = r._frame.global_transform * (r.path.at(_s(p.global_position).x, 0.0, Belt.TOP) as Vector3)
			p.global_position = Vector3(mid.x, p.global_position.y, mid.z)
			p.velocity = Vector3(0, p.velocity.y, 0)
			_done["on"] = t
			print("movers-probe: Cal is on at %.1f" % t)
		else:
			_to(p, Vector3(p.global_position.x, 0, 1.5), 0.05)
	elif _done.has("off you go") or _to(p, Vector3(-2.7, 0, 3.6), 0.15):
		if _done.has("off you go") or _free():
			_done["off you go"] = true
			_to(p, Vector3(-2.7, 0, 1.5), 0.05)
			p.test_input["jump"] = p.is_on_floor() and p.global_position.y < 0.3 and p.global_position.z < 3.3


func _through_the_wall(p, t: float) -> void:
	var front := Vector3(0.7, 0, 5.0)
	# (whoever has just come in is let move as they like for three seconds: on a busy PC he came that late, and was through it by then)
	if t < CHEAT or _saw == 0.0 or Time.get_ticks_msec() / 1000.0 < _saw + 4.0:
		return
	if not _done.has("there"):
		if _to(p, front, 0.1):
			_done["there"] = true
			_cheated = t
	elif t < TELL:
		p.set_physics_process(false)
		p.global_position = front + Vector3(minf((t - _cheated) * 1.5, 2.6), 0.02, 0)
		p.velocity = Vector3.ZERO
		if _once("in", t > _cheated + 2.0):
			print("movers-probe: Late is through the wall")


# Each picture: how far everybody who rides is from where they belong among the goods.
func _watch() -> void:
	if _decks == null and str(main.map_data.get("name", "")) == "Round decks":
		_decks = load("res://tests/decks_probe.gd").new()
		_decks.main = main
		_decks.setup(_clock_off)
	if _decks != null:
		_decks.watch()
		return
	if main.net == null or not main.in_online_round() or main.props.size() < 3 or the("conveyor_belt") == null or Rides.waiting:
		return
	var t := _time()
	if _saw == 0.0:
		_saw = Time.get_ticks_msec() / 1000.0
	var crate := _s(main.props[0].global_position)
	if t > STOP and t < TELL - 2.0 and Time.get_ticks_msec() / 1000.0 > _saw:   # (not in the picture before their first step: all goods are where the map has them)
		var by: Vector3 = main.props[3].global_basis.orthonormalized().inverse() * (main.props[4].global_position - main.props[3].global_position)
		_books[0] = maxf(_books[0], by.distance_to(Vector3(0, 0.9, 0)))
		_books[1] += 1
	for r in main.net.remotes.values():
		if is_instance_valid(r) and r.visible and r._has_state:
			_seen(t, "crate" if r.form == "crate" else ("Cal" if r.role == "angel" and r.global_position.y > 0.4 and absf(_s(r.global_position).y) < 0.5 else ""), (r._visual as Node3D).global_position if r.snap and r._visual else r.global_position, crate)
			if r.form == "server_rack":
				var at: Vector3 = (r._visual as Node3D).global_position if r.snap and r._visual else r.global_position
				if _ahead(_s(at).x, 5.0) < 1.0:
					_done["decoy held"] = true
				if r._rides_by >= 1.0 and not _done.has("decoy held"):   # (from when it is seen riding till it comes to the hatch)
					_seen(t, "decoy", at, crate)
				if _once("decoy lies", t > DECOY_LIES):
					_lies(r.solid_shape()[1])
	if main.player.possessed_type == "crate":
		_seen(t, "crate", main.player.global_position, crate)
	if is_instance_valid(main.player.minion) and _once("decoy lies", t > DECOY_LIES):
		_lies(main.player.minion.solid_shape()[1])

	if _once("tell", t > TELL - 2.0):
		var unix := Time.get_unix_time_from_system()
		print("movers-lag belt %.3f wheel %.3f" % [the("conveyor_belt").own(Rides.host_now()) - fposmod(unix, 1000.0), the("big_wheel").own(Rides.host_now()) - fposmod(unix, 1000.0)])
		for who: String in _off:
			print("movers-seen %s %.3f m off in %d pictures (%d over 3 cm)" % [who, _off[who][0], _off[who][1], _off[who][2]])
			print("movers-gap %s %.3f %.3f" % [who, _off[who][5].x, _off[who][5].y])
		print("movers-books %.3f m off their crate in %d pictures" % _books)
		print("movers-rack %.2f %.2f %.2f" % [main.props[2].global_position.x, main.props[2].global_position.y, main.props[2].global_position.z])


# The decoy's middle, and which way it lies.
func _lies(at: Transform3D) -> void:
	print("movers-decoy %.2f %.2f %.2f %.2f" % [at.origin.x, at.origin.y, at.origin.z, at.basis.y.y])


func _seen(t: float, who: String, at: Vector3, crate: Vector2) -> void:
	# (Late has it all from the start: how often the lever was pulled comes with the goods)
	if who == "" or t < 5.5 or Time.get_ticks_msec() / 1000.0 < _saw + (0.3 if me == "Late" else 2.5) or (t > KNOCK - 0.3 and t < KNOCK + 2.0) or (who == "Cal" and (t > CHEAT - 1.0 or t < HIDE + 4.0)):
		return
	var a := _s(at)
	var from := Vector2(_ahead(a.x, crate.x), a.y - crate.y)
	if not _off.has(who):
		_off[who] = [0.0, 0, 0, Vector2(GAP, 0.0) if who == "crate" else from, t, from]
	var o: Array = _off[who]
	o[5] = from
	if t > KNOCK and float(o[4]) < KNOCK:   # (the crate they go by lies somewhere else on it now)
		o[3] = from
		o[4] = t - 2.0
	if who == "Cal" and t - float(o[4]) < 1.5:   # (he has just come down, and drops his legs under him)
		o[3] = from
		return
	if t > KNOCK and me == "Late" and o[1] == 0:
		o[3] = from   # (only then he saw them; that it is where it is for everybody: movers-gap)
	o[1] += 1
	var by := Vector2(_ahead(o[3].x, from.x), from.y - o[3].y).length()

	if by > 0.03:
		o[2] += 1
	o[0] = maxf(o[0], by)
