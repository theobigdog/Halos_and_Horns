# Doors and pressure plates treat a real prop, a practice bot who looks like one and a player who does the same (Dec 24): else
# working a door, or shoving things onto a plate, would find demons. (The gate you push open: test_push_gate.gd.)
#   godot --headless --fixed-fps 60 -s res://tests/test_fair_doors.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const DoorLeaf = preload("res://scripts/door_leaf.gd")
const Power = preload("res://scripts/power_links.gd")
const PropLib = preload("res://scripts/prop_library.gd")

var main: Node
var player: Node
var failures := 0
var passes := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if cond:
		passes += 1
	else:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(20261224)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func real(type_name: String, at: Vector3, turn := 0.0) -> Node3D:
	main._spawn_prop(type_name, at, Vector3(0.0, turn, 0.0))
	return main.props[-1]


func bot(type_name: String, at: Vector3, turn := 0.0) -> Node3D:
	main._spawn_bot(type_name, at)
	var b: Node3D = main.demon_targets().back()
	b.quiet = true
	b.rotation.y = turn
	b._fidget_timer = 1000.0
	return b


func body_at(at: Vector3) -> void:
	player.unpossess()
	player.test_input = {}
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.global_position = at + Vector3.UP * 0.02


func hide_as(type_name: String, at: Vector3, turn := 0.0) -> void:
	body_at(at)
	player.force_possess(type_name)
	player.visual_root.rotation.y = turn
	player.global_position = at + Vector3.UP * 0.02
	await frames(40)


# (one that has gone over lies on its side: its origin is the middle of its foot; a player's is right under the middle of it)
func middle_of(it: Node3D, type: String) -> Vector3:
	return it.global_position if it == player else it.global_transform * Vector3(0, PropLib.height(type) * 0.5, 0)


# The furthest two of them ever were apart, if one may be `late` steps behind the other.
func apart(a: Array, b: Array, late := 0) -> float:
	var worst := 0.0
	for i in a.size():
		var best := INF
		for j in range(maxi(i - late, 0), mini(i + late, b.size() - 1) + 1):
			best = minf(best, absf(float(a[i]) - float(b[j])))
		worst = maxf(worst, best)
	return worst


func count(link: int) -> int:
	return int(Power.links[link]["count"])


# (the game's clock for plates is the PC's, and a test runs faster than that)
func rearm() -> void:
	for id in Power.links:
		for tr in Power.links[id]["triggers"]:
			tr._steps.clear()
			tr.set_meta("used_at", -100.0)
	Power._form_at = -100.0


func _run() -> void:
	await frames(3)
	var X := [-20.0, 0.0, 20.0]   # (three of everything, far enough apart)
	var pieces := [{"type": "demon_spawn", "pos": [0, 0.1, 30]}, {"type": "angel_spawn", "pos": [0, 0.1, -30]}]
	for i in 3:
		pieces.append({"type": "model", "model": "dungeon/wall_door", "pos": [X[i], 0, 0]})
		pieces.append({"type": "building", "kind": "power_plate_modern", "pos": [X[i], 0, 12], "power": i + 1})
		pieces.append({"type": "effect", "kind": "sparkles", "pos": [X[i], 1, 16], "power": i + 1})
	pieces.append({"type": "building", "kind": "power_plate_medieval", "pos": [-10, 0, 12], "power": 9})
	pieces.append({"type": "effect", "kind": "sparkles", "pos": [-10, 1, 16], "power": 9})
	pieces.append({"type": "prop", "prop": "crate", "pos": [-10, 0.05, 12]})   # (one the map has lying on a plate)
	main.load_map(MapData.clean({"name": "Doors", "size": 45, "ceiling": 30, "random_props": 0, "pieces": pieces}))
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main._start_hunting()
	main.time_left = 100000.0   # (the hunt mustn't end half way through)
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	await frames(60)
	var doors := X.map(func(x: float) -> Node: return DoorLeaf.find(self, Vector3(x, 0, 0)))
	check(not doors.has(null), "three doors, three plates")
	check(count(9) == 0, "a prop the map has standing on a plate sets nothing off as the round starts")

	# ---- a door, and something standing in its swing: it stops there, pushes it aside, and goes on
	var leaf: Array = doors[0].leaves[0]
	var mid: Vector3 = Transform3D(Basis(Vector3.UP, float(leaf[1]) * 0.6), (leaf[0] as Node3D).position) * (leaf[2] as Vector3)
	for shut_on in [false, true]:
		for type: String in ["crate", "barrel", "books", "restaurant/fridge_A" if not shut_on else "pumpkin", "dungeon/stool"]:   # (a fridge fills the doorway)
			var half := PropLib.dims(type) * 0.5
			var off := Vector3(mid.x, 0, signf(mid.z) * maxf(absf(mid.z), Vector2(half.x, half.z).length() + 0.45))   # (clear of the wall)
			if shut_on:   # (in the doorway, as it shuts)
				off = Vector3(0, 0, signf(mid.z) * 0.15)
			for d in doors:
				d.set_open(shut_on, true)
			await frames(3)
			var them := [real(type, Vector3(X[0], 0, 0) + off, 0.3), bot(type, Vector3(X[1], 0, 0) + off, 0.3), player]
			await hide_as(type, Vector3(X[2], 0, 0) + off, 0.3)
			for d in doors:
				d.set_open(not shut_on)
			var ways := [[], [], []]
			for step in 240:
				await physics_frame
				for i in 3:
					ways[i].append(doors[i]._t)
			# (Where the door is till its first push, to the step; and where it and they end up, in the doorway too: Dec 25.)
			var last := them.map(func(it: Node3D) -> Vector3: return middle_of(it, type) - Vector3(X[them.find(it)], 0, 0))
			var went := last.map(func(v: Vector3) -> float: return Vector2(v.x - off.x, v.z - off.z).length())
			var said := "a %s in the way of a door that %s: it stops at %d%%, pushes it aside and comes to %s" % [type, "shuts" if shut_on else "opens", roundi(float(ways[0][20]) * 100.0), doors.map(func(d) -> String: return "%d%%" % roundi(d._t * 100.0))]
			check(apart(ways[0], ways[1], 2) < 0.03 and apart(ways[0].slice(0, 16), ways[2].slice(0, 16), 2) < 0.03 and went.min() > 0.1
					and absf(doors[0]._t - doors[2]._t) < 0.05, "%s: a real one, a bot and a player (moved %s)" % [said, went.map(func(m: float) -> float: return snappedf(m, 0.01))])
			if true:
				check(Vector2(last[0].x - last[2].x, last[0].z - last[2].z).length() < 0.3 and Vector2(last[0].x - last[1].x, last[0].z - last[1].z).length() < 0.05, "...and they end up in the same place (%s)" % [last.map(func(v: Vector3) -> Vector3: return v.snapped(Vector3.ONE * 0.01))])
			for it in [them[0], them[1]]:
				it.free()
			body_at(Vector3(X[2], 0, -8))
			await frames(3)
	for d in doors:
		d.set_open(false, true)
	# ---- shutting on something anywhere in the doorway, however it stands: a real one and a player end the same, door and all
	# (they used to end apart, and that told them apart: Dec 25)
	var differ := []
	var most := 0.0
	var tried := 0
	for type: String in ["barrel", "crate", "dungeon/barrel_small", "lamp", "furniture/chair_A", "books"]:
		for spot: Array in [[0.0, 0.15, 0.3], [0.2, 0.05, 1.1], [-0.25, 0.2, 0.0], [0.1, -0.1, 0.8], [-0.1, 0.3, 2.0]]:
			var off := Vector3(spot[0], 0, signf(mid.z) * float(spot[1]))
			for i in [0, 2]:
				doors[i].set_open(true, true)
			await frames(3)
			var it := real(type, Vector3(X[0], 0, 0) + off, spot[2])
			await hide_as(type, Vector3(X[2], 0, 0) + off, spot[2])
			# (held by the frame itself from the start: no fair test)
			if player.possessed_type == type and player.global_position.distance_to(Vector3(X[2], player.global_position.y, 0) + off) < 0.03:
				tried += 1
				for i in [0, 2]:
					doors[i].set_open(false)
				await frames(240)
				var a := middle_of(it, type) - Vector3(X[0], 0, 0)
				var b := middle_of(player, type) - Vector3(X[2], 0, 0)
				var gap := Vector2(a.x - b.x, a.z - b.z).length()
				var far := gap > 0.12 or absf(doors[0]._t - doors[2]._t) > 0.05
				most = maxf(most, gap)
				if far:
					differ.append("%s %s: %.2f m apart, door %d%% / %d%%" % [type, spot, gap, roundi(doors[0]._t * 100.0), roundi(doors[2]._t * 100.0)])
			it.free()
			body_at(Vector3(X[2], 0, -8))
			await frames(3)
	for s in differ:
		print("      ", s)
	check(tried >= 15 and differ.is_empty(), "a door shut on something in its doorway: real one and player end alike in all %d (%.2f m apart at most)" % [tried, most])
	for d in doors:
		d.set_open(false, true)
	await _nobody_there(doors, X, mid)
	# somebody in their own body: it waits, and pushes nobody
	body_at(Vector3(X[2] + mid.x, 0, mid.z))
	await frames(5)
	doors[2].set_open(true)
	await frames(200)
	check(doors[2]._t < 0.95 and Vector2(player.global_position.x - X[2] - mid.x, player.global_position.z - mid.z).length() < 0.05, "it waits for somebody in their own body, and moves nobody (%d%%)" % roundi(doors[2]._t * 100.0))
	body_at(Vector3(X[2], 0, -8))
	await frames(80)
	check(is_equal_approx(doors[2]._t, 1.0), "...then goes on")
	doors[2].set_open(false, true)
	# a prop that is fixed in place: a door stops at it, as at a demon who looks like it
	var stuck_at := []
	for i in 2:
		var type := PropLib.with_fixed("crate", true)
		var it: Node3D = real(type, Vector3(X[i] + mid.x, 0, 1.0), 0.0) if i == 0 else bot(type, Vector3(X[i] + mid.x, 0, 1.0), 0.0)
		doors[i].set_open(true)
		await frames(200)
		stuck_at.append(doors[i]._t)
		check(absf(it.global_position.z - 1.0) < 0.001, "a crate fixed in place isn't pushed")
		it.free()
		doors[i].set_open(false, true)
	check(stuck_at[0] < 0.95 and is_equal_approx(stuck_at[0], stuck_at[1]), "...and stops the door, a real one and a bot alike %s" % [stuck_at])

	# ---- shoved onto a plate, over it, or not quite to it
	for type: String in ["crate", "barrel", "books", "restaurant/oven", "ball_beach" if PropLib.TYPES.has("ball_beach") else "pumpkin"]:
		if not PropLib.TYPES.has(type):
			continue
		for speed: float in [1.0, 4.0, 6.0, 9.0]:
			rearm()
			var was := [count(1), count(2), count(3)]
			var them := [real(type, Vector3(X[0], 0, 13.6), 0.0), bot(type, Vector3(X[1], 0, 13.6), 0.0), player]
			await hide_as(type, Vector3(X[2], 0, 13.6), 0.0)
			rearm()
			for it in them:
				main.bump(it, Vector3(0, 0, -speed) * PropLib.shove_mass(type), null)
			await frames(200)
			var n := [count(1) - was[0], count(2) - was[1], count(3) - was[2]]
			check(n[0] == n[1] and n[0] == n[2] and n[0] <= 1, "a %s shoved at a plate at %.0f m/s: %s, the same for a real one, a bot and a player %s" % [type, speed, "sets it off" if n[0] > 0 else "doesn't reach it", n])
			for it in [them[0], them[1]]:
				it.free()
			body_at(Vector3(X[2], 0, -8))
			await frames(3)

	# ---- taking over a prop that lies on a plate moves nothing; stepping onto one does
	rearm()
	var crate: Node3D = main.props.filter(func(p) -> bool: return is_instance_valid(p) and absf(p.global_position.x + 10.0) < 0.5)[0]
	body_at(Vector3(-10, 0, 14))
	await frames(10)
	var at := crate.global_position
	crate.remove_from_group("prop")
	crate.queue_free()
	player.force_possess("crate")
	player.global_position = at
	await frames(30)
	check(count(9) == 0, "a demon taking over a crate that lies on a plate sets nothing off")
	body_at(Vector3(-10, 0, 14))
	await frames(20)
	rearm()
	player.global_position = Vector3(-10, 0.1, 12)
	await frames(20)
	check(count(9) == 1, "...and walking onto it does, as ever")
	var plate: Node3D = Power.links[9]["triggers"][0]
	check(plate._t > 0.9, "a plate is down under somebody")
	player.global_position = Vector3(-10, 0.1, 15)
	await frames(6)
	check(plate._t > 0.9, "...still down a moment after (a prop there is gone just before the demon who took it over is seen)")
	await frames(60)
	check(plate._t < 0.05, "...then up again")

	await _walled()
	print("ALL PASSED (%d)" % passes if failures == 0 else "%d FAILED, %d passed" % [failures, passes])
	quit(1 if failures > 0 else 0)


# An invisible demon in its way (Dec 26: it stopped at them, so a door that stuck in thin air said where they were). It goes as it does with nobody
# there, whoever looks: 0: nobody; 1: an angel's copy of them, or one a fellow demon has; 2: we ourselves. It doesn't move us, and we aren't shut in.
func _nobody_there(doors: Array, X: Array, mid: Vector3) -> void:
	for type: String in ["barrel", "crate", ""]:
		for shuts: bool in [true, false]:
			for side: String in ["an angel's", "a fellow demon's"]:
				var off := Vector3(0, 0, signf(mid.z) * 0.15) if shuts else Vector3(mid.x, 0, signf(mid.z) * maxf(absf(mid.z), 1.0))
				for d in doors:
					d.set_open(shuts, true)
				var other: Node3D = load("res://scripts/remote_player.gd").new()
				other.eid = 77
				main.add_child(other)
				other.apply_state(Vector3(X[1], 0, 0) + off, 0.0, type, "demon")
				if type == "":
					body_at(Vector3(X[2], 0, 0) + off)
				else:
					await hide_as(type, Vector3(X[2], 0, 0) + off)
				await frames(5)
				if side == "an angel's":
					other.vanish(60.0)
				else:
					other.set("unseen_for", 60.0)
				player.vanish_time = 60.0
				var at: Vector3 = player.global_position
				for d in doors:
					d.set_open(not shuts)
				var ways := [[], [], []]
				for step in 90:
					await physics_frame
					for i in 3:
						ways[i].append(doors[i]._t)
				var what := "%s, invisible, in a door that %s" % [type if type != "" else "in their own body", "shuts" if shuts else "opens"]
				check(apart(ways[0], ways[1]) < 0.001 and is_equal_approx(doors[1]._t, 0.0 if shuts else 1.0), "%s: it goes as with nobody there on %s screen (%d%%)" % [what, side, roundi(doors[1]._t * 100.0)])
				if side == "an angel's":
					check(apart(ways[0], ways[2]) < 0.001 and player.global_position.distance_to(at) < 0.03, "...and on their own, without moving them (%.2f m)" % player.global_position.distance_to(at))
					# (visible again, the leaf still in them: they walk out of it, to either side; and then it is a door again)
					player.vanish_time = 0.0
					player.test_input = {"dir": Vector2(0, signf(mid.z) if not shuts else (-1.0 if type == "crate" else 1.0))}
					await frames(70)
					check(player.global_position.distance_to(at) > 1.0 and not player.get("_leaves"), "...they aren't shut in, and walk out of it (%.1f m)" % player.global_position.distance_to(at))
					player.test_input = {}
				other.queue_free()
				player.vanish_time = 0.0
				body_at(Vector3(X[2], 0, -8))
				await frames(3)
	# once out, it stops them again
	doors[2].set_open(false, true)
	body_at(Vector3(X[2], 0, 1.2))
	player.test_input = {"dir": Vector2(0, -1)}
	await frames(90)
	check(player.global_position.z > 0.1, "...and nobody walks through a shut door after that (at %.2f)" % player.global_position.z)
	player.test_input = {}
	for d in doors:
		d.set_open(false, true)


# A gate against bare rock can't open to anything: it isn't offered (The Undercroft's way in had two, Dec 24). One that hangs free is.
func _walled() -> void:
	main._show_menu("")
	main.load_map(MapData.clean({"name": "Rock", "size": 45, "ceiling": 30, "random_props": 0, "pieces": [
			{"type": "demon_spawn", "pos": [0, 0.1, 30]}, {"type": "angel_spawn", "pos": [0, 0.1, -30]},
			{"type": "model", "model": "dungeon/wall_door_double", "pos": [0, 0, 0]}, {"type": "block", "pos": [0, 2, 1.6], "size": [6, 4, 3]},
			{"type": "model", "model": "dungeon/wall_door_double", "pos": [12, 0, 0]}, {"type": "block", "pos": [12, 2, 4.0], "size": [6, 4, 3]}]}))
	await frames(5)
	check(DoorLeaf.find(self, Vector3.ZERO) != null and DoorLeaf.pick(self, Vector3(0, 1.2, -1.2)) == null, "a gate with its leaves in the rock is not offered")
	check(DoorLeaf.pick(self, Vector3(12, 1.2, -1.2)) == DoorLeaf.find(self, Vector3(12, 0, 0)), "...one with room to open into is")
