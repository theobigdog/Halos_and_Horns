# A prop that is knocked about meets a disguised demon just as it meets the real prop (Dec 26: it slid and fell right
# through a disguise, and came to rest on a real one, so a crate knocked onto a barrel told whether it was somebody).
# Two of the same side by side, the target a real prop, a practice bot disguised as one or a player disguised as one:
#   1. shoved into it, 2. dropped on it, 3. lying on it as it is shoved away, taken over by a demon, or walks off.
#   godot --headless --fixed-fps 60 -s res://tests/test_prop_tell.gd        (-- --table: only the numbers, no checks)
# On other screens: tests/test_prop_tell_net.sh.
extends "res://tests/test_shoves.gd"

const KINDS := ["crate", "barrel", "books", "pumpkin"]
const LANES := [-12.0, 0.0, 12.0]    # (a real prop, a practice bot, a player)

var table := false


func _run() -> void:
	table = "--table" in OS.get_cmdline_user_args()
	await frames(5)
	await start({"size": 40, "pieces": []})
	await _into_it()
	await _onto_it()
	await _off_it()
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


# The target in each lane: [real, bot, player].
func targets(t: String, x: float, turn := 0.0) -> Array:
	var out := [real(t, Vector3(x, 0, LANES[0]), turn), bot(t, Vector3(x, 0, LANES[1]), turn)]
	await hide_as(t, Vector3(x, 0, LANES[2]), turn)
	out.append(player)
	return out


func say(what: String, ways: Array) -> void:
	print("%-34s | %s" % [what, " | ".join(ways.map(func(w): return "%5.2f m on, %5.2f up" % [w[-1].origin.x - w[0].origin.x, w[-1].origin.y - w[0].origin.y]))])


func _into_it() -> void:
	print("\n%-34s | %-22s | %-22s | %-22s" % ["shoved into it", "real prop", "practice bot", "disguised player"])
	for m: String in KINDS:
		for t: String in KINDS:
			var them := await targets(t, -10.0)
			var x: float = -10.0 - PropLib.half_width(t) - PropLib.half_width(m) - 0.5
			var movers := LANES.map(func(z): return real(m, Vector3(x, 0, z)))
			await frames(2)
			var watching := watch.bind(movers + them, 240)
			for r in movers:
				main.knock_prop(r.get_meta("prop_index"), Vector3(6.0, 0, 0) * PropLib.shove_mass(m))
			var ways: Array = await watching.call()
			say("%s into a %s" % [m, t], ways.slice(0, 3))
			say("...the %s" % t, ways.slice(3))
			await clear(movers + them)


func _onto_it() -> void:
	print("\n%-34s | %-22s | %-22s | %-22s" % ["dropped on it", "real prop", "practice bot", "disguised player"])
	for m: String in KINDS:
		for t: String in KINDS:
			var them := await targets(t, -10.0)
			var movers := LANES.map(func(z): return real(m, Vector3(-10.0, PropLib.height(t) + 0.6, z)))
			await frames(2)
			var watching := watch.bind(movers + them, 240)
			for r in movers:
				main.knock_prop(r.get_meta("prop_index"), Vector3.ZERO)
			var ways: Array = await watching.call()
			say("%s onto a %s" % [m, t], ways.slice(0, 3))
			await clear(movers + them)


func _off_it() -> void:
	print("\n%-34s | %-22s | %-22s | %-22s" % ["lying on it as it goes", "real prop", "practice bot", "disguised player"])
	for m: String in ["crate", "books"]:
		for t: String in ["crate", "barrel"]:
			for how: String in ["shoved", "blast"]:
				var them := await targets(t, -10.0)
				var movers := LANES.map(func(z): return real(m, Vector3(-10.0, PropLib.height(t) + 0.01, z)))
				await frames(2)
				for r in movers:
					main.knock_prop(r.get_meta("prop_index"), Vector3.ZERO)
				await frames(60)
				var watching := watch.bind(movers + them, 300)
				for i in 3:
					if how == "shoved":
						main.bump(them[i], Vector3(9.0, 0, 0), null)
					else:
						main._blast_props(Vector3(-11.2, 0, LANES[i]), 4.5, 9.0)
				var ways: Array = await watching.call()
				say("%s on a %s that is %s" % [m, t, how], ways.slice(0, 3))
				say("...the %s" % t, ways.slice(3))
				await clear(movers + them)
	# taken away for good, as a demon possesses it
	var r := real("barrel", Vector3(-10, 0, -12))
	var c := real("crate", Vector3(-10, PropLib.height("barrel"), -12))
	player.global_position = Vector3(-8, 0.02, -12)
	await frames(10)
	main._authority_possess(player, 0, r.get_meta("prop_index"))
	var way: Array = (await watch([c], 200))[0]
	print("crate on a barrel somebody possesses: %.2f up" % (way[-1].origin.y - way[0].origin.y))
	player.test_input = {"dir": Vector2(0, -1)}
	way = (await watch([c], 120))[0]
	player.test_input = {}
	print("...and walks off: %.2f up, player at %s" % [way[-1].origin.y - way[0].origin.y, player.global_position])
