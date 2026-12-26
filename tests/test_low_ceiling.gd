# Under a floor: on a stack of crates in the walk-in Tavern's taproom the body, the way it is drawn and the camera all
# stay below the room upstairs (Ted, Dec 20: "my head poked out through the floor of the 2nd story, and if I jumped,
# most of my body would pop up"); a prop under a table keeps its view from above the table.
#   godot --headless --fixed-fps 60 -s res://tests/test_low_ceiling.gd
extends SceneTree

const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const Characters = preload("res://scripts/characters.gd")
const PropLib = preload("res://scripts/prop_library.gd")

const UP := 30.0          # the Tavern stands this high (clear of the map)
const UNDER := 3.64       # the underside of the boards over the taproom...
const TOP := 3.70         # ...and the floor upstairs

var main: Node
var failures := 0


func _initialize() -> void:
	seed(20261220)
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


func box(c: Vector3, s: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = s
	b.add_child(cs)
	main.world_root.add_child(b)
	b.global_position = c
	return b


# In a low room (Dec 25: "a problem with being up against a ceiling, and no longer being able to select props to change
# into while up there"): against its walls and in its corners, as something tall, tiny or thin, looking every way there is,
# as the view swings round and as the form changes, the camera is never outside it, nor in its walls, floor or ceiling. And
# a prop right beside us can always be picked. The room's own walls end at its ceiling, as a house's do.
func _low_room(p: Node) -> void:
	var at: Vector3 = main.DEMON_SPAWN + Vector3(60, 80, 0)
	const W := 2.6       # half as wide as it is inside
	for tall: float in [2.4, 1.9]:
		var made := [box(at + Vector3(0, -0.1, 0), Vector3(W * 2 + 0.4, 0.2, W * 2 + 0.4)), box(at + Vector3(0, tall + 0.1, 0), Vector3(W * 2 + 0.4, 0.2, W * 2 + 0.4))]
		for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			made.append(box(at + d * (W + 0.1) + Vector3.UP * tall * 0.5, Vector3(0.2 if d.x != 0.0 else W * 2 + 0.4, tall, 0.2 if d.z != 0.0 else W * 2 + 0.4)))
		await frames(2)
		for t: String in ["lamp", "apple", "furniture/pictureframe_standing_A", "crate", "halloween/gravestone", ""]:
			if t != "" and PropLib.height(t) > tall:
				continue
			var half: Vector2 = Vector2(PropLib.dims(t).x, PropLib.dims(t).z) * 0.5 if t != "" else Vector2(0.4, 0.4)
			var out := 0
			var worst := ""
			var unpicked := []
			for spot: Vector2 in [Vector2(0, 1), Vector2(1, 1), Vector2(-1, 0), Vector2(0, 0)]:   # (against the back wall, in a corner, against the left one, in the middle)
				for up: float in [0.0, 1.0]:   # (on the floor; and right up under the ceiling, on a shelf's end)
					var foot: float = up * maxf(tall - (PropLib.height(t) if t != "" else 1.8) - 0.03, 0.0)
					if up > 0.0 and foot < 0.2:
						continue
					var here := at + Vector3(spot.x * (W - half.x - 0.004), foot + 0.002, spot.y * (W - half.y - 0.004))
					var stand := box(here + Vector3(0, -foot * 0.5 - 0.002, 0), Vector3(half.x * 2.0, foot, half.y * 2.0)) if foot > 0.0 else null
					p.test_input = {}
					p.unpossess()
					p.velocity = Vector3.ZERO
					p.global_position = at
					p.rotation.y = 0.0
					p.pivot.rotation = Vector3(-0.3, 0, 0)
					await frames(3)
					if t != "":
						p.become_possessed(t, here, 0.0, -1)
					else:
						p.global_position = here
					# (it glides there and eases in: that counts as well; then round and round, up and down, by fits and starts)
					for i in 130:
						if i >= 20:
							p.pivot.rotation.y = (i - 20) * 0.11 if i < 90 else floorf((i - 90) / 5.0) * 2.1
							p.pivot.rotation.x = -0.35 + 0.75 * sin(i * 0.23)
						await frames(1)
						await process_frame
						var cam: Vector3 = p.camera.global_position - at
						if absf(cam.x) > W - 0.02 or absf(cam.z) > W - 0.02 or cam.y > tall - 0.02 or cam.y < 0.02:
							out += 1
							worst = "%s, %d: %s" % [spot, i, cam.snapped(Vector3.ONE * 0.01)]
					# a crate right beside it
					if foot == 0.0:
						var side := Vector3(-signf(spot.x) if spot.x != 0.0 else 1.0, 0, 0)
						main._spawn_prop("crate", here + side * (half.x + 0.55), Vector3.ZERO)
						var crate: Node3D = main.props[-1]
						await frames(2)
						var picked := false
						for pitch: float in [-0.3, -0.6, -0.9, -1.2, 0.0]:
							for off: float in [0.0, 0.25, -0.25, 0.5, -0.5]:
								p.pivot.rotation = Vector3(pitch, atan2(-side.x, -side.z) + off, 0)
								await frames(12)
								p.force_update_transform()
								var hit: Dictionary = p._aim_prop(p.spring.spring_length + p.POSSESS_REACH)
								picked = picked or (not hit.is_empty() and hit["collider"] == crate)
								if picked:
									break
							if picked:
								break
						if not picked:
							unpicked.append(spot)
						main.props.erase(crate)
						crate.free()
					if stand:
						stand.free()
					await frames(1)
			check(out == 0, "%s in a room %.1f m high, at its walls and corners: the view stays inside (%d frames out%s)" % [t if t != "" else "the demon", tall, out, "; " + worst if worst != "" else ""])
			check(unpicked.is_empty(), "...and a crate right beside it can be picked (not at %s)" % str(unpicked))
		for b in made:
			b.free()
		await frames(1)


# Under a flight of stairs, open below: the view stays under it too, crouched right in under the low end or further out.
func _under_stairs(p: Node) -> void:
	var at: Vector3 = main.DEMON_SPAWN + Vector3(90, 80, 0)
	var made := [box(at + Vector3(0, -0.1, 0), Vector3(14, 0.2, 14))]
	for i in 14:
		made.append(box(at + Vector3(0, 0.3 + 0.2 * i, 1.6 - 0.28 * i), Vector3(2.4, 0.22, 0.32)))
	await frames(2)
	var over := 0
	var n := 0
	for t: String in ["apple", "crate", "barrel"]:
		for z: float in [0.6, 0.0, -0.5]:
			var roof: float = 0.3 + 0.2 * floorf((1.6 - z) / 0.28) - 0.11
			if PropLib.height(t) > roof - 0.25:
				continue
			p.test_input = {}
			p.unpossess()
			p.global_position = at + Vector3(4, 0.05, 0)
			p.rotation.y = 0.0
			await frames(3)
			p.become_possessed(t, at + Vector3(0.1, 0.005, z), 0.0, -1)
			for i in 90:
				p.pivot.rotation = Vector3(-0.25, i * 0.07, 0)
				await frames(1)
				await process_frame
				if i > 20:
					n += 1
					# (is there a stair between the prop and where it is seen from?)
					var q := PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP * PropLib.height(t) * 0.5, p.camera.global_position, 1, [p.get_rid()])
					if not p.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
						over += 1
	check(n > 300 and over == 0, "under a flight of stairs it sees from under them (%d of %d looks had a stair between)" % [over, n])
	for b in made:
		b.free()


func _run() -> void:
	await frames(5)
	main.start_practice()
	main.role = "demon"
	main.start_round()
	await frames(5)
	var hb: Node3D = HollowBuildings.make("tavern", 0)
	hb.position = Vector3(0, UP, 0)
	main.world_root.add_child(hb)
	for n in main.world_root.get_children():   # (the map's own ceiling out of the way)
		if n is StaticBody3D and n.collision_layer == 2:
			n.collision_layer = 0
	await frames(3)
	var p = main.player
	var taproom := Vector3(-1, UP + 0.6, 2.5)

	for role in ["demon", "angel"]:
		p.role = role
		for e in Characters.matching_sets(role):
			if e[1]["head"] == "TheoDemon":
				p.outfits["demon"] = e[1]
		p.loadout["demon"] = ["possess", "fly"]
		p.possessed_type = ""
		p.first_person[role] = false
		p._apply_form()
		await frames(3)
		var rig = p.visual_root.get_child(p.visual_root.get_child_count() - 1)
		var sk: Skeleton3D = rig._sk
		var head := sk.find_bone("head")
		var tops: PackedVector3Array = load("res://scripts/crouch_modifier.gd").marks(sk, head)
		# (how far the hair and horns stand over the head's bone: measured standing in the open)
		var over := [0.0]
		var drawn := [0.0]
		sk.skeleton_updated.connect(func():
			var at := sk.global_transform * sk.get_bone_global_pose(head)
			drawn[0] = at.origin.y - UP + over[0] * rig.low
			if rig.crouching:   # (bent over: the hair and horns where they really are)
				drawn[0] = -INF
				for m in tops:
					drawn[0] = maxf(drawn[0], (at * m).y - UP))
		p.global_position = main.DEMON_SPAWN + Vector3.UP * 0.05
		await frames(40)
		await process_frame
		over[0] = p._form_height * rig.LOOK_TALLER - (drawn[0] + UP - p.global_position.y)
		check(over[0] > 0.1 and over[0] < 0.7, "(its head goes on %.2f m over the bone)" % over[0])
		for stand: float in ([1.3, 1.9] if role == "demon" else [0.8, 1.3]):
			var stack := box(taproom + Vector3.UP * stand * 0.5, Vector3(1.5, stand, 1.5))
			await frames(2)
			var body := 0.0
			var look := 0.0
			var cam := 0.0
			for mode in ["still", "jumping", "crouched, jumping", "running, jumping", "flying"]:
				if mode == "flying" and role == "angel":
					continue
				p.global_position = taproom + Vector3.UP * (stand + 0.01)
				p.velocity = Vector3.ZERO
				p.pivot.rotation.x = -0.6
				p.hatred = 100.0
				p.test_input = {"jump": false}
				await frames(20)
				for k in 90:
					p.test_input = {"jump": "jumping" in mode and k % 30 == 5, "sneak": "crouched" in mode, "run": "running" in mode,
							"dir": Vector2(0, -1 if k % 20 < 10 else 1) if "running" in mode else Vector2.ZERO, "fly": mode == "flying"}
					await frames(1)
					await process_frame
					body = maxf(body, p.global_position.y - UP + p._form_height)
					look = maxf(look, drawn[0])
					cam = maxf(cam, p.camera.global_position.y - UP)
			p.test_input = {"jump": false}
			check(body < UNDER + 0.03, "%s on a %.1f m stack: the body stops at the boards (%.2f m, boards %.2f)" % [role, stand, body, UNDER])
			check(look < TOP + 0.05, "...its head is drawn below the room upstairs (%.2f m, floor %.2f)" % [look, TOP])
			check(cam < TOP, "...and so is the camera (%.2f m)" % cam)
			stack.free()
			await frames(2)

	# Climbing a stair of crates every way there is: never through.
	p.role = "demon"
	p._apply_form()
	var through := 0
	for h10 in range(16, 30, 3):
		var h := h10 * 0.1
		var made := [box(taproom + Vector3(0, h * 0.5, 0), Vector3(0.9, h, 0.9))]
		var start := Vector3.ZERO
		for s in range(1, 6):
			var sh := h - 0.45 * s
			if sh > 0.05:
				made.append(box(taproom + Vector3(0.9 * s, sh * 0.5, 0), Vector3(0.9, sh, 0.9)))
			if start == Vector3.ZERO and maxf(sh, 0.0) + 0.6 + p._form_height < 3.6:
				start = taproom + Vector3(0.9 * s, maxf(sh, 0.0) + 0.02, 0)
		p.global_position = start
		p.velocity = Vector3.ZERO
		p.rotation.y = PI * 0.5
		p.hatred = 100.0
		for k in 240:
			p.test_input = {"dir": Vector2(randf_range(-0.4, 0.4), -1) if randf() < 0.7 else Vector2(0, 1), "run": randf() < 0.5,
					"jump": randf() < 0.2, "sneak": randf() < 0.1, "fly": k > 150 and k % 40 < 30}
			await frames(1)
			if p.global_position.y - UP + p._form_height > UNDER + 0.05 and absf(p.global_position.x) < 4.0 and absf(p.global_position.z) < 3.8:
				through += 1
		p.test_input = {"jump": false}
		for b in made:
			b.free()
	check(through == 0, "climbing crates of every height under it, jumping, crouching and flying: never into the boards (%d steps)" % through)

	# Somebody else standing there is drawn under it too, on this screen.
	var other = load("res://scripts/remote_player.gd").new()
	other.name = "Remote_1"
	main.add_child(other)
	var stack2 := box(taproom + Vector3.UP * 0.95, Vector3(1.5, 1.9, 1.5))
	for k in 60:
		other.apply_state(taproom + Vector3.UP * 1.91, 0.0, "", "demon", k / 60.0)
		await frames(1)
	var their: Array = other.find_children("*", "Skeleton3D", true, false)
	var rig3 = other._visual
	check(not their.is_empty() and rig3.low < 0.95, "another player on the 1.9 m stack is drawn shorter too (x%.2f)" % rig3.low)
	other.free()
	stack2.free()

	# A small prop under a table: its camera still looks from over the table.
	var at: Vector3 = main.DEMON_SPAWN + Vector3(0, 60, 0)
	var floor_ := box(at + Vector3(0, -0.5, 0), Vector3(20, 1, 20))
	var table := box(at + Vector3(0, 0.73, 0), Vector3(1.6, 0.06, 0.8))
	p.become_possessed("skull" if PropLib.TYPES.has("skull") else "apple", at + Vector3.UP * 0.05, 0.0, -1)
	p.pivot.rotation.x = -0.3
	await frames(60)
	check(p.camera.global_position.y > at.y + 0.76, "a prop under a table sees from above it (%.2f m)" % (p.camera.global_position.y - at.y))
	# ...and out in the open nothing is different
	table.free()
	p.unpossess()
	p.global_position = at + Vector3(4, 0.05, 0)
	await frames(60)
	var rig2 = p.visual_root.get_child(p.visual_root.get_child_count() - 1)
	check(p._pivot_low == 0.0 and rig2.low == 1.0, "in the open: the usual view and height")
	floor_.free()
	main.rescue_off = true   # (off the map, on purpose)
	await _low_room(p)
	await _under_stairs(p)
	print("ALL PASSED" if failures == 0 else "%d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)
