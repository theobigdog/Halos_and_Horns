# The maps pages of the menus (scripts/menu_maps.gd, menu_shelf.gd): every map can be let into the rotation and taken out, rotations are
# saved by name, how the next map is chosen, and the page the next one is picked on; and it all fits on the screen.
#   godot --headless --fixed-fps 60 -s res://tests/test_menu_maps.gd
# (What is dealt from the rotation: test_map_vote.gd. The saved ones in the settings file: test_host_sets.gd.)
extends SceneTree

const HostSets = preload("res://scripts/host_sets.gd")
const MapData = preload("res://scripts/map_data.gd")
const MapVote = preload("res://scripts/map_vote.gd")
const PLAYGROUND := "res://maps/playground.json"

class Net extends "res://scripts/net_game.gd":   # a room nobody can come to
	func _ready() -> void:
		set_process(false)
		set_physics_process(false)
	func room_on() -> String: return "relay"
	func leave() -> void: pass

var main
var menus
var page        # menu_maps.gd
var sets
var mine := []  # the community maps made here
var failures := 0


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n := 2) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	root.size = Vector2i(1920, 1080)
	await frames(5)
	menus = main.menus
	page = main.menu_pages["maps"]
	sets = main.host_sets
	main._settings = ConfigFile.new()   # (nothing saved, whatever was there from the last run)
	sets.load_from(main._settings)
	for e in MapData.list_maps():
		if not e["built_in"]:
			DirAccess.remove_absolute(e["path"])
	await _rotation()
	await _harbor()
	await _saved()
	await _how()
	await _next()
	await _fits()
	for p in mine:
		DirAccess.remove_absolute(p)
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)


# From the main menu, the way a player goes.
func go_there(button := "Choose the maps") -> void:
	main._show_menu("", [["main", null]])
	for b in ["Play a Game", "Create a Game", "Custom Server", button]:
		if not menus.press(b):
			check(false, "no button \"%s\"" % b)
	await frames()


func make_map(called: String, file: String) -> String:
	var m := MapData.empty_map(called)
	var path := MapData.USER_DIR + "/%s.json" % file
	MapData.save_file(m, path)
	mine.append(path)
	return path


func cards() -> Array:
	return menus._page.find_children("Map_*", "", true, false)


func card(path: String) -> Button:
	return menus._page.find_child("Map_" + path.get_file().get_basename().validate_node_name(), true, false)


func pot() -> Array:
	return main.maps_in_the_pot()


func count(land: String) -> String:
	return menus._page.find_child("Land_" + land, true, false).get_node("Count").text


# ---------------------------------------------------------------- what is in it

func _rotation() -> void:
	await go_there()
	check(menus.at("maps") and "Maps in Your Rotation" in menus.words(), "Custom Server > Choose the maps: the rotation")
	var seen := []
	var wrong := []
	for l in page.LANDS:
		menus.press(l[1])
		var n := 0
		for e in page.of_land(l[0]):
			var c := card(e["path"])
			if c == null or c.get_meta("words").text != e["name"]:
				wrong.append(e["name"])
				continue
			seen.append(e["path"])
			n += 1 if c.chosen else 0
			if c.chosen != (e["path"] in pot()):
				wrong.append(e["name"])
		if count(l[0]) != "%d/%d" % [n, cards().size()]:
			wrong.append("%s says %s" % [l[1], count(l[0])])
	check(seen.size() == MapData.BUILT_IN.size() and MapData.BUILT_IN.all(func(p): return p in seen), "all %d maps of the game are there, by land" % seen.size())
	check(wrong.is_empty(), "horns on those that are in, and how many that is (%s)" % [wrong])
	check(not PLAYGROUND in pot() and "%d maps are in." % pot().size() in menus.words(), "the Playground waits to be let in")
	menus.press("Holy Horizon")
	await frames()
	var up = menus._page
	var many: int = pot().size()
	var c := card("res://maps/cloud_nine.json")
	c.pressed.emit()
	check(pot().size() == many - 1 and not "res://maps/cloud_nine.json" in pot() and not c.chosen and count("angel") == "5/6" and menus._page == up, "a click takes one out, in its place")
	check(main._settings.get_value("maps", "rotation")["out"] == ["res://maps/cloud_nine.json"] and menus._page.find_child("Saved", true, false).text == "Changed, not saved", "...it is in use, and not among the saved ones")
	c.pressed.emit()
	check(pot().size() == many and c.chosen and menus._page.find_child("Saved", true, false).text == "Nothing changed", "...another lets it in again")
	menus.press("Human Heartland")
	card(PLAYGROUND).pressed.emit()
	check(PLAYGROUND in pot() and main._settings.get_value("maps", "rotation")["in"] == [PLAYGROUND], "the Playground let in")
	card(PLAYGROUND).pressed.emit()
	# three stay
	for l in page.LANDS:
		menus.press(l[1])
		for x in cards():
			if x.chosen:
				x.pressed.emit()
	check(pot().size() == MapVote.FEWEST and "Three maps have to stay in" in menus.said, "taken out one by one: the last three stay (\"%s\")" % menus.said)
	sets.maps.choose(HostSets.ALL_MAPS)
	menus.redraw()


func _harbor() -> void:
	menus.press("Community Harbor")
	check(cards().is_empty() and "No community maps yet" in menus.words() and count("harbor") == "0/0", "an empty harbor says how a map gets there")
	var a := make_map("Long Pier", "long_pier")
	var b := make_map("Long Pier", "long_pier_2")
	main.get_window().focus_entered.emit()
	await frames()
	check(cards().size() == 2 and count("harbor") == "0/2", "two files put in the folder: there when one comes back")
	check(menus.button("Add a map file") != null, "...and a button opens the folder")
	card(a).pressed.emit()
	check(a in pot() and not b in pot() and card(a).chosen and count("harbor") == "1/2", "one let in, the other of the same name not")
	menus.press("Holy Horizon")
	DirAccess.remove_absolute(a)
	menus.back()
	menus.press("Choose the maps")
	card("res://maps/cloud_nine.json").pressed.emit()
	check(a in main._settings.get_value("maps", "rotation")["in"], "its file gone for a while: it keeps its place, whatever else is changed")
	make_map("Long Pier", "long_pier")
	menus.back()
	menus.press("Choose the maps")
	menus.press("Community Harbor")
	check(card(a) != null and card(a).chosen and a in pot(), "...and is in again once it is back")
	# too few left without it
	main._settings.set_value("maps", "rotation", {"out": MapData.BUILT_IN.slice(3), "in": [a]})
	DirAccess.remove_absolute(a)
	menus.back()
	menus.press("Choose the maps")
	check("Only 2 of them left" in menus.words() and pot().size() > 3, "fewer than three left of it: the page says all official maps are in")
	sets.maps.choose(HostSets.ALL_MAPS)
	make_map("Long Pier", "long_pier")


func _saved() -> void:
	await go_there()
	card("res://maps/cloud_nine.json").pressed.emit()
	menus.press("Save this one as...")
	var f: LineEdit = menus.windows[-1]["node"].find_child("SavedName", true, false)
	check(f.text == "My maps", "Save this one as... has a name to start with")
	f.text = "Friday maps"
	f.text_changed.emit(f.text)
	f.text_submitted.emit(f.text)
	await frames()
	check(menus.windows.is_empty() and sets.maps.chosen == "Friday maps" and menus.button("Friday maps").chosen and menus._page.find_child("Saved", true, false).text == "All saved", "Enter saves it")
	var many: int = pot().size()
	check(menus.press(HostSets.ALL_MAPS) and pot().size() == many + 1 and card("res://maps/cloud_nine.json").chosen, "all official maps again")
	check(menus.press("Friday maps") and pot().size() == many and not card("res://maps/cloud_nine.json").chosen, "...and Friday's")
	card("res://maps/snowed_in.json").pressed.emit()
	menus.press(HostSets.ALL_MAPS)
	check(menus.windows.size() == 1 and pot().size() == many - 1, "chosen with something unsaved: a question first")
	menus.press("Throw it away")
	check(sets.maps.chosen == HostSets.ALL_MAPS and sets.maps.holds("Friday maps")["out"].size() == 1, "...thrown away")
	check(menus.press("Undo") and pot().size() == many - 1 and sets.maps.chosen == "Friday maps", "...taken back")
	menus.press("Save")
	menus.press("Rename")
	menus.windows[-1]["node"].find_child("SavedName", true, false).text_changed.emit("Snowless")
	menus.press("Rename")
	check(sets.maps.names() == [HostSets.ALL_MAPS, "Snowless"], "renamed")
	menus.press("Delete")
	menus.press("Delete")
	check(sets.maps.names() == [HostSets.ALL_MAPS] and pot().size() == many + 1, "deleted, after the question")


func _how() -> void:
	for h in page.HOW:
		menus.press(h[1])
		main._save_settings()
		var again := ConfigFile.new()
		again.parse(main._settings.encode_to_text())
		check(main.next_map_how == h[0] and menus.button(h[1]).chosen and int(again.get_value("host", "next_map", -1)) == h[0], "the next map: %s, and it is saved" % h[1])
	menus.press("Everybody votes")
	check(menus._page.find_child("NoVote", true, false) == null, "a vote, and the next round starts by itself: all is well")
	sets.change("auto_next", false)
	menus.redraw()
	check(menus._page.find_child("NoVote", true, false) != null, "...it doesn't: the page says there is no vote then")
	sets.to_standard()


# ---------------------------------------------------------------- the next one

func _next() -> void:
	await go_there("First map")
	check("Pick a Map" in menus.words() and menus.button("Everybody votes") == null and menus.button("Surprise me") != null, "Custom Server > First map: a page to pick it")
	var here: String = main._shown_map()
	check(card(here) != null and card(here).chosen and cards().filter(func(c): return c.chosen).size() == 1, "it opens at the land of the map that is up, which has the horns")
	menus.press("Community Harbor")
	card(mine[1]).pressed.emit()
	await frames()
	check(main._shown_map() == mine[1] and menus.at("custom") and main.chosen_map_name() in menus.words(), "a community map picked: back on the page before, which has its name (%s)" % main.chosen_map_name())
	menus.press("First map")
	check(page.land == "harbor" and card(mine[1]).chosen, "...and it has the horns the next time")
	menus.esc()
	check(menus.at("custom") and main._shown_map() == mine[1], "Esc picks nothing")
	main._settings.set_value("maps", "rotation", {"out": MapData.BUILT_IN.filter(func(p): return p != "res://maps/undercroft.json"), "in": [PLAYGROUND, mine[1], mine[0]]})
	var got := {}
	for i in 12:
		page._chance = RandomNumberGenerator.new()
		menus.press("First map")
		var was: String = main._shown_map()
		menus.press("Surprise me")
		await frames(1)
		got[main._shown_map()] = true
		if main._shown_map() == was or not main._shown_map() in pot():
			got["?"] = true
	check(got.size() > 1 and not got.has("?") and menus.at("custom"), "Surprise me: another one each time, from the rotation (%s)" % [got.keys()])
	# practice
	main._show_menu("", [["main", null]])
	menus.press("Play a Game")
	menus.press("Create a Game")
	menus.press("Practice Alone")
	menus.press("Click the map for another one")
	check(menus.at("maps") and menus.button("Surprise me") != null, "Practice leads there as well")
	menus.press("Human Heartland")
	card(PLAYGROUND).pressed.emit()
	await frames()
	check(menus.at("practice") and main._shown_map() == PLAYGROUND, "...and back")
	# the lobby
	var n := Net.new()
	n.name = "Net"
	n.main = main
	n.is_host = true
	main.net = n
	main.add_child(n)
	main.mode = "online"
	main.online_lobby(["Ada", "Bram"], "lobby")
	await frames()
	check(menus.press("Rotation") and "Maps in Your Rotation" in menus.words(), "the lobby: Rotation")
	menus.press("I pick it")
	check(n.vote.how == MapVote.PICK, "...how the next one is chosen goes to the room")
	menus.esc()
	check(menus.at("lobby") and menus.press("Next map") and "Pick the Next Map" in menus.words() and "Next map" in menus.words(), "...Esc, and Next map")
	menus.esc()
	check(menus.at("lobby") and menus.windows.is_empty(), "...Esc: the lobby")
	main._show_menu("", [["main", null]])
	sets.maps.choose(HostSets.ALL_MAPS)
	main.next_map_how = MapVote.VOTE


# ---------------------------------------------------------------- it fits

# Writing that wraps in the middle of a word, for want of room; or a button's words under the number at its right.
func squeezed() -> Array:
	var bad := []
	for l in menus._page.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and l.autowrap_mode != TextServer.AUTOWRAP_OFF and l.text != "":
			for w in l.text.split(" "):
				if l.get_theme_font("font").get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x > l.size.x + 1.0:
					bad.append("no room for \"%s\"" % w)
	for b in menus._page.find_children("*", "Button", true, false):
		if b.has_node("Count"):
			var c: Label = b.get_node("Count")
			var wide := func(x: Control) -> float: return x.get_theme_font("font").get_string_size(x.text, HORIZONTAL_ALIGNMENT_LEFT, -1, x.get_theme_font_size("font_size")).x
			if b.get_theme_stylebox("normal").content_margin_left + wide.call(b) + 6.0 > c.position.x + c.size.x - wide.call(c):
				bad.append("\"%s\" runs into its number" % b.text)
	return bad

func _fits() -> void:
	make_map("The Extraordinarily Long and Winding Pier of Sighs", "winding")
	for i in 5:
		make_map("Pier %d" % i, "pier_%d" % i)
	for i in 6:
		sets.maps.save("Saturday afternoon no. %d" % i)
	sets.change("auto_next", false)
	for size in [[Vector2i(1920, 1080), 1.0], [Vector2i(3440, 1440), 1.0], [Vector2i(1280, 720), 1.0], [Vector2i(1920, 1080), 1.5], [Vector2i(1280, 720), 1.5]]:
		root.size = size[0]
		main.set_ui_scale(size[1])
		var bad := []
		for how in ["Choose the maps", "First map"]:
			await go_there(how)
			for l in page.LANDS:
				menus.press(l[1])
				await frames(3)
				bad += squeezed().map(func(w): return "%s, %s: %s" % [how, l[1], w])
				var scroll: ScrollContainer = menus._page.find_child("Keep_maps_" + l[0], true, false)
				for y in [0, 100000]:
					scroll.scroll_vertical = y
					await frames(1)
					var over: String = menus.overflow()
					if over != "":
						bad.append("%s, %s: %s" % [how, l[1], over])
				if scroll.get_child(0).size.x > scroll.size.x + 1.0:
					bad.append("%s, %s: too wide" % [how, l[1]])
		check(bad.is_empty(), "%s, writing at %d %%: it fits (%s)" % [size[0], size[1] * 100, str(bad).left(600)])
	main.set_ui_scale(1.0)
	root.size = Vector2i(1920, 1080)
	sets.to_standard()
