# The finished sound files (assets/sfx, sfx.gd FILES) and the channels they play through.
#   godot --headless --fixed-fps 60 -s res://tests/test_sounds.gd
# Every file is there, is in the list and is asked for somewhere (a prop's by some prop's own list); the five that go round do, the others stop; whoever plays one
# puts it on the bright channel and what is made in code on the muffled one, also when the same player has both, and also in a
# Tutorial clip; the taunts, the round's sounds and the skills give the sounds they should.
extends SceneTree

const Sfx = preload("res://scripts/sfx.gd")
const Taunts = preload("res://scripts/taunts.gd")
const SkillFx = preload("res://scripts/skill_fx.gd")
const FireSounds = preload("res://scripts/fire_sounds.gd")
const StompSounds = preload("res://scripts/stomp_sounds.gd")
const VacuumSounds = preload("res://scripts/vacuum_sounds.gd")
const BlessingSounds = preload("res://scripts/blessing_sounds.gd")
const NeutralizeFx = preload("res://scripts/neutralize_fx.gd")
const PropAnimSounds = preload("res://scripts/prop_anim_sounds.gd")
const Stage = preload("res://scripts/tutorial_stage.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")
const Works = preload("res://scripts/choir_works.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Lists = preload("res://tests/prop_lists.gd")
const DIR := "res://assets/sfx/"
const LOOPS := ["fire_burn", "fly_loop", "vacuum_suck", "vacuum_caught", "train_rattle"]
# still made in code
const MADE_TAUNTS := ["angel:choir", "demon:nyah"]
const MADE_GAME := ["sense", "bounce"]

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	Sfx.setup_bus()
	_files()
	_props_play()
	_who_gets_what()
	_channels()
	_flight()
	await _skills()
	await _clip()
	BgTasks.finish_all()
	print("%d failures" % failures)
	quit(1 if failures > 0 else 0)


static func is_file(s: AudioStream) -> bool:
	return s != null and not s is AudioStreamWAV


func _files() -> void:
	var there := []
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".ogg"):
			there.append(f.get_basename())
	check(there.filter(func(n): return not n in Sfx.FILES).is_empty() and Sfx.FILES.all(func(n): return n in there),
			"assets/sfx and Sfx.FILES are the same %d (not listed: %s; missing: %s)" % [Sfx.FILES.size(),
			there.filter(func(n): return not n in Sfx.FILES), Sfx.FILES.filter(func(n): return not n in there)])
	var silent := Sfx.FILES.filter(func(n): return Sfx.file(n) == null or Sfx.file(n).get_length() < 0.05)
	check(silent.is_empty(), "every one loads and has something in it (not: %s)" % [silent])
	check(Sfx.FILES.all(func(n): return Sfx.file(n) == Sfx.file(n)), "each is read once")
	var wrong := Sfx.FILES.filter(func(n): return Sfx.file(n) != null and Sfx.file(n).loop != (n in LOOPS))
	check(wrong.is_empty(), "the five loops go round, nothing else does (wrong: %s)" % [wrong])
	# (asked for by name in a script; a few by a name put together there, or by sfx.gd's own make())
	var code := ""
	for f in DirAccess.get_files_at("res://scripts/"):
		if f.ends_with(".gd"):
			code += FileAccess.get_file_as_string("res://scripts/" + f)
	var put_together := {"door_wood_shut": "file(\"door_%s_shut\"", "door_iron_shut": "file(\"door_%s_shut\"", "stomp_1": "file(\"stomp_%d\"",
			"stomp_2": "file(\"stomp_%d\"", "stomp_3": "file(\"stomp_%d\""}
	for t in Taunts.TAKES["angel"]["giggle"]:
		put_together["angel_giggle_" + t] = "file(\"angel_giggle_%s\""
	var office: GDScript = load("res://scripts/office_speaker.gd")   # (its lines stand in lists: every one it can say)
	for t: String in office.REST + [office.DROP[1], office.PRESSED]:
		put_together[t] = "sfx.file(words)"
	put_together["ticket_buzz"] = "_sound(\"ticket_buzz\""
	for take in "abc":
		for what in ["throw", "impact"]:
			put_together["%s_harp_%s" % [what, take]] = "file(\"%s_harp_%s\""
	for says: Array in Works.SAYS:   # (the table the game picks a knocked instrument's sound from: a file that isn't in it is played by nobody)
		for take in Works.TAKES:
			put_together["knock_%s_%s" % [says[1], "abc"[take]]] = "file(\"knock_%s_%s\""
	for n: String in PropAnimSounds.FILES:   # (the props' own: _props_play looks who plays them)
		put_together[n] = "Sfx.file(sound_name)"
	for one: Array in SkillFx.SWINGS:   # (another of them each swing: main.gd _next_swing)
		put_together[one[0]] = "file(one[0])"
	var unused := Sfx.FILES.filter(func(n): return not n in Sfx.GAME and not code.contains(put_together.get(n, "file(\"%s\")" % n)))
	check(unused.is_empty(), "every one is played somewhere (not: %s)" % [unused])


# The props' real recordings (Dec 29): each stands in the list of at least one prop, as loud as they are made for, and comes as the file.
func _props_play() -> void:
	var played := {}      # sound -> the props it belongs to
	var loud := []
	for id: String in PropAnims.TABLE:
		for s: Array in Lists.of(id):
			if s[1] in PropAnimSounds.FILES:
				played.get_or_add(s[1], []).append(id)
				if float(s[2]) > -5.0:
					loud.append([id, s])
	check("_sound(\"coins_spill\"" in FileAccess.get_file_as_string("res://scripts/prop_animator.gd"), "the coins on a table spill with their own sound")
	var nobodys := PropAnimSounds.FILES.filter(func(n): return n != "coins_spill" and not played.has(n))
	check(nobodys.is_empty() and played.size() == PropAnimSounds.FILES.size() - 1, "each of the props' %d recordings is played by a prop (not: %s)" % [PropAnimSounds.FILES.size(), nobodys])
	check(loud.is_empty(), "...none louder than it is made for %s" % [loud])
	check(PropAnimSounds.FILES.all(func(n): return n in Sfx.FILES and PropAnimSounds.get_sound(n) == Sfx.file(n)), "...and is the file itself, with its highs")
	# (Dec 30: these all had a creak made in code. What is still made: the demon's "hm" in the outhouse, the eyes behind the books,
	# the propane tank's gas, its knocks and its last click)
	var kinds := {"lid": 11, "t_open": 1, "fridge": 3, "m_door": 1, "o_peek": 12, "m_wobble": 2, "m_spin": 1, "m_look": 1, "m_roll": 1, "m_whirl": 1, "secret": 2, "sofabed": 1, "recline": 1,
			"p_fold": 4, "w_tip": 1, "coffee_menu_board": 1, "g_hiss": 1, "h_closet": 1}   # (the last five had a hinge made in code)
	var many := {}
	var made := {}
	for id: String in PropAnims.TABLE:
		var kind: String = PropAnims.kind(id)
		if kinds.has(kind):
			many[kind] = many.get(kind, 0) + 1
			for s: Array in Lists.of(id):
				if not is_file(PropAnimSounds.get_sound(s[1])):
					made[s[1]] = true
	var left := made.keys()
	left.sort()
	check(many == kinds and left == ["eyes_wake", "foam_more", "o_hm", "y_clank", "y_latch"],
			"the chests, fridges, outhouses and the others that had a made creak have real sounds now, all %d of them (%s; made in code: %s)" % [many.values().reduce(func(a, b): return a + b, 0), many, left])


func _who_gets_what() -> void:
	for role in Taunts.TAUNTS:
		var bad := []
		for k in Taunts.all(role):
			var s := Taunts.stream(k)
			if s == null or s.get_length() < 0.2 or is_file(s) == (k in MADE_TAUNTS):
				bad.append(k)
		check(bad.is_empty(), "the %s's taunts: files, but for the ones still made here (wrong: %s)" % [role, bad])
	_giggles()
	var off := Sfx.GAME.filter(func(n): return Sfx.game(n) == null or is_file(Sfx.game(n)) == (n in MADE_GAME))
	check(off.is_empty(), "a round's own sounds the same (wrong: %s)" % [off])
	var yelp := Sfx.game("distress") as AudioStreamRandomizer
	check(yelp != null and yelp.streams_count == 2 and yelp.get_stream(0) == Sfx.file("distress_a") and yelp.get_stream(1) == Sfx.file("distress_b")
			and yelp.playback_mode == AudioStreamRandomizer.PLAYBACK_SEQUENTIAL and yelp.random_pitch == 1.0, "two yelps, taking turns")
	check(not is_file(FireSounds.whoosh()) and is_file(FireSounds.ignite()) and is_file(FireSounds.burn()), "hellfire: thrown as it was, then two files")
	check(not is_file(StompSounds.landing(0.0)) and [0.34, 0.67, 1.0].map(func(k): return StompSounds.landing(k)) == [Sfx.file("stomp_1"), Sfx.file("stomp_2"), Sfx.file("stomp_3")],
			"a stomp from a hop as it was, the three higher ones files")
	check([VacuumSounds.open(), VacuumSounds.suck_loop(), VacuumSounds.caught_loop(), VacuumSounds.close(), NeutralizeFx.cast_sound(), NeutralizeFx.quench_sound(),
			BlessingSounds.throw("book"), BlessingSounds.impact("book"), BlessingSounds.impact("vacuum"), PropAnimSounds.get_sound("ding")].all(is_file),
			"the vortex, the Neutralizer, the book, the orb landing and the oven's bell are files")
	for what in ["throw", "impact"]:
		var harp := (BlessingSounds.throw("harp_note") if what == "throw" else BlessingSounds.impact("harp_note")) as AudioStreamRandomizer
		check(harp != null and range(harp.streams_count).map(func(i): return harp.get_stream(i)) == ["a", "b", "c"].map(func(t): return Sfx.file("%s_harp_%s" % [what, t]))
				and harp.playback_mode == AudioStreamRandomizer.PLAYBACK_SEQUENTIAL and harp.random_pitch == 1.0 and harp.random_volume_offset_db == 0.0
				and Sfx.bus_for(harp) == Sfx.BRIGHT_BUS, "the Harpist's %s: three takes of real strings, taking turns" % what)


# The "Tee-hee-hee" is another giggle each time. Which one goes along in the taunt's name, so everyone hears the same.
func _giggles() -> void:
	var files := Sfx.FILES.filter(func(n): return n.begins_with("angel_giggle_"))
	var came := {}
	var before := ""
	var last := ""
	var again := 0
	var wrong := []
	for i in 3000:
		var pick := Taunts.pick_random("angel", last)
		if pick.begins_with("angel:giggle"):
			again += int(pick == before or last.begins_with("angel:giggle"))
			before = pick
			came[Taunts.stream(pick)] = came.get(Taunts.stream(pick), 0) + 1
		if not pick in Taunts.all("angel") or Taunts.label(pick) == "" or Taunts.stream(pick) != Taunts.stream(pick):
			wrong.append(pick)
		last = pick
	check(came.size() == files.size() and files.all(func(n): return came.get(Sfx.file(n), 0) > 20),
			"every one of the %d giggles comes up (%s times)" % [files.size(), came.values()])
	check(again == 0 and wrong.is_empty(), "never the same one twice in a row, and each is a taunt the game knows (wrong: %s)" % [wrong])
	check(Taunts.label("angel:giggle:b") == "Tee-hee-hee", "whichever it is, it says Tee-hee-hee")
	# (what the host lets through)
	var net: Node = load("res://scripts/net_game.gd").new()
	check(["angel:giggle:a", "angel:choir", "angel:signature"].all(func(n): return net._valid_taunt("angel", n))
			and not ["angel:giggle", "angel:giggle:z", "angel:giggle:a:a", "angel:choir:a", "demon:nyah", "", ":", "angel"].any(func(n): return net._valid_taunt("angel", n))
			and not net._valid_taunt("", ":signature"), "the host lets a side's own taunts through, and nothing else")
	net.free()


# Somebody flying is no louder than the other ways to move (Dec 28: next to them it was far too loud), and dies out where it always did.
# (How loud the two files are, and the dash beside them, as heard through the game's channel: LUFS, the loudest 0.4 s of each.)
func _flight() -> void:
	const FlySound = preload("res://scripts/fly_sound.gd")
	const LOOP := -11.4
	const BURST := -10.8
	const DASH := -21.5
	var f: Node3D = FlySound.new()
	f.setup(true)
	var heard := func(p: AudioStreamPlayer3D, file: float, db: float, d: float) -> float:   # (as the engine works it out)
		return file + minf(p.max_db, db + linear_to_db(p.unit_size / d)) + linear_to_db(1.0 - d / p.max_distance)
	var worst := [-99.0, -99.0]
	for d: float in [1.0, 3.0, 5.0, 10.0, 15.0, 20.0, 30.0]:
		var dash := DASH + minf(3.0, linear_to_db(10.0 / d)) + linear_to_db(1.0 - d / 70.0)
		worst[0] = maxf(worst[0], heard.call(f._loop_player, LOOP, f._base_loop, d) - dash)
		worst[1] = maxf(worst[1], heard.call(f._burst_player, BURST, f._base_burst, d) - dash)
	check(worst[0] < 5.0 and worst[1] < 6.5, "a flying demon next to a Flying Dash, from 1 to 30 m: the roar at most %.1f dB over it, the take-off %.1f" % worst)
	check([f._loop_player, f._burst_player].all(func(p): return p.max_distance == 60.0), "...and it can be heard as far as ever, 60 m")
	f.free()


func _channels() -> void:
	for p in [AudioStreamPlayer.new(), AudioStreamPlayer3D.new()]:
		root.add_child(p)
		Sfx.put(p, FireSounds.whoosh())
		var first: String = p.bus
		Sfx.put(p, FireSounds.ignite())
		var second: String = p.bus
		Sfx.put(p, FireSounds.whoosh())
		check([first, second, String(p.bus)] == [Sfx.BUS, Sfx.BRIGHT_BUS, Sfx.BUS] and p.stream == FireSounds.whoosh(),
				"%s: the channel goes with the sound" % p.get_class())
		p.free()
	# (a player given its sound by hand would keep the channel of the one before)
	var by_hand := []
	for f in DirAccess.get_files_at("res://scripts/"):
		if f.ends_with(".gd") and f != "sfx.gd":
			for line in FileAccess.get_file_as_string("res://scripts/" + f).split("\n"):
				if line.contains(".stream = ") and (line.contains("Sfx.file(") or line.contains("Sfx.game(") or line.contains("Taunts.stream(") or line.contains("FireSounds.")
						or line.contains("VacuumSounds.") or line.contains("StompSounds.") or line.contains("BlessingSounds.")):
					by_hand.append("%s: %s" % [f, line.strip_edges()])
	check(by_hand.is_empty(), "every script hands them over with Sfx.put (not: %s)" % [by_hand])


# ---------------------------------------------------------------- the skills

class Round extends Node3D:   # (stands in for main.gd)
	func fx_parent() -> Node:
		return self
	func _blast_props(_center: Vector3, _radius: float, _strength: float) -> void:
		pass
	func _shake_near(_where: Vector3, _amount: float, _reach: float) -> void:
		pass


func _playing(under: Node) -> Array:
	return under.find_children("*", "AudioStreamPlayer3D", true, false).map(func(p): return [p.stream, String(p.bus)])


func _skills() -> void:
	for x in [["dash", "dash"], ["boot", "kick"], ["book", "throw_book"]]:
		var fx := Round.new()
		root.add_child(fx)
		SkillFx.show(fx, x[0], [Vector3(3, 1, 2)])
		check(_playing(fx) == [[Sfx.file(x[1]), Sfx.BRIGHT_BUS]], "\"%s\" is heard: %s" % x)
		fx.free()
	# (these go to nobody further off than they are heard: main.gd broadcast_near. All but the Fire Burst, which everybody is sent, reach on to the camera)
	var near := SkillFx.REACH.keys().map(func(n): return [n, [Vector3(3, 1, 2)], n, SkillFx.REACH[n]])
	for i in SkillFx.SWINGS.size():
		near.append(["swing", [Vector3(3, 1, 2), i], SkillFx.SWINGS[i][0], SkillFx.SWINGS[i][1]])
	for x: Array in near:
		var fx := Round.new()
		root.add_child(fx)
		SkillFx.show(fx, x[0], x[1])
		var p: Array = fx.find_children("*", "AudioStreamPlayer3D", true, false)
		check(p.size() == 1 and p[0].stream == Sfx.file(x[2]) and p[0].bus == Sfx.BRIGHT_BUS and p[0].global_position.is_equal_approx(Vector3(3, 1, 2)) and p[0].max_distance == x[3] + (0.0 if x[0] == "fire_burst" else SkillFx.BEHIND),
				"\"%s\" is heard from where it is, up to %d m off: %s" % [x[0], x[3], x[2]])
		fx.free()
	check(SkillFx.swing_of(-3) == SkillFx.SWINGS[0] and SkillFx.swing_of(99) == SkillFx.SWINGS[-1], "a swing there is no sound for is one of the six all the same")
	await process_frame


# ---------------------------------------------------------------- a Tutorial clip

func _clip() -> void:
	var stage: Node3D = load("res://scripts/tutorial_clips.gd").stage("fire")
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(64, 36)
	view.add_child(stage)
	root.add_child(view)
	var heard := {}
	var out := [false]
	stage.looped.connect(func(): out[0] = true)
	var from := Time.get_ticks_msec()
	while not out[0] and Time.get_ticks_msec() - from < 60000:
		await process_frame
		for s in _playing(stage):
			if s[0] != null:
				heard[s] = true
	check(out[0], "the Hellfire clip plays through")
	check(heard.has([FireSounds.whoosh(), "Clips"]) and heard.has([FireSounds.ignite(), "Clips bright"]) and heard.has([FireSounds.burn(), "Clips bright"]),
			"its sounds go through the clips' own two channels")
	check(heard.keys().all(func(s): return s[1] == Sfx.bus_for(s[0], true)), "...all of them (%s)" % [heard.keys().map(func(s): return s[1])])
	for i in 2:
		var idx := AudioServer.get_bus_index(Stage.BUSES[i])
		check(AudioServer.get_bus_send(idx) == StringName([Sfx.BUS, Sfx.BRIGHT_BUS][i]) and AudioServer.get_bus_effect_count(idx) == 2
				and is_equal_approx(AudioServer.get_bus_effect(idx, 0).volume_db, stage.loud), "\"%s\" goes on to the game's own, as loud as the clip says" % Stage.BUSES[i])
	Stage.set_volume(-9.0)
	check(Stage.BUSES.all(func(b): return is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(b)), -9.0)), "both step back for the voice")
	Stage.set_volume(0.0)
	view.queue_free()
	await process_frame
