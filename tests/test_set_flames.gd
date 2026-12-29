# A set brings its own blessing or flame wherever it is picked (Dec 26: the shrine put an older flame on The Griefer, and
# the owner-only set never brought its own, so its aura was missing): the Wardrobe's Sets tab, the shrine, the saved looks,
# a random look each round and a full outfit swap all say the same. Without the flame, nothing is different from before.
#   godot --headless -s res://tests/test_set_flames.gd
#   ... -- --seen     only what is seen on the cards (nothing newer than the cards themselves is asked: it runs on older code)
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Cards = preload("res://tests/card_checks.gd")
const SaraSet = preload("res://scripts/sara/sara_set.gd")
const Progress = preload("res://scripts/progress.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const SetAuras = preload("res://scripts/set_auras.gd")
const SetBonuses = preload("res://scripts/set_bonuses.gd")
const LookBackups = preload("res://scripts/look_backups.gd")

const GRIEFER := "TheoDemon"
const OTHER := {"angel": "feather", "demon": "crimson"}   # a flame no set calls its own: what is worn before a pick

var _u = load("res://scripts/unlocks.gd")   # (its newer functions, asked for as the test runs)
var failures := 0
var off_frame := []   # shrine cards whose picture reaches over their frame
var main


func _initialize() -> void:
	seed(20261226)
	main = load("res://main.tscn").instantiate()
	get_root().add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	while not main.booted:
		await process_frame
	SaraSet.force_owned = true
	_every_set()
	_old_looks()
	check(off_frame.is_empty(), "at the shrine, no card's picture reaches over its frame %s" % [off_frame.slice(0, 4)])
	if not "--seen" in OS.get_cmdline_user_args():
		_rules()
		_not_owned()
	SaraSet.force_owned = null
	Unlocks.force_all = null
	print("test_set_flames: %d failure(s)" % failures)
	(load("res://scripts/bg_tasks.gd")).finish_all()
	quit(1 if failures > 0 else 0)


func whole(role: String, who: String, trail: String) -> Dictionary:
	for m in Characters.matching_sets(role):
		if str(m[1]["head"]) == who:
			var o := Characters.clean_outfit(m[1], role)
			o["trail"] = trail
			return o
	return {}


# What each card at the shrine puts on: [[its name, the look], ...] (the first, "Keep this", left out).
func at_the_shrine(role: String, saved: Array) -> Array:
	main.role = role
	main.wardrobe_presets = saved
	main.outfits[role] = Characters.default_outfit(role)
	main.outfits[role]["trail"] = OTHER[role]
	main._fill_shrine_looks()
	for b in main._shrine_look.get_children():
		b.draw.emit()   # (nothing is drawn while the test runs)
	off_frame.append_array(main._shrine_look.get_children().map(func(b): return Cards.wrong(b)).filter(func(x): return x != ""))
	var out := []
	for b in main._shrine_look.get_children().slice(1):
		b.pressed.emit()
		out.append([b.tooltip_text, main._shrine_look_pick])
	return out


# And each card of the Wardrobe's Sets or Saved looks tab.
func in_the_wardrobe(role: String, saved: Array, tab: String) -> Array:
	var w = load("res://scripts/wardrobe.gd").new()
	get_root().add_child(w)
	var worn := {"angel": Characters.default_outfit("angel"), "demon": Characters.default_outfit("demon")}
	worn[role]["trail"] = OTHER[role]
	w.team = role
	w.open(worn, saved)
	w._tabs.current_tab = w.SETS_TAB if tab == "sets" else w.LOOKS_TAB
	w._fill_tab()
	var out := []
	for c in w._grids[tab].get_children():
		if c is Button and c.has_meta("look"):
			out.append([str(c.get_meta("set_name", "")), c.get_meta("look")])
	w.free()
	return out


func _every_set() -> void:
	for role in ["angel", "demon"]:
		var shrine := at_the_shrine(role, [])
		var cards := in_the_wardrobe(role, [], "sets")
		var by_name := {}
		for c in cards:
			by_name[c[0]] = c[1]
		var differ := shrine.filter(func(e): return by_name.get(e[0]) != e[1]).map(func(e): return e[0])
		check(shrine.size() == cards.size() and shrine.size() == Characters.matching_sets(role).size() and differ.is_empty(),
				"%s: all %d sets put on the same at the shrine and in the Wardrobe %s" % [role, shrine.size(), differ])
		var bare := []       # has an aura or a bonus to give and doesn't get it
		var kept := 0
		var brought := 0
		for e in shrine:
			var o: Dictionary = e[1]
			var who: String = Characters.body_piece(str(o["head"]))
			if SetAuras.AURAS.has(who) or SetBonuses.BONUSES.has(who):
				brought += 1
				if (SetAuras.AURAS.has(who) and SetAuras.aura_of(o, role) != who) or (SetBonuses.BONUSES.has(who) and SetBonuses.set_of(o, role) != who):
					bare.append("%s (%s)" % [e[0], o["trail"]])
			elif o["trail"] == OTHER[role]:
				kept += 1
		check(bare.is_empty() and brought > 10, "%s: each of the %d sets with an aura or a team bonus has it as soon as it is picked %s" % [role, brought, bare])
		check(kept > 5, "%s: the sets with nothing of their own leave your blessing or flame alone (%d)" % [role, kept])
		var seen := {}
		for e in shrine:
			seen[Characters.body_piece(str(e[1]["head"]))] = true
		var never := SetAuras.AURAS.keys().filter(func(a): return (a in Characters.tall_names(role) or a == SaraSet.TALL_BODY[role]) and not seen.has(a))
		check(never.is_empty(), "%s: no aura without a set that brings it %s" % [role, never])


# Saved before his flame came (v0.20.2): the whole Griefer with the Green flame.
func _old_looks() -> void:
	var own := "griefer_flame"
	var old := {"name": "Look 1", "team": "demon", "outfit": whole("demon", GRIEFER, "green")}
	var crimson := {"name": "Look 2", "team": "demon", "outfit": whole("demon", GRIEFER, "crimson")}
	var horns := {"name": "Look 3", "team": "demon", "outfit": whole("demon", GRIEFER, "green")}
	horns["outfit"]["crown"] = "horns_goat"
	var saved := [old, crimson, horns]
	var before := str(saved)
	var got := at_the_shrine("demon", saved).slice(0, 3).map(func(e): return e[1]["trail"])
	check(got == [own, "crimson", "green"], "a Griefer saved with his old flame wears his own at the shrine; any other flame, or other horns, stay as saved %s" % [got])
	var there := in_the_wardrobe("demon", saved, "looks").map(func(e): return e[1]["trail"])
	check(there == got, "...and in the Wardrobe's Saved looks %s" % [there])
	main.wardrobe_presets = saved
	var chance: Array = main.wearable_looks("demon").map(func(o): return o["trail"])
	check(chance == got, "...and when chance picks one for the round %s" % [chance])
	check(str(saved) == before, "...and the saved looks themselves are as they were")


func _rules() -> void:
	var own := "griefer_flame"
	# saved since: the Green flame was picked for him on purpose
	var w = load("res://scripts/wardrobe.gd").new()
	get_root().add_child(w)
	w.team = "demon"
	w.open({"angel": Characters.default_outfit("angel"), "demon": whole("demon", GRIEFER, "green")}, [])
	w._save_preset()
	check(w.presets.size() == 1 and _u.saved_look(w.presets[0], "demon")["trail"] == "green", "The Griefer saved with the Green flame from now on keeps it")
	w._save_preset()
	check(w.presets.size() == 1, "...and is not saved twice")
	var kept := LookBackups.clean(JSON.parse_string(JSON.stringify(w.presets)))
	check(kept.size() == 1 and _u.saved_look(kept[0], "demon")["trail"] == "green", "...also through the settings file and a backup")
	w.free()
	main.wardrobe_presets = []
	# the owner-only set, by its set card and by a full outfit swap
	for role in ["angel", "demon"]:
		var who: String = SaraSet.TALL_BODY[role]
		var worn := Characters.default_outfit(role)
		worn["trail"] = OTHER[role]
		var o: Dictionary = _u.set_look(SaraSet.tall_outfit(role), role, worn)
		check(o["trail"] == SaraSet.TRAILS[role] and SetAuras.aura_of(o, role) == who, "%s: the owner-only set brings its own, and its aura shows" % role)
		var head := Characters.with_body(worn, "head", who, role)
		check(head["upper"] == who and head["trail"] == SaraSet.TRAILS[role], "...so does its head, picked as a full outfit swap")
	SaraSet.force_owned = false
	var none := true
	for role in ["angel", "demon"]:
		for m in Characters.matching_sets(role):
			none = none and not SaraSet.worn(_u.set_look(m[1], role, Characters.default_outfit(role)))
	check(none, "anybody else's sets have nothing of it")
	SaraSet.force_owned = true
	check(Characters.own_trail(GRIEFER, "demon") == own and Characters.own_trail("Krampus", "demon") == "", "one place says which flame is a set's own")


# Without the flame everything is as it was: the older flame that was his, else what you wear.
func _not_owned() -> void:
	Unlocks.force_all = false
	Progress.reset_memory()
	var d := Progress.data()
	d["home"] = {"angel": Unlocks.STARTERS["angel"][0], "demon": Unlocks.STARTERS["demon"][0]}
	var his := Unlocks.set_items("demon", GRIEFER).filter(func(i): return i != "demon:trail:griefer_flame")
	Unlocks.grant(Unlocks.starter_items("demon", d["home"]["demon"]) + his + ["demon:trail:crimson"], false)
	var worn := Characters.default_outfit("demon")
	worn["trail"] = "crimson"
	var set_card := whole("demon", GRIEFER, "griefer_flame")
	check(_u.set_look(set_card, "demon", worn)["trail"] == "crimson", "his flame not yet won, nor the Green one: his set keeps the flame you wear")
	Unlocks.grant(["demon:trail:green"], false)
	check(_u.set_look(set_card, "demon", worn)["trail"] == "green", "...with the Green one: that one, as before")
	var old := {"name": "Look 1", "team": "demon", "outfit": whole("demon", GRIEFER, "green")}
	check(_u.saved_look(old, "demon")["trail"] == "green", "...and the look saved with it keeps it")
	Unlocks.grant(["demon:trail:griefer_flame"], false)
	check(_u.saved_look(old, "demon")["trail"] == "griefer_flame" and _u.set_look(set_card, "demon", worn)["trail"] == "griefer_flame", "won: both burn with his own")
	Progress.reset_memory()
	Unlocks.force_all = null
