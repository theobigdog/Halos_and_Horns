# Box 27 (Dec 28): a little detective game with papers on a desk, 20 to 30 minutes. Opened at the Truce Hall on the map, from the main
# menu only (main.open_box27): a page of the menus, the whole screen of it (menu_box27.gd). It touches nothing of the game.
#   var s := Box27.open(menus)
#   s.closed.connect(...)        # it is gone by itself
#   s.to_map.connect(...)        # ...and the player wants back to the map (after `closed`)
#   s.reward = func() -> bool    # asked at every stamp: give what the first one earns; true while there is something to pick
#   s.pick_reward = func()       # the button for it at the end
#   s.covered = func() -> bool   # something lies over it, and the keys are for that
# Click a paper to read it, click it again to put it down; drag it; right-click (or the button) turns it over; the wheel makes an open
# one bigger or smaller. Esc puts everything down, and then leaves. It keeps its place (save_path()).
# The words: box27_words.gd (they give everything away). A paper: box27_page.gd, box27_sheet.gd. The end: box27_ending.gd.
# Everything lies on a desk 1080 units high, `k` dots each; W and H are the desk's size, D is where the form begins.
extends Control

const Words = preload("res://scripts/box27_words.gd")
const Page = preload("res://scripts/box27_page.gd")
const Sheet = preload("res://scripts/box27_sheet.gd")
const Light = preload("res://scripts/box27_light.gd")
const Ending = preload("res://scripts/box27_ending.gd")
const SafeFile = preload("res://scripts/safe_file.gd")

signal closed
signal to_map
signal stamped(kind: String)
signal unstamped                 # the ending is left, and it's back to the desk

const BIGGER := 1.3                            # an open paper, against the size its words were written for
const FORM_W := 488.0
const PEN := "#1b2f7a"                         # what the clerk fills in
const FAINT := "#6e6250"
const GREEN := "#2a6b45"
const RED := "#a5281f"
const CROOKED := [-3.0, 2.0, -1.5, 3.0, -2.0, 1.5, -3.0, 2.5]

var step := -1                                 # questions answered; -1: the box is shut
var hints := 0                                 # how often Marjoram was asked about this one (4: Soot has told)
var picks := []
var said := []                                 # what stands under the question
var sig := ""
var busy := false
var stamped_as := ""
var hurry := 1.0                               # (tests: everything that takes time goes this many times faster)
var reward := Callable()
var pick_reward := Callable()
var covered := Callable()

var k := 1.0
var W := 1920.0
var H := 1080.0
var D := 1410.0
var sheets := {}                               # id -> Sheet
var hots := []                                 # what can be clicked on the form: {id, r, ...}, in desk units
var menu := []                                 # the open list: {v, r, text}
var ending: Control = null

var _desk: Node2D
var _box: Node2D
var _lid: Node2D
var _mark: Node2D
var _form: Control
var _over: Control
var _light: Control
var _pick: Control
var _pick_r := Rect2()
var _pick_for := -1
var _name: LineEdit
var _form_ops := []
var _form_at := 0.0                            # how far the form is pushed out to the right
var _shake := 0.0
var _pop := 1.0                                # the newest FOUND stamp comes down
var _hot := ""
var _held: Node2D = null
var _held_at := Vector2.ZERO
var _held_from := Vector2.ZERO
var _dragging := false
var _last: Node2D = null
var _sure := 0                                 # (ms) until when "Start over" means it
var _hello := 1.0
var _saved := {}


static func open(on: Node) -> Control:
	var s := new()
	on.add_child(s)
	return s


static func save_path() -> String:
	if DisplayServer.get_name() == "headless":
		return "user://box27_headless.json"
	if ("-s" in OS.get_cmdline_args() or "--script" in OS.get_cmdline_args()) and not OS.has_feature("template"):
		return "user://box27_tool.json"
	return "user://box27.json"


static func _whole(data: PackedByteArray) -> bool:
	return JSON.parse_string(data.get_string_from_utf8()) is Dictionary


static func load_place() -> Dictionary:
	var data := SafeFile.read(save_path(), _whole)
	if data.is_empty():
		return {}
	var d: Dictionary = JSON.parse_string(data.get_string_from_utf8())
	if not d.get("step") is float or d["step"] < 0.0 or d["step"] > 6.0 or not d.get("picks") is Array or not d.get("said") is Array:
		return {}
	return d


func save() -> void:
	if step < 0 or stamped_as != "" and ending != null:
		return
	SafeFile.write(save_path(), JSON.stringify({"step": step, "hints": hints, "picks": picks, "said": said, "sig": sig}).to_utf8_buffer(), _whole, 0.0)


func _ready() -> void:
	name = "Box27"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	get_viewport().gui_release_focus()         # (Enter must not press the menu's button underneath)
	_saved = load_place()
	_build()
	resized.connect(_fit)
	_fit()


func close() -> void:
	if is_queued_for_deletion():               # (two keys in one frame: one goodbye)
		return
	save()
	closed.emit()
	queue_free()


func leave() -> void:
	if is_queued_for_deletion():
		return
	close()
	to_map.emit()


func _exit_tree() -> void:
	Page.forget()


func _build() -> void:
	_box = Node2D.new()
	_box.draw.connect(_draw_box)
	_box.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_box)
	_lid = Node2D.new()
	_lid.draw.connect(_draw_lid)
	_box.add_child(_lid)
	var line := {"div": 1, "s": {"hand": "rock", "bold": 1, "px": 15, "lh": 18, "ls": 2.4, "al": "c", "bb": [2, "solid"], "pad": [0, 0, 8, 0]}, "c": ["LOST PROPERTY OFFICE"]}
	var label := Sheet.make("label", Page.lay({"div": 1, "s": {"pad": [22, 26, 24, 26], "bg": "#f7f1e1", "paper": 1, "al": "c"}, "c": [line,
			{"div": 1, "s": {"hand": "rock", "bold": 1, "px": 56, "lh": 66, "ls": 2, "mar": [8, 0, 0, 0]}, "c": ["BOX 27"]}, {"div": 1, "s": {"px": 23, "lh": 30}, "c": ["One bell"]}]}, 400.0))
	label.fresh = false
	label.name = "Label"
	_lid.add_child(label)
	_mark = Node2D.new()
	_mark.visible = false
	_lid.add_child(_mark)
	_form = Control.new()
	_form.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_form.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_form.draw.connect(_draw_form)
	add_child(_form)
	_desk = Node2D.new()
	add_child(_desk)
	_over = Control.new()
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.draw.connect(_draw_over)
	add_child(_over)
	var seen := BackBufferCopy.new()   # (what the light falls on: the desk. Without this it gets what was last copied, the menus' background)
	seen.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(seen)
	_light = Light.new()
	_light.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_light)
	_name = LineEdit.new()
	_name.max_length = 22
	_name.placeholder_text = "your name"
	_name.context_menu_enabled = false
	_name.visible = false
	_name.text_changed.connect(func(t: String):
		sig = t
		save())
	_name.text_submitted.connect(func(_t): _name.release_focus())
	add_child(_name)
	_pick = Control.new()
	_pick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pick.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_pick.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_pick.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pick.draw.connect(_draw_pick)
	add_child(_pick)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_form_at = 560.0


func _fit() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	k = minf(size.x / 1620.0, size.y / 1080.0)
	W = size.x / k
	H = size.y / k
	D = W - 510.0
	_desk.scale = Vector2(k, k)
	for it in sheets.values():
		it.dots = _dots()
		it.sharpen()
	var label := _lid.get_node("Label")
	label.dots = _dots()
	label.go(Vector2.ZERO, 1.0, -1.2, 0.0)
	label.sharpen(1.0)
	if step >= 0:
		_lay_out()
	else:
		_box_at(Vector2(W * 0.5, H * 0.5 - 20.0), 1.0)
	_close_pick()
	_set_form()
	queue_redraw()


func _dots() -> float:
	return k * get_viewport().get_final_transform().x.x


# Waits, and goes no further once the box is put away.
func _wait(secs: float) -> void:
	var t := create_tween()
	t.tween_interval(maxf(secs / hurry, 0.001))
	await t.finished


# ---------------------------------------------------------------- the desk and the box

func _draw() -> void:
	var t := Page.picture("desk")
	var by := maxf(size.x / t.get_width(), size.y / t.get_height())
	var part := size / by
	draw_texture_rect_region(t, Rect2(Vector2.ZERO, size), Rect2((t.get_size() - part) * 0.5, part))
	if step < 0:
		var words := "Click the box to carry on where you left off." if _saved.get("step", 0.0) > 0.0 else "Click the box to open it."
		var f := Page.flow([words], Page.style({"px": 22, "lh": 28, "al": "c"}), W, k)
		Page.write(self, f, Vector2(0, H * 0.74 + 2.0), k, "#281200", 0.7 * _hello)
		Page.write(self, f, Vector2(0, H * 0.74), k, "#fff3dc", _hello)
		_draw_button(self, {"id": "leave", "r": _way_out(), "kind": "pill", "text": "Back to the map"}, Vector2.ZERO)


# (while the box is still shut there is no form with a button on it)
func _way_out() -> Rect2:
	return Rect2(24, H - 62.0, 176, 38)


func _cover(on: CanvasItem, r: Rect2) -> void:
	var t := Page.picture("card")
	var by := maxf(r.size.x / t.get_width(), r.size.y / t.get_height())
	on.draw_texture_rect_region(t, r, Rect2((t.get_size() - r.size / by) * 0.5, r.size / by))


# Darker toward the edges of `r`, `deep` inward.
static func rim(on: CanvasItem, r: Rect2, deep: float, c: Color) -> void:
	var a := r.position
	var b := r.end
	var i := r.grow(-deep)
	var none := Color(c, 0.0)
	for q in [[a, Vector2(b.x, a.y), Vector2(i.end.x, i.position.y), i.position], [Vector2(b.x, a.y), b, i.end, Vector2(i.end.x, i.position.y)],
			[b, Vector2(a.x, b.y), Vector2(i.position.x, i.end.y), i.end], [Vector2(a.x, b.y), a, i.position, Vector2(i.position.x, i.end.y)]]:
		on.draw_polygon(PackedVector2Array(q), PackedColorArray([c, c, none, none]))


func _draw_box() -> void:
	var r := Rect2(-310, -215, 620, 430)
	_box.draw_style_box(Sheet.shadow(40.0, 24.0, 0.3), r.grow(-4.0))
	_cover(_box, r)
	rim(_box, r, 50.0, Color(0.27, 0.14, 0.02, 0.3))
	if step >= 0:
		var inside := r.grow(-16.0)
		_box.draw_polygon(PackedVector2Array([inside.position, Vector2(inside.end.x, inside.position.y), inside.end, Vector2(inside.position.x, inside.end.y)]),
				PackedColorArray([Color("#3a2411"), Color("#3a2411"), Color("#5d3d20"), Color("#5d3d20")]))
		rim(_box, inside, 34.0, Color(0, 0, 0, 0.45))


func _draw_lid() -> void:
	var r := Rect2(-319, -224, 638, 448)
	_lid.draw_style_box(Sheet.shadow(9.0, 4.0, 0.3), r.grow(-2.0))
	_cover(_lid, r)
	rim(_lid, r, 46.0, Color(0.35, 0.2, 0.04, 0.26))
	_lid.draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color(1.0, 0.92, 0.78, 0.35))


var _box_goal := Vector3(0, 0, 1)


func _box_at(at: Vector2, s: float, secs := 0.0) -> void:
	_box_goal = Vector3(at.x, at.y, s)
	if secs <= 0.0:
		_box.position = at * k
		_box.scale = Vector2(s, s) * k
		return
	var t := _box.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_box, "position", at * k, secs / hurry)
	t.tween_property(_box, "scale", Vector2(s, s) * k, secs / hurry)


func _move_lid(off: bool, secs: float) -> void:
	var t := _lid.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_lid, "position", Vector2(0, -900) if off else Vector2.ZERO, secs / hurry)
	t.tween_property(_lid, "rotation_degrees", -14.0 if off else 0.0, secs / hurry)
	t.tween_property(_lid, "modulate:a", 0.0 if off else 1.0, secs * 0.75 / hurry)


# ---------------------------------------------------------------- the papers

func _add(id: String, front: Dictionary, back: Dictionary, extra := Callable()) -> Node2D:
	var it := Sheet.make(id, front, back, extra)
	it.dots = _dots()
	it.open_s = BIGGER
	sheets[id] = it
	_desk.add_child(it)
	return it


# The folded corner of a paper with something on its back.
func _corner(on: CanvasItem, w: float, h: float, c: float) -> void:
	var u := Page.U
	var a := Vector2(w - c, h - c) * u
	var b := Vector2(w, h - c) * u
	var e := Vector2(w, h) * u
	var d := Vector2(w - c, h) * u
	on.draw_polygon(PackedVector2Array([a, b, d]), PackedColorArray([Color("#cfc6b2"), Color("#b5aa92"), Color("#b5aa92")]))
	on.draw_polygon(PackedVector2Array([b, e, d]), PackedColorArray([Color("#a37b4d")]))
	on.draw_line(b, d, Color(0, 0, 0, 0.25), 1.5 * u, true)


func _photo_of(on: CanvasItem, who: String) -> void:
	var u := Page.U
	var r := Rect2(Vector2(13, 13) * u, Vector2(210, 222) * u)
	var holy: bool = Words.WHO[who]["side"] == "holy"
	var c := [Color("#dfe7ee"), Color("#8fa3b4")] if holy else [Color("#f0dcc6"), Color("#a97a62")]
	on.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([c[0], c[0], c[1], c[1]]))
	var t := Page.picture("p_" + who)
	on.draw_texture_rect_region(t, Rect2(Vector2(13, 17) * u, Vector2(210, 218) * u), Rect2(0, 0, t.get_width(), t.get_width() * 218.0 / 210.0))
	on.draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x * 0.75, 0), r.position + Vector2(0, r.size.y * 0.55)]),
			PackedColorArray([Color(1, 1, 1, 0.26), Color(1, 1, 1, 0), Color(1, 1, 1, 0)]))
	rim(on, r, 22.0 * u, Color(0.24, 0.16, 0.08, 0.3))


# What a step brings out, not yet in its place.
func _bring(n: int) -> Array:
	var out := []
	if n == 0:
		var i := 0
		for who in Words.WHO:
			var w: Dictionary = Words.WHO[who]
			var front := Page.lay({"div": 1, "s": {"bg": "#fbf8f0", "paper": 1, "h": 300, "pad": [244, 6, 0, 6], "hand": "mj", "px": 19, "lh": 21, "al": "c", "ink": "#2d2a3a"}, "c": [w["name"]]}, 236.0)
			var back := Page.lay({"div": 1, "s": {"bg": "#fbf8f0", "paper": 1, "h": 300, "pad": [22, 18, 0, 18], "hand": "mj", "px": 18, "lh": 24},
					"c": [{"div": 1, "s": {"bold": 1, "px": 17, "mar": [0, 0, 8, 0]}, "c": [w["name"]]}, w["back"]]}, 236.0)
			var it := _add("p_" + who, front, back, func(on, side):
				if side == 0:
					_photo_of(on, who)
				_corner(on, 236.0, 300.0, 26.0))
			it.tilt = CROOKED[i]
			it.open_s = 1.55 * BIGGER
			it.fresh = false
			out.append(it)
			i += 1
	for i in Words.PAPERS.size():
		var p: Dictionary = Words.PAPERS[i]
		if p["step"] != n:
			continue
		var front := Page.lay(p["f"], p["w"])
		var back := Page.lay(p["b"], p["w"]) if p.has("b") else {}
		var it := _add(p["id"], front, back, func(on, side): _corner(on, p["w"], [front, back][side]["h"], 44.0)) if p.has("b") else _add(p["id"], front, back)
		it.tilt = ((i * 41) % 13 - 6) * 0.55
		out.append(it)
	return out


# What comes with an answer: what they wrote afterwards, and Marjoram's note (or, at the end, her letter).
func _letters(n: int) -> Array:
	var out := []
	for id in ["own%d" % n, "note%d" % n if n < 6 else "final"]:
		var l: Dictionary = Words.LETTERS[id]
		var front := Page.lay(l["f"], l["w"])
		var it := _add(id, front, {}, func(on, _s): on.draw_rect(Rect2(0, 0, 9.0 * Page.U, front["h"] * Page.U), Color("#b1382c"))) if l.has("red") else _add(id, front, {})
		it.tilt = 4.0 if id.begins_with("own") else -3.0 if id != "final" else -2.0
		out.append(it)
	return out


# Where everything lies: the papers in rows, the eight faces along the bottom, the box at the top left.
func _lay_out(now := true) -> void:
	var cols := clampi(floori((D - 40.0) / 196.0), 5, 9)
	var cw := (D - 36.0) / cols
	var rows := ceilf((Words.PAPERS.size() + 2.0) / cols)
	var rh := (H - 236.0) / rows
	var sc := minf(0.42, 0.36 * minf(cw / 196.0, rh / 262.0) * 1.02)
	for i in Words.PAPERS.size():
		var it: Node2D = sheets.get(Words.PAPERS[i]["id"])
		if it == null:
			continue
		var n := i + 1
		it.rest = minf(sc * (0.86 if it.w > 560.0 else 1.0), (rh - 14.0) / maxf(300.0, it.h()))
		if not it.own:
			it.home = Vector2(26.0 + cw * (n % cols + 0.5) + ((n * 37) % 11 - 5) * 1.4, 16.0 + rh * (floorf(float(n) / cols) + 0.5) + ((n * 53) % 9 - 4) * 1.8)
	var pw := (D - 30.0) / 8.0
	var q := 0
	for who in Words.WHO:
		var it: Node2D = sheets.get("p_" + who)
		if it != null:
			it.rest = minf(0.66, pw / 236.0 * 0.86)
			if not it.own:
				it.home = Vector2(20.0 + pw * (q + 0.5), H - 112.0 + (5.0 if q % 2 == 1 else -4.0))
		q += 1
	for n in range(1, 7):
		if sheets.has("own%d" % n):
			var a: Node2D = sheets["own%d" % n]
			a.rest = 0.25
			if not a.own:
				a.home = sheets["p_" + Words.OWN[n]].home + Vector2(44, 46)
				a.home.y = minf(a.home.y, H - a.h() * a.rest * 0.5 - 12.0)
		if sheets.has("note%d" % n):
			var b: Node2D = sheets["note%d" % n]
			b.rest = 0.3
			if not b.own:
				b.home = Vector2(26.0 + cw * 0.5 + (n - 3) * 12.0, 16.0 + rh * 0.82 - n * 3.0)      # (a strip of each stays in sight)
	if sheets.has("final"):
		var f: Node2D = sheets["final"]
		var n := Words.PAPERS.size() + 1
		f.rest = minf(0.3, (rh - 10.0) / f.h())
		if not f.own:
			f.home = Vector2(26.0 + cw * (n % cols + 0.5), 16.0 + rh * (floorf(float(n) / cols) + 0.5))
	if now:
		for it in sheets.values():
			_settle(it)
	_box_at(Vector2(26.0 + cw * 0.5 - 8.0, 16.0 + rh * 0.5 - 10.0), minf(0.34, (cw - 8.0) / 620.0), 0.8 if busy else 0.0)


func _settle(it: Node2D) -> void:
	if it.own:                                 # (the window may have become smaller)
		it.home = _on_desk(it.home)
	if it.big:
		it.go(_between(it, it.position), it.s, 0.0, 0.0)
	else:
		it.go(it.home, it.rest, it.tilt, 0.0)


static func _mid(v: float, a: float, b: float) -> float:
	return (a + b) * 0.5 if a > b else clampf(v, a, b)


# An open paper's place: all of it on the desk, with room for the button under it.
func _between(it: Node2D, at: Vector2) -> Vector2:
	var half: Vector2 = it.half()
	return Vector2(_mid(at.x, half.x + 14.0, D - half.x - 6.0), _mid(at.y, half.y + 14.0, H - half.y - (56.0 if it.two_sided() else 14.0)))


func _up(it: Node2D) -> void:
	_desk.move_child(it, -1)


func _secs(t: float) -> float:
	return t / hurry


func lift(it: Node2D) -> void:
	if it.big:
		return
	it.big = true
	it.moved = false
	it.fresh = false
	it.hot = false
	_up(it)
	var s: float = minf(it.open_s, (H - (78.0 if it.two_sided() else 30.0)) / it.h())
	var hw: float = it.w * s * 0.5
	# beside what is already being read, if there is room
	var others: Array = sheets.values().filter(func(o): return o.big and o != it)
	var bx := _mid(it.position.x, hw + 14.0, D - hw - 6.0)
	if not others.is_empty():
		var best := INF
		var x := hw + 14.0
		while x <= D - hw - 6.0:
			var over := 0.0
			for o in others:
				var ow: float = o.w * o.s * 0.5
				over += maxf(0.0, minf(x + hw, o.position.x + ow) - maxf(x - hw, o.position.x - ow))
			var cost := over * 20.0 + absf(x - it.position.x)
			if cost < best:
				best = cost
				bx = x
			x += 20.0
	if others.size() == 1:
		var o: Node2D = others[0]
		var ow: float = o.w * o.s * 0.5
		if absf(bx - o.position.x) < hw + ow and 2.0 * (hw + ow) < D - 24.0:
			var ox: float = o.position.x
			if bx >= ox:
				ox = _mid(ox, ow + 8.0, D - 2.0 * hw - ow - 14.0)
				bx = _mid(bx, ox + ow + hw + 8.0, D - hw - 6.0)
			else:
				ox = _mid(ox, 2.0 * hw + ow + 16.0, D - ow - 6.0)
				bx = _mid(bx, hw + 8.0, ox - ow - hw - 8.0)
			o.go(Vector2(ox, o.position.y), o.s, 0.0, _secs(0.42))
	it.s = s
	it.go(_between(it, Vector2(bx, it.position.y)), s, 0.0, _secs(0.42))
	_last = it


func drop(it: Node2D) -> void:
	if not it.big:
		return
	it.big = false
	if it.moved:
		_keep(it)
	it.go(it.home, it.rest, it.tilt, _secs(0.42))


# It stays where the player put it.
func _keep(it: Node2D) -> void:
	it.own = true
	it.home = _on_desk(it.position)


func _on_desk(at: Vector2) -> Vector2:
	return Vector2(_mid(at.x, 60.0, D - 40.0), _mid(at.y, 60.0, H - 60.0))


func drop_all() -> void:
	for it in sheets.values():
		drop(it)


func any_open() -> bool:
	return sheets.values().any(func(it): return it.big)


func turn(it: Node2D) -> void:
	it.turn(func():
		if it.big:
			it.s = minf(it.open_s, (H - 78.0) / it.h())
			it.go(_between(it, it.position), it.s, 0.0, 0.0))


func zoom(it: Node2D, by: float, at: Vector2) -> void:
	var s: float = clampf(it.s * by, 0.5, 3.2)
	it.go(at + (it.position - at) * (s / it.s), s, 0.0, _secs(0.12))


# Out of the box and into place, one after the other.
func _from_box(list: Array, gap: float) -> void:
	var from := Vector2(_box_goal.x, _box_goal.y)
	for it in list:
		it.visible = false
	for it in list:
		it.go(from, 0.1, 0.0, 0.0)
		it.visible = true
		it.go(it.home, it.rest, it.tilt, _secs(0.42))
		await _wait(gap)


# ---------------------------------------------------------------- how it goes

func open_box() -> void:
	if step >= 0 or busy:
		return
	busy = true
	var back: bool = not _saved.is_empty() and _saved["step"] > 0.0
	step = int(_saved["step"]) if back else 0
	picks = _saved["picks"].duplicate() if back else []
	hints = clampi(int(_saved["hints"]), 0, 4) if back and _saved.get("hints") is float else 0
	said = _saved["said"] if back else []
	sig = _saved["sig"].left(22) if back and _saved.get("sig") is String else ""
	_name.text = sig
	_fix_picks()
	_fix_said()
	queue_redraw()
	_box.queue_redraw()
	_move_lid(true, 0.8)
	await _wait(0.25 if back else 0.62)
	var all := []
	for i in mini(5, step) + 1:
		all.append_array(_bring(i))
	for i in range(1, step + 1):
		all.append_array(_letters(i))
	for it in all:
		it.visible = false
		it.fresh = it.fresh and not back
	_lay_out()
	await _wait(0.1 if back else 0.5)
	await _from_box(all, 0.018 if back else 0.075)
	_set_form()
	create_tween().tween_method(func(v): _push_form(v), 560.0, 0.0, _secs(0.7)).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	busy = false
	save()
	if step == 0:
		await _wait(0.42)
		if step == 0 and not busy and not any_open():
			lift(sheets["memo"])
	elif step > 5:
		lift(sheets["final"])


# One for each blank, out of its own list, whatever the saved file says.
func _fix_picks() -> void:
	var blanks: Array = Words.FORM[step]["blanks"] if step < 6 else []
	if picks.size() != blanks.size():
		picks = []
		picks.resize(blanks.size())
	for i in blanks.size():
		var v = picks[i]
		if blanks[i]["list"] is String:
			picks[i] = v if v is String and Words.WHO.has(v) else null
		else:
			picks[i] = int(v) if (v is float or v is int) and v >= 0 and v < blanks[i]["list"].size() else null


# From the saved file: only what can have been said (a wrong answer's few words, or a hint).
func _fix_said() -> void:
	if not (said.is_empty() or said.size() == 1 and said[0] is String and said[0].length() < 90):
		said = [] if step > 5 or hints == 0 else _soot() if hints > 3 else Words.FORM[step]["hints"][hints - 1]


func _push_form(v: float) -> void:
	_form_at = v
	_place_form()


func hint() -> void:
	var f: Dictionary = Words.FORM[step]
	if hints < 3:
		said = f["hints"][hints]
		hints += 1
	else:
		hints = 4
		said = _soot()
	_set_form()
	save()


# He tells.
func _soot() -> Array:
	var right: Array = Words.FORM[step]["blanks"].map(func(b): return word(b, b["right"]))
	return [{"s": {"hand": "soot", "ink": "#1b1b2b", "px": 18}, "c": ["I left it lying here face up by accident: %s." % ", ".join(right)]}]


func hand_in() -> void:
	if busy or step > 5 or picks.has(null):
		return
	var blanks: Array = Words.FORM[step]["blanks"]
	var right := 0
	for i in blanks.size():
		if typeof(picks[i]) == typeof(blanks[i]["right"]) and picks[i] == blanks[i]["right"]:
			right += 1
	if right < blanks.size():
		said = [["Not that. None of it, I am afraid. ", "Half right. One of the two is wrong." if right > 0 and blanks.size() == 2 else "One of the three is right.", "Nearly. Two of the three are right."][right]]
		_set_form()
		save()
		var t := create_tween()
		for x in [-7.0, 6.0, -3.0, 0.0]:
			t.tween_method(func(v): _shake = v; _place_form(), _shake, x, _secs(0.1))
			_shake = x
		_shake = 0.0
		return
	await _solved()


func _solved() -> void:
	busy = true
	step += 1
	picks = []
	_fix_picks()
	hints = 0
	said = []
	drop_all()
	_set_form()
	save()
	create_tween().tween_method(func(v): _pop = v; _form.queue_redraw(), 2.6, 1.0, _secs(0.34)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _wait(0.52)
	var news := _bring(step) if step < 6 else []
	var lets := _letters(step)
	for it in news + lets:
		it.visible = false
	_lay_out(false)
	await _from_box(news, 0.14)
	await _wait(0.15)
	# the two letters come out open, side by side (in a narrow window closer together, or a little smaller)
	var sizes := lets.map(func(it): return minf(BIGGER if it.id == "final" else BIGGER * 1.08, (H - 40.0) / it.h()))
	var wides := [lets[0].w * sizes[0], lets[1].w * sizes[1]]
	var by := minf(1.0, (D - 28.0) / (wides[0] + wides[1]))
	var first := minf(D * (0.29 if step < 6 else 0.21), D - 14.0 - (wides[0] * 0.5 + wides[1]) * by)
	var mids := [first, maxf(D * (0.70 if step < 6 else 0.68), first + 8.0 + (wides[0] + wides[1]) * 0.5 * by)]
	for i in 2:
		var it: Node2D = lets[i]
		it.big = true
		it.fresh = false
		_up(it)
		var s: float = sizes[i] * by
		it.go(Vector2(_box_goal.x, _box_goal.y), 0.1, 0.0, 0.0)
		it.visible = true
		it.s = s
		it.go(_between(it, Vector2(mids[i], H * 0.45)), s, 0.0, _secs(0.42))
		_last = it
		await _wait(0.37)
	busy = false
	save()


func start_over() -> void:
	SafeFile.forget(save_path())
	_empty()
	_saved = {}
	_lid.position = Vector2.ZERO
	_lid.rotation = 0.0
	_lid.modulate.a = 1.0
	_hello = 1.0
	_push_form(560.0)
	_fit()


func _empty() -> void:
	_close_pick()
	for it in sheets.values():
		it.queue_free()
		_desk.remove_child(it)
	sheets.clear()
	_last = null
	_held = null
	step = -1
	picks = []
	hints = 0
	said = []
	sig = ""
	_name.text = ""
	_name.visible = false
	busy = false
	stamped_as = ""
	_mark.visible = false
	move_child(_box, 0)


# ---------------------------------------------------------------- the stamp, and what comes of it

func stamp(kind: String) -> void:
	if busy or step < 6 or stamped_as != "":
		return
	busy = true
	sig = sig.strip_edges()
	save()
	stamped_as = kind
	stamped.emit(kind)
	Page.ask(Ending.PICS[kind] + ["hdawn"])
	var waits: bool = reward.is_valid() and reward.call()
	_name.visible = false
	drop_all()
	create_tween().tween_method(func(v): _push_form(v), 0.0, 560.0, _secs(0.7)).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_box_at(Vector2(W, H) * 0.5, 1.0, 0.8)
	await _wait(0.5)
	var r := RandomNumberGenerator.new()
	r.seed = 27
	for it in sheets.values():
		it.go(Vector2(W * 0.5 + (r.randf() - 0.5) * 150.0, H * 0.5 + (r.randf() - 0.5) * 90.0), 0.2, it.tilt, _secs(0.42))
		await _wait(0.024)
	await _wait(0.48)
	for it in sheets.values():
		it.visible = false
	_move_lid(false, 0.8)
	await _wait(0.95)
	for c in _mark.get_children():
		c.queue_free()
	var word_on := "SOLVED" if kind == "solved" else "UNSOLVED"
	var ink := GREEN if kind == "solved" else RED
	var st := {"div": 1, "s": {"bo": [8, "solid", ink], "pad": [6, 24, 10, 24], "hand": "rock", "bold": 1, "px": 62, "lh": 70, "ls": 5, "al": "c", "ink": ink}, "c": [word_on]}
	var wide: float = Page.flow([word_on], Page.style(st["s"]), 9999.0, Page.U)["w"] + 70.0
	var m := Sheet.make("mark", Page.lay(st, ceilf(wide)))
	m.flat = true
	m.fresh = false
	m.dots = _dots()
	_mark.add_child(m)
	m.go(Vector2.ZERO, 1.0, -9.0, 0.0)
	m.sharpen(1.4)
	_mark.visible = true
	_mark.scale = Vector2(2.4, 2.4)
	_mark.modulate.a = 0.0
	var t := create_tween().set_parallel().set_ease(Tween.EASE_IN)
	t.tween_property(_mark, "scale", Vector2.ONE, _secs(0.16))
	t.tween_property(_mark, "modulate:a", 0.9, _secs(0.1))
	await _wait(1.7)
	ending = Ending.make(kind, sig, k, waits and pick_reward.is_valid())
	ending.hurry = hurry
	ending.again.connect(_again)
	ending.pack.connect(func():
		ending.queue_free()
		ending = null
		unstamped.emit()
		start_over())
	ending.leave.connect(leave)
	ending.reward.connect(func(): pick_reward.call())
	add_child(ending)


# The ink comes out again: back to the desk, with both stamps still to be had.
func _again() -> void:
	var was := ending
	ending = null
	unstamped.emit()
	was.fade_out()
	_saved = load_place()
	_empty()
	if _saved.is_empty():
		_saved = {"step": 6.0, "picks": [], "said": [], "sig": was.clerk}
	_fit()
	await open_box()


# ---------------------------------------------------------------- the form

static func word(b: Dictionary, v) -> String:
	if v == null:
		return ""
	if b["list"] is String:
		return "Karen" if v == "karen" else "the " + Words.WHO[v]["name"]
	return b["list"][v]


# Lays the form out again: its lines, and what of it can be clicked.
func _set_form() -> void:
	_form_ops = []
	hots = []
	var x := 30.0
	var wide := FORM_W - 60.0
	var y := 26.0
	y = _put([ "REPORT OF A LOSS"], {"hand": "rock", "bold": 1, "px": 25, "lh": 29, "ls": 0.6}, x, y, wide) + 3.0
	_put(["One bell"], {"hand": "rock", "px": 14.5, "lh": 17, "al": "r"}, x, y, wide)
	y = _put(["Form 27, to be filled in by the clerk"], {"hand": "rock", "px": 14.5, "lh": 17}, x, y, wide) + 9.0
	_form_ops.append({"line": Rect2(x, y, wide, 2), "ink": "#3a322a"})
	y += 2.0
	for i in mini(step, 5) + 1:
		var f: Dictionary = Words.FORM[i]
		var done := i < step
		y += 11.0
		if not done:
			y = _put([("%d. %s" % [i + 1, f["name"]]).to_upper()], {"hand": "rock", "bold": 1, "px": 14, "lh": 17, "ls": 0.6, "ink": FAINT}, x, y, wide)
		var items := []
		var parts: PackedStringArray = f["text"].split("{")
		for n in parts.size():
			if n == 0:
				items.append(parts[0])
				continue
			var j := int(parts[n][0])
			var b: Dictionary = f["blanks"][j]
			if done:
				items.append({"s": {"hand": "guardian", "bold": 1, "px": 14.5, "ink": PEN}, "c": [word(b, b["right"])]})
			else:
				var v = picks[j]
				var st := {"hand": "guardian", "bold": 1, "px": 18, "ink": PEN} if v != null else {"px": 18, "ink": "#8b7d66"}
				var says := word(b, v) if v != null else str(b["ask"])
				var w: float = Page.flow([says], Page.style(st), 9999.0, k)["w"]
				items.append({"box": {"id": "blank%d" % j, "text": says, "st": st, "j": j}, "w": clampf(w + 18.0, 112.0, wide)})
			items.append(parts[n].substr(2))
		var top := y
		var flowed := Page.flow(items, Page.style({"px": 16, "lh": 23} if done else {"px": 19, "lh": 34}), wide - (62.0 if done else 0.0), k)
		_form_ops.append({"text": flowed, "at": Vector2(x, y)})
		for b in flowed["boxes"]:
			hots.append(b[0].merged({"r": Rect2(b[1].position + Vector2(x, y + 2.0), Vector2(b[1].size.x, 29)), "kind": "blank"}))
		y += flowed["h"]
		if done:
			_form_ops.append({"found": Vector2(x + wide - 26.0, top - 2.0 + 28.0), "new": i == step - 1})
			y = maxf(y, top + 46.0)
		else:
			y += 9.0
			var ask: String = "Ask Marjoram" if hints == 0 else "Just tell me" if hints == 3 else "Ask again"
			hots.append({"id": "hand", "r": Rect2(x, y, 112, 40), "kind": "btn", "text": "Hand it in", "off": picks.has(null)})
			hots.append({"id": "ask", "r": Rect2(x + 122, y, 140, 40), "kind": "pale", "text": ask, "off": hints > 3})
			y += 40.0
			if not said.is_empty():
				y = _put(said, {"hand": "mj", "px": 17, "lh": 24}, x, y + 9.0, wide)
		y += 11.0
		_form_ops.append({"line": Rect2(x, y, wide, 1), "ink": "#a99c80"})
		y += 1.0
	_name.visible = step > 5 and stamped_as == ""
	if step > 5:
		y += 11.0
		y = _put(["CLERK"], {"hand": "rock", "bold": 1, "px": 14, "lh": 17, "ls": 0.6, "ink": FAINT}, x, y, wide) + 2.0
		_name.set_meta("r", Rect2(x, y, 270, 34))
		y += 34.0 + 14.0
		var half := (wide - 16.0) * 0.5
		hots.append({"id": "solved", "r": Rect2(x, y, half, 82), "kind": "stamp", "text": "SOLVED", "below": "the bell goes back up", "ink": GREEN})
		hots.append({"id": "unsolved", "r": Rect2(x + half + 16.0, y, half, 82), "kind": "stamp", "text": "UNSOLVED", "below": "the box goes on the shelf", "ink": RED})
		y += 82.0 + 11.0
		_form_ops.append({"cough": Vector2(x, y), "wide": wide})
	var low := H - 36.0 - 20.0
	var how := Page.flow(["Click: read, put down. Right-click: turn it over. Wheel: bigger, smaller. You can read two at once."], Page.style({"px": 14, "lh": 19, "ink": "#7d705b"}), wide - 116.0, k)
	_form_ops.append({"text": how, "at": Vector2(x, low - how["h"])})
	hots.append({"id": "again", "r": Rect2(x + wide - 110.0, low - 22.0, 110, 22), "kind": "link", "text": "Sure? Click again" if Time.get_ticks_msec() < _sure else "Start over"})
	hots.append({"id": "leave", "r": Rect2(x + wide - 176.0, low - how["h"] - 46.0, 176, 38), "kind": "pill", "text": "Back to the map"})
	_place_form()


func _put(items: Array, st: Dictionary, x: float, y: float, wide: float) -> float:
	var f := Page.flow(items, Page.style(st), wide, k)
	_form_ops.append({"text": f, "at": Vector2(x, y)})
	return y + f["h"]


func _form_corner() -> Vector2:
	return Vector2(W - 503.0 + _form_at + _shake, 18.0)


func _place_form() -> void:
	_form.position = (_form_corner() * k).round()
	_form.size = Vector2(FORM_W, H - 36.0) * k
	_form.queue_redraw()
	if _name.visible:
		var r: Rect2 = _name.get_meta("r")
		_name.position = ((_form_corner() + r.position) * k).round()
		_name.size = r.size * k
		var line := StyleBoxFlat.new()
		line.bg_color = Color(1, 1, 1, 0.4)
		line.border_color = Color("#4a4035")
		line.border_width_bottom = ceili(2.0 * k)
		line.content_margin_left = 8.0 * k
		for s in ["normal", "focus", "read_only"]:
			_name.add_theme_stylebox_override(s, line)
		_name.add_theme_font_override("font", Page.font("guardian", true))
		_name.add_theme_font_size_override("font_size", roundi(20.0 * k))
		_name.add_theme_color_override("font_color", Color(PEN))
		_name.add_theme_color_override("caret_color", Color(PEN))
		_name.add_theme_color_override("font_placeholder_color", Color("#8b7d66"))


func _draw_form() -> void:
	if step < 0:
		return
	var r := Rect2(Vector2.ZERO, _form.size)
	_form.draw_style_box(Sheet.shadow(24.0 * k, 12.0 * k, 0.28), r.grow(-2.0))
	_form.draw_rect(r, Color("#f3ecd6"))
	_form.draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	_form.draw_texture_rect(Page.grain(), Rect2(Vector2.ZERO, r.size / k), true)
	_form.draw_set_transform(Vector2.ZERO)
	for o in _form_ops:
		if o.has("text"):
			Page.write(_form, o["text"], o["at"], k)
		elif o.has("line"):
			_form.draw_rect(Rect2(o["line"].position * k, o["line"].size * k), Color(o["ink"]))
		elif o.has("found"):
			var s: float = _pop if o["new"] else 1.0
			_form.draw_set_transform(o["found"] * k, deg_to_rad(-14.0), Vector2(s, s))
			var c := Color("#2f7a4a", 0.82)
			_form.draw_arc(Vector2.ZERO, 26.5 * k, 0.0, TAU, 48, c, 3.0 * k, true)
			var f := Page.flow(["FOUND"], Page.style({"hand": "rock", "bold": 1, "px": 10.8, "lh": 16, "al": "c", "ls": 0.3}), 56.0, k)
			Page.write(_form, f, Vector2(-28, -8), k, c)
			_form.draw_set_transform(Vector2.ZERO)
		elif o.has("cough") and _hot in ["solved", "unsolved"]:
			var f := Page.flow(["*cough* *cough* *COUGH*" if _hot == "solved" else "(clears throat, politely)"], Page.style({"hand": "soot", "px": 19, "lh": 26, "al": "c", "ink": "#1b1b2b"}), o["wide"], k)
			Page.write(_form, f, o["cough"], k)
	for h in hots:
		_draw_button(_form, h, Vector2.ZERO)


static var _boxes := {}


static func _frame(bg: Color, edge: Color, wide: float, round_by: float) -> StyleBoxFlat:
	var key := "%s %s %.2f %.2f" % [bg, edge, wide, round_by]
	if not _boxes.has(key):
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = edge
		sb.set_border_width_all(roundi(wide))
		sb.set_corner_radius_all(roundi(round_by))
		_boxes[key] = sb
	return _boxes[key]


func _draw_button(on: CanvasItem, h: Dictionary, at: Vector2) -> void:
	var r := Rect2((h["r"].position + at) * k, h["r"].size * k)
	var over: bool = _hot == h["id"] and not h.get("off", false)
	var seen := 0.35 if h.get("off", false) else 1.0
	var middle := func(text: String, st: Dictionary, ink: String, y: float):
		var s := Page.style(st.merged({"al": "c"}))
		Page.write(on, Page.flow([text], s, h["r"].size.x, k), h["r"].position + at + Vector2(0, y), k, ink, seen)
	match h["kind"]:
		"blank":
			on.draw_rect(r, Color(1, 1, 1, 0.9 if over else 0.4))
			var x := r.position.x
			while x < r.end.x:
				on.draw_circle(Vector2(x + k, r.end.y - k), k, Color("#4a4035"), true, -1.0, true)
				x += 4.2 * k
			middle.call(h["text"], h["st"].merged({"lh": 25}), h["st"]["ink"], 2.0)
		"btn", "gold":
			on.draw_style_box(_frame(Color("#ffe9a9") if over else Color("#fffaf0", seen), Color("#3a322a", seen), 2.0 * k, 3.0 * k), r)
			middle.call(h["text"], {"hand": "rock", "bold": 1, "px": 16, "lh": 20}, "#2c2622", (h["r"].size.y - 20.0) * 0.5 - 0.5)
		"pale":
			on.draw_style_box(_frame(Color("#ffe9a9") if over else Color(1, 1, 1, 0), Color("#a99c80", seen), 2.0 * k, 3.0 * k), r)
			middle.call(h["text"], {"hand": "rock", "px": 16, "lh": 20}, FAINT, (h["r"].size.y - 20.0) * 0.5 - 0.5)
		"pill":
			on.draw_style_box(_frame(Color("#7a3d17") if over else Color(0.2, 0.12, 0.05, 0.88), Color(0, 0, 0, 0), 0.0, 19.0 * k), r)
			middle.call(h["text"], {"px": 16, "lh": 20, "bold": 1}, "#fff7e6", (h["r"].size.y - 20.0) * 0.5 - 1.0)
		"link":
			Page.write(on, Page.flow([h["text"]], Page.style({"px": 14, "lh": 19, "al": "r", "under": 1}), h["r"].size.x, k), h["r"].position + at, k, "#2c2622" if over else "#7d705b")
		"stamp":
			var c := Color(h["ink"])
			on.draw_set_transform_matrix(Transform2D(deg_to_rad(-2.0 if over else 0.0), Vector2.ONE * (1.05 if over else 1.0), 0.0, r.get_center()) * Transform2D(0.0, -r.get_center()))
			on.draw_style_box(_frame(Color(1, 1, 1, 1.0 if over else 0.35), c, 4.0 * k, 7.0 * k), r)
			middle.call(h["text"], {"hand": "rock", "bold": 1, "px": 23, "lh": 27, "ls": 1.5}, h["ink"], 15.0)
			middle.call(h["below"], {"px": 14, "lh": 19}, h["ink"], 47.0)
			on.draw_set_transform_matrix(Transform2D.IDENTITY)


# ---------------------------------------------------------------- the list a blank is filled from

func open_pick(j: int) -> void:
	var b: Dictionary = Words.FORM[step]["blanks"][j]
	var who: bool = b["list"] is String
	menu = []
	_pick_for = j
	var wide := 0.0
	var st := Page.style({"px": 18, "lh": 23})
	var y := 8.0
	for v in Words.WHO.keys() if who else range(b["list"].size()):
		var t := word(b, v)
		var f := Page.flow([t], st, 9999.0, k)
		wide = maxf(wide, f["w"] + (49.0 if who else 0.0) + 28.0)
		var high := 52.0 if who else 37.0
		menu.append({"v": v, "r": Rect2(8, y, 0, high), "text": f, "who": v if who else ""})
		y += high
	for m in menu:
		m["r"].size.x = wide
	var at: Rect2 = hots.filter(func(h): return h["id"] == "blank%d" % j)[0]["r"]
	at.position += _form_corner()
	_pick_r = Rect2(0, 0, wide + 16.0, y + 8.0)
	_pick_r.position = Vector2(_mid(at.position.x - 10.0, 10.0, W - _pick_r.size.x - 12.0), _mid(at.end.y + 5.0, 10.0, H - _pick_r.size.y - 12.0))
	_pick.queue_redraw()


func _close_pick() -> void:
	menu = []
	_pick_for = -1
	_pick.queue_redraw()


func choose(v) -> void:
	picks[_pick_for] = v
	said = []
	_close_pick()
	_set_form()
	save()


func _draw_pick() -> void:
	if menu.is_empty():
		return
	var r := Rect2(_pick_r.position * k, _pick_r.size * k)
	_pick.draw_style_box(Sheet.shadow(24.0 * k, 9.0 * k, 0.4), r.grow(-2.0))
	_pick.draw_rect(r, Color("#fffaf0"))
	for m in menu:
		var q := Rect2(_pick_r.position + m["r"].position, m["r"].size)
		if _hot == "menu %s" % m["v"]:
			_pick.draw_rect(Rect2(q.position * k, q.size * k), Color("#ffe9a9"))
		var x := q.position.x + 14.0
		if m["who"] != "":
			var c := Vector2(x + 19.0, q.get_center().y) * k
			var pts := PackedVector2Array()
			var uv := PackedVector2Array()
			for i in 40:
				var d := Vector2.from_angle(TAU * i / 40.0)
				pts.append(c + d * 19.0 * k)
				uv.append((d * 0.5 + Vector2(0.5, 0.5)) * Vector2(1.0, 0.8))
			_pick.draw_circle(c, 19.0 * k, Color("#ccbbbb"), true, -1.0, true)
			_pick.draw_colored_polygon(pts, Color.WHITE, uv, Page.picture("p_" + m["who"]))
			x += 49.0
		Page.write(_pick, m["text"], Vector2(x, q.get_center().y - 11.5), k)


# ---------------------------------------------------------------- hands

func _process(_delta: float) -> void:
	if sheets.values().any(func(it): return it.big):
		_over.queue_redraw()
	if _sure > 0 and Time.get_ticks_msec() >= _sure:
		_sure = 0
		_set_form()


# The button under an open paper that has a back, unless another paper lies over it.
func turn_button(it: Node2D) -> Rect2:
	if not it.big or not it.two_sided():
		return Rect2()
	var at: Vector2 = it.position + Vector2(0, minf(it.h() * it.scale.y * 0.5 + 28.0, H - 24.0 - it.position.y))
	var over := _desk.get_children().slice(it.get_index() + 1)
	return Rect2() if over.any(func(o): return o.big and o.has(at)) else Rect2(at - Vector2(72, 17), Vector2(144, 34))


func _draw_over() -> void:
	for it in sheets.values():
		var r := turn_button(it)
		if r.size.x > 0.0:
			_draw_button(_over, {"id": "turn " + it.id, "r": r, "kind": "pill", "text": "turn it over"}, Vector2.ZERO)


func sheet_at(p: Vector2) -> Node2D:
	var all := _desk.get_children()
	all.reverse()
	for it in all:
		if it.visible and it.has(p):
			return it
	return null


# What lies under the mouse: a list's line, a button, a paper ("sheet"), "box", or "".
func what_at(p: Vector2) -> String:
	for m in menu:
		if Rect2(_pick_r.position + m["r"].position, m["r"].size).has_point(p):
			return "menu %s" % m["v"]
	if not menu.is_empty() and _pick_r.has_point(p):
		return "menu"
	if step < 0:
		if _way_out().has_point(p):
			return "leave"
		return "box" if Rect2(W * 0.5 - 319.0, H * 0.5 - 244.0, 638, 448).has_point(p) else ""
	for it in sheets.values():
		if turn_button(it).has_point(p):
			return "turn " + it.id
	if sheet_at(p) != null:
		return "sheet"
	for h in hots:
		if Rect2(h["r"].position + _form_corner(), h["r"].size).has_point(p):
			return h["id"] if not h.get("off", false) else "form"
	return "form" if Rect2(_form_corner(), Vector2(FORM_W, H - 36.0)).has_point(p) else ""


func _point(p: Vector2) -> void:
	var what := what_at(p)
	var over := sheet_at(p) if what == "sheet" else null
	for it in sheets.values():
		it.hot = it == over
	mouse_default_cursor_shape = Control.CURSOR_DRAG if _dragging else Control.CURSOR_ARROW if what in ["", "form", "menu"] else Control.CURSOR_POINTING_HAND
	if what == _hot:
		return
	_hot = what
	if step < 0:
		queue_redraw()
		_lid.create_tween().tween_property(_lid, "position:y", -7.0 if what == "box" else 0.0, 0.15)
	_form.queue_redraw()
	_pick.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if ending != null:
		return
	if event is InputEventMouseMotion:
		var p: Vector2 = event.position / k
		if _held != null:
			if not _dragging and p.distance_to(_held_at) >= 6.0:
				_dragging = true
				_up(_held)
			if _dragging:
				var to := _held_from + p - _held_at
				_held.go(Vector2(clampf(to.x, 20.0, W - 20.0), clampf(to.y, 20.0, H - 20.0)), _held.s, 0.0 if _held.big else _held.tilt, 0.0)
		_point(p)
	elif event is InputEventMouseButton:
		var p: Vector2 = event.position / k
		accept_event()
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_press(p)
				elif _held != null:
					_let_go()
			MOUSE_BUTTON_RIGHT:
				if event.pressed and not busy and step >= 0:
					_close_pick()
					var it := sheet_at(p)
					if it != null:
						turn(it)
						if it.big:
							_last = it
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				var it := sheet_at(p) if step >= 0 else null
				if event.pressed and it != null and it.big and not busy:
					_last = it
					zoom(it, 1.1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.1, p)
		_point(p)


func _press(p: Vector2) -> void:
	_name.release_focus()
	var what := what_at(p)
	if not menu.is_empty():
		var m := menu.filter(func(q): return what == "menu %s" % q["v"])
		if not m.is_empty():
			choose(m[0]["v"])
		elif what != "menu":
			_close_pick()
		return
	if what == "leave":
		leave()
		return
	if busy:
		return
	if what == "box":
		open_box()
	elif what.begins_with("turn "):
		var it: Node2D = sheets[what.substr(5)]
		turn(it)
		_last = it
	elif what == "sheet":
		_held = sheet_at(p)
		_held_at = p
		_held_from = _held.position
		_dragging = false
		_last = _held
	elif what.begins_with("blank"):
		open_pick(int(what.substr(5)))
	elif what == "hand":
		hand_in()
	elif what == "ask":
		hint()
	elif what in ["solved", "unsolved"]:
		stamp(what)
	elif what == "again":
		if Time.get_ticks_msec() < _sure:
			_sure = 0
			start_over()
		else:
			_sure = Time.get_ticks_msec() + 3000
			_set_form()
	elif what == "":
		drop_all()


func _let_go() -> void:
	var it := _held
	_held = null
	if _dragging:
		_dragging = false
		it.moved = true
		if not it.big:
			_keep(it)
			it.go(it.home, it.rest, it.tilt, _secs(0.2))
	elif it.big:
		drop(it)
	else:
		lift(it)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or not is_visible_in_tree() or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return
	if covered.is_valid() and covered.call():
		return
	var key: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
	if key == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if event.echo:
			return
		if ending != null:
			ending.escape()
		elif not menu.is_empty():
			_close_pick()
		elif _name.has_focus():
			_name.release_focus()
		elif any_open():
			drop_all()
		else:
			leave()
	elif key in [KEY_SPACE, KEY_T] and not _name.has_focus() and ending == null:
		get_viewport().set_input_as_handled()
		if _last != null and _last.big and not busy:
			turn(_last)
