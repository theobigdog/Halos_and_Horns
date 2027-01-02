# The Wardrobe, the Inventory, a voucher and the box for a code on the menus' frame (scripts/menu_wardrobe.gd): where every button
# leads, the way back, what fits at four sizes, and that a lobby or a round coming over the Wardrobe shuts it like leaving does.
#   godot --headless -s res://tests/test_menu_wardrobe.gd
extends SceneTree

const Unlocks = preload("res://scripts/unlocks.gd")
const Progress = preload("res://scripts/progress.gd")
const Characters = preload("res://scripts/characters.gd")
const LookBackups = preload("res://scripts/look_backups.gd")
const OwnedPage = preload("res://scripts/owned_page.gd")

var main: Node
var m
var pages
var failures := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	failures += int(not ok)


func _initialize() -> void:
	_go.call_deferred()


func frames(n := 3) -> void:
	for i in n:
		await process_frame


func esc() -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_ESCAPE
		e.keycode = KEY_ESCAPE
		e.pressed = down
		Input.parse_input_event(e)
	Input.flush_buffered_events()
	await frames()


func named(n: String) -> Control:
	return m.find_child(n, true, false)


func _go() -> void:
	LookBackups.dir_override = "user://test_menu_wardrobe_backups"
	for n in LookBackups._files():
		DirAccess.remove_absolute(LookBackups.dir().path_join(n))
	root.size = Vector2i(1920, 1080)
	Unlocks.force_all = false
	Progress.reset_memory()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await frames(6)
	m = main.menus
	pages = main.menu_pages["wardrobe"]
	Unlocks.deal_starters()
	main.set_outfits({})
	main.wardrobe_presets = []
	m.open("main")
	await _ways()
	await _looks()
	await _many()
	await _wearing()
	await _trying_on()
	await _shut_from_outside()
	await _old_files()
	await _sizes()
	await _opening()
	for n in LookBackups._files():
		DirAccess.remove_absolute(LookBackups.dir().path_join(n))
	main.queue_free()
	await frames()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures else 0)


# Every button leads somewhere, and Esc goes one step back each time.
func _ways() -> void:
	check(m.press("Wardrobe") and m.at("wardrobe") and pages.shown != null, "the main menu's Wardrobe opens it")
	await frames()
	var w = pages.shown
	check(w._names.keys().size() == 9 and m.button("More...") != null and m.button("Save this look") != null, "eight tabs and \"More...\"")
	var led := true
	for t in 8:
		m.press(w._names[t].text)
		await process_frame
		led = led and w._tabs.current_tab == t and w._names[t].chosen
	check(led, "each name turns to its cards")
	for team in ["Demon", "Angel"]:
		m.press(team)
		await process_frame
		led = led and w.team == team.to_lower() and m.pages["wardrobe"]["lit"] == ("R" if team == "Demon" else "L")
	check(led, "Angel and Demon switch the team, and the lights with it")
	m.press("More...")
	await process_frame
	var on_it := ["Add it", "Reset the view", "Restore...", "Redeem it", "Done"].filter(func(x): return m.button(x) == null)
	check(on_it.is_empty() and named("Random") != null, "\"More...\" has all of them %s" % [on_it])
	m.press("Restore...")
	await process_frame
	check(m.windows.size() == 2 and "Bring Back Older Looks" in m.words(), "...the older looks open over it")
	await esc()
	check(m.windows.size() == 1 and m.at("wardrobe"), "Esc: back to \"More...\"")
	m.press("Redeem it")
	await process_frame
	var field := named("RewardCode") as LineEdit
	field.text = "not a code"
	m.press("Redeem it")
	check("isn't valid" in named("CodeSaid").text and m.windows.size() == 2, "a wrong code is told so, and the box stays")
	await esc()
	await esc()
	check(m.windows.is_empty() and m.at("wardrobe"), "Esc twice: the Wardrobe")
	await esc()
	check(m.at("main") and pages.shown == null and main._outfits_at_open.is_empty(), "Esc: the main menu, and the Wardrobe is shut")
	check(m.press("Inventory") and m.at("inventory"), "the main menu's Inventory opens it")
	await esc()
	check(m.at("main"), "...and Esc leaves it")
	m.go("me")
	await frames()
	check(m.press("Redeem a code") and named("RewardCode") != null, "Quests & Rewards: a code")
	await esc()
	check(m.press("Your inventory") and m.at("inventory"), "...and the Inventory")
	await esc()
	check(m.at("me"), "Esc: back to the quests")
	Progress.data()["vouchers"] = 1
	Progress.data()["offer"] = []
	m.redraw()
	await frames()
	var ready: Array = m.find_children("Voucher*", "Button", true, false).filter(func(b): return b.is_visible_in_tree())
	check(ready.size() == 1, "...with a button for the voucher")
	if not ready.is_empty():
		ready[0].pressed.emit()
		await frames()
		check(named("Keep") != null and "Pick one, and keep it" in m.words(), "...that shows the three")
	await esc()
	await esc()
	check(m.at("main") and int(Progress.data()["vouchers"]) == 1, "Esc twice: the main menu, the voucher unspent")
	Progress.data()["vouchers"] = 0


# Saving, bringing back and deleting.
func _looks() -> void:
	m.go("wardrobe")
	await frames()
	var w = pages.shown
	m.press("Save this look")
	await process_frame
	var field := named("LookName") as LineEdit
	check(field != null and field.text == "" and field.placeholder_text != "", "Save this look asks for a name, and has none ready")
	m.press("Save it")
	await process_frame
	check(m.windows.is_empty() and main.wardrobe_presets.size() == 1 and LookBackups.called(main.wardrobe_presets[0]) == "", "saved without one")
	m.press(w._names[w.LOOKS_TAB].text)
	await process_frame
	check(_cards(w).size() == 1 and not "Look 1" in m.words() and _cards(w)[0].tooltip_text == "Right-click: name or delete this look", "its card is the picture alone: no \"Look 1\"")
	check(m.button("Save this look") == null and m.button("Name this look") != null, "worn and saved: the button gives it a name instead")
	m.press("Name this look")
	await process_frame
	field = named("LookName") as LineEdit
	check(m.windows.size() == 1 and field.text == "" and named("LookPicture") != null and not "Look 1" in m.words() and main.wardrobe_presets.size() == 1, "...its window shows which one it is by its picture")
	field.text = "Sunday Best"
	m.press("Keep the name")
	await process_frame
	check(m.windows.is_empty() and main.wardrobe_presets.size() == 1 and main.wardrobe_presets[0]["name"] == "Sunday Best" and "Sunday Best" in m.words(), "named: the card says so")
	check(m.button("Rename this look") != null, "...and the button under the figure offers another name")
	var pencil := _cards(w)[0].find_child("Pencil", true, false) as Button
	pencil.pressed.emit()
	await frames()
	field = named("LookName") as LineEdit
	check(m.windows.size() == 1 and field.text == "Sunday Best", "the pencil on its card opens the window with its name")
	m.press("Never mind")
	await process_frame
	await _right_click(w)
	field = named("LookName") as LineEdit
	check(m.windows.size() == 1 and field.text == "Sunday Best" and main.wardrobe_presets.size() == 1, "a right-click opens the same window, and deletes nothing by itself")
	m.press("Never mind")
	await process_frame
	check(m.windows.is_empty() and main.wardrobe_presets[0]["name"] == "Sunday Best", "...Never mind changes nothing")
	await _right_click(w)
	(named("LookName") as LineEdit).text = "  "
	m.press("Keep the name")
	await process_frame
	check(LookBackups.called(main.wardrobe_presets[0]) == "" and not "Sunday Best" in m.words(), "the name taken out again: the picture alone")
	await _right_click(w)
	(named("LookName") as LineEdit).text = "Sunday Best"
	(named("LookName") as LineEdit).text_submitted.emit("Sunday Best")
	await process_frame
	check(m.windows.is_empty() and main.wardrobe_presets[0]["name"] == "Sunday Best", "Enter keeps the name too")
	w.name_look(main.wardrobe_presets[0], "The Quite Long Friday One")
	await frames()
	var words: Label = _cards(w)[0].find_children("*", "Label", true, false).filter(func(l): return l.text == "The Quite Long Friday One")[0]
	check(words.get_line_count() <= words.max_lines_visible, "a long name is all there, in smaller letters (%d lines)" % words.get_line_count())
	w.name_look(main.wardrobe_presets[0], "Sunday Best")
	await process_frame
	# two looks, one name
	var one: Dictionary = main.outfits["angel"].duplicate()
	var other: Dictionary = Characters.matching_sets("angel").map(func(s): return s[1]).filter(func(o): return o != one)[0]
	w._wear(other)
	await process_frame
	check(m.button("Save this look") != null, "another look on: it can be saved")
	m.press("Save this look")
	await process_frame
	(named("LookName") as LineEdit).text = "Sunday Best"
	m.press("Save it")
	await process_frame
	check(main.wardrobe_presets.map(func(p): return p["name"]) == ["Sunday Best", "Sunday Best 2"], "a second one of that name gets a 2 (%s)" % [main.wardrobe_presets.map(func(p): return p["name"])])
	await _right_click(w, 1)
	m.press("Delete this look")
	await process_frame
	check(m.windows.size() == 1 and main.wardrobe_presets.size() == 2 and "Are you sure" in m.words() and "Sunday Best 2" in m.words() and named("LookPicture") != null, "Delete this look asks first, with its picture and its name")
	m.press("Keep it")
	await process_frame
	check(m.windows.is_empty() and main.wardrobe_presets.size() == 2, "...Keep it: nothing is gone")
	await _right_click(w, 1)
	m.press("Delete this look")
	await process_frame
	await esc()
	check(m.windows.is_empty() and main.wardrobe_presets.size() == 2 and m.at("wardrobe"), "...Esc: nothing is gone either")
	await _right_click(w, 1)
	m.press("Delete this look")
	await process_frame
	m.press("Yes, delete it")
	await process_frame
	check(m.windows.is_empty() and main.wardrobe_presets.size() == 1 and main.wardrobe_presets[0]["outfit"] == one, "Yes: that one, and only that one")
	w._wear(one)
	await _right_click(w)
	m.press("Delete this look")
	await process_frame
	m.press("Yes, delete it")
	await process_frame
	check(main.wardrobe_presets.is_empty() and "backup" in w.said, "...and the last one")
	m.press("More...")
	m.press("Restore...")
	await process_frame
	check("2 looks" in m.words() and "2 not here" in m.words(), "today's backup still has both")
	m.press("Bring back")
	await process_frame
	check(main.wardrobe_presets.map(func(p): return p["name"]) == ["Sunday Best", "Sunday Best 2"] and main.wardrobe_presets[0]["outfit"] == one and "all of them here now" in m.words() and m.button("Bring back").disabled,
			"brought back under the names they had, once (%s)" % [main.wardrobe_presets.map(func(p): return p["name"])])
	await esc()
	await esc()
	await esc()
	check(m.at("main") and m.windows.is_empty(), "three steps back: the main menu")


func _cards(w) -> Array:
	return w._grids["looks"].get_children().filter(func(c): return c is Button and not c.is_queued_for_deletion())


# Far more looks than one sees at once: in the Wardrobe, the lobby's list and at the shrine a bar shows it, and the last one can be got to.
func _many() -> void:
	Unlocks.force_all = true
	main.wardrobe_presets = []
	var slots := {"skin": Characters.options("skin", "angel"), "trail": Characters.options("trail", "angel")}
	var base: Dictionary = Characters.default_outfit("angel")
	for i in 40:
		var o := base.duplicate()
		o["skin"] = slots["skin"][i % slots["skin"].size()][0]
		o["trail"] = slots["trail"][(i / slots["skin"].size()) % slots["trail"].size()][0]
		main.wardrobe_presets.append({"name": "Number %d" % (i + 1), "team": "angel", "outfit": o, "v": LookBackups.V})
	var bad := []
	for e in [[Vector2i(1920, 1080), 1.0], [Vector2i(1920, 1080), 1.15], [Vector2i(3440, 1440), 1.0], [Vector2i(1280, 720), 1.0], [Vector2i(1280, 720), 1.5]]:
		root.size = e[0]
		main.ui_scale = e[1]
		m.open("main")
		m.go("wardrobe")
		await frames()
		var w = pages.shown
		w._set_team("angel")
		m.press(w._names[w.LOOKS_TAB].text)
		await frames(4)
		var at := "%dx%d at %d %%" % [e[0].x, e[0].y, e[1] * 100]
		if _cards(w).size() != 40 or not "40 of 60" in w._looks_say.text:
			bad.append(at + ": %d cards in the Wardrobe" % _cards(w).size())
		bad.append_array(await _bar(w._tabs.get_current_tab_control(), _cards(w)[-1], at + ", Wardrobe"))
		main.menu_pages["lobby"]._pick_outfit("angel")
		await frames(4)
		var cards: Array = m.windows[-1]["node"].find_children("*", "Button", true, false).filter(func(b): return b.get_parent() is GridContainer)
		bad.append_array(await _bar(m.windows[-1]["node"].find_child("Keep_window", true, false), cards[-1], at + ", lobby (%d)" % cards.size()))
		if cards.size() < 40 or m.overflow() != "":
			bad.append("%s, lobby: %d cards, %s" % [at, cards.size(), m.overflow()])
		m._shut_all()
		pages._about_look.call_deferred() if not w.about.is_empty() else w.ask_about(w.presets[0])
		await frames()
		if m.overflow() != "":
			bad.append(at + ", This Look: " + m.overflow())
		m.press("Delete this look")
		await frames()
		if m.overflow() != "" or m.button("Yes, delete it") == null:
			bad.append(at + ", Delete: " + m.overflow())
		m._shut_all()
	check(bad.is_empty(), "40 saved looks: a bar in the Wardrobe and in the lobby, down to the last one %s" % [bad.slice(0, 6)])
	root.size = Vector2i(1920, 1080)
	main.ui_scale = 1.0
	main.role = "angel"
	main._fill_shrine_looks()
	main.set_process(false)   # (_update_shrine closes it outside a round)
	main.shrine_panel.visible = true
	await frames(4)
	var shrine: ScrollContainer = main.shrine_panel.find_child("ShrineLooks", true, false)
	var last: Array = await _bar(shrine, main._shrine_look.get_child(-1), "shrine")
	check(main._shrine_look.get_child_count() > 40 and last.is_empty(), "...and at the shrine %s" % [last])
	main.shrine_panel.visible = false
	main.set_process(true)
	main.wardrobe_presets = []
	Unlocks.force_all = false
	m.open("main")
	await frames()


func _bar(s: ScrollContainer, last: Control, where: String) -> Array:
	var bar := s.get_v_scroll_bar()
	if not bar.is_visible_in_tree() or bar.size.x < 8.0:
		return ["%s: no bar to see (%s)" % [where, bar.size]]
	s.scroll_vertical = int(bar.max_value)
	await frames()
	return [] if s.get_global_rect().grow(2.0).encloses(last.get_global_rect()) else ["%s: the last one at %s, seen is %s" % [where, last.get_global_rect(), s.get_global_rect()]]


func _right_click(w, which := 0) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	_cards(w)[which].gui_input.emit(click)
	await frames()


# From the Inventory: put on what is yours.
func _wearing() -> void:
	var id := ""
	for it in Unlocks.catalogue("demon"):
		if it["kind"] == "crown" and Unlocks.copies(it["id"]) == 0:
			id = it["id"]
			break
	Unlocks.grant([id], false)
	m.go("inventory")
	await frames()
	var page = m.find_children("Inventory", "", true, false).filter(func(c): return c.get_script() == OwnedPage)[0]
	check(m.button("Wear it") == null, "nothing is clicked: nothing to wear yet")
	page._choose(id)
	check(m.press("Wear it") and m.at("wardrobe") and pages.shown.team == "demon" and pages.shown._tabs.current_tab == 0, "a pair of horns: Wear it goes to the Wardrobe's Horns")
	check(Unlocks.item_for("demon", "crown", main.outfits["demon"]["crown"]) == id, "...with them on")
	m.back()
	await frames()
	check(m.at("inventory") and pages.shown == null, "back: the Inventory")
	page = m.find_children("Inventory", "", true, false).filter(func(c): return c.get_script() == OwnedPage and not c.is_queued_for_deletion())[0]
	check(page.chosen == id, "...where the horns are still the ones clicked")
	m.back()


# Ted, Dec 31: "all owned items should be at the top, sorted. The rest below, sorted", and "show items that you don't necessarily have...
# You just couldn't save, or even use that look until acquiring the items".
func _trying_on() -> void:
	m.go("wardrobe")
	await frames()
	var w = pages.shown
	w._set_team("angel")
	var mine: Dictionary = w.outfits["angel"].duplicate()
	var out := []
	var flat := []
	for t in w.TABS.size() - 1:
		w._tabs.current_tab = t
		var slot: String = w.TABS[t][0]
		var later := false
		var last := []
		for c in w._grids[slot].get_children():
			if not c is Button:
				continue
			var yours: bool = Unlocks.look_owned(c.get_meta("look"), "angel") if slot == "sets" else Unlocks.owns("angel", slot, c.get_meta("value"))
			if later and yours:
				out.append(slot)
			if last == [yours] + last.slice(1) and slot in ["skin", "trail", "crown", "sets"] and int(c.get_meta("tier")) > last[1]:
				flat.append(slot)
			later = later or not yours
			last = [yours, int(c.get_meta("tier"))]
	check(out.is_empty() and flat.is_empty(), "on every tab what is yours comes first, each part sorted by how rare it is %s %s" % [out, flat])
	# a halo and a head that aren't yours
	var halo := _locked_card(w, 0)
	var ring := str(halo.get_meta("value"))
	halo.pressed.emit()
	await frames()
	check(w.trying.get("crown") == ring and w.figure._shown.contains(ring), "a locked halo clicked: the figure has it on")
	check(w.outfits["angel"] == mine and main.outfits["angel"] == mine, "...and you don't")
	check(w._save.text == "Take it off again" and "Halo" in w._called.text and w._aura_text.text != "", "...which it says: \"%s\", \"%s\"" % [w._called.text, w._aura_text.text])
	check(w._grids["crown"].get_children().any(func(c): return c is Button and c.button_pressed and c.get_meta("value") == w.trying["crown"]), "...with the horns on its card")
	var head := _locked_card(w, 1)
	var face := str(head.get_meta("value"))
	head.pressed.emit()
	await frames()
	check(w.trying.get("head") == face and w.trying["crown"] == ring, "a locked head next: on with the halo")
	var own: String = Characters.options("skin", "angel").map(func(s): return str(s[0])).filter(func(s): return Unlocks.owns("angel", "skin", s) and s != str(w.trying["skin"])).front()
	w._pick("skin", own)
	check(w.trying["skin"] == own and w.trying["head"] == face and w.outfits["angel"] == mine and main.outfits["angel"] == mine, "a color of yours: added to it, your own outfit as it was")
	var looks: int = w.presets.size()
	check(m.press("Take it off again") and w.trying.is_empty() and w.figure._shown.contains(var_to_str(mine)) and w.presets.size() == looks and w._save.text != "Take it off again", "\"Take it off again\": your own outfit, nothing saved")
	# won after all
	_locked_card(w, 0).pressed.emit()
	await frames()
	var crown: String = w.trying["crown"]
	Unlocks.grant([Unlocks.item_for("angel", "crown", crown)], false)
	w._pick("crown", crown)
	check(w.trying.is_empty() and main.outfits["angel"]["crown"] == crown, "once it is all yours, a click puts it on for good")
	# a whole set, then away
	w._tabs.current_tab = w.SETS_TAB
	var set_card := _locked_card(w, w.SETS_TAB)
	set_card.pressed.emit()
	await frames()
	check(w.trying == set_card.get_meta("look") and "the whole outfit" in w._called.text and set_card.button_pressed, "a locked set: the whole outfit tried on (%s)" % w._called.text)
	w._set_team("demon")
	check(w.trying.is_empty(), "the other team: nothing tried on")
	w._set_team("angel")
	_locked_card(w, w.SETS_TAB).pressed.emit()
	await frames()
	var now: Dictionary = main.outfits["angel"].duplicate()
	m.open("main")
	await frames()
	check(main.outfits["angel"] == now and main.player.outfits["angel"] == now and pages._figure._shown.contains(var_to_str(now)), "the Wardrobe shut while trying one on: you wear what you did, the figure too")


func _locked_card(w, t: int) -> Button:
	w._tabs.current_tab = t
	return w._grids[w.TABS[t][0]].get_children().filter(func(c): return c is Button and c.find_child("Locked", false, false) != null).front()


# A lobby or a round over it, however it comes: shut, what was picked is worn, and nothing left behind.
func _shut_from_outside() -> void:
	var o := main.outfits.duplicate(true) as Dictionary
	for how in ["lobby", "close", "main"]:
		m.open("main")
		m.go("wardrobe")
		await frames()
		var w = pages.shown
		var figure = w.figure
		var was = main.outfits["angel"]["skin"]
		var other: String = Characters.options("skin", "angel").map(func(s): return str(s[0])).filter(func(s): return s != str(was) and not Unlocks.card_locked("angel", "skin", s, main.outfits["angel"])).front()
		w._set_team("angel")
		w._pick("skin", other)
		m.press("More...")
		if how == "close":
			m.close()
		else:
			m.open(how)
		await frames()
		check(pages.shown == null and not is_instance_valid(w) and is_instance_valid(figure) and figure.get_parent() == pages._rest and m.windows.is_empty(),
				"%s over the Wardrobe: it is gone, its windows too, and the figure is kept" % how)
		check(main.outfits["angel"]["skin"] == other and main.player.outfits["angel"]["skin"] == other and main._outfits_at_open.is_empty(), "...in the skin just picked")
		check(not figure.is_visible_in_tree(), "...and nothing of it is drawn")
	main.set_outfits(o)
	m.open("lobby")
	check(m.button("Wardrobe") == null and m.button("Inventory") == null, "no way to either from the lobby")
	m.open("esc")
	check(m.button("Wardrobe") == null and m.button("Inventory") == null, "...nor in a round")
	m.go("me")
	await frames()
	check(m.button("Your inventory") == null and m.button("Redeem a code") != null, "...not from the quests there either")
	m.close()
	Progress.data()["vouchers"] = 1
	pages.voucher()
	await frames()
	check(m.base == "esc" and named("Keep") != null, "the voucher's button after a round: over the game")
	await esc()
	await esc()
	check(m.base == "", "Esc twice: the game")
	Progress.data()["vouchers"] = 0
	m.open("main")


# Looks and choices saved before Dec 28.
func _old_files() -> void:
	var file := ConfigFile.new()
	var angel := Characters.default_outfit("angel")
	var demon := Characters.default_outfit("demon")
	file.set_value("wardrobe", "outfits", {"angel": angel, "demon": demon})
	file.set_value("wardrobe", "presets", [{"name": "Look 1", "team": "demon", "outfit": demon}, {"name": "Look 7", "team": "angel", "outfit": angel, "v": 1}])
	file.set_value("wardrobe", "shuffle", {"angel": true, "demon": false})
	file.set_value("inventory", "keep", 3)
	main.SafeFile.forget(main.SETTINGS_PATH)
	main.SafeFile.save_config(file, main.SETTINGS_PATH)
	main._settings = ConfigFile.new()
	main._load_settings()
	check(main.wardrobe_presets.map(func(p): return p["name"]) == ["Look 1", "Look 7"] and main.shuffle_looks == {"angel": true, "demon": false} and OwnedPage.keep == 3,
			"an older settings file: its looks by their names, the random look and what the Inventory keeps")
	m.go("wardrobe")
	await frames()
	var w = pages.shown
	w._set_team("demon")
	m.press(w._names[w.LOOKS_TAB].text)
	await process_frame
	check(_cards(w).size() == 1 and not "Look 1" in m.words(), "...and the Wardrobe shows them, by their pictures alone")
	m.press("More...")
	check(not named("Random").button_pressed, "the demon's random look is off, as saved")
	m.shut()
	w._set_team("angel")
	m.press("More...")
	check(named("Random").button_pressed, "...the angel's on")
	m.shut()
	m.back()
	OwnedPage.keep = 1
	main.shuffle_looks = {"angel": false, "demon": false}
	main.SafeFile.forget(main.SETTINGS_PATH)


# Nothing past the edge, cut short, or on top of something else.
func _sizes() -> void:
	Unlocks.force_all = true
	Progress.data()["vouchers"] = 2
	main.wardrobe_presets = []
	for team in ["angel", "demon"]:
		for s in Characters.matching_sets(team).slice(0, 7):
			main.wardrobe_presets.append({"name": s[0], "team": team, "outfit": s[1], "v": 1})
	for e in [[Vector2i(1920, 1080), 1.0], [Vector2i(3440, 1440), 1.0], [Vector2i(1280, 720), 1.0], [Vector2i(1920, 1080), 1.5], [Vector2i(1280, 720), 1.5]]:
		root.size = e[0]
		main.ui_scale = e[1]
		m.open("main")
		var bad := []
		m.go("wardrobe")
		await frames()
		var w = pages.shown
		for team in ["angel", "demon"]:
			w._set_team(team)
			for t in 8:
				m.press(w._names[t].text)
				await frames(2)
				if m.overflow() != "":
					bad.append("%s, %s: %s" % [team, w._names[t].text, m.overflow()])
				var grid: Control = w._grids[w.TABS[t][0]]
				if grid.size.x > w._tabs.size.x + 1.0:
					bad.append("%s, %s: cards %d wide in %d" % [team, w._names[t].text, grid.size.x, w._tabs.size.x])
		for step in [["More...", 0], ["Restore...", 1], ["Redeem it", 1]]:
			while m.windows.size() > step[1]:
				m.shut()
			m.press(step[0])
			await frames(2)
			if m.overflow() != "":
				bad.append("%s: %s" % [step[0], m.overflow()])
		m._shut_all()
		w._pick("skin", "gold")
		m.press("Save this look")
		await frames(2)
		if m.overflow() != "":
			bad.append("saving: " + m.overflow())
		m._shut_all()
		m.back()
		m.go("inventory")
		await frames()
		var page = m.find_children("Inventory", "", true, false).filter(func(c): return c.get_script() == OwnedPage and not c.is_queued_for_deletion())[0]
		for turn in 3:
			if turn == 1:
				page._choose(OwnedPage.listed()[0]["item"]["id"])
			elif turn == 2:
				named("Spares").button_pressed = true
				named("Spares").pressed.emit()
			await frames(2)
			if m.overflow() != "":
				bad.append("Inventory %d: %s" % [turn, m.overflow()])
		if page._across < page._columns() * (page._card.x + page._gap.x) - page._gap.x - 1.0:
			bad.append("Inventory: %d cards don't fit in %d" % [page._columns(), page._across])
		pages._kept.clear()
		pages.voucher()
		await frames(2)
		if m.overflow() != "":
			bad.append("voucher: " + m.overflow())
		var three: Array = m.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("label") and b.is_visible_in_tree())
		three[0].pressed.emit()
		m.press(named("Keep").text)
		await frames(2)
		if m.overflow() != "" or not "yours" in m.words() and not "That makes" in m.words():
			bad.append("won: " + m.overflow())
		m._shut_all()
		Progress.data()["vouchers"] = 2
		m.go("me")
		await frames()
		if m.overflow() != "":
			bad.append("quests: " + m.overflow())
		check(bad.is_empty(), "%dx%d, text %d %%: everything fits %s" % [e[0].x, e[0].y, e[1] * 100, bad.slice(0, 6)])
	root.size = Vector2i(1920, 1080)
	main.ui_scale = 1.0
	m.open("main")


# Not slower than it was: one tab's cards at a time, the figure's body kept from one visit to the next.
func _opening() -> void:
	var odd := []
	for role in ["angel", "demon"]:
		for s in Characters.matching_sets(role):
			if Unlocks.clean_set(s[1], role) != Characters.clean_outfit(s[1], role):
				odd.append(s[0])
	check(odd.is_empty(), "a set needs no looking up: the same outfit either way %s" % [odd])
	var took := []
	var kept := true
	var model = null
	for i in 4:
		var t := Time.get_ticks_usec()
		m.go("wardrobe")
		took.append((Time.get_ticks_usec() - t) / 1000)
		var w = pages.shown
		var filled: int = w._grids.values().filter(func(g): return g.get_child_count() > 0).size()
		kept = kept and filled == 1 and (model == null or w.figure.model == model)
		await frames(4)
		model = w.figure.model
		m.back()
		await frames(2)
	print("      the Wardrobe opened on tab %d in %s ms" % [pages._tab, took])
	# (a saved look is worked out once, not for every set's card: and again as soon as you own something else)
	var stale := []
	for all in [true, false, true]:
		Unlocks.force_all = all
		for p in main.wardrobe_presets:
			for i in 2:
				if pages.Wardrobe._saved(p, p["team"]) != Unlocks.saved_look(p, p["team"]):
					stale.append("%s, everything yours: %s" % [p["name"], all])
	Unlocks.force_all = null
	check(main.wardrobe_presets.size() > 0 and stale.is_empty(), "%d saved looks: always as they are worn now %s" % [main.wardrobe_presets.size(), stale])
	pages._tab = pages.Wardrobe.SETS_TAB   # (where it opens the first time)
	for i in 2:
		var t := Time.get_ticks_usec()
		m.go("wardrobe")
		print("      ...on its first tab in %d ms" % ((Time.get_ticks_usec() - t) / 1000))
		await frames(4)
		m.back()
		await frames(2)
	check(kept, "opening it fills the open tab only, and the figure's body is the same one each time")
