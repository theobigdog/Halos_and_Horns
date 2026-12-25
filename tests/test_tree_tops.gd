# What you stand on up in a tree (tree_crowns.gd; Ted, Dec 24: "as a prop, I just kinda float on this tree here, where there is
# nothing actually supporting it"). Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_tree_tops.gd        (-- --table prints every tree's numbers)
# Sets a small prop down on every tree there is, on a grid, and asks how far the leaves are under it; a demon and a lantern walk,
# stand and jump up there; whoever ends up inside the leaves falls out of them; you still walk in under a tree.
extends SceneTree

const HB = preload("res://scripts/hollow_buildings.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const Models = preload("res://scripts/models.gd")
const Trees = preload("res://scripts/trees.gd")
const Graphics = preload("res://scripts/graphics.gd")
const Unstick = preload("res://scripts/unstick.gd")
const ORG := Vector3(300, 0, 300)   # (a floor of its own, well off the map)
const AIR := 0.45                   # m of nothing under a prop at rest that is still all right (between two shoots of leaves)
const LEAFY := ["b:oak", "b:birch", "b:maple", "b:park_round", "b:park_oval", "b:arborvitae", "b:swing_oak", "b:swing_oak_rope", "b:tree_of_life",
		"m:medieval/tree_single_B", "m:medieval/trees_B_large", "m:medieval/trees_B_medium", "m:medieval/trees_B_small", "g:border_trees"]
const PINES := ["m:halloween/tree_pine_green_large", "m:halloween/tree_pine_orange_medium", "m:halloween/tree_pine_yellow_small",
		"m:medieval/tree_single_A", "m:medieval/trees_A_large", "m:medieval/trees_A_medium", "m:medieval/trees_A_small"]

var main: Node
var player: CharacterBody3D
var failures := 0


func _initialize() -> void:
	seed(20261224)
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


func _make(k: String, look := 0) -> Node3D:
	var id := k.substr(2)
	var n: Node3D = HB.make(id, look) if k[0] == "b" else (Models.make_structure(id) if k[0] == "m" else GroundBlock.make(id, GroundBlock.DEFAULT_SIZES[id]))
	main.world_root.add_child(n)
	n.global_position = ORG
	return n


# The leaf clumps as they are drawn: [middle, reach], in the world.
func _leaves(n: Node3D, k: String) -> Array:
	var out := []
	if k == "g:border_trees":
		for s: Array in GroundBlock._build_edging("border_trees", GroundBlock.DEFAULT_SIZES["border_trees"], Color.WHITE, 2)[-1][1]:
			out.append([ORG + (s[0] as Vector3), s[1]])
		return out
	for m in n.find_children("*", "MultiMeshInstance3D", true, false):
		if m.has_meta("crown"):
			for s: Array in m.get_meta("crown"):
				out.append([(m as Node3D).global_transform * (s[0] as Vector3), float(s[1]) * float(m.get_meta("crown_reach", 1.0))])
	return out


# Every spot a small prop comes to rest on the leaves: [where, how much air is under it].
func _landings(n: Node3D, k: String) -> Array:
	var leaves := _leaves(n, k)
	var small := CylinderShape3D.new()
	small.radius = 0.16
	small.height = 0.6
	var space := root.world_3d.direct_space_state
	var box := AABB(ORG, Vector3.ZERO)
	for s: Array in leaves:
		box = box.expand((s[0] as Vector3) + Vector3.ONE * float(s[1])).expand((s[0] as Vector3) - Vector3.ONE * float(s[1]))
	var out := []
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = small
	q.collision_mask = 1
	q.margin = 0.0
	var x := box.position.x
	while x < box.end.x:
		var z := box.position.z
		while z < box.end.z:
			var from := Vector3(x, box.end.y + 1.0, z)
			z += 0.3
			q.transform = Transform3D(Basis(), from)
			q.motion = Vector3.DOWN * (from.y - 0.4)
			var r := space.cast_motion(q)
			if r[1] >= 1.0:
				continue
			q.transform.origin = from + q.motion * r[1]
			var on := space.get_rest_info(q)
			if on.is_empty() or (on["normal"] as Vector3).y < 0.643:     # (too steep to rest on: 50 degrees)
				continue
			var body := instance_from_id(on["collider_id"]) as CollisionObject3D
			if body == null or (body.shape_owner_get_owner(body.shape_find_owner(on["shape"])) as Node).name != "Crown":
				continue
			var feet: float = (from + q.motion * r[0]).y - 0.3
			var top := -INF
			for s: Array in leaves:
				var c: Vector3 = s[0]
				var d := maxf(Vector2(c.x - from.x, c.z - from.z).length() - 0.3, 0.0)   # (right beside it will do)
				if d < float(s[1]):
					top = maxf(top, c.y + sqrt(float(s[1]) * float(s[1]) - d * d))
			out.append([Vector3(from.x, feet, from.z), feet - top if top > -INF else feet])
		x += 0.3
	return out




func _run() -> void:
	await frames(5)
	main.start_practice()
	main.role = "demon"
	main.start_round()
	main.rescue_off = true
	player = main.player
	await frames(5)
	var floor_ := StaticBody3D.new()
	var fs := CollisionShape3D.new()
	fs.shape = BoxShape3D.new()
	(fs.shape as BoxShape3D).size = Vector3(80, 1, 80)
	floor_.add_child(fs)
	main.world_root.add_child(floor_)
	floor_.global_position = ORG - Vector3(0, 0.5, 0)
	await frames(3)

	# ---- nobody stands on air ----
	var airy := []
	var none := []
	var built := 0
	for k: String in LEAFY:
		for look: int in ([0, 3] if k[0] == "b" and k.substr(2) in ["oak", "birch", "maple", "park_round", "park_oval", "swing_oak"] else [0]):
			var n := _make(k, look)
			await frames(2)
			var all := _landings(n, k)
			var over := all.filter(func(a: Array) -> bool: return a[1] > AIR)
			var most := 0.0
			for a: Array in all:
				most = maxf(most, a[1])
			if "--table" in OS.get_cmdline_user_args():
				print("TABLE %-28s look %d: %4d spots, %3d with more than %.2f m of air, the most %.2f" % [k, look, all.size(), over.size(), AIR, most])
			if all.size() < (3 if k == "b:arborvitae" else 12):
				none.append("%s look %d: %d" % [k, look, all.size()])
			if over.size() > all.size() * 0.03:
				airy.append("%s look %d: %d of %d, up to %.2f m" % [k, look, over.size(), all.size(), most])
			built += 1
			n.queue_free()
			await frames(2)
	check(none.is_empty(), "you can land on the leaves of all %d of them (%s)" % [built, ", ".join(none)])
	check(airy.is_empty(), "...and there are leaves under you wherever you come to rest (%s)" % ", ".join(airy))

	# ---- a pine's boughs are what stops you, with a perch in the top ----
	var bad := []
	for k: String in PINES:
		var n := _make(k)
		await frames(2)
		var best := 0.0
		var tall: float = Models.size(k.substr(2)).y
		var size: Vector3 = Models.size(k.substr(2))
		for i in 40:
			for j in 40:
				var at := ORG + Vector3((i / 39.0 - 0.5) * size.x, 0, (j / 39.0 - 0.5) * size.z)
				var hit := root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * (tall + 2.0), at - Vector3.UP, 1))
				if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.9:
					best = maxf(best, hit["position"].y)
		if best < tall * (0.6 if "trees" in k else 0.85) or not n.find_children("Crown", "CollisionShape3D", true, false).is_empty():
			bad.append("%s: %.1f of %.1f m" % [k, best, tall])
		n.queue_free()
		await frames(2)
	check(bad.is_empty(), "a pine holds you in its topmost boughs and nowhere over them (%s)" % ", ".join(bad))

	# ---- nobody hides in the tree line: whoever fits on its wall stands under the open sky ----
	var line := _make("g:border_trees")
	await frames(2)
	var line_size: Vector3 = GroundBlock.DEFAULT_SIZES["border_trees"]
	var space := root.world_3d.direct_space_state
	var fit := PhysicsShapeQueryParameters3D.new()
	fit.shape = CapsuleShape3D.new()
	(fit.shape as CapsuleShape3D).radius = 0.3
	(fit.shape as CapsuleShape3D).height = 1.4
	fit.collision_mask = 1
	var hollow := 0
	var open := 0
	for i in int(line_size.x / 0.2):
		for j in int(line_size.z / 0.2):
			for y: float in [2.6, 3.4, 4.2, 5.0]:
				var at := ORG + Vector3(-line_size.x * 0.5 + i * 0.2, y, -line_size.z * 0.5 + j * 0.2)
				fit.transform = Transform3D(Basis(), at + Vector3.UP * 0.7)
				if space.intersect_shape(fit, 1).is_empty():
					var over := 0          # (one skin over it: it is inside the solid, where nobody gets. Two: it stands under some leaves)
					var from := at + Vector3.UP * 0.7
					while over < 9:
						var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, at + Vector3.UP * 30.0, 1))
						if hit.is_empty():
							break
						over += 1
						from = hit["position"] + Vector3.UP * 0.01
					if over == 0:
						open += 1
					elif over > 1:
						hollow += 1
	check(hollow == 0, "there is no hollow in the tree line's leaves to hide in (%d places, %d in the open)" % [hollow, open])
	line.queue_free()
	await frames(2)

	# ---- the same on every graphics setting ----
	var was: int = Graphics.quality
	var solids := []
	for q: int in [0, 2]:
		Graphics.quality = q
		for script: String in ["classic_props", "trees", "swing_oak", "tree_of_life", "finish2_b19", "refined_models"]:
			var s: GDScript = load("res://scripts/%s.gd" % script)
			if "_cache" in s:
				s._cache.clear()
		load("res://scripts/tree_crowns.gd")._made.clear()
		GroundBlock._edge_cache.clear()
		var one := {}
		for k: String in LEAFY:
			for look: int in ([0, 3] if k == "b:oak" else [0]):
				var n := _make(k, look)
				for c: CollisionShape3D in n.find_children("Crown", "CollisionShape3D", true, false):
					one["%s %d" % [k, look]] = hash((c.shape as ConcavePolygonShape3D).get_faces())
				n.free()
		solids.append(one)
	Graphics.quality = was
	check(solids[0].size() == LEAFY.size() + 1 and solids[0] == solids[1], "the leaves are as solid on Low as on High (%d trees)" % solids[0].size())

	# ---- walking, standing and jumping up there ----
	for who: Array in [["a demon", ""], ["a standing lantern", "halloween/lantern_standing"]]:
		var stuck := []
		var slid := []
		var low := []
		for k: String in ["b:oak", "b:maple", "b:swing_oak", "b:tree_of_life", "m:medieval/trees_B_large", "g:border_trees"]:
			var n := _make(k)
			await frames(2)
			var spots := _landings(n, k)
			spots.sort_custom(func(a, b): return (a[0] as Vector3).y > (b[0] as Vector3).y)
			_role(who[1])
			# from the top and from two places lower down, off in eight directions
			for part: float in [0.0, 0.35, 0.7]:
				var at: Vector3 = spots[int(part * (spots.size() - 1))][0]
				await _put(at)
				if part == 0.0:
					var y0 := player.global_position.y
					await frames(60)
					if not player.is_on_floor() or absf(player.global_position.y - y0) > 0.1:
						slid.append("%s %.2f m" % [k, player.global_position.y - y0])
					player.test_input = {"dir": Vector2.ZERO, "jump": true}
					var peak := y0
					for i in 40:
						await frames(1)
						peak = maxf(peak, player.global_position.y)
					if peak - y0 < 0.5:
						low.append("%s %.2f m" % [k, peak - y0])
				var ways := 0
				for dir in 8:
					await _put(at)
					var from := player.global_position
					for i in 100:
						player.frozen = false
						player.pivot.rotation.y = wrapf(TAU * dir / 8.0 - player.rotation.y, -PI, PI)
						player.test_input = {"dir": Vector2(0, -1)}
						await frames(1)
					var went := player.global_position - from
					if Vector2(went.x, went.z).length() > 1.5 or went.y < -1.0:
						ways += 1
				if ways < 5:      # (a clump rising beside you, or a limb, may stop you on the other sides)
					stuck.append("%s at %s: %d of 8 ways" % [k, (at - ORG).snappedf(0.1), ways])
			n.queue_free()
			await frames(2)
		check(slid.is_empty(), "%s stands still on top of a tree (%s)" % [who[0], ", ".join(slid)])
		check(low.is_empty(), "...jumps up there (%s)" % ", ".join(low))
		check(stuck.is_empty(), "...and gets away from wherever it stands (%s)" % ", ".join(stuck))

	# ---- in the leaves, and under them ----
	_role("")
	var held := []
	var tried := 0
	var helped := 0
	for k: String in ["b:oak", "b:swing_oak", "b:birch", "b:maple", "m:medieval/tree_single_B", "m:medieval/trees_B_large", "g:border_trees"]:
		var n := _make(k)
		await frames(2)
		var inside: Array = _leaves(n, k).filter(func(s: Array) -> bool: return Vector2(s[0].x - ORG.x, s[0].z - ORG.z).length() > 1.4 and s[0].y > 3.6)
		for i in range(0, inside.size(), maxi(1, inside.size() / 6)):
			player.test_input = {}
			player.global_position = (inside[i][0] as Vector3) - Vector3(0, 0.75, 0)
			player.velocity = Vector3.ZERO
			await frames(150)
			# (the game's own help, main._tick_trapped and _tick_wedged, waits by the clock on the wall, and a test's time runs faster:
			# asked for here the same way)
			tried += 1
			var to = _way_out()
			for help in 3:        # (it looks again every few seconds: in a big grove's crown the first way out can be a spot in the same crown)
				if not to is Vector3:
					break
				helped = maxi(helped, help + 1)
				player.global_position = to
				player.velocity = Vector3.ZERO
				await frames(60)
				to = _way_out()
			if not to is bool:
				held.append("%s %s, now at %s: %s" % [k, ((inside[i][0] as Vector3) - ORG).snappedf(0.1), (player.global_position - ORG).snappedf(0.1), to])
		if k == "b:oak":
			player.global_position = ORG + Vector3(0, 0.05, 6.0)
			player.velocity = Vector3.ZERO
			for i in 120:
				player.frozen = false
				player.pivot.rotation.y = wrapf(-player.rotation.y, -PI, PI)
				player.test_input = {"dir": Vector2(0, -1)}
				await frames(1)
			check(player.global_position.z - ORG.z < 1.2, "you walk in under an oak, up to its trunk (%.1f m from its middle)" % (player.global_position.z - ORG.z))
		n.queue_free()
		await frames(2)
	check(tried > 20 and held.is_empty(), "whoever ends up inside the leaves is found and helped out (%d tries, %d helps at most: %s)" % [tried, helped, ", ".join(held)])

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


# true: it stands free. A place: where the game would move it. "held": neither.
func _way_out():
	var world: World3D = player.get_world_3d()
	var pos: Vector3 = player.global_position
	var body: Array = Unstick.body_of(player.shape_node, pos, player._form_height)
	var to = null
	if Unstick.how_trapped(world.direct_space_state, body[0], body[1], pos, body[2], [player.get_rid()]) != Unstick.FREE:
		to = Unstick.way_out(world.direct_space_state, body[0], body[1], pos, [player.get_rid()])
	elif player.is_on_floor():
		return true
	elif Unstick.wedged(world, body[0], body[1], pos, [player.get_rid()]):
		to = Unstick.pull_free(world, body[0], body[1], pos, [player.get_rid()])
	return to if to != null else "held"


func _role(form: String) -> void:
	if player.possessed_type != "":
		player.unpossess()
	player.frozen = false
	if form != "":
		player.global_position = ORG + Vector3(0, 30, 0)
		player.force_possess(form)


func _put(at: Vector3) -> void:
	player.test_input = {}
	player.global_position = at + Vector3(0, 0.15, 0)
	player.velocity = Vector3.ZERO
	player.frozen = false
	await frames(25)
