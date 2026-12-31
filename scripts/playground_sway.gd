# The swings' sway (playground.gd's, and swing_oak.gd's tire and board). In a script of its own, so that a finished piece (finished_pieces.gd) is
# put back without the playground's being read.
#
# Every swing hanging from this piece: pivots = [[node, amplitude (rad), phase, period (s)], ...]. Angles come from
# the system clock (like the traffic lights and the day cycle), so every screen agrees; a piece's own phase comes
# from where it stands, so two swingsets don't move in step. Periods divide an hour exactly, so the hour wrap is seamless.
extends Node3D

var pivots := []
var _phase := 0.0


func _ready() -> void:
	var p := global_position.snapped(Vector3.ONE * 0.25)
	_phase = fposmod(p.x * 1.37 + p.z * 2.11 + p.y * 0.71 + global_rotation.y * 3.3, TAU)
	_process(0.0)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var t := fposmod(Time.get_unix_time_from_system(), 3600.0)
	for e: Array in pivots:
		var period: float = e[3]
		var ph: float = float(e[2]) + _phase
		var amp: float = float(e[1]) * (0.7 + 0.3 * sin(TAU * t / 40.0 + ph * 0.7))   # (breezes come and go)
		(e[0] as Node3D).rotation.x = amp * sin(TAU * t / period + ph)
