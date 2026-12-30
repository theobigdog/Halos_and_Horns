# A round's start, and what must not carry over into it from the one before: fuses, vortexes, splashes, stuns, the camera,
# the skill panel. Practice, and one piece by piece check of where the random props land.
#   godot --headless --fixed-fps 60 -s res://tests/test_round_ends.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const PropsAhead = preload("res://scripts/props_ahead.gd")
const Settle = preload("res://scripts/prop_settle.gd")
const Skills = preload("res://scripts/skills.gd")
const Shrine = preload("res://scripts/shrine.gd")
const Terrain = preload("res://scripts/terrain.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const Effects = preload("res://scripts/effects.gd")
const Projectile = preload("res://scripts/projectile.gd")

const PLAYGROUND := "res://maps/playground.json"

var main: Node
var player: Node
var failures := 0


func _initialize() -> void:
	seed(20261223)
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


func _run() -> void:
	await frames(5)
	player = main.player
	await _laid_out()
	await _ahead()
	main.load_map(MapData.load_file(PLAYGROUND), PLAYGROUND)
	await _over_with()
	await _panel()
	await _watching()
	await _kept()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


# ---- where a round's random props land ----
# The plain way of working it out, every piece of the map looked at for every try: what the game does quicker must come to
# the same, to the last digit, or players' games would stop agreeing.

func _ground(at: Vector2) -> float:
	var top: float = main.terrain_height(at)
	for p in main.map_data["pieces"]:
		if not p["type"] in ["ground", "sidewalk"]:
			continue
		var sz := MapData.vec(p["size"]) if p.has("size") else Vector3(2.0, 0.18, 6.0)
		var xf := Transform3D(Basis.from_euler(MapData.rot_rad(p)), MapData.vec(p["pos"]))
		var local := xf.affine_inverse() * Vector3(at.x, 0.0, at.y)
		if (xf.basis * Vector3.UP).y < 0.9:
			continue
		var margin := maxf(0.3, float(p.get("edge", 0.0)) + float(p.get("smooth", 0.0)) * 0.5)
		if GroundBlock.RunBend.bends(p):
			if not GroundBlock.RunBend.covers(p, Vector2(local.x, local.z), margin):
				continue
		elif absf(local.x) > sz.x * 0.5 - margin or absf(local.z) > sz.z * 0.5 - margin:
			continue
		if p.has("cells"):
			var cell := float(p.get("cell", 1.0))
			if not GroundBlock.cell_filled(str(p["cells"]).split("/"), floori((local.x + sz.x * 0.5) / cell), floori((local.z + sz.z * 0.5) / cell)):
				continue
		var top_pt := xf * Vector3(local.x, sz.y, local.z)
		if p["type"] == "ground" and not main._terrain_h.is_empty():
			top_pt.y += main.terrain_height(at) - main.terrain_height(Vector2(xf.origin.x, xf.origin.z))
		top = maxf(top, top_pt.y)
	return top


func _stand(at: Vector2) -> float:
	var top := _ground(at)
	var t: Dictionary = main.map_data["terrain"]
	if not main._terrain_h.is_empty() and t["biome"] == "swamp":
		top = maxf(top, Terrain.height_at(t, main._terrain_h, at.x, at.y, float(t.get("water", -INF))))
	return top


func _spot(rng: RandomNumberGenerator, used: Array, reach: float) -> Vector3:
	var extra := maxf(0.0, reach - 0.85)
	for attempt in 60:
		var edge: float = main.MAP_HALF - 1.5 - extra
		var p := Vector2(rng.randf_range(-edge, edge), rng.randf_range(-edge, edge))
		var ok: bool = (not main.EDGE.shaped() or main.EDGE.within(p.x, p.y, 1.5 + extra)) and p.distance_to(Vector2(main.ANGEL_SPAWN.x, main.ANGEL_SPAWN.z)) > 5.0 + extra \
				and p.distance_to(Vector2(main.DEMON_SPAWN.x, main.DEMON_SPAWN.z)) > 3.0 + extra
		for st in main.structures:
			if ok and p.distance_to(st[0]) < st[1] + extra:
				ok = false
		for u in used:
			if ok and p.distance_to(u[0]) < maxf(1.8, reach + u[1]):
				ok = false
		if ok:
			var y := _stand(p)
			if y > _ground(p) + 0.03 and attempt < 45:
				continue
			used.append([p, reach])
			return Vector3(p.x, y, p.y)
	return Vector3(0.0, _stand(Vector2.ZERO), 0.0)


func _laid_out() -> void:
	# ground blocks and pavements of every sort, on hills, close together
	var pieces := []
	for i in 40:
		pieces.append({"type": "ground", "ground": 0, "pos": [(i % 8) * 6.5 - 23.0, 0.1 * (i % 3), floorf(i / 8.0) * 9.0 - 18.0], "size": [5.0 + i % 3, 0.2 + 0.15 * (i % 4), 6.0],
				"rot": [70.0 if i == 7 else 0.0, i * 17.0, 4.0 if i % 5 == 0 else 0.0], "edge": 0.4 * (i % 2), "smooth": 0.5 * (i % 4)})
		if i % 6 == 0:
			pieces.append({"type": "sidewalk", "pos": [(i % 8) * 6.5 - 20.0, 0.0, floorf(i / 8.0) * 9.0 - 14.0], "rot": [0, i * 11.0, 0]})
	var swamp := MapData.load_file("res://maps/lava_swamp.json")
	var mixed := swamp.duplicate(true)
	mixed["pieces"].append_array(pieces)
	var hills := MapData.load_file("res://maps/ash_island.json")
	hills["pieces"].append_array(pieces)
	for m: Array in [["Playground", MapData.load_file("res://maps/playground.json")], ["Ash Island", MapData.load_file("res://maps/ash_island.json")],
			["swamp land with ground blocks about", mixed], ["hills with ground blocks about", hills], ["blocks on flat land", {"size": 30, "pieces": pieces}]]:
		m[1]["random_props"] = 40
		main.load_map(MapData.clean(m[1]))
		await frames(2)
		var off := []
		for s in [7, 4321]:
			main._reset_round_props(s)
			var rng := RandomNumberGenerator.new()
			rng.seed = s
			var used := []
			for i in range(main.PLACED_PROPS.size(), main.props.size()):
				var t := PropLib.scatter_pick(rng)
				var at := _spot(rng, used, main._reach(t))
				var yaw := rng.randf_range(0, TAU)
				var p: Node3D = main.props[i]
				if p.get_meta("prop_type") != t or p.position != at or p.rotation.y != Vector3(0, yaw, 0).y:
					off.append("%d: %s at %s, not %s at %s" % [i, p.get_meta("prop_type"), p.position, t, at])
		check(main.props.size() == main.PLACED_PROPS.size() + 40 and off.is_empty(), "%s: 40 random props land just where they always did, two rounds of them %s" % [m[0], off.slice(0, 2)])
		# (the ground is asked about in the middle of a map too)
		var worst := 0.0
		for i in 400:
			var at := Vector2(fmod(i * 7.31, 50.0) - 25.0, fmod(i * 3.77, 50.0) - 25.0)
			worst = maxf(worst, maxf(absf(main.ground_height(at) - _ground(at)), absf(main.stand_height(at) - _stand(at))))
		check(worst == 0.0, "...and the ground is as high as it was, in 400 places")


# ---- the next round, known ahead ----
func _ahead() -> void:
	main.load_map(MapData.load_file("res://maps/ash_island.json"))
	main._next_seed = 0
	var next: Array = main._next_props()
	check(main._next_seed != 0 and is_same(next, main._next_props()), "in the lobby the next round's seed is picked, and what it lays out worked out once")
	var s: int = main._next_seed
	main._reset_round_props(main.take_seed())
	var kinds: Array = main.props.map(func(p): return p.get_meta("prop_type"))
	check(kinds == next.map(func(p): return p[0]).slice(0, kinds.size()) and kinds.size() > main.PLACED_PROPS.size(), "...and that is just what the round lays out (%d props)" % kinds.size())
	check(main._next_seed == 0 and not is_same(next, main._next_props()) and main._next_seed != s, "...the one after gets another")
	next = main._next_props()
	main.load_map(MapData.load_file("res://maps/playground.json"))
	check(not is_same(next, main._next_props()), "...and so does another map")
	var had: int = Settle._kinds.size()
	var t: String = PropLib.type_names().filter(func(n): return not Settle._kinds.has("%s %s" % [PropLib.base_type(n), PropLib.dims(n)]))[0]
	for n: Node in PropsAhead.make([t], 1000):
		n.free()
	check(Settle._kinds.size() == had + 1, "a kind of prop made ahead has the shape it comes to rest with")


# ---- what a round leaves behind ----
func start(side: String) -> void:
	main.role = side
	main.start_practice()
	main.state = main.State.HUNTING
	main.time_left = 999.0
	player.frozen = false


func _over_with() -> void:
	# a fuse
	var bang := ""
	for t: String in PropLib.type_names():
		if PropAnims.is_explosive(t):
			bang = t
			break
	start("demon")
	await frames(10)
	player.force_possess(bang)
	check(player.try_animate() and player.fuse_lit, "(a %s lit)" % bang)
	await frames(30)
	start("demon")
	await frames(10)
	player.force_possess(bang)
	check(player.try_animate() and player.fuse_lit, "(...and another, 0.7 s later, in the next round)")
	await frames(int(PropAnims.FUSE_TIME * 60.0) - 25)
	check(player.fuse_lit and main.state == main.State.HUNTING, "lit, started again, lit again: the first fuse doesn't set the second one off")
	await frames(40)
	check(not player.fuse_lit and main.state == main.State.ENDED, "...its own does")
	# a vortex
	start("angel")
	await frames(5)
	var at := Vector3(0, 0.5, 0)
	main._vacuum_at(at)
	main.start_practice()
	main.state = main.State.HUNTING
	await frames(3)
	var bot: Node3D = main.demon_targets()[0]
	bot.global_position = at + Vector3(2.0, 0, 0)
	var was := bot.global_position
	await frames(int(Skills.VACUUM_PULSE * 60.0) * 3 + 5)
	check(is_instance_valid(bot) and bot.global_position.distance_to(was) < 0.3, "a vortex of the last round pulls nobody in the next")
	main._vacuum_at(at)
	await frames(int(Skills.VACUUM_PULSE * 60.0) * 2 + 5)
	check(bot.global_position.distance_to(at) < 1.2, "...one of this round does (%.1f m away)" % bot.global_position.distance_to(at))
	# hellfire's splashes
	start("demon")
	await frames(5)
	player.global_position = Vector3(0, 0.1, 8)
	main.authority_skill(player, 0, "fire", player.global_position, Vector3(0, 0.3, -1).normalized(), Vector3(0, 0, -4), -1)
	check(main._auth_fires.size() == 1, "(Hellfire thrown)")
	start("demon")
	await frames(180)
	check(main._auth_fires.is_empty(), "hellfire thrown as a round ends: no splashes in the next (%d fires)" % main._auth_fires.size())
	main.authority_skill(player, 0, "fire", player.global_position, Vector3(0, 0.3, -1).normalized(), Vector3(0, 0, -4), -1)
	await frames(120)
	check(main._auth_fires.size() > 1, "...in its own it splashes")
	# a stun, and being struck down
	player.daze(3.0)
	player.strike_down(1.0)
	start("demon")
	check(player.stunned == 0.0 and not player._struck_down, "stunned as a round ends: free to act in the next")
	# the shout, with nothing left to puff up in
	main.fx("word", [Vector3(0, 1, 0), Vector3(0, 0, -8)])
	await frames(4)
	start("demon")
	await frames(30)
	# the camera's way into a prop
	var tall := "bookcase_tall_holy"
	player.become_possessed(tall, Vector3(0, 0.1, 6), 0.0, 0)
	await frames(6)
	player.force_possess("crate")
	await frames(30)
	check(absf(player.pivot.position.y - player._pivot_base) < 0.15 and Vector2(player.pivot.position.x, player.pivot.position.z).length() < 0.001,
			"another form while the camera is still on its way: it ends up where that form has it (%.2f, %.2f)" % [player.pivot.position.y, player._pivot_base])
	player.become_possessed(tall, Vector3(0, 0.1, 6), 0.0, 0)
	await frames(30)
	check(absf(player.pivot.position.y - player._pivot_base) < 0.15, "...and left alone it gets there")


# An angel waiting for the hunt, as online (in Practice it is on at once: Dec 25).
func hide_again() -> void:
	main.state = main.State.HIDING
	main.time_left = 30.0


# ---- the skill panel ----
func _panel() -> void:
	main.role = "angel"
	main.start_practice()
	hide_again()
	main.loadout = {"angel": ["cherub", "dash"], "demon": ["possess", "fly"]}
	player.loadout = main.loadout.duplicate(true)
	player.global_position = main.SHRINE_POS + Vector3(15, 0.5, 0)
	await frames(3)
	main._try_open_shrine()
	main._on_shrine_pick(0, "vacuum")
	main.time_left = 0.0
	await frames(5)
	check(main.state == main.State.HUNTING and not main.shrine_panel.visible and player.loadout["angel"] == ["vacuum", "dash"] and main.loadout["angel"] == ["vacuum", "dash"],
			"the hunt starts over an open panel: it closes, and what was picked is yours (%s)" % "+".join(player.loadout["angel"]))
	main.start_practice()
	hide_again()
	await frames(3)
	main._try_open_shrine()
	player.skill_cd = {"dash": 9.0}
	main.time_left = 0.0
	await frames(5)
	check(not main.shrine_panel.visible and player.loadout["angel"] == ["vacuum", "dash"] and player.skill_cd["dash"] > 5.0, "...with nothing picked it just closes")
	main.start_practice()
	await frames(3)
	main._try_open_shrine()
	main._on_shrine_pick(0, "cherub")
	main.role = "demon"
	main.start_round()
	await frames(5)
	check(not main.shrine_panel.visible and main.loadout == {"angel": ["vacuum", "dash"], "demon": ["possess", "fly"]}, "another round, on the other side: the panel is shut, and both sides keep their skills")
	main.state = main.State.HUNTING
	player.frozen = false
	player.global_position = main.SHRINE_POS + Vector3(1, 0.5, 0)
	await frames(5)
	main._try_open_shrine()
	check(main.shrine_panel.visible, "(a demon at the shrine)")
	main._on_shrine_pick(0, "fire")
	main._confirm_shrine()
	player.global_position = main.SHRINE_POS + Vector3(7, 0.5, 0)
	await frames(int(Shrine.SWAP_TIME * 60.0) + 20)
	check(not main.shrine_panel.visible and main.loadout["demon"] == ["possess", "fly"], "pushed away from it: no swap")

	# two random skills each round (Dec 29): the shrine's pick is for this round only
	main._show_menu("")
	main.role = "angel"
	main.set_random_skills("angel", true)
	main.start_practice()
	hide_again()
	await frames(3)
	var drawn: Array = player.loadout["angel"].duplicate()
	check(main.loadout["angel"] == ["vacuum", "dash"] and main.skills_now()["angel"] == drawn and drawn.all(func(id): return id in main.Skills.for_team("angel")) and drawn[0] != drawn[1] and player.loadout["demon"] == ["possess", "fly"],
			"random skills: two angel's skills to play with, one's own picks kept, the other side's as picked (%s)" % "+".join(drawn))
	check(main.Skills.label(drawn[0]) in main._drawn_words() and main.Skills.label(drawn[1]) in main._drawn_words(), "...and it says which")
	main._try_open_shrine()
	var third: String = main.Skills.for_team("angel").filter(func(id): return not id in drawn)[0]
	main._on_shrine_pick(0, third)
	main.time_left = 0.0
	await frames(5)
	check(player.loadout["angel"] == [third, drawn[1]] and main.loadout["angel"] == ["vacuum", "dash"] and main.shuffle_skills["angel"], "one changed at the shrine: played with, and one's own picks as they were")
	var seen := {}
	for i in 6:
		var last: Array = main._last_skills["angel"].duplicate()
		main.start_practice()
		await frames(2)
		var two: Array = player.loadout["angel"]
		check(not (two[0] in last and two[1] in last), "the next round: another two (%s)" % "+".join(two))
		seen["+".join(two)] = true
	check(seen.size() > 2, "...drawn anew every time")
	main._show_menu("")
	main.set_random_skills("angel", false)
	main.start_practice()
	await frames(2)
	check(player.loadout["angel"] == ["vacuum", "dash"] and main._drawn_words() == "", "switched off again: one's own two")


# ---- back to Creative while the camera still watches the blast ----
func _watching() -> void:
	main._show_menu("")
	main.open_editor()
	await frames(5)
	main.editor.test_role = "demon"
	main.editor.test_play()
	await frames(10)
	player.linger(player.pivot.global_transform, 1.0, 7.0)
	main.back_to_editor()
	await frames(120)
	check(main.mode == "editor" and not player.visual_root.visible and player.frozen and player.linger_left <= 0.0, "back to Creative with the camera still on a blast: no demon turns up in the map")
	main.leave_editor()
	await frames(5)


# ---- nothing kept for good ----
class Dummy extends StaticBody3D:
	var hits := []
	func take_hit(damage: int, by: Node = null) -> bool:
		hits.append([damage, by])
		return true


func _kept() -> void:
	start("demon")
	await frames(5)
	var n: int = Effects._cache.size()
	for i in 5:
		Effects._dissolve_mat(StandardMaterial3D.new())
	check(Effects._cache.size() == n or Effects._cache.size() == n + 1, "somebody leaves a prop with a material of its own: nothing is kept of it")
	var sizes := []
	for i in 3:
		var food := PropLib.make_visual("restaurant/food_dinner")
		main.add_child(food)
		await frames(2)
		PropAnims.press(food, "restaurant/food_dinner", 1)
		await frames(30)
		food.free()
		sizes.append(PropAnims._meshes.size())
	check(sizes[1] == sizes[0] and sizes[2] == sizes[0], "a bite out of the same dish makes the same meshes, round after round %s" % [sizes])
	# thrown by somebody who has left since
	var target := Dummy.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	target.add_child(cs)
	main.add_child(target)
	target.global_position = Vector3(0, 30, -3)
	for book in [true, false]:
		target.hits.clear()
		var thrower := CharacterBody3D.new()
		main.add_child(thrower)
		var p := Projectile.new()
		p.book = book
		p.kind = "book" if book else "holy_light"
		p.damage = 25
		p.gravity = 0.0
		p.velocity = Vector3(0, 0, -20)
		p.shooter = thrower
		main.add_child(p)
		p.global_position = Vector3(0, 30, 0)
		await frames(2)
		thrower.free()
		await frames(20)
		check(target.hits == [[25, null]] and (not is_instance_valid(p) or p.is_queued_for_deletion()), "a %s whose thrower has left hits once, and is gone" % ("book" if book else "blessing"))
	target.free()
