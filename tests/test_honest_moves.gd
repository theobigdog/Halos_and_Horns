# The host's movement checks must leave honest players alone (Dec 25: going up too fast, through a wall). A real player's body
# runs, jumps, leaps, dashes, flies and rolls about as props, all over every built-in map, in and out of its buildings, and what
# it did is reported to three hosts at once: over a good line, one that hands reports over in bunches, and a bad one that loses
# and delays them. Anything any of them refuses is a false alarm.
#   godot --headless --fixed-fps 60 -s res://tests/test_honest_moves.gd              (MAPS=undercroft,day_care SECS=60 SEED=2: those, longer, otherwise)
extends SceneTree

const NetGame = preload("res://scripts/net_game.gd")
const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Unstick = preload("res://scripts/unstick.gd")

var main: Node
var failures := 0
var hosts: Array = []
var clock := 1000.0
var any_copy := true     # (the props' own rules: test_honest_things.gd)
# what the watched player does, handed to the hosts tick by tick (_tell)
var held: Array = [[], [], []]     # reports on their way: [when they arrive, position, form, flying]
var last := Vector3.ZERO
var far := 0.0
var ups := 0.0
var tick := 0
var blocked := 0.0                 # the bad line hands nothing over until then


class Host extends NetGame:
	var clock := 1000.0
	var seen_id := 7
	func now() -> float:
		return clock


# (every host asks "who is this from": always 7. Nothing is really sent.)
class Wire extends MultiplayerAPIExtension:
	func _rpc(_peer: int, _object: Object, _method: StringName, _args: Array) -> Error:
		return OK
	func _get_remote_sender_id() -> int:
		return 7
	func _get_unique_id() -> int:
		return 1


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 20261225)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	for i in 5:
		await physics_frame
	var maps := Array(DirAccess.get_files_at("res://maps")).filter(func(f): return f.ends_with(".json")).map(func(f): return f.get_basename())
	if OS.get_environment("MAPS") != "":
		maps = Array(OS.get_environment("MAPS").split(","))
	var secs := float(OS.get_environment("SECS")) if OS.get_environment("SECS") != "" else 40.0
	for m: String in maps:
		main.load_map(MapData.load_file("res://maps/%s.json" % m))
		for role: String in ["angel", "demon"]:
			await _about(m, role, secs)
	print("%d failed" % failures)
	quit(1 if failures > 0 else 0)


func _about(m: String, role: String, secs: float) -> void:
	await _round(role)
	var p = main.player
	_watch(role)
	var spots := []
	for q in main.props:
		if is_instance_valid(q):
			spots.append(q.global_position)
	# (all there is to be, down to the smallest: what a map has decides nothing here)
	var forms: Array = PropLib.TYPES.keys().filter(func(t): return not PropLib.is_small(t))
	var dir := Vector2(0, -1)
	var ticks := int(secs * 60.0)
	for i in ticks:
		if i % 480 == 0 and not spots.is_empty():
			# (Only where there is room to stand, as every spot the host ever puts anybody. Until Dec 26 one was now and then dropped
			# half into a wall, a ceiling or a roof, its own physics squeezed it out on the far side, and the host said, quite
			# rightly, that it had gone through a wall: "honest angels blocked", 2 runs in 6.)
			var to: Vector3 = main.spawn_point(role, 0)
			for k in 20:
				var by: Vector3 = spots.pick_random() + Vector3(randf_range(-1, 1), 0.3, randf_range(-1, 1))
				if main.EDGE.within(by.x, by.z, 1.0) and _room(by):
					to = by
					break
			p.teleport_to(to)
			_moved_by_host(to)
			held = [[], [], []]
			last = to
			if role == "demon":
				if randf() < 0.75:
					p.force_possess(forms.pick_random())
				elif p.possessed_type != "":
					p.unpossess()
		if i % 40 == 0:
			dir = Vector2.from_angle(randf() * TAU) if randf() < 0.6 else dir
			p.pivot.rotation.y = randf() * TAU if randf() < 0.3 else p.pivot.rotation.y
		p.test_input = {"dir": dir, "run": i % 600 < 450, "jump": i % 45 < 3, "fly": role == "demon" and i % 900 > 780 and p.hatred > 30.0, "sneak": i % 700 > 560}
		if role == "angel" and i % 200 == 199:
			if p.use_skill(0):
				for h in hosts:
					h.grant_dash(7)
		await _tell()
	p.test_input = {}
	_verdict("%s, %s" % [m, role])


# Room for somebody standing there?
func _room(at: Vector3) -> bool:
	var h: float = Bodies.height_for(main.player.role)
	return Unstick.fits(main.get_world_3d().direct_space_state, Bodies.make_shape(main.player.role), Transform3D(Basis(), Vector3.UP * h * 0.5), at, [main.player.get_rid()])


# A round of practice, the hunt on, with nobody to end it.
func _round(role: String) -> void:
	main.role = role
	main.start_practice()
	for i in 5:
		await physics_frame
	main.role = role
	main.start_round()
	await physics_frame
	if main.state == main.State.HIDING:   # (an angel's hunt is on already)
		main.time_left = 0.0
	for i in 5:
		await physics_frame
	main.time_left = 100000.0
	main.player.frozen = false


# Three hosts who hear from the player, each over a line of its own.
func _watch(role: String) -> void:
	var p = main.player
	var skills: Array = ["dash", "leap"] if role == "angel" else ["possess", "fly"]
	p.loadout[role] = skills.duplicate() if p.get("loadout") is Dictionary else skills
	held = [[], [], []]
	last = p.global_position
	far = 0.0
	ups = 0.0
	tick = 0
	blocked = 0.0
	hosts = []
	for i in 3:
		var h := Host.new()
		h.main = main
		h.is_host = true
		h.phase = "hunting"
		h.any_copy = any_copy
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
		rec["loadout"][role] = skills.duplicate()
		h._reset_round_mirrors(rec)
		h.peers = {7: rec}
		h._place(rec, p.global_position)
		var body: Node3D = h._get_or_make_remote(rec["eid"])   # (the host's copy of them, which it asks whether anything holds it up)
		body.snap = true
		body.collision_layer = 0                               # (three of them stand where the real one is)
		hosts.append(h)


# One step of the game, and what the hosts hear of it.
func _tell() -> void:
	await physics_frame
	var p = main.player
	tick += 1
	clock += 1.0 / 60.0
	var at: Vector3 = p.global_position
	if at.distance_to(last) > 2.5 and not main.portal_jump_ok(last, at):
		_moved_by_host(at)         # (moved out of something it was stuck in, or put back from outside: online the host does that)
		held = [[], [], []]
	far += Vector2(at.x - last.x, at.z - last.z).length()
	ups += maxf(at.y - last.y, 0.0)
	last = at
	if tick % 2 == 1:
		var word := [at, p.possessed_type, p.flying, p.prop_pose()]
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
			h.c_state(w[1], 0.0, w[2], w[3], false, w[4])


func _verdict(what: String) -> void:
	for n in 3:
		var h = hosts[n]
		check(h.cheat_log.is_empty(), "%s, %s line: %.0f m run, %.0f m up, %d refused %s" % [what, ["a good", "a bunching", "a bad"][n], far, ups, h.cheat_log.size(), h.cheat_log.slice(0, 6)])
		h._clear_remotes()
		h.free()
	hosts = []


func _moved_by_host(to: Vector3) -> void:
	for h in hosts:
		h.clock = clock
		h._place(h.peers[7], to)
		h._landed(h.peers[7])
