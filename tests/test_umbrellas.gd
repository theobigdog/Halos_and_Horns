# Umbrellas of every kind open and shut with E (Dec 28): the ones in the hand (yard_props.gd, lost_props.gd), the beach parasol and the big one
# that hangs in the air (parasol_fold.gd). What stands on a big one when it folds comes down, a real prop, a practice bot who looks like
# one and a player who does all alike; it isn't solid till nobody is in it; and somebody who joins is told of it as of a door.
#   godot --headless --fixed-fps 60 -s res://tests/test_umbrellas.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const DoorLeaf = preload("res://scripts/door_leaf.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const Fold = preload("res://scripts/umbrella_fold.gd")

var main: Node
var player: Node
var failures := 0
var passes := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if cond:
		passes += 1
	else:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(20261228)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func brolly(x: float, z := 0.0) -> Node:
	return DoorLeaf.find(self, Vector3(x, 0, z))


func real(type_name: String, at: Vector3) -> Node3D:
	main._spawn_prop(type_name, at, Vector3.ZERO)
	return main.props[-1]


func bot(type_name: String, at: Vector3) -> Node3D:
	main._spawn_bot(type_name, at)
	var b: Node3D = main.demon_targets().back()
	b.quiet = true
	b.rotation.y = 0.0
	b._fidget_timer = 1000.0
	return b


func body_at(at: Vector3) -> void:
	player.unpossess()
	player.test_input = {}
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.global_position = at


func hide_as(type_name: String, at: Vector3) -> void:
	body_at(at)
	player.force_possess(type_name)
	player.visual_root.rotation.y = 0.0
	player.global_position = at


func foot(n: Node3D) -> float:   # (how high its lowest is)
	return n.global_position.y - (float(n.get_meta("ground_offset", PropLib.origin_height(str(n.get_meta("prop_type")), n.global_basis.orthonormalized()))) if n.has_meta("prop_type") else 0.0)


func _run() -> void:
	await frames(3)
	_in_the_hand()
	var pieces := [{"type": "demon_spawn", "pos": [0, 0.1, 20]}, {"type": "angel_spawn", "pos": [0, 0.1, -20]}]
	for x: float in [-6.0, 0.0, 6.0]:
		pieces.append({"type": "building", "kind": "beach_parasol", "look": int(x / 6.0) + 1, "pos": [x, 0, 0]})
		pieces.append({"type": "building", "kind": "lf_umbrella", "look": int(x / 6.0) + 1, "pos": [x, 0, -8]})
	pieces.append({"type": "building", "kind": "beach_parasol", "look": 3, "pos": [12, 0, 0], "size": [1.5, 1.5, 1.5]})
	main.load_map(MapData.clean({"name": "Umbrellas", "size": 34, "ceiling": 30, "random_props": 0, "pieces": pieces}))
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main._start_hunting()
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	await frames(3)
	check(DoorLeaf.all(self).size() == 7, "every big umbrella of the map can be worked (%d of 7)" % DoorLeaf.all(self).size())
	await _stood_on("beach_parasol", 0.0, 2.36)
	await _stood_on("lf_umbrella", -8.0, 2.08)
	await _solid_again()
	await _back_by_itself()
	await _for_a_joiner()
	await _with_e()
	print("%s: %d ok, %d failed" % ["ALL PASSED" if failures == 0 else "FAILED", passes, failures])
	quit(1 if failures else 0)


# Every umbrella there is does something, and what is drawn at rest is a plain mesh.
func _in_the_hand() -> void:
	var all := PropLib.type_names().filter(func(t: String) -> bool: return ("umbrella" in t or "parasol" in t) and not "#" in t and not "@" in t)
	check(all.size() >= 9 and all.all(func(t: String) -> bool: return PropAnims.can_animate(t) and PropAnims.has_state(t)), "all %d umbrellas among the props open and shut" % all.size())
	var big := HB.KINDS.keys().filter(func(k: String) -> bool: return "umbrella" in k or "parasol" in k)
	for k: String in big:
		var n := HB.make(k, 0)
		check(n.get_node_or_null("Fold") != null, "%s does too" % k)
		n.free()
	for t: String in all:
		var n := PropLib.make_visual(t)
		root.add_child(n)
		var was := _corners(n)
		PropAnims.press(n, t, 1)
		var an := n.get_node("PropAnim")
		an._toggle_to(0.5)
		var half := _corners(n)
		an._toggle_to(0.0)
		var shut := _corners(n)
		var box: Vector3 = shut[1]
		check(was[2] == 0 and half[2] > 0 and shut[2] == 0, "%s: a plain mesh open and shut, and one that bends between" % t)
		check(minf(box.x, minf(box.y, box.z)) < 0.55 and box.x * box.y * box.z < 0.35 * was[1].x * was[1].y * was[1].z, "...shut it is slim (%s, open %s)" % [box, was[1]])
		an._toggle_to(1.0)
		check(_corners(n) == was, "...and open again just as it was")
		n.free()


func _corners(n: Node3D) -> Array:   # [how many, its box, blend shapes]
	var many := 0
	var bends := 0
	var box := AABB()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		many += m.mesh.get_faces().size()
		bends += (m.mesh as ArrayMesh).get_blend_shape_count() if m.mesh is ArrayMesh else 0
		var b := n.global_transform.affine_inverse() * m.global_transform * m.mesh.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	return [many, box.size.snappedf(0.0001), bends]


# A crate, a barrel on each of three: a real one, a bot, a player.
func _stood_on(kind: String, z: float, top: float) -> void:
	for type: String in ["crate", "barrel", "books"]:
		var xs := [-6.0, 0.0, 6.0]
		var at := func(x: float) -> Vector3: return Vector3(x + (0.75 if type == "crate" else 0.45), top + 0.12, z)   # (clear of the pole, which stays solid: a crate over it leans on it and tips)
		var them := [real(type, at.call(xs[0]) + Vector3.UP * (PropLib.origin_height(type, Basis()))), bot(type, at.call(xs[1])), player]
		hide_as(type, at.call(xs[2]))
		main.bump(them[0], Vector3.ZERO, null)
		main.bump(them[1], Vector3.ZERO, null)
		await frames(90)
		var high := them.map(foot)
		check(high.all(func(y: float) -> bool: return y > top - 0.45), "%s: a %s stands on it, real or not (%s)" % [kind, type, high])
		for x: float in xs:
			brolly(x, z).set_open(true)
		await frames(1)
		check(xs.all(func(x: float) -> bool: return not brolly(x, z).solid and brolly(x, z).leaves[0][0].collision_layer == 0), "...it folds, and is nothing to stand on at once")
		var ways := [[], [], []]
		for i in 90:
			await physics_frame
			for j in 3:
				ways[j].append(foot(them[j]))
		var low := them.map(foot)
		check(low.all(func(y: float) -> bool: return y < 0.6), "...all three come down (%s)" % [low])
		var apart := [0.0, 0.0]
		for i in range(0, 90).filter(func(q: int) -> bool: return ways[0].slice(0, q + 1).min() > 0.4):   # (till the first of them is down. How deep each has sunk into the round of it is not what this is about)
			for j in 2:
				apart[j] = maxf(apart[j], absf((high[0] - ways[0][i]) - (high[j + 1] - ways[j + 1][i])))
		check(ways[0][10] > 0.4 and apart[0] < 0.02 and apart[1] < 0.05, "...as one: %.3f and %.3f m apart from the real one at most" % apart)
		for it in [them[0], them[1]]:
			it.free()
		player.unpossess()
		body_at(Vector3(0, 0.02, 14))
		for x: float in xs:
			brolly(x, z).set_open(false, true)
		await frames(5)
		check(xs.all(func(x: float) -> bool: return brolly(x, z).solid), "...up again, it is solid")


# Somebody in its way holds up only its being solid; nobody is pushed.
func _solid_again() -> void:
	var p: Node = brolly(0.0)
	p.set_open(true, true)
	var crate := real("crate", Vector3(0.5, 2.0 + PropLib.origin_height("crate", Basis()), 0))
	await frames(2)
	crate.global_position = Vector3(0.5, 2.0 + PropLib.origin_height("crate", Basis()), 0)
	p.set_open(false)
	await frames(100)
	crate.global_position = Vector3(0.5, 2.0 + PropLib.origin_height("crate", Basis()), 0)
	p._look_left = 0
	await frames(30)
	check(not p.open and not p.is_moving() and not p.solid, "it goes up round a crate that is in its way, and isn't solid yet")
	crate.global_position = Vector3(3, PropLib.origin_height("crate", Basis()), 5)
	await frames(30)
	check(p.solid, "...the crate is gone: solid")
	crate.free()
	body_at(Vector3(0.6, 0.02, 0.5))
	p.set_open(true)
	await frames(100)
	var was: Vector3 = player.global_position
	p.set_open(false)
	await frames(100)
	check(p.solid and player.global_position.distance_to(was) < 0.02, "somebody who stands under it isn't in its way, nor moved (%.3f)" % player.global_position.distance_to(was))
	body_at(Vector3(0.6, 2.5, 0.0))
	await frames(40)
	check(player.global_position.y > 2.1, "one stands on it (%.2f)" % player.global_position.y)
	p.set_open(true)
	await frames(60)
	check(player.global_position.y < 0.2, "...and falls when it folds (%.2f)" % player.global_position.y)
	p.set_open(false, true)
	var wide: Node = brolly(12.0)
	body_at(Vector3(12.0 + 1.6, 3.6, 0.0))
	await frames(40)
	check(player.global_position.y > 3.1, "a bigger one is solid as far as it is drawn (%.2f)" % player.global_position.y)
	wide.set_open(true)
	await frames(80)
	body_at(Vector3(12.0 + 1.6, 3.2, 0.0))
	wide.set_open(false)
	for i in 100:
		body_at(Vector3(12.0 + 1.6, 3.2, 0.0))
		await frames(1)
	check(not wide.solid, "...and waits as far out for somebody in its way")
	body_at(Vector3(0, 0.02, 14))
	await frames(20)
	check(wide.solid, "...till they are out")


func _back_by_itself() -> void:
	var big: Node = brolly(0.0, -8.0)
	var beach: Node = brolly(0.0)
	big.toggle()
	beach.toggle()
	await frames(int(60 * (big.swing() + big.comes_back)) - 20)
	check(big.open and beach.open, "both stay folded for a while")
	await frames(int(60 * big.swing()) + 60)
	check(not big.open and big.solid and big.mesh.mesh == big.stages[0], "the one in the air opens again by itself")
	check(beach.open and beach.mesh.mesh == beach.stages[1], "...the one on the beach stays as it was left")
	beach.toggle()
	await frames(100)
	big.set_open(true)   # (as a lever does)
	await frames(60 * 9)
	check(big.open, "held by a lever it doesn't")
	big.set_open(false, true)


func _for_a_joiner() -> void:
	brolly(6.0).set_open(true, true)
	var list := DoorLeaf.open_list(self)
	check(list == [Vector3(6, 0, 0)], "a joiner is told where the folded one stands, and nothing else (%s)" % [list])
	brolly(6.0).set_open(false, true)
	DoorLeaf.apply_list(self, list)
	var p: Node = brolly(6.0)
	check(p.open and not p.solid and p.mesh.mesh == p.stages[1] and brolly(0.0).solid, "...and theirs is folded, there at once")
	p.set_open(false, true)


func _with_e() -> void:
	body_at(Vector3(1.0, 0.02, 0.0))
	await frames(20)
	check(player._door_target() == brolly(0.0) and brolly(0.0).hint() == "close the umbrella", "beside its pole: it is the one E would work")
	check(player.try_door(), "E works it")
	await frames(100)
	check(brolly(0.0).open and brolly(0.0).hint() == "open the umbrella", "...it is folded")
	player.try_door()
	await frames(100)
	check(not brolly(0.0).open and brolly(0.0).solid, "...and up again")
	body_at(Vector3(3.0, 0.02, 1.5))
	player.rotation.y = PI
	await frames(20)
	check(player._door_target() == null, "between two of them: nothing")
