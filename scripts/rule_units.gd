# What a Custom rule is in real units (Ted, Jan 1 2027: "change as many as possible to show actual units, rather than just x1"). The rules
# themselves stay multipliers, in the saved houses and in what is sent (1.0 is as tuned: game_rules.gd); only what one sees and clicks
# through is worked out here, from the very numbers the game plays with, so it can't go stale.
# A new "x" rule: one line in _make(): key -> [what stands behind the number, what x1 is, one click].
extends RefCounted

const GameRules = preload("res://scripts/game_rules.gd")
const Skills = preload("res://scripts/skills.gd")
const PowerUps = preload("res://scripts/powerups.gd")
const PropLib = preload("res://scripts/prop_library.gd")

const S := " s"
const M := " m"
const MS := " m/s"
const EACH := "/s"     # points of a bar of 100 in a second
const PART := "%"
const JUMP := 1.2      # m: how high an ordinary jump goes, and a Leap of Faith (the rules scale the height; tests/test_rule_units.gd works it out)
const LEAP := 5.4
const DASH := 22.0     # m/s (player.gd's tuning, "dash_speed")

static var _all := {}


static func all() -> Dictionary:
	if _all.is_empty():
		_all = _make()
	return _all


static func has(k: String) -> bool:
	return all().has(k)


static func _make() -> Dictionary:
	var P: GDScript = load("res://scripts/player.gd")
	var out := {
		# ---------------- General
		"gravity": [PART, 100.0, 10.0], "blast": [M, PropLib.PropAnims.KABOOM_RADIUS, 1.0], "brush": [PART, 100.0, 10.0], "knock": [PART, 100.0, 25.0],
		"lean_boost": [PART, 100.0, 25.0],
		# ---------------- Demons
		"demon_health": ["", float(PropLib.max_hp("")), 10.0], "demon_size": [PART, 60.0, 2.0], "demon_speed": [MS, PropLib.DEMON_FORM_SPEED, 0.25],
		"demon_jump": [M, JUMP, 0.1], "demon_sprint": [EACH, P.SPRINT_REGEN, 2.0], "hatred_regen": [EACH, P.HATRED_REGEN, 0.5],
		"fly_drain": [EACH, P.HATRED_FLY_DRAIN, 2.0], "fly_sprint": [EACH, P.SPRINT_DRAIN, 11.0], "fly_lift": [PART, 100.0, 10.0], "fly_rise": [MS, P.FLY_MAX_RISE, 1.0],
		"demon_pitch": [PART, 100.0, 5.0],
		# ---------------- Angels
		"damage": [PART, 100.0, 25.0], "blessing_damage": ["", float(Skills.BLESSING_DAMAGE), 2.0], "throw_cost": ["", P.THROW_COST, 1.0],
		"throw_regen": [EACH, P.THROW_REGEN, 2.0], "throw_speed": [MS, P.PROJECTILE_SPEED, 5.0], "throw_drop": [PART, 100.0, 25.0],
		"angel_speed": [MS, P.ANGEL_SPEED, 0.25], "angel_jump": [M, JUMP, 0.1], "angel_sprint": [EACH, P.SPRINT_REGEN, 2.0], "angel_size": [PART, 100.0, 5.0],
		"angel_pitch": [PART, 100.0, 5.0], "bonk_bonus": [S, 10.0, 1.0],
		# ---------------- Angel skills
		"dash_speed": [MS, DASH, 2.0], "dash_damage": ["", float(Skills.DASH_DAMAGE), 2.0], "dash_push": [M, Skills.DASH_PUSH, 0.5],
		"cherub_radius": [M, Skills.CHERUB_RADIUS, 0.5], "cherub_time": [S, Skills.CHERUB_LIFETIME, 1.0],
		"vacuum_radius": [M, Skills.VACUUM_RADIUS, 0.5], "vacuum_time": [S, Skills.VACUUM_TIME, 0.5], "vacuum_pull": [MS, Skills.VACUUM_PULL, 0.5],
		"vacuum_drain": ["", Skills.VACUUM_HATRED_DRAIN, 5.0], "vacuum_lock": [S, Skills.VACUUM_LOCKOUT, 0.5],
		"leap_jump": [M, LEAP, 0.5], "stomp_damage": ["", float(Skills.STOMP_DAMAGE), 2.0], "stomp_damage_grow": [PART, 100.0, 25.0],
		"stomp_radius": [M, Skills.STOMP_RADIUS, 0.5], "stomp_radius_grow": [PART, 100.0, 25.0], "stomp_props": [M, Skills.STOMP_RADIUS * 1.2, 0.5],
		"stomp_props_grow": [PART, 100.0, 25.0], "stomp_sound": [PART, 100.0, 25.0], "stomp_sound_grow": [PART, 100.0, 25.0],
		"stomp_push": [M, Skills.STOMP_PUSH, 0.5], "stomp_stun": [S, Skills.STOMP_STUN, 0.25],
		"scripture_damage": ["", float(Skills.SCRIPTURE_DAMAGE), 2.0], "smite_damage": ["", float(Skills.SMITE_DAMAGE), 2.0],
		"smite_radius": [M, Skills.SMITE_RADIUS, 0.5], "smite_lock": [S, Skills.SMITE_LOCKOUT, 0.5],
		"word_range": [M, Skills.WORD_RANGE, 5.0], "word_stun": [S, Skills.WORD_STUN, 0.1],
		"kick_damage": ["", float(Skills.KICK_DAMAGE), 2.0], "kick_push": [M, Skills.KICK_PUSH, 1.0], "kick_range": [M, Skills.KICK_RANGE, 0.3], "kick_slam": ["", float(Skills.KICK_SLAM), 2.0],
		"hover_time": [S, Skills.HOVER_TIME, 0.5], "hover_rise": [M, Skills.HOVER_RISE, 0.5],
		"chains_reach": [M, Skills.CHAINS_REACH, 2.0], "chains_radius": [M, Skills.CHAINS_RADIUS, 0.5], "chains_time": [S, Skills.CHAINS_TIME, 0.5], "chains_slow": [PART, Skills.CHAINS_SLOW * 100.0, 5.0],
		"neutralize_range": [M, Skills.NEUTRALIZE_RANGE, 1.0], "neutralize_exhaust": [S, Skills.NEUTRALIZE_EXHAUST, 0.5],
		"melee_damage": ["", float(Skills.MELEE_DAMAGE), 3.0],
		# ---------------- Demon skills
		"minion_time": [S, Skills.MINION_LIFETIME, 2.0], "minion_health": [PART, Skills.MINION_HEALTH * 100.0, 10.0], "teleport_range": [M, Skills.TELEPORT_RANGE, 2.0],
		"fire_radius": [M, Skills.FIRE_RADIUS, 0.2], "fire_time": [S, Skills.FIRE_LIFETIME, 1.0], "splash_size": [PART, 100.0, 25.0], "splash_time": [PART, 100.0, 25.0],
		"fire_linger": [S, Skills.FIRE_LINGER, 0.5], "fire_slow": [PART, 100.0 - Skills.FIRE_SLOW * 100.0, 10.0], "fire_hatred": [EACH, Skills.NAUGHTY_FIRE_PER_SEC, 1.0],
		"fire_drain_rate": [EACH, Skills.FIRE_BLESSING_BURN, 5.0], "fear_radius": [M, Skills.FEAR_RADIUS, 1.0], "fear_time": [S, Skills.FEAR_TIME, 0.5],
		"pour_time": [S, Skills.POUR_TIME, 0.5], "pour_size": [M, Skills.POUR_RADIUS, 0.1], "pour_life": [S, Skills.POUR_LIFETIME, 1.0],
		"scald_time": [S, Skills.SCALD_TIME, 0.5], "scald_slow": [PART, 100.0 - Skills.SCALD_REGEN * 100.0, 5.0],
		"powder_size": [M, Skills.POWDER_RADIUS, 0.5], "powder_life": [S, Skills.POWDER_LIFETIME, 1.0], "blind_hold": [S, Skills.BLIND_HOLD, 0.2],
		"blind_fade": [S, Skills.BLIND_FADE, 0.5],
		"hound_time": [S, Skills.HOUND_TIME, 0.5], "hound_speed": [PART, (Skills.HOUND_SPEED - 1.0) * 100.0, 5.0], "guise_time": [S, Skills.GUISE_TIME, 1.0],
		# ---------------- Power-ups
		"pu_rate": [PART, 100.0, 25.0], "pu_life": [S, PowerUps.LIFETIME, 5.0], "pu_time": [S, PowerUps.DURATION["quick_run"], 1.0],
		"surge_strength": [EACH, P.HATRED_REGEN * PowerUps.FAST_HATRED_MULT, 4.0], "heal_amount": [PART, PowerUps.HEAL_AMOUNT * 100.0, 10.0],
		"vanish_time": [S, Skills.VANISH_TIME, 0.5], "burst_radius": [M, PowerUps.FIRE_BURST_RADIUS, 0.5],
	}
	for k: String in GameRules.RULES:
		if k.begins_with("cd_"):
			var secs: float = Skills.SKILLS[k.trim_prefix("cd_")]["cooldown"]
			out[k] = [S, secs, 0.25 if secs < 2.0 else 0.5 if secs <= 5.0 else 1.0]
		elif k.begins_with("hc_"):
			out[k] = ["", float(Skills.SKILLS[k.trim_prefix("hc_")]["hatred"]), 5.0]
	return out


# The rule's number as one sees it (0.5 -> 20 for the 40 s a pickup lies around).
static func real(k: String, v: float) -> float:
	return snappedf(v * all()[k][1], 0.01)


# ...and back to what is kept.
static func kept(k: String, shown: float) -> float:
	return GameRules.exactly(shown / all()[k][1])


# [least, most, one click, standard], in its unit: on round numbers, as far as they lie within what the rule allows.
static func reach(k: String) -> Array:
	var r: Array = GameRules.RULES[k]
	var by: float = all()[k][2]
	var usual := real(k, r[6])
	var least := ceilf(real(k, r[3]) / by - 0.001) * by
	var most := floorf(real(k, r[4]) / by + 0.001) * by
	if k.begins_with("hc_"):
		most = minf(most, Skills.FULL_BAR)   # (it never costs more than a full bar)
	return [minf(least, usual), maxf(most, usual), by, usual]


static func show(k: String, v: float) -> String:
	var n := real(k, v)
	if k.begins_with("hc_"):
		n = minf(n, Skills.FULL_BAR)
	return ("%.2f" % n).rstrip("0").rstrip(".") + all()[k][0]
