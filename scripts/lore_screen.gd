# The Lore book (Ted, Dec 25): an open book, on the Lore page of the menus (menu_info.gd). On its left page a chapter's name and
# picture and what the two keepers have scribbled under it, on the right the chapter; the page has the list of chapters beside it.
#   var book := LoreBook.new()                    # (open where it was left)
#   book.turned.connect(func(to): ...)            # another chapter lies open
# Turning: the arrow keys, Page Up and Down, Space, Home and End, the wheel, a click on a page, the buttons at its foot, go().
# Words: lore_text.gd. Pictures: lore_art.gd. Nothing of this is loaded before it is opened for the first time.
# It fills its place: HIGH of its own units are as many times bigger or smaller as fits (`k`). The letters are the menus' size
# (Kit.f, so they follow the text size); a page whose words don't fit with the smallest of them scrolls.
extends Control

const Story = preload("res://scripts/lore_text.gd")
const Art = preload("res://scripts/lore_art.gd")
const TitleArt = preload("res://scripts/title_art.gd")
const Kit = preload("res://scripts/menu_kit.gd")

signal turned(to: int)

const HIGH := 738.0
const COVER := 11.0                            # the cover's rim round the pages
const OUTER := 28.0                            # a page's margins: outside, at the spine, at the top
const INNER := 30.0
const TOP := 22.0
const BIGGEST := 28.0                          # the words' size in the menus' letters (Kit.f), and how small they may get to fit the page
const SMALLEST := 24.0
const LEAST_PICTURE := 0.6                     # how much smaller the picture may get to make room for the notes
const TURN := 0.17                             # seconds for half a turn
const INK := Color(0.2, 0.115, 0.09)
const FAINT := Color(0.42, 0.29, 0.21)
const HANDS := {"angel": Color(0.13, 0.26, 0.52), "demon": Color(0.6, 0.12, 0.07)}

static var last := 0                           # where the book was left (until the game is closed)

var at := 0                                    # the chapter in view; the one after the last is the blank page
var k := 1.0
var page := Vector2(500, HIGH - COVER * 2.0)   # one page, in the book's units
var column := 434.0                            # ...and how wide its words are
var foot := 50.0                               # kept free under them, for the page's number and the buttons
var letters_used := {}                         # chapter -> the size its words got
var _book: Control
var _left: Control
var _right: Control
var _turning: Tween
var _wheel_free := 0                           # (ms) the wheel turns one page at a time


func _init() -> void:
	at = last
	name = "Book"
	mouse_filter = Control.MOUSE_FILTER_STOP


static func pages() -> int:
	return Story.CHAPTERS.size() + 1


# What the list calls a page of it.
static func called(i: int) -> String:
	return Story.CHAPTERS[i]["title"] if i < Story.CHAPTERS.size() else "(this page is blank)"


func _ready() -> void:
	resized.connect(_build)
	_build()


# ---------------------------------------------------------------- getting about

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or not is_visible_in_tree() or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return
	match event.keycode if event.keycode != KEY_NONE else event.physical_keycode:
		KEY_LEFT:
			go(at - 1)
		KEY_RIGHT:
			go(at + 1)
		KEY_UP, KEY_PAGEUP:
			_on_or_turn(-1)
		KEY_DOWN, KEY_PAGEDOWN, KEY_SPACE:
			_on_or_turn(1)
		KEY_HOME:
			go(0)
		KEY_END:
			go(pages() - 1)
		_:
			return
	get_viewport().set_input_as_handled()


# Further down (or up) a page that is longer than the book is high; else the next one (or the one before).
func _on_or_turn(way: int) -> void:
	for p in ([_right, _left] if way > 0 else [_left, _right]):
		var s: ScrollContainer = p.get_meta("scroll") if p.has_meta("scroll") else null
		if s == null:
			continue
		var most := s.get_v_scroll_bar().max_value - s.size.y
		var to := clampf(s.scroll_vertical + way * s.size.y * 0.7, 0.0, maxf(most, 0.0))
		if absf(to - s.scroll_vertical) >= 2.0:
			s.scroll_vertical = roundi(to)
			return
	go(at + way)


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
	last = at
	turned.emit(at)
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

# So many of the menus' letters in the book's own units.
func _px(n: float) -> float:
	return Kit.f(n) / k


func _build() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	if _turning != null and _turning.is_valid():
		_turning.kill()
	_turning = null
	for c in get_children():
		c.visible = false
		c.queue_free()
	k = size.y / HIGH
	page = Vector2((size.x / k - COVER * 2.0) / 2.0, HIGH - COVER * 2.0)
	column = page.x - OUTER - INNER
	foot = maxf(_px(22.0) * 1.35 + 22.0, 50.0)
	letters_used.clear()
	var cover := Panel.new()
	var sb := _box(Color(0.31, 0.1, 0.085), Color(0.86, 0.62, 0.28), 2.0, 13.0)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = roundi(26 * k)
	cover.add_theme_stylebox_override("panel", sb)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, cover, Rect2(Vector2.ZERO, Vector2(size.x / k, HIGH)))
	_book = Control.new()
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, _book, Rect2(Vector2(COVER, COVER), page * Vector2(2, 1)))
	_left = _make_page(0)
	_right = _make_page(1)


func _put(on: Control, c: Control, where: Rect2) -> void:
	on.add_child(c)
	c.position = (where.position * k).round()
	c.size = (where.end * k).round() - c.position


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


func _dress(b: Button, normal: StyleBox, hover: StyleBox) -> void:
	for state in ["normal", "disabled"]:
		b.add_theme_stylebox_override(state, normal)
	for state in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, hover)


# ---------------------------------------------------------------- the pages

# Side 0 is the left page of the chapter in view, side 1 the right. It turns about the spine.
func _make_page(side: int) -> Control:
	var p := Page.new()
	p.side = side
	p.k = k
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.clip_contents = true
	_put(_book, p, Rect2(page.x * side, 0, page.x, page.y))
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
			var wide := minf(440.0, page.x - OUTER * 2.0)
			_put(p, art, Rect2((page.x - wide) / 2.0, 190, wide, wide * Art.SHEET.y / Art.SHEET.x))
		return p
	var number := _word(str(at * 2 + side + 1), _px(20.0), FAINT, _plain())
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var wide := _px(20.0) * 1.6
	_put(p, number, Rect2((page.x - wide) / 2.0, page.y - foot, wide, foot - 8.0))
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
	b.add_theme_font_size_override("font_size", Kit.f(22.0))
	for state in ["font_color", "font_focus_color"]:
		b.add_theme_color_override(state, FAINT)
	for state in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, Color(0.62, 0.15, 0.07))
	_dress(b, _box(Color(0.6, 0.4, 0.2, 0.1), Color(FAINT, 0.45), 1.0, 9.0), _box(Color(0.85, 0.5, 0.2, 0.22), Color(0.62, 0.15, 0.07, 0.8), 1.5, 9.0))
	var wide := maxf(TitleArt.ui_font().get_string_size("<  Previous", HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.f(22.0)).x / k + 26.0, 122.0)
	_put(p, b, Rect2(OUTER if side == 0 else page.x - OUTER - wide, page.y - foot + 4.0, wide, foot - 14.0))


# What a page's words stand on. Longer than the page: it scrolls.
func _sheet(p: Control) -> Control:
	var s := ScrollContainer.new()
	s.name = "Sheet"
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var bar := s.get_v_scroll_bar()
	bar.custom_minimum_size.x = roundf(9.0 * k)
	bar.add_theme_stylebox_override("scroll", _box(Color(FAINT, 0.16), Color.TRANSPARENT, 0.0, 4.0))
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(state, _box(Color(FAINT, 0.55 if state == "grabber" else 0.85), Color.TRANSPARENT, 0.0, 4.0))
	bar.value_changed.connect(func(_v): _wheel_free = Time.get_ticks_msec() + 450)   # (the wheel that got to the end doesn't turn the page as well)
	_put(p, s, Rect2(0, TOP, page.x - 6.0, page.y - foot - TOP))
	var on := Control.new()
	on.mouse_filter = Control.MOUSE_FILTER_PASS
	on.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(on)
	p.set_meta("scroll", s)
	return on


# How high they may stand without that. (Two pixels less than there is: every line sits on a whole one.)
func _room() -> float:
	return page.y - foot - TOP - 2.0 / k


# `ends`: how high the words stand on it. Fewer than the page takes: a little lower, not hung from the top edge.
func _settle_sheet(p: Control, on: Control, ends: float) -> void:
	p.set_meta("ends", ends)
	if ends > _room():
		on.custom_minimum_size.y = ceilf((ends + 10.0) * k)
		return
	var down := roundf(clampf((_room() - ends) * 0.38, 0.0, 70.0) * k)
	for part: Control in on.get_children():
		part.position.y += down
	on.custom_minimum_size.y = ceilf(ends * k) + 1.0 + down


func _fill_left(p: Control) -> void:
	var c: Dictionary = Story.CHAPTERS[at]
	var on := _sheet(p)
	var head := _word("Chapter %d" % (at + 1), _px(22.0), FAINT, _slanted())
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var y := _set_down(on, head, OUTER, 0.0, column)
	var title := _word(c["title"], _px(42.0), Color(0.5, 0.11, 0.07), TitleArt.logo_font())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	y = _set_down(on, title, OUTER, y, column, -6.0) + 6.0
	var art := Art.new()
	art.show_picture(c["id"])
	on.add_child(art)
	var top := y
	y = 0.0
	var notes := []
	var names := maxf(84.0, TitleArt.ui_font().get_string_size("Marjoram", HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.f(23.0)).x / k + 2.0)
	for n in c["notes"]:
		var from := on.get_child_count()
		var who := _word(Story.KEEPERS[n[0]], _px(23.0), HANDS[n[0]], TitleArt.ui_font())
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_set_down(on, who, OUTER, y, names)
		y = _set_down(on, _word(n[1], _px(24.0), HANDS[n[0]], _slanted()), OUTER + names + 14.0, y, column - names - 14.0, 1.0) + 9.0
		notes.append_array(on.get_children().slice(from))
	# (the picture takes what the words leave it, but never too little)
	var most := column + 14.0
	var wide := clampf((_room() - top - 12.0 - y) * Art.SHEET.x / Art.SHEET.y, most * LEAST_PICTURE, most)
	var tall := wide * Art.SHEET.y / Art.SHEET.x
	art.position = (Vector2(OUTER - 7.0 + (most - wide) / 2.0, top) * k).round()
	art.size = (Vector2(wide, tall) * k).round()
	for l: Control in notes:
		l.position.y += roundf((top + tall + 12.0) * k)
	_settle_sheet(p, on, top + tall + 12.0 + y - 9.0)


func _fill_right(p: Control) -> void:
	var on := _sheet(p)
	var size_ := BIGGEST
	var tall := _set_words(on, _px(size_))
	while tall > _room() and size_ > SMALLEST:
		for l in on.get_children():
			on.remove_child(l)
			l.queue_free()
		size_ -= 0.5
		tall = _set_words(on, _px(size_))
	letters_used[at] = size_
	_settle_sheet(p, on, tall)


# The chapter's words with letters this big; says how high they stand.
func _set_words(on: Control, px: float) -> float:
	var y := 0.0
	var gap := px * 0.5
	var into := maxf(24.0, px * 0.75 + 6.0)   # (a dot, and what stands behind it)
	var before := ""
	for text: String in Story.CHAPTERS[at]["page"]:
		var kind := text.left(2) if text.left(2) in ["- ", "| ", "# "] else ""
		var said := text.substr(2) if kind != "" else text
		if before != "":
			y += {"- ": gap * 0.62, "| ": 1.0 if before == "| " else gap, "# ": gap * 1.25}.get(kind, gap if before != "# " else 2.0)
		match kind:
			"- ":
				var dot := _word("•", px, Color(0.62, 0.15, 0.07), _plain())
				_set_down(on, dot, INNER + 6.0, y, into - 6.0)
				y = _set_down(on, _word(said, px, INK, _plain()), INNER + into, y, column - into, 2.0)
			"| ":
				y = _set_down(on, _word(said, px, Color(0.42, 0.1, 0.07), _slanted()), INNER + into, y, column - into, 1.0)
			"# ":
				y = _set_down(on, _word(said, px + 3.0, Color(0.5, 0.11, 0.07), TitleArt.logo_font()), INNER, y, column)
			_:
				y = _set_down(on, _word(said, px, INK, _plain()), INNER, y, column, 2.0)
		before = kind if kind != "" else "p"
	return y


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
