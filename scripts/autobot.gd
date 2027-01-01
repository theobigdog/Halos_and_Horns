# Testing only: drives the local player automatically so whole online matches can
# be played with several copies of the game and no humans. Turned on with --autobot.
#   Demons wander off and possess a random prop, then taunt now and then.
#   Angels walk toward the nearest demon and throw at it.
# Prints "BOT: ..." lines that the multiplayer test reads.
# Options: --skills=cherub,vacuum (that side's loadout). --cheat=teleport,fly tries to jump
# out of bounds once, and/or to fly forever (the host should refuse both).
# tests/test_next_round.sh: --play-rounds=N (stay for N rounds before --quit-after-round), --ready-from=N (press Ready
# between rounds, once N are over), --random-looks (three saved looks a team and the Wardrobe's random look switch on).
# tests/test_map_vote_net.sh: --vote=1 (that card when there is a vote; "2,1": then the other instead).
# tests/test_fall_net.sh: --drop-probe (a demon that flies up, lets go and falls, again and again),
# --watch-falls (measures how smoothly everyone else's falls are drawn here), --fps=N (draw at most N a second).
# tests/test_shove_net.sh: --shove-probe=crate:8.3,books:5.2 (the demon hides as each in turn; the host shoves him and the
# map's prop of that number the same way, that hard; everyone prints how the two were seen to go).
# tests/test_comeback.sh: --comeback-probe=restaurant/oven (demons hide as that; everybody prints what they are and see),
# --crash-at=60 (this game dies on the spot with 60 s of the hunt left), --leave-at=60 (it closes properly), --again (it
# comes in after a crash), --hurt=Dan (the host hurts that demon and empties half its Hatred).
extends Node

const Skills = preload("res://scripts/skills.gd")
const PropLib = preload("res://scripts/prop_library.gd")

var main
var options := {}
var _wander_time := 0.0
var _wander_dir := Vector2.ZERO
var _hidden := false
var _taunt_timer := 3.0
var _last_role := ""
var _cheat_done := false
var _stuck_time := 0.0
var _last_pos := Vector3.ZERO
var _strafe_time := 0.0
var _strafe_dir := 1.0
var _reported_names := false
const HOLD_FIRE := 8.0         # seconds into the hunt before test angels start attacking
var _reported_roster := false
var _role_time := 0.0
var _rounds_started := 0
var _quitting := false
var _logged_end := false
var _was_online := false
var _worn_time := 0.0         # in this round (--swap-look)
var _misses := 0               # throws since our last confirmed hit
var _connected := false
var _loadout_sent := false
var _fly_time := 0.0
var _possess_target: Node3D = null
var _possess_tries := 0.0
var _used := {}                # skills we've already logged using


var _rounds_over := 0          # (--play-rounds, --ready-from)
var _ready_said := false


func _ready() -> void:
	if options.has("random-looks"):   # (before we host or join: the first round has one too)
		main.wardrobe_presets = []
		for team in ["angel", "demon"]:
			for m in main.Characters.matching_sets(team).slice(0, 3):
				main.wardrobe_presets.append({"name": m[0], "team": team, "outfit": main.Characters.clean_outfit(m[1], team)})
			main.shuffle_looks[team] = true
	if options.has("movers-probe"):   # (tests/test_movers_net.sh)
		_movers_probe = load("res://tests/movers_probe.gd").new()
		_movers_probe.main = main
		_movers_probe.setup(options)


func _between_rounds() -> void:
	if main.state != main.State.LOBBY or main.next_round.kind != main.next_round.COUNTING:
		_ready_said = false
		return
	if not _ready_said:
		_ready_said = true
		log_line("next round in %d s" % roundi(main.next_round.seconds_left()))
		if _rounds_over >= int(options.get("ready-from", "1000")):
			log_line("ready")
			main.next_round.press()


# --vote=N: card N (0 to 2) when there is a vote; "N,M": then M instead, a second later.
var _vote_step := 0
var _vote_at := 0.0

var _on_map := ""

func _voting() -> void:
	if options.has("vote") and not main.map_pending() and str(main.map_data.get("name", "")) != _on_map:
		_on_map = str(main.map_data.get("name", ""))
		log_line("is on %s" % _on_map)
	var s: Control = main.vote_screen
	if s == null or s.over or not options.has("vote"):
		_vote_step = 0
		return
	var want := str(options["vote"]).split(",")
	# (a card can't be picked before it has turned over: asked again until it is)
	if _vote_step < want.size() and Time.get_ticks_msec() / 1000.0 > _vote_at and s.pick(int(want[_vote_step])):
		_vote_at = Time.get_ticks_msec() / 1000.0 + 1.0
		log_line("votes for card %s of %s" % [want[_vote_step], ", ".join(PackedStringArray(s.names()))])
		_vote_step += 1


func log_line(text: String) -> void:
	print("BOT %s: %s" % [main.my_name, text])


func _physics_process(delta: float) -> void:
	var p = main.player
	p.pivot.rotation.y = 0.0   # bots never look around separately from where they face
	if not _connected:
		_connected = true
		p.hit_confirmed.connect(func(): _misses = 0)
		if options.has("fps"):
			Engine.max_fps = int(options["fps"])
		if options.has("watch-falls"):
			_watch = FallWatch.new()
			_watch.bot = self
			_watch.process_priority = 1000000   # (after everything else has placed what's about to be drawn)
			add_child(_watch)
	if main.net and not _loadout_sent:
		_loadout_sent = true
		main.loadout["demon"] = ["possess", "fly"]
		if options.has("skills"):
			var wanted := Array(options["skills"].split(","))
			var team: String = Skills.SKILLS[wanted[0]]["team"] if Skills.SKILLS.has(wanted[0]) else "angel"
			main.loadout[team] = wanted
		main._apply_loadout()
	# Host: start once enough players are in (--autostart=N).
	if main.net and main.net.is_host and options.has("autostart") \
			and _rounds_started < int(options.get("rounds", "1")) \
			and main.net.can_start() and main.net.peers.size() >= int(options["autostart"]):
		_rounds_started += 1
		log_line("starting the round with %d players" % main.net.peers.size())
		main.net.start_round()
	# Host, testing: hand one joined angel Cherub Sense 3 s into the hunt (--give-sense).
	if main.net and main.net.is_host and options.has("give-sense") and not _used.has("give-sense") \
			and main.state == main.State.HUNTING and main.time_left < main.net.hunt_time - 3.0:
		for id in main.net.peers:
			if id != 1 and main.net.peers[id]["role"] == "angel" and main.net.peers[id]["in_round"]:
				_used["give-sense"] = true
				main.give_powerup(id, "sense", Vector3.ZERO)
				break
	# Change outfit 4 s into the round, while the demons hide (the bots' hunts can be over in a second or two) (--swap-look: out of the full set --wear-set put us in; the bonuses must follow).
	if options.has("swap-look") and not _used.has("swap-look") and main.net \
			and main.state in [main.State.HIDING, main.State.HUNTING] and _worn_time > 4.0:
		_used["swap-look"] = true
		log_line("changing outfit")
		var plain: Dictionary = main.outfits.duplicate(true)
		for team in ["angel", "demon"]:
			plain[team] = main.Characters.default_outfit(team)
		main.set_outfits(plain)
	_worn_time = _worn_time + delta if main.state in [main.State.HIDING, main.State.HUNTING] else 0.0
	# Quit a couple of seconds after the round ends (--quit-after-round).
	_between_rounds()
	_voting()
	if main.state == main.State.ENDED and not _logged_end:
		_logged_end = true
		_rounds_over += 1
		log_line("round over: " + main.center_label.text.split("\n")[0])
	if main.state != main.State.ENDED:
		_logged_end = false
	if options.has("quit-after-round") and main.state == main.State.ENDED and not _quitting and _rounds_over >= int(options.get("play-rounds", "1")):
		_quitting = true
		if main.net and main.net.is_host:
			log_line("host blocked: " + str(main.net.cheat_log))
		if _watch:
			_watch.report()
		get_tree().create_timer(2.0).timeout.connect(main.close_game)
	# (The connection ended with no round over seen: nothing is coming any more. A bot used to sit in the menu then till
	# the test's time ran out: every "hung" multiplayer run up to Dec 20 was this, after a drop or a too-late join.)
	if main.mode == "online":
		_was_online = true
	elif _was_online and main.mode == "menu" and options.has("quit-after-round") and not _quitting:
		_quitting = true
		log_line("back at the menu before a round was over: " + main.menus.said.replace("\n", " "))
		get_tree().create_timer(1.0).timeout.connect(main.close_game)
	# Log every side switch, even one that happens as the round ends.
	if main.mode == "online" and main.state != main.State.LOBBY and main.role != _last_role:
		_last_role = main.role
		_hidden = false
		_reported_names = false
		_role_time = 0.0
		_fly_time = 0.0
		_possess_target = null
		_possess_tries = 0.0
		_wander_time = randf_range(1.5, 3.0)
		var a := randf() * TAU
		_wander_dir = Vector2(cos(a), sin(a))
		log_line("now playing as " + main.role)
		if options.has("random-looks"):
			log_line("round %d: wearing %s" % [_rounds_over + 1, main.player.outfits["demon"]["head"]])
			if main.net.is_host:
				for id in main.net.peers:
					log_line("round %d: host has %s in %s" % [_rounds_over + 1, main.net.peers[id]["name"], main.net.peers[id]["outfits"]["demon"]["head"]])
	if not main.in_online_round():
		p.test_input = {}
		if main.state == main.State.LOBBY:
			_last_role = ""
		return
	_role_time += delta
	if not _reported_names and _role_time > 1.0:   # wait until everyone's side is known
		_reported_names = true
		var shown := []
		for eid in main.net.remotes:
			var r = main.net.remotes[eid]
			shown.append("%s=%s" % [r.team if r.team != "" else "?", r.player_name if r.player_name != "" else "<hidden>"])
		log_line("as %s, names I can see: %s" % [main.role, ", ".join(shown)])
	# The Tab roster, once its rows have everyone's side (they come with the scoreboard, a moment after
	# the round starts), or after a few seconds anyway
	if _reported_names and not _reported_roster:
		var filled: bool = not main.scoreboard_rows.is_empty() and main.scoreboard_rows.all(func(row): return str(row[1]) != "")
		if filled or _role_time > 6.0:
			_reported_roster = true
			var roster := []
			for row in main.scoreboard_rows:
				roster.append("%s(%s,%dms,%s)" % [row[0], row[1], row[2], "+".join(row[3])])
			log_line("roster: %s | my ping %d" % [" ".join(roster), main.net.my_ping()])
	if options.has("report-props") and not _used.has("report-props") and _role_time > float(options["report-props"]):
		_used["report-props"] = true   # (tests/test_stack_net.sh: where the map's own props lie on this screen by now)
		for i in mini(main.PLACED_PROPS.size(), main.props.size()):
			var pr: Node3D = main.props[i]
			print("prop-rest %d %.2f %.2f %.2f up %.2f from %.2f" % [i, pr.global_position.x, pr.global_position.y, pr.global_position.z,
					pr.global_basis.y.normalized().y, main.PLACED_PROPS[i][1].y])
		for r in main.net.remotes.values():
			if r.team == "demon" and r.form != "":
				print("demon-rest %s %.2f %.2f %.2f" % [r.form, r.global_position.x, r.global_position.y, r.global_position.z])
	if options.has("shove-probe"):
		p.test_input = {}
		_shove_probe(p)
		return
	for probe: String in ["gate", "tell", "decoy", "twin", "skills"]:   # (tests/test_skills_net.sh, test_gate_net.sh, test_prop_tell_net.sh, test_decoy_net.sh, test_twin_props_net.sh)
		if not options.has(probe + "-probe"):
			continue
		if _gate_probe == null:
			_gate_probe = load("res://tests/%s_probe.gd" % probe).new()
			_gate_probe.main = main
		_gate_probe.step(p)
		return
	if _movers_probe != null:
		_movers_probe.step(p)
		return
	if options.has("deal-probe"):   # (tests/test_deal_net.sh)
		if _deal_probe == null:
			_deal_probe = load("res://tests/deal_probe.gd").new()
			_deal_probe.main = main
			_deal_probe.file = str(options["deal-probe"])
		_deal_probe.step(p)
		return
	if options.has("comeback-probe"):
		_comeback_probe(p)
		return
	if options.has("drop-probe") and main.role == "demon":
		_drop_probe(delta, p)
		return
	if options.has("possess") and not _used.has("possess-at") and _role_time > 4.0:
		# (tests/test_stack_net.sh: take over the map's prop number N, from wherever we are; the host checks how far)
		_used["possess-at"] = true
		var it: Node3D = main.props[int(options["possess"])]
		p.skill_used.emit("possess", p.global_position, Vector3.FORWARD, it.global_position, int(options["possess"]))
	if options.has("possess") and not _used.has("possess-report") and _role_time > float(options.get("report-props", "12")):
		_used["possess-report"] = true
		print("possessed-rest %s %.2f %.2f %.2f" % [p.possessed_type, p.global_position.x, p.global_position.y, p.global_position.z])
	if options.has("walk-into") and _role_time > 4.0 and _role_time < 9.0:
		# (tests/test_stack_net.sh: run at the map's prop number N, from here on our own legs, for five seconds)
		var into: Node3D = main.props[int(options["walk-into"])]
		var way: Vector3 = into.global_position - p.global_position
		p.rotation.y = atan2(-way.x, -way.z)
		p.test_input = {"dir": Vector2(0, -1), "run": true}
		return
	if options.has("still"):   # --still: do nothing at all (no moving, no taunting)
		p.test_input = {}
		return
	_taunt_timer -= delta
	if _taunt_timer <= 0.0:
		_taunt_timer = randf_range(6.0, 10.0)
		p._taunt_cooldown = 0.0
		p.taunt()
	if main.state == main.State.HIDING and _role_time > 1.5 and not _used.has("chat"):
		_used["chat"] = true
		if options.has("say"):
			main.net.send_chat(options["say"], false)
		if options.has("sayteam"):
			main.net.send_chat(options["sayteam"], true)
	if "teleport" in options.get("cheat", "") and not _cheat_done and main.state == main.State.HIDING \
			and _role_time > 1.0:
		_cheat_done = true
		log_line("trying to teleport out of bounds")
		main.rescue_off = true   # (a hacked game wouldn't put itself back: it's the host's check being tested)
		p.global_position = Vector3(main.MAP_HALF + 15.0, 1.0, 0.0)
		get_tree().create_timer(1.0).timeout.connect(func():
			log_line("1 s after cheat, position x = %.1f" % p.global_position.x))
	if "fly" in options.get("cheat", "") and main.role == "demon" and main.state == main.State.HIDING \
			and _role_time > 2.5:
		p.hatred = p.HATRED_MAX   # a hacked client with endless Hatred
		p.test_input = {"fly": true}
		if not _used.has("flycheat"):
			_used["flycheat"] = true
			log_line("cheating: flying forever")
		return
	if main.role == "demon":
		_play_demon(delta, p)
	else:
		_play_angel(delta, p)


# --comeback-probe: twice a second, what this game's player is, what it sees of everybody else, and (the host) what it has
# down for the others.
var _gate_probe: RefCounted
var _movers_probe: RefCounted
var _deal_probe: RefCounted
var _probe_at := 0.0

func _comeback_probe(p) -> void:
	p.test_input = {}
	var hunting: bool = main.state == main.State.HUNTING
	var left: float = main.time_left if hunting else INF
	if left <= float(options.get("crash-at", "-1")):
		print("comeback: crashing")
		OS.kill(OS.get_process_id())
	if left <= float(options.get("leave-at", "-1")) and not _used.has("leave"):
		_used["leave"] = true
		print("comeback: leaving")
		main.close_game()
	if options.has("again"):
		if _role_time > 3.0 and _role_time < 4.5:
			p.test_input = {"dir": Vector2(0, -1)}   # (off it goes: do the others see it move?)
	elif main.role == "demon" and _role_time > 1.5:
		if not _used.has("hide"):
			_used["hide"] = true
			p.force_possess(str(options["comeback-probe"]))
		elif _role_time > 2.5 and not _used.has("press"):
			_used["press"] = true
			p.try_animate()
	var t := Time.get_ticks_msec() / 1000.0
	if t < _probe_at:
		return
	_probe_at = t + 0.5
	print("comeback-me %.1f %s form=%s health=%.2f hatred=%.0f pressed=%d wait=%.0f skills=%s names=%s" % [left, main.role, p.possessed_type, main.my_health,
			p.hatred, p.anim_presses, p.skill_cd.get("possess", 0.0), "+".join(p.loadout["demon"]), ",".join(main.scoreboard_rows.map(func(r): return str(r[0])))])
	var seen := []
	for eid in main.net.remotes:
		var r = main.net.remotes[eid]
		seen.append("%d:%s:%s:%.1f/%.1f" % [eid, r.role, r.form, r.global_position.x, r.global_position.z])
	seen.sort()
	print("comeback-sees %.1f %s" % [left, " ".join(seen)])
	if not main.net.is_host:
		return
	for id in main.net.peers:
		var rec: Dictionary = main.net.peers[id]
		if hunting and rec["name"] == options.get("hurt", "") and not _used.has("hurt") and left < main.net.hunt_time - 3.0:
			_used["hurt"] = true
			main.net.damage_player(id, 30)
			rec["hatred"] = 45.0
			rec["skill_ready"]["possess"] = main.net.now() + 500.0
		if id != 1:
			print("comeback-has %.1f %s %s form=%s health=%.2f hatred=%.0f eid=%d clock=%d" % [left, rec["name"], rec["role"], rec["form"], rec["hp"], rec["hatred"], rec["eid"], int(rec.get("at", -1.0))])


# --shove-probe: the host shoves the next of the list every SHOVE_EVERY s, by the round's clock. After those, in the hunt,
# the last one, as if a joined angel had run into it (Dec 22: only the host's own shoves went by who shoved). The others
# go by what they see: on to the next one SHOVE_FOR s after the real one stirred.
const SHOVE_EVERY := 4.5
const SHOVE_FOR := 2.4
var _shove_n := -1
var _shove_did := -1
var _shove_from := 0.0
var _shove_seen := {}          # "real" / "disguise" -> [[s, Transform3D], ...]


func _shove_probe(p) -> void:
	var list: PackedStringArray = str(options["shove-probe"]).split(",")
	var last := list.size() - 1
	var now := Time.get_ticks_usec() / 1000000.0
	if _shove_n < 0 or (_shove_from > 0.0 and now - _shove_from > SHOVE_FOR):
		for who: String in _shove_seen:
			print("shove-seen %d %s %s " % [_shove_n, list[_shove_n].split(":")[0], who], _shove_sums(_shove_seen[who]))
		if not _shove_seen.is_empty():   # (how much later than the real one the disguise stirs)
			print("shove-starts %d %s %.3f" % [_shove_n, list[_shove_n].split(":")[0], _shove_starts(_shove_seen["disguise"]) - _shove_starts(_shove_seen["real"])])
		if _shove_n < 0 and main.net.is_host:   # (the first smite makes its bell, and everything stands still for that: not during a look)
			main.broadcast_fx("smite", [Vector3(16.0, 0.0, 30.0)])
		_shove_n += 1
		_shove_from = 0.0
		_shove_seen = {"real": [], "disguise": []}
		if main.role == "demon" and _shove_n <= last:
			p.force_possess(list[_shove_n].split(":")[0])
			p.visual_root.rotation.y = 0.0
			p.rotation.y = 0.0
	if _shove_n > last:
		_shove_seen = {}
		return
	var one: PackedStringArray = list[_shove_n].split(":")
	var demon: Node3D = p if main.role == "demon" else null
	for r in main.net.remotes.values():
		if r.team == "demon" or r.form != "":
			demon = r
	if demon == null or str(demon.possessed_type if demon == p else demon.form) != one[0]:
		return   # (not changed yet, as far as we know)
	if main.net.is_host and _shove_did < _shove_n:
		var hunting: bool = main.state == main.State.HUNTING
		var t: float = SHOVE_EVERY * (last + 1 if hunting else last) + 1.0 - main.time_left
		if t > SHOVE_EVERY * _shove_n + 1.8 and (hunting or _shove_n < last):
			_shove_did = _shove_n
			var push := Vector3(float(one[1]) * (1.0 if _shove_n % 2 == 0 else -1.0), 0.0, 0.0)
			if one[1] == "blast":   # (a smite a step to one side of each: it hurts nobody here, only its blast counts)
				for it: Node3D in [main.props[_shove_n], demon]:
					main.broadcast_fx("smite", [it.global_position - Vector3(1.5, 0.0, 0.0)])
			elif _shove_n < last:
				main.bump(main.props[_shove_n], push, null)
				main.bump(demon, push, null)
			else:
				for id in main.net.peers:
					var rec: Dictionary = main.net.peers[id]
					if id != 1 and rec["role"] == "angel":
						var stood: Vector3 = rec["pos"]   # (put back at once: else everyone sees them on top of the demon)
						rec["pos"] = main.props[_shove_n].global_position
						main.net._bump(id, _shove_n, -1, push)
						rec["pos"] = demon.global_position
						main.net._bump(id, -1, demon.eid, push)
						rec["pos"] = stood
	for who: String in _shove_seen:
		var it: Node3D = main.props[_shove_n] if who == "real" else demon
		var look: Node3D = it.get_child(0) if who == "real" else (p._prop_visual() if it == p else it.get("_visual"))
		if look == null:
			continue
		var b := look.global_transform.basis.orthonormalized()
		var at := look.global_position + b * Vector3(0.0, PropLib.height(one[0]) * 0.5, 0.0)
		if it == p:
			at -= p.global_transform.basis * p._smooth.position
		var seen: Array = _shove_seen[who]
		if who == "real" and _shove_from == 0.0 and not seen.is_empty() and at.distance_to((seen[0][1] as Transform3D).origin) > 0.005:
			_shove_from = now
		if _shove_from == 0.0 and seen.size() > 20:
			seen.pop_front()   # (still settling after the last one)
		seen.append([now, Transform3D(b, at)])


# When it first stirred (INF: it never did).
func _shove_starts(seen: Array) -> float:
	for s: Array in seen:
		if (s[1] as Transform3D).origin.distance_to((seen[0][1] as Transform3D).origin) > 0.005:
			return s[0]
	return INF


# From when it first stirred: how far along the floor its middle got, how far up at most, how long until it was within 5 mm
# of where it stayed, how far it ended turned; and how far along it was every tenth of a second. (Not the last picture it
# moved a millimeter in: the real one goes a physics step at a time, one from over the network a little every picture.)
func _shove_sums(seen: Array) -> String:
	if seen.is_empty():
		return "nothing"
	var at0: Transform3D = seen[0][1]
	var from := -1.0
	var until := 0.0
	var up := 0.0
	var way := []
	var far := 0.0
	var last := at0
	var rest: Vector3 = (seen[-1][1] as Transform3D).origin
	for s: Array in seen:
		var xf: Transform3D = s[1]
		far = Vector2(xf.origin.x - at0.origin.x, xf.origin.z - at0.origin.z).length()
		if from < 0.0 and xf.origin.distance_to(at0.origin) > 0.005:
			from = s[0]
		if from < 0.0:
			continue
		up = maxf(up, xf.origin.y - at0.origin.y)
		if xf.origin.distance_to(rest) > 0.005:
			until = s[0]
		last = xf
		while way.size() < 20 and float(s[0]) - from >= way.size() * 0.1:
			way.append("%.2f" % far)
	return "far %.2f up %.2f for %.2f turned %.0f way %s" % [far, up, maxf(until - from, 0.0), rad_to_deg(at0.basis.y.angle_to(last.basis.y)), " ".join(way)]


# --drop-probe: wait on the ground, fly up about 12 m, let go, fall. Again and again.
var _drop_phase := 0
var _drop_t := 0.0


func _drop_probe(delta: float, p) -> void:
	_drop_t += delta
	if _drop_phase == 0:
		p.test_input = {}
		if _drop_t > 0.6 and p.is_on_floor() and p.hatred > 30.0:
			_drop_phase = 1
			_drop_t = 0.0
	elif _drop_phase == 1:
		p.test_input = {"fly": true}
		if p.global_position.y > 12.0 or _drop_t > 3.0 or p.hatred < 5.0:
			_drop_phase = 2
			_drop_t = 0.0
			log_line("dropping from %.1f m" % p.global_position.y)
	else:
		p.test_input = {}
		if p.is_on_floor() and _drop_t > 0.3:
			_drop_phase = 0
			_drop_t = 0.0


# --watch-falls: on every drawn frame, where each other player is drawn. Each long enough fall is fitted with a smooth
# curve (height against time); how far the drawing strays from it is the skipping someone else's fall shows here.
var _watch: Node = null


class FallWatch extends Node:
	var bot: Node
	var _seen := {}         # eid -> {t: [], y: [], last_y, still}
	var falls := []         # [seconds, worst off (m), rms off (m)]

	func _process(delta: float) -> void:
		var net = bot.main.net
		if net == null or not bot.main.in_online_round():
			return
		var t := Time.get_ticks_usec() / 1000000.0
		for eid in net.remotes:
			var r = net.remotes[eid]
			if not is_instance_valid(r) or r.form != "":
				continue
			var v: Node3D = r.get("_visual")
			var y: float = v.global_position.y if v != null and v.top_level else r.global_position.y
			var s: Dictionary = _seen.get(eid, {"t": [], "y": [], "last_y": y, "still": 0.0})
			_seen[eid] = s
			var falling: bool = y < float(s["last_y"]) - 0.0005
			s["still"] = 0.0 if falling else float(s["still"]) + delta
			if y > 1.5 and (falling or (not (s["t"] as Array).is_empty() and float(s["still"]) < 0.15)):
				(s["t"] as Array).append(t)
				(s["y"] as Array).append(y)
			elif not (s["t"] as Array).is_empty():
				_close(s)
			s["last_y"] = y

	func _close(s: Dictionary) -> void:
		var ts: Array = s["t"]
		var ys: Array = s["y"]
		s["t"] = []
		s["y"] = []
		# (trim a held last frame or two, and the first 0.15 s while the fall gets going)
		while ts.size() > 2 and is_equal_approx(float(ys[-1]), float(ys[-2])):
			ts.pop_back()
			ys.pop_back()
		var k := 0
		while k < ts.size() and float(ts[k]) - float(ts[0]) < 0.15:
			k += 1
		ts = ts.slice(k)
		ys = ys.slice(k)
		if ts.size() < 10 or float(ys[0]) - float(ys[-1]) < 4.0:
			return
		var off := fit_off(ts, ys)
		falls.append([float(ts[-1]) - float(ts[0]), off[0], off[1]])
		bot.log_line("fall seen: %.2f s, %d frames, drawn off a smooth fall by up to %.1f cm (rms %.1f)" % [float(ts[-1]) - float(ts[0]), ts.size(), off[0] * 100.0, off[1] * 100.0])

	func report() -> void:
		var worst := 0.0
		var rms := 0.0
		for f in falls:
			worst = maxf(worst, f[1])
			rms += f[2]
		bot.log_line("fall-watch: %d falls seen, worst %.1f cm, mean rms %.1f cm" % [falls.size(), worst * 100.0, rms * 100.0 / maxf(falls.size(), 1)])

	# Least-squares y = a + b t + c t^2; [max |off|, rms off] in metres.
	static func fit_off(ts: Array, ys: Array) -> Array:
		var t0: float = ts[0]
		var s := [0.0, 0.0, 0.0, 0.0, 0.0]
		var r := [0.0, 0.0, 0.0]
		for i in ts.size():
			var t: float = float(ts[i]) - t0
			var p := 1.0
			for k in 5:
				s[k] += p
				if k < 3:
					r[k] += float(ys[i]) * p
				p *= t
		var m := Basis(Vector3(s[0], s[1], s[2]), Vector3(s[1], s[2], s[3]), Vector3(s[2], s[3], s[4]))
		var abc := m.inverse() * Vector3(r[0], r[1], r[2])
		var worst := 0.0
		var sq := 0.0
		for i in ts.size():
			var t: float = float(ts[i]) - t0
			var off: float = float(ys[i]) - (abc.x + abc.y * t + abc.z * t * t)
			worst = maxf(worst, absf(off))
			sq += off * off
		return [worst, sqrt(sq / ts.size())]


func _play_demon(delta: float, p) -> void:
	if "--sure-pools" in OS.get_cmdline_user_args():   # (a test host: pools so wide that the angels must be in them)
		main.GameRules.current["pour_size"] = 14.0
		main.GameRules.current["powder_size"] = 9.0
	if _hidden:
		p.test_input = {}
		_try_fire(p)
		_try_fear(p)
		_try_pools(p)
		_try_minion(p, delta)
		_try_escape(p)
		_try_kaboom(p)
		return
	_fly_time += delta
	if _fly_time < 0.8:
		p.test_input = {"fly": true}   # a little flight first
		if not _used.has("fly"):
			_used["fly"] = true
			log_line("flying")
		return
	_wander_time -= delta
	if _wander_time > 0.0:
		p.rotation.y = 0.0
		p.test_input = {"dir": _wander_dir}
		return
	p.test_input = {}
	# Try to POSSESS the nearest real prop; fall back to transforming into a copy.
	if _possess_target == null:
		var best := INF
		for prop in main.props:
			if is_instance_valid(prop) and prop.is_in_group("prop"):
				var d: float = prop.global_position.distance_to(p.global_position)
				if d < best and d < 15.0:   # (9 m: the host bot sometimes found none and the test flaked)
					best = d
					_possess_target = prop
	if _possess_target and is_instance_valid(_possess_target) and _possess_tries < 8.0:
		_possess_tries += delta
		if not p.first_person["demon"]:
			p.toggle_view()   # line it up through the eyes, not over the shoulder
		_aim(p, _possess_target.global_position + Vector3.UP * 0.2)
		# Walk up to it first (possessing only works from close by).
		var gap: float = _possess_target.global_position.distance_to(p.global_position)
		p.test_input = {"dir": Vector2(0, -1)} if gap > 2.5 else {}
		# (Close enough: a bot's aim is perfect. The host still checks it all.)
		if gap <= 3.0:
			p._set_hover(_possess_target)
		if p._hover_prop == _possess_target and p.use_skill(0):
			_hidden = true
			log_line("possessing a real " + _possess_target.get_meta("prop_type"))
		return
	var types := PropLib.CLASSIC.keys()   # (the test bot keeps to the classics: the tests' timings expect them)
	p.force_possess(types[randi() % types.size()])
	_hidden = true
	log_line("hiding as a copy of a " + p.possessed_type)


# --kaboom: a hidden demon turns into a TNT crate a while into the hunt and lights the fuse (and blows up).
func _try_kaboom(p) -> void:
	if not options.has("kaboom") or _used.has("kaboom") or main.state != main.State.HUNTING or _role_time < 15.5:
		return
	if _minion_steer > 0.0:
		return   # (still steering its minion out: lighting the fuse now would call the minion off)
	_used["kaboom"] = true
	p.force_possess("tnt_crate")
	get_tree().create_timer(0.6).timeout.connect(func():
		if p.try_animate():
			log_line("lit the fuse on a tnt_crate"))


# Hidden demon with Teleport: try it once during the hunt.
func _try_escape(p) -> void:
	if main.state != main.State.HUNTING:
		return
	for id in ["teleport"]:
		var slot: int = p.loadout["demon"].find(id)
		if slot < 0 or _used.has(id):
			continue
		if id == "teleport":
			p.pivot.rotation.x = -0.25   # somewhere on the ground ahead
		if p.use_skill(slot):
			_log_once(id)


# Hidden demon with Minion: once the hunt is on, send one out and steer it for a bit.
var _minion_steer := 0.0


func _try_minion(p, delta: float) -> void:
	var slot: int = p.loadout["demon"].find("minion")
	if slot < 0 or main.state != main.State.HUNTING:
		return
	if _minion_steer > 0.0:
		_minion_steer -= delta
		p.pivot.rotation.x = -0.45     # steer toward the ground a few metres ahead
		p.test_input = {"minion": true}
		return
	if not _used.has("minion") and p.use_skill(slot):
		_log_once("minion")
		_minion_steer = 2.5


# Hidden demon with Hellfire: once the hunt is on, fling it at a nearby angel.
func _try_fire(p) -> void:
	var slot: int = p.loadout["demon"].find("fire")
	if slot < 0 or main.state != main.State.HUNTING or _used.has("fire"):
		return
	for eid in main.net.remotes:
		var r = main.net.remotes[eid]
		if r.role == "angel" and r.visible and r.global_position.distance_to(p.global_position) < 12.0:
			_aim(p, r.global_position + Vector3.UP * 0.2)
			if p.use_skill(slot):
				_log_once("fire")
			return


# Demon with Liquid Fire or Blinding Powder (Dec 18): leave it underfoot once an angel comes close.
func _try_pools(p) -> void:
	if main.state != main.State.HUNTING:
		return
	for id in ["pour", "powder"]:
		var slot: int = p.loadout["demon"].find(id)
		if slot < 0 or _used.has(id):
			continue
		for eid in main.net.remotes:
			var r = main.net.remotes[eid]
			if r.role == "angel" and r.visible and r.global_position.distance_to(p.global_position) < 12.0:
				if p.use_skill(slot):
					_log_once(id)
				break


# Hidden demon with Fear: shriek once an angel comes close.
func _try_fear(p) -> void:
	var slot: int = p.loadout["demon"].find("fear")
	if slot < 0 or main.state != main.State.HUNTING or _used.has("fear"):
		return
	for eid in main.net.remotes:
		var r = main.net.remotes[eid]
		if r.role == "angel" and r.visible and r.global_position.distance_to(p.global_position) < 9.0 and main._can_see(p, r):
			if p.use_skill(slot):
				_log_once("fear")
			return


func _aim(p, point: Vector3) -> void:
	var to: Vector3 = point - p.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	p.pivot.rotation.y = 0.0
	var eye: Vector3 = p.camera.global_position
	var flat := Vector2(point.x - eye.x, point.z - eye.z).length()
	p.pivot.rotation.x = clampf(atan2(point.y - eye.y, flat), -1.4, 1.2)


func _play_angel(delta: float, p) -> void:
	# --cheat=claim: a hacked client claiming a hit that never happened.
	if "claim" in options.get("cheat", "") and p.throw_seq == 0 and main.state == main.State.HUNTING and not p.frozen:
		p.try_throw()   # (any throw will do: the claim is what's fake)
	if "claim" in options.get("cheat", "") and p.throw_seq > 0 and not _used.has("fakeclaim") and main.net:
		for eid in main.net.remotes:
			var r = main.net.remotes[eid]
			if r.role == "demon":
				_used["fakeclaim"] = true
				log_line("cheating: claiming a hit on a far-away demon")
				main.net.claim_hit(p.throw_seq, eid, r.global_position + Vector3(0, 30, 0))
				break
	if p.frozen or options.has("lazy"):
		p.test_input = {}
		return
	# Jumped and coming down: Cloud Stomp.
	var leap_slot: int = p.loadout["angel"].find("leap")
	if leap_slot >= 0 and not p.is_on_floor() and not p._stomping and p.velocity.y < 0.0 and p.use_skill(leap_slot):
		_log_once("leap")
		_log_once("stomp")
	var target = null
	var best := INF
	for eid in main.net.remotes:
		var r = main.net.remotes[eid]
		if r.role == "demon" and r.visible:
			var d: float = r.global_position.distance_to(p.global_position)
			if d < best:
				best = d
				target = r
	if target == null:
		p.test_input = {}
		return
	var to: Vector3 = target.global_position - p.global_position
	p.rotation.y = atan2(-to.x, -to.z)   # face it (-Z is forward)
	if leap_slot >= 0 and best < 14.0 and p.is_on_floor() and p.skill_cd.get("leap", 0.0) <= 0.0:
		p.queue_jump()   # a Holy Leap jump: the stomp comes on the way down (above)
	# (Test bots: angels hold fire for the first seconds of the hunt, so the demon bots get to possess, send
	# minions and so on before they're caught: otherwise the round can end before the test sees any of it.)
	var holding: bool = main.mode == "online" and main.net != null and main.time_left > main.net.hunt_time - HOLD_FIRE
	# Cherub and vacuum don't need a clear shot: use them as soon as a demon is fairly close.
	if best < 30.0 and not holding:
		for slot in 2:
			var sid: String = p.loadout["angel"][slot]
			if (sid == "cherub" or sid == "vacuum") and p.use_skill(slot):
				_log_once(sid)
	# Far away: dash to close the gap.
	var dash_slot: int = p.loadout["angel"].find("dash")
	if dash_slot >= 0 and best > 9.0 and not p._leaping and not _used.has("dash") and p.use_skill(dash_slot):
		_log_once("dash")
	var aim_point: Vector3 = target.global_position + Vector3.UP * 0.35
	var eye: Vector3 = p.camera.global_position
	var flat := Vector2(aim_point.x - eye.x, aim_point.z - eye.z).length()
	p.pivot.rotation.x = clampf(atan2(aim_point.y - eye.y, flat), -1.4, 1.2)
	# Close enough with a clear view: throw. Otherwise walk closer.
	var clear: bool = best < 9.0 and _line_of_sight(p, target) and not holding
	# Lots of throws and no hits: probably clipping a corner. Move somewhere else.
	if _misses > 12:
		_misses = 0
		_strafe_time = 1.2
		_strafe_dir = -_strafe_dir
	if clear and _strafe_time <= 0.0:
		p.test_input = {}
		if best < 2.2 and p.melee():
			_log_once("melee")
		for slot in 2:
			var id: String = p.loadout["angel"][slot]
			if id != "" and id != "leap" and id != "dash" and p.use_skill(slot):
				_log_once(id)
		if p.try_throw():
			_misses += 1
		return
	# Simple unsticking: if we haven't moved, sidestep for a moment.
	if p.global_position.distance_to(_last_pos) < 0.02:
		_stuck_time += delta
	else:
		_stuck_time = 0.0
	_last_pos = p.global_position
	if _stuck_time > 0.5:
		_stuck_time = 0.0
		_strafe_time = 0.8
		_strafe_dir = -_strafe_dir
	if _strafe_time > 0.0:
		_strafe_time -= delta
		p.test_input = {"dir": Vector2(_strafe_dir, -0.3)}
	else:
		p.test_input = {"dir": Vector2(0, -1)}


func _log_once(what: String) -> void:
	if not _used.has(what):
		_used[what] = true
		log_line("used " + what)


func _line_of_sight(p, target) -> bool:
	var hit: Dictionary = p._aim_ray(15.0)
	return not hit.is_empty() and hit["collider"] == target
