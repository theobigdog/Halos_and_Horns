# The House Rules pages (scripts/menu_rules.gd, menu_shelf.gd): every rule can be reached under its own name, every control changes its own
# rule and nothing else, a page or everything goes back to standard, sets are saved by name; and it all fits on the screen.
#   godot --headless --fixed-fps 60 -s res://tests/test_menu_rules.gd
# (What a set holds and how it gets into the settings file: test_host_sets.gd. What guests are told: test_room_door.gd.)
extends SceneTree

const GameRules = preload("res://scripts/game_rules.gd")
static var ALL_ON := "All %d allowed" % GameRules.SKILL_IDS.size()
const HostSets = preload("res://scripts/host_sets.gd")
const NetGame = preload("res://scripts/net_game.gd")
const PowerUps = preload("res://scripts/powerups.gd")
const Skills = preload("res://scripts/skills.gd")

class Net extends "res://scripts/net_game.gd":   # a room nobody can come to
	func _ready() -> void:
		set_process(false)
		set_physics_process(false)
	func room_on() -> String: return "relay"
	func leave() -> void: pass

var main
var menus
var pages       # menu_rules.gd
var sets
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
	pages = main.menu_pages["rules"]
	sets = main.host_sets
	main._settings = ConfigFile.new()   # (nothing saved, whatever was there from the last run)
	sets.load_from(main._settings)
	_steps()
	await _first_page()
	await _all_there()
	await _own_rule_only()
	await _in_place()
	await _held()
	await _to_standard()
	await _saved_sets()
	await _ways()
	await _fits()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)


# From the main menu, the way a player goes.
func go_there() -> void:
	main._show_menu("", [["main", null]])
	for b in ["Play a Game", "Create a Game", "Custom Server", "Change the rules"]:
		if not menus.press(b):
			check(false, "no button \"%s\"" % b)
	await frames()


func control(what: String) -> Control:
	pages.finish()   # (a long page is made over a few frames)
	return menus._page.find_child("Set_" + what, true, false)


func changes() -> Dictionary:
	return HostSets.changes(main.house_now())


# What has to be clicked to set this, on the page that is up: [the button, what it becomes].
func click(what: String) -> Array:
	var c := control(what)
	if what in GameRules.SKILL_IDS or what in GameRules.POWERUP_KINDS:
		return [c, false]
	if GameRules.RULES.has(what) and GameRules.is_check(what):
		return [c.get_node("Switch"), not GameRules.RULES[what][6]]
	var r: Array = pages.reach(what)
	var up: bool = float(r[3]) < float(r[1])
	return [c.get_node("More" if up else "Less"), pages.kept(what, pages.step(float(r[3]), 1 if up else -1, r[0], r[1], r[2], float(r[3])))]


func press(b: BaseButton) -> void:
	if b.toggle_mode:
		b.button_pressed = not b.button_pressed
	else:
		b.pressed.emit()


# ---------------------------------------------------------------- one step

func _steps() -> void:
	pages._usual = HostSets.standard()
	var bad := []
	var whats: Array = GameRules.RULES.keys().filter(func(k): return not GameRules.is_check(k)) + ["hide", "hunt", "idle"]
	for what in whats:
		var r: Array = pages.reach(what)
		for dir in [1, -1]:
			var v := float(r[0 if dir > 0 else 1])
			var n := 0
			var met := is_equal_approx(v, float(r[3]))
			while not is_equal_approx(v, float(r[1 if dir > 0 else 0])) and n < 500:
				var to: float = pages.step(v, dir, r[0], r[1], r[2], float(r[3]))
				if (to - v) * dir <= 0.0 or absf(to - v) > float(r[2]) + 0.001:
					bad.append("%s %s -> %s" % [what, v, to])
				v = to
				met = met or is_equal_approx(v, float(r[3]))
				n += 1
			if n >= 500 or not met:
				bad.append("%s: %s" % [what, "never at the end" if n >= 500 else "past its standard"])
	check(bad.is_empty(), "%d numbers: step by step from end to end and back, over the standard (%s)" % [whats.size(), bad.slice(0, 5)])
	var f := func(v: float, dir: int) -> float: return pages.step(v, dir, 0.25, 3.0, 0.25, 0.8)
	check(f.call(0.75, 1) == 0.8 and f.call(0.8, 1) == 1.0 and f.call(1.0, -1) == 0.8 and f.call(0.8, -1) == 0.75 and f.call(1.0, 1) == 1.25 and f.call(3.0, 1) == 3.0 and f.call(0.25, -1) == 0.25,
			"a standard between two steps is a stop as well")
	check(f.call(0.9, 1) == 1.0 and f.call(0.9, -1) == 0.8 and f.call(1.1, -1) == 1.0, "a number between two steps goes to the next one")


# ---------------------------------------------------------------- the pages

func _first_page() -> void:
	await go_there()
	check(menus.at("rules") and pages.page == "main", "Custom Server > Change the rules: the page with the main ones")
	var words: String = menus.words()
	check(["Exorcising time", "Hiding time", "Angels at the start", "Angel damage", "Angel speed", "Demon speed", "Power-ups", "Skills"].all(func(w): return w in words)
			and menus._page.find_children("Set_*", "", true, false).size() == 8, "its eight lines")
	check("3:00" in words and "0:30" in words and "50%" in words and "1 v 1, 1 v 2, 2 v 2, 2 v 3, 3 v 3" in words.replace("\u00a0", " ") and "100%" in words and "6 m/s" in words and ALL_ON in words and "Everything is standard." in words and "Nothing changed" in words, "all of it as it comes")
	check(menus._page.find_children("Usual", "", true, false).all(func(b): return not b.visible), "...so nothing says what the standard would be")
	check(pages.PAGES.all(func(p): return menus.button(p[1]) != null), "a button for every page: %s" % [pages.PAGES.map(func(p): return p[1])])
	check(menus.press(ALL_ON) and pages.page == "skills", "Skills leads to the skills")
	menus.back()
	check(menus.at("custom"), "Esc: back to the new room, whatever page was up")
	menus.press("Change the rules")
	check(pages.page == "main", "...and the next time it begins with the main ones")


func _all_there() -> void:
	var seen := []
	var names := []
	for p in pages.PAGES:
		menus.press(p[1])
		pages.finish()
		await frames(1)
		var words: String = menus.words()
		for c in menus._page.find_children("Set_*", "", true, false):
			seen.append(str(c.name).trim_prefix("Set_"))
		for k in pages.on_page(p[0]):
			if control(k) == null and not k in ["auto_next", "auto_secs"] and not (p[0] == "main" and k in GameRules.SKILL_IDS):
				names.append("%s has no control on %s" % [k, p[0]])
			if p[0] != "main" and GameRules.RULES.has(k) and not (GameRules.RULES[k][2] in words and (GameRules.RULES[k][8] in words.replace("\u00a0", " ") or k == "angel_share") and (k in pages.ROOM or GameRules.RULES[k][1] in words)):
				names.append("%s isn't under its own name" % k)
	var all: Array = GameRules.RULES.keys() + GameRules.POWERUP_KINDS + GameRules.SKILL_IDS + ["hide", "hunt", "idle", "next"]
	check(all.all(func(k): return k in seen), "all %d things a host can set have their control (missing: %s)" % [all.size(), all.filter(func(k): return not k in seen)])
	check(names.is_empty(), "every rule stands on its page, under its own name, with what it does (%s)" % [names.slice(0, 5)])
	check(GameRules.TABS.all(func(t): return pages.PAGES.any(func(p): return p[0] == t[0])), "no page is missing")
	var on: Array = pages.PAGES.slice(1).map(func(p): return pages.on_page(p[0]))
	var twice := []
	for k in all.slice(0, -4):
		if on.filter(func(o): return k in o).size() != 1:
			twice.append(k)
	check(twice.is_empty(), "and each on one page only, but for the main ones (%s)" % [twice])


# Every control on every page: a click changes its own rule and nothing else, says so, and a click on the standard puts it back.
func _own_rule_only() -> void:
	for p in pages.PAGES:
		menus.press(p[1])
		pages.finish()
		await frames(1)
		var bad := []
		var n := 0
		for c in menus._page.find_children("Set_*", "", true, false):
			var what := str(c.name).trim_prefix("Set_")
			if what == "skills":   # (the main page's way to them)
				continue
			n += 1
			var to: Array = click(what)
			press(to[0])
			var its := {}
			if what == "next":
				its = {"auto_secs": to[1]}
			elif what in GameRules.SKILL_IDS:
				its = {"rules": {"skills_off": {what: true}}}
			elif what in GameRules.POWERUP_KINDS:
				its = {"rules": {"powerups": {what: false}}}
			else:
				its = {"rules": {what: to[1]}} if GameRules.RULES.has(what) else {what: to[1]}
			if str(changes()) != str(HostSets.changes(HostSets.whole(its))) or HostSets.count(changes()) != 1:
				bad.append("%s: %s, not %s" % [what, changes(), its])
			var says: Label = menus._page.find_child("Changed", true, false)
			if not says.text.begins_with("1 thing not"):
				bad.append("%s: \"%s\"" % [what, says.text])
			if menus._page.find_child("Page_" + p[0], true, false).get_node("Count").text != "1":
				bad.append("%s isn't counted at the left" % what)
			var usual: Button = c.find_child("Usual", true, false)
			if usual != null:
				var v = c.find_child("Value", true, false)
				if not usual.visible or not usual.text.begins_with("standard ") or v != null and (v.text != pages.show(what, to[1]) or v.get_theme_color("font_color") != pages.ORANGE):
					bad.append("%s doesn't show it: %s" % [what, usual.text])
				press(usual)
				if usual.visible:
					bad.append("%s still says it" % what)
			else:
				press(to[0])
			if not changes().is_empty():
				bad.append("%s isn't put back: %s" % [what, changes()])
				sets.to_standard()
			await frames(1)
		check(bad.is_empty(), "%s: %d controls, each sets its own rule and no other (%s)" % [p[1], n, bad.slice(0, 4)])
	# the ends
	var ends := []
	for p in pages.PAGES.slice(1):
		menus.press(p[1])
		await frames(1)
		for k in pages.on_page(p[0]) + (["next"] if p[0] == "room" else []):
			var c := control(k)
			if c == null or not c.has_node("Less"):
				continue
			var r: Array = pages.reach(k)
			for end in [0, 1]:
				pages.put(k, pages.kept(k, r[end]))
				if c.get_node("Less").disabled != (end == 0 and k != "next") or c.get_node("More").disabled != (end == 1):
					ends.append(k)
			pages.put(k, pages.kept(k, r[3]))
	check(ends.is_empty(), "at its ends a number goes no further (%s)" % [ends])
	sets.to_standard()
	# the next round
	menus.press("Teams & rounds")
	var next := control("next")
	for i in 4:
		press(next.get_node("Less"))
	check(sets.value("auto_secs") == 10.0 and sets.value("auto_next"), "the next round: down to 10 s")
	press(next.get_node("Less"))
	check(not sets.value("auto_next") and next.find_child("Value", true, false).text == "Off" and next.get_node("Less").disabled, "...one more is Off")
	press(next.get_node("More"))
	check(sets.value("auto_next") and sets.value("auto_secs") == 10.0, "...and on again")
	press(next.find_child("Usual", true, false))
	check(changes().is_empty(), "...and as it was")


# The rows stay where they are while something changes.
func _in_place() -> void:
	var t := Time.get_ticks_usec()
	menus.press("Angel skills")
	t = Time.get_ticks_usec() - t
	var first: int = pages._into.get_child_count()
	await frames(20)
	var scroll: ScrollContainer = menus._page.find_child("Keep_rules_skills", true, false)
	check(first >= pages.FIRST and first < pages._into.get_child_count() and pages._later.is_empty() and control("cherub_time") != null, "a long page: %d lines at once (%d ms), all %d a moment later" % [first, t / 1000, pages._into.get_child_count()])
	scroll.scroll_vertical = 700
	await frames()
	var page = menus._page
	var c := control("cherub_time")
	var at := c.global_position
	press(c.get_node("More"))
	await frames(3)
	check(menus._page == page and is_instance_valid(c), "a number changed: the page isn't made anew")
	check(c.global_position.is_equal_approx(at) and scroll.scroll_vertical == 700, "...and nothing moves (%s, was %s; %d down)" % [c.global_position, at, scroll.scroll_vertical])
	menus.redraw()
	await frames(3)
	check(menus._page.find_child("Keep_rules_skills", true, false).scroll_vertical == 700, "...nor does it when the page is made again")
	page = menus._page
	check(control("dash").get_child(0).modulate == Color.WHITE, "a skill that is on is bright")
	press(control("dash"))
	await frames()
	check(menus._page == page and control("dash").get_child(0).modulate != Color.WHITE and "Switched off: Flying Dash" in menus.words() and "switched off" in menus.words() and not main.skill_on("dash"),
			"one that is off is dark, and its name is written there")
	menus.press("The main ones")
	check(menus.button("%d of %d allowed" % [GameRules.SKILL_IDS.size() - 1, GameRules.SKILL_IDS.size()]) != null, "...and the first page counts them")
	menus.press("Angel skills")
	await frames(3)
	check(menus._page.find_child("Keep_rules_skills", true, false).scroll_vertical == 0, "another page begins at its top")
	sets.to_standard()


func _held() -> void:
	menus.press("The main ones")
	await frames()
	main._save_settings()
	var b: Button = control("hunt").get_node("More")
	var was: String = main._settings.get_value("host", "live", "")
	b.button_down.emit()
	await create_timer(1.2).timeout
	var now: float = sets.value("hunt")
	check(now > 180.0 + 4 * 30.0, "held down, the number goes on by itself (%s)" % now)
	check(main._settings.get_value("host", "live", "") == was, "...without a save for every step")
	b.pressed.emit()
	b.button_up.emit()
	await create_timer(0.3).timeout
	check(sets.value("hunt") == now and main._settings.get_value("host", "live", "") != was, "...let go: it stays there, and is saved")
	b.button_down.emit()
	b.pressed.emit()
	b.button_up.emit()
	check(sets.value("hunt") == now + 30.0, "a short click is one step")
	pages.put("hunt", 1770.0)
	b.button_down.emit()
	await create_timer(1.0).timeout
	check(sets.value("hunt") == 1800.0 and pages._held == null and b.disabled, "held to the end: it stops there")
	sets.to_standard()


func _to_standard() -> void:
	for what in [["gravity", 0.6], ["damage", 2.0], ["angel_speed", 1.2], ["throw_drop", 0.0], ["fear", false], ["heal", false], ["hunt", 60.0], ["auto_next", false], ["angel_share", 0.4]]:
		sets.change(what[0], what[1])
	menus.press("Angels")
	check(menus.press("This page to standard") and sets.value("throw_drop") == 1.0 and sets.changed() == 6, "this page to standard: its three, and no other")
	check(menus.press("This page to standard") and sets.changed() == 6 and "already" in menus.said, "...once more: it is standard already")
	check(menus.press("Undo") and sets.changed() == 9 and sets.value("damage") == 2.0, "...taken back")
	menus.press("The main ones")
	check(menus.press("This page to standard") and sets.changed() == 4 and sets.value("fear") and sets.value("angel_share") == 0.5 and sets.value("hunt") == 180.0 and not sets.value("auto_next"), "the main ones: what stands there, the skills with it")
	menus.press("Teams & rounds")
	check(menus.press("This page to standard") and sets.changed() == 3 and sets.value("auto_next"), "Teams & rounds")
	menus.press("Power-ups")
	check(menus.press("This page to standard") and sets.value("heal") and sets.changed() == 2, "Power-ups, the switches with it")
	check(menus.press("All to standard") and changes().is_empty() and "Everything is standard." in menus.words(), "all to standard")
	check(menus.press("Undo") and sets.changed() == 2 and sets.value("gravity") == 0.6, "...taken back")
	press(control("surge_strength").get_node("More"))
	check(menus.button("Undo") == null or not menus.button("Undo").visible, "something else changed since: no Undo any more")
	sets.to_standard()


# ---------------------------------------------------------------- saved sets

func write(name: String) -> void:
	var f: LineEdit = menus.windows[-1]["node"].find_child("SavedName", true, false)
	f.text = name
	f.text_changed.emit(name)


func sign_text() -> String:
	return menus._page.find_child("Saved", true, false).text


func _saved_sets() -> void:
	var s = sets.rules
	menus.press("The main ones")
	check(not menus.button("Save").visible and menus.button("Rename") == null and menus.button("Delete") == null, "Standard has no Save, no Rename and no Delete")
	press(control("demon_speed").get_node("More"))
	check(sign_text() == "Changed, not saved", "changed: a sign says it isn't saved")
	check(menus.press("Save these as...") and menus.windows.size() == 1, "Save these as... asks for a name")
	write("")
	menus.press("Save")
	check(menus.windows.size() == 1 and s.names().size() == 1 and menus.said != "", "none: \"%s\"" % menus.said)
	write("standard")
	menus.press("Save")
	check(menus.windows.size() == 1 and s.names().size() == 1, "Standard: \"%s\"" % menus.said)
	write("Party night")
	menus.press("Save")
	await frames()
	check(menus.windows.is_empty() and s.chosen == "Party night" and sign_text() == "All saved" and menus.button("Party night").chosen, "saved by its name: in the list, with horns")
	press(control("demon_speed").get_node("More"))
	check(sign_text() == "Changed, not saved" and s.holds("Party night")["rules"]["demon_speed"] == GameRules.exactly(6.75 / 6.5), "changed again: not saved, the saved one stays")
	check(menus.press("Save") and sign_text() == "All saved" and s.holds("Party night")["rules"]["demon_speed"] == GameRules.exactly(7.0 / 6.5), "Save: under the name it has")
	check(menus.press("Standard") and menus.windows.is_empty() and changes().is_empty() and s.chosen == "Standard", "Standard chosen: no question, all was saved")
	check(menus.press("Party night") and sets.value("demon_speed") == GameRules.exactly(7.0 / 6.5), "and Party night again")
	press(control("angel_share").get_node("More"))
	menus.press("Standard")
	check(menus.windows.size() == 1 and sets.value("angel_share") == 0.55, "chosen with something unsaved: a question first")
	menus.press("Go back")
	check(menus.windows.is_empty() and sets.value("angel_share") == 0.55 and s.chosen == "Party night", "...Go back: nothing happened")
	menus.press("Standard")
	menus.press("Save it first")
	check(s.chosen == "Standard" and changes().is_empty() and s.holds("Party night")["rules"]["angel_share"] == 0.55, "...Save it first")
	press(control("angel_share").get_node("More"))
	menus.press("Party night")
	menus.press("Save it first")
	check(menus.windows.size() == 1 and s.chosen == "Standard", "...from Standard it needs a name first")
	write("PARTY night")
	menus.press("Save")
	check(menus.windows.size() == 2 and s.holds("Party night")["rules"].has("demon_speed"), "...one that is there: a question whether to write over it")
	menus.press("Go back")
	write("Other night")
	menus.press("Save")
	await frames()
	check(menus.windows.is_empty() and s.names() == ["Standard", "Party night", "Other night"] and s.chosen == "Party night" and sets.value("demon_speed") == GameRules.exactly(7.0 / 6.5), "...then the one that was asked for is chosen")
	press(control("hide").get_node("More"))
	menus.press("Party night")
	check(menus.windows.size() == 1, "the one in use clicked with something unsaved: back to how it was saved?")
	menus.press("Throw the changes away")
	check(sets.value("hide") == 30.0 and sign_text() == "All saved", "...yes")
	check(menus.press("Undo") and sets.value("hide") == 35.0, "...and Undo has them again")
	menus.press("Save")
	menus.press("Rename")
	write("Friday")
	menus.press("Rename")
	check(menus.windows.is_empty() and s.names() == ["Standard", "Friday", "Other night"] and s.chosen == "Friday", "renamed")
	menus.press("Delete")
	check(menus.windows.size() == 1 and "Friday" in s.names(), "Delete asks first")
	menus.press("Keep it")
	check("Friday" in s.names(), "...no")
	menus.press("Delete")
	menus.press("Delete")
	check(s.names() == ["Standard", "Other night"] and s.chosen == "Standard" and changes().is_empty(), "...yes: gone, and Standard is in use")
	check(menus.press("Undo") and s.chosen == "Friday" and sets.value("hide") == 35.0, "...taken back")
	menus.press("Save as...")
	write("Friday")
	menus.press("Save")
	menus.press("Write over it")
	check(menus.windows.is_empty() and s.names().size() == 3, "written over after the question")
	for i in HostSets.MOST:
		s.save("Set %d" % i)
	menus.redraw()
	await frames(4)
	var list: ScrollContainer = menus._page.find_child("Keep_saved", true, false)
	var last: Button = menus.button("Set %d" % (HostSets.MOST - 1 - 2))
	check(last != null and last.chosen and list.get_global_rect().grow(1.0).encloses(last.get_global_rect()), "a long list shows the one in use (%s in %s)" % [last.get_global_rect() if last != null else null, list.get_global_rect()])
	menus.press("Save as...")
	write("One more")
	menus.press("Save")
	check(menus.windows.size() == 1 and s.kept.size() == HostSets.MOST, "no more than %d: \"%s\"" % [HostSets.MOST, menus.said])
	menus.shut()
	# there again the next time
	var cfg := ConfigFile.new()
	main._save_settings()
	cfg.parse(main._settings.encode_to_text())
	var had: Array = s.names()
	sets.load_from(cfg)
	menus.redraw()
	check(s.names() == had and had.all(func(n): return menus.button(n) != null), "all of them there the next time (%d of %d%s)" % [s.names().size(), had.size(), had.filter(func(n): return menus.button(n) == null)])
	for n in had:
		s.delete(n)
	# a file from before there were several
	cfg = ConfigFile.new()
	cfg.set_value("rules", "custom", JSON.stringify(GameRules.clean({"gravity": 0.6})))
	cfg.set_value("rules", "use_custom", true)
	sets.load_from(cfg)
	menus.redraw()
	check(menus.button("My rules") != null and menus.button("My rules").chosen and sets.value("gravity") == 0.6, "what somebody had as Custom is the set \"My rules\"")
	s.delete("My rules")
	sets.to_standard()


# ---------------------------------------------------------------- the way there and back

func _ways() -> void:
	await go_there()
	menus.press("Save these as...")
	menus.esc()
	check(menus.windows.is_empty() and menus.at("rules"), "Esc: first the window")
	menus.press("Demons")
	menus.esc()
	check(menus.at("custom"), "...then the page, to the new room")
	check("Everything is standard" in menus.words(), "...which says what the rules are")
	pages.put("gravity", 0.6)
	menus.redraw()
	check("1 thing is not standard" in menus.words(), "...and how much is changed")
	# in the lobby
	for host in [true, false]:
		main._show_menu("", [["main", null]])
		var n := Net.new()
		n.name = "Net"
		n.main = main
		n.is_host = host
		main.net = n
		main.add_child(n)
		main.mode = "online"
		main._room_code = "KX4PZ"
		main.online_lobby(["Ada", "Bram"], "lobby")
		await frames()
		if host:
			check(menus.press("House rules") and menus.at("rules"), "the lobby has them, for the host")
			press(control("hunt").get_node("More"))
			main.online_lobby(["Ada", "Bram", "Cleo"], "lobby")
			check(menus.at("rules") and control("hunt") != null, "...somebody comes in: the page stays")
			check(HostSets.told(n._house())["hunt"] == 210.0, "...what is changed there is what the room is told")
			menus.press("Teams & rounds")
			press(control("next").get_node("More"))
			press(control("idle").get_node("More"))
			check(n.auto_secs == 35.0 and n.idle_limit == 60.0, "...and what the room goes by from now on")
			menus.esc()
			check(menus.at("lobby") and menus.windows.is_empty(), "Esc: back in the lobby")
			menus.press("House rules")
			menus.press("Save these as...")
			main.online_round_start(7, "angel", main.ANGEL_SPAWN, "hiding", 30.0)
			await frames(3)
			check(not menus.visible and menus.windows.is_empty() and not menus.has_page("rules"), "a round starts meanwhile: page and window are gone")
			menus.open("esc")
			await frames()
			check(menus.button("House rules") == null and menus.button("Change the rules") == null, "...and in a round nobody changes them")
			menus.esc()
			check(not menus.visible or menus.stack.is_empty() or not menus.at("esc"), "...Esc: back in the round")
			main.online_back_to_lobby()
			main.online_lobby(["Ada", "Bram", "Cleo"], "lobby")
			await frames(3)
			check(menus.at("lobby") and menus.press("House rules") and pages.page == "main", "after it: from the start")
			menus.esc()
		else:
			check(menus.button("House rules") == null and menus.button("Rotation") == null and menus.button("Next map") == null and menus.button("What's different here?") != null, "a guest has none of it, but what is different here")
	main._show_menu("", [["main", null]])
	sets.to_standard()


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
	sets.rules.save("Wild and very windy wood")
	for i in 6:
		sets.rules.save("Set number %d" % i)
	for size in [[Vector2i(1920, 1080), 1.0], [Vector2i(3440, 1440), 1.0], [Vector2i(1280, 720), 1.0], [Vector2i(1920, 1080), 1.5], [Vector2i(1280, 720), 1.5]]:
		root.size = size[0]
		main.set_ui_scale(size[1])
		await frames()
		await go_there()
		var bad := []
		for changed in [false, true]:
			if changed:   # (everything: each line at its widest)
				for k in GameRules.RULES:
					sets.change_all({k: not GameRules.RULES[k][6] if GameRules.is_check(k) else 2 if GameRules.is_choice(k) else GameRules.RULES[k][3 if GameRules.RULES[k][6] != GameRules.RULES[k][3] else 4]}, false)
				sets.change_all({"hide": 300.0, "hunt": 1800.0, "idle": 3600.0, "auto_next": false, "dash": false, "fire": false, "heal": false})
			for p in pages.PAGES:
				menus.press(p[1])
				pages.finish()
				await frames(3)
				bad += squeezed().map(func(w): return "%s: %s" % [p[1], w])
				var scroll: ScrollContainer = menus._page.find_child("Keep_rules_" + p[0], true, false)
				var y := 0
				while true:   # (from the top to the bottom)
					scroll.scroll_vertical = y
					await frames(1)
					var over: String = menus.overflow()
					if over != "" and not over in bad:
						bad.append("%s, %d down: %s" % [p[1], y, over])
					if scroll.scroll_vertical < y:
						break
					y += int(scroll.size.y * 0.9)
				if scroll.get_child(0).size.x > scroll.size.x + 1.0:
					bad.append("%s is too wide" % p[1])
		check(bad.is_empty(), "%s, writing at %d %%: every page fits (%s)" % [size[0], size[1] * 100, str(bad).left(600)])
		menus.press("The main ones")
		menus.press("Save as..." if menus.button("Save as...") != null else "Save these as...")
		await frames()
		check(menus.overflow() == "", "...and the window that asks for a name (%s)" % menus.overflow())
		menus.shut()
		sets.to_standard()
	main.set_ui_scale(1.0)
	root.size = Vector2i(1920, 1080)
