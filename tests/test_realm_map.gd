# The map pages (Dec 25, on the menus' frame since Dec 28: menu_realm.gd, realm_pages.gd, realm_map.gd, realm_data.gd): every map of the
# game has its place, its words and its pictures; at every size all of it can be read and pressed; the mouse and the keys get everywhere
# and back, from the main menu, the lobby and a paused round, and end where they came from; a guest can look but not pick; the harbor with
# no boats and with many; the Truce Hall with Box 27 in it, and what the menus do for the box; Surprise me; and a map picked for something is
# that thing's map.
#   godot --headless -s res://tests/test_realm_map.gd
extends SceneTree

const RealmMap = preload("res://scripts/realm_map.gd")
const Data = preload("res://scripts/realm_data.gd")
const Art = preload("res://scripts/realm_art.gd")
const MapVote = preload("res://scripts/map_vote.gd")
const MapData = preload("res://scripts/map_data.gd")
const Box27 = preload("res://scripts/box27_screen.gd")
const Progress = preload("res://scripts/progress.gd")
const SafeFile = preload("res://scripts/safe_file.gd")
const SIZES := [[1920, 1080, 1.0], [1920, 1080, 1.5], [3440, 1440, 1.0], [3440, 1440, 1.5], [1280, 720, 1.0], [1280, 720, 1.5], [1366, 768, 1.0], [2560, 1440, 1.0], [1920, 1200, 1.5], [1024, 768, 1.0]]
const ACRE := "res://maps/restless_acre.json"
const UNDER := "res://maps/undercroft.json"

var USUAL := MapData.BUILT_IN.size() - MapVote.RESTING.size()   # the game's own maps in the rotation from the start
var failures := 0
var ours := MapData.BUILT_IN.size()   # all the game's own
var main
var m            # main.menus
var its          # realm_pages.gd


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n := 2) -> void:
	for i in n:
		await process_frame


func until(what: Callable, seconds := 8.0) -> bool:
	var t := Time.get_ticks_msec()
	while not what.call():
		if Time.get_ticks_msec() - t > seconds * 1000.0:
			return false
		await process_frame
	return true


func key(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		root.push_input(e)
	await frames()


func click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	await frames(1)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.position = at
		e.global_position = at
		e.pressed = down
		root.push_input(e, true)
	await frames()


func boats(n: int) -> Array:
	var out := []
	for i in n:
		var path := "user://maps/not_there_%d.json" % i
		out.append({"path": path, "name": "Boat number %d with a rather long name" % i, "built_in": false, "shared": i % 2 == 1})
		Data.keep(path, 0, {"by": "Pip", "half": 30.0, "time": "dusk", "weather": "sunny_cloudy", "pieces": 9, "shrine": false})
	return out


# The community maps that have a card, as boats.
func known_boats() -> Array:
	var out := []
	for id: String in Data.HARBOR_CARDS:
		var path := "user://maps/not_there_%s.json" % id
		out.append({"path": path, "name": Data.HARBOR_CARDS[id][Data.SPOT], "built_in": false, "shared": true})
		Data.keep(path, 0, {"by": "Somebody with a rather long name", "half": 40.0, "time": "dusk", "weather": "clear", "pieces": 9, "shrine": true})
	return out


# Which maps there are, till one leaves the pages.
func have(more: Array) -> void:
	its.maps = MapData.list_maps().filter(func(e): return e["built_in"]) + more
	its.boats = more


# The three lands, opened from Information, with these boats in the harbor.
func open(more: Array = []) -> void:
	await leave()
	m.open("main")
	m.go("info")
	have(more)
	m.press("Map")
	await arrive()


# Back at the main menu, and nothing of the pages is left.
func leave() -> void:
	m._shut_all()
	m.jump(m.floor_at)
	await frames(3)


func arrive() -> void:
	await frames(1)
	var s = its.stage
	if s != null and is_instance_valid(s):
		s._since = 99.0
		if s.flying():
			s._flying.custom_step(9.0)
	await frames()


func plates() -> Array:
	return its.stage._plates.get_children()


# (for a check that failed)
func _where() -> String:
	return "" if m.windows.is_empty() and m.stack[-1][0] in ["realm", "info"] else " (at %s, windows %s, visible %s)" % [way(), m.windows.map(func(w): return [w["title"], w.get("path", "")]), m.visible]


func way() -> Array:
	return m.stack.map(func(e): return e[0])


# The map's picture on the page.
func photo(path: String) -> BaseButton:
	for b in m._page.find_children("Map_*", "BaseButton", true, false):
		if b.get_meta("path") == path:
			return b
	return null


func focus() -> Control:
	return root.gui_get_focus_owner()


func on_top(c: Control) -> bool:
	return c != null and (m.windows[-1]["node"] if not m.windows.is_empty() else m._page).is_ancestor_of(c)


func _run() -> void:
	_facts()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main.booted:
		await process_frame
	await frames(4)
	main._offer_due = false
	m = main.menus
	m._shut_all()
	check(main.menu_pages["realm"]._pages == null, "the map pages aren't even loaded before one opens them")
	its = main.menu_pages["realm"].its()
	var kept := {}
	for k in ["last", "last_name", "home", "rotation"]:
		kept[k] = main._settings.get_value("maps", k) if main._settings.has_section_key("maps", k) else null
	for s in SIZES:
		await _fits(s)
	root.size = Vector2i(1920, 1080)
	main.set_ui_scale(1.0)
	await frames(3)
	await _mouse()
	await _pictures()
	await _keys()
	await _harbor()
	await _harbor_cards()
	await _hall()
	await _box()
	await _surprise()
	await _to_play()
	await _to_build()
	await _every_button()
	await _lobby()
	await _guest()
	await _paused()
	for k in kept:
		main._settings.set_value("maps", k, kept[k])
	main._remember_map(main.map_path)
	for k in kept:
		main._settings.set_value("maps", k, kept[k])
	main.SafeFile.save_config(main._settings, main.SETTINGS_PATH)
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


# ---------------------------------------------------------------- what is known of each map

func _facts() -> void:
	var d := Data.doc()
	check(d["lands"].keys() == ["angel", "amp", "demon"], "three lands")
	for path: String in MapData.BUILT_IN:
		var at := Data.place(path)
		var id := str(at.get("id", ""))
		check(not at.is_empty() and Geometry2D.is_point_in_polygon(at["at"], at["shape"]), "%s has a place on the realm map (assets/realms/realms.json)" % path.get_file())
		var its: Array = Data.CARDS.get(id, [])
		check(its.size() == Data.CAPTION + 2 and its.all(func(w): return w != "") and Art.ERAS.has(its[Data.ERA]), "...and its card's words (realm_data.gd CARDS)")
		for i in [1, 2]:
			var im := Image.new()
			var file := "%scards/%s_%d.webp" % [Art.DIR, id, i]
			check(FileAccess.file_exists(file) and im.load_webp_from_buffer(FileAccess.get_file_as_bytes(file)) == OK and im.get_size() == Vector2i(1344, 756), "...picture %d" % i)
	var known := []
	for k in d["lands"]:
		for m in d["lands"][k]["maps"]:
			known.append(m["path"])
			check(m["path"] in MapData.BUILT_IN, "%s is a map of the game" % m["path"])
	check(known.size() == MapData.BUILT_IN.size(), "no map has two places")
	# community maps with a card of their own (Dec 26)
	for id: String in Data.HARBOR_CARDS:
		var its: Array = Data.HARBOR_CARDS[id]
		check(its.size() == Data.CAPTION + 2 and its.all(func(w): return w != "") and Art.ERAS.has(its[Data.ERA]) and not Data.CARDS.has(id), "%s, a community map: its card's words" % its[Data.SPOT])
		for i in [1, 2]:
			var im := Image.new()
			var file := "%scards/%s_%d.webp" % [Art.DIR, id, i]
			check(FileAccess.file_exists(file) and im.load_webp_from_buffer(FileAccess.get_file_as_bytes(file)) == OK and im.get_size() == Vector2i(1344, 756), "...picture %d" % i)
		check(Data.card("", its[Data.SPOT], "Pip") == {"path": "", "name": its[Data.SPOT], "land": "harbor", "by": "Pip", "under": "Community Harbor, by Pip", "pic": "cards/%s_1" % id}, "...found by its name alone, and still in the harbor")
		check(Data.harbor_id(its[Data.SPOT] + "  [another_file]") == id, "...also when two files have that name")
	for other in ["Battleground 2", "The Battleground", "Holy Haven", "", "Duck Pond Deluxe"]:
		check(Data.card("", other, "Pip")["pic"] == "", "\"%s\" has none" % other)
	# (kept as they are, and packed into the game)
	var pics := []
	for dir in ["", "cards/", "frames/"]:
		for f in DirAccess.get_files_at(Art.DIR + dir):
			if f.ends_with(".webp"):
				pics.append(dir + f)
	var cards := (MapData.BUILT_IN.size() + Data.HARBOR_CARDS.size()) * 2 + 1   # (one more: the Truce Hall)
	var dim: Array = Art.LANDS.filter(func(k: String) -> bool: return not Data.doc()["lands"][k]["ideas"].is_empty())   # (a land with nothing left to build has no picture of that fog)
	check(Art.LANDS.all(func(k: String) -> bool: return (k + "_fog_idea.webp" in pics) == (k in dim)), "the fog over what isn't built yet, where there is any (%s)" % ", ".join(dim))
	var rest := 30 + dim.size()
	check(cards == (ours + 2) * 2 + 1 and pics.size() == rest + 8 + cards, "all the pictures (%d)" % pics.size())
	check(pics.all(func(f): return 'importer="keep"' in FileAccess.get_file_as_string(Art.DIR + f + ".import")), "none of them goes through the importer")
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	for p in ["preset.0", "preset.1"]:
		var also := str(presets.get_value(p, "include_filter", ""))
		check(["assets/realms/*.json", "assets/realms/*.webp", "assets/realms/cards/*.webp", "assets/realms/frames/*.webp"].all(func(f): return f in also), "they go into the built game (%s)" % presets.get_value(p, "name", p))


# ---------------------------------------------------------------- at every size

func _fits(s: Array) -> void:
	root.size = Vector2i(s[0], s[1])
	main.set_ui_scale(s[2])
	await frames(3)
	var bad := []
	var look := func(what: String) -> void:
		var o: String = m.overflow()
		if o != "":
			bad.append("%s: %s" % [what, o])
	# names on the painting: apart, and nothing written over them
	var names := func(what: String) -> void:
		var all := plates()
		for i in all.size():
			var r: Rect2 = all[i].get_global_rect().grow(-1.0)
			if r.intersects(m._title.get_global_rect()) and r.position.y < m._title.get_global_rect().end.y - 12.0:
				bad.append("%s: the title lies over %s" % [what, all[i].what])
			for j in i:
				if r.intersects(all[j].get_global_rect()):
					bad.append("%s: %s lies over %s" % [what, all[i].what, all[j].what])
	await open(known_boats() + boats(12))
	look.call("the three lands")
	names.call("the three lands")
	its.hall()
	await frames()
	look.call("the Truce Hall's card")
	if m.button("Open Box 27") == null or not root.get_visible_rect().encloses(m.windows[-1]["node"].find_children("*", "PanelContainer", true, false)[0].get_global_rect()):
		bad.append("the Truce Hall's card isn't all there")
	m.shut()
	for k in ["angel", "amp", "demon", "harbor"]:
		for on_it in [false, true]:
			its.pictures = not on_it
			m.go("land", k)
			await arrive()
			look.call("%s%s" % [k, ", on the land" if on_it else ""])
			if on_it:
				names.call(k)
			elif s[2] == 1.0 and s[0] * 10 >= s[1] * 16 and k != "harbor":   # (six maps at once, without scrolling)
				var box: Rect2 = m._page.find_children("*", "ScrollContainer", true, false)[0].get_global_rect().grow(1.0)
				for e in its.maps_of(k).slice(0, 6):
					if not box.encloses(photo(e["path"]).get_global_rect()):
						bad.append("%s: one has to scroll for %s" % [k, e["name"]])
			m.back()
			await arrive()
		for e in its.maps_of(k).slice(0, 6):
			its.card(e["path"])
			await frames()
			look.call("%s's card" % e["name"])
			var w: Rect2 = m.windows[-1]["node"].find_children("*", "PanelContainer", true, false)[0].get_global_rect()
			if not root.get_visible_rect().encloses(w):
				bad.append("%s: the card sticks out %s" % [e["name"], w])
			m.shut()
	its.pictures = true
	m.go("surprise", {})
	await frames()
	look.call("Surprise me")
	for c in its.cards:
		if c.get_global_rect().intersects(m._page.get_node("Says").get_global_rect()) or c.get_global_rect().position.y < m._title.get_global_rect().end.y - 12.0:
			bad.append("Surprise me: the cards lie over the writing")
	m.stack[-1][1]["taken"] = 1
	its._taken(m._page, m.stack[-1][1])
	await frames()
	look.call("Surprise me, one taken")
	await leave()
	have([])
	m.go("land", "harbor")
	await frames()
	look.call("the empty harbor")
	await leave()
	have(boats(12))
	main.open_maps("next")
	for k in ["angel", "amp", "demon", "harbor"]:
		m.press(Art.NAMES[k])
		await frames()
		look.call("a map to pick, %s" % k)
	for which in ["official", "mine"]:
		await leave()
		have(known_boats() + boats(4))
		main.menu_pages["realm"].ask(which, func(_e): pass)
		await frames()
		look.call("a map to build from, %s" % which)
	await leave()
	check(bad.is_empty(), "%d x %d%s: everything fits%s" % [s[0], s[1], "" if s[2] == 1.0 else ", text at %d %%" % (s[2] * 100.0), "" if bad.is_empty() else "\n      " + "\n      ".join(PackedStringArray(bad.slice(0, 8)))])


# ---------------------------------------------------------------- the mouse

# Somewhere on a map that its name doesn't cover. (On a name itself a pretend mouse is no good: without a real one in the
# window, Godot forgets what is under it as soon as that moves, and names grow a little.)
func _beside(path: String) -> Vector2:
	var it: Dictionary = its.stage._of[path]
	for v: Vector2 in it["shape"]:
		var at := it["at"].lerp(v, 0.7) as Vector2
		var seen: Vector2 = its.stage._on_screen(its.stage.land, at.x, at.y)
		if Geometry2D.is_point_in_polygon(at, it["shape"]) and plates().all(func(p): return not p.get_global_rect().has_point(seen)):
			return seen
	return Vector2.ZERO


func _mouse() -> void:
	its.pictures = false
	await open(boats(3))
	check(way() == ["main", "info", "realm"], "Information: Map opens the three lands, a page like the others")
	var s = its.stage
	check(plates().size() == 5 and ["angel", "amp", "demon"].all(func(l: String) -> bool: return "%d maps" % Data.doc()["lands"][l]["maps"].size() in m.words()) and "3 community maps" in m.words(), "the full map: three lands and the harbor, with how many maps each has, and the Truce Hall")
	for k in ["cloud", "Halo Works", "Do Not Touch", "No Refunds", "idea", "Idea"]:
		check(not k in m.words(), "no word of \"%s\"" % k)
	# the & is a letter: its two holes are sea
	var d: Dictionary = s._doc["lands"]["amp"]
	check(s.at_point(s._on_screen("amp", 756, 409)) == "amp" and s.at_point(s._on_screen("amp", 720, 230)) != "amp", "the & is the &, not the water in its holes")
	check(s.at_point(Vector2(5, 500)) == "", "the open sky is nothing")
	await click(s._on_screen("amp", 756, 409))
	check(m.at("land") and m._title.text == "Human Heartland" and its.stage == s and s.land == "amp" and s.flying(), "a click on the &: off to the Human Heartland, over the same painting")
	await arrive()
	check(plates().size() == s.maps_of("amp").size() and s.shelf.names().any(func(n): return n == "amp") and not s.shelf.names().any(func(n): return n == "angel" or n == "demon"), "its maps all have their names, and only its pictures are there")
	for e in s.maps_of("amp"):
		var at: Dictionary = s._of[e["path"]]
		check(s.at_point(s._on_screen("amp", at["at"].x, at["at"].y)) == e["path"], "%s can be clicked where it lies" % e["name"])
	await click(_beside(ACRE))
	check(m.windows.size() == 1 and ["Restless Acre", "64 m across", "Fog", "Medieval"].all(func(w): return w in m.words()), "a click on one: its card, with what it is like")
	var seen: TextureRect = m.windows[-1]["node"].find_child("Seen", true, false)
	var says: Label = m.windows[-1]["node"].find_child("Caption", true, false)
	var card: Array = Data.CARDS["restless"]
	var was: String = says.text
	m.windows[-1]["node"].find_child("Turn_next", true, false).pressed.emit()
	check(was == card[Data.CAPTION] and says.text == card[Data.CAPTION + 1] and its._hung.any(func(h): return h[0] == seen and h[1] == "cards/restless_2"), "...and a second picture, with what it shows")
	m.press("Close")
	check(m.windows.is_empty() and m.at("land"), "Close: back at its land")
	var ideas: Array = d["ideas"] + d["open"]
	check(ideas.all(func(i): return s.at_point(s._on_screen("amp", i["at"][0], i["at"][1])) == ""), "what is still under fog can't be clicked")
	m.press("See the pictures")
	check(its.pictures and its.maps_of("amp").all(func(e): return photo(e["path"]) != null) and plates().is_empty() and its.stage == s, "See the pictures: the same maps as pictures")
	photo(ACRE).pressed.emit()
	check(m.windows.size() == 1 and "Restless Acre" in m.words(), "...which open the same cards")
	m.shut()
	m.press("See them on the land")
	check(plates().size() == s.maps_of("amp").size() and not its.pictures, "See them on the land: the names again")
	m.back()
	check(m.at("realm") and its.stage == s and s.land == "", "Back: over the three lands again")
	m.back()
	var gone: WeakRef = weakref(s.shelf)
	s = null
	check(m.at("info"), "...then back where one came from")
	await frames(4)
	check(its.stage == null and its.maps.is_empty() and its.shelf.names().is_empty() and await until(func(): return gone.get_ref() == null), "...and none of the pictures is kept")

	await open()
	m.go("land", "demon")
	await arrive()
	its.card("res://maps/ash_island.json")
	check(m.windows.size() == 1, "(a card is up)")
	await click(Vector2(960, 540), MOUSE_BUTTON_XBUTTON1)
	check(m.windows.is_empty() and m.at("land"), "the mouse's back button: the card closes")
	await click(Vector2(960, 540), MOUSE_BUTTON_XBUTTON1)
	check(m.at("realm"), "...then back to all three lands%s" % _where())
	await click(Vector2(960, 540), MOUSE_BUTTON_XBUTTON1)
	check(m.at("info"), "...then out%s" % _where())
	its.pictures = true
	await leave()


# The page is there at once; its pictures are read in the background and hung up when they are there.
func _pictures() -> void:
	await leave()
	m.go("land", "angel")
	var first: String = its.maps_of("angel")[0]["path"]
	var pic: String = its.picture_of(its.entry(first))
	check(photo(first) != null and its.shelf.of(pic) == null, "a land's page is there before its pictures are")
	var seen: TextureRect = photo(first).find_child("Seen", true, false)
	check(await until(func(): return is_instance_valid(seen) and seen.texture != null), "...and they come up by themselves")
	m.redraw()
	check(photo(first).find_child("Seen", true, false).texture != null, "a page made again has them at once")
	m.jump(0)
	await frames(3)
	check(its.shelf.names().is_empty(), "gone with the page")


# ---------------------------------------------------------------- the keys

func _keys() -> void:
	await open(boats(2))
	await key(KEY_TAB)
	check(on_top(focus()), "Tab finds the first button")
	var seen := {}
	for i in 14:
		seen[focus()] = true
		await key(KEY_TAB)
		if not on_top(focus()):
			seen[null] = true
	check(not seen.has(null) and plates().all(func(p): return seen.has(p)) and seen.has(m.button("Surprise me")), "...and then all the others, every land among them, and never leaves the page (%d)" % seen.size())
	plates()[2].grab_focus()
	await key(KEY_ENTER)
	check(m.at("land") and its.stage.land == "demon", "Enter on a land goes there")
	await arrive()
	check(focus() != null and str(focus().name).begins_with("Map_"), "...and its first map has the keys")
	await key(KEY_ENTER)
	await frames()
	check(m.windows.size() == 1 and focus() == m.button("Practice there"), "Enter on a map opens its card, on what one does with it")
	await key(KEY_ESCAPE)
	check(m.windows.is_empty() and m.at("land"), "Escape: the card closes")
	await key(KEY_ESCAPE)
	check(m.at("realm"), "Escape: all three lands")
	await arrive()
	m.press("Surprise me")
	await frames()
	await key(KEY_ESCAPE)
	check(m.at("realm"), "Escape: from Surprise me back to them")
	await key(KEY_ESCAPE)
	check(m.at("info"), "Escape: Information")
	await key(KEY_ESCAPE)
	check(m.at("main"), "Escape: the main menu")
	await frames(3)


# ---------------------------------------------------------------- the Truce Hall, with Box 27 in it

# The box as somebody left it (-1: never opened).
func _place(step: int) -> void:
	SafeFile.forget(Box27.save_path())
	if step >= 0:
		var f := FileAccess.open(Box27.save_path(), FileAccess.WRITE)
		f.store_string(JSON.stringify({"step": step, "hints": 0, "picks": [], "said": [], "sig": ""}))
		f.close()


func _hall() -> void:
	_place(-1)
	Progress.reset_memory()
	await open(boats(2))
	var s = its.stage
	var at: Vector2 = s._on_screen("hall", 500, 560)
	check(s.at_point(at) == "hall" and s.at_point(s._on_screen("hall", 500, 800)) == "", "the hall is where it lies, and the sea round it is sea")
	check("Box 27, unopened" in m.words(), "under its name: that nobody has opened the box")
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	await frames(1)
	check(s._hot == "hall" and s._stage.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND, "it lights up under the mouse")
	await click(at)
	check(m.windows.size() == 1 and m.at("realm") and s.land == "" and "One bell, missing." in m.words(), "a click on it: its card, over the full map")
	check(its.shelf.names().has("cards/truce_hall_1") and m.button("Open Box 27") != null and "it keeps your place" in m.words(), "...with its picture, a button, and how long it takes")
	m.press("Close")
	check(m.windows.is_empty() and m.at("realm"), "Close: the map again")
	await click(at)
	await key(KEY_ESCAPE)
	check(m.windows.is_empty() and m.at("realm"), "...so does Escape")
	await click(at)
	await click(Vector2(960, 540), MOUSE_BUTTON_XBUTTON1)
	check(m.windows.is_empty() and m.at("realm"), "...and the mouse's back button")
	m.go("land", "angel")
	await arrive()
	check(not "Box 27" in m.words() and await until(func(): return not s._hall.visible, 3.0), "off to a land: the hall fades, name and all")
	m.back()
	await arrive()
	check("Box 27, unopened" in m.words() and s._hall.visible, "...and is there again on the full map")
	# the keys
	for i in 12:
		await key(KEY_TAB)
		if focus() != null and focus().get("what") == "hall":
			break
	check(focus() != null and focus().get("what") == "hall" and s._hot == "hall", "Tab gets to the hall's name, and the hall lights up")
	await key(KEY_ENTER)
	await frames()
	check(m.windows.size() == 1 and focus() == m.button("Open Box 27"), "Enter opens the card, on its button")
	await key(KEY_ESCAPE)
	check(m.windows.is_empty() and m.at("realm"), "Escape closes it")
	# how far one is
	for how in [[0, false, "unopened", "Open Box 27"], [1, false, "half done", "Carry on"], [5, false, "half done", "Carry on"], [6, false, "half done", "Carry on"], [6, true, "stamped", "Carry on"], [-1, true, "stamped", "Open Box 27"], [2, true, "half done", "Carry on"]]:
		_place(how[0])
		Progress.reset_memory()
		if how[1]:
			Progress.give_choice("box27")
		await open()
		its.hall()
		check(("Box 27, " + how[2]) in m.words() and m.button(how[3]) != null, "left at step %d%s: \"%s\", \"%s\"" % [how[0], ", stamped before" if how[1] else "", how[2], how[3]])
	_place(-1)
	Progress.reset_memory()
	await leave()


# In a lobby and in a round the hall is there to look at, and the box stays shut.
func _shut_box(where: String) -> void:
	its.hall()
	await frames()
	check(m.windows.size() == 1 and m.button("Open Box 27") == null and m.button("Carry on") == null and "Come by from the main menu" in m.words(), "%s: the hall's card has no button, and says when to come by" % where)
	main.open_box27()
	await frames(3)
	check(not m.at("box27") and main.menu_pages["box27"].box == null and not main.music.hushed, "...and there is no way round it")
	m._shut_all()


# What the menus do for the box.
func _box() -> void:
	_place(-1)
	Progress.reset_memory()
	var way_in = main.menu_pages["box27"]
	await open()
	its.hall()
	m.press("Open Box 27")
	var box: Control = way_in.box
	check(box is Box27 and m.at("box27") and way() == ["main", "info", "realm", "box27"] and m.windows.is_empty(), "Open Box 27: the desk instead of the map")
	check(main.music.hushed and not main.music.silent, "...and the music steps back")
	await frames(3)
	check(its.stage == null and its.shelf.names().is_empty() and (main.title_screen == null or main.title_screen._held), "...the painting is put away, and the title's scene (there is none without a window) isn't drawn under it")
	main.open_box27()
	check(way_in.box == box and m.stack.size() == 4, "...only ever one of them")
	root.size = Vector2i(1280, 720)
	await frames(4)
	check(way_in.box == box and is_instance_valid(box) and box.size == Vector2(1280, 720) and m.at("box27"), "another size of window: the same desk, as big as that")
	root.size = Vector2i(1920, 1080)
	await frames(4)
	await key(KEY_ESCAPE)
	await frames(3)
	check(m.at("realm") and way_in.box == null and not is_instance_valid(box) and not main.music.hushed, "Escape at the box: back to the map")
	check(way() == ["main", "info", "realm"] and its.stage != null and "Box 27, unopened" in m.words(), "...the way one came, with its painting")
	await arrive()
	its.hall()
	m.press("Open Box 27")
	box = way_in.box
	box.stamped.emit("unsolved")
	check(not main.music.silent, "one stamp leaves the music alone")
	box.stamped.emit("solved")
	check(main.music.silent, "...the other one silences it")
	box.unstamped.emit()
	check(not main.music.silent and main.music.hushed, "...until the ending is left")
	box.stamped.emit("solved")
	check(box.reward.call() and Progress.choices_left() == 1 and box.reward.call() and Progress.choices_left() == 1, "a stamp earns one special voucher, once")
	box.pick_reward.call()
	await frames(3)
	check(m.windows.size() == 1 and m.windows[-1]["title"] == "Special Voucher" and m.at("box27") and way_in.box == box, "it can be spent at once, in a window over the desk")
	await key(KEY_ESCAPE)
	await frames()
	check(m.windows.is_empty() and m.at("box27") and way_in.box == box, "Escape puts that window away and nothing under it")
	box.ending = Ended.new()
	box.add_child(box.ending)
	way_in._spent("nothing")
	check(not box.ending.taken, "a voucher left: the ending keeps its button")
	Progress.data()["choices"]["box27"] = "spent"
	way_in._spent("nothing")
	check(box.ending.taken and not box.reward.call(), "none left: the ending is told")
	Progress.give_choice("a_test")
	box.pick_reward.call()
	box.leave()
	await frames(3)
	check(m.windows.is_empty() and m.at("realm") and not main.music.silent and not main.music.hushed, "Back to the map: the window goes too, and the music is back")
	way_in._spent("nothing")   # (nobody is asked anything any more)
	for how in ["a round beginning", "another page of the menus"]:
		main.open_box27()
		box = way_in.box
		check(box != null and main.music.hushed, "(open once more)")
		if how == "a round beginning":
			main._hide_menus()
		else:
			m.jump(0)
		await frames(4)
		check(way_in.box == null and not is_instance_valid(box) and not main.music.hushed and not m.at("realm"), "%s puts the box away, and the map doesn't come after it" % how)
		main._show_menu("")
		await frames(3)
	_place(-1)
	Progress.reset_memory()


class Ended extends Control:
	var taken := false
	func reward_taken() -> void:
		taken = true
	func escape() -> void:
		pass


# ---------------------------------------------------------------- the harbor

func _harbor() -> void:
	await open()
	check("No boats yet" in m.words(), "no community maps: the full map says so")
	await click(its.stage._on_screen("harbor", 850, 330))
	check(m.at("land") and m._title.text == "Community Harbor" and "Creative" in m.words(), "...and the harbor tells how to get some")
	await open(boats(30))
	m.go("land", "harbor")
	await arrive()
	check(boats(30).all(func(e): return photo(e["path"]) != null), "thirty maps: all of them there, as pictures")
	m.press("See them in the harbor")
	await arrive()
	check(its.pier.here().size() == its.BERTHS.size(), "in the harbor: as many as fit in the picture")
	m.press("More boats")
	await frames()
	check(its.pier.first == its.BERTHS.size(), "...and the rest of them sail in on \"More boats\"")
	await click(its.pier.get_global_transform() * (its.BERTHS[2] * its.pier.size.x / its.SEA.x))
	var want: Dictionary = its.boats[its.BERTHS.size() + 2]
	check(m.windows.size() == 1 and m.windows[-1]["path"] == want["path"] and "60 m across" in m.words() and "by Pip" in m.words(), "a click on a boat shows what it is")
	m.shut()
	m.press("See the pictures")
	# a real file, read in the background
	var path := MapData.user_path_for("Real Boat", false)
	var map := MapData.empty_map("Real Boat")
	map["author"] = "Marrow"
	MapData.save_file(map, path)
	await leave()
	main.open_maps()
	m.go("land", "harbor")
	check(photo(path) != null and await until(func(): return "by Marrow" in m.words()), "who made it is read from its file")
	its.card(path)
	check("by Marrow" in m.words() and "m across" in m.words(), "...and how big it is")
	check(m.button("Practice there") != null, "...and it can be played")
	await leave()
	# one that isn't a map at all
	var broken := FileAccess.open(path, FileAccess.WRITE)
	broken.store_string("{")
	broken.close()
	Data._heads.erase(path)
	have([{"path": path, "name": "Real Boat", "built_in": false}])
	m.go("land", "harbor")
	its.card(path)
	check(await until(func(): return "This file can't be read." in m.words()), "a file that is no map: its card says so, and nothing breaks")
	await leave()
	DirAccess.remove_absolute(path)


# Two community maps have a card as the game's own maps have (Dec 26): RealmData.HARBOR_CARDS.
func _harbor_cards() -> void:
	await open(known_boats() + boats(2))
	m.go("land", "harbor")
	await arrive()
	var pic_of := func(path: String) -> String:
		var seen: TextureRect = photo(path).find_child("Seen", true, false)
		for h in its._hung:
			if h[0] == seen:
				return h[1]
		return ""
	for e in known_boats():
		var id := Data.harbor_id(e["name"])
		var known: Array = Data.HARBOR_CARDS[id]
		check(photo(e["path"]) != null and pic_of.call(e["path"]) == "cards/%s_1" % id, "%s stays in the harbor, with its own picture" % e["name"])
		photo(e["path"]).pressed.emit()
		await frames()
		var said: String = m.words()
		check([known[Data.LINE], Art.ERAS[known[Data.ERA]], known[Data.TIME], known[Data.SKY], "by Somebody"].all(func(w): return w in said), "...with its line, its era, its time of day and sky, and who made it")
		check("80 m across" in said, "...as big as its file says now")
		var node: Node = m.windows[-1]["node"]
		check(known[Data.CAPTION] in said and its.shelf.names().has("cards/%s_2" % id), "...its first picture, with what it shows")
		node.find_child("Turn_next", true, false).pressed.emit()
		check(node.find_child("Caption", true, false).text == known[Data.CAPTION + 1], "...the arrow: the second one")
		m.again()
		check(m.windows[-1]["node"].find_child("Caption", true, false).text == known[Data.CAPTION + 1], "...which stays when the card is made again")
		m.shut()
	photo("user://maps/not_there_1.json").pressed.emit()
	await frames()
	check(m.windows[-1]["node"].find_child("Turn_next", true, false) == null, "a boat without one: no picture")
	check(not "Medieval" in m.words() and not "modern" in m.words() and "60 m across" in m.words() and "Dusk" in m.words(), "...and what its file says, as ever")
	m.shut()
	check(pic_of.call("user://maps/not_there_1.json") == "", "...a paper boat on the page")
	m.go("surprise", {"dealt": known_boats().map(func(e): return e["path"]) + ["user://maps/not_there_0.json"], "taken": -1, "pot": its.the_pot(), "at": 0})
	await frames(3)
	check(its.cards.map(func(c): return c.pic) == Data.HARBOR_CARDS.keys().map(func(id): return "cards/%s_1" % id) + [""] and its.cards.all(func(c): return c.land == "harbor"), "Surprise me: their pictures on the cards")
	await leave()
	# the lobby's button (main.gd gives it the map's name too)
	var icons := {}
	for called in ["Battleground", "Duck Pond Deluxe"]:
		Art.thumb("user://maps/not_there.json", func(t): icons[called] = t, called)
	check(await until(func(): return icons.size() == 2), "small, for a button")
	check(icons.get("Battleground") == Art._thumbs.get("cards/battleground_1") and icons.get("Battleground") != null and icons.get("Duck Pond Deluxe") == Art.mark("boat", 48), "...its own picture, and a boat for a map without one")


# ---------------------------------------------------------------- Surprise me

func _surprise() -> void:
	main._settings.set_value("maps", "rotation", {"out": [], "in": []})
	await open(boats(2))
	var now: String = main._shown_map()
	m.press("Surprise me")
	await frames()
	var told: Dictionary = m.stack[-1][1]
	var d: Array = told["dealt"].duplicate()
	check(d.size() == 3 and d.all(func(p): return p in MapData.BUILT_IN) and not now in d, "three cards from the game's own maps, not the one we're on")
	check("%d maps" % USUAL in m.words() and "Three random maps" in m.words(), "...and the words that go with it")
	its.cards[0].pressed.emit()
	check(told["taken"] == -1, "a card still face down can't be taken")
	await until(func(): return its.cards.all(func(c): return c.face_up()))
	its.cards[1].pressed.emit()
	check("it is. Hide well." in m.words() and its.cards[1].end == "won" and its.cards[0].end == "lost", "one is taken")
	its.cards[2].pressed.emit()
	check(told["taken"] == 1, "...and that is that")
	m.redraw()
	check(m.stack[-1][1]["dealt"] == d and "it is. Hide well." in m.words() and its.cards[1].end == "won", "the page made again: the same cards, the same one taken")
	m.press("Show it on the map")
	await arrive()
	check(m.at("land") and its.land_of(d[1]) == its.stage.land and its.stage.lit == d[1] and not its.pictures and plates().size() == its.maps_of(its.stage.land).size(), "Show it on the map: its land, with its place lit")
	its.pictures = true
	m.back()
	check(m.at("realm"), "...and back over the three lands")
	m.press("Surprise me")
	told = m.stack[-1][1]
	await until(func(): return its.cards.all(func(c): return c.face_up()))
	m.press("Deal again")
	check(m.at("surprise") and told["taken"] == -1 and told["dealt"].size() == 3 and its.cards.all(func(c): return not c.face_up()), "Deal again: three cards, face down again")
	# what an older version of the game has kept of the rotation counts here as well
	main._settings.set_value("maps", "rotation", {"out": MapData.BUILT_IN.slice(3), "in": ["user://maps/away_on_the_shared_folder.json", "user://maps/not_there_1.json"]})
	m.redraw()
	var pot: Array = its.the_pot()
	check(told["dealt"].all(func(p): return p in pot) and "user://maps/not_there_1.json" in pot and not MapData.BUILT_IN[5] in pot and "%d maps" % pot.size() in m.words(), "dealt from the maps in the rotation, as it was saved")
	main._settings.set_value("maps", "rotation", {"out": [], "in": []})
	m.redraw()
	await until(func(): return its.cards.all(func(c): return c.face_up()))
	d = m.stack[-1][1]["dealt"].duplicate()
	its.cards[0].pressed.emit()
	m.press("Practice there")
	check(m.at("practice") and await until(func(): return main.map_path == d[0] and not main.map_pending(), 60.0), "Practice there: the Practice page, with that map")
	await leave()


# ---------------------------------------------------------------- from the main menu, to play on it

# Is that button on the menu's page, to be seen?
func _on_menu(called: String) -> bool:
	m.refresh()
	return m.button(called) != null and m.button(called).is_visible_in_tree()


func _to_play() -> void:
	await leave()
	m.go("play")
	m.go("create")
	m.go("practice")
	check(_on_menu(main.map_data["name"]), "Practice Alone says which map it is (%s)" % main.map_data["name"])
	m.press(main.map_data["name"])
	check(m.at("next") and m._title.text == "Pick a Map", "...and opens the maps to pick from")
	check(photo(main.map_path) != null and photo(main.map_path).chosen, "...at the land of the one in use, which wears the horns")
	for k in ["angel", "amp", "demon", "harbor"]:
		check(m.press(Art.NAMES[k]) and m.stack[-1][1]["land"] == k and its.maps_of(k).all(func(e): return photo(e["path"]) != null), "%s: all its maps" % Art.NAMES[k])
	m.press("Heinous Hellscape")
	photo(UNDER).pressed.emit()
	check(m.at("practice") and way() == ["main", "play", "create", "practice"], "one is picked, and the page it was for is back")
	check(await until(func(): return main.map_path == UNDER and not main.map_pending(), 60.0) and main.mode == "menu", "...the map is settled, and nothing starts yet")
	await frames(3)
	check(_on_menu("The Undercroft"), "...the page names it")
	m.press("Click the map for another one")
	check(m.at("next"), "the line under it opens them too")
	m.press("Surprise me")
	await until(func(): return its.cards.all(func(c): return c.face_up()))
	its.cards[2].pressed.emit()
	var won: String = m.stack[-1][1]["dealt"][2]
	check(m.press("Take this one") and way() == ["main", "play", "create", "practice"], "Surprise me from there: taken, and back at Practice")
	check(await until(func(): return main.map_path == won and not main.map_pending(), 60.0), "...with that map")
	m.press(main.map_data["name"])
	await key(KEY_ESCAPE)
	check(way() == ["main", "play", "create", "practice"], "Escape instead: back at Practice, nothing picked")
	# from Information: look around, and practice there if one likes it
	await leave()
	m.go("info")
	m.press("Map")
	m.go("land", "amp")
	photo("res://maps/last_resort.json").pressed.emit()
	check(m.button("Practice there") != null and m.button("Make it my home map") != null and m.button("Close") != null, "a card from Information: Practice there, Make it my home map, Close")
	m.press("Make it my home map")
	check(main._settings.get_value("maps", "home", "") == "res://maps/last_resort.json" and m.button("This is your home map") != null and m.button("This is your home map").disabled and "Last Resort is your home map now." in m.said, "Make it my home map: kept, and the card says so")
	m.press("Practice there")
	check(m.at("practice") and m.windows.is_empty() and main.mode == "menu", "Practice there: the Practice page, where one picks a side")
	check(await until(func(): return main.map_path == "res://maps/last_resort.json" and not main.map_pending(), 60.0) and _on_menu("The Last Resort"), "...with that map on it")
	check(main._remembered_map() == "res://maps/last_resort.json", "...and the game remembers it")
	m.back()
	check(m.at("land"), "Back from there: the map again")
	await leave()


# "Start from an official map" and "from one of mine" of a Creative Session.
func _to_build() -> void:
	var made := MapData.user_path_for("Mine To Build On", false)
	MapData.save_file(MapData.empty_map("Mine To Build On"), made)
	m.go("play")
	m.go("create")
	m.go("creative")
	var play = main.menu_pages["play"]
	play._build = "official"
	play._build_from = {}
	m.redraw()
	m.press("Pick a map")
	check(m.at("next") and m.button("Holy Horizon") != null and m.button("Community Harbor") == null and m.button("Surprise me") == null, "an official map to build on: the three lands, not the harbor, no surprises")
	m.press("Human Heartland")
	photo(ACRE).pressed.emit()
	check(way() == ["main", "play", "create", "creative"] and play._build_from.get("path", "") == ACRE and _on_menu("Restless Acre"), "...picked, and back at the Creative Session, which names it")
	m.press("Restless Acre")
	check(photo(ACRE) != null and photo(ACRE).chosen, "...and there it wears the horns")
	m.back()
	play._build = "mine"
	play._build_from = {}
	m.redraw()
	m.press("Pick a map")
	check(m.at("next") and photo(made) != null and photo(ACRE) == null and m.button("Holy Horizon") == null, "one of mine: only those")
	photo(made).pressed.emit()
	check(m.at("creative") and play._build_from.get("path", "") == made, "...picked, and back")
	DirAccess.remove_absolute(made)
	play._build = "new"
	play._build_from = {}
	await leave()


# ---------------------------------------------------------------- no dead buttons

# Whatever a button can change.
func _state() -> String:
	var told = m.stack[-1][1]
	return str([way(), m.windows.size(), told, its.pictures, its.first, its._pic, main.map_path, main.map_pending(), main._settings.get_value("maps", "home", "")])


# Every button of these pages, one at a time, each on a page of its own.
func _every_button() -> void:
	var dead := []
	var pressed := 0
	for what in ["realm", "angel", "amp", "demon", "harbor", "names", "boats", "card", "surprise", "taken", "next", "official"]:
		var i := 0
		while true:
			await leave()
			main._settings.set_value("maps", "home", "")
			have(boats(12))
			its.first = 0
			its.pictures = not what in ["names", "boats"]
			match what:
				"realm": main.open_maps()
				"card": m.go("land", "amp"); its.card(ACRE)
				"surprise", "taken": m.go("surprise", {"dealt": MapData.BUILT_IN.slice(3, 6), "taken": 0 if what == "taken" else -1, "pot": its.the_pot(), "at": 0})
				"next": m.go("play"); its.ask("begin", func(_e): pass)   # (picked, but not loaded: that is tried above)
				"official": main.menu_pages["realm"].ask("official", func(_e): pass)
				_: m.go("land", {"names": "demon", "boats": "harbor"}.get(what, what))
			await arrive()
			var all: Array = (m.windows[-1]["node"] if what == "card" else m._page).find_children("*", "BaseButton", true, false).filter(func(b):
				return not b.disabled and not (b.get("chosen") == true) and not b.name in ["Back", "Plate"] and not str(b.name).begins_with("Way") and not (what == "taken" and b is Art.Card))
			if i >= all.size():
				break
			var called := "%s: %s" % [what, all[i].name if not all[i].has_meta("words") else all[i].get_meta("words").text]
			var was := _state()
			all[i].pressed.emit()
			await frames(1)
			pressed += 1
			if _state() == was:
				dead.append(called)
			i += 1
			await until(func(): return not main.map_pending(), 60.0)
	its.pictures = true
	check(dead.is_empty() and pressed > 60, "every button on these pages does something (%d pressed)%s" % [pressed, "" if dead.is_empty() else ": not " + ", ".join(PackedStringArray(dead))])
	await leave()


# ---------------------------------------------------------------- in a lobby

func _lobby() -> void:
	# as the host (no socket is opened for it)
	main._make_net()
	main.net.set_process(false)
	main.net.set_physics_process(false)
	main.net.is_host = true
	main.net.phase = "lobby"
	main.mode = "online"
	main._hide_menus()
	main.online_lobby([main.my_name], "lobby")
	await frames(3)
	check(_on_menu(main.map_data["name"]), "the lobby's picture names the map")
	check(_on_menu("Next map") and _on_menu("Rotation"), "...and the host has the next map and the rotation")
	m.press("Next map")
	check(m.at("next") and m._title.text == "Pick the Next Map" and photo(main.map_path) != null and photo(main.map_path).chosen, "Next map: the maps to pick from, horns on the one the room is on")
	await key(KEY_ESCAPE)
	check(m.at("lobby"), "Escape: the lobby")
	m.press("Next map")
	m.press("Heinous Hellscape")
	photo(UNDER).pressed.emit()
	check(m.at("lobby"), "a picture is clicked: the lobby is back at once")
	check(await until(func(): return main.map_path == UNDER and not main.map_pending(), 60.0), "...and the host's game loads it")
	await frames(3)
	check(_on_menu("The Undercroft") and main.mode == "online" and m.shows("lobby"), "...and the lobby says so")
	m.press("The Undercroft")
	check(m.at("realm") and its.here == UNDER, "the picture of the map opens the three lands, which know where we are")
	await _shut_box("in a lobby")
	m.go("land", "demon")
	photo(UNDER).pressed.emit()
	check("You're here now" in m.words() and m.button("Play this one next") != null and m.button("Practice there") == null, "a card there: Play this one next, no Practice")
	m.press("Make it my home map")
	check(main._settings.get_value("maps", "home", "") == UNDER, "...and the home map")
	m.shut()
	for left in ["realm", "lobby"]:
		await key(KEY_ESCAPE)
		check(m.at(left), "Escape: %s" % left)
	m.press("Next map")
	m.press("Surprise me")
	main.net.vote.how = MapVote.VOTE
	m.redraw()
	check("After this round, everybody votes." in m.words() and m.button("Out of %d maps. Choose the maps" % its.the_pot().size()) != null, "Surprise me in the lobby: from the maps in the rotation, and it says that everybody votes later")
	await until(func(): return its.cards.all(func(c): return c.face_up()))
	its.cards[0].pressed.emit()
	var won: String = m.stack[-1][1]["dealt"][0]
	check(m.press("Play this one next") and m.at("lobby"), "...one is taken, and the lobby is back")
	check(await until(func(): return main.map_path == won and not main.map_pending(), 60.0), "...with that map")
	# ...a slice at a time, as with a window (headless runs build a map at once)
	main.change_map(UNDER)
	await until(func(): return main.map_path == UNDER and not main.map_pending(), 60.0)
	main._in_slices = true
	main.open_maps()
	m.go("land", "amp")
	photo("res://maps/everything_must_go.json").pressed.emit()
	m.press("Play this one next")
	check(main.map_pending() and main._map_screen != null and main.map_path == UNDER, "built in slices: the loading screen is up, the old map still there")
	main.open_maps()
	check(not m.at("realm"), "...and the map pages don't open over it")
	check(await until(func(): return not main.map_pending() and main._map_screen == null, 90.0), "...and then it is done")
	check(main.map_path == "res://maps/everything_must_go.json" and _on_menu("Everything Must Go") and m.shows("lobby"), "...the new map is there, and so is the lobby")
	main.open_maps()
	m.go("land", "amp")
	photo("res://maps/playground.json").pressed.emit()
	m.press("Play this one next")
	await frames(5)
	main.mode = "menu"   # (the lobby left meanwhile)
	check(await until(func(): return main._map_screen == null, 30.0), "the lobby left while it builds: the loading screen goes")
	main._map_hurry = true
	check(await until(func(): return not main.map_pending(), 60.0) and main.map_path == "res://maps/playground.json", "...and the map is finished behind the menu")
	main._map_hurry = false
	main._in_slices = false
	main.mode = "online"
	main.online_lobby([main.my_name], "lobby")
	main.open_maps()
	check(m.at("realm") and main._over_the_lands(), "while the painting is up nothing is built behind it")
	m.go("land", "angel")
	main.online_lobby([main.my_name, "Pip"], "lobby")
	check(m.at("land"), "somebody joins: the host is still on the page")
	its.card(MapData.BUILT_IN[0])
	main._hide_menus()   # (as online_round_start does)
	await frames(3)
	check(m.base == "" and m.windows.is_empty() and its.stage == null and not main._over_the_lands() and not its._held, "a round beginning closes it, card and all")


func _guest() -> void:
	main.net.is_host = false
	main.online_lobby([main.my_name, "Pip"], "lobby")
	check(_on_menu("Playground") and not _on_menu("Next map"), "a guest reads the map's name, and may look at all of them")
	m.press("Playground")
	await arrive()
	check(m.at("realm") and m.button("Surprise me") == null and "The host picks the map." in m.words(), "a guest: no Surprise me, and it says who picks")
	m.go("land", "amp")
	photo("res://maps/playground.json").pressed.emit()
	check(m.button("Play this one next") == null and m.button("Practice there") == null and m.button("Take this one") == null and "The host picks the map." in m.words(), "...a card to look at, nothing to pick")
	check("You're here now" in m.words(), "...and where the room is right now")
	check(m.button("Make it my home map") != null, "...and the home map is one's own")
	var was: String = main.map_path
	its.choose(UNDER)
	await frames()
	check(main.map_path == was and not main.map_pending() and m.windows.size() == 1, "...and no way round it")
	m.shut()
	main.open_maps("next")
	check(not m.at("next"), "...nor by the host's page")
	m.jump(m.floor_at)
	check(m.at("lobby"), "...and back in the lobby")
	main._show_menu("")
	await frames(3)


# ---------------------------------------------------------------- in a round of Practice

func _paused() -> void:
	main.start_practice()
	await frames(3)
	m.open("esc")
	check(m.press("Map") and m.at("realm"), "paused in Practice: Map opens the three lands")
	await arrive()
	check(m.button("Surprise me") == null and not "host" in m.words(), "...to look around: nothing to pick, and no word of a host")
	await click(its.stage._on_screen("demon", 936, 589))
	check(m.at("land") and its.stage.land == "demon", "...with the mouse as in the menus")
	m.back()
	await arrive()
	await _shut_box("in a round")
	m.go("land", "demon")
	await arrive()
	photo(UNDER).pressed.emit()
	check(m.button("Practice there") == null and m.button("Play this one next") == null and m.button("Close") != null, "...a card without a way out of the round")
	await key(KEY_ESCAPE)
	check(m.windows.is_empty() and m.at("land"), "Escape: the card closes")
	await key(KEY_ESCAPE)
	check(m.at("realm"), "Escape: the three lands")
	await key(KEY_ESCAPE)
	check(m.at("esc") and main.mode == "practice", "Escape: the paused menu")
	await key(KEY_ESCAPE)
	check(m.base == "" and main.mode == "practice", "Escape: the round goes on")
	await frames(3)
	check(its.stage == null and its.maps.is_empty(), "...and nothing of the map is left")
	main._show_menu("")
	await frames(3)
