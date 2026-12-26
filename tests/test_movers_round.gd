# The conveyor belt and the big wheel in a round (Dec 25): when it starts, the levers, what the host does with goods and people that don't
# fit through a hatch, and with what is knocked about on them. Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_movers_round.gd
# One computer, a round of practice on a small map of its own; the clock is the test's own, as in test_movers.gd. (Over the network:
# test_movers_net.sh.)
extends SceneTree

const Rides = preload("res://scripts/rides.gd")
const Belt = preload("res://scripts/conveyor_belt.gd")
const Wheel = preload("res://scripts/big_wheel.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const PowerLinks = preload("res://scripts/power_links.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const MapData = preload("res://scripts/map_data.gd")
const DT := 1.0 / 60.0
const AT := Vector3(0, 0, 0)          # the belt
const WHEEL := Vector3(0, 0, -16)

var main: Node
var player
var failures := 0
var clock := 1766700000.0


func _initialize() -> void:
	seed(20261225)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func step(n := 1, each := DT) -> void:
	for i in n:
		clock += each
		Rides.preview_time = clock
		await physics_frame


# A belt with a wall over it (a hatch `wide` by `high` in its near straight, 2 m along), a wheel, a lever for both, and `goods`:
# [kind, x, z from the belt's middle line of the near straight, turned (degrees)].
func map_with(goods: Array, wide := 1.2, high := 1.3, still := false) -> void:
	var top := Belt.TOP
	var z: float = Belt.BEND
	var pieces := [
		{"type": "building", "kind": "conveyor_belt", "pos": [AT.x, AT.y, AT.z], "power": 1},
		{"type": "building", "kind": "big_wheel", "pos": [WHEEL.x, WHEEL.y, WHEEL.z], "power": 1},
		{"type": "building", "kind": "power_lever_floor_modern", "pos": [0, 0, 9], "power": 1},
		{"type": "building", "kind": "power_button_modern", "pos": [3, 1, 9], "power": 1}]
	if still:
		pieces[0]["still"] = true
	for w: Array in [[Vector3(2, 1.5, z + wide * 0.5 + 1.0), Vector3(0.2, 3, 2)], [Vector3(2, 1.5, z - wide * 0.5 - 0.35), Vector3(0.2, 3, 0.7)],
			[Vector3(2, top + high + 0.6, z), Vector3(0.2, 1.2, wide + 0.02)]]:
		pieces.append({"type": "block", "pos": [w[0].x, w[0].y, w[0].z], "size": [w[1].x, w[1].y, w[1].z]})
	for g: Array in goods:
		pieces.append({"type": "prop", "prop": g[0], "pos": [g[1], top, z + g[2]], "rot": [0, g[3], 0]})
	main.load_map(MapData.clean({"size": 60, "ceiling": 40, "random_props": 0, "pieces": pieces}))


# A round of practice from its start, the hunt on.
func round_as(role: String) -> void:
	main.role = role
	main.start_practice()
	await step(3)
	main.role = role
	main.start_round()
	main.time_left = 0.0
	await step(1)
	main.time_left = 100000.0
	main.rescue_off = true
	player = main.player
	player.frozen = false
	for b in main.demon_targets():
		b.get_parent().remove_child(b)
		b.queue_free()


func the(kind: String) -> Node3D:
	for r in get_nodes_in_group("rides"):
		if r.get_meta("ride", "") == kind and r.can_process():
			return r
	return null


func trigger(kind: String) -> Node3D:
	for tr in PowerLinks.all_triggers():
		if kind in tr.kind:
			return tr
	return null


func sd(p: Vector3) -> Vector2:
	var r := the("conveyor_belt")
	return r.path.along(r._frame.global_transform.affine_inverse() * p)


func on_belt(s: float, d := 0.0, turned := 0.0) -> Transform3D:
	var r := the("conveyor_belt")
	return r._frame.global_transform * Transform3D(Basis(Vector3.UP, r.path.yaw(s) + turned), r.path.at(s, d, r.path.top))


func ahead(a: float, b: float) -> float:
	var l: float = the("conveyor_belt").path.loop()
	return wrapf(b - a, -l * 0.5, l * 0.5)


func _run() -> void:
	Rides.preview_time = clock
	await step(5)
	await _starts()
	await _levers()
	Rides.preview_time = -1.0
	print("test_movers_round: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


# ---------------------------------------------------------------- the round's start

func _starts() -> void:
	map_with([["pot", -2.0, 0.0, 0.0]])
	await step(5)
	var belt := the("conveyor_belt")
	check(belt != null and the("big_wheel") != null and trigger("lever") != null and trigger("button") != null, "a map with a belt, a wheel, a lever and a button")
	check(is_nan(Rides.round_zero) and belt.own(clock) < 0.2, "in the lobby a belt goes from when its map came")
	await step(120)
	await round_as("demon")
	var was: float = Rides.round_zero
	check(absf(was - clock) < 0.1 and absf(belt.own(clock) - (clock - was)) < 0.00001, "the round begins: every belt is at its start then")
	await step(120)
	var s: float = sd(main.props[0].global_position).x
	check(absf(ahead(sd(AT + Vector3(-2, 0, Belt.BEND)).x, s) - Belt.SPEED * (clock - was)) < 0.03, "...and its goods have gone as far as that (%.2f m)" % (Belt.SPEED * (clock - was)))
	await step(200)
	await round_as("demon")
	check(absf(Rides.round_zero - clock) < 0.1 and absf(ahead(sd(AT + Vector3(-2, 0, Belt.BEND)).x, sd(main.props[0].global_position).x)) < 0.2, "the next round: from the start again")
	# Creative, and a test play from it: its own copy of the map sleeps meanwhile, and carries nobody
	main.open_editor()
	await step(3)
	check(is_nan(Rides.round_zero), "in Creative there is no round")
	main._show_menu("")
	await step(3)
	check(is_nan(Rides.round_zero) and not Rides.waiting, "...nor behind the menu")


# ---------------------------------------------------------------- the levers

func _levers() -> void:
	map_with([["pot", -2.0, 0.0, 0.0], ["crate", 0.0, 0.0, 0.0]])
	await round_as("demon")
	var belt := the("conveyor_belt")
	var wheel := the("big_wheel")
	await step(60)
	# pulled a tenth of a second ago, by the host's clock (that is how late word of it comes)
	var pulled := clock - 0.1
	var here: Transform3D = main.props[1].global_transform
	PowerLinks.host_fire(trigger("lever"), pulled)
	check(PowerLinks.states()[0][1] == 1 and belt._marks.size() == 1 and belt._marks[0][0] == pulled and wheel._marks[0][0] == pulled, "a lever stops the belt and the wheel, from the moment it was pulled")
	await step(90)
	var stood: Vector3 = main.props[1].global_position
	var turned: float = wheel.path._turn(wheel.own(clock))
	await step(120)
	check(main.props[1].global_position == stood and wheel.path._turn(wheel.own(clock)) == turned, "...they stand where they came to a stop, not where the map had them (%.2f m on from there)" % here.origin.distance_to(stood))
	PowerLinks.host_fire(trigger("button"))
	await step(1)
	var first: float = main.props[1].global_position.distance_to(stood)
	await step(120)
	check(first < 0.005 and main.props[1].global_position.distance_to(stood) > 1.5, "...and go on from there")
	# someone who joins now, the link twice pressed: as at the start, to look at
	var told: Array = PowerLinks.states()
	check(told.size() == 1 and told[0].size() == 4 and told[0][3] == belt.time_mark() and told[0][3].size() == 5, "a joiner is told how the belt's time went, with the links (%s)" % [told])
	var at: Transform3D = main.props[1].global_transform
	var own: float = belt.own(clock)
	var zero: float = Rides.round_zero
	PowerLinks.round_start(main)
	Rides.round_begins(self, zero)
	check(belt.own(clock) - own > 1.0, "...without that word it would have the belt %.1f s ahead" % (belt.own(clock) - own))
	PowerLinks.apply_states(told)
	check(absf(belt.own(clock) - own) < 0.00001 and absf(wheel.own(clock) - own) < 0.00001, "...with it, just where it is")
	await step(30)
	at = main.props[1].global_transform
	PowerLinks.apply_states([[1, 2, [], ["x", NAN]], [1, 2, [], [1.0]], [1, 2, [], 5], [1, 2, [], [INF, 1.0, 1.0, 1.0, 1.0]]])
	check(true, "...junk in its place is no trouble")
	PowerLinks.apply_states(told)
	await step(2)
	check(main.props[1].global_position.distance_to(at.origin) < 0.2, "...and the goods with it")
	# a new round
	await round_as("demon")
	check(belt._marks.is_empty() and absf(belt.own(clock)) < 0.1 and int(PowerLinks.links[1]["count"]) == 0, "a new round: it runs, from the start")
	# a belt that starts still, a press sets it going
	map_with([["pot", -2.0, 0.0, 0.0]], 1.2, 1.3, true)
	await round_as("demon")
	belt = the("conveyor_belt")
	stood = main.props[0].global_position
	await step(60)
	check(main.props[0].global_position.distance_to(stood) < 0.001, "one the map has standing stands")
	PowerLinks.host_fire(trigger("lever"))
	await step(120)
	check(main.props[0].global_position.distance_to(stood) > 1.5, "...till its lever is pulled")
