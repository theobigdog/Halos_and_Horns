# Doors and pressure plates treat a real prop, a practice bot who looks like one and a player who does the same (Dec 24): else
# working a door, or shoving things onto a plate, would find demons. (The gate you push open: test_push_gate.gd.)
#   godot --headless --fixed-fps 60 -s res://tests/test_fair_doors.gd        (-- --only=decoys: only the plates with a decoy)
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


# Our own player, that way across the map, whichever way they face.
func go(way: float) -> void:
	var d: Vector3 = player.move_basis().inverse() * Vector3(0, 0, way)
	player.test_input = {"dir": Vector2(d.x, d.z).normalized()}


func solid(d) -> bool:
	return d.leaves.all(func(l: Array) -> bool: return (l[0] as CollisionObject3D).collision_layer != 0)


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
	pieces.append({"type": "prop", "prop": "lamp", "pos": [30, 0.05, -20]})   # (one that will lean on a door)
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
	if "--only=decoys" in OS.get_cmdline_user_args():
		await _decoys_on_plates()
		print("%d passed, %d failed" % [passes, failures])
		quit(1 if failures > 0 else 0)
		return

	# ---- a door, and something standing in its swing: it goes through it and moves nothing, whether that is a real prop, a practice
	# bot or a player (Dec 26: it used to stop there and push it aside, and a real barrel and a demon could end up apart)
	var leaf: Array = doors[0].leaves[0]
	var mid: Vector3 = Transform3D(Basis(Vector3.UP, float(leaf[1]) * 0.6), (leaf[0] as Node3D).position) * (leaf[2] as Vector3)
	for shut_on in [false, true]:
		for type: String in ["crate", "barrel", "books", "dungeon/stool"] + ([] if shut_on else ["restaurant/fridge_A"]):
			var half := PropLib.dims(type) * 0.5
			var off := Vector3(mid.x, 0, signf(mid.z) * maxf(absf(mid.z), Vector2(half.x, half.z).length() + 0.45))   # (clear of the wall)
			if shut_on:   # (in the doorway, as it shuts)
				off = Vector3(0, 0, signf(mid.z) * 0.1)
			for d in doors:
				d.set_open(shut_on, true)
			await frames(3)
			var them := [real(type, Vector3(X[0], 0, 0) + off, 0.3), bot(type, Vector3(X[1], 0, 0) + off, 0.3), player]
			await hide_as(type, Vector3(X[2], 0, 0) + off, 0.3)
			var from := them.map(func(it: Node3D) -> Vector3: return middle_of(it, type))
			for d in doors:
				d.set_open(not shut_on)
			check(doors.all(func(d) -> bool: return not solid(d)), "a door that %s has no hit box from the first moment" % ["shuts" if shut_on else "opens"])
			var ways := [[], [], []]
			var ever := false
			for step in 90:
				await physics_frame
				for i in 3:
					ways[i].append(doors[i]._t)
					ever = ever or solid(doors[i])
			var went := []
			for i in 3:
				went.append(snappedf(middle_of(them[i], type).distance_to(from[i]), 0.001))
			check(apart(ways[0], ways[1]) < 0.001 and apart(ways[0], ways[2]) < 0.001 and went.max() < 0.01 and doors.all(func(d) -> bool: return not d.is_moving()),
					"a %s in the way of a door that %s: it goes through it at the same speed and moves nothing: a real one, a bot, a player (%s)" % [type, "shuts" if shut_on else "opens", went])
			check(not ever, "...and is not solid with a %s in it: %s" % [type, doors.map(func(d) -> bool: return solid(d))])
			if shut_on:   # out of it: solid, all three
				for i in 3:
					them[i].global_position += Vector3(0, 0, 3.0)
				await frames(10)
				check(doors.all(func(d) -> bool: return solid(d)), "...and turns solid when it is out: the real one, the bot and the player alike")
			for it in [them[0], them[1]]:
				it.free()
			body_at(Vector3(X[2], 0, -8))
			await frames(3)
	for d in doors:
		d.set_open(false, true)
	await frames(8)
	# ---- shut on something anywhere in the doorway, however it stands: a real one and a player are left where they are, and the door is solid
	# or not alike, at every step on the way out of it
	var differ := []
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
				await frames(70)
				var a := middle_of(it, type) - Vector3(X[0], 0, 0)
				var b := middle_of(player, type) - Vector3(X[2], 0, 0)
				var gap := Vector2(a.x - b.x, a.z - b.z).length()
				var said := []
				for step in 12:   # (both carried out of it, a hand at a time)
					said.append([solid(doors[0]), solid(doors[2])])
					it.global_position.z += signf(mid.z) * 0.1
					player.global_position.z += signf(mid.z) * 0.1
					await frames(8)
				var odd := said.filter(func(e: Array) -> bool: return e[0] != e[1]).size()
				if gap > 0.03 or odd > 1 or said[0][0] or said[0][1] or not said[-1][0] or not said[-1][1]:   # (one step: right at the edge)
					differ.append("%s %s: %.2f m apart, solid %s" % [type, spot, gap, said])
			it.free()
			body_at(Vector3(X[2], 0, -8))
			await frames(3)
	for s in differ:
		print("      ", s)
	check(tried >= 15 and differ.is_empty(), "a door shut on something in its doorway: real one and player are left alike, and it is solid for both or neither, in all %d" % tried)
	for d in doors:
		d.set_open(false, true)
	await _nobody_there(doors, X)
	# ---- somebody in their own body: through at once as it opens; and never shut in, moved or squeezed through the wall
	for role: String in ["demon", "angel"]:
		player.unpossess()
		player.set_role(role)
		body_at(Vector3(X[2], 0, 1.0))
		await frames(5)
		check(solid(doors[2]), "a shut door is solid")
		doors[2].set_open(true)
		go(-1.0)
		var steps := 0
		while player.global_position.z > -0.7 and steps < 60:
			await physics_frame
			steps += 1
		check(steps < 24, "as it starts to open %s is through it at once (%d steps; it swings for 54)" % [role, steps])
		player.test_input = {}
		for spot: float in [0.0, 0.2, -0.15, 0.35]:
			doors[2].set_open(true, true)
			body_at(Vector3(X[2] + spot * 0.5, 0, spot))
			await frames(5)
			var stood: Vector3 = player.global_position
			doors[2].set_open(false)
			await frames(80)
			check(not doors[2].is_moving() and not solid(doors[2]) and player.global_position.distance_to(stood) < 0.01, "%s stands in the doorway (%.2f m) as it shuts: it shuts, isn't solid, and moves nobody" % [role, spot])
			var way := 1.0 if spot >= 0.0 else -1.0
			go(way)
			var worst := 0.0
			for i in 40:
				var was: Vector3 = player.global_position
				await physics_frame
				worst = maxf(worst, (was - player.global_position).z * way)   # (thrown back)
			player.test_input = {}
			check(solid(doors[2]) and (player.global_position.z - stood.z) * way > 1.0 and worst < 0.01, "...%s walks out of it freely, and then it is solid" % role)
			player.test_input = {}
			await frames(20)
			go(-way)
			await frames(90)
			player.test_input = {}
			var off: float = (player.global_position.z - (doors[2].leaves[0][0] as Node3D).global_position.z) * way   # (the leaf hangs a hand's width off the middle)
			check(off > 0.2 and off < 0.6, "...and holds %s back (%.2f m from it)" % [role, off])
	player.set_role("demon")
	body_at(Vector3(X[2], 0, -8))
	doors[2].set_open(false, true)
	await frames(5)
	# a prop that is fixed in place: the same
	for i in 2:
		var type := PropLib.with_fixed("crate", true)
		var it: Node3D = real(type, Vector3(X[i], 0, 0.1), 0.0) if i == 0 else bot(type, Vector3(X[i], 0, 0.1), 0.0)
		doors[i].set_open(true, true)
		doors[i].set_open(false)
		await frames(80)
		check(absf(it.global_position.z - 0.1) < 0.001 and not solid(doors[i]), "a crate fixed in the doorway, %s: it stays, and the door isn't solid" % ["a real one", "a bot"][i])
		it.free()
		await frames(10)
		check(solid(doors[i]), "...till it is gone")
	# a throw goes through a door on the move, and not through a shut one
	var ray := func() -> bool: return main._ray(Vector3(X[1], 1.2, 2), Vector3(X[1], 1.2, -2), []).is_empty()
	check(not ray.call(), "nothing flies through a shut door")
	doors[1].set_open(true)
	await physics_frame
	check(ray.call(), "...a step after it starts to open it does")
	await frames(70)
	doors[1].set_open(false)
	await frames(40)
	check(ray.call() and doors[1].is_moving(), "...and till it has finished closing")
	await frames(30)
	check(not ray.call() and DoorLeaf.just_shut(doors[1].leaves[0][0]), "...and then no more (the host still lets a throw through that was on its way)")
	# what leans on it comes down when it opens
	var broom: Node3D = main.props.filter(func(p) -> bool: return is_instance_valid(p) and p.get_meta("prop_type", "") == "lamp")[0]
	broom.global_transform = Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(X[1], 0.05, 0.75))
	broom.set_meta("leans", true)
	var leant := broom.global_transform
	await frames(30)
	check(broom.global_transform.is_equal_approx(leant), "(a lamp that leans on a shut door)")
	for wait in 300:
		if main._settling == null and main._settle_next.is_empty():
			break
		await frames(1)
	doors[1].set_open(true)
	await frames(150)
	check(broom.global_basis.y.angle_to(leant.basis.y) > 0.3, "what leans on a door is let fall as it opens (%.2f)" % broom.global_basis.y.angle_to(leant.basis.y))
	broom.global_position = Vector3(30, broom.global_position.y, -20)
	for d in doors:
		d.set_open(false, true)
	await _decoys_on_plates()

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

	await _angel_hosts()
	await _walled()
	print("ALL PASSED (%d)" % passes if failures == 0 else "%d FAILED, %d passed" % [failures, passes])
	quit(1 if failures > 0 else 0)


# A decoy, shoved onto a plate or walking over it, beside the real thing and whoever sent it out (Dec 27: it held a plate down and set nothing off).
func _decoys_on_plates() -> void:
	for type: String in ["crate", "barrel", "books"]:
		for speed: float in [1.0, 4.0, 9.0]:
			body_at(Vector3(20, 0, -8))
			var them := [real(type, Vector3(-20, 0, 13.6)), decoy(type, Vector3(0, 0, 13.6))]
			await frames(20)
			rearm()
			var was := [count(1), count(2)]
			for it in them:
				main.bump(it, Vector3(0, 0, -speed) * PropLib.shove_mass(type), null)
			await frames(150)
			var n := [count(1) - was[0], count(2) - was[1]]
			check(n[0] == n[1] and n[0] <= 1, "a %s shoved at a plate at %.0f m/s: %s, the same for a real one and a decoy %s" % [type, speed, "sets it off" if n[0] > 0 else "doesn't reach it", n])
			for it in them:
				it.free()
	for type: String in ["crate", "books", ""]:
		if type != "":
			await hide_as(type, Vector3(20, 0, 14))
		else:
			body_at(Vector3(20, 0, 14))
		var m := decoy(type, Vector3(0, 0, 14))
		await frames(20)
		rearm()
		var was := [count(3), count(2)]
		go(-1.0)
		m.walk_to(Vector3(0, 0, 6))
		await frames(70)
		player.test_input = {}
		var n := [count(3) - was[0], count(2) - was[1]]
		check(n[0] == 1 and n[1] == 1, "%s walks over a plate: whoever sent out a decoy sets it off, and the decoy too %s" % [type if type != "" else "their own body", n])
		m.free()
	body_at(Vector3(20, 0, -8))
	await frames(3)


func decoy(type: String, at: Vector3) -> Node3D:
	main._spawn_my_minion(at + Vector3.UP * 0.05, PropLib.type_names().find(type))
	var m: Node3D = player.minion
	m.rotation.y = 0.0
	m._fidget_timer = INF
	m._hop_timer = INF
	m.life = 1000.0
	return m


# An invisible demon stands in the doorway as it shuts (Dec 26). A door isn't solid while somebody is in it: with nobody to be seen there, one you
# could walk through said where they were. So it turns solid as with nobody there, whoever looks: door 0: nobody; 1: an angel's copy of them, or one
# a fellow demon has; 2: we ourselves. It doesn't move us, and we aren't shut in.
func _nobody_there(doors: Array, X: Array) -> void:
	for type: String in ["barrel", "crate", ""]:
		for side: String in ["an angel's", "a fellow demon's"]:
			for d in doors:
				d.set_open(true, true)
			var other: Node3D = load("res://scripts/remote_player.gd").new()
			other.eid = 77
			main.add_child(other)
			other.apply_state(Vector3(X[1], 0, 0.1), 0.0, type, "demon")
			if type == "":
				body_at(Vector3(X[2], 0, 0.1))
			else:
				await hide_as(type, Vector3(X[2], 0, 0.1))
			await frames(5)
			if side == "an angel's":
				other.vanish(60.0)
			else:
				other.set("unseen_for", 60.0)
			player.vanish_time = 60.0
			var at: Vector3 = player.global_position
			for d in doors:
				d.set_open(false)
			var ways := [[], [], []]
			var since := [-1, -1, -1]   # the step each turned solid in
			for step in 90:
				await physics_frame
				for i in 3:
					ways[i].append(doors[i]._t)
					if since[i] < 0 and solid(doors[i]):
						since[i] = step
			var what := "%s, invisible, in a door that shuts" % (type if type != "" else "in their own body")
			check(since[0] > 0 and since[1] == since[0] and apart(ways[0], ways[1]) < 0.001, "%s: it shuts and turns solid as with nobody there on %s screen (in step %s)" % [what, side, since.slice(0, 2)])
			if side == "an angel's":
				check(since[2] == since[0] and apart(ways[0], ways[2]) < 0.001 and player.global_position.distance_to(at) < 0.03, "...and on their own (in step %d), without moving them (%.2f m)" % [since[2], player.global_position.distance_to(at)])
				# (visible again, the leaf still in them: they walk out of it, to either side; and then it is a door for them again)
				player.vanish_time = 0.0
				var way := -1.0 if type == "crate" else 1.0
				go(way)
				await frames(70)
				check(player.global_position.distance_to(at) > 1.0 and not player.get("_leaves"), "...they aren't shut in, and walk out of it (%.1f m)" % player.global_position.distance_to(at))
				go(-way)
				await frames(120)
				check(solid(doors[2]) and player.global_position.z * way > 0.1, "...and not back in (at %.2f)" % player.global_position.z)
				player.test_input = {}
			other.queue_free()
			player.vanish_time = 0.0
			body_at(Vector3(X[2], 0, -8))
			await frames(3)
	for d in doors:
		d.set_open(false, true)
	await frames(5)


class Hosting extends RefCounted:   # (as much of net_game.gd as a copy on the host asks for)
	var main
	func is_unseen(n: Node) -> bool:
		return n.get("_vanished") == true


# An angel who hosts has the body of somebody invisible in their game, by which hits are judged; nobody else has. They are to notice nothing of it
# either (Dec 27): not with their feet, nor their camera, nor by a plate that stays down.
func _angel_hosts() -> void:
	player.unpossess()
	player.set_role("angel")
	var host := Hosting.new()
	host.main = main
	for type: String in ["barrel", ""]:
		var who := type if type != "" else "a demon in their own body"
		var other: Node3D = load("res://scripts/remote_player.gd").new()
		other.eid = 78
		other.snap = true
		other.net = host
		main.add_child(other)
		var walked := func() -> float:
			body_at(Vector3(10, 0, -16))
			await frames(5)
			go(1.0)
			await frames(60)
			player.test_input = {}
			return player.global_position.z
		other.apply_state(Vector3(10, 0, -14), 0.0, type, "demon")
		await frames(5)
		var stopped: float = await walked.call()
		other.vanish(60.0)
		player._pinned_by[other] = true   # (they were on their way past them just then: clear of them, that is over, and nothing else)
		var gone: float = await walked.call()
		gone = minf(gone, await walked.call())
		check(stopped < -14.2 and gone > -13.0, "%s, invisible, stands in the way of an angel who hosts: who walks right through (to %.1f; seen, they stop at %.1f)" % [who, gone, stopped])
		# right behind us, where our camera is if we look at ourselves
		player.toggle_view()
		body_at(Vector3(10, 0, -16))
		await frames(60)
		var back: Vector3 = player.spring.global_basis.z
		var clear: float = player.spring.spring_length
		var there: Vector3 = player.spring.global_position + Vector3(back.x, 0, back.z).normalized() * 1.6 + Vector3.DOWN * 0.5   # (in mid-jump: it looks over their heads)
		other.show_again()
		other.apply_state(there, 0.0, type, "demon")
		await frames(60)
		var near: float = player.spring.spring_length
		other.vanish(60.0)
		await frames(90)
		check(near < clear - 0.5 and absf(player.spring.spring_length - clear) < 0.05, "...and their camera looks through them (%.2f m back; %.2f with nobody there, %.2f with somebody to be seen)" % [player.spring.spring_length, clear, near])
		player.toggle_view()
		# on a plate
		var plate: Node3D = Power.links[3]["triggers"][0]
		other.show_again()
		other.apply_state(plate.global_position, 0.0, type, "demon")
		await frames(40)
		var down: float = plate._t
		other.vanish(60.0)
		await frames(60)
		var up: float = plate._t
		other.show_again()
		await frames(40)
		check(down > 0.9 and up < 0.05 and plate._t > 0.9, "...nor does a plate stay down under them (%.2f; seen %.2f, and seen again %.2f)" % [up, down, plate._t])
		other.free()
		await frames(5)
	player.set_role("demon")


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
