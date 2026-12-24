# The Tutorial's clip for the power-up Endless Sprint (Dec 24). About 6 seconds, the camera running along:
#   1. Two angels sprint after a demon, and everybody's breath is running out (the bars over their heads).
#   2. The one behind runs over the power-up: its bar is full, and stays full. The other's runs dry, and it is overtaken
#      and left behind; and the demon's runs dry too.
#   3. So the one who can keep sprinting gets to it, swats it as often as the game lets it, catches it, and runs on.
# Speeds and breath are the game's (player.gd _update_sprint). The garden is made longer to run in.
extends "res://scripts/tutorial_stage.gd"

const Aura = preload("res://scripts/aura.gd")
const Player = preload("res://scripts/player.gd")
const FROM := -27.0                          # where the front angel is at the start (it runs to the right)
const LANE := 1.4
const GEM_AT := 1.05                         # when it gets to the power-up
const TRACK := [["hay", -29.5, -2.6], ["crate", -24.5, -2.7], ["pumpkin", -19.8, -2.5], ["barrel", -14.0, -2.6],
		["pumpkin", -9.5, -2.1], ["hay", -3.6, -2.5], ["barrel", 1.5, -2.3], ["crate", 6.6, -2.6], ["pumpkin", 11.4, -2.2], ["crate", 16.5, -2.5], ["barrel", 21.5, -2.3], ["hay", 27.0, -2.5]]

static var _chime: AudioStreamWAV

var angel: Node3D
var friend: Node3D
var demon: Node3D
var _aura: Node3D
var _taken := false
var _breath := {}                            # body -> what is left of it, 0 to 1
var _bars := {}
var _hits := 0
var _next_swing := 0.0
var _tired := {}                             # body -> seconds since its breath ran out (not there: it can sprint)
var _eye := 0.0


func _set_up() -> void:
	length = 6.1
	angel = cast("angel", Vector3(FROM, 0.0, LANE), -PI / 2)
	friend = cast("angel", Vector3(FROM + 2.1, 0.0, -1.2), -PI / 2)
	demon = cast("demon", Vector3(FROM + 4.7, 0.0, 0.5), -PI / 2)
	_aura = Aura.new()
	angel.add_child(_aura)
	if _chime == null:                       # (main.gd's "powerup")
		_chime = Sfx.voice([[660, 990, 0.12, 0.8, 0.0], [990, 1320, 0.18, 0.7, 0.0]], 0.2, 0.0, 0.02, 0.02)


# More lawn and hedge to either side, the same pieces as the garden's own.
func _more_scenery() -> Array:
	var out := []
	for b in [["grass", Vector3(44, 0.1, 26), Vector3(-44, -0.13, -4)], ["grass", Vector3(44, 0.1, 26), Vector3(44, -0.13, -4)],
			["hedge_tall_blossom", Vector3(28, 2.4, 1.4), Vector3(-28, -0.05, -7)], ["hedge_tall_blossom", Vector3(28, 2.4, 1.4), Vector3(28, -0.05, -7)]]:
		out.append(func() -> Node3D:
			var g: Node3D = GroundBlock.make(b[0], b[1])
			g.position = b[2]
			return g)
	return out


func _play() -> Array:
	_taken = false
	_hits = 0
	_next_swing = 0.0
	_wear("")
	_tired.clear()
	_eye = FROM + 2.8
	for p in TRACK:
		prop(p[0], Vector3(p[1], 0.0, p[2]), p[1])
	pickup("quick_run", Vector3(FROM + GEM_AT * _pace(angel, true), 0.0, LANE))
	_breath = {angel: 0.5, friend: 0.44, demon: 0.47}
	for who in _breath:
		_bars[who] = bar(who, "breath", _breath[who])
	tag(angel, "Breath", 1.1, "angel")
	return []


func _pace(who: Node3D, sprinting: bool) -> float:
	return (PropLib.speed("") if who == demon else Player.ANGEL_SPEED) * (Player.RUN_MULTIPLIER if sprinting else 1.0)


func _take() -> void:
	_taken = true
	take()
	_play_at(_chime, w(angel.position + Vector3.UP), 1.0)
	_wear("quick_run")


# The aura everyone sees on an angel who holds one (remote_player.gd set_aura).
func _wear(kind: String) -> void:
	angel.remove_child(_aura)
	_aura.set_kind(kind)
	for p in _aura.get_children():           # (seeds of their own: off the round's random numbers)
		if "use_fixed_seed" in p:
			p.use_fixed_seed = true
	angel.add_child(_aura)


# Close enough at last: a swing (player.gd melee, main.gd authority_melee). No move of the body, as in a round: its legs
# never stop.
func _swing() -> void:
	_hits += 1
	_next_swing = t + Skills.MELEE_COOLDOWN
	_bars[demon]["to"] = t
	Effects.swing(_fx, w(angel.position + Vector3.UP * 1.1), Vector3.RIGHT)
	SkillFx.show(self, "hit_blast", [w(demon.position + Vector3.UP * 0.5)])
	_play_at(Sfx.hit_sound(), w(demon.position), 1.0)
	pop(demon, "-%d" % Skills.melee_damage(), "demon", 0.55)
	if _hits < 3:
		return
	# its last (main.gd demon_explosion)
	marks = marks.filter(func(m): return m["who"] != demon)
	stop(demon)
	demon.visible = false
	pop(demon.position + Vector3.UP * 1.3, "-%d" % Skills.melee_damage())
	var b := DemonBlast.new()
	_fx.add_child(b)
	b.global_position = w(demon.position)
	_play_at(Sfx.caught_sound(), w(demon.position), 1.0, -4.0)
	_play_at(Sfx.boom_sound(), w(demon.position), 1.0, -8.0)
	_blast_props(w(demon.position), 4.5, 7.0)


func _tick(delta: float) -> void:
	if not _taken and angel.position.x >= FROM + GEM_AT * _pace(angel, true) - 0.4:
		_take()
	# everybody runs, and sprints for as long as there is breath
	for who in _breath:
		if _taken and who == angel:
			_breath[who] = 1.0
		elif not _tired.has(who):
			_breath[who] = maxf(_breath[who] - Player.SPRINT_DRAIN / Player.SPRINT_MAX * delta, 0.0)
			if _breath[who] <= 0.0:
				_tired[who] = 0.0
		else:                                # (it comes back slowly, after a while)
			_tired[who] += delta
			if _tired[who] > Player.SPRINT_REGEN_DELAY:
				_breath[who] = minf(_breath[who] + Player.SPRINT_REGEN / Player.SPRINT_MAX * delta, 1.0)
		_bars[who]["value"] = _breath[who]
		if who.visible:
			go(who, Vector3(200.0, 0.0, who.position.z), _pace(who, not _tired.has(who)))
	if demon.visible:
		var gap := demon.position.x - angel.position.x
		if gap < 1.35:                       # (on its heels, not through it: as fast as the demon goes)
			go(angel, Vector3(200.0, 0.0, LANE), _pace(demon, false) - (0.4 if gap < 1.25 else 0.0))
		if gap < 1.7 and t >= _next_swing:
			_swing()
	_eye = lerpf(_eye, angel.position.x + 2.8, 1.0 - exp(-7.0 * delta))
	shot(Vector3(_eye + 1.4, 3.3, 9.3), Vector3(_eye, 1.0, 0.0))
