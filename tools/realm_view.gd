# Pictures of the realm map and the vote (realm_map.gd, vote_screen.gd), hidden and silent, at any size of window.
#   powershell -File tools\render_hidden.ps1 --resolution 1920x1080 -s res://tools/realm_view.gd '--' '--shots=full,angel'
#        '--sizes=1920x1080,1000x700@1.5' --out=C:/x/r          pictures: C:/x/r_1920x1080_full.png ... ("@1.5": the
#        interface that much bigger, as in Settings)
#   by itself, in an empty window (15 s for all of them; --boats=N community maps, made up for the picture):
#        full, hover_angel|amp|demon|harbor|hall, hall (its card open), hall_guest (in a lobby), angel, amp, demon, card:<id>, card2:<id> (its second picture), hover:<id>,
#        harbor, harbor:<id> (the boat with that card chosen, RealmData.HARBOR_CARDS), harbor2:<id>, list, surprise, surprise_won, pot, guest, vote, vote_counts, vote_tie, vote_draw, vote_won
#        --cards: the community maps that have a card lie in the harbor too, and surprise and the vote show them
#   --game: inside the real game: menu, menu_map (opened from it), lobby, lobby_guest, change:<map file> (that map picked: the
#        loading screen, and how long it took)
#   --time: how long it takes to open, to fly to each land and back, the longest frames, the graphics memory
# The game's own pictures show this PC's player name: never hand one on uncut.
extends SceneTree

const RealmMap = preload("res://scripts/realm_map.gd")
const Data = preload("res://scripts/realm_data.gd")
const MapData = preload("res://scripts/map_data.gd")
const NAMES := ["Barrel Boulevard", "The Leaning Bakery", "Cheese Cellar", "Two Trees and a Tractor", "Grandma's Attic, but Bigger", "Castle Crumb", "Pumpkin Parking",
		"Mostly Stairs", "Duck Pond Deluxe", "The Long Lunch", "Sofa Canyon", "Goat Bridge", "Lamp Forest", "The Wrong Museum"]
const MAKERS := ["Pip", "Marrow", "Juno", "Tilly", "Oskar"]

var on: Node
var page: Control
var _last := 0
var _long: Array = []


# What the vote's screen asks the game for, with nothing else.
class Stub extends Node:
	class Next extends Node:
		var ready_names: Array = ["Pip", "Marrow"]
		var left := 24.0
		func seconds_left() -> float: return left
		func is_ready_now() -> bool: return false
		func press() -> void: pass
	class Net extends Node:
		func send_vote(_i: int) -> void: pass
	enum State { LOBBY }
	var state := State.LOBBY
	var mode := "online"
	var building_online := false
	var lobby_panel := Control.new()
	var wardrobe := Control.new()
	var pause_panel := Control.new()
	var rules_panel: Control = null
	var tutorial: Control = null
	var settings_screen: Control = null
	var vote_screen: Control = null
	var next_round := Next.new()
	var net := Net.new()
	var lobby_names: Array = ["Pip", "Marrow", "Juno", "Tilly", "Oskar"]
	func _init() -> void:
		wardrobe.visible = false
		pause_panel.visible = false
		for c in [lobby_panel, wardrobe, pause_panel, next_round, net]:
			add_child(c)


func _initialize() -> void:
	_go.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.trim_prefix("--" + name + "=")
		if a == "--" + name:
			return "1"
	return def


func _process(_delta: float) -> bool:
	var now := Time.get_ticks_msec()
	if _last > 0 and now - _last > 33:
		_long.append(now - _last)
	_last = now
	return false


func _go() -> void:
	if _arg("game", "") != "":
		on = load("res://main.tscn").instantiate()
		root.add_child(on)
		while not on.booted or on.map_pending():
			await process_frame
		await create_timer(2.5).timeout
	else:
		on = Stub.new()
		root.add_child(on)
	if _arg("time", "") != "":
		await _time()
	for size in _arg("sizes", "1920x1080").split(","):
		root.size = Vector2i(int(size.get_slice("x", 0)), int(size.get_slice("x", 1).get_slice("@", 0)))
		root.content_scale_factor = float(size.get_slice("@", 1)) if "@" in size else 1.0
		await create_timer(0.2).timeout
		for what in _arg("shots", "").split(",", false):
			await _shot(what, size.replace("@", "_ui").replace(".", "_"))
	if _arg("game", "") != "":
		await _wait(func(): return not on.map_pending() and on._map_screen == null, 90.0)
	OS.kill(OS.get_process_id())


func _opts(what: String) -> Dictionary:
	var maps: Array = MapData.list_maps().filter(func(m): return m["built_in"])
	if _arg("cards", "") != "":
		for id: String in Data.HARBOR_CARDS:
			var its: Array = Data.HARBOR_CARDS[id]
			var file := "user://maps/%s.json" % id
			maps.append({"path": file, "name": its[Data.SPOT], "built_in": false, "shared": true})
			Data.keep(file, 0, {"by": MAKERS[maps.size() % MAKERS.size()], "half": its[Data.SIZE].to_float() * 0.5, "time": "day", "weather": "clear", "pieces": 200, "shrine": true})
	for i in int(_arg("boats", "0")):
		var path := "user://maps/made_up_%d.json" % i
		maps.append({"path": path, "name": NAMES[i % NAMES.size()], "built_in": false, "shared": i % 3 == 2})
		Data.keep(path, 0, {"by": MAKERS[i % MAKERS.size()], "half": 24.0 + i * 3 % 26, "time": ["day", "dusk", "night"][i % 3], "weather": ["sunny_cloudy", "rain", "snow", "clear"][i % 4],
				"pieces": 200, "shrine": true})
	return {"maps": maps, "can_pick": not what in ["guest", "hall_guest"], "room": not what in ["hall", "hover_hall"], "box": what in ["hall", "hover_hall"], "votes": true, "here": "res://maps/playground.json", "home": "res://maps/cloud_nine.json", "pot": {}}


func _wait(until: Callable, most := 6.0) -> void:
	var t := Time.get_ticks_msec()
	while not until.call() and Time.get_ticks_msec() - t < most * 1000.0:
		await process_frame


func _there() -> void:
	await _wait(func(): return page._lit >= 1.0 and not page.flying() and (page.land == "" or page._mix[page.land] >= 1.0) and page.shelf.has_all(page.shelf.names()))


func _point_at(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p * page._k
	e.global_position = e.position
	root.push_input(e, true)


func _shot(what: String, size: String) -> void:
	if what.begins_with("vote") and _arg("game", "") == "":
		await _vote(what)
	elif _arg("game", "") != "":
		await _game(what)
	else:
		await _page(what)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := "%s_%s_%s.png" % [_arg("out", "realm"), size, what.replace(":", "_")]
	root.get_texture().get_image().save_png(path)
	print("saved %s" % path)
	if page != null:
		page.close()
		page = null
	if on.vote_screen != null:
		on.vote_screen.close()
	await process_frame


func _page(what: String) -> void:
	page = RealmMap.open(root, _opts(what))
	await _there()
	var id := what.get_slice(":", 1)
	var path := ""
	for p in page._of:
		if page._of[p].get("id", "") == id:
			path = p
	match what.get_slice(":", 0):
		"hover_angel", "hover_amp", "hover_demon", "hover_harbor", "hover_hall":
			var k := what.trim_prefix("hover_")
			var tag: Array = page._doc["harbor"]["lamp"] if k == "harbor" else {"angel": [800, 640], "amp": [756, 409], "demon": [936, 589], "hall": [500, 560]}[k]
			_point_at(page._on_screen(k, tag[0], tag[1]))
		"angel", "amp", "demon":
			page.go(what)
		"hall", "hall_guest":
			page.open_hall()
		"card", "card2":
			page.go(page._of[path]["land"], path)
			await _there()
			if what.begins_with("card2"):
				page._pic = 1
				page._drop_card()
				page._make_card()
		"hover":
			page.go(page._of[path]["land"])
			await _there()
			_point_at(page._on_screen(page.land, page._of[path]["at"].x, page._of[path]["at"].y))
		"harbor", "harbor2":
			if ":" in what:
				page.pages.boat = "user://maps/%s.json" % id
			page.show_page("harbor")
			if what.begins_with("harbor2"):
				page.pages._pic = 1
				page.show_page("harbor")
		"list", "pot":
			page.show_page(what)
		"surprise":
			_table()
			page.show_page(what)
		"surprise_won":
			_table()
			page.show_page("surprise")
			await create_timer(1.6).timeout
			page.pages._take(1)
	await create_timer(0.2).timeout
	await _there()
	await create_timer(1.6 if what == "surprise" else 0.6).timeout


# --cards: both of them on the table, one of the game's own between them.
func _table() -> void:
	if _arg("cards", "") != "":
		page.pages.dealt = ["user://maps/battleground.json", "res://maps/restless_acre.json", "user://maps/holy_haven.json"]


func _vote(what: String) -> void:
	var cards := []
	for id in ["cloud_nine", "last_call", "lava_swamp"]:
		var p := "res://maps/%s.json" % id
		cards.append([p, MapData._name_in(p), ""])
	if what == "vote":
		cards[1] = ["", "Barrel Boulevard", "Pip"]
	if _arg("cards", "") != "":   # (as a guest is sent them)
		cards = [["", Data.HARBOR_CARDS["battleground"][Data.SPOT], "Pip"], cards[0], ["", Data.HARBOR_CARDS["holy_haven"][Data.SPOT], "Juno"]]
	on.next_round.left = 24.0 if what != "vote_counts" else 13.6
	var s = load("res://scripts/vote_screen.gd").open(on, root, cards, [0, 0, 0])
	on.vote_screen = s
	await _wait(func(): return s._shelf.has_all(s._shelf.names()))
	await create_timer(1.6).timeout
	if what == "vote":
		return
	s.pick(1)
	s.told([1, 3, 1])
	await create_timer(0.6).timeout
	match what:
		"vote_won":
			s.done(1, 0, [1, 3, 1])
			await create_timer(0.7).timeout
		"vote_tie":
			on.next_round.left = -1.0
			s.done(2, 1, [2, 1, 2])
			await create_timer(0.8).timeout
		"vote_draw":
			s.done(2, 1, [2, 1, 2])
			await create_timer(2.2).timeout


func _game(what: String) -> void:
	await _wait(func(): return not on.map_pending(), 90.0)
	if on.lobby_panel.visible:   # (the shot before this one)
		on.mode = "menu"
		on.set_process(true)
		on.menu_panel.visible = true
		on.lobby_panel.visible = false
	match what.get_slice(":", 0):
		"menu_map":
			on.open_maps()
			page = on.tutorial
			await _there()
		"lobby", "lobby_guest":   # (only its panel: no room is opened for a picture)
			on.menu_panel.visible = false
			on.lobby_panel.visible = true
			on.lobby_times.visible = what == "lobby"
			on.lobby_start.visible = what == "lobby"
			on.lobby_build.visible = what == "lobby"
			on._look_button.visible = what != "lobby"
			on.lobby_map_label.visible = what != "lobby"
			on.mode = "online"
			on._show_map_names()
			on.set_process(false)
		"change":   # (as main.pick_map does it, without the Practice after it)
			on._in_slices = true
			_long.clear()
			var t := Time.get_ticks_msec()
			on.change_map("res://maps/%s.json" % what.get_slice(":", 1), func(): print("%s: there after %.1f s, frames over 33 ms: %s" % [on.map_data["name"], (Time.get_ticks_msec() - t) / 1000.0, _long]))
			await create_timer(0.4).timeout
	on._fit_panels()
	await create_timer(0.8).timeout


func _time() -> void:
	var before := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED))
	_long.clear()
	var t := Time.get_ticks_msec()
	page = RealmMap.open(root, _opts("full"))
	var called := Time.get_ticks_msec() - t
	await _wait(func(): return page.shelf.has_all(page._land_pictures("world")))
	print("opens in %d ms, all three lands there after %d ms, frames over 33 ms: %s" % [called, Time.get_ticks_msec() - t, _long])
	await create_timer(0.6).timeout
	print("the full map takes %.0f MB (the card says %.0f)" % [page.shelf.bytes() / 1048576.0, (int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)) - before) / 1048576.0])
	for k in ["angel", "amp", "demon"]:
		_long.clear()
		t = Time.get_ticks_msec()
		page.go(k)
		await _wait(func(): return page._mix[k] >= 1.0)
		print("%s: there after %d ms, %.0f MB, frames over 33 ms: %s" % [k, Time.get_ticks_msec() - t, page.shelf.bytes() / 1048576.0, _long])
		_long.clear()
		page.go("")
		await create_timer(1.6).timeout
		print("   back: %.0f MB, frames over 33 ms: %s" % [page.shelf.bytes() / 1048576.0, _long])
	for w in ["list", "harbor", "surprise", "pot"]:
		_long.clear()
		page.show_page(w)
		await create_timer(1.2).timeout
		print("%s: %.0f MB, frames over 33 ms: %s" % [w, page.shelf.bytes() / 1048576.0, _long])
		page.show_page("")
	for again in 3:   # (what stays the first time: the letters of the page's own font sizes; it may not grow)
		if again > 0:
			page = RealmMap.open(root, _opts("full"))
			await _wait(func(): return page.shelf.has_all(page._land_pictures("world")))
			await create_timer(0.5).timeout
		page.close()
		page = null
		await create_timer(0.5).timeout
		print("closed: %.1f MB more than before" % ((int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)) - before) / 1048576.0))
