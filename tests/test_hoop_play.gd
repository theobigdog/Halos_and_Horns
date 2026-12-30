# Balls at a basketball hoop (Dec 22; hoop_play.gd): let go over the ring they drop through it and the net, thrown they go in
# or bounce off the board and the ring, and none ever stays up there: a loose ball (knock.gd), a practice bot and a player
# disguised as one, and one the map placed in the ring (prop_settle.gd). Each kind of hoop, turned; balls too big for the
# ring; a hoop scaled up. And people and other disguises dropped on the ring can always get off it.
#   godot --headless --fixed-fps 60 -s res://tests/test_hoop_play.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const MapData = preload("res://scripts/map_data.gd")
const Knock = preload("res://scripts/knock.gd")
const Play = preload("res://scripts/hoop_play.gd")
const Hoops = preload("res://scripts/hoops.gd")
const Settle = preload("res://scripts/prop_settle.gd")

const FITS := ["sport_basketball", "snowball_small", "sport_basketball@0.6"]
const TOO_BIG := ["sport_beachball", "pumpkin", "sport_basketball@1.5"]

var main: Node
var player: Node
var failures := 0
var hoops := []


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(20261223)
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
	hoops = get_nodes_in_group("hoop")


func ring(h: Node3D) -> Vector3:
	return h.global_transform * (h.get_meta("hoop")["ring"] as Vector3)


func middle(n: Node3D, t: String) -> Vector3:
	return n.global_position + Vector3.UP * PropLib.height(t) * 0.5


# A loose ball in the air with its middle at `at`, going at v.
func loose(t: String, at: Vector3, v := Vector3.ZERO) -> Node3D:
	main._spawn_prop(t, at - Vector3.UP * PropLib.height(t) * 0.5, Vector3.ZERO)
	var p: Node3D = main.props[-1]
	p.global_position = at - Vector3.UP * PropLib.height(t) * 0.5
	var k := Knock.on(main, p, main.props.size() - 1)
	k.vel = v
	return p


# Follows it till it lies on the floor (or for `most` s): {"in": it went down through the ring, "in_net": s it took from the
# ring to the net's foot, "down": s till its foot was under 0.6 m (-1: never), "kept": the most it came back up at the end}
func follow(n: Node3D, t: String, h: Node3D, most := 6.0) -> Dictionary:
	var spec: Dictionary = h.get_meta("hoop")
	var inv := h.global_transform.affine_inverse()
	var c: Vector3 = spec["ring"]
	var was: Vector3 = inv * middle(n, t)
	var out := {"in": false, "in_net": -1.0, "down": -1.0, "wide": 0.0}
	var at_ring := -1.0
	for i in int(most * 60.0):
		await physics_frame
		var p: Vector3 = inv * middle(n, t)
		var flat := Vector2(p.x - c.x, p.z - c.z).length()
		if was.y >= c.y and p.y < c.y and flat < spec["R"]:
			out["in"] = true
			at_ring = i / 60.0
		if at_ring >= 0.0 and p.y > c.y - spec["net"]:
			out["wide"] = maxf(out["wide"], flat)
		if at_ring >= 0.0 and out["in_net"] < 0.0 and p.y < c.y - spec["net"]:
			out["in_net"] = i / 60.0 - at_ring
		was = p
		if n.global_position.y < 0.6:
			out["down"] = i / 60.0
			break
	return out


func spots(r: float) -> Array:
	var out := [Vector2.ZERO]
	for d: float in [r * 0.5, r, r * 1.6]:
		for i in 6:
			out.append(Vector2.from_angle(TAU * i / 6.0 + 0.2) * d)
	return out


func hide_as(t: String, at: Vector3) -> void:   # (its middle at `at`, at rest)
	player.unpossess()
	player.test_input = {}
	player.global_position = Vector3(0, 0.1, 15)
	player.force_possess(t)
	await frames(2)
	player.global_position = at - Vector3.UP * PropLib.height(t) * 0.5
	player.velocity = Vector3.ZERO


func gone(n: Node3D) -> void:
	n.global_position += Vector3(0, -60, 0)
	var k := n.get_node_or_null("Knock")
	if k:
		k.free()


func _run() -> void:
	await frames(5)
	PropLib.scaled("sport_basketball", 0.6)   # (a map with one in it would do this)
	PropLib.scaled("sport_basketball", 1.5)
	await start([{"type": "building", "kind": "hoop_pole", "pos": [-8, 0, -8], "rot": [0, 30, 0]},
			{"type": "building", "kind": "hoop_wall", "pos": [8, 0, -8], "rot": [0, -115, 0]},
			{"type": "block", "pos": [8, 2, -8], "size": [0.02, 0.02, 0.02]}])
	check(hoops.size() == 2, "two hoops on the map")
	await _dropped()
	await _thrown()
	await _shoved()
	await _placed()
	await _others()
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


func _dropped() -> void:
	for h: Node3D in hoops:
		var name := "wall" if h.get_meta("hoop")["gap"] > 0.3 else "pole"
		for who: String in ["loose", "player"]:
			for t: String in FITS + TOO_BIG:
				var r := PropLib.half_width(t)
				var fits: bool = t in FITS
				var stuck := []
				var missed := []
				var slow := []
				var went := 0
				var took := []
				for s: Vector2 in (spots(0.16) if who == "loose" else spots(0.16).slice(0, 13)):
					var at := ring(h) + h.global_transform.basis * Vector3(s.x, 0.75, s.y)
					var n: Node3D = player
					if who == "loose":
						n = loose(t, at)
					else:
						await hide_as(t, at)
					var got := await follow(n, t, h)
					if got["down"] < 0.0:
						stuck.append("%s at %s" % [s, n.global_position])
					elif got["down"] > 3.0:
						slow.append("%s %.1f s" % [s, got["down"]])
					if got["in"]:
						went += 1
						took.append(got["in_net"])
						if got["wide"] > Hoops.RIM_R:
							stuck.append("%s left the net sideways" % s)
					elif fits and s.length() < Hoops.RIM_R - r * 0.4:
						missed.append(s)
					if who == "loose":
						gone(n)
				took.sort()
				check(stuck.is_empty() and slow.is_empty(), "%s hoop, %s %s: let go over it, it never stays up there %s %s" % [name, who, t, stuck, slow])
				if fits:
					check(missed.is_empty() and went > 6, "...%d drop through the ring, the net holds each %.2f s %s" % [went, took[took.size() / 2] if took else -1.0, missed])
				else:
					check(went == 0, "...too wide for the ring: none goes in")
	player.unpossess()


# From the free-throw line, high enough to come down on the ring; and off the board.
func _thrown() -> void:
	for h: Node3D in hoops:
		var b := h.global_transform.basis
		var t := "sport_basketball"
		var from: Vector3 = ring(h) + b * Vector3(0.0, -1.4, 3.4)
		var way := func(to: Vector3, high: float) -> Vector3:   # (the speed that takes it over `high` m above its start and down at `to`)
			var up := sqrt(2.0 * Knock.GRAVITY * high)
			var secs := up / Knock.GRAVITY + sqrt(2.0 * (high - (to.y - from.y)) / Knock.GRAVITY)
			return Vector3((to.x - from.x) / secs, up, (to.z - from.z) / secs)
		var n := loose(t, from, way.call(ring(h), 2.6))
		var got := await follow(n, t, h)
		check(got["in"] and got["down"] > 0.0, "a basketball thrown at the ring goes in, and out at the foot of the net (%s)" % [got])
		gone(n)
		n = loose(t, from, way.call(ring(h) + b * Vector3(0.0, 0.42, -0.21), 2.4))
		got = await follow(n, t, h)
		check(got["in"], "...and one banked off the board (%s)" % [got])
		gone(n)
		n = loose(t, from, way.call(ring(h) + b * Vector3(0.6, 0.45, -0.2), 2.2))
		var most := -INF
		var inv := h.global_transform.affine_inverse()
		var face: float = (h.get_meta("hoop")["board"][0] as Vector3).z
		for i in 150:
			await physics_frame
			var p := inv * middle(n, t)
			if p.y > 2.9:
				most = maxf(most, -(p.z - face))
		check(most < -0.1, "...one at the board's edge bounces off it, never through it (%.2f m in front at the nearest)" % -most)
		gone(n)
		# a small one, as fast as anything ever goes
		n = loose("sport_basketball@0.6", from, (ring(h) + b * Vector3(0.0, 0.5, -0.4) - from).normalized() * 28.0)
		var back := false
		for i in 60:
			await physics_frame
			back = back or _behind(inv * middle(n, "sport_basketball@0.6"), face)
		check(not back, "...nor a small one at 28 m/s")
		gone(n)


func _behind(p: Vector3, face: float) -> bool:
	return p.z < face - 0.05 and p.y > 2.95 and p.y < 3.9 and absf(p.x) < 0.8


# The same push on a real one, a bot and a player, off a ledge at the ring.
func _shoved() -> void:
	var h: Node3D = hoops[0]
	var t := "sport_basketball"
	var b := h.global_transform.basis
	var ways := []
	for who in 3:
		var at := ring(h) + b * Vector3(0.03, 0.4, 0.05)
		var n: Node3D = player
		if who == 0:
			n = loose(t, at)
		elif who == 1:
			main._spawn_bot(t, at)
			n = main.demon_targets().back()
			n.quiet = true
			n.global_position = at - Vector3.UP * PropLib.height(t) * 0.5
			n._fidget_timer = 1000.0
		else:
			await hide_as(t, at)
		main.bump(n, b * Vector3(0.12, 0.0, -0.2), null)
		var way := []
		for i in 240:
			await physics_frame
			way.append(middle(n, t))
		ways.append(way)
		if who == 0:
			gone(n)
		elif who == 1:
			n.queue_free()
	var off := [0.0, 0.0]
	for i in ways[0].size():
		for w in 2:
			off[w] = maxf(off[w], (ways[0][i] as Vector3).distance_to(ways[w + 1][i]))
	var low := ways.map(func(way: Array) -> float: return way.map(func(p: Vector3) -> float: return p.y).min())   # (down on the floor, from where it bounces: bounce.gd)
	check(low[0] < 0.3 and off[0] < 0.02, "shoved over the ring, a practice bot falls as the real ball does (%.3f m apart at most)" % off[0])
	check(low[2] < 0.3 and off[1] < 0.25, "...and so does a player (%.3f m)" % off[1])
	player.unpossess()


# Placed in the ring, on it, on the board's top: down it comes as the round starts, and with Creative's Drop.
func _placed() -> void:
	var at := []
	var pieces := []
	var fresh := Hoops.make("hoop_pole")
	var c: Vector3 = fresh.get_meta("hoop")["ring"]
	fresh.free()
	for i in 5:
		var x := -12.0 + i * 5.0
		pieces.append({"type": "building", "kind": "hoop_pole", "pos": [x, 0, 0]})
		var t: String = ["sport_basketball", "sport_basketball", "sport_basketball", "sport_beachball", "sport_basketball@0.6"][i]
		var off: Vector3 = [Vector3.ZERO, Vector3(0.12, 0.19, 0.1), Vector3(0.3, 1.13, -0.4), Vector3(0, 0.19, 0), Vector3(0.0, 0.12, -0.29)][i]
		var p := c + off + Vector3(x, 0, 0) - Vector3.UP * PropLib.height(t) * 0.5
		pieces.append({"type": "prop", "prop": t.get_slice("@", 0), "pos": [p.x, p.y, p.z]})
		if "@" in t:
			pieces[-1]["scale"] = 0.6
		at.append(p)
	await start(pieces)
	await frames(420)
	var up := []
	var deep := []
	for i in 5:
		var p: Node3D = main.props[i]
		if p.global_position.y > 0.3:
			up.append("%d %s" % [i, p.global_position])
		if i < 1 and Vector2(p.global_position.x - at[i].x, p.global_position.z - at[i].z).length() > 0.6:
			deep.append("%d %s" % [i, p.global_position - at[i]])
	check(up.is_empty() and deep.is_empty(), "balls the map left in the ring, on it, on the board and behind the ring come down as the round starts %s %s" % [up, deep])
	var s := Settle.new(root.get_world_3d(), self)
	for i in 5:
		s.add(i, main.props[i].get_meta("prop_type"), Transform3D(Basis(), at[i]), main.props[i].get_rid(), true)
	await s.run(true)
	var bad := []
	for i in 5:
		if not s.moved.has(i) or (s.moved[i]["to"] as Transform3D).origin.y > 0.05:
			bad.append("%d %s" % [i, s.moved.get(i, {}).get("to")])
			continue
		var was := 0.0
		for k: Array in s.moved[i]["keys"]:
			if k[0] < was:
				bad.append("%d runs backwards" % i)
			was = k[0]
	check(bad.is_empty(), "...and with Creative's Drop %s" % [bad])
	# a hoop half as big again: a beach ball goes in
	var big := Hoops.make("hoop_pole")
	main.world_root.add_child(big)
	big.global_position = Vector3(0, 0, 12)
	big.scale = Vector3.ONE * 1.5
	await frames(2)
	var n := loose("sport_beachball", ring(big) + Vector3(0.05, 0.9, 0.0))
	var got := await follow(n, "sport_beachball", big)
	check(got["in"] and got["down"] > 0.0, "a hoop 1.5 times as big takes a beach ball (%s)" % [got])
	gone(n)
	big.queue_free()
	await frames(2)


# Anybody else on the ring: they stand on it or fall through it, and can walk off.
func _others() -> void:
	await start([{"type": "building", "kind": "hoop_pole", "pos": [0, 0, -4]}, {"type": "building", "kind": "hoop_wall", "pos": [6, 0, -4]}])
	var bad := []
	var tries := 0
	for h: Node3D in hoops:
		for form: String in ["angel", "demon", "crate", "books", "barrel", "restaurant/mug_full", "tool_hammer_claw", "candle", "lamp", "sport_basketball"]:
			if not form in ["angel", "demon"] and not PropLib.TYPES.has(form):
				continue
			for s: Vector2 in [Vector2.ZERO, Vector2(0.05, 0.02), Vector2(0.12, 0.0), Vector2(0, -0.12), Vector2(-0.1, 0.1), Vector2(0.22, 0.05), Vector2(0.0, 0.25), Vector2(0.05, -0.3)]:
				tries += 1
				player.unpossess()
				player.test_input = {}
				if player.role != ("angel" if form == "angel" else "demon"):
					player.set_role("angel" if form == "angel" else "demon")
				if not form in ["angel", "demon"]:
					player.global_position = Vector3(0, 0.1, 10)
					player.force_possess(form)
				await frames(1)
				player.global_position = ring(h) + Vector3(s.x, 0.4, s.y)
				player.velocity = Vector3.ZERO
				await frames(70)
				if player.global_position.y < 1.0:
					continue
				var from: Vector3 = player.global_position
				player.rotation.y = 0.0
				player.test_input = {"dir": Vector2(0, 1)}   # (back: +z, off the front)
				await frames(20)
				player.test_input = {"dir": Vector2(0, 1), "jump": true}
				await frames(4)
				player.test_input = {"dir": Vector2(0, 1)}
				await frames(60)
				if player.global_position.y > 1.0 and player.global_position.distance_to(from) < 0.4:
					bad.append("%s %s at %s" % [form, s, player.global_position - ring(h)])
	player.test_input = {}
	check(bad.is_empty(), "nobody is wedged in a ring (%d tries: both teams, crates, books, mugs...) %s" % [tries, bad])
