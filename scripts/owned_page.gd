# "My pieces": everything you own and how many of each (Dec 26: "In preparation for trading, we need to know how many
# of each piece we currently own... I only trade duplicates usually"). A page of the Rewards panel (voucher_panel.gd).
# The most copies come first, then by rarity and name; one team at a time, all of it or only what you have to spare.
# It only reads the counts the vouchers have kept since v0.14.0 (Unlocks.copies): nothing here gives, takes or trades.
extends VBoxContainer

const Unlocks = preload("res://scripts/unlocks.gd")
const LootTable = preload("res://scripts/loot_table.gd")
const WardrobeTiers = preload("res://scripts/wardrobe_tiers.gd")

const CARD := Vector2(132, 184)
const GAP := 8
const SLICE := 4000              # microseconds of a frame spent on making cards: hundreds of them at once were a stop

static var team := "angel"       # what you looked at last, while the game runs
static var spares := false

var panel: Script                # voucher_panel.gd (it loads this one)
var _grid: GridContainer
var _scroll: ScrollContainer
var _none: Label
var _teams := {}                 # role -> [its button, its name]
var _left := []                  # [item, copies] still to be put on a card


func _init(p: Script, room: Vector2) -> void:
	panel = p
	add_theme_constant_override("separation", 8)
	var t := Unlocks.tally()
	var words := "%d different piece%s of %d" % [t["kinds"], "" if t["kinds"] == 1 else "s", t["all"]]
	words += ", and %d spare cop%s: more than one of the same." % [t["spare"], "y" if t["spare"] == 1 else "ies"] if t["spare"] > 0 else ". No spare copies yet."
	if t["code"]:
		words = "A code unlocked everything for you, so it all shows at least x1. Spare copies, from your vouchers: %d." % t["spare"]
	add_child(panel._label(words, 15, Color(1, 1, 1, 0.8), true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	var group := ButtonGroup.new()
	for e in [["angel", "Angel"], ["demon", "Demon"]]:
		var b := _toggle(row, e[1], team == e[0])
		_teams[e[0]] = [b, e[1]]
		b.button_group = group
		var to: String = e[0]
		b.pressed.connect(func():
			team = to
			fill())
	var only := _toggle(row, "Only spares", spares)
	only.name = "Spares"
	only.tooltip_text = "Only what you have more than one of"
	only.toggled.connect(func(on):
		spares = on
		fill())
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size = room - Vector2(0, 150)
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
	add_child(WardrobeTiers.key_row())
	fill()


func _toggle(row: Control, text: String, on: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(120, 34)
	row.add_child(b)
	return b


# What the page lists now: [[item, copies], ...] in its order.
static func listed(role: String, only_spares: bool) -> Array:
	var out := []
	for it in Unlocks.catalogue(role):
		var n := Unlocks.copies(str(it["id"]))
		if n >= (2 if only_spares else 1):
			out.append([it, n, LootTable.tier_of(str(it["id"]))])
	out.sort_custom(func(a, b):
		if a[1] != b[1]:
			return a[1] > b[1]
		if a[2] != b[2]:
			return a[2] > b[2]
		return str(a[0]["label"]).naturalnocasecmp_to(str(b[0]["label"])) < 0)
	return out


func fill() -> void:
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_left = listed(team, spares)
	_scroll.scroll_vertical = 0
	_none.visible = _left.is_empty()
	_none.text = "Nothing twice yet. A voucher can bring a piece you already have: keep it, and it is counted here." if spares else "Nothing yet."
	for r in _teams:   # (how many cards are behind each)
		_teams[r][0].text = "%s  (%d)" % [_teams[r][1], listed(r, spares).size()]
	_some()


func _process(_delta: float) -> void:
	if not _left.is_empty():
		_some()


func _some() -> void:
	var from := Time.get_ticks_usec()
	while not _left.is_empty() and Time.get_ticks_usec() - from < SLICE:
		var e: Array = _left.pop_front()
		_grid.add_child(_card(e[0], e[1], e[2]))


func _card(it: Dictionary, n: int, tier: int) -> Control:
	var b := Button.new()   # (a picture to look at: a button only for its frame and its tooltip)
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = CARD
	b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	WardrobeTiers.dress(b, tier)
	b.set_meta("id", it["id"])
	b.set_meta("copies", n)
	b.tooltip_text = "%s\n%s\n%s\nYou have %d%s" % [it["label"], panel.kind_text(it), LootTable.TIER_NAMES[tier], n, " (%d to spare)" % (n - 1) if n > 1 else ""]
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
	var kind: Label = panel._label(panel.kind_name(it), 11, Color(1, 1, 1, 0.55))
	kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(kind)
	b.add_child(WardrobeTiers.count_tag(n, Vector2(CARD.x - 6.0, 34.0)))
	return b
