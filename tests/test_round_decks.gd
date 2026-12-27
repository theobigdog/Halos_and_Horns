# The carousel and the merry-go-round (Dec 26): what stands on them, a real crate and somebody who looks like one. Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_round_decks.gd
# The anti-cheat promise once more (test_movers.gd: the belt and the big wheel). A round deck keeps it when it is at the same angle on every
# screen; when a crate that was knocked about rides on from where it came to rest, slides over the deck as over one that stands, and falls
# off its rim, all just as a demon does who looks like it; when it goes on between two physics steps as well, as a demon's glide does; when
# nothing jumps as a lever stops the deck and sets it going again; and when all of that holds on a sleigh, on a horse's back, for a decoy,
# and on a ride that somebody resized and turned. And on a map with a ride a low edge anywhere else is what it is on every other map.
# "The same place of the deck" is what is measured nearly everywhere: where a thing's middle is, and how it is turned, as the deck itself has
# it (`place`), whatever angle that is at. Two or three rides of a kind stand side by side and turn alike, so the crate on one of them and
# the demon on another can stand at the very same place, and get the very same shove.
# The clock is the test's own, one step a physics frame, as in test_movers.gd: the same run every time.
extends SceneTree

const Rides = preload("res://scripts/rides.gd")
const Carousel = preload("res://scripts/carousel.gd")
const MerryGoRound = preload("res://scripts/merry_go_round.gd")
const LookAlikes = preload("res://scripts/look_alikes.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const DT := 1.0 / 60.0

const AT := {"carousel": Vector3(300, 0, 300), "merry_go_round": Vector3(400, 0, 300)}   # (well off the practice map)
const NEXT := Vector3(0, 0, 40)     # from one ride to the same one beside it
# What they are, written out once more: neither the looks nor the speed may change.
const TURN := {"carousel": 24.0, "merry_go_round": 10.0}   # s
const BOB := [0.2, 3.0]             # m either way, s
# Where the crate stands: how far out, and at what angle (both leave it room to slide along the rim, clear of the figures and the post).
const SPOT := {"carousel": [4.3, 0.26], "merry_go_round": [0.95, 0.4]}
const TOP := {"carousel": Carousel.DECK_TOP, "merry_go_round": MerryGoRound.TOP}
const ALONG := 2.4                  # m/s: slides, and doesn't go over
const OUTWARD := 5.0                # ...goes over, and off the rim

var main: Node
var player
var failures := 0
var clock := 1766700007.3           # (the host's, seconds: as big as the real ones, and no ride is at its start by it)


func _initialize() -> void:
	seed(20261226)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


# n physics steps of the host's clock.
func step(n := 1) -> void:
	for i in n:
		clock += DT
		Rides.preview_time = clock
		await physics_frame


func _run() -> void:
	Rides.preview_time = clock
	await step(5)
	main.start_practice()
	await step(5)
	main.role = "demon"
	main.start_round()
	await step(5)
	main.time_left = 100000.0
	main.rescue_off = true   # (off the map on purpose)
	main._belts_in = INF     # (nor is anything shoved off a belt it waits on: test_movers_round.gd)
	player = main.player
	player.frozen = false
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = Vector3(400, 1, 400)
	ground.add_child(cs)
	main.world_root.add_child(ground)
	ground.global_position = Vector3(350, -0.5, 340)
	for kind: String in ["carousel", "merry_go_round"]:
		await _looks(kind)
		await _starts(kind)
		await _two_screens(kind)
		await _shoved(kind)
		await _once_round(kind)
		await _taken_over(kind)
		await _stopped(kind)
	await _on_figures()
	await _shoved("carousel", 0.6, Vector3(1.3, 1.0, 1.1))
	await _once_round("carousel", 0.6, Vector3(1.3, 1.0, 1.1))
	await _low_edges("carousel", 0.0, OFF_THE_SHRINE)
	await _low_edges("conveyor_belt", 0.0, OFF_A_SLAB)
	await _low_edges("conveyor_belt", 1.2, OFF_A_SLAB)
	Rides.preview_time = -1.0
	print("test_round_decks: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


# ---------------------------------------------------------------- the rides, and what is where on them

# The `i`th of its kind, side by side.
func ride(kind: String, i := 0, turned := 0.0, size := Vector3.ONE, still := false) -> Node3D:
	var r: Node3D = load("res://scripts/hollow_buildings.gd").make(kind, 0)
	r.scale = size
	r.position = AT[kind] + NEXT * i
	r.rotation.y = turned
	if still:
		Rides.set_still(r, true)
	main.world_root.add_child(r)
	return r


func prop(kind: String, at: Transform3D) -> StaticBody3D:
	main._spawn_prop(kind, at.origin, at.basis.get_euler())
	return main.props[main.props.size() - 1]


# `n` rides of a kind, and a crate on each of the first `crates` where the map puts it: at the deck's angle 0. (`stands`: that one is still.)
# Nothing has moved yet when this comes back: the round is to begin first (Rides.round_begins).
func rides_with(kind: String, n: int, crates: int, turned := 0.0, size := Vector3.ONE, stands := -1) -> Array:
	var rides := []
	var goods := []
	for i in n:
		rides.append(ride(kind, i, turned, size, i == stands))
	for i in crates:
		var q := spot(kind)
		goods.append(prop("crate", Transform3D(Basis(Vector3.UP, turned) * q.basis, rides[i].global_transform * q.origin)))
	return [rides, goods]


func clear_up(rides: Array, props: Array) -> void:
	player.unpossess()
	if is_instance_valid(player.minion):
		player.minion.pop()
	player.teleport_to(Vector3(350, 0.1, 280))
	for p: Node3D in props:
		p.set_meta("moved_to", Vector3.ZERO)
		p.global_position = Vector3(350, 0, 240 - 3.0 * int(p.get_meta("prop_index")))
	for r: Node3D in rides:
		r.free()
	Rides.round_begins(self)
	await step(2)


# What turns: the deck, and one of the figures on it.
func deck(r: Node3D) -> Node3D:
	return r.get_node("Spin")


func figure(r: Node3D, i: int) -> Node3D:
	return deck(r).get_node("Figure%d" % i)


# How the deck (or a figure) is turned in the world, whatever size the ride is pulled to.
func facing(on: Node3D) -> Basis:
	var yaw := 0.0
	var n: Node = on
	while n is Node3D:
		yaw += (n as Node3D).rotation.y
		n = n.get_parent()
	return Basis(Vector3.UP, yaw)


# A crate's place on that deck: its foot.
func spot(kind: String) -> Transform3D:
	var b := Basis(Vector3.UP, SPOT[kind][1])
	return Transform3D(b, b * Vector3(SPOT[kind][0], 0, 0) + Vector3.UP * TOP[kind])


# How something stands in the world that stands like `q` on the deck (or on a figure) now.
func stands_at(on: Node3D, q: Transform3D) -> Transform3D:
	return Transform3D(facing(on) * q.basis, on.global_transform * q.origin)


# Where somebody's middle is, and how they are turned: a prop, or whoever looks like one, as they are drawn.
func middle(who: Node3D) -> Transform3D:
	var e: Array = LookAlikes.of(who) if not who.is_in_group("prop") else []
	return e[2] if not e.is_empty() else LookAlikes.middle(who, str(who.get_meta("prop_type", "crate")))


# ...as the deck (or a figure) has it: this stays the same, however long they ride.
func place(on: Node3D, who: Node3D) -> Transform3D:
	var m := middle(who)
	return Transform3D(facing(on).inverse() * m.basis, on.global_transform.affine_inverse() * m.origin)


# How far two places are apart: [m, radians].
func off(a: Transform3D, b: Transform3D) -> Vector2:
	return Vector2(a.origin.distance_to(b.origin), (a.basis.inverse() * b.basis).orthonormalized().get_euler().length())


func most(a: Vector2, b: Vector2) -> Vector2:
	return Vector2(maxf(a.x, b.x), maxf(a.y, b.y))


func said(v: Vector2) -> String:
	return "%.1f mm, %.2f deg" % [v.x * 1000.0, rad_to_deg(v.y)]


# We look like a thing of that kind, and stand on `on` right where `at` says (a place on it, of our middle, asked for anew each time: it may
# be that of a real one). We are set down there, and then put right by the hair that the ride went on meanwhile.
func be(kind: String, on: Node3D, at: Callable) -> void:
	if player.possessed_type != "":
		player.unpossess()
	player.global_position = Vector3(350, 25, 280)
	player.force_possess(kind)
	player.rotation.y = 0.0
	player.pivot.rotation.y = 0.0
	player.velocity = Vector3.ZERO
	var q: Transform3D = at.call()
	var foot := stands_at(on, q.translated(Vector3.DOWN * PropLib.height(kind) * 0.5))
	player.visual_root.rotation.y = foot.basis.get_euler().y
	player.teleport_to(foot.origin)
	player.global_position = foot.origin
	for i in 3:
		await step(6)
		q = at.call()
		var is_at := place(on, player)
		var by := on.global_transform.basis * (q.origin - is_at.origin)
		player.global_position += Vector3(by.x, 0.0, by.z)
		player.visual_root.rotation.y += (is_at.basis.inverse() * q.basis).get_euler().y
	await step(2)


# A demon's decoy that looks like a crate, and in no mood to walk about.
func decoy(on: Node3D, q: Transform3D) -> Node3D:
	var foot := stands_at(on, q.translated(Vector3.DOWN * PropLib.height("crate") * 0.5))
	main._spawn_my_minion(foot.origin, PropLib.type_names().find("crate"))
	var m: Node3D = player.minion
	m.global_transform = foot
	m._fidget_timer = INF
	m.life = INF
	return m


# A shove along the deck, `way` as the deck has it.
func shove(on: Node3D, who: Node3D, way: Vector3) -> void:
	var push := facing(on) * way * PropLib.shove_mass("crate")
	if who == player:
		main._shove_disguise(player, push)
	else:
		main.knock_prop(int(who.get_meta("prop_index")), push)


func is_shoved(who: Node3D) -> bool:
	if who == player:
		return player._shove != null
	var k := who.get_node_or_null("Knock")
	return k != null and k.is_physics_processing()


# ---------------------------------------------------------------- looks and speed

func _looks(kind: String) -> void:
	var r := ride(kind)
	for told: bool in [true, false]:
		Rides.round_begins(self, clock if told else NAN)
		var began := clock if told else 0.0   # (no round, as in Creative: by the time of day, as ever)
		var askew := 0.0
		var high := 0.0
		for t: float in [0.0, 1.3, 3.25, 7.9, 17.0, 31.4]:
			Rides.preview_time = clock + t
			r._process(0.016)
			var own := clock + t - began
			askew = maxf(askew, absf(wrapf(deck(r).rotation.y - TAU * fposmod(own, TURN[kind]) / TURN[kind], -PI, PI)))
			for i in (Carousel.SLOTS.size() if kind == "carousel" else 0):
				var y := Carousel.DECK_TOP
				if Carousel.SLOTS[i][0] != "sleigh":
					y = Carousel.RIDE_Y + BOB[0] * sin(TAU * fposmod(own, BOB[1]) / BOB[1] + PI * 0.5 * i)
				high = maxf(high, absf(figure(r, i).position.y - y))
		Rides.preview_time = clock
		check(askew < 0.00001 and high < 0.00001, "%s: %s it stands at the angle it always did, a turn in %.0f s%s (%.5f rad off%s)" % [kind, "at any time since the round's start" if told else "with no round, by the time of day,",
				TURN[kind], ", and its figures as high" if kind == "carousel" else "", askew, ", %.5f m" % high if kind == "carousel" else ""])
	await clear_up([r], [])


# ---------------------------------------------------------------- the round's start

func _starts(kind: String) -> void:
	var with := rides_with(kind, 1, 0)
	var r: Node3D = with[0][0]
	await step(40)   # (it has been turning in the lobby)
	var q := spot(kind)
	var crate := prop("crate", Transform3D(q.basis, r.global_transform * q.origin))
	var put := middle(crate)
	Rides.round_begins(self, clock + DT)   # (so that the next step is its very first moment)
	await step()
	var first := off(middle(crate), put)
	var turned := absf(wrapf(deck(r).rotation.y, -PI, PI))
	check(first.x < 0.001 and first.y < 0.001 and turned < 0.0001, "%s: as a round begins the deck is at its start, and the crate on it where the map put it (%s off, the deck %.3f rad on)" % [kind, said(first), turned])
	var on_it := place(deck(r), crate)
	await step(60)
	var gone := off(middle(crate), put)
	var kept := off(place(deck(r), crate), on_it)
	var due: float = 2.0 * float(SPOT[kind][0]) * sin(PI / TURN[kind])   # (straight across, for one second of a turn)
	check(absf(gone.x - due) < 0.005 and kept.x < 0.001 and kept.y < 0.001, "...and off it goes with the deck: %.2f m in a second, as it should be %.2f, still at its place of the deck (%s off)" % [gone.x, due, said(kept)])
	await clear_up([r], [crate])


# ---------------------------------------------------------------- two screens

# What one screen knows of the time, to have two of them in one game (test_movers_riding.gd).
var _screens := {}
var _is := "host"
func screen(which: String) -> void:
	_screens[_is] = [Rides.waiting, Rides.round_zero, Rides._trips, Rides._shift, Rides._clock_no, Rides.preview_time]
	_is = which
	var s: Array = _screens.get(which, [false, NAN, [], [0.0, 0.0, 0.0], 0, clock])
	Rides.waiting = s[0]
	Rides.round_zero = s[1]
	Rides._trips = s[2]
	Rides._shift = s[3]
	Rides._clock_no = s[4]
	Rides.preview_time = s[5]


func _two_screens(kind: String) -> void:
	const OFF := 1.3
	var with := rides_with(kind, 2, 2)
	var rides: Array = with[0]
	var goods: Array = with[1]
	Rides.round_begins(self, clock)
	var began := clock
	await step(6)
	# the other screen: its clock is off, it has just joined, and then hears what the host's says and when the round began
	screen("guest")
	Rides.preview_time = clock + OFF
	Rides.clock_starts(true)
	Rides.round_zero = INF
	rides[1].begin()
	var asked := Rides.my_clock()
	clock += 0.06
	Rides.preview_time = clock + OFF
	Rides.clock_measured(asked, clock - 0.03, Rides.my_clock())
	Rides.round_zero = began
	rides[1].begin()
	var askew := 0.0
	var apart := 0.0
	var from := middle(goods[0]).origin
	var went := 0.0
	for i in 900:
		clock += DT
		for who: Array in [["host", 0, 0.0], ["guest", 1, OFF]]:
			screen(who[0])
			Rides.preview_time = clock + who[2]
			rides[who[1]]._physics_process(DT)
		askew = maxf(askew, absf(wrapf(deck(rides[0]).rotation.y - deck(rides[1]).rotation.y, -PI, PI)))
		apart = maxf(apart, middle(goods[0]).origin.distance_to(middle(goods[1]).origin - NEXT))
		went = maxf(went, middle(goods[0]).origin.distance_to(from))
	screen("host")
	_screens.clear()
	Rides.preview_time = clock
	check(askew < 0.001, "%s: on the screen of a guest whose own clock is %.1f s off the deck is at the host's angle (%.3f rad off at worst)" % [kind, OFF, askew])
	check(apart < 0.005 and went > float(SPOT[kind][0]), "...and the crate on it goes round where the host has it (%.1f cm off at worst, up to %.1f m from where it began)" % [apart * 100.0, went])
	await clear_up(rides, goods)


# ---------------------------------------------------------------- shoved about on it

# The same shove at the same place: a crate on a deck that turns, one on a deck that stands, and us as a crate on one that turns.
func _shoved(kind: String, turned := 0.0, size := Vector3.ONE) -> void:
	var plain := size == Vector3.ONE
	var with := rides_with(kind, 3 if plain else 1, 2 if plain else 1, turned, size, 1)
	var rides: Array = with[0]
	var decks := rides.map(deck)
	var who: Array = with[1].duplicate()
	Rides.round_begins(self, clock)
	await step(70)
	if plain:
		await be("crate", decks[2], func() -> Transform3D: return place(decks[0], who[0]))
		who.append(player)
	var name := kind if plain else "%s, resized and turned" % kind
	var from := place(decks[0], who[0])
	var at_first := off(place(decks[2], player), from) if plain else Vector2.ZERO
	for i in who.size():
		shove(decks[i], who[i], spot(kind).basis * Vector3(0, 0, -ALONG))
	var as_still := 0.0
	var as_us := Vector2.ZERO
	for i in 400:
		await step()
		if plain:
			as_still = maxf(as_still, off(place(decks[0], who[0]), place(decks[1], who[1])).x)
			as_us = most(as_us, off(place(decks[0], who[0]), place(decks[2], player)))
		if i > 2 and not who.any(is_shoved):
			break
	await step(20)
	var lies := place(decks[0], who[0])
	var slid := off(lies, from).x
	if plain:
		check(slid > 0.2 and as_still < 0.02, "%s: a crate that is shoved slides over the turning deck as over one that stands (%.2f m; %.1f cm off it at worst)" % [name, slid, as_still * 100.0])
		as_us = most(as_us, off(lies, place(decks[2], player)))
		check(at_first.x < 0.002 and as_us.x < 0.02 and as_us.y < 0.02, "...and a demon who looks like it goes the same way, and lies at the same place of the deck (%s off at worst)" % said(as_us))
	await step(60)
	var after := off(place(decks[0], who[0]), lies)
	check(slid > 0.2 and after.x < 0.002 and after.y < 0.002 and not who[0].has_meta("moved_to"), "%sa crate that was knocked %.2f m and came to rest on the deck rides on: a second later it is at the same place of it (%s off%s)" % [
			"..." if plain else name + ": ", slid, said(after), ", but \"moved_to\"" if who[0].has_meta("moved_to") else ""])
	if plain:
		# off its rim
		for i: int in [0, 2]:
			var p := place(decks[i], who[i]).origin
			shove(decks[i], who[i], Vector3(p.x, 0, p.z).normalized() * OUTWARD)
		for i in 400:
			await step()
			if i > 2 and not is_shoved(who[0]) and not is_shoved(player):
				break
		await step(75)   # (past the second that its knock.gd stays)
		var ends := [middle(who[0]), middle(player).translated(NEXT * -2.0)]
		var low := ends.map(func(e: Transform3D) -> float: return e.origin.y - PropLib.half_tall("crate", e.basis))
		var out := ends.map(func(e: Transform3D) -> float: return Vector2(e.origin.x - AT[kind].x, e.origin.z - AT[kind].z).length())
		# (as near as test_movers_round.gd has them that are pushed off a belt: _over_the_edge)
		var apart: float = ends[0].origin.distance_to(ends[1].origin)
		var tilt: float = ends[0].basis.y.angle_to(ends[1].basis.y)
		check(low.all(func(y: float) -> bool: return absf(y) < 0.01) and apart < 0.03 and tilt < 0.02,
				"...shoved harder, both fall off its rim, and lie on the ground at the same spot (%s m up, %s m from its middle; %.1f mm and %.2f deg apart)" % [
				low.map(func(y: float) -> float: return snappedf(y, 0.01)), out.map(func(d: float) -> float: return snappedf(d, 0.01)), apart * 1000.0, rad_to_deg(tilt)])
	await clear_up(rides, with[1])


# A demon becomes the crate that rides there, and the picture hangs in just that moment (their new look has to be built): they are to go on
# from where it was, by the time since it was put there.
func _taken_over(kind: String) -> void:
	var with := rides_with(kind, 1, 1)
	var on := deck(with[0][0])
	var crate: Node3D = with[1][0]
	Rides.round_begins(self, clock)
	await step(70)
	crate.collision_layer = 0   # (it stays, to be gone by)
	clock += 0.05
	Rides.preview_time = clock
	player.become_possessed("crate", crate.global_position, crate.global_rotation.y, -1)
	await step(20)
	var apart := off(place(on, player), place(on, crate))
	check(apart.x < 0.002 and apart.y < 0.002, "%s: a demon who takes over the crate on it, as the picture hangs for 0.05 s, rides on at its place (%s off)" % [kind, said(apart)])
	await clear_up(with[0], with[1])


# ---------------------------------------------------------------- left alone

# Once round with the deck, nobody touches them: a crate, us as one, and a decoy that looks like one. Then half a step more, for a picture.
func _once_round(kind: String, turned := 0.0, size := Vector3.ONE) -> void:
	var plain := size == Vector3.ONE
	var with := rides_with(kind, 3 if plain else 2, 1, turned, size)
	var rides: Array = with[0]
	var decks := rides.map(deck)
	var crate: Node3D = with[1][0]
	Rides.round_begins(self, clock)
	await step(70)
	await be("crate", decks[1], func() -> Transform3D: return place(decks[0], crate))
	var who := [crate, player]
	if plain:
		who.append(decoy(decks[2], place(decks[0], crate)))
		await step(30)
	var from := range(who.size()).map(func(i: int) -> Transform3D: return place(decks[i], who[i]))
	var strays := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var together := Vector2.ZERO
	for k in roundi(TURN[kind] / DT):
		await step()
		for i in who.size():
			strays[i] = most(strays[i], off(place(decks[i], who[i]), from[i]))
		together = most(together, off(place(decks[0], crate), place(decks[1], player)))
	check(strays[0].x < 0.002 and strays[1].x < 0.002 and strays[0].y < 0.002 and strays[1].y < 0.002 and together.x < 0.003,
			"%s: once round with the deck a crate keeps its place on it (%s off at worst), and so does a demon who looks like one (%s; %s from the crate)" % [
			kind if plain else "%s, resized and turned" % kind, said(strays[0]), said(strays[1]), said(together)])
	if plain:
		check(is_instance_valid(who[2]) and strays[2].x < 0.004 and strays[2].y < 0.004, "...and a decoy that looks like one (%s)" % said(strays[2]))
		# between two physics steps: a picture is drawn then as well, and a demon's glide goes on
		var worst := 0.0
		var least := INF
		for k in 5:
			await step()
			var was := place(decks[0], crate)
			var angle := deck(rides[0]).rotation.y
			var stood := middle(crate).origin
			Rides.preview_time = clock + DT * 0.5
			rides[0]._process(1.0 / 120.0)
			worst = maxf(worst, off(place(decks[0], crate), was).x)
			var due: float = absf(wrapf(deck(rides[0]).rotation.y - angle, -PI, PI)) * SPOT[kind][0]
			least = minf(least, middle(crate).origin.distance_to(stood) / maxf(due, 0.0001))
			Rides.preview_time = clock
		check(worst < 0.0005 and least > 0.9, "...half a step later, in a picture between two, the crate has gone on with the deck (%.1f mm off its place, %d %% of the way)" % [worst * 1000.0, roundi(least * 100.0)])
	await clear_up(rides, [crate])


# ---------------------------------------------------------------- a lever

func _stopped(kind: String) -> void:
	var with := rides_with(kind, 2, 1)
	var rides: Array = with[0]
	var decks := rides.map(deck)
	var crate: Node3D = with[1][0]
	Rides.round_begins(self, clock)
	await step(70)
	await be("crate", decks[1], func() -> Transform3D: return place(decks[0], crate))
	await step(120)
	var speed: float = TAU / TURN[kind]
	var most_deck := 0.0    # (in a step, as a share of the way it goes in one when it runs)
	var most_them := 0.0
	var together := Vector2.ZERO
	var angle := deck(rides[0]).rotation.y
	var at := [middle(crate).origin, middle(player).origin]
	var stood := []
	var stirs := 0.0
	var went := 0.0
	for k in 360:
		if k in [30, 210]:   # (stopped, and 3 s later set going again)
			for r in rides:
				Rides.set_still(r, k == 30, clock)
		await step()
		var turned := wrapf(deck(rides[0]).rotation.y - angle, -PI, PI)
		angle = deck(rides[0]).rotation.y
		most_deck = maxf(most_deck, absf(turned) / (speed * DT))
		for i in 2:
			var now := middle([crate, player][i]).origin
			most_them = maxf(most_them, now.distance_to(at[i]) / (speed * DT * float(SPOT[kind][0])))
			at[i] = now
		together = most(together, off(place(decks[0], crate), place(decks[1], player)))
		if k == 90:   # (a second later: it has come to its halt)
			stood = [angle, at[0], at[1]]
		elif k > 90 and k < 210:
			stirs = maxf(stirs, maxf(absf(wrapf(angle - stood[0], -PI, PI)), maxf(at[0].distance_to(stood[1]), at[1].distance_to(stood[2]))))
		elif k >= 210:
			went += turned
	check(most_deck < 1.5 and most_them < 1.5, "%s: stopped by a lever in the middle of a turn, and set going again, the deck never jumps, nor a crate on it, nor a demon who looks like one (%.2f and %.2f times their usual way at most in a step)" % [kind, most_deck, most_them])
	check(together.x < 0.003 and together.y < 0.003, "...the two stay together all the while (%s apart at worst)" % said(together))
	check(stirs < 0.0005 and went > speed * 1.5, "...nothing stirs while it stands (%.2f mm), and it goes on from there (%.2f rad)" % [stirs * 1000.0, went])
	await clear_up(rides, [crate])


# ---------------------------------------------------------------- on a sleigh, on a horse

# A small crate comes to rest on a figure of the running carousel, as after a knock: it rides there as we do, who stand there as one.
func _on_figures() -> void:
	var small := PropLib.scaled("crate", 0.6)
	var with := rides_with("carousel", 2, 0)
	var rides: Array = with[0]
	Rides.round_begins(self, clock)
	await step(40)
	for on: Array in [["sleigh", 3, -0.015, "seat"], ["horse", 0, -0.15, "back"]]:   # (kind, which, how far forward on it: between its back and its board, behind its neck)
		var figs := rides.map(func(r: Node3D) -> Node3D: return figure(r, on[1]))
		var top: float = Carousel.FIG_SHAPES[on[0]][0][3]
		var q := Transform3D(Basis(), Vector3(on[2], top + PropLib.height(small) * 0.5, 0))
		var real := prop(small, Transform3D(Basis(), Vector3(350, 0, 270)))
		var xf := stands_at(figs[0], q.translated(Vector3.DOWN * PropLib.height(small) * 0.5))
		real.global_transform = xf
		var rode: bool = Carousel.SLOTS[on[1]][0] == on[0] and Rides.came_to_rest(self, real, xf, Rides.host_now())
		await be(small, figs[1], func() -> Transform3D: return q)
		var strays := Vector2.ZERO
		var apart := Vector2.ZERO
		var low := INF
		var high := -INF
		var far := 0.0
		var began := middle(real).origin
		for k in 420:
			await step()
			strays = most(strays, off(place(figs[0], real), q))
			apart = most(apart, off(place(figs[0], real), place(figs[1], player)))
			low = minf(low, middle(real).origin.y)
			high = maxf(high, middle(real).origin.y)
			far = maxf(far, middle(real).origin.distance_to(began))
		var rise: float = BOB[0] * 2.0 if on[0] == "horse" else 0.0
		check(rode and strays.x < 0.002 and strays.y < 0.002 and far > 3.0 and absf(high - low - rise) < 0.01, "a small crate that comes to rest on a %s's %s rides there: round%s with it (%s off its place, %.2f m up and down)" % [
				on[0], on[3], ", up and down" if rise > 0.0 else "", said(strays), high - low])
		check(apart.x < 0.01 and apart.y < 0.01, "...as a demon does who stands there as one (%s apart at worst)" % said(apart))
		player.unpossess()
		player.teleport_to(Vector3(350, 0.1, 280))
		real.set_meta("moved_to", Vector3.ZERO)
		real.global_position = Vector3(350, 0, 200)
		await step(2)
	await clear_up(rides, [])


# ---------------------------------------------------------------- over a low edge, somewhere else

# What hangs over the edge of a ride goes by a rule of its own (knock.gd), and that sees no drop under 15 cm. For a while it went for the whole of every
# map that has a ride (Dec 27): a chair shoved half over the shrine's upper step went down into the side of it, and a demon who looked like it stayed on top.
const Shrine = preload("res://scripts/shrine.gd")
const AWAY := Vector3(330, 0, 460)   # (from the carousel's place)
const LANE := Vector3(0, 0, 12)      # from the real one to the bot, and on to us
const OFF_THE_SHRINE := [   # [what, how high the floor is it stands on (the shrine's upper step), how far its middle is from the edge, how it is turned, how hard it is shoved (m/s)]
	["furniture/chair_A", Shrine.STEP_TOP, 0.12, 0.0, 1.5], ["furniture/chair_A", Shrine.STEP_TOP, 0.12, 0.0, 2.0], ["crate", Shrine.STEP_TOP, 0.12, 0.0, 2.0],
	["crate", Shrine.STEP_TOP, 0.25, 0.5, 2.4]]
const OFF_A_SLAB := [["furniture/chair_A", 0.08, 0.12, 0.0, 1.5], ["crate", 0.1, 0.25, 0.5, 2.0], ["furniture/chair_A", 0.13, 0.12, 0.0, 1.5], ["crate", 0.145, 0.25, 0.5, 2.0]]

# (`near`: the ride is that far from the edge, all along it; 0: far away)
func _low_edges(kind: String, near: float, shoves: Array) -> void:
	var r: Node3D = load("res://scripts/hollow_buildings.gd").make(kind, 0)
	r.position = AT["carousel"]
	if near > 0.0:
		r.scale.x = 3.6   # (a long belt)
		r.rotation.y = PI * 0.5
		r.position = AWAY + LANE + Vector3(near + r.path.size().z * 0.5, 0, 0)
	main.world_root.add_child(r)
	Rides.round_begins(self, clock)
	for s: Array in shoves:
		var kind_of: String = s[0]
		var steps := []
		for i in 3:
			var step_of: Node3D
			if shoves == OFF_THE_SHRINE:
				step_of = Shrine.new()
				step_of.position = AWAY + LANE * i + Vector3(-1.2, 0, 0)
			else:
				step_of = StaticBody3D.new()
				var cs := CollisionShape3D.new()
				cs.shape = BoxShape3D.new()
				cs.shape.size = Vector3(4, s[1], 6)
				step_of.add_child(cs)
				step_of.position = AWAY + LANE * i + Vector3(-2, s[1] * 0.5, 0)
			main.world_root.add_child(step_of)
			steps.append(step_of)
		await step(2)
		var stands := Transform3D(Basis(Vector3.UP, s[3]), AWAY + Vector3(-s[2], s[1], 0))
		var it := prop(kind_of, stands)
		main._spawn_bot(kind_of, stands.origin + LANE)
		var bot: Node3D = main.demon_targets().back()
		bot.quiet = true
		bot.rotation.y = s[3]
		bot._fidget_timer = INF
		player.global_position = stands.origin + LANE * 2.0
		player.force_possess(kind_of)
		player.rotation.y = 0.0
		player.pivot.rotation.y = 0.0
		player.visual_root.rotation.y = s[3]
		player.velocity = Vector3.ZERO
		player.global_position = stands.origin + LANE * 2.0
		await step(20)
		var push := Vector3(s[4], 0, 0) * PropLib.shove_mass(kind_of)
		main.knock_prop(int(it.get_meta("prop_index")), push)
		main._shove_disguise(bot, push)
		main._shove_disguise(player, push)
		var from := middle(it).origin
		var worst := [Vector2.ZERO, Vector2.ZERO]   # (two steps running: test_prop_tell.gd on_the_way)
		var before := [Vector2.ZERO, Vector2.ZERO]
		for k in 180:
			await step()
			for i in 2:
				var now := off(middle(it), middle([bot, player][i]).translated(LANE * -(i + 1.0)))
				worst[i] = most(worst[i], now.min(before[i]))
				before[i] = now
		var lies := middle(it)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = BoxShape3D.new()
		q.shape.size = PropLib.dims(kind_of) - Vector3.ONE * 0.04
		q.transform = lies
		q.exclude = [it.get_rid()]
		var clear: bool = main.get_world_3d().direct_space_state.intersect_shape(q, 4).is_empty()
		check(worst[1].x < 0.02 and worst[1].y < 0.02 and worst[0].x < 0.02 and lies.origin.distance_to(from) > 0.1 and clear,
				"a %s shoved at %.1f m/s over %s, on a map with a %s %s: a demon who looks like it goes just as it does (%s apart at worst; a practice bot %s), and it lies %s (%.2f m on, %.2f m up)" % [
				kind_of.get_file(), s[4], "the shrine's upper step" if shoves == OFF_THE_SHRINE else "an edge of %.1f cm" % (s[1] * 100.0), kind, "far away" if near == 0.0 else "%.1f m from there" % near,
				said(worst[1]), said(worst[0]), "clear of the step" if clear else "in the side of the step", lies.origin.x - from.x, lies.origin.y - PropLib.half_tall(kind_of, lies.basis)])
		bot.queue_free()
		for b: Node in steps:
			b.queue_free()
		await clear_up([], [it])
	await clear_up([r], [])
