# Pictures of the menus as the real game shows them (Dec 28). Hidden only, with invented names, and never the mouse:
#   powershell -File tools/render_hidden.ps1 -s res://tools/menu_view.gd -- --out=<folder> [--size=3440x1440] [--text=150] [--only=main,play,lobby_host] [--names=16] 
#   ("loading": the loading screen's last moment; "main_heaven", "main_hell": with something of that side pointed at)
# Every page is put up the way the game does it (main.gd's own functions); a room is a net that never calls anybody.
extends SceneTree

class Main extends "res://scripts/main.gd":
	func _refresh_mouse() -> void:   # (never asks for it)
		menus.sync()
		player.input_enabled = false
	func _save_settings() -> void: pass   # (what a picture needs stays out of the settings of whoever uses this PC)


class Net extends "res://scripts/net_game.gd":   # a room nobody can come to: it never calls anybody
	func _ready() -> void:
		set_process(false)
		set_physics_process(false)
	var way := "relay"   # ("": hosting by address)
	func room_on() -> String: return way
	func my_ping() -> int: return 41
	func send_outfits(_o) -> void: pass
	func send_loadout(_l) -> void: pass
	func leave() -> void: pass


const NAMES := ["Ada", "Bram", "Cleo", "Dov", "Edda", "Finn", "Gus", "Hana"]
const LONG := ["Archibald Featherstonehaugh", "Bartholomew the Unready", "Countess Marguerite IV", "Doc Quillfeather", "Edda", "Finn", "Gwendolyn of the Marsh", "Hana", "Ignatius Longbottom Jr.",
		"Jo", "Kazimierz Wolanski", "Lord Whiskerton III", "Magnificent Maximilian", "Nell", "Oberon Applethwaite", "Persephone Nightingale"]

# The map pages (menu_realm.gd). 21, 32, 33, 34: numbered as in the drawings they were built from.
const LANDS := ["32_map", "33_land", "34_map_card", "21_next_map", "land_heaven", "land_hell", "land_names", "card_angel", "card_demon", "card_boat", "harbor", "harbor_boats", "harbor_empty",
		"surprise", "surprise_won", "map_shown", "pick_a_map", "map_guest", "map_paused", "hall_card", "hall_paused"]

var out := ""
var main
var size := Vector2i(1920, 1080)
var tail := ""
var tab := "sets"                # of the Wardrobe


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args():
		o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	out = o.get("out", "res://tools/previews/menus")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	if o.has("size"):
		size = Vector2i(int(o["size"].get_slice("x", 0)), int(o["size"].get_slice("x", 1)))
	root.size = size
	AudioServer.set_bus_mute(0, true)
	main = load("res://main.tscn").instantiate()
	main.set_script(Main)
	root.add_child(main)
	if not main.booted:
		await main.boot_done
	main.my_name = "Ada"
	main._offer_due = false
	main.report_offered = false
	var mine: Dictionary = load("res://scripts/progress.gd").data()   # (somebody who has played a while; nothing here is anybody's own)
	mine["level"] = 14
	mine["xp"] = 310
	mine["vouchers"] = 1
	main.set_ui_scale(float(o.get("text", "100")) / 100.0)
	if o.get("text", "100") != "100":
		tail += "_text" + o["text"]
	main.wardrobe_presets = []
	for team in ["angel", "demon"]:
		for s in main.Characters.matching_sets(team).slice(3, 6):
			main.wardrobe_presets.append({"name": s[0], "team": team, "outfit": s[1], "v": 1})
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 40000 and (main.title_screen == null or not main.title_screen.built() or main.map_pending()):
		await process_frame
	await _wait(1.5)
	var only: PackedStringArray = o.get("only", "main,play,join,create,custom,practice,creative,quit,info,tutorials,lesson,lesson_skill,lesson_power,lesson_rest,lesson_shrine,lore,news,me,wardrobe,wardrobe_demon,wardrobe_more,inventory,inventory_spares,voucher,won,rules,lobby_host,lobby_guest,players_host,players_guest,skills,outfits,leave,esc,esc_host,esc_practice,joining,password,welcome,connection,update," + ",".join(LANDS)).split(",")
	var names: Array = LONG if o.get("names", "") == "16" else NAMES
	if o.has("names"):
		tail += "_full"
	for what in only:
		await _show(what, names)
		await _wait(12.0 if what.begins_with("wardrobe") or what.left(6) in ["angel_", "demon_"] else 5.0 if what in ["looks", "look_save", "look_about", "looks_many", "look_delete", "outfits_many", "shrine_many", "lobby_chance", "lobby_host", "lobby_wings", "lobby_guest", "lobby_built", "outfits", "inventory", "inventory_spares", "voucher", "won"] or what in LANDS else 1.6)
		await _shot(what)
		if what in ["loading", "start"]:
			_loading.queue_free()
		elif what == "award":   # (it stays for a while: not over the next page's picture)
			root.get_meta("award_strip").get_parent().queue_free()
	OS.kill(OS.get_process_id())


func _wait(secs: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		await process_frame


func _room(host: bool, names: Array) -> void:
	_menu()
	var n := Net.new()
	n.name = "Net"
	n.main = main
	n.is_host = host
	main.net = n
	main.add_child(n)
	main.mode = "online"
	main.my_name = names[0 if host else 2]
	main._room_code = "KX4PZ"
	main.scoreboard_rows = []
	for i in names.size():
		n.peers[i + 1] = {"name": names[i], "in_round": false, "role": "angel"}
		main.scoreboard_rows.append([names[i], "angel", -1 if i == 0 else 24 + i * 7, [], false, i == (0 if host else 2), i == 0])
	main.lobby_log = []
	main._lobby_line(names[1], "one more, then I have to feed the cat", main.menus.Kit.CREAM)
	main._lobby_line(names[2], "that barrel was me the whole time", main.menus.Kit.CREAM)
	main.close_pause()
	main.online_next_round(1, 24.0, names.slice(1, 6), 0)
	main.online_lobby(names, "lobby")


# A host who has saved some rules and rotations, with something changed since.
func _house() -> void:
	main._settings = ConfigFile.new()
	var sets = main.host_sets
	sets.load_from(main._settings)
	for s in [["Kids' night", {"hide": 45.0, "damage": 0.5}], ["Hard mode", {"hunt": 120.0}], ["Party night", {"hunt": 240.0, "angel_speed": 1.1, "dash": false, "fire": false}]]:
		sets.rules.choose(sets.STANDARD)
		sets.change_all(s[1])
		sets.rules.save(s[0])
	sets.change_all({"cd_cherub": 1.5, "pu_rate": 1.5, "fear": false})
	sets.maps.save("Friday maps")
	for e in main.MapData.list_maps():
		if e["name"] in ["Cloud Nine", "Lost & Found"]:
			sets.put_map(e, false, main.MapData.list_maps())


func _menu() -> void:
	if main.net != null:
		main._show_menu("", [["main", "main_says", null]])
	main.menus._shut_all()
	main.my_name = "Ada"
	if main.menus.base != "main" or main.mode != "menu":
		main._show_menu("", [["main", null]])
	while main.menus.stack.size() > 1:
		main.menus.back()


var _loading: CanvasLayer

# Community maps by invented people.
func _boats() -> Array:
	var data = load("res://scripts/realm_data.gd")
	var all := []
	for i in 14:
		var called: String = ["Battleground", "Holy Haven", "Barrel Boulevard", "The Leaning Bakery", "Cheese Cellar", "Two Trees and a Tractor", "Grandma's Attic, but Bigger", "Castle Crumb", "Pumpkin Parking", "Mostly Stairs",
				"Duck Pond Deluxe", "The Long Lunch", "Sofa Canyon", "Goat Bridge"][i]
		all.append({"path": "user://maps/made_up_%d.json" % i, "name": called, "built_in": false, "shared": i % 3 != 2})
		data.keep(all[-1]["path"], 0, {"by": ["Pip", "Marrow", "Juno", "Tilly", "Oskar"][i % 5], "half": 24.0 + i * 3 % 26, "time": ["day", "dusk", "night"][i % 3], "weather": ["sunny_cloudy", "rain", "snow", "clear"][i % 4],
				"pieces": 200, "shrine": true})
	return all


func _land(what: String, names: Array) -> void:
	var its = main.menu_pages["realm"].its()
	if what in ["21_next_map", "surprise", "surprise_won"]:
		_room(true, names)
	elif what == "map_guest":
		_room(false, names)
	elif what in ["map_paused", "hall_paused"]:
		_menu()
		main.start_practice()
		await _wait(1.0)
		main.menus.open("esc")
	else:
		_menu()
		main.menus.go("info" if what != "pick_a_map" else "practice")
	await _wait(0.2)
	its.pictures = not what in ["land_names", "harbor_boats"]
	its.maps = its.MapData.list_maps().filter(func(e): return e["built_in"]) + (_boats() if what != "harbor_empty" else [])
	its.boats = its.maps.filter(func(e): return not e["built_in"])
	main.open_maps("next" if what in ["21_next_map", "pick_a_map"] else "")
	var card := ""
	match what:
		"33_land", "land_names", "34_map_card":
			main.menus.go("land", "amp")
			card = "res://maps/restless_acre.json" if what == "34_map_card" else ""
		"land_heaven", "card_angel":
			main.menus.go("land", "angel")
			card = "res://maps/cloud_nine.json" if what == "card_angel" else ""
		"land_hell", "card_demon", "map_paused":
			main.menus.go("land", "demon")
			card = "res://maps/undercroft.json" if what == "card_demon" else ""
		"harbor", "harbor_boats", "harbor_empty", "card_boat":
			main.menus.go("land", "harbor")
			card = its.boats[0]["path"] if what == "card_boat" else ""
		"surprise", "surprise_won", "map_shown":
			main.menus.go("surprise", {})
			if what != "surprise":
				await _wait(3.0)
				its.cards[1].pressed.emit()
			if what == "map_shown":
				main.menus.press("Show it on the map")
	if card != "":
		await _wait(1.5)
		its.card(card)
	elif what.begins_with("hall_"):   # (the Truce Hall, with Box 27 in it)
		await _wait(1.5)
		its.hall()
	await _wait(0.5)
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 30000 and not (its.shelf.has_all(its.shelf.names()) and (its.stage == null or its.stage.shelf.has_all(its.stage.shelf.names()))):
		await process_frame
	print("%s: its pictures after %.1f s more" % [what, (Time.get_ticks_msec() - t) / 1000.0])


func _show(what: String, names: Array) -> void:
	if what.left(6) in ["angel_", "demon_"]:   # (angel_crown, demon_looks...: a tab of the Wardrobe)
		tab = what.substr(6)
		_wardrobe(what.left(5), false)
		tab = "sets"
	elif what in LANDS:
		await _land(what, names)
		return
	match what:
		"loading":
			_menu()
			_loading = load("res://scripts/loading_screen.gd").new()
			root.add_child(_loading)
			_loading.step(1.0, "title")
			var t := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t < 40000 and _loading._dawn < 0.999:
				await process_frame
		"main": _menu()
		"main_says":   # (a short message there)
			_menu()
			main.menus.say("Room code copied. Send it to a friend.", 60.0)
		"main_heaven", "main_hell": _menu(); main.menus._lamp("L" if what == "main_heaven" else "R")
		"play", "quit", "info", "me": _menu(); main.menus.go(what)
		"wardrobe", "wardrobe_demon", "wardrobe_more": _wardrobe("demon" if what == "wardrobe_demon" else "angel", what == "wardrobe_more")
		"inventory", "inventory_spares", "voucher", "won": await _mine(what)
		"box27", "me_special", "special", "special_picked", "special_won":
			_menu()
			if what == "box27":   # (the desk, before the box is opened)
				main.menus.go("info")
				main.open_maps()
				main.open_box27()
				return
			var Progress = load("res://scripts/progress.gd")
			Progress.data()["choices"].erase("a_picture")
			Progress.give_choice("a_picture")
			main.menus.go("me")
			if what != "me_special":
				main.menu_pages["wardrobe"].special()
				await _wait(3.0)
				var page = main.menus.windows[-1]["node"].find_children("*", "VBoxContainer", true, false).filter(func(c): return c.get_script() == load("res://scripts/choice_page.gd"))[0]
				if what != "special":
					page._grid.get_child(3).pressed.emit()
				if what == "special_won":
					page._keep.pressed.emit()
		"join", "create": _menu(); main.menus.go("play"); main.menus.go(what)
		"tutorials", "lore", "news": _menu(); main.menus.go("info"); main.menus.go(what)
		"lesson", "lesson_skill", "lesson_vacuum", "lesson_power", "lesson_rest":
			_menu(); main.menus.go("info"); main.open_tutorial()
			main.menu_pages["info"].go_lesson({"lesson": "round_angel", "lesson_skill": "guise", "lesson_vacuum": "vacuum", "lesson_power": "sense", "lesson_rest": "rest_demon"}[what])
			await _lesson_plays()
		"lesson_shrine":   # (over a round, from the "?" of the shrine's window)
			_menu()
			main.role = "angel"
			main.start_practice()
			await _wait(1.0)
			main.state = main.State.HIDING
			main._try_open_shrine()
			main.open_tutorial(main._shrine_pick[0])
			await _lesson_plays()
		"custom", "practice", "creative", "connection":
			_menu(); main.menus.go("play"); main.menus.go("create")
			main.menus.go(what if what != "connection" else "custom")
			if what == "connection":
				main.menus.press("Connection")
		"rules", "rules_room", "rules_general", "rules_angels", "rules_demons", "rules_skills", "rules_dskills", "rules_powerups", "rules_name", "rules_ask", "maps", "maps_demon", "maps_harbor", "maps_name":
			_house()
			_menu(); main.menus.go("play"); main.menus.go("create"); main.menus.go("custom")
			if what.begins_with("rules"):
				main.menus.go("rules")
				var tab := what.trim_prefix("rules_")
				if tab in ["name", "ask"]:
					main.host_sets.change("demon_speed", 1.2)
					main.menus.press("Save as..." if tab == "name" else "Standard")
				elif tab != "rules":
					main.menu_pages["rules"].open(tab)
			else:
				main.menus.go("maps", "rot")
				if what in ["maps_demon", "maps_harbor"]:
					main.menu_pages["maps"]._go_to(what.trim_prefix("maps_"))
				elif what == "maps_name":
					main.menus.press("Save as...")
		"credits", "credits_2", "credits_3", "credits_4":
			_menu(); main.menus.go("info"); main.menus.go("credits")
			await _wait(0.5)
			var s: ScrollContainer = main.menus._page.find_child("Keep_credits", true, false)
			s.scroll_vertical = roundi((int(what.trim_prefix("credits_")) - 1) * s.size.y * 0.92) if what != "credits" else 0
		"notices": _menu(); main.menus.go("info"); main.menus.go("credits"); main.menus.go("notices")
		"flashes", "flashes_on": _menu(); main._warned = false; main.set_setting("soft_flashes", what == "flashes_on"); main._warn_of_flashes()
		"start":
			_menu()
			_loading = load("res://scripts/loading_screen.gd").new()
			_loading.warns = true
			root.add_child(_loading)
			_loading.step(0.5, "scripts", 0.62)
		"welcome": _menu(); main._offer_due = true; main._offer_tutorial()
		"update":
			_menu()
			main.updater.state = "available"
			main.updater.button_text = "Update to 9.9.9"
			main.updater.changed.emit()
		"lobby_host": _room(true, names)
		"lobby_guest": _room(false, names)
		"lobby_vote", "lobby_vote_waits":   # (the map vote over it: nothing of the lobby may show through; "waits": we aren't ready yet)
			_room(true, names)
			await _wait(3.0)
			main.next_round.told(1, 24.0, names.slice(1, 3) if what == "lobby_vote_waits" else names.slice(0, 2), 0)
			main.vote_screen = load("res://scripts/vote_screen.gd").open(main, main.hud_layer, ["cloud_nine", "battleground_polished", "lava_swamp"].map(func(id): return ["res://maps/%s.json" % id, main.MapData._name_in("res://maps/%s.json" % id), ""]), [1, 2, 0])
		"lobby_wings":   # (the widest wings there are, in the middle of a stretch)
			for e in [["angel", "Rowan"], ["demon", "Prismatic Fiend"]]:
				main.outfits[e[0]] = main.Characters.clean_outfit(main.Characters.matching_sets(e[0]).filter(func(s): return s[0] == e[1])[0][1], e[0])
			_room(true, names)
			var its: Dictionary = main.menu_pages["lobby"]._figures
			var t := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t < 90000 and its.values().any(func(f): return not is_instance_valid(f.model) or str(f.model.get("pending")) != "" or f.model.get("_wm") == null):
				await process_frame
			for f in its.values():
				var wings = f.model.get("_wm")
				wings._event = "stretch"
				wings._event_side = 0
				wings._event_len = 1000.0   # (it holds there)
				wings._event_t = 460.0
		"lobby_built", "lobby_guest_by":   # (a room opened for building; and whose map it is)
			_room(what == "lobby_built", names)
			main._to_build = what == "lobby_built"
			main.map_data = main.map_data.duplicate()
			main.map_data["author"] = "Pip"
			main.map_data["saved_by"] = "Juno"
			main.menus.open("lobby", main._way_in())
		"creative_visitors":
			_menu(); main.menus.go("play"); main.menus.go("create")
			main.menu_pages["play"].visitors = true
			main.menus.go("creative")
		"creative_menu", "creative_menu_direct", "players_building":   # (over Creative, with visitors)
			_room(true, names)
			main.net.phase = "building"
			main.begin_building_host()
			await _wait(1.0)
			if what == "creative_menu_direct":
				main._room_code = ""
				main._public_ip = "203.0.113.7"
				main.net.way = ""
			if what == "players_building":
				main.open_players_from_editor()
			else:
				main.editor.ask_leave()
		"foot":   # (the countdown on another page, a short message, and the strip after a round waiting for both)
			_room(true, names)
			load("res://scripts/voucher_panel.gd").show_award(main, {"xp": 85, "lines": [["Played", 40], ["Survived", 45]], "quests": []})
			main.menus.go("players")
			main.menus.say("Room code copied. Send it to a friend.", 60.0)
		"players_host", "players_guest": _room(what == "players_host", names); main.menus.go("players")
		"lobby_chance", "skills_chance":   # (two random skills every round, for the angel)
			_room(true, names)
			main.set_random_skills("angel", true)
			main.menus.redraw()
			if what == "skills_chance":
				main.menu_pages["lobby"]._pick_skills("angel")
		"looks", "look_save", "look_about":   # (saved looks, some with a name)
			var had: Array = main.wardrobe_presets
			main.wardrobe_presets = had.duplicate(true)
			for i in had.size():
				main.wardrobe_presets[i]["name"] = ["Look 1", "Sunday Best", "Look 2", "Look 3", "The Quite Long Friday One", "Look 4"][i]
			tab = "looks"
			_wardrobe("demon", false)
			tab = "sets"
			main.wardrobe_presets = had
			if what != "looks":
				var w = main.menu_pages["wardrobe"].shown
				if what == "look_about":
					w._wear(w._saved(w.presets.filter(func(p): return p["team"] == "demon")[1], "demon"))
				main.menus.press("Save this look" if what == "look_save" else "Name this look")
		"looks_many", "look_delete", "outfits_many", "shrine_many":   # (40 saved looks)
			main.wardrobe_presets = []
			for i in 40:
				var sets_: Array = main.Characters.matching_sets("angel")
				main.wardrobe_presets.append({"name": ["Look %d" % (i + 1), "Sunday Best %d" % (i + 1)][i % 2], "team": "angel", "outfit": sets_[i % sets_.size()][1], "v": 1})
			if what.begins_with("look"):
				tab = "looks"
				_wardrobe("angel", false)
				tab = "sets"
				if what == "look_delete":
					main.menus.main.menu_pages["wardrobe"]._sure(main.wardrobe_presets[1])
			elif what == "outfits_many":
				_room(true, names)
				main.menu_pages["lobby"]._pick_outfit("angel")
			else:
				_menu()
				main.role = "angel"
				main.start_practice()
				await _wait(1.0)
				main._fill_shrine_looks()
				main.shrine_panel.visible = true
		"skills", "skills_demon", "outfits":
			main.set_random_skills("demon" if what == "skills_demon" else "angel", false)
			_room(true, names)
			if what.begins_with("skills"):
				main.menu_pages["lobby"]._pick_skills("demon" if what == "skills_demon" else "angel")
			else:
				main.menu_pages["lobby"]._pick_outfit("demon")
		"leave": _room(true, names); main.menus.back()
		"award":   # (the strip after a round, over the lobby)
			_room(true, names)
			load("res://scripts/voucher_panel.gd").show_award(main, {"xp": 85, "lines": [["Played", 40], ["Survived", 45]], "quests": [["Survive 1 round as a demon", 120]]})
		"joining", "password":
			_room(false, names)
			main.joining = "room KX4PZ"
			main.menus.redraw()
			if what == "password":
				main.ask_password(false)
		"esc", "esc_host":
			_room(what == "esc_host", names)
			main.online_round_start(7, "angel", main.ANGEL_SPAWN, "hunting", 170.0)
			main.menus.open("esc")
		"esc_practice":
			_menu()
			main.role = "angel"
			main.start_practice()
			await _wait(1.0)
			main.menus.open("esc")


# Somebody with a good part of everything, in a whole set.
func _wardrobe(team: String, more: bool) -> void:
	_some_pieces()
	var set_ = main.Characters.matching_sets(team).filter(func(s): return load("res://scripts/unlocks.gd").look_owned(s[1], team))[0]
	main.outfits[team] = main.Characters.clean_outfit(set_[1], team)
	_menu()
	main.menus.go("wardrobe")
	var w = main.menu_pages["wardrobe"].shown
	w._set_team(team)
	for t in w.TABS.size():
		if w.TABS[t][0] == tab:
			w._tabs.current_tab = t
	if more:
		main.menus.press("More...")


func _mine(what: String) -> void:
	_some_pieces()
	_menu()
	main.menus.go("inventory")
	var page = main.menus.find_children("Inventory", "", true, false).filter(func(c): return c.get_script() == load("res://scripts/owned_page.gd"))[0]
	if what == "inventory":
		page._choose(load("res://scripts/owned_page.gd").listed()[2]["item"]["id"])
	elif what == "inventory_spares":
		main.menus.find_child("Spares", true, false).button_pressed = true
		main.menus.find_child("Spares", true, false).pressed.emit()
	else:
		load("res://scripts/progress.gd").data()["vouchers"] = 1
		main.menu_pages["wardrobe"].voucher()
		await _wait(0.5)
		var three: Array = main.menus.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("label") and b.is_visible_in_tree())
		three[1].pressed.emit()
		if what == "won":
			main.menus.find_child("Keep", true, false).pressed.emit()


var _have := false

func _some_pieces() -> void:
	if _have:
		return
	_have = true
	var unl := load("res://scripts/unlocks.gd")
	unl.force_all = false
	var all: Array = unl.every_item()
	var d: Dictionary = load("res://scripts/progress.gd").data()
	for i in all.size():
		if i % 3 != 0:
			unl.grant([all[i]["id"]], false)
			d["copies"][all[i]["id"]] = 1 + (i % 7) / 3
	for team in ["angel", "demon"]:   # (and two whole sets of each)
		for s in main.Characters.matching_sets(team).slice(0, 2):
			for slot in ["head", "upper", "lower", "crown", "skin", "trail"]:
				var id: String = unl.item_for(team, slot, s[1].get(slot, ""))
				if id != "":
					unl.grant([id], false)
	d["vouchers"] = 1


# A lesson's clip, well under way.
func _lesson_plays() -> void:
	var t := Time.get_ticks_msec()
	var card: Node = main.menu_pages["info"].card
	while is_instance_valid(card) and card.stage != null and (not card.stage.ready_to_play or card.stage.t < 2.5) and Time.get_ticks_msec() - t < 30000:
		await process_frame


func _shot(what: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var over := []
	for c in main.menus.find_children("*", "Label", true, false):
		if c.is_visible_in_tree() and not c.clip_text and c.autowrap_mode == TextServer.AUTOWRAP_OFF and c.get_combined_minimum_size().x > c.size.x + 2.0:
			over.append(c.text)
	var bad: String = main.menus.overflow()
	print("%s: %s%s%s" % [what, img.get_size(), "  TOO LONG: %s" % [over] if not over.is_empty() else "", "  DOESN'T FIT: " + bad if bad != "" else ""])
	img.save_png("%s/%s%s.png" % [out, what, tail])
