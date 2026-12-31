# What rings the museum's alarm bell (museum_alarm.gd draws it): a node on the bell carries this. In a script of its own, so that a finished bell
# (finished_pieces.gd) is put back without the one that draws it.
#
# It rings when its power link switches it on (power_links.gd): three long rings, about six and a half seconds, then it is still, however long
# the link stays on; switched off before that it falls silent at once. A ring under way is never started over, so leaning on the button makes
# one alarm and not twenty. Nothing else sets it off, ever: a bell that noticed anybody would point at the demons.
extends Node3D

const BEATS := 14.0                         # a second, as in assets/sfx/alarm_bell.ogg (tools/sound_lab/alarm_bell.py)
const RINGS := [[0.02, 1.27], [1.92, 3.17], [3.82, 5.07]]   # when the sound rings, seconds
const LONG := 6.6

@export var hammer: NodePath = ^"../Hammer"
var ringing := false
var rings := 0                               # how often it has begun (for the tests)
var _since := 0.0
var _voice: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group("alarm_bell")
	set_process(false)


# Switched by its link.
func set_on(on: bool) -> void:
	if not on:
		_still()
		return
	if ringing:
		return
	ringing = true
	rings += 1
	_since = 0.0
	set_process(true)
	if DisplayServer.get_name() == "headless":
		return
	var sfx: GDScript = load("res://scripts/sfx.gd")
	if _voice == null:
		_voice = AudioStreamPlayer3D.new()
		sfx.put(_voice, sfx.file("alarm_bell"))
		_voice.unit_size = 9.0
		_voice.max_distance = 90.0
		_voice.volume_db = -9.0              # (heard in every room, and never so loud that a taunt is lost in it)
		add_child(_voice)
	_voice.play()


func _still() -> void:
	ringing = false
	set_process(false)
	if _voice != null:
		_voice.stop()
	var h := get_node_or_null(hammer) as Node3D
	if h != null:
		h.rotation.z = 0.0


func _process(delta: float) -> void:
	_since += delta
	if _since >= LONG:
		_still()
		return
	var h := get_node_or_null(hammer) as Node3D
	if h == null:
		return
	var beating := RINGS.any(func(r: Array) -> bool: return _since >= r[0] and _since < r[1])
	h.rotation.z = 0.035 * (0.5 + 0.5 * sin(TAU * BEATS * _since)) if beating else 0.0
