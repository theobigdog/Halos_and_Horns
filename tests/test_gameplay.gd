# Automated playtest. Run from the project folder:
#   godot --headless -s res://tests/test_gameplay.gd
# Checks: a full angel round can be won by catching every bot demon,
# and a demon can possess a prop and turn back.
extends SceneTree

var main: Node
var failures := 0


func _initialize() -> void:
	# Same prop layout and bot spots every run, so a test never fails just
	# because a random prop happened to land in the way.
	seed(int(OS.get_environment("TEST_SEED")) if OS.get_environment("TEST_SEED") != "" else 20261114)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


const Terrain = preload("res://scripts/terrain.gd")


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


# Stand the player a few meters from target with a clear line of sight, aimed at it.
func aim_at(player: CharacterBody3D, target: Node3D, aim_height: float) -> bool:
	var aim_point := target.global_position + Vector3.UP * aim_height
	# a flat disguise (a cake server is 8 cm tall) is aimed at the middle of its own shape, not 0.3 m up: the
	# disguise a seeded round hands a bot changes whenever props are added to the game
	for cs in target.find_children("*", "CollisionShape3D", true, false):
		if cs.shape is BoxShape3D and (cs.shape as BoxShape3D).size.y * cs.global_basis.get_scale().y < aim_height * 2.0:
			aim_point = cs.global_position
			break
	for i in 16:
		var angle := TAU * i / 16.0
		var spot := target.global_position + Vector3(cos(angle), 0, sin(angle)) * 3.5
		player.global_position = spot + Vector3.UP * 0.1
		player.velocity = Vector3.ZERO
		player.look_at(Vector3(aim_point.x, player.global_position.y, aim_point.z))
		player.pivot.rotation.y = 0.0
		await frames(2)
		# The demon camera swings on its arm when it tilts, so re-aim a few times.
		for pass_num in 4:
			var eye: Vector3 = player.camera.global_position
			var flat := Vector2(aim_point.x - eye.x, aim_point.z - eye.z).length()
			player.pivot.rotation.x = clampf(atan2(aim_point.y - eye.y, flat), -1.4, 1.2)
			await frames(1)
		# Check with the game's own crosshair ray.
		var hit: Dictionary = player._aim_ray(20.0)
		if not hit.is_empty() and hit["collider"] == target:
			return true
	return false


func _run() -> void:
	await frames(5)
	main.start_practice()   # the game opens on the main menu
	await frames(5)
	var player = main.player

	# ---- Angel round ----
	check(main.role == "angel", "game starts on the angel side")
	check(main.bots_left == 3, "3 bot demons spawned (got %d)" % main.bots_left)
	check(get_nodes_in_group("prop").size() == 45, "45 props spawned")
	# (no 30 s of hiding for an angel in Practice: Dec 25. More of it in test_practice_start)
	check(main.state == main.State.HUNTING, "the hunt is on at once")
	check(not player.frozen, "...the angel can move")
	check(not main.blind_rect.visible, "...and see")

	var hits := [0]
	player.hit_confirmed.connect(func(): hits[0] += 1)
	var needed := 0   # (as many as their health takes)
	for bot in get_nodes_in_group("demon").duplicate():
		needed += ceili(bot.health / float(load("res://scripts/skills.gd").BLESSING_DAMAGE))
		var lined_up: bool = await aim_at(player, bot, 0.3)
		check(lined_up, "found a clear shot at a %s demon" % bot.prop_type)
		var shots := 0
		while is_instance_valid(bot) and shots < 12:
			if shots > 0:
				await aim_at(player, bot, 0.3)   # (hits nudge a disguise, like the prop it looks like: aim again)
			if not is_instance_valid(bot):
				break
			player._shoot()
			shots += 1
			await frames(25)
		check(not is_instance_valid(bot), "demon caught after %d throws" % shots)
	await frames(2)
	check(main.bots_left == 0, "no demons left")
	check(main.state == main.State.ENDED, "round ends when every demon is caught")
	check(main.center_label.text.begins_with("Every demon was exorcised"), "win message shown")
	check(needed > 0 and hits[0] == needed, "every catching hit confirmed back to the angel (got %d of %d)" % [hits[0], needed])

	# ---- View toggle ----
	check(player.spring.spring_length == 0.0, "angel starts in first person")
	player.toggle_view()
	check(player.spring.spring_length > 0.0 and player.visual_root.visible, "T switches angel to third person")
	player.toggle_view()
	check(player.spring.spring_length == 0.0, "T switches back to first person")

	# ---- Blessings ----
	check(not InputMap.has_action("cycle_blessing"), "no key changes the blessing mid-round (it is the outfit's)")
	var thrown := [""]
	player.threw.connect(func(kind): thrown[0] = kind)
	player._shoot()
	await frames(1)
	check(thrown[0] == player.blessing, "throw reports its blessing kind for the sound")

	# ---- Demon sandbox ----
	main.role = "demon"
	main.start_round()
	await frames(3)
	check(player.role == "demon", "switched to the demon side")
	check(get_nodes_in_group("demon").is_empty(), "no bot demons in the sandbox")
	var cap: CapsuleShape3D = player.shape_node.shape
	check(cap.height < 1.2, "demon is small (%.2f m tall)" % cap.height)
	# The playtest bug: our own demon covered the crosshair. Cast the crosshair
	# ray WITHOUT ignoring ourselves, looking straight ahead and slightly down.
	for pitch in [0.0, -0.3, -0.6]:
		player.pivot.rotation.x = pitch
		await frames(2)
		var cam: Camera3D = player.camera
		var q := PhysicsRayQueryParameters3D.create(cam.global_position,
				cam.global_position - cam.global_transform.basis.z * 6.0)
		var self_hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(q)
		check(self_hit.is_empty() or self_hit["collider"] != player,
				"own demon doesn't block the crosshair (pitch %.1f)" % pitch)
	var prop: Node3D = get_nodes_in_group("prop")[0]
	var lined: bool = false
	var pads: Array = main.BOUNCIES + main.ONE_USE_BOUNCIES + main.SUPER_BOUNCIES
	for p in get_nodes_in_group("prop"):
		# (not one lying next to a bouncy pad: turning into a long bench there flings you into the air)
		if pads.any(func(b): return Vector2(b.x - p.global_position.x, b.z - p.global_position.z).length() < 3.0):
			continue
		prop = p
		lined = await aim_at(player, prop, 0.2)
		if lined:
			break
	check(lined, "lined up on a prop")
	await frames(2)
	var outlined := false
	for m in prop.find_children("*", "MeshInstance3D", true, false):   # (model props keep their meshes deeper)
		if (m as MeshInstance3D).material_overlay != null:
			outlined = true
	check(outlined, "hovered prop is outlined")
	var ok: bool = player.try_transform()
	check(ok and player.possessed_type == prop.get_meta("prop_type"),
			"demon possessed a %s" % prop.get_meta("prop_type"))
	await frames(30)
	check(player.is_on_floor(), "possessed demon lands on the floor (at %s, moving %s)" % [player.global_position, player.velocity])
	# Holding the click returns to demon form. (Headless can't capture the mouse,
	# so start the hold the way a click on a possessed demon does.)
	player._holding = true
	player._hold_time = 0.0
	await frames(15)
	check(player.possessed_type != "" and player.hold_fraction > 0.0, "short hold keeps the prop, shows progress")
	await frames(40)
	check(player.possessed_type == "", "holding click returns to demon form")
	check(player.hold_fraction == 0.0, "hold progress resets")
	await frames(30)
	check(player.is_on_floor(), "demon form lands on the floor (at %s, moving %s)" % [player.global_position, player.velocity])
	player.toggle_view()
	check(player.spring.spring_length == 0.0 and not player.visual_root.visible, "T switches demon to first person")

	# ---- Movement: momentum, run, sneak ----
	# The raised platform's top is at y=2, spanning x -10..-2, z 10..14.
	# Its east edge (x=-2) is a sheer 2 m drop; its north side has the ramp.
	player.rotation = Vector3.ZERO   # facing -Z, so input x=+1 walks toward +X
	player.global_position = Vector3(-8, 2.05, 12)
	player.velocity = Vector3.ZERO
	await frames(5)
	player.test_input = {"dir": Vector2(1, 0)}
	await frames(2)
	var early: float = Vector2(player.velocity.x, player.velocity.z).length()
	await frames(20)
	var settled: float = Vector2(player.velocity.x, player.velocity.z).length()
	check(early < settled * 0.6 and settled > 6.0,
			"speeds up instead of snapping to full speed (%.1f then %.1f m/s)" % [early, settled])
	player.test_input = {}
	await frames(2)
	var stopping: float = Vector2(player.velocity.x, player.velocity.z).length()
	check(stopping > 0.5 and stopping < settled, "slows down instead of stopping dead (%.1f m/s)" % stopping)
	await frames(30)

	var speeds := {}
	for mode in ["walk", "run", "sneak"]:
		player.global_position = Vector3(-9, 2.05, 12)
		player.velocity = Vector3.ZERO
		player.sprint_stamina = player.SPRINT_MAX
		await frames(5)
		player.test_input = {"dir": Vector2(1, 0), "run": mode == "run", "sneak": mode == "sneak"}
		await frames(25)
		speeds[mode] = Vector2(player.velocity.x, player.velocity.z).length()
		player.test_input = {}
	check(speeds["run"] > speeds["walk"] and speeds["walk"] > speeds["sneak"] and speeds["sneak"] > 0.5,
			"run > walk > sneak (%.1f / %.1f / %.1f m/s)" % [speeds["run"], speeds["walk"], speeds["sneak"]])

	player.global_position = Vector3(-4, 2.05, 12)
	player.velocity = Vector3.ZERO
	await frames(5)
	player.test_input = {"dir": Vector2(1, 0), "sneak": true}
	await frames(120)
	check(player.global_position.y < 1.0, "sneaking no longer stops you at ledges (y %.2f)" % player.global_position.y)
	player.test_input = {}

	player.global_position = Vector3(-6, 0.05, 3.5)
	player.velocity = Vector3.ZERO
	await frames(5)
	player.test_input = {"dir": Vector2(0, 1)}
	await frames(85)   # long enough to reach the top, not long enough to walk off the far side
	check(player.global_position.y > 1.9, "small demon walks up the ramp onto the platform (y %.2f)" % player.global_position.y)
	player.test_input = {}

	# ---- Crouching (Ted, Nov 27): a shorter body, and you stay down under something low ----
	player.global_position = Vector3(0, 0.05, 20)
	player.velocity = Vector3.ZERO
	await frames(5)
	var stand_h: float = player.shape_node.shape.height
	player.test_input = {"sneak": true}
	await frames(3)
	var crouch_h: float = player.shape_node.shape.height
	check(player.crouched and crouch_h < stand_h * 0.7, "crouching makes your body shorter (%.2f -> %.2f m)" % [stand_h, crouch_h])
	var lid := StaticBody3D.new()
	var lid_shape := CollisionShape3D.new()
	var lid_box := BoxShape3D.new()
	lid_box.size = Vector3(3, 0.2, 3)
	lid_shape.shape = lid_box
	lid.add_child(lid_shape)
	main.world_root.add_child(lid)
	lid.global_position = Vector3(0, crouch_h + 0.2 + 0.1, 20)   # just over a crouched head, under a standing one
	await frames(3)
	player.test_input = {}
	await frames(5)
	check(player.crouched, "...and stays crouched while there's no room to stand")
	lid.queue_free()
	await frames(5)
	check(not player.crouched and absf(player.shape_node.shape.height - stand_h) < 0.01, "...then stands up once there is")
	player.test_input = {"sneak": true, "jump": true}
	await frames(2)
	player.test_input = {"sneak": true}
	await frames(10)
	check(player.crouched and player.velocity.y != 0.0, "you can crouch while jumping")
	player.test_input = {}
	await frames(60)

	# ---- Props roll, tumble, go over and right themselves (Ted, Nov 27) ----
	# (nothing stands in its way: where a seeded round puts its props changes whenever some are added to the game, and a table that had gone over a
	# spatula there was rocking yet when it was looked at. Dec 28)
	var in_the_way := {}
	for thing: Node in get_nodes_in_group("prop"):
		if thing is CollisionObject3D and absf((thing as Node3D).global_position.z - 20.0) < 4.0:
			in_the_way[thing] = (thing as CollisionObject3D).collision_layer
			(thing as CollisionObject3D).collision_layer = 0
	player.global_position = Vector3(0, 0.1, 20)
	player.force_possess("apple")
	await frames(3)
	player.test_input = {"dir": Vector2(1, 0)}
	await frames(30)
	var rolled: Basis = player.prop_pose().basis
	check(not rolled.is_equal_approx(Basis()), "a demon moving as an apple rolls along")
	player.test_input = {"dir": Vector2(1, 0), "run": true}
	await frames(40)
	check(player.prop_pose().basis.y.dot(Vector3.UP) > 0.98, "...and holding Shift rights it and keeps it upright")
	player.test_input = {}
	player.force_possess("dungeon/table_medium")
	await frames(3)
	player.test_input = {"dir": Vector2(-1, 0)}
	await frames(20)
	check(player.prop_pose().basis.is_equal_approx(Basis()), "an upright table slides instead of rolling")
	player.test_input = {}
	player.force_possess("lamp")
	await frames(3)
	player.shoved(Vector3(1.5, 0, 0))
	await frames(30)
	check(player.is_tipped(), "a disguise shoved hard enough goes over, like the real prop")
	player.test_input = {"run": true}
	await frames(40)
	check(not player.is_tipped(), "...and Shift stands it back up")
	player.test_input = {}
	player.unpossess()
	await frames(10)

	# ---- Jumping ----
	player.global_position = Vector3(0, 0.05, 20)
	player.velocity = Vector3.ZERO
	for thing in in_the_way:
		if is_instance_valid(thing):
			thing.collision_layer = in_the_way[thing]
	await frames(10)
	var ground_y: float = player.global_position.y
	player.test_input = {"jump": true}
	await frames(1)
	player.test_input = {}
	var peak := ground_y
	var t_up := 0
	var t_total := 0
	while t_total < 200:
		await frames(1)
		t_total += 1
		if player.global_position.y > peak:
			peak = player.global_position.y
			t_up = t_total
		if t_total > 3 and player.is_on_floor():
			break
	var height: float = peak - ground_y
	check(height > 0.8 and height < 1.6, "jump height is reasonable (%.2f m)" % height)
	check(t_total - t_up < t_up, "falls faster than it rises: not floaty (%d frames up, %d down)" % [t_up, t_total - t_up])

	# ---- Sprint stamina ----
	player.global_position = Vector3(-20, 0.05, 20)
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.sprint_stamina = player.SPRINT_MAX
	await frames(5)
	player.test_input = {"dir": Vector2(1, 0), "run": true}
	await frames(30)
	check(player.running and player.sprint_stamina < player.SPRINT_MAX, "running drains sprint stamina")
	player.sprint_stamina = 1.0
	await frames(10)
	check(not player.running and player._sprint_exhausted, "can't run once sprint stamina is empty")
	player.test_input = {}
	await frames(120)
	check(player.sprint_stamina > 10.0, "sprint stamina refills after resting (%.0f)" % player.sprint_stamina)

	# ---- Hatred ----
	player.hatred = 40.0   # demons start full; spend some first
	var hatred_before: float = player.hatred
	await frames(60)
	check(player.hatred > hatred_before, "demon Hatred fills over time")

	# ---- Taunts ----
	# (one key a team, any of the team's taunts: Ted, Dec 25)
	for side in ["angel", "demon"]:
		var last := ""
		var repeats := 0
		var came := {}
		for i in 600:
			var pick: String = player.Taunts.pick_random(side, last)
			repeats += int(pick == last)
			came[":".join(pick.split(":").slice(0, 2))] = true
			last = pick
		check(repeats == 0, "%s: a random taunt never repeats twice in a row" % side)
		check(came.size() == player.Taunts.TAUNTS[side].size() and came.has(side + ":signature"), "%s: every one of the team's %d taunts comes up, the old signature too" % [side, came.size()])
	var heard := [""]
	player.taunted.connect(func(n): heard[0] = n)
	player._taunt_cooldown = 0.0
	check(player.taunt() and player.Taunts.known(heard[0]) and heard[0].begins_with("demon:"), "the taunt key plays one of the team's own (%s)" % heard[0])
	check(not player.taunt(), "taunts have a short cooldown")
	var said: String = heard[0]
	player._taunt_cooldown = 0.0
	check(player.taunt() and heard[0] != said, "...and the next one is another (%s)" % heard[0])
	check(not InputMap.has_action("taunt_signature") and InputMap.get_actions().all(func(a): return not InputMap.action_has_event(a, load("res://scripts/keybinds.gd").make_event("key:%d" % KEY_2))),
			"key 2 is free")
	check(player.voice.stream != null, "taunt has a sound")

	# ---- Angel: throw stamina + head bob ----
	main.role = "angel"
	main.start_round()
	await frames(3)
	# Click as fast as possible for 4 seconds (try every frame), count throws per second.
	var per_second := [0, 0, 0, 0]
	for i in 240:
		if player.try_throw():
			per_second[i / 60] += 1
		await frames(1)
	check(per_second[0] >= 7, "throws rapidly from full stamina (%d in the 1st second)" % per_second[0])
	check(per_second[3] < per_second[0] and per_second[3] >= 1 and per_second[3] <= 2,
			"stamina slows spam to a steady rate (%d/s at first, %d/s after 3 s)" % [per_second[0], per_second[3]])
	await frames(400)
	check(player.throw_stamina >= player.THROW_STAMINA_MAX - 1.0,
			"blessing stamina refills (%.0f)" % player.throw_stamina)
	# Looking round at yourself with Alt forfeits your aim (Ted, Dec 7): no throw, no swing, no skill, no crosshair.
	player._throw_cooldown = 0.0
	player.melee_cd = 0.0
	player.pivot.rotation.y = PI * 0.8
	check(player.aim_forfeit() and not player.try_throw() and not player.melee() and not player.use_skill(0),
			"an angel looking back at itself with Alt can't throw, swing or use a skill")
	await frames(1)
	check(not main.crosshair.visible, "...and its crosshair is hidden")
	player.pivot.rotation.y = 0.0
	await frames(1)
	check(not player.aim_forfeit() and main.crosshair.visible and player.try_throw(), "...until its view is back straight ahead")
	player.apply_powerup("quick_throw")   # the Quick Blessings power-up
	player.throw_stamina = 0.0
	var boosted := 0
	for i in 60:
		if player.try_throw():
			boosted += 1
		await frames(1)
	check(boosted >= 8, "Quick Blessings power-up allows near-nonstop throwing (%d in 1 s from empty)" % boosted)
	player.powerups.clear()
	# Holding the button down only throws slowly; Quick Blessings makes it a machine gun.
	var held := [0]
	var count_held := func(_kind): held[0] += 1
	player.threw.connect(count_held)
	for quick in [false, true]:
		if quick:
			player.apply_powerup("quick_throw")
		player.throw_stamina = player.THROW_STAMINA_MAX
		held[0] = 0
		player.test_input = {"shoot": true}
		await frames(120)
		player.test_input = {}
		await frames(2)
		if quick:
			check(held[0] >= 12, "Quick Blessings: holding the button fires like a machine gun (%d in 2 s)" % held[0])
		else:
			check(held[0] >= 2 and held[0] <= 5, "holding the button throws slowly (%d in 2 s)" % held[0])
	player.threw.disconnect(count_held)
	player.powerups.clear()

	player.global_position = Vector3(0, 0.05, 20)
	player.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO
	await frames(5)
	player.test_input = {"dir": Vector2(1, 0)}
	var bob_min := 9.0
	var bob_max := -9.0
	for i in 60:
		await frames(1)
		bob_min = minf(bob_min, player.spring.position.y)
		bob_max = maxf(bob_max, player.spring.position.y)
	player.test_input = {}
	check(bob_max - bob_min > 0.02 and bob_max - bob_min < 0.2,
			"first-person head bob while walking (%.3f m)" % (bob_max - bob_min))
	# Rebinding keys: any action to any key or mouse button, remembered next time.
	var KB = load("res://scripts/keybinds.gd")
	var melee_was: String = KB.current("melee")
	main.open_settings("angel")
	var sheet = main.menu_pages["settings"]
	sheet.bind_key("melee")
	var press := InputEventKey.new()
	press.physical_keycode = KEY_V
	press.pressed = true
	sheet.heard(press)
	check(KB.key_name("melee") == "V" and InputMap.action_has_event("melee", KB.make_event("key:%d" % KEY_V)), "rebind melee to V")
	sheet.bind_key("jump")
	var mouse4 := InputEventMouseButton.new()
	mouse4.button_index = MOUSE_BUTTON_XBUTTON1
	mouse4.pressed = true
	sheet.heard(mouse4)
	check(KB.key_name("jump") == "Mouse 4", "...or a mouse button (jump on Mouse 4)")
	sheet.bind_key("sneak")
	sheet.heard(press)   # V again: it asks; sneak takes it, melee gives it up
	check(KB.key_name("sneak") == "Ctrl" and sheet.asking.get("had") == ["melee"], "...a key in use is asked about first")
	sheet.answer("take")
	check(KB.key_name("sneak") == "V" and KB.current("melee") == "", "...a key moves to the new action instead of doing two things")
	main.close_settings()
	KB.setup({})
	main._load_settings()
	check(KB.key_name("sneak") == "V" and KB.key_name("jump") == "Mouse 4", "...and your keys are remembered next time")
	KB.bind("chat_team", "mouse:%d" % MOUSE_BUTTON_XBUTTON2)
	check(main.chat_hint() == "Enter: chat to everyone     Mouse 5: chat to your team", "...and the chat hint uses your keys (%s)" % main.chat_hint())
	KB.setup({})
	main._save_settings()
	check(KB.current("melee") == melee_was, "reset to defaults")

	# Maps are plain data, and anything odd in a map file is cleaned out.
	var MD = load("res://scripts/map_data.gd")
	var arena: Dictionary = MD.load_file("res://tests/test_map.json")
	check(arena.get("name") == "Test Arena", "a map file loads")
	check(not arena["pieces"].any(func(p): return p["type"] == "rocket_launcher"), "...unknown pieces are dropped")
	var huge: Array = arena["pieces"].filter(func(p): return p["type"] == "block" and absf(p["pos"][0]) > 400)
	check(huge.size() == 1 and huge[0]["size"][0] >= 0.05, "...wild numbers are clamped")
	check(MD.from_text("this is not a map").is_empty() and MD.from_text("[1, 2, 3]").is_empty(), "...garbage isn't a map")
	check(MD.fingerprint(arena) == MD.fingerprint(MD.from_text(MD.to_text(arena))), "...saving and loading gives the same map")
	main.load_map(arena, "res://tests/test_map.json")
	main.start_practice()
	await frames(10)
	var placed: Array = main.props.filter(func(p): return is_instance_valid(p) and p.get_meta("prop_type") in ["barrel", "pickle"] and p.global_position.distance_to(Vector3(6, 0, -6)) < 0.1)
	check(placed.size() == 1, "...props placed by hand are there")
	check(main.props.size() == 2 + 12, "...plus the map's random props (%d)" % main.props.size())
	check(main.MAP_HALF == 16.0 and main.shrine == null and not main.near_shrine(Vector3.ZERO), "...its size, and no shrine if it has none")
	# Random props sit on top of ground blocks, not buried in them (Wife's notes, Nov 26)
	var graveled: Dictionary = arena.duplicate(true)
	graveled["pieces"].append({"type": "ground", "look": 0, "pos": [0, 0, 0], "size": [40, 0.6, 40], "rot": [0, 20, 0]})
	main.load_map(graveled, "")
	main.start_practice()
	await frames(10)
	var strewn: Array = main.props.slice(main.PLACED_PROPS.size()).filter(func(p): return is_instance_valid(p))
	var buried: Array = strewn.filter(func(p): return absf(p.global_position.y - 0.6) > 0.01)
	check(strewn.size() == 12 and buried.is_empty(), "random props stand on top of a ground block (%d of %d not)" % [buried.size(), strewn.size()])
	# (Ted, Dec 3: land dug low at the edge of the map left a gap under the wall; he walked out and off the world)
	var TR = load("res://scripts/terrain.gd")
	var dug: Dictionary = arena.duplicate(true)
	var dt: Dictionary = TR.flat("meadow", float(dug["size"]))
	var dlh: PackedFloat32Array = TR.unpack(dt)
	var dn := int(dt["n"])
	for j in 4:   # (the last few rows at -z, the deepest the land goes)
		for i in dn:
			dlh[j * dn + i] = -3.0
	dt["h"] = TR.pack(dlh)
	dt["shaped"] = true
	dug["terrain"] = dt
	main.load_map(dug, "")
	main.start_practice()
	await frames(5)
	var wall_at := Vector3(0.0, -2.2, -main.MAP_HALF - 1.0)
	var wq := PhysicsRayQueryParameters3D.create(wall_at + Vector3(0, 0, 3.0), wall_at - Vector3(0, 0, 3.0), 1)
	check(not main.get_world_3d().direct_space_state.intersect_ray(wq).is_empty(), "...the wall reaches down past land dug at the map's edge")
	main.state = main.State.HUNTING
	main.player.teleport_to(Vector3(3.0, -9.0, -main.MAP_HALF - 4.0))
	await frames(2)
	for i in 3:   # (the rescue runs in _process; headless can tick physics twice before a single process frame)
		await process_frame
	var back: Vector3 = main.player.global_position
	check(absf(back.x) < main.MAP_HALF and absf(back.z) < main.MAP_HALF and back.y > -4.0, "...and whoever gets out anyway is put back at the start (%s)" % back.snapped(Vector3.ONE * 0.1))
	# (Dec 15, the floating island: nobody may be left standing under the map, here on the slab that catches falls under the land)
	var below_land := Vector3(2.0, -2.95, 2.0)
	var was_lost: bool = main.lost_at(below_land)
	main.player.teleport_to(below_land)
	await frames(2)
	for i in 3:
		await process_frame
	var up: Vector3 = main.player.global_position
	check(was_lost and up.y > main.terrain_height(Vector2(up.x, up.z)) - 1.0, "...and nobody is left standing under the land, out of sight (%s)" % up.snapped(Vector3.ONE * 0.1))
	main.load_map(MD.load_file(MD.BUILT_IN[0]), MD.BUILT_IN[0])
	main.start_practice()
	await frames(10)
	check(main.shrine != null and main.props.size() == 45, "back to the Playground")
	# (Ted, Dec 3: "weird flicker": the third-person camera jumped in and out every frame where its ray skimmed the
	# bent land. Now it comes in quickly for a wall behind you and eases back out, never in and out frame by frame.)
	var cp: CharacterBody3D = main.player
	var fp_was: bool = cp.first_person[cp.role]
	cp.first_person[cp.role] = false
	cp._apply_camera()
	cp.teleport_to(Vector3(0.0, 0.1, main.MAP_HALF - 1.2))
	cp.rotation.y = 0.0   # (looking at the middle: the wall right behind)
	cp.pivot.rotation.x = 0.0
	await frames(30)
	var boom_in: float = cp.spring.spring_length
	cp.teleport_to(Vector3(0.0, 0.1, 0.0))
	await frames(2)
	var boom_easing: float = cp.spring.spring_length
	await frames(60)
	check(boom_in < 1.7 and boom_easing < 2.0 and is_equal_approx(cp.spring.spring_length, cp.THIRD_PERSON_DISTANCE),
			"third person: the camera comes in for a wall behind you (%.2f m) and eases back out (%.2f, then %.2f)" % [boom_in, boom_easing, cp.spring.spring_length])
	cp.first_person[cp.role] = fp_was
	cp._apply_camera()

	# Creative mode: build a map, change it, undo, save it, open it, test it.
	main.open_editor()
	await frames(5)
	var ed = main.editor
	check(main.mode == "editor" and ed.active() and ed.map["pieces"].size() == 2, "Creative opens on an empty map (just the two starts)")
	ed.set_setting("name", "Claude Test Build")
	var bi: int = ed.place("block", Vector3(4, 0, 4))
	check(ed.map["pieces"][bi]["type"] == "block" and is_equal_approx(ed.map["pieces"][bi]["pos"][1], 1.0), "...a block sits on the ground where you click")
	var pi: int = ed.place("prop:pickle", Vector3(-3, 0, 2))
	check(ed.map["pieces"][pi]["prop"] == "pickle", "...props can be placed")
	ed.place("shrine", Vector3(0, 0, 8))
	var shrine_count := func(): return ed.map["pieces"].filter(func(q): return q["type"] == "shrine").size()
	ed.place("shrine", Vector3(0, 0, -8))
	check(shrine_count.call() == 1, "...only one shrine: placing another moves it")
	# Move along X only, with snapping: drive the drag with a ray from above.
	ed.select(bi)
	ed.begin("move")
	ed.set_axis("x")
	var cam_from := Vector3(4, 30, 4)
	ed._drag_t0 = ed._along_axis(Vector3(4, 1, 4), Vector3.RIGHT, cam_from, Vector3.DOWN)
	ed.drag_update(Vector3(7.3, 30, 9), Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	var bp: Array = ed.map["pieces"][bi]["pos"]
	check(is_equal_approx(bp[0], 7.5) and is_equal_approx(bp[2], 4.0) and is_equal_approx(bp[1], 1.0), "...moving on one axis only changes that axis, snapped (%s)" % str(bp))
	ed.begin("rotate")
	ed.drag_update(Vector3.ZERO, Vector3.DOWN, ed._drag_mouse + Vector2(88, 0))
	ed._end_drag(true)
	check(is_equal_approx(ed.map["pieces"][bi]["rot"][1], 45.0), "...rotating snaps to 15 degree steps (%s)" % str(ed.map["pieces"][bi].get("rot")))
	ed.begin("scale")
	ed.set_axis("y")
	ed.drag_update(Vector3.ZERO, Vector3.DOWN, ed._drag_mouse + Vector2(167, 0))
	ed._end_drag(true)
	var bs: Array = ed.map["pieces"][bi]["size"]
	check(is_equal_approx(bs[1], 4.0) and is_equal_approx(bs[0], 4.0), "...resizing one axis (%s)" % str(bs))
	ed.begin("move")
	ed.drag_update(Vector3(20, 30, 20), Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(false)
	check(is_equal_approx(ed.map["pieces"][bi]["pos"][0], 7.5), "...Esc cancels a move")
	# Grabbing with the mouse: the pickle slides over whatever's under the cursor, even up onto the block.
	ed.select(pi)
	await frames(2)   # (the physics world catches up with the resized block)
	ed.grab(Vector3(-3, 30, 2), Vector3.DOWN)
	ed.drag_update(Vector3(-1.2, 30, 6.3), Vector3.DOWN, Vector2.ZERO)
	var gp: Array = ed.map["pieces"][pi]["pos"]
	check(is_equal_approx(gp[0], -1.0) and is_equal_approx(gp[2], 6.5) and absf(gp[1]) < 0.05, "...dragging a piece with the mouse moves it across the ground (%s)" % str(gp))
	var block_top: float = ed.map["pieces"][bi]["pos"][1] + ed.map["pieces"][bi]["size"][1] / 2.0
	ed.drag_update(Vector3(7.5, 30, 4), Vector3.DOWN, Vector2.ZERO)
	gp = ed.map["pieces"][pi]["pos"]
	check(is_equal_approx(gp[1], block_top), "...and up onto a block's roof (%s, roof at %.2f)" % [str(gp), block_top])
	ed._end_drag(true)
	ed.undo()
	check(ed.map["pieces"][pi]["pos"] == [-3.0, 0.0, 2.0], "...and undo puts it back")
	var n_before: int = ed.map["pieces"].size()
	ed.select(bi)
	var di: int = ed.duplicate_selected()
	check(di == n_before and ed.map["pieces"].size() == n_before + 1, "...copy")
	ed.select(di)
	ed.delete_selected()
	check(ed.map["pieces"].size() == n_before, "...delete")
	ed.undo()
	check(ed.map["pieces"].size() == n_before + 1, "...undo brings it back")
	ed.redo()
	check(ed.map["pieces"].size() == n_before, "...redo removes it again")
	ed.select(0)
	ed.delete_selected()
	check(ed.map["pieces"].size() == n_before, "...the starts can't be deleted")
	ed.set_value(pi, "pos", Vector3(-3.25, 0, 2.5))
	check(ed.map["pieces"][pi]["pos"] == [-3.25, 0.0, 2.5], "...exact numbers from the panel")
	# Shaped ground (Ted, Dec 2): cut a square out of a block, grow it by painting past its edge, a ragged edge
	var gi: int = ed.place("ground:grass", Vector3(-8, 0, -8))
	ed.select(gi)
	ed.set_view(Vector3(-8, 14, -8), -1.5, 0.0)
	await frames(1)
	var gp0: Array = ed.map["pieces"][gi]["pos"]
	var gtop := float(gp0[1]) + float(ed.map["pieces"][gi]["size"][1])
	ed._set_paint("erase")
	ed._paint_begin(ed.camera.unproject_position(Vector3(gp0[0] - 0.5, gtop, gp0[2] - 0.5)))
	ed._paint_end()
	var gq: Dictionary = ed.map["pieces"][gi]
	check(str(gq.get("cells", "")) == "1111/1011/1111/1111" and float(gq.get("cell", 0.0)) == 1.0, "...Erase squares cuts a square out of a ground block (%s)" % str(gq.get("cells")))
	ed._set_paint("paint")
	ed._paint_begin(ed.camera.unproject_position(Vector3(gp0[0] + 2.5, gtop, gp0[2] + 0.5)))
	ed._paint_end()
	gq = ed.map["pieces"][gi]
	check(is_equal_approx(gq["size"][0], 5.0) and is_equal_approx(gq["pos"][0], gp0[0] + 0.5) and str(gq.get("cells", "")) == "11110/10110/11111/11110",
			"...Paint squares past its edge grows it, the old squares staying put (%s)" % str(gq))
	ed._set_paint("")
	ed.set_value(gi, "edge", 1.0)
	var gnode: Node = ed.nodes[gi]
	check(is_equal_approx(float(ed.map["pieces"][gi].get("edge", 0.0)), 1.0) and gnode.find_children("*", "CollisionShape3D", true, false).size() >= 2,
			"...and a ragged edge (one collision box per rectangle of squares)")
	# Smooth (Ted, Dec 4: "you can still clearly see all the squares"): the outline is rounded off, the block's
	# own corners too, so its corner is bare ground now; it's kept in the map and is one undo
	var corner_held := func() -> bool:
		var n: Node3D = ed.nodes[gi]
		var c := n.global_transform * Vector3(-ed.map["pieces"][gi]["size"][0] * 0.5 + 0.05, 0.1, -ed.map["pieces"][gi]["size"][2] * 0.5 + 0.05)
		for cs in n.find_children("*", "CollisionShape3D", true, false):
			var sh := (cs as CollisionShape3D).shape as BoxShape3D
			var local: Vector3 = (cs as CollisionShape3D).global_transform.affine_inverse() * c
			if absf(local.x) <= sh.size.x * 0.5 and absf(local.z) <= sh.size.z * 0.5:
				return true
		return false
	var held_before: bool = corner_held.call()
	ed.set_value(gi, "smooth", 1.5)
	check(held_before and not corner_held.call() and is_equal_approx(float(load("res://scripts/map_data.gd").clean(ed.map)["pieces"][gi].get("smooth", 0.0)), 1.5),
			"...Smooth rounds the outline off (the block's corner is bare now) and is saved with the map")
	ed.undo()
	check(not ed.map["pieces"][gi].has("smooth") or float(ed.map["pieces"][gi]["smooth"]) == 0.0, "...and Smooth is one undo")
	ed.undo()
	ed.undo()
	check(str(ed.map["pieces"][gi].get("cells", "")) == "1111/1011/1111/1111", "...each stroke is one undo")
	ed.redo()
	ed.redo()
	# (Ted, Dec 3: finer painting. A painted block made finer keeps its shape; coarser is refused; a quick drag
	# leaves no gaps; a round brush cuts its corners off)
	var ones := func(s: String) -> int: return s.count("1")
	var shape0 := str(ed.map["pieces"][gi].get("cells", ""))
	ed._pick_cell(ed.CELL_SIZES.find(0.25))
	var fq: Dictionary = ed.map["pieces"][gi]
	check(float(fq.get("cell", 0.0)) == 0.25 and is_equal_approx(fq["size"][0], 5.0) and ones.call(str(fq["cells"])) == ones.call(shape0) * 16,
			"...Squares 0.25 m on a painted block splits every square (%d -> %d)" % [ones.call(shape0), ones.call(str(fq["cells"]))])
	ed._pick_cell(ed.CELL_SIZES.find(1.0))
	check(float(ed.map["pieces"][gi].get("cell", 0.0)) == 0.25, "...and won't go coarser (that would lose the edges)")
	var gc: Vector3 = MD.vec(ed.map["pieces"][gi]["pos"])
	var n_fine: int = ones.call(str(ed.map["pieces"][gi]["cells"]))
	ed._set_paint("erase")
	ed._brush_slider.value = 1
	ed._paint_begin(ed.camera.unproject_position(Vector3(gc.x - 1.9, gtop, gc.z + 0.6)))   # (squares 2 to 18 of row 10)
	ed._paint_at(ed.camera.unproject_position(Vector3(gc.x + 2.1, gtop, gc.z + 0.6)))
	ed._paint_end()
	var n_line: int = ones.call(str(ed.map["pieces"][gi]["cells"]))
	check(n_fine - n_line == 17, "...a quick drag erases every square along the way (%d of 17)" % (n_fine - n_line))
	ed._brush_slider.value = 5
	ed._paint_begin(ed.camera.unproject_position(Vector3(gc.x - 0.6, gtop, gc.z + 1.3)))   # (square 7 of row 13: all ground round it)
	ed._paint_end()
	var n_round: int = ones.call(str(ed.map["pieces"][gi]["cells"]))
	check(n_line - n_round == 21 and ed._brush_label.text.begins_with("5 squares (1.25 m)"), "...a round brush 5 squares across takes 21 (%d), %s" % [n_line - n_round, ed._brush_label.text])
	ed._brush_slider.value = 1
	ed._set_paint("")
	ed.undo()
	ed.undo()
	ed.undo()
	check(str(ed.map["pieces"][gi].get("cells", "")) == shape0 and float(ed.map["pieces"][gi].get("cell", 0.0)) == 1.0, "...and undo puts the 1 m squares back")
	n_before += 1   # (the shaped block stays: it's saved, opened and played below)
	# Land (Ted, Dec 2): hills under the map, everything built moving up and down with the ground
	var gy0 := float(ed.map["pieces"][gi]["pos"][1])
	ed.set_terrain("highlands")
	await frames(3)
	var gpos: Array = ed.map["pieces"][gi]["pos"]
	var under: float = main.terrain_height(Vector2(gpos[0], gpos[2]))
	check(str(ed.map["terrain"].get("biome", "")) == "highlands" and is_equal_approx(float(gpos[1]), snappedf(gy0 + under, 0.001)), "...Land: highlands under the map, and the pieces ride on it (%.2f m here)" % under)
	var hill := Vector2(-14.0, 13.0)
	var hy: float = main.terrain_height(hill)
	var rq := PhysicsRayQueryParameters3D.create(Vector3(hill.x, 20, hill.y), Vector3(hill.x, -10, hill.y), 1)
	var rh: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(rq)
	check(not rh.is_empty() and absf(rh["position"].y - hy) < 0.12, "...you stand on the hills where they're drawn (%.2f vs %.2f)" % [rh.get("position", Vector3.ZERO).y, hy])
	var tmap: Dictionary = MD.clean(JSON.parse_string(JSON.stringify(ed.map)))
	check(tmap["terrain"] == ed.map["terrain"], "...the land survives saving")
	ed.set_terrain("")
	check(ed.map["terrain"].is_empty() and absf(float(ed.map["pieces"][gi]["pos"][1]) - gy0) < 0.003, "...and Flat puts everything back down")
	# Sculpting by hand (Ted, Dec 2): a flat map becomes land to shape; a raised mound stays walkable and survives a size change
	ed._set_sculpt("raise")
	ed._sculpt_begin(ed.camera.unproject_position(Vector3(-12, 0, -12)))
	check(ed._sculpting and str(ed.map["terrain"].get("biome", "")) == "meadow", "...Sculpt on flat ground: it becomes Meadow land to shape")
	for k in 10:
		Terrain.brush(ed.map["terrain"], ed._sculpt_h, "raise", -12.0, -12.0, 4.0, 0.4)
	ed._sculpt_end()
	await frames(2)
	var top_h: float = main.terrain_height(Vector2(-12, -12))
	check(not ed._sculpting and ed.map["terrain"].get("shaped", false) and top_h > 1.5 and top_h < 4.1, "...Raise builds a mound (%.2f m)" % top_h)
	var th0: PackedFloat32Array = Terrain.unpack(ed.map["terrain"])
	var steep := 0.0
	var tn := int(ed.map["terrain"]["n"])
	for j in tn - 1:
		for i in tn - 1:
			steep = maxf(steep, maxf(absf(th0[j * tn + i + 1] - th0[j * tn + i]), absf(th0[(j + 1) * tn + i] - th0[j * tn + i])) / float(ed.map["terrain"]["step"]))
	check(steep <= 1.01, "...and no steeper than you can walk up (%.2f)" % steep)
	# (Ted, Dec 2: ground blocks were swallowed by the hills; now they bend over them, the same height above the
	# land everywhere as under their middle, and you walk on what's drawn)
	var dgi: int = ed.place("ground:dirt", Vector3(-11, main.terrain_height(Vector2(-11, -11)), -11))   # (as a click on the land does)
	await frames(1)
	var dgp: Vector3 = MD.vec(ed.map["pieces"][dgi]["pos"])
	var dgs: Vector3 = MD.vec(ed.map["pieces"][dgi]["size"])
	var dgc: float = main.terrain_height(Vector2(dgp.x, dgp.z))
	var off := 0.0
	var rise := 0.0
	for f in [Vector2(-0.3, -0.3), Vector2(0.3, 0.3), Vector2(-0.3, 0.3), Vector2(0.3, -0.3)]:
		var at := Vector2(dgp.x + dgs.x * f.x, dgp.z + dgs.z * f.y)
		var want: float = main.terrain_height(at) + dgp.y - dgc + dgs.y
		var dq := PhysicsRayQueryParameters3D.create(Vector3(at.x, 30, at.y), Vector3(at.x, -10, at.y), 1)
		var dh: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(dq)
		off = maxf(off, 9.0 if dh.is_empty() else absf(dh["position"].y - want))
		var md_was: Dictionary = main.map_data   # (Creative's own map: the game's holds only the ground while building)
		main.map_data = ed.map
		off = maxf(off, absf(main.ground_height(at) - want))
		main.map_data = md_was
		rise = maxf(rise, absf(main.terrain_height(at) - dgc))
	check(rise > 0.3 and off < 0.02, "...a ground block on the mound bends to it: walked on and stood on where it's drawn (land rises %.2f m across it, %.3f m off)" % [rise, off])
	# (Ted, Dec 4: "it places as a flat piece, on top of all the curvature": being moved, it kept the shape of
	# where it started until let go.) Mid-drag, over another part of the mound, it's bent to the land there.
	var drawn_off := func(i: int) -> float:
		var pp: Vector3 = MD.vec(ed.map["pieces"][i]["pos"])
		var ps: Vector3 = MD.vec(ed.map["pieces"][i]["size"])
		var pc: float = main.terrain_height(Vector2(pp.x, pp.z))
		var worst := 0.0
		for f in [Vector2(-0.3, -0.3), Vector2(0.3, 0.3), Vector2(-0.3, 0.3), Vector2(0.3, -0.3)]:
			var at := Vector2(pp.x + ps.x * f.x, pp.z + ps.z * f.y)
			var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, 30, at.y), Vector3(at.x, -10, at.y), 1)
			var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(q)
			worst = maxf(worst, 9.0 if hit.is_empty() else absf(hit["position"].y - (main.terrain_height(at) + pp.y - pc + ps.y)))
		return worst
	ed.select(dgi)
	ed.begin("move")
	ed.set_axis("x")
	ed._bend_next = 0
	ed._drag_t0 = ed._along_axis(dgp, Vector3.RIGHT, Vector3(dgp.x, 30, dgp.z), Vector3.DOWN)
	ed.drag_update(Vector3(dgp.x + 2.5, 30, dgp.z), Vector3.DOWN, Vector2.ZERO)
	await frames(2)
	var mid_off: float = drawn_off.call(dgi)
	check(absf(float(ed.map["pieces"][dgi]["pos"][0]) - dgp.x) > 2.0 and mid_off < 0.02, "...and while it's being moved, it's bent to the land where it is now (%.3f m off)" % mid_off)
	ed._end_drag(false)
	await frames(1)
	ed.select(-1)
	ed.placing = "ground:dirt"
	ed._clear_preview()
	ed._bend_next = 0
	ed._preview = ed._make_node(ed._new_piece("ground:dirt", Vector3.ZERO), -1)   # (made where the land is flat)
	ed._preview_kind = "ground:dirt"
	var flat_h: float = (ed._preview.get_node("GroundBlock/Block") as MeshInstance3D).mesh.get_aabb().size.y if ed._preview.has_node("GroundBlock/Block") else -1.0
	ed._preview_to(ed._new_piece("ground:dirt", Vector3(-11, main.terrain_height(Vector2(-11, -11)), -11)))
	var bent_h: float = (ed._preview.get_node("GroundBlock/Block") as MeshInstance3D).mesh.get_aabb().size.y if ed._preview.has_node("GroundBlock/Block") else -1.0
	ed._clear_preview()
	ed.placing = ""
	check(flat_h > 0.0 and bent_h > flat_h + 0.3, "...and the see-through block shown while placing is bent where the mouse is (%.2f m tall -> %.2f m)" % [flat_h, bent_h])
	ed.select(dgi)
	ed.delete_selected()
	ed.set_setting("size", 24.0)
	check(absf(main.terrain_height(Vector2(-12, -12)) - top_h) < 0.05, "...a bigger map keeps the shape (%.2f)" % main.terrain_height(Vector2(-12, -12)))
	ed.set_setting("size", 20.0)
	ed._set_sculpt("")
	ed.set_terrain("")
	ed.set_setting("size", 20.0)
	check(main.MAP_HALF == 20.0, "...map size changes the walls")
	var saved_path: String = MD.user_path_for("Claude Test Build")
	DirAccess.remove_absolute(saved_path)
	check(ed.save() and FileAccess.file_exists(saved_path) and not ed.dirty, "...saves to your maps folder")
	var listed: bool = MD.list_maps().any(func(e): return e["path"] == saved_path)
	check(listed, "...and shows up in the list of maps")
	var reread: Dictionary = MD.load_file(saved_path)
	check(MD.fingerprint(reread) == MD.fingerprint(ed.map), "...what's saved is exactly what was built")
	ed.new_map()
	check(ed.map["pieces"].size() == 2, "...New starts over")
	check(ed.open(saved_path) and ed.map["name"] == "Claude Test Build" and ed.map["pieces"].size() == n_before, "...and Open brings it back")
	ed.set_view(Vector3(6.0, 9.0, -4.0), -0.4, 1.1)
	ed.test_play()
	await frames(10)
	for k in 5:
		await process_frame   # (standing under the view waits for drawn frames, not physics ones)
	check(main.mode == "practice" and not ed.active() and main.MAP_HALF == 20.0 and main.shrine != null, "...Test play runs a round on it")
	var stood: Vector3 = main.player.global_position
	check(Vector2(stood.x - 6.0, stood.z + 4.0).length() < 0.2 and stood.y < 3.0 and absf(angle_difference(main.player.rotation.y, 1.1)) < 0.05,
			"...starting under where you were looking from, facing the same way (%s)" % stood.snapped(Vector3.ONE * 0.1))
	var test_pickle: bool = main.props.any(func(q): return is_instance_valid(q) and q.get_meta("prop_type") == "pickle" and q.global_position.distance_to(Vector3(-3.25, 0, 2.5)) < 0.1)
	check(test_pickle, "...with the props placed where you put them")
	# (Ted, Dec 14: "When in test mode, please turn off the automated demon-taunting": practice bots stay quiet)
	main._spawn_bot(load("res://scripts/prop_library.gd").CLASSIC.keys()[0], Vector3(9.0, 0.0, 9.0))
	var test_bot = main.round_root.get_child(main.round_root.get_child_count() - 1)
	test_bot._process(30.0)
	check(test_bot.quiet and test_bot._last_taunt == "", "...and a practice demon in a test never taunts")
	test_bot.queue_free()
	main.player.global_position = Vector3(-7.0, 0.1, 5.0)
	main.player.rotation.y = -2.0
	await frames(4)
	var eyes: Vector3 = main.player.camera.global_position
	main.back_to_editor()
	await frames(3)
	check(main.mode == "editor" and ed.active() and ed.map["name"] == "Claude Test Build", "...and back to building")
	check(ed.camera.global_position.distance_to(eyes) < 0.3 and absf(angle_difference(ed._yaw, main.player.camera.global_rotation.y)) < 0.1,
			"...looking from where your eyes were in the test (%s)" % ed.camera.global_position.snapped(Vector3.ONE * 0.1))
	main.editor._try_exit()
	main.editor._try_exit()
	await frames(3)
	check(main.mode == "menu" and not ed.active() and main.round_root == null and main.MAP_HALF == 28.0 and main.player.camera.current, "...leaving goes back to the menu and the Playground (%s %s %s)" % [main.mode, ed.active(), main.MAP_HALF])
	DirAccess.remove_absolute(saved_path)

	# A couple of names get swapped for a better one; everything else is left alone.
	var N = load("res://scripts/net_game.gd")
	var swapped := true
	for n in ["Dick Bubble", "xXDickBubbleXx", "dick bbl"]:
		swapped = swapped and N.better_name(n) in N.BETTER_NAMES
	check(swapped, "the swapped names get a better one")
	var kept := true
	for n in ["Abe", "Dickens", "Bubbles", "Big Bubble", "Benedict", "Müller", "Šárka"]:
		kept = kept and N.better_name(n) == n and N.displayable_name(n) == n
	check(kept, "...normal names are left alone")
	# A still demon in a test round from Creative is never made to taunt (Ted, Dec 14); real rounds: test_still.sh.
	var still_net = N.new()
	still_net.main = main
	still_net.phase = "hunting"
	still_net.test_round = true
	still_net.peers = {1: {"name": "Abe", "role": "demon", "in_round": true, "pos": Vector3(1, 0, 1), "last_taunt": -1000.0}}
	still_net._check_still_demons()
	# A place sent before the host moved you (you were caught) and arriving late is not believed: believing it made your
	# next, true one look like a leap (Dec 20: an honest player "moving too fast").
	var moved := {"role": "angel", "loadout": {"angel": []}, "pos": Vector3(-3.4, 0.0, -16.2)}
	still_net._place(moved, Vector3(0.0, 0.0, -24.0))
	var soon: float = still_net.now() + 1.4
	check(N.from_before_move(moved, Vector3(-3.3, 0.0, -16.4), soon) and N.from_before_move(moved, Vector3(-3.5, 0.0, -15.0), soon + 3.0),
			"moved by the host: a late update from the old place is left out, a slow PC's too")
	check(not N.from_before_move(moved, Vector3(-1.5, 0.0, -24.0), soon) and not N.from_before_move(moved, Vector3(-3.4, 0.0, -16.2), soon + 2.0),
			"...one from the new place counts, and from then on so does walking back")
	moved["pos"] = Vector3(-3.4, 0.0, -16.2)
	still_net._place(moved, Vector3(-2.4, 0.0, -16.2))
	check(not N.from_before_move(moved, Vector3(-3.4, 0.0, -16.2), soon), "...and a short shove is never waited for")
	still_net._place(moved, Vector3(20.0, 0.0, 0.0))
	check(not N.from_before_move(moved, Vector3(-2.4, 0.0, -16.2), still_net.now() + N.MOVED_WAIT + 0.1), "...nor anything for longer than MOVED_WAIT")
	still_net.peers[1]["still_pos"] = Vector3(1, 0, 1)
	still_net.peers[1]["still_since"] = still_net.now() - 999.0
	still_net.peers[1]["still_warned"] = false
	still_net._check_still_demons()
	check(still_net.peers[1]["last_taunt"] == -1000.0 and not (still_net.peers[1] as Dictionary).has("still_pos"), "a still demon in a test round is never forced to taunt")
	still_net.free()

	# ---- Game rules (Ted, Nov 26): Standard / Custom, anything from outside cleaned ----
	var GR = load("res://scripts/game_rules.gd")
	check(GR.is_standard(GR.standard()) and GR.summary(GR.standard()) == "Standard rules", "standard rules read as standard")
	var wild: Dictionary = GR.clean({"gravity": 99, "damage": "lots", "splashes": -4, "powerups": {"heal": false, "bogus": true}, "extra": 1})
	check(wild["gravity"] == 2.0 and wild["damage"] == 1.0 and wild["splashes"] == 0 and not wild.has("extra")
			and not wild["powerups"].has("bogus") and wild["powerups"]["heal"] == false, "rules from outside are clamped and cleaned")
	var keep_rules: Dictionary = GR.current
	GR.current = wild
	check(GR.allowed(["fast_hatred", "heal", "heal", "vanish"]) == ["fast_hatred", "vanish"], "a switched-off power-up never turns up")
	check(GR.summary(wild).begins_with("Custom:"), "custom rules say what's different")
	GR.current = keep_rules
	main.rules_use_custom = false
	check(GR.is_standard(main.active_rules()), "the game plays Standard unless Custom is picked")
	# Nov 27: tabs, and every rule has its control and does something
	var Skills = load("res://scripts/skills.gd")
	var odd: Dictionary = GR.clean({"weather": 99, "still_taunt": 1, "cd_fire": 2.0, "stamina": 3.0})
	check(odd["weather"] == GR.CHOICES["weather"].size() - 1 and odd["still_taunt"] == 10.0 and odd["cd_fire"] == 2.0
			and not odd.has("stamina"), "choice rules and new rules are cleaned too (the old combined stamina rule is gone)")
	var house = main.menu_pages["rules"]   # (the House Rules pages; more of them: test_menu_rules.gd)
	var on_pages := []
	for p in house.PAGES:
		on_pages += house.on_page(p[0])
	var missing: Array = GR.RULES.keys().filter(func(k): return not k in on_pages)
	check(GR.TABS.all(func(t): return house.PAGES.any(func(p): return p[0] == t[0])) and missing.is_empty(),
			"House Rules has the %d pages of rules, and a place for every rule (missing: %s)" % [GR.TABS.size(), missing])
	check(main.menus.Kit.LOOKS["panel"][3] >= 0.94, "...on a solid background")   # (what every panel of the menus has)
	GR.current = GR.clean({"cd_fire": 2.0, "hc_fear": 0.5, "teleport_range": 1.5, "fire_radius": 2.0})
	check(is_equal_approx(Skills.cooldown("fire"), Skills.SKILLS["fire"]["cooldown"] * 2.0)
			and is_equal_approx(Skills.hatred_cost("fear"), Skills.SKILLS["fear"]["hatred"] * 0.5)
			and is_equal_approx(Skills.teleport_range(), Skills.TELEPORT_RANGE * 1.5), "custom rules change skill cooldowns, costs and reach")
	GR.current = keep_rules
	main.rules_use_custom = false
	# Dec 14 (Ted 12): game rules are set where a room is made and in its lobby, never in the main menu; the quests are behind the name plate
	var base_was: String = main.menus.base
	main.menus.open("main")
	check(not "rules" in main.menus.words().to_lower(), "the main menu says nothing of rules")
	main.menus.open("lobby")
	await process_frame
	check(main.net == null or main.net.is_host == (main.menus.button("House rules") != null), "...the lobby has them, for the host")
	main.menus.open("main")
	main.menus.go("custom")
	check(main.menus.press("Change the rules") and main.menus.at("rules"), "...and so has a new room")
	for p in house.PAGES:
		main.menus.press(p[1])
		await process_frame
		check(main.menus.visible and main.menus.at("rules") and main.menus._page.find_children("Set_*", "", true, false).size() >= 3, "...%s" % p[1])
	main.menus.back()
	check(main.menus.visible and main.menus.at("custom"), "...closed: back where they were opened")
	main.menus.jump(0)
	var size_was := root.size
	root.size = Vector2i(1920, 1080)   # (without a screen the window is 64 pixels wide)
	await process_frame
	var plate: BaseButton = main.menus.find_child("Plate", true, false)
	plate.pressed.emit()
	for i in 3:
		await process_frame
	var qp: Array = main.menus.find_children("QuestPanel", "", true, false).filter(func(q): return q.is_visible_in_tree())
	check(qp.size() == 1 and root.get_visible_rect().encloses(qp[0].get_global_rect()), "the quests are behind the name plate, all of them on the screen (%s in %s)" % [qp.map(func(q): return q.get_global_rect()), root.get_visible_rect()])
	main.menus.back()
	await frames(2)
	check(main.menus.at("main") and not is_instance_valid(qp[0]), "...and go with the page")
	root.size = size_was
	if base_was == "":
		main.menus.close()

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures else 0)
