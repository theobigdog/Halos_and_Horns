# Pictures of the vote (vote_screen.gd) and what the painted map costs (realm_map.gd), hidden and silent, at any size of window.
# (Pictures of the map pages: tools/menu_view.gd.)
#   powershell -File tools\render_hidden.ps1 --resolution 1920x1080 -s res://tools/realm_view.gd '--' '--shots=vote,vote_won'
#        '--sizes=1920x1080,1000x700@1.5' --out=C:/x/r          pictures: C:/x/r_1920x1080_vote.png ... ("@1.5": the
#        interface that much bigger, as in Settings)
#   by itself, in an empty window: vote, vote_counts, vote_tie, vote_draw, vote_won
#        --cards: with the community maps that have a card
#   --game: inside the real game: change:<map file> (that map picked: the loading screen, and how long it took)
#   --time: how long the map takes to open, to fly to each land and back, the longest frames, the graphics memory
# The game's own pictures show this PC's player name: never hand one on uncut.
extends SceneTree

const RealmMap = preload("res://scripts/realm_map.gd")
const Data = preload("res://scripts/realm_data.gd")
const MapData = preload("res://scripts/map_data.gd")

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
	class Menus extends Node:   # (menu_frame.gd, at the lobby)
		var visible := true
		func at(id: String) -> bool: return id == "lobby"
		func shows(id: String) -> bool: return id == "lobby"
	var menus := Menus.new()
	var wardrobe := Control.new()
	var rules_panel: Control = null
	var tutorial: Control = null
	var settings_screen: Control = null
	var vote_screen: Control = null
	var next_round := Next.new()
	var net := Net.new()
	var lobby_names: Array = ["Pip", "Marrow", "Juno", "Tilly", "Oskar"]
	func _init() -> void:
		wardrobe.visible = false
		for c in [menus, wardrobe, next_round, net]:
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


func _wait(until: Callable, most := 6.0) -> void:
	var t := Time.get_ticks_msec()
	while not until.call() and Time.get_ticks_msec() - t < most * 1000.0:
		await process_frame


func _shot(what: String, size: String) -> void:
	if what.begins_with("vote") and _arg("game", "") == "":
		await _vote(what)
	elif _arg("game", "") != "":
		await _game(what)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := "%s_%s_%s.png" % [_arg("out", "realm"), size, what.replace(":", "_")]
	root.get_texture().get_image().save_png(path)
	print("saved %s" % path)
	if on.vote_screen != null:
		on.vote_screen.close()
	await process_frame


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
	on.menus.open("main")   # (the shot before this one)
	match what.get_slice(":", 0):
		"change":   # (as main.pick_map does it)
			on._in_slices = true
			_long.clear()
			var t := Time.get_ticks_msec()
			on.change_map("res://maps/%s.json" % what.get_slice(":", 1), func(): print("%s: there after %.1f s, frames over 33 ms: %s" % [on.map_data["name"], (Time.get_ticks_msec() - t) / 1000.0, _long]))
			await create_timer(0.4).timeout
	on._fit_panels()
	await create_timer(0.8).timeout


func _time() -> void:
	var before := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED))
	var maps: Array = MapData.list_maps().filter(func(m): return m["built_in"])
	for again in 3:   # (what stays the first time: the letters of the page's own font sizes; it may not grow)
		_long.clear()
		var t := Time.get_ticks_msec()
		page = RealmMap.make(maps, maps[0]["path"])
		root.add_child(page)
		page.go("")
		var called := Time.get_ticks_msec() - t
		await _wait(func(): return page.shelf.has_all(page._land_pictures("world")))
		print("opens in %d ms, all three lands there after %d ms, frames over 33 ms: %s" % [called, Time.get_ticks_msec() - t, _long])
		await create_timer(0.6).timeout
		print("the full map takes %.0f MB (the card says %.0f)" % [page.shelf.bytes() / 1048576.0, (int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)) - before) / 1048576.0])
		for k in ["angel", "amp", "demon", "harbor"] if again == 0 else []:
			_long.clear()
			t = Time.get_ticks_msec()
			page.go(k)
			await _wait(func(): return page._mix[k] >= 1.0)
			print("%s: there after %d ms, %.0f MB, frames over 33 ms: %s" % [k, Time.get_ticks_msec() - t, page.shelf.bytes() / 1048576.0, _long])
			_long.clear()
			page.go("")
			await create_timer(1.6).timeout
			print("   back: %.0f MB, frames over 33 ms: %s" % [page.shelf.bytes() / 1048576.0, _long])
		page.queue_free()
		page = null
		await create_timer(0.5).timeout
		print("closed: %.1f MB more than before" % ((int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)) - before) / 1048576.0))
