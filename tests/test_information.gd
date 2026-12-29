# Information (Dec 28; menu_info.gd): its four doors, the News, and the way from page to page of all of them.
#   godot --headless -s res://tests/test_information.gd
# Every door and button leads somewhere; Esc goes back one step at a time, from the main menu, from a lobby and from a round; no
# button is cut short or lies over another at any size of screen or of text; every release in the News has its picture.
extends SceneTree

const Clips = preload("res://scripts/tutorial_clips.gd")
const News = preload("res://scripts/news.gd")
const RealmData = preload("res://scripts/realm_data.gd")
const SIZES := [[1920, 1080, 1.0], [3440, 1440, 1.0], [1280, 720, 1.0], [1920, 1080, 1.5], [1280, 720, 1.5]]

var main
var m
var failures := 0


func _initialize() -> void:
	seed(20261228)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await process_frame


func press(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		root.push_input(e)
	await frames(2)


func _run() -> void:
	while not main.booted:
		await process_frame
	m = main.menus
	_news()
	await _doors()
	await _lessons()
	await _windows()
	await _sizes()
	await _round()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


func _news() -> void:
	var bad := []
	for r in News.RELEASES:
		for k in ["version", "date", "title", "says", "map"]:
			if str(r.get(k, "")).strip_edges() == "":
				bad.append("%s: no %s" % [r.get("version", "?"), k])
		var im := Image.new()
		var file := "res://assets/realms/cards/%s_1.webp" % r["map"]
		if not (RealmData.CARDS.has(r["map"]) or RealmData.HARBOR_CARDS.has(r["map"])) or not FileAccess.file_exists(file) or im.load_webp_from_buffer(FileAccess.get_file_as_bytes(file)) != OK or im.get_width() < 800:
			bad.append("%s: no picture of \"%s\"" % [r["version"], r["map"]])
		if not r["look"] in ["hv", "hl"]:
			bad.append("%s: look %s" % [r["version"], r["look"]])
		if (r["says"] + r["also"]).length() > 260:
			bad.append("%s: more than two sentences' worth" % r["version"])
	check(News.RELEASES.size() >= 2 and bad.is_empty(), "every release has its number, date, words and a picture the game has (wrong: %s)" % [bad])
	var numbers := News.RELEASES.map(func(r): return Array(r["version"].split(".")).map(func(n): return int(n)))
	var sorted := numbers.duplicate()
	sorted.sort_custom(func(a, b): return a > b)
	check(numbers == sorted and numbers.all(func(n): return n.size() == 3 and numbers.count(n) == 1), "the newest first, each once")


func _doors() -> void:
	m.open("main")
	check(m.press("Information") and m.at("info"), "the main menu leads to Information")
	for d in [["Tutorials", "tutorials"], ["Lore", "lore"], ["News", "news"]]:
		check(m.press(d[0]) and m.at(d[1]), "a door to %s" % d[0])
		await press(KEY_ESCAPE)
		check(m.at("info"), "...and Esc goes back to the doors")
	check(m.press("Map") and main.tutorial != null, "the Map's door opens the map")
	main.close_tutorial()
	await frames(2)
	check(m.at("info") and m.visible, "...and the doors are there again after it")
	m.press("News")
	var words: String = m.words()
	check(News.RELEASES.all(func(r): return words.contains(r["version"]) and words.contains(r["date"]) and words.contains(r["title"]) and words.contains(r["says"]) and (r["also"] == "" or words.contains(r["also"]))), "the News page says all of it")
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	check(m.at("main"), "Esc from the doors: the main menu")


func _lessons() -> void:
	m.go("info")
	m.press("Tutorials")
	var page = main.menu_pages["info"]
	var missing := []
	for id in page.lessons():
		if Clips.is_rest(id):
			continue
		var b: Button = m._page.find_child("Lesson_" + id, true, false)
		if b == null:
			missing.append(id)
			continue
		b.pressed.emit()
		if not (m.at("lesson") and m.stack[-1][1] == id and page.card != null and page.card.id == id):
			missing.append(id + " (leads nowhere)")
		m.back()
		if not m.at("tutorials"):
			missing.append(id + " (no way back)")
	check(missing.is_empty(), "every lesson has its button on the page, and Esc comes back to it (wrong: %s)" % [missing])
	# From lesson to lesson, both ways, and out at once.
	m._page.find_child("Lesson_leap", true, false).pressed.emit()
	var next: String = page.beside("leap", 1)
	check(m.press("Next: " + Clips.label(next)) and page.card.id == next, "Next: the one after it")
	await press(KEY_LEFT)
	check(page.card.id == "leap", "the left arrow key: the one before")
	await press(KEY_ESCAPE)
	check(m.at("tutorials"), "Esc: all of them, however many one has looked at")
	page.go_lesson(page.lessons()[-1])
	check(page.beside(page.lessons()[-1], 1) == "" and m.press("All the tutorials") and m.at("tutorials"), "after the last one, back to all of them")
	# Try it.
	page.go_lesson("leap")
	check(m.button("Try it in practice") != null, "a lesson from the main menu can be tried")
	page.go_lesson("rest_angel")
	check(m.button("Try it in practice") == null, "...but there is nothing to try in the last one")
	main.rules_custom["skills_off"] = {"leap": true}
	main.rules_use_custom = true
	page.go_lesson("leap")
	check(m.button("Try it in practice") == null, "...nor a skill our own rules have off")
	main.rules_custom["skills_off"] = {}
	main.rules_use_custom = false
	m.open("main")


# Out of a window and back into it.
func _windows() -> void:
	m.open("lobby", [["main", null]])
	main.menu_pages["lobby"]._pick_skills("angel")
	var title: String = m.windows[-1]["title"]
	main.open_tutorial("leap")
	await frames(1)
	check(m.at("lesson") and m.windows.is_empty() and m.button("Try it in practice") == null, "a \"?\" in the lobby's window of skills opens the lesson, with no practice to leave the room for")
	await press(KEY_RIGHT)
	await press(KEY_ESCAPE)
	check(m.at("lobby") and m.windows.size() == 1 and m.windows[0]["title"] == title, "Esc: back in the lobby, with that window open")
	await press(KEY_ESCAPE)
	check(m.at("lobby") and m.windows.is_empty(), "Esc again closes the window, not the lobby")
	m.open("main")


func _sizes() -> void:
	var was: Vector2i = root.size
	for s in SIZES:
		root.size = Vector2i(s[0], s[1])
		main.set_ui_scale(s[2])
		await frames(2)
		var bad := []
		for at in [["info"], ["tutorials"], ["lesson", "round_angel"], ["lesson", "round_demon"], ["lesson", "leap"], ["lesson", "possess"], ["lesson", "sense"], ["lesson", "rest_demon"], ["lore"], ["news"]]:
			m.open("main", [], [["info", null], [at[0], at[1] if at.size() > 1 else null]] if at[0] != "info" else [["info", null]])
			await frames(3)
			var says: String = m.overflow()
			if says != "":
				bad.append("%s: %s" % [at, says])
		check(bad.is_empty(), "%dx%d with text at %d %%: every page fits (%s)" % [s[0], s[1], roundi(s[2] * 100), bad])
	root.size = was
	main.set_ui_scale(1.0)
	await frames(2)
	m.open("main")


func _round() -> void:
	main.start_practice()
	await frames(3)
	m.open("esc")
	main.open_tutorial()
	check(m.at("tutorials") and m.base == "esc", "Esc in a round, and the lessons from there")
	m._page.find_child("Lesson_dash", true, false).pressed.emit()
	check(m.at("lesson") and m.button("Try it in practice") == null, "a lesson in a round: nothing to try, one is playing")
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	check(m.shows("esc") and m.stack.size() == 1, "Esc, Esc: at the round's menu again")
	main._show_menu("")
	await frames(2)
	main.loadout["angel"] = ["dash", "leap"]
	main._apply_loadout()
	var page = main.menu_pages["info"]
	m.go("info")
	m.press("Tutorials")
	page.go_lesson("cherub")
	m.press("Try it in practice")
	for i in 600:
		if main.mode == "practice":
			break
		await process_frame
	await frames(3)
	check(main.mode == "practice" and main.role == "angel" and m.base == "", "\"Try it in practice\" starts a round on the skill's side")
	check(main.player.loadout["angel"] == ["cherub", "dash"] and main.loadout["angel"] == ["dash", "leap"], "...with the skill on the first key, our own picks as they were")
	main._show_menu("")
	await frames(2)
	main.start_practice()
	await frames(2)
	check(main.player.loadout["angel"] == ["dash", "leap"], "the next round has our own two again")
