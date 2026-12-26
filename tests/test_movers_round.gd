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
# [kind, x, z from the belt's middle line of the near straight, turned (degrees), how high over the belt (0)].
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
		pieces.append({"type": "prop", "prop": g[0], "pos": [g[1], top + (g[4] if g.size() > 4 else 0.0), z + g[2]], "rot": [0, g[3], 0]})
	main.load_map(MapData.clean({"size": 60, "ceiling": 40, "random_props": 0, "pieces": pieces}))


# A round of practice from its start, the hunt on.
func round_as(role: String) -> void:
	main.role = role
	main.start_practice()
	await step(3)
	main.role = role
	main.start_round()   # (the hunt is on at once: Dec 25)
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
	await _again_while_riding()
	await _levers()
	await _too_big()
	await _knocked()
	await _off_the_wheel()
	await _stacks()
	await _bot()
	await _over_the_edge()
	await _off_one_after_another()
	await _decoys()
	await _others_hear()
	await _pulled_off()
	await _taken_over()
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


# Riding when the next round begins, on the same map, and its first step takes long (all of it is set up in that one).
func _again_while_riding() -> void:
	map_with([["pot", -2.0, 0.0, 0.0]], 6.0, 6.0)
	await round_as("demon")
	for how: String in ["Practice", "a game online"]:
		var worst := 0.0
		for kind: String in ["crate", ""]:
			for each: float in [0.5, 2.0]:
				if kind != "":
					be(kind, on_belt(9.0))
				else:
					player.unpossess()
					player.teleport_to(on_belt(9.0).origin)
				await step(30)
				if player.ride_at < 0.0:
					check(false, "(it rode to begin with)")
				var to: Vector3 = main.DEMON_SPAWN
				if how == "Practice":
					main.start_round()
				else:
					to = Vector3(6.5, 0.0, -1.0)
					main.online_round_start(7, "demon", to, "hunting", 300.0)
				player.frozen = false
				await step(1, each)
				worst = maxf(worst, Vector2(player.global_position.x - to.x, player.global_position.z - to.z).length())
				await step(3)
				worst = maxf(worst, Vector2(player.global_position.x - to.x, player.global_position.z - to.z).length())
		check(worst < 0.02, "a new round in %s, for one who was riding, with a slow first step: at the start (%.2f m off at most)" % [how, worst])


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


# ---------------------------------------------------------------- too big for the hatch

# As a prop standing like `xf` (its foot).
func be(kind: String, xf: Transform3D) -> void:
	if player.possessed_type != "":
		player.unpossess()
	player.global_position = Vector3(0, 25, 12)
	player.force_possess(kind)
	player.rotation.y = 0.0
	player.pivot.rotation.y = 0.0
	player.visual_root.rotation.y = xf.basis.get_euler().y
	player.velocity = Vector3.ZERO
	player.teleport_to(xf.origin)
	player.global_position = xf.origin


func off_belt(p: Vector3) -> bool:
	return the("conveyor_belt").part_at(p, clock) < -1


func _too_big() -> void:
	# from the far side of the belt too
	map_with([["crate", 0.0, -0.6, 0.0], ["crate", -1.6, 0.6, 0.0]], 6.0, 0.8)
	await round_as("demon")
	await step(420)
	var near: Array = main.props.slice(0, 2).map(func(p: Node3D) -> float: return sd(p.global_transform * Vector3(0, 0.45, 0)).y)   # (their middles)
	check(near.all(func(d: float) -> bool: return d > Belt.EDGE + 0.1) and main.props.slice(0, 2).all(func(p: Node3D) -> bool: return p.global_position.y - float(p.get_meta("ground_offset", 0.0)) < 0.05), "wherever on the belt it waits, it ends up on the floor beside it (%.2f and %.2f m from its middle)" % near)
	# two too tall for the hatch, and behind them one that fits
	# (far enough apart that the first lies where it lies before the next waits there: PUSH_NEXT)
	map_with([["server_rack", 0.6, 0.0, 0.0], ["stand_mixer", -1.8, 0.0, 90.0], ["pot", -3.2, 0.0, 0.0]])
	await round_as("demon")
	var goods: Array = main.props.slice(0, 3)
	var there: float = sd(AT + Vector3(2, 0, Belt.BEND)).x
	var came := [-1.0, -1.0]
	var pushed := [-1.0, -1.0]
	var off := [-1.0, -1.0]
	for i in 540:
		await step()
		for h: Array in the("conveyor_belt").held_props():
			var k: int = goods.find(h[0])
			if k in [0, 1] and came[k] < 0.0:
				came[k] = clock - h[1]
		for k in 2:
			var knock: Node = goods[k].get_node_or_null("Knock")
			if pushed[k] < 0.0 and came[k] >= 0.0 and knock != null and knock.is_physics_processing():
				pushed[k] = clock - came[k]
			if off[k] < 0.0 and off_belt(goods[k].global_position):
				off[k] = clock - came[k]
	for k in 2:
		check(pushed[k] >= main.PUSH_OFF_AFTER and pushed[k] < main.PUSH_OFF_AFTER + main.PUSH_OFF_SPREAD + 0.1 and off[k] > 0.0 and off[k] < 2.0 and off_belt(goods[k].global_position),
				"a %s too tall for the hatch is shoved off sideways after %.2f s, and off it is after %.2f s" % [["server_rack", "stand_mixer"][k], pushed[k], off[k]])
	check(ahead(there, sd(goods[2].global_position).x) > 1.0 and not off_belt(goods[2].global_position), "...and what comes behind them and fits goes through")
	await _push_after_push()
	# a demon who looks like one: the same
	for kind: String in ["server_rack", "crate"]:
		if kind == "crate":
			map_with([], 1.2, 0.8)
			await round_as("demon")
		be(kind, on_belt(there - 1.4))
		var waited := 0.0
		var shoved := -1.0
		var gone := -1.0
		for i in 300:
			await step()
			waited = maxf(waited, player.ride_held)
			if shoved < 0.0 and player._shove != null:
				shoved = waited
			if gone < 0.0 and off_belt(player.global_position):
				gone = i * DT
		check(shoved >= main.PUSH_OFF_AFTER and shoved < main.PUSH_OFF_AFTER + main.PUSH_OFF_SPREAD + 0.1 and gone > 0.0 and off_belt(player.global_position),
				"a demon as a %s is shoved off just so (after %.2f s, off after %.2f s)" % [kind, shoved, gone])
	# the group's rule: things are hardly knocked about
	GameRules.current = GameRules.clean({"knock": 0.25})
	be("crate", on_belt(there - 1.4))
	await step(300)
	check(off_belt(player.global_position), "by a rule that shoves are a quarter as hard, off it goes all the same")
	GameRules.current = GameRules.standard()
	player.unpossess()


# Outward, however often it gets back on; inward only when it didn't get off that way three times running.
func _push_after_push() -> void:
	map_with([["crate", 0.0, 0.0, 0.0]], 1.2, 0.8)
	await round_as("demon")
	var c: Node3D = main.props[0]
	var lift: float = c.get_meta("ground_offset", 0.0)
	var there: float = sd(AT + Vector3(2, 0, Belt.BEND)).x
	var went := []
	for i in 6:
		main._prop_rest_here(0, on_belt(there - 1.2).translated(Vector3.UP * lift), lift, clock)
		await step(240)
		went.append(snappedf(sd(c.global_position).y, 0.1))
	check(went.all(func(d: float) -> bool: return d > Belt.HALF), "a crate that gets back onto the belt is shoved off outward every time (%s m from its middle)" % [went])
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = Vector3(5, 3, 0.2)
	wall.add_child(cs)
	main.world_root.add_child(wall)
	wall.global_position = AT + Vector3(0.5, 1.5, Belt.BEND + 1.1)
	await step(2)
	main._prop_rest_here(0, on_belt(there - 1.2).translated(Vector3.UP * lift), lift, clock)
	var pushes := 0
	var was := false
	for i in 1200:
		await step()
		var on := knock_of(c) != null
		pushes += 1 if on and not was else 0
		was = on
		if off_belt(c.global_position) and not on:
			break
	check(pushes == 4 and sd(c.global_position).y < -Belt.HALF, "...and inward when a wall stops it three times running (%d pushes, %.2f m)" % [pushes, sd(c.global_position).y])
	wall.free()


# ---------------------------------------------------------------- knocked about on it

func knock_of(p: Node) -> Node:
	var k := p.get_node_or_null("Knock")
	return k if k != null and k.is_physics_processing() else null


func rides(p: Node) -> bool:
	return the("conveyor_belt")._riders.has(p.get_instance_id()) or the("big_wheel")._riders.has(p.get_instance_id())


# The same shove on the belt as it runs and as it stands: how far it goes along the belt and across it, less what the belt did.
func shoved_on(kind: String, push: Vector3, runs: bool, as_us := false) -> Array:
	map_with([] if as_us else [[kind, -3.0, 0.0, 20.0]], 6.0, 6.0)
	await round_as("demon")
	var belt := the("conveyor_belt")
	Rides.set_still(belt, not runs)
	await step(60)
	var who: Node3D = player if as_us else main.props[0]
	if as_us:
		be(kind, on_belt(sd(AT + Vector3(-3, 0, Belt.BEND)).x, 0.0, deg_to_rad(20.0) - belt.path.yaw(0.0)))
		await step(10)
	var from := sd(who.global_position)
	var own: float = belt.own(clock)
	if as_us:
		main._shove_disguise(player, push * PropLib.shove_mass(kind))
	else:
		main.knock_prop(0, push * PropLib.shove_mass(kind))
	var steps := 0
	while steps < 400 and (steps < 3 or (player._shove != null if as_us else knock_of(who) != null)):
		steps += 1
		await step()
	await step(2)
	var to := sd(who.global_position)
	return [ahead(from.x, to.x) - Belt.SPEED * (belt.own(clock) - own), to.y - from.y, steps, who]


func _knocked() -> void:
	for kind: String in ["crate", "wheelie_bin"]:
		var stands: Array = await shoved_on(kind, Vector3(-1.4, 0, 0.1), false)
		var runs: Array = await shoved_on(kind, Vector3(-1.4, 0, 0.1), true)
		var p: Node3D = runs[3]
		check(absf(stands[0]) > 0.1 and absf(stands[0] - runs[0]) < 0.02 and absf(stands[1] - runs[1]) < 0.02, "a %s knocked along a belt goes as far on it as on one that stands (%.2f m, %.2f m)" % [kind, stands[0], runs[0]])
		check(rides(p) and p.has_meta("rides_from") and not p.has_meta("moved_to"), "...and rides on from there when it has come to rest")
		var a: Array = await shoved_on(kind, Vector3(-1.4, 0, 0.1), true, true)
		check(absf(a[0] - runs[0]) < 0.06 and absf(a[1] - runs[1]) < 0.06, "...a demon as a %s the same (%.2f m)" % [kind, a[0]])
		var at := sd(player.global_position).x
		await step(60)
		check(absf(ahead(at, sd(player.global_position).x) - Belt.SPEED) < 0.03, "...who rides on as well (%.2f m in a second)" % ahead(at, sd(player.global_position).x))
	# off the floor beside it, up onto it is too high; pushed on from its own end: a crate thrown on from above lands on it and rides
	map_with([["crate", -2.0, 2.2, 0.0]], 6.0, 6.0)
	await round_as("demon")
	var c: Node3D = main.props[0]
	c.global_position.y = 0.0
	await step(5)
	check(not rides(c), "a crate on the floor beside the belt doesn't ride")
	main.knock_prop(0, Vector3(0, 6.5, -3.4) * PropLib.shove_mass("crate"))
	await step(3)
	for i in 300:
		await step()
		if knock_of(c) == null:
			break
	check(rides(c) and absf(c.global_position.y - Belt.TOP) < 0.8, "...thrown up onto it, it does (%s)" % c.global_position)
	var was := sd(c.global_position).x
	await step(60)
	check(absf(ahead(was, sd(c.global_position).x) - Belt.SPEED) < 0.01, "...at the belt's speed")
	main.knock_prop(0, Vector3(0, 0, 5.0) * PropLib.shove_mass("crate"))
	await step(1)
	check(absf(ahead(was, sd(c.global_position).x) - Belt.SPEED * 1.02) < 0.05, "...and knocked again it starts from where it is by then")
	await step(200)
	check(not rides(c) and c.has_meta("moved_to") and c.global_position.y - float(c.get_meta("ground_offset")) < 0.05, "...off it: it lies on the floor beside it (%s, %s)" % [c.global_position, c.get_meta("ground_offset")])
	# in a cabin
	var wheel := the("big_wheel")
	var i := 0
	var pin: Vector3 = wheel._frame.global_transform * wheel.path.pin(i, wheel.own(clock))
	main._prop_rest_here(0, Transform3D(Basis(), Vector3(pin.x, pin.y - Wheel.HANG, pin.z)), PropLib.origin_height("crate", Basis()), clock)
	await step(30)
	check(rides(c), "a crate set down in a cabin rides there")
	main.knock_prop(0, Vector3(0.6, 0, 0) * PropLib.shove_mass("crate"))
	var low := 0.0
	for k in 120:
		await step()
		pin = wheel._frame.global_transform * wheel.path.pin(i, wheel.own(clock))
		low = maxf(low, absf(c.global_position.y - (pin.y - Wheel.HANG)))
	check(rides(c) and low < 0.03, "...and knocked there it slides over the cabin's floor as that goes up (%.0f mm off it at most)" % (low * 1000.0))


# Once round with the wheel and off its cabin onto the boarding deck, the real one and a disguise alike: what of the wheel it hung over on the
# way (the rings go by a cabin's open side, and are one body with the deck) is solid to it again.
func _off_the_wheel() -> void:
	var ended := []
	for as_us: bool in [false, true]:
		map_with([["crate", 9.0, 0.0, 0.0]], 6.0, 6.0)
		await round_as("demon")
		var w := the("big_wheel")
		await step(5)
		var i := 0   # (the lowest cabin)
		for k in w.path.count:
			if w.path.pin(k, w.own(clock)).y < w.path.pin(i, w.own(clock)).y:
				i = k
		var at := Transform3D(Basis(), w._frame.global_transform * (w.path.pin(i, w.own(clock)) + Vector3(0, -Wheel.HANG, 0.62)))
		var who: Node3D = player if as_us else main.props[0]
		if as_us:
			be("crate", at)
		else:
			main._prop_rest_here(0, at.translated(Vector3.UP * PropLib.origin_height("crate", Basis())), PropLib.origin_height("crate", Basis()), clock)
		await step(20)
		var up := false
		for k in 900:
			await step(1, 0.1)
			var pin: Vector3 = w.path.pin(i, w.own(clock))
			up = up or pin.y > w.path.axle()
			if up and pin.y < w.path.axle() and pin.x > -0.08:
				break
		if as_us:
			check(player.ride_at == clock and player._went_through.any(func(b) -> bool: return is_instance_valid(b) and w.is_ancestor_of(b)), "(a disguise in a cabin that has been round, past a ring)")
			main._shove_disguise(player, Vector3(0, 0, 3.4) * PropLib.shove_mass("crate"))
		else:
			main.knock_prop(0, Vector3(0, 0, 3.4) * PropLib.shove_mass("crate"))
		await step(240)
		# (its middle: the shove has it over on its side)
		ended.append(player.global_position + Vector3(0, 0.45, 0) if as_us else who.global_transform * Vector3(0, 0.45, 0))
	check(absf(ended[0].y - 0.45 - Wheel.FLOOR_Y) < 0.02 and ended[1].distance_to(ended[0]) < 0.05, "shoved off a cabin onto the boarding deck, a real crate and a disguise both lie on it, at the same spot (%s and %s)" % ended)
	player.unpossess()


# ---------------------------------------------------------------- goods on goods

const ON := 0.9   # (how high a crate is)

# How `who` stands to `what`: [across the ground, by how much higher], in its own turn.
func on_top(who: Node3D, what: Node3D) -> Vector3:
	return what.global_basis.orthonormalized().inverse() * (who.global_position - what.global_position)


# Two of the same stack on one belt, a real one on the first and a demon who looks like it on the second.
func _stacks() -> void:
	var wide := 20.0   # (no wall over the belt anywhere)
	# they ride as they were stacked, all the way round, with a lever pulled and a long frame on the way; thin and thick alike
	for s: Array in [["crate", "pot"], ["flour_sack", "books"]]:
		var h := PropLib.height(s[0])
		map_with([[s[0], -3.0, 0.0, 0.0], [s[1], -2.9, 0.1, 20.0, h], [s[0], 0.0, 0.0, 0.0], [s[1], 0.1, 0.1, 20.0, h]], wide, 6.0)
		await round_as("demon")
		await step(30)
		var g: Array = main.props.slice(0, 4)
		var stood := on_top(g[1], g[0])
		check(stood.distance_to(Vector3(0.1, h, 0.1)) < 0.001 and rides(g[1]) and rides(g[3]), "%s on a %s ride with it as the map has them (%s)" % [s[1], s[0], stood])
		player.global_position = g[3].global_position + Vector3(0, 0, 1.5)
		main._authority_possess(player, 1, 3)
		var off := [0.0, 0.0]
		var turned := 0.0
		for i in int(the("conveyor_belt").path.loop() / Belt.SPEED * 60.0) + 60:
			if i in [300, 420]:
				PowerLinks.host_fire(trigger("lever"))
			await step(1, 0.25 if i % 200 == 150 else DT)
			off[0] = maxf(off[0], on_top(g[1], g[0]).distance_to(stood))
			off[1] = maxf(off[1], on_top(player, g[2]).distance_to(stood))
			turned = maxf(turned, absf(wrapf((player.shown_yaw() - g[2].global_rotation.y) - (g[1].global_rotation.y - g[0].global_rotation.y), -PI, PI)))
		check(off[0] < 0.002 and off[1] < 0.012 and rad_to_deg(turned) < 0.3 and player.ride_at == clock, "...once round: the real one %.1f mm off its place at most, a demon who became the other %.1f mm (%.2f deg)" % [off[0] * 1000.0, off[1] * 1000.0, rad_to_deg(turned)])
		player.unpossess()
	# knocked up onto a riding crate it stays there and rides on; so does a demon
	map_with([["crate", -3.0, 0.0, 0.0], ["crate", 0.0, 0.0, 0.0], ["pot", 9.0, 0.0, 0.0]], wide, 6.0)
	await round_as("demon")
	await step(330)
	var c: Array = main.props.slice(0, 3)
	be("pot", c[1].global_transform.translated_local(Vector3(0.1, ON + 0.1, 0)))
	await step(1)   # (it is in the air now)
	c[2].global_transform = c[0].global_transform.translated_local(on_top(player, c[1]))
	c[2].set_meta("ground_offset", 0.0)
	main.knock_prop(2, Vector3(0, 0.5, 0))
	main._shove_disguise(player, Vector3(0, 0.5, 0))
	await step(120)
	var both := [on_top(c[2], c[0]), on_top(player, c[1])]
	check(rides(c[2]) and player.ride_at == clock and absf(both[0].y - ON) < 0.01 and both[0].distance_to(both[1]) < 0.02, "a pot that lands on a riding crate stays on it and rides on, a real one as a demon (%s and %s)" % both)
	await step(300)
	check(on_top(c[2], c[0]).distance_to(both[0]) < 0.001 and on_top(player, c[1]).distance_to(both[1]) < 0.004, "...round the bend as well")
	# somebody who joins has it on its crate too
	var told: Array = main.prop_state()
	var was: Vector3 = c[2].global_position
	var belt := the("conveyor_belt")
	belt._riders.erase(c[2].get_instance_id())
	c[2].remove_meta("rides_from")
	c[2].global_position = Vector3(-8, 0, 8)
	main.apply_prop_state([], told[1])
	await step(1)
	check(rides(c[2]) and c[2].global_position.distance_to(was) < Belt.SPEED * DT * 1.5 and on_top(c[2], c[0]).distance_to(both[0]) < 0.001, "...and for somebody who joins it is there")
	player.unpossess()
	# all of that on a belt that stands, and then somebody pulls the lever
	map_with([["crate", -4.0, 0.0, 0.0], ["pot", -4.0, 0.0, 0.0, ON], ["crate", -2.0, 0.0, 0.0], ["pot", 9.0, 0.0, 0.0], ["crate", 0.0, 0.0, 0.0], ["pot", 0.0, 0.0, 0.0, ON]], wide, 6.0, true)
	await round_as("demon")
	await step(330)
	var p: Array = main.props.slice(0, 6)
	var stands := {}
	p[3].global_transform = p[2].global_transform.translated_local(Vector3(0, ON + 0.2, 0))
	main.knock_prop(3, Vector3(0, 0.5, 0))
	player.global_position = p[5].global_position + Vector3(0, 0, 1.5)
	main._authority_possess(player, 1, 5)
	await step(120)
	for pair: Array in [[p[1], p[0]], [p[3], p[2]], [player, p[4]]]:
		stands[pair[0]] = on_top(pair[0], pair[1])
	PowerLinks.host_fire(trigger("lever"))
	await step(400)
	var strayed := [[p[1], p[0]], [p[3], p[2]], [player, p[4]]].map(func(x: Array) -> float: return on_top(x[0], x[1]).distance_to(stands[x[0]]) * 1000.0)
	check(p[0].global_position.distance_to(Vector3(-4, Belt.TOP, Belt.BEND)) > 3.0 and strayed.max() < 4.0 and absf((stands[p[3]] as Vector3).y - ON) < 0.01,
			"on a belt that stood still, then the lever: a pot on a crate from the map, one knocked onto it and a demon who is one all go with theirs (%.1f, %.1f and %.1f mm off)" % strayed)
	player.unpossess()
	# the lower one is shoved away: what stood on it comes down on the belt and rides on, both alike
	var ends := []
	for as_us: bool in [false, true]:
		map_with([["crate", 0.0, 0.0, 0.0], ["pot", 0.0, 0.0, 0.0, ON]], 1.2, 0.8)
		await round_as("demon")
		if as_us:
			player.global_position = main.props[1].global_position + Vector3(0, 0, 1.5)
			main._authority_possess(player, 1, 1)
		ends.append(await _comes_down(player if as_us else main.props[1], true))
	check(ends.all(func(e: Array) -> bool: return e[0] > 0.0 and e[2]) and absf(ends[0][0] - ends[1][0]) < 0.12 and absf(ends[0][1] - ends[1][1]) < 0.12,
			"a crate shoved off at a hatch with a pot on it: that falls onto the belt and rides on (%.2f s, %.2f m), a demon as one just so (%.2f s, %.2f m)" % [ends[0][0], ends[0][1], ends[1][0], ends[1][1]])
	# the lower one goes through a hatch that the upper one, on top of it, doesn't
	ends.clear()
	for as_us: bool in [false, true]:
		map_with([["flour_sack", 0.0, 0.0, 0.0], ["crate", 0.0, 0.0, 0.0, 0.16]], 1.2, 1.0)
		await round_as("demon")
		if as_us:
			player.global_position = main.props[1].global_position + Vector3(0, 0, 1.5)
			main._authority_possess(player, 1, 1)
		ends.append(await _comes_down(player if as_us else main.props[1], false))
	check(ends.all(func(e: Array) -> bool: return e[0] > 0.0) and absf(ends[0][0] - ends[1][0]) < 0.12 and absf(ends[0][1] - ends[1][1]) < 0.12,
			"what is on top too high for a hatch comes down there (%.2f s, %.2f m), a demon as one just so (%.2f s, %.2f m)" % [ends[0][0], ends[0][1], ends[1][0], ends[1][1]])
	# somebody becomes the lower one
	map_with([["crate", -3.0, 0.0, 0.0], ["pot", -3.0, 0.0, 0.0, ON]], wide, 6.0)
	await round_as("demon")
	await step(60)
	player.global_position = main.props[0].global_position + Vector3(0, 0, 1.5)
	main._authority_possess(player, 1, 0)
	await step(90)
	check(rides(main.props[1]) and absf(main.props[1].global_position.y - Belt.TOP) < 0.02, "somebody becomes the crate under a pot: that comes down and rides on")
	player.unpossess()
	# in a cabin
	map_with([["crate", 9.0, 0.0, 0.0], ["pot", 9.0, 2.0, 0.0]], wide, 6.0)
	await round_as("demon")
	await step(5)
	var wheel := the("big_wheel")
	var pin: Vector3 = wheel._frame.global_transform * wheel.path.pin(2, wheel.own(clock))
	main._prop_rest_here(0, Transform3D(Basis(), pin + Vector3(0, -Wheel.HANG, 0)), 0.0, clock)
	main._prop_rest_here(1, Transform3D(Basis(), pin + Vector3(0.1, -Wheel.HANG + ON, 0)), 0.0, clock)
	await step(400)
	check(on_top(main.props[1], main.props[0]).distance_to(Vector3(0.1, ON, 0)) < 0.001, "...in a cabin as well (%s)" % on_top(main.props[1], main.props[0]))
	# in our own body on a crate that rides
	map_with([["crate", -3.0, 0.0, 0.0]], wide, 6.0)
	await round_as("demon")
	await step(30)
	player.unpossess()
	player.teleport_to(main.props[0].global_position + Vector3(0, ON, 0))
	await step(30)
	stood_at = on_top(player, main.props[0])
	await step(300)
	check(player.ride_at == clock and on_top(player, main.props[0]).distance_to(stood_at) < 0.01, "who stands on a crate on the belt goes with it (%.0f mm off)" % (on_top(player, main.props[0]).distance_to(stood_at) * 1000.0))
	# ...and on somebody who looks like one: how it goes under their feet must not tell anybody
	var them = load("res://scripts/remote_player.gd").new()
	main.add_child(them)
	var spot: Vector3 = main.props[0].to_local(player.global_position)
	var other := on_belt(sd(main.props[0].global_position).x + 3.0)
	other.basis = other.basis.orthonormalized()
	for i in 3:
		them.apply_state(other.origin, other.basis.get_euler().y, "crate", "demon", -1.0, clock)
		await step(1)
		other = Transform3D(Basis(Vector3.UP, them.global_rotation.y), them.global_position)
	player.teleport_to(them.to_global(spot))
	await step(30)
	stood_at = on_top(player, them)
	var was_at: Vector3 = them.global_position
	for i in 300:
		if i % 2 == 0:
			them.apply_state(them.global_position, them.global_rotation.y, "crate", "demon", -1.0, clock)
		await step(1)
	check(them.global_position.distance_to(was_at) > 2.0 and player.ride_at == clock and on_top(player, them).distance_to(stood_at) < 0.01,
			"...on a demon who looks like one just so (%.0f mm off after %.1f m)" % [on_top(player, them).distance_to(stood_at) * 1000.0, them.global_position.distance_to(was_at)])
	them.queue_free()


var stood_at := Vector3.ZERO

# A practice demon (they stay where they are: they get on the belt when something shoves them there).
func _bot() -> void:
	map_with([["crate", -3.0, 0.0, 0.0], ["crate", 9.0, 0.0, 0.0]], 1.2, 0.8)
	await round_as("angel")
	for b in get_nodes_in_group("demon"):
		b.queue_free()
	await step(30)
	var real: Node3D = main.props[1]
	real.global_transform = on_belt(sd(main.props[0].global_position).x + 1.2).translated(Vector3.UP * 0.1)
	main.knock_prop(1, Vector3(0, 0.5, 0))
	main._spawn_bot("crate", on_belt(sd(main.props[0].global_position).x - 1.2).origin + Vector3.UP * 0.1)
	var bot: Node3D = get_nodes_in_group("demon").filter(func(b: Node) -> bool: return not b.is_queued_for_deletion())[0]
	bot.rotation.y = 0.0
	main._shove_disguise(bot, Vector3(0, 0.5, 0))
	await step(40)
	var apart := ahead(sd(bot.global_position).x, sd(real.global_position).x)
	await step(45)
	check(rides(bot) and absf(ahead(sd(bot.global_position).x, sd(real.global_position).x) - apart) < 0.001 and absf(apart - 2.4) < 0.01, "a practice demon that a shove sets on the belt rides on it as a real crate does (%.1f mm)" % ((apart - 2.4) * 1000.0))
	var off := false
	for i in 600:
		await step()
		off = off or absf(sd(bot.global_position).y) > Belt.HALF and knock_of(bot) == null
	check(off and absf((bot.global_transform * Vector3(0, ON * 0.5, 0)).y - ON * 0.5) < 0.02, "...and is shoved off it at a hatch that it doesn't fit through")
	bot.queue_free()

# When it is down on the belt (s after what it stood on, the first prop, was shoved away, if it was), how far along the belt it is from the
# hatch then; and does it ride a second later?
func _comes_down(who: Node3D, shoved: bool) -> Array:
	var there: float = sd(AT + Vector3(2, 0, Belt.BEND)).x
	var since := clock
	for i in 600:
		await step()
		if shoved and rides(main.props[0]):
			since = clock
		if who.global_position.y - (float(who.get_meta("ground_offset", 0.0)) if who != player else 0.0) < Belt.TOP + 0.06:
			var at := ahead(there, sd(who.global_position).x)
			await step(60)
			return [clock - 60 * DT - since, at, player.ride_at == clock if who == player else rides(who)]
	return [-1.0, 0.0, false]


# ---------------------------------------------------------------- over the edge of it

# Too big for the hatch, it is pushed off: wherever on the belt it stood, it ends up lying on the ground beside it, and not with one end on
# the rail and the rest in the air; a demon who looks like it at the very spot where the real one does.
func _over_the_edge() -> void:
	for kind: String in ["lamp", "crate", "barrel", "server_rack"]:
		var h := PropLib.height(kind)
		map_with([[kind, 1.2, 0.0, 0.0]], 1.2, minf(h - 0.1, 1.3))
		await round_as("demon")
		await step(330)   # (the last look at what hangs, 5 s into the round, is past)
		var real: Node3D = main.props[0]
		for d: float in [-0.35, -0.28, -0.2, 0.0, 0.35] if kind == "lamp" else [-0.35, 0.2]:
			var at := on_belt(sd(AT + Vector3(0.9, 0, Belt.BEND)).x, d)
			var ends := []
			for as_us: bool in [false, true]:
				if as_us:
					real.set_meta("moved_to", Vector3(0, -50, 0))
					real.global_position.y = -50.0
					be(kind, at)
				else:
					player.unpossess()
					player.teleport_to(Vector3(0, 0, 15))
					main._prop_rest_here(0, at, 0.0, clock)
				var shoved := false
				for i in 600:
					await step()
					var goes: bool = player._shove != null if as_us else knock_of(real) != null
					if shoved and not goes:
						break
					shoved = shoved or goes
				await step(75)   # (past the second that its knock.gd stays)
				var lies: Transform3D = player.global_transform * (player.prop_pose() as Transform3D) if as_us else real.global_transform
				ends.append([lies * Vector3(0, h * 0.5, 0), lies.basis.orthonormalized()])
			var low: Array = ends.map(func(e: Array) -> float: return e[0].y - PropLib.half_tall(kind, e[1]))
			var foot: float = ends[0][0].z - AT.z - Belt.BEND - Belt.EDGE - PropLib.half_tall(kind, Basis(Vector3.RIGHT, PI * 0.5) * ends[0][1])
			check(low.all(func(y: float) -> bool: return absf(y) < 0.01) and foot > -0.01 and (ends[0][0] as Vector3).distance_to(ends[1][0]) < 0.03 and (ends[0][1].y as Vector3).angle_to(ends[1][1].y) < 0.02,
					"a %s pushed off from %.2f m beside the middle line lies on the ground clear of the belt (%.2f m), a demon as one on the same spot (%.1f mm off)" % [kind, d, foot, (ends[0][0] as Vector3).distance_to(ends[1][0]) * 1000.0])
	player.unpossess()


# Several too big for the same hatch, one after another, a demon among them: each on the ground, and none in another.
func _off_one_after_another() -> void:
	for kind: String in ["crate", "lamp"]:
		var h := PropLib.height(kind)
		var goods := []
		for i in 4:
			goods.append([kind, 0.6 - i * 1.3, [0.0, 0.1, -0.2, 0.2][i], 0.0])
		map_with(goods, 1.2, minf(h - 0.1, 1.3))
		await round_as("demon")
		player.global_position = main.props[1].global_position + Vector3(0, 0, 3.0)
		main._authority_possess(player, 1, 1)
		await step(780)
		var all: Array = [main.props[0], player, main.props[2], main.props[3]]
		var solid := []
		for who in all:
			solid.append(player.solid_shape() if who == player else PropLib.solid_shape(kind, who.global_transform, Transform3D.IDENTITY))
		var inside := 0
		var low := []
		for i in 4:
			low.append(snappedf(solid[i][1].origin.y - PropLib.half_tall(kind, solid[i][1].basis), 0.01))
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = BoxShape3D.new()
			q.shape.size = PropLib.dims(kind) - Vector3.ONE * 0.16
			q.transform = solid[i][1]
			q.exclude = [all[i].get_rid()]
			for hit in main.get_world_3d().direct_space_state.intersect_shape(q, 16):
				inside += 1 if hit["collider"] in all else 0
		check(inside == 0 and low.all(func(y: float) -> bool: return absf(y) < 0.03) and all.all(func(w: Node3D) -> bool: return off_belt(w.global_position)),
				"four of a kind too big for one hatch (%s), a demon among them: each comes to lie on the ground, none in another (%d in others, %s m up, %s from the middle line)" % [kind, inside, low, all.map(func(w: Node3D) -> float: return snappedf(sd(w.global_position).y, 0.1))])
		player.unpossess()


# ---------------------------------------------------------------- a demon's decoy

# Our minion, looking like `kind` ("": like us), its foot at `xf`, and in no mood to walk about.
func decoy(kind: String, xf: Transform3D) -> Node3D:
	main._spawn_my_minion(xf.origin, PropLib.type_names().find(kind))
	var m: Node3D = player.minion
	m.global_transform = Transform3D(Basis(Vector3.UP, xf.basis.get_euler().y), xf.origin)
	m._fidget_timer = INF
	m.life = INF
	return m


# Where a decoy's middle is, and how it is turned, as it is drawn.
func drawn(m: Node3D) -> Transform3D:
	return m.solid_shape()[1] if m.has_method("solid_shape") else m.global_transform.translated_local(Vector3(0, PropLib.height(m.form) * 0.5, 0))


func _decoys() -> void:
	# among goods: round the bend, past long frames, with a crate set down half in it (goods go through each other there)
	map_with([["crate", -2.0, 0.1, 15.0], ["crate", 9.0, 0.0, 0.0]], 6.0, 6.0)
	await round_as("demon")
	player.global_position = Vector3(-9, 0, 9)
	await step(40)
	var real: Node3D = main.props[0]
	var h := PropLib.height("crate")
	var s: float = sd(real.global_position).x
	var m := decoy("crate", on_belt(s - 1.5, 0.1, deg_to_rad(15.0)))
	await step(30)
	var gap := ahead(sd(m.global_position).x, sd(real.global_position).x)
	main._prop_rest_here(1, on_belt(sd(m.global_position).x - 0.5, 0.2).translated(Vector3.UP * PropLib.origin_height("crate", Basis())), PropLib.origin_height("crate", Basis()), clock)
	var off := [0.0, 0.0]
	for i in 240:
		await step(1, 0.5 if i in [100, 200] else DT)
		var mine := sd(m.global_position)
		var its := sd(real.global_position)
		off[0] = maxf(off[0], Vector2(ahead(mine.x, its.x) - gap, mine.y - its.y).length())
		var r := the("conveyor_belt")
		off[1] = maxf(off[1], absf(wrapf(m.global_rotation.y - r.path.yaw(mine.x) - real.global_rotation.y + r.path.yaw(its.x), -PI, PI)))
	check(absf(gap - 1.5) < 0.02 and off[0] < 0.004 and rides(main.props[1]) and m.get("ride_at") == clock, "a decoy that looks like a crate rides as the real one in front of it does (%.2f m behind it, %.1f mm off at most)" % [gap, off[0] * 1000.0])
	check(off[1] < 0.004, "...turned as it is (%.2f deg off)" % rad_to_deg(off[1]))
	# somebody standing on it goes along
	player.global_position = m.global_position + Vector3.UP * (h + 0.02)
	await step(10)
	var stood_at := on_top(player, m)
	await step(120)
	check(player.ride_at == clock and on_top(player, m).distance_to(stood_at) < 0.01, "...and takes whoever stands on it along (%.0f mm off)" % (on_top(player, m).distance_to(stood_at) * 1000.0))
	player.global_position = Vector3(-9, 0, 9)
	# it can still walk off
	m.walk_to(m.global_position + the("conveyor_belt").outward(m.global_position) * 2.5)
	await step(90)
	check(off_belt(m.global_position) and m.global_position.y < 0.02 and m.get("ride_at") == -1.0, "...and walks off it when it is sent somewhere")
	# at a hatch it doesn't fit through: off it by the same push, to the same place
	for kind: String in ["crate", "lamp"]:
		h = PropLib.height(kind)
		var ends := []
		for as_decoy: bool in [false, true]:
			map_with([[kind, 0.2, 0.0, 0.0]], 1.2, minf(h - 0.1, 1.3))
			await round_as("demon")
			player.global_position = Vector3(-9, 0, 9)
			var who: Node3D = main.props[0]
			if as_decoy:
				await step(5)
				var at := on_belt(sd(who.global_position).x)
				who.set_meta("moved_to", Vector3(0, -50, 0))
				who.global_position.y = -50.0
				who = decoy(kind, at)
			var held := 0.0
			var gone := -1.0
			for i in 420:
				await step()
				held += DT if not off_belt(who.global_position) and gone < 0.0 and ahead(sd(who.global_position).x, sd(AT + Vector3(2, 0, Belt.BEND)).x) < 0.75 else 0.0
				if gone < 0.0 and off_belt(who.global_position):
					gone = held
			ends.append([drawn(who) if as_decoy else who.global_transform * Transform3D(Basis(), Vector3(0, h * 0.5, 0)), gone])
		var low: Array = ends.map(func(e: Array) -> float: return e[0].origin.y - PropLib.half_tall(kind, e[0].basis))
		check(ends[0][1] > 0.0 and ends[1][1] > 0.0 and absf(ends[0][1] - ends[1][1]) < main.PUSH_OFF_SPREAD + 0.15 and low.all(func(y: float) -> bool: return absf(y) < 0.02)
				and (ends[0][0].origin as Vector3).distance_to(ends[1][0].origin) < 0.04 and (ends[0][0].basis.y as Vector3).angle_to(ends[1][0].basis.y) < 0.03,
				"a decoy %s is held at a hatch it is too big for, and shoved off there just as the real one: after %.2f and %.2f s, %.0f mm apart" % [kind, ends[1][1], ends[0][1], (ends[0][0].origin as Vector3).distance_to(ends[1][0].origin) * 1000.0])
	# ...and stands up again as it goes on
	m = player.minion
	m.walk_to(m.global_position + Vector3(0, 0, 3.0))
	await step(80)
	check(drawn(m).basis.y.y > 0.99 and absf(drawn(m).origin.y - h * 0.5) < 0.03, "...and is up again as it goes on")
	# in our own body it rides as we do, and beside a hatch it ends up on the ground
	map_with([["crate", 9.0, 0.0, 0.0]], 1.2, 0.8)
	await round_as("demon")
	player.global_position = Vector3(-9, 0, 9)
	var from := sd(AT + Vector3(-2.0, 0, Belt.BEND)).x
	m = decoy("", on_belt(from))
	await step(20)
	var a: float = sd(m.global_position).x
	await step(60)
	check(absf(ahead(a, sd(m.global_position).x) - Belt.SPEED) < 0.01, "a decoy of our own body stands on the belt and goes with it (%.2f m in a second)" % ahead(a, sd(m.global_position).x))
	await step(420)
	check(off_belt(m.global_position) and m.global_position.y < 0.02 and m.global_position.x < 1.95, "...and at a hatch it doesn't fit through it is slid off, down beside it (%s)" % m.global_position.snapped(Vector3.ONE * 0.01))
	# in a cabin
	for kind: String in ["crate", ""]:
		var w := the("big_wheel")
		var i := 0
		for k in w.path.count:
			if w.path.pin(k, w.own(clock)).y < w.path.pin(i, w.own(clock)).y:
				i = k
		var floor_now := func() -> Vector3: return w._frame.global_transform * (w.path.pin(i, w.own(clock)) as Vector3) + Vector3.DOWN * Wheel.HANG
		m = decoy(kind, Transform3D(Basis(), floor_now.call() + Vector3(0, 0.005, 0.1)))
		await step(20)
		var stood: Vector3 = m.global_position - floor_now.call()
		var worst := 0.0
		var top := 0.0
		for k in 1500:
			await step()
			worst = maxf(worst, (m.global_position - floor_now.call() - stood).length())
			top = maxf(top, m.global_position.y)
		check(worst < 0.01 and top > 4.0, "a decoy %s rides in a cabin of the wheel, up to %.1f m (%.1f mm off)" % ["crate" if kind != "" else "of our own body", top, worst * 1000.0])
	# the carousel doesn't take one along, as ever
	m.pop()


# ---------------------------------------------------------------- what the others hear of it

func _others_hear() -> void:
	map_with([["crate", -2.0, 0.0, 0.0], ["pot", 0.0, 0.0, 0.0], ["pot", 9.0, 0.0, 0.0]], 6.0, 6.0)
	await round_as("demon")
	await step(60)
	main.knock_prop(0, Vector3(-1.0, 0, 0) * PropLib.shove_mass("crate"))
	main.knock_prop(2, Vector3(0.5, 0, 0) * PropLib.shove_mass("pot"))
	await step(200)
	var c: Node3D = main.props[0]
	var told: Array = main.prop_state()
	var row: Array = told[1].filter(func(m: Array) -> bool: return m[0] == 0)[0] if not told[1].filter(func(m: Array) -> bool: return m[0] == 0).is_empty() else []
	check(row.size() == 5 and row[4] == clock and (row[1] as Vector3).distance_to(c.global_position) < 0.001, "someone who joins is told where a crate that was knocked about rides now, and when that was (%d rows)" % told[1].size())
	check(told[1].all(func(m: Array) -> bool: return m[0] != 1) and told[1].any(func(m: Array) -> bool: return m[0] == 2 and m.size() == 4), "...not of the one that rides where the map had it, and the one on the floor as ever")
	# (the joiner: as the map has it, and 0.4 s later)
	await step(24)
	var here := c.global_transform
	the("conveyor_belt")._riders.erase(c.get_instance_id())
	c.remove_meta("rides_from")
	main._stop_knock(c)
	c.global_position = Vector3(-8, 0, 8)
	main.apply_prop_state([], told[1])
	await step(1)
	var far := ahead(sd(here.origin).x, sd(c.global_position).x) - Belt.SPEED * DT
	check(rides(c) and absf(far) < 0.001 and (c.global_basis * here.basis.inverse()).get_rotation_quaternion().get_angle() < 0.02, "...and has it where it is by now (%.2f mm off)" % (far * 1000.0))
	# (the lever was pulled twice before the joiner came: he hears of that a second after the goods)
	PowerLinks.host_fire(trigger("lever"))
	await step(120)
	PowerLinks.host_fire(trigger("lever"))
	await step(90)
	told = main.prop_state()
	var levers: Array = PowerLinks.states()
	var zero: float = Rides.round_zero
	var belt := the("conveyor_belt")
	belt._riders.erase(c.get_instance_id())
	c.remove_meta("rides_from")
	main._stop_knock(c)
	PowerLinks.round_start(main)
	Rides.round_begins(self, zero)
	main.apply_prop_state([], told[1])
	await step(60)
	PowerLinks.apply_states(levers)
	await step(60)
	row = told[1].filter(func(m: Array) -> bool: return m[0] == 0)[0]
	far = ahead(sd(row[1]).x, sd(c.global_position).x) - Belt.SPEED * (clock - float(row[4]))
	check(rides(c) and absf(far) < 0.001, "...the same when the belt had stood still for a while before that, and he hears of it later (%.2f mm off)" % (far * 1000.0))
	# the host's word on where it came to rest, 0.12 s late, and a little off from what this screen made of it
	var said := Transform3D(c.global_basis, c.global_position + Vector3(0.05, 0, 0.04))
	var at := clock
	await step(7)
	var before := c.global_position
	main._prop_rest_here(0, said, c.get_meta("ground_offset"), at)
	await step(1)
	check(c.global_position.distance_to(before) < 0.03, "the host's word on where it came to rest makes it glide there, not jump (%.0f mm)" % (c.global_position.distance_to(before) * 1000.0))
	await step(30)
	check(absf(ahead(sd(said.origin).x, sd(c.global_position).x) - Belt.SPEED * (clock - at)) < 0.002 and absf(sd(c.global_position).y - sd(said.origin).y) < 0.002, "...and there it is, as late as the word came")
	# pulled about by an orb: let go on the belt, they ride
	main._prop_rest_here(0, on_belt(9.0), PropLib.origin_height("crate", Basis()), clock)
	await step(60)
	c.set_meta("test", true)
	main.broadcast_fx("vortex", [c.global_position + Vector3(0.6, 0.2, 0.2), false, 1])
	await step(30)
	check(not rides(c), "an orb pulls it off")
	for i in 300:
		await step()
		if rides(c):
			break
	var let_go := sd(c.global_position)
	await step(30)
	check(rides(c) and absf(let_go.y) < Belt.HALF and absf(ahead(let_go.x, sd(c.global_position).x) - Belt.SPEED * 0.5) < 0.005, "...and what it lets go of over the belt rides on (%.2f m in half a second)" % ahead(let_go.x, sd(c.global_position).x))


# An orb beside the belt pulls goods off it: they lie on the ground there, as whoever is hiding does whom it has pulled about, and everybody
# is told the same place.
func _pulled_off() -> void:
	for kind: String in ["pot", "crate"]:
		map_with([[kind, -1.5, 0.0, 0.0], ["crate", 9.0, 0.0, 0.0]], 6.0, 6.0)
		await round_as("demon")
		await step(330)   # (past the looks at the start of a round: main._settle_props)
		var p: Node3D = main.props[0]
		main.broadcast_fx("vortex", [p.global_position + the("conveyor_belt").outward(p.global_position) * 2.4 + Vector3.DOWN * 0.3, false, 1])
		await step(30)
		check(not rides(p), "(an orb beside the belt has a %s)" % kind)
		await step(480)
		var foot: float = p.global_position.y - PropLib.origin_height(kind, p.global_basis)
		check(not rides(p) and off_belt(p.global_position) and absf(foot) < 0.08, "a %s that an orb has pulled off the belt lies on the ground beside it (%.2f m over it)" % [kind, foot])
		var row: Array = main.prop_state()[1].filter(func(m: Array) -> bool: return m[0] == 0)
		check(row.size() == 1 and (row[0][1] as Vector3).distance_to(p.global_position) < 0.001, "...and that is where somebody who joins has it")


# ---------------------------------------------------------------- somebody becomes one of the goods

func _taken_over() -> void:
	map_with([["crate", -2.0, 0.1, 15.0], ["crate", -0.6, 0.1, 15.0]], 6.0, 6.0)
	await round_as("demon")
	await step(40)
	var p: Node3D = main.props[0]
	var other: Node3D = main.props[1]
	var gap: Vector3 = other.global_position - p.global_position
	player.global_position = p.global_position + Vector3(0, 0, 2.0)
	main._authority_possess(player, 1, 0)
	await step(1)
	check(player.possessed_type == "crate" and (other.global_position - player.global_position).distance_to(gap) < 0.012, "a crate on the belt that somebody becomes is where it was among the goods (%.1f mm)" % ((other.global_position - player.global_position).distance_to(gap) * 1000.0))
	var first: Vector3 = other.global_position - player.global_position
	var worst := 0.0
	for i in 60:
		await step()
		worst = maxf(worst, (other.global_position - player.global_position).distance_to(first))
	check(worst < 0.002, "...and rides on with them without a pause (%.1f mm)" % (worst * 1000.0))
	main.authority_release(1, player.global_position, player.shown_yaw())
	player.unpossess()
	player.global_position = Vector3(0, 1, 9)
	first = other.global_position - p.global_position
	await step(60)
	check(p.visible and (other.global_position - p.global_position).distance_to(first) < 0.002 and not off_belt(p.global_position), "...and what is left of it, when they go, fades away riding too")
