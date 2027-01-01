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
	var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("--only="))   # (--only=_stacks,_decoys: just those)
	for part: Callable in [_starts, _again_while_riding, _levers, _too_big, _over_a_deck, _left_on_the_rail, _host_on_the_rail, _knocked, _off_the_wheel, _stacks, _bot, _over_the_edge, _off_one_after_another, _one_onto_another, _many_waiting,
			_fair_turns, _belt_stops, _falls_alike, _on_looks, _on_theirs, _decoys, _others_hear, _joins_a_stack, _pulled_off, _pulled_as_a_stack, _taken_over]:
		if only.is_empty() or String(part.get_method()) in only[0].trim_prefix("--only=").split(","):
			await part.call()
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
	map_with([["server_rack", 0.6, 0.0, 0.0], ["stand_mixer", -2.1, 0.0, 90.0], ["pot", -3.5, 0.0, 0.0]])
	await round_as("demon")
	var goods: Array = main.props.slice(0, 3)
	var there: float = sd(AT + Vector3(2, 0, Belt.BEND)).x
	var came := [-1.0, -1.0]
	var pushed := [-1.0, -1.0]
	var off := [-1.0, -1.0]
	var ways := [0, 0]   # how many ways were no good (no room there), a look, a twentieth of a second, each
	for i in 540:
		await step()
		for h: Array in the("conveyor_belt").held_props():
			var k: int = goods.find(h[0])
			if k in [0, 1] and came[k] < 0.0:
				came[k] = clock - h[1]
		for k in 2:
			var knock: Node = goods[k].get_node_or_null("Knock")
			if pushed[k] < 0.0 and main._pushed_off.has(goods[k].get_instance_id()):
				ways[k] = maxi(ways[k], int(main._pushed_off[goods[k].get_instance_id()][3]))
			if pushed[k] < 0.0 and came[k] >= 0.0 and knock != null and knock.is_physics_processing():
				pushed[k] = clock - came[k]
			if off[k] < 0.0 and off_belt(goods[k].global_position):
				off[k] = clock - came[k]
	for k in 2:
		check(pushed[k] >= main.PUSH_OFF_AFTER and pushed[k] < main.PUSH_OFF_AFTER + main.PUSH_OFF_SPREAD + 0.1 + 0.05 * ways[k] and off[k] > 0.0 and off[k] < 2.0 and off_belt(goods[k].global_position),
				"a %s too tall for the hatch is shoved off sideways after %.2f s (%d ways were no good), and off it is after %.2f s" % [["server_rack", "stand_mixer"][k], pushed[k], ways[k], off[k]])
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


# With a merry-go-round right under the hatch. (Dec 27: that was asked how far it is to the edge of its belt, an error each time, and whoever waited up on
# the belt was never shoved off.)
func _over_a_deck() -> void:
	map_with([], 1.2, 0.8)
	await round_as("demon")
	var there: float = sd(AT + Vector3(2, 0, Belt.BEND)).x
	var deck: Node3D = load("res://scripts/hollow_buildings.gd").make("merry_go_round", 0)
	deck.scale = Vector3.ONE * 0.5
	deck.position = AT + Vector3(1.4, 0, Belt.BEND)
	main.world_root.add_child(deck)
	main.world_root.move_child(deck, 0)   # (the first to be asked)
	await step(5)
	be("crate", on_belt(there - 1.4))
	var asked := 0
	var waited := 0.0
	var gone := -1.0
	for i in 300:
		await step()
		asked = maxi(asked, main._held_disguises(deck).size())
		waited = maxf(waited, player.ride_held)
		if gone < 0.0 and off_belt(player.global_position):
			gone = i * DT
	check(asked == 0 and waited > main.PUSH_OFF_AFTER and gone > 0.0 and off_belt(player.global_position), "with a merry-go-round right under the hatch a demon as a crate is shoved off the belt as ever (he waited %.2f s, off after %.2f s; the merry-go-round had %d waiting)" % [waited, gone, asked])
	player.unpossess()
	deck.free()


# How long it waits to be pushed off hangs on which it is (main._spread) and on how often it has been already: as often as gives it that share of the most.
func waits(who: Node3D, share: float) -> void:
	var best := [2.0, 0]
	for n in 400:
		main._pushed_off[who.get_instance_id()] = [n, 0, 0.0, 0, -INF, Vector3.ZERO, false, INF]
		var off: float = absf(main._spread(who) / main.PUSH_OFF_SPREAD - share)
		if off < best[0]:
			best = [off, n]
	main._pushed_off[who.get_instance_id()] = [best[1], 0, 0.0, 0, -INF, Vector3.ZERO, false, INF]


# Pushed into what came up beside it, one stayed on the rail with that, for good (Dec 26: 1 time in 8, by how long the first had waited). A rail
# doesn't carry what lies on it, and that isn't past it either.
func _left_on_the_rail() -> void:
	for demon: int in [-1, 0, 1]:
		var ends := []
		for share: float in [0.85, 0.92, 0.99]:
			map_with([["crate", 0.0, -0.6, 0.0], ["crate", -1.6, 0.6, 0.0]], 6.0, 0.8)
			await round_as("demon")
			var both: Array = main.props.slice(0, 2)
			if demon >= 0:
				player.global_position = both[demon].global_position + Vector3(0, 0, 3.0)
				main._authority_possess(player, 1, demon)
				both[demon] = player
			waits(both[0], share)
			waits(both[1], 0.3)
			await step(480)
			for who: Node3D in both:
				var solid: Array = main._solid_of(who)
				ends.append([sd(solid[1].origin).y, solid[1].origin.y - PropLib.half_tall("crate", solid[1].basis)])
		check(ends.all(func(e: Array) -> bool: return e[0] > Belt.EDGE + 0.1 and e[1] < 0.05), "two crates that got in each other's way at a hatch%s: on the floor beside it, both (%s m from its middle)"
				% [["", ", the first a demon", ", the second a demon"][demon + 1], ends.map(func(e: Array) -> float: return snappedf(e[0], 0.01))])
	player.unpossess()
	# by itself, with its middle on the rail: how long does it lie there? In front of a hatch things have been pushed off at, and further along
	map_with([["crate", -3.0, 0.0, 0.0], ["crate", -3.0, 0.0, 0.0, 1.0]], 6.0, 0.8)
	await round_as("demon")
	var belt := the("conveyor_belt")
	var there: float = sd(AT + Vector3(2, 0, Belt.BEND)).x
	var c: Node3D = main.props[0]
	var far: Node3D = main.props[1]
	var lift: float = PropLib.origin_height("crate", Basis())
	var rail := func(s: float) -> Transform3D: return on_belt(s, 0.75).translated(Vector3.UP * (lift - Belt.LIP))
	main._prop_rest_here(1, rail.call(there - 1.5 - main.PUSH_NEAR - 0.5), lift, -1.0)
	main._prop_rest_here(0, rail.call(there - 1.5), lift, -1.0)
	player.global_position = Vector3(0, 0, 20)
	await step(240)
	var stood: Vector3 = far.global_position
	check(absf(sd(c.global_position).y - 0.75) < 0.01, "a crate on the rail where nothing was ever pushed off lies there")
	main._hatches.append([belt, on_belt(there - 1.0).origin])
	var took := {}
	for demon: bool in [false, true]:
		for share: float in [0.1, 0.9]:
			if demon:
				main._prop_rest_here(0, Transform3D(Basis(), Vector3(0, lift, 22)), lift, -1.0)
				be("crate", rail.call(there - 1.5).translated(Vector3.DOWN * lift))
			else:
				main._prop_rest_here(0, rail.call(there - 1.5), lift, -1.0)
			var who: Node3D = player if demon else c
			for i in 60:   # (a real one glides to where it is told to rest)
				await step()
				if absf(sd(who.global_position).y - 0.75) < 0.001:
					break
			main._on_rail.clear()
			waits(who, share)
			var n := 0
			while n < 200 and sd(who.global_position).y < 0.8:
				await step()
				n += 1
			await step(120)
			took[[demon, share]] = [n * DT, off_belt(who.global_position) and main._solid_of(who)[1].origin.y < 0.6]
	check(took.values().all(func(t: Array) -> bool: return t[1] and t[0] > main.PUSH_OFF_AFTER and t[0] < main.PUSH_OFF_AFTER + main.PUSH_OFF_SPREAD + 0.15)
			and [0.1, 0.9].all(func(s: float) -> bool: return absf(took[[false, s]][0] - took[[true, s]][0]) < 0.07),
			"one near a hatch is pushed on, off to the ground, a demon as soon as a real one (after %s s)" % [took.values().map(func(t: Array) -> float: return snappedf(t[0], 0.01))])
	check(far.global_position.distance_to(stood) < 0.001, "...and the one further along lies where it lay")
	# with the belt stopped they all wait
	player.unpossess()
	player.global_position = Vector3(0, 0, 20)
	belt.switch(false, clock)
	main._prop_rest_here(0, rail.call(there - 1.5), lift, -1.0)
	await step(180)
	check(absf(sd(c.global_position).y - 0.75) < 0.01, "...and so does one near the hatch while the belt stands")
	belt.switch(true, clock)
	await step(180)
	check(off_belt(c.global_position) and c.global_position.y < 0.6, "...till it goes again")
	await step(120)
	check(main._on_rail.is_empty(), "...and then nobody lies there")
	await round_as("demon")
	check(main._hatches.is_empty() and main._on_rail.is_empty(), "a new round knows nothing of the last one's")


# Online the host himself lies there, and his decoy: the others see both late, so their push has to leave sooner than a real one's, by as much as for one
# who waits at the wall. (Dec 27: it left when a real one's did.)
func _host_on_the_rail() -> void:
	map_with([["crate", -3.0, 0.0, 0.0]], 6.0, 0.8)
	await round_as("demon")
	var there: float = sd(AT + Vector3(2, 0, Belt.BEND)).x
	var lift: float = PropLib.origin_height("crate", Basis())
	var rail := func(s: float) -> Transform3D: return on_belt(s, 0.75).translated(Vector3.DOWN * Belt.LIP)
	main._prop_rest_here(0, rail.call(there - 1.5).translated(Vector3.UP * lift), lift, -1.0)
	await step(40)   # (it slides there, through where we will be)
	be("crate", rail.call(there - 2.8))
	var m := decoy("crate", rail.call(there - 4.1))
	await step(3)
	main._hatches.append([the("conveyor_belt"), on_belt(there - 2.8).origin])
	var host: Node = load("res://scripts/net_game.gd").new()
	host.main = main
	host.is_host = true
	host.peers = {1: host._new_record("Host")}
	host.peers[1].merge({"role": "demon", "in_round": true}, true)
	host.minions = {1: {"eid": 7}}
	main.mode = "online"
	main.net = host
	main._on_rail.clear()
	main._lying_on_rails(clock)
	var sooner := {}
	for w: Array in main._lying_on_rails(clock + 0.3):
		sooner[w[1]] = w[4]
	main.mode = "practice"
	main.net = null
	host.free()
	main._on_rail.clear()
	check(sooner.get(main.props[0]) == 0.0 and sooner.get(player) == main.SEEN_LATE and sooner.get(m) == main.SEEN_LATE, "online, on the rail near a hatch: the push for the host himself leaves %s s sooner than a real one's (%s), for his decoy %s (they are seen %.2f s late)" % [
			sooner.get(player), sooner.get(main.props[0]), sooner.get(m), main.SEEN_LATE])
	m.queue_free()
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
	var kept := 0.0
	stood_at = on_top(main.props[1], main.props[0])
	for i in 300:
		await step()
		kept = maxf(kept, absf(main.props[1].global_position.y - player.global_position.y - ON) + absf(ahead(sd(player.global_position).x, sd(main.props[1].global_position).x)))
	check(rides(main.props[1]) and kept < 0.03, "somebody becomes the crate under a pot: that stays on them and rides on, round the bend as well (%.0f mm off at most)" % (kept * 1000.0))
	player.global_position += Vector3(0, 0, 3.0)
	await step(90)
	check(rides(main.props[1]) and absf(main.props[1].global_position.y - Belt.TOP) < 0.02, "...and when they are off it comes down and rides on")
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
	for kind: String in ["lamp", "crate", "barrel", "server_rack", "weapon_lance"]:
		var h := PropLib.height(kind)
		var x := minf(0.9, 1.87 - PropLib.dims(kind).x * 0.5)   # (a lance is 3.15 m long: as far as it gets by itself, its end at the hatch and not in the wall)
		map_with([[kind, minf(1.2, x), 0.0, 0.0]], 1.2, minf(h - 0.1, 1.3))
		await round_as("demon")
		await step(330)   # (the last look at what hangs, 5 s into the round, is past)
		var real: Node3D = main.props[0]
		for d: float in {"lamp": [-0.35, -0.28, -0.2, 0.0, 0.35], "weapon_lance": [-0.2, -0.05, 0.25]}.get(kind, [-0.35, 0.2]):   # (the lance, Dec 27: its stand-in came down on our own body instead of the rail)
			var at := on_belt(sd(AT + Vector3(x, 0, Belt.BEND)).x, d)
			var ends := []
			for as_us: bool in [false, true]:
				main._pushed_off.clear()   # (each as if for the first time: the fourth push running goes inward)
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
func _four(kind: String, a_demon: bool) -> Array:
	var goods := []
	for i in 4:
		goods.append([kind, 0.6 - i * 1.3, [0.0, 0.1, -0.2, 0.2][i], 0.0])
	map_with(goods, 1.2, minf(PropLib.height(kind) - 0.1, 1.3))
	await round_as("demon")
	var second: Node3D = main.props[1]
	if a_demon:
		player.global_position = second.global_position + Vector3(0, 0, 3.0)
		main._authority_possess(player, 1, 1)
		second = player
	else:
		player.teleport_to(Vector3(0, 0, 25))
	return [main.props[0], second, main.props[2], main.props[3]]


# [the shape, where it is] of each.
func _boxes(all: Array, kind: String) -> Array:
	return all.map(func(who: Node3D) -> Array: return player.solid_shape() if who == player else PropLib.solid_shape(kind, who.global_transform, Transform3D.IDENTITY))


func _off_one_after_another() -> void:
	for kind: String in ["crate", "lamp"]:
		var all := await _four(kind, true)
		await step(780)
		var solid := _boxes(all, kind)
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
		check(inside == 0 and low.all(func(y: float) -> bool: return absf(y) < 0.03 or solid.any(func(e: Array) -> bool: return absf(y - e[1].origin.y - PropLib.half_tall(kind, e[1].basis)) < 0.03)) \
				and all.all(func(w: Node3D) -> bool: return off_belt(w.global_position)),
				"four of a kind too big for one hatch (%s), a demon among them: each comes to lie on the ground (or on another), none in another (%d in others, %s m up, %s from the middle line)" % [kind, inside, low, all.map(func(w: Node3D) -> float: return snappedf(sd(w.global_position).y, 0.1))])
		player.unpossess()


# As it happens about one time in 25 (it hangs on how long each waits for its push): the second tips over the first, with the last one just coming up
# behind it, and lies on top of it. A demon then lies where the real one does. (Dec 27: he sank into it as soon as the shove was spent.)
const WAITS := [0.34, 0.29, 0.17, 0.17]   # s

func _one_onto_another() -> void:
	var ends := []
	for a_demon: bool in [false, true]:
		var all := await _four("crate", a_demon)
		for i in 4:
			_shall_wait(all[i], WAITS[i])
		main._belts_in = 3.0 * DT + 0.001
		await step(780)
		ends.append(_boxes(all, "crate").map(func(e: Array) -> Vector3: return e[1].origin))
		player.unpossess()
	var apart := range(4).map(func(i: int) -> float: return snappedf((ends[0][i] as Vector3).distance_to(ends[1][i]), 0.001))
	check(apart.max() < 0.05, "four crates, the second tips over the first: it comes to lie %.2f m up, a demon as it does and as high (%.2f m; the four %s m from where the real ones lie)"
			% [ends[0][1].y - 0.45, ends[1][1].y - 0.45, apart])


# As if it had been pushed so often already that its wait comes out like that (main.gd _spread).
func _shall_wait(who: Node3D, want: float) -> void:
	var best := 0
	var off := INF
	for k in 3000:
		main._pushed_off[who.get_instance_id()] = [k, 0, 0.0, 0, -INF, Vector3.ZERO, false, INF]
		if absf(main._spread(who) - want) < off:
			off = absf(main._spread(who) - want)
			best = k
	main._pushed_off[who.get_instance_id()] = [best, 0, 0.0, 0, -INF, Vector3.ZERO, false, INF]


# Forty lamps too tall for their hatches, ten at each of four belts and all there at once, among them a demon and a decoy: each time the
# host looks, it works out for one of them at most where it would lie (that takes some ms, and many in one picture made it stall). Whose
# turn it is goes by when they came there: so nobody is left waiting, and nothing shows who is who.
func _many_waiting() -> void:
	var h := PropLib.height("lamp")
	var z: float = Belt.BEND
	var pieces := []
	var path := Belt.new()
	var belts := [-20.0, -7.0, 6.0, 19.0]
	for x: float in belts:
		pieces.append({"type": "building", "kind": "conveyor_belt", "pos": [x, 0, 0]})
		for w: Array in [[Vector3(2, 1.5, z + 1.6), Vector3(0.2, 3, 2)], [Vector3(2, 1.5, z - 0.95), Vector3(0.2, 3, 0.7)], [Vector3(2, Belt.TOP + h + 0.5, z), Vector3(0.2, 1.2, 1.22)]]:
			pieces.append({"type": "block", "pos": [x + w[0].x, w[0].y, w[0].z], "size": [w[1].x, w[1].y, w[1].z]})
	for i in 40:
		var n := i % 10   # (room round the one that will be the decoy)
		var spot: Vector3 = path.at(4.6 - n * 0.12 - (0.6 if n > 6 else 0.0) - (0.6 if n > 7 else 0.0), [0.0, 0.15, -0.15][i % 3], Belt.TOP)
		pieces.append({"type": "prop", "prop": "lamp", "pos": [belts[i / 10] + spot.x, spot.y, spot.z], "rot": [0, 0, 0]})
	main.load_map(MapData.clean({"size": 100, "ceiling": 40, "random_props": 0, "pieces": pieces}))
	await round_as("demon")
	main._belts_in = INF
	await step(5)
	var all: Array = main.props.slice(0, 40)
	player.global_position = all[4].global_position + Vector3(0, 0, 2.5)
	main._authority_possess(player, 1, 4)
	var there: Transform3D = all[17].global_transform
	all[17].set_meta("moved_to", Vector3(0, -50, 0))
	all[17].global_position.y = -50.0
	await step(2)
	all[4] = player
	all[17] = decoy("lamp", there)
	var held := 0
	for i in 400:
		await step()
		held = Rides.with_paths(self).reduce(func(n: int, r) -> int: return n + r.held_props().filter(func(h: Array) -> bool: return h[0].is_in_group("prop")).size(), 0) + int(player.ride_held > 0.0) + int(player.minion.ride_held > 0.0)
		if held == 40:
			break
	var tries := [0, 0]   # now, at most
	main.round_root.child_entered_tree.connect(func(n: Node) -> void: tries[0] += 1 if n is StaticBody3D and n.collision_layer == 0 else 0)
	var went := [[], [], [], []]
	var longest := 0.0
	# (by its middle: one that lies on the heap beside the belt may have its foot over the rail)
	var on := func(w: Node3D) -> bool: return Rides.with_paths(self).any(func(r) -> bool: return r.part_at(main._solid_of(w)[1].origin, clock) > -2)
	for i in 1200:
		await step(3)
		tries[0] = 0
		main._belts_in = 0.0
		var t0 := Time.get_ticks_usec()
		main._check_belts(0.05)
		longest = maxf(longest, (Time.get_ticks_usec() - t0) / 1000.0)
		main._belts_in = INF
		tries[1] = maxi(tries[1], tries[0])
		for k in 40:
			if main._pushed_off.has(all[k].get_instance_id()) and main._pushed_off[all[k].get_instance_id()][0] > 0 and not k % 10 in went[k / 10]:
				went[k / 10].append(k % 10)
		if went.all(func(w: Array) -> bool: return w.size() == 10) and not all.any(on):
			break
	main._belts_in = 0.0
	check(held == 40 and tries[1] == 1, "forty wait at four hatches: at each look the host works it out for one of them at most (%d waiting, %d at most; the longest look took %.1f ms)" % [held, tries[1], longest])
	check(not all.any(on), "...and all of them are off in the end (%d left)" % all.filter(on).size())
	check(went.all(func(w: Array) -> bool: return w == range(10)), "...at each hatch in the order they came there, the demon (4 in the first) and the decoy (7 in the second) as well (%s)" % [went])
	player.unpossess()


# The same rule for hundreds of them, some real and some demons far away, for whom a push has to leave sooner: nobody waits longer or shorter
# for being a demon, nor for coming after one.
class Always extends RefCounted:
	func own(t: float) -> float:
		return t


func _fair_turns() -> void:
	if not main.has_method("_whose_turn"):
		check(false, "whose turn it is at a hatch")
		return
	main._pushed_off.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 26
	var ride := Always.new()
	var t := clock
	var took := {true: [], false: []}    # (a demon?) how long after it came, or after the last one there went, it is seen to go...
	var after := {true: [], false: []}   # ...and the one that comes after a demon, or after a real one
	for turn in 60:
		var here := []   # [who, hatch, when it came, how much sooner a push has to leave, from when on the host knows, how many looks it takes, seen to go]
		for k in 40:
			var n := Node3D.new()
			main.add_child(n)
			n.global_position = Vector3(500.0 + 50.0 * (k % 5), 0, 0)
			var ping: float = rng.randf_range(0.02, 0.25) if rng.randf() < 0.4 else 0.0
			var came: float = t + (k / 5) * 0.6 + rng.randf() * 0.3
			here.append([n, k % 5, came, ping + main.SEEN_LATE if ping > 0.0 else 0.0, came + ping * 0.5 + (0.05 if ping > 0.0 else 0.0), rng.randi_range(0, 4), INF])
		var last := [null, null, null, null, null]
		while here.any(func(h: Array) -> bool: return h[6] == INF):
			t += 0.05
			var waits := here.filter(func(h: Array) -> bool: return h[4] <= t and h[6] == INF).map(func(h: Array) -> Array: return [ride, h[0], "crate", t - h[2], h[3]])
			var w: Array = main._whose_turn(waits, t)
			if w.is_empty():
				continue
			var h: Array = here.filter(func(o: Array) -> bool: return o[0] == w[1])[0]
			if h[5] > 0:
				h[5] -= 1
				continue
			main._pushes_of(w[1])[6] = true
			if not main._its_time(w, t):
				continue
			main._has_pushed(w, t)
			h[6] = t + h[3]
			var before = last[h[1]]
			if before != null and before[6] > h[2]:
				took[h[3] > 0.0].append(h[6] - before[6])
				after[before[3] > 0.0].append(h[6] - before[6])
			last[h[1]] = h
		for h: Array in here:
			h[0].free()
		main._pushed_off.clear()
		t += 5.0
	var mean := func(a: Array) -> float: return a.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / a.size()
	check(absf(mean.call(took[true]) - mean.call(took[false])) < 0.04, "a demon at a full hatch is seen to go as long after the one before as a real one is (%.2f and %.2f s, %d and %d of them)" % [mean.call(took[true]), mean.call(took[false]), took[true].size(), took[false].size()])
	check(absf(mean.call(after[true]) - mean.call(after[false])) < 0.04, "...and who comes after a demon as long as who comes after a real one (%.2f and %.2f s)" % [mean.call(after[true]), mean.call(after[false])])


# Somebody stops the belt while things wait at a hatch: what has waited long enough is shoved off all the same, one after another, and what has
# only just come there stays till it runs again. A real one, a demon and a decoy alike.
func _belt_stops() -> void:
	var h := PropLib.height("lamp")
	var gone := []
	var waited := []
	var left := []
	for as_what: String in ["real", "demon", "decoy"]:
		map_with([["lamp", 0.9, 0.0, 0.0], ["lamp", 0.1, 0.0, 0.0], ["lamp", -0.7, 0.0, 0.0]], 1.2, h - 0.1)
		await round_as("demon")
		main._belts_in = INF
		await step(5)
		var who := await _instead(main.props[1], as_what)
		await step(150)   # (all three are there, and have been for longer than it takes)
		PowerLinks.host_fire(trigger("lever"))
		await step(60)
		main._belts_in = 0.0
		var after := -1.0
		for i in 480:
			await step()
			if off_belt(who.global_position):
				after = i * DT
				break
		gone.append(after)
		await step(240)
		left.append([main.props[0], who, main.props[2]].filter(func(w: Node3D) -> bool: return not off_belt(w.global_position)).size())
		player.unpossess()
		# it stops as one is just there
		map_with([["lamp", 0.9, 0.0, 0.0]], 1.2, h - 0.1)
		await round_as("demon")
		await step(5)
		who = await _instead(main.props[0], as_what)
		var belt := the("conveyor_belt")
		var there: float = 0.0
		for i in 200:
			there = belt.way_ahead(PropLib.make_shape("lamp"), Transform3D(Basis(), who.global_position + Vector3(0, h * 0.5, 0)), 3.0)
			if there < Belt.SPEED * 0.27:
				break
			await step()
		PowerLinks.host_fire(trigger("lever"))
		await step(240)
		waited.append(belt.held_props()[0][1] if as_what == "real" and not belt.held_props().is_empty() else (who.ride_held if as_what != "real" else -1.0))
		left[-1] += 0 if off_belt(who.global_position) else 10
		PowerLinks.host_fire(trigger("lever"))
		await step(240)
		left[-1] += 0 if off_belt(who.global_position) else 100
		player.unpossess()
	check(gone.all(func(s: float) -> bool: return s > 0.0) and gone.max() - gone.min() < main.PUSH_OFF_SPREAD * 2.0 + 0.1 and left.all(func(n: int) -> bool: return n % 10 == 0),
			"the belt stops while three wait at a hatch: they are shoved off all the same, the one in the middle after %.2f s, a demon after %.2f, a decoy after %.2f" % gone)
	check(waited[0] > 0.02 and waited[0] < main.PUSH_OFF_AFTER and waited.all(func(s: float) -> bool: return absf(s - waited[0]) < 0.03) and left == [10, 10, 10],
			"...one that was only just there has waited %.3f s by the belt's own time, a demon %.3f, a decoy %.3f, and all stay till it runs again (%s)" % (waited + [left]))


# What a pot stands on is shoved away: it falls straight down, hops a little and rides on from there, be it a real one, a demon or a decoy,
# and however low that was.
func _falls_alike() -> void:
	for low: String in ["flour_sack", "books", "bench", "crate"]:
		var said := []
		for as_what: String in ["real", "demon", "decoy"]:
			map_with([[low, -3.0, 0.0, 0.0], ["pot", -3.0, 0.0, 0.0, PropLib.height(low)]], 20.0, 6.0)
			await round_as("demon")
			await step(30)
			var who := await _instead(main.props[1], as_what)
			await step(20)
			var from := sd(who.global_position).x
			main._prop_rest_here(0, Transform3D(Basis(), Vector3(-8, 0, 12)), 0.0)
			if as_what == "real":
				main._fall_off(who)
			var down := [-1.0, 0.0]
			for i in 90:
				await step()
				if down[0] < 0.0 and who.global_position.y < Belt.TOP + 0.02:
					down = [(i + 1) * DT, ahead(from, sd(who.global_position).x)]
			said.append(down + [ahead(from, sd(who.global_position).x)])
			player.unpossess()
		var off := said.map(func(s: Array) -> float: return maxf(absf(s[0] - said[0][0]) * Belt.SPEED, maxf(absf(s[1] - said[0][1]), absf(s[2] - said[0][2]))))
		check(said[0][0] > 0.1 and said[0][1] < 0.01 and off.max() < 0.025, "a pot whose %s is shoved away is down after %.2f s, %.2f m further on, and %.2f m on after 1.5 s; a demon %.2f, %.2f, %.2f, a decoy %.2f, %.2f, %.2f" % ([low] + said[0] + said[1] + said[2]))


# A pot comes to lie on a crate that rides: be that a real one, a demon, a decoy or a practice demon, it rides on there, stays when the crate waits at
# a hatch, and comes down as soon and at the same place, whatever happens to the crate.
func _on_looks() -> void:
	for how: String in ["a lever pulled twice", "the crate knocked away", "the crate shoved off at a hatch", "a hatch too low for the pot"]:
		var said := []
		for as_what: String in ["real", "demon", "decoy", "bot"]:
			map_with([["crate", -4.0, 0.0, 0.0], ["pot", 9.0, 0.0, 0.0, -Belt.TOP]], 0.7 if "shoved" in how else (1.2 if "low" in how else 20.0), 1.05 if "low" in how else 6.0)
			await round_as("demon")
			await step(30)
			var pot: Node3D = main.props[1]
			var under := await _instead(main.props[0], as_what)
			await step(20)
			pot.global_transform = _stands_like(under).translated_local(Vector3(0.12, ON + 0.12, 0.1))
			pot.set_meta("ground_offset", 0.0)
			main.knock_prop(1, Vector3(0, 0.5, 0))
			await step(50)
			var on := _on_it(pot, under)
			var rode := rides(pot)
			var way := []
			var worst := 0.0
			var there: float = sd(AT + Vector3(2, 0, Belt.BEND)).x
			var due: float = ahead(sd(_stands_like(under).origin).x, there) / Belt.SPEED if "hatch" in how else 0.0   # (till it is at the wall: they don't all start at the very same spot)
			if "knocked" in how:
				var push := Vector3(0.6, 0.6, 5.0) * PropLib.shove_mass("crate")
				if as_what == "real":
					main.knock_prop(0, push)
				elif as_what == "decoy":
					under.shove(push)
					for p: Node in Rides.standing_on(self, under):
						main._fall_off(p)
				else:
					main._shove_disguise(under, push)
			for i in 420:
				if "lever" in how and i in [60, 150]:
					PowerLinks.host_fire(trigger("lever"))
				await step()
				if "lever" in how:
					worst = maxf(worst, _on_it(pot, under).distance_to(on))
				if way.is_empty() and pot.global_position.y < Belt.TOP + 0.05:
					way = [(i + 1) * DT - due, ahead(there, sd(pot.global_position).x)]
			said.append([on, rode, worst, way, ahead(there, sd(pot.global_position).x), sd(pot.global_position).y, rides(pot)])
			if as_what == "bot":
				under.queue_free()
			player.unpossess()
		var real: Array = said[0]
		var names := ["the real one", "a demon", "a decoy", "a practice demon"]
		var told := range(4).map(func(k: int) -> String: return "%s: %s%s" % [names[k], ("%.0f mm" % (said[k][2] * 1000.0)) if "lever" in how else ("%.2f s, %.2f m, then %.2f m" % (said[k][3] + [said[k][4]]) if not said[k][3].is_empty() else "never"), "" if said[k][1] else ", did not ride"])
		var alike := said.all(func(x: Array) -> bool: return x[1] and x[6] == real[6] and (x[0] as Vector3).distance_to(real[0]) < 0.03 and x[3].is_empty() == real[3].is_empty() \
				and (x[3].is_empty() or absf(x[3][0] - real[3][0]) < (0.4 if "shoved" in how else 0.12) and absf(x[3][1] - real[3][1]) < (0.4 if "shoved" in how else 0.12)))
		check(alike and (real[2] < 0.002 and said.all(func(x: Array) -> bool: return x[2] < 0.012) if "lever" in how else not real[3].is_empty()),
				"a pot that comes to lie on a riding crate, then %s: %s" % [how, "; ".join(told)])


# On an angel's screen: the host says that a pot lies on a crate that rides, and that is a demon far away. It lies there and rides on, as on the
# real one beside it; also when word of it comes before they are to be seen there.
func _on_theirs() -> void:
	for late: bool in [false, true]:
		map_with([["crate", -4.0, 0.0, 0.0], ["pot", 9.0, 0.0, 0.0, -Belt.TOP], ["pot", 10.0, 0.0, 0.0, -Belt.TOP]], 20.0, 6.0)
		await round_as("angel")
		await step(30)
		var real: Node3D = main.props[0]
		var them = load("res://scripts/remote_player.gd").new()
		var at := on_belt(sd(real.global_position).x + 3.0)
		at.basis = at.basis.orthonormalized()
		if not late:
			main.add_child(them)
			for i in 20:
				them.apply_state(at.origin, at.basis.get_euler().y, "crate", "demon", -1.0, clock)
				await step(1)
				at = Transform3D(Basis(Vector3.UP, them.global_rotation.y), them.global_position)
		var on := Vector3(0.12, ON, 0.1)
		main._prop_rest_here(1, _stands_like(real).translated_local(on), 0.0, clock)
		main._prop_rest_here(2, at.translated_local(on), 0.0, clock)
		if late:
			var told := clock
			await step(20)
			main.add_child(them)
			for i in 60:
				them.apply_state(at.origin, at.basis.get_euler().y, "crate", "demon", -1.0, told)
				await step(1)
		var worst := [0.0, 0.0]
		for i in 300:
			if i % 2 == 0:
				them.apply_state(them.global_position, them.global_rotation.y, "crate", "demon", -1.0, clock)
			await step()
			worst[0] = maxf(worst[0], _on_it(main.props[1], real).distance_to(on) * 1000.0)
			worst[1] = maxf(worst[1], _on_it(main.props[2], them).distance_to(on) * 1000.0)
		check(rides(main.props[1]) and rides(main.props[2]) and worst[0] < 2.0 and worst[1] < 15.0, "on an angel's screen a pot rides on somebody who looks like a crate as on a real one%s (%.1f and %.1f mm off at most)" % ([", also when it is told of the pot first" if late else ""] + [worst[1], worst[0]]))
		them.queue_free()


# How a thing stands, or somebody who looks like one: its origin, under its middle on its foot.
func _stands_like(who: Node3D) -> Transform3D:
	var e: Array = Rides.LookAlikes.of(who)
	return who.global_transform.orthonormalized() if e.is_empty() else Rides.LookAlikes.stands(e)


func _on_it(what: Node3D, under: Node3D) -> Vector3:
	return _stands_like(under).affine_inverse() * what.global_position


# A demon who becomes that prop where it is, or a decoy or a practice demon that looks like it in its place ("real": it itself).
func _instead(prop: Node3D, as_what: String) -> Node3D:
	if as_what == "demon":
		player.global_position = prop.global_position + Vector3(0, 0, 2.5)
		main._authority_possess(player, 1, int(prop.get_meta("prop_index")))
		return player
	if as_what in ["decoy", "bot"]:
		var there := prop.global_transform
		var kind := str(prop.get_meta("prop_type"))
		player.global_position = Vector3(-9, 0, 9)
		prop.set_meta("moved_to", Vector3(0, -50, 0))
		prop.global_position.y = -50.0
		await step(2)
		if as_what == "bot":
			main._spawn_bot(kind, there.origin + Vector3.UP * 0.1)
			var bot: Node3D = get_nodes_in_group("demon").filter(func(b: Node) -> bool: return b.has_method("lie_still") and not b.is_queued_for_deletion())[0]
			bot.global_transform = there.translated(Vector3.UP * 0.1)
			main._shove_disguise(bot, Vector3.ZERO)
			return bot
		return decoy(kind, there.translated(Vector3.RIGHT * Belt.SPEED * 2 * DT))
	return prop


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
				who = await _instead(who, "decoy")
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


# Somebody joins while a pot rides that was nudged on its crate: his props are all new, and the list of what moved comes in the same frame, before
# his belt knows even the crate. (His game never looks for what hangs in the air, as the host's does: what it gets wrong stays so.)
func _joins_a_stack() -> void:
	for how: String in ["", ", the lever pulled twice before", ", and word of the levers comes a second later", ", and what the time is he hears half a second later"]:
		for where: String in ["on the belt", "in a cabin"]:
			map_with([["crate", -3.0, 0.0, 0.0], ["pot", -3.0, 0.0, 0.0, ON]] if where == "on the belt" else [["crate", 9.0, 0.0, 0.0], ["pot", 9.0, 2.0, 0.0]], 20.0, 6.0)
			await round_as("demon")
			if where == "in a cabin":
				await step(5)
				var w := the("big_wheel")
				var pin: Vector3 = w._frame.global_transform * w.path.pin(2, w.own(clock))
				main._prop_rest_here(0, Transform3D(Basis(), pin + Vector3(0, -Wheel.HANG, 0)), 0.0, clock)
				main._prop_rest_here(1, Transform3D(Basis(), pin + Vector3(0.1, -Wheel.HANG + ON, 0)), 0.0, clock)
			await step(330)
			if how != "":
				PowerLinks.host_fire(trigger("lever"))
				await step(240)
				PowerLinks.host_fire(trigger("lever"))
				await step(120)
			main.knock_prop(1, Vector3(0.0, 0.5, 0.0))
			await step(120)
			var was := on_top(main.props[1], main.props[0])
			var zero: float = Rides.round_zero
			var told: Array = main.prop_state()
			var levers: Array = PowerLinks.states()
			Rides.waiting = "the time" in how
			main._reset_round_props(main.rng.seed)
			Rides.round_begins(self, zero)
			for n in main.round_root.get_children():
				if n is Timer:
					n.free()
			if not "word of" in how:
				PowerLinks.apply_states(levers)
			main.apply_prop_state(told[0], told[1])
			var worst := 0.0
			for i in 200:
				if i == 30:
					Rides.waiting = false
				await step()
				if i == 60 and "word of" in how:
					PowerLinks.apply_states(levers)
				if i > (65 if "word of" in how else (31 if "the time" in how else 1)):
					worst = maxf(worst, on_top(main.props[1], main.props[0]).distance_to(was))
			check(rides(main.props[0]) and rides(main.props[1]) and not main.props[1].has_meta("moved_to") and worst < 0.002,
					"somebody joins while a pot rides %s on the crate it was nudged on%s: it does so for him (%.2f m off at most)" % [where, how, worst])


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


# An orb takes a stack and lets go of it over the belt: whichever of them the map has first, they ride on as they stood, on every screen.
func _pulled_as_a_stack() -> void:
	for goods: Array in [[["crate", -3.0, 0.0, 0.0], ["pot", -3.0, 0.0, 0.0, ON]], [["pot", -3.0, 0.0, 0.0, ON], ["crate", -3.0, 0.0, 0.0]],
			[["books", -3.0, 0.0, 0.0, 0.16 + ON], ["crate", -3.0, 0.0, 0.0, 0.16], ["flour_sack", -3.0, 0.0, 0.0]]]:
		map_with(goods, 20.0, 6.0)
		await round_as("demon")
		await step(330)
		var it: Array = main.props.slice(0, goods.size())
		it.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.y < b.global_position.y)
		var was := it.map(func(p: Node3D) -> Vector3: return on_top(p, it[0]))
		main.broadcast_fx("vortex", [it[0].global_position + Vector3(0.5, 0.2, 0.0), false, 1])
		await step(30)
		var pulled := not it.any(rides)
		await step(420)
		var off := 0.0
		for i in it.size():
			off = maxf(off, on_top(it[i], it[0]).distance_to(was[i]))
		check(pulled and it.all(rides) and off < 0.01, "an orb lets go of a stack over the belt (the map has it as %s): it rides on as it stood (%.2f m off)" % [goods.map(func(g: Array) -> String: return g[0]), off])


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
