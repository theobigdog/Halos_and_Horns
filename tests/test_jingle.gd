# A knocked instrument makes a small sound of its own (main.gd _jingle), and nobody may learn from it who is hiding: whatever is knocked, a
# real one, a practice bot, a player disguised as one or somebody else's look as the host has it online, the same knock sends the same
# words, as many of them, in the same physics step. Every message the host sends is written down here and compared:
#   being bumped, at every speed; creeping; the 0.3 s; kicks, swings and blessings; pushed into by a crate; a blast among all of them, whoever is
#   nearest; and who stays silent: fixed ones, falling ones, an invisible demon, everything while the demons hide.
#   godot --headless --fixed-fps 60 -s res://tests/test_jingle.gd
extends "res://tests/test_shoves.gd"

const Works = preload("res://scripts/choir_works.gd")
const RemotePlayer = preload("res://scripts/remote_player.gd")
const AT := [-15.0, -5.0, 5.0, 15.0]   # (the lanes: a real one, a practice bot, a player, somebody else as this screen has them)
const LOOKS := ["band_violin", "band_tuba", "band_harpsichord", "band_xylophone@0.7", "choir_harp", "choir_case", "choir_music_stand"]


# (the game, writing down what it sends)
class Told extends "res://scripts/main.gd":
	var told := []   # [[physics step, kind, what it says], ...]

	func broadcast_fx(what: String, args: Array, except_key := -1) -> void:
		told.append([Engine.get_physics_frames(), what, args])
		super(what, args, except_key)


func _initialize() -> void:
	seed(20261226)
	main = load("res://main.tscn").instantiate()
	main.set_script(Told)
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await frames(5)
	await start({"size": 40, "pieces": []})
	main.time_left = -1.0
	_names()
	await _bumped()
	await _creeping()
	await _again()
	await _struck()
	await _pushed_into()
	await _blast()
	await _silent()
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


# The four of them, one in each lane.
func four(t: String, x := 0.0, turn := 0.0) -> Array:
	var out := [real(t, Vector3(x, 0, AT[0]), turn), bot(t, Vector3(x, 0, AT[1]), turn)]
	await hide_as(t, Vector3(x, 0, AT[2]), turn)
	out.append(player)
	var other: Node3D = RemotePlayer.new()
	main.round_root.add_child(other)
	other.apply_state(Vector3(x, 0, AT[3]), turn, t, "demon")
	out.append(other)
	await frames(4)
	return out


# (for good: the real ones test_shoves only sinks come back up if they still fly, and the next knock is theirs)
func clear(them: Array) -> void:
	var others := them.filter(func(n): return n == player or not n.is_in_group("prop"))
	for n in them:
		if not n in others:
			n.queue_free()
	await super(others)


# What `knock` (of the one it is given) makes the host say within `steps`, as if this were the first of the round: [[steps later, number, place in
# its lane, take], ...].
func heard(lane: float, knock: Callable, steps := 60) -> Array:
	main._jingles = 0
	main._jingled.clear()
	main.told.clear()
	var from := Engine.get_physics_frames()
	await knock.call()
	await frames(steps)
	return main.told.filter(func(m): return m[1] == "jingle").map(func(m): return [m[0] - from, m[2][0], m[2][1] - Vector3(0, 0, lane), m[2][2]])


# (each alone, one after the other)
func each(them: Array, knock: Callable, steps := 60) -> Array:
	var out := []
	for i in them.size():
		out.append(await heard(AT[i], knock.bind(them[i]), steps))
	return out


func alike(what: String, got: Array, many := 1) -> void:
	check(got.all(func(g): return g == got[0]) and got[0].size() == many, "%s: %s, the same words from all %d of them (%s)"
			% [what, "silence" if many == 0 else "one sound" if many == 1 else "%d sounds" % many, got.size(), got[0] if got.all(func(g): return g == got[0]) else got])


func _names() -> void:
	var files := range(Works.SAYS.size()).all(func(n): return range(Works.TAKES).all(func(k): return Works.knock(n, k) != null))
	var none: Array = load("res://scripts/band.gd").SPECS.keys().filter(func(t): return Works.number(t) < 0)
	check(files and none == ["band_synth"], "every instrument of the band has its sounds, but for the synthesizer (%s)" % [none])


func _bumped() -> void:
	print("\nbumped into")
	for t: String in LOOKS:
		if not PropLib.TYPES.has(PropLib.base_type(t)):
			print("(no %s in the game yet)" % t)
			continue
		if "@" in t:
			t = PropLib.scaled(PropLib.base_type(t), float(t.get_slice("@", 1)))
		for push: float in [1.2, 8.3]:
			var them := await four(t, 0.2, 0.4)
			var mid := PropLib.height(t) * 0.5
			var got := await each(them, func(n): main.bump(n, Vector3(push, 0, 0), null))
			alike("%s bumped at %.1f" % [t, push], got)
			if not got[0].is_empty():
				check(got[0][0][0] == 0 and got[0][0][1] == Works.number(t) and (got[0][0][2] as Vector3).distance_to(Vector3(0.2, mid, 0)) < 0.45, "...at once, its own, and where it stands")
			await clear(them)
	# together, in one step: the same words again, the takes going round
	var them := await four("band_guitar", 0.2)
	main._jingles = 0
	main.told.clear()
	for n in them:
		main.bump(n, Vector3(5.2, 0, 0), null)
	var now: Array = main.told.filter(func(m): return m[1] == "jingle")
	check(now.size() == 4 and range(4).all(func(i): return now[i][0] == now[0][0] and now[i][2] == [Works.number("band_guitar"), Vector3(0, 0.5, AT[i]), i % 3]),
			"all four at once: the same message but for the place, takes a, b, c, a (%s)" % [now.map(func(m): return m[2])])
	check(main.told.filter(func(m): return m[1] != "jingle").all(func(m): return m[1] == "knock"), "...and nothing else that wasn't sent before (%s)" % [main.told.map(func(m): return m[1])])
	await frames(120)
	await clear(them)
	# lying where the knock left them, on their side: bumped again, their middle is the same
	them = await four("band_bass", 0.2)
	for n in them.slice(0, 3):
		main.bump(n, Vector3(9.0, 0, 0), null)
	await frames(200)
	alike("a double bass that lies on its side", await each(them.slice(0, 3), func(n): main.bump(n, Vector3(5.2, 0, 0), null)))
	await clear(them)
	# what makes no sound
	for t: String in ["crate", "band_synth"]:
		them = await four(t, 0.2)
		alike("a %s" % t, await each(them, func(n): main.bump(n, Vector3(5.2, 0, 0), null)), 0)
		await clear(them)


# A player really runs into them, or creeps: main._on_player_bumped, as in the game.
func _creeping() -> void:
	print("\nwalked into")
	for how: Array in [["creeping, 1.3 m/s", 1.3, 0], ["at a walk, 5 m/s", 5.0, 1], ["running, 9 m/s", 9.0, 1]]:
		var got := []
		for i in [0, 1, 3]:   # (the player is the one who walks)
			player.unpossess()
			var n: Node3D
			var x := 2.0
			if i == 0:
				n = real("band_tuba", Vector3(x, 0, AT[0]))
			elif i == 1:
				n = bot("band_tuba", Vector3(x, 0, AT[1]))
			else:
				n = RemotePlayer.new()
				main.round_root.add_child(n)
				n.apply_state(Vector3(x, 0, AT[3]), 0.0, "band_tuba", "demon")
			await frames(4)
			player.rotation = Vector3.ZERO
			player.global_position = Vector3(x - PropLib.half_width("band_tuba") - 0.75, 0.02, AT[i])
			player.velocity = Vector3.ZERO
			await frames(3)
			got.append(await heard(AT[i], func():
				player.test_input = {"dir": Vector2.ZERO}
				for step in 60:   # (at that speed as he meets it: a step's braking comes off first)
					player.velocity = Vector3(how[1] + player.tuning["ground_decel"] / 60.0, player.velocity.y, 0)
					if main.told.any(func(m): return m[1] == "jingle"):
						break
					await physics_frame, 5))
			player.test_input = {}
			await clear([n, player])
		var same := got.map(func(g): return g.map(func(m): return m.slice(1)))
		check(same.all(func(g): return g == same[0]) and got[0].size() == how[2] and got.all(func(g): return how[2] == 0 or absi(g[0][0] - got[0][0][0]) <= 1),
				"%s: %s, whichever it is (%s)" % [how[0], "a sound" if how[2] == 1 else "silence", got])


# One sound in 0.3 s for each of them, however often it is knocked.
func _again() -> void:
	print("\nagain and again")
	var them := await four("band_snare", 0.2)
	var got := await each(them, func(n):
		for k in 20:   # (every 3 steps, a second in all)
			main.bump(n, Vector3(0.0, 0.0, 0.3), null)
			await frames(3))
	check(got.all(func(g): return g.map(func(m): return m[0]) == [0, 18, 36, 54]), "knocked 20 times in a second each of them sounds at 0, 0.3, 0.6 and 0.9 s (steps %s)" % [got.map(func(g): return g.map(func(m): return m[0]))])
	check(got.all(func(g): return g.map(func(m): return m[3]) == [0, 1, 2, 0]), "...the takes going round")
	await frames(60)
	# (one of them just heard doesn't keep the others silent)
	main._jingled.clear()
	main.told.clear()
	for n in them + them:
		main.bump(n, Vector3(1.0, 0, 0), null)
	check(main.told.filter(func(m): return m[1] == "jingle").size() == 4, "...each by itself")
	await clear(them)


func _struck() -> void:
	print("\nstruck")
	# a blessing, by the hooks a real projectile calls
	var them := await four("band_lute", 0.2)
	alike("a blessing", await each(them, func(n):
		if n.is_in_group("prop"):
			main._on_blessing_hit_prop(n, Vector3(30, 0, 0), n.global_position)
		else:
			main.shove_hit(n, Vector3(30, 0, 0))))
	await clear(them)
	# a swing and a kick, by an angel who stands beside it (practice: only bots can be hit)
	for how: String in ["swing", "kick"]:
		var two := [real("band_guitar", Vector3(0.2, 0, AT[0])), bot("band_guitar", Vector3(0.2, 0, AT[1]))]
		player.unpossess()
		player.role = "angel"
		var got := []
		for i in 2:
			player.global_position = Vector3(-1.0, 0.02, AT[i])
			player.velocity = Vector3.ZERO
			await frames(4)
			got.append(await heard(AT[i], func():
				var eye: Vector3 = player.global_position + Vector3.UP * 1.5
				if how == "swing":
					main.authority_melee(player, 0, eye, Vector3.RIGHT)
				else:
					main.authority_skill(player, 0, "kick", eye, Vector3.RIGHT, Vector3.ZERO, -1), 3))
		alike("a %s" % how, got)
		player.role = "demon"
		await clear(two)


# A crate slides into each of them: the chain of knocks says the same.
func _pushed_into() -> void:
	print("\na crate knocked into it")
	var them := await four("band_tuba", 2.0)
	var got := []
	var crates := []
	for i in 3:
		var c := real("crate", Vector3(0.8, 0, AT[i]))
		crates.append(c)
		await frames(2)
		got.append(await heard(AT[i], func(): main.knock_prop(c.get_meta("prop_index"), Vector3(7.0, 0, 0) * PropLib.shove_mass("crate")), 90))
	var same := got.map(func(g): return g.map(func(m): return m.slice(1)))
	check(same.all(func(g): return g == same[0]) and got[0].size() == 1 and got.all(func(g): return g.size() == 1 and absi(g[0][0] - got[0][0][0]) <= 1),
			"it sounds once, as the crate meets it (%s)" % [got])
	await clear(them + crates)
	# a demon who is a fiddle runs into a real harpsichord: that one sounds, and he doesn't
	var r := real("band_harpsichord", Vector3(2, 0, 5))
	await hide_as("band_violin", Vector3(0, 0, 5))
	var ran := await heard(5.0, func():
		player.test_input = {"dir": Vector2(1, 0)}
		await frames(40)
		player.test_input = {})
	check(ran.size() >= 1 and ran.all(func(m): return m[1] == Works.number("band_harpsichord")), "a demon who is a fiddle runs into a harpsichord: only that sounds (%s)" % [ran])
	await clear([r, player])


# Seven instruments around a blast, a real one, a bot and the player taking turns at being which of them: always the same few sound.
func _blast() -> void:
	print("\na blast among them")
	var spots := [["band_tuba", Vector3(1.2, 0, 0.2)], ["band_violin", Vector3(-1.4, 0, 1.0)], ["band_guitar", Vector3(0.3, 0, -2.2)], ["band_snare", Vector3(2.2, 0, 2.1)],
			["band_lute", Vector3(-3.3, 0, -1.2)], ["band_tambourine", Vector3(3.7, 0, -1.2)], ["band_bagpipes", Vector3(8.0, 0, 0)]]
	var got := []
	for go in [["rrrrrrr", ""], ["pbrbrbr", ""], ["bprrbrb", ""], ["rbprrbr", ""], ["brbprrb", ""], ["rrbbprr", ""], ["pbrbrbr", "spared"]]:
		var them := []
		for i in spots.size():
			match go[0][i]:
				"r": them.append(real(spots[i][0], spots[i][1]))
				"b": them.append(bot(spots[i][0], spots[i][1]))
				"p":
					await hide_as(spots[i][0], spots[i][1])
					them.append(player)
		if not "p" in go[0]:
			player.unpossess()
			player.global_position = Vector3(-15, 0.02, -15)
		await frames(14)
		if go[1] == "spared":
			main.spare(player)
		main._jingles = 0
		main._jingled.clear()
		main.told.clear()
		main._blast_props(Vector3.ZERO, 6.0, 9.0)
		got.append(main.told.map(func(m): return [m[1], m[2]]))
		await frames(30)
		await clear(them)
	check(got.all(func(g): return g == got[0]), "whoever is which, hurt by it or not, the host says the very same (%s)" % ["" if got.all(func(g): return g == got[0]) else got])
	check(got[0].map(func(m): return m[1][0]) == ["band_tuba", "band_violin", "band_guitar", "band_snare"].map(Works.number), "...the four nearest sound, the nearest first (%s)" % [got[0]])


func _silent() -> void:
	print("\nwho stays silent")
	var fixed := PropLib.with_fixed("band_tuba", true)
	var them := [real(fixed, Vector3(0, 0, AT[0])), bot(fixed, Vector3(0, 0, AT[1]))]
	alike("fixed in place", await each(them, func(n): main.bump(n, Vector3(8, 0, 0), null)), 0)
	await clear(them)
	them = await four("band_tuba")
	alike("falling, as what it lay on has gone", await each(them, main._fall_off), 0)
	main.state = main.State.HIDING
	main.time_left = 100.0
	alike("while the demons hide", await each(them, func(n): main.bump(n, Vector3(1, 0, 0), null), 2), 0)
	main.state = main.State.HUNTING
	main.time_left = -1.0
	player.vanish_time = 30.0
	them[3].vanish(30.0)
	var got := await each(them, func(n): main.bump(n, Vector3(1, 0, 0), null), 2)
	alike("an invisible demon", got.slice(2), 0)
	main._jingles = 0
	main._jingled.clear()
	main.told.clear()
	main._blast_props(player.global_position + Vector3(0.5, 0, 0), 4.0, 6.0)
	check(main.told.is_empty(), "...nor in a blast")
	player.vanish_time = 0.0
	# the take isn't drawn from the round's dice, or every seeded thing after it would come out differently
	seed(5)
	var dice := randi()
	var state: int = main.rng.state
	seed(5)
	main._jingled.clear()
	main.told.clear()
	main._jingle_of(them[0])
	check(randi() == dice and main.rng.state == state and main.told.size() == 1, "a sound takes nothing from the dice")
	await clear(them)
