# The Tutorial's clip for an angel's first round (Dec 24). About 9 seconds:
#   1. A demon turns into a pumpkin beside another pumpkin. The angel comes in and looks round.
#   2. It throws a blessing at the wrong pumpkin, which only rolls over. The other one is hurt, and runs.
#   3. Two more, and its health is gone: it is caught, and goes up in a bang.
#   4. The caught demon comes back as an angel, on the hunter's side.
# What a hit does, how much a pumpkin can take and what a catch looks like are the game's own (projectile.gd,
# prop_library.gd, demon_blast.gd).
extends "res://scripts/tutorial_stage.gd"

const BlessingSounds = preload("res://scripts/blessing_sounds.gd")
const START := Vector3(-7.4, 0.0, 1.3)
const STAND := Vector3(-2.75, 0.0, 1.35)
const DEMON_AT := Vector3(1.35, 0.0, 0.45)   # the pumpkin that is a demon
const PROPS := [["pumpkin", Vector3(-0.35, 0, 0.1), 0.7], ["crate", Vector3(-1.5, 0, -1.15), 0.3], ["barrel", Vector3(0.5, 0, -1.25), 0.0],
		["hay", Vector3(2.35, 0, -1.2), -0.2], ["crate", Vector3(3.95, 0, -1.1), 0.4]]
const FLEE := Vector3(3.3, 0.0, 0.75)
const SHOVE := 0.05                          # (main.gd BLESSING_SHOVE: a blessing nudges the prop it hits)
const BLAST_RADIUS := 4.5                    # (main.gd's too: what a catch does to the props round it)
const BLAST_SHOVE := 7.0

static var _boom: AudioStreamWAV
static var _saved: AudioStreamWAV

var angel: Node3D
var demon: Node3D
var friend: Node3D                           # the caught demon, on the other side now
var _innocent: Loose
var _pumpkin: Loose
var _health := 1.0
var _bar := {}


func _set_up() -> void:
	length = 9.0
	loud = -3.0
	angel = cast("angel", START, -PI / 2)
	demon = cast("demon", DEMON_AT, PI + 0.4)
	friend = cast("angel", START + Vector3(-0.6, 0.0, -0.5), -PI / 2)
	if _boom == null:                        # (main.gd's "boom" and "caught")
		_boom = Sfx.boom_sound()
		_saved = Sfx.caught_sound()


func _play() -> Array:
	_health = 1.0
	_bar = {}
	for p in PROPS:
		var made := prop(p[0], p[1], p[2])
		if p == PROPS[0]:
			_innocent = made
	shot(Vector3(-0.2, 1.75, 7.7), Vector3(-0.2, 0.95, 0))
	return [
		[0.4, _hide],
		[0.75, func(): go(angel, STAND)],
		[1.75, func(): turn_to(angel, PROPS[1][1])],
		[2.15, func(): turn_to(angel, Vector3(-0.5, 0.0, 6.0))],
		[2.6, func(): _look_at(_innocent)],
		[2.95, func(): _throw_at(_innocent)],
		[3.55, func(): _look_at(_pumpkin)],
		[3.9, func(): _throw_at(_pumpkin)],
		[4.2, _flee],
		[4.75, func(): _throw_at(_pumpkin)],
		[5.2, func(): rate = 0.6],
		[5.3, func(): _throw_at(_pumpkin)],
		[5.75, func(): rate = 1.0],
		[6.2, _join],
		[7.35, func():
			turn_to(angel, angel.position + Vector3(0.7, 0.0, 3.0))
			turn_to(friend, friend.position + Vector3(-0.3, 0.0, 3.0))
			act(angel, "Cheer", 1.5)
			act(friend, "Cheer", 1.5)],
	]


func _hide() -> void:
	_pumpkin = hide_as(demon, "pumpkin", 2.1)
	tag(_pumpkin, "a demon")


func _look_at(what: Loose) -> void:
	turn_to(angel, what.position)
	aim(what.position + Vector3.UP * 0.35, 0.45)


# (how a blessing starts: player.gd _shoot)
func _throw_at(what: Loose) -> void:
	press("shoot", angel, 0.4)
	var ahead: Vector3 = what.position + Vector3.UP * 0.35
	if going(what):
		ahead += (FLEE - what.position).normalized() * PropLib.speed("pumpkin") * 0.08
	turn_to(angel, ahead)
	var dir := (ahead - angel.position - Vector3.UP * 1.4).normalized()
	var from := angel.position + Vector3.UP * 1.4 + dir * 0.6
	act(angel, "Throw", 0.45)
	var p := blessing(from, ahead)
	_play_at(BlessingSounds.throw(p.kind), w(from), 1.0, -8.0)
	p.visual_only = false                    # (so that it says where it landed; it hurts nobody: its damage is 0)
	p.on_impact = func(where: Vector3): _landed(what, where, dir * 80.0)


func _landed(what: Loose, where: Vector3, speed: Vector3) -> void:
	if not is_instance_valid(what):
		return
	if what != _pumpkin:                     # (only a pumpkin after all: main.gd _on_blessing_hit_prop)
		push(what, (speed * SHOVE + Vector3.UP * 0.6) * PropLib.angel_shove(what.prop_type))
		return
	var hurt := Projectile.blessing_damage()
	SkillFx.show(self, "hit_blast", [where])
	flinch(what)
	pop(what, "-%d" % hurt, "demon", 0.8)   # (gone before the next)
	_health -= float(hurt) / PropLib.max_hp(what.prop_type)
	if _bar.is_empty():
		_bar = bar(what, "health")
	_bar["value"] = maxf(_health, 0.0)
	if _health <= 0.0:
		_caught()


# Found out: off it goes, pumpkin and all.
func _flee() -> void:
	go(_pumpkin, FLEE, PropLib.speed("pumpkin"))
	hop(_pumpkin, 3.4)
	go(angel, Vector3(-0.9, 0.0, 1.5), 6.0, false)
	shot(Vector3(1.1, 1.75, 7.1), Vector3(1.1, 1.0, 0), 38.0, 0.8)


# (main.gd demon_explosion)
func _caught() -> void:
	var at := _pumpkin.position
	marks.clear()
	_own.erase(_pumpkin)
	_pumpkin.queue_free()
	var bang := DemonBlast.new()
	_fx.add_child(bang)
	bang.global_position = w(at)
	_play_at(_boom, w(at), 1.0, -8.0)         # (softer than in a round: nobody opened this to be startled)
	_play_at(_saved, w(at), 1.0, -4.0)
	_shake_near(w(at), 0.35, 16.0)
	_blast_props(w(at), BLAST_RADIUS, BLAST_SHOVE)


# It comes in from the angels' side.
func _join() -> void:
	friend.position = Vector3(-6.6, 0.0, 1.0)
	go(friend, Vector3(-2.6, 0.0, 1.2), 6.0)
	tag(friend, "was a demon", INF, "angel")
	turn_to(angel, Vector3(-6.0, 0.0, 1.2))
	shot(Vector3(-1.75, 1.6, 5.9), Vector3(-1.75, 1.15, 0), 38.0, 1.0)
