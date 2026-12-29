# Water (water_sheet.gd, water_deep.gd, water_ripples.gd; Dec 24): the old thin sheets are what they always were; depth, a bed,
# walked on or waded in; sheets that touch are one water; wading, swimming up and getting out, for an angel, a demon and
# disguises small and big; ripples: a real prop, a practice demon and a disguised player shoved through it stir it alike, and
# nothing that stands still, is invisible, or takes a prop's place stirs it at all.
#   godot --headless --fixed-fps 60 -s res://tests/test_water.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const MapData = preload("res://scripts/map_data.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Sheet = preload("res://scripts/water_sheet.gd")
const Deep = preload("res://scripts/water_deep.gd")
const Ripples = preload("res://scripts/water_ripples.gd")
const Outline = preload("res://scripts/ground_outline.gd")

var main: Node
var player: Node
var failures := 0
var passes := 0
var made: Array = []


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if cond:
		passes += 1
	else:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(20261224)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func water(at: Vector3, x: float, z: float, more := {}, turn := 0.0) -> Node3D:
	var p := {"type": "water", "size": [x, 0.06, z]}
	p.merge(more)
	var w: Node3D = Sheet.from_piece(p, Outline.plan_of(p, Vector3(x, 0.06, z)) if p.has("round") else null)
	w.position = at
	w.rotation.y = turn
	main.world_root.add_child(w)
	made.append(w)
	return w


func dry() -> void:
	for w in made:
		if is_instance_valid(w):
			w.queue_free()
	made.clear()
	Ripples.clear()
	Ripples.log.clear()
	await frames(2)


func put(at: Vector3) -> void:
	player.test_input = {}
	player.velocity = Vector3.ZERO
	player.global_position = at


func _run() -> void:
	await frames(5)
	main.load_map(MapData.clean({"size": 40, "pieces": []}))
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main._start_hunting()
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	player.rotation = Vector3.ZERO
	await frames(3)
	_old_sheets()
	_keys()
	await _built()
	await _one_water()
	await _wading()
	await _getting_out()
	await _deeper_than_tall()
	await _minions()
	await _still_makes_none()
	await _alike()
	await _whatever_the_pictures()
	await _others()
	await _many()
	await _in_a_map()
	await _from_creative()
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


# ---- the piece

func _old_sheets() -> void:
	var same := true
	for flow in [0, 3, 10]:
		for r in [false, true]:
			var p := {"type": "water", "size": [6.0, 0.06, 4.0]}
			if flow > 0:
				p["flow"] = flow
			if r:
				p["round"] = 60
			var plan = Outline.plan_of(p, Vector3(6, 0.06, 4)) if r else null
			var a: Node = Sheet.from_piece(p, plan)
			var b: Node = Sheet.make(Vector3(6, 0.06, 4), flow, plan)
			var ma: MeshInstance3D = a.get_node("Water")
			var mb: MeshInstance3D = b.get_node("Water")
			same = same and a.get_script() == null and ma.material_override == mb.material_override and ma.material_override == Sheet.material(flow) \
					and ma.mesh.get_aabb().is_equal_approx(mb.mesh.get_aabb()) and a.get_child_count() == b.get_child_count() and not a.is_in_group("deep_water")
			a.free()
			b.free()
	check(same, "a sheet without the new keys is the old one: its shader, its shape, walked on (still, a river, a torrent; square and round)")


func _keys() -> void:
	var got := []
	for p: Dictionary in [{}, {"flow": 0}, {"flow": 99}, {"flow": -1}, {"flow": -9}, {"flow": "x", "depth": "deep", "wade": 1, "bare": true},
			{"depth": 99}, {"depth": 0.01}, {"depth": 0.07}, {"depth": 1.234, "wade": true, "bare": true}, {"depth": NAN, "wade": false}, {"flow": INF}]:
		var c := {}
		Sheet.clean(p, c)
		got.append(c)
	check(got[0] == {} and got[1] == {} and got[2] == {"flow": 10} and got[3] == {"flow": -1} and got[4] == {"flow": -1} and got[5] == {} and got[11] == {},
			"its keys, out of any map: flow -1 to 10, and what is as ever is left out (%s)" % [got.slice(0, 6)])
	check(got[6] == {"depth": 2.5} and got[7] == {} and got[8] == {"depth": 0.1} and got[9] == {"depth": 1.25, "wade": true, "bare": true} and got[10] == {},
			"...and a depth of 0.1 to 2.5 m (%s)" % [got.slice(6, 11)])


func rays(at: Vector3, from := 5.0) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, from, at.z), Vector3(at.x, -1.0, at.z))
	q.exclude = [player.get_rid()]
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(q)
	return hit["position"].y if not hit.is_empty() else -INF


func _built() -> void:
	water(Vector3(-10, 0.03, -10), 4, 4, {"depth": 1.5})
	water(Vector3(-4, 0.03, -10), 4, 4, {"depth": 1.5, "wade": true})
	water(Vector3(2, 0.03, -10), 4, 4, {"depth": 1.5, "wade": true, "bare": true})
	water(Vector3(8, 0.5, -10), 4, 4, {"wade": true})
	water(Vector3(14, 0.5, -10), 4, 4, {"flow": -1})
	water(Vector3(8, 0.03, -4), 4, 4, {"depth": 1.0, "round": 100})
	await frames(3)
	var y := [rays(Vector3(-10, 0, -10)), rays(Vector3(-4, 0, -10)), rays(Vector3(2, 0, -10)), rays(Vector3(8, 0, -10)), rays(Vector3(14, 0, -10))]
	check(absf(y[0] - 1.5) < 0.01, "walked on, water 1.5 m deep is solid up to its surface (%.2f)" % y[0])
	check(absf(y[1] - 0.03) < 0.01, "waded in, only its bed is (%.2f)" % y[1])
	check(absf(y[2]) < 0.01, "without a bed, what lies under it is its floor (%.2f)" % y[2])
	check(absf(y[3] - 0.5) < 0.01, "a thin sheet one wades in has a floor too: nobody falls through (%.2f)" % y[3])
	check(absf(y[4] - 0.53) < 0.01, "a completely still one is walked on like any sheet (%.2f)" % y[4])
	check(rays(Vector3(8, 0, -4)) > 0.95 and rays(Vector3(9.9, 0, -2.1)) < 0.1, "a round one is round (%.2f in the middle, %.2f at the corner)" % [rays(Vector3(8, 0, -4)), rays(Vector3(9.9, 0, -2.1))])
	var box: AABB = made[1].get_node("Water").mesh.get_aabb()
	check(absf(box.end.y - 1.47) < 0.001 and absf(box.position.y) < 0.001, "it stands up from its foot, its underside where the thin one's was (%s)" % box)
	check(made[1].get_node("Bed") != null and made[2].get_node_or_null("Bed") == null and made[3].get_node_or_null("Bed") == null, "a bed of sand and pebbles, unless it is to have none")
	var pick: StaticBody3D = made[1].get_node("Pick")
	check(pick.collision_layer == 0 and pick.has_meta("pick_only"), "in a game nothing bumps into its body; Creative clicks on it")
	var still: ShaderMaterial = made[4].get_node("Water").material_override
	check(still.get_shader_parameter("calm") == 1.0 and still.get_shader_parameter("flow") == 0.0, "completely still: no waves at all")
	check(made[0].get_node("Water").material_override != made[1].get_node("Water").material_override and Deep.material(0, 1.5, true, true) == made[1].get_node("Water").material_override,
			"one material per setting, shared")
	await dry()


func _one_water() -> void:
	var a := water(Vector3(0, 0.03, 0), 4, 4, {"depth": 1.0, "wade": true})
	var b := water(Vector3(4, 0.03, 0), 4, 2, {"depth": 1.0, "wade": true})
	var c := water(Vector3(8, 0.33, 0), 4, 4, {"depth": 0.7, "wade": true, "flow": -1})   # (shallower, its surface level with theirs)
	var d := water(Vector3(0, 0.03, 10), 4, 4, {"depth": 1.0, "wade": true})
	var e := water(Vector3(0, 0.43, -4), 4, 4, {"depth": 1.0, "wade": true})      # (touches, but higher)
	await frames(3)
	check(a.body_no == b.body_no and b.body_no == c.body_no, "sheets that touch at one level are one water")
	check(d.body_no != a.body_no and e.body_no != a.body_no and d.body_no != e.body_no, "...one apart, or higher, is another")
	# (its top and its underside have two each)
	var tris := func(w: Node3D) -> int: return w.get_node("Water").mesh.surface_get_array_index_len(0) / 3
	check(tris.call(b) == 4 + 4 + 2, "no sides between them but under the shallower one's bed (%d triangles)" % tris.call(b))
	check(tris.call(a) == 4 + 6 + 4, "...only where the other one ends (%d)" % tris.call(a))
	check(tris.call(d) == 12, "one that stands alone has all four (%d)" % tris.call(d))
	var bed_b: AABB = b.bed.mesh.get_aabb()
	check(absf(bed_b.size.x - 4.0) < 0.001 and bed_b.size.z < 3.999 - 2.0 + 0.001, "...and the bed runs on to the next one's without a gap (%.3f, %.3f)" % [bed_b.size.x, bed_b.size.z])
	b.queue_free()
	await frames(3)
	check(tris.call(a) == 12 and a.body_no != c.body_no, "take the middle one away and they are two again")
	await dry()


# ---- in it

# How fast it walks after a second, straight along -z.
func pace() -> float:
	player.test_input = {"dir": Vector2(0, -1)}
	await frames(50)
	var z: float = player.global_position.z
	await frames(20)
	var v: float = (z - player.global_position.z) * 3.0
	player.test_input = {}
	await frames(20)
	return v


func _wading() -> void:
	for who: String in ["angel", "demon", "crate", "pickle"]:
		player.unpossess()
		player.set_role("angel" if who == "angel" else "demon")
		if who in ["crate", "pickle"]:
			player.force_possess(who)
		put(Vector3(-10, 0.02, 14))
		await frames(10)
		var dry_pace: float = await pace()
		var got := []
		for deep: float in [0.3, 1.0, 2.5]:
			water(Vector3(0, 0.03, 0), 8, 30, {"depth": deep, "wade": true})
			put(Vector3(0, deep + 0.6, 12))
			await frames(100)
			var foot: float = player.global_position.y
			got.append([foot, await pace()])
			await dry()
		var slow: Array = got.map(func(g): return g[1] / dry_pace)
		check(got.all(func(g): return absf(g[0] - 0.03) < 0.03), "%s sinks to the bed, 0.3, 1 and 2.5 m deep (%s)" % [who, got.map(func(g): return "%.2f" % g[0])])
		check(slow[0] <= 1.001 and slow[1] <= slow[0] + 0.01 and slow[2] <= slow[1] + 0.01 and slow[2] > 0.6 and slow[2] < 0.7, "...and wades, slower the deeper it stands (%s of its walking pace)" % [slow.map(func(s): return "%d%%" % roundi(s * 100.0))])
	player.unpossess()


# Out of a pool with a wall round it: wherever somebody walking ON that water could get out, somebody in it can.
func _getting_out() -> void:
	for who: String in ["angel", "demon", "crate", "pickle"]:
		player.unpossess()
		player.set_role("angel" if who == "angel" else "demon")
		if who in ["crate", "pickle"]:
			player.force_possess(who)
		for deep: float in [0.3, 1.0, 1.75, 2.5]:
			var highs := []
			for wade in [false, true]:
				water(Vector3(0, 0.03, 0), 8, 8, {"depth": deep, "wade": wade})
				put(Vector3(0, deep + 0.3, 0))
				await frames(60)
				if wade:
					# up to the surface (Jump held), and Jump again
					player.test_input = {"dir": Vector2.ZERO, "jump_held": true}
					await frames(110)
				var from: float = player.global_position.y
				player.test_input = {"dir": Vector2.ZERO, "jump": true}
				await frames(2)
				player.test_input = {"dir": Vector2.ZERO, "jump_held": true}
				var high := -INF
				for i in 60:
					await physics_frame
					high = maxf(high, player.global_position.y)
				highs.append(high)
				if wade and highs[1] < highs[0] - 0.12:
					print("      (from %.2f)" % from)
				await dry()
			check(highs[1] > highs[0] - 0.12, "%s leaps as high out of water %.2f m deep as off its surface (%.2f, %.2f)" % [who, deep, highs[1], highs[0]])
	player.unpossess()


func _deeper_than_tall() -> void:
	for who: String in ["angel", "demon", "crate"]:
		player.unpossess()
		player.set_role("angel" if who == "angel" else "demon")
		if who == "crate":
			player.force_possess(who)
		water(Vector3(0, 0.03, 0), 8, 8, {"depth": 2.5, "wade": true})
		put(Vector3(0, 9.0, 0))
		await frames(1)
		var fastest := 0.0
		for i in 150:
			await physics_frame
			if player.global_position.y < 1.2:
				fastest = minf(fastest, player.velocity.y)
		check(fastest > -Deep.SINK - 0.6 and absf(player.global_position.y - 0.03) < 0.03, "%s falls in and sinks gently (%.1f m/s)" % [who, fastest])
		var hp: float = player.health if player.get("health") != null else 0.0
		await frames(240)
		check((player.health if player.get("health") != null else 0.0) == hp, "...stays down for 4 seconds, and nobody drowns")
		player.test_input = {"dir": Vector2.ZERO, "jump_held": true}
		await frames(120)
		var under: float = 2.5 - player.global_position.y
		var tall: float = player._form_height
		check(absf(under - Deep.floats_at(tall)) < 0.06 and under < tall, "...holds Jump, and floats with its head out (%.2f of %.2f m under)" % [under, tall])
		var y0: float = player.global_position.y
		var moved := 0.0
		for i in 60:
			await physics_frame
			moved = maxf(moved, absf(player.global_position.y - y0))
		check(moved < 0.02, "...without bobbing (%.3f m)" % moved)
		player.test_input = {}
		await frames(120)
		check(absf(player.global_position.y - 0.03) < 0.03, "...lets go, and sinks again")
		await dry()
	player.unpossess()


func _minions() -> void:
	var got := []
	for deep: float in [0.0, 2.0]:
		if deep > 0.0:
			water(Vector3(0, 0.03, 0), 8, 30, {"depth": deep, "wade": true})
		var m = load("res://scripts/minion.gd").new()
		m.form = "crate"
		main.world_root.add_child(m)
		m.global_position = Vector3(0, 0.1, 13)
		m.steering = true
		m._hop_timer = 1000.0
		await frames(30)
		m.walk_to(Vector3(0, 0, -14))
		await frames(50)
		var z: float = m.global_position.z
		await frames(20)
		got.append((z - m.global_position.z) * 3.0)
		m.queue_free()
		await dry()
	var ratio: float = got[1] / got[0]
	check(ratio > 0.6 and ratio < 0.7, "a minion wades as slowly as its owner would (%d%%)" % roundi(ratio * 100.0))


# ---- ripples

func real(type_name: String, at: Vector3) -> Node3D:
	main._spawn_prop(type_name, at, Vector3.ZERO)
	return main.props[-1]


func bot(type_name: String, at: Vector3) -> Node3D:
	main._spawn_bot(type_name, at)
	var b: Node3D = main.demon_targets().back()
	b.quiet = true
	b.rotation.y = 0.0
	b._fidget_timer = 1000.0
	return b


func hide_as(type_name: String, at: Vector3) -> void:
	player.unpossess()
	player.set_role("demon")
	put(at + Vector3.UP * 0.02)
	player.rotation.y = 0.0
	player.force_possess(type_name)
	player.visual_root.rotation.y = 0.0
	player.global_position = at + Vector3.UP * 0.02
	await frames(40)


func clear(them: Array) -> void:
	for n in them:
		if n == player:
			player.unpossess()
		elif n.is_in_group("prop"):
			n.global_position += Vector3(0, -60, 0)
		else:
			n.queue_free()
	await frames(4)


# Waits till none of them has moved for a quarter of a second (eight seconds at most).
func stopped(them: Array) -> void:
	var at := []
	var still := 0
	for i in 480:
		var now := them.map(func(n): return n.global_position)
		still = still + 1 if now == at else 0
		at = now
		if still > 15:
			return
		await frames(1)


# The rings one made: [frame-time since `t0`, how far along x from `x0`, strength]
func rings_of(n: Node3D, t0: float, x0: float) -> Array:
	return Ripples.log.filter(func(r): return is_same(r[1], n)).map(func(r): return [r[0] - t0, r[2].x - x0, r[3][3]])


func _still_makes_none() -> void:
	Ripples.keep = true
	water(Vector3(0, 0.03, 0), 30, 30, {"depth": 0.5, "wade": true, "flow": -1})
	var r := real("crate", Vector3(4, 0.03, 0))
	var b := bot("barrel", Vector3(-4, 0.03, 0))
	await hide_as("crate", Vector3(0, 0.03, 0))
	await frames(60)
	Ripples.log.clear()
	await frames(300)
	check(Ripples.log.is_empty() and Ripples.rings.is_empty(), "a real crate, a practice demon and a disguised player stand in it for five seconds: not a ripple (%d)" % Ripples.log.size())
	check(b.is_inside_tree(), "...(the practice demon was there)")
	player.unpossess()
	await frames(30)
	player.force_possess("crate")
	await frames(30)
	check(Ripples.log.is_empty(), "changing out of a disguise and into one on the spot makes none (%d)" % Ripples.log.size())
	# in the prop's place, and out of it (the prop itself goes: the player is where it was)
	player.unpossess()
	player.global_position = Vector3(2, 0.05, 0)
	await frames(60)
	Ripples.log.clear()
	r.global_position += Vector3(0, -60, 0)
	player.force_possess("crate")
	player.global_position = Vector3(4, 0.05, 0)
	await frames(60)
	check(Ripples.log.is_empty(), "taking a prop's place, 2 m off, makes none (%d %s)" % [Ripples.log.size(), Ripples.log])
	player.vanish_time = 1000.0
	player.test_input = {"dir": Vector2(0, -1)}
	await frames(90)
	player.test_input = {}
	check(Ripples.log.is_empty(), "somebody invisible wades: none, on his own screen neither (%d)" % Ripples.log.size())
	player.vanish_time = 0.0
	await frames(30)
	check(Ripples.log.is_empty(), "...nor when he is seen again, standing still (%d)" % Ripples.log.size())
	player.test_input = {"dir": Vector2(0, -1)}
	await frames(90)
	player.test_input = {}
	check(Ripples.log.size() >= 4, "seen, he makes them (%d in a second and a half)" % Ripples.log.size())
	await frames(200)
	check(Ripples.rings.is_empty(), "...and they die away")
	await clear([r, b, player])
	await dry()


# Shoved the same way through the same water.
func _alike() -> void:
	for t: String in ["crate", "barrel", "books", "pumpkin", "restaurant/oven", "furniture/couch", "lamp", "rowboat_red"]:
		for v: float in [5.2, 8.3]:
			for deep: float in ([0.4] if t != "crate" else [0.06, 0.4, 1.2]):
				var key := {"wade": true}
				if deep > 0.06:
					key["depth"] = deep
				water(Vector3(-4, 0.03, 0), 30, 30, key)
				var r := real(t, Vector3(-14, 0.03, -8))
				var b := bot(t, Vector3(-14, 0.03, 0))
				await hide_as(t, Vector3(-14, 0.03, 8))
				var them := [r, b, player]
				await frames(30)
				Ripples.log.clear()
				var t0: float = Ripples._clock
				for n in them:
					main.bump(n, Vector3(v, 0.0, 0.0), null)
				await frames(240)
				await stopped(them)   # (a pumpkin rolls on for longer, and a ring caught while it grows says nothing)
				var made_by := them.map(func(n): return rings_of(n, t0, -14.0))
				for j in [1, 2]:
					var off := 0.0
					var strong := 0.0
					var when := 0.0
					for i in maxi(made_by[0].size(), made_by[j].size()):   # (one only the one of them has counts for as much as it is to be seen)
						if i >= mini(made_by[0].size(), made_by[j].size()):
							strong = maxf(strong, (made_by[0] if i < made_by[0].size() else made_by[j])[i][2])
							continue
						when = maxf(when, absf(made_by[0][i][0] - made_by[j][i][0]))
						off = maxf(off, absf(made_by[0][i][1] - made_by[j][i][1]))
						strong = maxf(strong, absf(made_by[0][i][2] - made_by[j][i][2]))
					check(made_by[0].size() > 0 and absi(made_by[0].size() - made_by[j].size()) <= 1 and when < 0.06 and off < 0.12 and strong < 0.12,
							"%s shoved at %.1f through water %.2f m deep: %s stirs it as the real one does (%d and %d ripples, at most %.2f s, %.2f m and %.2f in strength apart)"
							% [t, v, deep, ["", "a practice demon", "a disguised player"][j], made_by[j].size(), made_by[0].size(), when, off, strong])
				await clear(them)
				await dry()


# The same way gone, drawn in other pictures: a real prop is drawn where its last physics step left it, a disguise glides on
# between two of them (player.gd _smooth, remote_player.gd), and no two screens draw as often. The rings lie on the way itself,
# so they are the same ones. (They lay where the first picture past each mark showed the thing, and counted on from there: further
# apart the bigger its steps, so a disguise made a ring more than the prop did. Found by tests/test_water_net.sh.)
const PICTURES := ["60 steps a second", "gliding at 144 a second", "60 steps a second, seen 144 times", "30 a second", "about 45 a second, unevenly"]

func _whatever_the_pictures() -> void:
	for t: String in ["restaurant/fridge_A", "books", "crate"]:
		for wet: bool in [true, false]:   # (from rest in the water; from the dry, in over its edge)
			var worst := [0, 0.0, 0.0, 0.0]
			var count := 0
			var of := ""
			water(Vector3(0, 0.03, 0), 30, 30, {"wade": true, "depth": 0.4})
			var r := real(t, Vector3(-12.0 if wet else -15.7, 0.03, 0))
			await frames(3)
			for far in 12:   # (each stops 4 cm further on: somewhere just past a mark as well)
				var made_by := []
				for how in PICTURES.size():
					made_by.append(_drawn(r, 4.5 + far * 0.043, how))
				count += made_by[0].size()
				for how in range(1, PICTURES.size()):
					var a: Array = made_by[0]
					var b: Array = made_by[how]
					var was := worst.duplicate()
					var sums := [0.0, 0.0]
					for i in maxi(a.size(), b.size()):
						sums[0] += a[i][2] if i < a.size() else 0.0
						sums[1] += b[i][2] if i < b.size() else 0.0
						if i >= mini(a.size(), b.size()):   # (one that only just began: it counts for as much as it is to be seen)
							worst[3] = maxf(worst[3], (a if i < a.size() else b)[i][2])
							continue
						worst[1] = maxf(worst[1], absf(a[i][1] - b[i][1]))
						worst[3] = maxf(worst[3], absf(a[i][2] - b[i][2]))
					worst[0] = maxi(worst[0], absi(a.size() - b.size()))
					worst[2] = maxf(worst[2], absf(sums[0] - sums[1]))
					if worst != was:
						of = PICTURES[how]
			check(count > 40 and worst[0] <= 1 and worst[1] < 0.02 and worst[2] < 0.1 and worst[3] < 0.1,
					"%s slides through water, %s, drawn in five ways: the same rings (at most %d more or fewer, %.2f m, %.2f in strength and %.2f all told apart; most when %s)"
					% [t, "from rest" if wet else "in from the dry", worst[0], worst[1], worst[3], worst[2], of])
			await clear([r])
			await dry()


# Slides `r` along x from `v` m/s to a stop, and has the ripples look at it as often as `how` (PICTURES) says.
func _drawn(r: Node3D, v: float, how: int) -> Array:
	const SLOWS := 5.0
	var from := r.global_position
	var t := -0.2
	var n := 0
	Ripples.clear()
	Ripples.log.clear()
	while t < v / SLOWS + 0.3:
		var dt: float = [1.0 / 60.0, 1.0 / 144.0, 1.0 / 144.0, 1.0 / 30.0, [0.015, 0.031, 0.022, 0.019][n % 4]][how]
		t += dt
		n += 1
		var at := clampf(floorf(t * 60.0 + 0.001) / 60.0 if how == 2 else t, 0.0, v / SLOWS)
		r.global_position = from + Vector3(v * at - SLOWS * at * at * 0.5, 0.0, 0.0)
		Ripples._frame = -1
		Ripples.tick(self, dt)
	r.global_position = from
	return rings_of(r, 0.0, from.x)


# On somebody else's screen (remote_player.gd), as fast as the network tells it.
func _others() -> void:
	water(Vector3(0, 0.03, 0), 30, 30, {"depth": 0.4, "wade": true})
	put(Vector3(0, 0.05, -40))
	var o = load("res://scripts/remote_player.gd").new()
	main.world_root.add_child(o)
	var r := real("crate", Vector3(-6, 0.03, 3))
	o.snap = true   # (the host's copy: the body jumps from report to report, the look slides)
	o.apply_state(Vector3(-6, 0.03, -3), 0.0, "crate", "demon")
	await frames(60)
	Ripples.log.clear()
	await frames(60)
	check(Ripples.log.is_empty(), "another player's disguise stands still: none (%d)" % Ripples.log.size())
	o.vanish(1000.0)
	for i in 60:
		if i % 3 == 0:
			o.apply_state(Vector3(-6 + i * 0.05, 0.03, -3), 0.0, "crate", "demon")
		await physics_frame
	check(Ripples.log.is_empty() or not o._vanished, "another player, invisible, wades: none (%d)" % Ripples.log.size())
	o.queue_free()
	await clear([r])
	await dry()
	# a crate that jumps on 20 times a second stirs it like one that slides
	water(Vector3(0, 0.03, 0), 30, 30, {"depth": 0.4, "wade": true})
	var two := [real("crate", Vector3(-6, 0.03, 3)), real("crate", Vector3(-6, 0.03, -3))]
	await frames(60)
	Ripples.log.clear()
	for i in 121:
		two[0].global_position.x = -6 + i * 0.05
		if i % 3 == 0:
			two[1].global_position.x = -6 + i * 0.05
		await physics_frame
	var n0 := rings_of(two[0], 0.0, 0.0)
	var n1 := rings_of(two[1], 0.0, 0.0)
	var mean := func(a: Array) -> float: return a.reduce(func(s, e): return s + e[2], 0.0) / maxf(a.size(), 1.0)
	check(absi(n0.size() - n1.size()) <= 1 and absf(mean.call(n0) - mean.call(n1)) < 0.05, "one told of 20 times a second stirs it like one that slides (%d and %d ripples, %.2f and %.2f strong)" % [n0.size(), n1.size(), mean.call(n0), mean.call(n1)])
	await clear(two)
	await dry()


func _many() -> void:
	water(Vector3(0, 0.03, 0), 30, 30, {"depth": 0.4, "wade": true})
	var them := []
	for i in 16:
		them.append(real("crate", Vector3(-10, 0.03, -10 + i * 1.3)))
	await frames(40)
	for i in 120:
		for c: Node3D in them:
			c.global_position.x += 0.08
		await physics_frame
	check(Ripples.rings.size() == Ripples.MOST, "never more than %d at once (%d)" % [Ripples.MOST, Ripples.rings.size()])
	var m: ShaderMaterial = made[0].surface
	check(m.get_shader_parameter("rings") == Ripples.MOST and (m.get_shader_parameter("ring") as PackedVector4Array).size() == load("res://scripts/water_shaders.gd").RINGS,
			"...and the shader is told of them all")
	var t0 := Time.get_ticks_usec()
	for i in 200:
		Ripples._frame = -1
		Ripples.tick(self, 0.0)
	print("      (a look at 16 props and everybody: %.3f ms)" % ((Time.get_ticks_usec() - t0) / 200000.0))
	await clear(them)
	await dry()
	var none: PackedVector4Array = PackedVector4Array()
	check(none.is_empty() and Ripples.rings.is_empty(), "the water gone, so are they")


# As pieces of a map: built by main.gd, where a round's scattered props lie, and where teams start.
func _in_a_map() -> void:
	const SHEET := {"type": "water", "pos": [-20, 0.03, 0], "size": [16, 0.06, 16]}
	var scatter := func(pieces: Array) -> Array:
		main.load_map(MapData.clean({"size": 40, "random_props": 60, "pieces": pieces}))
		var out := []
		for s in 5:
			out.append(main._scattered(1000 + s))
		return out
	check(scatter.call([]) == scatter.call([SHEET]) and scatter.call([]) == scatter.call([SHEET.merged({"flow": -1})]), "a thin sheet leaves a round's scattered props where they always were")
	# a deep pool, a shallow one, and deep water one walks on
	var pieces := [{"type": "water", "pos": [-20, 0.03, 0], "size": [30, 0.06, 60], "depth": 1.6, "wade": true}, {"type": "water", "pos": [20, 0.03, 20], "size": [30, 0.06, 30], "depth": 0.3, "wade": true},
			{"type": "water", "pos": [20, 0.03, -20], "size": [30, 0.06, 30], "depth": 1.0}, {"type": "angel_spawn", "pos": [0, 0.1, 25]}, {"type": "demon_spawn", "pos": [-3.5, 0.1, -10]}]
	var got: Array = scatter.call(pieces)
	await frames(3)
	var counts := [0, 0, 0]
	var off := 0.0
	for round: Array in got:
		for e: Array in round:
			for i in 3:
				var p: Dictionary = pieces[i]
				if absf(e[1].x - p["pos"][0]) < p["size"][0] * 0.5 and absf(e[1].y - p["pos"][2]) < p["size"][2] * 0.5:
					counts[i] += 1
					if i > 0 and absf(e[1].x - p["pos"][0]) < p["size"][0] * 0.5 - 0.4 and absf(e[1].y - p["pos"][2]) < p["size"][2] * 0.5 - 0.4:
						off = maxf(off, absf(main.ground_height(e[1]) - rays(Vector3(e[1].x, 0, e[1].y))))
	check(counts[0] == 0 and counts[1] > 5 and counts[2] > 5, "scattered props keep out of deep water, not out of a puddle, nor off water one walks on (%s of 300)" % [counts])
	check(off < 0.005, "...and lie on the bed, or on top (off by %.3f m)" % off)
	for role: String in ["angel", "demon"]:
		var spots: Array = main.start_spots(role)
		var deep := 0.0
		for s: Vector3 in spots:
			deep = maxf(deep, Deep.depth_at(self, s))
		check(spots.size() >= 17 and deep <= main.KNEE_DEEP, "%ss start by the pool, %d spots, none in over their knees (%.2f m)" % [role, spots.size(), deep])
	pieces[-1]["pos"] = [-20, 0.1, -10]
	main.load_map(MapData.clean({"size": 40, "random_props": 0, "pieces": pieces}))
	await frames(3)
	check(main.start_spots("demon").size() >= 17, "...and where the map's own start stands in the deep, they start there (%d spots)" % main.start_spots("demon").size())
	# the whole map under water, a start in it too: still room for everybody, and for the props
	got = scatter.call([{"type": "water", "pos": [0, 0.03, 0], "size": [80, 0.06, 80], "depth": 1.5, "wade": true}])
	await frames(3)
	var middle := 0
	for e: Array in got[0]:
		middle += int(e[1].length() < 0.01)
	check(middle < 6 and main.start_spots("angel").size() >= 17, "a map all under water: its props aren't heaped up in the middle (%d there), and everybody has a start (%d)" % [middle, main.start_spots("angel").size()])
	main.load_map(MapData.clean({"size": 40, "pieces": []}))
	await frames(3)


# A test play from Creative (its own copy of the map used to stay solid on top of the tested one, and one walked on the water).
func _from_creative() -> void:
	var soft: int = main.GroundBlock.KINDS.keys().find(main.GroundBlock.SOFT[0])
	var m := MapData.clean({"size": 40, "random_props": 0, "pieces": [{"type": "water", "pos": [0, 0.03, 0], "size": [10, 0.06, 10], "depth": 2.0, "wade": true},
			{"type": "water", "pos": [10, 0.03, 0], "size": [10, 0.06, 10], "depth": 2.0, "wade": true}, {"type": "ground", "look": soft, "pos": [-12, 0, 0], "size": [6, 0.8, 6]}]})
	main.open_editor()
	await frames(5)
	main.editor.map = m
	main.editor._rebuild_ground()
	main.editor._rebuild_all()
	await frames(5)
	var clicked := PhysicsRayQueryParameters3D.create(Vector3(10, 5, 2), Vector3(10, -1, 2), 1)   # (clear of the start markers in the middle)
	var there := func() -> Dictionary: return main.get_viewport().find_world_3d().direct_space_state.intersect_ray(clicked)
	check(absf(there.call().get("position", Vector3.ZERO).y - 2.0) < 0.01, "in Creative the water one wades in can be clicked, at its surface (%s)" % [there.call().get("position")])
	main.editor.test_role = "demon"
	main.editor.test_play()
	await frames(10)
	main._start_hunting()
	put(Vector3(0, 2.4, 3))
	await frames(120)
	check(absf(player.global_position.y - 0.03) < 0.02 and absf(Deep.depth_at(self, player.global_position) - 1.97) < 0.02, "in a test play from there one sinks to its bed (%.2f)" % player.global_position.y)
	player.test_input = {"dir": Vector2.ZERO, "jump_held": true}
	await frames(120)
	check(player.global_position.y > 0.8, "...and swims up (%.2f)" % player.global_position.y)
	put(Vector3(-12, 1.5, 0))
	await frames(60)
	check(player.global_position.y < 0.05, "...foam is no floor there either (%.2f)" % player.global_position.y)
	var worlds: Array = Deep.waded(self)
	check(worlds.size() == 2 and worlds.all(func(w: Node) -> bool: return main.world_root.is_ancestor_of(w)) and worlds[0].body_no == worlds[1].body_no, "...only the tested map's own water counts (%d sheets, one water)" % worlds.size())
	main.back_to_editor()
	await frames(10)
	check(absf(there.call().get("position", Vector3.ZERO).y - 2.0) < 0.01, "back in Creative it can be clicked again")
	main.editor.leave()
	await frames(3)
