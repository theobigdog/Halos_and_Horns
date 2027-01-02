# Nothing is left standing on its end (Dec 26: benches and bicycles did, once knocked over). Every loose thing in the game, shoved
# along each of its ways, and dropped on each of its ends; real ones, practice bots and a player who is one, all alike.
#   godot --headless --fixed-fps 60 -s res://tests/test_on_end.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Settle = preload("res://scripts/prop_settle.gd")
const DROP := 0.25
const FEW := ["bench", "city/bench", "sport_bicycle", "sport_court_bench", "halloween/bench", "med_handcart", "hay", "weapon_spear", "furniture/chair_A", "dungeon/bottle_A_green"]

var main: Node
var player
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
	seed(26)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func start(pieces: Array) -> void:
	main._show_menu("")
	main.load_map(MapData.clean({"name": "Ends", "size": 60, "ceiling": 30, "random_props": 0, "pieces": [
			{"type": "demon_spawn", "pos": [0, 0.1, 58]}, {"type": "angel_spawn", "pos": [0, 0.1, -58]}] + pieces}))
	main.role = "demon"
	main.start_practice()
	main._start_hunting()
	main.time_left = 100000.0
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	await frames(3)


func _run() -> void:
	await frames(3)
	await start([])
	var types: Array = PropLib.type_names().filter(func(t: String) -> bool: return not PropLib.is_fixed(t) and not PropLib.TYPES[t].get("round", false))
	# ---- shoved along its width and along its depth, hard enough to tip anything
	var spots := []
	for x in range(-9, 10):
		for z in range(-8, 9):
			spots.append(Vector3(x * 6.0, 0, z * 6.0))
	var jobs := []
	for t: String in types:
		jobs.append([t, 0])
		jobs.append([t, 2])
	var left := []
	var over := 0
	var at := 0
	while at < jobs.size():
		var now := []
		for s: Vector3 in spots:
			if at < jobs.size():
				main._spawn_prop(jobs[at][0], s, Vector3(0, 0.3, 0))
				now.append([main.props[-1], jobs[at]])
				at += 1
		await frames(2)
		for n: Array in now:
			main.bump(n[0], (n[0].global_basis[n[1][1]] as Vector3) * 8.0 * PropLib.shove_mass(n[1][0]), null)
		await frames(300)
		for n: Array in now:
			if Settle.on_end(n[1][0], n[0].global_basis):
				left.append("%s, pushed along its %s" % [n[1][0], "width" if n[1][1] == 0 else "depth"])
			over += int(n[0].global_basis.y.normalized().y < 0.7)
			n[0].free()
		main.props.clear()
	for s: String in left.slice(0, 40):
		print("      ", s)
	check(jobs.size() > 900 and left.is_empty(), "%d kinds of thing shoved both ways: %d go over, %d end up standing on an end" % [types.size(), over, left.size()])
	check(over > jobs.size() / 4, "...and things still go over")

	# ---- a real one, a practice bot and a player who is one, shoved the same way: they end up lying alike
	for t: String in FEW:
		for way: int in [0, 2]:
			var them := []
			var turn := 0.4
			main._spawn_prop(t, Vector3(-20, 0, 0), Vector3(0, turn, 0))
			them.append(main.props[-1])
			main._spawn_bot(t, Vector3(0, 0, 0))
			them.append(main.demon_targets().back())
			them[1].quiet = true
			them[1].rotation.y = turn
			them[1]._fidget_timer = 1000.0
			player.unpossess()
			player.rotation = Vector3.ZERO
			player.global_position = Vector3(20, 0.02, 0)
			player.force_possess(t)
			player.visual_root.rotation.y = turn
			player.global_position = Vector3(20, 0.02, 0)
			them.append(player)
			await frames(30)
			var push: Vector3 = Basis(Vector3.UP, turn)[way] * 6.0 * PropLib.shove_mass(t)
			for it: Node3D in them:
				main.bump(it, push, null)
			await frames(240)
			var how := them.map(func(it: Node3D) -> Basis: return it.global_basis.orthonormalized() if it != player else (Basis(Vector3.UP, player.shown_yaw()) * player._tumble).orthonormalized())
			var tall := how.map(func(b: Basis) -> float: return snappedf(PropLib.half_tall(t, PropLib.lying(b) if Settle.rolls(t) else b) * 2.0, 0.01))   # (something round has rolled: its look only, its box lies flat)
			check(not how.any(func(b: Basis) -> bool: return Settle.on_end(t, b)) and absf(tall[0] - tall[1]) < 0.03 and absf(tall[0] - tall[2]) < 0.03,
					"a %s shoved along its %s ends up %s m high, real, bot and player (it is %.2f by %.2f by %.2f)" % [t, "width" if way == 0 else "depth", tall, PropLib.dims(t).x, PropLib.dims(t).y, PropLib.dims(t).z])
			them[0].free()
			them[1].free()
			player.unpossess()
			await frames(3)
	# one that stands on its end some other way: a shove brings it down
	for t: String in ["bench", "sport_bicycle", "weapon_spear"]:
		main._spawn_prop(t, Vector3.ZERO, Vector3(0, 0, PI * 0.5))
		var it: Node3D = main.props[-1]
		it.global_position.y = PropLib.origin_height(t, it.global_basis)
		await frames(3)
		check(Settle.on_end(t, it.global_basis), "(a %s stood on its end)" % t)
		main.bump(it, Vector3(0.3, 0, 1).normalized() * 3.0 * PropLib.shove_mass(t), null)
		await frames(200)
		check(not Settle.on_end(t, it.global_basis) and absf(it.global_position.y - PropLib.origin_height(t, it.global_basis.orthonormalized())) < 0.03, "...a shove brings it down (%.2f m high now)" % (PropLib.half_tall(t, it.global_basis) * 2.0))
		it.free()

	# ---- set down on an end as the round starts, a little off the floor
	main.settle_share = 40.0   # (it has 600 of them to work out at once)
	var all := []
	for t: String in types:
		if PropLib.TYPES[t]["shape"] != "box" or PropLib.hangs(t):
			continue
		for rot: Vector3 in [Vector3(0, 0, 90), Vector3(0, 0, -90), Vector3(90, 0, 0), Vector3(-90, 0, 0)]:
			var b := Basis.from_euler(rot * PI / 180.0)
			if Settle.on_end(t, b):
				all.append([t, rot, PropLib.origin_height(t, b) + DROP])
	var up := {}
	var lost := []     # (not there when the round starts, and not on its end then)
	var turned := []
	var tried := 0
	var askew := []
	at = 0
	while at < all.size():
		var pieces := []
		var them := []
		for x in range(-13, 14):
			for z in range(-12, 13):
				if at < all.size():
					var j: Array = all[at]
					pieces.append({"type": "prop", "prop": j[0], "pos": [x * 4.2, j[2], z * 4.2], "rot": [j[1].x, 0, j[1].z]})
					them.append(j)
					at += 1
		await start(pieces)
		var which := them.map(func(j: Array) -> Node3D: return null)   # (each by where it stands: the map may keep them in another order)
		for it in main.props:
			for i in pieces.size():
				if which[i] == null and str(it.get_meta("prop_type")) == them[i][0] and absf(it.global_position.x - pieces[i]["pos"][0]) < 2.0 and absf(it.global_position.z - pieces[i]["pos"][2]) < 2.0:
					which[i] = it
					break
		for i in them.size():
			if which[i] == null:
				lost.append(them[i][0])
			elif not Settle.on_end(them[i][0], which[i].global_basis):
				turned.append(them[i][0])
			else:
				tried += 1
		for wait in 6000:
			await frames(2)
			if main._settling == null and main._settle_next.is_empty() and wait > 170:
				break
		check(main._settling == null, "(all %d of them worked out)" % them.size())
		await frames(330)
		for i in them.size():
			if which[i] != null and is_instance_valid(which[i]) and Settle.on_end(them[i][0], which[i].global_basis):
				# (askew: a stool on the edge of its seat and two feet. That is how it lies, and by its box it is higher than wide)
				if Settle._slender(them[i][0], which[i].global_basis)[4].y < Settle.UPRIGHT:
					askew.append(them[i][0])
					continue
				up[them[i][0]] = up.get(them[i][0], []) + [[str(them[i][1]), Settle._slender(them[i][0], which[i].global_basis)[0]]]
	for t: String in up:
		for e: Array in up[t]:
			print("      ", t, " ", PropLib.dims(t), " stays up on ", e[0], ", %.1f times as high as wide" % e[1])
	print("  not there as the round starts: ", lost, "\n  not on an end then: ", turned, "\n  lie askew on their own shape: ", askew)
	check(tried > 800 and up.is_empty(), "%d of %d things dropped on an end: %d kinds stay up %s" % [tried, all.size(), up.size(), up.keys()])
	for t: String in ["bench", "city/bench", "halloween/bench", "sport_court_bench", "sport_bicycle"]:
		check(not up.has(t), "...a %s falls the rest of the way" % t)
	print("ALL PASSED (%d)" % passes if failures == 0 else "%d FAILED, %d passed" % [failures, passes])
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)
