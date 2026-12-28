# The released game goes by the clock (scripts/by_the_clock.gd): a second of play takes a second.
#   godot --headless --fixed-fps 60 -s res://tests/test_by_the_clock.gd     (6 s)
extends SceneTree

const ByTheClock = preload("res://scripts/by_the_clock.gd")
const STEP := 1.0 / 60.0

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


# A minute of play. `draws`: what one picture takes (usec), from its number. -> [seconds waited in all, seconds of play for each by the clock]
func _play(draws: Callable, steps_for: Callable) -> Array:
	var k := ByTheClock.new()
	var at := 1000
	var played := 0.0
	var waited := 0
	var owed := 0.0
	for i in 5000:
		var took: int = draws.call(i)
		at += took
		owed += took / 1000000.0
		var steps: int = steps_for.call(owed)
		owed = maxf(owed - steps * STEP, 0.0) if steps < 8 else 0.0
		played += steps * STEP
		var rest: int = k.wait(steps * STEP, at)
		at += rest
		owed += rest / 1000000.0
		waited += rest
	return [waited / 1000000.0, played / (at / 1000000.0)]


func _run() -> void:
	# Ordinary games: as many steps as the clock asks for, 8 at most.
	var as_due := func(owed: float) -> int: return mini(int(owed / STEP), 8)
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for kind: Array in [["60 pictures a second", func(_i): return 16667], ["144 pictures a second", func(_i): return 6944], ["1,000 pictures a second", func(_i): return 1000],
			["20 pictures a second", func(_i): return 50000], ["5 pictures a second", func(_i): return 200000], ["uneven pictures", func(_i): return dice.randi_range(2000, 60000)],
			["a standstill now and then", func(i): return 3000000 if i % 100 == 50 else 7000], ["two standstills in a row", func(i): return 1500000 if i % 200 in [50, 51, 53] else 16667]]:
		var r := _play(kind[1], as_due)
		check(r[0] == 0.0, "%s: an ordinary game never waits (%.3f s)" % [kind[0], r[0]])
	# Told to count every picture as so and so much: one step a picture, however quick the pictures come.
	for kind: Array in [["144 pictures a second, each counted as 1/60 s", 6944, 1], ["500 pictures a second, each counted as 1/60 s", 2000, 1], ["60 pictures a second, each counted as 1/10 s", 16667, 6]]:
		var r := _play(func(_i): return kind[1], func(_owed): return kind[2])
		check(r[1] > 0.95 and r[1] < 1.02, "%s: a second of play takes a second all the same (%.3f)" % [kind[0], r[1]])

	# For real: this run itself, with --fixed-fps.
	var free := await _speed(1.0)
	if free > 1.5:
		print("(--fixed-fps plays %.1f times as fast as the clock here)" % free)
		Engine.time_scale = 3.0
		ByTheClock.start(self)
		check(Engine.time_scale == 1.0, "the time scale is 1")
		await _speed(0.5)
		var kept := await _speed(3.0)
		check(kept > 0.9 and kept < 1.05, "in the released game it doesn't (%.2f times)" % kept)
	else:
		check(false, "this run goes faster than the clock, or there is nothing to hold back: start it with --fixed-fps 60 (%.2f times)" % free)
	print("ALL PASSED" if failures == 0 else "%d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)


# Seconds of play for each second by the clock, over so many of the clock's.
func _speed(seconds: float) -> float:
	var from := Time.get_ticks_usec()
	var steps := Engine.get_physics_frames()
	while Time.get_ticks_usec() - from < seconds * 1000000.0:
		await process_frame
	return float(Engine.get_physics_frames() - steps) / Engine.physics_ticks_per_second / ((Time.get_ticks_usec() - from) / 1000000.0)
