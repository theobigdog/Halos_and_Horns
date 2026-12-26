# What is drawn moves on by even steps, however long the physics took just before (Ted, Dec 26: the Darkhouse's beam "a little
# jittery" as he runs; jitter in general). Real time, so without --fixed-fps:
#   godot --headless -s res://tests/test_even_pictures.gd
# A physics step that costs 5 ms, as one beside something solid may on a slow PC, at 144 pictures a second:
#   - the beam's angle must go on by just as much as the picture's own time does (and not lose the wall clock);
#   - somebody running, drawn between the physics steps (player.gd _process), must be where they are at that moment. Godot's
#     "physics jitter fix" shifts the steps about to hide a wobble that drawing between them has none of: it must be off;
#   - somebody else's runner, whose reports come 20 times a second and 50 to 150 ms late, must run on evenly too.
extends SceneTree

const DH = preload("res://scripts/darkhouse.gd")
const RemotePlayer = preload("res://scripts/remote_player.gd")
const OUT := 25.0      # m from the tower: how far to and fro the beam jumps there
const FAST := 6.5      # m/s

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


class Runner extends Node:
	var from := 0.0
	var to := 0.0
	func _physics_process(d: float) -> void:
		from = to
		to += 6.5 * d
		OS.delay_usec(5000)


class Eye extends Node:
	var r: Runner
	var at := []      # [the picture's delta, the clock, the beam's moment, when, where the runner is drawn]
	func _process(d: float) -> void:
		var f := Engine.get_physics_interpolation_fraction()
		at.append([d, DH.now(), DH.shown(d), Engine.get_physics_frames(), f, lerpf(r.from, r.to, f)])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var r := Runner.new()
	root.add_child(r)
	var e := Eye.new()
	e.r = r
	root.add_child(e)
	Engine.max_fps = 144
	for i in 60:
		await process_frame
	var turn := TAU / DH.PERIOD * OUT * 100.0   # cm a second, out there
	var res := {}
	var was: float = Engine.physics_jitter_fix
	for fix: float in [0.0, 0.5]:
		Engine.physics_jitter_fix = fix
		for i in 30:
			await process_frame
		e.at.clear()
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 5000:
			await process_frame
		var raw := []
		var even := []
		var run := []
		for i in range(1, e.at.size()):
			var d: float = e.at[i][0]
			raw.append(absf(e.at[i][1] - e.at[i - 1][1] - d) * turn)
			even.append(absf(e.at[i][2] - e.at[i - 1][2] - d) * turn)
			run.append(absf(e.at[i][5] - e.at[i - 1][5] - 6.5 * d) * 100.0)
		for a: Array in [raw, even, run]:
			a.sort()
		res[fix] = [raw, even, run, e.at[-1][2] - e.at[-1][1]]
		print("jitter fix %.1f, %d pictures. The beam %d m out, cm off an even sweep from one picture to the next: by the clock %s, as drawn %s. A runner: %s" % [fix, e.at.size(), OUT, _say(raw), _say(even), _say(run)])
	var ok: Array = res[0.0]
	check(_at(ok[1], 0.9) < 0.3 and _at(ok[1], 0.9) < _at(ok[0], 0.9) * 0.34, "the beam sweeps evenly (9 pictures in 10 within %.2f cm; by the clock alone %.2f)" % [_at(ok[1], 0.9), _at(ok[0], 0.9)])
	check(absf(ok[3]) < 0.05, "...and is where the clock has it, as on every other screen (%.0f ms off)" % (ok[3] * 1000.0))
	check(is_zero_approx(was), "the game runs without Godot's physics jitter fix (%.1f)" % was)
	check(_at(ok[2], 0.9) < 0.3, "somebody running is drawn evenly without it (9 in 10 within %.2f cm; %.2f with it)" % [_at(ok[2], 0.9), _at(res[0.5][2], 0.9)])
	await _others()
	print("%d failed" % failures)
	quit(1 if failures > 0 else 0)


# Somebody else, running a straight line on their own computer, as we get to hear of it.
class Guest extends Node:
	var r: Node
	var t0 := 0.0
	var next := 0.0
	var mail := []     # [when it gets here, when it was true]
	var drawn := []    # [the picture's delta, where they are drawn, where they would be by the clock alone]
	func _process(d: float) -> void:
		var here: float = RemotePlayer._here()
		while next < here:
			mail.append([next + randf_range(0.05, 0.15), next])
			next += 0.05
		mail.sort()
		while not mail.is_empty() and mail[0][0] <= here:
			var at: float = mail.pop_front()[1]
			r.apply_state(Vector3(FAST * (at - t0), 0, 0), 0.0, "", "angel", at)
	func note(d: float) -> void:
		if r._snaps.is_empty():
			return
		drawn.append([d, r.global_position.x, (r._smoothed()[0] as Vector3).x])


class Last extends Node:
	var g: Guest
	func _process(d: float) -> void:
		g.note(d)


func _others() -> void:
	seed(20261226)
	Engine.physics_jitter_fix = 0.0
	var r := RemotePlayer.new()
	root.add_child(r)
	var g := Guest.new()
	g.r = r
	g.t0 = RemotePlayer._here()
	g.next = g.t0
	g.process_priority = -10
	root.add_child(g)
	var z := Last.new()
	z.g = g
	z.process_priority = 10
	root.add_child(z)
	# (their body is built first: the game stands still for that)
	var calm := 0
	var by := Time.get_ticks_msec() + 60000
	while calm < 200 and Time.get_ticks_msec() < by:
		await process_frame
		calm = calm + 1 if root.get_process_delta_time() < 0.03 and r._snaps.size() > 5 else 0
	g.drawn.clear()
	await create_timer(5.0).timeout
	var even := []
	var raw := []
	for i in range(1, g.drawn.size()):
		var d: float = g.drawn[i][0]
		even.append(absf(g.drawn[i][1] - g.drawn[i - 1][1] - FAST * d) * 100.0)
		raw.append(absf(g.drawn[i][2] - g.drawn[i - 1][2] - FAST * d) * 100.0)
	even.sort()
	raw.sort()
	var behind: float = FAST * (RemotePlayer._here() - g.t0) - r.global_position.x
	print("somebody else, their reports 50 to 150 ms late, %d pictures, cm off an even run: by the clock %s, as drawn %s; %.2f m behind" % [g.drawn.size(), _say(raw), _say(even), behind])
	check(_at(even, 0.9) < 0.6 and _at(even, 0.9) < _at(raw, 0.9) * 0.5, "somebody else's runner is drawn evenly (9 in 10 within %.2f cm; by the clock alone %.2f)" % [_at(even, 0.9), _at(raw, 0.9)])
	check(behind < FAST * 0.3, "...and no further behind than the line makes them (%.2f m)" % behind)
	g.queue_free()
	z.queue_free()
	r.queue_free()


func _at(a: Array, share: float) -> float:
	return a[int((a.size() - 1) * share)]


func _say(a: Array) -> String:
	return "%.2f half the time, %.2f in 1 of 10, %.2f in 1 of 100" % [_at(a, 0.5), _at(a, 0.9), _at(a, 0.99)]
