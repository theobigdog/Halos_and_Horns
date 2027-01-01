# Demons are a little faster than angels as standard, walking and running (Ted: "make the demons run SLIGHTLY faster than angels"):
# in their own body. Disguised they go by their prop: a light one is quicker still, a heavy one slower.
#   godot --headless --fixed-fps 60 -s res://tests/test_demon_pace.gd
extends "res://tests/play_bench.gd"


func _run() -> void:
	var ahead := {"dir": Vector2(0, -1)}
	var run := {"dir": Vector2(0, -1), "run": true}
	var got := {}
	for role: String in ["angel", "demon"]:
		await stand(role)
		var walk := await moves(ahead, 40)
		await stand(role)
		got[role] = [walk, await moves(run, 40)]
	var a: Array = got["angel"]
	var d: Array = got["demon"]
	check(d[0] > a[0] * 1.03 and d[0] < a[0] * 1.15, "walking, a demon is a little faster (%.2f m/s, an angel %.2f: %+.0f %%)" % [d[0], a[0], (d[0] / a[0] - 1.0) * 100.0])
	check(d[1] > a[1] * 1.03 and d[1] < a[1] * 1.15, "...and running (%.2f m/s, an angel %.2f: %+.0f %%)" % [d[1], a[1], (d[1] / a[1] - 1.0) * 100.0])
	# the host goes by the same numbers
	check(is_equal_approx(Player.demon_walk(""), d[0]), "the host's own sum for a demon is what it really walks (%.2f m/s)" % Player.demon_walk(""))
	var by := {}
	for t: String in PropLib.type_names():
		by.get_or_add(PropLib.speed(t), []).append(t)
	var speeds := by.keys()
	speeds.sort()
	for v: float in speeds:
		print("      %.1f m/s (an angel: %.1f): %d props, %s" % [v, Player.ANGEL_SPEED, by[v].size(), ", ".join(by[v].slice(0, 4))])
	var faster: int = PropLib.type_names().filter(func(t: String) -> bool: return PropLib.speed(t) > Player.ANGEL_SPEED).size()
	print("      %d of %d disguises are faster than an angel" % [faster, PropLib.type_names().size()])
