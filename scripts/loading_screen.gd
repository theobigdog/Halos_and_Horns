# The loading screen: the boot splash's own picture (assets/splash/splash_bg.png) with the logo drawn live on the very
# spot the boot splash has it baked, so nothing jumps; the halo glows, embers and halos drift slowly, and the bar fills.
# boot.gd puts it up on the first frame and main.gd takes it over; main.gd's startup is split into steps
# (main._boot_step) so this gets frames between them. `finish()` fades it away into the title screen.
# Calm on purpose (Ted, Dec 23): frames still go missing now and then while things load, and only slow, soft motion hides
# that. Everything here runs on its own clock, on which one long frame counts as a short one: it pauses, it never leaps.
extends CanvasLayer

const TitleArt = preload("res://scripts/title_art.gd")
const FrameProbe = preload("res://scripts/frame_probe.gd")

signal gone

const LONGEST_STEP := 0.034   # (seconds) as much as one frame may move things on
const EASE := 3.0             # (seconds) how fast the bar creeps through a step that says nothing of how far it is

# What the bar says during each startup step (main._boot_step's keys).
const CAPTIONS := {
	"scripts": "Polishing halos",
	"map": "Laying out the map",
	"player": "Sharpening horns",
	"menus": "Hanging the menus",
	"settings": "Remembering your look",
	"title": "Raising the chapel, stoking the Den",
}

var _back: ColorRect
var _pic: TextureRect
var _logo: TitleArt.Logo
var _bar: Bar
var _from := 0.0      # how much is done...
var _until := 0.0     # ...and how much will be once this step is
var _since := 0.0     # how long the step has been going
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
	var shade := TextureRect.new()   # the very bottom darkens, so the bar and its line read over the picture
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.0, 0.02, 0.0))
	g.set_color(1, Color(0.02, 0.0, 0.02, 0.8))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	shade.texture = gt
	shade.anchor_right = 1.0
	shade.anchor_top = 0.8
	shade.anchor_bottom = 1.0
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.modulate.a = 0.0
	_back.add_child(shade)
	create_tween().tween_property(shade, "modulate:a", 1.0, 1.2)
	var motes := TitleArt.Motes.new()
	motes.longest_step = LONGEST_STEP
	motes.speed = 0.55
	motes.density = 0.7
	motes.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.add_child(motes)
	_logo = TitleArt.Logo.new()
	_logo.longest_step = LONGEST_STEP
	_back.add_child(_logo)
	_bar = Bar.new()
	_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.add_child(_bar)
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


# How much is done (0..1) and what is going on now (a CAPTIONS key). `until`: how much will be done after it, for work
# that can't say how far it is: the bar creeps toward that meanwhile.
func step(done: float, what: String, until := 0.0) -> void:
	if done > _from or until > _until:
		_from = maxf(_from, clampf(done, 0.0, 1.0))
		_until = maxf(_from, minf(until, 1.0))
		_since = 0.0
	_bar.caption = CAPTIONS.get(what, _bar.caption)


func finish() -> void:
	if _closing:
		return
	_closing = true
	FrameProbe.report("loading screen")
	step(1.0, "")
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_interval(0.1)
	tw.tween_property(_back, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		gone.emit()
		queue_free())


func _process(delta: float) -> void:
	if not _closing:
		FrameProbe.frame()
	var d := minf(delta, LONGEST_STEP)
	_t += d
	_since += d
	var goal := lerpf(_from, _until, 1.0 - exp(-_since / EASE))
	_bar.filled = maxf(_bar.filled, lerpf(_bar.filled, goal, 1.0 - exp(-d * 6.0)))
	_bar.clock = _t
	_bar.queue_redraw()


# The progress bar and what is going on, along the bottom.
class Bar extends Control:
	var clock := 0.0
	var filled := 0.0
	var caption: String = CAPTIONS["scripts"]
	var _font: Font
	var _track := StyleBoxFlat.new()
	var _fill := StyleBoxFlat.new()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_font = TitleArt.ui_font()
		_track.bg_color = Color(0.0, 0.0, 0.0, 0.55)
		_track.border_color = Color(1.0, 0.8, 0.45, 0.45)
		_track.set_border_width_all(1)
		_fill.bg_color = Color(1.0, 0.7, 0.3)

	func _draw() -> void:
		var W := size.x
		var H := size.y
		var bw := minf(W * 0.36, 620.0)
		var y := H * 0.958
		var x := (W - bw) * 0.5
		var hgt := maxf(4.0, H * 0.006)
		var px := int(maxf(13.0, H * 0.019))
		var text := caption + "..."
		var tw := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var over := y - hgt * 4.6   # (clear of the halo riding the bar)
		draw_string_outline(_font, Vector2((W - tw) * 0.5, over), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, Color(0.05, 0.02, 0.03, 0.8))
		draw_string(_font, Vector2((W - tw) * 0.5, over), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1.0, 0.92, 0.78))
		_track.set_corner_radius_all(int(hgt))
		draw_style_box(_track, Rect2(x - 2, y - 2, bw + 4, hgt + 4))
		_fill.set_corner_radius_all(int(hgt * 0.5))
		var fw := maxf(hgt, bw * filled)
		draw_style_box(_fill, Rect2(x, y, fw, hgt))
		# a little halo rides the end of the filled part, in a soft glow that breathes
		var end := Vector2(x + fw, y + hgt * 0.5)
		draw_set_transform(end + Vector2(0, -hgt * 2.2 + sin(clock * 1.6) * 1.5), 0.0, Vector2(1.0, 0.35))
		draw_arc(Vector2.ZERO, hgt * 2.0, 0.0, TAU, 24, Color(1.0, 0.88, 0.5, 0.95), hgt * 0.9, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_circle(end, hgt * 1.6, Color(1.0, 0.8, 0.4, 0.24 + 0.08 * sin(clock * 1.6)))
