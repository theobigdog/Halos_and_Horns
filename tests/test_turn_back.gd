# How long a demon holds left click to be themselves again: 0.54 s as standard, and as the Custom rule "hold_back" says.
#   godot --headless --fixed-fps 60 -s res://tests/test_turn_back.gd
extends "res://tests/play_bench.gd"


func _holds() -> float:
	await stand("demon", "crate")
	p._holding = true   # (headless can't hold the mouse: as a click on a possessed demon does)
	p._hold_time = 0.0
	var n := 0
	while p.possessed_type != "" and n < 300:
		await physics_frame
		n += 1
	return n / 60.0


func _run() -> void:
	check(is_equal_approx(GameRules.standard()["hold_back"], 0.54), "0.54 s as standard: 90 % of the 0.6 s it was")
	for want: float in [0.54, 0.2, 1.0, 2.0]:
		GameRules.current = GameRules.clean({"hold_back": want})
		var got := await _holds()
		check(absf(got - want) < 0.04, "at %.2f s the demon is back after %.2f s" % [want, got])
	GameRules.current = GameRules.clean({"hold_back": 1.0})
	await stand("demon", "crate")
	p._holding = true
	p._hold_time = 0.0
	await frames(30)
	check(absf(p.hold_fraction - 0.5) < 0.05, "the bar fills in step with it (halfway: %.2f)" % p.hold_fraction)
	check(GameRules.clean({"hold_back": 0.0})["hold_back"] == 0.2, "never so short that a tap counts as holding")
	GameRules.current = GameRules.standard()
