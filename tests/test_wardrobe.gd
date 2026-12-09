# The Wardrobe's baked pictures (Ted, Dec 9, notes 1 and 4: wardrobe_pieces.gd, tools/bake_wardrobe.ps1): every listed
# piece and outfit has its picture, none drawn from sources that have changed since ("re-bake: <ids>"), none of the
# owner-only set; every card but your saved looks is there the moment a tab opens; a matching set with a blessing of
# its own brings it.
#   godot --headless -s res://tests/test_wardrobe.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const SaraSet = preload("res://scripts/sara/sara_set.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")
const OutfitThumbs = preload("res://scripts/outfit_thumbs.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	SaraSet.force_owned = false
	var every: Array = Pieces.jobs()
	var stale: Array = Pieces.stale(every)
	check(stale.is_empty(), "every Wardrobe picture is baked from today's sources (%d pictures)%s" % [every.size(),
			"" if stale.is_empty() else "; re-bake: %s  (powershell -File tools/bake_wardrobe.ps1)" % ", ".join(stale)])
	var orphans: Array = Pieces.orphans(every)
	check(orphans.is_empty(), "no baked picture of something no longer listed%s" % ("" if orphans.is_empty() else " (re-bake removes: %s)" % ", ".join(orphans)))
	var hers := ["sara", SaraSet.NAME.to_lower()] + SaraSet.TALL_BODY.values().map(func(s): return str(s).to_lower()) \
			+ SaraSet.TALL_CROWN.values().map(func(s): return str(s).to_lower()) + [SaraSet.CROWN.to_lower()]
	var leak := []
	for f in DirAccess.get_files_at(Pieces.DIR):
		for h in hers:
			if f.to_lower().contains(h):
				leak.append(f)
	for id in Pieces.manifest():
		for h in hers:
			if str(id).to_lower().contains(h):
				leak.append(id)
	SaraSet.force_owned = true
	var owner_jobs: Array = Pieces.jobs()
	SaraSet.force_owned = false
	for j in owner_jobs:
		if SaraSet.worn(j["outfit"]):
			leak.append(j["id"])
	check(leak.is_empty(), "the owner-only set is never baked or shipped, even when baked on its owner's machine %s" % [leak])
	# the ids of single pieces, and the whole outfit a piece for another body swaps to
	var swap := Pieces.swap_outfit("demon", "upper", "MagmaGolem")
	check(swap["head"] == "MagmaGolem" and Pieces.is_set("demon", swap) and Pieces.item_id("angel", "upper", "TallKnightAmari") == "angel-upper-TallKnight",
			"a FULL OUTFIT SWAP card shows that outfit's own set; a listed head standing for a piece is that piece (%s)" % Pieces.set_id("demon", swap))

	# every card at once: the Wardrobe opened, each tab's pictures there straight away (all but your saved looks)
	var w = load("res://scripts/wardrobe.gd").new()
	get_root().add_child(w)
	var presets := [{"name": "Look 1", "team": "demon", "outfit": Characters.with_body(Characters.default_outfit("demon"), "crown", "horns_goat", "demon")}]
	for team in ["angel", "demon"]:
		w.team = team
		w.open({"angel": Characters.default_outfit("angel"), "demon": Characters.default_outfit("demon")}, presets)
		var missing := []
		for t in [0, 1, 2, 3, 6]:
			w._tabs.current_tab = t
			w._fill_tab()
			var slot: String = (w.SLOTS + [["looks", ""]])[t][0]
			for c in w._grids[slot].get_children():
				if not c is Button or (slot == "looks" and not str(c.tooltip_text).begins_with("Matching")):
					continue
				var tr: TextureRect = c.find_children("*", "TextureRect", true, false)[0]
				if tr.texture == null or tr.texture.get_width() <= 4:
					missing.append("%s %s" % [slot, c.tooltip_text.get_slice("\n", 0)])
		check(missing.is_empty(), "%s: every halo/horns, head, upper, lower and matching-set card has its picture the moment its tab opens %s" % [team, missing])
	# a matching set with a blessing of its own brings it; one without keeps yours
	var own_ok := true
	var any_own := false
	for team in ["angel", "demon"]:
		w.team = team
		var start: Dictionary = Characters.default_outfit(team)
		start["trail"] = Characters.TRAILS[team][1][0]
		w.open({"angel": start if team == "angel" else Characters.default_outfit("angel"), "demon": start if team == "demon" else Characters.default_outfit("demon")}, [])
		w._tabs.current_tab = 6
		w._fill_tab()
		var cards: Array = w._grids["looks"].get_children().filter(func(c): return c is Button and str(c.tooltip_text).begins_with("Matching"))
		for c in cards:
			var before: String = w.outfits[team]["trail"]
			c.pressed.emit()
			var head := str(w.outfits[team]["head"])
			var own := Characters.own_trail(head, team)
			any_own = any_own or own != ""
			own_ok = own_ok and w.outfits[team]["trail"] == (own if own != "" else before)
			w.outfits[team]["trail"] = start["trail"]
			w._tabs.current_tab = 6
			w._fill_tab()
	check(own_ok and any_own, "a matching set with its own blessing or flame brings it; one without keeps yours")
	w.queue_free()
	await process_frame
	quit(1 if failures > 0 else 0)
