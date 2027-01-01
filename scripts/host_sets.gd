# What a host keeps for the rooms they open (Dec 28): several sets of rules by name, several map rotations by name, and the room's
# password; and "What's different here?", the same rules in plain words for whoever joins.
#
# A "house" is everything one room plays by: {"rules": as GameRules.clean gives them, "hide", "hunt", "idle", "auto_next", "auto_secs"}.
# main.house_now() and main.use_house() are the live one. Kept, and sent, is only what is NOT standard (`changes`; `whole` fills in the
# rest). So a set from today still means the same once a standard has moved, and "nothing changed" stays that.
#
# main.host_sets.rules and main.host_sets.maps are the two shelves of saved ones (Shelf). What is in use is a copy: changing it leaves the
# saved one as it was (`unsaved()`) until it is saved again. `undo()` brings back what the last click replaced.
#
# In the settings file: [host] live (what is in use), rule_sets, rule_set (its name), password; [maps] rotations, rotation_name. What every
# version up to v0.21.1 reads is written as before: [rules] custom and use_custom, [host] auto_next and auto_secs, [maps] rotation. Such
# a version may well be started in between, so what it has changed there is taken over the next time.
# Whatever the file holds, reading it never stops the game: what makes no sense is as if it weren't there.
extends RefCounted

const GameRules = preload("res://scripts/game_rules.gd")
const MapVote = preload("res://scripts/map_vote.gd")
const Moderation = preload("res://scripts/moderation.gd")
const PowerUps = preload("res://scripts/powerups.gd")
const Skills = preload("res://scripts/skills.gd")

const STANDARD := "Standard"
const ALL_MAPS := "All official maps"
const MOST := 20          # of each kind (a first guess, as is the length of a name)
const LONG := 24
# [standard, least, most] in seconds. (The limits are first guesses; those of auto_secs are net_game.gd's.)
const TIMES := {"hide": [30.0, 0.0, 300.0], "hunt": [180.0, 30.0, 1800.0], "idle": [0.0, 0.0, 3600.0], "auto_secs": [30.0, 10.0, 120.0]}

# The standard rules of v0.21.1. Every version up to that one saved all of its 120 values, changed or not: one that is as it was
# standard then was never touched. DON'T bring these up to date.
const WAS_STANDARD := {
	"gravity": 1.0, "weather": 0, "time": 0, "cycle": 0, "blast": 1.0, "brush": 1.0, "knock": 1.0, "lean_on": true, "lean_helps": 3, "lean_boost": 1.0,
	"lean_sky": true, "set_bonuses": true, "demon_health": 1.0, "demon_size": 1.1, "demon_speed": 1.0, "demon_jump": 1.0, "demon_sprint": 1.0,
	"hatred_regen": 1.0, "fly_drain": 1.0, "fly_sprint": 3.0, "fly_lift": 1.0, "fly_rise": 1.0, "demon_pitch": 1.0, "still_taunt": 30.0, "damage": 1.0,
	"blessing_damage": 1.0, "throw_cost": 1.0, "throw_regen": 1.0, "throw_speed": 1.0, "throw_drop": 1.0, "angel_speed": 1.0, "angel_jump": 1.0,
	"angel_sprint": 1.0, "angel_size": 1.0, "angel_pitch": 1.0, "cd_dash": 1.0, "dash_speed": 1.0, "dash_damage": 1.0, "dash_push": 1.0,
	"cd_cherub": 1.0, "cherub_radius": 1.0, "cherub_time": 1.0, "cd_vacuum": 1.0, "vacuum_radius": 1.0, "vacuum_time": 1.0, "vacuum_pull": 1.0,
	"vacuum_drain": 1.0, "vacuum_lock": 1.0, "cd_leap": 1.0, "leap_jump": 1.0, "stomp_min_drop": 3.0, "stomp_damage": 1.0, "stomp_damage_grow": 1.0,
	"stomp_radius": 1.0, "stomp_radius_grow": 1.0, "stomp_props": 1.0, "stomp_props_grow": 1.0, "stomp_sound": 1.0, "stomp_sound_grow": 1.0,
	"stomp_push": 1.0, "stomp_stun": 1.0, "cd_scripture": 1.0, "scripture_damage": 1.0, "smite_damage": 1.0, "smite_radius": 1.0, "smite_lock": 1.0,
	"cd_word": 1.0, "word_range": 1.0, "word_stun": 1.0, "cd_kick": 1.0, "kick_damage": 1.0, "kick_push": 1.0, "cd_neutralize": 1.0,
	"neutralize_range": 1.0, "neutralize_exhaust": 1.0, "melee_damage": 1.0, "cd_minion": 1.0, "hc_minion": 1.0, "minion_time": 1.0,
	"minion_health": 1.0, "cd_teleport": 1.0, "hc_teleport": 1.0, "teleport_range": 1.0, "cd_fire": 1.0, "hc_fire": 1.0, "fire_radius": 1.0,
	"fire_time": 1.0, "splashes": 3, "splash_size": 1.0, "splash_time": 1.0, "fire_linger": 1.0, "fire_slow": 1.0, "fire_hatred": 1.0,
	"fire_drain": false, "fire_drain_rate": 1.0, "cd_fear": 1.0, "hc_fear": 1.0, "fear_radius": 1.0, "fear_time": 1.0, "cd_pour": 1.0, "hc_pour": 1.0,
	"pour_time": 1.0, "pour_size": 1.0, "pour_life": 1.0, "scald_time": 1.0, "scald_slow": 1.0, "cd_powder": 1.0, "hc_powder": 1.0, "powder_size": 1.0,
	"powder_life": 1.0, "blind_hold": 1.0, "blind_fade": 1.0, "cd_possess": 1.0, "pu_rate": 1.0, "pu_life": 1.0, "pu_time": 1.0, "surge_strength": 1.0,
	"heal_amount": 1.0, "vanish_time": 1.0, "burst_radius": 1.0,
}

var main              # main.gd: house_now, use_house, _settings, _save_settings, room_password
var rules: Shelf      # the saved sets of rules: names(), chosen, choose(), save(), delete(), rename(), unsaved(), undo()
var maps: Shelf       # the saved rotations: the same


func _init(m = null) -> void:
	main = m
	rules = Shelf.new(STANDARD, _live_rules, _use_rules, _tidy_rules, _keep)
	maps = Shelf.new(ALL_MAPS, _live_maps, _use_maps, _tidy_maps, _keep)


# ---------------------------------------------------------------- a shelf of saved ones

class Shelf:
	var standard := ""            # the first one: always there, never changed
	var chosen := ""
	var kept := {}                # name -> what it holds
	var _live: Callable           # -> what is in use
	var _use: Callable            # (what) from now on
	var _tidy: Callable           # anything -> something that can be kept
	var _keep: Callable           # write it all down
	var _before := {}

	func _init(first: String, live: Callable, use: Callable, tidy: Callable, keep: Callable) -> void:
		standard = first
		chosen = first
		_live = live
		_use = use
		_tidy = tidy
		_keep = keep

	func names() -> Array:
		return [standard] + kept.keys()

	func has(name: String) -> bool:
		return _like(name) != ""

	# What one holds. (A copy.)
	func holds(name: String) -> Dictionary:
		return _tidy.call(kept.get(name, {}))

	# Is what is in use something else than the chosen one holds?
	func unsaved() -> bool:
		return _live.call() != holds(chosen)

	func choose(name: String) -> bool:
		if not name in names():
			return false
		_remember()
		chosen = name
		_use.call(holds(name))
		_keep.call()
		return true

	# What is in use, under this name. One of the same name is written over (ask first: has). -> "", or what to tell the player.
	func save(name: String) -> String:
		name = clean_name(name)
		var there := _like(name)
		var no := _refused(name, there)
		if no == "" and there == "" and kept.size() >= MOST:
			no = "You have %d saved already. Delete one first." % MOST
		if no != "":
			return no
		_remember()
		chosen = there if there != "" else name
		kept[chosen] = _tidy.call(_live.call())
		_keep.call()
		return ""

	func delete(name: String) -> bool:
		if not kept.has(name):
			return false
		_remember()
		kept.erase(name)
		if chosen == name:
			chosen = standard
			_use.call(holds(standard))
		_keep.call()
		return true

	func rename(from: String, to: String) -> String:
		to = clean_name(to)
		var there := _like(to)
		var no := _refused(to, there)
		if not kept.has(from):
			no = "That one is gone."
		elif no == "" and there != "" and there != from:
			no = "There is a \"%s\" already." % there
		if no != "" or to == from:
			return no
		_remember()
		var was := kept
		kept = {}
		for k in was:   # (it keeps its place)
			kept[to if k == from else k] = was[k]
		if chosen == from:
			chosen = to
		_keep.call()
		return ""

	# The last choose, save, delete or rename taken back.
	func undo() -> bool:
		if _before.is_empty():
			return false
		kept = _before["kept"]
		chosen = _before["chosen"]
		_use.call(_before["live"])
		_before = {}
		_keep.call()
		return true

	func _remember() -> void:
		_before = {"kept": kept.duplicate(true), "chosen": chosen, "live": _live.call()}

	func _refused(name: String, there: String) -> String:
		if name == "":
			return "It needs a name."
		return "\"%s\" always stays as it is. Try another name." % standard if there == standard else ""

	# The one of that name, whatever its capitals.
	func _like(name: String) -> String:
		for n: String in names():
			if n.to_lower() == name.strip_edges().to_lower():
				return n
		return ""

	func write() -> String:
		return JSON.stringify(kept, "", false)   # (in the order they were saved)

	func read(text, name) -> void:
		kept = {}
		var d = parsed(text)
		if d is Dictionary:
			for k in d:
				var called := clean_name(k) if k is String else ""
				if called != "" and _like(called) == "" and kept.size() < MOST:
					kept[called] = _tidy.call(d[k])
		chosen = name if name is String and name in names() else standard
		_before = {}

	static func clean_name(name: String) -> String:
		return Moderation.clean_text(name, LONG).strip_edges()

	# What a text of JSON holds; null if it is none. (JSON.parse_string writes an error in the log.)
	static func parsed(text):
		if text is Dictionary:
			return text
		var j := JSON.new()
		return j.data if text is String and j.parse(text) == OK else null


# ---------------------------------------------------------------- a house, and what of it isn't standard

static func standard() -> Dictionary:
	return {"rules": GameRules.standard(), "hide": TIMES["hide"][0], "hunt": TIMES["hunt"][0], "idle": TIMES["idle"][0],
			"auto_next": true, "auto_secs": TIMES["auto_secs"][0]}


# {} for a house that is all standard; else {"rules": {...}, "hunt": 240.0, ...} with only what is different.
static func changes(house: Dictionary, usual := standard()) -> Dictionary:
	house = whole(house, usual)
	var out := {}
	var changed := rule_changes(house["rules"], usual["rules"])
	if not changed.is_empty():
		out["rules"] = changed
	for k in usual:
		if k != "rules" and house[k] != usual[k]:
			out[k] = house[k]
	return out


# ...and back. Takes anything, from a file or the network.
static func whole(d, usual := standard()) -> Dictionary:
	var out := usual.duplicate(true)
	if not d is Dictionary:
		return out
	out["rules"] = GameRules.clean(d.get("rules"), usual["rules"])
	for k in TIMES:
		out[k] = clampf(number(d.get(k), usual[k]), TIMES[k][1], TIMES[k][2])
	out["auto_next"] = yes(d.get("auto_next"), usual["auto_next"])
	return out


static func rule_changes(from, usual := GameRules.standard()) -> Dictionary:
	var d := GameRules.clean(from, usual)
	var out := {}
	for k in d:
		if d[k] is Dictionary:
			var part := {}
			for id in d[k]:
				if d[k][id] != usual[k].get(id):
					part[id] = d[k][id]
			if not part.is_empty():
				out[k] = part
		elif d[k] != usual[k]:
			out[k] = d[k]
	return out


# How many things aren't standard, in what `changes` gives.
static func count(changed: Dictionary) -> int:
	var n := changed.size()
	for v in changed.values():
		if v is Dictionary:
			n += count(v) - 1
	return n


static func number(v, otherwise: float) -> float:
	return float(v) if typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(v) else otherwise


static func yes(v, otherwise: bool) -> bool:
	return v if v is bool else float(v) != 0.0 if v is int or v is float else otherwise


# ---------------------------------------------------------------- the one in use

func _live_rules() -> Dictionary:
	return changes(main.house_now())


func _use_rules(d: Dictionary) -> void:
	main.use_house(whole(d))


static func _tidy_rules(d) -> Dictionary:
	return changes(whole(d))


func _live_maps() -> Dictionary:
	return _tidy_maps(main._settings.get_value("maps", "rotation", {}))


func _use_maps(d: Dictionary) -> void:
	main._settings.set_value("maps", "rotation", {"out": d.get("out", []), "in": d.get("in", [])})


# (In order, and each once: two that let in the same maps are the same. {}: all of the game's own.)
static func _tidy_maps(d) -> Dictionary:
	var r := MapVote.clean_rotation(d)
	var out := {}
	for k in r:
		var list := []
		for p in r[k]:
			if not p in list:
				list.append(p)
		list.sort()
		if not list.is_empty():
			out[k] = list
	return out


func _keep() -> void:
	main._save_settings()


# One thing in the house in use (or in `h`): a rule ("gravity"), a time ("hunt", in seconds; "auto_next", true or false), a power-up or a
# skill (true: it is on).
func value(what: String, h: Dictionary = main.house_now()):
	if what in GameRules.SKILL_IDS:
		return GameRules.skill_on(what, h["rules"])
	return h[what] if h.has(what) else h["rules"]["powerups"][what] if what in GameRules.POWERUP_KINDS else h["rules"].get(what)


# (False: that is nothing a host can set.)
func change(what: String, to) -> bool:
	return change_all({what: to})


# Several at once: {what: to}. `keep` false: not written down yet (a button is held: the last one is).
func change_all(of: Dictionary, keep := true) -> bool:
	var h: Dictionary = main.house_now()
	for what in of:
		if not _put(h, what, of[what]):
			return false
	main.use_house(whole(h))
	if keep:
		_keep()
	return true


static func _put(h: Dictionary, what: String, to) -> bool:
	if what in GameRules.SKILL_IDS:
		h["rules"]["skills_off"].erase(what)
		if not yes(to, true):
			h["rules"]["skills_off"][what] = true
	elif what in GameRules.POWERUP_KINDS:
		h["rules"]["powerups"][what] = yes(to, true)
	elif GameRules.RULES.has(what):
		h["rules"][what] = to
	elif what == "auto_next" or TIMES.has(what):
		h[what] = to
	else:
		return false
	return true


# A map (as MapData.list_maps has it) into the rotation in use, or out of it. `all`: the whole list. False: too few would be left to
# choose from.
func put_map(e: Dictionary, in_it: bool, all: Array) -> bool:
	var r := MapVote.clean_rotation(main._settings.get_value("maps", "rotation", {}))
	if in_it == MapVote.in_pot(e, r):
		return true
	if not in_it and all.filter(MapVote.in_pot.bind(r)).size() <= MapVote.FEWEST:
		return false
	var list: Array = r["out" if MapVote.in_pot(e, {}) else "in"]   # (what is in by itself is written down when it is out, the others when they are in)
	if e["path"] in list:
		list.erase(e["path"])
	else:
		list.append(e["path"])
	_use_maps(_tidy_maps(r))
	_keep()
	return true


# How many things aren't standard: in what is in use, or in a saved set.
func changed(name := "") -> int:
	return count(rules.holds(name) if name != "" else _live_rules())


# A page back to standard: one of GameRules.TABS (its skills and power-ups come back on with it), or "times"; "": everything.
func to_standard(tab := "") -> void:
	var h: Dictionary = main.house_now()
	var usual := standard()
	for k in GameRules.RULES:
		if tab in ["", GameRules.RULES[k][0]]:
			h["rules"][k] = usual["rules"][k]
	if tab in ["", "powerups"]:
		h["rules"]["powerups"] = usual["rules"]["powerups"]
	for id in GameRules.SKILL_IDS:
		if tab in ["", "skills" if Skills.SKILLS[id]["team"] == "angel" else "dskills"]:
			h["rules"]["skills_off"].erase(id)
	if tab in ["", "times"]:
		h.merge({"hide": usual["hide"], "hunt": usual["hunt"], "idle": usual["idle"], "auto_next": usual["auto_next"], "auto_secs": usual["auto_secs"]}, true)
	main.use_house(h)
	main._save_settings()


# ---------------------------------------------------------------- the settings file

static func old_standard() -> Dictionary:
	var d := GameRules.standard()   # (a rule that came later has no other)
	for k in WAS_STANDARD:
		if d.has(k):
			d[k] = WAS_STANDARD[k]
	return d


# The rules a version up to v0.21.1 has saved: what of them the player had changed, as a set of today.
static func from_older(text) -> Dictionary:
	var theirs := rule_changes(Shelf.parsed(text), old_standard())
	return rule_changes(theirs)


# ...and what such a version is to read: the same changes on top of its own standard.
static func for_older(changed: Dictionary) -> Dictionary:
	return GameRules.clean(changed, old_standard())


# (only what an older version knows of, so as to tell whether it has changed something)
static func _as_older(d) -> Dictionary:
	var out := rule_changes(d, old_standard())
	for k in out.keys():
		if not WAS_STANDARD.has(k) and k != "powerups":
			out.erase(k)
	return out


func load_from(cfg: ConfigFile) -> void:
	var custom = Shelf.parsed(cfg.get_value("rules", "custom", ""))
	var theirs := from_older(custom)
	if cfg.has_section_key("options", "hellfire_splashes") and not cfg.has_section_key("rules", "custom"):   # (it was a Settings option once)
		theirs = rule_changes({"splashes": cfg.get_value("options", "hellfire_splashes")})
	var uses := yes(cfg.get_value("rules", "use_custom", false), false)
	var times := changes(whole({"auto_next": cfg.get_value("host", "auto_next", ""), "auto_secs": cfg.get_value("host", "auto_secs", "")}))
	var live := {}
	if cfg.has_section_key("host", "live"):
		rules.read(cfg.get_value("host", "rule_sets", ""), cfg.get_value("host", "rule_set", ""))
		live = _tidy_rules(Shelf.parsed(cfg.get_value("host", "live")))
		var mine: Dictionary = live.get("rules", {})
		if (_as_older(custom) if uses else {}) != _as_older(for_older(mine)):   # an older version was here since, and changed them
			var r: Dictionary = theirs.duplicate(true) if uses else {}
			for k in mine:
				if not WAS_STANDARD.has(k) and k != "powerups":
					r[k] = mine[k]
			live["rules"] = r
		live.erase("auto_next")
		live.erase("auto_secs")
		live = _tidy_rules(live.merged(times))
	else:   # the first time: nobody loses what they had
		rules.read("", "")
		live = times.duplicate()
		if not theirs.is_empty():
			rules.kept["My rules"] = _tidy_rules(times.merged({"rules": theirs}) if uses else {"rules": theirs})
			if uses:
				live["rules"] = theirs
				rules.chosen = "My rules"
		if not live.is_empty() and rules.chosen == STANDARD:
			rules.kept["My times"] = live.duplicate(true)
			rules.chosen = "My times"
	main.rules_custom = GameRules.clean(theirs)   # (what "Custom" stood for, also while Standard is played)
	main.use_house(whole(live))
	if cfg.has_section_key("maps", "rotations"):
		maps.read(cfg.get_value("maps", "rotations"), cfg.get_value("maps", "rotation_name", ""))
	else:
		maps.read("", "")
		if not _live_maps().is_empty():
			maps.kept["My maps"] = _live_maps()
			maps.chosen = "My maps"
	var word = cfg.get_value("host", "password", "")
	main.room_password = word if word is String else ""


func save_to(cfg: ConfigFile) -> void:
	var h: Dictionary = main.house_now()
	cfg.set_value("host", "live", JSON.stringify(changes(h)))
	cfg.set_value("host", "rule_sets", rules.write())
	cfg.set_value("host", "rule_set", rules.chosen)
	cfg.set_value("host", "auto_next", h["auto_next"])
	cfg.set_value("host", "auto_secs", int(h["auto_secs"]))
	cfg.set_value("host", "password", main.room_password)
	cfg.set_value("rules", "custom", JSON.stringify(for_older(rule_changes(main.rules_custom))))
	cfg.set_value("rules", "use_custom", main.rules_use_custom)
	cfg.set_value("maps", "rotations", maps.write())
	cfg.set_value("maps", "rotation_name", maps.chosen)


# ---------------------------------------------------------------- "What's different here?"

# What a guest makes of what the host's game says: a whole house, and how the next map is chosen (MapVote.PICK, VOTE, SURPRISE).
static func told(d) -> Dictionary:
	var out := whole(d)
	out["next_map"] = clampi(int(number(d.get("next_map") if d is Dictionary else null, MapVote.VOTE)), 0, MapVote.SURPRISE)
	return out


# What isn't standard in a house, a short line for each. Nothing: all of it is.
static func in_words(house: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var usual := standard()
	var d := changes(house)
	if d.has("hunt"):
		out.append("Exorcising time %s instead of %s" % [clock(d["hunt"]), clock(usual["hunt"])])
	if d.has("hide"):
		out.append("Hiding time %s instead of %s" % [clock(d["hide"]), clock(usual["hide"])] if d["hide"] > 0.0 else "No hiding time, instead of %s" % clock(usual["hide"]))
	var r: Dictionary = d.get("rules", {})
	for k in r:
		if k == "angels":
			out.append("%d angel%s at the start" % [r[k], "" if r[k] == 1 else "s"])
		elif k == "skills_off":
			out.append("Skills that are off: " + ", ".join(r[k].keys().map(func(id): return Skills.label(id))))
		elif k == "powerups":
			out.append("Power-ups that don't turn up: " + ", ".join(r[k].keys().map(func(p): return PowerUps.LABELS[p])))
		elif GameRules.is_choice(k):
			out.append("%s: %s" % [GameRules.name_of(k), GameRules.show_value(k, r[k])])
		else:
			out.append("%s %s instead of %s" % [GameRules.name_of(k), _short(k, r[k]), _short(k, usual["rules"][k])])
	if d.has("idle"):
		out.append("Angels who do nothing for %s are kicked" % clock(d["idle"]))
	if d.has("auto_next"):
		out.append("The next round starts when the host says so")
	elif d.has("auto_secs"):
		out.append("The next round starts after %d s instead of %d" % [d["auto_secs"], usual["auto_secs"]])
	match house.get("next_map", MapVote.VOTE):
		MapVote.PICK: out.append("The host picks the next map")
		MapVote.SURPRISE: out.append("The next map is a surprise")
	return out


static func clock(secs: float) -> String:
	return "%d:%02d" % [int(secs) / 60, int(secs) % 60]


static func _short(k: String, v) -> String:   # (x1, not x1.0)
	return GameRules.show_value(k, int(v) if v is float and v == floorf(v) else v)
