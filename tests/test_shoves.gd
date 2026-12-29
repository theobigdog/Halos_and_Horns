# Shoved, a disguised demon goes just as the real prop does (Dec 22: a crate hopped where a real one slides, an oven hid
# somebody because it didn't move; running into things found the demons). The same push on three things side by side: a
# real prop, a practice bot disguised as one, and a player disguised as one (main.bump, as in the game). Compared at every
# physics step: where their middles are, how high, and how they lie. Then what a shove does at walls, curbs and edges, to
# other props, and to a player who moves off by himself; and that a practice demon kicked at the map's wall stays inside.
#   godot --headless --fixed-fps 60 -s res://tests/test_shoves.gd        (-- --table: only the numbers, no checks)
# On somebody else's screen: tests/test_shove_net.sh.
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const MapData = preload("res://scripts/map_data.gd")
const Skills = preload("res://scripts/skills.gd")

const TYPES := ["crate", "restaurant/oven", "restaurant/fridge_A", "furniture/bed_double_A", "furniture/couch", "books", "barrel", "lamp", "pumpkin", "rowboat_red"]
const PUSHES := [5.2, 8.3]      # (a jog and a sprint into it: 0.8 of the speed)

var main: Node
var player: Node
var failures := 0
var passes := 0


class Angel extends Node3D:     # (someone who shoves like an angel)
	var role := "angel"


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
	seed(20261222)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func start(map: Dictionary) -> void:
	main.load_map(MapData.clean(map))
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main._start_hunting()
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	player.rotation = Vector3.ZERO
	await frames(3)


func block(at: Vector3, size: Vector3) -> Dictionary:
	return {"type": "block", "pos": [at.x, at.y, at.z], "size": [size.x, size.y, size.z]}


func real(type_name: String, at: Vector3, turn := 0.0) -> Node3D:
	main._spawn_prop(type_name, at, Vector3(0.0, turn, 0.0))
	return main.props[-1]


func bot(type_name: String, at: Vector3, turn := 0.0) -> Node3D:
	main._spawn_bot(type_name, at)
	var b: Node3D = main.demon_targets().back()
	b.quiet = true
	b.rotation.y = turn
	b._fidget_timer = 1000.0
	return b


func hide_as(type_name: String, at: Vector3, turn := 0.0) -> void:
	player.unpossess()
	player.test_input = {}
	player.velocity = Vector3.ZERO
	player.global_position = at + Vector3.UP * 0.02
	player.rotation.y = 0.0
	player.force_possess(type_name)
	player.visual_root.rotation.y = turn
	player.global_position = at + Vector3.UP * 0.02
	await frames(12)


# How it is drawn: which way it is turned, and where its middle is.
func drawn(n: Node3D) -> Transform3D:
	var look: Node3D = player._prop_visual() if n == player else n.get_child(0)
	var t: String = player.possessed_type if n == player else (str(n.get("prop_type")) if n.has_method("take_hit") else str(n.get_meta("prop_type")))
	var xf := look.global_transform
	if n == player:   # (our own screen draws us gliding between two steps: not that)
		xf.origin -= player.global_transform.basis * player._smooth.position
	var b := xf.basis.orthonormalized()
	return Transform3D(b, xf.origin + b * Vector3(0.0, PropLib.height(t) * 0.5, 0.0))


# How everybody else is shown them, against how they look to themselves: the furthest apart so far (m, and radians).
# (remote_player.gd keeps a disguise's look on the ground: an honest one is never moved by it.)
var others_off := 0.0
var _other: Node3D

func as_others_see() -> void:
	if player.possessed_type == "":
		return
	if _other == null:
		_other = load("res://scripts/remote_player.gd").new()
		main.add_child(_other)
		_other.collision_layer = 0
		_other.collision_mask = 0
	var t: String = player.possessed_type
	if _other.form != t:
		_other.apply_state(Vector3(0, 60, 0), 0.0, t, "demon")
	var mine: Transform3D = player.prop_pose()
	_other.set_pose(load("res://scripts/net_game.gd")._clean_pose(mine, t))
	var theirs: Transform3D = _other._pose_to
	others_off = maxf(others_off, maxf(mine.origin.distance_to(theirs.origin), mine.basis.get_rotation_quaternion().angle_to(theirs.basis.get_rotation_quaternion())))


# Every step's look of each, for `steps`: [[Transform3D, ...] for each].
func watch(them: Array, steps: int) -> Array:
	var out := them.map(func(n): return [drawn(n)])
	for i in steps:
		await physics_frame
		if player in them:
			as_others_see()
		for j in them.size():
			out[j].append(drawn(them[j]))
	return out


# [how far along the floor, how far up at most, seconds until it last moved]
func sum_up(way: Array) -> Array:
	var from: Vector3 = way[0].origin
	var up := 0.0
	var still := 0
	for i in range(1, way.size()):
		up = maxf(up, way[i].origin.y - from.y)
		if way[i].origin.distance_to(way[i - 1].origin) > 0.001:
			still = i
	var to: Vector3 = way[-1].origin - from
	return [Vector2(to.x, to.z).length(), up, still / 60.0]


# How far apart two of them ever are: [along the floor, in height, in how they lie (radians)], each from where it started.
func apart(a: Array, b: Array) -> Array:
	var flat := 0.0
	var high := 0.0
	var turn := 0.0
	for i in a.size():
		var d: Vector3 = (a[i].origin - a[0].origin) - (b[i].origin - b[0].origin)
		flat = maxf(flat, Vector2(d.x, d.z).length())
		high = maxf(high, absf(d.y))
		turn = maxf(turn, (a[i].basis.get_rotation_quaternion() as Quaternion).angle_to(b[i].basis.get_rotation_quaternion()))
	return [flat, high, turn]


func clear(them: Array) -> void:
	for n in them:
		if n == player:
			player.unpossess()
		elif n.is_in_group("prop"):
			n.global_position += Vector3(0, -60, 0)
		else:
			n.queue_free()
	await frames(2)


func _run() -> void:
	await frames(5)
	await start({"size": 40, "pieces": []})
	await _side_by_side()
	if not "--table" in OS.get_cmdline_user_args():
		await _who_shoves()
		await _by_himself()
		await _in_the_way()
		await _kicked()
		await _blown()
	check(others_off < 0.002, "everybody else is shown each of these just as he sees himself (at most %.4f off)" % others_off)
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


func _side_by_side() -> void:
	print("%-24s %4s | %-26s | %-26s | %-26s" % ["", "push", "real prop", "practice bot", "disguised player"])
	for t: String in TYPES:
		for v: float in PUSHES:
			var r := real(t, Vector3(-14, 0, -8))
			var b := bot(t, Vector3(-14, 0, 0))
			await hide_as(t, Vector3(-14, 0, 8))
			var them := [r, b, player]
			var watching := watch.bind(them, 480 if t in ["pumpkin", "barrel", "lamp"] else 180)
			for n in them:
				main.bump(n, Vector3(v, 0.0, 0.0), null)
			var ways: Array = await watching.call()
			var sums := ways.map(sum_up)
			print("%-24s %4.1f | %s" % [t, v, " | ".join(sums.map(func(s): return "%5.2f m, up %.2f, %4.2f s" % s))])
			if not "--table" in OS.get_cmdline_user_args():
				for j in [1, 2]:
					var off := apart(ways[0], ways[j])
					check(off[0] < 0.05 and off[1] < 0.03 and off[2] < 0.1, "%s shoved at %.1f: %s goes as the real one does (at most %.0f mm off along the floor, %.0f mm in height, %.0f degrees in how it lies)"
							% [t, v, ["", "a practice bot", "a player"][j], off[0] * 1000.0, off[1] * 1000.0, rad_to_deg(off[2])])
			await clear(them)
	if "--table" in OS.get_cmdline_user_args():
		return
	# a prop made smaller in Creative keeps its size as it rolls
	var small := PropLib.scaled("pumpkin", 0.5)
	var them := [real(small, Vector3(-14, 0, -8)), bot(small, Vector3(-14, 0, 0))]
	await hide_as(small, Vector3(-14, 0, 8))
	them.append(player)
	var size: Vector3 = PropLib.make_visual(small).scale
	for n in them:
		main.bump(n, Vector3(1.0, 0.0, 0.0), null)
	await frames(60)
	var sizes := them.map(func(n): return (player._prop_visual() if n == player else n.get_child(0)).global_transform.basis.get_scale())
	check(sizes.all(func(s): return s.distance_to(size) < 0.01), "a pumpkin at half its size is still that size after a shove, real or not (%s)" % [sizes.map(func(s): return "%.2f" % s.x)])
	await clear(them)


# An angel moves heavy things further than a demon does: the same for a real one and a disguised one.
func _who_shoves() -> void:
	var angel := Angel.new()
	root.add_child(angel)
	for t: String in ["restaurant/oven", "books"]:
		var got := []
		for by in [null, angel]:
			var r := real(t, Vector3(-14, 0, -8))
			await hide_as(t, Vector3(-14, 0, 8))
			var watching := watch.bind([r, player], 180)
			main.bump(r, Vector3(8.3, 0.0, 0.0), by)
			main.bump(player, Vector3(8.3, 0.0, 0.0), by)
			var ways: Array = await watching.call()
			got.append([sum_up(ways[0])[0], sum_up(ways[1])[0]])
			await clear([r, player])
		check(absf(got[1][0] - got[1][1]) < 0.05 and (t == "books" or got[1][1] > got[0][1] * 1.5),
				"an angel's shove on %s: %.2f m, a real one %.2f m (anybody else's: %.2f and %.2f)" % [t, got[1][1], got[1][0], got[0][1], got[0][0]])
	angel.queue_free()


# A shove never holds a player: moving, jumping or flying he's off, with the speed it had; and it doesn't throw him about.
func _by_himself() -> void:
	await hide_as("books", Vector3(-14, 0, 0))
	main.bump(player, Vector3(5.2, 0.0, 0.0), null)
	await frames(8)
	var fast: float = player.velocity.x
	player.test_input = {"dir": Vector2(0, -1)}   # (off to one side)
	var last: Vector3 = player.global_position
	var most := 0.0
	for i in 60:
		await physics_frame
		most = maxf(most, player.global_position.distance_to(last))
		last = player.global_position
	check(fast > 4.0 and player.global_position.z < -3.0 and most < 0.3, "moving off in the middle of a shove works at once (%.1f m/s, then %.1f m to the side in a second, never more than %.2f m a step)" % [fast, -player.global_position.z, most])
	main.bump(player, Vector3(5.2, 0.0, 0.0), null)   # (while he runs)
	var x0: float = player.global_position.x
	var z0: float = player.global_position.z
	await frames(60)
	check(player.global_position.x > x0 + 0.1 and player.global_position.z < z0 - 3.0, "shoved while running he's pushed off course and runs on (%.2f m aside, %.1f m on)" % [player.global_position.x - x0, z0 - player.global_position.z])
	player.test_input = {}
	await frames(30)
	await hide_as("crate", Vector3(-14, 0, 0))
	main.bump(player, Vector3(8.3, 0.0, 0.0), null)
	await frames(5)
	player.queue_jump()
	await frames(12)
	check(player.global_position.y > 0.3, "...and he can jump out of one (%.2f m up)" % player.global_position.y)
	await frames(60)
	main.bump(player, Vector3(8.3, 0.0, 0.0), null)
	await frames(5)
	player.global_position = Vector3(10, 0.02, 10)   # (a portal, or the host)
	await frames(60)
	check(player.global_position.distance_to(Vector3(10, 0, 10)) < 0.1, "...and put somewhere else he stays there (%s)" % player.global_position)
	await clear([player])


# Walls, curbs, edges, other props and other people.
func _in_the_way() -> void:
	await start({"size": 40, "pieces": [
		block(Vector3(0, 0, 0), Vector3(1, 3, 30)),            # a wall at x -0.5
		block(Vector3(14, 0, -10), Vector3(6, 1.2, 6)),        # a platform: x 11 to 17
		block(Vector3(14, 0, 10), Vector3(6, 0.2, 6)),         # a curb: x 11 on
	]})
	for t: String in ["crate", "books", "lamp"]:
		# at a wall 0.4 m off its side
		var x: float = -0.9 - PropLib.dims(t).x * 0.5
		var r := real(t, Vector3(x, 0, -6))
		await hide_as(t, Vector3(x, 0, 6))
		var ways: Array = await _both(r, Vector3(8.3, 0, 0))
		var ends := [ways[0][-1].origin, ways[1][-1].origin]
		var near := ways.map(func(w): return w.map(func(xf): return xf.origin.x).max())   # (each's nearest to the wall)
		check(absf(ends[0].x - ends[1].x) < 0.3 and near[1] < -0.5 and ends[1].x < near[1] - 0.03, "a %s shoved at a wall: a player bounces off it as the real one does (to x %.2f and back to %.2f; real %.2f and %.2f)" % [t, near[1], ends[1].x, near[0], ends[0].x])
		await clear([r, player])
		# off an edge
		x = 17.0 - PropLib.dims(t).x * 0.5 - 0.1
		r = real(t, Vector3(x, 1.2, -11.5))
		await hide_as(t, Vector3(x, 1.2, -8.5))
		ways = await _both(r, Vector3(8.3, 0, 0))
		ends = [ways[0][-1].origin, ways[1][-1].origin]
		check(absf(ends[0].y - ends[1].y) < 0.06, "...over an edge, he comes down as it does (to %.2f, real %.2f)" % [ends[1].y, ends[0].y])
		await clear([r, player])
		# up a curb as high as a stair
		x = 10.7 - PropLib.dims(t).x * 0.5
		r = real(t, Vector3(x, 0, 8.5))
		await hide_as(t, Vector3(x, 0, 11.5))
		ways = await _both(r, Vector3(8.3, 0, 0))
		ends = [ways[0][-1].origin, ways[1][-1].origin]
		check(absf(ends[0].y - ends[1].y) < 0.06, "...over a curb, he's up on it if it is (at %.2f, real %.2f)" % [ends[1].y, ends[0].y])
		await clear([r, player])
	# into another prop, which goes on in turn
	var gone := []
	for who in 2:
		var next := real("pumpkin", Vector3(-17.5, 0, -4 + who * 8.0))   # (books would hop up on the real ones: they're flat)
		var first: Node3D = player
		if who == 0:
			first = real("books", Vector3(-19.5, 0, -4))
		else:
			await hide_as("books", Vector3(-19.5, 0, 4))
		var n0 := drawn(next).origin
		var f0 := drawn(first).origin
		main.bump(first, Vector3(5.2, 0, 0), null)
		await frames(150)
		gone.append([drawn(first).origin.x - f0.x, drawn(next).origin.x - n0.x])
		await clear([next, first])
	check(gone[0][1] > 0.1 and absf(gone[0][1] - gone[1][1]) < 0.15 * gone[0][1] + 0.05 and absf(gone[0][0] - gone[1][0]) < 0.1, "slid into another prop, a player shoves it on as a real one does (%.2f m, real %.2f; himself %.2f, %.2f)" % [gone[1][1], gone[0][1], gone[1][0], gone[0][0]])
	# past somebody: a real one slides through people, so nobody stops him either, nor pushes him off where he lies
	await hide_as("books", Vector3(-20, 0, 0))
	var other: Node3D = load("res://scripts/remote_player.gd").new()   # (somebody in a body of their own)
	main.add_child(other)
	other.apply_state(Vector3(-17.9, 0, 0.3), 0.0, "", "angel")
	await frames(3)
	var p0: Vector3 = player.global_position
	main.bump(player, Vector3(5.2, 0, 0), null)
	await frames(180)
	var went: float = player.global_position.x - p0.x
	var lay: Vector3 = player.global_position
	await frames(60)
	check(went > 2.5 and player.global_position.distance_to(lay) < 0.01, "somebody in the way doesn't stop him, as it wouldn't the real one (%.2f m), and he lies still in there" % went)
	player.test_input = {"dir": Vector2(0, -1)}
	await frames(40)
	player.test_input = {}
	await frames(20)
	check(player.global_position.z < -1.0 and not other in player.get_collision_exceptions(), "...he walks out as ever, and they are solid to him again")
	await clear([other, player])
	# ...but somebody disguised as a crate stops him where a real crate stops the real one (Dec 26: he used to slide through them)
	var stopped := []
	for who in 2:
		var there: Node3D = real("crate", Vector3(-17.9, 0, -4)) if who == 0 else bot("crate", Vector3(-17.9, 0, 4))
		var first: Node3D = player
		if who == 0:
			first = real("lamp", Vector3(-20, 0, -4))
		else:
			await hide_as("lamp", Vector3(-20, 0, 4))
		await frames(2)
		var f0 := drawn(first).origin
		var t0 := drawn(there).origin
		main.bump(first, Vector3(8.3, 0, 0), null)
		await frames(300)
		stopped.append([drawn(first).origin.x - f0.x, drawn(there).origin.x - t0.x])
		await clear([there, first])
	check(stopped[0][1] > 0.02 and absf(stopped[0][0] - stopped[1][0]) < 0.1 and absf(stopped[0][1] - stopped[1][1]) < 0.1,
			"somebody disguised as a crate stops him as a crate stops the real one (%.2f m, real %.2f; the crate goes on %.2f, %.2f)" % [stopped[1][0], stopped[0][0], stopped[1][1], stopped[0][1]])
	# a slope: he slides over it, and lies on it no further off it than he stood
	await start({"size": 40, "pieces": [{"type": "block", "pos": [0, -1.2, 0], "size": [20, 2, 20], "rot": [0, 0, 12]}]})
	var top: Vector3 = main.ground_below(Vector3(-2, 8, 0))
	await hide_as("crate", top)
	var gap0: float = player.global_position.y - main.ground_below(player.global_position + Vector3.UP * 2.0, [player]).y
	main.bump(player, Vector3(8.3, 0, 0), null)
	var worst := 0.0
	for i in 90:
		await physics_frame
		worst = maxf(worst, absf(player.global_position.y - main.ground_below(player.global_position + Vector3.UP * 2.0, [player]).y - gap0))
	check(player.global_position.x > top.x + 0.6 and worst < 0.06, "on a slope he slides along it and stays on it (%.2f m, %.0f mm off at the most)" % [player.global_position.x - top.x, worst * 1000.0])
	await clear([player])


func _both(r: Node3D, push: Vector3) -> Array:
	var watching := watch.bind([r, player], 200)
	main.bump(r, push, null)
	main.bump(player, push, null)
	return await watching.call()


# Blasts (a kaboom, a caught demon going up, a smite, a stomp, a fire burst) and the vortex: a disguise goes as the real one
# does (Dec 22: the real ones flew, and the demon was what was left standing).
func _blown() -> void:
	await start({"size": 40, "pieces": []})
	const Vortex := preload("res://scripts/vortex.gd")
	for t: String in ["crate", "restaurant/oven", "books", "lamp", "pumpkin"]:
		for power: float in [main.BLAST_SHOVE, main.BLAST_SHOVE * 1.6]:
			var r := real(t, Vector3(-14, 0, -12))
			var b := bot(t, Vector3(-14, 0, 0))
			await hide_as(t, Vector3(-14, 0, 12))
			var them := [r, b, player]
			var watching := watch.bind(them, 480 if t in ["pumpkin", "lamp"] else 240)
			for z: float in [-12.0, 0.0, 12.0]:
				main._blast_props(Vector3(-15.5, 0, z), 4.5, power)
			var ways: Array = await watching.call()
			var sums := ways.map(sum_up)
			for j in [1, 2]:
				var off := apart(ways[0], ways[j])
				check(sums[0][0] > 0.1 and off[0] < 0.08 and off[1] < 0.05 and off[2] < 0.15, "%s in a blast of %.1f: %s goes as the real one does (%.2f m, up %.2f; real %.2f, up %.2f; at most %.0f mm off along the floor, %.0f mm in height, %.0f degrees in how it lies)"
						% [t, power, ["", "a practice bot", "a player"][j], sums[j][0], sums[j][1], sums[0][0], sums[0][1], off[0] * 1000.0, off[1] * 1000.0, rad_to_deg(off[2])])
			await clear(them)
	# out of its reach, or fixed in place, nobody moves
	var far := bot("crate", Vector3(0, 0, 0))
	var fixed := bot(PropLib.with_fixed("crate", true), Vector3(0, 0, 8))
	var was := [far.global_position, fixed.global_position]
	main._blast_props(Vector3(-4.6, 0, 0), 4.5, 7.0)
	main._blast_props(Vector3(-1.5, 0, 8), 4.5, 7.0)
	await frames(60)
	check(far.global_position.distance_to(was[0]) < 0.01 and fixed.global_position.distance_to(was[1]) < 0.01, "out of a blast's reach, or as a prop fixed in place, a demon stays where he is")
	await clear([far, fixed])
	# a smite: whoever it hurts is thrown once, by it; just outside, he goes as the real one next to him does
	var edge: float = Skills.smite_radius() + 0.4
	var hurt := bot("crate", Vector3(1.5, 0, 0))
	var near := bot("crate", Vector3(0, 0, edge))
	var r := real("crate", Vector3(0, 0, -edge))
	var starts := [hurt.global_position, near.global_position, r.global_position]
	main._smite(null, Vector3.ZERO)
	await frames(150)
	check(not hurt.has_node("Knock") and absf(hurt.global_position.distance_to(starts[0]) - Skills.SMITE_PUSH) < 0.1, "a smite throws a demon it hurts, and its blast doesn't send him off again (%.2f m)" % hurt.global_position.distance_to(starts[0]))
	var went := [near.global_position.distance_to(starts[1]), r.global_position.distance_to(starts[2])]
	check(went[1] > 0.05 and absf(went[0] - went[1]) < 0.05, "...one just outside goes as the real one does (%.2f m, real %.2f)" % went)
	await clear([hurt, near, r])
	# whoever sets it off isn't thrown by it
	await hide_as("crate", Vector3(0, 0, 0))
	r = real("crate", Vector3(2, 0, 0))
	var at: Vector3 = player.global_position
	var r0: Vector3 = r.global_position
	main.give_powerup(0, "fire_burst", player.global_position)
	await frames(90)
	check(player.global_position.distance_to(at) < 0.02 and r.global_position.distance_to(r0) > 0.1, "a fire burst throws what is round the demon who sets it off, not him (%.2f m, a crate beside him %.2f)" % [player.global_position.distance_to(at), r.global_position.distance_to(r0)])
	await clear([r, player])
	# the vortex takes a real prop just where it takes a demon
	var differ := []
	for x: float in [0.5, 2.0, 3.0, 3.9, 4.4, 4.6]:
		for y: float in [-3.5, -2.0, 0.0, 1.0, 2.5, 3.5]:
			var off := Vector3(x, y, 0.0)
			var b := bot("crate", Vector3(0, 5, 0))
			b.global_position = Vector3(0, 5, 0) + off
			var caught: bool = main._vacuum_pulse(Vector3(0, 5, 0), {}, 0, 999, false)
			if caught != Vortex.in_reach(off):
				differ.append(off)
			b.queue_free()
			await frames(1)
	check(differ.is_empty(), "the vortex drags off a real prop just where it would catch a demon (%s)" % [differ])
	await frames(2)


# A practice demon kicked, stomped, smitten or sucked at the map's wall stays inside it (a square map and a shaped one),
# and never ends on top of itself.
func _kicked() -> void:
	var outline := []
	for i in 90:
		outline.append(0.8 + 0.08 * sin(4.0 * TAU * i / 90.0))
	for shape in ["square", "shaped"]:
		await start({"size": 28, "pieces": [], "outline": outline if shape == "shaped" else []})
		var out := 0
		var off := 0
		var tries := 0
		for t: String in ["crate", "furniture/bed_double_A", "lamp", "books"]:
			for i in 8:
				var a := TAU * i / 8.0 + 0.2
				var way := Vector3(cos(a), 0, sin(a))
				var at2: Vector2 = main.EDGE.pull_in(Vector2(way.x, way.z) * 60.0, 1.5)
				var b := bot(t, Vector3(at2.x, 0, at2.y), a)
				await frames(1)
				if i % 2 == 1:
					main.bump(b, way * 9.0, null)   # (knocked over first, some of them)
					await frames(25)
				main._affect_demon(b, main.ground_below(b.global_position + way * Skills.KICK_PUSH + Vector3.UP * 1.0, [b]), 0.0, 0.0, "KICKED!")
				await frames(25)
				tries += 1
				var mid := drawn(b).origin
				if not main.EDGE.within(mid.x, mid.z, -main.EDGE.FACE + 0.05):
					out += 1
				if absf(mid.y - PropLib.half_tall(t, b.global_transform.basis)) > 0.05:
					off += 1
				b.queue_free()
		check(out == 0, "%s map: a practice demon kicked at the wall stays inside it (%d of %d went through)" % [shape, out, tries])
		check(off == 0, "...standing or lying on the ground (%d not)" % off)
