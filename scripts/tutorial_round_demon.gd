# The Tutorial's clip for a demon's first round (Dec 24). About 10 seconds:
#   1. A demon comes running, looks at a barrel, and is a barrel.
#   2. The clock runs. An angel comes looking, and throws a blessing at the crate beside it. Then it stands right in front
#      of the demon, and has a good look...
#   3. ...and blesses the pumpkin behind it. Time's up: the demon has made it.
# (In a round everybody stands still once the time is up. Here the demon steps out, so that it's clear who has won.)
extends "res://scripts/tutorial_stage.gd"

const BlessingSounds = preload("res://scripts/blessing_sounds.gd")
const START := Vector3(-7.6, 0.0, 1.5)
const DEMON_AT := Vector3(0.2, 0.0, 0.5)     # where it becomes a barrel
const PROPS := [["barrel", Vector3(-1.9, 0, -0.75), 0.4], ["crate", Vector3(1.75, 0, -0.7), 0.25], ["hay", Vector3(-3.7, 0, -1.2), 0.2],
		["pumpkin", Vector3(-0.85, 0, -1.4), 0.9], ["crate", Vector3(3.7, 0, -1.35), -0.3]]
const COPY := 1.55                           # the click
const UP := 7.5                              # the clock is at nothing
const SHOVE := 0.05                          # (main.gd BLESSING_SHOVE: a blessing nudges the prop it hits)

static var _won: AudioStreamWAV

var angel: Node3D
var demon: Node3D
var _model: Loose                            # the barrel it copies
var _crate: Loose
var _pumpkin: Loose
var _barrel: Loose                           # ...and the one it is


func _set_up() -> void:
	length = 10.0
	loud = 10.0
	angel = cast("angel", Vector3(8.0, 0.0, 1.5), PI / 2)
	demon = cast("demon", START, -PI / 2)
	if _won == null:
		_won = Sfx.caught_sound()


func _play() -> Array:
	for p in PROPS:
		var made := prop(p[0], p[1], p[2])
		if p == PROPS[0]:
			_model = made
		elif p == PROPS[1]:
			_crate = made
		elif p[0] == "pumpkin":
			_pumpkin = made
	shot(Vector3(-0.9, 1.7, 6.9), Vector3(-0.9, 0.85, 0))
	go(demon, DEMON_AT, PropLib.speed("") * 1.6)
	return [
		[0.95, func(): turn_to(demon, _model.position)],
		[1.1, func(): aim(_model.position + Vector3.UP * 0.55, 0.6)],
		[COPY, _copy],
		[2.2, func():
			go(angel, Vector3(3.3, 0.0, 1.0))
			shot(Vector3(0.7, 1.7, 6.9), Vector3(0.7, 0.95, 0), 38.0, 1.2)],
		[3.4, func(): _look_at(_crate)],
		[3.75, func(): _throw_at(_crate)],
		[4.3, func():
			go(angel, Vector3(2.0, 0.0, 1.0), 2.6)
			shot(Vector3(0.5, 1.6, 5.7), Vector3(0.5, 0.95, 0), 38.0, 1.0)],
		[4.95, func(): turn_to(angel, _barrel.position)],
		[6.15, func(): _look_at(_pumpkin)],
		[6.5, func(): _throw_at(_pumpkin)],
		[UP, _time_up],
		[UP + 0.4, _step_out],
	]


func _copy() -> void:
	press("shoot", demon, 0.5)
	_barrel = hide_as(demon, "barrel")
	tag(_barrel, "you")


func _look_at(what: Loose) -> void:
	turn_to(angel, what.position)
	aim(what.position + Vector3.UP * 0.5, 0.45)


# (how a blessing starts: player.gd _shoot; what it does to a prop: main.gd _on_blessing_hit_prop)
func _throw_at(what: Loose) -> void:
	var at := what.position + Vector3.UP * 0.5
	var dir := (at - angel.position - Vector3.UP * 1.4).normalized()
	var from := angel.position + Vector3.UP * 1.4 + dir * 0.6
	act(angel, "Throw", 0.45)
	var p := blessing(from, at)
	_play_at(BlessingSounds.throw(p.kind), w(from), 1.0, -8.0)
	p.visual_only = false                    # (so that it says where it landed; it hurts nobody: its damage is 0)
	p.on_impact = func(_where: Vector3):
		if is_instance_valid(what):
			push(what, (dir * 80.0 * SHOVE + Vector3.UP * 0.6) * PropLib.angel_shove(what.prop_type))


func _time_up() -> void:
	marks.clear()
	stop(angel)
	_play_at(_won, w(_barrel.position), 0.8)


func _step_out() -> void:
	unhide(demon, _barrel)
	demon.rotation.y = PI - 0.15
	act(demon, "Cheer", 2.0)
	turn_to(angel, demon.position)
	act(angel, "Hit_A", 0.8)


# The clock, in the play screen's own words.
func draw_over(over: Control) -> void:
	if t < COPY:
		return
	var text := "Hunting  0:%02d" % maxi(ceili(UP - t), 0) if t < UP else "Time's up! Demons win!"
	var dark := Color(0.05, 0.04, 0.08, 0.82) if t < UP else Color(0.55, 0.07, 0.03, 0.92)
	over.text_tag(Vector2(over.size.x / 2.0, 52.0), text, dark, Color(1, 1, 1) if t < UP else Color(1.0, 0.9, 0.7), smoothstep(COPY, COPY + 0.3, t), 24)
