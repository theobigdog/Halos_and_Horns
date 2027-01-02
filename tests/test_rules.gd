# Every Custom rule (game_rules.gd), set to the lowest and the highest its slider goes:
#   godot --headless --fixed-fps 60 -s res://tests/test_rules.gd
# 1. The value survives being saved and sent, and nothing past the ends gets through.
# 2. The number the game really uses follows it. Each rule has a line in the tables below saying how to read that
#    number: off the function the game calls, or, where the rule is used in the middle of something, by doing that
#    thing (walking, jumping, throwing, kicking a demon) and measuring what came of it. A new rule needs a line too:
#    the suite fails until it has one.
# 3. Whole practice rounds with every rule at its lowest, then its highest: every skill, power-up, throw and disguise,
#    with nobody ending up off the map and no errors.
extends SceneTree

const HostSets = preload("res://scripts/host_sets.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Brush = preload("res://scripts/brush.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const MapData = preload("res://scripts/map_data.gd")
const NetGame = preload("res://scripts/net_game.gd")
const PowerUps = preload("res://scripts/powerups.gd")
const Projectile = preload("res://scripts/projectile.gd")
const SetBonuses = preload("res://scripts/set_bonuses.gd")
const Skills = preload("res://scripts/skills.gd")
const BonkBonus = preload("res://scripts/bonk_bonus.gd")
const Taunts = preload("res://scripts/taunts.gd")
const TeamLean = preload("res://scripts/team_lean.gd")

# How a number should follow its rule.
const SCALES := "in step"   # twice the rule, twice the number
const UP := "up"            # only: a higher rule, a higher number
const DOWN := "down"        # ...a lower one
const WHOLE := 0.51         # (slack for a number the game rounds)

const SPOT := Vector3(0, 0.1, 20)   # where we stand on the bare test map, facing -z
const LOTS := 100000                # health for a demon that must not be caught while we measure
# A rule that does nothing unless another is on.
const ALSO := {"fire_drain_rate": {"fire_drain": true}}

var main: Node
var player: Node
var failures := 0
var errors := Errors.new()


# Every error while this runs: a script error ends only the function it is in, so a broken rule may show no other way.
class Errors extends Logger:
	var seen := []
	var lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _notify: bool,
			error_type: int, _traces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		lock.lock()
		seen.append("%s:%d %s: %s %s" % [file, line, function, code, rationale])
		lock.unlock()

	func take() -> Array:
		lock.lock()
		var out := seen
		seen = []
		lock.unlock()
		return out


# As much of net_game.gd as the vacuum needs: we are the one demon in reach. (A practice demon has no Hatred to drain.)
class FakeNet extends Node:
	var is_host := true
	var minions := {}
	var demon: Node3D
	var told := []   # what the demon was sent: [Hatred drained, seconds without skills]

	func demon_nodes() -> Array:
		return [demon]

	func affect_node(_node: Node3D, _target: Vector3, drain: float, lockout: float, _label: String) -> void:
		told = [drain, lockout]


func _initialize() -> void:
	seed(int(OS.get_environment("TEST_SEED")) if OS.get_environment("TEST_SEED") != "" else 20261222)
	OS.add_logger(errors)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


# ---------------- doing things to measure ----------------

# Standing still in the open, facing -z, with everything full.
func stand(at := SPOT) -> void:
	player.test_input = {}
	player.clear_dash()
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.pivot.rotation = Vector3.ZERO
	player.hatred = player.HATRED_MAX
	player.throw_stamina = player.THROW_STAMINA_MAX
	player.sprint_stamina = player.SPRINT_MAX
	player.burning = 0.0
	player.feared = 0.0
	player.stunned = 0.0
	player.skill_lock = 0.0
	await frames(6)


func walk_speed(on_fire := false) -> float:
	for b in get_nodes_in_group("demon"):
		b.free()   # (nobody in the way)
	await stand()
	if on_fire:
		player.burning = 5.0
	player.test_input = {"dir": Vector2(0, -1)}
	await frames(45)
	var v := Vector2(player.velocity.x, player.velocity.z).length()
	await stand()
	return v


# How high a jump goes, near enough: the take-off speed squared.
func jump_height() -> float:
	await stand()
	player.test_input = {"jump": true}
	var top := 0.0
	for i in 5:
		await physics_frame
		top = maxf(top, player.velocity.y)
		player.test_input = {"jump": false}
	await stand()
	return top * top


func fall_speed() -> float:   # after a third of a second
	await stand(SPOT + Vector3.UP * 20.0)
	player.velocity = Vector3.ZERO
	await frames(20)
	var v: float = -player.velocity.y
	await stand()
	return v


# Flying up off the ground for half a second: [how high, the Hatred it took].
func fly_up() -> Array:
	await stand()
	var y: float = player.global_position.y
	player.hatred = 60.0
	player.test_input = {"fly": true}
	await frames(30)
	var out := [player.global_position.y - y, 60.0 - player.hatred]
	await stand()
	return out


func climb_speed() -> float:   # (already going up faster than anyone may: held to the top speed at once)
	await stand(SPOT + Vector3.UP * 5.0)
	player.test_input = {"fly": true}
	player.velocity = Vector3(0, 60, 0)
	await frames(2)
	var v: float = player.velocity.y
	await stand()
	return v


func hatred_back() -> float:
	await stand()
	player.hatred = 10.0
	await frames(30)
	return player.hatred - 10.0


# Running stamina over half a second: used up while running and flying, or coming back.
func sprint_used_flying() -> float:
	await stand()
	player.flying = true
	player._update_sprint(0.5, true)
	player.flying = false
	return player.SPRINT_MAX - player.sprint_stamina


func sprint_back() -> float:
	await stand()
	player.sprint_stamina = 30.0
	player._sprint_exhausted = false
	player._sprint_regen_wait = 0.0
	player._update_sprint(0.5, false)
	return player.sprint_stamina - 30.0


func blessing_back() -> float:
	await stand()
	player.throw_stamina = 10.0
	player._throw_regen_wait = 0.0
	player.exhausted = 0.0
	player.scalded = 0.0
	player._update_throw_stamina(0.5)
	return player.throw_stamina - 10.0


# One throw: [the stamina it took, how fast it left, how hard it drops].
func throw() -> Array:
	await stand()
	player.exhausted = 0.0
	player._throw_cooldown = 0.0
	if not player.try_throw():
		return [NAN, NAN, NAN]
	var p: Node = player.get_parent().get_child(-1)
	var out := [player.THROW_STAMINA_MAX - player.throw_stamina, (p.velocity - Vector3.UP * 0.6).length(), p.gravity]
	p.queue_free()
	return out


# A demon that can't be caught, of its own, `ahead` metres in front of us (the last one goes).
func demon_ahead(ahead: float) -> Node3D:
	for b in get_nodes_in_group("demon"):
		b.free()
	await stand()
	main._spawn_bot("barrel", SPOT + Vector3(0, -0.1, -ahead))
	var bot: Node3D = main.round_root.get_child(-1)
	bot.health = LOTS
	await frames(2)
	return bot


func hit_demon(damage: int) -> float:
	var bot := await demon_ahead(3.0)
	bot.take_hit(damage)
	return LOTS - bot.health


# A Holy Kick: [the damage, how far the demon went].
func kick() -> Array:
	var bot := await demon_ahead(1.6)
	var from := bot.global_position
	main.authority_skill(player, 0, "kick", player.global_position + Vector3.UP * 1.4, Vector3(0, 0, -1), Vector3.ZERO, -1)
	await frames(30)
	return [LOTS - bot.health, Vector2(bot.global_position.x - from.x, bot.global_position.z - from.z).length()]


func smite() -> float:   # (right where the book lands)
	var bot := await demon_ahead(6.0)
	main._smite(player, bot.global_position)
	return LOTS - bot.health


func scripture() -> float:
	var book: Node = main._spawn_scripture(SPOT + Vector3.UP * 5.0, Vector3(0, 0, -1), true)
	var out: int = book.damage
	book.queue_free()
	return out


func frightened() -> float:   # how long we panic for when a demon uses Fear near us
	await stand()
	player.scare(SPOT + Vector3(0, 0, -3), Skills.fear_time())
	var out: float = player.feared
	player.feared = 0.0
	return out


func prop_shove() -> float:
	main._spawn_prop("crate", SPOT + Vector3(12, 0, 0), Vector3.ZERO)
	var crate: Node3D = main.props[-1]
	main.knock_prop(crate.get_meta("prop_index"), Vector3(4, 0, 0))
	var k := crate.get_node_or_null("Knock")
	var out: float = k.vel.length() if k != null else NAN
	crate.global_position.y -= 50.0   # (out of the way; its number in main.props stays its own)
	return out


# One Hellfire: the first pool and its splashes, as the host keeps them.
func fires() -> Array:
	await stand()
	main._auth_fires.clear()
	main.authority_skill(player, 0, "fire", player.global_position, Vector3(0, 0, -1), Vector3.ZERO, -1)
	var flight: float = main._auth_fires.values()[0]["lit_at"] - main._now()
	main._fire_splash(0, SPOT + Vector3(0, -0.1, -8))   # (by itself it waits till the first one lands)
	var out: Array = main._auth_fires.values()
	await frames(int(flight * 60.0) + 10)   # (that one's own splashes: nobody measured after this should walk into them)
	main._auth_fires.clear()
	return out


func burns_for(fire: Dictionary) -> float:
	return fire["until"] - fire["lit_at"]


func vacuumed() -> Array:   # what a demon caught by a Vacuum Orb is sent: [Hatred drained, seconds without skills]
	await stand()
	var net := FakeNet.new()
	net.demon = player
	main.net = net
	main.mode = "online"
	main._vacuum_pulse(player.global_position + Vector3(0, 0, -1), {}, 0, -1, false)
	main.mode = "practice"
	main.net = null
	var out: Array = net.told if not net.told.is_empty() else [NAN, NAN]
	net.free()
	return out


func still_seconds() -> float:   # how long the host lets a demon sit still before it taunts
	var net := NetGame.new()
	net.main = main
	net.phase = "hunting"
	var out := NAN
	for s in range(5, 131, 5):
		var since := net.now() - s - 0.5
		net.peers = {1: {"name": "x", "role": "demon", "in_round": true, "pos": SPOT, "still_pos": SPOT, "still_since": since,
				"still_warned": true, "last_taunt": since}}
		net._check_still_demons()
		if net.peers[1]["last_taunt"] != since:
			out = s
			break
	net.free()
	return out


func pickup_life() -> float:
	var pu: Node = main.powerups
	pu._drop("demon", PowerUps.DEMON_KINDS[0], SPOT)
	var out: float = pu._auth[pu._counter]["until"] - pu._now()
	pu._remove(pu._counter, false)
	return out


func pickup_clock() -> float:   # how much of the wait for the next one a fifth of a second takes off
	await demon_ahead(8.0)
	var pu: Node = main.powerups
	pu._tick = 0.0
	pu._demon_timer = 1000.0
	pu.decider_tick(0.2)
	return 1000.0 - pu._demon_timer


# The last seconds of a hunt where nobody was caught, so the demons are well ahead: [helps the angels have, how far
# the sky leans].
func leaning() -> Array:
	var was: float = main.time_left
	var bots: int = main.bots_left
	main.bots_left = 5
	main.time_left = 1.0
	TeamLean.begin(5, 1, 1)
	TeamLean._was_hunting = true
	for i in 10:
		TeamLean.main_tick(main, 20.0)
	var out := [TeamLean.helps.size(), absf(main.graphics._lean_target)]
	TeamLean.reset()
	main.graphics.set_team_lean(0.0)
	main.time_left = was
	main.bots_left = bots
	return out


func bonus_seconds() -> float:   # what a set's bonus adds to Fear (0: no bonus)
	SetBonuses.set_active([])
	var plain := Skills.fear_time()
	SetBonuses.set_active(["BogBrute"])
	var out := Skills.fear_time() - plain
	SetBonuses.set_active([])
	return out


func mire(kind: String, who: String) -> float:   # the share of our speed it takes
	return main.SlowGround.takes(main.get_world_3d().direct_space_state, who, MIRES[kind])


func bush_drag() -> float:   # the share of our speed a thick bush takes
	var ball := SphereShape3D.new()
	ball.radius = 0.3
	return Brush.loss_at(main.get_world_3d().direct_space_state, ball, Transform3D(Basis(), BUSH_AT + Vector3.UP))


# ---------------- rule -> [how its number follows it, how to read that number, slack] ----------------

const BUSH_AT := Vector3(-14, 0, 20)
const MIRES := {"hell_lava": Vector3(-14, 0.1, 26), "holy_pool": Vector3(-20, 0.1, 26)}


# Read straight off the function the game calls (these don't care who we are).
func plain_reads() -> Dictionary:
	var m := {}
	for k: String in GameRules.RULES:
		var id := k.substr(3)
		if k.begins_with("cd_"):
			m[k] = [SCALES, func(): return Skills.cooldown(id)]   # (cd_leap goes to its stomp too: checked on its own below)
		elif k.begins_with("hc_"):
			m[k] = [UP, func(): return Skills.hatred_cost(id)]   # (not in step: no use in costing more than a full bar)
	var low := Skills.STOMP_BASE_HEIGHT
	var high := Skills.STOMP_FULL_HEIGHT
	m.merge({
		"blast": [SCALES, func(): return PowerUps.burst_radius()],
		"brush": [UP, bush_drag],
		"lava_slow": [SCALES, func(): return mire("hell_lava", "angel")],   # (really run through: test_slow_ground.gd)
		"holy_slow": [SCALES, func(): return mire("holy_pool", "demon")],
		"knock": [SCALES, prop_shove],
		"angels": [UP, func(): return NetGame.angels_for(12, int(GameRules.current["angels"]))],   # (12 play: their half is 6, so 8 is more. Real rounds: test_room_door.gd)
		"angel_share": [UP, func(): return NetGame.angels_for(16, 0, GameRules.f("angel_share"))],
		"lean_helps": [SCALES, func(): return leaning()[0]],
		"lean_boost": [SCALES, func(): return TeamLean.size("speed")],
		"demon_size": [SCALES, func(): return Bodies.scale_for("demon")],
		"angel_size": [SCALES, func(): return Bodies.scale_for("angel")],
		"demon_pitch": [SCALES, func(): return Taunts.pitch("demon:x")],
		"angel_pitch": [SCALES, func(): return Taunts.pitch("angel:x")],
		"still_taunt": [SCALES, still_seconds],
		"hold_back": [SCALES, func(): return player.hold_to_return()],   # (held for real: test_turn_back.gd)
		"kick_range": [SCALES, func(): return Skills.kick_range()],
		"kick_slam": [SCALES, func(): return Skills.kick_damage(true) - Skills.kick_damage(), WHOLE],   # (a real wall: test_kick_wall.gd)
		"bonk_bonus": [SCALES, func(): return BonkBonus.seconds()],   # (test_bonk_bonus.gd)
		"blessing_damage": [SCALES, func(): return Projectile.blessing_damage(), WHOLE],
		"dash_speed": [SCALES, func(): return Skills.dash_speed_mult()],
		"dash_damage": [SCALES, func(): return Skills.dash_damage(), WHOLE],
		"dash_push": [SCALES, func(): return Skills.dash_push()],
		"cherub_radius": [SCALES, func(): return Skills.cherub_radius()],
		"cherub_time": [SCALES, func(): return Skills.cherub_lifetime()],
		"vacuum_radius": [SCALES, func(): return Skills.vacuum_radius()],
		"vacuum_time": [SCALES, func(): return Skills.vacuum_time()],
		"vacuum_pull": [SCALES, func(): return Skills.vacuum_pull(0.0)],
		"stomp_min_drop": [SCALES, func(): return Skills.stomp_min_drop()],
		"stomp_damage": [SCALES, func(): return Skills.stomp_damage(0.0, low), WHOLE],
		"stomp_damage_grow": [UP, func(): return Skills.stomp_damage(0.0, high)],
		"stomp_radius": [SCALES, func(): return Skills.stomp_radius(low)],
		"stomp_radius_grow": [UP, func(): return Skills.stomp_radius(high)],
		"stomp_props": [SCALES, func(): return Skills.stomp_prop_radius(low)],
		"stomp_props_grow": [UP, func(): return Skills.stomp_prop_radius(high)],
		"stomp_sound": [UP, func(): return Skills.stomp_sound_db(low)],
		"stomp_sound_grow": [UP, func(): return Skills.stomp_sound_db(high)],
		"stomp_push": [SCALES, func(): return Skills.stomp_push()],
		"stomp_stun": [SCALES, func(): return Skills.stomp_stun()],
		"scripture_damage": [SCALES, scripture, WHOLE],
		"smite_radius": [SCALES, func(): return Skills.smite_radius()],
		"smite_lock": [SCALES, func(): return Skills.smite_lockout()],
		"word_range": [SCALES, func(): return Skills.word_range()],
		"word_stun": [SCALES, func(): return Skills.word_stun()],
		"neutralize_range": [SCALES, func(): return Skills.neutralize_range()],
		"neutralize_exhaust": [SCALES, func(): return Skills.exhaust_time()],
		"guise_time": [SCALES, func(): return Skills.guise_time()],
		"hound_time": [SCALES, func(): return Skills.hound_time()],
		"hound_speed": [SCALES, func(): return Skills.hound_speed() - 1.0],
		"chains_reach": [SCALES, func(): return Skills.chains_reach()],
		"chains_radius": [SCALES, func(): return Skills.chains_radius()],
		"chains_time": [SCALES, func(): return Skills.chains_time()],
		"chains_slow": [SCALES, func(): return Skills.chains_slow()],
		"hover_time": [SCALES, func(): return Skills.hover_time()],
		"hover_rise": [SCALES, func(): return Skills.hover_launch(13.0) * Skills.hover_launch(13.0)],
		"melee_damage": [SCALES, func(): return Skills.melee_damage(), WHOLE],
		"minion_time": [SCALES, func(): return Skills.minion_lifetime()],
		"minion_health": [SCALES, func(): return Skills.minion_health()],
		"teleport_range": [SCALES, func(): return Skills.teleport_range()],
		"fire_linger": [SCALES, func(): return Skills.fire_linger()],
		"fire_hatred": [SCALES, func(): return Skills.fire_hatred()],
		"fire_drain_rate": [SCALES, func(): return Skills.fire_blessing_burn()],
		"fear_radius": [SCALES, func(): return Skills.fear_radius()],
		"pour_time": [SCALES, func(): return Skills.pour_time()],
		"pour_size": [SCALES, func(): return Skills.pour_radius()],
		"pour_life": [SCALES, func(): return Skills.pour_lifetime()],
		"scald_time": [SCALES, func(): return Skills.scald_time()],
		"scald_slow": [DOWN, func(): return Skills.scald_regen()],
		"powder_size": [SCALES, func(): return Skills.powder_radius()],
		"powder_life": [SCALES, func(): return Skills.powder_lifetime()],
		"blind_hold": [SCALES, func(): return Skills.blind_hold()],
		"blind_fade": [SCALES, func(): return Skills.blind_fade()],
		"pu_life": [SCALES, pickup_life],
		"pu_time": [SCALES, func(): return PowerUps.duration("sense")],
		"surge_strength": [SCALES, func(): return PowerUps.surge_mult()],
		"heal_amount": [SCALES, func(): return PowerUps.heal_amount()],
		"vanish_time": [SCALES, func(): return PowerUps.vanish_time()],
		"burst_radius": [SCALES, func(): return PowerUps.burst_radius()],
	})
	return m


func demon_reads() -> Dictionary:
	return {
		"gravity": [SCALES, fall_speed],
		"demon_speed": [SCALES, walk_speed],
		"demon_jump": [SCALES, jump_height],
		"demon_sprint": [SCALES, sprint_back],
		"hatred_regen": [SCALES, hatred_back],
		"fly_drain": [UP, func(): return (await fly_up())[1]],
		"fly_sprint": [SCALES, sprint_used_flying],
		"fly_lift": [UP, func(): return (await fly_up())[0]],
		"fly_rise": [SCALES, climb_speed],
		"vacuum_drain": [SCALES, func(): return (await vacuumed())[0]],
		"vacuum_lock": [SCALES, func(): return (await vacuumed())[1] - Skills.vacuum_time()],
		"fire_radius": [SCALES, func(): return (await fires())[0]["r"]],
		"fire_time": [SCALES, func(): return burns_for((await fires())[0])],
		"splashes": [SCALES, func(): return (await fires()).size() - 1],
		"splash_size": [SCALES, func(): return (await fires())[1]["r"]],
		"splash_time": [SCALES, func(): return burns_for((await fires())[1])],
	}


func angel_reads() -> Dictionary:
	return {
		"demon_health": [DOWN, hit_demon.bind(60)],
		"damage": [SCALES, hit_demon.bind(20), WHOLE],
		"throw_cost": [SCALES, func(): return (await throw())[0]],
		"throw_speed": [SCALES, func(): return (await throw())[1]],
		"throw_drop": [SCALES, func(): return (await throw())[2]],
		"throw_regen": [SCALES, blessing_back],
		"angel_speed": [SCALES, walk_speed],
		"angel_jump": [SCALES, jump_height],
		"leap_jump": [SCALES, func():
			player.loadout["angel"] = ["leap", "dash"]
			var h := await jump_height()
			player.loadout["angel"] = ["dash", "kick"]
			return h],
		"angel_sprint": [SCALES, sprint_back],
		"kick_damage": [SCALES, func(): return (await kick())[0], WHOLE],
		"kick_push": [SCALES, func(): return (await kick())[1]],
		"smite_damage": [SCALES, smite, WHOLE],
		"fire_slow": [UP, func(): return player.ANGEL_SPEED - await walk_speed(true)],
		"fear_time": [SCALES, frightened],
		"pu_rate": [SCALES, pickup_clock],
	}


# On/off rules: something that is there only with it on.
func on_off_reads() -> Dictionary:
	return {
		"lean_on": func(): return leaning()[0],
		"lean_sky": func(): return leaning()[1],
		"set_bonuses": bonus_seconds,
		"fire_drain": func(): return Skills.fire_blessing_burn(),
	}


# The rules with only this one changed. (No power-ups: one picked up by accident would spoil a measurement.)
func only(k: String, v) -> Dictionary:
	var d := {k: v, "powerups": {}}
	d.merge(ALSO.get(k, {}))
	for p in GameRules.POWERUP_KINDS:
		d["powerups"][p] = false
	return GameRules.clean(d)


func same(a, b) -> bool:   # (0.7 comes back as 0.7000000000000001)
	return typeof(a) == typeof(b) and a == b or is_equal_approx(float(a), float(b))


func shown(v: float) -> String:
	return String.num(v, 2)


func measure(reads: Dictionary) -> void:
	for k: String in reads:
		var r: Array = GameRules.RULES[k]
		var at := [float(r[3]), float(r[6]), float(r[4])]
		var got := []
		for v in at:
			GameRules.current = only(k, v)
			main.time_left = main.HUNT_TIME
			got.append(float(await reads[k][1].call()))
		GameRules.current = GameRules.standard()
		var slack: float = reads[k][2] if reads[k].size() > 2 else 0.0
		check(follows(reads[k][0], at, got, slack), "%s (%s, %s) at %s / %s / %s: the game uses %s / %s / %s" % ([k, r[1], r[2]]
				+ at.map(shown) + got.map(shown)))


func follows(how: String, at: Array, got: Array, slack: float) -> bool:
	if got.any(func(g): return not is_finite(g)):
		return false
	if how == SCALES:
		return got[1] > 0.0 and [0, 2].all(func(i):
			var want: float = got[1] * at[i] / at[1]
			return absf(got[i] - want) <= slack + 0.02 * want + 0.001)
	for i in 2:
		if at[i + 1] > at[i] and (got[i + 1] - got[i]) * (1.0 if how == UP else -1.0) < 0.01:
			return false
	return true


# ---------------- whole rounds ----------------

func round_as(role: String, rules: Dictionary) -> void:
	player.test_input = {}
	main.role = role
	GameRules.current = rules
	main.start_round()
	main._start_hunting()
	await frames(5)


# (nobody off the map, through the floor or going faster than anything should)
func out_of_hand() -> String:
	var at: Vector3 = player.global_position
	var v: Vector3 = player.velocity
	if not at.is_finite() or not v.is_finite() or v.length() > 150.0:
		return "at %s, going %s" % [at, v]
	if absf(at.x) > main.MAP_HALF + 1.0 or absf(at.z) > main.MAP_HALF + 1.0 or at.y < -2.0 or at.y > main.CEILING + 2.0:
		return "off the map at %s" % at
	return ""


# A round with these rules, using everything the team has. What went wrong: [] is nothing.
func play(role: String, rules: Dictionary) -> Array:
	var wrong := []
	await round_as(role, rules)
	var spare := "fly" if role == "demon" else "leap"
	for id: String in Skills.SKILLS:
		var sk: Dictionary = Skills.SKILLS[id]
		if sk["team"] != role or sk.has("part_of"):
			continue
		if main.state != main.State.HUNTING:
			await round_as(role, rules)   # (x3 damage: they were all caught)
		await stand(Vector3(0, 0.1, 8))
		player.end_linger()
		player.loadout[role] = [id, spare if id != spare else "guise" if role == "demon" else "dash"]
		player.skill_cd.clear()
		player.exhausted = 0.0
		player.pivot.rotation.x = -0.25
		if id == "fly" or id == "leap":
			player.test_input = {"fly": true, "jump": true, "dir": Vector2(0.6, -0.8), "run": true}
			await frames(60)
		else:
			var used: bool = player.use_skill(0)
			# (at x3 some cost more than a full bar holds: those can't be used at all)
			if used != (Skills.hatred_cost(id) <= player.HATRED_MAX):
				wrong.append("%s %s" % [id, "worked without the Hatred for it" if used else "wouldn't work"])
			player.test_input = {"dir": Vector2(0.6, -0.8), "run": true}
			await frames(40)
		var off := out_of_hand()
		if off != "":
			wrong.append("%s: %s" % [id, off])
	if role == "demon":   # (and as a prop)
		await stand(Vector3(0, 0.1, 8))
		player.force_possess("barrel")
		player.test_input = {"dir": Vector2(0.6, -0.8), "jump": true}
		await frames(30)
		player.unpossess()
		var off := out_of_hand()
		if off != "":
			wrong.append("as a barrel: %s" % off)
	await stand(Vector3(0, 0.1, 8))
	for kind in (PowerUps.ANGEL_KINDS if role == "angel" else PowerUps.DEMON_KINDS):
		player.apply_powerup(kind)
		main.give_powerup(0, kind, player.global_position)
	if role == "angel":
		player.test_input = {"shoot": true, "dir": Vector2(0, -1)}
	else:
		player.taunt()
		player.test_input = {"dir": Vector2(0, -1), "run": true, "jump": true}
	await frames(120)
	var after := out_of_hand()
	if after != "":
		wrong.append("power-ups: " + after)
	player.test_input = {}
	await frames(60)
	return wrong


func _run() -> void:
	await frames(5)

	# ---- the values themselves ----
	var kept := []
	var pulled_in := []
	for k: String in GameRules.RULES:
		var r: Array = GameRules.RULES[k]
		var ends := [r[3], r[4]]
		if GameRules.is_choice(k):
			ends = [0, GameRules.CHOICES[k].size() - 1]
		elif GameRules.is_check(k):
			ends = [false, true]
		for v in ends:
			var sent: Dictionary = GameRules.clean({k: v})
			if not same(sent[k], v) or not same(GameRules.clean(JSON.parse_string(JSON.stringify(sent)))[k], v):
				kept.append("%s %s" % [k, v])
		if not GameRules.is_check(k) and not (same(GameRules.clean({k: ends[0] - 50})[k], ends[0]) and same(GameRules.clean({k: ends[1] + 500})[k], ends[1])):
			pulled_in.append(k)
	check(kept.is_empty(), "every rule keeps its lowest and highest value through saving and sending %s" % [kept])
	check(pulled_in.is_empty(), "...and nothing past them gets through %s" % [pulled_in])
	var kinds := []
	for p in GameRules.POWERUP_KINDS:
		GameRules.current = GameRules.clean({"powerups": {p: false}})
		if GameRules.allowed(GameRules.POWERUP_KINDS) != GameRules.POWERUP_KINDS.filter(func(q): return q != p):
			kinds.append(p)
	check(kinds.is_empty(), "each power-up can be switched off by itself %s" % [kinds])
	# skills off (what comes of it in a room: test_room_door.gd)
	var ids: Array = Skills.for_team("angel") + Skills.for_team("demon")
	check(GameRules.SKILL_IDS == ids and ids.size() == 19 and ids.all(func(id): return GameRules.skill_on(id, GameRules.standard())), "the rules know all %d skills, and all are on" % ids.size())
	var skills := []
	for id: String in ids:
		var sent: Dictionary = GameRules.clean(JSON.parse_string(JSON.stringify(GameRules.clean({"skills_off": {id: true}}))))
		if sent["skills_off"] != {id: true} or ids.filter(func(o): return not GameRules.skill_on(o, sent)) != [id] or GameRules.skill_on("stomp", sent) != (id != "leap") or GameRules.is_standard(sent):
			skills.append(id)
	check(skills.is_empty(), "each skill can be switched off by itself, saved and sent (Cloud Stomp goes with Holy Leap) %s" % [skills])
	# (rules and host sets kept from before Jan 1 2027 know Possess: a cooldown of its own, or switched off)
	var old: Dictionary = GameRules.clean({"cd_possess": 2.0, "cd_fire": 2.0, "skills_off": {"possess": true, "fly": true}})
	check(not old.has("cd_possess") and old["cd_fire"] == 2.0 and old["skills_off"] == {"fly": true} and GameRules.skill_on("guise", old), "old rules with Possess in them load: what was said of it is gone, the rest stays")
	var set_of_old: Dictionary = HostSets.whole({"rules": {"cd_possess": 2.0, "gravity": 0.6, "skills_off": {"possess": true}}})
	check(not set_of_old["rules"].has("cd_possess") and set_of_old["rules"]["gravity"] == 0.6 and set_of_old["rules"]["skills_off"].is_empty() and HostSets.changes(set_of_old).size() == 1, "...and so does a saved host set (%s)" % [HostSets.changes(set_of_old)])
	check(GameRules.clean({"skills_off": {"nothing": true, 5: 1, "fire": true, "fly": false}})["skills_off"] == {"fire": true} and GameRules.clean({"skills_off": ["fire"]})["skills_off"] == {}, "...and nothing that is no skill")
	check(Skills.without(["fire", "fly"], {"fire": true}) == ["", "fly"] and Skills.with_own(["fire", "fly"], ["", "fear"], {"fire": true}) == ["fire", "fear"]
			and Skills.with_own(["fire", "fly"], ["fear", "fly"], {"fire": true}) == ["fear", "fly"], "what is off leaves its place empty, and picking another next to it keeps it for later")
	GameRules.current = GameRules.standard()

	# ---- the number the game uses ----
	main.load_map(MapData.clean({"name": "Rules", "size": 40, "ceiling": 60, "pieces": []}))
	var bush := Brush.box_zone(Brush.BUSH, Vector3(3, 2, 3))
	main.world_root.add_child(bush)
	bush.global_position = BUSH_AT
	for k: String in MIRES:
		var g: Node3D = load("res://scripts/ground_block.gd").make(k, Vector3(4, 0.1, 4))
		main.add_child(g)
		g.global_position = MIRES[k] - Vector3(0, 0.1, 0)
		main.SlowGround.mark(g, k)
	main.role = "demon"
	main.start_practice()
	player = main.player
	await round_as("demon", GameRules.standard())
	player.loadout["demon"] = ["guise", "fly"]
	var plain := plain_reads()
	var as_demon := demon_reads()
	var as_angel := angel_reads()
	var on_off := on_off_reads()
	var no_line := []
	for k: String in GameRules.RULES:
		if not GameRules.is_choice(k) and not (plain.has(k) or as_demon.has(k) or as_angel.has(k) or on_off.has(k)):
			no_line.append(k)
	check(no_line.is_empty(), "every rule has a line in this suite's tables %s" % [no_line])
	await measure(plain)
	await measure(as_demon)
	await round_as("angel", GameRules.standard())
	player.loadout["angel"] = ["dash", "kick"]
	await measure(as_angel)
	for k: String in on_off:
		var got := []
		for v in [false, true]:
			GameRules.current = only(k, v)
			got.append(float(await on_off[k].call()))
		check(got[0] == 0.0 and got[1] > 0.0, "%s (%s, %s) off / on: %s / %s" % ([k, GameRules.RULES[k][1], GameRules.RULES[k][2]] + got.map(shown)))
	# the choices: each one is what the sky really turns to, and "each map's own" leaves the map's
	for k in ["weather", "time", "cycle"]:
		var off := []
		for i in GameRules.CHOICES[k].size():
			GameRules.current = GameRules.clean({k: i})
			main._apply_round_environment()
			var is_now = {"weather": main.graphics.weather, "time": main.graphics.time_of_day, "cycle": int(main.graphics.day_cycle)}[k]
			if is_now != (main.map_data[k] if i == 0 else GameRules.CHOICES[k][i][0]):
				off.append("%s: %s" % [GameRules.CHOICES[k][i][1], is_now])
		check(off.is_empty(), "%s: every choice is what the round gets (%d of them) %s" % [k, GameRules.CHOICES[k].size(), off])
	GameRules.current = GameRules.standard()
	var said := errors.take()
	check(said.is_empty(), "no errors on the way (%d) %s" % [said.size(), said.slice(0, 3)])

	# ---- whole rounds at both ends ----
	main.load_map(MapData.clean({"name": "Rules", "size": 24, "ceiling": 30, "random_props": 40, "pieces": []}))
	for end in ["lowest", "highest"]:
		var rules := {"powerups": {}}
		for k: String in GameRules.RULES:
			var r: Array = GameRules.RULES[k]
			var top = 1000 if GameRules.is_choice(k) else r[4]
			rules[k] = end == "highest" if GameRules.is_check(k) else top if end == "highest" else r[3]
		rules = GameRules.clean(rules)
		for role in ["demon", "angel"]:
			var wrong := await play(role, rules)
			check(wrong.is_empty(), "a round as %s with every rule at its %s: every skill does its thing, nobody leaves the map %s" % [role, end, wrong])
			said = errors.take()
			check(said.is_empty(), "...with no errors (%d) %s" % [said.size(), said.slice(0, 3)])
	GameRules.current = GameRules.standard()

	OS.remove_logger(errors)
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)
