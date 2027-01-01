# What the player sees of earned looks (v0.13.0; the numbers are progress.gd's, what there is unlocks.gd's), in pieces for the
# menus to put together (menu_wardrobe.gd has the windows: a voucher's three choices, a code; till Dec 28 a panel of its own):
#   - after an online round, a small quiet strip at the bottom: "+N XP" and why, a level bar, and "Voucher ready"
#     when a level was filled (show_award);
#   - a voucher's choice on a card with its baked Wardrobe picture (choice_card), and an item's picture and kind in words;
#   - locked Wardrobe cards stay in the list, dimmed, with a small drawn padlock; clicking one says how to get it
#     (lock_card).
# (No class_name: use it through `const VoucherPanel = preload("res://scripts/voucher_panel.gd")`.)
extends RefCounted

const Characters = preload("res://scripts/characters.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const Progress = preload("res://scripts/progress.gd")
const OutfitThumbs = preload("res://scripts/outfit_thumbs.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")
const LootTable = preload("res://scripts/loot_table.gd")
static var BlessingPreview: GDScript:   # (no round needs it)
	get:
		if BlessingPreview == null:
			BlessingPreview = load("res://scripts/blessing_preview.gd")
		return BlessingPreview
const CardFrame = preload("res://scripts/card_frame.gd")
const SkinCard = preload("res://scripts/skin_card.gd")
const WardrobeTiers = preload("res://scripts/wardrobe_tiers.gd")
const Kit = preload("res://scripts/menu_kit.gd")

const STRIP_SECONDS := 25.0


# "Level N", a bar, and how far to the next voucher.
static func level_bar(wide := 300.0) -> Control:
	var d := Progress.data()
	var cost := Progress.level_cost(Unlocks.owned_extra() + int(d["vouchers"]))
	var row := Kit.row(16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(Kit.label("Level %d" % int(d["level"]), 24.0, Kit.GOLD, false, true))
	var bar := ProgressBar.new()
	bar.max_value = cost
	bar.value = int(d["xp"])
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(Kit.r(wide), Kit.r(20))
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in [["fill", Color("ff9a3c")], ["background", Color("1b1024")]]:
		var b := StyleBoxFlat.new()
		b.bg_color = s[1]
		b.set_corner_radius_all(roundi(Kit.r(10)))
		bar.add_theme_stylebox_override(s[0], b)
	row.add_child(bar)
	row.add_child(Kit.label("%d / %d XP" % [int(d["xp"]), cost], 24.0, Kit.DIM))
	return row


# One of a voucher's three, `size` in the drawing's pixels (menu_kit.gd).
static func choice_card(it: Dictionary, size := Vector2(360, 440)) -> Button:
	var b := Kit.Btn.new()
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(Kit.r(size.x), Kit.r(size.y * (1.0 + (Kit.text - 1.0) * 0.3)))
	b.place_halo(Vector2(size.x * 0.5, 0), Vector2(170, 61))
	var t := LootTable.tier_of(str(it["id"]))
	WardrobeTiers.dress(b, t)
	WardrobeTiers.shade(b)
	var v := Kit.col(2)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, roundi(Kit.r(12)))
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	# Its rarity, and whether it's new to you (duplicates are allowed: Ted, Dec 16).
	var n := Unlocks.copies(str(it["id"]))
	var top := Kit.label("%s  ·  %s" % [LootTable.TIER_NAMES[t], "New!" if n == 0 else "You have %d" % n], 24.0, LootTable.TIER_COLORS[t], true, true)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(top)
	var pic := picture_rect(it, b)
	v.add_child(pic)
	CardFrame.behind(b, pic)
	v.add_child(WardrobeTiers.card_name(str(it["label"]), b.custom_minimum_size.x, 28.0))
	var what := Kit.label(kind_text(it), 24.0, Kit.DIM, true)
	what.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(what)
	b.tooltip_text = "%s\n%s\n%s%s" % [it["label"], kind_text(it), LootTable.TIER_NAMES[t],
			"" if n == 0 else "  (you have %d already: another copy)" % n]
	return b


# An item's picture filling what room there is on `card`: its baked one, or for a blessing or a flame the real thing, live,
# as in the Wardrobe (Dec 26: they "need to show what they actually look like", not "colored light"). It is drawn only
# while it can be seen.
static func picture_rect(it: Dictionary, card: Control) -> TextureRect:
	var tr := TextureRect.new()
	if it["kind"] == "trail":
		var live: SubViewport = BlessingPreview.new(str(it["value"]), str(it["role"]), Characters.trail_color(str(it["role"]), {"trail": it["value"]}))
		card.add_child(live)
		tr.texture = live.get_texture()
	elif it["kind"] == "skin" and SkinCard.SkinCycle.is_cycle(str(it["value"])):
		var moves := SkinCard.new(str(it["value"]), picture(it))
		card.add_child(moves)
		tr.texture = moves.get_texture()
	else:
		tr.texture = picture(it)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


# "Angel · Head", "Demon · Whole body (head, upper and lower)", "Angel · Halo"...
static func kind_text(it: Dictionary) -> String:
	return "%s  ·  %s" % [str(it["role"]).capitalize(), kind_name(it) + (" (head, upper and lower)" if it["kind"] == "body" else "")]


static func kind_name(it: Dictionary) -> String:
	var role: String = it["role"]
	var k: String = it["kind"]
	var t := ""
	match k:
		"crown":
			t = "Halo" if role == "angel" else "Horns"
		"trail":
			t = "Blessing" if role == "angel" else "Flame"
		"body":
			t = "Whole body"
		_:
			t = Unlocks.KIND_LABELS[k]
	return t


# An item's name for a place where nothing else says what kind of thing it is: "Golden  (halo)". Many names don't tell by themselves
# ("Double", "Goat", "Blonde"). `it` needs only "role", "kind" and "label".
static func named(it: Dictionary) -> String:
	return "%s  (%s)" % [it["label"], kind_name(it).to_lower()]


# Its baked Wardrobe picture (assets/wardrobe_thumbs, through the manifest's ids); for a blessing or a flame a patch of its
# colour (for the tools: on a card picture_rect() shows the real thing).
static func picture(it: Dictionary) -> Texture2D:
	var role: String = it["role"]
	var v: String = it["value"]
	match it["kind"]:
		"body":
			var whole := OutfitThumbs.baked("%s-set-%s-%s-%s" % [role, v, v, v])
			return whole if whole != null else OutfitThumbs.baked(Pieces.item_id(role, "head", v))
		"trail":
			return OutfitThumbs.swatch(Characters.trail_color(role, {"trail": v}))
		"crown":
			if v == "none":
				return OutfitThumbs.no_crown()
	return OutfitThumbs.baked(Pieces.item_id(role, str(it["kind"]), v))


# ---------------- the strip after a round ----------------

static func show_award(main, shown: Dictionary) -> void:
	if main != null and is_instance_valid(main) and DisplayServer.get_name() != "headless":
		put_strip(main, shown)


# At the foot of the screen, over the lobby and over the game itself: menu_frame.gd's _at_the_foot says when. It goes by itself, but only
# the time it can be seen counts.
class Strip extends PanelContainer:
	var left := STRIP_SECONDS
	func _process(delta: float) -> void:
		if visible:
			left -= delta
			if left <= 0.0:
				get_parent().queue_free()


static func put_strip(main, shown: Dictionary) -> void:
	var vp: Viewport = main.get_viewport()
	var old = vp.get_meta("award_strip") if vp.has_meta("award_strip") else null
	if old != null and is_instance_valid(old):
		old.get_parent().queue_free()
	var layer := CanvasLayer.new()
	layer.layer = 105
	vp.add_child(layer)
	var most_was := Kit.most
	Kit.most = 1.25   # (as the lobby's own writing: there is one line's room under its button)
	var strip := Strip.new()
	strip.add_theme_stylebox_override("panel", Kit.box("panel", 14.0, Vector2(22, 5)))
	strip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	strip.offset_top = -Kit.r(8)
	strip.offset_bottom = -Kit.r(8)
	layer.add_child(strip)
	vp.set_meta("award_strip", strip)
	# (one line, under the lobby's page: any higher and it lies over "Start the round" and "Ready")
	var line := Kit.row(18)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(line)
	var parts := [Kit.label("+%d XP" % int(shown.get("xp", 0)), 28.0, Kit.GOLD, false, true)]
	var why := " · ".join(shown.get("lines", []).map(func(l): return "%s +%d" % [l[0], l[1]]))
	var finished: Array = shown.get("quests", [])
	var quiet := []   # (what is left out first where there is no room for all of it: the pointer on the strip says it too)
	strip.tooltip_text = "\n".join([why] + finished.map(func(q): return "Quest done: %s, +%d XP" % [q[0], int(q[1])]))
	if not finished.is_empty():
		parts.append(Kit.label("%s done! Claim %s behind your name plate." % ["Quest" if finished.size() == 1 else "%d quests" % finished.size(), "it" if finished.size() == 1 else "them"], 24.0, Kit.MINT))
	else:
		parts.append(Kit.label(why, 24.0, Kit.DIM))
		quiet.append(parts[-1])
	parts.append(level_bar(150.0))
	quiet.append(parts[-1])
	if int(Progress.data()["vouchers"]) > 0:
		parts.append(Kit.btn("Voucher ready", func():
			layer.queue_free()
			main.menu_pages["wardrobe"].voucher(), "go"))
	parts.append(Kit.btn("×", func(): layer.queue_free(), "dark", false, "Away with it"))
	for c: Control in parts:
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(c)
	Kit.most = most_was
	var room: float = vp.get_visible_rect().size.x - 2.0 * Kit.r(main.menus._edge() + 200.0)   # ("Esc Leave" stands to its left)
	for c: Control in quiet:
		if strip.get_combined_minimum_size().x > room:
			c.visible = false
	strip.reset_size.call_deferred()
	main.menus._at_the_foot()


# ---------------- the Wardrobe's side ----------------

# A locked card: still there, dimmed, a small padlock in its corner (`top` from its edge: under a FULL OUTFIT SWAP tag); a click
# says how to get it, through `tell`.
static func lock_card(card: Button, tell: Callable, text: String, top := -1.0) -> void:
	for c in card.pressed.get_connections():
		card.pressed.disconnect(c["callable"])
	card.set_pressed_no_signal(false)
	card.pressed.connect(func():
		card.set_pressed_no_signal(false)
		tell.call(text))
	_append_tip.bind(card, text).call_deferred()   # (after the Wardrobe writes its own tooltip)
	if card.has_meta("inside"):
		(card.get_meta("inside") as CanvasItem).modulate = Color(0.55, 0.55, 0.6, 0.55)
	var chip := Panel.new()
	chip.name = "Locked"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Kit.INK, 0.85)
	sb.set_corner_radius_all(roundi(Kit.r(9)))
	chip.add_theme_stylebox_override("panel", sb)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size = Vector2(Kit.r(40), Kit.r(44))
	chip.position = Vector2(card.custom_minimum_size.x - chip.size.x - Kit.r(9), top if top >= 0.0 else Kit.r(9))
	var lock := padlock(24.0, Color(0.95, 0.9, 0.78))
	chip.add_child(lock)
	lock.position = (chip.size - lock.custom_minimum_size) * 0.5
	card.add_child(chip)


# (drawn, not a letter: the fonts have none)
static func padlock(wide: float, ink: Color) -> Control:
	var lock := Control.new()
	var k := Kit.r(wide) / 18.0
	lock.custom_minimum_size = Vector2(18, 22) * k
	lock.size = lock.custom_minimum_size
	lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock.draw.connect(func():
		lock.draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
		lock.draw_arc(Vector2(9, 9), 4.5, PI, TAU, 16, ink, 2.0, true)
		lock.draw_line(Vector2(4.5, 9), Vector2(4.5, 11.5), ink, 2.0)
		lock.draw_line(Vector2(13.5, 9), Vector2(13.5, 11.5), ink, 2.0)
		lock.draw_rect(Rect2(2, 11.5, 14, 9), ink)
		lock.draw_rect(Rect2(8.1, 14, 1.8, 3.6), Kit.INK))
	return lock


static func _append_tip(card: Control, text: String) -> void:
	if is_instance_valid(card):
		card.tooltip_text += "\n" + text
