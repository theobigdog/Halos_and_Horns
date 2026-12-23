# Creative: the panel's rows for round corners and for cropping a side off (Dec 22; ground_outline.gd says what they do),
# and what the mouse needs to know about a piece whose outline is not its whole size.
extends RefCounted

const Outline = preload("res://scripts/ground_outline.gd")
const MapData = preload("res://scripts/map_data.gd")
const STEP := 5            # percent a notch of the slider
const CORNERS := [["NW", "back left"], ["NE", "back right"], ["SE", "front right"], ["SW", "front left"]]
const SIDES := [["N", "back (-z)"], ["E", "right (+x)"], ["S", "front (+z)"], ["W", "left (-x)"]]

var ed                     # the editor (editor.gd)
var slider: HSlider        # all four corners at once
var said: Label
var corner: Array[SpinBox] = []
var crop: Array[SpinBox] = []
var _rows: Array[Control] = []     # round, the four corners, crop
var pulling := false       # the slider is in the mouse's hand
var _sync := false


func build(editor, into: Control) -> void:
	ed = editor
	var l1 := HBoxContainer.new()
	ed._label(l1, "Round corners")
	slider = HSlider.new()
	slider.max_value = 100
	slider.step = STEP
	slider.custom_minimum_size.x = 120
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	slider.tooltip_text = "All four corners, from square to as round as they go: a square piece becomes a circle, a longer one an oval. What you walk on is rounded too."
	slider.value_changed.connect(func(v: float) -> void:
		if not _sync:
			ed.set_value(ed.selected, "round", int(v), "round-corners"))
	slider.drag_started.connect(func() -> void: pulling = true)
	slider.drag_ended.connect(func(_changed: bool) -> void:
		pulling = false
		ed._finish_pulled())
	l1.add_child(slider)
	said = ed._label(l1, "")
	into.add_child(l1)
	for i in 4:
		corner.append(_box(100.0, STEP, "The block's %s corner, 0 square to 100 round (the corners turn with the block)." % CORNERS[i][1], _corners_set))
		crop.append(_box(200.0, 0.05, "Cut this much off the block's %s side. The pattern, lines and wheel stops that are left stay where they are; a wheel stop the cut goes through is taken away." % SIDES[i][1], _crop_set))
	var each := Label.new()
	each.text = "Each (%)"
	var title := Label.new()
	title.text = "Crop (m)"
	var undo := Button.new()
	undo.text = "Uncrop"
	undo.focus_mode = Control.FOCUS_NONE
	undo.tooltip_text = "Put back everything that was cropped off"
	undo.pressed.connect(func() -> void: ed.set_value(ed.selected, "crop", [0, 0, 0, 0], "crop-off"))
	# (two by two, as they lie on a piece seen from above: four in a row made the whole panel wider)
	var l2 := _four(each, Control.new(), CORNERS, corner, [0, 1, 3, 2])
	var l3 := _four(title, undo, SIDES, crop, [0, 2, 3, 1])
	into.add_child(l2)
	into.add_child(l3)
	_rows = [l1, l2, l3]


func _four(first: Control, second: Control, names: Array, boxes: Array[SpinBox], order: Array) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 5
	for n in 4:
		if n % 2 == 0:
			g.add_child(first if n == 0 else second)
		ed._label(g, names[order[n]][0])
		g.add_child(boxes[order[n]])
	return g


func _box(most: float, step: float, tip: String, then: Callable) -> SpinBox:
	var s := SpinBox.new()
	s.max_value = most
	s.step = step
	s.custom_arrow_step = step
	s.tooltip_text = tip
	s.value_changed.connect(func(_v) -> void:
		if not _sync:
			then.call())
	return s


func _corners_set() -> void:
	ed.set_value(ed.selected, "round", corner.map(func(s: SpinBox) -> int: return int(s.value)), "round-each")


func _crop_set() -> void:
	ed.set_value(ed.selected, "crop", crop.map(func(s: SpinBox) -> float: return s.value), "crop")


func sync(p: Dictionary) -> void:
	var rounds := Outline.takes(p)
	var crops := Outline.takes_crop(p)
	_rows[0].visible = rounds
	_rows[1].visible = rounds
	_rows[2].visible = crops
	if not rounds:
		return
	_sync = true
	var c := Outline.corners(p)
	for i in 4:
		corner[i].value = roundi(c[i] * 100.0)
	slider.value = roundi((c[0] + c[1] + c[2] + c[3]) * 25.0)
	said.text = " " + words(p)
	if crops:
		var size := MapData.vec(p["size"])
		var k := Outline.crops(p, size)
		for i in 4:
			crop[i].max_value = maxf((size.z if i % 2 == 0 else size.x) - Outline.LEFT, 0.0)
			crop[i].value = k[i]
	_sync = false


static func words(p: Dictionary) -> String:
	var c := Outline.corners(p)
	var size := MapData.vec(p["size"])
	var lo := minf(minf(c[0], c[1]), minf(c[2], c[3]))
	var hi := maxf(maxf(c[0], c[1]), maxf(c[2], c[3]))
	if hi <= 0.0:
		return "Square"
	if lo < hi:
		return "Mixed"
	if lo >= 1.0:
		return "Circle" if absf(size.x - size.z) < 0.01 else "Oval"
	var r := Outline.reach(size, hi)
	return "%d%% (%s m)" % [roundi(hi * 100.0), String.num(maxf(r.x, r.y), 1)]


# ---- the mouse ----

# What is left of a slab, in its own x and z: its pull tabs stand round this.
static func edges(p: Dictionary) -> Rect2:
	var size := MapData.vec(p["size"])
	if not Outline.on(p):
		return Rect2(-size.x * 0.5, -size.z * 0.5, size.x, size.z)
	return Outline.bounds(Outline.plan_of(p, size).poly)


# How far the whole block goes on past the edge a tab pulls (`ai` 0 = x, 2 = z), and the shortest it may be along there.
static func beyond(p: Dictionary, ai: int, side: int) -> float:
	var r := edges(p)
	var size := MapData.vec(p["size"])
	if ai == 0:
		return size.x * 0.5 - r.end.x if side > 0 else r.position.x + size.x * 0.5
	return size.z * 0.5 - r.end.y if side > 0 else r.position.y + size.z * 0.5


static func least(p: Dictionary, ai: int) -> float:
	if not p.has("crop") or not Outline.takes_crop(p):
		return 0.0
	var k := Outline.crops(p, MapData.vec(p["size"]))
	return Outline.LEFT + (k[1] + k[3] if ai == 0 else k[0] + k[2])


# "Trim to walls" on a piece with an outline of its own: what is past the wall is cropped off, so a curve stays the curve it
# was. `lo`, `hi`: the corners it is cut back to, in its own space.
static func trimmed(p: Dictionary, lo: Vector3, hi: Vector3) -> Dictionary:
	var size := MapData.vec(p["size"])
	var k := Outline.crops(p, size)
	var want := [lo.z + size.z * 0.5, size.x * 0.5 - hi.x, size.z * 0.5 - hi.z, lo.x + size.x * 0.5]
	p["crop"] = range(4).map(func(i: int) -> float: return snappedf(maxf(k[i], ceilf(want[i] * 100.0 - 0.01) / 100.0), 0.01))
	return p
