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
# Ted, Dec 17: rarity on the cards, simpler colours, sorted by tier then name (wardrobe_tiers.gd says how): the frame
# is the tier's colour and nothing else colours a card; a FULL OUTFIT SWAP card names its body in words.
# Ted, Dec 21: (1) a full set's effect written under the preview, only while every piece it needs is worn
# (SetBonuses.describe, the same text the HUD and Tab roster use); (2) a Sets tab between Flame and Saved looks for the
# built-in full sets, so Saved looks holds only your own looks (and the sets you add from Sets: "Add to my looks"), which
# is what the random look each round picks from; (4) a small "x2" on a card when you own more than one of that item.
extends PanelContainer

const Characters = preload("res://scripts/characters.gd")
const OutfitThumbs = preload("res://scripts/outfit_thumbs.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")
const Builder = preload("res://scripts/body_builder.gd")
const BlessingPreview = preload("res://scripts/blessing_preview.gd")
const Unlocks = preload("res://scripts/unlocks.gd")   # (unlocks, v0.13.0)
const VoucherPanel = preload("res://scripts/voucher_panel.gd")   # (unlocks)
const LookBackups = preload("res://scripts/look_backups.gd")   # (saved looks kept safe: Dec 14)
const SkinCycle = preload("res://scripts/skin_cycle.gd")   # (moving skins: Dec 15)
const WardrobeTiers = preload("res://scripts/wardrobe_tiers.gd")   # (rarity frames and sorting: Dec 17)
const SetBonuses = preload("res://scripts/set_bonuses.gd")   # (the effect under the preview: Dec 21)
const SLOTS := [["crown", "Halo / Horns"], ["head", "Head"], ["upper", "Upper body"],
		["lower", "Lower body"], ["skin", "Skin"], ["trail", "Blessing / Flame"]]
const TABS := SLOTS + [["sets", "Sets"], ["looks", "Saved looks"]]   # (Sets: Ted, Dec 21)
const SETS_TAB := 6
const LOOKS_TAB := 7
const AURA_H := 46.0   # px kept under the preview for the set's effect (two lines), there or not, so nothing jumps
const MAX_LOOKS := 60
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
var _random: CheckBox            # Saved looks: a random one of them each round, for the team shown (Ted, Dec 21)
var _random_note: Label
var _prebuilt := []              # [team, outfit] looks built ahead while the Saved looks tab is open (Dec 10)
var _aura_name: Label            # under the preview: the full set worn ("Infernal Dragon set")...
var _aura_text: Label            # ...and what it does (empty unless every piece is on)
var _add_set: Button             # Sets: "Add ... to my looks" (the set you're wearing)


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
	VoucherPanel.add_button(top, self, func(): _fill_tab())   # (unlocks: the Redeem code box; quests are by the menu and lobby)
	_preview = Preview.new()
	_preview.spares = false   # (the builder free for the next look clicked; the one you close on is built then: main.gd)
	_preview.custom_minimum_size = Vector2(440, 600)
	left.add_child(_preview)
	# (Ted, Dec 21: the full set's effect, written only while every piece it needs is worn; the room is always kept)
	var aura := VBoxContainer.new()
	aura.custom_minimum_size.y = AURA_H
	aura.add_theme_constant_override("separation", 0)
	left.add_child(aura)
	_aura_name = Label.new()
	_aura_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aura_name.add_theme_font_size_override("font_size", 13)
	_aura_name.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45, 0.85))
	aura.add_child(_aura_name)
	_aura_text = Label.new()
	_aura_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aura_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aura_text.max_lines_visible = 2
	_aura_text.custom_minimum_size.x = 300   # (wraps at the preview's width: the column is as wide as the preview)
	_aura_text.add_theme_font_size_override("font_size", 15)
	aura.add_child(_aura_text)
	var hint := Label.new()
	hint.text = "Drag to turn, down for a top view  ·  wheel zooms to cursor"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color(1, 1, 1, 0.6)
	left.add_child(hint)
	# Right: a tab for every slot, and the saved looks
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.custom_minimum_size.x = 640
	cols.add_child(right)
	_tabs = TabContainer.new()
	_tabs.clip_tabs = false   # (eight tabs since Sets came in, Dec 21: every one in sight, the column a little wider, no arrows)
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.tab_changed.connect(func(_i): _fill_tab())
	right.add_child(_tabs)
	for s in TABS:
		var sc := ScrollContainer.new()
		sc.name = s[1]
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_tabs.add_child(sc)
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(box)
		if s[0] == "sets":   # (Ted, Dec 21: the built-in full sets, out of Saved looks; one goes into your looks by choice)
			var row := HBoxContainer.new()
			box.add_child(row)
			_add_set = Button.new()
			_add_set.focus_mode = Control.FOCUS_NONE
			_add_set.tooltip_text = "Put the set you're wearing in Saved looks, so the random look each round can pick it (and the shrine lists it there)"
			_add_set.pressed.connect(_add_set_to_looks)
			row.add_child(_add_set)
			var help := Label.new()
			help.text = "  Click a set to wear it."
			help.modulate = Color(1, 1, 1, 0.6)
			help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			help.clip_text = true
			row.add_child(help)
		if s[0] == "looks":
			var row := HBoxContainer.new()
			box.add_child(row)
			var save := Button.new()
			save.text = "Save this look"
			save.tooltip_text = "Keep what you're wearing as a look of its own (you'll find it here, and at the shrine)"
			save.pressed.connect(_save_preset)
			row.add_child(save)
			var help := Label.new()
			help.text = "  Click a look to wear it. Right-click one to delete it."
			help.modulate = Color(1, 1, 1, 0.6)
			help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(help)
			var back := MenuButton.new()   # (Dec 14: saved looks are backed up every day; this brings a day's back)
			back.text = "Restore..."
			back.flat = false
			back.tooltip_text = "Bring back saved looks from a daily backup (they're added beside yours; nothing is replaced)"
			back.about_to_popup.connect(func(): _list_backups(back.get_popup()))
			back.get_popup().id_pressed.connect(func(i): restore_backup(str(back.get_popup().get_item_metadata(back.get_popup().get_item_index(i)))))
			row.add_child(back)
			# (Ted, Dec 21: "randomly choose one for each round, rather than having to select one each round")
			var rnd := HBoxContainer.new()
			box.add_child(rnd)
			_random = CheckBox.new()
			_random.focus_mode = Control.FOCUS_NONE
			_random.tooltip_text = "Every round picks one of your own saved looks for this team, never the same one twice running.\nWhat you're wearing now stays yours: switch this off and you're back in it."
			_random.toggled.connect(_set_random)
			rnd.add_child(_random)
			_random_note = Label.new()
			_random_note.modulate = Color(1, 1, 1, 0.6)
			_random_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_random_note.clip_text = true
			rnd.add_child(_random_note)
		var grid := GridContainer.new()
		grid.columns = 4 if s[0] != "skin" and s[0] != "trail" else 5
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		box.add_child(grid)
		_grids[s[0]] = grid
	right.add_child(WardrobeTiers.key_row())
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
	_preview.custom_minimum_size = Vector2(clampf(vs.x * 0.3, 320.0, 620.0), clampf(vs.y * 0.72 - AURA_H, 380.0, 900.0 - AURA_H))   # (the set's effect fits under it)
	_aura_text.custom_minimum_size.x = _preview.custom_minimum_size.x - 20.0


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
	_show_aura()
	if clicked_look and _tabs.current_tab in [SETS_TAB, LOOKS_TAB] and _relight_looks():
		_show_add_set()
		return   # (Dec 10: a look clicked only moves the gold frame; refilling the tab was ~50 ms of the click)
	_fill_tab()


# Under the preview (Ted, Dec 21): "if the player doesn't have all pieces equipped, nothing is written below them, and if
# they do have all the pieces currently equipped, it describes the effect". The words are set_bonuses.gd's own (the HUD's
# and the Tab roster's), for the outfit as you'd wear it (anything you don't own swapped, as in a round).
func _show_aura() -> void:
	var d := SetBonuses.describe(Characters.own_outfit(outfits[team], team), team)
	if d.is_empty():
		_aura_name.text = ""
		_aura_text.text = ""
		return
	var what: String = d[1]
	_aura_name.text = "%s full set%s" % [d[0], "" if SetBonuses.enabled() else "  (set bonuses are off in the current rules)"]
	_aura_text.text = what.left(1).to_upper() + what.substr(1)
	_aura_text.tooltip_text = "Wearing every piece of this set gives your team this for the round (once, however many wear it)."
	_aura_text.mouse_filter = Control.MOUSE_FILTER_PASS


# The Sets or Saved looks tab's cards as they are, the gold frame moved to the look you wear. False if the tab isn't filled.
func _relight_looks() -> bool:
	var any := false
	var grid: GridContainer = _grids["sets" if _tabs.current_tab == SETS_TAB else "looks"]
	for c in grid.get_children():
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
	if idx < 0 or idx >= TABS.size():
		return
	var slot: String = TABS[idx][0]
	if not _grids.has(slot) or outfits.is_empty():
		return   # (still being built: adding the tabs switches them)
	var grid: GridContainer = _grids[slot]
	for c in grid.get_children():   # (the card you clicked is still busy sending its click: freeing it there and then
		grid.remove_child(c)          #  crashed the game now and then, Dec 2; so out of the grid now, gone at the frame's end)
		c.queue_free()
	if slot == "sets":
		_fill_sets(grid)
		_show_add_set()
		return
	if slot == "looks":
		_fill_looks(grid)
		_show_random()
		return
	var cur: Dictionary = outfits[team]
	var body := slot in Characters.BODY_SLOTS
	# (the body worn: its upper's; a head fits it by Characters.head_fits, a skull on a man's body too)
	var kind := Characters.body_kind(str(cur["upper"]))
	if kind == Characters.ANY_BODY:   # (a basic top: the other piece's body, or the head's)
		kind = Characters.body_kind(str(cur["lower"]))
		if kind == Characters.ANY_BODY and slot != "head":
			kind = Characters.worn_body(cur)
	if slot == "skin":
		_fill_skins(grid, cur)
		return
	var mine := []    # [tier, name, option]: for your body (and every halo, horns, blessing, flame)
	var later := []   # on another body (FULL OUTFIT SWAP): after the rest, from a new row
	for o in Characters.options(slot, team):
		var ok := Characters.body_kind(str(o[0]))
		var fits := not body or (Characters.head_fits(ok, kind) if slot == "head" else Characters.piece_fits(ok, kind))
		(mine if fits else later).append([WardrobeTiers.option_tier(team, slot, o[0], fits), o[1], o])
	for e in WardrobeTiers.sort(mine):   # (Ted, Dec 17: highest tier first, then by name)
		_option_card(grid, slot, e[2], cur, true, null, "", e[0])
	if later.is_empty():
		return
	_new_row(grid)
	for e in WardrobeTiers.sort(later):   # (rated by the outfit they put on)
		_option_card(grid, slot, e[2], cur, false, null, "", e[0])


# The rest of the grid's row left empty (what follows starts a new row).
func _new_row(grid: GridContainer) -> void:
	var gap := grid.get_child_count() % grid.columns
	if gap != 0:
		for i in grid.columns - gap:
			grid.add_child(Control.new())


# The Skin tab (Ted, Dec 8): the team's plain colours and each listed outfit's own colour by its name, then the
# owner-only set's; since Dec 17 all sorted by tier, then name. No "As drawn" card: "natural" (the head's own colour,
# what old settings and other players still send) lights the card of the head you wear's own colour, or none if it hasn't one.
func _fill_skins(grid: GridContainer, cur: Dictionary) -> void:
	var own_hex := Characters.skin_hex_of(Characters.skin_card(Characters.OWN_SKIN + str(cur["head"]))).to_lower()
	var outfit_ids: Array = Characters.outfit_skins(team).map(func(s): return s[0])
	var plain: Array = Characters.SKINS.map(func(s): return s[0])
	# ("natural", the head's own colour, also lights the plain card it folds into: Characters.SKIN_TWINS)
	var folds := Characters.skin_card(Characters.OWN_SKIN + str(cur["head"]))
	var sorted := []
	for o in Characters.options("skin", team):
		if str(o[0]) != "natural":
			sorted.append([WardrobeTiers.option_tier(team, "skin", o[0]), o[1], o])
	for e in WardrobeTiers.sort(sorted):   # (Ted, Dec 17: by tier, then name; plain and outfit colours mixed)
		var o: Array = e[2]
		var id := str(o[0])
		var hex := Characters.skin_hex_of(id)
		if id == Characters.SaraSet.SKIN:
			hex = Characters.SaraSet.skin_hex(team)
		var on: bool = cur.get("skin") == id or (cur.get("skin") == "natural" and ((id in outfit_ids and own_hex != "" and hex.to_lower() == own_hex) or id == folds))
		_option_card(grid, "skin", o, cur, true, on, hex, e[0])
		var card: Button = grid.get_child(grid.get_child_count() - 1)
		card.tooltip_text = "%s%s\n%s" % [o[1], "\n" + WardrobeTiers.tier_name(e[0]) if e[0] != WardrobeTiers.NONE else "", ("Shifts slowly through its colors, the whole body at once" if SkinCycle.is_cycle(id) else "A plain colour") if id in plain else ("An outfit's own skin colour (%s)" % o[1] if id in outfit_ids else "")]
		if SkinCycle.is_cycle(id) and str(cur["head"]) in SkinCycle.STILL:
			card.tooltip_text += "\n(Not on this outfit: its own fur, scales or armor keep their colors.)"


# One option's card. A piece for your body (and any halo or horns): that piece alone. `fits` false: made for another
# body (marked FULL OUTFIT SWAP: picking it puts on that outfit), so the card shows that whole outfit. A skin: its colour
# (`hex`). The frame is `tier`'s colour (wardrobe_tiers.gd).
func _option_card(grid: GridContainer, slot: String, o: Array, cur: Dictionary, fits: bool, lit = null, hex := "", tier := WardrobeTiers.NONE) -> void:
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
		# (as the tall bodies wear it, Dec 13 note: "the example color circles... do not match": their shaders take the
		# hex in a vec3 uniform, which arrives linear, and turn it linear again, so on a lit body a colour shows as its
		# linear value: deeper and richer than the hex. Measured on Jess, Karen, Vesper, Liora, Amari in the Preview.)
		tex = OutfitThumbs.swatch(Color(hex).srgb_to_linear(), false, 0.3) if hex != "" else null
		if SkinCycle.is_cycle(str(o[0])):   # (a moving skin, Dec 15: the colours it goes through)
			tex = SkinCycle.card(str(o[0]))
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
	var card := _card(grid, tex, o[1], on, func(): _pick(slot, value, whole_pic), key, tier)
	card.set_meta("value", value)   # (the cards are in tier order, not the options' order: Dec 17)
	if slot in BEHIND_ON:
		var pic: TextureRect = card.get_child(0).get_child(0)
		card.draw.connect(_behind_frame.bind(card, pic))   # (drawn again each time it is hovered, picked or sized)
		pic.item_rect_changed.connect(_behind_frame.bind(card, pic))   # (a FULL OUTFIT SWAP's tag comes in above it)
	if tier != WardrobeTiers.NONE:
		card.tooltip_text = "%s\n%s" % [o[1], WardrobeTiers.tier_name(tier)]
	if live:
		card.add_child(live)
	var item := Unlocks.item_for(team, slot, o[0])   # (Ted, Dec 21: "a little number in a corner of the thumbnail to show how many you have")
	var count := Unlocks.copies(item) if item != "" else 0
	if count >= 2:
		card.add_child(_count_tag(count, card.custom_minimum_size))
		_tip_count.call_deferred(card, count)   # (after the tooltip below is written)
	if Unlocks.card_locked(team, slot, o[0], wear):   # (unlocks: still listed, dimmed, a padlock; a click says how to get it)
		VoucherPanel.lock_card(card, _note, Unlocks.how_to_get(team, slot, o[0]))
	if slot == "trail" and Characters.locked_trail(cur, team) != "":
		_lock_card(card, o[0] == Characters.locked_trail(cur, team))
	if not slot in Characters.BODY_SLOTS:
		return
	var k := Characters.body_kind(str(o[0]))
	var rarity := "\n%s%s" % [WardrobeTiers.tier_name(tier), "" if fits else " (the outfit it puts on)"] if tier != WardrobeTiers.NONE else ""
	var other := Characters.body_label(k)
	var piece := "head" if slot == "head" else ("upper body" if slot == "upper" else "lower body")
	if fits:
		card.tooltip_text = "%s%s\nFor %s, like yours: picking it changes only your %s." % [o[1], rarity, other, piece]
		return
	var comes := []
	for s in Characters.BODY_SLOTS:
		if s != slot and wear[s] != cur[s]:
			comes.append("head" if s == "head" else ("upper body" if s == "upper" else "lower body"))
	card.tooltip_text = "%s%s\nFULL OUTFIT SWAP: this %s is for %s, not yours, so picking it changes your whole outfit (its own %s come with it)." % [
			o[1], rarity, piece, other, " and ".join(comes) if not comes.is_empty() else "pieces"]
	card.add_child(_swap_tag(WardrobeTiers.body_badge(k)))
	var gap := Control.new()   # (the whole outfit drawn under the tag, not behind it)
	gap.custom_minimum_size.y = 36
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


# The FULL OUTFIT SWAP tag (Ted: "in bold, glowing cyan - that works well for me in minecraft on signs"): bold cyan
# letters with a dark edge and a soft cyan glow, on a dark strip, so it reads over any picture.
static var _swap_font: FontVariation
static var _swap_settings: LabelSettings


func _swap_tag(body := "") -> Control:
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
	if body == "":
		strip.add_child(l)
		return strip
	var col := VBoxContainer.new()   # (Dec 17: which body, in words, where the card's colour used to say it)
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(l)
	var b := Label.new()
	b.text = body
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_size_override("font_size", 11)
	b.add_theme_color_override("font_color", Color(0.85, 0.95, 0.97))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(b)
	strip.add_child(col)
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
		none.text = "None yet: save what you're wearing, or add a set from the Sets tab."
		none.modulate = Color(1, 1, 1, 0.5)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.custom_minimum_size.x = 440
		grid.add_child(none)


# The Sets tab (Ted, Dec 21: "all of the current defaulted 'Saved looks' would move into the Sets tab"): the team's
# built-in full sets, as they were under Saved looks (locked ones dimmed with a padlock); the ones you've put in your
# looks carry a small "In my looks".
func _fill_sets(grid: GridContainer) -> void:
	var sets := []   # (Dec 17: rated by the set's own items, sorted by tier then name)
	for m in Characters.matching_sets(team):
		sets.append([WardrobeTiers.set_tier(team, Characters.clean_outfit(m[1], team)), m[0], m])
	for e in WardrobeTiers.sort(sets):
		var m: Array = e[2]
		var o: Dictionary = Characters.clean_outfit(m[1], team)
		if Characters.own_trail(str(o["head"]), team) == "":   # (a matching set dresses you; your colour stays, unless
			o["trail"] = outfits[team].get("trail", o["trail"])  #  the set has a blessing of its own: Ted, Dec 9, note 5)
		var locked := not Unlocks.look_owned(o, team)   # (unlocks: a set whose body you don't own is shown locked; one
		if not locked:                                   #  you do own wears what you own for its crown, blessing, colour)
			o = Unlocks.owned_outfit(o, team, outfits[team])
		var card := _card(grid, _thumb(o, "body"), m[0], o == outfits[team], func(): _wear(o, _thumb(o, "body")), OutfitThumbs.key(team, o, "body"), e[0])
		card.tooltip_text = "Matching set: " + m[0] + ("\n%s (its pieces on average)" % WardrobeTiers.tier_name(e[0]) if e[0] != WardrobeTiers.NONE else "")   # (the card says just the name: Ted, Dec 10)
		card.set_meta("look", o)
		card.set_meta("set_name", m[0])
		if locked:   # (unlocks)
			VoucherPanel.lock_card(card, _note, Unlocks.how_to_get(team, "head", o["head"]))
			continue
		_build_ahead(card, o)
		if _in_looks(o):
			card.tooltip_text += "\nIn your Saved looks"
			card.add_child(_mine_tag())


# Is this set already one of your saved looks (the same head, upper, lower and halo or horns; its blessing or colour may differ)?
func _in_looks(o: Dictionary) -> bool:
	for p in presets:
		if p.get("team") != team:
			continue
		var s: Dictionary = Characters.own_outfit(p.get("outfit", {}), team)
		if ["head", "upper", "lower", "crown"].all(func(k): return s.get(k) == o.get(k)):
			return true
	return false


# The set card you're wearing (null if what you wear isn't one of them).
func _worn_set() -> Button:
	if not _grids.has("sets"):
		return null
	for c in _grids["sets"].get_children():
		if c is Button and c.has_meta("set_name") and c.get_meta("look") == outfits[team] and not c.disabled:
			return c
	return null


# "Add <set> to my looks": live for the set you wear, unless it's locked or already yours.
func _show_add_set() -> void:
	if _add_set == null:
		return
	var c := _worn_set()
	var locked := c != null and not Unlocks.look_owned(c.get_meta("look"), team)
	if c == null or locked:
		_add_set.text = "Add to my looks"
		_add_set.disabled = true
		_add_set.tooltip_text = "Click a set you own to wear it, then add it here: Saved looks is what the random look each round picks from"
		return
	var nm := str(c.get_meta("set_name"))
	var have := _in_looks(c.get_meta("look"))
	_add_set.text = ("%s is in my looks" if have else "Add %s to my looks") % nm
	_add_set.disabled = have
	_add_set.tooltip_text = "Already in Saved looks" if have else "Put %s in Saved looks, so the random look each round can pick it" % nm


func _add_set_to_looks() -> void:
	var c := _worn_set()
	if c == null or _in_looks(c.get_meta("look")):
		return
	if presets.size() >= MAX_LOOKS:
		_note.text = "That's a lot of looks! Right-click one in Saved looks to delete it first."
		return
	var n := 1
	var names := presets.map(func(p): return p["name"])
	while ("Look %d" % n) in names:
		n += 1
	presets.append({"name": "Look %d" % n, "team": team, "outfit": (c.get_meta("look") as Dictionary).duplicate()})
	thumbs.warm(team, Characters.own_outfit(c.get_meta("look"), team))
	_note.text = "Added %s to Saved looks." % str(c.get_meta("set_name"))
	_apply()
	_fill_tab()


# "In my looks": a small tag in the top corner of a set's picture.
func _mine_tag() -> Control:
	var tag := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.06, 0.82)
	sb.border_color = Color(0.55, 0.95, 0.6, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	tag.add_theme_stylebox_override("panel", sb)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.position = Vector2(8, 8)
	var l := Label.new()
	l.text = "In my looks"
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Color(0.75, 1.0, 0.78))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(l)
	return tag


func _tip_count(card: Control, n: int) -> void:
	if is_instance_valid(card):
		card.tooltip_text += "\nYou have %d of these" % n


# How many of an item you have (Ted, Dec 21, for trading later): "x2" on a dark chip in the picture's bottom-right
# corner, over the picture and clear of the name; only from 2 up.
func _count_tag(n: int, card_size: Vector2) -> Control:
	var tag := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.04, 0.06, 0.85)
	sb.border_color = Color(1, 1, 1, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	tag.add_theme_stylebox_override("panel", sb)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = "x%d" % n if n < 100 else "x99+"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(l)
	var w := 22.0 + 7.0 * l.text.length()
	tag.custom_minimum_size = Vector2(w, 20)
	tag.size = tag.custom_minimum_size
	tag.position = Vector2(card_size.x - w - 8.0, card_size.y - (58.0 if card_size.y > 180.0 else 28.0))   # (above a name, when the card has one)
	return tag


# "A random one each round" (main.gd picks: _pick_look): the switch for the team shown, and what it has to pick from.
func _show_random() -> void:
	var on := _random_on()
	_random.text = "Random %s look each round" % team
	_random.set_pressed_no_signal(on)
	if main == null:
		return
	var mine := presets.filter(func(p): return p.get("team") == team).size()
	var can: int = main.wearable_looks(team).size()
	_random_note.text = "  %d saved look%s to pick from" % [can, "" if can == 1 else "s"]
	if can == 0:
		_random_note.text = "  None saved yet: you'd wear what you have on" if mine == 0 else "  None you own every piece of: you'd wear what you have on"
	elif can == 1:
		_random_note.text += " (save more to mix it up)"
	elif can < mine:
		_random_note.text += " (doubles and looks with locked pieces are left out)"


func _random_on() -> bool:
	return main != null and main.shuffle_looks[team]


func _set_random(on: bool) -> void:
	if main == null:
		return
	main.shuffle_looks[team] = on
	main._save_settings()
	_note.text = ""
	_show_random()


# (picking something to wear while that is on: said, or it looks as if the pick was ignored)
func _say_random() -> void:
	_note.text = "Your %s wears a random saved look each round (Saved looks tab), so this waits till you switch that off or save it as a look." % team if _random_on() and main.wearable_looks(team).size() > 0 else ""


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


func _card(grid: GridContainer, tex: Texture2D, label: String, on: bool, act: Callable, key: String, tier := WardrobeTiers.NONE) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = on
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(146, 204 if label != "" else 172)
	WardrobeTiers.dress(b, tier)
	b.set_meta("tier", tier)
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


# A card's picture ends where its frame begins (Dec 25: long hair went over the frame's edge, "can we make her hair
# background, relative to the frame?"). The picture is the button's child, so it is drawn after the button's own frame:
# rather than draw every frame twice, the picture leaves out what would lie on it.
const BEHIND_ON := ["head"]   # (whose cards: the wings on the "upper" cards go over the frame as they always have)
const BEHIND_FRAME := """shader_type canvas_item;
uniform vec2 card;      // the whole card, px
uniform float rim;      // how wide its frame is
uniform float bend;     // its corners' radius, inside the frame
uniform vec2 off;       // where on the card the picture begins
varying vec2 at;
void vertex() { at = VERTEX + off; }
void fragment() {
	vec2 q = abs(at - card * 0.5) - (card * 0.5 - rim - bend);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - bend;
	COLOR.a *= clamp(0.5 - d / max(fwidth(d), 0.0001), 0.0, 1.0);
}"""
static var _behind := {}     # [card's size, frame's width, where the picture begins] -> material: the cards share them

static func _behind_frame(b: Button, tr: TextureRect) -> void:
	var s := b.get_theme_stylebox({BaseButton.DRAW_PRESSED: "pressed", BaseButton.DRAW_HOVER: "hover", BaseButton.DRAW_HOVER_PRESSED: "hover_pressed"}.get(b.get_draw_mode(), "normal")) as StyleBoxFlat
	if s == null:
		return
	var rim := float(s.border_width_top)
	var off: Vector2 = tr.get_parent().position + tr.position
	var what := [b.size, rim, off]
	if not _behind.has(what):
		if _behind.size() > 40:   # (a window being pulled to another size)
			_behind.clear()
		var m := ShaderMaterial.new()
		m.shader = Shader.new() if _behind.is_empty() else _behind.values()[0].shader
		if _behind.is_empty():
			m.shader.code = BEHIND_FRAME
		m.set_shader_parameter("card", b.size)
		m.set_shader_parameter("rim", rim)
		m.set_shader_parameter("off", off)
		m.set_shader_parameter("bend", maxf(s.corner_radius_top_left - rim, 0.0))
		_behind[what] = m
	tr.material = _behind[what]


func _on_thumb(key: String, tex: Texture2D) -> void:
	for tr in _cards.get(key, []):
		if is_instance_valid(tr):
			tr.texture = tex


func _pick(slot: String, value, pic: Texture2D = null) -> void:
	# (only that piece changes; a piece for another body is a full outfit swap: its outfit's other pieces come with it)
	outfits[team] = Characters.with_body(outfits[team], slot, str(value), team)
	_say_random()   # (no line saying what a FULL OUTFIT SWAP brought: Ted, Dec 10, "remove the 'Full outfit swap: that...' line")
	_pic = pic
	_sync()
	_apply()


func _wear(o: Dictionary, pic: Texture2D = null) -> void:
	_unqueue_looks()   # (the looks the mouse passed over: this one now comes first)
	outfits[team] = o.duplicate()
	_say_random()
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
		if p["team"] == team and Characters.own_outfit(p["outfit"], team) == outfits[team]:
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


# The daily backups of the saved looks (look_backups.gd), newest first, in the Restore... menu.
func _list_backups(menu: PopupMenu) -> void:
	menu.clear()
	var all := LookBackups.list()
	if all.is_empty():
		menu.add_item("No backups yet")
		menu.set_item_disabled(0, true)
		return
	for i in all.size():
		var b: Dictionary = all[i]
		var have: int = LookBackups.restore(b["path"], presets)[1]
		menu.add_item("%s  (%d look%s%s)" % [b["day"], b["count"], "" if b["count"] == 1 else "s",
				", all here now" if have == 0 else ", %d not here" % have], i)
		menu.set_item_metadata(i, b["path"])


# A backup's looks back beside yours (nothing of yours is replaced or removed).
func restore_backup(path: String) -> int:
	var r := LookBackups.restore(path, presets)
	presets = r[0]
	var n: int = r[1]
	_note.text = ("Brought back %d look%s from that backup." % [n, "" if n == 1 else "s"]) if n > 0 else "Every look in that backup is already here."
	if n > 0:
		_apply()
		_fill_tab()
	return n


func _delete_preset(n: String) -> void:
	presets = presets.filter(func(p): return not (p["team"] == team and p["name"] == n))
	_note.text = "Deleted that look."
	_apply()
	_fill_tab()


# The big preview (the Wardrobe's, and the shrine's: Sara, Dec 7, asked for "the same larger image" there): a character
# in a world of its own. It turns only when you drag it (Ted, Nov 24: "I'd like to control where I'm looking"):
# left/right turns the character, down looks from higher (as far as straight down on it), up from lower. The wheel
# zooms in on whatever is under the cursor, and back out to the whole body (Dec 23).
class Preview extends SubViewportContainer:
	const Chars = preload("res://scripts/characters.gd")
	const BodyBuilder = preload("res://scripts/body_builder.gd")
	const HOME := Vector3(0, 1.05, 0)   # what the whole-body view looks at
	const TILT := 0.15                  # ...from this much above level (radians)
	const LOWEST := -0.35
	const NEAREST := 0.5                # metres from the camera to what it looks at
	const FURTHEST := 5.5
	const NOTCH := 0.84                 # one notch of the wheel: this much of the distance is left
	const DRAG := Vector2(0.012, 0.006)   # radians a pixel: right turns it to the right, down looks from higher
	const EASE := 14.0                  # how quickly the picture follows the wheel (per second)
	# The body's trunk with its arms, for the camera to stay out of: a column this wide, up to `_top`. Wings and tails
	# reach past it.
	const COLUMN := 0.42
	const ROOM := 0.12                  # ...and this far outside it
	var model: Node3D
	var _next: Node3D       # the look being built to replace it
	var _view: SubViewport
	var _stage: Node3D
	var _cam: Camera3D
	var _shown := ""
	var _stand: TextureRect   # the look's picture, on show the moment it is clicked until its body is ready (Dec 10)
	var spares := true        # false: no spare body of each look shown built behind it (the Wardrobe: body_builder.gd)
	# The view asked for, and the one on show, which eases to it. The aim is in the character's own space, so what you
	# zoomed in on stays in the middle while you turn it.
	var _yaw := 0.0
	var _pitch := TILT
	var _dist := 4.1        # from the camera to the aim
	var _aim := HOME
	var _yaw_on := 0.0
	var _pitch_on := TILT
	var _dist_on := 4.1
	var _aim_on := HOME
	var _whole := 4.1       # the distance of the whole-body view
	var _out := 4.1         # zooming out, the aim is home again here (where zooming in began)
	var _dragging := false
	var _points := PackedVector3Array()   # points all over the character, in its own space (_find_points)...
	var _points_of := 0     # ...of this model...
	var _top := 1.78        # ...and how high the middle of it goes: a head, a hat, horns
	var _look_again := 0    # frames until a new body is checked for being where we're looking
	var _reset: Button      # "Reset view", there while the view is any other

	func _init() -> void:
		stretch = true
		mouse_default_cursor_shape = Control.CURSOR_DRAG
		tooltip_text = "Drag sideways to turn the character, down for a bird's-eye view, up to look from below.\nThe wheel zooms in on what's under the cursor, and back out to the whole body."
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
		preload("res://scripts/graphics.gd").close_holes(env.environment)   # (a Radeon left holes in what stands here)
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
		_reset = Button.new()
		_reset.text = "Reset view"
		_reset.tooltip_text = "Back to the whole body, from the front"
		_reset.focus_mode = Control.FOCUS_NONE
		_reset.mouse_filter = Control.MOUSE_FILTER_PASS   # (the wheel still zooms over it)
		_reset.mouse_default_cursor_shape = Control.CURSOR_ARROW
		_reset.add_theme_font_size_override("font_size", 13)
		_reset.modulate = Color(1, 1, 1, 0.75)
		_reset.visible = false
		_reset.pressed.connect(reset_view)
		add_child(_reset)
		_reset.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 6)
		_reset.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_reset.grow_vertical = Control.GROW_DIRECTION_BEGIN
		set_process(false)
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
		_next.set("wings_open", true)   # (Ted, Dec 20: demons' wings out and open here, "so you can see what they're supposed to look like")
		_stage.add_child(_next)
		_next.rotation.y = _yaw_on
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
		return t != null and t.get_width() > 8 \
				and _aim.distance_to(HOME) < 0.25 and _pitch < 0.6   # (not a blank one still being drawn, nor zoomed in or seen from above: it's the whole body from the front)

	func _show_next(m: Node3D) -> void:
		if m != _next:
			return
		if is_instance_valid(model):
			model.queue_free()
		model = m
		_next = null
		model.visible = true
		model.rotation.y = _yaw_on
		_stand.visible = false
		_look_again = 3   # (the view is kept, but not on a wing or a hat this one hasn't got: checked once it is posed)
		set_process(true)

	# The picture about where the body will stand: its height about the body's, its middle on the body's.
	func _place_stand() -> void:
		var vs := Vector2(_view.size)
		if vs.y < 2.0:
			return
		var mid := Vector3(0, 1.0, 0)
		var h := vs.y * clampf(0.8 * 4.1 / maxf(-(_cam.transform.affine_inverse() * mid).z, 0.1), 0.3, 6.0)
		_stand.size = Vector2(h * 0.8, h)
		_stand.position = (_cam.unproject_position(mid) if _cam.is_inside_tree() else vs * 0.5) - _stand.size * 0.5

	# How far the camera stands for the whole body (the wheel still zooms from there).
	func set_distance(d: float) -> void:
		_whole = d
		_out = d
		_dist = d
		_dist_on = d
		_place_camera()

	# Back to the whole body, from the front.
	func reset_view() -> void:
		_yaw_on = wrapf(_yaw_on, -PI, PI)   # (the short way round)
		_yaw = 0.0
		_pitch = TILT
		_dist = _whole
		_aim = HOME
		_out = _whole
		_changed()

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
			elif mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				var by := mb.factor if mb.factor > 0.0 else 1.0   # (a smooth wheel sends parts of a notch)
				_zoom(by if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -by, mb.position)
		elif event is InputEventMouseMotion and _dragging:
			var mm: InputEventMouseMotion = event
			_yaw_on += mm.relative.x * DRAG.x
			_pitch_on = clampf(_pitch_on + mm.relative.y * DRAG.y, LOWEST, PI / 2)
			_yaw = _yaw_on   # (turning isn't eased, but for Reset view: a drag or the wheel stops that where it has got to)
			_pitch = _pitch_on
			_changed()

	func _changed() -> void:
		_reset.visible = absf(wrapf(_yaw, -PI, PI)) > 0.01 or absf(_pitch - TILT) > 0.01 or absf(_dist - _whole) > 0.01 or _aim.distance_to(HOME) > 0.01
		_show_view()
		set_process(true)

	func _process(delta: float) -> void:
		if _look_again > 0:
			_look_again -= 1
			if _look_again == 0 and _aim != HOME:
				_look_at_it()
		var s := 1.0 - exp(-EASE * delta)
		if absf(_dist - _dist_on) + _aim.distance_to(_aim_on) + absf(_yaw - _yaw_on) + absf(_pitch - _pitch_on) < 0.002:
			s = 1.0
			set_process(_look_again > 0)
		# (all by the same share: that keeps the spot under the cursor still on the way, too)
		_dist_on = lerpf(_dist_on, _dist, s)
		_aim_on = _aim_on.lerp(_aim, s)
		_yaw_on = lerpf(_yaw_on, _yaw, s)
		_pitch_on = lerpf(_pitch_on, _pitch, s)
		_show_view()

	func _show_view() -> void:
		if is_instance_valid(model):
			model.rotation.y = _yaw_on
		if is_instance_valid(_next):
			_next.rotation.y = _yaw_on
		_place_camera()
		if _stand.visible:
			_place_stand()

	# (its parents are all at the origin; the picture's up is worked out from the tilt, so straight down doesn't flip it)
	func _place_camera() -> void:
		var up := Vector3(0, cos(_pitch_on), sin(_pitch_on))
		var back := Vector3(0, sin(_pitch_on), -cos(_pitch_on))
		_cam.transform = Transform3D(Basis(Vector3.LEFT, up, back), _aim_on.rotated(Vector3.UP, _yaw_on) + back * _stands(_aim_on, _dist_on))

	# How far from this aim (the character's own space) the camera stands: `dist`, or more where that is inside the body
	# (the face you zoomed in on, seen from behind).
	func _stands(aim: Vector3, dist: float) -> float:
		return maxf(dist, _room(aim))

	# The way from an aim out of the body toward the camera, as it is turned now. Turning something at the end of a wing
	# round behind the body, the camera is out there before the body comes between them.
	func _room(aim: Vector3) -> float:
		var a := aim.rotated(Vector3.UP, _yaw_on)
		var r := COLUMN + ROOM
		var level := maxf(cos(_pitch_on), 0.0001)
		var side := absf(a.x)
		var out := (a.z + sqrt(maxf(r * r - side * side, 0.0))) / level * (1.0 - smoothstep(r, r + 0.25, side))
		var rise := sin(_pitch_on)
		if rise > 0.0001:
			out = minf(out, (_top + ROOM - a.y) / rise)   # (over the top of it)
		elif rise < -0.0001:
			out = minf(out, (a.y + ROOM) / -rise)   # (under the feet)
		return maxf(out, 0.0)

	# Zooming in, the camera and the aim both go toward the spot under the cursor by the same share, which leaves
	# everything on that line of sight where it is in the picture, however far off the spot is taken to be. Zooming out
	# goes back the way it came, wherever the cursor is: the aim is home again at `_out`.
	func _zoom(notches: float, at: Vector2) -> void:
		_yaw = _yaw_on
		_pitch = _pitch_on
		var from := _stands(_aim_on, _dist_on)   # (what is on show, which may still be on its way)
		var to := _stands(_aim, _dist) * pow(NOTCH, notches)
		if notches < 0.0:
			_dist = minf(to, FURTHEST)
			_aim = HOME + (_aim_on - HOME) * clampf((_out - _dist) / maxf(_out - from, 0.001), 0.0, 1.0)
		else:
			if _aim_on.distance_to(HOME) < 0.001:
				_out = maxf(from, _whole)
			to = maxf(to, minf(NEAREST, from))
			var spot := _spot(at)
			var near: Vector3 = spot[0]
			var wide: float = spot[1]
			var aim := func(d: float) -> Vector3:
				var k := d / from
				return near + (_aim_on - near) * k * lerpf(1.0, k, wide)
			if _room(aim.call(to)) > to:   # (as near as the body lets it)
				var clear := maxf(from, to)
				for i in 12:
					var mid := (to + clear) * 0.5
					if _room(aim.call(mid)) > mid:
						to = mid
					else:
						clear = mid
				to = clear
			_dist = to
			_aim = aim.call(to)
		_changed()

	# The spot of the character under the cursor (its own space), and how wide of it the cursor is: 0 on it, up to 1 well
	# off it, when it's the nearest part of the character, which then comes to the middle. It is the middle of what's
	# there, a head or a halo, not its near side, so that is what it turns about.
	func _spot(at: Vector2) -> Array:
		var half := tan(deg_to_rad(_cam.fov) * 0.5)
		var vs := Vector2(maxf(size.x, 1.0), maxf(size.y, 1.0))
		var ray := Vector3((at.x / vs.x * 2.0 - 1.0) * half * vs.x / vs.y, (1.0 - at.y / vs.y * 2.0) * half, -1.0).normalized()
		var dir := (_cam.transform.basis * ray).rotated(Vector3.UP, -_yaw_on)
		var eye := _cam.transform.origin.rotated(Vector3.UP, -_yaw_on)
		var best := INF
		var p := Vector3.INF
		var along := 0.0
		var line := []   # (how far along the points right on the line are)
		for q in _find_points():
			var t := (q - eye).dot(dir)
			if t < 0.05:
				continue
			var off := (eye + dir * t).distance_to(q)
			if off < 0.06:
				line.append(t)
			var score := t + off * 3.0 if off < 0.06 * t else 1000.0 + off / t   # (on the line: the nearest; else the least off it)
			if score < best:
				best = score
				p = q
				along = t
		if p == Vector3.INF:
			return [HOME, 0.0]   # (no body yet)
		var on := eye + dir * along
		var hit := 0.06 * along
		var wide := on.distance_to(p)
		if wide > hit:
			return [p + (on - p).limit_length(hit), clampf(wide / hit - 1.0, 0.0, 1.0)]
		var back: float = line.filter(func(t): return t < along + 0.35).reduce(func(a, b): return maxf(a, b), along)
		return [eye + dir * (along + back) * 0.5, 0.0]

	# A new body is on show where we had zoomed in: if there's nothing of it there, the nearest part of it.
	func _look_at_it() -> void:
		var near := Vector3.INF
		for q in _find_points():
			if q.distance_squared_to(_aim) < near.distance_squared_to(_aim):
				near = q
		if near != Vector3.INF:
			_aim = near + (_aim - near).limit_length(0.2 * _dist)
			_changed()

	# Points all over the character as it stands (its own space): some 2,000 of its meshes' own, carried by its bones. Read
	# back from the graphics card, so only once a body, when the wheel is first used on it.
	func _find_points() -> PackedVector3Array:
		if not is_instance_valid(model) or str(model.get("pending")) != "":
			return PackedVector3Array()
		if _points_of == model.get_instance_id():
			return _points
		_points_of = model.get_instance_id() if _look_again == 0 else 0   # (just put on: not posed yet, so not kept)
		_points = PackedVector3Array()
		var parts := model.find_children("*", "MeshInstance3D", true, false).filter(func(mi): return mi.visible and mi.mesh != null)
		var each := clampi(2400 / maxi(parts.size(), 1), 60, 400)
		var home := model.global_transform.affine_inverse()
		for mi: MeshInstance3D in parts:
			var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin != null else null
			var at := home * (sk.global_transform if sk != null else mi.global_transform)
			var poses: Array[Transform3D] = []
			if sk != null:
				for k in mi.skin.get_bind_count():
					var bone := mi.skin.get_bind_bone(k) if mi.skin.get_bind_bone(k) >= 0 else sk.find_bone(mi.skin.get_bind_name(k))
					poses.append(at * sk.get_bone_global_pose(maxi(bone, 0)) * mi.skin.get_bind_pose(k))
			for s in mi.mesh.get_surface_count():
				var a := mi.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				if v.is_empty():
					continue
				var bones = a[Mesh.ARRAY_BONES] if sk != null else null
				var weights = a[Mesh.ARRAY_WEIGHTS] if sk != null else null
				var n: int = bones.size() / v.size() if bones != null else 0
				for i in range(0, v.size(), maxi(v.size() * mi.mesh.get_surface_count() / each, 1)):
					if n == 0:
						_points.append(at * v[i])
						continue
					var p := Vector3.ZERO
					for j in range(i * n, i * n + n):
						if weights[j] > 0.0:
							p += (poses[bones[j]] * v[i]) * weights[j]
					_points.append(p)
		_top = 1.78
		for q in _points:
			if q.y > _top and Vector2(q.x, q.z).length() < 0.2:
				_top = q.y
		return _points
