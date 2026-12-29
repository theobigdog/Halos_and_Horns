# Settings & Controls (settings_screen.gd, settings_pages.gd, what main.gd and keybinds.gd have of them): every setting and key
# is there, counts at once, is saved and comes back; an old settings file still loads; keys in use are asked about; it opens
# and closes over the menu, the lobby, a round and Creative; everything fits at every size.
#   godot --headless --fixed-fps 60 -s res://tests/test_settings.gd
extends SceneTree

const Keybinds = preload("res://scripts/keybinds.gd")
const Pages = preload("res://scripts/settings_pages.gd")
const View = preload("res://tools/settings_view.gd")
const Player = preload("res://scripts/player.gd")
const Perf = preload("res://scripts/perf.gd")
const Graphics = preload("res://scripts/graphics.gd")
const MapData = preload("res://scripts/map_data.gd")

var main: Node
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
	_words()
	await _every_setting()
	_old_file()
	_first_volume()
	await _keys()
	_in_a_round()
	await _reset()
	await _where_from()
	await _sizes()
	print("%d failures" % failures)
	main.queue_free()
	await frames(3)
	quit(1 if failures > 0 else 0)


func _words() -> void:
	check(main.settings_screen == null, "nothing of it is made before it is opened")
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


const OTHER := {"graphics": 1, "render_scale": 0.75, "fullscreen": true, "show_fps": true, "music": 0.25, "sound": 0.35, "tutorial_voice": false,
		"ui_scale": 1.3, "chat_size": 31, "mouse_speed": 1.6, "invert_look": true, "shared_maps": "C:/nowhere/maps"}


func _every_setting() -> void:
	var all := []
	for id in Pages.ids():
		all.append_array(Pages.rows(id).filter(func(r): return r.has("set")).map(func(r): return r["set"]))
	check(all.size() == OTHER.size() and all.all(func(s): return OTHER.has(s)), "this test tries every setting there is")
	var first := {}
	for s in OTHER:
		first[s] = main.setting(s)
	main.open_settings("graphics")
	var wrong := []
	for s in OTHER:
		main.set_setting(s, OTHER[s])
		if not Pages.same(main.setting(s), OTHER[s]):
			wrong.append(s)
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
	check(main.settings_screen == null and main.menus.shows("main"), "closing goes back to the menu")
	for s in first:   # (closing saved them; these two go to the settings themselves as they are set)
		if s != "shared_maps" and s != "render_scale":
			main.set_setting(s, first[s])
	main._load_settings()
	var gone := OTHER.keys().filter(func(s): return not Pages.same(main.setting(s), OTHER[s]))
	check(gone.is_empty(), "all of them are there next time (not: %s)" % [gone])
	for s in first:
		main.set_setting(s, first[s])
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
	var got: Array = ["music", "sound", "graphics", "render_scale", "chat_size", "show_fps", "ui_scale", "shared_maps", "mouse_speed", "invert_look", "fullscreen"].map(func(s): return main.setting(s))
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
	for s in ["music", "sound", "graphics", "render_scale", "chat_size", "show_fps", "ui_scale"]:
		main.set_setting(s, Pages.default_of(s))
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
	var s: Control = main.settings_screen
	await frames(2)
	s.controls["taunt_random"].pressed.emit()
	check(s.binding == "taunt_random" and s.controls["taunt_random"].text == "Press a key...", "a click on a key waits for the new one")
	await press(KEY_ESCAPE)
	check(s.binding == "" and main.settings_screen == s and Keybinds.key_name("taunt_random") == "1", "Esc leaves it as it is, and Settings stays open")
	s.bind_key("taunt_random")
	await press(KEY_B)
	check(Keybinds.key_name("taunt_random") == "B" and s.controls["taunt_random"].text == "B" and s.controls.has("taunt_random/back"), "the key pressed is the new one, with a way back beside it")
	# a key in use
	s.bind_key("taunt_random")
	await press(KEY_E)
	check(Keybinds.key_name("taunt_random") == "B" and s.asking["had"] == ["animate"] and s.can_swap(), "a key in use changes nothing yet: it asks")
	await press(KEY_ESCAPE)
	check(s.asking.is_empty() and main.settings_screen == s and Keybinds.key_name("animate") == "E", "...Esc: all as it was")
	s._pressed_for("taunt_random", "key:%d" % KEY_E)
	s.controls["ask/swap"].pressed.emit()
	check(Keybinds.key_name("taunt_random") == "E" and Keybinds.key_name("animate") == "B", "...swap: each has the other's")
	s._pressed_for("taunt_random", Keybinds.current("animate"))
	s.controls["ask/take"].pressed.emit()
	check(Keybinds.key_name("taunt_random") == "B" and Keybinds.current("animate") == "" and s.controls["animate"].text == "No key"
			and s._nav["demon"][2].visible and not s._nav["angel"][2].visible, "...take: the other has none, and that shows on its pages too")
	# keys that are never wanted at the same time may be the same
	check(Keybinds.can_share("free_look", "minion_jump") and Keybinds.can_share("chat_all", "skip_hiding") and not Keybinds.can_share("melee", "jump") and not Keybinds.can_share("restart", "jump"),
			"two teams' keys, or online and Practice, can be the same")
	s._pressed_for("melee", Keybinds.current("minion_jump"))
	check(s.asking["had"] == ["free_look"], "...melee on Alt: only the angels' own look around is in its way")
	s.answer("take")
	check(Keybinds.key_name("minion_jump") == "Alt" and Keybinds.key_name("melee") == "Alt", "...the Minion's jump keeps it")
	s._pressed_for("jump", "mouse:%d" % MOUSE_BUTTON_XBUTTON1)
	check(Keybinds.key_name("jump") == "Mouse 4", "a mouse button will do")
	main.close_settings()
	Keybinds.setup({})
	main._load_settings()
	check(Keybinds.key_name("jump") == "Mouse 4" and Keybinds.current("animate") == "" and Keybinds.key_name("melee") == "Alt", "all of it is there next time")


func _reset() -> void:
	main.open_settings("angel")
	var s: Control = main.settings_screen
	s.controls["reset"].pressed.emit()
	check(Keybinds.key_name("melee") == "Alt" and s.controls["reset"].text == "Click again to reset", "Reset this page asks for a second click")
	s.controls["reset"].pressed.emit()
	check(Keybinds.key_name("melee") == "F" and Keybinds.key_name("free_look") == "Alt" and Keybinds.key_name("jump") == "Mouse 4" and s.is_default("angel"), "...then this page's keys are back, the others' stay")
	check(s.controls["reset"].disabled, "...and there is nothing left to reset")
	Keybinds.bind("sneak", "key:%d" % KEY_F)
	Keybinds.bind("melee", "key:%d" % KEY_CTRL)
	s.reset_page()
	check(Keybinds.key_name("melee") == "F" and Keybinds.key_name("sneak") == "Ctrl", "a key another page had taken comes back, and that one gets its own again")
	s.reset_keys()
	check(Keybinds.ACTIONS.all(func(a): return Keybinds.current(a[0]) == a[2]), "Reset every key: all of them")
	for page in ["graphics", "sound", "text", "moving"]:
		for id in s._page_settings(page):
			main.set_setting(id, OTHER[id])
		s.go(page)
		var was: bool = s.is_default(page)
		s.reset_page()
		check(not was and s.is_default(page), "%s: back to how it was at first" % Pages.PAGES[page]["name"])
	main.close_settings()
	await frames(2)


func _where_from() -> void:
	# the main menu
	main.open_settings()
	check(main.settings_screen.visible and not main.menus.shows("main") and main._any_panel_open(), "opens over the main menu")
	await press(KEY_DOWN)
	check(main.settings_screen.page != "moving", "the arrow keys go through the pages (%s)" % main.settings_screen.page)
	await press(KEY_ESCAPE)
	check(main.settings_screen == null and main.menus.shows("main"), "...Esc goes back to it")
	# a round
	main.start_practice()
	await frames(5)
	await press(KEY_ESCAPE)
	check(main.menus.shows("esc"), "a round, paused")
	main.open_settings()
	check(not main.menus.shows("esc") and not main.player.input_enabled, "...opens over that, and the round gets none of our keys")
	var round_was: Node = main.round_root
	await press(KEY_R)
	check(main.round_root == round_was, "...R doesn't start the round over behind it")
	await press(KEY_ESCAPE)
	check(main.settings_screen == null and main.menus.shows("esc"), "...Esc goes back to the paused menu, not past it")
	main.open_settings()
	main._show_menu("Gone.")
	check(main.settings_screen == null and main.menus.at("main") and "Gone." in main.menus.words(), "thrown out of the game meanwhile: the main menu, nothing over it")
	# the lobby, and a round that starts meanwhile
	main.menus.shut()
	main.mode = "online"
	main.state = main.State.LOBBY
	main.menus.open("lobby")
	main.open_settings()
	check(not main.menus.shows("lobby"), "opens over the lobby")
	main.close_settings()
	check(main.menus.shows("lobby"), "...and back to it")
	main.open_settings()
	main.state = main.State.HIDING
	main.menus.close()   # (as online_round_start does)
	main.close_settings()
	check(not main.menus.visible, "...not if the round has begun")
	main._show_menu("")
	# Creative
	main.open_editor()
	await frames(5)
	var ed: Node = main.editor
	main.open_settings_from_editor()
	check(main.settings_screen.is_visible_in_tree() and not ed.ui.visible, "opens over Creative")
	var eye: Vector3 = ed.camera.position
	Input.parse_input_event(key(KEY_W))
	await frames(20)
	var up := key(KEY_W)
	up.pressed = false
	Input.parse_input_event(up)
	check(ed.camera.position.is_equal_approx(eye), "...W doesn't fly about behind it")
	await press(KEY_ESCAPE)
	check(main.settings_screen == null and ed.ui.visible and not main.hud_layer.visible and main.mode == "editor", "...and Esc goes back to building")
	ed.dirty = false
	main._show_menu("")
	await frames(2)


func _sizes() -> void:
	for want in [[1280, 720, 1.0], [1920, 1080, 1.0], [3440, 1440, 1.0], [5120, 1440, 1.0], [1024, 768, 1.0], [1280, 720, 2.5], [1920, 1080, 0.8]]:
		var vp := SubViewport.new()
		vp.size = Vector2i(Vector2(want[0], want[1]) / want[2])
		root.add_child(vp)
		var game := View.StandIn.new()
		game.code = "KX4PZ"
		var bad := []
		for page in Pages.ids():
			var s: Control = load("res://scripts/settings_screen.gd").open(vp, game, page)
			await frames(2)
			var said: String = View.overflow(s)
			if said != "all fits":
				bad.append("%s: %s" % [page, said])
			if View.overlaps(s) != "":
				bad.append("%s: %s" % [page, View.overlaps(s)])
			if page == "both":
				# (the longest there is to say)
				s._pressed_for("taunt_random", Keybinds.code_for("animate"))
				await frames(2)
				said = View.overflow(s)
				if said != "all fits":
					bad.append("the question: " + said)
			s.free()
		check(bad.is_empty(), "%dx%d at %d%%: everything fits %s" % [want[0], want[1], roundi(want[2] * 100.0), bad])
		vp.free()
