# The conveyor belt and the big wheel (Dec 25): what they do to whatever is on them. Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_movers.gd
# The anti-cheat promise again (test_ride_props.gd): a real prop's place follows from the ride's clock and from nothing else,
# the same on every screen, and a disguise on the ride is taken along alike. So: goods keep their place and their spacing on
# the belt, all the way round, and turn with it; cabins stay upright with all that is in them; a stopped ride stops where it
# is and goes on from there, and somebody who joins sees the same; what doesn't fit through a hatch waits at the wall; nothing
# falls through; nobody is pressed into the ground.
# The rides' clock is the test's own here (Rides.preview_time, one step a physics frame): the same run every time.
# How a player's step, the host's checks, the clock and the levers use them: test_movers_riding.gd.
extends SceneTree

const ORG := Vector3(300, 0, 300)   # (well off the practice map)
const Rides = preload("res://scripts/rides.gd")
const Belt = preload("res://scripts/conveyor_belt.gd")
const Wheel = preload("res://scripts/big_wheel.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const MapData = preload("res://scripts/map_data.gd")
const DT := 1.0 / 60.0

var main: Node
var player
var failures := 0
var clock := 1766700000.0   # (wall-clock seconds: as big as the real ones)


func _initialize() -> void:
	seed(20261225)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


# n physics steps of the rides' clock.
func step(n := 1) -> void:
	for i in n:
		clock += DT
		Rides.preview_time = clock
		await physics_frame


func ride(kind: String, at: Vector3, turned := 0.0, still := false, size := Vector3.ONE) -> Node3D:
	var r: Node3D = load("res://scripts/hollow_buildings.gd").make(kind, 0)
	r.scale = size
	r.position = at
	r.rotation.y = turned
	if still:
		Rides.set_still(r, true)
	main.world_root.add_child(r)
	return r


func box(c: Vector3, s: Vector3, turned := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = s
	b.add_child(cs)
	main.world_root.add_child(b)
	b.global_position = c
	b.rotation.y = turned
	return b


# A real prop at s, d on a belt (or anywhere, by `at`), turned.
func goods(kind: String, at: Vector3, turned := 0.0) -> StaticBody3D:
	main._spawn_prop(kind, at, Vector3(0, turned, 0))
	return main.props[main.props.size() - 1]


func on_belt(r: Node3D, s: float, d := 0.0) -> Vector3:
	return r._frame.global_transform * r.path.at(s, d, r.path.top)


func sd(r: Node3D, p: Vector3) -> Vector2:
	return r.path.along(r._frame.global_transform.affine_inverse() * p)


# How far apart two places are along the loop (signed).
func ahead(r: Node3D, a: float, b: float) -> float:
	return wrapf(b - a, -r.path.loop() * 0.5, r.path.loop() * 0.5)


# Gone from this world: moved far off and out of every ride's reach. (Props are kept by index, so never freed.)
func away(p: Node3D) -> void:
	p.set_meta("moved_to", Vector3.ZERO)
	p.global_position = ORG + Vector3(0, 0, -400.0 - 3.0 * int(p.get_meta("prop_index")))


func stand(at: Vector3, form := "") -> bool:
	player.unpossess()
	await step(2)
	player.global_position = at
	player.velocity = Vector3.ZERO
	await step(8)
	if form != "":
		player.force_possess(form)
		await step(6)
	return player.possessed_type == form


func _run() -> void:
	Rides.preview_time = clock
	await step(5)
	main.start_practice()
	await step(5)
	main.role = "demon"
	main.start_round()
	await step(5)
	main.rescue_off = true   # (off the map on purpose)
	main._belts_in = INF     # (nor is anything shoved off a belt it waits on: test_movers_round.gd)
	player = main.player
	box(ORG + Vector3(0, -0.5, 0), Vector3(200, 1, 200))
	await _paths()
	await _belt_goods()
	await _stop_and_go()
	await _walls()
	await _belt_people()
	await _wheel_goods()
	await _wheel_people()
	await _under_the_wheel()
	await _drops()
	await _sizes()
	await _in_a_round()
	Rides.preview_time = -1.0
	print("test_movers: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


# ---------------------------------------------------------------- the belt

func _paths() -> void:
	var worst := 0.0
	var jump := 0.0
	var bent := 0.0
	for c: Array in [[7.0, 1.5], [2.0, 1.0], [40.0, 6.0], [12.3, 2.71]]:
		var b := Belt.new()
		b.run = c[0]
		b.bend = c[1]
		var n := 2000
		for i in n:
			var s := b.loop() * i / n
			for d in [-0.7, 0.0, 0.65]:
				var back := b.along(b.at(s, d))
				worst = maxf(worst, maxf(absf(wrapf(back.x - s, -b.loop() * 0.5, b.loop() * 0.5)), absf(back.y - d)))
			jump = maxf(jump, b.at(s, 0.0).distance_to(b.at(s + b.loop() / n, 0.0)) - b.loop() / n)
			bent = maxf(bent, absf(wrapf(b.yaw(s + 0.01) - b.yaw(s), -PI, PI)) - 0.01 / b.bend)
	check(worst < 0.001, "a belt's place and its s and d say the same, all the way round, at four sizes (off by %.5f m)" % worst)
	check(jump < 0.0001 and bent < 0.0001, "...with no jump and no kink where straights and bends meet")


func _belt_goods() -> void:
	var r := ride("conveyor_belt", ORG, 0.6)
	await step(2)
	# (spacing and offsets of their own; where the map puts them is where they are at own time 0)
	var list := []
	for g: Array in [["crate", 0.6, 0.0, 0.3], ["barrel", 2.2, 0.15, 0.0], ["apple", 3.1, -0.45, 1.0], ["bench", 5.4, 0.0, 0.0], ["crate", 9.0, -0.2, 0.0], ["apple", 16.0, 0.6, 0.0]]:
		var p := goods(g[0], on_belt(r, g[1], g[2]), r.rotation.y + r.path.yaw(g[1]) + float(g[3]))
		list.append([p, g[1], g[2], g[3]])
	var beside := goods("crate", r._frame.global_transform * Vector3(0, 0, r.path.bend + 1.6))
	var beside_at := beside.global_position
	await step(5)
	check(r._riders.size() == 6, "six things put on the belt ride it, the crate on the floor beside it doesn't (%d)" % r._riders.size())
	var off := 0.0
	var side := 0.0
	var high := 0.0
	var askew := 0.0
	var gap := 0.0
	var fastest := 0.0
	var ends := {}
	var was: Vector3 = list[0][0].global_position
	var steps := ceili(r.path.loop() / Belt.SPEED * 60.0) + 30
	for i in steps:
		await step()
		var go: float = Belt.SPEED * r.own(clock)
		for l: Array in list:
			var at := sd(r, l[0].global_position)
			off = maxf(off, absf(ahead(r, l[1] + go, at.x)))
			side = maxf(side, absf(at.y - l[2]))
			high = maxf(high, absf(l[0].global_position.y - ORG.y - r.path.top))
			var fwd: Vector3 = l[0].global_transform.basis.x
			askew = maxf(askew, fwd.angle_to(Basis(Vector3.UP, r.rotation.y + r.path.yaw(at.x) + float(l[3])).x))
		gap = maxf(gap, absf(ahead(r, sd(r, list[0][0].global_position).x, sd(r, list[1][0].global_position).x) - 1.6))
		var x: float = (r._frame.global_transform.affine_inverse() * list[0][0].global_position).x
		ends[signi(int(x / (r.path.run * 0.5)))] = true
		fastest = maxf(fastest, list[0][0].global_position.distance_to(was) / DT)
		was = list[0][0].global_position
	check(off < 0.005 and side < 0.005, "once round (%d steps): everything stays at its place on the belt (off by %.4f along, %.4f across)" % [steps, off, side])
	check(gap < 0.005 and ends.size() == 3, "...and keeps its distance to the next, round both bends (%.4f m)" % gap)
	check(high < 0.002, "...standing on it (%.4f)" % high)
	check(askew < 0.01, "...and turning with it in the bends (%.4f rad)" % askew)
	check(absf(fastest - Belt.SPEED) < 0.02, "a crate on the middle line goes at the belt's speed, never faster (%.3f m/s)" % fastest)
	check(beside.global_position == beside_at, "the crate beside the belt hasn't moved")

	# one is knocked: it goes where the shove takes it, and stays there
	var hit: StaticBody3D = list[4][0]
	var index := int(hit.get_meta("prop_index"))
	main.knock_prop(index, Vector3(0, 1.0, 0) + (r._frame.global_transform.basis * r.path.outward(r._frame.global_transform.affine_inverse() * hit.global_position)) * 6.0)
	await step(2)
	check(not r._riders.has(hit.get_instance_id()), "a crate that is hit stops riding")
	for i in 600:
		await step()
		var k := hit.get_node_or_null("Knock")
		if k == null or not k.is_physics_processing():
			break
	var lay := hit.global_position
	await step(120)
	check(hit.global_position.distance_to(lay) < 0.001 and r._riders.size() == 5, "...and stays where it landed while the belt runs on (%.2f m off the middle line)" % sd(r, lay).y)

	# what the host and the legs are told
	var over: Vector3 = on_belt(r, 3.0) + Vector3.UP * 0.05
	check(absf(Rides.carried_velocity(self, over).length() - Belt.SPEED) < 0.01, "a body on the belt is carried at %.1f m/s, for its legs too" % Belt.SPEED)
	check(absf(Rides.carry_speed(self, over) - Belt.SPEED) < 0.001 and Rides.rise_speed(self, over) == 0.0, "the host allows that much over the belt, and no lift")
	check(Rides.carry_speed(self, on_belt(r, 3.0, 1.3)) == 0.0 and Rides.carry_speed(self, over + Vector3.UP * 3.0) == 0.0 and Rides.carry_speed(self, over + Vector3.DOWN * 0.5) == 0.0,
			"...and nothing beside it, high above it or at its foot")
	var bend_v: float = r.path.speed_at(r.path.at(r.path.run + 1.0, 0.6, r.path.top), 0.0)
	check(absf(bend_v - Belt.SPEED * (1.0 + 0.6 / r.path.bend)) < 0.001, "in a bend it takes the outside round faster (%.2f m/s)" % bend_v)
	var pushed := [r.turned_at(on_belt(r, r.path.run + 1.0), -1, clock, clock + 0.5), r.turned_at(on_belt(r, 2.0), -1, clock, clock + 0.5)]
	check(absf(pushed[0] - Belt.SPEED * 0.5 / r.path.bend) < 0.001 and pushed[1] == 0.0, "turned_at: it turns a body in the bends (%.2f rad in half a second), not on the straights" % pushed[0])
	for l: Array in list:
		away(l[0])
	away(beside)
	r.free()
	await step(2)


func _stop_and_go() -> void:
	var r := ride("conveyor_belt", ORG)
	var crate := goods("crate", on_belt(r, 1.0))
	var w := ride("big_wheel", ORG + Vector3(0, 0, 40))
	var load_at: Vector3 = w.path.pin(3, 0.0) + Vector3(0.2, -Wheel.HANG, 0.1)
	var keg := goods("barrel", w.global_transform * load_at)
	await step(20)
	check(r._riders.size() == 1 and w._riders.size() == 1, "a crate on the belt, a barrel in a cabin")
	for pair: Array in [[r, crate, Belt.SPEED, "belt"], [w, keg, Wheel.RIM_SPEED, "wheel"]]:
		var it: Node3D = pair[0]
		var p: Node3D = pair[1]
		var top: float = pair[2]
		var moved := []
		it.switch(false, clock)
		var was := p.global_position
		for i in 120:
			await step()
			moved.append(p.global_position.distance_to(was) / DT)
			was = p.global_position
		var rough := 0.0
		for i in moved.size() - 1:
			rough = maxf(rough, moved[i + 1] - moved[i])
		check(moved.max() < top * 1.03 and rough < 0.05 and moved[60] < 0.001 and moved[10] > top * 0.5, "the %s stops where it is within a second, slowing down all the way (%.2f m/s, then %.2f, then %.2f)" % [pair[3], moved[0], moved[24], moved[60]])
		var stood := p.global_position
		await step(200)
		check(p.global_position == stood, "...and stands still")
		var o: float = it.own(clock)
		it.switch(true, clock)
		moved = []
		for i in 120:
			await step()
			moved.append(p.global_position.distance_to(was) / DT)
			was = p.global_position
		check(moved[0] < top * 0.1 and moved.max() < top * 1.03 and absf(moved[-1] - top) < 0.02, "...then goes on from there, not from where the clock has got to (%.2f, %.2f, %.2f m/s)" % [moved[0], moved[24], moved[-1]])
		check(absf(it.own(clock) - o - 1.6) < 0.03, "...having lost the time it stood (its own clock: %.2f s on in two seconds)" % (it.own(clock) - o))
	# somebody is told a fifth of a second late
	var a: float = r.own(clock)
	var late := clock - 0.2
	r.switch(false, late)
	check(absf(r.own(clock) - a) * Belt.SPEED < 0.04, "word of a stop that comes 0.2 s late moves the goods by %.1f cm" % (absf(r.own(clock) - a) * 120.0))
	await step(100)
	# ...or a step reaches back over the switch: it is as long as the belt went, no longer
	r.switch(true, clock)
	await step(5)
	var span: Vector3 = r.carry(on_belt(r, 1.0), -1, clock - 1.0, clock)
	var went: float = Belt.SPEED * (r.own(clock) - r.own(clock - 1.0))
	check(absf(span.distance_to(on_belt(r, 1.0)) - went) < 0.001 and went < 0.02, "a long step over a switch carries as far as the belt went (%.3f m)" % went)
	await step(77)
	# somebody joins: another copy of the ride, told one mark
	var twin := ride("conveyor_belt", ORG + Vector3(0, 0, 80))
	twin.set_time_mark(r.time_mark())
	var twin_crate := goods("crate", on_belt(twin, 1.0))
	await step(5)
	check((twin_crate.global_position - twin.global_position).distance_to(crate.global_position - r.global_position) < 0.0005, "somebody who joins has the crate where everybody has it, from one mark (%s)" % [r.time_mark()])
	await step(90)
	check((twin_crate.global_position - twin.global_position).distance_to(crate.global_position - r.global_position) < 0.0005, "...and it stays so")
	# the lever's way in, and a new round
	Rides.set_still(r, true)
	await step(80)
	var held_at := crate.global_position
	await step(30)
	check(crate.global_position == held_at, "set_still stops a belt on the map where it is")
	r.begin(clock)
	check(r.own(clock) == 0.0 and r.time_mark() == [clock], "begin: as the map has it again, from now on")
	# a ride the map has standing still: everything where the map put it, till somebody starts it
	var asleep := ride("conveyor_belt", ORG + Vector3(0, 0, 100), 0.0, true)
	var put := on_belt(asleep, 6.0, 0.2)
	var slept := goods("crate", put)
	await step(60)
	check(slept.global_position.distance_to(put) < 0.0005, "on a belt that starts still, goods stand where the map put them")
	asleep.switch(true, clock)
	await step(120)
	check(absf(ahead(asleep, 6.0, sd(asleep, slept.global_position).x) - Belt.SPEED * 1.6) < 0.03, "...and set off from there (%.2f m in two seconds)" % ahead(asleep, 6.0, sd(asleep, slept.global_position).x))
	for p in [crate, keg, twin_crate, slept]:
		away(p)
	for n in [r, w, twin, asleep]:
		n.free()
	await step(2)


# A wall over the belt at s on a straight, with a hatch `wide` by `high` over it.
func hatch(r: Node3D, x: float, z: float, wide: float, high: float) -> void:
	var top: float = r.path.top
	var c: Vector3 = r.global_position + Vector3(x, 0, z)
	box(c + Vector3(0, 1.5, wide * 0.5 + 1.0), Vector3(0.2, 3.0, 2.0))
	box(c + Vector3(0, 1.5, -wide * 0.5 - 0.35), Vector3(0.2, 3.0, 0.7))
	box(c + Vector3(0, top + high + 0.6, 0), Vector3(0.2, 1.2, wide + 0.02))


func _walls() -> void:
	# the front lane's hatch lets both teams through, the back lane's demons only
	var r := ride("conveyor_belt", ORG, 0.0, true)
	hatch(r, 2.0, r.path.bend, 1.1, 1.3)
	hatch(r, 0.0, -r.path.bend, 0.55, 1.3)
	var s_both: float = r.path.run * 0.5 + 2.0
	var s_small: float = r.path.run * 1.5 + PI * r.path.bend
	var crate := goods("crate", on_belt(r, 0.6))
	var bench_long := goods("bench", on_belt(r, 2.2))
	var bench_wide := goods("bench", on_belt(r, 4.0), PI * 0.5)
	var apple := goods("apple", on_belt(r, 3.3, 0.1))
	await step(3)
	r.switch(true, clock)
	var in_wall := 0
	var passed := {}
	for i in 1500:
		await step()
		for p: StaticBody3D in [crate, bench_long, bench_wide, apple]:
			if i % 5 == 0:
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = PropLib.make_shape(p.get_meta("prop_type"))
				q.transform = p.global_transform * Transform3D(Basis(), Vector3.UP * (PropLib.height(p.get_meta("prop_type")) * 0.5 + 0.01))
				for h in root.get_world_3d().direct_space_state.intersect_shape(q, 16):
					if Belt.is_wall(h["collider"]):
						in_wall += 1
			var s := sd(r, p.global_position).x
			if absf(s - s_both) < 0.05:
				passed[str(p.get_meta("prop_index")) + "both"] = true
			if absf(s - s_small) < 0.05:
				passed[str(p.get_meta("prop_index")) + "small"] = true
	var through := func(p: StaticBody3D, which: String) -> bool: return passed.has(str(p.get_meta("prop_index")) + which)
	check(in_wall == 0, "nothing on the belt is ever inside a wall (%d times)" % in_wall)
	check(through.call(crate, "both") and through.call(bench_long, "both") and through.call(apple, "both"), "a crate, a bench lengthways and an apple go through the hatch for both teams")
	check(through.call(bench_long, "small") and through.call(apple, "small"), "...the apple and the bench (half a metre wide) through the demons' too")
	check(not through.call(crate, "small") and not through.call(bench_wide, "both"), "a crate doesn't go through the demons' hatch, nor a bench lying across through the big one")
	var held: Array = r.held_props().map(func(e): return e[0])
	check(held.size() == 2 and crate in held and bench_wide in held, "...they wait at the wall, and held_props knows them (%s)" % [r.held_props().map(func(e): return "%s %.1f s" % [e[0].get_meta("prop_type"), e[1]])])
	var front := s_both - 0.1 - PropLib.dims("bench").z * 0.5 - sd(r, bench_wide.global_position).x
	check(front > -0.002 and front < 0.01, "...right up against it (%.1f mm short)" % (front * 1000.0))
	var at := bench_wide.global_position
	await step(120)
	check(bench_wide.global_position == at, "...and stay there")
	# the same question for people: how far can a body go from s = 0?
	var ask := func(rad: float, tall: float) -> float:
		var cap := CapsuleShape3D.new()
		cap.radius = rad
		cap.height = tall
		return r.way_ahead(cap, Transform3D(Basis(), on_belt(r, 0.1) + Vector3.UP * tall * 0.5))
	var up: float = ask.call(0.35, 1.7)
	var down: float = ask.call(0.35, 1.05)
	var demon: float = ask.call(0.35 * 0.6 * 1.1, 1.7 * 0.6 * 1.1)
	check(absf(up - (s_both - 0.1 - 0.1)) < 0.4 and up < s_both, "an angel standing up is held at the first hatch (%.2f m on)" % up)
	check(down > s_both and down < s_small, "...crouching they pass it, and are held at the demons' (%.2f m on)" % down)
	check(demon == INF, "a demon passes both")
	# a belt that has long been running: what doesn't fit is at its wall from the first, not past it
	var run_on := ride("conveyor_belt", ORG)
	run_on.begin(clock - 100.0)
	run_on.path.top = r.path.top
	for p in [crate, bench_long, bench_wide, apple]:
		away(p)
	r.free()
	var early := goods("bench", on_belt(run_on, 4.0), PI * 0.5)
	await step(6)
	check(sd(run_on, early.global_position).x < s_both and sd(run_on, early.global_position).x > 4.0 and run_on.held_props().size() == 1, "on a belt that has long been running it waits there from the first (s %.2f)" % sd(run_on, early.global_position).x)
	away(early)
	run_on.free()
	for b in main.world_root.get_children():
		if b is StaticBody3D and b.global_position.distance_to(ORG) < 20.0 and b.global_position.y > 0.5:
			b.free()
	await step(2)


func _belt_people() -> void:
	var r := ride("conveyor_belt", ORG)
	await step(2)
	for form in ["", "crate", "barrel", "bench"]:
		# (on the front straight now, so that it goes round a bend within the time)
		var go: float = Belt.SPEED * r.own(clock)
		var ok: bool = await stand(on_belt(r, 0.8) + Vector3.UP * 0.05, form)
		var who := "a demon" if form == "" else "a demon as a %s" % form
		check(ok and player.is_on_floor() and absf(player.global_position.y - ORG.y - r.path.top) < 0.05, "%s stands on the belt" % who)
		var a := sd(r, player.global_position)
		var o: float = r.own(clock)
		var off := 0.0
		var side := 0.0
		var low := INF
		var steps := ceili(r.path.loop() / Belt.SPEED * 60.0)
		for i in steps:
			await step()
			var b := sd(r, player.global_position)
			off = maxf(off, absf(ahead(r, a.x + Belt.SPEED * (r.own(clock) - o), b.x)))
			side = maxf(side, absf(b.y - a.y))
			low = minf(low, player.global_position.y - ORG.y - r.path.top)
		check(off < 0.03 and side < 0.03 and low > -0.03, "...and is taken once round it just as the goods are (off by %.3f along, %.3f across, %.3f down)" % [off, side, low])
		if form == "barrel":
			check(player._tumble.get_euler().length() < 0.05, "...not rolling for it")
	# beside it, on the floor and on the island, nobody is moved
	for at: Vector3 in [Vector3(0, 0.05, r.path.bend + 1.6), Vector3(0, r.path.top + 0.02, 0)]:
		await stand(ORG + at)
		var here: Vector3 = player.global_position
		await step(60)
		check(player.global_position.distance_to(here) < 0.02, "standing %s it moves nobody" % ("beside the belt" if at.z > 0.0 else "on its island"))
	r.free()
	await step(2)


# ---------------------------------------------------------------- the wheel

func _wheel_goods() -> void:
	var r := ride("big_wheel", ORG, 0.4)
	var list := []
	for g: Array in [["crate", 0, Vector3(0.3, 0, 0.1), 0.2], ["barrel", 2, Vector3(-0.3, 0, 0), 0.0], ["apple", 5, Vector3(0, 0, -0.6), 1.0], ["bench", 7, Vector3(0, 0, 0.3), 0.0]]:
		var rel: Vector3 = (g[2] as Vector3) + Vector3.DOWN * Wheel.HANG
		list.append([goods(g[0], r.global_transform * (r.path.pin(g[1], 0.0) + rel), r.rotation.y + float(g[3])), g[1], rel, g[3]])
	await step(5)
	check(r._riders.size() == 4, "goods in four cabins")
	var off := 0.0
	var tilt := 0.0
	var askew := 0.0
	var near := INF
	var high := 0.0
	var cabins: Array = r._frame.get_children().filter(func(c): return str(c.name).begins_with("Cabin"))
	for i in 3700:
		await step()
		for l: Array in list:
			var c: Node3D = cabins[l[1]]
			off = maxf(off, (c.global_transform.affine_inverse() * l[0].global_position).distance_to(l[2]))
			askew = maxf(askew, l[0].global_transform.basis.x.angle_to(Basis(Vector3.UP, r.rotation.y + float(l[3])).x))
			high = maxf(high, l[0].global_position.y)
		for c: Node3D in cabins:
			tilt = maxf(tilt, c.global_transform.basis.y.angle_to(Vector3.UP))
		if i % 20 == 0:
			for k in cabins.size():
				var d: Vector3 = cabins[k].position - cabins[(k + 1) % cabins.size()].position
				near = minf(near, maxf(absf(d.x) - Wheel.ROOF.x - 0.06, absf(d.y) - (Wheel.HANG + 0.12 + 0.1)))
	check(cabins.size() == 10 and tilt < 0.0001, "once round, ten cabins stay upright (%.5f rad)" % tilt)
	check(off < 0.001 and askew < 0.001, "...everything in them stays where it stood (%.4f m, %.4f rad)" % [off, askew])
	check(high > ORG.y + Wheel.FLOOR_Y + 2.0 * Wheel.RADIUS - 0.05, "...all the way up to %.1f m" % (high - ORG.y))
	check(near > 0.5, "...and no cabin comes nearer than %.2f m to the next" % near)
	var p: Vector3 = cabins[4].global_transform * Vector3(0, -Wheel.HANG + 0.05, 0)
	check(absf(Rides.carry_speed(self, p) - Wheel.RIM_SPEED) < 0.001 and absf(Rides.rise_speed(self, p) - Wheel.RIM_SPEED) < 0.001, "the host allows a cabin's own speed, sideways and up (%.2f m/s)" % Wheel.RIM_SPEED)
	check(Rides.carry_speed(self, r.global_transform * Vector3(0, 0.1, 0)) == 0.0 and Rides.rise_speed(self, r.global_transform * Vector3(0, Wheel.FLOOR_Y + 0.1, 2.0)) == 0.0, "...and none on the ground under it, or on its deck")
	for l: Array in list:
		away(l[0])
	r.free()
	await step(2)


func _wheel_people() -> void:
	var r := ride("big_wheel", ORG)
	await step(2)
	var cabins: Array = r._frame.get_children().filter(func(c): return str(c.name).begins_with("Cabin"))
	# getting on: how long is a cabin's floor within a step of the deck?
	var good := 0
	for i in 361:
		var p: Vector3 = r.path.pin(0, (i - 180) * DT * 2.0)
		if p.y - Wheel.HANG - Wheel.FLOOR_Y < 0.3 and absf(p.x) < 2.2:
			good += 2
	check(good / 60.0 > 4.0, "a cabin is within a step of the deck for %.1f s of its turn" % (good / 60.0))
	for form: String in ["", "crate", "bench"]:
		# the cabin that is on its way up
		var k := -1
		for i in cabins.size():
			var rel: Vector3 = cabins[i].position - Vector3(0, r.path.axle(), 0)
			if rel.x > 3.0 and rel.y < 0.0:
				k = i
		var c: Node3D = cabins[k]
		var ok: bool = await stand(c.global_position + Vector3(0, -Wheel.HANG + 0.1, 0.05), form)
		var who := "a demon" if form == "" else "a demon as a %s" % form
		check(ok and player.is_on_floor(), "%s stands in a cabin" % who)
		var rel0: Vector3 = player.global_position - c.global_position
		var off := 0.0
		var high := 0.0
		var lost := 0
		for i in 3600:
			await step()
			off = maxf(off, (player.global_position - c.global_position).distance_to(rel0))
			high = maxf(high, player.global_position.y - ORG.y)
			lost += 0 if player.is_on_floor() else 1
		check(off < 0.05 and high > 15.0, "...and is taken once round in it, %.1f m up (off by %.3f m, off its floor %d steps of 3600)" % [high, off, lost])
	# standing with half a body out of the open side, past the rings: held or pushed, never lost
	var c0: Node3D = cabins[0]
	await stand(c0.global_position + Vector3(0.1, -Wheel.HANG + 0.1, 0.78))
	var least := INF
	for i in 3600:
		await step()
		least = minf(least, player.global_position.y - ORG.y)
	check(least > -0.05, "standing on a cabin's very edge for a whole turn ends nowhere bad (%s from its pin, lowest %.2f m)" % [(player.global_position - c0.global_position).snapped(Vector3.ONE * 0.01), least])
	r.free()
	await step(2)


func _under_the_wheel() -> void:
	var r := ride("big_wheel", ORG)
	await step(2)
	# the lowest any cabin's underside gets, from what is drawn as well as what is solid
	var c: Node3D = r._frame.get_node("Cabin0")
	var low := INF
	for mi in c.find_children("*", "MeshInstance3D", true, false):
		low = minf(low, (mi.transform * mi.get_aabb()).position.y)
	low += Wheel.FLOOR_Y + Wheel.HANG
	check(low > 2.38, "the lowest cabin leaves %.2f m free under it: the tallest angel (2.38 m) walks about there" % low)
	# a real body of that size, right under it while two cabins go by
	var tall := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = CapsuleShape3D.new()
	cs.shape.radius = 0.49
	cs.shape.height = 2.38
	cs.position.y = 1.19
	tall.add_child(cs)
	main.world_root.add_child(tall)
	tall.global_position = ORG + Vector3(0.2, 0.01, 0.1)
	var worst := 0.0
	for i in 760:
		await step()
		tall.velocity.y -= 16.0 * DT
		tall.move_and_slide()
		worst = maxf(worst, tall.global_position.distance_to(ORG + Vector3(0.2, 0.0, 0.1)))
	check(worst < 0.02 and tall.is_on_floor(), "...and isn't touched while two cabins go by (moved %.3f m)" % worst)
	tall.free()
	# things too tall for it (blown-up props): shoved aside or squeezed, but not into the ground
	for big: Array in [["barrel", 2.6], ["barrel", 2.7], ["yard_umbrella_red", 1.2], ["yard_umbrella_red", 1.4], ["med_banner", 1.25]]:
		var form := PropLib.scaled(big[0], big[1])
		await stand(ORG + Vector3(0, 0.05, 0), "")
		# (it changes there with a cabin to either side, both as far off as they get)
		for i in 400:
			await step()
			var nearest := INF
			for k in r.path.count:
				var p: Vector3 = r.path.pin(k, r.own(clock))
				if p.y < r.path.axle():
					nearest = minf(nearest, absf(p.x))
			if nearest > 2.08:
				break
		player.force_possess(form)
		await step(2)
		if player.possessed_type != form:
			check(false, "no room to be a %s %.2f m tall between two cabins" % [big[0], PropLib.height(form)])
			continue
		var least := INF
		for i in 760:
			await step()
			least = minf(least, player.global_position.y - ORG.y)
		var at: Vector3 = player.global_position - ORG
		# (a barrel blown up that far is wider than the gap between two cabins, so it can't get out of the way: it goes in by
		# as much as it is too tall, and comes up again)
		var deep: float = 0.05 if big[0] != "barrel" else PropLib.height(form) - low + 0.05
		check(least > -deep and at.y > -0.05, "a %s %.2f m tall under it is on the ground again after two cabins (lowest %.3f, ends at %s)" % [big[0], PropLib.height(form), least, at.snapped(Vector3.ONE * 0.01)])
	# standing on something there: a head in the way of a cabin's floor
	var keg := goods(PropLib.scaled("barrel", 1.6), ORG + Vector3(0, 0, 0))
	await stand(ORG + Vector3(0, PropLib.height("barrel") * 1.6 + 0.1, 0))
	var deepest := INF
	for i in 760:
		await step()
		deepest = minf(deepest, player.global_position.y - ORG.y)
	check(deepest > -0.05, "a demon on top of a barrel there ends up beside it, not in the ground (lowest %.2f, now %s)" % [deepest, (player.global_position - ORG).snapped(Vector3.ONE * 0.01)])
	away(keg)
	player.unpossess()
	r.free()
	await step(2)


# ---------------------------------------------------------------- both

# The carousel's deck once let round and box-shaped bodies through at its seams (test_ride_props.gd): so drop them.
func _drops() -> void:
	var r := ride("conveyor_belt", ORG)
	var w := ride("big_wheel", ORG + Vector3(0, 0, 40))
	await step(3)
	var fell := []
	var dropped := 0
	var tried := 0
	for form in ["apple", "crate", "barrel", "bench"]:
		for k in 24:
			var s: float = r.path.loop() * (k + 0.37) / 24.0
			for d in [-0.5, 0.0, 0.5]:
				tried += 1
				await stand(on_belt(r, s, d) + Vector3.UP * 0.4)
				player.force_possess(form)
				await step(14)
				if player.possessed_type != form:
					continue
				dropped += 1
				if player.global_position.y < ORG.y + r.path.top - 0.05 and absf(sd(r, player.global_position).y) < 0.75:
					fell.append("%s at s %.1f, d %.1f: %.2f" % [form, s, d, player.global_position.y - ORG.y])
	check(fell.is_empty() and dropped > tried * 0.8, "nothing falls through the belt (%d dropped of %d; %s)" % [dropped, tried, fell.slice(0, 4)])
	fell = []
	dropped = 0
	tried = 0
	for form in ["apple", "crate", "barrel", "bench"]:
		for k in w.path.count:
			for x in [-0.4, 0.3]:
				var c: Node3D = w._frame.get_node("Cabin%d" % k)
				tried += 1
				await stand(c.global_position + Vector3(x, -Wheel.HANG + 0.3, 0.0))
				player.force_possess(form)
				await step(14)
				if player.possessed_type != form:
					continue
				dropped += 1
				var over: float = player.global_position.y - c.global_position.y + Wheel.HANG
				if over < -0.05:
					fell.append("%s in cabin %d: %.2f" % [form, k, over])
	check(fell.is_empty() and dropped > tried * 0.8, "nothing falls through a cabin's floor (%d dropped of %d; %s)" % [dropped, tried, fell.slice(0, 4)])
	player.unpossess()
	# real props, let fall by the game's own shoving (knock.gd): on the running belt, and in the cabins of a wheel at rest
	player.global_position = ORG + Vector3(60, 0.1, 0)
	w.switch(false, clock)
	await step(60)
	var put := []
	for i in 12:
		var kind: String = ["apple", "crate", "barrel", "bench"][i % 4]
		var s: float = r.path.loop() * (i + 0.3) / 12.0
		put.append([goods(kind, on_belt(r, s) + Vector3.UP * 0.5, r.path.yaw(s)), ORG.y + r.path.top, "%s on the belt at s %.1f" % [kind, s]])
	for k in mini(8, w.path.count):
		var kind: String = ["apple", "crate", "barrel", "bench"][k % 4]
		var c: Node3D = w._frame.get_node("Cabin%d" % k)
		put.append([goods(kind, c.global_position + Vector3(0, -Wheel.HANG + 0.5, 0)), c.global_position.y - Wheel.HANG, "%s in cabin %d" % [kind, k]])
	for l: Array in put:
		main.knock_prop(int(l[0].get_meta("prop_index")), Vector3(0.0, 0.3, 0.0))
	await step(300)
	fell = []
	for l: Array in put:
		var knock: Node = l[0].get_node_or_null("Knock")
		if (knock != null and knock.is_physics_processing()) or absf(l[0].global_position.y - float(l[1])) > 0.03:
			fell.append("%s: %.2f" % [l[2], l[0].global_position.y - float(l[1])])
	check(fell.is_empty(), "%d real props let fall come to rest on the belt and on the cabins' floors (%s)" % [put.size(), fell])
	for l: Array in put:
		away(l[0])
	r.free()
	w.free()
	await step(2)


func _sizes() -> void:
	# a piece's size makes the loop longer or wider, and the wheel bigger: never the belt or a cabin
	var r := ride("conveyor_belt", ORG, 0.3, false, Vector3(2.0, 1.0, 1.7))
	await step(2)
	var full := Belt.size() * Vector3(2.0, 1.0, 1.7)
	check(r._frame.global_transform.basis.get_scale().is_equal_approx(Vector3.ONE), "a resized belt isn't stretched")
	check(absf(r.path.run + 2.0 * (r.path.bend + Belt.EDGE) - full.x) < 0.02 and absf(2.0 * (r.path.bend + Belt.EDGE) - full.z) < 0.02, "...its loop is as long and as wide as was asked for (straights %.2f m, bends %.2f m)" % [r.path.run, r.path.bend])
	var crate := goods("crate", on_belt(r, 3.0, 0.1), 0.3)
	await step(240)
	check(absf(ahead(r, 3.0 + Belt.SPEED * r.own(clock), sd(r, crate.global_position).x)) < 0.005, "...and carries as any other")
	r.scale = Vector3.ONE
	await step(1)
	for i in 20:
		await process_frame
	check(is_equal_approx(r.path.run, Belt.RUN) and is_equal_approx(r.path.bend, Belt.BEND), "resized on the map (Creative), it is built again")
	away(crate)
	r.free()
	for k: float in [0.4, 1.5]:
		var w := ride("big_wheel", ORG, 0.0, false, Vector3.ONE * k)
		await step(2)
		var c: Node3D = w._frame.get_node("Cabin0")
		check(c.global_transform.basis.get_scale().is_equal_approx(Vector3.ONE) and w.path.radius == Wheel.RADII[0 if k < 1.0 else 1] and 2.0 * w.path.radius * sin(PI / w.path.count) > 3.9,
				"a wheel at size %.1f: %.1f m to the pins, %d cabins of the same size" % [k, w.path.radius, w.path.count])
		w.free()
	await step(2)


# The whole way: a map with both on it, their goods placed on it, a round begun, its props settled.
func _in_a_round() -> void:
	var belt := Belt.new()
	var wheel := Wheel.new()
	var pieces := [{"type": "building", "kind": "conveyor_belt", "pos": [-8, 0, 0]}, {"type": "building", "kind": "big_wheel", "pos": [10, 0, 0], "look": 1},
			{"type": "building", "kind": "conveyor_belt", "pos": [-8, 0, 14], "still": true, "look": 2, "color": "#336699"}]
	var want := []
	for s: float in [1.0, 3.0, 9.0, 14.0]:
		var p := belt.at(s, 0.1, belt.top) + Vector3(-8, 0, 0)
		pieces.append({"type": "prop", "prop": "crate" if s < 5.0 else "barrel", "pos": [p.x, p.y, p.z], "rot": [0, rad_to_deg(belt.yaw(s)), 0]})
		want.append([0, s])
	for i in [0, 4, 8]:
		var p := wheel.pin(i, 0.0) + Vector3(10, -Wheel.HANG, 0)
		pieces.append({"type": "prop", "prop": "crate", "pos": [p.x, p.y, p.z]})
		want.append([1, i])
	var on_still := belt.at(4.0, 0.0, belt.top) + Vector3(-8, 0, 14)
	pieces.append({"type": "prop", "prop": "crate", "pos": [on_still.x, on_still.y, on_still.z]})
	var clean: Dictionary = MapData.clean({"size": 40.0, "props": 0, "pieces": pieces})
	check(clean["pieces"].filter(func(p): return p["type"] == "building").size() == 3, "a map keeps both kinds")
	main.load_map(clean)
	main.start_practice()
	await step(5)
	main.role = "demon"
	main.start_round()
	await step(60)
	var rides := get_nodes_in_group("rides").filter(func(r): return r.is_inside_tree() and not r.is_queued_for_deletion())
	check(rides.size() == 3, "...three rides on it (%d)" % rides.size())
	await step(420)   # (it looks over its props after 0.25, 2 and 5 s)
	var off := 0.0
	var loose := 0
	for i in want.size():
		var p: Node3D = main.props[i]
		loose += 1 if p.has_meta("moved_to") or p.has_node("Knock") else 0
		var r: Node3D = rides[want[i][0]]
		if want[i][0] == 0:
			off = maxf(off, absf(ahead(r, float(want[i][1]) + Belt.SPEED * r.own(clock), sd(r, p.global_position).x)))
		else:
			off = maxf(off, p.global_position.distance_to(r.global_transform * (r.path.pin(want[i][1], r.own(clock)) + Vector3.DOWN * Wheel.HANG)))
	var resting: Node3D = main.props[want.size()]
	check(loose == 0 and off < 0.005, "...eight seconds into a round all seven are riding, none let fall (%d loose, off by %.4f m)" % [loose, off])
	check(resting.global_position.distance_to(on_still) < 0.001, "...and the crate on the belt that stands still hasn't stirred")
