# The Tutorial's clip for the Vacuum Orb (Dec 24). About 5.6 seconds:
#   1. Props all over the garden, one of them a demon with plenty of Hatred.
#   2. The angel throws the orb into the middle: everything slides toward the vortex, and the demon is yanked in, again
#      and again, its Hatred going with every yank.
#   3. One heap, the demon in the middle of it, and the angel comes to have a look.
# The vortex, its reach, its pull and what it drains are the game's own. Who is caught is the clip's (as the host does it:
# main.gd _vacuum_pulse), and so is the props' slide: vortex.gd moves only the round's own props (the group "prop"), so
# this follows the same path (Vortex.prop_offset) by the vortex's own clock.
extends "res://scripts/tutorial_stage.gd"

const START := Vector3(-4.7, 0.0, 1.2)
const MIDDLE := Vector3(0.7, 0.0, 0.0)       # where the orb is thrown
const DEMON_AT := Vector3(4.1, 0.0, 1.0)     # the barrel that is a demon
const PROPS := [["crate", Vector3(-2.3, 0, -1.7), 0.3], ["bench", Vector3(0.0, 0, -3.0), 0.15], ["pumpkin", Vector3(-1.7, 0, 1.8), 0.9],
		["crate", Vector3(3.6, 0, -2.3), -0.25], ["pot", Vector3(1.9, 0, 2.6), 0.0], ["hay", Vector3(2.0, 0, -1.7), 0.5]]
const PRESS := 0.85
const YANK := 0.3                            # seconds a yank takes (main.gd _set_bot_down)
const HATRED := 100.0                        # a full bar (player.gd HATRED_MAX)

var angel: Node3D
var _barrel: Loose
var _bar := {}
var _vortex: Vortex
var _center := Vector3.ZERO
var _pulls := []                             # [prop, where it stood from the middle, when it is let go]
var _yanks := 0


func _set_up() -> void:
	length = 5.6
	loud = 3.5
	angel = cast("angel", START, toward(START, MIDDLE))


func _play() -> Array:
	_vortex = null
	_pulls = []
	_yanks = 0
	for p in PROPS:
		prop(p[0], p[1], p[2])
	_barrel = prop("barrel", DEMON_AT)
	tag(_barrel, "a demon")
	_bar = bar(_barrel, "hatred")
	shot(Vector3(-0.6, 6.2, 9.6), Vector3(-0.55, 0.45, 0.0), 37.0)
	return [
		[PRESS - 0.55, func(): act(angel, "Throw", 1.1)],   # (the wind-up: the key goes down as the hand lets go)
		[PRESS, _throw_orb],
	]


func _throw_orb() -> void:
	press("skill", START + Vector3(0.4, 2.95, 0.0), 0.6)   # (clear of the head: the throw leans into it)
	var from := START + Vector3.UP * 1.5
	var dir := (MIDDLE - from).normalized()
	orb(from + dir * 0.6, dir, _open)


func _open(at: Vector3) -> void:
	_center = at
	for p in _own:
		if is_instance_valid(p) and p is Loose and p != _barrel and Vortex.in_reach(p.position - at):
			var flat := Vector3(p.position.x - at.x, 0.0, p.position.z - at.z)
			_pulls.append([p, flat, Vortex.release_time(flat.length())])
	_vortex = vortex(at, _own)
	shot(Vector3(-0.8, 5.7, 8.8), Vector3(-0.8, 0.45, 0.0), 37.0, 2.4)


# One of its yanks, as the host gives them (main.gd _vacuum_pulse).
func _yank(n: int) -> void:
	var secs := n * Skills.VACUUM_PULSE
	var caught := _barrel.position.distance_to(_center) <= Vortex.radius_at(secs)
	_vortex.set_caught(caught)
	if not caught:
		return
	var a := float(n * 3) * 2.4
	var to := _barrel.position.lerp(_center, Skills.vacuum_pull(Vortex.power_at(secs))) + Vector3(cos(a), 0.0, sin(a)) * 0.3
	shove(_barrel, Vector3(to.x, 0.0, to.z), YANK)
	_bar["value"] = maxf(_bar["value"] - (Skills.VACUUM_HATRED_DRAIN if n == 0 else Skills.VACUUM_PULSE_DRAIN) * GameRules.f("vacuum_drain") / HATRED, 0.0)


func _tick(_delta: float) -> void:
	if _vortex == null or not is_instance_valid(_vortex):
		return
	var age := _vortex._age
	while _yanks * Skills.VACUUM_PULSE < Skills.vacuum_time() - 0.05 and age >= _yanks * Skills.VACUUM_PULSE:
		_yank(_yanks)
		_yanks += 1
	if _pulls.is_empty():
		return
	for p in _pulls:
		var off := Vortex.prop_offset(p[1], age, p[2])
		var speed := (off - Vortex.prop_offset(p[1], age - 0.06, p[2])) / 0.06
		p[0].position = Vector3(_center.x + off.x, 0.0, _center.z + off.z)
		# (leaning into the pull, as they do in a round)
		var look: Node3D = p[0].get_child(0)
		look.transform = look.get_meta("built")
		if age < Skills.vacuum_time() and speed.length() > 0.01:
			var axis: Vector3 = p[0].basis.inverse() * Vector3.UP.cross(speed).normalized()
			look.transform = Transform3D(Basis(axis, clampf(speed.length() * 0.12, 0.0, 0.35)), Vector3.ZERO) * look.transform
	if age >= Skills.vacuum_time():
		_pulls = []
		go(angel, _center + Vector3(-2.6, 0.0, 0.9), 6.0)
		shot(Vector3(0.0, 4.0, 6.4), Vector3(-0.05, 0.6, 0.0), 37.0, 1.1)
