# Settings & Controls (Ted, Dec 25: "needs to be thoroughly visually and contentually reworked"): full screen, over whatever is
# open, from the main menu, the lobby, a round and Creative. A list of pages, and the page that is open; what is on them is
# settings_pages.gd's.
#   var s := SettingsScreen.open(hud_layer, main, "sound")
#   s.closed.connect(...)        # Esc or Done: it is gone by itself
# `game` has the settings: setting(id) gives one, set_setting(id, value) changes it at once (main.gd). Keys go straight to
# keybinds.gd, with game.keys_changed() after. What it can also have: try_sound(), choose_shared_maps(), room_code().
# Everything is laid out for a screen DESIGN big and drawn as many times bigger or smaller as fits (`k`), whatever the window
# and the text size, as the Tutorial is: nothing scrolls and nothing is cut off. Made when it is opened, gone when it is closed.
extends Control

const Pages = preload("res://scripts/settings_pages.gd")
const Icons = preload("res://scripts/settings_icons.gd")
const Keybinds = preload("res://scripts/keybinds.gd")
const TitleArt = preload("res://scripts/title_art.gd")

signal closed

const DESIGN := Vector2(1358, 766)
const FRAME := Rect2(18, 16, 1322, 734)
const NAV := Rect2(38, 34, 282, 698)
const PAGE := Rect2(346, 34, 976, 698)
const HEADER := 84.0
const FOOTER := 50.0
const ROW_MAX := 92.0           # a page with few rows doesn't stretch them further
const HEAD_H := 30.0
const GOLD := Color(1.0, 0.82, 0.42)
const SOFT := Color(0.8, 0.74, 0.68)       # the explanations
const WARN := Color(1.0, 0.56, 0.36)
# A page's own colors: what is on, and its edge.
const COLORS := {
	"": {"on": Color(0.36, 0.17, 0.08), "main": Color(1.0, 0.76, 0.38), "row": Color(1.0, 0.86, 0.66)},
	"angel": {"on": Color(0.13, 0.22, 0.47), "main": Color(1.0, 0.82, 0.4), "row": Color(0.62, 0.74, 1.0)},
	"demon": {"on": Color(0.42, 0.07, 0.06), "main": Color(1.0, 0.42, 0.2), "row": Color(1.0, 0.55, 0.45)},
}

static var _last := ""           # the page last looked at, till the game closes

var game: Object
var page := "graphics"
var k := 1.0
var binding := ""                # the action waiting for its new key
var asking := {}                 # a key that is in use already: {"action", "code", "had": [actions]}
var note := ""                   # what just happened, at the foot of the page
var controls := {}               # what is on the page: setting id -> its slider or its buttons, action -> its key's button
var _at := Vector2.ZERO
var _all: Control
var _page: Control
var _ask: Control
var _nav := {}
var _glow: TextureRect            # light from above, in the open page's color
var _reset_armed := ""


static func open(on: Node, with: Object, start := "") -> Control:
	var s := new()
	s.game = with
	s.page = start if Pages.PAGES.has(start) else (_last if _last != "" else "graphics")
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


func go(to: String) -> void:
	page = to
	_last = to
	binding = ""
	asking = {}
	note = ""
	_reset_armed = ""
	_show_page()


# Something was changed from outside (Ctrl +, the folder picker, the game lowering the graphics).
func refresh() -> void:
	if _all != null:
		_show_page()


# ---------------------------------------------------------------- keys pressed

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if binding != "":
		if (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
			get_viewport().set_input_as_handled()
			if event is InputEventKey and (event.echo or event.physical_keycode == KEY_ESCAPE or event.keycode == KEY_ESCAPE):
				if not event.echo:
					binding = ""
					_show_page()
				return
			var code := Keybinds.code_of(event)
			if code != "":
				_pressed_for(binding, code)
		return
	if not event is InputEventKey or not event.pressed or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return
	match event.keycode if event.keycode != KEY_NONE else event.physical_keycode:
		KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			if event.echo:
				return
			if not asking.is_empty():
				answer("")
			else:
				close()
		KEY_UP, KEY_DOWN:
			if asking.is_empty():
				get_viewport().set_input_as_handled()
				var all := Pages.ids()
				go(all[clampi(all.find(page) + (1 if event.keycode == KEY_DOWN or event.physical_keycode == KEY_DOWN else -1), 0, all.size() - 1)])


func bind_key(action: String) -> void:
	binding = action
	note = ""
	_reset_armed = ""
	_show_page()


func _pressed_for(action: String, code: String) -> void:
	binding = ""
	var had := Keybinds.clashes(action, code)
	if had.is_empty():
		_give(action, code)
	else:
		asking = {"action": action, "code": code, "had": had}
	_show_page()


# The answer to "that key is in use": "swap" (the other one gets this one's old key), "take" (the other one is left without),
# "" (leave everything as it was).
func answer(how: String) -> void:
	var a: Dictionary = asking
	asking = {}
	if how != "":
		var old := Keybinds.current(a["action"])
		var told := []
		for o: String in a["had"]:
			Keybinds.bind(o, old if how == "swap" else "")
			told.append("%s: %s" % [Keybinds.row(o)[1], Keybinds.key_name(o) if how == "swap" else "no key"])
		_give(a["action"], a["code"])
		note += "   " + "   ".join(told)
	_show_page()


func can_swap() -> bool:
	var old := Keybinds.current(asking["action"])
	return old != "" and asking["had"].all(func(o): return Keybinds.clashes(o, old).all(func(c): return c == asking["action"]))


func _give(action: String, code: String) -> void:
	Keybinds.bind(action, code)
	note = "%s: %s" % [Keybinds.row(action)[1], Keybinds.key_name(action)]
	_keys_changed()


func _keys_changed() -> void:
	if game != null and game.has_method("keys_changed"):
		game.keys_changed()


# ---------------------------------------------------------------- back to how it was

func _page_keys(of: String) -> Array:
	return Pages.rows(of).filter(func(r): return r.has("key")).map(func(r): return r["key"])


func _page_settings(of: String) -> Array:
	return Pages.rows(of).filter(func(r): return r.has("set") and r["kind"] != "folder").map(func(r): return r["set"])


func is_default(of: String) -> bool:
	return _page_keys(of).all(func(a): return Keybinds.current(a) == Keybinds.code_for(a)) \
			and _page_settings(of).all(func(s): return Pages.same(game.setting(s), Pages.default_of(s)))


# This page's settings and keys as they were at first. A key that something on another page has by now is taken back from it;
# that one then gets its own first key too if nobody else has it.
func reset_page() -> void:
	for s in _page_settings(page):
		game.set_setting(s, Pages.default_of(s))
	var mine := _page_keys(page)
	for a in mine:
		Keybinds.bind(a, Keybinds.code_for(a))
	var moved := []
	for a in mine:
		for o in Keybinds.clashes(a, Keybinds.code_for(a)):
			Keybinds.bind(o, "")
			moved.append(o)
	var told := []
	for o in moved:
		if Keybinds.clashes(o, Keybinds.code_for(o)).is_empty():
			Keybinds.bind(o, Keybinds.code_for(o))
		told.append("%s: %s" % [Keybinds.row(o)[1], Keybinds.key_name(o) if Keybinds.current(o) != "" else "no key"])
	if not mine.is_empty():
		_keys_changed()
	note = "This page is back to how it was at first." + ("   " + "   ".join(told) if not told.is_empty() else "")
	_show_page()


func reset_keys() -> void:
	Keybinds.setup({})
	_keys_changed()
	note = "Every key is back to how it was at first."
	_show_page()


# (two clicks, as for leaving a round: a page of keys is quickly set and quickly lost)
func _reset_clicked(which: String) -> void:
	if _reset_armed != which:
		_reset_armed = which
	else:
		_reset_armed = ""
		if which == "page":
			reset_page()
		else:
			reset_keys()
	_show_page()


# ---------------------------------------------------------------- laying it out

func _fit() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var fits := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	var at := (size - DESIGN * fits) / 2.0
	if _all != null and absf(fits - k) < 0.0005 and at.distance_to(_at) < 0.5:
		return
	k = fits
	_at = at
	_build()


func _build() -> void:
	if _all != null:
		_all.queue_free()
		_all.visible = false
	_page = null
	_ask = null
	_nav.clear()
	_all = Control.new()
	_all.set_anchors_preset(Control.PRESET_FULL_RECT)
	_all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_all.theme = TitleArt.menu_theme()
	add_child(_all)
	_make_frame("Settings & Controls")
	_make_nav()
	_show_page()


# (report_screen.gd lies in the same one)
func _make_frame(called: String) -> void:
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glass := _box(Color(0.055, 0.04, 0.06, 0.965), Color(1.0, 0.8, 0.45, 0.5), 2.0, 20.0)
	glass.shadow_color = Color(0, 0, 0, 0.5)
	glass.shadow_size = roundi(16 * k)
	frame.add_theme_stylebox_override("panel", glass)
	_put(_all, frame, FRAME)
	_glow = TextureRect.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.texture = _soft_light()
	_put(_all, _glow, Rect2(PAGE.position.x - 12.0, FRAME.position.y + 4.0, FRAME.end.x - PAGE.position.x + 6.0, FRAME.size.y - 8.0))
	var scrolls := Control.new()   # (the lobby's gold line and corners)
	scrolls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrolls.draw.connect(func(): TitleArt._lobby_frame(scrolls))
	_put(_all, scrolls, Rect2(FRAME.position, FRAME.size / (0.62 * k)))
	scrolls.scale = Vector2.ONE * 0.62 * k   # (drawn in whole pixels there: scaled, they stay clear of the buttons at any size)
	var title := _word(called, 28, GOLD, TitleArt.logo_font())
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_put(_all, title, Rect2(NAV.position + Vector2(6, 0), Vector2(NAV.size.x - 6, 44)))
	var line := ColorRect.new()
	line.color = Color(1.0, 0.8, 0.45, 0.22)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(_all, line, Rect2(NAV.end.x + 12.0, NAV.position.y, 1.5, NAV.size.y))


func _put(on: Control, c: Control, where: Rect2) -> void:
	on.add_child(c)
	var from := Vector2.ZERO if on != _all else _at
	c.position = (from + where.position * k).round()
	c.size = (where.size * k).round()


func _box(bg: Color, edge := Color.TRANSPARENT, wide := 0.0, round_by := 9.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(ceili(wide * k) if wide > 0.0 else 0)
	sb.set_corner_radius_all(roundi(round_by * k))
	return sb


func _letters(px: float) -> int:
	return maxi(1, floori(px * k) if k < 0.8 else roundi(px * k))


func _word(text: String, px: float, color: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", _letters(px))
	l.add_theme_color_override("font_color", color)
	if font != null:
		l.add_theme_font_override("font", font)
	return l


func _button(text: String, px: float, does: Callable, normal: StyleBox, hover: StyleBox, color := TitleArt.IVORY) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.add_theme_font_size_override("font_size", _letters(px))
	for state in ["normal", "disabled"]:
		b.add_theme_stylebox_override(state, normal)
	for state in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, hover)
	for what in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(what, color)
	b.add_theme_color_override("font_disabled_color", Color(SOFT, 0.45))
	b.pressed.connect(does)
	return b


func _plain(text: String, px: float, does: Callable, color := TitleArt.IVORY) -> Button:
	return _button(text, px, does, _box(Color(0.15, 0.11, 0.13), Color(1.0, 0.8, 0.45, 0.35), 1.0), _box(Color(0.3, 0.15, 0.1), Color(1.0, 0.76, 0.38), 1.5), color)


# ---------------------------------------------------------------- the list

# The report's button, the room's code and Done keep their places at the foot; the pages above move closer together when there are more.
const NAV_TOP := 52.0
const REPORT_AT := 536.0
const ROOM_AT := 580.0

func _make_nav() -> void:
	var y := NAV_TOP
	var each := minf(51.0, (REPORT_AT - 8.0 - NAV_TOP - 30.0 * Pages.GROUPS.size()) / Pages.ids().size())
	var high := each - 3.0
	for g in Pages.GROUPS:
		var head := _word(g[0], 13, SOFT)
		head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_put(_all, head, Rect2(NAV.position + Vector2(10, y), Vector2(NAV.size.x, 26)))
		y += 30.0
		for id in g[1]:
			var b := _button("", 18, go.bind(id), _box(Color.TRANSPARENT), _box(Color(1, 1, 1, 0.07)))
			_put(_all, b, Rect2(NAV.position + Vector2(0, y), Vector2(NAV.size.x, high)))
			var icon: Control = Icons.make(id)
			_put(b, icon, Rect2(10, (high - 38.0) / 2.0, 38, 38))
			var says := _word(Pages.PAGES[id]["name"], 18, TitleArt.IVORY)
			says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_put(b, says, Rect2(60, 0, NAV.size.x - 90, high))
			var dot := _word("!", 20, WARN)
			dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_put(b, dot, Rect2(NAV.size.x - 30, 0, 24, high))
			_nav[id] = [b, says, dot]
			y += each
	if game != null and game.has_method("open_report"):   # (report.gd: for when something goes wrong)
		_put(_all, _plain("Something wrong? Save a report", 15, game.open_report, SOFT), Rect2(NAV.position + Vector2(0, REPORT_AT), Vector2(NAV.size.x, 36)))
	var code: String = game.room_code() if game != null and game.has_method("room_code") else ""
	if code != "":
		var room := Panel.new()
		room.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0.35), Color(1.0, 0.8, 0.45, 0.25), 1.0))
		_put(_all, room, Rect2(NAV.position + Vector2(0, ROOM_AT), Vector2(NAV.size.x, 58)))
		var head := _word("Room code", 13, SOFT)
		_put(room, head, Rect2(14, 6, 120, 18))
		var it := _word(code, 22, GOLD)
		it.clip_text = true
		_put(room, it, Rect2(14, 23, 170, 30))
		var copy := _plain("Copy", 15, func(): pass)
		copy.pressed.connect(func():
			DisplayServer.clipboard_set(code)
			copy.text = "Copied")
		_put(room, copy, Rect2(NAV.size.x - 92, 12, 80, 34))
	_put(_all, _plain("Done", 18, close, GOLD), Rect2(NAV.position.x, NAV.end.y - 46.0, NAV.size.x, 46))


func _show_nav() -> void:
	for id in _nav:
		var c: Dictionary = COLORS[Pages.PAGES[id].get("color", "")]
		var on: bool = id == page
		var b: Button = _nav[id][0]
		b.add_theme_stylebox_override("normal", _box(c["on"], c["main"], 1.5, 11.0) if on else _box(Color.TRANSPARENT))
		b.add_theme_stylebox_override("hover", _box(c["on"], c["main"], 1.5, 11.0) if on else _box(Color(1, 1, 1, 0.07), Color.TRANSPARENT, 0.0, 11.0))
		_nav[id][1].add_theme_color_override("font_color", Color(1.0, 0.9, 0.62) if on else TitleArt.IVORY)
		_nav[id][2].visible = _page_keys(id).any(func(a): return Keybinds.current(a) == "")   # (something here has no key)


# ---------------------------------------------------------------- the page

func _show_page() -> void:
	if _all == null:
		return
	for old in [_page, _ask]:
		if old != null:
			old.queue_free()
			old.visible = false
	_ask = null
	controls.clear()
	_show_nav()
	_page = Control.new()
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(_all, _page, PAGE)
	var it: Dictionary = Pages.PAGES[page]
	var colors: Dictionary = COLORS[it.get("color", "")]
	_glow.modulate = Color(colors["on"].lightened(0.15), 0.5)
	var title := _word(it["name"], 32, colors["main"], TitleArt.logo_font())
	_put(_page, title, Rect2(4, -2, PAGE.size.x - 8, 42))
	_put(_page, _word(it["says"], 15, SOFT), Rect2(5, 44, PAGE.size.x - 10, 22))
	var y := HEADER
	var room := PAGE.size.y - HEADER - FOOTER
	var rows: Array = it["rows"]
	var heads := rows.filter(func(r): return r.has("head")).size()
	var fixed := 0.0   # (samples and lists have a height of their own)
	for r in rows:
		fixed += _own_height(r)
	var stretch := rows.filter(func(r): return not r.has("head") and _own_height(r) == 0.0).size()
	var high := minf(ROW_MAX, (room - heads * HEAD_H - fixed - 8.0) / maxi(stretch, 1))
	var odd := false
	for r in rows:
		if r.has("head"):
			var head := _word(r["head"], 14, colors["row"])
			head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			_put(_page, head, Rect2(8, y, 400, HEAD_H - 5.0))
			y += HEAD_H
			odd = false
		elif r.has("list"):
			_make_lists(r["list"], y + 10.0)
		elif r.has("sample"):
			_make_sample(r["sample"], y)
			y += _own_height(r)
		else:
			_make_row(r, Rect2(0, y, PAGE.size.x, high - 3.0), odd, colors)
			odd = not odd
			y += high
	_make_footer()
	if not asking.is_empty():
		_make_question()


func _own_height(r: Dictionary) -> float:
	return 432.0 if r.has("list") else (118.0 if r.has("sample") else 0.0)


# One row: its name with what it does under it, and on the right what there is to pick.
func _make_row(r: Dictionary, where: Rect2, odd: bool, colors: Dictionary) -> void:
	var row := Panel.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var waits: bool = r.has("key") and r["key"] == binding
	row.add_theme_stylebox_override("panel", _box(Color(colors["row"], 0.075 if odd else 0.04) if not waits else Color(colors["on"], 0.8)))
	_put(_page, row, where)
	var wide := 0.0
	if r.has("key") or r.has("fixed"):
		wide = _make_key(row, r, where.size, colors)
	else:
		match r["kind"]:
			"choice": wide = _make_choice(row, r, where.size, colors)
			"slider": wide = _make_slider(row, r, where.size, colors)
			"switch": wide = _make_switch(row, r, where.size, colors)
			"folder": wide = _make_folder(row, r, where.size)
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_constant_override("separation", roundi(1.0 * k))
	_put(row, text, Rect2(16, 0, where.size.x - wide - 48.0, where.size.y))
	text.add_child(_word(r["name"], 18, TitleArt.IVORY))
	var says := _says(r)
	if says != "":
		var l := _word(says, 14, SOFT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", 0)
		text.add_child(l)


func _says(r: Dictionary) -> String:
	var out: Array = [r["says"]] if r["says"] != "" else []
	if r.get("kind", "") == "choice":
		for o in r["of"]:
			if o[2] != "" and Pages.same(o[1], game.setting(r["set"])):
				out.append(o[2])
		if r["set"] == "graphics" and game.setting("graphics_auto"):
			out.append("Picked by the game for your PC; until you choose one yourself it may still lower it.")
		if r["set"] == "graphics" and game.graphics_wait():
			out.append("Counts once this round is over: the game would stand still for some seconds now. Render scale counts at once.")
	if r.has("key") and Pages.shared(r["key"]):
		var others := Pages.other_names(r["key"], page, r["name"])
		out.append("(Same key for both teams.)" if others.is_empty() else "(Same key as \"%s\".)" % "\" and \"".join(others))
	return " ".join(out)


# All the choices side by side, the one that counts lit.
func _make_choice(row: Control, r: Dictionary, room: Vector2, colors: Dictionary) -> float:
	var n: int = r["of"].size()
	var each := 96.0 if n < 6 else 58.0
	var high := 40.0
	var wide := each * n
	var now = game.setting(r["set"])
	var buttons := []
	for i in n:
		var o: Array = r["of"][i]
		buttons.append(_segment(row, o[0], Pages.same(o[1], now), Rect2(room.x - 16.0 - wide + each * i, (room.y - high) / 2.0, each, high), i, n,
				_pick.bind(r["set"], o[1]), colors, 16.0 if n < 6 else 15.0))
	controls[r["set"]] = buttons
	return wide


func _segment(row: Control, text: String, on: bool, where: Rect2, i: int, n: int, does: Callable, colors: Dictionary, px: float) -> Button:
	var normal := _box(colors["on"], colors["main"], 2.0) if on else _box(Color(0.13, 0.1, 0.12), Color(1.0, 0.8, 0.45, 0.28), 1.0)
	var hover := normal if on else _box(Color(0.24, 0.16, 0.15), Color(1.0, 0.8, 0.45, 0.8), 1.5)
	for sb: StyleBoxFlat in [normal, hover]:
		if i > 0:
			sb.corner_radius_top_left = 0
			sb.corner_radius_bottom_left = 0
		if i < n - 1:
			sb.corner_radius_top_right = 0
			sb.corner_radius_bottom_right = 0
	var b := _button(text, px, does, normal, hover, Color(1.0, 0.92, 0.7) if on else Color(0.86, 0.8, 0.74))
	b.set_meta("on", on)
	_put(row, b, where)
	return b


func _make_switch(row: Control, r: Dictionary, room: Vector2, colors: Dictionary) -> float:
	var on: bool = game.setting(r["set"])
	var out := []
	for i in 2:
		out.append(_segment(row, ["Off", "On"][i], on == (i == 1), Rect2(room.x - 16.0 - 192.0 + 96.0 * i, (room.y - 40.0) / 2.0, 96, 40), i, 2, _pick.bind(r["set"], i == 1), colors, 16.0))
	controls[r["set"]] = out
	return 192.0


func _pick(id: String, value: Variant) -> void:
	_reset_armed = ""
	note = ""
	game.set_setting(id, value)
	refresh()   # (a new text size has made the whole screen again by itself; this is for the others)


func _make_slider(row: Control, r: Dictionary, room: Vector2, colors: Dictionary) -> float:
	var s := HSlider.new()
	s.min_value = r["from"]
	s.max_value = r["to"]
	s.step = r["step"]
	s.focus_mode = Control.FOCUS_NONE
	s.scrollable = false
	var bar := _box(Color(0.02, 0.015, 0.025), Color(1.0, 0.8, 0.45, 0.35), 1.0, 5.0)
	var full := _box(Color(colors["main"], 0.85), Color.TRANSPARENT, 0.0, 5.0)
	for sb: StyleBoxFlat in [bar, full]:
		sb.content_margin_top = 5.0 * k
		sb.content_margin_bottom = 5.0 * k
	s.add_theme_stylebox_override("slider", bar)
	s.add_theme_stylebox_override("grabber_area", full)
	s.add_theme_stylebox_override("grabber_area_highlight", full)
	for what in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(what, _knob())
	s.set_value_no_signal(float(game.setting(r["set"])))
	_put(row, s, Rect2(room.x - 16.0 - 384.0, (room.y - 40.0) / 2.0, 310, 40))
	var says := _word(Pages.written(r, s.value), 18, TitleArt.IVORY)
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_put(row, says, Rect2(room.x - 16.0 - 70.0, (room.y - 40.0) / 2.0, 66, 40))
	s.value_changed.connect(func(v: float):
		says.text = Pages.written(r, v)
		game.set_setting(r["set"], v)
		if r["set"] == "chat_size":
			_sample_size("chat"))
	s.drag_ended.connect(func(_c):
		if r["set"] == "sound" and game.has_method("try_sound"):
			game.try_sound()
		_reset_armed = ""
		refresh.call_deferred())
	controls[r["set"]] = s
	return 384.0


func _knob() -> Texture2D:
	var t := GradientTexture2D.new()
	t.gradient = Gradient.new()
	t.gradient.offsets = PackedFloat32Array([0.0, 0.62, 0.7, 0.92, 1.0])
	t.gradient.colors = PackedColorArray([Color(1.0, 0.95, 0.82), Color(1.0, 0.88, 0.62), Color(0.45, 0.22, 0.08), Color(0.45, 0.22, 0.08), Color(0.45, 0.22, 0.08, 0.0)])
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = roundi(24 * k)
	t.height = roundi(24 * k)
	return t


func _make_folder(row: Control, r: Dictionary, room: Vector2) -> float:
	var dir: String = game.setting(r["set"])
	var there: bool = dir == "" or DirAccess.dir_exists_absolute(dir)
	var y := (room.y - 40.0) / 2.0
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", _box(Color(0.02, 0.015, 0.025), WARN if not there else Color(1.0, 0.8, 0.45, 0.28), 1.0))
	_put(row, box, Rect2(room.x - 16.0 - 460.0, y, 262, 40))
	var says := _word("No folder" if dir == "" else (dir if there else "Not found: " + dir), 14, SOFT if there else WARN)
	says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	says.clip_text = true
	says.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	says.mouse_filter = Control.MOUSE_FILTER_PASS
	says.tooltip_text = dir   # (a long one is cut short: all of it on pointing at it)
	_put(box, says, Rect2(12, 0, 240, 40))
	var pick := _plain("Choose...", 15, func(): if game.has_method("choose_shared_maps"): game.choose_shared_maps())
	_put(row, pick, Rect2(room.x - 16.0 - 190.0, y, 104, 40))
	var none := _plain("Clear", 15, _pick.bind(r["set"], ""))
	none.disabled = dir == ""
	_put(row, none, Rect2(room.x - 16.0 - 78.0, y, 78, 40))
	controls[r["set"]] = [pick, none, says]
	return 460.0


# The key itself, as on a keyboard; beside it, if it isn't the first one any more, the way back.
func _make_key(row: Control, r: Dictionary, room: Vector2, colors: Dictionary) -> float:
	var high := minf(room.y - 10.0, 40.0)
	var where := Rect2(room.x - 16.0 - 176.0, (room.y - high) / 2.0, 176, high)
	if r.has("fixed"):
		var cap := _word(r["fixed"], 16, SOFT)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_put(row, cap, where)
		return 176.0
	var action: String = r["key"]
	var now := Keybinds.current(action)
	var first := Keybinds.code_for(action)
	var waits := action == binding
	var edge: Color = colors["main"] if waits else (WARN if now == "" else Color(1.0, 0.86, 0.6, 0.55))
	var cap := _box(colors["on"] if waits else Color(0.17, 0.13, 0.15), edge, 2.0 if waits or now == "" else 1.0, 8.0)
	var lit := _box(Color(0.3, 0.17, 0.12), Color(1.0, 0.8, 0.45), 2.0, 8.0)
	for sb: StyleBoxFlat in [cap, lit]:
		sb.border_width_bottom = ceili(4.0 * k)   # (a key stands up from the board)
	var b := _button("Press a key..." if waits else ("No key" if now == "" else Keybinds.text_for(now)), 16, bind_key.bind(action), cap, cap if waits else lit,
			Color(1.0, 0.92, 0.7) if waits else (WARN if now == "" else TitleArt.IVORY))
	_put(row, b, where)
	controls[action] = b
	if now != first and not waits:
		var back := _button("Back to %s" % Keybinds.text_for(first), 13, _pressed_for.bind(action, first), _box(Color.TRANSPARENT), _box(Color(1, 1, 1, 0.09)), GOLD)
		_put(row, back, Rect2(where.position.x - 158.0, where.position.y, 150, high))
		controls[action + "/back"] = back
	return 176.0 + 158.0


# ---------------------------------------------------------------- the size of the writing, shown in the size it will have

var _samples := {}

func _make_sample(which: String, y: float) -> void:
	var box := Panel.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.clip_contents = true
	box.add_theme_stylebox_override("panel", _box(Color(0.0, 0.0, 0.0, 0.4), Color(1.0, 0.8, 0.45, 0.2), 1.0))
	_put(_page, box, Rect2(16, y + 2.0, PAGE.size.x - 32.0, 104))
	var head := _word("In the game it is this big:", 13, SOFT)
	_put(box, head, Rect2(14, 6, 300, 18))
	var l := Label.new()
	l.text = "Demons are hiding. Get ready!" if which == "text" else "Everyone: look behind the barrels!"
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_put(box, l, Rect2(14, 24, PAGE.size.x - 60.0, 78))
	_samples[which] = l
	_sample_size(which)


# (as big as the real thing, which knows nothing of `k`; only the very biggest are held to what the box has room for)
func _sample_size(which: String) -> void:
	var px: int = 17 if which == "text" else int(game.setting("chat_size"))
	_samples[which].add_theme_font_size_override("font_size", mini(px, floori(62.0 * k)))


# ---------------------------------------------------------------- keys to read

func _make_lists(lists: Array, y: float) -> void:
	var gap := 16.0
	var each := (PAGE.size.x - gap * 2.0) / 3.0
	var down := [y, y, y]
	for l in lists:
		var col := 0   # (each goes where there is most room left)
		for i in 3:
			if down[i] < down[col] - 0.5:
				col = i
		var x: float = col * (each + gap)
		_put(_page, _word(l[0], 14, COLORS[""]["row"]), Rect2(x + 4.0, down[col], each - 8.0, 20))
		down[col] += 22.0
		for e in l[1]:
			var key := _word(e[0], 14, GOLD)
			key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_put(_page, key, Rect2(x + 4.0, down[col], 132, 22))
			var says := _word(e[1], 14, TitleArt.IVORY)
			says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_put(_page, says, Rect2(x + 138.0, down[col], each - 138.0, 22))
			down[col] += 22.5
		down[col] += 12.0


# ---------------------------------------------------------------- the foot of the page

func _make_footer() -> void:
	var y := PAGE.size.y - 42.0
	var keys := _page_keys(page)
	var lost := keys.filter(func(a): return Keybinds.current(a) == "")
	var says := note
	var color := GOLD
	if binding != "":
		says = "Press the key or mouse button for \"%s\". Esc: leave it as it is." % _name_here(binding)
	elif says == "" and not lost.is_empty():
		says = "No key: %s. Click it to pick one." % ", ".join(lost.map(func(a): return _name_here(a)))
		color = WARN
	elif says == "" and not keys.is_empty():
		says = "To change a key, click it, then press the new one."
		color = SOFT
	var wide := PAGE.size.x
	if page != "creative":
		var fresh := is_default(page)
		var b := _plain("Click again to reset" if _reset_armed == "page" else "Reset this page", 15, _reset_clicked.bind("page"), WARN if _reset_armed == "page" else TitleArt.IVORY)
		b.disabled = fresh
		wide -= 190.0
		_put(_page, b, Rect2(wide, y, 190, 40))
		controls["reset"] = b
		if not keys.is_empty():
			var all := _plain("Click again to reset" if _reset_armed == "keys" else "Reset every key", 15, _reset_clicked.bind("keys"), WARN if _reset_armed == "keys" else TitleArt.IVORY)
			var none := Keybinds.ACTIONS.all(func(a): return Keybinds.current(a[0]) == a[2])
			all.disabled = none
			wide -= 200.0
			_put(_page, all, Rect2(wide, y, 190, 40))
			controls["reset_keys"] = all
	var l := _word(says, 15, color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", 0)
	l.custom_minimum_size.x = (wide - 20.0) * k   # (first: a label that wraps is as tall as it is narrow)
	_put(_page, l, Rect2(5, y - 2.0, wide - 20.0, 44))


func _name_here(action: String) -> String:
	for r in Pages.rows(page):
		if r.get("key", "") == action:
			return r["name"]
	return Keybinds.row(action)[1]


# "V is already Melee": what to do about it.
func _make_question() -> void:
	_ask = Control.new()
	_ask.mouse_filter = Control.MOUSE_FILTER_STOP
	_all.add_child(_ask)
	_ask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.02, 0.7)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ask.add_child(dim)
	var names: Array = asking["had"].map(func(o): return "\"%s\"" % Keybinds.row(o)[1])
	var key := Keybinds.text_for(asking["code"])
	var old := Keybinds.key_name(asking["action"])
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _box(Color(0.09, 0.06, 0.085), Color(1.0, 0.8, 0.45, 0.9), 2.0, 16.0))
	var box := Rect2((DESIGN - Vector2(640, 250)) / 2.0, Vector2(640, 250))
	_ask.add_child(panel)
	panel.position = (_at + box.position * k).round()
	panel.size = (box.size * k).round()
	var title := _word("%s is taken" % key, 26, GOLD, TitleArt.logo_font())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_put(panel, title, Rect2(20, 20, 600, 36))
	var them := " and ".join(names)
	var says := _word("%s is the key for %s. Use it for \"%s\" instead?\n%sTake it, and %s has no key." % [key, them, _name_here(asking["action"]),
			"Swap, and %s gets %s. " % [them, old] if can_swap() else "", them], 16, TitleArt.IVORY)
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	says.custom_minimum_size.x = 592.0 * k
	_put(panel, says, Rect2(24, 60, 592, 80))
	var choices := []
	if can_swap():
		choices.append(["swap", "Swap the two keys"])
	choices.append(["take", "Take it"])
	choices.append(["", "Cancel"])
	var each := 600.0 / choices.size()
	for i in choices.size():
		var b := _plain(choices[i][1], 15, answer.bind(choices[i][0]), GOLD if i == 0 else TitleArt.IVORY)
		_put(panel, b, Rect2(20.0 + each * i + 5.0, 168, each - 10.0, 46))
		controls["ask/" + choices[i][0]] = b


# ---------------------------------------------------------------- what is behind it

static func _soft_light() -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.gradient = Gradient.new()
	t.gradient.set_color(0, Color(1, 1, 1, 1))
	t.gradient.set_color(1, Color(1, 1, 1, 0))
	t.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.4, 0.0)
	t.fill_to = Vector2(1.0, 0.0)
	t.width = 256
	t.height = 256
	return t


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.015, 0.03, 0.6))
