# The Griefer, Legendary (Dec 25): every piece of his and his set are Legendary everywhere a tier is read, whoever had
# him (or a piece) still has it and still has his set's aura and team bonus, and his own flame is a flame like the others:
# in the lists, with a look of its own that is warmed up, as big, as long and as many as any other flame.
#   godot --headless -s res://tests/test_griefer.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Progress = preload("res://scripts/progress.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const LootTable = preload("res://scripts/loot_table.gd")
const WT = preload("res://scripts/wardrobe_tiers.gd")
const SetAuras = preload("res://scripts/set_auras.gd")
const SetBonuses = preload("res://scripts/set_bonuses.gd")
const Effects = preload("res://scripts/effects.gd")

const WHO := "TheoDemon"
const FLAME := "griefer_flame"
const OLD_FLAME := "green"
const LEGENDARY := 4

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	_tiers()
	_steam()
	_owners()
	await _flame()
	Unlocks.force_all = null
	print("test_griefer: %d failure(s)" % failures)
	(load("res://scripts/bg_tasks.gd")).finish_all()
	quit(1 if failures > 0 else 0)


func _whole() -> Dictionary:
	for m in Characters.matching_sets("demon"):
		if m[1]["head"] == WHO:
			return m[1]
	return {}


func _ids() -> Array:
	return Unlocks.set_items("demon", WHO).filter(func(i): return i.split(":")[1] != "skin")   # (the colors are everyone's)


func _tiers() -> void:
	var ids := _ids()
	print("      his: ", ", ".join(ids))
	check(ids.size() == 5, "five items are his: head, upper, lower, horns, flame (%d)" % ids.size())
	for i in ids:
		check(LootTable.tier_of(i) == LEGENDARY, "%s is Legendary" % i)
	var o := _whole()
	check(WT.set_tier("demon", o) == LEGENDARY, "his set is Legendary in the Sets tab")
	for s in ["head", "upper", "lower", "crown", "trail"]:
		check(WT.option_tier("demon", s, o[s]) == LEGENDARY, "his %s card is Legendary" % s)


func _steam() -> void:
	var defs = JSON.parse_string(FileAccess.get_file_as_string("res://steam/itemdefs.json"))
	var numbers = JSON.parse_string(FileAccess.get_file_as_string("res://steam/item_ids.json"))
	var items: Array = defs["items"] if defs is Dictionary else defs
	for i in _ids():
		var mine := items.filter(func(e): return str(e.get("tags", "")).ends_with("game_id:" + str(i).replace(":", "/")))
		check(not mine.is_empty() and mine.all(func(e): return str(e["tags"]).contains("tier:legendary")), "Steam: %s is Legendary there too" % i)
	check(JSON.stringify(numbers).contains("demon:trail:" + FLAME), "Steam: his flame has an item number")


func _owners() -> void:
	# someone who had him, whole, from before: everything but the new flame, and the Green flame his set used to burn with
	Unlocks.force_all = false
	Progress.reset_memory()
	var had := _ids().filter(func(i): return i != "demon:trail:" + FLAME) + ["demon:trail:" + OLD_FLAME]
	var d := Progress.data()
	d["home"] = {"angel": Unlocks.STARTERS["angel"][0], "demon": Unlocks.STARTERS["demon"][0]}
	Unlocks.grant(Unlocks.starter_items("angel", d["home"]["angel"]) + Unlocks.starter_items("demon", d["home"]["demon"]) + had, false)
	d["xp"] = 4321
	d["vouchers"] = 2
	var owned: Array = d["owned"].duplicate()
	Unlocks.ensure_started()
	check(had.all(func(i): return Unlocks.owns_id(i)), "an owner still has every piece of him")
	check(d["owned"] == owned and int(d["xp"]) == 4321 and int(d["vouchers"]) == 2, "and nothing was taken, given back or paid out")
	check(not Unlocks.owns_id("demon:trail:" + FLAME), "his new flame is a new item: nobody has it yet")
	var o := _whole()
	check(Unlocks.look_owned(o, "demon"), "his set card is open to them")
	var w := Unlocks.owned_outfit(o, "demon", Unlocks.home_outfit("demon"))
	check(w["trail"] == OLD_FLAME and ["head", "upper", "lower", "crown"].all(func(s): return w[s] == o[s]), "it dresses them in all of him, with the flame he had before")
	check(SetAuras.aura_of(w, "demon") == WHO and SetBonuses.compute([["demon", w]]) == [WHO], "and that still has his aura and his team's bonus")
	Unlocks.grant(["demon:trail:" + FLAME], false)
	w = Unlocks.owned_outfit(o, "demon", Unlocks.home_outfit("demon"))
	check(w["trail"] == FLAME and SetAuras.aura_of(w, "demon") == WHO and SetBonuses.compute([["demon", w]]) == [WHO], "with his own flame: his set, his aura, his bonus")
	w["trail"] = "purple"
	check(SetAuras.aura_of(w, "demon") == "", "any other flame doesn't make it his set")
	# one piece alone stays theirs too
	Progress.reset_memory()
	d = Progress.data()
	d["home"] = {"angel": Unlocks.STARTERS["angel"][0], "demon": Unlocks.STARTERS["demon"][0]}
	Unlocks.grant(["demon:lower:" + WHO], false)
	Unlocks.ensure_started()
	check(Unlocks.owns_id("demon:lower:" + WHO) and not Unlocks.owns_id("demon:upper:" + WHO), "someone with only his trousers keeps his trousers")
	# and for those who don't have him: Legendary is the rarest roll of a voucher
	check(LootTable.TIER_WEIGHTS[LEGENDARY] == LootTable.TIER_WEIGHTS.min(), "a Legendary piece is the rarest roll (%s)" % [LootTable.TIER_WEIGHTS])
	Progress.reset_memory()


func _flame() -> void:
	var flames: Array = Characters.TRAILS["demon"]
	check(str(flames[-1][0]) == FLAME or flames.any(func(e): return e[0] == FLAME), "his flame is in the demons' flames")
	var mine: Array = flames.filter(func(e): return e[0] == FLAME)
	check(mine.size() == 1 and Characters.own_trail(WHO, "demon") == FLAME, "once, and his set brings it")
	var shown := str(mine[0][1])
	check(shown != "" and not shown.ends_with("!"), "it has a name to show (%s)" % shown)
	var hexes := flames.map(func(e): return str(e[2]).to_lower())
	check(hexes.count(str(mine[0][2]).to_lower()) == 1, "a color no other flame has: the players' code finds a flame's look by its color")
	check(Effects._kind_of_tint(Characters.trail_color("demon", {"trail": FLAME})) == FLAME, "its color finds its look")
	# the name is written in one place
	var places := []
	for f in _scripts("res://scripts"):
		if FileAccess.get_file_as_string(f).contains(shown):
			places.append(f)
	check(places == ["res://scripts/characters.gd"], "its name is written in one place %s" % [places])
	# a look of its own, not another flame's in other colors
	var key: String = Effects.FLAME_LOOKS.get(FLAME, "")
	var look: int = Effects.NEW_FLAME_LOOK.get(key, -1)
	check(look > 0 and Effects.NEW_FLAME_LOOK.values().count(look) == 1, "it has a look of its own (LOOK %d)" % look)
	var code: String = Effects._mat(key).shader.code
	check(code.contains("const int LOOK = %d;" % look) and code.count("LOOK == %d" % look) >= 4, "the shader draws it: the jet, the flames it sheds, what drops from it, its colors")
	check(FileAccess.get_file_as_string("res://scripts/fx_warmup.gd").contains("Effects.FLAME_LOOKS.values()"), "the warm-up goes through every flame look, so his too")
	# as big, as long and as many as the others: the same quads at every quality, no light of its own, a life inside the others' range
	var lives := []
	for k in Effects.FlyFlames.MOTION:
		if k != FLAME:
			lives.append(Effects.FlyFlames.MOTION[k][0])
	var m: Array = Effects.FlyFlames.MOTION.get(FLAME, [])
	check(m.size() == 7 and m[0] >= lives.min() and m[0] <= lives.max(), "its flames last as long as other flames do")
	var was: int = Effects.quality
	for q in 3:
		Effects.quality = q
		var a := await _burning(FLAME)
		var b := await _burning("fire")
		check(a["quads"] == b["quads"] and a["quads"] > 0 and a["lights"] == b["lights"] and a["jet"].is_equal_approx(b["jet"]),
				"quality %d: as many quads (%d), the same jet %s, no more lights (%d) than Hellfire" % [q, a["quads"], a["jet"], a["lights"]])
		check(a["wide"] <= b["wide"] * 1.35, "quality %d: its flames are no bigger (%.2f m, Hellfire %.2f m)" % [q, a["wide"], b["wide"]])
	Effects.quality = was


# A flier burning this flame for a second: what it is made of.
func _burning(kind: String) -> Dictionary:
	var n := Node3D.new()
	get_root().add_child(n)
	var f := Effects.fly_flames()
	n.add_child(f)
	Effects.tint_flames(f, Characters.trail_color("demon", {"trail": kind}))
	f.emitting = true
	var wide := 0.0
	var fx = f.get_meta("fx")
	for i in 60:
		await process_frame
		if fx._mm != null:
			for k in fx._flames.size():
				wide = maxf(wide, fx._mm.get_instance_transform(k + 1).basis.x.length())
	var out := {"quads": fx._mm.instance_count, "lights": n.find_children("*", "Light3D", true, false).size(),
			"jet": fx._mm.get_instance_transform(0).basis.get_scale().snapped(Vector3.ONE * 0.01), "wide": wide}
	n.queue_free()
	await process_frame
	return out


func _scripts(dir: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir + "/" + d))
	return out
