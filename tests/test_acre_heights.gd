# Up and down on Restless Acre (Jan 1 2027): every stair, bridge, ladder, chute and passage of acre_heights.gd walked by the real player, both ways,
# upright and crouched, as an angel, as a demon and as the large props that stand about there. Three hosts hear of every walk over a good, a bunching
# and a bad line (test_movers_player.gd) and refuse none of it; they do refuse who goes under the land where nothing is dug. Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_acre_heights.gd        (ONLY=tower,bridge,roof,ladder,chute,cata,niches,ground: those parts; ROLE=demon, AS=crate: only as that; SEED=3)
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Rides = preload("res://scripts/rides.gd")
const NetGame = preload("res://scripts/net_game.gd")
const S = preload("res://scripts/acre_heights_shapes.gd")
const DT := 1.0 / 60.0

var main: Node
var player
var failures := 0
var clock := 1767300000.0
var tower: Transform3D
var who := ""


class Host extends NetGame:
	var clock := 1000.0
	func now() -> float:
		return clock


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
	seed(20270101 + int(OS.get_environment("SEED")))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func step(n := 1) -> void:
	for i in n:
		clock += DT
		Rides.preview_time = clock
		await physics_frame
		_tell()


func _run() -> void:
	Rides.preview_time = clock
	await step(5)
	main.load_map(MapData.load_file("res://maps/restless_acre.json"))
	for p: Dictionary in main.map_data["pieces"]:
		if p.get("kind", "") == "acre_bell_tower":
			tower = Transform3D(Basis(Vector3.UP, deg_to_rad(MapData.vec(p["rot"]).y)), MapData.vec(p["pos"]))
	var only := OS.get_environment("ONLY").split(",", false)
	var parts := {"tower": _tower, "bridge": _bridge, "roof": _roof, "ladder": _ladder, "chute": _chute, "cata": _cata, "niches": _niches, "ground": _ground}
	for role: String in (["angel", "demon"] if OS.get_environment("ROLE") == "" else [OS.get_environment("ROLE")]):
		await _round(role)
		for part: String in parts:
			if only.is_empty() or part in only:
				await (parts[part] as Callable).call(role)
	Rides.preview_time = -1.0
	print("test_acre_heights: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


func _round(role: String) -> void:
	main.role = role
	main.start_practice()
	await step(5)
	main.role = role
	main.start_round()
	await step(6)
	main.time_left = 100000.0
	player = main.player
	player.frozen = false
	for p in main.props:   # (the loose things are in the way of a walk by chance, not by the map)
		if is_instance_valid(p):
			p.global_position += Vector3(0, -400, 0)


# As `kind` ("" our own body), our feet at `at`.
func be(kind: String, at: Vector3) -> void:
	_dismiss()
	player.test_input = {}
	if player.possessed_type != kind:
		if player.possessed_type != "":
			player.unpossess()
		player.velocity = Vector3.ZERO
		player.global_position = Vector3(0, 30, 24)
		if kind != "":
			player.force_possess(kind)
	player.velocity = Vector3.ZERO
	player.teleport_to(at)
	player.global_position = at


# Walks from place to place as somebody does who looks where they are going. Gives back "" when they got there, else where they stuck.
func walk(to: Array, more := {}, near := 0.3, secs := 7.0) -> String:
	for t: Vector3 in to:
		var left := int(secs * 60.0)
		while true:
			var w: Vector3 = t - player.global_position
			if Vector2(w.x, w.z).length() < near and absf(w.y) < 0.6:
				break
			left -= 1
			if left < 0:
				return "stuck at %s on the way to %s, against %s" % [player.global_position.snapped(Vector3.ONE * 0.01), t.snapped(Vector3.ONE * 0.01), _against()]
			player.stunned = 0.0
			player.feared = 0.0
			player.burning = 0.0
			player.frozen = false
			var l: Vector3 = player.move_basis().inverse() * Vector3(w.x, 0.0, w.z)
			var d := {"dir": Vector2(l.x, l.z).normalized()}
			d.merge(more)
			player.test_input = d
			await step()
	player.test_input = {"dir": Vector2.ZERO, "sneak": more.get("sneak", false)}
	return "ok"


# What holds us up: [which body and which of its solids, where, its normal]. (In the tower's own axes when it is the tower.)
func _against() -> String:
	var out := []
	for i in player.get_slide_collision_count():
		var c: KinematicCollision3D = player.get_slide_collision(i)
		var o: Node = c.get_collider()
		var at := c.get_position()
		if o != null and o.get_parent() != null and "Tower" in str(o.get_parent().name):
			at = tower.affine_inverse() * at
		out.append("%s/%s %d at %s n %s" % [o.get_parent().name if o else "?", o.name if o else "?", c.get_collider_shape_index(), at.snapped(Vector3.ONE * 0.01), c.get_normal().snapped(Vector3.ONE * 0.01)])
	return "%s, lying %s" % [out, player.prop_pose().basis.get_euler().snapped(Vector3.ONE * 0.1)]


# One way there and back again, heard by the hosts. `bodies`: [what we are, crouched?].
func both_ways(what: String, role: String, way: Array, bodies: Array, near := 0.3) -> void:
	# (WOBBLE=0.12: each place is missed by up to that much, by SEED: what catches only whoever comes along a little differently)
	var wobble := float(OS.get_environment("WOBBLE"))
	if wobble > 0.0:
		var dice := RandomNumberGenerator.new()
		dice.seed = 77 + int(OS.get_environment("SEED"))
		way = way.map(func(p: Vector3) -> Vector3: return p + Vector3(dice.randf_range(-wobble, wobble), 0, dice.randf_range(-wobble, wobble)))
	for b: Array in bodies:
		if OS.get_environment("AS") != "" and b[0] != OS.get_environment("AS"):
			continue
		if b[0] != "" and role == "angel":
			continue
		who = "%s%s" % [b[0] if b[0] != "" else role, ", crouched" if b[1] else ""]
		be(b[0], way[0])
		await step(30)
		watch(role)
		var more := {"sneak": true} if b[1] else {}
		var back := way.duplicate()
		back.reverse()
		var said: String = await walk(way.slice(1), more, near)
		check(said == "ok", "%s, %s %s" % [who, what, said])
		if said == "ok":
			said = await walk(back.slice(1), more, near)
			check(said == "ok", "   ...and back %s" % said)
		await verdict(what)


# ---------------------------------------------------------------- the tower

func _tower(role: String) -> void:
	var way := [tower * Vector3(S.T_DOOR["x"], 0.1, 4.2), tower * Vector3(S.T_DOOR["x"], 0.1, 2.6), tower * S.t_corner(0)]
	for f in 6:
		way.append(tower * S.t_corner(f + 1))
	way.append(tower * Vector3(0, S.T_FLOOR, -1.4))
	way.append(tower * Vector3(-1.4, S.T_FLOOR, -1.4))
	way.append(tower * Vector3(-1.4, S.T_FLOOR, 1.4))
	await both_ways("up the bell tower's stair", role, way, [["", false], ["", true], ["crate", false], ["barrel", false], ["halloween/skull", false], ["halloween/lantern_standing", false]])
	# the same along the wall (a post that stood there held whatever has flat sides)
	var close := [tower * S.t_corner(0)]
	for f in 6:
		var c := S.t_corner(f + 1)
		close.append(tower * (c * Vector3(1.6 / 1.4, 1, 1.6 / 1.4)))
	await both_ways("up the stair, close by the wall", role, close, [["", false], ["halloween/skull", false], ["halloween/lantern_standing", false]])


# ---------------------------------------------------------------- over to the crypt's roof, and down again

const OWN := [["", false], ["", true]]
const LOOSE := [["crate", false], ["barrel", false], ["halloween/skull", false], ["halloween/lantern_standing", false]]
const DECK := 6.6


# The topmost solid over a place.
func top_of(x: float, z: float) -> Vector3:
	var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 12, z), Vector3(x, -1, z), 1))
	return hit["position"] if not hit.is_empty() else Vector3(x, 0, z)


func _bridge(role: String) -> void:
	var way := [tower * Vector3(0, S.T_FLOOR, -1.4), Vector3(7.2, DECK, -19.9)]
	for x: float in [8.6, 10.5, 12.3, 13.9]:
		way.append(Vector3(x, 5.95 + S.b_y(x - 10.475), -19.9))
	await both_ways("over the rope-bridge", role, way + [Vector3(14.9, DECK, -20.2)], OWN + LOOSE)


func _roof(role: String) -> void:
	await both_ways("from the deck over the crypt's roof", role, [Vector3(14.9, DECK, -20.4), Vector3(16.4, DECK, -20.4), top_of(18.0, -20.4), top_of(19.3, -20.4)], OWN + LOOSE)


func _ladder(role: String) -> void:
	# (the ladder is climbed from behind and its back shuts the terrace: a plank walk leads past it)
	await both_ways("up the crypt's steps, along the terrace, past the ladder and up it", role, [Vector3(18.0, 0.1, -12.6), Vector3(18.0, 2.65, -18.8), Vector3(14.65, 2.65, -18.8), Vector3(14.6, 2.65, -20.4), Vector3(13.72, 2.8, -21.1), Vector3(13.72, 2.8, -22.5), Vector3(14.7, 2.65, -23.2), Vector3(14.75, DECK, -20.9)], [["", false]])


func _chute(role: String) -> void:
	for b: Array in OWN + LOOSE:
		if b[0] != "" and role == "angel":
			continue
		who = "%s%s" % [b[0] if b[0] != "" else role, ", crouched" if b[1] else ""]
		be(b[0], Vector3(15.1, DECK, -19.9))
		await step(30)
		watch(role)
		var from := clock
		var said: String = await walk([Vector3(15.1, 0.0, -12.9)], {"sneak": true} if b[1] else {}, 0.5)
		check(said == "ok", "%s, down the coffin chute in %.1f s %s" % [who, clock - from, said])
		await verdict("down the coffin chute")
		# nobody goes up it
		var high := 0.0
		for i in 240:
			player.stunned = 0.0
			var l: Vector3 = player.move_basis().inverse() * Vector3(signf(15.1 - player.global_position.x) * minf(absf(15.1 - player.global_position.x), 1.0), 0, -1)
			player.test_input = {"dir": Vector2(l.x, l.z).normalized(), "jump": i % 40 < 4}
			await step()
			high = maxf(high, player.global_position.y)
		check(high < 3.2, "   ...and not up it: %.1f m at most" % high)


# ---------------------------------------------------------------- under the great oak

const DEEP := -2.6
const LINE := 2.15      # the passage's middle (z)


func _cata(role: String) -> void:
	var way := [Vector3(-14.6, 0.05, LINE), Vector3(-13.1, 0.05, LINE), Vector3(-9.0, DEEP, LINE), Vector3(-3.6, DEEP, LINE), Vector3(0.0, DEEP, LINE + 0.5), Vector3(3.6, DEEP, LINE), Vector3(9.0, DEEP, LINE), Vector3(13.1, 0.05, LINE), Vector3(14.6, 0.05, LINE)]
	await both_ways("down through the catacomb and up the other stair", role, way, OWN + LOOSE)


func _niches(role: String) -> void:
	for at: Vector3 in [Vector3(-4.7, DEEP, LINE + 1.2), Vector3(7.2, DEEP, LINE - 1.2), Vector3(1.6, DEEP, LINE + 2.8), Vector3(-1.6, DEEP, LINE - 2.8)]:
		await both_ways("into the niche at %.1f, %.1f" % [at.x, at.z], role, [Vector3(at.x, DEEP, LINE + (0.9 if at.z > LINE and absf(at.x) < 3.0 else 0.0)), at], ([["", true]] if role == "angel" else [["", true], ["crate", false], ["barrel", false], ["halloween/skull", false]]))
	await both_ways("round the root", role, [Vector3(-2.4, DEEP, LINE), Vector3(-1.2, DEEP, LINE - 1.6), Vector3(1.2, DEEP, LINE - 1.6), Vector3(2.4, DEEP, LINE)], OWN + LOOSE)


# The land over it still holds everybody; the host lets nobody under it but into the rooms that were dug.
func _ground(role: String) -> void:
	await both_ways("over the land above it", role, [Vector3(-7.3, 0.05, LINE), Vector3(-3.0, 0.05, LINE + 0.6), Vector3(3.0, 0.05, LINE + 0.6), Vector3(7.3, 0.05, LINE)], OWN + LOOSE)
	var lowest := INF
	for i in 44:
		for j in 11:
			var x := -8.9 + i * 17.8 / 43.0
			var z := LINE - 3.6 + j * 0.72
			lowest = minf(lowest, top_of(x, z).y)
	check(lowest > -0.1, "the land over it has no gap (lowest %.2f)" % lowest)
	be("", Vector3(0, 0.1, 12))
	watch(role)
	var h = hosts[0]
	var wrong := []
	for e: Array in [[Vector3(-6, DEEP, LINE), false], [Vector3(0, DEEP, LINE + 0.6), false], [Vector3(2.4, DEEP, LINE - 2.0), false], [Vector3(4.7, DEEP, LINE + 1.3), false], [Vector3(-11.0, -1.3, LINE), false], [Vector3(-12.6, -0.15, LINE), false], [Vector3(3.3, -2.0, LINE + 1.7), false],
			[Vector3(-6, DEEP, LINE + 1.4), true], [Vector3(6, -1.5, LINE - 2.5), true], [Vector3(0, DEEP, LINE + 4.5), true], [Vector3(-14.5, -1.5, LINE), true], [Vector3(-12.3, -2.0, LINE), true], [Vector3(0, -3.4, LINE), true], [Vector3(11.0, -1.5, LINE + 1.3), true], [Vector3(20, -1.5, 9), true], [Vector3(-11.76, -0.9, 3.9), true]]:
		if h._under_ground(e[0]) != e[1] or main.lost_at(e[0]) != (e[1] and (e[0] as Vector3).y < -2.0):
			wrong.append([e[0], h._under_ground(e[0]), main.lost_at(e[0])])
	check(wrong.is_empty(), "under the land only in the rooms: %s" % [wrong])
	_dismiss()


# ---------------------------------------------------------------- the hosts (test_movers_player.gd)

var hosts: Array = []
var held := [[], [], []]
var tick := 0
var blocked := 0.0


func watch(role: String) -> void:
	_dismiss()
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
	player.test_input = {"dir": Vector2.ZERO, "sneak": player.sneaking}
	await step(40)   # (the bad line's last word comes up to half a second late)
	var said := []
	for h in hosts:
		said += h.cheat_log.slice(0, 3)
		if (h.peers[7]["valid_pos"] as Vector3).distance_to(player.global_position) > 1.5:
			said.append("the host has them %.1f m off" % (h.peers[7]["valid_pos"] as Vector3).distance_to(player.global_position))
	check(said.is_empty() and hosts.size() == 3, "   the hosts refuse nothing: %s %s" % [what, said if not said.is_empty() else ""])
	_dismiss()
