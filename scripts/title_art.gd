# The game's look on its opening screens (Ted, Dec 10: "something incredible (and more up-to-date)" for the splash,
# the loading wait and the title screen). Shared by the boot splash renderer (tools/make_splash.gd), the loading
# screen (loading_screen.gd) and the title screen (title_screen.gd):
#   Logo         the wordmark (Sara's brief, Dec 11): the picture tools/make_wordmark.py bakes (gold script "Halos",
#                a flaming "&", cracked-stone "HORNS" with lava and horns), animated by a shader (lava breathes,
#                flames flicker, a shine crosses the gold), the live halo with the chapel's star in it, the tagline.
#   Motes        halos falling on the left, embers rising on the right (drawn by hand: no particles).
#   menu_theme() buttons, panels and fields for the title menu.
# Fonts (assets/fonts, SIL Open Font License, licences beside them): New Rocker (HORNS, baked), Inter for the UI.
# (No class_name: use it through `const TitleArt = preload("res://scripts/title_art.gd")`.)
extends RefCounted

const LOGO_FONT_PATH := "res://assets/fonts/NewRocker-Regular.ttf"
const UI_FONT_PATH := "res://assets/fonts/Inter-SemiBold.otf"
const UI_FONT_LIGHT_PATH := "res://assets/fonts/Inter-Regular.otf"
const TAGLINE := "ANGELS HUNT"
const TAGLINE_2 := "DEMONS HIDE"

# Where the logo sits on the splash picture (fractions of it): the boot splash has it baked in here, and the loading
# screen draws the live one on the same spot, so the hand-over from one to the other doesn't jump.
const SPLASH_LOGO := Rect2(0.27, 0.0, 0.46, 0.6)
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


# The wordmark is a picture baked by tools/make_wordmark.py (Sara, Dec 11): "Halos" in gold script with swashes, a
# flaming gold "&", "HORNS" in cracked stone with lava and a pair of ridged horns. wordmark_fx.png says what the shader
# animates: R the lava and flame glow (it breathes, and blooms past the letters), G the gold (a shine sweeps across),
# B the flames (they flicker and waver). The halo over it, with the chapel's star inside, is drawn live.
const WORDMARK_PATH := "res://assets/splash/wordmark.png"
const WORDMARK_FX_PATH := "res://assets/splash/wordmark_fx.png"
const WORDMARK_ASPECT := 1600.0 / 1150.0
const HALO_C := Vector2(0.5, 0.085)    # the halo's centre and half-width, as fractions of the picture
const HALO_RX := 0.115                 # (make_wordmark.py HALO_C / HALO_RX: keep the two in step)
const STAR := Color(1.0, 0.9, 0.62)    # the chapel's star colour
# Sparks in HORNS (Ted, Dec 11: "Little sparks of fire going through them every here and there"): wordmark_flow.png
# (make_wordmark.py) says how far along its lava crack each crack pixel is; a spark's head runs down every crack (and on
# into its branches) at FLOW speed, trailing a short tail, and each pass lights or not by a hash of the pass and the
# picture's column band, so a few at a time are running. Read unfiltered (a blend of two places means nothing).
const WORDMARK_FLOW_PATH := "res://assets/splash/wordmark_flow.png"
const LOGO_SHADER := """
shader_type canvas_item;
render_mode blend_premul_alpha;
uniform sampler2D fx : filter_linear_mipmap;
uniform sampler2D flow : filter_nearest, hint_default_black;
uniform float shine = 1.0;
varying vec4 vc;
void vertex() { vc = COLOR; }
float hash1(float n) { uint h = uint(int(n) + 1000000) * 747796405u + 2891336453u; h = ((h >> 16u) ^ h) * 73244475u; h = (h >> 16u) ^ h; return float(h & 65535u) / 65535.0; }
// a spark on the crack pixel at uv: its head runs on at 0.85 flow periods a second, about one pass in three lit
float spark(vec2 uv) {
	float v = texture(flow, uv).r;
	if (v < 0.5 / 255.0) return 0.0;
	float p = (v * 255.0 - 1.0) / 254.0;
	float h = TIME * 0.85 - p;
	float d = fract(h);
	float on = step(0.6, hash1(floor(h) * 7.0 + floor(uv.x * 9.0) * 131.0));
	return on * exp(-d / 0.07) * smoothstep(0.0, 0.006, d);
}
void fragment() {
	vec2 uv = UV;
	float fb = texture(fx, uv).b;
	uv += vec2(sin(uv.y * 90.0 - TIME * 9.0), sin(uv.x * 70.0 + TIME * 6.0)) * 0.0022 * fb;
	vec4 c = texture(TEXTURE, uv);
	vec3 f = texture(fx, uv).rgb;
	float a = c.a * vc.a;
	vec3 rgb = c.rgb * a;
	float pos = fract(TIME * 0.12) * 1.8 - 0.4;
	float s = exp(-pow((uv.x + uv.y * 0.45 - pos) / 0.03, 2.0));
	rgb += vec3(1.0, 0.95, 0.8) * s * 0.55 * f.g * a * shine;
	float breathe = 0.7 + 0.3 * sin(TIME * 1.9 + uv.x * 7.0);
	float flick = 0.8 + 0.2 * sin(TIME * 17.0 + uv.x * 50.0) * sin(TIME * 11.0 + uv.y * 40.0);
	rgb += (vec3(1.0, 0.36, 0.06) * f.r * 0.7 * breathe + vec3(1.0, 0.62, 0.18) * f.b * 0.3 * flick) * vc.a;
	// sparks: the white-hot head on the crack, a flare of orange round it (the four neighbours 3 texels out)
	vec2 px = 4.0 / vec2(textureSize(flow, 0));
	float sp = spark(UV);
	float fl = spark(UV + vec2(px.x, 0.0)) + spark(UV - vec2(px.x, 0.0)) + spark(UV + vec2(0.0, px.y)) + spark(UV - vec2(0.0, px.y));
	rgb += (vec3(1.0, 0.95, 0.7) * sp * 2.4 + vec3(1.0, 0.52, 0.12) * fl * 0.55) * vc.a;
	a = max(a, clamp(fl * 0.5, 0.0, 1.0) * vc.a);
	COLOR = vec4(rgb, a);
}
"""


class Logo extends Control:
	# 0..1: how far the logo has arrived (it fades and grows in, the halo drops on).
	var reveal := 1.0:
		set(v):
			reveal = v
			queue_redraw()
			if _fg != null:
				_fg.queue_redraw()
	var show_tagline := false  # Ted, Dec 11: no "ANGELS HUNT / DEMONS HIDE" anywhere
	var animate := true
	var align := 0.5                # where the picture sits across the rect (0 left, 0.5 centred)
	var _t := 0.0
	var _fg: Control                # the halo and the tagline, drawn over the picture (without its shader)
	var _xf := Transform2D.IDENTITY
	var _art := Rect2()
	var _tex: Texture2D             # (held here: a texture only loaded inside _draw is freed before it's drawn)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var mat := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = LOGO_SHADER
		mat.shader = sh
		if ResourceLoader.exists(WORDMARK_FX_PATH):
			mat.set_shader_parameter("fx", load(WORDMARK_FX_PATH))
		if ResourceLoader.exists(WORDMARK_FLOW_PATH):
			mat.set_shader_parameter("flow", load(WORDMARK_FLOW_PATH))
		material = mat
		if ResourceLoader.exists(WORDMARK_PATH):
			_tex = load(WORDMARK_PATH)
		_fg = Control.new()
		_fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_fg.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_fg)
		_fg.draw.connect(_draw_fg)
		resized.connect(queue_redraw)

	func _process(delta: float) -> void:
		if animate and is_visible_in_tree():
			_t += delta
			queue_redraw()
			_fg.queue_redraw()

	func _layout() -> void:
		var h := minf(size.y, size.x / WORDMARK_ASPECT)
		var w := h * WORDMARK_ASPECT
		_art = Rect2(Vector2((size.x - w) * align, (size.y - h) * 0.5), Vector2(w, h))
		var e := 1.0 - pow(1.0 - clampf(reveal, 0.0, 1.0), 3.0)
		var grow := lerpf(0.86, 1.0, e)
		var pivot := _art.get_center()
		_xf = Transform2D(0.0, Vector2.ONE * grow, 0.0, pivot - pivot * grow + Vector2(0, (1.0 - e) * h * 0.06))

	func _draw() -> void:
		_layout()
		if _tex == null:
			return
		draw_set_transform_matrix(_xf)
		draw_texture_rect(_tex, _art, false, Color(1, 1, 1, clampf(reveal * 1.6, 0.0, 1.0)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_fg() -> void:
		_layout()
		var r := clampf(reveal, 0.0, 1.0)
		var a := clampf(r * 1.6, 0.0, 1.0)
		_fg.draw_set_transform_matrix(_xf)
		# the halo: dropped on as the logo arrives, then bobbing
		var drop := clampf((r - 0.3) / 0.7, 0.0, 1.0)
		var bounce := 1.0 - pow(1.0 - drop, 3.0) * cos(drop * 9.0) if drop < 1.0 else 1.0
		var c := _art.position + _art.size * HALO_C
		c.y += -(1.0 - bounce) * _art.size.y * 0.3 + sin(_t * 1.7) * _art.size.y * 0.008
		_halo(c, _art.size.x * HALO_RX, a * clampf(drop * 3.0, 0.0, 1.0))
		if show_tagline:
			_tagline(a)
		_fg.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# a gold ring seen a little from above, the chapel's star floating inside it (the ring's back half behind it)
	func _halo(c: Vector2, rx: float, a: float) -> void:
		if a <= 0.0:
			return
		var tilt := sin(_t * 0.8) * 0.05
		var squash := 0.26
		var wdt := rx * 0.07
		var ring := _xf * Transform2D(tilt, Vector2(1.0, squash), 0.0, c)
		_fg.draw_set_transform_matrix(ring)
		for g in [[3.6, 0.08], [2.3, 0.14], [1.5, 0.3]]:
			_fg.draw_arc(Vector2.ZERO, rx, 0.0, TAU, 72, Color(1.0, 0.85, 0.45, g[1] * a), wdt * g[0], true)
		_fg.draw_arc(Vector2.ZERO, rx, PI, TAU, 40, Color(0.78, 0.55, 0.2, a), wdt, true)
		_fg.draw_set_transform_matrix(_xf)
		_star(c + Vector2(0, -rx * 0.02), rx * 0.36, a)
		_fg.draw_set_transform_matrix(ring)
		_fg.draw_arc(Vector2.ZERO, rx, 0.0, PI, 40, Color(0.98, 0.78, 0.32, a), wdt, true)
		_fg.draw_arc(Vector2.ZERO, rx, PI * 0.12, PI * 0.88, 32, Color(1.0, 1.0, 0.9, 0.9 * a), wdt * 0.35, true)
		_fg.draw_set_transform_matrix(_xf)
		# a few twinkles riding the ring (as the game's own halo)
		for i in 4:
			var ang := _t * 0.55 + TAU * i / 4.0
			var p := c + Vector2(cos(ang) * rx, sin(ang) * rx * squash).rotated(tilt)
			var tw := 0.5 + 0.5 * sin(_t * 3.1 + i * 1.7)
			_sparkle(p, rx * (0.04 + 0.04 * tw), Color(1.0, 0.98, 0.85, a * (0.4 + 0.6 * tw)))

	# ChapelDress._starburst face-on: four long rays (the upright ones longer), four short ones between, a bright
	# heart, and the twelve hair-fine needles (here eight) flaring each in its own time.
	func _star(c: Vector2, r: float, a: float) -> void:
		var pulse := 1.0 + 0.05 * sin(_t * 2.3)
		r *= pulse
		for g in 5:   # a soft glow (stacked faint discs)
			_fg.draw_circle(c, r * (0.3 + 0.22 * g), Color(1.0, 0.9, 0.6, 0.05 * a))
		for j in 8:
			var ang := PI * 0.125 + PI * 0.25 * j
			var fl := clampf(sin(_t * 1.6 + j * 2.1) * 1.4 - 0.2, 0.0, 1.0)
			if fl > 0.0:
				var d := Vector2(cos(ang), sin(ang))
				var len := r * (1.55 + 0.5 * absf(sin(j * 1.7))) * (0.6 + 0.4 * fl)
				_ray(c, d, len, r * 0.03, Color(1.0, 0.97, 0.85, 0.85 * fl * a))
		for k in 4:
			var d := Vector2(cos(PI * 0.5 * k), sin(PI * 0.5 * k))
			_ray(c, d, r * (1.2 if k % 2 == 1 else 1.0), r * 0.2, Color(STAR, a))
			var dd := Vector2(cos(PI * 0.25 + PI * 0.5 * k), sin(PI * 0.25 + PI * 0.5 * k))
			_ray(c, dd, r * 0.56, r * 0.2, Color(STAR, a))
		for k in 4:
			var d := Vector2(cos(PI * 0.5 * k), sin(PI * 0.5 * k))
			_ray(c, d, r * (1.05 if k % 2 == 1 else 0.85), r * 0.07, Color(1.0, 1.0, 0.94, a))
		_fg.draw_circle(c, r * 0.14, Color(1.0, 1.0, 0.95, a))

	func _ray(c: Vector2, d: Vector2, length: float, w: float, col: Color) -> void:
		var n := Vector2(-d.y, d.x) * w
		_fg.draw_colored_polygon(PackedVector2Array([c + n, c + d * length, c - n, c - d * w]), col)

	func _sparkle(p: Vector2, s: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for k in 8:
			var rr := s if k % 2 == 0 else s * 0.28
			var ang := PI * 0.25 * k
			pts.append(p + Vector2(cos(ang), sin(ang)) * rr)
		_fg.draw_colored_polygon(pts, col)
		_fg.draw_circle(p, s * 0.9, Color(col, col.a * 0.18))

	# ANGELS HUNT (tiny halo over horns) DEMONS HIDE, under HORNS, with rules running out either side
	func _tagline(a: float) -> void:
		var ta = load("res://scripts/title_art.gd")
		var u := _art.size.y
		var px := maxi(8, int(u * 0.036))
		var tf: Font = ta.spaced(ta.ui_font(), int(px * 0.22))
		var w1: float = tf.get_string_size(TAGLINE, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var w2: float = tf.get_string_size(TAGLINE_2, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var mid := _art.get_center().x
		var gapc := px * 1.5
		var base := _art.position.y + u * 0.935
		var pa := Vector2(mid - gapc - w1, base)
		var pb := Vector2(mid + gapc, base)
		for p in [[pa, TAGLINE, Color(1.0, 0.93, 0.74, a)], [pb, TAGLINE_2, Color(1.0, 0.66, 0.45, a)]]:
			_fg.draw_string_outline(tf, p[0], p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(2, int(px * 0.25)), Color(INK, 0.85 * a))
			_fg.draw_string(tf, p[0], p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, px, p[2])
		var cy := base - px * 0.36
		var c := Vector2(mid, cy)
		var k := px * 0.35
		_fg.draw_set_transform_matrix(_xf * Transform2D(0.0, Vector2(1, 0.35), 0.0, c + Vector2(0, -k)))
		_fg.draw_arc(Vector2.ZERO, k, 0, TAU, 32, Color(1.0, 0.85, 0.45, a), k * 0.4, true)
		_fg.draw_set_transform_matrix(_xf)
		for s in [-1.0, 1.0]:
			_fg.draw_colored_polygon(PackedVector2Array([c + Vector2(s * k * 0.3, k * 0.7), c + Vector2(s * k * 1.4, -k * 0.1),
					c + Vector2(s * k, k * 0.8)]), Color(1.0, 0.45, 0.15, a))
		var lw := maxf(1.5, px * 0.07)
		var l_end := _art.position.x + _art.size.x * 0.17
		var r_end := _art.end.x - _art.size.x * 0.17
		if pa.x - px * 0.6 > l_end:
			_rule(Vector2(pa.x - px * 0.6, cy), Vector2(l_end, cy), lw, Color(1.0, 0.85, 0.5, 0.85 * a))
		if pb.x + w2 + px * 0.6 < r_end:
			_rule(Vector2(pb.x + w2 + px * 0.6, cy), Vector2(r_end, cy), lw, Color(1.0, 0.5, 0.25, 0.85 * a))

	func _rule(from: Vector2, to: Vector2, w: float, col: Color) -> void:
		_fg.draw_colored_polygon(PackedVector2Array([from + Vector2(0, -w), to, from + Vector2(0, w)]), col)
		_fg.draw_circle(from, w * 1.6, col)


# Halos falling from heaven on the left, embers rising from the ashes on the right. `density` scales how many.
# (Ted, Dec 11: "remove the star from those" so they read as halos, "and make them fall from the sky (heaven), while
# the embers still rise": each halo is a plain gold ring, tumbling a little as it drifts down, back half dimmer.)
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
		var y := _rng.randf_range(0.0, 1.0) if anywhere else (1.03 if ember else -0.03)
		var life := _rng.randf_range(5.0, 11.0) if ember else _rng.randf_range(9.0, 16.0)
		var vel := Vector2(_rng.randf_range(-0.01, 0.01), -_rng.randf_range(0.05, 0.12) * 1.5) if ember \
				else Vector2(_rng.randf_range(-0.006, 0.006), _rng.randf_range(0.045, 0.09))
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
			var sway := sin(_t * (1.3 if p[4] == 1 else 0.6) + p[6]) * (0.02 if p[4] == 1 else 0.016)
			p[0] += (p[1] + Vector2(sway, 0.0)) * delta
			if p[2] < p[3] and p[0].y > -0.05 and p[0].y < 1.06:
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
				# a halo seen a little from above, rocking as it falls (the squash breathes, the ring tilts)
				var tw := 0.5 + 0.5 * sin(_t * 2.3 + p[6] * 3.0)
				var r: float = 8.0 * p[5] * unit
				var squash := 0.3 + 0.12 * sin(_t * 1.1 + p[6] * 2.0)
				var tilt := sin(_t * 0.9 + p[6]) * 0.35
				var a := life_a * (0.75 + 0.25 * tw)
				var w: float = 2.0 * unit * p[5]
				draw_set_transform(at, tilt, Vector2(1.0, squash))
				draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(1.0, 0.8, 0.4, 0.16 * a), w * 3.2, true)
				draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(0.45, 0.26, 0.06, 0.45 * a), w * 1.9, true)   # (a dark edge: reads on a bright sky)
				draw_arc(Vector2.ZERO, r, PI, TAU, 16, Color(0.85, 0.6, 0.25, 0.6 * a), w, true)
				draw_arc(Vector2.ZERO, r, 0.0, PI, 16, Color(1.0, 0.9, 0.55, 0.95 * a), w * 1.15, true)
				draw_arc(Vector2.ZERO, r, PI * 0.2, PI * 0.8, 10, Color(1.0, 1.0, 0.9, 0.7 * a * tw), w * 0.45, true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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


# The lobby in the title menu's style (Ted, Dec 11: "can we make it look nicer/fancier like the main menu?"): the
# themed panel with a gold inner frame and corner scrolls, its heading in the logo's lettering over a gold rule with
# the little halo-over-horns mark, and a soft vignette over the live map behind it (shown only while the panel is).
# Looks only: nothing is added to or moved in the panel's box, so every control and its path stay as they were.
static func dress_lobby(panel: PanelContainer, title: Label) -> void:
	if DisplayServer.get_name() == "headless":
		return
	panel.theme = menu_theme()
	title.add_theme_font_override("font", logo_font())
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.48))
	title.add_theme_color_override("font_outline_color", Color(0.14, 0.05, 0.02))
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_shadow_color", Color(1.0, 0.5, 0.12, 0.35))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 0)
	title.add_theme_constant_override("shadow_outline_size", 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	title.custom_minimum_size.y = 76
	var rule := Control.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.add_child(rule)
	rule.draw.connect(func(): _lobby_rule(rule))
	var frame := Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(frame)
	frame.draw.connect(func(): _lobby_frame(frame))
	var vig := TextureRect.new()
	var vg := Gradient.new()
	vg.set_color(0, Color(0.03, 0.01, 0.02, 0.05))
	vg.set_color(1, Color(0.03, 0.01, 0.02, 0.62))
	vg.set_offset(0, 0.35)
	var vt := GradientTexture2D.new()
	vt.gradient = vg
	vt.fill = GradientTexture2D.FILL_RADIAL
	vt.fill_from = Vector2(0.5, 0.5)
	vt.fill_to = Vector2(1.08, 1.08)
	vig.texture = vt
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var host := panel.get_parent()
	host.add_child(vig)
	host.move_child(vig, panel.get_index())
	vig.visible = panel.visible
	panel.visibility_changed.connect(func(): vig.visible = panel.visible)


# Under the lobby's heading: gold rules running out from a tiny halo over a pair of horns.
static func _lobby_rule(c: Control) -> void:
	var y := c.size.y - 14.0
	var mid := c.size.x * 0.5
	var reach := minf(c.size.x * 0.42, 190.0)
	for s in [-1.0, 1.0]:
		var col := Color(1.0, 0.84, 0.5, 0.85) if s < 0 else Color(1.0, 0.55, 0.25, 0.85)
		c.draw_colored_polygon(PackedVector2Array([Vector2(mid + s * 22, y - 1.5), Vector2(mid + s * reach, y),
				Vector2(mid + s * 22, y + 1.5)]), col)
		var e := Vector2(mid + s * (reach + 6), y)
		c.draw_colored_polygon(PackedVector2Array([e + Vector2(-4, 0), e + Vector2(0, -4), e + Vector2(4, 0), e + Vector2(0, 4)]), col)
		c.draw_colored_polygon(PackedVector2Array([Vector2(mid + s * 3, y + 5), Vector2(mid + s * 13, y - 3),
				Vector2(mid + s * 9, y + 6)]), Color(1.0, 0.45, 0.15))
	c.draw_set_transform(Vector2(mid, y - 6), 0.0, Vector2(1, 0.35))
	c.draw_arc(Vector2.ZERO, 9.0, 0, TAU, 28, Color(1.0, 0.85, 0.45), 3.0, true)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# A thin gold frame inside the panel's edge, with a scroll curling at each corner.
static func _lobby_frame(c: Control) -> void:
	var r := Rect2(Vector2(7, 7), c.size - Vector2(14, 14))
	if r.size.x < 40 or r.size.y < 40:
		return
	var col := Color(1.0, 0.8, 0.45, 0.32)
	c.draw_rect(r.grow(-1), col, false, 1.0, true)
	for k in 4:
		var corner := Vector2(r.position.x if k % 2 == 0 else r.end.x, r.position.y if k < 2 else r.end.y)
		var sx := 1.0 if k % 2 == 0 else -1.0
		var sy := 1.0 if k < 2 else -1.0
		var pts := PackedVector2Array()
		for i in 25:
			var t := float(i) / 24.0
			var ang := t * PI * 1.6
			var rad := 11.0 * (1.0 - 0.6 * t)
			pts.append(corner + Vector2(sx, sy) * (Vector2(12, 12) + Vector2(-cos(ang), -sin(ang)) * rad))
		c.draw_polyline(pts, Color(1.0, 0.82, 0.48, 0.75), 2.0, true)
		c.draw_line(corner + Vector2(sx * 24, sy * 1), corner + Vector2(sx * 60, sy * 1), Color(1.0, 0.82, 0.48, 0.6), 2.0, true)
		c.draw_line(corner + Vector2(sx * 1, sy * 24), corner + Vector2(sx * 1, sy * 60), Color(1.0, 0.82, 0.48, 0.6), 2.0, true)
