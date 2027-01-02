# The music store's awning, a keyboard that plays under your feet (awning_piano.gd; Dec 26). Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_awning.gd
# Every key its own note, in tune; run along it and you hear them in order, on a slow PC the same ones; and nobody is given away:
# a disguise plays what a real prop plays, what lies still plays nothing, nor does whoever changes places with a prop there.
extends SceneTree

const InItsPlace = preload("res://tests/in_its_place.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Piano = preload("res://scripts/awning_piano.gd")
const Bodies = preload("res://scripts/bodies.gd")

var main: Node
var player: CharacterBody3D
var store: Node3D
var keys: Node3D
var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(20261226)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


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
	store = HB.make("music", 1)
	main.world_root.add_child(store)
	store.global_position = Vector3(0, 0.03, -6)
	keys = store.find_child("Keys", true, false)
	await frames(3)
	if "--climb" in OS.get_cmdline_user_args():   # (only the way up in Last Call: half a minute)
		await _last_call()
		print("%d failures" % failures if failures > 0 else "ALL PASS")
		quit(1 if failures > 0 else 0)
		return
	check(keys != null and keys.key_count() == 60, "the awning is a keyboard of 60 keys")
	Piano.keep = true
	_in_tune()
	_solid()
	await _runs()
	await _slow()
	await _alike()
	await _still()
	await _places()
	await _unseen()
	await _two_stores()
	await _up_there()
	await _last_call()
	print("%d failures" % failures if failures > 0 else "ALL PASS")
	quit(1 if failures > 0 else 0)


# On the keyboard -> in the world, `up` over the white keys.
func on(x: float, z: float, up := 0.0) -> Vector3:
	return keys.global_transform * Vector3(x, Piano.TOP, z) + Vector3.UP * up


func played() -> Array:
	return Piano.heard.map(func(e: Array) -> int: return e[1])


func away() -> void:
	player.test_input = {}
	if player.possessed_type != "":
		player.unpossess()
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(14, 0.1, 12)
	await frames(30)
	Piano.heard.clear()


# ---------------------------------------------------------------- the notes

func _in_tune() -> void:
	var ok := true
	var worst := 0.0
	for i in 60:
		var m: int = keys.note(i)
		var s := Piano.sample(m)
		var stream: AudioStream = load("res://assets/awning_piano/note_%d.ogg" % s[0]) if ResourceLoader.exists("res://assets/awning_piano/note_%d.ogg" % s[0]) else null
		ok = ok and stream != null and stream.get_length() > 1.5 and stream.get_length() < 4.0 and not stream.loop
		worst = maxf(worst, absf(float(s[0]) + 12.0 * log(float(s[1])) / log(2.0) - m))
		ok = ok and absi(int(s[0]) - m) <= 2
	check(ok, "every key has a recording at most two semitones away")
	check(worst < 0.0001, "...and comes out on its own note")
	var by_place := range(60)
	by_place.sort_custom(func(a: int, b: int) -> bool: return keys.middle(a).x < keys.middle(b).x)
	var up := true
	for i in 59:
		up = up and keys.note(by_place[i + 1]) == keys.note(by_place[i]) + 1
	check(up and keys.note(by_place[0]) == 36, "from left to right each is a semitone over the last, C2 to B6 (%d to %d)" % [keys.note(by_place[0]), keys.note(by_place[59])])
	check(range(60).all(func(i: int) -> bool: return keys.key_at(keys.middle(i).x, keys.middle(i).y) == i), "each is found at its own middle")


# As solid as it looks: the white keys' tops, all over.
func _solid() -> void:
	var space := player.get_world_3d().direct_space_state
	var worst := 0.0
	var n := 0
	for i in 40:
		for z: float in [0.15, 0.5, 0.9, 1.3]:
			var p := on(-5.2 + 10.4 * i / 39.0, z)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p - Vector3.UP * 0.5, 1))
			if hit.is_empty():
				worst = INF
			else:
				worst = maxf(worst, absf(hit["position"].y - p.y))
			n += 1
	check(worst < 0.006, "what you stand on is where the white keys are drawn (%.1f mm off at most, %d spots)" % [worst * 1000.0, n])


# ---------------------------------------------------------------- people

func _go(dir: Vector2, from: Vector3, n: int, more := {}) -> void:
	player.global_position = from
	player.velocity = Vector3.ZERO
	player.pivot.rotation.y = 0.0
	player.rotation.y = 0.0
	player.test_input = {}
	await frames(30)
	Piano.heard.clear()
	player.test_input = {"dir": dir}
	player.test_input.merge(more)
	await frames(n)
	player.test_input = {}


func _runs() -> void:
	for who: String in ["demon", "angel"]:
		await away()
		main.role = who
		player.set_role(who)
		await _go(Vector2(1, 0), on(-5.1, 1.2, 0.03), 85)
		var got := played()
		var whites := got.filter(func(k: int) -> bool: return k < 35)
		var inorder := true
		for i in whites.size() - 1:
			inorder = inorder and whites[i + 1] == whites[i] + 1
		check(got.size() == whites.size() and got.size() > 15 and inorder, "%s runs along the front: %d white keys, each once, in order" % [who, got.size()])
		await frames(30)
		var y := player.global_position.y
		check(absf(y - (on(0, (keys.global_transform.affine_inverse() * player.global_position).z)).y) < 0.05, "...and stands on them (%.3f m up)" % (y - store.global_position.y))
	main.role = "demon"
	player.set_role("demon")
	await away()
	# along the back: black ones too
	await _go(Vector2(1, 0), on(-5.1, 0.55, 0.03), 85)
	var notes := played().map(func(k: int) -> int: return keys.note(k))
	var semis := notes.size() > 28
	for i in notes.size() - 1:
		semis = semis and int(notes[i + 1]) - int(notes[i]) in [1, 2]
	check(semis and played().any(func(k: int) -> bool: return k >= 35), "along the back the black ones play as well (%d notes)" % notes.size())
	# the light goes out and the key comes up behind you
	await frames(40)
	var down := 0
	for i in 60:
		down += int(keys._down[i] > 0.01)
	check(down == 1, "behind you they have come up again (%d down)" % down)
	Piano.heard.clear()
	await frames(150)
	var k := -1
	for i in 60:
		if keys._down[i] > 0.99:
			k = i
	check(k >= 0 and keys._lit[k] == 0.0 and Piano.heard.is_empty(), "the one you stand on stays down, goes dark and is quiet")
	# hop on the spot
	player.test_input = {"dir": Vector2.ZERO, "jump": true}
	await frames(12)
	player.test_input = {}
	await frames(60)
	check(played() == [k], "hop on it and it plays once more (%s, on %d)" % [played(), k])


# A PC that draws 8 pictures a second plays the same run.
func _slow() -> void:
	var want := []
	for every: int in [1, 7]:
		await away()
		keys.set_process(false)
		player.global_position = on(-5.1, 0.6, 0.03)
		await frames(20)
		Piano.heard.clear()
		player.set_physics_process(false)
		keys._process(0.0)
		keys._process(1.0)
		Piano.heard.clear()
		for i in 141:
			player.global_position = on(-5.1 + 10.2 * i / 140.0, 0.6 + 0.6 * i / 140.0)
			if i % every == 0:
				keys._process(every / 60.0)
			await physics_frame
		if every == 1:
			want = played()
		else:
			check(want.size() > 30 and played() == want, "at 8 pictures a second the same %d notes (%d)" % [want.size(), played().size()])
		player.set_physics_process(true)
		keys.set_process(true)


# ---------------------------------------------------------------- props, real and not

func real(type_name: String, at: Vector3) -> Node3D:
	main._spawn_prop(type_name, at, Vector3.ZERO)
	return main.props[-1]


# A real crate is knocked along the keys. A disguise is then taken the same way, and somebody else's, and a practice demon.
func _alike() -> void:
	for type: String in ["crate", "barrel", "books"]:
		if not PropLib.TYPES.has(type):
			continue
		await away()
		var c := real(type, on(-4.6, 0.9, 0.05))
		main.knock_prop(c.get_meta("prop_index"), Vector3.ZERO)
		await frames(60)
		Piano.heard.clear()
		await frames(60)
		check(Piano.heard.is_empty(), "a real %s lies on the keys and they are quiet" % type)
		var way := [[c.global_transform, (c.get_child(0) as Node3D).transform]]
		main.knock_prop(c.get_meta("prop_index"), Vector3(9, 2.5, 0))
		for i in 150:
			await physics_frame
			way.append([c.global_transform, (c.get_child(0) as Node3D).transform])
		var want := played()
		check(want.size() >= 3, "...knocked along, it plays %d of them" % want.size())
		c.global_position.y -= 60.0
		# the very same way, whatever it is
		var them := {"another real one": real(type, on(-4.6, 0.9, 0.05))}
		player.set_role("demon")
		player.global_position = on(-4.6, 0.9, 0.05)
		player.force_possess(type)
		player.set_physics_process(false)
		player.set_process(false)
		them["our own disguise"] = player
		var o = load("res://scripts/remote_player.gd").new()
		main.world_root.add_child(o)
		o.apply_state(Vector3(0, 0.1, 14), 0.0, type, "demon")
		await frames(20)
		o.set_process(false)
		o.set_physics_process(false)
		them["another player's"] = o
		main._spawn_bot(type, Vector3(3, 0.1, 14))
		var b: Node3D = main.demon_targets().back()
		b.set_process(false)
		b.set_physics_process(false)
		them["a practice demon"] = b
		for who: String in them:
			var n: Node3D = them[who]
			for e: String in them:
				if e != who:
					them[e].global_position = Vector3(0, 0.1, 16)
			var look: Node3D = n._prop_visual() if n == player else (n._visual if n == o else n.get_child(0))
			keys._seen.erase(n.get_instance_id())
			var mine := look.transform
			for i in way.size():
				# (what counts is where it is drawn)
				look.global_transform = way[i][0] * way[i][1]
				n.global_position = (way[i][0] as Transform3D).origin
				look.global_transform = way[i][0] * way[i][1]
				if i == 0:
					await frames(3)
					Piano.heard.clear()
				await physics_frame
			check(played() == want, "%s, taken the same way, plays the same %d (%s)" % [who, want.size(), played() if played() != want else ""])
			look.transform = mine
		player.set_physics_process(true)
		player.set_process(true)
		o.queue_free()
		b.queue_free()
		them["another real one"].global_position.y -= 60.0


# A disguise that stands there and trembles a little, right on the crack between two keys.
func _still() -> void:
	await away()
	player.set_physics_process(false)
	player.global_position = on(keys.middle(12).x + keys._kw * 0.5, 1.2)
	await frames(30)
	Piano.heard.clear()
	var x := player.global_position
	for i in 120:
		player.global_position = x + Vector3(0.012 * sin(i * 1.7), 0.02 * absf(sin(i * 0.9)), 0.01 * cos(i))
		await physics_frame
	check(Piano.heard.is_empty(), "a tremble on the crack between two keys plays nothing (%d)" % Piano.heard.size())
	player.set_physics_process(true)


# Taking a prop's place, leaving one, a prop that is simply there when the round starts.
func _places() -> void:
	await away()
	var c := real("crate", on(1.0, 0.9, 0.05))
	main.knock_prop(c.get_meta("prop_index"), Vector3.ZERO)
	await frames(90)
	var k := -1
	for i in 60:
		if keys._down[i] > 0.99:
			k = i
	check(k >= 0, "a prop holds its key down (%d)" % k)
	Piano.heard.clear()
	var least := 1.0
	player.global_position = Vector3(0, 0.1, 10)
	await frames(5)
	InItsPlace.put(main, c.get_meta("prop_index"))
	for i in 90:
		await physics_frame
		least = minf(least, keys._down[k])
	check(player.possessed_type == "crate" and player.global_position.distance_to(on(1.0, 0.9)) < 1.2, "a demon takes its place (%s, %.2f m off)" % [player.possessed_type, player.global_position.distance_to(on(1.0, 0.9))])
	check(Piano.heard.is_empty() and least > 0.99, "...and the keys say nothing, and don't stir (%d notes, %.2f)" % [Piano.heard.size(), least])
	var other := HB.make("music", 0)
	main.world_root.add_child(other)
	other.global_position = Vector3(0, 0.03, -30)
	var ok := other.find_child("Keys", true, false)
	real("crate", ok.global_transform * Vector3(0.5, Piano.TOP + 0.02, 0.9))
	await frames(60)
	check(Piano.heard.is_empty(), "a prop that is there from the start makes no sound")
	other.queue_free()
	await frames(2)


func _unseen() -> void:
	await away()
	var before: PackedInt32Array = keys._held.duplicate()   # (a prop lies there still)
	player.vanish_time = 1000.0
	await _go(Vector2(1, 0), on(-5.1, 1.2, 0.03), 80, {})
	await frames(30)
	check(Piano.heard.is_empty() and keys._held == before and player.is_on_floor() and player.global_position.y > 3.0, "nobody invisible plays a note or holds a key down, also on their own screen")
	player.vanish_time = 0.0
	await frames(60)
	check(Piano.heard.is_empty(), "...nor as they come back")


func _two_stores() -> void:
	await away()
	var other := HB.make("music", 2)
	main.world_root.add_child(other)
	other.global_position = Vector3(0, 0.03, -30)
	var ok := other.find_child("Keys", true, false)
	await frames(2)
	await _go(Vector2(1, 0), on(-2.0, 1.2, 0.03), 40)
	var here: MultiMesh = keys.get_node("White").multimesh
	var there: MultiMesh = ok.get_node("White").multimesh
	check(here != there and range(35).all(func(i: int) -> bool: return there.get_instance_custom_data(i).r == 0.0), "another store's keys stay up and dark")
	other.queue_free()
	await frames(2)


# ---------------------------------------------------------------- how you get up there

func _is_up() -> bool:
	var q: Vector3 = keys.global_transform.affine_inverse() * player.global_position
	return player.is_on_floor() and absf(q.y - Piano.TOP) < 0.1 and q.z > 0.0 and q.z < 1.5


func _in_the_street(who: String, skills: Array, z: float, up: float) -> void:
	main.role = who
	player.set_role(who)
	player.loadout[who] = skills
	player.global_position = Vector3(1.5, 0.1, z)
	player.rotation.y = 0.0
	player.pivot.rotation = Vector3(deg_to_rad(up), 0, 0)
	player.skill_cd.clear()
	player.clear_dash()
	player.hatred = 100.0
	player.skill_lock = 0.0
	await frames(20)


func _up_there() -> void:
	# a Flying Dash from the street up to the parapet, and a step off it
	await away()
	await _in_the_street("angel", ["dash", "vacuum"], 4.0, 42.0)
	player.test_input = {"dir": Vector2(0, -1), "jump": true}
	await frames(14)
	player.use_skill(0)
	await frames(3)
	player.test_input = {}
	await frames(120)
	var high := player.global_position.y
	player.test_input = {"dir": Vector2(0, 1)}
	for i in 60:
		await frames(1)
		if player.global_position.y < high - 0.1:
			break
	player.test_input = {"dir": Vector2(0, -1)}   # (and back against the wall as he drops)
	await frames(50)
	player.test_input = {}
	await frames(60)
	check(high > 3.0 and _is_up(), "an angel gets up there: a Flying Dash to the parapet (%.1f m), and off it onto the keys (%.2v)" % [high, player.global_position])
	# a Holy Leap straight onto them
	await away()
	await _in_the_street("angel", ["leap", "vacuum"], 0.6, 0.0)
	player.test_input = {"dir": Vector2.ZERO, "jump": true}
	await frames(10)
	player.test_input = {"dir": Vector2(0, -1)}
	for i in 60:
		await frames(1)
		if player.global_position.z < -0.7:
			break
	player.test_input = {}
	await frames(120)
	check(_is_up(), "...or a Holy Leap from the street (%.2v)" % [player.global_position])
	# a demon: a Teleport to where he looks
	await away()
	await _in_the_street("demon", ["teleport", "minion"], 9.0, 0.0)
	for i in 8:   # (the camera hangs behind him: till the crosshair is on the keys)
		var to: Vector3 = on(1.5, 0.45) - player.camera.global_position
		player.pivot.rotation.x = atan2(to.y, -to.z)
		await frames(3)
	player.use_skill(0)
	await frames(60)
	check(_is_up(), "a demon gets up there with a Teleport (%.2v)" % [player.global_position])


# Of eight ways to walk off from there, jumping: how many get us a meter away?
func _ways_from(at: Vector3) -> int:
	var ways := 0
	for t in 8:
		player.global_position = at
		player.velocity = Vector3.ZERO
		for i in 60:
			player.test_input = {"dir": Vector2.RIGHT.rotated(TAU * t / 8.0), "jump": i % 20 == 2}
			await frames(1)
			if Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() > 1.0:
				ways += 1
				break
	player.test_input = {}
	return ways


# Standing on it, however wide (a crate on the slope stands on its back edge, its middle some way over the keys).
func _on_awning() -> bool:
	var q: Vector3 = keys.global_transform.affine_inverse() * player.global_position
	return player.is_on_floor() and q.y > Piano.TOP - 0.1 and q.y < Piano.TOP + 0.25 and q.z > 0.0 and q.z < 1.5 and absf(q.x) < 5.4


# In Last Call the crates beside the store are a way up for everybody, with nothing but plain jumps (Dec 27).
func _last_call() -> void:
	main.load_map(MapData.load_file("res://maps/last_call.json"))
	main.role = "demon"
	main.start_practice()
	await frames(10)
	main._start_hunting()
	main.time_left = 100000.0
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	keys = main.world_root.find_child("Keys", true, false)
	check(keys != null, "Last Call has the store with the keys on its awning")
	if keys == null:
		return
	for who: String in ["angel", "demon", "crate", "trash_can", "barrel"]:
		player.test_input = {}
		if player.possessed_type != "":
			player.unpossess()
		main.role = "angel" if who == "angel" else "demon"
		player.set_role(main.role)
		player.rotation.y = 0.0
		player.pivot.rotation = Vector3.ZERO
		player.velocity = Vector3.ZERO
		if not who in ["angel", "demon"]:
			player.force_possess(who)
		var tries := 0
		var fell := []   # (whoever falls starts over at the bottom, as anybody would)
		while tries < 5 and not (tries > 0 and _on_awning()):
			tries += 1
			player.global_position = Vector3(-12.9, 0.16, 2.2)
			player.velocity = Vector3.ZERO
			await frames(20)
			var steps := [Vector3(-14.13, 0.892, 2.08), Vector3(-14.94, 1.654, 2.06), Vector3(-14.96, 2.416, 1.25), on(-4.8, 0.9)]
			for n in steps.size():
				var to: Vector3 = steps[n]
				for i in 90:
					var d := Vector2(to.x - player.global_position.x, to.z - player.global_position.z)
					if d.length() < 0.12 and absf(player.global_position.y - to.y) < 0.15 and player.is_on_floor():
						break
					# (as one steers: full speed far off, and holding back in time; once more if the jump fell short)
					var dir := (d * 3.0 - Vector2(player.velocity.x, player.velocity.z) * 0.35).limit_length(1.0)
					player.test_input = {"dir": dir, "jump": i % 45 == 2}
					await frames(1)
				player.test_input = {}
				await frames(15)
				if player.global_position.y < to.y - 0.3:
					fell.append("step %d, at %.2v" % [n + 1, player.global_position])
					break
		check(_on_awning(), "...%s gets up there over the crates with four plain jumps (at try %d, %.2v) %s" % [who, tries, player.global_position, fell])

	# ...and nobody is stuck about the crates: let down between them and the awning's edge, behind them, between them and the drum
	var stuck := []
	for who: String in ["angel", "demon", "crate", "barrel"]:
		player.test_input = {}
		if player.possessed_type != "":
			player.unpossess()
		main.role = "angel" if who == "angel" else "demon"
		player.set_role(main.role)
		player.rotation.y = 0.0
		player.pivot.rotation = Vector3.ZERO
		if not who in ["angel", "demon"]:
			player.force_possess(who)
		for from: Vector3 in [Vector3(-14.96, 3.5, 0.76), Vector3(-14.5, 3.5, 0.76), Vector3(-15.35, 3.4, 0.8), Vector3(-14.96, 0.2, 0.2), Vector3(-14.35, 2.6, 1.3), Vector3(-15.6, 0.2, 1.9)]:
			player.test_input = {}
			player.global_position = from
			player.velocity = Vector3.ZERO
			await frames(60)
			var at := player.global_position
			var ways: int = await _ways_from(at)
			if ways < 3:
				stuck.append([who, from, at.snapped(Vector3.ONE * 0.01), ways])
	check(stuck.is_empty(), "...and nobody is stuck between the crates and the awning, or behind them: at least three of eight ways off, wherever they come down %s" % [stuck])

	# ...and from up there nobody gets out of the map, or into anything shut
	var bad := []
	var highest := 0.0
	for who: String in ["angel", "demon"]:
		player.test_input = {}
		if player.possessed_type != "":
			player.unpossess()
		main.role = who
		player.set_role(who)
		player.rotation.y = 0.0
		player.pivot.rotation = Vector3.ZERO
		for from: Vector3 in [Vector3(-14.96, 2.44, 1.25), on(4.8, 0.8, 0.03), on(0.0, 0.3, 0.03), on(-4.8, 0.8, 0.03)]:
			for t in 8:
				player.global_position = from
				player.velocity = Vector3.ZERO
				var way := Vector2.RIGHT.rotated(TAU * t / 8.0)
				for i in 200:
					player.test_input = {"dir": way, "run": true, "jump": i % 30 == 5}
					await frames(1)
					highest = maxf(highest, player.global_position.y)
				player.test_input = {}
				await frames(50)
				var at := player.global_position
				var body: Array = Bodies.solid(who)
				if main.lost_at(at):   # (the game's own rule for who is out of the map)
					bad.append([who, "is out of the map", from.snapped(Vector3.ONE * 0.1), t, at.snapped(Vector3.ONE * 0.1)])
				elif load("res://scripts/unstick.gd").shut_in(player.get_world_3d().direct_space_state, body[0], body[1], at, [player.get_rid()]) and await _ways_from(at) < 2:
					bad.append([who, "is shut in", from.snapped(Vector3.ONE * 0.1), t, at.snapped(Vector3.ONE * 0.1)])   # (on foot, and jumping too)
	check(bad.is_empty(), "...from the crates and the awning, run and jump off in eight ways: still inside the map and never shut in, %.1f m up at the most %s" % [highest, bad])
