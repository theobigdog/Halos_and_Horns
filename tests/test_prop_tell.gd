# A prop that is knocked about meets a disguised demon just as it meets the real prop (Dec 26: it slid and fell right
# through a disguise, and came to rest on a real one, so a crate knocked onto a barrel told whether it was somebody).
# The same three times side by side, the target a real prop, a practice bot disguised as one and a player disguised as one:
#   1. shoved into it, 2. dropped on it, 3. sliding past, grazing it, 4. lying on it as it is shoved or blown away,
#   5. in a pile of three, or on something that stops half way out from under it; then 6. what lies on a demon who walks off, jumps, changes or takes a prop over, 7. an invisible one,
#   8. a decoy (minion.gd): it used to stand like a rock, 9. lying on somebody else who looks like a prop and moves off,
#   10. a decoy that walks into things, beside whoever sent it out, 11. a heavy one that is shoved into something else: that goes as far,
#   12. shoved off an edge with another prop at its foot, 13. a decoy whose middle is past an edge, beside its owner there, 14. one that walks by the Custom rules, as they do.
#   15. onto a bank steeper than anybody can stand on, and one just less steep.
#   16. low things that a decoy steps up onto, coming a hair higher or lower each time, or that somebody stands on or in as they are shoved.
#   godot --headless --fixed-fps 60 -s res://tests/test_prop_tell.gd
#        (-- --table: only the numbers, no checks; --only=into,onto: only these; --cost: how long a blast among many props takes)
# On other screens: tests/test_prop_tell_net.sh.
extends "res://tests/test_shoves.gd"

const GameRules = preload("res://scripts/game_rules.gd")
const KINDS := ["crate", "barrel", "books", "pumpkin"]
const LANES := [-12.0, 0.0, 12.0]    # (a real prop, a practice bot, a player)
const WHO := ["a real prop", "a practice bot", "a player"]
const LATE := 8                      # physics steps one may be behind another on the way (held_up.gd looks every 6)

var table := false


func _run() -> void:
	table = "--table" in OS.get_cmdline_user_args()
	var only := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(","))
	await frames(5)
	await start({"size": 40, "pieces": []})
	if "--cost" in OS.get_cmdline_user_args():
		await _cost()
		quit(0)
		return
	for part: Array in [["into", _into_it], ["onto", _onto_it], ["graze", _grazing], ["off", _off_it], ["pile", _piles], ["half", _half_way],
			["leaves", _demon_leaves], ["takes", _taken_over], ["unseen", _invisible], ["decoy", _decoys], ["decoys", _decoys_meet], ["stacked", _stacked],
			["walks", _decoy_walks], ["passes", _passed_on], ["edge", _off_an_edge], ["past", _past_an_edge], ["rules", _by_the_rules],
			["bank", _down_a_bank], ["ledge", _on_a_ledge], ["low", _low_ones]]:
		if only.is_empty() or part[0] in only:
			await (part[1] as Callable).call()
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


# (untimed: the whole suite takes longer than a hunt, and once a round is over nothing comes down any more)
func start(map: Dictionary) -> void:
	await super(map)
	main.time_left = -1.0


# The target in each lane: [real, bot, player].
func targets(t: String, x: float, turn := 0.0) -> Array:
	var out := [real(t, Vector3(x, 0, LANES[0]), turn), bot(t, Vector3(x, 0, LANES[1]), turn)]
	player.global_position = Vector3(x, 0.02, LANES[2])
	await frames(3)   # (there first, and only then changed: a pumpkin put somewhere else has rolled there)
	await hide_as(t, Vector3(x, 0, LANES[2]), turn)
	out.append(player)
	return out


func head(what: String) -> void:
	print("\n%-38s | %-26s | %-26s | %-26s" % ([what] + WHO))


# The numbers of the three, and (no --table) whether the other two went as the real one did: the way there within `near` m of
# it, LATE steps sooner or later, and to the same place in the end, lying alike.
func same(what: String, ways: Array, near := 0.12, end := 0.04, turn := 0.12, who := WHO) -> void:
	print("%-38s | %s" % [what, " | ".join(ways.map(func(w): return "%5.2f on, %5.2f up, %4.2f s" % [w[-1].origin.x - w[0].origin.x, w[-1].origin.y - w[0].origin.y, sum_up(w)[2]]))])
	if table:
		return
	for j in range(1, ways.size()):
		var off := on_the_way(ways[0], ways[j])
		var ends := (ways[0][-1].origin - ways[0][0].origin as Vector3).distance_to(ways[j][-1].origin - ways[j][0].origin)
		var turned: float = (ways[0][-1].basis.get_rotation_quaternion() as Quaternion).angle_to(ways[j][-1].basis.get_rotation_quaternion())
		check(off < near and ends < end and turned < turn, "%s: with %s as with a real prop (at most %.0f mm apart on the way, %.0f mm in the end, turned %.0f degrees)"
				% [what, who[j], off * 1000.0, ends * 1000.0, rad_to_deg(turned)])


# How far `b` ever is, two steps running, from anywhere `a` was within LATE steps of then. (A prop whose middle gets over a barrel
# is up on it in that very step; a player takes two, shoved.gd FALL.)
func on_the_way(a: Array, b: Array) -> float:
	var most := 0.0
	var before := 0.0
	for i in a.size():
		var least := INF
		for k in range(maxi(i - LATE, 0), mini(i + LATE, a.size() - 1) + 1):
			least = minf(least, ((a[k].origin - a[0].origin) - (b[i].origin - b[0].origin) as Vector3).length())
		most = maxf(most, minf(least, before))
		before = least
	return most


# How high its lowest point is.
func foot(n: Node3D) -> float:
	var xf := drawn(n)
	return xf.origin.y - PropLib.half_tall(str(n.get_meta("prop_type")), xf.basis)


# (really gone: what the other suites put away far below the map would fall on and on, and keep the solver busy)
func clear(them: Array) -> void:
	for n in them:
		if n == player:
			player.unpossess()
		else:
			n.queue_free()
	await frames(2)


func let_go(them: Array) -> void:
	for r in them:
		main.knock_prop(r.get_meta("prop_index"), Vector3.ZERO)


func _into_it() -> void:
	head("shoved into it")
	for m: String in KINDS:
		for t: String in KINDS:
			var them := await targets(t, -10.0)
			var x: float = -10.0 - PropLib.half_width(t) - PropLib.half_width(m) - 0.5
			var movers := LANES.map(func(z): return real(m, Vector3(x, 0, z)))
			await frames(2)
			var watching := watch.bind(movers + them, 480 if "pumpkin" in [m, t] or t == "barrel" or m == "barrel" else 240)
			for r in movers:
				main.knock_prop(r.get_meta("prop_index"), Vector3(6.0, 0, 0) * PropLib.shove_mass(m))
			var ways: Array = await watching.call()
			same("%s into a %s" % [m, t], ways.slice(0, 3))
			same("...the %s" % t, ways.slice(3))
			await clear(movers + them)
	# ...and into a barrel that lies on its side: it was knocked over before
	var lying := await targets("barrel", -10.0)
	for n: Node3D in lying:
		main.bump(n, Vector3(8.3, 0, 0), null)
	await frames(150)
	var crates := []
	for n: Node3D in lying:
		crates.append(real("crate", Vector3(drawn(n).origin.x - 1.6, 0, n.global_position.z)))
	await frames(2)
	var both := watch.bind(crates + lying, 300)
	for r in crates:
		main.knock_prop(r.get_meta("prop_index"), Vector3(6.0, 0, 0) * PropLib.shove_mass("crate"))
	var went: Array = await both.call()
	same("crate into a barrel lying down", went.slice(0, 3))
	same("...the barrel", went.slice(3))
	await clear(crates + lying)


func _onto_it() -> void:
	head("dropped on it")
	for m: String in KINDS:
		for t: String in KINDS:
			var them := await targets(t, -10.0)
			var movers := LANES.map(func(z): return real(m, Vector3(-10.0, PropLib.height(t) + 0.6, z)))
			await frames(2)
			var watching := watch.bind(movers + them, 200)
			let_go(movers)
			var ways: Array = await watching.call()
			same("%s onto a %s" % [m, t], ways.slice(0, 3))
			same("...the %s" % t, ways.slice(3))
			await clear(movers + them)
	# knocked up onto it, from beside it, as a kick does
	for t: String in ["crate", "barrel"]:
		var them := await targets(t, -10.0)
		var movers := LANES.map(func(z): return real("crate", Vector3(-11.4, 0, z)))
		await frames(2)
		var watching := watch.bind(movers + them, 200)
		for r in movers:
			main.knock_prop(r.get_meta("prop_index"), Vector3(1.8, 7.0, 0) * PropLib.shove_mass("crate"))
		var ways: Array = await watching.call()
		same("crate knocked up onto a %s" % t, ways.slice(0, 3))
		same("...the %s" % t, ways.slice(3))
		if not table:
			check(ways[0][-1].origin.y > ways[0][0].origin.y + 0.8, "(...and it does lie on it)")
		await clear(movers + them)


# Its corner goes through theirs, its middle past them (props have always met by the ray through their middle): the real one
# isn't moved by that, and nobody else may be.
func _grazing() -> void:
	head("sliding past, grazing it")
	for m: String in ["crate", "pumpkin"]:
		for t: String in ["crate", "barrel", "pumpkin"]:
			for part: float in [0.9, 1.3]:   # (of the target's half width: how far off its middle goes by)
				var them := await targets(t, -10.0)
				var side: float = PropLib.half_width(t) * part + 0.02
				var movers := LANES.map(func(z): return real(m, Vector3(-11.6, 0, z + side)))
				await frames(2)
				var watching := watch.bind(movers + them, 300)
				for r in movers:
					main.knock_prop(r.get_meta("prop_index"), Vector3(8.0, 0, 0) * PropLib.shove_mass(m))
				var ways: Array = await watching.call()
				same("%s past a %s, %.2f m off" % [m, t, side], ways.slice(0, 3))
				same("...the %s" % t, ways.slice(3))
				await clear(movers + them)


func _off_it() -> void:
	head("lying on it as it goes")
	for m: String in ["crate", "books"]:
		for t: String in ["crate", "barrel"]:
			for how: String in ["shoved", "blast"]:
				var them := await targets(t, -10.0)
				var movers := LANES.map(func(z): return real(m, Vector3(-10.0, PropLib.height(t) + 0.01, z)))
				await frames(2)
				let_go(movers)
				await frames(60)
				var watching := watch.bind(movers + them, 360)
				for i in 3:
					if how == "shoved":
						main.bump(them[i], Vector3(9.0, 0, 0), null)
					else:
						main._blast_props(Vector3(-11.2, 0, LANES[i]), 4.5, 9.0)
				var ways: Array = await watching.call()
				same("%s on a %s that is %s" % [m, t, how], ways.slice(0, 3), 0.25, 0.1)
				same("...the %s" % t, ways.slice(3), 0.25, 0.1)
				if not table and how == "shoved":
					check(movers.all(func(r): return foot(r) < 0.03 or foot(r) < PropLib.height(t) + 0.02 and foot(r) > PropLib.height(t) - 0.02 and ways[3][-1].origin.x - ways[3][0].origin.x < 0.5),
							"...and it doesn't hang in the air (its foot at %s)" % [movers.map(func(r): return "%.2f" % foot(r))])
				await clear(movers + them)


# Three on top of each other. The one shoved, or hidden in the middle, is the disguise.
func _piles() -> void:
	head("a pile: the lowest is shoved")
	var tall := PropLib.height("barrel")
	for hidden: String in ["lowest", "middle"]:
		var them := []
		var low := []
		var mid := []
		if hidden == "lowest":
			them = await targets("barrel", -10.0)
			low = them
			mid = LANES.map(func(z): return real("crate", Vector3(-10.0, tall + 0.005, z)))
		else:
			low = LANES.map(func(z): return real("barrel", Vector3(-10.0, 0, z)))
			await frames(2)
			them = [real("crate", Vector3(-10.0, tall + 0.005, LANES[0])), bot("crate", Vector3(-10.0, tall + 0.005, LANES[1]))]
			await hide_as("crate", Vector3(-10.0, tall, LANES[2]))
			them.append(player)
			mid = them
		var top := LANES.map(func(z): return real("books", Vector3(-10.0, tall + PropLib.height("crate") + 0.02, z)))
		await frames(2)
		if hidden == "lowest":
			let_go(mid)
			await frames(40)
		let_go(top)
		await frames(60)
		var watching := watch.bind(low + mid + top, 420)
		for n in low:
			main.bump(n, Vector3(9.0, 0, 0), null)
		var ways: Array = await watching.call()
		same("disguise the %s: the barrel" % hidden, ways.slice(0, 3), 0.25, 0.1)
		same("...the crate on it", ways.slice(3, 6), 0.25, 0.1)
		same("...the books on that", ways.slice(6), 0.25, 0.1)
		if not table:
			check(top.all(func(r): return foot(r) < 1.0), "...and nothing hangs in the air (the books' foot at %s)" % [top.map(func(r): return "%.2f" % foot(r))])
		await clear(low + top + (mid if hidden == "lowest" else them))


# On something that is pushed and stops half way: off it tips, or stays, as the real one does. [the push, how far off its middle it stands]
# (Over a barrel's round edge even two real ones put down 1 mm apart part ways: books 0.19 m, a pumpkin 0.66. No further than that, then.)
func _half_way() -> void:
	head("on something that stops half way")
	for t: String in ["barrel", "crate"]:
		for m: String in ["crate", "books", "pumpkin"]:
			for how: Array in [[4.0, 0.0], [6.0, 0.0], [4.0, -0.25], [5.0, -0.25]]:
				var at := Vector3(-10.0 + how[1], PropLib.height(t) + 0.003, 0)
				var low := LANES.map(func(z): return real(t, Vector3(-10.0, 0, z)))
				await frames(2)
				var them := [real(m, at + Vector3(0, 0, LANES[0])), bot(m, at + Vector3(0, 0, LANES[1]))]
				player.global_position = at + Vector3(0, 0.02, LANES[2])
				await frames(3)
				await hide_as(m, at + Vector3(0, 0, LANES[2]))
				them.append(player)
				await frames(20)
				var watching := watch.bind(low + them, 240)
				for n in low:
					main.bump(n, Vector3(how[0], 0, 0), null)
				var ways: Array = await watching.call()
				var what := "%s, %.2f off, on a %s pushed %.0f" % [m, how[1], t, how[0]]
				if t == "barrel" and m != "crate" and ways[3][-1].basis.get_rotation_quaternion().angle_to(ways[3][0].basis.get_rotation_quaternion()) > 0.1:
					same(what, ways.slice(3), 1.2, 0.25 if m == "books" else 0.75, PI + 0.01)
				else:
					same(what, ways.slice(3))
				await clear(low + them)


# A crate lies on a demon who is a barrel. He isn't held by it, and once he has gone, down it comes, straight; not before.
func _demon_leaves() -> void:
	print("\na crate on a demon disguised as a barrel, who...")
	var tall := PropLib.height("barrel")
	for how: String in ["stays", "walks off", "jumps", "turns into books", "turns into a lamp", "turns back into himself"]:
		await hide_as("barrel", Vector3(-10, 0, 0))
		var c := real("crate", Vector3(-10, tall + 0.3, 0))
		await frames(2)
		let_go([c])
		await frames(70)
		var was := drawn(c).origin
		var at: Vector3 = player.global_position
		var up := 0.0
		var gone_at := -1        # step his middle was clear of it, step it began to fall
		var fell_at := -1
		match how:
			"walks off":
				player.test_input = {"dir": Vector2(0, -1)}
			"jumps":
				player.queue_jump()
			"turns into books":
				player.force_possess("books")
			"turns into a lamp":
				player.force_possess("lamp")
			"turns back into himself":
				player.unpossess()
		for i in 240:
			await physics_frame
			up = maxf(up, player.global_position.y - at.y)
			if gone_at < 0 and Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() > PropLib.half_width("barrel"):
				gone_at = i
			if fell_at < 0 and was.y - drawn(c).origin.y > 0.02:
				fell_at = i
			if i == 60:
				player.test_input = {}
		var now := drawn(c).origin
		var walked: float = Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length()
		print("  %-24s the crate's foot %.2f -> %.2f, %.2f m aside; he went %.2f m, up %.2f (now %.2f); clear at step %d, it fell at %d" % [how, was.y - 0.45, foot(c),
				Vector2(now.x - was.x, now.z - was.z).length(), walked, up, player.global_position.y - at.y, gone_at, fell_at])
		if not table:
			check(absf(was.y - tall - PropLib.height("crate") * 0.5) < 0.03, "%s: it lay on him" % how)
			match how:
				"stays", "jumps":
					check(absf(now.y - was.y) < 0.02 and walked < 0.05, "%s: it lies there still" % how)
					check(how == "stays" or up > 0.4 and player.global_position.y - at.y < 0.05, "...and it doesn't keep him from jumping (%.2f m), nor from landing" % up)
				"walks off":
					check(walked > 3.0, "walks off: it doesn't hold him (%.1f m in a second)" % walked)
					check(foot(c) < 0.03 and Vector2(now.x - was.x, now.z - was.z).length() < 0.1, "...and it comes down where it was (foot at %.2f)" % foot(c))
					check(gone_at >= 0 and fell_at >= gone_at and fell_at < gone_at + 40, "...once he is out from under it (%d steps after)" % (fell_at - gone_at))
				_:
					check(foot(c) < PropLib.height(player.possessed_type if player.possessed_type != "" else "books") + 0.05, "%s: it doesn't hang in the air (foot at %.2f)" % [how, foot(c)])
					check(walked < 1.1 and player.global_position.y > -0.05, "...and he isn't thrown about (%.2f m)" % walked)
		player.test_input = {}
		await clear([c, player])


# A demon possesses a barrel of the map's that a crate lies on: it stays up while he is there, and comes down when he goes.
func _taken_over() -> void:
	print("\na demon takes over a barrel of the map's that a crate lies on")
	var tall := PropLib.height("barrel")
	await start({"size": 40, "pieces": [{"type": "prop", "prop": "barrel", "pos": [-10, 0, 0]}, {"type": "prop", "prop": "crate", "pos": [-10, tall, 0]}]})
	await frames(180)   # (the round's own look at where things lie)
	var c: Node3D = main.props[1]
	var was := drawn(c).origin
	player.global_position = Vector3(-8, 0.02, 0)
	await frames(10)
	main._authority_possess(player, 0, 0)
	var low := INF
	for i in 200:
		await physics_frame
		low = minf(low, drawn(c).origin.y)
	print("  the crate went down %.2f, he is at %s" % [was.y - low, player.global_position])
	if not table:
		check(player.possessed_type == "barrel" and player.global_position.distance_to(Vector3(-10, 0, 0)) < 0.05, "he is the barrel, right where it stood")
		check(was.y - low < 0.02, "the crate stays up on him")
	var at: Vector3 = player.global_position
	player.test_input = {"dir": Vector2(0, -1)}
	await frames(60)
	player.test_input = {}
	await frames(150)
	print("  he walks off (%.2f m): its foot at %.2f" % [player.global_position.distance_to(at), foot(c)])
	if not table:
		check(player.global_position.distance_to(at) > 3.0 and foot(c) < 0.03, "...and it comes down when he walks off (foot at %.2f)" % foot(c))
	# he leaves the barrel standing there as a shell, in a crate's place... it fades after 6 s, and holds nothing up from then on
	var top := real("crate", Vector3(player.global_position.x, tall + 0.3, player.global_position.z))
	let_go([top])
	await frames(70)
	var h0 := foot(top)
	player.unpossess()
	player.global_position += Vector3(3, 0.02, 0)
	await frames(60)
	var h1 := foot(top)
	await frames(480)
	print("  he leaves it as a shell: the foot of a crate on it %.2f, then %.2f, and at last %.2f" % [h0, h1, foot(top)])
	if not table:
		check(foot(top) < 0.03, "a crate on the shell he leaves behind is down once that has faded (foot at %.2f)" % foot(top))
	await clear([top, player])
	for late: float in [0.0, 0.1, 0.2, 0.28, 0.5, 1.0]:
		await _arrives(late)


# Online the host sees whoever takes a barrel over arrive in it a while later, and only then stand still. The crate on it waits for that.
func _arrives(late: float) -> void:
	const AT := Vector3(10, 0, -12)
	var tall := PropLib.height("barrel")
	await start({"size": 40, "pieces": [{"type": "prop", "prop": "barrel", "pos": [10, 0, -12]}, {"type": "prop", "prop": "crate", "pos": [10, tall, -12]}]})
	await frames(180)   # (the map's own: the look 0.3 s after somebody took one over is only for those)
	var b := bot("barrel", AT + Vector3(0, 0, 8))
	var it: Node3D = main.props[0]
	var c: Node3D = main.props[1]
	var was := drawn(c).origin.y
	main.held_up.taken(it, b)
	main.broadcast_fx("prop_taken", [it.get_meta("prop_index")])
	create_timer(0.3).timeout.connect(func(): main._settle_props(AT))
	var low := INF
	for i in 150:
		if i == int(late * 60.0):
			b.global_position = AT
		await physics_frame
		low = minf(low, drawn(c).origin.y)
	for i in 30:
		b.global_position.z += 0.08
		await physics_frame
	await frames(90)
	print("  one who is there %.2f s later: the crate went down %.2f, and is at %.2f once they have gone" % [late, was - low, foot(c)])
	if not table:
		check(was - low < 0.02 and foot(c) < 0.03, "taken over by one who gets there %.2f s later: the crate stays up till they go" % late)
	await clear([b])


# Nobody may find an invisible demon by what stops at him: it goes right on through.
func _invisible() -> void:
	print("\nan invisible demon")
	await start({"size": 40, "pieces": []})
	for how: String in ["shoved", "dropped"]:
		var lone := real("crate", Vector3(-12, 0.0 if how == "shoved" else 2.0, -12))
		await hide_as("barrel", Vector3(-10.5 if how == "shoved" else -12.0, 0, 12))
		player.vanish_time = 30.0
		var c := real("crate", Vector3(-12, 0.0 if how == "shoved" else 2.0, 12))
		await frames(2)
		var at: Vector3 = player.global_position
		var watching := watch.bind([lone, c, player], 240)
		for r in [lone, c]:
			main.knock_prop(r.get_meta("prop_index"), Vector3(6.0 if how == "shoved" else 0.0, 0, 0) * PropLib.shove_mass("crate"))
		var ways: Array = await watching.call()
		var off := apart(ways[0], ways[1])
		print("  a crate %s at him: %.0f mm off the way of one with nobody there; he was moved %.2f m" % [how, maxf(off[0], off[1]) * 1000.0, player.global_position.distance_to(at)])
		if not table:
			check(maxf(off[0], off[1]) < 0.005, "a crate %s at an invisible demon goes on as if nobody were there (%.0f mm off)" % [how, maxf(off[0], off[1]) * 1000.0])
			check(player.global_position.distance_to(at) < 0.05, "...and doesn't push him (%.2f m)" % player.global_position.distance_to(at))
		player.vanish_time = 0.0
		await clear([lone, c, player])


# ---------------------------------------------------------------- a decoy (Dec 26: shoved, it didn't budge; and what was knocked past it took it along)

const TWO := ["a real prop", "a decoy"]


func drawn(n: Node3D) -> Transform3D:
	var look: Node3D = n.get("_look") if n.has_method("walk_to") else n.get("_visual")   # (a decoy, or somebody else)
	if look == null or n.get("form") == null:
		return super(n)
	var b := look.global_transform.basis.orthonormalized()
	return Transform3D(b, look.global_position + b * Vector3(0.0, PropLib.height(n.form) * 0.5, 0.0))


# Ours, in no mood to walk about.
func decoy(type: String, at: Vector3) -> Node3D:
	main._spawn_my_minion(at + Vector3.UP * 0.05, PropLib.type_names().find(type))
	var m: Node3D = player.minion
	m.rotation.y = 0.0
	m._fidget_timer = INF
	m.life = 1000.0
	return m


func _decoys() -> void:
	print("\n%-38s | %-26s | %-26s" % (["a decoy, shoved"] + TWO))
	player.unpossess()
	player.global_position = Vector3(16, 0.02, 16)
	for t: String in KINDS + ["restaurant/oven", "lamp"]:
		for v: float in PUSHES:
			var them := [real(t, Vector3(-14, 0, LANES[0])), decoy(t, Vector3(-14, 0, LANES[1]))]
			await frames(10)
			var watching := watch.bind(them, 480 if t in ["pumpkin", "barrel", "lamp"] else 200)
			for n in them:
				main.bump(n, Vector3(v, 0, 0), null)
			same("%s shoved at %.1f" % [t, v], await watching.call(), 0.05, 0.02, 0.05, TWO)
			await clear(them)
	for t: String in KINDS:
		var them := [real(t, Vector3(-10, 0, LANES[0])), decoy(t, Vector3(-10, 0, LANES[1]))]
		await frames(10)
		var watching := watch.bind(them, 480)
		for z: float in [LANES[0], LANES[1]]:
			main._blast_props(Vector3(-11.2, 0, z), 4.5, 9.0)
		same("a blast beside a %s" % t, await watching.call(), 0.05, 0.02, 0.05, TWO)
		await clear(them)
	# on their own way they are only pushed off course, as whoever sent them out would be
	var m := decoy("crate", Vector3(-10, 0, 0))
	await frames(10)
	m.walk_to(Vector3(-10, 0, -9))
	await frames(30)
	var x := m.global_position.x
	main.bump(m, Vector3(8.3, 0, 0), null)
	var most := 0.0
	for i in 60:
		await physics_frame
		most = maxf(most, m.global_position.x - x)
	if not table:
		check(most > 0.1 and m.global_position.z < -3.0, "a decoy on its way is pushed aside (%.2f m) and walks on" % most)
	await clear([m])


func _decoys_meet() -> void:
	print("\n%-38s | %-26s | %-26s" % (["a decoy and other props"] + TWO))
	player.unpossess()
	player.global_position = Vector3(16, 0.02, 16)
	var z := [LANES[0], LANES[1]]
	var tall := PropLib.height("barrel")
	for how: String in ["into", "past", "onto"]:
		for mt: Array in [["crate", "barrel"], ["pumpkin", "crate"], ["pumpkin", "barrel"]]:
			var t: String = mt[1]
			var off: Vector3 = {"into": Vector3(-1.6, 0, 0), "past": Vector3(-1.6, 0, PropLib.half_width(t) * 0.9 + 0.02), "onto": Vector3(0, PropLib.height(t) + 0.6, 0)}[how]
			var them := [real(t, Vector3(-10, 0, z[0])), decoy(t, Vector3(-10, 0, z[1]))]
			var movers := z.map(func(o): return real(mt[0], Vector3(-10, 0, o) + off))
			await frames(10)
			var watching := watch.bind(movers + them, 300)
			for p in movers:
				main.knock_prop(p.get_meta("prop_index"), Vector3(0.0 if how == "onto" else 6.0, 0, 0) * PropLib.shove_mass(mt[0]))
			var ways: Array = await watching.call()
			same("%s %s a %s" % [mt[0], how, t], ways.slice(0, 2), 0.12, 0.04, 0.12, TWO)
			same("...the %s" % t, ways.slice(2), 0.12, 0.04, 0.12, TWO)
			await clear(them + movers)
	# it slides into another prop, and on that goes: a real one's push and its own alike
	var them := [real("barrel", Vector3(-14, 0, z[0])), decoy("barrel", Vector3(-14, 0, z[1]))]
	var behind := z.map(func(o): return real("crate", Vector3(-12.95, 0, o)))
	await frames(10)
	var row := watch.bind(them + behind, 300)
	for n in them:
		main.bump(n, Vector3(8.3, 0, 0), null)
	var ways: Array = await row.call()
	same("a barrel shoved into a crate", ways.slice(0, 2), 0.12, 0.05, 0.12, TWO)
	same("...the crate", ways.slice(2), 0.12, 0.05, 0.12, TWO)
	if not table:
		check(ways[2][-1].origin.x - ways[2][0].origin.x > 0.05, "(...and that did go)")
	await clear(them + behind)
	# a crate lies on it as it goes; and it lies on something that goes
	them = [real("barrel", Vector3(-10, 0, z[0])), decoy("barrel", Vector3(-10, 0, z[1]))]
	var on := z.map(func(o): return real("crate", Vector3(-10, tall + 0.01, o)))
	await frames(5)
	let_go(on)
	await frames(60)
	row = watch.bind(them + on, 300)
	for n in them:
		main.bump(n, Vector3(9, 0, 0), null)
	ways = await row.call()
	same("a barrel with a crate on it", ways.slice(0, 2), 0.25, 0.1, 0.12, TWO)
	same("...the crate", ways.slice(2), 0.25, 0.1, 0.12, TWO)
	await clear(them + on)
	for push: float in [9.0, 4.0]:
		var low := z.map(func(o): return real("barrel", Vector3(-10, 0, o)))
		await frames(3)
		them = [real("crate", Vector3(-10, tall + 0.003, z[0])), decoy("crate", Vector3(-10, tall, z[1]))]
		await frames(20)
		row = watch.bind(them + low, 300)
		for n in low:
			main.bump(n, Vector3(push, 0, 0), null)
		ways = await row.call()
		same("a crate on a barrel shoved at %.0f" % push, ways.slice(0, 2), 0.12, 0.04, 0.12, TWO)
		await clear(them + low)


# ---------------------------------------------------------------- lying on somebody else who looks like a prop (Dec 26)
# He moves off by himself, or is moved as another's game says. A real crate on him waits till he is clear and comes straight down; one of us
# on him was carried up with him and tipped over on the side. As another screen has him (remote_player.gd), and as a practice bot.

func _other_as(type: String, at: Vector3) -> Node3D:
	var r: Node3D = load("res://scripts/remote_player.gd").new()
	r.eid = 9000 + int(at.z)
	main.add_child(r)
	r.apply_state(at, 0.0, type, "demon")
	r._snaps.clear()   # (they glide by the PC's clock, and this runs faster than that: put where they are by hand)
	return r


func _stacked() -> void:
	print("\n%-38s | %-26s | %-26s | %-26s" % ["a crate on a disguise that goes", "a real crate", "a decoy", "a player"])
	var tall := PropLib.height("barrel")
	var who := ["a real crate", "a decoy", "a player"]
	for how: Array in [["slowly", 0.02, 150], ["slower still", 0.008, 200], ["walks", 0.05, 80], ["runs", 0.1, 60], ["half way", 0.02, 15], ["hops", 0.0, 40]]:
		var low := LANES.map(func(z): return _other_as("barrel", Vector3(-10, 0, z)))
		await frames(3)
		var them := [real("crate", Vector3(-10, tall + 0.003, LANES[0])), decoy("crate", Vector3(-10, tall, LANES[1]))]
		player.global_position = Vector3(-10, tall + 0.02, LANES[2])
		await hide_as("crate", Vector3(-10, tall, LANES[2]))
		them.append(player)
		await frames(20)
		var watching := watch.bind(them + low, 420)
		_lead(low, how)
		var ways: Array = await watching.call()
		same("he goes %s" % how[0], ways.slice(0, 3), 0.12, 0.04, 0.12, who)
		if not table:
			var fell: bool = ways[0][-1].origin.y < ways[0][0].origin.y - 0.9
			check(fell == (how[0] not in ["half way", "hops"]), "(...%s)" % ("and down it came" if fell else "and it stays up"))
		player.test_input = {"dir": Vector2(0, -1)}   # (nor does it hold him)
		var at: Vector3 = player.global_position
		await frames(40)
		player.test_input = {}
		if not table:
			check(player.global_position.distance_to(at) > 1.5, "...and he can walk on (%.1f m)" % player.global_position.distance_to(at))
		await clear(them + low)
	# he can't be seen any more, or is himself again (Dec 27: whoever lay on him stayed up there, over nothing)
	for how: String in ["turns invisible", "drops the disguise"]:
		var low := LANES.map(func(z): return _other_as("barrel", Vector3(-10, 0, z)))
		await frames(3)
		var them := [real("crate", Vector3(-10, tall + 0.003, LANES[0])), decoy("crate", Vector3(-10, tall, LANES[1]))]
		player.global_position = Vector3(-10, tall + 0.02, LANES[2])
		await hide_as("crate", Vector3(-10, tall, LANES[2]))
		them.append(player)
		await frames(20)
		var watching := watch.bind(them, 240)
		for r in low:
			if how == "turns invisible":
				r.unseen_for = 30.0
			else:
				r.apply_state(r.global_position, 0.0, "", "demon")
		var ways: Array = await watching.call()
		same("he %s" % how, ways, 0.12, 0.04, 0.12, who)
		if not table:
			check(ways[0][-1].origin.y < ways[0][0].origin.y - 0.9, "(...and down it came)")
		await clear(them + low)
	# it lies across two of them, and one goes: nothing is under its middle, and the other still has an edge of it. Off it tips, or it stays
	tall = PropLib.height("crate")
	for how: Array in [["walks", -0.05, 80], ["slowly", -0.02, 150]]:
		var low := LANES.map(func(z): return _other_as("crate", Vector3(-10.6, 0, z)))
		var stay := LANES.map(func(z): return _other_as("crate", Vector3(-9.4, 0, z)))
		await frames(3)
		var them := [real("crate", Vector3(-10, tall + 0.003, LANES[0])), decoy("crate", Vector3(-10, tall, LANES[1]))]
		player.global_position = Vector3(-10, tall + 0.02, LANES[2])
		await hide_as("crate", Vector3(-10, tall, LANES[2]))
		them.append(player)
		them[1].global_position = Vector3(-10, tall + 0.02, LANES[1])   # (sent out there it lands in the gap between them)
		await frames(20)
		var watching := watch.bind(them, 420)
		_lead(low, how)
		same("one of two %s off" % how[0], await watching.call(), 0.12, 0.05, 0.12, who)
		await clear(them + low + stay)


func _lead(low: Array, how: Array) -> void:
	for i in how[2]:
		for r in low:
			if is_instance_valid(r):
				r.global_position.x += how[1]
				r.global_position.y = 0.6 * sin(PI * (i + 1.0) / how[2]) if how[0] == "hops" else 0.0
		await physics_frame


# ---------------------------------------------------------------- a decoy that walks into things (Dec 26: they stood like rocks, and whoever sent it out shoves them)

const WALKERS := ["whoever sent it out", "a decoy"]


# The player and a decoy walk the same way at the same moment, each into a thing of its own. What does that do, and how far do they get?
func _decoy_walks() -> void:
	print("\n%-38s | %-26s | %-26s" % (["walking into it"] + WALKERS))
	player.unpossess()
	player.global_position = Vector3(16, 0.02, 16)
	for w: String in ["crate", "barrel", "books", ""]:
		for t: String in ["crate", "barrel", "books", "pumpkin", "restaurant/oven"]:
			if w != "":
				await hide_as(w, Vector3(-14, 0, LANES[2]), -PI / 2.0)
			else:
				if player.possessed_type != "":
					player.unpossess()   # (he leaves a shell, for a while: not in this lane)
				player.global_position = Vector3(-14, 0.02, LANES[2])
			var m := decoy(w, Vector3(-14, 0, LANES[1]))
			m.rotation.y = -PI / 2.0   # (the way it will walk, as he: it turns that way by itself, and would run into it with another corner)
			var things := [real(t, Vector3(-11.5, 0, LANES[2])), real(t, Vector3(-11.5, 0, LANES[1]))]
			await frames(20)
			var from := [player.global_position, m.global_position]
			var watching := watch.bind(things, 300 if t in ["pumpkin", "barrel"] else 200)
			player.test_input = {"dir": Vector2(1, 0)}
			m.walk_to(Vector3(30, 0, LANES[1]))
			create_timer(0.75, true, true).timeout.connect(func():
				player.test_input = {}
				m.stop()
				m._fidget_timer = INF)
			var ways: Array = await watching.call()
			var got := [player.global_position.x - from[0].x, m.global_position.x - from[1].x]
			print("  (he gets %.2f m on, it %.2f)" % got)
			if not table:
				# (or further: on top of books that slide off under both, he slips off their edge by himself, tipping.gd, and it doesn't)
				check(got[1] > got[0] - 0.35 and (t == "books" or got[1] < got[0] + 0.35), "%s walks into a %s: a decoy gets as far as he does (%.2f m, he %.2f)" % [w if w != "" else "their own body", t, got[1], got[0]])
			same("%s walks into a %s" % [w if w != "" else "their own body", t], ways, 0.2, 0.2, 0.2, WALKERS)
			await clear(things + [m])
	# ...and what it walks into may be somebody who looks like that: a practice bot, or whoever sent it out
	for t: String in ["crate", "books"]:
		var went := []
		for who in 3:
			var them := [real(t, Vector3(-11.5, 0, LANES[1])) if who == 0 else bot(t, Vector3(-11.5, 0, LANES[1])) if who == 1 else player]
			if who == 2:
				await hide_as(t, Vector3(-11.5, 0, LANES[1]))
			var m := decoy("crate", Vector3(-14, 0, LANES[1]))
			await frames(20)
			var watching := watch.bind(them, 200)
			m.walk_to(Vector3(30, 0, LANES[1]))
			create_timer(0.6, true, true).timeout.connect(func():
				m.stop()
				m._fidget_timer = INF)
			went.append((await watching.call())[0])
			await clear(them + [m])
			player.global_position = Vector3(16, 0.02, 16)
			await frames(3)
		same("a decoy walks into a %s" % t, went, 0.2, 0.2, 0.2)
	player.unpossess()


# ---------------------------------------------------------------- low things, and whoever is on them (Dec 30)
# A decoy steps up onto what is low, and shoves it. It came down on the demon's own body, slimmer than the prop as they go with a shove, and touching
# that (by chance: how high it came, to a tenth of a mm) it held them against the floor. They stayed where the real one slides on for meters.

const LOW := ["books", "weapon_sword", "pie_cherry", "fruit_banana_scale", "flour_sack"]
const COMES_AT := [0.0, 0.0003, 0.002, 0.004]   # m over the floor: old code held most of them at three of these

func _low_ones() -> void:
	print("\n%-38s | %-26s | %-26s | %-26s" % (["a decoy walks over it, coming so high"] + WHO))
	player.unpossess()
	for t: String in LOW:
		for y: float in COMES_AT:
			var went := []
			for who in 3:
				var at := Vector3(-11.5, 0, LANES[1])
				player.global_position = Vector3(16, 0.02, 16)
				var it: Node3D = real(t, at) if who == 0 else bot(t, at) if who == 1 else player
				if who == 2:
					await hide_as(t, at)
				var m := decoy("crate", at + Vector3.LEFT * (PropLib.dims(t).x * 0.5 + 1.6))
				await frames(12)
				m.global_position.y = y
				m.bumped.connect(func(thing: Node, _push: Vector3): m._bump_ready[thing] = INF)   # (once: when it may again goes by the clock, and this runs faster)
				var watching := watch.bind([it], 130)
				m.walk_to(Vector3(30, 0, LANES[1]))
				_in_steps(20, func():
					m.stop()
					m._fidget_timer = INF)
				went.append((await watching.call())[0])
				await clear([it, m])
			same("%s, %.1f mm" % [t, y * 1000.0], went, 0.1, 0.03, 0.1)
			if not table:
				check(went[0][0].origin.distance_to(went[0][-1].origin) > 0.1, "...and the real one did go (%.2f m)" % went[0][0].origin.distance_to(went[0][-1].origin))
	# one it can stand on, it stands on: it sank 10 cm into a demon (who had been shoved before, or was just now). And one that rocks lifts it
	for how: Array in [["flour_sack", false], ["flour_sack", true], ["weapon_shield_round", false]]:
		var t: String = how[0]
		var before: bool = how[1]
		var highest := []
		for who in 2:
			var at := Vector3(-11.5, 0, LANES[1])
			player.global_position = Vector3(16, 0.02, 16)
			var it: Node3D = real(t, at) if who == 0 else player
			if who == 1:
				await hide_as(t, at)
			if before:
				main.bump(it, Vector3(0.5, 0, 0), null)
				await frames(60)
			var m := decoy("crate", at + Vector3.LEFT * 2.0)
			await frames(12)
			m.walk_to(at + Vector3.LEFT * 0.2)
			highest.append(0.0)
			for i in 60:
				await physics_frame
				highest[who] = maxf(highest[who], m.global_position.y)
			await clear([it, m])
		if not table:
			check(highest.min() > PropLib.height(t) - 0.01 and absf(highest[0] - highest[1]) < 0.03,
					"a decoy gets up on a %s, not into it%s (%.2f m; on a real one %.2f)" % [t, ", shoved before" if before else "", highest[1], highest[0]])
	# somebody else (on this screen a body that is put where the line last said) stands on them, or in them, as the shove comes
	for t: String in ["books", "band_violin"]:
		var h := PropLib.height(t)
		for y: float in [0.0, h * 0.5 + 0.0003, h + 0.0003]:
			var went := []
			for who in 3:
				var at := Vector3(-11.5, 0, LANES[1])
				player.global_position = Vector3(16, 0.02, 16)
				var it: Node3D = real(t, at) if who == 0 else player if who == 1 else decoy(t, at)
				if who == 1:
					await hide_as(t, at)
				await frames(12)
				var on := _other_as("crate", Vector3(-11.7, y, LANES[1]))
				on.global_position = Vector3(-11.7, y, LANES[1])
				var watching := watch.bind([it], 110)
				main.bump(it, Vector3(4.4, 0, 0), null)
				_in_steps(25, on.queue_free)
				went.append((await watching.call())[0])
				await clear([it])
			same("a %s shoved with somebody on it, %.0f mm up" % [t, y * 1000.0], went, 0.1, 0.03, 0.1, ["a real prop", "a player", "a decoy"])
	player.unpossess()


func _in_steps(n: int, then: Callable) -> void:
	await frames(n)
	then.call()


# ---------------------------------------------------------------- a heavy thing slides into another: that goes as far, whoever the heavy one is (Dec 26)

const FOUR := WHO + ["a decoy"]


func _passed_on() -> void:
	print("\n%-38s | %-26s | %-26s | %-26s | %-26s" % (["an angel runs into a heavy one"] + FOUR))
	var angel := Angel.new()
	root.add_child(angel)
	for how: Array in [[1.0, 8.3], [1.0, 10.0], [2.0, 8.3], [3.0, 8.3]]:   # ("Prop shoves" of the Custom rules, how fast)
		GameRules.current = GameRules.clean({"knock": how[0]})
		var v: float = how[1]
		for h: String in ["restaurant/oven", "restaurant/fridge_B", "crate"]:
			for t: String in ["crate", "barrel", "pumpkin"]:
				var x: float = -10.0 + PropLib.dims(h).x * 0.5 + PropLib.dims(t).x * 0.5 + 0.03
				var them := await targets(h, -10.0)
				var next := LANES.map(func(z): return real(t, Vector3(x, 0, z)))
				var ways := await _shoved_on(them, next, v, angel)
				player.global_position = Vector3(16, 0.02, 16)
				them = [decoy(h, Vector3(-10, 0, LANES[1]))]   # (it is the player's own: they go first, then it)
				ways += await _shoved_on(them, [real(t, Vector3(x, 0, LANES[1]))], v, angel)
				# (Jan 1: a fridge comes to lean on the barrel it knocked over, and rolls off that again for 2.4 s as prop_settle.gd works it out for each.
				# All four set off from the same place to the hair, and the last digits make up to 20 cm of it in the end)
				var rolls_off: bool = h == "restaurant/fridge_B" and t == "barrel"
				same("a %s at %.1f, shoves x %.0f" % [h.get_file(), v, how[0]], ways.map(func(w): return w[0]), 0.3 if rolls_off else 0.12, 0.3 if rolls_off else 0.05, 0.6 if rolls_off else 0.12, FOUR)
				same("...into a %s, which goes" % t, ways.map(func(w): return w[1]), 0.12, 0.05, 0.12, FOUR)
	GameRules.current = GameRules.clean({})
	angel.queue_free()


# [[its way, that of what it slides into], ...]
func _shoved_on(them: Array, next: Array, v: float, by: Node) -> Array:
	await frames(10)
	var watching := watch.bind(them + next, 300)
	for n in them:
		main.bump(n, Vector3(v, 0, 0), by)
	var w: Array = await watching.call()
	await clear(them + next)
	return range(them.size()).map(func(i: int) -> Array: return [w[i], w[them.size() + i]])


# How long a blast in the middle of 300 props takes, a step (ms): the first, the worst of the rest, and on the whole.
# ---------------------------------------------------------------- shoved off an edge with another prop at its foot (Dec 27)
# One tips over onto the other. A demon sank into it as soon as the shove was spent, where the real one lies on top; or lay balanced with
# his middle past it, where the real one goes on down a moment later; or slid off an edge of the map's that still had the real one by 2 cm.

const EDGES := [[-12.0, 0.9], [-1.0, 0.45], [10.0, 1.5]]   # [x, how high]: a block 4 m deep up to there
const OFF_AN_EDGE := [   # [which edge, who is shoved, what is at the foot, how far in from the edge, the gap to it, how far aside it is, another behind it (0: none), the push (, another push 121 steps later: it is still tipping off then)]
	[0, "barrel", "barrel", 0.235, 0.476, 0.134, 0.0, Vector3(6.9, 0, 0.38)],
	[0, "barrel", "barrel", 0.605, 0.009, 0.267, 0.97, Vector3(7.23, 0, 0)],
	[0, "crate", "barrel", 0.293, 0.497, 0.009, 0.0, Vector3(8.48, 0, 0.36)],
	[0, "crate", "crate", 0.324, 0.419, -0.261, 0.0, Vector3(9.66, 0, -1.1)],
	[2, "crate", "crate", 0.324, 0.419, -0.261, 0.0, Vector3(9.66, 0, -1.1)],
	[2, "crate", "barrel", 0.454, 0.026, -0.268, 0.0, Vector3(7.5, 0, -0.29)],
	[1, "crate", "barrel", 0.377, 0.103, 0.088, 0.0, Vector3(9.36, 0, 1.12)],
	[1, "crate", "crate", 0.605, 0.086, -0.138, 1.2, Vector3(9.92, 0, -0.29)],
	[1, "books", "crate", 0.476, 0.425, -0.272, 0.0, Vector3(5.1423, 0, 0.1957)],   # (off the crate and back up onto the ledge)
	[0, "barrel", "barrel", 0.438, 0.121, -0.388, 1.2, Vector3(8.9018, 0, -0.9151), Vector3(2.8, 0, -2.9)],
]

func _off_an_edge() -> void:
	head("shoved off an edge")
	var z := LANES + [6.0]
	var blocks := []
	for e: Array in EDGES:
		for o: float in z:
			blocks.append(block(Vector3(e[0] - 2.0, e[1] * 0.5, o), Vector3(4.0, e[1], 4.0)))
	await start({"size": 40, "pieces": blocks})
	others_off = 0.0
	for c: Array in OFF_AN_EDGE:
		var m: String = c[1]
		var t: String = c[2]
		var x: float = EDGES[c[0]][0]
		var foot_at := Vector3(x + float(c[4]) + PropLib.half_width(t), 0, c[5])
		var low := z.map(func(o): return real(t, foot_at + Vector3(0, 0, o)))
		if c[6] > 0.0:
			low += z.map(func(o): return real(t, foot_at + Vector3(c[6], 0, o - float(c[5]) * 0.5)))
		await frames(2)
		var at := Vector3(x - float(c[3]), EDGES[c[0]][1], 0)
		var them := [real(m, at + Vector3(0, 0, z[0])), bot(m, at + Vector3(0, 0, z[1]))]
		player.global_position = at + Vector3(0, 0.02, z[2])
		await frames(3)
		await hide_as(m, at + Vector3(0, 0, z[2]))
		them.append(player)
		them.append(decoy(m, at + Vector3(0, 0, z[3])))
		await frames(20)
		# (the way down is worked out in slices of real time, for each by himself: the busier the PC, the further apart they set off, and the second
		# shove met each at another point of it. Here it is worked out at once, and all four set off within a few steps)
		main.settle_share = 1.0 if c.size() < 9 else 50.0
		var watching := watch.bind(them, 240 if c.size() < 9 else 121)
		for n: Node3D in them:
			main.bump(n, c[7], null)
		same("%s off %.2f m, onto a %s" % [m, EDGES[c[0]][1], t], await watching.call(), 0.12, 0.04 if c.size() < 9 else 0.12, 0.12 if c.size() < 9 else 0.2, WHO + ["a decoy"])
		if c.size() > 8:   # (a barrel tips off a barrel as prop_settle.gd works it out for each: a hair apart to begin with, some cm on the way)
			for n: Node3D in them:
				main.bump(n, c[8], null)
			same("...and shoved again on its way down", await watch(them, 240), 0.12, 0.12, 0.2, WHO + ["a decoy"])
		main.settle_share = 1.0
		await clear(them + low)
	if not table:
		check(others_off < 0.002, "...and everybody else is shown each of these just as he sees himself (at most %.4f off)" % others_off)
	await _low_edges(z)
	await start({"size": 40, "pieces": []})


# Ground steeper than a player can stand on (50 degrees). The real prop, a practice bot and a player stopped on it, 0.2 to 0.7 m down, and their decoy
# went on to the bottom, 3 m below (Dec 27). Now all go down it, and come to rest at the same place.
const BANK := 3.0             # m high
const DOWN_A_BANK := [        # [degrees, [[what, m from its top edge (or, past its foot: +), the shove, m/s, near() on the way], ...]]
	[54.0, [["crate", -0.7, Vector3(3.8, 0, 0), 0.12], ["barrel", -0.7, Vector3(3.4, 0, 0.5), 0.12], ["pumpkin", -0.7, Vector3(3.4, 0, 0), 0.12], ["books", -0.7, Vector3(4.4, 0, 0), 0.12],
			["barrel", -0.7, Vector3(2, 4.5, 0), 0.12], ["crate", 1.2, Vector3(-5, 0, 0), 0.12], ["pumpkin", 1.2, Vector3(-5, 0, 0), 0.12]]],
	[50.5, [["crate", -0.7, Vector3(3.8, 0, 0), 0.12], ["barrel", -0.7, Vector3(5, 0, 0), 0.12], ["pumpkin", -0.7, Vector3(2.6, 0, 0), 0.12], ["crate", 1.2, Vector3(-5, 0, 0), 0.12]]],
	# (one it stands on: a ball of theirs rolls a little higher on it than the real one, which goes by its middle. They end at the same place)
	[49.5, [["crate", -0.7, Vector3(3.8, 0, 0), 0.12], ["barrel", -0.7, Vector3(5, 0, 0), 0.12], ["pumpkin", -0.7, Vector3(3, 0, 0), 0.25], ["books", -0.7, Vector3(3.8, 0, 0), 0.12]]]]

func _down_a_bank() -> void:
	var z := LANES + [6.0]
	others_off = 0.0
	for b: Array in DOWN_A_BANK:
		head("onto a bank of %.1f degrees" % b[0])
		var a := deg_to_rad(b[0])
		var down := Vector3(cos(a), -sin(a), 0)
		var blocks := []
		for o: float in z:
			var mid := Vector3(0, BANK, o) + down * (BANK / sin(a) + 1.0) * 0.5 - Vector3(sin(a), cos(a), 0) * 0.5
			blocks.append(block(Vector3(-4, BANK * 0.5, o), Vector3(8, BANK, 4)))
			blocks.append({"type": "block", "pos": [mid.x, mid.y, mid.z], "size": [BANK / sin(a) + 1.0, 1.0, 4.0], "rot": [0, 0, -float(b[0])]})
		await start({"size": 60, "pieces": blocks})
		for c: Array in b[1]:
			var m: String = c[0]
			var at := Vector3(c[1], BANK, 0) if c[1] < 0.0 else Vector3(BANK / tan(a) + float(c[1]), 0, 0)
			var them := [real(m, at + Vector3(0, 0, z[0])), bot(m, at + Vector3(0, 0, z[1]))]
			player.global_position = at + Vector3(0, 0.02, z[2])
			await frames(3)
			await hide_as(m, at + Vector3(0, 0, z[2]))
			them.append(player)
			them.append(decoy(m, at + Vector3(0, 0, z[3])))
			await frames(20)
			var watching := watch.bind(them, 320)
			for n: Node3D in them:
				main.bump(n, (c[2] as Vector3) * PropLib.shove_mass(m), null)
			var ways: Array = await watching.call()
			same("%s at %.1f, %.1f m/s" % [m, c[1], (c[2] as Vector3).length()], ways, c[3], 0.04, 0.12, WHO + ["a decoy"])
			var low: float = ways[0][-1].origin.y
			if not table and b[0] > 50.0:
				check(low < 0.6 and ways[0][-1].origin.x > BANK / tan(a), "...and the real one isn't left on it (its middle %.2f m up, %.2f m past its foot)" % [low, ways[0][-1].origin.x - BANK / tan(a)])
			await clear(them)
	if not table:
		check(others_off < 0.002, "...and everybody else is shown each of these just as he sees himself (at most %.4f off)" % others_off)
	await start({"size": 40, "pieces": []})


# Thrown at a ledge with a steep slant right behind it, as many a cornice has (Dec 27): some stay up there, some come off the slant and go over the edge, and
# all who look alike do the same. (What comes straight down on one that is too narrow to lie there clear of the slant stays as well: test_eaves.gd.)
func _on_a_ledge() -> void:
	var z := LANES + [6.0]
	const UP := 1.5
	for b: Array in [[69.0, 0.2, [["books", -2.4, 0.0, true], ["books", -1.8, 1.5, false], ["crate", -2.1, 1.5, false],
				["books", 0.0, 1.0, true, 0.05], ["books", 0.0, 0.3, true, 0.08], ["books", 0.0, 1.0, true, 0.12], ["books", 0.0, 0.3, true, 0.16]]],
			[65.0, 0.35, [["books", -2.1, 1.5, true], ["books", -3.3, 1.5, false], ["crate", -3.0, 0.0, false],
				["books", 0.0, 1.0, true, 0.05], ["books", 0.0, 0.3, true, 0.16]]]]:   # (how steep, how deep the ledge is)
		head("at a ledge of %.2f m" % b[1])
		var a := deg_to_rad(b[0])
		var blocks := []
		for o: float in z:
			var mid := Vector3(-b[1], UP, o) + Vector3(-cos(a), sin(a), 0) * 0.75 - Vector3(sin(a), cos(a), 0) * 0.5
			blocks.append(block(Vector3(-4, UP * 0.5, o), Vector3(8, UP, 4)))
			blocks.append({"type": "block", "pos": [mid.x, mid.y, mid.z], "size": [1.5, 1.0, 4.0], "rot": [0, 0, -float(b[0])]})
		await start({"size": 60, "pieces": blocks})
		for c: Array in b[2]:   # (what, how fast at it, how fast up, does it stay there? straight down: how far from the slant)
			var m: String = c[0]
			player.global_position = Vector3(6, 0.02, z[2])
			await frames(3)
			await hide_as(m, Vector3(6, 0, z[2]))
			var them := [real(m, Vector3(6, 0, z[0])), bot(m, Vector3(6, 0, z[1])), player, decoy(m, Vector3(6, 0, z[3]))]
			await frames(20)
			for w in 4:   # (in the air before it, all at once)
				them[w].global_position = Vector3(c[4] - b[1] if c.size() > 4 else 0.75, UP + 0.45, z[w])
			var watching := watch.bind(them, 260)
			for n: Node3D in them:
				main.bump(n, Vector3(c[1], c[2], 0) * PropLib.shove_mass(m), null)
			var ways: Array = await watching.call()
			same("%s at %.1f, %.1f m/s%s" % [m, -c[1], c[2], ", %.2f m from the slant" % c[4] if c.size() > 4 else ""], ways, 0.12, 0.04, 0.12, WHO + ["a decoy"])
			if not table:
				var end: Transform3D = ways[0][-1]
				check((end.origin.y > UP) == c[3], "...and the real one %s (its middle %.2f m above the ledge, %.2f m from the slant's foot)" % ["stays up there" if c[3] else "goes over the edge", end.origin.y - UP, end.origin.x + b[1]])
			await clear(them)
	await start({"size": 40, "pieces": []})


# Slowly over a low edge: at no step is anybody at another height than the real one. (same() lets one step pass.)
func _low_edges(z: Array) -> void:
	for tall: float in [0.06, 0.1, 0.145, 0.25]:
		await start({"size": 40, "pieces": z.map(func(o): return block(Vector3(-2.0, tall * 0.5, o), Vector3(4.0, tall, 4.0)))})
		for m: String in ["crate", "barrel", "books"]:
			var at := Vector3(-PropLib.half_width(m) * 0.5, tall, 0)
			var them := [real(m, at + Vector3(0, 0, z[0])), bot(m, at + Vector3(0, 0, z[1]))]
			player.global_position = at + Vector3(0, 0.02, z[2])
			await frames(3)
			await hide_as(m, at + Vector3(0, 0, z[2]))
			them.append(player)
			them.append(decoy(m, at + Vector3(0, 0, z[3])))
			await frames(20)
			for n: Node3D in them:
				main.bump(n, Vector3(2.0, 0, 0.3), null)
			var most := [0.0, 0.0, 0.0, 0.0]
			for i in 150:
				await physics_frame
				for w in 4:
					most[w] = maxf(most[w], absf(drawn(them[w]).origin.y - drawn(them[0]).origin.y))
			check(most.max() < 0.03, "a %s slowly over an edge of %.1f cm: at every step as high as the real one (a bot, a player, a decoy at most %.0f, %.0f, %.0f mm off)" % [m, tall * 100.0, most[1] * 1000.0, most[2] * 1000.0, most[3] * 1000.0])
			await clear(them)


# ---------------------------------------------------------------- a decoy with its middle past an edge (Dec 27: it stayed up there, whoever sent it out slips off)

func _past_an_edge() -> void:
	print("\n%-38s | %-26s | %-26s" % (["the middle past an edge"] + WALKERS))
	for tall: float in [0.4, 0.9]:
		await start({"size": 40, "pieces": [LANES[1], LANES[2]].map(func(o): return block(Vector3(-2.0, tall * 0.5, o), Vector3(4.0, tall, 4.0)))})
		for t: String in ["crate", "barrel", "books", "pumpkin", "lamp", "restaurant/oven"]:
			for past: float in [0.3, 0.6]:   # (of half its width)
				await hide_as(t, Vector3(-1.5, tall, LANES[2]))
				var m := decoy(t, Vector3(-1.5, tall, LANES[1]))
				await frames(10)
				var x := PropLib.half_width(t) * past
				player.global_position = Vector3(x, tall, LANES[2])
				m.global_position = Vector3(x, tall, LANES[1])
				var ways: Array = await watch([player, m], 120)
				same("a %s, %.0f%% past an edge of %.1f m" % [t, past * 100.0, tall], ways, 0.12, 0.04 if t != "pumpkin" else 0.06, 0.12 if t != "pumpkin" else 4.0, WALKERS)   # (how a ball is turned as it lies: any way)
				if not table:
					check(ways[1][-1].origin.y < ways[1][0].origin.y - tall * 0.5, "...and down it goes (%.2f m)" % (ways[1][-1].origin.y - ways[1][0].origin.y))
				await clear([m])
	# each walks there, and stops with its middle just past it
	for t: String in ["crate", "barrel", "restaurant/oven", "books"]:
		await hide_as(t, Vector3(-3.0, 0.9, LANES[2]), -PI / 2.0)
		var m := decoy(t, Vector3(-3.0, 0.9, LANES[1]))
		m.rotation.y = -PI / 2.0
		await frames(10)
		player.test_input = {"dir": Vector2(1, 0)}
		m.walk_to(Vector3(30, 0, LANES[1]))
		var stops: float = PropLib.half_width(t) * 0.5 - pow(PropLib.speed(t), 2.0) / 70.0
		var them := [player, m]
		var ways := them.map(func(n): return [drawn(n)])
		for i in 160:
			await physics_frame
			if player.global_position.x > stops:
				player.test_input = {}
			if m._has_target and m.global_position.x > stops:
				m.stop()
				m._fidget_timer = INF
			for j in 2:
				ways[j].append(drawn(them[j]))
		same("a %s walks to the edge and stops" % t, ways, 0.15, 0.08, 0.15, WALKERS)
		if not table:
			check(ways[1][-1].origin.y < ways[1][0].origin.y - 0.45, "...and down it goes (%.2f m)" % (ways[1][-1].origin.y - ways[1][0].origin.y))
		await clear([m])
	# fairly on it, however near the edge: neither stirs
	await hide_as("crate", Vector3(-0.1, 0.9, LANES[2]))
	var m := decoy("crate", Vector3(-0.1, 0.9, LANES[1]))
	await frames(10)
	var stays: Array = await watch([player, m], 90)
	if not table:
		check(stays.all(func(w): return w[-1].origin.distance_to(w[0].origin) < 0.002 and w[-1].basis.is_equal_approx(w[0].basis)), "with its middle 10 cm inside the edge it stays as it stands, and so does whoever sent it out")
	await clear([m])
	player.unpossess()
	await start({"size": 40, "pieces": []})


# ---------------------------------------------------------------- a decoy walks as fast, and jumps as high, as whoever sent it out (Dec 27: the Custom rules and the help for the team behind were not for it)

const TeamLean = preload("res://scripts/team_lean.gd")

func _by_the_rules() -> void:
	print("\n%-38s | %-26s | %-26s" % (["by the Custom rules"] + WALKERS))
	player.global_position = Vector3(16, 0.02, 16)
	for how: Array in [["", {}, false], ["demons half as fast", {"demon_speed": 0.5}, false], ["demons x1.8", {"demon_speed": 1.8}, false], ["Fleet Feet", {}, true]]:
		GameRules.current = GameRules.clean(how[1])
		for t: String in ["", "crate", "barrel"]:
			if t != "":
				await hide_as(t, Vector3(-14, 0, LANES[2]), -PI / 2.0)
			else:
				if player.possessed_type != "":
					player.unpossess()
				player.global_position = Vector3(-14, 0.02, LANES[2])
			var m := decoy(t, Vector3(-14, 0, LANES[1]))
			m.rotation.y = -PI / 2.0
			m._hop_timer = INF
			var things := [real("crate", Vector3(-4, 0, LANES[2])), real("crate", Vector3(-4, 0, LANES[1]))]
			await frames(20)
			var was := [TeamLean.helped, TeamLean.helps]
			var them := [player, m]
			var gives := [0.0, 0.0]   # (how hard each shoves the crate, the first time)
			var heard := []
			for j in 2:
				heard.append(func(_thing: Node, push: Vector3) -> void: gives[j] = push.length() if gives[j] == 0.0 else gives[j])
				them[j].bumped.connect(heard[j])
			player.pivot.rotation.y = 0.0   # (hiding turned his view)
			player.test_input = {"dir": Vector2(1, 0)}
			m.walk_to(Vector3(30, 0, LANES[1]))
			var speeds := []
			for i in 260:
				await physics_frame
				if how[2]:   # (each step: the game works it out afresh)
					TeamLean.helped = "demon"
					TeamLean.helps = ["speed"]
				if i == 36:
					speeds = them.map(func(n): return Vector2(n.velocity.x, n.velocity.z).length())
				if gives[0] > 0.0 and gives[1] > 0.0:
					break
			player.test_input = {}
			player.bumped.disconnect(heard[0])
			var what := "%s%s" % [t if t != "" else "their own body", ", " + how[0] if how[0] != "" else ""]
			print("%-38s | %5.2f m/s, shoves %5.2f   | %5.2f m/s, shoves %5.2f" % [what, speeds[0], gives[0], speeds[1], gives[1]])
			if how[2] and not table:
				check(speeds[0] > PropLib.speed(t) * 1.02, "%s: it does make them faster (%.2f m/s)" % [what, speeds[0]])
			if not table:
				check(absf(speeds[0] - speeds[1]) < 0.05 and gives[0] > 0.0 and absf(gives[0] - gives[1]) < 0.05, "%s: a decoy walks at %.2f m/s, he at %.2f, and each shoves a crate as hard (%.2f, he %.2f)" % [what, speeds[1], speeds[0], gives[1], gives[0]])
			TeamLean.helped = was[0]
			TeamLean.helps = was[1]
			await clear(things + [m])
	for rule: float in [1.0, 2.0]:
		GameRules.current = GameRules.clean({"demon_jump": rule})
		player.unpossess()
		player.global_position = Vector3(-14, 0.02, LANES[2])
		var m := decoy("", Vector3(-14, 0, LANES[1]))
		await frames(20)
		player.queue_jump()
		m.jump()
		var high := [0.0, 0.0]
		for i in 90:
			await physics_frame
			high = [maxf(high[0], player.global_position.y), maxf(high[1], m.global_position.y)]
		if not table:
			check(high[0] > 0.5 and absf(high[0] - high[1]) < 0.06, "jumps x%.0f: a decoy gets %.2f m up, he %.2f" % [rule, high[1], high[0]])
		await clear([m])
	GameRules.current = GameRules.clean({})


func _cost() -> void:
	for many: int in [100, 300]:
		var them := []
		for i in many:
			var a := i * 2.399963
			var r := 0.62 * sqrt(i + 1.0)
			them.append(real(KINDS[i % 4], Vector3(cos(a) * r, 0, sin(a) * r)))
		for i in 10:
			them.append(bot(KINDS[i % 4], Vector3(-15 + i, 0, 16)))
		await frames(30)
		for go in 3:
			var took := []
			var was := Time.get_ticks_usec()
			main._blast_props(Vector3(go * 0.5, 0, 0), 6.0, 9.0)
			took.append((Time.get_ticks_usec() - was) / 1000.0)
			for i in 240:
				was = Time.get_ticks_usec()
				await physics_frame
				took.append((Time.get_ticks_usec() - was) / 1000.0)
			var sorted := took.slice(1)
			sorted.sort()
			var all := 0.0
			for t in sorted:
				all += t
			print("%d props, blast %d: the blast itself %.1f ms; a step %.2f on the whole, %.2f in the middle, 95 of 100 under %.2f, worst %.2f" % [many, go + 1, took[0], all / sorted.size(),
					sorted[sorted.size() / 2], sorted[int(sorted.size() * 0.95)], sorted[-1]])
		await clear(them)
