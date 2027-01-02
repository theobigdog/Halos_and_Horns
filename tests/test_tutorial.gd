# The Tutorials (Ted, Dec 23: "a quick example video of each one in use, along with a brief description"): its cards, its
# clips, its voices, and the ways in and out of it in the real game.
#   godot --headless -s res://tests/test_tutorial.gd
# Every skill and power-up has a card, a clip that plays through twice and leaves nothing behind, and a recording whose
# line starts fit its words; they open from the menu, the pickers' "?" and the first start's question, and are gone on Esc,
# as the shrine closes and as a round begins; no key pressed in one reaches the round behind it; what is chosen is saved.
# (Every button of these pages, Esc's order and the sizes of screen: test_information.gd.)
extends SceneTree

const Skills = preload("res://scripts/skills.gd")
const PowerUps = preload("res://scripts/powerups.gd")
const Clips = preload("res://scripts/tutorial_clips.gd")
const SkillFx = preload("res://scripts/skill_fx.gd")
const Sfx = preload("res://scripts/sfx.gd")
const LAST := "The rest is left for you to discover..."

var main
var failures := 0


func _initialize() -> void:
	seed(20261224)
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
	_cards()
	await _clips()
	await _menu()
	await _first_start()
	await _in_a_round()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


func _all(team: String) -> Array:
	var out := []
	for g in Clips.groups(team):
		out.append_array(g[1])
	return out


# ---------------------------------------------------------------- what is on the cards

func _cards() -> void:
	var there := _all("angel") + _all("demon")
	var missing := []
	for id in Skills.for_team("angel") + Skills.for_team("demon") + PowerUps.LABELS.keys():
		if not id in there:
			missing.append(id)
	check(missing.is_empty(), "every skill and every power-up has a card (missing: %s)" % [missing])
	check(there.size() == Clips.CLIPS.size() and there.all(func(id): return there.count(id) == 1), "every card is in one team's list, once (%d)" % there.size())
	check(there.all(func(id): return Clips.team(id) == ("angel" if id in _all("angel") else "demon")), "...its own team's")
	for team in ["angel", "demon"]:
		check(_all(team)[0] == "round_" + team and _all(team)[-1] == "rest_" + team, "the %ss' first round comes first, the empty card last" % team)
		check(Clips.lines("rest_" + team) == [LAST], "the last card says one thing only")
		check(Clips.line_icons("round_" + team).size() == Clips.lines("round_" + team).size(), "each line of the first round has its icon")
	check(there.all(func(id): return Clips.label(id) != "" and (Clips.is_rest(id) or Clips.label(id) != id)), "every card has a name")
	var digits := RegEx.create_from_string("[0-9]")
	check(there.all(func(id): return Clips.lines(id).all(func(l): return digits.search(l) == null)), "no number in the spoken lines (a tuned skill would make it wrong)")
	var mute := there.filter(func(id): return Clips.voice(id) == null)
	check(mute.is_empty(), "every card has a recording (without: %s)" % [mute])
	var off := []
	for id in there:
		var at := Clips.line_starts(id)
		var secs: float = Clips.voice(id).get_length() if Clips.voice(id) != null else 0.0
		var fits: bool = at.size() == Clips.lines(id).size() and secs > 0.5 and secs < 40.0
		for i in at.size():
			fits = fits and at[i] >= 0.0 and at[i] < secs and (i == 0 or at[i] > at[i - 1] + 0.3)
		if not fits:
			off.append("%s %s of %.1f s" % [id, at, secs])
	check(off.is_empty(), "each line lights up at a time of its own, within its recording (wrong: %s)" % [off])
	# (what a round and a clip both show goes through skill_fx.gd: a kind in the list without a branch would show nothing)
	var code: String = (SkillFx as GDScript).source_code
	var branches := code.get_slice("static func show(", 1)
	check(SkillFx.KINDS.all(func(k): return branches.contains("\"%s\"" % k)), "every kind of skill effect in the list is drawn")
	check(Sfx.GAME.all(func(n): return main._sounds.has(n) and main._sounds[n].stream == Sfx.game(n)), "the clips play the round's own sounds, the same ones")


# ---------------------------------------------------------------- the clips

# All of them side by side, each in a world of its own as on its card, through two loops.
func _clips() -> void:
	var before := root.get_child_count()
	var shows := []     # [id, view, stage, loops, how much stood in it at the first loop's start]
	for id in _all("angel") + _all("demon"):
		if Clips.is_rest(id):
			continue
		var view := SubViewport.new()
		view.own_world_3d = true
		view.size = Vector2i(64, 36)
		var stage: Node3D = Clips.stage(id)
		stage.team = Clips.team(id)
		view.add_child(stage)
		var show := [id, view, stage, 0, []]
		stage.looped.connect(func():
			show[3] += 1
			show[4].append(stage.find_children("*", "", true, false).size()))
		root.add_child(view)
		shows.append(show)
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < 240000 and not shows.all(func(s): return s[3] >= 2):
		await process_frame
	var stuck := shows.filter(func(s): return s[3] < 2).map(func(s): return "%s (ready %s, at %.1f of %.1f s)" % [s[0], s[2].ready_to_play, s[2].t, s[2].length])
	check(stuck.is_empty(), "every clip plays through, twice (%d clips; stuck: %s)" % [shows.size(), stuck])
	check(shows.all(func(s): return s[2].length >= 3.0 and s[2].length <= 14.0), "each is a few seconds long")
	var pressed := shows.filter(func(s): return s[2]._actors.is_empty())
	check(pressed.is_empty(), "somebody is in every clip")
	var grew := shows.filter(func(s): return s[4].size() >= 2 and s[4][1] > s[4][0] + 60).map(func(s): return "%s %s" % [s[0], s[4]])
	check(grew.is_empty(), "nothing piles up from loop to loop (more every time: %s)" % [grew])
	check(shows.all(func(s): return s[2]._stage.global_position.length() > 1000.0), "all of it far from the map")
	for s in shows:
		s[1].queue_free()
	await frames(3)
	check(root.get_child_count() == before, "and gone when closed")


# ---------------------------------------------------------------- from the menu

func _buttons(under: Node, text: String) -> Array:
	return under.find_children("*", "Button", true, false).filter(func(b): return b.text == text)


func _menu() -> void:
	var page = main.menu_pages["info"]
	main.menus.go("info")
	check(main.menus.button("Tutorials") != null, "they are one of the doors under Information")
	main.menus.open("main")
	var short: BaseButton = main.menus.button("New here? Learn it in two minutes")
	check(short != null and short.get_global_rect().position.y > main.menus.button("Play a Game").get_global_rect().position.y, "...and the main menu has them, right below Play")
	main.menus.open("lobby")
	check(_buttons(main.menus, "?").size() == 4 and _buttons(main.shrine_panel, "?").size() == 2, "a \"?\" beside every skill picker: lobby and shrine")
	for team in ["angel", "demon"]:
		main.menu_pages["lobby"]._pick_skills(team)
		check(_buttons(main.menus.windows[-1]["node"], "?").size() == Skills.for_team(team).size(), "...and on every card one can pick for the %s" % team)
		main.menus._shut_all()
	main.menus.open("main")
	main.menus.button("New here? Learn it in two minutes").pressed.emit()
	await frames(2)
	check(main.menus.at("tutorials") and main._any_panel_open(), "it opens the page with all of them")
	check(main.menus._page.find_child("Lesson_round_angel", true, false).get_index() == 0, "...the first round first")
	main.menus._page.find_child("Lesson_round_angel", true, false).pressed.emit()
	await frames(2)
	var s = page.card
	check(main.menus.at("lesson") and s != null and s.id == "round_angel", "...from which a lesson opens")
	check(s.looks == main.outfits, "its players wear what you picked")
	check(main.music.hushed, "the music steps back")
	check(main.watching(), "...and so does all that is made ahead for later")
	var bus := AudioServer.get_bus_index("Voice")
	check(bus != -1 and AudioServer.get_bus_effect_count(bus) == 0 and s._speaker.bus == &"Voice", "the voice has a channel of its own, with nothing on it")
	var seen := []
	for i in Clips.CLIPS.size() + 3:
		if not page.card.id in seen:
			seen.append(page.card.id)
		await press(KEY_RIGHT)
	check(seen == _all("angel") + _all("demon") and page.card.id == seen[-1], "the arrow keys go through all %d lessons, the angels' and then the demons', and stop at the last" % seen.size())
	check(page.card._words.size() == 1 and page.card._words[0].text == LAST and page.card.stage == null, "which says one thing only")
	page.go_lesson("fly")
	await frames(1)
	check(page.card._words.map(func(w): return w.text) == Array(Clips.lines("fly")), "a lesson's words, all of them")
	s = page.card
	main.menus.press("Voice: on")
	check(not main.tutorial_voice and not s.voice_on and main.menus.button("Voice: off") != null, "the voice can be switched off")
	while not s.stage.ready_to_play or s.stage.t < 1.0:
		await process_frame
	main.menus.press("Again")
	check(s.stage.t < 0.5, "Again: the clip from the start")
	await press(KEY_ESCAPE)
	check(page.card == null and not is_instance_valid(s) and main.menus.at("tutorials") and not main.music.hushed and not main.watching(), "Esc: back at the page with all of them, the music as before")
	await press(KEY_ESCAPE)
	check(main.menus.shows("main") and main.menus.at("main"), "...and from there in the main menu")
	main.loadout["demon"] = ["fear", "pour"]
	main._apply_loadout()
	main.menus.open("lobby")
	_buttons(main.menus, "?")[3].pressed.emit()
	await frames(2)
	check(page.card.id == "pour" and page.card.team == "demon" and page.card.slot == 2, "a picker's \"?\" opens at the skill picked there, on its key")
	check(not page.card.voice_on, "...with the voice still off")
	await press(KEY_ESCAPE)
	check(page.card == null and main.menus.at("lobby"), "Esc: in the lobby again")
	main.menus.open("main")
	main._save_settings()
	var saved := ConfigFile.new()
	saved.load(main.SETTINGS_PATH)
	check(saved.get_value("tutorial", "voice") == false, "the voice's switch is remembered")


# ---------------------------------------------------------------- the very first start

func _first_start() -> void:
	check(main.menus.windows.is_empty(), "no question in a test or a tool")
	main._offer_due = false
	main._offer_tutorial()
	check(main.menus.windows.is_empty(), "nor once it has been answered")
	root.size = Vector2i(1920, 1080)
	main._offer_due = true
	main._offer_tutorial()
	await frames(2)
	var yes: Button = main.menus.button("Show me")
	var no: Button = main.menus.button("Later")
	check(main.menus.windows.size() == 1 and main._any_panel_open() and yes.size.is_equal_approx(no.size) and yes.size.y >= main.menus.Kit.r(60.0), "a first start asks, Later as big as Show me")
	await press(KEY_ESCAPE)
	check(main.menus.windows.is_empty() and main.menus.at("main") and not main._offer_due, "Esc skips it")
	var saved := ConfigFile.new()
	saved.load(main.SETTINGS_PATH)
	check(saved.get_value("tutorial", "offer") == false, "and it is never asked again")
	main._offer_due = true
	main._offer_tutorial()
	main.menus.press("Show me")
	await frames(2)
	check(main.menus.at("tutorials") and main.menus.windows.is_empty(), "Show me opens them")
	main.menus.open("main")
	await frames(2)
	# a save the game couldn't open (progress.gd): said once
	main._tell_of_kept_save()
	check(main.menus.windows.is_empty(), "nothing is said of a save that opened")
	main.NetGame.Progress.trouble = true
	main._tell_of_kept_save()
	await frames(2)
	check(main.menus.windows.size() == 1 and main.menus.button("All right") != null and main.menus.overflow().is_empty(), "a save that wouldn't open: the player is told, and all of it can be read")
	main.menus.press("All right")
	await frames(2)
	main._tell_of_kept_save()
	check(main.menus.windows.is_empty() and main.menus.at("main"), "...once")


# ---------------------------------------------------------------- over a round

func _in_a_round() -> void:
	var page = main.menu_pages["info"]
	main.open_tutorial("leap")
	await frames(1)
	check(page.card != null, "a lesson is open")
	main.start_practice()
	await frames(3)
	check(page.card == null and main.menus.base == "" and not main.music.hushed and main.mode == "practice", "a round begins: it is gone")
	main.role = "angel"
	main.state = main.State.HIDING
	main._try_open_shrine()
	await frames(1)
	check(main.shrine_panel.visible, "at the shrine")
	main._on_shrine_pick(0, "word")
	_buttons(main.shrine_panel, "?")[0].pressed.emit()
	await frames(2)
	check(page.card != null and page.card.id == "word" and page.card.slot == 1 and main.menus.visible and main.menus.get_index() > main.shrine_panel.get_index(), "its \"?\" shows the skill just picked, over it all")
	var round_state = main.state
	var where: Vector3 = main.player.global_position
	for key in [KEY_G, KEY_R, KEY_E, KEY_T, KEY_SPACE, KEY_ENTER]:
		await press(key)
	check(page.card != null and page.card.id == "word" and main.shrine_panel.visible and main.state == round_state and not main.chat_edit.visible, "no key pressed in it reaches the round")
	var went: Vector3 = main.player.global_position - where   # (the hunt begins with a fall out of the sky: straight down)
	check(Vector2(went.x, went.z).length() < 0.5, "nor moves you")
	await press(KEY_ESCAPE)
	check(page.card == null and main.menus.base == "" and main.shrine_panel.visible, "Esc closes it, and leaves the shrine open")
	check(main.menus.get_index() < main.shrine_panel.get_index(), "...with the menus under it again, as before")
	_buttons(main.shrine_panel, "?")[1].pressed.emit()
	await frames(1)
	main._close_shrine()
	await frames(2)
	check(page.card == null and main.menus.base == "" and not main.shrine_panel.visible, "the shrine closes: it goes too")
