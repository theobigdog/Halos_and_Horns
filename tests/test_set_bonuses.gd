# Full-set team bonuses (set_bonuses.gd; Ted, Dec 17):
#   godot --headless -s res://tests/test_set_bonuses.gd
# Every listed set is a full set of its own team; the same set worn twice gives its bonus once, different sets combine;
# the rule off (or a set that isn't whole, or worn on the wrong team) gives nothing; bonuses that weaken the other
# team's skills land on those skills; Fear's longer and shorter panic reach the angel, capped;
# the network list is cleaned; the Stained-glass Saint's shimmer goes to its
# wearer alone, only for invisible demons in their own form within range, and fades; the Lantern Guide's light.
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const SetAuras = preload("res://scripts/set_auras.gd")
const SetBonuses = preload("res://scripts/set_bonuses.gd")
const Skills = preload("res://scripts/skills.gd")
const PowerUps = preload("res://scripts/powerups.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const NetGame = preload("res://scripts/net_game.gd")
const Player = preload("res://scripts/player.gd")

var failures := 0


# (stands in for main.gd: all net_game needs of it to pass a panic on)
class StubMain extends Node:
	var player


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.0001


func set_of(t: String, role: String) -> Dictionary:
	for e in Characters.matching_sets(role):
		if Characters.body_piece(str(e[1]["head"])) == t:
			return (e[1] as Dictionary).duplicate()
	return {}


# Each bonus key and the number it changes (with the standard rules and no bonuses: the constant as tuned).
func values() -> Dictionary:
	return {
		"cd_cherub": Skills.cooldown("cherub"), "cd_fire": Skills.cooldown("fire"), "cd_minion": Skills.cooldown("minion"),
		"cd_dash": Skills.cooldown("dash"), "cd_kick": Skills.cooldown("kick"), "cd_word": Skills.cooldown("word"), "cd_fear": Skills.cooldown("fear"),
		"fire_time": Skills.fire_lifetime(), "neutralize_range": Skills.neutralize_range(),
		"dash_travel": Skills.dash_speed_mult(), "dash_reach": Skills.dash_hit_reach(), "dash_damage": float(Skills.dash_damage()),
		"melee_damage": float(Skills.melee_damage()), "word_stun": Skills.word_stun(), "word_range": Skills.word_range(),
		"vacuum_time": Skills.vacuum_time(), "vacuum_lock": Skills.vacuum_lockout(), "teleport_range": Skills.teleport_range(),
		"blind_hold": Skills.blind_hold(), "blind_fade": Skills.blind_fade(), "scald_time": Skills.scald_time(),
		"fear_time": Skills.fear_time(), "fear_radius": Skills.fear_radius(), "minion_time": Skills.minion_lifetime(), "stomp_damage": float(Skills.stomp_damage(0.0, Skills.STOMP_BASE_HEIGHT)),
		"burst_radius": PowerUps.burst_radius(), "heal_amount": PowerUps.heal_amount(), "vanish_time": PowerUps.vanish_time(),
		"pu_sense": PowerUps.duration("sense"), "pu_quick_run": PowerUps.duration("quick_run"),
		"pu_quick_throw": PowerUps.duration("quick_throw"), "pu_quick_skills": PowerUps.duration("quick_skills"),
		"pu_fast_hatred": PowerUps.duration("fast_hatred"),
	}


func _run() -> void:
	GameRules.current = GameRules.standard()
	check(GameRules.on("set_bonuses"), "the rule is on as standard")
	# ---- the list itself ----
	var teams := {"angel": 0, "demon": 0}
	for id in SetBonuses.BONUSES:
		var b: Dictionary = SetBonuses.BONUSES[id]
		teams[b["team"]] += 1
		var o := set_of(id, b["team"])
		check(SetAuras.full_set(o, b["team"]) == id, "%s's matching set is a full set of the %ss" % [id, b["team"]])
		check(SetBonuses.set_of(o, b["team"]) == id, "...and gives %s's bonus" % id)
		check(SetAuras.AURAS.has(id), "...and has an aura (the same sets)")
	check(teams["angel"] == 22 and teams["demon"] == 15, "Ted's 24 sets, the six angels of Dec 22, the Master Crafter, the Oddest Cadets and the four of Dec 31: 22 angels, 15 demons (%d, %d)" % [teams["angel"], teams["demon"]])

	var base := values()
	check(near(base["cd_fire"], 2.0) and near(base["dash_damage"], 16.0) and near(base["vanish_time"], 6.5),
			"no bonuses in play: the numbers as tuned")

	# ---- the same set twice: once ----
	var dragon := set_of("InfernalDragon", "demon")
	var two := SetBonuses.compute([["demon", dragon], ["demon", dragon.duplicate()], ["angel", Characters.default_outfit("angel")]])
	check(two == ["InfernalDragon"], "two Infernal Dragons give one bonus (%s)" % str(two))
	SetBonuses.set_active(two)
	check(near(Skills.cooldown("fire"), base["cd_fire"] * 0.75), "Hellfire cooldown x0.75, not x0.5625 (%.3f)" % Skills.cooldown("fire"))
	check(near(Skills.cooldown("minion"), base["cd_minion"]) and near(Skills.cooldown("cherub"), base["cd_cherub"]), "...and nothing else changed")
	SetBonuses.set_active(["InfernalDragon", "InfernalDragon"])
	check(SetBonuses.active == ["InfernalDragon"] and near(SetBonuses.mult("cd_fire"), 0.75), "a doubled id from the network still counts once")

	# ---- different sets combine ----
	var mixed := SetBonuses.compute([["demon", dragon], ["demon", set_of("LanternGhost", "demon")], ["angel", set_of("TheoAngel", "angel")]])
	SetBonuses.set_active(mixed)
	check(mixed.size() == 3, "three sets, three bonuses (%s)" % str(mixed))
	var listed := SetBonuses.rows()
	check(listed.size() == 3 and listed.all(func(r): return r.size() == 3 and r[0] in ["angel", "demon"] and r[1] != "" and r[2] != ""),
			"the Tab roster's list names each set and what it does (%s)" % str(listed))
	check(near(Skills.cooldown("fire"), base["cd_fire"] * 0.75) and near(Skills.cooldown("minion"), base["cd_minion"] * 0.5)
			and near(Skills.cooldown("cherub"), base["cd_cherub"] * 0.75), "Hellfire x0.75, Minion x0.5, Alarm Cherub x0.75 together")

	# ---- what isn't a full set, or isn't on its team ----
	check(SetBonuses.compute([["angel", dragon]]).is_empty(), "a demon set worn on the angels gives nothing")
	var no_flame := dragon.duplicate()
	no_flame["trail"] = "magma"
	check(SetBonuses.compute([["demon", no_flame]]).is_empty(), "the Dragon set with another flame gives nothing")
	var other_crown := dragon.duplicate()
	other_crown["crown"] = "horns_magma"
	check(SetBonuses.compute([["demon", other_crown]]).is_empty(), "the Dragon set with another crown gives nothing")
	var tan := dragon.duplicate()
	tan["skin"] = "tan"
	check(SetBonuses.compute([["demon", tan]]) == ["InfernalDragon"], "the skin colour doesn't matter")
	check(SetBonuses.compute([["demon", Characters.default_outfit("demon")]]).is_empty(), "the default outfit gives nothing")

	# ---- the rule off ----
	GameRules.current["set_bonuses"] = false
	check(SetBonuses.compute([["demon", dragon]]).is_empty(), "rule off: the host's list is empty")
	SetBonuses.active = ["InfernalDragon", "ElementalWater"]   # (a stale list must not count either)
	check(near(Skills.cooldown("fire"), base["cd_fire"]) and near(Skills.dash_damage(), base["dash_damage"]),
			"rule off: nothing changes even with a list in play")
	check(not SetBonuses.has("InfernalDragon"), "rule off: no set counts as in play")
	GameRules.current = GameRules.standard()
	check(GameRules.clean({"set_bonuses": false})["set_bonuses"] == false and GameRules.clean({})["set_bonuses"] == true,
			"the rule goes through clean() (off kept, missing = on)")

	# ---- bonuses on the other team's skills ----
	SetBonuses.set_active(SetBonuses.compute([["demon", set_of("ElementalWater", "demon")]]))
	check(Skills.dash_damage() == 8, "Water Elemental: the angels' Flying Dash punch does 8, not 16 (%d)" % Skills.dash_damage())
	SetBonuses.set_active(["FrostDemon"])
	check(near(Skills.vacuum_time(), base["vacuum_time"] * 0.5) and near(Skills.vacuum_lockout(), 0.0),
			"Frost Demon: the angels' Vacuum Orb sucks half as long, no lock afterwards")
	SetBonuses.set_active(["RisingPhoenix"])
	check(near(Skills.fire_lifetime(), base["fire_time"] * 0.75), "Rising Phoenix: the demons' Hellfire burns 75% as long")
	SetBonuses.set_active(["TheoDemon"])
	check(near(Skills.word_range(), base["word_range"] * 0.75), "The Griefer: the angels' Holy Word reaches 75% as far")
	SetBonuses.set_active(["DeepLure"])
	check(Skills.stomp_damage(0.0, Skills.STOMP_BASE_HEIGHT) == roundi(base["stomp_damage"] * 0.75), "Deep Lure: Cloud Stomp does 75%")
	var vesper := set_of("DeepLure", "demon")
	vesper["head"] = "DeepLureVesper"
	vesper["crown"] = Characters.set_crown("DeepLureVesper")
	check(SetBonuses.compute([["demon", vesper]]) == ["DeepLure"], "Vesper's head on the Deep Lure set counts as Deep Lure's")

	# ---- every bonus moves its numbers, the right way ----
	for id in SetBonuses.BONUSES:
		var b: Dictionary = SetBonuses.BONUSES[id]
		SetBonuses.set_active([id])
		var now := values()
		for k in b.get("mult", {}):
			var want: float = base[k] * float(b["mult"][k])
			check(now.has(k) and (near(now[k], want) or near(now[k], roundf(want))),
					"%s: %s %.3f -> %.3f (x%s)" % [id, k, base[k], now.get(k, -1.0), str(b["mult"][k])])
		for k in b.get("plus", {}):
			check(now.has(k) and near(now[k], base[k] + float(b["plus"][k])), "%s: %s %.2f -> %.2f (+%s)" % [id, k, base[k], now.get(k, -1.0), str(b["plus"][k])])
		var changed := 0
		for k in base:
			if not near(base[k], now[k]):
				changed += 1
		check(changed == b.get("mult", {}).size() + b.get("plus", {}).size(), "%s changes only its own numbers (%d)" % [id, changed])
		check(SetBonuses.lines().size() == 1 and SetBonuses.lines()[0].contains(str(Characters.tall_info(id)[1])),
				"%s's HUD line names the set: %s" % [id, SetBonuses.lines()[0]])

	# ---- Fear's panic, as the angel gets it (scare() caps what it's told: that cap used to cut the Bog Brute's off) ----
	var stub := StubMain.new()
	stub.player = Player.new()
	stub.player.role = "angel"
	var net := NetGame.new()
	net.main = stub
	# (the three ways it arrives)
	var ways := {"in practice": stub.player.scare, "the host's own angel": func(from: Vector3, secs: float): net.scare_player(1, from, secs),
			"a joined player": net.s_scared}
	for rule in [1.0, 2.0]:
		GameRules.current["fear_time"] = rule
		for c in [[[], 1.0], [["BogBrute"], 1.5], [["Harpist"], 0.75], [["Harpist", "BogBrute"], 1.125]]:
			SetBonuses.set_active(c[0])
			for w in ways:
				var want: float = Skills.FEAR_TIME * rule * c[1]
				stub.player.feared = 0.0
				ways[w].call(Vector3.ZERO, Skills.fear_time())
				check(near(stub.player.feared, want), "Fear (rule x%.0f), sets %s, %s: panics %.2f s (%.2f)" % [rule, str(c[0]), w, want, stub.player.feared])
		# a cheating or broken sender still can't hold an angel for longer than the biggest bonus allows
		for w in ways:
			stub.player.feared = 0.0
			ways[w].call(Vector3.ZERO, 999.0)
			check(near(stub.player.feared, Skills.FEAR_TIME * rule * 1.5), "Fear (rule x%.0f), told 999 s, %s: no more than %.2f s (%.2f)" % [rule, w, Skills.FEAR_TIME * rule * 1.5, stub.player.feared])
	GameRules.current = GameRules.standard()
	GameRules.current["set_bonuses"] = false
	stub.player.feared = 0.0
	stub.player.scare(Vector3.ZERO, 999.0)
	check(near(stub.player.feared, Skills.FEAR_TIME), "set bonuses off: no more than the plain length (%.2f)" % stub.player.feared)
	GameRules.current = GameRules.standard()

	# ---- Blinding Powder, as the angel gets it (Dec 23; the Prismatic Seraph's since Dec 29): the host works out both lengths and sends them, so
	# the angel's own game must come out at the host's numbers whatever list it has itself ----
	var blind_ways := {"in practice": stub.player.blind, "the host's own angel": func(hold: float, fade: float): net.blind_player(1, hold, fade),
			"a joined player": net.s_blind}
	for rule in [1.0, 2.0]:
		GameRules.current["blind_hold"] = rule
		GameRules.current["blind_fade"] = rule
		for c in [[[], 1.0], [["PrismaticSeraph"], 0.75], [["PrismaticSeraph", "Harpist"], 0.75]]:
			SetBonuses.set_active(c[0])
			var hold := Skills.blind_hold()
			var fade := Skills.blind_fade()
			check(near(hold, Skills.BLIND_HOLD * rule * c[1]) and near(fade, Skills.BLIND_FADE * rule * c[1]),
					"Blinding Powder (rule x%.0f), sets %s: %.2f s of white, %.2f s to come back" % [rule, str(c[0]), hold, fade])
			SetBonuses.set_active([])   # (the angel's game hasn't heard of the set)
			for w in blind_ways:
				stub.player.blinded = 0.0
				blind_ways[w].call(hold, fade)
				check(near(stub.player.blinded, hold + fade) and near(stub.player.blind_fade, fade),
						"...%s: blinded for the host's %.2f s, not one of its own (%.2f)" % [w, hold + fade, stub.player.blinded])
	GameRules.current = GameRules.standard()
	GameRules.current["set_bonuses"] = false
	SetBonuses.active = ["PrismaticSeraph"]
	check(near(Skills.blind_hold(), Skills.BLIND_HOLD) and near(Skills.blind_fade(), Skills.BLIND_FADE), "set bonuses off: Blinding Powder blinds for its plain length")
	GameRules.current = GameRules.standard()
	SetBonuses.set_active(["PrismaticSeraph"])
	check(SetBonuses.rows() == [["angel", "Prismatic Seraph", "the demons' Blinding Powder blinds for 25% less time"]], "the Tab roster names it (%s)" % str(SetBonuses.rows()))
	# (the two have swapped, Ted, Dec 29: "interchange the aura effect buffs for the Master Crafter and the Prismatic Seraph")
	SetBonuses.set_active(["TheoAngel"])
	check(near(Skills.cooldown("cherub"), base["cd_cherub"] * 0.75) and near(Skills.blind_hold(), Skills.BLIND_HOLD)
			and SetBonuses.rows() == [["angel", "Master Crafter", "Alarm Cherub cooldown 25% shorter"]], "the Master Crafter: Alarm Cherub back sooner, and Blinding Powder as it is (%s)" % str(SetBonuses.rows()))
	# ---- Dec 31: the two djinn, the Valkyrie and the Siren ----
	SetBonuses.set_active([])
	check(near(Skills.scald_regen(), Skills.SCALD_REGEN) and near(Skills.scald_time(), Skills.SCALD_TIME), "Liquid Fire as tuned with no set in play")
	SetBonuses.set_active(["DjinnAngel"])
	check(near(Skills.scald_regen(), Skills.SCALD_REGEN) and near(Skills.scald_time(), Skills.SCALD_TIME * 0.75), "the Blessed Djinn: Blessing is slow for a shorter time, and no less slow")
	SetBonuses.set_active(["DjinnDemon"])
	check(near(Skills.blind_hold(), Skills.BLIND_HOLD * 1.25) and near(Skills.blind_fade(), Skills.BLIND_FADE * 1.25), "the Cursed Djinn: Blinding Powder holds and fades 25% longer")
	SetBonuses.set_active(["DjinnDemon", "PrismaticSeraph"])
	check(near(Skills.blind_hold(), Skills.BLIND_HOLD * 1.25 * 0.75), "...and the Prismatic Seraph's works against it (%.2f s)" % Skills.blind_hold())
	SetBonuses.set_active(["Valkyrie"])
	check(near(Skills.fear_radius(), Skills.FEAR_RADIUS * 0.75) and near(Skills.fear_time(), base["fear_time"]), "the Valkyrie: Fear reaches less far, and lasts as long as ever")
	SetBonuses.set_active(["Siren"])
	check(near(Skills.minion_lifetime(), Skills.MINION_LIFETIME * 1.5) and near(Skills.cooldown("minion"), base["cd_minion"]), "the Siren: a Minion lasts half as long again, and comes back no sooner")
	for id in ["DjinnAngel", "DjinnDemon", "Valkyrie", "Siren"]:
		GameRules.current["set_bonuses"] = false
		SetBonuses.active = [id]
		check(near(Skills.scald_time(), base["scald_time"]) and near(Skills.blind_hold(), base["blind_hold"]) and near(Skills.fear_radius(), base["fear_radius"]) and near(Skills.minion_lifetime(), base["minion_time"]),
				"set bonuses off: %s changes nothing" % id)
		GameRules.current["set_bonuses"] = true
	stub.player.free()
	net.free()
	stub.free()

	# ---- the network list ----
	check(SetBonuses.clean(["Bogus", 5, "BogBrute", null, "BogBrute", "InfernalDragon"]) == ["InfernalDragon", "BogBrute"],
			"clean(): known ids only, once each, in order")
	check(SetBonuses.clean("InfernalDragon").is_empty() and SetBonuses.clean(null).is_empty(), "clean(): junk is an empty list")

	# ---- the Stained-glass Saint: its wearer alone ----
	var saint := set_of("GlassSaint", "angel")
	var plain := Characters.default_outfit("angel")
	var people := [[1, "angel", saint, Vector3.ZERO, true], [2, "angel", plain, Vector3.ZERO, true],
			[3, "demon", dragon, Vector3(3, 0, 0), true], [4, "angel", saint, Vector3(100, 0, 0), true]]
	var hidden := [[Vector3(3, 0, 0), true], [Vector3(0, 0, 5), false], [Vector3(30, 0, 0), true]]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	SetBonuses.set_active(SetBonuses.compute(people.map(func(p): return [p[1], p[2]])))
	check(SetBonuses.active.has("GlassSaint") and SetBonuses.active.has("InfernalDragon"), "the Saint and the Dragon are in play")
	var plan := SetBonuses.shimmer_plan(people, hidden, rng)
	check(plan.keys() == [1], "only the Saint's wearer near an invisible demon gets a shimmer (%s)" % str(plan.keys()))
	if plan.has(1):
		var pts: PackedVector3Array = plan[1]
		check(pts.size() == 1, "one shimmer: the disguised one and the one 30 m off are left out (%d)" % pts.size())
		check(pts.size() == 1 and pts[0].distance_to(Vector3(3, 0, 0)) <= SetBonuses.SAINT_JITTER * 1.5 and pts[0] != Vector3(3, 0, 0),
				"a rough place near it, never the exact spot")
	check(not plan.has(2) and not plan.has(3), "a plain angel and the demons get nothing")
	people[1] = [2, "angel", saint, Vector3.ZERO, true]
	check(SetBonuses.shimmer_plan(people, hidden, rng).keys().size() == 2, "a second Saint wearer gets their own")
	check(SetBonuses.shimmer_plan(people, [], rng).is_empty(), "nobody invisible: nothing sent")
	GameRules.current["set_bonuses"] = false
	check(SetBonuses.shimmer_plan(people, hidden, rng).is_empty(), "rule off: no shimmer for anyone")
	GameRules.current = GameRules.standard()
	SetBonuses.set_active(["InfernalDragon"])
	check(SetBonuses.shimmer_plan(people, hidden, rng).is_empty(), "the Saint not in this round's list: no shimmer")
	var demon_saint := people.duplicate()
	demon_saint[0] = [1, "demon", saint, Vector3.ZERO, true]
	SetBonuses.set_active(["GlassSaint"])
	check(not SetBonuses.shimmer_plan(demon_saint, hidden, rng).has(1), "a demon never gets one")

	# the wearer's screen: the shimmer shows, then fades away without updates
	var root3 := Node3D.new()
	get_root().add_child(root3)
	SetBonuses.show_shimmer(root3, PackedVector3Array([Vector3(3, 0, 0)]))
	var node: Node3D = SetBonuses._shimmer
	check(is_instance_valid(node) and node.call("shown") == 1, "the wearer's game shows one shimmer")
	for i in 10:
		node.call("step", 0.1)
	var mi := node.get_child(0) as MeshInstance3D
	check(mi != null and mi.visible and mi.global_position.distance_to(Vector3(3, 0, 0)) < 0.01, "...where the host said, visible")
	for i in 30:
		node.call("step", 0.1)
	check(node.call("shown") == 0, "...and gone once the updates stop")
	SetBonuses.set_active([])
	check(not is_instance_valid(SetBonuses._shimmer) or SetBonuses._shimmer.is_queued_for_deletion(), "a new round clears it")

	# ---- the Lantern Guide ----
	var guide := set_of("LanternGuide", "angel")
	var lp := [[1, "angel", guide, Vector3(10, 0, 0), true], [2, "angel", plain, Vector3.ZERO, true], [3, "demon", dragon, Vector3(50, 0, 0), true]]
	SetBonuses.set_active(SetBonuses.compute(lp.map(func(p): return [p[1], p[2]])))
	var spots := SetBonuses.lantern_spots(lp)
	check(spots == [Vector3(10, 0, 0)], "the Lantern Guide's wearer is the only light (%s)" % str(spots))
	check(SetBonuses.near_lantern(spots, Vector3(14, 0, 0)) and not SetBonuses.near_lantern(spots, Vector3(0, 0, 0)),
			"a minion 4 m from the guide fades, one 10 m off doesn't")
	SetBonuses.set_active(["InfernalDragon"])
	check(SetBonuses.lantern_spots(lp).is_empty(), "the guide not in this round's list: no light")

	SetBonuses.set_active([])
	root3.free()
	print("%d failure(s)" % failures)
	quit(1 if failures > 0 else 0)
