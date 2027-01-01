# A prop nobody can walk up to, sunk in the ground or past the map's edge, can be copied by a demon near enough, never taken over (Sara,
# Jan 1 2027). One behind a wall or under a floor one could walk on is as out of sight as ever.
#   godot --headless --fixed-fps 60 -s res://tests/test_past_reach.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")

var main: Node
var p: Node
var passed := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failures += 1
	print(("PASS  " if ok else "FAIL  ") + what)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(3)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await frames(5)
	await main.load_map(MapData.clean({"size": 20, "ceiling": 20, "random_props": 0, "pieces": [
		{"type": "prop", "prop": "barrel", "pos": [0, -1.6, 0], "locked": true},        # under the floor
		{"type": "prop", "prop": "crate", "pos": [0, 0, 22.5], "locked": true},          # past the edge
		{"type": "prop", "prop": "barrel", "pos": [8, 0, 0]},                            # an ordinary one
		{"type": "block", "pos": [-8, 1.5, 0], "size": [0.4, 3, 4], "color": "808080"},
		{"type": "prop", "prop": "crate", "pos": [-9.5, 0, 0]}]}))                       # behind a wall
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main.role = "demon"
	main.start_round()
	await frames(2)
	if main.state == main.State.HIDING:
		main.time_left = 0.0
	await frames(5)
	main.time_left = 100000.0
	p = main.player
	p.frozen = false
	p.loadout["demon"] = ["possess", "fly"]
	check(main.props.size() == 4, "the four are there (%d)" % main.props.size())
	var at := {}
	for q in main.props:
		at["sunk" if q.global_position.y < -0.5 else "past" if q.global_position.z > 20.0 else "behind" if q.global_position.x < -8.0 else "plain"] = q
		print("   %s at %.2v, past reach: %s" % [q.get_meta("prop_type"), q.global_position, main.past_reach(q)])
	check(at.size() == 4, "each where it was put: none fell away or was pushed out")
	if at.size() < 4:
		quit(1)
		return
	check(main.past_reach(at["sunk"]) and main.past_reach(at["past"]) and not main.past_reach(at["plain"]) and not main.past_reach(at["behind"]), "the sunk one and the one past the edge are out of reach, the others aren't")
	await _try("sunk", at["sunk"], Vector3(0, 0.1, 3), true, false)
	await _try("past", at["past"], Vector3(0, 0.1, 18.5), true, false)
	await _try("plain", at["plain"], Vector3(5, 0.1, 0), true, true)
	await _try("behind", at["behind"], Vector3(-5, 0.1, 0), false, false)
	# the host, told all the same
	if p.possessed_type != "":
		p._leave_possessed()
		await frames(5)
	var index: int = main.props.find(at["past"])
	p.teleport_to(Vector3(0, 0.1, 18.5))
	await frames(3)
	main._authority_possess(p, 0, index)
	await frames(3)
	check(p.possessed_type != "crate" and is_instance_valid(at["past"]) and at["past"].is_in_group("prop"), "the host doesn't let anybody take it over either")
	var net = load("res://scripts/net_game.gd").new()
	net.main = main
	root.add_child(net)
	check(net._could_copy("crate", Vector3(0, 0, 18.5), Vector3(0, 0, 18.5)), "the host takes the copy for an honest one")
	check(not net._could_copy("barrel", Vector3(0, 0, -19), Vector3(0, 0, -19)), "...but not one from across the map")
	print("%d passed, %d failed" % [passed, failures])
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


# Stand there as a demon, look at it: can it be copied, can it be possessed?
func _try(name: String, prop: Node3D, from: Vector3, copy: bool, possess: bool) -> void:
	for what in ["copy", "possess"]:
		if p.possessed_type != "":
			p._leave_possessed()
			await frames(5)
		p.teleport_to(from)
		p.hatred = 100.0
		p.skill_cd.clear()
		p.skill_lock = 0.0
		for i in 8:
			var half: float = main.PropLib.height(prop.get_meta("prop_type")) * 0.5
			_look(prop.global_position + Vector3.UP * half)
			await frames(1)
		if what == "copy":
			var took: bool = p.try_transform()
			check(took == copy and (p.possessed_type == prop.get_meta("prop_type")) == copy, "%s: %s" % [name, "it can be copied" if copy else "it can't be copied"])
		else:
			p._hover_prop = prop if p._aim_prop(p.spring.spring_length + p.POSSESS_REACH).get("collider") == prop else null
			p.use_skill(0)
			await frames(5)
			check(is_instance_valid(prop) and (not prop.is_in_group("prop") or not prop.visible) == possess, "%s: %s" % [name, "it can be possessed" if possess else "it can't be possessed"])


func _look(at: Vector3) -> void:
	var to: Vector3 = at - p.camera.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	p.pivot.rotation = Vector3(atan2(to.y, Vector2(to.x, to.z).length()), 0, 0)
	p._update_boom(1.0)
