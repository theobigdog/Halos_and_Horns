# Vouchers and the Inventory (menu_wardrobe.gd, voucher_panel.gd, owned_page.gd): blessings and flames shown as they really are, how many of each
# piece you own, and the renamed Vintage Virago (her inner id, saved looks and codes stay).
#   godot --headless -s res://tests/test_my_pieces.gd
extends SceneTree

const Unlocks = preload("res://scripts/unlocks.gd")
const Progress = preload("res://scripts/progress.gd")
const VoucherPanel = preload("res://scripts/voucher_panel.gd")
const BlessingPreview = preload("res://scripts/blessing_preview.gd")
const Characters = preload("res://scripts/characters.gd")
const OwnedPage = preload("res://scripts/owned_page.gd")
const LootTable = preload("res://scripts/loot_table.gd")

var fails := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		fails += 1


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	Unlocks.force_all = false
	_start()
	await _cards()
	_counts()
	_list()
	await _page()
	await _windows()
	_name()
	await _keep_saved()
	print("ALL PASSED" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)


func _start() -> void:
	Progress.reset_memory()
	Progress.data()["home"] = {"angel": "AngelNovice", "demon": "DemonScamp"}
	Unlocks.grant(Unlocks.starter_items("angel", "AngelNovice") + Unlocks.starter_items("demon", "DemonScamp"), false)


func lives(under: Node) -> Array:
	return under.find_children("*", "SubViewport", true, false).filter(func(v): return v is BlessingPreview)


# Every blessing and flame on a voucher's card is the real thing, not a patch of its color.
func _cards() -> void:
	var bad := []
	var n := 0
	for it in Unlocks.every_item():
		if it["kind"] != "trail":
			continue
		n += 1
		var card: Button = VoucherPanel.choice_card(it)
		get_root().add_child(card)
		var l := lives(card)
		var shown := card.find_children("*", "TextureRect", true, false)
		if l.size() != 1 or l[0].kind != it["value"] or l[0].role != it["role"] or shown.is_empty() or not shown[0].texture is ViewportTexture:
			bad.append(it["id"])
		elif it["role"] == "demon" and not l[0].flame_color.is_equal_approx(Characters.trail_color("demon", {"trail": it["value"]})):
			bad.append(it["id"] + " (its color)")
		card.free()
	check(n >= 40 and bad.is_empty(), "all %d blessings and flames: a voucher's card shows the real throw or fire %s" % [n, bad])
	var piece: Button = VoucherPanel.choice_card(Unlocks.item("angel:crown:halo"))
	check(lives(piece).is_empty(), "a halo's card has its picture, and nothing running")
	piece.free()
	# (nothing burns behind shut menus)
	var p := HBoxContainer.new()
	get_root().add_child(p)
	for id in ["angel:trail:feather", "demon:trail:magma", "demon:trail:blue"]:
		p.add_child(VoucherPanel.choice_card(Unlocks.item(id)))
	for f in 5:
		await process_frame
	var l := lives(p)
	check(l.size() == 3 and l.all(func(v): return v.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE), "three on a voucher: drawn only while they can be seen")
	var fires := l.filter(func(v): return v.role == "demon")
	check(fires.all(func(v): return v._flames.emitting), "the flames burn")
	p.visible = false
	for f in 3:
		await process_frame
	check(fires.all(func(v): return not v._flames.emitting) and l.filter(func(v): return v.role == "angel")[0]._shot == null, "out of sight: no fire, nothing thrown")
	p.free()


func _counts() -> void:
	_start()
	var t := Unlocks.tally()
	check(t["kinds"] == Progress.data()["owned"].size() and t["spare"] == 0 and t["all"] == Unlocks.every_item().size() and not t["code"], "a new player: %d of %d, nothing spare" % [t["kinds"], t["all"]])
	for i in 3:
		_win("demon:trail:magma")
	_win("angel:crown:halo_star")
	t = Unlocks.tally()
	check(Unlocks.copies("demon:trail:magma") == 3 and Unlocks.copies("angel:crown:halo_star") == 1 and t["spare"] == 2, "three of one from vouchers: x3, two to spare")
	# (an everything-code, and something that came out after it was used: the first one won used to vanish into the code's)
	_start()
	Progress.data()["all_items"] = true
	_win("demon:trail:magma")
	check(Unlocks.copies("demon:trail:magma") == 2 and Progress.data()["owned"].count("demon:trail:magma") == 1, "with an everything-code, one won on top is counted (x%d)" % Unlocks.copies("demon:trail:magma"))
	t = Unlocks.tally()
	check(t["code"] and t["kinds"] == t["all"] and t["spare"] == 1, "...and the page can tell what the code gave")


func _win(id: String) -> void:
	Progress.data()["vouchers"] = 1
	Progress.data()["offer"] = [id, "angel:skin:gold", "demon:trail:blue"]
	check(Unlocks.pick(id), "won %s" % id)


# What the Inventory lists and in what order (owned_page.gd listed, behind: no page needed).
func _list() -> void:
	_start()
	for id in ["demon:trail:magma", "demon:trail:magma", "demon:trail:magma", "demon:trail:venom_flame", "demon:trail:venom_flame", "demon:trail:gold", "angel:crown:halo"]:
		_win(id)
	var all: Array = OwnedPage.listed()
	check(all.size() == Progress.data()["owned"].size() and all.size() > 0, "with nothing chosen, everything both teams own is listed (%d)" % all.size())
	var ids := func(l: Array) -> Array: return l.map(func(e): return e["item"]["id"])
	var counts := {}
	for e in all:
		counts[e["item"]["id"]] = e["copies"]
	check(counts["demon:trail:magma"] == 3 and counts["demon:trail:venom_flame"] == 2 and counts["demon:trail:gold"] == 1 and counts["angel:crown:halo"] == 2, "each with how many there are")
	# keep 1: two or more; keep 2: three or more; and so on
	var over := range(0, OwnedPage.KEEP_MOST + 1).map(func(k): return OwnedPage.listed("", [], [], k).size())
	check(over.slice(1, 4) == [3, 1, 0] and ids.call(OwnedPage.listed("", [], [], 2)) == ["demon:trail:magma"], "keep 1 lists what there are 2 or more of, keep 2 what there are 3 or more of %s" % [over])
	var edge := true
	for k in range(1, OwnedPage.KEEP_MOST + 1):
		Progress.data()["copies"]["angel:crown:halo"] = k
		edge = edge and not "angel:crown:halo" in ids.call(OwnedPage.listed("", [], [], k))
		Progress.data()["copies"]["angel:crown:halo"] = k + 1
		edge = edge and "angel:crown:halo" in ids.call(OwnedPage.listed("", [], [], k)) and OwnedPage.to_spare(k + 1, k) == 1
	check(edge and OwnedPage.to_spare(1, 3) == 0, "...for every number from 1 to %d, and what is over that is to spare" % OwnedPage.KEEP_MOST)
	# the order is the same whatever the counts are
	Progress.data()["all_items"] = true
	var plain: Array = ids.call(OwnedPage.listed())
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for id in plain:
		Progress.data()["copies"][id] = rng.randi_range(1, 9)
	check(ids.call(OwnedPage.listed()) == plain, "how many there are never moves a piece")
	var left: Array = ids.call(OwnedPage.listed("", [], [], 3))
	check(left == plain.filter(func(i): return Unlocks.copies(i) > 3) and left.size() > 50, "...nor does leaving out what is not to spare (%d of %d left)" % [left.size(), plain.size()])
	# every choice, alone and together: exactly those pieces, and behind() says how many before they are pressed
	var wrong := []
	for role in ["", "angel", "demon"]:
		for kinds in [[], ["crown"], ["body"], ["trail"], ["head", "skin"]]:
			for rare in [[], [4], [1, 3]]:
				var want := []
				for i: String in plain:
					if (role == "" or i.begins_with(role)) and (kinds.is_empty() or i.get_slice(":", 1) in kinds) and (rare.is_empty() or LootTable.tier_of(i) in rare) and Unlocks.copies(i) > 2:
						want.append(i)
				if ids.call(OwnedPage.listed(role, kinds, rare, 2)) != want:
					wrong.append([role, kinds, rare])
				var c: Dictionary = OwnedPage.behind(role, kinds, rare, 2)
				for r in c["teams"]:
					if c["teams"][r] != OwnedPage.listed(r, kinds, rare, 2).size():
						wrong.append(["team", r, role, kinds, rare])
				for s in c["slots"]:
					if c["slots"][s] != OwnedPage.listed(role, [] if s == "" else [s], rare, 2).size():
						wrong.append(["slot", s, role, kinds, rare])
				for t in c["tiers"]:
					if c["tiers"][t] != OwnedPage.listed(role, kinds, [t], 2).size():
						wrong.append(["tier", t, role, kinds, rare])
	check(wrong.is_empty(), "team, slots, rarities and spares together list what they say, and each choice knows how many are behind it %s" % [wrong.slice(0, 4)])
	_wardrobe_order(plain)
	_start()


# "They should be inline with all the other items": the Wardrobe's own cards, tab after tab, are in the Inventory's order.
func _wardrobe_order(plain: Array) -> void:
	Unlocks.force_all = true
	var w = load("res://scripts/wardrobe.gd").new()
	get_root().add_child(w)
	var tabs: Array = w.SLOTS.map(func(s): return s[0])
	check(OwnedPage.SLOTS.map(func(s): return s[0]).filter(func(k): return k != "body") == tabs, "the slots follow each other as the Wardrobe's tabs do")
	var names := true
	for look in [["angel", "man"], ["angel", "woman"], ["demon", "man"], ["demon", "woman"]]:   # (dressed as each: a body's own pieces come first there)
		var team: String = look[0]
		var head: String = Characters.options("head", team).filter(func(o): return Characters.body_kind(str(o[0])) == look[1])[0][0]
		var worn := {"angel": Characters.default_outfit("angel"), "demon": Characters.default_outfit("demon")}
		worn[team] = Characters.with_body(worn[team], "head", head, team)
		w.team = team
		w.open(worn, [])
		var seen := {}
		var off := []
		for t in tabs.size():
			w._tabs.current_tab = t
			w._fill_tab()
			names = names and w._tabs.get_tab_title(t) == OwnedPage.slot_name(tabs[t], team)
			var got := []
			for c in w._grids[tabs[t]].get_children():
				var id := Unlocks.item_for(team, tabs[t], c.get_meta("value")) if c is Button else ""
				if id.get_slice(":", 1) == tabs[t] and not "FULL OUTFIT SWAP" in c.tooltip_text:   # (those are rated by the outfit they put on)
					got.append(id)
			seen[tabs[t]] = got.size()
			if got.is_empty() or got != plain.filter(func(i): return i in got):
				off.append(tabs[t])
		check(off.is_empty(), "%s, %s: every tab's cards are in the same order here %s (looked at: %s)" % [team, look[1], off, seen])
	check(names, "...under the same names")
	w.free()
	Unlocks.force_all = false


func _page() -> void:
	_start()
	for id in ["demon:trail:magma", "demon:trail:magma", "demon:trail:magma", "demon:trail:venom_flame", "demon:trail:venom_flame", "demon:trail:gold"]:
		_win(id)
	var was := var_to_str(Progress.data())
	OwnedPage.keep = 1
	var page = OwnedPage.new(Vector2(1800, 810))
	get_root().add_child(page)
	await _made(page)
	check(cards(page).map(func(c): return c[0]) == listed_ids(page) and cards(page).size() == Progress.data()["owned"].size() and page.team == "" and not page.spares,
			"it opens with everything both teams own (%d cards)" % cards(page).size())
	check(cards(page).all(func(c): return c[2] == "x%d" % c[1]) and cards(page).any(func(c): return c[0] == "demon:trail:magma" and c[1] == 3), "each card with its number")
	check("pieces, 3 to spare" in _words(page), "the page says how many are to spare")
	var over: Array = page._sheet.get_children().filter(func(c): return c.has_meta("over")).map(func(c): return c.get_meta("over"))
	check(over.slice(0, 4) == [["angel", "crown"], ["demon", "crown"], ["angel", "head"], ["demon", "head"]], "slot after slot, an angel's then a demon's %s" % [over])
	# the choices on the left is the team's own
	var said := func() -> Array: return page._slots.values().map(func(b): return b.text)   # ("All slots" is "Everything" since Dec 28)
	check(said.call() == ["Everything", "Halo / Horns", "Head", "Upper body", "Lower body", "Whole body", "Skin", "Blessing / Flame"], "both teams' slots %s" % [said.call()])
	page._teams["angel"].pressed.emit()
	await _made(page)
	check(said.call() == ["Everything", "Halo", "Head", "Upper body", "Lower body", "Skin", "Blessing"] and cards(page).all(func(c): return str(c[0]).begins_with("angel")), "Angel: the angel's %s" % [said.call()])
	page._slots["crown"].pressed.emit()
	page._teams["demon"].pressed.emit()
	await _made(page)
	check(said.call().slice(0, 2) == ["Everything", "Horns"] and said.call()[-1] == "Flame" and page.slot == "crown" and cards(page).map(func(c): return c[0]) == ["demon:crown:horns_nubs"],
			"Demon: the demon's, and the slot looked at stays %s" % [cards(page)])
	page._slots["body"].pressed.emit()
	page._teams["angel"].pressed.emit()
	check(page.slot == "" and page._slots[""].chosen, "...all of them again where the other team has no such slot")
	page._teams["angel"].pressed.emit()
	check(page.team == "" and page._teams[""].chosen and not page._teams["angel"].chosen, "pressing the team that is on goes back to both")
	# rarities: more than one at a time
	page._tiers[LootTable.tier_of("demon:trail:magma")].pressed.emit()
	page._tiers[LootTable.tier_of("demon:crown:horns_nubs")].pressed.emit()
	await _made(page)
	var want := [LootTable.tier_of("demon:trail:magma"), LootTable.tier_of("demon:crown:horns_nubs")]
	check(want[0] != want[1] and cards(page).size() > 1 and cards(page).all(func(c): return LootTable.tier_of(c[0]) in want) and page._tiers[want[0]].chosen and page._tiers[want[1]].chosen,
			"two rarities at once (%d cards)" % cards(page).size())
	for t in want:
		page._tiers[t].pressed.emit()
	await _made(page)
	check(cards(page).size() == Progress.data()["owned"].size(), "...and off again")
	# only spares, and how many of each are kept
	flip(page.find_child("Spares", true, false))
	await _made(page)
	check(cards(page).map(func(c): return c[0]) == ["demon:trail:magma", "demon:trail:venom_flame"] and behind(page._teams["angel"]) == "0" and behind(page._teams["demon"]) == "2",
			"only spares: the two there are more than one of; each team's button says how many are behind it")
	page.find_child("More", true, false).pressed.emit()
	await _made(page)
	var c0: Control = page._sheet.get_children().filter(func(c): return c.has_meta("id"))[0]
	check(cards(page).map(func(c): return c[0]) == ["demon:trail:magma"] and OwnedPage.keep == 2 and page._kept.text == "2", "keep 2: only what there are three of")
	check(c0.get_meta("spare") == 1 and "1 to spare" in _words(c0) and "You have 3: 1 to spare if you keep 2" in c0.tooltip_text, "its card and its tooltip say one is to spare (%s)" % c0.tooltip_text.get_slice("\n", 3))
	page.find_child("More", true, false).pressed.emit()
	check(cards(page).is_empty() and page._none.visible and "no more than 3" in page._none.text, "nothing to spare: said in words")
	for i in 12:
		page.set_keep(OwnedPage.keep + 1)
	check(OwnedPage.keep == OwnedPage.KEEP_MOST and page._more.disabled, "up to %d" % OwnedPage.KEEP_MOST)
	for i in 12:
		page.set_keep(OwnedPage.keep - 1)
	check(OwnedPage.keep == 1 and page._less.disabled, "and down to 1")
	page.free()
	# everything at once: only the cards in sight and near it, a few milliseconds at a time; the others as they come near
	Progress.data()["all_items"] = true
	page = OwnedPage.new(Vector2(1800, 810))
	get_root().add_child(page)
	var first := cards(page).size()
	while page._busy:
		await process_frame
	var near := cards(page).size()
	var all: int = OwnedPage.listed().size()
	await _made(page)
	check(first <= near and near < all / 4 and cards(page).map(func(c): return c[0]) == listed_ids(page) and all > 500, "%d pieces: %d cards at first, %d once those near are made, all of them after a scroll through" % [all, first, near])
	check(cards(page).all(func(c): return c[1] == Unlocks.copies(c[0]) and c[1] >= 1) and "Your code gives x1 of everything. 3 to spare" in _words(page), "with an everything-code each shows at least x1, and the page says where that is from")
	page.free()
	Progress.data()["all_items"] = false
	check(var_to_str(Progress.data()) == was, "looking at it changes nothing you own")


# Every card made: scrolled through from the top to the bottom (they are made as they come near).
func _made(page) -> void:
	var y := 0
	while y <= page._sheet.custom_minimum_size.y:
		page._make_near(y)
		while page._busy:
			page._make_near(y)
		y += 300
	await process_frame


func behind(b: Button) -> String:
	return b.find_child("Count", true, false).text


func flip(b: Button) -> void:
	b.button_pressed = not b.button_pressed
	b.pressed.emit()


func listed_ids(page) -> Array:
	return OwnedPage.listed(page.team, [] if page.slot == "" else [page.slot], page.tiers, OwnedPage.keep if page.spares else 0).map(func(e): return e["item"]["id"])


# [id, copies, "x2"] of every card made, from the top down
func cards(page) -> Array:
	var all: Array = page._sheet.get_children().filter(func(c): return c.has_meta("id"))
	all.sort_custom(func(a, b): return a.position.y < b.position.y or a.position.y == b.position.y and a.position.x < b.position.x)
	return all.map(func(c): return [c.get_meta("id"), c.get_meta("copies"),
			c.find_children("*", "Label", true, false).map(func(l): return l.text).filter(func(t): return t.begins_with("x") and t.substr(1).is_valid_int()).front()])


# How many of each to keep is a setting like any other: there again at the next start, and no part of what you own.
func _keep_saved() -> void:
	var main = load("res://main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	main.SafeFile.forget(main.SETTINGS_PATH)
	main._settings = ConfigFile.new()
	main._load_settings()
	check(OwnedPage.keep == 1, "somebody new keeps one of each")
	var page = OwnedPage.new(Vector2(1800, 810))
	get_root().add_child(page)
	page.set_keep(4)
	page.free()
	OwnedPage.keep = 1
	main._settings = ConfigFile.new()
	main._load_settings()
	check(OwnedPage.keep == 4 and not "keep" in Progress.data(), "keep 4 is still 4 at the next start (%d)" % OwnedPage.keep)
	main._settings.set_value("inventory", "keep", 400)
	main.SafeFile.save_config(main._settings, main.SETTINGS_PATH)
	main._settings = ConfigFile.new()
	main._load_settings()
	check(OwnedPage.keep == OwnedPage.KEEP_MOST, "...and never more than %d" % OwnedPage.KEEP_MOST)
	OwnedPage.keep = 1
	main.SafeFile.forget(main.SETTINGS_PATH)
	main.free()


func _words(n: Node) -> String:
	return " | ".join(n.find_children("*", "Label", true, false).map(func(l): return l.text))


# In the menus: from the quests to the Inventory, from there to a voucher waiting, and what is won can be put on.
func _windows() -> void:
	_start()
	var main = load("res://main.tscn").instantiate()
	get_root().add_child(main)
	for f in 5:
		await process_frame
	var m = main.menus
	m.open("main")
	Progress.data()["vouchers"] = 2
	Progress.data()["offer"] = []
	m.go("me")
	await process_frame
	check(m.press("Your inventory") and m.at("inventory"), "the Inventory opens from the quests")
	await process_frame
	var page = m.find_children("Inventory", "", true, false).filter(func(c): return c.get_script() == OwnedPage)[0]
	check(m.press("2 vouchers ready") and "stay until you choose" in m.words(), "...a voucher waiting is one click away")
	var keep: Button = m.find_child("Keep", true, false)
	var offer: Array = Unlocks.voucher_offer()
	check(keep.disabled and keep.text == "Click one of the three", "nothing can be kept before one is clicked")
	var three: Array = m.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("label") and b.is_visible_in_tree())
	check(three.map(func(b): return b.get_meta("id")) == offer.map(func(i): return i["id"]) and three.size() == 3, "the three of Unlocks.voucher_offer, in order")
	three[1].pressed.emit()
	check(not keep.disabled and keep.text == "Keep %s  (%s)" % [offer[1]["label"], load("res://scripts/voucher_panel.gd").kind_name(offer[1]).to_lower()] and Progress.data()["vouchers"] == 2 and Unlocks.copies(offer[1]["id"]) == 0, "clicking one only chooses it: \"%s\"" % keep.text)
	three[2].pressed.emit()
	m.shut()
	check(Progress.data()["vouchers"] == 2 and m.at("inventory"), "shut without keeping: the voucher is still there")
	await process_frame
	m.press("2 vouchers ready")
	await process_frame
	check(m.find_child("Keep", true, false).disabled and Unlocks.voucher_offer().map(func(i): return i["id"]) == offer.map(func(i): return i["id"]), "...with the same three, none of them chosen")
	three = m.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("label") and b.is_visible_in_tree())
	three[1].pressed.emit()
	m.find_child("Keep", true, false).pressed.emit()
	await process_frame
	check(Progress.data()["vouchers"] == 1 and Unlocks.copies(offer[1]["id"]) == 1 and "It's yours." in m.words() and offer[1]["label"] in m.words()
			and load("res://scripts/voucher_panel.gd").kind_text(offer[1]) in m.words(), "kept: it's yours, for one voucher, and the window says what kind of thing it is")
	page = m.find_children("Inventory", "", true, false).filter(func(c): return c.get_script() == OwnedPage and not c.is_queued_for_deletion())[0]
	check(OwnedPage.listed().any(func(e): return e["item"]["id"] == offer[1]["id"]) and "1 voucher ready" in _texts(page), "...the Inventory under it has it already")
	check(m.button("Use the next voucher") != null and m.button("Wear it now") != null, "...the next voucher and wearing it are one click away")
	m.shut()
	main.queue_free()
	await process_frame


func _texts(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).map(func(b): return b.text)


# The renamed one: a new name to read, the same id underneath.
func _name() -> void:
	var it := Unlocks.item("demon:head:Jess")
	check(it.get("label", "") == "Vintage Virago", "Vintage Virago is her name (%s)" % it.get("label", ""))
	var bad := Unlocks.every_item().filter(func(i): return "Vixen" in str(i["label"])).map(func(i): return i["id"])
	check(bad.is_empty(), "nobody in the catalogue is a Vixen any more %s" % [bad])
	Unlocks.force_all = true
	var o := Characters.clean_outfit({"crown": "horns_sass", "head": "Jess", "upper": "Jess", "lower": "Jess", "trail": "fire"}, "demon")
	Unlocks.force_all = false
	check(o["head"] == "Jess" and o["upper"] == "Jess" and o["lower"] == "Jess", "a look saved as her is still her %s" % [o])
	var steam: Array = JSON.parse_string(FileAccess.get_file_as_string("res://steam/itemdefs.json"))["items"]
	check(steam.filter(func(i): return str(i.get("name", "")).begins_with("Vintage Virago (Demon ")).size() == 3, "her three pieces have the new name for Steam")
