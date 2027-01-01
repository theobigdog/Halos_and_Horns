# Hanging cloth is cloth (Ted, Jan 1: the banners of The Undercroft "act like a solid object and you can't run through it... more like fabric"). Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_cloth.gd
# The dungeon's hanging banners, the opera house's side drapes and the street banner of Everything Must Go: an angel, a demon, a disguise, a loose prop,
# a throw and the camera go through, Creative can still click them, their rods are solid. And the cloth gives way to the one whose game this is, to nobody else.
extends SceneTree

const HB = preload("res://scripts/hollow_buildings.gd")
const Models = preload("res://scripts/models.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Dungeon = preload("res://scripts/refined_dungeon.gd")
const ORG := Vector3(300, 0, 300)

var main: Node
var player: CharacterBody3D
var failures := 0


func _initialize() -> void:
	seed(20270101)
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


# How far somebody who walks at it from 3 m before it gets in 90 steps.
func _cross() -> float:
	player.test_input = {}
	player.global_position = ORG + Vector3(0, 0.05, 3.0)
	player.velocity = Vector3.ZERO
	await frames(3)
	for i in 90:
		player.frozen = false
		player.pivot.rotation.y = wrapf(-player.rotation.y, -PI, PI)
		player.test_input = {"dir": Vector2(0, -1)}
		await frames(1)
	player.test_input = {}
	return 3.0 - (player.global_position.z - ORG.z)


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ORG + from, ORG + to, 1))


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

	# [name, how to make it, its middle's height at which one meets it, where its rod is (or ZERO)]
	var all := []
	for id: String in Dungeon.BUILDERS:
		if "/banner_" in id:
			all.append([id, func() -> Node3D: return Models.make_structure(id), 0.5, Vector3(0.0, 2.34, 0.03)])
	check(all.size() == 14, "the dungeon's hanging banners: %d" % all.size())
	all.append(["five banners in a row", func() -> Node3D: return Models.make_row("dungeon/banner_red", Vector3.ONE, 5, 1, 0, true), 0.5, Vector3(0.0, 2.34, 0.03)])
	all.append(["banner_red, half again as big", func() -> Node3D: return Models.make_structure("dungeon/banner_red", Vector3(1.5, 1.5, 1.5)), 0.5, Vector3(0.0, 3.51, 0.045)])
	all.append(["choir_drape", func() -> Node3D: return HB.make("choir_drape", 0), 1.0, Vector3(0, 5.96, 0)])
	all.append(["sale_banner", func() -> Node3D: return HB.make("sale_banner", 0), 4.3, Vector3.ZERO])
	var stopped := []
	var thrown := []
	var seen := []
	var clicked := []
	var rods := []
	for e: Array in all:
		var n: Node3D = e[1].call()
		main.world_root.add_child(n)
		n.global_position = ORG + (Vector3(0, 0.2, 0) if e[3] != Vector3.ZERO and e[0] != "choir_drape" else Vector3.ZERO)
		var lift := n.global_position.y
		await frames(2)
		if "shield" in str(e[0]):   # (what hangs on it is iron: past it on the left)
			n.global_position.x += 0.45
		if e[0] != "sale_banner":
			for who: Array in [["angel", ""], ["demon", ""], ["demon", "crate"], ["demon", "barrel"]]:
				if who[1] != "" and not str(e[0]) in ["dungeon/banner_thin_red", "choir_drape"]:
					continue
				_role(who[0], who[1])
				var got: float = await _cross()
				if got < 4.5:
					stopped.append("%s: %s %.1f m" % [e[0], who[1] if who[1] != "" else who[0], got])
		# a throw, and the camera's look from behind somebody: both are rays and balls on the world's own layer
		for x: float in [0.0, 0.15]:
			if not _ray(Vector3(x, lift + e[2], 2), Vector3(x, lift + e[2], -2)).is_empty():
				seen.append(e[0])
		player.global_position = ORG + Vector3(20, 0.1, 20)
		var P = load("res://scripts/projectile.gd")
		var p = P.new()
		var ended := []
		p.velocity = Vector3(0, 0, -30)
		p.gravity = 0.0
		p.on_impact = func(at: Vector3) -> void: ended.append(at - ORG)
		main.world_root.add_child(p)
		p.global_position = ORG + Vector3(0, lift + e[2], 4)
		var wall := _slab(ORG + Vector3(0, 3, -6), Vector3(6, 6, 0.4))
		await frames(40)
		wall.queue_free()
		if ended.is_empty() or ended[0].z > -5.0:
			thrown.append("%s %s" % [e[0], ended])
		if e[3] != Vector3.ZERO and _ray((e[3] as Vector3) + Vector3(0, lift + 0.5, 0), (e[3] as Vector3) + Vector3(0, lift - 0.3, 0)).is_empty():
			rods.append(e[0])
		HB.Plants.pickable(n)
		await frames(2)
		var hit := _ray(Vector3(0, lift + e[2], 2), Vector3(0, lift + e[2], -2))
		if hit.is_empty() or not n.is_ancestor_of(hit["collider"]):
			clicked.append(e[0])
		n.queue_free()
		await frames(2)
	check(stopped.is_empty(), "angel, demon, crate and barrel run through every one %s" % [stopped])
	check(seen.is_empty(), "nothing in the way of a look or the camera %s" % [seen])
	check(thrown.is_empty(), "a throw flies through %s" % [thrown])
	check(rods.is_empty(), "what they hang from is solid %s" % [rods])
	check(clicked.is_empty(), "Creative clicks on the cloth %s" % [clicked])

	# a loose prop slides as far as without it
	_role("angel")
	player.global_position = ORG + Vector3(20, 0.1, 20)
	var went := []
	for with: bool in [false, true]:
		var b: Node3D = Models.make_structure("dungeon/banner_red") if with else null
		if with:
			main.world_root.add_child(b)
			b.global_position = ORG + Vector3(0, 0.2, 0)
		main._spawn_prop("crate", ORG + Vector3(0, 0, 0.9), Vector3.ZERO)
		var c: Node3D = main.props[main.props.size() - 1]
		await frames(2)
		main.knock_prop(c.get_meta("prop_index"), Vector3(0, 0, -9.0) * PropLib.shove_mass("crate"))
		await frames(240)
		went.append(0.9 - (c.global_position.z - ORG.z))
		c.global_position.y -= 50.0
		if with:
			b.queue_free()
		await frames(2)
	check(went[0] > 0.9 and absf(went[1] - went[0]) < 0.02, "a loose crate slides under and through it as in the open (%.2f m, %.2f m)" % went)

	if ResourceLoader.exists("res://scripts/cloth_give.gd"):
		await _gives()
	else:
		check(false, "the cloth gives way")
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


# The cloth gives way to us alone.
func _gives() -> void:
	var Give = load("res://scripts/cloth_give.gd")
	var b: Node3D = Models.make_structure("dungeon/banner_red")
	main.world_root.add_child(b)
	b.global_position = ORG + Vector3(0, 0.3, 0)
	check(Give._all.size() >= 3, "its cloth, lace and cords give way (%d materials)" % Give._all.size())
	check(Give._all.all(func(m: ShaderMaterial) -> bool: return "vec3 give(vec3 v, mat4 m)" in m.shader.code and "VERTEX = g;" in m.shader.code and "lp = VERTEX;" in m.shader.code), "...in their own shaders, patterns and all")
	# one off the disk wears materials of its own: it has to be told all the same
	var Finished = load("res://scripts/finished_pieces.gd")
	var made := func() -> Node3D: return Models.make_structure("dungeon/banner_red")
	var data = load("res://scripts/finished_writer.gd").write(made, made)
	check(data is Array, "a banner can be written down for the next time")
	if data is Array:
		var back: Node = Finished.read(data, {})
		var own := 0
		var deaf := []
		for mi: MeshInstance3D in back.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count() if mi.mesh != null else 0:
				var w := mi.get_active_material(i) as ShaderMaterial
				if w == null or w.shader == null or not "vec3 give(vec3 v, mat4 m)" in w.shader.code:
					continue
				own += 0 if w in Give._all else 1
				for u in w.shader.get_shader_uniform_list():
					if u["name"] in ["cloth_who", "cloth_way", "cloth_late"] and not w in Give._all and not u["name"] in deaf:
						deaf.append(u["name"])
		check(own >= 3, "...and back off the disk its cloth is in materials of its own (%d)" % own)
		check(deaf.is_empty(), "...which are told where we are like any other (on their own: %s)" % [deaf])
		back.free()
	_role("demon")
	await _cross()
	var way: Vector4 = Give.way
	var who: Vector4 = Give.who
	check(way.w > 0.9 and way.y < -0.9, "it knows where its own player is going (%s)" % way)
	check(Vector3(who.x, who.y, who.z).distance_to(player.global_position) < 0.3, "...and is")
	# turned right round in one step: it follows within a quarter of a second
	Give._way = Vector2(0, 1)
	Give._much = 1.0
	var at: Vector3 = Give._last
	for i in 15:
		at.z -= 0.1
		Give.feel(at, 0.35, 1.8, true, 1.0 / 60.0)
	check(Give._way.y < -0.8, "...also when they turn right round (%s)" % Give._way)
	# a crate, a decoy, a bot: nothing of theirs gets there
	player.global_position = ORG + Vector3(20, 0.1, 20)
	await frames(30)
	who = Give.who
	main._spawn_prop("crate", ORG + Vector3(0, 0, 0.9), Vector3.ZERO)
	main.knock_prop(main.props[main.props.size() - 1].get_meta("prop_index"), Vector3(0, 0, -7.0))
	await frames(60)
	check(who.is_equal_approx(Give.who), "a crate sliding through doesn't stir it")
	var src := FileAccess.get_file_as_string("res://scripts/cloth_give.gd")
	var asks := []
	for w: String in ["get_nodes_in_group", "RemotePlayer", "remote", "minion", "intersect", "get_overlapping", "net."]:
		for line in src.split("\n"):
			if w in line and not line.strip_edges().begins_with("#"):
				asks.append(line.strip_edges())
	check(asks.is_empty(), "its script never asks who else is there %s" % [asks])
	var callers := []
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd") and f != "cloth_give.gd":
			var t := FileAccess.get_file_as_string("res://scripts/" + f)
			if "ClothGive.feel(" in t or "cloth_give.gd\").feel(" in t:
				callers.append(f)
	check(callers == ["player.gd"], "only the player's own body tells it anything %s" % [callers])
	b.queue_free()
