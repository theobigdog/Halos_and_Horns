# The sports things (the Running List, Dec 21; sports_props.gd, sports_shapes.gd, hoops.gd, knock.gd's bouncy things): the four
# props (budgets, sizes, the palette, real and disguise alike, what E does), the two hoops in every look (solid where they look
# it, the net not), and the beach ball flying off: far, bouncing, the same every time, never out past the map's wall, and a
# demon disguised as one sent about as far. In practice mode:
#   godot --headless -s res://tests/test_sports.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const SP = preload("res://scripts/sports_props.gd")
const Hoops = preload("res://scripts/hoops.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const Looks = preload("res://scripts/building_looks.gd")
const Cats = preload("res://scripts/palette_cats.gd")
const Sounds = preload("res://scripts/prop_anim_sounds.gd")
const Knock = preload("res://scripts/knock.gd")
const Targets = preload("res://tools/prop_targets.gd")
const Menus = preload("res://scripts/creative_menus.gd")

var main: Node
var failures := 0


func _initialize() -> void:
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


func triangles(n: Node) -> int:
	var t := 0
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		t += mi.mesh.get_faces().size() / 3
	return t


func _shown(n: Node3D) -> String:
	var out := []
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		out.append("%s %s %s" % [mi.name, mi.global_transform, mi.is_visible_in_tree()])
	return "|".join(out)


func _run() -> void:
	await frames(5)
	_props()
	_hoops()
	await _bounces()
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


func _props() -> void:
	var heavy := []
	var off := []
	var small := []
	var unlisted := []
	var differ := []
	var still := []
	var astray := []
	var silent := []
	for t: String in SP.SPECS:
		var a: Node3D = PropLib.make_visual(t)
		var b: Node3D = PropLib.make_visual(t)
		root.add_child(a)
		root.add_child(b)
		if triangles(a) >= 14000:
			heavy.append("%s %d" % [t, triangles(a)])
		var box := AABB()
		var first := true
		for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
			for v in mi.mesh.get_faces():
				box = AABB(mi.global_transform * v, Vector3.ZERO) if first else box.expand(mi.global_transform * v)
				first = false
		var size: Vector3 = PropLib.dims(t)
		if box.size.distance_to(size) > 0.02 or absf(box.get_center().x) > 0.006 or absf(box.get_center().z) > 0.006 or absf(box.position.y) > 0.004:
			off.append("%s %s, box %s" % [t, box, size])
		if PropLib.is_small(t) and SP.Gear.SMALL.has(t):   # (scenery: a racket, a paddle, a can of balls)
			if PropLib.in_palette(t):
				small.append(t)
		elif Targets.shows(PropLib.TYPES[t]) < 0.15 or PropLib.is_small(t):
			small.append("%s %.3f" % [t, Targets.shows(PropLib.TYPES[t])])
		var cats: Array = Cats.cats(t)
		if PropLib.is_small(t):
			pass
		elif not PropLib.in_palette(t) or cats != SP.cats(t) or not cats.all(func(c) -> bool: return Cats.ORDER.has(c)):
			unlisted.append("%s %s" % [t, cats])
		var rest := _shown(a)
		if rest != _shown(b):
			differ.append(t)
		var kind: String = SP.act(t)
		if kind != "":
			var T: float = SP.TIME[kind]
			PropAnims.press(a, t, 1)
			var acts: Dictionary = a.get_node("PropAnim")._p["acts"]
			SP.pose(t, acts, T * 0.31)
			if _shown(a) == rest or PropAnims.verb(t) == "":
				still.append(t)
			SP.pose(t, acts, T)
			if _shown(a) != rest:
				astray.append(t)
			for s: Array in SP.sounds(kind):
				if Sounds.get_sound(s[1]).get_length() < 0.02 or float(s[0]) >= T:
					silent.append("%s %s" % [t, s])
		a.free()
		b.free()
	check(heavy.is_empty(), "the sports props, each under 14,000 triangles %s" % [heavy])
	check(off.is_empty(), "...each its collision shape's own size, centred, on the ground %s" % [off])
	check(small.is_empty(), "...none near the size of the coin or the key (0.15 m2 or more to hit) %s" % [small])
	check(unlisted.is_empty(), "...all in Creative, in their sections %s" % [unlisted])
	check(differ.is_empty(), "...a real one and a disguise are the same %s" % [differ])
	check(still.is_empty() and astray.is_empty(), "E moves the balls and both bikes, and each ends exactly as it began %s %s" % [still, astray])
	check(silent.is_empty(), "...and every sound they make is there %s" % [silent])
	check(PropLib.TYPES["sport_basketball"].get("round", false) and PropLib.TYPES["sport_beachball"].get("round", false), "both balls roll")
	# the basketball: up off the floor, down again, bouncing lower each time
	var tops := []
	for h: Array in SP.HOPS:
		tops.append(SP.ball_at(float(h[0]) + float(h[1]) * 0.5).x)
	var lower := true
	for i in range(1, tops.size()):
		lower = lower and tops[i] < tops[i - 1]
	check(lower and tops[0] > 0.6 and tops[0] < 0.9 and SP.ball_at(SP.TIME["s_bounce"] - 0.01).x == 0.0, "E: the basketball goes up %.2f m and bounces lower each time %s" % [tops[0], tops])


func _hoops() -> void:
	var bad := []
	var cut := Menus.family("building:hoop_wall") == "Basketball hoop" and Menus.family("building:hoop_pole") == "Basketball hoop"
	for kind: String in Hoops.KINDS:
		if not HB.KINDS.has(kind) or Looks.names(kind).size() != 4:
			bad.append("%s not listed" % kind)
		for look in Hoops.LOOKS.size():
			var h: Node3D = HB.make(kind, look)
			root.add_child(h)
			h.position = Vector3(60 + look * 4, 0, 60 if kind == "hoop_wall" else 70)
			var bodies := h.find_children("*", "StaticBody3D", true, false)
			if bodies.map(func(b: Node) -> String: return b.name) != ["Body", "Head"] or triangles(h) > 12000:
				bad.append("%s %d: %d bodies, %d triangles" % [kind, look, bodies.size(), triangles(h)])
			var box := AABB()
			var first := true
			for mi: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
				for v in mi.mesh.get_faces():
					var p := h.transform.affine_inverse() * (mi.global_transform * v)
					box = AABB(p, Vector3.ZERO) if first else box.expand(p)
					first = false
			if absf(box.get_center().x) > 0.01 or box.position.y < -0.03 or Vector3(box.size.x, box.end.y, box.end.z if kind == "hoop_wall" else box.size.z).distance_to(Hoops._built(kind, look)[2]) > 0.03 \
					or (kind == "hoop_wall" and absf(box.position.z) > 0.005) or (kind == "hoop_pole" and absf(box.get_center().z) > 0.01):
				bad.append("%s %d: box %s" % [kind, look, box])
			h.queue_free()
	check(bad.is_empty(), "two hoops, four looks each: two solid bodies (what stands, and the head, which a ball minds in its own way: hoop_play.gd), under 12,000 triangles, the wall one's back on z = 0 %s" % [bad])
	check(cut, "...one 'Basketball hoop' row in Creative that opens to both")


# Where the hoop's rim is and what a ray down through its middle meets: nothing until the floor (the net is no wall).
func _rim_check() -> void:
	var space := root.get_world_3d().direct_space_state
	for kind: String in Hoops.KINDS:
		var h: Node3D = HB.make(kind, 0)
		main.world_root.add_child(h)
		h.global_position = Vector3(-20, 0, -20)
		await frames(2)
		var face: float = Hoops.BACK[kind] + Hoops.BOARD_TH
		var shift: Vector3 = Hoops._built(kind, 0)[3]
		var c: Vector3 = h.global_position + shift + Vector3(0, Hoops.RIM_Y - Hoops.RIM_T, face + Hoops.RIM_OUT + Hoops.RIM_R + Hoops.RIM_T)
		var through := space.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP * 0.5, c + Vector3.DOWN * 0.5))
		var rim := space.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3(Hoops.RIM_R + Hoops.RIM_T, 0.5, 0), c + Vector3(Hoops.RIM_R + Hoops.RIM_T, -0.5, 0)))
		check(through.is_empty() and not rim.is_empty() and absf((rim["position"] as Vector3).y - Hoops.RIM_Y) < 0.03,
				"%s: a ball's way down through the rim is clear, the rim itself is solid at %.2f m" % [kind, (rim["position"] as Vector3).y if not rim.is_empty() else -1.0])
		h.queue_free()
		await frames(2)


func place(type_name: String, at: Vector3) -> StaticBody3D:
	for prop in main.props:
		if is_instance_valid(prop) and prop.visible and prop.global_position.distance_to(at) < 14.0:
			prop.global_position += Vector3(0, -50, 0)   # out of the way
	main._spawn_prop(type_name, Vector3(at.x, main.ground_below(at + Vector3.UP * 3.0).y, at.z), Vector3.ZERO)
	return main.props[main.props.size() - 1]


func wait_rest(prop: Node, max_frames := 900) -> float:   # (how high its foot got)
	var top := 0.0
	var y0: float = prop.global_position.y
	for i in max_frames:
		var k = prop.get_node_or_null("Knock")
		top = maxf(top, prop.global_position.y - y0)
		if i > 2 and (k == null or not k.is_physics_processing()):
			break
		await physics_frame
	return top


func _bounces() -> void:
	main.role = "demon"
	main.start_practice()
	await frames(10)
	main.player.global_position = Vector3(0, 0.1, 22)
	await _rim_check()
	var spot := Vector3(-14, 0, -2)
	var push := Vector3(2.0, 0.3, 0.0)
	var ball := place("sport_beachball", spot)
	var from := ball.global_position
	main.knock_prop(ball.get_meta("prop_index"), push)
	var hop := await wait_rest(ball)
	var went := ball.global_position - from
	var bb := place("sport_basketball", spot)
	var bb_from := bb.global_position
	main.knock_prop(bb.get_meta("prop_index"), push)
	await wait_rest(bb)
	var bb_went := bb.global_position - bb_from
	check(Vector2(went.x, went.z).length() > 2.5 * Vector2(bb_went.x, bb_went.z).length() and hop > 0.3, "a beach ball knocked flies off: %.1f m and up %.2f m, where a basketball rolls %.1f m" % [Vector2(went.x, went.z).length(), hop, Vector2(bb_went.x, bb_went.z).length()])
	var side := absf(atan2(went.z, went.x))
	check(side > 0.01 and side < float(Knock.Bounce.KINDS["beach"]["spread"]) + 0.15, "...off to one side of the push, not straight on (%.2f rad)" % side)
	var again := place("sport_beachball", spot)
	var from2 := again.global_position
	again.set_meta("prop_index", ball.get_meta("prop_index"))   # (the same prop: the turn comes from the shove and which prop it is)
	main.props[ball.get_meta("prop_index")] = again
	main.knock_prop(again.get_meta("prop_index"), push)
	await wait_rest(again)
	check((again.global_position - from2).distance_to(went) < 0.05, "...and the same shove sends it the same way every time (%.2f m apart)" % (again.global_position - from2).distance_to(went))
	var flat := Vector3(went.x, 0, went.z)
	main._spawn_bot("sport_beachball", from2)
	var bot: Node3D = main.demon_targets().back()
	bot.quiet = true
	main.bump(bot, push, null)
	await wait_rest(bot)
	var bot_went := bot.global_position - from2
	check(absf(Vector2(bot_went.x, bot_went.z).length() - flat.length()) < 0.25 * flat.length() + 0.3, "a demon disguised as one goes about as far (%.1f m, the ball went %.1f m)" % [bot_went.length(), flat.length()])
	bot.queue_free()
	# at the map's edge, knocked hard outward: it stays in
	var half: float = main.MAP_HALF
	var edge := place("sport_beachball", Vector3(half - 1.0, 0, 4))
	main.knock_prop(edge.get_meta("prop_index"), Vector3(8.0, 1.0, 0.0))
	await wait_rest(edge)
	var p := edge.global_position
	check(absf(p.x) < half and absf(p.z) < half and p.y > -1.0, "knocked hard at the map's wall, it stays inside it (%s, wall at %.1f)" % [p, half])
