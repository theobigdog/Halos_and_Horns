# A basket (Dec 27; hoop_cheer.gd): the buzzer and three little fireworks for ANY basketball that drops through a hoop from above.
#   godot --headless --fixed-fps 60 -s res://tests/test_hoop_cheer.gd
# A real one, a practice bot, a player and a minion who look like one: the same words to everybody, at the same moment of the fall, once in EVERY.
# Nothing for another ball, one that misses, one that comes up from below, one nobody can see, or while the demons hide. A screen that is told
# waits till it sees one go in, a moment at the most. It lights up nothing, keeps under a roof, and is gone again.
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const MapData = preload("res://scripts/map_data.gd")
const Knock = preload("res://scripts/knock.gd")
const Cheer = preload("res://scripts/hoop_cheer.gd")
const Sfx = preload("res://scripts/sfx.gd")

const BALL := "sport_basketball"

# What goes out to everybody, as main.gd sends it: a stand-in for the network, the host's side of it.
class Line extends Node:
	var is_host := true
	var said := []
	var only_to := 0
	func send_fx(kind: String, args: Array, _except: int) -> void:
		if kind == "hoop":
			said.append(args)
	func kept_from(_id: int, _kind: String) -> bool:
		return false
	func shoved_there(_at: Vector3, _push: Vector3) -> void:
		pass
	func tell_shove(_thing: Node3D, _at: Vector3, _push: Vector3) -> void:
		pass

var main: Node
var player: Node
var cheer: Node
var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(20261227)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func start(pieces: Array) -> void:
	main.load_map(MapData.clean({"size": 40, "pieces": pieces}))
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main._start_hunting()
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	player.rotation = Vector3.ZERO
	await frames(3)
	cheer = main.fx_parent().get_node_or_null("HoopCheer")


func ring(h: Node3D) -> Vector3:
	return h.global_transform * (h.get_meta("hoop")["ring"] as Vector3)


func middle(n: Node3D, t: String) -> Vector3:
	return n.global_position + Vector3.UP * PropLib.height(t) * 0.5


func baskets() -> Array:
	return get_nodes_in_group("hoop_basket").filter(func(b: Node) -> bool: return not b.is_queued_for_deletion())


func put_at(n: Node3D, t: String, at: Vector3) -> void:
	n.global_position = at - Vector3.UP * PropLib.height(t) * 0.5


func real(t: String, at: Vector3, v := Vector3.ZERO) -> Node3D:
	main._spawn_prop(t, at, Vector3.ZERO)
	var p: Node3D = main.props[-1]
	put_at(p, t, at)
	Knock.on(main, p, main.props.size() - 1).vel = v
	cheer._look_again = 0.0
	return p


func gone(n: Node3D) -> void:
	n.global_position += Vector3(0, -60, 0)
	var k := n.get_node_or_null("Knock")
	if k:
		k.free()


# Nothing left of the last one, and the hoop ready for the next.
func clear() -> void:
	for b in baskets():
		b.free()
	cheer._rests.clear()
	cheer._went_in.clear()
	cheer._told.clear()
	cheer._was.clear()
	cheer._up.clear()


# Follows one for `most` steps: {"through": the step its middle went under the ring's in, "basket": the step the fireworks came in (-1: never)}
func follow(n: Node3D, t: String, h: Node3D, most := 150) -> Dictionary:
	var y := ring(h).y
	var out := {"through": -1, "basket": -1}
	var was := middle(n, t).y
	for i in most:
		await physics_frame
		var now := middle(n, t).y if is_instance_valid(n) else was
		if out["through"] < 0 and was > y and now <= y:
			out["through"] = i
		was = now
		if out["basket"] < 0 and not baskets().is_empty():
			out["basket"] = i
	return out


func _run() -> void:
	await frames(5)
	PropLib.scaled(BALL, 0.6)
	await start([{"type": "building", "kind": "hoop_pole", "pos": [-8, 0, -8], "rot": [0, 30, 0]},
			{"type": "building", "kind": "hoop_wall", "pos": [8, 0, -8], "rot": [0, -115, 0]},
			{"type": "building", "kind": "volley_net", "pos": [0, 0, 8]}])
	var hoops := get_nodes_in_group("hoop").filter(func(h: Node) -> bool: return h.get_meta("hoop").has("R"))
	check(cheer != null and hoops.size() == 2, "a map with two hoops has somebody watching them")
	if cheer == null:
		quit(1)
		return
	await _anybody(hoops[0])
	await _nothing(hoops[0])
	await _spam(hoops)
	await _looks(hoops)
	await _on_a_screen(hoops[0])
	await start([{"type": "block", "pos": [8, 2, -8], "size": [2, 2, 2]}])
	await frames(70)
	check(cheer._hoops.is_empty() and cheer._was.is_empty(), "on a map without a hoop it looks at nobody")
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


# The same drop by a real one, a bot, a player and a minion.
func _anybody(h: Node3D) -> void:
	var b := h.global_transform.basis
	var at := ring(h) + b * Vector3(0.05, 0.8, 0.03)
	var went := {}
	var words := {}
	for who: String in ["a real one", "a small real one", "a bot", "a minion", "a player", "a real one thrown"]:
		clear()
		var line := Line.new()
		main.add_child(line)
		var had = main.net
		main.net = line
		var t := BALL + "@0.6" if who == "a small real one" else BALL
		var n: Node3D
		match who:
			"a real one", "a small real one":
				n = real(t, at)
			"a real one thrown":
				var from := ring(h) + b * Vector3(0.0, -1.4, 3.4)
				var up := sqrt(2.0 * Knock.GRAVITY * 2.6)
				var secs := up / Knock.GRAVITY + sqrt(2.0 * (2.6 - 1.4) / Knock.GRAVITY)
				var to := ring(h) - from
				n = real(t, from, Vector3(to.x / secs, up, to.z / secs))
			"a bot":
				main._spawn_bot(t, at)
				n = main.demon_targets().back()
				n.quiet = true
				n._fidget_timer = 1000.0
				put_at(n, t, at)
				main.bump(n, b * Vector3(0.01, 0.0, 0.0), null)
			"a minion":
				main._spawn_my_minion(at, PropLib.type_names().find(t))
				n = player.minion
				put_at(n, t, at)
			_:
				player.global_position = Vector3(0, 0.1, 15)
				player.force_possess(t)
				await frames(2)
				put_at(player, t, at)
				player.velocity = Vector3.ZERO
				n = player
		var got := await follow(n, t, h, 110)
		main.net = had
		went[who] = got["basket"] - got["through"]
		words[who] = line.said.map(func(a: Array) -> Array: return [(a[0] as Vector3).snapped(Vector3.ONE * 0.001), a.size()])
		check(got["through"] >= 0 and got["basket"] >= got["through"] and baskets().size() == 1 and line.said.size() == 1, "%s drops through: the buzzer and the fireworks, once (%s)" % [who, got])
		line.free()
		if n == player:
			player.unpossess()
		elif who == "a minion":
			player.minion = null
			n.queue_free()
		elif n in main.props:
			gone(n)
		else:
			n.queue_free()
	check(went.values().max() - went.values().min() <= 1, "...as soon after it went through, whoever it was (steps: %s)" % [went])
	check(words.values().all(func(w: Array) -> bool: return w == words["a real one"]) and words["a real one"][0][0].distance_to(ring(h)) < 0.01, "...and everybody is told the same: which hoop, and how many so far %s" % [words["a real one"]])


func _nothing(h: Node3D) -> void:
	var b := h.global_transform.basis
	var over := ring(h) + b * Vector3(0.0, 0.8, 0.0)
	var none := func(what: String, n: Node3D, t: String, through := true) -> void:
		var got := await follow(n, t, h, 100)
		check(baskets().is_empty() and (got["through"] >= 0) == through, "%s: nothing (%s)" % [what, got])
		gone(n)
	clear()
	await none.call("a snowball through it", real("snowball_small", over), "snowball_small")
	clear()
	await none.call("one that drops past it", real(BALL, ring(h) + b * Vector3(0.0, 0.8, 0.8)), BALL)
	clear()
	var n := real(BALL, ring(h) + Vector3.DOWN * 0.3)
	n.get_node("Knock").set_physics_process(false)
	for i in 80:   # (by hand: up through the net and the ring, and straight back)
		put_at(n, BALL, ring(h) + Vector3.UP * (0.45 * sin(PI * i / 80.0) - 0.2))
		await physics_frame
	check(baskets().is_empty() and not cheer._up.is_empty(), "one that comes up through it from below, on its way back: nothing")
	gone(n)
	clear()
	main.state = main.State.HIDING
	await none.call("while the demons hide", real(BALL, over), BALL)
	main.state = main.State.HUNTING
	clear()
	player.global_position = Vector3(0, 0.1, 15)
	player.force_possess(BALL)
	await frames(2)
	player.vanish_time = 5.0
	put_at(player, BALL, over)
	player.velocity = Vector3.ZERO
	await follow(player, BALL, h, 80)
	check(player.vanish_time > 0.0 and baskets().is_empty(), "a demon nobody can see: nothing")
	player.vanish_time = 0.0
	player.unpossess()


func _spam(hoops: Array) -> void:
	clear()
	var over := func(h: Node3D) -> Vector3: return ring(h) + Vector3.UP * 0.8
	var a := real(BALL, over.call(hoops[0]))
	await follow(a, BALL, hoops[0], 80)
	var n0: int = cheer._count
	put_at(a, BALL, over.call(hoops[0]))
	Knock.on(main, a, main.props.find(a)).vel = Vector3.ZERO
	var got := await follow(a, BALL, hoops[0], 80)
	check(got["through"] >= 0 and cheer._count == n0, "straight in again: nothing more for %d s" % Cheer.EVERY)
	var c := real(BALL, over.call(hoops[1]))
	await follow(c, BALL, hoops[1], 80)
	check(cheer._count == n0 + 1, "...the other hoop has its own")
	await frames(int(Cheer.EVERY * 60.0))
	check(baskets().is_empty(), "they are over, and nothing is left of them")
	put_at(a, BALL, over.call(hoops[0]))
	Knock.on(main, a, main.props.find(a)).vel = Vector3.ZERO
	await follow(a, BALL, hoops[0], 80)
	check(cheer._count == n0 + 2, "...and then the first one again")
	gone(a)
	gone(c)


func _looks(hoops: Array) -> void:
	for h: Node3D in hoops:
		clear()
		var top := h.global_transform * (h.get_meta("hoop")["top"] as Vector3)
		var show := Cheer.go(h, 3, main.fx_parent())
		var bursts := 0
		var lit := 0
		var heard := {}
		var off := 0.0
		for i in 150:
			await physics_frame
			for x in show.find_children("*", "Node3D", true, false):
				if x is Light3D:
					lit += 1
				elif x is AudioStreamPlayer3D:
					heard[(x as AudioStreamPlayer3D).stream] = (x as AudioStreamPlayer3D).bus
				elif x is MultiMeshInstance3D:
					off = maxf(off, (x as Node3D).global_position.distance_to(top))
			bursts = maxi(bursts, show.find_children("*", "MultiMeshInstance3D", true, false).size())
		check(bursts == 3 and off < 0.01 and lit == 0, "%s: three go up from its top, %.2f m high, and light up nothing" % [h.name, top.y])
		check(heard.keys().size() == 3 and [Sfx.file("hoop_buzzer"), Sfx.file("hoop_rocket"), Sfx.file("hoop_pop")].all(func(s: AudioStream) -> bool: return heard.get(s) == Sfx.BRIGHT_BUS), "...with the buzzer, the whistle and the bang")
	var own := Cheer._room_over(hoops[0], hoops[0].global_transform * (hoops[0].get_meta("hoop")["top"] as Vector3))
	check(own > Cheer.RISE, "under the open sky they have all the room they need (%.1f m)" % own)
	var roof := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(10, 0.2, 10)
	roof.add_child(cs)
	main.fx_parent().add_child(roof)
	roof.global_position = hoops[0].global_position + Vector3.UP * 7.0
	await frames(2)
	clear()
	Cheer.go(hoops[0], 1, main.fx_parent())
	await frames(70)
	var high := 0.0
	for x in baskets()[0].find_children("*", "MultiMeshInstance3D", true, false):
		var m: ShaderMaterial = x.material_override
		high = maxf(high, float(m.get_shader_parameter("height")) * x.scale.x)
	check(high > 0.4 and high < 2.0, "under a roof 7 m up they burst %.1f m over the pole, below it" % high)
	roof.free()


# A screen that isn't the host's: told by the host, it waits till it sees one go in.
func _on_a_screen(h: Node3D) -> void:
	for early in [true, false]:
		clear()
		var n := real(BALL, ring(h) + Vector3.UP * 0.8)
		var y := ring(h).y
		cheer._rests[h] = INF   # (it says nothing itself)
		var through := -1
		var came := -1
		var was := middle(n, BALL).y
		for i in 90:
			await physics_frame
			var now := middle(n, BALL).y
			if through < 0 and was > y and now <= y:
				through = i
				if not early:
					main.fx("hoop", [ring(h), 5])
			was = now
			if early and i == 6:   # (about 0.15 s before it is seen there)
				main.fx("hoop", [ring(h), 5])
			if came < 0 and not baskets().is_empty():
				came = i
		check(through > 6 and came >= through and came - through <= 2, "told %s it is seen: it goes off as it is seen (%d steps after)" % ["before" if early else "as", came - through])
		gone(n)
	clear()
	main.fx("hoop", [ring(h), 6])
	await frames(5)
	var soon := baskets().size()
	await frames(int(Cheer.LATE * 60.0) + 2)
	check(soon == 0 and baskets().size() == 1, "...and if it is never seen, after %.2f s" % Cheer.LATE)
	clear()
	main.fx("hoop", [ring(h) + Vector3(20, 0, 0), 6])
	main.fx("hoop", ["x", 1])
	main.fx("hoop", [])
	main.fx("hoop", [Vector3(NAN, 0, 0), 1])
	await frames(30)
	check(baskets().is_empty(), "words that make no sense are nobody's hoop")
