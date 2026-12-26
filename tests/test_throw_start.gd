# Nothing starts on the far side of a wall (Dec 25; "I can duck under the staircase and shoot hellfire through the wall"):
# what is thrown, poured, kicked or shouted leaves from our own side of the stone, standing and ducked, the host's players and
# the guests alike, whatever a guest's game says. In the open every one of them starts at the very spot it always did.
#   godot --headless -s res://tests/test_throw_start.gd [-- --port=47867]
extends "res://tests/test_seen_online.gd"

const Projectile = preload("res://scripts/projectile.gd")
const ThrowStart = preload("res://scripts/throw_start.gd")
const DUCK := 0.62
const WALL_Z := -12.0        # a wall 6 cm thick, 3 m high, along x
const OPEN := Vector3(12.0, 0.02, 12.0)
const SHELF := Vector3(12.0, 0.0, -2.0)      # a slab 6 cm thick 1.3 m over the floor, 4 x 4 m
const LOW_SHELF := Vector3(-13.0, 0.0, 4.0)   # the same, 0.8 m over the floor: only what lies down fits under it
const STAIR := Vector3(-18.0, 0.02, 14.76)    # (where it stands in Well Done)

var p
var space: PhysicsDirectSpaceState3D


func _initialize() -> void:
	port = 47867
	super()


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	main.load_map(MapData.clean({"name": "Thin walls", "size": 40, "pieces": [
		{"type": "block", "pos": [0.0, 1.5, WALL_Z], "size": [12.0, 3.0, 0.06], "color": "#888888"},
		{"type": "block", "pos": [SHELF.x, 1.33, SHELF.z], "size": [4.0, 0.06, 4.0], "color": "#888888"},
		{"type": "block", "pos": [LOW_SHELF.x, 0.83, LOW_SHELF.z], "size": [4.0, 0.06, 4.0], "color": "#888888"},
		{"type": "block", "pos": [0.0, 0.45, 14.0], "size": [6.0, 0.9, 0.3], "color": "#888888"}]}))
	p = main.player
	await _round("demon")
	await _in_the_open()
	await _thin_wall()
	await _low_roof()
	await _splashes()
	await _props_dont_matter()
	await _doors()
	await _by_hand()
	await _online()
	main._show_menu("")
	await _stairs()
	print("\n%s: %d passed, %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", passes, failures])
	for g in guests:
		g.net.leave()
	quit(1 if failures > 0 else 0)


func _round(role: String) -> void:
	main.role = role
	main.start_practice()
	await ticks(3)
	main._start_hunting()
	main.time_left = 100000.0
	for q in main.demon_targets():
		if q != p:
			q.queue_free()
	for q in main.props:
		if is_instance_valid(q):
			q.queue_free()
	main.props.clear()
	p.loadout = {"angel": ["cherub", "vacuum"], "demon": ["fire", "pour"]}
	space = p.get_world_3d().direct_space_state
	await ticks(3)


func no_props() -> void:
	for q in main.props:
		if is_instance_valid(q):
			q.free()
	main.props.clear()


func stand(at: Vector3, duck := false, yaw := 0.0, tilt := 0.0) -> void:
	p.velocity = Vector3.ZERO
	p.global_position = at
	p.rotation.y = yaw
	p.pivot.rotation = Vector3(tilt, 0.0, 0.0)
	if p.crouched != duck and p.possessed_type == "":
		p._set_crouched(duck)
		p._apply_camera()
	p.force_update_transform()


func aim(yaw: float, tilt := 0.0) -> Vector3:
	return Vector3(-sin(yaw) * cos(tilt), sin(tilt), -cos(yaw) * cos(tilt))


func use(id: String, dir: Vector3, origin := Vector3.INF, who = null, point := Vector3.ZERO) -> void:
	if who == null:
		who = p
	main.authority_skill(who, 0 if main.mode == "practice" else -1, id, origin if origin.is_finite() else who.global_position + Vector3.UP * 2.1 - dir * 3.0, dir, point, -1)


func last_thrown(kind: String) -> Projectile:
	var out: Projectile = null
	for n in main.find_children("*", "Node3D", true, false):
		if n is Projectile and n.kind == kind and not n.is_queued_for_deletion():
			out = n
	return out


func clear_thrown() -> void:
	for n in main.find_children("*", "Node3D", true, false):
		if is_instance_valid(n) and n is Projectile:
			n.free()
	for c in main.cherubs.values():
		if is_instance_valid(c):
			c.free()
	main.cherubs.clear()
	main._auth_cherubs.clear()
	main._auth_fires.clear()
	main._puddles.clear()
	main._pours.clear()
	main._powders.clear()


# (looked at with rays of the test's own: does stone lie between these two?)
func stone(a: Vector3, b: Vector3) -> bool:
	return not space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1, [p.get_rid()])).is_empty()


func same_spot(a: Vector3, b: Vector3) -> bool:
	return a.distance_to(b) < 0.0005


# ---- in the open: just as it was ----
func _in_the_open() -> void:
	var bad := {}
	var n := 0
	for yaw: float in [0.0, 0.7, 2.1, 3.9, 5.5]:
		for tilt: float in [-0.7, 0.0, 0.6]:
			stand(OPEN, false, yaw, tilt)
			var dir := aim(yaw, tilt)
			var flat := Vector3(dir.x, 0, dir.z).normalized()
			clear_thrown()
			for id in ["fire", "cherub", "powder", "pour", "vacuum", "scripture"]:
				use(id, dir)
			var origin: Vector3 = p.global_position + Vector3.UP * 2.1 - dir * 3.0
			var ground := main.ground_below(OPEN) as Vector3
			var got := {
				"cherub": [main._auth_cherubs.values()[0]["pos"], OPEN + Vector3.UP * 1.1 + flat * 1.2],
				"powder": [main._powders.values()[0]["pos"], ground + Vector3.UP * Skills.POWDER_HEIGHT],
				"pour": [main._puddles.values()[0]["pos"], ground],
				"vacuum": [last_thrown("vacuum").global_position, origin + dir * 0.6],
				"scripture": [last_thrown("book").global_position, origin + dir * 0.6]}
			# (the flame's way, worked out as it used to be)
			var from := OPEN + Vector3.UP * 1.3 + flat * 0.6
			var vel := dir * Skills.FIRE_THROW_SPEED + Vector3.UP * Skills.FIRE_THROW_UP
			var flew: Array = main._fly_until_hit(from, vel, Skills.FIRE_GRAVITY, [p])
			got["fire"] = [main._auth_fires.values()[0]["pos"], main.ground_below(flew[0] - vel.normalized() * 0.3)]
			for id in got:
				n += 1
				if not same_spot(got[id][0], got[id][1]):
					bad[id] = got[id]
	check(bad.is_empty() and n == 90, "in the open, standing: %d starts of six skills, every one just where it always was %s" % [n, bad])
	clear_thrown()
	await _round("angel")
	bad = {}
	for fp: bool in [false, true]:
		p.first_person["angel"] = fp
		p._apply_camera()
		for yaw: float in [0.0, 0.7, 2.1, 3.9, 5.5]:
			for tilt: float in [-0.6, 0.0, 0.5]:
				stand(OPEN, false, yaw, tilt)
				await physics_frame
				stand(OPEN, false, yaw, tilt)
				clear_thrown()
				var f: Vector3 = -p.camera.global_transform.basis.z
				var want: Vector3 = p.camera.global_position + f * 0.6 if fp else p.global_position + Vector3.UP * 1.4 + f * 0.6
				p._shoot()
				var it := last_thrown(p.blessing)
				if it == null or not same_spot(it.global_position, want):
					bad["first person" if fp else "third person"] = [it.global_position if it else null, want]
	check(bad.is_empty(), "...and an angel's throws, in first and third person %s" % bad)
	p.first_person["angel"] = false
	p._apply_camera()
	clear_thrown()


# ---- up against a thin wall ----
func _thin_wall() -> void:
	for duck: bool in [false, true]:
		var how := "ducked" if duck else "standing"
		var crossed := {}
		var old := 0
		var n := 0
		for role: String in ["demon", "angel"]:
			await _round(role)
			for off: float in [0.37, 0.55, 0.8, 1.15]:
				for turn: float in [-0.9, -0.3, 0.0, 0.6]:
					for tilt: float in [-0.5, 0.0, 0.45]:
						stand(Vector3(0.0, 0.02, WALL_Z + 0.03 + off), duck, turn, tilt)
						var dir := aim(turn, tilt)
						clear_thrown()
						n += 1
						if role == "demon":
							use("fire", dir)
							use("pour", dir)
							use("powder", dir)
							var flat := Vector3(dir.x, 0, dir.z).normalized()
							old += int((p.global_position + flat * 0.6).z < WALL_Z)
							var f: Dictionary = main._auth_fires.values()[0]
							for e in [["fire", f["pos"]], ["pour", main._puddles.values()[0]["pos"]], ["powder", main._powders.values()[0]["pos"]]]:
								if e[1].z < WALL_Z and tilt < 0.4:   # (thrown up it may sail over the top, which is fine)
									crossed[e[0]] = e[1]
							for q in main.find_children("*", "Node3D", true, false):
								if q.is_in_group("hellfire") and q.get("from") != null and q.from.z < WALL_Z:
									crossed["the flame seen"] = q.from
						else:
							p._shoot()
							var eye: Vector3 = p.global_position + Vector3.UP * p._form_height * 0.9
							use("vacuum", dir, eye)
							use("scripture", dir, eye)
							use("cherub", dir)
							for e in [["throw", last_thrown(p.blessing).global_position], ["vacuum", last_thrown("vacuum").global_position],
									["scripture", last_thrown("book").global_position], ["cherub", main._auth_cherubs.values()[0]["pos"] + Vector3.FORWARD * 0.3]]:
								if e[1].z < WALL_Z:
									crossed[e[0]] = e[1]
							if tilt == 0.0 and turn == 0.0:   # (...and it stays there)
								var c = main.cherubs.values()[0]
								await ticks(50)
								if is_instance_valid(c) and c.global_position.z < WALL_Z:
									crossed["the cherub, a second later"] = c.global_position
		check(crossed.is_empty(), "%s against a wall 6 cm thick (%d ways, %d of them past it before): all eight stay on our side %s" % [how, n, old, crossed])
		check(old > 8, "(...which tells: the old start was past the wall in %d)" % old)
	stand(OPEN)
	clear_thrown()
	# over a low wall, as ever
	await _round("demon")
	stand(Vector3(0.0, 0.02, 14.65), false, 0.0, 0.1)
	use("fire", aim(0.0, 0.1))
	check(main._auth_fires.values()[0]["pos"].z < 13.0, "standing right behind a wall 0.9 m high: Hellfire still goes over it (%s)" % main._auth_fires.values()[0]["pos"].snapped(Vector3.ONE * 0.1))


# ---- under a roof too low to stand under ----
func _low_roof() -> void:
	await _round("demon")
	clear_thrown()
	stand(SHELF + Vector3(0, 0.02, 0), true)
	for id in ["pour", "powder"]:
		use(id, Vector3.FORWARD)
	use("fire", aim(0.0, 0.5))
	check(main._puddles.values()[0]["pos"].y < 0.2 and main._powders.values()[0]["pos"].y < 1.25 and main._auth_fires.values()[0]["pos"].y < 0.2,
			"ducked under a slab at 1.3 m: puddle %.2f, powder %.2f, Hellfire %.2f m up, none on top of it" % [main._puddles.values()[0]["pos"].y, main._powders.values()[0]["pos"].y, main._auth_fires.values()[0]["pos"].y])
	p.force_possess("pumpkin" if PropLib.TYPES.has("pumpkin") else "barrel")
	stand(SHELF + Vector3(0, 0.02, 0))
	clear_thrown()
	for id in ["pour", "powder", "fire"]:
		use(id, Vector3.FORWARD)
	check(main._puddles.values()[0]["pos"].y < 0.2 and main._powders.values()[0]["pos"].y < 1.25 and main._auth_fires.values()[0]["pos"].y < 1.25, "...the same disguised")
	p.unpossess()
	# a tall prop lying on its side under a lower one: it is as high as it lies (tipping.gd)
	no_props()
	stand(OPEN)
	await ticks(2)
	p.force_possess("bookcase_tall_modern")
	p._tumble = Basis(Vector3.RIGHT, -PI / 2.0)
	p._lies_as_left = true
	p._box_lies()
	stand(LOW_SHELF + Vector3(0, 0.02, 0))
	await ticks(3)
	clear_thrown()
	for id in ["pour", "powder", "fire"]:
		use(id, aim(0.0, -1.2))
	check(p.possessed_type != "" and p.is_tipped() and p.global_position.distance_to(LOW_SHELF) < 0.3, "a tall bookcase lies under a slab at 0.8 m")
	check(main._puddles.values()[0]["pos"].y < 0.2 and main._powders.values()[0]["pos"].y < 0.8 and main._auth_fires.values()[0]["pos"].y < 0.8,
			"...its puddle %.2f, powder %.2f, Hellfire %.2f m up, none on top of it" % [main._puddles.values()[0]["pos"].y, main._powders.values()[0]["pos"].y, main._auth_fires.values()[0]["pos"].y])
	p.unpossess()
	await ticks(2)
	# a minion sent in under it
	no_props()   # (what we were lies there now)
	stand(OPEN)
	await ticks(2)
	main._spawn_my_minion(SHELF + Vector3(0, 0.3, 0), -1)
	check(p.minion.global_position.y < 0.2, "a minion sent in under the slab stands under it (%.2f)" % p.minion.global_position.y)
	main._spawn_my_minion(SHELF + Vector3(0, 1.5, 0), -1)
	check(absf(p.minion.global_position.y - 1.36) < 0.05, "...and one sent on top of it on top (%.2f)" % p.minion.global_position.y)
	main._spawn_my_minion(OPEN + Vector3(3.0, 0.1, 0), -1)
	check(p.minion.global_position.y < 0.1, "...and in the open on the ground")
	p.minion.free()
	# who sees whom
	main._spawn_bot("barrel", SHELF)
	var b: Node3D = main.demon_targets().back()
	stand(SHELF + Vector3(1.2, 0.02, 0), true)
	check(main._can_see(p, b), "under the slab two see each other")
	stand(SHELF + Vector3(1.2, 1.38, 0))
	check(not main._can_see(p, b), "...and nobody sees through it from on top")
	b.free()


# ---- the smaller pools a Hellfire splashes into ----
# Where they used to light, whatever stood in between: looked for from 3 m up.
func old_splashes(spot: Vector3) -> Array:
	var out := []
	var n: int = load("res://scripts/game_rules.gd").splashes()
	var turn := randf() * TAU
	for i in n:
		var a := turn + TAU * i / n + randf_range(-0.3, 0.3)
		var far: float = randf_range(Skills.FIRE_SPLASH_MIN, Skills.FIRE_SPLASH_MAX) * load("res://scripts/game_rules.gd").f("blast")
		out.append(main.ground_below(spot + Vector3(cos(a), 0.0, sin(a)) * far + Vector3.UP * 3.0))
	return out


func splashes(spot: Vector3) -> Array:
	main._auth_fires.clear()
	main._fire_splash(0, spot)
	var out := []
	for f in main._auth_fires.values():
		out.append(f["pos"])
	for q in main.find_children("*", "Node3D", true, false):
		if is_instance_valid(q) and q.is_in_group("hellfire"):
			q.free()
	return out


func _splashes() -> void:
	await _round("demon")
	var other := []
	var old := 0
	var n := 0
	var moved := 0
	for i in 60:
		var by_wall := Vector3(-3.0 + i * 0.1, 0.0, WALL_Z + 0.5 + (i % 5) * 0.4)
		seed(i)
		var across := func(at: Vector3) -> bool:   # (round the wall's end is fine, and up on top of it)
			return at.z < WALL_Z + 0.03 and at.y < 1.0 and absf(by_wall.lerp(at, (by_wall.z - WALL_Z) / (by_wall.z - at.z)).x) < 6.0
		old += old_splashes(by_wall).filter(across).size()
		seed(i)
		var got := splashes(by_wall)
		n += got.size()
		other.append_array(got.filter(across))
		seed(i)
		var was := old_splashes(OPEN)
		seed(i)
		moved += int(splashes(OPEN) != was)
	check(other.is_empty() and n == 180, "Hellfire's %d splashes beside the wall: none lights on its other side (%d did) %s" % [n, old, other])
	check(old > 20 and moved == 0, "...and in the open every one lights where it always did")
	var on_top := 0
	var was_on_top := 0
	for i in 40:
		var under := SHELF + Vector3(-1.0 + (i % 5) * 0.5, 0.0, -1.0 + (i / 5) * 0.25)
		seed(i)
		was_on_top += old_splashes(under).filter(func(at: Vector3) -> bool: return at.y > 1.0).size()
		seed(i)
		on_top += splashes(under).filter(func(at: Vector3) -> bool: return at.y > 0.1).size()
	check(on_top == 0 and was_on_top > 5, "...nor on top of the slab the fire is under (%d did)" % was_on_top)
	# up onto something low, and over it, as ever
	var low := Vector3(0.0, 0.0, 14.8)
	var over := 0
	var before := 0
	for i in 40:
		seed(i)
		before += old_splashes(low).filter(func(at: Vector3) -> bool: return at.z < 13.8 and absf(at.x) < 3.0).size()
		seed(i)
		over += splashes(low).filter(func(at: Vector3) -> bool: return at.z < 13.8 and absf(at.x) < 3.0).size()
	print("      over a wall 0.9 m high: %d of %d" % [over, before])
	check(over == before, "...and they hop over a wall 0.9 m high as they did")


# ---- the arch under the great stair, where it was found ----
func _stairs() -> void:
	main.load_map(MapData.load_file("res://maps/well_done.json"), "res://maps/well_done.json")
	await _round("demon")
	var spots := []
	stand(STAIR + Vector3(0, 0, 8.0), true)
	var body: CapsuleShape3D = p.shape_node.shape
	await ticks(2)
	for ix in 45:
		for iz in 30:
			var at := STAIR + Vector3(-2.2 + ix * 0.1, 0.02, -2.4 + iz * 0.1)
			var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.UP * 4.0, 1, [p.get_rid()]))
			if up.is_empty() or up["position"].y - at.y > 2.2:
				continue
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = body
			q.transform = Transform3D(Basis(), at + Vector3.UP * (body.height * 0.5 + 0.03))
			q.collision_mask = 1
			q.exclude = [p.get_rid()]
			if space.intersect_shape(q, 1).is_empty():
				spots.append(at)
	check(spots.size() > 15, "(%d spots under the stair where a ducked demon %.2f m tall fits)" % [spots.size(), body.height])
	while spots.size() > 40:   # (some of them, from all over)
		spots = spots.filter(func(s: Vector3) -> bool: return spots.find(s) % 2 == 0)
	var old := 0
	var bad := []
	var n := 0
	for at: Vector3 in spots:
		for i in 12:
			var yaw := TAU * i / 12.0
			for tilt: float in [-0.3, 0.15, 0.5]:
				stand(at, true, yaw, tilt)
				var dir := aim(yaw, tilt)
				var flat := Vector3(dir.x, 0, dir.z).normalized()
				var mid: Vector3 = at + Vector3.UP * p._form_height * 0.5
				clear_thrown()
				use("fire", dir)
				var seen = null
				for q in main.find_children("*", "Node3D", true, false):
					if q.is_in_group("hellfire") and not q.is_queued_for_deletion():
						seen = q
				n += 1
				var hand := Vector3(at.x, seen.from.y, at.z)
				old += int(stone(mid, at + Vector3.UP * 1.3) or stone(at + Vector3.UP * 1.3, at + Vector3.UP * 1.3 + flat * 0.6))
				if stone(mid, hand) or stone(hand, seen.from):
					bad.append([at, yaw, "start"])
				# (the fire itself: under whatever it flew in under, and on the side it hit)
				var flew: Array = main._fly_until_hit(seen.from, seen.vel, Skills.FIRE_GRAVITY, [p])
				var last: Vector3 = (seen.vel + Vector3.DOWN * Skills.FIRE_GRAVITY * float(flew[1])).normalized()
				if seen.to.y > flew[0].y + 0.3 and stone(flew[0] - last * 0.05, seen.to + Vector3.UP * 0.05):
					bad.append([at, yaw, "spot", flew[0], seen.to])
				seen.free()
	check(bad.is_empty(), "ducked under the stair, %d throws of Hellfire: every one leaves from our side of the stone, and none lights on the steps above %s" % [n, bad.slice(0, 3)])
	check(old > n / 20, "(...%d of them started in or past the stone before)" % old)
	var past := []
	var were := 0
	var walled := func(a: Vector3, b: Vector3) -> bool:   # (at a blob's height, and a little higher)
		return stone(a + Vector3.UP * 0.4, b + Vector3.UP * 0.4) and stone(a + Vector3.UP * 0.9, Vector3(b.x, a.y + 0.9, b.z))
	stand(STAIR + Vector3(0, 0, 8.0))
	for at: Vector3 in spots:
		for i in 6:
			seed(i)
			were += old_splashes(at).filter(func(to: Vector3) -> bool: return walled.call(at, to)).size()
			seed(i)
			past.append_array(splashes(at).filter(func(to: Vector3) -> bool: return walled.call(at, to)))
	check(past.is_empty() and were > 50, "...and its splashes stay under the stair or come out by the arch: none past the stone (%d of %d were) %s" % [were, spots.size() * 18, past.slice(0, 3)])
	stand(OPEN)
	clear_thrown()


# ---- a loose prop or a disguise right in front ----
func _props_dont_matter() -> void:
	await _round("demon")
	var starts := {}
	for what: String in ["nothing", "a barrel", "a demon as a barrel", "a crate on us"]:
		var it: Node3D = null
		if what == "a barrel":
			main._spawn_prop("barrel", OPEN + Vector3(0, 0, -0.75), Vector3.ZERO)
			it = main.props[-1]
		elif what == "a demon as a barrel":
			main._spawn_bot("barrel", OPEN + Vector3(0, 0, -0.75))
			it = main.demon_targets().back()
		elif what == "a crate on us":
			main._spawn_prop("crate", OPEN + Vector3(0, 0.5, 0), Vector3.ZERO)
			it = main.props[-1]
		await ticks(2)
		stand(OPEN)
		clear_thrown()
		starts[what] = [ThrowStart.of(p, 1.3, Vector3.FORWARD * 0.6), ThrowStart.of(p, 1.1, Vector3.FORWARD * 1.2, 0.35, 1.05), ThrowStart.of(p, 1.4, Vector3.FORWARD * 0.6)]
		if it != null:
			it.free()
			main.props = main.props.filter(func(q): return is_instance_valid(q))
		await ticks(1)
	check(starts.values().all(func(s): return s == starts["nothing"]) and same_spot(starts["nothing"][0], OPEN + Vector3(0, 1.3, -0.6)), "a barrel, a demon as one and a crate in the way: the start is the same with any of them")
	# as a prop ourselves
	p.force_possess("barrel")
	stand(OPEN)
	use("fire", Vector3.FORWARD)
	var f = main._auth_fires.values()[0]
	check(f["pos"].z < OPEN.z - 2.0, "our own disguise doesn't stop Hellfire (%s)" % f["pos"].snapped(Vector3.ONE * 0.1))
	p.unpossess()
	clear_thrown()
	await ticks(2)


# ---- doors ----
func _doors() -> void:
	await _round("angel")
	var door = load("res://scripts/door_leaf.gd").new()
	var leaf := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = Vector3(1.2, 2.2, 0.05)
	cs.position = Vector3(0.6, 1.1, 0)
	leaf.add_child(cs)
	leaf.position = Vector3(-0.6, 0, 0)
	door.add_child(leaf)
	door.leaves = [[leaf, 1.6, Vector3(0.6, 1.1, 0), Vector3(0.6, 1.1, 0.025)]]
	main.world_root.add_child(door)
	door.global_position = OPEN + Vector3(0, 0, -0.45)
	await ticks(3)
	stand(OPEN)
	var shut := ThrowStart.of(p, 1.4, Vector3.FORWARD * 0.6)
	door.set_open(true, true)
	await ticks(3)
	var ajar := ThrowStart.of(p, 1.4, Vector3.FORWARD * 0.6)
	check(shut.z > door.global_position.z and absf(ajar.z - OPEN.z + 0.6) < 0.0005, "a shut door stops a throw, an open one doesn't (%s, %s)" % [shut, ajar])
	door.free()


# ---- hands, feet and fists ----
func _by_hand() -> void:
	await _round("angel")
	var moved := {}
	for beyond: bool in [false, true]:
		main._spawn_prop("barrel", Vector3(0.0, 0.0, WALL_Z - 0.55) if beyond else OPEN + Vector3(0, 0, -1.05), Vector3.ZERO)
		var it: Node3D = main.props[-1]
		await ticks(5)
		stand(Vector3(0.0, 0.02, WALL_Z + 0.5) if beyond else OPEN)
		var at := it.global_position
		main._boot_prop(p, Vector3.FORWARD, Skills.KICK_RANGE, main.PROP_KICK)
		await ticks(30)
		moved[beyond] = it.global_position.distance_to(at)
		it.free()
		main.props.clear()
		main._spawn_bot("barrel", Vector3(0.0, 0.0, WALL_Z - 0.55) if beyond else OPEN + Vector3(0, 0, -1.05))
		var b: Node3D = main.demon_targets().back()
		await ticks(2)
		stand(Vector3(0.0, 0.02, WALL_Z + 0.5) if beyond else OPEN)
		var hp: int = b.health
		main._dash_watch.append([p, Time.get_ticks_msec() / 1000.0 + 0.3])
		main._tick_dashes()
		check((b.health < hp) == not beyond, "a dash's punch %s" % ("goes through no wall" if beyond else "lands"))
		check((main._close_demon(p, Vector3.FORWARD, Skills.KICK_RANGE) != null) == not beyond, "...nor a kick" if beyond else "...and a kick")
		main._dash_watch.clear()
		b.free()
	check(moved[false] > 0.3 and moved[true] < 0.05, "a kicked barrel flies (%.2f m), one behind the wall stays (%.2f m)" % [moved[false], moved[true]])


# ---- a host and two guests ----
func _online() -> void:
	main.port_edit.text = str(port)
	main.name_edit.text = "Abe"
	main._on_host_pressed()
	net = main.net
	net.any_copy = true
	net.hide_time = 600.0
	main._times_given = true
	net.set_next_round(false, 30.0)
	var ben: Guest = await join("Ben")
	var cal: Guest = await join("Cal")
	net.forced_roles = {"Abe": "demon", "Ben": "angel", "Cal": "demon"}
	net.start_round()
	net.phase_time = 600.0
	await wait_for(func(): return ben.net.remotes.size() == 2 and cal.net.remotes.size() == 2)
	net._set_phase("hunting", 600.0)
	await pause(0.3)
	space = p.get_world_3d().direct_space_state
	var b: Dictionary = net.peers[ben.id]
	var c: Dictionary = net.peers[cal.id]
	check(net.remotes.has(b["eid"]) and net.remotes.has(c["eid"]), "(both guests are there)")

	# an angel's throw, as their game says it
	var thrown := {}
	var seq := 1000
	for what: String in ["open", "ducked", "past the wall", "honest at the wall", "far past it"]:
		var at := OPEN if what in ["open", "ducked"] else Vector3(0.0, 0.02, WALL_Z + 0.5)
		put(b, at, what == "ducked")
		await ticks(3)
		put(b, at, what == "ducked")
		var origin: Vector3 = {"open": at + Vector3(0, 1.4, -0.6), "ducked": at + Vector3(0, 1.4 * DUCK, -0.6), "past the wall": at + Vector3(0, 1.4, -0.6),
				"honest at the wall": at + Vector3(0, 1.4, -0.35), "far past it": at + Vector3(0.0, 1.4, -3.5)}[what]
		seq += 1
		var sent := seq
		ben.net.c_throw.rpc_id(1, origin, Vector3(0, 0, -30), "holy_light" if load("res://scripts/blessings.gd").KINDS.has("holy_light") else load("res://scripts/blessings.gd").KINDS.keys()[0], 4.0, sent)
		await wait_for(func(): return b.get("throw_log", {}).has(sent), 2.0)
		thrown[what] = [b.get("throw_log", {}).get(sent, {}).get("origin", Vector3.INF), origin]
		await pause(0.4)
	check(["open", "ducked", "honest at the wall"].all(func(w): return same_spot(thrown[w][0], thrown[w][1])), "a guest's throw starts where they say when that is so: in the open, ducked, up against a wall %s" % thrown)
	check(["past the wall", "far past it"].all(func(w): return thrown[w][0].z > WALL_Z and thrown[w][0].is_finite()), "...and on their own side when they say it was past a wall")
	check(not net.cheat_log.any(func(l): return "Ben" in str(l)), "...for which nobody is called a cheat")

	# the orb and the book, from where their game says the camera is
	put(b, Vector3(0.0, 0.02, WALL_Z + 0.5))
	await ticks(3)
	var who: Node3D = net.remotes[b["eid"]]
	for id: String in ["vacuum", "scripture"]:
		var kind := "vacuum" if id == "vacuum" else "book"
		clear_thrown()
		var honest := Vector3(0.0, 2.4, WALL_Z + 3.6)
		use(id, Vector3.FORWARD, honest, who)
		var ok := same_spot(last_thrown(kind).global_position, honest + Vector3.FORWARD * 0.6)
		clear_thrown()
		var lie := Vector3(0.3, 1.5, WALL_Z - 2.0)
		use(id, Vector3.FORWARD, lie, who)
		var it := last_thrown(kind)
		check(ok and it.global_position.z > WALL_Z, "%s: from their camera when there is a way to it, from their eyes when it is said to be past the wall (%s)" % [id, it.global_position.snapped(Vector3.ONE * 0.01)])
		if id == "scripture":
			check(main._books.has(main._book_key(lie)) and main._books[main._book_key(lie)] == it, "...and it still goes by the name their own copy has")
	clear_thrown()

	# Hellfire, a guest's: the host knows where they stand
	put(c, Vector3(0.0, 0.02, WALL_Z + 0.5))
	await ticks(3)
	who = net.remotes[c["eid"]]
	use("fire", aim(0.0, 0.0), Vector3(0, 1.5, WALL_Z - 3.0), who)
	check(main._auth_fires.values()[0]["pos"].z > WALL_Z, "a guest's Hellfire at the wall lights on their side")
	put(c, OPEN, true)
	await wait_for(func(): return ThrowStart.ducked(who), 2.0)
	check(ThrowStart.ducked(who) and absf(ThrowStart.tall(who) - DUCK * load("res://scripts/bodies.gd").height_for("demon")) < 0.01, "the host knows a guest is ducked, and how tall they are then")


func put(rec: Dictionary, at: Vector3, duck := false) -> void:
	rec["sneak"] = duck
	rec["pos"] = at
	rec["valid_pos"] = at
	rec["last_time"] = net.now()
	rec["grace_until"] = net.now() + 5.0
	if net.remotes.has(rec["eid"]):
		net.remotes[rec["eid"]].global_position = at
		net.remotes[rec["eid"]].set_crouch(duck)
