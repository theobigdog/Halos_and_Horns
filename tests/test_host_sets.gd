# What a host keeps for their rooms (scripts/host_sets.gd): sets of rules and map rotations by name, how they get into the settings file
# and back, also from the files of older versions and from broken ones; and the words of "What's different here?".
#   godot --headless --fixed-fps 60 -s res://tests/test_host_sets.gd
# (The password, what guests are told and what the host refuses: test_room_door.gd.)
extends SceneTree

const GameRules = preload("res://scripts/game_rules.gd")
const HostSets = preload("res://scripts/host_sets.gd")
const MapVote = preload("res://scripts/map_vote.gd")
const NetGame = preload("res://scripts/net_game.gd")
const PowerUps = preload("res://scripts/powerups.gd")
const Skills = preload("res://scripts/skills.gd")

var main: Node
var sets: HostSets
var failures := 0


# Every error while a strange file is read.
class Errors extends Logger:
	var seen := []
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING:
			seen.append("%s:%d %s: %s %s" % [file, line, function, code, rationale])

var errors := Errors.new()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	OS.add_logger(errors)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	for i in 5:
		await process_frame
	sets = main.host_sets
	main._settings = ConfigFile.new()   # (nothing saved, whatever was there from the last run)
	_houses()
	_sets()
	_rotations()
	_files()
	_older()
	_moved()
	_strange()
	_words()
	check(errors.seen.is_empty(), "no errors on the way (%d) %s" % [errors.seen.size(), errors.seen.slice(0, 3)])
	OS.remove_logger(errors)
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)


# The settings as the next start of the game reads them.
func again(cfg: ConfigFile = null) -> void:
	if cfg == null:
		main._save_settings()
		cfg = main._settings
	var read := ConfigFile.new()
	check(read.parse(cfg.encode_to_text()) == OK, "(the file can be read)") if read.parse(cfg.encode_to_text()) != OK else null
	main._settings = read
	main.rules_custom = GameRules.standard()
	main.rules_use_custom = false
	main.room_password = "?"
	sets.load_from(read)


# A file as a version up to v0.21.1 leaves it: all 120 values, changed or not.
func older(changed := {}, uses := false, more := {}) -> ConfigFile:
	var cfg := ConfigFile.new()
	var custom: Dictionary = HostSets.WAS_STANDARD.duplicate()
	custom["powerups"] = {}
	for k in GameRules.POWERUP_KINDS:
		custom["powerups"][k] = true
	custom.merge(changed, true)
	cfg.set_value("rules", "custom", JSON.stringify(custom))
	cfg.set_value("rules", "use_custom", uses)
	cfg.set_value("host", "auto_next", more.get("auto_next", true))
	cfg.set_value("host", "auto_secs", more.get("auto_secs", 30))
	if more.has("rotation"):
		cfg.set_value("maps", "rotation", more["rotation"])
	return cfg


func _houses() -> void:
	var usual := HostSets.standard()
	check(HostSets.changes(usual).is_empty() and HostSets.whole({}) == usual, "a standard house has no changes, and nothing at all is a standard house")
	check(usual["hide"] == 30.0 and usual["hunt"] == 180.0 and usual["idle"] == 0.0 and usual["auto_secs"] == NetGame.NEXT_SECS
			and HostSets.TIMES["auto_secs"].slice(1) == [float(NetGame.NEXT_SECS_MIN), float(NetGame.NEXT_SECS_MAX)], "its times are the game's own")
	check(main.house_now() == usual, "a game that is new starts with it")
	check(GameRules.SKILL_IDS == Skills.for_team("angel") + Skills.for_team("demon"), "the rules know all %d skills" % GameRules.SKILL_IDS.size())
	var names: Array = GameRules.RULES.keys() + GameRules.POWERUP_KINDS + GameRules.SKILL_IDS + HostSets.TIMES.keys() + ["auto_next"]
	check(names.all(func(n): return names.count(n) == 1), "no two things a host can set have the same name")
	for what: Array in [["gravity", 0.6], ["weather", 2], ["fire_drain", true], ["angels", 3], ["hunt", 240.0], ["hide", 0.0], ["idle", 300.0], ["auto_next", false], ["auto_secs", 45.0], ["heal", false], ["fire", false]]:
		sets.to_standard()
		var was = sets.value(what[0])
		sets.change(what[0], what[1])
		check(was != what[1] and sets.value(what[0]) == what[1] and sets.changed() == 1, "%s: %s becomes %s, and that is one change" % [what[0], was, what[1]])
		sets.change(what[0], was)
		check(sets.changed() == 0 and sets.value(what[0]) == was, "...and none when it is put back") if sets.changed() != 0 else null
	sets.change("angels", 99)
	sets.change("hunt", -5.0)
	check(sets.value("angels") == 8 and sets.value("hunt") == HostSets.TIMES["hunt"][1], "nothing past the ends")
	check(not sets.change("nothing", 5) and sets.changed() == 2, "...and nothing else")
	sets.to_standard()
	for what in [["gravity", 0.6], ["dash", false], ["fire", false], ["cd_fire", 2.0], ["heal", false], ["hunt", 60.0], ["demon_speed", 1.2]]:
		sets.change(what[0], what[1])
	sets.to_standard("dskills")
	check(sets.value("fire") and sets.value("cd_fire") == 1.0 and not sets.value("dash") and sets.changed() == 5, "one page back to standard, its skills with it, and nothing else")
	sets.to_standard("powerups")
	sets.to_standard("times")
	check(sets.value("heal") and sets.value("hunt") == 180.0 and sets.changed() == 3, "...power-ups, and times")
	sets.to_standard()
	check(sets.changed() == 0 and main.active_rules() == GameRules.standard(), "...everything")


func _sets() -> void:
	var s = sets.rules
	check(s.names() == ["Standard"] and s.chosen == "Standard" and not s.unsaved(), "at first there is Standard")
	sets.change("gravity", 0.6)
	sets.change("hunt", 240.0)
	sets.change("powder", false)
	check(s.unsaved() and s.chosen == "Standard", "changed: it isn't what Standard holds any more")
	check(s.save("  Party night ") == "" and s.names() == ["Standard", "Party night"] and s.chosen == "Party night" and not s.unsaved(), "saved by a name")
	sets.change("gravity", 2.0)
	check(s.unsaved() and s.holds("Party night")["rules"]["gravity"] == 0.6, "changed again: the saved one stays as it was")
	check(s.choose("Standard") and main.house_now() == HostSets.standard(), "Standard chosen: all of it is")
	check(s.undo() and s.chosen == "Party night" and sets.value("gravity") == 2.0 and s.unsaved(), "...taken back: what wasn't saved is there again")
	check(not s.undo(), "...once")
	check(s.choose("Party night") and sets.value("gravity") == 0.6 and sets.value("hunt") == 240.0 and not sets.value("powder") and not s.unsaved(), "chosen: rules, times and skills are its own")
	check(sets.changed("Party night") == 3 and sets.changed("Standard") == 0, "how much each changes")
	sets.change("hide", 60.0)
	check(s.save("PARTY night") == "" and s.names() == ["Standard", "Party night"] and s.holds("Party night")["hide"] == 60.0, "the same name, whatever its capitals, is the same set")
	check(s.save("standard") != "" and s.save("   ") != "" and s.save("\u202E\n") != "" and s.names().size() == 2, "Standard can't be written over, and a name has to be one (\"%s\")" % s.save("Standard"))
	sets.change("hunt", 60.0)
	check(s.save("A name that goes on and on and never ends") == "" and s.chosen == "A name that goes on and on and never ends".substr(0, HostSets.LONG).strip_edges(), "a long name is cut (%s)" % s.chosen)
	var long: String = s.chosen
	check(s.rename(long, "party NIGHT") != "" and s.rename("nobody", "x") != "" and s.rename(long, "Standard") != "" and s.rename(long, "") != "", "renamed to one that is there, or from one that isn't: no")
	check(s.rename("Party night", "Party Night") == "" and s.rename(long, "Quick") == "" and s.names() == ["Standard", "Party Night", "Quick"] and s.chosen == "Quick", "renamed: it keeps its place, and stays chosen")
	check(not s.delete("Standard") and not s.delete("nobody") and s.delete("Party Night") and s.names() == ["Standard", "Quick"] and s.chosen == "Quick" and sets.value("hunt") == 60.0, "deleted: the one in use stays in use")
	check(s.delete("Quick") and s.chosen == "Standard" and sets.changed() == 0, "the one in use deleted: Standard")
	check(s.undo() and s.chosen == "Quick" and sets.value("hunt") == 60.0 and s.names() == ["Standard", "Quick"], "...taken back")
	for i in HostSets.MOST + 5:
		s.save("Set %d" % i)
	check(s.kept.size() == HostSets.MOST and s.save("One more") != "" and s.save("Set 3") == "", "%d at most (\"%s\")" % [HostSets.MOST, s.save("One more")])
	for n in s.names():
		s.delete(n)
	check(not s.choose("Set 3") and s.names() == ["Standard"], "all gone")


func _rotations() -> void:
	var m = sets.maps
	var maps: Array = main.MapData.BUILT_IN
	check(m.names() == [HostSets.ALL_MAPS] and not m.unsaved(), "at first there are all of the game's maps")
	var pot: int = main.maps_in_the_pot().size()
	main._settings.set_value("maps", "rotation", {"out": [maps[2], maps[1]], "in": []})   # (as the realm map does it)
	check(m.unsaved() and m.save("Friday maps") == "" and m.names() == [HostSets.ALL_MAPS, "Friday maps"] and main.maps_in_the_pot().size() == pot - 2, "two taken out, and saved")
	main._settings.set_value("maps", "rotation", {"out": [maps[1], maps[2]], "in": []})
	check(not m.unsaved(), "the same two in another order: the same rotation")
	check(m.choose(HostSets.ALL_MAPS) and main.maps_in_the_pot().size() == pot, "all of them again")
	check(m.choose("Friday maps") and main.maps_in_the_pot().size() == pot - 2, "...and Friday's")
	check(m.delete("Friday maps") and main.maps_in_the_pot().size() == pot and m.undo() and main.maps_in_the_pot().size() == pot - 2, "deleted, and taken back")


# Kept, and there again the next time.
func _files() -> void:
	sets.to_standard()
	sets.change("gravity", 0.6)
	sets.change("angels", 2)
	sets.change("idle", 300.0)
	sets.change("fly", false)
	sets.rules.save("One")
	sets.to_standard()
	sets.change("hunt", 300.0)
	sets.rules.save("Two")
	sets.change("hide", 45.0)
	main.room_password = "open sesame"
	var live: Dictionary = main.house_now()
	again()
	check(sets.rules.names() == ["Standard", "One", "Two"] and sets.rules.chosen == "Two" and main.house_now() == live and sets.rules.unsaved(), "both sets, the one chosen and what was changed since are there the next time")
	check(sets.maps.names() == [HostSets.ALL_MAPS, "Friday maps"] and sets.maps.chosen == "Friday maps" and not sets.maps.unsaved(), "...the rotations too")
	check(main.room_password == "open sesame", "...and the room's password")
	sets.rules.choose("One")
	again()
	check(sets.value("gravity") == 0.6 and sets.value("angels") == 2 and sets.value("idle") == 300.0 and not sets.value("fly") and sets.changed() == 4, "chosen, and read again: rules, angels, times and skills")
	again()
	again()
	check(sets.rules.names() == ["Standard", "One", "Two"] and sets.changed() == 4, "...however often")


# Settings of versions up to v0.21.1.
func _older() -> void:
	main._settings = ConfigFile.new()
	again(ConfigFile.new())
	check(sets.rules.names() == ["Standard"] and sets.changed() == 0 and sets.maps.names().size() == 1 and main.room_password == "", "an empty file: all standard")
	again(older())
	check(sets.rules.names() == ["Standard"] and sets.changed() == 0 and sets.rules.chosen == "Standard", "an older file, nothing changed in it: Standard, and no set of rules out of nowhere")
	again(older({"gravity": 0.5, "powerups": {"heal": false}}, true))
	check(sets.rules.names() == ["Standard", "My rules"] and sets.rules.chosen == "My rules" and sets.value("gravity") == 0.5 and not sets.value("heal") and sets.changed() == 2 and not sets.rules.unsaved(), "its Custom rules, in use: a set of their own, chosen")
	again()
	check(sets.rules.names() == ["Standard", "My rules"] and sets.value("gravity") == 0.5, "...and the next time the same")
	again(older({"gravity": 0.5}, false))
	check(sets.rules.names() == ["Standard", "My rules"] and sets.rules.chosen == "Standard" and sets.changed() == 0 and sets.changed("My rules") == 1, "Custom rules that weren't in use: kept, not chosen")
	again(older({}, false, {"auto_next": false, "auto_secs": 60}))
	check(sets.rules.chosen == "My times" and not sets.value("auto_next") and sets.value("auto_secs") == 60.0, "only the countdown was changed: kept too")
	again(older({"gravity": 0.5}, true, {"auto_secs": 60}))
	check(sets.rules.names() == ["Standard", "My rules"] and not sets.rules.unsaved() and sets.changed() == 2, "...with rules of their own: one set for both")
	again(older({"gravity": 0.5}, false, {"auto_secs": 60}))
	check(sets.rules.names() == ["Standard", "My rules", "My times"] and sets.rules.chosen == "My times" and sets.changed() == 1, "...or one for each")
	again(older({}, false, {"rotation": {"out": [main.MapData.BUILT_IN[3]], "in": ["user://maps/mine.json"]}}))
	check(sets.maps.names() == [HostSets.ALL_MAPS, "My maps"] and sets.maps.chosen == "My maps" and not sets.maps.unsaved(), "their rotation: a saved one")
	var cfg := ConfigFile.new()
	cfg.set_value("options", "hellfire_splashes", 5)
	again(cfg)
	check(sets.rules.names() == ["Standard", "My rules"] and sets.rules.holds("My rules") == {"rules": {"splashes": 5}}, "older still: how many pools Hellfire makes was a setting of its own")

	# What we write, an older version can read; and what it changes there comes back with us.
	again(ConfigFile.new())
	sets.change("gravity", 0.6)
	sets.change("angels", 4)
	sets.change("fear", false)
	sets.rules.save("Ours")
	main._save_settings()
	var there: Dictionary = JSON.parse_string(main._settings.get_value("rules", "custom"))
	check(main._settings.get_value("rules", "use_custom") == true and there["gravity"] == 0.6 and HostSets.WAS_STANDARD.keys().all(func(k): return there.has(k)) and there["powerups"].size() == 8, "an older version finds its rules where they always were")
	for k in ["angels", "skills_off"]:   # (it knows neither, and drops them when it saves)
		there.erase(k)
	main._settings.set_value("rules", "custom", JSON.stringify(there))
	again(main._settings)
	check(sets.value("angels") == 4 and not sets.value("fear") and not sets.rules.unsaved(), "an older version was started and nothing changed there: all as it was")
	there["gravity"] = 1.5
	main._settings.set_value("rules", "custom", JSON.stringify(there))
	main._settings.set_value("host", "auto_secs", 90)
	again(main._settings)
	check(sets.value("gravity") == 1.5 and sets.value("auto_secs") == 90.0 and sets.value("angels") == 4 and sets.rules.unsaved() and sets.rules.holds("Ours")["rules"]["gravity"] == 0.6, "...changed there: that counts, and the saved set is still what it was")
	main._save_settings()
	main._settings.set_value("rules", "use_custom", false)
	again(main._settings)
	check(sets.value("gravity") == 1.0 and sets.value("angels") == 4, "...switched to Standard there")


# A standard that moves in a later version (here: angel damage, and the size of demons).
func _moved() -> void:
	var then := HostSets.old_standard()
	check(HostSets.WAS_STANDARD.size() == 119 and then["demon_size"] == 1.1, "the standard of v0.21.1 is written down, but for the skill that is out since (%d rules)" % HostSets.WAS_STANDARD.size())
	var later := GameRules.standard()
	later["damage"] = 0.75
	later["demon_size"] = 1.2
	# (as from_older does it, with the later standard in the game's place)
	var touched := HostSets.rule_changes(JSON.parse_string(JSON.stringify(then)), then)
	check(touched.is_empty() and HostSets.rule_changes(touched, later).is_empty() and GameRules.clean(touched, later) == later, "an old file with all of the old standard in it: nothing changed, and the new standard counts")
	check(HostSets.from_older(JSON.stringify(then)).is_empty(), "...so says the game")
	touched = HostSets.rule_changes({"damage": 1.0, "gravity": 0.5}, then)
	check(touched == {"gravity": 0.5} and GameRules.clean(touched, later)["damage"] == 0.75, "...one rule changed: only that one is")
	check(HostSets.rule_changes({"damage": 1.5}, then) == {"damage": 1.5}, "...the one that moved, changed by the player: stays theirs")
	# A set of today, read once the standard has moved.
	var usual := HostSets.standard()
	var moved := usual.duplicate(true)
	moved["rules"] = later
	moved["hunt"] = 150.0
	var kept := HostSets.changes(HostSets.whole({"rules": {"gravity": 0.6}}))
	check(HostSets.whole(kept, moved)["rules"]["damage"] == 0.75 and HostSets.whole(kept, moved)["hunt"] == 150.0 and HostSets.changes(HostSets.whole(kept, moved), moved) == kept, "a set saved today holds one change and keeps to it: the rest goes along with the standard")
	kept = HostSets.changes(HostSets.whole({"rules": {"damage": 1.0}}, moved), moved)
	check(kept == {"rules": {"damage": 1.0}}, "...and the old value, picked by hand after that, is a change")
	# (a version that has moved writes for an older one: only what was changed differs there)
	check(HostSets.for_older({"gravity": 0.6})["damage"] == 1.0 and HostSets.for_older({"gravity": 0.6})["gravity"] == 0.6, "an older version is given its own standard to read")


# Files that hold anything at all.
func _strange() -> void:
	errors.seen.clear()
	var odd := [null, 5, -1.5, NAN, INF, "", "{", "[1, 2", "nonsense", "null", "5", "[]", "[{}]", "{}", {}, [], {"a": 1}, {5: 6}, {"Standard": {"hunt": 60}}, true, Vector3.ONE, Color.RED,
			"{\"Standard\": {\"hunt\": 60}, \"\": 3, \"x\": 4, \"y\": [], \"X\": {}}", "{\"rules\": 7, \"hunt\": \"lots\", \"idle\": [], \"auto_secs\": {}}",
			"{\"rules\": {\"gravity\": \"up\", \"powerups\": 5, \"skills_off\": [1], \"angels\": 1e99, \"weather\": -7}, \"hide\": -1e300}"]
	var where := [["rules", "custom"], ["rules", "use_custom"], ["host", "live"], ["host", "rule_sets"], ["host", "rule_set"], ["host", "auto_next"], ["host", "auto_secs"], ["host", "password"],
			["maps", "rotation"], ["maps", "rotations"], ["maps", "rotation_name"], ["options", "hellfire_splashes"]]
	var bad := []
	var tries := 0
	for w: Array in where:
		for v in odd:
			for full in [true, false]:   # (into a file that is otherwise whole, and into an empty one)
				var cfg := ConfigFile.new()
				if full:
					cfg = older({"gravity": 0.5}, true, {"rotation": {"out": [], "in": ["a"]}})
					cfg.set_value("host", "live", "{\"hunt\": 240}")
					cfg.set_value("host", "rule_sets", "{\"Mine\": {\"hunt\": 240}}")
				if v != null:
					cfg.set_value(w[0], w[1], v)
				tries += 1
				sets.rules.chosen = "?"
				sets.load_from(cfg)
				var h: Dictionary = main.house_now()
				var ok: bool = h == HostSets.whole(h) and sets.rules.chosen in sets.rules.names() and sets.maps.chosen in sets.maps.names() and main.room_password is String \
						and sets.rules.names().count("Standard") == 1 and main.maps_in_the_pot().size() >= MapVote.FEWEST and main.active_rules() == GameRules.clean(main.active_rules())
				sets.save_to(cfg)
				if not ok:
					bad.append([w, v, full])
	check(bad.is_empty() and errors.seen.is_empty(), "%d strange files are read without an error, and the game has whole rules after each %s %s" % [tries, bad.slice(0, 3), errors.seen.slice(0, 2)])
	check(GameRules.clean({"gravity": NAN, "damage": INF, "angels": -INF}) == GameRules.standard(), "a number that is none counts as nothing")
	# The whole game started on one like that.
	var cfg := ConfigFile.new()
	for w: Array in where:
		cfg.set_value(w[0], w[1], [w])
	cfg.set_value("host", "next_map", {"a": 1})
	cfg.set_value("player", "name", "Abe")
	check(cfg.save(main.SETTINGS_PATH) == OK, "(such a file)") if cfg.save(main.SETTINGS_PATH) != OK else null
	main._settings = ConfigFile.new()
	main._load_settings()
	check(main._settings_loaded and main.my_name == "Abe" and errors.seen.is_empty(), "the game reads all of its settings past it %s" % [errors.seen.slice(0, 2)])


func _words() -> void:
	sets.to_standard()
	check(HostSets.in_words(main.house_now()).is_empty(), "nothing is different in a standard room")
	for t: Array in [
			[{"hunt": 240}, "Exorcising time 4:00 instead of 3:00"], [{"hide": 45}, "Hiding time 0:45 instead of 0:30"], [{"hide": 0}, "No hiding time, instead of 0:30"],
			[{"idle": 120}, "Angels who do nothing for 2:00 are kicked"], [{"auto_next": false}, "The next round starts when the host says so"],
			[{"auto_secs": 60}, "The next round starts after 60 s instead of 30"], [{"next_map": MapVote.PICK}, "The host picks the next map"], [{"next_map": MapVote.SURPRISE}, "The next map is a surprise"],
			[{"rules": {"angels": 1}}, "1 angel at the start"], [{"rules": {"angels": 3}}, "3 angels at the start"], [{"rules": {"demon_speed": 1.2}}, "Demon speed 7.8 m/s instead of 6.5 m/s"],
			[{"rules": {"weather": 5}}, "Weather: Rain"], [{"rules": {"fire_drain": true}}, "%s on instead of off" % GameRules.name_of("fire_drain")], [{"rules": {"still_taunt": 60}}, "%s 60 s instead of 30 s" % GameRules.name_of("still_taunt")],
			[{"rules": {"powerups": {"heal": false, "sense": false}}}, "Power-ups that don't turn up: Cherub Sense, Unholy Mending"], [{"rules": {"skills_off": {"fire": true, "dash": true}}}, "Skills that are off: Flying Dash, Hellfire"]]:
		var said := HostSets.in_words(HostSets.told(t[0]))
		check(said == PackedStringArray([t[1]]), "%s: \"%s\"" % [t[0], "\", \"".join(said)])
	var wild := {"rules": {}}
	for k in GameRules.RULES:
		wild["rules"][k] = false if GameRules.is_check(k) and GameRules.RULES[k][6] else true if GameRules.is_check(k) else 1 if GameRules.is_choice(k) else GameRules.RULES[k][3 if GameRules.RULES[k][4] == GameRules.RULES[k][6] else 4]
	var lines := HostSets.in_words(HostSets.told(wild))
	check(lines.size() == GameRules.RULES.size() and Array(lines).all(func(l): return l.length() < 110 and not "..." in l), "every rule has a line of its own (%d, the longest %d letters)" % [lines.size(), Array(lines).map(func(l): return l.length()).max()])
