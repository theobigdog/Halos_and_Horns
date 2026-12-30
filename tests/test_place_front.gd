# A new piece shows its front to whoever places it (piece_fronts.gd, editor.gd _new_piece): from all four sides and in between, on the
# floor and on a wall, seen through the mouse as a builder has it. And what must not change: things without a front, pieces already on a
# map, copy and paste, Shift + wheel.
#   godot --headless -s res://tests/test_place_front.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Fronts = preload("res://scripts/piece_fronts.gd")

var main: Node
var ed
var failures := 0


func _initialize() -> void:
	seed(20261228)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func yaw_of(p: Dictionary) -> float:
	return float(p["rot"][1]) if p.has("rot") else 0.0


func front_of(p: Dictionary) -> Vector3:   # (+z is every model's front)
	return Basis.from_euler(MapData.rot_rad(p)) * Vector3.BACK


# The builder `far` away from `at` on the side `deg` (0: the south, +z), looking at it. Where on the screen it is.
func look(at: Vector3, deg: float, far := 4.0, up := 1.6) -> Vector2:
	ed.camera.position = at + Vector3(sin(deg_to_rad(deg)) * far, up, cos(deg_to_rad(deg)) * far)
	ed.camera.look_at(at)
	return ed.camera.unproject_position(at)


# Picked in the list, then clicked at that place on the screen: the piece, with where the see-through one stood just before.
func put(kind: String, at: Vector2) -> Dictionary:
	ed._arm(kind)
	var ghost: Dictionary = ed._new_piece(kind, ed._place_point(at) + Vector3.UP * ed.place_lift)
	ed._click(at)
	var p: Dictionary = ed.piece(ed.selected)
	check((MapData.vec(ghost["pos"]) - MapData.vec(p["pos"])).length() < 0.002 and absf(wrapf(yaw_of(ghost) - yaw_of(p), -180.0, 180.0)) < 0.02, "%s: the see-through one stood where it went" % kind)
	return p


func back_of(kind: String) -> float:   # (how far behind its middle, without the hair)
	var n: Node3D = ed._make_node(ed._new_piece(kind, Vector3.ZERO), -1)
	ed._boxes.erase(-1)
	var d := Fronts.depth_behind(n) - 0.002
	n.free()
	return d


func _run() -> void:
	await frames(5)
	main.open_editor()
	await frames(5)
	ed = main.editor
	# a long wall along x and one along z, both with a free side each way; and an old television from before all this
	var block := func(x: float, z: float, wide: float, deep: float, turn: float) -> Dictionary:
		return {"type": "block", "pos": [x, 2.0, z], "size": [wide, 4.0, deep], "color": "#a09080", "rot": [0, turn, 0]}
	var old := {"type": "prop", "prop": "tv_flat_stand", "pos": [-20.0, 0.0, 3.0]}
	ed.enter(MapData.clean({"name": "Fronts", "pieces": [block.call(0.0, -12.2, 12.0, 0.4, 0.0), block.call(14.3, 0.0, 0.4, 12.0, 0.0), block.call(-14.0, -14.0, 8.0, 0.4, 30.0), old]}))
	await frames(3)
	var kept := JSON.stringify(ed.map["pieces"])

	# the list and the palette: every word stands for something one can place, nothing is in both halves by mistake
	var kinds: Array = ed._palette_buttons.map(func(e): return str(e[4])).filter(func(k): return k != "")
	check(kinds.size() > 1000, "the palette has its pieces (%d)" % kinds.size())
	# (a checkout on Windows ends the lines of the script with \r\n: no word may keep the \r)
	check(Fronts._in("a_one b_*\r\nc_three d_*\r\n", "prop:c_three") and Fronts._in("a_one b_two\r\nc_three\r\n", "prop:b_two")
		and Fronts._in("a_one b_*\r\nc_three\r\n", "prop:b_four"), "the lists read the same with Windows line ends")
	for list: String in [Fronts.FRONT, Fronts.HANGS]:
		var lost := []
		for w: String in Fronts.words(list):
			if not kinds.any(func(k: String) -> bool: return Fronts._in(w, k)):
				lost.append(w)
		check(lost.is_empty(), "every word of the list is a piece in the palette %s" % [lost])
	var twice := kinds.filter(func(k: String) -> bool: return Fronts._in(Fronts.FRONT, k) and Fronts.hangs(k))
	check(twice.is_empty(), "nothing both stands and hangs %s" % [twice])
	var still := kinds.filter(func(k: String) -> bool: return Fronts.has(k) and not ed._new_piece(k, Vector3.ZERO)["type"] in ed.ROTATES)
	check(still.is_empty(), "all of them can be turned %s" % [still])
	# (each hung thing by its name or by its own rule in the game must be in the list of those that hang)
	var forgot := kinds.filter(func(k: String) -> bool: return ("mounted" in k or "_wall_" in k and "power" in k) and not Fronts.hangs(k))
	check(forgot.is_empty(), "every wall-mounted thing is known to hang %s" % [forgot])

	# on the floor, from all round: its front to the builder, at right angles
	for kind: String in ["prop:tv_flat_stand", "building:tn_ticket", "prop:furniture/couch", "building:cottage", "model:halloween/crypt", "building:sign_stop"]:
		for deg: float in [0.0, 90.0, 180.0, 270.0, 30.0, 118.0, 205.0, 300.0]:
			var p := put(kind, look(Vector3(0, 0, 3), deg))
			var to: Vector3 = (ed.camera.position - MapData.vec(p["pos"])) * Vector3(1, 0, 1)
			var f := front_of(p)
			check(f.dot(to.normalized()) > 0.6 and absf(wrapf(yaw_of(p), -45.0, 45.0)) < 0.01, "%s from %d degrees round: its front to the builder, square to the map (turned %d)" % [kind, roundi(deg), roundi(yaw_of(p))])
			ed.delete_selected()
	# straight down, the top of the screen to the west: whoever looks stands in the east
	ed.camera.position = Vector3(0, 9, 3)
	ed.camera.basis = Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0))
	check(front_of(put("prop:tv_flat_stand", ed.camera.unproject_position(Vector3(0, 0, 3)))).dot(Vector3.RIGHT) > 0.99, "seen from straight above: its front to the foot of the screen")
	ed.delete_selected()

	# on a wall, from both sides of it: its back on the wall, its front into the room, wherever the grid is
	var crooked := Basis(Vector3.UP, deg_to_rad(30.0)) * Vector3.BACK
	for kind: String in ["prop:tv_flat_mounted", "building:tn_board", "prop:clock_school_mounted", "building:tn_sign", "model:dungeon/torch_mounted", "building:hook_coat", "building:choir_doors", "building:mu_doors", "building:lf_doors", "model:furniture/shelf_A_big", "prop:painting"]:
		var deep := back_of(kind)
		for w: Array in [["the north wall", Vector3(1, 1.7, -12), Vector3.BACK], ["behind it", Vector3(1, 1.7, -12.4), Vector3.FORWARD], ["the east wall", Vector3(14.1, 1.7, 1), Vector3.LEFT],
				["behind that", Vector3(14.5, 1.7, 1), Vector3.RIGHT], ["a crooked wall", Vector3(-14, 1.7, -14) + crooked * 0.2, crooked]]:
			var n: Vector3 = w[2]
			for side: float in [-35.0, 0.0, 50.0]:
				var p := put(kind, look(w[1], rad_to_deg(atan2(n.x, n.z)) + side, 5.0, 0.2))
				var gap: float = (MapData.vec(p["pos"]) - (w[1] as Vector3)).dot(n) - deep
				check(front_of(p).dot(n) > 0.9999 and gap > 0.0 and gap < 0.006, "%s on %s, seen from %d degrees aside: its back on it (%.1f mm off)" % [kind, w[0], roundi(side), gap * 1000.0])
				ed.delete_selected()
	# ...and on the floor or in the air: to the builder, like the rest
	check(front_of(put("prop:tv_flat_mounted", look(Vector3(0, 0, 3), 180.0))).dot(Vector3.FORWARD) > 0.99, "a wall television put on the floor from the north looks north")
	ed.delete_selected()

	# Shift + wheel turns it on from there; the next kind starts out right again; the wall's own turn waits for the next wall
	var at := look(Vector3(0, 0, 3), 180.0)
	ed._arm("model:dungeon/wall")
	ed.wheel_turn(90.0)
	ed._arm("prop:tv_flat_stand")
	ed.wheel_turn(15.0)
	ed.wheel_turn(15.0)
	check(absf(wrapf(yaw_of(ed._new_piece("prop:tv_flat_stand", Vector3.ZERO)) - 210.0, -180.0, 180.0)) < 0.01, "two clicks of the wheel: 30 degrees on from facing the builder")
	ed._arm("prop:tv_flat_stand")
	check(absf(ed.place_yaw - 30.0) < 0.01, "the same kind again keeps the turn it was given")
	ed._arm("building:tn_ticket")
	check(ed.place_yaw == 0.0, "another kind starts out facing the builder")
	ed._arm("model:dungeon/wall")
	check(absf(ed.place_yaw - 90.0) < 0.01, "walls keep the turn they were left at")
	ed.place_yaw = 0.0

	# what has no front comes as it always did, whichever way one looks
	for kind: String in ["model:dungeon/wall", "prop:barrel", "building:oak", "ground:dirt", "block", "model:dungeon/floor_tile_large", "building:cabin_log_4", "prop:dungeon/table_medium", "building:sticker", "light"]:
		at = look(Vector3(0, 0, 3), 180.0)
		ed._arm(kind)
		var p: Dictionary = ed._new_piece(kind, ed._place_point(at))
		if kind != "building:sticker":
			check(not p.has("rot"), "%s: no turn of its own" % kind)
		ed.placing = ""
	check(JSON.stringify(ed.map["pieces"]) == kept, "the pieces that were on the map are as they were")

	# nothing of a sign is in the ground, whichever sign it is, and what is nothing solid in a game can still be clicked here (Sara, Dec 29)
	var low := func(i: int) -> float: return (MapData.vec(ed.piece(i)["pos"]) + ed._box_in(ed.nodes[i]).position).y
	var kept_n: int = ed.map["pieces"].size()
	for kind: String in ["building:tn_sign", "building:disco_ball", "building:power_pull_modern", "building:mu_label", "building:choir_runner", "building:pong_net"]:
		put(kind, look(Vector3(0, 0, 3), 0.0))
		check(absf(low.call(ed.selected)) < 0.01, "%s put on the floor stands on it (%.3f)" % [kind, low.call(ed.selected)])
		var i: int = ed.selected
		for lk in (15 if kind == "building:tn_sign" else 1):
			ed.select(i)
			if lk > 0:
				ed.set_value(i, "look", lk, "look")
			check(absf(low.call(i)) < 0.01, "%s, look %d: still on the floor (%.3f)" % [kind, lk, low.call(i)])
			ed.select(-1)
			await frames(2)
			var mid: Vector3 = ed.nodes[i].global_transform * ed._box_in(ed.nodes[i]).get_center()
			var on := look(mid, 0.0, 2.5, 1.0)
			ed._click(on)
			check(ed.selected == i, "%s, look %d: a click on it selects it" % [kind, lk])
			ed._end_drag(false)
		ed.select(i)
		ed.delete_selected()
	# a poster over a crate-high wall foot: pointed at 10 cm above the floor it goes no deeper than the floor; under a ceiling it hangs below
	var foot := put("building:tn_sign", look(Vector3(1, 0.1, -12), 0.0, 5.0, 0.2))
	check(low.call(ed.selected) > -0.01 and front_of(foot).dot(Vector3.BACK) > 0.999, "pointed at the foot of a wall: on the wall, down to the floor (%.3f)" % low.call(ed.selected))
	ed.set_value(ed.selected, "look", 1, "look")
	check(absf(low.call(ed.selected)) < 0.01, "...and with another picture too (%.3f)" % low.call(ed.selected))
	ed.delete_selected()
	var high := put("building:tn_sign", look(Vector3(1, 2.0, -12), 0.0, 5.0, 0.2))
	var was_y := float(high["pos"][1])
	ed.set_value(ed.selected, "look", 1, "look")
	check(absf(float(ed.piece(ed.selected)["pos"][1]) - was_y) < 0.001 and absf(was_y - 2.0) < 0.05, "one that hangs keeps its middle where it was pointed at (%.2f)" % was_y)
	# dragged across the floor by the mouse it goes on standing
	ed.delete_selected()
	put("building:tn_sign", look(Vector3(0, 0, 3), 0.0))
	check(absf(ed._rest_height(ed.piece(ed.selected)) - 0.329) < 0.03, "dragged over the floor it stands on its lower edge (%.3f)" % ed._rest_height(ed.piece(ed.selected)))
	ed.delete_selected()
	check(ed.map["pieces"].size() == kept_n, "and all of them are gone again")

	# copy and paste: turned the way the one copied is, whichever way one looks
	at = look(Vector3(0, 0, 3), 90.0)
	var a := put("prop:tv_flat_stand", at)
	var had := yaw_of(a)
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_D
	ev.keycode = KEY_D
	ev.ctrl_pressed = true
	ev.pressed = true
	ed._key(ev)
	at = look(Vector3(3, 0, 3), 180.0)
	ed._put_copy(ed._copy_target(at))
	check(absf(wrapf(yaw_of(ed.piece(ed.selected)) - had, -180.0, 180.0)) < 0.01 and absf(had - 90.0) < 0.01, "a copy is turned as the one it was made of (%d)" % roundi(had))

	print("%d failure(s)" % failures)
	quit(1 if failures > 0 else 0)
