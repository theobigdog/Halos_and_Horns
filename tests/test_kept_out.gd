# Nobody's own game puts them into a wall (Dec 28): neither something that moves and has got into them (goods riding on behind them at a
# belt's hatch, a keg shoved their way), nor a turn. Here: things too big for a belt's hatch, held up at it, walking, jumping and
# standing, with goods coming on behind; a keg and a fridge that come into somebody beside a wall, and a fridge that only stands there
# or that they shove (Dec 29: that stays solid); turning beside one, with Shift and by the mouse; and round things pressed into the corner
# between a wall and the round edge of a map, which the engine threw through the wall (Dec 30).
#   godot --headless --fixed-fps 60 -s res://tests/test_kept_out.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Belt = preload("res://scripts/conveyor_belt.gd")
const Rides = preload("res://scripts/rides.gd")
const Unstick = preload("res://scripts/unstick.gd")

const DEEP := 0.012   # m: no further into a wall than this
const FRIDGE := "restaurant/fridge_A"
const AWAY := Vector3(-9.0, 0.0, 9.0)

var main: Node
var p: Node
var failures := 0
var clock := 1.8e9


func _initialize() -> void:
	seed(5)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	Rides.preview_time = clock
	for i in 5:
		await physics_frame
	await _hatch()
	await _keg()
	await _fridges()
	await _at_a_fridge()
	await _turns()
	await _mouse()
	await _round_things()
	print("%d failed" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


func _step() -> void:
	await physics_frame
	clock += 1.0 / 60.0
	Rides.preview_time = clock


func _round(role: String, pieces: Array) -> void:
	await _round_map({"size": 40, "ceiling": 20, "random_props": 0, "pieces": pieces}, role)


func _round_map(map: Dictionary, role: String) -> void:
	main.load_map(MapData.clean(map))
	main.role = role
	main.start_practice()
	for i in 5:
		await _step()
	main.role = role
	main.start_round()
	await _step()
	if main.state == main.State.HIDING:
		main.time_left = 0.0
	for i in 5:
		await _step()
	main.time_left = 100000.0
	main._belts_in = INF   # (nothing is shoved off the belt: the goods come on and on)
	p = main.player
	p.frozen = false


func _be(form: String, at: Vector3) -> void:
	p.test_input = {}
	if p.possessed_type != "":
		p._leave_possessed()
		p.possessed_type = ""
		p._apply_form()
	p.velocity = Vector3.ZERO
	p.rotation = Vector3.ZERO
	p.pivot.rotation = Vector3.ZERO
	p.teleport_to(at)
	if form != "":
		p.force_possess(form)


# Is our box, that much slimmer, in a wall?
func _in_wall(by := DEEP) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = Unstick._slimmer(p.shape_node.shape, by)
	q.transform = p.shape_node.global_transform.translated(Vector3.UP * 0.02)
	q.collision_mask = 1
	q.exclude = [p.get_rid()]
	return p.get_world_3d().direct_space_state.intersect_shape(q, 16).any(func(h: Dictionary) -> bool: return Belt.is_wall(h["collider"]))


# The belt of Halo Works and the low openings (0.55 by 0.9 m) it goes through at z 8, and six little things riding on it.
func _hatch() -> void:
	var goods := []
	for z: float in [8.9, 9.6, 6.6]:
		goods.append({"type": "prop", "prop": "pool_ducky_angel", "pos": [22, 0.625, z]})
		goods.append({"type": "prop", "prop": "pool_ducky_angel", "pos": [20, 0.625, z - 0.4]})
	var walls := [{"type": "building", "kind": "hw_belt_low", "look": 2, "pos": [21, 0.02, 7.92], "rot": [0, 180, 0], "size": [1.0667, 1.8, 1]},
			{"type": "building", "kind": "hw_belt_low", "look": 6, "pos": [21, 0.02, 8.08], "size": [1.0667, 1.4667, 1]},
			{"type": "building", "kind": "conveyor_belt", "look": 0, "pos": [21, 0.02, 8], "power": 3, "rot": [0, 90, 0], "size": [0.7759, 1, 0.7826]}]
	for it: Array in [["crate", "demon"], ["barrel", "demon"], ["", "demon"], ["", "angel"]]:
		await _round(it[1], walls + goods)
		var who: String = it[0] if it[0] != "" else ("a standing " + it[1])
		for way: String in ["carried", "walking", "jumping", "walking and jumping"]:
			var in_it := 0
			var past := 0
			var met := 0
			for x: float in [22.0, 22.2, 21.75, 22.38]:
				_be(it[0], Vector3(x, 0.65, 8.75))
				for i in 480:
					p.test_input = {"dir": Vector2(0, -1) if "walking" in way else Vector2.ZERO, "jump": "jumping" in way and i % 41 < 3}
					await _step()
					in_it += int(_in_wall())
					past += int(p.global_position.z < 7.9 and absf(p.global_position.x - 22.0) < 0.6)
					met += int(not p._pinned_by.is_empty() or not p._went_through.is_empty())
			check(in_it == 0 and past == 0, "%s, %s, at a hatch too small for it: held up there (in the wall for %d steps, past it for %d; goods went through it for %d)" % [who, way, in_it, past, met])
		_be(it[0], Vector3(21, 0.1, 13.5))
		for i in 30:
			await _step()
		check(p._pinned_by.is_empty(), "%s, away from there: the goods are solid to it again" % who)


# A keg that comes into somebody who stands beside a wall, 17 cm a step, and stays there.
func _keg() -> void:
	var wall := {"type": "block", "pos": [0, 0, 0], "size": [8, 14, 0.15], "color": "808080"}  # Too high for an angel to climb.
	for it: Array in [["", "demon"], ["", "angel"], ["halloween/skull", "demon"], ["outhouse_prop_garden", "demon"]]:
		await _round(it[1], [wall, {"type": "prop", "prop": "dungeon/keg", "pos": [1.0, 0.02, 1.35]}])
		var keg: Node3D = main.props[0]
		var who: String = it[0] if it[0] != "" else ("somebody (%s) in their own body" % it[1])
		_be(it[0], Vector3(-2.0, 0.1, 3.0))
		for i in 20:
			await _step()
		var half: float = p.PropLib.dims(it[0]).z * 0.5 if it[0] != "" else p.shape_node.shape.radius
		var girth: float = p.PropLib.dims("dungeon/keg").z * 0.5
		var worst := 0
		for into: float in [0.05, 0.15, 0.3]:
			var to := 0.075 + half * 2.0 + 0.005 + girth - into
			keg.global_position = Vector3(1.0, 0.02, to + 1.7)
			await _step()   # (the engine only knows of it a step later)
			p.teleport_to(Vector3(1.0, 0.03, 0.075 + half + 0.005))
			for i in 50:
				keg.global_position.z = maxf(keg.global_position.z - 0.17, to)
				p.test_input = {"dir": Vector2(0.3, -1)}
				await _step()
				worst += int(_in_wall() or p.global_position.z < 0.075)
		check(worst == 0, "%s beside a wall, and a keg in them: not pushed into it (for %d steps)" % [who, worst])


# The fridge: the real one, or a demon who looks like it.
func _fridge(real: bool) -> Node3D:
	if real:
		main._spawn_prop(FRIDGE, AWAY, Vector3.ZERO)
		return main.props[-1]
	var it: Node3D = load("res://scripts/remote_player.gd").new()
	main.round_root.add_child(it)
	it.apply_state(AWAY, 0.0, FRIDGE, "demon")
	it.set_process(false)
	return it


# Puts us at `at`, at rest, and the fridge there: that first, with nobody near it. (The engine only knows of it a step later.)
func _set_down(at: Vector3, it: Node3D, there: Vector3) -> void:
	p.test_input = {}
	p.teleport_to(Vector3(-4.0, 0.0, 3.0))
	it.global_transform = Transform3D(Basis(), there)
	for i in 3:
		await _step()
	p.rotation = Vector3.ZERO
	p.pivot.rotation = Vector3.ZERO
	p.visual_root.rotation = Vector3.ZERO
	p._struggled = 0.0
	p.teleport_to(at)


# How deep is our box in it? (the deepest of these it is in by)
func _deep_in(it: Node3D) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.transform = p.shape_node.global_transform
	q.exclude = [p.get_rid()]
	for by: float in [0.2, 0.1, 0.05, 0.03]:
		q.shape = Unstick._slimmer(p.shape_node.shape, by)
		if p.get_world_3d().direct_space_state.intersect_shape(q, 16).any(func(h: Dictionary) -> bool: return h["collider"] == it):
			return by
	return 0.0


# Somebody beside a wall (at z 0) with a fridge on their other side (and a block over it, or an angel climbs it), the real one or a demon
# who looks like it. One that stands there is solid, whatever they do: 1.5 cm in them it holds them where they are, as two walls would. One
# that comes at them doesn't press them into the wall, nor lift them, on its way or come to rest in them.
func _fridges() -> void:
	for who: Array in [["", "demon"], ["", "angel"], ["crate", "demon"]]:
		await _round(who[1], [{"type": "block", "pos": [0, 0, 0], "size": [12, 14, 0.15], "color": "808080"},
				{"type": "block", "pos": [0, 3.45, 2.1], "size": [3, 3, 2], "color": "808080"}])
		var name: String = who[0] if who[0] != "" else ("somebody (%s) in their own body" % who[1])
		_be(who[0], Vector3(-4.0, 0.1, 3.0))
		for i in 20:
			await _step()
		var wide: float = p.PropLib.dims(who[0]).z if who[0] != "" else p.shape_node.shape.radius * 2.0
		var half: float = p.PropLib.dims(FRIDGE).z * 0.5
		for real: bool in [true, false]:
			var it := _fridge(real)
			var what := "a fridge" if real else "a demon who looks like a fridge"
			for how: String in ["walking", "jumping", "turning", "shoving it"]:
				var deepest := 0.0
				var off := 0
				for gap: float in ([-0.015, 0.003] if how != "shoving it" or who[0] == "" else [0.003]):   # (what a disguise is in and shoves goes by it: passed_by)
					for k in 8:
						await _set_down(Vector3(0.0, 0.0, 0.075 + 0.002 + wide * 0.5), it, Vector3(0.0, 0.0, 0.075 + 0.002 + wide + gap + half))
						p._bump_ready.clear()
						if how != "shoving it":
							p._bump_ready[it] = INF
						var at: Vector3 = p.global_position
						for i in 45:
							p.test_input = {"dir": Vector2.from_angle(TAU * k / 8.0), "jump": how == "jumping" and i % 20 < 3}
							if how == "turning" or how == "shoving it" and i > 5:
								p.look(Vector2(-10.0, 0.0))
							await _step()
							deepest = maxf(deepest, _deep_in(it))
						off += int(gap < 0.0 and how != "shoving it" and p.global_position.distance_to(at) > 0.1)
				check(deepest == 0.0 and off == 0, "%s between a wall and %s that stands there, %s: it is solid (%.2f m into it, %d got off)" % [name, what, how, deepest, off])
			var pressed := 0
			var top := 0.0
			var met := 0
			for speed: float in [2.0, 12.0]:
				for gap: float in [0.002, 0.2]:   # (at the wall already, or taken to it)
					for dir: Vector2 in [Vector2.ZERO, Vector2(0.3, -1)]:
						var to := 0.075 + gap + wide - 0.3 + half
						await _set_down(Vector3(0.0, 0.0, 0.075 + gap + wide * 0.5), it, Vector3(0.0, 0.0, to + 1.5))
						for i in 150:
							it.global_position.z = move_toward(it.global_position.z, to, speed / 60.0)
							p.test_input = {"dir": dir}
							await _step()
							pressed += int(_in_wall() or p.global_position.z < 0.075)
							top = maxf(top, p.global_position.y)
							met += int(p._pinned_by.has(it))
			check(pressed == 0 and met > 0, "%s beside a wall, and %s comes into them and stays there: not pressed into it (for %d steps; it went through them for %d)" % [name, what, pressed, met])
			check(top < 0.1, "...nor lifted (%.2f m)" % top)
			await _set_down(Vector3(0.0, 0.0, 3.0), it, AWAY)
			for i in 3:
				await _step()
			check(p._pinned_by.is_empty(), "...and it is solid to them again once it is away")
			if not real:
				it.queue_free()


# An angel who turns about at a fridge that stands by a wall (a block over it, or she would climb it), walking and running at it for ten
# seconds, hopping or not. A real one gives way, rocks, and comes back at her: what she shoves herself is never let through her.
func _at_a_fridge() -> void:
	const FACE := -4.0   # (the wall's, x)
	var size: Vector3 = p.PropLib.dims(FRIDGE)
	await _round("angel", [{"type": "block", "pos": [FACE - 0.25, 2.5, 0], "size": [0.5, 5, 16], "color": "808080"},
			{"type": "block", "pos": [FACE + size.x * 0.5, size.y + 1.55, 0], "size": [size.x, 3, 1.2], "color": "808080"}])
	for real: bool in [true, false]:
		for hops: bool in [false, true]:
			var through := 0
			for n: int in [5, 6, 16, 23]:   # (hopping, she came down on it as it rocked back, and was let through it: each of these did it once)
				seed(n)
				var it := _fridge(real)
				it.global_position = Vector3(FACE + size.x * 0.5, 0, 0)
				_be("", Vector3(FACE + 0.6, 0.03, 1.7))
				for i in 10:
					await _step()
				for i in 600:
					if i % 20 == 0:
						p.rotation.y = randf_range(-0.9, 0.9)
					if i % 21 == 0:   # (she may shove it again: that wait goes by the real clock, and this runs much faster)
						p._bump_ready.clear()
					p.sprint_stamina = 100.0
					p.test_input = {"dir": Vector2(0, -1), "run": i % 90 < 60, "jump": hops and i % 50 < 3}
					await _step()
					through += int(p._pinned_by.has(it))
				p.test_input = {}
				main.props.erase(it)
				it.free()
				await _step()
			check(through == 0, "an angel turning about at %s by a wall%s, 40 seconds: solid to her, also what she shoves herself (let through for %d steps)" % ["a fridge" if real else "a demon who looks like one", ", hopping" if hops else "", through])


# Beside a wall and a box, touching the box by a hair, and turned.
func _turns() -> void:
	await _round("demon", [{"type": "block", "pos": [0, 0, 0], "size": [8, 3, 0.15], "color": "808080"}, {"type": "prop", "prop": "dungeon/box_large", "pos": [2.0, 0.02, 1.5]}])
	var box: Node3D = main.props[0]
	for form: String in ["halloween/gravestone", "bench"]:
		_be(form, Vector3(-2.0, 0.1, 3.0))
		for i in 20:
			await _step()
		p.set_physics_process(false)
		var d: Vector3 = p.PropLib.dims(form)
		var reach: float = p.PropLib.dims("dungeon/box_large").x * 0.5
		box.global_position = Vector3(5.0, 0.02, 3.0)
		for what: String in ["a wall", "a box"]:
			p.visual_root.rotation.y = -p.rotation.y
			p._sync_shape()
			if what == "a box":
				box.global_position = Vector3(0.0, 0.02, 4.0)
				p.global_position = Vector3(0.0, 0.03, 4.0 - reach - d.z * 0.5 + 0.0008)
			else:
				p.global_position = Vector3(0.0, 0.03, 0.075 + d.z * 0.5 - 0.0008)
			await physics_frame
			var deepest := 0.0
			var from: float = p.shown_yaw()
			for i in 20:
				p._turn_by(0.117)
				p._sync_shape()
				for by: float in [0.02, 0.05, 0.1, 0.2]:
					if not p._pose_clear(Basis(Vector3.UP, p.shown_yaw()), p.global_position) and _meets_any(by):
						deepest = maxf(deepest, by)
			check(deepest == 0.0, "%s that touches %s by a hair turns, and not into it (%.2f m)" % [form, what, deepest])
			check(p.global_position.z > 0.075 and p.global_position.z < 4.0, "%s: still on this side of %s" % [form, what])
			if what == "a wall":   # (a step away from it there is room)
				p.global_position.z += d.x * 0.5
				p.visual_root.rotation.y = from - p.rotation.y
				var went := 0
				for i in 12:
					went += int(p._turn_by(0.117))
				check(went == 12, "%s with room round it turns as ever" % form)
		# (a loose box in it already is no leave to turn into the wall)
		p.visual_root.rotation.y = -p.rotation.y
		p.global_position = Vector3(0.0, 0.03, 0.075 + d.z * 0.5 + 0.002)
		box.global_position = Vector3(0.0, 0.02, p.global_position.z + d.z * 0.5 + reach - 0.3)
		await physics_frame
		var into := 0
		for i in 20:
			p._turn_by(0.117)
			p._sync_shape()
			p.force_update_transform()
			into += int(_in_wall())
		check(into == 0, "%s beside a wall, with a loose box in it: turns, and not into the wall (%d of 20)" % [form, into])
		p.set_physics_process(true)


func _meets_any(by: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = Unstick._slimmer(p.shape_node.shape, by)
	q.transform = p.shape_node.global_transform.translated(Vector3.UP * 0.02)
	q.collision_mask = 1
	q.exclude = [p.get_rid()]
	return not p.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# Shift and the mouse: the view goes all the way, and something long beside a wall doesn't swing into it.
func _mouse() -> void:
	await _round("demon", [{"type": "block", "pos": [0, 0, 0], "size": [8, 3, 0.15], "color": "808080"}])
	_be("bench", Vector3(0.0, 0.1, 3.0))
	for i in 20:
		await _step()
	var d: Vector3 = p.PropLib.dims("bench")
	Input.action_press("run")
	p.set_physics_process(false)
	for near: bool in [true, false]:
		p.global_position = Vector3(0.0, 0.03, 0.075 + d.z * 0.5 + 0.02 if near else 3.0)
		p.rotation.y = 0.0
		p.pivot.rotation.y = 0.0
		p.visual_root.rotation.y = 0.0
		p._sync_shape()
		await physics_frame
		var into := 0
		for i in 60:
			p.look(Vector2(-10.0, 0.0))
			p._sync_shape()
			into += int(_in_wall(0.02))
		var view: float = absf(wrapf(p.rotation.y + p.pivot.rotation.y, -PI, PI))
		var box: float = absf(wrapf(p.shown_yaw(), -PI, PI))
		if near:
			check(into == 0, "a bench beside a wall, turned by the mouse: not into the wall (%d of 60)" % into)
			check(view > 0.5 and box < view - 0.2, "...and the view turns all the same (%.2f, the bench %.2f)" % [view, box])
		else:
			check(absf(box - view) < 0.001 and view > 0.5, "with room round it the bench turns with the view (%.2f, %.2f)" % [view, box])
	p.set_physics_process(true)
	Input.action_release("run")


# Round things flown and rolled into the corner between a garden wall with a railing on it and the edge of a round map: none is ever on the
# other side a step later, or further on than it could have gone.
func _round_things() -> void:
	var edge := []
	edge.resize(96)
	edge.fill(0.9833)
	var mid := Vector3(16.009, 0.0, -30.109)
	await _round_map({"size": 36, "ceiling": 26, "random_props": 0, "outline": edge, "pieces": [
			{"type": "building", "kind": "garden_wall", "look": 2, "pos": [mid.x, 0, mid.z], "rot": [0, 62, 0], "size": [1.133, 1, 1]},
			{"type": "building", "kind": "gilt_balustrade", "pos": [mid.x, 1.52, mid.z], "rot": [0, 62, 0], "size": [1.133, 1, 1]}]}, "demon")
	var out := Vector3(sin(deg_to_rad(62.0)), 0.0, cos(deg_to_rad(62.0)))   # from the wall to where they start
	var on := Vector3(cos(deg_to_rad(62.0)), 0.0, -sin(deg_to_rad(62.0)))   # along it, to the edge
	for form: String in ["coffee_latte", "barrel"]:
		var through := 0
		var far := 0
		for go in 60:
			_be(form, mid + out * randf_range(0.9, 1.6) + on * randf_range(-0.6, 1.0) + Vector3.UP * randf_range(0.1, 0.6))
			for i in 100:
				if i % 25 == 0:
					p.pivot.rotation.y = atan2(out.x, out.z) + randf_range(-1.4, 0.8)
				p.hatred = 100.0
				p.test_input = {"dir": Vector2(0, -1), "run": i % 50 < 30, "jump": i % 45 < 3, "fly": go % 2 == 1 and i % 60 > 20}
				var was: Vector3 = p.global_position
				await _step()
				var by: Vector3 = p.global_position - was
				if (was - mid).dot(out) > 0.1 and (p.global_position - mid).dot(out) < 0.0 and was.y < 2.3:
					through += 1
				if Vector2(by.x, by.z).length() > 0.45:
					far += 1
		check(through == 0, "%s pressed into a corner at a wall: never through it (%d of 60)" % [form, through])
		check(far == 0, "%s: no step further than it could go (%d)" % [form, far])
	p.test_input = {}
