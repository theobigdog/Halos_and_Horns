# Rarity on the Wardrobe's cards (Ted, Dec 17; wardrobe_tiers.gd): every item's card is framed in its tier's colour and
# nothing else colours a card; each tab lists highest tier first, then by name; a FULL OUTFIT SWAP card (and a matching
# set) is rated by the average tier of what it puts on, and says its body in words.
#   godot --headless -s res://tests/test_wardrobe_tiers.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const LootTable = preload("res://scripts/loot_table.gd")
const WT = preload("res://scripts/wardrobe_tiers.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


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
			for c in w._grids[slot].get_children():
				if not c is Button:
					last = [99, ""]   # (a row's filler: a new section starts)
					continue
				if not c.has_meta("tier") or slot == "looks":
					continue
				var tier: int = c.get_meta("tier")
				var nm := str(c.tooltip_text).get_slice("\n", 0).trim_prefix("Matching set: ")
				if tier > last[0] or (tier == last[0] and nm.naturalnocasecmp_to(last[1]) < 0):
					bad_order.append("%s %s %s after %s" % [team, slot, nm, last[1]])
				last = [tier, nm]
				counted += 1
				var sb: StyleBoxFlat = c.get_theme_stylebox("normal")
				var want := WT.color(tier).darkened(0.12) if tier != WT.NONE else Color(1, 1, 1, 0.12)
				if not sb.border_color.is_equal_approx(want) or not sb.bg_color.is_equal_approx(WT.PLAIN_BG):
					bad_frame.append("%s %s %s" % [team, slot, nm])
				if str(c.tooltip_text).contains("FULL OUTFIT SWAP"):
					any_swap = true
					var words: Array = c.find_children("*", "Label", true, false).map(func(l): return str(l.text))
					swaps_named = swaps_named and words.any(func(x): return x.ends_with("body"))
	check(counted > 300 and bad_order.is_empty(), "every tab lists highest tier first, then by name (%d cards) %s" % [counted, bad_order.slice(0, 8)])
	check(bad_frame.is_empty(), "every card's frame is its tier's colour on one plain background %s" % [bad_frame.slice(0, 8)])
	check(any_swap and swaps_named, "a FULL OUTFIT SWAP card names the body it puts you in")
	# (Dec 25: long hair went over a card's frame) Each head stops where its own frame begins, as wide as the frame is drawn then.
	w.team = "demon"
	var tested := {}
	var tagged := 0   # (under a FULL OUTFIT SWAP tag the picture begins further down)
	var over := []
	for tab in [1]:
		w._tabs.current_tab = 0
		w._tabs.current_tab = tab
		await process_frame
		await process_frame
		var here := {}
		for c in w._grids[w.TABS[tab][0]].get_children():
			if not c is Button or not c.has_meta("tier"):
				continue
			var pic: TextureRect = c.get_child(0).get_children().filter(func(n): return n is TextureRect)[0]
			var kind := [c.get_meta("tier"), pic.position.y > 0.0]
			here[kind] = here.get(kind, 0) + 1
			if here[kind] > 2:
				continue
			tested[kind[0]] = true
			tagged += int(kind[1])
			for picked: bool in [false, true, false]:
				c.set_pressed_no_signal(picked)
				c.queue_redraw()
				await process_frame
				await process_frame
				var sb: StyleBoxFlat = c.get_theme_stylebox("pressed" if picked else "normal")
				var m = pic.material
				if m == null or m.get_shader_parameter("rim") != float(sb.border_width_left) or m.get_shader_parameter("card") != c.size \
						or m.get_shader_parameter("rim") + m.get_shader_parameter("bend") != float(sb.corner_radius_top_left) \
						or m.get_shader_parameter("off") != pic.global_position - c.global_position:
					over.append([c.tooltip_text.get_slice("\n", 0), picked, m.get_shader_parameter("off") if m else null, pic.position])
	check(tested.size() >= 4 and tagged >= 2 and over.is_empty(), "each card's picture ends inside its own frame, picked or not (tiers %s, %d under a tag) %s" % [tested.keys(), tagged, over.slice(0, 5)])
	w.queue_free()
	await process_frame
	quit(1 if failures > 0 else 0)
