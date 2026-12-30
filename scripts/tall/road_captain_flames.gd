# The little flames at the Road Captain's tailpipes (road_captain_pipes.gd makes this node; the shader draws them): what
# they need to know of his moving, so they lean back as he goes instead of standing on the pipes like candles in a room.
# Looks only, on everyone's copy of everyone by itself: nothing is sent.
extends MeshInstance3D

const FULL := 6.5            # m/s of wind that lays them over as far as they go
const EASE := 3.5            # how quickly they follow (1/s): never a jerk

var _was := Vector3.INF
var _wind := Vector3.ZERO    # where they are blown, in this node's own space (length 0..1)
var _told := Vector3.ZERO
var _own: ShaderMaterial     # this body's copy


func _process(delta: float) -> void:
	if not is_visible_in_tree() or delta <= 0.0:
		_was = Vector3.INF
		return
	var at := global_position
	var v := (at - _was) / delta if _was != Vector3.INF else Vector3.ZERO
	_was = at
	if v.length() > 40.0:
		v = Vector3.ZERO     # (put somewhere else: no wind)
	var want := (global_basis.orthonormalized().inverse() * (-v / FULL)).limit_length(1.0)
	_wind = _wind.lerp(want, 1.0 - exp(-delta * EASE))
	if _wind.distance_to(_told) < 0.004:
		return
	_told = _wind
	if _own == null:
		_own = (material_override as ShaderMaterial).duplicate()
		material_override = _own
	_own.set_shader_parameter("wind", _wind)
