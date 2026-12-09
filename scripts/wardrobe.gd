# The wardrobe (Ted, Nov 20; reworked Dec 2): dress your angel and your demon a slot at a time and see it in a big
# preview you can turn. Ted, Dec 2: "can we make the preview much larger for both teams? Also, rather than drop-downs
# for the slots, I would prefer a tab for each slot, for each team, that, when selected would display all the
# options, with thumbnails", and saved looks as "a small, but still very identifiable, frozen image of the total
# outfit" picked for each team on its own. So: a tab per slot, each option a picture of you wearing it
# (outfit_thumbs.gd draws them); a Saved looks tab of pictures, no names to remember (they keep one inside).
# Ted, Dec 7: picking one piece on the Upper body tab put on a whole other character ("I want to be able to
# customize"). Now a piece changes only that piece. Pieces mix on one body (Characters.body_kind): the head says which.
# Ted, Dec 8: "I haven't understood how the skin-slot selection process worked... if you click that one, the entire
# outfit changes", "different colored backgrounds for dudes and chicks", "FULL OUTFIT SWAP... in bold, glowing cyan", and
# the Upper and Lower body tabs shouldn't grey anything out. So on the Head, Upper and Lower body tabs: the pieces for
# your body first, then the others, every card tinted by the body it is for (a legend over them), and each one for
# another body tagged FULL OUTFIT SWAP: picking it puts on that outfit (Characters.with_body). The Skin tab: the team's
# plain colours, then each listed outfit's own colour by its name ("natural", the head's own, lights that head's card).
extends PanelContainer

const Characters = preload("res://scripts/characters.gd")
const OutfitThumbs = preload("res://scripts/outfit_thumbs.gd")
const BlessingPreview = preload("res://scripts/blessing_preview.gd")
const SLOTS := [["crown", "Halo / Horns"], ["head", "Head"], ["upper", "Upper body"],
		["lower", "Lower body"], ["skin", "Skin"], ["trail", "Blessing / Flame"]]
const MAX_LOOKS := 60
# A card's background by the body its piece is for (subtle, so the picture still reads): [kind, tint, legend name].
# Any other tall kind is a character's own body ("own"); the classic body keeps the plain card.
const BODY_TINTS := [["man", Color(0.12, 0.19, 0.34), "Men's body"], ["woman", Color(0.32, 0.13, 0.25), "Women's body"],
		["skeleton", Color(0.19, 0.25, 0.12), "Skeletons"], ["own", Color(0.33, 0.2, 0.07), "A character's own body"],
		["starter", Color(0.07, 0.27, 0.26), "Starter body"]]   # (each team's starter sets: Ted, Dec 8)
const SWAP_TEXT := "FULL OUTFIT SWAP"
const SWAP_CYAN := Color(0.3, 1.0, 1.0)

var main
var team := "angel"
var outfits := {}                # being edited: {"angel": {...}, "demon": {...}}
var presets := []                # [{"name", "team", "outfit"}], saved in settings
var on_done: Callable
var thumbs                       # an OutfitThumbs (main's, or our own)

var _team_buttons := {}
var _tabs: TabContainer
var _grids := {}                 # slot (or "looks") -> GridContainer
var _cards := {}                 # thumbnail key -> [TextureRect...] waiting for it
var _preview: Preview
var _hints := {}                 # body slot -> the line over its tab saying which pieces fit
var _note: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var solid := StyleBoxFlat.new()
	solid.bg_color = Color(0.12, 0.12, 0.15, 0.97)
	solid.set_corner_radius_all(6)
	add_theme_stylebox_override("panel", solid)
	if thumbs == null:
		thumbs = OutfitThumbs.new()
		add_child(thumbs)
	thumbs.made.connect(_on_thumb)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	margin.add_child(cols)
	# Left: the preview, big
	var left := VBoxContainer.new()
	cols.add_child(left)
	var top := HBoxContainer.new()
	left.add_child(top)
	var title := Label.new()
	title.text = "Wardrobe"
	title.add_theme_font_size_override("font_size", 28)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	for t in [["angel", "Angel"], ["demon", "Demon"]]:
		var b := Button.new()
		b.text = t[1]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(110, 38)
		var tt: String = t[0]
		b.pressed.connect(func(): _set_team(tt))
		top.add_child(b)
		_team_buttons[t[0]] = b
	_preview = Preview.new()
	_preview.custom_minimum_size = Vector2(440, 600)
	left.add_child(_preview)
	var hint := Label.new()
	hint.text = "Drag to turn  ·  wheel to zoom"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color(1, 1, 1, 0.6)
	left.add_child(hint)
	# Right: a tab for every slot, and the saved looks
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.custom_minimum_size.x = 640
	cols.add_child(right)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.tab_changed.connect(func(_i): _fill_tab())
	right.add_child(_tabs)
	for s in SLOTS + [["looks", "Saved looks"]]:
		var sc := ScrollContainer.new()
		sc.name = s[1]
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_tabs.add_child(sc)
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(box)
		if s[0] in Characters.BODY_SLOTS or s[0] == "skin":
			var bh := Label.new()
			bh.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bh.custom_minimum_size.x = 600
			bh.modulate = Color(1, 1, 1, 0.75)
			box.add_child(bh)
			_hints[s[0]] = bh
		if s[0] in Characters.BODY_SLOTS:
			box.add_child(_legend())
		if s[0] == "looks":
			var row := HBoxContainer.new()
			box.add_child(row)
			var save := Button.new()
			save.text = "Save this look"
			save.tooltip_text = "Keep what you're wearing as a look of its own (you'll find it here, and at the shrine)"
			save.pressed.connect(_save_preset)
			row.add_child(save)
			var help := Label.new()
			help.text = "  Click a look to wear it. Right-click one of yours to delete it."
			help.modulate = Color(1, 1, 1, 0.6)
			row.add_child(help)
		var grid := GridContainer.new()
		grid.columns = 4 if s[0] != "skin" and s[0] != "trail" else 5
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		box.add_child(grid)
		_grids[s[0]] = grid
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	right.add_child(_note)
	var done := Button.new()
	done.text = "Done"
	done.custom_minimum_size = Vector2(0, 42)
	done.pressed.connect(func():
		visible = false
		thumbs.drop_queue()
		if on_done.is_valid():
			on_done.call())
	right.add_child(done)


func open(current: Dictionary, saved: Array) -> void:
	outfits = current.duplicate(true)
	presets = saved.duplicate(true)
	visible = true
	_note.text = ""
	_fit()
	_set_team(team)
	_center.call_deferred()


# As big as the window allows (Ted: "much larger").
func _fit() -> void:
	var vs := get_viewport_rect().size
	_preview.custom_minimum_size = Vector2(clampf(vs.x * 0.3, 320.0, 620.0), clampf(vs.y * 0.72, 380.0, 900.0))


func _center() -> void:
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)


func _set_team(t: String) -> void:
	team = t
	for k in _team_buttons:
		_team_buttons[k].set_pressed_no_signal(k == t)
	_tabs.set_tab_title(0, "Halo" if t == "angel" else "Horns")
	_tabs.set_tab_title(5, "Blessing" if t == "angel" else "Flame")
	_sync()


func _sync() -> void:
	_preview.show_outfit(team, outfits[team])
	_fill_tab()


# The open tab's cards: a picture of you in each option (its own frame), the one you wear lit up.
func _fill_tab() -> void:
	if _tabs == null:
		return
	thumbs.drop_queue()
	_cards.clear()
	var idx := _tabs.current_tab
	var slot: String = (SLOTS + [["looks", ""]])[idx][0]
	if not _grids.has(slot) or outfits.is_empty():
		return   # (still being built: adding the tabs switches them)
	var grid: GridContainer = _grids[slot]
	for c in grid.get_children():   # (the card you clicked is still busy sending its click: freeing it there and then
		grid.remove_child(c)          #  crashed the game now and then, Dec 2; so out of the grid now, gone at the frame's end)
		c.queue_free()
	if slot == "looks":
		_fill_looks(grid)
		return
	var cur: Dictionary = outfits[team]
	var body := slot in Characters.BODY_SLOTS
	var kind := Characters.body_kind(str(cur["head"]))
	var own_body := Characters.body_label(kind)
	if slot == "skin":
		_fill_skins(grid, cur)
		return
	if body:
		var what := "Heads" if slot == "head" else ("Upper bodies" if slot == "upper" else "Lower bodies")
		var rest := "upper and lower body" if slot == "head" else ("head and lower body" if slot == "upper" else "head and upper body")
		_hints[slot].text = "%s for %s (yours) first: these change only that piece. The rest are for other bodies: picking one is a FULL OUTFIT SWAP (its outfit's own %s come too)." % [what, own_body, rest]
	var later := []   # (on another body: after the rest, from a new row, grouped by body)
	for o in Characters.options(slot, team):
		var fits := not body or Characters.body_kind(str(o[0])) == kind
		if fits:
			_option_card(grid, slot, o, cur, true)
		else:
			later.append(o)
	if later.is_empty():
		return
	_new_row(grid)
	var groups := [[], [], [], []]   # men's, women's, skeletons', the rest (characters' own bodies, classic)
	for o in later:
		var k := Characters.body_kind(str(o[0]))
		groups[["man", "woman", "skeleton"].find(k) if k in ["man", "woman", "skeleton"] else 3].append(o)
	for g in groups:
		for o in g:
			_option_card(grid, slot, o, cur, false)


# The rest of the grid's row left empty (what follows starts a new row).
func _new_row(grid: GridContainer) -> void:
	var gap := grid.get_child_count() % grid.columns
	if gap != 0:
		for i in grid.columns - gap:
			grid.add_child(Control.new())


# The Skin tab (Ted, Dec 8): the team's plain colours, then from a new row each listed outfit's own colour by its name,
# then the owner-only set's. No "As drawn" card: "natural" (the head's own colour, what old settings and other players
# still send) lights the card of the head you wear's own colour, or none if it hasn't one.
func _fill_skins(grid: GridContainer, cur: Dictionary) -> void:
	var own_hex := Characters.skin_hex_of(Characters.skin_card(Characters.OWN_SKIN + str(cur["head"]))).to_lower()
	_hints["skin"].text = "The team's plain colours first, then the skin colours of particular outfits (by the outfit's name). Any of them goes on any body."
	var plain: Array = Characters.SKINS.map(func(s): return s[0])
	var outfit_ids: Array = Characters.outfit_skins(team).map(func(s): return s[0])
	var started := false
	for o in Characters.options("skin", team):
		var id := str(o[0])
		if id == "natural":
			continue
		if not started and id in outfit_ids:
			_new_row(grid)
			started = true
		var hex := Characters.skin_hex_of(id)
		if id == Characters.SaraSet.SKIN:
			hex = Characters.SaraSet.skin_hex(team)
		var on: bool = cur.get("skin") == id or (cur.get("skin") == "natural" and id in outfit_ids and own_hex != "" and hex.to_lower() == own_hex)
		_option_card(grid, "skin", o, cur, true, on)
		var card: Button = grid.get_child(grid.get_child_count() - 1)
		if hex != "":   # (a dot of the colour itself: a head that ignores skin, Krampus's, still shows which it is)
			var dot := TextureRect.new()
			dot.texture = OutfitThumbs.swatch(Color(hex))
			dot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			dot.size = Vector2(26, 26)
			dot.position = Vector2(6, 6)
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(dot)
		card.tooltip_text = "%s\n%s" % [o[1], "A plain colour" if id in plain else ("An outfit's own skin colour (%s)" % o[1] if id in outfit_ids else "")]


# One option's card: a picture of you wearing it. `fits` false: made for another body (marked FULL OUTFIT SWAP:
# picking it puts on that outfit). On the Head, Upper and Lower body tabs the card is tinted by the body it is for.
func _option_card(grid: GridContainer, slot: String, o: Array, cur: Dictionary, fits: bool, lit = null) -> void:
	var wear := Characters.with_body(cur, slot, str(o[0]), team) if slot in Characters.BODY_SLOTS else cur.duplicate()
	if not slot in Characters.BODY_SLOTS:
		wear[slot] = o[0]
	var tex: Texture2D
	var live: SubViewport = null
	var frame := "head" if slot in ["crown", "head"] else "body"
	if slot == "trail" and team == "angel":
		live = BlessingPreview.new(o[0])   # (the real throw, flying across its card)
		tex = live.get_texture()
	elif slot == "trail":   # (the real flame too: blessing_preview.gd's demon form)
		live = BlessingPreview.new(o[0], "demon", Characters.trail_color(team, wear))
		tex = live.get_texture()
	else:
		tex = _thumb(wear, frame)
	var value = o[0]
	var on: bool = cur.get(slot) == o[0] or (slot in ["upper", "lower"] and Characters.body_piece(str(cur.get(slot))) == Characters.body_piece(str(o[0])))
	if lit != null:
		on = lit
	var card := _card(grid, tex, o[1], on, func(): _pick(slot, value), OutfitThumbs.key(team, wear, frame))
	if live:
		card.add_child(live)
	if not slot in Characters.BODY_SLOTS:
		return
	var k := Characters.body_kind(str(o[0]))
	OutfitThumbs.dress_card(card, _tint(k))
	var other := Characters.body_label(k)
	var piece := "head" if slot == "head" else ("upper body" if slot == "upper" else "lower body")
	if fits:
		card.tooltip_text = "%s\nFor %s, like yours: picking it changes only your %s." % [o[1], other, piece]
		return
	var comes := []
	for s in Characters.BODY_SLOTS:
		if s != slot and wear[s] != cur[s]:
			comes.append("head" if s == "head" else ("upper body" if s == "upper" else "lower body"))
	card.tooltip_text = "%s\nFULL OUTFIT SWAP: this %s is for %s, not yours, so picking it changes your whole outfit (its own %s come with it)." % [
			o[1], piece, other, " and ".join(comes) if not comes.is_empty() else "pieces"]
	card.add_child(_swap_tag())


# The card tint for a body kind (none for the classic body).
func _tint(kind: String) -> Color:
	if kind == "classic":
		return Color(0, 0, 0, 0)
	if kind.ends_with("_starter"):
		kind = "starter"
	for t in BODY_TINTS:
		if t[0] == kind:
			return t[1]
	return BODY_TINTS[3][1]


# The FULL OUTFIT SWAP tag (Ted: "in bold, glowing cyan - that works well for me in minecraft on signs"): bold cyan
# letters with a dark edge and a soft cyan glow, on a dark strip, so it reads over any picture.
static var _swap_font: FontVariation
static var _swap_settings: LabelSettings


func _swap_tag() -> Control:
	if _swap_settings == null:
		_swap_font = FontVariation.new()
		_swap_font.base_font = ThemeDB.fallback_font
		_swap_font.variation_embolden = 1.1
		_swap_settings = LabelSettings.new()
		_swap_settings.font = _swap_font
		_swap_settings.font_size = 12
		_swap_settings.font_color = SWAP_CYAN
		_swap_settings.outline_size = 3
		_swap_settings.outline_color = Color(0.0, 0.18, 0.22, 0.95)
		_swap_settings.shadow_size = 9
		_swap_settings.shadow_color = Color(0.2, 0.95, 1.0, 0.45)
		_swap_settings.shadow_offset = Vector2.ZERO
	var strip := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.0, 0.07, 0.09, 0.78)
	sb.border_color = Color(SWAP_CYAN, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.shadow_color = Color(SWAP_CYAN, 0.35)
	sb.shadow_size = 4
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	strip.add_theme_stylebox_override("panel", sb)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.position = Vector2(6, 6)
	strip.custom_minimum_size.x = 134
	var l := Label.new()
	l.text = SWAP_TEXT
	l.label_settings = _swap_settings
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(l)
	return strip


# The legend over the Head, Upper and Lower body tabs: what each card colour means, and the tag.
func _legend() -> Control:
	var row := HFlowContainer.new()   # (wraps on a narrow window rather than widening the Wardrobe)
	row.add_theme_constant_override("h_separation", 6)
	row.custom_minimum_size.x = 600
	for t in BODY_TINTS:
		var sw := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = t[1]
		sb.border_color = Color(t[1].lightened(0.45), 0.9)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(3)
		sw.add_theme_stylebox_override("panel", sb)
		sw.custom_minimum_size = Vector2(16, 16)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(sw)
		var l := Label.new()
		l.text = t[2] + "   "
		l.add_theme_font_size_override("font_size", 13)
		row.add_child(l)
	var tag := _swap_tag()
	tag.custom_minimum_size.x = 0
	row.add_child(tag)
	var l2 := Label.new()
	l2.text = " = changes your whole outfit"
	l2.add_theme_font_size_override("font_size", 13)
	row.add_child(l2)
	return row


func _fill_looks(grid: GridContainer) -> void:
	var mine := 0
	for p in presets:
		if p.get("team") != team:
			continue
		mine += 1
		var o: Dictionary = Characters.own_outfit(p["outfit"], team)
		var pname: String = p["name"]
		var card := _card(grid, _thumb(o, "body"), "", o == outfits[team], func(): _wear(o), OutfitThumbs.key(team, o, "body"))
		card.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
				_delete_preset(pname))
	if mine == 0:
		var none := Label.new()
		none.text = "(none of your own yet)"
		none.modulate = Color(1, 1, 1, 0.5)
		grid.add_child(none)
		for i in grid.columns - 1:
			grid.add_child(Control.new())
	# the matching sets, after a gap
	var gap := grid.get_child_count() % grid.columns
	if gap != 0:
		for i in grid.columns - gap:
			grid.add_child(Control.new())
	for m in Characters.matching_sets(team):
		var o: Dictionary = Characters.clean_outfit(m[1], team)
		o["trail"] = outfits[team].get("trail", o["trail"])   # (a matching set dresses you; your colour stays)
		_card(grid, _thumb(o, "body"), "Matching: " + m[0], o == outfits[team], func(): _wear(o), OutfitThumbs.key(team, o, "body"))


func _thumb(o: Dictionary, frame: String) -> Texture2D:
	return thumbs.texture(team, o, frame)


func _card(grid: GridContainer, tex: Texture2D, label: String, on: bool, act: Callable, key: String) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = on
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(146, 204 if label != "" else 172)
	OutfitThumbs.dress_card(b)
	b.tooltip_text = label
	b.pressed.connect(act)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	b.add_child(v)
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tr)
	if label != "":
		var l := Label.new()
		l.text = label
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # (long names went off both ends: "keleton Warrior (no cap")
		l.max_lines_visible = 2
		l.custom_minimum_size.x = 140
		l.add_theme_font_size_override("font_size", 13)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	if not _cards.has(key):
		_cards[key] = []
	_cards[key].append(tr)
	grid.add_child(b)
	return b


func _on_thumb(key: String, tex: Texture2D) -> void:
	for tr in _cards.get(key, []):
		if is_instance_valid(tr):
			tr.texture = tex


func _pick(slot: String, value) -> void:
	# (only that piece changes; a piece for another body is a full outfit swap: its outfit's other pieces come with it)
	var was: Dictionary = outfits[team]
	outfits[team] = Characters.with_body(was, slot, str(value), team)
	var moved := Characters.BODY_SLOTS.filter(func(s): return s != slot and outfits[team][s] != was[s])
	var piece := "head" if slot == "head" else ("upper body" if slot == "upper" else "lower body")
	_note.text = "" if moved.is_empty() else "Full outfit swap: that %s is for %s, so its own %s came with it (pieces only mix on one body)." % [
			piece, Characters.body_label(Characters.body_kind(str(value))), " and ".join(moved.map(func(s): return "upper body" if s == "upper" else ("lower body" if s == "lower" else s)))]
	_sync()
	_apply()


func _wear(o: Dictionary) -> void:
	outfits[team] = o.duplicate()
	_sync()
	_apply()


func _apply() -> void:
	if main:
		main.set_outfits(outfits)
		main.wardrobe_presets = presets
		main._save_settings()


# A look has a name inside (the settings keep one), never shown: "Look 7".
func _save_preset() -> void:
	for p in presets:
		if p["team"] == team and Characters.clean_outfit(p["outfit"], team) == outfits[team]:
			_note.text = "You've already got this look saved."
			return
	if presets.size() >= MAX_LOOKS:
		_note.text = "That's a lot of looks! Right-click one to delete it first."
		return
	var n := 1
	var names := presets.map(func(p): return p["name"])
	while ("Look %d" % n) in names:
		n += 1
	presets.append({"name": "Look %d" % n, "team": team, "outfit": outfits[team].duplicate()})
	_note.text = "Saved. It's in Saved looks, and at the shrine."
	_apply()
	_fill_tab()


func _delete_preset(n: String) -> void:
	presets = presets.filter(func(p): return not (p["team"] == team and p["name"] == n))
	_note.text = "Deleted that look."
	_apply()
	_fill_tab()


# The big preview (the Wardrobe's, and the shrine's: Sara, Dec 7, asked for "the same larger image" there): a character
# in a world of its own. It turns only when you drag it (Ted, Nov 24: "I'd like to control where I'm looking"):
# left/right turns the character, up/down looks from higher or lower, the wheel zooms.
class Preview extends SubViewportContainer:
	const Chars = preload("res://scripts/characters.gd")
	var model: Node3D
	var _view: SubViewport
	var _stage: Node3D
	var _cam: Camera3D
	var _shown := ""
	var _yaw := 0.0
	var _pitch := 0.15
	var _dist := 4.1
	var _dragging := false

	func _init() -> void:
		stretch = true
		mouse_default_cursor_shape = Control.CURSOR_DRAG
		tooltip_text = "Drag to turn it round (up and down to look from above or below); mouse wheel to zoom"
		gui_input.connect(_on_input)
		visibility_changed.connect(func(): _dragging = false)
		_view = SubViewport.new()
		_view.own_world_3d = true
		_view.transparent_bg = true
		_view.msaa_3d = Viewport.MSAA_4X
		add_child(_view)
		_stage = Node3D.new()
		_view.add_child(_stage)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_CLEAR_COLOR
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.8, 0.78, 0.85)
		env.environment.ambient_light_energy = 0.8
		_view.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-35, -30, 0)
		_view.add_child(sun)
		_cam = Camera3D.new()
		_cam.fov = 38.0
		_view.add_child(_cam)
		_place_camera()

	# This team's character in this outfit (built again only when it changes), facing the way it was turned.
	func show_outfit(role: String, outfit: Dictionary) -> void:
		var k := role + var_to_str(outfit)
		if k == _shown and is_instance_valid(model):
			return
		clear()
		_shown = k
		model = Chars.build(role, outfit, 1.7)
		_stage.add_child(model)
		model.rotation.y = _yaw

	# How far the camera stands (the wheel still zooms from there).
	func set_distance(d: float) -> void:
		_dist = d
		_place_camera()

	func clear() -> void:
		if is_instance_valid(model):
			model.queue_free()
		model = null
		_shown = ""

	func _on_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_dragging = mb.pressed
			elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_dist = maxf(_dist - 0.25, 1.4)
				_place_camera()
			elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_dist = minf(_dist + 0.25, 5.5)
				_place_camera()
		elif event is InputEventMouseMotion and _dragging:
			var mm: InputEventMouseMotion = event
			_yaw += mm.relative.x * 0.012
			_pitch = clampf(_pitch + mm.relative.y * 0.006, -0.35, 1.1)
			if is_instance_valid(model):
				model.rotation.y = _yaw
			_place_camera()

	func _place_camera() -> void:
		var focus := Vector3(0, 1.05, 0)
		var at := focus + Vector3(0, sin(_pitch), -cos(_pitch)) * _dist
		_cam.transform = Transform3D(Basis.looking_at(focus - at, Vector3.UP), at)   # (its parents are all at the origin)
