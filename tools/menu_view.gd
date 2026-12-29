# Pictures of the menus as the real game shows them (Dec 28). Hidden only, with invented names, and never the mouse:
#   powershell -File tools/render_hidden.ps1 -s res://tools/menu_view.gd -- --out=<folder> [--size=3440x1440] [--text=150] [--only=main,play,lobby_host] [--names=16]
# Every page is put up the way the game does it (main.gd's own functions); a room is a net that never calls anybody.
extends SceneTree

class Main extends "res://scripts/main.gd":
	func _refresh_mouse() -> void:   # (never asks for it)
		menus.sync()
		player.input_enabled = false


class Net extends "res://scripts/net_game.gd":   # a room nobody can come to: it never calls anybody
	func _ready() -> void:
		set_process(false)
		set_physics_process(false)
	func room_on() -> String: return "relay"
	func my_ping() -> int: return 41
	func send_outfits(_o) -> void: pass
	func send_loadout(_l) -> void: pass
	func leave() -> void: pass


const NAMES := ["Ada", "Bram", "Cleo", "Dov", "Edda", "Finn", "Gus", "Hana"]
const LONG := ["Archibald Featherstonehaugh", "Bartholomew the Unready", "Countess Marguerite IV", "Doc Quillfeather", "Edda", "Finn", "Gwendolyn of the Marsh", "Hana", "Ignatius Longbottom Jr.",
		"Jo", "Kazimierz Wolanski", "Lord Whiskerton III", "Magnificent Maximilian", "Nell", "Oberon Applethwaite", "Persephone Nightingale"]

# The map pages (menu_realm.gd). 21, 32, 33, 34: numbered as in the drawings they were built from.
const LANDS := ["32_map", "33_land", "34_map_card", "21_next_map", "land_heaven", "land_hell", "land_names", "card_angel", "card_demon", "card_boat", "harbor", "harbor_boats", "harbor_empty",
		"surprise", "surprise_won", "map_shown", "pick_a_map", "map_guest", "map_paused"]

var out := ""
var main
var size := Vector2i(1920, 1080)
var tail := ""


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
	var only: PackedStringArray = o.get("only", "main,play,join,create,custom,practice,creative,quit,info,me,rules,lobby_host,lobby_guest,players_host,players_guest,skills,outfits,leave,esc,esc_host,esc_practice,joining,password,welcome,connection,update," + ",".join(LANDS)).split(",")
	var names: Array = LONG if o.get("names", "") == "16" else NAMES
	if o.has("names"):
		tail += "_full"
	for what in only:
		await _show(what, names)
		await _wait(1.6 if not what in ["lobby_host", "lobby_guest", "outfits"] and not what in LANDS else 5.0)
		await _shot(what)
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


func _menu() -> void:
	if main.net != null:
		main._show_menu("", [["main", null]])
	main.menus._shut_all()
	main.my_name = "Ada"
	if main.menus.base != "main" or main.mode != "menu":
		main._show_menu("", [["main", null]])
	while main.menus.stack.size() > 1:
		main.menus.back()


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
	elif what == "map_paused":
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
	await _wait(0.5)
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 30000 and not (its.shelf.has_all(its.shelf.names()) and (its.stage == null or its.stage.shelf.has_all(its.stage.shelf.names()))):
		await process_frame
	print("%s: its pictures after %.1f s more" % [what, (Time.get_ticks_msec() - t) / 1000.0])


func _show(what: String, names: Array) -> void:
	if what in LANDS:
		await _land(what, names)
		return
	match what:
		"main": _menu()
		"play", "quit", "info", "me": _menu(); main.menus.go(what)
		"join", "create": _menu(); main.menus.go("play"); main.menus.go(what)
		"custom", "practice", "creative", "rules", "connection":
			_menu(); main.menus.go("play"); main.menus.go("create")
			main.menus.go(what if not what in ["rules", "connection"] else "custom")
			if what == "rules":
				main.menus.go("rules")
			elif what == "connection":
				main.menus.press("Connection")
		"welcome": _menu(); main._offer_due = true; main._offer_tutorial()
		"update":
			_menu()
			main.updater.state = "available"
			main.updater.button_text = "Update to 9.9.9"
			main.updater.changed.emit()
		"lobby_host": _room(true, names)
		"lobby_guest": _room(false, names)
		"players_host", "players_guest": _room(what == "players_host", names); main.menus.go("players")
		"skills", "outfits":
			_room(true, names)
			if what == "skills":
				main.menu_pages["lobby"]._pick_skills("angel")
			else:
				main.menu_pages["lobby"]._pick_outfit("demon")
		"leave": _room(true, names); main.menus.back()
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


func _shot(what: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var over := []
	for c in main.menus.find_children("*", "Label", true, false):
		if c.is_visible_in_tree() and not c.clip_text and c.autowrap_mode == TextServer.AUTOWRAP_OFF and c.get_combined_minimum_size().x > c.size.x + 2.0:
			over.append(c.text)
	print("%s: %s%s" % [what, img.get_size(), "  TOO LONG: %s" % [over] if not over.is_empty() else ""])
	img.save_png("%s/%s%s.png" % [out, what, tail])
