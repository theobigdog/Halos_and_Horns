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
# Ted, Dec 9 (notes 1 and 4): the cards took ~30 s to appear, and "thumbnails of single-slot swaps... just show the
# slot-item by itself... and just show full bodies if it will change the whole look". So a card that changes one piece
# shows that piece alone (a halo, a head, an upper or lower body), a FULL OUTFIT SWAP card shows the whole outfit it
# puts on (a cyan edge), the Skin tab shows the colours themselves; all baked ahead of time (wardrobe_pieces.gd) and
# shown at once. Only saved looks are drawn while you play (started as the Wardrobe opens: OutfitThumbs.warm).
# Ted, Dec 10: the wording over the tabs was "too bulky/ugly" (the Head, Upper and Lower body tabs keep only their
# card colours, the Skin tab no statement, no "Full outfit swap: that..." line, no "Matching: " on the stock looks),
# and a stock look took seconds to show: each look on the Saved looks tab is built ahead in the background, the one
# clicked jumps the builder's queue, and its picture stands in the preview until its body is ready.
extends PanelContainer

const Characters = preload("res://scripts/characters.gd")
const OutfitThumbs = preload("res://scripts/outfit_thumbs.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")
const Builder = preload("res://scripts/body_builder.gd")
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
var _note: Label
var _pic: Texture2D              # the clicked card's picture: the preview shows it until the body is ready
var _prebuilt := []              # [team, outfit] looks built ahead while the Saved looks tab is open (Dec 10)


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
	visibility_changed.connect(func():   # (closed, by Done or Esc: nothing more drawn or built in the background)
		if not visible:
			_unqueue_looks()
			if thumbs != null:
				thumbs.drop_queue(true))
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
	_preview.spares = false   # (the builder free for the next look clicked; the one you close on is built then: main.gd)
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
		thumbs.drop_queue(true)
		if on_done.is_valid():
			on_done.call())
	right.add_child(done)


# A piece's picture (outfit_thumbs.gd, through wardrobe_pieces.gd: only the owner-only set's, or one not baked yet) is
# built right here on the main thread, with the same skin scripts the background builder (scripts/body_builder.gd)
# uses, whose caches aren't safe to share at once: while one waits, the builder starts nothing new, and it is only
# drawn once the builder is between bodies. A saved look's picture is built by the builder itself (Dec 10).
func _process(_delta: float) -> void:
	if thumbs == null or not is_instance_valid(thumbs) or DisplayServer.get_name() == "headless":
		return
	var main_build: bool = thumbs.wants_main()
	Builder.set_paused(main_build)
	thumbs.set_process(not main_build or Builder.idle())


func open(current: Dictionary, saved: Array) -> void:
	outfits = current.duplicate(true)
	presets = saved.duplicate(true)
	visible = true
	_note.text = ""
	for p in presets:   # (your saved looks are the only pictures drawn here: started now, ready by the time you look)
		var r := str(p.get("team", ""))
		if r in ["angel", "demon"]:
			thumbs.warm(r, Characters.own_outfit(p.get("outfit", {}), r))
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
	_unqueue_looks()
	team = t
	for k in _team_buttons:
		_team_buttons[k].set_pressed_no_signal(k == t)
	_tabs.set_tab_title(0, "Halo" if t == "angel" else "Horns")
	_tabs.set_tab_title(5, "Blessing" if t == "angel" else "Flame")
	_sync()


func _sync(clicked_look := false) -> void:
	_preview.show_outfit(team, outfits[team], _pic)
	_pic = null
	if clicked_look and _tabs.current_tab == SLOTS.size() and _relight_looks():
		return   # (Dec 10: a look clicked only moves the gold frame; refilling the tab was ~50 ms of the click)
	_fill_tab()


# The Saved looks tab's cards as they are, the gold frame moved to the look you wear. False if the tab isn't filled.
func _relight_looks() -> bool:
	var any := false
	for c in _grids["looks"].get_children():
		if c is Button and c.has_meta("look"):
			any = true
			c.set_pressed_no_signal(c.get_meta("look") == outfits[team])
	return any


# The open tab's cards: a picture of each option (the piece alone, or the whole outfit it swaps to), the one you wear lit up.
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
	if slot == "skin":
		_fill_skins(grid, cur)
		return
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
	var outfit_ids: Array = Characters.outfit_skins(team).map(func(s): return s[0])
	var plain: Array = Characters.SKINS.map(func(s): return s[0])
	# ("natural", the head's own colour, also lights the plain card it folds into: Characters.SKIN_TWINS)
	var folds := Characters.skin_card(Characters.OWN_SKIN + str(cur["head"]))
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
		var on: bool = cur.get("skin") == id or (cur.get("skin") == "natural" and ((id in outfit_ids and own_hex != "" and hex.to_lower() == own_hex) or id == folds))
		_option_card(grid, "skin", o, cur, true, on, hex)
		var card: Button = grid.get_child(grid.get_child_count() - 1)
		card.tooltip_text = "%s\n%s" % [o[1], "A plain colour" if id in plain else ("An outfit's own skin colour (%s)" % o[1] if id in outfit_ids else "")]


# One option's card. A piece for your body (and any halo or horns): that piece alone. `fits` false: made for another
# body (marked FULL OUTFIT SWAP: picking it puts on that outfit), so the card shows that whole outfit. A skin: its colour
# (`hex`). On the Head, Upper and Lower body tabs the card is tinted by the body it is for.
func _option_card(grid: GridContainer, slot: String, o: Array, cur: Dictionary, fits: bool, lit = null, hex := "") -> void:
	var wear := Characters.with_body(cur, slot, str(o[0]), team) if slot in Characters.BODY_SLOTS else cur.duplicate()
	if not slot in Characters.BODY_SLOTS:
		wear[slot] = o[0]
	var tex: Texture2D
	var live: SubViewport = null
	var key := ""
	if slot == "trail" and team == "angel":
		live = BlessingPreview.new(o[0])   # (the real throw, flying across its card)
		tex = live.get_texture()
	elif slot == "trail":   # (the real flame too: blessing_preview.gd's demon form)
		live = BlessingPreview.new(o[0], "demon", Characters.trail_color(team, wear))
		tex = live.get_texture()
	elif slot == "crown" and o[0] == "none":   # (No halo: nothing to picture, so a faint ring struck through)
		tex = OutfitThumbs.no_crown()
	elif slot == "skin":   # (the colour itself, big: Krampus's head ignores skin, so a picture of him wouldn't say)
		tex = OutfitThumbs.swatch(Color(hex), false, 0.3) if hex != "" else null
	elif fits:
		tex = thumbs.piece(team, slot, o[0])
		key = OutfitThumbs.piece_key(team, slot, o[0])
	else:
		var whole := Pieces.swap_outfit(team, slot, str(o[0]))
		tex = _thumb(whole, "body")
		key = OutfitThumbs.key(team, whole, "body")
	var value = o[0]
	var on: bool = cur.get(slot) == o[0] or (slot in ["upper", "lower"] and Characters.body_piece(str(cur.get(slot))) == Characters.body_piece(str(o[0])))
	if lit != null:
		on = lit
	var whole_pic: Texture2D = tex if slot in Characters.BODY_SLOTS and not fits else null   # (a FULL OUTFIT SWAP's)
	var card := _card(grid, tex, o[1], on, func(): _pick(slot, value, whole_pic), key)
	if live:
		card.add_child(live)
	if slot == "trail" and Characters.locked_trail(cur, team) != "":
		_lock_card(card, o[0] == Characters.locked_trail(cur, team))
	if not slot in Characters.BODY_SLOTS:
		return
	var k := Characters.body_kind(str(o[0]))
	OutfitThumbs.dress_card(card, _tint(k), not fits)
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
	var gap := Control.new()   # (the whole outfit drawn under the tag, not behind it)
	gap.custom_minimum_size.y = 22
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.get_child(0).add_child(gap)
	card.get_child(0).move_child(gap, 0)


# The Blessing tab while an outfit with a blessing of its own is worn (Ted, Dec 11: the Veiled Warden always throws his
# orb, Characters.LOCKED_TRAILS): his card carries a small drawn padlock and "the Warden's own"; the others can't be picked.
func _lock_card(card: Button, mine: bool) -> void:
	if not mine:
		card.disabled = true
		card.modulate = Color(1, 1, 1, 0.38)
		card.tooltip_text += "\nLocked: the Veiled Warden always throws his own orb (take off his hood or robes to choose)."
		return
	card.tooltip_text += "\nThe Warden's own: his set always throws it."
	var tag := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.06, 0.16, 0.82)
	sb.border_color = Color(0.45, 0.65, 1.0, 0.9)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 4
	sb.content_margin_right = 6
	tag.add_theme_stylebox_override("panel", sb)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.position = Vector2(6, 6)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(row)
	var lock := Control.new()   # (drawn, not a glyph: the fallback font has no padlock)
	lock.custom_minimum_size = Vector2(12, 16)
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock.draw.connect(func():
		var c := Color(0.85, 0.92, 1.0)
		lock.draw_arc(Vector2(6, 7), 3.2, PI, TAU, 10, c, 1.6, true)
		lock.draw_line(Vector2(2.8, 7), Vector2(2.8, 8.5), c, 1.6)
		lock.draw_line(Vector2(9.2, 7), Vector2(9.2, 8.5), c, 1.6)
		lock.draw_rect(Rect2(1, 8.5, 10, 6.5), c)
		lock.draw_rect(Rect2(5.2, 10.5, 1.6, 2.6), Color(0.03, 0.06, 0.16)))
	row.add_child(lock)
	var l := Label.new()
	l.text = "the Warden's own"
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	card.add_child(tag)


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


func _fill_looks(grid: GridContainer) -> void:
	var mine := 0
	for p in presets:
		if p.get("team") != team:
			continue
		mine += 1
		var o: Dictionary = Characters.own_outfit(p["outfit"], team)
		var pname: String = p["name"]
		var card := _card(grid, _thumb(o, "body"), "", o == outfits[team], func(): _wear(o, _thumb(o, "body")), OutfitThumbs.key(team, o, "body"))
		_build_ahead(card, o)
		card.set_meta("look", o)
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
		if Characters.own_trail(str(o["head"]), team) == "":   # (a matching set dresses you; your colour stays, unless
			o["trail"] = outfits[team].get("trail", o["trail"])  #  the set has a blessing of its own: Ted, Dec 9, note 5)
		var card := _card(grid, _thumb(o, "body"), m[0], o == outfits[team], func(): _wear(o, _thumb(o, "body")), OutfitThumbs.key(team, o, "body"))
		card.tooltip_text = "Matching set: " + m[0]   # (the card says just the name: Ted, Dec 10)
		card.set_meta("look", o)
		_build_ahead(card, o)


# Ted, Dec 10: "It certainly takes a long time for the wardrobe to update the preview when I click on the stock saved
# looks. Especially if it is mid-round". A click shows the look's picture at once (Preview.show_outfit) and its body
# is built before anything else; a look the mouse rests on is built ahead, so it is often ready by the click. Not
# every look on the tab: the builder does one body at a time (1-9 s each), so a click would wait for whichever it was
# on (measured: 10.5 s on average that way, against 7.4 s before). Dropped, if not started, at a click or on closing.
const AHEAD_MS := 250   # (resting this long on a card: passing over it on the way to another builds nothing)


func _build_ahead(card: Button, o: Dictionary) -> void:
	var t := team
	card.mouse_entered.connect(func():
		get_tree().create_timer(AHEAD_MS / 1000.0).timeout.connect(func():
			if is_instance_valid(card) and card.is_hovered() and visible and team == t:
				if not _prebuilt.any(func(e): return e[0] == t and e[1] == o):
					_prebuilt.append([t, o])
				Builder.prebuild(t, o, 1.7, true)))


func _unqueue_looks() -> void:
	for e in _prebuilt:
		Builder.unqueue(e[0], e[1], 1.7)
	_prebuilt.clear()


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
	if key != "":   # (a picture still being made: put in when it is)
		if not _cards.has(key):
			_cards[key] = []
		_cards[key].append(tr)
	grid.add_child(b)
	return b


func _on_thumb(key: String, tex: Texture2D) -> void:
	for tr in _cards.get(key, []):
		if is_instance_valid(tr):
			tr.texture = tex


func _pick(slot: String, value, pic: Texture2D = null) -> void:
	# (only that piece changes; a piece for another body is a full outfit swap: its outfit's other pieces come with it)
	outfits[team] = Characters.with_body(outfits[team], slot, str(value), team)
	_note.text = ""   # (no line saying what a FULL OUTFIT SWAP brought: Ted, Dec 10, "remove the 'Full outfit swap: that...' line")
	_pic = pic
	_sync()
	_apply()


func _wear(o: Dictionary, pic: Texture2D = null) -> void:
	_unqueue_looks()   # (the looks the mouse passed over: this one now comes first)
	outfits[team] = o.duplicate()
	_pic = pic
	_sync(true)
	_apply()


func _apply() -> void:
	# (your own body, and everyone else's copy of it, change when the Wardrobe closes: main._close_wardrobe. Dec 9:
	# every click rebuilt your body and made every other game build it too)
	if main:
		main.set_outfits(outfits, false)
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
	const BodyBuilder = preload("res://scripts/body_builder.gd")
	var model: Node3D
	var _next: Node3D       # the look being built to replace it
	var _view: SubViewport
	var _stage: Node3D
	var _cam: Camera3D
	var _shown := ""
	var _stand: TextureRect   # the look's picture, on show the moment it is clicked until its body is ready (Dec 10)
	var spares := true        # false: no spare body of each look shown built behind it (the Wardrobe: body_builder.gd)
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
		_stand = TextureRect.new()
		_stand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_stand.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_stand.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_stand.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stand.visible = false
		_view.add_child(_stand)
		_place_camera()

	# This team's character in this outfit (built again only when it changes), facing the way it was turned. Built in
	# the background (scripts/body_builder.gd, Dec 9: a click used to freeze the game for a second or more), ahead of
	# anything else being built (Dec 10, Ted: "It certainly takes a long time for the wardrobe to update the preview
	# when I click on the stock saved looks... mid-round, we can't have that process take so long"). `picture`: the
	# look's own picture (a card's), shown in its place at once until the body is ready; without one, the body on show
	# stays until then.
	func show_outfit(role: String, outfit: Dictionary, picture: Texture2D = null) -> void:
		var k := role + var_to_str(outfit)
		if k == _shown and (is_instance_valid(model) or is_instance_valid(_next)):
			return
		_shown = k
		if is_instance_valid(_next):
			_next.queue_free()   # (a look clicked past before it was ready: its build is dropped if not started)
		_next = BodyBuilder.body(role, outfit, 1.7, Callable(), true, spares)
		_stage.add_child(_next)
		_next.rotation.y = _yaw
		var ready := str(_next.get("pending")) == ""
		if not ready:
			_next.body_ready.connect(_show_next.bind(_next), CONNECT_ONE_SHOT)
		if ready or (not is_instance_valid(model) and not _picture(picture)):
			_show_next(_next)   # (ready, or nothing on show yet: this one, filling itself in when it's built)
		else:
			_next.visible = false
			if _picture(picture) and is_instance_valid(model):
				model.visible = false   # (the picture stands where it will stand)
		if not ready and _picture(picture):
			_stand.texture = picture
			_place_stand()
			_stand.visible = true
		elif ready:
			_stand.visible = false

	func _picture(t: Texture2D) -> bool:
		return t != null and t.get_width() > 8   # (not a blank one still being drawn)

	func _show_next(m: Node3D) -> void:
		if m != _next:
			return
		if is_instance_valid(model):
			model.queue_free()
		model = m
		_next = null
		model.visible = true
		model.rotation.y = _yaw
		_stand.visible = false

	# The picture about where the body will stand: its height about the body's, its middle on the body's.
	func _place_stand() -> void:
		var vs := Vector2(_view.size)
		if vs.y < 2.0:
			return
		var h := vs.y * clampf(0.8 * 4.1 / _dist, 0.3, 1.6)
		var mid := _cam.unproject_position(Vector3(0, 1.0, 0)) if _cam.is_inside_tree() else vs * 0.5
		_stand.size = Vector2(h * 0.8, h)
		_stand.position = mid - _stand.size * 0.5

	# How far the camera stands (the wheel still zooms from there).
	func set_distance(d: float) -> void:
		_dist = d
		_place_camera()

	func clear() -> void:
		if is_instance_valid(model):
			model.queue_free()
		if is_instance_valid(_next):
			_next.queue_free()
		model = null
		_next = null
		_shown = ""
		_stand.visible = false

	func _on_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_dragging = mb.pressed
			elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_dist = maxf(_dist - 0.25, 1.4)
				_place_camera()
				_place_stand()
			elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_dist = minf(_dist + 0.25, 5.5)
				_place_camera()
				_place_stand()
		elif event is InputEventMouseMotion and _dragging:
			var mm: InputEventMouseMotion = event
			_yaw += mm.relative.x * 0.012
			_pitch = clampf(_pitch + mm.relative.y * 0.006, -0.35, 1.1)
			if is_instance_valid(model):
				model.rotation.y = _yaw
			if is_instance_valid(_next):
				_next.rotation.y = _yaw
			_place_camera()

	func _place_camera() -> void:
		var focus := Vector3(0, 1.05, 0)
		var at := focus + Vector3(0, sin(_pitch), -cos(_pitch)) * _dist
		_cam.transform = Transform3D(Basis.looking_at(focus - at, Vector3.UP), at)   # (its parents are all at the origin)
