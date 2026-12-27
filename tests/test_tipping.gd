# A disguise slides with Ctrl, goes over without, and falls off what doesn't hold it (Dec 25; tipping.gd, player.gd). Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_tipping.gd            every fourth kind of prop
#   ... -- --kinds=all        every kind there is (a few minutes)        -- --only=kinds,ctrl,...   some parts of it
#   ... -- --maps=all         a copy in the place of real props on every map (else on two)
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const Tipping = preload("res://scripts/tipping.gd")
const ORG := Vector3(300, 0, 300)
const F := Vector2(0, -1)       # (forward: -z)
const STAND := Vector2.ZERO

var main: Node
var player: CharacterBody3D
var failures := 0
var things: Array[Node] = []
var only := PackedStringArray()


func _initialize() -> void:
	seed(20261225)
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


func slab(at: Vector3, size: Vector3, turn := Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = size
	body.add_child(cs)
	main.world_root.add_child(body)
	body.rotation = turn
	body.global_position = at
	things.append(body)
	return body


func real(t: String, at: Vector3, turn := 0.0) -> Node3D:
	main._spawn_prop(t, ORG + at, Vector3(0.0, turn, 0.0))
	things.append(main.props[-1])
	return main.props[-1]


func clear() -> void:
	player.test_input = {}
	for n in things:
		if is_instance_valid(n):
			main.props.erase(n)
			n.get_parent().remove_child(n)
			n.queue_free()
	things.clear()
	slab(ORG + Vector3(0, -0.5, 0), Vector3(60, 1, 60))
	await frames(1)


func be(t: String, at := Vector3.ZERO, yaw := 0.0) -> void:
	player.test_input = {}
	if player.possessed_type != "":
		player.unpossess()
	player.velocity = Vector3.ZERO
	player.global_position = ORG + Vector3(0, 40, 0)   # (a new shape in the open: nothing pushes it aside)
	player.force_possess(t)
	player.rotation.y = 0.0
	player.pivot.rotation.y = 0.0
	player.visual_root.rotation.y = yaw
	player.velocity = Vector3.ZERO
	player.global_position = ORG + at + Vector3.UP * 0.02
	await frames(1)
	player.global_position = ORG + at + Vector3.UP * 0.02
	player.velocity = Vector3.ZERO


# These keys for n steps -> {"lean": the most it leaned, "over": it went over, "turned": the most it turned in the world}
func keys(dir: Vector2, n: int, more := {}) -> Dictionary:
	var out := {"lean": 0.0, "over": false, "roll": 0.0}
	for i in n:
		var ti := {"dir": dir}
		ti.merge(more)
		player.test_input = ti
		await frames(1)
		out["lean"] = maxf(out["lean"], player._tip.lean.length())
		out["over"] = out["over"] or player.is_tipped()
		out["roll"] = maxf(out["roll"], player._tumble.y.angle_to(Vector3.UP))
	player.test_input = {}
	return out


# Everything about how it stands: where, and how it is drawn.
func pose() -> Array:
	return [player.global_position, player.shown_yaw(), player.prop_pose(), player.shape_node.transform]


# Does it stay exactly as it is for n steps?
func still(n: int) -> bool:
	var was := pose()
	for i in n:
		await frames(1)
		if pose() != was:
			print("      (moved after %d steps: %s -> %s)" % [i, was, pose()])
			return false
	return true


# The lowest point it is drawn at, above our foot.
func low() -> float:
	var v: Node3D = player._prop_visual()
	var mid := Vector3(0.0, PropLib.height(player.possessed_type) * 0.5, 0.0)
	var out := INF
	for q in player._hull(v):
		out = minf(out, (player.prop_pose() * q).y)
	return out


func part(id: String) -> bool:
	if not only.is_empty() and not id in only:
		return false
	print("--- ", id)
	return true


func _run() -> void:
	await frames(3)
	if main.round_root == null:   # (what a round's props hang under)
		main.round_root = Node3D.new()
		main.world_root.add_child(main.round_root)
	player = main.player
	player.set_role("demon")
	var all := false
	var maps := ["restless_acre", "well_done"]
	for a in OS.get_cmdline_user_args():
		if a == "--kinds=all":
			all = true
		if a.begins_with("--maps="):
			maps = Array(DirAccess.get_files_at("res://maps")).filter(func(f): return f.ends_with(".json")).map(func(f): return f.get_basename()) if a == "--maps=all" else Array(a.trim_prefix("--maps=").split(","))
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	await clear()
	if part("ctrl"):
		await _ctrl()
	if part("walk"):
		await _walk()
	if part("hold"):
		await _hold()
	if part("still"):
		await _still()
	if part("taken"):
		await _taken()
	if part("drawn"):
		await _drawn()
	if part("room"):
		await _room()
	if part("spared"):
		await _spared()
	if part("others"):
		await _others()
	if part("kinds"):
		await _kinds(1 if all else 4)
	if part("maps"):
		for m: String in maps:
			await _on_map(m)
	print("test_tipping: %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)


# ---- Ctrl: upright, facing home, sliding, wherever it goes and however it lay
func _ctrl() -> void:
	for t: String in ["sport_basketball", "pumpkin", "apple", "party_disco_ball", "barrel", "lamp", "crate", "halloween/gravestone", "hay"]:
		if not PropLib.TYPES.has(t):
			print("      (no ", t, ")")
			continue
		await clear()
		await be(t)
		await frames(10)
		await keys(F, 40)
		var rolled: bool = player._tumble.y.angle_to(Vector3.UP) > 0.05 or player._tumble.x.angle_to(Vector3.RIGHT) > 0.05
		if Tipping.is_round(t):
			check(rolled, "%s: without Ctrl it rolls" % t)
		await keys(F, 45, {"sneak": true})
		var from := player.global_position
		var got: Dictionary = await keys(F, 40, {"sneak": true})
		check(got["roll"] < 0.01 and player._tumble.is_equal_approx(Basis()) or got["roll"] < 0.01, "%s: with Ctrl it slides upright (%.3f)" % [t, got["roll"]])
		check(from.distance_to(player.global_position) > 0.6, "%s: ...and gets along (%.2f m)" % [t, from.distance_to(player.global_position)])
		var f = PropLib.front(t)
		if f != null:
			var off := absf(wrapf(player.shown_yaw() + float(f), -PI, PI))
			check(off < 0.05, "%s: its front to the camera (%.2f off)" % [t, off])
			await keys(Vector2(1, 0), 60, {"sneak": true})
			off = absf(wrapf(player.shown_yaw() + float(f) + PI * 0.5, -PI, PI))
			check(off < 0.05, "%s: ...and turned to where it goes, to the right (%.2f off)" % [t, off])
	# up and down a slope, over an edge
	for t: String in ["pumpkin", "lamp", "crate"]:
		await clear()
		slab(ORG + Vector3(0, 0, -6), Vector3(6, 1, 12), Vector3(deg_to_rad(18), 0, 0))
		await be(t, Vector3(0, 0, 2))
		await frames(10)
		var up: Dictionary = await keys(F, 170, {"sneak": true})
		var high := player.global_position.y
		var down: Dictionary = await keys(-F, 60, {"sneak": true})
		check(high > 0.2 and up["roll"] < 0.02 and down["roll"] < 0.02, "%s: upright with Ctrl up a slope and down it (up %.2f m; %.3f, %.3f)" % [t, high, up["roll"], down["roll"]])
		await clear()
		slab(ORG + Vector3(0, 0.6, 0), Vector3(2, 1.2, 2))
		await be(t, Vector3(0, 1.2, 0))
		await frames(10)
		var over: Dictionary = await keys(F, 150, {"sneak": true})
		check(over["roll"] < 0.02 and player.global_position.y < 0.05, "%s: upright with Ctrl off an edge and down (%.3f)" % [t, over["roll"]])
	# fallen: up again, smoothly, by either key; not where there is no room to
	for key in ["sneak", "run"]:
		await clear()
		await be("lamp")
		await frames(5)
		player.shoved(Vector3(1.5, 0, 0))
		await frames(60)
		var lay: bool = player.is_tipped() and player._fit.y.y < 0.1
		var most := 0.0
		for i in 60:
			var was: Basis = player._tumble
			await keys(STAND, 1, {key: true})
			most = maxf(most, was.y.angle_to(player._tumble.y))
		check(lay and player._tumble.y.y > 0.999 and most < 0.3, "a lamp on its side: %s stands it up, smoothly (%.2f a step)" % [key, most])
	await clear()
	await be("lamp")
	await frames(5)
	player.shoved(Vector3(1.5, 0, 0))
	await frames(60)
	slab(ORG + Vector3(0, 1.0, 0), Vector3(8, 0.3, 8))
	await frames(2)
	await keys(F, 60, {"sneak": true})
	check(player.is_tipped() and player.global_position.y < 0.02, "...but not under a shelf it wouldn't fit under standing: it slides as it lies")
	check(player.global_position.z < ORG.z - 0.5, "...and gets along there (%.2f m)" % (ORG.z - player.global_position.z))


# ---- no keys but the way to go: tall, narrow ones go over
func _walk() -> void:
	for t: String in ["lamp", "furniture/lamp_standing", "halloween/gravestone", "acre_urn", "acre_lamp", "medieval/flag_blue"]:
		await clear()
		await be(t, Vector3.ZERO, PI * 0.5 if t == "medieval/flag_blue" else 0.0)
		await frames(10)
		var tap: Dictionary = await keys(F, 5)
		var after: Dictionary = await keys(STAND, 60)
		check(not tap["over"] and not after["over"] and player._tumble.y.y > 0.9999, "%s: a tap of the key leaves it standing" % t)
		await keys(F, 60)
		var back: Dictionary = await keys(-F, 60)
		await keys(STAND, 60)
		check(back["over"], "%s: turned right round at full walk, over it goes" % t)
		check(player.is_tipped() and PropLib.at_rest(t, player._tumble), "%s: ...and lies as the real one can" % t)
		check(absf(low()) < 0.03, "%s: ...on the ground (%.3f)" % [t, low()])
		check(player._fit.is_equal_approx(PropLib.lying(player._tumble)) or Tipping.is_tube(t) and absf(player._fit.y.y) < 0.01, "%s: ...its own box with it" % t)
		check(await still(120), "%s: ...and stays exactly so" % t)
		var lay: Basis = player._tumble
		var slid: Dictionary = await keys(F, 60)
		check(player.is_tipped(), "%s: moving off lying, it stays down" % t)
		if not Tipping.is_tube(t):
			check(player._tumble.y.angle_to(lay.y) < 0.01, "%s: ...and slides" % t)
		await clear()
		await be(t)
		await frames(10)
		var care := false
		for d: Vector2 in [F, -F, Vector2(1, 0), F, Vector2(-1, 0), STAND, -F, STAND]:
			var g: Dictionary = await keys(d, 40, {"sneak": true})
			care = care or g["over"] or g["roll"] > 0.02
		check(not care, "%s: with Ctrl it can be walked anywhere, turned and stopped" % t)
	for t: String in ["tiki_torch", "med_scarecrow"]:
		await clear()
		await be(t)
		await frames(10)
		var g: Dictionary = await keys(F, 90)
		check(g["over"], "%s: goes over at a brisk start" % t)
	for t: String in ["crate", "hay", "barrel", "bench", "books", "pot", "furniture/couch", "furniture/table_medium", "furniture/bed_double_A", "restaurant/oven", "dungeon/box_small", "city/box_A"]:
		if not PropLib.TYPES.has(t):
			print("      (no ", t, ")")
			continue
		await clear()
		await be(t)
		await frames(10)
		var worst := 0.0
		for d: Vector2 in [F, -F, Vector2(1, 0), Vector2(-1, 0), STAND, F, STAND]:
			worst = maxf(worst, (await keys(d, 40))["roll"])
		player.queue_jump()
		worst = maxf(worst, (await keys(F, 60))["roll"])
		check(worst < 0.001, "%s: on flat ground it never leaves it (%.3f)" % [t, worst])
	# a jump: tall ones may go over when they land running, straight up and down they don't
	await clear()
	await be("lamp")
	await frames(10)
	player.queue_jump()
	var hop: Dictionary = await keys(STAND, 80)
	check(not hop["over"], "a lamp hopping on the spot stays up")
	# into a wall at full walk
	slab(ORG + Vector3(0, 1.5, -5), Vector3(10, 3, 1))
	await be("lamp")
	await frames(10)
	var wall: Dictionary = await keys(F, 90)
	check(wall["lean"] > 0.02, "a lamp walked into a wall rocks (%.2f)" % wall["lean"])
	check(player.global_position.z > ORG.z - 4.5 + 0.29, "...and stays this side of it")


# ---- what holds it up
func _hold() -> void:
	# (the picture: a hay bale across the top of a pumpkin)
	for t: String in ["hay", "crate", "lamp", "pumpkin", "furniture/couch"]:
		for off: Vector3 in [Vector3.ZERO, Vector3(0.12, 0, 0.05)]:
			await clear()
			var under := real("pumpkin", Vector3.ZERO)
			await be(t, Vector3(0, PropLib.height("pumpkin"), 0) + off)
			var h: float = player.global_position.y
			await keys(STAND, 100, {"sneak": true})
			check(absf(player.global_position.y - h) < 0.05 and player._tumble.is_equal_approx(Basis()), "%s on a pumpkin (%s): Ctrl holds it there" % [t, off])
			await frames(150)
			check(player.global_position.y < 0.05, "%s on a pumpkin (%s): let go, off it comes (%.2f m up)" % [t, off, player.global_position.y])
			var out := Vector2(player.global_position.x - under.global_position.x, player.global_position.z - under.global_position.z).length()
			check(out > 0.4 and PropLib.at_rest(t, player._tumble) and absf(low()) < 0.03, "...beside it, lying as it can (%.2f m)" % out)
			if off != Vector3.ZERO:
				var way := Vector2(player.global_position.x - ORG.x, player.global_position.z - ORG.z).normalized()
				check(way.dot(Vector2(off.x, off.z).normalized()) > 0.6, "...on the side it hung over (%.2f)" % way.dot(Vector2(off.x, off.z).normalized()))
			check(await still(60), "...and still")
	# over the edge of a table: held till its middle is past it
	for t: String in ["crate", "hay", "lamp", "furniture/lamp_standing", "barrel", "restaurant/oven", "furniture/couch", "pot"]:
		var half: float = Tipping.half_along(t, Basis(), Vector2(1, 0))
		await clear()
		slab(ORG + Vector3(-2, 0.5, 0), Vector3(4, 1, 4))
		await be(t, Vector3(-minf(half * 0.3, 0.15), 1.0, 0))
		await frames(20)
		check(await still(240) and absf(player.global_position.y - 1.0) < 0.02, "%s: with its middle over the table it stays exactly" % t)
		await be(t, Vector3(half * 0.35, 1.0, 0))
		await frames(170)
		check(player.global_position.y < 0.05 and player.global_position.x > ORG.x + 0.05, "%s: with its middle past the edge it goes down (%.2f m up)" % [t, player.global_position.y])
		check(PropLib.at_rest(t, player._tumble) and absf(low()) < 0.03, "...and lies as it can (%.3f)" % low())
	# Shift: upright, but off it slides all the same
	await clear()
	slab(ORG + Vector3(-2, 0.5, 0), Vector3(4, 1, 4))
	await be("crate", Vector3(0.2, 1.0, 0))
	var g: Dictionary = await keys(STAND, 150, {"run": true})
	check(player.global_position.y < 0.05 and g["roll"] < 0.05, "a crate past the edge with Shift held: down, upright")


# ---- standing fairly it doesn't move, ever
func _still() -> void:
	var on := {
		"ground": func(): return Vector3.ZERO,
		"slope 12": func(): slab(ORG + Vector3(0, 0, 0), Vector3(8, 1, 8), Vector3(deg_to_rad(12), 0, 0)); return Vector3(0, 0.6, 0),
		"slope 30": func(): slab(ORG + Vector3(0, 0, 0), Vector3(8, 1, 8), Vector3(deg_to_rad(30), 0, deg_to_rad(8))); return Vector3(0, 1.0, 0),
		"slope 45": func(): slab(ORG + Vector3(0, 0, 0), Vector3(8, 1, 8), Vector3(deg_to_rad(45), 0, 0)); return Vector3(0, 1.3, 0),
		"shelf": func(): slab(ORG + Vector3(0, 1.2, 0), Vector3(1.4, 0.05, 0.5)); return Vector3(0.1, 1.23, 0.0),
		"crate": func(): real("crate", Vector3.ZERO); return Vector3(0.1, 0.9, 0.05),
		"two pumpkins": func(): real("pumpkin", Vector3(-0.4, 0, 0)); real("pumpkin", Vector3(0.45, 0, 0)); return Vector3(0, 0.67, 0),
		"stairs": func():
			for i in 6:
				slab(ORG + Vector3(0, 0.1 + 0.2 * i, -0.3 * i), Vector3(3, 0.2, 0.3 * (1 + 0)))
				slab(ORG + Vector3(0, 0.1 * i, -0.3 * i - 1.0), Vector3(3, 0.2 * i + 0.2, 2.0 - 0.3))
			return Vector3(0, 0.9, -0.75),
		"rail": func(): slab(ORG + Vector3(0, 0.5, 0), Vector3(3, 1.0, 0.06)); return Vector3(0, 1.0, 0),
		"two rails": func(): slab(ORG + Vector3(0, 0.5, -0.2), Vector3(3, 1.0, 0.04)); slab(ORG + Vector3(0, 0.5, 0.2), Vector3(3, 1.0, 0.04)); return Vector3(0, 1.0, 0),
		"curb": func(): slab(ORG + Vector3(-2, 0.07, 0), Vector3(4, 0.14, 4)); return Vector3(0.05, 0.14, 0),
	}
	for where: String in on:
		for t: String in ["crate", "hay", "lamp", "barrel", "pumpkin", "furniture/couch", "books", "halloween/gravestone"]:
			await clear()
			var at: Vector3 = on[where].call()
			await frames(2)
			await be(t, at)
			var settles := 60 if where.begins_with("slope") or where == "ground" else 200
			await frames(settles)
			var here := player.global_position
			var ok: bool = await still(400)
			var gone := Vector2(here.x - ORG.x - at.x, here.z - ORG.z - at.z).length()
			check(ok, "%s on the %s: not a hair in 400 steps" % [t, where])
			if where not in ["rail", "two pumpkins", "two rails", "curb", "shelf", "stairs", "crate"]:
				check(gone < 0.05, "%s on the %s: ...and where it was put (%.3f)" % [t, where, gone])
	# the map's own ground, uneven
	await clear()


# ---- no room to go over: it rocks back, and never through anything
func _room() -> void:
	for t: String in ["lamp", "furniture/lamp_standing", "halloween/gravestone"]:
		await clear()
		slab(ORG + Vector3(0.0, 1.5, -1.0), Vector3(10, 3, 0.2))
		slab(ORG + Vector3(0.0, 1.5, 1.0), Vector3(10, 3, 0.2))
		await be(t)
		await frames(5)
		var over := false
		for i in 6:
			over = over or (await keys(F if i % 2 == 0 else -F, 25))["over"]
		await frames(120)
		var half: float = PropLib.dims(t).z * 0.5
		check(absf(player.global_position.z - ORG.z) < 0.92 - half and absf(player.global_position.y) < 0.02, "%s between two walls: inside them" % t)
		check(player._pose_clear(Basis(Vector3.UP, player.shown_yaw()) * player._fit, player.global_position), "%s: ...its box clear of both" % t)
		check(await still(60), "%s: ...and still" % t)
	# a low roof over it, props close by, a disguise close by
	await clear()
	real("crate", Vector3(0, 0, -1.1))
	real("crate", Vector3(0, 0, 1.1))
	real("crate", Vector3(1.1, 0, 0))
	real("crate", Vector3(-1.1, 0, 0))
	await be("lamp")
	await frames(5)
	for i in 8:
		await keys([F, -F, Vector2(1, 0), Vector2(-1, 0)][i % 4], 20)
	await frames(60)
	check(not player.is_tipped() and player._tumble.y.y > 0.999 and Vector2(player.global_position.x - ORG.x, player.global_position.z - ORG.z).length() < 0.6, "a lamp in among crates rocks, and stands")


# ---- what the new rules must leave alone
func _spared() -> void:
	# taken over where it hangs, or lies half over an edge: exactly there till its player moves
	await clear()
	slab(ORG + Vector3(-2, 0.5, 0), Vector3(4, 1, 4))
	var c := real("crate", Vector3(0.12, 1.0, 0))
	await frames(5)
	player.test_input = {}
	if player.possessed_type != "":
		player.unpossess()
	player.become_possessed("crate", c.global_position, 0.0, int(c.get_meta("prop_index")))
	await frames(5)
	check(await still(200), "a real crate past the edge, taken over: it stays as the real one stood")
	player._leave_possessed()
	var hung := ""
	for t: String in PropLib.type_names():
		if PropLib.is_fixed(t):
			hung = t
			break
	if hung != "":
		player.unpossess()
		player.become_possessed(hung, ORG + Vector3(0, 2.0, 0), 0.0, -1)
		await frames(3)
		var ok: bool = await still(120)
		var was := pose()
		for i in 30:
			player.test_input = {"sneak": true}
			await frames(1)
		check(ok and pose() == was and player.hanging, "%s hangs where it hung, with Ctrl as well" % hung)
		player.test_input = {}
	# flying (in the open, and not frozen: it used to stand stuck in the crate above, and never took off)
	await clear()
	await be("lamp")
	await frames(5)
	player.loadout["demon"] = ["possess", "fly"]
	player.hatred = 100.0
	var froze: bool = player.frozen
	player.frozen = false
	var up: Dictionary = await keys(Vector2.ZERO, 10, {"fly": true})
	var fly: Dictionary = await keys(F, 40, {"fly": true})
	check(player.flying and player.global_position.y > 1.0 and up["lean"] < 0.001 and fly["lean"] < 0.001, "a lamp flying doesn't rock (%.3f, %.1f m up)" % [maxf(up["lean"], fly["lean"]), player.global_position.y])
	player.frozen = froze
	# carried by a floor that moves: that alone neither rocks nor slides it
	await clear()
	await be("lamp")
	await frames(10)
	var tip = player._tip
	var v := 0.0
	for i in 120:
		v = 6.0 if i % 40 < 20 else -6.0   # (a belt that starts, stops and turns back in one step)
		var by := Vector3(v / 60.0, 0, 0)
		player.global_position += by
		player._last_pose_pos += by
		tip.step(player, 1.0 / 60.0, false, false, player._tumble, by)
	check(tip.lean == Vector2.ZERO and not tip.off, "a floor that jerks about under it (floor_moved) doesn't rock it")


# ---- everybody else sees the same
func _others() -> void:
	var other: Node3D = load("res://scripts/remote_player.gd").new()
	other.role = "demon"
	main.world_root.add_child(other)
	for t: String in ["lamp", "halloween/gravestone", "barrel", "pumpkin"]:
		await clear()
		slab(ORG + Vector3(-2, 0.5, 0), Vector3(4, 1, 4))
		await be(t, Vector3(-0.6, 1.0, 0))
		await frames(10)
		other.apply_state(player.global_position, 0.0, t, "demon")
		var worst := 0.0
		var turned := 0.0
		for i in 160:
			player.test_input = {"dir": Vector2(1, 0) if i < 40 else (Vector2(-1, 0) if i < 60 else STAND)}
			await frames(1)
			var said: Transform3D = load("res://scripts/net_game.gd")._clean_pose(player.prop_pose(), t)
			other.set_pose(said)
			var seen: Transform3D = other._pose_to
			var mid := Vector3(0.0, PropLib.height(t) * 0.5, 0.0)
			worst = maxf(worst, ((seen * mid) - (player.prop_pose() * mid)).length())
			turned = maxf(turned, seen.basis.get_rotation_quaternion().angle_to(player.prop_pose().basis.get_rotation_quaternion()))
		check(worst < 0.02 and turned < 0.01, "%s going over an edge: others are shown just that (%.3f m, %.3f)" % [t, worst, turned])
		player.test_input = {}
	other.queue_free()


# ---- taken over where it stands partly in something (Dec 26: an outhouse with its roof in a tree line's leaves): there it stays,
# standing or in the air as we take it. When what it stood on goes, down it comes
func _taken() -> void:
	const T := "outhouse_prop_barn"
	for over: bool in [false, true]:
		for in_air: bool in [false, true]:
			await clear()
			if over:   # (22 cm into its top, which presses it down)
				slab(ORG + Vector3(1.55, 3.2, 0.3), Vector3(2, 2, 2), Vector3(0, 0.5, 0))
			else:      # (20 cm into its side)
				slab(ORG + Vector3(1.38, 1.0, 0.3), Vector3(2, 2, 2))
			await be("crate", Vector3(-3, 3.0 if in_air else 0.0, 0))
			await frames(3 if in_air else 30)
			var stood := player.is_on_floor()
			player.become_possessed(T, ORG, 0.0, -1)
			var most := 0.0
			for i in 90:
				await frames(1)
				most = maxf(most, player.global_position.distance_to(ORG))
			check(stood != in_air and most < 0.001, "%s with something in its %s, taken over %s: it stays where it stood (%.4f m)" % [T, "top" if over else "side", "from the air" if in_air else "standing", most])
			if not over:
				await keys(Vector2(-1, 0), 60)
				check(player.global_position.x < ORG.x - 1.0 and absf(player.global_position.y - ORG.y) < 0.02, "...and walks off (%s)" % (player.global_position - ORG))
	for tall: float in [0.05, 0.6]:
		await clear()
		var under := slab(ORG + Vector3(0, tall * 0.5, 0), Vector3(3, tall, 3))
		await frames(2)
		player.become_possessed("crate", ORG + Vector3(0, tall, 0), 0.0, -1)
		await frames(30)
		var up := player.global_position.y - ORG.y
		things.erase(under)
		under.free()
		await frames(60)
		check(absf(up - tall) < 0.002 and absf(player.global_position.y - ORG.y) < 0.01, "a crate taken over %.2f m up: it stays (%.3f), and comes down when what it stood on goes (%.3f)" % [tall, up, player.global_position.y - ORG.y])


# ---- as it is drawn, on the way down: on the floor all along (not floating, not sunk), and falling off something it never jumps
func _drawn() -> void:
	await clear()
	for t: String in ["furniture/lamp_standing", "halloween/gravestone", "lamp"]:
		var worst := 0.0
		var over := false
		for way: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0)]:
			await be(t, Vector3(0, 0.02, 0))
			await frames(12)
			for i in 130:
				player.test_input = {"dir": way if i < 40 else -way if i < 68 else Vector2.ZERO}
				await frames(1)
				if player.is_on_floor():
					worst = maxf(worst, absf(low()))
			over = over or player.is_tipped()
		check(over and worst < 0.05, "%s: going over (%s) it is drawn on the floor all the way (%.3f m off it at most)" % [t, over, worst])
	for off: Vector3 in [Vector3(0.1, 0, 0.12), Vector3(-0.2, 0, 0.05), Vector3(0.0, 0, -0.25)]:
		await clear()
		real("pumpkin", Vector3.ZERO)
		await frames(3)
		await be("hay", Vector3(0, PropLib.height("pumpkin") + 0.02, 0) + off)
		var was := INF
		var up := 0.0
		var sunk := 0.0
		var on_it: bool = player.global_position.y > PropLib.height("pumpkin") - 0.1
		for i in 130:
			await frames(1)
			var y := player.global_position.y + low()
			up = maxf(up, y - was)
			sunk = maxf(sunk, -y)
			was = y
		check(on_it and player.global_position.y < 0.05 and up < 0.05 and sunk < 0.03, "hay coming off a pumpkin (%s): it only ever falls as it is drawn (up %.3f in a step, %.3f into the ground)" % [off, maxf(up, 0.0), sunk])
	await clear()


# ---- on the maps: a copy put exactly where a real prop stands (on the ground, terrain, a shelf, another prop) stays there as
# it does, and doesn't move a hair: nothing about what holds it up may tell the two apart
func _on_map(m: String) -> void:
	main.load_map(load("res://scripts/map_data.gd").load_file("res://maps/%s.json" % m))
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main._start_hunting()
	main.time_left = 100000.0
	main.rescue_off = true
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	await frames(30)
	var stand: Array = main.props.filter(func(p) -> bool: return is_instance_valid(p) and p.global_basis.y.y > 0.9995 and not PropLib.is_fixed(p.get_meta("prop_type")))
	var n := 0
	var fell := []
	var crept := []
	var sunk := 0
	var every := maxi(1, stand.size() / 60)
	for i in range(0, stand.size(), every):
		var p: Node3D = stand[i]
		var t: String = p.get_meta("prop_type")
		var at := p.global_position
		var yaw := p.global_rotation.y
		p.collision_layer = 0
		player.test_input = {}
		player.unpossess()
		player.velocity = Vector3.ZERO
		player.global_position = at + Vector3.UP * 60.0
		player.force_possess(t)
		player.rotation.y = 0.0
		player.visual_root.rotation.y = yaw
		player.velocity = Vector3.ZERO
		player.global_position = at + Vector3.UP * 0.01
		player._sync_shape()
		if not _room_there():   # (the map has this one part way into a wall or the ground: a body is pushed out of there, as ever)
			sunk += 1
			p.collision_layer = 1
			continue
		var off := false
		var put := at
		for k in 100:
			await frames(1)
			if k == 4:
				put = player.global_position   # (pushed clear of what it touches: that is its body, as ever)
			off = off or player._tip.off or player._tip.busy()
		n += 1
		if off:
			fell.append("%s at %s, %.2f m from there" % [t, at.snapped(Vector3.ONE * 0.01), put.distance_to(player.global_position)])
		elif player.is_on_floor() and not await still(40):   # (one half in a wall, as some real ones lie, hangs there: unstick.gd's)
			crept.append("%s at %s" % [t, at.snapped(Vector3.ONE * 0.01)])
		p.collision_layer = 1
	for f in fell:
		print("      fell: ", f)
	for f in crept:
		print("      crept: ", f)
	check(n >= 20 and fell.is_empty() and crept.is_empty(), "%s: %d copies in real props' places stay put, still (%d fell off, %d crept; %d left out: no room for a body)" % [m, n, fell.size(), crept.size(), sunk])


func _room_there() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = player.shape_node.shape
	q.transform = player.shape_node.global_transform.translated(Vector3.UP * 0.03)
	q.collision_mask = player.collision_mask
	q.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# ---- a broad sample of all there is
func _kinds(every: int) -> void:
	var bad := {}
	var n := 0
	var fell := 0
	var list := PropLib.type_names()
	for i in range(0, list.size(), every):
		var t: String = list[i]
		n += 1
		await clear()
		await be(t)
		await frames(25)
		var here := player.global_position
		if not await still(20):
			bad[t] = "creeps where it stands"
			continue
		if not player._tumble.is_equal_approx(Basis()) and not Tipping.is_round(t):
			bad[t] = "doesn't stand"
			continue
		await keys(F, 45)
		await keys(-F, 45)
		await keys(Vector2(1, 0), 30)
		await frames(100)
		if player.is_tipped() and not Tipping.is_round(t):
			fell += 1
			if Tipping.easy(t, Vector2(1, 0)) + Tipping.easy(t, Vector2(0, 1)) + Tipping.easy(t, Vector2(-1, 0)) + Tipping.easy(t, Vector2(0, -1)) <= 0.0:
				bad[t] = "went over, and should not"
				continue
		if not PropLib.at_rest(t, player._tumble):
			bad[t] = "doesn't lie at rest"
			continue
		if absf(low()) > 0.05:
			bad[t] = "floats or sinks: %.3f" % low()
			continue
		if absf(player.global_position.y - here.y) > 0.01:
			bad[t] = "not on the ground: %.3f" % player.global_position.y
			continue
		if not await still(20):
			bad[t] = "creeps after moving"
			continue
		var g: Dictionary = await keys(F, 45, {"sneak": true})
		g = await keys(Vector2(1, 0), 20, {"sneak": true})
		if g["roll"] > 0.03:
			bad[t] = "not upright with Ctrl: %.3f" % g["roll"]
	for t in bad:
		print("      ", t, ": ", bad[t])
	check(bad.is_empty(), "%d kinds stood, went over (%d of them), lay still and slid as they should (%d did not)" % [n, fell, bad.size()])
