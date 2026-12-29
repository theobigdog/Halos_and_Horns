# One paper on the desk of Box 27 (box27_screen.gd): it lies there small and crooked, or open and straight; it can be turned over.
# Its place (`position`, the middle), `s` (how big) and `tilt` are the desk's. The page itself is drawn once for each size it is
# shown at, in a little viewport of its own, so the letters are sharp however big it gets and a crooked edge stays smooth.
extends Node2D

const Page = preload("res://scripts/box27_page.gd")
const RIM := 3.0                 # kept clear round a page in its picture

var id := ""
var faces := []                  # box27_page.gd lay(): front, and perhaps back
var side := 0
var w := 0.0
var tilt := 0.0                  # (degrees) how crooked it lies
var s := 0.3
var rest := 0.3                  # how big when it lies there, and how big when it is open
var open_s := 1.0
var big := false
var moved := false               # by hand, since it was opened
var own := false                 # lies where the player put it
var home := Vector2.ZERO
var fresh := true                # never read yet: it glows
var flat := false                # no shadow (a label, a stamp)
var hot := false:
	set(v):
		if v != hot:
			hot = v
			_body.self_modulate = Color(1.05, 1.05, 1.05) if v and not big else Color.WHITE
var dots := 1.0                  # the screen's dots for one desk unit
var _shown := -1.0
var _view: SubViewport
var _face: Face
var _body: Node2D
var _going: Tween
var _turning: Tween


class Face extends Control:
	var laid := {}
	var extra := Callable()
	func _draw() -> void:
		draw_set_transform_matrix(Transform2D.IDENTITY)
		if not laid.is_empty():
			Page.paint(self, laid, Page.U)
		if extra.is_valid():
			extra.call(self)


# front, back: laid pages (back may be {}). extra(canvas_item, side): drawn on top of the words, at Page.U.
static func make(called: String, front: Dictionary, back := {}, extra := Callable()) -> Node2D:
	var n := new()
	n.id = called
	n.w = front["w"]
	n.faces = [front] if back.is_empty() else [front, back]
	n._view = SubViewport.new()
	n._view.transparent_bg = true
	n._view.disable_3d = true
	n._view.gui_disable_input = true
	n._view.msaa_2d = Viewport.MSAA_4X
	n._view.size_2d_override_stretch = true
	n._view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	n.add_child(n._view)
	n._face = Face.new()
	n._face.laid = front
	n._face.position = Vector2(RIM, RIM) * Page.U
	n._face.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	n._face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if extra.is_valid():
		n._face.extra = func(on): extra.call(on, n.side)
	n._view.add_child(n._face)
	n._body = Node2D.new()
	n._body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	n._body.material = m
	n._body.draw.connect(n._draw_body)
	n.add_child(n._body)
	return n


func h() -> float:
	return faces[side]["h"]


func half() -> Vector2:
	return Vector2(w, h()) * s * 0.5


func two_sided() -> bool:
	return faces.size() > 1


# Its page drawn for this size on the screen (and twice as fine when it is small: letters that small would crumble).
func sharpen(for_s := -1.0) -> void:
	var k := (for_s if for_s > 0.0 else s) * dots
	if k < 0.75:
		k *= 2.0
	k = clampf(k, 0.1, 4.0)
	var whole := Vector2(w, h()) + Vector2(RIM, RIM) * 2.0
	_view.size_2d_override = Vector2i((whole * Page.U).ceil())
	_view.size = Vector2i((whole * k).ceil()).clampi(2, 8192)
	_face.size = Vector2(w, h()) * Page.U
	_face.laid = faces[side]
	_face.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_shown = k
	_body.queue_redraw()
	queue_redraw()


# The words on it have changed.
func redo(front: Dictionary) -> void:
	faces[0] = front
	sharpen()


func _draw_body() -> void:
	var whole := Vector2(w, h()) + Vector2(RIM, RIM) * 2.0
	_body.draw_texture_rect(_view.get_texture(), Rect2(-whole * 0.5, whole), false)


static var _soft := {}


static func shadow(size: float, down: float, dark: float, color := Color(0.12, 0.06, 0.0)) -> StyleBoxFlat:
	var key := "%.1f %.1f %.2f %s" % [size, down, dark, color]
	if not _soft.has(key):
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(color, dark)
		sb.shadow_color = Color(color, dark)
		sb.shadow_size = ceili(size)
		sb.shadow_offset = Vector2(0, down)
		_soft[key] = sb
	return _soft[key]


func _draw() -> void:
	if flat:
		return
	var r := Rect2(-Vector2(w, h()) * 0.5, Vector2(w, h())).grow(-1.0)
	if fresh and not big:
		draw_style_box(shadow(34.0, 0.0, 0.34, Color(1.0, 0.9, 0.55)), r.grow(4.0))
	if big:
		draw_style_box(shadow(34.0, 20.0, 0.24), r)
	else:
		draw_style_box(shadow(11.0, 5.0, 0.34), r)


# Over to a place, a size and a tilt.
func go(to: Vector2, to_s: float, to_tilt: float, secs := 0.42) -> void:
	if _going != null:
		_going.kill()
	if absf(to_s * dots * (2.0 if to_s * dots < 0.75 else 1.0) - _shown) > 0.01:
		sharpen(to_s)
	s = to_s
	queue_redraw()
	if secs <= 0.0 or not is_inside_tree():
		position = to
		scale = Vector2(to_s, to_s)
		rotation_degrees = to_tilt
		return
	_going = create_tween().set_parallel().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_going.tween_property(self, "position", to, secs)
	_going.tween_property(self, "scale", Vector2(to_s, to_s), secs)
	_going.tween_property(self, "rotation_degrees", to_tilt, secs)


func going() -> bool:
	return _going != null and _going.is_running()


# To its other side. `half_way`: called as it stands on its edge, with the other side already there.
func turn(half_way := Callable()) -> bool:
	if not two_sided() or _turning != null and _turning.is_running():
		return false
	_turning = create_tween()
	_turning.tween_property(self, "skewed", 0.0, 0.16).from(1.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	_turning.tween_callback(func():
		side = 1 - side
		if half_way.is_valid():
			half_way.call()
		sharpen())
	_turning.tween_interval(0.02)
	_turning.tween_property(self, "skewed", 1.0, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	return true


var skewed := 1.0:               # (how wide it looks while it turns)
	set(v):
		skewed = v
		_body.scale.x = maxf(v, 0.001)


# A point of the desk on the paper, from its top left corner.
func on_page(p: Vector2) -> Vector2:
	return (p - position).rotated(-rotation) / maxf(scale.x, 0.001) + Vector2(w, h()) * 0.5


func has(p: Vector2) -> bool:
	return Rect2(0, 0, w, h()).has_point(on_page(p))
