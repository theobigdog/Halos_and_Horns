# Props on the carousel (Sara, Dec 17: "When a player gets on the carousel as a prop, they do not rotate with the
# carousel - it goes through them and at one point Theo managed to fall into the carousel as a prop"). Run:
#   godot --headless -s res://tests/test_ride_props.gd
# The deck carries everything standing on it, and it has to carry the SAME things the same way or an angel could tell a
# disguise from a real prop by what it does on the turning deck (the anti-cheat promise): so a demon disguised as a prop
# is carried AND turned with the deck, exactly as the real loose props standing on it are (rides.gd _carry_props, from the
# host's clock, nothing sent), neither sinks into the deck, a prop that is knocked rides on from where it comes to rest, and
# a round disguise doesn't roll just from being carried. Also: a disguise standing off the deck is left alone.
# (The two beside each other, to the millimetre, on the merry-go-round as well: test_round_decks.gd.)
extends SceneTree

const ORG := Vector3(300, 0, 300)   # (well off the practice map)
const Carousel = preload("res://scripts/carousel.gd")
const MerryGoRound = preload("res://scripts/merry_go_round.gd")
const Rides = preload("res://scripts/rides.gd")
const PropLib = preload("res://scripts/prop_library.gd")

var main: Node
var failures := 0
var car: Node3D


func _initialize() -> void:
	seed(20261217)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


# Where a point is on the deck: [radius, angle round the ride's upright, height above the ride's origin].
func polar(p: Vector3) -> Array:
	var l: Vector3 = car.global_transform.affine_inverse() * p
	return [Vector2(l.x, l.z).length(), atan2(-l.z, l.x), l.y]


# Up to four spots on the deck, as [radius, angle on the deck, facing on the deck] (the deck carries whoever stands
# there, so a spot stays the same spot as it turns; the facing is kept with it, or a long or square disguise meets the
# drum at another angle by the time it's taken), where `form` stands clear of the drum, the poles and the figures right
# now, and still would with every figure bobbed all the way down (tried 0.2 and 0.4 m higher too). The figures and
# their poles fill the ring between 3 and 4 m at every moment of the turn: the clear rings are beside the drum and
# out by the rim. Spots at least 0.8 rad apart.
func clear_spots(player, form: String) -> Array:
	var shape: Shape3D = PropLib.make_shape(form)
	var h: float = PropLib.height(form)
	var spin: float = car._spin.rotation.y
	var out := []
	for r in [2.7, 4.3, 2.75, 4.25, 2.65]:
		for j in 72:
			var b := TAU * j / 72.0
			var at := ORG + Vector3(r, Carousel.DECK_TOP + 0.01, 0).rotated(Vector3.UP, b)
			var fits := true
			for lift in [0.0, 0.2, 0.4]:
				fits = fits and player._fits(shape, h, true, at + Vector3.UP * lift)
			if not fits:
				continue
			var a := wrapf(b - spin, -PI, PI)
			var apart := true
			for o: Array in out:
				apart = apart and absf(wrapf(float(o[1]) - a, -PI, PI)) > 0.8
			if apart:
				out.append([r, a, wrapf(player.rotation.y - spin, -PI, PI)])
			if out.size() >= 4:
				return out
	return out


func _run() -> void:
	await frames(5)
	main.start_practice()
	await frames(5)
	main.role = "demon"
	main.start_round()
	await frames(5)
	main.rescue_off = true   # (off the map on purpose)
	var player = main.player

	var slab := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(120, 1, 120)
	cs.shape = box
	slab.add_child(cs)
	main.world_root.add_child(slab)
	slab.global_position = ORG + Vector3(0, -0.5, 0)
	car = load("res://scripts/hollow_buildings.gd").make("carousel", 0)
	main.world_root.add_child(car)
	car.global_position = ORG
	await frames(5)
	check(car.part_at(ORG + Vector3(4.2, Carousel.DECK_TOP, 0), Rides.host_now()) == -1 and car.own(Rides.host_now() + 1.0) > car.own(Rides.host_now()), "the carousel carries and turns")

	# a real crate on the deck, and one well off it
	var on_deck := Vector3(3.5, Carousel.DECK_TOP, 0) + ORG
	var off_deck := ORG + Vector3(15, 0, 0)
	main._spawn_prop("crate", on_deck, Vector3.ZERO)
	main._spawn_prop("crate", off_deck, Vector3.ZERO)
	var crate: Node3D = main.props[main.props.size() - 2]
	var far_crate: Node3D = main.props[main.props.size() - 1]
	await frames(90)
	var a0: Array = polar(on_deck)
	var a1: Array = polar(crate.global_position)
	check(absf(a1[0] - a0[0]) < 0.02 and absf(a1[2] - a0[2]) < 0.02, "a real crate on the deck keeps its place on it (radius %.2f of %.2f, height %.2f of %.2f)" % [a1[0], a0[0], a1[2], a0[2]])
	# (it rides at the deck's own angle from the host's clock, measured from where it was placed: near angle 0 it has
	# barely moved, so compare with the deck, not with a fixed amount; Dec 17)
	check(absf(wrapf(a1[1] - a0[1] - car._spin.rotation.y, -PI, PI)) < 0.03, "and goes round with it, at the deck's angle (%.2f rad, deck %.2f)" % [wrapf(a1[1] - a0[1], -PI, PI), car._spin.rotation.y])
	var crate_turn := wrapf(crate.global_transform.basis.get_euler().y - 0.0, -PI, PI)
	check(absf(wrapf(crate_turn - car._spin.rotation.y, -PI, PI)) < 0.02, "turning to face as the deck does (crate yaw %.2f, deck %.2f)" % [crate_turn, car._spin.rotation.y])
	check(far_crate.global_position.distance_to(off_deck) < 0.01, "a crate off the deck stays put")

	# a knocked one rides on from where it came to rest (till Dec 26 it stayed there, and the deck went through under it)
	var was: Array = polar(crate.global_position)
	var turn0: float = car._spin.rotation.y
	var landed := crate.global_transform.translated(ORG - crate.global_position).rotated_local(Vector3.UP, 0.6)
	landed.origin = car.global_transform * Vector3(4.2, Carousel.DECK_TOP, 0).rotated(Vector3.UP, was[1] + 0.9)
	crate.global_transform = landed
	crate.set_meta("moved_to", landed.origin)
	check(Rides.came_to_rest(self, crate, landed, Rides.host_now()), "a knocked crate that comes to rest on the deck is on it")
	await frames(60)
	var now: Array = polar(crate.global_position)
	var turned := wrapf(car._spin.rotation.y - turn0, -PI, PI)
	check(turned > 0.2 and absf(now[0] - 4.2) < 0.02 and absf(wrapf(now[1] - was[1] - 0.9 - turned, -PI, PI)) < 0.03, "...and rides on from there (%.2f rad, the deck %.2f)" % [wrapf(now[1] - was[1] - 0.9, -PI, PI), turned])
	# (then put it well off the ride: a disguise carried round below isn't to run into it. Moved, not freed: props are kept by index.)
	Rides.let_go(self, crate)
	crate.global_position = ORG + Vector3(-15, 0, 0)
	crate.set_meta("moved_to", crate.global_position)
	crate.remove_meta("rides_from")
	await frames(2)
	check(crate.global_position.distance_to(ORG + Vector3(-15, 0, 0)) < 0.01, "...and one that was put off it stays there")

	# ---- a demon disguised as a prop, put on the deck, carried and turned ----
	for form in ["bench", "barrel", "crate"]:
		var ok_form := false
		player.unpossess()
		await frames(3)
		# (a spot on the deck with room for it NOW: the figures and their poles go round with the deck, so the old fixed
		# bearings 3.3 m out stood under a horse or a sleigh at some moments of the turn and the game rightly refused
		# the crate there, a third of the runs; Dec 18)
		var spots := clear_spots(player, form)
		if spots.size() < 4:
			print("  (only %d clear spot(s) for the %s this moment)" % [spots.size(), form])
		for spot in spots:
			player.unpossess()
			await frames(3)
			player.global_position = ORG + Vector3(spot[0], Carousel.DECK_TOP + 0.1, 0).rotated(Vector3.UP, spot[1] + car._spin.rotation.y)
			player.velocity = Vector3.ZERO
			await frames(25)
			player.rotation.y = spot[2] + car._spin.rotation.y
			player.force_possess(form)
			await frames(30)
			ok_form = player.possessed_type == form
			if ok_form:
				break
			var q: Array = polar(player.global_position)
			print("  (no %s at r %.1f, %.2f on the deck: stood at r %.2f, height %.2f, still '%s')" % [form, spot[0], spot[1], q[0], q[2], player.possessed_type])
		check(ok_form, "a demon becomes the %s on the deck" % form)
		if not ok_form:
			continue
		var p0: Array = polar(player.global_position)
		var yaw0: float = player.rotation.y - car._spin.rotation.y
		var lowest: float = p0[2]
		var swept := 0.0
		var prev: float = p0[1]
		var worst_r := 0.0
		var worst_yaw := 0.0
		for i in 150:
			await physics_frame
			var q: Array = polar(player.global_position)
			lowest = minf(lowest, q[2])
			swept += absf(wrapf(q[1] - prev, -PI, PI))
			prev = q[1]
			worst_r = maxf(worst_r, absf(q[0] - p0[0]))
			worst_yaw = maxf(worst_yaw, absf(wrapf(player.rotation.y - car._spin.rotation.y - yaw0, -PI, PI)))
		check(swept > 0.5, "the %s was taken round the deck (%.2f rad in 2.5 s)" % [form, swept])
		check(worst_r < 0.25, "it stayed the same distance from the middle (off by at most %.3f m)" % worst_r)
		check(worst_yaw < 0.08, "and turned with the deck, facing the same way on it (off by at most %.3f rad)" % worst_yaw)
		check(lowest > Carousel.DECK_TOP - 0.05 and player.is_on_floor(), "and never sank into it (lowest %.3f, deck top %.2f)" % [lowest, Carousel.DECK_TOP])
		check(player.possessed_type == form, "and is still the %s afterwards" % form)

	# ---- a round one doesn't roll from being carried ----
	player.unpossess()
	await frames(3)
	player.global_position = ORG + Vector3(3.2, Carousel.DECK_TOP + 0.6, 0)
	player.velocity = Vector3.ZERO
	await frames(25)
	player.force_possess("barrel")
	await frames(60)
	check(player._tumble.is_equal_approx(Basis()) or player._tumble.get_euler().length() < 0.05, "a round disguise carried round doesn't roll (tumble %.3f)" % player._tumble.get_euler().length())

	# ---- the cause of "fell into the carousel": round and box-shaped bodies dropped through the deck's convex-polygon
	# top at a seam, at some bearings and some moments of its turn. Drop each kind on it all the way round, the deck held
	# still at a few angles of its turn. ----
	var fell := []
	var tried := 0
	var drops := 0
	for angle_t in [0.0, 2.0, 5.5]:
		Rides.preview_time = car.since + angle_t
		await frames(3)
		for form in ["apple", "crate", "barrel"]:
			for k in 8:
				for r in [3.0, 4.1]:
					player.unpossess()
					await frames(2)
					var at := ORG + Vector3(r, Carousel.DECK_TOP + 0.4, 0).rotated(Vector3.UP, TAU * (k + 0.37) / 8.0)
					player.global_position = at
					player.velocity = Vector3.ZERO
					await frames(10)
					player.force_possess(form)
					await frames(12)
					tried += 1
					if player.possessed_type != form:
						continue   # (no room for it there: it was never dropped)
					drops += 1
					if player.global_position.y < Carousel.DECK_TOP - 0.1:
						fell.append("%s at %.1f rad, r %.1f, deck turned to %.1f" % [form, TAU * (k + 0.37) / 8.0, r, angle_t])
	# (...and through the merry-go-round's, which is one round slab)
	Rides.preview_time = car.since + 5.5
	var round_deck: Node3D = load("res://scripts/hollow_buildings.gd").make("merry_go_round", 0)
	main.world_root.add_child(round_deck)
	round_deck.global_position = ORG + Vector3(30, 0, 0)
	await frames(3)
	for form in ["apple", "crate", "barrel"]:
		for k in 8:
			for r in [0.9, 1.3]:
				player.unpossess()
				await frames(2)
				player.global_position = round_deck.global_position + Vector3(r, MerryGoRound.TOP + 0.4, 0).rotated(Vector3.UP, TAU * (k + 0.37) / 8.0)
				player.velocity = Vector3.ZERO
				await frames(10)
				player.force_possess(form)
				await frames(12)
				tried += 1
				if player.possessed_type != form:
					continue
				drops += 1
				if player.global_position.y < MerryGoRound.TOP - 0.1:
					fell.append("%s at %.1f rad, r %.1f of the merry-go-round" % [form, TAU * (k + 0.37) / 8.0, r])
	Rides.preview_time = -1.0
	check(fell.is_empty() and drops > tried / 2, "no disguise drops through the deck (%d dropped of %d tried; fell: %s)" % [drops, tried, str(fell.slice(0, 4))])
	player.unpossess()
	await frames(3)

	# ---- off the deck nothing is carried or turned ----
	player.global_position = ORG + Vector3(20, 0.2, 0)
	player.velocity = Vector3.ZERO
	await frames(20)
	var here: Vector3 = player.global_position
	var yaw: float = player.rotation.y
	await frames(60)
	check(player.global_position.distance_to(here) < 0.02 and absf(wrapf(player.rotation.y - yaw, -PI, PI)) < 0.01, "a disguise away from the ride isn't moved or turned")

	print("test_ride_props: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)
