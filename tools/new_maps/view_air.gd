# view.gd, with the air thinned out for pictures taken from high up (nobody plays from there, and the game's own haze, meant for
# distances of 10 to 40 m, turns the whole map gray from 60 m away). Far scenery keeps the haze it has in the game, and at eye
# level nothing is changed. Same options as view.gd; put the shot from the air last.
extends "res://tools/new_maps/view.gd"

var _n := 0


func _look(eye: Vector3, at: Vector3, fov: float) -> void:
	super(eye, at, fov)
	_n = 0
	if not process_frame.is_connected(_thin):
		process_frame.connect(_thin)


func _thin() -> void:
	if cam == null or cam.position.y < 15.0:
		return
	_n += 1
	if _n < 10:      # (the far things take their haze from the map's fog: let them, then hold them there)
		return
	var back := vp.find_child("Backdrop", true, false)
	if _n == 10 and back != null:
		for c: Node in [back] + back.find_children("*", "", true, false):
			c.set_process(false)
	var env: Environment = vp.find_world_3d().environment
	for w: Node in vp.find_children("*", "WorldEnvironment", true, false):
		env = (w as WorldEnvironment).environment
	if env != null:
		env.fog_density = 0.0008
		env.volumetric_fog_enabled = false
