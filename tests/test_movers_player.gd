# The player on the conveyor belt and the big wheel, and the host that hears of it (Dec 25). Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_movers_player.gd
# test_movers.gd: the goods ride. test_movers_riding.gd: the sums a rider is carried by. Here it is the real player, step by step: as a
# prop it goes, turns, stops and is held up exactly as the real one beside it; in its own body it crouches through a hatch, is held at
# one that is too low and slid off there; three hosts who hear of it over a good, a bunching and a bad line refuse nothing of that, and
# do refuse who flies up over a belt, goes through the wall beside a hatch, or through one they are too big for.
# The clock is the test's own, as in test_movers.gd.
extends SceneTree

const ORG := Vector3(4, 0, 6)   # (the middle of a ride, on a bare map)
const MapData = preload("res://scripts/map_data.gd")
const Rides = preload("res://scripts/rides.gd")
const Belt = preload("res://scripts/conveyor_belt.gd")
const Wheel = preload("res://scripts/big_wheel.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Bodies = preload("res://scripts/bodies.gd")
const NetGame = preload("res://scripts/net_game.gd")
const Portal = preload("res://scripts/portal.gd")
const DT := 1.0 / 60.0
const LOW := 1.3        # m over the belt: a crouched angel fits, one who stands doesn't
const TINY := 0.55      # ...for demons

var main: Node
var player
var failures := 0
var clock := 1766700000.0
var _boxes := []


class Host extends NetGame:
	var clock := 1000.0
	func now() -> float:
		return clock


# In place of the network.
class Wire extends MultiplayerAPIExtension:
	func _rpc(_peer: int, _object: Object, _method: StringName, _args: Array) -> Error:
		return OK
	func _get_remote_sender_id() -> int:
		return 7
	func _get_unique_id() -> int:
		return 1


func _initialize() -> void:
	seed(20261225)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


# n physics steps, `each` s of the clock long.
func step(n := 1, each := DT) -> void:
	for i in n:
		clock += each
		Rides.preview_time = clock
		await physics_frame
		_tell()


func ride(kind: String, at: Vector3, turned := 0.0) -> Node3D:
	var r: Node3D = load("res://scripts/hollow_buildings.gd").make(kind, 0)
	r.position = at
	r.rotation.y = turned
	main.world_root.add_child(r)
	return r


func box(c: Vector3, s: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = s
	b.add_child(cs)
	main.world_root.add_child(b)
	b.global_position = c
	_boxes.append(b)
	return b


# A wall over the belt's near straight, x from its middle, with a hatch `wide` by `high` in it.
func hatch(r: Node3D, x: float, wide: float, high: float) -> void:
	var top: float = r.path.top
	var c: Vector3 = r.global_position + Vector3(x, 0, r.path.bend)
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
	player.test_input = {}
	player.global_position = ORG + Vector3(0, 1, 18)
	for p in props:
		away(p)
	for n in rides + _boxes:
		n.free()
	_boxes.clear()
	await step(2)


func on_belt(r: Node3D, s: float, d := 0.0, turned := 0.0) -> Transform3D:
	return r._frame.global_transform * Transform3D(Basis(Vector3.UP, r.path.yaw(s) + turned), r.path.at(s, d, r.path.top))


func sd(r: Node3D, p: Vector3) -> Vector2:
	return r.path.along(r._frame.global_transform.affine_inverse() * p)


func ahead(r: Node3D, a: float, b: float) -> float:
	return wrapf(b - a, -r.path.loop() * 0.5, r.path.loop() * 0.5)


# The s of a place on the near straight, x from the ride's middle.
func s_at(r: Node3D, x: float) -> float:
	return sd(r, r.global_position + Vector3(x, 0, r.path.bend)).x


# A round of practice as `role`, the hunt on, with nobody to end it.
func round_as(role: String) -> void:
	main.role = role
	main.start_practice()
	await step(5)
	main.role = role
	main.start_round()   # (the hunt is on at once: Dec 25)
	await step(6)
	main.time_left = 100000.0
	main.rescue_off = true   # (off the map on purpose)
	main._belts_in = INF     # (nor is anybody shoved off a belt they wait on: test_movers_round.gd)
	player = main.player
	player.frozen = false


# As a prop standing like `xf` (its foot), or in our own body there when `kind` is "".
func be(kind: String, xf: Transform3D) -> void:
	player.test_input = {}
	if player.possessed_type != "":
		player.unpossess()
	player.velocity = Vector3.ZERO
	player.global_position = ORG + Vector3(0, 25, 0)
	if kind != "":
		player.force_possess(kind)
		player.rotation.y = 0.0
		player.pivot.rotation.y = 0.0
		player.visual_root.rotation.y = xf.basis.get_euler().y
	player.velocity = Vector3.ZERO
	player.teleport_to(xf.origin)
	player.global_position = xf.origin
	_place_at_hosts(xf.origin)


func _run() -> void:
	Rides.preview_time = clock
	await step(5)
	main.load_map(MapData.clean({"size": 60, "ceiling": 40, "random_props": 0, "pieces": []}))
	await round_as("demon")
	await _put_elsewhere()
	await _beside_the_real_one()
	await _in_the_way()
	await _on_the_wheel()
	await _own_body("demon")
	await _hosts_and_cheats("demon")
	await round_as("angel")
	await _own_body("angel")
	await _on_the_wheel_yourself()
	await _hosts_and_cheats("angel")
	Rides.preview_time = -1.0
	print("test_movers_player: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


# ---------------------------------------------------------------- put somewhere else while riding

# Whoever is moved by something else than the belt (a teleport, a portal, caught, the host's put-back) is there, and nowhere the belt would
# have taken them from there, however long the next step is.
func _put_elsewhere() -> void:
	var r := ride("conveyor_belt", ORG, 0.4)
	await step(5)
	var spot := ORG + Vector3(6.5, 0.0, 1.0)      # (beyond a bend: whoever still counted as riding would go round it in a wide arc)
	for how: String in ["a teleport", "a portal", "the host's put-back", "being caught", "an orb's pull"]:
		var worst := 0.0
		for kind: String in ["crate", ""]:
			for each: float in [DT, 0.3, 1.0]:
				if player.role != "demon":
					await round_as("demon")
				be(kind, on_belt(r, 1.0))
				await step(20)
				if player.ride_at < 0.0:
					check(false, "%s: it rode to begin with" % how)
				var to: Vector3 = await _put(how, spot)
				await step(1, each)
				worst = maxf(worst, Vector2(player.global_position.x - to.x, player.global_position.z - to.z).length())
				await step(2)
				worst = maxf(worst, Vector2(player.global_position.x - to.x, player.global_position.z - to.z).length())
		check(worst < 0.02, "%s while riding: there you are, and stay, however long the next step is (%.2f m off at most)" % [how, worst])
	# onto another place on the belt: it rides on from there
	if player.role != "demon":
		await round_as("demon")
	be("crate", on_belt(r, 1.0))
	await step(20)
	main.online_correct(on_belt(r, 7.0, 0.3).origin)
	await step(1, 0.3)
	var went := ahead(r, 7.0, sd(r, player.global_position).x)
	check(went > -0.02 and went < Belt.SPEED * 0.3 + 0.03, "put back to another place on the belt: no further than the belt goes in that time (%.2f m)" % went)
	went = sd(r, player.global_position).x
	await step(60)
	check(absf(ahead(r, went, sd(r, player.global_position).x) - Belt.SPEED) < 0.03 and player.ride_at == clock, "...and it rides on from there")
	await clear_up([r], [])


# Gives back where that has put us.
func _put(how: String, to: Vector3) -> Vector3:
	match how:
		"a teleport":
			player.teleport_to(to)
		"the host's put-back":
			main.online_correct(to)
		"being caught":
			main.online_you_were_caught(to)
		"an orb's pull":
			player.pull_to(to)
			for i in 90:
				await step()
				if player._pull_time <= 0.0:
					break
		"a portal":
			var here: Vector3 = player.global_position
			main.PORTALS = Portal.from_pieces([{"type": "portal", "pos": [here.x, here.y + 0.6, here.z], "rot": [0, 0, 0], "channel": 1, "way": 0, "radius": 1.2},
					{"type": "portal", "pos": [to.x, 1.3, to.z], "rot": [0, 0, 0], "channel": 1, "way": 0, "radius": 1.2}])
			main._portal_ready = 0.0
			main._portal_block = -1
			main._tick_portals()
			main.PORTALS = []
			check(player.global_position.distance_to(to) < 2.5, "(through the portal: %s)" % player.global_position)
			player.clear_dash()
	player.velocity = Vector3.ZERO
	return player.global_position


# ---------------------------------------------------------------- as a prop

# [how far apart along the belt, across it, in height, turned (deg)] the player is from the real prop, less what it was at first.
func apart(r: Node3D, p: Node3D) -> Array:
	var a := sd(r, p.global_position)
	var b := sd(r, player.global_position)
	# (as the belt runs where each of them is)
	var turned := wrapf(player.shown_yaw() - r.path.yaw(b.x) - p.global_rotation.y + r.path.yaw(a.x), -PI, PI)
	return [ahead(r, a.x, b.x), b.y - a.y, player.global_position.y - p.global_position.y, rad_to_deg(turned)]


func _beside_the_real_one() -> void:
	for kind: String in ["crate", "bench", "barrel"]:
		var r := ride("conveyor_belt", ORG)
		var s := s_at(r, -2.5)
		var real := goods(kind, on_belt(r, s, 0.0, 0.4))
		await step(8)
		# (behind it, by as much as doesn't touch)
		be(kind, on_belt(r, sd(r, real.global_position).x - 1.1, 0.0, 0.4))
		player.visual_root.rotation.y = real.global_rotation.y
		watch("demon")
		await step(20)
		var first := apart(r, real)
		var off := [0.0, 0.0, 0.0, 0.0]
		var stood := 0.0
		var rode := 0
		var was := player.global_position as Vector3
		var said := ""
		for i in int(r.path.loop() / Belt.SPEED * 60.0) + 90:
			# a lever half way, a long frame now and then
			if i == 300:
				Rides.set_still(r, true)
			if i == 420:
				Rides.set_still(r, false)
			await step(1, 0.25 if i % 200 == 150 else DT)
			var now := apart(r, real)
			for k in 4:
				off[k] = maxf(off[k], absf(now[k] - first[k]))
			if i > 380 and i < 415:
				stood = maxf(stood, player.global_position.distance_to(was))
			was = player.global_position
			rode += 1 if player.ride_at == player.path_t and player.is_on_floor() else 0
			if said == "" and absf(now[0] - first[0]) > 0.01:
				said = " (first at step %d: %s)" % [i, now]
		check(off[0] < 0.004 and off[1] < 0.004 and off[2] < 0.01 and off[3] < 0.3, "as a %s, once round the belt behind a real one, with a stop and four long frames: %.1f mm off along it, %.1f across, %.1f in height, %.2f deg%s" % [kind, off[0] * 1000.0, off[1] * 1000.0, off[2] * 1000.0, off[3], said])
		check(stood < 0.0005, "...and stands where it stands while the belt does (%.2f mm a step)" % (stood * 1000.0))
		check(rode > 1000, "...and knows that it rides (%d steps)" % rode)
		verdict("a %s riding once round" % kind)
		await clear_up([r], [real])


# Held up at a hatch, both of them, at the same spot; goods waiting there are in nobody's way.
func _in_the_way() -> void:
	for kind: String in ["crate", "barrel"]:
		var tall := PropLib.height(kind)
		var r := ride("conveyor_belt", ORG)
		hatch(r, 2.0, 1.2, tall - 0.1)
		var s := s_at(r, 0.4)
		var real := goods(kind, on_belt(r, s - 1.2))
		await step(8)
		var stop := -1.0
		await step(200)
		stop = sd(r, real.global_position).x
		away(real)
		real = goods("apple", on_belt(r, fposmod(stop - 0.5, r.path.loop()), 0.45))   # (small goods in front of it, that fit through)
		await step(2)
		be(kind, on_belt(r, s - 1.2))
		watch("demon")
		await step(200)
		var mine := sd(r, player.global_position).x
		check(absf(ahead(r, stop, mine)) < 0.006 and player.ride_held > 0.5 and player.global_position.distance_to(on_belt(r, stop).origin) < 0.01, "a hatch too low for a %s holds us up where it holds up a real one (%.1f mm apart), and nothing pushes us off (held %.1f s)" % [kind, absf(ahead(r, stop, mine)) * 1000.0, player.ride_held])
		verdict("a %s held at a hatch" % kind)
		# the real one waits there now, and we come along behind it
		away(real)
		var waits := goods(kind, on_belt(r, stop))
		waits.set_meta("rides_from", [on_belt(r, stop), clock])
		await step(4)
		var held_at := waits.global_position
		be(kind, on_belt(r, s - 1.2))
		watch("demon")
		await step(200)
		mine = sd(r, player.global_position).x
		check(held_at.distance_to(waits.global_position) < 0.001 and absf(ahead(r, stop, mine)) < 0.006, "...and right through a real one that waits there, as goods do (%.1f mm from where it stands)" % (absf(ahead(r, stop, mine)) * 1000.0))
		# we walk off: things are things again
		player.test_input = {"dir": Vector2(0, 1)}
		await step(60)
		check(player._went_through.is_empty() and player.global_position.distance_to(on_belt(r, stop).origin) > 0.5, "...and once we walk away it is as solid to us as ever")
		verdict("a %s among the held" % kind)
		await clear_up([r], [waits])


func _cabin(w: Node3D, i: int, off := Vector3.ZERO) -> Vector3:
	return w._frame.global_transform * (w.path.pin(i, w.own(clock)) + Vector3(0, -Wheel.HANG, 0) + off)


func _on_the_wheel() -> void:
	var w := ride("big_wheel", ORG)
	await step(4)
	for kind: String in ["pot", "books"]:
		var real := goods(kind, Transform3D(Basis(), _cabin(w, 2, Vector3(-0.42, 0, 0))))
		real.set_meta("rides_from", [real.global_transform, clock])
		be(kind, Transform3D(Basis(), _cabin(w, 2, Vector3(0.42, 0, 0))))
		watch("demon")
		await step(10)
		var first: Vector3 = player.global_position - real.global_position
		var off := 0.0
		var floor_off := 0
		var turn: float = player.shown_yaw()
		for i in 60 * 20:
			await step(1, 0.2 if i % 300 == 200 else DT)
			off = maxf(off, (player.global_position - real.global_position - first).length())
			floor_off += 0 if player.is_on_floor() else 1

		check(off < 0.01 and floor_off == 0 and absf(wrapf(player.shown_yaw() - turn, -PI, PI)) < 0.001, "as a %s in a cabin beside a real one, up and over: never more than %.1f mm off, on its floor all the while (%d steps not)" % [kind, off * 1000.0, floor_off])
		verdict("a %s in a cabin" % kind)
		away(real)
	await clear_up([w], [])


# ---------------------------------------------------------------- in our own body

func _own_body(role: String) -> void:
	var tall := Bodies.height_for(role)
	var low: float = Bodies.solid(role, true)[0].height
	var r := ride("conveyor_belt", ORG)
	await step(4)
	# riding, walking on it, jumping off it
	be("", on_belt(r, s_at(r, -2.0)))
	watch(role)
	await step(20)
	var from: Vector3 = player.global_position
	await step(60)
	check(absf(player.global_position.x - from.x) > 1.15 and absf(player.global_position.x - from.x) < 1.25 and Vector2(player.velocity.x, player.velocity.z).length() < 0.05 and player.is_on_floor(), "%s: standing still on a belt takes us along at its speed (%.2f m in a second), none of it our own" % [role, absf(player.global_position.x - from.x)])
	var yaw: float = player.rotation.y
	await step(150)
	check(absf(wrapf(player.rotation.y - yaw, -PI, PI)) < 0.0001 and player.ride_at >= 0.0, "...and round its bend without turning the way we look")
	player.test_input = {"jump": true}
	await step(3)
	player.test_input = {}
	var there := Vector2(player.velocity.x, player.velocity.z).length()
	check(there > 0.8 and player.ride_at < 0.0, "...a jump off it keeps its speed (%.2f m/s)" % there)
	await step(60)
	verdict("%s, a ride and a jump" % role)
	# a hatch we fit through crouched only
	hatch(r, 2.0, 1.2, low + 0.12)
	await step(2)
	r.path.forget_walls()
	be("", on_belt(r, s_at(r, 0.0)))
	watch(role)
	await step(20)
	var legs := [player._rig._speed, INF]   # (how fast its legs go: riding, and held up there)
	for i in 240:
		await step(1)
		if player.ride_held > player.HELD_ON - 0.1 and legs[1] == INF:
			legs[1] = player._rig._speed
	check(legs.max() < 0.3, "...riding a belt it stands, and at a hatch that holds it up it doesn't walk on the spot (%.2f and %.2f m/s)" % legs)
	check(sd(r, player.global_position).y > Belt.HALF and player.ride_at < 0.0 and player.global_position.x < ORG.x + 1.95, "...at a hatch too low to stand in we are held up, and then slid off beside it (we are %.2f m out from the belt's middle, %.2f m past the wall)" % [sd(r, player.global_position).y, player.global_position.x - ORG.x - 2.0])
	verdict("%s, held at a hatch" % role)
	# all the way down to the ground beside it, wherever across the belt we stood; and walking, or crouching, is ours at any time
	var ends := []
	for d: float in [-0.4, 0.0, 0.4]:
		be("", on_belt(r, s_at(r, 1.0), d))
		watch(role)
		await step(300)
		ends.append(player.global_position - ORG)
		await step(60)
		check(player.global_position.distance_to(ORG + ends[-1]) < 0.001, "(there we stay)")
	check(ends.all(func(p: Vector3) -> bool: return p.y < 0.01 and p.x < 1.95), "...and stand on the ground beside it then, not on its rail (%s)" % [ends.map(func(p: Vector3) -> Vector3: return p.snapped(Vector3.ONE * 0.01))])
	verdict("%s, slid off a belt" % role)
	be("", on_belt(r, s_at(r, 1.0)))
	watch(role)
	for i in 200:
		await step(1)
		if sd(r, player.global_position).y > 0.75:
			break
	player.test_input = {"dir": Vector2(-1, 0)}
	player.rotation.y = 0.0
	player.pivot.rotation.y = 0.0
	var on_rail: Vector3 = player.global_position
	await step(20)
	player.test_input = {}
	check(on_rail.y > 0.4 and player.global_position.x < on_rail.x - 0.5 and absf(player.global_position.z - on_rail.z) < 0.35, "...on the rail we can walk off along it (%s)" % (player.global_position - on_rail).snapped(Vector3.ONE * 0.01))
	be("", on_belt(r, s_at(r, 0.0)))
	watch(role)
	for i in 200:
		await step(1)
		if player.ride_held > player.HELD_ON + 0.1:
			break
	player.test_input = {"sneak": true}
	await step(110)
	check(player.global_position.x > ORG.x + 2.05 and player.global_position.y > 0.4, "...and crouch while it slides us, and ride through (%s)" % (player.global_position - ORG).snapped(Vector3.ONE * 0.01))
	player.test_input = {}
	be("", on_belt(r, s_at(r, 0.0)))
	watch(role)
	player.test_input = {"sneak": true}
	await step(110)
	var past: float = player.global_position.x
	check(past > ORG.x + 2.05 and absf(player.global_position.y - r.path.top) < 0.02 and player.ride_held == 0.0, "...crouched we ride through it (%.2f m past the wall)" % (past - ORG.x - 2.0))
	verdict("%s, crouched through" % role)
	# up again as soon as there is room, not before
	be("", on_belt(r, s_at(r, 0.6)))
	player.test_input = {"sneak": true}
	await step(30)
	var stood_in := false
	player.test_input = {}
	for i in 120:
		await step(1)
		stood_in = stood_in or (not player.crouched and absf(player.global_position.x - ORG.x - 2.0) < 0.1 + Bodies.solid(role)[0].radius - 0.05)
	check(not stood_in and not player.crouched, "...let go of the key in the hatch, we stay down till we are out")
	await clear_up([r], [])
	# one for props and smaller ones only
	r = ride("conveyor_belt", ORG)
	hatch(r, 2.0, 0.9, minf(TINY, low - 0.1))
	be("", on_belt(r, s_at(r, 0.0)))
	watch(role)
	player.test_input = {"sneak": true}
	var worst := -INF
	for i in 260:
		await step(1)
		worst = maxf(worst, player.global_position.x)
	check(worst < ORG.x + 1.9 and sd(r, player.global_position).y > Belt.HALF, "...at a hatch too low even crouched we never get in (%.2f m short of the wall) and are slid off" % (ORG.x + 1.9 - worst))
	verdict("%s, at a hatch for props" % role)
	await clear_up([r], [])
	if tall > 0.0 and role == "demon":
		return
	# against the belt, by hand: walking on it is walking
	r = ride("conveyor_belt", ORG)
	await step(4)
	be("", on_belt(r, s_at(r, 2.0)))
	watch(role)
	player.pivot.rotation.y = 0.0
	player.rotation.y = 0.0
	await step(10)
	from = player.global_position
	player.test_input = {"dir": Vector2(1, 0), "run": true}
	await step(60)
	player.test_input = {}
	check(absf(player.global_position.x - from.x) > 3.0, "...running on it adds up (%.1f m in a second)" % absf(player.global_position.x - from.x))
	verdict("%s, running on a belt" % role)
	await clear_up([r], [])


func _on_the_wheel_yourself() -> void:
	var w := ride("big_wheel", ORG)
	await step(4)
	be("", Transform3D(Basis(), _cabin(w, 1) + Vector3.UP * 0.01))
	watch("angel")
	await step(20)
	var off := 0.0
	var loose := 0
	var high := -INF
	var foot := player.global_position - _cabin(w, 1) as Vector3
	for i in 60 * 30:
		await step(1)
		var now: float = (player.global_position - _cabin(w, 1) - foot).length()
		if now > off + 0.002:
			print("   step %d: %s" % [i, player.global_position - _cabin(w, 1) - foot])
		off = maxf(off, now)
		loose += 0 if player.is_on_floor() else 1
		high = maxf(high, player.global_position.y)
	check(off < 0.01 and loose == 0 and high > 5.0, "in a cabin of the wheel in our own body, half a minute, up to %.1f m: %.1f mm off, on its floor all the while" % [high, off * 1000.0])
	player.test_input = {"jump": true}
	await step(2)
	player.test_input = {}
	await step(80)
	check(player.is_on_floor() and player.ride_at >= 0.0 and absf(player.global_position.y - _cabin(w, 1).y) < 0.03, "...a jump comes down in it again")
	verdict("angel, in a cabin of the wheel")
	# pulling themselves up onto something: what the others are told of it is as of now, all the way
	var roof: Array = await _pulled_up(_cabin(w, 1) + Vector3(0.3, Wheel.HEAD + Wheel.ROOF.y, 0))
	check(roof == [40, 0], "...up onto its roof they ride all the way (%d steps of 40, %d with word of an earlier moment)" % roof)
	var r := ride("conveyor_belt", ORG + Vector3(0, 0, 12))
	var ledge := box(ORG + Vector3(0, 0.75, 12.0 + r.path.bend + 1.4), Vector3(8, 1.5, 0.8))
	await step(4)
	be("", on_belt(r, s_at(r, -2.0)))
	await step(10)
	var off_it: Array = await _pulled_up(ledge.global_position + Vector3(-1.5, 0.75, 0))
	check(off_it[1] == 0 and player.ride_at < 0.0, "...from a belt up onto a ledge beside it they don't (%d steps riding, %d with word of an earlier moment)" % off_it)
	await clear_up([w, r], [])


# [steps riding, steps with word of an earlier moment]
func _pulled_up(to: Vector3) -> Array:
	player._mantle_from = player.global_position
	player._mantle_to = to
	player._mantle_total = 0.7
	player._mantle_time = 0.7
	var out := [0, 0]
	for i in 40:
		await step(1)
		out[0] += 1 if player.ride_at == clock else 0
		out[1] += 1 if player.ride_at >= 0.0 and player.ride_at != clock else 0
	return out


# ---------------------------------------------------------------- the hosts

var hosts: Array = []
var held := [[], [], []]       # per host: [when it arrives, ...]
var tick := 0
var blocked := 0.0
var held_role := ""


# Three hosts who hear from the player from now on, each over a line of its own (test_honest_moves.gd).
func watch(role: String) -> void:
	_dismiss()
	held_role = role
	tick = 0
	blocked = 0.0
	for i in 3:
		var h := Host.new()
		h.main = main
		h.is_host = true
		h.phase = "hunting"
		h.any_copy = true
		h.auto_kick = false
		h.name = "Host%d" % i
		root.add_child(h)
		h.set_process(false)
		h.set_physics_process(false)
		h.clock = clock
		set_multiplayer(Wire.new(), h.get_path())
		var rec: Dictionary = h._new_record("Honest")
		rec["role"] = role
		h._new_body(rec)
		rec["in_round"] = true
		h._reset_round_mirrors(rec)
		rec["form"] = player.possessed_type
		h.peers = {7: rec}
		h._place(rec, player.global_position)
		rec["grace_until"] = 0.0
		rec["moved_until"] = 0.0
		var body: Node3D = h._get_or_make_remote(rec["eid"])
		body.snap = true
		body.collision_layer = 0
		hosts.append(h)


func _place_at_hosts(_to: Vector3) -> void:
	_dismiss()


func _dismiss() -> void:
	for h in hosts:
		h._clear_remotes()
		h.free()
	hosts = []
	held = [[], [], []]


func _tell() -> void:
	if hosts.is_empty():
		return
	tick += 1
	if tick % 2 == 1:
		var word := [player.global_position, player.shown_yaw(), player.possessed_type, player.flying, player.sneaking, player.prop_pose(), player.ride_at]
		held[0].append([clock] + word)
		held[1].append([ceilf(clock * 10.0) / 10.0] + word)
		if randf() < 0.004:
			blocked = clock + randf_range(0.15, 0.5)
		if randf() > 0.08:
			held[2].append([maxf(clock + randf() * 0.03, blocked)] + word)
	for n in 3:
		var h = hosts[n]
		h.clock = clock
		while not held[n].is_empty() and float(held[n][0][0]) <= clock:
			var w: Array = held[n].pop_front()
			h.c_state(w[1], w[2], w[3], w[4], w[5], w[6], -1.0, w[7])


func verdict(what: String) -> void:
	var said := []
	for h in hosts:
		said += h.cheat_log.slice(0, 3)
	check(said.is_empty() and hosts.size() == 3, "   the hosts refuse nothing: %s %s" % [what, said if not said.is_empty() else ""])
	_dismiss()


# Made-up reports: `way`: seconds -> [where, as what, crouched], till 1.5 seconds after the first one refused. -> what the host refused,
# and last where it has them.
func made_up(role: String, way: Callable, secs: float, form := "") -> Array:
	watch(role)
	var h = hosts[0]
	var rec: Dictionary = h.peers[7]
	rec["form"] = form
	h._place(rec, (way.call(0.0) as Array)[0])
	rec["grace_until"] = 0.0
	rec["moved_until"] = 0.0
	rec["skill_ready"]["dash"] = INF   # (no Dash of theirs explains it)
	hosts = []
	for i in 30:
		h.clock += 1.0 / 30.0
		clock += 1.0 / 30.0
		Rides.preview_time = clock
		h.c_state((way.call(0.0) as Array)[0], 0.0, form, false, (way.call(0.0) as Array)[1], Transform3D.IDENTITY, -1.0, clock)
	var before: int = h.cheat_log.size()
	var last: float = h.clock
	for i in int(secs * 30.0):
		h.clock += 1.0 / 30.0
		clock += 1.0 / 30.0
		Rides.preview_time = clock
		var at: Array = way.call((i + 1) / 30.0)
		h.c_state(at[0], 0.0, form, false, at[1], Transform3D.IDENTITY, -1.0, clock)
		last = h.clock if h.cheat_log.size() == before else last
		if h.clock > last + 1.5:
			break
	var out: Array = h.cheat_log.slice(before) + [rec["valid_pos"]]
	hosts = [h]
	_dismiss()
	return out


func _hosts_and_cheats(role: String) -> void:
	var r := ride("conveyor_belt", ORG)
	hatch(r, 2.0, 1.0, 0.5)
	await step(10)
	r.path.forget_walls()
	var z: float = r.global_position.z + r.path.bend
	var top: float = r.path.top
	var on := func(x: float, y := 0.0, dz := 0.0) -> Vector3: return Vector3(ORG.x + x, top + y, z + dz)
	var beside := made_up(role, func(t: float) -> Array: return [on.call(-2.0 + t * 1.2, t * 25.0, -12.0), false], 2.0)
	var got := made_up(role, func(t: float) -> Array: return [on.call(-2.0 + t * 1.2, t * 25.0), false], 2.0)
	check(got.size() > 1 and "going up too fast" in str(got[0]) and absf(got[-1].y - beside[-1].y) < 2.5, "%s: up over a belt at 25 m/s is refused about as soon as anywhere else (%.1f m up, else %.1f; %s)" % [role, got[-1].y - top, beside[-1].y - top, got[0]])
	got = made_up(role, func(t: float) -> Array: return [on.call(0.0 + t * 1.2, 0.0, 1.0), false], 4.0)
	check(got.size() > 1 and "wall" in str(got[0]) and got[-1].x < ORG.x + 1.95, "...through the wall beside a hatch too (%s)" % [got[0]])
	got = made_up(role, func(t: float) -> Array: return [on.call(0.0 + t * 1.2), true], 4.0)
	check(got.size() > 1 and "wall" in str(got[0]) and got[-1].x < ORG.x + 1.95, "...and through a hatch too low for them, crouched as they say they are (%s)" % [got[0]])
	got = made_up(role, func(t: float) -> Array: return [on.call(0.0 + t * 13.0), true], 0.4)
	check(got.size() > 1 and "wall" in str(got[0]) and got[-1].x < ORG.x + 1.95, "...nor on the run, never saying they were in it (%s)" % [got[0]])
	got = made_up(role, func(t: float) -> Array: return [on.call(-3.4 + t * 7.0 * 1.6), false], 0.4)
	check(got.size() == 1 or role == "demon", "...running along it with it isn't (%s)" % [got[0]])

	got = made_up(role, func(t: float) -> Array: return [on.call(-3.2, 0.0, -t * 26.0), false], 1.5)
	check(got.size() > 1 and "too fast" in str(got[0]), "...26 m/s away from it is (%s)" % [got[0]])
	if role == "demon":
		got = made_up(role, func(t: float) -> Array: return [on.call(0.0 + t * 1.2), false], 4.0, "hay")
		check(got.size() > 1 and "wall" in str(got[0]) and got[-1].x < ORG.x + 1.95, "...a hay bale through a hatch for apples is refused (%s)" % [got[0]])
		got = made_up(role, func(t: float) -> Array: return [on.call(0.0 + t * 1.2), false], 4.0, "apple")
		check(got.size() == 1 and got[-1].x > ORG.x + 4.0, "...an apple through it is not")
	await clear_up([r], [])
	# standing still on it: no sign of life, and a demon has to taunt
	r = ride("conveyor_belt", ORG)
	await step(4)
	watch(role)
	var h = hosts[0]
	hosts = []
	var rec: Dictionary = h.peers[7]
	h._place(rec, on.call(-3.0))
	var spot: Vector3 = on.call(-3.0)
	h._ticked_at = h.clock - 0.02
	var late: float = clock - h._ride_moment(clock - 1.0, spot)
	h._ticked_at = h.clock - 0.9
	check(late < 0.65 and absf(clock - h._ride_moment(clock - 1.0, spot) - 1.0) < 0.001 and h._ride_moment(clock - 1.0, spot + Vector3(0, 0, 5)) < 0.0, "...a second ago isn't believed (%.2f s), but when it was the host's own game that stood still for so long" % late)
	h._ticked_at = -1.0
	for i in 30 * 8:
		h.clock += 1.0 / 30.0
		clock += 1.0 / 30.0
		Rides.preview_time = clock
		var at := Rides.taken(self, on.call(-3.0), clock - (i + 1) / 30.0, clock) if role == "angel" else (on.call(-3.0) as Vector3)
		if role == "demon":
			at = r.carry(on.call(-3.0), -1, clock - (i + 1) / 30.0, clock)
		h.c_state(at, 0.3, "", false, true, Transform3D.IDENTITY, -1.0, clock)
		if i == 30:
			rec["active_at"] = -1.0
			rec.erase("still_pos")
			h._check_still_demons()
		h._check_still_demons()
	check(float(rec["active_at"]) == -1.0, "...%s that only stands on a belt counts as idle" % ("an angel" if role == "angel" else "a demon"))
	if role == "demon":
		check(h.clock - float(rec["still_since"]) > 6.0, "...and as one that hasn't moved, so it has to taunt (still for %.1f s)" % (h.clock - float(rec["still_since"])))
	hosts = [h]
	_dismiss()
	await clear_up([r], [])
