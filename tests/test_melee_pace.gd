# The melee's cooldown: three quarters of what it was (0.6 s), for the angel and for the host, who lets nobody swing faster than that.
#   godot --headless --fixed-fps 60 -s res://tests/test_melee_pace.gd
extends "res://tests/play_bench.gd"

const NetGame = preload("res://scripts/net_game.gd")


func _run() -> void:
	check(is_equal_approx(Skills.MELEE_COOLDOWN, 0.6 * 0.75), "0.45 s: 75 % of 0.6")
	await stand("angel")
	var swings := 0
	for i in 540:   # (9 s of pressing it all the time)
		if p.melee():
			swings += 1
		await physics_frame
	check(swings in [20, 21], "pressed all the time for 9 s: %d swings (13 to 15 before)" % swings)
	var net := NetGame.new()
	net.phase = "hunting"
	net.peers = {1: {"in_round": true, "role": "angel", "melee_ready": 0.0}}
	check(net._melee_allowed(1, Vector3.ZERO), "the host lets the first one in")
	check(not net._melee_allowed(1, Vector3.ZERO), "...not a second one at once")
	net.peers[1]["melee_ready"] = net.now() + 0.1
	check(net._melee_allowed(1, Vector3.ZERO), "...one a tenth early, after one that was late: yes")
	check(net.peers[1]["melee_ready"] - net.now() > Skills.MELEE_COOLDOWN + 0.05, "...but the next has to wait as long as if it had been on time")
	# somebody whose game swings as fast as the host lets it
	net.peers[1]["melee_ready"] = 0.0
	var from := net.now()
	var let := 0
	while net.now() - from < 3.0:
		if net._melee_allowed(1, Vector3.ZERO):
			let += 1
		OS.delay_msec(5)
	check(let <= 8, "a cheater who swings all the time for 3 s gets %d (an honest one 7)" % let)
	net.free()
