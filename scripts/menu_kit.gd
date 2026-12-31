# The look every menu shares (Dec 28): heaven on the left, hell on the right, a halo over what you point at, horns on what you
# chose, and big writing. Sizes are the drawing's: a 1920x1080 screen, r(100) = 100 of its pixels, scaled by the smaller side.
# f() is for writing, which also follows the player's text size. The pages are put together by menu_frame.gd.
# (No class_name: use it through `const Kit = preload("res://scripts/menu_kit.gd")`.)
extends RefCounted

const TitleArt = preload("res://scripts/title_art.gd")
const ART := "res://assets/menu/"

const GOLD := Color("ffd161")
const PALE := Color("fff0bd")
const EMBER := Color("ff6a2a")
const HOT := Color("ff9a5c")
const MINT := Color("9ff0cf")
const INK := Color("120d1c")
const CREAM := Color("fff3de")
const DIM := Color("d9c9bd")
const BROWN := Color("2a1306")     # writing on gold

# look -> [across (else down), fill stops, border stops, how solid]
const LOOKS := {
	"mix": [true, [["26305f", 0.0], ["1c1530", 0.45], ["1e1220", 0.6], ["3c1717", 1.0]], [["c9a24e", 0.0], ["8a6a4a", 0.5], ["a63a1c", 1.0]], 1.0],
	"hv": [false, [["34428a", 0.0], ["1f2756", 1.0]], [["ffe9a8", 0.0], ["c08f34", 1.0]], 1.0],
	"hl": [false, [["5d1f18", 0.0], ["2b0f14", 1.0]], [["ff9550", 0.0], ["8f2410", 1.0]], 1.0],
	"go": [false, [["ffe48f", 0.0], ["f6b437", 0.55], ["e8862a", 1.0]], [["fff7d6", 0.0], ["b5501a", 1.0]], 1.0],
	"on": [false, [["7a2a12", 0.0], ["431410", 1.0]], [["ffd161", 0.0], ["ff6a2a", 1.0]], 1.0],
	"panel": [true, [["1c224c", 0.0], ["140e1e", 0.45], ["180d18", 0.6], ["381412", 1.0]], [["e9c164", 0.0], ["7d6150", 0.5], ["c2461f", 1.0]], 0.94],
	"panel_hv": [false, [["2a3676", 0.0], ["161a3c", 1.0]], [["ffe9a8", 0.0], ["a97b2c", 1.0]], 0.94],
	"panel_hl": [false, [["541c16", 0.0], ["220c12", 1.0]], [["ff9550", 0.0], ["7d1f0e", 1.0]], 0.94],
	"dark": [false, [["0e0916", 0.0], ["0e0916", 1.0]], [], 0.74],
	"window": [true, [["1c224c", 0.0], ["140e1e", 0.45], ["180d18", 0.6], ["381412", 1.0]], [["e9c164", 0.0], ["7d6150", 0.5], ["c2461f", 1.0]], 1.0],   # ("panel", and nothing shows through)
}

static var u := 1.0        # one of the drawing's pixels, in the canvas' own
static var text := 1.0     # the player's text size
static var most := INF       # ...but no larger than this on the page being made (the lobby is full: menu_frame.gd redraw)
static var plain := false  # without a window: nothing is drawn, so nothing is painted either
static var _made := {}     # pictures of the boxes, by look and size


# True when something changed: the page has to be made again. `room`: the visible rect, already divided by the text size.
static func measure(room: Vector2, text_size: float) -> bool:
	plain = DisplayServer.get_name() == "headless"
	var to := maxf(minf(room.x / 1920.0, room.y / 1080.0), 0.2)
	if is_equal_approx(to, u) and is_equal_approx(text_size, text):
		return false
	u = to
	text = text_size
	_made.clear()
	return true


static func r(n: float) -> float:
	return n * u


# How many real pixels of the screen that is.
static func on_screen(n: float) -> int:
	return maxi(roundi(n * u * text), 8)


# Writing. The text size works in full on what one reads, and on headings (big already) by less, or they leave the screen.
static func f(n: float) -> int:
	var t := minf(text, most)
	var more := t if n <= 32.0 else 1.0 + (t - 1.0) * 0.35
	return maxi(roundi(n * u * more), 8)


static func art(name: String) -> Texture2D:
	return load(ART + name + ".webp")


# ---------- boxes ----------
static func _stops(list: Array) -> String:
	return "".join(list.map(func(s): return "<stop offset='%s' stop-color='#%s'/>" % [s[1], s[0]]))


static func box(look: String, radius := 14.0, pad := Vector2(24, 12), bright := 1.0) -> StyleBox:
	if plain:
		var e := StyleBoxEmpty.new()
		_pad(e, pad)
		return e
	var key := "%s %s" % [look, radius]
	if not _made.has(key):
		var l: Array = LOOKS[look]
		var turn := "x2='1' y2='0'" if l[0] else "x2='0' y2='1'"
		var line := "" if l[2].is_empty() else " stroke='url(#b)' stroke-width='2.5'"
		_made[key] = DPITexture.create_from_string(("<svg xmlns='http://www.w3.org/2000/svg' width='160' height='120'><defs>"
				+ "<linearGradient id='a' %s>%s</linearGradient><linearGradient id='b' %s>%s</linearGradient></defs>"
				+ "<rect x='1.25' y='1.25' width='157.5' height='117.5' rx='%s' fill='url(#a)' fill-opacity='%s'%s/></svg>")
				% [turn, _stops(l[1]), turn, _stops(l[2]), radius, l[3], line], u)
	var s := StyleBoxTexture.new()
	s.texture = _made[key]
	s.set_texture_margin_all(ceilf(r(radius + 2.0)))
	s.modulate_color = Color(bright, bright, bright)
	_pad(s, pad)
	return s


static func _pad(s: StyleBox, pad: Vector2) -> void:
	s.content_margin_left = r(pad.x)
	s.content_margin_right = r(pad.x)
	s.content_margin_top = r(pad.y)
	s.content_margin_bottom = r(pad.y)


# ---------- writing ----------
static func label(words: String, size := 26.0, color := CREAM, wrap := false, bold := false) -> Label:
	var l := Label.new()
	l.text = words
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", TitleArt.font(TitleArt.UI_FONT_PATH if bold else TitleArt.UI_FONT_LIGHT_PATH))
	l.add_theme_font_size_override("font_size", f(size))
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


# Smaller letters, if the words are longer than `room` (layout pixels).
static func fit(l: Control, room: float) -> void:
	var size := l.get_theme_font_size("font_size")
	var wide := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if wide > r(room):
		l.add_theme_font_size_override("font_size", maxi(floori(size * r(room) / wide), 8))


# The carved letters, one color.
static func carved(words: String, size := 40.0, color := CREAM) -> Label:
	var l := label(words, size, color)
	l.add_theme_font_override("font", TitleArt.logo_font())
	return l


const SEAM := [Color("ffe9a8"), Color("ffd161"), Color("ff9a3c"), Color("f0512a")]          # gold to ember, across
const HEAVEN := [Color("fff6cf"), Color("ffd25f"), Color("ffc24a"), Color("e79a25")]        # down
const HELL := [Color("ffe3b4"), Color("ff8b3d"), Color("f2622b"), Color("e2391a")]
const EARTH := [Color("ffffff"), Color("bdf5df"), Color("86dfbf"), Color("4fc6a0")]
static var _paint: Shader

# ...and with a run of colors inside a dark edge: the title of a page, a door's name.
static func title(words: String, size := 76.0, look := "seam") -> Label:
	var l := carved(words, size, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", roundi(f(size) * 0.17))
	l.add_theme_color_override("font_outline_color", Color("1b1024"))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	l.add_theme_constant_override("shadow_offset_y", roundi(r(5)))
	l.add_theme_constant_override("shadow_offset_x", 0)
	if plain:
		return l
	if _paint == null:
		_paint = Shader.new()
		_paint.code = """shader_type canvas_item;
uniform vec4 c0 : source_color; uniform vec4 c1 : source_color; uniform vec4 c2 : source_color; uniform vec4 c3 : source_color;
uniform float from = 0.0; uniform float to = 1.0; uniform bool across = true;
varying vec2 p;
void vertex() { p = VERTEX; }
void fragment() {
	float k = clamp(((across ? p.x : p.y) - from) / max(to - from, 1.0), 0.0, 1.0);
	vec3 c = k < 0.38 ? mix(c0.rgb, c1.rgb, k / 0.38) : k < 0.66 ? mix(c1.rgb, c2.rgb, (k - 0.38) / 0.28) : mix(c2.rgb, c3.rgb, (k - 0.66) / 0.34);
	COLOR.rgb = mix(COLOR.rgb, c, step(0.9, min(COLOR.r, min(COLOR.g, COLOR.b))));
}"""
	var m := ShaderMaterial.new()
	m.shader = _paint
	var run: Array = {"seam": SEAM, "hv": HEAVEN, "hl": HELL, "mint": EARTH}[look]
	for i in 4:
		m.set_shader_parameter("c%d" % i, run[i])
	m.set_shader_parameter("across", look == "seam")
	l.material = m
	var place := func():
		var wide := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
		var at := (l.size.x - wide) * 0.5
		m.set_shader_parameter("from", at if look == "seam" else l.size.y * 0.12)
		m.set_shader_parameter("to", at + wide if look == "seam" else l.size.y * 0.88)
	l.resized.connect(place)
	return l


# ---------- buttons ----------
# A button with the halo and the horns. Its words are children when there is more than one line of them (say()).
class Btn extends Button:
	var chosen := false
	var _halo: TextureRect
	var _horns := []
	var _show: Tween
	var small := false
	var _halo_at := Vector2.INF        # (where it is wanted, if not in the middle over the button; layout sizes)
	var _halo_size := Vector2.ZERO

	func _ready() -> void:
		mouse_entered.connect(_point.bind(true))
		mouse_exited.connect(_point.bind(false))
		focus_entered.connect(func(): _point(has_focus(true)))
		focus_exited.connect(_point.bind(false))

	func _point(on: bool) -> void:
		var kit = load("res://scripts/menu_kit.gd")
		if kit.plain or disabled:
			return
		var big: Vector2 = _halo_size if _halo_size != Vector2.ZERO else Vector2(80, 29) if small else Vector2(200, 72) if size.y > kit.r(160) else Vector2(110, 40)
		if _halo == null:
			_halo = kit.picture(kit.art("halo"), big)
			_halo.modulate.a = 0.0
			_halo.z_index = 6
			add_child(_halo)
		_halo.position.x = (size.x - kit.r(big.x)) * 0.5 if _halo_at == Vector2.INF else kit.r(_halo_at.x - big.x * 0.5)
		var from: float = 0.0 if _halo_at == Vector2.INF else kit.r(_halo_at.y)
		if _show:
			_show.kill()
		_show = create_tween().set_parallel()
		_show.tween_property(_halo, "modulate:a", 1.0 if on else 0.0, 0.16)
		_show.tween_property(_halo, "position:y", from - kit.r(big.y) * (0.88 if on else 1.25), 0.2)

	# Its middle and its size, in the drawing's pixels.
	func place_halo(at: Vector2, how_big: Vector2) -> void:
		_halo_at = at
		_halo_size = how_big

	func choose(on: bool) -> void:
		chosen = on
		var kit = load("res://scripts/menu_kit.gd")
		if kit.plain:
			return
		if on and _horns.is_empty():
			var tall := 26.0 if small else 39.0
			for side in ["hornl", "hornr"]:
				var h: TextureRect = kit.picture(kit.art(side), Vector2(tall * 122.0 / 199.0, tall))
				h.z_index = 4
				add_child(h)
				_horns.append(h)
			resized.connect(_put_horns)
			_put_horns()
		for h in _horns:
			h.visible = on

	func _put_horns() -> void:
		var kit = load("res://scripts/menu_kit.gd")
		var s: Vector2 = _horns[0].custom_minimum_size
		var out: float = kit.r(4.0 if small else 7.0)
		_horns[0].position = Vector2(-out, -s.y * 0.85)
		_horns[1].position = Vector2(size.x + out - s.x, -s.y * 0.85)


static func picture(t: Texture2D, size: Vector2, cover := false) -> TextureRect:
	var p := TextureRect.new()
	p.texture = t
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.custom_minimum_size = Vector2(r(size.x), r(size.y))
	p.size = p.custom_minimum_size
	return p


static func dress(b: Button, look := "mix", radius := 14.0, pad := Vector2(24, 12), size := 26.0) -> void:
	b.add_theme_stylebox_override("normal", box(look, radius, pad))
	for s in ["hover", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(s, box(look, radius, pad, 1.2) if s != "focus" else StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", box(look, radius, pad, 0.85))
	b.add_theme_stylebox_override("disabled", box(look, radius, pad, 0.45))
	var ink := BROWN if look == "go" else CREAM
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, ink)
	b.add_theme_color_override("font_disabled_color", Color(ink, 0.45))
	b.add_theme_font_override("font", TitleArt.ui_font())
	b.add_theme_font_size_override("font_size", f(size))


# The ordinary button. `on`: chosen (horns).
static func btn(words: String, act: Callable, look := "mix", on := false, tip := "") -> Btn:
	var b := Btn.new()
	b.small = true
	b.text = words
	b.tooltip_text = tip
	b.pressed.connect(act)
	dress(b, "on" if on else look, 11.0, Vector2(18, 9))
	if on:
		b.choose(true)
	return b


# A big one: carved words, a quiet line under them.
static func big(words: String, says: String, act: Callable, look := "mix", size := 50.0, middle := false) -> Btn:
	var b := Btn.new()
	b.pressed.connect(act)
	dress(b, look, 24.0 if look == "go" else 14.0, Vector2(26, 14))
	var c := col(0)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.offset_left = r(24)
	c.offset_right = -r(24)
	b.add_child(c)
	var ink := BROWN if look == "go" else CREAM
	c.add_child(carved(words, size, ink))
	if says != "":
		c.add_child(label(says, 25.0, Color("5b2c0c") if look == "go" else DIM))
	for l: Label in c.get_children():
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if middle else HORIZONTAL_ALIGNMENT_LEFT
	var fit := func(): b.custom_minimum_size = b.custom_minimum_size.max(c.get_combined_minimum_size() + Vector2(r(52), r(28)))
	c.minimum_size_changed.connect(fit)
	fit.call()
	if look == "go":
		glow(b)
	b.set_meta("words", c.get_child(0))
	b.set_meta("says", c.get_child(1) if says != "" else null)
	return b


# Light around a golden button, breathing.
static func glow(b: Control) -> void:
	if plain:
		return
	var g := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1.0, 0.65, 0.2, 0.0)
	s.set_corner_radius_all(roundi(r(24)))
	s.shadow_color = Color(1.0, 0.62, 0.18, 0.5)
	s.shadow_size = roundi(r(34))
	s.draw_center = false
	g.add_theme_stylebox_override("panel", s)
	g.show_behind_parent = true
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, roundi(r(6)))
	b.add_child(g)
	b.move_child(g, 0)
	g.tree_entered.connect(func():
		var t := g.create_tween().set_loops()
		t.tween_property(g, "modulate:a", 0.45, 1.3).set_trans(Tween.TRANS_SINE)
		t.tween_property(g, "modulate:a", 1.0, 1.3).set_trans(Tween.TRANS_SINE), CONNECT_ONE_SHOT)


# ---------- laying things out ----------
static func row(gap := 24.0) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", roundi(r(gap)))
	return b


static func col(gap := 24.0) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", roundi(r(gap)))
	return b


static func grid(columns: int, gap := Vector2(18, 30)) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", roundi(r(gap.x)))
	g.add_theme_constant_override("v_separation", roundi(r(gap.y)))
	return g


static func fill(c: Control, share := 1.0) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = share
	return c


static func tall(c: Control) -> Control:
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


static func panel(inside: Control, look := "panel", pad := Vector2(30, 26)) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(look, 20.0, pad))
	p.add_child(inside)
	return p


# `keep`: by this name the frame finds how far down it was, when the page is made again.
static func scroll(inside: Control, keep: String, top := 34.0) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.name = "Keep_" + keep.validate_node_name()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.follow_focus = true
	var m := MarginContainer.new()   # (room for the halos and horns that stick out)
	for side in [["left", 10.0], ["right", 16.0], ["top", top], ["bottom", 14.0]]:
		m.add_theme_constant_override("margin_" + side[0], roundi(r(side[1])))
	fill(tall(m))
	m.add_child(inside)
	s.add_child(m)
	show_bar(s)
	return s


# A bar one sees at once: a gold handle in a dark groove (Godot's own is a thin gray line that nobody noticed). It is only there when
# there is more than fits.
static func show_bar(s: ScrollContainer, wide := 14.0) -> void:
	var bar := s.get_v_scroll_bar()
	for of in [["scroll", Color(0, 0, 0, 0.5)], ["scroll_focus", Color(0, 0, 0, 0.5)], ["grabber", Color(GOLD, 0.75)], ["grabber_highlight", GOLD], ["grabber_pressed", PALE]]:
		var b := StyleBoxFlat.new()
		b.bg_color = of[1]
		b.set_corner_radius_all(ceili(wide * 0.5 * u))
		b.set_content_margin_all(0.0)
		b.content_margin_left = maxf(wide * 0.5 * u, 4.0)
		b.content_margin_right = b.content_margin_left
		bar.add_theme_stylebox_override(of[0], b)


static func line() -> Control:
	var l := ColorRect.new()
	l.custom_minimum_size.y = maxf(r(1.5), 1.0)
	l.color = Color(1, 1, 1, 0.12)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# ---------- settings, rules ----------
# One line of a page of settings: its name, what it does, what sets it.
static func setting(name: String, says: String, what: Control) -> Control:
	var all := col(9)
	var b := row(20)
	all.add_child(b)
	var words := col(2)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fill(words)
	words.add_child(label(name, 29.0, CREAM, true, true))
	if says != "":
		words.add_child(label(says, 24.0, DIM, true))
	b.add_child(words)
	what.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_child(what)
	all.add_child(line())
	return all


# - value +. `step` gets -1 or 1. `changed`: not as standard (orange).
static func stepper(value: String, step: Callable, changed := false) -> HBoxContainer:
	var b := row(8)
	for d in [-1, 1]:
		var s := Button.new()
		s.name = "Less" if d < 0 else "More"
		s.text = "–" if d < 0 else "+"
		s.pressed.connect(func(): step.call(d))
		dress(s, "mix", 12.0, Vector2(6, 2), 32.0)
		s.custom_minimum_size = Vector2(maxf(r(56), f(26) * 1.6), maxf(r(56), f(26) * 1.6))
		b.add_child(s)
	var v := label(value, 30.0, Color("ffae5c") if changed else CREAM, false, true)
	v.name = "Value"
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.custom_minimum_size.x = r(150)
	b.add_child(v)
	b.move_child(v, 1)
	return b


# On or off, with a little halo for a knob. `act` gets the new state.
class Switch extends Button:
	func _init(on: bool, act: Callable) -> void:
		toggle_mode = true
		button_pressed = on
		focus_mode = Control.FOCUS_ALL
		var kit = load("res://scripts/menu_kit.gd")
		custom_minimum_size = Vector2(kit.r(120), kit.r(58))
		for s in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		toggled.connect(func(now):
			queue_redraw()
			act.call(now))

	func _draw() -> void:
		var kit = load("res://scripts/menu_kit.gd")
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(roundi(size.y * 0.5))
		s.set_border_width_all(maxi(roundi(kit.r(3)), 1))
		s.bg_color = Color("a53a16") if button_pressed else Color("1a1222")
		s.border_color = kit.GOLD if button_pressed or is_hovered() or has_focus() else Color("8a6a4a")
		draw_style_box(s, Rect2(Vector2.ZERO, size))
		var at := Vector2(size.x - size.y * 0.5 if button_pressed else size.y * 0.5, size.y * 0.5)
		if button_pressed:
			draw_circle(at, size.y * 0.3, kit.PALE, true, -1.0, true)
		draw_arc(at, size.y * 0.3, 0.0, TAU, 40, kit.GOLD if button_pressed else Color("8d7d74"), size.y * 0.13, true)


static func switch(on: bool, act: Callable) -> Switch:
	return Switch.new(on, act)


# One of a few: [[value, words], ...]. `act` gets the value.
static func choice(of: Array, now, act: Callable, most := 1150.0) -> HFlowContainer:
	var b := HFlowContainer.new()
	b.add_theme_constant_override("h_separation", roundi(r(18)))
	b.add_theme_constant_override("v_separation", roundi(r(26)))
	b.alignment = FlowContainer.ALIGNMENT_END
	for o in of:
		var x := btn(o[1], act.bind(o[0]), "mix", o[0] == now)
		x.set_meta("value", o[0])
		b.add_child(x)
	var fit := func():
		var wide := 0.0
		for x: Control in b.get_children():
			wide += x.get_combined_minimum_size().x + r(18) + 1.0
		b.custom_minimum_size.x = minf(wide, r(most))
	b.ready.connect(fit)
	fit.call()
	return b


# A picture with round corners, filling its place. Put writing on it as children.
static func photo(t: Texture2D, radius := 16.0) -> Panel:
	var hole := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color("241a2e")
	s.set_corner_radius_all(roundi(r(radius)))
	hole.add_theme_stylebox_override("panel", s if not plain else StyleBoxEmpty.new())
	hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not plain:
		hole.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var p := picture(t, Vector2(10, 10), true)
	p.name = "Seen"
	p.custom_minimum_size = Vector2.ZERO
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hole.add_child(p)
	return hole


# The round "?" beside a skill.
static func what(act: Callable, tip := "See how it works", size := 54.0) -> Btn:
	var b := btn("?", act, "mix", false, tip)
	b.custom_minimum_size = Vector2(r(size), r(size))
	b.add_theme_font_size_override("font_size", maxi(roundi(r(size * 0.52)), 8))
	for s in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		var c := StyleBoxFlat.new()
		c.bg_color = Color(0.09, 0.07, 0.14, 0.9) if s != "hover" else Color(0.35, 0.22, 0.1, 0.95)
		c.border_color = GOLD if s in ["hover", "focus"] else Color("c9a24e")
		c.set_border_width_all(maxi(roundi(r(2.5)), 1))
		c.set_corner_radius_all(roundi(r(size * 0.5)))
		c.anti_aliasing_size = 0.7
		b.add_theme_stylebox_override(s, c)
	return b


# Words one can click, on a dark strip.
static func link(words: String, act: Callable, size := 26.0) -> Btn:
	var b := btn(words, act, "dark")
	dress(b, "dark", 11.0, Vector2(18, 7), size)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_focus_color", GOLD)
	return b


static func field(words: String, hint: String, on_enter := Callable(), on_change := Callable(), size := 28.0) -> LineEdit:
	var e := LineEdit.new()
	e.text = words
	e.placeholder_text = hint
	e.caret_blink = true
	for s in ["normal", "focus", "read_only"]:
		var b := StyleBoxFlat.new()
		b.bg_color = Color(0.03, 0.02, 0.055, 0.78)
		b.border_color = GOLD if s == "focus" else Color("8a6a4a")
		b.set_border_width_all(maxi(roundi(r(2.5)), 1))
		b.set_corner_radius_all(roundi(r(11)))
		_pad(b, Vector2(18, 10))
		e.add_theme_stylebox_override(s, b)
	e.add_theme_font_override("font", TitleArt.font(TitleArt.UI_FONT_LIGHT_PATH))
	e.add_theme_font_size_override("font_size", f(size))
	e.add_theme_color_override("font_color", CREAM)
	e.add_theme_color_override("font_placeholder_color", Color("a8988c"))
	if on_enter.is_valid():
		e.text_submitted.connect(on_enter)
	if on_change.is_valid():
		e.text_changed.connect(on_change)
	return e


# ---------- doors ----------
# Everything that forks looks like this: heaven's round arch ("hv"), hell's fanged mouth ("hl"), or the & between them ("&").
const _ARCH := {"hv": "M18 236V130A132 112 0 0 1 282 130V236", "hl": "M18 236V132C22 84 66 62 96 44 122 30 140 18 150 4 160 18 178 30 204 44 234 62 278 84 282 132V236",
		"&": "M18 236V72Q18 34 56 34H244Q282 34 282 72V236"}
const _RIM := {"hv": ["fff0bd", "c08f34"], "hl": ["ff9550", "7d1f0e"], "&": ["ffd161", "c2461f"]}
const _FANGS := "<g fill='#f6e7cf' stroke='#5a1a0c' stroke-width='2'><path d='M52 71l12 34 14-48z'/><path d='M88 50l10 42 16-58z'/><path d='M212 50l-10 42-16-58z'/><path d='M248 71l-12 34-14-48z'/></g>"
const _KEYSTONE := "<path d='M136 4h28l-5 34h-18z' fill='#ffe9a8' stroke='#8d6420' stroke-width='2'/><circle cx='150' cy='19' r='6' fill='#4f7cff' stroke='#8d6420' stroke-width='2'/>"

static func door(kind: String, seen: Texture2D, name: String, says: String, act: Callable, wide := 560.0) -> Button:
	var b := Btn.new()
	b.pressed.connect(act)
	b.set_meta("lit", {"hv": "L", "hl": "R", "&": "LR"}[kind])
	for s in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(r(wide), r(wide * 0.8 + 110.0))
	var pic := Vector2(wide, wide * 0.8)
	if not plain:
		var k := "door %s %s" % [kind, wide]
		if not _made.has(k):
			var shape := "<svg xmlns='http://www.w3.org/2000/svg' width='300' height='240'>%s</svg>"
			_made[k + " in"] = DPITexture.create_from_string(shape % ("<path d='%sZ' fill='#fff'/>" % _ARCH[kind]), u * wide / 300.0)
			_made[k] = DPITexture.create_from_string(shape % ("<defs><linearGradient id='g' x2='0' y2='1'><stop stop-color='#%s'/><stop offset='1' stop-color='#%s'/></linearGradient></defs>" % _RIM[kind]
					+ "<path d='%s' fill='none' stroke='#1b1024' stroke-width='13'/><path d='%s' fill='none' stroke='url(#g)' stroke-width='7'/>" % [_ARCH[kind], _ARCH[kind]]
					+ (_FANGS if kind == "hl" else _KEYSTONE if kind == "hv" else "")), u * wide / 300.0)
		if kind == "hl":
			for h in [["hornl", 28.0], ["hornr", 217.0]]:
				var horn := picture(art(h[0]), Vector2(55, 90) * wide / 300.0)
				horn.position = Vector2(r(h[1] * wide / 300.0), r(-17.0 * wide / 300.0))
				b.add_child(horn)
		var hole := picture(_made[k + " in"], pic)
		hole.clip_children = CanvasItem.CLIP_CHILDREN_ONLY   # (its rim lies over the hard edge)
		b.add_child(hole)
		var inside := picture(seen, pic, true)
		hole.add_child(inside)
		b.set_meta("seen", inside)
		b.add_child(picture(_made[k], pic))
		if kind == "&":
			var and_ := picture(art("and"), Vector2(64, 58) * wide / 300.0)
			and_.position = Vector2(r(118.0 * wide / 300.0), 0)
			b.add_child(and_)
	var words := col(4)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.position = Vector2(0, r(pic.y - 46.0))
	words.size.x = r(wide)
	b.add_child(words)
	words.add_child(title(name, 56.0, {"hv": "hv", "hl": "hl", "&": "seam"}[kind]))
	b.set_meta("words", words.get_child(0))
	var s := label("", 26.0, CREAM, true)
	s.text = balanced(says, s.get_theme_font("font"), s.get_theme_font_size("font_size"), r(wide))
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(s)
	return b


# Too long for one line: broken where its two lines are about as long. (Longer than two: as it comes.)
static func balanced(words: String, font: Font, letters: int, room: float) -> String:
	var long := func(t: String) -> float: return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	if long.call(words) <= room:
		return words
	var best := words
	var least := room
	var at := words.find(" ")
	while at > 0:
		var most: float = maxf(long.call(words.left(at)), long.call(words.substr(at + 1)))
		if most < least:
			least = most
			best = words.left(at) + "\n" + words.substr(at + 1)
		at = words.find(" ", at + 1)
	return best


# A page's list with its big button right under it. When there is no room for both it is the list that scrolls: the button stays in sight.
class Under extends Container:
	var gap := 0.0

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN or get_child_count() < 2:
			return
		var list: ScrollContainer = get_child(0)
		var foot: Control = get_child(1)
		var low := foot.get_combined_minimum_size().y
		var tall_ := minf(list.get_child(0).get_combined_minimum_size().y, maxf(size.y - low - gap, 0.0))
		fit_child_in_rect(list, Rect2(0.0, 0.0, size.x, tall_))
		fit_child_in_rect(foot, Rect2(0.0, tall_ + gap, size.x, low))


static func under(inside: Control, keep: String, foot: Control, gap := 46.0) -> Under:
	var u := Under.new()
	var list := scroll(inside, keep, 10.0)
	u.gap = r(gap - 14.0)   # (the scroll has a margin of its own at the foot)
	u.add_child(list)
	u.add_child(foot)
	list.get_child(0).minimum_size_changed.connect(u.queue_sort)
	return u
