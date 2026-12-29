# The Inventory: everything you own and how many of each, a page of the menus (menu_wardrobe.gd puts it up), from the main menu and
# from the page behind your name plate. ("My pieces" up to v0.21.1.)
# On the left what to show: the teams, the slots, the rarities, only spares. The slots are the team's own (Halo and Blessing for
# an angel, Horns and Flame for a demon). It opens with both teams and every slot; pressing the team,
# slot or rarity that is on takes it off again. Every choice says how many cards are behind it.
# "Only spares" lists what you have more than `keep` of: what you could give away. That number is remembered between starts
# of the game (settings.cfg [inventory] keep: main.gd). The order never depends on how many you have: it is the Wardrobe's,
# slot after slot, in each the highest rarity first and then by name (WardrobeTiers.sort).
# A click on a card says what it is at the foot, and there it can be put on (main menu only: `wear`).
#
# listed() and behind() decide what is shown and in what order. Neither draws a thing, so whatever wants the same list (a
# trade, one day) asks them. This page only reads the counts the vouchers have kept since v0.14.0 (Unlocks.copies): it
# gives, takes and trades nothing. Its cards are buttons with the item's id, its copies and its spares in their metas.
extends HBoxContainer

const Unlocks = preload("res://scripts/unlocks.gd")
const LootTable = preload("res://scripts/loot_table.gd")
const WardrobeTiers = preload("res://scripts/wardrobe_tiers.gd")
const VoucherPanel = preload("res://scripts/voucher_panel.gd")
const Progress = preload("res://scripts/progress.gd")
const CardFrame = preload("res://scripts/card_frame.gd")
const Kit = preload("res://scripts/menu_kit.gd")

const TEAMS := ["angel", "demon"]
# [an item's kind, what an angel calls that slot, what a demon calls it]: the Wardrobe's tabs in their order (wardrobe.gd
# SLOTS). A whole body fills three of those at once but is one thing to own, so here it has a line of its own after them.
const SLOTS := [["crown", "Halo", "Horns"], ["head", "Head", "Head"], ["upper", "Upper body", "Upper body"],
		["lower", "Lower body", "Lower body"], ["body", "Whole body", "Whole body"], ["skin", "Skin", "Skin"],
		["trail", "Blessing", "Flame"]]
const KEEP_MOST := 9             # how many of each you can ask to keep (a first guess)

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

const CHOICES := 450.0           # in the drawing's pixels (menu_kit.gd): how wide the choices on the left are (half as much more for big text)...
const FOOT := 100.0              # ...how high the strip at the foot (two lines of big text need more)...
const CARD := Vector2(190, 250)  # ...and a card (at least this wide: the cards fill the row)
const GAP := Vector2(18, 30)
const AHEAD := 500.0             # above and below what is in sight where the cards are made ahead
const SLICE := 4000              # microseconds of a frame spent on making cards: hundreds of them at once were a stop

static var keep := 1             # how many of each are yours to keep; the rest are to spare
static var save_keep := Callable()   # main.gd's: writes the settings

var wear := Callable()           # puts an item on (gets it); none: they can only be looked at
var voucher := Callable()        # opens the vouchers waiting
var special := Callable()        # ...and a special one
var team := ""                   # "" for both
var slot := ""                   # "" for all of them
var tiers := []                  # the rarities asked for; none: any
var spares := false
var chosen := ""                 # the id of the card clicked last
var _was: Dictionary             # what is chosen, for the next page of it (the window or the text size changed)
var _teams := {}                 # "", "angel", "demon" -> its button
var _slots := {}                 # "", "crown"... -> its button (this team's)
var _tiers := {}                 # tier -> its button
var _menu: VBoxContainer         # the slots' buttons...
var _menu_of := "?"              # ...and the team they were made for
var _over: Label                 # how many are to spare
var _keep_row: Control
var _less: Button
var _more: Button
var _kept: Label
var _foot: HBoxContainer
var _scroll: ScrollContainer
var _sheet: Control              # the cards, each placed by hand: in a container hundreds are sorted again for every new one
var _none: Label
var _left := []                  # [y, x, entry of listed()] still to be put on a card, from the top down
var _busy := false               # some of those in sight or near it are among them
var _seen_at := -1               # how far it was scrolled when cards were last made
var _high := 0.0                 # how much of the sheet is in sight, about
var _across := 0.0               # the room for a row
var _card := Vector2.ZERO        # a card, the room between two, and the line over a slot's: in the screen's pixels
var _gap := Vector2.ZERO
var _head := 0.0


# `room`: what there is for all of it, in the drawing's pixels. `was`: what was chosen when it was here last (it keeps that up to date).
func _init(room: Vector2, was := {}) -> void:
	_was = was
	team = was.get("team", "")
	slot = was.get("slot", "")
	tiers = was.get("tiers", [])
	spares = was.get("spares", false)
	chosen = was.get("chosen", "")
	name = "Inventory"
	custom_minimum_size = Vector2(Kit.r(room.x), Kit.r(room.y))
	add_theme_constant_override("separation", roundi(Kit.r(24)))
	add_child(_choices())
	var right := Kit.col(16)
	add_child(Kit.fill(right))
	_sheet = Control.new()
	_sheet.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll = Kit.scroll(_sheet, "inventory", 14.0)
	right.add_child(Kit.tall(Kit.panel(_scroll, "panel", Vector2(10, 6))))
	_gap = Vector2(roundf(Kit.r(GAP.x)), roundf(Kit.r(GAP.y)))
	_head = roundf(Kit.f(26) * 1.3 + Kit.r(30))
	var foot := maxf(Kit.r(FOOT), Kit.f(28) * 2.7 + Kit.r(24))
	_high = Kit.r(room.y - 28.0) - foot
	_across = Kit.r(room.x - _left_wide() - 24.0 - 20.0 - 26.0) - _scroll.get_v_scroll_bar().get_combined_minimum_size().x - 2.0
	_card = Vector2(floorf((_across + _gap.x) / _columns() - _gap.x), roundf(Kit.r(CARD.y) * (1.0 + (Kit.text - 1.0) * 0.35)))
	_none = Kit.label("", 28.0, Kit.CREAM, true)
	_none.position = Vector2(Kit.r(6), Kit.r(20))
	_none.size.x = _across - Kit.r(12)
	_sheet.add_child(_none)
	_foot = Kit.row(20)
	_foot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var holds := Control.new()   # (words that wrap ask for the height of a column of letters till they know how wide they may be)
	holds.add_child(_foot)
	var strip := Kit.panel(holds, "panel", Vector2(24, 12))
	strip.custom_minimum_size.y = foot
	right.add_child(strip)
	fill()


static func _left_wide() -> float:
	return CHOICES * lerpf(1.0, Kit.text, 0.5)


func _columns() -> int:
	return maxi(2, int((_across + _gap.x) / (Kit.r(CARD.x) * lerpf(1.0, Kit.text, 0.5) + _gap.x)))


# The teams, the slots, the rarities in their own colors (so they are the key to the cards' frames as well), the spares.
func _choices() -> Control:
	var all := Kit.col(14)
	var row := Kit.row(12)
	all.add_child(row)
	for e in [["", "Both"], ["angel", "Angel"], ["demon", "Demon"]]:
		var to: String = e[0]
		_teams[to] = Kit.fill(_over_and_under(Kit.label(e[1], 25.0, Kit.CREAM, false, true), func(): team = "" if team == to else to))
		_teams[to].name = "Team_" + (to if to != "" else "both")
		row.add_child(_teams[to])
	_menu = Kit.col(12)
	all.add_child(_menu)
	var rare := Kit.row(10)
	all.add_child(rare)
	for t in LootTable.TIER_NAMES.size():
		var dot := Panel.new()
		var s := StyleBoxFlat.new()
		s.bg_color = WardrobeTiers.color(t)
		s.set_corner_radius_all(roundi(Kit.r(14)))
		dot.add_theme_stylebox_override("panel", s)
		dot.custom_minimum_size = Vector2(Kit.r(28), Kit.r(28))
		dot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tiers[t] = Kit.fill(_over_and_under(dot, _turn_tier.bind(t)))
		_tiers[t].name = LootTable.TIER_NAMES[t]
		_tiers[t].tooltip_text = "%s. Several rarities can be on at once" % LootTable.TIER_NAMES[t]
		rare.add_child(_tiers[t])
	var only := Kit.row(14)
	all.add_child(only)
	var words := Kit.col(0)
	words.add_child(Kit.label("Only spares", 28.0, Kit.CREAM, false, true))
	_over = Kit.label("", 24.0, Kit.DIM, true)
	words.add_child(_over)
	only.add_child(Kit.fill(words))
	var turn := Kit.switch(spares, func(on):
		spares = on
		fill())
	turn.name = "Spares"
	turn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	only.add_child(turn)
	_keep_row = Kit.row(14)
	all.add_child(_keep_row)
	var says := Kit.label("Keep", 28.0, Kit.CREAM, false, true)
	says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_keep_row.add_child(Kit.fill(says))
	var step := Kit.stepper(str(keep), func(d): set_keep(keep + d))
	_keep_row.add_child(step)
	_less = step.get_node("Less")
	_more = step.get_node("More")
	_kept = step.get_node("Value")
	_kept.custom_minimum_size.x = Kit.r(66)
	_less.tooltip_text = "Keep fewer of each for yourself"
	_more.tooltip_text = "Keep more of each for yourself. The rest are to spare"
	var p := Kit.panel(Kit.scroll(all, "choices", 24.0), "panel", Vector2(12, 2))
	p.custom_minimum_size.x = Kit.r(_left_wide())
	return p


func _turn_tier(t: int) -> void:
	if t in tiers:
		tiers.erase(t)
	else:
		tiers.append(t)


# A button with something over its number.
func _over_and_under(what: Control, act: Callable) -> Button:
	var b := Kit.Btn.new()
	b.small = true
	var v := Kit.col(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(v)
	v.add_child(what)
	if what is Label:
		what.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.set_meta("words", what)
	var n := Kit.label("", 22.0, Kit.DIM)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.name = "Count"
	v.add_child(n)
	b.set_meta("count", n)
	b.custom_minimum_size.y = maxf(Kit.r(72), (Kit.f(25) + Kit.f(22)) * 1.25 + Kit.r(10))
	b.pressed.connect(func():
		act.call()
		fill())
	return b


func _fill_menu() -> void:
	if _menu_of == team:
		return
	_menu_of = team
	for c in _menu.get_children():
		_menu.remove_child(c)
		c.queue_free()
	_slots.clear()
	for s in [["", "Everything"]] + menu_of(team):
		var to: String = s[0]
		var b := Kit.btn(s[1], func():
			slot = "" if slot == to else to
			fill())
		b.name = "Slot_" + (to if to != "" else "all")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = Kit.r(43)
		var n := Kit.label("", 24.0, Kit.DIM)
		n.name = "Count"
		n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		n.offset_right = -Kit.r(16)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(n)
		b.set_meta("count", n)
		_menu.add_child(b)
		_slots[to] = b
	if not _slots.has(slot):
		slot = ""   # (an angel has no whole bodies)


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
	_was.merge({"team": team, "slot": slot, "tiers": tiers, "spares": spares, "chosen": chosen}, true)
	for c in _sheet.get_children():
		if c != _none:
			_sheet.remove_child(c)
			c.queue_free()
	var kinds := [] if slot == "" else [slot]
	var back := keep if spares else 0
	var show := listed(team, kinds, tiers, back)
	_count(behind(team, kinds, tiers, back), listed(team, kinds, tiers, keep).size())
	_sheet.custom_minimum_size.y = maxf(_lay(show), Kit.r(90))
	_none.visible = show.is_empty()
	_none.text = "Nothing here yet."
	if spares:
		_none.text = "Nothing to spare here: you have no more than %s of anything." % ("one" if keep == 1 else str(keep))
	if not stay:
		_scroll.scroll_vertical = 0
	_make_near(_scroll.scroll_vertical)
	_say()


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
			y += _head + _card.y + _gap.y
			col = 0
		_sheet.add_child(_heading(it, n, Vector2(col * (_card.x + _gap.x), y), mini(n, cols) * (_card.x + _gap.x) - _gap.x))
		for k in n:
			@warning_ignore("integer_division")
			_left.append([y + _head + (k / cols) * (_card.y + _gap.y), (col + k % cols) * (_card.x + _gap.x), show[i + k]])
		if n > cols:
			y += _head + ceili(float(n) / cols) * (_card.y + _gap.y)
		else:
			col += n
		i += n
	return y if col == 0 else y + _head + _card.y + _gap.y


# The line over a slot's cards: whose, which and how many.
func _heading(it: Dictionary, n: int, at: Vector2, wide: float) -> Control:
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = at
	box.size = Vector2(wide, _head)
	box.clip_contents = true
	box.set_meta("over", [it["role"], it["kind"]])
	var tint := Kit.GOLD if it["role"] == "angel" else Kit.HOT
	var l := Kit.label("%s  ·  %s" % [str(it["role"]).capitalize(), slot_name(it["kind"], it["role"])] if n > 1
			else slot_name(it["kind"], it["role"]), 26.0, tint, false, true)   # (over one card there is just room for the longest: "Upper body")
	box.add_child(l)
	if n > 1:
		var many := Kit.label(str(n), 24.0, Kit.DIM)
		many.position.x = WardrobeTiers.wide_of(l) + Kit.r(14)
		box.add_child(many)
	var line := ColorRect.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.color = Color(tint, 0.25)
	line.position.y = Kit.f(26) * 1.3 + Kit.r(3)
	line.size = Vector2(wide, maxf(Kit.r(1.5), 1.0))
	box.add_child(line)
	return box


# How many are behind each choice, and which are on.
func _count(c: Dictionary, spare: int) -> void:
	for r in _teams:
		_lit(_teams[r], c["teams"][r], r == team)
	for s in _slots:
		_lit(_slots[s], c["slots"][s], s == slot)
	for t in _tiers:
		_lit(_tiers[t], c["tiers"][t], t in tiers)
	_over.text = "%d of these" % spare if spare > 0 else "None of these"
	_keep_row.visible = spares
	_kept.text = str(keep)
	_less.disabled = keep <= 1
	_more.disabled = keep >= KEEP_MOST


func _lit(b: Kit.Btn, n: int, on: bool) -> void:
	Kit.dress(b, "on" if on else "mix", 11.0, Vector2(16, 5), 25.0)
	b.choose(on)
	(b.get_meta("count") as Label).text = str(n)
	b.modulate.a = 1.0 if n > 0 or on else 0.45


# The strip at the foot: the card clicked last, or how much of everything there is.
func _say() -> void:
	for c in _foot.get_children():
		_foot.remove_child(c)
		c.queue_free()
	var it := Unlocks.item(chosen) if chosen != "" else {}
	if it.is_empty():
		var t := Unlocks.tally()
		var over := 0
		for e in listed("", [], [], keep):
			over += to_spare(e["copies"], keep)
		var have := "Your code gives x1 of everything. %d to spare." % over if t["code"] else "%d of %d pieces, %d to spare." % [t["kinds"], t["all"], over]
		var l := Kit.label(have + (" Click one to wear it." if wear.is_valid() else ""), 28.0, Kit.DIM, true)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_foot.add_child(Kit.fill(l))
	else:
		var line := HFlowContainer.new()
		line.add_theme_constant_override("h_separation", roundi(Kit.r(16)))
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(Kit.label(it["label"], 30.0, Kit.CREAM, false, true))
		line.add_child(WardrobeTiers.pill(LootTable.tier_of(chosen)))
		var n := Unlocks.copies(chosen)
		var over := to_spare(n, keep)
		line.add_child(Kit.label("%s. You have %d%s" % [VoucherPanel.kind_text(it), n, ", %d to spare" % over if over > 0 else ""], 26.0, Kit.DIM))
		_foot.add_child(Kit.fill(line))
		if wear.is_valid() and n > 0:
			_foot.add_child(_mid(Kit.btn("Wear it", func(): wear.call(it), "mix", false, "Puts it on and goes to the Wardrobe")))
	var many := int(Progress.data()["vouchers"])
	if special.is_valid() and Progress.choices_left() > 0:
		_foot.add_child(_mid(Kit.btn("Special voucher", special, "go", false, "One piece, your pick")))
	if voucher.is_valid() and many > 0:
		_foot.add_child(_mid(Kit.btn("%d voucher%s ready" % [many, "" if many == 1 else "s"], voucher, "go", false, "Pick one of three things, and keep it")))


func _mid(c: Control) -> Control:
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


func _choose(id: String) -> void:
	chosen = id
	_was["chosen"] = id
	for c in _sheet.get_children():
		if c.has_meta("id"):
			c.set_pressed_no_signal(c.get_meta("id") == id)
			c.choose(c.button_pressed)
	_say()


func _process(_delta: float) -> void:
	if _busy or (not _left.is_empty() and _seen_at != _scroll.scroll_vertical):
		_make_near(_scroll.scroll_vertical)


# Makes the cards in sight, then those just above and below, for a slice of the frame. The others wait until they are near.
# `at`: how far it is scrolled.
func _make_near(at: int) -> void:
	var from := Time.get_ticks_usec()
	_seen_at = at
	_busy = false
	for margin: float in [0.0, Kit.r(AHEAD)]:
		var i := 0
		while i < _left.size():
			var e: Array = _left[i]
			if e[0] > _seen_at + maxf(_high, _scroll.size.y) + margin:
				break   # (they go from the top down)
			if e[0] + _card.y < _seen_at - margin:
				i += 1
				continue
			if Time.get_ticks_usec() - from > SLICE:
				_busy = true
				return
			_left.remove_at(i)
			var b := _make(e[2]["item"], e[2]["copies"], e[2]["tier"])
			b.position = Vector2(e[1], e[0])
			_sheet.add_child(b)
			if e[2]["item"]["kind"] == "trail":   # (a real throw or flame: its first picture is the slow part, so one a frame)
				_busy = true
				return


func _make(it: Dictionary, n: int, tier: int) -> Control:
	var over := to_spare(n, keep)
	var b := Kit.Btn.new()
	b.toggle_mode = true
	b.custom_minimum_size = _card
	b.size = _card
	WardrobeTiers.dress(b, tier)
	WardrobeTiers.shade(b)
	b.place_halo(Vector2(_card.x * 0.5 / Kit.u, 0), Vector2(110, 40))
	b.set_meta("id", it["id"])
	b.set_meta("copies", n)
	b.set_meta("spare", over)
	b.tooltip_text = "%s\n%s\n%s\nYou have %d" % [it["label"], VoucherPanel.kind_text(it), LootTable.TIER_NAMES[tier], n]
	if n > 1:
		b.tooltip_text += ": %s to spare if you keep %d" % [str(over) if over > 0 else "none", keep]
	b.pressed.connect(_choose.bind(it["id"]))
	var v := Kit.col(0)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, roundi(Kit.r(9)))
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var pic := VoucherPanel.picture_rect(it, b)
	v.add_child(pic)
	CardFrame.behind(b, pic)
	v.add_child(WardrobeTiers.card_name(str(it["label"]), _card.x))
	if over > 0:
		var last := Kit.label("%d to spare" % over, 22.0, Kit.GOLD)
		last.name = "Last"
		last.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(last)
	b.add_child(WardrobeTiers.count_tag(n))
	b.set_pressed_no_signal(it["id"] == chosen)
	b.choose(it["id"] == chosen)
	return b
