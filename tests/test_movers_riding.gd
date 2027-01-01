# The conveyor belt and the big wheel (Dec 25), as a player's step, the host and the levers use them. Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_movers_riding.gd
# test_movers.gd shows that the goods ride. Here: everybody's belts go by one clock, the host's, and start with the round; a body
# that is carried a step at a time (a disguise: rides.gd carry_body) goes, turns and stops at a wall exactly as the real prop beside it;
# what is knocked onto a belt rides on from where it came to rest, the same on every screen, however late that hears of it; the host can
# tell who can't be in a hatch; and the carousel and the merry-go-round (test_round_decks.gd) look and turn as they always did, to the last
# digit.
# Two games in one here: what a screen knows of the time is swapped (`screen`). The clock is the test's own, as in test_movers.gd.
extends SceneTree

const ORG := Vector3(300, 0, 300)   # (well off the practice map)
const AWAY := Vector3(0, 0, 90)     # from the host's piece to the same one on the other screen
const Rides = preload("res://scripts/rides.gd")
const Belt = preload("res://scripts/conveyor_belt.gd")
const Wheel = preload("res://scripts/big_wheel.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const DT := 1.0 / 60.0

# What the two old rides gave before any of this was there (old_numbers, at v0.20.1's rides.gd: by the time of day then, from the round's start
# now). Not looked at: the merry-go-round carried nobody, one that stood still lifted nobody, and none said how fast its figures rise.
const OLD := [
	0.0, 0.10472, 9.102913, 1.12, -5.639955, 9.102913, 1.268629, -5.639955, 9.102913, 0.971371, -5.639955, 1.0, -0.645046, -1.04763, 1.869936, 0.0,
	1.85, 0.850848, 0.10472, 9.102913, 1.12, -5.639955, 9.102913, 1.21563, -5.639955, 9.102913, 1.02437, -5.639955, 1.0, -0.645046, -1.04763, 1.869936,
	0.0, 1.75, 2.068215, 0.10472, 9.102913, 1.12, -5.639955, 9.102913, 1.069725, -5.639955, 9.102913, 1.170275, -5.639955, 1.0, -0.645046, -1.04763,
	1.869936, 0.0, 1.998629, 0.0, 0.10472, 9.381473, 1.12, -5.232361, 9.381473, 1.12, -5.232361, 9.381473, 1.12, -5.232361, 0.92, 0.0, 0.0, 0.0,
	0.0, 1.85, 0.0, 0.10472, 9.381473, 1.12, -5.232361, 9.381473, 1.12, -5.232361, 9.381473, 1.12, -5.232361, 0.92, 0.0, 0.0, 0.0, 0.0, 1.85, 0.0,
	0.10472, 9.381473, 1.12, -5.232361, 9.381473, 1.12, -5.232361, 9.381473, 1.12, -5.232361, 0.92, 0.0, 0.0, 0.0, 0.0, 1.85, 0.0, 0.251327, 9.381473,
	1.12, -5.232361, 9.381473, 1.12, -5.232361, 9.381473, 1.12, -5.232361, 0.92, 0.0, 0.0, 0.0, 0.0, 2.042035, 0.251327, 9.381473, 1.12, -5.232361,
	9.381473, 1.12, -5.232361, 9.381473, 1.12, -5.232361, 0.92, 0.0, 0.0, 0.0, 0.0, 4.963717, 0.251327, 9.381473, 1.12, -5.232361, 9.381473, 1.12,
	-5.232361, 9.381473, 1.12, -5.232361, 0.92, 0.0, 0.0, 0.0, 0.0, 0.0, 0.251327, 9.381473, 1.12, -5.232361, 9.381473, 1.12, -5.232361, 9.381473,
	1.12, -5.232361, 0.92, 0.0, 0.0, 0.0, 0.0, 0.0, 0.251327, 9.381473, 1.12, -5.232361, 9.381473, 1.12, -5.232361, 9.381473, 1.12, -5.232361, 0.92,
	0.0, 0.0, 0.0, 0.0, 0.0, 0.251327, 9.381473, 1.12, -5.232361, 9.381473, 1.12, -5.232361, 9.381473, 1.12, -5.232361, 0.92, 0.0, 0.0, 0.0, 0.0
]

var main: Node
var player
var failures := 0
var clock := 1766700000.0   # (the host's, seconds: as big as the real ones)
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	seed(20261225)
	rng.seed = 251226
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


func ride(kind: String, at: Vector3, turned := 0.0, still := false, size := Vector3.ONE) -> Node3D:
	var r: Node3D = load("res://scripts/hollow_buildings.gd").make(kind, 0)
	r.scale = size
	r.position = at
	r.rotation.y = turned
	if still:
		Rides.set_still(r, true)
	main.world_root.add_child(r)
	return r


var _boxes := []

func box(c: Vector3, s: Vector3, turned := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = s
	b.add_child(cs)
	main.world_root.add_child(b)
	b.global_position = c
	b.rotation.y = turned
	_boxes.append(b)
	return b


# A wall over the belt, x and z from its middle, with a hatch `wide` by `high` in it.
func hatch(r: Node3D, x: float, z: float, wide: float, high: float) -> void:
	var top: float = r.path.top
	var c: Vector3 = r.global_position + Vector3(x, 0, z)
	box(c + Vector3(0, 1.5, wide * 0.5 + 1.0), Vector3(0.2, 3.0, 2.0))
	box(c + Vector3(0, 1.5, -wide * 0.5 - 0.35), Vector3(0.2, 3.0, 0.7))
	box(c + Vector3(0, top + high + 0.6, 0), Vector3(0.2, 1.2, wide + 0.02))


func goods(kind: String, at: Transform3D) -> StaticBody3D:
	main._spawn_prop(kind, at.origin, at.basis.get_euler())
	return main.props[main.props.size() - 1]


func away(p: Node3D) -> void:
	p.set_meta("moved_to", Vector3.ZERO)
	p.global_position = ORG + Vector3(0, 0, -400.0 - 3.0 * int(p.get_meta("prop_index")))


func clear_up(rides: Array, props: Array) -> void:
	for p in props:
		away(p)
	for n in rides + _boxes:
		n.free()
	_boxes.clear()
	await step(2)


# On the belt at s, d, facing as the belt does there, turned by `turned`.
func on_belt(r: Node3D, s: float, d := 0.0, turned := 0.0) -> Transform3D:
	return r._frame.global_transform * Transform3D(Basis(Vector3.UP, r.path.yaw(s) + turned), r.path.at(s, d, r.path.top))


func sd(r: Node3D, p: Vector3) -> Vector2:
	return r.path.along(r._frame.global_transform.affine_inverse() * p)


func ahead(r: Node3D, a: float, b: float) -> float:
	return wrapf(b - a, -r.path.loop() * 0.5, r.path.loop() * 0.5)


# A stand-in for a player on a ride: what player.gd is to do each step, without the player.
class Body:
	var at: Transform3D
	var shape: Shape3D
	var rel: Transform3D
	var fig := -1
	var t := 0.0
	var seat := {}
	var held := false
	var keeps := true   # (it hands the last step's seat back)

	func _init(xf: Transform3D, solid: Array, t0: float) -> void:
		at = xf
		shape = solid[0]
		rel = solid[1]
		t = t0

	func go(r: Node3D, t1: float) -> void:
		var c: Dictionary = r.carry_body(at, shape, rel, fig, t, t1, seat if keeps else {})
		at = Transform3D(Basis(Vector3.UP, c["turn"]) * at.basis, c["to"])
		held = c["held"]
		seat = c["seat"]
		t = t1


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
	box(ORG + Vector3(0, -0.5, 0), Vector3(300, 1, 300))
	_boxes.clear()
	await _old_rides()
	_the_clock()
	await _round_start()
	await _two_screens()
	await _side_by_side()
	await _at_a_wall()
	await _long_frames()
	await _bends()
	await _a_real_body()
	await _come_to_rest()
	await _knocked()
	await _host()
	Rides.preview_time = -1.0
	print("test_movers_riding: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


# ---------------------------------------------------------------- the two old rides

# In a round that began at `zero` (the host's clock), on a PC whose clock is `off` s ahead of the host's. NAN: not looked at.
func _old_numbers(zero: float, off := 0.0) -> Array:
	var out := []
	for kind in ["carousel", "merry_go_round"]:
		for still in [false, true]:
			Rides.preview_time = zero + off + 3.25
			var r: Node3D = Rides.make(kind, 1)
			if still:
				Rides.set_still(r, true)
			root.add_child(r)
			r.transform = Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3(1.2, 1.0, 1.1)), Vector3(5, 0.5, -3))
			var carries: bool = kind == "carousel" and not still
			for own: float in [0.0, 3.25, 7.9]:
				var t := zero + own
				Rides.preview_time = t + off
				r._process(0.016)
				var p: Vector3 = r.global_transform * Vector3(4.1, 0.62, 0.8)
				out.append_array([r._spin.rotation.y, r.turned_at(p, -1, t, t + 0.4) if not still else NAN])
				for fig in [-1, 0, 5]:
					var c: Vector3 = r.carry(p, fig, t, t + 0.4) if carries or still else Vector3(NAN, NAN, NAN)
					out.append_array([c.x, c.y, c.z])
				var l: Vector3 = r.lift_to_deck(p + Vector3.DOWN * 0.2)
				var v: Vector3 = Rides.carried_velocity(self, p)
				out.append_array([l.y, v.x, v.z, Rides.carry_speed(self, p) if own > 0.0 else NAN, NAN] if carries else [NAN, NAN, NAN, NAN, NAN])
				if not r._figs.is_empty():
					out.append(r._figs[2][0].position.y)
			r.free()
	return out


func _old_rides() -> void:
	var seen := [0]
	var far_off := func(zero: float, ahead: float) -> float:
		var got := _old_numbers(zero, ahead)
		var worst := 0.0 if got.size() == OLD.size() else INF
		seen[0] = 0
		for i in mini(got.size(), OLD.size()):
			if not is_nan(got[i]):
				seen[0] += 1
				worst = maxf(worst, absf(got[i] - OLD[i]))
		return worst
	Rides.preview_time = clock
	Rides.round_begins(self, clock)
	var worst: float = far_off.call(clock, 0.0)
	check(worst < 0.00005 and seen[0] == 116, "the carousel and the merry-go-round turn, rise and carry as they always did, from the round's start (%d numbers, %.7f off)" % [seen[0], worst])
	# whatever this PC's own clock says
	Rides.preview_time = clock + 30.0
	Rides.clock_starts(true)
	Rides.clock_measured(clock + 29.9, clock - 0.05, clock + 30.0)
	Rides.round_begins(self, clock - 500.0)
	worst = far_off.call(clock - 500.0, 30.0)
	check(worst < 0.00005, "...also on a PC whose clock is half a minute off the host's (%.7f)" % worst)
	Rides.preview_time = clock
	Rides.clock_starts(false)
	Rides.round_begins(self)
	# (built in Creative, in the lobby: no round was ever told of)
	var r := ride("carousel", ORG)
	check(r.since == 0.0 and r.own(clock) == clock, "in no round it goes by the time of day: at the same angle for all who build together")
	var p := ORG + Vector3(4.1, 0.62, 0.8)
	check(absf(Rides.deck_speed(self, p) - Rides.carry_speed(self, p)) < 0.0001 and Rides.deck_speed(self, p) > 0.0, "the host's speed for it is as it was (%.3f m/s), under its own name too: deck_speed" % Rides.deck_speed(self, p))
	var c: Dictionary = r.carry_body(Transform3D(Basis(), p), null, Transform3D(), -1, clock, clock + 0.4)
	check((c["to"] as Vector3).distance_to(r.carry(p, -1, clock, clock + 0.4)) < 0.0001 and absf(c["turn"] - r.turned_at(p, -1, clock, clock + 0.4)) < 0.00001 and not c["held"], "carry_body on it is its carry and its turn")
	r.free()
	await step(1)


# ---------------------------------------------------------------- one clock

# The guest's side of an asking: the answer comes `trip` s later, the host looked at its clock after `share` of that.
func _ask(off: float, trip: float, share: float) -> void:
	var asked := Rides.my_clock()
	var host := clock + trip * share
	clock += trip
	Rides.preview_time = clock + off
	Rides.clock_measured(asked, host, Rides.my_clock())


func _the_clock() -> void:
	Rides.preview_time = clock
	check(Rides.host_now() == clock, "offline and for the host, host_now is this PC's own clock")
	var said := []
	for off: float in [1.0, -1.0, 30.0, -30.0]:
		Rides.clock_starts(true)
		Rides.preview_time = clock + off
		var was_waiting: bool = Rides.waiting
		var trip := 0.09
		_ask(off, trip, 0.7)
		var first := absf(Rides.host_now() - clock)
		var last := Rides.host_now()
		var slow := INF
		var fast := 0.0
		var wrong := 0.0
		var back := 0
		var ended := 0.0
		# (four asks at once, then one every ten seconds: most of them quick, some held up, always unevenly)
		for k in 30:
			trip = rng.randf_range(0.04, 0.12) if k % 4 != 3 else rng.randf_range(0.3, 1.5)
			_ask(off, trip, rng.randf_range(0.2, 0.8))
			back += 1 if Rides.host_now() < last else 0
			last = Rides.host_now()
			var at := clock
			for i in (600 if k > 3 else 6):
				clock += DT
				Rides.preview_time = clock + off
				var now := Rides.host_now()
				slow = minf(slow, (now - last) / DT)
				fast = maxf(fast, (now - last) / DT)
				back += 1 if now < last else 0
				last = now
				wrong = maxf(wrong, absf(now - clock))
			ended = maxf(ended, absf(last - clock)) if clock - at > 5.0 else ended
		said.append([was_waiting, first, slow, fast, back, wrong, ended])
	var all := func(f: Callable) -> bool: return said.all(f)
	check(all.call(func(a): return a[0] and a[1] <= 0.0451), "a guest's clock, 1 s or 30 s off either way, is right at the first answer, to half the trip there and back (%s ms)" % [said.map(func(a): return roundi(a[1] * 1000.0))])
	check(all.call(func(a): return a[2] > 0.9499 and a[3] < 1.0501 and a[4] == 0), "...from then on it never jumps and never goes back: %.3f to %.3f of the real speed" % [said.map(func(a): return a[2]).min(), said.map(func(a): return a[3]).max()])
	check(all.call(func(a): return a[5] < 0.06 and a[6] < 0.03), "...and stays right, slow answers and all (%.0f ms off at worst, %.0f ms once settled)" % [said.map(func(a): return a[5]).max() * 1000.0, said.map(func(a): return a[6]).max() * 1000.0])
	# the first asking takes a second, as the map is still being loaded; and a line where all of them are slow
	var got := []
	var stood := 0
	var asks := []
	for trips: Array in [[1.2, 0.04], [0.9, 0.6, 0.8, 0.7, 0.9]]:
		Rides.clock_starts(true)
		Rides.preview_time = clock + 1.0
		for trip: float in trips:
			_ask(1.0, trip, 0.9)
			got.append(absf(Rides.host_now() - clock))
			stood += 1 if Rides.waiting else 0
			asks.append(Rides.clock_rough())
	check(asks == [true, false, true, true, true, true, false], "...it asks again soon till an answer was quick, or there have been five (%s)" % [asks])
	check(got[0] < 0.6001 and got[1] < 0.0201 and stood == 0, "a first answer that took a second sets the clock, and the next one puts it right at once (%.0f ms off, then %.0f)" % [got[0] * 1000.0, got[1] * 1000.0])
	check(got[2] < 0.4501 and got[3] < 0.3001 and got.slice(4).max() < 0.3001, "...where every answer is slow the rides don't wait for a better one, and go by the quickest (%s ms off)" % [got.slice(2).map(func(g: float) -> int: return roundi(g * 1000.0))])
	# (the quick one comes late, as the others got lost: by then somebody is looking)
	Rides.clock_starts(true)
	Rides.preview_time = clock + 1.0
	_ask(1.0, 1.2, 0.9)
	clock += 6.0
	Rides.preview_time = clock + 1.0
	var off_by := absf(Rides.host_now() - clock)
	_ask(1.0, 0.04, 0.5)
	var just := absf(Rides.host_now() - clock)
	clock += 12.0
	Rides.preview_time = clock + 1.0
	check(off_by > 0.4 and absf(just - off_by) < 0.01 and absf(Rides.host_now() - clock) < 0.001, "...a quick answer that comes six seconds later doesn't make them jump: it is %.0f ms off, still %.0f, and right twelve seconds on" % [off_by * 1000.0, just * 1000.0])
	# (the host's map was on its way for a while, and every answer slow. Then it is there, and it begins anew; a clock that was measured well stays)
	Rides.clock_starts(true)
	Rides.preview_time = clock + 1.0
	for i in 5:
		_ask(1.0, 0.9, 0.9)
	clock += 6.0
	Rides.preview_time = clock + 1.0
	var meanwhile := absf(Rides.host_now() - clock)
	Rides.clock_anew()
	var soon: bool = Rides.clock_rough()
	var none := absf(Rides.host_now() - clock)
	_ask(1.0, 0.04, 0.5)
	var there := absf(Rides.host_now() - clock)
	Rides.clock_anew()
	_ask(1.0, 0.2, 0.9)
	var after := absf(Rides.host_now() - clock)
	check(meanwhile > 0.3 and absf(none - meanwhile) < 0.001 and not soon and there < 0.001 and after < 0.001 and not Rides.waiting,
			"...once a guest's map is there the next answer sets it at once: it was %.0f ms off, then %.0f; a good one is kept (%.0f)" % [meanwhile * 1000.0, there * 1000.0, after * 1000.0])
	# nonsense
	Rides.clock_starts(false)
	Rides.preview_time = clock
	var before := Rides.host_now()
	for bad: Array in [[clock, NAN, clock + 0.1], [clock, INF, clock + 0.1], [clock + 1.0, clock, clock], [clock - 60.0, clock + 5.0, clock]]:
		Rides.clock_measured(bad[0], bad[1], bad[2])
	check(Rides.host_now() == before, "an answer that is no number, came before it was asked for, or took a minute changes nothing")
	Rides.clock_starts(false)
	check(Rides.host_now() == clock and not Rides.waiting, "back in our own game it is our own clock again")
	# and the real one, not the test's
	Rides.preview_time = -1.0
	var a := Rides.host_now()
	OS.delay_msec(30)
	var b := Rides.host_now()
	check(absf(a - Time.get_unix_time_from_system()) < 5.0 and b - a > 0.02 and b - a < 1.0, "without a test's clock it is the time of day, going on by itself")
	Rides.preview_time = clock


# What one screen knows of the time, to have two of them in one game.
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


# ---------------------------------------------------------------- the round's start

func _round_start() -> void:
	Rides.round_begins(self)
	var r := ride("conveyor_belt", ORG)
	check(r.own(clock) == 0.0 and absf(r.own(clock + 3.0) - 3.0) < 0.000001 and r.own(clock - 5.0) == 0.0, "a belt's own clock starts when it comes into the world (Creative, offline)")
	await step(30)
	# the round begins, goods on it, two of them too big for its hatches, both long past them had it run since 1970
	hatch(r, 2.0, r.path.bend, 1.1, 1.3)
	hatch(r, 0.0, -r.path.bend, 0.55, 1.3)
	var s_both: float = r.path.run * 0.5 + 2.0 - 0.1
	Rides.round_begins(self, clock)
	var began_at := clock
	var at := [on_belt(r, 1.0, 0.0, PI * 0.5), on_belt(r, 2.0, 0.03), on_belt(r, 4.0, 0.0, PI * 0.5)]
	var list := [goods("bench", at[0]), goods("crate", at[1]), goods("bench", at[2])]
	await step(1)
	var from := 0.0
	for i in 3:
		from = maxf(from, list[i].global_position.distance_to((at[i] as Transform3D).origin))
	await step(1)
	check(from < 0.03, "as a round begins its goods are where the map has them (%.3f m on after one step)" % from)
	var together := INF
	var fastest := 0.0
	var was := list.map(func(p): return p.global_position)
	for i in 120:
		await step()
		for k in 3:
			fastest = maxf(fastest, list[k].global_position.distance_to(was[k]) / DT)
			was[k] = list[k].global_position
		together = minf(together, sd(r, list[1].global_position).x - sd(r, list[0].global_position).x)
	check(together > 0.99 and fastest < Belt.SPEED + 0.01, "...and set off from there, too-big ones as well, none faster than the belt (%.2f m/s)" % fastest)
	await step(240)
	var held: Array = r.held_props().map(func(e): return e[0])
	# (one that lies in a wall as the map has it: it stays there, it doesn't set off and jump back)
	var stuck_at := on_belt(r, 3.45, 0.0, PI * 0.5)
	var stuck := goods("bench", stuck_at)
	var strays := 0.0
	r.since = clock
	for i in 10:
		await step()
		strays = maxf(strays, stuck.global_position.distance_to(stuck_at.origin))
	check(strays < 0.0001, "...one the map has standing in a wall doesn't stir (%.4f m)" % strays)
	r.since = began_at
	away(stuck)
	await step(2)
	check(held.size() == 2 and list[0] in held and list[2] in held, "...those that don't fit get to the wall in their own time, and wait: held_props has them (%s)" % [r.held_props().map(func(e): return snappedf(e[1], 0.01))])
	var due: float = (s_both - Belt.GAP - 0.25 - 4.0) / Belt.SPEED
	check(absf(r.held_props().filter(func(e): return e[0] == list[2])[0][1] - (r.own(clock) - due)) < 0.01, "...for as long as they have really been there")
	# a new round
	var o: float = r.own(clock)
	Rides.round_begins(self, clock)
	check(o > 5.0 and r.own(clock) == 0.0, "the next round: it starts over")
	Rides.round_begins(self, clock + 0.5)
	check(r.own(clock + 0.4) == 0.0 and absf(r.own(clock + 1.5) - 1.0) < 0.000001, "a start that is still to come (so that everybody hears of it in time): it stands till then")
	await clear_up([], list)
	# joining a round: not told yet, then told
	Rides.round_begins(self, INF)
	var crate := goods("crate", on_belt(r, 1.0))
	var late := ride("conveyor_belt", ORG + Vector3(0, 0, 20), 0.0, true)
	await step(40)
	check(r.unknown() and r.own(clock) == 0.0 and crate.global_position.distance_to(on_belt(r, 1.0).origin) < 0.0001, "in a round nobody has told us the start of, belts stand and goods lie where the map has them")
	var began := clock - 7.5
	Rides.round_begins(self, began)
	await step(1)
	var s := sd(r, crate.global_position).x
	check(absf(ahead(r, 1.0 + Belt.SPEED * (clock - began), s)) < 0.001, "...once told, they are where everybody has them (%.2f m on)" % (s - 1.0))
	check(late.own(clock) == 0.0 and not late.unknown(), "...and one the map has standing still stands")
	# a piece that comes into the world after the word
	var after := ride("conveyor_belt", ORG + Vector3(0, 0, 40))
	check(absf(after.own(clock) - r.own(clock)) < 0.000001, "a belt that comes into the world after the word was given goes by it too")
	# one mark for all on a lever, and for whoever joins
	for t: float in [3.0, 5.2, 5.5]:
		for x in [r, late]:
			x.switch((t == 5.2) == (x == r), clock + t)
	var twins := [ride("conveyor_belt", ORG + Vector3(0, 0, 60)), ride("conveyor_belt", ORG + Vector3(0, 0, 80), 0.0, true)]
	var mark: Array = bytes_to_var(var_to_bytes(r.time_mark()))
	for x in twins:
		x.begin(INF)
		x.set_time_mark(mark)
	var same := 0.0
	for i in 40:
		var t := clock + 5.5 + i * 0.1
		same = maxf(same, maxf(absf(twins[0].own(t) - r.own(t)), absf(twins[1].own(t) - late.own(t))))
	check(mark.size() == 5 and same < 0.000001 and twins[1].own(clock + 9.0) > 0.3 and not twins[0].unknown(), "one mark %s sets a joiner's belts right, one that ran from the start and one that stood" % [mark.map(func(v): return snappedf(v, 0.001))])
	var o0: float = r.own(clock)
	for bad: Array in [[], [1.0, 2.0], [NAN], ["x"], [clock, INF, 0.0, 0.0, 1.0]]:
		r.set_time_mark(bad)
	check(r.own(clock) == o0, "marks that make no sense change nothing")
	Rides.round_begins(self)
	await clear_up([r, late, after] + twins, [crate])


# ---------------------------------------------------------------- two screens

func _two_screens() -> void:
	for off: float in [1.0, 30.0, -30.0]:
		screen("host")
		Rides.preview_time = clock
		Rides.round_begins(self, clock)
		var began := clock
		var rides := []
		var things := []
		for x in [Vector3.ZERO, AWAY]:
			var b := ride("conveyor_belt", ORG + x)
			var w := ride("big_wheel", ORG + x + Vector3(0, 0, 20))
			rides.append([b, w])
			things.append([goods("crate", on_belt(b, 1.0)), goods("barrel", Transform3D(Basis(), w.global_transform * (w.path.pin(3, 0.0) + Vector3(0.2, -Wheel.HANG, 0))))])
		await step(6)
		# the other screen: its clock is off, it has just joined, and then hears
		screen("guest")
		Rides.preview_time = clock + off
		Rides.clock_starts(true)
		Rides.round_zero = INF
		for r in rides[1]:
			r.begin()
			r._place_riders()
		var stood: bool = rides[1][0].own(Rides.host_now()) == 0.0
		_ask(off, 0.06, 0.6)
		stood = stood and rides[1][0].own(Rides.host_now()) == 0.0
		for r in rides[1]:
			Rides.round_zero = began
			r.begin()
		var apart := 0.0
		for i in 900:
			clock += DT
			if i % 200 == 50:
				_ask(off, 0.05, rng.randf_range(0.3, 0.7))
			for who: Array in [["host", 0, 0.0], ["guest", 1, off]]:
				screen(who[0])
				Rides.preview_time = clock + who[2]
				for r in rides[who[1]]:
					r._pose(Rides.host_now())
					r._place_riders()
			for k in 2:
				apart = maxf(apart, things[0][k].global_position.distance_to(things[1][k].global_position - AWAY))
		screen("host")
		check(stood and apart < 0.03, "a guest whose clock is %d s off: belt and wheel stand till they know both the time and the start, then carry their goods where the host has them (%.1f cm apart at worst)" % [off, apart * 100.0])
		Rides.preview_time = clock
		Rides.round_begins(self)
		await clear_up(rides[0] + rides[1], things[0] + things[1])


# ---------------------------------------------------------------- a disguise beside a real prop

func _side_by_side() -> void:
	var r := ride("conveyor_belt", ORG, 0.6)
	var w := ride("big_wheel", ORG + Vector3(0, 0, 40), 0.4)
	Rides.round_begins(self, clock)
	var lying := Basis(Vector3.RIGHT, PI * 0.5)
	var list := []
	# [kind, s, d, turned, tipped on its side]
	for g: Array in [["crate", 0.6, 0.0, 0.3, false], ["bench", 3.0, 0.2, 0.9, false], ["barrel", 6.0, -0.3, 0.4, true], ["apple", 9.0, 0.6, 0.0, false], ["barrel", 13.0, 0.0, 2.0, true]]:
		var tip := lying if g[4] else Basis()
		var foot := on_belt(r, g[1], g[2], g[3])   # (a disguise's origin: the floor under its middle)
		var solid := Rides.box_of(g[0], tip)
		# (the real one: its middle where the disguise's is, turned alike; its origin is the middle of its bottom, wherever that is now)
		var b := foot.basis * tip
		var real := goods(g[0], Transform3D(b, foot * (solid[1] as Transform3D).origin - b * Vector3.UP * PropLib.height(g[0]) * 0.5))
		list.append([real, Body.new(foot, solid, clock), tip, g[0], Body.new(foot, solid, clock)])
		list[-1][4].keeps = false
	var c: Vector3 = w.path.pin(4, w.own(clock)) + Vector3(0.3, -Wheel.HANG, 0.2)
	var keg := goods("barrel", w._frame.global_transform * Transform3D(Basis(), c))
	var rider := Body.new(w._frame.global_transform * Transform3D(Basis(), c), Rides.box_of("barrel"), clock)
	rider.fig = 4
	var off := 0.0
	var askew := 0.0
	var loose := 0.0
	var up := 0.0
	var steps := ceili(r.path.loop() / Belt.SPEED * 60.0) * 6
	for i in steps:
		await step()
		for l: Array in list:
			for k in [1, 4]:
				var b: Body = l[k]
				b.go(r, clock)
				var mid: Vector3 = b.at * b.rel.origin
				var is_mid: Vector3 = l[0].global_transform * (Vector3.UP * PropLib.height(l[3]) * 0.5)
				if k == 1:
					off = maxf(off, mid.distance_to(is_mid))
					askew = maxf(askew, (b.at.basis * l[2] as Basis).orthonormalized().get_rotation_quaternion().angle_to(l[0].global_transform.basis.orthonormalized().get_rotation_quaternion()))
				else:
					loose = maxf(loose, mid.distance_to(is_mid))
		rider.go(w, clock)
		up = maxf(up, rider.at.origin.distance_to(keg.global_position))
	check(off < 0.0005 and askew < 0.002, "six times round (%d steps), a disguise is where the real one is, upright or on its side, and faces as it does (%.2f mm, %.4f rad)" % [steps, off * 1000.0, askew])
	check(loose > off, "...because it goes on from its last seat: without that it strays %.0f mm in the time" % (loose * 1000.0))
	check(up < 0.0005, "...and so it does in a cabin (%.2f mm)" % (up * 1000.0))
	# walking on it: only what the belt does is the belt's
	var b := Body.new(on_belt(r, 1.0), Rides.box_of("crate"), clock)
	var o: float = r.own(clock)
	for i in 60:
		await step()
		b.at.origin += r._frame.global_transform.basis * Vector3(1.0 * DT, 0, 0)   # (along the front lane)
		b.go(r, clock)
	check(absf(sd(r, b.at.origin).x - 1.0 - Belt.SPEED * (r.own(clock) - o) - 1.0) < 0.002, "somebody who walks on it gets on by both (%.3f m in a second)" % (sd(r, b.at.origin).x - 1.0))
	# stopped, nobody is moved at all
	r.switch(false, clock)
	await step(60)
	b.go(r, clock)
	var was := b.at
	await step(5)
	b.go(r, clock)
	check(b.at == was and not b.held, "a belt that stands moves nobody, not by a hair")
	await clear_up([r, w], list.map(func(l): return l[0]) + [keg])


# ---------------------------------------------------------------- walls

# Is that body in a wall, by more than a millimetre?
func in_wall(b: Body) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = Belt._slimmer(b.shape, 0.001)
	q.transform = Transform3D(b.at.basis, b.at.origin + Vector3.UP * 0.01) * b.rel
	for h in root.get_world_3d().direct_space_state.intersect_shape(q, 32):
		if Belt.is_wall(h["collider"]):
			return true
	return false


func _at_a_wall() -> void:
	# the kinds whose real prop and disguise would stop apart: the real one asked with its own solids, the disguise with the game's own
	# player as it stands there, both all the way to the demons' hatch
	var r := ride("conveyor_belt", ORG, 0.0, true)
	hatch(r, 0.0, -r.path.bend, 0.55, 1.3)
	Rides.round_begins(self, clock)
	await step(5)
	var kinds := ["crate", "barrel", "bench", "apple", "furniture/bed_double_A", "med_stall", "medieval/resource_stone", "weapon_lance", "restaurant/table_round_A", PropLib.scaled("crate", 0.6), PropLib.scaled("barrel", 1.4)]
	var names := PropLib.type_names()
	for i in range(3, names.size(), 9):
		if not names[i] in kinds and not PropLib.is_fixed(names[i]):
			kinds.append(names[i])
	var apart := []
	var unlike := []
	var shapes := []
	var tried := 0
	var went := 0
	var stops := []
	var s_wall: float = r.path.run * 1.5 + PI * r.path.bend - 0.1
	for kind: String in kinds:
		var turned := rng.randf_range(0.0, TAU)
		var foot := on_belt(r, 7.0, rng.randf_range(-0.2, 0.2), turned)
		var real := goods(kind, foot)
		var solids := real.get_children().filter(func(n): return n is CollisionShape3D)
		# the disguise, as the game makes it, out on the open floor
		player.unpossess()
		player.global_position = ORG + Vector3(30, 0.05, 30)
		player.velocity = Vector3.ZERO
		await step(2)
		player.force_possess(kind)
		await step(2)
		if player.possessed_type != kind:
			continue
		tried += 1
		player._sync_shape()
		var own_rel := Transform3D(Basis(Vector3.UP, 0.0), (player.shape_node as CollisionShape3D).transform.origin)
		var mine: Shape3D = player.shape_node.shape
		if solids.size() != 1 or Belt._half(solids[0].shape).distance_to(Belt._half(mine)) > 0.0001 or solids[0].shape.get_class() != mine.get_class() or solids[0].position.distance_to(own_rel.origin) > 0.001:
			shapes.append(kind)
		var k: Dictionary = r._seat(real, real.global_transform, 0.0, 0.2)
		r._find_stop(real, k)
		var real_stops: float = k["stop"]
		# (the disguise a step at a time)
		var b := Body.new(foot, [mine, own_rel], 0.0)
		var gone := 0.0
		r.since = 0.0
		r.starts_still = false
		var inside := 0
		for i in 1200:
			var from := b.at.origin
			b.go(r, (i + 1) * DT)
			if b.held:
				break
			gone += Belt.SPEED * DT
			if i % 20 == 0:
				inside += 1 if in_wall(b) else 0
		gone = ahead(r, 7.0, sd(r, b.at.origin).x) if b.held else INF
		inside += 1 if in_wall(b) else 0
		r.starts_still = true
		if inside > 0:
			unlike.append("%s in a wall" % kind)
		if is_inf(real_stops) != is_inf(gone) or (is_finite(gone) and absf(gone - real_stops) > 0.0005):
			apart.append("%s: %.4f, %.4f" % [kind, real_stops, gone])
		went += 1 if is_inf(gone) else 0
		if is_finite(gone):
			stops.append(absf(gone - real_stops) * 1000.0)
		away(real)
	check(tried > kinds.size() * 0.8 and shapes.is_empty(), "%d kinds of props of %d: a disguise bumps into things with the very shape of the real one (not: %s)" % [tried, kinds.size(), shapes])
	check(apart.is_empty(), "...and carried round bends to the demons' hatch, both stop at the same place, %.3f mm apart at most, or both go through (%d do) (not: %s)" % [stops.max(), went, apart])
	check(unlike.is_empty(), "...never in the wall (%s)" % [unlike])
	player.unpossess()
	# lying on their side, as a knock may leave them: a real one is turned itself, a disguise's shape is turned on its body
	apart = []
	for tip: Basis in [Basis(Vector3.RIGHT, PI * 0.5), Basis(Vector3.BACK, PI * 0.5), Basis(Vector3.RIGHT, PI)]:
		for kind: String in ["barrel", "bench", "crate", "med_stall", "furniture/couch", "weapon_lance", "restaurant/oven"]:
			var foot := on_belt(r, 7.0, rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU))
			var solid := Rides.box_of(kind, tip)
			var b := foot.basis * tip
			var real := goods(kind, Transform3D(b, foot * (solid[1] as Transform3D).origin - b * Vector3.UP * PropLib.height(kind) * 0.5))
			var k: Dictionary = r._seat(real, real.global_transform, 0.0, 0.2)
			r._find_stop(real, k)
			var one := Body.new(foot, solid, 0.0)
			r.since = 0.0
			r.starts_still = false
			for i in 1200:
				one.go(r, (i + 1) * DT)
				if one.held:
					break
			r.starts_still = true
			var gone: float = ahead(r, 7.0, sd(r, one.at.origin).x) if one.held else INF
			if is_inf(gone) != is_inf(k["stop"]) or (one.held and absf(gone - k["stop"]) > 0.0005):
				apart.append("%s: %.4f, %.4f" % [kind, k["stop"], gone])
			away(real)
	check(apart.is_empty(), "...and so do they on their side, on an end and upside down (not: %s)" % [apart])
	await clear_up([r], [])


func _long_frames() -> void:
	var r := ride("conveyor_belt", ORG, 0.0)
	hatch(r, 2.0, r.path.bend, 1.1, 1.3)
	Rides.round_begins(self, clock)
	await step(5)
	var s_wall: float = r.path.run * 0.5 + 2.0 - 0.1
	var out := {}
	for g: Array in [["crate", 0.0], ["bench", PI * 0.5], ["crate", 0.35]]:
		var here := on_belt(r, 3.6, 0.0, g[1])
		var one := Body.new(here, Rides.box_of(g[0]), clock)
		one.go(r, clock + 3.0)   # (3.6 m in one go: 1.8 past the wall)
		var many := Body.new(here, Rides.box_of(g[0]), clock)
		for i in 180:
			many.go(r, clock + 3.0 * (i + 1) / 180.0)
		out["%s %.2f" % g] = [one.at.origin.distance_to(many.at.origin), one.held, many.held, sd(r, one.at.origin).x, in_wall(one)]
	check(out.values().all(func(v): return v[0] < 0.0003 and v[1] == v[2] and not v[4]), "a frame of three seconds carries as far as 180 short ones do, to %.2f mm (%s)" % [out.values().map(func(v): return v[0]).max() * 1000.0, out])
	check(not out["crate 0.00"][1] and out["crate 0.00"][3] > s_wall + 1.0 and out["bench 1.57"][1] and out["bench 1.57"][3] < s_wall and out["crate 0.35"][1], "...a crate through the hatch, a bench lying across and a crate askew only up to the wall")
	# people
	var angel := CapsuleShape3D.new()
	angel.radius = 0.35
	angel.height = 1.7
	var up := Body.new(on_belt(r, 3.6), [angel, Transform3D(Basis(), Vector3.UP * 0.85)], clock)
	up.go(r, clock + 3.0)
	var low := CapsuleShape3D.new()
	low.radius = 0.35
	low.height = 1.05
	var bent := Body.new(up.at, [low, Transform3D(Basis(), Vector3.UP * 0.525)], clock + 3.0)
	bent.go(r, clock + 6.0)
	check(up.held and sd(r, up.at.origin).x < s_wall - 0.05 and not bent.held and ahead(r, s_wall, sd(r, bent.at.origin).x) > 1.0, "an angel standing up is held at the hatch, and crouching there goes on through")
	# way_ahead with a limit: the host's question for somebody it only sees
	var c := on_belt(r, s_wall - 0.45 - 0.03, 0.0, PI * 0.5)
	var solid := Rides.box_of("bench")
	var at_wall := Transform3D(c.basis, c.origin + Vector3.RIGHT * 0.2) * (solid[1] as Transform3D)
	check(r.way_ahead(solid[0], at_wall, 0.05) < 0.05 and is_inf(r.way_ahead(solid[0], at_wall.translated(Vector3.LEFT), 0.05)), "way_ahead with a limit: a wall within 5 cm (%.3f m), or none" % r.way_ahead(solid[0], at_wall, 0.05))
	# what it costs
	var far := Body.new(on_belt(r, 14.0), Rides.box_of("crate"), clock)
	far.go(r, clock + DT)
	var t0 := Time.get_ticks_usec()
	for i in 2000:
		r.carry_body(far.at, far.shape, far.rel, -1, clock, clock + DT)
	var t1 := Time.get_ticks_usec()
	for i in 2000:
		r.carry_body(up.at, angel, up.rel, -1, clock, clock + DT)
	print("      a step costs %.1f us away from every wall, %.1f us held at one" % [(t1 - t0) / 2000.0, (Time.get_ticks_usec() - t1) / 2000.0])
	await clear_up([r], [])


# A wall in a bend, a thin post beside one, and bodies that reach far over the belt's edge.
func _bends() -> void:
	var bad := []
	var said := []
	for size: Vector3 in [Vector3.ONE, Vector3(0.6, 1.0, 0.7), Vector3(2.0, 1.0, 2.0)]:
		var r := ride("conveyor_belt", ORG, 0.0, false, size)
		var p = r.path
		var s_mid: float = p.run + PI * p.bend * 0.5
		# a post, 10 cm thick, 1.05 m out from the middle line, half round the right bend
		var post: Vector3 = p.at(s_mid, 1.05)
		box(r.global_position + post + Vector3.UP * 1.5, Vector3(0.1, 3.0, 0.1))
		Rides.round_begins(self, clock)
		await step(6)
		for g: Array in [["apple", 0.0, false], ["crate", 0.0, false], ["bench", PI * 0.5, false], ["bench", 0.0, false], ["furniture/bed_double_A", 0.2, true], ["weapon_lance", PI * 0.5, true]]:
			var real := goods(g[0], on_belt(r, 0.5, 0.0, g[1]))
			var k: Dictionary = r._seat(real, real.global_transform, 0.0, 0.2)
			r._find_stop(real, k)
			var b := Body.new(on_belt(r, 0.5, 0.0, g[1]), Rides.box_of(g[0]), clock)
			var inside := 0
			var i := 0
			while i < 3000 and not b.held and i * DT * Belt.SPEED < p.loop():
				i += 1
				b.go(r, clock + i * DT)
				inside += 1 if i % 4 == 0 and in_wall(b) else 0
			var got: float = ahead(r, 0.5, sd(r, b.at.origin).x) if b.held else INF
			if inside > 0 or is_finite(k["stop"]) != g[2] or b.held != g[2] or (g[2] and absf(fposmod(got, p.loop()) - k["stop"]) > 0.0005):
				bad.append("%s on a belt with bends of %.1f m: %d times in it, real %.3f, disguise %.3f" % [g[0], p.bend, inside, k["stop"], got])
			said.append(k["stop"])
			away(real)
		await clear_up([r], [])
	check(bad.is_empty(), "a thin post beside a bend stops what reaches that far out, real or not, and nothing else, on three sizes of belt (%s)" % [bad])


# With the engine's own moving of bodies in between, as a player has it.
func _a_real_body() -> void:
	var r := ride("conveyor_belt", ORG)
	hatch(r, 0.0, -r.path.bend, 0.55, 1.3)
	Rides.round_begins(self, clock)
	var real := goods("crate", on_belt(r, 5.0, 0.1, 0.2))
	var body := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var solid := Rides.box_of("crate")
	cs.shape = solid[0]
	cs.transform = solid[1]
	body.add_child(cs)
	body.platform_floor_layers = 0
	body.collision_mask = 1
	main.world_root.add_child(body)
	body.global_transform = on_belt(r, 5.0, 0.1, 0.2).translated(Vector3.UP * 0.001)
	body.add_collision_exception_with(real)
	var seat := {}
	var t := clock
	var held_for := 0
	var off := 0.0
	var trembles := 0.0
	var at := Vector3.ZERO
	for i in 1000:
		await step()
		var c: Dictionary = r.carry_body(body.global_transform, solid[0], solid[1], -1, t, clock, seat)
		body.global_position = c["to"]
		body.rotate_y(c["turn"])
		seat = c["seat"]
		t = clock
		body.velocity = Vector3(0, body.velocity.y - 16.0 * DT, 0)
		body.move_and_slide()
		off = maxf(off, Vector2(body.global_position.x - real.global_position.x, body.global_position.z - real.global_position.z).length())
		if c["held"]:
			held_for += 1
			if held_for > 1:
				trembles = maxf(trembles, body.global_position.distance_to(at))
			at = body.global_position
	check(off < 0.001 and body.is_on_floor(), "a real body that the engine moves too stays with the real crate all the way to the wall (%.2f mm)" % (off * 1000.0))
	check(held_for > 200 and trembles < 0.0001, "...and is held there without a tremble (%.3f mm in a step, %d steps)" % [trembles * 1000.0, held_for])
	body.free()
	await clear_up([r], [real])


# ---------------------------------------------------------------- riding again

func _come_to_rest() -> void:
	Rides.round_begins(self, clock)
	var r := ride("conveyor_belt", ORG)
	var w := ride("big_wheel", ORG + Vector3(0, 0, 40))
	hatch(r, 0.0, -r.path.bend, 0.55, 1.3)
	await step(200)
	# one lies still on the running belt, as a knock leaves it; word of it comes a tenth of a second late
	for case: Array in [["crate", 5.9, 0.3, 0.4, "a straight's end"], ["barrel", 8.4, -0.2, 1.0, "a bend"], ["bench", 2.0, 0.0, 0.3, "a straight"]]:
		var p := goods(case[0], Transform3D(Basis(), ORG + Vector3(0, 0, -30)))
		var xf := on_belt(r, case[1], case[2], case[3])
		p.global_transform = xf
		p.set_meta("moved_to", xf.origin)
		p.set_meta("moved_basis", xf.basis)
		p.set_meta("ground_offset", 0.0)
		var at := clock
		# a disguise that came to rest there at the same moment
		var b := Body.new(xf, Rides.box_of(case[0]), at)
		await step(6)
		var stood := p.global_position == xf.origin
		b.go(r, clock)
		var ok: bool = Rides.came_to_rest(self, p, xf, at)
		check(stood and ok and not p.has_meta("moved_to") and p.get_meta("rides_from")[1] == at, "a %s that came to rest on the belt, in %s, rides on (word of it 0.1 s late)" % [case[0], case[4]])
		var was := p.global_position
		var most := 0.0
		var after := 0.0
		for i in 240:
			await step()
			b.go(r, clock)
			most = maxf(most, p.global_position.distance_to(was) / DT)
			was = p.global_position
			if i > 18:
				after = maxf(after, p.global_position.distance_to(b.at.origin))
		check(most < 2.2 and after < 0.0006, "...it catches up without a jump (%.2f m/s at most), and after 0.3 s is where a disguise is that lay there too (%.2f mm)" % [most, after * 1000.0])
		away(p)
	# one that doesn't fit stops at the wall like any other
	var wide := goods("crate", Transform3D(Basis(), ORG + Vector3(0, 0, -30)))
	var at_s: float = r.path.run + PI * r.path.bend + 1.0
	Rides.came_to_rest(self, wide, on_belt(r, at_s), clock)
	var rider := Body.new(on_belt(r, at_s), Rides.box_of("crate"), clock)
	for i in 240:
		await step()
		rider.go(r, clock)
	check(rider.held and wide.global_position.distance_to(rider.at.origin) < 0.0006 and r.held_props().size() == 1, "...one that doesn't fit waits at the hatch, as a disguise does")
	# in a cabin on its way up, lying on its side
	var i_cab := 3
	var lying := Basis(Vector3.RIGHT, PI * 0.5)
	var keg := goods("barrel", Transform3D(Basis(), ORG + Vector3(0, 0, -30)))
	var floor_at: Vector3 = w._frame.global_transform * (w.path.pin(i_cab, w.own(clock)) + Vector3(0.1, -Wheel.HANG, 0.0))
	var lies := Transform3D(lying, floor_at + Vector3(0, PropLib.origin_height("barrel", lying), -0.5))
	keg.global_transform = lies
	var t_rest := clock
	await step(8)
	var up: bool = Rides.came_to_rest(self, keg, lies, t_rest)
	await step(600)
	var cabin: Node3D = w._frame.get_node("Cabin%d" % i_cab)
	var rel := cabin.global_transform.affine_inverse() * keg.global_position
	check(up and rel.distance_to(Vector3(0.1, -Wheel.HANG + 0.45, -0.5)) < 0.002, "a barrel lying in a cabin on its way goes up with it (%s from its pin)" % rel.snapped(Vector3.ONE * 0.001))
	# beside the rides, on the rail, or on something that stands on the belt: it stays
	var no := goods("crate", Transform3D(Basis(), ORG + Vector3(0, 0, -30)))
	var nowhere := [on_belt(r, 3.0, 0.75), on_belt(r, 3.0).translated(Vector3.UP * 0.12), Transform3D(Basis(), ORG + Vector3(0, 0, 4)), Transform3D(Basis(), ORG + Vector3(0, Wheel.FLOOR_Y, 42))]
	check(nowhere.all(func(x): return not Rides.came_to_rest(self, no, x, clock)) and not no.has_meta("rides_from"), "...one that rests on the rail, on a book on the belt, beside it, or on the wheel's deck does not ride")
	# word of a lever pulled before it came to rest comes after
	var p := goods("crate", Transform3D(Basis(), ORG + Vector3(0, 0, -30)))
	var q := goods("crate", Transform3D(Basis(), ORG + Vector3(0, 0, -34)))
	var pulled := clock
	await step(12)
	var here := on_belt(r, 1.0)
	Rides.came_to_rest(self, p, here, clock)
	var t := clock
	await step(12)
	r.switch(false, pulled)
	await step(90)
	Rides.came_to_rest(self, q, here, t)
	await step(30)
	check(p.global_position.distance_to(q.global_position) < 0.0005 and p.global_position.distance_to(here.origin) < 0.5, "a lever pulled before that, heard of after: it is where one is that knew at once (%.2f m on)" % p.global_position.distance_to(here.origin))
	r.switch(true, clock)
	await step(40)
	# somebody who joins: told how it rides, before they know the round's start
	var from: Array = bytes_to_var(var_to_bytes(Rides.rides_now(self, p, clock)))
	var began: Array = r.time_mark()
	var twin := ride("conveyor_belt", ORG + AWAY)
	twin.begin(INF)
	var copy := goods("crate", Transform3D(Basis(), ORG + AWAY + Vector3(0, 0, -30)))
	# ...and of others: one that lay on it as the map has it, one that came to rest beside it, and one an orb took away again
	var good := goods("crate", on_belt(twin, 5.0))
	var beside := goods("crate", Transform3D(Basis(), ORG + AWAY + Vector3(2.0, 0, -30)))
	var gone := goods("crate", Transform3D(Basis(), ORG + AWAY + Vector3(4.0, 0, -30)))
	await step(3)
	var went_on: bool = twin._riders.has(good.get_instance_id())
	var words := [[copy, (from[0] as Transform3D).translated(AWAY)], [good, on_belt(twin, 1.0)],
		[beside, Transform3D(Basis(), ORG + AWAY + Vector3(0, 0, 9))], [gone, on_belt(twin, 3.0)]]
	var told := false
	for w2: Array in words:
		told = Rides.came_to_rest(self, w2[0], w2[1], from[1]) or told
		w2[0].set_meta("moved_to", (w2[1] as Transform3D).origin)   # (as main.gd does with whatever isn't said to ride)
		w2[0].set_meta("moved_basis", (w2[1] as Transform3D).basis)
		w2[0].global_transform = w2[1]
	await step(5)
	var waits: bool = words.all(func(x): return not twin._riders.has(x[0].get_instance_id()) and x[0].global_transform.is_equal_approx(x[1]))
	var off := Vector3(0, 0, -40) + ORG + AWAY
	gone.set_meta("moved_to", off)
	gone.global_position = off
	await step(2)
	twin.set_time_mark(began)
	await step(30)
	check(went_on and not told and waits, "a screen that doesn't know when the round began lays what it is told of where it came to rest, on the belt or not")
	check(twin._riders.has(good.get_instance_id()) and good.global_position.distance_to(on_belt(twin, 1.0).origin) > 0.5 and not good.has_meta("moved_to"), "...takes along what lies on the belt once it knows")
	check(beside.global_position.distance_to(words[2][1].origin) < 0.0001 and gone.global_position == off and beside.has_meta("moved_to") and gone.has_meta("moved_to"), "...and leaves alone what lies beside it, and what an orb took away meanwhile")
	check(copy.global_position.distance_to(p.global_position + AWAY) < 0.0005, "somebody who joins has it there as well, though they are told of it before they know when the round began")
	# told again what it knows already (one mark, where it knew three): nothing stirs, though all of it came to rest before that mark
	var stood := [p.global_position, q.global_position, wide.global_position]
	r.set_time_mark(r.time_mark())
	r._place_riders()
	check([p, q, wide].all(func(x): return x.global_position.distance_to(stood[[p, q, wide].find(x)]) < 0.0001), "a mark that says what is known already moves nothing")
	# pulled off by an orb (main.gd marks it "moved_to"): it doesn't ride any more
	p.set_meta("moved_to", Vector3.ZERO)
	await step(2)
	var lay := p.global_position
	await step(30)
	check(p.global_position == lay and not p.has_meta("rides_from"), "taken off by an orb it stays where that leaves it")
	await clear_up([r, w, twin], [wide, keg, no, p, q, copy, good, beside, gone])


# The game's own knocking (knock.gd).
func _knocked() -> void:
	Rides.round_begins(self, clock)
	var r := ride("conveyor_belt", ORG)
	var p := goods("crate", on_belt(r, 1.0))
	await step(30)
	main.knock_prop(int(p.get_meta("prop_index")), Vector3(1.0, 1.0, 0.6))
	await step(2)
	check(not r._riders.has(p.get_instance_id()), "a crate that is hit stops riding")
	for i in 600:
		await step()
		var k := p.get_node_or_null("Knock")
		if k == null or not k.is_physics_processing():
			break
	var lay := p.global_transform
	check(not p.has_meta("moved_to") and r._riders.has(p.get_instance_id()) and absf(sd(r, lay.origin).y) < Belt.HALF, "...and rides again when it is done")
	var t := clock
	await step(60)
	check(absf(ahead(r, sd(r, lay.origin).x, sd(r, p.global_position).x) - Belt.SPEED * (clock - t)) < 0.001, "...on from there (%.2f m in a second)" % p.global_position.distance_to(lay.origin))
	# knocked again
	main.knock_prop(int(p.get_meta("prop_index")), Vector3(0.0, 1.0, 9.0))
	await step(2)
	check(not r._riders.has(p.get_instance_id()) and not p.has_meta("rides_from"), "...hit again it stops riding again")
	# while it slides: what the ride adds in a step
	var real := goods("crate", on_belt(r, 2.0))
	await step(4)
	var xf := real.global_transform
	var loose := {}
	var t0 := clock
	for i in 400:
		await step()
		loose = Rides.carry_loose(self, "crate", xf, xf.origin.y, t0, clock)
		xf = Transform3D(Basis(Vector3.UP, loose["turn"]) * xf.basis, loose["to"])
		t0 = clock
	check(xf.origin.distance_to(real.global_position) < 0.005 and xf.basis.x.angle_to(real.global_transform.basis.x) < 0.005, "carry_loose, step by step, takes a sliding prop along as the belt does the one that stands (%.1f mm off after %.1f m)" % [xf.origin.distance_to(real.global_position) * 1000.0, 400 * DT * Belt.SPEED])
	check(Rides.carry_loose(self, "crate", xf.translated(Vector3.UP * 0.1), xf.origin.y + 0.1, clock, clock + DT).is_empty() and Rides.carry_loose(self, "crate", Transform3D(Basis(), ORG + Vector3(0, 0, 5)), 0.0, clock, clock + DT).is_empty(),
			"...not one in the air over it, and not one beside it")
	var spot: Vector3 = on_belt(r, 3.0).origin + Vector3.UP * 0.02
	check(absf(Rides.taken(self, spot, clock, clock + 0.5).distance_to(spot) - 0.6) < 0.001 and Rides.taken(self, spot + Vector3.BACK * 3.0, clock, clock + 0.5) == spot + Vector3.BACK * 3.0, "taken: where the ride has brought whoever was there (0.60 m in half a second), nobody beside it")
	await clear_up([r], [p, real])


# ---------------------------------------------------------------- the host

func _host() -> void:
	Rides.round_begins(self, clock)
	var r := ride("conveyor_belt", ORG)
	var w := ride("big_wheel", ORG + Vector3(0, 0, 40))
	hatch(r, 2.0, r.path.bend, 1.1, 1.3)
	hatch(r, 0.0, -r.path.bend, 0.55, 1.3)
	await step(100)
	var over: Vector3 = on_belt(r, 1.0).origin + Vector3.UP * 0.05
	var cabin: Vector3 = w._frame.global_transform * (w.path.pin(4, w.own(clock)) + Vector3.DOWN * (Wheel.HANG - 0.05))
	check(Rides.deck_speed(self, over) == 0.0 and Rides.deck_speed(self, cabin) == 0.0, "deck_speed, which lets people up and through things, is nothing on a belt or in a cabin")
	check(absf(Rides.carry_speed(self, over) - Belt.SPEED) < 0.001 and absf(Rides.carry_speed(self, cabin) - Wheel.RIM_SPEED) < 0.001 and absf(Rides.rise_speed(self, cabin) - Wheel.RIM_SPEED) < 0.001 and Rides.rise_speed(self, over) == 0.0,
			"...carry_speed and rise_speed are what they really do")
	var cap := func(rad: float, tall: float) -> Array:
		var c := CapsuleShape3D.new()
		c.radius = rad
		c.height = tall
		return [c, Transform3D(Basis(), Vector3.UP * tall * 0.5)]
	var can := func(solid: Array, at: Transform3D) -> bool: return Rides.could_be_here(self, solid[0], at * (solid[1] as Transform3D))
	var angel: Array = cap.call(0.35, 1.7)
	var bent: Array = cap.call(0.35, 1.05)
	var demon: Array = cap.call(0.23, 1.12)
	var s_both: float = r.path.run * 0.5 + 2.0
	var s_small: float = r.path.run * 1.5 + PI * r.path.bend
	var both := on_belt(r, s_both)
	var small := on_belt(r, s_small)
	check(not can.call(angel, both) and can.call(bent, both) and can.call(demon, both), "in the big hatch: no angel standing up; one that crouches, and a demon")
	check(not can.call(bent, small) and not can.call(angel, small) and can.call(demon, small), "in the demons' hatch: no angel at all")
	check(can.call(Rides.box_of("crate"), both) and not can.call(Rides.box_of("bench"), on_belt(r, s_both, 0.0, PI * 0.5)) and can.call(Rides.box_of("bench"), small) and not can.call(Rides.box_of("crate"), small), "...disguises by the shape they have: a crate, no bench across; there a bench, no crate")
	check(not can.call(demon, on_belt(r, s_both, 0.68)) and not can.call(demon, on_belt(r, s_small, 0.5)) and not can.call(demon, both.translated(Vector3.UP * 1.2)), "nobody is in the wall beside a hatch, or over it")
	# honest ones, everywhere the belt takes them and a little off: never refused
	var refused := []
	for solid: Array in [angel, bent, demon, Rides.box_of("crate"), Rides.box_of("bench"), Rides.box_of("barrel"), Rides.box_of("apple")]:
		for k in 40:
			var b := Body.new(on_belt(r, r.path.loop() * k / 40.0, rng.randf_range(-0.6, 0.6), rng.randf_range(0.0, TAU)), solid, clock)
			if in_wall(b):
				continue
			for i in 30:
				b.go(r, clock + (i + 1) * 0.2)
				var said := b.at.translated(Vector3(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.02, 0.05), rng.randf_range(-0.03, 0.03)))
				if not can.call(solid, said):
					refused.append(sd(r, said.origin))
	check(refused.is_empty(), "honest riders of all shapes, reported up to 4 cm off, are never refused (%d: %s)" % [refused.size(), refused.slice(0, 3)])
	check(can.call(angel, Transform3D(Basis(), both.origin + Vector3(0, 0, 3.0))) and can.call(angel, Transform3D(Basis(), ORG + Vector3(2.0, 0.0, r.path.bend + 1.6))), "in a wall that isn't over the belt it has no say: that is the other check's")
	await clear_up([r, w], [])
