# The special voucher's page in the Rewards panel (voucher_panel.gd open_choice): every single piece you don't own yet, of
# any rarity, one team and one kind at a time, the rarest first. A click on a card only picks it out; the button below
# the cards keeps it and spends the voucher (Unlocks.pick_choice). After that the page shows what you got.
extends VBoxContainer

const Characters = preload("res://scripts/characters.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const LootTable = preload("res://scripts/loot_table.gd")
const WardrobeTiers = preload("res://scripts/wardrobe_tiers.gd")

const CARD := Vector2(132, 184)
const GAP := 8
const SLICE := 4000              # microseconds of a frame spent on making cards (as in owned_page.gd)
const TEAMS := [["angel", "Angels"], ["demon", "Demons"]]
const KINDS := ["head", "upper", "lower", "crown", "trail"]
# (more than one of them, and one of them, by team)
const MANY := {"angel": {"head": "Heads", "upper": "Tops", "lower": "Bottoms", "crown": "Halos", "trail": "Blessings"},
		"demon": {"head": "Heads", "upper": "Tops", "lower": "Bottoms", "crown": "Horns", "trail": "Flames"}}
const ONE := {"angel": {"head": "head", "upper": "top", "lower": "bottom", "crown": "halo", "trail": "blessing"},
		"demon": {"head": "head", "upper": "top", "lower": "bottom", "crown": "horns", "trail": "flame"}}

static var team := "angel"       # what you looked at last, while the game runs
static var kind := "head"

var panel                        # the Rewards panel (voucher_panel.gd) this is a page of
var _grid: GridContainer
var _scroll: ScrollContainer
var _none: Label
var _teams := {}                 # role -> its button
var _kinds := {}                 # kind -> its button
var _left := []                  # [tier, name, item] still to be put on a card
var _group: ButtonGroup
var _but: Label                  # what to know before keeping the piece picked out
var _foot: HBoxContainer
var _keep: Button
var _chosen := ""


func _init(p, room: Vector2, won := "") -> void:
	panel = p
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	if won != "":
		_yours(Unlocks.item(won))
		return
	if TEAMS.all(func(t): return Unlocks.choice_items(t[0]).is_empty()):
		_all_owned()
		return
	add_child(panel._label("One piece, your pick. Choose like you'll be wearing it for eternity.", 17, panel.GOLD, true))
	if room.y >= 480.0:   # (a very small window needs the room for the cards)
		add_child(panel._label("What you already own isn't listed. Neither are full outfits or skin colors: one piece means one piece.", 13, Color(1, 1, 1, 0.65), true))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", GAP)
	row.add_theme_constant_override("v_separation", 6)
	add_child(row)
	var sides := ButtonGroup.new()
	for t in TEAMS:
		var to: String = t[0]
		_teams[to] = _toggle(row, sides, func(): team = to)
	var gap := Control.new()
	gap.custom_minimum_size.x = 10
	row.add_child(gap)
	var sorts := ButtonGroup.new()
	for k: String in KINDS:
		_kinds[k] = _toggle(row, sorts, func(): kind = k)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size.y = 110
	add_child(_scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(box)
	_none = panel._label("", 16, Color(1, 1, 1, 0.6), true)
	box.add_child(_none)
	_grid = GridContainer.new()
	_grid.columns = maxi(2, int((room.x - 16.0 + GAP) / (CARD.x + GAP)))   # (16: the scroll bar)
	_grid.add_theme_constant_override("h_separation", GAP)
	_grid.add_theme_constant_override("v_separation", GAP)
	box.add_child(_grid)
	_but = panel._label("", 13, Color(1.0, 0.72, 0.55), true)
	_but.custom_minimum_size.y = 20   # (its room is always there, or the cards would jump under the mouse)
	add_child(_but)
	_foot = HBoxContainer.new()
	add_child(_foot)
	if listed(team, kind).is_empty():   # (you have all of those: start where there is something to pick)
		_somewhere()
	fill()


func _toggle(row: Control, group: ButtonGroup, chosen: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = group
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(96, 34)
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(func():
		chosen.call()
		fill())
	row.add_child(b)
	return b


func _somewhere() -> void:
	for t in TEAMS:
		for k: String in KINDS:
			if not listed(t[0], k).is_empty():
				team = t[0]
				kind = k
				return


# What the page lists: [[tier, name, item], ...] in its order.
static func listed(role: String, k: String) -> Array:
	return WardrobeTiers.sort(Unlocks.choice_items(role).filter(func(i): return i["kind"] == k).map(
			func(i): return [LootTable.tier_of(str(i["id"])), str(i["label"]), i]))


func fill() -> void:
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_choose({})   # (what you picked out goes with the cards: only something you can see is ever kept)
	_group = ButtonGroup.new()
	_left = listed(team, kind)
	_scroll.scroll_vertical = 0
	_none.visible = _left.is_empty()
	_none.text = "You own every one of these already. Show-off."
	for t in TEAMS:
		_teams[t[0]].text = t[1]
		_teams[t[0]].set_pressed_no_signal(t[0] == team)
	for k: String in KINDS:   # (how many cards are behind each)
		_kinds[k].text = "%s  (%d)" % [MANY[team][k], listed(team, k).size()]
		_kinds[k].set_pressed_no_signal(k == kind)
	_some()


func _process(_delta: float) -> void:
	if not _left.is_empty():
		_some()


func _some() -> void:
	var from := Time.get_ticks_usec()
	while not _left.is_empty() and Time.get_ticks_usec() - from < SLICE:
		var e: Array = _left.pop_front()
		var b := _card(e[2], e[0])
		b.toggle_mode = true
		b.button_group = _group
		var it: Dictionary = e[2]
		b.pressed.connect(func(): _choose(it))
		_grid.add_child(b)


func _card(it: Dictionary, tier: int) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = CARD
	WardrobeTiers.dress(b, tier)
	b.set_meta("id", it["id"])
	b.tooltip_text = "%s\n%s\n%s" % [it["label"], what_it_is(it), LootTable.TIER_NAMES[tier]]
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(panel.picture_rect(it, b))
	var nm: Label = panel._label(str(it["label"]), 12, Color(1, 1, 1), true)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.max_lines_visible = 2
	v.add_child(nm)
	var rare: Label = panel._label(LootTable.TIER_NAMES[tier], 11, WardrobeTiers.color(tier))
	rare.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rare)
	return b


# "Angel head", "Demon horns"...
static func what_it_is(it: Dictionary) -> String:
	return "%s %s" % [str(it["role"]).capitalize(), ONE[it["role"]][it["kind"]]]


# The button under the cards, for the piece picked out ({}: none yet). A new one each time none is picked, so that its
# glow (voucher_panel.gd _glow) goes with the old one.
func _choose(it: Dictionary) -> void:
	_chosen = str(it.get("id", ""))
	if it.is_empty() or _keep == null:
		if _keep != null:
			_foot.remove_child(_keep)
			_keep.queue_free()
		_keep = Button.new()
		_keep.name = "Keep"
		_keep.disabled = true
		_keep.text = "Click a piece you like"
		_keep.focus_mode = Control.FOCUS_NONE   # (never by Enter or Space: it can't be taken back)
		_keep.custom_minimum_size.y = 42
		_keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_keep.clip_text = true
		_keep.pressed.connect(func(): panel.keep_choice(_chosen))
		_foot.add_child(_keep)
	_but.text = ""
	if it.is_empty():
		return
	var body := Unlocks.waits_for_body(it)
	if body != "":
		_but.text = "Not wearable yet: it only fits %s, and you don't own a whole outfit for that one." % Characters.body_label(body)
	_keep.disabled = false
	_keep.text = "Keep %s  (%s)" % [it["label"], what_it_is(it).to_lower()]
	_keep.tooltip_text = "This spends the voucher"
	panel._glow(_keep)


# Spent: what you got, large.
func _yours(it: Dictionary) -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	var said: Label = panel._label("It's yours!", 26, panel.GOLD)
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(said)
	var card := _card(it, LootTable.tier_of(str(it["id"])))
	card.custom_minimum_size = Vector2(200, 270)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var body := Unlocks.waits_for_body(it)
	var where: Label = panel._label("%s (%s) is in your Wardrobe. %s" % [it["label"], what_it_is(it).to_lower(), "Go try it on." if body == ""
			else "It can go on once you own a whole outfit for %s." % Characters.body_label(body)], 16, Color(1, 1, 1, 0.8), true)
	where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(where)
	_done("Lovely")


func _all_owned() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	var said: Label = panel._label("You already own every single piece there is. Show-off.", 20, panel.GOLD, true)
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(said)
	var keeps: Label = panel._label("Your voucher keeps until there is something new to spend it on.", 16, Color(1, 1, 1, 0.8), true)
	keeps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(keeps)
	_done("Fair enough")


func _done(text: String) -> void:
	var b := Button.new()
	b.name = "Done"
	b.text = text
	b.custom_minimum_size = Vector2(180, 42)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(panel.close)
	add_child(b)
