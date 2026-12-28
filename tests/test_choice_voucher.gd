# The special voucher (progress.gd give_choice, unlocks.gd pick_choice, choice_page.gd): one single piece of the player's
# own choice. Given once for each reason, ever, also after a restart and after it was spent; on offer is every head, top,
# bottom, crown and blessing or flame you don't own, and never a whole body, a color or the owner-only set; a click on a
# card spends nothing, the button does; the piece comes and the voucher goes in one save; Escape; the Quests panel's button.
#   godot --headless -s res://tests/test_choice_voucher.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const SaraSet = preload("res://scripts/sara/sara_set.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const Progress = preload("res://scripts/progress.gd")
const SafeFile = preload("res://scripts/safe_file.gd")
const LootTable = preload("res://scripts/loot_table.gd")
const VoucherPanel = preload("res://scripts/voucher_panel.gd")
const ChoicePage = preload("res://scripts/choice_page.gd")
const QuestPanel = preload("res://scripts/quest_panel.gd")
const NetGame = preload("res://scripts/net_game.gd")
const FILE := "user://test_choice_voucher.dat"
const WHY := "a_test"

var fails := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		fails += 1


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	SaraSet.force_owned = false
	Unlocks.force_all = false
	_offered()
	_file()
	_one_save()
	_wearing()
	await _page()
	await _signals()
	await _nothing_left()
	await _quests()
	_others()
	print("ALL PASSED" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)


func _start() -> void:
	Progress.reset_memory()
	for role in ["angel", "demon"]:
		Unlocks.choose_starters(role, Unlocks.STARTERS[role].slice(0, 2))


func _ids(role: String) -> Array:
	return Unlocks.choice_items(role).map(func(i): return str(i["id"]))


func _offered() -> void:
	_start()
	for role in ["angel", "demon"]:
		var on := _ids(role)
		var n := {}
		for id in on:
			var k: String = id.get_slice(":", 1)
			n[k] = n.get(k, 0) + 1
		var all := Unlocks.catalogue(role)
		var left_out := all.filter(func(i): return not str(i["id"]) in on)
		check(n.keys().size() == 5 and ["head", "upper", "lower", "crown", "trail"].all(func(k): return n.get(k, 0) > 10), "%s: single pieces of every kind (%d: %s)" % [role, on.size(), n])
		check(left_out.all(func(i): return i["kind"] in ["body", "skin"] or str(i["id"]) in Progress.data()["owned"]), "%s: all there is but whole bodies, colors and what is owned already" % role)
		check(not on.any(func(i): return ":body:" in i or ":skin:" in i), "%s: no whole body, no color" % role)
		check(on.all(func(i): return Unlocks.item(i) != {} and LootTable.has_tier(i) and not i in Progress.data()["owned"]), "%s: each is something the other vouchers deal too, and not yours yet" % role)
		check(range(5).all(func(t): return on.any(func(i): return LootTable.tier_of(i) == t)), "%s: of every rarity" % role)
		var hers := [SaraSet.NAME] + SaraSet.TALL_BODY.values() + SaraSet.TALL_CROWN.values() + [SaraSet.CROWN, SaraSet.SKIN]
		check(not on.any(func(i): return hers.any(func(h): return str(h) != "" and i.ends_with(":" + str(h)))), "%s: nothing of the owner-only set" % role)
	check(Unlocks.item("demon:body:Krampus") != {}, "(there are whole bodies to leave out)")
	for id in ["demon:body:Krampus", "angel:skin:gold", "angel:crown:none", "angel:crown:not_there", "", Progress.data()["owned"][0]]:
		Progress.data()["choices"] = {WHY: ""}
		var was := var_to_str(Progress.data())
		check(not Unlocks.pick_choice(id) and var_to_str(Progress.data()) == was, "it can't be spent on %s, and is still there" % ("nothing" if id == "" else id))
	Progress.data()["choices"] = {}
	check(not Unlocks.pick_choice(_ids("angel")[0]) and _ids("angel").size() > 0, "no voucher, no piece")


func _reload() -> Dictionary:
	Progress._loaded = false
	return Progress.data()


func _to_file() -> void:
	SafeFile.forget(FILE)
	Progress.path_override = FILE
	Progress.secret_override = Crypto.new().generate_random_bytes(32)
	_reload()
	for role in ["angel", "demon"]:
		Unlocks.choose_starters(role, Unlocks.STARTERS[role].slice(0, 2))


func _no_file() -> void:
	SafeFile.forget(FILE)
	Progress.path_override = ""
	Progress.secret_override = PackedByteArray()
	Progress.reset_memory()


# Through a file: every step is there after the game is started again.
func _file() -> void:
	_to_file()
	check(Progress.choices_left() == 0 and Progress.next_choice() == "", "nobody starts with one")
	check(Progress.give_choice(WHY) and Progress.choices_left() == 1, "the first time it is given")
	check(not Progress.give_choice(WHY) and Progress.choices_left() == 1, "...and not a second time")
	_reload()
	check(Progress.choices_left() == 1 and not Progress.give_choice(WHY), "the game closed before it was used: it is still there, and still only one")
	check(int(Progress.data()["vouchers"]) == 0, "it isn't one of the others")
	var id: String = _ids("demon")[0]
	check(Unlocks.pick_choice(id) and Unlocks.owns_id(id) and Unlocks.copies(id) == 1 and Progress.choices_left() == 0, "spent: the piece is yours (%s)" % id)
	check(not Unlocks.pick_choice(_ids("demon")[0]), "...and it can't be spent twice")
	_reload()
	check(Unlocks.owns_id(id) and Progress.choices_left() == 0 and Progress.data()["choices"] == {WHY: id}, "started again: the piece is there, the voucher isn't")
	check(not Progress.give_choice(WHY) and Progress.choices_left() == 0, "it can't be earned again once it is spent")
	check(not Progress.give_choice("") and Progress.give_choice("another_test") and Progress.choices_left() == 1, "another reason gives one of its own")
	var old := Progress.fresh()   # (saved before there were any)
	old.erase("choices")
	var back := Progress.unseal(Progress.seal(old, Progress.secret_override), Progress.secret_override)
	check(back.get("choices", null) == {}, "progress from before there were any opens as always")
	_no_file()


# What the page says about wearing a piece is what the Wardrobe then does.
func _wearing() -> void:
	for own in ["the starters", "a men's outfit too"]:
		_start()
		if own != "the starters":
			for role in ["angel", "demon"]:
				var man := ""
				for o in Characters.options("head", role):
					if man == "" and Characters.body_kind(str(o[0])) == "man" and Characters.with_body(Unlocks.home_outfit(role), "head", str(o[0]), role)["upper"] == str(o[0]):
						man = str(o[0])
				Unlocks.grant(["%s:head:%s" % [role, man], "%s:upper:%s" % [role, man], "%s:lower:%s" % [role, man]], false)
		var wrong := []
		var now := 0
		var later := 0
		for role in ["angel", "demon"]:
			var from := [Unlocks.home_outfit(role)]   # (every whole outfit you own, as something to be wearing already)
			for o in Characters.options("head", role):
				var w := Characters.with_body(from[0], "head", str(o[0]), role)
				if Unlocks.look_owned(w, role):
					from.append(w)
			for it in Unlocks.choice_items(role):
				var says: bool = Unlocks.waits_for_body(it) == ""
				Progress.data()["owned"].append(it["id"])
				var goes := false
				for o in Characters.options(it["kind"], role):
					if Unlocks.item_for(role, it["kind"], o[0]) != it["id"]:
						continue
					for f in from:
						var w := Characters.with_body(f, it["kind"], str(o[0]), role) if it["kind"] in Characters.BODY_SLOTS else Characters.clean_outfit(f.merged({it["kind"]: o[0]}, true), role)
						goes = goes or not Unlocks.card_locked(role, it["kind"], o[0], w) and Characters.own_outfit(w, role)[it["kind"]] == w[it["kind"]]
				Progress.data()["owned"].erase(it["id"])
				now += int(goes)
				later += int(not goes)
				if goes != says:
					wrong.append(it["id"])
		check(wrong.is_empty() and now > 0 and later > 0, "with %s: %d pieces can go on at once, %d not yet, and the page says which %s" % [own, now, later, wrong.slice(0, 5)])


# At each step of the save, what a start right then would find.
func _one_save() -> void:
	_to_file()
	Progress.give_choice(WHY)
	var id: String = _ids("angel")[0]
	var good := func(b: PackedByteArray) -> bool: return not Progress.unseal(b, Progress.secret_override).is_empty()
	var found := []
	var look := func() -> void:
		var d := Progress.unseal(SafeFile.read(FILE, good), Progress.secret_override)
		found.append([d.get("choices", {}).get(WHY, "gone") == "", id in d.get("owned", [])])
	var saves := Progress._saves
	SafeFile.between = look
	var ok := Unlocks.pick_choice(id)
	SafeFile.between = Callable()
	look.call()
	check(ok and Progress._saves == saves + 1, "the piece and the voucher are one save")
	check(found.size() >= 2 and found.all(func(f): return f[0] != f[1]) and found[0] == [true, false] and found[-1] == [false, true], "stopped anywhere in it: the voucher or the piece, never both, never neither %s" % [found])
	_no_file()


func _page_of(p) -> Node:
	var l: Array = p.find_children("*", "", true, false).filter(func(c): return c.get_script() == ChoicePage and not c.is_queued_for_deletion())
	return l[0] if not l.is_empty() else null


func _words(n: Node) -> String:
	return " | ".join(n.find_children("*", "Label", true, false).map(func(l): return l.text))


func _all_cards(page) -> Array:
	for f in 2000:
		if page._left.is_empty():
			break
		await process_frame
	return page._grid.get_children()


func _click(b: Button) -> void:
	b.button_pressed = true
	b.pressed.emit()


func _page() -> void:
	_start()
	Progress.give_choice(WHY)
	ChoicePage.team = "angel"
	ChoicePage.kind = "head"
	var host := Control.new()
	get_root().add_child(host)
	var changed := [0]
	var p = VoucherPanel.open_choice(host, func(): changed[0] += 1)
	await process_frame
	var page := _page_of(p)
	check(page != null and "One piece, your pick" in _words(p), "it opens on its own page")
	for role in ["angel", "demon"]:
		_click(page._teams[role])
		for k in ChoicePage.KINDS:
			_click(page._kinds[k])
			var cards: Array = await _all_cards(page)
			var want := _ids(role).filter(func(i): return i.get_slice(":", 1) == k)
			var got := cards.map(func(c): return c.get_meta("id"))
			var tiers := got.map(func(i): return LootTable.tier_of(i))
			var sorted := tiers.duplicate()
			sorted.sort()
			sorted.reverse()
			var same := want.duplicate()
			same.sort()
			var g2 := got.duplicate()
			g2.sort()
			check(g2 == same and tiers == sorted and ("(%d)" % want.size()) in page._kinds[k].text, "%s, %s: a card for each, the rarest first (%d)" % [role, page._kinds[k].text, got.size()])
	_click(page._kinds["upper"])
	var cards: Array = await _all_cards(page)
	var was := var_to_str(Progress.data())
	check(page._keep.disabled, "nothing picked out: nothing to keep")
	_click(cards[3])
	_click(cards[1])
	var id: String = cards[1].get_meta("id")
	check(not page._keep.disabled and Unlocks.item(id)["label"] in page._keep.text and "demon top" in page._keep.text, "a card picked out: the button says which (%s)" % page._keep.text)
	check(var_to_str(Progress.data()) == was and Progress.choices_left() == 1, "...and that alone spends nothing")
	check((page._but.text != "") == (Unlocks.waits_for_body(Unlocks.item(id)) != ""), "...with a word about wearing it, if it can't go on yet (%s)" % page._but.text)
	_click(page._kinds["crown"])
	check(page._keep.disabled and page._chosen == "", "looking at another kind lets go of it")
	_click(page._kinds["upper"])
	cards = await _all_cards(page)
	_click(cards[1])
	var spent := []
	p.choice_spent.connect(func(i): spent.append(i))
	page._keep.pressed.emit()
	await process_frame
	check(Unlocks.owns_id(id) and Progress.choices_left() == 0 and spent == [id] and changed[0] == 1, "the button keeps it: yours, the voucher gone, and whoever opened the panel is told")
	check("It's yours!" in _words(p) and Unlocks.item(id)["label"] in _words(p) and _page_of(p).find_child("Keep", true, false) == null, "the page shows what you got")
	check(p.find_child("Special", true, false) == null, "no more of them to spend")
	_page_of(p).find_child("Done", true, false).pressed.emit()
	check(not p.visible, "its button shuts the panel")
	p = VoucherPanel.open_choice(host)
	await process_frame
	check(_page_of(p) == null and "Rewards" in _words(p), "without a voucher the ordinary Rewards page opens")
	p.visible = false
	# a small window and a wide one: everything stays inside
	Progress.give_choice("another_test")
	for s in [Vector2i(640, 480), Vector2i(800, 600), Vector2i(1024, 576), Vector2i(1920, 1080), Vector2i(3440, 1440)]:
		var vp := SubViewport.new()
		vp.size = s
		get_root().add_child(vp)
		var there := Control.new()
		vp.add_child(there)
		p = VoucherPanel.open_choice(there)
		for f in 4:
			await process_frame
		page = _page_of(p)
		var r: Rect2 = p.get_global_rect()
		var keep: Rect2 = page._keep.get_global_rect()
		check(Rect2(Vector2.ZERO, s).encloses(r) and r.encloses(keep) and page._scroll.size.y > 100.0 and p._scroll.get_v_scroll_bar().max_value <= p._scroll.size.y + 1.0,
				"%d x %d: the panel fits (%s) and the button under the cards is always in sight" % [s.x, s.y, r.size])
		vp.free()
	host.free()


func _key(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		get_root().push_input(e)


func _signals() -> void:
	_start()
	Progress.give_choice(WHY)
	var host := Control.new()
	get_root().add_child(host)
	var p = VoucherPanel.open_choice(host)
	var shut := [0]
	p.closed.connect(func(): shut[0] += 1)
	await process_frame
	_key(KEY_ESCAPE)
	await process_frame
	check(not p.visible and shut[0] == 1 and Progress.choices_left() == 1, "Escape shuts it, once, and the voucher waits")
	_key(KEY_ESCAPE)
	await process_frame
	check(shut[0] == 1, "...a shut panel takes no more keys")
	p = VoucherPanel.open_choice(host)
	await process_frame
	host.visible = false
	for f in 3:
		await process_frame
	check(not p.visible and shut[0] == 2, "it shuts when the menu under it goes, and says so")
	host.visible = true
	p = VoucherPanel.open_panel(host)
	await process_frame
	check("Rewards" in _words(p) and p.find_child("Special", true, false) != null and "No other voucher" in _words(p), "the ordinary Rewards page has a button to it")
	p.find_child("Special", true, false).pressed.emit()
	await process_frame
	check(_page_of(p) != null, "...which leads there")
	p = VoucherPanel.open_panel(host, Callable(), "owned")
	await process_frame
	check(p.find_child("Special", true, false) != null, "...and so has My pieces")
	p = VoucherPanel.open_panel(host, Callable(), "code")
	await process_frame
	check(p.find_child("Special", true, false) == null, "...but not the Redeem code box")
	host.free()
	p.visible = false


func _nothing_left() -> void:
	_start()
	Progress.give_choice(WHY)
	# all of the angels' heads: it opens on something there is still something of
	Unlocks.grant(_ids("angel").filter(func(i): return ":head:" in i), false)
	ChoicePage.team = "angel"
	ChoicePage.kind = "head"
	var host := Control.new()
	get_root().add_child(host)
	var p = VoucherPanel.open_choice(host)
	await process_frame
	var page := _page_of(p)
	check(ChoicePage.kind != "head" and not page._grid.get_children().is_empty(), "every angel head owned: it opens on the next kind")
	_click(page._kinds["head"])
	check(page._none.visible and page._grid.get_children().is_empty() and page._keep.disabled, "...and the heads say so")
	for owns in ["each of them", "an everything-code"]:
		if owns == "each of them":
			Unlocks.grant(_ids("angel") + _ids("demon"), false)
		else:
			_start()
			Progress.give_choice(WHY)
			Progress.data()["all_items"] = true
		p = VoucherPanel.open_choice(host)
		await process_frame
		check("already own every single piece" in _words(p) and _page_of(p).find_child("Keep", true, false) == null, "everything owned (%s): it says so" % owns)
		check(not Unlocks.pick_choice("angel:crown:halo") and Progress.choices_left() == 1, "...and the voucher stays")
	host.free()
	p.visible = false


# The Quests panel (main menu and lobby): something waits.
func _quests() -> void:
	_start()
	var q := QuestPanel.new()
	get_root().add_child(q)
	await process_frame
	check(q.find_child("Special", true, false) == null, "the Quests panel: nothing waits")
	Progress.give_choice(WHY)
	q._poll = 0.0
	await process_frame
	await process_frame
	var b: Button = q.find_child("Special", true, false)
	check(b != null and "Special voucher" in b.text, "...one waits, and it says so by itself")
	b.pressed.emit()
	await process_frame
	var p = get_root().get_meta("rewards_panel")
	check(p.visible and _page_of(p) != null, "...a click opens its page")
	Unlocks.pick_choice(_ids("demon")[0])
	q._poll = 0.0
	await process_frame
	await process_frame
	check(q.find_child("Special", true, false) == null, "...and it goes once that is spent")
	q.free()
	p.visible = false


# Nobody else has to know: what somebody wears is checked for being a look there is, never for being owned or how it was won.
func _others() -> void:
	_start()
	Progress.give_choice(WHY)
	var id: String = _ids("angel").filter(func(i): return ":crown:" in i)[0]
	var worn := {"angel": Unlocks.home_outfit("angel"), "demon": Unlocks.home_outfit("demon")}
	worn["angel"]["crown"] = id.get_slice(":", 2)
	var before: Dictionary = NetGame._clean_outfits(worn)
	Unlocks.pick_choice(id)
	check(NetGame._clean_outfits(worn) == before and before["angel"]["crown"] == worn["angel"]["crown"], "a host takes the look the same, however it was won")
	var award := Progress.round_award(1.0, 200.0, true, 2, "angel", false)
	check(not "choice" in var_to_str(award) and not WHY in var_to_str(before), "...and nothing about the voucher is in what goes over the line")
	Progress.reset_memory()
