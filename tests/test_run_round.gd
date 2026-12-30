# Running round a car or a hydrant, hugging it, looks smooth (Dec 26: "awful jitter that we see on most cars and the fire
# hydrant when we run around them").
#   godot --headless --fixed-fps 144 -s res://tests/test_run_round.gd       (-- --only=car_taxi,firehydrant --role=demon --lean=0.7 --log)
# A real player runs round each thing with the key held, turning as a player does, now and then into it, and what is drawn is
# looked at on every frame: how far the picture sits off a smooth line (cm), how often the body hops, how often it all but stops.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Models = preload("res://scripts/models.gd")
const Minion = preload("res://scripts/minion.gd")

var LEANS := [0.0, 0.3, 0.7, 1.2]
const DEEP := {"city/car_taxi": [1.05, 1.25]}   # ...and these: the engine lost the floor there and we were 10 cm in the ground for a step (Dec 29)
var nostep := false
var deep_too := true
var main: Node
var player: CharacterBody3D
var failures := 0
var probe: Probe
var _fps := 60
var _most := [0, 0.0, 0]   # hops, cm, steps all but stopped: the worst round of them all
var _deepest := 0.0         # cm somebody was in the ground (it lies at 0)


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	seed(20261226)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


# What is about to be drawn (its _process runs after everybody else's).
class Probe extends Node:
	var p: Node
	var on := false
	var cam := []     # (the point the camera hangs from: how the player turns it is their own business)
	var boom := []    # ...and how far back it hangs
	var body := []
	var ts := []
	func _process(_delta: float) -> void:
		if on:
			ts.append((Engine.get_physics_frames() + Engine.get_physics_interpolation_fraction()) / float(Engine.physics_ticks_per_second))
			cam.append(p.pivot.global_position)
			boom.append(p.spring.spring_length)
			body.append(p.visual_root.global_position)


# (one of these before all the others' steps and one after: how long a step took)
class Clock extends Node:
	var at := 0
	func _physics_process(_delta: float) -> void:
		at = Time.get_ticks_usec()


var clock_a := Clock.new()
var clock_b := Clock.new()


func _run() -> void:
	clock_a.process_physics_priority = -1000000
	clock_b.process_physics_priority = 1000000
	root.add_child(clock_a)
	root.add_child(clock_b)
	for i in 5:
		await physics_frame
	var things := ["city/firehydrant", "city/car_taxi", "city/car_sedan", "city/car_hatchback", "city/car_stationwagon", "city/car_police", "city/car_pickup", "city/car_motorcycle", "city/car_wreck_old"]
	var roles := ["angel", "demon"]
	var log := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			things = Array(a.trim_prefix("--only=").split(",")).map(func(t): return t if "/" in t else "city/" + t)
		if a.begins_with("--lean="):
			LEANS = Array(a.trim_prefix("--lean=").split(",")).map(func(t): return float(t))
			deep_too = false
		if a.begins_with("--role="):
			roles = [a.trim_prefix("--role=")]
		log = log or a == "--log"
		nostep = nostep or a == "--nostep"
	var pieces := []
	for i in things.size():
		pieces.append({"type": "model", "model": things[i], "pos": [(i % 3) * 14 - 14, 0.02 if i > 0 else 0.0, floori(i / 3.0) * 14 - 14]})
	main.load_map(MapData.clean({"size": 60, "ceiling": 40, "random_props": 0, "pieces": pieces}))
	if nostep:
		for b in main.world_root.find_children("*", "StaticBody3D", true, false):
			b.set_meta("no_step", true)
	for t in things:
		print("%s: %d triangles solid, %s" % [t, Models.faces(t).size() / 3, Models.size(t)])
	probe = Probe.new()
	probe.process_priority = 1000000
	root.add_child(probe)
	for role: String in roles:
		main.role = role
		main.start_practice()
		for i in 5:
			await physics_frame
		main.role = role
		main.start_round()
		await physics_frame
		if main.state == main.State.HIDING:
			main.time_left = 0.0
		for i in 5:
			await physics_frame
		main.time_left = 100000.0
		player = main.player
		player.frozen = false
		probe.p = player
		for i in things.size():
			for lean: float in LEANS + (DEEP.get(things[i], []) if deep_too else []):
				await _round_it(role, things[i], pieces[i]["pos"], lean, log)
	var by_us := _deepest
	_deepest = 0.0
	await _decoy_at_a_wall()
	check(_most[0] <= 8, "never more than 8 hops on the way round a thing (%d; it was 51)" % _most[0])
	var most_cm := 6.0 * maxf(1.0, 60.0 / _fps)   # (just walking into something and stopping there is half a frame's walk: 5 cm at 60)
	check(_most[1] <= most_cm, "what is drawn never sits more than %.0f cm off its own even way (%.1f; it was 48)" % [most_cm, _most[1]])
	check(_most[2] <= 20, "along it, or leaning into it a little, nobody is held up for longer than a wheel sticking out does (%d steps)" % _most[2])
	check(by_us < 0.5, "pressed against a side, nobody is pushed into the ground, not for a step (%.1f cm; it was 10)" % by_us)
	check(_deepest < 0.5, "nor is a decoy that walks into a wall (%.1f cm; it was 7.4)" % _deepest)
	print("%d failed" % failures)
	quit(1 if failures > 0 else 0)


# A demon's decoy walks straight into a wall, at one spot after another: stopped dead, it feels for the floor every step.
func _decoy_at_a_wall() -> void:
	var wall := StaticBody3D.new()
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	box.shape.size = Vector3(44, 3, 1)
	wall.add_child(box)
	main.world_root.add_child(wall)
	wall.global_position = Vector3(0, 1.5, 20)
	var m := Minion.new()
	main.world_root.add_child(m)
	m.life = 1000.0
	m.steering = true
	for i in 60:
		m.global_position = Vector3(-20.0 + i * 0.67, 0.02, 21.0)
		for t in 16:
			m._hop_timer = 1000.0
			m._stuck_time = 0.0   # (it would hop)
			m.walk_to(m.global_position + Vector3(0, 0, -3))
			await physics_frame
			if t > 3:
				_deepest = maxf(_deepest, -m.global_position.y * 100.0)
	m.queue_free()
	wall.queue_free()


# Once round it and a bit, `lean`: how much of each step goes into it (radians off going along it).
func _round_it(role: String, thing: String, at: Array, lean: float, log: bool) -> void:
	var c := Vector3(at[0], at[1], at[2])
	var half: Vector3 = Models.size(thing) * 0.5
	var out := 0.75
	player.teleport_to(c + Vector3(half.x + out, 0.05, 0.0))
	player.velocity = Vector3.ZERO
	player.test_input = {}
	for i in 20:
		await physics_frame
	probe.cam.clear()
	probe.boom.clear()
	probe.body.clear()
	probe.ts.clear()
	probe.on = true
	var hops := 0
	var stops := 0
	var ticks := 0
	var turned := 0.0
	var last := player.global_position
	var was_dir := Vector2.ZERO
	var kinks := 0
	var took := []
	while ticks < 900 and absf(turned) < TAU * 1.1:
		var d := player.global_position - c
		# (along the box round it, corners rounded, and a little into it)
		var near := Vector3(clampf(d.x, -half.x, half.x), 0.0, clampf(d.z, -half.z, half.z))
		var n := Vector3(d.x - near.x, 0.0, d.z - near.z)
		if n.length() < 0.05:
			n = Vector3(d.x / half.x, 0.0, d.z / half.z)
		n = n.normalized()
		var along := n.cross(Vector3.UP)
		var off := (Vector3(d.x, 0.0, d.z) - near).length()
		var way := (along * cos(lean) - n * sin(lean)) if lean > 0.0 else (along - n * clampf((off - out) * 2.0, -0.6, 0.6)).normalized()
		if role == "angel":
			player.rotation.y = atan2(-way.x, -way.z)
		else:
			player.pivot.rotation.y = wrapf(atan2(-way.x, -way.z) - player.rotation.y, -PI, PI)
		player.test_input = {"dir": Vector2(0, -1), "run": false}
		var a0 := atan2(d.z, d.x)
		await physics_frame
		took.append((clock_b.at - clock_a.at) / 1000.0)
		ticks += 1
		var now := player.global_position
		var step := now - last
		var flat := Vector2(step.x, step.z)
		turned += wrapf(atan2(now.z - c.z, now.x - c.x) - a0, -PI, PI)
		if ticks > 12:
			_deepest = maxf(_deepest, -now.y * 100.0)
			if absf(step.y) > 0.012:
				hops += 1
			if flat.length() < 0.03:
				stops += 1
			if flat.length() > 0.02 and was_dir.length() > 0.02 and absf(flat.angle_to(was_dir)) > 0.3:
				kinks += 1
			if log:
				print("   %4d  at %s  step (%.3f, %.3f, %.3f) len %.3f  wall %s n %s floor %s lift %.2f" % [ticks, player.global_position - c, step.x, step.y, step.z, flat.length(), player.is_on_wall(), player.get_wall_normal() if player.is_on_wall() else Vector3.ZERO, player.is_on_floor(), player._step_lift], " | ", _touched())
		was_dir = flat
		last = now
	probe.on = false
	player.test_input = {}
	took.sort()
	_most[0] = maxi(_most[0], hops)
	if lean < 0.5:
		_most[2] = maxi(_most[2], stops)
	var cj := _jerk(probe.cam)
	var bj := _jerk(probe.body)
	_most[1] = maxf(_most[1], maxf(cj[0], bj[0]))
	var zooms := 0.0
	for i in range(1, probe.boom.size()):
		zooms += absf(probe.boom[i] - probe.boom[i - 1])
	print("%-6s %-22s lean %.2f: %3d ticks round, %3d hops, %3d all but stopped, %3d kinks | drawn: camera %.1f cm worst, %.2f rms; body %.1f worst, %.2f rms; camera in and out %.1f m; step %.2f ms, 95th %.2f" % [role, thing.get_slice("/", 1), lean, ticks, hops, stops, kinks, cj[0], cj[1], bj[0], bj[1], zooms, took[took.size() / 2], took[int(took.size() * 0.95)]])


func _touched() -> String:
	var out := ""
	for i in player.get_slide_collision_count():
		var c := player.get_slide_collision(i)
		for j in c.get_collision_count():
			out += " %s at %s" % [c.get_normal(j).snapped(Vector3.ONE * 0.01), (c.get_position(j) - player.global_position).snapped(Vector3.ONE * 0.01)]
	return out


# How far each drawn spot lies off the middle of the ones 1/60 s before and after it, cm: [worst, rms] (0: a straight, even line).
func _jerk(at: Array) -> Array:
	var fps := maxi(int(round(1.0 / maxf(probe.ts[1] - probe.ts[0], 0.0001))), 1) if probe.ts.size() > 2 else 60
	_fps = fps
	var k := maxi(int(round(fps / 60.0)), 1)
	var worst := 0.0
	var sum := 0.0
	var n := 0
	for i in range(k, at.size() - k):
		var off: float = ((at[i - k] + at[i + k]) * 0.5 - at[i]).length() * 100.0
		worst = maxf(worst, off)
		sum += off * off
		n += 1
	return [worst, sqrt(sum / maxi(n, 1))]
