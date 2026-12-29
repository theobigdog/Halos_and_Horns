# Draws Settings & Controls (scripts/settings_screen.gd) into pictures, hidden and silent, at any size.
#   powershell -File tools\render_hidden.ps1 -s res://tools/settings_view.gd '--' --size=1920x1080 --out=C:/x/s
#        -> C:/x/s_1920x1080_graphics.png ... one for every page
#   '--size=1280x720,3440x1440,1920x1080@2.5'   several sizes ("@2.5": that much bigger a text size)
#   '--pages=angel,both'        only these; "+wait" a key waiting for its press, "+ask" a key that is in use, "+changed" some
#                               keys changed and one lost, "+armed" the reset clicked once:  '--pages=angel+ask,both+changed'
#   --code=KX4PZ                as if in a room
#   --game --places=menu,creative   in the real game instead (a minute to start), over what is open there. It shows this PC's
#                               player name and maybe a room's code: never hand one on uncut
extends SceneTree

const Keybinds = preload("res://scripts/keybinds.gd")


class StandIn extends RefCounted:   # (what main.gd has of the settings, with nothing behind it)
	func graphics_wait() -> bool:
		return false

	var values := {"graphics": 2, "graphics_auto": false, "render_scale": 1.0, "fullscreen": false, "show_fps": false, "music": 0.6, "sound": 1.0,
			"tutorial_voice": true, "ui_scale": 1.0, "chat_size": 22, "mouse_speed": 1.0, "invert_look": false, "shared_maps": ""}
	var code := ""

	func setting(id: String) -> Variant:
		return values[id]

	func set_setting(id: String, value: Variant) -> void:
		values[id] = value

	func room_code() -> String:
		return code

	func open_report() -> void:   # (without it "Save a report" has no button)
		pass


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
	Keybinds.setup({})
	if _arg("game", "") != "":
		await _in_game()
	else:
		for want in _arg("size", "1920x1080").split(","):
			var px := Vector2i(int(want.get_slice("x", 0)), int(want.get_slice("x", 1).get_slice("@", 0)))
			var ui := float(want.get_slice("@", 1)) if "@" in want else 1.0
			var vp := SubViewport.new()
			vp.disable_3d = true
			vp.size = px
			vp.size_2d_override = Vector2i(Vector2(px) / ui)
			vp.size_2d_override_stretch = true
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			root.add_child(vp)
			var back := ColorRect.new()   # (something to lie over)
			back.color = Color(0.45, 0.5, 0.42)
			back.set_anchors_preset(Control.PRESET_FULL_RECT)
			vp.add_child(back)
			var game := StandIn.new()
			game.values["ui_scale"] = ui
			game.code = _arg("code", "")
			for page in _arg("pages", ",".join(load("res://scripts/settings_pages.gd").ids())).split(","):
				await _page(vp, game, page, "%s_%s_%s.png" % [_arg("out", "settings"), want.replace("@", "_ui").replace(".", "_"), page.replace("+", "_")])
			vp.queue_free()
	OS.kill(OS.get_process_id())


func _page(vp: SubViewport, game: Object, page: String, path: String) -> void:
	Keybinds.setup({})
	var s = load("res://scripts/settings_screen.gd").open(vp, game, page.get_slice("+", 0))
	var first: String = s._page_keys(s.page)[0] if not s._page_keys(s.page).is_empty() else ""
	if "+wait" in page:
		s.bind_key(first)
	elif "+ask" in page:
		s._pressed_for(first, Keybinds.code_for("jump") if first != "jump" else Keybinds.code_for("sneak"))
	elif "+changed" in page:
		Keybinds.bind(first, "key:%d" % KEY_V)
		Keybinds.bind(s._page_keys(s.page)[1], "")
		s.refresh()
	elif "+armed" in page:
		Keybinds.bind("sneak", "key:%d" % KEY_V)
		game.values["graphics"] = 3
		s._reset_clicked("page")
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(path)
	print("%s  %s" % [path.get_file(), overflow(s)])
	s.free()


# What lies on something else in the list on the left: its pages, "Save a report", the room's code, Done.
static func overlaps(s: Control) -> String:
	var there: Array = s._all.get_children().filter(func(c): return (c is Button or c is Panel) and c.is_visible_in_tree() and c.get_global_rect().size.x < s.NAV.size.x * s.k * 1.2)   # (not the frame)
	var bad := []
	for i in there.size():
		for j in i:
			if there[i].get_global_rect().intersects(there[j].get_global_rect()):
				bad.append("%s on %s" % [_called(there[i]), _called(there[j])])
	return "; ".join(bad)


static func _called(c: Control) -> String:
	var words: Array = [c.text] if c is Button and c.text != "" else c.find_children("*", "Label", true, false).map(func(l): return l.text)
	return "\"%s\"" % " ".join(words)


# What doesn't fit where it was put: writing longer than its place, anything past the screen's edge.
static func overflow(s: Control) -> String:
	var bad := []
	var all := Rect2(Vector2.ZERO, s.size).grow(1.0)
	for c: Control in s.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree():
			continue
		if not all.encloses(c.get_global_rect()):
			bad.append("%s past the screen" % (c.get("text") if "text" in c else c.get_class()))
		if c is Label and not c.clip_text and c.text != "":
			var holder: Control = c.get_parent()
			var over: Vector2 = c.get_global_rect().end - (holder.get_global_rect().end + Vector2(1, 1))
			if over.x > 0.0 or over.y > 0.0 or c.get_line_count() > c.get_visible_line_count():
				bad.append("\"%s\" sticks out" % c.text)
		if c is VBoxContainer and c.get_combined_minimum_size().y > c.get_parent().size.y + 1.0:
			bad.append("\"%s\" is too tall for its row" % c.get_child(0).text)
		if c is Button and c.text != "":
			var room: float = c.size.x - c.get_theme_stylebox("normal").get_minimum_size().x
			if c.get_theme_font("font").get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x > room + 0.5:
				bad.append("the button \"%s\" is cut short" % c.text)
	return "all fits" if bad.is_empty() else "DOESN'T FIT: " + "; ".join(bad)


func _in_game() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main.booted:
		await process_frame
	if main._offer != null and main._offer.visible:
		main._answer_offer(false)
	main.close_tutorial()
	await create_timer(1.5).timeout   # (the title screen fades in)
	for place in _arg("places", "menu").split(","):
		if place == "creative":
			main.open_editor()
			await create_timer(3.0).timeout
		for want in _arg("size", "1920x1080").split(","):
			root.size = Vector2i(int(want.get_slice("x", 0)), int(want.get_slice("x", 1)))
			await create_timer(0.4).timeout
			var t := Time.get_ticks_usec()
			if place == "creative":
				main.open_settings_from_editor()
			else:
				main.open_settings()
			var took := (Time.get_ticks_usec() - t) / 1000.0
			t = Time.get_ticks_usec()
			await process_frame
			await process_frame
			print("%s: made in %.0f ms, first pictures after %.0f ms more" % [place, took, (Time.get_ticks_usec() - t) / 1000.0])
			for page in _arg("pages", "graphics").split(","):
				main.settings_screen.go(page)
				for i in 8:
					await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s_%s_%s_%s.png" % [_arg("out", "settings"), want, place, page])
			main.close_settings()
			await process_frame
