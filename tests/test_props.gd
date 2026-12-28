# Loose props getting shoved about (knock.gd), plus the graphics settings and music
# hookup, in practice mode.
#   godot --headless -s res://tests/test_props.gd
extends SceneTree

const Graphics = preload("res://scripts/graphics.gd")
const Effects = preload("res://scripts/effects.gd")
const Models = preload("res://scripts/models.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const MapData = preload("res://scripts/map_data.gd")
const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const PlayerBody = preload("res://scripts/player.gd")

var main: Node
var failures := 0


func _initialize() -> void:
	seed(20261117)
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


# Put a fresh prop of this type on open ground, well clear of everything else.
func place(type_name: String, at: Vector3) -> StaticBody3D:
	for prop in main.props:
		if is_instance_valid(prop) and prop.visible and prop.global_position.distance_to(at) < 3.5:
			prop.global_position += Vector3(0, -50, 0)   # out of the way
	main._spawn_prop(type_name, Vector3(at.x, main.ground_below(at + Vector3.UP * 3.0).y, at.z), Vector3.ZERO)
	return main.props[main.props.size() - 1]


func at_rest(prop: Node) -> bool:
	var k = prop.get_node_or_null("Knock")
	return k == null or not k.is_physics_processing()


func wait_rest(prop: Node, max_frames := 600) -> void:
	for i in max_frames:
		if at_rest(prop):
			return
		await physics_frame


func _slab(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	main.world_root.add_child(body)
	body.global_position = at
	return body


# Done with its last shove (knock.gd keeps where it thinks the prop is until it lets go): moved by hand from here.
func _unknock(prop: Node) -> void:
	var k = prop.get_node_or_null("Knock")
	if k:
		k.free()


func _bounds(n: Node, xf: Transform3D) -> AABB:
	if n is Node3D:
		xf = xf * (n as Node3D).transform
	var out := AABB()
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out = xf * (n as MeshInstance3D).get_aabb()
	for c in n.get_children():
		var b := _bounds(c, xf)
		if b.size != Vector3.ZERO:
			out = b if out.size == Vector3.ZERO else out.merge(b)
	return out


func upright(prop: Node3D) -> bool:
	return prop.global_transform.basis.y.normalized().dot(Vector3.UP) > 0.95


# The solid part of this bell is where the bell is, and nowhere else; it goes along as it swings, and someone moving into it rings it.
func _bell_hangs(bell: Node3D, where: String) -> void:
	var what := "the %s bell %s" % ["cloister's" if bell.scale.x > 1.0 else "school's", where]
	var hits := func(at: Vector3) -> bool:
		var q := PhysicsPointQueryParameters3D.new()
		q.position = at
		return bell.get_world_3d().direct_space_state.intersect_point(q).any(func(h): return h["collider"].name == "BellBody")
	var inside := Vector3(0, -0.5, 0)
	check(bell.global_position.distance_to(bell.position) > 5.0 and hits.call(bell.global_transform * inside), "%s is solid where it hangs (%s)" % [what, bell.global_position.snappedf(0.1)])
	check(not hits.call(bell.transform * inside), "...and there is nothing where it would hang in the middle of the map")
	var pusher := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = SphereShape3D.new()
	(cs.shape as SphereShape3D).radius = 0.2
	pusher.add_child(cs)
	main.add_child(pusher)
	pusher.global_position = bell.global_transform * Vector3(0, -0.5, -0.4)
	pusher.velocity = bell.global_basis.z.normalized() * 5.0
	var rang: int = bell.rings
	var far := 0.0
	var along := true
	for i in 150:
		await frames(1)
		if i == 20:
			pusher.free()   # (it has gone by)
		if absf(bell.angle) > maxf(far, 0.9):
			far = absf(bell.angle)
			await frames(1)   # (the physics hears of it a step later)
			along = along and hits.call(bell._pivot.global_transform * Vector3(0, -0.6, 0))
	check(far > 0.9 and bell.rings > rang, "...someone moving into it swings it (%.1f rad) and it rings (%d times)" % [far, bell.rings - rang])
	check(far > 0.9 and along, "...its solid part swings with it")


func _run() -> void:
	await frames(5)
	main.role = "demon"
	main.start_practice()
	await frames(10)
	var player = main.player
	player.global_position = Vector3(0, 0.1, 22)

	# ---- A tall lamp shoved hard falls over and stays down ----
	var lamp := place("lamp", Vector3(-12, 0, 14))
	var start := lamp.global_position
	main.knock_prop(lamp.get_meta("prop_index"), Vector3(5.0, 0.5, 0.0))
	await frames(5)
	check(not at_rest(lamp), "a shoved lamp starts moving")
	await wait_rest(lamp)
	check(at_rest(lamp), "...and comes to rest")

	# ---- too small to be a disguise (Ted, Dec 20): the coin, the key and everything their size is scenery now ----
	var sm_in_scatter := PropLib.SMALL.filter(func(t): return t in PropLib.scatter_names() or PropLib.in_palette(t))
	check(PropLib.SMALL.size() == 31 and sm_in_scatter.is_empty(), "nothing the size of a coin is scattered, given to a bot or offered as a prop %s" % [sm_in_scatter])
	var sm_bad := []
	for t: String in PropLib.SMALL:
		var pc := MapData.clean({"pieces": [{"type": "prop", "prop": t, "pos": [3, 1, 2], "rot": [0, 30, 0], "scale": 2.0}]})["pieces"][0] as Dictionary
		var node: Node3D = Models.make_structure(pc["model"], MapData.vec(pc["size"])) if pc["type"] == "model" else HollowBuildings.make(pc["kind"])
		var k := 1.0 if pc["type"] == "model" else float(pc["size"][0])
		var was := PropLib.make_visual(PropLib.scaled(t, 2.0))
		var a := _bounds(node, Transform3D.IDENTITY)
		var b := _bounds(was, Transform3D.IDENTITY)
		if pc["type"] == "prop" or pc["pos"][0] != 3 or not is_equal_approx(float(pc["rot"][1]), 30.0) or (a.size * k).distance_to(b.size) > 0.02 \
				or node.find_children("*", "StaticBody3D", true, false).is_empty() and not node is StaticBody3D:
			sm_bad.append([t, pc, a.size * k, b.size])
		node.free()
		was.free()
	check(sm_bad.is_empty(), "an old map's coin, key, apple... loads as solid scenery, in its place, looking the same size %s" % [sm_bad])
	# ---- a snowball in a drift is no prop (Dec 26): scenery too, where an old map or somebody's own had it, and solid as it looks ----
	var hp_bad := []
	for t: String in PropLib.HEAPED:
		var pc := MapData.clean({"pieces": [{"type": "prop", "prop": t, "pos": [3, 1, 2], "rot": [0, 30, 0], "scale": 2.0}]})["pieces"][0] as Dictionary
		var again := MapData.clean({"pieces": [pc]})["pieces"][0] as Dictionary   # (saved and loaded once more)
		var node: Node3D = HollowBuildings.make(t)
		var was := PropLib.make_visual(t)
		var a := _bounds(node, Transform3D.IDENTITY)
		var hull := (node.find_children("*", "CollisionShape3D", true, false)[0] as CollisionShape3D).shape as ConvexPolygonShape3D
		var far := 0.0
		for p in hull.points:
			far = maxf(far, maxf(Vector2(p.x, p.z).length() - a.size.x * 0.52, p.y - a.end.y))
		if pc["type"] != "building" or pc["kind"] != t or pc["pos"] != [3.0, 1.0, 2.0] or not is_equal_approx(float(pc["rot"][1]), 30.0) or pc["size"] != [2.0, 2.0, 2.0] or again != pc \
				or a.size.distance_to(_bounds(was, Transform3D.IDENTITY).size) > 0.01 or far > 0.02 or t in PropLib.scatter_names() or PropLib.in_palette(t):
			hp_bad.append([t, pc, a, far])
		node.free()
		was.free()
	check(hp_bad.is_empty() and PropLib.HEAPED.size() == 2, "a map's snowball in a drift loads as a structure, in its place and size, and nobody can be one %s" % [hp_bad])
	check(["snowball_bare", "snowball_small", "snowman", "snowman_angel", "snowman_demon"].all(func(t): return PropLib.in_palette(t) and t in PropLib.scatter_names() and not PropLib.is_scenery(t)), "...the plain balls and the snowmen are props still")
	# ...and are there as scenery as well (Dec 27): a structure of the same name, the same look, solid as that looks, nothing on E
	var sc_bad := []
	for t: String in ["snowball_bare", "snowball_small", "snowman", "snowman_angel", "snowman_demon"]:
		var kept := MapData.clean({"pieces": [{"type": "prop", "prop": t, "pos": [3, 1, 2]}, {"type": "building", "kind": t, "pos": [5, 1, 2], "size": [1.5, 1.5, 1.5]}]})["pieces"] as Array
		var node: Node3D = HollowBuildings.make(t)
		var was := PropLib.make_visual(t)
		var look := _bounds(was, Transform3D.IDENTITY)
		var top := 0.0
		var wide := 0.0
		for c: CollisionShape3D in node.find_children("*", "CollisionShape3D", true, false):
			var box: AABB = c.transform * c.shape.get_debug_mesh().get_aabb()
			top = maxf(top, box.end.y)
			wide = maxf(wide, box.size.x)
		var tall := {"snowball_bare": 0.62, "snowball_small": 0.355, "snowman": 1.503, "snowman_angel": 1.4, "snowman_demon": 1.4}[t] as float   # (without the halo and the horns)
		if kept[0]["type"] != "prop" or kept[1]["type"] != "building" or kept[1]["kind"] != t or kept[1]["size"] != [1.5, 1.5, 1.5] or not HollowBuildings.scalable(t) \
				or _bounds(node, Transform3D.IDENTITY).size.distance_to(look.size) > 0.01 or absf(top - tall) > 0.02 or wide > look.size.x + 0.01 or node.find_children("*", "StaticBody3D", true, false).is_empty() \
				or node.is_in_group("prop") or not str(HollowBuildings.KINDS[t]).ends_with("(scenery)") or HollowBuildings.KINDS.keys().find(t) < HollowBuildings.KINDS.keys().find("tn_small"):
			sc_bad.append([t, kept, top, wide, look.size])
		node.free()
		was.free()
	check(sc_bad.is_empty(), "...and the same five as scenery: fixed, solid, no disguise, while a map's props of those names stay props %s" % [sc_bad])
	var in_snow: Dictionary = MapData.clean(JSON.parse_string(FileAccess.get_file_as_string("res://maps/snowed_in.json")))
	var heaps: Array = in_snow["pieces"].filter(func(p): return p.get("kind", "") in PropLib.HEAPED)
	check(heaps.size() == 35 and in_snow["pieces"].all(func(p): return not p.get("prop", "") in PropLib.HEAPED), "Snowed In: its 35 are all there still, as structures (%d)" % heaps.size())
	# ---- the single book is a prop again (Ted, Dec 21: "The Structure Book single should be a Prop") ----
	var bk_old := MapData.clean({"pieces": [{"type": "model", "model": "furniture/book_single", "pos": [3, 1, 2], "rot": [0, 30, 0], "size": [1, 1, 1]}]})["pieces"][0] as Dictionary
	var bk_node: Node3D = Models.make_structure("furniture/book_single")
	var bk_was := PropLib.make_visual("furniture/book_single")
	var bk_ok: bool = bk_old["type"] == "model" and _bounds(bk_node, Transform3D.IDENTITY).size.distance_to(_bounds(bk_was, Transform3D.IDENTITY).size) < 0.01
	check(not PropLib.is_small("furniture/book_single") and PropLib.in_palette("furniture/book_single") and "Decorations" in load("res://scripts/palette_cats.gd").cats("furniture/book_single") and Models.label("furniture/book_single") == "Single book", "the single book is a prop in Creative's list (Decorations) and a disguise")
	check(bk_ok, "...and an old map's single book placed as a structure still loads as one, the same size")
	bk_node.free()
	bk_was.free()
	main._spawn_prop("fruit_coconut_green", Vector3(-24, 0.5, 16), Vector3.ZERO)
	var sm_nut: Node = main.props[main.props.size() - 1]
	load("res://scripts/power_links.gd").round_start(main)
	check(sm_nut.get_meta("no_possess", false) and sm_nut.get_meta("no_copy", false) and not main.copy_allowed("fruit_coconut_green", 99), "a palm's loose coconut can't be possessed or copied")
	# ---- A coconut hung in a palm stays up until something hits it, then drops (Sara, Nov 28) ----
	main._spawn_prop("fruit_coconut_green", Vector3(-24, 4.8, 14), Vector3.ZERO)
	var nut: StaticBody3D = main.props[main.props.size() - 1]
	await frames(30)
	check(is_equal_approx(nut.global_position.y, 4.8), "a coconut hung in a palm stays put")
	main.knock_prop(nut.get_meta("prop_index"), Vector3(1.0, 0.5, 0.0))
	await frames(5)
	await wait_rest(nut)
	check(at_rest(nut) and nut.global_position.y < 0.6, "...and drops to the ground when something hits it (%.2f m)" % nut.global_position.y)

	# ---- Ted's test notes, Nov 28 (evening) ----
	# everyone else's demon is drawn demon-sized (a pose update used to wipe the body's 60% scale)
	var Bodies = load("res://scripts/bodies.gd")
	var other = load("res://scripts/remote_player.gd").new()
	main.add_child(other)
	other.apply_state(Vector3(-30, 0, -30), 0.0, "", "demon")
	other.apply_state(Vector3(-30, 0, -29.9), 0.0, "", "demon")
	await frames(6)
	var other_scale: float = other._visual.global_transform.basis.get_scale().y
	check(is_equal_approx(other_scale, Bodies.scale_for("demon")), "another player's demon is drawn demon-sized (%.2f of an angel)" % other_scale)
	other.snap = true   # (as the host draws it)
	other.apply_state(Vector3(-30, 0, -29.8), 0.0, "", "demon")
	await frames(6)
	other_scale = other._visual.global_transform.basis.get_scale().y
	check(is_equal_approx(other_scale, Bodies.scale_for("demon")), "...on the host's screen too (%.2f)" % other_scale)
	other.queue_free()
	# heavy props shove more easily, and an angel shoves them harder still; light ones are as they were
	check(is_equal_approx(PropLib.shove_mass("apple"), PropLib.mass("apple")) and is_equal_approx(PropLib.angel_shove("apple"), 1.0)
			and PropLib.shove_mass("hay") < PropLib.mass("hay") and PropLib.angel_shove("hay") > 1.3,
			"heavy props are easier to shove, most of all for an angel (a hay bale: mass %.1f, shoves like %.2f, x%.2f for an angel)"
			% [PropLib.mass("hay"), PropLib.shove_mass("hay"), PropLib.angel_shove("hay")])
	var Player = load("res://scripts/player.gd")
	# a leaning disguise comes to rest upright or on its side
	var lean_a: Basis = Player.settled("barrel", Basis(Vector3.RIGHT, deg_to_rad(25.0)))
	var lean_b: Basis = Player.settled("barrel", Basis(Vector3.RIGHT, deg_to_rad(70.0)))
	var lean_c: Basis = Player.settled("crate", Basis(Vector3.RIGHT, deg_to_rad(30.0)))
	var ball: Basis = Player.settled("snowball", Basis(Vector3.RIGHT, deg_to_rad(33.0)))
	check(lean_a.y.dot(Vector3.UP) > 0.999 and absf(lean_b.y.dot(Vector3.UP)) < 0.001 and lean_c.y.dot(Vector3.UP) > 0.999
			and ball.is_equal_approx(Basis(Vector3.RIGHT, deg_to_rad(33.0))),
			"a barrel leaning a little stands back up, leaning a lot lies down; a crate sits on its nearest face; a ball rests any way up")
	# looking straight up
	player.look(Vector2(0, -100000))
	check(player.pivot.rotation.x > deg_to_rad(88.0), "you can look straight up (%.0f degrees)" % rad_to_deg(player.pivot.rotation.x))
	player.look(Vector2(0, 100000))
	player.pivot.rotation.x = 0.0
	# caught: the camera stays where it was for a few seconds
	var view_was: Transform3D = player.pivot.global_transform
	var stood: Vector3 = player.global_position
	player.global_position = stood + Vector3(9, 0, 0)
	player.linger(view_was, 0.5)
	await frames(3)
	check(player.frozen and player.pivot.global_position.distance_to(view_was.origin) < 0.01, "caught: the camera stays where you were, and you can't move yet")
	await frames(40)
	check(not player.frozen and player.linger_left <= 0.0 and player.pivot.global_position.distance_to(player.global_position) < 3.0,
			"...then it comes back to you and you can go")
	player.global_position = stood
	# a town building's windows break
	var town: StaticBody3D = Models.make_structure("city/building_A_withoutBase")
	main.world_root.add_child(town)
	town.global_position = Vector3(-40, 0, -40)
	main._glass.append([town, null])
	var panes: Array = main.window_panes(town)
	# (3 since Dec 3: the old door's glass was the fourth, and town_fronts.gd's new door replaces it)
	check(panes.size() >= 3, "a town building's window panes are found in its mesh (%d)" % panes.size())
	if panes.size() > 0:
		var pane: Array = panes[0]
		var holes: int = main.round_root.get_child_count()
		check(main.hit_glass(pane[0] + pane[1] * 0.05) and main._glass_broken.size() == 1 and main.round_root.get_child_count() > holes,
				"something landing on a pane breaks it (%.1f x %.1f m)" % [pane[3] * 2.0, pane[4] * 2.0])
		check(not main.hit_glass(pane[0]), "...once")
		check(not main.hit_glass(pane[0] + pane[1] * 3.0 + Vector3.UP * 30.0), "...and a hit nowhere near a window breaks nothing")
		check(panes.all(func(q): return q[3] >= 0.12 and q[4] >= 0.12 and q[3] < 3.0 and absf(q[1].y) < 0.01), "...panes are window-sized and upright")
		main.blast_glass(pane[0], 60.0)
		check(main._glass_broken.size() == panes.size(), "an explosion takes out every pane near it (%d)" % main._glass_broken.size())
	check(not upright(lamp), "...tipped over on its side (up = %s)" % lamp.global_transform.basis.y.normalized())
	check(lamp.global_position.x > start.x + 0.3, "...in the direction it was shoved (%.2f -> %.2f)" % [start.x, lamp.global_position.x])
	check(lamp.global_position.y > start.y + 0.1 and lamp.global_position.y < start.y + 0.6,
		"...lying on the ground, not sunk into it or floating (y %.2f)" % lamp.global_position.y)
	check(lamp.has_meta("moved_basis"), "...and remembers how it's lying, for anyone joining later")
	var state: Array = main.prop_state()
	var entry = null
	for m in state[1]:
		if int(m[0]) == lamp.get_meta("prop_index"):
			entry = m
	check(entry != null and entry.size() == 4, "the host's prop state includes its tipped-over pose")

	# ---- Fixed in place / can't be possessed (Ted, Nov 27) ----
	var fixed_type := PropLib.with_fixed("barrel", true)
	var stuck := place(fixed_type, Vector3(-12, 0, -6))
	var stuck_at := stuck.global_position
	main.knock_prop(stuck.get_meta("prop_index"), Vector3(20.0, 0.0, 0.0))
	main._blast_props(stuck_at + Vector3(1, 0, 0), 4.0, 12.0)
	await frames(40)
	check(fixed_type == "barrel!" and PropLib.is_fixed(fixed_type) and stuck.global_position.distance_to(stuck_at) < 0.01
			and upright(stuck), "a fixed-in-place prop doesn't budge for shoves or blasts")
	check(PropLib.base_type(PropLib.with_fixed(PropLib.with_state(PropLib.scaled("dungeon/candle_lit", 1.5), 1), true)) == "dungeon/candle_lit"
			and not "barrel!" in PropLib.type_names(), "...its type is its own (scale and state kept), never a random pick")
	var kept := MapData.clean({"pieces": [{"type": "prop", "prop": "barrel", "pos": [0, 0, 0], "fixed": true, "no_possess": true},
			{"type": "prop", "prop": "barrel", "pos": [1, 0, 0], "fixed": "yes"}]})
	check(kept["pieces"][0].get("fixed") == true and kept["pieces"][0].get("no_possess") == true and not kept["pieces"][1].has("fixed"),
			"a map keeps the fixed / can't-be-possessed ticks (and nothing else)")
	var cp := MapData.clean_piece({"type": "prop", "prop": "barrel", "pos": [0, 0, 0], "no_copy": true, "locked": true})
	check(cp.get("no_copy") == true and cp.get("locked") == true, "a map keeps can't-be-copied and locked")
	check(MapData.clean_piece({"type": "model", "model": "city/car_sedan", "pos": [0, 0, 0], "plate": "  HALO\u00e9 1 TOO LONG"}).get("plate") == "HALO 1 TO", "a plate is cleaned to 9 keyboard characters")
	check(MapData.clean_piece({"type": "model", "model": "city/building_A_withoutBase", "pos": [0, 0, 0], "inside": 3}).get("inside") == 3, "a town building keeps its inside")
	var keep_type: String = player.possessed_type
	stuck.set_meta("no_possess", true)
	main._authority_possess(player, 0, stuck.get_meta("prop_index"))
	await frames(2)
	check(stuck.is_in_group("prop") and player.possessed_type == keep_type, "a can't-be-possessed prop can't be possessed")
	stuck.global_position += Vector3(0, -50, 0)
	# A stack of books shoved at a slant tips onto a side, not a corner (Ted, Nov 27)
	var stack := place("books", Vector3(-12, 0, -12))
	main.knock_prop(stack.get_meta("prop_index"), Vector3(9.0, 0.0, 9.0))
	await wait_rest(stack)
	var tilt: Vector3 = stack.global_transform.basis.y.normalized()
	check(absf(tilt.y) < 0.05 or absf(tilt.y) > 0.99, "a stack of books knocked at a slant lies flat on a side (up %.2f)" % tilt.y)
	stack.global_position += Vector3(0, -50, 0)

	# ---- A squat crate with a small nudge only wobbles ----
	var crate := place("crate", Vector3(-12, 0, 6))
	main.knock_prop(crate.get_meta("prop_index"), Vector3(0.0, 0.0, 2.0))
	var lean := 1.0
	for f in 20:
		await physics_frame
		lean = minf(lean, crate.global_transform.basis.y.normalized().dot(Vector3.UP))
	var wobbled := lean < 0.999
	await wait_rest(crate)
	check(wobbled, "a small nudge makes a crate rock (leaned to %.1f degrees)" % rad_to_deg(acos(clampf(lean, -1.0, 1.0))))
	check(upright(crate), "...but it settles back upright")

	# ---- Round things roll on further than square things slide ----
	var apple := place("apple", Vector3(-4, 0, 14))
	var box := place("books", Vector3(-4, 0, 6))
	var a0 := apple.global_position
	var b0 := box.global_position
	main.knock_prop(apple.get_meta("prop_index"), Vector3(1.2, 0.0, 0.0))
	main.knock_prop(box.get_meta("prop_index"), Vector3(1.2, 0.0, 0.0))
	await wait_rest(apple)
	await wait_rest(box)
	var rolled := apple.global_position.distance_to(a0)
	var slid := box.global_position.distance_to(b0)
	check(rolled > slid * 1.5, "an apple rolls further than a stack of books slides (%.2f m vs %.2f m)" % [rolled, slid])
	check(upright(apple), "...and a rolling apple's collision stays put (only its look spins)")

	# ---- Sliding into another prop shoves that one too ----
	var barrel := place("barrel", Vector3(6, 0, 14))
	var pot := place("pot", Vector3(10.5, 0, 14))
	pot.global_position = Vector3(7.4, pot.global_position.y, 14)   # (placed apart first: place() clears the area)
	var pot0 := pot.global_position
	main.knock_prop(barrel.get_meta("prop_index"), Vector3(20.0, 0.0, 0.0))
	await frames(240)
	await wait_rest(pot)
	check(pot.global_position.distance_to(pot0) > 0.2, "a barrel sliding into a pot shoves the pot (%.2f m)" % pot.global_position.distance_to(pot0))

	# ---- A blast (Cloud Stomp, Fire Burst) shoves everything near it, outward ----
	var b1 := place("crate", Vector3(10, 0, 4))
	var b2 := place("crate", Vector3(14, 0, 4))
	b1.global_position.x = 10.0
	b2.global_position.x = 14.0
	main._blast_props(Vector3(12, 0, 4), 6.0, 7.0)
	await wait_rest(b1)
	await wait_rest(b2)
	check(b1.global_position.x < 9.9 and b2.global_position.x > 14.1,
		"a blast between two crates pushes both away from it (%.2f, %.2f)" % [b1.global_position.x, b2.global_position.x])

	# ---- Walls hold (Dec 20, Ted: the Odd Cadet synth "rolled through the wall, out the window?") ----
	# (on a floor of their own well off the map) A wall at x = 0.25..0.5 with a window in it (sill 0.88 m up, as the
	# music store's), the synth standing 0.17 m off it, as it stands in Muffy's Town: shoved at the wall, it must not
	# tip over through it.
	var org := Vector3(300, 0, 300)
	var wall_parts := [_slab(org + Vector3(0, -0.5, 0), Vector3(40, 1, 40))]
	wall_parts.append(_slab(org + Vector3(0.375, 0.44, 0), Vector3(0.25, 0.88, 6)))            # under the sill
	wall_parts.append(_slab(org + Vector3(0.375, 2.9, 0), Vector3(0.25, 1.2, 6)))              # over the window
	wall_parts.append(_slab(org + Vector3(0.375, 1.6, -2.15), Vector3(0.25, 1.6, 1.7)))        # either side of it
	wall_parts.append(_slab(org + Vector3(0.375, 1.6, 2.15), Vector3(0.25, 1.6, 1.7)))
	for z: float in [-2.25, 2.25]:   # another wall, at x = 10, with a 0.5 m slot at z = 0 open from the floor up
		wall_parts.append(_slab(org + Vector3(10, 1.5, z), Vector3(0.25, 3.0, 4.0)))
	await frames(2)
	var synth := place("band_synth", org + Vector3(0.25 - 0.17 - 0.205, 0, 0))
	synth.rotation.y = PI * 0.5   # (its 0.41 m depth toward the wall, its keys along it)
	await frames(2)
	for push: float in [2.5, 5.0, 9.0]:
		var s0 := synth.global_transform
		main.knock_prop(synth.get_meta("prop_index"), Vector3(push, 0.0, 0.0))
		await wait_rest(synth)
		var far := -INF
		for corner in 8:
			var c := Vector3(0.47 * (1 if corner & 1 else -1), 0.99 if corner & 2 else 0.0, 0.205 * (1 if corner & 4 else -1))
			far = maxf(far, (synth.global_transform * c).x - org.x)
		check(far < 0.26, "a synth shoved at %.1f into the wall in front of it stays this side of it (reaches x %.2f, the wall's at 0.25)" % [push, far])
		_unknock(synth)
		synth.global_transform = s0
		synth.set_meta("ground_offset", 0.0)
	# ...and a long thing sliding at a slot narrower than it (but wider than one ray) stops; a small one goes through
	var bench := place("bench", org + Vector3(10 - 0.125 - 0.25 - 0.2, 0, 0))   # (0.2 m short of the wall)
	bench.rotation.y = PI * 0.5   # (its 1.6 m length across the slot)
	await frames(2)
	main.knock_prop(bench.get_meta("prop_index"), Vector3(6.0, 0.0, 0.0))   # (slides about half a metre, too squat to tip)
	await wait_rest(bench)
	check(upright(bench) and bench.global_position.x - org.x < 9.63,
			"a bench slid at a slot a third its length stops at the wall (its middle at x %.2f, the wall's face at 9.875)" % (bench.global_position.x - org.x))
	var roller := place("apple", org + Vector3(8.5, 0, 0))
	main.knock_prop(roller.get_meta("prop_index"), Vector3(4.0, 0.0, 0.0))
	await wait_rest(roller)
	check(roller.global_position.x - org.x > 10.2, "...while an apple rolls straight through it (x %.2f)" % (roller.global_position.x - org.x))
	for s: Node in wall_parts:
		s.queue_free()
	synth.global_position += Vector3(0, -50, 0)
	bench.global_position += Vector3(0, -50, 0)
	roller.global_position += Vector3(0, -50, 0)

	# ---- A blessing hitting a prop, and a swing that misses every demon ----
	var hay := place("hay", Vector3(-12, 0, -6))
	var h0 := hay.global_position
	main._on_blessing_hit_prop(hay, Vector3(0, 0, -80), h0)
	await wait_rest(hay)
	check(hay.global_position.distance_to(h0) > 0.05, "a blessing hit nudges a hay bale (%.2f m)" % hay.global_position.distance_to(h0))
	var pumpkin := place("pumpkin", Vector3(-4, 0, -6))
	player.global_position = pumpkin.global_position + Vector3(0, 0.1, 1.5)
	var p0 := pumpkin.global_position
	main._boot_prop(player, Vector3(0, 0, -1), 2.6, main.PROP_KICK)
	await wait_rest(pumpkin)
	check(pumpkin.global_position.z < p0.z - 0.5, "Holy Kick with no demon around boots the pumpkin in front instead")

	# ---- A demon leaving a knocked-over prop: it stands back up ----
	var i: int = lamp.get_meta("prop_index")
	main._set_prop_taken(i)
	check(not lamp.visible, "possessing a knocked-over lamp takes it")
	main._make_shell(i, lamp.global_position, 0.5)
	check(upright(lamp) and not lamp.has_meta("moved_basis"), "...and the shell left behind is upright again")

	# ---- Someone joining sees knocked props the way they are ----
	var crate2 := place("crate", Vector3(4, 0, -12))
	var lying := Transform3D(Basis(Vector3(0, 0, 1), PI / 2), crate2.global_position + Vector3(0, 0.45, 0))
	main.apply_prop_state([], [[crate2.get_meta("prop_index"), lying.origin, lying.basis, 0.45]])
	await frames(30)
	check(not upright(crate2) and crate2.global_position.distance_to(lying.origin) < 0.05, "a joiner's copy puts a knocked prop in its exact pose")

	# ---- Running into things shoves them: a loose prop, and a demon disguised as one, alike ----
	player.unpossess()
	# (Dec 20: it stood 5 cm from one of the playground's blocks, and only got "shoved" by tipping over into it)
	var bump_crate := place("crate", Vector3(-14, 0, -11))
	var c0 := bump_crate.global_position
	player.global_position = Vector3(-17.5, c0.y + 0.1, -11)
	player.velocity = Vector3.ZERO
	player.rotation = Vector3(0, -PI / 2, 0)   # facing +x, at the crate
	await frames(5)
	player.test_input = {"dir": Vector2(0, -1), "run": true}
	await frames(70)
	player.test_input = {}
	await wait_rest(bump_crate)
	check(bump_crate.global_position.distance_to(c0) > 0.3, "running into a crate shoves it (%.2f m)" % bump_crate.global_position.distance_to(c0))
	# (a disguised demon of our own: by now the round had none left, and these checks were quietly skipped)
	var bot_spot := Vector3(-14, 0, 6)
	place("crate", bot_spot).global_position += Vector3(0, -50, 0)   # (clears the spot)
	main._spawn_bot("crate", Vector3(bot_spot.x, main.ground_below(bot_spot + Vector3.UP * 3.0).y, bot_spot.z))
	var bot = main.demon_targets().back()
	bot.quiet = true
	await frames(3)
	check(is_instance_valid(bot), "(a disguised demon to bump)")
	if is_instance_valid(bot):
		var bot0: Vector3 = bot.global_position
		main.bump(bot, Vector3(6, 0, 0), player)
		await frames(30)
		check(bot.global_position.distance_to(bot0) > 0.2, "...and bumping a demon disguised as a %s shoves it too (%.2f m)" % [bot.prop_type, bot.global_position.distance_to(bot0)])
		# (Dec 20) A real prop fixed in place and a demon disguised as one give the same answer, or a bump would find the
		# demon: neither moves for a bump, a blessing, a swing or a blast. (The same as something loose: both move.)
		await wait_rest(bot)   # (it slides and rocks as long as the real one does)
		var was_type: String = bot.prop_type
		var kind := PropLib.with_fixed(was_type, false)
		for fixed: bool in [true, false]:
			var t := PropLib.with_fixed(kind, fixed)
			bot.prop_type = t
			var real := place(t, Vector3(-14, 0, -11))
			var real_at := real.global_position
			var bot_at: Vector3 = bot.global_position
			main.bump(real, Vector3(6, 0, 0), player)
			main.bump(bot, Vector3(6, 0, 0), player)
			await frames(40)
			var moved := [real.global_position.distance_to(real_at) > 0.05, bot.global_position.distance_to(bot_at) > 0.05]
			check(moved == [not fixed, not fixed], "bumped, a %s and a demon disguised as one both %s %s" % [t, "stay put" if fixed else "move", moved])
			if not fixed:
				continue
			bot_at = bot.global_position
			main._on_blessing_hit_prop(real, Vector3(40, 0, 0), real_at)
			main.bump(bot, Vector3(0.8, 0, 0), null)   # (what shove_hit does to a player: practice bots skip it)
			main._blast_props(real_at + Vector3(1, 0, 0), 4.0, 9.0)
			main._blast_props(bot_at + Vector3(1, 0, 0), 4.0, 9.0)
			await frames(40)
			check(real.global_position.is_equal_approx(real_at) and bot.global_position.is_equal_approx(bot_at), "...a blessing or a blast moves neither")
			var stood_at: Vector3 = player.global_position
			bot.health = 1000
			for one: Node3D in [real, bot]:
				player.global_position = one.global_position + Vector3(-1.0, 0.0, 0.0)
				player.velocity = Vector3.ZERO
				main.authority_melee(player, 1, player.global_position, Vector3(1, 0, 0))
				await frames(40)
			player.global_position = stood_at
			check(bot.health < 1000 and real.global_position.is_equal_approx(real_at) and bot.global_position.is_equal_approx(bot_at), "...and a swing moves neither, though it hurts the demon")
		bot.queue_free()
		await frames(2)

	# ---- Playtest, Nov 26 ----
	# The road's painted lines are pressed flat in its collision (props snagged on them)
	var lips := 0
	for v in Models.faces("city/road_straight"):
		if v.y > 0.315 and v.y < 0.345:
			lips += 1
	check(lips == 0, "a road's painted lines don't stick up out of its collision (%d points)" % lips)
	# No room to change back: under something low, a little prop stays a prop
	player.global_position = Vector3(12, main.ground_below(Vector3(12, 3, 12)).y + 0.05, 12)
	player.velocity = Vector3.ZERO
	player.force_possess("apple")
	await frames(3)
	var lid := StaticBody3D.new()
	var lid_shape := CollisionShape3D.new()
	var lid_box := BoxShape3D.new()
	lid_box.size = Vector3(3, 0.2, 3)
	lid_shape.shape = lid_box
	lid.add_child(lid_shape)
	main.add_child(lid)
	lid.global_position = player.global_position + Vector3(0, 0.75, 0)
	await frames(3)
	var refused := [false]
	player.no_room.connect(func(): refused[0] = true, CONNECT_ONE_SHOT)
	player.unpossess()
	check(player.possessed_type == "apple" and refused[0], "an apple under a table can't turn back into a demon (no room)")
	lid.queue_free()
	await frames(3)
	player.unpossess()
	check(player.possessed_type == "", "...and can once it's out in the open")
	# Long rows of the same piece are drawn as one batch, with every copy still solid
	var floor_row := Models.make_row("dungeon/floor_tile_small", Vector3.ONE, 5, 4, 0, true)
	check(floor_row.find_children("*", "MultiMeshInstance3D", true, false).size() > 0 			and floor_row.find_children("*", "MeshInstance3D", true, false).is_empty() 			and floor_row.find_children("*", "CollisionShape3D", true, false).size() == 20,
			"a 5 x 4 floor is one batched draw per mesh, with 20 solid tiles")
	floor_row.free()
	# Settings: Show FPS
	main.set_setting("show_fps", true)
	await process_frame
	check(main.fps_label.visible, "Show FPS puts the counter up")
	main.set_setting("show_fps", false)

	# ---- Graphics settings and music ----
	for q in [0, 2, 1]:
		main.graphics.apply(q)
		await frames(2)
		check(Graphics.quality == q and Effects.quality == q, "graphics quality %s applies" % Graphics.QUALITY_NAMES[q])
		check(main.graphics.sun.directional_shadow_mode == q, "%s: the sun's shadow has %d layer(s)" % [Graphics.QUALITY_NAMES[q], [1, 2, 4][q]])
	# (the bakery's stone and its aprons, which are props too: made once and shared, so all of them change together)
	var bakery: GDScript = load("res://scripts/bakery.gd")
	var shared: Array = ["quarry", "slab", "granite", "chamber", "apron"].map(func(m: String) -> Material: return bakery._mat(m))
	for q in [0, 2, 0, 1]:
		main.graphics.apply(q)
		check(shared.all(func(m: ShaderMaterial) -> bool: return m.get_shader_parameter("detail") == (q > 0)) and is_same(bakery._mat("apron"), shared[4]),
				"%s: the bakery's stone and aprons that are there already are drawn %s their fine detail" % [Graphics.QUALITY_NAMES[q], "with" if q > 0 else "without"])
	# Text size: scales everything, steps with Ctrl +/-, and is remembered
	main.set_ui_scale(1.5)
	check(is_equal_approx(main.get_window().content_scale_factor, 1.5), "text size 150% makes everything bigger")
	main._step_ui_scale(1)
	check(is_equal_approx(main.ui_scale, 1.75), "...Ctrl + steps it up (%.2f)" % main.ui_scale)
	main._load_settings()
	check(is_equal_approx(main.ui_scale, 1.75), "...and it's remembered")
	main.set_ui_scale(1.0)
	main._save_settings()
	for played: Array in [["stomp", [Vector3(0, 0, 0)]], ["teleport", [Vector3(2, 0, 2), Vector3(4, 0, 4)]]]:
		var had := get_node_count()
		main.fx(played[0], played[1])
		check(get_node_count() > had, "%s: there is dust or smoke to see (%d nodes)" % [played[0], get_node_count() - had])
	await frames(10)
	check(main.music != null and main.music.get("_want") in ["lobby", "hiding", main.round_theme],
		"the music follows the game (now: %s)" % main.music.get("_want"))

	# ---- The chapel's bell (Ted, Nov 26): bump it and it swings, rings, and settles ----
	var chapel: Node3D = load("res://scripts/hollow_buildings.gd").make("chapel", 0)
	main.add_child(chapel)
	var bell = chapel.get_node("Bell")
	check(bell != null and bell.get_child_count() > 0, "the chapel has its golden bell")
	bell.push(4.5)
	await frames(150)
	check(bell.rings >= 2 and bell.rings <= 6, "...a shove swings it and it rings, once a swing (%d rings in 2.5 s)" % bell.rings)
	await frames(1500)
	check(absf(bell.angle) < 0.15, "...and it settles down again (%.2f rad)" % bell.angle)
	chapel.queue_free()

	# What a disguise rests on is worked out from its look, part by part, as each part was built ("rest"). The snapping plant kept a number
	# under that name: no shape at all came out, and an error at every step (Dec 27).
	var shapeless := []
	for t: String in PropLib.TYPES:
		var look := PropLib.make_visual(t)
		main.add_child(look)
		PlayerBody._hulls.erase(t)
		if PlayerBody.hull_of(t, look, look.transform).is_empty():
			shapeless.append(t)
		look.free()
	check(shapeless.is_empty(), "every one of the %d disguises has a shape to rest on %s" % [PropLib.TYPES.size(), shapeless])
	var snapping := PropLib.make_visual("evil_pot_gnasher")
	main.add_child(snapping)
	var shut: PackedVector3Array = PlayerBody._hulls["evil_pot_gnasher"]
	for jaw in ["JawUpper", "JawLower", "Head"]:
		(snapping.find_child(jaw, true, false) as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(0.0, 0.1, 0.0))
	PlayerBody._hulls.erase("evil_pot_gnasher")
	check(PlayerBody.hull_of("evil_pot_gnasher", snapping, snapping.transform) == shut, "the snapping plant's shape is the same whether or not it is snapping when first asked")
	snapping.free()

	# ---- Animated props (E) ----

	var missing := PropAnims.TABLE.keys().filter(func(t): return not PropLib.TYPES.has(t) and not PropLib.RETIRED.has(t))   # (retired ones load as scenery)
	check(missing.is_empty(), "every animated prop is a real prop type %s" % str(missing))
	var quiet := true
	for t in PropAnims.TABLE:
		if PropLib.RETIRED.has(t):
			continue
		var v := PropLib.make_visual(t)
		main.add_child(v)
		for n in [1, 2]:
			PropAnims.press(v, t, n)
		if v.get_node_or_null("PropAnim") == null:
			quiet = false
			print("  no animator on ", t)
		v.queue_free()
	await frames(5)
	check(quiet, "all %d animated props build and play" % PropAnims.TABLE.size())
	# refined furniture hands its moving parts over by name (refined_furniture.gd, prop_animator._named_parts)
	var found := {}
	for t in ["furniture/bed_double_B", "furniture/bed_single_B", "furniture/couch_pillows", "furniture/lamp_standing",
			"furniture/lamp_table", "furniture/pictureframe_standing_A", "furniture/pictureframe_standing_B"]:
		var v := PropLib.make_visual(t)
		main.add_child(v)
		PropAnims.press(v, t, 1)
		var p: Dictionary = v.get_node("PropAnim")._p
		found[t] = (p.get("pillows", []).size() > 0 and p.get("blankets", []).size() > 0) if "bed" in t 				else (p.get("seat", []).size() == 2 if "couch" in t else (p.get("shade") != null and p.get("bulb") != null if "lamp" in t 				else p.has("pic")))
		v.queue_free()
	await frames(2)
	check(not false in found.values(), "refined beds, the sofa bed, lamps and standing pictures find their moving parts %s" % str(found))
	# an unmade bed's quilt and sheet lie in folds at its foot, inside its own outline, and E makes it up again (finish_home.gd rumpled)
	var tidy := []
	for t in ["furniture/bed_double_B", "furniture/bed_single_B"]:
		var v := PropLib.make_visual(t)
		main.add_child(v)
		var made := {}
		for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
			made[String(mi.name)] = mi
		var wide := (made["m_h_wood"] as MeshInstance3D).get_aabb()
		for n in 2:
			PropAnims.press(v, t, n + 1)
			var a: Node3D = v.get_node("PropAnim")
			var quilt: MeshInstance3D = a.get_node("Rumpled0")
			for _wait in 240:
				await frames(1)
				if quilt.get_blend_shape_value(0) == 1.0 - n and quilt.visible == (n == 0):
					break
			var tris := 0
			var folds := AABB(Vector3(0, 0.4, 0), Vector3.ZERO)
			for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
				if mi.visible:
					tris += mi.mesh.get_faces().size() / 3
			for k in 2:
				var c: MeshInstance3D = a.get_node("Rumpled%d" % k)
				for q: Vector3 in c.mesh.surface_get_blend_shape_arrays(0)[0][Mesh.ARRAY_VERTEX]:
					folds = folds.expand(q)
			if quilt.visible == (n == 1) or (made["Blanket0"] as MeshInstance3D).visible == (n == 0) or quilt.get_blend_shape_value(0) != 1.0 - n:
				tidy.append("%s: press %d" % [t, n + 1])
			if tris > 14000:
				tidy.append("%s: %d triangles" % [t, tris])
			if not wide.grow(0.01).encloses(folds):
				tidy.append("%s: out past the bed %s" % [t, folds])
		v.queue_free()
	await frames(2)
	check(tidy.is_empty(), "E throws a bed's quilt back in folds that stay on the bed, and makes it up again %s" % str(tidy))
	check(PropLib.label("dungeon/torch_lit") == "Torch" and not PropLib.in_palette("dungeon/torch") and PropLib.TYPES.has("dungeon/torch"),
			"the two torches are one \"Torch\" in the palette (old maps' unlit ones still load)")
	# Everything starts out (Ted, Nov 26), unless it was placed lit in Creative: then real and copy start lit
	var plain_candle := PropLib.make_visual("dungeon/candle_lit")
	check(not plain_candle.get_node("PropAnim")._p["flames"][0].visible, "a candle starts out")
	plain_candle.free()
	var lit_type := PropLib.with_state(PropLib.scaled("dungeon/candle_lit", 1.5), 1)
	var real_candle := PropLib.make_visual(lit_type)
	var copy_candle := PropLib.make_visual(lit_type)
	check(lit_type == "dungeon/candle_lit@1.5#1" and real_candle.get_node("PropAnim")._p["flames"][0].visible
			and copy_candle.get_node("PropAnim")._p["flames"][0].visible and is_equal_approx(real_candle.scale.x, 1.5),
			"a candle placed lit (and bigger) starts lit, real or disguise (%s)" % lit_type)
	real_candle.free()
	copy_candle.free()
	check(PropLib.with_state("apple", 1) == "apple" and PropLib.with_state("dungeon/candle", 7) == "dungeon/candle#1",
			"...only props with a state get one, within range")
	var placed := MapData.clean({"pieces": [{"type": "prop", "prop": "restaurant/oven", "pos": [0, 0, 0], "state": 1},
			{"type": "prop", "prop": "apple", "pos": [1, 0, 0], "state": 1}]})
	check(placed["pieces"][0].get("state", 0) == 1 and not placed["pieces"][1].has("state"), "a map keeps a placed prop's state")
	player.global_position = Vector3(6, 0.1, 22)
	player.force_possess(lit_type)
	await frames(3)
	check(player.visual_root.get_child(player.visual_root.get_child_count() - 1).get_node("PropAnim")._p["flames"][0].visible
			and player.try_animate() and not player.visual_root.get_child(player.visual_root.get_child_count() - 1).get_node("PropAnim")._p["flames"][0].visible,
			"copying a lit candle: lit, and the first E snuffs it")
	await frames(40)
	player.global_position = Vector3(6, 0.1, 22)
	player.force_possess("halloween/candle")
	await frames(3)
	var vis: Node3D = player.visual_root.get_child(player.visual_root.get_child_count() - 1)
	check(player.try_animate(), "E animates a candle disguise")
	var anim = vis.get_node("PropAnim")
	check(anim._p["flames"][0].visible, "...and lights it")
	await frames(4)
	check(player.try_animate(), "...E can be pressed again straight away (test_quick_presses)")
	check(not anim._p["flames"][0].visible, "...and snuffs it")
	player.force_possess("apple")
	await frames(3)
	check(not player.try_animate(), "an apple has nothing to animate")
	# Explosives (practice): the fuse burns, there's no backing out, then KABOOM ends the round
	player.force_possess("tnt_crate")
	await frames(40)   # (past the cooldown from the candle)
	check(player.try_animate() and player.fuse_lit, "E lights a TNT crate's fuse")
	player.unpossess()
	player.force_possess("apple")
	check(player.possessed_type == "tnt_crate", "...and you can't change out of it once it's lit")
	await create_timer(PropAnims.FUSE_TIME + 0.4).timeout
	check(main.state == main.State.ENDED and player.possessed_type == "", "...KABOOM: the demon blew up and the round is over")
	# Blown up while the demons are still hiding (Ted, Nov 28): the new angel waits like every other angel
	main.state = main.State.HIDING
	main.online_you_were_caught(Vector3(0, 0.1, 20), "")
	# (the blast was a moment ago, right there: the camera stays to watch it first. Ted, Nov 29)
	check(player.role == "angel" and player.frozen and not main.blind_rect.visible and player.linger_left > 0.0,
			"blown up during the hiding time: you're an angel held still, the camera staying on the blast")
	player.end_linger(player.linger_go)
	await frames(3)
	await process_frame   # (the blindfold goes on with a drawn frame; a busy PC fits several physics steps in one)
	await process_frame
	check(player.frozen and main.blind_rect.visible, "...then blindfolded until the hunt starts")
	main._blast_seen = {}
	main.blind_rect.visible = false
	main.online_you_were_caught(Vector3(0, 0.1, 20), "")
	check(player.frozen and main.blind_rect.visible and player.linger_left <= 0.0, "caught any other way while they hide: blindfolded at once")
	main.online_phase("hunting", 60.0)
	check(not player.frozen and not main.blind_rect.visible, "...and let go when it does")
	main.state = main.State.ENDED

	# ---- The bakery's kitchen window over the sink (Ted, Dec 7): a demon fits out of it, crouched if need be ----
	var Bk = load("res://scripts/bakery.gd")
	var bk: Node3D = load("res://scripts/hollow_buildings.gd").make("bakery", 0)
	bk.position = Vector3(300, 0, 300)
	root.add_child(bk)
	await frames(3)
	var demon_cap := CapsuleShape3D.new()
	demon_cap.radius = Bodies.BODY_RADIUS * Bodies.scale_for("demon")
	var tall: float = Bodies.height_for("demon")
	var low: float = maxf(tall * load("res://scripts/player.gd").CROUCH_SHARE, demon_cap.radius * 2.0 + 0.05)
	var stand: float = Bk.SASH_FOOT   # (on the sink's top if that is higher: a demon climbs up onto it)
	for e: Array in Bk.KIT:
		if absf((e[0] as Vector3).z - float(Bk.SASHES[1][1])) < 0.01 and (e[0] as Vector3).x > 0.0:
			stand = maxf(stand, (e[0] as Vector3).y + (e[1] as Vector3).y)
	var fits := func(h: float) -> bool:
		demon_cap.height = h
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = demon_cap
		var sa: Array = Bk.SASHES[1]
		for step in 15:   # (from over the sink, through the wall, to outside)
			var x := lerpf(Bk.W * 0.5 - 0.75, Bk.W * 0.5 + 0.6, step / 14.0)
			q.transform = Transform3D(Basis(), bk.position + Vector3(x, stand + 0.015 + h * 0.5, float(sa[1])))
			if not root.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				return false
		return true
	check(fits.call(low) and not fits.call(tall), "a crouched demon fits out of the bakery's kitchen window over the sink (%.2f m), a standing one doesn't (%.2f m)" % [low, tall])
	bk.queue_free()

	# ---- Every window drawn open lets a demon out (Ted, Dec 7), crouched if need be ----
	var HBw = load("res://scripts/hollow_buildings.gd")
	demon_cap.height = low
	var shut_in := []
	var n_open := 0
	for kind: String in ["bakery", "classroom", "demon_school", "demon_store", "shop", "cottage", "townhouse", "barn", "music", "ruin", "den", "tavern", "log_lodge", "computer_shop", "pawn_shop", "laundromat", "cloister", "lighthouse", "darkhouse", "halo_cafe", "butcher_shop"]:
		for look in 2:
			var wins: Array = HBw.open_windows(kind, look)
			if wins.is_empty():
				continue
			var hb: Node3D = HBw.make(kind, look)
			hb.position = Vector3(300, 0, 300)
			root.add_child(hb)
			await frames(3)
			for wv: Array in wins:
				n_open += 1
				var at: Vector3 = wv[0]
				var out: Vector3 = wv[1]
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = demon_cap
				for step in 13:
					var pnt := at + out * lerpf(-0.6, 0.6, step / 12.0) + Vector3(0, 0.015 + low * 0.5, 0)
					q.transform = Transform3D(Basis(), hb.position + pnt)
					if not root.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
						shut_in.append("%s#%d %s" % [kind, look, at.snapped(Vector3.ONE * 0.01)])
						break
			hb.queue_free()
			await frames(2)
	check(n_open > 0 and shut_in.is_empty(), "a crouched demon gets out of every open window (%d tried; stuck: %s)" % [n_open, ", ".join(shut_in)])

	# ---- The hellish butcher shop's demon-only ways (Dec 16): the pass-through hatch over its ledge, the delivery
	# chute and the two thrown-open casements let a crouched demon through, never a crouched angel ----
	var Bs = load("res://scripts/butcher_shop.gd")
	var BsIn = load("res://scripts/butcher_shop_inside.gd")
	var bs: Node3D = HBw.make("butcher_shop", 0)
	bs.position = Vector3(300, 0, 300)
	root.add_child(bs)
	await frames(3)
	var crouched_angel := CapsuleShape3D.new()
	crouched_angel.radius = Bodies.BODY_RADIUS
	crouched_angel.height = maxf(Bodies.BODY_HEIGHT * load("res://scripts/player.gd").CROUCH_SHARE, crouched_angel.radius * 2.0 + 0.05)
	var bs_ways := [[Vector3(BsIn.HATCH[0], float(BsIn.HATCH[2]) + BsIn.LEDGE, BsIn.PZ), Vector3.FORWARD]]
	bs_ways.append_array(Bs.open_windows(0))
	var gets_through := func(shape: CapsuleShape3D, at: Vector3, out: Vector3) -> bool:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = shape
		for step in 13:
			q.transform = Transform3D(Basis(), bs.position + at + out * lerpf(-0.6, 0.6, step / 12.0) + Vector3(0, 0.015 + shape.height * 0.5, 0))
			if not root.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				return false
		return true
	demon_cap.height = low
	var bs_bad := []
	for wv: Array in bs_ways:
		if not gets_through.call(demon_cap, wv[0], wv[1]):
			bs_bad.append("demon stuck at %s" % (wv[0] as Vector3).snapped(Vector3.ONE * 0.01))
		if gets_through.call(crouched_angel, wv[0], wv[1]):
			bs_bad.append("angel through at %s" % (wv[0] as Vector3).snapped(Vector3.ONE * 0.01))
	check(bs_ways.size() == 4 and bs_bad.is_empty(), "the butcher shop's hatch, chute and casements are for demons only (%s)" % ", ".join(bs_bad))
	bs.queue_free()
	await frames(2)

	# ---- The carousel can be got onto (Dec 15, the map builder's note: it was "a big solid cylinder") ----
	var Cr = load("res://scripts/carousel.gd")
	var RidesS = load("res://scripts/rides.gd")
	var car = load("res://scripts/hollow_buildings.gd").make("carousel", 0)
	car.position = Vector3(300, 0, 300)
	root.add_child(car)
	await frames(3)
	var space := root.get_world_3d().direct_space_state
	var free_at := func(shape: Shape3D, feet: Vector3, h: float) -> bool:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = shape
		q.transform = Transform3D(Basis(), feet + Vector3.UP * (h * 0.5))
		return space.intersect_shape(q, 1).is_empty()
	var angel_cap := CapsuleShape3D.new()
	angel_cap.radius = Bodies.BODY_RADIUS
	angel_cap.height = Bodies.BODY_HEIGHT
	demon_cap.height = tall
	var lane: Vector3 = car.position + Vector3(2.65, 0, 0).rotated(Vector3.UP, 0.4)   # (the inner lane: between the drum and the figures)
	var deck_q := PhysicsRayQueryParameters3D.create(lane + Vector3.UP * 3.0, lane + Vector3.DOWN)
	var deck_hit := space.intersect_ray(deck_q)
	check(not deck_hit.is_empty() and absf((deck_hit["position"] as Vector3).y - Cr.DECK_TOP) < 0.01 and free_at.call(angel_cap, lane + Vector3.UP * (Cr.DECK_TOP + 0.01), angel_cap.height)
			and not free_at.call(angel_cap, lane + Vector3.UP * (Cr.DECK_TOP - 0.05), angel_cap.height),
			"an angel's capsule stands on the carousel's deck, between the drum and the figures")
	var fig: Node3D = car.get_node("Spin/Figure0")
	var back: Vector3 = fig.global_transform * Vector3(-0.3, 0.0, 0.0)
	var back_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(back + Vector3.UP * 1.5, back))
	check(not back_hit.is_empty() and (back_hit["collider"] as Node).has_meta("ride_carry") and free_at.call(demon_cap, (back_hit["position"] as Vector3) + Vector3.UP * 0.01, tall),
			"...a horse is solid on its own (it rises and falls with the figure), and a demon fits standing on its back")
	var t0: float = RidesS.host_now()
	var went: Vector3 = car.carry(lane, -1, t0, t0 + 1.0)
	check(absf(went.distance_to(lane) - 2.0 * 2.65 * sin(PI / Cr.PERIOD)) < 0.01 and absf(went.y - lane.y) < 0.001,
			"...whoever stands on the deck goes round with it (%.3f m a second)" % went.distance_to(lane))
	check(RidesS.carry_speed(self, car.position + Vector3(3, 0, 0)) > 1.0 and RidesS.carry_speed(self, car.position + Vector3(30, 0, 0)) == 0.0,
			"...and the host's speed check allows for it beside the ride, not away from it")
	RidesS.set_still(car, true, t0)
	t0 += RidesS.RAMP + 0.01   # (it runs down to a stop)
	check((car.carry(lane, -1, t0, t0 + 1.0) as Vector3).distance_to(lane) < 0.0005, "...a ride set still carries nobody")
	car.queue_free()

	# ---- the cloister's and the school's bells: solid where they hang, in a round and in Creative ----
	var ringers := [{"type": "building", "kind": "cloister", "pos": [14, 0, -9], "rot": [0, 90, 0]}, {"type": "building", "kind": "classroom", "pos": [-16, 0, 12], "rot": [0, 180, 0]}]
	main.load_map(MapData.clean({"size": 40.0, "pieces": ringers}))
	main.start_practice()
	await frames(10)
	for b: Node3D in main.world_root.find_children("Bell", "Node3D", true, false):
		await _bell_hangs(b, "in a round")
	main.open_editor()
	await frames(5)
	var ed = main.editor
	var hung := []
	for r in ringers:
		var k: int = ed.place("building:" + r["kind"], MapData.vec(r["pos"]))
		ed.set_value(k, "rot", r["rot"])
		hung.append(k)
	await frames(5)
	for k in hung:
		await _bell_hangs(ed.nodes[k].find_child("Bell", true, false), "in Creative")

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)
