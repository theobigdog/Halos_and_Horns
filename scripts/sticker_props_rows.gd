# Creative's rows for a sticker (sticker_props.gd): its words and its picture. And how it goes onto things: flat on what the mouse is
# on, whatever way that faces, by what one sees of it (a prop's solid is a plain box, which would leave it hanging in the air).
extends RefCounted

const Stickers = preload("res://scripts/sticker_props.gd")
const KIND := "building:sticker"

var turn := Basis()        # how the last one found sat
var _ed: Object
var _row: HBoxContainer
var _edit: LineEdit
var _pick: OptionButton


func build(editor: Object, inspector: Control) -> void:
	_ed = editor
	_row = HBoxContainer.new()
	_row.name = "StickerWords"
	var l := Label.new()
	l.text = "Says"
	_row.add_child(l)
	var most: int = load("res://scripts/town_fronts.gd").SIGN_MAX
	_edit = LineEdit.new()
	_edit.max_length = most
	_edit.placeholder_text = "(nothing)"
	_edit.tooltip_text = "What it says: up to %d letters, as large as fits. | starts a new line. Empty: nothing" % most
	_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit.text_submitted.connect(func(_t: String) -> void: _done())
	_edit.focus_exited.connect(_done)
	_row.add_child(_edit)
	_pick = OptionButton.new()
	for n: String in Stickers.STAMP_NAMES:
		_pick.add_item(n)
	_pick.focus_mode = Control.FOCUS_NONE
	_pick.tooltip_text = "A small picture, by itself (empty the words) or beside them"
	_pick.item_selected.connect(func(i: int) -> void: _ed.set_value(_ed.selected, "stamp", Stickers.STAMPS[i] if i > 0 else null))
	_row.add_child(_pick)
	_row.visible = false
	inspector.add_child(_row)


func _done() -> void:
	if _ed.selected < 0 or _ed.selected >= _ed.map["pieces"].size():
		return
	var p: Dictionary = _ed.piece(_ed.selected)
	if not is_one(p):
		return
	var t: String = Stickers._clean_words(_edit.text)
	if t != Stickers.words_of(p):
		_ed.set_value(_ed.selected, "sign", t, "sign")
	_edit.release_focus()


func sync(p: Dictionary) -> void:
	_row.visible = is_one(p)
	if not _row.visible:
		return
	if not _edit.has_focus():
		_edit.text = Stickers.words_of(p)
	_pick.select(maxi(Stickers.STAMPS.find(str(p.get("stamp", ""))), 0))


static func is_one(p: Dictionary) -> bool:
	return p.get("type") == "building" and Stickers.has(str(p.get("kind", "")))


# ---------------------------------------------------------------- where it sticks

# The place on what one sees under the mouse; `turn` is then how it sits there. `not_on`: the piece in hand.
func spot(editor: Object, from: Vector3, dir: Vector3, not_on := -1) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 500.0)
	q.collision_mask = 1
	var skip: Array = []
	var space: PhysicsDirectSpaceState3D = editor.get_tree().root.get_world_3d().direct_space_state
	var first := {}
	var near := INF
	var got := {}
	for _i in 8:
		q.exclude = skip
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		skip.append(hit["rid"])
		var n: Node = hit["collider"]
		if n.has_meta("soft"):
			continue
		while n != null and not n.has_meta("piece_index"):
			n = n.get_parent()
		if n != null and not_on >= 0 and int(n.get_meta("piece_index")) == not_on:
			continue
		if from.distance_to(hit["position"]) > near:
			break               # (what one sees is in front of this)
		if n == null:           # (the ground itself, a wall round the map)
			if got.is_empty() and first.is_empty():
				first = hit
			break
		if first.is_empty():
			first = hit
		var seen := _seen(n, from, dir)
		if not seen.is_empty() and seen["far"] < near:
			near = seen["far"]
			got = seen
	if got.is_empty():
		got = first
	if got.is_empty():
		var g = Plane(Vector3.UP, 0.0).intersects_ray(from, dir)
		turn = facing(Vector3.UP, dir)
		return g if g != null else from + dir * 5.0
	turn = facing(got["normal"], dir)
	return got["position"]


static func _seen(n: Node, from: Vector3, dir: Vector3) -> Dictionary:
	var out := {}
	var near := INF
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var back := m.global_transform.affine_inverse()
		var a := back * from
		var b := back * (from + dir * 500.0)
		if not m.mesh.get_aabb().grow(0.01).intersects_segment(a, b):
			continue
		var t: TriangleMesh = m.mesh.generate_triangle_mesh()
		if t == null:
			continue
		var hit := t.intersect_segment(a, b)
		if hit.is_empty():
			continue
		var at: Vector3 = m.global_transform * (hit["position"] as Vector3)
		var far := from.distance_to(at)
		if far < near:
			near = far
			var nn := (m.global_transform.basis.inverse().transposed() * (hit["normal"] as Vector3)).normalized()
			out = {"position": at, "normal": nn if nn.dot(dir) < 0.0 else -nn, "far": far}
	return out


# Its face along the normal, the right way up; on a floor or a table top, to be read from where the builder looks.
static func facing(normal: Vector3, dir: Vector3) -> Basis:
	var up := Vector3.UP if absf(normal.y) < 0.86 else Vector3(dir.x, 0, dir.z)
	if up.length() < 0.05:
		up = Vector3.FORWARD
	if normal.y < -0.86:
		up = -up
	up = (up - normal * up.dot(normal)).normalized()
	return Basis(up.cross(normal), up, normal).orthonormalized()


# How the piece is written down, turned by `yaw` degrees on its surface.
func rot(yaw := 0.0) -> Array:
	var e := (turn * Basis(Vector3.BACK, deg_to_rad(yaw))).get_euler()
	return [snappedf(rad_to_deg(e.x), 0.01), snappedf(rad_to_deg(e.y), 0.01), snappedf(rad_to_deg(e.z), 0.01)]


# One being dragged by the mouse: along the surfaces, sitting flat on each.
func slide(editor: Object, i: int, from: Vector3, dir: Vector3) -> void:
	var at := spot(editor, from, dir, i)
	if not at.is_finite() or at.distance_to(from) > 250.0:
		return
	var p: Dictionary = editor.piece(i)
	p["pos"] = [snappedf(at.x, 0.001), snappedf(at.y, 0.001), snappedf(at.z, 0.001)]
	p["rot"] = rot(editor.place_yaw)
	(editor.nodes[i] as Node3D).position = at
	(editor.nodes[i] as Node3D).rotation = load("res://scripts/map_data.gd").rot_rad(p)
