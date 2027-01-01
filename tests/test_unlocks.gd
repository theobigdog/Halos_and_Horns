# Earned looks (v0.13.0: scripts/progress.gd, scripts/unlocks.gd): the sealed progress file (a tampered or foreign
# one starts fresh), the XP maths (pro-rating, bonuses, the 3-player rule), the level curve, vouchers that never
# offer what you own, linked bodies that grant their three pieces and nothing else, tester codes (signed with a
# throwaway key made here: it verifies with its own public half, a tampered one or another key fails), fallbacks to
# owned pieces, quests from the date, and headless runs seeing everything unlocked. Dec 14: finished quests wait for a
# claim (paid once, kept past midnight), the quest panel's claim button, the round-end "No XP" line, an "all" code's flag
# surviving a reload, and the saved looks' daily backups (look_backups.gd). Dec 16-17: two starter sets a team, dealt at random at the
# first start (one more for older progress, nothing chosen), flat level cost, vouchers by rarity tier (loot_table.gd) with duplicates,
# no repeats inside a voucher or from recent ones, the pity timer, every item rated. Dec 26: a first
# start wears only what it was dealt.
#   godot --headless -s res://tests/test_unlocks.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const SaraSet = preload("res://scripts/sara/sara_set.gd")
const Progress = preload("res://scripts/progress.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const LookBackups = preload("res://scripts/look_backups.gd")
const QuestPanel = preload("res://scripts/quest_panel.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	SaraSet.force_owned = false
	_headless()
	_sealing()
	_xp()
	_levels()
	_starters()
	_owned()
	_names()
	_won_pieces()
	_vouchers()
	_loot()
	_linked()
	_codes()
	_quests()
	_claims()
	_no_xp()
	await _panel()
	_backups()
	await _first_starts()
	Unlocks.force_all = null
	print("test_unlocks: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


# Names (Ted, Dec 30: "use title-case for all of the items"): every word starts with a capital, small ones inside a name don't, and what
# comes after a hyphen is as it was typed. Two things of one team and kind never share a name. Steam's list
# says what each thing is ("Golden (Angel Halo)"), and is made from today's names.
func _names() -> void:
	var small := ["of", "the", "and", "in", "a", "with"]
	var bad := []
	var twins := {}
	var steam := {}
	for d in JSON.parse_string(FileAccess.get_file_as_string("res://steam/itemdefs.json"))["items"]:
		steam[str(d.get("tags", "")).get_slice("game_id:", 1).replace("/", ":") + ("#starter" if ", Starter)" in d["name"] else "")] = d["name"]
	var unsaid := []
	for it in Unlocks.every_item():
		var words := str(it["label"]).split(" ")
		for i in words.size():
			var w := words[i]
			if (w in small) != (w.to_lower() in small and i > 0) or not w in small and w.left(1) != w.left(1).to_upper():
				bad.append(it["label"])
		var k := "%s %s: %s" % [it["role"], it["kind"], str(it["label"]).to_lower()]
		twins[k] = twins.get(k, 0) + 1
		var kind := str({"crown": {"angel": "Halo", "demon": "Horns"}, "trail": {"angel": "Blessing", "demon": "Flame"}}.get(it["kind"], {}).get(it["role"], Unlocks.KIND_LABELS.get(it["kind"], "").capitalize()))
		if steam.get(it["id"], "") != "%s (%s %s)" % [it["label"], str(it["role"]).capitalize(), kind]:
			unsaid.append("%s: %s" % [it["id"], steam.get(it["id"], "not there")])
	check(bad.is_empty(), "every item's name is in title case %s" % [bad])
	var same := twins.keys().filter(func(k): return twins[k] > 1)
	check(same.is_empty(), "no two things of one team and kind share a name %s" % [same])
	check(unsaid.is_empty(), "Steam's list has today's names, each with what it is (else tools/make_steam_itemdefs.gd) %s" % [unsaid.slice(0, 5)])


func _headless() -> void:
	Unlocks.force_all = null
	check(Unlocks.all_unlocked(), "a headless run sees everything unlocked")
	var o := Characters.default_outfit("angel")
	check(Unlocks.owned_outfit(o, "angel") == o, "headless: an outfit passes through untouched")
	check(Characters.own_outfit(o, "angel") == Characters.clean_outfit(o, "angel"), "headless: own_outfit is clean_outfit as before")


func _sealing() -> void:
	var secret := Crypto.new().generate_random_bytes(32)
	var d := Progress.fresh()
	d["xp"] = 123
	d["owned"] = ["angel:crown:halo"]
	var b := Progress.seal(d, secret)
	var back := Progress.unseal(b, secret)
	check(int(back.get("xp", -1)) == 123 and back.get("owned") == ["angel:crown:halo"], "sealed progress opens with its secret")
	check(not b.slice(0, b.size()).get_string_from_ascii().contains("halo"), "nothing readable in the sealed file")
	var t := b.duplicate()
	t[30] = t[30] ^ 1
	check(Progress.unseal(t, secret).is_empty(), "one flipped bit: refused")
	check(Progress.unseal(b, Crypto.new().generate_random_bytes(32)).is_empty(), "another install's secret: refused")
	check(Progress.unseal(b.slice(0, b.size() - 5), secret).is_empty(), "cut short: refused")
	# through a file: a tampered file is a fresh start
	Progress.path_override = "user://test_unlocks_progress.dat"
	Progress.secret_override = secret
	Progress._loaded = false
	var live := Progress.data()
	live["xp"] = 77
	Progress.save()
	Progress._loaded = false
	check(int(Progress.data()["xp"]) == 77, "saved and read back from a file")
	Progress.data()["all_items"] = true
	Progress.save()
	Progress._loaded = false
	check(bool(Progress.data().get("all_items", false)), "an 'all' code's flag survives a reload (it was dropped before Dec 14)")
	Progress.save()
	Progress._loaded = false
	check(bool(Progress.data().get("all_items", false)), "...and the save after that")
	Progress.data()["all_items"] = false
	var raw := FileAccess.get_file_as_bytes(Progress.path_override)
	raw[raw.size() - 40] = raw[raw.size() - 40] ^ 0x20
	for kept in [true, false]:   # (its kept copy: test_saves.gd)
		for p: String in [Progress.path_override] + ([] if kept else [Progress.path_override + ".bak"]):
			var f := FileAccess.open(p, FileAccess.WRITE)
			f.store_buffer(raw)
			f.close()
		Progress._loaded = false
		if kept:
			check(int(Progress.data()["xp"]) == 77 and Progress.unseal(raw, Progress.secret_override).is_empty(), "an edited file: refused, the one before it is used")
		else:
			check(int(Progress.data()["xp"]) == 0 and Progress.data()["owned"].is_empty(), "...and edited along with its copy: a fresh start")
	Progress.SafeFile.forget(Progress.path_override)
	Progress.path_override = ""
	Progress.secret_override = PackedByteArray()


func _xp() -> void:
	check(not Progress.round_counts(2, false, false), "two players: no XP")
	check(Progress.round_counts(3, false, false), "three players: XP")
	check(not Progress.round_counts(5, true, false) and not Progress.round_counts(5, false, true), "a Creative test round or a solo round: no XP")
	var a := Progress.round_award(1.0, 200.0, true, 2, "angel", false)
	check(int(a["xp"]) == Progress.ROUND_XP + Progress.WIN_XP + 2 * Progress.CATCH_XP, "full round, a win and 2 catches: %d XP" % int(a["xp"]))
	var h := Progress.round_award(0.5, 200.0, false, 0, "demon", false)
	check(int(h["xp"]) == roundi(Progress.ROUND_XP * 0.5), "half the round (a late joiner): half the round XP (%d)" % int(h["xp"]))
	var w := Progress.round_award(0.5, 200.0, true, 0, "demon", true)
	check(int(w["xp"]) == roundi(Progress.ROUND_XP * 0.5) + roundi(Progress.WIN_XP * 0.5), "the win bonus is pro-rated too")
	check(Progress.round_award(0.05, 200.0, true, 3, "angel", false).is_empty(), "present for 5%: nothing")
	var s := Progress.round_award(1.0, Progress.FULL_ROUND_SECONDS / 2.0, false, 0, "angel", false)
	check(int(s["xp"]) == Progress.ROUND_XP / 2, "a short round pays less")
	var c := Progress.round_award(1.0, 200.0, false, 50, "angel", false)
	check(int(c["xp"]) == Progress.ROUND_XP + Progress.CATCH_CAP * Progress.CATCH_XP, "catches are capped")
	check(int(w["ev"]["survived"]) == 1 and int(w["ev"]["demon"]) == 1 and not w["ev"].has("name"), "the award's events are the player's own only")
	Progress.reset_memory()
	var r := Progress.apply_award({"v": 1, "xp": 999999, "why": [["Round", 999999]], "ev": {}}, 0)
	check(int(r["xp"]) == Progress.AWARD_MAX, "an award too big is cut to AWARD_MAX")
	check(Progress.apply_award("junk", 0).is_empty() and Progress.apply_award({"v": 9}, 0).is_empty(), "junk awards are ignored")


func _levels() -> void:
	check(Progress.level_cost(0) == Progress.LEVEL_XP and Progress.level_cost(500) == Progress.LEVEL_XP, "every level costs %d" % Progress.LEVEL_XP)
	var rounds := ceili(float(Progress.LEVEL_XP) / (Progress.ROUND_XP + Progress.WIN_XP / 2.0))
	check(rounds >= 3 and rounds <= 5, "a voucher about every 4 average rounds (%d)" % rounds)
	Progress.reset_memory()
	Progress.add_xp(Progress.LEVEL_XP + 10, 0)
	check(int(Progress.data()["vouchers"]) == 1 and int(Progress.data()["xp"]) == 10 and int(Progress.data()["level"]) == 1, "a full level is a voucher, the rest carries over")
	Progress.add_xp(Progress.LEVEL_XP * 2 - 10, 0)
	check(int(Progress.data()["vouchers"]) == 3, "two more levels at once: two more vouchers")


# A fresh progress with the first two starter sets of each team picked (a fixed deal, so the tests are the same each run).
func _start() -> void:
	Progress.reset_memory()
	for role in ["angel", "demon"]:
		Unlocks.choose_starters(role, Unlocks.STARTERS[role].slice(0, 2))


func _starters() -> void:
	Unlocks.force_all = false
	Progress.reset_memory()
	check(Unlocks.needs_starters(), "a fresh start needs its starter sets")
	check(Unlocks.owned_starters("angel").is_empty() and Progress.data()["owned"].is_empty(), "and owns nothing yet")
	check(not Unlocks.choose_starters("angel", ["AngelPilgrim"]), "one set isn't enough")
	check(not Unlocks.choose_starters("angel", ["DemonScamp", "AngelPilgrim"]), "another team's set doesn't count")
	# Ted, Dec 17: no choosing; each team is simply dealt two at random
	var rng := RandomNumberGenerator.new()
	var seen := {"angel": {}, "demon": {}}
	for seed_i in range(40):
		Progress.reset_memory()
		rng.seed = 1000 + seed_i
		var dealt: Dictionary = Unlocks.deal_starters(rng)
		for role in ["angel", "demon"]:
			var own := Unlocks.owned_starters(role)
			if own.size() != 2 or dealt[role].size() != 2 or dealt[role][0] == dealt[role][1]:
				check(false, "seed %d: %s sets dealt wrong: %s" % [seed_i, role, str(dealt[role])])
			for s in own:
				seen[role][s] = true
			var s0 := str(dealt[role][0])
			if str(Progress.data()["home"].get(role, "")) != s0:
				check(false, "seed %d: %s home isn't the first dealt" % [seed_i, role])
			if not (Unlocks.owns(role, "crown", Unlocks.STARTER_KITS[s0][0]) and Unlocks.owns(role, "trail", Unlocks.STARTER_KITS[s0][1])):
				check(false, "seed %d: a dealt %s set lacks its crown or blessing" % [seed_i, role])
	check(seen["angel"].size() == 4 and seen["demon"].size() == 4, "over 40 deals every starter set turns up (it is random, not fixed)")
	check(not Unlocks.needs_starters(), "once dealt it's done")
	var again: Dictionary = Unlocks.deal_starters(rng)
	check(again["angel"].is_empty() and again["demon"].is_empty() and Unlocks.owned_starters("angel").size() == 2, "dealing again changes nothing")
	# progress from v0.13.0-v0.13.8: one random set a team stays, and one more is dealt over nothing they own
	for seed_i in range(10):
		Progress.reset_memory()
		Progress.data()["home"] = {"angel": "AngelSentinel", "demon": "DemonBrawler"}
		Unlocks.grant(Unlocks.starter_items("angel", "AngelSentinel") + Unlocks.starter_items("demon", "DemonBrawler"), false)
		check(Unlocks.needs_starters(), "older progress (one set a team) needs one more")
		rng.seed = 77 + seed_i
		var more: Dictionary = Unlocks.deal_starters(rng)
		var a := Unlocks.owned_starters("angel")
		var d := Unlocks.owned_starters("demon")
		if not (a.size() == 2 and d.size() == 2 and "AngelSentinel" in a and "DemonBrawler" in d and more["angel"].size() == 1 and more["demon"].size() == 1 and not "AngelSentinel" in more["angel"] and not "DemonBrawler" in more["demon"]):
			check(false, "older progress, seed %d: kept and topped up wrongly (%s %s)" % [seed_i, str(a), str(d)])
		if Progress.data()["home"] != {"angel": "AngelSentinel", "demon": "DemonBrawler"}:
			check(false, "older progress, seed %d: the home look changed" % seed_i)
	check(not Unlocks.needs_starters(), "older progress is done after one more each")
	Unlocks.force_all = null
	check(not Unlocks.needs_starters(), "headless runs never need dealing")


# What the game itself puts on a new player (until Dec 26: Novice and Scamp on everyone's first start, dealt to them or not).
func _first_starts() -> void:
	Unlocks.force_all = false
	Progress.reset_memory()
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main._settings_loaded:
		await process_frame
	for i in 5:
		await process_frame
	check(["angel", "demon"].all(func(r): return Unlocks.owned_starters(r).size() == 2) and _not_owned(main).is_empty(),
			"a first start: two sets a team, and wearing only what was dealt (not theirs: %s)" % [_not_owned(main)])
	# (the deal is random: by luck alone Novice and Scamp are both in it once in four starts)
	var wrong := []
	var worn := {}
	for i in 12:
		Progress.reset_memory()
		await _start_again(main, {})
		wrong.append_array(_not_owned(main))
		worn[main.outfits["angel"]["head"]] = true
		worn[main.outfits["demon"]["head"]] = true
	check(wrong.is_empty(), "...and so do twelve more (not theirs: %s)" % [wrong])
	check(worn.size() > 2, "...not all in the same set (%s)" % ", ".join(worn.keys()))
	# progress lost, settings kept: the look falls back, the saved looks stay exactly as saved
	var krampus := Characters.clean_outfit(Characters.default_outfit("demon"), "demon")
	var looks := [{"name": "Not mine yet", "team": "demon", "outfit": krampus}]
	Progress.reset_memory()
	await _start_again(main, {"outfits": {"demon": krampus}, "presets": looks.duplicate(true)})
	check(_not_owned(main).is_empty() and main.wardrobe_presets == looks, "settings from before, progress gone: wears what was dealt, the saved looks untouched")
	# a set a team from v0.13.0-v0.13.8, worn: one more is dealt, the look stays
	Progress.reset_memory()
	Progress.data()["home"] = {"angel": "AngelSentinel", "demon": "DemonBrawler"}
	Unlocks.grant(Unlocks.starter_items("angel", "AngelSentinel") + Unlocks.starter_items("demon", "DemonBrawler"), false)
	await _start_again(main, {"outfits": {"angel": Unlocks.home_outfit("angel"), "demon": Unlocks.home_outfit("demon")}})
	check(Unlocks.owned_starters("demon").size() == 2 and main.outfits["angel"]["head"] == "AngelSentinel" and main.outfits["demon"]["head"] == "DemonBrawler",
			"older progress is dealt one more and keeps its look")
	# the next start, in the second of the sets dealt
	var second := {}
	for role in ["angel", "demon"]:
		second[role] = Unlocks.home_outfit(role)
		for s in Unlocks.owned_starters(role):
			if s != Progress.data()["home"][role]:
				for slot in Characters.BODY_SLOTS:
					second[role][slot] = s
	await _start_again(main, {"outfits": second})
	check(["angel", "demon"].all(func(r): return main.outfits[r]["head"] == second[r]["head"]), "the next start leaves you in the set you chose")
	main.queue_free()
	for i in 3:
		await process_frame


# What main.gd _ready does with the settings, with these saved ones (their "wardrobe" section).
func _start_again(main: Node, wardrobe: Dictionary) -> void:
	main.SafeFile.forget(main.SETTINGS_PATH)
	main._settings = ConfigFile.new()
	for k in wardrobe:
		main._settings.set_value("wardrobe", k, wardrobe[k])
	main.SafeFile.save_config(main._settings, main.SETTINGS_PATH)
	main._load_settings()
	main._show_menu("")
	for i in 3:
		await process_frame


# The pieces you wear in the game, or your body does, that aren't yours.
func _not_owned(main: Node) -> Array:
	var out := []
	for role in ["angel", "demon"]:
		for worn: Dictionary in [main.outfits[role], main.player.outfits[role]]:
			for slot in Characters.BODY_SLOTS + ["crown", "trail", "skin"]:
				var what := "%s %s" % [slot, worn[slot]]
				if not Unlocks.owns(role, slot, worn[slot]) and not what in out:
					out.append(what)
	return out


func _owned() -> void:
	Unlocks.force_all = false
	Progress.reset_memory()
	_start()
	var home: Dictionary = Progress.data()["home"]
	check(home.get("angel", "") in Unlocks.STARTERS["angel"] and home.get("demon", "") in Unlocks.STARTERS["demon"], "after picking, a home set each (%s, %s)" % [home.get("angel"), home.get("demon")])
	for role in ["angel", "demon"]:
		var ho := Unlocks.home_outfit(role)
		check(Unlocks.owned_outfit(ho, role) == ho, "%s: the starter set is owned whole (crown, blessing/flame, colour)" % role)
		var d := Characters.default_outfit(role)
		var w := Characters.own_outfit(d, role)
		check(Unlocks.look_owned(w, role) and w["head"] == ho["head"], "%s: the old default (%s) falls back to the starter set" % [role, d["head"]])
	var mix := Unlocks.home_outfit("angel")
	mix["crown"] = "halo_thorn" if mix["crown"] != "halo_thorn" else "halo_star"
	mix["trail"] = "storm_bolt"
	var keep := Unlocks.home_outfit("angel")
	check(Unlocks.owned_outfit(mix, "angel", keep)["trail"] == keep["trail"], "a blessing you don't own falls back")
	var all_items := Unlocks.every_item()
	var hers := [SaraSet.NAME] + SaraSet.TALL_BODY.values() + SaraSet.TALL_CROWN.values() + [SaraSet.CROWN, SaraSet.SKIN]
	check(not all_items.any(func(i): return hers.any(func(n): return str(n) != "" and str(i["id"]).ends_with(":" + str(n)))), "the owner-only set is never an item")
	var counts := {}
	for i in all_items:
		counts[i["kind"]] = counts.get(i["kind"], 0) + 1
	print("      items: %d (%s)" % [all_items.size(), ", ".join(counts.keys().map(func(k): return "%s %d" % [k, counts[k]]))])


# Ted, Dec 31: "a new player won't be able to wear any of their new skins until they're lucky enough for full outfits". One piece won, of
# the men's or the women's, goes on with the starter set's others.
func _won_pieces() -> void:
	Unlocks.force_all = false
	Progress.reset_memory()
	_start()
	var d := Progress.data()
	var start: Array = d["owned"].duplicate()
	var bad := []
	var n := 0
	for role in ["angel", "demon"]:
		var home := Unlocks.home_outfit(role)
		var wins := {}
		for slot in Characters.BODY_SLOTS:
			for o in Characters.options(slot, role):
				var v := str(o[0])
				if not Characters.body_kind(v) in ["man", "woman"] or not Unlocks.item_for(role, slot, v).contains(":%s:" % slot) or Unlocks.owns(role, slot, v):
					continue
				d["owned"] = start + [Unlocks.item_for(role, slot, v)]
				var on := Unlocks.dress(home, slot, v, role)
				n += 1
				if on[slot] != v or Characters.body_of(on) == "" or not Unlocks.look_owned(on, role) or Characters.own_outfit(on, role)[slot] != v or Unlocks.waits_for_body(Unlocks.item(Unlocks.item_for(role, slot, v))) != "":
					bad.append("%s %s %s" % [role, slot, v])
				elif Characters.BODY_SLOTS.any(func(s): return s != slot and on[s] != home[s]):
					bad.append("%s %s %s: more than it changed" % [role, slot, v])
				if not wins.has([slot, Characters.body_kind(v)]):
					wins[[slot, Characters.body_kind(v)]] = v
		# a man's head on, then a woman's upper won: the head makes room
		d["owned"] = start + [Unlocks.item_for(role, "head", wins[["head", "man"]]), Unlocks.item_for(role, "upper", wins[["upper", "woman"]])]
		var two := Unlocks.dress(Unlocks.dress(home, "head", wins[["head", "man"]], role), "upper", wins[["upper", "woman"]], role)
		check(two["upper"] == wins[["upper", "woman"]] and two["head"] == home["head"] and Unlocks.look_owned(two, role) and Characters.body_of(two) == "woman",
				"%s: a woman's upper body over a man's head: the starter set's head comes back, nothing that isn't yours" % role)
	check(n > 60 and bad.is_empty(), "a starter's outfit with any one piece won: %d pieces, all worn with the rest of it as it was %s" % [n, bad.slice(0, 5)])
	d["owned"] = start
	var worn := Unlocks.home_outfit("angel")
	worn["lower"] = "SnowAngel"
	check(Characters.own_outfit(worn, "angel") == Characters.own_outfit(Unlocks.home_outfit("angel"), "angel"), "a piece you don't own is still swapped for the starter's own")


func _vouchers() -> void:
	Unlocks.force_all = false
	_start()
	Progress.data()["vouchers"] = 1
	var offer := Unlocks.voucher_offer()
	check(offer.size() == 3 and Unlocks.voucher_offer() == offer, "a voucher's choices stay the same until one is picked")
	check(offer.all(func(i): return str(i["id"]) in Progress.data()["recent"]), "what a voucher showed goes into the recent memory")
	var before: int = Progress.data()["owned"].size()
	check(not Unlocks.pick("angel:crown:not_offered"), "only an offered thing can be picked")
	var got: String = offer[1]["id"]
	var had := Unlocks.copies(got)
	check(Unlocks.pick(got) and Unlocks.owns_id(got) and int(Progress.data()["vouchers"]) == 0, "picking one grants it and spends the voucher")
	check(Unlocks.copies(got) == had + 1 and Progress.data()["owned"].size() == before + (1 if had == 0 else 0), "and counts a copy")
	# a duplicate: offered and kept again
	Progress.data()["vouchers"] = 1
	Progress.data()["offer"] = [got, "angel:skin:gold", "demon:trail:blue"]
	check(Unlocks.pick(got) and Unlocks.copies(got) == had + 2 and Progress.data()["owned"].count(got) == 1, "a duplicate kept: two copies, owned once")


func _unique(a: Array) -> int:
	var d := {}
	for x in a:
		d[x] = true
	return d.size()


# loot_table.gd's rules, straight on its roll (the game and tools/sim_vouchers.gd use the same function).
func _loot() -> void:
	var LT = load("res://scripts/loot_table.gd")
	var ids: Array = Unlocks.every_item().map(func(i): return str(i["id"]))
	var unrated := ids.filter(func(i): return not LT.has_tier(i))
	check(unrated.is_empty(), "every item has a rarity tier in loot_tiers.gd (%d without: %s)" % [unrated.size(), ", ".join(unrated.slice(0, 6))])
	var rng := RandomNumberGenerator.new()
	rng.seed = 16
	var owned := {}
	var recent := []
	var dry := 0
	var bad_same := 0
	var bad_recent := 0
	var worst_dry := 0
	var back_to_back := 0
	var last := []
	for n in 3000:
		var offer: Array = LT.roll(ids, owned, recent, dry, rng)
		if offer.size() != 3 or _unique(offer) != 3:
			bad_same += 1
		if offer.any(func(i): return i in recent):
			bad_recent += 1
		if offer.any(func(i): return i in last):
			back_to_back += 1
		last = offer
		LT.remember(recent, offer)
		dry = LT.next_dry(dry, offer)
		worst_dry = maxi(worst_dry, dry)
		var keep: String = offer[rng.randi_range(0, 2)]
		owned[keep] = true
		LT.remember(recent, [keep])
	check(bad_same == 0, "3,000 vouchers: always three different things")
	check(bad_recent == 0 and back_to_back == 0, "nothing from the recent memory, never the same thing in the next voucher")
	check(worst_dry < LT.PITY_AFTER, "never %d vouchers in a row without a Rare or better (longest dry run %d)" % [LT.PITY_AFTER, worst_dry])
	# (200 of them: three vouchers in five have a Rare by luck alone, so neither the count above nor one voucher shows the
	# pity at work)
	var rare := func(i): return LT.tier_of(i) >= LT.RARE
	var due := 0
	var not_due := 0
	for k in 200:
		due += int(LT.roll(ids, {}, [], LT.PITY_AFTER - 1, rng).any(rare))
		not_due += int(LT.roll(ids, {}, [], LT.PITY_AFTER - 2, rng).any(rare))
	check(due == 200 and not_due < 200, "every voucher due its pity has a Rare or better (%d of 200; one voucher sooner, %d)" % [due, not_due])
	# (a full-set card gives a head, an upper and a lower at once: a third as likely as a single piece of its tier)
	var top := ids.filter(func(i): return LT.tier_of(i) == 4)
	var sets := top.filter(func(i): return str(i).contains(":body:"))
	var got := 0
	var draws := 9000
	for k in draws:
		got += int(str(LT._weighted(top, {}, [], rng)).contains(":body:"))
	var each_set := float(got) / maxf(1.0, sets.size())
	var each_one := float(draws - got) / maxf(1.0, top.size() - sets.size())
	check(sets.size() > 0 and each_set / each_one > 0.2 and each_set / each_one < 0.47, "a full-set card comes up about a third as often as a single piece of its tier (%d sets, %.2f)" % [sets.size(), each_set / each_one])
	var tiny := ["angel:crown:halo", "angel:crown:halo_star", "angel:skin:gold"]
	var t2: Array = LT.roll(tiny, {}, tiny.duplicate(), 0, rng)
	check(t2.size() == 3 and _unique(t2) == 3, "when the memory would leave nothing, it gives way (no empty vouchers)")


func _linked() -> void:
	Unlocks.force_all = false
	Progress.reset_memory()
	_start()
	var bodies := Unlocks.catalogue("demon").filter(func(i): return i["kind"] == "body")
	check(bodies.size() > 0, "demons have linked bodies (%d)" % bodies.size())
	check(not Unlocks.catalogue("demon").any(func(i): return i["kind"] in ["head", "upper", "lower"] and not Characters.TALL_FIGURE.has(i["value"])), "no single piece of a body of its own is an item")
	var k := "Krampus"
	var before: Array = Progress.data()["owned"].duplicate()
	check(not Unlocks.owns("demon", "head", k), "Krampus not owned to begin with")
	Unlocks.grant(["demon:body:" + k], false)
	check(Unlocks.owns("demon", "head", k) and Unlocks.owns("demon", "upper", k) and Unlocks.owns("demon", "lower", k), "the linked body grants head, upper and lower")
	check(Progress.data()["owned"].size() == before.size() + 1, "and nothing else")
	var crown := str(Characters.tall_info(k)[2])
	check(crown != "" and not Unlocks.owns("demon", "crown", crown), "its crown is not included (%s)" % crown)
	var o := Characters.default_outfit("demon")   # (Krampus whole, his crown)
	var w := Unlocks.owned_outfit(o, "demon")
	check(w["head"] == k and w["upper"] == k and w["lower"] == k and Unlocks.owns("demon", "crown", w["crown"]), "wearing him: his body, an owned crown")


func _codes() -> void:
	Unlocks.force_all = false
	Progress.reset_memory()
	_start()
	var key := Crypto.new().generate_rsa(2048)   # (a throwaway key, made here and gone with this run)
	var pub := CryptoKey.new()
	pub.load_from_string(key.save_to_string(true), true)
	var ids := ["demon:crown:horns_four", "angel:skin:gold"]
	var text := Unlocks.payload("tester", ",".join(ids), "2026-12-13")
	var code := Unlocks.make_code(text, key)
	var r := Unlocks.read_code(code, pub)
	check(r.get("items", []) == ids and r.get("label") == "tester", "a code verifies with its key's public half")
	check(Unlocks.read_code(code).is_empty(), "the same code fails against the game's own key")
	var parts := code.split(".")
	var forged := Unlocks._b64url(text.replace("horns_four", "horns_ram").to_utf8_buffer()) + "." + parts[1]
	check(Unlocks.read_code(forged, pub).is_empty(), "a code with its items changed fails")
	var update := "Halos & Horns update\nversion 1.0.0\nfile x\nsha256 00\n"
	var upd := Unlocks.make_code(update, key)
	check(Unlocks.read_code(upd, pub).is_empty(), "a signed update statement never passes as a code")
	var res := Unlocks.redeem_code(" " + code.insert(40, "\n") + " ", pub)
	check(res[0] and Unlocks.owns_id(ids[0]) and Unlocks.owns_id(ids[1]), "redeemed: %s" % res[1])
	check(not Unlocks.redeem_code(code, pub)[0], "a code works once")
	var everything := Unlocks.make_code(Unlocks.payload("all", "all", "2026-12-13"), key)
	check(Unlocks.redeem_code(everything, pub)[0] and Unlocks.every_item().all(func(i): return Unlocks.owns_id(i["id"])), "an 'all' code unlocks everything")
	Unlocks._ids["angel:crown:_test_later"] = {"id": "angel:crown:_test_later", "role": "angel", "kind": "crown", "value": "_test_later", "label": "Later"}
	check(Unlocks.owns_id("angel:crown:_test_later"), "an 'all' code also owns things added in later updates")
	Unlocks._ids.erase("angel:crown:_test_later")
	Progress.data().erase("all_items")   # (as an "all" code redeemed before v0.13.1 left it)
	check(Unlocks.redeem_code(everything, pub)[0] and bool(Progress.data().get("all_items", false)), "re-pasting an old 'all' code turns on 'everything, later too'")
	check(not Unlocks.redeem_code(everything, pub)[0], "after that it says already used")
	Progress.data()["vouchers"] = 1
	Progress.data()["offer"] = []
	var dup := Unlocks.voucher_offer()
	check(dup.size() == 3 and dup.all(func(i): return Unlocks.owns_id(i["id"])), "owning everything: a voucher still offers three (duplicates)")


# Dec 14 (Ted: "the player can just click a verification button... and then they'll get whatever the reward is").
func _claims() -> void:
	Progress.reset_memory()
	var ev := {"round": 1, "angel": 1, "demon": 1, "catches": 6, "survived": 1, "won": 1}
	for n in 20:
		Progress.apply_award({"v": 1, "xp": 0, "why": [], "ev": ev}, 0)
	check(Progress.claimable() == Progress.DAILY_QUESTS + Progress.WEEKLY_QUESTS, "every finished quest waits for its claim (%d)" % Progress.claimable())
	var q: Array = Progress.quest_status(false)[0]
	check(Progress.claim(q[5], 0) == Progress.DAILY_QUEST_XP and int(Progress.data()["total_xp"]) == Progress.DAILY_QUEST_XP, "claiming a daily pays %d XP" % Progress.DAILY_QUEST_XP)
	check(Progress.claim(q[5], 0) == 0 and int(Progress.data()["total_xp"]) == Progress.DAILY_QUEST_XP, "...once")
	check(Progress.quest_status(false)[0][4], "...and it shows as claimed")
	var w: Array = Progress.quest_status(true)[0]
	check(Progress.claim(w[5], 0) == Progress.WEEKLY_QUEST_XP, "claiming a weekly pays %d XP" % Progress.WEEKLY_QUEST_XP)
	check(Progress.claim("d:not_a_quest", 0) == 0 and Progress.claim("late:nothing", 0) == 0 and Progress.claim("junk", 0) == 0, "nothing else can be claimed")
	Progress.reset_memory()
	check(Progress.claim("d:" + str(Progress.quests(false)[0][0]), 0) == 0, "an unfinished quest can't be claimed")
	# midnight comes before the claim: it's kept, not lost
	for n in 20:
		Progress.apply_award({"v": 1, "xp": 0, "why": [], "ev": ev}, 0)
	Progress.data()["qday"] = Progress.today() - 1
	Progress.data()["qd_done"] = Progress.quests(false, Progress.today() - 1).map(func(x): return x[0])
	Progress.data()["qd_claimed"] = []
	var late := Progress.late_quests()
	check(late.size() == Progress.DAILY_QUESTS and Progress.quest_status(false).all(func(x): return not x[3]), "yesterday's unclaimed quests wait under 'Finished earlier'; today's start over")
	check(Progress.claim(late[0][2], 0) == Progress.DAILY_QUEST_XP and Progress.late_quests().size() == Progress.DAILY_QUESTS - 1, "a late one claims once")
	# a file saved before claiming existed: its finished quests were already paid
	var secret := Crypto.new().generate_random_bytes(32)
	var old := Progress.fresh()
	for k in ["qd_claimed", "qw_claimed", "late", "all_items"]:
		old.erase(k)
	old["qday"] = Progress.today()
	old["qd_done"] = [Progress.quests(false)[0][0]]
	var back := Progress.unseal(Progress.seal(old, secret), secret)
	check(back["qd_claimed"] == back["qd_done"] and not back["qd_done"].is_empty(), "an older save's finished quests count as claimed (no double pay)")


func _no_xp() -> void:
	check(Progress.no_xp_note(2, false, false).contains("1 more person"), "2 players: the round-end line asks for 1 more person (%s)" % Progress.no_xp_note(2, false, false))
	check(Progress.no_xp_note(1, false, true).contains("2 more people"), "alone: 2 more people")
	check(Progress.no_xp_note(3, false, false) == "" and Progress.no_xp_note(5, true, false) == "", "a paying round or a Creative test round: no line")


# The quest panel (main menu and lobby): a finished quest's Claim button pays it.
func _panel() -> void:
	Unlocks.force_all = false
	Progress.reset_memory()
	_start()
	var p := QuestPanel.new()
	root.add_child(p)
	await process_frame
	await process_frame
	check(p.visible and _find(p, "Claim").is_empty(), "the panel shows with nothing to claim yet")
	for n in 20:
		Progress.apply_award({"v": 1, "xp": 0, "why": [], "ev": {"round": 1, "angel": 1, "demon": 1, "catches": 6, "survived": 1, "won": 1}}, 0)
	p.refresh()
	await process_frame
	var buttons := _find(p, "Claim")
	check(buttons.size() == Progress.DAILY_QUESTS + Progress.WEEKLY_QUESTS, "a Claim button for each finished quest (%d)" % buttons.size())
	(buttons[0] as Button).pressed.emit()
	await process_frame
	await process_frame
	check(int(Progress.data()["total_xp"]) == Progress.DAILY_QUEST_XP and _find(p, "Claim").size() == buttons.size() - 1, "pressing Claim pays it and the button goes")
	Progress.data()["vouchers"] = 1
	p.refresh()
	await process_frame
	check(not _find(p, "Voucher").is_empty(), "a voucher shows as 'Voucher ready'")
	p.queue_free()


func _find(n: Node, what: String) -> Array:
	var out := []
	for c in n.get_children():
		if c is Button and c.name.begins_with(what) and c.is_inside_tree() and not c.is_queued_for_deletion():
			out.append(c)
		out += _find(c, what)
	return out


# Saved looks (Ted, Dec 14: "I lost my Saved looks"): daily backups, kept as saved, restored beside yours.
func _backups() -> void:
	LookBackups.dir_override = "user://test_unlocks_backups"
	for n in LookBackups._files():
		DirAccess.remove_absolute(LookBackups.dir().path_join(n))
	var a := {"name": "Look 1", "team": "angel", "outfit": {"head": "NotASkinAnyMore", "upper": "AngelNovice", "lower": "AngelNovice", "crown": "halo", "trail": "holy_light", "skin": "natural"}}
	var b := {"name": "Look 2", "team": "demon", "outfit": Characters.default_outfit("demon")}
	var day := 86400.0
	var t0 := Time.get_unix_time_from_system() - 20 * day
	LookBackups.keep([a, b], t0)
	var l := LookBackups.list()
	check(l.size() == 1 and int(l[0]["count"]) == 2, "a day's backup is made (%s)" % str(l))
	LookBackups.keep([a], t0 + 60)
	check(int(LookBackups.list()[0]["count"]) == 2, "a delete never shrinks that day's backup")
	var c := {"name": "Look 3", "team": "angel", "outfit": Characters.default_outfit("angel")}
	LookBackups.keep([a, c], t0 + 120)
	check(int(LookBackups.list()[0]["count"]) == 3, "a look added that day goes in too")
	for i in range(1, 14):
		LookBackups.keep([a, b, c], t0 + i * day)
	check(LookBackups.list().size() == LookBackups.KEEP, "only the newest %d days are kept" % LookBackups.KEEP)
	LookBackups.keep([], t0 + 15 * day)
	check(LookBackups.list().size() == LookBackups.KEEP and LookBackups.list()[0]["day"] != "", "no looks: nothing written")
	var r := LookBackups.restore(LookBackups.list()[0]["path"], [b])
	check(int(r[1]) == 2 and r[0].size() == 3 and r[0][0] == b, "restoring adds the missing looks beside yours (%d)" % int(r[1]))
	check(r[0].any(func(x): return x["outfit"].get("head") == "NotASkinAnyMore"), "a look with a piece the game doesn't know is kept as saved")
	check(int(LookBackups.restore(LookBackups.list()[0]["path"], r[0])[1]) == 0, "restoring again adds nothing")
	var names := {}
	for x in r[0]:
		names[x["name"]] = true
	check(names.size() == r[0].size(), "restored looks get names of their own")
	check(Characters.own_outfit(a["outfit"], "angel")["head"] != "NotASkinAnyMore", "...and it's worn with a stand-in for the unknown piece")
	# a name given, changed or taken away (Dec 29)
	check(LookBackups.called(b) == "" and LookBackups.called({"name": "Look"}) == "" and LookBackups.called({}) == "" and LookBackups.called({"name": "Look 12"}) == "" and LookBackups.called({"name": "Look at me"}) == "Look at me"
			and LookBackups.called({"name": "Bob"}) == "Bob", "\"Look 2\" is no name, \"Look at me\" is one")
	check(LookBackups.free_name("Bob", ["Bob", "Bob 2"]) == "Bob 3" and LookBackups.free_name(" Bob ", ["Look 1"]) == "Bob" and LookBackups.free_name("", ["Look 1", "Look 3"]) == "Look 2",
			"a name of one's own for each (%s, %s)" % [LookBackups.free_name("Bob", ["Bob", "Bob 2"]), LookBackups.free_name("", ["Look 1", "Look 3"])])
	var late := t0 + 16 * day
	LookBackups.keep([b, c], late)
	var named := b.duplicate(true)
	named["name"] = "Bob"
	LookBackups.keep([named, c], late + 60)
	var top: Dictionary = LookBackups.list()[0]
	check(int(top["count"]) == 2 and LookBackups._read(top["path"]).map(func(x): return x["name"]) == ["Bob", "Look 3"], "a look named later that day: named in that day's backup, and in it once")
	var bob := {"name": "Bob", "team": "angel", "outfit": Characters.default_outfit("angel")}
	bob["outfit"]["crown"] = "none"
	r = LookBackups.restore(top["path"], [bob])
	check(r[0].map(func(x): return x["name"]) == ["Bob", "Bob 2", "Look 1"] and r[0][0] == bob, "brought back beside another Bob: Bob 2, and the one without a name still has none (%s)" % [r[0].map(func(x): return x["name"])])
	for n in LookBackups._files():
		DirAccess.remove_absolute(LookBackups.dir().path_join(n))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LookBackups.dir()))
	LookBackups.dir_override = ""


func _quests() -> void:
	var a := Progress.quests(false, 20000)
	check(a == Progress.quests(false, 20000) and a.size() == Progress.DAILY_QUESTS, "a day's quests are the same for everyone")
	check(_unique(a.map(func(q): return q[0])) == a.size(), "no quest twice in a day")
	check(Progress.quests(true, 3000).size() == Progress.WEEKLY_QUESTS, "a week has %d quests" % Progress.WEEKLY_QUESTS)
	Progress.reset_memory()
	var ev := {"round": 1, "angel": 1, "demon": 1, "catches": 6, "survived": 1, "won": 1}
	var got := []
	var paid := 0
	for n in 20:
		var r := Progress.apply_award({"v": 1, "xp": 0, "why": [], "ev": ev}, 0)
		got += r["quests"]
		paid += int(r["xp"])
	check(got.size() == Progress.DAILY_QUESTS + Progress.WEEKLY_QUESTS, "every quest finishes once (%d), from host events only" % got.size())
	check(Progress.quest_status(false).all(func(q): return q[3]), "today's quests show as done")
	check(paid == 0 and int(Progress.data()["total_xp"]) == 0, "a finished quest pays nothing until it's claimed")
