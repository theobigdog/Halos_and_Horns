# A knocked instrument sounds as it goes, whoever it is (Dec 27). The word of the sound came at once, and somebody disguised was seen to go only
# when their own game had heard of the shove and we of them: a quarter of a second later, where a real one does both together. Now each screen
# keeps the sound till it sees them go (knock_heard.gd rings), which is at once where the shove sets them off there (shove_seen.gd). Listened to by the clock and side by side, as in tests/test_thuds.gd: a real one, a
# practice bot, a disguised player on their own screen, the host's, and two more, one of them on a bad line; the player's own line is slow.
#   godot --headless -s res://tests/test_jingle_seen.gd        (NOT with --fixed-fps. -- --only=violin,blast)
#   ... -- --at_once      the sound as it was, played when the word of it comes: this has to FAIL
extends "res://tests/test_thuds.gd"

const Works = preload("res://scripts/choir_works.gd")
const TOGETHER := 0.07      # s, and a picture: sooner or later than that isn't together

var at_once := "--at_once" in OS.get_cmdline_user_args()
var jingled := {}           # name -> [when, ...]
var known := {}             # a sound's voice -> true
var mine := []              # [[at which step, what the host said], ...]: to the player
var shoved_at := 0.0
var twins := {}             # a game -> the real one's number that lies beside them there
var twin_push := Vector3.ZERO


class AtOnce extends "res://scripts/net_game.gd":
	func knocked_there(_number: int, _at: Vector3, _take: int) -> bool:
		return false


func _new_game() -> Node:
	return AtOnce.new() if at_once else NetGame.new()


func _run() -> void:
	node_added.connect(func(n: Node) -> void:
		if n is AudioStreamPlayer3D:
			voices.append(n)
		elif n is MeshInstance3D and n.material_override != null and n.material_override == Effects._mat("billow"):
			dusty.append(n))
	ears = Ears.new()
	ears.what = _listen
	root.add_child(ears)
	await frames(5)
	await start({"size": 60, "random_props": 0, "pieces": LANES.values().map(func(z: float) -> Dictionary: return block(Vector3(WALL + 0.2, 1.0, z), Vector3(0.4, 2.0, 4.0)))})
	main.time_left = -1.0
	line = 9   # (150 ms)
	_net()
	var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("--only="))
	var asked := func(what: String) -> bool: return only.is_empty() or what in only[0].trim_prefix("--only=").split(",")
	for c: Array in [["violin", "band_violin", 5.2, false], ["tuba", "band_tuba", 8.3, false], ["harpsichord", "band_harpsichord", 8.3, false], ["harp", "choir_harp", 5.2, false],
			["nudge", "band_guitar", 0.6, false], ["faint", "band_harpsichord", 0.05, false], ["blast", "band_guitar", 0.0, false], ["decoy", "band_tuba", 5.2, true], ["decoys_blast", "band_guitar", 0.0, true]]:
		if asked.call(c[0]):
			sent_out = c[3]
			await _together("%s%s %s" % ["a decoy: " if c[3] else "", c[1], "blown up" if c[2] == 0.0 else "shoved at %.2f" % c[2]], c[1], Vector3(-4, 0, 0), c[2])
	sent_out = false
	for part: Array in [["wall", _against_a_wall.bind(5.2)], ["niche", _against_a_wall.bind(1.4, true)], ["again", _again], ["kick", _kicked], ["twin", _beside_a_real_one.bind(-4.0, "")], ["twin_wall", _beside_a_real_one.bind(WALL - PropLib.dims("band_violin").x * 0.5 - 0.003, " at a wall")]]:
		if asked.call(part[0]):
			await (part[1] as Callable).call()
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


func quiet() -> void:
	super()
	jingled = {}
	for name: String in LANES:
		jingled[name] = []


# (every screen's sounds are in its own lane)
func lane_of(at: Vector3) -> String:
	for name: String in LANES:
		if absf(at.z - LANES[name]) < 1.5:
			return name
	return ""


func _listen() -> void:
	super()
	for v: AudioStreamPlayer3D in voices:
		if known.has(v.get_instance_id()) or v.stream == null or v.stream == Knock._thud or not v.is_inside_tree():
			continue
		known[v.get_instance_id()] = true
		var name := lane_of(v.global_position)
		if jingled.has(name) and _knocks().has(v.stream):
			jingled[name].append(here())


var _streams := {}

func _knocks() -> Dictionary:
	if _streams.is_empty():
		for n in Works.SAYS.size():
			for k in Works.TAKES:
				_streams[Works.knock(n, k)] = true
	return _streams


func _mail() -> void:
	for m: Array in wire.sent:
		if m[0] == PLAYER and m[1] == "s_fx" and m[2][0] == "jingle" and lane_of(m[2][1][1]) == "the host's screen":
			mine.append([tick + 1 + line, m[2][1]])
	super()
	while not mine.is_empty() and mine[0][0] <= tick:
		var said: Array = mine.pop_front()[1]
		Works.jingle(main.fx_parent(), said[0], said[1] + Vector3(0, 0, MINE - HOSTS), said[2])


# A guest hears of a blast from the host, as of the sound (main.gd broadcast_fx: one word after the other).
func blast(at: Vector3) -> void:
	for name: String in ["a real prop", "a practice bot"]:
		main._blast_props(at + Vector3(0, 0, LANES[name]), 2.8, 11.2)
	_blast_in(host, at + Vector3(0, 0, LANES["the host's screen"]))
	for g: Array in games:
		g[5].append([here() + g[2], "fx", ["blast", [at + Vector3(0, 0, LANES[g[1]])]]])


func _blast_in(game: Node, at: Vector3) -> void:
	main.net = game
	main.mode = "online"
	main._blast_props(at, 2.8, 11.2)
	main.mode = "practice"
	main.net = null


# (as main.gd fx has it)
func _told_too(g: Array, what: String, args: Array, off: Vector3) -> void:
	if what == "blast":
		_blast_in(g[0], args[0])
		return
	if what != "jingle" or lane_of(args[1]) != "the host's screen":
		return   # (what is said of the real one's lane is nobody's here)
	if not g[0].knocked_there(args[0], args[1] + off, args[2]):
		Works.jingle(main.fx_parent(), args[0], args[1] + off, args[2])
	if twins.has(g[1]):
		main._knock_here(twins[g[1]], twin_push)   # (the next word is that the real one is knocked)


# How long the word of it takes to that screen.
func way_to(name: String) -> float:
	return {"their own screen": line / 60.0, "another screen": 0.06, "another on a bad line": 0.1}.get(name, 0.0)


# Heard as it is seen to go; as the word of it comes, if it isn't seen to go at all.
func _heard_together(what: String, go: int, but := []) -> bool:
	if longest > BUSY and go < GOES - 1:
		print("\n%s: once more (longest picture %.0f ms)" % [what, longest * 1000.0])
		return false
	print("\n%s (longest picture %.0f ms)" % [what, longest * 1000.0])
	for name: String in things:
		if name in but:
			continue
		var from := stirred(name)
		var goes := from > 0.0 and from < shoved_at + 1.0
		var due: float = from if goes else shoved_at + way_to(name)
		var said := ", ".join(jingled[name].map(func(t: float) -> String: return "%+.0f ms" % ((t - due) * 1000.0)))
		check(jingled[name].size() == 1 and absf(jingled[name][0] - due) < TOGETHER + longest,
				"%s, %s: heard once, %s (%s; %s)" % [what, name, "as it goes" if goes else "at once, as it doesn't go", said if said != "" else "silence", "seen to go after %.0f ms" % ((from - shoved_at) * 1000.0) if goes else "it stays"])
	return true


func _shove_all(speed: float, at: Vector3) -> void:
	shoved_at = here()
	if speed == 0.0:
		blast(at - Vector3(1.2, 0, 0))
	else:
		shove(Vector3(speed, 0, 0))


func _together(what: String, type: String, at: Vector3, speed: float) -> void:
	for go in GOES:
		await ready_up(type, at)
		_shove_all(speed, at)
		await create_timer(1.1).timeout
		var done := _heard_together(what, go)
		await put_away()
		if done:
			return


# Most harpsichords stand at a wall, or in a niche: shoved into it they only jolt.
func _against_a_wall(speed: float, niche := false) -> void:
	var deep: float = PropLib.dims("band_harpsichord").x
	var backs := []
	if niche:
		for z: float in LANES.values():
			var b := StaticBody3D.new()
			var c := CollisionShape3D.new()
			c.shape = BoxShape3D.new()
			c.shape.size = Vector3(0.4, 2.0, 4.0)
			b.add_child(c)
			main.add_child(b)
			b.global_position = Vector3(WALL - deep - 0.004 - 0.2, 1.0, z)
			backs.append(b)
		await frames(3)
	for go in GOES:
		await ready_up("band_harpsichord", Vector3(WALL - deep * 0.5 - 0.002, 0, 0))
		_shove_all(speed, Vector3.ZERO)
		await create_timer(1.1).timeout
		var done := _heard_together("a harpsichord %s" % ("nudged in the niche it stands in" if niche else "shoved into the wall it stands at"), go)
		await put_away()
		if done:
			break
	for b: Node in backs:
		b.queue_free()


# Shoved again while it still slides: that sounds as well, just as long after the first as with the real one.
func _again() -> void:
	for go in GOES:
		await ready_up("band_tuba", Vector3(-4, 0, 0))
		_shove_all(8.3, Vector3.ZERO)
		await create_timer(0.4).timeout
		shove(Vector3(8.3, 0, 0))
		await create_timer(1.2).timeout
		if longest > BUSY and go < GOES - 1:
			await put_away()
			continue
		print("\na tuba shoved twice (longest picture %.0f ms)" % (longest * 1000.0))
		var r: Array = jingled["a real prop"]
		for name: String in things:
			var j: Array = jingled[name]
			check(j.size() == 2 and r.size() == 2 and absf(j[0] - stirred(name)) < TOGETHER + longest and absf((j[1] - j[0]) - (r[1] - r[0])) < TOGETHER + 0.05 + longest,
					"a tuba shoved twice, %s: heard twice (%s after it was seen to go)" % [name, ", ".join(j.map(func(t: float) -> String: return "%.0f ms" % ((t - stirred(name)) * 1000.0)))])
		await put_away()
		return


# An angel's kick throws them by a word of its own (main.gd online_affected), and no shove is told of.
func _kicked() -> void:
	for go in GOES:
		await ready_up("band_tuba", Vector3(-4, 0, 0))
		shoved_at = here()
		main.net = host
		main._jingle_of(things["the host's screen"])
		main.net = null
		await frames(line)
		main.online_affected(player.global_position + Vector3(2.5, 0, 0), 0.0, 0.0, "")
		await create_timer(1.1).timeout
		var done := _heard_together("a tuba kicked by an angel", go, ["a real prop", "a practice bot"])
		player.skill_lock = 0.0
		await put_away()
		if done:
			return


# A real violin beside one who looks like it: the real one is knocked, and sounds at once.
func _beside_a_real_one(x: float, where: String) -> void:
	twin_push = Vector3(5.2, 0, 0)
	for go in GOES:
		await ready_up("band_violin", Vector3(x, 0, 0))
		var them := []
		for name: String in ["the host's screen", "another screen", "another on a bad line"]:
			them.append(real("band_violin", Vector3(x, 0, LANES[name] + 0.45)))
			twins[name] = them[-1].get_meta("prop_index")
		await frames(20)
		quiet()
		shoved_at = here()
		main.net = host
		main.knock_prop(twins["the host's screen"], twin_push)
		main.net = null
		await create_timer(1.1).timeout
		twins = {}
		var late := longest > BUSY and go < GOES - 1
		if not late:
			print("\na real violin beside a disguised one%s (longest picture %.0f ms)" % [where, longest * 1000.0])
			for name: String in ["the host's screen", "another screen", "another on a bad line"]:
				check(jingled[name].size() == 1 and absf(jingled[name][0] - shoved_at - way_to(name)) < TOGETHER + longest,
						"the real one of two%s is knocked, %s: heard at once (%s)" % [where, name, ", ".join(jingled[name].map(func(t: float) -> String: return "%.0f ms after the word of it" % ((t - shoved_at - way_to(name)) * 1000.0)))])
		for n: Node in them:
			n.queue_free()
		await put_away()
		if not late:
			return
