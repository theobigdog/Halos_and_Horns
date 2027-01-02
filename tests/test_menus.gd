# The menus (menu_frame.gd, menu_play.gd, menu_lobby.gd): one step back is one step from everywhere, the paused menu says nothing of who is
# who and lifts no blindfold, every page fits at every size, the password's row and window, an old settings file, and a mix nobody saved.
#   godot --headless --fixed-fps 60 -s res://tests/test_menus.gd
extends SceneTree

const View = preload("res://tools/menu_view.gd")   # (its room: a net that never calls anybody)
const Characters = preload("res://scripts/characters.gd")
const Progress = preload("res://scripts/progress.gd")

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
	await _nothing_behind()
	await _short_words()
	await _the_foot()
	await _in_nobodys_way()
	await _fails_at_once()
	await _made_by()
	await _password()
	await _asked_for_it()
	await _old_file()
	await _own_mix()
	await _whole_sets()
	await _empty_place()
	await _by_chance()
	_first_skills()
	await _doors()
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


# What the play screen writes is out of sight under a menu, also what is only made later, and even while one is up.
func _nothing_behind() -> void:
	room(true, ["Ada", "Bram", "Cleo"])
	main.online_round_start(7, "demon", main.ANGEL_SPAWN, "hunting", 170.0)
	await frames(2)
	var late := []
	for i in 2:
		late.append(Label.new())
		late[i].text = "Catching up: angels"
		main.hud_layer.add_child(late[i])
		await frames(2)
		if i == 0:
			check(late[0].visibility_layer != 0, "a gauge made long after the menus: seen while one plays")
			main.menus.open("esc")
			await frames(2)
	check(late.all(func(l): return l.visibility_layer == 0), "...not under the paused menu, nor one that only comes then")
	var seen: Array = main.hud_layer.get_children().filter(func(c): return c is CanvasItem and c.visible and c.visibility_layer != 0 and c != m and not c is ColorRect and c != main.waiting_game and not c.has_meta("over_menus"))
	check(seen.is_empty(), "...and nothing else that hasn't said it may be seen there (%s)" % [seen])
	check(main.next_round.visibility_layer == 1 and main.shrine_panel.visibility_layer == 1, "...the countdown and the windows over a menu may")
	m.close()
	await frames(2)
	check(late.all(func(l): return l.visibility_layer == 1), "...there again when it is shut")
	for l in late:
		l.queue_free()
	home()


# ---------------------------------------------------------------- short messages, and what else lies at the foot

func _short_words() -> void:
	room(false, ["Ada", "Bram", "Cleo"])
	main.online_round_start(7, "demon", main.DEMON_SPAWN, "hunting", 170.0)
	m.open("esc")
	main.online_quiet(5)
	check("Nothing from the host" in m.said and m._pill != null, "nothing from the host for a while: it is seen over the paused menu")
	m.said = ""
	main._toast("You're a DEMON! Hide!", 4.0)
	check(m.said == "", "...what tells of the round is not: it says which side one is on")
	main.set_ui_scale(1.0, true)
	check("Text size 100%" in m.said, "...the size of the writing is")
	m.close()
	check(m._pill == null, "the menu is shut: the message goes with it")
	m.open("esc")
	check(m._pill == null, "...and isn't there again with the next one")
	main.online_quiet(6)
	m.close()
	main.online_quiet(7)
	check("7 seconds" in main.center_label.text, "...while one plays it stands in the middle, as ever")
	home()
	main.open_editor()
	main.set_ui_scale(1.0, true)
	check("Text size 100%" in main.editor.status.text and main.editor.status.visible, "in Creative: on Creative's own line")
	main.open_settings_from_editor()
	main.online_quiet(8)
	check("8 seconds" in m.said and m._pill != null, "...and over the settings there")
	main.close_settings()
	main.leave_editor()
	main._editor_map = {}
	home()


func _the_foot() -> void:
	for at in [[Vector2i(1920, 1080), 1.0], [Vector2i(1280, 720), 1.5]]:
		root.size = at[0]
		main.set_ui_scale(at[1])
		var size := "%d x %d, text at %d %%" % [at[0].x, at[0].y, roundi(at[1] * 100.0)]
		room(true, ["Ada", "Bram", "Cleo"])
		main.online_next_round(1, 24.0, ["Bram"], 0)
		load("res://scripts/progress.gd").data()["vouchers"] = 1
		var line: Control = main.next_round
		var strip: Control
		for quests in [[["Survive 1 round as a demon", 120]], []]:
			load("res://scripts/voucher_panel.gd").put_strip(main, {"xp": 85, "lines": [["Played", 40], ["Survived", 45]], "quests": quests})
			await frames(4)
			strip = root.get_meta("award_strip")
			var on := []
			for c in [m.button("Start the round"), m.button("Ready")] + m.find_child("EscDoes", true, false).get_parent().get_children():
				if c == null or not c.is_visible_in_tree() or c.get_global_rect().intersects(strip.get_global_rect()):
					on.append(c)
			check(strip.visible and not line.visible and m._pill == null and on.is_empty() and m.get_global_rect().encloses(strip.get_global_rect()),
					"%s, the lobby after a round: the strip is at the foot, and touches nothing (%s, %s)" % [size, strip.get_global_rect(), on.map(func(c): return c.get_global_rect() if c != null else "?")])
		load("res://scripts/progress.gd").data()["vouchers"] = 0
		m.say("Room code copied. Send it to a friend.")
		await frames(3)
		check(not strip.visible and m._pill != null, "...it makes way for a short message")
		m.go("players")
		m.say("Room code copied. Send it to a friend.")
		await frames(4)
		var pill: Rect2 = m._pill.get_global_rect()
		var count: Rect2 = line.get_global_rect()
		var left: float = strip.left
		check(line.visible and not strip.visible and not pill.intersects(count) and m.get_global_rect().encloses(pill) and m.get_global_rect().encloses(count) and count.size.y > 10.0,
				"...on another page the countdown is at the foot, the message above it, and no strip (%s, %s)" % [pill, count])
		check(under(pill).is_empty() and m._title.modulate.a < 0.1, "...and not on the host's switches: in the title's place (%s)" % [under(pill)])
		m._pill_left = 0.0
		main.online_next_round(0, 0.0, [], 0)
		await frames(4)
		check(m._pill == null and not line.visible and not strip.visible and strip.left == left, "...with neither it still waits: it would lie over the page's own buttons, and its time doesn't run")
		m.back()
		await frames(4)
		check(strip.visible and strip.left < left, "...the lobby: there it is again")
		m.back()
		await frames(2)
		check(m.windows.size() == 1 and not strip.visible, "...not under a window")
		m.shut()
		main.online_round_start(7, "demon", main.DEMON_SPAWN, "hunting", 170.0)
		await frames(2)
		check(m.base == "" and strip.visible, "...in the round it is there")
		m.open("esc")
		await frames(2)
		check(not strip.visible, "...not over the paused menu")
		home()
		await frames(2)
		check(m.at("main") and not strip.visible, "...nor over the main menu")
		strip.get_parent().queue_free()
		await frames(2)
	main.set_ui_scale(1.0)
	root.size = Vector2i(1920, 1080)
	await frames(2)


# ---------------------------------------------------------------- a way in that fails at once

# What can be clicked under this (a hair at its edge doesn't count).
func under(what: Rect2) -> Array:
	var out := []
	for c: Control in m.find_children("*", "Control", true, false):
		if not (c is BaseButton or c is LineEdit or c is Slider) or not c.is_visible_in_tree() or c.is_queued_for_deletion():
			continue
		var at: Rect2 = (c.get_meta("half") if c.has_meta("half") else c).get_global_rect()
		var p := c.get_parent()
		while p != m:
			if p is ScrollContainer:
				at = at.intersection(p.get_global_rect()) if at.intersects(p.get_global_rect()) else Rect2()
			p = p.get_parent()
		if at.has_area() and at.intersects(what.grow(-m.Kit.r(6.5))):
			out.append(c.name if not c is Button or c.text == "" else c.text)
	return out


# A short message lies on nothing one could want to click just then, on any page; and it doesn't jump about.
func _in_nobodys_way() -> void:
	for at in [[Vector2i(1920, 1080), 1.0], [Vector2i(1280, 720), 1.5]]:
		root.size = at[0]
		main.set_ui_scale(at[1])
		var on := []
		var up := []
		home()
		for id in ["main", "play", "join", "create", "custom", "practice", "creative", "quit", "me", "info", "lobby", "players", "esc", "esc_players"]:
			if id == "lobby":
				room(true, ["Ada", "Bram", "Cleo"])
			elif id == "esc":
				main.online_round_start(7, "demon", main.DEMON_SPAWN, "hunting", 170.0)
				m.open("esc")
			elif id != "main":
				m.go(id.trim_prefix("esc_"))
			await frames(3)
			m.say("Room code copied. Send it to a friend.")
			await frames(4)
			var pill: Rect2 = m._pill.get_global_rect()
			if id == "main" and pill.position.y < m.size.y * (0.57 if at[1] == 1.0 else 0.5):   # (title_art.gd SPLASH_LOGO, less the air under it)
				on.append("on the logo")
			if not under(pill).is_empty() or not m.get_global_rect().encloses(pill):
				on.append([id, under(pill)])
			if pill.position.y < m.size.y * 0.75:
				up.append(id)
			for i in 20:
				await frames(1)
				if m._pill.global_position.distance_to(pill.position) > 0.5:
					on.append([id, "it moves", pill, m._pill.get_global_rect()])
					break
			m.say("")
			if id in ["play", "join", "create", "custom", "practice", "creative", "quit", "me", "info"]:
				m.back()
				await frames(1)
		check(on.is_empty() and "main" in up and ("players" in up or at[1] == 1.0), "%d x %d, text at %d %%: a short message lies on no button of any page %s (over the title: %s)" % [at[0].x, at[0].y, roundi(at[1] * 100.0), on, ", ".join(up)])
		home()
	root.size = Vector2i(1920, 1080)
	main.set_ui_scale(1.0)


func _fails_at_once() -> void:
	home()
	main._steam_way = "on"   # (this isn't Steam's build: it can't start, and says so at once)
	for id in ["play", "create", "custom"]:
		m.go(id)
	main.menu_pages["play"].open_the_gates()
	await frames(2)
	check(main.net == null and m.stack.map(func(s): return s[0]) == ["main", "play", "create", "custom"] and m.windows.size() == 1 and m.said != "" and m.said in m.words(),
			"a room that can't be opened: a window says why, over the page it was tried from (%s)" % m.said.left(60))
	m.jump(1)
	m._shut_all()
	m.go("join")
	main.join_address = "KX4PZ"
	main._on_join_pressed()
	await frames(2)
	check(main.net == null and m.at("join") and m.windows.size() == 1, "...and one that can't be joined")
	var play = main.menu_pages["play"]
	m._shut_all()
	m.jump(1)
	for id in ["create", "creative"]:
		m.go(id)
	play._build = "new"
	play.visitors = true
	m.press("Start building")
	await frames(2)
	check(main.net == null and m.at("creative") and m.windows.size() == 1 and play._build == "new" and play.visitors and not main._to_build, "...nor built in: with what was set there")
	m._shut_all()
	m.press("Start building")
	await frames(2)
	check(m.at("creative") and m.windows.size() == 1, "...and it can be tried again")
	play._build = ""
	play.visitors = false
	main._steam_way = ""
	main.join_address = ""
	home()


# ---------------------------------------------------------------- whose map it is

func _made_by() -> void:
	var was: Dictionary = main.map_data
	for at in [[Vector2i(1920, 1080), 1.0], [Vector2i(1280, 720), 1.5]]:
		root.size = at[0]
		main.set_ui_scale(at[1])
		for host in [true, false]:
			for c in [["Pip", "", "by Pip"], ["Pip", "Pip", "by Pip"], ["Pip", "Juno", "by Pip, saved by Juno"], ["", "Juno", "saved by Juno"], ["", "", ""], ["Halos & Horns", "", ""]]:
				var its := was.duplicate()
				its["author"] = c[0]
				its["saved_by"] = c[1]
				main.map_data = its
				room(host, ["Ada", "Bram", "Cleo"])
				main._to_build = host
				main._house_told = main.house_now() if not host else {}
				m.redraw()
				await frames(3)
				var by: Label = m.find_child("By", true, false)
				var map: Control = m.find_child("Map", true, false)
				var all: bool = map.get_node("Words").get_children().all(func(l): return not l.visible or map.get_global_rect().encloses(l.get_global_rect()))
				if by.text != c[2] or by.visible != (c[2] != "") or not all or m.overflow() != "":
					check(false, "%s sees whose map it is: \"%s\" (it says \"%s\"; all of it on the map's picture: %s) %s" % ["the host" if host else "a guest", c[2], by.text, all, m.overflow()])
	check(true, "the lobby says who made the map and who saved it, to everybody, and nothing about the game's own")
	main._house_told = {}
	main.map_data = was
	main.set_ui_scale(1.0)
	root.size = Vector2i(1920, 1080)
	home()
	var its_card = main.menu_pages["realm"].its()
	var data = load("res://scripts/realm_data.gd")
	data.keep("user://maps/made_up.json", 0, {"by": "Pip", "saved_by": "Juno", "half": 24.0, "time": "day", "weather": "clear", "pieces": 9, "shrine": true})
	check(its_card.by({"path": "user://maps/made_up.json", "name": "Made up", "built_in": false, "shared": true}) == "by Pip, saved by Juno, shared folder", "...and so does its card")
	data._heads.erase("user://maps/made_up.json")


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
	main.wardrobe_presets[0]["name"] = "Look 1"   # (saved without a name)
	all = lobby.finished_outfits("angel")
	main.outfits["angel"] = mix.duplicate()
	check(all.filter(func(e): return e[1] == mix) == [["", mix]] and lobby._outfit_name("angel") == "A look of yours", "...without a name: still in the list, once, by its picture")
	main.wardrobe_presets.append({"name": "Look 2", "team": "angel", "outfit": have[0][1].duplicate(), "v": preload("res://scripts/look_backups.gd").V})
	check(lobby.finished_outfits("angel").filter(func(e): return e[1] == have[0][1]) == [have[0]], "a whole set saved without a name is there once, by the set's name")
	main.wardrobe_presets.clear()
	unlocks.force_all = all_was
	home()


# Every whole set one owns can be worn from the lobby, and the list is there at once.
func _whole_sets() -> void:
	var unlocks = load("res://scripts/unlocks.gd")
	var all_was = unlocks.force_all
	unlocks.force_all = false
	load("res://scripts/progress.gd").reset_memory()
	unlocks.deal_starters()
	main.set_outfits({})
	room(true, ["Ada", "Bram"])
	var lobby = main.menu_pages["lobby"]
	var named := func() -> Array: return lobby.finished_outfits("demon").map(func(e): return e[0]).filter(func(n): return n != "Your own mix")
	var few: Array = named.call()
	var sets: Array = Characters.matching_sets("demon")
	var own: int = unlocks.owned_starters("demon").size()
	var whole := func() -> Array: return sets.filter(func(s): return unlocks.look_owned(s[1], "demon")).map(func(s): return s[0]).filter(func(n): return not n in few.slice(0, own))
	check(own == 2 and few.size() >= 2 and few.slice(own) == whole.call(), "with two starter sets: those, then what else everybody has whole (%s)" % [few])
	var fresh: Array = sets.filter(func(s): return not unlocks.look_owned(s[1], "demon")).slice(0, 2)   # (two: the last on the list is saved below, and it mustn't be the new one)
	var new_one: Array = fresh[0]
	for f in fresh:
		for slot in ["head", "upper", "lower"]:
			unlocks.grant([unlocks.item_for("demon", slot, f[1][slot])], false)
	var last: Array = lobby.finished_outfits("demon")[-1]
	main.wardrobe_presets.append({"name": "Kept", "team": "demon", "outfit": last[1].duplicate(), "v": preload("res://scripts/look_backups.gd").V})
	var now: Array = named.call()
	check(new_one[0] in now and now == few.slice(0, own) + ["Kept"] + whole.call().filter(func(n): return n != last[0]), "a whole set more: it stands after the saved looks, by its name, and one that is saved is there once (%s)" % [now])
	lobby._wear("demon", lobby.finished_outfits("demon").filter(func(e): return e[0] == new_one[0])[0][1])
	check(lobby._outfit_name("demon") == new_one[0], "...and can be worn")
	main.wardrobe_presets.clear()
	unlocks.force_all = true
	var t := Time.get_ticks_usec()
	var all: Array = lobby.finished_outfits("demon")
	var took := (Time.get_ticks_usec() - t) / 1000.0
	check(sets.all(func(s): return all.any(func(e): return e[0] == s[0])), "with everything owned: every set there is (%d)" % all.size())
	t = Time.get_ticks_usec()
	m.redraw()
	print("the list took %.1f ms, the whole lobby %.1f ms" % [took, (Time.get_ticks_usec() - t) / 1000.0])
	check(took < 60.0, "...and the list is made at once (%.1f ms)" % took)
	unlocks.force_all = all_was
	main.set_outfits({})
	home()


# Two random skills every round (Dec 29): the switch, what the lobby shows of it, and what stays as it was.
func _by_chance() -> void:
	room(true, ["Ada", "Bram"])
	var was: Dictionary = main.loadout.duplicate(true)
	main.loadout = {"angel": ["dash", "cherub"], "demon": ["fire", "fly"]}
	main._apply_loadout()
	var lobby = main.menu_pages["lobby"]
	m.redraw()
	await frames(2)
	check(m.find_child("Skill_angel_random", true, false) == null, "chance is off until somebody asks for it")
	lobby._pick_skills("angel")
	await frames(2)
	var chance = m.find_child("Random", true, false)
	check(chance != null and not chance.button_pressed, "Pick Two Skills has a switch for it")
	chance.button_pressed = true
	await frames(3)
	var drawn: Array = main.player.loadout["angel"].duplicate()
	check(main.shuffle_skills == {"angel": true, "demon": false} and main.loadout == {"angel": ["dash", "cherub"], "demon": ["fire", "fly"]} and drawn == main.skills_now()["angel"] and drawn[0] != drawn[1] and not "" in drawn
			and main.player.loadout["demon"] == ["fire", "fly"], "switched on: two drawn for the angel, the picks kept, the demon's untouched (%s)" % "+".join(drawn))
	check(m.find_children("Off_*", "", true, false).is_empty(), "...no card is lit: which two it is comes with the round")
	check(main._settings.get_value("skills", "shuffle") == {"angel": true, "demon": false} and main._settings.get_value("skills", "angel") == ["dash", "cherub"], "...the switch is saved, and the picks as they were")
	m._shut_all()
	m.redraw()
	await frames(2)
	var one: Control = m.find_child("Skill_angel_random", true, false)
	check(one != null and m.find_child("Skill_demon_random", true, false) == null and not main.Skills.label(drawn[0]) in one.text and m.overflow() == "", "the lobby says so for that side alone %s" % m.overflow())
	# what is on in this room, and no more
	main.host_sets.change(drawn[0], false)
	main._check_round_skills()
	check(not drawn[0] in main.skills_now()["angel"] and not "" in main.skills_now()["angel"], "one of the two switched off by the host: another is drawn (%s)" % "+".join(main.skills_now()["angel"]))
	main.host_sets.change(drawn[0], true)
	# the same after a start of the game
	main._save_settings()
	main.shuffle_skills = {"angel": false, "demon": false}
	main._load_settings()
	check(main.shuffle_skills == {"angel": true, "demon": false} and main.loadout["angel"] == ["dash", "cherub"], "kept from one evening to the next")
	# a card clicked: one's own picks again
	lobby.pick_skill("angel", "cherub")
	check(not main.shuffle_skills["angel"] and main.loadout["angel"] == ["dash", "cherub"] and main.player.loadout["angel"] == ["dash", "cherub"], "one of one's own clicked: chance is off, and the two are back on the keys they had")
	main.set_random_skills("angel", true)
	lobby.pick_skill("angel", "leap")
	check(not main.shuffle_skills["angel"] and main.loadout["angel"] == ["cherub", "leap"] and main.player.loadout["angel"] == ["cherub", "leap"], "...another one: in place of the first, as ever")
	main.loadout = was
	main._apply_loadout()
	home()


# What a new player starts with (Ted, Dec 29), and nobody else.
func _first_skills() -> void:
	home()
	var was: Dictionary = main.loadout.duplicate(true)
	main.SafeFile.forget(main.SETTINGS_PATH)
	main._settings.clear()
	main._load_settings()
	check(main.loadout == {"angel": ["cherub", "dash"], "demon": ["minion", "fly"]} and main.shuffle_skills == {"angel": false, "demon": false}, "a new player: Cherub and Dash, Minion and Fly, and no chance")
	var file := ConfigFile.new()
	for e in [["version", 2], ["angel", ["dash", "cherub"]], ["demon", ["possess", "fly"]], ["shuffle", "nonsense"]]:
		file.set_value("skills", e[0], e[1])
	main.SafeFile.save_config(file, main.SETTINGS_PATH)
	main._load_settings()
	check(main.loadout == {"angel": ["dash", "cherub"], "demon": ["guise", "fly"]} and main.shuffle_skills == {"angel": false, "demon": false}, "somebody who has played before keeps what they had, with Skin Swap for the Possess of old (%s)" % main.loadout)
	for e: Array in [[["fly", "possess"], ["fly", "guise"]], [["possess", "guise"], ["minion", "guise"]], [["guise", "possess"], ["guise", "minion"]], [["possess", "possess"], ["guise", ""]], [["possess", ""], ["guise", ""]], [["minion", "teleport"], ["minion", "teleport"]], [[7, "possess"], ["", "guise"]]]:
		var now: Array = main.Skills.clean_loadout("demon", e[0])
		check(now == e[1], "...%s: %s" % [e[0], now])
	main.SafeFile.forget(main.SETTINGS_PATH)
	main._settings.clear()
	main.loadout = was
	main._apply_loadout()


# Create a Game (Sara, Dec 29): Custom Server on the left, Creative on the right.
func _doors() -> void:
	home()
	m.go("create")
	await frames(3)
	var at := func(what: String) -> float: return m.button(what).get_global_rect().get_center().x
	check(at.call("Custom Server") < at.call("Practice Alone") and at.call("Practice Alone") < at.call("Creative Session"), "Create a Game: Custom Server, Practice Alone, Creative Session")
	for e in [["Custom Server", "custom"], ["Creative Session", "creative"]]:
		m.press(e[0])
		await frames(2)
		check(m.at(e[1]), "...%s opens its own page" % e[0])
		await press(KEY_ESCAPE)
	home()


func _empty_place() -> void:
	room(true, ["Ada", "Bram"])
	var was: Array = main.loadout["angel"].duplicate()
	var lobby = main.menu_pages["lobby"]
	main.loadout["angel"] = ["dash", "cherub"]
	lobby._pick_skills("angel")
	var off: BaseButton = m.find_child("Off_dash", true, false)
	check(off != null and m.find_child("Off_cherub", true, false) != null and m.find_children("Off_*", "", true, false).size() == 2, "a skill one has can be taken off again")
	off.pressed.emit()
	check(main.loadout["angel"] == ["", "cherub"] and main.player.loadout["angel"] == ["", "cherub"] and main._settings.get_value("skills", "angel") == ["", "cherub"], "...its place stays empty, and is saved so")
	m._shut_all()
	m.redraw()
	await frames(3)
	check(m.button("Pick a skill") != null and m.overflow() == "", "...the lobby says there is one to pick")
	lobby.pick_skill("angel", "dash")
	check(main.loadout["angel"] == ["dash", "cherub"], "...the next one picked goes there")
	main.loadout["angel"] = was
	main._apply_loadout()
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
const EVERY := ["join", "create", "custom", "practice", "creative", "quit", "me", "rules", "rotation", "wardrobe", "inventory", "settings", "report", "info", "credits", "notices", "tutorials", "lesson", "lore", "news", "realm", "land", "next", "surprise"]
const ELSEWHERE := ["main", "play", "lobby", "players", "esc", "maps", "building", "over", "box27"]   # ("maps" leads to "rotation" or the map; "building" and "over" lie under a page of another place; the desk of Box 27 has its own ways out: test_box27.gd)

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
		realm.its().hall()
		await look("the Truce Hall's card", bad)
		m._shut_all()
		Progress.give_choice("a_test")
		for id in ["me", "inventory", "play"]:   # (each has a button for a special voucher)
			m.jump(0)
			m.go(id)
			await look(id + " with a special voucher", bad)
		main.menu_pages["wardrobe"].special()
		await look("the special voucher", bad)
		m._shut_all()
		Progress.data()["choices"].erase("a_test")
		m.jump(0)
		m.go("custom")
		main.room_password = "Swordfish"
		m.redraw()
		await look("custom with a password", bad)
		main.room_password = ""
		m.press("Connection")
		await look("the connection", bad)
		m._shut_all()
		main.menu_pages["play"].visitors = true
		m.jump(0)
		m.go("creative")
		await look("creative with visitors", bad)
		main.menu_pages["play"].visitors = false
		for host in [true, false]:
			var who := "host" if host else "guest"
			room(host, View.LONG)
			await look("the lobby, " + who, bad)
			if host:
				main._to_build = true
				m.redraw()
				await look("the lobby after building", bad)
				main._to_build = false
			m.go("players")
			await look("the players, " + who, bad)
			if host:
				main.building_online = true
				m.redraw()
				await look("the players while one builds", bad)
				main.building_online = false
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
	for words in ["Start building", "Open the gates", "Done"]:   # (what one came for: never only after scrolling down)
		var b: Control = m.button(words)
		var on: Node = b.get_parent() if b != null else null
		while on != null and on != m:
			if on is ScrollContainer and not on.get_global_rect().grow(1.0).encloses(b.get_global_rect()):
				bad.append("%s: \"%s\" is out of sight" % [what, words])
			on = on.get_parent()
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
