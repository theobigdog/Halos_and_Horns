# The Tutorial's clip for the power-up Quick Blessings (Dec 24). About 6 seconds:
#   1. A demon turns into a barrel in a heap of props. An angel with hardly any Blessing left runs over the power-up, and
#      the bar over its head shoots up to full.
#   2. The button goes down and stays down: blessing after blessing, all along the heap, and the bar never drops. Every
#      prop jumps, and the barrel is hurt.
#   3. The demon gives up hiding and runs, the blessings follow it, and it is caught. The button stays down all the same.
# How often, what it costs, how it comes back and what a hit does are the game's own (player.gd, projectile.gd).
extends "res://scripts/tutorial_stage.gd"

const Aura = preload("res://scripts/aura.gd")
const Player = preload("res://scripts/player.gd")
const BlessingSounds = preload("res://scripts/blessing_sounds.gd")
const START := Vector3(-5.2, 0.0, 1.4)
const GEM := Vector3(-3.8, 0.0, 1.3)
const STAND := Vector3(-3.2, 0.0, 1.2)
const DEMON_AT := Vector3(2.55, 0.0, 0.25)   # the barrel that is a demon
const PROPS := [["crate", Vector3(1.1, 0, -0.35), 0.3], ["barrel", Vector3(1.75, 0, -1.3), 0.0], ["pumpkin", Vector3(1.6, 0, 0.95), 0.9],
		["crate", Vector3(3.0, 0, -1.0), -0.25], ["hay", Vector3(4.1, 0, -0.2), 0.5], ["pumpkin", Vector3(3.6, 0, 1.15), 2.0]]
const FIRE := 1.85                           # the button goes down
const HOLD := 4.6                            # ...for this long: to the very end
const OUT_AFTER := 2                         # so many hits and it gives up hiding (a barrel stands five blessings),
const CAUGHT_AFTER := 5                      # ...and so many and it is caught
const SHOVE := 0.05                          # (main.gd BLESSING_SHOVE: a blessing nudges the prop it hits)

static var _chime: AudioStreamWAV

var angel: Node3D
var demon: Node3D
var _barrel: Loose
var _aura: Node3D
var _taken := false
var _blessing := 0.12                        # what is left of it, 0 to 1
var _bar := {}
var _next_throw := 0.0
var _hits := 0
var _next_hit := 0.0                         # the blessings find it again from here on
var _runs_to := Vector3.ZERO
var _done := false                           # it is caught
var _target: Target


# What a blessing hits of a demon in its own body (a clip's bodies are looks only).
class Target extends StaticBody3D:
	var role := "demon"


func _set_up() -> void:
	length = 6.3
	angel = cast("angel", START, -PI / 2)
	demon = cast("demon", DEMON_AT, PI + 0.5)
	_aura = Aura.new()
	angel.add_child(_aura)
	_target = Target.new()
	var shape := CollisionShape3D.new()
	shape.shape = Bodies.make_shape("demon")
	shape.position.y = Bodies.height_for("demon") / 2.0
	_target.add_child(shape)
	put(_target, Vector3(0, -50, 0))
	if _chime == null:                       # (main.gd's "powerup")
		_chime = Sfx.voice([[660, 990, 0.12, 0.8, 0.0], [990, 1320, 0.18, 0.7, 0.0]], 0.2, 0.0, 0.02, 0.02)


func _play() -> Array:
	_taken = false
	_blessing = 0.12
	_hits = 0
	_next_hit = 0.0
	_done = false
	_wear("")
	_target.position = Vector3(0, -50, 0)
	for p in PROPS:
		prop(p[0], p[1], p[2])
	pickup("quick_throw", GEM)
	shot(Vector3(-1.1, 2.5, 9.6), Vector3(-1.1, 1.05, 0))
	_bar = bar(angel, "blessing", _blessing)
	tag(angel, "Blessing", FIRE - 0.3, "angel")
	return [
		[0.25, _hide],
		[0.65, func(): go(angel, STAND)],
		[1.35, func(): turn_to(angel, PROPS[0][1])],
		[FIRE, _fire],
	]


func _hide() -> void:
	_barrel = hide_as(demon, "barrel")
	tag(_barrel, "a demon")


func _take() -> void:
	_taken = true
	take()
	_play_at(_chime, w(angel.position + Vector3.UP), 1.0)
	_wear("quick_throw")


# The aura everyone sees on an angel who holds one (remote_player.gd set_aura).
func _wear(kind: String) -> void:
	angel.remove_child(_aura)
	_aura.set_kind(kind)
	for p in _aura.get_children():           # (seeds of their own: off the round's random numbers)
		if "use_fixed_seed" in p:
			p.use_fixed_seed = true
	angel.add_child(_aura)


func _fire() -> void:
	press("shoot", angel, HOLD, true)
	_next_throw = t


# Where it points: over the heap to and fro, then at the demon wherever it runs.
func _where_to() -> Vector3:
	if _done:                                # (caught: and on it goes, at whatever is left of the heap)
		var left := _own.filter(func(p): return is_instance_valid(p) and p is Loose and absf(p.position.x - 2.8) < 3.2 and p.position.z < 1.8)
		if left.is_empty():
			return Vector3(3.0, 0.3, -0.5 + sin(t * 9.0))
		return left[int(t * 5.0) % left.size()].position + Vector3.UP * 0.4
	if _hits >= OUT_AFTER:                   # (it runs: some go by behind it, and some are where it will be)
		var ahead := 0.1 if t >= _next_hit else -0.22
		return demon.position + Vector3.UP * 0.6 + (_runs_to - demon.position).normalized() * PropLib.speed("") * ahead
	var k := (t - FIRE) / 0.75               # along the heap, and on the demon's barrel at the end of it
	var heap := [Vector3(1.1, 0.5, -0.1), Vector3(1.75, 0.6, -1.2), Vector3(1.6, 0.35, 0.95), Vector3(3.0, 0.5, -1.0)]
	if k < 1.0:
		return heap[int(k * 4.0) % 4]
	return _barrel.position + Vector3.UP * 0.5


# (main.gd: how a blessing starts, player.gd _shoot; what it does to what it hits, _on_blessing_hit_prop and shove_hit)
func _throw_one() -> void:
	_blessing -= Player.THROW_COST / Player.THROW_STAMINA_MAX
	var at := _where_to()
	var dir := (at - angel.position - Vector3.UP * 1.4).normalized()
	var from := angel.position + Vector3.UP * 1.4 + dir * 0.6
	turn_to(angel, at)
	act(angel, "Throw", 0.45)
	var p := blessing(from, at)
	_play_at(BlessingSounds.throw(p.kind), w(from), 1.0 + 0.05 * sin(t * 40.0), -8.0)
	p.visual_only = false                    # (so that it says where it landed; it hurts nobody: its damage is 0)
	p.on_impact = func(where: Vector3): _landed(where - FAR, dir * 80.0)


func _landed(at: Vector3, speed: Vector3) -> void:
	if demon.visible and _target.position.y > -1.0 and at.distance_to(demon.position + Vector3.UP * 0.55) < 0.9:
		if t >= _next_hit:
			_hurt(at)
		return
	var best: Loose = null
	for p in _own:
		if is_instance_valid(p) and p is Loose and at.distance_to(p.position + Vector3.UP * PropLib.height(p.prop_type) / 2.0) < 1.0:
			if best == null or at.distance_to(p.position) < at.distance_to(best.position):
				best = p
	if best == null:
		return
	push(best, (speed * SHOVE + Vector3.UP * 0.6) * PropLib.angel_shove(best.prop_type))
	if best == _barrel and t >= _next_hit:
		_hurt(at)


# A hit (projectile.gd, main.gd demon_hit_fx).
func _hurt(at: Vector3) -> void:
	_hits += 1
	SkillFx.show(self, "hit_blast", [w(at)])
	puff_at(w(at), Color(0.9, 0.15, 0.1, 0.8), 1.0)
	_play_at(Sfx.hit_sound(), w(at), 1.0)
	_next_hit = t + 0.28                     # (one after the other, so that one sees it run)
	var beside: Vector2 = [Vector2(-0.8, 0.45), Vector2(0.15, 1.05), Vector2(-0.9, 0.5), Vector2(0.3, 0.5), Vector2(0.6, 0.9)][(_hits - 1) % 5]
	pop(at + Vector3(beside.x, beside.y, 0.0), "-%d" % Projectile.blessing_damage(), "demon", 0.8)
	if demon.visible:
		act(demon, ["Hit_A", "Hit_B"], 0.25)
	else:
		flinch(_barrel)
	if _hits == OUT_AFTER:
		_give_up()
	elif _hits == CAUGHT_AFTER:
		_caught()


func _give_up() -> void:
	unhide(demon, _barrel)
	for m in marks:
		if m["what"] == "tag":
			m["to"] = t
	_run_to(Vector3(0.4, 0.0, 2.3))          # (to and fro in front of the heap: no way out of it)
	_cues.append([t + 0.46, func(): _run_to(Vector3(12.0, 0.0, 2.1))])
	_cues.append([t + 0.88, func(): _run_to(Vector3(-0.5, 0.0, 2.5))])
	_cues.sort_custom(func(x, y): return x[0] < y[0])
	shot(Vector3(0.5, 2.6, 10.0), Vector3(0.5, 1.05, 0), 38.0, 0.6)


func _run_to(there: Vector3) -> void:
	if _done:
		return
	_runs_to = there
	go(demon, there, PropLib.speed(""))


# Its last hit (main.gd demon_explosion).
func _caught() -> void:
	_done = true
	var at := demon.position
	demon.visible = false
	stop(demon)
	_target.position = Vector3(0, -50, 0)
	var b := DemonBlast.new()
	_fx.add_child(b)
	b.global_position = w(at)
	_play_at(Sfx.caught_sound(), w(at), 1.0, -7.0)
	_play_at(Sfx.boom_sound(), w(at), 1.0, -11.0)
	_blast_props(w(at), 4.5, 7.0)
	_shake_near(w(at), 0.4, 16.0)


func _tick(delta: float) -> void:
	if not _taken and angel.position.distance_to(GEM) < 0.5:
		_take()
	# (player.gd _update_throw_stamina)
	_blessing = minf(_blessing + Player.THROW_REGEN / Player.THROW_STAMINA_MAX * (6.0 if _taken else 1.0) * delta, 1.0)
	_bar["value"] = _blessing
	if demon.visible and _hits >= OUT_AFTER:
		_target.position = demon.position
	if t >= FIRE and t < FIRE + HOLD and t >= _next_throw:
		_next_throw += Player.QUICK_HOLD_THROW_EVERY
		_throw_one()
