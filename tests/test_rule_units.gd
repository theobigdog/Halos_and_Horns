# The Custom rules in real units (scripts/rule_units.gd; Ted, Jan 1 2027: "show actual units, rather than just x1"): every rule has one, the
# numbers are the ones the game plays with, every click lands on what it says, and nothing is lost between what one sees and what is kept.
#   godot --headless --fixed-fps 60 -s res://tests/test_rule_units.gd
extends SceneTree

const GameRules = preload("res://scripts/game_rules.gd")
const HostSets = preload("res://scripts/host_sets.gd")
const Skills = preload("res://scripts/skills.gd")
const PowerUps = preload("res://scripts/powerups.gd")
const Units = preload("res://scripts/rule_units.gd")
const Player = preload("res://scripts/player.gd")

var passed := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failures += 1
	print("%s %s" % ["PASS " if ok else "FAIL ", what])


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var rules := GameRules.RULES
	var times: Array = rules.keys().filter(func(k): return rules[k][7] == "x")
	check(times.filter(func(k): return not Units.has(k)).is_empty(), "every one of the %d multiplying rules has a unit %s" % [times.size(), times.filter(func(k): return not Units.has(k))])
	check(Units.all().keys().all(func(k): return k in times), "...and no other rule")
	var x := RegEx.create_from_string("\\bx[0-9]")
	check(rules.keys().filter(func(k): return x.search(rules[k][8]) != null or x.search(GameRules.show_value(k, rules[k][6])) != null).is_empty(), "nothing says x1 any more")

	var bad := []
	for k in times:
		var u: Array = Units.all()[k]
		var r := Units.reach(k)
		if GameRules.exactly(rules[k][6]) != float(rules[k][6]) or Units.kept(k, r[3]) != float(rules[k][6]):
			bad.append("%s: its standard comes back as %s" % [k, Units.kept(k, r[3])])
		if absf(r[3] - float(rules[k][6]) * float(u[1])) > 0.0001:
			bad.append("%s: its standard is no round number (%s)" % [k, float(rules[k][6]) * float(u[1])])
		if r[0] >= r[1] or Units.kept(k, r[0]) < rules[k][3] - 0.0001 or Units.kept(k, r[1]) > rules[k][4] + 0.0001:
			bad.append("%s: %s to %s is more than its rule allows" % [k, r[0], r[1]])
		var at: float = r[0]
		while at <= r[1] + 0.001:   # (shown, kept, sent and shown again)
			var back: float = GameRules.clean(JSON.parse_string(JSON.stringify(GameRules.clean({k: Units.kept(k, at)}))))[k]
			if absf(Units.real(k, back) - at) > 0.006 or back != Units.kept(k, at):
				bad.append("%s: %s comes back as %s" % [k, at, Units.real(k, back)])
			at += u[2]
	check(bad.is_empty(), "each standard is a round number and stays one, each click says what it is and is kept so %s" % [bad.slice(0, 5)])
	check(GameRules.is_standard(JSON.parse_string(JSON.stringify(GameRules.standard()))), "the standard rules, saved and read again, are still standard")

	# what the game makes of it
	var p: Node = Player.new()
	var g: float = ProjectSettings.get_setting("physics/3d/default_gravity") * p.tuning["gravity_scale"]
	check(absf(pow(p.tuning["jump_velocity"], 2) / g / 2.0 - Units.JUMP) < 0.05 and absf(pow(Skills.LEAPER_JUMP, 2) / g / 2.0 - Units.LEAP) < 0.1, "a jump and a leap go as high as it says (%.2f, %.2f m)" % [pow(p.tuning["jump_velocity"], 2) / g / 2.0, pow(Skills.LEAPER_JUMP, 2) / g / 2.0])
	check(p.tuning["dash_speed"] == Units.DASH, "the dash's speed is the player's own")
	p.free()
	bad = []
	var real := {"cd_fire": func(): return Skills.cooldown("fire"), "cd_leap": func(): return Skills.cooldown("leap"), "hc_fear": func(): return Skills.hatred_cost("fear"), "word_range": Skills.word_range,
			"word_stun": Skills.word_stun, "fire_time": Skills.fire_lifetime, "fear_radius": Skills.fear_radius, "pour_size": Skills.pour_radius, "stomp_radius": Skills.stomp_radius,
			"stomp_props": Skills.stomp_prop_radius, "minion_time": Skills.minion_lifetime, "teleport_range": Skills.teleport_range, "blind_hold": Skills.blind_hold, "vanish_time": PowerUps.vanish_time,
			"burst_radius": PowerUps.burst_radius, "pu_time": func(): return PowerUps.duration("quick_run")}
	for k in real:
		for end in [0, 1, 3]:
			var want: float = Units.reach(k)[end]
			GameRules.current = GameRules.clean({k: Units.kept(k, want)})
			if absf(float(real[k].call()) - want) > 0.01:
				bad.append("%s: %s, played %s" % [k, want, real[k].call()])
	GameRules.current = GameRules.standard()
	check(bad.is_empty(), "%d of them asked of the game itself: what one sees is what is played %s" % [real.size(), bad])

	check(GameRules.show_value("pu_life", 1.0) == "40 s" and GameRules.show_value("cd_teleport", 1.0) == "12.5 s" and GameRules.show_value("demon_size", 1.1) == "66%" and GameRules.show_value("angel_share", 0.5) == "50%" \
			and GameRules.show_value("hc_teleport", 3.0) == "100" and GameRules.show_value("throw_speed", 1.0) == "80 m/s", "how it is written")
	var words := "\n".join(HostSets.in_words(HostSets.whole({"rules": {"pu_life": 0.5, "angel_share": 0.25}})))
	check("20 s instead of 40 s" in words and "25% instead of 50%" in words, "What's different here: %s" % words.replace("\n", "; "))
	print("%d passed, %d failed" % [passed, failures])
	quit(1 if failures > 0 else 0)
