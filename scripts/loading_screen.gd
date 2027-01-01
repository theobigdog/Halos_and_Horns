# The loading screen, "Night to dawn" (Ted's pick, Dec 24): the boot splash's own picture, the title's set at night. The
# chapel's lamps come on one after another, then the Den's, as the game loads, and over the last of the loading the sun
# comes up, till the picture has the title screen's own light. Three still pictures of one set (tools/make_splash.gd) and
# one shader. Over them the logo, live, on the very spot and from the very moment the boot splash has it baked, halos
# and little pitchforks drifting slowly behind the two characters, and the bar.
# boot.gd puts it up on the first frame and main.gd takes it over; main.gd's startup is split into steps
# (main._boot_step) so this gets frames between them. `finish()` fades it away into the title screen.
# Practice and Host put one up too while the map is still being made (main._when_map_ready).
# Frames still go missing now and then while things load, and only slow, soft motion hides that. So everything here, the
# fade at the end too, runs on its own clock, on which one long frame counts as a short one: it pauses, it never leaps.
# Nothing in it knows anything about the players.
extends CanvasLayer

const TitleArt = preload("res://scripts/title_art.gd")
const FrameProbe = preload("res://scripts/frame_probe.gd")
const FlashWarning = preload("res://scripts/flash_warning.gd")

signal gone

const LONGEST_STEP := 0.034   # (seconds) as much as one frame may move things on
const EASE := 3.0             # (seconds) how fast the bar creeps through a step that says nothing of how far it is

# The lamps, in the order they come on: [where (shares of the 16:9 the pictures are framed at), how far its light
# reaches, how much must be loaded before it may]
const LAMPS := [
	[Vector2(0.183, 0.65), Vector2(0.17, 0.26), 0.0],      # the chapel's door
	[Vector2(0.188, 0.415), Vector2(0.075, 0.12), 0.1],    # its rose window
	[Vector2(0.195, 0.155), Vector2(0.09, 0.17), 0.2],     # the bell
	[Vector2(0.33, 0.73), Vector2(0.155, 0.27), 0.3],      # the angel
	[Vector2(0.825, 0.66), Vector2(0.13, 0.24), 0.4],      # the Den's mouth
	[Vector2(0.742, 0.66), Vector2(0.075, 0.17), 0.45],    # its braziers
	[Vector2(0.905, 0.66), Vector2(0.085, 0.17), 0.5],
	[Vector2(0.80, 0.365), Vector2(0.14, 0.22), 0.55],     # the skull
	[Vector2(0.685, 0.80), Vector2(0.10, 0.23), 0.6],      # the demon
]
const FIRST_LAMP := 0.35      # (seconds) after the screen is up
const NEXT_LAMP := 0.5        # from one to the next
const LAMP_RISE := 1.5        # how long each takes to come up
# The sunrise: it goes with the last of the loading, from DAWN[0] done to DAWN[1] done.
const DAWN := [0.7, 0.9]
const DAWN_TIME := 1.4        # (seconds) no faster than this from night to day...
const DAWN_STEP := 0.07       # ...one frame counting for this much of it at most...
const DAWN_END := 0.5         # ...except what is left of it once the game is ready, which waits for nothing
const NIGHT := 1.5            # a load that is over sooner than this has no sunrise: it fades away as it is
# The start of the game takes about as long as the last one, and nothing in it says how far it is. So there the sun comes up in time: it has risen when the
# menu is there. With the last of the loading it was too late, and the menu waited half a second for it at every start (Dec 31).
const EVENING := 0.35         # (seconds) the night before that, at least
const DAWN_QUICK := 0.7       # such a sunrise takes as long as there is time for, from this much to DAWN_TIME
const DAWN_EARLY := 0.15      # so much before the end it is over
const MELT := 0.5             # ...but most starts are shorter than that by now (Jan 1: a second). Then the screen begins to fade with the sun so far up, and the rest of the sunrise goes on meanwhile
static var took_file := "user://start_took.txt"
const FADE := 0.5             # (seconds) how long it takes to fade away
# It starts to fade once the game runs smoothly: a stall halfway would leave the menu showing through it like a ghost.
const CALM := 0.05            # (seconds) three frames in a row no longer than this...
const CALM_WAIT := 0.4        # ...or this much waiting

# The first frame needs the night only. These two are read by a thread meanwhile (0.04 s each), and no lamp is lit before.
const LATER := {"lamps": "res://assets/splash/splash_lamps.png", "day": "res://assets/splash/splash_bg.png"}

const PICTURE := """
shader_type canvas_item;
uniform sampler2D lamps : filter_linear_mipmap, repeat_disable;
uniform sampler2D day : filter_linear_mipmap, repeat_disable;
uniform vec4 lamp[9];      // where, how far
uniform float on[9];
uniform float dawn;
uniform float aspect;      // the picture's over 16:9: the lamps and the sunrise are placed in the middle 16:9
varying float fade;
void vertex() { fade = COLOR.a; }
void fragment() {
	vec2 at = vec2((UV.x - 0.5) * aspect + 0.5, UV.y);
	float lit = 0.0;
	float all_on = 0.0;
	for (int i = 0; i < 9; i++) {
		lit = max(lit, on[i] * (1.0 - smoothstep(0.25, 1.35, length((at - lamp[i].xy) / lamp[i].zw))));
		all_on += on[i] / 9.0;
	}
	lit = max(lit, all_on * all_on);      // (with every lamp lit, all of their light)
	vec3 c = mix(texture(TEXTURE, UV).rgb, texture(lamps, UV).rgb, lit);
	// the sun comes up from the chapel's side
	float up = clamp(dawn * 1.7 - clamp(at.x, 0.0, 1.0) * 0.7, 0.0, 1.0);
	COLOR = vec4(mix(c, texture(day, UV).rgb, up), fade);
}
"""
# What drifts, except where the two characters stand (the night picture's alpha is their shape).
const BEHIND := """
shader_type canvas_item;
uniform sampler2D night : filter_linear_mipmap, repeat_disable;
uniform vec4 pic;          // where the picture is, in shares of the screen
void fragment() {
	COLOR.a *= 1.0 - texture(night, (SCREEN_UV - pic.xy) / pic.zw).a;
}
"""

# What the bar says during each startup step (main._boot_step's keys).
const CAPTIONS := {
	"scripts": "Polishing halos",
	"map": "Laying out the map",
	"first": "First visit: getting your graphics card ready, just this once",
	"player": "Sharpening horns",
	"menus": "Hanging the menus",
	"settings": "Remembering your look",
	"title": "Raising the chapel, stoking the Den",
}

var _back: ColorRect
var _pic: TextureRect
var _shade: TextureRect
var _motes: TitleArt.Motes
var _logo: TitleArt.Logo
var warns := false    # the game is starting: with the warning about flashing light (boot.gd; before it is put up)
var _bar: Bar
var _warning: FlashWarning
var _from := 0.0      # how much is done...
var _until := 0.0     # ...and how much will be once this step is
var _since := 0.0     # how long the step has been going
var _t := 0.0
var due := 0.0         # when the game will be ready, as far as anybody knows: on this screen's own clock (_t). 0: nobody does
var _to_come := []    # which of LATER aren't there yet
var _lit: Array[float] = []   # how long each lamp has been on (seconds), -1 before that
var _next_lamp := FIRST_LAMP
var _dawn := 0.0      # 0 night .. 1 day
var _left := 0.0      # how much of the sunrise there was left when the game was ready
var _closing := false
var _fade := 0.0
var _calm := 0        # how many frames in a row were short
var _waited := 0.0


# (boot.gd asks for the game's scripts right after this: on a PC with few processors the engine reads one thing at a time, and these two are quick)
func _init() -> void:
	for k in LATER:
		ResourceLoader.load_threaded_request(LATER[k])
		_to_come.append(k)


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	_back = ColorRect.new()
	_back.color = Color(0.05, 0.035, 0.04)
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_STOP   # (nothing behind it can be clicked while it's up)
	add_child(_back)
	_pic = TextureRect.new()
	_pic.texture = load("res://assets/splash/splash_night.png")
	_pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_SCALE
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic.material = _made(PICTURE, {"aspect": TitleArt.SPLASH_ASPECT / (16.0 / 9.0), "lamp": LAMPS.map(func(l): return Vector4(l[0].x, l[0].y, l[1].x, l[1].y))})
	_back.add_child(_pic)
	_shade = TextureRect.new()   # the very bottom darkens, so the bar and its line read over the picture
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.0, 0.02, 0.0))
	g.set_color(1, Color(0.02, 0.0, 0.02, 0.8))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	_shade.texture = gt
	_shade.anchor_right = 1.0
	_shade.anchor_top = 0.8
	_shade.anchor_bottom = 1.0
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.add_child(_shade)
	_motes = TitleArt.Motes.new()
	_motes.longest_step = LONGEST_STEP
	_motes.speed = 0.55
	_motes.density = 0.7
	_motes.material = _made(BEHIND, {"night": _pic.texture})
	_motes.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.add_child(_motes)
	_logo = TitleArt.Logo.new()
	_logo.longest_step = LONGEST_STEP
	_logo._t = TitleArt.SPLASH_LOGO_T
	_back.add_child(_logo)
	_bar = Bar.new()
	_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.add_child(_bar)
	if warns:
		_shade.anchor_top = 0.66
		_warning = FlashWarning.new()
		_back.add_child(_warning)
	_lit.resize(LAMPS.size())
	_lit.fill(-1.0)
	_back.resized.connect(_place)
	_place()
	_show()


static func _made(code: String, with: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/shader_ahead.gd").of(code)
	for k in with:
		m.set_shader_parameter(k, with[k])
	return m


# The picture and the logo, where the boot splash has them.
func _place() -> void:
	var s := _back.size
	if s.x <= 0.0 or s.y <= 0.0:
		return
	var r := TitleArt.splash_rect(s)
	_pic.position = r.position
	_pic.size = r.size
	(_motes.material as ShaderMaterial).set_shader_parameter("pic", Vector4(r.position.x / s.x, r.position.y / s.y, r.size.x / s.x, r.size.y / s.y))
	var lr := TitleArt.splash_logo(r)
	_logo.position = lr.position
	_logo.size = lr.size


# How much is done (0..1) and what is going on now (a CAPTIONS key). `until`: how much will be done after it, for work
# that can't say how far it is: the bar creeps toward that meanwhile.
func step(done: float, what: String, until := 0.0) -> void:
	if done > _from or until > _until:
		_from = maxf(_from, clampf(done, 0.0, 1.0))
		_until = maxf(_from, minf(until, 1.0))
		_since = 0.0
	_bar.caption = CAPTIONS.get(what, _bar.caption)


# The game is ready. A sunrise under way still ends, quickly, and then the screen fades.
func finish() -> void:
	if _closing:
		return
	_closing = true
	FrameProbe.report("loading screen")
	step(1.0, "")
	_left = 1.0 - _dawn if (_t >= NIGHT or _dawn > 0.0) and _to_come.is_empty() else 0.0
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE


# How long the last two starts took, on this screen's own clock. The quicker one counts: the first after an update is slow. 0: nobody knows.
static func last_took() -> float:
	var were := _starts()
	return clampf(Array(were).min(), 0.0, 60.0) if not were.is_empty() else 0.0


func note_took() -> void:
	var were := _starts()
	var f := FileAccess.open(took_file, FileAccess.WRITE)
	if f != null:
		f.store_string("%s%.2f" % ["%.2f " % were[-1] if not were.is_empty() else "", _t])


static func _starts() -> PackedFloat64Array:
	return FileAccess.get_file_as_string(took_file).split_floats(" ", false) if FileAccess.file_exists(took_file) else PackedFloat64Array()


func _fetch() -> void:
	for k in _to_come.duplicate():
		if ResourceLoader.load_threaded_get_status(LATER[k]) == ResourceLoader.THREAD_LOAD_LOADED:
			(_pic.material as ShaderMaterial).set_shader_parameter(k, ResourceLoader.load_threaded_get(LATER[k]))
			_to_come.erase(k)


func _process(delta: float) -> void:
	if not _closing:
		FrameProbe.frame()
	if not _to_come.is_empty():
		_fetch()
	var d := minf(delta, LONGEST_STEP)
	_t += d
	_since += d
	var goal := lerpf(_from, _until, 1.0 - exp(-_since / EASE))
	if due > 0.0 and not _closing:
		goal = maxf(goal, minf(_t / due, 1.0) * 0.97)   # (as the game starts, by the clock: it stood at half until the scripts were read)
	_bar.filled = maxf(_bar.filled, lerpf(_bar.filled, goal, 1.0 - exp(-d * 6.0)))
	_bar.clock = _t
	_bar.queue_redraw()
	_lamps(d)
	_sunrise(minf(delta, DAWN_STEP), goal)
	_calm = _calm + 1 if delta <= CALM else 0
	if _closing and (_left <= 0.0 or _dawn >= (MELT if due > 0.0 else 1.0)):
		_waited += delta
		if _fade > 0.0 or _calm >= 3 or _waited >= CALM_WAIT:
			_fade += minf(delta, DAWN_STEP) / FADE
		if _fade >= 1.0:
			set_process(false)
			gone.emit()
			queue_free()
	_show()


func _lamps(d: float) -> void:
	_next_lamp -= d
	for i in _lit.size():
		if _lit[i] >= 0.0:
			_lit[i] += d
		elif _next_lamp <= 0.0 and _bar.filled >= LAMPS[i][2] and _to_come.is_empty():
			_lit[i] = 0.0
			_next_lamp = NEXT_LAMP


# It follows the loading (`goal` is how far that is) or the clock (`due`), softly, and never goes back.
func _sunrise(d: float, goal: float) -> void:
	if _closing:
		if _left > 0.0:
			_dawn = minf(_dawn + d * maxf(1.0 / DAWN_TIME, _left / DAWN_END), 1.0)
	elif not _to_come.is_empty():
		pass
	elif due > 0.0:
		var long := clampf(due - DAWN_EARLY - EVENING, DAWN_QUICK, DAWN_TIME)
		var from := maxf(due - DAWN_EARLY - long, EVENING)
		if _t >= from:
			_rise(clampf((_t - from) / long, 0.0, 1.0), d, long)
	elif _t >= NIGHT:
		_rise(clampf(inverse_lerp(DAWN[0], DAWN[1], goal), 0.0, 1.0), d, DAWN_TIME)


func _rise(to: float, d: float, long: float) -> void:
	var most := d / long
	_dawn = maxf(_dawn, minf(to, _dawn + clampf((to - _dawn) * (1.0 - exp(-d * 4.0)), most * 0.25, most)))


func _show() -> void:
	var on := []
	for i in _lit.size():
		# (up softly, then a slow breath of a few hundredths: nothing flickers)
		on.append(smoothstep(0.0, LAMP_RISE, _lit[i]) * (0.96 + 0.04 * sin(_t * 1.1 + i * 2.1)) if _lit[i] >= 0.0 else 0.0)
	var m := _pic.material as ShaderMaterial
	m.set_shader_parameter("on", on)
	m.set_shader_parameter("dawn", _dawn)
	# (the boot splash has the picture and the logo only: the rest comes up over them)
	var come := smoothstep(0.0, 0.8, _t)
	_shade.modulate.a = come
	_motes.modulate.a = come
	_bar.modulate.a = come
	if _warning != null:
		_warning.modulate.a = come
	_back.modulate.a = 1.0 - smoothstep(0.0, 1.0, _fade)
	if _fade > 0.0 and _pic.size.x >= _back.size.x:
		_back.self_modulate.a = 0.0   # (all of it is behind the picture: it would only darken the fade)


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
