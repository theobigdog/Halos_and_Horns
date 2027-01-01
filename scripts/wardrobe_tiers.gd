# Rarity on the Wardrobe's cards (Ted, Dec 17): "add color-coding of some fashion to show which tier the item is in...
# I know we have a lot of confusing color-coding going on already... can you think of a way... that we could simplify
# things", and "sort by color first, highest tier on top, lowest on bottom, and then alphabetically within each color.
# For any that are full-set swaps and uniques, can we assign a tier, based upon the average slot tier of the outfit".
#
# So the frame is the one colour a card carries, and it is the tier's (LootTable.TIER_COLORS, as on the voucher cards).
# The body tints are gone: a FULL OUTFIT SWAP card says which body in words, under its cyan tag. The card you wear keeps
# its tier frame, gets horns (Kit.Btn.choose) and an ember glow behind it, as whatever is chosen in a menu does. Drawn here at run time, never
# baked into the pictures, so moving an item on Ted's tier board never needs a re-bake. Items are found by id
# (Unlocks.item_for), so new and renamed items need no list here.
extends RefCounted

const Characters = preload("res://scripts/characters.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const LootTable = preload("res://scripts/loot_table.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")
const Kit = preload("res://scripts/menu_kit.gd")

const NONE := -1   # free things (no halo, the classic body, the owner-only set...): a plain frame, sorted last
const SWAP_SLOTS := ["head", "upper", "lower"]
const BODY_BADGES := {"man": "Men's body", "woman": "Women's body", "skeleton": "Skeleton body",
		"angel_starter": "Starter body", "demon_starter": "Starter body", "classic": "Classic body"}
const PLAIN_BG := Color("2c2746")
const ON_BG := Color("6b2b1c")

static var _styles := {}   # [tier, the menus' size] -> the frame's looks
static var _shades := {}   # the menus' size -> what is darker toward a card's foot


# An item's tier, or NONE for "" (not an item).
static func item_tier(id: String) -> int:
	return LootTable.tier_of(id) if id != "" else NONE


# A Wardrobe option's tier. A FULL OUTFIT SWAP card (a piece for another body: it puts on that body's head, upper and
# lower) is rated by the outfit it puts on; anything else by its own item.
static func option_tier(role: String, slot: String, value, fits := true) -> int:
	if slot in SWAP_SLOTS and not fits:
		return outfit_tier(role, Pieces.swap_outfit(role, slot, str(value)), SWAP_SLOTS)
	return item_tier(Unlocks.item_for(role, slot, value))


# The rounded average tier of an outfit's items in `slots` (a body of its own counts once: its three slots are one
# item). NONE if none of them is an item.
static func outfit_tier(role: String, outfit: Dictionary, slots: Array) -> int:
	var seen := {}
	var sum := 0.0
	for s in slots:
		if not outfit.has(s):
			continue
		var id := Unlocks.item_for(role, s, outfit[s])
		if id == "" or seen.has(id):
			continue
		seen[id] = true
		sum += item_tier(id)
	return NONE if seen.is_empty() else int(floor(sum / seen.size() + 0.5))


# A matching set's tier (Saved looks tab): its pieces, its own crown and, if it has one, its own blessing or flame.
static func set_tier(role: String, outfit: Dictionary) -> int:
	var slots := SWAP_SLOTS + ["crown"]
	if Characters.own_trail(str(outfit.get("head", "")), role) != "":
		slots.append("trail")
	return outfit_tier(role, outfit, slots)


# Entries [tier, name, ...] highest tier first, then by name (case and numbers read naturally); NONE last. Two of the same
# tier and name (the plain heads) stay as they came, whatever else is in the list.
static func sort(entries: Array) -> Array:
	var order := range(entries.size())
	order.sort_custom(func(i, j):
		var a: Array = entries[i]
		var b: Array = entries[j]
		if a[0] != b[0]:
			return a[0] > b[0]
		var by_name := str(a[1]).naturalnocasecmp_to(str(b[1]))
		return by_name < 0 if by_name != 0 else i < j)
	return order.map(func(i): return entries[i])


static func color(tier: int) -> Color:
	return LootTable.TIER_COLORS[tier] if tier >= 0 and tier < LootTable.TIER_COLORS.size() else Color(1, 1, 1, 0.16)


static func tier_name(tier: int) -> String:
	return LootTable.TIER_NAMES[tier] if tier >= 0 and tier < LootTable.TIER_NAMES.size() else ""


# The words on a FULL OUTFIT SWAP card for the body it puts you in.
static func body_badge(kind: String) -> String:
	return BODY_BADGES.get(kind, "Own body")


# A card's frame in its tier's colour. Worn (pressed): the same colour, thicker, glowing underneath.
static func dress(b: BaseButton, tier: int) -> void:
	var what := [tier, Kit.u]
	if not _styles.has(what):
		if _styles.size() > 60:   # (a window pulled to another size makes new ones)
			_styles.clear()
		var rim := color(tier)
		var group := {"focus": StyleBoxEmpty.new()}
		for k: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var s := StyleBoxFlat.new()
			var on: bool = k.contains("pressed")
			s.bg_color = ON_BG if on else PLAIN_BG
			if k.begins_with("hover"):
				s.bg_color = s.bg_color.lightened(0.1)
			s.border_color = Color(rim, 1.0) if tier != NONE else Color(1, 1, 1, 0.7 if on else (0.35 if k == "hover" else 0.16))
			if tier != NONE and k in ["normal", "disabled"]:
				s.border_color = rim.darkened(0.12)
			s.set_border_width_all(maxi(roundi(Kit.r(5.0 if on else 3.5)), 2))
			s.set_corner_radius_all(roundi(Kit.r(14)))
			if on:
				s.shadow_color = Color(1.0, 0.45, 0.15, 0.45)
				s.shadow_size = roundi(Kit.r(10))
			group[k] = s
		_styles[what] = group
	for k in _styles[what]:
		b.add_theme_stylebox_override(k, _styles[what][k])


# Darker toward its foot, where the name is. (Before anything else is put on the card.)
static func shade(b: Control) -> void:
	if Kit.plain:
		return
	if not _shades.has(Kit.u):
		_shades.clear()
		var s := StyleBoxTexture.new()
		s.texture = DPITexture.create_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='100' height='100'><defs><linearGradient id='a' x2='0' y2='1'>"
				+ "<stop offset='0.15' stop-opacity='0'/><stop offset='1' stop-opacity='0.5'/></linearGradient></defs><rect width='100' height='100' rx='10' fill='url(#a)'/></svg>", Kit.u)
		s.set_texture_margin_all(ceilf(Kit.r(11)))
		_shades[Kit.u] = s
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _shades[Kit.u])
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, ceili(Kit.r(4)))


# The name at a card's foot, two lines of it at most.
static func card_name(words: String, wide: float, size := 24.0) -> Label:
	var l := Kit.label(words, size, Kit.CREAM, true, true)   # (long names went off both ends: "keleton Warrior (no cap")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.max_lines_visible = 2
	l.add_theme_constant_override("line_spacing", 0)
	l.custom_minimum_size.x = wide - Kit.r(20)
	# a name of one's own may be longer than two lines hold: smaller letters then, and not its last word gone (Dec 29);
	# the same for one word wider than the card, which was broken anywhere ("Constellatio", "n": Dec 30)
	var font := l.get_theme_font("font")
	var s := l.get_theme_font_size("font_size")
	var least := ceili(s * 0.7)
	var room := wide - Kit.r(20)
	var parts := Array(words.replace("-", "- ").split(" "))
	while s > least and (font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, room, s, -1,
			TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y > font.get_height(s) * 2.5
			or parts.any(func(w): return font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > room)):
		s -= 1
		l.add_theme_font_size_override("font_size", s)
	return l


# "Legendary" in its color, on a light strip with round ends.
static func pill(tier: int) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1, 1, 1, 0.1)
	s.set_corner_radius_all(roundi(Kit.r(20)))
	s.content_margin_left = Kit.r(15)
	s.content_margin_right = Kit.r(15)
	s.content_margin_top = Kit.r(3)
	s.content_margin_bottom = Kit.r(4)
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(Kit.label("", 24.0, Kit.CREAM, false, true))
	write_pill(p, tier)
	return p


static func write_pill(p: PanelContainer, tier: int) -> void:
	var l: Label = p.get_child(0)
	l.text = tier_name(tier)
	l.add_theme_color_override("font_color", color(tier).lightened(0.1))


# How many of an item you have (Dec 21, for trading later; Dec 26: "how many of each thing I own"): "x2" on a dark
# chip in the card's top right corner, `top` from its edge; in gold when there are spares.
static func count_tag(n: int, top := -1.0) -> Control:
	var tag := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Kit.INK, 0.9)
	sb.set_corner_radius_all(roundi(Kit.r(9)))
	sb.content_margin_left = Kit.r(9)
	sb.content_margin_right = Kit.r(9)
	sb.content_margin_top = Kit.r(1)
	sb.content_margin_bottom = Kit.r(2)
	tag.add_theme_stylebox_override("panel", sb)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(Kit.label("x%d" % n if n < 100 else "x99+", 23.0, Kit.GOLD if n >= 2 else Kit.CREAM, false, true))
	# (held by its right end: how wide its words are isn't known before it is on the screen)
	tag.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tag.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tag.offset_right = -Kit.r(9)
	tag.offset_left = tag.offset_right
	tag.offset_top = top if top >= 0.0 else Kit.r(9)
	tag.offset_bottom = tag.offset_top
	return tag


# How wide a line of words is, for one that isn't on the screen yet (a Label then says how wide it is in Godot's own letters).
static func wide_of(l: Label) -> float:
	return l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
