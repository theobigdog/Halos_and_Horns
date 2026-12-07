# The outer half of a simple hinged wing (the Alarm Cherub's: cherub_model.gd), bending at the wrist from how its
# shoulder hinge is moving, so whatever flaps the hinge (cherub.gd turns it up and down) gets a wing that beats like
# one: rising, it folds at the wrist with the tip trailing; coming down, it opens out flat with the tip lagging up, and
# the whole wing pitches into the stroke. Reads the hinge, moves only this node and its parent fan's pitch. Local and
# cosmetic; no physics.
#   (a Node3D at the wrist, under the fan, under the hinge; `side` -1 left, 1 right)
extends Node3D

var side := 1.0
var hinge: Node3D
var fan: Node3D
var _was := INF
var _vel := 0.0
var _lag := 0.0


func _ready() -> void:
	fan = get_parent() as Node3D
	hinge = fan.get_parent() as Node3D if fan else null
	set_meta("fan_rot", fan.rotation if fan else Vector3.ZERO)


func _process(delta: float) -> void:
	if hinge == null or delta <= 0.0:
		return
	var up := hinge.rotation.z * side          # how high the wing is (radians, + up)
	if _was == INF:
		_was = up
	var v := (up - _was) / delta              # + rising (the upstroke)
	_was = up
	_vel = lerpf(_vel, clampf(v, -30.0, 30.0), minf(1.0, delta * 20.0))
	# the tip follows the hinge late: it trails behind whichever way the wing is going
	_lag = lerpf(_lag, -_vel * 0.02, minf(1.0, delta * 14.0))
	var rising := smoothstep(0.0, 6.0, _vel)
	var falling := smoothstep(0.0, 6.0, -_vel)
	# (the wing lies in its fan's XY plane, reaching out along x * side: a turn about z bends it in that plane)
	var fold := 0.55 * rising - 0.12 * falling
	rotation = Vector3(0.0, side * clampf(_lag, -0.35, 0.35) * 0.6, side * (-fold + clampf(_lag, -0.4, 0.4)))
	if fan:
		var r0: Vector3 = get_meta("fan_rot")
		fan.rotation = Vector3(r0.x + 0.35 * falling - 0.2 * rising, r0.y, r0.z)
