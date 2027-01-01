# Rarity on the Wardrobe's cards (Ted, Dec 17; wardrobe_tiers.gd): every item's card is framed in its tier's colour and
# nothing else colours a card; each tab lists highest tier first, then by name; a FULL OUTFIT SWAP card (and a matching
# set) is rated by the average tier of what it puts on, and says its body in words.
#   godot --headless -s res://tests/test_wardrobe_tiers.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const LootTable = preload("res://scripts/loot_table.gd")
const WT = preload("res://scripts/wardrobe_tiers.gd")
const Cards = preload("res://tests/card_checks.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")
const Kit = preload("res://scripts/menu_kit.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


# What is wrong with a card as it is, hovered, picked, and both.
func _states(c: Button) -> Array:
	var out := []
	var was := c.button_pressed
	for picked: bool in [false, true]:
		c.set_pressed_no_signal(picked)
		for over: bool in [false, true]:
			c.notification(Control.NOTIFICATION_MOUSE_ENTER if over else Control.NOTIFICATION_MOUSE_EXIT)
			await process_frame
			await process_frame
			if c.is_hovered() != over:
				out.append("the mouse isn't where the test put it")
			out.append(Cards.wrong(c))
	c.set_pressed_no_signal(was)
	c.notification(Control.NOTIFICATION_MOUSE_EXIT)
	await process_frame
	return out.filter(func(x): return x != "")


func _run() -> void:
	# every item's own card carries its own tier
	var wrong := []
	for it in Unlocks.every_item():
		var slot: String = "head" if it["kind"] == "body" else it["kind"]
		if WT.option_tier(it["role"], slot, it["value"]) != LootTable.tier_of(it["id"]):
			wrong.append(it["id"])
	check(wrong.is_empty(), "every item's card is its own tier (%d items) %s" % [Unlocks.every_item().size(), wrong])
	check(WT.option_tier("angel", "crown", "none") == WT.NONE and WT.option_tier("demon", "crown", "none") == WT.NONE,
		"a free option (no halo, no horns) has no tier")
	# swaps: a body of its own is its body's tier; a shared-body piece the rounded average of the outfit it puts on
	var own: Dictionary = Unlocks.every_item().filter(func(i): return i["kind"] == "body")[0]
	var piece: Dictionary = Unlocks.every_item().filter(func(i): return i["kind"] == "upper")[0]
	var whole := Pieces.swap_outfit(piece["role"], "upper", piece["value"])
	var sum := 0.0
	var n := 0
	var seen := {}
	for s in ["head", "upper", "lower"]:
		var id := Unlocks.item_for(piece["role"], s, whole[s])
		if id != "" and not seen.has(id):
			seen[id] = true
			sum += LootTable.tier_of(id)
			n += 1
	check(WT.option_tier(own["role"], "upper", own["value"], false) == LootTable.tier_of(own["id"])
			and WT.option_tier(piece["role"], "upper", piece["value"], false) == int(floor(sum / n + 0.5)),
		"a FULL OUTFIT SWAP card is rated by what it puts on (%s: its body; %s: average of %d pieces)" % [own["id"], piece["id"], n])
	var sorted := WT.sort([[1, "b"], [WT.NONE, "a"], [3, "Zed"], [1, "A"], [3, "apple"], [1, "item10"], [1, "item9"]])
	check(sorted.map(func(e): return e[1]) == ["apple", "Zed", "A", "b", "item9", "item10", "a"], "sorted by tier, highest first, then by name; untiered last %s" % [sorted])

	# the Wardrobe itself: every tab in order, every frame its tier's colour, one plain background
	var w = load("res://scripts/wardrobe.gd").new()
	get_root().add_child(w)
	var bad_order := []
	var bad_frame := []
	var swaps_named := true
	var any_swap := false
	var counted := 0
	for team in ["angel", "demon"]:
		w.team = team
		w.open({"angel": Characters.default_outfit("angel"), "demon": Characters.default_outfit("demon")}, [])
		for t in [0, 1, 2, 3, 4, 5, 6, 7]:
			w._tabs.current_tab = t
			w._fill_tab()
			var slot: String = w.TABS[t][0]
			var last := [99, ""]
			var swapping := false
			for c in w._grids[slot].get_children():
				if not c is Button:
					last = [99, ""]   # (a row's filler: a new section starts)
					continue
				if not c.has_meta("tier") or slot == "looks":
					continue
				if str(c.tooltip_text).contains("FULL OUTFIT SWAP") and not swapping:   # (no filler if the ones before it fill their row: 4 to a row since Dec 28)
					swapping = true
					last = [99, ""]
				var tier: int = c.get_meta("tier")
				var nm := str(c.tooltip_text).get_slice("\n", 0).trim_prefix("Matching set: ")
				if tier > last[0] or (tier == last[0] and nm.naturalnocasecmp_to(last[1]) < 0):
					bad_order.append("%s %s %s after %s" % [team, slot, nm, last[1]])
				last = [tier, nm]
				counted += 1
				var sb: StyleBoxFlat = c.get_theme_stylebox("normal")
				var want := WT.color(tier).darkened(0.12) if tier != WT.NONE else Color(1, 1, 1, 0.16)   # (0.12 till Dec 28: hard to see on the menus' darker cards)
				if not sb.border_color.is_equal_approx(want) or not sb.bg_color.is_equal_approx(WT.PLAIN_BG):
					bad_frame.append("%s %s %s" % [team, slot, nm])
				if str(c.tooltip_text).contains("FULL OUTFIT SWAP"):
					any_swap = true
					var words: Array = c.find_children("*", "Label", true, false).map(func(l): return str(l.text))
					swaps_named = swaps_named and words.any(func(x): return x.ends_with("body"))
	check(counted > 300 and bad_order.is_empty(), "every tab lists highest tier first, then by name (%d cards) %s" % [counted, bad_order.slice(0, 8)])
	check(bad_frame.is_empty(), "every card's frame is its tier's colour on one plain background %s" % [bad_frame.slice(0, 8)])
	check(any_swap and swaps_named, "a FULL OUTFIT SWAP card names the body it puts you in")
	# A name's letters get smaller before a word is broken in two ("Constellatio", "n": Dec 30). 190: the narrowest card there is (the
	# Inventory's, in the drawing's pixels), at the ordinary and at the largest text.
	var broken := []
	var was := [Kit.u, Kit.text]
	for text in [1.0, 1.5]:
		Kit.measure(Vector2(1920, 1080), text)
		var wide := Kit.r(190) * lerpf(1.0, text, 0.5)
		var names: Array = Unlocks.every_item().map(func(it): return str(it["label"]))
		for team in ["angel", "demon"]:   # (the whole sets' own names: "Stained-glas", "s Saint")
			names.append_array(Characters.matching_sets(team).map(func(s): return str(s[0])))
		for called: String in names:
			var l := WT.card_name(called, wide)
			for word in called.replace("-", "- ").split(" "):
				if l.get_theme_font("font").get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x > l.custom_minimum_size.x:
					broken.append("%s at %d %%" % [called, text * 100.0])
			l.free()
	Kit.measure(Vector2(1920, 1080) * was[0], was[1])
	check(broken.is_empty(), "no name on a card breaks inside a word %s" % [broken.slice(0, 8)])
	# A card's frame is on top of its picture, everywhere (Dec 26; long hair, Dec 25): on every tab each picture stops where the
	# frame begins, as wide as that is drawn then. On two cards of each kind: as it is, picked, and with the mouse on it.
	for team in ["angel", "demon"]:
		w.team = team
		w.open({"angel": Characters.default_outfit("angel"), "demon": Characters.default_outfit("demon")},
				[{"name": "One", "team": team, "outfit": Characters.default_outfit(team)}])
		for t in w.TABS.size():
			w._tabs.current_tab = (t + 1) % w.TABS.size()
			w._tabs.current_tab = t
			await process_frame
			await process_frame
			var cards: Array = w._grids[w.TABS[t][0]].get_children().filter(func(c): return c is Button and c.has_meta("tier"))
			var over := cards.map(func(c): return Cards.wrong(c)).filter(func(x): return x != "")
			var here := {}
			for c: Button in cards:
				var kind := [c.get_meta("tier"), Cards.picture_of(c).position.y > 0.0]   # (under a FULL OUTFIT SWAP tag it begins further down)
				here[kind] = here.get(kind, 0) + 1
				if here[kind] <= 2:
					over.append_array(await _states(c))
			check(not cards.is_empty() and over.is_empty(), "%s, %s: each of %d pictures ends inside its own frame (%d kinds of card, picked and hovered too) %s" % [
					team, w.TABS[t][0], cards.size(), here.size(), over.slice(0, 4)])
	var panel = load("res://scripts/voucher_panel.gd")
	var row := HBoxContainer.new()
	get_root().add_child(row)
	var bad := []
	for id in ["head", "upper", "crown", "body", "trail"]:
		var c: Button = panel.choice_card(Unlocks.every_item().filter(func(i): return i["kind"] == id)[0])
		row.add_child(c)
		await process_frame
		await process_frame
		bad.append_array(await _states(c))
	check(bad.is_empty(), "a voucher's three choices too %s" % [bad])
	row.queue_free()
	w.queue_free()
	await process_frame
	quit(1 if failures > 0 else 0)
