# The play screen's gauges and the skill icons (Ted, Dec 21: "A, Relics"): hud_relics.gd, hud_skill_icon.gd, skill_pictures.gd.
#   godot --headless -s res://tests/test_hud_relics.gd
# Every skill has an icon, each gauge follows its number, nothing is written or redrawn when nothing changed, every state
# shows, the real keys are named, nothing overlaps at any size, and only our own numbers are on it.
extends SceneTree

const Skills = preload("res://scripts/skills.gd")
const SkillIcon = preload("res://scripts/hud_skill_icon.gd")
const SkillPictures = preload("res://scripts/skill_pictures.gd")
const Graphics = preload("res://scripts/graphics.gd")
const Keybinds = preload("res://scripts/keybinds.gd")

var main
var failures := 0


func _initialize() -> void:
	seed(20261221)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


# One HUD frame of a player nobody is moving.
func hud(n := 1) -> void:
	for i in n:
		main._update_hud(1.0 / 60.0)


func level(pic, what: String) -> float:
	return pic._a["lf"][main.relics._id[what]].y


func drawn() -> int:
	var n := 0
	for p in main.relics._parts:
		n += p[1].redraws
	return n


func _run() -> void:
	for i in 5:
		await physics_frame
	_first_places()
	_icons()
	Graphics.quality = 0   # (no flowing: what is redrawn is only what changed)
	main.role = "demon"
	main.loadout["demon"] = ["pour", "fly"]
	main.player.loadout = main.loadout.duplicate(true)
	main.start_practice()
	await physics_frame
	main.set_process(false)
	main.player.set_physics_process(false)
	main.player.set_process(false)
	main._start_hunting()
	hud(3)
	_demon()
	_states()
	_keys()
	_layout()
	_map_name()
	main.role = "angel"
	main.loadout["angel"] = ["scripture", ""]
	main.player.loadout = main.loadout.duplicate(true)
	main.start_round()
	main._start_hunting()
	hud(3)
	_angel()
	_team_change()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


# As the game starts, before any window is resized: the gauges are laid out before the chat is even made.
func _first_places() -> void:
	var bad := []
	var was := {}
	for l in ["taunt_label", "bonus_label", "powerup_label", "controls_label", "chat_edit", "chat_box"]:
		was[l] = main[l].offset_bottom
	main._place_hud_lines()
	for l in was:
		if absf(main[l].offset_bottom - was[l]) > 0.01:
			bad.append("%s at %.0f, not %.0f" % [l, was[l], main[l].offset_bottom])
	check(bad.is_empty(), "chat, taunts and the rest stand clear of the gauges from the start: %s" % [bad])


# Another team's gauge may be showing what it showed when we last had it.
func _team_change() -> void:
	var r = main.relics
	var v := {"team": "angel", "health": -1.0, "hp": "", "sprint": 1.0, "tired": false, "low": false, "slots": [], "costs": [], "power": 0.4}
	r.show_values(v, 0.016)
	v["team"] = "demon"
	r.show_values(v, 0.016)
	v["power"] = 1.0
	r.show_values(v, 0.016)
	v["team"] = "angel"
	r.show_values(v, 0.016)
	check(absf(level(r._vial, "light") - 1.0) < 0.005, "back to angel with the power the demon had: the vial shows it (%.2f)" % level(r._vial, "light"))
	v["power"] = 0.4
	r.show_values(v, 0.016)
	v["team"] = "demon"
	r.show_values(v, 0.016)
	check(absf(level(r._horn, "lava") - r._horn_t(0.4)) < 0.005 and level(r._horn, "fire") == 0.0, "...and the horn the angel's (%.2f)" % level(r._horn, "lava"))


func _icons() -> void:
	var missing := []
	for id in Skills.SKILLS.keys() + ["melee"]:
		var ic: SkillIcon = SkillIcon.new()
		ic.set_skill(id)
		if not ic.has_method("_g_" + id) or ic._glyph_layers < 4 or not id in SkillPictures.ids() \
				or SkillPictures.of(main, id) == null or (id != "melee" and ic.angel != (Skills.SKILLS[id]["team"] == "angel")):
			missing.append(id)
		ic.free()
	check(missing.is_empty(), "every skill of both teams, and melee, has its icon (missing: %s)" % [missing])
	check(SkillPictures.ids().all(func(id): return id == "melee" or Skills.SKILLS.has(id)), "...and no icon is for a skill that's gone")
	var bare := []
	var seen := 0
	var was: String = main.menus.base
	main.menus.open("lobby")
	for team in ["angel", "demon"]:
		for slot in 2:
			seen += 1
			var id: String = main.loadout[team][slot]
			var b: Button = main.menus.find_child("Skill_%s_%d" % [team, slot], true, false)
			if b.text != Skills.label(id) or b.icon != SkillPictures.of(main, id, main.menus.Kit.on_screen(56.0)):
				bare.append(id)
		main.menu_pages["lobby"]._pick_skills(team)
		for id in Skills.for_team(team):
			seen += 1
			var card: Button = main.menus.find_child("Pick_" + id, true, false)
			if not card.find_children("*", "TextureRect", true, false).any(func(p): return p.texture != null and p.texture == SkillPictures.of(main, id, main.menus.Kit.on_screen(112.0))):
				bare.append(id)
		main.menus._shut_all()
	if was == "":
		main.menus.close()
	check(seen >= 20 and seen == Skills.for_team("angel").size() + Skills.for_team("demon").size() + 4 and bare.is_empty(), "the lobby's skill buttons and pickers show them (%d, without: %s)" % [seen, bare])


func _demon() -> void:
	var r = main.relics
	var p = main.player
	check(r.visible and r.now["team"] == "demon", "a demon's gauges are up in a round")
	check(not r._heart_pic.visible and r._horn_pic.visible and r._tail_pic.visible and not r._vial_pic.visible and not r._feather_pic.visible,
			"practice: horn and tail, no heart (nothing hurts you), nothing of the angels'")
	p.hatred = 50.0
	p.sprint_stamina = 25.0
	hud()
	check(absf(level(r._horn, "lava") - r._horn_t(0.5)) < 0.005 and absf(level(r._tail, "tail") - 0.25) < 0.005, "Hatred and sprint follow their numbers")
	check(r._costs.size() == 2 and is_equal_approx(r._costs[0], Skills.hatred_cost("pour") / 100.0) and r._costs[1] == 0.0, "the horn is banded at the chosen skill's price")
	var writes: int = r.writes
	var was := drawn()
	hud(120)
	check(r.writes == writes and drawn() == was, "nothing changed for 120 frames: nothing written, nothing redrawn (%d, %d)" % [r.writes - writes, drawn() - was])
	p.hatred = 50.05
	hud()
	check(r.writes == writes and drawn() == was, "a change too small to see isn't written either")
	p.hatred = 53.0
	hud()
	check(r.writes == writes + 1 and drawn() == was + 1, "Hatred moved: one number written, one picture redrawn (%d, %d)" % [r.writes - writes, drawn() - was])
	p.hatred = 100.0
	p._sprint_exhausted = true
	hud()
	check(level(r._horn, "fire") == 1.0 and r._tired["demon"], "full Hatred burns at the tip; winded, the tail goes limp")
	p._sprint_exhausted = false
	# online a demon has health
	main.mode = "online"
	main.my_health = 0.7
	hud()
	check(r._heart_pic.visible and r.now["hp"] == "%d / %d" % [ceili(0.7 * main.PropLib.max_hp("")), main.PropLib.max_hp("")], "online: the heart, and its number (%s)" % r.now["hp"])
	check(absf(level(r._heart, "blood") - (0.09 + 0.91 * 0.7)) < 0.005 and r._hurt == 0.0, "...at our health, and no flash just for appearing")
	main.my_health = 0.5
	hud()
	check(r._hurt == 1.0 and level(r._heart, "crack") == 1.0, "hurt: it flashes and cracks")
	hud(60)
	check(r._hurt == 0.0 and level(r._heart, "crack") == 0.0, "...and settles")
	main.my_health = 0.2
	hud(60)
	check(level(r._heart, "crack") > 0.5, "low: it stays cracked")
	main.my_health = 1.3
	hud()
	check(r._hurt == 0.0 and level(r._heart, "over") == 1.0, "healed over full: gold round it, no flash")
	p.possessed_type = "barrel"
	hud()
	check(r.now["hp"] == "%d / %d" % [ceili(1.3 * main.PropLib.max_hp("barrel")), main.PropLib.max_hp("barrel")], "as a prop: that prop's own hit points (%s)" % r.now["hp"])
	p.possessed_type = ""
	check(not "Demons left" in main.status_label.text and not "|" in main.status_label.text, "a demon isn't told how many are left (%s)" % main.status_label.text)
	main.mode = "practice"
	hud()


func shows(i: int) -> int:
	return main.relics._icons[i][0].shows()


func _states() -> void:
	var p = main.player
	p.hatred = 80.0
	p.skill_cd = {}
	hud()
	check(shows(0) == SkillIcon.READY and shows(1) == SkillIcon.READY, "both skills ready")
	p.skill_cd = {"pour": 9.0}
	hud()
	p.skill_cd["pour"] = 4.5
	hud()
	var ic: SkillIcon = main.relics._icons[0][0]
	check(shows(0) == SkillIcon.COOLING and absf(ic._a["lf"][ic._cool].y - 0.5) < 0.01 and ic._text == "5", "cooling down: half shaded at half time, and the seconds over it (%s)" % ic._text)
	p.skill_cd = {}
	p.hatred = 20.0
	hud()
	check(shows(0) == SkillIcon.POOR and ic._cost == "%d" % Skills.hatred_cost("pour") and ic._text == "" and ic._a["lf"][ic._cool].y == 0.0, "too little Hatred: grey, with its price, no shade left over")
	p.hatred = 0.0
	hud()
	check(shows(1) == SkillIcon.POOR and main.relics._icons[1][0]._cost == "", "no Hatred at all: can't fly either (and no price: it burns as you go)")
	p.hatred = 80.0
	p.flying = true
	hud()
	check(shows(1) == SkillIcon.ON, "flying: its icon is lit")
	p.flying = false
	p.skill_lock = 1.6
	hud()
	check(shows(0) == SkillIcon.LOCKED and shows(1) == SkillIcon.LOCKED and ic._small == "2" and ic.shown_layers < 0, "a Vacuum Orb locks both, with the seconds")
	p.skill_lock = 0.0
	p.stunned = 0.5
	hud()
	check(shows(0) == SkillIcon.OFF and ic.shown_layers == ic._lock_at, "stunned: both off, the lock gone")
	p.stunned = 0.0
	hud()
	check(shows(0) == SkillIcon.READY and ic._text + ic._cost + ic._small == "", "...and ready again, with nothing left on it")


func _keys() -> void:
	var was := Keybinds.current("skill_1")
	hud(40)
	check(main.relics.now["slots"][0][0] == was and main.relics.now["slots"][1] == [Keybinds.current("rmb"), true], "the keys shown are the ones set, and Fly says hold (%s)" % [main.relics.now["slots"]])
	Keybinds.bind("skill_1", "key:%d" % KEY_V)
	hud(40)
	check(main.relics.now["slots"][0][0] == "key:%d" % KEY_V, "a new key shows within half a second")
	Keybinds.bind("skill_1", was)
	hud(40)


# What is on screen for `team` at this size: name -> rect.
func rects(size: Vector2, team: String) -> Dictionary:
	var r = main.relics
	r.set_anchors_preset(Control.PRESET_TOP_LEFT)
	r.size = size
	var out := {}
	var n := 0
	for p in r._parts:
		n += 1
		if p[0] == "" or p[0] == team:
			var rc := Rect2(p[1].position, p[1].size)
			if p[1] in [r._icons[0][1], r._icons[1][1], r._icons[2][1]]:
				rc.size.y += 35.0 * r.unit()   # (its key)
			out["part %d" % n] = rc
	return out


func _layout() -> void:
	var bad := []
	for size in [Vector2(1024, 576), Vector2(1280, 720), Vector2(1600, 900), Vector2(1920, 1080), Vector2(1920, 1200), Vector2(2560, 1080), Vector2(3440, 1440), Vector2(5120, 1440), Vector2(3840, 2160)]:
		for team in ["demon", "angel"]:
			var all := rects(size, team)
			var keys := all.keys()
			for i in keys.size():
				if not Rect2(Vector2.ZERO, size + Vector2.ONE).encloses(all[keys[i]]):
					bad.append("%s %s: %s off the screen" % [size, team, keys[i]])
				for j in range(i + 1, keys.size()):
					if (all[keys[i]] as Rect2).grow(-3.0).intersects((all[keys[j]] as Rect2).grow(-3.0)):
						bad.append("%s %s: %s over %s" % [size, team, keys[i], keys[j]])
			var top: float = INF
			for p in main.relics._parts:
				if p[1] in [main.relics._heart_pic]:
					top = p[1].position.y
			if size.y + main.chat_edit.offset_bottom > top or size.y + main.controls_label.offset_bottom > top:
				bad.append("%s: chat over the heart" % size)
			if size.y + main.taunt_label.offset_top + 32.0 > main.relics._tail_pic.position.y + 1.0:
				bad.append("%s: taunts over the sprint" % size)
			if main.bonus_label.offset_top + 28.0 > main.taunt_label.offset_top:
				bad.append("%s: +Hatred over the taunt" % size)
	check(bad.is_empty(), "nothing overlaps or leaves the screen from 1024x576 to 5120x1440: %s" % [bad])
	_health_number()
	main.relics.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


# The health number (big, Dec 24): from 5 / 5 to 1000 / 1000 and over, on every screen at every text size, it stays big, on the
# screen, and clear of the heart's drawing, the tail, the chat and the taunts.
func _health_number() -> void:
	var r = main.relics
	var bad := []
	var least := INF
	var hp_was: String = r.now["hp"]
	var health_was: float = r.now["health"]
	var team_was: String = r.now["team"]
	r.now["team"] = "demon"
	for glass in [Vector2(1280, 720), Vector2(1366, 768), Vector2(1920, 1080), Vector2(1920, 1200), Vector2(2560, 1440), Vector2(3440, 1440), Vector2(5120, 1440), Vector2(3840, 2160)]:
		for text: float in main.UI_SCALES:
			r.set_anchors_preset(Control.PRESET_TOP_LEFT)
			r.size = glass / text
			var u: float = r.unit()
			var heart := Rect2(r._heart_pic.position, r._heart_pic.size)
			for hp in [["5 / 5", 1.0], ["0 / 5", 0.0], ["100 / 100", 1.0], ["12 / 100", 0.12], ["888 / 1000", 0.888], ["1000 / 1000", 1.0], ["1500 / 1000", 1.5]]:
				r.now["hp"] = hp[0]
				r.now["health"] = hp[1]
				var words: Array = r.health_number()
				var box := Rect2()
				for w in words:
					var fs := int(w[2])
					var line := Rect2(w[1] - Vector2(0, r.FONT.get_ascent(fs) * 0.74), Vector2(r.FONT.get_string_size(w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, r.FONT.get_ascent(fs) * 0.74)).grow(fs * 0.1)   # (its figures, and the dark edge round them)
					box = line if w == words[0] else box.merge(line)
				var at := "%s, text %s, %s" % [glass, text, hp[0]]
				least = minf(least, words[0][2] * text / glass.y)
				if not Rect2(Vector2.ZERO, r.size).encloses(box):
					bad.append(at + ": off the screen")
				if box.intersects(Rect2(r._tail_pic.position, r._tail_pic.size)):
					bad.append(at + ": over the tail")
				if box.position.y < r.size.y + main.chat_edit.offset_bottom:
					bad.append(at + ": in the chat")
				# (the heart runs to a point low down: how far out its right side is at the top of the figures, from its drawing)
				var edge := 0.0
				for i in 21:
					var p: Vector2 = Vector2(176, 86).bezier_interpolate(Vector2(176, 130), Vector2(134, 160), Vector2(100, 190), i / 20.0) * heart.size.x / 200.0 + heart.position
					if p.y >= box.position.y:
						edge = maxf(edge, p.x)
				if box.position.x < edge + 3.0 * u and r._tail_pic.position.x > heart.end.x + 80.0 * u:   # (nearer than that, the gauges themselves have no room)
					bad.append(at + ": over the heart (%.0f, its side is at %.0f)" % [box.position.x, edge])
	check(bad.is_empty(), "the health number touches nothing at any size, 5 / 5 to 1500 / 1000 (%d bad: %s)" % [bad.size(), bad.slice(0, 6)])
	check(least > 0.04, "...and its figures are never under 4%% of the screen's height (%.1f%%)" % (least * 100.0))
	r.now["hp"] = hp_was
	r.now["health"] = health_was
	r.now["team"] = team_was


# The map and who made it, upper left (Dec 26): under "Disguised as...", short of the clock at any width, over the chat.
func _map_name() -> void:
	var l = main.map_name_label
	var was: Dictionary = main.map_data
	hud(40)
	check(l.visible and l._name.text == "Playground" and not l._by.visible, "the map's name is there while we play, and the game's own maps name no maker (%s, %s)" % [l._name.text, l._by.text])
	main.map_data = was.duplicate()
	main.map_data["name"] = "The Extremely Long Barrel Boulevard Map Xx"
	main.map_data["author"] = "Pip Who Has A Very Long Player Name Too X"
	hud(40)
	check(l._name.text == main.map_data["name"] and l._by.visible and l._by.text == "by " + main.map_data["author"], "somebody's own map: its name, and the player name saved in it")
	var bad := []
	for clock in [104.0, 130.0, 260.0, 480.0, 700.0, 1200.0, 2300.0]:
		for above in [false, true]:
			l.place(above, clock)
			l.reset_size.call()
			l.place(above, clock)
			var box := Rect2(l.position, l.size)
			if box.end.x > clock or box.position.x < 0.0:
				bad.append("clock at %.0f: ends at %.0f" % [clock, box.end.x])
			if above and box.position.y < main.disguise_label.position.y + main.disguise_label.get_combined_minimum_size().y - 1.0:
				bad.append("over the disguise's line")
			if box.end.y > 100.0:
				bad.append("down to %.0f" % box.end.y)
	check(bad.is_empty(), "...cut off before the clock, clear of the line above it, two small lines at most %s" % [bad])
	main.player.possessed_type = "crate"
	hud()
	hud()
	check(main.disguise_label.text != "" and l.position.y == l.UNDER, "disguised: it moves down a line")
	main.player.possessed_type = ""
	hud()
	hud()
	check(l.position.y == l.TOP, "...and up again")
	main.map_data = was
	hud(40)


func _angel() -> void:
	var r = main.relics
	var p = main.player
	check(r.now["team"] == "angel" and r._vial_pic.visible and r._feather_pic.visible and not r._heart_pic.visible and not r._horn_pic.visible and not r._tail_pic.visible,
			"an angel: vial and feather, nothing of the demons'")
	p.throw_stamina = 70.0
	p.sprint_stamina = 40.0
	hud()
	check(absf(level(r._vial, "light") - 0.7) < 0.005 and absf(level(r._feather, "vane") - 0.4) < 0.005 and level(r._vial, "halo") == 1.0, "Blessing and sprint follow their numbers")
	p.throw_stamina = p.throw_cost() - 1.0
	hud()
	check(level(r._vial, "halo") == 0.0, "too little to throw: the halo goes out")
	p.throw_stamina = 100.0
	p.exhausted = 1.0
	hud()
	check(level(r._vial, "halo") == 0.0, "...and while exhausted by the Hatred Neutralizer")
	p.exhausted = 0.0
	p.melee_cd = 0.3
	hud()
	check(r._icons[2][1].visible and r._icons[2][0].id == "melee" and shows(2) == SkillIcon.COOLING, "melee has its own icon, and cools down")
	check(r._icons[1][0].id == "" and r._icons[1][0].angel and shows(1) == SkillIcon.READY, "an empty slot is an empty medal")
	p.melee_cd = 0.0
	hud()
	check(main.status_label.text.begins_with("Exorcising") and ("Demons left: %d" % main.bots_left) in main.status_label.text and not "|" in main.status_label.text,
			"the count of demons left is by the clock (%s)" % main.status_label.text)
	# Nothing about a hidden demon ever reaches the gauges: they are fed by _hud_values, our own numbers.
	var before: Dictionary = main._hud_values().duplicate(true)
	for b in root.get_tree().get_nodes_in_group("demon"):
		if b != p and b is Node3D:
			b.global_position = p.global_position + Vector3(1, 0, 0)
	check(main._hud_values() == before, "a demon hiding beside us changes nothing on them")
	main.waiting_game.visible = true
	hud()
	check(not r.visible and not main.status_label.visible and not main.map_name_label.visible, "blindfolded, Whack-an-Imp has the screen to itself")
	main.waiting_game.visible = false
	hud()
	check(r.visible, "...and they're back when the hunt starts")
	main.state = main.State.LOBBY
	hud()
	check(not r.visible and not main.map_name_label.visible, "gone in the lobby")
