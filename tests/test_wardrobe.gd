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
const SetBonuses = preload("res://scripts/set_bonuses.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const Progress = preload("res://scripts/progress.gd")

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
	# (Foxfire's horns were cut off at three sides of their card)
	var cut := []
	for j in every:
		if j["show"] == "crown" and FileAccess.file_exists(Pieces.path(j["id"])):
			var img := Image.load_from_file(ProjectSettings.globalize_path(Pieces.path(j["id"])))
			img.convert(Image.FORMAT_RGBA8)
			var most := 0.0
			for x in img.get_width():
				most = maxf(most, maxf(img.get_pixel(x, 0).a, img.get_pixel(x, img.get_height() - 1).a))
			for y in img.get_height():
				most = maxf(most, maxf(img.get_pixel(0, y).a, img.get_pixel(img.get_width() - 1, y).a))
			if most > 0.2:
				cut.append(j["id"])
	check(cut.is_empty(), "every halo and pair of horns is whole on its card (cut off at its edge: %s)" % [cut])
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
		var looked := {}   # (slot -> cards seen: a tab that opened empty has no picture missing either)
		for t in [0, 1, 2, 3, 4, 6]:
			w._tabs.current_tab = t
			w._fill_tab()
			var slot: String = w.TABS[t][0]
			for c in w._grids[slot].get_children():
				if not c is Button or (slot == "sets" and not str(c.tooltip_text).begins_with("Matching")):
					continue
				looked[slot] = int(looked.get(slot, 0)) + 1
				var tr: TextureRect = c.find_children("*", "TextureRect", true, false)[0]
				if tr.texture == null or tr.texture.get_width() <= 4:
					missing.append("%s %s" % [slot, c.tooltip_text.get_slice("\n", 0)])
		check(missing.is_empty() and looked.size() == 6, "%s: every halo/horns, head, upper, lower, skin and matching-set card has its picture the moment its tab opens %s (looked at: %s)" % [team, missing, looked])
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
		var cards: Array = w._grids["sets"].get_children().filter(func(c): return c is Button and str(c.tooltip_text).begins_with("Matching"))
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
	# a head click keeps the skin you see (Ted, Dec 11: in Jess's set, Karen's head changed the skin colour too)
	var jess: Dictionary = Characters.clean_outfit(Characters.matching_sets("demon").filter(func(m): return m[1]["head"] == "Jess")[0][1], "demon")
	w.team = "demon"
	w.open({"angel": Characters.default_outfit("angel"), "demon": jess}, [])
	w._tabs.current_tab = 1
	w._pick("head", "HellReceptionist")
	var karen: Dictionary = w.outfits["demon"].duplicate()
	w._pick("head", "Jess")
	var back: String = w.outfits["demon"]["skin"]
	var picked := Characters.with_body(Characters.with_body(jess, "skin", "violet", "demon"), "head", "HellReceptionist", "demon")
	var garg: Dictionary = Characters.clean_outfit(Characters.matching_sets("demon").filter(func(m): return m[1]["head"] == "Gargoyle")[0][1], "demon")
	var bare := Characters.with_body(garg, "head", "Jess", "demon")
	check(jess["skin"] == "natural" and karen["head"] == "HellReceptionist" and karen["skin"] == Characters.natural_card("Jess", "demon")
			and preload("res://scripts/skin_cycle.gd").delta_e(Color(Characters.skin_hex_of(str(karen["skin"]))), Color(Characters.natural_skin_of("Jess"))) < 2.5 and back == karen["skin"]   # (Jess's own tone folds into Peach since Dec 15: CIEDE2000 1.6)
			and picked["skin"] == "violet" and bare["skin"] == "natural",
		"a head click never changes the skin: \"natural\" stays the colour its card showed (%s), a picked one stays picked, none from a head with none" % karen["skin"])
	# the Veiled Warden always throws his orb (Ted's call, Dec 11); other angels may still pick it
	var warden: Dictionary = Characters.clean_outfit(Characters.matching_sets("angel").filter(func(m): return m[1]["head"] == "VeiledWarden")[0][1], "angel")
	var saved := warden.duplicate()
	saved["trail"] = "feather"
	var off := Characters.with_body(Characters.with_body(warden, "head", "TallKnightAmari", "angel"), "upper", "TallKnightAmari", "angel")
	var amari_orb := Characters.with_body(Characters.default_outfit("angel"), "trail", "warden_orb", "angel")
	w.team = "angel"
	w.open({"angel": warden, "demon": Characters.default_outfit("demon")}, [])
	w._tabs.current_tab = 5
	w._fill_tab()
	var tcards: Array = w._grids["trail"].get_children().filter(func(c): return c is Button)
	var locked_ok := tcards.size() > 1 and tcards.all(func(c): return c.disabled != str(c.tooltip_text).contains("The Warden's own")) \
			and tcards.filter(func(c): return not c.disabled).size() == 1
	check(warden["trail"] == "warden_orb" and Characters.with_body(warden, "trail", "feather", "angel")["trail"] == "warden_orb"
			and Characters.clean_outfit(saved, "angel")["trail"] == "warden_orb" and Characters.own_outfit(saved, "angel")["trail"] == "warden_orb"
			and Characters.with_body(warden, "lower", "TallKnightAmari", "angel")["trail"] == "warden_orb"
			and Characters.with_body(off, "trail", "feather", "angel")["trail"] == "feather" and amari_orb["trail"] == "warden_orb" and locked_ok,
		"the Veiled Warden's head or robes lock his orb blessing (Wardrobe card locked, saved looks load with it); other angels pick it freely")
	# Dec 14 (Ted 10, 11): a code can be redeemed here; a saved look with a piece the game doesn't know (or you don't own) is
	# shown with a stand-in and kept exactly as saved; the daily backups can be brought back. (Both under "More..." since Dec 28)
	var asked := []
	w.asks = func(what): asked.append(what)
	w._names["more"].pressed.emit()
	var box := _more(w)
	for words in ["Restore...", "Redeem it", "Reset the view", "Add it"]:
		var b: Array = box.find_children("*", "Button", true, false).filter(func(x): return x.text == words)
		if b.size() == 1 and words != "Add it":
			b[0].pressed.emit()
		elif b.size() != 1:
			asked.append("no " + words)
	check(asked == ["more", "restore", "code"] and box.find_child("Random", true, false) != null,
			"\"More...\" has the older looks, the code, the view, the set and the random look %s" % [asked])
	box.free()
	var odd := {"name": "Look 9", "team": "angel", "outfit": {"head": "SkinFromTheFuture", "upper": "SkinFromTheFuture", "lower": "SkinFromTheFuture", "crown": "halo", "trail": "holy_light", "skin": "natural"}}
	w.team = "angel"
	w.open({"angel": Characters.default_outfit("angel"), "demon": Characters.default_outfit("demon")}, [odd])
	w._tabs.current_tab = w.LOOKS_TAB
	w._fill_tab()
	var shown: Array = w._grids["looks"].get_children().filter(func(c): return c is Button and c.has_meta("look") and not str(c.tooltip_text).begins_with("Matching"))
	w._save_preset()
	check(shown.size() == 1 and w.presets.size() >= 1 and w.presets[0]["outfit"]["head"] == "SkinFromTheFuture",
			"a saved look with an unknown piece is shown (with a stand-in) and kept as saved, never dropped")
	_sets_tab(w)
	_skin_cards()
	_skin_pictures(w)
	w.queue_free()
	await process_frame
	quit(1 if failures > 0 else 0)


# Dec 15 (Ted 5: fewer demon reds, flesh tones, Ghostly white, one that glows, no near-twin darks; Ted 2: a cycling
# rainbow skin for anyone): every Skin card looks different from every other (CIEDE2000, the measure SKIN_TWINS was
# made with), a hidden outfit colour becomes its nearest card, and the moving skins move gently.
# Ted, Dec 21: (1) the set's effect under the preview only while every piece is on; (2) the built-in sets in a Sets tab
# of their own, Saved looks only yours, "Add ... to my looks"; (4) a count on a card when you have two or more.
func _more(w) -> VBoxContainer:
	var box := VBoxContainer.new()
	get_root().add_child(box)
	w.more(box)
	return box


func _sets_tab(w) -> void:
	var mine := {"name": "Look 1", "team": "demon", "outfit": Characters.with_body(Characters.default_outfit("demon"), "crown", "horns_goat", "demon")}
	w.team = "demon"
	w.open({"angel": Characters.default_outfit("angel"), "demon": Characters.default_outfit("demon")}, [mine])
	check(w._tabs.get_tab_title(w.SETS_TAB) == "Sets" and w._tabs.get_tab_title(w.SETS_TAB - 1) == "Flame" and w._tabs.get_tab_title(w.LOOKS_TAB) == "Saved looks",
			"the tabs: ... Flame, Sets, Saved looks")
	w._tabs.current_tab = w.LOOKS_TAB
	w._fill_tab()
	var looks: Array = w._grids["looks"].get_children().filter(func(c): return c is Button)
	check(looks.size() == 1 and not looks.any(func(c): return str(c.tooltip_text).begins_with("Matching")), "Saved looks holds only your own looks (%d cards)" % looks.size())
	w._tabs.current_tab = w.SETS_TAB
	w._fill_tab()
	var sets: Array = w._grids["sets"].get_children().filter(func(c): return c is Button)
	check(sets.size() == Characters.matching_sets("demon").size() and sets.all(func(c): return str(c.tooltip_text).begins_with("Matching")),
			"Sets holds every built-in set (%d)" % sets.size())
	var set_crowns: Array = sets.map(func(c): return c.get_meta("look")["crown"])
	var odd_crown: String = Characters.options("crown", "demon").map(func(o): return str(o[0])).filter(func(c): return not c in set_crowns)[0]
	w._pick("crown", odd_crown)
	var box := _more(w)
	check(w._worn_set().is_empty() and w._add_set.disabled, "Add this set to my looks: off while you aren't wearing one")
	box.free()
	# (1) a set with a bonus: its words under the preview, the HUD's own
	var with_bonus: Array = sets.filter(func(c): return SetBonuses.set_of(Characters.own_outfit(c.get_meta("look"), "demon"), "demon") != "")
	check(not with_bonus.is_empty(), "some demon sets have a bonus (%d)" % with_bonus.size())
	var card: Button = with_bonus[0]
	card.pressed.emit()
	var id := SetBonuses.set_of(w.outfits["demon"], "demon")
	var want: String = SetBonuses.BONUSES[id]["text"]
	check(id != "" and w._aura_text.text.to_lower() == "full set: " + want.to_lower() and w._aura_text.visible,
			"wearing the whole %s set: its effect is written under the preview (\"%s\")" % [id, w._aura_text.text])
	var other: String = Characters.options("crown", "demon").map(func(o): return str(o[0])).filter(func(c): return c != str(w.outfits["demon"]["crown"]))[0]
	w._tabs.current_tab = 0
	w._pick("crown", other)
	check(w._aura_text.text == "", "one piece off (other horns): nothing written")
	w._tabs.current_tab = w.SETS_TAB
	w._fill_tab()
	var plain: Array = w._grids["sets"].get_children().filter(func(c): return c is Button and SetBonuses.set_of(Characters.own_outfit(c.get_meta("look"), "demon"), "demon") == "")
	if not plain.is_empty():
		plain[0].pressed.emit()
		check(w._aura_text.text == "", "a set without a bonus: nothing written")
	# (2) adding a set to your looks
	for c in w._grids["sets"].get_children():
		if c is Button and c.get_meta("set_name", "") == card.get_meta("set_name"):
			c.pressed.emit()
			break
	box = _more(w)
	var says: Array = box.find_children("*", "Label", true, false).map(func(l): return l.text).filter(func(t): return str(card.get_meta("set_name")) in t)
	check(not w._add_set.disabled and says.size() == 1, "wearing a set: %s" % [says])
	w._add_set.pressed.emit()
	var added: Dictionary = w.presets[w.presets.size() - 1]
	var tagged: Array = w._grids["sets"].get_children().filter(func(c): return c is Button and str(c.tooltip_text).contains("In your Saved looks"))
	check(w.presets.size() == 2 and added["team"] == "demon" and Characters.own_outfit(added["outfit"], "demon") == Characters.clean_outfit(added["outfit"], "demon")
			and Characters.own_outfit(added["outfit"], "demon") == w.outfits["demon"] and tagged.size() == 1 and added["name"] == card.get_meta("set_name"),
			"Add to my looks: the set goes into Saved looks as worn (wearable, so the random look can pick it), tagged In my looks, under its own name, once")
	w._add_set.pressed.emit()
	box.free()
	box = _more(w)
	check(w.presets.size() == 2 and w._add_set.disabled, "adding it again does nothing")
	box.free()
	w._tabs.current_tab = w.LOOKS_TAB
	w._fill_tab()
	check(w._grids["looks"].get_children().filter(func(c): return c is Button).size() == 2, "and it shows in Saved looks")
	# locked sets stay locked on the Sets tab (a fresh player: starters only)
	Unlocks.force_all = false
	w._tabs.current_tab = w.SETS_TAB
	w._fill_tab()
	var locked := 0
	var want_locked := 0
	for c in w._grids["sets"].get_children():
		if c is Button:
			want_locked += 0 if Unlocks.look_owned(c.get_meta("look"), "demon") else 1
			locked += 1 if str(c.tooltip_text).contains("Locked") or c.has_node("Locked") else 0
	check(want_locked > 0 and locked == want_locked, "a fresh player: the sets they don't own are locked on Sets, as before (%d of %d)" % [locked, want_locked])
	Unlocks.force_all = null
	# (4) a count on every card you own, from the first one
	var d := Progress.data()
	var item := Unlocks.item_for("demon", "crown", other)
	var had_owned: bool = item in d["owned"]
	var had_copies = d["copies"].get(item)
	if not had_owned:
		d["owned"].append(item)
	d["copies"][item] = 3
	w._tabs.current_tab = 0
	w._fill_tab()
	var counted: Array = []
	for c in w._grids["crown"].get_children():
		for l in c.find_children("*", "Label", true, false):
			if str(l.text).begins_with("x") and str(l.text).substr(1).is_valid_int():
				counted.append([c.get_meta("value"), l.text])
	check(counted.size() == 1 and counted[0][0] == other and counted[0][1] == "x3", "a card shows how many you have, and one you don't own shows no number %s" % [counted])
	d["copies"].erase(item)
	w._fill_tab()
	counted = []
	for c in w._grids["crown"].get_children():
		for l in c.find_children("*", "Label", true, false):
			if l.text == "x1":
				counted.append(c.get_meta("value"))
	check(counted == [other], "...a single one too: x1 %s" % [counted])
	if not had_owned:
		d["owned"].erase(item)
	if had_copies == null:
		d["copies"].erase(item)
	else:
		d["copies"][item] = had_copies


# A skin color's card is one plain head in that color, the same picture in the Wardrobe, on a voucher and in the Inventory;
# one whose color moves is a live card that has them all. (For the heads that show a color lighter, the Wardrobe has that
# head as light as they are.)
func _skin_pictures(w) -> void:
	const SkinCard = preload("res://scripts/skin_card.gd")
	const VoucherPanel = preload("res://scripts/voucher_panel.gd")
	for look in [["angel", "BasicManAngel", "skin"], ["angel", "SysopSeraph", "skinlight"], ["demon", "Jess", "skin"], ["demon", "TheoDemon", "skinlight"]]:
		var team: String = look[0]
		w.team = team
		var worn := {"angel": Characters.default_outfit("angel"), "demon": Characters.default_outfit("demon")}
		worn[team] = Characters.with_body(worn[team], "head", look[1], team)
		w.open(worn, [])
		w._tabs.current_tab = 4
		w._fill_tab()
		var wrong := []
		var shapes := []   # (the outline of every head: the used part of its picture)
		var seen := []     # [its middle color, id]
		var moving := 0
		for c: Button in w._grids["skin"].get_children():
			var id: String = c.get_meta("value")
			var it := Unlocks.item(Unlocks.item_for(team, "skin", id))
			var pic: Texture2D = OutfitThumbs.baked(Pieces.item_id(team, look[2], id))
			var usual: Texture2D = OutfitThumbs.baked(Pieces.item_id(team, "skin", id))
			var there := Button.new()
			var rect := VoucherPanel.picture_rect(it, there)
			var img: Image = pic.get_image() if pic != null else Image.create(4, 4, false, Image.FORMAT_RGBA8)
			if SkinCard.SkinCycle.is_cycle(id):
				moving += 1
				for card in [c, there]:
					var live: Array = card.get_children().filter(func(n): return n is SkinCard)
					if live.size() != 1 or live[0].skin != id or live[0].texture != (pic if card == c else usual) or not live[0]._whole.visible:
						wrong.append([id, "isn't live"])
				for n in SkinCard.COLUMNS * SkinCard.ROWS:
					var one := img.get_region(Rect2i(Vector2i(n % SkinCard.COLUMNS, n / SkinCard.COLUMNS) * SkinCard.ONE, SkinCard.ONE))
					shapes.append(one.get_used_rect())
			else:
				shapes.append(img.get_used_rect())
				seen.append([_middle_of(img), id])
				if pic == null or c.find_children("*", "TextureRect", true, false)[0].texture != pic or rect.texture != usual:
					wrong.append([id, "another picture"])
			rect.free()
			there.free()
		var first: Rect2i = shapes[0]
		check(wrong.is_empty() and moving == (1 if team == "angel" else 2), "%s: every skin color shows a head in it, on a voucher and in the Inventory too; %d of them move %s" % [look[1], moving, wrong])
		check(first.size.x > 80 and shapes.all(func(s): return (s.position - first.position).length() <= 2.0 and (s.end - first.end).length() <= 2.0),
				"...one head, framed alike in all of them (%d pictures, %s)" % [shapes.size(), first])
		var near := [999.0, "", ""]
		for i in seen.size():
			for j in range(i + 1, seen.size()):
				var d := SkinCard.SkinCycle.delta_e(seen[i][0], seen[j][0])
				if d < near[0]:
					near = [d, seen[i][1], seen[j][1]]
		check(near[0] > 3.0, "...each in a color of its own: the closest two are %s and %s, CIEDE2000 %.1f" % [near[1], near[2], near[0]])
		var a: Dictionary = {"id": "x", "role": team, "show": "head", "outfit": Pieces.piece_outfit(team, look[2], "gold")}
		var b: Dictionary = {"id": "x", "role": team, "show": "head", "outfit": Pieces.piece_outfit(team, look[2], "rose")}
		check(Pieces.source_hash(a) != Pieces.source_hash(b) and Pieces.source_hash(a) == Pieces.source_hash(a.duplicate(true)), "...and is made again when its color changes")


# The middle color of a picture: half of its dots are darker, half are lighter, in red, green and blue.
func _middle_of(img: Image) -> Color:
	var by := [[], [], []]
	for y in range(0, img.get_height(), 3):
		for x in range(0, img.get_width(), 3):
			var c := img.get_pixel(x, y)
			if c.a > 0.95:
				by[0].append(c.r)
				by[1].append(c.g)
				by[2].append(c.b)
	for b in by:
		b.sort()
	var m: int = by[0].size() / 2
	return Color(by[0][m], by[1][m], by[2][m]) if m > 0 else Color.BLACK


func _skin_cards() -> void:
	const SkinCycle = preload("res://scripts/skin_cycle.gd")
	# (the formula against Sharma, Wu & Dalal's published test pairs)
	var ref := [SkinCycle.delta_e_lab(Vector3(50, 2.6772, -79.7751), Vector3(50, 0, -82.7485)),
			SkinCycle.delta_e_lab(Vector3(50, 0, 0), Vector3(50, -1, 2)), SkinCycle.delta_e_lab(Vector3(2.0776, 0.0795, -1.135), Vector3(0.9033, -0.0636, -0.5514))]
	check(absf(ref[0] - 2.0425) < 0.001 and absf(ref[1] - 2.3669) < 0.001 and absf(ref[2] - 0.9082) < 0.001, "CIEDE2000 matches the published test pairs %s" % [ref])
	for team in ["angel", "demon"]:
		var cards := []
		for o in Characters.options("skin", team):
			var id := str(o[0])
			if id != "natural" and not SkinCycle.is_cycle(id) and not Characters.SaraSet.accepts("skin", id, team):
				cards.append([id, Color(Characters.skin_hex_of(id))])
		var worst := [999.0, "", ""]
		for i in cards.size():
			for j in range(i + 1, cards.size()):
				var d := SkinCycle.delta_e(cards[i][1], cards[j][1])
				if d < worst[0]:
					worst = [d, cards[i][0], cards[j][0]]
		check(worst[0] >= SkinCycle.CARD_GAP, "%s Skin cards all look different: the closest two are %s and %s, CIEDE2000 %.1f (%d cards)" % [team, worst[1], worst[2], worst[0], cards.size()])
		# a colour hidden as a twin: a saved or sent one becomes its card, and (the demons', Dec 15) that card is the
		# nearest one; the angels' were folded by hand on Dec 9 (DJ Sqrltail_ into Tan, though Brown is nearer)
		var near_ok := true
		var bad := []
		for k in Characters.SKIN_TWINS:
			var head := str(k).trim_prefix(Characters.OWN_SKIN)
			if not Characters.tall_names(team).has(head):
				continue
			var hex := Characters.natural_skin_of(head)
			var best := ""
			var best_d := 999.0
			for c in cards:
				var d := SkinCycle.delta_e(Color(hex), c[1])
				if d < best_d:
					best_d = d
					best = c[0]
			var got := str(Characters.clean_outfit({"skin": k}, team)["skin"])
			if got != Characters.SKIN_TWINS[k] or (team == "demon" and got != best):
				near_ok = false
				bad.append("%s -> %s (nearest %s)" % [k, got, best])
		check(near_ok, "%s: a hidden outfit colour, saved or sent, becomes its nearest kept card %s" % [team, bad])
		check(Characters.options("skin", team).any(func(o): return o[0] == "rainbow"), "%s Skin tab has the cycling rainbow" % team)
	# a color with a name of its own (Characters.SKIN_NAMES): called that wherever a color is named, never after the head it is drawn from; the
	# head keeps its name, and the id (saves, codes, Steam) is what it was
	var items: Array = JSON.parse_string(FileAccess.get_file_as_string("res://steam/itemdefs.json"))["items"]
	for id: String in Characters.SKIN_NAMES:
		var called: String = Characters.SKIN_NAMES[id]
		var head := id.trim_prefix(Characters.OWN_SKIN)
		var team: String = Characters.tall_info(head)[0]
		var card: Array = Characters.options("skin", team).filter(func(o): return o[0] == id)
		var it: Dictionary = load("res://scripts/unlocks.gd").item("%s:skin:%s" % [team, id])
		var steam: Array = items.filter(func(d): return ("game_id:%s/skin/own/%s" % [team, head]) in str(d.get("tags", "")))
		check(card.size() == 1 and card[0][1] == called and it.get("label", "") == called
				and steam.filter(func(d): return d["name"] == called + " (%s Skin Color)" % team.capitalize()).size() == 1
				and steam.all(func(d): return str(d["name"]).begins_with(called + " (")),   # (a starter color has a second one, "..., Starter)")
				"the skin color %s is called %s on its card, in vouchers and the Inventory, and on Steam" % [id, called])
		check(Characters.head_label(head, team) != called and Characters.clean_outfit({"skin": id}, team)["skin"] == id, "...the head it is drawn from keeps its own name, and a look saved with the color its color")
		var tab: Array = [called.to_lower()] + Characters.options("skin", team).map(func(o): return str(o[1]).to_lower())
		check(tab.count(called.to_lower()) == 2, "...and no other color of the team is called so")
	var demon_ids: Array = Characters.options("skin", "demon").map(func(o): return o[0])
	check(["pale", "peach", "tan", "bronze", "brown", "dark", "ghost", "ember"].all(func(i): return i in demon_ids)
			and not "ember" in Characters.options("skin", "angel").map(func(o): return o[0]),
		"demons have the Fair -> Dark flesh tones, Ghostly White and the Ember Glow")
	check(Characters.clean_outfit({"skin": "a_colour_from_the_future"}, "demon")["skin"] == Characters.default_outfit("demon")["skin"]
			and Characters.clean_outfit({"skin": "rainbow"}, "angel")["skin"] == "rainbow",
		"an unknown skin (a newer game's) becomes the default, never an error; the rainbow is kept")
	check(Characters.skin_hex_of("rainbow") == SkinCycle.KEY and Characters.skin_hex_of("ember") == SkinCycle.KEY,
		"moving skins are built in SkinCycle.KEY")
	# gentle: no step between two frames (1/30 s) more than a just-noticeable difference, and it really moves
	var worst_step := 0.0
	for id in SkinCycle.CYCLES:
		var t := 0.0
		while t < SkinCycle.PERIOD:
			worst_step = maxf(worst_step, SkinCycle.delta_e(SkinCycle.colour(id, t), SkinCycle.colour(id, t + 1.0 / 30.0)))
			t += 0.25
	var far := SkinCycle.delta_e(SkinCycle.colour("rainbow", 0.0), SkinCycle.colour("rainbow", SkinCycle.PERIOD / 2.0))
	check(worst_step < 1.0 and far > 40.0, "moving skins fade slowly: at most %.2f CIEDE2000 a frame, %.0f across half the rainbow" % [worst_step, far])
	# a body in the rainbow: its skin's materials are driven, and a hidden body (a disguised demon's) is left alone
	var o := Characters.default_outfit("angel")
	o["skin"] = "rainbow"
	var b: Node3D = Characters.build("angel", o, 1.0)
	var cov := SkinCycle.covers(b)
	var node = b.get_node_or_null("SkinCycle")
	get_root().add_child(b)
	b.visible = false
	var before: Array = node.drive.map(func(d): return d[0].get_shader_parameter(d[1]) if d[0] is ShaderMaterial else null) if node else []
	node._now.clear()
	node._frame = -1
	node._process(0.0)
	var after: Array = node.drive.map(func(d): return d[0].get_shader_parameter(d[1]) if d[0] is ShaderMaterial else null) if node else []
	check(node != null and cov > 0 and str(before) == str(after) and node.get_children().is_empty(),
		"a rainbow body's skin is driven (%d driven), adds no nodes, and a hidden one isn't touched" % cov)
	b.free()
