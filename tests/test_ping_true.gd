# The ping shown is the line's, not how slowly a game is drawn (Dec 26: a far-off player on a slow PC was shown 770 ms). Through
# a relay on this PC (a line of about 5 ms) with one of the two games coming by its connection only so many times a second, or
# standing still for 2 s: the ping the other sees, and the time a word there and back really takes, games and all.
#   godot --headless -s res://tests/test_ping_true.gd        about 45 s (-- --table: only the numbers)
extends "res://tests/test_relay_drop.gd"

const LINE := 60             # ms the shown ping may be off the line's (relay_line.gd's thread waits that long before it steps in)


func _run() -> void:
	var table := "--table" in OS.get_cmdline_user_args()
	server.quiet = true
	server.key = KEY.to_utf8_buffer()
	server.start(0, "127.0.0.1")
	port = server.conn.get_local_port()
	_thread.start(_serve)
	var two: Array = await _room()
	for who: String in ["the player's game", "the host's game"]:
		for every: int in [16, 100, 200, 400]:
			var said := await _slow(two, who == "the player's game", every, 5200)
			print("%-18s once in %3d ms: shown %s; there and back through the games %s" % [who, every, said[0], said[1]])
			if not table:
				check(not said[0].is_empty() and said[0].max() <= LINE, "%s drawn once in %d ms: the ping shown is the line's (at most %d ms)" % [who, every, said[0].max() if not said[0].is_empty() else -1])
	for still: int in [2000]:
		var said := await _slow(two, true, still, 7000)
		print("standing still for %d ms at a time: shown %s; there and back through the games %s" % [still, said[0], said[1]])
		if not table:
			check(said[0].max() <= LINE, "a game that stands still doesn't show as a bad line (at most %d ms)" % said[0].max())
	for p in two:
		p.close()
	_serving = false
	_thread.wait_to_finish()
	print("ALL PASSED" if failures == 0 else "SOME FAILED: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


# One of them polled every `every` ms, the other all the time, for `ms`: every new ping the quick one is shown, in ms,
# and how long the slow one's answer to a word of ours takes.
func _slow(two: Array, player_slow: bool, every: int, ms: int) -> Array:
	var quick: RelayPeer = two[0] if player_slow else two[1]
	var slow: RelayPeer = two[1] if player_slow else two[0]
	var other := 1 if quick == two[1] else int(two[0]._clients.keys()[0])
	var shown := []
	var took := []
	var end := Time.get_ticks_msec() + ms
	var next := 0
	var said := 0
	var last := -1
	while Time.get_ticks_msec() < end:
		quick.poll()
		_hear(quick).map(func(t: String): took.append(Time.get_ticks_msec() - int(t)))
		if Time.get_ticks_msec() - said > 1000:
			said = Time.get_ticks_msec()
			_say(quick, other, str(said))
		if Time.get_ticks_msec() >= next:
			next = Time.get_ticks_msec() + every
			slow.poll()
			for t: String in _hear(slow):
				_say(slow, quick.get_unique_id(), t)
		if quick._last_ping != last:   # (one a second: the one before it has long been answered)
			if last > 0 and quick.ping_to(other) >= 0:
				shown.append(quick.ping_to(other))
			last = quick._last_ping
		await process_frame
	return [shown.slice(1), took]   # (the first may be from before)
