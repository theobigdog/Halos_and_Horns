# The game's look on its opening screens (Ted, Dec 10: "something incredible (and more up-to-date)" for the splash,
# the loading wait and the title screen). Shared by the boot splash renderer (tools/make_splash.gd), the loading
# screen (loading_screen.gd) and the title screen (title_screen.gd):
#   Logo         the wordmark: HALOS in gold, HORNS in ember, a floating halo over the O, horns growing out of the H,
#                and the tagline. Drawn live from the bundled fonts, so the halo bobs and the horns smoulder.
#   Motes        halo sparkles drifting up on the left, embers rising on the right (drawn by hand: no particles).
#   menu_theme() buttons, panels and fields for the title menu.
# Fonts (assets/fonts, SIL Open Font License, licences beside them): New Rocker for the lettering, Inter for the UI.
# (No class_name: use it through `const TitleArt = preload("res://scripts/title_art.gd")`.)
extends RefCounted

const LOGO_FONT_PATH := "res://assets/fonts/NewRocker-Regular.ttf"
const UI_FONT_PATH := "res://assets/fonts/Inter-SemiBold.otf"
const UI_FONT_LIGHT_PATH := "res://assets/fonts/Inter-Regular.otf"
const TAGLINE := "ANGELS HUNT"
const TAGLINE_2 := "DEMONS HIDE"

# Where the logo sits on the splash picture (fractions of it): the boot splash has it baked in here, and the loading
# screen draws the live one on the same spot, so the hand-over from one to the other doesn't jump.
const SPLASH_LOGO := Rect2(0.15, 0.015, 0.7, 0.33)
# The loading screen's chase: sprite strips drawn by tools/make_splash.gd (FRAMES run frames, then one standing).
const RUN_FRAMES := 8
const SPRITE_SIZE := Vector2i(320, 400)

const GOLD := Color(1.0, 0.82, 0.42)
const IVORY := Color(1.0, 0.96, 0.88)
const EMBER := Color(1.0, 0.42, 0.12)
const INK := Color(0.07, 0.03, 0.04)

static var _fonts := {}


static func font(path: String) -> Font:
	if not _fonts.has(path):
		var f: Font = load(path) if ResourceLoader.exists(path) else null
		if f == null:
			var sf := SystemFont.new()   # (only if the bundled font is somehow missing)
			sf.font_names = PackedStringArray(["Georgia", "Times New Roman"])
			f = sf
		_fonts[path] = f
	return _fonts[path]


static func logo_font() -> Font:
	return font(LOGO_FONT_PATH)


static func ui_font() -> Font:
	return font(UI_FONT_PATH)


static func spaced(base: Font, glyph_px: int) -> FontVariation:
	var v := FontVariation.new()
	v.base_font = base
	v.spacing_glyph = glyph_px
	return v


# The lettering's colours: the fills are drawn in two code colours that this shader turns into gradients
# (magenta = HALOS's gold, cyan = HORNS's ember), with a shine sweeping across now and then. Everything else passes.
const LOGO_SHADER := """
shader_type canvas_item;
uniform float y_top = 0.0;
uniform float y_bot = 100.0;
uniform float sweep_w = 1000.0;
uniform float shine = 1.0;
varying vec2 lp;
void vertex() { lp = VERTEX; }
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void fragment() {
	vec4 c = COLOR;
	float t = clamp((lp.y - y_top) / max(y_bot - y_top, 1.0), 0.0, 1.0);
	bool angel = c.r > 0.9 && c.g < 0.1 && c.b > 0.9;
	bool demon = c.r < 0.1 && c.g > 0.9 && c.b > 0.9;
	if (angel || demon) {
		vec3 col;
		if (angel) {
			col = mix(vec3(1.0, 0.99, 0.93), vec3(1.0, 0.83, 0.4), smoothstep(0.0, 0.55, t));
			col = mix(col, vec3(0.78, 0.47, 0.14), smoothstep(0.55, 1.0, t));
			// the bevel: a bright lip just under the top of each letter
			col += vec3(0.25, 0.2, 0.1) * smoothstep(0.12, 0.0, abs(t - 0.1));
		} else {
			col = mix(vec3(1.0, 0.74, 0.3), vec3(0.93, 0.22, 0.07), smoothstep(0.05, 0.55, t));
			col = mix(col, vec3(0.38, 0.03, 0.05), smoothstep(0.55, 1.0, t));
			// slow ember flicker in the lower half
			float n = h21(floor(lp / 6.0) + floor(TIME * 7.0));
			col += vec3(0.35, 0.1, 0.0) * n * smoothstep(0.5, 1.0, t) * 0.5;
		}
		float pos = fract(TIME * 0.16) * sweep_w * 1.8 - sweep_w * 0.4;
		float s = exp(-pow((lp.x + (lp.y - y_top) * 0.45 - pos) / 26.0, 2.0));
		col += vec3(1.0, 0.95, 0.8) * s * 0.75 * shine;
		c.rgb = col;
	}
	COLOR = c;
}
"""


class Logo extends Control:
	# 0..1: how far the logo has arrived (letters fade/scale in, the halo drops on, the horns grow).
	var reveal := 1.0:
		set(v):
			reveal = v
			queue_redraw()
	var show_tagline := true
	var animate := true
	var align := 0.5                # where the lettering sits across the rect (0 left, 0.5 centred)
	var _t := 0.0
	var _mat: ShaderMaterial

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mat = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = LOGO_SHADER
		_mat.shader = sh
		material = _mat
		resized.connect(queue_redraw)

	func _process(delta: float) -> void:
		if animate and is_visible_in_tree():
			_t += delta
			queue_redraw()

	# The lettering's size for this rect (the font size of HALOS / HORNS).
	func _big() -> float:
		var f := TitleArt_font()
		var w100: float = f.get_string_size("HALOS", HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x \
				+ f.get_string_size("HORNS", HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x \
				+ f.get_string_size("&", HORIZONTAL_ALIGNMENT_LEFT, -1, 62).x + 2.0 * 100.0 * 0.14
		var by_w := 100.0 * size.x * 0.96 / maxf(w100, 1.0)
		var by_h := size.y / (1.75 if show_tagline else 1.45)
		return maxf(8.0, minf(by_w, by_h))

	func TitleArt_font() -> Font:
		return load("res://scripts/title_art.gd").logo_font()

	func _draw() -> void:
		var f := TitleArt_font()
		var big := _big()
		var amp_px := big * 0.62
		var gap := big * 0.14
		var bi := int(big)
		var ai := int(amp_px)
		var w_halos: float = f.get_string_size("HALOS", HORIZONTAL_ALIGNMENT_LEFT, -1, bi).x
		var w_amp: float = f.get_string_size("&", HORIZONTAL_ALIGNMENT_LEFT, -1, ai).x
		var w_horns: float = f.get_string_size("HORNS", HORIZONTAL_ALIGNMENT_LEFT, -1, bi).x
		var total := w_halos + gap + w_amp + gap + w_horns
		var ascent: float = f.get_ascent(bi)
		var cap := ascent * 0.74            # (New Rocker's capitals stand about this much of the ascent)
		var block_h := big * (1.75 if show_tagline else 1.45)
		var top := (size.y - block_h) * 0.5
		var base := top + big * 0.42 + ascent
		var x0 := (size.x - total) * align
		var r := clampf(reveal, 0.0, 1.0)
		var ease_in := 1.0 - pow(1.0 - r, 3.0)
		# the whole wordmark rises a little and grows into place as it arrives
		var grow := lerpf(0.86, 1.0, ease_in)
		var pivot := Vector2(size.x * 0.5, base - cap * 0.5)
		_xf = Transform2D(0.0, Vector2.ONE * grow, 0.0, pivot - pivot * grow + Vector2(0, (1.0 - ease_in) * big * 0.25))
		draw_set_transform_matrix(_xf)
		var a := clampf(r * 1.6, 0.0, 1.0)
		_mat.set_shader_parameter("y_top", base - cap - big * 0.04)
		_mat.set_shader_parameter("y_bot", base + big * 0.05)
		_mat.set_shader_parameter("sweep_w", size.x)
		var x_amp := x0 + w_halos + gap
		var x_horns := x_amp + w_amp + gap
		var amp_base := base - cap * 0.5 + f.get_ascent(ai) * 0.36
		var words := [["HALOS", x0, base, bi, Color(1, 0, 1, a)], ["&", x_amp, amp_base, ai, Color(1.0, 0.94, 0.86, a)],
				["HORNS", x_horns, base, bi, Color(0, 1, 1, a)]]
		# a soft dark glow behind everything (reads over any backdrop), then a drop shadow, then the ink outline
		for w in words:
			draw_string_outline(f, Vector2(w[1], w[2]), w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[3], int(big * 0.34), Color(0.02, 0.0, 0.02, 0.22 * a))
		for w in words:
			draw_string_outline(f, Vector2(w[1], w[2]) + Vector2(big * 0.03, big * 0.06), w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[3], int(big * 0.09), Color(0, 0, 0, 0.55 * a))
		# the horns go behind the H's outline, so they look rooted in the letter
		var w_h: float = f.get_string_size("H", HORIZONTAL_ALIGNMENT_LEFT, -1, bi).x
		var grow_h := clampf((r - 0.45) / 0.55, 0.0, 1.0)
		for side in [-1.0, 1.0]:
			var stem := x_horns + w_h * (0.24 if side < 0 else 0.76)
			_horn(Vector2(stem, base - cap + big * 0.04), side, big, grow_h, a)
		for w in words:
			draw_string_outline(f, Vector2(w[1], w[2]), w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[3], int(big * 0.085), Color(INK, a))
		for w in words:
			draw_string(f, Vector2(w[1], w[2]), w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[3], w[4])
		# the halo over the O, dropped on as the logo arrives, then bobbing
		var w_hal: float = f.get_string_size("HAL", HORIZONTAL_ALIGNMENT_LEFT, -1, bi).x
		var w_o: float = f.get_string_size("O", HORIZONTAL_ALIGNMENT_LEFT, -1, bi).x
		var drop := clampf((r - 0.3) / 0.7, 0.0, 1.0)
		var bounce := 1.0 - pow(1.0 - drop, 3.0) * cos(drop * 9.0) if drop < 1.0 else 1.0
		var hy := base - cap - big * 0.2 - (1.0 - bounce) * big * 1.4 + sin(_t * 1.7) * big * 0.035
		_halo(Vector2(x0 + w_hal + w_o * 0.5, hy), w_o * 0.6, big, a * clampf(drop * 3.0, 0.0, 1.0))
		if show_tagline:
			_tagline(base + big * 0.42, big, a, x0, total)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _halo(c: Vector2, rx: float, big: float, a: float) -> void:
		if a <= 0.0:
			return
		var tilt := sin(_t * 0.8) * 0.07
		var squash := 0.27
		var wdt := big * 0.05
		draw_set_transform_matrix(_xf * Transform2D(tilt, Vector2(1.0, squash), 0.0, c))
		for g in [[3.4, 0.10], [2.2, 0.18], [1.4, 0.35]]:
			draw_arc(Vector2.ZERO, rx, 0.0, TAU, 72, Color(1.0, 0.85, 0.45, g[1] * a), wdt * g[0], true)
		draw_arc(Vector2.ZERO, rx, 0.0, TAU, 72, Color(0.98, 0.78, 0.32, a), wdt, true)
		draw_arc(Vector2.ZERO, rx, PI * 0.05, PI * 0.95, 40, Color(1.0, 1.0, 0.9, 0.9 * a), wdt * 0.35, true)
		draw_set_transform_matrix(_xf_now())
		# five twinkling stars riding the ring (as the game's own halo)
		for i in 5:
			var ang := _t * 0.55 + TAU * i / 5.0
			var p := c + Vector2(cos(ang) * rx, sin(ang) * rx * squash).rotated(tilt)
			var tw := 0.5 + 0.5 * sin(_t * 3.1 + i * 1.7)
			_star(p, big * (0.035 + 0.03 * tw), Color(1.0, 0.98, 0.85, a * (0.45 + 0.55 * tw)))

	# the transform _draw set for the whole wordmark (grow and rise)
	var _xf := Transform2D.IDENTITY
	func _xf_now() -> Transform2D:
		return _xf

	func _star(p: Vector2, s: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for k in 8:
			var rr := s if k % 2 == 0 else s * 0.28
			var ang := PI * 0.25 * k
			pts.append(p + Vector2(cos(ang), sin(ang)) * rr)
		draw_colored_polygon(pts, col)
		draw_circle(p, s * 0.9, Color(col, col.a * 0.18))

	func _horn(root: Vector2, side: float, big: float, grow: float, a: float) -> void:
		if grow <= 0.0:
			return
		# a curved, tapering horn: out and up from the top of a stem, tip turned in a touch
		var p0 := root
		var p1 := root + Vector2(side * big * 0.34, -big * 0.02)
		var p2 := root + Vector2(side * big * 0.27, -big * 0.5)
		var n := 18
		var spine := PackedVector2Array()
		for i in n + 1:
			var t := float(i) / n * grow
			spine.append(p0.lerp(p1, t).lerp(p1.lerp(p2, t), t))
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		var lc := PackedColorArray()
		var rc := PackedColorArray()
		var base_w := big * 0.075
		for i in spine.size():
			var t := float(i) / n
			var d := (spine[mini(i + 1, n)] - spine[maxi(i - 1, 0)]).normalized()
			var nrm := Vector2(-d.y, d.x)
			var w := base_w * (1.0 - t * 0.94) * (0.9 + 0.1 * sin(t * 40.0))   # (ridged)
			left.append(spine[i] + nrm * w)
			right.append(spine[i] - nrm * w)
			var col := Color(0.18, 0.03, 0.04).lerp(Color(0.62, 0.1, 0.05), t).lerp(Color(1.0, 0.62, 0.2), maxf(t - 0.6, 0.0) * 2.5)
			lc.append(Color(col, a))
			rc.append(Color(col.darkened(0.35), a))
		var poly := PackedVector2Array()
		var cols := PackedColorArray()
		for i in left.size():
			poly.append(left[i])
			cols.append(lc[i])
		for i in range(right.size() - 1, -1, -1):
			poly.append(right[i])
			cols.append(rc[i])
		var outline := poly.duplicate()
		outline.append(poly[0])
		draw_polyline(outline, Color(INK, a), big * 0.05, true)
		draw_polygon(poly, cols)
		# a sheen along the outer curve, and an ember at the tip
		var sheen := PackedVector2Array()
		for i in range(2, left.size() - 2):
			sheen.append(spine[i].lerp(left[i] if side > 0 else right[i], 0.55))
		if sheen.size() > 1:
			draw_polyline(sheen, Color(1.0, 0.7, 0.5, 0.35 * a), big * 0.012, true)
		var tip := spine[spine.size() - 1]
		var fl := 0.7 + 0.3 * sin(_t * 9.0 + side * 2.0) * sin(_t * 5.3)
		draw_circle(tip, big * 0.05 * fl, Color(1.0, 0.45, 0.1, 0.25 * a * grow))
		draw_circle(tip, big * 0.022 * fl, Color(1.0, 0.8, 0.4, 0.7 * a * grow))

	func _tagline(y: float, big: float, a: float, x0: float, total: float) -> void:
		var tf: Font = load("res://scripts/title_art.gd").spaced(load("res://scripts/title_art.gd").ui_font(), int(big * 0.045))
		var px := int(big * 0.2)
		var w1: float = tf.get_string_size(TAGLINE, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var w2: float = tf.get_string_size(TAGLINE_2, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var mid := x0 + total * 0.5
		var gapc := big * 0.32
		var base := y + tf.get_ascent(px)
		var pa := Vector2(mid - gapc - w1, base)
		var pb := Vector2(mid + gapc, base)
		for p in [[pa, TAGLINE, Color(1.0, 0.93, 0.74, a)], [pb, TAGLINE_2, Color(1.0, 0.66, 0.45, a)]]:
			draw_string_outline(tf, p[0], p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(big * 0.05), Color(INK, 0.85 * a))
			draw_string(tf, p[0], p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, px, p[2])
		# the centre mark: a tiny halo over a pair of horns, and rules running out to the lettering's ends
		var cy := base - px * 0.36
		var c := Vector2(mid, cy)
		draw_set_transform_matrix(_xf * Transform2D(0.0, Vector2(1, 0.35), 0.0, c + Vector2(0, -big * 0.07)))
		draw_arc(Vector2.ZERO, big * 0.07, 0, TAU, 32, Color(1.0, 0.85, 0.45, a), big * 0.03, true)
		draw_set_transform_matrix(_xf_now())
		for s in [-1.0, 1.0]:
			var hp := PackedVector2Array([c + Vector2(s * big * 0.02, big * 0.05), c + Vector2(s * big * 0.1, -big * 0.0),
					c + Vector2(s * big * 0.075, big * 0.06)])
			draw_colored_polygon(hp, Color(1.0, 0.45, 0.15, a))
		var lw := maxf(1.5, big * 0.012)
		var l_end := x0 + big * 0.1
		var r_end := x0 + total - big * 0.1
		if pa.x - big * 0.12 > l_end:
			_rule(Vector2(pa.x - big * 0.12, cy), Vector2(l_end, cy), lw, Color(1.0, 0.85, 0.5, 0.85 * a))
		if pb.x + w2 + big * 0.12 < r_end:
			_rule(Vector2(pb.x + w2 + big * 0.12, cy), Vector2(r_end, cy), lw, Color(1.0, 0.5, 0.25, 0.85 * a))

	func _rule(from: Vector2, to: Vector2, w: float, col: Color) -> void:
		var pts := PackedVector2Array([from + Vector2(0, -w), to, from + Vector2(0, w)])
		draw_colored_polygon(pts, col)
		draw_circle(from, w * 1.6, col)


# Halo sparkles drifting up on the left, embers rising on the right. `density` scales how many.
class Motes extends Control:
	var density := 1.0
	var _p: Array = []      # [pos, vel, age, life, kind, size, phase]
	var _rng := RandomNumberGenerator.new()
	var _spawn := 0.0
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rng.seed = 7
		for i in int(60 * density):
			_add(true)

	func _add(anywhere: bool) -> void:
		var ember := _rng.randf() < 0.5
		var x := _rng.randf_range(0.52, 1.0) if ember else _rng.randf_range(0.0, 0.48)
		var y := _rng.randf_range(0.0, 1.0) if anywhere else 1.03
		var life := _rng.randf_range(5.0, 11.0)
		var vel := Vector2(_rng.randf_range(-0.01, 0.01), -_rng.randf_range(0.05, 0.12) * (1.5 if ember else 0.8))
		_p.append([Vector2(x, y), vel, _rng.randf_range(0.0, life * 0.8) if anywhere else 0.0, life,
				1 if ember else 0, _rng.randf_range(0.6, 1.4), _rng.randf() * TAU])

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_t += delta
		_spawn += delta * 9.0 * density
		while _spawn >= 1.0:
			_spawn -= 1.0
			_add(false)
		var keep: Array = []
		for p in _p:
			p[2] += delta
			var sway := sin(_t * (1.3 if p[4] == 1 else 0.7) + p[6]) * (0.02 if p[4] == 1 else 0.012)
			p[0] += (p[1] + Vector2(sway, 0.0)) * delta
			if p[2] < p[3] and p[0].y > -0.05:
				keep.append(p)
		_p = keep
		queue_redraw()

	func _draw() -> void:
		var s := size
		var unit := s.y / 1080.0
		for p in _p:
			var life_a := clampf(p[2] / 0.8, 0.0, 1.0) * clampf((p[3] - p[2]) / 1.5, 0.0, 1.0)
			var at := Vector2(p[0].x * s.x, p[0].y * s.y)
			if p[4] == 1:
				var fl := 0.6 + 0.4 * sin(_t * 11.0 + p[6] * 5.0)
				var r: float = 2.6 * p[5] * unit
				draw_circle(at, r * 3.2, Color(1.0, 0.35, 0.05, 0.12 * life_a * fl))
				draw_circle(at, r, Color(1.0, 0.62 + 0.2 * fl, 0.25, 0.85 * life_a))
			else:
				var tw := 0.5 + 0.5 * sin(_t * 2.3 + p[6] * 3.0)
				var r: float = 5.5 * p[5] * unit
				draw_set_transform(at, 0.0, Vector2(1.0, 0.36))
				draw_arc(Vector2.ZERO, r, 0.0, TAU, 20, Color(1.0, 0.88, 0.5, 0.55 * life_a * (0.5 + 0.5 * tw)), 2.2 * unit, true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				draw_circle(at, r * 0.35 * tw, Color(1.0, 1.0, 0.9, 0.5 * life_a))


static func _box(bg: Color, border: Color, bw: int, radius: int, pad := Vector2(14, 8)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad.x
	sb.content_margin_right = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_bottom = pad.y
	sb.anti_aliasing = true
	return sb


# The title menu's look: dark glass panels edged in gold, buttons that warm to ember when hovered.
static func menu_theme() -> Theme:
	var th := Theme.new()
	th.default_font = ui_font()
	th.default_font_size = 17
	var panel := _box(Color(0.055, 0.04, 0.06, 0.86), Color(1.0, 0.8, 0.45, 0.45), 2, 18, Vector2(6, 6))
	panel.shadow_color = Color(0, 0, 0, 0.45)
	panel.shadow_size = 26
	panel.shadow_offset = Vector2(0, 8)
	th.set_stylebox("panel", "PanelContainer", panel)
	var normal := _box(Color(0.13, 0.095, 0.12, 0.92), Color(1.0, 0.8, 0.45, 0.28), 1, 11)
	var hover := _box(Color(0.24, 0.12, 0.1, 0.96), Color(1.0, 0.7, 0.35, 0.95), 2, 11)
	hover.shadow_color = Color(1.0, 0.45, 0.12, 0.28)
	hover.shadow_size = 10
	var pressed := _box(Color(0.42, 0.13, 0.07, 1.0), Color(1.0, 0.82, 0.5, 1.0), 2, 11)
	var disabled := _box(Color(0.1, 0.09, 0.1, 0.7), Color(1, 1, 1, 0.08), 1, 11)
	var focus := _box(Color(0, 0, 0, 0), Color(1.0, 0.88, 0.55, 0.9), 2, 11)
	for kind in ["Button", "OptionButton"]:
		th.set_stylebox("normal", kind, normal)
		th.set_stylebox("hover", kind, hover)
		th.set_stylebox("pressed", kind, pressed)
		th.set_stylebox("hover_pressed", kind, pressed)
		th.set_stylebox("disabled", kind, disabled)
		th.set_stylebox("focus", kind, focus)
		th.set_color("font_color", kind, IVORY)
		th.set_color("font_hover_color", kind, Color(1.0, 0.9, 0.62))
		th.set_color("font_pressed_color", kind, Color(1, 1, 1))
		th.set_color("font_focus_color", kind, IVORY)
		th.set_color("font_disabled_color", kind, Color(1, 1, 1, 0.35))
	var field := _box(Color(0.03, 0.02, 0.035, 0.9), Color(1.0, 0.8, 0.45, 0.25), 1, 9, Vector2(12, 7))
	var field_focus := _box(Color(0.05, 0.03, 0.05, 0.95), Color(1.0, 0.82, 0.5, 0.9), 2, 9, Vector2(12, 7))
	th.set_stylebox("normal", "LineEdit", field)
	th.set_stylebox("focus", "LineEdit", field_focus)
	th.set_color("font_color", "LineEdit", IVORY)
	th.set_color("font_placeholder_color", "LineEdit", Color(1, 0.9, 0.8, 0.35))
	th.set_color("caret_color", "LineEdit", GOLD)
	th.set_color("font_color", "Label", Color(1.0, 0.93, 0.84))
	var sep := StyleBoxLine.new()
	sep.color = Color(1.0, 0.75, 0.4, 0.3)
	sep.thickness = 1
	sep.grow_begin = -8
	sep.grow_end = -8
	th.set_stylebox("separator", "HSeparator", sep)
	th.set_constant("separation", "HSeparator", 14)
	var pop := _box(Color(0.08, 0.055, 0.075, 0.98), Color(1.0, 0.8, 0.45, 0.4), 1, 10, Vector2(6, 6))
	th.set_stylebox("panel", "PopupMenu", pop)
	th.set_stylebox("hover", "PopupMenu", _box(Color(0.35, 0.14, 0.08, 1.0), Color(0, 0, 0, 0), 0, 7))
	th.set_color("font_color", "PopupMenu", IVORY)
	th.set_color("font_hover_color", "PopupMenu", Color(1.0, 0.9, 0.62))
	return th


# The update button stands out: gold, dark lettering (main._refresh_update_row shows it when a newer version is out).
static func style_update_button(b: Button) -> void:
	var n := _box(Color(0.98, 0.76, 0.32), Color(1.0, 0.95, 0.75), 2, 12, Vector2(16, 10))
	n.shadow_color = Color(1.0, 0.7, 0.2, 0.35)
	n.shadow_size = 14
	var h := _box(Color(1.0, 0.85, 0.45), Color(1, 1, 1), 2, 12, Vector2(16, 10))
	h.shadow_color = Color(1.0, 0.75, 0.25, 0.6)
	h.shadow_size = 20
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), Color(1, 1, 1, 0.9), 2, 12))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Color(0.2, 0.08, 0.03))
	b.add_theme_font_size_override("font_size", 18)
