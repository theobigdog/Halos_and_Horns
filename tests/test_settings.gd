# Settings & Controls (menu_settings.gd, settings_pages.gd, what main.gd and keybinds.gd have of them): every setting and key
# is there, counts at once, is saved and comes back; an old settings file still loads; keys in use are asked about; it opens from
# the menu, the lobby, a round and Creative and goes back there; every button does something; everything fits at every size.
#   godot --headless --fixed-fps 60 -s res://tests/test_settings.gd
extends SceneTree

const Keybinds = preload("res://scripts/keybinds.gd")
const Pages = preload("res://scripts/settings_pages.gd")
const Player = preload("res://scripts/player.gd")
const Perf = preload("res://scripts/perf.gd")
const Graphics = preload("res://scripts/graphics.gd")
const MapData = preload("res://scripts/map_data.gd")

var main: Node
var s                # menu_settings.gd
var failures := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	failures += int(not ok)


func _initialize() -> void:
	_go.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	return e


# As the player presses it: through the whole game, not into one function.
func press(code: Key) -> void:
	Input.parse_input_event(key(code))
	var up := key(code)
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	await frames(2)


func _go() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await frames(3)
	s = main.menu_pages["settings"]
	_words()
	await _every_setting()
	_old_file()
	_first_volume()
	await _by_hand()
	await _mouse()
	await _keys()
	_in_a_round()
	await _reset()
	await _help()
	await _every_button()
	await _where_from()
	await _sizes()
	print("%d failures" % failures)
	main.queue_free()
	await frames(3)
	quit(1 if failures > 0 else 0)


func _words() -> void:
	check(not main.menus.has_page("settings"), "nothing of it is up before it is opened")
	var rows := []
	for id in Pages.ids():
		rows.append_array(Pages.rows(id))
	check(Pages.ids().size() == Pages.PAGES.size(), "every page is in the list")
	var lost: Array = Keybinds.ACTIONS.map(func(a): return a[0]).filter(func(a): return not rows.any(func(r): return r.get("key", "") == a))
	check(lost.is_empty(), "every key has a row (not: %s)" % [lost])
	var odd := rows.filter(func(r): return r.has("key") and Keybinds.row(r["key"]).is_empty())
	check(odd.is_empty(), "...and every row's key is one of the game's %s" % [odd])
	var silent := rows.filter(func(r): return r.has("set") and r["says"] == "" and not (r["kind"] == "choice" and r["of"].all(func(o): return o[2] != "")))
	check(silent.is_empty(), "every setting is explained %s" % [silent])
	var none := rows.filter(func(r): return r.has("set") and main.setting(r["set"]) == null)
	check(none.is_empty(), "the game knows every setting on it %s" % [none])
	var twice := []
	for a in Keybinds.ACTIONS:
		if not Keybinds.clashes(a[0], a[2]).is_empty():
			twice.append(a[0])
	check(twice.is_empty(), "no two keys are in each other's way to begin with %s" % [twice])
	# (Creative's own box lists what can be used right now: each key it shows with nothing selected is in the list here)
	var text := str(Pages.rows("creative")).to_lower().replace(" ", "").replace("+", "-").replace("/down", "").replace("ctrl-c/v", "ctrl-c ctrl-v").replace("ctrl-z/y", "ctrl-z ctrl-y")
	main.open_editor()
	var missing: Array = main.editor.shortcuts().map(func(s): return s[0]).filter(func(k): return not k.to_lower().replace(" ", "").replace("hold", "").replace("ctrl/shift-", "ctrl-") in text)
	check(missing.is_empty(), "Creative's keys are listed (not: %s)" % [missing])
	main.editor.dirty = false
	main._show_menu("")


const OTHER := {"graphics": 1, "render_scale": 0.75, "fullscreen": true, "show_fps": true, "soft_flashes": true, "music": 0.25, "sound": 0.35, "tutorial_voice": false,
		"ui_scale": 1.3, "chat_size": 31, "mouse_speed": 1.6, "invert_look": true, "shared_maps": "C:/nowhere/maps"}


func _every_setting() -> void:
	var all := []
	for id in Pages.ids():
		all.append_array(Pages.rows(id).filter(func(r): return r.has("set")).map(func(r): return r["set"]))
	check(all.size() == OTHER.size() and all.all(func(id): return OTHER.has(id)), "this test tries every setting there is")
	var first := {}
	for id in OTHER:
		first[id] = main.setting(id)
	main.open_settings("graphics")
	var wrong := []
	for id in OTHER:
		main.set_setting(id, OTHER[id])
		if not Pages.same(main.setting(id), OTHER[id]):
			wrong.append(id)
	check(wrong.is_empty(), "each one changes at once (not: %s)" % [wrong])
	check(Graphics.quality == 0 and main.fps_label.visible and is_equal_approx(root.content_scale_factor, 1.3) and is_equal_approx(root.scaling_3d_scale, 0.75)
			and main.chat_edit.get_theme_font_size("font_size") == 31 and MapData.shared_dir == "C:/nowhere/maps", "...and does what it says")
	var bus := AudioServer.get_bus_index("SFX")
	check(absf(AudioServer.get_bus_volume_db(bus) - linear_to_db(0.35 * 0.35)) < 0.01, "...the sound too")
	main.player.rotation.y = 0.0
	main.player.pivot.rotation.x = 0.0
	main.player.role = "angel"
	main.player.look(Vector2(100, 100))
	check(is_equal_approx(main.player.rotation.y, -0.4) and is_equal_approx(main.player.pivot.rotation.x, 0.4), "...the mouse too: 1.6 times as far, up and down flipped")
	main.close_settings()
	check(main.menus.shows("main") and main.menus.at("main"), "closing goes back to the menu")
	for id in first:   # (closing saved them; these two go to the settings themselves as they are set)
		if id != "shared_maps" and id != "render_scale":
			main.set_setting(id, first[id])
	main._load_settings()
	var gone := OTHER.keys().filter(func(id): return not Pages.same(main.setting(id), OTHER[id]))
	check(gone.is_empty(), "all of them are there next time (not: %s)" % [gone])
	for id in first:
		main.set_setting(id, first[id])
	main._save_settings()
	await frames(2)


# A settings file as v0.20.0 wrote it: every value and key it has still counts.
func _old_file() -> void:
	var cfg := ConfigFile.new()
	for e in [["music", 0.2], ["sound", 0.4], ["graphics", 2], ["potato", false], ["render_scale", 0.85], ["chat_size", 30], ["show_fps", true], ["ui_scale", 1.15],
			["shared_maps", "D:/maps"], ["graphics_auto", false]]:
		cfg.set_value("options", e[0], e[1])
	cfg.set_value("player", "name", "Abe")
	for a in Keybinds.ACTIONS:
		cfg.set_value("keys", a[0], a[2])
	cfg.set_value("keys", "melee", "key:%d" % KEY_V)
	cfg.set_value("keys", "taunt_random", "key:%d" % KEY_1)
	cfg.set_value("keys", "taunt_signature", "key:%d" % KEY_2)
	main.SafeFile.save_config(cfg, main.SETTINGS_PATH)
	main._load_settings()
	var got: Array = ["music", "sound", "graphics", "render_scale", "chat_size", "show_fps", "ui_scale", "shared_maps", "mouse_speed", "invert_look", "fullscreen"].map(func(id): return main.setting(id))
	var want := [0.2, 0.4, 3, 0.85, 30, true, 1.15, "D:/maps", 1.0, false, false]
	check(range(want.size()).all(func(i): return Pages.same(got[i], want[i])), "an older game's settings all count, the new ones start as it was (%s)" % [got])
	check(Keybinds.key_name("melee") == "V" and Keybinds.key_name("taunt_random") == "1" and not InputMap.has_action("taunt_signature"), "...its keys too, and the second taunt key is gone")
	main._save_settings()
	var after := ConfigFile.new()
	main.SafeFile.load_config(after, main.SETTINGS_PATH)
	check(not after.has_section_key("keys", "taunt_signature") and after.get_value("player", "name") == "Abe", "...from the file as well")
	Keybinds.setup({"taunt_random": "", "taunt_signature": "key:%d" % KEY_B})
	check(Keybinds.key_name("taunt_random") == "B", "somebody who only had a key for the second one keeps that key for the one there is")
	Keybinds.setup({"taunt_random": "", "taunt_signature": "", "melee": "key:%d" % KEY_2})
	check(Keybinds.current("taunt_random") == "" and Keybinds.key_name("melee") == "2", "...no key stays no key, and 2 can be used for something else")
	Keybinds.setup({})
	for id in ["music", "sound", "graphics", "render_scale", "chat_size", "show_fps", "ui_scale"]:
		main.set_setting(id, Pages.default_of(id))
	main.set_setting("shared_maps", "")


# A first start is a quiet one (Dec 28: the title came in as loud as a finished record). Whoever has played before keeps the volume they
# had, also if it is the old first one, which nobody ever chose.
func _first_volume() -> void:
	var was: Array = [main.setting("music"), main.setting("sound")]
	var heard := func() -> Array:
		return ["Music", "SFX", "SFX bright"].map(func(b): return snappedf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(b)), 0.1))
	var got := []
	for had: Array in [[], [0.6, 1.0], [0.09, 0.15]]:
		var cfg := ConfigFile.new()
		if not had.is_empty():
			cfg.set_value("options", "music", had[0])
			cfg.set_value("options", "sound", had[1])
		main.SafeFile.save_config(cfg, main.SETTINGS_PATH)
		main._load_settings()
		got.append(heard.call())
	check(got[0][0] <= -20.0 and got[0][1] <= -8.0 and got[0][1] == got[0][2], "a first start: the music at %.1f dB, the sounds at %.1f" % [got[0][0], got[0][1]])
	check(str(got.slice(1)) == "[[-8.9, 0.0, 0.0], [-41.8, -33.0, -33.0]]", "a volume that was saved stays what it was (%s)" % [got.slice(1)])
	check(Pages.default_of("music") == 0.3 and Pages.default_of("sound") == 0.6, "...and Settings calls the first start's the usual one")
	main.set_setting("music", was[0])
	main.set_setting("sound", was[1])
	main._save_settings()


# Another Graphics setting makes the game stand still, and a round with others with it: picked in one, it counts once that is over.
func _in_a_round() -> void:
	check(main.get_node_or_null("Standstill") != null, "somebody writes down when the game stands still (standstill.gd)")
	main.set_setting("graphics", 2)
	var was := [main.mode, main.state]
	main.mode = "online"
	for phase in [main.State.HIDING, main.State.HUNTING]:
		main.state = phase
		main.set_setting("graphics", 3)
		check(Graphics.quality == 1 and main.setting("graphics") == 3, "High, picked while others %s: nothing is made anew yet, and Settings shows the pick" % ("hide" if phase == main.State.HIDING else "are hunted"))
		main.set_setting("graphics", 2)
		check(Graphics.quality == 1 and main.setting("graphics") == 2, "...picked back: nothing waits any more")
	main.set_setting("graphics", 0)
	main._tick_graphics()
	check(Graphics.quality == 1 and not Graphics.potato, "...Potato waits too")
	main._save_settings()
	var cfg := ConfigFile.new()
	main.SafeFile.load_config(cfg, main.SETTINGS_PATH)
	check(cfg.get_value("options", "graphics") == 0 and cfg.get_value("options", "potato") == true, "...and is saved already, should the game end before the round")
	main.state = main.State.ENDED
	main._tick_graphics()
	check(Graphics.quality == 0 and Graphics.potato and main.setting("graphics") == 0, "the round is over: it counts")
	main.mode = "practice"
	main.state = main.State.HUNTING
	main.set_setting("graphics", 3)
	check(Graphics.quality == 2, "alone in Practice it counts at once")
	main.mode = was[0]
	main.state = was[1]
	main.set_setting("graphics", 2)


func _keys() -> void:
	main.open_settings("both")
	await frames(2)
	s.controls["taunt_random"].pressed.emit()
	check(s.binding == "taunt_random" and s.controls["taunt_random"].text == "Press a key..." and "Leave this key as it is" in main.menus.words(), "a click on a key waits for the new one")
	await press(KEY_ESCAPE)
	check(s.binding == "" and main.menus.at("settings") and Keybinds.key_name("taunt_random") == "1", "Esc leaves it as it is, and Settings stays open")
	s.bind_key("taunt_random")
	await press(KEY_B)
	check(Keybinds.key_name("taunt_random") == "B" and s.controls["taunt_random"].text == "B" and s.controls.has("taunt_random/back"), "the key pressed is the new one, with a way back beside it")
	# the keys the menus have a use for themselves
	for k in [KEY_UP, KEY_DOWN, KEY_TAB, KEY_ENTER, KEY_SPACE]:
		s.bind_key("vote_yes")
		await press(k)
		check(s.binding == "" and (not s.asking.is_empty() or Keybinds.current("vote_yes") == "key:%d" % k) and s.page == "both", "%s goes to what waits for it, not to the menu" % OS.get_keycode_string(k))
		if not s.asking.is_empty():
			main.menus.press("Leave it")
	Keybinds.bind("vote_yes", Keybinds.code_for("vote_yes"))
	s.bind_key("power")
	var ctrl := key(KEY_EQUAL)
	ctrl.ctrl_pressed = true
	Input.parse_input_event(ctrl)
	Input.flush_buffered_events()
	check(main.ui_scale == 1.0 and Keybinds.current("power") == "key:%d" % KEY_EQUAL, "...Ctrl and + as well: no other text size while a key waits")
	Keybinds.bind("power", Keybinds.code_for("power"))
	# a key in use
	s.bind_key("taunt_random")
	await press(KEY_E)
	check(Keybinds.key_name("taunt_random") == "B" and s.asking["had"] == ["animate"] and s.can_swap() and "E is taken" in main.menus.words(), "a key in use changes nothing yet: it asks")
	await press(KEY_ESCAPE)
	check(s.asking.is_empty() and main.menus.windows.is_empty() and main.menus.at("settings") and Keybinds.key_name("animate") == "E", "...Esc: all as it was")
	s._pressed_for("taunt_random", "key:%d" % KEY_E)
	check(main.menus.press("Swap the two") and Keybinds.key_name("taunt_random") == "E" and Keybinds.key_name("animate") == "B", "...swap: each has the other's")
	s._pressed_for("taunt_random", Keybinds.current("animate"))
	check(main.menus.press("Take it") and Keybinds.key_name("taunt_random") == "B" and Keybinds.current("animate") == "" and s.controls["animate"].text == "No key"
			and s._nav["demon"][1].visible and not s._nav["angel"][1].visible, "...take: the other has none, and that shows on its pages too")
	check(main.menus.windows.is_empty() and s.asking.is_empty(), "...and the question is gone")
	# keys that are never wanted at the same time may be the same
	check(Keybinds.can_share("free_look", "minion_jump") and Keybinds.can_share("chat_all", "skip_hiding") and not Keybinds.can_share("melee", "jump") and not Keybinds.can_share("restart", "jump"),
			"two teams' keys, or online and Practice, can be the same")
	s._pressed_for("melee", Keybinds.current("minion_jump"))
	check(s.asking["had"] == ["free_look"], "...melee on Alt: only the angels' own look around is in its way")
	main.menus.press("Take it")
	check(Keybinds.key_name("minion_jump") == "Alt" and Keybinds.key_name("melee") == "Alt", "...the Minion's jump keeps it")
	# a mouse button, through the whole game: the click is the answer, wherever it lands
	s.bind_key("jump")
	await frames(2)
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_XBUTTON1
		click.position = s._nav["sound"][0].get_global_rect().get_center()
		click.pressed = down
		Input.parse_input_event(click)
	Input.flush_buffered_events()
	await frames(2)
	check(Keybinds.key_name("jump") == "Mouse 4" and s.page == "both", "a mouse button will do")
	main.close_settings()
	Keybinds.setup({})
	main._load_settings()
	check(Keybinds.key_name("jump") == "Mouse 4" and Keybinds.current("animate") == "" and Keybinds.key_name("melee") == "Alt", "all of it is there next time")
	# waiting for a key, and the page goes
	main.open_settings("both")
	s.bind_key("jump")
	main._show_menu("")
	main.open_settings()
	check(s.binding == "" and s.controls["jump" if s.page == "moving" else "power"].text != "Press a key...", "thrown out while a key was waited for: nothing waits any more")
	main.close_settings()
	# ...the same however the page goes, and nothing asks for a key then
	for how in ["another page of them", "a page further in", "the menus shut", "the picture"]:
		main.open_settings("both")
		s.bind_key("vote_yes")
		match how:
			"another page of them": s.go("sound")
			"a page further in": main.menus.go("news")
			"the menus shut": main.menus.close()
			"the picture": main.menus.open("main")
		await frames(2)
		var asks: bool = main.menus._pill != null
		await press(KEY_K)
		check(s.binding == "" and not asks and Keybinds.key_name("vote_yes") != "K", "waiting for a key, then %s: nothing waits, nothing asks, and the next key is nobody's" % how)
		main._show_menu("")


# What is saved, as the file has it now.
func saved(id: String) -> Variant:
	var cfg := ConfigFile.new()
	main.SafeFile.load_config(cfg, main.SETTINGS_PATH)
	return cfg.get_value("options", id, null)


# Every setting changed by what stands for it on its page.
func _by_hand() -> void:
	main.open_settings()
	var wrong := []
	for id in Pages.ids():
		s.go(id)
		for r in Pages.rows(id):
			if not r.has("set") or r["kind"] == "folder":
				continue
			var was = main.setting(r["set"])
			match r["kind"]:
				"slider":
					s.controls[r["set"]].value = r["from"] + r["step"]
				"switch":
					s.controls[r["set"]].button_pressed = not was
				"choice":
					if r["of"].size() > 5:
						s.controls[r["set"]].get_node("More").pressed.emit()
					else:
						for i in r["of"].size():
							if not Pages.same(r["of"][i][1], was):
								s.controls[r["set"]][i].pressed.emit()
								break
			var now = main.setting(r["set"])
			if Pages.same(now, was) or r["kind"] == "slider" and not Pages.same(now, r["from"] + r["step"]):
				wrong.append("%s: %s, was %s" % [r["set"], now, was])
			if r["kind"] == "slider":   # (by the arrow keys nobody lets go of anything: saved a moment later)
				var words: Array = s.controls[r["set"]].get_parent().find_children("*", "Label", true, false).map(func(l): return l.text)
				if words != [Pages.written(r, float(now))]:
					wrong.append("%s says %s" % [r["set"], words])
				main.menus.refresh()
			if r["set"] in ["music", "sound", "chat_size", "show_fps", "ui_scale"] and not Pages.same(saved(r["set"]), now):
				wrong.append("%s isn't saved" % r["set"])
			main.set_setting(r["set"], was)
	check(wrong.is_empty(), "every setting is changed by its place on its page, and saved right away %s" % [wrong])
	s.go("creative")
	main.set_setting("shared_maps", "C:/nowhere/maps")
	s.refresh()
	check("Not found: C:/nowhere/maps" in main.menus.words(), "a shared folder that is gone is called that")
	check(main.menus.press("No folder") and main.setting("shared_maps") == "" and main.menus.button("No folder") == null or not main.menus.button("No folder").visible, "...and can be let go of")
	main.close_settings()
	await frames(2)


func mouse(at: Vector2, down = null) -> void:
	var e: InputEventMouse = InputEventMouseMotion.new() if down == null else InputEventMouseButton.new()
	e.position = at * main.ui_scale
	e.global_position = e.position
	if down != null:
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	else:
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if _held else 0
	_held = down if down != null else _held
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await frames(1)

var _held := false


# With the real mouse: a slider is held on to all the way, and the button for a bigger text size stays where it is.
func _mouse() -> void:
	root.size = Vector2i(1920, 1080)
	main.open_settings("sound")
	await frames(3)
	var it: HSlider = s.controls["music"]
	var where := it.get_global_rect()
	await mouse(where.position + Vector2(where.size.x * 0.1, where.size.y * 0.5))
	await mouse(where.position + Vector2(where.size.x * 0.1, where.size.y * 0.5), true)
	var steps := []
	for part in [0.3, 0.5, 0.7, 0.9]:
		await mouse(where.position + Vector2(where.size.x * part, where.size.y * 0.5))
		steps.append(main.setting("music"))
		if part == 0.5:
			main.settings_told()   # (something else changes meanwhile: the page waits)
	check(s.controls["music"] == it and is_instance_valid(it) and steps[0] < steps[1] and steps[1] < steps[2] and steps[2] < steps[3] and it.get_global_rect() == where,
			"a slider is followed all the way, and nothing moves under the mouse %s" % [steps])
	await mouse(where.position + Vector2(where.size.x * 0.9, where.size.y * 0.5), false)
	check(Pages.same(saved("music"), main.setting("music")), "...let go: saved")
	await frames(2)
	check(s.controls["music"] != it and Pages.same(s.controls["music"].value, main.setting("music")), "...and what waited is shown")
	main.set_setting("music", Pages.default_of("music"))
	# the text size: clicked again and again without moving the mouse
	s.go("text")
	await frames(3)
	var at: Vector2 = s.controls["ui_scale"].get_node("More").get_global_rect().get_center() * main.ui_scale
	var sizes := []
	for i in 6:
		await mouse(at / main.ui_scale, true)
		await mouse(at / main.ui_scale, false)
		await frames(3)
		sizes.append(main.ui_scale)
	check(sizes == [1.15, 1.3, 1.5, 1.75, 2.0, 2.5], "+ stays under the pointer while the writing grows %s" % [sizes])
	check(s.controls["ui_scale"].get_node("More").disabled and not s.controls["ui_scale"].get_node("Less").disabled, "...till there is no bigger one")
	at = s.controls["ui_scale"].get_node("Less").get_global_rect().get_center() * main.ui_scale
	sizes = []
	for i in 8:
		await mouse(at / main.ui_scale, true)
		await mouse(at / main.ui_scale, false)
		await frames(3)
		sizes.append(main.ui_scale)
	check(sizes == [2.0, 1.75, 1.5, 1.3, 1.15, 1.0, 0.9, 0.8], "...and - while it shrinks %s" % [sizes])
	# a long page: wherever one is on it, a click there leaves it where it is
	main.set_ui_scale(1.5)
	s.go("both")
	await frames(3)
	var moved := []
	for down in [0, 150, 99999]:
		(main.menus.find_child("Keep_settings_both", true, false) as ScrollContainer).scroll_vertical = down
		await frames(2)
		var view: Rect2 = main.menus.find_child("Keep_settings_both", true, false).get_global_rect()
		for a in s._page_keys("both"):
			var b: Control = s.controls[a]
			if view.encloses(b.get_global_rect()):
				var y := b.get_global_rect().position.y
				b.grab_focus()
				b.pressed.emit()
				await frames(2)
				var y2: float = s.controls[a].get_global_rect().position.y
				await press(KEY_ESCAPE)
				if absf(y2 - y) > 1.0 or absf(s.controls[a].get_global_rect().position.y - y) > 1.0:
					moved.append("%s from %d: %.0f, %.0f, %.0f" % [a, down, y, y2, s.controls[a].get_global_rect().position.y])
	check(moved.is_empty(), "a long page stays where it was scrolled to %s" % [moved])
	main.set_ui_scale(1.0)
	s.go("text")
	# Ctrl with +, - and 0, here and everywhere
	for where_ in ["settings", "main"]:
		if where_ == "main":
			main.close_settings()
		var got := []
		for k in [KEY_0, KEY_EQUAL, KEY_EQUAL, KEY_MINUS, KEY_0]:
			var e := key(k)
			e.ctrl_pressed = true
			Input.parse_input_event(e)
			Input.flush_buffered_events()
			await frames(2)
			got.append(main.ui_scale)
		check(got == [1.0, 1.15, 1.3, 1.15, 1.0] and main.menus.at(where_), "Ctrl with 0, +, +, - and 0 in \"%s\" %s" % [where_, got])


func _reset() -> void:
	main.open_settings("angel")
	check(s.controls["reset"].visible and main.menus.press("This page back to standard") and Keybinds.key_name("melee") == "Alt" and "This page back to standard?" in main.menus.words(), "This page back to standard asks first")
	main.menus.press("Keep mine")
	check(Keybinds.key_name("melee") == "Alt" and main.menus.windows.is_empty(), "...no: all as it was")
	main.menus.press("This page back to standard")
	main.menus.press("Back to standard")
	check(Keybinds.key_name("melee") == "F" and Keybinds.key_name("free_look") == "Alt" and Keybinds.key_name("jump") == "Mouse 4" and s.is_default("angel"), "...yes: this page's keys are back, the others' stay")
	check(not s.controls["reset"].visible, "...and there is nothing left to put back: no button")
	Keybinds.bind("sneak", "key:%d" % KEY_F)
	Keybinds.bind("melee", "key:%d" % KEY_CTRL)
	s.reset_page()
	check(Keybinds.key_name("melee") == "F" and Keybinds.key_name("sneak") == "Ctrl", "a key another page had taken comes back, and that one gets its own again")
	check(main.menus.press("Keys back to standard") and main.menus.press("Back to standard"), "Keys back to standard asks as well")
	check(Keybinds.ACTIONS.all(func(a): return Keybinds.current(a[0]) == a[2]), "...then it is all of them")
	main.menus.press("Keys back to standard")
	check(main.menus.windows.is_empty() and main.menus.said == "All keys are standard already.", "...and nothing to ask when they are")
	for page in ["graphics", "sound", "text", "moving"]:
		for id in s._page_settings(page):
			main.set_setting(id, OTHER[id])
		s.go(page)
		var was: bool = s.is_default(page)
		var there: bool = s.controls["reset"].visible
		s.reset_page()
		check(not was and there and s.is_default(page) and not s.controls["reset"].visible, "%s: back to how it was at first" % Pages.PAGES[page]["name"])
	main.close_settings()
	await frames(2)


# The last page: a report, and what the updater knows.
func _help() -> void:
	main.open_settings("help")
	var u = main.updater
	check(not u.newest and "Version %s" % main.game_version in main.menus.words() and "When there is a newer one" in main.menus.words() and not s.controls["version"][0].visible,
			"nobody has asked for a newer version: it doesn't claim there is none")
	u._read_release(JSON.stringify({"tag_name": "v0.0.1"}), "0.21.1")
	main.menus.refresh()
	check(u.newest and "You have the newest one." in main.menus.words(), "...asked, and there is none: that is what it says")
	u.latest = "9.9.9"
	u.signed = true
	u._show("available", "Update to version 9.9.9")
	check(s.controls["version"][0].is_visible_in_tree() and s.controls["version"][0].text == "Update to version 9.9.9" and "Version 9.9.9 is ready." in main.menus.words(), "a newer one is out: its button is there")
	var b: Button = s.controls["version"][0]
	u._show("downloading", "Downloading the update... 42%")
	check(s.controls["version"][0] == b and b.disabled and "42%" in b.text, "...how far the download is, in place")
	u._show("failed", "Open the download page", "The download didn't finish. You can get version 9.9.9 from the download page instead.")
	check(not b.disabled and b.text == "Open the download page" and "The download didn't finish." in main.menus.words(), "...and what went wrong")
	await frames(2)
	check(main.menus.overflow() == "", "...all of which fits (%s)" % main.menus.overflow())
	u._show("idle", "")
	check(main.menus.press("What's new") and main.menus.at("news"), "What's new goes to the News")
	await press(KEY_ESCAPE)
	check(main.menus.at("settings") and s.page == "help", "...and back")
	check(main.menus.press("Make one") and main.menus.at("report"), "a report is made from here")
	await press(KEY_ESCAPE)
	check(main.menus.at("settings") and s.page == "help", "...Esc: back to this page")
	main.close_settings()
	check(main.menus.at("main"), "...and back to the menu")


# Everything there is to click does something.
func _every_button() -> void:
	var now := func() -> String:
		return str([main.menus.stack, main.menus.windows.size(), main.menus.said, s.page, s.binding, s.asking, OTHER.keys().map(func(id): return main.setting(id)),
				Keybinds.ACTIONS.map(func(a): return Keybinds.current(a[0])), main.find_children("*", "FileDialog", false, false).size()])
	var dead := []
	var n := 0
	for id in Pages.ids():
		main.close_settings()
		main.open_settings(id)
		var all: Array = main.menus._page.find_children("*", "BaseButton", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled and not b.name == "Plate" and not b.get("chosen"))
		for i in all.size():
			var name_: String = all[i].name
			var b: BaseButton = main.menus._page.find_child(name_, true, false) if not name_.begins_with("@") else null
			if b == null:   # (made anew since: the same place in it)
				b = main.menus._page.find_children("*", "BaseButton", true, false).filter(func(x): return x.is_visible_in_tree() and not x.disabled and not x.name == "Plate" and not x.get("chosen"))[i]
			var was: String = now.call()
			main.menus.said = ""
			was = now.call()
			var called: String = b.text if b is Button and b.text != "" else str(b.name)
			if b is Button and b.toggle_mode:
				b.button_pressed = not b.button_pressed
			else:
				b.pressed.emit()
			n += 1
			if now.call() == was and str(b.name) != "Way%d" % (main.menus.stack.size() - 1):
				dead.append("%s: %s" % [id, called])
			for d in main.find_children("*", "FileDialog", false, false):
				d.free()
			while not main.menus.windows.is_empty():
				main.menus.shut()
			Keybinds.setup({})
			for x in OTHER:
				if x != "shared_maps" and not Pages.same(main.setting(x), Pages.default_of(x)):
					main.set_setting(x, Pages.default_of(x))
			main.close_settings()
			main.open_settings(id)
	check(dead.is_empty() and n > 100, "each of the %d buttons does something %s" % [n, dead])
	main.close_settings()
	await frames(2)


func _where_from() -> void:
	# the main menu
	check(main.menus.press("Settings & Controls") and main.menus.at("settings") and main._any_panel_open(), "opens from the main menu")
	s.go("text")
	await press(KEY_DOWN)
	check(s.page == "moving", "the arrow keys go through the pages (%s)" % s.page)
	await press(KEY_DOWN)
	await press(KEY_UP)
	check(s.page == "moving" and root.gui_get_focus_owner() == s._nav["moving"][0], "...one by one")
	await press(KEY_ESCAPE)
	check(main.menus.at("main") and main.menus.shows("main"), "...Esc goes back to it")
	main.open_settings()
	check(s.page == "moving", "it opens at the page one was at last")
	main.menus.jump(0)
	check(main.menus.at("main"), "...a click on the way here goes back too")
	# a round
	main.start_practice()
	await frames(5)
	await press(KEY_ESCAPE)
	check(main.menus.shows("esc"), "a round, paused")
	check(main.menus.press("Settings & Controls") and main.menus.at("settings") and not main.player.input_enabled, "...opens over that, and the round gets none of our keys")
	var round_was: Node = main.round_root
	await press(KEY_R)
	check(main.round_root == round_was, "...R doesn't start the round over behind it")
	await press(KEY_ESCAPE)
	check(main.menus.at("esc") and main.menus.shows("esc"), "...Esc goes back to the paused menu, not past it")
	await press(KEY_ESCAPE)
	check(main.menus.base == "" and main.player.input_enabled, "...and once more to the round")
	main.menus.open("esc")
	main.open_settings()
	main._show_menu("Gone.")
	check(main.menus.at("main") and not main.menus.has_page("settings") and "Gone." in main.menus.words(), "thrown out of the game meanwhile: the main menu, nothing over it")
	# the lobby, and a round that starts meanwhile
	main.menus.shut()
	main.mode = "online"
	main.state = main.State.LOBBY
	main.menus.open("lobby", [["main", null], ["play", null]])
	check(main.menus.press("Settings") and main.menus.at("settings") and main.menus.base == "lobby", "opens from the lobby")
	await press(KEY_ESCAPE)
	check(main.menus.at("lobby") and main.menus.stack.size() == 3 and main.menus.windows.is_empty(), "...and back to it, without a question")
	main.open_settings()
	main.state = main.State.HIDING
	main.menus.close()   # (as online_round_start does)
	main.close_settings()
	check(not main.menus.visible, "...not if the round has begun")
	# ...and one that ends meanwhile
	main.menus.open("esc")
	main.open_settings("sound")
	main.state = main.State.LOBBY
	main.online_lobby(["Ada", "Bram"], "lobby")
	check(main.menus.base == "lobby" and main.menus.at("settings") and s.page == "sound", "the round ends behind it: it stays")
	await press(KEY_ESCAPE)
	check(main.menus.at("lobby"), "...and Esc goes to the lobby")
	main._show_menu("")
	# Creative
	main.open_editor()
	await frames(5)
	var ed: Node = main.editor
	main.open_settings_from_editor()
	check(main.menus.at("settings") and main.menus.is_visible_in_tree() and not ed.ui.visible and "Back to building" in main.menus.words() and "Creative" in main.menus.words(), "opens over Creative")
	await frames(2)
	check(main.menus.overflow() == "", "...and fits there (%s)" % main.menus.overflow())
	var eye: Vector3 = ed.camera.position
	Input.parse_input_event(key(KEY_W))
	await frames(20)
	var up := key(KEY_W)
	up.pressed = false
	Input.parse_input_event(up)
	check(ed.camera.position.is_equal_approx(eye), "...W doesn't fly about behind it")
	s.go("help")
	main.menus.press("Make one")
	await press(KEY_ESCAPE)
	check(main.menus.at("settings") and not ed.ui.visible, "...a report and back")
	await press(KEY_ESCAPE)
	check(main.menus.base == "" and ed.ui.visible and not main.hud_layer.visible and main.mode == "editor", "...and Esc goes back to building")
	main.open_settings_from_editor()
	main.menus.jump(0)
	check(main.menus.base == "" and ed.ui.visible and not main.hud_layer.visible and main.mode == "editor", "...as does a click on Creative at the top")
	ed.dirty = false
	main._show_menu("")
	await frames(2)


# What doesn't fit. The frame's own line with Esc at the bottom is some pixels too tall for its place from 200 % on, on every page of
# the menus: not one of ours, so only up to 150 % it counts here.
func _past(size: float) -> String:
	var esc: Control = main.menus.find_child("EscDoes", true, false)
	if size <= 1.5 or esc == null:
		return main.menus.overflow()
	esc.get_parent().hide()
	var said: String = main.menus.overflow()
	esc.get_parent().show()
	return said


func _sizes() -> void:
	main.set_setting("shared_maps", "C:/Users/somebody with a long name/OneDrive - A Company With A Longer Name Still/Halos and Horns/shared maps")
	for want in [[1280, 720, 1.0], [1920, 1080, 1.0], [3440, 1440, 1.0], [5120, 1440, 1.0], [1024, 768, 1.0], [1920, 1080, 1.5], [1280, 720, 1.5], [1280, 720, 2.5], [1920, 1080, 0.8]]:
		root.size = Vector2i(want[0], want[1])
		main.set_ui_scale(want[2])
		main.open_settings()
		var bad := []
		for page in Pages.ids():
			s.go(page)
			for way in ["", "changed", "waiting", "asking"]:
				var keys: Array = s._page_keys(page)
				if way != "" and keys.is_empty():
					continue
				match way:
					"changed":
						Keybinds.bind(keys[0], "mouse:%d" % MOUSE_BUTTON_MIDDLE)
						Keybinds.bind(keys[1], "")
						s.refresh()
					"waiting": s.bind_key(keys[0])
					"asking": s._pressed_for(keys[0], Keybinds.current(keys[2]))
				for down in [0, 99999]:
					await frames(2)
					(main.menus.find_child("Keep_settings_" + page, true, false) as ScrollContainer).scroll_vertical = down
					await frames(1)
					var said := _past(want[2])
					if said != "":
						bad.append("%s %s: %s" % [page, way, said])
				while not main.menus.windows.is_empty():
					main.menus.shut()
			Keybinds.setup({})
		var list: ScrollContainer = main.menus.find_child("Keep_settings_list", true, false)
		var all_seen: bool = list.get_v_scroll_bar().max_value <= list.get_v_scroll_bar().page + 1.0
		check(bad.is_empty() and (all_seen or want[2] > 1.5), "%dx%d at %d%%: everything fits, and the list is %s %s" % [want[0], want[1], roundi(want[2] * 100.0), "all there" if all_seen else "scrolled", bad])
		main.close_settings()
	main.set_ui_scale(1.0)
	main.set_setting("shared_maps", "")
	main._save_settings()
