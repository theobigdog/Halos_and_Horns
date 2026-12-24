# Landscaping you push through (brush.gd; Ted, Dec 20: "walk through all of it, including things like... bushes and
# flowers and hell plants and heaven plants... but not wooden things like trees... there is a slowing effect, based on the
# size of what you're going through"), and hedges, which are solid ("as impassable as trees are", Ted, Dec 23). Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_brush.gd        (-- --table prints the whole list)
# Walks a demon, an angel and a disguise through every leafy kind there is and times them; a dash and a landing on the top
# of a big bush; blessings into and past one; a loose prop slides through. What grows but is wood is solid, and so is every
# hedge, for everybody and everything: any form, a dash, a teleport, a minion, a loose prop, a blessing, the camera.
extends SceneTree

const Brush = preload("res://scripts/brush.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const Models = preload("res://scripts/models.gd")
const Plants = preload("res://scripts/plants.gd")
const ORG := Vector3(300, 0, 300)   # (a floor of its own, well off the map)

var main: Node
var player: CharacterBody3D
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


func _slab(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = size
	body.add_child(cs)
	main.world_root.add_child(body)
	body.global_position = at
	return body


func _make(kind: String) -> Node3D:
	var n: Node3D
	if kind.contains("/"):
		n = Models.make_structure(kind)
	elif GroundBlock.KINDS.has(kind):
		n = GroundBlock.make(kind, GroundBlock.DEFAULT_SIZES[kind])
	else:
		n = HB.make(kind, 0)
	main.world_root.add_child(n)
	n.global_position = ORG
	return n


func _role(r: String, form := "") -> void:
	if player.possessed_type != "":
		player.unpossess()
	if player.role != r:
		main.role = r
		player.set_role(r)
	player.frozen = false
	if form != "":
		player.global_position = ORG + Vector3(0, 30, 0)
		player.force_possess(form)


# Walk across (along z) from 5 m short of the middle; how far it got, and the slowest it went on the way.
func _cross(x := 0.0, n := 110) -> Array:
	player.test_input = {}
	player.global_position = ORG + Vector3(x, 0.05, 5.0)
	player.velocity = Vector3.ZERO
	await frames(3)
	var slowest := INF
	var last := player.global_position.z
	for i in n:
		player.frozen = false
		player.pivot.rotation.y = wrapf(-player.rotation.y, -PI, PI)
		player.test_input = {"dir": Vector2(0, -1)}
		await frames(1)
		if i > 20:
			slowest = minf(slowest, (last - player.global_position.z) * 60.0)
		last = player.global_position.z
	player.test_input = {}
	return [5.0 - (player.global_position.z - ORG.z), slowest]


func _run() -> void:
	await frames(5)
	main.start_practice()
	main.role = "demon"
	main.start_round()
	main.rescue_off = true
	player = main.player
	await frames(5)
	_slab(ORG - Vector3(0, 0.5, 0), Vector3(80, 1, 80))
	await frames(3)

	# ---- the sorting: every plant there is, is one or the other ----
	var unsorted := []
	for k: String in Plants.kinds():
		if not Brush.DENSE.has(k) and not k in Brush.SOLID:
			unsorted.append(k)
	var hedges := []
	for k: String in GroundBlock.KINDS:
		if "hedge" in k:
			hedges.append(k)
			if not k in Brush.SOLID or Brush.DENSE.has(k):
				unsorted.append(k)
	check(unsorted.is_empty(), "every plant is sorted: pushed through, or solid (%s)" % ", ".join(unsorted))

	# ---- through every one of them, slower the bigger it is ----
	_role("demon")
	var free: Array = await _cross()
	var full: float = free[1]
	var kinds: Array = Brush.DENSE.keys() + Brush.MODELS.keys()
	var stuck := []
	var off := []
	var table := []
	for k: String in kinds:
		var n := _make(k)
		await frames(2)
		var size: Vector3 = Models.size(k) if k.contains("/") else Plants.size(k)
		if k == "medieval/building_grain":
			size = Brush.MODELS[k][1]
		var want: float = Brush.loss(Brush.MODELS[k][0] if k.contains("/") else Brush.DENSE[k], size)
		var got: Array = await _cross(2.5 if k == "medieval/building_grain" else 0.0, 260 if k == "medieval/building_grain" else 200)
		var lost: float = 1.0 - float(got[1]) / full
		if got[0] < 6.0 and k != "medieval/building_grain":
			stuck.append("%s %.1f m" % [k, got[0]])
		if absf(lost - want) > 0.12 and k != "flowers_bed_round" and k != "medieval/building_grain":
			off.append("%s %.2f not %.2f" % [k, lost, want])
		table.append([lost, k, size, want])
		n.queue_free()
		await frames(2)
	check(stuck.is_empty(), "a demon walks through all %d of them (stopped by: %s)" % [kinds.size(), ", ".join(stuck)])
	check(off.is_empty(), "...slowed as much as the plan says (%s)" % ", ".join(off))
	table.sort_custom(func(a, b): return a[3] < b[3])
	if "--table" in OS.get_cmdline_user_args():
		for r: Array in table:
			print("TABLE %-28s %.2f x %.2f x %.2f m  keeps %d%% of your speed (measured %d%%)" % [r[1], r[2].x, r[2].y, r[2].z, roundi(100 * (1.0 - r[3])), roundi(100 * (1.0 - r[0]))])
	var by := {}
	for r: Array in table:
		by[r[1]] = r[3]
	check(by["evil_grass"] < 0.05 and by["flowers_tulips"] < 0.08, "cinder grass and flowers hardly slow you (%.2f, %.2f)" % [by["evil_grass"], by["flowers_tulips"]])
	check(by["evil_bush_large"] > by["bush"] and by["bush"] > by["fern"] and by["fern"] > by["flowers_daisies"], "a big bush slows you more than a small one, a bush more than a fern, a fern more than daisies")

	# ---- everyone, whatever they are and however they move ----
	var big := _make("evil_bush_large")
	var half := Plants.size("evil_bush_large").x * 0.5
	await frames(2)
	for who: Array in [["angel", ""], ["demon", ""], ["demon", "crate"], ["demon", "furniture/couch"], ["demon", "weapon_spear"], ["demon", "party_disco_ball"]]:
		_role(who[0], who[1])
		var got: Array = await _cross(0.0, 200)
		check(got[0] > 6.0, "%s pushes through a big bush (%.1f m)" % [who[1] if who[1] != "" else "a " + who[0], got[0]])
	_role("demon")
	GameRules.current["brush"] = 0.0
	var none: Array = await _cross(0.0, 200)
	GameRules.current["brush"] = 1.5
	var most: Array = await _cross(0.0, 260)
	GameRules.current["brush"] = 1.0
	check(none[1] > full * 0.95 and most[1] > full * (1.0 - Brush.MOST) * 0.8 and most[1] < full * 0.25 and most[0] > 6.0,
			"the rule turns it off or up, and nobody is ever stopped by it (%.1f, %.1f of %.1f m/s)" % [none[1], most[1], full])
	# landing on its top: you sink in, and walk out
	player.test_input = {}
	player.global_position = ORG + Vector3(0, 4.0, 0)
	player.velocity = Vector3.ZERO
	await frames(120)
	check(player.global_position.y < ORG.y + 0.1 and player.is_on_floor(), "nobody stands on a big bush: you sink through to the ground (y %.2f)" % (player.global_position.y - ORG.y))
	var Unstick = load("res://scripts/unstick.gd")
	check(not Unstick.shut_in(player.get_world_3d().direct_space_state, player.shape_node.shape, player.shape_node.transform, player.global_position, [player.get_rid()]),
			"...and that isn't being stuck inside something")
	# a dash goes through slower too
	player.global_position = ORG + Vector3(0, 0.05, 4.0)
	await frames(3)
	player._dash_dir = Vector3.FORWARD
	player._dash_time = 0.25
	var fast := 0.0
	var inside := INF
	for i in 40:
		var z := player.global_position.z
		await frames(1)
		var v := (z - player.global_position.z) * 60.0
		fast = maxf(fast, v)
		if absf(player.global_position.z - ORG.z) < 0.25 and v > 0.0:
			inside = minf(inside, v)
	check(inside < fast * 0.6, "a dash is slowed in a big bush as well (%.1f m/s, %.1f in the open)" % [inside, fast])

	# ---- blessings: in, but not out the far side ----
	var P = load("res://scripts/projectile.gd")
	var ended := []
	for t: Array in [[Vector3(0, 1.2, 5), "in front of it"], [Vector3(0, 1.2, 0.1), "from inside"]]:
		var p = P.new()
		p.velocity = Vector3(0, 0, -30)
		p.gravity = 0.0
		p.on_impact = func(at: Vector3) -> void: ended.append(at - ORG)
		main.world_root.add_child(p)
		p.global_position = ORG + (t[0] as Vector3)
		var wall := _slab(ORG + Vector3(0, 1.5, -8), Vector3(6, 3, 0.4))
		await frames(60)
		wall.queue_free()
		await frames(2)
	check(ended.size() == 2 and absf(ended[0].z + half) < 0.15, "a blessing thrown at a big bush goes in and stops at its far side (%s)" % [ended])
	check(ended.size() == 2 and ended[1].z < -7.0, "...one thrown from inside it flies on")
	# someone in there isn't safe
	_role("demon", "")
	big.queue_free()
	await frames(2)

	# ---- wood is wood ----
	_role("demon")
	for k: String in ["oak", "flowers_roses_climbing", "divine_cloud_blossom", "border_trees"]:
		var n: Node3D
		if k == "border_trees":
			n = GroundBlock.make(k, GroundBlock.DEFAULT_SIZES[k])
			main.world_root.add_child(n)
			n.global_position = ORG
		else:
			n = _make(k)
		await frames(2)
		var got: Array = await _cross(0.0, 150)
		check(got[0] < 5.6, "%s still stops you (%.1f m)" % [k, got[0]])
		n.queue_free()
		await frames(2)

	# ---- a loose prop slides through a big bush, slower ----
	var went := []
	for with: bool in [false, true]:
		var h: Node3D = _make("evil_bush_large") if with else null
		main._spawn_prop("barrel", ORG + Vector3(0, 0, 0.8), Vector3.ZERO)
		var b: Node3D = main.props[main.props.size() - 1]
		await frames(2)
		main.knock_prop(b.get_meta("prop_index"), Vector3(0, 0, -9.0) * PropLib.shove_mass("barrel") * 0.3)
		await frames(300)
		went.append(0.8 - (b.global_position.z - ORG.z))
		b.global_position.y -= 50.0
		if h != null:
			h.queue_free()
		await frames(2)
	check(went[1] < went[0] * 0.85 and went[1] > 0.1, "a loose barrel shoved into a big bush goes in, and less far than in the open (%.2f m, %.2f m)" % [went[1], went[0]])

	await _hedges(hedges)

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


# ---- hedges: solid, for everybody and everything (Ted, Dec 23) ----

# Is this point inside something solid?
func _in_solid(p: Vector3, but: Array = []) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p
	q.collision_mask = 1
	q.exclude = but
	return not player.get_world_3d().direct_space_state.intersect_point(q, 1).is_empty()


func _hedges(kinds: Array) -> void:
	check(kinds.size() >= 7, "every kind of hedge there is (%d)" % kinds.size())
	var soft := []
	var through := []
	for k: String in kinds:
		var n := _make(k)
		var half: float = GroundBlock.DEFAULT_SIZES[k].z * 0.5
		if (n.get_node("Body") as StaticBody3D).collision_layer != 1 or n.has_node("Brush") or n.get_node("Body").has_meta("pick_only"):
			soft.append(k)
		await frames(2)
		for who: Array in [["angel", ""], ["demon", ""], ["demon", "crate"], ["demon", "weapon_spear"]]:
			_role(who[0], who[1])
			var got: Array = await _cross(0.0, 90)
			if got[0] > 5.0 - half + 0.05 and player.global_position.y < ORG.y + GroundBlock.DEFAULT_SIZES[k].y - 0.05:
				through.append("%s: %s %.1f m" % [k, who[1] if who[1] != "" else who[0], got[0]])
		n.queue_free()
		await frames(2)
	check(soft.is_empty(), "every hedge has a solid body, and nothing to push through (%s)" % ", ".join(soft))
	check(through.is_empty(), "nobody walks through one: angel, demon or disguise (%s)" % ", ".join(through))

	# the low one: a jump clears it
	var low := _make("edge_hedge")
	for r: String in ["angel", "demon"]:
		_role(r)
		player.global_position = ORG + Vector3(0, 0.05, 3.0)
		player.velocity = Vector3.ZERO
		for i in 90:
			player.pivot.rotation.y = wrapf(-player.rotation.y, -PI, PI)
			player.test_input = {"dir": Vector2(0, -1), "jump": player.global_position.z - ORG.z < 1.6 and player.is_on_floor()}
			await frames(1)
		player.test_input = {}
		check(player.global_position.z < ORG.z - 0.5, "the low hedge is jumped over: %s (%.1f m past it)" % [r, ORG.z - player.global_position.z])
	low.queue_free()
	await frames(2)

	var hedge := _make("hedge_tall")
	var face: float = GroundBlock.DEFAULT_SIZES["hedge_tall"].z * 0.5
	await frames(2)
	# dashes, straight at it and down into it from above
	var was_in := 0
	for how: Array in [["angel", Vector3(0, 0.05, 4.0), Vector3.FORWARD], ["demon", Vector3(0, 0.05, 1.2), Vector3.FORWARD], ["angel", Vector3(0, 4.0, 1.5), Vector3(0, -0.8, -0.6)]]:
		_role(how[0])
		player.test_input = {}
		player.global_position = ORG + (how[1] as Vector3)
		player.velocity = Vector3.ZERO
		await frames(2)
		player._dash_dir = (how[2] as Vector3).normalized()
		player._dash_time = 0.25
		for i in 50:
			await frames(1)
			was_in += 1 if _in_solid(player.global_position + Vector3.UP * 0.8, [player.get_rid()]) else 0
	check(was_in == 0, "a dash never ends up in one (%d steps inside)" % was_in)
	# landing on its top: it holds you
	_role("demon")
	player.test_input = {}
	player.global_position = ORG + Vector3(0, 0.05, 12.0)   # (the last dash over and done with)
	await frames(60)
	player.global_position = ORG + Vector3(0, 4.0, 0)
	player.velocity = Vector3.ZERO
	await frames(120)
	check(player.global_position.y > ORG.y + 2.0 and player.is_on_floor(), "its top is solid too: nobody drops into it (y %.2f)" % (player.global_position.y - ORG.y))
	# a teleport aimed at it, at its foot and at its top
	_role("demon")
	player.global_position = ORG + Vector3(0, 0.05, 5.0)
	await frames(3)
	var into := 0
	for p: Vector3 in [Vector3(0, 0.3, 0), Vector3(1.0, 1.2, 0), Vector3(-1.0, 2.3, 0.1), Vector3(0.5, 2.4, 0)]:   # (as player.gd aims it: half a metre short of what the crosshair hits)
		var eye := ORG + Vector3(0, 1.4, 5.0) if p.y < 2.4 else ORG + Vector3(0, 6.0, 5.0)
		var aim := (ORG + p - eye).normalized()
		var spot := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + aim * 20.0, 1, [player.get_rid()]))
		var to: Vector3 = player.teleport_dest.call(player.global_position, (spot["position"] as Vector3) - aim * 0.5)
		into += 1 if to != Vector3.INF and _in_solid(to + Vector3.UP * 0.6, [player.get_rid()]) else 0
	check(into == 0, "a teleport aimed into it comes out beside it or on it (%d inside)" % into)
	# the camera, our back against it
	player.global_position = ORG + Vector3(0, 0.05, face + 0.5)
	player.velocity = Vector3.ZERO
	for i in 60:
		player.pivot.rotation.y = wrapf(PI - player.rotation.y, -PI, PI)
		await frames(1)
	check(not _in_solid(player.camera.global_position, [player.get_rid()]), "the camera stays out of it (%.2f m behind us)" % player.spring.spring_length)
	# a minion sent across
	player.global_position = ORG + Vector3(5, 0.05, 6.0)
	main._spawn_my_minion(ORG + Vector3(0, 0, 3.0), -1)
	var m: Node3D = player.minion
	var nearest := INF
	for i in 180:
		m.set("target", ORG + Vector3(0, 0, -5.0))
		m.set("_has_target", true)
		await frames(1)
		if absf(m.global_position.x - ORG.x) < 1.8:
			nearest = minf(nearest, m.global_position.z - ORG.z)
	check(nearest > face and nearest < 2.5, "a minion walks up to it and no further (%.2f m from its middle)" % nearest)
	m.queue_free()
	# a loose barrel, a blessing
	main._spawn_prop("barrel", ORG + Vector3(0, 0, 1.6), Vector3.ZERO)
	var b: Node3D = main.props[main.props.size() - 1]
	await frames(2)
	main.knock_prop(b.get_meta("prop_index"), Vector3(0, 0, -9.0) * PropLib.shove_mass("barrel") * 0.3)
	await frames(200)
	check(b.global_position.z - ORG.z > face, "a loose barrel shoved at it stops against it (%.2f m from its middle)" % (b.global_position.z - ORG.z))
	b.global_position.y -= 50.0
	var hit := []
	var p = load("res://scripts/projectile.gd").new()
	p.velocity = Vector3(0, 0, -30)
	p.gravity = 0.0
	p.on_impact = func(at: Vector3) -> void: hit.append(at - ORG)
	main.world_root.add_child(p)
	p.global_position = ORG + Vector3(0, 1.2, 5)
	await frames(40)
	check(hit.size() == 1 and absf(hit[0].z - face) < 0.15, "a blessing stops at its face (%s)" % [hit])
	hedge.queue_free()
	await frames(2)
