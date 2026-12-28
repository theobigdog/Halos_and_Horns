# Disguises squeeze through gaps (Ted, Dec 14: as a ring of keys he couldn't get out of the angel school's doorway or
# its open windows; the prop "maintained exactly its same shape and orientation the entire time"). Run:
#   godot --headless -s res://tests/test_prop_fit.gd
# Drives a demon, then awkward disguises (wide and flat, long, flat), out of every ground-floor door and open window of
# the angel school, and checks they get out where the demon does; that a disguise never gets through a gap its own box
# can't (a slot thinner than the keys); that the box faces the way the prop is drawn; and that other screens lie its
# box the same way (remote_player).
extends SceneTree

const ORG := Vector3(300, 0, 300)   # (well off the practice map: the school stands on its own slab)
const PropLib = preload("res://scripts/prop_library.gd")
const SHAPES := ["dungeon/keyring", "furniture/table_low", "bench", "weapon_spear", "dungeon/plate"]

var main: Node
var failures := 0


func _initialize() -> void:
	seed(20261114)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _slab(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	main.world_root.add_child(body)
	body.global_position = at
	return body


func _run() -> void:
	await frames(5)
	main.start_practice()
	await frames(5)
	main.role = "demon"
	main.start_round()
	await frames(5)
	main.rescue_off = true   # (off the map on purpose)
	var player = main.player

	# ---- The box faces the way the prop is drawn (it used to stay square to the body) ----
	player.global_position = ORG + Vector3(-20, 0.05, -20)
	_slab(ORG + Vector3(0, -0.5, 0), Vector3(80, 1, 80))
	await frames(3)
	player.rotation.y = 0.0
	player.become_possessed("bench", player.global_position, 1.0, -1)
	await frames(3)
	var shape_yaw: float = player.shape_node.global_basis.get_euler().y
	check(absf(wrapf(shape_yaw - player.shown_yaw(), -PI * 0.5, PI * 0.5)) < 0.01,
			"a disguise's box turns with the prop as drawn (box %.2f, prop %.2f)" % [shape_yaw, player.shown_yaw()])

	# ---- A copy made right beside a prop steps aside, never into the floor (Dec 14: copies used to ignore props
	# when checking for room, and the physics pushed one let into a crate down through the floor) ----
	var sunk := 0
	for k in 6:
		var by: Vector3 = ORG + Vector3(-20 + k * 4.0, 0, -12)
		main._spawn_prop("crate", by, Vector3.ZERO)
		player.unpossess()
		await frames(2)
		player.global_position = by + Vector3(0.3, 0.05, 0)
		player.velocity = Vector3.ZERO
		await frames(10)
		player.force_possess(["bench", "barrel", "furniture/table_low"][k % 3])
		await frames(30)
		if player.possessed_type == "" or player.global_position.y < ORG.y - 0.02 or not player.is_on_floor():
			sunk += 1
	check(sunk == 0, "a copy made beside a crate stands on the floor beside it (%d of 6 sank or were refused)" % sunk)
	player.unpossess()
	await frames(2)

	# ---- The angel school, every door open ----
	var HB = load("res://scripts/hollow_buildings.gd")
	var CR = load("res://scripts/classroom.gd")
	var school: Node3D = HB.make("classroom", 0)
	main.world_root.add_child(school)
	school.global_position = ORG
	await frames(5)
	for d in load("res://scripts/door_leaf.gd").all(self):
		d.set_open(true, true)
	var ways := []   # [name, middle of the opening's foot, out, a window (jump)?]
	for d: Dictionary in CR.doors(0):
		if int(d["fl"]) == 1:
			ways.append(["door %s %.1f" % [d["side"], d["u"]], d["at"], d["out"], false])
	for w: Array in CR.open_windows(0):
		if (w[0] as Vector3).y < 2.5:
			ways.append(["window %s" % (w[0] as Vector3).snapped(Vector3.ONE * 0.1), w[0], w[1], true])
	check(ways.size() >= 8, "the school has its ground-floor doors and open windows (%d)" % ways.size())

	# the demon itself first: what it gets out of is what every disguise must get out of
	var demon_out := []
	for w: Array in ways:
		var r: Array = await _drive(player, "", w[1], w[2], w[3])
		if r[0] == "out":
			demon_out.append(w[0])
		else:
			print("      (the demon doesn't get out of the %s: %s)" % [w[0], r[1]])
	check(demon_out.size() >= ways.size() - 1, "the demon gets out of the school's doors and open windows (%d of %d)" % [demon_out.size(), ways.size()])

	var tried := 0
	var tipped_once := false
	for t: String in SHAPES:
		var stuck := []
		for w: Array in ways:
			if not w[0] in demon_out:
				continue
			var r: Array = await _drive(player, t, w[1], w[2], w[3])
			if r[0] == "no room":
				continue   # (nowhere in front of it this one fits: a long thing in a short hall)
			tried += 1
			tipped_once = tipped_once or r[2]
			if r[0] != "out":
				stuck.append("%s (%s)" % [w[0], r[1]])
		check(stuck.is_empty(), "a %s gets out of every door and open window the demon does (stuck: %s)" % [t, ", ".join(stuck)])
	check(tried >= SHAPES.size() * 6, "enough tries ran (%d)" % tried)
	check(tipped_once, "...some of them by going up on edge")

	# ---- Fair: through a slot only where its own box fits ----
	school.queue_free()
	await frames(3)
	var keys := "dungeon/keyring"
	var thin: float = PropLib.dims(keys).y   # its thinnest side (it lies flat on it)
	for gap: float in [thin - 0.05, thin + 0.15]:
		var at := ORG + Vector3(10, 0, 0)
		var walls := []
		# a wall along z at x = at.x, with a slot `gap` wide and 1.3 m tall in it
		walls.append(_slab(at + Vector3(0, 1.5, -2.0 - gap * 0.5), Vector3(0.2, 3.0, 4.0)))
		walls.append(_slab(at + Vector3(0, 1.5, 2.0 + gap * 0.5), Vector3(0.2, 3.0, 4.0)))
		walls.append(_slab(at + Vector3(0, 2.15, 0), Vector3(0.2, 1.7, gap + 0.1)))
		await frames(3)
		var r: Array = await _drive(player, keys, at - ORG, Vector3.RIGHT, false, true)
		if gap > thin:
			check(r[0] == "out" and r[2], "a ring of keys goes up on edge through a slot %.2f m wide (%s)" % [gap, r[1]])
			# (_drive also checked its box lay as its look did: what goes out to everyone in c_state)
		else:
			check(r[0] != "out", "...but never through one thinner than it is (%.2f m: %s)" % [gap, r[1]])
		for wl: Node in walls:
			wl.queue_free()
		await frames(2)
	# out in the open again: it drops back flat, box and look
	await frames(60)
	check(not player._fit_on and player.shape_node.basis.y.dot(Vector3.UP) > 0.99, "back in the open the keys' box lies flat again")
	check(player.prop_pose().basis.y.dot(Vector3.UP) > 0.97, "...and so does the look (%.2f)" % player.prop_pose().basis.y.dot(Vector3.UP))

	# ---- Over a seam (Dec 20, Ted: a disco ball rolled one way along Muffy's Town's road and not back: two road pieces
	# a mm or two apart in height, and the flat bottom of its shape caught the higher one's edge) ----
	var seam := [_slab(ORG + Vector3(30, -0.5, 30), Vector3(6, 1, 4)), _slab(ORG + Vector3(36, -0.498, 30), Vector3(6, 1, 4))]
	await frames(3)
	for t: String in ["party_disco_ball", "crate", ""]:
		for way: float in [1.0, -1.0]:
			player.unpossess()
			player.test_input = {}
			await frames(2)
			var from := ORG + Vector3(33.0 - way * 1.5, 0.05, 30)
			player.global_position = from
			player.velocity = Vector3.ZERO
			player.rotation.y = 0.0
			await frames(2)
			if t != "":
				player.force_possess(t)
			await frames(10)
			for i in 90:
				player.pivot.rotation.y = wrapf((-PI * 0.5 if way > 0.0 else PI * 0.5) - player.rotation.y, -PI, PI)
				player.test_input = {"dir": Vector2(0, -1)}
				await frames(1)
			player.test_input = {}
			var got: float = (player.global_position.x - from.x) * way
			check(got > 2.5, "%s goes %s over a 2 mm seam between two floors (%.2f m)" % [t if t != "" else "the demon", "up" if way > 0.0 else "down", got])
	for s: Node in seam:
		s.queue_free()
	await frames(2)

	# ---- Off a roof and into nowhere (Dec 20, Ted: as a hatchet his sister "fell through the little roof piece" on
	# Battleground: the archery range's hall roof stopped square at its eight-sided tower, leaving a wedge either side
	# under the jetty). Driven up its roof toward the tower as she was, a hatchet stays on the roof. ----
	var range_at := ORG + Vector3(-30, 0, 30)
	var archery: StaticBody3D = load("res://scripts/models.gd").make_structure("medieval/building_archeryrange_blue")
	main.world_root.add_child(archery)
	archery.global_position = range_at
	archery.rotation.y = deg_to_rad(-77.0)   # (as Battleground has it)
	await frames(3)
	for drop: Array in [[Vector3(-1.40, 4.31, -0.70), 0.4]]:   # (the spot and way it fell in before)
		player.unpossess()
		player.test_input = {}
		await frames(2)
		player.global_position = range_at + (drop[0] as Vector3) + Vector3.UP * 1.2
		player.velocity = Vector3.ZERO
		player.rotation.y = 0.0
		await frames(1)
		player.force_possess("weapon_hatchet")
		await frames(40)
		var start_y: float = player.global_position.y
		var dir := Vector3(cos(float(drop[1])), 0, sin(float(drop[1])))
		var lowest := INF
		for i in 120:
			player.pivot.rotation.y = wrapf(atan2(-dir.x, -dir.z) - player.rotation.y, -PI, PI)
			player.test_input = {"dir": Vector2(0, -1)}
			await frames(1)
			lowest = minf(lowest, player.global_position.y)
		player.test_input = {}
		await frames(30)
		var q := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP * 0.05, player.global_position + Vector3.UP * 20.0)
		q.exclude = [player.get_rid()]
		var over: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(q)
		var trapped: bool = not over.is_empty() and over["collider"] == archery and player.global_position.y < start_y - 0.5
		check(not trapped, "a hatchet driven up the archery range's roof toward its tower stays out on it (y %.2f, started %.2f, lowest %.2f)" % [player.global_position.y, start_y, lowest])
	archery.queue_free()
	await frames(2)

	# ---- The chapel's ridge, the ledge under its bell and the like are as solid as they're drawn (Dec 19, Ted: as a
	# hatchet his sister "fell through the little roof piece, right under the bell... I could see the handle poking
	# out": the ridge cap and the belfry's floor and ledge were looks only) ----
	var at_roof := ORG + Vector3(-25, 0, -25)
	for e: Array in [["chapel", 0], ["chapel", 1], ["chapel", 2], ["chapel", 3], ["den", 0], ["classroom", 0], ["cloister", 0], ["barn", 0]]:
		var b: Node3D = HB.make(e[0], e[1])
		main.world_root.add_child(b)
		b.global_position = at_roof
		await frames(3)
		var tris: PackedVector3Array = (b.get_node("Mesh") as MeshInstance3D).mesh.get_faces()
		if e[0] in ["den", "classroom"]:   # (its spine, or its bell dome, is drawn by its dressing)
			for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
				if mi.name != "Mesh" and mi.mesh:
					tris.append_array((b.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_faces())
		# [what, where, look down from this height]
		var places: Array = {"chapel": [["the ridge cap", 0.0, 0.0, 20.0], ["the ridge cap by the tower", 0.1, 4.9, 11.0], ["the floor under the bell", 0.3, 5.8, 9.5],
				["the ledge over the roof", 0.3, 5.14, 9.5], ["the ledge at the front", 0.0, 6.45, 9.5], ["the ledge's side", 1.65, 5.8, 9.5],
				["the tower's roof", 0.9, 5.8, 20.0], ["the tower's eave", 1.75, 5.8, 20.0], ["the tower's ridge", 0.0, 6.2, 14.4]],
				"den": [["the iron spine", 0.05, -4.45, 9.8]], "classroom": [["the bell dome", 0.36, -0.04, 20.0]],   # (from above it: from 11.7 m the look began inside the dome and never saw it)
				"barn": [["the ridge boards", 0.1, 2.0, 20.0]], "cloister": [["the room's ridge", 0.0, -8.0, 20.0]]}[e[0]]
		var off := []
		for w: Array in places:
			var top := Vector3(w[1] + 0.004, w[3], w[2] + 0.003)
			var drawn := -INF
			for i in range(0, tris.size(), 3):
				var hit = Geometry3D.ray_intersects_triangle(top, Vector3.DOWN, tris[i], tris[i + 1], tris[i + 2])
				if hit != null:
					drawn = maxf(drawn, (hit as Vector3).y)
			var q := PhysicsRayQueryParameters3D.create(at_roof + top, at_roof + top + Vector3.DOWN * 25.0, 1)
			var under: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(q)
			var solid: float = under["position"].y - at_roof.y if not under.is_empty() else -INF
			if absf(drawn - solid) > 0.05:
				off.append("%s: drawn at %.2f, solid at %.2f" % [w[0], drawn, solid])
		check(off.is_empty(), "%s %d: %d places on top are as solid as they're drawn (%s)" % [e[0], e[1], places.size(), "; ".join(off)])
		if e[0] == "chapel" and e[1] == 3:   # (Battleground's: the real disguise, laid down and pushed about)
			for w: Array in [["under the bell", Vector3(0.0, 9.07, 5.8), 0.0], ["on the ledge's lip", Vector3(0.0, 9.07, 5.16), 0.0], ["on the ridge cap", Vector3(0.0, 8.9, 3.0), 0.0],
					["along the ridge at the tower", Vector3(0.0, 8.9, 4.2), 1.0], ["under the bell at a pier", Vector3(0.2, 9.07, 5.8), 2.0]]:
				player.unpossess()
				player.test_input = {}
				await frames(2)
				player.global_position = at_roof + Vector3(0, 30, 0)
				player.force_possess("weapon_hatchet")
				player.rotation.y = 0.0
				player.visual_root.rotation.y = 0.0
				player.global_position = at_roof + (w[1] as Vector3) + Vector3.UP * 0.1
				player.velocity = Vector3.ZERO
				await frames(30)
				var dir: Vector3 = [Vector3.ZERO, Vector3.BACK, Vector3.RIGHT][int(w[2])]
				var least := INF
				var reach: float = 0.9   # (as far as the ledge goes: past it, it may fall)
				for i in 60:
					if dir != Vector3.ZERO:
						player.pivot.rotation.y = wrapf(atan2(-dir.x, -dir.z) - player.rotation.y, -PI, PI)
						player.test_input = {"dir": Vector2(0, -1)}
					await frames(1)
					if (player.global_position - at_roof - (w[1] as Vector3)).dot(dir) < reach:
						least = minf(least, player.global_position.y - at_roof.y)
				player.test_input = {}
				check(least > (w[1] as Vector3).y - 0.05, "a hatchet %s lies on what you see, not in it (lowest %.2f, the top is at %.2f)" % [w[0], least, (w[1] as Vector3).y])
		if e[0] in ["chapel", "classroom", "barn"] and e[1] == 0:   # ...and nothing jams against it: up one side, down the other
			for t: String in ["weapon_hatchet", "crate", ""]:
				player.unpossess()
				player.test_input = {}
				player.global_position = at_roof + Vector3(0, 30, 0)
				if t != "":
					player.force_possess(t)
				player.rotation.y = 0.0
				player.visual_root.rotation.y = 0.0
				var side := at_roof + Vector3(0.9, 14.0, 2.0)
				var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(side, side + Vector3.DOWN * 14.0, 1))
				player.global_position = (hit["position"] as Vector3) + Vector3.UP * 0.4
				player.velocity = Vector3.ZERO
				var across := 0.0
				for i in 100:
					player.pivot.rotation.y = wrapf(PI * 0.5 - player.rotation.y, -PI, PI)
					player.test_input = {"dir": Vector2(0, -1)}
					await frames(1)
					across = maxf(across, at_roof.x + 0.9 - player.global_position.x)
				player.test_input = {}
				check(across > 1.8, "%s gets over the %s's ridge from the side (%.2f m)" % [t if t != "" else "the demon", e[0], across])
		b.queue_free()
		await frames(2)
	player.unpossess()

	# ---- Other screens lie its box the way it's drawn ----
	var tip := Basis(Vector3.RIGHT, PI * 0.5)
	var rp: Node3D = load("res://scripts/remote_player.gd").new()
	main.world_root.add_child(rp)
	rp.apply_state(ORG + Vector3(-10, 0, 0), 0.4, keys, "demon")
	rp.set_pose(Transform3D(tip, Vector3(0, 0.5, 0)))
	await frames(2)
	var cs: CollisionShape3D = rp._shape
	check(absf(cs.basis.y.dot(Vector3.UP)) < 0.01 and absf(cs.position.y - PropLib.half_tall(keys, tip)) < 0.01,
			"another screen stands the keys' box on edge when its pose does (middle %.2f m up)" % cs.position.y)
	rp.set_pose(Transform3D.IDENTITY)
	check(cs.basis.is_equal_approx(Basis()), "...and lays it flat again")
	check(PropLib.lying(Basis(Vector3.UP, 0.3) * tip).is_equal_approx(Basis(Vector3.UP, 0.3) * tip), "a pose already lying on a face is its own box's way")
	rp.queue_free()

	player.unpossess()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


# Stand `t` ("" = the demon itself) inside, in front of the opening, and push out through it, jumping at a wall now
# and then if it's a window. Returns ["out" / "stuck" / "no room", detail, went up on edge?].
func _drive(player, t: String, at: Vector3, out: Vector3, jump: bool, watch := false) -> Array:
	player.unpossess()
	player.test_input = {}
	await frames(2)
	var side := out.cross(Vector3.UP)
	var placed := false
	for dist: float in [1.1, 0.9, 1.4, 1.7, 2.0]:
		for lat: float in [0.0, 0.2, -0.2, 0.4, -0.4]:
			var start: Vector3 = ORG + at - out * dist + side * lat
			start.y = ORG.y + 0.35   # (the school floor is 0.3 up; the slot stands on the slab)
			player.global_position = start
			player.velocity = Vector3.ZERO
			player.rotation.y = 0.7   # (not lined up with anything)
			player.pivot.rotation.y = 0.0
			if t == "":
				placed = player._fits(player.shape_node.shape, player._form_height, true, start)
			elif player._fits(PropLib.make_shape(t), PropLib.height(t), true, start):   # (not on top of a chair or a desk)
				player.force_possess(t)
				placed = player.possessed_type == t and player.global_position.distance_to(start) < 0.01
			if placed:
				break
		if placed:
			break
	if not placed:
		return ["no room", "", false]
	await frames(5)
	var goal := ORG + at + out * 1.8
	var went_up := false
	var shape_matched := true
	for i in 420:
		if (player.global_position - ORG - at).dot(out) > 1.0:
			break
		var to := Vector3(goal.x - player.global_position.x, 0, goal.z - player.global_position.z)
		player.pivot.rotation.y = wrapf(atan2(-to.x, -to.z) - player.rotation.y, -PI, PI)
		var j: bool = jump and player.is_on_floor() and player.is_on_wall() and i % 20 == 0
		player.test_input = {"dir": Vector2(0, -1), "jump": j}
		await frames(1)
		if t != "" and player._fit_on:
			went_up = true
			if watch and i % 10 == 0 and player._tumble.y.angle_to(player._fit.y) < 0.05:
				# the box lies as the look does (and as other screens will lay it: PropLib.lying of the pose)
				var b: Basis = PropLib.lying(player.prop_pose().basis)
				shape_matched = shape_matched and absf(b.y.dot(player._fit.y)) > 0.95
	player.test_input = {}
	var past: float = (player.global_position - ORG - at).dot(out)
	var where := "%.2f m out, at %s" % [past, (player.global_position - ORG).snapped(Vector3.ONE * 0.01)]
	if past <= 0.5:
		for c in player.get_slide_collision_count():
			var col: KinematicCollision3D = player.get_slide_collision(c)
			where += "; against %s at %s" % [col.get_normal().snapped(Vector3.ONE * 0.01), (col.get_position() - ORG).snapped(Vector3.ONE * 0.01)]
	if watch and not shape_matched:
		return ["stuck", "the box and the look didn't match: " + where, went_up]
	return ["out" if past > 0.5 else "stuck", where, went_up]
