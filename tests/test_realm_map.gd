# The realm map (Dec 25: realm_map.gd, realm_pages.gd, realm_data.gd): every map of the game has its place, its words and
# its pictures; at every size of window all of it can be read and pressed; the mouse and the keys get everywhere and back;
# a guest can look but not pick; the harbor with no boats and with many; Surprise me; the pot; and it does in the game what
# the drop-down list did.
#   godot --headless -s res://tests/test_realm_map.gd
extends SceneTree

const RealmMap = preload("res://scripts/realm_map.gd")
const Data = preload("res://scripts/realm_data.gd")
const Art = preload("res://scripts/realm_art.gd")
const MapVote = preload("res://scripts/map_vote.gd")
const MapData = preload("res://scripts/map_data.gd")
const SIZES := [[1920, 1080, 1.0], [1280, 720, 1.0], [1366, 768, 1.0], [1000, 700, 1.0], [3440, 1440, 1.0], [2560, 1440, 1.0], [1024, 768, 1.0], [1920, 1200, 1.0], [1920, 1080, 1.5], [1280, 720, 1.4]]

var USUAL := MapData.BUILT_IN.size() - MapVote.RESTING.size()   # the game's own maps in the pot from the start
var failures := 0
var main
var page: Control
var got := []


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


func press(key: Key, shift := false) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.shift_pressed = shift
		e.pressed = down
		root.push_input(e)
	await frames()


func click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	root.push_input(m, true)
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


func open(more := {}, boat_count := 0) -> Control:
	got.clear()
	var opts := {"maps": MapData.list_maps().filter(func(m): return m["built_in"]) + boats(boat_count), "can_pick": true, "room": true, "here": MapData.BUILT_IN[0], "home": "", "pot": {}}
	opts.merge(more, true)
	page = RealmMap.open(root, opts)
	page.closed.connect(func(): got.append(["closed"]))
	page.picked.connect(func(p): got.append(["picked", p]))
	page.home_picked.connect(func(p): got.append(["home", p]))
	page.pot_changed.connect(func(p): got.append(["pot", p]))
	return page


func arrive() -> void:
	page._since = 99.0
	if page._flying != null and page._flying.is_running():
		page._flying.custom_step(9.0)
	await frames()


func all_buttons(on: Node) -> Array:
	var out := []
	for c in on.get_children():
		if c is Control and not c.visible:
			continue
		if c is BaseButton:
			out.append(c)
		out.append_array(all_buttons(c))
	return out


func words(on: Node) -> String:
	var out := ""
	for c in on.get_children():
		if c is Control and not c.visible:
			continue
		if c is Label or c is Button:
			out += c.text + "\n"
		elif c is Art.Words:
			out += c.text + "\n"
		out += words(c)
	return out


func button(text: String) -> BaseButton:
	for b in all_buttons(page):
		if b is Button and b.text == text:
			return b
	return null


func _run() -> void:
	_facts()
	for s in SIZES:
		await _fits(s)
	root.size = Vector2i(1920, 1080)
	root.content_scale_factor = 1.0
	await _mouse()
	await _keys()
	await _guest()
	await _harbor()
	await _surprise()
	await _pot()
	await _in_the_game()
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
	# (kept as they are, and packed into the game)
	var pics := []
	for dir in ["", "cards/", "frames/"]:
		for f in DirAccess.get_files_at(Art.DIR + dir):
			if f.ends_with(".webp"):
				pics.append(dir + f)
	check(pics.size() == 32 + 12 + 24 or pics.size() == 32 + 24, "all the pictures (%d)" % pics.size())
	check(pics.all(func(f): return 'importer="keep"' in FileAccess.get_file_as_string(Art.DIR + f + ".import")), "none of them goes through the importer")
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	for p in ["preset.0", "preset.1"]:
		var also := str(presets.get_value(p, "include_filter", ""))
		check(["assets/realms/*.json", "assets/realms/*.webp", "assets/realms/cards/*.webp", "assets/realms/frames/*.webp"].all(func(f): return f in also), "they go into the built game (%s)" % presets.get_value(p, "name", p))


# ---------------------------------------------------------------- at every size

# Everything inside the window, nothing over anything else that can be pressed.
func _look(what: String, on: Node, apart := true) -> Array:
	var bad := []
	var screen := root.get_visible_rect().grow(1.0)
	var rects := []
	for b: BaseButton in all_buttons(on):
		var in_scroll := false
		var p: Node = b.get_parent()
		while p != page:
			in_scroll = in_scroll or p is ScrollContainer or p is BaseButton
			p = p.get_parent()
		if in_scroll:
			continue
		var r := b.get_global_rect()
		if not screen.encloses(r):
			bad.append("%s: \"%s\" sticks out %s" % [what, b.text if b is Button else b, r])
		for o in rects:
			if apart and o[0].grow(-1.0).intersects(r.grow(-1.0)):
				bad.append("%s: \"%s\" lies over \"%s\"" % [what, b.text, o[1]])
		rects.append([r, b.text if b.text != "" else str(b.get("what"))])
	return bad


func _scrolls(on: Node) -> bool:
	return on.find_children("*", "ScrollContainer", true, false).any(func(c): return c.get_v_scroll_bar().max_value > c.size.y + 0.5 or c.get_v_scroll_bar().visible)


func _fits(s: Array) -> void:
	root.size = Vector2i(s[0], s[1])
	root.content_scale_factor = s[2]
	await frames(3)
	var bad := []
	open({}, 12)
	await arrive()
	bad.append_array(_look("full map", page))
	for t in [page._title, page._line]:
		for p in page._plates.get_children():
			if t.get_global_rect().intersects(p.get_global_rect()):
				bad.append("the title lies over %s" % p.what)
	for k in Art.LANDS:
		page.go(k)
		await arrive()
		bad.append_array(_look(k, page))
		for p in page._plates.get_children():
			if page._title.get_global_rect().intersects(p.get_global_rect()):
				bad.append("%s: the land's name lies over %s" % [k, p.what])
		for m in page.maps_of(k):
			page.pick(m["path"])
			await arrive()
			await frames()
			var card: Rect2 = page._card.get_global_rect()
			if not root.get_visible_rect().encloses(card):
				bad.append("%s: the card sticks out %s" % [m["name"], card])
			if button("Play this map") == null or not card.encloses(button("Play this map").get_global_rect()):
				bad.append("%s: no way to play it" % m["name"])
			if page._room().y > 680.0 and _scrolls(page._card):
				bad.append("%s: its words don't all fit on the card" % m["name"])
			for p in page._plates.get_children():
				if p.get_global_rect().intersects(card):
					bad.append("%s: %s lies under the card" % [m["name"], p.what])
			var at: Vector2 = page._on_screen(k, page._of[m["path"]]["at"].x, page._of[m["path"]]["at"].y) * page._k
			if card.has_point(at) or not root.get_visible_rect().has_point(at):
				bad.append("%s: the card hides the map itself" % m["name"])
	for which in ["list", "harbor", "surprise", "pot"]:
		page.show_page(which)
		await frames(4)
		bad.append_array(_look(which, page._over, which != "surprise"))
		for c in page._over.get_children():
			if c is Art.Pane and not root.get_visible_rect().encloses(c.get_global_rect()):
				bad.append("%s: the page sticks out %s" % [which, c.get_global_rect()])
		if which == "harbor" and page._room().y > 680.0:
			var go := button("Play this map").get_global_rect()
			for c in page._over.find_children("*", "ScrollContainer", true, false):
				if c.is_ancestor_of(button("Play this map")) and not c.get_global_rect().encloses(go):
					bad.append("harbor: the chosen boat's buttons are cut off %s" % go)
		if which == "surprise" and page.pages._row.get_global_rect().intersects(page.pages._on[1].get_global_rect()):
			bad.append("the cards lie over the buttons")
	page.close()
	check(bad.is_empty(), "%d x %d%s: everything fits%s" % [s[0], s[1], "" if s[2] == 1.0 else " at %.1f" % s[2], "" if bad.is_empty() else "\n      " + "\n      ".join(PackedStringArray(bad.slice(0, 8)))])
	await frames()


# ---------------------------------------------------------------- the mouse

func _screen(k: String, at: Vector2) -> Vector2:
	return page._on_screen(k, at.x, at.y) * page._k


# Somewhere on a map that its name doesn't cover. (On a name itself a pretend mouse is no good: without a real one in the
# window, Godot forgets what is under it as soon as that moves, and names grow a little.)
func _beside(path: String) -> Vector2:
	var its: Dictionary = page._of[path]
	for v: Vector2 in its["shape"]:
		var at := its["at"].lerp(v, 0.7) as Vector2
		if Geometry2D.is_point_in_polygon(at, its["shape"]) and page._plates.get_children().all(func(p): return not p.get_global_rect().has_point(_screen(page.land, at))):
			return _screen(page.land, at)
	return Vector2.ZERO


func _mouse() -> void:
	open({}, 3)
	await arrive()
	check(page._plates.get_child_count() == 4 and "3 maps" in words(page) and "5 maps" in words(page) and "4 maps" in words(page) and "3 community maps" in words(page), "the full map: three lands and the harbor, with how many maps each has")
	for k in ["cloud", "Halo Works", "Do Not Touch", "No Refunds", "idea", "Idea"]:
		check(not k in words(page), "no word of \"%s\"" % k)
	# the & is a letter: its two holes are sea
	var d: Dictionary = page._doc["lands"]["amp"]
	check(page.at_point(page._on_screen("amp", 756, 409)) == "amp" and page.at_point(page._on_screen("amp", 720, 230)) != "amp", "the & is the &, not the water in its holes")
	check(page.at_point(Vector2(5, 500)) == "", "the open sky is nothing")
	await click(_screen("amp", Vector2(756, 409)))
	check(page.land == "amp" and page.flying(), "a click on the &: off to the Human Heartland")
	await arrive()
	check(page._plates.get_child_count() == 5 and page.shelf.names().any(func(n): return n == "amp") and not page.shelf.names().any(func(n): return n == "angel" or n == "demon"), "its five maps have their names, and only its pictures are there")
	for m in page.maps_of("amp"):
		var at: Dictionary = page._of[m["path"]]
		check(page.at_point(page._on_screen("amp", at["at"].x, at["at"].y)) == m["path"], "%s can be clicked where it lies" % m["name"])
	var acre := "res://maps/restless_acre.json"
	await click(_beside(acre))
	await arrive()
	check(page.sel == acre and "Restless Acre" in words(page._card) and "64 m across" in words(page._card) and "Fog" in words(page._card) and "Medieval" in words(page._card), "a click on one: its card, with what it is like")
	var was: String = page._card.get_child(0).pic
	page._card.get_child(0).get_child(0).pressed.emit()
	check(page._card.get_child(0).pic != was, "...and a second picture")
	var ideas: Array = d["ideas"] + d["open"]
	check(ideas.all(func(i): return page.at_point(page._on_screen("amp", i["at"][0], i["at"][1])) == ""), "what is still under fog can't be clicked")
	await click(_screen("amp", Vector2(1400, 420)))
	check(page.sel == "" and page._card == null, "a click on the sea closes the card")
	await arrive()
	page.pick(acre)
	await arrive()
	button("Make home").pressed.emit()
	check(got == [["home", acre]] and button("Your home map").disabled, "Make home")
	button("Play this map").pressed.emit()
	check(got.slice(1) == [["closed"], ["picked", acre]], "Play this map: the page is gone and the map is picked")
	var gone: WeakRef = weakref(page.shelf)
	page = null
	await frames(4)
	check(await until(func(): return gone.get_ref() == null), "...and none of its pictures is kept")

	open()
	await arrive()
	page.go("demon")
	await arrive()
	page.pick("res://maps/ash_island.json")
	await click(Vector2(960, 540), MOUSE_BUTTON_XBUTTON1)
	check(page.sel == "" and page.land == "demon", "the mouse's back button: the card closes")
	await click(Vector2(960, 540), MOUSE_BUTTON_XBUTTON1)
	check(page.land == "", "...then back to all three lands")
	await click(Vector2(960, 540), MOUSE_BUTTON_XBUTTON1)
	check(got == [["closed"]], "...then out")
	await frames()


# ---------------------------------------------------------------- the keys

func _focus() -> Control:
	return root.gui_get_focus_owner()


func _keys() -> void:
	open({}, 2)
	await arrive()
	await press(KEY_TAB)
	check(_focus() != null and page.is_ancestor_of(_focus()), "Tab finds the first name")
	var seen := {}
	for i in 12:
		seen[_focus()] = true
		await press(KEY_TAB)
		if _focus() == null or not page.is_ancestor_of(_focus()):
			seen[null] = true
	check(not seen.has(null) and seen.size() >= 7, "...and then all the others, and never leaves the page (%d)" % seen.size())
	page._plates.get_child(2).grab_focus()
	await press(KEY_ENTER)
	check(page.land == "demon", "Enter on a land goes there")
	await arrive()
	check(_focus() != null and page._plates.is_ancestor_of(_focus()), "...and its first map has the keys")
	await press(KEY_ENTER)
	await arrive()
	check(page._card != null and _focus() == button("Play this map"), "Enter on a map opens its card, on \"Play this map\"")
	await press(KEY_ESCAPE)
	check(page.sel == "" and page.land == "demon", "Escape: the card closes")
	await press(KEY_ESCAPE)
	check(page.land == "", "Escape: all three lands")
	await arrive()
	for which in ["list", "harbor", "surprise", "pot"]:
		page.show_page(which)
		await frames()
		await press(KEY_TAB)
		check(_focus() != null and page._over.is_ancestor_of(_focus()), "%s: the keys are on the page, not on the map under it" % which)
	await press(KEY_ESCAPE)
	check(page.over == "surprise", "Escape: from the pot to Surprise me")
	await press(KEY_ESCAPE)
	check(page.over == "" and got.is_empty(), "Escape: back to the map")
	await press(KEY_ESCAPE)
	check(got == [["closed"]], "Escape: out")
	await frames()


# ---------------------------------------------------------------- a guest

func _guest() -> void:
	open({"can_pick": false, "here": "", "here_name": "Last Call", "home": "res://maps/cloud_nine.json"}, 2)
	await arrive()
	check(not "Surprise me" in words(page) and "host" in words(page), "a guest: no Surprise me, and it says who picks")
	page.go("amp", "res://maps/last_call.json")
	await arrive()
	check(button("Play this map") == null and button("Make home") == null and "The host picks the map." in words(page._card), "...a card to look at, nothing to press")
	check("You're here now" in words(page._card), "...and where the room is right now")
	page.play("res://maps/last_call.json")
	check(got.is_empty(), "...and no way round it")
	page.show_page("harbor")
	await frames()
	check(button("Play this map") == null, "...nor in the harbor")
	page.close()
	await frames()


# ---------------------------------------------------------------- the harbor

func _harbor() -> void:
	open()
	await arrive()
	check("No boats yet" in words(page), "no community maps: the full map says so")
	await click(_screen("harbor", Vector2(850, 330)))
	check(page.over == "harbor" and "Creative" in words(page._over) and button("Play this map") == null, "...and the harbor tells how to get some")
	page.close()
	await frames()
	open({}, 30)
	await arrive()
	page.show_page("harbor")
	await frames(3)
	var rows := all_buttons(page._over).filter(func(b): return b is Art.Row)
	check(rows.size() == 30, "thirty maps: all of them in the list")
	check(page.pages._pier.here().size() == page.pages.BERTHS.size(), "...as many as fit in the picture")
	button("More boats").pressed.emit()
	await frames()
	check(page.pages._pier.first == page.pages.BERTHS.size() and page.pages.boat == page.boats[page.pages.BERTHS.size()]["path"], "...and the rest of them sail in on \"More boats\"")
	var pier: Control = page.pages._pier
	await click(pier.get_global_transform() * (page.pages.BERTHS[2] * pier.size.x / page.pages.SEA.x))
	var want: String = page.boats[page.pages.BERTHS.size() + 2]["path"]
	check(page.pages.boat == want and "60 m across" in words(page._over) and "by Pip" in words(page._over), "a click on a boat shows what it is")
	button("Play this map").pressed.emit()
	check(got == [["closed"], ["picked", want]], "...and it can be played")
	await frames()
	# a real file, read in the background
	var path := MapData.user_path_for("Real Boat", false)
	var m := MapData.empty_map("Real Boat")
	m["author"] = "Marrow"
	MapData.save_file(m, path)
	open({"maps": MapData.list_maps()})
	await arrive()
	page.pages.boat = path
	page.show_page("harbor")
	check(await until(func(): return "by Marrow" in words(page._over)), "who made it is read from its file")
	DirAccess.remove_absolute(path)
	page.close()
	await frames()


# ---------------------------------------------------------------- Surprise me, and the pot

func _surprise() -> void:
	open({"votes": true}, 2)
	await arrive()
	button("Surprise me").pressed.emit()
	await frames()
	var d: Array = page.pages.dealt.duplicate()
	check(d.size() == 3 and d.all(func(p): return p in MapData.BUILT_IN) and not MapData.BUILT_IN[0] in d, "three cards from the game's own maps, not the one we're on")
	check("After this round, everybody votes." in words(page._over) and "%d maps" % USUAL in words(page._over), "...and the words that go with it")
	page.pages._take(0)
	check(page.pages.chosen == -1, "a card still face down can't be taken")
	await until(func(): return page.pages._on.all(func(c): return c.face_up()))
	page.pages._take(1)
	check("it is. Hide well." in words(page._over) and page.pages._on[1].end == "won" and page.pages._on[0].end == "lost", "one is taken")
	page.pages._take(2)
	check(page.pages.chosen == 1, "...and that is that")
	button("Show it on the map").pressed.emit()
	await arrive()
	check(page.over == "" and page.sel == d[1] and page._card != null, "Show it on the map")
	page.show_page("surprise")
	await until(func(): return page.pages._on.all(func(c): return c.face_up()))
	d = page.pages.dealt.duplicate()
	page.pages._take(0)
	button("Play this map").pressed.emit()
	check(got == [["closed"], ["picked", d[0]]], "Play this map")
	await frames()


func _pot() -> void:
	open({"pot": {"out": [], "in": ["user://maps/away_on_the_shared_folder.json"]}}, 2)
	await arrive()
	page.show_page("surprise")
	await frames()
	button("Choose the maps").pressed.emit()
	await frames(3)
	var rows := all_buttons(page._over).filter(func(b): return b is Art.Row)
	check(rows.size() == 14 and "%d maps in the pot" % USUAL in words(page._over), "every map with a check mark or without (the Playground without: Ted, Dec 26)")
	var order: Array = (Art.LANDS + ["harbor"]).map(func(k): return page.maps_of(k).map(func(m): return m["path"])).reduce(func(a, b): return a + b, [])
	rows.append(rows.pop_at(order.find("res://maps/playground.json")))   # (it last, the two boats before it)
	rows[0].pressed.emit()
	rows[-2].pressed.emit()
	check(got.size() == 2 and got[1][1]["out"].size() == 1 and "user://maps/not_there_1.json" in got[1][1]["in"], "one out, a boat in: kept at once")
	check("user://maps/away_on_the_shared_folder.json" in got[1][1]["in"], "...and a map that isn't here right now keeps its check mark")
	for i in range(1, USUAL - 2):
		rows[i].pressed.emit()
	var kept: Dictionary = page.ask["pot"]
	check(got[-1][1]["out"].size() == USUAL - 2 and button("Deal from this list").disabled == false, "down to three")
	rows[USUAL - 1].pressed.emit()
	check("Three is the minimum" in words(page._over) and button("Deal from this list").disabled and page.ask["pot"] == kept, "fewer than three won't do")
	button("Only what's in the game").pressed.emit()
	check(got[-1][1]["out"].is_empty() and "%d maps in the pot" % USUAL in words(page._over) and not "res://maps/playground.json" in got[-1][1]["in"], "Only what's in the game")
	rows[-1].pressed.emit()
	check(got[-1][1]["in"].has("res://maps/playground.json") and "%d maps in the pot" % (USUAL + 1) in words(page._over), "the host may put the Playground in by hand")
	button("Check all").pressed.emit()
	check(got[-1][1]["in"].size() == 4 and "14 maps in the pot" in words(page._over), "Check all")
	button("Deal from this list").pressed.emit()
	await frames()
	check(page.over == "surprise" and "14 maps" in words(page._over), "...and the cards come from that")
	page.close()
	await frames()


# ---------------------------------------------------------------- in the game itself

func _in_the_game() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main.booted:
		await process_frame
	await frames(4)
	var keep_last = main._settings.get_value("maps", "last", "")
	var keep_home = main._settings.get_value("maps", "home", "")
	check(main._menu_map.is_visible_in_tree() and main._menu_map.text == "Map: " + main.map_data["name"], "the main menu's button says which map it is (%s)" % main._menu_map.text)
	main._menu_map.pressed.emit()
	check(main.tutorial is RealmMap and main.tutorial.can_pick(), "...and opens the realm map")
	main.close_tutorial()
	check(main.tutorial == null, "closed again")
	main.open_maps()
	page = main.tutorial
	page.go("amp", "res://maps/last_resort.json")
	button("Play this map").pressed.emit()
	check(await until(func(): return main.mode == "practice" and main.map_path == "res://maps/last_resort.json", 60.0), "a map picked in the menu: Practice starts there")
	check(main.tutorial == null and main._remembered_map() == "res://maps/last_resort.json", "...the page is gone, and the game remembers the map")
	main._show_menu("")
	await frames(3)

	# in a lobby, as the host (no socket is opened for it)
	main._make_net()
	main.net.set_process(false)
	main.net.set_physics_process(false)
	main.net.is_host = true
	main.net.phase = "lobby"
	main.mode = "online"
	main._hide_menus()
	main.online_lobby([main.name_edit.text], "lobby")
	await frames(3)
	check(main._map_button.is_visible_in_tree() and main._map_button.text == main.map_data["name"], "the lobby's button names the map")
	check(not main._look_button.visible and not main.lobby_map_label.visible, "...and the host needs no other")
	main._map_button.pressed.emit()
	page = main.tutorial
	check(page is RealmMap and page.can_pick() and page.ask["room"], "it opens the realm map")
	page.go("demon", "res://maps/undercroft.json")
	button("Make home").pressed.emit()
	check(main._settings.get_value("maps", "home", "") == "res://maps/undercroft.json", "Make home there is the lobby's Make home")
	button("Play this map").pressed.emit()
	check(await until(func(): return main.map_path == "res://maps/undercroft.json" and not main.map_pending(), 60.0), "Play this map: the host's game loads it")
	await frames(3)
	check(main._map_button.text == "The Undercroft" and main.mode == "online" and main.lobby_panel.visible, "...and the lobby says so")
	main.open_maps()
	page = main.tutorial
	check(str(page.ask["here"]) == "res://maps/undercroft.json", "opened again: it knows where we are")
	# ...a slice at a time, as with a window (headless runs build a map at once)
	main._in_slices = true
	page.go("amp", "res://maps/everything_must_go.json")
	button("Play this map").pressed.emit()
	check(main.map_pending() and main._map_screen != null and main.map_path == "res://maps/undercroft.json", "built in slices: the loading screen is up, the old map still there")
	check(await until(func(): return not main.map_pending() and main._map_screen == null, 90.0), "...and then it is done")
	check(main.map_path == "res://maps/everything_must_go.json" and main._map_button.text == "Everything Must Go" and main.lobby_panel.visible, "...the new map is there, and so is the lobby")
	main.open_maps()
	page = main.tutorial
	page.go("amp", "res://maps/playground.json")
	button("Play this map").pressed.emit()
	await frames(5)
	main.mode = "menu"   # (the lobby left meanwhile)
	check(await until(func(): return main._map_screen == null, 30.0), "the lobby left while it builds: the loading screen goes")
	main._map_hurry = true
	check(await until(func(): return not main.map_pending(), 60.0) and main.map_path == "res://maps/playground.json", "...and the map is finished behind the menu")
	main._map_hurry = false
	main._in_slices = false
	main.mode = "online"
	main.open_maps()
	page = main.tutorial
	main._hide_menus()
	main.close_tutorial()   # (as online_round_start does)
	check(main.tutorial == null, "a round beginning closes it")

	# as a guest
	main.net.is_host = false
	main.online_lobby([main.name_edit.text, "Pip"], "lobby")
	check(main._look_button.visible and main.lobby_map_label.visible and "Playground" in main.lobby_map_label.text, "a guest reads the map's name, and may look at all of them")
	main._look_button.pressed.emit()
	check(main.tutorial != null and not main.tutorial.can_pick(), "...but not pick")
	main.close_tutorial()
	main._settings.set_value("maps", "last", keep_last)
	main._settings.set_value("maps", "home", keep_home)
