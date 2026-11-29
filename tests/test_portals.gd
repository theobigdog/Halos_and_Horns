# Portals (portal.gd):
#   godot --headless -s res://tests/test_portals.gd
# Linking by channel, one-way and two-way, where and how you come out, going through in a practice round, the
# host's allowance for the jump, and placing them in Creative.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Portal = preload("res://scripts/portal.gd")

var main: Node
var failures := 0


func _initialize() -> void:
	seed(20261128)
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


func gate(pos: Array, rot: Array, channel: int, way := 0, radius := 1.2) -> Dictionary:
	return {"type": "portal", "pos": pos, "rot": rot, "channel": channel, "way": way, "radius": radius}


func _run() -> void:
	await frames(5)
	# ---- the map format ----
	var cleaned: Dictionary = MapData.clean({"pieces": [{"type": "portal", "pos": [1, 2, 3], "rot": [0, 90, 0], "radius": 99, "channel": 0, "way": 7, "color": "nonsense"}]})
	var cp: Dictionary = cleaned["pieces"].filter(func(q): return q["type"] == "portal")[0]
	check(cp["radius"] == 4.0 and cp["channel"] == 1 and cp["way"] == 2 and str(cp["color"]).begins_with("#") and cp["rot"][1] == 90.0,
			"a map keeps a portal's radius, channel, direction, colour and turn, each within its limits (%s)" % [cp])
	var again: Dictionary = MapData.clean(MapData.from_text(MapData.to_text(cleaned)))["pieces"].filter(func(q): return q["type"] == "portal")[0]
	check(again == cp, "...and it saves and loads unchanged")

	# ---- linking ----
	var pair := Portal.from_pieces([gate([0, 1.3, 0], [0, 0, 0], 1), gate([20, 1.3, 0], [0, 90, 0], 1), gate([0, 1.3, 30], [0, 0, 0], 2)])
	check(pair[0]["to"] == 1 and pair[1]["to"] == 0 and pair[2]["to"] == -1, "two portals on a channel lead to each other; one on its own leads nowhere")
	var one_way := Portal.from_pieces([gate([0, 1.3, 0], [0, 0, 0], 3, 1), gate([20, 1.3, 0], [0, 0, 0], 3, 2)])
	check(one_way[0]["to"] == 1 and one_way[1]["to"] == -1, "an entrance and an exit-only make a one-way portal")
	var ring := Portal.from_pieces([gate([0, 1.3, 0], [0, 0, 0], 4), gate([20, 1.3, 0], [0, 0, 0], 4), gate([40, 1.3, 0], [0, 0, 0], 4)])
	check(ring[0]["to"] == 1 and ring[1]["to"] == 2 and ring[2]["to"] == 0, "three on a channel pass you round")
	var no_in := Portal.from_pieces([gate([0, 1.3, 0], [0, 0, 0], 5, 1), gate([20, 1.3, 0], [0, 0, 0], 5, 1)])
	check(no_in[0]["to"] == -1 and no_in[1]["to"] == -1, "two entrances with no way out lead nowhere")

	# ---- where and how you come out ----
	var out := Portal.through(pair[0], pair[1], 1, 1.0, Vector3(0, 0, -6), Vector3(0, 0, -1))
	check((out["feet"] as Vector3).x > 20.5 and absf((out["feet"] as Vector3).z) < 0.1 and (out["velocity"] as Vector3).x > 5.9 and (out["facing"] as Vector3).x > 0.9,
			"in through the front of one, out of the front of the other, speed and facing turned with it (%s, %s)" % [out["feet"], out["velocity"]])
	var floor_gates := Portal.from_pieces([gate([0, 1.3, 0], [0, 0, 0], 6), gate([20, 0.1, 0], [-90, 0, 0], 6)])
	var up_dir: Vector3 = (floor_gates[1]["xf"] as Transform3D).basis.z
	var pop := Portal.through(floor_gates[0], floor_gates[1], 1, 1.0, Vector3(0, 0, -1), Vector3(0, 0, -1))
	check(up_dir.y > 0.99 and (pop["velocity"] as Vector3).y >= Portal.PUSH - 0.01 and (pop["feet"] as Vector3).y > 0.4,
			"out of a portal lying on the floor you come up, with a push, clear of it (%s)" % [pop["velocity"]])
	check(Portal.side_in(pair[0], Vector3(0.3, 0.6, 0.1), 1.0) == 1 and Portal.side_in(pair[0], Vector3(0.3, 0.6, -0.1), 1.0) == -1
			and Portal.side_in(pair[0], Vector3(2.0, 0.6, 0.0), 1.0) == 0 and Portal.side_in(pair[0], Vector3(0.0, 0.6, 1.0), 1.0) == 0,
			"you are in a portal only inside its ring and at its face, from either side")
	# (Sara, Nov 29: a barrel couldn't go back through a portal set on the chapel's wall. Its middle can't get
	# nearer a wall than its own 45 cm, and a portal only reached 38.)
	var barrel := CylinderShape3D.new()
	barrel.radius = 0.45
	var fat := Portal.wider(barrel)
	check(Portal.side_in(pair[0], Vector3(0.3, 0.6, 0.46), 1.0) == 0 and Portal.side_in(pair[0], Vector3(0.3, 0.6, 0.46), 1.0, fat) == 1
			and Portal.wider(CapsuleShape3D.new()) < 0.25 and not Portal.clear_of(pair[1], (Portal.through(pair[0], pair[1], 1, 1.0, Vector3.ZERO, Vector3.FORWARD, fat)["feet"] as Vector3) - Vector3(0.5, 0, 0), 1.0, fat)
			and Portal.clear_of(pair[1], Portal.through(pair[0], pair[1], 1, 1.0, Vector3.ZERO, Vector3.FORWARD, fat)["feet"], 1.0, fat),
			"a barrel standing against a portal on a wall is in it too (its girth counts: %.2f m), and comes out clear of the other" % fat)
	check(Portal.jump_ok(pair, Vector3(0, 0.1, 0.5), Vector3(20.8, 0.1, 0)) and not Portal.jump_ok(pair, Vector3(0, 0.1, 9.0), Vector3(20.8, 0.1, 0))
			and not Portal.jump_ok(pair, Vector3(0, 0.1, 0.5), Vector3(20.8, 0.1, 9.0)), "the host passes a jump from beside a portal to beside its exit, and no other")

	# ---- in a round ----
	main.load_map(MapData.clean({"pieces": [gate([8, 1.3, 20], [0, 0, 0], 1), gate([-10, 1.3, 20], [0, 90, 0], 1), gate([8, 1.3, 26], [0, 0, 0], 2, 1), gate([-10, 1.3, 26], [0, 0, 0], 2, 2),
			gate([0, 1.3, 26], [0, 0, 0], 9)]}))
	main.role = "demon"
	main.start_practice()
	await frames(10)
	var player = main.player
	check(main.PORTALS.size() == 5 and main.portal_jump_ok(Vector3(8, 0.1, 20.4), Vector3(-9.2, 0.1, 20)), "a map's portals are known to the game (%d)" % main.PORTALS.size())
	var drawn: int = get_nodes_in_group("portal").filter(func(n): return main.world_root.is_ancestor_of(n)).size()
	check(drawn == 5, "...and each is drawn (%d)" % drawn)
	player.global_position = Vector3(8, 0.1, 21.5)
	player.velocity = Vector3.ZERO
	await frames(5)
	check(player.global_position.distance_to(Vector3(8, 0.1, 21.5)) < 1.0, "standing in front of a portal does nothing")
	player.global_position = Vector3(8, 0.1, 20.2)   # stepping into its face, from the front
	await frames(2)
	var after: Vector3 = player.global_position
	check(after.x < -8.5 and after.x > -13.0 and absf(after.z - 20.0) < 1.5, "walk into a portal and you come out of its partner (%s)" % after)
	await frames(30)
	check(player.global_position.x < -6.0, "...and stay out: it doesn't take you straight back (%s)" % player.global_position)
	player.global_position = Vector3(-10.2, 0.1, 20.0)   # back in through the partner, from behind it this time
	player.velocity = Vector3.ZERO
	await frames(3)
	check(player.global_position.x > 5.0, "...until you step in again: it works both ways (%s)" % player.global_position)
	await frames(30)
	player.global_position = Vector3(-10, 0.1, 26.1)   # the exit-only one
	player.velocity = Vector3.ZERO
	await frames(4)
	check(player.global_position.x < -8.0, "an exit-only portal takes nobody")
	player.global_position = Vector3(8, 0.1, 26.1)     # its entrance
	await frames(3)
	check(player.global_position.x < -8.0 and absf(player.global_position.z - 26.0) < 2.0, "...but its entrance sends you to it (%s)" % player.global_position)
	await frames(30)
	player.global_position = Vector3(0, 0.1, 26.1)     # alone on its channel
	player.velocity = Vector3.ZERO
	await frames(4)
	check(player.global_position.distance_to(Vector3(0, 0.1, 26.1)) < 1.5, "a portal with no partner is just a ring to walk through")

	# ---- Creative ----
	main.open_editor()
	await frames(5)
	var ed = main.editor
	if ed != null:
		var a: int = ed.place("portal", Vector3(30, 0, 30))
		var b: int = ed.place("portal", Vector3(36, 0, 30))
		var c: int = ed.place("portal", Vector3(42, 0, 30))
		var pa: Dictionary = ed.map["pieces"][a]
		var pb: Dictionary = ed.map["pieces"][b]
		var pc: Dictionary = ed.map["pieces"][c]
		check(pa["channel"] == pb["channel"] and pc["channel"] != pa["channel"] and pa["color"] == Portal.default_color(pa["channel"]) and is_equal_approx(float(pa["pos"][1]), 1.3),
				"in Creative, two portals placed one after the other are a pair; the third starts a new channel (%d, %d, %d)" % [pa["channel"], pb["channel"], pc["channel"]])
		check("and back again" in ed.portal_note(a) and "nowhere" in ed.portal_note(c), "...and each one's panel says where it leads")
		ed.select(c)
		ed.set_value(c, "way", 2)
		ed.set_value(c, "radius", 2.5)
		ed.set_value(c, "rot", Vector3(-90, 0, 0))
		var cc: Dictionary = MapData.clean(ed.map)["pieces"].filter(func(q): return q["type"] == "portal")[2]
		check(cc["way"] == 2 and cc["radius"] == 2.5 and cc["rot"][0] == -90.0 and "Exit only" in ed.portal_note(c), "a portal can be made one-way, bigger, and laid flat")
	else:
		check(false, "the editor opened for the Creative checks")

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)
