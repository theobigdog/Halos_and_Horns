# The host's movement checks must leave honest players alone (Dec 25: going up too fast, through a wall). A real player's body
# runs, jumps, leaps, dashes, flies and rolls about as props, all over every built-in map, in and out of its buildings, and what
# it did is reported to five hosts at once: over a good line, one that hands reports over in bunches, a bad one that loses and
# delays them, one that says nothing at all for 0.7 to 2.5 s now and then (what was said meanwhile is lost), and one that hangs as
# long and then hands everything over at once. What a player does (a dash) comes for certain, but as late as the line makes it, so
# also after the places it led to. Anything any of them refuses is a false alarm.
#   godot --headless --fixed-fps 60 -s res://tests/test_honest_moves.gd              (MAPS=undercroft,day_care SECS=60 SEED=2: those, longer, otherwise)
extends SceneTree

const NetGame = preload("res://scripts/net_game.gd")
const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Unstick = preload("res://scripts/unstick.gd")
const Rides = preload("res://scripts/rides.gd")

var main: Node
var failures := 0
var hosts: Array = []
var clock := 1000.0
var any_copy := true     # (the props' own rules: test_honest_things.gd)
# what the watched player does, handed to the hosts tick by tick (_tell)
const LINES := ["a good", "a bunching", "a bad", "a gappy", "a hanging"]
var held: Array = _none()          # reports on their way, for each line: [when they arrive, position, form, flying, pose, ride]
var acts: Array = _none()          # ...and what they did: [when it arrives, what]
var last := Vector3.ZERO
var far := 0.0
var ups := 0.0
var tick := 0
var fell_through := 0
var popped := 0
var blocked := 0.0                 # the bad line hands nothing over until then
var gap := [0.0, 0.0]              # the gappy line says nothing from, till...
var hangs := [0.0, 0.0]            # ...and the hanging one hands nothing over
var day := 0.0                     # the rides' clock (rides.gd), at the start: it runs as the game does here


class Host extends NetGame:
	var clock := 1000.0
	var dashes_refused := 0
	var trail: Array[String] = []      # (the good line's: where they were, and whether it saw them stand, every sixth of a second for four)
	func now() -> float:
		return clock
	# (what was about somebody said to float: it comes once in hours, and no two runs go alike)
	func _note_cheat(id: int, what: String, counts := true) -> void:
		super(id, what, counts)
		if not what.begins_with("floating"):
			return
		var rec: Dictionary = peers[id]
		var p = main.player
		var body = remotes.get(rec["eid"])
		print("  they are %s at %.3v, floor %s, wall %s, going %.2v; the host's copy is %s at %.3v" % [p.possessed_type, p.global_position, p.is_on_floor(), p.is_on_wall(), p.velocity, body.form, body.global_position])
		for i in p.get_slide_collision_count():
			var c = p.get_slide_collision(i)
			print("  touch %s, %.2v at %.3v" % [_thing(c.get_collider()), c.get_normal(), c.get_position()])
		var q := PhysicsTestMotionParameters3D.new()
		q.from = Transform3D(body.global_basis, p.global_position)
		q.motion = Vector3.DOWN * 2.5
		q.margin = 0.01
		q.recovery_as_collision = true
		q.max_collisions = 6
		for turn in 2:
			var hit := PhysicsTestMotionResult3D.new()
			PhysicsServer3D.body_test_motion(body.get_rid(), q, hit)
			print("  down%s: %.3v" % [" without the loose in them" if turn == 1 else "", hit.get_travel()])
			for i in hit.get_collision_count():
				print("    %s, %.2v, %.3f deep" % [_thing(hit.get_collider(i)), hit.get_collision_normal(i), hit.get_collision_depth(i)])
			q.exclude_bodies = _loose_in(body, q.from)
		for l: String in trail:
			print("  before: " + l)
	static func _thing(o: Object) -> String:
		return "nothing" if o == null else "%s %s %s" % [o.get_class(), o.get("name"), o.get_meta("prop_type", "")]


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


# SECS=20 before the command, or -- --secs=20 after it.
static func _said(what: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % what.to_lower()):
			return a.get_slice("=", 1)
	return OS.get_environment(what)


static func _none() -> Array:
	return LINES.map(func(_l: String) -> Array: return [])


func _initialize() -> void:
	seed(int(_said("SEED")) if _said("SEED") != "" else 20261225)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	for i in 5:
		await physics_frame
	day = Time.get_unix_time_from_system() - clock
	Rides.preview_time = day + clock
	var maps := Array(DirAccess.get_files_at("res://maps")).filter(func(f): return f.ends_with(".json")).map(func(f): return f.get_basename())
	var each := maps.duplicate()
	maps = Array(_said("MAPS").split(",")) if _said("MAPS") != "" else maps.filter(func(m: String) -> bool: return each.find(m) % 2 == _half())
	var secs := float(_said("SECS")) if _said("SECS") != "" else 40.0
	for m: String in maps:
		main.load_map(MapData.load_file("res://maps/%s.json" % m))
		# (a Leap on one map and none on the next, Fly and none: how high they may be goes by it)
		var other := (each.find(m) / 2 + int(_said("SEED"))) % 2 == 1
		await _about(m, "angel", secs, ["dash", "cherub"] if other else ["dash", "leap"])
		await _about(m, "demon", secs, ["possess", "teleport"] if not other else ["possess", "fly"])
	print("%d failed" % failures)
	quit(1 if failures > 0 else 0)


# Every other map, and the rest in test_honest_moves_b.gd: together they take too long for one suite.
func _half() -> int:
	return 0


func _about(m: String, role: String, secs: float, skills: Array) -> void:
	await _round(role)
	var p = main.player
	_watch(role, skills)
	var spots := []
	for q in main.props:
		if is_instance_valid(q):
			spots.append(q.global_position)
	spots += low_spots(0.3).slice(0, 12)      # (a grave, a ditch: honest places under the land)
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
			# (In their own body, which is what `_room` found room for. Until Dec 28 the last disguise came along, a tent now and then
			# to where a person just fits, and stood in the wall from the start: no game puts anybody so.)
			if p.possessed_type != "":
				p._leave_possessed()
				p.possessed_type = ""
				p._apply_form()
			p.teleport_to(to)
			_moved_by_host(to)
			held = _none()
			last = to
			if role == "demon" and randf() < 0.75:
				p.force_possess(forms.pick_random())
		if i % 40 == 0:
			dir = Vector2.from_angle(randf() * TAU) if randf() < 0.6 else dir
			p.pivot.rotation.y = randf() * TAU if randf() < 0.3 else p.pivot.rotation.y
		p.test_input = {"dir": dir, "run": i % 600 < 450, "jump": i % 45 < 3, "fly": "fly" in skills and i % 900 > 780 and p.hatred > 30.0, "sneak": i % 700 > 560}
		if role == "angel" and (i % 200 == 199 or randf() < 0.02):
			_dash()
		if "leap" in skills and not p.is_on_floor() and randf() < 0.004:
			p.use_skill(1)   # (a Cloud Stomp: straight down)
		await _tell()
	p.test_input = {}
	_verdict("%s, %s with %s" % [m, role, skills[1]])


# Where one can stand this much lower than the land about it, in no order.
func low_spots(deep: float) -> Array:
	var out := []
	var half: float = main.MAP_HALF
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var x := -half
	while x < half:
		var z := -half
		while z < half:
			var land: float = main.terrain_height(Vector2(x, z))
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, land + 0.2, z), Vector3(x, land - 2.0, z), 1))
			if not hit.is_empty() and hit["position"].y < land - deep and main.EDGE.within(x, z, 0.5) and hit["normal"].y > 0.7:
				out.append(hit["position"])
			z += 0.5
		x += 0.5
	out.shuffle()
	return out


# Room for somebody standing there?
func _room(at: Vector3) -> bool:
	var h: float = Bodies.height_for(main.player.role)
	if not main.player._fits(Bodies.make_shape(main.player.role), h, true, at):
		return false   # (nor in a keg: it would be thrown out of it)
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


# A host for every line, who hear from the player, each over a line of its own.
func _watch(role: String, skills: Array = []) -> void:
	var p = main.player
	if skills.is_empty():
		skills = ["dash", "leap"] if role == "angel" else ["possess", "fly"]
	p.loadout[role] = skills.duplicate() if p.get("loadout") is Dictionary else skills
	held = _none()
	acts = _none()
	last = p.global_position
	far = 0.0
	ups = 0.0
	tick = 0
	blocked = 0.0
	gap = [0.0, 0.0]
	hangs = [0.0, 0.0]
	hosts = []
	for i in LINES.size():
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
		body.add_collision_exception_with(p)                   # (...who isn't there in a real match: asked what holds it up, the copy was pushed off a thin rail by them)
		hosts.append(h)


# One step of the game, and what the hosts hear of it.
func _tell() -> void:
	await physics_frame
	var p = main.player
	tick += 1
	clock += 1.0 / 60.0
	Rides.preview_time = day + clock
	var at: Vector3 = p.global_position
	if at.distance_to(last) > 2.5 and not main.portal_jump_ok(last, at):
		_moved_by_host(at)         # (moved out of something it was stuck in, or put back from outside: online the host does that)
		held = _none()
	if at.y < main.terrain_height(Vector2(at.x, at.z)) - 0.45 and hosts[0]._under_ground(at - Vector3.UP * 0.05):
		fell_through += 1     # (their own game let them slip through the land)
	if at.y - last.y > 0.7 and at.distance_to(last) < 2.5:
		popped += 1           # (...or squeezed them up through a thin roof: no pad is that fast)
	far += Vector2(at.x - last.x, at.z - last.z).length()
	ups += maxf(at.y - last.y, 0.0)
	last = at
	if tick % 2 == 1:
		var word := [at, p.possessed_type, p.flying, p.prop_pose(), p.ride_at, p.shown_yaw(), p.sneaking]
		held[0].append([clock] + word)
		held[1].append([ceilf(clock * 10.0) / 10.0] + word)
		if randf() < 0.004:
			blocked = clock + randf_range(0.15, 0.5)
		if randf() > 0.08:
			held[2].append([maxf(clock + randf() * 0.03, blocked)] + word)
		if clock > float(gap[1]) + 2.0 and randf() < 0.01:      # (about every five seconds)
			gap = [clock, clock + randf_range(0.7, 2.5)]
		if clock >= float(gap[1]):
			held[3].append([clock] + word)
		if clock > float(hangs[1]) + 2.0 and randf() < 0.01:
			hangs = [clock, clock + randf_range(0.7, 2.5)]
		held[4].append([maxf(clock, hangs[1])] + word)
	if tick % 10 == 0:
		var good: Host = hosts[0]
		var rec: Dictionary = good.peers[7]
		good.trail.append("%.2v going %.1v, floor %s, stands %s, %.1f s in the air" % [at, p.velocity, p.is_on_floor(), good._stands(rec, at), rec["air_time"]])
		if good.trail.size() > 24:
			good.trail.pop_front()
	for n in LINES.size():
		var h = hosts[n]
		h.clock = clock
		while not held[n].is_empty() and float(held[n][0][0]) <= clock:
			var w: Array = held[n].pop_front()
			h.c_state(w[1], w[6], w[2], w[3], w[7], w[4], -1.0, w[5])
		while not acts[n].is_empty() and float(acts[n][0][0]) <= clock:
			(acts[n].pop_front()[1] as Callable).call(h)


# Something they did, on its way to every host: `what` gets the host. (It is sent again till it is there: after a hole it comes when
# the line next tries, which may well be after the first places.)
func _act(what: Callable) -> void:
	for n in LINES.size():
		var late: float = [0.0, ceilf(clock * 10.0) / 10.0 - clock, maxf(randf() * 0.1, blocked - clock), maxf(float(gap[1]) - clock, 0.0) + randf() * (0.4 if clock < float(gap[1]) else 0.02),
				maxf(float(hangs[1]) - clock, 0.0)][n]
		if not acts[n].is_empty():
			late = maxf(late, float(acts[n][-1][0]) - clock)   # (in order)
		acts[n].append([clock + late, what])


func _dash() -> bool:
	var p = main.player
	if not p.use_skill(0):
		return false
	var from: Vector3 = p.global_position + Vector3.UP * 1.3
	_act(func(h: Node) -> void:
		if h._skill_allowed(7, "dash", from):
			h.grant_dash(7)
		else:
			h.dashes_refused += 1)
	return true


func _verdict(what: String) -> void:
	for n in LINES.size():
		var h = hosts[n]
		if fell_through > 0:   # (then the host is right to get them out: it is no strike)
			h.cheat_log = h.cheat_log.filter(func(l: String) -> bool: return not "under the ground" in l)
		if popped > 0:
			h.cheat_log = h.cheat_log.filter(func(l: String) -> bool: return not "going through a wall" in l)
		check(h.cheat_log.is_empty(), "%s, %s line: %.0f m run, %.0f m up, %d refused%s %s" % [what, LINES[n], far, ups, h.cheat_log.size(), "" if h.dashes_refused == 0 else ", %d dashes too early" % h.dashes_refused, h.cheat_log.slice(0, 6)])
		h._clear_remotes()
		h.free()
	hosts = []
	if fell_through > 0:
		print("(%s: in the ground, or under it, for %d ticks)" % [what, fell_through])
	if popped > 0:
		print("(%s: squeezed up through something %d times)" % [what, popped])
	fell_through = 0
	popped = 0


func _moved_by_host(to: Vector3) -> void:
	for h in hosts:
		h.clock = clock
		h._place(h.peers[7], to)
		h._landed(h.peers[7])
