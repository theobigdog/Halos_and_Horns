# The loading screen (Ted, Dec 10: "some fun animations to look at while you wait for the game to load"). It takes over
# from the boot splash on the first frame (the same picture, assets/splash/splash_bg.png, with the logo drawn live on
# the very spot the boot splash has it baked, so nothing jumps), then the halo starts to bob, embers and sparkles
# drift, and a little chase plays along the bottom: Krampus runs from Amari, hops into a pumpkin in a puff of smoke,
# Amari runs past, stops, looks round, gives up; the pumpkin giggles, and the chase comes back the other way.
# main.gd's startup is split into steps (main._boot_step) so this gets frames between them; `step()` moves the bar.
# `finish()` fades it away into the title screen. Drawn entirely by hand (no particles).
extends CanvasLayer

const TitleArt = preload("res://scripts/title_art.gd")

signal gone

const LOOP := 13.5

# What the bar says during each startup step (main._boot_step's keys), and between them.
const CAPTIONS := {
	"start": "Polishing halos",
	"map": "Laying out the map",
	"player": "Sharpening horns",
	"menus": "Hanging the menus",
	"settings": "Remembering your look",
	"title": "Raising the chapel, stoking the Den",
	"warm": "Tuning the theremin and teaching pumpkins to sit still",
}

var _back: ColorRect
var _pic: TextureRect
var _logo: Control
var _toon: Toon
var _bar_target := 0.0
var _bar := 0.0
var _caption := "Polishing halos"
var _t := 0.0
var _closing := false


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	_back = ColorRect.new()
	_back.color = Color(0.05, 0.035, 0.04)
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_STOP   # (nothing behind it can be clicked while it's up)
	add_child(_back)
	_pic = TextureRect.new()
	var path := "res://assets/splash/splash_bg.png"
	if ResourceLoader.exists(path):
		_pic.texture = load(path)
	_pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.add_child(_pic)
	var shade := TextureRect.new()   # the bottom darkens, so the chase reads over the picture
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0.02, 0.0, 0.02, 0.82))
	g.add_point(0.45, Color(0.02, 0.0, 0.02, 0.5))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	shade.texture = gt
	shade.anchor_left = 0.0
	shade.anchor_right = 1.0
	shade.anchor_top = 0.58
	shade.anchor_bottom = 1.0
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.modulate.a = 0.0
	_back.add_child(shade)
	create_tween().tween_property(shade, "modulate:a", 1.0, 1.2)
	var motes := TitleArt.Motes.new()
	motes.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.add_child(motes)
	_logo = TitleArt.Logo.new()
	_back.add_child(_logo)
	_toon = Toon.new()
	_toon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.add_child(_toon)
	_back.resized.connect(_place)
	_place()


# The picture's rect on screen (kept to its shape, centred, as the boot splash draws it).
func _pic_rect() -> Rect2:
	var s := _back.size
	if _pic.texture == null or s.x <= 0.0 or s.y <= 0.0:
		return Rect2(Vector2.ZERO, s)
	var ts: Vector2 = _pic.texture.get_size()
	var k := minf(s.x / ts.x, s.y / ts.y)
	var sz := ts * k
	return Rect2((s - sz) * 0.5, sz)


func _place() -> void:
	var r := _pic_rect()
	var lr := TitleArt.SPLASH_LOGO
	_logo.position = r.position + Vector2(lr.position.x * r.size.x, lr.position.y * r.size.y)
	_logo.size = Vector2(lr.size.x * r.size.x, lr.size.y * r.size.y)


# Startup progress (0..1) and which step is running (a CAPTIONS key).
func step(fraction: float, what: String) -> void:
	_bar_target = maxf(_bar_target, clampf(fraction, 0.0, 1.0))
	_caption = CAPTIONS.get(what, _caption)


func finish() -> void:
	if _closing:
		return
	_closing = true
	_bar_target = 1.0
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(_back, "modulate:a", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		gone.emit()
		queue_free())


func _process(delta: float) -> void:
	# (a step that froze the game for a while shows up as one long delta: the chase doesn't leap across the screen)
	_t += minf(delta, 0.1)
	_bar = move_toward(_bar, _bar_target, delta * 0.8)
	_pic.scale = Vector2.ONE * (1.0 + _t * 0.004)
	_pic.pivot_offset = _pic.size * 0.5
	_toon.t = fmod(_t, LOOP)
	_toon.clock = _t
	_toon.bar = _bar
	_toon.caption = _caption
	_toon.queue_redraw()


# The chase along the bottom, the progress bar and its caption.
class Toon extends Control:
	var t := 0.0
	var clock := 0.0
	var bar := 0.0
	var caption := ""
	var _angel: Texture2D
	var _demon: Texture2D
	var _pumpkin: Texture2D
	var _font: Font

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for k in [["_angel", "run_angel"], ["_demon", "run_demon"], ["_pumpkin", "pumpkin"]]:
			var p: String = "res://assets/splash/%s.png" % k[1]
			if ResourceLoader.exists(p):
				set(k[0], load(p))
		_font = load("res://scripts/title_art.gd").ui_font()

	# x across the screen (fraction) for a runner between two times
	static func _run(t: float, t0: float, t1: float, x0: float, x1: float) -> float:
		return lerpf(x0, x1, clampf((t - t0) / (t1 - t0), 0.0, 1.0))

	func _draw() -> void:
		var W := size.x
		var H := size.y
		var ground := H * 0.885
		var sh := H * 0.34        # sprite frame height on screen
		var run_frame := int(clock * 13.0) % 8
		# --- the demon: runs in, hops into the pumpkin, later pops out and runs back
		var dx := -1.0
		var dy := 0.0
		var d_face := 1.0
		var d_show := false
		if t < 3.2:
			dx = _run(t, 0.0, 3.2, -0.08, 0.55)
			d_show = true
		elif t < 3.6:
			var k := (t - 3.2) / 0.4
			dx = lerpf(0.55, 0.62, k)
			dy = -sin(k * PI) * H * 0.09
			d_show = true
		elif t >= 9.5 and t < 11.6:
			dx = _run(t, 9.5, 11.6, 0.62, -0.1)
			d_face = -1.0
			d_show = true
		var pumpkin_on := t >= 3.6 and t < 9.5
		# --- the angel: chases, overshoots, looks round, gives up, then comes back the other way
		var ax := -1.0
		var a_face := 1.0
		var a_running := true
		var bubble := ""
		if t < 4.9:
			ax = _run(t, 0.4, 4.9, -0.12, 0.8)
		elif t < 7.0:
			ax = 0.8
			a_running = false
			a_face = -1.0 if t > 5.6 and t < 6.3 else 1.0
			bubble = "?"
		elif t < 8.0:
			ax = _run(t, 7.0, 8.0, 0.8, 1.12)
		elif t >= 10.2 and t < 12.6:
			ax = _run(t, 10.2, 12.6, 1.12, -0.12)
			a_face = -1.0
			bubble = "!" if t < 11.4 else ""
		if pumpkin_on:
			_draw_pumpkin(Vector2(0.62 * W, ground), sh, t)
		if t >= 3.6 and t < 4.2:
			_poof(Vector2(0.62 * W, ground - sh * 0.25), (t - 3.6) / 0.6, sh)
		if t >= 9.5 and t < 10.1:
			_poof(Vector2(0.62 * W, ground - sh * 0.25), (t - 9.5) / 0.6, sh)
		if d_show:
			_sprite(_demon, Vector2(dx * W, ground + dy), sh, d_face, run_frame if dy == 0.0 else 3, dy == 0.0)
		if ax > -0.5:
			_sprite(_angel, Vector2(ax * W, ground), sh, a_face, run_frame if a_running else 8, true)
			if bubble != "":
				_bubble(Vector2(ax * W + sh * 0.12, ground - sh * 0.95), bubble, sh)
		if t >= 7.6 and t < 9.5 and pumpkin_on:
			_bubble(Vector2(0.62 * W + sh * 0.2, ground - sh * 0.62), "hehe", sh * 0.8)
		_progress(W, H)

	func _sprite(tex: Texture2D, foot: Vector2, sh: float, face: float, frame: int, shadow: bool) -> void:
		if tex == null:
			return
		var fw := float(tex.get_width()) / 9.0
		var fh := float(tex.get_height())
		var sw := sh * fw / fh
		if shadow:
			draw_set_transform(foot + Vector2(0, -sh * 0.03), 0.0, Vector2(1.0, 0.22))
			draw_circle(Vector2.ZERO, sw * 0.28, Color(0, 0, 0, 0.35))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# (the frames stand their feet about 8% above the frame's bottom)
		var rect := Rect2(-sw * 0.5, -sh * 0.93, sw, sh)
		draw_set_transform(foot, 0.0, Vector2(face, 1.0))
		draw_texture_rect_region(tex, rect, Rect2(fw * frame, 0, fw, fh))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_pumpkin(foot: Vector2, sh: float, tt: float) -> void:
		if _pumpkin == null:
			return
		var s := sh * 0.5
		var squash := Vector2.ONE
		var lift := 0.0
		var since := tt - 3.6
		if since < 0.4:   # lands with a squash
			var k := since / 0.4
			squash = Vector2(1.0 + 0.3 * (1.0 - k) * cos(k * 9.0), 1.0 - 0.3 * (1.0 - k) * cos(k * 9.0))
		var wig := 0.0
		if tt >= 7.0 and tt < 9.5:   # the giggle: hops and wiggles
			var h := fmod(tt - 7.0, 0.62)
			lift = sin(h / 0.62 * PI) * sh * 0.08 if tt < 8.9 else 0.0
			wig = sin(tt * 30.0) * 0.12
		draw_set_transform(foot + Vector2(0, -sh * 0.02), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, s * 0.42, Color(0, 0, 0, 0.35))
		draw_set_transform(foot + Vector2(0, -lift), wig, squash)
		draw_texture_rect(_pumpkin, Rect2(-s * 0.5, -s * 0.86, s, s), false)
		# little horns poke out while it giggles (a demon in there, for sure)
		if tt >= 7.6 and tt < 9.5:
			for side in [-1.0, 1.0]:
				var b := Vector2(side * s * 0.16, -s * 0.56)
				draw_colored_polygon(PackedVector2Array([b + Vector2(-side * s * 0.05, 0), b + Vector2(side * s * 0.05, 0),
						b + Vector2(side * s * 0.1, -s * 0.2)]), Color(0.55, 0.06, 0.05))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _poof(c: Vector2, k: float, sh: float) -> void:
		var a := 1.0 - k
		for i in 9:
			var ang := TAU * i / 9.0 + 0.3
			var r := sh * (0.06 + 0.22 * pow(k, 0.5))
			var p := c + Vector2(cos(ang), sin(ang) * 0.7) * r
			draw_circle(p, sh * (0.07 + 0.05 * sin(i * 2.1)) * (0.6 + k), Color(0.62, 0.42, 0.62, 0.55 * a))
		draw_circle(c, sh * 0.12 * (1.0 + k), Color(1.0, 0.5, 0.2, 0.45 * a))

	func _bubble(at: Vector2, text: String, sh: float) -> void:
		var px := int(sh * 0.13)
		var ts := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
		var pop := 1.0
		var r := Rect2(at - Vector2(ts.x * 0.5 + px * 0.45, ts.y * 0.6 + px * 0.2), Vector2(ts.x + px * 0.9, ts.y * 1.2))
		var box := StyleBoxFlat.new()
		box.bg_color = Color(1.0, 0.97, 0.9, 0.95 * pop)
		box.set_corner_radius_all(int(px * 0.6))
		box.border_color = Color(0.1, 0.04, 0.05)
		box.set_border_width_all(2)
		draw_style_box(box, r)
		draw_colored_polygon(PackedVector2Array([r.position + Vector2(r.size.x * 0.3, r.size.y - 1), r.position + Vector2(r.size.x * 0.5, r.size.y - 1),
				r.position + Vector2(r.size.x * 0.25, r.size.y + px * 0.5)]), Color(1.0, 0.97, 0.9, 0.95))
		draw_string(_font, Vector2(r.position.x + px * 0.45, r.position.y + ts.y * 0.92), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0.15, 0.05, 0.05))

	func _progress(W: float, H: float) -> void:
		var bw := minf(W * 0.36, 620.0)
		var y := H * 0.958
		var x := (W - bw) * 0.5
		var hgt := maxf(4.0, H * 0.006)
		var px := int(maxf(13.0, H * 0.019))
		var dots := ".".repeat(1 + int(clock * 2.5) % 3)
		var text := caption + dots
		var tw := _font.get_string_size(caption + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string_outline(_font, Vector2((W - tw) * 0.5, y - hgt * 2.6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, Color(0.05, 0.02, 0.03, 0.8))
		draw_string(_font, Vector2((W - tw) * 0.5, y - hgt * 2.6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1.0, 0.92, 0.78))
		var track := StyleBoxFlat.new()
		track.bg_color = Color(0.0, 0.0, 0.0, 0.55)
		track.border_color = Color(1.0, 0.8, 0.45, 0.45)
		track.set_border_width_all(1)
		track.set_corner_radius_all(int(hgt))
		draw_style_box(track, Rect2(x - 2, y - 2, bw + 4, hgt + 4))
		var fill := StyleBoxFlat.new()
		fill.set_corner_radius_all(int(hgt * 0.5))
		fill.bg_color = Color(1.0, 0.7, 0.3)
		var fw := maxf(hgt, bw * bar)
		draw_style_box(fill, Rect2(x, y, fw, hgt))
		# a shine running along the filled part, and a little halo riding its end
		var sx := x + fmod(clock * 0.45, 1.0) * fw
		draw_rect(Rect2(sx, y, minf(20.0, x + fw - sx), hgt), Color(1, 1, 0.9, 0.5))
		var end := Vector2(x + fw, y + hgt * 0.5)
		draw_set_transform(end + Vector2(0, -hgt * 2.2 + sin(clock * 3.0) * 2.0), 0.0, Vector2(1.0, 0.35))
		draw_arc(Vector2.ZERO, hgt * 2.0, 0.0, TAU, 24, Color(1.0, 0.88, 0.5, 0.95), hgt * 0.9, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_circle(end, hgt * 1.6, Color(1.0, 0.8, 0.4, 0.3))
