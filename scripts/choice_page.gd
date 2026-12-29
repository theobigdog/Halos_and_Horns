# What a special voucher can be spent on (menu_wardrobe.gd special() has the window it stands in): every single piece you don't own yet,
# of any rarity, one team and one kind at a time, the rarest first. A click on a card only picks it out; the button at the window's foot
# keeps it and spends the voucher (Unlocks.pick_choice).
extends VBoxContainer

const Characters = preload("res://scripts/characters.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const LootTable = preload("res://scripts/loot_table.gd")
const WardrobeTiers = preload("res://scripts/wardrobe_tiers.gd")
const VoucherPanel = preload("res://scripts/voucher_panel.gd")
const CardFrame = preload("res://scripts/card_frame.gd")
const Kit = preload("res://scripts/menu_kit.gd")

const CARD := Vector2(210, 280)  # in the drawing's pixels (menu_kit.gd): a card is at least this wide, they fill the row
const GAP := Vector2(18, 30)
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

var foot: VBoxContainer          # the window's last row: the button, and what to know before pressing it
var _keep_it: Callable           # gets the id of the piece to keep
var _grid: GridContainer
var _scroll: ScrollContainer
var _none: Label
var _teams := {}                 # role -> its button
var _kinds := {}                 # kind -> its button
var _left := []                  # [tier, name, item] still to be put on a card
var _card_size := Vector2.ZERO
var _but: Label
var _keep: Button
var _chosen := ""


static func all_owned() -> bool:
	return TEAMS.all(func(t): return Unlocks.choice_items(t[0]).is_empty())


# `room`: what there is for the page and its foot, in the drawing's pixels.
func _init(room: Vector2, keep_it: Callable) -> void:
	_keep_it = keep_it
	add_theme_constant_override("separation", roundi(Kit.r(14)))
	foot = Kit.col(8)
	foot.name = "Foot"
	_but = Kit.label("", 24.0, Kit.HOT, false)
	_but.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_but.custom_minimum_size.y = Kit.f(24) * 1.4   # (its room is always there, or the cards would jump under the mouse)
	foot.add_child(_but)
	foot.custom_minimum_size.y = Kit.f(24) * 1.4 + Kit.r(8.0 + 74.0)
	var says := Kit.label("One piece, your pick. Choose like you'll be wearing it for eternity. (What you own already isn't here, nor are whole outfits and colors.)", 26.0, Kit.CREAM, true)
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(says)
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", roundi(Kit.r(14)))
	row.add_theme_constant_override("v_separation", roundi(Kit.r(16)))
	add_child(row)
	for t in TEAMS:
		var to: String = t[0]
		_teams[to] = _choice(row, t[1], func(): team = to)
		_teams[to].name = "Team_" + to
	var gap := Control.new()
	gap.custom_minimum_size.x = Kit.r(24)
	row.add_child(gap)
	for k: String in KINDS:
		_kinds[k] = _choice(row, "", func(): kind = k)
		_kinds[k].name = "Kind_" + k
	var box := Kit.col(0)
	_none = Kit.label("You own every one of these already. Show-off.", 28.0, Kit.DIM, true)
	_none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_none)
	_scroll = Kit.scroll(box, "special", 34.0)
	var across := Kit.r(room.x - 26.0) - _scroll.get_v_scroll_bar().get_combined_minimum_size().x - 2.0
	var least := Kit.r(CARD.x) * lerpf(1.0, Kit.text, 0.5)
	var gaps := Vector2(roundf(Kit.r(GAP.x)), roundf(Kit.r(GAP.y)))
	_grid = Kit.grid(maxi(2, int((across + gaps.x) / (least + gaps.x))), GAP)
	_card_size = Vector2(floorf((across + gaps.x) / _grid.columns - gaps.x), roundf(Kit.r(CARD.y) * (1.0 + (Kit.text - 1.0) * 0.35)))
	box.add_child(_grid)
	add_child(Kit.tall(_scroll))
	custom_minimum_size = Vector2(Kit.r(room.x), Kit.r(room.y) - foot.custom_minimum_size.y)
	if listed(team, kind).is_empty():   # (you have all of those: start where there is something to pick)
		_somewhere()
	fill()


func _choice(row: Control, words: String, act: Callable) -> Button:
	var b := Kit.btn(words, func():
		act.call()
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
	_left = listed(team, kind)
	_scroll.scroll_vertical = 0
	_none.visible = _left.is_empty()
	for t in _teams:
		_lit(_teams[t], t == team)
	for k: String in KINDS:   # (how many cards are behind each)
		_kinds[k].text = "%s  (%d)" % [MANY[team][k], listed(team, k).size()]
		_lit(_kinds[k], k == kind)
	_some()


func _lit(b: Kit.Btn, on: bool) -> void:
	Kit.dress(b, "on" if on else "mix", 11.0, Vector2(18, 9))
	b.choose(on)


func _process(_delta: float) -> void:
	if not _left.is_empty():
		_some()


func _some() -> void:
	var from := Time.get_ticks_usec()
	while not _left.is_empty() and Time.get_ticks_usec() - from < SLICE:
		var e: Array = _left.pop_front()
		_grid.add_child(_card(e[2], e[0]))
		if e[2]["kind"] == "trail":   # (a real throw or flame: its first picture is the slow part, so one a frame)
			return


func _card(it: Dictionary, tier: int) -> Button:
	var b := Kit.Btn.new()
	b.toggle_mode = true
	b.custom_minimum_size = _card_size
	WardrobeTiers.dress(b, tier)
	WardrobeTiers.shade(b)
	b.place_halo(Vector2(_card_size.x * 0.5 / Kit.u, 0), Vector2(110, 40))
	b.set_meta("id", it["id"])
	b.tooltip_text = "%s\n%s\n%s" % [it["label"], what_it_is(it), LootTable.TIER_NAMES[tier]]
	b.pressed.connect(func(): _choose(it))
	var v := Kit.col(0)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, roundi(Kit.r(9)))
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var pic := VoucherPanel.picture_rect(it, b)
	v.add_child(pic)
	CardFrame.behind(b, pic)
	v.add_child(WardrobeTiers.card_name(str(it["label"]), _card_size.x))
	var rare := Kit.label(LootTable.TIER_NAMES[tier], 22.0, LootTable.TIER_COLORS[tier])
	rare.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rare)
	return b


# "Angel head", "Demon horns"...
static func what_it_is(it: Dictionary) -> String:
	return "%s %s" % [str(it["role"]).capitalize(), ONE[it["role"]][it["kind"]]]


# The button for the piece picked out ({}: none yet). A new one each time none is picked, so that its glow goes with the old one.
func _choose(it: Dictionary) -> void:
	_chosen = str(it.get("id", ""))
	for c in _grid.get_children():
		c.set_pressed_no_signal(c.get_meta("id") == _chosen)
		c.choose(c.button_pressed)
	if it.is_empty() or _keep == null:
		if _keep != null:
			foot.remove_child(_keep)
			_keep.queue_free()
		_keep = Kit.btn("Click a piece you like", func(): _keep_it.call(_chosen))
		_keep.name = "Keep"
		_keep.disabled = true
		_keep.focus_mode = Control.FOCUS_NONE   # (never by Enter or Space: it can't be taken back)
		_keep.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_keep.custom_minimum_size = Vector2(Kit.r(560), Kit.r(70))
		foot.add_child(_keep)
	_but.text = ""
	if it.is_empty():
		return
	var body := Unlocks.waits_for_body(it)
	if body != "":
		_but.text = "Not wearable yet: it only fits %s, and you don't own a whole outfit for that one." % Characters.body_label(body)
	_keep.disabled = false
	_keep.text = "Keep %s  (%s)" % [it["label"], what_it_is(it).to_lower()]
	_keep.tooltip_text = "This spends the voucher"
	if not _keep.has_meta("glow"):
		_keep.set_meta("glow", true)
		Kit.dress(_keep, "go", 14.0, Vector2(26, 9), 30.0)
		Kit.glow(_keep)
