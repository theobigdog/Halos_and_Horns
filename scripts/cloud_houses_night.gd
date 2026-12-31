# The cloud houses' materials (cloud_houses.gd makes them) and the node that tells them how dark it is: it calls this NightSync, and hangs it on
# every piece it draws; others put it on theirs. In a script of its own, so that a finished piece (finished_pieces.gd), or a material of one
# it brings along, finds both here without the houses being read.
extends Node

const Lamp = preload("res://scripts/lamp.gd")
const NIGHT := ["pane", "cloud", "gilt", "b_croom"]   # those that change with the dark (b_croom: finish2_b12.gd's)

static var _mats := {}     # bucket -> material: cloud_houses.gd's own `_mats`, the very same

var mats: Array = []
var _last := -1.0


# Follows the daylight: hands Lamp.darkness to the shared materials whenever it changes (a float compare a frame).
func _process(_delta: float) -> void:
	var n: float = Lamp.darkness
	if n == _last:
		return
	_last = n
	for m: ShaderMaterial in mats:
		m.set_shader_parameter("night", n)
