# The frame around every menu (Dec 28): the way back at the top left, your name plate at the top right, the page's title, the foot
# with what Esc does, the picture behind it all, windows and short messages. The pages themselves: menu_play.gd, menu_lobby.gd...
# One of it in the game: main.menus, on the HUD's layer.
#   menus.open("main")                     what is up: "main", "lobby" or "esc" (`base`; "": nothing, one is playing)
#   menus.go("rules")  menus.go("maps", "rot")   a page further in, with what it needs to know; menus.back() is Esc
#   menus.ask("Leave?", "...", [["Stay"], ["Leave", func, "hl"]])   a question; menus.window(title, make) a window of any kind
#   menus.say("Copied.")                   a short message at the foot (over the title, where the foot has buttons); `said` keeps the last one
# A page:
#   menus.pages["rules"] = {"title": "House Rules", "crumb": "Rules", "bg": [-16, 4, 2.0, 0.8, 0.8], "shade": "page", "make": func(ui, arg)}
#     title, sub, crumb, esc: words, or a function that gives them. make: puts the page together on `ui` (menus.body(ui) for the usual place).
#     bg: how the picture behind it lies: x and y in hundredths of the screen, how near, how blurred, how light.
#     lit: whose lamps are on in the scene behind the main menu ("L" heaven's, "R" hell's, "LR"; a button's own: its meta "lit").
#     out: what Esc and the arrow do instead of going back.   bare: no title, no way back shown (it draws its own).
#   What changes while a page is up (a countdown, who is ready): menus.live.append(func), called at once and four times a second.
#   A page is made anew when it is gone to, when the window or the text size changes, and at menus.redraw(). What was typed, the
#   caret and how far down one was stay, for fields and scrolls that have a name.
#   open (instead of make): what gone to it does, for a name that only leads on to another page ("maps").
extends Control

const Kit = preload("res://scripts/menu_kit.gd")
const Progress = preload("res://scripts/progress.gd")
const Kits = preload("res://scripts/prop_kits.gd")

signal changed   # another page is up

var main
var pages := {}
var base := ""
var stack: Array = []      # [[page, what it was told], ...]
var floor_at := 0          # the base's own place in it: what stands before is shown, and asks before one goes there
var said := ""
var live: Array[Callable] = []
var windows: Array = []    # [{title, make, wide, esc, node}, ...], the last one on top

var _copy: BackBufferCopy
var _back: ColorRect
var _page: Control
var _over: Control
var _pill: PanelContainer
var _pill_left := 0.0
var _pill_up := 0          # 1, 2: it stands further up, over the title: something to click lies at the foot
var _pill_new := 0         # frames in which a new message, or a new page under it, is looked at again: the page is still being laid out
var _tick := 0.0
var _size := Vector2.ZERO
var _made: Array = []      # what _page was made for
var _title: Label
var _plate_was := ""
var _tween: Tween


func setup(m, pages: Dictionary) -> void:
	main = m
	name = "Menus"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_copy = BackBufferCopy.new()
	_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(_copy)
	_back = ColorRect.new()
	_back.color = Color(0, 0, 0, 0)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	if DisplayServer.get_name() != "headless":
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/menu_back.gdshader")
		_back.material = mat
	add_child(_back)
	_over = _layer("Windows")
	add_child(_over)
	visible = false
	m.hud_layer.add_child(self)
	for k in pages:
		m.menu_pages[k] = pages[k].new()   # (kept there, or the pages would be gone)
	for k in pages:
		m.menu_pages[k].setup(self)
	resized.connect(measure)


# The window, or the text size, is another: everything again.
func measure() -> void:
	if not is_inside_tree():
		return
	if Kit.measure(get_viewport_rect().size, main.ui_scale) or size != _size:
		_size = size
		redraw()
		for w in windows:
			_make_window(w)


# The drawing's own pixels: 1080 high (1920 wide), more on a wider or a taller screen.
func wide() -> float:
	return get_viewport_rect().size.x / Kit.u


func high() -> float:
	return get_viewport_rect().size.y / Kit.u


# ---------------------------------------------------------------- where one is

# `before`: the way here, [[page, arg], ...], for a base one came to through others (the lobby). `further`: the pages to stand at beyond it.
func open(to: String, before: Array = [], further: Array = []) -> void:
	base = to
	stack = before.duplicate(true)
	floor_at = stack.size()
	stack.append([to, null])
	stack.append_array(further.duplicate(true))
	_shut_all()
	Kit.measure(get_viewport_rect().size, main.ui_scale)
	_size = size
	redraw()
	main._refresh_mouse()


func close() -> void:
	if base == "":
		return
	base = ""
	stack = []
	_drop_pill()
	_shut_all()
	_drop_page()
	main._refresh_mouse()


func go(id: String, arg = null) -> void:
	if base == "":
		return
	var reads := str(pages[id].get("reads", ""))
	if Kits.coming(reads):   # (pressed so soon that its script isn't read yet: that one comes next, and meanwhile the game goes on drawing)
		var way := stack.duplicate()
		Kits.soon(reads)
		while Kits.coming(reads):
			await get_tree().process_frame
		if stack != way:
			return
	if pages[id].has("open"):
		pages[id]["open"].call(arg)
		return
	_shut_all()
	stack.append([id, arg])
	redraw()


# One step back: what Esc and the arrow do.
func back() -> void:
	if not windows.is_empty():
		shut()
	elif base != "":
		var p: Dictionary = pages[stack[-1][0]]
		if p.has("out"):
			p["out"].call(-1)
		elif stack.size() - 1 > floor_at:
			stack.pop_back()
			redraw()


# To a page of the way here (a click on it at the top).
func jump(i: int) -> void:
	if i < floor_at:
		pages[base]["out"].call(i)
	elif i < stack.size() - 1:
		stack.resize(i + 1)
		redraw()


func at(id: String) -> bool:
	return base != "" and stack[-1][0] == id


func has_page(id: String) -> bool:
	return stack.any(func(s): return s[0] == id)


# Is it up, and to be seen?
func shows(which: String) -> bool:
	return base == which and visible


# Nothing to show: out of sight.
func sync() -> void:
	visible = base != ""
	_clear_view(base == "")


# What the play screen writes (the gauges, the toasts, the disguise's name) isn't drawn while a menu is up: it says which side one is on.
# What covers the view stays, above all the blindfold: a look through the paused menu at where the demons hide would be worth a lot.
# Looked at anew on every frame, as a gauge may only be made when it is first needed. What is to be seen over a menu says so itself, with
# set_meta("over_menus", true): anything new is out of sight until somebody has thought about it.
var _view_clear := true

func _clear_view(on: bool) -> void:
	if on and _view_clear:
		return
	_view_clear = on
	var over := false
	for c in main.hud_layer.get_children():
		if c == self:
			over = true
		elif c is CanvasItem and not c is ColorRect and c != main.waiting_game:
			c.visibility_layer = 1 if on or over and c.has_meta("over_menus") else 0


# ---------------------------------------------------------------- the page

func redraw() -> void:
	if base == "" or not is_inside_tree():
		return
	var here: Array = stack[-1]
	var same: bool = _made.size() == 2 and _made[0] == here[0] and typeof(_made[1]) == typeof(here[1]) and _made[1] == here[1]
	var kept := _keep(_page) if same else {}
	_drop_page()
	_made = here.duplicate()
	var p: Dictionary = pages[here[0]]
	_page = _layer("Page")
	add_child(_page)
	move_child(_page, _back.get_index() + 1)
	_paint(p)
	Kit.most = p.get("text", INF)   # (writing no larger than this on a full page)
	p["make"].call(_page, here[1])
	if not p.get("bare", false):
		_title = Kit.title(_of(p, "title"), 76.0)
		put(_page, _title, 0, 90, wide(), 100)
		_fit_title()
		if p.has("sub"):
			var sub := Kit.label(_of(p, "sub"), 28.0)
			sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			put(_page, sub, 0, 186, wide(), 40)
		_way_here()
	else:
		_title = null
	if not p.get("alone", false):
		_plate()
	if p.has("esc") or not p.get("bare", false):
		_foot(_of(p, "esc", "Back"))
	for b in _page.find_children("*", "BaseButton", true, false):
		if b.has_meta("lit"):
			b.mouse_entered.connect(_lamp.bind(str(b.get_meta("lit"))))
			b.mouse_exited.connect(_lamp.bind(""))
	_lamp("")
	_run_live()
	_put_back(_page, kept)
	sync()
	_pill_new = 5
	changed.emit()


func _of(p: Dictionary, what: String, or_else := "") -> String:
	var w = p.get(what, or_else)
	return str(w.call()) if w is Callable else str(w)


func _layer(called: String) -> Control:
	var c := Control.new()
	c.name = called
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _drop_page() -> void:
	live.clear()
	_title = null
	if _page != null:
		remove_child(_page)
		_page.queue_free()
		_page = null


# At a place of the drawing.
func put(on: Control, c: Control, x: float, y: float, w: float, h: float) -> Control:
	on.add_child(c)
	c.position = Vector2(Kit.r(x), Kit.r(y))
	c.size = Vector2(Kit.r(w), Kit.r(h))
	return c


# The usual place of a page, `inside` filling it.
func body(ui: Control, inside: Control, top := 230.0, bottom := 80.0, most := 2040.0) -> Control:
	var w := minf(wide() - 120.0, most)
	return put(ui, inside, (wide() - w) * 0.5, top, w, high() - top - bottom)


# The buttons to the left and right of a menu's middle.
func wings(ui: Control, left: Array, right: Array, bottom: float) -> void:
	var out := maxf(wide() * 0.5 - 1140.0, 44.0)
	var w := minf(500.0 * maxf(Kit.text, 1.0), 560.0)   # (larger text: a little wider, and what is still too long a little smaller)
	for side in [[left, "hv", out, "L"], [right, "hl", wide() - out - w, "R"]]:
		var c := Kit.col(34)
		c.alignment = BoxContainer.ALIGNMENT_END
		for b in side[0]:
			var x := Kit.big(b[0], b[1], b[2], side[1])
			if x.has_meta("says"):
				Kit.fit(x.get_meta("says"), w - 52.0)
			Kit.fit(x.get_meta("words"), w - 52.0)
			x.custom_minimum_size = Vector2(Kit.r(w), Kit.r(130))
			x.set_meta("lit", side[3])
			c.add_child(x)
		put(ui, c, side[2], high() - bottom - 640.0, w, 640)


# Two halves of the screen, one of them heaven's: [words, says, act] each. The writing stands under the chapel and the Den.
func halves(ui: Control, left: Array, right: Array) -> void:
	var w := maxf(wide(), high() * 2.4)
	for side in [[left, "hv", 0.0, wide() * 0.5 - 0.23 * w, "L"], [right, "hl", wide() * 0.5, 0.241 * w, "R"]]:
		var b := Kit.Btn.new()
		b.pressed.connect(side[0][2])
		b.set_meta("lit", side[4])
		b.name = "Half" + side[4]
		for s in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		var words := Kit.col(2)
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(Kit.title(side[0][0], 80.0, side[1]))
		var s := Kit.label(side[0][1], 28.0)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		words.add_child(s)
		put(ui, b, side[2], 200, wide() * 0.5, high() - 200.0)
		var room := minf(2.0 * minf(side[3], wide() * 0.5 - side[3]), 560.0)
		Kit.fit(words.get_child(0), room - 40.0)
		Kit.fit(s, room - 40.0)
		put(b, words, side[3] - room * 0.5, high() - 200.0 - 90.0 - 150.0, room, 150)
		b.set_meta("words", words.get_child(0))
		b.set_meta("half", words)
		b.place_halo(Vector2(side[3], high() - 200.0 - 90.0 - 170.0), Vector2(260, 94))


func _way_here() -> void:
	if stack.size() == 1 and not _of(pages[base], "crumb") != "":
		return
	var strip := PanelContainer.new()
	strip.name = "WayHere"
	strip.add_theme_stylebox_override("panel", Kit.box("dark", 12.0, Vector2(6, 0)))
	var line := Kit.row(4)
	strip.add_child(line)
	var arrow := _crumb("", back)
	arrow.name = "Back"
	arrow.tooltip_text = "Back"
	arrow.custom_minimum_size = Vector2(Kit.r(58), Kit.r(64))
	arrow.draw.connect(func():
		var m: Vector2 = arrow.size * 0.5
		var s := Kit.r(14)
		arrow.draw_colored_polygon([m + Vector2(-s, 0), m + Vector2(s * 0.8, -s), m + Vector2(s * 0.8, s)], Kit.GOLD if arrow.is_hovered() or arrow.has_focus() else Kit.CREAM))
	line.add_child(arrow)
	for i in stack.size():
		if i > 0 and not Kit.plain:
			var and_ := Kit.picture(Kit.art("and"), Vector2(34, 32))
			and_.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(and_)
		var b := _crumb(_of(pages[stack[i][0]], "crumb", _of(pages[stack[i][0]], "title")), jump.bind(i))
		b.name = "Way%d" % i
		if i == stack.size() - 1:
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_color_override("font_color", Kit.PALE)
		line.add_child(b)
	put(_page, strip, _edge(), 26, 10, 64)
	strip.reset_size()


func _crumb(words: String, act: Callable) -> Button:
	var b := Button.new()
	b.text = words
	b.pressed.connect(act)
	for s in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		var e := StyleBoxEmpty.new()
		e.content_margin_left = Kit.r(9)
		e.content_margin_right = Kit.r(9)
		b.add_theme_stylebox_override(s, e)
	b.add_theme_font_override("font", Kit.TitleArt.ui_font())
	b.add_theme_font_size_override("font_size", mini(Kit.f(26), roundi(Kit.r(34))))
	b.add_theme_color_override("font_color", Kit.DIM)
	for c in ["font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Kit.GOLD)
	b.custom_minimum_size.y = Kit.r(64)
	return b


# The bars at the top don't go to the very edges of a very wide screen.
func _edge() -> float:
	return maxf((wide() - 2500.0) * 0.5, 0.0) + 40.0


# ---------- your name plate ----------

# Finished quests to claim, and vouchers to open.
static func waiting() -> int:
	return Progress.claimable() + int(Progress.data()["vouchers"]) + Progress.choices_left()


func _plate() -> void:
	var most: float = Kit.most
	Kit.most = minf(most, 1.5)   # (larger, and it hangs into the page)
	var b := Kit.Btn.new()
	b.name = "Plate"
	b.small = true
	b.tooltip_text = "Your level, quests and vouchers"
	b.pressed.connect(func(): if not at("me"): go("me"))
	Kit.dress(b, "dark", 12.0, Vector2(10, 8))
	var line := Kit.row(16)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(line)
	if not Kit.plain and main.outfit_thumbs != null:
		var face := Kit.photo(main.outfit_thumbs.piece("angel", "head", main.outfits["angel"]["head"]), 10.0)   # (always your angel: which side you are on is nobody's business)
		var seen: TextureRect = face.get_node("Seen")
		seen.offset_top = Kit.r(-4)
		seen.offset_bottom = Kit.r(8)
		face.custom_minimum_size = Vector2(Kit.r(74), Kit.r(74))
		line.add_child(face)
	var words := Kit.col(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(words)
	var called := Kit.label("", 30.0, Kit.CREAM, false, true)
	called.name = "Name"
	called.clip_text = true
	called.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(called)
	var level := Kit.label("", 24.0, Kit.GOLD)
	level.name = "Level"
	words.add_child(level)
	var dot := PanelContainer.new()
	dot.name = "Waiting"
	var round_ := StyleBoxFlat.new()
	round_.bg_color = Kit.EMBER
	round_.set_corner_radius_all(roundi(Kit.r(20)))
	round_.content_margin_left = Kit.r(6)
	round_.content_margin_right = Kit.r(6)
	dot.add_theme_stylebox_override("panel", round_)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n := Kit.label("", 24.0, Color.WHITE, false, true)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dot.add_child(n)
	b.add_child(dot)
	put(_page, b, 0, 26, 200, 90)
	Kit.most = most
	_plate_was = ""
	live.append(func():
		var d := Progress.data()
		var w := waiting()
		var now := "%s|%s|%s" % [main.my_name, d["level"], w]
		if now == _plate_was:
			return
		_plate_was = now
		called.text = main.my_name if main.my_name != "" else "Who are you?"
		called.custom_minimum_size.x = minf(called.get_theme_font("font").get_string_size(called.text, HORIZONTAL_ALIGNMENT_LEFT, -1, called.get_theme_font_size("font_size")).x + 2.0, Kit.r(430))   # (whole at 100 %; a long one in large text is cut, or it reaches the page's name)
		level.text = "Level %d" % int(d["level"])
		n.text = str(w)
		dot.visible = w > 0
		var need := line.get_combined_minimum_size()
		var room := need.x + Kit.r(34)
		var tall := maxf(Kit.r(90), need.y + Kit.r(16))   # (large text: a taller plate, or the name stands out of it)
		b.size = Vector2(room, tall)
		b.position.x = Kit.r(wide() - _edge() - 14.0) - room
		if _title != null:
			_fit_title()
			_title.resized.emit()
		line.position = Vector2(Kit.r(10), Kit.r(8))
		line.size = Vector2(room - Kit.r(20), tall - Kit.r(16))
		dot.custom_minimum_size = Vector2(Kit.r(40), Kit.r(40))
		dot.reset_size()
		dot.position = Vector2(room - dot.size.x * 0.55, Kit.r(-14)))


func _foot(does: String) -> void:
	if does == "":
		return
	var line := Kit.row(9)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(key("Esc"))
	var l := Kit.label(does, 24.0, Kit.DIM)
	l.name = "EscDoes"
	line.add_child(l)
	put(_page, line, _edge(), high() - 58.0, 300, 38)
	line.position.y = minf(line.position.y, Kit.r(high() - 12.0) - line.get_combined_minimum_size().y)   # (big writing: up, not off the screen)


# A key of the keyboard, drawn.
static func key(words: String) -> Control:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.1, 0.07, 0.15, 0.9)
	s.border_color = Color("bfae9e")
	s.set_border_width_all(maxi(roundi(Kit.r(2)), 1))
	s.set_corner_radius_all(roundi(Kit.r(7)))
	s.content_margin_left = Kit.r(10)
	s.content_margin_right = Kit.r(10)
	s.content_margin_top = Kit.r(2)
	s.content_margin_bottom = Kit.r(2)
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(Kit.label(words, 24.0, Kit.CREAM, false, true))
	return p


# ---------- what was typed, and how far down ----------

func _keep(on: Control) -> Dictionary:
	var kept := {}
	if on == null:
		return kept
	var has := get_viewport().gui_get_focus_owner()
	for c in on.find_children("*", "Control", true, false):
		if str(c.name).begins_with("@"):
			continue
		if c is ScrollContainer:
			kept[str(c.name)] = {"down": c.scroll_vertical}
		elif c is LineEdit:
			kept[str(c.name)] = {"text": c.text, "caret": c.caret_column}
		if c == has:
			kept["focus"] = str(c.name)
	return kept


func _put_back(on: Control, kept: Dictionary) -> void:
	for n in kept:
		var c := on.find_child(str(kept[n]) if n == "focus" else n, true, false)
		if c == null:
			continue
		if n == "focus":
			(c as Control).grab_focus()
			if c is LineEdit:
				c.edit()
				c.caret_column = kept.get(str(c.name), {}).get("caret", 0)
		elif c is LineEdit and not c.has_meta("fresh"):
			c.text = kept[n]["text"]
			c.caret_column = kept[n]["caret"]
		elif c is ScrollContainer and kept[n]["down"] > 0:
			var bar: VScrollBar = c.get_v_scroll_bar()
			bar.changed.connect(func(): c.scroll_vertical = kept[n]["down"], CONNECT_ONE_SHOT)


# ---------------------------------------------------------------- the picture behind it

const SHADES := {"main": Vector3(1, 0, 0), "doors": Vector3(0, 1, 0), "page": Vector3(0, 0, 1), "none": Vector3.ZERO}

func _paint(p: Dictionary) -> void:
	var mat := _back.material as ShaderMaterial
	if mat == null:
		return
	var b: Array = p.get("bg", [0, 0, 1.06, 0.6, 0.8]) if base != "esc" else [0, 0, 1.0, 0.25, 1.0]
	var more := maxf(1.0, 2.4 * high() / wide())   # (the title's picture keeps its height: on a narrower screen its sides are further out)
	var to := {"look": Vector3(b[0] * 0.01 * more, b[1] * 0.01, b[2]), "blur": float(b[3] if b.size() > 3 else 0.0) * 0.01, "light": float(b[4] if b.size() > 4 else 1.0),
			"shade": SHADES[p.get("shade", "page") if base == "main" else "page"]}
	if _tween != null:
		_tween.kill()
	if mat.get_shader_parameter("look") == null or not visible:
		for k in to:
			mat.set_shader_parameter(k, to[k])
		return
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for k in to:
		_tween.tween_property(mat, "shader_parameter/" + k, to[k], 0.9 if k == "look" else 0.5)


# Heaven's lamps (L) or hell's (R) while something of theirs is pointed at, in the scene behind the main menu. (`lit` of a page: which are
# on when nothing is.)
func _lamp(which: String) -> void:
	if main.title_screen != null and main.title_screen.stage != null and not _made.is_empty():
		if which == "":
			which = pages[_made[0]].get("lit", "")
		main.title_screen.stage.want = Vector2(1.0 if "L" in which else 0.0, 1.0 if "R" in which else 0.0)


# ---------------------------------------------------------------- windows

# `make`: gets a box to fill. `esc`: what leaving it does besides.
func window(title: String, make: Callable, wide_ := 840.0, look := "seam", esc := Callable()) -> void:
	var w := {"title": title, "make": make, "wide": wide_, "look": look, "esc": esc, "node": null}
	windows.append(w)
	_make_window(w)
	_pill_left = 0.0


# The window on top once more, after something in it changed.
func again() -> void:
	if not windows.is_empty():
		_make_window(windows[-1])


func _make_window(w: Dictionary) -> void:
	var kept := {}
	if w["node"] != null:
		kept = _keep(w["node"])
		_over.remove_child(w["node"])
		w["node"].queue_free()
	var all := _layer("Window")
	w["node"] = all
	all.z_index = 20 * (windows.find(w) + 1)   # (over the halos and horns of what lies under it: they have a z of their own)
	all.mouse_filter = Control.MOUSE_FILTER_STOP
	var dark := ColorRect.new()
	dark.color = Color(0.03, 0.02, 0.055, 0.72)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_child(dark)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_child(mid)
	var box := Kit.col(20)
	Kit.fill(box)
	var parts_ := Kit.col(10)
	if w["title"] != "":
		parts_.add_child(Kit.title(w["title"], 60.0, w["look"]))
	var s := Kit.scroll(box, "window", 22.0)
	parts_.add_child(s)
	var p := Kit.panel(parts_, "window", Vector2(44, 34))
	mid.add_child(p)
	_over.add_child(all)
	w["make"].call(box)
	var foot: Control = box.get_node_or_null("Foot")   # (a last row of that name stays in sight while the rest scrolls)
	var under: MarginContainer = null
	if foot != null:
		box.remove_child(foot)
		under = MarginContainer.new()
		under.add_theme_constant_override("margin_left", roundi(Kit.r(10)))
		under.add_theme_constant_override("margin_right", roundi(Kit.r(16)))
		under.add_child(foot)
		parts_.add_child(under)
	var fit := func():
		var need := box.get_combined_minimum_size() + Vector2(Kit.r(26), Kit.r(36))
		var low := under.get_combined_minimum_size().y if under != null else 0.0
		s.custom_minimum_size = Vector2(maxf(need.x, Kit.r(minf(w["wide"], wide() - 160.0))), minf(need.y + 1.0, Kit.r(high() - 220.0) - low))
	box.minimum_size_changed.connect(fit)
	if under != null:
		under.minimum_size_changed.connect(fit)
	fit.call()
	_put_back(all, kept)


func shut() -> void:
	if windows.is_empty():
		return
	var w: Dictionary = windows.pop_back()
	_over.remove_child(w["node"])
	w["node"].queue_free()
	if w["esc"].is_valid():
		w["esc"].call()


func _shut_all() -> void:
	for w in windows:
		_over.remove_child(w["node"])
		w["node"].queue_free()
	windows.clear()


# `buttons`: [words, what it does (after the window is gone), look]. Esc is the first one of them without anything to do.
func ask(title: String, words: String, buttons: Array, look := "seam", esc := Callable()) -> void:
	window(title, func(box: VBoxContainer):
		var l := Kit.label(words, 28.0, Kit.CREAM, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
		box.add_child(answers(buttons)), 840.0, look, esc)


# A row of a window's buttons.
func answers(buttons: Array) -> Control:
	var line := Kit.row(34)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	for b in buttons:
		var x := Kit.btn(b[0], func():
			_drop_top()
			if b.size() > 1 and b[1].is_valid():
				b[1].call(), b[2] if b.size() > 2 else "mix")
		x.custom_minimum_size = Vector2(Kit.r(200), Kit.r(62))
		line.add_child(x)
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_top", roundi(Kit.r(26)))
	room.add_child(line)
	return room


# (as shut(), without what Esc would do)
func _drop_top() -> void:
	if not windows.is_empty():
		windows[-1]["esc"] = Callable()
		shut()


func say(words: String, seconds := 5.0) -> void:
	said = words
	_drop_pill()
	if words == "" or base == "" or not is_inside_tree():
		return
	_pill = PanelContainer.new()
	_pill.add_theme_stylebox_override("panel", Kit.box("on", 14.0, Vector2(30, 14)))
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill.z_index = 1000
	var l := Kit.label(words, 28.0, Kit.CREAM, false, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pill.add_child(l)
	add_child(_pill)
	if l.get_combined_minimum_size().x > Kit.r(minf(1200.0, wide() - 200.0)):
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = Kit.r(minf(1200.0, wide() - 200.0))
	_pill.reset_size()
	_pill.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_KEEP_SIZE, roundi(Kit.r(26)))
	_pill_left = seconds
	_pill_up = 0
	_pill_new = 5
	_at_the_foot()
	_out_of_the_way()


func _drop_pill() -> void:
	if _pill != null:
		_pill.queue_free()
		_pill = null
		if _title != null:
			_title.modulate.a = 1.0


# What lies at the foot of the screen, over the page: a short message, the countdown to the next round (next_round.gd) and the strip after a
# round (voucher_panel.gd). The message stands above the countdown, or in the title's place where that would cover something to click. The
# strip is to be seen over the lobby and over the game itself, where nothing of a page lies under it; it waits while there is a message or
# anything else is up.
func _at_the_foot() -> void:
	var counts: bool = visible and main.next_round != null and main.next_round.visible
	if _pill != null:
		_pill.position.y = size.y - _pill.size.y - (Kit.r(26) if not counts else Kit.r(24) + main.next_round.size.y)
		if _pill_up > 0:   # (the main menu has no title: over Play a Game, or above the buttons at the sides too when it is a long one)
			_pill.position.y = maxf(Kit.r(140) - _pill.size.y * 0.5, Kit.r(94)) if _title != null else Kit.r(high() - (359.0 if _pill_up == 1 else 440.0)) - _pill.size.y
		if _title != null:
			_title.modulate.a = 1.0 - _pill.modulate.a if _pill_up > 0 else 1.0
	var view := get_viewport()
	var strip = view.get_meta("award_strip") if view.has_meta("award_strip") else null
	if strip != null and is_instance_valid(strip):
		strip.visible = _pill == null and not counts and (base == "" and main.mode != "editor"
				or at("lobby") and windows.is_empty() and (main.vote_screen == null or not main.vote_screen.visible))


# Is there anything to click under the message? Then it stands elsewhere, and stays there as long as nothing to click comes to lie under it.
func _out_of_the_way() -> void:
	if _pill == null or base == "" or not _on_something():
		return
	for at in [1, 2, 0]:   # (0: it is no better up there, with a high window)
		_pill_up = at
		_at_the_foot()
		if not _on_something():
			return


func _on_something() -> bool:
	var there := _pill.get_global_rect().grow(-Kit.r(6))
	var on: Node = windows[-1]["node"] if not windows.is_empty() else _page
	if on == null:
		return false
	for c: Control in on.find_children("*", "Control", true, false):
		if not (c is BaseButton or c is LineEdit or c is Slider) or not c.is_visible_in_tree() or c.is_queued_for_deletion():
			continue
		var at: Rect2 = (c.get_meta("half") if c.has_meta("half") else c).get_global_rect()   # (a half of the screen: its writing)
		var p := c.get_parent()
		while p != on and at.has_area():
			if p is ScrollContainer:
				at = at.intersection(p.get_global_rect()) if at.intersects(p.get_global_rect()) else Rect2()
			p = p.get_parent()
		if at.has_area() and at.intersects(there):
			return true
	return false


# ---------------------------------------------------------------- all the time

func _process(delta: float) -> void:
	sync()
	_at_the_foot()
	if not visible:
		return
	if _pill != null:
		_pill_left -= delta
		_pill.modulate.a = clampf(_pill_left * 3.0, 0.0, 1.0)
		if _pill_left <= 0.0:
			_drop_pill()
		elif _pill_new > 0:
			_pill_new -= 1
			_out_of_the_way()
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.25
		_run_live()
		_out_of_the_way()


# Something about the room changed: what stands on the page, now.
func refresh() -> void:
	_run_live()


func _run_live() -> void:
	Kit.most = pages[_made[0]].get("text", INF) if not _made.is_empty() else INF
	for l in live.duplicate():
		if l.is_valid():
			l.call()
	if _title != null and not _made.is_empty():
		var t := _of(pages[_made[0]], "title")
		if t != _title.text:
			_title.text = t
			_fit_title()
			_title.resized.emit()   # (the colors run over the words)
	Kit.most = INF


# A long name's room: smaller letters, or it runs under the plate at the right.
func _fit_title() -> void:
	var long := _title.get_theme_font("font").get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.f(76.0)).x
	var share := minf(1.0, Kit.r(wide() - 940.0) / maxf(long, 1.0))
	var plate: Control = _page.find_child("Plate", true, false)
	if plate != null and plate.position.y + plate.size.y > Kit.r(90.0 if share == 1.0 else 118.0):   # (smaller letters stand lower)
		share = minf(share, maxf(2.0 * (plate.position.x - Kit.r(wide() * 0.5 + 24.0)), Kit.r(300)) / maxf(long, 1.0))
	_title.add_theme_font_size_override("font_size", floori(Kit.f(76.0) * share))
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if share < 1.0 else VERTICAL_ALIGNMENT_TOP


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_ESCAPE:
		esc()
		get_viewport().set_input_as_handled()
	elif get_viewport().gui_get_focus_owner() == null and event.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_TAB]:
		_first()   # (from here on the arrows work)
		get_viewport().set_input_as_handled()


func esc() -> void:
	var gifts = get_viewport().get_meta("rewards_panel") if get_viewport().has_meta("rewards_panel") else null
	var typing := get_viewport().gui_get_focus_owner()
	if gifts != null and is_instance_valid(gifts) and gifts.visible:
		gifts.visible = false
	elif windows.is_empty() and typing is LineEdit and typing.name == "Chat":
		typing.release_focus()
	else:
		back()


func _first() -> void:
	for on in ([windows[-1]["node"]] if not windows.is_empty() else [_page]):
		for c in on.find_children("*", "BaseButton", true, false):
			if c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree() and not c.disabled and not c.name in ["Back", "Plate"] and not str(c.name).begins_with("Way"):
				c.grab_focus()
				return


# ---------------------------------------------------------------- for the tests and tools

func _writing(on: Node) -> Array:
	var out := []
	for c in on.find_children("*", "Control", true, false):
		if (c is Label or c is Button) and c.text != "":
			var seen := true
			var up: Node = c
			while up != self and up is Control:
				seen = seen and up.visible
				up = up.get_parent()
			if seen:
				out.append(c.text)
	return out


# Everything that can be read now, windows first.
func words() -> String:
	var out := []
	for w in windows:
		out += _writing(w["node"])
	if _page != null:
		out += _writing(_page)
	return "\n".join(out)


# The button with these words on it (on the window on top, if there is one), or null.
func button(called: String) -> BaseButton:
	var on: Node = windows[-1]["node"] if not windows.is_empty() else _page
	if on == null:
		return null
	for b in on.find_children("*", "BaseButton", true, false):
		if b.is_queued_for_deletion():
			continue
		if b is Button and b.text == called:
			return b
		if b.has_meta("words") and is_instance_valid(b.get_meta("words")) and b.get_meta("words").text == called:
			return b
	return null


func press(called: String) -> bool:
	var b := button(called)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


# What is past the edge of the screen, cut short, or lies over another button (on the page, or the window on top): "" when all is well.
# What scrolls may be longer than its box, never wider.
func overflow() -> String:
	var on: Node = windows[-1]["node"] if not windows.is_empty() else _page
	if on == null:
		return "nothing there"
	var bad := []
	var all := get_global_rect().grow(1.0)
	var buttons := []
	for c: Control in on.find_children("*", "Control", true, false):
		if c.is_queued_for_deletion() or not c.is_visible_in_tree() or c.size.x * c.size.y <= 0.0 or not (c is Label or c is BaseButton or c is LineEdit or c is PanelContainer):
			continue
		var at := c.get_global_rect()
		var scrolls := false
		var p := c.get_parent()
		while p != null and p != on:
			scrolls = scrolls or p is ScrollContainer
			if p is ScrollContainer or (p is Control and p.clip_contents):
				at = at.intersection(p.get_global_rect()) if at.intersects(p.get_global_rect()) else Rect2()
			p = p.get_parent()
		if at.size.x * at.size.y <= 0.0:
			continue
		var called: String = str(c.get("text")) if "text" in c and str(c.get("text")) != "" else c.get_meta("words").text if c.has_meta("words") and is_instance_valid(c.get_meta("words")) else str(c.name)
		if not all.encloses(at):
			bad.append("%s past the screen (%s of %s)" % [called, Rect2i(at), Rect2i(all)])
		var font: Font = c.get_theme_font("font") if not c is PanelContainer else null
		if c is Button and c.text != "" and not c.clip_text:
			var most := 0.0
			for l: String in c.text.split("\n"):
				most = maxf(most, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x)
			if most > c.size.x - c.get_theme_stylebox("normal").get_minimum_size().x + 1.0:
				bad.append("the button \"%s\" is cut short" % called)
		elif c is Label and c.text != "" and not c.clip_text and c.autowrap_mode == TextServer.AUTOWRAP_OFF and c.get_minimum_size().x > c.size.x + 1.0:
			bad.append("\"%s\" is cut short" % called)
		if c is BaseButton or c is LineEdit:
			if c.has_meta("half"):   # (a half of the screen: other buttons may stand on it, but not on its writing)
				at = c.get_meta("half").get_global_rect()
			for b in buttons:
				if b[0].intersection(at).get_area() > 4.0 and not b[1].is_ancestor_of(c) and not c.is_ancestor_of(b[1]):
					bad.append("\"%s\" lies over \"%s\"" % [called, b[2]])
			buttons.append([at, c, called])
	return "; ".join(bad)
