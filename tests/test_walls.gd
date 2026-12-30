# Nobody gets through a wall by climbing (Ted, Dec 20, Battleground: "My brother was able to clip right through the
# corner... I couldn't do it, myself"). An angel jumping, running and dashing at a corner of the scaffolded walls, from
# both sides: its pull-up onto a ledge took a timber standing out of the wall for one and ended on the other side.
#   godot --headless --fixed-fps 60 -s res://tests/test_walls.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")

const TRIALS := 60

var main: Node
var failures := 0


func _initialize() -> void:
	seed(3)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	for i in 5:
		await physics_frame
	# a corner of two walls (they meet at about x 0, z 0) on a footing 1.9 m high, a second storey of them on top, as on his map
	main.load_map(MapData.clean({"pieces": [
			{"type": "model", "model": "dungeon/wall_scaffold", "pos": [-1.3, 1.9, 0.0], "rot": [0, -180, 0]},
			{"type": "model", "model": "dungeon/wall_scaffold", "pos": [-5.3, 1.9, 0.0], "rot": [0, -180, 0]},
			{"type": "model", "model": "dungeon/wall_corner_scaffold", "pos": [-0.56, 1.9, -0.56], "rot": [0, -90, 0]},
			{"type": "model", "model": "dungeon/wall_scaffold", "pos": [0.0, 1.9, -2.8], "rot": [0, 90, 0]},
			{"type": "model", "model": "dungeon/wall_scaffold", "pos": [0.0, 1.9, -6.8], "rot": [0, 90, 0]},
			{"type": "model", "model": "dungeon/wall", "pos": [-1.2, 4.9, -0.1]},
			{"type": "model", "model": "dungeon/wall", "pos": [-5.2, 4.9, -0.1]},
			{"type": "model", "model": "dungeon/wall", "pos": [-0.05, 4.9, -2.1], "rot": [0, 90, 0]},
			{"type": "model", "model": "dungeon/wall", "pos": [-0.05, 4.9, -6.1], "rot": [0, 90, 0]},
			{"type": "block", "pos": [-4.0, 0.95, 0.0], "size": [8.4, 1.9, 0.4], "color": "#888888"},
			{"type": "block", "pos": [0.0, 0.95, -4.0], "size": [0.4, 1.9, 8.4], "color": "#888888"},
			{"type": "block", "pos": [8.0, 0.95, 8.0], "size": [3.0, 1.9, 3.0], "color": "#888888"}]}))
	main.start_practice()
	for i in 20:
		await physics_frame
	if main.state == main.State.HIDING:   # (an angel's hunt is on already)
		main.time_left = 0.0
	for i in 20:
		await physics_frame
	var p = main.player
	p.loadout["angel"] = ["dash", "leap"]
	p.frozen = false
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var through := 0
	var climbs := 0
	var where := ""
	for trial in TRIALS:
		p._mantle_time = 0.0
		p.clear_dash()
		p.velocity = Vector3.ZERO
		p.global_position = Vector3(randf_range(-2.6, -1.0), 0.1, randf_range(-3.2, -1.0)) if trial % 2 == 0 else Vector3(randf_range(-1.5, 1.6), 0.1, randf_range(1.0, 2.4))
		var yaw := 0.0
		for k in 140:
			if k % 35 == 0:
				yaw = atan2(p.global_position.x + 0.3 + randf_range(-0.8, 0.8), p.global_position.z + 0.3 + randf_range(-0.8, 0.8))
			p.rotation.y = yaw + randf_range(-0.2, 0.2)
			p.pivot.rotation = Vector3(randf_range(-0.2, 0.8), 0, 0)
			p.sprint_stamina = 100.0
			p.test_input = {"dir": Vector2(randf_range(-0.7, 0.7), -1), "run": randf() < 0.6, "jump": randf() < 0.12, "sneak": randf() < 0.1}
			if k % 45 == 20:
				p.skill_cd.clear()
				p.use_skill(0)
			var middle: Vector3 = Vector3.UP * p._form_height * 0.5
			var was: Vector3 = p.global_position + middle
			var climbing: bool = p._mantle_time > 0.0
			await physics_frame
			if p._mantle_time > 0.0 and not climbing:
				climbs += 1
			var q := PhysicsRayQueryParameters3D.create(was, p.global_position + middle, 1, [p.get_rid()])
			q.hit_back_faces = true
			if was.distance_to(q.to) > 0.002 and not space.intersect_ray(q).is_empty():
				through += 1
				where = "%s to %s" % [was, q.to]
				break
	check(through == 0, "an angel at a corner of walls, %d goes from both sides: through it %d times %s (%d climbs)" % [TRIALS, through, where, climbs])
	check(climbs > 5, "...and they did climb")
	await _under_the_eaves(p)
	# ...and a real ledge is still climbed
	p._mantle_time = 0.0
	p.clear_dash()
	p.velocity = Vector3.ZERO
	p.global_position = Vector3(8.0, 0.1, 10.2)
	p.rotation.y = 0.0
	p.pivot.rotation = Vector3.ZERO
	for k in 120:
		p.test_input = {"dir": Vector2(0, -1), "jump": k % 40 == 10}
		await physics_frame
		if p.global_position.y > 1.85 and p.is_on_floor():
			break
	check(p.global_position.y > 1.85, "a block 1.9 m high is still climbed (%.2f m up)" % p.global_position.y)
	p.test_input = {}
	print("ALL PASSED" if failures == 0 else "%d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)


# Under a roof that hangs over, with a crack between it and its gutter right over the middle of them: the look for something over their head went up
# through the crack, and the pull-up took them through the roof (Last Call and No Refunds, Dec 30). A sill under a wall's top doesn't stop them.
func _under_the_eaves(p: Node3D) -> void:
	var c := Vector3(8.0, 0.0, -6.0)
	var parts := [_solid(c + Vector3(0, 1.95, -0.2), Vector3(5, 3.9, 0.4)), _solid(c + Vector3(0, 4.045, 0.52), Vector3(5, 0.1, 0.24))]
	var roof := _solid(Vector3.ZERO, Vector3(5, 0.12, 1.6))
	roof.rotation.x = atan(0.62)
	roof.global_position = c + Vector3(0, 4.57, -0.39)   # (its lower end 33 cm out from the wall, the gutter from 40 cm on)
	parts.append(roof)
	var went := await _grabs(p, c + Vector3(0, 2.0, 0.352), 3.5)
	check(went[0] == 0 and went[1] < c.y + 2.6, "an angel under the eaves doesn't pull themself up through the roof (%d grabs, %.1f m up)" % went)
	for b: Node in parts:
		b.free()
	parts = [_solid(c + Vector3(0, 1.95, -0.4), Vector3(5, 3.9, 0.8)), _solid(c + Vector3(0, 3.55, 0.1), Vector3(5, 0.1, 0.2))]
	went = await _grabs(p, c + Vector3(0, 1.78, 0.352))
	check(went[0] == 1 and went[1] > c.y + 3.8, "...and up onto a wall with a sill 20 cm out under its top they do (%d grabs, %.1f m up)" % went)
	for b: Node in parts:
		b.free()
	await physics_frame


func _solid(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	b.add_child(shape)
	main.add_child(b)
	b.global_position = at
	return b


# [how often they took hold, how high they came] in 0.75 s of pushing at the wall from there, going up at `up` m/s at first
func _grabs(p: Node3D, from: Vector3, up := 0.0) -> Array:
	for i in 2:
		await physics_frame
	p._mantle_time = 0.0
	p.clear_dash()
	p.global_position = from
	p.velocity = Vector3.UP * up
	p.rotation.y = 0.0
	p.pivot.rotation = Vector3.ZERO
	p.test_input = {"dir": Vector2(0, -1), "run": false, "jump": false, "sneak": false}
	var grabs := 0
	var top := -INF
	for k in 45:
		var hung: bool = p._mantle_time > 0.0
		await physics_frame
		if p._mantle_time > 0.0 and not hung:
			grabs += 1
		top = maxf(top, p.global_position.y)
	return [grabs, top]
