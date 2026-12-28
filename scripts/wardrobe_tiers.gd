# Rarity on the Wardrobe's cards (Ted, Dec 17): "add color-coding of some fashion to show which tier the item is in...
# I know we have a lot of confusing color-coding going on already... can you think of a way... that we could simplify
# things", and "sort by color first, highest tier on top, lowest on bottom, and then alphabetically within each color.
# For any that are full-set swaps and uniques, can we assign a tier, based upon the average slot tier of the outfit".
#
# So the frame is the one colour a card carries, and it is the tier's (LootTable.TIER_COLORS, as on the voucher cards).
# The body tints are gone: a FULL OUTFIT SWAP card says which body in words, under its cyan tag. The card you wear keeps
# its tier frame, thicker, with a white glow (the old gold frame would read as Legendary). Drawn here at run time, never
# baked into the pictures, so moving an item on Ted's tier board never needs a re-bake. Items are found by id
# (Unlocks.item_for), so new and renamed items need no list here.
extends RefCounted

const Characters = preload("res://scripts/characters.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const LootTable = preload("res://scripts/loot_table.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")

const NONE := -1   # free things (no halo, the classic body, the owner-only set...): a plain frame, sorted last
const SWAP_SLOTS := ["head", "upper", "lower"]
const BODY_BADGES := {"man": "Men's body", "woman": "Women's body", "skeleton": "Skeleton body",
		"angel_starter": "Starter body", "demon_starter": "Starter body", "classic": "Classic body"}
const PLAIN_BG := Color(0.16, 0.16, 0.19)

static var _styles := {}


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


# A card's frame in its tier's colour. Worn (pressed): the same colour, thicker, with a white glow.
static func dress(b: BaseButton, tier: int) -> void:
	if not _styles.has(tier):
		var rim := color(tier)
		var group := {}
		for k: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var s := StyleBoxFlat.new()
			var on: bool = k.contains("pressed")
			s.bg_color = PLAIN_BG.lightened(0.12 if on else (0.06 if k == "hover" else 0.0))
			s.border_color = Color(rim, 1.0) if tier != NONE else Color(1, 1, 1, 0.85 if on else (0.3 if k == "hover" else 0.12))
			if tier != NONE and k == "normal":
				s.border_color = rim.darkened(0.12)
			s.set_border_width_all(4 if on else 2)
			s.set_corner_radius_all(6)
			if on:
				s.shadow_color = Color(1, 1, 1, 0.55)
				s.shadow_size = 7
			group[k] = s
		_styles[tier] = group
	for k in _styles[tier]:
		b.add_theme_stylebox_override(k, _styles[tier][k])


# How many of an item you have (Dec 21, for trading later; Dec 26: "how many of each thing I own"): "x2" on a dark
# chip in the picture's bottom-right corner, clear of the name; faint for a single one, gold-rimmed when there are spares.
static func count_tag(n: int, card_size: Vector2) -> Control:
	var tag := PanelContainer.new()
	var many := n >= 2
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.04, 0.06, 0.88 if many else 0.6)
	sb.border_color = Color(1.0, 0.82, 0.38, 0.95) if many else Color(1, 1, 1, 0.22)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	tag.add_theme_stylebox_override("panel", sb)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = "x%d" % n if n < 100 else "x99+"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 13 if many else 12)
	l.add_theme_color_override("font_color", Color(1.0, 0.9, 0.62) if many else Color(1, 1, 1, 0.6))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(l)
	var w := 22.0 + 7.0 * l.text.length()
	tag.custom_minimum_size = Vector2(w, 20)
	tag.size = tag.custom_minimum_size
	tag.position = Vector2(card_size.x - w - 8.0, card_size.y - (58.0 if card_size.y > 180.0 else 28.0))   # (above a name, when the card has one)
	return tag


# A small key to the frame colours: five coloured words in a row.
static func key_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lead := Label.new()
	lead.text = "Frame = rarity:"
	lead.add_theme_font_size_override("font_size", 12)
	lead.modulate = Color(1, 1, 1, 0.6)
	row.add_child(lead)
	for t in range(LootTable.TIER_NAMES.size() - 1, -1, -1):
		var l := Label.new()
		l.text = LootTable.TIER_NAMES[t]
		l.add_theme_font_size_override("font_size", 12)
		l.add_theme_color_override("font_color", color(t))
		row.add_child(l)
	return row
