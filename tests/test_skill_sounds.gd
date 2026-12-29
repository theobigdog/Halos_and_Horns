# The sounds of the skills that had none, of an angel's swing and of a Minion's end (Dec 29): when they are heard, by whom, and that none of
# them tells an angel what a prop is or where a demon went. First in practice (what this game plays), then as the host of ten (what it sends
# to whom, and what it plays itself; no network, as in test_host_checks.gd, whose stand-ins this uses). Which file, channel and reach each of
# them has: test_sounds.gd.
#   godot --headless --fixed-fps 60 -s res://tests/test_skill_sounds.gd
extends "res://tests/test_host_checks.gd"

const Sfx = preload("res://scripts/sfx.gd")
const SkillFx = preload("res://scripts/skill_fx.gd")
const PowerUps = preload("res://scripts/powerups.gd")

const AHEAD := Vector3(0, 0, -1)
const MIDDLE := Vector3(0, 0.9, 0)     # of whoever is heard, above their feet
const NOT_IT := 3.0                    # a pitch main._play never gives a sound

var p: Node
var wire: Wire
var names := {}          # every sound this is about -> its name in Sfx.FILES
var heard := []          # each time one of them starts from a spot: [name, its player, what `told` says at that moment]
var others := 0          # ...and how many sounds from a spot that are none of them
var drawn := 0           # what came up in the round itself meanwhile: sounds, smoke
var told := Callable()
var own := {}            # main's own (_play: in our ears, from nowhere): name -> how often


func _run() -> void:
	for what: String in SkillFx.REACH.keys() + SkillFx.SWINGS.map(func(one): return one[0]) + ["vanish_on", "vanish_off"]:
		names[Sfx.file(what)] = what
	node_added.connect(_starts)
	await frames(5)
	p = main.player
	await _swings()
	_dice()
	await _leaps()
	await _teleports()
	_bursts()
	await _vanishes()
	await _minions()

	await _practice("angel", [{"type": "prop", "prop": "crate", "pos": [0, 0.02, -30]}])
	net = Host.new()
	net.main = main
	net.is_host = true
	net.any_copy = true
	root.add_child(net)
	net.set_process(false)
	net.set_physics_process(false)
	wire = Wire.new()
	_online(_host_teleports)
	_online(_host_swings)
	_online(_host_leaps)
	_online(_host_vanishes)
	_online(_host_minions)
	set_multiplayer(null, net.get_path())
	net.queue_free()
	await frames(5)
	print("%d passed, %d failed" % [passes, failures])
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


# ---- What is heard ----

func _starts(n: Node) -> void:
	if n.get_parent() == main.round_root:
		drawn += 1
	if not n is AudioStreamPlayer3D or n.stream == null:
		return
	if names.has(n.stream):
		heard.append([names[n.stream], n, told.call() if told.is_valid() else null])
	else:
		others += 1


# From now on.
func _listen() -> void:
	heard.clear()
	others = 0
	drawn = 0
	own.clear()
	for what: String in main._sounds:
		main._sounds[what].pitch_scale = NOT_IT


# (main._play gives a sound another pitch each time it starts it)
func _own() -> void:
	for what: String in main._sounds:
		if main._sounds[what].pitch_scale != NOT_IT:
			main._sounds[what].pitch_scale = NOT_IT
			own[what] = own.get(what, 0) + 1


func _times(what: String) -> int:
	_own()
	return own.get(what, 0)


func _names() -> Array:
	return heard.map(func(h): return h[0])


# All there is to hear of them: which, on which channel, how loud, how high, how near and how far, and from where, seen from `feet`.
func _as_heard(feet: Vector3) -> Array:
	return heard.map(func(h):
		var a: AudioStreamPlayer3D = h[1]
		return [h[0], a.bus, a.volume_db, a.pitch_scale, a.unit_size, a.max_distance, (a.global_position - feet).snapped(Vector3.ONE * 0.01)])


func frames(n: int) -> void:
	for i in n:
		await physics_frame
		_own()


# ---- In practice ----

func _practice(role: String, pieces := []) -> void:
	main.load_map(MapData.clean({"size": 60, "ceiling": 40, "random_props": 0, "pieces": pieces}))
	main.role = role
	main.start_practice()
	await frames(5)
	main.time_left = 100000.0
	for d in get_nodes_in_group("demon"):   # (its own, wherever they hid)
		d.free()
	p.frozen = false


func _stand(at: Vector3, down := 0.0) -> void:
	p.test_input = {}
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.rotation = Vector3.ZERO
	p.pivot.rotation = Vector3(-down, 0, 0)
	p.skill_cd.clear()
	p.skill_lock = 0.0
	p.melee_cd = 0.0
	p.hatred = 100.0


# Silence, or another sound, would tell an angel which props are demons. So all six swings at each of the three, one after the other.
func _swings() -> void:
	await _practice("angel", [{"type": "prop", "prop": "crate", "pos": [0, 0.02, -30]}])
	check(p.role == "angel" and main.props.size() == 1, "(an angel, and one real crate)")
	var crate: Node3D = main.props[0]
	var feet := Vector3(0, 0.05, 5)
	var at := feet + AHEAD * 1.6 - Vector3.UP * 0.05
	var sounds := {}
	var hurt := 0
	var hurt_first := 0
	var moved := 0
	for target: String in ["demon", "crate", "nothing"]:
		sounds[target] = []
		for i in 6:
			var bot: Node3D = null
			if target == "demon":
				main._spawn_bot("crate", at)
				bot = main.round_root.get_child(-1)
			crate.global_position = at if target == "crate" else Vector3(0, 0.02, -30)
			_stand(feet)
			await frames(3)
			main._swing_dice.seed = 29
			main._last_swing = i   # (the same dice from another one each time: all six)
			told = func(): return bot.health if bot != null else 0
			_listen()
			check(p.melee(), "(a swing at %s)" % target) if i == 0 else p.melee()
			sounds[target].append(_as_heard(p.global_position))
			if bot != null:
				hurt += int(bot.health < bot.MAX_HEALTH)
				hurt_first += int(heard.is_empty() or heard[0][2] < bot.MAX_HEALTH)
				bot.free()
			told = Callable()
			var was := crate.global_position
			await frames(6)
			moved += int(target == "crate" and crate.global_position.distance_to(was) > 0.05)
	check(hurt == 6 and moved == 6, "(they did meet the demon and the crate: %d and %d of 6)" % [hurt, moved])
	check(sounds.values().all(func(six): return six.all(func(one): return one.size() == 1)), "a swing is heard once, whatever it meets (%s)" % [sounds.values().map(func(six): return six.map(func(one): return one.size()))])
	check(sounds["demon"] == sounds["crate"] and sounds["crate"] == sounds["nothing"], "...and the very same whether that is a demon hidden as a crate, a real crate or nothing")
	check(hurt_first == 0, "...before the demon has lost any health")
	var six: Array = sounds["nothing"].map(func(one): return one[0][0] if one.size() == 1 else "")
	check(SkillFx.SWINGS.all(func(one): return one[0] in six), "...all six of them (%s)" % [six])
	check(sounds["nothing"].all(func(one): return one.size() == 1 and one[0][6].is_equal_approx(MIDDLE)), "...from the angel's middle")
	# (no swing, no sound)
	_listen()
	p.melee_cd = 0.0
	p.melee()
	p.melee()
	check(_names().size() == 1, "F again before the next swing is ready: not heard again")


func _dice() -> void:
	var twice := 0
	var takes := {}
	var last := -1
	for i in 300:
		var take: int = main._next_swing()
		twice += int(take == last)
		takes[take] = true
		last = take
	check(twice == 0, "300 swings: never the same sound twice running (%d)" % twice)
	check(takes.size() == 6 and range(6).all(func(k): return takes.has(k)), "...and all six come up (%s)" % [takes.keys()])
	seed(1)
	var next := randi()
	var dice: int = main.rng.state
	seed(1)
	main._last_swing = -1   # (the first one ever, too)
	for i in 20:
		main._next_swing()
	check(randi() == next and main.rng.state == dice, "...without a draw from the random numbers everything else goes by")
	seed(20261229)


func _leaps() -> void:
	var jump := func(skills: Array) -> bool:
		p.loadout["angel"] = skills
		_stand(Vector3(0, 0.05, 5))
		await frames(20)
		_listen()
		p.test_input = {"jump": true}
		await frames(2)
		p.test_input = {}
		return p.velocity.y > 1.0
	check(await jump.call(["dash", "leap"]), "(a jump with Leap of Faith)")
	check(_names() == ["leap"], "the take-off is heard, once (%s)" % [_names()])
	await frames(6)
	var up: float = p.global_position.y
	var a = heard[0][1] if not heard.is_empty() else null
	check(is_instance_valid(a) and up > 1.0 and a.global_position.is_equal_approx(p.global_position + MIDDLE), "...and goes up with them (%.1f m up)" % up)
	p.skill_cd.clear()
	check(p.use_skill(1) and p._stomping, "(a Cloud Stomp, out of the same leap)")
	for i in 120:
		await frames(1)
		if p.is_on_floor():
			break
	await frames(5)
	check(p.is_on_floor() and _names() == ["leap"], "...that adds none on the way down or as it lands (%s)" % [_names()])
	check(await jump.call(["dash", "kick"]), "(a jump without it)")
	await frames(60)
	check(heard.is_empty(), "...an ordinary jump is silent (%s)" % [_names()])


func _teleports() -> void:
	await _practice("demon")
	check(p.role == "demon", "(a demon)")
	p.loadout["demon"] = ["teleport", "fly"]
	_stand(Vector3(0, 0.05, 12), 0.15)
	await frames(5)
	var from: Vector3 = p.global_position
	_listen()
	check(p.use_skill(0) and p.global_position.distance_to(from) > 5.0, "(a Teleport, %.1f m)" % p.global_position.distance_to(from))
	check(_names() == ["teleport_out", "teleport_in"], "a Teleport is heard as they go and as they come, once each (%s)" % [_names()])
	var out := _as_heard(p.global_position).filter(func(one): return one[0] == "teleport_out")
	var into := _as_heard(p.global_position).filter(func(one): return one[0] == "teleport_in")
	check(out.size() == 1 and out[0][6].distance_to(MIDDLE) < 0.1 and out[0][5] == 15.0 + SkillFx.BEHIND, "...both from where they are now, for whoever goes: the other end is out of earshot")
	check(into.size() == 1 and into[0][6].distance_to(MIDDLE) < 0.1 and into[0][5] == 8.0 + SkillFx.BEHIND, "...the second for the ears of whoever is within 8 m, and a camera is some way behind them")


func _bursts() -> void:
	var at: Vector3 = p.global_position + Vector3(2, 0.45, 0)
	_listen()
	main.give_powerup(0, "fire_burst", at)
	check(_names() == ["fire_burst"] and heard[0][1].max_distance == 60.0 and heard[0][1].global_position.is_equal_approx(at), "a Fire Burst is heard once, from where it lay, up to 60 m off (%s)" % [_names()])
	check(_times("powerup") == 0, "...without the chime of a pickup")
	main.give_powerup(0, "fast_hatred", at)
	check(_times("powerup") == 1, "(one that is kept has it)")
	p.powerups.clear()


# Only its own player may learn of it: in their ears, never from a spot.
func _vanishes() -> void:
	var give := func(): main.give_powerup(0, "vanish", p.global_position)
	var steps := int(PowerUps.vanish_time() * 60.0)
	_listen()
	give.call()
	var a = main._sounds["vanish_on"]
	check(_times("vanish_on") == 1 and a is AudioStreamPlayer and a.stream == Sfx.file("vanish_on") and a.playing, "Invisibility is heard as it begins, in one's own ears")
	check(_times("powerup") == 1, "...with the chime of a pickup")
	await frames(steps - 5)
	check(p.vanish_time > 0.0 and _times("vanish_off") == 0, "...nothing more while it lasts (%.2f s left)" % p.vanish_time)
	await frames(10)
	a = main._sounds["vanish_off"]
	check(p.vanish_time <= 0.0 and _times("vanish_off") == 1 and _times("vanish_on") == 1, "...and as it ends, once (%d)" % _times("vanish_off"))
	check(a is AudioStreamPlayer and a.stream == Sfx.file("vanish_off") and heard.is_empty(), "...neither of them from anywhere (%s)" % [_names()])
	# another one while it lasts
	_listen()
	give.call()
	await frames(steps / 2)
	give.call()
	await frames(steps - 5)
	check(_times("vanish_on") == 2 and _times("vanish_off") == 0, "a second one picked up halfway: heard again, and no end where the first would have had it (%d, %d)" % [_times("vanish_on"), _times("vanish_off")])
	await frames(10)
	check(_times("vanish_off") == 1, "...one end, the second's (%d)" % _times("vanish_off"))
	# taken from them, or nobody left to hide from
	_listen()
	give.call()
	await frames(30)
	p.set_role("angel")
	await frames(steps)
	check(p.vanish_time <= 0.0 and _times("vanish_on") == 1 and _times("vanish_off") == 0, "caught while it lasts: no end to hear")
	p.set_role("demon")
	for over: Array in [[main.State.ENDED, "the round is over before it is"], [main.State.LOBBY, "back in the lobby before it is over"]]:
		_listen()
		give.call()
		await frames(30)
		main.state = over[0]
		await frames(steps)
		check(p.vanish_time <= 0.0 and _times("vanish_on") == 1 and _times("vanish_off") == 0, "%s: no end to hear" % over[1])
		main.state = main.State.HUNTING


func _minions() -> void:
	var ends := {
		"shot": func(m): m.take_hit(1000),
		"shot by two at the same moment": func(m):
			m.take_hit(1000)
			m.take_hit(1000),
		"out of time": func(m): m.life = 0.03,
		"caught by a Vacuum Orb": func(m): main._vacuum_at(m.global_position),
		"still out as the round ends": func(_m): main._end_round("(a round ends)"),
	}
	for how: String in ends:
		if main.state != main.State.HUNTING:
			await _practice("demon")
		p.loadout["demon"] = ["minion", "fly"]
		_stand(Vector3(0, 0.05, 12), 0.3)
		await frames(5)
		_listen()
		var used: bool = p.use_skill(0)
		var m = p.minion
		await frames(20)
		if how == "shot":
			check(used and is_instance_valid(m) and heard.is_empty() and others == 0, "a Minion comes without a sound (%s and %d others)" % [_names(), others])
		if not is_instance_valid(m):
			check(false, "(a Minion that is %s)" % how)
			continue
		var at: Vector3 = m.global_position
		_listen()
		ends[how].call(m)
		var from := _as_heard(at)   # (at once: it is short)
		await frames(20)
		check(not is_instance_valid(m) and _names() == ["minion_pop"], "a Minion %s: its end is heard, once (%s)" % [how, _names()])
		if how == "shot":
			check(from.size() == 1 and from[0][6].length() < 0.5 and from[0][5] == 10.0 + SkillFx.BEHIND, "...from where it was, up to 10 m off")


# ---- As the host of ten: 1 (us), 2 and 3 are angels, the rest demons ----

# All of it at one moment, between two steps of the game: the rest of it never finds itself in a round with nobody at the other end.
func _online(what: Callable) -> void:
	var were := [main.mode, main.net, main.state]
	main.mode = "online"
	main.net = net
	main.state = main.State.HUNTING
	_ten(wire)
	for id in net.peers:   # (out of everybody's way)
		_put(id, Vector3(-50 + id * 2.0, 0, 50))
	what.call()
	net._clear_remotes()
	net.minions.clear()
	main.mode = were[0]
	main.net = were[1]
	main.state = were[2]


func _put(id: int, at: Vector3) -> void:
	net._place(net.peers[id], at)
	if id == 1:
		p.global_position = at
	else:
		net._ensure_host_remote(id)
		net.remotes[net.peers[id]["eid"]].force_update_transform()


func _hear() -> void:
	_listen()
	wire.sent.clear()


# Who is sent this effect, one entry for each time.
func _sent(kind: String) -> Array:
	var ids := wire.sent.filter(func(m): return m[1] == "s_fx" and m[2][0] == kind).map(func(m): return m[0])
	ids.sort()
	return ids


# What comes with it: the same for all of them, or null.
func _with(kind: String, but := 0) -> Variant:   # (`but`: leaving them out)
	var args := wire.sent.filter(func(m): return m[1] == "s_fx" and m[2][0] == kind and m[0] != but).map(func(m): return m[2][1])
	return args[0] if not args.is_empty() and args.all(func(a): return a == args[0]) else null


func _hides(left: float) -> void:
	net.phase = "hiding" if left > 0.0 else "hunting"
	net.phase_time = left if left > 0.0 else 100.0


func _host_teleports() -> void:
	var a := Vector3(0, 0, 0)
	var b := Vector3(18, 0, 0)
	var went := [false]
	var go := func() -> void:
		net.clock += 60.0
		_put(5, a)
		_put(2, a + Vector3(0, 0, 14.5))       # (an angel who hears them go, and 23 m from where they come out)
		_put(3, b + Vector3(0, 0, -7.5))       # (one who hears them come)
		_put(4, a + Vector3(0, 0, -15.5))      # (a demon just too far off for either)
		_put(6, b + Vector3(0, 0, 8.5))
		_put(7, Vector3(11, 0, 0))             # (one who hears both)
		_put(9, a + Vector3(1, 0, 1))          # (and one who isn't in the round)
		net.peers[9]["in_round"] = false
		net.peers[5]["loadout"]["demon"] = ["teleport", "fly"]
		net.peers[5]["hatred"] = 100.0
		_hear()
		wire.sender = 5
		net.c_skill("teleport", a + Vector3.UP * 1.3, Vector3.RIGHT, b, -1)
		went[0] = (net.peers[5]["pos"] as Vector3).distance_to(b) < 1.0 and wire.sent.any(func(m): return m[0] == 5 and m[1] == "s_teleport")
	_hides(0.0)
	go.call()
	check(went[0] and net.cheat_log.is_empty(), "(a guest's Teleport, 18 m)")
	check(_sent("teleport_out") == [2, 5, 7], "the host tells only those within 15 m of where a demon was that they went %s" % [_sent("teleport_out")])
	check(_sent("teleport_in") == [3, 5, 7], "...only those within 8 m of where they are now that they came, and whoever went of both %s" % [_sent("teleport_in")])
	check(_with("teleport_out", 5) == [a + MIDDLE] and _with("teleport_in") == [net.peers[5]["pos"] + MIDDLE], "...each of one end only: where the other is isn't in it (%s, %s)" % [_with("teleport_out", 5), _with("teleport_in")])
	check(wire.sent.any(func(m): return m[0] == 5 and m[2] == ["teleport_out", [net.peers[5]["pos"] + MIDDLE]]), "...but whoever went hears both where they are now")
	check(_names() == ["teleport_out", "teleport_in"], "...and plays them itself (%s)" % [_names()])
	# (their screens are still dark, and what they'd hear would say where to look)
	_hides(20.0)
	go.call()
	check(went[0], "(another one while the demons hide)")
	check(_sent("teleport_out") == [5, 7] and _sent("teleport_in") == [5, 7], "while the demons hide no angel is told of either end, however near (%s, %s)" % [_sent("teleport_out"), _sent("teleport_in")])
	check(heard.is_empty() and drawn == 0, "...and nothing is heard or seen here, the host being an angel (%s, %d)" % [_names(), drawn])
	net.peers[1]["role"] = "demon"
	go.call()
	check(_names() == ["teleport_out", "teleport_in"] and drawn > 2, "...which it is as one of the demons (%s, %d)" % [_names(), drawn])
	net.peers[1]["role"] = "angel"
	_hides(1.0)
	go.call()
	check(_sent("teleport_out") == [2, 5, 7] and _names().size() == 2, "...till the last moment before the hunt, when they are told of the demons anyway %s" % [_sent("teleport_out")])
	_hides(0.0)


func _host_swings() -> void:
	var at := Vector3(12, 0, -20)   # (not the map's middle: for the engine the stand-ins are all there till its next step, in the way)
	var eyes := at + Vector3.UP * 1.5
	var crate: Node3D = main.props[0]
	var far := Vector3(-30, 0.02, -30)
	var swing := func(target: String, take: int) -> void:
		net.clock += 5.0
		_put(2, at)
		_put(4, at + (AHEAD if target == "demon" else -AHEAD) * 1.6)   # (behind them they hear it as well)
		_put(6, at + Vector3(19.5, 0, 0))
		_put(3, at + Vector3(0, 0, 24.5))      # (another angel, near enough for a stick, not for a pillow)
		_put(5, at + Vector3(0, 0, 25.5))
		_put(7, at + Vector3(-20.5, 0, 0))     # (a demon, the same)
		_put(8, at + Vector3(-3, 0, 0))
		net.peers[8]["in_round"] = false
		net.peers[4]["hp"] = 1.0
		crate.global_position = at + AHEAD * 1.6 if target == "crate" else far
		_hear()
		wire.sender = 2
		net.c_melee(eyes, AHEAD, take)
	var all := {}
	var wrong := 0
	var late := 0
	var here := 0
	var hits := 0
	var knocks := 0
	var alone := 0
	for target: String in ["demon", "crate", "nothing"]:
		all[target] = []
		for take in 6:
			swing.call(target, take)
			var n := _sent("swing").size()
			all[target].append([_sent("swing"), _with("swing"), _as_heard(at)])
			wrong += int(_sent("swing") != ([3, 4, 6, 7] if SkillFx.SWINGS[take][1] == 25.0 else [4, 6]) or _with("swing") != [at + MIDDLE, take])
			late += int(not wire.sent.slice(0, n).all(func(m): return m[1] == "s_fx" and m[2][0] == "swing"))
			here += int(_names() == [SkillFx.SWINGS[take][0]])
			hits += int(target == "demon" and wire.sent.any(func(m): return m[0] == 2 and m[1] == "s_hit_confirm"))
			knocks += int(target == "crate" and not _sent("knock").is_empty())
			alone += int(target == "nothing" and wire.sent.size() == n)
	check(hits == 6 and knocks == 6 and alone == 6 and net.cheat_log.is_empty(), "(six met a demon hidden as a crate, six the real one, six nothing at all: %d, %d, %d)" % [hits, knocks, alone])
	check(wrong == 0, "a guest's swing goes to those near enough for it, 25 m for a stick and 20 m for a pillow, with the take they heard, and not to them (%d wrong of 18)" % wrong)
	check(all["demon"] == all["crate"] and all["crate"] == all["nothing"], "...the very same whether it meets a demon, a real crate or nothing")
	check(late == 0, "...and before anything else is sent (%d not)" % late)
	check(here == 18, "...and is heard here, once (%d of 18)" % here)
	for odd: Array in [[99, 5], [-5, 0]]:
		swing.call("nothing", odd[0])
		check(_with("swing") == [at + MIDDLE, odd[1]] and _names() == [SkillFx.SWINGS[odd[1]][0]], "a take of %d is passed on as %d (%s)" % [odd[0], odd[1], _with("swing")])
	# what is no swing
	_hear()
	net.c_melee(eyes, AHEAD, 0)
	check(wire.sent.is_empty() and heard.is_empty(), "another one at the same moment: nobody hears it")
	net.clock += 5.0
	wire.sender = 4
	net.c_melee(net.peers[4]["pos"] + Vector3.UP, AHEAD, 0)
	wire.sender = 2
	_hides(20.0)
	net.c_melee(eyes, AHEAD, 0)
	_hides(0.0)
	check(wire.sent.is_empty() and heard.is_empty(), "...nor a demon's, nor one while the demons hide")
	# our own
	_put(1, at)
	wrong = 0
	here = 0
	for i in 6:
		net.clock += 5.0
		main._swing_dice.seed = 29
		main._last_swing = i
		_hear()
		main._on_player_melee(eyes, AHEAD)
		var it: int = main._last_swing
		here += int(_names() == [SkillFx.SWINGS[it][0]])
		wrong += int(_sent("swing") != ([2, 3, 4, 6, 7] if SkillFx.SWINGS[it][1] == 25.0 else [2, 4, 6]) or _with("swing") != [p.global_position + MIDDLE, it])
	check(here == 6, "the host's own swing is heard here once (%d of 6)" % here)
	check(wrong == 0, "...and by those near enough, the same one (%d wrong of 6)" % wrong)
	# in a guest's game
	net.is_host = false
	_hear()
	main._on_player_melee(eyes, AHEAD)
	var take: int = main._last_swing
	check(_names() == [SkillFx.SWINGS[take][0]] and wire.sent == [[1, "c_melee", [eyes, AHEAD, take]]], "a guest hears their own at once, and tells the host which (%s, %s)" % [_names(), wire.sent])
	# (and what they are sent they hear: where the host says, once)
	for x: Array in [["teleport_out", [at], "teleport_out"], ["teleport_in", [at], "teleport_in"], ["leap", [at], "leap"], ["minion_pop", [at], "minion_pop"], ["swing", [at, 3], SkillFx.SWINGS[3][0]]]:
		_hear()
		net.s_fx(x[0], x[1])
		check(_names() == [x[2]] and heard[0][1].global_position.is_equal_approx(at) and wire.sent.is_empty(), "a guest who is sent \"%s\" hears it, once (%s)" % [x[0], _names()])
	net.is_host = true
	crate.global_position = far


func _host_leaps() -> void:
	var at := Vector3(0, 0, 0)
	_put(2, at)
	_put(3, Vector3(0, 0, 14.5))
	_put(4, Vector3(0, 0, -15.5))
	_put(5, Vector3(3, 0, 0))
	_put(8, Vector3(-3, 0, 0))
	net.peers[8]["in_round"] = false
	for id in net.peers:
		net.peers[id]["loadout"]["angel"] = ["dash", "leap"]
	var leap := func(who := 2, later := 5.0) -> Array:
		net.clock += later
		_hear()
		wire.sender = who
		net.took_off()
		return _sent("leap")
	check(leap.call() == [3, 5] and _with("leap") == [at + MIDDLE] and wire.sent.size() == 2, "a guest's leap goes to those within 15 m, not to them (%s)" % [wire.sent])
	check(_names() == ["leap"], "...and is heard here, once (%s)" % [_names()])
	check(leap.call(2, 0.2) == [] and heard.is_empty(), "again after 0.2 s: nobody hears it")
	check(leap.call(2, 0.2) == [3, 5], "...after 0.4 s they do")
	check(leap.call(4) == [], "not from a demon")
	check(leap.call(8) == [] and leap.call(77) == [], "...nor from one who isn't in the round, or isn't there")
	net.peers[2]["in_round"] = false
	check(leap.call() == [], "...an angel who is out of it")
	net.peers[2]["in_round"] = true
	net.peers[2]["loadout"]["angel"] = ["dash", "kick"]
	check(leap.call() == [], "...one who didn't pick Leap of Faith")
	net.peers[2]["loadout"]["angel"] = ["dash", "leap"]
	_hides(20.0)
	check(leap.call() == [] and heard.is_empty(), "...or while the demons hide")
	_hides(0.0)
	var rules: Dictionary = GameRules.current
	GameRules.current = rules.merged({"skills_off": {"leap": true}}, true)
	check(leap.call() == [], "...or with the skill switched off")
	GameRules.current = rules
	check(leap.call() == [3, 5], "(and then they do again)")
	check(net.cheat_log.is_empty() and net._too_much.is_empty(), "...none of it held against anybody %s" % [net.cheat_log])
	# our own
	_put(1, at + Vector3(0, 0, 2))
	net.clock += 5.0
	_hear()
	main._on_player_leapt()
	check(_names() == ["leap"] and heard[0][1].get_parent() == p, "the host's own leap is heard here once, on the way up with them (%s)" % [_names()])
	check(_sent("leap") == [2, 3, 5] and _with("leap") == [p.global_position + MIDDLE], "...and by those near enough %s" % [_sent("leap")])
	net.is_host = false
	_hear()
	main._on_player_leapt()
	check(_names() == ["leap"] and wire.sent == [[1, "took_off", []]], "a guest hears their own at once, and tells the host no more than that (%s, %s)" % [_names(), wire.sent])
	net.is_host = true


func _host_vanishes() -> void:
	for id in range(2, 11):   # (all of them near enough for anything)
		_put(id, Vector3(id * 0.8, 0, 0))
	_hear()
	main.give_powerup(5, "vanish", net.peers[5]["pos"])
	check(wire.sent.filter(func(m): return m[1] == "s_powerup") == [[5, "s_powerup", ["vanish"]]], "(a guest picks up Invisibility, and is told)")
	check(not wire.sent.any(func(m): return m[1] == "s_fx") and not str(wire.sent).contains("vanish_o"), "...nobody is sent a sound of it, them neither (%s)" % [wire.sent.map(func(m): return m[1])])
	check(heard.is_empty() and _times("vanish_on") == 0 and _times("vanish_off") == 0, "...and none is heard here")
	net.peers[1]["role"] = "demon"
	_hear()
	main.give_powerup(1, "vanish", net.peers[1]["pos"])
	check(_times("vanish_on") == 1 and heard.is_empty(), "the host's own is heard here, in their ears")
	check(not wire.sent.any(func(m): return m[1] == "s_fx") and not str(wire.sent).contains("vanish_o"), "...and nobody is sent anything to hear")
	net.peers[1]["role"] = "angel"
	p.vanish_time = 0.0


func _host_minions() -> void:
	var round_all := [2, 3, 4, 5, 6, 7, 8, 10]
	for id in range(2, 11):
		_put(id, Vector3(id * 0.8, 0, 0))
	net.peers[9]["in_round"] = false
	var out := func() -> void:
		net.clock += 5.0
		_hear()
		net.minion_spawned(5, Vector3(0, 0, 8), -1)
	out.call()
	check(net.minions.has(5) and not wire.sent.any(func(m): return m[1] == "s_fx") and heard.is_empty(), "a guest's Minion comes without a sound for anybody (%s)" % [_names()])
	var pos: Vector3 = net.minions[5]["pos"]
	var ends := {
		"shot": func(): net.minion_hit(5, null, 1000),
		"shot by two at the same moment": func():
			net.minion_hit(5, null, 1000)
			net.minion_hit(5, null, 1000),
		"caught by a Vacuum Orb": func(): main._vacuum_minions(net.minions[5]["pos"]),
		"out of time": func(): net._minion_gone(5, true),
	}
	for how: String in ends:
		if not net.minions.has(5):
			out.call()
		_hear()
		ends[how].call()
		check(not net.minions.has(5) and _sent("minion_pop") == round_all and _with("minion_pop") == [pos] and _names() == ["minion_pop"], "a guest's Minion %s: everybody in the round is sent its end once, and it is heard here once (%s, %s)" % [how, _sent("minion_pop"), _names()])
	_hides(20.0)
	out.call()
	_hear()
	net._minion_gone(5, true)
	check(_sent("minion_pop") == [4, 5, 6, 7, 8, 10], "while the demons hide no angel is told of one's end %s" % [_sent("minion_pop")])
	check(heard.is_empty() and drawn == 0, "...and nothing is heard or seen here, the host being an angel (%s, %d)" % [_names(), drawn])
	_hides(0.0)
	# our own: this game steers it, and what everybody hears is the host's word
	net.peers[1]["role"] = "demon"
	_put(1, Vector3(0, 0, 3))
	_hear()
	main._spawn_my_minion(Vector3(0, 0, 8), -1)
	net.minion_spawned(1, Vector3(0, 0, 8), -1)
	check(is_instance_valid(p.minion) and net.minions.has(1) and heard.is_empty() and _sent("minion_pop") == [], "the host's own Minion comes without a sound")
	p.minion.pop()
	net._minion_gone(1, true)
	check(_names() == ["minion_pop"] and _sent("minion_pop") == round_all, "...and its end is heard once, here and by everybody (%s, %s)" % [_names(), _sent("minion_pop")])
	net.peers[1]["role"] = "angel"
