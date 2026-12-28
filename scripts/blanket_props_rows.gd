# Creative's row for a blanket (blanket_props.gd): how it lies. editor.gd builds it with the rest of the piece's rows and asks it to
# show what the chosen piece has.
extends RefCounted

const Blankets = preload("res://scripts/blanket_props.gd")

var _ed: Object
var _row: HBoxContainer
var _pick: OptionButton


func build(editor: Object, inspector: Control) -> void:
	_ed = editor
	_row = HBoxContainer.new()
	_row.name = "BlanketLies"
	var l := Label.new()
	l.text = "Lies"
	_row.add_child(l)
	_pick = OptionButton.new()
	for n: String in Blankets.LIE_NAMES:
		_pick.add_item(n)
	_pick.focus_mode = Control.FOCUS_NONE
	_pick.tooltip_text = "Smoothed out flat, or with a few soft folds. Resize it as you like: it gets more pattern, not a bigger one"
	_pick.item_selected.connect(_lay)
	_row.add_child(_pick)
	_row.visible = false
	inspector.add_child(_row)


func _lay(i: int) -> void:
	if i >= Blankets.LIES.size():
		return
	if _ed.piece(_ed.selected).has("drape"):
		_ed.set_value(_ed.selected, "drape", null, "lie")      # (spread out again)
	_ed.set_value(_ed.selected, "lie", Blankets.LIES[i] if Blankets.LIES[i] != "" else null, "lie")


func sync(p: Dictionary) -> void:
	_row.visible = _is(p)
	if not _row.visible:
		return
	var hangs := p.has("drape")
	if hangs != (_pick.item_count > Blankets.LIES.size()):
		if hangs:
			_pick.add_item("Draped (Drop)")
		else:
			_pick.remove_item(Blankets.LIES.size())
	_pick.select(Blankets.LIES.size() if hangs else maxi(Blankets.LIES.find(Blankets.clean_lie(p.get("lie"))), 0))


static func _is(p: Dictionary) -> bool:
	return p.get("type") == "building" and Blankets.has(str(p.get("kind", "")))


# ---------------------------------------------------------------- Drop

const Drape = preload("res://scripts/blanket_props_drape.gd")
const NOT_UNDER := ["light", "effect", "portal", "water", "window", "spawn"]      # (what a cloth doesn't come to rest on)
const SMALL := 7.0         # m: things up to this big are felt by their own shape, bigger ones by their solids

var _busy := false


# The chosen blankets that may fall.
func chosen(editor: Object) -> Array:
	var out := []
	for i: int in [editor.selected] + editor.members:
		if i >= 0 and i < editor.map["pieces"].size() and not out.has(i) and _is(editor.piece(i)) and not editor.is_locked(i):
			out.append(i)
	return out


# Each falls once, on what is under it now, and stays as it came to lie.
func drop(editor: Object, ids: Array) -> void:
	if _busy or ids.is_empty():
		return
	_busy = true
	var tree: SceneTree = editor.get_tree()
	var slow := DisplayServer.get_name() != "headless"
	if slow:
		editor._say("Draping...", 30.0)
		await tree.process_frame
	var done := {}
	var loose := 0
	for i: int in ids:
		if i >= editor.nodes.size() or not is_instance_valid(editor.nodes[i]):
			continue
		var p: Dictionary = editor.piece(i)
		var n: Node3D = editor.nodes[i]
		var d: Vector2 = Blankets.cloth_size(Blankets._scale(p))
		var place := Transform3D(Basis(Vector3.UP, n.global_rotation.y), n.global_position)
		var under := _under(editor, place, d)
		loose += under[2]
		var f: Drape.Field = Drape.field(editor.get_tree().root.get_world_3d().direct_space_state, place, d, under[0], under[1])
		var at: PackedVector3Array = await Drape.fall(f, d, func() -> void: await tree.process_frame) if slow else await Drape.fall(f, d)
		var low := INF
		for q in at:
			low = minf(low, q.y)
		for k in at.size():
			at[k].y -= low
		if i < editor.map["pieces"].size() and is_instance_valid(n) and editor.nodes[i] == n:      # (not gone or changed meanwhile)
			done[i] = [Drape.pack(at, d), place.origin.y + low - Blankets.UNDER, rad_to_deg(place.basis.get_euler().y)]
	_busy = false
	if done.is_empty():
		return
	editor._begin_change("settle")
	for i: int in done:
		var p: Dictionary = editor.piece(i).duplicate(true)
		p["drape"] = done[i][0]
		p["pos"] = [p["pos"][0], snappedf(done[i][1], 0.001), p["pos"][2]]
		p["rot"] = [0.0, snappedf(done[i][2], 0.01), 0.0]
		editor.map["pieces"][i] = editor._cleaned_piece(p)
		editor._refresh_piece(i)
	editor._sync_inspector()
	editor._after_change()
	var words := "Draped (Ctrl+Z spreads it out again)"
	if loose > 0:
		words = "Draped. It stays like this in a round: tick \"Fixed in place\" for what is under it, or it can walk out and leave the cloth standing"
	editor._say(words, 6.0 if loose > 0 else 3.0)


# [the solids it doesn't rest on, the meshes it does, how many loose props there are among them]
func _under(editor: Object, place: Transform3D, d: Vector2) -> Array:
	var not_on: Array = editor._soft_bodies()
	var meshes := []
	var loose := 0
	var reach := d.length() * 0.5
	for i in mini(editor.nodes.size(), editor.map["pieces"].size()):
		if not is_instance_valid(editor.nodes[i]):
			continue
		var p: Dictionary = editor.piece(i)
		var n: Node3D = editor.nodes[i]
		var by_shape := false
		if not (_is(p) or p["type"] in NOT_UNDER):
			var box: AABB = editor._box_in(n)
			by_shape = p["type"] in ["prop", "model", "building"] and maxf(box.size.x, box.size.z) * maxf(n.scale.x, n.scale.z) < SMALL
			if by_shape and Vector2(n.global_position.x - place.origin.x, n.global_position.z - place.origin.z).length() < reach + SMALL:
				var its := n.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.mesh != null and m.is_visible_in_tree())
				if p["type"] == "prop" and p.get("fixed", false) != true and _over(its, place, d):
					loose += 1
				meshes.append_array(its)
		if by_shape or _is(p) or p["type"] in NOT_UNDER:
			for b: CollisionObject3D in n.find_children("*", "CollisionObject3D", true, false):
				not_on.append(b.get_rid())
		else:
			for b: CollisionObject3D in n.find_children("*", "CollisionObject3D", true, false):
				if b.has_meta("pick_only"):
					not_on.append(b.get_rid())
	return [not_on, meshes, loose]


func _over(its: Array, place: Transform3D, d: Vector2) -> bool:
	for m: MeshInstance3D in its:
		var b := (place.affine_inverse() * m.global_transform) * m.mesh.get_aabb()
		if b.end.x > -d.x * 0.5 and b.position.x < d.x * 0.5 and b.end.z > -d.y * 0.5 and b.position.z < d.y * 0.5 and b.end.y > -0.5 and b.position.y < Drape.REACH:
			return true
	return false
