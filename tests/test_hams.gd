# The hams on Well Done's meat rails hang on their hooks till somebody shoots one down or runs into it (Jan 1: they were "Fixed in place" on the
# map, so nothing moved them). They hang a hand's width over an angel's head: a jump under one, or a run with the halo through it, counts as
# running into it (hooks.gd met). Then: nobody who was under one is thrown about by it, and a demon may take one over.
#   godot --headless --fixed-fps 60 -s res://tests/test_hams.gd
extends "res://tests/test_shoves.gd"

const MAP := "res://maps/well_done.json"
const HAM := "restaurant/food_ingredient_ham"
const Bodies = preload("res://scripts/bodies.gd")


func _run() -> void:
	await frames(5)
	await _hang()
	for way: String in ["shot", "melee", "walk", "run", "jump", "fly into"]:
		await _down_by(way)
	await _demon()
	await _decoy()
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


func _round(as_who: String) -> Array:
	main.load_map(MapData.load_file(MAP))
	main.role = as_who
	main.start_practice()
	await frames(5)
	main._start_hunting()
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	await frames(3)
	return main.props.filter(func(p) -> bool: return is_instance_valid(p) and str(p.get_meta("prop_type")).begins_with(HAM) and p.global_position.y > 1.5 and p.global_position.x > 14.0)


func _low(p: Node3D) -> float:
	return drawn(p).origin.y


func _hang() -> void:
	var hams := await _round("angel")
	check(hams.size() == 6, "six hams hang in the cold room (%d)" % hams.size())
	var at := hams.map(_low)
	await frames(420)   # (past the three looks for what hangs in the air)
	check(range(hams.size()).all(func(i: int) -> bool: return absf(_low(hams[i]) - at[i]) < 0.001), "...and hang there still after 7 s: %s" % [hams.map(func(h) -> String: return "%.2f" % _low(h))])
	check(hams.all(func(h) -> bool: return not PropLib.is_fixed(str(h.get_meta("prop_type")))), "...none of them fixed in place")


# One ham brought down `way`: how far the nearest other stays, and where whoever did it ends.
func _down_by(way: String) -> void:
	var hams := await _round("angel")
	await frames(60)
	var ham: Node3D = hams.filter(func(h) -> bool: return absf(h.global_position.x - 17.0) < 0.5)[0]
	var others := hams.filter(func(h) -> bool: return h != ham)
	var was := others.map(_low)
	var mid := drawn(ham).origin
	var foot := Vector3(mid.x, 0.03, mid.z)
	player.test_input = {}
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	match way:
		"shot":
			player.global_position = foot + Vector3(0, 0, 3.0)
			await frames(20)
			main._on_blessing_hit_prop(ham, Vector3(0, 2, -30), mid)
		"melee":
			player.global_position = foot + Vector3(0, 0, 1.2)
			await frames(20)
			main.knock_prop(int(ham.get_meta("prop_index")), Vector3(0, 1, -4))
		"walk", "run":   # (right along under it)
			player.global_position = foot + Vector3(0, 0, 2.0)
			await frames(20)
			player.test_input = {"dir": Vector2(0, -1), "run": way == "run"}
			await frames(40)
		"jump":
			player.global_position = foot
			await frames(20)
			player.queue_jump()
			await frames(40)
		"fly into":   # (straight into its side)
			player.global_position = foot + Vector3(0, 1.4, 1.2)
			player.velocity = Vector3(0, 3, -5)
			player.test_input = {"dir": Vector2(0, -1), "run": true}
			await frames(40)
	player.test_input = {}
	var most := 0.0
	var last: Vector3 = player.global_position
	for i in 240:
		await physics_frame
		most = maxf(most, player.global_position.distance_to(last))
		last = player.global_position
	check(_low(ham) < 0.5, "%s: down it comes (its middle %.2f up, %.2f m from where it hung)" % [way, _low(ham), Vector2(drawn(ham).origin.x - mid.x, drawn(ham).origin.z - mid.z).length()])
	check(PropLib.at_rest(HAM, ham.global_basis.orthonormalized()) and absf(ham.global_basis.orthonormalized().x.y) < 0.3, "...and lies on its side (its bone points up by %.2f)" % ham.global_basis.orthonormalized().x.y)
	check(range(others.size()).all(func(i: int) -> bool: return absf(_low(others[i]) - was[i]) < 0.001), "...the other five hang on")
	check(most < 0.15 and player.global_position.y > -0.05 and player.global_position.y < 0.8, "...whoever did it is all right (%.2f up, %.2f m in a step at most)" % [player.global_position.y, most])


# A demon who becomes one up where it hangs comes down, and lies like a ham.
func _demon() -> void:
	var hams := await _round("demon")
	await frames(30)
	var ham: Node3D = hams[1]
	player.global_position = Vector3(ham.global_position.x, 0.05, ham.global_position.z + 2.0)
	await frames(10)
	preload("res://tests/in_its_place.gd").put(main, int(ham.get_meta("prop_index")))
	await frames(2)
	print("in its place: middle %s, bone up by %.2f" % [drawn(player).origin, drawn(player).basis.x.y])
	await frames(180)
	check(player.possessed_type.begins_with(HAM), "a demon may be one (%s)" % player.possessed_type)
	check(player.global_position.y < 0.1 and absf(drawn(player).basis.x.y) < 0.3, "...and lies on the floor as a ham does (%.2f up)" % player.global_position.y)


# Under them without touching any: whoever is low enough leaves them be.
func _decoy() -> void:
	var hams := await _round("demon")
	await frames(60)
	var was := hams.map(_low)
	player.global_position = Vector3(18.0, 0.05, hams[0].global_position.z + 2.0)
	player.rotation = Vector3.ZERO
	player.test_input = {"dir": Vector2(0, -1), "run": true}
	await frames(60)
	player.test_input = {}
	await frames(60)
	check(range(hams.size()).all(func(i: int) -> bool: return absf(_low(hams[i]) - was[i]) < 0.001), "a demon runs along under them, head 1.1 m up, and they hang on")
