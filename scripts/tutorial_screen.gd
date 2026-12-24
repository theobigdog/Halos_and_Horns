# The Tutorial (Ted, Dec 23: the skills and power-ups of each team, "for those who really want to know"): full screen, over
# whatever is open. The two teams are the tabs, under them the list of their cards, beside it the card itself
# (tutorial_card.gd); what is in the list and on the cards is tutorial_clips.gd's.
#   var s := TutorialScreen.open(hud_layer, "leap", {"skills": loadout, "voice": true}, outfits)
#   s.closed.connect(...)                        # Esc or Back: it is gone by itself
#   s.voice_changed.connect(func(on): ...)       # to be remembered
#   `start`: the skill or power-up to open at ("": the first page). "skills": {"angel": [2 ids], "demon": [2 ids]}, which say
#   what key is on each card; "team": whose tab to open when `start` doesn't say. `looks`: {"angel": outfit, "demon": outfit}
# It touches nothing of the round (it can be open during one) and doesn't mind the mouse: whoever opens it frees that.
# Only the card in view exists. Everything is laid out for a screen DESIGN big and drawn as many times bigger or smaller as
# fits (`k`), whatever the window and the interface's size in Settings, with letters as sharp as anywhere.
extends Control

const Card = preload("res://scripts/tutorial_card.gd")
const Clips = preload("res://scripts/tutorial_clips.gd")
const Skills = preload("res://scripts/skills.gd")
const TitleArt = preload("res://scripts/title_art.gd")

signal closed
signal voice_changed(on: bool)

const DESIGN := Vector2(1358, 766)
const EDGE := 14.0
const LIST := 356.0
const ARROW := 72.0
const GAP := 14.0
const CARD_X := 24.0 + LIST + GAP + ARROW + GAP   # where the card stands
const ROW := 34.0
const FLIPPING := 0.22                           # cards going by faster than this aren't played, only the one it stops at
const COLORS := {
	"angel": {"back": Color(0.028, 0.045, 0.1), "glow": Color(0.24, 0.38, 0.72), "panel": Color(0.06, 0.075, 0.145), "main": Color(1.0, 0.82, 0.4),
			"on": Color(0.13, 0.22, 0.47), "lit": Color(1.0, 0.86, 0.5),
			"head": Color(0.62, 0.74, 1.0), "name": "Angels"},
	"demon": {"back": Color(0.065, 0.02, 0.028), "glow": Color(0.62, 0.13, 0.05), "panel": Color(0.105, 0.045, 0.052), "main": Color(1.0, 0.42, 0.2),
			"on": Color(0.42, 0.07, 0.06), "lit": Color(1.0, 0.8, 0.58),
			"head": Color(0.86, 0.7, 0.68), "name": "Demons"},
}

var id := ""
var team := "angel"
var skills := {}                         # the player's two of each team
var looks := {}
var voice_on := true
var k := 1.0
var card: Control
var _at := Vector2.ZERO                  # the top left corner of it all
var _all: Control                        # everything but the backdrop, made again when the window's size changes
var _list: Control
var _tabs := {}                          # team -> its Button
var _rows := {}                          # id -> its Button in the list
var _arrows := []                        # the Previous and Next buttons
var _been := {}                          # team -> the card last looked at
var _moved := -1.0                       # when the last card was turned to (seconds)
var _wait := -1.0                        # seconds until the card is made


static func open(on: Node, start := "", settings := {}, wear := {}) -> Control:
	var s := new()
	s.skills = settings.get("skills", {})
	s.voice_on = settings.get("voice", true)
	s.looks = wear
	s.team = settings.get("team", "angel")
	var at: String = Skills.SKILLS.get(start, {}).get("part_of", start)
	if Clips.has(at):
		s.team = Clips.team(at)
		s.id = at
	else:
		s.id = "round_" + s.team
	on.add_child(s)
	return s


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	get_viewport().gui_release_focus()   # (Enter must not press the menu's button underneath)
	resized.connect(_fit)
	_fit()


func close() -> void:
	closed.emit()
	queue_free()


func _pages() -> Array:
	var out := []
	for g in Clips.groups(team):
		out.append_array(g[1])
	return out


# ---------------------------------------------------------------- getting about

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or not is_visible_in_tree() or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return
	match event.keycode if event.keycode != KEY_NONE else event.physical_keycode:
		KEY_ESCAPE:
			if event.echo:
				return
			get_viewport().set_input_as_handled()
			close()
		KEY_LEFT, KEY_UP:
			get_viewport().set_input_as_handled()
			step(-1)
		KEY_RIGHT, KEY_DOWN:
			get_viewport().set_input_as_handled()
			step(1)


func step(by: int) -> void:
	var pages := _pages()
	var to := pages.find(id) + by
	if to >= 0 and to < pages.size():
		go(pages[to])


func go(to: String) -> void:
	if to == id and card != null:
		return
	id = to
	var now := Time.get_ticks_msec() / 1000.0
	_drop_card()
	_wait = FLIPPING if _moved >= 0.0 and now - _moved < FLIPPING else 0.0
	_moved = now
	_show_place()
	if _wait == 0.0:
		_make_card()


func turn_to(which: String) -> void:
	if which == team:
		return
	_been[team] = id
	team = which
	_build()
	go(_been.get(team, "round_" + team))


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_make_card()


# ---------------------------------------------------------------- the card

func _drop_card() -> void:
	if card != null:
		card.queue_free()
		card.visible = false
		card = null


func _make_card() -> void:
	_wait = -1.0
	_drop_card()
	card = Card.new(id)
	card.k = k
	card.looks = looks
	card.voice_on = voice_on
	card.slot = Array(skills.get(team, Skills.DEFAULTS[team])).find(id) + 1
	card.position = (_at + Vector2(CARD_X, EDGE) * k).round()
	card.voice_switched.connect(func(on: bool):
		voice_on = on
		voice_changed.emit(on))
	# (Letters come in whole sizes, so at some scales the card is a little taller than drawn up: then it moves up a bit.)
	var made := card
	made.resized.connect(func(): made.position.y = roundf(minf(_at.y + EDGE * k, (size.y - made.size.y) / 2.0)))
	_all.add_child(card)


# ---------------------------------------------------------------- laying it out

func _fit() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var fits := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	var at := (size - DESIGN * fits) / 2.0
	if _all != null and absf(fits - k) < 0.002 and at.distance_to(_at) < 1.0:
		return
	k = fits
	_at = at
	_build()
	_make_card()


func _build() -> void:
	_drop_card()
	if _all != null:
		_all.queue_free()
		_all.visible = false
	_rows.clear()
	_tabs.clear()
	_arrows.clear()
	_all = Control.new()
	_all.set_anchors_preset(Control.PRESET_FULL_RECT)
	_all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_all.theme = Card.theme_at(k)
	add_child(_all)
	queue_redraw()
	var tall := DESIGN.y - EDGE * 2.0
	for i in 2:
		_make_tab(["angel", "demon"][i], Rect2(24.0 + i * (LIST / 2.0 + 4.0), EDGE, LIST / 2.0 - 4.0, 82.0))
	_make_list(Rect2(24.0, EDGE + 92.0, LIST, tall - 92.0 - 54.0))
	var back := _button(Rect2(24.0, EDGE + tall - 44.0, LIST, 44.0), close)
	back.text = "Back"
	_make_arrow(-1, Rect2(24.0 + LIST + GAP, EDGE + 124.0, ARROW, 200.0))
	_make_arrow(1, Rect2(CARD_X + Card.CLIP.x + Card.SIDE * 2.0 + GAP, EDGE + 124.0, ARROW, 200.0))
	_show_place()


func _put(c: Control, where: Rect2) -> void:
	_all.add_child(c)
	c.position = (_at + where.position * k).round()
	c.size = (where.size * k).round()


func _button(where: Rect2, does: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(does)
	_put(b, where)
	return b


func _box(bg: Color, edge := Color.TRANSPARENT, wide := 0.0, round_by := 11.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(ceili(wide * k))
	sb.set_corner_radius_all(roundi(round_by * k))
	return sb


func _dress(b: Button, normal: StyleBox, hover: StyleBox) -> void:
	for state in ["normal", "disabled"]:
		b.add_theme_stylebox_override(state, normal)
	for state in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, hover)


# One team's tab: its sign and its name, in its own colors (faint while the other's is open).
func _make_tab(which: String, where: Rect2) -> void:
	var c: Dictionary = COLORS[which]
	var on := which == team
	var b := _button(where, turn_to.bind(which))
	var lit := _box(c["on"], c["main"], 2.5, 14.0)
	lit.shadow_color = Color(c["main"], 0.28)
	lit.shadow_size = roundi(12 * k)
	_dress(b, lit if on else _box(Color(c["panel"], 0.9), Color(c["main"], 0.25), 1.5, 14.0), lit if on else _box(Color(c["on"], 0.75), Color(c["main"], 0.7), 2.0, 14.0))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", roundi(8 * k))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.modulate.a = 1.0 if on else 0.75
	b.add_child(row)
	var sign := Clips.icon("team_" + which)
	sign.custom_minimum_size = Vector2(46, 46) * k
	sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(sign)
	row.add_child(_word(c["name"], 26, c["lit"] if on else c["main"], TitleArt.logo_font()))
	_tabs[which] = b


func _word(text: String, px: float, color: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", Card.letters(px, k))
	l.add_theme_color_override("font_color", color)
	if font != null:
		l.add_theme_font_override("font", font)
	return l


func _make_list(where: Rect2) -> void:
	var c: Dictionary = COLORS[team]
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _box(Color(c["panel"], 0.92), Color(c["main"], 0.3), 1.5, 16.0))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(panel, where)
	# (Placed one by one: a container rounds each of the 17 up, and at the biggest interface that is a row too many.)
	var y := 7.0
	for g in Clips.groups(team):
		if g[0] != "":
			var head := _word(g[0], 14, c["head"])
			head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			_in_list(head, y, 27.0, panel)
			y += 28.0
		for page in g[1]:
			_in_list(_make_row(page), y, ROW, panel)
			y += ROW + 1.0


func _in_list(c: Control, y: float, high: float, panel: Control) -> void:
	panel.add_child(c)       # (first: only then does it know its letters' size, and it won't be smaller than those)
	c.position = (Vector2(10.0, y) * k).round()
	c.size = Vector2((LIST - 20.0) * k, roundf((y + high) * k) - c.position.y)


func _make_row(page: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(go.bind(page))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8 * k
	row.add_theme_constant_override("separation", roundi(10 * k))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var icon := Clips.icon(page) if not Clips.is_rest(page) else Control.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.custom_minimum_size = Vector2(31, 31) * k
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var name_label := _word(Clips.label(page), 17, TitleArt.IVORY)
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_label)
	b.set_meta("name", name_label)
	_rows[page] = b
	return b


# Previous and Next: a tall button at each side of the card.
func _make_arrow(by: int, where: Rect2) -> void:
	var c: Dictionary = COLORS[team]
	var b := _button(where, step.bind(by))
	_dress(b, _box(Color(c["panel"], 0.9), Color(c["main"], 0.35), 1.5, 14.0), _box(c["on"], c["main"], 2.0, 14.0))
	var sign := Control.new()
	sign.set_anchors_preset(Control.PRESET_FULL_RECT)
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign.draw.connect(func():
		var mid := sign.size / 2.0 - Vector2(0, 12 * k)
		sign.draw_polyline(PackedVector2Array([mid + Vector2(-8 * by, -19) * k, mid + Vector2(9 * by, 0) * k, mid + Vector2(-8 * by, 19) * k]), c["main"], 5.0 * k, true))
	b.add_child(sign)
	var says := _word("Previous" if by < 0 else "Next", 13, TitleArt.IVORY)
	says.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	says.offset_top = -48 * k
	says.offset_bottom = -22 * k
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(says)
	_arrows.append(b)


# The list and the arrows, for the card in view.
func _show_place() -> void:
	var c: Dictionary = COLORS[team]
	for page in _rows:
		var on: bool = page == id
		var here := _box(c["on"], Color(c["main"], 0.95), 1.5, 9.0)
		_dress(_rows[page], here if on else _box(Color.TRANSPARENT), here if on else _box(Color(c["on"], 0.55), Color.TRANSPARENT, 0.0, 9.0))
		_rows[page].get_meta("name").add_theme_color_override("font_color", c["lit"] if on else TitleArt.IVORY)
	var pages := _pages()
	for i in _arrows.size():
		var none: bool = id == (pages[0] if i == 0 else pages[-1])
		_arrows[i].disabled = none
		_arrows[i].modulate.a = 0.3 if none else 1.0


# ---------------------------------------------------------------- what is behind it

static var _soft: GradientTexture2D


# The team's own dark, with light from above for the angels and from below for the demons.
func _draw() -> void:
	var c: Dictionary = COLORS[team]
	draw_rect(Rect2(Vector2.ZERO, size), c["back"])
	if _soft == null:
		_soft = GradientTexture2D.new()
		_soft.gradient = Gradient.new()
		_soft.gradient.set_color(0, Color(1, 1, 1, 1))
		_soft.gradient.set_color(1, Color(1, 1, 1, 0))
		_soft.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
		_soft.width = 256
		_soft.height = 256
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
	var big := Vector2(size.x * 1.3, size.y * 1.5)
	var mid := Vector2(size.x * 0.5, 0.0 if team == "angel" else size.y)
	draw_texture_rect(_soft, Rect2(mid - big / 2.0, big), false, Color(c["glow"], 0.6))
