# The menus (menu_frame.gd, menu_play.gd, menu_lobby.gd): one step back is one step from everywhere, the paused menu says nothing of who is
# who and lifts no blindfold, every page fits at every size, the password's row and window, an old settings file, and a mix nobody saved.
#   godot --headless --fixed-fps 60 -s res://tests/test_menus.gd
extends SceneTree

const View = preload("res://tools/menu_view.gd")   # (its room: a net that never calls anybody)
const Characters = preload("res://scripts/characters.gd")

var main: Node
var m
var failures := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	failures += int(not ok)


func _initialize() -> void:
	_go.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


# As the player presses it: through the whole game, not into one function.
func press(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
	Input.flush_buffered_events()
	await frames(3)


func _go() -> void:
	root.size = Vector2i(1920, 1080)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await frames(3)
	m = main.menus
	main._offer_due = false
	main.report_offered = false
	m._shut_all()
	await _back_to_the_start()
	await _in_a_room()
	await _in_a_round()
	await _password()
	await _asked_for_it()
	await _old_file()
	await _own_mix()
	_two_lines()
	await _fits()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


func room(host: bool, names: Array) -> void:
	home()
	var n: Node = View.Net.new()
	n.name = "Net"
	n.main = main
	n.is_host = host
	main.net = n
	main.add_child(n)
	main.mode = "online"
	main.my_name = names[0 if host else 1]
	main._room_code = "KX4PZ"
	main.scoreboard_rows = []
	for i in names.size():
		n.peers[i + 1] = {"name": names[i], "in_round": false, "role": "angel"}
		main.scoreboard_rows.append([names[i], "angel", 20 + i, [], false, i == (0 if host else 1), i == 0])
	main.online_lobby(names, "lobby")


func home() -> void:
	if main.net != null or main.mode != "menu" or m.base != "main":
		main._show_menu("", [["main", null]])
	m._shut_all()
	m.jump(0)


# ---------------------------------------------------------------- Esc

func _back_to_the_start() -> void:
	home()
	for id in ["play", "create", "custom", "rules"]:
		m.go(id)
	var seen := []
	for i in 4:
		await press(KEY_ESCAPE)
		seen.append(m.stack[-1][0])
	check(seen == ["custom", "create", "play", "main"], "Esc: one step at a time, all the way back (%s)" % [seen])
	await press(KEY_ESCAPE)
	check(m.at("quit") and main.mode == "menu", "...on the main menu it asks whether to quit")
	await press(KEY_ESCAPE)
	check(m.at("main") and m.windows.is_empty(), "...and Esc there is no")
	m.go("play")
	m.go("create")
	m.go("custom")
	m.press("Connection")
	check(m.windows.size() == 1, "a window over a page")
	check(m.windows[0]["node"].z_index > 6, "...and over its halos and horns too")
	await press(KEY_ESCAPE)
	check(m.windows.is_empty() and m.at("custom"), "...Esc shuts that one first")
	for id in EVERY:
		m.jump(0)
		m.go("play")
		open(id)
		await frames(2)
		if not m.at(id):
			check(false, "the page \"%s\" opens (%s)" % [id, m.stack])
		await press(KEY_ESCAPE)
		if not m.at("play"):
			check(false, "Esc leaves the page \"%s\" for the one before (%s)" % [id, m.stack])
	check(m.at("play"), "...from every page (%d of them)" % EVERY.size())
	main.open_settings()
	await frames(2)
	check(m.visible and m.at("settings"), "Settings are a page too")
	await press(KEY_ESCAPE)
	check(m.visible and m.at("play"), "...and Esc goes back to where they were opened")


func _in_a_room() -> void:
	for host in [true, false]:
		room(host, ["Ada", "Bram", "Cleo"])
		await frames(3)
		var chat: LineEdit = m.find_child("Chat", true, false)
		chat.grab_focus()
		await press(KEY_ESCAPE)
		check(m.at("lobby") and m.windows.is_empty() and not chat.has_focus(), "%s, typing: Esc only stops that" % ("the host" if host else "a guest"))
		m.go("players")
		await press(KEY_ESCAPE)
		check(m.at("lobby") and m.windows.is_empty(), "...from the players back to the lobby")
		await press(KEY_ESCAPE)
		check(m.windows.size() == 1 and main.net != null, "...in the lobby it asks first")
		await press(KEY_ESCAPE)
		check(m.windows.is_empty() and main.net != null and m.at("lobby"), "...Esc again: still here")
		await press(KEY_ESCAPE)
		m.press("Close it" if host else "Leave")
		await frames(3)
		check(main.net == null and m.base == "main", "...and out, when that is what they say")


func _in_a_round() -> void:
	for host in [true, false]:
		var said := {}
		for side in ["angel", "demon"]:
			room(host, ["Ada", "Bram", "Cleo"])
			main.online_round_start(7, side, main.ANGEL_SPAWN, "hiding", 30.0)
			await frames(3)
			check(m.base == "" and main.blind_rect.is_visible_in_tree() == (side == "angel"), "a round, %s: no menu%s" % [side, ", and the blindfold is on" if side == "angel" else ""])
			await press(KEY_ESCAPE)
			check(m.shows("esc") and not main.player.input_enabled, "...Esc: the menu, and the mouse steers nothing")
			said[side] = m.words()
			var blind: ColorRect = main.blind_rect
			check(blind.is_visible_in_tree() == (side == "angel") and blind.visibility_layer == 1 and blind.color.a == 1.0,
					"...what an angel mustn't see yet stays behind the blindfold" if side == "angel" else "...a demon has none to lift")
			m.press("Players")
			await press(KEY_ESCAPE)
			check(m.at("esc"), "...the players, and back to it")
			await press(KEY_ESCAPE)
			check(m.base == "" and main.mode == "online" and main.player.input_enabled, "...and back into the round")
		var low: String = said["angel"].to_lower()
		check(said["angel"] == said["demon"], "the menu of %s is word for word the same on both sides" % ("a host" if host else "a guest"))
		check(not ["angel", "demon", "disguise", "blindfold", "hiding", "hunting"].any(func(w): return w in low), "...and says nothing of who is what")
	home()


# ---------------------------------------------------------------- the password

func _password() -> void:
	home()
	main.room_password = ""
	var play = main.menu_pages["play"]
	play._locked = false
	play._last_word = ""
	m.go("custom")
	check(m.find_child("Password", true, false) == null and not play.has_password(), "no password to begin with, and nowhere to type one")
	flip()
	await frames(2)
	var line: LineEdit = m.find_child("Password", true, false)
	check(line != null and line.max_length == main.NetGame.WORD_LONG, "switched on: a line for it")
	play.open_the_gates()
	await frames(2)
	check(main.net == null and m.at("custom") and "password" in m.said.to_lower(), "...nothing in it: no room is opened, and it says why")
	line = m.find_child("Password", true, false)
	line.text = "Swordfish 9"
	line.text_changed.emit(line.text)
	check(main.room_password == "Swordfish 9" and play.has_password(), "what is typed counts at once, capitals and all")
	var file := ConfigFile.new()
	main.SafeFile.load_config(file, main.SETTINGS_PATH)
	check(file.get_value("host", "password", "") == "Swordfish 9", "...and is kept for the next time")
	m.back()
	m.go("custom")
	check((m.find_child("Password", true, false) as LineEdit).text == "Swordfish 9", "...there again on coming back")
	flip()
	await frames(2)
	check(main.room_password == "" and m.find_child("Password", true, false) == null, "switched off: the room is open")
	flip()
	await frames(2)
	check(main.room_password == "Swordfish 9", "...on again: the same one, nobody has to type it twice")
	main.room_password = "   "
	check(not play.has_password(), "spaces are no password")
	main.room_password = ""
	play._locked = false
	main._save_settings()
	home()


# The row's switch: the first thing on the page that can be clicked.
func flip() -> void:
	var row: Node = m.find_children("*", "Label", true, false).filter(func(l): return l.text == "Password")[0]
	while row.find_children("*", "BaseButton", true, false).is_empty():
		row = row.get_parent()
	var s: BaseButton = row.find_children("*", "BaseButton", true, false)[0]
	s.button_pressed = not s.button_pressed


class Asked extends "res://tools/menu_view.gd".Net:
	var words := []
	func say_word(w: String) -> bool:
		if clean_word(w) == "":
			return false
		words.append(w)
		return true


func _asked_for_it() -> void:
	room(false, ["Ada", "Bram", "Cleo"])
	var n: Node = Asked.new()
	n.main = main
	main.net.queue_free()
	main.net = n
	main.add_child(n)
	main.joining = "room KX4PZ"
	m.redraw()
	main.ask_password(false)
	await frames(3)
	var line: LineEdit = m.find_child("Password", true, false)
	check(m.windows.size() == 1 and line != null and line.secret and line.has_focus(), "a room with a password: a window, the line ready to type in, nobody reads along")
	m.press("Let me in")
	check(n.words.is_empty() and m.windows.size() == 1, "...with nothing typed it stays")
	line.text = "Herring"
	line.text_submitted.emit(line.text)
	check(n.words == ["Herring"] and m.windows.is_empty() and main.net == n, "...Enter sends it, once")
	main.ask_password(true)
	await frames(2)
	check(m.windows.size() == 1 and "wasn't the password" in m.words() and (m.find_child("Password", true, false) as LineEdit).text == "", "...the wrong one: asked again, from an empty line")
	check(not "Herring" in m.words() and main.room_password == "", "...what was typed stands nowhere, and isn't taken for our own rooms")
	await press(KEY_ESCAPE)
	await frames(2)
	check(main.net == null and m.base == "main" and m.windows.is_empty(), "...Esc: never mind, back out")


# ---------------------------------------------------------------- what was there before

func _old_file() -> void:
	home()
	var looks := []
	for team in ["angel", "demon"]:
		looks.append({"name": "Old %s look" % team, "team": team, "outfit": Characters.matching_sets(team)[4][1], "v": 1})
	var cfg := ConfigFile.new()
	for e in [["player", "name", "Abe"], ["net", "address", "192.0.2.7"], ["net", "port", 24601], ["skills", "version", 2], ["skills", "angel", main.loadout["angel"]], ["skills", "demon", main.loadout["demon"]],
			["host", "auto_next", false], ["host", "auto_secs", 45], ["host", "next_map", 2], ["host", "auto_kick", false], ["rules", "use_custom", true], ["rules", "custom", JSON.stringify({"damage": 2.0})],
			["wardrobe", "presets", looks], ["wardrobe", "shuffle", {"angel": false, "demon": true}], ["maps", "rotation", {"off": []}], ["tutorial", "offer", false], ["somebody", "elses", 5]]:
		cfg.set_value(e[0], e[1], e[2])
	main.SafeFile.save_config(cfg, main.SETTINGS_PATH)
	main._load_settings()
	check(main.my_name == "Abe" and not main.auto_next and is_equal_approx(main.auto_secs, 45.0) and main.next_map_how == 2, "a file from before the new menus: the name, the countdown and the next map")
	check(main.rules_use_custom and main.room_password == "" and not main.host_direct and not main.guests_build, "...the rules, and what is new as it comes: no password")
	check(main.shuffle_looks["demon"] and not main.shuffle_looks["angel"] and main.wardrobe_presets.size() == 2, "...the saved looks")
	for team in ["angel", "demon"]:
		check(main.menu_pages["lobby"].finished_outfits(team).any(func(e): return e[0] == "Old %s look" % team), "...which the lobby has to pick from, %s" % team)
	home()
	m.go("join")
	await frames(3)
	check(main.join_address == "192.0.2.7" and (m.find_child("Port", true, false) as LineEdit).text == "24601" and m.overflow() == "", "...the way in is there, with the address and its port %s" % m.overflow())
	home()
	main._save_settings()
	var after := ConfigFile.new()
	main.SafeFile.load_config(after, main.SETTINGS_PATH)
	check(after.get_value("wardrobe", "presets").size() == 2 and after.get_value("player", "name") == "Abe" and after.get_value("host", "auto_secs") == 45 and after.get_value("somebody", "elses", 0) == 5
			and JSON.parse_string(after.get_value("rules", "custom")).get("damage", 0.0) == JSON.parse_string(JSON.stringify(main.rules_custom)).get("damage", -1.0), "...and saving it loses none of it")
	main.SafeFile.forget(main.SETTINGS_PATH)
	main._settings.clear()
	main._load_settings()
	check(main.wardrobe_presets.is_empty() and main.my_name != "Abe" and m.at("main"), "no file: a start like the first")
	main._offer_due = false
	m._shut_all()


func _own_mix() -> void:
	var unlocks = load("res://scripts/unlocks.gd")   # (as a new player has it: two starter sets, dealt)
	var all_was = unlocks.force_all
	unlocks.force_all = false
	load("res://scripts/progress.gd").reset_memory()
	unlocks.deal_starters()
	unlocks.force_all = true   # (and every crown, or the sets borrow the one that is worn)
	main.set_outfits({})
	room(true, ["Ada", "Bram"])
	await frames(2)
	var lobby = main.menu_pages["lobby"]
	var have: Array = lobby.finished_outfits("angel").filter(func(e): return e[0] != "Your own mix")   # (two starter sets, dealt)
	var mix: Dictionary = have[0][1].duplicate()
	mix["crown"] = Characters.options("crown", "angel").map(func(o): return o[0]).filter(func(c): return have.all(func(e): return e[1]["crown"] != c))[0]
	main.outfits["angel"] = mix.duplicate()
	check(have.size() >= 2 and lobby.finished_outfits("angel")[0] == ["Your own mix", mix] and lobby._outfit_name("angel") == "Your own mix", "a mix nobody saved stands first in the lobby's list (%s)" % [lobby.finished_outfits("angel").map(func(e): return e[0])])
	var other: Array = lobby.finished_outfits("angel")[1]
	main.outfits["angel"] = other[1].duplicate()
	check(lobby._outfit_name("angel") == other[0] and lobby.finished_outfits("angel")[0] == ["Your own mix", mix], "...and is still there with another outfit picked")
	main.wardrobe_presets.append({"name": "Kept", "team": "angel", "outfit": mix.duplicate(), "v": preload("res://scripts/look_backups.gd").V})
	var all: Array = lobby.finished_outfits("angel")
	check(not all.any(func(e): return e[0] == "Your own mix") and all.any(func(e): return e[0] == "Kept" and e[1] == mix), "...saved: once in the list, by its name")
	check(not lobby.finished_outfits("demon").any(func(e): return e[1] == mix), "...and never the other side's")
	main.wardrobe_presets.clear()
	unlocks.force_all = all_was
	home()


func _two_lines() -> void:
	var font := ThemeDB.fallback_font
	var long := "Pick the maps, bend the rules, invite everybody"
	var got: String = m.Kit.balanced(long, font, 20, 380.0)
	var halves: Array = Array(got.split("\n")).map(func(l): return font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x)
	check(halves.size() == 2 and halves.max() < 380.0 and halves.min() > halves.max() * 0.7 and got.replace("\n", " ") == long, "a line too long is broken in the middle, not before its last word (%s)" % [got.split("\n")])
	check(m.Kit.balanced("Short", font, 20, 380.0) == "Short", "...a short one isn't")


# ---------------------------------------------------------------- every page at every size

# Every page there is, the way the menus open it (the lobby's and the paused menu's own are walked through in _fits). Nothing more to add
# for a new one but its name here: the check below says when one was forgotten.
const EVERY := ["join", "create", "custom", "practice", "creative", "quit", "me", "rules", "rotation", "wardrobe", "inventory", "settings", "report", "info", "tutorials", "lesson", "lore", "news", "realm", "land", "next", "surprise"]
const ELSEWHERE := ["main", "play", "lobby", "players", "esc", "maps", "building", "over"]   # ("maps" leads to "rotation" or the map; the last two lie under a page of another place)

func open(id: String) -> void:
	match id:
		"rotation": m.go("maps", "rot")
		"settings": main.open_settings()
		"report": main.open_report()
		"tutorials": main.open_tutorial()
		"lesson": m.go("lesson", "round_angel")
		"realm": main.open_maps()
		"land": m.go("land", "amp")
		"next": main.menu_pages["realm"].ask("official", func(_e): pass)
		"surprise": m.go("surprise", {})
		_: m.go(id)

func _fits() -> void:
	check(m.pages.keys().all(func(k): return k in EVERY or k in ELSEWHERE), "every page of the menus is looked at (%s)" % [m.pages.keys().filter(func(k): return not (k in EVERY or k in ELSEWHERE))])
	main.updater.state = "idle"
	var realm = main.menu_pages["realm"]
	for at in [[Vector2i(1920, 1080), 1.0], [Vector2i(3440, 1440), 1.0], [Vector2i(1280, 720), 1.0], [Vector2i(1920, 1080), 1.5], [Vector2i(3440, 1440), 1.5], [Vector2i(1280, 720), 1.5]]:
		root.size = at[0]
		main.set_ui_scale(at[1])
		await frames(4)
		var bad := []
		home()
		await look("main", bad)
		for id in ["play"] + EVERY:
			m._shut_all()
			m.jump(0)
			open(id)
			await look(id, bad)
			if not m.at(id):
				bad.append("%s: not there (%s)" % [id, m.stack])
		m.jump(0)
		main.updater.state = "available"
		main.menu_pages["play"]._version()
		await look("the update", bad)
		main.updater.state = "idle"
		m._shut_all()
		for land in ["angel", "demon", "harbor"]:
			m.jump(0)
			m.go("land", land)
			await look("the land " + land, bad)
		realm.its().card("res://maps/undercroft.json")
		await look("a map's card", bad)
		m._shut_all()
		m.jump(0)
		m.go("custom")
		main.room_password = "Swordfish"
		m.redraw()
		await look("custom with a password", bad)
		main.room_password = ""
		m.press("Connection")
		await look("the connection", bad)
		m._shut_all()
		for host in [true, false]:
			var who := "host" if host else "guest"
			room(host, View.LONG)
			await look("the lobby, " + who, bad)
			m.go("players")
			await look("the players, " + who, bad)
			for q in ["Report", "Kick", "Ban", "Vote out"]:
				if m.button(q) != null and not m.button(q).disabled:
					m.press(q)
					if not m.windows.is_empty():
						await look("%s, asked by the %s" % [q, who], bad)
					m._shut_all()
			m.back()
			main.menu_pages["lobby"]._pick_skills("angel")
			await look("the skills", bad)
			m._shut_all()
			main.menu_pages["lobby"]._pick_outfit("demon")
			await look("the outfits", bad)
			m._shut_all()
			main.menu_pages["lobby"]._different()
			await look("what is different here", bad)
			m._shut_all()
			main.open_maps("next" if host else "")
			await look("the map from the lobby, " + who, bad)
			m.jump(m.floor_at)
			m.back()
			await look("leaving", bad)
			m._shut_all()
			main.online_round_start(7, "demon", main.DEMON_SPAWN, "hunting", 90.0)
			m.open("esc")
			await look("the paused menu, " + who, bad)
			m.go("players")
			await look("the players from there, " + who, bad)
		room(false, ["Ada", "Bram"])
		main.joining = "room KX4PZ"
		m.redraw()
		await look("knocking", bad)
		for wrong in [false, true]:
			main.ask_password(wrong)
			await look("the password asked for", bad)
		main.joining = ""
		home()
		main.start_practice()
		await frames(3)
		m.open("esc")
		await look("the paused menu in practice", bad)
		home()
		check(bad.is_empty(), "%d x %d, text at %d %%: everything fits%s" % [at[0].x, at[0].y, roundi(at[1] * 100.0), "" if bad.is_empty() else ":\n      " + "\n      ".join(bad)])
	main.set_ui_scale(1.0)


func look(what: String, bad: Array) -> void:
	await frames(3)
	var wrong: String = m.overflow()
	if wrong != "":
		bad.append("%s: %s" % [what, wrong.left(400)])
	var way: Control = m._page.find_child("WayHere", true, false)
	var me: Control = m._page.find_child("Plate", true, false)
	if way != null and me != null and way.get_global_rect().intersects(me.get_global_rect()):
		bad.append("%s: the way here runs under the plate" % what)
	var t: Label = m._title   # (the page's name: beside the plate, not under it)
	if t != null and m.windows.is_empty():
		var wide := t.get_theme_font("font").get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, t.get_theme_font_size("font_size"))
		var down := (t.size.y - wide.y) * 0.5 if t.vertical_alignment == VERTICAL_ALIGNMENT_CENTER else 0.0   # (a long name, in smaller letters)
		var at := Rect2(t.global_position + Vector2((t.size.x - wide.x) * 0.5, down + wide.y * 0.2), Vector2(wide.x, wide.y * 0.6))
		if me != null and me.get_global_rect().intersects(at):
			bad.append("%s: its name runs under the plate" % what)
