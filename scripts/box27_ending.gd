# How Box 27 ends (box27_screen.gd makes it when the form gets its stamp): the hall in the snow, with the bell rung twelve times
# ("solved") or the days that follow ("unsolved"), and then the shelf where all 27 boxes stand.
# Same desk units as the screen: 1080 high, `k` dots each. `Esc` or "skip" goes on to the shelf.
extends Control

const Words = preload("res://scripts/box27_words.gd")
const Page = preload("res://scripts/box27_page.gd")
const Sheet = preload("res://scripts/box27_sheet.gd")
const Sfx = preload("res://scripts/sfx.gd")

signal again                     # the ink comes out: to the desk, with the form unstamped
signal pack                      # everything back into the box
signal leave
signal reward

const PICS := {"solved": ["hnight"], "unsolved": ["hsnowing", "hnoon", "hnight", "hnight", "hsnowing", "hnight", "hdawn"]}

var kind := "solved"
var clerk := ""
var k := 1.0
var hurry := 1.0
var rung := 0                    # (for the test: how often the bell was rung)
var on_shelf := false
var hots := []

var _waits := false              # there is a reward to pick
var _skipping := false
var _pics: Control
var _snow: Control
var _words: Control
var _shelf: Control
var _mine: Node2D
var _say := {"text": "", "seen": 0.0}
var _num := {"text": "", "seen": 0.0}
var _days := 0                   # how many boxes on the shelf show how long they took
var _lines := []                 # how far each of the last lines has come up
var _buttons := 0.0
var _hot := ""
var _flakes := []
var _bell: AudioStreamPlayer
var _began := 0


static func make(how: String, who: String, dots: float, waits: bool) -> Control:
	var e := new()
	e.kind = how
	e.clerk = who
	e.k = dots
	e._waits = waits
	return e


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_began = Time.get_ticks_msec()
	_pics = _layer(Callable())
	_pics.clip_contents = true
	_snow = _layer(_draw_snow)
	_words = _layer(_draw_words)
	_shelf = _layer(_draw_shelf)
	_shelf.modulate.a = 0.0
	_mine = Node2D.new()
	_mine.visible = false
	_mine.draw.connect(func(): _draw_one(_mine, 27, Vector2.ZERO, _row_k()))
	_shelf.add_child(_mine)
	_bell = AudioStreamPlayer.new()
	_bell.volume_linear = 0.7
	add_child(_bell)
	Sfx.put(_bell, Sfx.file("chapel_bell"))
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for i in 260:
		_flakes.append([r.randf(), r.randf(), 0.3 + r.randf() * r.randf() * 1.5, r.randf() * TAU])
	resized.connect(_fit)
	_fit()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 1.4 / hurry)
	_play()


func _layer(draw_it: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if draw_it.is_valid():
		c.draw.connect(draw_it)
	add_child(c)
	return c


func _fit() -> void:
	k = minf(size.x / 1620.0, size.y / 1080.0)
	_set_buttons()
	for c in [self, _words, _shelf]:
		c.queue_redraw()
	if _mine.visible:
		_mine.position = _place(27) * k
	_mine.queue_redraw()


func fade_out() -> void:
	_skipping = true
	hots = []
	set_process_input(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.9 / hurry)
	t.tween_callback(queue_free)


func escape() -> void:
	if on_shelf:
		leave.emit()
	else:
		_skipping = true


# ---------------------------------------------------------------- the film

# (one that ends early when somebody has had enough; and goes no further once this is gone)
func _hold(secs: float) -> void:
	var left := secs / hurry
	while left > 0.0 and not _skipping:
		await _tick(minf(left, 0.06))
		left -= 0.06


func _tick(secs: float) -> void:
	var t := create_tween()
	t.tween_interval(maxf(secs, 0.001))
	await t.finished


func _pic(name_of: String) -> void:
	var p := Pic.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.tex = Page.picture(name_of)
	_pics.add_child(p)
	if _pics.get_child_count() > 1:
		p.modulate.a = 0.0
		var t := p.create_tween()
		t.tween_property(p, "modulate:a", 1.0, 1.6 / hurry)
		t.tween_callback(func():
			for o in _pics.get_children().slice(0, p.get_index()):
				o.queue_free())


# A picture of the hall that hardly moves.
class Pic extends Control:
	var tex: Texture2D
	var _t := 0.0

	func _process(delta: float) -> void:
		_t = minf(_t + delta / 90.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		var by := maxf(size.x / tex.get_width(), size.y / tex.get_height()) * lerpf(1.02, 1.09, _t)
		var part := size / by
		var free := tex.get_size() - part
		var low := 0.56 if size.x > size.y * 2.0 else 0.22
		draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), Rect2(Vector2(free.x * lerpf(0.4, 0.6, _t), free.y * low), part))


func _fade(what: Dictionary, to: float, secs := 0.9) -> void:
	create_tween().tween_method(func(v):
		what["seen"] = v
		_words.queue_redraw(), what["seen"], to, secs / hurry)


func _tell(what: Dictionary, text: String) -> void:
	what["text"] = text
	_fade(what, 1.0)


func _play() -> void:
	var pics: Array = PICS[kind]
	_pic(pics[0])
	if kind == "solved":
		await _hold(2.6)
		for i in range(1, 13):
			if _skipping:
				break
			_bell.play()
			rung += 1
			_num["text"] = Words.COUNT[i - 1]
			_num["seen"] = maxf(_num["seen"], 0.4)
			_fade(_num, 1.0, 0.3)
			if Words.TOLL.has(i):
				if i > 1:
					_fade(_say, 0.0, 0.4)
					await _hold(0.45)
				_tell(_say, Words.TOLL[i])
			if i == 10:
				_pic("hdawn")
			await _hold(5.2 if i == 12 else 2.35 if Words.TOLL.has(i) else 2.8)
	else:
		await _hold(2.2)
		for i in Words.DAYS.size():
			if _skipping:
				break
			if i > 0:
				_pic(pics[i])
				await _hold(0.9)
			_tell(_num, Words.DAYS[i][0])
			_tell(_say, Words.DAYS[i][1])
			await _hold(4.3)
			_fade(_say, 0.0)
			_fade(_num, 0.0)
			await _hold(0.8)
	_fade(_say, 0.0)
	_fade(_num, 0.0)
	await _hold(1.2)
	await _to_shelf()


func _to_shelf() -> void:
	on_shelf = true
	_skipping = false
	_lines = Words.LAST[kind].map(func(_l): return 0.0)
	_set_buttons()
	create_tween().tween_property(_shelf, "modulate:a", 1.0, 1.5 / hurry)
	await _tick(1.5 / hurry)
	_pics.visible = false
	# the 27th comes onto the shelf
	_mine.position = (_place(27) - Vector2(0, 560) * _row_k()) * k
	_mine.rotation_degrees = 5.0
	_mine.visible = true
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_mine, "position", _place(27) * k, 1.1 / hurry)
	t.tween_property(_mine, "rotation_degrees", 0.0, 1.1 / hurry)
	await _tick(1.9 / hurry)
	_line_up(0)
	await _tick(2.6 / hurry)
	for i in 27:
		_days = i + 1
		_shelf.queue_redraw()
		_mine.queue_redraw()
		await _tick(0.075 / hurry)
	await _tick(0.4 / hurry)
	for i in range(1, _lines.size()):
		_line_up(i)
		await _tick(2.9 / hurry)
	_set_buttons(true)
	create_tween().tween_method(func(v):
		_buttons = v
		_shelf.queue_redraw(), 0.0, 1.0, 1.0 / hurry)


func _line_up(i: int) -> void:
	create_tween().tween_method(func(v):
		_lines[i] = v
		_shelf.queue_redraw(), 0.0, 1.0, 1.4 / hurry)


# ---------------------------------------------------------------- drawing

func _process(_delta: float) -> void:
	if not on_shelf or _pics.visible:
		_snow.queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0d0b0a"))


func _draw_snow() -> void:
	var t := (Time.get_ticks_msec() - _began) / 1000.0
	for f in _flakes:
		var y := fposmod(f[1] + t * (0.045 + 0.05 * f[2]), 1.04) - 0.02
		var x := fposmod(f[0] + 0.0084 * sin(t / 1.4 + f[3]) - t * 0.007 * f[2], 1.1) - 0.05
		_snow.draw_circle(Vector2(x, y) * size, 1.15 * f[2] * size.y / 540.0, Color(1, 1, 1, 0.35 + 0.35 * minf(1.0, f[2])), true, -1.0, true)


func _draw_words() -> void:
	# darker above and below, so that the words can be read
	var a := [[0.0, 0.62], [0.24, 0.08], [0.45, 0.05], [1.0, 0.84]]
	for i in 3:
		var y0: float = a[i][0] * size.y
		var y1: float = a[i + 1][0] * size.y
		var c0 := Color(0.04, 0.03, 0.045, a[i][1])
		var c1 := Color(0.04, 0.03, 0.04, a[i + 1][1])
		_words.draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(size.x, y0), Vector2(size.x, y1), Vector2(0, y1)]), PackedColorArray([c0, c0, c1, c1]))
	var w := size.x / k
	var h := size.y / k
	if _num["seen"] > 0.0:
		_shadowed(_num["text"], {"hand": "rock", "bold": 1, "px": 30, "lh": 38, "ls": 4, "al": "c", "ink": "#ffe3a6"}, Vector2(0, 54), w, _num["seen"])
	if _say["seen"] > 0.0:
		var st := {"px": 36, "lh": 50, "al": "c", "ink": "#fff3dc"}
		var f := Page.flow([_say["text"]], Page.style(st), w * 0.84, k)
		_shadowed(_say["text"], st, Vector2(w * 0.08, h - 104.0 - f["h"]), w * 0.84, _say["seen"])
	if not on_shelf:
		for b in hots:
			Page.write(_words, Page.flow([b["text"]], Page.style({"px": 16, "lh": 24, "al": "r", "ink": "#ffffff" if _hot == b["id"] else "#cdbfa6"}), b["r"].size.x, k), b["r"].position, k, null, 0.85)


func _shadowed(text: String, st: Dictionary, at: Vector2, wide: float, seen: float) -> void:
	var f := Page.flow([text], Page.style(st), wide, k)
	for d in [Vector2(0, 2), Vector2(1.5, 3), Vector2(-1.5, 3), Vector2(0, 4.5)]:
		Page.write(_words, f, at + d, k, "#000000", 0.3 * seen)
	Page.write(_words, f, at, k, null, seen)


# ---------------------------------------------------------------- the shelf

func _row_k() -> float:
	return minf(1.0, (size.x / k - 60.0) / 1480.0)


const ONE := Vector2((1480.0 - 36.0 - 8.0 * 12.0) / 9.0, 186.0)


# The top left corner of box n.
func _place(n: int) -> Vector2:
	var q := _row_k()
	var row := (n - 1) / 9
	return Vector2(size.x / k * 0.5 - 740.0 * q + (18.0 + ((n - 1) % 9) * (ONE.x + 12.0)) * q, 44.0 + (row * 270.0 + 50.0) * q)


func _draw_shelf() -> void:
	var w := size.x
	_shelf.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), size, Vector2(0, size.y)]), PackedColorArray([Color("#e9e0cf"), Color("#e9e0cf"), Color("#cdbd9f"), Color("#cdbd9f")]))
	# the light of the four windows on the wall
	for r in [[0.14, -0.03, 0.46], [0.14, 0.46, 0.47]]:
		for i in 3:
			var x: float = (r[0] + 0.185 * i + (-0.115 if r[1] > 0.0 else 0.0)) * w
			var y0: float = r[1] * size.y
			var y1: float = (r[1] + r[2]) * size.y
			var lean := (y1 - y0) * 0.36
			for soft in [[0.0, 0.16], [7.0, 0.16], [14.0, 0.2]]:
				var g: float = soft[0] * k
				var c := Color(1.0, 0.98, 0.91, soft[1])
				_shelf.draw_colored_polygon(PackedVector2Array([Vector2(x + lean * 0.5 + g, y0 + g), Vector2(x + lean * 0.5 + 0.155 * w - g, y0 + g), Vector2(x - lean * 0.5 + 0.155 * w - g, y1 - g), Vector2(x - lean * 0.5 + g, y1 - g)]), c)
	var q := _row_k()
	for row in 3:
		var at := Vector2(size.x / k * 0.5 - 740.0 * q, 44.0 + row * 270.0 * q)
		var r := Rect2(at * k, Vector2(1480, 236) * q * k)
		_shelf.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
				PackedColorArray([Color(0.27, 0.16, 0.05, 0.36), Color(0.27, 0.16, 0.05, 0.36), Color(0.27, 0.16, 0.05, 0.16), Color(0.27, 0.16, 0.05, 0.16)]))
		var board := Rect2(r.position + Vector2(0, 236) * q * k, Vector2(1480, 22) * q * k)
		_shelf.draw_style_box(Sheet.shadow(14.0 * k, 9.0 * k, 0.3), board.grow(-2.0))
		_shelf.draw_rect(board, Color("#6d4826"))
		_shelf.draw_rect(Rect2(board.position, Vector2(board.size.x, 2.0 * k)), Color(1, 0.9, 0.75, 0.18))
	for n in range(1, 27):
		_draw_one(_shelf, n, _place(n), q)
	var y := 868.0
	for i in _lines.size():
		var f := Page.flow([Words.LAST[kind][i]], Page.style({"px": 27, "lh": 38, "al": "c", "ink": "#2f2110"}), size.x / k, k)
		Page.write(_shelf, f, Vector2(0, y), k, null, _lines[i])
		y += 38.0
	if on_shelf and _buttons > 0.0:
		for b in hots:
			var r := Rect2(b["r"].position * k, b["r"].size * k)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color("#ffe9a9") if _hot == b["id"] else Color("#ffd25e") if b["id"] == "reward" else Color("#fffaf0")
			sb.bg_color.a = _buttons
			sb.border_color = Color("#3a322a", _buttons)
			sb.set_border_width_all(ceili(2.0 * k))
			sb.set_corner_radius_all(roundi(3.0 * k))
			_shelf.draw_style_box(sb, r)
			Page.write(_shelf, Page.flow([b["text"]], _button_words(), b["r"].size.x, k), b["r"].position + Vector2(0, 10.0), k, null, _buttons)


func _button_words() -> Dictionary:
	return Page.style({"hand": "rock", "bold": 1, "px": 16, "lh": 20, "al": "c"})


func _draw_one(on: CanvasItem, n: int, at: Vector2, q: float) -> void:
	var u := k * q
	var o := at * k
	var r := Rect2(o, ONE * u)
	var t := Page.picture("card")
	on.draw_style_box(Sheet.shadow(5.0 * u, 2.0 * u, 0.35), r.grow(-1.0))
	var part := Vector2(400.0, 400.0 * ONE.y / ONE.x)
	on.draw_texture_rect_region(t, r, Rect2(Vector2((n * 37 % 100) / 100.0, (n * 61 % 100) / 100.0) * (t.get_size() - part), part))
	_rim(on, r, 24.0 * u, Color(0.27, 0.14, 0.02, 0.3))
	var solved := n == 27 and kind == "solved"
	var label := Rect2(o + Vector2(9, 14) * u, Vector2(ONE.x - 18.0, 93) * u)
	if n == 27:
		on.draw_rect(label.grow(3.0 * u), Color("#ffdf86"))
	on.draw_rect(label, Color("#f7f1e1"))
	var wide := ONE.x - 18.0
	var put := func(text: String, st: Dictionary, y: float):
		var s := Page.style(st.merged({"al": "c"}))
		var f := Page.flow([text], s, wide - 4.0, u)
		Page.write(on, f, o / u + Vector2(11.0, y), u)
	put.call("BOX %d" % n, {"hand": "rock", "bold": 1, "px": 21, "lh": 24}, 20.0)
	var who := clerk_words((clerk if clerk != "" else "the new clerk") if n == 27 else Words.CLERKS[n - 1], u)
	Page.write(on, who, o / u + Vector2(11.0, 44.0 + (32.0 - who["h"]) * 0.5), u)
	var ink := "#2a6b45" if solved else "#a5281f"
	var c := o + Vector2(ONE.x * 0.5, 90.0) * u
	on.draw_set_transform(c, deg_to_rad(-3.0))
	var half := Vector2(ONE.x * 0.5 - 19.0, 11.0) * u
	on.draw_rect(Rect2(-half, half * 2.0), Color(ink), false, 2.0 * u, true)
	var f := Page.flow(["SOLVED" if solved else "UNSOLVED"], Page.style({"hand": "rock", "bold": 1, "px": 14, "lh": 18, "ls": 0.6, "al": "c", "ink": ink}), half.x * 2.0 / u, u)
	Page.write(on, f, Vector2(-half.x / u, -9.0), u)
	on.draw_set_transform(Vector2.ZERO)
	if _days >= n:
		put.call("on time" if solved else "1 day over" if n == 1 else "%d days over" % n, {"bold": 1, "px": 17, "lh": 22, "ink": "#40250b"}, 116.0)


# A clerk's name for a label, in letters small enough for it.
static func clerk_words(who: String, u: float) -> Dictionary:
	var wide := ONE.x - 22.0
	var px := 13.0
	while true:
		var f := Page.flow([who], Page.style({"hand": "guardian", "px": px, "lh": 16, "ink": "#3a3a52", "al": "c"}), wide, u)
		if f["w"] <= wide and f["lines"].size() < 3 or px < 6.0:
			return f
		px -= 0.5
	return {}


func _rim(on: CanvasItem, r: Rect2, deep: float, c: Color) -> void:
	load("res://scripts/box27_screen.gd").rim(on, r, deep, c)


# ---------------------------------------------------------------- buttons

func _set_buttons(ready := false) -> void:
	var w := size.x / k
	var h := size.y / k
	hots = []
	if not on_shelf:
		hots = [{"id": "skip", "text": "skip", "r": Rect2(w - 134.0, h - 50.0, 100, 26)}]
		return
	if not ready and _buttons <= 0.0:
		return
	var all := [["reward", "One special voucher, for the clerk"]] if _waits else []
	all += [["again", "Let Soot get the ink out" if kind == "solved" else "Stamp it again"], ["pack", "Pack the box again for somebody else"], ["leave", "Back to the map"]]
	var wides := all.map(func(b): return Page.flow([b[1]], _button_words(), 9999.0, k)["w"] + 36.0)
	var x: float = (w - wides.reduce(func(a, b): return a + b, 16.0 * (all.size() - 1))) * 0.5
	for i in all.size():
		hots.append({"id": all[i][0], "text": all[i][1], "r": Rect2(x, h - 62.0, wides[i], 40)})
		x += wides[i] + 16.0


# (after the voucher was picked: its button goes)
func reward_taken() -> void:
	_waits = false
	_set_buttons()
	_shelf.queue_redraw()


func what_at(p: Vector2) -> String:
	for b in hots:
		if b["r"].has_point(p):
			return b["id"]
	return ""


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	var what := what_at(event.position / k)
	if what != _hot:
		_hot = what
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if what != "" else Control.CURSOR_ARROW
		_words.queue_redraw()
		_shelf.queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		match what:
			"skip": _skipping = true
			"again": again.emit()
			"pack": pack.emit()
			"leave": leave.emit()
			"reward": reward.emit()
