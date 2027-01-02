# Who lets go of Fly goes on the way they were going: through the air, and some way over the ground. Keys and Ctrl end it at once, and somebody who only
# jumped stops as ever.
#   godot --headless --fixed-fps 60 -s res://tests/test_fly_momentum.gd
extends "res://tests/play_bench.gd"

const FORWARD := Vector2(0, -1)


# Flies forward for a second, then does `after`: [speed as it ends, speed just before touching down, m over the ground till it stands, s for that].
func _flight(form: String, run: bool, after: Dictionary, landed := {}) -> Array:
	await stand("demon", form)
	var v := await moves({"dir": FORWARD, "fly": true, "run": run}, 60)
	p.test_input = after
	var last := flat_speed()
	for i in 400:
		await physics_frame
		if p.is_on_floor():
			break
		last = flat_speed()
	var from: Vector3 = p.global_position
	p.test_input = after if landed.is_empty() else landed
	var n := 0
	while flat_speed() > 0.05 and n < 120:
		await physics_frame
		n += 1
	return [v, last, Vector2(p.global_position.x - from.x, p.global_position.z - from.z).length(), n / 60.0]


func _run() -> void:
	for form: String in ["", "crate"]:
		var who := "as themselves" if form == "" else "as a crate"
		for run: bool in [false, true]:
			var how := "%s, %s" % [who, "running" if run else "at walking speed"]
			var a := await _flight(form, run, {})
			check(a[1] > a[0] * 0.98, "%s, every key let go: as fast at the end of the fall (%.1f m/s, flying %.1f)" % [how, a[1], a[0]])
			check(a[2] > 0.9 and a[2] < 5.0, "...and on over the ground for %.1f m (%.2f s)" % [a[2], a[3]])
			var b := await _flight(form, run, {"dir": FORWARD})
			check(b[1] > a[0] * 0.6 and (not run or b[1] > Player.demon_walk(form) + 0.8), "...only Fly and Shift let go: %.1f m/s left as it lands (walking: %.1f)" % [b[1], Player.demon_walk(form)])
		var c := await _flight(form, false, {}, {"sneak": true})
		check(c[2] < 0.75, "...with Ctrl held it stands within %.1f m" % c[2])
		# steering back works as ever
		await stand("demon", form)
		await moves({"dir": FORWARD, "fly": true}, 60)
		await moves({"dir": -FORWARD}, 70)
		check(p.velocity.z > 1.0, "...and steering back turns it round in the air (%.1f m/s back)" % p.velocity.z)
		# a plain jump
		await stand("demon", form)
		await moves({"dir": FORWARD}, 40)
		p.test_input = {"dir": FORWARD, "jump": true}
		await frames(2)
		p.test_input = {}
		for i in 200:
			await physics_frame
			if p.is_on_floor():
				break
		var z: float = p.global_position.z
		await frames(60)
		check(absf(p.global_position.z - z) < 0.8, "...a jump's landing is as it was (%.2f m)" % absf(p.global_position.z - z))
	# flying on without running is no free run (Dec 20)
	await stand("demon")
	await moves({"dir": FORWARD, "fly": true, "run": true}, 40)
	var v := await moves({"fly": true}, 40)
	check(v <= Player.demon_walk("") + 0.1, "still flying, Shift let go: back to flying speed (%.1f m/s)" % v)
