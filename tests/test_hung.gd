# Knocked off its nail, a picture on a wall falls down in front of the wall and never leans back into it (Dec 28: it rocked on its
# foot like a crate, up to 17 degrees each way, and the wall right behind it was asked by nobody; every hung thing on every map did, and
# anything that stood close to a wall and was pushed at it). The same push on three of them side by side, a real one, a practice bot and a
# player who look like it: none of them may be in the wall at any step, and all three must fall alike. Then things that stand by a wall.
#   godot --headless --fixed-fps 60 -s res://tests/test_hung.gd        (-- --table: only the numbers)
extends "res://tests/test_shoves.gd"

const PT = preload("res://scripts/paintings.gd")
const WALL := -10.0          # the wall's face, looking to +x
const ROWS := [-8.0, 0.0, 8.0]
const DEEP := 0.015          # m: this far a corner may be in the wall (it hangs 0.012 before it; a step's own slack)
const BLOWS := [Vector3(-6, 0, 0), Vector3(-9, 2, 0), Vector3(-5, 0, 5), Vector3(-1.5, 0, 6), Vector3(5, 1, 0)]


func _run() -> void:
	await frames(5)
	await start({"size": 40, "pieces": [block(Vector3(WALL - 0.15, 2.0, 0), Vector3(0.3, 4.0, 30.0))]})
	main.time_left = -1.0
	for c: Array in [[2, 0, 0], [4, 1, 4], [5, 4, 14], [6, 5, 19]]:
		await _hung(PT.type_of(c), BLOWS if c[0] == 4 else [BLOWS[0], BLOWS[2]])
	for t: String in ["lamp", "crate", "furniture/chair_C"]:
		await _by_the_wall(t)
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


# How far the corners of its box are behind the wall's face, at worst.
func _in_wall(t: String, ways: Array) -> float:
	var half := PropLib.dims(t) * 0.5
	var worst := -INF
	for xf: Transform3D in ways:
		for i in 8:
			var c := xf * (half * Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1))
			worst = maxf(worst, WALL - c.x)
	return worst


# The way it hangs: `up` its foot over the floor, its back 1.2 cm off the wall.
func _three(t: String, up: float) -> Array:
	var x := WALL + PropLib.dims(t).z * 0.5 + 0.012
	var r := real(t, Vector3(x, up, ROWS[0]), PI * 0.5)
	var b := bot(t, Vector3(x, up, ROWS[1]), PI * 0.5)
	b.global_position = Vector3(x, up, ROWS[1])
	await hide_as(t, Vector3(x, 0.0, ROWS[2]), PI * 0.5)
	player.global_position = Vector3(x, up, ROWS[2])
	player.hanging = true
	player._hang_at = player.global_position
	await frames(2)
	return [r, b, player]


func _hung(t: String, pushes: Array) -> void:
	if not PropLib.TYPES.has(t):
		var c := PT.parse(t)
		PropLib.TYPES[t] = PT.entry(c[0], c[1])
	for push: Vector3 in pushes:
		var them := await _three(t, 1.75 - PropLib.dims(t).y * 0.5)
		for i in 3:
			var at := drawn(them[i]).origin
			if absf(at.y - 1.75) > 0.05:
				check(false, "%s hangs there to begin with (its middle %.2f up)" % [["the real one", "the bot", "the player"][i], at.y])
		await _pushed(t, "%s, pushed %s" % [t, push], them, push * PropLib.shove_mass(t))


func _by_the_wall(t: String) -> void:
	for gap: float in [0.005, 0.12]:
		var x: float = WALL + PropLib.dims(t).x * 0.5 + gap
		var them := [real(t, Vector3(x, 0, ROWS[0])), bot(t, Vector3(x, 0, ROWS[1]))]
		await hide_as(t, Vector3(x, 0, ROWS[2]))
		them.append(player)
		await _pushed(t, "%s, %.1f cm before the wall" % [t, gap * 100.0], them, Vector3(-2.5, 0, 0) * PropLib.shove_mass(t))


func _pushed(t: String, what: String, them: Array, push: Vector3) -> void:
	var watching := watch.bind(them, 240)
	main.knock_prop(int(them[0].get_meta("prop_index")), push)
	main._shove_disguise(them[1], push)
	main._shove_disguise(them[2], push)
	var ways: Array = await watching.call()
	var into := ways.map(func(w: Array) -> float: return _in_wall(t, w))
	var ends := ways.map(func(w: Array) -> String: return "%.2v" % w[-1].origin)
	print("%s: into the wall %.3f, %.3f, %.3f m; ends %s" % [what, into[0], into[1], into[2], ends])
	if not "--table" in OS.get_cmdline_user_args():
		check(into.max() <= DEEP, "%s: none of them is ever in the wall (%.3f m at worst)" % [what, into.max()])
		check(sum_up(ways[0])[2] > 0.0, "...and it does move")
		for i in [1, 2]:
			var a := apart(ways[0], ways[i])
			check(a[0] < 0.08 and a[1] < 0.08 and a[2] < 0.12, "...%s goes as the real one does (%.3f m, %.3f m, %.3f rad apart at most)" % [["", "the bot", "the player"][i], a[0], a[1], a[2]])
	await clear(them)
	for n in 20:
		await physics_frame
