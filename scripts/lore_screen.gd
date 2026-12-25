# The Lore book (Ted, Dec 25): full screen over the main menu, an open book. On its left page a chapter's name and picture and
# what the two keepers have scribbled under it, on the right the chapter; the list of chapters stands beside it.
#   var s := LoreScreen.open(hud_layer)
#   s.closed.connect(...)          # Esc or Back: it is gone by itself
# Turning: the arrow keys, Page Up and Down, Home and End, the wheel, a click on a page, the buttons at its foot, the list.
# Words: lore_text.gd. Pictures: lore_art.gd. Nothing of this is loaded before it is opened for the first time.
# Laid out for a screen DESIGN big and drawn as many times bigger or smaller as fits (`k`), like the Tutorial's.
extends Control

const Story = preload("res://scripts/lore_text.gd")
const Art = preload("res://scripts/lore_art.gd")
const TitleArt = preload("res://scripts/title_art.gd")

signal closed

const DESIGN := Vector2(1358, 766)
const EDGE := 14.0
const LIST := Rect2(20, EDGE, 232, DESIGN.y - EDGE * 2.0)
const BOOK := Rect2(268, EDGE, 1076, DESIGN.y - EDGE * 2.0)
const COVER := 11.0                            # the cover's rim round the pages
const PAGE := Vector2((BOOK.size.x - COVER * 2.0) / 2.0, BOOK.size.y - COVER * 2.0)
const OUTER := 32.0                            # a page's margins: outside, at the spine, at the top
const INNER := 34.0
const TOP := 28.0
const FOOT := 50.0                             # kept free under the words, for the page's number and the buttons
const COLUMN := PAGE.x - OUTER - INNER
const LETTERS := 19.0                          # the words' size, and how small they may get to fit the page
const SMALLEST := 17.0
const TURN := 0.17                             # seconds for half a turn
const INK := Color(0.2, 0.115, 0.09)
const FAINT := Color(0.42, 0.29, 0.21)
const HANDS := {"angel": Color(0.13, 0.26, 0.52), "demon": Color(0.6, 0.12, 0.07)}

static var _last := 0                          # where the book was left (until the game is closed)

var at := 0                                    # the chapter in view; the one after the last is the blank page
var k := 1.0
var over: Array = []                           # chapters whose words didn't fit even at SMALLEST (for the test)
var letters_used := {}                         # chapter -> the size its words got
var _origin := Vector2.ZERO
var _all: Control
var _book: Control
var _left: Control
var _right: Control
var _rows: Array = []
var _turning: Tween
var _wheel_free := 0                           # (ms) the wheel turns one page at a time


static func open(on: Node, chapter := "") -> Control:
	var s := new()
	s.at = Story.index_of(chapter) if chapter != "" else _last
	s.at = clampi(s.at, 0, Story.CHAPTERS.size())
	on.add_child(s)
	return s


static func pages() -> int:
	return Story.CHAPTERS.size() + 1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	get_viewport().gui_release_focus()   # (Enter must not press the menu's button underneath)
	resized.connect(_fit)
	_fit()


func close() -> void:
	closed.emit()
	queue_free()


# ---------------------------------------------------------------- getting about

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or not is_visible_in_tree() or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return
	var key: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
	match key:
		KEY_ESCAPE:
			if not event.echo:
				close()
		KEY_LEFT, KEY_UP, KEY_PAGEUP:
			go(at - 1)
		KEY_RIGHT, KEY_DOWN, KEY_PAGEDOWN, KEY_SPACE:
			go(at + 1)
		KEY_HOME:
			go(0)
		KEY_END:
			go(pages() - 1)
		_:
			return
	get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var now := Time.get_ticks_msec()
		if now >= _wheel_free:
			_wheel_free = now + 250
			go(at + (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1))
		accept_event()


func go(to: int) -> void:
	if to == at or to < 0 or to >= pages():
		return
	_settle()
	var on := 1 if to > at else -1
	at = to
	_last = at
	_show_place()
	# The leaf that turns: its front is the page that was there, its back the page on the other side of it.
	var old_near := _right if on > 0 else _left
	var old_far := _left if on > 0 else _right
	_left = _make_page(0)
	_right = _make_page(1)
	var new_near := _right if on > 0 else _left
	var new_far := _left if on > 0 else _right
	_book.move_child(new_near, old_near.get_index())
	new_far.scale.x = 0.0
	_turning = create_tween()
	_turning.tween_property(old_near, "scale:x", 0.0, TURN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_turning.parallel().tween_property(old_near, "modulate", Color(0.72, 0.66, 0.6), TURN)
	_turning.tween_callback(old_near.queue_free)
	_turning.tween_property(new_far, "scale:x", 1.0, TURN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_turning.parallel().tween_property(new_far, "modulate", Color.WHITE, TURN).from(Color(0.72, 0.66, 0.6))
	_turning.tween_callback(old_far.queue_free)


# A turn still going on is over at once.
func _settle() -> void:
	if _turning != null and _turning.is_valid():
		_turning.kill()
	_turning = null
	for c in _book.get_children():
		if c != _left and c != _right:
			c.visible = false
			c.queue_free()
	for c in [_left, _right]:
		c.scale = Vector2.ONE
		c.modulate = Color.WHITE


# ---------------------------------------------------------------- laying it out

func _fit() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var fits := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	var where := (size - DESIGN * fits) / 2.0
	if _all != null and absf(fits - k) < 0.002 and where.distance_to(_origin) < 1.0:
		return
	k = fits
	_origin = where
	_build()


func _build() -> void:
	if _turning != null and _turning.is_valid():
		_turning.kill()
	_turning = null
	if _all != null:
		_all.queue_free()
		_all.visible = false
	_rows.clear()
	_all = Control.new()
	_all.set_anchors_preset(Control.PRESET_FULL_RECT)
	_all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_all)
	queue_redraw()
	_make_list()
	var cover := Panel.new()
	var sb := _box(Color(0.31, 0.1, 0.085), Color(0.86, 0.62, 0.28), 2.0, 13.0)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = roundi(26 * k)
	cover.add_theme_stylebox_override("panel", sb)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(_all, cover, BOOK, _origin)
	_book = Control.new()
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(_all, _book, Rect2(BOOK.position + Vector2(COVER, COVER), PAGE * Vector2(2, 1)), _origin)
	_left = _make_page(0)
	_right = _make_page(1)
	_show_place()


func _put(on: Control, c: Control, where: Rect2, from := Vector2.ZERO) -> void:
	on.add_child(c)
	c.position = (from + where.position * k).round()
	c.size = (from + where.end * k).round() - c.position


func _box(bg: Color, edge := Color.TRANSPARENT, wide := 0.0, round_by := 11.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(ceili(wide * k))
	sb.set_corner_radius_all(roundi(round_by * k))
	return sb


func _word(text: String, px: float, color: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", maxi(1, floori(px * k + 0.25)))
	l.add_theme_color_override("font_color", color)
	return l


# Words in a column, from `y` down; says where they end.
func _set_down(on: Control, l: Label, x: float, y: float, wide: float, leading := 0.0) -> float:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", roundi(leading * k))
	on.add_child(l)
	l.position = (Vector2(x, y) * k).round()
	l.size = Vector2(roundf(wide * k), 0.0)
	l.size.y = l.get_minimum_size().y
	return y + l.size.y / k


static func _plain() -> Font:
	return TitleArt.font(TitleArt.UI_FONT_LIGHT_PATH)


static var _leaning: FontVariation


static func _slanted() -> Font:
	if _leaning == null:
		_leaning = FontVariation.new()
		_leaning.base_font = _plain()
		_leaning.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO)
	return _leaning


# ---------------------------------------------------------------- the list

func _make_list() -> void:
	var head := _word(Story.TITLE, 29, TitleArt.GOLD, TitleArt.logo_font())
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_put(_all, head, Rect2(LIST.position + Vector2(0, 2), Vector2(LIST.size.x, 40)), _origin)
	var rows := pages()
	var high := (LIST.size.y - 52.0 - 56.0) / rows
	for i in rows:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(go.bind(i))
		_put(_all, b, Rect2(LIST.position + Vector2(0, 50.0 + i * high), Vector2(LIST.size.x, high - 4.0)), _origin)
		var last := i == Story.CHAPTERS.size()
		var n := _word("" if last else str(i + 1), 19, TitleArt.GOLD, TitleArt.logo_font())
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_put(b, n, Rect2(4, 0, 30, high - 4.0))
		var says := _word("(this page is blank)" if last else Story.CHAPTERS[i]["title"], 15.5, TitleArt.IVORY, _slanted() if last else TitleArt.ui_font())
		var tall := _set_down(b, says, 38.0, 0.0, LIST.size.x - 46.0, -1.0)
		says.position.y = roundf((high - 4.0 - tall) / 2.0 * k)
		b.set_meta("says", says)
		_rows.append(b)
	var back := Button.new()
	back.text = "Back"
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(close)
	back.add_theme_font_override("font", TitleArt.ui_font())
	back.add_theme_font_size_override("font_size", roundi(17 * k))
	_dress(back, _box(Color(0.13, 0.095, 0.12, 0.95), Color(1.0, 0.8, 0.45, 0.4), 1.5), _box(Color(0.32, 0.13, 0.09), Color(1.0, 0.75, 0.4), 2.0))
	_put(_all, back, Rect2(LIST.position + Vector2(0, LIST.size.y - 46.0), Vector2(LIST.size.x, 46.0)), _origin)


func _dress(b: Button, normal: StyleBox, hover: StyleBox) -> void:
	for state in ["normal", "disabled"]:
		b.add_theme_stylebox_override(state, normal)
	for state in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, hover)


func _show_place() -> void:
	for i in _rows.size():
		var here := _box(Color(0.38, 0.13, 0.09), Color(1.0, 0.78, 0.42), 1.5, 9.0)
		_dress(_rows[i], here if i == at else _box(Color(0.13, 0.095, 0.12, 0.55), Color.TRANSPARENT, 0.0, 9.0), here if i == at else _box(Color(0.27, 0.13, 0.11, 0.9), Color.TRANSPARENT, 0.0, 9.0))
		_rows[i].get_meta("says").add_theme_color_override("font_color", Color(1.0, 0.9, 0.64) if i == at else TitleArt.IVORY)


# ---------------------------------------------------------------- the pages

# Side 0 is the left page of the chapter in view, side 1 the right. It turns about the spine.
func _make_page(side: int) -> Control:
	var p := Page.new()
	p.side = side
	p.k = k
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.clip_contents = true
	_put(_book, p, Rect2(PAGE.x * side, 0, PAGE.x, PAGE.y))
	p.pivot_offset = Vector2(p.size.x if side == 0 else 0.0, 0.0)
	var way := 1 if side == 1 else -1
	p.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			go(at + way)
		elif e is InputEventMouseButton:
			_gui_input(e))
	if at + way >= 0 and at + way < pages():
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_make_turner(p, side, way)
	if at == Story.CHAPTERS.size():
		if side == 1:
			var art := Art.new()
			art.show_picture("thumb")
			_put(p, art, Rect2((PAGE.x - 440.0) / 2.0, 190, 440, 275))
		return p
	var number := _word(str(at * 2 + side + 1), 15, FAINT, _plain())
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_put(p, number, Rect2(PAGE.x / 2.0 - 40.0, PAGE.y - 42.0, 80, 28))
	if side == 0:
		_fill_left(p)
	else:
		_fill_right(p)
	return p


func _make_turner(p: Control, side: int, way: int) -> void:
	var b := Button.new()
	b.text = "Next  >" if way > 0 else "<  Previous"
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): go(at + way))
	b.add_theme_font_override("font", TitleArt.ui_font())
	b.add_theme_font_size_override("font_size", roundi(16 * k))
	for state in ["font_color", "font_focus_color"]:
		b.add_theme_color_override(state, FAINT)
	for state in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, Color(0.62, 0.15, 0.07))
	_dress(b, _box(Color(0.6, 0.4, 0.2, 0.1), Color(FAINT, 0.45), 1.0, 9.0), _box(Color(0.85, 0.5, 0.2, 0.22), Color(0.62, 0.15, 0.07, 0.8), 1.5, 9.0))
	_put(p, b, Rect2(OUTER if side == 0 else PAGE.x - OUTER - 122.0, PAGE.y - 44.0, 122, 32))


func _fill_left(p: Control) -> void:
	var c: Dictionary = Story.CHAPTERS[at]
	var head := _word("Chapter %d" % (at + 1), 16, FAINT, _slanted())
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var y := _set_down(p, head, OUTER, TOP - 6.0, COLUMN)
	var from := p.get_child_count() - 1
	var title := _word(c["title"], 33, Color(0.5, 0.11, 0.07), TitleArt.logo_font())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	y = _set_down(p, title, OUTER, y + 1.0, COLUMN, -6.0) + 9.0
	var art := Art.new()
	art.show_picture(c["id"])
	var wide := COLUMN + 14.0
	_put(p, art, Rect2(OUTER - 7.0, y, wide, wide * Art.SHEET.y / Art.SHEET.x))
	y += wide * Art.SHEET.y / Art.SHEET.x + 15.0
	for n in c["notes"]:
		var who := _word(Story.KEEPERS[n[0]], 17, HANDS[n[0]], TitleArt.ui_font())
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_set_down(p, who, OUTER, y, 84.0)
		var says := _word(n[1], 18, HANDS[n[0]], _slanted())
		y = _set_down(p, says, OUTER + 98.0, y - 1.0, COLUMN - 98.0, 2.0) + 12.0
	p.set_meta("ends", y - 11.0)
	# (all of it a little lower, as on the right)
	var down := clampf((PAGE.y - FOOT - y) * 0.36, 0.0, 70.0)
	for part: Control in p.get_children().slice(from):
		part.position.y += roundf(down * k)
	if y - 11.0 > PAGE.y - FOOT and not at in over:
		over.append(at)


func _fill_right(p: Control) -> void:
	var words := Control.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(p, words, Rect2(0, 0, PAGE.x, PAGE.y))
	var px := LETTERS
	var room := PAGE.y - FOOT - TOP
	var tall := _set_words(words, px)
	while tall > room and px > SMALLEST:
		for l in words.get_children():
			words.remove_child(l)
			l.queue_free()
		px -= 0.5
		tall = _set_words(words, px)
	letters_used[at] = px
	p.set_meta("ends", TOP + tall)
	if tall > room and not at in over:
		over.append(at)
	# (a short chapter stands a little lower, not hung from the top edge)
	words.position.y = roundf(minf((room - tall) * 0.4, 70.0) * k) if tall < room else 0.0


# The chapter's words with letters this big; says how high they stand.
func _set_words(on: Control, px: float) -> float:
	var y := TOP
	var gap := px * 0.56
	var before := ""
	for text: String in Story.CHAPTERS[at]["page"]:
		var kind := text.left(2) if text.left(2) in ["- ", "| ", "# "] else ""
		var said := text.substr(2) if kind != "" else text
		if before != "":
			y += {"- ": gap * 0.62, "| ": 1.0 if before == "| " else gap, "# ": gap * 1.25}.get(kind, gap if before != "# " else 2.0)
		match kind:
			"- ":
				var dot := _word("•", px, Color(0.62, 0.15, 0.07), _plain())
				_set_down(on, dot, INNER + 6.0, y, 16.0)
				y = _set_down(on, _word(said, px, INK, _plain()), INNER + 24.0, y, COLUMN - 24.0, 2.0)
			"| ":
				y = _set_down(on, _word(said, px, Color(0.42, 0.1, 0.07), _slanted()), INNER + 24.0, y, COLUMN - 24.0, 1.0)
			"# ":
				y = _set_down(on, _word(said, px + 3.0, Color(0.5, 0.11, 0.07), TitleArt.logo_font()), INNER, y, COLUMN)
			_:
				y = _set_down(on, _word(said, px, INK, _plain()), INNER, y, COLUMN, 3.0)
		before = kind if kind != "" else "p"
	return y - TOP


# A sheet of the book: old paper, darker toward the spine and at its worn edges.
class Page extends Control:
	const SHEET := Color(0.945, 0.89, 0.775)
	var side := 0
	var k := 1.0
	static var _grain: NoiseTexture2D

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), SHEET)
		if _grain == null:
			_grain = NoiseTexture2D.new()
			_grain.width = 256
			_grain.height = 256
			_grain.seamless = true
			var n := FastNoiseLite.new()
			n.seed = 7
			n.frequency = 0.013
			_grain.noise = n
			var ramp := Gradient.new()
			ramp.set_color(0, Color(0.55, 0.36, 0.16, 0.13))
			ramp.set_color(1, Color(1.0, 0.98, 0.9, 0.12))
			_grain.color_ramp = ramp
		draw_texture_rect(_grain, Rect2(Vector2.ZERO, size), false)
		var spine := size.x if side == 0 else 0.0
		var out := size.x - spine
		var way := -1.0 if side == 0 else 1.0
		_fade(spine, spine + way * 46.0 * k, Color(0.3, 0.16, 0.08, 0.4))
		_fade(out, out - way * 26.0 * k, Color(0.42, 0.24, 0.1, 0.26))
		for y in [0.0, size.y]:
			var to: float = 20.0 * k if y == 0.0 else size.y - 20.0 * k
			draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(size.x, y), Vector2(size.x, to), Vector2(0, to)]),
					PackedColorArray([Color(0.42, 0.24, 0.1, 0.2), Color(0.42, 0.24, 0.1, 0.2), Color(0.42, 0.24, 0.1, 0.0), Color(0.42, 0.24, 0.1, 0.0)]))

	func _fade(from: float, to: float, c: Color) -> void:
		draw_polygon(PackedVector2Array([Vector2(from, 0), Vector2(to, 0), Vector2(to, size.y), Vector2(from, size.y)]),
				PackedColorArray([c, Color(c, 0.0), Color(c, 0.0), c]))


# ---------------------------------------------------------------- what is behind it

static var _soft: GradientTexture2D


# A dark room, with a lamp somewhere over the book.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.03, 0.045))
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
	var big := Vector2(size.x * 1.35, size.y * 1.8)
	draw_texture_rect(_soft, Rect2(Vector2(size.x * 0.58, size.y * 0.35) - big / 2.0, big), false, Color(0.5, 0.24, 0.11, 0.75))
