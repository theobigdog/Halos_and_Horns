# Rewards and "My pieces" (voucher_panel.gd, owned_page.gd): blessings and flames shown as they really are, how many of each
# piece you own, and the renamed Vintage Virago (her inner id, saved looks and codes stay).
#   godot --headless -s res://tests/test_my_pieces.gd
extends SceneTree

const Unlocks = preload("res://scripts/unlocks.gd")
const Progress = preload("res://scripts/progress.gd")
const VoucherPanel = preload("res://scripts/voucher_panel.gd")
const BlessingPreview = preload("res://scripts/blessing_preview.gd")
const Characters = preload("res://scripts/characters.gd")
const OwnedPage = preload("res://scripts/owned_page.gd")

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
	await _page()
	await _panel()
	_name()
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
	var panel = VoucherPanel.new()
	var bad := []
	var n := 0
	for it in Unlocks.every_item():
		if it["kind"] != "trail":
			continue
		n += 1
		var card: Button = panel._choice_card(it)
		get_root().add_child(card)
		var l := lives(card)
		var shown := card.find_children("*", "TextureRect", true, false)
		if l.size() != 1 or l[0].kind != it["value"] or l[0].role != it["role"] or shown.is_empty() or not shown[0].texture is ViewportTexture:
			bad.append(it["id"])
		elif it["role"] == "demon" and not l[0].flame_color.is_equal_approx(Characters.trail_color("demon", {"trail": it["value"]})):
			bad.append(it["id"] + " (its color)")
		card.free()
	check(n >= 40 and bad.is_empty(), "all %d blessings and flames: a voucher's card shows the real throw or fire %s" % [n, bad])
	var piece: Button = panel._choice_card(Unlocks.item("angel:crown:halo"))
	check(lives(piece).is_empty(), "a halo's card has its picture, and nothing running")
	piece.free()
	panel.free()
	# (nothing burns behind a shut panel)
	Progress.data()["vouchers"] = 1
	Progress.data()["offer"] = ["angel:trail:feather", "demon:trail:magma", "demon:trail:blue"]
	var host := Control.new()
	get_root().add_child(host)
	var p = VoucherPanel.open_panel(host)
	for f in 5:
		await process_frame
	var l := lives(p)
	check(l.size() == 3 and l.all(func(v): return v.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE), "three on a voucher: drawn only while they can be seen")
	var fires := l.filter(func(v): return v.role == "demon")
	check(fires.all(func(v): return v._flames.emitting), "the flames burn")
	p.visible = false
	for f in 3:
		await process_frame
	check(fires.all(func(v): return not v._flames.emitting) and l.filter(func(v): return v.role == "angel")[0]._shot == null, "the panel shut: no fire, nothing thrown")
	host.free()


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


func _page() -> void:
	_start()
	for id in ["demon:trail:magma", "demon:trail:magma", "demon:trail:magma", "demon:trail:venom_flame", "demon:trail:venom_flame", "demon:trail:gold"]:
		_win(id)
	var was := var_to_str(Progress.data())
	OwnedPage.team = "demon"
	OwnedPage.spares = false
	var page = OwnedPage.new(VoucherPanel, Vector2(1000, 700))
	get_root().add_child(page)
	for f in 60:
		await process_frame
	var ids := cards(page)
	var n: int = OwnedPage.listed("demon", false).size()
	check(ids.size() == n and n == Progress.data()["owned"].filter(func(i): return str(i).begins_with("demon:")).size(), "every piece the demon owns has a card (%d)" % n)
	check(ids[0] == ["demon:trail:magma", 3, "x3"] and ids[1] == ["demon:trail:venom_flame", 2, "x2"] and ids.slice(2).all(func(c): return c[2] == "x1"), "the most copies first, each with its number %s" % [ids.slice(0, 3)])
	check("3 spare copies" in _words(page), "the page says how many are spare")
	page.find_child("Spares", true, false).button_pressed = true
	for f in 10:
		await process_frame
	check(cards(page).map(func(c): return c[0]) == ["demon:trail:magma", "demon:trail:venom_flame"], "only spares: the two you have more than one of")
	check(page._teams["angel"][0].text == "Angel  (0)" and page._teams["demon"][0].text == "Demon  (2)", "...and each team's button says how many are behind it")
	page._teams["angel"][0].button_pressed = true
	page._teams["angel"][0].pressed.emit()
	await process_frame
	check(cards(page).is_empty() and page._none.visible, "nothing to spare for the angel: said in words")
	OwnedPage.team = "angel"
	OwnedPage.spares = false
	page.free()
	# everything at once: made a few milliseconds at a time
	Progress.data()["all_items"] = true
	page = OwnedPage.new(VoucherPanel, Vector2(1000, 700))
	get_root().add_child(page)
	var first := cards(page).size()
	var frames := 0
	while not page._left.is_empty() and frames < 2000:
		await process_frame
		frames += 1
	var all: int = OwnedPage.listed("angel", false).size()
	check(first < all and cards(page).size() == all, "%d cards come in over %d frames, %d at first" % [all, frames, first])
	page.free()
	Progress.data()["all_items"] = false
	check(var_to_str(Progress.data()) == was, "looking at it changes nothing you own")


func cards(page) -> Array:
	return page._grid.get_children().map(func(c): return [c.get_meta("id"), c.get_meta("copies"),
			c.find_children("*", "Label", true, false).map(func(l): return l.text).filter(func(t): return t.begins_with("x") and t.substr(1).is_valid_int()).front()])


func _words(n: Node) -> String:
	return " | ".join(n.find_children("*", "Label", true, false).map(func(l): return l.text))


# The one panel holds the voucher and the pieces: a button from one to the other, and it closes with what opened it.
func _panel() -> void:
	_start()
	Progress.data()["vouchers"] = 1
	Progress.data()["offer"] = []
	var host := Control.new()
	get_root().add_child(host)
	var p = VoucherPanel.open_panel(host, Callable(), "owned")
	await process_frame
	check("My pieces" in _words(p) and p.find_children("*", "", true, false).any(func(c): return c.get_script() == OwnedPage), "My pieces opens from the Quests panel")
	p.find_child("Other", true, false).pressed.emit()
	await process_frame
	check("pick one to keep" in _words(p), "...a voucher waiting is one click away")
	p.find_child("Other", true, false).pressed.emit()
	await process_frame
	check("My pieces" in _words(p), "...and back")
	host.visible = false
	for f in 3:
		await process_frame
	check(not p.visible, "it shuts when the menu it came from goes (a round begins)")
	host.free()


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
	check(steam.filter(func(i): return i.get("name", "") == "Vintage Virago").size() == 3, "her three pieces have the new name for Steam")
