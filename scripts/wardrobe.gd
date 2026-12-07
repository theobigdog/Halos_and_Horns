# The wardrobe (Ted, Nov 20; reworked Dec 2): dress your angel and your demon a slot at a time and see it in a big
# preview you can turn. Ted, Dec 2: "can we make the preview much larger for both teams? Also, rather than drop-downs
# for the slots, I would prefer a tab for each slot, for each team, that, when selected would display all the
# options, with thumbnails", and saved looks as "a small, but still very identifiable, frozen image of the total
# outfit" picked for each team on its own. So: a tab per slot, each option a picture of you wearing it
# (outfit_thumbs.gd draws them); a Saved looks tab of pictures, no names to remember (they keep one inside).
# Ted, Dec 7: picking one piece on the Upper body tab put on a whole other character ("I want to be able to
# customize"). Now a piece changes only that piece. Pieces mix on one body (Characters.body_kind): the head says which,
# so the Upper and Lower body tabs grey out the pieces made for another body, and a head for another body (marked on
# its card) brings that body's own upper and lower with it.
extends PanelContainer

const Characters = preload("res://scripts/characters.gd")
const OutfitThumbs = preload("res://scripts/outfit_thumbs.gd")
const BlessingPreview = preload("res://scripts/blessing_preview.gd")
const SLOTS := [["crown", "Halo / Horns"], ["head", "Head"], ["upper", "Upper body"],
		["lower", "Lower body"], ["skin", "Skin"], ["trail", "Blessing / Flame"]]
const MAX_LOOKS := 60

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
		if s[0] in Characters.BODY_SLOTS:
			var bh := Label.new()
			bh.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bh.custom_minimum_size.x = 600
			bh.modulate = Color(1, 1, 1, 0.7)
			box.add_child(bh)
			_hints[s[0]] = bh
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
	if body:
		_hints[slot].text = ("Heads for %s first. The ones after them are on another body: picking one puts on that body's own upper and lower too." % own_body) \
				if slot == "head" else ("Pieces made for %s, which your head is on. Pieces for other bodies are greyed: pick a head for that body first (Head tab)." % own_body)
	var later := []   # (on another body: after the rest, from a new row)
	for o in Characters.options(slot, team):
		var fits := not body or Characters.body_kind(str(o[0])) == kind
		if fits:
			_option_card(grid, slot, o, cur, true)
		else:
			later.append(o)
	if later.is_empty():
		return
	var gap := grid.get_child_count() % grid.columns
	if gap != 0:
		for i in grid.columns - gap:
			grid.add_child(Control.new())
	for o in later:
		_option_card(grid, slot, o, cur, false)


# One option's card: a picture of you wearing it. `fits` false: made for another body (a head brings that body with
# it, marked; an upper or lower piece is greyed and can't be picked).
func _option_card(grid: GridContainer, slot: String, o: Array, cur: Dictionary, fits: bool) -> void:
	var wear := Characters.with_body(cur, slot, str(o[0]), team) if slot in Characters.BODY_SLOTS else cur.duplicate()
	wear[slot] = o[0]
	var tex: Texture2D
	var live: SubViewport = null
	var frame := "head" if slot in ["crown", "head"] else "body"
	if slot == "trail" and team == "angel":
		live = BlessingPreview.new(o[0])   # (the real throw, flying across its card)
		tex = live.get_texture()
	elif slot == "trail":
		tex = OutfitThumbs.swatch(Characters.trail_color(team, wear), true)
	else:
		tex = _thumb(wear, frame)
	var value = o[0]
	var on: bool = cur.get(slot) == o[0] or (slot in ["upper", "lower"] and Characters.body_piece(str(cur.get(slot))) == Characters.body_piece(str(o[0])))
	var card := _card(grid, tex, o[1], on, func(): _pick(slot, value), OutfitThumbs.key(team, wear, frame))
	if live:
		card.add_child(live)
	if fits:
		return
	var other := Characters.body_label(Characters.body_kind(str(o[0])))
	if slot == "head":
		card.tooltip_text = "%s\nOn %s: picking this head puts on that body's own upper and lower too (pieces only mix on one body)." % [o[1], other]
		var tag := Label.new()
		tag.text = "+ its body"
		tag.add_theme_font_size_override("font_size", 12)
		tag.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.position = Vector2(8, 4)
		card.add_child(tag)
	else:
		card.disabled = true
		card.add_theme_stylebox_override("disabled", card.get_theme_stylebox("normal"))
		card.modulate = Color(1, 1, 1, 0.38)
		card.tooltip_text = "%s\nMade for %s. Your head is on %s: pick a head for that body first (Head tab)." % [o[1], other, Characters.body_label(Characters.body_kind(str(cur["head"])))]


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
	# (only that piece changes; a head for another body brings that body's own upper and lower)
	var was: Dictionary = outfits[team]
	outfits[team] = Characters.with_body(was, slot, str(value), team)
	var moved := Characters.BODY_SLOTS.filter(func(s): return s != slot and outfits[team][s] != was[s])
	_note.text = "" if moved.is_empty() else "That head is on %s, so its own %s came with it (pieces only mix on one body)." % [
			Characters.body_label(Characters.body_kind(str(value))), " and ".join(moved.map(func(s): return "upper body" if s == "upper" else ("lower body" if s == "lower" else s)))]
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
