# Draws the Tutorial's screen (scripts/tutorial_screen.gd) into pictures, hidden and silent, at any size.
#   powershell -File tools\render_hidden.ps1 -s res://tools/tutorial_screen_view.gd '--' --size=1920x1080 '--start=leap:3.9,round_demon' --out=C:/x/s
#        -> C:/x/s_1920x1080_leap.png ...  ("leap:3.9": 3.9 seconds into its clip; 1.5 if not said)
#   --size=1280x720,1920x1080@1.5   several sizes, one after the other, each with all of --start ("@1.5": the interface
#                               that much bigger, as in Settings)
#   --voice                     as if every card had a recording (so its button is there)
#   --skills=dash,leap/fly,fire what the player has picked, angel/demon
#   --walk                      steps through both teams' cards with the arrow keys instead, at each --size, and says what
#                               doesn't fit and whether anything is left behind (this works with --headless too)
extends SceneTree


func _initialize() -> void:
	_go.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.trim_prefix("--" + name + "=")
		if a == "--" + name:
			return "1"
	return def


func _go() -> void:
	load("res://scripts/keybinds.gd").setup({})
	var q := int(_arg("quality", "2"))
	load("res://scripts/graphics.gd").quality = q
	load("res://scripts/effects.gd").quality = q
	var picked := _arg("skills", "dash,cherub/possess,fly").split("/")
	var settings := {"skills": {"angel": Array(picked[0].split(",")), "demon": Array(picked[1].split(","))}, "voice": true}
	for size in _arg("size", "1920x1080").split(","):
		if _arg("walk", "") != "":
			await _walk(size, settings)
			continue
		for start in _arg("start", "round_angel").split(","):
			await _picture(size, start.get_slice(":", 0), float(start.get_slice(":", 1)) if ":" in start else 1.5, settings)
	OS.kill(OS.get_process_id())


# "1920x1080" or "1920x1080@1.5"
func _window(want: String) -> SubViewport:
	var size := Vector2i(int(want.get_slice("x", 0)), int(want.get_slice("x", 1).get_slice("@", 0)))
	var vp := SubViewport.new()
	vp.disable_3d = true
	vp.size = size
	if "@" in want:
		var ui := float(want.get_slice("@", 1))
		vp.size_2d_override = Vector2i(Vector2(size) / ui)
		vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	return vp


func _picture(size: String, start: String, at: float, settings: Dictionary) -> void:
	var vp := _window(size)
	var s = load("res://scripts/tutorial_screen.gd").open(vp, start, settings)
	await process_frame
	var card = s.card
	if _arg("voice", "") != "" and card._voice_button != null:
		card._voice_button.visible = true
	if card.stage != null:
		card.view.render_target_update_mode = SubViewport.UPDATE_ALWAYS   # (nobody sees this viewport, so WHEN_VISIBLE never would)
		while not card.stage.ready_to_play:
			await process_frame
		while card.stage.t < at:
			await process_frame
	else:
		await create_timer(0.5).timeout
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := "%s_%s_%s.png" % [_arg("out", "screen"), size.replace("@", "_ui").replace(".", "_"), start]
	vp.get_texture().get_image().save_png(path)
	print("%s k %.3f, card to %s of %s, clip drawn at %s" % [path.get_file(), s.k, card.position + card.size, s.size, card.view.size if card.view != null else "-"])
	s.close()
	vp.queue_free()
	await process_frame


# Through every card by the arrow keys, as a player would.
func _walk(size: String, settings: Dictionary) -> void:
	var vp := _window(size)
	var s = load("res://scripts/tutorial_screen.gd").open(vp, "", settings)
	var told := []
	s.closed.connect(func(): told.append("closed"))
	s.voice_changed.connect(func(on): told.append("voice %s" % on))
	var seen := []
	for team in ["angel", "demon"]:
		s.turn_to(team)
		for i in 20:
			await create_timer(0.3).timeout
			if s.id in seen:
				break
			seen.append(s.id)
			var end: Vector2 = s.card.position + s.card.size
			var need: Vector2 = s.card.get_combined_minimum_size()
			var list: Control = s._rows[s.id].get_parent()
			var y := 0.0
			for row in list.get_children():
				if row.position.y < y or row.position.y + row.size.y > list.size.y - 2.0:
					print("DOESN'T FIT: in the list, %s of %s" % [row.get_rect(), list.size])
				y = row.position.y + row.size.y
			if end.y > s.size.y - 2.0 or end.x > s.size.x or need.x > s.card.size.x + 1.0:
				print("DOESN'T FIT: %s ends at %s of %s, needs %s" % [s.id, end, s.size, need])
			told.append("%s %.0f/%d" % [s.id, s.card.size.y / s.k, s.card.slot])
			_press(vp, KEY_RIGHT)
	print(size)
	print("%d cards seen (how high of %.0f / on which key): %s" % [seen.size(), s.DESIGN.y, ", ".join(told)])
	told.clear()
	s.turn_to("angel")
	s.go("round_angel")
	for i in 6:
		_press(vp, KEY_RIGHT)      # (leafing fast: only the last one is made)
		await process_frame
	print("leafing: at %s, card %s" % [s.id, s.card])
	await create_timer(0.6).timeout
	print("...then card %s, %d cards there" % [s.card.id, s._all.get_children().filter(func(c): return "stage" in c).size()])
	if s.card._voice_button != null:
		s.card._voice_button.pressed.emit()
	_press(vp, KEY_ESCAPE)
	await process_frame
	await process_frame
	print("told: %s, gone: %s, left in the window: %d" % [told, not is_instance_valid(s), vp.get_child_count()])
	vp.queue_free()


func _press(vp: SubViewport, key: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.physical_keycode = key
	e.pressed = true
	vp.push_input(e)
