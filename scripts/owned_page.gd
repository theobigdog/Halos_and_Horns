# The Inventory: everything you own and how many of each, a page of the Rewards panel (voucher_panel.gd), opened from the
# Quests panel too. ("My pieces" up to v0.21.1.)
# It is laid out like the Wardrobe: the teams at the top left, and on the right a menu of slots that is the team's own
# (Halo and Blessing for an angel, Horns and Flame for a demon). It opens with both teams and every slot; pressing the team,
# slot or rarity that is on takes it off again. Every choice says how many cards are behind it.
# "Only spares" lists what you have more than `keep` of: what you could give away. That number is remembered between starts
# of the game (settings.cfg [inventory] keep: main.gd). The order never depends on how many you have: it is the Wardrobe's,
# slot after slot, in each the highest rarity first and then by name (WardrobeTiers.sort).
#
# listed() and behind() decide what is shown and in what order. Neither draws a thing, so whatever wants the same list (a
# trade, one day) asks them. This page only reads the counts the vouchers have kept since v0.14.0 (Unlocks.copies): it
# gives, takes and trades nothing. Its cards are buttons with the item's id, its copies and its spares in their metas.
extends VBoxContainer

const Unlocks = preload("res://scripts/unlocks.gd")
const LootTable = preload("res://scripts/loot_table.gd")
const WardrobeTiers = preload("res://scripts/wardrobe_tiers.gd")

const TEAMS := ["angel", "demon"]
# [an item's kind, what an angel calls that slot, what a demon calls it]: the Wardrobe's tabs in their order (wardrobe.gd
# SLOTS). A whole body fills three of those at once but is one thing to own, so here it has a line of its own after them.
const SLOTS := [["crown", "Halo", "Horns"], ["head", "Head", "Head"], ["upper", "Upper body", "Upper body"],
		["lower", "Lower body", "Lower body"], ["body", "Whole body", "Whole body"], ["skin", "Skin", "Skin"],
		["trail", "Blessing", "Flame"]]
const KEEP_MOST := 9             # how many of each you can ask to keep (a first guess)

const CARD := Vector2(132, 184)  # (at least this wide: the cards fill the row)
const GAP := 8
const HEAD := 30.0               # the line over each slot's cards
const MENU := 190.0              # the menu on the right
const TITLE := 50.0              # what the panel puts above this page (its title and buttons)
const AHEAD := 400.0             # px above and below what is in sight where the cards are made ahead
const SLICE := 4000              # microseconds of a frame spent on making cards: hundreds of them at once were a stop

static var keep := 1             # how many of each are yours to keep; the rest are to spare
static var save_keep := Callable()   # main.gd's: writes the settings

var panel: Script                # voucher_panel.gd (it loads this one)
var team := ""                   # "" for both
var slot := ""                   # "" for all of them
var tiers := []                  # the rarities asked for; none: any
var spares := false
var _teams := {}                 # "", "angel", "demon" -> its button
var _slots := {}                 # "", "crown"... -> its button (this team's)
var _tiers := {}                 # tier -> its button
var _menu: VBoxContainer         # the slots' buttons...
var _menu_of := "?"              # ...and the team they were made for
var _only: Button
var _less: Button
var _more: Button
var _kept: Label
var _words: Label
var _scroll: ScrollContainer
var _sheet: Control              # the cards, each placed by hand: in a container hundreds are sorted again for every new one
var _none: Label
var _left := []                  # [y, x, entry of listed()] still to be put on a card, from the top down
var _busy := false               # some of those in sight or near it are among them
var _seen_at := -1               # how far it was scrolled when cards were last made
var _across := 0.0               # the room for a row
var _wide := CARD.x


func _init(p: Script, room: Vector2) -> void:
	panel = p
	add_theme_constant_override("separation", 8)
	custom_minimum_size.y = maxf(room.y - TITLE, 200.0)
	add_child(_top())
	var both := HBoxContainer.new()
	both.size_flags_vertical = Control.SIZE_EXPAND_FILL
	both.add_theme_constant_override("separation", 12)
	add_child(both)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.add_child(_scroll)
	_sheet = Control.new()
	_sheet.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_sheet)
	_across = room.x - MENU - 12.0 - 14.0   # (12: between the two; 14: the scroll bar)
	_wide = floorf((_across + GAP) / _columns() - GAP)
	_none = panel._label("", 16, Color(1, 1, 1, 0.6), true)
	_none.position = Vector2(4, 12)
	_none.size.x = _across - 8.0
	_sheet.add_child(_none)
	both.add_child(_side())
	fill()


func _columns() -> int:
	return maxi(2, int((_across + GAP) / (CARD.x + GAP)))


# ---------------- what is shown ----------------

# Everything you own that these choices let through, in the Inventory's order: [{"item", "copies", "tier"}, ...].
# `role`: "angel", "demon" or "" for both (a slot's angel cards, then its demon ones). `slots`: item kinds, `rarities`: tiers;
# an empty list lets all of them through. `keep_back`: how many of each are kept: only what you have more of is listed (0:
# all you own). A tester's everything-code gives one of each; the copies past that came from vouchers (Unlocks.copies).
static func listed(role := "", slots := [], rarities := [], keep_back := 0) -> Array:
	var out := []
	for s in SLOTS:
		if not slots.is_empty() and not s[0] in slots:
			continue
		for r in TEAMS:
			if role != "" and r != role:
				continue
			var here := []
			for it in Unlocks.catalogue(r):
				if it["kind"] != s[0]:
					continue
				var tier := LootTable.tier_of(str(it["id"]))
				if not rarities.is_empty() and not tier in rarities:
					continue
				var n := Unlocks.copies(str(it["id"]))
				if n > maxi(keep_back, 0):
					here.append([tier, it["label"], {"item": it, "copies": n, "tier": tier}])
			for e in WardrobeTiers.sort(here):
				out.append(e[2])
	return out


# How many cards each choice would show, the others left as they are: {"teams": {"", "angel", "demon"}, "slots": {"" and
# every kind}, "tiers": {0 to 4}}.
static func behind(role := "", slots := [], rarities := [], keep_back := 0) -> Dictionary:
	var c := {"teams": {"": 0}, "slots": {"": 0}, "tiers": {}}
	for r in TEAMS:
		c["teams"][r] = 0
	for s in SLOTS:
		c["slots"][s[0]] = 0
	for t in LootTable.TIER_NAMES.size():
		c["tiers"][t] = 0
	for e in listed("", [], [], keep_back):
		var it: Dictionary = e["item"]
		var a: bool = role == "" or it["role"] == role
		var b: bool = slots.is_empty() or it["kind"] in slots
		var d: bool = rarities.is_empty() or e["tier"] in rarities
		if b and d:
			c["teams"][""] += 1
			c["teams"][it["role"]] += 1
		if a and d:
			c["slots"][""] += 1
			c["slots"][it["kind"]] += 1
		if a and b:
			c["tiers"][e["tier"]] += 1
	return c


# How many of `copies` are left over once you've kept yours.
static func to_spare(copies: int, keep_back: int) -> int:
	return maxi(copies - maxi(keep_back, 0), 0)


# The slots a team has anything in, by its own names for them: [[kind, name], ...]. Both: "Halo / Horns".
static func menu_of(role: String) -> Array:
	var kinds := {}
	for r in TEAMS:
		if role == "" or r == role:
			for it in Unlocks.catalogue(r):
				kinds[it["kind"]] = true
	return SLOTS.filter(func(s): return kinds.has(s[0])).map(func(s): return [s[0], slot_name(s[0], role)])


static func slot_name(kind: String, role := "") -> String:
	for s in SLOTS:
		if s[0] == kind:
			if role == "" and s[1] != s[2]:
				return "%s / %s" % [s[1], s[2]]
			return s[2] if role == "demon" else s[1]
	return ""


# ---------------- the page ----------------

# The teams, the spares and a line of words.
func _top() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for e in [["", "Both teams"], ["angel", "Angel"], ["demon", "Demon"]]:
		var to: String = e[0]
		var act := func(): team = "" if team == to else to
		_teams[to] = _toggle(row, e[1], act, 112.0)
	var gap := Control.new()
	gap.custom_minimum_size.x = 14
	row.add_child(gap)
	_only = _toggle(row, "Only spares", func(): spares = not spares, 146.0)
	_only.name = "Spares"
	row.add_child(panel._label("Keep", 14, Color(1, 1, 1, 0.75)))
	_less = _step(row, "-", -1)
	_kept = panel._label("1", 17, panel.GOLD)
	_kept.name = "Kept"
	_kept.custom_minimum_size.x = 18
	_kept.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(_kept)
	_more = _step(row, "+", 1)
	row.add_child(panel._label("of each", 14, Color(1, 1, 1, 0.75)))
	_words = panel._label("", 13, Color(1, 1, 1, 0.65), true)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_words.size_flags_vertical = Control.SIZE_FILL
	row.add_child(_words)
	return row


# The slots, and under them the rarities, each in its own color (so they are the key to the cards' frames as well).
func _side() -> Control:
	var hold := ScrollContainer.new()   # (it only scrolls in a very small window)
	hold.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hold.custom_minimum_size.x = MENU
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	hold.add_child(col)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 3)
	col.add_child(_menu)
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	col.add_child(gap)
	col.add_child(panel._label("Rarity", 13, Color(1, 1, 1, 0.6)))
	for t in range(LootTable.TIER_NAMES.size() - 1, -1, -1):
		_tiers[t] = _line(col, LootTable.TIER_NAMES[t], _turn_tier.bind(t), WardrobeTiers.color(t))
		_tiers[t].tooltip_text = "Only these. Several rarities can be on at once"
	return hold


func _turn_tier(t: int) -> void:
	if t in tiers:
		tiers.erase(t)
	else:
		tiers.append(t)


func _fill_menu() -> void:
	if _menu_of == team:
		return
	_menu_of = team
	for c in _menu.get_children():
		_menu.remove_child(c)
		c.queue_free()
	_slots.clear()
	for s in [["", "All slots"]] + menu_of(team):
		var to: String = s[0]
		var act := func(): slot = "" if slot == to else to
		_slots[to] = _line(_menu, s[1], act, Color(1, 1, 1))
	if not _slots.has(slot):
		slot = ""   # (an angel has no whole bodies)


func _toggle(row: Control, text: String, act: Callable, wide: float) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(wide, 34)
	b.add_theme_font_size_override("font_size", 15)
	b.set_meta("says", text)
	_dress(b, panel.GOLD)
	b.pressed.connect(func():
		act.call()
		fill())
	row.add_child(b)
	return b


# A line of the menu: its name on the left, how many on the right.
func _line(col: Control, text: String, act: Callable, tint: Color) -> Button:
	var b := _toggle(col, text, act, 0.0)
	b.custom_minimum_size.y = 29
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if tint != Color(1, 1, 1):
		_dress(b, tint)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(k, tint)
	var n: Label = panel._label("", 13, Color(tint, 0.65))
	n.name = "Count"
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	n.offset_right = -9.0
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(n)
	return b


func _step(row: Control, text: String, by: int) -> Button:
	var b := Button.new()
	b.name = "Less" if by < 0 else "More"
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(30, 30)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dress(b, panel.GOLD)
	b.pressed.connect(func(): set_keep(keep + by))
	row.add_child(b)
	return b


static var _styles := {}


# Dark, and lit in `rim` while it is on.
static func _dress(b: Button, rim: Color) -> void:
	if not _styles.has(rim):
		var group := {}
		for k: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var on := k.contains("pressed")
			var s := StyleBoxFlat.new()
			s.bg_color = Color(rim, 0.2 if k == "hover_pressed" else 0.15) if on else Color(1, 1, 1, {"hover": 0.11, "disabled": 0.02}.get(k, 0.05))
			s.border_color = Color(rim, 0.9 if on else 0.0)
			s.set_border_width_all(1)
			s.set_corner_radius_all(5)
			s.content_margin_left = 9
			s.content_margin_right = 9
			group[k] = s
		_styles[rim] = group
	for k in _styles[rim]:
		b.add_theme_stylebox_override(k, _styles[rim][k])


# How many of each you keep from now on (the - and + buttons).
func set_keep(n: int) -> void:
	n = clampi(n, 1, KEEP_MOST)
	if n == keep:
		return
	keep = n
	if save_keep.is_valid():
		save_keep.call()
	fill(not spares)


# The cards the choices ask for. `stay`: scrolled as it was (the same cards, only their numbers changed).
func fill(stay := false) -> void:
	_fill_menu()
	for c in _sheet.get_children():
		if c != _none:
			_sheet.remove_child(c)
			c.queue_free()
	var kinds := [] if slot == "" else [slot]
	var back := keep if spares else 0
	var show := listed(team, kinds, tiers, back)
	_count(behind(team, kinds, tiers, back), listed(team, kinds, tiers, keep).size())
	_sheet.custom_minimum_size.y = maxf(_lay(show), 60.0)
	_none.visible = show.is_empty()
	_none.text = "Nothing here yet."
	if spares:
		_none.text = "Nothing to spare here: you have no more than %s of anything." % ("one" if keep == 1 else str(keep))
	if not stay:
		_scroll.scroll_vertical = 0
	_make_near(_scroll.scroll_vertical)


# Where every card goes: in order, each slot of each team under a line with its name. A slot begins a new row, unless all of
# it fits beside the ones before it (three halos, two horns, one head). Gives back how high it all is.
func _lay(show: Array) -> float:
	_left.clear()
	var cols := _columns()
	var y := 0.0       # the top of the row being filled...
	var col := 0       # ...and how many of its places are taken
	var i := 0
	while i < show.size():
		var it: Dictionary = show[i]["item"]
		var n := 1
		while i + n < show.size() and show[i + n]["item"]["role"] == it["role"] and show[i + n]["item"]["kind"] == it["kind"]:
			n += 1
		if col > 0 and n > cols - col:
			y += HEAD + CARD.y + GAP
			col = 0
		_sheet.add_child(_over(it, n, Vector2(col * (_wide + GAP), y), mini(n, cols) * (_wide + GAP) - GAP))
		for k in n:
			@warning_ignore("integer_division")
			_left.append([y + HEAD + (k / cols) * (CARD.y + GAP), (col + k % cols) * (_wide + GAP), show[i + k]])
		if n > cols:
			y += HEAD + ceili(float(n) / cols) * (CARD.y + GAP)
		else:
			col += n
		i += n
	return y if col == 0 else y + HEAD + CARD.y + GAP


# The line over a slot's cards: whose, which and how many.
func _over(it: Dictionary, n: int, at: Vector2, wide: float) -> Control:
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = at
	box.size = Vector2(wide, HEAD)
	box.clip_contents = true
	box.set_meta("over", [it["role"], it["kind"]])
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.position = Vector2(2, 3)
	row.add_theme_constant_override("separation", 7)
	var words := [str(it["role"]).capitalize(), slot_name(it["kind"], it["role"])]
	if n > 1:
		row.add_child(panel._label("%s  ·  %s" % words, 14, Color(1.0, 0.88, 0.62)))
		row.add_child(panel._label(str(n), 13, Color(1, 1, 1, 0.5)))
	else:   # (over one card there is just room for the longest: "Demon · Upper body")
		row.add_child(panel._label("%s · %s" % words, 13, Color(1.0, 0.88, 0.62)))
	box.add_child(row)
	var line := ColorRect.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.color = Color(1.0, 0.88, 0.62, 0.22)
	line.position.y = HEAD - 6.0
	line.size = Vector2(wide, 1)
	box.add_child(line)
	return box


# How many are behind each choice, and which are on.
func _count(c: Dictionary, spare: int) -> void:
	for r in _teams:
		_teams[r].text = "%s  (%d)" % [_teams[r].get_meta("says"), c["teams"][r]]
		_teams[r].set_pressed_no_signal(r == team)
	for s in _slots:
		_lit(_slots[s], c["slots"][s], s == slot)
	for t in _tiers:
		_lit(_tiers[t], c["tiers"][t], t in tiers)
	_only.text = "%s  (%d)" % [_only.get_meta("says"), spare]
	_only.set_pressed_no_signal(spares)
	_only.tooltip_text = "Only what you have more than %s of" % ("one" if keep == 1 else str(keep))
	_kept.text = str(keep)
	_less.disabled = keep <= 1
	_more.disabled = keep >= KEEP_MOST
	_less.tooltip_text = "Keep fewer of each for yourself"
	_more.tooltip_text = "Keep more of each for yourself. The rest are to spare"
	var t := Unlocks.tally()
	var over := 0
	for e in listed("", [], [], keep):
		over += to_spare(e["copies"], keep)
	_words.text = "%d of %d pieces, %d to spare" % [t["kinds"], t["all"], over]
	if t["code"]:
		_words.text = "Your code gives x1 of everything. %d to spare" % over


func _lit(b: Button, n: int, on: bool) -> void:
	b.set_pressed_no_signal(on)
	(b.get_node("Count") as Label).text = str(n)
	b.modulate.a = 1.0 if n > 0 or on else 0.45


func _process(_delta: float) -> void:
	if _busy or (not _left.is_empty() and _seen_at != _scroll.scroll_vertical):
		_make_near(_scroll.scroll_vertical)


# Makes the cards in sight, then those just above and below, for a slice of the frame. The others wait until they are near.
# `at`: how far it is scrolled.
func _make_near(at: int) -> void:
	var from := Time.get_ticks_usec()
	_seen_at = at
	_busy = false
	for margin: float in [0.0, AHEAD]:
		var i := 0
		while i < _left.size():
			var e: Array = _left[i]
			if e[0] > _seen_at + custom_minimum_size.y + margin:
				break   # (they go from the top down)
			if e[0] + CARD.y < _seen_at - margin:
				i += 1
				continue
			if Time.get_ticks_usec() - from > SLICE:
				_busy = true
				return
			_left.remove_at(i)
			var b := _card(e[2]["item"], e[2]["copies"], e[2]["tier"])
			b.position = Vector2(e[1], e[0])
			_sheet.add_child(b)
			if e[2]["item"]["kind"] == "trail":   # (a real throw or flame: its first picture is the slow part, so one a frame)
				_busy = true
				return


func _card(it: Dictionary, n: int, tier: int) -> Control:
	var over := to_spare(n, keep)
	var b := Button.new()   # (a picture to look at, until there is something to pick them for)
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(_wide, CARD.y)
	b.size = b.custom_minimum_size
	b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	WardrobeTiers.dress(b, tier)
	b.set_meta("id", it["id"])
	b.set_meta("copies", n)
	b.set_meta("spare", over)
	b.tooltip_text = "%s\n%s\n%s\nYou have %d" % [it["label"], panel.kind_text(it), LootTable.TIER_NAMES[tier], n]
	if n > 1:
		b.tooltip_text += ": %s to spare if you keep %d" % [str(over) if over > 0 else "none", keep]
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
	var last: Label = panel._label("%d to spare" % over, 11, panel.GOLD) if over > 0 else panel._label(panel.kind_name(it), 11, Color(1, 1, 1, 0.55))
	last.name = "Last"
	last.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(last)
	b.add_child(WardrobeTiers.count_tag(n, Vector2(_wide - 6.0, 34.0)))
	return b
