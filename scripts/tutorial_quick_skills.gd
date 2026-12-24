# The Tutorial's clip for the power-up Quick Skills (Dec 24). About 7 seconds:
#   1. Both of an angel's skills are cooling down (their icons in the corner, as on the play screen), and a demon makes
#      fun of it. The angel runs over the power-up: both icons are clear again at once.
#   2. Fist first through the demon; the book after it; another dash; another book: each icon has run round again by the
#      time it is wanted.
#   3. The second book is the demon's last.
# The icons are the play screen's own (hud_skill_icon.gd), the times the skills' standard ones (skills.gd), three times as fast
# while the power-up lasts, as player.gd counts them down.
extends "res://scripts/tutorial_stage.gd"

const Aura = preload("res://scripts/aura.gd")
const SkillIcon = preload("res://scripts/hud_skill_icon.gd")
const HudPicture = preload("res://scripts/hud_picture.gd")
const SLOTS := ["dash", "scripture"]
const KEYS := {"dash": "skill", "scripture": "other"}
const QUICK := 3.0                           # (player.gd: a cooldown runs this much faster)
const START := Vector3(-6.6, 0.0, 1.0)
const GEM := Vector3(-4.6, 0.0, 0.9)
const DEMON_AT := Vector3(-0.8, 0.0, 0.3)
const DASH_SPEED := 22.0                     # (player.gd's tuning)
const DASH_TIME := 0.4
const SLOW := 0.5                            # (the clip runs this fast during a dash, which is over in a wink)
const PROPS := [["crate", Vector3(-1.9, 0, -1.7), 0.3], ["barrel", Vector3(0.9, 0, -1.9), 0.0], ["pumpkin", Vector3(2.4, 0, -1.4), 0.9]]
const ICON := 0.2                            # an icon's height, as a part of the picture's

static var _chime: AudioStreamWAV

var angel: Node3D
var demon: Node3D
var _aura: Node3D
var _taken := false
var _flash_at := -9.0                        # when both were ready at once
var _left := {}                              # skill -> seconds until it is ready
var _whole := {}
var _icons := {}                             # skill -> its HudPicture
var _down := {}                              # skill -> when its key went down
var _dash_way := 0.0                         # +1 or -1 while the dash can still land its punch
var _target: Target
var _health := 0
var _look := Vector2.ZERO                    # the camera's: what it looks at (x), how far back it stands


# What the book hits of a demon in its own body (a clip's bodies are looks only).
class Target extends StaticBody3D:
	var role := "demon"


func _set_up() -> void:
	length = 7.0
	loud = -9.5                              # (two smites, and the second one is the catch as well)
	angel = cast("angel", START, -PI / 2)
	demon = cast("demon", DEMON_AT, PI / 2)
	_aura = Aura.new()
	angel.add_child(_aura)
	_target = Target.new()
	var shape := CollisionShape3D.new()
	shape.shape = Bodies.make_shape("demon")
	shape.position.y = Bodies.height_for("demon") / 2.0
	_target.add_child(shape)
	put(_target, DEMON_AT)
	for id in SLOTS:
		var icon: SkillIcon = SkillIcon.new()
		icon.set_skill(id, "angel")
		_icons[id] = HudPicture.new()
		_icons[id].show_picture(icon)
		add_child(_icons[id])                # (over the clip's picture, under its marks)
	if _chime == null:                       # (main.gd's "powerup")
		_chime = Sfx.voice([[660, 990, 0.12, 0.8, 0.0], [990, 1320, 0.18, 0.7, 0.0]], 0.2, 0.0, 0.02, 0.02)


func _play() -> Array:
	_taken = false
	for id in SLOTS:
		_whole[id] = float(Skills.SKILLS[id]["cooldown"])
	_left = {"dash": _whole["dash"] * 0.85, "scripture": _whole["scripture"] * 0.9}
	_down.clear()
	_dash_way = 0.0
	_health = 100
	_look = Vector2(-2.4, 8.2)
	_wear("")
	for p in PROPS:
		prop(p[0], p[1], p[2])
	pickup("quick_skills", GEM)
	return [
		[0.15, func(): act(demon, ["Cheer"], 1.4)],
		[0.75, func(): go(angel, Vector3(-4.2, 0.0, 0.9))],
		[1.75, _dash.bind(1.0)],
		[2.35, func(): turn_to(angel, demon.position)],
		[2.5, func(): go(demon, Vector3(-12.0, 0.0, 0.2), PropLib.speed(""))],
		[2.8, _throw_book],
		[3.55, _dash.bind(-1.0)],
		[4.45, func(): go(demon, Vector3(12.0, 0.0, -0.5), PropLib.speed(""))],
		[4.55, func(): turn_to(angel, Vector3(1.0, 0.0, -0.5))],
		[5.2, _throw_book],
		[5.9, func(): act(angel, "Cheer", 1.0)],
	]


func _take() -> void:
	_taken = true
	take()
	_play_at(_chime, w(angel.position + Vector3.UP), 1.0)
	_wear("quick_skills")
	for id in SLOTS:
		_left[id] = 0.0                      # (player.gd apply_powerup: all of them, right now)
	_flash_at = t


# One more moment of the story, so many seconds from now.
func _later(secs: float, what: Callable) -> void:
	_cues.append([t + secs, what])
	_cues.sort_custom(func(x, y): return x[0] < y[0])


# The aura everyone sees on an angel who holds one (remote_player.gd set_aura).
func _wear(kind: String) -> void:
	angel.remove_child(_aura)
	_aura.set_kind(kind)
	for p in _aura.get_children():           # (seeds of their own: off the round's random numbers)
		if "use_fixed_seed" in p:
			p.use_fixed_seed = true
	angel.add_child(_aura)


func _use(id: String, where) -> void:
	press(KEYS[id], where, 0.55)
	_down[id] = t
	_left[id] = _whole[id]


# Along the ground, that way (player.gd _dash_step; main.gd "dash" and _tick_dashes).
func _dash(way: float) -> void:
	_use("dash", angel.position + Vector3.UP * 2.5)      # (the key stays where it was pressed: the angel is off)
	_dash_way = way
	var to := angel.position + Vector3(way * DASH_SPEED * DASH_TIME, 0.0, 0.0)
	Effects.sparkle_trail(_fx, w(angel.position + Vector3.UP * 0.5), w(to + Vector3.UP * 0.5))
	angel.rotation.y = -PI / 2 * way
	_turns.erase(angel)
	go(angel, to, DASH_SPEED, false)
	rate = SLOW
	_later(DASH_TIME, func(): rate = 1.0)
	if angel.has_method("dash_punch"):
		angel.dash_punch(DASH_TIME / SLOW, true)


func _punch() -> void:
	SkillFx.show(self, "hit_blast", [w(demon.position + Vector3.UP * 0.5)])
	_hurt(Skills.dash_damage(), 2.2)
	shove(demon, demon.position + Vector3(_dash_way * Skills.dash_push(), 0.0, 0.0))
	_dash_way = 0.0


func _throw_book() -> void:
	_use("scripture", angel.position + Vector3(-1.0, 2.7, 0.0))
	var mid := demon.position + Vector3.UP * 0.5
	var from := angel.position + Vector3.UP * 1.5
	turn_to(angel, demon.position)
	act(angel, "Throw", 0.5)
	book(from + (mid - from).normalized() * 0.6, mid - from, _smite,
			func(_at: Vector3, _going: Vector3): return w(demon.position + Vector3.UP * 0.5))


# (main.gd _smite, and the book's own hit)
func _smite(at: Vector3) -> void:
	SkillFx.show(self, "smite", [w(Vector3(at.x, 0.0, at.z))])
	var off := Vector3(demon.position.x - at.x, 0.0, 0.0)
	_hurt(Skills.SCRIPTURE_DAMAGE + Skills.SMITE_DAMAGE)
	if _health > 0:
		shove(demon, demon.position + Vector3(signf(off.x if absf(off.x) > 0.02 else demon.position.x - angel.position.x) * Skills.SMITE_PUSH, 0.0, 0.0))


func _hurt(damage: int, up := 1.5) -> void:
	_health -= damage
	pop(demon.position + Vector3.UP * up, "-%d" % damage, "demon", 1.0)
	_play_at(Sfx.hit_sound(), w(demon.position), 1.0)
	if _health > 0:
		act(demon, ["Hit_A", "Hit_B"], 0.5)
		return
	# its last (main.gd demon_explosion)
	stop(demon)
	demon.visible = false
	var b := DemonBlast.new()
	_fx.add_child(b)
	b.global_position = w(demon.position)
	_play_at(Sfx.caught_sound(), w(demon.position), 1.0, -8.0)
	_play_at(Sfx.boom_sound(), w(demon.position), 1.0, -12.0)
	_blast_props(w(demon.position), 4.5, 7.0)


func _tick(delta: float) -> void:
	if not _taken and angel.position.distance_to(GEM) < 0.5:
		_take()
	_target.position = demon.position if demon.visible else Vector3(0, -50, 0)
	if _dash_way != 0.0:
		if (angel.position + Vector3.UP * 0.9).distance_to(demon.position + Vector3.UP * 0.5) <= Skills.dash_hit_reach():
			_punch()
		elif not going(angel):
			_dash_way = 0.0
	var whole := Vector2(get_viewport().size)
	var side := whole.y * ICON
	for i in SLOTS.size():
		var id: String = SLOTS[i]
		_left[id] = maxf(_left[id] - delta * (QUICK if _taken else 1.0), 0.0)
		_icons[id].pic.show_as(SkillIcon.COOLING if _left[id] > 0.0 else SkillIcon.READY, _left[id], _whole[id])
		_icons[id].put(whole - Vector2(side * (2.55 - i * 1.2), side * 1.62), Vector2(side, side))
		_icons[id].tick(t)
	# the camera keeps the two of them in the picture
	var mid := (angel.position.x + demon.position.x) / 2.0 if demon.visible else angel.position.x * 0.5 + demon.position.x * 0.5
	var apart := absf(angel.position.x - demon.position.x)
	_look = _look.lerp(Vector2(clampf(mid, -4.0, 4.0), clampf(6.6 + apart * 0.45, 8.0, 10.2)), 1.0 - exp(-5.0 * delta))
	shot(Vector3(_look.x, 2.3, _look.y), Vector3(_look.x, 0.95, 0.0))


# The keys under the two icons, as on the play screen, and a ring of light round both when they are ready at once.
func draw_over(over: Control) -> void:
	var k: Vector2 = over.size / Vector2(get_viewport().size)
	for id in SLOTS:
		var pic: Control = _icons[id]
		var mid: Vector2 = (pic.position + pic.size / 2.0) * k
		var half: float = pic.size.y * k.y / 2.0
		var h := 24.0 * over.size.y / 414.0
		var text: String = over.card.key_text(KEYS[id])
		var down := 1.0 - smoothstep(0.15, 0.4, t - _down.get(id, -9.0))
		over.card.draw_key(over, mid + Vector2(-h * (0.5 if text.length() < 2 else 0.95), half + 3.0), text, h, down)
		var age := t - _flash_at
		if _taken and age < 0.7:
			over.draw_arc(mid, half * (1.0 + age * 0.9), 0.0, TAU, 48, Color(0.6, 0.9, 1.0, 1.0 - age / 0.7), over.size.y * 0.012, true)
