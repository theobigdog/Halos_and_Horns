# What the realm map (realm_map.gd) and the vote after a round (vote_screen.gd) are drawn with: their pictures, read in the
# background and let go again; the lands' colors and lettering; the framed cards; buttons, little signs, drifting motes.
# Nothing of it is loaded before one of the two opens. The pictures are kept as the webp files they are (importer "keep"):
# a second squeezing by the importer would only blur them, and this way they are never on the graphics card uncalled for.
extends RefCounted

const TitleArt = preload("res://scripts/title_art.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")
const Art = preload("res://scripts/realm_art.gd")   # (itself: an inner class can't call the functions out here without a name)

const DIR := "res://assets/realms/"
const INK := Color("0e0a0f")
const IVORY := Color("f7efdf")
const SOFT := Color("cbbfae")
const CREAM := Color("ffe0a0")
const PALE := Color("efe4d0")
const LINE := Color(1.0, 0.8, 0.451, 0.45)
const THIN := Color(1.0, 0.8, 0.451, 0.26)
const LIT := Color8(255, 179, 89)
const EMBER := Color(1.0, 0.47, 0.157, 0.38)

const LANDS := ["angel", "amp", "demon"]
const NAMES := {"angel": "Holy Horizon", "amp": "Human Heartland", "demon": "Heinous Hellscape", "harbor": "Community Harbor"}
const LINES := {"angel": "She's fast asleep up here. Please hide quietly.", "amp": "Real life. It's what lies between Halos and Horns.",
		"demon": "A demon in mid-pounce. He's been told to calm down."}
# A name's thick edge, its three colors from top to bottom, the thin light round the edge and the shadow. Three more colors: it
# begins in the first three and ends in those.
const LETTERING := {
	"angel": ["16265e", "fff0a8", "ffd23e", "f0a21c", Color(0.98, 0.98, 0.98, 0.9), Color(0.04, 0.08, 0.27, 0.75)],
	"amp": ["04324a", "ffffff", "c9fff0", "5fe0c4", Color(0.745, 1.0, 0.94, 0.55), Color(0.0, 0.08, 0.176, 0.85)],
	"demon": ["1c0206", "fff3dc", "ffc0a0", "ff5a48", Color(0.08, 0.0, 0.016, 1.0), Color(0, 0, 0, 0.95)],
	"harbor": ["0b2546", "ffffff", "ffe9c6", "ff9a5e", Color(1.0, 0.925, 0.784, 0.6), Color(0.0, 0.063, 0.157, 0.85)],
	"hall": ["1c1020", "fff0a8", "ffd23e", "f0a21c", Color(1.0, 0.92, 0.82, 0.55), Color(0.02, 0.02, 0.08, 0.88), "fff3dc", "ffb894", "ff5a48"],
	"": ["", "fff1c4", "ffcf6e", "ff8c3a", Color(0, 0, 0, 0), Color(0.118, 0.03, 0.016, 0.8)],
}
const CARD_COLORS := {"angel": Color("ffd98a"), "amp": Color("a5f3d8"), "demon": Color("ff9a80"), "harbor": Color("ffc2a3")}
const PLATE := Color("140f1c")


# ---------------------------------------------------------------- pictures

# The pictures one screen has asked for. They are read and unpacked on background tasks and turned into textures here, one
# a frame; when the screen lets go of the shelf, they are gone from the graphics card.
#   shelf.want(["world", "world_l"], 1400)    at least so many pixels wide is enough: a small window gets smaller ones
#   shelf.tick()                              every frame; true when one more is there
#   shelf.of("world")                         the texture, or null as long as it isn't
class Shelf extends RefCounted:
	var _tex := {}       # name -> texture
	var _least := {}     # name -> how wide it was asked for
	var _made := {}      # name -> [picture, how wide it was asked for], from the tasks
	var _lock := Mutex.new()

	func want(names: Array, least := 0) -> void:
		if DisplayServer.get_name() == "headless":
			least = 16
		for n: String in names:
			if int(_least.get(n, -1)) >= least and _least.has(n):
				continue
			_least[n] = least
			BgTasks.add(_read.bind(n, least, _made, _lock), "realm picture")

	func tick() -> bool:
		_lock.lock()
		var n: String = _made.keys()[0] if not _made.is_empty() else ""
		var got: Array = _made.get(n, [])
		_made.erase(n)
		_lock.unlock()
		if got.is_empty() or int(_least.get(n, -1)) != got[1]:
			return false   # (let go of, or asked for again bigger, meanwhile)
		_tex[n] = ImageTexture.create_from_image(got[0]) if got[0] != null else null
		return true

	func of(name: String) -> Texture2D:
		return _tex.get(name)

	# (one that can't be read counts too: nobody waits for it forever)
	func has_all(names: Array) -> bool:
		return names.all(func(n): return _tex.has(n))

	func let_go(names: Array) -> void:
		for n in names:
			_tex.erase(n)
			_least.erase(n)

	func names() -> Array:
		return _least.keys()

	# How much of the graphics card's memory they take.
	func bytes() -> int:
		var sum := 0
		for t: Texture2D in _tex.values():
			sum += t.get_width() * t.get_height() * 4 if t != null else 0
		return sum

	static func _read(name: String, least: int, made: Dictionary, lock: Mutex) -> void:
		var im := Image.new()
		if BgTasks.stopping or not FileAccess.file_exists(DIR + name + ".webp") or im.load_webp_from_buffer(FileAccess.get_file_as_bytes(DIR + name + ".webp")) != OK:
			im = null
		else:
			im.convert(Image.FORMAT_RGBA8)   # (as the card has it: the main thread would do it otherwise)
			while least > 0 and im.get_width() >= least * 2:
				im.shrink_x2()
		lock.lock()
		made[name] = [im, least]
		lock.unlock()


# A map's picture small, for a button: read in the background, then given to `then`. (Kept: it is asked for again and again.)
# `name`: a community map may have one by its name.
static var _thumbs := {}


static func thumb(path: String, then: Callable, name := "") -> void:
	var pic := str((load("res://scripts/realm_data.gd") as GDScript).card(path, name)["pic"])
	if pic == "":
		then.call(mark("boat", 48))
	elif _thumbs.has(pic):
		then.call(_thumbs[pic])
	else:
		BgTasks.add(func():
			var made := {}
			Shelf._read(pic, 100, made, Mutex.new())
			(func():
				if made[pic][0] != null:
					_thumbs[pic] = ImageTexture.create_from_image(made[pic][0])
					if then.is_valid():
						then.call(_thumbs[pic])).call_deferred(), "map's thumbnail")


# ---------------------------------------------------------------- little signs

const SIGNS := {
	"check": '<circle cx="12" cy="12" r="11" fill="#2f7d4a"/><path d="M6.5 12.5l3.8 3.8 7.4-8" fill="none" stroke="#eafff0" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round"/>',
	"here": '<circle cx="12" cy="12" r="11" fill="#6b2112"/><ellipse cx="12" cy="7.6" rx="6.4" ry="2.1" fill="none" stroke="#ffd98a" stroke-width="1.9"/><path d="M5.2 11c-1 5.200 2 8.600 5.200 9.200-1.900-2.200-2.700-4.700-2.300-7.500zM18.800 11c1 5.200-2 8.600-5.200 9.200 1.900-2.200 2.700-4.700 2.300-7.500z" fill="#ff8a3c"/>',
	"old": '<circle cx="12" cy="12" r="11" fill="#7a5a36"/><path d="M6.4 18.4V8h2.2v1.7h2.1V8h2.6v1.7h2.1V8h2.2v10.4h-3.9v-3.2a1.7 1.7 0 0 0-3.4 0v3.2z" fill="#ffefcf"/>',
	"new": '<circle cx="12" cy="12" r="11" fill="#1f7f8f"/><path d="M4.6 15.4v-3l1.9-.6 1.8-3h6.2l2.3 3 2.6.7v2.900h-1.700a1.900 1.900 0 0 1-3.600 0h-4a1.900 1.900 0 0 1-3.600 0z" fill="#e9fdff"/><path d="M9 9.9h2.100v1.900H7.900zM12.200 9.900h1.800l1.400 1.900h-3.200z" fill="#1f7f8f"/>',
	"any": '<path d="M12 1a11 11 0 0 0 0 22z" fill="#7a5a36"/><path d="M12 1a11 11 0 0 1 0 22z" fill="#1f7f8f"/><path d="M7 14.500a5 5 0 0 1 8.600-4.600M17 9.500a5 5 0 0 1-8.600 4.600" fill="none" stroke="#fff6df" stroke-width="2" stroke-linecap="round"/><path d="M16.600 6.800v3.600H13zM7.400 17.200v-3.600H11z" fill="#fff6df"/>',
	"boat": '<circle cx="12" cy="12" r="11" fill="#14507f"/><g transform="translate(12 14.200) scale(.56)"><path d="M0 -14L8.500 1H-8.500Z" fill="#fff7e6"/><path d="M0 -14L8.500 1H0Z" fill="#d9cdb8"/><path d="M-15 -2L-8 6H8L15 -2L0 2.600Z" fill="#fff7e6"/></g>',
	"box": '<rect x="3" y="3" width="18" height="18" rx="4" fill="#1a1218" stroke="#cbbfae" stroke-width="1.800"/>',
	"box_on": '<rect x="2.500" y="2.500" width="19" height="19" rx="4.500" fill="#f3b03e"/><path d="M6.800 12.400l3.600 3.700 7-7.800" fill="none" stroke="#33140a" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>',
	"close": '<path d="M6 6L18 18M18 6L6 18" stroke="#f7efdf" stroke-width="2.600" stroke-linecap="round"/>',
	"prev": '<path d="M14.500 5L7.500 12L14.500 19" fill="none" stroke="#f7efdf" stroke-width="2.800" stroke-linecap="round" stroke-linejoin="round"/>',
	"next": '<path d="M9.500 5L16.500 12L9.500 19" fill="none" stroke="#f7efdf" stroke-width="2.800" stroke-linecap="round" stroke-linejoin="round"/>',
	"back": '<path d="M19 12H5.500M11 5.500L4.800 12L11 18.500" fill="none" stroke="#f7efdf" stroke-width="2.400" stroke-linecap="round" stroke-linejoin="round"/>',
	"emblem": '<g transform="scale(.24)"><ellipse cx="50" cy="24" rx="30" ry="9.500" fill="none" stroke="#ffcf6e" stroke-width="7"/><path d="M18 40c-5 26 10 42 25 45-9-10-13-22-11-36M82 40c5 26-10 42-25 45 9-10 13-22 11-36" fill="#ff8a3c"/></g>',
}
const ERAS := {"old": "Medieval", "new": "Modern", "any": "Could go either way"}
static var _signs := {}


static func mark(name: String, px := 24) -> Texture2D:
	var key := "%s|%d" % [name, px]
	if not _signs.has(key):
		var im := Image.new()
		im.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">%s</svg>' % SIGNS[name], px / 24.0)
		_signs[key] = ImageTexture.create_from_image(im)
	return _signs[key]


# ---------------------------------------------------------------- words, buttons, panels

static func label(text: String, px: int, color := IVORY, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", TitleArt.ui_font() if bold else TitleArt.font(TitleArt.UI_FONT_LIGHT_PATH))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# The same in the logo's lettering.
static func heading(text: String, px: int, color := CREAM) -> Label:
	var l := label(text, px, color)
	l.add_theme_font_override("font", TitleArt.logo_font())
	return l


static func box(bg: Color, border: Color, width: float, radius: int, pad := Vector2(15, 8)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(ceili(width))
	s.set_corner_radius_all(radius)
	s.corner_detail = 10
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	return s


static func button(text: String, action: Callable, gold := false, px := 15) -> Button:
	var b := Button.new()
	b.text = text
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(action)
	dress(b, gold, px)
	return b


static func dress(b: Button, gold := false, px := 15, pad := Vector2(15, 8), radius := 11) -> void:
	b.add_theme_font_override("font", TitleArt.ui_font())
	b.add_theme_font_size_override("font_size", px)
	var normal := box(Color(0.129, 0.094, 0.122, 0.9), THIN, 1.5, radius, pad)
	var hover := box(Color8(61, 31, 26), LIT, 1.5, radius, pad)
	var pressed := box(Color8(107, 33, 18), LIT, 1.5, radius, pad)
	hover.shadow_color = EMBER
	hover.shadow_size = 12
	var words := IVORY
	var lit := Color8(255, 230, 158)
	if gold:
		normal = Art.box(Color8(249, 195, 91), Color8(255, 232, 170), 1.5, radius, pad)
		hover = Art.box(Color8(255, 212, 120), Color8(255, 240, 200), 1.5, radius, pad)
		pressed = Art.box(Color8(236, 170, 60), Color8(255, 232, 170), 1.5, radius, pad)
		hover.shadow_color = Color(1.0, 0.7, 0.27, 0.6)
		hover.shadow_size = 16
		words = Color8(51, 20, 8)
		lit = words
	var off := box(Color(0.1, 0.08, 0.1, 0.7), Color(1, 1, 1, 0.1), 1.5, radius, pad)
	for s in [["normal", normal], ["hover", hover], ["pressed", pressed], ["hover_pressed", pressed], ["disabled", off], ["focus", focus(radius)]]:
		b.add_theme_stylebox_override(s[0], s[1])
	for c in [["font_color", words], ["font_focus_color", words], ["font_hover_color", lit], ["font_pressed_color", lit], ["font_hover_pressed_color", lit], ["font_disabled_color", Color(1, 1, 1, 0.4)]]:
		b.add_theme_color_override(c[0], c[1])


static func focus(radius := 11) -> StyleBoxFlat:
	var s := box(Color(0, 0, 0, 0), Color("ffe9b8"), 3, radius + 3)
	s.draw_center = false
	s.set_expand_margin_all(3)
	return s


# Words on a dark pill: over the pictures nothing stands without one.
static func pill(text: String, px := 14, color := PALE) -> Label:
	var l := label(text, px, color, true)
	l.add_theme_stylebox_override("normal", box(Color(0.063, 0.039, 0.063, 0.8), THIN, 1, 16, Vector2(12, 4)))
	return l


# A big dark panel with its two gold lines.
class Pane extends Control:
	var bg := Color(0.055, 0.039, 0.059, 0.92)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		resized.connect(queue_redraw)

	func _draw() -> void:
		var s := Art.box(bg, LINE, 2, 18)
		s.shadow_color = Color(0, 0, 0, 0.5)
		s.shadow_size = 30
		s.shadow_offset = Vector2(0, 10)
		draw_style_box(s, Rect2(Vector2.ZERO, size))
		var inner := Art.box(Color(0, 0, 0, 0), Color(1.0, 0.8, 0.451, 0.2), 1, 12)
		inner.draw_center = false
		draw_style_box(inner, Rect2(Vector2.ZERO, size).grow(-7))


# Big lettering: three colors from the top down, and for a land's name a thick dark edge with a thin light round it.
class Words extends Control:
	const CODE := """
shader_type canvas_item;
uniform vec3 top;
uniform vec3 mid;
uniform vec3 low;
uniform vec3 end_top;
uniform vec3 end_mid;
uniform vec3 end_low;
uniform vec2 span;
uniform float wide = 0.0;   // (above 0: how wide the words are that go over into the end's colors)
varying float at;
varying float across;
varying float fill;
void vertex() {
	at = VERTEX.y;
	across = VERTEX.x;
	fill = step(0.99, min(COLOR.r, min(COLOR.g, COLOR.b)));   // (the letters are drawn white, their edge and shadow never are)
}
vec3 shade(vec3 a, vec3 b, vec3 c, float t) {
	return t < 0.5 ? mix(a, b, clamp((t - 0.12) / 0.38, 0.0, 1.0)) : mix(b, c, clamp((t - 0.5) / 0.38, 0.0, 1.0));
}
void fragment() {
	float t = (at - span.x) / span.y;
	vec3 g = shade(top, mid, low, t);
	if (wide > 0.0) {
		g = mix(g, shade(end_top, end_mid, end_low, t), smoothstep(0.3, 0.72, across / wide));
	}
	COLOR.rgb = mix(COLOR.rgb, g, fill);
}
"""
	static var _shader: Shader
	var text := ""
	var px := 40
	var land := ""
	var centered := true
	var _font: Font
	var _lines := PackedStringArray()

	static func make(words: String, letters: int, of_land := "", in_middle := true) -> Words:
		var w := Words.new()
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w.centered = in_middle
		w.put(words, letters, of_land)
		return w

	static func shader() -> Shader:
		if _shader == null:
			_shader = Shader.new()
			_shader.code = CODE
		return _shader

	func put(words: String, letters: int, of_land := "") -> void:
		if words == text and letters == px and of_land == land and _font != null:
			return
		text = words
		px = letters
		land = of_land
		_font = TitleArt.spaced(TitleArt.logo_font(), roundi(px * (0.022 if land != "" else 0.01)))
		_lines = text.split("\n")
		var m := ShaderMaterial.new()
		m.shader = shader()
		var look: Array = LETTERING[land]
		for i in 3:
			var c := Color(look[1 + i])
			m.set_shader_parameter(["top", "mid", "low"][i], Vector3(c.r, c.g, c.b))
			if look.size() > 6:
				c = Color(look[6 + i])
				m.set_shader_parameter(["end_top", "end_mid", "end_low"][i], Vector3(c.r, c.g, c.b))
		m.set_shader_parameter("span", Vector2(_edge(), _row() * _lines.size()))
		material = m
		custom_minimum_size = _asked()
		size = custom_minimum_size
		m.set_shader_parameter("wide", size.x if look.size() > 6 else 0.0)
		queue_redraw()

	func _edge() -> float:
		return px * 0.13 if land != "" else 0.0

	func _row() -> float:
		return px * 1.04

	func _asked() -> Vector2:
		var wide := 0.0
		for l in _lines:
			wide = maxf(wide, _font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
		return Vector2(ceilf(wide + _edge() * 2.0), ceilf(_row() * _lines.size() + _edge() * 2.0))

	func _draw() -> void:
		var look: Array = LETTERING[land]
		var edge := roundi(px * 0.2)
		var up := _font.get_ascent(px)
		var high := up + _font.get_descent(px)
		for step in ["shadow", "ring", "edge", "fill"]:
			for i in _lines.size():
				var wide := _font.get_string_size(_lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
				var at := Vector2((size.x - wide) * 0.5 if centered else _edge(), _edge() + _row() * i + (_row() - high) * 0.5 + up)
				match step:
					"shadow":
						var c: Color = look[5]
						if land == "":
							draw_string(_font, at + Vector2(0, 2), _lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)
						else:
							draw_string_outline(_font, at + Vector2(0, px * 0.06), _lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, edge + roundi(px * 0.07), Color(c, c.a * 0.35))
							draw_string_outline(_font, at + Vector2(0, px * 0.05), _lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, edge + roundi(px * 0.02), Color(c, c.a * 0.6))
					"ring":
						if land != "":
							draw_string_outline(_font, at, _lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, edge + maxi(2, roundi(px * 0.035)), look[4])
					"edge":
						if land != "":
							draw_string_outline(_font, at, _lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, edge, Color(look[0]))
					"fill":
						draw_string(_font, at, _lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE)


# ---------------------------------------------------------------- a map's card, in its land's border

# A border is drawn round a picture 500 wide ("wide") or a card of 340 x 470 whose picture is 370 high ("tall"), with PAD
# to spare on every side. Made by tools/realm_frames.
const PAD := 40.0
const WIDE := Vector2(500, 281)
const TALL := Vector2(340, 470)
const TALL_PIC := 370.0
const CREST := Vector2(260, 170)      # its middle is at (130, 100), and that stands 8 over the card's upper edge


static func frames(kind: String, crest := true) -> Array:
	var out := []
	for l in NAMES:
		out.append("frames/%s_%s" % [kind, l])
		if crest:
			out.append("frames/crest_" + l)
	return out


# A picture filling `r`, whatever its own shape.
static func fill(on: CanvasItem, t: Texture2D, r: Rect2, tint := Color.WHITE) -> void:
	var ts := t.get_size()
	var k := maxf(r.size.x / ts.x, r.size.y / ts.y)
	var part := r.size / k
	on.draw_texture_rect_region(t, r, Rect2((ts - part) * 0.5, part), tint)


# The same with round corners.
static func fill_round(on: CanvasItem, t: Texture2D, r: Rect2, radius: float) -> void:
	var part := r.size / maxf(r.size.x / t.get_width(), r.size.y / t.get_height()) / t.get_size()
	var inner := r.grow(-radius)
	var mids := [inner.end, Vector2(inner.position.x, inner.end.y), inner.position, Vector2(inner.end.x, inner.position.y)]
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 4:
		for j in 7:
			pts.append(mids[i] + Vector2.from_angle((i + j / 6.0) * PI * 0.5) * radius)
			uv.append((pts[-1] - r.position) / r.size * part + (Vector2.ONE - part) * 0.5)
	on.draw_polygon(pts, PackedColorArray([Color.WHITE]), uv, t)


# No picture: a paper boat on the open sea.
static func no_picture(on: CanvasItem, r: Rect2, words := true) -> void:
	on.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			PackedColorArray([Color("1c5b8d"), Color("1c5b8d"), Color("0f3a63"), Color("0f3a63")]))
	var k := minf(r.size.x, r.size.y) / (64.0 if words else 40.0)
	var mid := r.position + r.size * Vector2(0.5, 0.46 if words else 0.58)
	boat(on, mid, k, Color("fff7e6"))
	if words:
		var px := clampi(roundi(r.size.y * 0.07), 11, 20)
		on.draw_string(TitleArt.ui_font(), Vector2(r.position.x, mid.y + 15.0 * k + px), "No picture yet", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, px, SOFT)


static func boat(on: CanvasItem, at: Vector2, k: float, color: Color, lean := 0.0) -> void:
	var t := Transform2D(lean, Vector2(k, k), 0.0, at)
	var sail := PackedVector2Array([t * Vector2(0, -14), t * Vector2(8.5, 1), t * Vector2(-8.5, 1)])
	on.draw_colored_polygon(sail, color)
	on.draw_colored_polygon(PackedVector2Array([t * Vector2(0, -14), t * Vector2(8.5, 1), t * Vector2(0, 1)]), color.darkened(0.17))
	var hull := PackedVector2Array([t * Vector2(-15, -2), t * Vector2(-8, 6), t * Vector2(8, 6), t * Vector2(15, -2), t * Vector2(0, 2.6)])
	on.draw_colored_polygon(hull, color)
	hull.append(hull[0])
	on.draw_polyline(hull, Color(0.27, 0.235, 0.27, 0.45), maxf(0.6 * k, 1.0), true)


# A framed picture: a map's own card, and the rows of the lists.
class Framed extends Control:
	var shelf: Shelf
	var land := "angel"
	var pic := ""            # "": there is none
	var crest := false
	var caption := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var k := size.x / WIDE.x
		var back := Art.box(PLATE, PLATE, 0, ceili(18 * k))
		draw_style_box(back, r.grow(14.0 * k))
		var t := shelf.of(pic)
		if t != null:
			Art.fill(self, t, r)
		elif pic == "":
			Art.no_picture(self, r, size.x > 200.0)
		else:
			draw_rect(r, Color("241a20"))
		if caption != "" and t != null:
			var h := 40.0
			draw_polygon(PackedVector2Array([Vector2(0, size.y - h), Vector2(size.x, size.y - h), size, Vector2(0, size.y)]),
					PackedColorArray([Color(0.04, 0.02, 0.04, 0), Color(0.04, 0.02, 0.04, 0), Color(0.04, 0.02, 0.04, 0.85), Color(0.04, 0.02, 0.04, 0.85)]))
			draw_string(TitleArt.font(TitleArt.UI_FONT_LIGHT_PATH), Vector2(16, size.y - 11), caption, HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, 13, IVORY)
		var f := shelf.of("frames/wide_" + land)
		if f != null:
			draw_texture_rect(f, r.grow(PAD * k), false)
		var c := shelf.of("frames/crest_" + land) if crest else null
		if c != null:
			draw_texture_rect(c, Rect2(Vector2(size.x * 0.5, -8.0 * k) - Vector2(130, 100) * k, CREST * k), false)


# A map in a list: its framed picture small, its name and a line under it. With a check mark in front where one can choose
# which are in.
class Row extends Button:
	const HIGH := 66.0
	var thumb: Framed

	static func make(shelf: Shelf, c: Dictionary, below: String, action: Callable, check := -1, sign := "") -> Row:
		var r := Row.new()
		Art.dress(r, false, 15, Vector2(10, 6), 13)
		r.custom_minimum_size = Vector2(200, HIGH)
		r.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		r.tooltip_text = c["name"]
		r.pressed.connect(action)
		var x := 12.0
		if check >= 0:
			var b := TextureRect.new()
			b.name = "Check"
			b.texture = Art.mark("box_on" if check else "box", 48)
			b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			b.size = Vector2(22, 22)
			b.position = Vector2(x, (HIGH - 22.0) * 0.5)
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.add_child(b)
			x += 32.0
		r.thumb = Framed.new()
		r.thumb.shelf = shelf
		r.thumb.land = c["land"]
		r.thumb.pic = c["pic"]
		r.thumb.size = Vector2(82, 46)
		r.thumb.position = Vector2(x + 4.0, (HIGH - 46.0) * 0.5)
		r.add_child(r.thumb)
		x += 82.0 + 18.0
		var words := VBoxContainer.new()
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_theme_constant_override("separation", 0)
		words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		words.offset_left = x
		words.offset_right = -10.0 if sign == "" else -40.0
		for l in [Art.label(c["name"], 16, Color.WHITE, true), Art.label(below, 13, SOFT)]:
			if l.text != "":
				l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				l.clip_text = true
				words.add_child(l)
		r.add_child(words)
		if sign != "":
			var t := TextureRect.new()
			t.texture = Art.mark(sign, 48)
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			t.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
			t.offset_left = -34.0
			t.offset_right = -10.0
			t.offset_top = -12.0
			t.offset_bottom = 12.0
			r.add_child(t)
		return r

	func check(on: bool) -> void:
		(get_node("Check") as TextureRect).texture = Art.mark("box_on" if on else "box", 48)


# A card one can pick: Surprise me, the vote.
class Card extends Button:
	var shelf: Shelf
	var land := "angel"
	var called := ""
	var under := ""
	var pic := ""
	var count := -1          # votes (-1: none are counted)
	var mine := false        # my vote
	var flash := false       # the draw passes over it
	var end := ""            # "won" or "lost"
	var turn := 1.0          # 1: face down, 0: face up
	var _bump := 0.0
	var _move: Tween

	static func make(on_shelf: Shelf, of_land: String, name_on_it: String, below: String, picture: String) -> Card:
		var c := Card.new()
		c.shelf = on_shelf
		c.land = of_land
		c.called = name_on_it
		c.under = below
		c.pic = picture
		return c

	func _init() -> void:
		flat = true
		for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(_pose)
		mouse_exited.connect(_pose)
		focus_entered.connect(_pose)
		focus_exited.connect(_pose)
		resized.connect(func(): pivot_offset = size * 0.5)

	func flip(after: float) -> void:
		var t := create_tween()
		t.tween_interval(after)
		t.tween_method(func(v: float):
			turn = v
			queue_redraw(), 1.0, 0.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	func face_up() -> bool:
		return turn < 0.5

	func put_count(n: int) -> void:
		if n == count:
			return
		count = n
		var t := create_tween()
		t.tween_method(func(v: float):
			_bump = sin(v * PI) * 0.35
			queue_redraw(), 0.0, 1.0, 0.35)
		queue_redraw()

	func over(how: String) -> void:
		end = how
		flash = false
		_pose()

	# Up a little under the mouse; the winner stays big, the others step back.
	func _pose() -> void:
		queue_redraw()
		if _move != null:
			_move.kill()
		if not is_inside_tree():
			return
		var to := 1.06 if end == "won" else 0.94 if end == "lost" else 1.03 if (is_hovered() or has_focus()) and face_up() else 1.0
		_move = create_tween().set_parallel()
		_move.tween_property(self, "scale", Vector2(to, to), 0.18).set_trans(Tween.TRANS_SINE)
		_move.tween_property(self, "modulate:a", 0.34 if end == "lost" else 1.0, 0.35)

	func _fit_words(font: Font, words: String, px: float, wide: float) -> int:
		var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(px)).x
		return maxi(8, floori(px * minf(1.0, wide / maxf(w, 1.0))))

	func _draw() -> void:
		var k := size.x / TALL.x
		if k < 0.05:
			return
		var x := cos(turn * PI)
		draw_set_transform(Vector2(size.x * 0.5 * (1.0 - absf(x)), 0), 0, Vector2(maxf(absf(x), 0.01), 1))
		var r := Rect2(Vector2.ZERO, size)
		var lit := (is_hovered() or has_focus()) and end == ""
		var back := Art.box(PLATE, PLATE, 0, ceili(20 * k))
		back.shadow_color = Color(0, 0, 0, 0.6)
		back.shadow_size = roundi(14 * k)
		back.shadow_offset = Vector2(0, 8 * k)
		draw_style_box(back, r.grow(14 * k))
		if x < 0.0:
			_draw_back(r, k)
			return
		var glows := lit or flash or end == "won" or mine and end == ""
		if glows:
			var glow := Art.box(PLATE, PLATE, 0, ceili(20 * k))
			glow.shadow_color = Color(1.0, 0.78, 0.35, 0.85) if flash or end == "won" else Color(1.0, 0.62, 0.2, 0.85) if mine else Color(1.0, 0.51, 0.16, 0.5)
			glow.shadow_size = roundi((34 if flash or end == "won" else 24) * k)
			draw_style_box(glow, r.grow(14 * k))
		var pr := Rect2(0, 0, size.x, TALL_PIC * k)
		var t := shelf.of(pic)
		if t != null:
			Art.fill(self, t, pr)
		elif pic == "":
			Art.no_picture(self, pr)
		else:
			draw_rect(pr, Color("241a20"))
		var f := shelf.of("frames/tall_" + land)
		if f != null:
			draw_texture_rect(f, r.grow(PAD * k), false, Color(1.22, 1.18, 1.1) if glows else Color.WHITE)
		var c := shelf.of("frames/crest_" + land)
		if c != null:
			draw_texture_rect(c, Rect2(Vector2(size.x * 0.5, -8.0 * k) - Vector2(130, 100) * k, CREST * k), false)
		var big := TitleArt.logo_font()
		var px := _fit_words(big, called, 35 * k, size.x - 26 * k)
		draw_string(big, Vector2(0, (TALL_PIC + 47) * k), called, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, CARD_COLORS[land])
		var small := TitleArt.ui_font()
		px = _fit_words(small, under, 17 * k, size.x - 30 * k)
		draw_string(small, Vector2(0, (TALL_PIC + 77) * k), under, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, Color(1, 1, 1, 0.78))
		if mine:
			var words := "Your vote"
			px = maxi(11, roundi(17 * k))
			var w := small.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + px * 1.6
			var tag := Rect2((size.x - w) * 0.5, pr.size.y - px * 2.6, w, px * 1.85)
			draw_style_box(Art.box(Color8(107, 33, 18), LIT, 1.5, ceili(px)), tag)
			draw_string(small, Vector2(tag.position.x, tag.position.y + px * 1.3), words, HORIZONTAL_ALIGNMENT_CENTER, w, px, Color8(255, 230, 158))
		if count >= 0:
			var rad := 27.0 * k * (1.0 + _bump)
			var at := Vector2(size.x - 40 * k, 42 * k)
			draw_circle(at, rad, Color(0.055, 0.03, 0.047, 0.9), true, -1, true)
			draw_circle(at, rad, LIT if count > 0 else LINE, false, 2.5 * k, true)
			px = roundi(26 * k * (1.0 + _bump))
			draw_string(small, Vector2(at.x - rad, at.y + px * 0.36), str(count), HORIZONTAL_ALIGNMENT_CENTER, rad * 2, px, Color.WHITE)

	func _draw_back(r: Rect2, k: float) -> void:
		var mid := r.get_center() - Vector2(0, r.size.y * 0.08)
		var ring := PackedVector2Array()
		var colors := PackedColorArray()
		var pts := [r.position, Vector2(r.get_center().x, r.position.y), Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.get_center().y), r.end,
				Vector2(r.get_center().x, r.end.y), Vector2(r.position.x, r.end.y), Vector2(r.position.x, r.get_center().y), r.position]
		for i in 8:
			ring = PackedVector2Array([mid, pts[i], pts[i + 1]])
			colors = PackedColorArray([Color("7a2817"), Color("2a1018"), Color("2a1018")])
			draw_polygon(ring, colors)
		var line := Art.box(Color(0, 0, 0, 0), LINE, 2, ceili(18 * k))
		line.draw_center = false
		draw_style_box(line, r.grow(9 * k))
		draw_style_box(line, r.grow(-8 * k))
		var s := r.size.x * 0.5
		draw_texture_rect(Art.mark("emblem", 256), Rect2(r.get_center() - Vector2(s, s) * 0.5, Vector2(s, s)), false)


# ---------------------------------------------------------------- feathers, sparks and glints

class Motes extends Control:
	const MANY := 54
	var land := ""           # "": all three lands, each its own
	var _m := []
	var _wait := 0.0
	var _rng := RandomNumberGenerator.new()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func scatter(of_land: String) -> void:
		land = of_land
		_m.clear()
		for i in MANY:
			var x := _rng.randf() * size.x
			_m.append({"k": land if land != "" else "angel" if x < size.x * 0.4 else "demon" if x > size.x * 0.6 else "amp", "x": x, "y": _rng.randf() * size.y,
					"v": 0.25 + _rng.randf() * 0.6, "a": _rng.randf() * TAU, "r": 1.2 + _rng.randf() * 2.4, "o": 0.35 + _rng.randf() * 0.5})

	func _process(delta: float) -> void:
		_wait += delta
		if _wait < 1.0 / 31.0 or not is_visible_in_tree():
			return
		var n := minf(_wait * 60.0 / 1.86, 3.0)   # (in steps of the drawing's own 32 ms)
		_wait = 0.0
		for p in _m:
			p.a += 0.03 * n
			match p.k:
				"demon":
					p.y -= p.v * 1.9 * n
					p.x += sin(p.a) * 0.7 * n
					if p.y < -8:
						p.y = size.y + 8
				"angel":
					p.y += p.v * 0.7 * n
					p.x += sin(p.a * 0.7) * 1.1 * n
					if p.y > size.y + 8:
						p.y = -8
				_:
					p.x += p.v * 0.8 * n
					if p.x > size.x * 0.66 and land == "":
						p.x = size.x * 0.36
					if p.x > size.x + 8:
						p.x = -8
		queue_redraw()

	func _draw() -> void:
		for p in _m:
			var at := Vector2(p.x, p.y)
			match p.k:
				"demon":
					draw_circle(at, p.r * 0.8, Color(1.0, (120 + 80 * sin(p.a * 2.0)) / 255.0, 0.196, p.o))
				"angel":
					var t := Transform2D(sin(p.a * 0.7) * 0.9 + 0.6, at)
					var leaf := PackedVector2Array()
					for i in 12:
						leaf.append(t * Vector2(cos(i / 12.0 * TAU) * p.r * 3.1, sin(i / 12.0 * TAU) * p.r * 0.95))
					draw_colored_polygon(leaf, Color(1, 1, 1, p.o))
					draw_line(t * Vector2(-p.r * 4.0, 0), t * Vector2(p.r * 2.6, 0), Color(0.745, 0.784, 0.88, p.o), 0.8)
				_:
					draw_circle(at, p.r * 0.6, Color(1.0, 1.0, 0.94, p.o * 0.7 * (0.5 + 0.5 * sin(p.a * 2.4))))


# ---------------------------------------------------------------- what must be drawn once before it is needed

# (fx_warmup.gd: the lettering's shader, and the light of the lighthouse, on tiny things of their own)
static func warm_node() -> Control:
	var c := Control.new()
	var w := Words.make("A", 12, "angel")
	c.add_child(w)
	var g := Light.new()
	c.add_child(g)
	return c


# The lighthouse's turning light and its glow, added to what is behind them.
class Light extends Control:
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m

	func _process(delta: float) -> void:
		_t += delta
		if is_visible_in_tree():
			queue_redraw()

	func _draw() -> void:
		var turn := _t / 16.0 * TAU
		var stops := [[0.0, 0.9], [0.45, 0.38], [0.8, 0.07], [1.0, 0.0]]
		for half in 2:
			var t := Transform2D(turn + PI * half, Vector2.ZERO)
			for i in 3:
				var a: Array = stops[i]
				var b: Array = stops[i + 1]
				var pts := PackedVector2Array()
				var colors := PackedColorArray()
				for e in [[a, -1.0], [b, -1.0], [b, 1.0], [a, 1.0]]:
					var p := t * Vector2(290.0 * e[0][0], 42.0 * e[0][0] * e[1])
					pts.append(Vector2(p.x, p.y * 0.5))
					var light := Color(1.0, 0.955, 0.72)
					colors.append(Color(light.r, light.g, light.b, e[0][1]))
				if i == 0:   # (it starts in a point)
					pts.remove_at(3)
					colors.remove_at(3)
				draw_polygon(pts, colors)
		var glow := 0.81 + 0.19 * sin(_t / 2.6 * PI)
		for ring in [[58.0, 0.10], [44.0, 0.12], [31.0, 0.18], [20.0, 0.30], [11.0, 0.45]]:
			draw_circle(Vector2.ZERO, ring[0], Color(1.0, 0.92, 0.66, ring[1] * glow))


# ---------------------------------------------------------------- keys

# Put into a full screen page: Tab and the arrow keys stay on its own buttons, and find the first one by themselves.
class Keeper extends Node:
	const MOVES := ["ui_focus_next", "ui_focus_prev", "ui_left", "ui_right", "ui_up", "ui_down"]
	var inside: Callable     # -> the part of the page that is on top now

	static func make(top: Callable) -> Keeper:
		var k := Keeper.new()
		k.inside = top
		return k

	func _ready() -> void:
		get_viewport().gui_focus_changed.connect(_moved)

	func _input(event: InputEvent) -> void:
		if not event is InputEventKey and not event is InputEventJoypadButton and not event is InputEventJoypadMotion:
			return
		for m in MOVES:
			if event.is_action_pressed(m) and _to_first():
				get_viewport().set_input_as_handled()
				return

	func _moved(_to: Control) -> void:
		_to_first.call_deferred()

	# If nothing on top has the keys: its first button gets them.
	func _to_first() -> bool:
		if not is_inside_tree():
			return false
		var on: Control = inside.call()
		if on == null or not on.is_visible_in_tree():
			return false
		var now := get_viewport().gui_get_focus_owner()
		if now != null and (now == on or on.is_ancestor_of(now)) and now.is_visible_in_tree():
			return false
		var first := first_in(on)
		if first != null:
			first.grab_focus()
		return first != null

	static func first_in(on: Node) -> Control:
		for c in on.get_children():
			if c is Control and not c.visible:
				continue
			if c is BaseButton and not c.disabled and c.focus_mode == Control.FOCUS_ALL:
				return c
			var got := first_in(c)
			if got != null:
				return got
		return null
