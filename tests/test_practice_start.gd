# Practice, as an angel or a demon: the hunt is on at once (Dec 25: there was a 30 s countdown with nothing to wait for).
# A Creative test keeps its 3 s, an online round its countdown.
#   godot --headless -s res://tests/test_practice_start.gd [-- --port=47866]
extends "res://tests/test_seen_online.gd"

const BuiltIn = preload("res://scripts/map_data.gd")
const LATE := 0.8      # s: the dark is gone (main.EYES_SHUT + EYES_OPEN)
const Belt = preload("res://scripts/conveyor_belt.gd")


func _initialize() -> void:
	port = 47866
	super()


func seconds(s: float) -> void:
	for i in int(ceil(s * Engine.physics_ticks_per_second)):
		await physics_frame


func _run() -> void:
	await _angel()
	await _demon()
	await _creative()
	await _maps()
	await _online()
	print("\n%s: %d passed, %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", passes, failures])
	for g in guests:
		g.net.leave()
	quit(1 if failures > 0 else 0)


func _angel() -> void:
	main.role = "angel"
	main.start_practice()
	var p = main.player
	check(main.state == main.State.HUNTING and not p.frozen and not main.blind_rect.visible, "an angel in Practice: hunting, free and not blindfolded from the first moment")
	check(is_instance_valid(main._eyes) and main._eyes.color.a == 1.0, "...it opens out of the dark")
	var bots: Array = main.demon_targets()
	check(bots.size() == main.BOT_COUNT and main.bots_left == main.BOT_COUNT, "...with its %d demons" % main.BOT_COUNT)
	var stood := bots.map(func(b): return b.global_position)
	check(bots.all(func(b): return b.visual != null and b.visual.is_inside_tree() and b.global_position != Vector3.ZERO and b.global_position.distance_to(p.global_position) > 4.0), "......each a prop already, away from the start")
	await process_frame
	await process_frame
	check(not main.waiting_game.visible and main.relics.visible and main.status_label.visible, "...no Whack-an-Imp, the gauges and the clock are there")
	check("Hunting" in main.status_label.text and "Demons left: %d" % main.BOT_COUNT in main.status_label.text and main.time_left > main.HUNT_TIME - 1.0, "...the clock runs from the whole hunt (%s)" % main.status_label.text)
	check("Find the %d demons" % main.BOT_COUNT in main.center_label.text, "...and says what to do (%s)" % main.center_label.text)
	check(main.music._want == main.round_theme, "...to the hunt's music")
	await seconds(LATE + 0.2)
	check(not is_instance_valid(main._eyes), "...the dark is gone after %.1f s" % LATE)
	var went := range(bots.size()).map(func(i): return snappedf(bots[i].global_position.distance_to(stood[i]), 0.01))
	check(went.max() < 0.05, "...and no demon has moved from its place meanwhile %s" % [went])
	main.start_round()
	p.loadout["angel"] = ["dash", "vacuum"]
	check(p.try_throw() and p.use_skill(0), "...throwing and skills work at once")
	for i in 3:
		main.start_round()
	check(main.state == main.State.HUNTING and main.get_node(main.blind_rect.get_parent().get_path()).get_children().filter(func(c): return c is ColorRect and c.color.is_equal_approx(main.blind_rect.color) and c != main.blind_rect).size() == 1, "...started over three times in one go: one dark, not three")
	await seconds(LATE + 0.2)
	main.time_left = 0.01
	await seconds(0.2)
	check(main.state == main.State.ENDED, "...and it ends as ever")


func _demon() -> void:
	main.role = "demon"
	main.start_round()
	var p = main.player
	check(main.state == main.State.HUNTING and not p.frozen and not main.blind_rect.visible, "a demon in Practice: the hunt is on from the first moment")
	check(is_instance_valid(main._eyes) and main._eyes.color.a == 1.0, "...it opens out of the dark")
	await process_frame
	await process_frame
	check(not main.waiting_game.visible and main.relics.visible and main.status_label.visible, "...the gauges and the clock are there")
	check("Hunting" in main.status_label.text and main.time_left > main.HUNT_TIME - 1.0, "...the clock runs from the whole hunt (%s)" % main.status_label.text)
	check("Demon sandbox" in main.center_label.text, "...and says what to do (%s)" % main.center_label.text)
	check(main.music._want == main.round_theme, "...to the hunt's music")
	var prop: Node3D = null
	for q in main.props:
		if q.is_in_group("prop") and not q.get_meta("no_possess", false) and (prop == null or q.global_position.distance_to(p.global_position) < prop.global_position.distance_to(p.global_position)):
			prop = q
	p.teleport_to(prop.global_position + Vector3(0, 2.0, 0))
	main._authority_possess(p, 0, prop.get_meta("prop_index"))
	check(p.possessed_type == prop.get_meta("prop_type"), "...a prop can be possessed at once (%s)" % p.possessed_type)
	await seconds(LATE + 0.2)
	check(not is_instance_valid(main._eyes), "...the dark is gone after %.1f s" % LATE)
	main.time_left = 0.01
	await seconds(0.2)
	check(main.state == main.State.ENDED, "...and it ends as ever (%s)" % main.center_label.text.get_slice("\n", 0))
	main.role = "angel"      # (as F2 does)
	main.start_round()
	check(main.state == main.State.HUNTING and not main.player.frozen, "switched to the angels: hunting at once")


func _creative() -> void:
	main._show_menu("")
	main.open_editor()
	await seconds(0.3)
	main.editor.test_role = "angel"
	main.editor.test_play()
	await seconds(0.2)
	check(main.editor.testing and main.role == "angel" and main.state == main.State.HIDING and main.time_left <= 3.0 and main.blind_rect.visible and main.player.frozen, "a Creative test as an angel keeps its 3 s")
	main.back_to_editor()
	await seconds(0.2)
	main.editor.test_role = "demon"
	main.editor.test_play()
	await seconds(0.2)
	check(main.editor.testing and main.role == "demon" and main.state == main.State.HIDING and main.time_left <= 3.0 and main.time_left > 2.0 and not main.player.frozen, "...and as a demon (%.1f s left)" % main.time_left)
	main.back_to_editor()
	await seconds(0.2)
	main._show_menu("")
	await seconds(0.2)


# Does a conveyor belt carry this prop right now?
func _on_belt(prop: Node) -> bool:
	return get_nodes_in_group("rides").any(func(r: Node) -> bool: return r.path != null and r.path.get_script() == Belt \
			and r._riders.has(prop.get_instance_id()) and not r._no_longer_rides(prop))


# How much still falls into place once an angel can see, on every map that comes with the game. (What a belt carries the whole while goes along
# with it, as it should: of that only up and down counts.)
func _maps(paths: Array = BuiltIn.BUILT_IN) -> void:
	for path: String in paths:
		main.load_map(BuiltIn.load_file(path), path)
		main.role = "angel"
		main.start_practice()
		await seconds(LATE)
		var at := {}
		for prop in main.props:
			if is_instance_valid(prop):
				at[prop] = prop.global_position
		var carried: Array = at.keys().filter(_on_belt)
		await seconds(5.5)
		carried = carried.filter(func(prop) -> bool: return is_instance_valid(prop) and _on_belt(prop))
		var moved := []
		for prop in at:
			if not is_instance_valid(prop):
				continue
			var way: Vector3 = prop.global_position - at[prop]
			if prop in carried:
				way = Vector3(0, way.y, 0)
			if way.length() > 0.05:
				moved.append("%s %.2f m" % [prop.get_meta("prop_type"), way.length()])
		print("      %s: %d of %d props move after the dark is gone %s, %d more ride a belt" % [path.get_file(), moved.size(), at.size(), moved.slice(0, 6), carried.size()])
		check(moved.size() <= 2, "%s: what stood in the air is down before the angel sees it (%d still moving)" % [path.get_file(), moved.size()])
	main._show_menu("")
	await seconds(0.2)


func _online() -> void:
	main.port_edit.text = str(port)
	main.name_edit.text = "Abe"
	main._on_host_pressed()
	net = main.net
	net.hide_time = 4.0
	main._times_given = true
	net.set_next_round(false, 30.0)
	var ben: Guest = await join("Ben")
	net.forced_roles = {"Abe": "angel", "Ben": "demon"}
	net.start_round()
	await seconds(0.5)   # (by the game's clock, as the time that is left: half a real second can be two of its own)
	check(main.state == main.State.HIDING and main.player.frozen and main.blind_rect.visible and main.time_left > 2.0, "online an angel still waits blindfolded (%.1f s left)" % main.time_left)
	check(await wait_for(func(): return main.state == main.State.HUNTING, 6.0) and not main.player.frozen and not main.blind_rect.visible and ben != null, "...till the time is up")
