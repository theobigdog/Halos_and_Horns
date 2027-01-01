# The Wardrobe (Ted, Nov 20; reworked Dec 2; on the menus' frame since Dec 28, menu_wardrobe.gd puts its page up): dress your angel and
# your demon a slot at a time and see it in a big figure you can turn. Ted, Dec 2: "can we make the preview much larger for both teams?
# Also, rather than drop-downs for the slots, I would prefer a tab for each slot, for each team, that, when selected would display all the
# options, with thumbnails", and saved looks as "a small, but still very identifiable, frozen image of the total
# outfit" picked for each team on its own. So: on the left the figure, in the middle what there is to look at (the sets, a slot, your saved
# looks, and the rest under "More..."), on the right each option as a picture of you wearing it (outfit_thumbs.gd draws them).
# Ted, Dec 7: picking one piece on the Upper body tab put on a whole other character ("I want to be able to
# customize"). Now a piece changes only that piece. Pieces mix on one body (Characters.body_kind): the head says which.
# Ted, Dec 8: "I haven't understood how the skin-slot selection process worked... if you click that one, the entire
# outfit changes", "FULL OUTFIT SWAP... in bold, glowing cyan", and the Upper and Lower body tabs shouldn't grey anything out. So on
# the Head, Upper and Lower body tabs: the pieces for your body first, then the others, each one for
# another body tagged FULL OUTFIT SWAP: picking it puts on that outfit (Characters.with_body). The Skin tab: the team's
# plain colours, then each listed outfit's own colour by its name ("natural", the head's own, lights that head's card).
# Ted, Dec 9 (notes 1 and 4): the cards took ~30 s to appear, and "thumbnails of single-slot swaps... just show the
# slot-item by itself... and just show full bodies if it will change the whole look". So a card that changes one piece
# shows that piece alone (a halo, a head, an upper or lower body), a FULL OUTFIT SWAP card shows the whole outfit it
# puts on, the Skin tab shows the colours themselves; all baked ahead of time (wardrobe_pieces.gd) and
# shown at once. Only saved looks are drawn while you play (started as the Wardrobe opens: OutfitThumbs.warm).
# Ted, Dec 10: the wording over the tabs was "too bulky/ugly", and a stock look took seconds to show: each look on the Saved looks tab
# is built ahead in the background, the one clicked jumps the builder's queue, and its picture stands in for the figure until its body
# is ready.
# Ted, Dec 17: rarity on the cards, sorted by tier then name (wardrobe_tiers.gd says how): the frame
# is the tier's colour and nothing else colours a card; a FULL OUTFIT SWAP card names its body in words.
# Ted, Dec 21: (1) a full set's effect written under the figure, only while every piece it needs is worn
# (SetBonuses.describe, the same text the HUD and Tab roster use); (2) a Sets tab for the
# built-in full sets, so Saved looks holds only your own looks (and the sets you add: "Add this set to my looks"), which
# is what the random look each round picks from; (4) a small "x2" on a card says how many of that item you own.
# Ted, Dec 31: (21) "all owned items should be at the top, sorted. The rest below, sorted" (_fill, _fill_skins, _fill_sets); (23) a locked
# card can be tried on: a click puts it on the figure here and nowhere else (`trying`), and more can be added to it, yours or not. Your own
# outfit stays as it was, nothing of it can be saved or worn until every piece is yours, and the button under the figure takes it off.
extends HBoxContainer

const Characters = preload("res://scripts/characters.gd")
const OutfitThumbs = preload("res://scripts/outfit_thumbs.gd")
const Facts = preload("res://scripts/menu_facts.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")
const Builder = preload("res://scripts/body_builder.gd")
const BlessingPreview = preload("res://scripts/blessing_preview.gd")
const Unlocks = preload("res://scripts/unlocks.gd")   # (unlocks, v0.13.0)
const Progress = preload("res://scripts/progress.gd")
const VoucherPanel = preload("res://scripts/voucher_panel.gd")   # (unlocks)
const LookBackups = preload("res://scripts/look_backups.gd")   # (saved looks kept safe: Dec 14)
const SkinCycle = preload("res://scripts/skin_cycle.gd")   # (moving skins: Dec 15)
const WardrobeTiers = preload("res://scripts/wardrobe_tiers.gd")   # (rarity frames and sorting: Dec 17)
const CardFrame = preload("res://scripts/card_frame.gd")
const SkinCard = preload("res://scripts/skin_card.gd")
const SetBonuses = preload("res://scripts/set_bonuses.gd")   # (the effect under the figure: Dec 21)
const Kit = preload("res://scripts/menu_kit.gd")
const SLOTS := [["crown", "Halo / Horns"], ["head", "Head"], ["upper", "Upper body"],
		["lower", "Lower body"], ["skin", "Skin"], ["trail", "Blessing / Flame"]]
const TABS := SLOTS + [["sets", "Sets"], ["looks", "Saved looks"]]   # (Sets: Ted, Dec 21)
const SETS_TAB := Facts.SETS_TAB
const LOOKS_TAB := 7
const ORDER := [SETS_TAB, 0, 1, 2, 3, 4, 5, LOOKS_TAB]   # as they stand from the top down
const MAX_LOOKS := 60
const SWAP_TEXT := "FULL OUTFIT SWAP"
const TRY := "\nClick to see how it looks on you."
const SWAP_CYAN := Color(0.3, 1.0, 1.0)
# In the drawing's pixels (menu_kit.gd): how wide the figure and the tabs' names are, how high a tab's cards.
const FIGURE := 580.0
const NAMES := 300.0
const CARD_WIDE := 180.0         # at least
const CARD_HIGH := {"sets": 270.0, "looks": 280.0, "skin": 250.0, "trail": 220.0}   # (the others 230)
const GAP := Vector2(18, 30)

signal moved                     # another team or tab (menu_wardrobe.gd remembers them)

var main
var team := "angel"
var tab := SETS_TAB              # the one it opens on
var outfits := {}                # being edited: {"angel": {...}, "demon": {...}}
var trying := {}                 # what the figure tries on, with something in it that isn't yours ({}: nothing, it wears your outfit)
var presets := []                # [{"name", "team", "outfit", "v"}], saved in settings (LookBackups.clean)
var thumbs                       # an OutfitThumbs (main's, or our own)
var figure: Preview              # the big one: the page's, which keeps it from one visit to the next, or our own
var room := Vector2.ZERO         # how much there is for all of it, in the drawing's pixels
var asks := Callable()           # what opens a window over it: "save", "look", "more", "restore" or "code" (menu_wardrobe.gd)
var about := {}                  # the saved look that window is about ("look")
var said := ""                   # the last thing it told you (tell)

var _side: PanelContainer        # round the figure: blue for the angel, red for the demon
var _team_buttons := {}
var _names := {}                 # tab -> its button
var _tabs: TabContainer          # (its own row of tabs is out of sight: the buttons turn it)
var _grids := {}                 # slot (or "looks") -> GridContainer
var _cards := {}                 # thumbnail key -> [TextureRect...] waiting for it
var _pic: Texture2D              # the clicked card's picture: the figure's place shows it until the body is ready
var _prebuilt := []              # [team, outfit] looks built ahead while the Saved looks tab is open (Dec 10)
var _called: Label               # under the figure: what it is...
var _pill: PanelContainer        # ...how rare...
var _aura_text: Label            # ...and what a full set does (empty unless every piece is on)
var _save: Button                # "Save this look", or for one that is saved "Name this look" or "Rename this look"
var _looks_say: Label            # over the saved looks: how many there are, and what one can do
var _add_set: Button             # under "More...": "Add it" (the set you're wearing)
var _columns := 4
var _card_wide := 0.0            # a card, in the screen's pixels


func _ready() -> void:
	name = "Wardrobe"
	if main == null:   # (by itself: a test, a tool)
		Kit.measure(get_viewport_rect().size, 1.0)
	if room == Vector2.ZERO:
		room = Vector2(minf(get_viewport_rect().size.x / Kit.u - 120.0, 2040.0), get_viewport_rect().size.y / Kit.u - 270.0)
	custom_minimum_size = Vector2(Kit.r(room.x), Kit.r(room.y))
	add_theme_constant_override("separation", roundi(Kit.r(24)))
	if thumbs == null:
		thumbs = OutfitThumbs.new()
		add_child(thumbs)
	thumbs.made.connect(_on_thumb)
	add_child(_figure_side())
	add_child(_names_side())
	add_child(Kit.fill(_cards_side()))


# Left: the figure, big; whose it is over it, what it is under it.
func _figure_side() -> Control:
	_side = PanelContainer.new()
	_side.custom_minimum_size.x = Kit.r(FIGURE)
	var all := Kit.col(8)
	_side.add_child(all)
	var stand := Control.new()
	stand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_child(Kit.tall(stand))
	if figure == null:
		figure = Preview.new()
		figure.spares = false   # (the builder free for the next look clicked; the one you close on is built then: main.gd)
		figure.set_distance(3.25)   # (a smaller place than it had: as big as it was)
	stand.add_child(figure)
	figure.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	figure.offset_top = Kit.r(12)   # (wings and horns go up behind the two buttons)
	figure.dress()
	var line := Kit.row(14)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.custom_minimum_size.y = Kit.f(30) * 1.5
	all.add_child(line)
	_called = Kit.label("", 30.0, Kit.CREAM, false, true)
	line.add_child(_called)
	_pill = WardrobeTiers.pill(0)
	line.add_child(_pill)
	# (Ted, Dec 21: the full set's effect, written only while every piece it needs is worn; the room is always kept)
	var lines := 2 if Kit.text < 1.25 else 3
	_aura_text = Kit.label("", 24.0, Kit.DIM, true)
	_aura_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aura_text.max_lines_visible = lines
	_aura_text.custom_minimum_size.y = ceilf(_aura_text.get_theme_font("font").get_height(Kit.f(24)) + _aura_text.get_theme_constant("line_spacing")) * lines
	all.add_child(_aura_text)
	_save = Kit.btn("Save this look", func(): _ask("save") if trying.is_empty() else stop_trying(), "go")
	_save.name = "SaveLook"
	_save.custom_minimum_size.y = Kit.r(56)
	all.add_child(_save)
	# (after the figure, so they get the click)
	var teams := Kit.row(20)
	teams.mouse_filter = Control.MOUSE_FILTER_IGNORE
	teams.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	teams.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_side.add_child(teams)
	for t in [["angel", "Angel"], ["demon", "Demon"]]:
		var b := Kit.btn(t[1], _set_team.bind(t[0]))
		b.name = "Team_" + t[0]
		b.set_meta("lit", "L" if t[0] == "angel" else "R")
		teams.add_child(b)
		_team_buttons[t[0]] = b
	return _side


# The middle: what there is to look at.
func _names_side() -> Control:
	var all := Kit.col(0)
	all.custom_minimum_size.x = Kit.r(NAMES)
	var top := Control.new()   # (room for the first one's horns)
	top.custom_minimum_size.y = Kit.r(26)
	all.add_child(top)
	for t in ORDER:
		var i: int = t
		_names[t] = Kit.btn(TABS[t][1], func(): _tabs.current_tab = i)
		_names[t].name = "Tab_" + TABS[t][0]
	_names["more"] = Kit.btn("More...", func(): _ask("more"), "mix", false, "A random look each round, a set for your looks, older looks, codes")
	var high := top.custom_minimum_size.y
	for b: Button in _names.values():
		_light(b, false)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = Kit.r(57)
		all.add_child(b)
		high += b.get_combined_minimum_size().y
	var gap := floorf(clampf((Kit.r(room.y) - high) / _names.size(), Kit.r(6), Kit.r(23)))
	all.add_theme_constant_override("separation", int(gap))
	top.custom_minimum_size.y -= gap
	return all


# Right: the cards, a page of them for every tab.
func _cards_side() -> Control:
	_tabs = TabContainer.new()
	_tabs.tabs_visible = false
	_tabs.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var p := Kit.panel(_tabs, "panel", Vector2(10, 6))
	for s in TABS:
		var box := Kit.col(18)
		var sc := Kit.scroll(box, "ward_" + s[0])
		_tabs.add_child(sc)
		_tabs.set_tab_title(_tabs.get_tab_count() - 1, s[1])
		if _card_wide == 0.0:
			var wide: float = Kit.r(room.x - FIGURE - NAMES - 48.0 - 20.0 - 26.0) - sc.get_v_scroll_bar().get_combined_minimum_size().x - 2.0
			var gap := roundf(Kit.r(GAP.x))
			_columns = clampi(int((wide + gap) / (Kit.r(CARD_WIDE) * lerpf(1.0, Kit.text, 0.5) + gap)), 2, 6)
			_card_wide = floorf((wide + gap) / _columns - gap)
		if s[0] == "looks":
			_looks_say = Kit.label("", 24.0, Kit.DIM, true)
			box.add_child(_looks_say)
		var grid := Kit.grid(_columns, GAP)
		box.add_child(grid)
		_grids[s[0]] = grid
	_tabs.current_tab = tab
	_tabs.tab_changed.connect(func(i):
		if outfits.is_empty():
			return   # (still being put up)
		tab = i
		moved.emit()
		_show_called()
		_fill_tab())
	return p


# Chosen (horns) or not.
static func _light(b: Kit.Btn, on: bool) -> void:
	Kit.dress(b, "on" if on else "mix", 11.0, Vector2(18, 9), 29.0)
	b.choose(on)


func _process(_delta: float) -> void:
	OutfitThumbs.pace(thumbs)


func open(current: Dictionary, saved: Array) -> void:
	outfits = current.duplicate(true)
	trying = {}
	presets = saved.duplicate(true)
	for p in presets:   # (your saved looks are the only pictures drawn here: started now, ready by the time you look)
		var r := str(p.get("team", ""))
		if r in ["angel", "demon"]:
			thumbs.warm(r, _saved(p, r))
	_set_team(team)


# Shut, whichever way: nothing more drawn or built in the background.
func leave() -> void:
	_unqueue_looks()
	if not trying.is_empty():   # (the page keeps its figure: your own outfit on it again)
		trying = {}
		figure.show_outfit(team, outfits[team])
	if thumbs != null:
		thumbs.drop_queue(true)


# A short message at the foot of the screen.
func tell(words: String) -> void:
	said = words
	if main != null:
		main.menus.say(words, 5.0 + words.length() * 0.03)


func _ask(what: String) -> void:
	if asks.is_valid():
		asks.call(what)
	elif what == "save":
		_save_preset()


func _set_team(t: String) -> void:
	_unqueue_looks()
	trying = {}
	team = t
	for k in _team_buttons:
		var b: Kit.Btn = _team_buttons[k]
		Kit.dress(b, "on" if k == t else "mix", 11.0, Vector2(20, 9))
		b.choose(k == t)
	_side.add_theme_stylebox_override("panel", Kit.box("panel_hv" if t == "angel" else "panel_hl", 20.0, Vector2(20, 24)))
	for of in [[0, "Halo", "Horns"], [5, "Blessing", "Flame"]]:
		_names[of[0]].text = of[1] if t == "angel" else of[2]
		_tabs.set_tab_title(of[0], _names[of[0]].text)
	moved.emit()
	_sync()


func _sync(clicked_look := false) -> void:
	figure.show_outfit(team, shown(), _pic)
	_pic = null
	_show_aura()
	_show_called()
	if clicked_look and _tabs.current_tab in [SETS_TAB, LOOKS_TAB] and _relight_looks():
		return   # (Dec 10: a look clicked only moves the horns; refilling the tab was ~50 ms of the click)
	_fill_tab()


# Under the figure (Ted, Dec 21): "if the player doesn't have all pieces equipped, nothing is written below them, and if
# they do have all the pieces currently equipped, it describes the effect". The words are set_bonuses.gd's own (the HUD's
# and the Tab roster's), for the outfit as you'd wear it (anything you don't own swapped, as in a round).
func _show_aura() -> void:
	var d := SetBonuses.describe(Characters.own_outfit(outfits[team], team) if trying.is_empty() else trying, team)
	_aura_text.text = "" if d.is_empty() else "Full set: %s%s" % [d[1], "" if SetBonuses.enabled() else " (off in your own rules)"]
	_aura_text.mouse_filter = Control.MOUSE_FILTER_IGNORE if d.is_empty() else Control.MOUSE_FILTER_PASS
	_aura_text.tooltip_text = "" if d.is_empty() else "Wearing every piece of this set gives your team this for the round (once, however many wear it)."


# What the figure has on: your outfit, or what it tries on.
func shown() -> Dictionary:
	return outfits[team] if trying.is_empty() else trying


# A locked card clicked: `o` on the figure only. Once all of it is yours it is an outfit like any other.
func _try_on(o: Dictionary, pic: Texture2D = null) -> void:
	_unqueue_looks()
	if all_mine(o):
		_wear(o, pic)
		return
	trying = o.duplicate()
	_pic = pic
	_sync(true)


# Is every part of this outfit yours?
func all_mine(o: Dictionary) -> bool:
	return Unlocks.all_unlocked() or (Unlocks.look_owned(o, team) and ["crown", "trail", "skin"].all(func(s):
		return Unlocks.owns(team, s, o.get(s, "")) or (s == "trail" and str(o.get(s, "")) == Characters.locked_trail(o, team))))


func stop_trying() -> void:
	if trying.is_empty():
		return
	trying = {}
	_sync(true)


# The parts of what it tries on that you don't have yet, in the tabs' words: "Head, Halo".
func _missing() -> String:
	var out := PackedStringArray()
	for i in SLOTS.size():
		var s: String = SLOTS[i][0]
		if not Unlocks.owns(team, s, trying.get(s, "")) and not (s == "trail" and str(trying.get(s, "")) == Characters.locked_trail(trying, team)):
			out.append(_names[i].text)
	return ", ".join(out) if not ["head", "upper", "lower"].all(func(s): return not Unlocks.owns(team, s, trying[s])) else "the whole outfit"


# What the figure is: the set you wear, else your own look, else the piece worn of the slot looked at.
func _show_called() -> void:
	if not trying.is_empty():
		_show_trying()
		return
	Kit.dress(_save, "go", 11.0, Vector2(18, 9))
	var kept := is_saved()
	var named := kept and LookBackups.called(worn_look()) != ""
	_save.text = "Rename this look" if named else "Name this look" if kept else "Save this look"
	_save.tooltip_text = "It's one of your saved looks. Give it %s name, or delete it." % ("another" if named else "a") if kept else "Keep what you're wearing as a look of its own (you'll find it here, in the lobby and at the shrine)"
	var what := _what_it_is()
	var most := _side.custom_minimum_size.x - Kit.r(40)
	_pill.visible = what[1] != WardrobeTiers.NONE
	if _pill.visible:
		WardrobeTiers.write_pill(_pill, what[1])
		most -= _pill.get_combined_minimum_size().x + Kit.r(14)
	var font := _called.get_theme_font("font")
	var size := _fit(font, what[0], most, Kit.f(30))
	if what.size() > 2 and size < Kit.f(30) * 0.65:   # (too small to read: without its kind then, the tab says that too)
		what[0] = what[2]
		size = _fit(font, what[0], most, Kit.f(30))
	_called.text = what[0]
	_called.add_theme_font_size_override("font_size", size)


func _show_trying() -> void:
	_save.text = "Take it off again"
	_save.tooltip_text = "Back to the outfit you wear. This one can't be worn or saved until all of it is yours."
	Kit.dress(_save, "hl", 11.0, Vector2(18, 9))
	_pill.visible = false
	if _aura_text.text == "":   # (here and not at the foot of the screen, where it would lie over the button)
		_aura_text.text = "Every level brings a voucher, and a voucher lets you pick one of three things to keep."
	_called.text = "Trying on. Not yours yet: " + _missing()
	_called.add_theme_font_size_override("font_size", _fit(_called.get_theme_font("font"), _called.text, _side.custom_minimum_size.x - Kit.r(40), Kit.f(30)))


# What the figure wears: its name, its tier (and a piece's name without what kind of thing it is).
func _what_it_is() -> Array:
	var o: Dictionary = outfits[team]
	for s in Characters.matching_sets(team):
		if str(s[1]["head"]) == str(o["head"]) and Unlocks.set_look(s[1], team, o) == o:
			return [s[0], WardrobeTiers.set_tier(team, Unlocks.clean_set(s[1], team))]
	for p in presets:
		if p.get("team") == team and LookBackups.called(p) != "" and _saved(p, team) == o:
			return [LookBackups.called(p), WardrobeTiers.NONE]
	if _tabs.current_tab < SLOTS.size():
		var slot: String = SLOTS[_tabs.current_tab][0]
		for e in Characters.options(slot, team):
			if e[0] == o.get(slot):
				return [e[1] if e[0] in ["none", "natural"] else VoucherPanel.named({"role": team, "kind": slot, "label": e[1]}), WardrobeTiers.option_tier(team, slot, e[0]), e[1]]
	return ["Your own mix", WardrobeTiers.NONE]


# The size of writing that fits (never bigger than `size`).
static func _fit(font: Font, words: String, wide: float, size: int) -> int:
	var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return size if w <= wide else maxi(floori(size * wide / w), 8)


# The Sets or Saved looks tab's cards as they are, the horns moved to the look you wear. False if the tab isn't filled.
func _relight_looks() -> bool:
	var any := false
	var grid: GridContainer = _grids["sets" if _tabs.current_tab == SETS_TAB else "looks"]
	for c in grid.get_children():
		if c is Button and c.has_meta("look"):
			any = true
			c.set_pressed_no_signal(c.get_meta("look") == shown())
			c.choose(c.button_pressed)
	return any


# The open tab's cards: a picture of each option (the piece alone, or the whole outfit it swaps to), the one you wear with horns.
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
	for t in ORDER:
		if _names[t].chosen != (t == idx):
			_light(_names[t], t == idx)
	var grid: GridContainer = _grids[slot]
	var had = null   # (somebody going through them with the keyboard stands on the same card again)
	var seen := false
	for c in grid.get_children():   # (the card you clicked is still busy sending its click: freeing it there and then
		if c is Button and c.has_focus():
			had = c.get_meta("value", c.get_meta("look", null))
			seen = c.has_focus(true)
		grid.remove_child(c)          #  crashed the game now and then, Dec 2; so out of the grid now, gone at the frame's end)
		c.queue_free()
	_fill(slot, grid)
	if had != null:
		for c in grid.get_children():
			if c is Button and c.get_meta("value", c.get_meta("look", null)) == had:
				c.grab_focus(not seen)
				break


func _fill(slot: String, grid: GridContainer) -> void:
	if slot == "sets":
		_fill_sets(grid)
		return
	if slot == "looks":
		_fill_looks(grid)
		return
	var cur := shown()
	var body := slot in Characters.BODY_SLOTS
	if slot == "skin":
		_fill_skins(grid, cur)
		return
	# [tier, name, option] in four groups, each from a new row: yours for the body you have on (and every halo, horns, blessing, flame of
	# yours), yours on another body (FULL OUTFIT SWAP), then the same two of what isn't yours yet
	var groups := [[], [], [], []]
	for o in Characters.options(slot, team):
		var fits := true
		if body:
			var on := cur.duplicate()
			on[slot] = o[0]
			fits = Characters.body_of(on) != ""
			if not fits and Unlocks.owns(team, slot, o[0]):   # (your starter set's pieces make room for it: nothing you lack comes along)
				fits = Unlocks.dress(cur, slot, str(o[0]), team) != Characters.with_body(cur, slot, str(o[0]), team)
		groups[(0 if Unlocks.owns(team, slot, o[0]) else 2) + (0 if fits else 1)].append([WardrobeTiers.option_tier(team, slot, o[0], fits), o[1], o])
	for i in groups.size():
		if groups[i].is_empty():
			continue
		_new_row(grid)
		for e in WardrobeTiers.sort(groups[i]):   # (Ted, Dec 17: highest tier first, then by name; a swap's rated by the outfit it puts on)
			_option_card(grid, slot, e[2], cur, i % 2 == 0, null, e[0])


# The rest of the grid's row left empty (what follows starts a new row).
func _new_row(grid: GridContainer) -> void:
	var gap := grid.get_child_count() % grid.columns
	if gap != 0:
		for i in grid.columns - gap:
			grid.add_child(Control.new())


# The Skin tab (Ted, Dec 8): the team's plain colours and each listed outfit's own colour by its name, then the
# owner-only set's; since Dec 17 all sorted by tier, then name. No "As Drawn" card: "natural" (the head's own colour,
# what old settings and other players still send) lights the card of the head you wear's own colour, or none if it hasn't one.
func _fill_skins(grid: GridContainer, cur: Dictionary) -> void:
	var own_hex := Characters.skin_hex_of(Characters.skin_card(Characters.OWN_SKIN + str(cur["head"]))).to_lower()
	var outfit_ids: Array = Characters.outfit_skins(team).map(func(s): return s[0])
	var plain: Array = Characters.SKINS.map(func(s): return s[0])
	# ("natural", the head's own colour, also lights the plain card it folds into: Characters.SKIN_TWINS)
	var folds := Characters.skin_card(Characters.OWN_SKIN + str(cur["head"]))
	var sorted := []
	var rest := []
	for o in Characters.options("skin", team):
		if str(o[0]) != "natural":
			(sorted if Unlocks.owns(team, "skin", o[0]) else rest).append([WardrobeTiers.option_tier(team, "skin", o[0]), o[1], o])
	var yours := sorted.size()
	sorted = WardrobeTiers.sort(sorted) + WardrobeTiers.sort(rest)
	for i in sorted.size():   # (Ted, Dec 17: by tier, then name; plain and outfit colours mixed)
		var e: Array = sorted[i]
		if i == yours:
			_new_row(grid)
		var o: Array = e[2]
		var id := str(o[0])
		var hex := Characters.skin_hex_of(id)
		var on: bool = cur.get("skin") == id or (cur.get("skin") == "natural" and ((id in outfit_ids and own_hex != "" and hex.to_lower() == own_hex) or id == folds))
		_option_card(grid, "skin", o, cur, true, on, e[0])
		var card: Button = grid.get_child(grid.get_child_count() - 1)
		card.tooltip_text = "%s%s\n%s" % [o[1], "\n" + WardrobeTiers.tier_name(e[0]) if e[0] != WardrobeTiers.NONE else "", ("Shifts slowly through its colors, the whole body at once" if SkinCycle.is_cycle(id) else "A plain color") if id in plain else ("" if not id in outfit_ids else "A skin color of its own" if Characters.SKIN_NAMES.has(id) else "An outfit's own skin color (%s)" % o[1])]
		if SkinCycle.is_cycle(id) and str(cur["head"]) in SkinCycle.STILL:
			card.tooltip_text += "\n(Not on this outfit: its own fur, scales or armor keep their colors.)"


# A locked card the figure tries on has the horns as well (lock_card took them off).
func _keep_lit(card: Button, on: bool) -> void:
	card.set_pressed_no_signal(on)
	card.choose(on)


# One option's card. A piece for your body (and any halo or horns): that piece alone. `fits` false: made for another
# body (marked FULL OUTFIT SWAP: picking it puts on that outfit), so the card shows that whole outfit. A skin: one
# plain head in it (wardrobe_pieces.gd SKIN_HEAD, skin_slot). The frame is `tier`'s colour (wardrobe_tiers.gd).
func _option_card(grid: GridContainer, slot: String, o: Array, cur: Dictionary, fits: bool, lit = null, tier := WardrobeTiers.NONE) -> void:
	var wear := Unlocks.dress(cur, slot, str(o[0]), team) if slot in Characters.BODY_SLOTS else cur.duplicate()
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
	elif slot == "skin" and Characters.SaraSet.accepts(slot, o[0], team):   # (only that set has this color: its own head)
		var own: String = Characters.SaraSet.tall_outfit(team)["head"] if Characters.SaraSet.has_tall(team) else Characters.SaraSet.NAME
		tex = thumbs.piece(team, "head", own)
		key = OutfitThumbs.piece_key(team, "head", own)
	elif slot == "skin" and SkinCycle.is_cycle(str(o[0])):   # (its color moves: so does its card's)
		var on := Pieces.skin_slot(str(cur["head"]))
		live = SkinCard.new(str(o[0]), thumbs.piece(team, on, o[0]))
		tex = live.get_texture()
		_cards[OutfitThumbs.piece_key(team, on, o[0])] = [live]   # (a picture still being made goes to it, not to the card)
	elif slot == "skin":
		var on := Pieces.skin_slot(str(cur["head"]))
		tex = thumbs.piece(team, on, o[0])
		key = OutfitThumbs.piece_key(team, on, o[0])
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
	if tier != WardrobeTiers.NONE:
		card.tooltip_text = "%s\n%s" % [o[1], WardrobeTiers.tier_name(tier)]
	if live:
		card.add_child(live)
	var item := Unlocks.item_for(team, slot, o[0])   # (Ted, Dec 21: "a little number in a corner of the thumbnail to show how many you have")
	var count := Unlocks.copies(item) if item != "" else 0   # (Dec 26: "how many of each thing I own": from the first one)
	var swap: Control = null
	if slot in Characters.BODY_SLOTS and not fits:
		swap = _swap_tag(WardrobeTiers.body_badge(Characters.body_kind(str(o[0]))))
		card.add_child(swap)
		swap.reset_size()   # (its letters are its own from here on)
	var down := Kit.r(14) + (swap.size.y if swap != null else 0.0)   # (the corner under the tag)
	var locked := Unlocks.card_locked(team, slot, o[0], wear)
	if count >= 1:
		var tag := WardrobeTiers.count_tag(count, down if swap != null else Kit.r(9))
		if locked:   # (yours, but not the rest of the outfit it comes with: beside the padlock)
			tag.offset_right -= Kit.r(46)
			tag.offset_left -= Kit.r(46)
		card.add_child(tag)
		_tip_count.call_deferred(card, count)   # (after the tooltip below is written)
	if locked:   # (unlocks: still listed, dimmed, a padlock; a click says how to get it)
		var to_try := wear if slot in Characters.BODY_SLOTS else Characters.with_body(cur, slot, str(o[0]), team)
		VoucherPanel.lock_card(card, func(_how): _try_on(to_try, whole_pic), Unlocks.how_to_get(team, slot, o[0]) + TRY, down)
		_keep_lit(card, on)
	if slot == "trail" and Characters.locked_trail(cur, team) != "":
		_lock_card(card, o[0] == Characters.locked_trail(cur, team))
	if not slot in Characters.BODY_SLOTS:
		return
	var k := Characters.body_kind(str(o[0]))
	var rarity := "\n%s%s" % [WardrobeTiers.tier_name(tier), "" if fits else " (the outfit it puts on)"] if tier != WardrobeTiers.NONE else ""
	var other := Characters.body_label(k)
	var piece := "head" if slot == "head" else ("upper body" if slot == "upper" else "lower body")
	if fits:
		var along := Characters.BODY_SLOTS.filter(func(s): return s != slot and wear[s] != cur[s]).map(func(s): return "head" if s == "head" else ("upper body" if s == "upper" else "lower body"))
		card.tooltip_text = "%s%s\nFor %s, like yours: picking it changes only your %s." % [o[1], rarity, other, piece] if along.is_empty() \
				else "%s%s\nFor %s: your starter set's %s comes with it." % [o[1], rarity, other, " and ".join(along)]
		return
	var comes := []
	for s in Characters.BODY_SLOTS:
		if s != slot and wear[s] != cur[s]:
			comes.append("head" if s == "head" else ("upper body" if s == "upper" else "lower body"))
	card.tooltip_text = "%s%s\nFULL OUTFIT SWAP: this %s is for %s, not yours, so picking it changes your whole outfit (its own %s come with it)." % [
			o[1], rarity, piece, other, " and ".join(comes) if not comes.is_empty() else "pieces"]
	var gap := Control.new()   # (the whole outfit drawn under the tag, not behind it)
	gap.custom_minimum_size.y = swap.size.y
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inside: Control = card.get_meta("inside")
	inside.add_child(gap)
	inside.move_child(gap, 0)


# The Blessing tab while an outfit with a blessing of its own is worn (Ted, Dec 11: the Veiled Warden always throws his
# orb, Characters.LOCKED_TRAILS): his card carries a small drawn padlock and "the Warden's own"; the others can't be picked.
func _lock_card(card: Button, mine: bool) -> void:
	if not mine:
		card.disabled = true
		card.modulate = Color(1, 1, 1, 0.38)
		card.tooltip_text += "\nLocked: the Veiled Warden always throws his own orb (take off his hood or robes to choose)."
		return
	card.tooltip_text += "\nThe Warden's own: his set always throws it."
	card.add_child(_tag("the Warden's own", Color(0.85, 0.92, 1.0), Color(0.45, 0.65, 1.0, 0.9), Color(0.03, 0.06, 0.16, 0.86), true))


# A small strip of words across the top of a card, with a padlock or without.
func _tag(words: String, ink: Color, rim: Color, back: Color, lock := false) -> PanelContainer:
	var tag := PanelContainer.new()
	tag.add_theme_stylebox_override("panel", _strip(rim, back))
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := Kit.row(6)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	tag.add_child(line)
	var most := _card_wide - Kit.r(36)
	if lock:
		line.add_child(VoucherPanel.padlock(20.0, ink))
		most -= Kit.r(26)
	var l := Kit.label(words, 20.0, ink, false, true)
	l.add_theme_font_size_override("font_size", _fit(l.get_theme_font("font"), words, most, Kit.f(20)))
	line.add_child(l)
	tag.position = Vector2(Kit.r(9), Kit.r(9))
	tag.custom_minimum_size.x = _card_wide - Kit.r(18)
	tag.reset_size()
	return tag


static func _strip(rim: Color, back: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = back
	sb.border_color = rim
	sb.set_border_width_all(maxi(roundi(Kit.r(1.5)), 1))
	sb.set_corner_radius_all(roundi(Kit.r(8)))
	sb.content_margin_left = Kit.r(6)
	sb.content_margin_right = Kit.r(6)
	sb.content_margin_top = Kit.r(2)
	sb.content_margin_bottom = Kit.r(3)
	return sb


# The FULL OUTFIT SWAP tag (Ted: "in bold, glowing cyan - that works well for me in minecraft on signs"): bold cyan
# letters with a dark edge and a soft cyan glow, on a dark strip, so it reads over any picture.
static var _swap_letters := {}   # size -> LabelSettings


func _swap_tag(body: String) -> Control:
	var bold: Font = Kit.TitleArt.font(Kit.TitleArt.UI_FONT_PATH)
	var size := _fit(bold, SWAP_TEXT, _card_wide - Kit.r(38), Kit.f(20))
	if not _swap_letters.has(size):
		var made := LabelSettings.new()
		made.font = FontVariation.new()
		made.font.base_font = bold
		made.font.variation_embolden = 0.5
		made.font_size = size
		made.font_color = SWAP_CYAN
		made.outline_size = maxi(roundi(size * 0.2), 2)
		made.outline_color = Color(0.0, 0.18, 0.22, 0.95)
		made.shadow_size = roundi(size * 0.7)
		made.shadow_color = Color(0.2, 0.95, 1.0, 0.45)
		made.shadow_offset = Vector2.ZERO
		_swap_letters[size] = made
	var strip := PanelContainer.new()
	var sb := _strip(Color(SWAP_CYAN, 0.85), Color(0.0, 0.07, 0.09, 0.82))
	sb.shadow_color = Color(SWAP_CYAN, 0.35)
	sb.shadow_size = roundi(Kit.r(5))
	strip.add_theme_stylebox_override("panel", sb)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := Kit.col(0)   # (Dec 17: which body, in words, where the card's colour used to say it)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(col)
	var l := Label.new()
	l.text = SWAP_TEXT
	l.label_settings = _swap_letters[size]
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(l)
	var b := Kit.label(body, 20.0, Color(0.85, 0.95, 0.97))
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(b)
	strip.position = Vector2(Kit.r(9), Kit.r(9))
	strip.custom_minimum_size.x = _card_wide - Kit.r(18)
	strip.reset_size()
	return strip


func _fill_looks(grid: GridContainer) -> void:
	var mine := 0
	for p in presets:
		if p.get("team") != team:
			continue
		mine += 1
		var o := _saved(p, team)
		var pname := LookBackups.called(p)   # (none: the picture alone)
		var card := _card(grid, _thumb(o, "body"), pname, o == outfits[team], func(): _wear(o, _thumb(o, "body")), OutfitThumbs.key(team, o, "body"))
		card.tooltip_text = ("Right-click: name or delete this look" if pname == "" else pname + "\nRight-click: rename or delete this look")
		card.add_child(_pencil(p, "Name or delete this look" if pname == "" else "Rename or delete this look"))
		_build_ahead(card, o)
		card.set_meta("look", o)
		card.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
				ask_about.call_deferred(p))   # (the card is still busy with this very click)
	_looks_say.text = "Click a look to wear it, its pencil to name or delete it. You have %d of %d." % [presets.size(), MAX_LOOKS]
	if mine == 0:
		var none := Kit.label("None yet. Put something on and press \"Save this look\".", 28.0, Kit.CREAM, true)
		none.custom_minimum_size.x = (_card_wide + Kit.r(GAP.x)) * _columns - Kit.r(GAP.x)
		grid.add_child(none)


# The little pencil in a saved look's corner: the window with its name.
func _pencil(p: Dictionary, tip: String) -> Button:
	var b := Kit.btn("", func(): ask_about.call_deferred(p), "mix", false, tip)
	b.name = "Pencil"
	b.focus_mode = Control.FOCUS_NONE   # (with the keyboard: the button under the figure)
	var s := Kit.r(46)
	b.custom_minimum_size = Vector2(s, s)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	b.offset_left = -s - Kit.r(8)
	b.offset_right = -Kit.r(8)
	b.offset_top = Kit.r(8)
	b.offset_bottom = s + Kit.r(8)
	var ink := Control.new()
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(ink)
	ink.draw.connect(func():
		ink.draw_set_transform(ink.size * 0.5, PI * 0.25, Vector2.ONE * ink.size.y / 46.0)   # (drawn upright, its point down, then leaned over)
		ink.draw_rect(Rect2(-4, -16, 8, 5), Color("ff9a8a"))
		ink.draw_rect(Rect2(-4, -10, 8, 17), Kit.GOLD)
		ink.draw_colored_polygon(PackedVector2Array([Vector2(-4, 8), Vector2(4, 8), Vector2(0, 16)]), Kit.CREAM))
	return b


# The Sets tab (Ted, Dec 21: "all of the current defaulted 'Saved looks' would move into the Sets tab"): the team's
# built-in full sets, as they were under Saved looks (locked ones dimmed with a padlock); the ones you've put in your
# looks carry a small "In my looks".
func _fill_sets(grid: GridContainer) -> void:
	var sets := []   # (Dec 17: rated by the set's own items, sorted by tier then name)
	var rest := []
	for m in Characters.matching_sets(team):
		var clean := Unlocks.clean_set(m[1], team)
		(sets if Unlocks.all_unlocked() or Unlocks.look_owned(clean, team) else rest).append([WardrobeTiers.set_tier(team, clean), m[0], m])
	var yours := sets.size()
	sets = WardrobeTiers.sort(sets) + WardrobeTiers.sort(rest)
	for i in sets.size():
		if i == yours:   # (Ted, Dec 31: yours first)
			_new_row(grid)
		var e: Array = sets[i]
		var m: Array = e[2]
		var o := Unlocks.set_look(m[1], team, outfits[team])   # (as the shrine: Dec 26)
		var locked := not Unlocks.look_owned(o, team)
		var card := _card(grid, _thumb(o, "body"), m[0], o == shown(), func(): _wear(o, _thumb(o, "body")), OutfitThumbs.key(team, o, "body"), e[0])
		card.tooltip_text = "Matching set: " + m[0] + ("\n%s (its pieces on average)" % WardrobeTiers.tier_name(e[0]) if e[0] != WardrobeTiers.NONE else "")   # (the card says just the name: Ted, Dec 10)
		card.set_meta("look", o)
		card.set_meta("set_name", m[0])
		if locked:   # (unlocks)
			VoucherPanel.lock_card(card, func(_how): _try_on(o, _thumb(o, "body")), Unlocks.how_to_get(team, "head", o["head"]) + TRY)
			_keep_lit(card, o == shown())
			continue
		_build_ahead(card, o)
		if _in_looks(o):
			card.tooltip_text += "\nIn your Saved looks"
			card.add_child(_tag("In my looks", Color(0.75, 1.0, 0.78), Color(0.55, 0.95, 0.6, 0.85), Color(0.05, 0.08, 0.06, 0.86)))


# What a saved look puts on (Unlocks.saved_look), kept until you own something else: it takes 12 ms, and was asked of every look again for
# every set of yours (four seconds with a few looks, each time the Sets tab was filled).
static var _as_worn := {}
static var _owned_then := []
static func _saved(p: Dictionary, r: String) -> Dictionary:
	var d := Progress.data()
	var now := [Unlocks.all_unlocked(), d.get("all_items", false), d["owned"].size(), Characters.SaraSet.owned()]
	if now != _owned_then:
		_owned_then = now
		_as_worn.clear()
	var k := "%s %s %s" % [r, p.get("v", 1), p.get("outfit", {})]
	if not _as_worn.has(k):
		_as_worn[k] = Unlocks.saved_look(p, r)
	return _as_worn[k].duplicate()


# Is this set already one of your saved looks (the same head, upper, lower and halo or horns; its blessing or colour may differ)?
func _in_looks(o: Dictionary) -> bool:
	for p in presets:
		if p.get("team") != team:
			continue
		var s := _saved(p, team)
		if ["head", "upper", "lower", "crown"].all(func(k): return s.get(k) == o.get(k)):
			return true
	return false


# The set you're wearing, whole and all yours: [its name, its look], or [].
func _worn_set() -> Array:
	var o: Dictionary = outfits[team]
	for s in Characters.matching_sets(team):
		if str(s[1]["head"]) == str(o["head"]) and Unlocks.set_look(s[1], team, o) == o and Unlocks.look_owned(o, team):
			return [s[0], o]
	return []


func _add_set_to_looks() -> void:
	var s := _worn_set()
	if s.is_empty() or _in_looks(s[1]):
		return
	if presets.size() >= MAX_LOOKS:
		tell("That's %d looks, as many as fit. Delete one first: the pencil on its card in Saved looks." % MAX_LOOKS)
		return
	presets.append({"name": LookBackups.free_name(s[0], _taken()), "team": team, "outfit": (s[1] as Dictionary).duplicate(), "v": LookBackups.V})
	thumbs.warm(team, Characters.own_outfit(s[1], team))
	tell("Added %s to your saved looks." % s[0])
	_apply()
	_fill_tab()


# What is under "More...", in the window menu_wardrobe.gd opens for it. `again`: makes it anew after something changed.
func more(box: Control, again := Callable()) -> void:
	# (Ted, Dec 21: "randomly choose one for each round, rather than having to select one each round")
	var random := Kit.switch(_random_on(), func(on):
		_set_random(on)
		if again.is_valid():
			again.call())
	random.name = "Random"
	box.add_child(Kit.setting("A random look every round", _random_words(), random))
	# (Ted, Dec 21: the built-in full sets are out of Saved looks; one goes into your looks by choice)
	var s := _worn_set()
	var have := not s.is_empty() and _in_looks(s[1])
	_add_set = Kit.btn("Add it", func():
		_add_set_to_looks()
		if again.is_valid():
			again.call())
	_add_set.disabled = s.is_empty() or have
	box.add_child(Kit.setting("Add this set to my looks", "Put on a set of yours first." if s.is_empty() else "%s is one of them already." % s[0] if have
			else "%s, for the random look and the shrine." % s[0], _add_set))
	box.add_child(Kit.setting("Turn the figure back", "You can turn and zoom it with the mouse.", Kit.btn("Reset the view", figure.reset_view)))
	# (Dec 14: saved looks are backed up every day; this brings a day's back)
	box.add_child(Kit.setting("Bring back older looks", "Your looks are backed up every day, by themselves.", Kit.btn("Restore...", func(): _ask("restore"))))
	box.add_child(Kit.setting("Got a code?", "Some codes unlock an outfit.", Kit.btn("Redeem it", func(): _ask("code"))))


func _tip_count(card: Control, n: int) -> void:
	if is_instance_valid(card):
		card.tooltip_text += "\nYou have %d of these" % n


# "A random look every round" (main.gd picks: _pick_look), for the team shown: what it has to pick from.
func _random_words() -> String:
	if main == null:
		return ""
	var mine := presets.filter(func(p): return p.get("team") == team).size()
	var can: int = main.wearable_looks(team).size()
	if can == 0:
		return ("Your %s has no saved looks yet, so it wears what you have on." if mine == 0 else "You don't own every piece of any look your %s has, so it wears what you have on.") % team
	var words := "For your %s: %d saved look%s to pick from." % [team, can, "" if can == 1 else "s"]
	if can == 1:
		return words + " Save more to mix it up."
	return words + (" Doubles and looks with locked pieces are left out." if can < mine else " Never the same one twice running.")


func _random_on() -> bool:
	return main != null and main.shuffle_looks[team]


func _set_random(on: bool) -> void:
	if main == null:
		return
	main.shuffle_looks[team] = on
	main._save_settings()


# (picking something to wear while that is on: said, or it looks as if the pick was ignored)
func _say_random() -> void:
	tell("Your %s wears a random saved look each round, so this waits till you switch that off (under More...) or save it as a look." % team if _random_on() and main.wearable_looks(team).size() > 0 else "")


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
			if is_instance_valid(card) and card.is_hovered() and is_visible_in_tree() and team == t:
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
	var b := Kit.Btn.new()
	b.toggle_mode = true
	b.button_pressed = on
	var high: float = CARD_HIGH.get(_grids.find_key(grid), 230.0) * (1.0 + (Kit.text - 1.0) * 0.3)
	b.custom_minimum_size = Vector2(_card_wide, Kit.r(high * clampf(_card_wide / Kit.r(200), 1.0, 1.2)))
	WardrobeTiers.dress(b, tier)
	b.place_halo(Vector2(_card_wide * 0.5 / Kit.u, 0), Vector2(110, 40))
	b.set_meta("tier", tier)
	b.tooltip_text = label
	b.pressed.connect(act)
	WardrobeTiers.shade(b)
	var v := Kit.col(0)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, roundi(Kit.r(9)))
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	b.set_meta("inside", v)
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tr)
	CardFrame.behind(b, tr)
	if label != "":
		v.add_child(WardrobeTiers.card_name(label, _card_wide))
	if key != "":   # (a picture still being made: put in when it is)
		if not _cards.has(key):
			_cards[key] = []
		_cards[key].append(tr)
	grid.add_child(b)
	b.choose(on)
	return b


func _on_thumb(key: String, tex: Texture2D) -> void:
	for tr in _cards.get(key, []):
		if is_instance_valid(tr):
			tr.texture = tex


func _pick(slot: String, value, pic: Texture2D = null) -> void:
	# (only that piece changes; a piece for another body is a full outfit swap: its outfit's other pieces come with it)
	if not trying.is_empty():   # (added to what it tries on)
		_try_on(Unlocks.dress(trying, slot, str(value), team), pic)
		return
	outfits[team] = Unlocks.dress(outfits[team], slot, str(value), team)
	_say_random()   # (no line saying what a FULL OUTFIT SWAP brought: Ted, Dec 10, "remove the 'Full outfit swap: that...' line")
	_pic = pic
	_sync()
	_apply()


func _wear(o: Dictionary, pic: Texture2D = null) -> void:
	_unqueue_looks()   # (the looks the mouse passed over: this one now comes first)
	trying = {}
	outfits[team] = o.duplicate()
	_say_random()
	_pic = pic
	_sync(true)
	_apply()


func _apply() -> void:
	# (your own body, and everyone else's copy of it, change when the Wardrobe closes: main._wardrobe_shut. Dec 9:
	# every click rebuilt your body and made every other game build it too)
	if main:
		main.set_outfits(outfits, false)
		main.wardrobe_presets = presets
		main._save_settings()


# Is what you wear one of your saved looks already?
func is_saved() -> bool:
	return not worn_look().is_empty()


# The saved look you wear, or {}.
func worn_look() -> Dictionary:
	for p in presets:
		if p["team"] == team and _saved(p, team) == outfits[team]:
			return p
	return {}


# The names there are (two looks never have the same one in the file: look_backups.gd).
func _taken() -> Array:
	return presets.map(func(p): return p["name"])


# The window about one saved look: its name, or away with it.
func ask_about(p: Dictionary) -> void:
	about = {"name": p["name"], "team": p["team"], "outfit": p["outfit"].duplicate()}
	_ask("look")


# Which of yours that is (-1: none any more). By what it is and not by the thing itself: the page may have been made anew since.
func _which(look: Dictionary) -> int:
	for i in presets.size():
		if ["name", "team", "outfit"].all(func(k): return presets[i].get(k) == look.get(k)):
			return i
	return -1


# What you wear, kept as a look of its own, with a name or without.
func _save_preset(called := "") -> bool:
	if is_saved():
		tell("You've already got this look saved.")
		return false
	if presets.size() >= MAX_LOOKS:
		tell("That's %d looks, as many as fit. Delete one first: the pencil on its card in Saved looks." % MAX_LOOKS)
		return false
	presets.append({"name": LookBackups.free_name(called, _taken()), "team": team, "outfit": outfits[team].duplicate(), "v": LookBackups.V})
	tell("Saved. It's in Saved looks, in the lobby and at the shrine.")
	_apply()
	_show_called()
	_fill_tab()
	return true


# A backup's looks back beside yours (nothing of yours is replaced or removed).
func restore_backup(path: String) -> int:
	var r := LookBackups.restore(path, presets)
	presets = r[0]
	var n: int = r[1]
	tell(("Brought back %d look%s from that backup." % [n, "" if n == 1 else "s"]) if n > 0 else "Every look in that backup is already here.")
	if n > 0:
		_apply()
		_fill_tab()
	return n


# Another name for a saved look ("": none).
func name_look(look: Dictionary, to: String) -> void:
	var i := _which(look)
	if i < 0 or to.strip_edges() == LookBackups.called(presets[i]):
		return
	var names := _taken()
	names.remove_at(i)
	presets[i]["name"] = LookBackups.free_name(to, names)
	tell("It has no name now." if LookBackups.called(presets[i]) == "" else "It's called %s now." % presets[i]["name"])
	_apply()
	_show_called()
	_fill_tab()


func delete_look(look: Dictionary) -> void:
	var i := _which(look)
	if i < 0:
		return
	presets.remove_at(i)
	tell("Deleted that look. Today's backup still has it (More..., Restore...).")
	_apply()
	_show_called()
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
	const FOV := 38.0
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
	var _beyond := Vector2.ONE   # how much larger than its place the picture is (lie_on)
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
		Builder.FirstDraw.rests(_view)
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
		_cam.fov = FOV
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

	# Its button in the menus' look (their sizes, which change with the window: again for every page).
	func dress() -> void:
		Kit.dress(_reset, "dark", 10.0, Vector2(14, 6), 22.0)
		_reset.modulate = Color.WHITE
		_reset.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 0)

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
		var h := vs.y / _beyond.y * clampf(0.8 * 4.1 / maxf(-(_cam.transform.affine_inverse() * mid).z, 0.1), 0.3, 6.0)
		_stand.size = Vector2(h * 0.8, h)
		_stand.position = (_cam.unproject_position(mid) if _cam.is_inside_tree() else vs * 0.5) - _stand.size * 0.5

	# On this control, with room around it: wings that stretch now and then reach far out of the place a figure stands in, and were cut off
	# at its edge. The picture is `far` halves of the place's height wide to each side and high up and down; the figure stays as large as
	# it is with `far` 1. Only the place itself can be dragged. (Draw what is to stand before the wings after it.)
	func lie_on(place: Control, far: Vector2) -> void:
		if get_parent() != null:
			get_parent().remove_child(self)
		place.add_child(self)
		set_anchors_preset(Control.PRESET_TOP_LEFT)
		_cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(FOV) * 0.5) * far.y))
		var lay := func():
			if get_parent() != place or place.size.x < 1.0 or place.size.y < 1.0:
				return
			size = far * place.size.y
			position = (place.size - size) * 0.5
			_beyond = size / place.size
			_reset.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 0)
			_reset.position += position - Vector2(6, 6)
			if _stand.visible:
				_place_stand()
		place.resized.connect(lay)
		lay.call()

	func _has_point(at: Vector2) -> bool:
		return Rect2(size * (Vector2.ONE - Vector2.ONE / _beyond) * 0.5, size / _beyond).has_point(at)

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
