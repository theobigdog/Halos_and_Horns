# The sea of The Last Resort (Dec 29; water_deep.gd "shore"): one wades in it up to the ankles as far as the map's wall, so nobody can step
# up onto it; it is one sheet, clear by the beach, that nobody sees into further out (that part is solid to the card); its key is kept only when it makes sense, and other water has none
# of it; a real prop, a practice demon, a disguise and a decoy lie in it alike, and nothing small is drowned in it; whoever wades stirs it.
#   godot --headless --fixed-fps 60 -s res://tests/test_beach_water.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Deep = preload("res://scripts/water_deep.gd")
const Ripples = preload("res://scripts/water_ripples.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const SEA := 0.46        # its surface, its bed, and how deep that is
const BED := 0.33
const SMALL := ["books", "furniture/pillow_A", "beach_ring", "beach_towels", "sandbox_pail", "furniture/book_set"]

var main: Node
var player: Node
var sea: Node3D
var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(20261229)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await frames(5)
	_keys()
	await main.load_map(MapData.clean(JSON.parse_string(FileAccess.get_file_as_string("res://maps/last_resort.json"))))
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main._start_hunting()
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	await frames(5)
	for w in get_nodes_in_group(Deep.WADED):
		if not w.shore.is_empty():
			sea = w
	check(sea != null and sea.size.x == 4000.0, "the map has its sea")
	if sea != null:
		_sheet()
		_floor()
		await _out_to_the_wall()
		await _alike()
		await _stirred()
	print("RESULT: %s" % ("ALL OK" if failures == 0 else "%d FAILED" % failures))
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures else 0)


func _keys() -> void:
	var line := []
	for i in 16:
		line.append_array([20.0, 25.0])
	var wade := {"type": "water", "size": [100, 0.06, 100], "pos": [0, 0, 0], "depth": 0.2, "wade": true, "bare": true}
	var tried := [wade.merged({"shore": line}), wade.merged({"shore": line.slice(1)}), wade.merged({"shore": line.slice(0, 8)}), wade.merged({"shore": "no"}), wade.merged({"shore": [NAN] + line.slice(1)}),
			{"type": "water", "size": [100, 0.06, 100], "pos": [0, 0, 0], "shore": line}, wade, wade.merged({"shore": [9.0, 3.0] + line.slice(2)})]
	var got: Array = MapData.clean({"size": 80, "pieces": tried})["pieces"].map(func(p): return p.get("shore", []))
	check(got[0].size() == 32 and got[0] == MapData.clean({"size": 80, "pieces": [tried[0].merged({"shore": got[0]}, true)]})["pieces"][0]["shore"], "a sea keeps its shore line, and checking it twice changes nothing")
	check(range(1, 7).all(func(i): return got[i] == []), "half a line, a short one, no numbers, water one walks on: none (%s)" % [got.slice(1, 7).map(func(g): return g.size())])
	check(got[7].size() == 32 and got[7][1] > got[7][0], "the open sea never begins before the clear water ends")


# One sheet, whole, seen from above, clear up to somewhere and shut beyond the wall: a near part one sees into and the open sea round it,
# solid to the card, the two with the same corners where they meet.
func _sheet() -> void:
	var area := 0.0
	var down := 0
	var n := 0
	var met := [{}, {}]
	for k in 2:
		var part: MeshInstance3D = sea.get_node(["Water", "OpenSea"][k])
		var a := part.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		n += ix.size() / 3
		for i in range(0, ix.size(), 3):
			var c := (v[ix[i + 1]] - v[ix[i]]).cross(v[ix[i + 2]] - v[ix[i]]).y * -0.5
			area += c
			down += 1 if c < -1e-4 else 0
			for l in 3:
				if a[Mesh.ARRAY_COLOR][ix[i + l]].g == 0.0:
					met[k][v[ix[i + l]]] = true
		check(part.mesh.get_surface_count() == 1 and part.material_override == Deep.shore_material(k == 1) and part.material_override.next_pass == null, "%s is drawn in one pass" % part.name)
	check(absf(area / 16000000.0 - 1.0) < 1e-4 and down == 0, "the two are one sheet without a hole or a fold (%.0f m2, %d triangles)" % [area, n])
	check(met[0].size() == sea.shore.size() / 2 and met[0].keys().all(func(q): return met[1].has(q)), "...and meet in the same %d corners" % met[0].size())
	check(not "ALPHA" in load("res://scripts/water_shaders.gd").sea(true).split("#ifndef OPEN")[0] and Deep.shore_material(true).shader != Deep.shore_material().shader, "...the open sea with a shader of its own")
	check(absf(sea.global_position.y + sea.top() - SEA) < 0.001, "...at the height it always had (%.3f)" % (sea.global_position.y + sea.top()))
	var least := INF
	for i in range(2, 84):   # (4 to 168 degrees: where there is a beach)
		var d := Vector2.from_angle(TAU * i / (sea.shore.size() / 2))
		var wall := 0.0
		while main.EDGE.past(d.x * wall, d.y * wall) <= 0.0 and wall < 60.0:
			wall += 0.1
		least = minf(least, sea.shore[i * 2 + 1] - wall)
	check(least > 2.0, "one still sees into it at the wall (%.1f m further at the least)" % least)


# (from above: what lies under the headland or the jetty is not looked at)
func ray(x: float, z: float) -> Dictionary:
	return main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 30.0, z), Vector3(x, -1.0, z), 1))


# Nothing within the wall is at the height of the water: what is under it is its bed or the slope down to it.
func _floor() -> void:
	var wet := 0
	var bad := []
	var odd := []
	var stands: Array = main.map_data["pieces"].filter(func(p): return p["type"] in ["model", "building"] and p.get("kind", "") != "beach_foam").map(func(p): return Vector2(p["pos"][0], p["pos"][2]))
	for i in range(-76, 77):
		for j in range(-40, 77):
			var x := i * 0.5
			var z := j * 0.5
			if not main.EDGE.within(x, z, 0.3):
				continue
			var hit := ray(x, z)
			if hit.is_empty():
				bad.append(Vector2(x, z))
				continue
			var y: float = hit["position"].y
			if y > SEA or stands.any(func(q): return q.distance_to(Vector2(x, z)) < 2.2):
				continue   # (dry, or a rock, a boat)
			wet += 1
			if y > SEA - 0.02:
				bad.append(Vector3(x, y, z))
			elif y < BED - 0.005:
				odd.append(Vector3(x, y, z).snappedf(0.01))
	check(wet > 700 and bad.is_empty(), "%d places on a half-metre grid are under water, none is on it (%s)" % [wet, bad.slice(0, 6)])
	check(odd.is_empty(), "...and none is deeper than the ankles (%d: %s)" % [odd.size(), odd.slice(0, 4) + odd.slice(-4)])


# From the beach straight out till the wall stops us, as three sorts of people.
func _out_to_the_wall() -> void:
	for who: String in ["angel", "demon", "books"]:
		player.unpossess()
		player.set_role("angel" if who == "angel" else "demon")
		var most := -INF
		var ups := 0.0
		var ends := []
		var far := []
		for b: float in [8.0, 40.0, 56.0, 102.0, 140.0, 172.0]:
			var d := Vector2.from_angle(deg_to_rad(b))
			var k: int = roundi(b / 2.0) % 180
			var from: float = sea.shore[k * 2] - 4.5
			player.test_input = {}
			player.velocity = Vector3.ZERO
			player.global_position = Vector3(d.x * from, 0.9, d.y * from)
			if who == "books":
				player.force_possess("books")
			await frames(40)
			player.rotation.y = atan2(-d.x, -d.y)
			player.pivot.rotation.y = 0.0
			player.test_input = {"dir": Vector2(0, -1)}
			var low := INF
			var last := [INF, INF, INF]   # (stepping down, the engine has a body a few centimeters too low for a frame: only what lasts counts)
			for i in 60 * (16 if b == 102.0 else 7):
				await physics_frame
				var y: float = player.global_position.y
				var p := Vector2(player.global_position.x, player.global_position.z)
				if y < SEA - 0.02 and p.length() > from:
					if y - low > maxf(ups, 0.03):
						print("INFO  up %.3f at %s, bearing %d" % [y - low, player.global_position, b])
					ups = maxf(ups, y - low)
					last = [last[1], last[2], y]
					low = minf(low, last.max())
			player.test_input = {}
			await frames(10)
			ends.append(player.global_position.y)
			far.append(absf(main.EDGE.past(player.global_position.x, player.global_position.z)))
			most = maxf(most, Deep.depth_at(self, player.global_position))
		print("INFO  %s: ends at %s, %s m from the wall" % [who, ends.map(func(y): return "%.2f" % y), far.map(func(y): return "%.1f" % y)])
		check(ends.all(func(y): return absf(y - BED) < 0.03), "%s wades out to the wall on six ways and stands on the bed there" % who)
		check(ups < 0.03, "...never a step up on the way (%.3f m)" % ups)
		check(absf(most - (SEA - BED)) < 0.02, "...up to the ankles (%.2f m)" % most)
	player.unpossess()


func _at(n: Node3D) -> float:
	return n.global_position.y


func _alike() -> void:
	var where := Vector3(1.5, 0, 26.0)
	where = _free_bed()
	for kind: String in SMALL + ["sport_beachball", "crate", "barrel"]:
		main.time_left = main.HUNT_TIME   # (all of them together take longer than a round, and the end of one takes the stand-ins away)
		main._spawn_prop(kind, where + Vector3(0, BED, 0), Vector3.ZERO)
		var real: Node3D = main.props[-1]
		main._spawn_bot(kind, where + Vector3(1.6, BED, 0))
		var bot: Node3D = main.demon_targets().back()
		bot.quiet = true
		bot.rotation.y = 0.0
		bot._fidget_timer = 1000.0
		player.unpossess()
		player.set_role("demon")
		player.global_position = where + Vector3(-1.6, BED + 0.02, 0)
		player.velocity = Vector3.ZERO
		player.rotation.y = 0.0
		player.force_possess(kind)
		main._spawn_my_minion(where + Vector3(3.0, BED, 0), PropLib.type_names().find(kind))
		var decoy: Node3D = player.minion
		decoy.steering = true   # (it stays where it is)
		await frames(90)
		var y := [Ripples.measure(real)[0].y, Ripples.measure(bot)[0].y, Ripples.measure(player)[0].y, Ripples.measure(decoy)[0].y]
		check(absf(y[0] - y[1]) < 0.012 and absf(y[0] - y[2]) < 0.012 and absf(y[0] - y[3]) < 0.012, "%s lies in it alike: a real one, a practice demon, a disguise, a decoy (%.3f, %.3f, %.3f, %.3f)" % ([kind] + y))
		if kind in SMALL:
			var tall: float = PropLib.half_tall(kind, Basis()) * 2.0
			print("INFO  %s: %.2f m tall, %.2f m of it over the water" % [kind, tall, tall - (SEA - BED)])
		real.queue_free()
		main.props.erase(real)
		bot.queue_free()
		decoy.queue_free()
		await frames(3)
	player.unpossess()


# A spot of open bed, 5 m wide.
func _free_bed() -> Vector3:
	for r: float in [34.0, 33.0, 32.0]:
		for b in range(58, 135):
			var d := Vector2.from_angle(deg_to_rad(b))
			var ok := true
			for i in range(-6, 7):
				for j in range(-2, 3):
					var x := d.x * r + i * 0.5
					var z := d.y * r + j * 0.5
					var hit := ray(x, z)
					ok = ok and main.EDGE.within(x, z, 0.6) and not hit.is_empty() and absf(hit["position"].y - BED) < 0.006
			if ok:
				return Vector3(d.x * r, 0, d.y * r)
	check(false, "there is open bed somewhere")
	return Vector3(0, 0, 28)


func _stirred() -> void:
	player.set_role("angel")
	player.global_position = _free_bed() + Vector3(-1.5, BED + 0.02, 0)
	player.velocity = Vector3.ZERO
	await frames(30)
	Ripples.clear()
	await frames(20)
	check(Ripples.rings.is_empty(), "somebody standing in it stirs nothing")
	player.rotation.y = -PI / 2
	player.pivot.rotation.y = 0.0
	player.test_input = {"dir": Vector2(0, -1)}
	await frames(40)
	check(Ripples.rings.size() > 3 and int(Deep.shore_material().get_shader_parameter("rings")) == Ripples.rings.size(), "whoever wades leaves rings, and the sea is told of them (%d)" % Ripples.rings.size())
	player.test_input = {}
	await frames(200)
	check(Ripples.rings.is_empty() and int(Deep.shore_material().get_shader_parameter("rings")) == 0, "...and they die away")
