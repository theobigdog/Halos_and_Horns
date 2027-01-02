# A good game of Whack-an-Imp is worth a power-up as the hunt begins (bonk_bonus.gd): in practice, and as the host hands it out to a guest: once a
# round, to an angel who waited, as the hunt begins, and for no more bonks than there can have been.
#   godot --headless --fixed-fps 60 -s res://tests/test_bonk_bonus.gd
extends "res://tests/test_cheaters.gd"

const BonkBonus = preload("res://scripts/bonk_bonus.gd")
const GameRules = preload("res://scripts/game_rules.gd")


func _run() -> void:
	for i in 5:
		await physics_frame
	main.load_map(MapData.clean({"size": 40, "ceiling": 40, "random_props": 0, "pieces": []}))
	for i in 3:
		await physics_frame
	check(BonkBonus.earned(19, 30.0) == [] and BonkBonus.earned(20, 30.0) == ["quick_run"] and BonkBonus.earned(40, 30.0) == ["quick_run", "quick_throw"], "what so many bonks are worth")
	check(BonkBonus.earned(20, 60.0) == [] and BonkBonus.earned(40, 60.0) == ["quick_run"] and BonkBonus.earned(7, 10.0) == ["quick_run"] and BonkBonus.earned(0, 1.0) == [], "...in a longer wait, and a short one")
	check(BonkBonus.next(3, 30.0) == [20, "quick_run"] and BonkBonus.next(20, 30.0) == [40, "quick_throw"] and BonkBonus.next(90, 30.0) == [], "...and what to go for next")
	# practice
	main.role = "angel"
	main.start_practice()
	await physics_frame
	main._bonks_done(25, 30.0)
	var p = main.player
	check(absf(p.powerup_left("quick_run") - 10.0) < 0.1 and p.powerup_left("quick_throw") == 0.0, "25 bonks: 10 s of Endless Sprint")
	p.powerups.clear()
	main._bonks_done(5, 30.0)
	check(p.powerups.is_empty(), "...5: nothing")
	p.apply_powerup("quick_run")
	var long: float = p.powerup_left("quick_run")
	p.apply_powerup("quick_run", 10.0)
	check(p.powerup_left("quick_run") == long and long > 10.0, "...and it never cuts one short that lasts longer")
	GameRules.current["bonk_bonus"] = 0.0
	check(BonkBonus.earned(99, 30.0) == [] and BonkBonus.next(0, 30.0) == [], "a host can have it do nothing")
	GameRules.current["bonk_bonus"] = 1.0
	# online
	net = Host.new()
	net.main = main
	net.is_host = true
	net.touch_wait = 0.0
	root.add_child(net)
	net.set_process(false)
	net.set_physics_process(false)
	main.net = net
	wire = Wire.new()
	set_multiplayer(wire, net.get_path())
	_wait_over()
	wire.sender = 2
	net.t_bonks(45, 29.5)
	check(sent(2, "t_bonus").map(func(m): return m[2]) == [["quick_run", 10.0], ["quick_throw", 10.0]], "a guest with 45 bonks is given both %s" % [sent(2, "t_bonus")])
	check(net.peers[2]["quick_throw_until"] > net.clock + 9.0, "...and the host knows of the quick Blessings")
	check(sent(3, "t_bonus").is_empty() and sent(4, "t_bonus").is_empty(), "...nobody else")
	wire.sent.clear()
	net.clock += 1.0
	net.t_bonks(45, 29.5)
	check(sent(2, "t_bonus").is_empty(), "...once a round")
	wire.sender = 3
	net.t_bonks(45, 29.5)
	check(sent(3, "t_bonus").is_empty(), "a demon gets nothing")
	wire.sender = 4
	net.t_bonks(5000, 29.5)
	check(sent(4, "t_bonus").is_empty(), "nor does somebody with more than there are to hit")
	for bad in [["45", 29.5], [45, NAN], [45, "x"], [null, null], [-4, 29.5]]:
		_wait_over()
		wire.sender = 2
		net.t_bonks(bad[0], bad[1])
		check(sent(2, "t_bonus").is_empty(), "nonsense: nothing %s" % [bad])
	_wait_over()
	net.clock += net.BONKS_BY + 1.0
	wire.sender = 2
	net.t_bonks(45, 29.5)
	check(sent(2, "t_bonus").is_empty(), "nor long after the hunt began")
	_wait_over(2.0)
	wire.sender = 2
	net.t_bonks(10, 500.0)
	check(sent(2, "t_bonus").is_empty() == (BonkBonus.goal(0, 2.0) > 10) and not sent(2, "t_bonus").is_empty(), "one who came in late is asked for fewer")
	net.t_bonus("quick_run", 1e9)
	check(p.powerup_left("quick_run") <= BonkBonus.LONGEST, "a game takes no more from a host than a minute of it")
	net.queue_free()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


func _wait_over(wait := 30.0) -> void:
	table(3, {3: "demon"})
	net.phase = "hiding"
	for id: int in net.peers:
		net.peers[id]["bonk_wait"] = wait
	wire.sent.clear()
	net._set_phase("hunting", 300.0)
	net.clock += 0.3
