# The courts of tennis, badminton and pickleball, their nets, the table tennis table (Dec 25; net_courts.gd), and what goes with
# them (net_gear.gd): every look builds; a court's lines have the rules' measures and stay as wide at any size; its box is what the
# size says and nothing in it is stretched; a ball stops at a net, alike a real one and a demon who looks like one, and none
# lies on a tape; a court is walked onto from every side and what is put there stands on its floor; the umpire's chair is climbed.
#   godot --headless --fixed-fps 60 -s res://tests/test_net_courts.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const MapData = preload("res://scripts/map_data.gd")
const Knock = preload("res://scripts/knock.gd")
const NC = preload("res://scripts/net_courts.gd")
const Gear = preload("res://scripts/net_gear.gd")
const Sports = preload("res://scripts/sports_props.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const Looks = preload("res://scripts/building_looks.gd")

const SIZES := [Vector3(0.25, 0.25, 0.25), Vector3(0.6, 0.8, 0.7), Vector3(1.5, 1.3, 1.5), Vector3(1, 1, 2), Vector3(3, 1, 1), Vector3(4, 4, 4)]

var main: Node
var player: Node
var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(20261225)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func start(pieces: Array) -> void:
	main.load_map(MapData.clean({"size": 80, "pieces": pieces}))
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main._start_hunting()
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	player.rotation = Vector3.ZERO
	await frames(3)


func loose(t: String, at: Vector3, v := Vector3.ZERO) -> Node3D:   # (its middle at `at`)
	main._spawn_prop(t, at - Vector3.UP * PropLib.height(t) * 0.5, Vector3.ZERO)
	var p: Node3D = main.props[-1]
	p.global_position = at - Vector3.UP * PropLib.height(t) * 0.5
	Knock.on(main, p, main.props.size() - 1).vel = v
	return p


func gone(n: Node3D) -> void:
	n.global_position += Vector3(0, -60, 0)
	var k := n.get_node_or_null("Knock")
	if k:
		k.free()


func walk(from: Vector3, dir: Vector2, n: int, more := {}) -> Vector3:
	player.unpossess()
	player.test_input = {}
	player.global_position = from
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.pivot.rotation.y = 0.0
	await frames(12)
	var how := {"dir": dir}
	how.merge(more)
	player.test_input = how
	await frames(n)
	player.test_input = {}
	return player.global_position


func boxes_of(n: Node3D, xf: Transform3D, out: Array) -> void:
	xf = xf * n.transform
	if n is MeshInstance3D:
		out.append(xf * (n as MeshInstance3D).get_aabb())
	for c in n.get_children():
		if c is Node3D:
			boxes_of(c, xf, out)


func made_of(n: Node3D) -> Array:
	var out := []
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		out.append([str(mi.name), mi.mesh, mi.material_override])
	for cs: CollisionShape3D in n.find_children("*", "CollisionShape3D", true, false):
		out.append([str(cs.get_parent().name), cs.shape, cs.transform])
	return out


func _run() -> void:
	await frames(5)
	var bad := []
	for kind: String in NC.KINDS.keys() + Gear.KINDS.keys():
		if not HB.KINDS.has(kind) or Looks.names(kind).size() < 2 or Looks.names(kind).size() > 4 or not HB.scalable(kind):
			bad.append(kind)
		for look in Looks.names(kind).size():
			var n := HB.make(kind, look)
			var tris := 0
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				tris += mi.mesh.get_faces().size() / 3
			if tris < 500 or tris > 40000 or (NC.has(kind) and not n.has_meta("hoop")):
				bad.append("%s %d: %d triangles" % [kind, look, tris])
			var m: Dictionary = MapData.clean({"size": 60, "pieces": [{"type": "building", "kind": kind, "pos": [0, 0, 0], "look": look, "size": [1.5, 1.2, 0.8]}]})
			var kept: Dictionary = m["pieces"].filter(func(p: Dictionary) -> bool: return p.get("kind", "") == kind)[0]
			if int(kept.get("look", 0)) != look or not MapData.vec(kept["size"]).is_equal_approx(Vector3(1.5, 1.2, 0.8)):
				bad.append("%s %d: a map keeps %s" % [kind, look, kept])
			n.free()
	check(bad.is_empty(), "nine pieces in Creative, all to be resized; every look builds under 40,000 triangles, and a map keeps look and size %s" % [bad])
	bad = []
	for id: String in Sports.OF_COURTS:
		if not PropLib.TYPES.has(id):
			bad.append(id)
	check(bad.is_empty() and Sports.OF_COURTS.size() >= 6, "%d props to play with and to be %s" % [Sports.OF_COURTS.size(), bad])

	_by_the_rules()
	_made_to_size()
	for kind: String in ["tennis_court", "tennis_net", "badminton_court", "badminton_net", "pickle_court", "pickle_net"]:
		await _balls(kind, Vector3.ONE)
		await _people(kind)
	await _balls("tennis_court", Vector3(0.5, 0.9, 0.5))
	await _balls("badminton_court", Vector3(1.4, 1.2, 1.3))
	await _stands()
	await _table()
	await _chair()
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


# The courts' own measures, to the outside of their lines, and the nets' heights at the post and in the middle.
func _by_the_rules() -> void:
	var bad := []
	for e: Array in [["tennis_court", Vector2(10.97, 23.77), 1.07, 0.914], ["badminton_court", Vector2(6.1, 13.4), 1.55, 1.524], ["pickle_court", Vector2(6.1, 13.41), 0.914, 0.864]]:
		var d: Dictionary = NC.dims(e[0])
		if not (d["court"] as Vector2).is_equal_approx(e[1]) or absf(float(d["side"]) - e[2]) > 0.001 or absf(float(d["mid"]) - e[3]) > 0.001:
			bad.append("%s: %s" % [e[0], d])
	check(bad.is_empty() and NC.TABLE.is_equal_approx(Vector3(1.525, 0.76, 2.74)), "the courts, the nets and the table have the rules' measures %s" % [bad])


func _made_to_size() -> void:
	for kind: String in NC.KINDS.keys() + Gear.KINDS.keys():
		var bad := []
		for look: int in ([0, 2] if kind == "pong_table" else [0]):
			var one: Node3D = HB.make(kind, look)
			var was := made_of(one)
			var unit: Vector3 = HB.size(kind)
			for s: Vector3 in SIZES:
				one.scale = s
				if NC.has(kind):   # (the chair is a piece of furniture: it is stretched like any other)
					var boxes := []
					boxes_of(one, Transform3D(), boxes)
					var box: AABB = boxes[0]
					for b: AABB in boxes:
						box = box.merge(b)
					var got := Vector3(maxf(-box.position.x, box.end.x) * 2.0, box.end.y, maxf(-box.position.z, box.end.z) * 2.0)
					var want := unit * s
					if (absf(got.x - want.x) > 0.25 and look == 0) or absf(got.y - want.y) > 0.13 or (absf(got.z - want.z) > 0.25 and s.z > 0.3):
						bad.append("%d at %s: box %s, not %s" % [look, s, got, want])
					for n: Node3D in one.find_children("*", "MeshInstance3D", true, false) + one.find_children("*", "StaticBody3D", true, false):
						var real: Vector3 = (one.transform * (n.get_parent() as Node3D).transform * n.transform).basis.get_scale() if n.get_parent() != one else one.scale
						if not real.is_equal_approx(Vector3.ONE):
							bad.append("at %s: %s is stretched %s" % [s, n.name, real])
							break
			one.scale = Vector3.ONE
			if NC.has(kind) and (made_of(one) != was or one.find_child("Fit", true, false) != null or not one.has_meta("hoop") or not one.is_in_group("hoop")):
				bad.append("%d: back at size 1 it isn't what it was" % look)
			one.free()
		check(bad.is_empty(), "%s: at any size its box is what the size says, nothing in it stretched %s" % [kind, bad])
	check(NC._sized.size() <= NC.KEPT, "...and no more than %d sizes are kept (%d)" % [NC.KEPT, NC._sized.size()])


func _balls(kind: String, s: Vector3) -> void:
	await start([{"type": "building", "kind": kind, "pos": [0, 0, 0], "size": [s.x, s.y, s.z]}])
	var d: Dictionary = NC.dims(kind, s)
	var fl := NC.floor_y(kind)
	var top: float = fl + float(d["mid"])
	var low: float = fl + float(d["low"])
	var w: float = d["w"]
	var bad := []
	var balls := ["sport_tennis_ball", "sport_pickleball", "sport_basketball"]
	for t: String in balls:
		var r := PropLib.half_width(t)
		for side: float in [1.0, -1.0]:
			for speed: float in [6.0, 14.0, 26.0]:
				for x: float in [0.3, w - 0.5]:
					var n := loose(t, Vector3(x, maxf((top + low) * 0.5, fl + r + 0.2), side * 1.7), Vector3(0, 1.0, -side * speed))
					var through := false
					var down := INF   # (how far down its foot got: it bounces on for a while. Dec 29)
					for i in 140:
						await physics_frame
						down = minf(down, n.global_position.y)
						var c := n.global_position + Vector3.UP * PropLib.height(t) * 0.5
						if c.y > low and c.y < top and absf(c.x) < w:
							through = through or c.z * side < 0.0
					if through or down > fl + 0.2:
						bad.append("%s %.0f m/s from %.0f at x %.1f: %s" % [t, speed, side, x, n.global_position])
					gone(n)
		var on_tape := loose(t, Vector3(0.4, top + 0.8, 0.01))
		var got_to := INF
		for i in 200:
			await physics_frame
			got_to = minf(got_to, on_tape.global_position.y)
		if got_to > fl + 0.2:
			bad.append("%s lies on the tape: %s" % [t, on_tape.global_position])
		gone(on_tape)
	check(bad.is_empty(), "%s at %s: 36 balls thrown at its net, none through it, none stays on its tape %s" % [kind, s, bad])
	player.unpossess()
	player.global_position = Vector3(0, fl + 0.1, 6)
	player.force_possess("sport_tennis_ball")
	await frames(2)
	player.global_position = Vector3(0.5, (top + low) * 0.5, 1.5)
	player.velocity = Vector3(0, 0, -12)
	await frames(150)
	check(player.global_position.z > 0.0 or low - fl > 0.4, "...nor does a demon who looks like one get through (%s)" % player.global_position)
	player.unpossess()


func _people(kind: String) -> void:
	await start([{"type": "building", "kind": kind, "pos": [0, 0, 0]}])
	var fl := NC.floor_y(kind)
	var d: Dictionary = NC.dims(kind)
	var bad := []
	for who: String in ["demon", "angel"]:
		player.set_role(who)
		var to: Vector3 = await walk(Vector3(float(d["px"]) + 0.8, fl + 0.05, 1.8), Vector2(0, -1), 60)
		if to.z > -1.0:
			bad.append("%s stopped beside the post: %s" % [who, to])
		if not NC.is_court(kind):
			continue
		var h: Vector2 = d["half"]
		for e: Array in [[Vector3(2, 0.05, h.y + 2.0), Vector2(0, -1)], [Vector3(h.x + 2.0, 0.05, 4), Vector2(-1, 0)], [Vector3(-h.x - 2.0, 0.05, 4), Vector2(1, 0)]]:
			to = await walk(e[0], e[1], 70)
			if not NC.on_floor(kind, Vector2(to.x, to.z)) or absf(to.y - fl) > 0.03:
				bad.append("%s from %s: %s" % [who, e[0], to])
	check(bad.is_empty(), "%s: one walks round its post%s, a demon and an angel alike %s" % [kind, ", and onto its floor from every side" if NC.is_court(kind) else "", bad])
	player.set_role("demon")


func _stands() -> void:
	for kind: String in ["tennis_court", "badminton_court", "pickle_court"]:
		var fl := NC.floor_y(kind)
		await start([{"type": "building", "kind": kind, "pos": [0, 0, 0], "size": [0.8, 1, 0.8]}, {"type": "prop", "prop": "crate", "pos": [2, fl, 3]}, {"type": "prop", "prop": "sport_tennis_ball", "pos": [-2, fl, 4]}])
		await frames(120)
		var bad := []
		for p: Node3D in main.props:
			if absf(p.global_position.y - fl) > 0.02:
				bad.append("%s %s" % [p.get_meta("prop_type"), p.global_position])
		main.rng.seed = 11
		var sunk := []
		var h: Vector2 = NC.dims(kind, Vector3(0.8, 1, 0.8))["half"]
		for i in 2000:
			main.used_spots.clear()
			var at: Vector3 = main._random_spot(0.5)
			if absf(at.x) < h.x and absf(at.z) < h.y and at.y < fl - 0.005:
				sunk.append(at)
		check(main.props.size() == 2 and bad.is_empty() and sunk.is_empty(), "%s: a crate and a ball stand on its floor, and no random prop stands sunk in it %s %s" % [kind, bad, sunk.slice(0, 3)])


func _table() -> void:
	for look in 3:
		await start([{"type": "building", "kind": "pong_table", "look": look, "pos": [0, 0, 0]}])
		var y: float = NC.TABLE.y
		var n := loose("sport_tennis_ball", Vector3(0.2, y + 0.5, 0.8))
		var high := 0.0
		for i in 40:
			await physics_frame
			high = maxf(high, -n.global_position.y)
		var on: float = n.global_position.y
		player.set_role("angel")
		var to: Vector3 = await walk(Vector3(0, 0.05, 2.6), Vector2(0, -1), 60)
		check(on > y - 0.02 and to.z > NC.TABLE.z * 0.5 - 0.05, "table %d: a ball lands on its top (%.2f), and one walks into it, not through (%s)" % [look, on, to])


func _chair() -> void:
	for look in 3:
		await start([{"type": "building", "kind": "umpire_chair", "look": look, "pos": [0, 0, 0]}])
		var bad := []
		for who: String in ["demon", "angel"]:
			player.set_role(who)
			await walk(Vector3(0, 0.05, 2.0), Vector2(0, -1), 40)
			for i in 200:
				player.test_input = {"dir": Vector2(0, -1)}
				await physics_frame
				if player.global_position.y > Gear.SEAT - 0.05 and not player.is_climbing():
					break
			player.test_input = {}
			await frames(60)
			if absf(player.global_position.y - Gear.SEAT) > 0.05:
				bad.append("%s at %s" % [who, player.global_position])
		check(bad.is_empty(), "umpire's chair %d: a demon and an angel climb its front and stand on the seat %s" % [look, bad])
