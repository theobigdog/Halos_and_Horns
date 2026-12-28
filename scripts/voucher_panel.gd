# What the player sees of earned looks (v0.13.0; the numbers are progress.gd's, what there is unlocks.gd's):
#   - after an online round, a small quiet strip at the bottom: "+N XP" and why, a level bar, and "Voucher ready"
#     when a level was filled (show_award);
#   - the voucher panel (the Quests panel's "Voucher ready", or the strip's): your level and a voucher's three choices
#     with their baked Wardrobe pictures (pick one to keep);
#   - "My pieces" (owned_page.gd): everything you own and how many of each, from the Quests panel or the Rewards one;
#   - the special voucher (choice_page.gd): any single piece, picked by the player (open_choice), while one is unspent;
#   - the code panel (the Wardrobe's "Redeem code" button: Ted, Dec 14, "change the Rewards tab of the Wardrobe to just
#     Redeem Code"): a box for a tester's code, nothing else;
#   - today's and this week's quests are quest_panel.gd's (left of the main menu and the lobby, with claim buttons);
#   - locked Wardrobe cards stay in the list, dimmed, with a small drawn padlock; clicking one says how to get it
#     (lock_card).
extends PanelContainer

signal closed                    # the panel went away, whichever way (Close, Escape, the menu under it gone)
signal choice_spent(id: String)  # a special voucher was spent on this piece (it is saved already)

const Characters = preload("res://scripts/characters.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const Progress = preload("res://scripts/progress.gd")
const OutfitThumbs = preload("res://scripts/outfit_thumbs.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")
const LootTable = preload("res://scripts/loot_table.gd")
const BlessingPreview = preload("res://scripts/blessing_preview.gd")
const CardFrame = preload("res://scripts/card_frame.gd")

const GOLD := Color(1.0, 0.82, 0.38)
const OWNED_TIP := "Everything you own, and how many of each"
const STRIP_SECONDS := 25.0

var on_change: Callable          # something was unlocked (the Wardrobe refills its tab)
var what := "voucher"            # "voucher" (level, a voucher's choices), "owned" (My pieces), "choice" (a special voucher) or "code" (the Redeem code box only)
var opener: CanvasItem           # the panel it was opened from: it closes with that one (a round that begins)
var _box: VBoxContainer
var _scroll: ScrollContainer
var _chosen := ""
var _won := ""                   # what a special voucher just went on: its page says so until the panel is opened again
var _up := false


# ---------------- the Rewards panel ----------------

static func open_panel(anchor: Node, changed := Callable(), kind := "voucher") -> PanelContainer:
	var vp := anchor.get_viewport()
	var p: PanelContainer = vp.get_meta("rewards_panel") if vp.has_meta("rewards_panel") else null
	if p == null or not is_instance_valid(p):
		var layer := CanvasLayer.new()
		layer.layer = 110
		vp.add_child(layer)
		p = load("res://scripts/voucher_panel.gd").new()
		layer.add_child(p)
		vp.set_meta("rewards_panel", p)
	p.on_change = changed
	p.what = kind
	p.opener = anchor as CanvasItem
	p._won = ""
	p.refresh()
	p.visible = true
	p._up = true
	return p


# Straight to the special voucher's page, over the menu `anchor` is part of (it closes when that one goes). With none to
# spend it is the ordinary Rewards page.
static func open_choice(anchor: Node, changed := Callable()) -> PanelContainer:
	return open_panel(anchor, changed, "choice")


func close() -> void:
	visible = false


# Escape, or the mouse's back button. (Taken before anything under the panel sees it: the Wardrobe closes on it too.)
func _input(event: InputEvent) -> void:
	if not _up or not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_cancel") or event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_XBUTTON1:
		get_viewport().set_input_as_handled()
		close()


func _process(_delta: float) -> void:
	if visible and is_instance_valid(opener) and not opener.is_visible_in_tree():
		visible = false


func _ready() -> void:
	visibility_changed.connect(func():
		if _up and not visible:
			_up = false
			closed.emit())
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.1, 0.13, 0.98)
	sb.border_color = Color(GOLD, 0.5)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(18)
	add_theme_stylebox_override("panel", sb)
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 10)
	_scroll.add_child(_box)


func _center() -> void:
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)


func refresh() -> void:
	if _box == null:
		return
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var d := Progress.data()
	Unlocks.ensure_started()
	var special := Progress.choices_left()
	if what == "choice" and special == 0 and _won == "":
		what = "voucher"
	var glass := get_viewport_rect().size
	_scroll.custom_minimum_size = Vector2(560, 150) if what == "code" else Vector2(720, clampf(glass.y * 0.7, 420.0, 640.0))
	if what in ["owned", "choice"]:
		_scroll.custom_minimum_size = Vector2(clampf(glass.x * 0.9 - 40.0, 560.0, 1136.0), clampf(glass.y * 0.84, 420.0, 900.0))
	_box.size_flags_vertical = Control.SIZE_EXPAND_FILL if what == "choice" else Control.SIZE_FILL   # (its cards take what room is left)
	var top := HBoxContainer.new()
	_box.add_child(top)
	var title := _label({"code": "Redeem code", "owned": "My pieces", "choice": "Special voucher"}.get(what, "Rewards"), 28)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	if special > 0 and what != "code" and (what != "choice" or _won != ""):
		var mine := Button.new()
		mine.name = "Special"
		mine.text = "Another special voucher" if what == "choice" else "Special voucher"
		mine.tooltip_text = "One piece, your pick"
		mine.custom_minimum_size = Vector2(130, 36)
		mine.add_theme_color_override("font_color", GOLD)
		mine.pressed.connect(func():
			what = "choice"
			_won = ""
			refresh())
		top.add_child(mine)
	if what != "code" and (what == "voucher" or int(d["vouchers"]) > 0):
		var other := Button.new()
		other.name = "Other"
		other.text = "My pieces" if what == "voucher" else "Voucher ready"
		other.tooltip_text = OWNED_TIP if what == "voucher" else ""
		other.custom_minimum_size = Vector2(130, 36)
		other.pressed.connect(func():
			what = "owned" if what == "voucher" else "voucher"
			refresh())
		top.add_child(other)
	var shut := Button.new()
	shut.text = "Close"
	shut.custom_minimum_size = Vector2(100, 36)
	shut.pressed.connect(close)
	top.add_child(shut)
	if what == "code":
		_code_box()
		_center.call_deferred()
		return
	if what == "owned":
		_box.add_child(load("res://scripts/owned_page.gd").new(get_script(), _scroll.custom_minimum_size))
		_center.call_deferred()
		return
	if what == "choice":
		_box.add_child(load("res://scripts/choice_page.gd").new(self, _scroll.custom_minimum_size, _won))
		_center.call_deferred()
		return
	_box.add_child(level_bar(true))
	_box.add_child(HSeparator.new())
	var offer := Unlocks.voucher_offer()
	if int(d["vouchers"]) > 0 and not offer.is_empty():
		_box.add_child(_label("Voucher ready%s: pick one to keep." % ("" if int(d["vouchers"]) == 1 else " (%d of them)" % int(d["vouchers"])), 20, GOLD, true))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		_box.add_child(row)
		var keep := Button.new()
		keep.disabled = true
		keep.text = "Click one of the three"
		keep.custom_minimum_size.y = 40
		var group := ButtonGroup.new()
		for it in offer:
			var b := _choice_card(it)
			b.button_group = group
			var id: String = it["id"]
			var nm: String = it["label"]
			b.pressed.connect(func():
				_chosen = id
				keep.disabled = false
				keep.text = "Keep %s" % nm
				_glow(keep))
			row.add_child(b)
		keep.pressed.connect(func():
			if Unlocks.pick(_chosen):
				_chosen = ""
				if on_change.is_valid():
					on_change.call()
				refresh())
		_box.add_child(keep)
	elif int(d["vouchers"]) > 0:
		_box.add_child(_label("Nothing to offer right now. Your voucher keeps for whatever comes next.", 16, Color(1, 1, 1), true))
	else:
		_box.add_child(_label("No %svoucher right now: the next one comes with level %d." % ["other " if special > 0 else "", int(d["level"]) + 1], 16, Color(1, 1, 1, 0.7), true))
	_center.call_deferred()


# The special voucher's page: this piece it is.
func keep_choice(id: String) -> void:
	if not Unlocks.pick_choice(id):
		return
	_won = id
	if on_change.is_valid():
		on_change.call()
	refresh()
	choice_spent.emit(id)


# The Keep button once a choice is waiting to be confirmed (Ted, Dec 19: "it isn't clear that you need to click the
# 'keep' button... Make it highlight when you need to confirm your choice"): gold, in the panel's own border colour,
# its glow breathing in and out. The pulse lives on the button (its own tween), so it stops when the pick is kept and
# the panel is refilled, or the panel is closed. Called again on another card, it just carries on.
func _glow(keep: Button) -> void:
	if keep.has_meta("glow"):
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.32, 0.24, 0.07)
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.shadow_color = Color(GOLD, 0.55)
	sb.set_content_margin_all(6)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.42, 0.31, 0.09)
	for st in ["normal", "focus"]:
		keep.add_theme_stylebox_override(st, sb)
	keep.add_theme_stylebox_override("hover", hover)
	keep.add_theme_stylebox_override("pressed", hover)
	keep.add_theme_color_override("font_color", GOLD.lightened(0.35))
	keep.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	keep.set_meta("glow", true)
	var pulse := func(k: float) -> void:
		for s in [sb, hover]:
			(s as StyleBoxFlat).shadow_size = int(round(2.0 + 10.0 * k))
			(s as StyleBoxFlat).border_color = GOLD.lerp(Color(1, 0.95, 0.75), k)
	var tw := keep.create_tween().set_loops()
	tw.tween_method(pulse, 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(pulse, 1.0, 0.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# The Redeem code box (a tester's code: unlocks.gd redeem_code).
func _code_box() -> void:
	_box.add_child(_label("Got a code? Paste it here to unlock what it holds.", 15, Color(1, 1, 1, 0.75), true))
	var crow := HBoxContainer.new()
	_box.add_child(crow)
	var edit := LineEdit.new()
	edit.placeholder_text = "Paste it here"
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.secret = false
	crow.add_child(edit)
	var redeem := Button.new()
	redeem.text = "Redeem code"
	crow.add_child(redeem)
	var said := _label("", 14, GOLD, true)
	_box.add_child(said)
	redeem.pressed.connect(func():
		var r := Unlocks.redeem_code(edit.text)
		said.text = r[1]
		if r[0]:
			edit.text = ""
			if on_change.is_valid():
				on_change.call())


static func _label(t: String, size: int, col := Color(1, 1, 1), wrap := false) -> Label:
	var l := Label.new()
	l.text = t
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# "Level N", a bar, and how far to the next voucher.
static func level_bar(wide := false) -> Control:
	var d := Progress.data()
	var cost := Progress.level_cost(Unlocks.owned_extra() + int(d["vouchers"]))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	row.add_child(_label("Level %d" % int(d["level"]), 18 if wide else 15, GOLD))
	var bar := ProgressBar.new()
	bar.max_value = cost
	bar.value = int(d["xp"])
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(320 if wide else 200, 14)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = GOLD.darkened(0.15)
	fill.set_corner_radius_all(4)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.1)
	back.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	row.add_child(bar)
	row.add_child(_label("%d / %d XP" % [int(d["xp"]), cost], 14 if wide else 13, Color(1, 1, 1, 0.7)))
	return row


func _choice_card(it: Dictionary) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(200, 300)
	OutfitThumbs.dress_card(b)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	# Its rarity on a bar of the tier's colour, and whether it's new to you (duplicates are allowed: Ted, Dec 16).
	var t := LootTable.tier_of(str(it["id"]))
	var col: Color = LootTable.TIER_COLORS[t]
	var bar := ColorRect.new()
	bar.color = col
	bar.custom_minimum_size.y = 5
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(bar)
	var n := Unlocks.copies(str(it["id"]))
	var top := _label("%s  ·  %s" % [LootTable.TIER_NAMES[t], "New!" if n == 0 else "You have %d" % n], 13, col)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(top)
	var pic := picture_rect(it, b)
	v.add_child(pic)
	CardFrame.behind(b, pic)
	var nm := _label(str(it["label"]), 15, Color(1, 1, 1), true)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nm)
	var what := _label(kind_text(it), 12, Color(1, 1, 1, 0.6), true)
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
		var live := BlessingPreview.new(str(it["value"]), str(it["role"]), Characters.trail_color(str(it["role"]), {"trail": it["value"]}))
		card.add_child(live)
		tr.texture = live.get_texture()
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


# Its baked Wardrobe picture (assets/wardrobe_thumbs, through the manifest's ids); a colour drawn, and for a flame a patch
# of its colour (for the tools: on a card picture_rect() shows the flame itself).
static func picture(it: Dictionary) -> Texture2D:
	var role: String = it["role"]
	var v: String = it["value"]
	match it["kind"]:
		"body":
			var whole := OutfitThumbs.baked("%s-set-%s-%s-%s" % [role, v, v, v])
			return whole if whole != null else OutfitThumbs.baked(Pieces.item_id(role, "head", v))
		"trail":
			return OutfitThumbs.swatch(Characters.trail_color(role, {"trail": v}), true)
		"skin":
			var hex := Characters.skin_hex_of(v)
			return OutfitThumbs.swatch(Color(hex).srgb_to_linear(), false, 0.3) if hex != "" else null
		"crown":
			if v == "none":
				return OutfitThumbs.no_crown()
	return OutfitThumbs.baked(Pieces.item_id(role, str(it["kind"]), v))


# ---------------- the strip after a round ----------------

static func show_award(main, shown: Dictionary) -> void:
	if main == null or not is_instance_valid(main) or DisplayServer.get_name() == "headless":
		return
	var vp: Viewport = main.get_viewport()
	var old = vp.get_meta("award_strip") if vp.has_meta("award_strip") else null
	if old != null and is_instance_valid(old):
		old.get_parent().queue_free()
	var layer := CanvasLayer.new()
	layer.layer = 105
	vp.add_child(layer)
	var strip := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.06, 0.08, 0.78)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(10)
	strip.add_theme_stylebox_override("panel", sb)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	strip.offset_top = -110.0
	strip.offset_bottom = -110.0
	layer.add_child(strip)
	vp.set_meta("award_strip", strip)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(col)
	var why := " · ".join(shown.get("lines", []).map(func(l): return "%s +%d" % [l[0], l[1]]))
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 12)
	col.add_child(top)
	top.add_child(_label("+%d XP" % int(shown.get("xp", 0)), 18, GOLD))
	top.add_child(_label(why, 13, Color(1, 1, 1, 0.7)))
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("separation", 12)
	col.add_child(bottom)
	var finished: Array = shown.get("quests", [])
	if not finished.is_empty():
		var qrow := HBoxContainer.new()
		qrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(qrow)
		qrow.add_child(_label("Quest%s done: %s  ·  claim %s in the lobby" % ["" if finished.size() == 1 else "s",
				", ".join(finished.map(func(q): return str(q[0]))),
				"the XP" if finished.size() > 1 else "+%d XP" % int(finished[0][1])], 14, Color(0.6, 1.0, 0.6)))
	bottom.add_child(level_bar())
	if int(Progress.data()["vouchers"]) > 0:
		var b := Button.new()
		b.text = "Voucher ready"
		b.add_theme_color_override("font_color", GOLD)
		b.pressed.connect(func():
			open_panel(main)
			layer.queue_free())
		bottom.add_child(b)
	var close := Button.new()
	close.text = "×"
	close.flat = true
	close.pressed.connect(func(): layer.queue_free())
	bottom.add_child(close)
	strip.reset_size.call_deferred()
	main.get_tree().create_timer(STRIP_SECONDS).timeout.connect(func():
		if is_instance_valid(layer):
			layer.queue_free())


# ---------------- the Wardrobe's side ----------------

# The Wardrobe's Redeem code button (Ted, Dec 14: the Rewards tab is "just Redeem Code" now; level, vouchers and quests
# are on the Quests panel by the main menu and the lobby), put in `row`; a code that unlocks something refills the tab.
static func add_button(row: Control, wardrobe: Control, changed: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(140, 38)
	b.text = "Redeem code"
	b.tooltip_text = "Got a code? Paste it in to unlock what it holds"
	b.pressed.connect(func():
		open_panel(wardrobe, func():
			if changed.is_valid():
				changed.call(), "code"))
	row.add_child(b)
	return b


# A locked card: still there, dimmed, a small padlock in its corner; clicking it says how to get it (in `note`).
static func lock_card(card: Button, note: Label, text: String) -> void:
	for c in card.pressed.get_connections():
		card.pressed.disconnect(c["callable"])
	card.set_pressed_no_signal(false)
	card.pressed.connect(func():
		card.set_pressed_no_signal(false)
		if note != null and is_instance_valid(note):
			note.text = text)
	_append_tip.bind(card, text).call_deferred()   # (after the Wardrobe writes its own tooltip)
	if card.get_child_count() > 0 and card.get_child(0) is CanvasItem:
		(card.get_child(0) as CanvasItem).modulate = Color(0.55, 0.55, 0.6, 0.55)
	var lock := Control.new()   # (drawn, not a glyph: the fallback font has no padlock)
	lock.custom_minimum_size = Vector2(18, 22)
	lock.size = Vector2(18, 22)
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock.position = Vector2(card.custom_minimum_size.x - 26, 32)   # (under a FULL OUTFIT SWAP tag)
	lock.draw.connect(func():
		var c := Color(0.95, 0.9, 0.78)
		lock.draw_rect(Rect2(-2, -2, 22, 26), Color(0.05, 0.05, 0.07, 0.75))
		lock.draw_arc(Vector2(9, 9), 4.5, PI, TAU, 12, c, 2.0, true)
		lock.draw_line(Vector2(4.5, 9), Vector2(4.5, 11.5), c, 2.0)
		lock.draw_line(Vector2(13.5, 9), Vector2(13.5, 11.5), c, 2.0)
		lock.draw_rect(Rect2(2, 11.5, 14, 9), c)
		lock.draw_rect(Rect2(8.1, 14, 1.8, 3.6), Color(0.05, 0.05, 0.07)))
	card.add_child(lock)


static func _append_tip(card: Control, text: String) -> void:
	if is_instance_valid(card):
		card.tooltip_text += "\n" + text
